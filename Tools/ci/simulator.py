#!/usr/bin/env python3
"""Prints the UDID of an available simulator whose whole name matches the pattern, on its newest runtime.
Usage: python3 Tools/ci/simulator.py "iPhone 18 Pro Max"
       python3 Tools/ci/simulator.py "Apple Watch (Series \\d+ \\(46mm\\)|Ultra.*)" watchOS"""
import json, re, subprocess, sys

name = sys.argv[1]
platform = sys.argv[2] if len(sys.argv) > 2 else "iOS"
listing = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))["devices"]
found = []
for runtime, devices in listing.items():
    match = re.search(rf"{platform}-(\d+)-(\d+)", runtime)
    if not match:
        continue
    version = tuple(int(part) for part in match.groups())
    found += [(version, d["udid"]) for d in devices if re.fullmatch(name, d["name"]) or d["name"] == name]
if not found:
    names = sorted({d["name"] for devices in listing.values() for d in devices})
    sys.exit(f"No {platform} simulator named {name!r}. Available: {', '.join(names)}")
print(max(found)[1])
