#!/usr/bin/env python3
"""Cuts static weights from the OFL variable fonts so the app can ask for them by PostScript name.

Source: a checkout of github.com/google/fonts (ofl/fraunces, ofl/hankengrotesk).
Run: python3 -I Tools/build_fonts.py <path-to-google-fonts>
"""
import shutil, sys, pathlib
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

src = pathlib.Path(sys.argv[1])
out = pathlib.Path(__file__).resolve().parent.parent / "Resources/Fonts"
out.mkdir(parents=True, exist_ok=True)

CUTS = [
    ("ofl/fraunces/Fraunces[SOFT,WONK,opsz,wght].ttf", "Fraunces", "SemiBold", {"wght": 600, "opsz": 48, "SOFT": 50, "WONK": 0}),
    ("ofl/fraunces/Fraunces[SOFT,WONK,opsz,wght].ttf", "Fraunces", "Bold", {"wght": 700, "opsz": 72, "SOFT": 50, "WONK": 0}),
    ("ofl/hankengrotesk/HankenGrotesk[wght].ttf", "HankenGrotesk", "Regular", {"wght": 400}),
    ("ofl/hankengrotesk/HankenGrotesk[wght].ttf", "HankenGrotesk", "Medium", {"wght": 500}),
    ("ofl/hankengrotesk/HankenGrotesk[wght].ttf", "HankenGrotesk", "SemiBold", {"wght": 600}),
    ("ofl/hankengrotesk/HankenGrotesk[wght].ttf", "HankenGrotesk", "Bold", {"wght": 700}),
]

for rel, family, style, axes in CUTS:
    font = instancer.instantiateVariableFont(TTFont(src / rel), axes)
    weight = axes["wght"]
    font["OS/2"].usWeightClass = weight
    ps = f"{family}-{style}"
    name = font["name"]
    for rec in list(name.names):
        if rec.nameID in (1, 2, 3, 4, 6, 16, 17, 21, 22, 25):
            name.removeNames(nameID=rec.nameID)
    for plat, enc, lang in ((3, 1, 0x409), (1, 0, 0)):
        for nid, value in ((1, family if style in ("Regular", "Bold") else f"{family} {style}"),
                           (2, style if style in ("Regular", "Bold") else "Regular"),
                           (3, f"{ps};1.0"), (4, f"{family} {style}"), (6, ps), (16, family), (17, style)):
            name.setName(value, nid, plat, enc, lang)
    for tag in ("STAT",):
        if tag in font:
            del font[tag]
    font.save(out / f"{ps}.ttf")
    print("wrote", ps)

shutil.copy(src / "ofl/fraunces/OFL.txt", out / "OFL-Fraunces.txt")
shutil.copy(src / "ofl/hankengrotesk/OFL.txt", out / "OFL-HankenGrotesk.txt")
