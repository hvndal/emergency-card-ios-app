# Releasing Emergency Card

Everything below can be done from Windows or any computer: GitHub's Macs build the app.

## Only you can do these (Apple account)

1. **Apple Developer Program** (99 USD a year). Apple asks health-data apps to come from a legal
   entity (guideline 5.1.1(ix)). An individual account may be accepted for an on-device card, but a
   rejection on this point is possible.
2. **Paid Apps Agreement**: App Store Connect > Business > Agreements. Add your tax form and bank
   account. Status must read *Active* before a paid app can go on sale.
3. **Digital Services Act**: Business > Agreements > Compliance. A paid app usually means you are a
   *trader*. Your address, phone and email are then shown on EU product pages, and verification takes
   documents, so start early.
4. **Small Business Program** (15% instead of 30% commission): enroll after the agreement is active.
5. **App record**: Apps > + > New App. Bundle ID `com.mander.emergencycard`. Note the numeric Apple ID.
6. **Price**: Pricing and Availability > base country United States, **$0.99**. Apple sets the local
   equivalent in the other 174 storefronts.
7. **Privacy**: App Privacy > *No, we do not collect data*. Publish `Docs/privacy-policy.md` at a public
   address and paste it as the Privacy Policy URL. You also need a **Support URL** with contact details.
8. **Age rating**: answer the questionnaire. The app stores the user's own details and gives no diagnosis
   or treatment advice, so *Medical or Treatment Information: None* is defensible. App Review may
   disagree; *Infrequent* gives 13+.
9. **Category**: Medical (or Health & Fitness). Both require the **Regulated Medical Device** answer under
   App Compliance: this app is not a device.

## Fill in the app's own details

In `Views/ReviewControls.swift`, set `appID` (step 5), `privacyURL` and `supportURL` (step 7).

## Signing (once)

1. App Store Connect > Users and Access > Integrations > App Store Connect API: create a **Team key**
   with the **Admin** role and download the `.p8` file (only possible once).
2. In the GitHub repository: Settings > Secrets and variables > Actions, add:
   - `ASC_KEY_ID`, `ASC_ISSUER_ID` (shown next to the key)
   - `ASC_KEY_P8` (the whole text of the `.p8` file)
   - `APPLE_TEAM_ID` (Membership page of the developer account)
3. Recommended: GitHub's Macs start empty, so every upload would create a new development certificate
   until Apple's limit is reached. To reuse one, make it once and add two more secrets. On Windows with
   OpenSSL (it comes with Git for Windows, in *Git Bash*):

   ```bash
   openssl req -new -newkey rsa:2048 -nodes -keyout dev.key -out dev.csr -subj "/CN=Emergency Card dev"
   ```

   Upload `dev.csr` at developer.apple.com > Certificates > + > *Apple Development*, download
   `development.cer`, then:

   ```bash
   openssl x509 -inform DER -in development.cer -out dev.pem
   ```

   ```bash
   openssl pkcs12 -export -legacy -inkey dev.key -in dev.pem -out dev.p12
   ```

   ```bash
   base64 -w0 dev.p12 > dev.p12.txt
   ```

   Secrets: `DEV_CERT_P12_BASE64` (contents of `dev.p12.txt`) and `DEV_CERT_PASSWORD` (the password you
   typed). Keep these files private; never commit them.

If signing fails on a capability, register the identifiers by hand at developer.apple.com >
Identifiers: `com.mander.emergencycard` (App Groups, HealthKit, NFC Tag Reading),
`com.mander.emergencycard.widgets`, `com.mander.emergencycard.watchkitapp` and
`com.mander.emergencycard.watchkitapp.widgets` (App Groups), all in group `group.com.mander.emergencycard`.

## Build, screenshot, upload

In the repository's **Actions** tab:

- **CI** runs on every push: core tests then the iOS build and tests, and separately the translation and
  listing checks.
- **Store screenshots** (run by hand): pick languages, e.g. `en-US de-DE ja`. Download the
  `app-store-screenshots` artifact: final images from the real app, plus the preview video.
- **TestFlight** (run by hand): signs and uploads a build. Then test on a real iPhone.

These standard Mac runners are free while the repository is public. If you make it private, macOS minutes
count against your plan and cost money; each language takes a few minutes of screenshot time.

## Test on a real iPhone before submitting

These cannot be checked in a simulator:

- [ ] Write an NFC tag (NTAG216) and read it with another phone. The app uses the `TAG` entitlement;
      confirm reading and writing work.
- [ ] Fill in the blood type from Apple Health.
- [ ] Scan a medicine label with the camera.
- [ ] Draft a note translation (Apple's Translate doesn't run in the simulator).
- [ ] Widgets and Control Center button on the locked phone; Watch app and complications.
- [ ] Set the exported wallpaper and check nothing is covered by the clock or notifications.

## Before the listing claims translations

The second-language card is hidden in release builds until a translator signs a language off (add it to
`reviewedLanguages` in `Tools/build_glossary.py`). Only then mention it in the description or screenshots.
The description sentence to add then is in `Docs/aso-second-language.md`.

## Submitting

Upload metadata and screenshots (see [ASO.md](ASO.md)), choose the build, write *Notes for Review*
(how to add a card, that everything works offline, that medical data never leaves the phone), and submit.
