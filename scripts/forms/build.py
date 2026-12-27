#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-only
"""Reads the field positions and labels out of the official blank forms.

  python3 -I scripts/forms/build.py FOLDER_WITH_BLANKS    (needs pypdf)

For each form in forms.json it copies the blank, unchanged, into
AdvocatraForms/Resources/Forms and writes a map of its fields beside it. The
labels are the IRS's own: the text that a screen reader speaks, kept in the
form's embedded template. What the app fills in by itself is in fills.json.
"""
import collections
import hashlib
import json
import logging
import pathlib
import re
import shutil
import sys
import xml.etree.ElementTree as ET

import pypdf

logging.disable(50)
HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent.parent / "AdvocatraForms/Resources/Forms"
MULTILINE, COMB, READONLY, PUSH = 1 << 12, 1 << 24, 1, 1 << 16

# Labels that the file does not have, or has wrong.
LABELS = {
    "f12661": {"taxpayer_name": "Taxpayer name", "tax_period": "Tax period", "social_security": "Social security number"},
    "f12507": {
        "f1-1": "My name", "f1-2": "Social security number", "f1-3": "Telephone number", "f1-4": "Best time to call",
        "f1-5": "I (your name)", "f1-6": "Residing at", "f1-7": "Residing at, continued",
        "f1-8": "Innocent spouse relief for Mr. or Mrs.", **{f"f1-{n}": f"Statement, line {n - 8}" for n in range(9, 31)},
    },
    "f8275": {f"p1-t{n}": "(b) Item or group of items" for n in (5, 12, 19, 26, 33, 40)},
}
# A person signs these on paper. The others are the IRS's own, or a bar code.
SKIP_NAME = re.compile(r"signature|sig$|^agreementexamined|^initial|barcode|^IRS_Title|^IRS\d|^date_?examiner", re.I)
SKIP_LABEL = re.compile(r"I ?R ?S use only|locator number|date examiner signed", re.I)

# "For IRS use only" at the foot of each copy: below this height, on every other page.
IRS_FOOT = {"f2159": 175, "f433d": 200}


def local(tag):
    return tag.split("}")[-1]


def spoken_labels(reader):
    """Full field name to label, from the XFA template."""
    form = reader.trailer["/Root"].get("/AcroForm")
    parts = form.get_object().get("/XFA") if form else None
    if parts is None:
        return {}
    parts = parts.get_object()
    if isinstance(parts, list):
        data = {str(parts[i]): parts[i + 1].get_object() for i in range(0, len(parts), 2)}["template"].get_data()
    else:
        data = re.search(rb"<template.*?</template>", parts.get_data(), re.S).group(0)
    found = {}

    def text(element):
        return " ".join(" ".join(element.itertext()).split())

    def walk(element, path):
        count = collections.Counter()

        def children(element):
            for child in element:
                tag = local(child.tag)
                if tag in ("subform", "field", "exclGroup"):
                    name = child.get("name")
                    if name is None:
                        yield from children(child)
                        continue
                    yield tag, f"{name}[{count[name]}]", child
                    count[name] += 1
                elif tag in ("subformSet", "area", "pageArea", "pageSet"):
                    yield from children(child)

        for tag, name, child in children(element):
            here = path + [name]
            said = {local(b.tag): text(b) for a in child if local(a.tag) == "assist" for b in a}
            found[".".join(here)] = said.get("speak") or said.get("toolTip") or ""
            if tag != "field":
                walk(child, here)

    walk(ET.fromstring(data), [])
    return found


def tidy(label):
    """Undoes the spelling out that helps a screen reader: "I R S" is "IRS"."""
    label = " ".join(label.split())
    label = re.sub(r"\b[A-Z](?: [A-Z]\b)+", lambda m: m[0].replace(" ", ""), label)
    label = re.sub(r"\b([mdy])((?: \1)+)\b", lambda m: m[0].replace(" ", ""), label)
    label = re.sub(r"^Page \d+\. *", "", label)
    label = re.sub(r"\.( ?\.)+", ".", label)
    return label.strip().rstrip(".").strip() if not label.endswith("etc.") else label


def widgets(reader):
    labels = spoken_labels(reader)
    for number, page in enumerate(reader.pages):
        assert not page.get("/Rotate", 0), "a turned page"
        assert float(page.mediabox[0]) == 0 and float(page.mediabox[1]) == 0, "an offset page"
        for note in page.get("/Annots") or []:
            note = note.get_object()
            if note.get("/Subtype") != "/Widget":
                continue
            names, seen, node = [], {}, note
            while node is not None:
                if "/T" in node:
                    names.insert(0, str(node["/T"]))
                for key in ("/FT", "/Ff", "/MaxLen", "/TU", "/Opt", "/DV", "/V", "/Q"):
                    if key in node and key not in seen:
                        seen[key] = node[key]
                node = node["/Parent"].get_object() if "/Parent" in node else None
            full = ".".join(names)
            states = [k for k in (note.get("/AP", {}).get("/N", {}) or {}) if k != "/Off"] if seen.get("/FT") == "/Btn" else []
            x0, y0, x1, y1 = (float(v) for v in note["/Rect"])
            yield {
                "full": full, "short": re.sub(r"\[0\]$", "", names[-1]), "page": number, "flags": int(seen.get("/Ff", 0)),
                "type": seen.get("/FT"), "max": seen.get("/MaxLen"), "states": states, "seen": seen,
                "hidden": bool(int(note.get("/F", 0)) & 2), "label": labels.get(full) or str(seen.get("/TU", "") or ""),
                "box": [number, round(min(x0, x1), 1), round(min(y0, y1), 1), round(abs(x1 - x0), 1), round(abs(y1 - y0), 1)],
            }


def build(form, blanks, fills):
    source = blanks / f"{form['id']}.pdf"
    reader = pypdf.PdfReader(source)
    if reader.is_encrypted:
        reader.decrypt("")
    fields, ids, filled, table = [], set(), set(), None
    for item in widgets(reader):
        short, label = item["short"], item["label"]
        plain = re.sub(r"\[\d+\]$", "", short)
        if item["type"] == "/Sig" or item["flags"] & PUSH and item["type"] == "/Btn" or item["hidden"]:
            continue
        if SKIP_NAME.search(plain) or SKIP_LABEL.search(label) or (form["id"] == "f433b" and plain == "ActlMnthly47"):
            continue
        if item["page"] % 2 == 0 and item["box"][2] < IRS_FOOT.get(form["id"], 0):
            continue
        if form["id"] == "f2159" and plain == "AdditionalTerms":
            continue
        label = LABELS.get(form["id"], {}).get(plain, tidy(label))
        assert label, f"{form['id']} {item['full']} has no label"

        # Copies of a page for the IRS, the employer and the taxpayer hold the same entries.
        twin = next(
            (
                f for f in fields
                if f["_short"] == short and f["_type"] == item["type"] and f["boxes"][-1][0] != item["page"]
                and (
                    all(abs(a - b) < 1.5 for a, b in zip(f["boxes"][0][1:], item["box"][1:])) and f["label"][-20:] == label[-20:]
                    or (form["id"] == "f8857" and short in ("f1_8", "f1_9"))
                )
            ), None)
        if twin:
            twin["boxes"].append(item["box"])
            continue

        name = re.sub(r"\[0\]", "", item["full"])
        if "[" in item["full"]:  # the IRS's names begin with that of the whole form
            name = name.split(".", 1)[-1]
        assert name not in ids, name
        ids.add(name)
        field = {"id": name, "label": label, "kind": "text", "boxes": [item["box"]], "_short": short, "_type": item["type"]}

        # "INVESTMENTS Include ... Row 1. Column: Account Number" is a heading, a row and a column.
        cell = re.search(r"^(.*?)\bRow:? ?(\w+)[.,:;]* ?Column:? ?(.*)$", label)
        if cell:
            table = cell[1].strip(" .") or table
            field["label"] = f"{cell[3].strip(' .') or 'Entry'}, row {cell[2]}"
            if table:
                field["heading"] = table
        else:
            table = None

        if item["type"] == "/Btn":
            field["kind"] = "check"
            base = re.sub(r"\[\d+\]$", "", item["full"])
            field["_group"], field["_state"] = base, item["states"][0] if item["states"] else ""
        elif item["type"] == "/Ch":
            field["kind"] = "choice"
            options = [o[1] if isinstance(o, list) else o for o in item["seen"].get("/Opt", [])]
            field["options"] = [str(o) for o in options if str(o).strip()]
        if item["max"]:
            field["max"] = int(item["max"])
        if item["type"] == "/Tx" and item["flags"] & COMB and item["max"]:
            field["comb"] = True
        if item["type"] == "/Tx" and item["flags"] & MULTILINE:
            field["lines"] = True
        if item["type"] == "/Tx" and int(item["seen"].get("/Q", 0)) == 2:
            field["right"] = True
        printed = item["seen"].get("/V") or item["seen"].get("/DV")
        if item["type"] == "/Tx" and printed:
            field["printed"] = str(printed)
        key = fills.get(plain)
        if key and plain not in filled and short == plain:
            field["fill"] = key
            filled.add(plain)
        fields.append(field)

    # Boxes of one name with different values are a choice of one, such as Yes and No.
    groups = collections.defaultdict(list)
    for field in fields:
        if "_group" in field:
            groups[field["_group"]].append(field)
    for number, members in enumerate(m for m in groups.values() if len(m) > 1 and len({f["_state"] for f in m}) == len(m)):
        for field in members:
            field["group"] = number
    for field in fields:
        for key in [k for k in field if k.startswith("_")]:
            del field[key]
    missing = set(fills) - filled
    assert not missing, f"{form['id']}: nothing named {missing}"

    shutil.copyfile(source, OUT / source.name)
    result = {
        "id": form["id"], "revision": form["revision"], "pages": len(reader.pages),
        "sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "fields": fields,
    }
    rows = json.dumps({**result, "fields": []}, ensure_ascii=False)[:-2]
    rows += ",\n".join("\n" + json.dumps(f, ensure_ascii=False, separators=(",", ":")) for f in fields).replace(",\n\n", ",\n") + "\n]}\n"
    json.loads(rows)
    (OUT / f"{form['id']}.json").write_text(rows)
    return fields


def main():
    blanks = pathlib.Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    fills = json.loads((HERE / "fills.json").read_text())
    for form in json.loads((HERE / "forms.json").read_text()):
        fields = build(form, blanks, fills.get(form["id"], {}))
        print(form["id"], len(fields), "fields", sum(len(f["boxes"]) for f in fields), "boxes")


main()
