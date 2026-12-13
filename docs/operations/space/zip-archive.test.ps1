# Ops 2026-11-13: tests of zip-archive.ps1 on fixture folders in TEMP (no live folder, nothing on E: or F: is written).
# Ops 2026-12-13: the citation refusal, the physical-disk rule and the index row (cases 44-56); a junction as the cited folder
# and the final citation check after the zip (cases 57-62, Codex PC goatai#3136 7669478830). The only other volume read
# is a disk other than C:'s, by a dry run that writes nothing there (case 50; skipped when there is none). Exit 0 = all pass.
param([string]$Work = (Join-Path $env:TEMP ("zip-archive-test-" + [Guid]::NewGuid().ToString('N'))))
$ErrorActionPreference = 'Stop'
$tool = Join-Path (Split-Path $MyInvocation.MyCommand.Path) 'zip-archive.ps1'
$null = New-Item -ItemType Directory -Path $Work -Force
$fail = 0
function Check([string]$name, [bool]$ok, $got) { if ($ok) { "PASS  $name" } else { "FAIL  $name  -> $got"; $script:fail++ } }
function Fixture([string]$name) {
  $d = Join-Path $Work $name; $null = New-Item -ItemType Directory -Path (Join-Path $d 'deploy\EURUSD') -Force
  $rng = New-Object Random 7
  $csv = (1..4000 | ForEach-Object { '2026.10.0{0} 10:{1:D2},{2},{3}' -f ($_ % 9 + 1), ($_ % 60), (1.1 + $rng.NextDouble() / 100), $_ }) -join "`r`n"
  [IO.File]::WriteAllText((Join-Path $d 'equity.csv'), $csv); [IO.File]::WriteAllText((Join-Path $d 'deploy\EURUSD\GOAT V1.49 EURUSD.set'), "Lots=0.1`r`nMode=2`r`n")
  $b = New-Object byte[] 3000; $rng.NextBytes($b); [IO.File]::WriteAllBytes((Join-Path $d 'deploy\blob.bin'), $b)
  return $d
}
function New-DiskView([string[]]$Other) {
  # A test disk reader for the tool's -DiskOf hook: a path under any of $Other is disk 2, every other path disk 1.
  $otherRoots = $Other
  return { param($pathArg) foreach ($o in $otherRoots) { if ($pathArg.StartsWith($o, [StringComparison]::OrdinalIgnoreCase)) { return 2 } }; return 1 }.GetNewClosure()
}
function Run([hashtable]$a) {   # a tool that throws (not an exit code) counts as code 99, so the remaining cases still run
  # Claude-Mac 7668088558 / Codex PC 7668147693: with -RemoveSource the tool reads the real research root and needs another
  # physical disk by default. Every case runs on an empty sandbox research root, no hold-up root and a two-disk view (the
  # archive root is disk 2) unless the case sets its own.
  foreach ($dk in @($RunDefaults.Keys)) { if (-not $a.ContainsKey($dk)) { $a[$dk] = $RunDefaults[$dk] } }
  $ErrorActionPreference = 'Continue'; $global:LASTEXITCODE = 0
  try { $o = & $tool @a 2>&1 | ForEach-Object { "$_" }; $c = $LASTEXITCODE } catch { $o = @("THREW: $($_.Exception.Message)"); $c = 99 }
  @{ code = $c; out = ($o -join ' ') }
}
$dest = Join-Path $Work 'archive'
$citeNone = Join-Path $Work 'research-none'; $null = New-Item -ItemType Directory -Path $citeNone -Force
$RunDefaults = @{ CitationsRoot = $citeNone; HoldupRoot = @(Join-Path $Work 'suite-none\*\holdups'); CitationsSkip = @(); DiskOf = (New-DiskView @($dest)) }
# 1. Happy path with -RemoveSource: verified, source gone, zip and manifest present, index row written, every file round-trips.
$s1 = Fixture 'R111111111111'; $before = @{}; foreach ($f in Get-ChildItem $s1 -Recurse -File) { $before[$f.FullName.Substring($s1.Length + 1)] = (Get-FileHash $f.FullName).Hash }
$nlEmpty = Join-Path $Work 'needs-live-empty.txt'; [IO.File]::WriteAllText($nlEmpty, "# nothing needed live in the fixtures
")
$r = Run @{ Source = $s1; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
$z = Join-Path $dest 'R111111111111.zip'
Check 'archives, verifies and removes the source' ($r.code -eq 0 -and $r.out -match 'verified: 3 files' -and -not (Test-Path $s1) -and (Test-Path $z) -and (Test-Path "$z.manifest.csv") -and (Test-Path (Join-Path $dest 'ARCHIVE-INDEX.csv'))) $r.out
$x = Join-Path $Work 'unzipped'; [IO.Compression.ZipFile]::ExtractToDirectory($z, $x)
$same = $true; foreach ($k in $before.Keys) { if ((Get-FileHash (Join-Path $x $k)).Hash -ne $before[$k]) { $same = $false } }
Check 'every file round-trips byte for byte' ($same -and @(Get-ChildItem $x -Recurse -File).Count -eq 3) "same=$same"
# 2. Corrupted member: bytes flipped in the middle of the zip after it is written: verification fails, source untouched.
$s2 = Fixture 'R222222222222'
$corrupt = { param($zp) $b = [IO.File]::ReadAllBytes($zp); for ($i = 60; $i -lt 400; $i++) { $b[$i] = $b[$i] -bxor 0x5A }; [IO.File]::WriteAllBytes($zp, $b) }
$r = Run @{ Source = $s2; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterZip = $corrupt }
Check 'a corrupted member stops it; source untouched; bad zip deleted' ($r.code -eq 3 -and $r.out -match 'VERIFY FAILED' -and @(Get-ChildItem $s2 -Recurse -File).Count -eq 3 -and -not (Test-Path (Join-Path $dest 'R222222222222.zip'))) $r.out
# 3. Short write: the zip truncated to half: verification fails, source untouched.
$s3 = Fixture 'R333333333333'
$short = { param($zp) $b = [IO.File]::ReadAllBytes($zp); [IO.File]::WriteAllBytes($zp, $b[0..([int]($b.Length / 2))]) }
$r = Run @{ Source = $s3; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterZip = $short }
Check 'a short write stops it; source untouched' ($r.code -eq 3 -and @(Get-ChildItem $s3 -Recurse -File).Count -eq 3) $r.out
# 4. A missing entry (an entry deleted from the zip): stops it.
$s4 = Fixture 'R444444444444'
$drop = { param($zp) $za = [IO.Compression.ZipFile]::Open($zp, 'Update'); try { ($za.Entries | Where-Object { $_.FullName -like '*blob.bin' }).Delete() } finally { $za.Dispose() } }
$r = Run @{ Source = $s4; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterZip = $drop }
Check 'a missing entry stops it; source untouched' ($r.code -eq 3 -and $r.out -match 'missing entry' -and (Test-Path (Join-Path $s4 'deploy\blob.bin'))) $r.out
# 5-6. E: and F: are refused before any work, as source or destination.
$r = Run @{ Source = $s4; DestRoot = 'E:\GOAT-zip-test' }; Check 'E: as destination is refused' ($r.code -eq 2 -and $r.out -match "Vince's own drives") $r.out
$r = Run @{ Source = 'F:\anything'; DestRoot = $dest }; Check 'F: as source is refused' ($r.code -eq 2 -and $r.out -match "Vince's own drives") $r.out
# 7. The needs-live list: the source itself, a folder inside it, or a parent of it on the list refuses.
$nl = Join-Path $Work 'needs-live.txt'; [IO.File]::WriteAllText($nl, "# needs live`r`n$(Join-Path $s4 'deploy\EURUSD')`r`n")
$r = Run @{ Source = $s4; DestRoot = $dest; NeedsLive = $nl }; Check 'a needed-live path inside the source refuses' ($r.code -eq 2 -and $r.out -match 'needed live') $r.out
[IO.File]::WriteAllText($nl, "$Work`r`n"); $r = Run @{ Source = $s4; DestRoot = $dest; NeedsLive = $nl }; Check 'a needed-live parent refuses' ($r.code -eq 2) $r.out
# 8. Create-only: an existing zip refuses.
$s8 = Fixture 'R111111111111'; $r = Run @{ Source = $s8; DestRoot = $dest }; Check 'an existing zip refuses (create-only)' ($r.code -eq 2 -and $r.out -match 'create-only') $r.out
# 9. A junction inside the source refuses (the zip would follow it).
$s9 = Fixture 'R999999999999'; $null = New-Item -ItemType Junction -Path (Join-Path $s9 'link') -Target (Join-Path $Work 'unzipped')
$r = Run @{ Source = $s9; DestRoot = $dest }; Check 'a junction inside the source refuses' ($r.code -eq 2 -and $r.out -match 'junction') $r.out
cmd /c "rmdir `"$(Join-Path $s9 'link')`""
# 10. An empty source refuses; a dry run writes nothing.
$s10 = Join-Path $Work 'Rempty0000000'; $null = New-Item -ItemType Directory -Path $s10
$r = Run @{ Source = $s10; DestRoot = $dest }; Check 'an empty source refuses' ($r.code -eq 2) $r.out
$r = Run @{ Source = $s4; DestRoot = (Join-Path $Work 'dry'); DryRun = $true }; Check 'a dry run writes nothing' ($r.code -eq 0 -and $r.out -match 'DRY RUN: 3 files' -and -not (Test-Path (Join-Path $Work 'dry'))) $r.out
# 11. -RemoveSource without -NeedsLive refuses (Claude-Mac on #332).
$s11 = Fixture 'Rb11111111111'; $r = Run @{ Source = $s11; DestRoot = $dest; RemoveSource = $true }
Check '-RemoveSource without -NeedsLive refuses' ($r.code -eq 2 -and $r.out -match 'needs -NeedsLive' -and @(Get-ChildItem $s11 -Recurse -File).Count -eq 3) $r.out
# 12-14. A junction as the source root, as the destination root, or above the source refuses; the real files behind it stay.
$real = Fixture 'Rreal00000000'; $j = Join-Path $Work 'Rjunc00000000'; $null = New-Item -ItemType Junction -Path $j -Target $real
$r = Run @{ Source = $j; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a junction as the source root refuses; its target untouched' ($r.code -eq 2 -and $r.out -match 'junction or symlink' -and @(Get-ChildItem $real -Recurse -File).Count -eq 3) $r.out
$dj = Join-Path $Work 'destjunc'; $null = New-Item -ItemType Junction -Path $dj -Target $dest
$r = Run @{ Source = $real; DestRoot = $dj }; Check 'a junction as the destination root refuses' ($r.code -eq 2 -and $r.out -match 'junction or symlink') $r.out
$parentReal = Join-Path $Work 'parentreal'; $null = New-Item -ItemType Directory -Path $parentReal; $null = Copy-Item -Recurse $real (Join-Path $parentReal 'Rinner0000000')
$pj = Join-Path $Work 'parentjunc'; $null = New-Item -ItemType Junction -Path $pj -Target $parentReal
$r = Run @{ Source = (Join-Path $pj 'Rinner0000000'); DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a junction above the source refuses; the real files stay' ($r.code -eq 2 -and $r.out -match 'junction or symlink' -and @(Get-ChildItem (Join-Path $parentReal 'Rinner0000000') -Recurse -File).Count -eq 3) $r.out
foreach ($x in $j, $dj, $pj) { cmd /c "rmdir `"$x`"" }
# 15-17 (Codex on #332, P1): a source written after the zip is never deleted.
# 15. A source file changed between the zip and the removal (the zip itself verifies): nothing removed, the new bytes stay,
#     the zip is deleted.
$s15 = Fixture 'Rc15000000000'; $edit = { param($zp) [IO.File]::AppendAllText((Join-Path $s15 'equity.csv'), "`r`nlate row") }
$r = Run @{ Source = $s15; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterZip = $edit }
Check 'a source changed after the zip: nothing removed, the new bytes stay, the zip is deleted' ($r.code -eq 3 -and $r.out -match 'SOURCE CHANGED after the zip' -and @(Get-ChildItem $s15 -Recurse -File).Count -eq 3 -and ([IO.File]::ReadAllText((Join-Path $s15 'equity.csv'))).EndsWith('late row') -and -not (Test-Path (Join-Path $dest 'Rc15000000000.zip'))) $r.out
# 16. A source file changed after that check, during the removal: that file stays with its new bytes; the zip (which holds
#     what was removed) is kept.
$s16 = Fixture 'Rc16000000000'; $late = { param($sp) [IO.File]::AppendAllText((Join-Path $sp 'deploy\blob.bin'), 'x') }
$r = Run @{ Source = $s16; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; BeforeRemove = $late }
Check 'a source changed during the removal: it stays with its new bytes; the zip is kept' ($r.code -eq 3 -and $r.out -match 'SOURCE CHANGED during the removal' -and (Test-Path (Join-Path $s16 'deploy\blob.bin')) -and (Get-Item (Join-Path $s16 'deploy\blob.bin')).Length -eq 3001 -and (Test-Path (Join-Path $dest 'Rc16000000000.zip'))) $r.out
$p16 = @(Import-Csv (Join-Path $dest 'ARCHIVE-INDEX.csv') | Where-Object { $_.source -eq $s16 })
Check 'a removal that stopped part-way has a partial index row' ($p16.Count -eq 1 -and $p16[0].status -eq 'partial' -and [int]$p16[0].files_removed -ge 1 -and [int]$p16[0].files_removed -lt 3) ($p16 | ConvertTo-Json -Compress)
# 17. A file that appears in the source after the check stays, with its folder.
$s17 = Fixture 'Rc17000000000'; $add = { param($sp) [IO.File]::WriteAllText((Join-Path $sp 'deploy\new.csv'), 'new') }
$r = Run @{ Source = $s17; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; BeforeRemove = $add }
Check 'a file that appears after the check stays' ($r.code -eq 3 -and $r.out -match 'appeared in the source' -and (Test-Path (Join-Path $s17 'deploy\new.csv')) -and @(Get-ChildItem $s17 -Recurse -File).Count -eq 1) $r.out
# 18. A file added before the check (after the manifest) is also caught by it: nothing removed.
$s18 = Fixture 'Rc18000000000'; $add2 = { param($zp) [IO.File]::WriteAllText((Join-Path $s18 'extra.csv'), 'extra') }
$r = Run @{ Source = $s18; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterZip = $add2 }
Check 'a file added after the manifest: nothing removed' ($r.code -eq 3 -and $r.out -match 'new extra.csv' -and @(Get-ChildItem $s18 -Recurse -File).Count -eq 4) $r.out
# 19. Codex P1 4562087122: while a file is held for its check, a rename-and-replace at its path must be refused (no sharing),
#     and the delete goes through the handle; every archived file is removed and nothing unarchived is created or deleted.
$s19 = Fixture 'Rc19000000000'; $global:swap19 = $null
$swap = { param($p) if (-not $global:swap19) { try { [IO.File]::Move($p, "$p.moved"); [IO.File]::WriteAllText($p, 'replacement'); $global:swap19 = 'done' } catch { $global:swap19 = 'refused' } } }
$r = Run @{ Source = $s19; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; DuringRemove = $swap }
Check 'a rename-and-replace during the removal is refused; every archived file goes, nothing else' ($r.code -eq 0 -and $global:swap19 -eq 'refused' -and -not (Test-Path $s19) -and (Test-Path (Join-Path $dest 'Rc19000000000.zip'))) "code=$($r.code) swap=$($global:swap19) $($r.out)"
# 20. Codex P2 4562087134: the zip's creation fails after the manifest was written (a source file locked): the run removes
#     its own manifest and partial zip, the source stays, and a retry is not refused (create-only).
$s20 = Fixture 'Rc20000000000'; $global:lock20 = $null
$lock = { param($sp) $global:lock20 = [IO.File]::Open((Join-Path $sp 'equity.csv'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None) }
$r = Run @{ Source = $s20; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; BeforeZip = $lock }
if ($global:lock20) { $global:lock20.Dispose() }
Check 'a failed zip leaves no zip or manifest; the source stays' ($r.code -eq 3 -and $r.out -match 'ZIP FAILED' -and -not (Test-Path (Join-Path $dest 'Rc20000000000.zip')) -and -not (Test-Path (Join-Path $dest 'Rc20000000000.zip.manifest.csv')) -and @(Get-ChildItem $s20 -Recurse -File).Count -eq 3) $r.out
$r = Run @{ Source = $s20; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'the retry after a failed zip archives normally' ($r.code -eq 0 -and -not (Test-Path $s20)) $r.out
# 21-22 (Claude-Mac 6850291527): a read-only source file is archived and removed through its handle like any other; and an
#     unexpected failure during the removal writes the partial row and exits 3, never a bare throw.
$s21 = Fixture 'Rc21000000000'; foreach ($ro in (Join-Path $s21 'equity.csv'), (Join-Path $s21 'deploy\blob.bin')) { Set-ItemProperty -LiteralPath $ro -Name IsReadOnly -Value $true }
$r = Run @{ Source = $s21; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'read-only source files are removed through the handle' ($r.code -eq 0 -and -not (Test-Path $s21)) $r.out
$s22 = Fixture 'Rc22000000000'; $global:n22 = 0
$boom = { param($p) $global:n22++; if ($global:n22 -eq 2) { throw 'simulated failure while removing' } }
$r = Run @{ Source = $s22; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; DuringRemove = $boom }
$p22 = @(Import-Csv (Join-Path $dest 'ARCHIVE-INDEX.csv') | Where-Object { $_.source -eq $s22 })
Check 'a failure during the removal writes the partial row and exits 3' ($r.code -eq 3 -and $r.out -match 'REMOVAL FAILED' -and $p22.Count -eq 1 -and $p22[0].status -eq 'partial' -and [int]$p22[0].files_removed -eq 1 -and @(Get-ChildItem $s22 -Recurse -File).Count -eq 2) "$($r.out) | $($p22 | ConvertTo-Json -Compress)"
# 23 (Codex P1 4562193968): another run archives a folder of the same name into the same destination between this run's
#     create-only check and its reservation: this run refuses (exit 2), its source stays, and the other run's verified zip
#     and manifest are untouched.
$otherDir = Join-Path $Work 'other'; $null = New-Item -ItemType Directory $otherDir
$sA = Join-Path $otherDir 'Rrace00000000'; $null = Copy-Item -Recurse (Fixture 'Rracetemplate0') $sA
$sB = Fixture 'Rrace00000000'
$global:raceA = $null
$race = { param($sp) $global:raceA = Run @{ Source = $sA; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty } }
$r = Run @{ Source = $sB; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterCheck = $race }
$winnerZipPath = Join-Path $dest 'Rrace00000000.zip'; $winnerOk = $false
if (Test-Path $winnerZipPath) { $openedArchive = [IO.Compression.ZipFile]::OpenRead($winnerZipPath); try { $winnerOk = (@($openedArchive.Entries | Where-Object { -not $_.FullName.EndsWith('/') }).Count -eq 3) } finally { $openedArchive.Dispose() } }
Check 'a run that loses the race refuses and leaves the winner''s zip and manifest' ($global:raceA.code -eq 0 -and $r.code -eq 2 -and $r.out -match 'created by another run' -and $winnerOk -and (Test-Path "$winnerZipPath.manifest.csv") -and @(Get-ChildItem $sB -Recurse -File).Count -eq 3) "A=$($global:raceA.code) B=$($r.code) $($r.out)"
# 25 (Codex P1 4562193968, ownership): a zip of the same name (no manifest) appears after the check: this run reserves its
#     manifest, cannot move its zip into place, and removes only its own temporary zip and manifest; the other zip stays.
$s25 = Fixture 'Rc25000000000'; $foreign = Join-Path $dest 'Rc25000000000.zip'
$plant = { param($sp) [IO.File]::WriteAllText($foreign, 'not ours') }
$r = Run @{ Source = $s25; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; AfterCheck = $plant }
Check 'a zip that is not this run''s is never removed by its cleanup' ($r.code -eq 3 -and $r.out -match 'ZIP FAILED' -and (Test-Path $foreign) -and [IO.File]::ReadAllText($foreign) -eq 'not ours' -and -not (Test-Path "$foreign.manifest.csv") -and @(Get-ChildItem $dest -Filter 'Rc25000000000.zip.*.partial').Count -eq 0 -and @(Get-ChildItem $s25 -Recurse -File).Count -eq 3) $r.out
# 24 (Codex P2 4562193985): a hidden subfolder is archived and removed like any other; the run ends with its index row.
$s24 = Fixture 'Rc24000000000'; $hid = New-Item -ItemType Directory (Join-Path $s24 'deploy\.cache'); [IO.File]::WriteAllText((Join-Path $hid.FullName 'state.json'), '{}'); $hid.Attributes = $hid.Attributes -bor [IO.FileAttributes]::Hidden
$r = Run @{ Source = $s24; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a hidden subfolder is removed and the run completes' ($r.code -eq 0 -and -not (Test-Path $s24) -and $r.out -match 'indexed in') $r.out
# 26-27 (Codex P2 4562628146): a named NTFS stream is never lost. A source holding one is refused before any write; one
#     added after the check stops the removal at that file, which stays with its stream.
$s26 = Fixture 'Rc26000000000'; Set-Content -LiteralPath (Join-Path $s26 'equity.csv') -Stream 'note' -Value 'kept'
$r = Run @{ Source = $s26; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a source file with a named stream refuses before any write' ($r.code -eq 2 -and $r.out -match 'NTFS stream' -and -not (Test-Path (Join-Path $dest 'Rc26000000000.zip')) -and -not (Test-Path (Join-Path $dest 'Rc26000000000.zip.manifest.csv')) -and (Get-Content -LiteralPath (Join-Path $s26 'equity.csv') -Stream 'note') -eq 'kept') $r.out
$s27 = Fixture 'Rc27000000000'; $addStream = { param($sp) Set-Content -LiteralPath (Join-Path $sp 'deploy\blob.bin') -Stream 'late' -Value 'added after the check' }
$r = Run @{ Source = $s27; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty; BeforeRemove = $addStream }
Check 'a named stream added after the check stops the removal; the file keeps it' ($r.code -eq 3 -and (Test-Path (Join-Path $s27 'deploy\blob.bin')) -and (Get-Content -LiteralPath (Join-Path $s27 'deploy\blob.bin') -Stream 'late') -eq 'added after the check') $r.out
# 28 (found by Ops 11-13 before the first real batch folder): a source over 2 GiB. [Math]::Max(1, $bytes) bound to the Int32
#     overload when $bytes came from a variable, so the "verified" line threw for every folder over 2 GiB (after the zip
#     was verified, before the removal). One 2.2 GB file (SetLength: zeros, fast to hash and zip) and one small one.
$s28 = Join-Path $Work 'Rbig000000000'; $null = New-Item -ItemType Directory $s28
$big = [IO.File]::Create((Join-Path $s28 'big.bin')); try { $big.SetLength(2.2GB) } finally { $big.Dispose() }
[IO.File]::WriteAllText((Join-Path $s28 'small.csv'), "a,b`r`n1,2`r`n")
$r = Run @{ Source = $s28; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a source over 2 GiB is archived and removed' ($r.code -eq 0 -and $r.out -match 'verified: 2 files' -and -not (Test-Path $s28)) $r.out
Remove-Item -LiteralPath (Join-Path $dest 'Rbig000000000.zip') -Force -ErrorAction SilentlyContinue
# 29 (Claude-Mac 6852429131: a fixture over 2 GiB and one over 4 GiB stay in the suite): a single 4.3 GB file needs zip64;
#     it is archived, read back with its full length, and removed.
$s29 = Join-Path $Work 'Rhuge00000000'; $null = New-Item -ItemType Directory $s29
$huge = [IO.File]::Create((Join-Path $s29 'huge.bin')); try { $huge.SetLength(4.3GB) } finally { $huge.Dispose() }
$r = Run @{ Source = $s29; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
$len29 = 0; $z29 = Join-Path $dest 'Rhuge00000000.zip'
if (Test-Path $z29) { $za29 = [IO.Compression.ZipFile]::OpenRead($z29); try { $len29 = ($za29.Entries | Where-Object { $_.FullName -eq 'huge.bin' }).Length } finally { $za29.Dispose() } }
Check 'a single file over 4 GiB (zip64) is archived with its full length and removed' ($r.code -eq 0 -and $len29 -eq [long](4.3GB) -and -not (Test-Path $s29)) "code=$($r.code) entry=$len29 $($r.out)"
Remove-Item -LiteralPath $z29 -Force -ErrorAction SilentlyContinue
# 30 (Codex P2 4563002091 on #333; Claude-Mac goatai#2750 6860158244): EVERY path gets the extended form, a UNC one the
#     \\?\UNC\ form, long or short; an extended path stays as it is.
$longLocal = 'C:\' + ('a' * 250) + '\f.csv'; $longUnc = '\\server\share\' + ('b' * 250) + '\f.csv'
Check 'every path gets the extended form, UNC ones \\?\UNC\, long or short' ([ZipArchiveStreams3]::ExtendedPath('C:\short\f.csv') -eq '\\?\C:\short\f.csv' -and [ZipArchiveStreams3]::ExtendedPath('\\server\share\f.csv') -eq '\\?\UNC\server\share\f.csv' -and [ZipArchiveStreams3]::ExtendedPath($longLocal) -eq ('\\?\' + $longLocal) -and [ZipArchiveStreams3]::ExtendedPath($longUnc) -eq ('\\?\UNC\server\share\' + ('b' * 250) + '\f.csv') -and [ZipArchiveStreams3]::ExtendedPath('\\?\C:\x') -eq '\\?\C:\x') "short -> $([ZipArchiveStreams3]::ExtendedPath('C:\short\f.csv'))"
# 31 (found by the first batch, 11-13 12:54Z: 2,799 empty folders in one run folder): .NET Framework names a zip's directory
#     entries with backslashes, and the verify skipped only names ending in '/', so every empty folder read as an "extra
#     entry" and the run stopped (safely: zip deleted, source untouched). A source with empty folders, one nested, is archived
#     and removed, and the zip keeps their entries.
$s31 = Fixture 'Rc31000000000'; $null = New-Item -ItemType Directory (Join-Path $s31 'leftover_xml\Optimization Run') -Force; $null = New-Item -ItemType Directory (Join-Path $s31 'empty') -Force
$r = Run @{ Source = $s31; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
$dirs31 = @(); $z31 = Join-Path $dest 'Rc31000000000.zip'
if (Test-Path $z31) { $za31 = [IO.Compression.ZipFile]::OpenRead($z31); try { $dirs31 = @($za31.Entries | Where-Object { $_.FullName.Replace('\', '/').EndsWith('/') } | ForEach-Object { $_.FullName.Replace('\', '/') }) } finally { $za31.Dispose() } }
Check 'a source with empty folders is archived and removed; the zip keeps them' ($r.code -eq 0 -and -not (Test-Path $s31) -and $dirs31 -contains 'leftover_xml/Optimization Run/' -and $dirs31 -contains 'empty/') "code=$($r.code) dirs=$($dirs31 -join ',') $($r.out)"
# Claude-Mac 6853570441: an empty source folder exists again after an unzip.
$x31 = Join-Path $Work 'unzip31'; if (Test-Path $z31) { [IO.Compression.ZipFile]::ExtractToDirectory($z31, $x31) }
Check 'after an unzip the empty folders exist again, still empty' ((Test-Path -LiteralPath (Join-Path $x31 'leftover_xml\Optimization Run') -PathType Container) -and @(Get-ChildItem -LiteralPath (Join-Path $x31 'leftover_xml\Optimization Run') -Force).Count -eq 0 -and (Test-Path -LiteralPath (Join-Path $x31 'empty') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $x31 'equity.csv'))) "unzip: $(@(Get-ChildItem -LiteralPath $x31 -Recurse -Force -ErrorAction SilentlyContinue).Count) items"
# 32-39 (Claude-Mac goatai#2750 6860158244; the first G: batch met a file literally named NUL in an old worktree copy,
#     11-13 16:57Z): a reserved device name or a name ending in a dot or space, as a file or a folder, anywhere in the source,
#     refuses before any write; the odd entry and every other file stay. Fixtures are written through \\?\ paths.
$odd = [ordered]@{ 32 = 'NUL'; 33 = 'deploy\nul.txt'; 34 = 'deploy\EURUSD\COM1.log'; 35 = 'deploy\aux'; 36 = 'a.'; 37 = 'deploy\b '; 38 = 'con\'; 39 = 'deploy\x.\' }
foreach ($e in $odd.GetEnumerator()) {   # (an int key on an ordered dictionary indexes by POSITION, so no $odd[$n])
  $n = $e.Key; $rel = $e.Value; $sx = Fixture "Rodd$n"; $x = "\\?\$sx\$rel"
  if ($rel.EndsWith('\')) { [void][IO.Directory]::CreateDirectory($x); [IO.File]::WriteAllText($x + 'in.txt', 'inside') } else { [IO.File]::WriteAllText($x, 'odd name') }
  $r = Run @{ Source = $sx; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
  $kept = if ($rel.EndsWith('\')) { [IO.File]::Exists($x + 'in.txt') } else { [IO.File]::Exists($x) -and [IO.File]::ReadAllText($x) -eq 'odd name' }
  Check "a source holding '$rel' refuses before any write; everything stays" ($r.code -eq 2 -and $r.out -match 'reserved device name' -and $kept -and [IO.Directory]::GetFiles("\\?\$sx", '*', 'AllDirectories').Count -eq 4 -and -not (Test-Path (Join-Path $dest "Rodd$n.zip")) -and -not (Test-Path (Join-Path $dest "Rodd$n.zip.manifest.csv"))) $r.out
  if ([IO.Directory]::Exists("\\?\$sx")) { [IO.Directory]::Delete("\\?\$sx", $true) }
}
# 40. The stream probe reads a file named NUL as the file (no throw): every path takes the extended form.
$s40 = Fixture 'Rc40000000000'; [IO.File]::WriteAllText("\\?\$s40\NUL", 'redirected stderr')
$p40 = $null; try { $p40 = 'none'; $n40 = [ZipArchiveStreams3]::FirstNamed((Join-Path $s40 'NUL')); if ($n40) { $p40 = $n40 } } catch { $p40 = "THREW: $($_.Exception.Message)" }
Check 'the stream probe reads a file named NUL as the file' ($p40 -eq 'none') $p40
if ([IO.Directory]::Exists("\\?\$s40")) { [IO.Directory]::Delete("\\?\$s40", $true) }
# 41-43. A source or destination path THROUGH such a name refuses: GetFullPath trims '...\Rdotp.' to '...\Rdotp' and
#     '...\Rmid.\inner' to '...\Rmid\inner', so the old tool archived and removed a DIFFERENT, real folder. Both stay.
$real41 = Fixture 'Rdotp'; $s41 = Join-Path $Work 'Rdotp.'; [void][IO.Directory]::CreateDirectory("\\?\$s41"); [IO.File]::WriteAllText("\\?\$s41\only.csv", 'dot folder')
$r = Run @{ Source = $s41; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a source path ending in a dot refuses; the folder it would trim to stays' ($r.code -eq 2 -and $r.out -match 'reserved device name' -and @(Get-ChildItem $real41 -Recurse -File).Count -eq 3 -and [IO.File]::Exists("\\?\$s41\only.csv") -and -not (Test-Path (Join-Path $dest 'Rdotp.zip'))) $r.out
$real42 = Fixture 'Rmid\inner'; $s42 = Join-Path $Work 'Rmid.\inner'; [void][IO.Directory]::CreateDirectory("\\?\$s42"); [IO.File]::WriteAllText("\\?\$s42\only.csv", 'dot parent')
$r = Run @{ Source = $s42; DestRoot = $dest; RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a source path through a dot-ending folder refuses; the folder it would trim to stays' ($r.code -eq 2 -and $r.out -match 'reserved device name' -and @(Get-ChildItem $real42 -Recurse -File).Count -eq 3 -and [IO.File]::Exists("\\?\$s42\only.csv") -and -not (Test-Path (Join-Path $dest 'inner.zip'))) $r.out
$s43 = Fixture 'Rc43000000000'; $r = Run @{ Source = $s43; DestRoot = (Join-Path $Work 'archive \sub'); RemoveSource = $true; NeedsLive = $nlEmpty }
Check 'a destination path through a space-ending folder refuses; the source stays' ($r.code -eq 2 -and $r.out -match 'reserved device name' -and @(Get-ChildItem $s43 -Recurse -File).Count -eq 3) $r.out
foreach ($x in $s41, (Join-Path $Work 'Rmid.')) { if ([IO.Directory]::Exists("\\?\$x")) { [IO.Directory]::Delete("\\?\$x", $true) } }
$c1 = @(Import-Csv (Join-Path $dest 'ARCHIVE-INDEX.csv') | Where-Object { $_.source -eq $s1 })
Check 'a full removal has a complete index row' ($c1.Count -eq 1 -and $c1[0].status -eq 'complete' -and [int]$c1[0].files_removed -eq 3) ($c1 | ConvertTo-Json -Compress)
# ---- 44-56 (Claude-Mac goatai#3136 7668088558 ruling 2; Codex PC 7668147693): the citation refusal, the run-time needs-live
#      list, the physical-disk rule and the index row. 44: a sandbox copy of 12-12 21:40Z - 16 hold-ups under a suite hold-up
#      root; 7 of them cited by 196 result.json deals_path fields (49, 15, 15, 15, 34, 34, 34, as on the real research root)
#      and the matching mt5_report_path fields; a parity.json naming other ids; a result.json with no deals_path; one citing a
#      research-local deals file; a static needs-live list that names none of them (as the month-old list did).
function New-Holdup([string]$Root, [string]$Id) {
  $hd = Join-Path $Root $Id; $null = New-Item -ItemType Directory -Path (Join-Path $hd 'reports') -Force
  [IO.File]::WriteAllText((Join-Path $hd 'WS30 00001.deals.csv'), "time,deal`r`n1,2`r`n"); [IO.File]::WriteAllText((Join-Path $hd 'reports\WS30 00001.htm'), '<html></html>')
  return $hd
}
function Write-Result([string]$Dir, [string]$Leaf, [hashtable]$Fields) {
  $null = New-Item -ItemType Directory -Path $Dir -Force
  [IO.File]::WriteAllText((Join-Path $Dir "$Leaf.result.json"), ([pscustomobject]$Fields | ConvertTo-Json -Compress))
}
function Get-FileCount([string]$Dir) { if (-not (Test-Path -LiteralPath $Dir)) { return -1 }; return @(Get-ChildItem -LiteralPath $Dir -Recurse -File -Force).Count }
$cSuite = Join-Path $Work 'suite\1ce0sandbox\holdups'; $null = New-Item -ItemType Directory -Path $cSuite -Force
$cResearch = Join-Path $Work 'research'; $cCold = Join-Path $Work 'cold'
$cited7 = [ordered]@{ 'o6b2-parity-t3-b58-1212r3' = 49; 'o6b2-week-t3-b54-1212' = 15; 'o6b2-week-t3-b54-1212r2' = 15; 'o6b2-week-t3-b54-1212r3' = 15; 'o6b2-week-t3-b56-1212' = 34; 'o6b2-week-t3-b56-1212r2' = 34; 'o6b2-week-t3-b56-1212r3' = 34 }
$uncited9 = @('o6b2-week-t3-b54-12', 'o6b2-cu-old-1205', 'fex5-b57-t3-old1-1203', 'fex5-b57-t3-old2-1203', 'cal-t3-1201', 'cal-t3-1202', 'cal-t3-1203', 'smoke-t3-1130', 'bcs0x-probe-t3-1205')
foreach ($cid in @($cited7.Keys) + $uncited9) { $null = New-Holdup $cSuite $cid }
foreach ($ce in $cited7.GetEnumerator()) {
  for ($ci = 1; $ci -le $ce.Value; $ci++) {
    $alias = 'WS30 {0:D5}' -f $ci
    Write-Result (Join-Path $cResearch "o6-book2-1205\screen-w1207\$($ce.Key)") ('H{0:D5}' -f $ci) @{ status = 'ok'; alias = $alias; deals_path = (Join-Path $cSuite "$($ce.Key)\$alias.deals.csv"); mt5_report_path = (Join-Path $cSuite "$($ce.Key)\reports\$alias.htm") }
  }
}
Write-Result (Join-Path $cResearch 'o6-book2-1205\screen-proof\fail1') 'H00001' @{ status = 'ok'; deals_path = (Join-Path $cResearch 'o6-book2-1205\screen-proof\fail1\H00001.deals.csv') }
Write-Result (Join-Path $cResearch 'misc') 'no-path' @{ status = 'skipped' }
$null = New-Item -ItemType Directory -Path (Join-Path $cResearch 'o6-book2-1205\screen-w1207\parity-1212r3') -Force
[IO.File]::WriteAllText((Join-Path $cResearch 'o6-book2-1205\screen-w1207\parity-1212r3\parity.json'), (@{ kind = 'o6b2-parity-v1'; files = @(@{ catchup = 'o6b2-cu-u1'; file = 'WS30 00001' }, @{ catchup = 'o6b2-cu-u2'; file = 'WS30 00002' }) } | ConvertTo-Json -Depth 5))
$cNeedsLive = Join-Path $Work 'needs-live-20261113.txt'; [IO.File]::WriteAllText($cNeedsLive, "# the static list`r`n$(Join-Path $Work 'some-live-run')`r`n")
$cCommon = @{ DestRoot = $cCold; RemoveSource = $true; NeedsLive = $cNeedsLive; CitationsRoot = $cResearch; HoldupRoot = @(Join-Path $Work 'suite\*\holdups'); CitationsSkip = @(); DiskOf = (New-DiskView @($cCold)) }
$cRefused = 0; $cNamed = 0; $cIntact = 0; $cOuts = @()
foreach ($ce in $cited7.GetEnumerator()) {
  $hd = Join-Path $cSuite $ce.Key; $cBefore = Get-FileCount $hd
  $ca = $cCommon.Clone(); $ca.Source = $hd; $r = Run $ca; $cOuts += $r.out
  if ($r.code -eq 2 -and $r.out -match 'cited by research records') { $cRefused++ }
  if ($r.out -match ([regex]::Escape("$($ce.Key) ($($ce.Value))"))) { $cNamed++ }
  if ($cBefore -eq 2 -and (Get-FileCount $hd) -eq 2 -and -not (Test-Path (Join-Path $cCold "$($ce.Key).zip")) -and -not (Test-Path (Join-Path $cCold "$($ce.Key).zip.manifest.csv"))) { $cIntact++ }
}
Check '12-12 sandbox: the 7 cited hold-ups refuse (exit 2), each named with its citation count (49, 15, 15, 15, 34, 34, 34)' ($cRefused -eq 7 -and $cNamed -eq 7) "refused=$cRefused named=$cNamed | $($cOuts[0])"
Check '12-12 sandbox: the 7 cited hold-ups stay exactly where they are, every file; no zip or manifest' ($cIntact -eq 7) "intact=$cIntact"
$cDone = 0
foreach ($cu in $uncited9) { $hd = Join-Path $cSuite $cu; $ca = $cCommon.Clone(); $ca.Source = $hd; $r = Run $ca; if ($r.code -eq 0 -and -not (Test-Path -LiteralPath $hd) -and (Test-Path (Join-Path $cCold "$cu.zip"))) { $cDone++ } else { "      ($cu) $($r.out)" } }
Check 'positive control: the 9 uncited hold-ups (one a prefix of a cited id) are archived to the other disk and removed' ($cDone -eq 9) "done=$cDone"
$cIdx = Join-Path $cCold 'INDEX.csv'; $cRows = @(); $cRowsOk = 0; $cIdxText = ''
if (Test-Path $cIdx) { $cRows = @(Import-Csv -LiteralPath $cIdx); $cIdxText = [IO.File]::ReadAllText($cIdx) }
foreach ($cu in $uncited9) { $cr = @($cRows | Where-Object { $_.source -eq (Join-Path $cSuite $cu) }); if ($cr.Count -eq 1 -and $cr[0].path -eq (Join-Path $cCold "$cu.zip") -and $cr[0].cited_by -like 'none:*' -and $cr[0].files -eq '2' -and $cr[0].manifest_sha256 -cmatch '^[0-9a-f]{64}$' -and $cr[0].archived_utc -cmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$') { $cRowsOk++ } }
Check 'positive control: each has its INDEX.csv row (path, source, cited_by none) in archive-copy form; no row for a refused one' ($cRowsOk -eq 9 -and $cRows.Count -eq 9 -and $cIdxText.StartsWith("path,source,row,archived_utc,newest_utc,files,bytes,manifest_sha256,cited_by`n") -and $cIdxText.IndexOf("`r") -lt 0) "rows=$($cRows.Count) ok=$cRowsOk"
# 45-46. An unreadable or malformed citation file refuses, naming the file, before any write: a truncated result.json, a
#     deals_path that is not a string, a parity file that is not JSON.
$h45 = New-Holdup $cSuite 'uncited-45'
$cR45 = Join-Path $Work 'research45'; Write-Result (Join-Path $cR45 'a') 'fine' @{ deals_path = 'C:\nowhere\x.csv' }
[IO.File]::WriteAllText((Join-Path $cR45 'a\broken.result.json'), '{"deals_path": "C:\\x\\y.csv", ')
$ca = $cCommon.Clone(); $ca.Source = $h45; $ca.CitationsRoot = $cR45; $r = Run $ca
Check 'a malformed result.json refuses -RemoveSource, naming the file; the source stays, nothing written' ($r.code -eq 2 -and $r.out -match 'broken\.result\.json' -and (Get-FileCount $h45) -eq 2 -and -not (Test-Path (Join-Path $cCold 'uncited-45.zip'))) $r.out
$cR45b = Join-Path $Work 'research45b'; $null = New-Item -ItemType Directory -Path $cR45b; [IO.File]::WriteAllText((Join-Path $cR45b 'n.result.json'), '{"deals_path": 5}')
$ca = $cCommon.Clone(); $ca.Source = $h45; $ca.CitationsRoot = $cR45b; $r = Run $ca
Check 'a deals_path that is not a string refuses, naming the file' ($r.code -eq 2 -and $r.out -match 'deals_path of the citation file n\.result\.json' -and (Get-FileCount $h45) -eq 2) $r.out
$cR46 = Join-Path $Work 'research46'; $null = New-Item -ItemType Directory -Path $cR46; [IO.File]::WriteAllText((Join-Path $cR46 'parity-x.json'), '{ not json')
$ca = $cCommon.Clone(); $ca.Source = $h45; $ca.CitationsRoot = $cR46; $r = Run $ca
Check 'a malformed parity*.json refuses, naming the file' ($r.code -eq 2 -and $r.out -match 'parity-x\.json' -and (Get-FileCount $h45) -eq 2) $r.out
# 47. A parity.json-only citation (no result.json): a hold-up named by id refuses, one named by a path under its hold-up root
#     refuses; a hold-up whose id is only a prefix of both (joined by '-') is not cited and is archived.
$h47a = New-Holdup $cSuite 'parity-only-a'; $h47b = New-Holdup $cSuite 'parity-only-b'; $h47c = New-Holdup $cSuite 'parity-only'
$cR47 = Join-Path $Work 'research47'; $null = New-Item -ItemType Directory -Path (Join-Path $cR47 'p') -Force
[IO.File]::WriteAllText((Join-Path $cR47 'p\parity.json'), (@{ kind = 'o6b2-parity-v1'; files = @(@{ catchup = 'parity-only-a'; file = 'WS30 00001' }, @{ catchup = 'x'; deals = "$h47b\WS30 00001.deals.csv" }) } | ConvertTo-Json -Depth 5))
$ca = $cCommon.Clone(); $ca.Source = $h47a; $ca.CitationsRoot = $cR47; $r = Run $ca
Check 'a hold-up named by id only in a parity.json refuses (1 citation)' ($r.code -eq 2 -and $r.out -match 'parity-only-a \(1\)' -and (Get-FileCount $h47a) -eq 2) $r.out
$ca = $cCommon.Clone(); $ca.Source = $h47b; $ca.CitationsRoot = $cR47; $r = Run $ca
Check 'a hold-up named by a path in a parity.json refuses (1 citation)' ($r.code -eq 2 -and $r.out -match 'parity-only-b \(1\)' -and (Get-FileCount $h47b) -eq 2) $r.out
$ca = $cCommon.Clone(); $ca.Source = $h47c; $ca.CitationsRoot = $cR47; $r = Run $ca
Check 'an id that is only a prefix of named ids is not cited: archived and removed' ($r.code -eq 0 -and -not (Test-Path -LiteralPath $h47c) -and (Test-Path (Join-Path $cCold 'parity-only.zip'))) $r.out
# 48. Case and alias: three hold-ups cited through other spellings of their paths - a junction to the suite folder in upper
#     case with forward slashes; the \\?\ form with a '..' segment; and a source given by its 8.3 short name.
$cAliasJ = Join-Path $Work 'suite-alias'; $null = New-Item -ItemType Junction -Path $cAliasJ -Target (Join-Path $Work 'suite\1ce0sandbox')
$h48a = New-Holdup $cSuite 'alias-junction-1213'; $h48b = New-Holdup $cSuite 'alias-extended-1213'; $h48c = New-Holdup $cSuite 'Alias Short Name 1213'
$cR48 = Join-Path $Work 'research48'
Write-Result (Join-Path $cR48 'x') 'j1' @{ deals_path = (Join-Path $cAliasJ 'holdups\alias-junction-1213\WS30 00001.deals.csv').ToUpperInvariant().Replace('\', '/') }
Write-Result (Join-Path $cR48 'x') 'e1' @{ deals_path = ('\\?\' + (Join-Path $cSuite 'alias-extended-1213\reports\..\WS30 00001.deals.csv')) }
Write-Result (Join-Path $cR48 'x') 's1' @{ deals_path = (Join-Path $cSuite 'Alias Short Name 1213\WS30 00001.deals.csv') }
$ca = $cCommon.Clone(); $ca.Source = $h48a; $ca.CitationsRoot = $cR48; $r = Run $ca
Check 'a citation through a junction alias, upper case, forward slashes still refuses' ($r.code -eq 2 -and $r.out -match 'alias-junction-1213 \(1\)' -and (Get-FileCount $h48a) -eq 2) $r.out
$ca = $cCommon.Clone(); $ca.Source = $h48b; $ca.CitationsRoot = $cR48; $r = Run $ca
Check 'a citation in the \\?\ form with a .. segment still refuses' ($r.code -eq 2 -and $r.out -match 'alias-extended-1213 \(1\)' -and (Get-FileCount $h48b) -eq 2) $r.out
$cShort48 = (New-Object -ComObject Scripting.FileSystemObject).GetFolder($h48c).ShortPath
if ($cShort48 -ne $h48c) {   # a volume with 8.3 names off (a CI runner's temp disk can be one) has no short form to test
  $ca = $cCommon.Clone(); $ca.Source = $cShort48; $ca.CitationsRoot = $cR48; $r = Run $ca
  Check 'a source given by its 8.3 short name is still matched to its citation' ($r.code -eq 2 -and $r.out -match 'Alias Short Name 1213 \(1\)' -and (Get-FileCount $h48c) -eq 2) $r.out
} else { 'SKIP  a source given by its 8.3 short name: this volume makes no 8.3 names' }
cmd /c "rmdir `"$cAliasJ`""
# 49. The physical-disk rule with the REAL disk reader (Get-Partition): a destination on the source's disk refuses
#     -RemoveSource before any write; copy-only to the same disk is unchanged (archived, the source stays, no index row).
$h49 = New-Holdup $cSuite 'same-disk-1213'; $cSame = Join-Path $Work 'same-disk-dest'
$ca = $cCommon.Clone(); $ca.Source = $h49; $ca.DestRoot = $cSame; $ca.DiskOf = $null; $r = Run $ca
Check 'a same-disk destination refuses -RemoveSource (real disk reader); nothing written, the source stays' ($r.code -eq 2 -and $r.out -match 'another physical disk' -and -not (Test-Path $cSame) -and (Get-FileCount $h49) -eq 2) $r.out
$r = Run @{ Source = $h49; DestRoot = $cSame; DiskOf = $null }
Check 'copy-only to the same disk is unchanged: archived, the source stays, no index row' ($r.code -eq 0 -and (Test-Path (Join-Path $cSame 'same-disk-1213.zip')) -and (Get-FileCount $h49) -eq 2 -and -not (Test-Path (Join-Path $cSame 'INDEX.csv'))) $r.out
# 50. The real disk reader on another disk, in a dry run (nothing is written there): the first mounted letter from G: on
#     whose disk differs from C:'s (never D:, E: or F:).
$cDiskC = @(Get-Partition -DriveLetter C)[0].DiskNumber; $cOther = $null
foreach ($dl in [char[]]'GHIJKLMNOPQRSTUVWXYZ') { try { $pp = @(Get-Partition -DriveLetter $dl -ErrorAction Stop)[0]; if ($pp.DiskNumber -ne $cDiskC) { $cOther = $dl; break } } catch { $null = $_ } }
if ($cOther) {
  $cOtherDest = "${cOther}:\zip-archive-test-" + [Guid]::NewGuid().ToString('N')
  $ca = $cCommon.Clone(); $ca.Source = (New-Holdup $cSuite 'other-disk-dry-1213'); $ca.DestRoot = $cOtherDest; $ca.DiskOf = $null; $ca.DryRun = $true; $r = Run $ca
  Check "the real disk reader passes a destination on another disk ($cOther`:) in a dry run; nothing is written there" ($r.code -eq 0 -and $r.out -match 'DRY RUN' -and -not (Test-Path -LiteralPath $cOtherDest)) $r.out
} else { 'SKIP  the real disk reader on another disk: no other disk is mounted' }
# 51-52. The index: one already there that is not in archive-copy form refuses before any write; one that breaks after the
#     zip (before the row) stops the removal: exit 3, nothing removed, the verified zip and manifest kept.
$cCold51 = Join-Path $Work 'cold51'; $null = New-Item -ItemType Directory -Path $cCold51; [IO.File]::WriteAllText((Join-Path $cCold51 'INDEX.csv'), "path,source`n")
$h51 = New-Holdup $cSuite 'index-form-1213'; $ca = $cCommon.Clone(); $ca.Source = $h51; $ca.DestRoot = $cCold51; $ca.DiskOf = (New-DiskView @($cCold51)); $r = Run $ca
Check 'an INDEX.csv not in archive-copy form refuses -RemoveSource before any write' ($r.code -eq 2 -and $r.out -match 'cannot take this archive' -and -not (Test-Path (Join-Path $cCold51 'index-form-1213.zip')) -and (Get-FileCount $h51) -eq 2) $r.out
$h52 = New-Holdup $cSuite 'index-late-1213'; $cCold52 = Join-Path $Work 'cold52'
$cSpoil = { param($zp) [IO.File]::WriteAllText((Join-Path (Split-Path $zp -Parent) 'INDEX.csv'), 'not an index') }
$ca = $cCommon.Clone(); $ca.Source = $h52; $ca.DestRoot = $cCold52; $ca.DiskOf = (New-DiskView @($cCold52)); $ca.AfterZip = $cSpoil; $r = Run $ca
Check 'an index row that cannot be written after the zip: exit 3, nothing removed, the verified zip and manifest kept' ($r.code -eq 3 -and $r.out -match 'INDEX FAILED' -and (Get-FileCount $h52) -eq 2 -and (Test-Path (Join-Path $cCold52 'index-late-1213.zip')) -and (Test-Path (Join-Path $cCold52 'index-late-1213.zip.manifest.csv')) -and -not (Test-Path (Join-Path $cCold52 'ARCHIVE-INDEX.csv'))) $r.out
# 53-55. Closed folders and files are never opened (a malformed file in each would refuse): the -CitationsSkip folder, a
#     sealed folder, a holdout folder, a copy of the sealed bcs1 b02 hold-up, and a sealed parity file; a link inside the
#     citations root refuses; a missing citations root refuses.
$cR53 = Join-Path $Work 'research53'
foreach ($cl in 'loser-model\backcast-s0\b61-1211\s1-run\b09', 'o6\sealed-w1207', 'o6\holdout-set', 'o6\proof\holdups\bcs1-b02-t3-1211') { $null = New-Item -ItemType Directory -Path (Join-Path $cR53 $cl) -Force; [IO.File]::WriteAllText((Join-Path $cR53 "$cl\x.result.json"), '{ broken') }
[IO.File]::WriteAllText((Join-Path $cR53 'o6\parity-sealed.json'), '{ broken')
$h53 = New-Holdup $cSuite 'closed-1213'; $ca = $cCommon.Clone(); $ca.Source = $h53; $ca.CitationsRoot = $cR53; $ca.CitationsSkip = @('loser-model\backcast-s0\*\s1-run\b09'); $r = Run $ca
Check 'closed folders and files are never opened, only counted (5); the uncited source is archived' ($r.code -eq 0 -and $r.out -match '5 closed folder' -and -not (Test-Path -LiteralPath $h53)) $r.out
$cR54 = Join-Path $Work 'research54'; $null = New-Item -ItemType Directory -Path $cR54; $cLink54 = Join-Path $cR54 'elsewhere'; $null = New-Item -ItemType Junction -Path $cLink54 -Target $cR45
$h54 = New-Holdup $cSuite 'link-1213'; $ca = $cCommon.Clone(); $ca.Source = $h54; $ca.CitationsRoot = $cR54; $r = Run $ca
Check 'a link inside the citations root refuses' ($r.code -eq 2 -and $r.out -match 'holds a link' -and (Get-FileCount $h54) -eq 2) $r.out
cmd /c "rmdir `"$cLink54`""
$ca = $cCommon.Clone(); $ca.Source = $h54; $ca.CitationsRoot = (Join-Path $Work 'no-such-research'); $r = Run $ca
Check 'a missing citations root refuses' ($r.code -eq 2 -and $r.out -match 'cannot be read' -and (Get-FileCount $h54) -eq 2) $r.out
# 57-58 (Codex PC goatai#3136 7669478830 (1); PR finding 4903061375): a junction AS the cited file's own folder is followed,
#     not only one above it: one pointing at the hold-up itself, and one pointing at it that is reached through a junction above.
$h57 = New-Holdup $cSuite 'term-junction-1213'; $cTermJ = Join-Path $Work 'term-alias'; $null = New-Item -ItemType Junction -Path $cTermJ -Target $h57
$cR57 = Join-Path $Work 'research57'; Write-Result (Join-Path $cR57 'x') 't1' @{ deals_path = (Join-Path $cTermJ 'WS30 00001.deals.csv') }
$ca = $cCommon.Clone(); $ca.Source = $h57; $ca.CitationsRoot = $cR57; $r = Run $ca
Check 'a citation through a junction AS the cited folder (the hold-up itself) refuses; every file stays' ($r.code -eq 2 -and $r.out -match 'term-junction-1213 \(1\)' -and (Get-FileCount $h57) -eq 2 -and -not (Test-Path (Join-Path $cCold 'term-junction-1213.zip'))) $r.out
$h58 = New-Holdup $cSuite 'term-junction-up-1213'; $cLinks58 = Join-Path $Work 'links58'; $null = New-Item -ItemType Directory -Path $cLinks58
$cTerm58 = Join-Path $cLinks58 'term2'; $null = New-Item -ItemType Junction -Path $cTerm58 -Target $h58
$cUp58 = Join-Path $Work 'up58'; $null = New-Item -ItemType Junction -Path $cUp58 -Target $cLinks58
$cR58 = Join-Path $Work 'research58'; Write-Result (Join-Path $cR58 'x') 'u1' @{ mt5_report_path = (Join-Path $cUp58 'term2\WS30 00001.htm') }
$ca = $cCommon.Clone(); $ca.Source = $h58; $ca.CitationsRoot = $cR58; $r = Run $ca
Check 'a citation through a junction above AND a junction as the cited folder refuses; every file stays' ($r.code -eq 2 -and $r.out -match 'term-junction-up-1213 \(1\)' -and (Get-FileCount $h58) -eq 2) $r.out
foreach ($jl in $cTermJ, $cUp58, $cTerm58) { cmd /c "rmdir `"$jl`"" }
# 59-62 (Codex PC 7669478830 (2)): the citation set is built again after the zip verifies and before the index row and any
#     removal. A citation written after the zip (AfterZip), a citation file that turns unreadable after the zip, and a
#     citation file written while the final check runs (AfterFinalScan) each stop the run with exit 3: the zip and manifest
#     this run made deleted, every source file in place, no index row. The positive control passes the final check.
$h59 = New-Holdup $cSuite 'late-cite-1213'; $cR59 = Join-Path $Work 'research59'; Write-Result (Join-Path $cR59 'a') 'other' @{ deals_path = 'C:\nowhere\x.csv' }
$cCold59 = Join-Path $Work 'cold59'
$cLate59 = { param($zp) [IO.File]::WriteAllText((Join-Path $cR59 'a\late.result.json'), ('{"deals_path": ' + ((Join-Path $h59 'WS30 00001.deals.csv') | ConvertTo-Json) + '}')) }
$ca = $cCommon.Clone(); $ca.Source = $h59; $ca.CitationsRoot = $cR59; $ca.DestRoot = $cCold59; $ca.DiskOf = (New-DiskView @($cCold59)); $ca.AfterZip = $cLate59; $r = Run $ca
Check 'a citation written after the zip stops it: exit 3, named, every file stays, the zip and manifest deleted, no index row' ($r.code -eq 3 -and $r.out -match 'CITED AFTER THE ZIP' -and $r.out -match 'late-cite-1213 \(1\)' -and (Get-FileCount $h59) -eq 2 -and -not (Test-Path (Join-Path $cCold59 'late-cite-1213.zip')) -and -not (Test-Path (Join-Path $cCold59 'late-cite-1213.zip.manifest.csv')) -and -not (Test-Path (Join-Path $cCold59 'INDEX.csv')) -and -not (Test-Path (Join-Path $cCold59 'ARCHIVE-INDEX.csv'))) $r.out
$h60 = New-Holdup $cSuite 'late-broken-1213'; $cR60 = Join-Path $Work 'research60'; Write-Result (Join-Path $cR60 'a') 'other' @{ deals_path = 'C:\nowhere\x.csv' }
$cCold60 = Join-Path $Work 'cold60'
$cBreak60 = { param($zp) [IO.File]::WriteAllText((Join-Path $cR60 'a\other.result.json'), '{ broken') }
$ca = $cCommon.Clone(); $ca.Source = $h60; $ca.CitationsRoot = $cR60; $ca.DestRoot = $cCold60; $ca.DiskOf = (New-DiskView @($cCold60)); $ca.AfterZip = $cBreak60; $r = Run $ca
Check 'a citation file that turns unreadable after the zip stops it: exit 3, named, every file stays, the zip deleted, no index row' ($r.code -eq 3 -and $r.out -match 'FINAL CITATION CHECK FAILED' -and $r.out -match 'other\.result\.json' -and (Get-FileCount $h60) -eq 2 -and -not (Test-Path (Join-Path $cCold60 'late-broken-1213.zip')) -and -not (Test-Path (Join-Path $cCold60 'INDEX.csv'))) $r.out
$h61 = New-Holdup $cSuite 'busy-writer-1213'; $cR61 = Join-Path $Work 'research61'; Write-Result (Join-Path $cR61 'a') 'other' @{ deals_path = 'C:\nowhere\x.csv' }
$cCold61 = Join-Path $Work 'cold61'
$cBusy61 = { param($sp) [IO.File]::WriteAllText((Join-Path $cR61 'a\new-run.result.json'), '{"deals_path": "C:\\nowhere\\y.csv"}') }
$ca = $cCommon.Clone(); $ca.Source = $h61; $ca.CitationsRoot = $cR61; $ca.DestRoot = $cCold61; $ca.DiskOf = (New-DiskView @($cCold61)); $ca.AfterFinalScan = $cBusy61; $r = Run $ca
Check 'a citation file written while the final check runs stops it: exit 3, every file stays, the zip deleted, no index row' ($r.code -eq 3 -and $r.out -match 'written, added or removed while the final check ran' -and (Get-FileCount $h61) -eq 2 -and -not (Test-Path (Join-Path $cCold61 'busy-writer-1213.zip')) -and -not (Test-Path (Join-Path $cCold61 'INDEX.csv'))) $r.out
$h62 = New-Holdup $cSuite 'final-ok-1213'; $cCold62 = Join-Path $Work 'cold62'
$ca = $cCommon.Clone(); $ca.Source = $h62; $ca.CitationsRoot = $cR61; $ca.DestRoot = $cCold62; $ca.DiskOf = (New-DiskView @($cCold62)); $r = Run $ca
Check 'positive control: an uncited source passes the final check (counts printed), is archived and removed, with its index row' ($r.code -eq 0 -and $r.out -match 'final citation check after the zip: 2 result\.json read' -and -not (Test-Path -LiteralPath $h62) -and (Test-Path (Join-Path $cCold62 'final-ok-1213.zip')) -and @(Import-Csv (Join-Path $cCold62 'INDEX.csv')).Count -eq 1) $r.out
Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
"RESULT: $(if ($fail) { "$fail FAILED" } else { 'all passed' })"
exit $fail
