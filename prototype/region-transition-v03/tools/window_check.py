"""V3 held-input checks; only the separately marked test window receives input."""
import ctypes
from ctypes import wintypes
import hashlib
import json
import math
from pathlib import Path
import sys
import time

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / 'evidence'
MARK = 'V3 持键复核测试'
U = ctypes.WinDLL('user32', use_last_error=True)
S = ctypes.WinDLL('shell32', use_last_error=True)
U.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
U.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
U.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
S.ShellExecuteW.argtypes = [wintypes.HWND, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.LPCWSTR, ctypes.c_int]
S.ShellExecuteW.restype = wintypes.HINSTANCE
TARGET = None
checks = []


def title(hwnd):
    text = ctypes.create_unicode_buffer(512)
    U.GetWindowTextW(hwnd, text, len(text))
    return text.value


def windows(older=False):
    found = []
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _):
        text = title(hwnd)
        match = any(p in text for p in ['局部通行灰盒', 'V2 家园空间候选', 'V3 庭院↔村庄切换']) if older else MARK in text
        if match and U.IsWindowVisible(hwnd):
            pid = wintypes.DWORD()
            U.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
            found.append(dict(hwnd=hwnd, pid=pid.value, title=text))
        return True
    U.EnumWindows(callback, 0)
    return found


def record(name, okay, **details):
    checks.append(dict(test=name, passed=bool(okay), details=details))
    print(('PASS ' if okay else 'FAIL ') + name, json.dumps(details, ensure_ascii=True), flush=True)


def set_key(vk, down):
    pid = wintypes.DWORD()
    U.GetWindowThreadProcessId(TARGET['hwnd'], ctypes.byref(pid))
    if pid.value != TARGET['pid'] or MARK not in title(TARGET['hwnd']):
        raise RuntimeError('Own marked PID/title changed; no input sent')
    scan = U.MapVirtualKeyW(vk, 0)
    params = 1 | (scan << 16) | (0 if down else 3 << 30)
    if not U.PostMessageW(TARGET['hwnd'], 0x100 if down else 0x101, vk, params):
        raise RuntimeError('Windows denied directed input to own test window')


def key(vk, duration=.07):
    set_key(vk, True)
    try:
        time.sleep(duration)
    finally:
        set_key(vk, False)
    time.sleep(.22)


def state():
    for _ in range(12):
        try:
            data = json.loads((OUT / 'ui-state-window-test.json').read_text(encoding='utf-8'))
            if data['pid'] != TARGET['pid']:
                raise RuntimeError('Telemetry belongs to another process')
            return data
        except (OSError, ValueError):
            time.sleep(.03)
    raise RuntimeError('Test telemetry unavailable')


def ready(timeout=5):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        current = state()
        if current['phase'] == 'idle' and not current['locked']:
            return True
        time.sleep(.03)
    return False


def launch():
    global TARGET
    if windows():
        raise RuntimeError('A marked test instance already exists; left untouched')
    started = time.time_ns()
    answer = S.ShellExecuteW(None, 'open', str(BASE / 'launch.cmd'), '-Telemetry -WindowTest', str(BASE), 1)
    if not answer or answer <= 32:
        raise RuntimeError('Actual launch.cmd entry failed')
    deadline = time.monotonic() + 35
    while time.monotonic() < deadline:
        current = windows()
        if len(current) == 1:
            TARGET = current[0]
            try:
                if (OUT / 'ui-state-window-test.json').stat().st_mtime_ns >= started and state()['pid'] == TARGET['pid'] and ready(1):
                    return
            except (OSError, RuntimeError):
                pass
        elif len(current) > 1:
            raise RuntimeError('Multiple marked test windows')
        time.sleep(.12)
    raise RuntimeError('Marked scene did not finish loading')


def go(point):
    goal = point[0] - .26 * point[1], .18 * point[0] + .72 * point[1]
    for _ in range(90):
        current = state()
        if current['phase'] != 'idle' or current['locked']:
            raise RuntimeError('Unexpected transition on safe local path')
        dx, dy = goal[0] - current['position'][0], goal[1] - current['position'][1]
        if math.hypot(dx, dy) < 6:
            return
        if abs(dx) >= abs(dy):
            key(ord('D') if dx > 0 else ord('A'), max(.025, min(.22, abs(dx) / 155)))
        else:
            key(ord('S') if dy > 0 else ord('W'), max(.025, min(.22, abs(dy) / 155)))
    raise RuntimeError('Native input did not reach local waypoint')


def cross(label, diagonal=False):
    before = state()
    destination = 'village' if before['region'] == 'courtyard' else 'courtyard'
    keys = [ord('S')] if destination == 'village' else [ord('W')]
    axis = [0.0, 1.0] if destination == 'village' else [0.0, -1.0]
    if diagonal:
        keys.append(ord('A') if destination == 'village' else ord('D'))
        axis = [-2**-.5, 2**-.5] if destination == 'village' else [2**-.5, -2**-.5]
    expected = [209.0, 306.0] if destination == 'village' else [423.9, 639.9]
    approach = (300, 350) if destination == 'village' else (615, 735)
    landed = None
    safe = True
    for vk in keys:
        set_key(vk, True)
    try:
        deadline = time.monotonic() + 9
        while time.monotonic() < deadline:
            current = state()
            if current['count'] > before['count'] + 1:
                raise RuntimeError('Automatic repeated transition detected')
            if current['region'] == destination and current['count'] == before['count'] + 1:
                landed = current
                break
            time.sleep(.02)
        if not landed:
            raise RuntimeError('No destination arrival')
        assert ready()
        deadline = time.monotonic() + .6
        while time.monotonic() < deadline:
            current = state()
            safe &= current['count'] == before['count'] + 1 and current['region'] == destination and not current['locked'] and current['phase'] == 'idle'
            time.sleep(.04)
        current = state()
        continued = sum((current['position'][i] - expected[i]) * axis[i] for i in (0, 1))
        okay = safe and math.dist(current['raw_input'], axis) < .01 and continued > 55 and landed['arrival_free'] and math.dist(landed['position'], expected) < 32 and 140 < current['screen'][1] < 690
        record(label, okay, to=destination, count=current['count'], continued_while_still_held_px=round(continued, 1), no_auto_bounce=safe, raw_input=current['raw_input'], arrival_free=landed['arrival_free'], camera=current['screen'])
        if not okay:
            raise RuntimeError('Held-key continuation failed')
    finally:
        for vk in reversed(keys):
            set_key(vk, False)
    time.sleep(.2)
    go(approach)


def quick_reverse():
    before = state()['count']
    set_key(ord('S'), True)
    reverse_held = False
    seen = []
    village_motion = 0.0
    try:
        deadline = time.monotonic() + 4
        while time.monotonic() < deadline and state()['phase'] != 'fade_out':
            time.sleep(.02)
        if state()['phase'] != 'fade_out':
            raise RuntimeError('No fade-out observed for rapid turn')
        set_key(ord('W'), True)
        reverse_held = True
        set_key(ord('S'), False)
        deadline = time.monotonic() + 9
        while time.monotonic() < deadline:
            current = state()
            if current['region'] not in seen:
                seen.append(current['region'])
            if current['region'] == 'village' and current['phase'] == 'idle':
                village_motion = max(village_motion, math.dist(current['position'], [209, 306]))
            if current['count'] == before + 2 and current['region'] == 'courtyard' and current['phase'] == 'idle':
                break
            time.sleep(.02)
        time.sleep(.5)
        current = state()
        okay = current['count'] == before + 2 and not current['locked'] and current['region'] == 'courtyard' and 'village' in seen and village_motion > 35 and math.dist(current['position'], [423.9, 639.9]) > 45
        record('native_immediate_turn_during_fade_without_all_keys_up', okay, count_added=current['count'] - before, seen_regions=seen, walked_back_to_portal_px=round(village_motion, 1))
        if not okay:
            raise RuntimeError('Rapid turn failed')
    finally:
        set_key(ord('S'), False)
        if reverse_held:
            set_key(ord('W'), False)
    time.sleep(.2)
    go((615, 735))


def reset_in_fade():
    before = state()['count']
    set_key(ord('S'), True)
    try:
        deadline = time.monotonic() + 4
        while time.monotonic() < deadline and state()['phase'] != 'fade_out':
            time.sleep(.02)
        if state()['phase'] != 'fade_out':
            raise RuntimeError('No fade-out observed before reset')
        key(ord('R'))
        assert ready()
        time.sleep(.45)
        current = state()
        moved = math.dist(current['position'], [213.6, 337.5])
        okay = current['region'] == 'courtyard' and current['count'] == before and not current['locked'] and current['raw_input'][1] > .9 and moved > 55 and current['arrival_free']
        record('native_R_cancels_fade_and_held_direction_continues', okay, count=current['count'], continued_after_reset_px=round(moved, 1))
        if not okay:
            raise RuntimeError('Reset with held direction failed')
    finally:
        set_key(ord('S'), False)
    time.sleep(.2)
    go((315, 390))


older_before = windows(True)
result = {}
try:
    launch()
    record('dedicated_window_actual_launch_entry', MARK in title(TARGET['hwnd']) and state()['region'] == 'courtyard', pid=TARGET['pid'])
    key(ord('D'), .4)
    record('native_movement', state()['ground'][0] > 350)
    key(ord('R'))
    assert ready()
    record('native_R_reset', abs(state()['ground'][0] - 315) < 1)
    key(ord('W'), 1.4)
    record('native_home_building_collision', 'home_building' in state()['contacts'])
    key(ord('R'))
    assert ready()
    key(ord('A'), 2)
    record('native_courtyard_wall_collision', 'home_wall' in state()['contacts'])
    key(ord('R'))
    assert ready()
    key(0x09)
    record('native_overview', state()['overview'])
    key(0x09)
    zoom = state()['zoom']
    key(0xBB)
    record('native_zoom', state()['zoom'] > zoom)
    key(0xBD)
    for point in [(340, 480), (510, 635), (615, 735)]:
        go(point)
    cross('native_S_held_across_exit_keeps_moving')
    cross('native_W_held_across_return_keeps_moving')
    record('native_return_near_gate', math.dist(state()['ground'], [615, 735]) < 9)
    for i in range(4):
        cross('native_repeated_held_crossing_%d' % i)
    quick_reverse()
    cross('native_diagonal_exit_without_release', diagonal=True)
    cross('native_diagonal_return_without_release', diagonal=True)
    before = state()['count']
    time.sleep(.4)
    current = state()
    record('native_stopped_arrival_rearmed_movement_free', current['armed'] and not current['locked'] and current['count'] == before)
    go((600, 650))
    record('native_leave_arrival_normally', state()['phase'] == 'idle' and not state()['locked'])
    go((615, 735))
    reset_in_fade()
    for point in [(340, 480), (510, 635), (615, 735)]:
        go(point)
    cross('native_switch_again_after_reset')
    cross('native_return_again_after_reset')
    key(ord('R'))
    assert ready()
    log = (OUT / 'window-continuous-run.log').read_text(encoding='utf-8')
    record('window_log_no_errors', 'ERROR:' not in log)
    record('input_scope_only_marked_window', MARK in title(TARGET['hwnd']), older_before=older_before, older_after=windows(True))
except Exception as error:
    record('GUI_exception', False, error=str(error))
finally:
    paths = ['launch.cmd', 'tools/run.ps1', 'scripts/main.gd', 'scripts/actor.gd', 'tools/window_check.py']
    hashes = {p: hashlib.sha256((BASE / p).read_bytes()).hexdigest() for p in paths}
    result = dict(prototype='V3 continuous held input', passed=all(c['passed'] for c in checks), checks=checks, source_sha256=hashes, test_window=TARGET, older_windows_before=older_before, older_windows_after=windows(True), method='Actual launch.cmd -Telemetry -WindowTest, native directed input only to marked PID, keys remain down through continued-movement assertions, no coordinate injection or any window-close messages')
    (OUT / 'window-tests.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    print('CONTINUOUS INPUT GUI RESULT', result['passed'], flush=True)

if '--keep-open' in sys.argv and TARGET and windows():
    print('Marked window retained, no further input; original acceptance window untouched.', flush=True)
    while any(w['pid'] == TARGET['pid'] for w in windows()):
        time.sleep(.5)

raise SystemExit(0 if result['passed'] else 1)
