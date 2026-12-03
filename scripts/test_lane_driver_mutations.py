"""Mutation check for the detached seed, catch-up and hold-up drivers (demo_agent, studio_durable_driver), goatai#1885.

Each guard that keeps a detached lane drive safe is removed in a temporary copy of controller/, and
controller/test_demo_lane_driver.py must fail: the caller's own checks and start record before the
detach, one live driver per terminal, the worker's reservation identity, the durable host's exact
lane validation, the recorded worker refusal and the foreground budget cap, and that only driver
records (never the durable host's receipts, never the driver's own record) can refuse a driver. Since
goatai#2587 6253493569 also: the caller's package pre-check, which shares the drive's own checks and never falls
through on doubt, and the worker's 'refused' record. Since INV-LEASE-01 (Claude-Mac goatai#2943 7373425273) also: each
lane step's 30 s wait for the terminal lease (prepare, foreground and detached start, report), a read that cannot wait,
and a detached resume that still refuses at once. The repository is never modified. Works with an embedded Python that
ignores cwd.
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

CONTROLLER = Path(__file__).resolve().parent.parent / 'controller'
RUNNER = ('import sys,unittest\n'
          'root=sys.argv[1]\n'
          'sys.path[:]=[p for p in sys.path if not p.rstrip("\\\\/").lower().endswith("controller")]\n'
          'sys.path.insert(0,root)\n'
          'suite=unittest.defaultTestLoader.discover(root,pattern="test_demo_lane_driver.py",top_level_dir=root)\n'
          'result=unittest.TextTestRunner(stream=open(sys.argv[2],"w"),verbosity=1).run(suite)\n'
          'sys.exit(0 if result.wasSuccessful() else 1)\n')
AGENT = 'demo_agent.py'
HOST = 'studio_durable_driver.py'
SEED = 'studio_seed.py'
PRECHECK = "                    self._seed_runner(controller, kind).precheck_start(batch_id)\n"
MUTATIONS = [
    ('detached start skips the caller\'s checks and start record', AGENT,
     "                with self._studio(kind + '-start', idle=True, job_id=batch_id) as (controller, broker):\n"
     "                    self._seed_unoccupied(kind)\n"
     "                    # The package refusals the worker would raise first (old research profile, unpinned inputs) are raised\n"
     "                    # here, before the start record, so this command returns them with their refusal_code (goatai#2587 6253493569).\n"
     + PRECHECK + "                    self._lane_start_record(kind, batch_id, controller, broker)",
     "                pass"),
    # goatai#2587 6253493569 / Claude-Mac 6253512510: an old package refused only inside the worker was a silent no-op.
    ('detached start skips the package pre-check', AGENT, PRECHECK, ""),
    ('the pre-check falls through to a launch on doubt', SEED,
     "        except (GateBusy,ValueError,OSError,KeyError) as exc:\n",
     "        except (GateBusy,ValueError,OSError,KeyError) as exc:\n            return\n"),
    ('the pre-check runs its own copy of the start checks', SEED,
     "        if state['status']!='prepared':return\n        self._start_refusals(batch_id,manifest)",
     "        if state['status']!='prepared':return\n        self._verify_prepared(batch_id,manifest)"),
    ('a worker refusal is recorded as a crash', AGENT,
     "                    worker.update(status='refused', refusal_code=exc.code, refusal_fields=dict(exc.fields))", "                    pass"),
    ('a second detached driver allowed', AGENT,
     "            live = self._live_lane_worker(retire=True)\n            if live is not None:\n                if Path(live[0]) == worker_path:",
     "            live = None\n            if live is not None:\n                if Path(live[0]) == worker_path:"),
    ('reservation and launch outside the terminal lock', AGENT,
     "        with self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS if initial else 0):\n"
     "            # Under this lock, a launch whose task provably never ran",
     "        with nullcontext():\n            # Under this lock, a launch whose task provably never ran"),
    # INV-LEASE-01: a lane step waits for the terminal lease (the desktop follower's post-run read), a read never does.
    ('lane steps refuse at once again', AGENT,
     "    LANE_STEP_WAIT_SECONDS = 30\n", "    LANE_STEP_WAIT_SECONDS = 0\n"),
    ('prepare refuses at once while a read holds the lease', AGENT,
     "        with self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS), \\\n                self._studio(kind + '-prepare'",
     "        with self._exclusive(), \\\n                self._studio(kind + '-prepare'"),
    ('the foreground start refuses at once while a read holds the lease', AGENT,
     "        with (nullcontext() if locked else self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS)), \\\n",
     "        with (nullcontext() if locked else self._exclusive()), \\\n"),
    ('the detached start refuses at once while a read holds the lease', AGENT,
     "        with self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS if initial else 0):\n",
     "        with self._exclusive():\n"),
    ('a detached resume waits for the lease too', AGENT,
     "        with self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS if initial else 0):\n",
     "        with self._exclusive(wait_seconds=self.LANE_STEP_WAIT_SECONDS):\n"),
    ('the report refuses at once while a read holds the lease', AGENT,
     "        with self._seed_scope(kind + '-report', batch_id, kind, wait_seconds=self.LANE_STEP_WAIT_SECONDS) as",
     "        with self._seed_scope(kind + '-report', batch_id, kind) as"),
    ('the broker readback drops the wait', AGENT,
     "        with terminal_lease(self.root, purpose='broker readback', wait_seconds=wait_seconds,",
     "        with terminal_lease(self.root, purpose='broker readback', wait_seconds=0,"),
    ('a read may wait for the lease', AGENT,
     "        if read and wait_seconds:\n            raise ValueError('A read never waits for the terminal lease')\n", ""),
    # Anchored on the lane launch's own comment: the bare line is also a substring of run-batch's deeper-indented
    # copy, which comes first in the file, so the mutation used to land there and miss the lane path locally.
    ('an unconfirmed launch envelope overwritten', AGENT,
     "            # Re-read: the durable host may already have retained its launch envelope (Codex P1 on GOAT-EA#162).\n"
     "            current = read_json(worker_path) if worker_path.is_file() else dict(worker)",
     "            # Re-read: the durable host may already have retained its launch envelope (Codex P1 on GOAT-EA#162).\n"
     "            current = dict(worker)"),
    ('the caller regresses a newer worker state', AGENT,
     "        if worker.get('status') == 'reserved' and worker.get('nonce') == nonce:", "        if True:"),
    ('other lane work ignores a live detached driver', AGENT,
     "        live = self._live_lane_worker(exclude=exclude)", "        live = None"),
    ('worker drives with a changed reservation', AGENT,
     "        if (worker.get('nonce') != nonce or worker.get('kind') != kind",
     "        if False and (worker.get('nonce') != nonce or worker.get('kind') != kind"),
    ('worker refusal not recorded', AGENT,
     "            worker.update(status='failed', error=str(exc)[:2000])", "            pass"),
    ('foreground budget uncapped', AGENT,
     "    if args.max_seconds > DemoAgent.LANE_FOREGROUND_MAX_SECONDS:", "    if False:"),
    ('durable host accepts a changed lane budget', HOST,
     "    if type(remaining) is not int or not 1 <= remaining <= 3600 or str(remaining) != budget:",
     "    if type(remaining) is not int or not 1 <= remaining <= 3600:"),
    ('durable host accepts another script', HOST,
     "        raise ValueError('Only the installed controller driver is accepted')\n    kind, batch_id, nonce, budget, mode",
     "        pass\n    kind, batch_id, nonce, budget, mode"),
    ('durable host accepts a non-canonical lane worker path', HOST,
     "        raise ValueError('Lane driver log/worker path is not canonical')", "        pass"),
    # goatai#1885 (beta.23): the driver's own <nonce>.started.json was read as a live lane record, so every
    # detached seed, catch-up and hold-up driver refused itself ("A live seed driver (None) owns this terminal").
    ('driver scans read the durable host receipts as records', AGENT,
     "        return sorted(path for path in folder.glob('*.json') if pattern.fullmatch(path.name)) if folder.is_dir() else []",
     "        return sorted(folder.glob('*.json')) if folder.is_dir() else []"),
    ('the lane record name admits receipts', AGENT,
     "LANE_WORKER_RECORD = re.compile(r'(?:' + '|'.join(LANES) + r')-[A-Za-z0-9_-]{1,80}\\.json')",
     "LANE_WORKER_RECORD = re.compile(r'(?:' + '|'.join(LANES) + r')-[A-Za-z0-9_.-]{1,80}\\.json')"),
    ('the batch record name admits receipts', AGENT,
     "BATCH_WORKER_RECORD = re.compile(r'[A-Za-z0-9_-]{1,80}\\.json')",
     "BATCH_WORKER_RECORD = re.compile(r'[A-Za-z0-9_.-]{1,80}\\.json')"),
    ('a detached driver refuses its own record', AGENT,
     "            if record.get('pid') == os.getpid():\n                continue",
     "            if False:\n                continue"),
]


def main():
    caught = 0
    for label, name, old, new in MUTATIONS:
        with tempfile.TemporaryDirectory() as work:
            copy = Path(work) / 'controller'
            shutil.copytree(CONTROLLER, copy, ignore=shutil.ignore_patterns('__pycache__'))
            module = copy / name
            text = module.read_text(encoding='utf-8').replace('\r\n', '\n')
            if old not in text:
                raise SystemExit('mutation anchor missing: ' + label)
            module.write_text(text.replace(old, new, 1), encoding='utf-8')
            log = Path(work) / 'log.txt'
            result = subprocess.run([sys.executable, '-B', '-c', RUNNER, str(copy), str(log)], timeout=900,
                                    capture_output=True, text=True,
                                    creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
            report = log.read_text(encoding='utf-8') if log.exists() else ''
            # Caught means the lane driver tests ran and failed, not that the copy broke.
            failed = result.returncode == 1 and 'FAILED (' in report and 'ImportError' not in report and 'SyntaxError' not in report
            caught += failed
            print(('CAUGHT ' if failed else 'MISSED ') + label)
    print(f'{caught}/{len(MUTATIONS)} mutations caught')
    return 0 if caught == len(MUTATIONS) else 1


if __name__ == '__main__':
    sys.exit(main())
