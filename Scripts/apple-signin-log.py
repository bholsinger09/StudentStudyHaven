#!/usr/bin/env python3
"""Read recent simulator sign-in signals without emitting raw log messages."""
import argparse
import json
import re
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--minutes", type=int, choices=range(1, 61), default=10, metavar="1-60")
args = parser.parse_args()
processes = ["akd", "Preferences", "StudentStudyHaven", "AuthenticationServicesAgent", "AppleIDSetupUIService"]
predicate = " OR ".join(f'process == "{name}"' for name in processes)
signals = re.compile(
    r"(?:AKAuthentication(?:Server)?Error|AuthorizationError|NSURLErrorDomain|"
    r"NSCocoaErrorDomain|NSOSStatusErrorDomain|ACErrorDomain|kCFErrorDomainCFNetwork) Code=-?\d+"
    r"|\bstatus(?: code)?[:= ]+[2453]\d\d\b|failed to parse|unknown tag html|text/html"
    r"|verification failed|timed out|network connection was lost|too many requests",
    re.I,
)
devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "booted", "-j"]))["devices"]
for runtime, sims in devices.items():
    if ".iOS-" not in runtime:
        continue
    for sim in sims:
        print(runtime.split(".")[-1], sim["udid"][:8])
        cmd = ["xcrun", "simctl", "spawn", sim["udid"], "log", "show", "--last",
               f"{args.minutes}m", "--style", "ndjson", "--predicate", predicate]
        seen = set()
        with subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True) as proc:
            for line in proc.stdout:
                try:
                    entry = json.loads(line)
                except ValueError:
                    continue
                name = entry.get("processImagePath", "").split("/")[-1]
                if name not in processes:
                    continue
                for signal in signals.findall(entry.get("eventMessage", "")):
                    row = (entry["timestamp"][11:19], name, signal)
                    if row not in seen:
                        print(*row)
                        seen.add(row)
        if proc.returncode:
            raise SystemExit(proc.returncode)
        if not seen:
            print("No matching events in this interval.")
