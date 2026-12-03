# Ops 2026-11-12: tests of hold-reader.ps1 against a fake gh that emits what `gh api --paginate --jq '.[]|{id,body}|tojson'`
# emits (one comment per line, every page). No network, no live inbox, no live state. Exit 0 = all pass.
param([string]$Work = (Join-Path $env:TEMP ("hold-reader-test-" + [Guid]::NewGuid().ToString('N'))))
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) 'hold-reader.ps1')
$null = New-Item -ItemType Directory -Path $Work -Force
$issueFile = Join-Path $Work 'inbox-issue.txt'; [IO.File]::WriteAllText($issueFile, '#9999')
$fail = 0
function Check([string]$name, $got, [scriptblock]$want) {
  if (& $want $got) { "PASS  $name  -> $(if ($null -eq $got) { '<no hold>' } else { $got })" } else { "FAIL  $name  -> $got"; $script:fail++ }
}
function Day([int]$n, [hashtable]$special) {
  # $n comments, ids 1000+i, oldest first; $special maps an index to a body.
  0..($n - 1) | ForEach-Object {
    $body = if ($special.ContainsKey($_)) { $special[$_] } elseif ($_ % 3) { "Claude-PC: [Ops] line $_`nthe word HOLD: hunt in an Ops post never holds" } else { "Claude-Mac: [Ops] note $_`nno hold here; a HOLD: hunt in the middle of a line never holds" }
    [pscustomobject]@{ id = 1000 + $_; body = $body }
  }
}
function FakeGh([string]$name, $comments, [int]$exit = 0, [int]$first = 0) {
  # A gh.cmd that prints the fixture (only the first $first lines when $first > 0: the old one-page read) and exits $exit.
  $data = Join-Path $Work "$name.jsonl"
  $rows = @($comments | ForEach-Object { $_ | ConvertTo-Json -Compress }); if ($first) { $rows = @($rows | Select-Object -First $first) }
  [IO.File]::WriteAllLines($data, [string[]]$rows, (New-Object Text.UTF8Encoding $false))
  $cmd = Join-Path $Work "$name.cmd"
  [IO.File]::WriteAllText($cmd, "@echo off`r`ntype `"$data`"`r`nexit /b $exit`r`n", [Text.Encoding]::ASCII)
  return $cmd
}
$hold = "Claude-Mac: [Ops] hold for the install.`n`nHOLD: hunt`n`n- rulings follow"
$lift = "Claude-Mac: [Ops] done.`n`nHOLD LIFTED: hunt"

# 1. A 300-comment day, the hold in the last ten: held.
$d = Day 300 @{ 293 = $hold }
Check '300-comment day, hold in the last ten' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c1' $d) -IssueFile $issueFile) { param($g) $g -eq 'inbox post 1293 asks for a hold' }
# 2. The same day through the OLD read (first 100 only): the defect, shown, so this test is known to tell the two apart.
Check 'same day, first page only (the old read) misses it' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c2' $d 0 100) -IssueFile $issueFile) { param($g) $null -eq $g }
# 3. HOLD on page 1, HOLD LIFTED on a later page: not held.
$d = Day 300 @{ 40 = $hold; 251 = $lift }
Check 'hold on page 1, lift on page 3' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c3' $d) -IssueFile $issueFile) { param($g) $null -eq $g }
# 4. Lifted, then held again later: held by the later post.
$d = Day 300 @{ 40 = $hold; 151 = $lift; 288 = $hold }
Check 'hold, lift, hold again' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c4' $d) -IssueFile $issueFile) { param($g) $g -eq 'inbox post 1288 asks for a hold' }
# 5. No hold anywhere in 300 comments (HOLD words in Ops posts and mid-line): not held.
Check 'no hold in 300 comments' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c5' (Day 300 @{})) -IssueFile $issueFile) { param($g) $null -eq $g }
# 6. A hold that does not name the hunt: held since 2026-12-03 (goatai#2943 7363668676 item 10). Under the 11-12 rule it was not.
$d = Day 120 @{ 110 = "Claude-Mac: [Ops] x`nHOLD: publishers only" }
Check 'hold that does not name the hunt (held since the 12-03 widening)' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c6' $d) -IssueFile $issueFile) { param($g) $g -eq 'inbox post 1110 asks for a hold' }
# 7. A hold at or before InboxAfter is the queue's starting knowledge: not held.
$d = Day 120 @{ 50 = $hold }
Check 'hold before InboxAfter' (Get-HoldReason -InboxAfter 1050 -Gh (FakeGh 'c7' $d) -IssueFile $issueFile) { param($g) $null -eq $g }
# 8. gh fails part-way (non-zero exit, some lines printed): refuses.
Check 'gh exits non-zero' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c8' (Day 150 @{}) 1) -IssueFile $issueFile) { param($g) "$g" -like 'the inbox could not be read*' }
# 9. gh returns nothing: refuses.
Check 'gh returns nothing' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c9' @()) -IssueFile $issueFile) { param($g) "$g" -like 'the inbox could not be read*' }
# 10. The issue file is unreadable: refuses.
Check 'no issue file' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c10' (Day 5 @{})) -IssueFile (Join-Path $Work 'missing.txt')) { param($g) "$g" -like 'the inbox*could not be read*' }
# 11. A body with a BOM and CRLF line ends: held.
$d = Day 110 @{ 105 = ([char]0xFEFF + "Claude-Mac: [Ops] x`r`n`r`nHOLD: hunt and publishers`r`n") }
Check 'BOM and CRLF' (Get-HoldReason -InboxAfter 1000 -Gh (FakeGh 'c11' $d) -IssueFile $issueFile) { param($g) $g -eq 'inbox post 1105 asks for a hold' }

# --- 2026-12-03 (goatai#2943 7377135933): the bytes read. Real comment bytes (fixtures\hold-reader-real-20261203.jsonl, written by
# fixtures\make-hold-reader-real-fixture.ps1 from gh's own output) read with the console on code page 437, the fresh-console case
# (scheduled tasks, run-lowprio) in which the v1 capture turned the arrow and a leading BOM into other characters.
$here = Split-Path $MyInvocation.MyCommand.Path
$fx = Join-Path $here 'fixtures\hold-reader-real-20261203.jsonl'; $v1 = Join-Path $here 'hold-reader.v1-20261203.ps1'
Check 'fixture pinned' ((Get-FileHash -LiteralPath $fx -Algorithm SHA256).Hash.ToLower()) { param($g) $g -eq 'bb93020ac633a8ae849f0ce52ae290c8bd85b642d990465cda2f8328ef402124' }
Check 'v1 reader pinned' ((Get-FileHash -LiteralPath $v1 -Algorithm SHA256).Hash.ToLower()) { param($g) $g -eq '31d189fff4c67108fbe582a877f338cc9d1565a82ca45f1f50a805fbcfaa571f' }
$strict = New-Object Text.UTF8Encoding($false, $true); $arrow = [string][char]0x2192; $bomc = [string][char]0xFEFF
$codexOnly = '^' + $bomc + '?Claude-Mac\s*' + $arrow + '\s*Codex'   # the queue row rules' Codex-only test (t3-brkseq-bs3-1218.ps1 Get-RowHold)
$line = @{}; $want = @{}
foreach ($ln in ($strict.GetString([IO.File]::ReadAllBytes($fx)) -split "`n")) { if ($ln.Trim()) { $o = $ln | ConvertFrom-Json; $line[[long]$o.id] = $ln; $want[[long]$o.id] = "$($o.body)" } }
function FxBytes([long[]]$ids, [hashtable]$bodies = @{}) {
  # The fixture's own lines for $ids (byte-identical to gh's), or a re-made line where $bodies gives a body for an id.
  $s = foreach ($i in $ids) { if ($bodies.ContainsKey($i)) { [pscustomobject]@{ id = $i; body = $bodies[$i] } | ConvertTo-Json -Compress } else { $line[$i] } }
  $strict.GetBytes((@($s) -join "`n") + "`n")
}
function FakeGhBytes([string]$name, [byte[]]$bytes, [int]$exit = 0) {
  $data = Join-Path $Work "$name.jsonl"; [IO.File]::WriteAllBytes($data, $bytes)
  $cmd = Join-Path $Work "$name.cmd"
  [IO.File]::WriteAllText($cmd, "@echo off`r`ntype `"$data`"`r`nexit /b $exit`r`n", [Text.Encoding]::ASCII)
  return $cmd
}
function Under437([scriptblock]$sb) {
  # Runs $sb with the console on code page 437; a console that cannot be set fails the test run (it never skips).
  $old = [Console]::OutputEncoding
  if ($old.CodePage -ne 437) { [Console]::OutputEncoding = [Text.Encoding]::GetEncoding(437) }
  try { & $sb } finally { if ([Console]::OutputEncoding.CodePage -ne $old.CodePage) { [Console]::OutputEncoding = $old } }
}
$all = [long[]]@(6831698167, 6833905153, 7376295825, 7376257422, 7376853555)
# 12. Every real body comes back exactly (ordinal), arrows included.
$rows = Under437 { Read-HoldComments -Issue 9999 -Gh (FakeGhBytes 'r12' (FxBytes $all)) }
Check 'real bytes, code page 437: all 5 bodies read exactly' (@($rows | Where-Object { [string]::Equals("$($_.body)", $want[[long]$_.id], [StringComparison]::Ordinal) }).Count) { param($g) $g -eq 5 }
# 13. Real positive: Claude-Mac 6831698167 (#2750, 2026-11-12 18:00:35Z) has the line "HOLD: hunt".
Check 'real HOLD: hunt (6831698167), code page 437' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r13' (FxBytes @(6831698167))) -IssueFile $issueFile }) { param($g) $g -eq 'inbox post 6831698167 asks for a hold' }
# 14. Real lift: 6833905153 (19:35:01Z) has "HOLD LIFTED: hunt".
Check 'real hold then real lift (6833905153)' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r14' (FxBytes @(6831698167, 6833905153))) -IssueFile $issueFile }) { param($g) $null -eq $g }
# 15. Real Codex-only post: 7376295825 "Claude-Mac (arrow) Codex: ..." matches the queue rules' exception.
$r15 = @(Under437 { Read-HoldComments -Issue 9999 -Gh (FakeGhBytes 'r15' (FxBytes $all)) })
function FirstLine($id) { ("$((@($r15 | Where-Object { [long]$_.id -eq $id }))[0].body)" -split "`r?`n")[0] }
Check 'real Mac to Codex (7376295825) reads as Codex-only' ((FirstLine 7376295825) -match $codexOnly -and (FirstLine 7376295825) -cnotmatch '\bOps\b|Claude-PC') { param($g) $g -eq $true }
# 16. Real posts that are not Codex-only: 7376257422 "Claude-Mac (arrow) Ops: ..." and 7376853555 "Claude-Mac: ..." (no addressee).
Check 'real Mac to Ops (7376257422) is not Codex-only' ((FirstLine 7376257422) -match $codexOnly) { param($g) $g -eq $false }
Check 'real Mac to everyone (7376853555) is not Codex-only' ((FirstLine 7376853555) -match $codexOnly) { param($g) $g -eq $false }
# 17. The real hold with a leading BOM (no inbox comment has one yet): still held.
$bomHold = FxBytes @(6831698167) @{ [long]6831698167 = ($bomc + $want[[long]6831698167]) }
Check 'BOM-led real hold, code page 437' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r17' $bomHold) -IssueFile $issueFile }) { param($g) $g -eq 'inbox post 6831698167 asks for a hold' }
# 18. The v1 reader on the same bytes and code page: the defect, shown, so these tests are known to tell the two readers apart.
Check 'v1 reader misses the BOM-led hold (fail-open)' (& { . $v1; Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r18a' $bomHold) -IssueFile $issueFile } }) { param($g) $null -eq $g }
$v1rows = @(& { . $v1; Under437 { Read-HoldComments -Issue 9999 -Gh (FakeGhBytes 'r18b' (FxBytes @(7376295825))) } })
Check 'v1 reader breaks the Codex-only test (fail-closed)' ((("$($v1rows[0].body)" -split "`r?`n")[0]) -match $codexOnly) { param($g) $g -eq $false }
# 19. A byte that is not UTF-8 in gh's output: refuses.
$bad = [byte[]](FxBytes @(7376853555)); $k = [Array]::IndexOf($bad, [byte]0x68); $bad[$k] = 0xFF
Check 'invalid UTF-8 byte refuses' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r19' $bad) -IssueFile $issueFile }) { param($g) "$g" -like 'the inbox could not be read*' }

# --- 2026-12-03 (goatai#2943 7363668676 item 10): the widened rule, bs1's row check. Claude-Mac's nine cases, as bs1's test had
# them (pure: Find-Hold on comment objects, InboxAfter 9).
function Cm([long]$id, [string]$body) { [pscustomobject]@{ id = $id; body = $body } }
$nine = @(
  @{ n = 'Mac to Codex STOP is not ours'; rows = @(Cm 10 ("Claude-Mac $arrow Codex / Release: **ruling**`nSTOP: do not merge REL-32")); want = 0 },
  @{ n = 'Ops header HOLD on the first line'; rows = @(Cm 11 'Claude-Mac: [Ops] Re 123. HOLD: the brk-start-seq seeds until I read the rows.'); want = 11 },
  @{ n = 'bold STOP on a later line'; rows = @(Cm 12 "Claude-Mac: [Ops] Re 123.`n`n**STOP:** T3, the seeds wait."); want = 12 },
  @{ n = 'lower-case hold of goatai merges is not a lane hold'; rows = @(Cm 13 'Claude-Mac: hold goatai main merges until my release END.'); want = 0 },
  @{ n = 'HOLD then HOLD LIFTED'; rows = @((Cm 14 'Claude-Mac: [Ops] HOLD: seeds.'), (Cm 15 "Claude-Mac: [Ops] Re 14.`nHOLD LIFTED: go on T3.")); want = 0 },
  @{ n = 'Codex-and-Ops post with STOP'; rows = @(Cm 16 ("Claude-Mac $arrow Codex / Ops: one line for both`n- STOP. Everything waits.")); want = 16 },
  @{ n = 'before InboxAfter is ignored'; rows = @(Cm 5 'Claude-Mac: [Ops] HOLD: old'); want = 0 },
  @{ n = 'Codex post is not Mac'; rows = @(Cm 17 ("Codex PC $arrow Claude-Mac: HOLD: mine")); want = 0 },
  @{ n = 'the word stops in a Codex post does not make it ours'; rows = @(Cm 18 ("Claude-Mac $arrow Codex: the run stops at REL-32`nSTOP: wait")); want = 0 }
)
$k9 = 19
foreach ($c in $nine) { $k9++; Check ("$k9. " + $c.n) (Find-Hold $c.rows 9) ([scriptblock]::Create('param($g) $g -eq ' + $c.want)) }
# The two proofs on real bytes (fixtures\hold-reader-real-20261203b.jsonl, written by make-hold-reader-real-fixture.ps1 -Set b
# from gh's own output), with the console on code page 437.
$fxb = Join-Path $here 'fixtures\hold-reader-real-20261203b.jsonl'
Check 'fixture b pinned' ((Get-FileHash -LiteralPath $fxb -Algorithm SHA256).Hash.ToLower()) { param($g) $g -eq 'd16b9956fb47090b41a4c2802e19f722a92b765f2ca4bd155497ac50f54eb301' }
foreach ($ln in ($strict.GetString([IO.File]::ReadAllBytes($fxb)) -split "`n")) { if ($ln.Trim()) { $o = $ln | ConvertFrom-Json; $line[[long]$o.id] = $ln; $want[[long]$o.id] = "$($o.body)" } }
# 29. Real positive: Claude-Mac 6868976082 (#2750, 2026-11-14) opens "**STOP: do not touch 09 or 07". Held now.
Check '29. real STOP (6868976082), code page 437: held' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r29' (FxBytes @(6868976082))) -IssueFile $issueFile }) { param($g) $g -eq 'inbox post 6868976082 asks for a hold' }
# 30. The 11-12 rule (v1) on the same bytes: no hold. This is what the widening changes.
Check '30. v1 (the 11-12 hunt rule) on 6868976082: no hold' (& { . $v1; Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r30' (FxBytes @(6868976082))) -IssueFile $issueFile } }) { param($g) $null -eq $g }
# 31. Real negatives: merge holds written as prose, "Hold goatai main merges ..." (6963277978) and "hold goatai main merges ..."
# (7376853555). No hold.
Check '31. real merge-hold prose (6963277978, 7376853555): no hold' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r31' (FxBytes @(6963277978, 7376853555))) -IssueFile $issueFile }) { param($g) $null -eq $g }
# 32. Recorded, not a goal of the rule: two real holds that this keyword rule does not read. 6868932095 ("**HOLD 09 and 07 until
# this is answered.**") has no ':', '.' or '!' after the word; 7375175484 ("**Hold any new T3 or Banker launch**") is mixed-case
# prose. Ops reads every post before each live step. A hold meant to stop the queues needs "HOLD:" or "STOP:" at a line start.
# If the rule changes, this check changes with it.
Check '32. real holds outside the keyword (6868932095, 7375175484): not read as holds' (Under437 { Get-HoldReason -InboxAfter 0 -Gh (FakeGhBytes 'r32' (FxBytes @(6868932095, 7375175484))) -IssueFile $issueFile }) { param($g) $null -eq $g }
"console code page at the end: $([Console]::OutputEncoding.CodePage)"
"RESULT: $(if ($fail) { "$fail FAILED" } else { 'all passed' })"
exit $fail
