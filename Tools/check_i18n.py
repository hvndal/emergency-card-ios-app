#!/usr/bin/env python3
"""Checks Tools/i18n/<lang>.json: every string present, placeholders intact, medical terms complete.
Run: python3 -I Tools/check_i18n.py [lang ...]   (no arguments: every app language)"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "i18n"))
sys.path.insert(0, str(ROOT))
from strings import STRINGS, INFO_PLIST, APP_LANGUAGES  # noqa: E402

SPEC = re.compile(r"%(\d+\$)?(@|lld)")


def specifiers(text):
    found = SPEC.findall(text)
    positional = sorted(int(p[:-1]) for p, _ in found if p)
    return sorted(kind for _, kind in found), positional


def term_ids():
    source = (ROOT / "build_glossary.py").read_text(encoding="utf-8")
    allergies = source.split("ALLERGIES = {")[1].split("\n}")[0]
    conditions = source.split("CONDITIONS = {")[1].split("\n}")[0]
    pairs = lambda block: dict(re.findall(r'"([a-z0-9_]+)": "([^"]+)"', block))
    return pairs(allergies), pairs(conditions)


def check(lang):
    path = ROOT / "i18n" / f"{lang}.json"
    if not path.exists():
        return [f"{lang}: file missing"]
    data = json.loads(path.read_text(encoding="utf-8"))
    problems = []
    strings = data.get("strings", {})
    for key in STRINGS:
        value = strings.get(key, "")
        if not value.strip():
            problems.append(f"missing string: {key!r}")
            continue
        want_kinds, _ = specifiers(key)
        got_kinds, positional = specifiers(value)
        if want_kinds != got_kinds:
            problems.append(f"placeholders differ: {key!r} -> {value!r}")
        elif positional and positional != list(range(1, len(want_kinds) + 1)):
            problems.append(f"bad positional numbers: {key!r} -> {value!r}")
    problems += [f"unknown string: {k!r}" for k in strings if k not in STRINGS]
    for key in INFO_PLIST:
        if not data.get("infoPlist", {}).get(key, "").strip():
            problems.append(f"missing infoPlist: {key}")
    allergies, conditions = term_ids()
    for section, ids in (("allergies", allergies), ("conditions", conditions)):
        got = data.get(section, {})
        problems += [f"missing {section}: {i}" for i in ids if not got.get(i, "").strip()]
        problems += [f"unknown {section}: {i}" for i in got if i not in ids]
    return [f"{lang}: {p}" for p in problems]


if __name__ == "__main__":
    langs = sys.argv[1:] or APP_LANGUAGES
    all_problems = [p for lang in langs for p in check(lang)]
    print("\n".join(all_problems[:60]) if all_problems else f"OK: {', '.join(langs)}")
    sys.exit(1 if all_problems else 0)
