"""The compile-receipt rule (goatai#2943 7237988754, the B57 plan's owed tooling): (a) the full compile log is kept with
every build, (b) source_head is the compiled commit's sha. The tool refuses each way a receipt can miss them, on fixtures,
and every candidate folder after the B57 assembly passes it.

Run: python scripts/test_candidate_compile_receipt.py (the tool sits next to this file).
"""
import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import candidate_compile_receipt as tool   # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
# The candidate folders committed before the rule (the B57 assembly), closed: every folder added after it must pass check.
# B38..B50, EX33 and SM32 name their commit but keep no log in the folder; B51..B56 wrote source_head as prose; SP30 and
# SM31 name no source_head at all.
PREDATES_RULE = frozenset({
    'beta17-B38', 'beta17-B39', 'beta17-B40', 'beta17-B41', 'beta17-B43', 'beta17-B44', 'beta17-B45', 'beta17-B46',
    'beta17-B47', 'beta17-B49a', 'beta17-B50', 'beta17-B51', 'beta17-B52', 'beta17-B53', 'beta17-B54', 'beta17-B55',
    'beta17-B56', 'ea-experience-EX33', 'ndx-symbol-map-SM31', 'start-protocol-SP30', 'terminal-isolation-SM32',
})
PROSE_HEADS = ('beta17-B51', 'beta17-B52', 'beta17-B53', 'beta17-B54', 'beta17-B55', 'beta17-B56')
RESULT = "Result: 0 errors, 0 warnings, 1234 ms elapsed, cpu='X64 Regular'"
MAIN_TEXT = '\ufeff#define   GOAT_BUILD_ID "V9.99-TEST-1"\r\n#include "A.mqh"\r\n#include "B.mqh"\r\n'
A_TEXT = '\ufeffint a=1;\r\n'
B_TEXT = '\ufeffint b=2;\r\n'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(repo, *args):
    return subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@example.invalid', '-c', 'core.autocrlf=false',
                           '-c', 'commit.gpgsign=false', *args], cwd=repo, capture_output=True, check=True).stdout.decode().strip()


def render_log(stage, root, files, result=RESULT, compiling=1):
    """A MetaEditor log as it writes one: UTF-16LE with a BOM, CRLF, the entrypoint compiled, each staged file included."""
    lines = ['']
    for _ in range(compiling):
        lines.append('%s\\GOAT V1.49.mq5 : information: compiling %s\\GOAT V1.49.mq5' % (stage, stage))
    for name in files:
        lines.append('%s\\GOAT V1.49.mq5 : information: including %s\\%s' % (stage, stage, name))
    lines.append('%s\\GOAT V1.49.mq5 : information: including %s\\MQL5\\Include\\Trade\\Trade.mqh' % (stage, root))
    lines += [' : information: code generated', result, '']
    return b'\xff\xfe' + '\r\n'.join(lines).encode('utf-16-le')


class Fixture(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.repo = self.tmp / 'repo'
        self.repo.mkdir()
        git(self.repo, 'init', '-q')
        self.files = {'GOAT V1.49.mq5': MAIN_TEXT, 'A.mqh': A_TEXT, 'B.mqh': B_TEXT}
        for name, text in self.files.items():
            (self.repo / name).write_bytes(text.encode('utf-8'))
        git(self.repo, 'add', '-A')
        git(self.repo, 'commit', '-q', '-m', 'the compiled tree')
        self.head = git(self.repo, 'rev-parse', 'HEAD')
        self.sources = {name: sha(text.encode('utf-8')) for name, text in self.files.items()}
        self.root = self.tmp / 'G' / 'ea-B99' / 'B99-candidate'
        self.stage = str(self.root / 'MQL5' / 'Experts' / '.claude-build' / 'B99-candidate')
        self.root.mkdir(parents=True)
        self.log = render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'])
        (self.root / 'compile.log').write_bytes(self.log)
        self.summary = dict(label='B99-candidate', kind='candidate', worktree_head=self.head, worktree_dirty=False, closure=3,
                            result_line=RESULT, entrypoint_sha256=self.sources['GOAT V1.49.mq5'],
                            log=self.stage + '\\compile.log')
        self.write_summary()

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def write_summary(self, **changes):
        # compile-ea.ps1 writes it with PowerShell's ConvertTo-Json (UTF-8 with a BOM).
        (self.root / 'compile-summary.json').write_bytes(b'\xef\xbb\xbf' + json.dumps(self.summary | changes, indent=4).encode())

    def fields(self, keep=None):
        return tool.fields(self.repo, self.root, keep)

    def make_folder(self, **receipt_changes):
        """A candidate folder committed on top of the compiled tree, as the candidate PR adds it."""
        folder = self.repo / 'candidate-builds' / 'beta17-B99'
        result, problems = self.fields(folder)
        self.assertEqual(problems, [])
        identity = dict(build_id='V9.99-TEST-1', build_marker='B99', sources=self.sources, compile='compile-receipt.json')
        receipt = dict(schema='goat-ea-hotfix-build-v1', source_sha256=self.sources['GOAT V1.49.mq5'], outcome='COMPILE_OK',
                       **result) | receipt_changes
        (folder / 'identity.json').write_text(json.dumps(identity, indent=2), encoding='utf-8')
        (folder / 'compile-receipt.json').write_text(json.dumps(receipt, indent=2), encoding='utf-8')
        git(self.repo, 'add', '-A')
        git(self.repo, 'commit', '-q', '-m', 'the candidate folder')
        return folder


class FieldsTests(Fixture):
    def test_fields_name_the_commit_and_keep_the_full_log_byte_exact(self):
        folder = self.tmp / 'folder'
        result, problems = self.fields(folder)
        self.assertEqual(problems, [])
        self.assertEqual(result, dict(source_head=self.head, compile_log='compile.log', compile_log_sha256=sha(self.log),
                                      compile_log_bytes=len(self.log), result_line=RESULT))
        self.assertEqual((folder / 'compile.log').read_bytes(), self.log)

    def test_the_summarys_own_log_path_counts_when_the_root_has_no_copy(self):
        stage = Path(self.stage)
        stage.mkdir(parents=True)
        (self.root / 'compile.log').replace(stage / 'compile.log')
        result, problems = self.fields()
        self.assertEqual(problems, [])
        self.assertEqual(result['compile_log_sha256'], sha(self.log))

    def test_refuses_when_only_the_summary_is_kept(self):
        (self.root / 'compile.log').unlink()
        folder = self.tmp / 'folder'
        result, problems = self.fields(folder)
        self.assertIsNone(result)
        self.assertTrue(any('full compile log is not kept' in p for p in problems), problems)
        self.assertFalse(folder.exists(), 'nothing is written on a refusal')

    def test_refuses_a_head_that_is_not_a_commit_sha(self):
        for head, why in (('the commit that adds this folder (its parent %s)' % self.head, 'not a commit sha'),
                          (self.head[:12], 'not a commit sha'), (self.head.upper(), 'not a commit sha'), (None, 'not a commit sha'),
                          ('0' * 40, 'not a commit in this repository'),
                          (git(self.repo, 'rev-parse', 'HEAD^{tree}'), 'not a commit in this repository')):
            self.write_summary(worktree_head=head)
            result, problems = self.fields(self.tmp / 'folder')
            self.assertIsNone(result, head)
            self.assertTrue(any(why in p for p in problems), (head, problems))
            self.assertFalse((self.tmp / 'folder').exists())

    def test_refuses_a_dirty_or_unstated_worktree(self):
        for dirty in (True, None, 'false'):
            self.write_summary(worktree_dirty=dirty)
            self.assertTrue(any('not clean' in p for p in self.fields()[1]), dirty)

    def test_refuses_an_entrypoint_the_commit_does_not_have(self):
        self.write_summary(entrypoint_sha256='e' * 64)
        self.assertTrue(any('GOAT V1.49.mq5 at source_head' in p for p in self.fields()[1]))

    def test_refuses_a_log_that_is_not_the_full_log_of_this_compile(self):
        cases = (
            (render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'], result=RESULT.replace('1234', '999')), 'Result line is'),
            (render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'], result=''), '0 Result lines'),
            (render_log(self.stage, str(self.root), ['A.mqh']), 'closure is 3'),
            (render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'], compiling=2), 'exactly once'),
            (render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh', 'C.mqh']), 'staged C.mqh is not in source_head'),
            ('Result: 0 errors, 0 warnings'.encode('utf-8'), 'exactly once'),
        )
        for raw, why in cases:
            (self.root / 'compile.log').write_bytes(raw)
            if why == 'staged C.mqh is not in source_head':
                self.write_summary(closure=4)
            result, problems = self.fields(self.tmp / 'folder')
            self.assertIsNone(result, why)
            self.assertTrue(any(why in p for p in problems), (why, problems))
            self.write_summary()

    def test_refuses_a_compile_that_did_not_succeed_cleanly_even_when_log_and_summary_agree(self):
        # Codex P2 on GOAT-EA#368: the log and the summary both say the compile failed; fields must still refuse.
        cases = (
            ("Result: 1 errors, 0 warnings, 1234 ms elapsed, cpu='X64 Regular'", 'did not succeed cleanly: 1 errors, 0 warnings'),
            ("Result: 0 errors, 2 warnings, 1234 ms elapsed, cpu='X64 Regular'", 'did not succeed cleanly: 0 errors, 2 warnings'),
            ('Result: compile finished', 'does not state its error and warning counts'),
        )
        for result, why in cases:
            (self.root / 'compile.log').write_bytes(render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'], result=result))
            self.write_summary(result_line=result)
            got, problems = self.fields(self.tmp / 'folder')
            self.assertIsNone(got, why)
            self.assertTrue(any(why in p for p in problems), (why, problems))
        self.write_summary()

    def test_never_overwrites_a_different_kept_log(self):
        folder = self.tmp / 'folder'
        folder.mkdir()
        (folder / 'compile.log').write_bytes(b'another build')
        result, problems = self.fields(folder)
        self.assertIsNone(result)
        self.assertTrue(any('different log' in p for p in problems))
        self.assertEqual((folder / 'compile.log').read_bytes(), b'another build')

    def test_cli_prints_the_fields_or_refuses_with_exit_1(self):
        self.assertEqual(tool.main(['fields', '--repo', str(self.repo), '--compile-root', str(self.root)]), 0)
        self.write_summary(worktree_head='prose')
        self.assertEqual(tool.main(['fields', '--repo', str(self.repo), '--compile-root', str(self.root)]), 1)


class CheckTests(Fixture):
    def test_a_folder_made_from_the_fields_passes(self):
        folder = self.make_folder()
        self.assertEqual(tool.check(self.repo, folder), [])
        self.assertEqual(tool.main(['check', '--repo', str(self.repo), '--folder', str(folder)]), 0)

    def test_refuses_a_prose_head_as_b51_to_b56_wrote_it(self):
        prose = 'the commit that adds this folder (its parent %s, tree abc, is the compiled tree)' % self.head
        self.assertTrue(any('not a commit sha' in p for p in tool.check(self.repo, self.make_folder(source_head=prose))))

    def test_refuses_a_head_off_the_line(self):
        # A side commit with the very same sources: everything hashes, but it is not the line's history.
        git(self.repo, 'checkout', '-q', '-b', 'side')
        (self.repo / 'notes.txt').write_bytes(b'side\r\n')
        git(self.repo, 'add', '-A')
        git(self.repo, 'commit', '-q', '-m', 'a side commit')
        off_line = git(self.repo, 'rev-parse', 'HEAD')
        git(self.repo, 'checkout', '-q', '-')
        problems = tool.check(self.repo, self.make_folder(source_head=off_line))
        self.assertEqual(problems, ['source_head %s is not an ancestor of HEAD' % off_line[:12]])

    def test_refuses_a_head_whose_tree_is_not_the_compiled_one(self):
        (self.repo / 'A.mqh').write_bytes(b'\xef\xbb\xbfint a=9;\r\n')
        git(self.repo, 'commit', '-q', '-am', 'a later change')
        later = git(self.repo, 'rev-parse', 'HEAD')
        problems = tool.check(self.repo, self.make_folder(source_head=later))
        self.assertTrue(any('A.mqh at source_head' in p for p in problems), problems)

    def test_refuses_a_head_whose_sources_are_not_the_identity(self):
        folder = self.make_folder()
        identity = json.loads((folder / 'identity.json').read_text(encoding='utf-8'))
        identity['sources']['B.mqh'] = 'b' * 64
        (folder / 'identity.json').write_text(json.dumps(identity), encoding='utf-8')
        problems = tool.check(self.repo, folder)
        self.assertTrue(any('B.mqh at source_head' in p for p in problems), problems)

    def test_refuses_a_folder_without_its_full_log(self):
        folder = self.make_folder()
        (folder / 'compile.log').unlink()
        self.assertTrue(any('not kept in the folder' in p for p in tool.check(self.repo, folder)))
        folder = self.make_folder(compile_log=None)
        self.assertTrue(any('does not name its kept log' in p for p in tool.check(self.repo, folder)))

    def test_refuses_a_changed_log(self):
        folder = self.make_folder()
        raw = bytearray((folder / 'compile.log').read_bytes())
        raw[-4] ^= 1
        (folder / 'compile.log').write_bytes(bytes(raw))
        problems = tool.check(self.repo, folder)
        self.assertTrue(any('compile_log_sha256' in p for p in problems), problems)

    def test_refuses_a_log_whose_staged_files_are_not_the_identity(self):
        folder = self.make_folder()
        log = render_log(self.stage, str(self.root), ['A.mqh'])
        receipt = json.loads((folder / 'compile-receipt.json').read_text(encoding='utf-8'))
        receipt.update(compile_log_sha256=sha(log), compile_log_bytes=len(log))
        (folder / 'compile-receipt.json').write_text(json.dumps(receipt), encoding='utf-8')
        (folder / 'compile.log').write_bytes(log)
        problems = tool.check(self.repo, folder)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("missing ['B.mqh']", problems[0])

    def test_refuses_a_failed_compile_whose_log_and_receipt_agree(self):
        # Codex P2 on GOAT-EA#368: a committed folder whose kept log and receipt both say "1 errors" (outcome still COMPILE_OK).
        folder = self.make_folder()
        failed = "Result: 1 errors, 0 warnings, 1234 ms elapsed, cpu='X64 Regular'"
        log = render_log(self.stage, str(self.root), ['A.mqh', 'B.mqh'], result=failed)
        receipt = json.loads((folder / 'compile-receipt.json').read_text(encoding='utf-8'))
        receipt.update(compile_log_sha256=sha(log), compile_log_bytes=len(log), result_line=failed, outcome='COMPILE_OK')
        (folder / 'compile-receipt.json').write_text(json.dumps(receipt), encoding='utf-8')
        (folder / 'compile.log').write_bytes(log)
        problems = tool.check(self.repo, folder)
        self.assertTrue(any('did not succeed cleanly: 1 errors' in p for p in problems), problems)

    def test_refuses_a_receipt_whose_result_line_is_not_the_logs(self):
        folder = self.make_folder(result_line=RESULT.replace('0 warnings', '1 warnings'))
        self.assertTrue(any('Result line is' in p for p in tool.check(self.repo, folder)))


class RepositoryTests(unittest.TestCase):
    """The rule on this repository's own candidate folders."""

    def folders(self):
        return sorted(p for p in (ROOT / 'candidate-builds').iterdir() if (p / 'compile-receipt.json').is_file())

    def test_every_folder_after_the_rule_names_its_commit_and_keeps_its_full_log(self):
        names = {p.name for p in self.folders()}
        self.assertLessEqual(PREDATES_RULE, names, 'the closed list names only folders that exist')
        for folder in self.folders():
            if folder.name not in PREDATES_RULE:
                self.assertEqual(tool.check(ROOT, folder), [], folder.name)

    def test_the_prose_heads_are_refused_and_a_named_commit_resolves(self):
        # The real defect: B51..B56 receipts name no commit, so resolve_build finds no source for their binaries.
        for name in PROSE_HEADS:
            receipt = json.loads((ROOT / 'candidate-builds' / name / 'compile-receipt.json').read_text(encoding='utf-8'))
            self.assertTrue(receipt['source_head'].startswith('the commit that adds this folder'), name)
            self.assertIn('not a commit sha', tool.head_problems(ROOT, receipt['source_head'])[0], name)
        # And a receipt that names its commit (B47, ccb0a071): every source of its identity hashes there.
        folder = ROOT / 'candidate-builds' / 'beta17-B47'
        receipt = json.loads((folder / 'compile-receipt.json').read_text(encoding='utf-8'))
        identity = json.loads((folder / 'identity.json').read_text(encoding='utf-8'))
        self.assertEqual(tool.head_problems(ROOT, receipt['source_head'], sources=identity['sources'],
                                            entrypoint_sha256=receipt['source_sha256']), [])

    def test_kept_logs_are_not_ignored_or_normalised(self):
        probe = 'candidate-builds/beta17-B99/compile.log'
        ignored = subprocess.run(['git', 'check-ignore', '-q', probe], cwd=ROOT)
        self.assertEqual(ignored.returncode, 1, 'a kept compile.log is not git-ignored')
        attrs = subprocess.run(['git', 'check-attr', 'text', '--', probe], cwd=ROOT, capture_output=True, check=True).stdout.decode()
        self.assertTrue(attrs.strip().endswith(': text: unset'), attrs)


if __name__ == '__main__':
    unittest.main()
