"""Compile receipts that name the compiled commit and keep the full compile log with the build.

The B57 plan's two owed tooling items (goatai#2943 7237988754; Claude-Mac 7178560482, after the B54->B56 certificate blocker
7178542464):
  (a) The FULL MetaEditor compile log is kept with every build. B54 kept only compile-summary.json: its log lived in the
      compile stage, which the compile cleans, so no externals manifest or certificate can ever read it. A candidate folder
      now carries the log itself, byte-exact, as compile.log, bound by compile-receipt.json's compile_log_sha256 and
      compile_log_bytes. Its Result line is the receipt's result_line, and the staged files it compiled and included are
      exactly identity.json's sources.
  (b) compile-receipt.json's source_head is the compiled COMMIT (40 hex), not prose. B51..B56 wrote "the commit that adds
      this folder (its parent <sha> ...)", which controller/studio_equivalence.resolve_build cannot follow (GitSource refuses
      it), so those binaries resolve to no source commit. A folder's own commit cannot name itself, so the receipt names the
      commit that was compiled (compile-summary.json's worktree_head, the parent on the line), and that commit's sources
      hash to identity.json.

  python scripts/candidate_compile_receipt.py fields --repo <GOAT-EA> --compile-root <build root> [--keep-log-in <folder>]
      Reads <build root>/compile-summary.json and the full log (<build root>/compile.log, else the summary's own log path)
      and prints, as JSON, the fields to put in compile-receipt.json (and the private receipt): source_head, compile_log,
      compile_log_sha256, compile_log_bytes, result_line. --keep-log-in copies the log into the candidate folder, byte-exact.
      Exit 1 on any doubt, with the reasons; nothing is written then.
  python scripts/candidate_compile_receipt.py check --repo <GOAT-EA> --folder candidate-builds/<build>
      Checks a candidate folder against (a) and (b). Exit 0 clean, 1 with the problems.

Every candidate folder added after the B57 assembly must pass check (scripts/test_candidate_compile_receipt.py lists the
folders that predate the rule, closed). Run it with the embedded Python: python -I -B.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

MAIN = 'GOAT V1.49.mq5'
SUMMARY = 'compile-summary.json'
LOG = 'compile.log'
COMMIT = re.compile(r'^[0-9a-f]{40}$')
_INCLUDE = re.compile(r'^(?P<src>.+?) : information: including (?P<path>.+)$')
_COMPILING = ' : information: compiling '
# A candidate compiled cleanly: its one Result line states 0 errors and 0 warnings (AGENTS.md: verify the error count and the
# warning count, never only that MetaEditor ran). Codex P2 on GOAT-EA#368: a failed compile whose log and receipt agree must
# still be refused.
_RESULT_COUNTS = re.compile(r'^Result:\s+(\d+)\s+errors?,\s+(\d+)\s+warnings?\b')


def _sha256(data):
    return hashlib.sha256(data).hexdigest()


def _git(repo, *args):
    return subprocess.run(['git', *args], cwd=repo, capture_output=True)


def checked_out(name, blob):
    """A source blob as the tree checks it out: .mq5 and .mqh are CRLF (.gitattributes)."""
    if name.lower().endswith(('.mq5', '.mqh')):
        return blob.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
    return blob


def decode_log(raw):
    """MetaEditor writes its log as UTF-16LE with a BOM; accept UTF-16 without one, or UTF-8."""
    if raw.startswith(b'\xff\xfe'):
        return raw[2:].decode('utf-16-le')
    if raw.startswith(b'\xfe\xff'):
        return raw[2:].decode('utf-16-be')
    if raw[1:2] == b'\x00':
        return raw.decode('utf-16-le')
    return raw.decode('utf-8-sig')


def read_log(raw):
    """(compiling lines, including lines, Result lines) of a MetaEditor log, as controller/studio_equivalence reads it."""
    text = re.sub(r'information: including[ \t]*\r?\n', 'information: including ', decode_log(raw))
    compiling, includes, results = [], [], []
    for line in text.splitlines():
        line = line.strip()
        match = _INCLUDE.match(line)
        if match:
            includes.append(match.group('path').strip())
            continue
        if _COMPILING in line:
            compiling.append(line.split(_COMPILING, 1)[1].strip())
        if line.startswith('Result:'):
            results.append(line)
    return compiling, includes, results


def _under(path, root):
    """``path`` relative to ``root`` (forward slashes), case-insensitively, or None."""
    p, r = path.replace('/', '\\').rstrip('\\'), root.replace('/', '\\').rstrip('\\')
    if p.lower().startswith(r.lower() + '\\'):
        return p[len(r) + 1:].replace('\\', '/')
    return None


def log_problems(raw, *, result_line=None, sources=None, closure=None):
    """What is wrong with a full compile log: one compile of the entrypoint, one Result line (the receipt's), and the staged
    files it compiled and included (relative to the entrypoint's folder) exactly ``sources``, or ``closure`` of them."""
    try:
        compiling, includes, results = read_log(raw)
    except UnicodeDecodeError as exc:
        return ['the compile log does not decode: %s' % exc], set()
    problems, staged = [], set()
    if len(compiling) != 1 or not compiling[0].replace('/', '\\').lower().endswith('\\' + MAIN.lower()):
        problems.append('the compile log does not compile %s exactly once (compiling lines: %d)' % (MAIN, len(compiling)))
    else:
        stage = compiling[0].replace('/', '\\').rsplit('\\', 1)[0]
        staged = {rel for rel in (_under(p, stage) for p in compiling + includes) if rel}
    if len(results) != 1:
        problems.append('the compile log has %d Result lines, not 1 (a summary or a cut log is not the full log)' % len(results))
    else:
        if result_line is not None and results[0] != result_line:
            problems.append('the compile log\'s Result line is %r, the receipt says %r' % (results[0], result_line))
        counts = _RESULT_COUNTS.match(results[0])
        if not counts:
            problems.append('the compile log\'s Result line %r does not state its error and warning counts' % results[0])
        elif int(counts.group(1)) or int(counts.group(2)):
            problems.append('the compile did not succeed cleanly: %s errors, %s warnings (a candidate needs 0 and 0)'
                            % (counts.group(1), counts.group(2)))
    if sources is not None and staged and staged != set(sources):
        problems.append('the compile log\'s staged files are not identity.json\'s sources: missing %s, extra %s'
                        % (sorted(set(sources) - staged)[:5], sorted(staged - set(sources))[:5]))
    if closure is not None and staged and len(staged) != closure:
        problems.append('the compile log names %d staged files, the summary\'s closure is %d' % (len(staged), closure))
    return problems, staged


def head_problems(repo, head, *, sources=None, entrypoint_sha256=None, staged=None):
    """What is wrong with ``head`` as a receipt's source_head: a commit sha (40 hex) of this repository, whose checked-out
    sources hash to ``sources`` (name -> sha256), whose entrypoint hashes to ``entrypoint_sha256``, and which holds every
    ``staged`` file."""
    if not isinstance(head, str) or not COMMIT.match(head):
        shown = head if not isinstance(head, str) else head[:60] + ('...' if len(head) > 60 else '')
        return ['source_head is not a commit sha (40 lowercase hex): %r' % (shown,)]
    kind = _git(repo, 'cat-file', '-t', head)
    if kind.returncode != 0 or kind.stdout.strip() != b'commit':
        return ['source_head %s is not a commit in this repository' % head[:12]]
    problems = []
    expected = dict(sources or {})
    if entrypoint_sha256 is not None:
        expected.setdefault(MAIN, entrypoint_sha256)
        if expected[MAIN] != entrypoint_sha256:
            problems.append('the receipt\'s source_sha256 is not identity.json\'s %s' % MAIN)
    for name, digest in sorted(expected.items()):
        blob = _git(repo, 'show', head + ':' + name)
        if blob.returncode != 0:
            problems.append('%s is not in source_head %s' % (name, head[:12]))
        elif _sha256(checked_out(name, blob.stdout)) != digest:
            problems.append('%s at source_head %s does not hash to %s' % (name, head[:12], digest[:12]))
    for name in sorted(set(staged or ()) - set(expected)):
        if _git(repo, 'cat-file', '-e', head + ':' + name).returncode != 0:
            problems.append('the staged %s is not in source_head %s' % (name, head[:12]))
    return problems


def _log_path(compile_root, summary):
    root_log = Path(compile_root) / LOG
    if root_log.is_file():
        return root_log
    named = summary.get('log')
    if isinstance(named, str) and named and Path(named).is_file():
        return Path(named)
    return None


def fields(repo, compile_root, keep_log_in=None):
    """(receipt fields, problems) from a compile root's compile-summary.json and full log; keeps the log on success."""
    compile_root = Path(compile_root)
    try:
        summary = json.loads((compile_root / SUMMARY).read_text(encoding='utf-8-sig'))
    except (OSError, ValueError) as exc:
        return None, ['%s is missing or unreadable: %s' % (SUMMARY, exc)]
    problems = []
    if summary.get('worktree_dirty') is not False:
        problems.append('the compiled worktree was not clean (worktree_dirty %r): no commit names its source'
                        % (summary.get('worktree_dirty'),))
    log = _log_path(compile_root, summary)
    if log is None:
        problems.append('the full compile log is not kept: neither %s nor the summary\'s log path exists (only %s)'
                        % (compile_root / LOG, SUMMARY))
        raw, staged = None, set()
    else:
        raw = log.read_bytes()
        found, staged = log_problems(raw, result_line=summary.get('result_line'), closure=summary.get('closure'))
        problems += found
    head = summary.get('worktree_head')
    problems += head_problems(repo, head, entrypoint_sha256=summary.get('entrypoint_sha256'), staged=staged)
    if problems:
        return None, problems
    if keep_log_in is not None:
        kept = Path(keep_log_in) / LOG
        if kept.exists() and kept.read_bytes() != raw:
            return None, ['%s already holds a different log; nothing written' % kept]
        kept.parent.mkdir(parents=True, exist_ok=True)
        kept.write_bytes(raw)
        if _sha256(kept.read_bytes()) != _sha256(raw):
            return None, ['%s does not read back byte-exact' % kept]
    return dict(source_head=head, compile_log=LOG, compile_log_sha256=_sha256(raw), compile_log_bytes=len(raw),
                result_line=read_log(raw)[2][0]), []


def check(repo, folder):
    """Problems with a candidate folder against (a) and (b); an empty list is clean."""
    folder = Path(folder)
    try:
        receipt = json.loads((folder / 'compile-receipt.json').read_text(encoding='utf-8-sig'))
        identity = json.loads((folder / 'identity.json').read_text(encoding='utf-8-sig'))
    except (OSError, ValueError) as exc:
        return ['compile-receipt.json or identity.json is missing or unreadable: %s' % exc]
    sources = identity.get('sources') or {}
    problems = head_problems(repo, receipt.get('source_head'), sources=sources, entrypoint_sha256=receipt.get('source_sha256'))
    head = receipt.get('source_head')
    if not problems and _git(repo, 'merge-base', '--is-ancestor', head, 'HEAD').returncode != 0:
        problems.append('source_head %s is not an ancestor of HEAD' % head[:12])
    if receipt.get('compile_log') != LOG:
        problems.append('the receipt does not name its kept log (compile_log %r, not %r)' % (receipt.get('compile_log'), LOG))
    log = folder / LOG
    if not log.is_file():
        problems.append('the full compile log is not kept in the folder (%s)' % LOG)
        return problems
    raw = log.read_bytes()
    if _sha256(raw) != receipt.get('compile_log_sha256'):
        problems.append('%s does not hash to the receipt\'s compile_log_sha256' % LOG)
    if len(raw) != receipt.get('compile_log_bytes'):
        problems.append('%s is %d bytes, the receipt says %r' % (LOG, len(raw), receipt.get('compile_log_bytes')))
    problems += log_problems(raw, result_line=receipt.get('result_line'), sources=sources)[0]
    return problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n', 1)[0])
    sub = parser.add_subparsers(dest='command', required=True)
    f = sub.add_parser('fields', help='receipt fields from a compile root; keeps the full log')
    f.add_argument('--repo', required=True)
    f.add_argument('--compile-root', required=True)
    f.add_argument('--keep-log-in')
    c = sub.add_parser('check', help='check a candidate folder')
    c.add_argument('--repo', required=True)
    c.add_argument('--folder', required=True)
    args = parser.parse_args(argv)
    if args.command == 'fields':
        result, problems = fields(args.repo, args.compile_root, args.keep_log_in)
        if problems:
            print('REFUSED: ' + '\n  '.join(problems), file=sys.stderr)
            return 1
        print(json.dumps(result, indent=2))
        return 0
    problems = check(args.repo, args.folder)
    if problems:
        print('FAIL %s:\n  %s' % (args.folder, '\n  '.join(problems)), file=sys.stderr)
        return 1
    print('OK %s' % args.folder)
    return 0


if __name__ == '__main__':
    sys.exit(main())
