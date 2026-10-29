"""Native checks on prepared v1 QA slots; never target an existing user game."""
import argparse
import hashlib
import json
import time
from pathlib import Path
from window_check import QA, BASE, OUT, U, INPUT, MI


def run(qa):
    owned = 'unowned' not in qa.profile
    original_count = 6 if owned else 2
    info = json.loads((OUT / ('game-' + qa.profile + '.json')).read_text(encoding='utf-8'))
    slot = Path(info['slot'])
    if not slot.is_relative_to(BASE / '.local-data' / 'profiles' / qa.profile):
        raise RuntimeError('Legacy fixture outside own profile')
    before = slot.read_bytes()
    qa.check('legacy_startup_offers_load', qa.state()['modal'] == 'start' and 'continue' in qa.state()['buttons'])
    qa.button('continue')
    s = qa.state()
    qa.check('legacy_loaded_joint_state_and_one_can', s['region'] == 'farm' and s['day'] == 2 and s['world']['can_picked'] and s['world']['inventory']['slots'][1]['quantity'] == 1 and s['world']['inventory']['slots'][2]['quantity'] == 7 and s['world']['inventory']['slots'][3]['quantity'] == original_count and len(s['world']['inventory']['slots']) == 4)
    qa.check('legacy_load_never_rewrites_file', slot.read_bytes() == before)
    if 'home_corner' in s['world']:
        qa.check('legacy_new_corner_defaults_unrepaired_outline',s['world']['home_corner']['color']==0 and not s['world']['home_corner']['repaired'] and not s['world']['home_corner']['used'])
    qa.check('legacy_upgrade_hint_only_when_needed', ('补入' in s['hint']) == (not owned), hint=s['hint'])
    qa.key(ord('I'))
    qa.screenshot('v09-05-' + ('owned' if owned else 'unowned') + '-inventory')
    qa.button('resume')
    qa.key(0x78)
    time.sleep(.4)
    qa.tile(1)
    # Two native presses 395ms apart: after the first harvest cue/action,
    # within the Windows double-click interval, with seeds still selected.
    for press in range(2):
        qa.guard(True)
        qa.send(INPUT(type=0,mi=MI(0,0,0,0x0002,0,0)))
        time.sleep(.045)
        qa.send(INPUT(type=0,mi=MI(0,0,0,0x0004,0,0)))
        time.sleep(.35 if press==0 else .4)
    s = qa.state()
    qa.check('legacy_click_in_actual_fullscreen',s['mode']==3,**qa.dimensions())
    plots = {tuple(r['cell']): r for r in s['world']['plots']}
    qa.check('full_bag_keeps_crop' if owned else 'old_unowned_mature_click_harvests', s['counters']['harvest'] == (0 if owned else 1) and s['world']['inventory']['slots'][3]['quantity'] == (6 if owned else 3) and (bool(plots[(1,0)]['seed_id']) if owned else not bool(plots[(1,0)]['seed_id'])) and s['counters']['audio'] == 0)
    qa.check('native_double_click_no_replant_or_extra_yield',s['world']['inventory']['slots'][2]['quantity']==7 and s['counters']['plant']==0 and s['counters']['harvest']==(0 if owned else 1))
    if owned:
        qa.check('native_full_bag_hint_visible', '库存已满' in s['hint'] and '整株保留' in s['hint'], hint=s['hint'])
    qa.key(ord('1'))  # Empty harvested soil is already tilled: no valid replant/water intention.
    qa.tile(1, True)
    qa.tile(1, True)
    time.sleep(.45)
    qa.check('repeat_clicks_never_duplicate_yield', qa.state()['counters']['harvest'] == (0 if owned else 1) and qa.state()['world']['inventory']['slots'][3]['quantity'] == (6 if owned else 3))
    qa.key(ord('2'))
    qa.key(0x79)
    time.sleep(.4)
    qa.tile(0, True)
    time.sleep(.9)
    qa.check('legacy_can_selected_waters_normally', qa.state()['counters']['water'] == 1 and qa.state()['counters']['audio'] == 1)
    qa.check('watering_in_exclusive_fullscreen',qa.state()['mode']==4,**qa.dimensions())
    qa.key(0x7A)
    time.sleep(.4)
    qa.key(0x75)
    payload = json.loads(json.loads(slot.read_text(encoding='utf-8'))['payload'])
    qa.check('manual_save_canonicalizes_one_owned_can', payload['can_picked'] and sum(r['quantity'] for r in payload['inventory']['slots'] if r['item_id'] == 'v09_can') == 1 and len(payload['inventory']['slots']) == 4)
    for _ in range(2):
        qa.key(0x76)
        qa.button('confirm')
    qa.check('repeated_native_load_preserves_items_and_wet_state', qa.state()['counters']['load'] == 3 and qa.state()['world']['inventory']['slots'][1]['quantity'] == 1 and qa.state()['world']['inventory']['slots'][2]['quantity'] == 7 and qa.state()['world']['inventory']['slots'][3]['quantity'] == (6 if owned else 3) and any(r['cell'] == [0,0] and r['watered'] for r in qa.state()['world']['plots']))
    qa.check('legacy_loaded_can_home_cross', qa.home())
    qa.check('legacy_loaded_can_farm_return', qa.farm())
    qa.check('legacy_tool_and_plot_state_survives_crossings', qa.state()['world']['can_picked'] and qa.state()['world']['inventory']['slots'][1]['quantity'] == 1 and any(r['cell'] == [0,0] and r['watered'] for r in qa.state()['world']['plots']))
    qa.screenshot('v09-05-' + ('full-bag' if owned else 'upgraded') + '-final')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--profile', required=True)
    args = parser.parse_args()
    if not args.profile.startswith('qa-legacy-'):
        raise RuntimeError('Only QA legacy profile names accepted')
    qa = QA(args.profile)
    qa.report_suffix = '-legacy'
    try:
        qa.focus()
        run(qa)
        qa.report()
        if any(not row['passed'] for row in qa.checks): raise AssertionError('Native legacy assertions failed')
    except Exception as error:
        qa.report(str(error))
        raise
    finally:
        if qa.held and U.GetForegroundWindow() == qa.hwnd:
            qa.set_keys([])
