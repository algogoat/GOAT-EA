# Ops 2026-12-03: writes a real-comment fixture for hold-reader.test.ps1: the exact bytes `gh api ... --jq '{id, body} | tojson'`
# prints for real inbox comments, one per line (what Read-HoldComments reads, page by page). Read-only on GitHub; create-only
# on disk (refuses if the fixture exists). ASCII only.
# Set a (hold-reader-real-20261203.jsonl, the bytes read, goatai#2943 7377135933):
#   6831698167  #2750 2026-11-12 18:00:35Z  Claude-Mac, a line "HOLD: hunt"            (real positive for the hunt rule)
#   6833905153  #2750 2026-11-12 19:35:01Z  Claude-Mac, a line "HOLD LIFTED: hunt"     (real lift)
#   7376295825  #2943 2026-12-03            Claude-Mac (arrow) Codex                     (real Codex-only post)
#   7376257422  #2943 2026-12-03            Claude-Mac (arrow) Ops                       (real post addressed to Ops)
#   7376853555  #2943 2026-12-03 11:33:00Z  Claude-Mac: (no addressee)                  (real post to everyone)
# Set b (hold-reader-real-20261203b.jsonl, the widened rule, goatai#2943 7363668676 item 10):
#   6868976082  #2750 2026-11-14            Claude-Mac, "**STOP: do not touch 09 or 07 ..."     (real positive: STOP, no hunt)
#   6963277978  #2750                       Claude-Mac, "Hold goatai main merges until ..."     (real negative: prose, mixed case)
#   6868932095  #2750 2026-11-14            Claude-Mac, "**HOLD 09 and 07 until this is ..."    (a real hold the keyword rule does not read)
#   7375175484  #2943 2026-12-03            Claude-Mac, "**Hold any new T3 or Banker launch**"  (a real hold the keyword rule does not read)
param([ValidateSet('a', 'b')][string]$Set = 'a', [string]$Out = '')
$ErrorActionPreference = 'Stop'
$sets = @{ a = @(6831698167, 6833905153, 7376295825, 7376257422, 7376853555); b = @(6868976082, 6963277978, 6868932095, 7375175484) }
$names = @{ a = 'hold-reader-real-20261203.jsonl'; b = 'hold-reader-real-20261203b.jsonl' }
if (-not $Out) { $Out = Join-Path (Split-Path $MyInvocation.MyCommand.Path) $names[$Set] }
if (Test-Path -LiteralPath $Out) { throw "STOP: $Out exists" }
$ids = $sets[$Set]
$tmp = "$Out.partial"
if (Test-Path -LiteralPath $tmp) { throw "STOP: $tmp exists" }
$fs = [IO.File]::Open($tmp, 'CreateNew', 'Write', 'None')
try {
  foreach ($id in $ids) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = 'C:\Program Files\GitHub CLI\gh.exe'
    $psi.Arguments = "api repos/algogoat/goatai/issues/comments/$id --jq `"{id, body} | tojson`""
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $et = $p.StandardError.ReadToEndAsync()
    $ms = New-Object IO.MemoryStream; $p.StandardOutput.BaseStream.CopyTo($ms); $p.WaitForExit()
    if ($p.ExitCode -ne 0) { throw "gh exit $($p.ExitCode) on $id" }
    $bytes = $ms.ToArray()
    $line = (New-Object Text.UTF8Encoding($false, $true)).GetString($bytes)
    if (($line | ConvertFrom-Json).id -ne $id) { throw "id mismatch on $id" }
    if ($bytes[$bytes.Length - 1] -ne 10) { $bytes += [byte]10 }
    $fs.Write($bytes, 0, $bytes.Length)
    '{0}: {1} bytes' -f $id, $bytes.Length
  }
} finally { $fs.Close() }
Rename-Item -LiteralPath $tmp -NewName (Split-Path $Out -Leaf)
'fixture ' + $Out + ' sha256 ' + (Get-FileHash -LiteralPath $Out -Algorithm SHA256).Hash.ToLower()
