"""Build a research startup payload from validated launch material.

No filesystem writes, process launch, shutdown, queue claim or authorization.
Caller must obtain material through validate_launch_material and subsequently
perform the research restart/ownership protocol before using this payload.
"""
import hashlib
import re


def startup_config(material):
    sections = material['sections']
    if set(sections) != {'Charts', 'Experts', 'Tester', 'TesterInputs'}:
        raise ValueError('Unexpected startup sections')
    profile=material.get('plan',{}).get('research_binding',{}).get('research_profile','GOAT Research')
    if profile!='GOAT Research' and not re.fullmatch(r'GOAT-Studio-[A-Za-z0-9_-]{1,100}',profile):
        raise ValueError('Unsafe bound research profile')
    if sections['Charts'] != {'ProfileLast': profile}:
        raise ValueError('Research profile required')
    if sections['Experts'] != {'Enabled': '0', 'AllowLiveTrading': '0'}:
        raise ValueError('Disabled chart trading required')
    tester = sections['Tester']
    required = dict(UseLocal='1', UseRemote='0', UseCloud='0', Visual='0',
                    ReplaceReport='0', ShutdownTerminal='0')
    if any(tester.get(k) != v for k, v in required.items()):
        raise ValueError('Research worker/report policy differs')
    if not re.fullmatch(r'1:[1-9][0-9]*', tester.get('Leverage', '')):
        raise ValueError('Startup ratio leverage required')
    report = tester.get('Report', '')
    relative = material['manifest']['native_run_relative']
    if not report.startswith('MQL5\\Files\\'+relative+'\\reports\\') or not report.endswith('.xml'):
        raise ValueError('Report must belong to this native run')
    if any(part in ('', '.', '..') for part in report.split('\\')) or '/' in report or ':' in report:
        raise ValueError('Unsafe report path')
    payload = {k: dict(v) for k, v in sections.items()}
    payload['TesterInputs'] = dict(material['paste_inputs'])
    pins = material['manifest'].get('startup_runtime_pins')
    if pins is not None and (type(pins) is not int or pins not in (1, 2)):
        raise ValueError('Unknown startup_runtime_pins value')
    if pins is not None:
        # The campaign was created with runtime pins (frozen in its manifest): every input the EA declares outside the
        # contract runs at its compiled default for the whole native session, never at the terminal's last-used value
        # (GOAT-EA#250). The paste inputs already carry the complete contract set (validate_strategy). A campaign
        # without the field keeps exactly its recorded startup bytes, so its restart sha check still matches.
        from studio_tester_report import RUNTIME_INPUT_DEFAULTS
        for name, (default, definition) in RUNTIME_INPUT_DEFAULTS.items():
            # v1 is already sealed into restart receipts. Its bytes predate DW1R2.
            if pins == 1 and name == 'Decision_Windows':
                continue
            if name not in payload['TesterInputs']:
                payload['TesterInputs'][name] = ('%s||%s||0||%s||N' % (default, default, default)
                                                 if definition.get('optimizable') else default)
    if 'startup_monitor' in material:
        payload['StartUp']=dict(material['startup_monitor'])
        keys=set(payload['StartUp'])
        if keys=={'Expert','ExpertParameters','Period'}:
            # GOAT Research packages (studio_research_profile): the monitor_launch shape, no Symbol, M1, and only on
            # GOAT's own research profile, never the monitor profile.
            if profile!='GOAT Research' or payload['StartUp']['Period']!='M1':
                raise ValueError('Symbol-free monitor startup requires the GOAT Research profile and Period=M1')
        elif keys!={'Expert','ExpertParameters','Symbol','Period'}:
            raise ValueError('Only verified monitor startup is supported')
    text = ''
    for section in payload:
        text += '['+section+']\r\n'
        for key, value in payload[section].items():
            if any(c in key+value for c in '\r\n\0'):
                raise ValueError('Multiline startup setting')
            text += key+'='+value+'\r\n'
    raw = text.encode('utf-16')
    return raw, dict(sha256=hashlib.sha256(raw).hexdigest(),
                     source_campaign_id=material['manifest']['campaign_id'],
                     report=report, launch_permitted=False)
