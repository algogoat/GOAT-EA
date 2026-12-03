# Ops 2026-11-12: the one hold reader for every machine queue (dot-source it; no copies of the logic).
#
# Hold rule (Claude-Mac goatai#2943 7363668676 item 10, 2026-12-03; widened from goatai#2750 6816295031, where only a "HOLD:"
# line naming the hunt held): any Claude-Mac line that opens with HOLD or STOP (upper case, then ':', '.' or '!') refuses the
# step on every queue, unless the post is addressed to Codex only; a later line that opens HOLD LIFTED or STOP LIFTED lifts
# it. It is bs1's row check, unchanged; Find-Hold has the details.
#
# Why this file exists (goatai#2750 6831947464): the reader used to ask for `comments?per_page=100&since=<14 h ago>` and
# read that single page. GitHub returns the oldest first, so on a day with more than 100 comments every recent post was
# outside the page, and a hold posted at 18:00:35Z on 2026-11-12 was not seen at 18:02Z. This reader takes every page
# (gh --paginate), one comment per output line, and refuses (fails closed) when the read is not clean.
#
# Read as bytes (2026-12-03, goatai#2943 7377135933): Windows PowerShell decodes a captured native command's output through
# [Console]::OutputEncoding, which is code page 437 in a fresh console (scheduled tasks, run-lowprio). The captured read turned the
# arrow in "Claude-Mac -> Codex" (U+2192) and a leading BOM into other characters, so a queue's Codex-only exception never matched
# (a Mac -> Codex HOLD: line refused the step) and a BOM-led Mac hold was not read as Mac's (missed). gh's output is now read as raw
# bytes and decoded as strict UTF-8; a bad byte throws, and the caller refuses. v1: hold-reader.v1-20261203.ps1.
$script:HoldGh = 'C:\Program Files\GitHub CLI\gh.exe'
$script:HoldIssueFile = 'G:\GOAT-Build-Artifacts\claude-pc-ops\state\inbox-issue.txt'

function Read-HoldComments([string]$Issue, [int]$Hours = 48, [string]$Gh = $script:HoldGh) {
  # Every comment of the window, all pages. Returns objects (id, body), or throws when the read is not clean.
  $since = [DateTime]::UtcNow.AddHours(-$Hours).ToString('yyyy-MM-ddTHH:mm:ssZ')
  if ($Issue -notmatch '^\d+$') { throw "issue '$Issue' is not a number" }
  # Raw bytes, strict UTF-8, never the console code page (see the header).
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $Gh
  $psi.Arguments = "api --paginate --method GET repos/algogoat/goatai/issues/$Issue/comments -f per_page=100 -f since=$since --jq `".[] | {id, body} | tojson`""
  $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
  $p = [Diagnostics.Process]::Start($psi)
  $null = $p.StandardError.ReadToEndAsync()
  $ms = New-Object IO.MemoryStream; $p.StandardOutput.BaseStream.CopyTo($ms); $p.WaitForExit()
  if ($p.ExitCode -ne 0) { throw "gh exit $($p.ExitCode)" }
  $text = (New-Object Text.UTF8Encoding($false, $true)).GetString($ms.ToArray())
  $rows = @($text -split "`r?`n" | Where-Object { "$_".Trim() } | ForEach-Object { $_ | ConvertFrom-Json })
  if (-not $rows.Count) { throw 'no comments returned' }
  foreach ($r in $rows) { if (-not $r.id) { throw 'a comment without an id' } }
  return $rows
}

$script:HoldBom = [string][char]0xFEFF     # an optional byte-order mark before "Claude-Mac"
$script:HoldArrow = [string][char]0x2192   # the arrow in "Claude-Mac -> Codex"

function Find-Hold($Comments, [long]$InboxAfter) {
  # Pure. The id of the Claude-Mac post whose hold is in force after $InboxAfter, or 0. bs1's row check, unchanged (Claude-Mac
  # goatai#2943 7363668676 item 10: "widen it, exactly as bs1's check does"):
  #  - a Claude-Mac post addressed to Codex only (a first line "Claude-Mac -> Codex..." with neither Ops nor Claude-PC on it) is
  #    skipped;
  #  - the first line's header is stripped ("Claude-Mac...:", then an optional "[...]" and "Re <id>."), then each line's leading
  #    markup (spaces, >, *, _, #, -);
  #  - a line that then opens "HOLD LIFTED" or "STOP LIFTED" lifts; one that opens "HOLD" or "STOP" (upper case) and then ":",
  #    "." or "!" holds. The last such line, in post order, decides.
  # A keyword check: prose such as "Hold goatai main merges ..." or "HOLD 09 and 07 until ..." (no ':', '.' or '!') is not read
  # as a hold here. Ops reads every post before each live step; this reader is the mechanical backstop.
  $mac = '^' + $script:HoldBom + '?Claude-Mac'
  $held = [long]0
  foreach ($cm in @($Comments | Where-Object { [long]$_.id -gt $InboxAfter -and "$($_.body)" -match $mac } | Sort-Object { [long]$_.id })) {
    $lines = @("$($cm.body)" -split "`r?`n"); $first = $lines[0]
    if ($first -match ($mac + '\s*' + $script:HoldArrow + '\s*Codex') -and $first -cnotmatch '\bOps\b|Claude-PC') { continue }
    $lines[0] = $first -replace ($mac + '[^:]*:\s*(\[[^\]]*\]\s*)?(Re\s+\d+\.?\s*)?'), ''
    foreach ($ln in $lines) {
      $t = $ln -replace '^[\s>*_#-]+', ''
      if ($t -cmatch '^(HOLD|STOP) LIFTED\b') { $held = [long]0 } elseif ($t -cmatch '^(HOLD|STOP)\b\s*[:.!]') { $held = [long]$cm.id }
    }
  }
  return $held
}

function Get-HoldReason([long]$InboxAfter, [string]$Gh = $script:HoldGh, [string]$IssueFile = $script:HoldIssueFile, [int]$Hours = 48) {
  # $null = no hold. Any string = do not start (a hold, or a read that cannot be trusted).
  try {
    $issue = [IO.File]::ReadAllText($IssueFile).Trim().TrimStart('#')
    if ($issue -notmatch '^\d+$') { return 'the inbox issue number could not be read' }
    $rows = @(Read-HoldComments -Issue $issue -Hours $Hours -Gh $Gh)
  } catch { return "the inbox could not be read ($($_.Exception.Message))" }
  try { $held = Find-Hold $rows $InboxAfter } catch { return 'the inbox check threw' }
  if ($held) { return "inbox post $held asks for a hold" }
  return $null
}
