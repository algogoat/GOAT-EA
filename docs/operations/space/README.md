# Space on the Ops PC

Ops owns disk space on this PC as a standing job (Vince, relayed by Claude-Mac on goatai#2750 6845863463: "use G: for
archives!! Ops needs to smartly manage space there anyways"). C: and G: are one 2 TB NVMe; E: and F: are Vince's own
drives and are never written; D: holds Vince's own files beside two of our old archives.

Measured on 2026-11-13 (goatai#2750 6846190790): about 80 GB a week of research output lands on C: (36 GB of new run
folders under `Common\Files\GOAT`, 44 GB of product evidence in the suite). A judged run folder is 99% CSV and zips to
about 10% of its size (1,464 MB to 151 MB).

## zip-archive.ps1

Archives one folder as a zip by the per-file method: every source file is hashed into a manifest; the zip is written to
the destination with the manifest beside it; every entry is read back and hashed; any extra, missing or different entry
deletes the zip, leaves the source untouched and exits 3. Only with `-RemoveSource`, and only after every file matched, is
the source removed and a row appended to `ARCHIVE-INDEX.csv` in the destination. A source written after the zip is never
deleted: before any removal every source file is hashed again (a changed, missing or new file deletes the zip, removes
nothing, exit 3), and each file is then opened with no sharing at all (nobody can read, write, rename or replace it
meanwhile), hashed through that handle and deleted through that same handle, never by path, only if it still matches (a
file that changed stays, the zip is kept, the index gets a `partial` row, exit 3); a file that appears later stays with its
folder. A manifest or zip that fails while being written (disk full, an unreadable file) is removed by the run, so a retry
is not refused. It refuses (exit 2) a source file with a named NTFS stream (the zip would not hold it and the removal
would destroy it), a source or destination on E: or F:, a source or destination root that is
(or sits under) a junction or symlink (a removal must never reach real files on another volume through a link),
`-RemoveSource` without `-NeedsLive`, a source on the needs-live list (or inside or above a listed path), a junction or
symlink inside the source, an existing zip, and an empty source. It also refuses a reserved device name (`CON`, `PRN`,
`AUX`, `NUL`, `CONIN$`, `CONOUT$`, `COM0`-`COM9`, `LPT0`-`LPT9`, with or without an extension) or a name ending in a dot
or a space, as a file or folder in the source or as a segment of the source or destination path: Win32 resolves a plain
path to such a name to the device, or trims it to a different file or folder.

### -RemoveSource: citations, another disk, the index row

On 2026-12-12 at 21:40Z a `-RemoveSource` run zipped 16 Strategy Tester hold-ups from the suite's `holdups\` root and
removed them; 7 of them were cited by research records (196 `*.result.json` `deals_path` fields), and the static
`-NeedsLive` list, a month old, named none of them (goatai#3136 7668079444). Since Claude-Mac's ruling 2 (7668088558) and
Codex PC's rules (7668147693), `-RemoveSource` also refuses (exit 2, nothing zipped or removed, the source exactly where it
is):

- a source that research records cite, that holds a cited folder, or that lies inside one. The citation set is built at
  run time over `-CitationsRoot` (default `G:\GOAT-Build-Artifacts\claude-pc-ops\research`): from every `*.result.json`
  only its `deals_path` and `mt5_report_path` fields (the cited folder is the hold-up the file lies in, else the file's own
  folder), and from every `parity*.json` every string value that is a path under a hold-up root or names a hold-up id as a
  whole word. The cited folders are the run-time needs-live list over the suite's hold-up roots (`-HoldupRoot`, default
  `C:\Users\web\AppData\Local\GOAT Portfolio Desktop\suite\*\holdups`, resolved at run time); the static `-NeedsLive` list
  is still required and checked as before, so the two are a union. Paths are compared case-insensitively after `/`, the
  `\\?\` forms, `.` and `..`, links, subst drives and 8.3 names are resolved, in the cited folder itself as well as its
  parents (a junction as the cited file's own folder is followed; each folder is opened with no access rights, for its
  final path only). An existing folder whose final path cannot be read refuses, since an alias of it cannot be ruled out;
- a citation set that cannot be trusted: an unreadable or malformed citation file (named), a `deals_path` that is not a
  path, a link inside the citations root, a hold-up root that cannot be listed, a missing citations root. Folders and files
  with a protected name (sealed, held-out or holdout data, the sealed bcs1 b02 and b09 hold-ups) and the `-CitationsSkip`
  folders (default `loser-model\backcast-s0\*\s1-run\b09`) are never opened, only counted;
- a destination on the source's physical disk (Get-Partition disk numbers; C: and G: are both disk 3 on this PC), or a disk
  that cannot be read;
- an `INDEX.csv` in the destination that is not in `archive-copy.ps1`'s form.

A citation written while the zip is made is invisible to the set built at the start, and the source's own hash cannot see
it either (Codex PC 7669478830). So after the zip verifies and the source is re-hashed, the citation set is built again from
nothing, before the index row and any removal. A new citation of the source (`CITED AFTER THE ZIP`), or a citation input
that cannot be read now (`FINAL CITATION CHECK FAILED`), stops the run with exit 3: the zip and manifest this run made are
deleted and nothing is removed. **Citation writers (hold-up reports, parity comparators) must be quiet from that final check
to the end of the removal**: the inputs are listed again right after the check, and a citation file written, added or
removed while it ran also stops the run that way. The removal that follows takes seconds; run `-RemoveSource` when no
research job is writing records.

After the final citation check, one row (`path,source,row,archived_utc,newest_utc,files,bytes,
manifest_sha256,cited_by`, every field quoted, UTF-8, LF) is appended to `<DestRoot>\INDEX.csv` and read back before any
file is removed; if it cannot be, nothing is removed and the verified zip and manifest are kept (exit 3). The output gives
counts and, for a refusal, the cited folder ids with their citation counts only. Copy-only runs (without `-RemoveSource`)
are unchanged.

For a finished catch-up's evidence in the suite, or a native run folder, use the product's own `evidence-archive` verb
instead (`--run-folders` for run folders; a keep-list of what preregs and the book cite): it moves to another volume with a
pointer every reader follows. This tool is for Ops' own folders the product does not own.

```
powershell -NoProfile -File docs\operations\space\zip-archive.ps1 -Source <folder> -DestRoot G:\<archive root> -NeedsLive <list> [-DryRun] [-RemoveSource]
    [-CitationsRoot <research root>] [-HoldupRoot <suite holdups root, wildcards>] [-CitationsSkip <relative folders never opened>]
powershell -NoProfile -File docs\operations\space\zip-archive.test.ps1
```

The citation tests (21 checks) run a sandbox copy of 12-12 21:40Z: 16 hold-ups, 7 of them cited by 196 result.json
files (49, 15, 15, 15, 34, 34, 34) are refused and stay, every file in place, each named with its citation count; the 9
uncited ones (one a prefix of a cited id) are archived to another disk and removed, each with its `INDEX.csv` row. They
also cover a malformed result.json, a `deals_path` that is not a string, a malformed parity file, a parity-only citation
by id and by path (and an id that is only a prefix of named ids, which is archived), a citation through a junction in
upper case with forward slashes, one in the `\\?\` form with `..`, a source given by its 8.3 name, a same-disk destination
refused with the real disk reader while copy-only to it is unchanged, the real reader passing another disk in a dry run
(nothing written there), an index not in form (refused before any write), an index that breaks after the zip (exit 3,
nothing removed, the zip kept), closed folders and files never opened, a link inside the citations root and a missing
citations root. Since Codex PC 7669478830 they also cover a junction AS the cited file's own folder (the hold-up itself, and
the same through a junction above it), a citation written after the zip (exit 3, the zip deleted, nothing removed, no
index row), a citation file that turns unreadable after the zip, and a citation file written while the final check runs. The test harness gives every earlier case an empty sandbox research root and a two-disk view unless the
case sets its own, so their assertions are unchanged.

The earlier 38 tests (50 checks) cover the round trip, a corrupted member, a short write, a missing entry, E:/F:, the needs-live list,
create-only, a junction inside the source, an empty source, a dry run, `-RemoveSource` without `-NeedsLive`, a junction as
the source root, as the destination root and above the source, a source changed after the zip, changed during the removal
(with its `partial` index row), grown by a file after the check and grown by a file after the manifest, a rename-and-replace
attempted while a file is held, a zip that fails after its manifest (and the retry), the `complete` index row, read-only source files (deleted through the handle with `FileDispositionInfoEx` ignoring the read-only attribute) an unexpected failure during the removal (a `partial` row and exit 3, never a bare throw), a run that loses a race for the same zip name (it refuses; the winner's zip and manifest stay), a zip of the same name that is not this run's (its cleanup never removes it) a hidden subfolder (removed, the run completes), a source file with a named NTFS stream (refused before any write) and a stream added after the check (the removal stops at that file, which keeps it), a source over 2 GiB and a single file over 4 GiB (zip64; both stay in the suite for good), the long-path forms (\\?\ for a local path, \\?\UNC\ for a UNC one) and a source with empty folders (their backslash-named directory entries are not mistaken for extra files, and an unzip brings the empty folders back). Each rule
removed in turn fails exactly its own cases (the verification: the three corruption cases; the link chain: the three
junction cases; the needs-live requirement, the re-hash, the hash at removal, the appeared-file check, no sharing, delete by
handle, the failed-zip cleanup and the partial row: theirs).
