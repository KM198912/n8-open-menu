#!/usr/bin/env python3
"""Colour-coded mapper list (Excel) from docs/mappers.md: groups 1
(commercial games) and 2 (homebrew) only - pirate / multicart boards
(group 3) are done on request.

  green   implemented and confirmed on hardware (also partial cores; the
          limit is in the note column)
  yellow  has a core, hardware test still open
  red     no core yet

Usage: python tools/mk_mapper_xlsx.py [out.xlsx]
       default: test/mappers.xlsx (local, not in git)
Needs openpyxl.
"""
import os
import re
import sys

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MAPPERS_MD = os.path.join(ROOT, "docs", "mappers.md")

FILL = {
    "green": PatternFill("solid", fgColor="C6EFCE"),
    "yellow": PatternFill("solid", fgColor="FFEB9C"),
    "red": PatternFill("solid", fgColor="FFC7CE"),
}
LABEL = {"green": "implemented", "yellow": "needs testing", "red": "not implemented"}
GROUP = {1: "commercial", 2: "homebrew"}


def rows():
    """(mapper, name, group, status, rbf, tested) from the table"""
    out = []
    for line in open(MAPPERS_MD, encoding="ascii"):
        if not re.match(r"^\| \d+ \|", line):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        n, name, group, status, rbf, tested = cells[:6]
        out.append((int(n), name, int(group), status, rbf.strip("`"), tested))
    return out


def colour(status):
    s = status.lower()
    if s == "open":
        return "red"
    if "hardware test open" in s or "testbench only" in s:
        return "yellow"
    return "green"


def note(status):
    """the limit of a partial / restricted core, e.g. 'saves 8 KB only'"""
    s = status
    m = re.match(r"partial:\s*(.*)", s)
    if m:
        return m.group(1)
    m = re.match(r"done \((.*)\)", s)
    if m:
        parts = [x.strip() for x in m.group(1).split(";") if "hardware test open" not in x]
        return "; ".join(parts)
    return ""


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "test", "mappers.xlsx")
    data = [r for r in rows() if r[2] in (1, 2)]

    wb = Workbook()
    ws = wb.active
    ws.title = "Mappers"
    head = ["Mapper", "Name", "Group", "State", "RBF", "Tested with", "Note"]
    ws.append(head)
    for c in ws[1]:
        c.font = Font(bold=True)
    count = {"green": 0, "yellow": 0, "red": 0}
    for n, name, group, status, rbf, tested in data:
        col = colour(status)
        count[col] += 1
        ws.append([n, "" if name == "-" else name, GROUP[group], LABEL[col],
                   "" if rbf == "-" else rbf, "" if tested == "-" else tested, note(status)])
        for c in ws[ws.max_row]:
            c.fill = FILL[col]
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = "A1:%s%d" % (get_column_letter(len(head)), ws.max_row)
    widths = [8, 26, 12, 16, 10, 44, 28]
    for i, w in enumerate(widths, 1):
        ws.column_dimensions[get_column_letter(i)].width = w
    for row in ws.iter_rows(min_row=2):
        row[0].alignment = Alignment(horizontal="right")

    st = wb.create_sheet("Totals")
    st.append(["State", "Mappers"])
    for c in st[1]:
        c.font = Font(bold=True)
    for col in ("green", "yellow", "red"):
        st.append([LABEL[col], count[col]])
        for c in st[st.max_row]:
            c.fill = FILL[col]
    st.append(["total (groups 1 + 2)", len(data)])
    st[st.max_row][0].font = Font(bold=True)
    st.column_dimensions["A"].width = 22
    st.column_dimensions["B"].width = 10

    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    tmp = out + ".tmp.xlsx"
    wb.save(tmp)
    os.replace(tmp, out)
    print("wrote %s: %d mappers - %d implemented, %d needs testing, %d not implemented" % (
        os.path.relpath(out, ROOT), len(data), count["green"], count["yellow"], count["red"]))


if __name__ == "__main__":
    main()
