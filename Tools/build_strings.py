#!/usr/bin/env python3
"""Builds Resources/Localizable.xcstrings and Resources/InfoPlist.xcstrings from Tools/i18n/.
Translations are marked "needs_review": they work in the app but still await a native reviewer."""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "i18n"))
from strings import STRINGS, INFO_PLIST, APP_LANGUAGES  # noqa: E402
from phrases import SOURCE, PHRASES  # noqa: E402

data = {lang: json.loads((ROOT / "i18n" / f"{lang}.json").read_text(encoding="utf-8")) for lang in APP_LANGUAGES}
unit = lambda value, state="needs_review": {"stringUnit": {"state": state, "value": value}}


def catalog(strings):
    return json.dumps({"sourceLanguage": "en", "strings": strings, "version": "1.0"},
                      ensure_ascii=False, indent=2, sort_keys=True) + "\n"


ui = {key: {"comment": note, "extractionState": "manual",
            "localizations": {lang: unit(data[lang]["strings"][key]) for lang in APP_LANGUAGES}}
      for key, note in STRINGS.items()}
plist = {key: {"comment": note, "extractionState": "manual",
               "localizations": {"en": unit(english, "translated"),
                                 **{lang: unit(data[lang]["infoPlist"][key]) for lang in APP_LANGUAGES}}}
         for key, (english, note) in INFO_PLIST.items()}

out = ROOT.parent / "Resources"
(out / "Localizable.xcstrings").write_text(catalog(ui), encoding="utf-8")
(out / "InfoPlist.xcstrings").write_text(catalog(plist), encoding="utf-8")
quote = lambda t: '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'
for lang in APP_LANGUAGES:
    assert len(PHRASES[lang]) == len(SOURCE) and all("${applicationName}" in p for p in PHRASES[lang]), lang
    folder = out / f"{lang}.lproj"
    folder.mkdir(exist_ok=True)
    (folder / "AppShortcuts.strings").write_text(
        "".join(f"{quote(en)} = {quote(local)};\n" for en, local in zip(SOURCE, PHRASES[lang])), encoding="utf-8")

print(f"wrote {len(ui)} strings and {len(plist)} Info.plist strings in {len(APP_LANGUAGES)} languages")
