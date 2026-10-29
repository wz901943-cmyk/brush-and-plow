"""Actual launch.cmd smoke check; no farming/save changes to the normal profile.
Run open, inspect the screenshot, request-close, then confirm only the visible
exit button coordinates. Own PID/title guards come from window_check.
"""
import argparse
import ctypes as C
from ctypes import wintypes as W
import hashlib
import json
from pathlib import Path
import time
from window_check import BASE, OUT, U, QA, find_window

def target():
    info=json.loads((OUT/'game-play-v09.json').read_text(encoding='utf-8'))
    if not Path(info['user_data']).is_relative_to(BASE/'.local-data'/'profiles'/'play-v09'):
        raise RuntimeError('Launcher did not isolate normal profile')
    qa=QA.__new__(QA)
    qa.profile='launcher-smoke'; qa.pid=info['pid']; qa.hwnd=find_window(qa.pid)
    qa.checks=[]; qa.held=set(); qa.sink=None; qa.report_suffix=''
    return qa,info

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('action',choices=['open','request-close','confirm'])
    parser.add_argument('--point',nargs=2,type=int)
    args=parser.parse_args()
    if args.action=='open':
        previous=None
        if (OUT/'game-play-v09.json').exists(): previous=json.loads((OUT/'game-play-v09.json').read_text(encoding='utf-8'))['pid']
        shell=C.WinDLL('shell32',use_last_error=True)
        shell.ShellExecuteW.argtypes=[W.HWND,W.LPCWSTR,W.LPCWSTR,W.LPCWSTR,W.LPCWSTR,C.c_int]
        shell.ShellExecuteW.restype=W.HINSTANCE
        result=shell.ShellExecuteW(None,'open',str(BASE/'launch.cmd'),None,str(BASE),1)
        if not result or result<=32: raise RuntimeError('Actual cmd entry failed')
        end=time.monotonic()+30
        while time.monotonic()<end:
            try:
                qa,info=target()
                if info['pid']!=previous: break
            except (OSError,ValueError,RuntimeError): pass
            time.sleep(.1)
        else: raise RuntimeError('No new normal V09 launch identified')
        qa.focus()
        qa.check('actual_launch_cmd_opens_current_build',info['build']=='V09-internal-greenleaf-06',engine=info['version']['string'],**qa.dimensions())
        qa.check('normal_profile_isolated',Path(info['slot']).is_relative_to(BASE/'.local-data'/'profiles'/'play-v09'))
        qa.check('normal_profile_not_saved_by_smoke',not Path(info['slot']).exists())
        print(qa.screenshot('v09-actual-launch-cmd'),flush=True)
        qa.report()
    else:
        qa,info=target()
        qa.focus()
        if args.action=='request-close':
            qa.guard()
            if not U.PostMessageW(qa.hwnd,0x0010,0,0): raise RuntimeError('Own close request refused')
            time.sleep(.5)
            print(qa.screenshot('v09-launcher-exit-confirmation'),flush=True)
        else:
            if not args.point: raise RuntimeError('Inspect confirmation screenshot before giving button coordinates')
            slot=Path(info['slot'])
            digest=hashlib.sha256(slot.read_bytes()).hexdigest() if slot.exists() else None
            qa.click(args.point)
            time.sleep(.4)
            qa.check('launcher_window_exited',not U.IsWindow(qa.hwnd))
            qa.check('launcher_exit_did_not_save',(hashlib.sha256(slot.read_bytes()).hexdigest() if slot.exists() else None)==digest)
            qa.report_suffix='-exit'
            qa.report()

if __name__=='__main__': main()
