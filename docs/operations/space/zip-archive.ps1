# Ops 2026-11-13: archive ONE folder as a zip by the per-file method (Claude-Mac goatai#2750 6845747846, 6846197081; Vince:
# "Ops needs to smartly manage space there"). Research run folders are 99% CSV and zip to about 10% (measured 6846190790).
#
#   1. refuse: a source or destination on E: or F: (Vince's own drives); a source on the needs-live list (or inside, or
#      containing, a listed path); a source holding a junction or symlink; an existing zip (create-only); an empty source;
#      a reserved device name or a name ending in a dot or space, in the source or on the source or destination path;
#      and with -RemoveSource only (Claude-Mac goatai#3136 7668088558 ruling 2; Codex PC 7668147693):
#      - a destination on the source's PHYSICAL disk (Get-Partition disk numbers; C: and G: are both disk 3 on this PC),
#        or a disk that cannot be read;
#      - an <DestRoot>\INDEX.csv that is not in archive-copy.ps1's form (it must take this archive's row, step 5a2);
#      - a source that research records cite, that holds a cited folder or lies inside one (the run-time needs-live list;
#        see "Citations" below), or a citation set that cannot be trusted (an unreadable or malformed citation file, a
#        link inside the citations root, a hold-up root that cannot be listed). The source stays exactly where it is.
#   2. hash every source file (SHA-256) into a manifest
#   3. zip to <DestRoot>\<leaf>.zip, the manifest beside it as <leaf>.zip.manifest.csv
#   4. open the zip and hash every entry; the entry set must equal the manifest and every hash must match; on any mismatch
#      the bad zip is deleted, the source is left untouched, exit 3
#   5. only with -RemoveSource (Codex on #332: a source written after the zip must never be deleted):
#      a. every source file is hashed again; any file that changed, went missing or appeared since the manifest deletes
#         the zip, removes nothing, exit 3;
#      a2. one row (path, source, row, archived_utc, newest_utc, files, bytes, manifest sha256, cited_by) is appended to
#         <DestRoot>\INDEX.csv in archive-copy.ps1's form and read back; if it cannot be, nothing is removed (the verified
#         zip and manifest are kept), exit 3;
#      b. each file is opened with read and delete rights and no sharing at all (nobody else can read, write, rename or
#         replace it meanwhile), hashed through that handle, and deleted THROUGH THAT HANDLE (never by path) only when it
#         still equals its manifest row; a file that changed stays, the removal stops there (the zip, which holds every
#         file removed so far, is kept; the index gets a 'partial' row), exit 3;
#      c. the empty folders go, and a 'complete' row is appended to <DestRoot>\ARCHIVE-INDEX.csv. A file that appeared
#         after a stays with its folders ('partial' row), exit 3.
#   A manifest or zip that fails while being written (disk full, an unreadable file) is removed by the run, exit 3.
# Exit 0 = archived (or planned with -DryRun), 2 = refused before any write, 3 = verification failed, the source changed
# (nothing of the changed source is removed) or the index row could not be written (nothing is removed).
#
# Citations (12-12 21:40Z: a -RemoveSource run zipped 16 suite hold-ups and removed them; 7 were cited by 196 research
# *.result.json deals_path fields, and the month-old static -NeedsLive list named none of them). With -RemoveSource the set
# of folders research records cite is built at run time, before any write:
#   - every *.result.json under -CitationsRoot: ONLY its deals_path and mt5_report_path fields are used. A field that is
#     present must be a path; the cited folder is the hold-up the file lies in (the child of a -HoldupRoot, else
#     <...>\holdups\<id>), otherwise the file's own folder;
#   - every parity*.json under -CitationsRoot: every string value that is a path under a hold-up root cites that hold-up,
#     and every string value naming a hold-up id as a whole word (no letter, digit, '-' or '_' joined to it) cites it;
#   - a folder or file with a protected name (sealed, held-out or holdout data, the sealed bcs1 b02/b09 hold-ups) and the
#     -CitationsSkip folders are never opened, only counted;
#   - paths are compared case-insensitively after '/', the \\?\ forms, '.', '..' and, through the file system, links,
#     subst drives and 8.3 names in the cited folder itself and every parent are resolved (each opened with no access
#     rights, for its final path only); the source itself is resolved in full. Anything protected is never opened; an
#     existing folder whose final path cannot be read refuses (an alias of it cannot be ruled out);
#   - the set is built twice: before any write, and again after the zip is verified and before the index row and any
#     removal (a citation written meanwhile refuses then, exit 3, the zip deleted); citation writers must be quiet from that
#     final check to the end of the removal, and a citation file written while the final check runs refuses the run.
# The cited folders form the run-time needs-live list; the static -NeedsLive list is still required with -RemoveSource and
# is checked as before, so the two are a union. Only counts and the refused folder ids with their citation counts print.
param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$DestRoot, [string]$NeedsLive = '',
      [switch]$RemoveSource, [switch]$DryRun,
      [string]$CitationsRoot = 'G:\GOAT-Build-Artifacts\claude-pc-ops\research',            # research records (-RemoveSource only)
      [string[]]$HoldupRoot = @('C:\Users\web\AppData\Local\GOAT Portfolio Desktop\suite\*\holdups'),   # wildcards resolved at run time
      [string[]]$CitationsSkip = @('loser-model\backcast-s0\*\s1-run\b09'),               # folders under -CitationsRoot never opened
      [scriptblock]$DiskOf = $null,         # TEST HOOK ONLY (the physical disk of a path; a production run reads Get-Partition)
      [scriptblock]$AfterZip = $null,       # TEST HOOK ONLY (corrupt or truncate the zip, or change a source file); a production run never passes it
      [scriptblock]$BeforeRemove = $null,   # TEST HOOK ONLY (change or add a source file between 5a and 5b); a production run never passes it
      [scriptblock]$BeforeZip = $null,      # TEST HOOK ONLY (make the zip's creation fail after the manifest is written)
      [scriptblock]$DuringRemove = $null,   # TEST HOOK ONLY (try to rename or replace a file while 5b holds it)
      [scriptblock]$AfterCheck = $null,     # TEST HOOK ONLY (another run takes the same zip and manifest names after the create-only check)
      [scriptblock]$AfterFinalScan = $null) # TEST HOOK ONLY (a citation writer writes while the final citation check runs)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
# Codex on #332 (P1, 4562087122): a verified file is deleted through the very handle it was hashed through, never by path, so
# a rename-and-replace at that path can never redirect the delete. SetFileInformationByHandle(FileDispositionInfo) marks the
# handle's own file; it goes when the handle closes.
if (-not ('ZipArchiveNative2' -as [type])) {
  Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class ZipArchiveNative2 {
  [StructLayout(LayoutKind.Sequential)] struct FileDispositionInfo { [MarshalAs(UnmanagedType.U1)] public bool DeleteFile; }
  [StructLayout(LayoutKind.Sequential)] struct FileDispositionInfoEx { public uint Flags; }
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetFileInformationByHandle(SafeFileHandle h, int infoClass, ref FileDispositionInfo info, int size);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetFileInformationByHandle(SafeFileHandle h, int infoClass, ref FileDispositionInfoEx info, int size);
  // Claude-Mac on #332 (6850291527): a read-only file refused the plain disposition. FileDispositionInfoEx (class 21) with
  // DELETE (0x1) | IGNORE_READONLY_ATTRIBUTE (0x10) deletes it through the same handle without changing its attribute by path.
  // Windows before 10 1809 has no class 21 (ERROR_INVALID_PARAMETER): the plain disposition is used there.
  public static void DeleteByHandle(SafeFileHandle h) {
    FileDispositionInfoEx x = new FileDispositionInfoEx(); x.Flags = 0x1 | 0x10;
    if (SetFileInformationByHandle(h, 21, ref x, Marshal.SizeOf(typeof(FileDispositionInfoEx)))) return;
    int err = Marshal.GetLastWin32Error();
    if (err != 87 && err != 1 && err != 50) throw new System.ComponentModel.Win32Exception(err);
    FileDispositionInfo i = new FileDispositionInfo(); i.DeleteFile = true;
    if (!SetFileInformationByHandle(h, 4, ref i, Marshal.SizeOf(typeof(FileDispositionInfo)))) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
  }
}
'@
}
# Codex on #332 (P2 4562628146): the zip holds and verifies only a file's unnamed data stream, and the handle delete removes
# every stream, so a named NTFS stream would be lost with no archived copy. As the product's run-folder archiver
# (controller/studio_run_folder_archive.alternate_streams), a source holding one is refused; FindFirstStreamW needs only
# attribute access, so it also reads a file that 5b holds with no sharing.
if (-not ('ZipArchiveStreams3' -as [type])) {
  Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices;
public static class ZipArchiveStreams3 {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct FindStreamData { public long StreamSize; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 296)] public string Name; }
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr FindFirstStreamW(string path, int level, out FindStreamData data, uint flags);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool FindNextStreamW(IntPtr h, out FindStreamData data);
  [DllImport("kernel32.dll")] static extern bool FindClose(IntPtr h);
  // Codex on #333 (P2 4563002091): a long path needs the extended form, and a UNC one the \\?\UNC\ form (\\?\ + \\server
  // is not a valid path). Claude-Mac goatai#2750 6860158244 (a file literally named NUL, 11-13): EVERY path takes the
  // extended form, not only long ones; a plain short path to such a file reaches the device and the probe throws.
  public static string ExtendedPath(string path) {
    if (path.StartsWith(@"\\?\")) return path;
    if (path.StartsWith(@"\\")) return @"\\?\UNC\" + path.Substring(2);
    return @"\\?\" + path;
  }
  // The first stream name other than ::$DATA, or null when the file has none.
  public static string FirstNamed(string path) {
    path = ExtendedPath(path);
    FindStreamData d; IntPtr h = FindFirstStreamW(path, 0, out d, 0);
    if (h == new IntPtr(-1)) { int e = Marshal.GetLastWin32Error(); if (e == 38) return null; throw new Win32Exception(e, "FindFirstStreamW " + path); }
    try { do { if (!string.Equals(d.Name, "::$DATA", StringComparison.OrdinalIgnoreCase)) return d.Name; } while (FindNextStreamW(h, out d)); return null; } finally { FindClose(h); }
  }
}
'@
}
function Say($m) { '{0:yyyy-MM-ddTHH:mm:ss}Z ZIP-ARCHIVE: {1}' -f [DateTime]::UtcNow, $m }
function Refuse($m) { Say "REFUSED: $m"; exit 2 }
function Sha([IO.Stream]$s) { $h = [Security.Cryptography.SHA256]::Create(); try { ([BitConverter]::ToString($h.ComputeHash($s)) -replace '-', '').ToLower() } finally { $h.Dispose() } }
# Claude-Mac goatai#2750 6860158244 (the first G: batch met a file literally named NUL, 11-13 16:57Z): Win32 resolves a plain
# path whose name is a reserved device name (CON PRN AUX NUL CONIN$ CONOUT$ COM0-9 LPT0-9, superscript 1-3 too, with or
# without an extension, any case) to the DEVICE, and trims a name ending in a dot or a space to a different name. The
# hashing, the zip and the removal here use plain paths, so such a name in the source, or anywhere on the source or
# destination path given (GetFullPath would trim it to another folder), is refused before any write.
$OddName = '^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[0-9¹²³]|LPT[0-9¹²³])(\..*)?$|[. ]$'
foreach ($p in $Source, $DestRoot) {
  foreach ($seg in ($p -split '[\\/]')) { if ($seg -and $seg -ne '.' -and $seg -ne '..' -and $seg -ne '?' -and $seg -match $OddName) { Refuse "the path $p has the segment '$seg', a reserved device name or a name ending in a dot or space" } }
}
# ---- Citations, the run-time needs-live list, the physical-disk rule and the index row (Claude-Mac goatai#3136 7668088558
# ruling 2; Codex PC 7668147693). The Cite functions read only; tests and probes may load them alone from this file's AST.
$CiteIndexHeader = 'path,source,row,archived_utc,newest_utc,files,bytes,manifest_sha256,cited_by'
function Test-CiteClosedName([string]$Name) {
  # A name the citation walk never opens (archive-copy.ps1's protected names, plus the sealed b09 hold-up): sealed data,
  # held-out or holdout data in any spelling (not inside a longer word), the sealed bcs1 b02 and b09 hold-ups.
  return ($Name -match '(?i)(sealed|(?<![a-z])(held|hold)[-_. ]?out|bcs1-b0[29]-t3-1211)')
}
function Initialize-CiteNative {
  # FinalPath: GetFinalPathNameByHandle on a folder opened with NO access rights (attributes only), so links, subst drives
  # and 8.3 names resolve; $null when it cannot be opened.
  if ('ZipArchiveCites1' -as [type]) { return }
  Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text; using Microsoft.Win32.SafeHandles;
public static class ZipArchiveCites1 {
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sa, uint disp, uint flags, IntPtr tmpl);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern uint GetFinalPathNameByHandleW(SafeFileHandle h, StringBuilder buf, uint len, uint flags);
  public static string FinalPath(string dir) {
    if (dir.Length == 2 && dir[1] == ':') dir += @"\";
    string p = dir.StartsWith(@"\\?\") ? dir : (dir.StartsWith(@"\\") ? @"\\?\UNC\" + dir.Substring(2) : @"\\?\" + dir);
    using (SafeFileHandle h = CreateFileW(p, 0, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero)) {
      if (h.IsInvalid) return null;
      StringBuilder sb = new StringBuilder(1024);
      uint n = GetFinalPathNameByHandleW(h, sb, (uint)sb.Capacity, 0);
      if (n >= (uint)sb.Capacity) { sb = new StringBuilder((int)n + 1); n = GetFinalPathNameByHandleW(h, sb, (uint)sb.Capacity, 0); if (n >= (uint)sb.Capacity) return null; }
      if (n == 0) return null;
      string r = sb.ToString();
      if (r.StartsWith(@"\\?\UNC\")) r = @"\\" + r.Substring(8); else if (r.StartsWith(@"\\?\")) r = r.Substring(4);
      return r.TrimEnd('\\');
    }
  }
}
'@
}
function ConvertTo-CiteLexical([string]$Path) {
  # '/' to '\', the \\?\ and \\?\UNC\ forms dropped, '.' and '..' resolved, no trailing '\'. Throws on a path that is not valid.
  $q = $Path.Trim().Replace('/', '\')
  if ($q.StartsWith('\\?\UNC\', [StringComparison]::OrdinalIgnoreCase)) { $q = '\\' + $q.Substring(8) } elseif ($q.StartsWith('\\?\')) { $q = $q.Substring(4) }
  return [IO.Path]::GetFullPath($q).TrimEnd('\')
}
function Join-CiteSegments([string[]]$Parts, [int]$Take) {
  # The first $Take segments as a path; a bare drive keeps its root backslash.
  $upTo = $Take - 1
  $joined = ($Parts[0..$upTo]) -join '\'
  if ($joined -match '^[A-Za-z]:$') { $joined += '\' }
  return $joined
}
function Test-CiteSkipped([string]$Lexical, [string]$RootLex, [string[]]$Skip) {
  # True when the path is, or lies inside, a -CitationsSkip folder under the citations root.
  if (-not $RootLex -or -not $Skip) { return $false }
  $pre = $RootLex + '\'
  if (-not $Lexical.StartsWith($pre, [StringComparison]::OrdinalIgnoreCase)) { return $false }
  $rel = $Lexical.Substring($pre.Length)
  foreach ($pat in $Skip) { if (-not $pat) { continue }; $inside = $pat.TrimEnd('\') + '\*'; if ($rel -like $pat -or $rel -like $inside) { return $true } }
  return $false
}
function Resolve-CiteFolder([string]$Lexical, [string]$RootLex, [string[]]$Skip) {
  # The canonical form of a lexical folder path: the deepest open folder on it - the folder itself, else its nearest parent
  # - is resolved through the file system (links, subst drives, 8.3 names); everything from the first closed segment (a
  # protected name or a -CitationsSkip folder) down is kept as written and never opened. A folder is opened only with no
  # access rights, for its final path. Codex PC goatai#3136 7669478830 (1) and the PR finding 4903061375: the cited folder
  # itself is resolved too, so a junction AS the cited file's own folder (not only above it) is followed. A folder that exists
  # but whose final path cannot be read sets $script:CiteUncertain, and the caller refuses: an alias of it cannot be ruled
  # out. Results are cached per run in $script:CiteFinal.
  if ($null -eq $script:CiteFinal) { $script:CiteFinal = @{} }
  $segs = $Lexical.Split('\')
  $last = $segs.Count - 1
  $minimum = 1; if ($Lexical.StartsWith('\\')) { $minimum = 4 }
  $open = $segs.Count
  for ($kk = 1; $kk -le $segs.Count; $kk++) {
    $pre = Join-CiteSegments $segs $kk; $nm = $segs[$kk - 1]; $preLex = $pre.TrimEnd('\')
    if (($kk -gt 1 -and (Test-CiteClosedName $nm)) -or (Test-CiteSkipped $preLex $RootLex $Skip)) { $open = $kk - 1; break }
  }
  for ($kk = $open; $kk -ge $minimum; $kk--) {
    $pre = Join-CiteSegments $segs $kk
    if (-not $script:CiteFinal.ContainsKey($pre)) {
      $fin = $null
      if ([IO.Directory]::Exists($pre)) { $fin = [ZipArchiveCites1]::FinalPath($pre); if (-not $fin) { $fin = '?' } }
      $script:CiteFinal[$pre] = $fin
    }
    $fin = $script:CiteFinal[$pre]
    if ($fin -eq '?') { $script:CiteUncertain = $pre.TrimEnd('\'); $fin = $pre.TrimEnd('\') }
    if ($fin) {
      if ($kk -gt $last) { return $fin }   # the whole path resolved ($segs[$kk..$last] would count DOWN here)
      $rest = $segs[$kk..$last] -join '\'; return ($fin + '\' + $rest)
    }
  }
  return $Lexical
}
function Get-CiteHoldupFolder([string]$Canon, [string[]]$HoldRoots) {
  # The hold-up folder a canonical path lies in: the child of a hold-up root, else <...>\holdups\<id> by its first
  # 'holdups' segment; $null when it lies in neither.
  foreach ($hr in $HoldRoots) {
    $pre = $hr + '\'
    if ($Canon.StartsWith($pre, [StringComparison]::OrdinalIgnoreCase)) { $tail = $Canon.Substring($pre.Length); return ($pre + $tail.Split('\')[0]) }
  }
  $at = $Canon.IndexOf('\holdups\', [StringComparison]::OrdinalIgnoreCase)
  if ($at -lt 0) { return $null }
  $cut = $at + 9; $tail = $Canon.Substring($cut)
  return ($Canon.Substring(0, $cut) + $tail.Split('\')[0])
}
function Test-CiteOverlap([string]$One, [string]$Two) {
  # The same folder, or one inside the other (case-insensitive).
  $oneIn = $One + '\'; $twoIn = $Two + '\'
  return ($One -ieq $Two -or $One.StartsWith($twoIn, [StringComparison]::OrdinalIgnoreCase) -or $Two.StartsWith($oneIn, [StringComparison]::OrdinalIgnoreCase))
}
function Add-Cite([hashtable]$Map, [string]$Folder, [string]$By) {
  # Records that the citation file $By (relative to the citations root) cites $Folder; each file counts once per folder.
  if (-not $Map.ContainsKey($Folder)) { $Map[$Folder] = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase) }
  [void]$Map[$Folder].Add($By)
}
function Get-CiteStrings($Node, [Collections.ArrayList]$Into) {
  # Every string value in a parsed JSON document (property names are not values).
  if ($null -eq $Node) { return }
  if ($Node -is [string]) { [void]$Into.Add($Node); return }
  if ($Node -is [Management.Automation.PSCustomObject]) { foreach ($pp in $Node.PSObject.Properties) { Get-CiteStrings $pp.Value $Into }; return }
  if ($Node -is [Array]) { foreach ($el in $Node) { Get-CiteStrings $el $Into } }
}
function Get-CiteHoldupRoots([string[]]$Patterns) {
  # The hold-up roots that exist now (wildcards resolved at run time), each as its final path.
  $found = [Collections.ArrayList]::new()
  foreach ($pat in $Patterns) {
    if (-not $pat) { continue }
    foreach ($hit in @(Get-Item -Path $pat -Force -ErrorAction SilentlyContinue)) {
      if (-not $hit.PSIsContainer) { continue }
      $fin = [ZipArchiveCites1]::FinalPath($hit.FullName); if (-not $fin) { $fin = $hit.FullName.TrimEnd('\') }
      if (-not ($found -contains $fin)) { [void]$found.Add($fin) }
    }
  }
  return $found.ToArray()
}
function Get-CitationSet([string]$Root, [string[]]$Skip, [string[]]$HoldRoots) {
  # Walks $Root by name (never opening a closed folder or file; a link inside refuses) and reads every *.result.json
  # (deals_path and mt5_report_path only) and parity*.json (string values only). Returns Cited (canonical cited folder ->
  # the citing files, relative to $Root), ParityTexts (relative file, its string values joined), the counts, and Bad (why
  # the set cannot be trusted; then nothing else in it may be used).
  Initialize-CiteNative
  $script:CiteUncertain = $null
  $set = [pscustomobject]@{ Cited = @{}; ParityTexts = [Collections.ArrayList]::new(); Results = 0; ResultsCiting = 0; Parity = 0; NotOpened = 0; Bad = $null; Seen = [Collections.ArrayList]::new() }
  try { $citeRootLex = ConvertTo-CiteLexical $Root } catch { $set.Bad = "the citations root $Root is not a valid path"; return $set }
  if (-not [IO.Directory]::Exists($citeRootLex)) { $set.Bad = "the citations root $citeRootLex cannot be read"; return $set }
  $walk = [Collections.Stack]::new(); $walk.Push((New-Object IO.DirectoryInfo $citeRootLex))
  $relFrom = $citeRootLex.Length + 1
  while ($walk.Count -gt 0) {
    $dir = $walk.Pop()
    try { $subs = @($dir.EnumerateDirectories()); $leaves = @($dir.EnumerateFiles()) } catch { $set.Bad = "the citations folder $($dir.FullName) cannot be listed ($($_.Exception.Message))"; return $set }
    foreach ($sd in $subs) {
      $rel = $sd.FullName.Substring($relFrom)
      if ((Test-CiteClosedName $sd.Name) -or (Test-CiteSkipped $sd.FullName $citeRootLex $Skip)) { $set.NotOpened++; continue }
      if ($sd.Attributes -band [IO.FileAttributes]::ReparsePoint) { $set.Bad = "the citations root holds a link ($rel), whose target could hold citations the walk would miss"; return $set }
      $walk.Push($sd)
    }
    foreach ($lf in $leaves) {
      $isResult = $lf.Name -like '*.result.json'; $isParity = $lf.Name -like 'parity*.json'
      if (-not ($isResult -or $isParity)) { continue }
      $rel = $lf.FullName.Substring($relFrom)
      if (Test-CiteClosedName $lf.Name) { $set.NotOpened++; continue }
      [void]$set.Seen.Add(('{0}|{1}|{2}' -f $rel, $lf.Length, $lf.LastWriteTimeUtc.Ticks))
      $doc = $null
      try { $doc = [IO.File]::ReadAllText($lf.FullName) | ConvertFrom-Json } catch { $set.Bad = "the citation file $rel cannot be read as JSON"; return $set }
      if ($null -eq $doc) { $set.Bad = "the citation file $rel is empty or not JSON"; return $set }
      if ($isResult) {
        $set.Results++
        if ($doc -isnot [Management.Automation.PSCustomObject]) { $set.Bad = "the citation file $rel is not a JSON object"; return $set }
        $citing = $false
        foreach ($key in 'deals_path', 'mt5_report_path') {
          $prop = $doc.PSObject.Properties[$key]
          if (-not $prop -or $null -eq $prop.Value -or ($prop.Value -is [string] -and -not $prop.Value)) { continue }
          if ($prop.Value -isnot [string]) { $set.Bad = "the $key of the citation file $rel is not a string"; return $set }
          try {
            $pv = $prop.Value; if (-not [IO.Path]::IsPathRooted($pv.Replace('/', '\'))) { $pv = Join-Path $lf.DirectoryName $pv }
            $parentLex = [IO.Path]::GetDirectoryName((ConvertTo-CiteLexical $pv))
          } catch { $set.Bad = "the $key of the citation file $rel is not a valid path"; return $set }
          if (-not $parentLex) { $set.Bad = "the $key of the citation file $rel names no folder"; return $set }
          $citedCanon = Resolve-CiteFolder $parentLex $citeRootLex $Skip
          $hold = Get-CiteHoldupFolder $citedCanon $HoldRoots; if ($hold) { $citedCanon = $hold }
          Add-Cite $set.Cited $citedCanon $rel; $citing = $true
        }
        if ($citing) { $set.ResultsCiting++ }
      } else {
        $set.Parity++
        $strs = [Collections.ArrayList]::new(); Get-CiteStrings $doc $strs
        foreach ($sv in $strs) {
          # A path under a hold-up root cites that hold-up; a string that is not a valid path is read for ids only.
          if ($sv -notmatch '(?i)holdups' -or $sv -notmatch '^\s*([A-Za-z]:[\\/]|[\\/]{2})') { continue }
          $hold = $null
          try { $hold = Get-CiteHoldupFolder (Resolve-CiteFolder (ConvertTo-CiteLexical $sv) $citeRootLex $Skip) $HoldRoots } catch { $hold = $null }
          if ($hold) { Add-Cite $set.Cited $hold $rel }
        }
        [void]$set.ParityTexts.Add(@($rel, ($strs -join "`n")))
      }
    }
  }
  if ($script:CiteUncertain) { $set.Bad = "the cited folder $($script:CiteUncertain) exists but its final path cannot be read, so an alias of it cannot be ruled out"; return $set }
  return $set
}
function Get-CiteFingerprint([string]$Root, [string[]]$Skip) {
  # The citation inputs as Get-CitationSet sees them, listed only (never read): 'relative|length|write ticks' for every
  # *.result.json and parity*.json, closed folders and files skipped the same way, sorted. $null when the root cannot be
  # walked the same way (a link, an unlistable folder). Two equal fingerprints = no citation file was written in between.
  try { $fpRoot = ConvertTo-CiteLexical $Root } catch { return $null }
  if (-not [IO.Directory]::Exists($fpRoot)) { return $null }
  $seen = [Collections.Generic.List[string]]::new(); $walk = [Collections.Stack]::new(); $walk.Push((New-Object IO.DirectoryInfo $fpRoot))
  $relFrom = $fpRoot.Length + 1
  while ($walk.Count -gt 0) {
    $dir = $walk.Pop()
    try { $subs = @($dir.EnumerateDirectories()); $leaves = @($dir.EnumerateFiles()) } catch { return $null }
    foreach ($sd in $subs) {
      if ((Test-CiteClosedName $sd.Name) -or (Test-CiteSkipped $sd.FullName $fpRoot $Skip)) { continue }
      if ($sd.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $null }
      $walk.Push($sd)
    }
    foreach ($lf in $leaves) {
      if (-not ($lf.Name -like '*.result.json' -or $lf.Name -like 'parity*.json') -or (Test-CiteClosedName $lf.Name)) { continue }
      $seen.Add(('{0}|{1}|{2}' -f $lf.FullName.Substring($relFrom), $lf.Length, $lf.LastWriteTimeUtc.Ticks))
    }
  }
  $seen.Sort([StringComparer]::Ordinal)
  return ($seen -join "`n")
}
function Get-CiteLiveList($CiteSet, [string[]]$HoldRoots, [string]$SourceCanon) {
  # The run-time needs-live list: every cited folder, plus every hold-up folder (each child of a hold-up root now, and the
  # source when its parent is a hold-up root or a 'holdups' folder) whose id a parity file names as a whole word. Sets
  # $CiteSet.Bad when a hold-up root cannot be listed.
  $liveFolders = $CiteSet.Cited
  $holds = [Collections.ArrayList]::new()
  foreach ($hr in $HoldRoots) {
    try { foreach ($child in [IO.Directory]::GetDirectories($hr)) { $childPath = $hr + '\' + [IO.Path]::GetFileName($child); [void]$holds.Add($childPath) } } catch { $CiteSet.Bad = "the hold-up root $hr cannot be listed ($($_.Exception.Message))"; return $liveFolders }
  }
  $srcParent = [IO.Path]::GetDirectoryName($SourceCanon)
  if ($srcParent -and (([IO.Path]::GetFileName($srcParent) -ieq 'holdups') -or ($HoldRoots -contains $srcParent))) { [void]$holds.Add($SourceCanon) }
  foreach ($hf in $holds) {
    $id = [IO.Path]::GetFileName($hf)
    $rx = '(?i)(?<![A-Za-z0-9_-])' + [regex]::Escape($id) + '(?![A-Za-z0-9_-])'
    foreach ($pt in $CiteSet.ParityTexts) { if ($pt[1] -match $rx) { Add-Cite $liveFolders $hf $pt[0] } }
  }
  return $liveFolders
}
function Get-CiteHits([hashtable]$LiveMap, [string]$SourceCanon) {
  # 'id (n)' for every cited folder the source is, holds or lies inside; n = the citation files that cite it.
  foreach ($cf in @($LiveMap.Keys | Sort-Object)) { if (Test-CiteOverlap $cf $SourceCanon) { '{0} ({1})' -f [IO.Path]::GetFileName($cf), $LiveMap[$cf].Count } }
}
function Get-CiteDisk([string]$PathOnDisk) {
  # The physical disk number (Get-Partition) of the volume a drive-letter path is on, as text; $null when it cannot be read.
  if ($DiskOf) { $hooked = & $DiskOf $PathOnDisk; if ($null -eq $hooked) { return $null }; return [string]$hooked }
  $driveRoot = [IO.Path]::GetPathRoot($PathOnDisk)
  if ($driveRoot -notmatch '^[A-Za-z]:\\?$') { return $null }
  try { $partitions = @(Get-Partition -DriveLetter $driveRoot[0] -ErrorAction Stop) } catch { return $null }
  $nums = @($partitions | ForEach-Object { $_.DiskNumber } | Sort-Object -Unique)
  if ($nums.Count -ne 1) { return $null }
  return [string]$nums[0]
}
function Get-CiteIndexRefusal([byte[]]$Raw) {
  # $null when the bytes are an index in archive-copy.ps1's form (strict UTF-8, no byte-order mark, the exact header, LF
  # line ends only, a final line feed, every row nine CSV fields) or empty, else what is wrong. Throws on bytes that are
  # not UTF-8.
  if (-not $Raw.Length) { return $null }
  $text = (New-Object Text.UTF8Encoding($false, $true)).GetString($Raw)
  if ($text[0] -eq [char]0xFEFF) { return 'it starts with a byte-order mark' }
  if ($text.IndexOf("`r") -ge 0) { return 'it holds a carriage return (rows are LF-only)' }
  if (-not $text.EndsWith("`n")) { return 'it does not end with a line feed (its last row is incomplete)' }
  $cut = $text.Length - 1
  $idxLines = $text.Substring(0, $cut).Split("`n")
  if ($idxLines[0] -cne $CiteIndexHeader) { return "its header is not $CiteIndexHeader" }
  $fieldRx = '(?:"(?:[^"]|"")*"|[^",]*)'; $rowRx = '^' + $fieldRx + '(?:,' + $fieldRx + '){8}$'
  for ($ln = 1; $ln -lt $idxLines.Count; $ln++) { if ($idxLines[$ln] -cnotmatch $rowRx) { return "its row $ln is not nine CSV fields" } }
  return $null
}
function Add-CiteIndexRow([string]$IndexPath, [string[]]$RowFields) {
  # Appends one row (every field quoted) through an exclusive handle after re-checking the whole index, then reads the file
  # back: it must still be in form and end with exactly this row. Throws on any failure.
  $quoted = foreach ($fv in $RowFields) { '"' + ([string]$fv).Replace('"', '""') + '"' }
  $rowText = ($quoted -join ',') + "`n"
  $utf = New-Object Text.UTF8Encoding($false, $true)
  $ifs = New-Object IO.FileStream($IndexPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
  try {
    $have = New-Object byte[] $ifs.Length; $got = 0
    while ($got -lt $have.Length) { $ask = $have.Length - $got; $n2 = $ifs.Read($have, $got, $ask); if ($n2 -le 0) { throw "short read of $IndexPath" }; $got += $n2 }
    $why2 = Get-CiteIndexRefusal $have; if ($why2) { throw "the index changed after the check: $why2" }
    $add = $rowText; if (-not $have.Length) { $add = $CiteIndexHeader + "`n" + $rowText }
    $addBytes = $utf.GetBytes($add)
    [void]$ifs.Seek(0, [IO.SeekOrigin]::End); $ifs.Write($addBytes, 0, $addBytes.Length); $ifs.Flush($true)
  } finally { $ifs.Dispose() }
  $back = [IO.File]::ReadAllBytes($IndexPath)
  $why3 = Get-CiteIndexRefusal $back; if ($why3) { throw "the index does not read back: $why3" }
  if (-not $utf.GetString($back).EndsWith($rowText)) { throw 'the index does not end with this row on read-back' }
}
$src = [IO.Path]::GetFullPath($Source).TrimEnd('\'); $dst = [IO.Path]::GetFullPath($DestRoot).TrimEnd('\')
foreach ($p in $src, $dst) { if ($p -match '^[EeFf]:') { Refuse "$p is on E: or F:, which are Vince's own drives" } }
if (-not (Test-Path -LiteralPath $src -PathType Container)) { Refuse "no source folder $src" }
if ($RemoveSource -and -not $NeedsLive) { Refuse '-RemoveSource needs -NeedsLive (the list of folders that must stay live)' }
# Claude-Mac on #332: a junction or symlink as the source or destination root, or anywhere above them, would let a removal
# reach real files on another volume through the link, and would make the E:/F: check read the link's path, not the
# target's. So no folder in either chain may be a reparse point; with none, the path checked above is the real location.
foreach ($p in $src, $dst) {
  $cur = $p
  while ($cur -and $cur.Length -gt 3) {
    if (Test-Path -LiteralPath $cur) { $it = Get-Item -LiteralPath $cur -Force; if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) { Refuse "$cur is a junction or symlink (on the path to $p); point at the real folder instead" } }
    $cur = Split-Path $cur -Parent
  }
}
if ($NeedsLive) {
  if (-not (Test-Path -LiteralPath $NeedsLive)) { Refuse "the needs-live list $NeedsLive cannot be read" }
  foreach ($l in (Get-Content -LiteralPath $NeedsLive | Where-Object { $_.Trim() -and -not $_.StartsWith('#') })) {
    $n = [IO.Path]::GetFullPath($l.Trim()).TrimEnd('\')
    if ($src -ieq $n -or $src.StartsWith($n + '\', 'OrdinalIgnoreCase') -or $n.StartsWith($src + '\', 'OrdinalIgnoreCase')) { Refuse "$src is needed live ($n on $NeedsLive)" }
  }
}
if ($RemoveSource) {
  # Codex PC 7668147693 (a): a removal only onto another PHYSICAL disk (C: and G: are both disk 3 on this PC; H: is disk 4).
  $diskSrc = Get-CiteDisk $src; $diskDst = Get-CiteDisk $dst
  if (-not $diskSrc -or -not $diskDst) { Refuse "-RemoveSource needs the physical disk of the source and of the destination, and one could not be read (source '$diskSrc', destination '$diskDst'); nothing was zipped or removed" }
  if ($diskSrc -eq $diskDst) { Refuse "-RemoveSource needs the destination on another physical disk, and $src and $dst are both on disk $diskSrc (copy-only, without -RemoveSource, is allowed); nothing was zipped or removed" }
  # (b) the archive's index row must be writable: an index already there must be in archive-copy.ps1's form (read only here).
  $citeIdx = Join-Path $dst 'INDEX.csv'
  if (Test-Path -LiteralPath $citeIdx) {
    $idxWhy = $null; try { $idxWhy = Get-CiteIndexRefusal ([IO.File]::ReadAllBytes($citeIdx)) } catch { $idxWhy = $_.Exception.Message }
    if ($idxWhy) { Refuse "the index $citeIdx cannot take this archive's row ($idxWhy); nothing was zipped or removed" }
  }
  # Claude-Mac 7668088558 ruling 2: the citation set and the run-time needs-live list, built now over the research records
  # and the suite's hold-ups. A cited source stays exactly where it is.
  Initialize-CiteNative; $script:CiteFinal = @{}
  $suiteHoldRoots = @(Get-CiteHoldupRoots $HoldupRoot)
  $cites = Get-CitationSet $CitationsRoot $CitationsSkip $suiteHoldRoots
  if ($cites.Bad) { Refuse "the citation set cannot be trusted: $($cites.Bad); nothing was zipped or removed" }
  $srcCanon = [ZipArchiveCites1]::FinalPath($src); if (-not $srcCanon) { $script:CiteUncertain = $null; $srcCanon = Resolve-CiteFolder $src '' @(); if ($script:CiteUncertain) { Refuse "the source's final path cannot be read ($($script:CiteUncertain)), so its citations cannot be matched; nothing was zipped or removed" } }
  $neededLive = Get-CiteLiveList $cites $suiteHoldRoots $srcCanon
  if ($cites.Bad) { Refuse "the run-time needs-live list cannot be built: $($cites.Bad); nothing was zipped or removed" }
  Say ("citations: {0} result.json read ({1} cite a path), {2} parity*.json read, {3} closed folder(s) or file(s) not opened; {4} hold-up root(s); run-time needs-live list: {5} cited folder(s)" -f $cites.Results, $cites.ResultsCiting, $cites.Parity, $cites.NotOpened, $suiteHoldRoots.Count, $neededLive.Keys.Count)
  $citeHits = @(Get-CiteHits $neededLive $srcCanon)
  if ($citeHits.Count) { Refuse ("cited by research records, so the source stays where it is (nothing zipped, nothing removed); {0} cited folder(s): {1}{2}" -f $citeHits.Count, (($citeHits | Select-Object -First 20) -join ', '), $(if ($citeHits.Count -gt 20) { ', ...' } else { '' })) }
  $citedBy = 'none: {0} result.json and {1} parity*.json read under {2}; {3} closed folder(s) or file(s) not opened' -f $cites.Results, $cites.Parity, $CitationsRoot, $cites.NotOpened
}
$leaf = Split-Path $src -Leaf; $zip = Join-Path $dst "$leaf.zip"; $man = "$zip.manifest.csv"
if ((Test-Path -LiteralPath $zip) -or (Test-Path -LiteralPath $man)) { Refuse "$zip or its manifest exists (create-only)" }
$files = New-Object Collections.ArrayList; $stack = New-Object Collections.Stack; $stack.Push((New-Object IO.DirectoryInfo $src))
while ($stack.Count) {
  $d = $stack.Pop()
  foreach ($s in $d.EnumerateDirectories()) { if ($s.Name -match $OddName) { Refuse "$($s.FullName) is a reserved device name or ends in a dot or space; a plain path would reach the device or another folder" }
    if ($s.Attributes -band [IO.FileAttributes]::ReparsePoint) { Refuse "$($s.FullName) is a junction or symlink inside the source" }; $stack.Push($s) }
  foreach ($f in $d.EnumerateFiles()) { if ($f.Name -match $OddName) { Refuse "$($f.FullName) is a reserved device name or ends in a dot or space; a plain path would reach the device or another file" }
    if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) { Refuse "$($f.FullName) is a link inside the source" }
    $ns = [ZipArchiveStreams3]::FirstNamed($f.FullName); if ($ns) { Refuse "$($f.FullName) has the NTFS stream $ns, which the zip would not hold and the removal would destroy" }
    [void]$files.Add($f) }
}
if (-not $files.Count) { Refuse "$src holds no file" }
$rows = foreach ($f in $files) { $fs = $f.OpenRead(); try { $h = Sha $fs } finally { $fs.Dispose() }
  [pscustomobject]@{ rel = $f.FullName.Substring($src.Length + 1).Replace('\', '/'); bytes = $f.Length; sha256 = $h; mtime_utc = $f.LastWriteTimeUtc.ToString('o') } }
$bytes = ($rows | Measure-Object bytes -Sum).Sum
if ($DryRun) { Say ("DRY RUN: {0} files, {1:N1} MB from {2} would go to {3}" -f @($rows).Count, ($bytes / 1MB), $src, $zip); exit 0 }
[void][IO.Directory]::CreateDirectory($dst)
# Codex on #332 (P1 4562193968): two runs with the same destination and folder name could both pass the check above, and the
# second one's cleanup could delete the first one's verified zip. The manifest is now created with CreateNew, atomically: the
# run that creates it owns the pair, and any other run refuses there (exit 2) without touching it. The zip is built under a
# unique temporary name and moved into place (the move refuses an existing zip).
# Codex on #332 (P2 4562087134): a manifest or zip that fails half-way (disk full, an unreadable source file) is removed by
# this run, but only what this run itself created, so a retry is not refused and no partial file keeps disk space.
$ownMan = $false; $ownZip = $false; $tmp = Join-Path $dst ("$leaf.zip." + [Guid]::NewGuid().ToString('N') + '.partial')
if ($AfterCheck) { & $AfterCheck $src }
try {
  $mfs = $null; try { $mfs = New-Object IO.FileStream($man, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None) } catch { $mfs = $null }
  if (-not $mfs) { Refuse "$man was created by another run after the create-only check; nothing of it was touched" }
  $ownMan = $true
  $sw = New-Object IO.StreamWriter($mfs, (New-Object Text.UTF8Encoding($true)))
  try { foreach ($line in ($rows | ConvertTo-Csv -NoTypeInformation)) { $sw.WriteLine($line) } } finally { $sw.Dispose() }
  if ($BeforeZip) { & $BeforeZip $src }
  [IO.Compression.ZipFile]::CreateFromDirectory($src, $tmp, [IO.Compression.CompressionLevel]::Optimal, $false)
  [IO.File]::Move($tmp, $zip); $ownZip = $true
} catch {
  Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
  if ($ownZip) { Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue }
  if ($ownMan) { Remove-Item -LiteralPath $man -Force -ErrorAction SilentlyContinue }
  Say ("ZIP FAILED: {0}; only what this run created was removed, the source is untouched" -f $_.Exception.Message); exit 3
}
if ($AfterZip) { & $AfterZip $zip }
$want = @{}; foreach ($r in $rows) { $want[$r.rel] = $r.sha256 }
$bad = New-Object Collections.ArrayList; $seen = @{}
try {
  $z = [IO.Compression.ZipFile]::OpenRead($zip)
  try { foreach ($e in $z.Entries) { $k = $e.FullName.Replace('\', '/'); if ($k.EndsWith('/')) { continue }; $seen[$k] = 1   # a directory entry (an empty folder; .NET Framework names it with backslashes) holds no data
          $st = $e.Open(); try { $h = Sha $st } finally { $st.Dispose() }
          if (-not $want.ContainsKey($k)) { [void]$bad.Add("extra entry $k") } elseif ($want[$k] -ne $h) { [void]$bad.Add("hash mismatch $k") } } }
  finally { $z.Dispose() }
} catch { [void]$bad.Add("the zip cannot be read: $($_.Exception.Message)") }
foreach ($k in $want.Keys) { if (-not $seen.ContainsKey($k)) { [void]$bad.Add("missing entry $k") } }
if ($bad.Count) { Remove-Item -LiteralPath $zip, $man -Force -ErrorAction SilentlyContinue; Say ("VERIFY FAILED ({0}): {1}; the zip was deleted, the source is untouched" -f $bad.Count, (($bad | Select-Object -First 3) -join '; ')); exit 3 }
$zb = (Get-Item -LiteralPath $zip).Length; $mh = (Get-FileHash -LiteralPath $man -Algorithm SHA256).Hash.ToLower()
Say ("verified: {0} files, {1:N1} MB -> {2:N1} MB ({3:P0}); manifest {4}" -f @($rows).Count, ($bytes / 1MB), ($zb / 1MB), ($zb / [Math]::Max([double]1, [double]$bytes)), $mh)
if ($RemoveSource) {
  # 5a. The source as it is now must still be exactly the manifest (Codex on #332: the zip proves only the bytes read then).
  $now = @{}; $st2 = New-Object Collections.Stack; $st2.Push((New-Object IO.DirectoryInfo $src))
  while ($st2.Count) { $d = $st2.Pop(); foreach ($s in $d.EnumerateDirectories()) { $st2.Push($s) }; foreach ($f in $d.EnumerateFiles()) { $now[$f.FullName.Substring($src.Length + 1).Replace('\', '/')] = $f } }
  $changed = New-Object Collections.ArrayList
  foreach ($r in $rows) {
    if (-not $now.ContainsKey($r.rel)) { [void]$changed.Add("missing $($r.rel)"); continue }
    $fs = $now[$r.rel].OpenRead(); try { $h = Sha $fs } finally { $fs.Dispose() }
    if ($h -ne $r.sha256) { [void]$changed.Add("changed $($r.rel)") }
  }
  foreach ($k in $now.Keys) { if (-not $want.ContainsKey($k)) { [void]$changed.Add("new $k") } }
  if ($changed.Count) { Remove-Item -LiteralPath $zip, $man -Force -ErrorAction SilentlyContinue; Say ("SOURCE CHANGED after the zip ({0}): {1}; the zip was deleted, nothing was removed" -f $changed.Count, (($changed | Select-Object -First 3) -join '; ')); exit 3 }
  # 5a1 (Codex PC goatai#3136 7669478830 (2)): the citation set built at the start cannot see a citation written while the
  # zip was made and verified, and the source's own hash cannot either. So it is built again now, from nothing (the alias
  # cache too), after the verification and before the index row and any removal. A new overlap, or a citation input that
  # cannot be read now, refuses: the zip and manifest this run made are deleted and nothing is removed (exit 3). Citation
  # writers must be quiet from this check to the end of the removal (README): the inputs are listed again right after the
  # check, and any citation file written, added or removed while it ran refuses the run the same way.
  $script:CiteFinal = @{}
  $finalHoldRoots = @(Get-CiteHoldupRoots $HoldupRoot)
  $finalCites = Get-CitationSet $CitationsRoot $CitationsSkip $finalHoldRoots
  $finalWhy = $finalCites.Bad
  $finalHits = @()
  if (-not $finalWhy) { $finalLive = Get-CiteLiveList $finalCites $finalHoldRoots $srcCanon; $finalWhy = $finalCites.Bad }
  if (-not $finalWhy) { $finalHits = @(Get-CiteHits $finalLive $srcCanon) }
  if ($AfterFinalScan) { & $AfterFinalScan $src }
  if (-not $finalWhy) {
    $readPrint = [Collections.Generic.List[string]]::new(); foreach ($sn in $finalCites.Seen) { $readPrint.Add($sn) }; $readPrint.Sort([StringComparer]::Ordinal)
    $nowPrint = Get-CiteFingerprint $CitationsRoot $CitationsSkip
    if ($null -eq $nowPrint) { $finalWhy = 'the citations root cannot be listed again after the final check' }
    elseif ($nowPrint -cne ($readPrint -join "`n")) { $finalWhy = 'a citation file was written, added or removed while the final check ran (citation writers must be quiet until the removal ends)' }
  }
  if ($finalWhy) { Remove-Item -LiteralPath $zip, $man -Force -ErrorAction SilentlyContinue; Say ("FINAL CITATION CHECK FAILED: the citation set cannot be trusted now: {0}; the zip was deleted, nothing was removed" -f $finalWhy); exit 3 }
  if ($finalHits.Count) { Remove-Item -LiteralPath $zip, $man -Force -ErrorAction SilentlyContinue; Say ("CITED AFTER THE ZIP: research records cite the source now, so it stays where it is; {0} cited folder(s): {1}{2}; the zip was deleted, nothing was removed" -f $finalHits.Count, (($finalHits | Select-Object -First 20) -join ', '), $(if ($finalHits.Count -gt 20) { ', ...' } else { '' })); exit 3 }
  Say ("final citation check after the zip: {0} result.json read ({1} cite a path), {2} parity*.json read; no overlap; no citation file written while it ran" -f $finalCites.Results, $finalCites.ResultsCiting, $finalCites.Parity)
  $citedBy = 'none: {0} result.json and {1} parity*.json read under {2} at the final check; {3} closed folder(s) or file(s) not opened' -f $finalCites.Results, $finalCites.Parity, $CitationsRoot, $finalCites.NotOpened
  # 5a2 (Codex PC 7668147693 b): the archive's row goes into <DestRoot>\INDEX.csv in archive-copy.ps1's form and is read back
  # before anything is removed; if it cannot be, nothing is removed and the verified zip and manifest are kept (exit 3).
  $inv = [Globalization.CultureInfo]::InvariantCulture; $utcForm = "yyyy-MM-dd'T'HH:mm:ss'Z'"
  $newestUtc = [DateTime]::MinValue; foreach ($fi in $files) { if ($fi.LastWriteTimeUtc -gt $newestUtc) { $newestUtc = $fi.LastWriteTimeUtc } }
  $citeRow = @($zip, $src, '', [DateTime]::UtcNow.ToString($utcForm, $inv), $newestUtc.ToString($utcForm, $inv), ([string]@($rows).Count), ([int64]$bytes).ToString($inv), $mh, $citedBy)
  try { Add-CiteIndexRow $citeIdx $citeRow } catch { Say ("INDEX FAILED: the archive's row could not be written to {0} or read back ({1}); nothing was removed; the verified zip and manifest are kept" -f $citeIdx, $_.Exception.Message); exit 3 }
  Say "index row written to $citeIdx and read back"
  if ($BeforeRemove) { & $BeforeRemove $src }
  # One index row per run that removed anything: status complete, or partial when 5b stopped part-way (Claude-Mac on #332).
  $idx = Join-Path $dst 'ARCHIVE-INDEX.csv'
  function Write-IndexRow([string]$status, [int]$removedCount) {
    $line = [pscustomobject]@{ archived_utc = [DateTime]::UtcNow.ToString('o'); status = $status; source = $src; zip = $zip; files = @($rows).Count; files_removed = $removedCount; bytes = $bytes; zip_bytes = $zb; manifest_sha256 = $mh }
    if (Test-Path -LiteralPath $idx) { $line | Export-Csv -LiteralPath $idx -Append -NoTypeInformation -Encoding UTF8 } else { $line | Export-Csv -LiteralPath $idx -NoTypeInformation -Encoding UTF8 }
  }
  # 5b. Each file is opened with read and delete rights and NO sharing: no other process can read, write, rename or replace
  # it while it is checked. It is hashed through that handle and, only if it still matches its manifest row, deleted through
  # that same handle (Codex P1 4562087122: never by path).
  $removed = 0
  $rights = [Security.AccessControl.FileSystemRights]::Read -bor [Security.AccessControl.FileSystemRights]::Delete
  foreach ($r in $rows) {
    $p = Join-Path $src ($r.rel.Replace('/', '\'))
    # Claude-Mac on #332 (6850291527): ANY failure here (the open, the hash, the delete) stops the removal with the
    # partial row written, never as a bare throw past the index.
    $fail = $null; $changedNow = $false
    try {
      $fs = New-Object IO.FileStream($p, [IO.FileMode]::Open, $rights, [IO.FileShare]::None, 65536, [IO.FileOptions]::None)
      try {
        $h = Sha $fs
        if ($DuringRemove) { & $DuringRemove $p }
        if ($h -ne $r.sha256 -or [ZipArchiveStreams3]::FirstNamed($p)) { $changedNow = $true } else { [ZipArchiveNative2]::DeleteByHandle($fs.SafeFileHandle); $removed++ }   # a named stream added since the check counts as a change
      } finally { $fs.Dispose() }
    } catch { $fail = $_.Exception.Message }
    if ($changedNow -or $fail) {
      if ($removed) { Write-IndexRow 'partial' $removed }
      $why = if ($changedNow) { 'SOURCE CHANGED during the removal' } else { "REMOVAL FAILED ($fail)" }
      Say ("{0}: {1}; it stays; {2} of {3} files were removed (the zip and its manifest hold them and are kept{4})" -f $why, $r.rel, $removed, @($rows).Count, $(if ($removed) { "; index row 'partial' in $idx" } else { '' })); exit 3
    }
  }
  # 5c. Only empty folders go: a file that appeared after 5a keeps its folder (Remove-Item without -Recurse refuses a non-empty one).
  $left = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force)
  if ($left.Count) { Write-IndexRow 'partial' $removed; Say ("{0} file(s) appeared in the source after the check ({1}); they stay; the {2} archived files were removed; index row 'partial'" -f $left.Count, (($left | Select-Object -First 3 | ForEach-Object { $_.FullName.Substring($src.Length + 1) }) -join '; '), $removed); exit 3 }
  # Codex on #332 (P2 4562193985): -Force includes hidden and system folders, so the bottom-up removal empties the tree and
  # the root's non-recursive removal never meets a folder it would prompt for.
  Get-ChildItem -LiteralPath $src -Recurse -Directory -Force | Sort-Object { $_.FullName.Length } -Descending | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force }
  Remove-Item -LiteralPath $src -Force
  Write-IndexRow 'complete' $removed
  Say "source removed after every file matched; indexed in $idx"
}
exit 0
