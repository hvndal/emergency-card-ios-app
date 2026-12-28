#!/usr/bin/env python3
"""Checks aso_metadata/<locale>/ (fastlane deliver layout) and Design/store/copy/<locale>.json
against App Store Connect limits and App Review rules 2.3.x. Exit 1 on any error.
Usage: python3 -I Tools/check_aso.py [locale ...]"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
META = ROOT / "aso_metadata"
COPY = ROOT / "Design/store/copy"

# App Store locale -> app interface language
LOCALES = {
    "en-US": "en", "en-GB": "en", "en-AU": "en", "en-CA": "en", "de-DE": "de", "fr-FR": "fr", "fr-CA": "fr",
    "es-ES": "es", "es-MX": "es", "it": "it", "pt-BR": "pt-BR", "pt-PT": "pt-PT", "nl-NL": "nl", "pl": "pl",
    "tr": "tr", "ja": "ja", "ko": "ko", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant", "da": "da", "no": "nb",
    "sv": "sv", "fi": "fi", "ar-SA": "ar", "he": "he", "hi": "hi",
    # The US store also reads these. The app has no Russian or Vietnamese, and the descriptions say so.
    "ru": "en", "vi": "en",
}
TEXT_ONLY = {"ru", "vi"}   # App Store Connect copies the English screenshots
LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "promotional_text": 170, "description": 4000,
          "release_notes": 4000}
PANELS = 6
# Guideline 2.3.7: no prices or deals in names, subtitles, keywords or screenshot text.
PRICE = re.compile(r"(\$|€|£|¥|₹|₩|₺|\bfree\b|\bgratis\b|\bkostenlos\b|\bgratuit|\bgratuito|\bsale\b|\bdiscount|"
                   r"無料|免费|免費|무료|مجان|חינם|मुफ़्त|मुफ्त)", re.IGNORECASE)
TRADEMARKS = ["apple", "iphone", "ipad", "ios", "watchos", "siri", "medicalert", "android", "google"]


def words(text):
    return [w for w in re.split(r"[\s,;:|·\-–—/&+.()!?'’\"“”「」『』（）、。：！？]+", text.casefold()) if w]


def check_listing(locale):
    folder = META / locale
    errors, warnings = [], []
    if not folder.is_dir():
        return [f"{locale}: missing folder aso_metadata/{locale}"], []
    text = {}
    for field, limit in LIMITS.items():
        path = folder / f"{field}.txt"
        value = path.read_text(encoding="utf-8").strip() if path.exists() else ""
        text[field] = value
        if not value:
            errors.append(f"{field} is empty")
        if len(value) > limit:
            errors.append(f"{field} is {len(value)} characters (max {limit})")
    if len(text["name"]) < 2:
        errors.append("name needs at least 2 characters")
    for field in ("name", "subtitle", "keywords"):
        if PRICE.search(text[field]):
            errors.append(f"{field} mentions price or 'free' ({PRICE.search(text[field]).group()})")
    keywords = text["keywords"]
    terms = [t for t in keywords.split(",")]
    if keywords:
        if re.search(r",\s|\s,", keywords):
            errors.append("keywords: no spaces around commas")
        if "，" in keywords or "、" in keywords:
            errors.append("keywords: use ASCII commas")
        if any(not t.strip() for t in terms):
            errors.append("keywords: empty term")
        lowered = [t.strip().casefold() for t in terms]
        for term in sorted({t for t in lowered if lowered.count(t) > 1}):
            errors.append(f"keywords: duplicate '{term}'")
        for term in lowered:
            if term + "s" in lowered:
                warnings.append(f"keywords: '{term}' and its plural")
        used = set(words(text["name"])) | set(words(text["subtitle"]))
        for term in lowered:
            if term in used:
                errors.append(f"keywords: '{term}' is already in the name or subtitle")
        for mark in TRADEMARKS:
            if mark in words(keywords):
                errors.append(f"keywords: trademark '{mark}'")
        if len(keywords.encode()) > 100:
            # Apple's reference page says 100 bytes; its other pages say 100 characters. Offer a safe version.
            fit, used = [], 0
            for term in terms:
                size = len(term.encode()) + (1 if fit else 0)
                if used + size <= 100:
                    fit.append(term)
                    used += size
            warnings.append(f"keywords: {len(keywords.encode())} bytes; if App Store Connect refuses them, "
                            f"paste: {','.join(fit)}")
    title_words = words(text["name"]) + words(text["subtitle"])
    for w in sorted({w for w in title_words if title_words.count(w) > 1 and len(w) > 2}):
        warnings.append(f"name/subtitle repeat '{w}'")
    if locale.startswith("zh"):
        for field, value in text.items():
            if re.search(r"(?<![A-Za-z])AI(?![A-Za-z])", value):
                errors.append(f"{field}: 'AI' must not appear in Chinese listings")
    if "medicalert" in " ".join(text.values()).casefold():
        errors.append("mentions the MedicAlert trademark")
    return [f"{locale}: {e}" for e in errors], [f"{locale}: {w}" for w in warnings]


def check_copy(locale):
    path = COPY / f"{locale}.json"
    if not path.exists():
        return [f"{locale}: missing Design/store/copy/{locale}.json"]
    data = json.loads(path.read_text(encoding="utf-8"))
    errors = []
    panels = data.get("panels", [])
    if len(panels) != PANELS:
        errors.append(f"copy: {len(panels)} panels (need {PANELS})")
    for i, panel in enumerate(panels, 1):
        for field, limit in (("headline", 40), ("sub", 90)):
            value = panel.get(field, "").strip()
            if not value:
                errors.append(f"copy panel {i}: empty {field}")
            if len(value) > limit:
                errors.append(f"copy panel {i}: {field} is {len(value)} characters (max {limit})")
            if PRICE.search(value):
                errors.append(f"copy panel {i}: price or 'free' in {field}")
    return [f"{locale}: {e}" for e in errors]


def main():
    wanted = sys.argv[1:] or list(LOCALES)
    errors, warnings = [], []
    for locale in wanted:
        e, w = check_listing(locale)
        if locale not in TEXT_ONLY:
            errors += e + check_copy(locale)
        warnings += w
    english = {l: (META / l / "keywords.txt").read_text(encoding="utf-8").strip()
               for l in wanted if l.startswith("en-") and (META / l / "keywords.txt").exists()}
    for a in english:
        for b in english:
            if a < b and english[a] == english[b]:
                errors.append(f"{a} and {b} have identical keywords; English variants should differ")
    for w in warnings:
        print("warning:", w)
    for e in errors:
        print("error:", e)
    print(f"{len(wanted)} locales: {len(errors)} errors, {len(warnings)} warnings")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
