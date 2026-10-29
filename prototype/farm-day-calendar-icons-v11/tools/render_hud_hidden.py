"""Windows GPU render fixture in an invisible NOACTIVATE parent; no desktop input.

This is visual evidence, not a native focus/fullscreen/keyboard test.
Outputs only beneath this project's ignored .local-data directory.
"""
from pathlib import Path
import argparse
import ctypes as C
from ctypes import wintypes as W
import datetime as dt
import json
import os
import re
import subprocess
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default=r'D:\godot\Godot_v4.7.2-stable_win64.exe')
    parser.add_argument('--case', choices=('courtyard', 'farm'), default='courtyard')
    parser.add_argument('--language', choices=('zh', 'en'), default='zh')
    parser.add_argument('--size', default='1280x800')
    parser.add_argument('--name', default='hud07-render')
    parser.add_argument('--sheet', action='store_true', help='Render the local 24-icon contact sheet only')
    args = parser.parse_args()
    if not re.fullmatch(r'[A-Za-z0-9_-]{1,60}', args.name):
        parser.error('Invalid evidence/profile name')
    dimensions = re.fullmatch(r'(\d{3,4})x(\d{3,4})', args.size)
    if not dimensions:
        parser.error('Expected WIDTHxHEIGHT')
    width, height = map(int, dimensions.groups())
    if not (640 <= width <= 3840 and 480 <= height <= 2160):
        parser.error('Unsupported fixture dimensions')
    project = Path(__file__).resolve().parents[1]
    base = project / '.local-data/evidence' / args.name
    base.mkdir(parents=True, exist_ok=False)
    profile = project / '.local-data/profiles' / args.name
    env = os.environ.copy()
    for key, child in [('APPDATA', 'Roaming'), ('LOCALAPPDATA', 'Local'), ('TEMP', 'Temp'), ('TMP', 'Temp')]:
        directory = profile / child
        directory.mkdir(parents=True, exist_ok=True)
        env[key] = str(directory)
    env.update(BP_V09_PROFILE_ROOT=str(profile), BP_V09_PROFILE=args.name,
               BP_HUD_RENDER_CASE=args.case, BP_HUD_RENDER_OUTPUT=str(base / 'viewport.png'))
    user = C.WinDLL('user32', use_last_error=True)
    user.CreateWindowExW.argtypes = [W.DWORD, W.LPCWSTR, W.LPCWSTR, W.DWORD, C.c_int, C.c_int, C.c_int, C.c_int, W.HWND, W.HMENU, W.HINSTANCE, C.c_void_p]
    user.CreateWindowExW.restype = W.HWND
    user.GetForegroundWindow.restype = W.HWND
    user.DestroyWindow.argtypes = [W.HWND]
    user.IsChild.argtypes = [W.HWND, W.HWND]
    user.IsWindowVisible.argtypes = [W.HWND]
    user.PeekMessageW.argtypes = [C.POINTER(W.MSG), W.HWND, W.UINT, W.UINT, W.UINT]
    user.DispatchMessageW.argtypes = [C.POINTER(W.MSG)]
    user.DispatchMessageW.restype = C.c_ssize_t
    before = user.GetForegroundWindow()
    parent = user.CreateWindowExW(0x08000000 | 0x80, 'STATIC', 'BrushPlow hidden render parent',
                                  0x80000000, -20000, -20000, width, height, None, None, None, None)
    if not parent:
        raise C.WinError(C.get_last_error())
    command = [args.godot, '--path', str(project), '--wid', str(parent), '--resolution', args.size,
               '--single-window', '--accessibility', 'disabled', '--audio-driver', 'Dummy',
               '--log-file', str(base / 'engine.log'), '--script', 'res://tests/render_term_icons.gd' if args.sheet else 'res://tests/render_compact_hud.gd',
               '--', '--language=' + args.language]
    receipt = {'started_utc': dt.datetime.now(dt.timezone.utc).isoformat(), 'parent': parent,
               'parent_visible': bool(user.IsWindowVisible(parent)), 'parent_noactivate': True,
               'foreground_before': before, 'native_input': False, 'args': command}
    try:
        with (base / 'stdout.log').open('wb') as log:
            engine = subprocess.Popen(command, cwd=project, env=env, stdout=log, stderr=subprocess.STDOUT,
                                      creationflags=subprocess.CREATE_NO_WINDOW)
            receipt['pid'] = engine.pid
            (base / 'receipt.json').write_text(json.dumps(receipt, indent=2), encoding='utf-8')
            started = time.monotonic()
            message = W.MSG()
            while engine.poll() is None:
                while user.PeekMessageW(C.byref(message), None, 0, 0, 1):
                    user.TranslateMessage(C.byref(message))
                    user.DispatchMessageW(C.byref(message))
                if user.GetForegroundWindow() == parent or user.IsChild(parent, user.GetForegroundWindow()):
                    receipt['unexpected_self_activation'] = True
                    engine.terminate()
                    engine.wait()
                    raise RuntimeError('Unexpected activation; stopped own renderer without desktop input')
                if time.monotonic() - started > 40:
                    receipt['controlled_timeout'] = True
                    engine.terminate()
                    engine.wait()
                    raise RuntimeError('Hidden renderer timed out; not a passed render')
                time.sleep(.05)
            receipt['exit_code'] = engine.wait()
    finally:
        user.DestroyWindow(parent)
        receipt['finished_utc'] = dt.datetime.now(dt.timezone.utc).isoformat()
        receipt['foreground_after'] = user.GetForegroundWindow()
        (base / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({'evidence': str(base), **receipt}))
    return receipt['exit_code']


if __name__ == '__main__':
    raise SystemExit(main())
