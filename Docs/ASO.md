# App Store listing: how to use it, and how to grow it

## What is here

| Path | What it is |
| --- | --- |
| `aso_metadata/<locale>/` | Name, subtitle, keywords, promotional text, description, release notes for 26 store languages (fastlane `deliver` layout) |
| `Design/store/copy/<locale>.json` | The six screenshot captions per language |
| `Design/store/screenshots*/<locale>/` | The screenshot panorama, 6.9" (1320x2868) and 6.3" (1206x2622) |
| `Design/store/sheets/`, `search/` | Contact sheets and a preview of the search result |
| `Design/store/preview/` | The app preview video (the English set here was captured from the app) |
| `Tools/aso/competitors.md` | What competes in each storefront (snapshot 22 December 2026) |

Check any change before uploading:

```bash
python3 -I Tools/check_aso.py
```

The translations are **drafts**. Have a native speaker read the listing of any market you care about.

## Upload

**By hand** (works anywhere): App Store Connect > your app > each language: paste name and subtitle (App
Information), then description, keywords, promotional text (the version page), and drag in the screenshots.
Add a language with the language menu at the top; new languages copy screenshots from the primary language,
but the description and keywords must be entered.

**With fastlane** (2.234 or later, for the newest store languages). Put the API key from
[RELEASE.md](RELEASE.md) in a private `key.json` (`{"key_id": "…", "issuer_id": "…", "key": "-----BEGIN
PRIVATE KEY-----\n…"}`, never committed), then:

```bash
fastlane deliver --api_key_path key.json --metadata_path aso_metadata --screenshots_path Design/store/screenshots --skip_binary_upload
```

Don't upload the `screenshots-draft` folder: those are stand-ins drawn before real captures exist.

## Screenshots

1. Run the **Store screenshots** workflow (languages such as `en-US de-DE ja`).
2. Download the artifact: `screenshots/<locale>/01…06` are final, made from the real app.
3. Upload both sizes: 6.9" (`*_6.9.png`) and 6.3" (`*_6.3.png`). App Store Connect scales the rest.
4. Apple Watch needs at least one screenshot: upload a `captures/<locale>/watch.png` (416x496).
5. The six images are one panorama: keep the order, the pulse line and the stickers continue across them.

**App preview video** (optional): the same workflow records it from the running app (886x1920, 15–30 s,
with a silent stereo track). Apple only allows real screen captures; previews autoplay muted in search.

**Search result:** without a preview video, the first one to three screenshots show in search results, so
panels 1–3 explain the app on their own: what it is, what to fill in, why travellers want it.

## How the words were chosen

- Apple ranks on name, subtitle, keywords and category, plus downloads, ratings and engagement. The
  description is not searched on the App Store (it does matter for web search and conversion).
- Name carries the most weight, then subtitle, then keywords. Never repeat a word across them.
- Keywords: up to 100 characters, commas, no spaces, no plurals of words already used, no other apps' names,
  no trademarks (MedicAlert, ROAD iD, Smart911, Red Cross…), no prices.
  [Apple's reference page](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)
  says the field holds 100 **bytes**, which is much less in Japanese, Chinese, Korean, Arabic, Hebrew and Hindi.
  If App Store Connect refuses a list, `python3 -I Tools/check_aso.py` prints a shorter one to paste.
- The niche is young (mostly new free apps with few ratings), so local-language terms are often open: German
  `Notfallpass`, French `fiche médicale`, Japanese `緊急カード`, Arabic and Hindi almost untouched.
- Check the name in App Store Connect early: no app is called exactly "Emergency Card" today, but only App
  Store Connect can confirm it is free.

## Before you submit the listing

- **Medical ID wording.** Several names and keywords use Apple's local term for Medical ID, because that is what
  people search for. App Review may object; the fallback is the plain app name.
- **Turkish name.** A local app is called "Acil Kartım", close to "Acil Kart". Check it in App Store Connect.
- **China mainland.** [Some apps need an ICP filing number](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
  to be sold there. Check before selecting China, or leave it out.
- **Data.** The listings promote local emergency numbers and generic medicine names, which are unreviewed drafts
  until the checks in `Docs/data-review/` are done.
- **Native readers.** The listings were written and reviewed by AI; a native speaker should still read them.
- **The search preview** in `Design/store/search/` shows a price on the button; it is a mock-up, not a screenshot
  to upload.

## After launch

- **Ratings:** the app asks with Apple's own prompt after a successful save, at most once per version, and
  Settings has a review link (set `appID`). Reply to reviews.
- **Product page optimisation** (App Store Connect > Product Page Optimization): test up to three versions of
  the icon, screenshots or preview against the current page, for up to 90 days. First test: caption 1.
- **Custom product pages** (up to 70): one for travellers (lead with the emergency-numbers panel), one for
  parents (the family cards), one for allergy communities. Use their links in posts and ads.
- **Updates:** change keywords with each release based on what App Store Connect > Analytics shows people
  searched for. Keywords can only change with a new version; promotional text can change any time.
- **Paid ads** (Apple Ads) on your own name and `Notfallkarte`-style terms are cheap in thin markets; watch
  cost per install against what a sale earns in that tier.

## Price

$3.99 once, with lower local tiers (about $2.49 and $0.99): see [PRICING.md](PRICING.md). Apple's Small
Business Program (15% commission) leaves about $3.39 of a $3.99 sale before tax. In the US, one direct
competitor seen on 22 December 2026 charged $0.99 and another $4.99, so watch the download rate. Families can
share a paid app (Family Sharing) if you turn it on.

## Audit with the app-store-aso method, 28 December 2026

**Snapshot.** One job: show a stranger your allergies, blood type and who to call without unlocking. Paid once.
Single-purpose, not live yet, so no ranks to protect. Category: Medical, with Travel second.

**Changed.** Australian keywords no longer repeat the UK ones (both show in Australia). US keywords gained
"diabetic". English descriptions mention the step-by-step setup and the card turning over. Added Russian and
Vietnamese listings: native title and text, English hidden keywords, because the US store also reads them.
Apple may push back on that; delete the two folders if it does.

**Custom product pages:** skipped. One purpose and no traffic yet. **Events and purchases:** none.
**Review request:** already asks after a successful save; add the App Store ID first.

**Do this next (App Store Connect)**
1. Apps > + > New App: paid, primary category Medical, secondary Travel.
2. App Information: add each language, then paste name and subtitle.
3. Version page: paste keywords, description and promotional text per language.
4. Version page > Previews and Screenshots: upload `Design/store/screenshots/`.
5. Pricing and Availability: set the three price tiers in [PRICING.md](PRICING.md).

**Not checked.** No keyword has a popularity or difficulty score (`unscored`; no tool export). Terms were not
searched in each storefront. No native speaker has read any listing, including the new Russian and
Vietnamese. "Medical ID" is Apple's name for a Health feature and may be challenged. No trademark search.
Type these into the App Store to see who ranks: emergency card, medical id, ICE, allergy card, lock screen
medical id, Notfallpass, fiche médicale, ficha médica, 緊急カード, 急救卡.
