"""Small, isolated Godot checks. No desktop control, artifact upload, or game install."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time


ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "prototype/farm-day-calendar-icons-v11"
VERSION = "4.7.2.stable.official.ed1daf0bf"
CI_FILES = {".github/workflows/godot-ci.yml", ".github/scripts/godot_ci.py"}


def eligible(path):
    if path in CI_FILES:
        return True
    prefix = "prototype/farm-day-calendar-icons-v11/"
    if not path.startswith(prefix):
        return False
    parts = Path(path).parts
    return not any(p in {".godot", ".local-data", "__pycache__"} for p in parts) and not path.endswith((".md", ".log", ".uid", ".import"))


def summary(text):
    destination = os.environ.get("GITHUB_STEP_SUMMARY")
    if destination:
        with open(destination, "a", encoding="utf-8") as handle:
            handle.write(text + "\n")


def plan():
    event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))
    pr = event["pull_request"]
    head = pr["head"]["sha"]
    assert subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip() == head
    before = event.get("before") if event.get("action") == "synchronize" else None
    base = before or subprocess.check_output(["git", "merge-base", pr["base"]["sha"], head], cwd=ROOT, text=True).strip()
    # A force-updated branch may no longer contain the old tip. Fail safely
    # to the PR-wide comparison rather than skipping an unknown code change.
    exists = subprocess.run(["git", "cat-file", "-e", base + "^{commit}"], cwd=ROOT, capture_output=True).returncode == 0
    if not exists:
        base = subprocess.check_output(["git", "merge-base", pr["base"]["sha"], head], cwd=ROOT, text=True).strip()
    changed = subprocess.check_output(["git", "diff", "--name-only", "-z", base, head], cwd=ROOT).decode("utf-8").rstrip("\0").split("\0")
    run = any(eligible(p) for p in changed if p)
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as handle:
        handle.write("run=" + str(run).lower() + "\n")
    print(json.dumps({"head": head, "relevant_change": run, "changed_file_count": len([p for p in changed if p])}))
    summary("## Godot core checks\n\nCommit: `" + head + "`\n\n" + ("Relevant change: run the small core set once." if run else "Documentation-only update: skipped Godot download and tests."))


def run(binary):
    binary = Path(binary).resolve(strict=True)
    head = os.environ["BP_CI_HEAD"]
    assert subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip() == head
    actual = subprocess.check_output([str(binary), "--version"], text=True).strip()
    if actual != VERSION:
        raise RuntimeError("Godot version mismatch: " + actual + "; expected " + VERSION)
    storage = Path(os.environ["RUNNER_TEMP"]) / ("brush-plow-core-" + head)
    evidence = PROJECT / ".local-data/evidence"
    evidence.mkdir(parents=True, exist_ok=True)
    phases = [
        ("import", ["--editor", "--import", "--quit"], False),
        ("parse-main", ["--check-only", "--script", "res://scripts/main.gd"], False),
        ("calendar", ["--fixed-fps", "60", "--script", "res://tests/test_calendar.gd"], True),
        ("models-save", ["--fixed-fps", "60", "--script", "res://tests/test_models.gd"], True),
    ]
    summary("\nEngine: `" + actual + "`\n\n| Phase | Exit | Seconds | Checks |\n|---|---:|---:|---|")
    for name, arguments, expects_report in phases:
        profile = storage / name
        env = os.environ.copy()
        for key, child in [("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache"), ("APPDATA", "Roaming"), ("LOCALAPPDATA", "Local"), ("TMPDIR", "temp"), ("TEMP", "temp"), ("TMP", "temp")]:
            directory = profile / child
            directory.mkdir(parents=True, exist_ok=True)
            env[key] = str(directory)
        env.update(BP_V09_PROFILE_ROOT=str(profile), BP_V09_PROFILE="ci-" + name)
        command = [str(binary), "--headless", "--audio-driver", "Dummy", "--path", str(PROJECT), "--log-file", str(profile / "engine.log")] + arguments
        started = time.monotonic()
        completed = subprocess.run(command, cwd=PROJECT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120)
        elapsed = round(time.monotonic() - started, 2)
        (profile / "stdout.log").write_text(completed.stdout, encoding="utf-8")
        reports = []
        for line in completed.stdout.splitlines():
            _, separator, payload = line.partition("=")
            if separator and payload.startswith("{"):
                try:
                    value = json.loads(payload)
                except json.JSONDecodeError:
                    continue
                if "count" in value and "failures" in value:
                    reports.append(value)
        report_ok = not expects_report or bool(reports) and all(x["count"] > 0 and x["failures"] == 0 for x in reports)
        parse_error = any(s in completed.stdout for s in ["SCRIPT ERROR:", "Parse Error:"])
        resource_error = not expects_report and "ERROR:" in completed.stdout
        check_text = ", ".join(str(x["count"]) + "/" + str(x["count"]) for x in reports) or "—"
        ok = completed.returncode == 0 and report_ok and not parse_error and not resource_error
        print(json.dumps({"phase": name, "exit": completed.returncode, "seconds": elapsed, "passed": ok, "reports": [{"count": x["count"], "failures": x["failures"]} for x in reports]}))
        summary("| " + name + " | " + str(completed.returncode) + " | " + str(elapsed) + " | " + check_text + (" |" if ok else " (FAIL) |"))
        if not ok:
            print("\n".join(completed.stdout.splitlines()[-45:]))
            raise RuntimeError("Failed phase: " + name + "; subsequent phases were not run")
    summary("\nPassed for this exact head commit. This Linux headless result does not cover native Windows input, DPI/fullscreen, long stability, or subjective art/audio. No user saves or CI artifacts were uploaded.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["plan", "run"])
    parser.add_argument("--godot")
    args = parser.parse_args()
    try:
        if args.mode == "plan":
            plan()
        elif not args.godot:
            parser.error("run requires --godot")
        else:
            run(args.godot)
    except (AssertionError, OSError, RuntimeError, subprocess.SubprocessError) as error:
        print("CI failed: " + str(error), file=sys.stderr)
        sys.exit(1)
