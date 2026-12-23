#!/usr/bin/env python3
"""Writes Docs/translator-review/<lang>.csv: every translated string next to its English source, medical
terms first, for a native medical translator to check. Run: python3 -I Tools/make_review_sheets.py"""
import csv, json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "Tools/i18n"))
sys.path.insert(0, str(ROOT / "Tools"))
from strings import STRINGS, INFO_PLIST, APP_LANGUAGES  # noqa: E402
from check_i18n import term_ids                          # noqa: E402

glossary = json.loads((ROOT / "Packages/EmergencyCore/Sources/EmergencyCore/Resources/medical_glossary.json")
                      .read_text(encoding="utf-8"))
out = ROOT / "Docs/translator-review"
out.mkdir(parents=True, exist_ok=True)
allergies, conditions = term_ids()

for lang in APP_LANGUAGES:
    data = json.loads((ROOT / f"Tools/i18n/{lang}.json").read_text(encoding="utf-8"))
    column = "no" if lang == "nb" else lang
    rows = [("allergy", key, english, data["allergies"][key]) for key, english in allergies.items()]
    rows += [("condition", key, english, data["conditions"][key]) for key, english in conditions.items()]
    rows += [("card header", key, values["en"], values[column]) for key, values in glossary["ui"].items()]
    rows += [("card phrase", key, values["en"], values[column]) for key, values in glossary["phrases"].items()]
    rows += [("permission prompt", key, english, data["infoPlist"][key]) for key, (english, _) in INFO_PLIST.items()]
    rows += [(f"interface ({note})", "", key, data["strings"][key]) for key, note in STRINGS.items()]
    with (out / f"{lang}.csv").open("w", encoding="utf-8-sig", newline="") as handle:   # BOM so Excel reads UTF-8
        writer = csv.writer(handle)
        writer.writerow(["section", "id", "English", f"translation ({lang})", "correct? (y/n)", "correction / comment"])
        writer.writerows([*row, "", ""] for row in rows)
print(f"wrote {len(APP_LANGUAGES)} review sheets to {out.relative_to(ROOT)}")
