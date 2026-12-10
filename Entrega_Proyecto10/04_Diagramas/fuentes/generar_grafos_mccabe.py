"""Genera los grafos de flujo de McCabe como archivos draw.io editables.

Uso: python -I generar_grafos_mccabe.py <carpeta_salida>

1. Define cada grafo (nodos y aristas) a partir del código real.
2. Calcula la distribución con Graphviz `dot` (local).
3. Escribe un .drawio con nodos numerados, aristas dirigidas (V/F) y regiones.
4. Calcula las regiones (caras del grafo plano) recorriendo el embebido y
   verifica que R = E - N + 2 = P + 1.
"""
import json
import math
import subprocess
import sys
from pathlib import Path
from xml.sax.saxutils import escape

DOT = r"C:\Program Files\Graphviz\bin\dot.exe"

GRAPHS = {
    "08_mccabe_busqueda": {
        "title": "Grafo de flujo — PatientService.searchPatients(String input)",
        "file": "lib/services/patient_service.dart, líneas 63–81",
        "nodes": {
            1: ("inicio", "query = input.trim()  [64]"),
            2: ("dec", "¿query.isEmpty?  [65]"),
            3: ("err", "throw criterio vacío  [66]"),
            4: ("dec", "¿empieza con dígito?  [68]"),
            5: ("proc", "ci = _normalizeCi(query)  [69]"),
            6: ("dec", "¿!ciPattern.hasMatch(ci)?  [70]"),
            7: ("err", "throw CI inválida  [71]"),
            8: ("proc", "results = searchByCi(ci)  [72]"),
            9: ("dec", "¿query.length > 80?  [74]"),
            10: ("dec", "¿!_namePattern.hasMatch?  [74]"),
            11: ("err", "throw criterio inválido  [75]"),
            12: ("proc", "results = searchByName(query)  [77]"),
            13: ("dec", "¿results.isEmpty?  [79]"),
            14: ("proc", "return lista vacía  [79]"),
            15: ("proc", "return results  [80]"),
            16: ("fin", "fin del método"),
        },
        "edges": [
            (1, 2, ""), (2, 3, "V"), (2, 4, "F"), (3, 16, ""), (4, 5, "V"),
            (4, 9, "F"), (5, 6, ""), (6, 7, "V"), (6, 8, "F"), (7, 16, ""),
            (8, 13, ""), (9, 11, "V"), (9, 10, "F"), (10, 11, "V"), (10, 12, "F"),
            (11, 16, ""), (12, 13, ""), (13, 14, "V"), (13, 15, "F"), (14, 16, ""),
            (15, 16, ""),
        ],
    },
    "09_mccabe_consulta": {
        "title": "Grafo de flujo — ConsultationService.registerConsultation(...)",
        "file": "lib/services/consultation_service.dart, líneas 12–52",
        "nodes": {
            1: ("inicio", "inicio  [12]"),
            2: ("dec", "¿!existsById(patientId)?  [19]"),
            3: ("err", "throw paciente no existe  [20]"),
            4: ("dec", "¿reason vacío?  [22]"),
            5: ("err", "throw motivo  [23]"),
            6: ("dec", "¿diagnosis vacío?  [24]"),
            7: ("err", "throw diagnóstico  [25]"),
            8: ("dec", "¿treatment vacío?  [26]"),
            9: ("err", "throw tratamiento  [27]"),
            10: ("dec", "¿reason > 500?  [28]"),
            11: ("dec", "¿diagnosis > 1000?  [29]"),
            12: ("dec", "¿treatment > 1000?  [30]"),
            13: ("err", "throw longitud  [31]"),
            14: ("dec", "day = dateOnly(date); ¿futura?  [35–36]"),
            15: ("dec", "¿day.year < 1900?  [36]"),
            16: ("err", "throw fecha inválida  [37]"),
            17: ("dec", "try insert(...)  [39–40]"),
            18: ("proc", "return id  [40]"),
            19: ("err", "catch DatabaseException → throw  [49–50]"),
            20: ("fin", "fin del método"),
        },
        "edges": [
            (1, 2, ""), (2, 3, "V"), (2, 4, "F"), (3, 20, ""), (4, 5, "V"),
            (4, 6, "F"), (5, 20, ""), (6, 7, "V"), (6, 8, "F"), (7, 20, ""),
            (8, 9, "V"), (8, 10, "F"), (9, 20, ""), (10, 13, "V"), (10, 11, "F"),
            (11, 13, "V"), (11, 12, "F"), (12, 13, "V"), (12, 14, "F"), (13, 20, ""),
            (14, 16, "V"), (14, 15, "F"), (15, 16, "V"), (15, 17, "F"), (16, 20, ""),
            (17, 18, "éxito"), (17, 19, "excepción"), (18, 20, ""), (19, 20, ""),
        ],
        # Distribución manual plana: columna principal y salidas anidadas a la derecha.
        "manual": {
            "grid": {1: (0, 0), 2: (0, 1), 3: (5.2, 1.6), 4: (0, 2.2), 5: (4.4, 2.8), 6: (0, 3.4),
                     7: (3.6, 4.0), 8: (0, 4.6), 9: (2.9, 5.2), 10: (0, 5.8), 11: (0, 6.8),
                     13: (2.2, 6.8), 12: (0, 7.8), 14: (0, 8.8), 16: (1.5, 9.4), 15: (0, 10.0),
                     17: (0, 11.0), 19: (1.0, 11.8), 18: (0, 12.4), 20: (0, 13.6)},
            "drop": [3, 5, 7, 9, 13, 16, 19],
        },
    },
}

FILL = {"inicio": "#DCE8F7", "fin": "#DCE8F7", "dec": "#FFF4D6", "err": "#FBE3E3", "proc": "#FFFFFF"}
SCALE = 1.45
R = 19  # radio del nodo en px


def layout(g):
    lines = ["digraph G {", "rankdir=TB; nodesep=0.55; ranksep=0.42; splines=true;",
             "node [shape=circle width=0.5 fixedsize=true];"]
    for n in g["nodes"]:
        lines.append(f"{n};")
    for a, b, lab in g["edges"]:
        lines.append(f'{a} -> {b} [label="{lab or " "}"];')
    lines.append("}")
    out = subprocess.run([DOT, "-Tjson"], input="\n".join(lines), capture_output=True,
                         text=True, check=True).stdout
    return json.loads(out)


def bezier(ps, steps=12):
    pts = [ps[0]]
    for i in range(0, len(ps) - 3, 3):
        p0, p1, p2, p3 = ps[i:i + 4]
        for k in range(1, steps + 1):
            t = k / steps
            x = (1-t)**3*p0[0] + 3*(1-t)**2*t*p1[0] + 3*(1-t)*t*t*p2[0] + t**3*p3[0]
            y = (1-t)**3*p0[1] + 3*(1-t)**2*t*p1[1] + 3*(1-t)*t*t*p2[1] + t**3*p3[1]
            pts.append((x, y))
    return pts


def manual_layout(g):
    gx, gy, ox, oy = 92, 58, 90, 80
    pos = {n: (ox + x * gx, oy + y * gy) for n, (x, y) in g["manual"]["grid"].items()}
    fin = max(pos, key=lambda n: pos[n][1])
    paths = []
    for a, b, lab in g["edges"]:
        (x1, y1), (x2, y2) = pos[a], pos[b]
        if b == fin and a in g["manual"]["drop"]:
            pts = [(x1, y1), (x1, y2 - 46), (x2, y2)]
        elif x1 == x2 or y1 == y2:
            pts = [(x1, y1), (x2, y2)]
        else:  # salida horizontal desde la columna principal y luego al nodo
            pts = [(x1, y1), (x2, y1), (x2, y2)] if y2 > y1 + 5 else [(x1, y1), (x2, y2)]
        lp = None
        if lab:
            if x1 == x2:
                lp = (x1 - 22, (y1 + y2) / 2)
            else:
                lp = (x1 + 26 + 3.6 * len(lab), y1 - 11) if pts[1][1] == y1 else ((x1 + x2) / 2, (y1 + y2) / 2 - 11)
        paths.append((a, b, lab, pts, lp))
    return pos, paths


def build(name, g, outdir):
    if "manual" in g:
        pos, edge_paths = manual_layout(g)
        return finish(name, g, outdir, pos, edge_paths, straight=True)
    lay = layout(g)
    bb = [float(v) for v in lay["bb"].split(",")]
    H = bb[3]
    ox, oy = 40, 70

    def tr(x, y):
        return (ox + x * SCALE, oy + (H - y) * SCALE)

    pos = {}
    for o in lay["objects"]:
        x, y = map(float, o["pos"].split(","))
        pos[int(o["name"])] = tr(x, y)

    edge_paths = []  # (a, b, label, [points], label_pos)
    id_by_gvid = {o["_gvid"]: int(o["name"]) for o in lay["objects"]}
    for e in lay["edges"]:
        a, b = id_by_gvid[e["tail"]], id_by_gvid[e["head"]]
        parts = e["pos"].split()
        endp = None
        ctrl = []
        for prt in parts:
            if prt.startswith("e,"):
                endp = tuple(map(float, prt[2:].split(",")))
            else:
                ctrl.append(tuple(map(float, prt.split(","))))
        curve = [tr(*p) for p in bezier(ctrl)]
        curve = [pos[a]] + curve + [pos[b]]
        lab = next(l for (x, y, l) in g["edges"] if x == a and y == b)
        lp = tr(*map(float, e["lp"].split(","))) if lab and "lp" in e else None
        edge_paths.append((a, b, lab, curve, lp))

    return finish(name, g, outdir, pos, edge_paths, straight=False)


def finish(name, g, outdir, pos, edge_paths, straight):
    faces = compute_faces(pos, edge_paths)
    N, E = len(pos), len(edge_paths)
    P = sum(1 for k, v in g["nodes"].items() if v[0] == "dec")
    assert len(faces) == E - N + 2 == P + 1, (name, len(faces), E - N + 2, P + 1)

    cells = []
    cid = 10
    maxx = max(p[0] for p in pos.values())
    for n, (kind, text) in g["nodes"].items():
        x, y = pos[n]
        cells.append(f'<mxCell id="n{n}" value="{n}" style="ellipse;whiteSpace=wrap;html=1;'
                     f'fillColor={FILL[kind]};strokeColor=#1F2937;strokeWidth=1.5;fontSize=13;'
                     f'fontStyle=1;fontFamily=Helvetica;" vertex="1" parent="1">'
                     f'<mxGeometry x="{x-R:.1f}" y="{y-R:.1f}" width="{2*R}" height="{2*R}" as="geometry"/></mxCell>')
        pass
    for i, (a, b, lab, curve, lp) in enumerate(edge_paths):
        inner = curve[1:-1]
        if straight:
            wps = inner
        else:
            step = max(1, len(inner) // 6)
            wps = inner[step:-step:step] if len(inner) > 2 * step else []
        pts = "".join(f'<mxPoint x="{x:.1f}" y="{y:.1f}"/>' for x, y in wps)
        arr = f'<Array as="points">{pts}</Array>' if pts else ""
        cells.append(f'<mxCell id="e{i}" value="" style="{'rounded=1;' if straight else 'curved=1;'}endArrow=block;endFill=1;html=1;'
                     f'strokeColor=#1F2937;strokeWidth=1.3;" edge="1" parent="1" source="n{a}" '
                     f'target="n{b}"><mxGeometry relative="1" as="geometry">{arr}</mxGeometry></mxCell>')
        if lab and lp:
            color = "#047857" if lab in ("F", "éxito") else "#B91C1C"
            cells.append(f'<mxCell id="l{i}" value="{escape(lab)}" style="text;html=1;align=center;'
                         f'verticalAlign=middle;fontSize=10;fontStyle=1;fontColor={color};" vertex="1" '
                         f'parent="1"><mxGeometry x="{lp[0]-22:.1f}" y="{lp[1]-8:.1f}" width="44" '
                         f'height="16" as="geometry"/></mxCell>')
    region_rows = []
    for k, f in enumerate(faces, 1):
        x, y = f["label"]
        tag = f"R{k}"
        region_rows.append((tag, f["nodes"], f["outer"]))
        cells.append(f'<mxCell id="r{k}" value="{tag}" style="text;html=1;align=center;verticalAlign=middle;'
                     f'fontSize=12;fontStyle=3;fontColor=#1D4ED8;" vertex="1" parent="1">'
                     f'<mxGeometry x="{x-16:.1f}" y="{y-9:.1f}" width="32" height="18" as="geometry"/></mxCell>')
    bottom = max(p[1] for p in pos.values()) + 50
    items = list(g["nodes"].items())
    half_n = (len(items) + 1) // 2
    kind_es = {"inicio": "inicio", "fin": "fin", "dec": "decisión", "err": "excepción", "proc": "proceso"}

    def table(rows):
        tr_ = "".join(f"<tr><td style='padding:1px 6px;border-bottom:1px solid #E5E7EB'><b>{n}</b></td>"
                      f"<td style='padding:1px 6px;border-bottom:1px solid #E5E7EB'>{kind_es[k]}</td>"
                      f"<td style='padding:1px 6px;border-bottom:1px solid #E5E7EB'>{escape(t)}</td></tr>"
                      for n, (k, t) in rows)
        return escape("<table style='border-collapse:collapse;font-size:10px'><tr><th align='left'>Nodo</th>"
                      "<th align='left'>Tipo</th><th align='left'>Bloque de código [línea]</th></tr>" + tr_ + "</table>")
    width = max(560, maxx + 170)
    for col, rows in enumerate((items[:half_n], items[half_n:])):
        cells.append(f'<mxCell id="leg{col}" value="{table(rows)}" style="text;html=1;whiteSpace=wrap;'
                     f'align=left;verticalAlign=top;fontSize=10;" vertex="1" parent="1"><mxGeometry '
                     f'x="{20 + col * (width / 2):.1f}" y="{bottom + 70:.1f}" width="{width / 2 - 10:.1f}" '
                     f'height="{20 + 17 * half_n}" as="geometry"/></mxCell>')
    cells.append(f'<mxCell id="title" value="{escape(g["title"])}" style="text;html=1;fontSize=15;'
                 f'fontStyle=1;align=left;fontFamily=Helvetica;" vertex="1" parent="1"><mxGeometry '
                 f'x="20" y="10" width="620" height="22" as="geometry"/></mxCell>')
    cells.append(f'<mxCell id="sub" value="{escape(g["file"])}" style="text;html=1;fontSize=11;'
                 f'align=left;fontColor=#4B5563;" vertex="1" parent="1"><mxGeometry x="20" y="32" '
                 f'width="620" height="18" as="geometry"/></mxCell>')
    calc = (f"N = {N} nodos &nbsp;·&nbsp; E = {E} aristas &nbsp;·&nbsp; P = {P} nodos predicado "
            f"&nbsp;·&nbsp; R = {len(faces)} regiones<br>"
            f"V(G) = R = {len(faces)} &nbsp;|&nbsp; V(G) = E − N + 2 = {E} − {N} + 2 = {E-N+2} "
            f"&nbsp;|&nbsp; V(G) = P + 1 = {P} + 1 = {P+1}<br>"
            "V/F: rama verdadera/falsa de la condición · R" + str(len(faces)) + ": región exterior")
    cells.append(f'<mxCell id="calc" value="{escape(calc)}" style="rounded=1;whiteSpace=wrap;html=1;'
                 f'fillColor=#F3F4F6;strokeColor=#9CA3AF;fontSize=11;align=left;spacingLeft=8;" '
                 f'vertex="1" parent="1"><mxGeometry x="20" y="{bottom:.1f}" width="{max(560, maxx+170):.1f}" '
                 f'height="58" as="geometry"/></mxCell>')
    xml = ('<mxfile host="generar_grafos_mccabe.py"><diagram id="g" name="' + name + '">'
           '<mxGraphModel dx="900" dy="900" grid="0" gridSize="10" guides="1" tooltips="1" connect="1" '
           'arrows="1" fold="1" page="1" pageScale="1" pageWidth="827" pageHeight="1169" background="#FFFFFF" '
           'math="0" shadow="0"><root><mxCell id="0"/><mxCell id="1" parent="0"/>'
           + "".join(cells) + '</root></mxGraphModel></diagram></mxfile>')
    (outdir / f"{name}.drawio").write_text(xml, encoding="utf-8")
    summary = {"modulo": name, "N": N, "E": E, "P": P, "R": len(faces),
               "V_regiones": len(faces), "V_aristas_nodos": E - N + 2, "V_predicados": P + 1,
               "regiones": [{"region": t, "nodos_frontera": nodes, "exterior": outer}
                            for t, nodes, outer in region_rows]}
    (outdir / f"{name}_calculo.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2),
                                                  encoding="utf-8")
    return summary


def compute_faces(pos, edge_paths):
    """Caras del grafo plano a partir del orden angular de las aristas en cada nodo."""
    half = {}  # (u, v) -> polyline from u to v
    for a, b, _, curve, _ in edge_paths:
        half[(a, b)] = curve
        half[(b, a)] = list(reversed(curve))

    def angle(u, v):
        pl = half[(u, v)]
        ux, uy = pos[u]
        for x, y in pl[1:]:
            if math.hypot(x - ux, y - uy) > R + 4:
                return math.atan2(y - uy, x - ux)
        x, y = pl[-1]
        return math.atan2(y - uy, x - ux)

    nbrs = {}
    for (u, v) in half:
        nbrs.setdefault(u, []).append(v)
    for u in nbrs:
        nbrs[u].sort(key=lambda v: angle(u, v))
    used, faces = set(), []
    for start in half:
        if start in used:
            continue
        cyc, poly = [], []
        u, v = start
        while (u, v) not in used:
            used.add((u, v))
            cyc.append(u)
            poly.extend(half[(u, v)][:-1])
            lst = nbrs[v]
            i = lst.index(u)
            w = lst[(i - 1) % len(lst)]  # siguiente arista en sentido horario
            u, v = v, w
        area = 0.5 * sum(poly[i][0]*poly[(i+1) % len(poly)][1] - poly[(i+1) % len(poly)][0]*poly[i][1]
                         for i in range(len(poly)))
        faces.append({"nodes": cyc, "poly": poly, "area": area})
    # La cara exterior es la de mayor |área| con orientación opuesta.
    outer = max(faces, key=lambda f: abs(f["area"]))
    for f in faces:
        f["outer"] = f is outer
    inner = [f for f in faces if not f["outer"]]
    inner.sort(key=lambda f: (min(pos[n][1] for n in f["nodes"]), min(pos[n][0] for n in f["nodes"])))
    for f in inner:
        f["label"] = interior_point(f["poly"])
    xs = [p[0] for p in pos.values()]
    ys = [p[1] for p in pos.values()]
    outer["label"] = (max(xs) + 60, min(ys))
    return inner + [outer]


def interior_point(poly):
    def inside(x, y):
        c = False
        for i in range(len(poly)):
            x1, y1 = poly[i]
            x2, y2 = poly[(i + 1) % len(poly)]
            if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-12) + x1:
                c = not c
        return c

    def dist(x, y):
        best = 1e9
        for i in range(len(poly)):
            x1, y1 = poly[i]
            x2, y2 = poly[(i + 1) % len(poly)]
            dx, dy = x2 - x1, y2 - y1
            t = max(0, min(1, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy + 1e-12)))
            best = min(best, math.hypot(x - x1 - t * dx, y - y1 - t * dy))
        return best

    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    best, bp = -1, (sum(xs) / len(xs), sum(ys) / len(ys))
    for i in range(41):
        for j in range(41):
            x = min(xs) + (max(xs) - min(xs)) * i / 40
            y = min(ys) + (max(ys) - min(ys)) * j / 40
            if inside(x, y):
                d = dist(x, y)
                if d > best:
                    best, bp = d, (x, y)
    return bp


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, g in GRAPHS.items():
        s = build(name, g, out)
        print(json.dumps({k: s[k] for k in ("modulo", "N", "E", "P", "R", "V_regiones",
                                            "V_aristas_nodos", "V_predicados")}, ensure_ascii=False))
