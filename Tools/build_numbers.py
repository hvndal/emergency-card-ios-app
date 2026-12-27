#!/usr/bin/env python3
"""Builds emergency_numbers.json. Run: python3 Tools/build_numbers.py

Only numbers I am confident about are filled; anything else is left out rather than guessed.
reviewStatus stays "unreviewed" until each row is checked against an official source
(national government / health ministry / ITU / EENA) and `verifiedOn` is stamped.
Row: CODE|Country|ambulance|police|fire|general   ("-" = none/unknown)
"""
import json, sys, pathlib

RAW = """
AT|Austria|144|133|122|112
BE|Belgium|112|101|112|112
BG|Bulgaria|150|166|160|112
HR|Croatia|194|192|193|112
CY|Cyprus|112|112|112|112
CZ|Czechia|155|158|150|112
DK|Denmark|112|112|112|112
EE|Estonia|112|112|112|112
FI|Finland|112|112|112|112
FR|France|15|17|18|112
DE|Germany|112|110|112|112
GR|Greece|166|100|199|112
HU|Hungary|104|107|105|112
IE|Ireland|999|999|999|112
IT|Italy|118|113|115|112
LV|Latvia|113|110|112|112
LT|Lithuania|112|112|112|112
LU|Luxembourg|112|113|112|112
MT|Malta|112|112|112|112
NL|Netherlands|112|112|112|112
PL|Poland|999|997|998|112
PT|Portugal|112|112|112|112
RO|Romania|112|112|112|112
SK|Slovakia|155|158|150|112
SI|Slovenia|112|113|112|112
ES|Spain|112|112|112|112
SE|Sweden|112|112|112|112
GB|United Kingdom|999|999|999|112
NO|Norway|113|112|110|-
IS|Iceland|112|112|112|112
CH|Switzerland|144|117|118|112
LI|Liechtenstein|144|117|118|112
RU|Russia|103|102|101|112
UA|Ukraine|103|102|101|112
BY|Belarus|103|102|101|112
RS|Serbia|194|192|193|112
BA|Bosnia and Herzegovina|124|122|123|-
ME|Montenegro|124|122|123|112
MK|North Macedonia|194|192|193|112
AL|Albania|127|129|128|112
MD|Moldova|112|112|112|112
TR|Turkey|112|112|112|112
US|United States|911|911|911|911
CA|Canada|911|911|911|911
MX|Mexico|911|911|911|911
PR|Puerto Rico|911|911|911|911
BR|Brazil|192|190|193|-
AR|Argentina|107|911|100|911
CL|Chile|131|133|132|-
CO|Colombia|123|123|123|123
PE|Peru|106|105|116|-
EC|Ecuador|911|911|911|911
UY|Uruguay|911|911|911|911
PY|Paraguay|141|911|132|911
BO|Bolivia|118|110|119|-
VE|Venezuela|911|911|911|911
CR|Costa Rica|911|911|911|911
PA|Panama|911|911|911|911
DO|Dominican Republic|911|911|911|911
HN|Honduras|911|911|911|911
SV|El Salvador|911|911|911|911
BZ|Belize|911|911|911|911
JM|Jamaica|110|119|110|-
CU|Cuba|104|106|105|-
BS|Bahamas|919|919|919|911
TT|Trinidad and Tobago|811|999|990|-
JP|Japan|119|110|119|-
KR|South Korea|119|112|119|-
CN|China|120|110|119|-
HK|Hong Kong|999|999|999|999
MO|Macao|999|999|999|999
TW|Taiwan|119|110|119|-
IN|India|112|100|101|112
PK|Pakistan|115|15|16|-
BD|Bangladesh|999|999|999|999
LK|Sri Lanka|1990|119|110|-
NP|Nepal|102|100|101|-
MV|Maldives|100|119|118|911
TH|Thailand|1669|191|199|-
VN|Vietnam|115|113|114|-
KH|Cambodia|119|117|118|-
LA|Laos|-|1191|1190|-
MY|Malaysia|999|999|999|112
SG|Singapore|995|999|995|-
ID|Indonesia|119|110|113|112
PH|Philippines|911|911|911|911
BN|Brunei|991|993|995|-
KZ|Kazakhstan|103|102|101|112
KG|Kyrgyzstan|103|102|101|112
UZ|Uzbekistan|103|102|101|112
IL|Israel|101|100|102|-
AE|United Arab Emirates|998|999|997|-
SA|Saudi Arabia|997|999|998|-
QA|Qatar|999|999|999|999
KW|Kuwait|112|112|112|112
BH|Bahrain|999|999|999|999
OM|Oman|9999|9999|9999|9999
JO|Jordan|911|911|911|911
IR|Iran|115|110|125|-
GE|Georgia|112|112|112|112
AM|Armenia|103|112|112|112
AZ|Azerbaijan|103|102|101|112
AU|Australia|000|000|000|000
NZ|New Zealand|111|111|111|111
FJ|Fiji|911|911|910|911
ZA|South Africa|10177|10111|10177|112
EG|Egypt|123|122|180|-
MA|Morocco|15|19|15|-
TN|Tunisia|190|197|198|-
KE|Kenya|922|999|999|112
NG|Nigeria|112|112|112|112
GH|Ghana|193|191|192|112
TZ|Tanzania|115|112|114|112
UG|Uganda|999|999|999|112
RW|Rwanda|912|112|111|112
SN|Senegal|1515|17|18|-
BW|Botswana|997|999|998|112
ZM|Zambia|992|991|993|112
MU|Mauritius|114|999|115|112
CM|Cameroon|119|117|118|-
AO|Angola|111|111|111|111
DZ|Algeria|14|17|14|-
IQ|Iraq|911|104|115|911
LB|Lebanon|140|112|125|-
"""

rows, seen = [], set()
for line in RAW.strip().splitlines():
    code, name, amb, pol, fire, gen = [p.strip() for p in line.split("|")]
    if code in seen:
        sys.exit(f"duplicate {code}")
    seen.add(code)
    v = lambda s: None if s == "-" else s
    r = {"code": code, "name": name, "ambulance": v(amb), "police": v(pol), "fire": v(fire), "general": v(gen)}
    if not any(r[k] for k in ("ambulance", "police", "fire", "general")):
        sys.exit(f"{code}: no numbers")
    rows.append(r)

if len(rows) < 100:
    sys.exit(f"only {len(rows)} countries; need >= 100")

out = {
    "schemaVersion": 1,
    "reviewStatus": "unreviewed",
    "verifiedOn": None,
    "note": "Draft. Verify each row against an official national source before release. Missing = not confident, not 'none'.",
    "countries": sorted(rows, key=lambda r: r["code"]),
}
dest = pathlib.Path(__file__).resolve().parent.parent / "Packages/EmergencyCore/Sources/EmergencyCore/Resources/emergency_numbers.json"
dest.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(f"wrote {len(rows)} countries -> {dest}")
