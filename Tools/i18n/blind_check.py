#!/usr/bin/env python3
"""Blind back-translation check of the translated allergy and condition names.

  python3 -I Tools/i18n/blind_check.py prepare <dir>       writes <dir>/<lang>.json: shuffled local names, no ids
  python3 -I Tools/i18n/blind_check.py score <dir>         reads <dir>/<lang>.answers.json {"<number>": "<english>"}

A reviewer who has not seen the source must map every local name back to the right English entry. A miss
means the translation is wrong or ambiguous."""
import json, pathlib, random, sys

ROOT = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT.parent))
from strings import APP_LANGUAGES  # noqa: E402
from check_i18n import term_ids    # noqa: E402


def entries(lang):
    data = json.loads((ROOT / f"{lang}.json").read_text(encoding="utf-8"))
    pairs = []
    for section, english in zip(("allergies", "conditions"), term_ids()):
        pairs += [(section, key, english[key], data[section][key]) for key in english]
    random.Random(f"blind-{lang}").shuffle(pairs)
    return pairs


def prepare(folder):
    allergies, conditions = term_ids()
    for lang in APP_LANGUAGES:
        payload = {"language": lang,
                   "english_options": {"allergies": sorted(allergies.values()), "conditions": sorted(conditions.values())},
                   "local_names": [{"n": n, "section": s, "name": local} for n, (s, _, _, local) in enumerate(entries(lang), 1)]}
        (folder / f"{lang}.json").write_text(json.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"prepared {len(APP_LANGUAGES)} languages in {folder}")


def score(folder):
    wrong = 0
    for lang in APP_LANGUAGES:
        path = folder / f"{lang}.answers.json"
        if not path.exists():
            print(f"{lang}: no answers")
            wrong += 1
            continue
        answers = json.loads(path.read_text(encoding="utf-8"))
        for n, (section, key, english, local) in enumerate(entries(lang), 1):
            got = str(answers.get(str(n), "")).strip()
            if got.casefold() != english.casefold():
                wrong += 1
                print(f"{lang}: {section}.{key}: '{local}' was read as '{got}', expected '{english}'")
    print(f"{wrong} mismatches")


if __name__ == "__main__":
    command, folder = sys.argv[1], pathlib.Path(sys.argv[2])
    folder.mkdir(parents=True, exist_ok=True)
    {"prepare": prepare, "score": score}[command](folder)
