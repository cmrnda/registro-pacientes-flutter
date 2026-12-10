"""Genera un paquete ReqIF 1.2 con REQ, UC, CLS y TESTS y sus enlaces de trazabilidad."""
import csv, re, sys
from pathlib import Path
from xml.sax.saxutils import quoteattr as qa
R = Path(sys.argv[1]); T = R / "docs/trazabilidad/reqview"; md = (R / "Documentacion_Proyecto_10.md").read_text(encoding="utf-8")
TS = "2026-12-10T09:00:00Z"
rd = lambda f: list(csv.DictReader(open(T / f, encoding="utf-8-sig")))
req, uc, cls = rd("REQ_requerimientos.csv"), rd("UC_casos_de_uso.csv"), rd("CLS_clases.csv")
tests = []
def rows(h):
    out = []
    for ln in md[md.index(h):].splitlines()[2:]:
        if not ln.startswith("|"): break
        out.append([c.strip() for c in ln.strip().strip("|").split(" | ")])
    return out
for r in rows("| ID | Req. | Entrada"): tests.append((r[0], f"{r[2]} → {r[3]}", r[1], r[4].split(" ")[0]))
for r in rows("| ID | Procedimiento | Criterio esperado"): tests.append((r[0], r[1], "RNF1", r[3].split(" ")[0]))
for r in rows("| ID | Operación | Condición"): tests.append((r[0], f"{r[1]}: {r[2]}", "RNF2", r[4].split(" ")[0]))
for r in rows("| Caso | Camino | Entrada / condición |"): tests.append((r[0], f"Camino {r[1]}: {r[2]}", "RF2", "PASS"))
for r in rows("| Caso | Camino | Entrada / condición modificada"): tests.append((r[0], f"Camino {r[1]}: {r[2]}", "RF3", "PASS"))
clean = lambda s: re.sub(r"[`*«»]", "", s)
objs, rels, specs = [], [], {}
def obj(doc, id_, head, text, status=""):
    oid = f"o-{id_}"
    objs.append((oid, id_, head, clean(text), status)); specs.setdefault(doc, []).append(oid); return oid
for r in req: obj("REQ", r["ID"], r["Heading"], r["Text"] + f" (Tipo: {r['Type']})")
for r in uc:
    obj("UC", r["ID"], r["Heading"], f"Caso de uso {r['ID']}")
    for t in r["Satisfies"].split(", "): rels.append(("satisfaction", f"o-{r['ID']}", f"o-{t}"))
for r in cls:
    obj("CLS", r["ID"], r["Heading"], f"Clase {r['Heading']} (código Flutter)")
    for t in r["Implements"].split(", "): rels.append(("implementation", f"o-{r['ID']}", f"o-{t}"))
for id_, txt, rq, st in tests:
    obj("TESTS", id_, id_, txt, st); rels.append(("verification", f"o-{id_}", f"o-{rq}"))
S = "<TYPE><DATATYPE-DEFINITION-STRING-REF>dt</DATATYPE-DEFINITION-STRING-REF></TYPE>"
attrs = [("a-id", "ReqIF.ForeignID"), ("a-h", "ReqIF.ChapterName"), ("a-t", "ReqIF.Text"), ("a-s", "Estado")]
x = ['<?xml version="1.0" encoding="UTF-8"?>', '<REQ-IF xmlns="http://www.omg.org/spec/ReqIF/20110401/reqif.xsd">',
     f'<THE-HEADER><REQ-IF-HEADER IDENTIFIER="hdr"><CREATION-TIME>{TS}</CREATION-TIME><REQ-IF-TOOL-ID>generar_reqif.py</REQ-IF-TOOL-ID><REQ-IF-VERSION>1.0</REQ-IF-VERSION><SOURCE-TOOL-ID>Proyecto10</SOURCE-TOOL-ID><TITLE>Proyecto 10 - Registro de pacientes</TITLE></REQ-IF-HEADER></THE-HEADER>',
     '<CORE-CONTENT><REQ-IF-CONTENT><DATATYPES>', f'<DATATYPE-DEFINITION-STRING IDENTIFIER="dt" LAST-CHANGE="{TS}" LONG-NAME="Texto" MAX-LENGTH="10000"/>', '</DATATYPES><SPEC-TYPES>',
     f'<SPEC-OBJECT-TYPE IDENTIFIER="ot" LAST-CHANGE="{TS}" LONG-NAME="Elemento"><SPEC-ATTRIBUTES>']
x += [f'<ATTRIBUTE-DEFINITION-STRING IDENTIFIER="{a}" LAST-CHANGE="{TS}" LONG-NAME="{n}">{S}</ATTRIBUTE-DEFINITION-STRING>' for a, n in attrs]
x += ['</SPEC-ATTRIBUTES></SPEC-OBJECT-TYPE>', f'<SPECIFICATION-TYPE IDENTIFIER="st" LAST-CHANGE="{TS}" LONG-NAME="Documento"/>']
x += [f'<SPEC-RELATION-TYPE IDENTIFIER="rt-{n}" LAST-CHANGE="{TS}" LONG-NAME="{n}"/>' for n in ("satisfaction", "implementation", "verification")]
x += ['</SPEC-TYPES><SPEC-OBJECTS>']
for oid, id_, h, t, st in objs:
    v = "".join(f'<ATTRIBUTE-VALUE-STRING THE-VALUE={qa(val)}><DEFINITION><ATTRIBUTE-DEFINITION-STRING-REF>{a}</ATTRIBUTE-DEFINITION-STRING-REF></DEFINITION></ATTRIBUTE-VALUE-STRING>'
                for a, val in (("a-id", id_), ("a-h", h), ("a-t", t), ("a-s", st)) if val)
    x.append(f'<SPEC-OBJECT IDENTIFIER="{oid}" LAST-CHANGE="{TS}"><TYPE><SPEC-OBJECT-TYPE-REF>ot</SPEC-OBJECT-TYPE-REF></TYPE><VALUES>{v}</VALUES></SPEC-OBJECT>')
x.append('</SPEC-OBJECTS><SPEC-RELATIONS>')
for i, (k, s, t) in enumerate(rels):
    x.append(f'<SPEC-RELATION IDENTIFIER="r{i}" LAST-CHANGE="{TS}"><TYPE><SPEC-RELATION-TYPE-REF>rt-{k}</SPEC-RELATION-TYPE-REF></TYPE><SOURCE><SPEC-OBJECT-REF>{s}</SPEC-OBJECT-REF></SOURCE><TARGET><SPEC-OBJECT-REF>{t}</SPEC-OBJECT-REF></TARGET></SPEC-RELATION>')
x.append('</SPEC-RELATIONS><SPECIFICATIONS>')
names = {"REQ": "Requerimientos", "UC": "Casos de uso", "CLS": "Clases", "TESTS": "Casos de prueba"}
for d, ids in specs.items():
    ch = "".join(f'<SPEC-HIERARCHY IDENTIFIER="h-{o}" LAST-CHANGE="{TS}"><OBJECT><SPEC-OBJECT-REF>{o}</SPEC-OBJECT-REF></OBJECT></SPEC-HIERARCHY>' for o in ids)
    x.append(f'<SPECIFICATION IDENTIFIER="{d}" LAST-CHANGE="{TS}" LONG-NAME="{names[d]}"><TYPE><SPECIFICATION-TYPE-REF>st</SPECIFICATION-TYPE-REF></TYPE><CHILDREN>{ch}</CHILDREN></SPECIFICATION>')
x.append('</SPECIFICATIONS></REQ-IF-CONTENT></CORE-CONTENT></REQ-IF>')
(T / "Proyecto10_trazabilidad.reqif").write_text("\n".join(x), encoding="utf-8")
print(len(objs), "objetos,", len(rels), "enlaces")
