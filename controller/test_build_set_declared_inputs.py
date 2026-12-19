"""build-set adds a DECLARED input the source SET omits; an undeclared name still refuses (Claude-Mac goatai#2943 7213040506).

Why: the EA writes an appended input only off its default (WriteSet, GOAT V1.49.mq5:593 for Engine_Mode; inputs 975-976 for the
B54 BRK_/ORB_ modes), so no catalog or hunt SET carries Engine_Mode or BRK_Mode. Before this change build-set read
values[name] for every change and raised KeyError('Engine_Mode') on the hunt hawk base (2026-11-27 07:59Z, Ops' Engine_Single
smoke), so no catalog base could become a single-engine or breakout template.

Fixture: the hunt hawk base SET (research seed-defaults hw2-hawk-trend-breakout.set, sha256 db36010a..., UTF-16 LE BOM, CRLF,
committed byte-identical under controller/fixtures/build-set, -text) against this tree's contracts/v149 inputs.json and
dependencies.json. Positive: Engine_Mode=Engine_Single (1) and BRK_Mode=BRK_NBar (1) are ADDED (with the single engine's
required Single_SL_ATR > 0 and a bias exit other than Smart Rescue, both changed lines the source already has), in declared
order, and the built SET passes validate_raw and the EA-init mirror. Negative: an undeclared name refuses; restating a declared
default the omitted line already means refuses; and an added input that the EA would refuse at init (BRK_Mode on the grid
engine; the single engine without its stop) refuses with the init rule, before any output exists.

The case the port exists for (Claude-Mac goatai#2943 7357470579): a brk-start-seq template is the hawk base with BRK_Start_Seq=true
and a breakout mode on the grid engine. Positive: BRK_Start_Seq=true with BRK_Mode=BRK_NBar (1), and again with BRK_PriorDay
(2), are ADDED in declared order (BRK_Start_Seq is the last declared input, so its line ends the file), Engine_Mode stays omitted
(declared default Engine_Grid), the source's Delay_Trade=0 and Delay_Trade_Live=0 stay as they are, and the built SET passes
validate_set as an optimization template with the source's own search axes. Negative: each rule that guards the switch
(GOAT V1.49.mq5:5153-5155) refuses through build-set, before any output exists: the switch without a breakout mode, the switch
on the single engine, the switch with either delay on; and restating its declared default false refuses as a no-op.
"""
import hashlib
import json
from pathlib import Path
import shutil
import tempfile
import unittest

from studio_template_tools import build_set, validate_set
from studio_strategy_settings import read_values

HERE = Path(__file__).resolve().parent
FIXTURE = HERE / 'fixtures' / 'build-set' / 'hw2-hawk-trend-breakout.set'
FIXTURE_SHA256 = 'db36010a5e03c90664c97e543d391ebfc070aec1806822cf2a9468857866446a'
SINGLE_NBAR = {'Engine_Mode': '1', 'BRK_Mode': '1', 'Single_SL_ATR': '1.5||1.0||0.5||3.0||Y', 'Mode_Bias_Exit': '0'}
GRID_SEQ = {'BRK_Start_Seq': 'true', 'BRK_Mode': '1'}   # the brk-start-seq template: the switch and a breakout mode, grid engine


class BuildSetDeclaredInputsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        contracts = HERE / 'contracts' / 'v149'
        cls.schema = json.loads((contracts / 'inputs.json').read_text(encoding='utf-8-sig'))
        cls.policy = json.loads((contracts / 'dependencies.json').read_text(encoding='utf-8-sig'))

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(); self.root = Path(self.tmp.name)
        self.source = self.root / 'hawk.set'; shutil.copyfile(FIXTURE, self.source)

    def tearDown(self): self.tmp.cleanup()

    def build(self, changes, name='out.set'):
        spec = dict(ea_desc='Hawk base on the single engine with N-bar breakout', changes=changes,
                    rationale={key: 'Fixture change for the declared-input rule.' for key in changes},
                    summary='Fixture', entry_logic='Fixture', ladder_exits='Fixture', intended_role='Fixture')
        return build_set(self.source, self.root / name, spec, self.schema, self.policy, controller_version='test', ea_version='1.49')

    def test_fixture_is_the_hunt_hawk_base_and_omits_both_inputs(self):
        raw = FIXTURE.read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(), FIXTURE_SHA256)
        values = read_values(raw)
        self.assertNotIn('Engine_Mode', values); self.assertNotIn('BRK_Mode', values)
        self.assertIn('Engine_Mode', self.schema['inputs']); self.assertIn('BRK_Mode', self.schema['inputs'])

    def test_positive_control_adds_declared_engine_and_breakout_in_declared_order(self):
        record = self.build(SINGLE_NBAR)
        out = Path(record['output']['path']).read_bytes()
        self.assertTrue(out.startswith(b'\xff\xfe'))
        after = read_values(out); before = read_values(FIXTURE.read_bytes())
        self.assertEqual(after['Engine_Mode'], '1'); self.assertEqual(after['BRK_Mode'], '1')
        # every other source value unchanged; exactly the two added names are new
        self.assertEqual(set(after) - set(before), {'Engine_Mode', 'BRK_Mode'})
        for key in before:
            if key not in SINGLE_NBAR and key != 'EA_Desc': self.assertEqual(after[key], before[key], key)
        # declared order: each added line sits right after the last source input declared before it
        lines = [line.split('=', 1)[0] for line in out.decode('utf-16').splitlines() if '=' in line and not line.startswith(';')]
        order = list(self.schema['inputs'])
        for name in ('Engine_Mode', 'BRK_Mode'):
            i = lines.index(name)
            self.assertLess(order.index(lines[i - 1]), order.index(name))
            self.assertGreater(order.index(lines[i + 1]), order.index(name))
        text = out.decode('utf-16'); self.assertEqual(text.count('\r\n'), len(text.splitlines()))
        added = {c['input']: c for c in record['changes'] if c.get('added')}
        self.assertEqual(set(added), {'Engine_Mode', 'BRK_Mode'})
        self.assertIsNone(added['Engine_Mode']['before']); self.assertEqual(added['Engine_Mode']['declared_default'], '0')
        self.assertEqual(added['BRK_Mode']['declared_default'], '0')
        self.assertIn('(absent: declared default 0)', Path(record['support_path']).read_text(encoding='utf-8'))
        # the built SET is a valid optimization template under the installed schema and the EA-init mirror
        report = validate_set(Path(record['output']['path']), self.schema, self.policy, require_optimization=True)
        self.assertIn('Single_SL_ATR', report['active_axes'])

    def test_undeclared_name_still_refuses_before_any_output(self):
        with self.assertRaisesRegex(ValueError, 'Unknown input or reserved EA_Desc change: Not_A_Declared_Input'):
            self.build(SINGLE_NBAR | {'Not_A_Declared_Input': '1'})
        self.assertFalse((self.root / 'out.set').exists())

    def test_restating_the_declared_default_refuses(self):
        with self.assertRaisesRegex(ValueError, 'Engine_Mode is omitted by the source, which already means its declared default 0'):
            self.build({'Engine_Mode': '0'})
        with self.assertRaisesRegex(ValueError, 'BRK_Mode is omitted by the source'):
            self.build({'BRK_Mode': '0||0||0||0||N'})

    def test_added_input_the_ea_refuses_at_init_refuses(self):
        with self.assertRaisesRegex(ValueError, 'BRK_WITHOUT_SINGLE'):
            self.build({'BRK_Mode': '1'})
        with self.assertRaisesRegex(ValueError, 'SINGLE_SL_ATR_NOT_POSITIVE'):
            self.build({'Engine_Mode': '1', 'BRK_Mode': '1'})
        with self.assertRaisesRegex(ValueError, 'Undeclared enum'):
            self.build(SINGLE_NBAR | {'BRK_Mode': '7'})
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ['hawk.set'])

    def test_grid_sequence_started_on_a_breakout_builds_and_validates(self):
        before = read_values(FIXTURE.read_bytes())
        self.assertNotIn('BRK_Start_Seq', before); self.assertIn('BRK_Start_Seq', self.schema['inputs'])
        self.assertEqual(before['Delay_Trade'].split('||')[0], '0'); self.assertEqual(before['Delay_Trade_Live'].split('||')[0], '0')
        source_axes = validate_set(FIXTURE, self.schema, self.policy, require_optimization=True)['active_axes']
        order = list(self.schema['inputs']); self.assertEqual(order[-1], 'BRK_Start_Seq')
        for mode in ('1', '2'):   # BRK_NBar, BRK_PriorDay
            with self.subTest(BRK_Mode=mode):
                changes = GRID_SEQ | {'BRK_Mode': mode}
                record = self.build(changes, name='seq-' + mode + '.set')
                out = Path(record['output']['path']).read_bytes()
                self.assertTrue(out.startswith(b'\xff\xfe'))
                after = read_values(out)
                self.assertEqual(after['BRK_Start_Seq'], 'true'); self.assertEqual(after['BRK_Mode'], mode)
                # grid engine: Engine_Mode is not written, so the EA reads its declared default Engine_Grid
                self.assertNotIn('Engine_Mode', after)
                self.assertEqual(set(after) - set(before), {'BRK_Start_Seq', 'BRK_Mode'})
                for key in before:
                    if key != 'EA_Desc': self.assertEqual(after[key], before[key], key)   # both delays stay 0, as the switch needs
                # declared order: BRK_Mode between its declared neighbours; BRK_Start_Seq, the last declared input, ends the file
                lines = [line.split('=', 1)[0] for line in out.decode('utf-16').splitlines() if '=' in line and not line.startswith(';')]
                i = lines.index('BRK_Mode')
                self.assertLess(order.index(lines[i - 1]), order.index('BRK_Mode'))
                self.assertGreater(order.index(lines[i + 1]), order.index('BRK_Mode'))
                self.assertEqual(lines[-1], 'BRK_Start_Seq'); self.assertLess(order.index(lines[-2]), order.index('BRK_Start_Seq'))
                text = out.decode('utf-16'); self.assertEqual(text.count('\r\n'), len(text.splitlines()))
                added = {c['input']: c for c in record['changes'] if c.get('added')}
                self.assertEqual(set(added), {'BRK_Start_Seq', 'BRK_Mode'})
                self.assertIsNone(added['BRK_Start_Seq']['before']); self.assertEqual(added['BRK_Start_Seq']['declared_default'], 'false')
                self.assertEqual(added['BRK_Mode']['declared_default'], '0')
                self.assertIn('(absent: declared default false)', Path(record['support_path']).read_text(encoding='utf-8'))
                # built and validated: an optimization template under the installed schema and the EA-init mirror,
                # searching exactly the source's axes (the switch and the mode add none)
                report = validate_set(Path(record['output']['path']), self.schema, self.policy, require_optimization=True)
                self.assertEqual(report['kind'], 'optimization_template')
                self.assertEqual(report['active_axes'], source_axes)

    def test_switch_rules_refuse_through_build_set_before_any_output(self):
        with self.assertRaisesRegex(ValueError, 'BRK_SEQ_WITHOUT_BRK'):
            self.build({'BRK_Start_Seq': 'true'})
        with self.assertRaisesRegex(ValueError, 'BRK_SEQ_WITH_SINGLE'):
            self.build(SINGLE_NBAR | {'BRK_Start_Seq': 'true'})
        with self.assertRaisesRegex(ValueError, 'BRK_SEQ_WITH_DELAY'):
            self.build(GRID_SEQ | {'Delay_Trade': '1'})
        with self.assertRaisesRegex(ValueError, 'BRK_SEQ_WITH_DELAY'):
            self.build(GRID_SEQ | {'Delay_Trade_Live': '1'})
        with self.assertRaisesRegex(ValueError, 'BRK_Start_Seq is omitted by the source, which already means its declared default false'):
            self.build({'BRK_Start_Seq': 'false', 'BRK_Mode': '1'})
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ['hawk.set'])


if __name__ == '__main__':
    unittest.main()
