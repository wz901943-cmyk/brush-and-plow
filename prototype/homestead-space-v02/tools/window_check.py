"""Launch and verify V2 only via launch.cmd; never sends messages to a V1 window.

Standard-library Windows test. Run after headless checks. This script first tests
launch.cmd -Telemetry, then the unmodified default double-click entry. It keeps
the final one V2 instance alive while the user reviews it.
"""
import ctypes
from ctypes import wintypes
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import time

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / 'evidence'
USER = ctypes.WinDLL('user32', use_last_error=True)
SHELL = ctypes.WinDLL('shell32', use_last_error=True)
USER.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
USER.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
USER.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
SHELL.ShellExecuteW.argtypes = [wintypes.HWND, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.LPCWSTR, ctypes.c_int]
SHELL.ShellExecuteW.restype = wintypes.HINSTANCE
checks = []
TARGET = None


def windows(v2=True):
    found = []
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _):
        title = ctypes.create_unicode_buffer(512)
        USER.GetWindowTextW(hwnd, title, len(title))
        phrase = 'V2 家园空间候选' if v2 else '局部通行灰盒'
        if phrase in title.value and USER.IsWindowVisible(hwnd):
            pid = wintypes.DWORD()
            USER.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
            found.append(dict(hwnd=hwnd, pid=pid.value, title=title.value))
        return True
    USER.EnumWindows(callback, 0)
    return found


def record(label, passed, **details):
    checks.append(dict(test=label, passed=bool(passed), details=details))
    print(('PASS ' if passed else 'FAIL ') + label, json.dumps(details, ensure_ascii=True), flush=True)


def key(vk, duration=.08):
    process_id = wintypes.DWORD()
    USER.GetWindowThreadProcessId(TARGET['hwnd'], ctypes.byref(process_id))
    if process_id.value != TARGET['pid']:
        raise RuntimeError('Own V2 window PID no longer matches; no key sent')
    scan = USER.MapVirtualKeyW(vk, 0)
    if not USER.PostMessageW(TARGET['hwnd'], 0x100, vk, 1 | (scan << 16)):
        raise RuntimeError('Windows denied key message to own V2 window')
    try:
        time.sleep(duration)
    finally:
        USER.PostMessageW(TARGET['hwnd'], 0x101, vk, 1 | (scan << 16) | (3 << 30))
    time.sleep(.24)


def state():
    for _ in range(12):
        try:
            current = json.loads((OUT / 'ui-state.json').read_text(encoding='utf-8'))
            if current['pid'] != TARGET['pid']:
                raise RuntimeError('Stale V2 telemetry PID')
            return current
        except (OSError, ValueError):
            time.sleep(.04)
    raise RuntimeError('V2 telemetry not readable')


def capture(name):
    before = {p: p.stat().st_mtime_ns for p in OUT.glob('v2-runtime-*.png')}
    key(0x7B)
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        for p in OUT.glob('v2-runtime-*.png'):
            if p.stat().st_mtime_ns > before.get(p, 0):
                shutil.copyfile(p, OUT / name)
                print('CAPTURE actual V2 rendered viewport ' + name, flush=True)
                return str(OUT / name)
        time.sleep(.05)
    raise RuntimeError('V2 actual rendered screenshot missing')


def launch(telemetry):
    global TARGET
    if windows():
        raise RuntimeError('A V2 window already exists; no duplicate launched or existing window closed')
    started = time.time_ns()
    answer = SHELL.ShellExecuteW(None, 'open', str(BASE / 'launch.cmd'), '-Telemetry' if telemetry else None, str(BASE), 1)
    if not answer or answer <= 32:
        raise RuntimeError('Windows launch.cmd default open failed: ' + str(answer))
    deadline = time.monotonic() + 35
    while time.monotonic() < deadline:
        current = windows()
        if len(current) == 1:
            TARGET = current[0]
            if telemetry:
                try:
                    if (OUT / 'ui-state.json').stat().st_mtime_ns >= started and state()['pid'] == TARGET['pid']:
                        return
                except (OSError, RuntimeError):
                    pass
            else:
                log = OUT / 'latest-run.log'
                if log.exists() and log.stat().st_mtime_ns >= started and 'OpenGL API' in log.read_text(encoding='utf-8'):
                    time.sleep(1)
                    return
        elif len(current) > 1:
            raise RuntimeError('Unexpected multiple V2 windows; stopped without closing any')
        time.sleep(.15)
    raise RuntimeError('V2 scene did not finish launch in time')


def close_owned_v2():
    process_id = wintypes.DWORD()
    USER.GetWindowThreadProcessId(TARGET['hwnd'], ctypes.byref(process_id))
    if process_id.value != TARGET['pid']:
        raise RuntimeError('Own V2 PID changed; no close message sent')
    if not USER.PostMessageW(TARGET['hwnd'], 0x10, 0, 0):
        raise RuntimeError('Could not close own temporary V2 test window')
    deadline = time.monotonic() + 8
    while windows() and time.monotonic() < deadline:
        time.sleep(.1)
    if windows():
        raise RuntimeError('Own V2 test window still exists; will not launch another')


def go_to_ground(target):
    goal = target[0] - .26 * target[1], .18 * target[0] + .72 * target[1]
    for _ in range(70):
        x, y = state()['position']
        dx, dy = goal[0] - x, goal[1] - y
        if (dx * dx + dy * dy) ** .5 < 6:
            return True
        if abs(dx) >= abs(dy):
            key(ord('D') if dx > 0 else ord('A'), max(.025, min(.20, abs(dx) / 155)))
        else:
            key(ord('S') if dy > 0 else ord('W'), max(.025, min(.20, abs(dy) / 155)))
    return False


v1_before = windows(False)
result = {}
try:
    launch(True)
    record('V2_real_launch_cmd_entry_with_test_telemetry', len(windows()) == 1, pid=TARGET['pid'], window_size=state()['window_size'])
    key(ord('R'))
    capture('v2-home-follow.png')
    before = state()['position'][0]
    key(ord('D'), .5)
    record('V2_OS_movement', state()['position'][0] - before > 45)
    key(ord('R'))
    record('V2_OS_reset', state()['distance'] < 1 and abs(state()['ground'][0] - 315) < 1)
    key(ord('W'), 1.4)
    record('V2_OS_building_collision', 'home_building' in state()['contacts'] and state()['ground'][1] > 335)
    key(ord('R'))
    key(ord('A'), 2)
    record('V2_OS_courtyard_wall_collision', 'home_wall' in state()['contacts'])
    key(ord('R'))
    key(0x72)  # F3
    record('V2_OS_homestead_overview', state()['camera_mode'] == 'home')
    capture('v2-home-overview.png')
    key(0x09)
    record('V2_OS_global_overview', state()['camera_mode'] == 'map')
    capture('v2-village-overview.png')
    key(0x70)
    capture('v2-collisions.png')
    key(0x70)
    key(0x09)
    zoom = state()['zoom']
    key(0xBB)
    record('V2_OS_zoom', state()['zoom'] > zoom)
    key(0xBD)
    key(0x71)
    visited = dict(farm=False, animal=False, grand=False, market=False, main_gate=False, production_gate=False)
    deadline = time.monotonic() + 75
    while time.monotonic() < deadline:
        live = state()
        x, y = live['ground']
        for name, point in [('farm', (1120, 340)), ('animal', (1100, 655)), ('grand', (1615, 545)), ('market', (2270, 1075)), ('main_gate', (615, 815)), ('production_gate', (825, 535))]:
            if abs(x - point[0]) < 50 and abs(y - point[1]) < 50:
                visited[name] = True
        if live['message'] == 'V2 完整往返演示完成' and not live['demo_running']:
            break
        time.sleep(.1)
    final = state()
    record('V2_OS_full_production_village_round_trip', all(visited.values()) and final['message'] == 'V2 完整往返演示完成', visited=visited, distance_px=final['distance'], final_ground=final['ground'])
    key(ord('R'))
    back_ok = all(go_to_ground(point) for point in [(165, 390), (165, 170), (315, 170)])
    record('V2_OS_roof_visibility_after_real_walk', back_ok and state()['ghosted'], final_ground=state()['ground'])
    capture('v2-roof-visibility.png')
    key(ord('R'))
    log = OUT / 'latest-run.log'
    shutil.copyfile(log, OUT / 'window-run.log')
    record('V2_GUI_log_no_errors', 'ERROR:' not in log.read_text(encoding='utf-8'))
    if not all(c['passed'] for c in checks):
        raise RuntimeError('A V2 window check failed; see earlier checks')
    # Only the own temporary V2 instance is restarted for DEFAULT entry verification.
    close_owned_v2()
    launch(False)
    default_ready = False
    for _ in range(15):
        try:
            key(ord('R'))
            screenshot = capture('v2-launcher-default.png')
            default_ready = True
            break
        except RuntimeError:
            time.sleep(.3)
    record('V2_default_double_click_entry', default_ready and len(windows()) == 1, entry=str(BASE / 'launch.cmd'), pid=TARGET['pid'])
    record('V1_windows_not_touched', v1_before == windows(False), before=v1_before, after=windows(False))
except Exception as error:
    record('V2_window_test_exception', False, error=str(error))
finally:
    hashes = {str(p.relative_to(BASE)).replace('\\', '/'): hashlib.sha256(p.read_bytes()).hexdigest() for p in [BASE / 'launch.cmd', BASE / 'tools/run.ps1', BASE / 'scripts/main.gd', BASE / 'scripts/layout.gd']}
    result = dict(prototype='V2', passed=all(c['passed'] for c in checks), checks=checks, source_sha256=hashes, method='Actual launch.cmd Windows ShellExecute entry, targeted WM_KEYDOWN/UP to verified own V2 PID, runtime telemetry, actual rendered viewport PNG; no V1 input or close messages', final_window=TARGET)
    (OUT / 'window-tests.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    print('V2 WINDOW RESULT ' + str(result['passed']), flush=True)

if '--keep-open' in sys.argv and windows():
    print('Retaining test session; final V2 window stays open. No more input is sent.', flush=True)
    own_pid = TARGET['pid']
    while any(item['pid'] == own_pid for item in windows()):
        time.sleep(.5)

raise SystemExit(0 if result['passed'] else 1)
