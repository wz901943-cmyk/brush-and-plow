"""Native Windows regression. Sends input only to a launcher-receipted V09 QA PID.
Generated state, screenshots and reports stay in .local-data/evidence.
"""
import argparse
import ctypes as C
from ctypes import wintypes as W
import hashlib
import json
import math
from pathlib import Path
import time
from PIL import ImageGrab

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / '.local-data' / 'evidence'
U = C.WinDLL('user32', use_last_error=True)
U.SetProcessDpiAwarenessContext.argtypes = [C.c_void_p]
U.SetProcessDpiAwarenessContext(C.c_void_p(-4))
U.GetWindowThreadProcessId.argtypes = [W.HWND,C.POINTER(W.DWORD)]
U.GetWindowTextW.argtypes = [W.HWND,W.LPWSTR,C.c_int]
U.GetForegroundWindow.restype = W.HWND
U.GetClientRect.argtypes = [W.HWND,C.POINTER(W.RECT)]
U.GetWindowRect.argtypes = [W.HWND,C.POINTER(W.RECT)]
U.ClientToScreen.argtypes = [W.HWND,C.POINTER(W.POINT)]
U.SetForegroundWindow.argtypes = [W.HWND]
U.ShowWindow.argtypes = [W.HWND,C.c_int]
U.GetDpiForWindow.argtypes = [W.HWND]
U.SetWindowPos.argtypes = [W.HWND,W.HWND,C.c_int,C.c_int,C.c_int,C.c_int,W.UINT]
U.IsWindow.argtypes = [W.HWND]
U.WindowFromPoint.argtypes = [W.POINT]
U.WindowFromPoint.restype = W.HWND
U.CreateWindowExW.argtypes = [W.DWORD,W.LPCWSTR,W.LPCWSTR,W.DWORD,C.c_int,C.c_int,C.c_int,C.c_int,W.HWND,W.HMENU,W.HINSTANCE,C.c_void_p]
U.CreateWindowExW.restype = W.HWND
U.DestroyWindow.argtypes = [W.HWND]
U.PostMessageW.argtypes = [W.HWND,W.UINT,W.WPARAM,W.LPARAM]

class MI(C.Structure):
    _fields_=[('dx',W.LONG),('dy',W.LONG),('data',W.DWORD),('flags',W.DWORD),('time',W.DWORD),('extra',C.c_size_t)]
class KI(C.Structure):
    _fields_=[('vk',W.WORD),('scan',W.WORD),('flags',W.DWORD),('time',W.DWORD),('extra',C.c_size_t)]
class HI(C.Structure):
    _fields_=[('msg',W.DWORD),('low',W.WORD),('high',W.WORD)]
class DATA(C.Union):
    _fields_=[('mi',MI),('ki',KI),('hi',HI)]
class INPUT(C.Structure):
    _anonymous_=('data',)
    _fields_=[('type',W.DWORD),('data',DATA)]
U.SendInput.argtypes=[W.UINT,C.POINTER(INPUT),C.c_int]
U.SendInput.restype=W.UINT

def pid_of(hwnd):
    value=W.DWORD()
    U.GetWindowThreadProcessId(hwnd,C.byref(value))
    return value.value

def title(hwnd):
    text=C.create_unicode_buffer(512)
    U.GetWindowTextW(hwnd,text,len(text))
    return text.value

def find_window(pid):
    found=[]
    @C.WINFUNCTYPE(W.BOOL,W.HWND,W.LPARAM)
    def enum(hwnd,_):
        if pid_of(hwnd)==pid and U.IsWindowVisible(hwnd): found.append(hwnd)
        return True
    U.EnumWindows(enum,0)
    for hwnd in found:
        if 'V09-internal-greenleaf' in title(hwnd): return hwnd
    raise RuntimeError('Own V09 window not found for receipted PID')

class QA:
    def __init__(self,profile):
        self.profile=profile
        receipt=json.loads((OUT/('launch-'+profile+'.json')).read_text(encoding='utf-8-sig'))
        if receipt['project'].lower()!=str(BASE).lower() or receipt['mode']!='Play' or not receipt['qa']:
            raise RuntimeError('Not a dedicated QA Play launch')
        self.pid=receipt['pid']
        self.hwnd=find_window(self.pid)
        self.checks=[]
        self.held=set()
        self.sink=None
        self.report_suffix=''

    def guard(self,focus=False):
        if not U.IsWindow(self.hwnd) or pid_of(self.hwnd)!=self.pid or 'V09-internal-greenleaf' not in title(self.hwnd):
            raise RuntimeError('Own QA window identity changed')
        if focus and U.GetForegroundWindow()!=self.hwnd:
            raise RuntimeError('QA window is not foreground; input stopped')

    def focus(self):
        self.guard()
        if U.IsIconic(self.hwnd): U.ShowWindow(self.hwnd,9)
        U.SetForegroundWindow(self.hwnd)
        time.sleep(.25)
        self.guard(True)

    def state(self):
        for _ in range(20):
            try:
                data=json.loads((OUT/('qa-'+str(self.pid)+'.json')).read_text(encoding='utf-8'))
                if data['pid']!=self.pid: raise RuntimeError('Wrong telemetry PID')
                return data
            except (OSError,ValueError): time.sleep(.025)
        raise RuntimeError('Own telemetry unavailable')

    def check(self,name,ok,**detail):
        self.checks.append(dict(test=name,passed=bool(ok),details=detail))
        print(('PASS ' if ok else 'FAIL ')+name,json.dumps(detail,ensure_ascii=True),flush=True)

    def send(self,event):
        if U.SendInput(1,C.byref(event),C.sizeof(INPUT))!=1:
            raise RuntimeError('Windows SendInput refused; no fallback used')

    def set_keys(self,keys):
        keys=set(keys)
        if keys or self.held: self.guard(True)
        for vk in self.held-keys:
            self.send(INPUT(type=1,ki=KI(0,U.MapVirtualKeyW(vk,0),0x0008|0x0002,0,0)))
        for vk in keys-self.held:
            self.send(INPUT(type=1,ki=KI(0,U.MapVirtualKeyW(vk,0),0x0008,0,0)))
        self.held=keys

    def key(self,vk,duration=.07):
        self.focus()
        self.set_keys([vk])
        time.sleep(duration)
        self.set_keys([])
        time.sleep(.22)

    def point(self,client):
        self.guard()
        rect=W.RECT(); U.GetClientRect(self.hwnd,C.byref(rect))
        x,y=round(client[0]),round(client[1])
        if not 1<=x<rect.right-1 or not 1<=y<rect.bottom-1:
            raise RuntimeError('Target outside own client; no input sent')
        point=W.POINT(x,y)
        U.ClientToScreen(self.hwnd,C.byref(point))
        return point

    def hover(self,client):
        self.guard(True)
        point=self.point(client)
        if U.WindowFromPoint(point)!=self.hwnd: raise RuntimeError('Own client occluded; pointer stopped')
        U.SetCursorPos(point.x,point.y)
        time.sleep(.18)

    def click(self,client):
        self.focus()
        self.hover(client)
        point=self.point(client)
        self.guard(True)
        if U.WindowFromPoint(point)!=self.hwnd: raise RuntimeError('Click target changed')
        self.send(INPUT(type=0,mi=MI(0,0,0,0x0002,0,0)))
        time.sleep(.045)
        self.send(INPUT(type=0,mi=MI(0,0,0,0x0004,0,0)))
        time.sleep(.16)

    def tile(self,index,click=False):
        self.focus()
        target=self.state()['tiles'][index]
        (self.click if click else self.hover)(target)

    def button(self,id):
        self.click(self.state()['buttons'][id])
        time.sleep(.25)

    def go(self,point,timeout=10):
        self.focus()
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            state=self.state()
            if state['phase']!='idle' or state['modal']:
                self.set_keys([]); raise RuntimeError('Unexpected transition/modal on local route')
            dx,dy=point[0]-state['position'][0],point[1]-state['position'][1]
            if math.hypot(dx,dy)<6:
                self.set_keys([]); time.sleep(.12); return True
            keys=[]
            if abs(dx)>4: keys.append(ord('D') if dx>0 else ord('A'))
            if abs(dy)>4: keys.append(ord('S') if dy>0 else ord('W'))
            self.set_keys(keys)
            time.sleep(max(.02,min(.08,math.hypot(dx,dy)/155*.45)))
        self.set_keys([])
        return False

    def cross(self,target,point):
        self.focus()
        end=time.monotonic()+8
        while time.monotonic()<end:
            state=self.state()
            if state['region']==target: break
            dx,dy=point[0]-state['position'][0],point[1]-state['position'][1]
            keys=[]
            if abs(dx)>5: keys.append(ord('D') if dx>0 else ord('A'))
            if abs(dy)>5: keys.append(ord('S') if dy>0 else ord('W'))
            self.set_keys(keys)
            time.sleep(.06)
        while time.monotonic()<end and self.state()['phase']!='idle': time.sleep(.04)
        before=self.state()['position']
        time.sleep(.35)
        after=self.state()
        self.set_keys([])
        self.check('held_movement_after_exit_'+str(len(self.checks)),math.dist(before,after['position'])>15)
        return after['region']==target and after['phase']=='idle'

    def farm(self):
        for point in [(315,390),(340,480),(510,635),(615,735)]:
            if not self.go(project(point)): return False
        return self.cross('farm',project((615,875)))

    def home(self):
        if not self.go(project((280,330))): return False
        return self.cross('courtyard',project((280,160)))

    def screenshot(self,name):
        self.focus()
        rect=W.RECT(); U.GetClientRect(self.hwnd,C.byref(rect))
        point=W.POINT(0,0); U.ClientToScreen(self.hwnd,C.byref(point))
        path=OUT/(name+'.png')
        ImageGrab.grab(bbox=(point.x,point.y,point.x+rect.right,point.y+rect.bottom),all_screens=True).save(path)
        return str(path)

    def dimensions(self):
        rect=W.RECT(); U.GetClientRect(self.hwnd,C.byref(rect))
        return dict(client=[rect.right,rect.bottom],dpi=U.GetDpiForWindow(self.hwnd),title=title(self.hwnd),pid=self.pid)

    def report(self,error=None):
        data=dict(profile=self.profile,pid=self.pid,method='Windows SendInput, fresh client origin, PID/title/foreground guards',checks=self.checks,
                  count=len(self.checks),failures=sum(not row['passed'] for row in self.checks),error=error,
                  dimensions=self.dimensions() if U.IsWindow(self.hwnd) else None)
        (OUT/('native-'+self.profile+self.report_suffix+'.json')).write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')

def project(p): return (p[0]-.26*p[1],.18*p[0]+.72*p[1])

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--profile',required=True)
    parser.add_argument('--inspect',action='store_true')
    parser.add_argument('--probe',action='store_true')
    parser.add_argument('--close',action='store_true')
    parser.add_argument('--continue-check',action='store_true')
    parser.add_argument('--recovery-pause',action='store_true')
    args=parser.parse_args()
    qa=QA(args.profile)
    if args.close: qa.report_suffix='-close'
    elif args.continue_check: qa.report_suffix='-restart'
    elif args.recovery_pause: qa.report_suffix='-recovery-pause'
    elif args.probe: qa.report_suffix='-probe'
    elif args.inspect: qa.report_suffix='-inspect'
    try:
        qa.focus()
        print(json.dumps(qa.dimensions(),ensure_ascii=True),flush=True)
        if args.close:
            game_info=json.loads((OUT/('game-'+args.profile+'.json')).read_text(encoding='utf-8'))
            slot=Path(game_info['slot'])
            if not slot.is_relative_to(BASE/'.local-data'/'profiles'/args.profile): raise RuntimeError('Slot outside own QA profile')
            digest=hashlib.sha256(slot.read_bytes()).hexdigest() if slot.exists() else None
            qa.guard()
            if not U.PostMessageW(qa.hwnd,0x0010,0,0): raise RuntimeError('Own window close request refused')
            time.sleep(.4)
            qa.button('confirm')
            qa.check('exit_does_not_auto_save',(hashlib.sha256(slot.read_bytes()).hexdigest() if slot.exists() else None)==digest)
            print('Own QA window closed through exit confirmation; no save requested',flush=True)
        elif args.recovery_pause:
            recovery_pause(qa)
        elif args.continue_check:
            qa.check('restart_offers_manual_slot',qa.state()['modal']=='start')
            qa.button('new')
            qa.button('cancel')
            qa.check('cancel_new_returns_to_start',qa.state()['modal']=='start')
            qa.button('continue')
            time.sleep(.4)
            s=qa.state()
            qa.check('restart_loads_day_bag_tools_region',s['day']==1 and s['region']=='farm' and s['world']['can_picked'] and s['world']['inventory']['slots'][2]['quantity']==7 and s['world']['inventory']['slots'][3]['quantity']==0)
            plots={tuple(row['cell']):row for row in s['world']['plots']}
            qa.check('restart_no_offline_growth_or_unsaved_water',plots[(1,0)]['watered'] and plots[(1,0)]['growth']==0 and not plots[(0,0)]['watered'])
            qa.screenshot('v09-native-restart-loaded')
        elif args.probe:
            before=qa.state()
            qa.key(ord('E'))
            qa.check('native_probe_rest_key',qa.state()['modal']=='confirm_sleep',before_modal=before['modal'],after_modal=qa.state()['modal'])
            qa.screenshot('native-probe-'+args.profile)
            if qa.state()['modal']=='confirm_sleep': qa.button('cancel')
        elif args.inspect:
            print(qa.screenshot('native-initial-'+args.profile),flush=True)
        else:
            run(qa)
        qa.report()
        if any(not row['passed'] for row in qa.checks): raise AssertionError('Native assertions failed; see retained report')
    except Exception as error:
        qa.report(str(error))
        raise
    finally:
        if qa.held and U.GetForegroundWindow()==qa.hwnd: qa.set_keys([])
        if qa.sink: U.DestroyWindow(qa.sink)

def run(qa):
    s=qa.state()
    if s['region']!='courtyard' or not s['world']['can_picked'] or s['modal']:
        raise RuntimeError('Expected untouched own test profile; no reset attempted')
    qa.check('initial_home_and_test_profile',s['day']==1 and s['world']['inventory']['slots'][2]['quantity']==8)
    qa.check('native_home_to_farm',qa.farm())
    if qa.state()['region']!='farm': raise RuntimeError('Native route failed; remaining scenario stopped')
    qa.check('can_approach',qa.go(project((355,380))))
    qa.key(ord('2'))
    s=qa.state()
    qa.check('native_starting_can_selected',s['world']['can_picked'] and s['world']['inventory']['slots'][1]['quantity']==1 and s['world']['inventory']['selected']==1 and s['counters']['pickup']==0)
    qa.key(ord('E'))
    qa.check('farm_E_never_duplicates_can',qa.state()['counters']['pickup']==0 and qa.state()['world']['inventory']['slots'][1]['quantity']==1)
    qa.tile(1,True)
    qa.check('far_click_no_audio',qa.state()['counters']['audio']==0)
    qa.check('patch_approach',qa.go((project((585,465))[0],project((585,465))[1]+65)))
    qa.key(ord('1'))
    qa.tile(1)
    qa.check('native_pointer_highlight',qa.state()['target']==1)
    qa.tile(1,True)
    time.sleep(.4)
    qa.check('native_till',qa.state()['counters']['till']==1)
    qa.key(ord('3'))
    qa.tile(1,True)
    qa.tile(1,True)
    time.sleep(.4)
    qa.check('native_seed_deducts_once',qa.state()['world']['inventory']['slots'][2]['quantity']==7 and qa.state()['counters']['plant']==1)
    qa.key(ord('2'))
    qa.tile(1,True)
    time.sleep(.8)
    qa.check('native_water_landing_and_audio',qa.state()['counters']['water']==1 and qa.state()['counters']['audio']==1)
    qa.tile(1,True)
    time.sleep(.8)
    qa.check('repeat_water_no_audio',qa.state()['counters']['water']==1 and qa.state()['counters']['audio']==1)
    qa.screenshot('v09-native-farm-watered')
    qa.key(ord('I'))
    first=qa.state()
    time.sleep(.8)
    qa.check('native_management_pauses',qa.state()['clock']==first['clock'] and qa.state()['modal']=='menu')
    qa.click((25,200))
    qa.check('native_modal_background_no_clickthrough',qa.state()['counters']['clicks']==first['counters']['clicks'] and qa.state()['counters']['harvest']==first['counters']['harvest'])
    qa.screenshot('v09-native-inventory')
    qa.button('resume')
    qa.key(0x75) # F6
    qa.check('native_F6_saved',qa.state()['counters']['save']==1)
    # Real resize and maximize retain hover after the same native screen/client transform.
    U.SetWindowPos(qa.hwnd,None,80,60,1510,960,0x0004)
    time.sleep(.5)
    qa.tile(1)
    qa.check('resized_native_highlight',qa.state()['target']==1,**qa.dimensions())
    U.ShowWindow(qa.hwnd,3)
    time.sleep(.6)
    qa.tile(4)
    qa.check('maximized_native_highlight',qa.state()['target']==4,**qa.dimensions())
    qa.screenshot('v09-native-maximized')
    # Clicking another QA-owned window recreates focus loss without touching another app.
    qa.sink=U.CreateWindowExW(0,'BUTTON','V09 QA focus sink',0x10CF0000,100,100,400,230,None,None,None,None)
    if not qa.sink: raise RuntimeError('Own focus sink could not be created')
    U.SetForegroundWindow(qa.sink)
    time.sleep(.3)
    if U.GetForegroundWindow()!=qa.sink: raise RuntimeError('Own focus sink not foreground; outside click not attempted')
    pt=W.POINT(70,70); U.ClientToScreen(qa.sink,C.byref(pt)); U.SetCursorPos(pt.x,pt.y)
    qa.send(INPUT(type=0,mi=MI(0,0,0,0x0002,0,0)))
    time.sleep(.05)
    qa.send(INPUT(type=0,mi=MI(0,0,0,0x0004,0,0)))
    time.sleep(.3)
    lost=qa.state()
    time.sleep(.4)
    qa.check('outside_click_pauses_game',not lost['focus'] and qa.state()['clock']==lost['clock'])
    U.DestroyWindow(qa.sink); qa.sink=None
    qa.focus()
    qa.tile(1)
    qa.check('focus_return_native_highlight',qa.state()['target']==1)
    qa.key(0x09) # Tab
    qa.tile(5)
    qa.check('overview_native_highlight',qa.state()['target']==5 and qa.state()['overview'])
    qa.key(0x09)
    qa.key(0xBD) # minus
    qa.tile(0)
    qa.check('zoom_native_highlight',qa.state()['target']==0)
    # Actual Godot fullscreen modes, distinct from Windows maximize.
    qa.key(0x78) # F9
    time.sleep(.5)
    qa.tile(2)
    qa.check('fullscreen_native_highlight',qa.state()['mode']==3 and qa.state()['target']==2,**qa.dimensions())
    qa.key(0x79) # F10
    time.sleep(.6)
    qa.tile(1)
    qa.check('exclusive_fullscreen_native_highlight',qa.state()['mode']==4 and qa.state()['target']==1,**qa.dimensions())
    qa.key(0x7A) # F11
    time.sleep(.5)
    U.ShowWindow(qa.hwnd,9)
    U.SetWindowPos(qa.hwnd,None,110,85,1298,855,0x0004)
    time.sleep(.5)
    qa.tile(0)
    qa.check('window_return_native_highlight',qa.state()['mode']==0 and qa.state()['target']==0)
    # Water a second crop after all window/focus transitions, not hover alone.
    center0=project((525,465))
    qa.check('approach_second_crop_inside_range',qa.go((center0[0],center0[1]+55)))
    qa.tile(0,True)
    time.sleep(.9)
    qa.check('watering_after_window_transitions',qa.state()['counters']['water']==2 and qa.state()['counters']['audio']==2)
    qa.check('native_farm_to_home',qa.home())
    qa.check('home_rest_approach',qa.go(project((315,390))))
    qa.key(ord('E'))
    qa.check('native_E_rest_dialog',qa.state()['modal']=='confirm_sleep')
    qa.button('cancel')
    qa.check('cancel_rest_keeps_day',qa.state()['day']==1)
    qa.key(ord('E'))
    qa.button('confirm')
    time.sleep(.3)
    qa.check('native_sleep_once_matures',qa.state()['day']==2 and qa.state()['counters']['sleep']==1 and all(row['growth']==1 and not row['watered'] for row in qa.state()['world']['plots']))
    qa.check('return_after_sleep',qa.farm())
    qa.check('harvest_approach',qa.go((project((585,465))[0],project((585,465))[1]+65)))
    qa.tile(1,True)
    time.sleep(.95)
    qa.check('native_mature_left_click_harvests_once',qa.state()['counters']['harvest']==1 and qa.state()['world']['inventory']['slots'][3]['quantity']==1 and qa.state()['counters']['water']==2 and qa.state()['counters']['audio']==2)
    qa.tile(1)
    qa.key(ord('F'))
    time.sleep(.4)
    qa.check('removed_F_does_not_dispatch',qa.state()['counters']['harvest']==1 and qa.state()['world']['inventory']['slots'][3]['quantity']==1)
    qa.key(ord('F'))
    time.sleep(.4)
    qa.check('removed_F_repeat_no_duplicate',qa.state()['counters']['harvest']==1 and qa.state()['world']['inventory']['slots'][3]['quantity']==1)
    qa.tile(1,True)
    time.sleep(.4)
    qa.check('separate_empty_soil_click_waters_without_extra_yield',qa.state()['counters']['harvest']==1 and qa.state()['counters']['water']==3 and qa.state()['counters']['audio']==3)
    qa.check('hold_test_near_crop',qa.go((project((525,465))[0],project((525,465))[1]+55)))
    qa.tile(0)
    qa.send(INPUT(type=0,mi=MI(0,0,0,0x0002,0,0)))
    time.sleep(.8)
    qa.tile(2)
    time.sleep(.5)
    qa.send(INPUT(type=0,mi=MI(0,0,0,0x0004,0,0)))
    time.sleep(.2)
    qa.check('native_hold_does_not_repeat_or_water',qa.state()['counters']['harvest']==2 and qa.state()['counters']['water']==3 and qa.state()['counters']['audio']==3 and qa.state()['world']['inventory']['slots'][3]['quantity']==2,state=qa.state())
    qa.tile(0,True)
    qa.tile(0,True)
    time.sleep(.4)
    qa.check('native_repeated_click_no_duplicate_yield',qa.state()['counters']['harvest']==2 and qa.state()['world']['inventory']['slots'][3]['quantity']==2,state=qa.state())
    qa.screenshot('v09-native-harvest')
    qa.key(0x76) # F7
    qa.button('confirm')
    time.sleep(.3)
    qa.check('native_joint_snapshot_restore',qa.state()['day']==1 and qa.state()['world']['inventory']['slots'][3]['quantity']==0 and qa.state()['world']['inventory']['slots'][2]['quantity']==7 and qa.state()['counters']['load']==1)
    qa.key(0x76)
    qa.button('confirm')
    time.sleep(.3)
    qa.check('repeated_native_load_no_supplies',qa.state()['world']['inventory']['slots'][2]['quantity']==7 and qa.state()['counters']['load']==2)
    qa.key(ord('R'))
    qa.check('native_R_preserves_progress',qa.state()['region']=='courtyard' and qa.state()['world']['inventory']['slots'][2]['quantity']==7)
    qa.screenshot('v09-native-final-home')

def recovery_pause(qa):
    s=qa.state()
    qa.check('native_startup_offers_validated_backup',s['modal']=='start' and '备份' in s['modal_title'] and 'continue' in s['buttons'])
    qa.screenshot('v09-native-backup-recovery-start')
    qa.button('continue')
    time.sleep(.2)
    s=qa.state()
    qa.check('native_recovery_restores_joint_old_state',s['region']=='farm' and s['day']==2 and s['world']['inventory']['slots'][2]['quantity']==7 and s['world']['can_picked'] and s['counters']['load']==1)
    qa.tile(0,True)
    # The click helper returns about .2s after mouse-down: sound has begun but
    # the .34s wet cue has not. Avoid its slower focus/tap wrapper here.
    qa.set_keys([ord('I')]); time.sleep(.05); qa.set_keys([]); time.sleep(.16)
    paused=qa.state()
    qa.check('native_inventory_pauses_in_flight_audio',paused['modal']=='menu' and paused['sound_paused'] and paused['counters']['audio']==1 and paused['counters']['water']==0 and .16<=paused['action_age']<.34)
    before=paused['sound_position']
    time.sleep(.9)
    s=qa.state()
    qa.check('native_pause_retains_position_and_dry_target',s['action_age']==paused['action_age'] and s['clock']==paused['clock'] and abs(s['sound_position']-before)<.03 and s['sound_paused'] and s['counters']['water']==0)
    qa.sink=U.CreateWindowExW(0,'BUTTON','V09 QA audio focus sink',0x10CF0000,100,100,400,230,None,None,None,None)
    if not qa.sink: raise RuntimeError('Own audio focus sink unavailable')
    U.SetForegroundWindow(qa.sink); time.sleep(.4)
    qa.check('native_focus_loss_plus_menu_stays_paused',not qa.state()['focus'] and qa.state()['sound_paused'] and qa.state()['action_age']==paused['action_age'])
    U.DestroyWindow(qa.sink); qa.sink=None
    qa.focus()
    qa.check('native_focus_return_does_not_override_menu_pause',qa.state()['sound_paused'] and qa.state()['counters']['audio']==1)
    qa.button('resume')
    time.sleep(.7)
    s=qa.state()
    qa.check('native_final_resume_single_landing_no_replay',s['counters']['audio']==1 and s['counters']['water']==1 and s['action_age']<0 and not s['sound_playing'])
    qa.key(0x75)
    qa.check('native_manual_save_after_backup_recovery',qa.state()['counters']['save']==1)
    qa.screenshot('v09-native-recovered-and-saved')

if __name__=='__main__': main()
