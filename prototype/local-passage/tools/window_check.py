"""Windows-only proof against THIS prototype's PID; never closes other windows.

Run after launching with `-- --telemetry`. Uses Python standard library only.
Sends directed Windows keyboard messages and saves actual rendered viewport PNGs.
"""
import ctypes
from ctypes import wintypes
import json
from pathlib import Path
import time
import shutil

BASE = Path(__file__).resolve().parent.parent
OUT = BASE / "evidence"
TARGET_PID = int(json.loads((OUT / "ui-state.json").read_text(encoding="utf-8"))["pid"])
USER = ctypes.windll.user32
USER.SetProcessDPIAware()
USER.GetForegroundWindow.restype = wintypes.HWND
USER.GetClientRect.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.RECT)]
USER.ClientToScreen.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.POINT)]
USER.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
USER.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
checks = []
windows = []


@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def find_window(hwnd, _):
    process_id = wintypes.DWORD()
    USER.GetWindowThreadProcessId(hwnd, ctypes.byref(process_id))
    if process_id.value == TARGET_PID and USER.IsWindowVisible(hwnd):
        windows.append(hwnd)
    return True


USER.EnumWindows(find_window, 0)
if not windows:
    raise RuntimeError(f"No visible window for own prototype PID {TARGET_PID}")
HWND = windows[0]


def state():
    for _ in range(10):
        try:
            return json.loads((OUT / "ui-state.json").read_text(encoding="utf-8"))
        except (OSError, ValueError):
            time.sleep(0.04)
    raise RuntimeError("Cannot read live scene telemetry")


def check(label, passed, **details):
    checks.append(dict(test=label, passed=bool(passed), details=details))
    print(("PASS " if passed else "FAIL ") + label, details, flush=True)


def key(vk, duration=0.10):
    # Directed OS messages cannot type into an unrelated foreground application.
    process_id = wintypes.DWORD()
    USER.GetWindowThreadProcessId(HWND, ctypes.byref(process_id))
    if process_id.value != TARGET_PID:
        raise RuntimeError("Own prototype PID no longer owns target window")
    scan = USER.MapVirtualKeyW(vk, 0)
    if not USER.PostMessageW(HWND, 0x100, vk, 1 | (scan << 16)):
        raise RuntimeError("Windows denied targeted keydown message")
    try:
        time.sleep(duration)
    finally:
        USER.PostMessageW(HWND, 0x101, vk, 1 | (scan << 16) | (3 << 30))
    time.sleep(0.3)


def capture(name):
    before = {p: p.stat().st_mtime_ns for p in OUT.glob("runtime-*.png")}
    key(0x7B)
    deadline = time.monotonic() + 4
    while time.monotonic() < deadline:
        for image_path in OUT.glob("runtime-*.png"):
            if image_path.stat().st_mtime_ns > before.get(image_path, 0):
                shutil.copyfile(image_path, OUT / name)
                print("CAPTURE actual rendered viewport " + name, flush=True)
                return
        time.sleep(0.05)
    raise RuntimeError("Godot did not save actual viewport screenshot")


try:
    check("native_window_visible", USER.IsWindowVisible(HWND), pid=TARGET_PID, size=state()["window_size"])
    key(ord("R"))
    if state()["overview"]:
        key(0x09)
    capture("window-home.png")
    start = state()
    key(ord("D"), 0.5)
    moved = state()
    check("OS_D_key_moves_actor", moved["position"][0] - start["position"][0] > 45, moved_px=moved["distance"])
    if moved["position"][0] - start["position"][0] <= 45:
        raise RuntimeError("Desktop input did not reach own Godot window; later keyboard checks were not executed")
    key(ord("R"))
    reset = state()
    check("OS_R_key_resets", reset["distance"] < 1 and abs(reset["ground"][0] - 315) < 1 and abs(reset["ground"][1] - 390) < 1)
    key(ord("W"), 1.1)
    blocked = state()
    key(ord("W"), 0.5)
    blocked_again = state()
    # Vertical screen input can slide along the diagonal facade; it must not enter.
    check("OS_W_hits_home_building", "home_building" in blocked_again["contacts"] and blocked_again["ground"][1] > 335, state=blocked_again)
    key(ord("R"))
    key(ord("A"), 1.8)
    key(ord("A"), 0.5)
    wall = state()
    check("OS_A_hits_yard_wall", "home_wall" in wall["contacts"], state=wall)
    key(ord("R"))
    key(0x09)  # Tab
    check("OS_Tab_overview", state()["overview"])
    capture("window-overview.png")
    key(0x70)  # F1
    capture("window-collisions.png")
    key(0x70)
    key(0x09)
    old_zoom = state()["zoom"]
    key(0xBB)  # OEM plus/equals
    check("OS_plus_zoom", state()["zoom"] > old_zoom)
    key(0xBD)
    key(0x71)  # F2
    visited = dict(grand=False, market=False, home_gate=False, grand_gate=False)
    deadline = time.monotonic() + 40
    while time.monotonic() < deadline:
        live = state()
        x, y = live["ground"]
        visited["grand"] |= abs(x - 890) < 35 and abs(y - 345) < 35
        visited["market"] |= abs(x - 1390) < 35 and abs(y - 710) < 35
        visited["home_gate"] |= abs(x - 395) < 25 and abs(y - 550) < 25
        visited["grand_gate"] |= abs(x - 885) < 25 and abs(y - 440) < 25
        if live["message"] == "演示往返完成" and not live["demo_running"]:
            break
        time.sleep(0.1)
    final = state()
    check("OS_F2_rendered_round_trip", all(visited.values()) and final["message"] == "演示往返完成", visited=visited, distance_px=final["distance"], final_ground=final["ground"])
    key(0x7B)  # F12 actual engine viewport snapshot
    capture("window-returned.png")
    key(ord("R"))
except Exception as error:
    check("window_test_exception", False, error=str(error))
finally:
    result = dict(passed=all(c["passed"] for c in checks), checks=checks, method="Windows PostMessage WM_KEYDOWN/UP to exact own prototype PID + live scene telemetry + actual rendered viewport PNG; earlier foreground keyboard/capture also manually inspected")
    (OUT / "window-tests.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print("RESULT", result["passed"], flush=True)

raise SystemExit(0 if result["passed"] else 1)
