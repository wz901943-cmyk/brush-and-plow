"""Native Windows old-table checks, only on the receipted QA process/profile."""
import argparse
import ctypes as C
import datetime
import hashlib
import json
import time
from pathlib import Path
from window_check import QA, OUT, BASE, U, W, INPUT, MI, project


def ready(profile):
    end = time.monotonic() + 30
    while time.monotonic() < end:
        try:
            receipt = json.loads((OUT / ('launch-' + profile + '.json')).read_text(encoding='utf-8-sig'))
            info = json.loads((OUT / ('game-' + profile + '.json')).read_text(encoding='utf-8'))
            started = datetime.datetime.fromisoformat(receipt['started_utc'].replace('Z', '+00:00')).timestamp()
            path = OUT / ('qa-' + str(receipt['pid']) + '.json')
            if info['pid'] == receipt['pid'] and path.stat().st_mtime >= started:
                qa = QA(profile)
                if qa.state()['build'] == 'V09-internal-greenleaf-06':
                    return qa
        except (OSError, ValueError, KeyError, RuntimeError):
            pass
        time.sleep(.1)
    raise RuntimeError('Own current launch did not become ready; no input sent')

def tap_fast(qa, key):
    qa.guard(True)
    qa.set_keys([key]); time.sleep(.04); qa.set_keys([]); time.sleep(.12)

def corner(qa):
    return qa.state()['world']['home_corner']

def inventory(qa):
    return qa.state()['world']['inventory']

def tea(qa):
    qa.key(ord('E'))
    if qa.state()['modal'] != 'confirm_tea':
        raise RuntimeError('Own QA did not offer tea')
    qa.button('confirm')

def approach(qa):
    return qa.go(project((580,535)))

def run(qa):
    s = qa.state()
    qa.check('fresh_table_outline_and_starting_can', s['region']=='courtyard' and s['world']['home_corner']=={'id':'homestead.old_table_corner','repaired':False,'used':False,'color':0} and s['world']['inventory']['slots'][1]['quantity']==1 and not s['modal'])
    if not qa.checks[-1]['passed']: raise RuntimeError('Expected untouched isolated QA state')
    qa.check('normal_walk_to_old_table', approach(qa))
    time.sleep(.5)
    qa.check('proximity_never_repairs_or_colors', corner(qa)['color']==0 and qa.state()['counters']['table_repair']==0)
    qa.screenshot('table-06-outline')
    qa.go(project((580,494)))
    before = qa.state()['position']
    qa.set_keys([ord('W')]); time.sleep(.6); qa.set_keys([]); time.sleep(.2)
    after = qa.state()['position']
    qa.check('table_body_collision_blocks_native_movement', 1 < ((before[0]-after[0])**2+(before[1]-after[1])**2)**.5 < 55, before=before, after=after)
    qa.check('can_leave_table_collision', approach(qa))
    qa.key(ord('E')); qa.check('native_repair_confirmation',qa.state()['modal']=='confirm_repair_table')
    qa.button('cancel'); qa.check('cancel_repair_keeps_outline',corner(qa)['color']==0)
    qa.key(ord('E')); qa.button('confirm')
    qa.check('repair_only_pale_and_usable',corner(qa)['repaired'] and not corner(qa)['used'] and corner(qa)['color']==1 and qa.state()['counters']['table_repair']==1)
    qa.screenshot('table-06-pale')
    qa.key(ord('E')); qa.button('cancel'); qa.check('cancel_tea_confirmation_no_completion',qa.state()['tea_age']<0 and corner(qa)['color']==1)
    qa.key(ord('2')); bag = inventory(qa)
    tea(qa)
    qa.set_keys([ord('D')]); time.sleep(.12); qa.set_keys([])
    seated = qa.state()
    qa.check('tea_active_seated_and_not_walking', seated['tea_age']>=0 and seated['tea_age']<3 and not seated['walking'] and corner(qa)['color']==1)
    qa.screenshot('table-06-drinking-placeholder')
    tap_fast(qa,ord('I'))
    paused = qa.state(); time.sleep(.8)
    qa.check('native_inventory_pauses_tea_and_clock',qa.state()['modal']=='menu' and qa.state()['tea_age']==paused['tea_age'] and qa.state()['clock']==paused['clock'] and corner(qa)['color']==1)
    qa.sink=U.CreateWindowExW(0,'BUTTON','Old-table QA focus sink',0x10CF0000,100,100,400,230,None,None,None,None)
    if not qa.sink: raise RuntimeError('Own focus sink unavailable')
    U.SetForegroundWindow(qa.sink); time.sleep(.25)
    if U.GetForegroundWindow()!=qa.sink: raise RuntimeError('Own sink not foreground; no outside click sent')
    point=W.POINT(70,70); U.ClientToScreen(qa.sink,C.byref(point))
    if U.WindowFromPoint(point)!=qa.sink: raise RuntimeError('Own sink occluded; no outside click')
    U.SetCursorPos(point.x,point.y)
    qa.send(INPUT(type=0,mi=MI(0,0,0,0x0002,0,0))); time.sleep(.04); qa.send(INPUT(type=0,mi=MI(0,0,0,0x0004,0,0)));time.sleep(.35)
    qa.check('native_focus_loss_does_not_finish_tea',not qa.state()['focus'] and qa.state()['tea_age']==paused['tea_age'] and corner(qa)['color']==1)
    qa.focus();U.DestroyWindow(qa.sink);qa.sink=None
    qa.check('focus_return_keeps_inventory_pause',qa.state()['tea_age']==paused['tea_age'] and qa.state()['modal']=='menu')
    tap_fast(qa,0x1B); tap_fast(qa,0x1B)
    qa.check('native_Esc_cancels_without_coloring',qa.state()['tea_age']<0 and corner(qa)['color']==1 and qa.state()['counters']['tea']==0)
    tea(qa); tap_fast(qa,ord('R')); time.sleep(.3)
    qa.check('native_reset_cancels_tea_keeps_pale',qa.state()['tea_age']<0 and corner(qa)['color']==1 and qa.state()['counters']['tea']==0)
    qa.check('return_to_table_after_reset',approach(qa))
    tea(qa); time.sleep(3.1)
    qa.check('native_complete_tea_rich_first_time',corner(qa)['color']==2 and corner(qa)['repaired'] and corner(qa)['used'] and qa.state()['counters']['tea']==1 and qa.state()['counters']['corner_color']==2)
    qa.check('tea_no_food_cost_or_water_sound',inventory(qa)==bag and qa.state()['counters']['audio']==0)
    qa.screenshot('table-06-rich')
    tea(qa); time.sleep(3.1)
    qa.check('native_repeat_tea_no_second_advance',corner(qa)['color']==2 and qa.state()['counters']['tea']==2 and qa.state()['counters']['corner_color']==2 and inventory(qa)==bag)
    qa.key(0x75);qa.key(0x76);qa.button('confirm')
    qa.check('native_save_load_preserves_corner_no_use_event',corner(qa)['color']==2 and qa.state()['counters']['tea']==2 and qa.state()['counters']['corner_color']==2)
    qa.check('normal_trip_to_farm_keeps_corner',qa.farm())
    qa.go((project((525,465))[0],project((525,465))[1]+55));qa.key(ord('2'));qa.tile(0,True);time.sleep(.9)
    qa.check('existing_can_water_still_works',qa.state()['counters']['water']==1 and qa.state()['counters']['audio']==1 and corner(qa)['color']==2)
    qa.check('normal_farm_home_trip',qa.home());qa.go(project((315,390)));qa.key(ord('E'));qa.button('confirm')
    qa.check('normal_sleep_keeps_permanent_corner',qa.state()['day']==2 and corner(qa)['color']==2)
    qa.key(0x75)
    qa.check('normal_sleep_save_joint_snapshot',qa.state()['counters']['save']==2 and corner(qa)['color']==2)
    qa.check('return_farm_after_sleep',qa.farm());qa.go((project((525,465))[0],project((525,465))[1]+55));qa.tile(0,True);time.sleep(.45)
    qa.check('existing_mature_click_harvest_only',qa.state()['counters']['harvest']==1 and qa.state()['counters']['water']==1 and qa.state()['counters']['audio']==1 and inventory(qa)['slots'][3]['quantity']==1)
    qa.key(0x75)
    for _ in range(2): qa.key(0x76);qa.button('confirm')
    qa.check('joint_reload_corner_day_crop_bag_no_duplicate',corner(qa)['color']==2 and qa.state()['day']==2 and inventory(qa)['slots'][1]['quantity']==1 and inventory(qa)['slots'][3]['quantity']==1 and qa.state()['counters']['tea']==2 and qa.state()['counters']['corner_color']==2)

def resumed(qa):
    qa.check('new_process_offers_saved_slot',qa.state()['modal']=='start')
    qa.button('continue');s=qa.state()
    qa.check('new_process_restores_rich_joint_state',corner(qa)['color']==2 and corner(qa)['repaired'] and corner(qa)['used'] and s['day']==2 and inventory(qa)['slots'][3]['quantity']==1 and inventory(qa)['slots'][1]['quantity']==1)
    qa.check('restore_not_active_or_counted_use',s['tea_age']<0 and s['counters']['tea']==0 and s['counters']['corner_color']==0)
    time.sleep(3.3)
    qa.check('restored_state_stays_without_auto_tea',corner(qa)['color']==2 and qa.state()['counters']['tea']==0)
    qa.screenshot('table-06-restarted-rich-state')

def interrupted_exit(qa):
    qa.check('interrupt_fresh_outline',qa.state()['region']=='courtyard' and corner(qa)['color']==0 and not qa.state()['modal'])
    if not qa.checks[-1]['passed']:raise RuntimeError('Fresh interruption profile required')
    qa.check('interrupt_normal_table_walk',approach(qa))
    qa.key(ord('E'));qa.button('confirm');qa.key(0x75)
    info=json.loads((OUT/('game-'+qa.profile+'.json')).read_text(encoding='utf-8'))
    slot=Path(info['slot'])
    if not slot.is_relative_to(BASE/'.local-data'/'profiles'/qa.profile):raise RuntimeError('Slot outside own profile')
    saved=slot.read_bytes()
    qa.check('interrupt_saved_pale_before_tea',corner(qa)['color']==1 and qa.state()['counters']['save']==1 and not corner(qa)['used'])
    tea(qa)
    qa.check('interrupt_active_before_full_duration',0<=qa.state()['tea_age']<3 and qa.state()['counters']['tea']==0)
    qa.guard();U.PostMessageW(qa.hwnd,0x0010,0,0);time.sleep(.25)
    qa.check('interrupt_quit_confirmation_keeps_pale',qa.state()['modal']=='confirm_quit' and corner(qa)['color']==1 and qa.state()['counters']['tea']==0)
    qa.button('confirm');time.sleep(.25)
    qa.check('interrupt_own_window_exited',not U.IsWindow(qa.hwnd))
    qa.check('interrupt_exit_did_not_save_completion',slot.read_bytes()==saved)

def pale_resumed(qa):
    qa.check('interrupted_new_process_offers_save',qa.state()['modal']=='start')
    qa.button('continue')
    qa.check('interrupted_tea_restores_pale_not_rich',corner(qa)['repaired'] and not corner(qa)['used'] and corner(qa)['color']==1 and qa.state()['tea_age']<0 and qa.state()['counters']['tea']==0)
    time.sleep(3.3)
    qa.check('interrupted_restore_never_completes_later',corner(qa)['color']==1 and qa.state()['tea_age']<0 and qa.state()['counters']['tea']==0)
    qa.check('interrupted_restore_preserves_inventory',inventory(qa)['slots'][1]['quantity']==1 and inventory(qa)['slots'][2]['quantity']==8 and inventory(qa)['slots'][3]['quantity']==0)
    qa.screenshot('table-06-interrupted-restored-pale')

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--profile',required=True)
    phase=parser.add_mutually_exclusive_group()
    phase.add_argument('--resume',action='store_true')
    phase.add_argument('--interrupt-exit',action='store_true')
    phase.add_argument('--pale-resume',action='store_true')
    args=parser.parse_args()
    if not args.profile.startswith('qa-table-'): raise RuntimeError('QA table profile required')
    qa=ready(args.profile);qa.report_suffix='-table-interrupt-exit' if args.interrupt_exit else ('-table-pale-restart' if args.pale_resume else ('-table-restart' if args.resume else '-table'))
    try:
        qa.focus();print(json.dumps(qa.dimensions(),ensure_ascii=True),flush=True)
        (interrupted_exit if args.interrupt_exit else (pale_resumed if args.pale_resume else (resumed if args.resume else run)))(qa)
        qa.report()
        if any(not r['passed'] for r in qa.checks):raise AssertionError('Native table assertions failed')
    except Exception as error:
        qa.report(str(error));raise
    finally:
        if qa.held and U.GetForegroundWindow()==qa.hwnd:qa.set_keys([])
        if qa.sink:U.DestroyWindow(qa.sink)
