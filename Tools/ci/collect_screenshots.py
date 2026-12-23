#!/usr/bin/env python3
"""Copies xcresulttool's exported attachments to <out>/<attachment name>.png.
Usage: python3 Tools/ci/collect_screenshots.py <export dir> <out dir>"""
import json, pathlib, shutil, sys

source, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
count = 0
for test in json.loads((source / "manifest.json").read_text()):
    for attachment in test.get("attachments", []):
        name = attachment["suggestedHumanReadableName"].split("_")[0].split(".")[0]
        shutil.copy(source / attachment["exportedFileName"], out / f"{name}.png")
        count += 1
if not count:
    sys.exit(f"No attachments in {source}")
print(f"{count} screenshots -> {out}")
