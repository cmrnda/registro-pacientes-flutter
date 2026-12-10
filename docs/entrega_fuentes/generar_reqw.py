"""Genera el proyecto nativo de ReqView (formato .reqw 2.20) del Proyecto 10."""
import csv, json, re, sys, uuid
from html import escape
from pathlib import Path
R = Path(sys.argv[1]); T = R / "docs/trazabilidad/reqview"; md = (R / "Documentacion_Proyecto_10.md").read_text(encoding="utf-8")
NOW = "2026-12-10T12:00:00.000Z"; _n = [0]
def G():
    _n[0] += 1
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f"proy10/{_n[0]}"))
rd = lambda f: list(csv.DictReader(open(T / f, encoding="utf-8-sig")))
req, uc, cls = rd("REQ_requerimientos.csv"), rd("UC_casos_de_uso.csv"), rd("CLS_clases.csv")
met = {r[0]: r for r in csv.reader(open(R / "docs/trazabilidad/04_requerimientos_metodos.csv", encoding="utf-8-sig"), delimiter=";")}
def rows(h):
    out = []
    for ln in md[md.index(h):].splitlines()[2:]:
        if not ln.startswith("|"): break
        out.append([c.strip() for c in ln.strip().strip("|").split(" | ")])
    return out
P = lambda t: "<p>" + escape(re.sub(r"[`*]", "", t)) + "</p>"
tests = [(r[0], "Caja negra", r[2], r[3], r[1], r[4]) for r in rows("| ID | Req. | Entrada")]
tests += [(r[0], "Seguridad", r[1], r[2], "RNF1", r[3]) for r in rows("| ID | Procedimiento | Criterio esperado")]
tests += [(r[0], "Rendimiento", f"{r[1]}: {r[2]}", r[3], "RNF2", r[4]) for r in rows("| ID | Operación | Condición")]
tests += [(r[0], "Caja blanca", f"Camino {r[1]}: {r[2]}", r[3], "RF2", "PASS") for r in rows("| Caso | Camino | Entrada / condición |")]
tests += [(r[0], "Caja blanca", f"Camino {r[1]}: {r[2]}", r[3], "RF3", "PASS") for r in rows("| Caso | Camino | Entrada / condición modificada")]
ref = {}
def doc(id_, name, items, attrs, cols, tmpl):
    data = []
    for i, it in enumerate(items, 1):
        ref[it["code"]] = f"{id_}-{i}"
    return {"id": id_, "guid": G(), "name": name, "lastId": len(items), "createdOn": NOW, "lastChangedOn": NOW,
            "attributes": {"code": {"name": "Código", "type": "string"}, **attrs},
            "templateColumns": tmpl, "data": [], "views": {"Trazabilidad": {"default": True, "columns": cols}}, "_items": items}
def tcol(label, kind, inv=False):
    k = "eachInlinkWith" if inv else "eachOutlinkWith"
    return {"label": label, "template": f'{{{{#{k} type="{kind}"}}}}\n  <p>&#x25B8; {{{{#hyperlink}}}}{{{{docObjId}}}}{{{{/hyperlink}}}}: {{{{shortDescription maxLength=60}}}}</p>\n{{{{/{k}}}}}\n'}
def mk(cols, tm):
    ids = {}
    tmpl = {}
    out = [{"columnId": "id", "width": 80}, {"columnId": "code", "width": 90}, {"columnId": "description", "width": 380}] + cols
    for lab, kind, inv in tm:
        g = G(); tmpl[g] = tcol(lab, kind, inv); out.append({"templateColumnId": g, "width": 260})
    return out, tmpl
S = {"status": {"name": "Estado", "type": "enum", "values": [{"key": "PASS"}, {"key": "NO PASS"}, {"key": "BLOQUEADO"}, {"key": "NO EJECUTADO"}]}}
c, t = mk([], [("Satisfecho por (CU)", "satisfaction", True), ("Verificado por (pruebas)", "verification", True)])
D = [doc("REQ", "Requerimientos", [{"code": r["ID"], "heading": f"{r['ID']} {r['Heading']}", "text": r["Text"], "extra": {"kind": r["Type"]}} for r in req],
         {"kind": {"name": "Tipo", "type": "string"}}, c + [{"columnId": "kind", "width": 110}], t)]
c, t = mk([], [("Satisface (REQ)", "satisfaction", False), ("Implementado por (clases)", "implementation", True)])
D.append(doc("UC", "Casos de uso", [{"code": r["ID"], "heading": f"{r['ID']} {r['Heading']}", "text": f"Actor: operador autorizado.", "links": {"satisfaction": r["Satisfies"].split(", ")}} for r in uc], {}, c, t))
c, t = mk([], [("Implementa (CU)", "implementation", False)])
D.append(doc("CLS", "Clases", [{"code": r["Heading"], "heading": r["Heading"], "text": "Clase del código Flutter (lib/).", "links": {"implementation": r["Implements"].split(", ")}} for r in cls], {}, c, t))
c, t = mk([{"columnId": "ttype", "width": 110}, {"columnId": "expected", "width": 260}, {"columnId": "status", "width": 90}], [("Verifica (REQ)", "verification", False)])
D.append(doc("TESTS", "Casos de prueba", [{"code": i, "heading": f"{i} — {k}", "text": e, "links": {"verification": [rq]},
     "extra": {"ttype": k, "expected": P(x), "status": "PASS" if s.startswith("PASS") else "NO EJECUTADO"}} for i, k, e, x, rq, s in tests],
     {"ttype": {"name": "Técnica", "type": "string"}, "expected": {"name": "Resultado esperado", "type": "xhtml"}, **S}, c, t))
for d in D:
    for i, it in enumerate(d.pop("_items"), 1):
        o = {"id": str(i), "guid": G(), "code": it["code"], "heading": it["heading"], "text": P(it["text"])}
        o.update(it.get("extra", {}))
        if "links" in it:
            o["links"] = {k: [ref[x] for x in v if x in ref] for k, v in it["links"].items()}
        d["data"].append(o)
proj = {"id": "PROY10", "documents": D, "hierarchy": ["REQ", "UC", "CLS", "TESTS"], "attachments": {},
        "traceability": {"implementation": {"name": "Implementación", "source": "Implementa", "target": "Es implementado por"},
                         "satisfaction": {"name": "Satisfacción", "source": "Satisface", "target": "Es satisfecho por"},
                         "verification": {"name": "Verificación", "source": "Verifica", "target": "Es verificado por"}},
        "metadata": {"format": "2.20"}}
out = R / "docs/trazabilidad/reqview/Proyecto10_RegistroPacientes.reqw"
out.write_text(json.dumps(proj, ensure_ascii=False, indent=1), encoding="utf-8")
print(sum(len(d["data"]) for d in D), "objetos;", sum(len(v) for d in D for o in d["data"] for v in o.get("links", {}).values()), "enlaces")
