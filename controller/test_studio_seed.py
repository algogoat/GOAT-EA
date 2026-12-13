import copy
import hashlib
from pathlib import Path
import tempfile
import json
import sqlite3
from unittest.mock import patch
import studio_fast_fail
import studio_seed
import studio_seed_process
import studio_seed_results
from types import SimpleNamespace
import unittest
from xml.sax.saxutils import escape

from studio_bridge import write_json
from studio_installation import read_json
from studio_seed import SeedRunner
from studio_seed_results import collect,HEADERS
from studio_seed_slot import guard_active_seed


def xml_result(member,rows):
    props={'Title':member['xml_title'],'Author':'GOAT SeedFarming','Server':member['account']['server'],'Mode':'SeedFarming','Target':str(member['frame_target']),'Strategy':member['alias']}
    def row(values):return '<Row>'+''.join('<Cell><Data ss:Type="'+('Number' if isinstance(v,(int,float)) else 'String')+'">'+escape(str(v))+'</Data></Cell>' for v in values)+'</Row>'
    axes=list(member['axes']) if rows else []
    return ('<?xml version="1.0" encoding="UTF-8"?><Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet"><DocumentProperties xmlns="urn:schemas-microsoft-com:office:office">'+''.join('<'+k+'>'+escape(v)+'</'+k+'>' for k,v in props.items())+'</DocumentProperties><Worksheet ss:Name="Tester Optimizator Results"><Table>'+row(HEADERS+axes)+''.join(row(r) for r in rows)+'</Table></Worksheet></Workbook>').encode()


class SeedTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.root=Path(self.tmp.name)
        self.now=1000000.0;self.process_state=dict(pid=10,executable='terminal64.exe',created_utc='first');self.starts=[];self.closes=[];self.auto=False
        self.controller=SimpleNamespace(root=self.root/'controller',local=self.root/'local')
        self.controller.root.mkdir();(self.controller.local/'native-gate').mkdir(parents=True)
        data=self.root/'terminal';binary=data/'MQL5/Experts/GOAT-EA/GOAT V1.48.ex5';binary.parent.mkdir(parents=True);binary.write_bytes(b'ex5')
        self.controller.install=dict(terminal_data_root=str(data),common_files_root=str(self.root/'common'),terminal_executable=str(data/'terminal64.exe'),ea_relative_path='GOAT-EA\\GOAT V1.48.ex5',ea_version='1.48',ea_sha256=hashlib.sha256(b'ex5').hexdigest())
        self.controller.session=dict(account={'login':'123','server':'Test-Demo'})
        self.controller.schema={'source_sha256':'a'*64,'inputs':{'EA_Desc':dict(type='string',optimizable=False),'Period':dict(type='int',optimizable=True),'Size':dict(type='double',optimizable=True)}}
        self.controller.policy=dict(header_sha256='a'*64,main_sha256='b'*64,coverage='indicator_mode_gates_only',rules=[])
        self.owner=dict(owner='agent',generation=1,queue=[])
        self.controller.state=lambda:copy.deepcopy(self.owner)
        self.controller.bridge=SimpleNamespace(pump=lambda:None)
        self.controller.runtime=lambda **kw:({'loaded':True,'owner':self.owner['owner'],'generation':self.owner['generation']}, {})
        self.process=SimpleNamespace(inspect=lambda:copy.deepcopy(self.process_state),close=self.close,start=self.start)
        self.runner=SeedRunner(self.controller,process=self.process,clock=lambda:self.now,sleep=self.sleep)
        self.source=self.root/'source.set';self.source.write_bytes('; Source header\r\nEA_Desc=Original\r\nPeriod=10||10||5||20||Y\r\nSize=1.5\r\n'.encode('utf-16'))
        tester=dict(Expert=self.controller.install['ea_relative_path'],Symbol='EURUSD',Period='H1',Model=4,ExecutionMode=0,Optimization=2,OptimizationCriterion=6,FromDate='2026.01.01',ToDate='2026.03.01',ForwardMode=0,ForwardDate='',Deposit=10000,Currency='USD',Leverage='1:100',UseLocal=1,UseRemote=0,UseCloud=0,Visual=0)
        self.plan=dict(schema_version=1,max_attempts_per_job=1,job_timeout_seconds=30,cutoff=dict(min_fitness=0,min_trades=1),jobs=[dict(set_path=str(self.source),tester=tester,frame_target=2)])

    def tearDown(self):self.tmp.cleanup()
    def close(self,identity):
        self.assertEqual(identity,self.process_state);self.closes.append(identity);self.process_state=None
    def start(self,config):
        self.assertIsNone(self.process_state);self.starts.append(config)
        self.process_state=dict(pid=10+len(self.starts),executable='terminal64.exe',created_utc='run'+str(len(self.starts)))
        return copy.deepcopy(self.process_state)
    def sleep(self,seconds):
        self.now+=seconds
        if self.auto and self.starts and self.process_state:
            manifest=read_json(self.runner.path('batch')/'manifest.json');member=manifest['members'][len(self.starts)-1]
            self.output(member);self.process_state=None
    def prepare(self):return self.runner.prepare('batch',self.plan)
    def member(self,index=0):return read_json(self.runner.path('batch')/'manifest.json')['members'][index]
    def output(self,member,rows=None,suffix=None):
        rows=[[1,4,10,2,2,2,2,4,1,10,10],[2,-2,0,0,0,0,0,-2,0,0,15]] if rows is None else rows
        suffix=suffix or ('_N2_AvgFit=1.000_Health=50.00_Zero=1_AvgTrades=5.0_Best=4.000.xml' if rows else '_N0_AvgFit=0.000_Health=0.00_Zero=0_AvgTrades=0.0_Best=0.000.xml')
        path=Path(self.controller.install['common_files_root'])/'GOAT/SeedFarmingXML'/(member['output_base']+suffix);path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(xml_result(member,rows));return path

    def test_prepare_preserves_source_and_only_tags_description(self):
        original=self.source.read_bytes();result=self.prepare();m=self.member()
        self.assertEqual(self.source.read_bytes(),original);self.assertEqual(result['status'],'prepared');self.assertFalse(self.starts)
        new=Path(m['set_path']).read_bytes();self.assertTrue(new.startswith(b'\xff\xfe'))
        self.assertIn('@{mode=SeedFarming,n=2,from=2026.01.01,to=2026.03.01}',new.decode('utf-16'))
        ini=Path(m['config_path']).read_text(encoding='utf-16');self.assertIn('ShutdownTerminal=1',ini);self.assertIn('AllowLiveTrading=0',ini);self.assertNotIn('Password',ini)
        self.assertNotIn('BatchOnGoing',ini)

    def test_legacy_seed_pins_only_missing_optimizable_defaults(self):
        self.controller.schema['inputs'].update(
            BRK_Bars=dict(type='int', optimizable=True, default_expression='20'),
            BRK_TF_=dict(type='int', optimizable=True, default_expression='H1', enum_choices={'H1':60}),
            NY_Session=dict(type='string', optimizable=False, default_expression='"09:00-13:00"'))
        original = self.source.read_bytes()
        validated = self.runner.validate(self.plan)
        self.assertEqual(validated['jobs'][0]['axes'], {'Period':3})
        self.assertFalse(self.runner.path('batch').exists())
        self.prepare()
        member = self.member()
        frozen = studio_seed.read_values(Path(member['set_path']).read_bytes())
        self.assertEqual(self.source.read_bytes(), original)
        self.assertEqual(frozen['Period'], '10||10||5||20||Y')
        self.assertEqual(frozen['Size'], '1.5||1.5||0||1.5||N')
        self.assertEqual(frozen['BRK_Bars'], '20||20||0||20||N')
        self.assertEqual(frozen['BRK_TF_'], '60||60||0||60||N')
        self.assertNotIn('NY_Session', frozen)
        ini = Path(member['config_path']).read_text(encoding='utf-16')
        self.assertIn('BRK_Bars=20||20||0||20||N', ini)
        self.assertIn('BRK_TF_=60||60||0||60||N', ini)
        self.assertFalse(self.starts)

    def test_pins_do_not_override_stated_appended_values_or_strings(self):
        self.controller.schema['inputs'].update(
            BRK_Bars=dict(type='int', optimizable=True, default_expression='20'),
            Label=dict(type='string', optimizable=False))
        self.source.write_bytes((self.source.read_text(encoding='utf-16').replace('\n','\r\n') +
                                 'BRK_Bars=21\r\nLabel=literal||tail\r\n').encode('utf-16'))
        self.runner.validate(self.plan)
        render = studio_seed.explicit_optimization_inputs
        for before, after in [('BRK_Bars=21||21||0||21||N', 'BRK_Bars=20||20||0||20||N'),
                              ('literal||tail', 'literal||other'), ('Size=1.5', 'Size=2.5'),
                              ('Period=10||10||5||20||Y', 'Period=10||15||5||25||Y')]:
            with self.subTest(field=before), patch.object(studio_seed, 'explicit_optimization_inputs',
                    side_effect=lambda text,schema: render(text,schema).replace(before,after)):
                with self.assertRaisesRegex(ValueError, 'Pinned seed inputs changed'):
                    self.runner.validate(self.plan)
        self.assertFalse(self.starts)

    def test_missing_changed_or_extra_pins_refuse_before_prepare(self):
        self.controller.schema['inputs'].update(
            BRK_Bars=dict(type='int', optimizable=True, default_expression='20'),
            NY_Session=dict(type='string', optimizable=False, default_expression='"09:00-13:00"'))
        render = studio_seed.explicit_optimization_inputs
        for replacement in ['', 'BRK_Bars=21||21||0||21||N', 'BRK_Bars=20||10||1||30||N',
                            'BRK_Bars=20||10||1||30||Y', 'BRK_Bars=20||20||0||20||N\r\nNY_Session=09:00-13:00']:
            with self.subTest(pin=replacement), patch.object(studio_seed, 'explicit_optimization_inputs',
                    side_effect=lambda text,schema: render(text,schema).replace('BRK_Bars=20||20||0||20||N',replacement)):
                with self.assertRaisesRegex(ValueError, 'Pinned seed inputs changed'):
                    self.prepare()
                self.assertFalse(self.runner.path('batch').exists())
        self.assertFalse(self.starts)

    def test_matrix_complete_with_exact_candidate_values(self):
        second=copy.deepcopy(self.plan['jobs'][0]);second['tester']['Symbol']='GBPUSD';self.plan['jobs'].append(second)
        self.prepare();self.auto=True;state=self.runner.start('batch',10)
        self.assertEqual(state['status'],'completed');self.assertEqual(len(self.starts),2)
        self.assertEqual(len(self.closes),1);guard_active_seed(self.controller.root)
        result=self.runner.report('batch');row=result['members'][0]
        self.assertEqual(row['actual_frames'],2);self.assertEqual(row['summary']['health_percent'],50)
        self.assertEqual(row['summary']['qualifying_count'],1)
        result=read_json(row['result_path']);candidate=result['candidates'][0]
        exact=result['base_values']|candidate['value_overrides']
        self.assertEqual(exact['Size'],'1.5')
        self.assertEqual(exact['Period'],'10')
        self.assertNotIn('Size',candidate['value_overrides'])
        self.runner.resume('batch',1);self.assertEqual(len(self.starts),2)

    def test_a_cancel_request_stops_the_run_after_the_current_test(self):
        # goatai#2350 (Claude-Mac 6099078698 R2): while a driver holds the terminal lease, cancel is a request, honoured at
        # the next member boundary: the running member finishes, the remaining members are cancelled, nothing new starts.
        for symbol in ('GBPUSD','USDJPY'):
            extra=copy.deepcopy(self.plan['jobs'][0]);extra['tester']['Symbol']=symbol;self.plan['jobs'].append(extra)
        self.prepare();self.runner.start('batch',1);self.assertEqual(len(self.starts),1)          # member 1 running
        requested=self.runner.request_cancel('batch',now=self.now)
        self.assertEqual((requested['cancel_requested'],requested['plain']),(True,'Cancel requested: the run stops after the current test.'))
        self.assertTrue(self.runner.cancel_request_path('batch').is_file())
        self.assertEqual(len(self.closes),1,'the request itself closes nothing')
        self.auto=True;result=self.runner.resume('batch',30)                                       # member 1 finishes here
        self.assertTrue(result['cancel_request_honoured'])
        self.assertEqual(len(self.starts),1,'no member started after the request')
        state=read_json(self.runner.path('batch')/'state.json')
        self.assertEqual([m['status'] for m in state['members']],['completed','cancelled','cancelled'],
                         'the member in flight finished normally; only the ones after it were cancelled')
        self.assertEqual(len(self.closes),1,'only the monitor was ever closed: the current test was never cut short')
        self.assertFalse(self.runner.cancel_request_path('batch').exists())
        self.assertTrue((self.runner.path('batch')/'cancel-request.honoured.json').is_file(),'kept as the record of who stopped it')

    def slow_grant_reads(self,cost=2.6):
        # Each grant read costs `cost` s of the fake clock: two of them before the start step outlast a 5 s slice.
        grant=self.controller.state;reads=[]
        def slow():
            self.now+=cost;reads.append(self.now)
            return grant()
        self.controller.state=slow
        return reads

    def test_a_pass_that_begins_inside_its_slice_starts_the_member_and_the_slice_ends_after_that_pass(self):
        # goatai#2587 6396050245 (Banker, 2026-10-25): the reads before the start step outlasted the 5 s drive slice, and
        # the start check came after them, so it was never true and no catch-up member started in 40 min.
        second=copy.deepcopy(self.plan['jobs'][0]);second['tester']['Symbol']='GBPUSD';self.plan['jobs'].append(second)
        self.prepare();reads=self.slow_grant_reads()
        started=self.now;result=self.runner.start('batch',5)
        self.assertGreater(reads[1]-started,5,'the fixture puts the start step past the slice, as on Banker')
        self.assertEqual(len(self.starts),1,'the pass began inside its slice, so member 1 starts')
        self.assertEqual(result['members'][0]['status'],'running')
        self.assertEqual(result['members'][1]['status'],'pending','one pass, one member: no further pass after the slice')
        # The bound is the slice plus the one pass that began inside it (process.start itself may wait for the MT5
        # identity; here it is immediate): every clock tick after the slice belongs to that pass's own grant reads.
        self.assertAlmostEqual(self.now-started,len(reads)*2.6,places=6,msg='no time passed outside this one pass')
        self.assertEqual(len(reads),3,'one pass: the activation, the pass and the start step each read the grant once')

    def test_a_stop_during_a_slow_pass_launches_nothing_and_keeps_the_attempt(self):
        # Claude-Mac 6396446948 fold 1: a STOP read during a pass that outlasts its slice must not still launch a member
        # and burn its single attempt.
        self.prepare();self.slow_grant_reads();stop_at=self.now+5
        self.runner.stop_requested=lambda:'owner_stop' if self.now>=stop_at else None
        result=self.runner.start('batch',5)
        self.assertEqual(self.starts,[],'nothing launched after the STOP')
        self.assertTrue(result['stopped_before_launch'])
        state=read_json(self.runner.path('batch')/'state.json')
        self.assertEqual((state['members'][0]['status'],state['members'][0]['attempts']),('pending',0),'the attempt is not consumed')
        self.runner.stop_requested=lambda:(_ for _ in ()).throw(OSError('stop file unreadable'))
        self.assertTrue(self.runner._stop_now(),'an unreadable stop check counts as a stop')

    def test_a_cancel_request_never_outlives_its_run(self):
        # goatai#2350 (Claude-Mac 6099732097 item 2): a request is bound to the activation, refused when nothing runs,
        # cleared by any cancel or terminal state, and discarded (never honoured) once the batch was re-activated.
        self.prepare()
        with self.assertRaisesRegex(ValueError,'not running'):self.runner.request_cancel('batch',now=self.now)
        self.assertFalse(self.runner.cancel_request_path('batch').exists(),'nothing is recorded for a batch that is not running')
        self.runner.start('batch',1);self.runner.request_cancel('batch',now=self.now)
        self.runner.cancel('batch')                                                         # an immediate cancel supersedes it
        self.assertFalse(self.runner.cancel_request_path('batch').exists())
        # A request from an earlier activation (a later resume re-activated the batch) is discarded at the safe point.
        self.tearDown();self.setUp()
        second=copy.deepcopy(self.plan['jobs'][0]);second['tester']['Symbol']='GBPUSD'
        self.plan['jobs'].append(second);self.prepare();self.runner.start('batch',1)
        self.runner.request_cancel('batch',now=self.now)
        state_path=self.runner.path('batch')/'state.json';state=read_json(state_path)
        state.setdefault('reactivations',[]).append(dict(unix=self.now));state_path.write_text(json.dumps(state))
        self.auto=True;result=self.runner.resume('batch',30)
        self.assertNotIn('cancel_request_honoured',result)
        self.assertEqual(result['status'],'completed','a stale request never cancels a later activation')
        self.assertEqual(len(self.starts),2)
        self.assertFalse(self.runner.cancel_request_path('batch').exists(),'the stale request was discarded')

    def test_the_drive_holds_the_terminal_lease_across_every_member_transition(self):
        # goatai#2350 6098964146: every close and launch of a member happens under the installation's terminal lease.
        from studio_terminal_lease import held
        second=copy.deepcopy(self.plan['jobs'][0]);second['tester']['Symbol']='GBPUSD';self.plan['jobs'].append(second)
        seen=[];close,start=self.process.close,self.process.start
        self.process.close=lambda identity:(seen.append(('close',held(self.controller.root))),close(identity))[1]
        self.process.start=lambda config:(seen.append(('start',held(self.controller.root))),start(config))[1]
        self.prepare();self.auto=True;self.assertEqual(self.runner.start('batch',10)['status'],'completed')
        self.assertEqual([kind for kind,_ in seen],['close','start','start'])
        self.assertTrue(all(lease for _,lease in seen),seen)
        self.assertFalse(held(self.controller.root),'released when the drive returns')

    # Not a fast-fail case (studio_fast_fail): this fixture's MT5 closes a second or two after its launch, inside the 30 s
    # fast-fail window, so the window is 0 here and the member's missing output stays final. Re-runs: test_studio_fast_fail.py.
    @patch.object(studio_fast_fail,'FAST_FAIL_SECONDS',0)
    def test_resume_running_does_not_restart_and_missing_output_is_null(self):
        self.prepare();state=self.runner.start('batch',1);self.assertTrue(state['driver_budget_exhausted']);self.assertEqual(len(self.starts),1)
        self.runner.resume('batch',1);self.assertEqual(len(self.starts),1)
        self.process_state=None;state=self.runner.status('batch');self.assertEqual(state['members'][0]['status'],'missing_output')
        self.assertIsNone(self.runner.report('batch')['members'][0]['actual_frames'])
        self.runner.resume('batch',1);self.assertEqual(len(self.starts),1)

    def test_refused_research_launch_keeps_the_member_pending_and_the_batch_active(self):
        # goatai#1885 PR E: a refused research launch ran nothing, so it is neither a started member
        # nor an uncertain start (reconcile_required); the next drive starts the same member normally.
        from studio_research_launch import ResearchLaunchRefused
        self.prepare();start=self.process.start
        def refuse(config):raise ResearchLaunchRefused('MT5 was not started: refused for the test. Nothing ran.')
        self.process.start=refuse
        with self.assertRaisesRegex(ResearchLaunchRefused,'Nothing ran'):self.runner.start('batch',5)
        state=read_json(self.runner.path('batch')/'state.json');member=state['members'][0]
        self.assertEqual((state['status'],member['status'],member['attempts']),('active','pending',0))
        self.assertNotIn('started_unix',member);self.assertIn('refused for the test',member['launch_refused'])
        self.assertEqual(self.starts,[])
        self.process.start=start
        self.runner.resume('batch',1);self.assertEqual(len(self.starts),1)

    def test_zero_frame_native_result_is_explicit_zero(self):
        self.prepare();m=self.member();result=collect(self.output(m,[]),m,self.controller.schema,self.plan['cutoff'])
        self.assertEqual(result['summary']['actual_frames'],0)

    def test_output_identity_axes_range_and_metrics_fail_closed(self):
        self.prepare();m=self.member();path=self.output(m)
        wrong=copy.deepcopy(m);wrong['account']['server']='Other'
        with self.assertRaisesRegex(ValueError,'metadata'):collect(path,wrong,self.controller.schema,self.plan['cutoff'])
        text=path.read_text();path.write_text(text.replace('>Period<','>Unknown<'))
        with self.assertRaisesRegex(ValueError,'axes'):collect(path,m,self.controller.schema,self.plan['cutoff'])
        path=self.output(m,[[1,4,10,2,2,2,2,4,1,10,11],[2,-2,0,0,0,0,0,-2,0,0,15]])
        with self.assertRaisesRegex(ValueError,'ladder'):collect(path,m,self.controller.schema,self.plan['cutoff'])
        path=self.output(m,suffix='_N2_AvgFit=2.000_Health=50.00_Zero=1_AvgTrades=5.0_Best=4.000.xml')
        with self.assertRaisesRegex(ValueError,'metrics'):collect(path,m,self.controller.schema,self.plan['cutoff'])

    def test_plan_rejects_forward_duplicate_and_invalid_axes(self):
        for change in ('forward','duplicate','axis'):
            plan=copy.deepcopy(self.plan)
            if change=='forward':plan['jobs'][0]['tester']['ForwardMode']=1
            if change=='duplicate':plan['jobs'].append(copy.deepcopy(plan['jobs'][0]))
            if change=='axis':self.source.write_bytes(self.source.read_bytes().replace('20||Y'.encode('utf-16-le'),'21||Y'.encode('utf-16-le')))
            with self.assertRaises(ValueError):self.runner.prepare('bad'+change,plan)
            self.assertFalse(self.runner.path('bad'+change).exists())

    def test_human_grant_and_native_queue_block_first_close(self):
        self.prepare();self.owner['owner']='human'
        with self.assertRaisesRegex(ValueError,'grant'):self.runner.start('batch',1)
        self.owner['owner']='agent';self.owner['queue']=[{'status':'running'}]
        with self.assertRaisesRegex(ValueError,'Unresolved'):self.runner.start('batch',1)
        self.assertFalse(self.closes);self.assertFalse(self.starts)

    def test_revoked_generation_and_changed_process_do_not_close(self):
        self.prepare();self.runner.start('batch',1);self.owner['generation']=2
        with self.assertRaisesRegex(ValueError,'grant'):self.runner.resume('batch',1)
        with self.assertRaisesRegex(ValueError,'grant'):self.runner.cancel('batch')
        self.owner['generation']=1;self.process_state['pid']=999
        state=self.runner.status('batch');self.assertEqual(state['status'],'reconcile_required')
        with self.assertRaisesRegex(ValueError,'provenance'):self.runner.cancel('batch')
        self.assertEqual(len(self.closes),1)

    def test_timeout_and_cancel_never_retry(self):
        self.prepare();self.runner.start('batch',1);self.now+=31
        state=self.runner.resume('batch',2);self.assertEqual(state['members'][0]['status'],'timeout');self.assertEqual(len(self.starts),1)
        self.assertEqual(len(self.closes),2)

    def test_prepared_cancel_never_closes_existing_terminal(self):
        self.prepare();state=self.runner.cancel('batch');self.assertTrue(state['stop_verified']);self.assertFalse(self.closes)
        self.assertEqual(state['status'],'stopped')

    def test_running_cancel_requires_exit_before_releasing_slot(self):
        self.prepare();self.runner.start('batch',1);self.runner.cancel('batch')
        state=self.runner.status('batch');self.assertEqual(state['members'][0]['status'],'cancelled');guard_active_seed(self.controller.root)

    def test_uncertain_launch_retains_slot_and_no_retry(self):
        self.prepare()
        def failed(config):raise OSError('unknown start result')
        self.process.start=failed
        with self.assertRaises(OSError):self.runner.start('batch',1)
        self.assertEqual(self.runner.status('batch')['status'],'reconcile_required')
        with self.assertRaises(ValueError):guard_active_seed(self.controller.root)
        self.runner.resume('batch',1);self.assertFalse(self.starts)

    def test_frozen_material_and_completed_evidence_cannot_change(self):
        self.prepare();m=self.member();Path(m['set_path']).write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError,'material'):self.runner.start('batch',1)
        self.assertFalse(self.closes)

    def test_filename_and_metadata_match_actual_ea_source_rules(self):
        source=(Path(__file__).parents[1]/'GOAT V1.48.mq5').read_text(encoding='utf-8-sig')
        self.assertIn('string strategy=SeedFarmingSafePart(Strat);',source)
        self.assertIn('" "+range+" "+Strat;',source)
        for index,(symbol,period) in enumerate([('EURUSD.pro','M5'),('US500#','H4'),('GER40 cash','MN1')]):
            plan=copy.deepcopy(self.plan);plan['jobs'][0]['tester'].update(Symbol=symbol,Period=period)
            self.runner.prepare('naming'+str(index),plan)
            member=studio_seed_results.read_seed_json(self.runner.path('naming'+str(index))/'manifest.json',studio_seed_results.MAX_MANIFEST_BYTES)['members'][0]
            prefix='GOAT V1.48 '+symbol+','+period+' 2026.01.01-2026.03.01 '
            self.assertEqual(member['output_base'],prefix+member['alias'].replace('_',''))
            self.assertEqual(member['xml_title'],prefix+member['alias'])
            self.assertEqual(collect(self.output(member),member,self.controller.schema,self.plan['cutoff'])['summary']['actual_frames'],2)

    def test_aggregate_input_budget_rejects_before_any_staged_files(self):
        with patch.object(studio_seed,'MAX_RETAINED_INPUT_BYTES',1):
            with self.assertRaisesRegex(ValueError,'128 MiB'):self.prepare()
        self.assertFalse(self.runner.path('batch').exists())
        self.assertFalse((Path(self.controller.install['terminal_data_root'])/'config/GOATStudio/Seeds').exists())

    def test_seed_json_streaming_bound_duplicates_and_supported_large_payload(self):
        file=self.root/'json.json';file.write_text(' '*2_000_001+'{"value":1}')
        self.assertEqual(studio_seed_results.read_seed_json(file),{'value':1})
        with self.assertRaisesRegex(ValueError,'byte bound'):studio_seed_results.read_seed_json(file,20)
        file.write_text('{"value":1,"value":2}')
        with self.assertRaisesRegex(ValueError,'Duplicate'):studio_seed_results.read_seed_json(file)

    def test_candidate_result_budget_is_explicit_and_never_truncates_silently(self):
        self.prepare();member=self.member()
        with patch.object(studio_seed_results,'MAX_RESULT_BYTES',1):
            with self.assertRaisesRegex(ValueError,'candidate evidence'):collect(self.output(member),member,self.controller.schema,self.plan['cutoff'])

    def test_cancel_requires_its_exact_terminal_slot_before_close(self):
        self.prepare();self.runner.start('batch',1)
        slot=read_json(self.runner.slot);slot['batch_id']='other';self.runner.slot.write_text(json.dumps(slot))
        with self.assertRaisesRegex(ValueError,'ownership receipt differs'):self.runner.cancel('batch')
        self.assertEqual(len(self.closes),1)

    def test_foreign_run_native_reservation_blocks_seed_close(self):
        self.prepare();db=sqlite3.connect(':memory:');self.addCleanup(db.close)
        db.execute('CREATE TABLE studio_queues(jobs TEXT)');db.execute('INSERT INTO studio_queues VALUES(?)',(json.dumps([{'status':'reserved'}]),))
        self.controller.store=SimpleNamespace(db=db)
        with self.assertRaisesRegex(ValueError,'Unresolved'):self.runner.start('batch',1)
        self.assertFalse(self.closes)

    def test_state_member_truncation_cannot_release_seed_ownership(self):
        self.prepare();self.runner.start('batch',1);file=self.runner.path('batch')/'state.json'
        state=read_json(file);state['members']=[];file.write_text(json.dumps(state))
        with self.assertRaisesRegex(ValueError,'identity/count'):self.runner.status('batch')
        with self.assertRaises(ValueError):guard_active_seed(self.controller.root)

    def test_public_reports_reference_complete_candidate_artifacts(self):
        self.prepare();self.auto=True;self.runner.start('batch',5)
        with patch.object(studio_seed,'MAX_PUBLIC_MEMBERS',0):
            reply=self.runner.report('batch');self.assertTrue(reply['members_omitted']);self.assertNotIn('members',reply)
        report=studio_seed_results.read_seed_json(reply['report_path']);row=report['members'][0]
        self.assertNotIn('result',row);self.assertEqual(row['actual_frames'],2)
        artifact=studio_seed_results.read_seed_json(row['result_path'],studio_seed_results.MAX_RESULT_BYTES)
        self.assertEqual(len(artifact['candidates']),2);self.assertEqual(artifact['base_values']['Size'],'1.5')

    def test_completed_evidence_revalidated_before_resume(self):
        self.prepare();self.auto=True;self.runner.start('batch',5);m=self.member();self.output(m).write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError,'completed seed evidence'):self.runner.resume('batch',1)


# Not fast-fail cases (studio_fast_fail): these members exit with no output seconds after their launch, inside the 30 s
# fast-fail window, and the tests are about failures that count (the breaker, resume), so the window is 0 for every test
# here. Fast-fail re-runs: test_studio_fast_fail.py.
@patch.object(studio_fast_fail,'FAST_FAIL_SECONDS',0)
class MemberFailureTests(unittest.TestCase):
    """goatai#1885 (T2 seedhunt-t2-4-b41 / t2-6-b41): a member that ends without a result fails only itself.

    Claude-Mac's rules (5989126739): the batch continues with its pending members; it stops after 3 attempted
    members in a row failed, or once failures reach half of at least 4 attempted members, with stopped_reason
    listing every reason. Cancelled still stops. seed-resume re-activates a batch stopped by failures under
    first-start checks; completed and failed members are never re-run, and a status read never re-activates.
    """
    setUp=SeedTests.setUp;tearDown=SeedTests.tearDown;close=SeedTests.close;start=SeedTests.start
    prepare=SeedTests.prepare;member=SeedTests.member;output=SeedTests.output
    MONITOR=dict(pid=10,executable='terminal64.exe',created_utc='first')

    def matrix(self,count,fail=()):
        """``count`` members on distinct symbols; members whose index is in ``fail`` exit with no output."""
        base=self.plan['jobs'][0];self.plan['jobs']=[]
        for index in range(count):
            job=copy.deepcopy(base);job['tester']['Symbol']='SYM'+str(index);self.plan['jobs'].append(job)
        self.fail=set(fail);self.prepare();self.auto=True

    def sleep(self,seconds):
        self.now+=seconds
        if self.auto and self.starts and self.process_state:
            state=read_json(self.runner.path('batch')/'state.json')
            running=[i for i,m in enumerate(state['members']) if m['status']=='running']
            index=running[0] if running else len(self.starts)-1
            if index not in self.fail:self.output(self.member(index))
            self.process_state=None

    def statuses(self,state):return [m['status'] for m in state['members']]

    def test_a_middle_member_without_output_fails_alone_and_the_batch_completes(self):
        self.matrix(3,fail={1})
        state=self.runner.start('batch',60)
        self.assertEqual(self.statuses(state),['completed','missing_output','completed'])
        self.assertEqual((state['status'],state['failed_members']),('completed',1))
        self.assertEqual(len(self.starts),3);self.assertEqual(len(self.closes),1)     # monitor closed once; no member retried
        self.assertTrue(all(m['attempts']==1 for m in state['members']))
        error=state['members'][1]['error']
        self.assertIn('without writing this member\'s SeedFarming XML',error);self.assertIn('Nothing is inferred',error)
        self.assertIn('of its 30 s budget',error)
        report=self.runner.report('batch')
        self.assertEqual([r['actual_frames'] for r in report['members']],[2,None,2])  # missing output stays null, never zero
        self.assertEqual(report['members'][1]['error'],error)
        guard_active_seed(self.controller.root)                                      # slot released

    def test_every_member_failing_stops_with_every_reason(self):
        self.matrix(2,fail={0,1})
        state=self.runner.start('batch',60)
        self.assertEqual((state['status'],self.statuses(state)),('stopped',['missing_output','missing_output']))
        reason=state['stopped_reason']
        self.assertEqual((reason['rules'],reason['failed'],reason['pending']),(['every_member_failed'],2,0))
        self.assertEqual([r['alias'] for r in reason['reasons']],[m['alias'] for m in state['members']])
        self.assertFalse(SeedRunner.resumable(read_json(self.runner.path('batch')/'state.json')))   # nothing pending

    def test_three_failures_in_a_row_trip_the_breaker(self):
        self.matrix(5,fail={0,1,2})
        state=self.runner.start('batch',60)
        self.assertEqual(self.statuses(state),['missing_output']*3+['pending']*2)
        self.assertEqual(state['status'],'stopped');self.assertEqual(len(self.starts),3)
        reason=state['stopped_reason']
        self.assertEqual((reason['rules'],reason['in_a_row'],reason['attempted'],reason['failed'],reason['pending']),(['in_a_row'],3,3,3,2))
        self.assertEqual(len(reason['reasons']),3);self.assertTrue(all(r['error'] for r in reason['reasons']))
        self.assertIn('3 members in a row failed',reason['plain']);self.assertIn('seed-resume continues the 2 pending members',reason['plain'])
        guard_active_seed(self.controller.root)

    def test_half_of_four_or_more_failing_trips_the_breaker(self):
        self.matrix(6,fail={1,3})                                                   # completed, failed, completed, failed
        state=self.runner.start('batch',60)
        self.assertEqual(self.statuses(state),['completed','missing_output','completed','missing_output','pending','pending'])
        reason=state['stopped_reason']
        self.assertEqual((state['status'],reason['rules'],reason['attempted'],reason['failed'],reason['in_a_row']),('stopped',['half_failed'],4,2,1))
        self.assertIn('2 of 4 attempted members failed',reason['plain'])

    def test_fewer_than_four_attempted_or_under_half_failed_continue(self):
        self.matrix(5,fail={1,4})                                                   # 1 of 4, then the last one: no rule trips
        state=self.runner.start('batch',60)
        self.assertEqual((state['status'],state['failed_members']),('completed',2));self.assertNotIn('stopped_reason',state)

    def test_a_status_read_never_reactivates_and_resume_continues_only_pending_members(self):
        self.matrix(5,fail={0,1,2})
        self.runner.start('batch',60)
        self.process_state=dict(self.MONITOR)                                      # MT5 reopened on the monitor
        state=self.runner.status('batch')
        self.assertEqual((state['status'],len(self.closes),len(self.starts)),('stopped',1,3))
        resumed=self.runner.resume('batch',60)
        self.assertEqual(resumed['status'],'completed')
        self.assertEqual(self.statuses(resumed),['missing_output']*3+['completed']*2)
        self.assertEqual((len(self.starts),len(self.closes)),(5,2))                # the monitor closed again; failed members never re-run
        self.assertTrue(all(m['attempts']==1 for m in resumed['members']))
        retained=read_json(self.runner.path('batch')/'state.json')
        self.assertEqual(len(retained['reactivations']),1)
        record=retained['reactivations'][0]
        self.assertEqual((record['prior_stopped_reason']['rules'],record['pending'],record['process']),(['in_a_row'],2,self.MONITOR))
        self.assertNotIn('stopped_reason',retained);self.assertEqual(retained['failed_members'],3)
        self.assertEqual(self.runner.resume('batch',5)['status'],'completed');self.assertEqual(len(self.starts),5)

    def test_a_caller_without_start_grade_checks_never_reactivates(self):
        # Codex P2 on GOAT-EA#160: the demo lane's ordinary resume passes reactivate=False.
        self.matrix(5,fail={0,1,2})
        self.runner.start('batch',60)
        self.process_state=dict(self.MONITOR)
        state=self.runner.resume('batch',5,reactivate=False)
        self.assertEqual((state['status'],len(self.closes),len(self.starts)),('stopped',1,3))
        self.assertNotIn('reactivations',read_json(self.runner.path('batch')/'state.json'))

    def test_the_breaker_counts_only_members_since_the_last_activation(self):
        self.matrix(5,fail={0,1,2,3})
        self.runner.start('batch',60)
        self.process_state=dict(self.MONITOR)
        resumed=self.runner.resume('batch',60)                                     # member 4 fails, member 5 completes
        self.assertEqual(self.statuses(resumed),['missing_output']*4+['completed'])
        self.assertEqual((resumed['status'],resumed['failed_members']),('completed',4))

    def test_resume_of_a_stopped_batch_needs_the_running_terminal_and_the_grant(self):
        self.matrix(4,fail={0,1,2})
        self.runner.start('batch',60)
        before=(self.runner.path('batch')/'state.json').read_bytes()
        with self.assertRaisesRegex(ValueError,'Resuming a stopped seed batch requires chosen running demo terminal'):
            self.runner.resume('batch',5)
        self.process_state=dict(self.MONITOR);self.owner['owner']='human'
        with self.assertRaisesRegex(ValueError,'grant'):self.runner.resume('batch',5)
        self.assertEqual((self.runner.path('batch')/'state.json').read_bytes(),before)   # refused before any effect
        self.assertEqual((len(self.starts),len(self.closes)),(3,1))

    def test_another_holder_of_the_terminal_slot_refuses_the_reactivation(self):
        self.matrix(4,fail={0,1,2})
        self.runner.start('batch',60)
        self.process_state=dict(self.MONITOR)
        self.runner.slot.write_text(json.dumps(dict(status='active',batch_id='other',manifest_sha256='x')))
        with self.assertRaisesRegex(ValueError,'Seed runner owns this terminal'):self.runner.resume('batch',5)
        self.assertEqual(len(self.closes),1)

    def test_cancel_still_stops_the_batch_for_good(self):
        self.matrix(3)
        self.auto=False;self.runner.start('batch',1)                               # member 1 running
        self.runner.cancel('batch');state=self.runner.status('batch')
        self.assertEqual((state['status'],self.statuses(state)),('stopped',['cancelled','cancelled','cancelled']))
        self.process_state=dict(self.MONITOR)
        self.assertEqual(self.runner.resume('batch',5)['status'],'stopped')
        self.assertEqual(len(self.starts),1)
        self.assertFalse(SeedRunner.resumable(read_json(self.runner.path('batch')/'state.json')))

    def test_a_batch_stopped_by_the_old_rule_resumes_its_pending_members(self):
        # seedhunt-t2-4-b41's shape: stopped by one missing_output member under the old rule, members after it pending.
        self.matrix(4,fail={1})
        self.auto=False;self.runner.start('batch',1)
        path=self.runner.path('batch')/'state.json';state=read_json(path)
        state['members'][0].update(status='missing_output',finished_unix=self.now);state['status']='stopped'
        state['members'][0].pop('process',None);self.process_state=None
        write_json(path,state)
        self.runner.slot.write_text(json.dumps(dict(read_json(self.runner.slot),status='released')))
        self.assertTrue(SeedRunner.resumable(read_json(path)))
        self.assertEqual(self.runner.status('batch')['status'],'stopped')         # a read keeps the recorded status
        self.process_state=dict(self.MONITOR);self.auto=True;self.fail=set()
        resumed=self.runner.resume('batch',60)
        self.assertEqual((resumed['status'],self.statuses(resumed)),('completed',['missing_output','completed','completed','completed']))
        self.assertEqual(len(self.starts),4)

    def test_an_unowned_mt5_between_members_clears_once_it_is_closed_and_the_hunt_continues(self):
        # goatai#1885 PR D (T2 2026-10-05): demo launch-terminal opened MT5 between members; once it was closed again,
        # seed-resume and seed-reconcile kept answering reconcile_required and only seed-cancel escaped.
        self.matrix(3); self.auto = False; journal = self.locked()
        self.runner.start('batch', 1)                                              # member 1 running
        self.output(self.member(0)); self.process_state = None
        self.assertEqual(self.runner.status('batch')['status'], 'active')         # member 1 done, between members
        self.process_state = dict(pid=77, executable='terminal64.exe', created_utc='someone')
        state = self.runner.status('batch')
        self.assertEqual((state['status'], state['error']), ('reconcile_required', studio_seed.UNOWNED_BETWEEN_MEMBERS))
        # While that MT5 runs nothing clears, nothing is closed or launched, and the fix is named.
        self.assertEqual(self.runner.resume('batch', 5)['status'], 'reconcile_required')
        settled = self.runner.reconcile('batch')
        self.assertIn('Close it; with MT5 closed, seed-resume settles this as a stop', settled['next_action'])
        self.assertEqual((len(self.starts), len(self.closes)), (1, 1))
        # Closed again: a status read never settles anything (Claude-Mac, #1885).
        self.process_state = None
        self.assertEqual(self.runner.status('batch')['status'], 'reconcile_required')
        # seed-reconcile settles it as a stop, never straight back to running.
        settled = self.runner.reconcile('batch')
        self.assertEqual((settled['status'], settled['stopped_reason']['rules']), ('stopped', ['unowned_settled']))
        self.assertIn('seed-resume re-activates the 2 pending members under the start-grade check', settled['next_action'])
        retained = read_json(self.runner.path('batch') / 'state.json')
        self.assertEqual(retained['unowned_settled']['prior_error'], studio_seed.UNOWNED_BETWEEN_MEMBERS)
        self.assertIsNone(retained.get('error'))
        self.assertTrue(SeedRunner.resumable(retained))
        # Journaled once, under the caller's lock, before the settled state was saved (Claude-Mac on GOAT-EA#163).
        self.assertEqual([(e, d['prior_error'], d['pending'], d['status'], saved) for e, d, saved in journal],
                         [('unowned_settled', studio_seed.UNOWNED_BETWEEN_MEMBERS, 2, 'stopped', 'reconcile_required')])
        # Only the start-grade re-activation continues it: the running terminal first, then the monitor closes again.
        with self.assertRaisesRegex(ValueError, 'Resuming a stopped seed batch requires chosen running demo terminal'):
            self.runner.resume('batch', 5)
        self.process_state = dict(self.MONITOR); self.auto = True
        resumed = self.runner.resume('batch', 60)
        self.assertEqual((resumed['status'], self.statuses(resumed)), ('completed', ['completed'] * 3))
        self.assertEqual((len(self.starts), len(self.closes)), (3, 2))                  # nothing re-run
        self.assertEqual(len(read_json(self.runner.path('batch') / 'state.json')['reactivations']), 1)

    def test_a_pending_member_with_output_before_its_start_fails_when_the_doubt_settles(self):
        self.matrix(3); self.auto = False; journal = self.locked()
        self.runner.start('batch', 1)
        self.output(self.member(0)); self.process_state = None
        self.runner.status('batch')
        self.process_state = dict(pid=77, executable='terminal64.exe', created_utc='someone')
        self.runner.status('batch')
        self.output(self.member(1))                                                # the unowned MT5 ran member 2's INI
        self.process_state = None
        settled = self.runner.reconcile('batch')
        self.assertEqual(self.statuses(settled), ['completed', 'failed', 'pending'])
        self.assertIn('Output present before its start', settled['members'][1]['error'])
        self.assertIsNone(settled['members'][1]['result'])                         # never collected
        self.assertEqual((settled['status'], settled['unowned_settled']['stray_members']), ('stopped', [self.member(1)['alias']]))
        self.assertEqual([(d['stray_members'], d['pending']) for _, d, _ in journal], [([self.member(1)['alias']], 1)])
        self.process_state = dict(self.MONITOR); self.auto = True
        resumed = self.runner.resume('batch', 60)
        self.assertEqual(self.statuses(resumed), ['completed', 'failed', 'completed'])

    def test_the_unowned_doubt_never_clears_while_a_member_config_still_runs(self):
        self.matrix(2); self.auto = False; journal = self.locked()
        self.runner.start('batch', 1)
        self.output(self.member(0)); self.process_state = None
        self.runner.status('batch')
        self.process_state = dict(pid=77, executable='terminal64.exe', created_utc='someone')
        self.runner.status('batch')
        self.process_state = None
        self.process.config_users = lambda names: [dict(pid=88, executable='other\\terminal64.exe')]   # an MT5 elsewhere runs a member INI
        state = self.runner.resume('batch', 5)
        self.assertEqual((state['status'], state['error']), ('reconcile_required', studio_seed.UNOWNED_BETWEEN_MEMBERS))
        self.assertEqual((len(self.starts), journal), (1, []))

    def test_the_customer_lane_keeps_the_unowned_doubt_for_seed_cancel(self):
        # Claude-Mac on GOAT-EA#163: only a caller holding the demo terminal lock (locked_journal) settles it.
        self.matrix(3); self.auto = False
        self.runner.start('batch', 1)
        self.output(self.member(0)); self.process_state = None
        self.runner.status('batch')
        self.process_state = dict(pid=77, executable='terminal64.exe', created_utc='someone')
        self.runner.status('batch')
        self.process_state = None
        for call in (lambda: self.runner.resume('batch', 5), lambda: self.runner.reconcile('batch')):
            state = call()
            self.assertEqual((state['status'], state['error']), ('reconcile_required', studio_seed.UNOWNED_BETWEEN_MEMBERS))
            self.assertNotIn('unowned_settled', read_json(self.runner.path('batch') / 'state.json'))
        self.assertNotIn('seed-resume settles this as a stop', state.get('next_action') or '')
        self.assertEqual(len(self.starts), 1)

    def locked(self):
        """The demo lane's terminal-lock journal: each event, its details and the saved batch status at that moment."""
        journal = []
        def record(event, details):
            journal.append((event, details, read_json(self.runner.path('batch') / 'state.json')['status']))
        self.runner.locked_journal = record
        return journal

    def test_only_a_clean_stop_with_untouched_pending_members_is_resumable(self):
        def state(*statuses,**extra):
            return dict(dict(status='stopped',generation=1,error=None,members=[dict(status=s,attempts=0 if s=='pending' else 1) for s in statuses]),**extra)
        self.assertTrue(SeedRunner.resumable(state('completed','missing_output','pending')))
        for label,value in (('a cancelled member',state('cancelled','missing_output','pending')),
                            ('an uncertain member',state('reconcile_required','missing_output','pending')),
                            ('a live member',state('running','missing_output','pending')),
                            ('nothing pending',state('completed','missing_output')),
                            ('never started',state('missing_output','pending',generation=None)),
                            ('a batch-level doubt',state('missing_output','pending',error='Unowned selected-terminal process appeared')),
                            ('not stopped',state('missing_output','pending',status='active')),
                            ('an attempted pending member',dict(state('missing_output','pending'),members=[dict(status='missing_output',attempts=1),dict(status='pending',attempts=1)]))):
            with self.subTest(label):self.assertFalse(SeedRunner.resumable(value))

    def test_timeout_fails_only_that_member(self):
        self.matrix(2);self.auto=False
        self.runner.start('batch',1);self.now+=31
        self.runner.resume('batch',2)                                               # timeout requested and the member closed
        state=self.runner.status('batch')
        self.assertEqual(self.statuses(state)[0],'timeout');self.assertIn('ran past its 30 s budget',state['members'][0]['error'])
        self.assertEqual(state['status'],'active')
        self.auto=True;state=self.runner.resume('batch',60)
        self.assertEqual((state['status'],self.statuses(state)),('completed',['timeout','completed']))


class LaunchReidentifyTests(unittest.TestCase):
    """goatai#1885 PR D addendum (T2 2026-10-05 13:43:53Z): seed-resume launched MT5 for the next member, MT5 started
    (pid 29608) and ran the tester, but the identity probe stalled, so the member became reconcile_required and every
    later resume refused. A later seed-resume or seed-reconcile (under the demo terminal lock, journaled) adopts that
    MT5 only when it is provably this member's own launch (Claude-Mac APPROVE with amendments); never a status read.
    """
    setUp_seed=SeedTests.setUp;tearDown=SeedTests.tearDown;close=SeedTests.close;start=SeedTests.start
    prepare=SeedTests.prepare;member=SeedTests.member;output=SeedTests.output
    matrix=MemberFailureTests.matrix;sleep=MemberFailureTests.sleep;statuses=MemberFailureTests.statuses
    ORPHAN=29608

    def setUp(self):
        self.setUp_seed()
        self.lines={};self.extra_users=[];self.journal=[];self.on_line=None
        # The demo lane's terminal-lock journal; `saved` is member 1's saved status when the row is written.
        self.runner.locked_journal=lambda event,details:self.journal.append((details.get('alias'),dict(details,event=event,saved=self.state()['members'][0]['status'])))
        self.process.command_line=self.command_line
        self.process.config_users=self.config_users

    @staticmethod
    def iso(unix):
        from datetime import datetime,timezone
        return datetime.fromtimestamp(unix,timezone.utc).strftime('%Y-%m-%dT%H:%M:%S.%f')+'0Z'

    def command_line(self,identity):
        if self.on_line:self.on_line()
        return self.lines.get(identity['pid'],'"terminal64.exe"')

    def config_users(self,names):
        """Every terminal64 (any installation) whose command line names one of ``names``, read now."""
        running=[self.process_state] if self.process_state else []
        found=[dict(pid=p['pid'],executable=p['executable']) for p in running
               if any(n.casefold() in self.lines.get(p['pid'],'').casefold() for n in names)]
        return found+list(self.extra_users)

    def orphan_start(self,config,error=None):
        """MT5 starts for the member and runs its INI, then the identity probe stalls past the startup window."""
        self.assertIsNone(self.process_state);self.starts.append(config)
        self.process_state=dict(pid=self.ORPHAN,executable='terminal64.exe',created_utc=self.iso(self.now+.5))
        self.lines[self.ORPHAN]='"terminal64.exe" "/config:'+str(Path(config).resolve())+'"'
        raise error or ValueError(studio_seed_process.STARTUP_UNSEEN+' in 90 s (the inventory timed out); inspect before recovery')

    def strand(self,count=2,error=None):
        self.matrix(count);self.auto=False
        self.process.start=lambda config:self.orphan_start(config,error)
        with self.assertRaises(type(error) if error else ValueError):
            self.runner.start('batch',1)
        self.process.start=self.start
        state=self.state()
        self.assertEqual((state['status'],state['members'][0]['status']),('reconcile_required','reconcile_required'))
        self.assertNotIn('process',state['members'][0])
        return state

    def state(self):return read_json(self.runner.path('batch')/'state.json')

    def test_resume_re_identifies_its_own_launch_collects_the_member_and_the_hunt_continues(self):
        self.strand()
        self.assertEqual(self.runner.status('batch')['status'],'reconcile_required')   # a status read never adopts
        self.assertEqual(self.journal,[])
        self.auto=True
        resumed=self.runner.resume('batch',60)
        self.assertEqual((resumed['status'],self.statuses(resumed)),('completed',['completed','completed']))
        member=resumed['members'][0]
        self.assertEqual((member['attempts'],member['reidentified']['process']['pid']),(1,self.ORPHAN))
        self.assertTrue(member['reidentified']['prior_error'].startswith(studio_seed_process.STARTUP_UNSEEN))
        self.assertEqual(member['reidentified']['config_sha256'],self.member()['config_sha256'])
        self.assertNotIn('error',member)
        self.assertEqual([(alias,row['event'],row['saved']) for alias,row in self.journal],[(self.member()['alias'],'reidentified','reconcile_required')])   # journal first
        self.assertEqual((len(self.starts),len(self.closes)),(2,1))                    # nothing closed or re-run
        self.assertEqual(self.runner.report('batch')['members'][0]['actual_frames'],2)

    def test_reconcile_adopts_and_names_the_resume_that_drives_it(self):
        self.strand()
        result=self.runner.reconcile('batch')
        self.assertEqual((result['status'],result['members'][0]['status'],result['launch_sent'],result['close_sent']),
                         ('active','running',False,False))
        self.assertIn('re-identified by its own INI and creation time',result['next_action'])
        self.assertEqual(len(self.journal),1)
        self.auto=True
        self.assertEqual(self.runner.resume('batch',60)['status'],'completed')
        self.assertEqual(len(self.journal),1)

    def test_a_member_stranded_before_pr_d_with_the_raw_stall_error_is_adopted(self):
        import subprocess
        self.strand(error=subprocess.TimeoutExpired(['powershell','-NoProfile','-Command','Get-CimInstance Win32_Process'],20))
        self.auto=True
        self.assertEqual(self.runner.resume('batch',60)['status'],'completed')

    def refused(self,pattern):
        state=self.runner.resume('batch',5)
        self.assertEqual(state['status'],'reconcile_required')
        member=self.state()['members'][0]
        self.assertEqual(member['status'],'reconcile_required');self.assertNotIn('process',member)
        self.assertRegex(member['reidentify']['reason'],pattern)
        self.assertEqual((self.journal,len(self.starts),len(self.closes)),([],1,1))
        return member

    def test_without_the_terminal_lock_and_journal_nothing_is_adopted(self):
        self.strand();self.runner.locked_journal=None                                 # e.g. the customer lane today
        self.refused('needs the demo lane terminal lock')

    def test_a_process_without_this_members_own_ini_is_never_adopted(self):
        self.strand()
        for label,line in (('a plain open','"terminal64.exe"'),
                           ('another member INI','"terminal64.exe" "/config:'+str(Path(self.member(1)['config_path']).resolve())+'"'),
                           ('a longer file name','"terminal64.exe" "/config:'+str(Path(self.member()['config_path']).resolve())+'.bak"')):
            with self.subTest(label):
                self.lines[self.ORPHAN]=line
                self.refused('does not name this member\'s own /config: INI')

    def test_a_process_created_outside_the_launch_window_is_never_adopted(self):
        started=self.strand()['members'][0]['started_unix']
        for label,created in (('before the start record',started-10),('long after the launch',started+3600)):
            with self.subTest(label):
                self.process_state['created_utc']=self.iso(created)
                self.refused('not created inside this member launch window')
        self.process_state['created_utc']='unreadable'
        self.refused('creation time cannot be read')

    def test_two_processes_naming_the_ini_refuse_never_pick(self):
        self.strand()
        self.extra_users=[dict(pid=4242,executable='C:\\Other\\terminal64.exe')]
        self.refused('2 terminal64 processes name this member INI')

    def test_an_ini_edited_after_launch_is_never_adopted(self):
        self.strand()
        config=Path(self.member()['config_path'])
        def edit():config.write_bytes(config.read_bytes()+'\r\n; edited\r\n'.encode('utf-16-le'))
        self.on_line=edit                                     # changes while the proof is read, after the state check
        self.refused('INI changed after the batch wrote it')
        self.on_line=None
        with self.assertRaisesRegex(ValueError,'Frozen seed material changed: config_path'):self.runner.resume('batch',5)

    def test_an_explicit_start_refusal_is_never_adopted(self):
        self.strand(error=ValueError('Started terminal PID differs; no further action'))
        state=self.runner.resume('batch',5)
        self.assertEqual((state['status'],self.state()['members'][0]['status']),('reconcile_required','reconcile_required'))
        self.assertEqual(self.journal,[])

    def test_a_batch_level_doubt_or_another_uncertain_member_blocks_adoption(self):
        self.strand(count=3)
        path=self.runner.path('batch')/'state.json';state=self.state()
        write_json(path,dict(state,error=studio_seed.UNOWNED_BETWEEN_MEMBERS))
        self.refused('batch-level doubt')
        state['members'][1].update(status='reconcile_required',attempts=1,started_unix=self.now,error='x')
        write_json(path,state)
        self.runner.resume('batch',5)
        self.assertEqual((self.state()['members'][0]['status'],self.journal),('reconcile_required',[]))


class StatusBudgetAndStrayTests(unittest.TestCase):
    setUp=SeedTests.setUp;tearDown=SeedTests.tearDown;prepare=SeedTests.prepare;close=SeedTests.close;start=SeedTests.start;sleep=SeedTests.sleep

    def test_a_status_read_bounds_its_inventory_to_the_poll_budget(self):
        # Codex P2 on GOAT-EA#163: seed-status never waits out the full launch retry through a WMI stall.
        self.prepare();budgets=[]
        def inspect(budget=None):
            budgets.append(budget);return copy.deepcopy(self.process_state)
        self.process.inspect=inspect
        self.runner.status('batch')
        self.assertEqual(budgets,[25])

    def test_a_native_capture_in_a_catch_up_namespace_is_stray_output(self):
        # Claude-Mac on GOAT-EA#163: an unowned MT5 that ran a capture member leaves run.csv in its namespace.
        from studio_catchup import CatchupRunner
        runner=object.__new__(CatchupRunner);runner.c=SimpleNamespace(install=dict(common_files_root=str(self.root/'common')))
        batch=self.root/'catchup-batch';batch.mkdir()
        spec=dict(alias='C0001',attempt_token='tok',capture=True,capture_id='cap1')
        self.assertEqual(runner._stray_output(batch,spec),[])
        run=self.root/'common/GOATSequencePending/cap1/run.csv';run.parent.mkdir(parents=True);run.write_text('x')
        self.assertEqual(runner._stray_output(batch,spec),[str(run)])
        self.assertEqual(runner._stray_output(batch,dict(spec,capture=False)),[])


if __name__=='__main__':unittest.main()
