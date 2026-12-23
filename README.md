# Emergency Card

An offline iPhone emergency card: allergies, blood type and who to call, readable on the locked screen.
Paid up front, everything included. No backend, accounts, analytics or ads.

iPhone app (iOS 18+), widgets and a Control, Apple Watch app and complications. Swift 6, SwiftUI, SwiftData.

## Build (on a Mac)

```bash
brew install xcodegen
```

```bash
xcodegen generate && open EmergencyCard.xcodeproj
```

No Mac? The GitHub Actions workflows build, test, screenshot and upload from GitHub's Macs:
see [Docs/RELEASE.md](Docs/RELEASE.md).

## Tests

Core logic (also runs on Linux with a Swift 6 toolchain):

```bash
swift test --package-path Packages/EmergencyCore
```

## Languages

The app is in English plus 20 languages. Interface translations and medical terms are **drafts** until a
native speaker checks them. Sources are in `Tools/i18n/`; after editing, run:

```bash
python3 -I Tools/check_i18n.py && python3 -I Tools/build_strings.py && python3 -I Tools/build_glossary.py
```

A second language is only offered on the card in release builds once a medical translator has signed it off
(`reviewedLanguages` in `Tools/build_glossary.py`). Translator review sheets are in
`Docs/translator-review/`.

## Store listing

- `aso_metadata/<locale>/` names, keywords and descriptions (fastlane `deliver` layout), checked by
  `python3 -I Tools/check_aso.py`.
- `Tools/store/render.js` lays out the screenshot panorama. See [Docs/ASO.md](Docs/ASO.md).

## Datasets

```bash
python3 -I Tools/build_inn.py && python3 -I Tools/build_numbers.py && python3 -I Tools/build_glossary.py
```

All datasets are **draft / `unreviewed`**. They must be checked by a pharmacist (medicine names), against
official national sources (emergency numbers) and by native medical translators (glossary).

## Layout

- `Packages/EmergencyCore` pure-Swift logic and JSON datasets, unit-tested
- `App/ DesignSystem/ Models/ Services/ Views/ Shaders/ Resources/` the iPhone app
- `Shared/ Widgets/ WatchApp/ WatchWidgets/` widgets, Control and Apple Watch
- `UITests/` screenshot and preview capture
- `Tools/` data, translation, art and store generators
