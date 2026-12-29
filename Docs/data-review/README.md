# Data check of 23 December 2026

An automated check against web sources, not a sign-off. Before release, a person still has to confirm the
numbers against national sources (`emergency-numbers.csv`) and a pharmacist the medicine names.

**To get this done:** send [`../review-pack/medicines-pharmacist-review.xlsx`](../review-pack) to a
pharmacist and `emergency-numbers-review.xlsx` to whoever checks the numbers. Each file starts with its own
instructions. Keep the filled copies out of this public repository (they carry names), then apply the changes to
`Tools/build_inn.py` and `Tools/build_numbers.py`. Rebuild the files with `python3 Tools/make_review_pack.py`.

The `changed_23_dec_2026` column marks the corrections made in this check.

## Official pages, 26 December 2026

AI research found each priority-1 country's own page (`official-sources.json`; the numbers spreadsheet shows
it beside the app's numbers). A person still has to open the links. **Changed in the app on 26 December from
these pages; check these first:**

| Country | Before | Now |
| --- | --- | --- |
| Zambia | ambulance 991, police 999 | ambulance 992, police 991 |
| Morocco | ambulance 150, police 190, fire 150 | ambulance 15, police 19, fire 15 (undoes a wrong 23 December correction) |
| Kenya | ambulance 999 | ambulance 922 |
| Angola | 112 (ambulance), 113, 115 | 111 for everything; its call centres are only reported in five provinces |
| Maldives | ambulance 102 | ambulance 100 |
| Laos | ambulance 1195 | no ambulance number (1195 reportedly stopped in 2024) |
| Argentina (27 December) | police 101 | police 911 |
| Armenia (27 December) | police 102, fire 101 | police and fire 112 |
| Algeria, Iraq, Lebanon (27 December) | not in the app | added from their own pages; see the notes in the spreadsheet |
| Botswana (27 December) | no general number | general 112, mobile networks only |

**Deliberately not changed**, because the page's number covers less than the app's: India (112 covers ambulance),
Colombia (123), Uruguay (911 takes ambulance and fire calls), Uganda (fire stays 999) and Saudi Arabia (911 only in
four regions). Pakistan's fire 16 is kept, though the telecom regulator reports failed test calls on one network.

## The other 77 countries, 29 December 2026

Each was looked up on its own pages; 64 matched the app. **Changed:** Belize fire 990; El Salvador ambulance
132, fire 913; Fiji ambulance 910; Malaysia general 999. **Removed:** Bolivia's ambulance number (none
confirmed nationally) and the general 112 for Serbia, Tanzania and El Salvador's 911. **Kept although a page
differs**, because it covers as much or more: Bangladesh fire 999, Spain 112, Macao 999, Panama 911.

## Not settled for emergency numbers

Notes from the 23 December check. Where the table above differs, the table is newer.

- AR ambulance 107: argentina.gob.ar describes 107 SAME as covering Buenos Aires City and localities in Buenos Aires Province. gov.uk lists 107 for the country. Nationwide coverage is not confirmed.
- CO fire 123: the regulator (CRC) confirms 123 as the national single emergency number. gov.uk lists 119 for fire, and 123 rollout in small municipalities is not confirmed.
- UA, BY, RU ambulance/police/fire: checked against UK travel advice (RU page lists only 112). No national official page could be opened for 103/102/101 in BY or RU.
- BY general 112: supported by non-official Belarusian sources (operating since 2013, answered by the emergencies ministry). The official page could not be loaded.
- BR and CL: checked against UK travel advice only. National official pages were blocked or unreadable.
- SE, US, CA: the official URL comes from search result text because the direct page fetch was refused or not attempted.
- NO: helsedirektoratet names 110, 112 and 113 together without saying which is which. The police site confirms 112 is police.
- Source caveat: except for UY, PY and TT, the 'official' source is a foreign government's travel advice (UK or Canada), not the country's own authority. Do not treat those rows as nationally verified.
- PK: not corrected. Canada lists police 15, medical 115 / 1122, fire 16; the UK lists 1122 for ambulance and fire. 115 (Edhi, an NGO) and 16 are not shown to be wrong. Consider showing 1122 as well for ambulance. No national government source was confirmed.
- UY: 911 left as is (it routes to SAME 105 and the fire service). Canada lists direct numbers: medical 105, fire 104.
- PY: the current operating status of lines 141 and 132 was not confirmed after the reported outages.
- IN: police 100 and fire 101 left unchanged; they are being folded into 112. 112.gov.in and the Indian parliament pages could not be opened directly.
- DO: the UK warns that 911 does not cover the whole country (tourist police +1 809 200 3500 outside Santo Domingo).
- PE: 911 was only in a trial phase in parts of Lima, per news reports, so 106/105/116 stay and general remains empty.
- SA general (none in the table): 911 is the unified number only in Riyadh, Makkah, Madinah and Eastern Province per November 2026 reporting; UK advice lists 911, and 112 for phones without a Saudi SIM. Neither was confirmed as nationwide, so no change proposed. 997/999/998 stand (my.gov.sa was seen only through search excerpts; direct fetch returned 403).
- TH general (none in the table): UK travel advice lists 191 as ambulance/fire/police and the Thai government portal labels it 'Emergency Report', but it is the police line. Human decision needed; 1669/191/199 confirmed.
- VN general (none in the table): 112 was designated in September 2025 for incidents, disasters and requests for assistance, linked with 113/114/115. Not clearly an all-services replacement, so no change proposed.
- LK fire (table has 110): the telecom regulator lists 110 as Emergency and Rescue Services, but UK advice says 111. No change proposed.
- ID fire (table has 113): UK advice says 112; 113 was seen only on local government and media pages. No change proposed.
- AZ: the Ministry of Emergency Situations page returned an error; values match UK advice (101/102/103).
- KH, VN: no official national page found for the specific service numbers.
- AE: values match, but the u.ae page was read only through search excerpts (direct fetch returned 404). UK advice, fetched directly, agrees.
- IR, EG, UG, TN, BH, KW: values match, confirmed mainly through foreign government travel advice and not a national primary page fetched directly.
- SN: police 17 and fire 18 match French and UK advice. The ambulance number (1515 vs 15) and the scope of the new 112 need a primary Senegalese check.
- CM: no telecom regulator or ministry numbering page was found. Sources conflict on fire and ambulance (UK advice differs from Canada and Cameroonian state media).
- GH: the table matches the NCA plan (191, 192, 193, 112). An undated report that the three-digit service codes were replaced by 112 was not verified.
- ZA: police, ambulance and 112 match. Fire 10177 rests on UK advice. Municipal fire numbers also exist, such as 107 in Cape Town.
- A few government pages could not be fetched (403, 404, 503 or timeout).
