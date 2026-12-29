#!/usr/bin/env python3
"""Builds the two spreadsheets a person fills in before release, from the data the app ships.

Run: python3 Tools/make_review_pack.py   (needs openpyxl: pip install openpyxl)
Writes Docs/review-pack/medicines-pharmacist-review.xlsx and emergency-numbers-review.xlsx.
Re-running overwrites them, so keep filled-in copies somewhere else.
"""
import csv, json, pathlib, re, urllib.parse

from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.datavalidation import DataValidation

ROOT = pathlib.Path(__file__).resolve().parent.parent
CORE = ROOT / "Packages/EmergencyCore"
RESOURCES = CORE / "Sources/EmergencyCore/Resources"
OUT = ROOT / "Docs/review-pack"

HEAD = PatternFill("solid", fgColor="333333")
ASK = PatternFill("solid", fgColor="FFF4D6")     # the columns the reviewer fills in
LINE = Border(bottom=Side(style="thin", color="DDDDDD"))
WRAP = Alignment(wrap_text=True, vertical="top")


def table(ws, headers, widths, rows, ask_from, choices=None):
    """A filterable table with a frozen header; columns from `ask_from` on are for the reviewer."""
    ws.append(headers)
    for cell in ws[1]:
        cell.font, cell.fill, cell.alignment = Font(bold=True, color="FFFFFF"), HEAD, WRAP
    for row in rows:
        ws.append(row)
    for i, width in enumerate(widths, 1):
        ws.column_dimensions[get_column_letter(i)].width = width
    for row in ws.iter_rows(min_row=2, max_row=ws.max_row):
        for i, cell in enumerate(row):
            cell.alignment, cell.border = WRAP, LINE
            if i >= ask_from:
                cell.fill = ASK
    ws.freeze_panes = "C2"
    ws.auto_filter.ref = ws.dimensions
    for column, options in (choices or {}).items():
        rule = DataValidation(type="list", formula1=f'"{",".join(options)}"', allow_blank=True)
        ws.add_data_validation(rule)
        letter = get_column_letter(column)
        rule.add(f"{letter}2:{letter}{ws.max_row}")
    ws.page_setup.orientation, ws.page_setup.fitToWidth, ws.page_setup.fitToHeight = "landscape", 1, 0
    ws.sheet_properties.pageSetUpPr.fitToPage = True
    ws.print_title_rows = "1:1"


def instructions(ws, title, paragraphs, sign_off):
    ws.title = "Start here"
    ws.append([title])
    ws["A1"].font = Font(bold=True, size=16)
    for heading, text in paragraphs:
        ws.append([])
        ws.append([heading])
        ws.cell(ws.max_row, 1).font = Font(bold=True)
        for line in text:
            ws.append([line])
            ws.cell(ws.max_row, 1).alignment = WRAP
    ws.append([])
    ws.append(["Sign-off (please fill in)"])
    ws.cell(ws.max_row, 1).font = Font(bold=True)
    for label in sign_off:
        ws.append([label, ""])
        ws.cell(ws.max_row, 2).fill = ASK
        ws.cell(ws.max_row, 2).border = Border(bottom=Side(style="thin"))
    ws.column_dimensions["B"].width = 30
    ws.column_dimensions["A"].width = 95
    ws.page_setup.fitToWidth, ws.page_setup.fitToHeight = 1, 0
    ws.sheet_properties.pageSetUpPr.fitToPage = True


def medicines():
    data = json.loads((RESOURCES / "inn_drugs.json").read_text(encoding="utf-8"))
    swift = (CORE / "Sources/EmergencyCore/INNLookup.swift").read_text(encoding="utf-8")
    tests = (CORE / "Tests/EmergencyCoreTests/INNLookupTests.swift").read_text(encoding="utf-8")

    def words(name):
        body = re.search(name + r"[^=]*=\s*\[(.*?)\]", swift, re.S).group(1)
        return re.findall(r'"([^"]+)"', body)

    block = tests.split("// review-pack examples")[1].split("// end of review-pack examples")[0]
    examples = re.findall(r'\("([^"]*)", "([^"]*)", "([^"]*)"\)', block)
    assert examples, "no examples found in INNLookupTests.swift"

    rows = []
    for e in data["entries"]:
        generic = e["inn"] + (f" ({e['alt']})" if e.get("alt") else "")
        flags, rank = [], 9
        if e.get("variesByMarket"):
            flags.append("different medicine abroad: no generic name added"); rank = min(rank, 1)
        if e.get("ambiguous"):
            flags.append("warns: name can mean different medicines"); rank = min(rank, 2)
        if e.get("controlled"):
            flags.append("warns: restricted in some countries"); rank = min(rank, 3)
        if e.get("combo"):
            flags.append("combination"); rank = min(rank, 4)
        if "insulin" in e["inn"].lower():
            flags.append("insulin"); rank = min(rank, 5)
        rows.append((rank, e["brand"].lower(), [rank if rank < 9 else 6, e["brand"], generic,
                                               "; ".join(flags), "", "", "", "", ""]))
    rows = [r for _, _, r in sorted(rows, key=lambda x: (x[0], x[1]))]

    wb = Workbook()
    instructions(wb.active, "Emergency Card: medicine names, pharmacist review", [
        ("What the app is", [
            "An iPhone app that keeps a person's emergency details on their lock screen and a printed card.",
            "When the person types or scans a brand name, the app adds the generic name next to it, so a medic who",
            "doesn't know the brand can read it. A wrong or incomplete generic name could harm someone.",
        ]),
        ("What we ask", [
            "1. Sheet 'Medicines': for each row, is the generic name right for the brand? Start with priority 1 to 5.",
            "2. Sheet 'How it decides': are the examples right, and is any word missing that should stop a generic name?",
            "If you don't know a brand or a market, answer 'Unsure' rather than guessing.",
        ]),
        ("How to fill it in", [
            "Only the shaded columns. 'Correct?' has a drop-down. Write the right generic name if it is wrong.",
            "The priority column groups rows: 1 different abroad, 2 ambiguous name, 3 restricted, 4 combination,",
            "5 insulin, 6 everything else.",
        ]),
        ("What the data is", [
            f"{len(rows)} brands, a draft that has had an automated web check but no professional review.",
            "The app says it is a draft and tells people to check with a pharmacist or doctor.",
        ]),
    ], ["Name", "Qualification and registration number", "Country you practise in", "Date",
        "Overall comment"])

    ws = wb.create_sheet("Medicines")
    table(ws, ["Priority", "Brand", "Generic name the app adds", "What else the app does",
               "Correct? (Yes / No / Unsure)", "Right generic name, if wrong",
               "Different medicine under this name elsewhere? (which, where)",
               "Restricted when travelling? (where)", "Comment"],
          [9, 26, 40, 34, 16, 28, 30, 24, 40], rows, ask_from=4, choices={5: ["Yes", "No", "Unsure"]})

    ws = wb.create_sheet("How it decides")
    table(ws, ["Typed or on the box", "Other text on the box", "Generic name the app adds",
               "Right? (Yes / No / Unsure)", "Comment"],
          [38, 28, 40, 18, 50],
          [[t, b, g or "none: saved exactly as written", "", ""] for t, b, g in examples],
          ask_from=3, choices={4: ["Yes", "No", "Unsure"]})
    ws.append([])
    ws.append(["A generic name is added only when the text is the brand plus at most one strength, a pack size "
               "or a description. It is also held back when the box shows any of the words or ingredients below."])
    ws.cell(ws.max_row, 1).font = Font(bold=True)
    for label, listed in [("Words", words("otherIngredientWords")), ("Extra ingredients watched for",
                                                                   words("otherActives"))]:
        ws.append([label, ", ".join(listed)])
        ws.cell(ws.max_row, 2).alignment = WRAP
        ws.merge_cells(start_row=ws.max_row, start_column=2, end_row=ws.max_row, end_column=3)
        ws.row_dimensions[ws.max_row].height = 75
    ws.append(["Also watched for: every ingredient name in the Medicines sheet."])
    ws.append(["Missing words or ingredients (especially as printed in your country):", ""])
    ws.cell(ws.max_row, 2).fill = ASK
    ws.merge_cells(start_row=ws.max_row, start_column=2, end_row=ws.max_row, end_column=5)
    ws.row_dimensions[ws.max_row].height = 75
    wb.save(OUT / "medicines-pharmacist-review.xlsx")
    return len(rows), len(examples)


# Sources that are one government's advice about another country.
TRAVEL_ADVICE = {"www.gov.uk": "GB", "travel.gc.ca": "CA", "www.diplomatie.gouv.fr": "FR"}
INTERNATIONAL = {"www.itu.int", "www.transport-community.org"}
NOT_THE_AUTHORITY = {"armenpress.am", "aps.sn", "www.moldpres.md", "www.crtv.cm", "www.kaunas.lt",
                     "www.westerncape.gov.za"}


def compare(app, page):
    """How the numbers on the official page sit against the app's, in words."""
    differs, extra, silent = [], [], []
    for key in ("general", "ambulance", "police", "fire"):
        ours, theirs = app.get(key), page.get(key)
        found = {re.sub(r"\D", "", n) for n in re.findall(r"\d[\d-]*", theirs or "")}
        if ours and theirs and ours not in found:
            differs.append(f"{key}: app {ours}, page {theirs}")
        elif theirs and not ours:
            extra.append(f"{key} {theirs}")
        elif ours and not theirs:
            silent.append(f"{key} {ours}")
    parts = [f"{label}: {'; '.join(items)}" for label, items in
             [("DIFFERS", differs), ("On the page, not in the app", extra), ("Page doesn't say", silent)] if items]
    return "\n".join(parts) or "Same numbers", bool(differs)


def numbers():
    data = json.loads((RESOURCES / "emergency_numbers.json").read_text(encoding="utf-8"))
    with open(ROOT / "Docs/data-review/emergency-numbers.csv", newline="", encoding="utf-8") as f:
        checked = {r["code"]: r for r in csv.DictReader(f)}
    notes = (ROOT / "Docs/data-review/README.md").read_text(encoding="utf-8")
    questions = {}
    for line in notes.splitlines():
        lead = re.match(r"- ((?:[A-Z]{2}(?:, | and )?)+)\b", line)
        if lead:
            for code in re.findall(r"[A-Z]{2}", lead.group(1)):
                questions.setdefault(code, []).append(line[2:])

    official = json.loads((ROOT / "Docs/data-review/official-sources.json").read_text(encoding="utf-8"))
    official = {o["code"]: o for o in official["countries"]}

    def research(code, app):
        """Columns from the official page, and where the row sorts: warnings, then differences, then the rest."""
        o = official.get(code)
        if not o:
            return ["", "", "", "", ""], 3
        verdict, differs = compare(app, o)
        if o.get("warning"):
            verdict = f"LOOK FIRST: {o['warning']}\n{verdict}"
        kind = "" if o["kind"] == "authority" else " (not the authority itself)"
        says = ", ".join(f"{k} {o[k]}" for k in ("general", "ambulance", "police", "fire") if o.get(k))
        return ([verdict, says + kind, o["url"], o["quote"], f"{o['recheck']}\n{o['note']}"],
                0 if o.get("warning") else 1 if differs else 2)

    rows = []
    for c in data["countries"]:
        code, seen = c["code"], checked.get(c["code"], {})
        link = seen.get("source", "")
        host = urllib.parse.urlparse(link).netloc
        if not link:
            kind, rank = "none checked", 1
        elif host in TRAVEL_ADVICE and TRAVEL_ADVICE[host] != code:
            kind, rank = "another government's travel advice", 2
        elif host in INTERNATIONAL:
            kind, rank = "international body", 3
        elif host in NOT_THE_AUTHORITY:
            kind, rank = "local, but not the national authority", 3
        else:
            kind, rank = "official page of the country", 5
        question = "\n".join(questions.get(code, []))
        if question:
            rank = min(rank, 1)
        changed = seen.get("changed_23_dec_2026", "")
        if changed:
            rank = min(rank, 4)
        shown = [c.get(k) or "" for k in ("general", "ambulance", "police", "fire")]
        columns, order = research(code, c)
        if code in official:        # every researched country stays at the top, open question or not
            rank = 1
        rows.append((rank, order, c["name"], [rank, c["name"], code, *shown, columns[0], columns[1], columns[2],
                                              columns[3], question, columns[4], kind, link, changed,
                                              "", "", "", "", "", "", "", ""]))
    for name, code in (("Algeria", "DZ"), ("Iraq", "IQ"), ("Lebanon", "LB")):
        if not any(c["code"] == code for c in data["countries"]):
            columns, order = research(code, {})
            rows.append((1, order, name, [1, name, code, "", "", "", "", columns[0], columns[1], columns[2],
                                          columns[3], "No numbers in the app yet: add them if you can source them.",
                                          columns[4], "not in the app", "", "", "", "", "", "", "", "", "", ""]))
    rows = [r for *_, r in sorted(rows, key=lambda x: x[:3])]

    wb = Workbook()
    instructions(wb.active, "Emergency Card: emergency numbers check", [
        ("What the app is", [
            "An iPhone app that keeps a person's emergency details on their lock screen. It shows the emergency",
            "numbers of the country they are travelling to. A wrong number could cost a life.",
        ]),
        ("What we ask", [
            "For each country, check the numbers against that country's own authority (government, regulator or",
            "emergency service), not a travel site or a list on the web. Record the link and the date.",
            "An empty number means the app shows nothing for that service. 'General' is one number for any emergency.",
        ]),
        ("Order", [
            "Priority 1: open questions from the last check, and countries with no source. Then 2: only another",
            "government's travel advice. 3: not the national authority. 4: changed on 23 December 2026.",
            "5: an official page was found, still to be confirmed.",
        ]),
        ("Help already filled in", [
            "Priority 1 rows have each country's own page, found by AI research on 26 and 29 December 2026, with a quote",
            "and a comparison with the app. Rows marked LOOK FIRST, then DIFFERS, are at the top. Open the link",
            "and confirm it yourself: a page can be old, and the research can be wrong.",
        ]),
        ("What the data is", [
            f"{len(data['countries'])} countries, a draft that has had an automated web check but no sign-off.",
        ]),
    ], ["Name", "Date", "Overall comment"])

    ws = wb.create_sheet("Numbers")
    table(ws, ["Priority", "Country", "Code", "General", "Ambulance", "Police", "Fire",
               "Official page vs the app", "Official page says", "Official page", "Quote from that page",
               "Open question from the earlier check", "Research notes", "Earlier source", "Earlier link",
               "Changed 23 Dec", "Correct? (Yes / No / Unsure)", "Right general", "Right ambulance", "Right police",
               "Right fire", "National source (link)", "Checked on", "Comment"],
          [8, 22, 6, 9, 11, 9, 8, 46, 26, 34, 40, 40, 60, 18, 24, 12, 15, 11, 12, 11, 10, 34, 12, 30],
          rows, ask_from=16, choices={17: ["Yes", "No", "Unsure"]})
    for row in ws.iter_rows(min_row=2):
        for cell in (row[9], row[14]):
            if cell.value:
                cell.hyperlink, cell.style = cell.value, "Hyperlink"
                cell.alignment = WRAP
        if str(row[7].value).startswith("LOOK FIRST"):
            row[7].font = Font(bold=True, color="B3261E")
    wb.save(OUT / "emergency-numbers-review.xlsx")
    return len(rows), sum(1 for r in rows if r[0] == 1)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    brands, examples = medicines()
    countries, first = numbers()
    print(f"medicines: {brands} brands, {examples} examples; numbers: {countries} rows, {first} first priority")
