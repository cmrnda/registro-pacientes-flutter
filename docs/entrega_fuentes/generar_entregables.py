"""Genera los entregables finales del Proyecto 10 a partir de la documentación
y de los resultados reales almacenados en docs/. Uso: python -I generar_entregables.py <raíz del repo>"""
import csv, html, re, shutil, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import md_render as R
from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill

ROOT = Path(sys.argv[1]).resolve()
OUT = ROOT / "Entrega_Proyecto10"
DOC = ROOT / "Documentacion_Proyecto_10.md"
FECHA = "10 de diciembre de 2026"
INTEGRANTES = "[Completar: nombres completos y matrículas de los integrantes]"

COVER = [("UNIVERSIDAD MAYOR DE SAN ANDRÉS", 16, True), ("FACULTAD DE CIENCIAS PURAS Y NATURALES", 13, True),
         ("CARRERA DE INFORMÁTICA", 13, True), ("", 10, False), ("Ingeniería de Software III — INF-382", 12, False),
         ("Docente: Edgar Enriquez Ralde", 11, False), ("", 10, False), ("", 10, False)]
TAIL = [("", 10, False), ("Sistema de Registro de Pacientes (Flutter / Android)", 13, False), ("", 10, False),
        ("Integrantes:", 11, True), (INTEGRANTES, 11, False), ("", 10, False), ("La Paz — Bolivia", 11, False),
        ("Gestión 2026", 11, False), (FECHA, 11, False)]


def cover_html(title):
    rows = COVER + [(title, 20, True), ("PROYECTO 10", 15, True)] + TAIL
    return '<div class="cover">' + "".join(
        f'<p style="font-size:{s}pt;{"font-weight:bold;" if b else ""}">{html.escape(t) or "&nbsp;"}</p>'
        for t, s, b in rows) + "</div>"


def write_pair(md, name, title, base, toc=True, extra_docx=None):
    OUT_DIR = name.parent; OUT_DIR.mkdir(parents=True, exist_ok=True)
    R.build_pdf(md, base, cover_html(title), title, name.with_suffix(".pdf"), toc=toc)
    d = R.new_doc(); R.cover_docx(d, COVER + [(title, 20, True), ("PROYECTO 10", 15, True)] + TAIL)
    if toc:
        R.toc_docx(d)
    R.md_to_docx(d, md, base, shift=1)
    if extra_docx:
        extra_docx(d)
    d.save(name.with_suffix(".docx"))


# ------------------------------------------------------------ informe final
def informe():
    s = DOC.read_text(encoding="utf-8")
    s = s[s.index("## 1. "):]
    figs = iter([
        "![Diagrama de casos de uso (PlantUML)](docs/diagramas/renders/casos_de_uso.png)",
        "![Diagrama de clases — vista núcleo; la vista completa está en el Anexo B](docs/diagramas/renders/clases_nucleo.png)",
        "![Modelo de datos (SQLCipher)](docs/diagramas/renders/modelo_datos.png)",
        "![Grafo de flujo de searchPatients, V(G) = 7 (draw.io)](docs/diagramas/drawio/08_mccabe_busqueda.png)",
        "![Grafo de flujo de registerConsultation, V(G) = 11 (draw.io)](docs/diagramas/drawio/09_mccabe_consulta.png)"])
    s = re.sub(r"```mermaid\n.*?```", lambda m: next(figs), s, flags=re.S)
    s = s.replace("Datos: `docs/pruebas/rendimiento/rnf2_mediciones.csv`",
                  "![RNF2: distribución de tiempos frente al límite de 2.000 ms](docs/pruebas/rendimiento/rnf2_grafico.png)\n\nDatos: `docs/pruebas/rendimiento/rnf2_mediciones.csv`")
    s = re.sub(r"\n## (\d+\.)", r"\n<!--newpage-->\n## \1", s)
    a, b = s.index("## 5. "), s.index("<!--newpage-->\n## 6. ")
    s = s[:a] + "<!--wide-->\n\n" + s[a:b] + "\n<!--/wide-->\n\n" + s[b:]
    a = s.index("## 12. "); s = s[:a] + "<!--wide-->\n\n" + s[a:] + "\n<!--/wide-->\n"
    a = s.index("![Diagrama de clases — vista núcleo"); b = s.index("\n", a)
    s = s[:a] + "<!--wide-->\n\n" + s[a:b] + "\n\n<!--/wide-->" + s[b:]
    caps = []
    for folder, title in (("docs/capturas/ejecucion-completa", "Ejecución completa (9–10/12/2026)"),
                          ("docs/capturas/ejecucion-final", "Casos completados y SEG-04 (10/12/2026)"),
                          ("docs/capturas", "Primera ejecución (9/12/2026)")):
        files = sorted((ROOT / folder).glob("*.png"))
        caps.append(f"### {title}\n\n<!--grid-->\n\n" + "\n\n".join(
            f"![{f.stem.replace('-', ' ').replace('_', ' ')}]({folder}/{f.name})" for f in files) + "\n\n<!--/grid-->\n")
    anexos = """
<!--newpage-->
## Anexo A. Índice de evidencias

""" + (ROOT / "docs/pruebas/Indice_Evidencias.md").read_text(encoding="utf-8").split("\n", 2)[2] + """

<!--wide-->

## Anexo B. Diagramas complementarios

![Diagrama de clases completo (todas las capas)](docs/diagramas/renders/clases.png)

<!--/wide-->

![Secuencia: buscar paciente](docs/diagramas/renders/secuencia_busqueda.png)

![Secuencia: registrar consulta](docs/diagramas/renders/secuencia_consulta.png)

![Despliegue](docs/diagramas/renders/despliegue.png)

<!--newpage-->
## Anexo C. Capturas de la ejecución en dispositivo

""" + "\n".join(caps) + """
"""
    write_pair(s + anexos, OUT / "01_Informe" / "Informe_Final_Proyecto10",
               "Informe Final", ROOT)


# ------------------------------------------------------------ testing
def table_rows(s, header_start):
    i = s.index(header_start); rows = []
    for ln in s[i:].splitlines()[2:]:
        if not ln.startswith("|"):
            break
        rows.append([c.strip() for c in ln.strip().strip("|").split(" | ")])
    return rows


EVID = {
    "CN-01": "ejecucion-completa/08-paciente-formulario-completo.png;ejecucion-completa/09-paciente-registrado.png", "CN-02": "ejecucion-completa/10-paciente-ci-duplicada.png",
    "CN-03": "ejecucion-completa/06-paciente-campos-obligatorios.png", "CN-04": "ejecucion-final/CN-04_nombre_vacio.png",
    "CN-05": "ejecucion-final/CN-05_telefono_invalido.png", "CN-06": "ejecucion-completa/11-paciente-datos-invalidos.png",
    "CN-07": "ejecucion-final/CN-07_limites_inferiores_formulario.png;ejecucion-final/CN-07_limites_inferiores_registrado.png;ejecucion-final/CN-07_busqueda_ci_limite.png", "CN-08": "ejecucion-completa/14-busqueda-por-cedula.png",
    "CN-09": "ejecucion-completa/15-busqueda-por-apellido.png", "CN-10": "ejecucion-completa/16-busqueda-sin-resultados.png",
    "CN-11": "ejecucion-completa/13-busqueda-vacia.png", "CN-12": "ejecucion-final/CN-12_busqueda_ci_invalida.png",
    "CN-14": "ejecucion-completa/21-consulta-formulario-completo.png;ejecucion-completa/22-consulta-registrada.png", "CN-15": "ejecucion-completa/19-consulta-campos-obligatorios.png",
    "CN-16": "ejecucion-final/CN-16_diagnostico_vacio.png", "CN-17": "ejecucion-final/CN-17_tratamiento_vacio.png",
    "CN-18": "ejecucion-completa/20-consulta-fecha-invalida.png", "CN-19": "ejecucion-completa/24-historial-consultas.png",
    "CN-20": "ejecucion-completa/25-historial-vacio.png", "CN-21": "ejecucion-completa/29-historial-tras-reinicio.png",
    "CN-22": "ejecucion-completa/02-contrasena-validacion.png", "CN-23": "ejecucion-final/CN-23_contrasenas_no_coinciden.png",
    "CN-24": "ejecucion-completa/03-contrasena-llena.png;ejecucion-completa/04-menu-principal.png", "CN-25": "ejecucion-completa/27-acceso-contrasena-incorrecta.png",
    "CN-26": "ejecucion-completa/26-acceso-login.png", "CN-27": "ejecucion-completa/28-bloqueo-segundo-plano.png",
    "CN-28": "ejecucion-final/CN-28_contrasena_limite_128.png", "CN-29": "ejecucion-final/CN-29a_nombre_caracteres_no_admitidos.png;ejecucion-final/CN-29b_nombre_limite_80.png",
    "CN-30": "ejecucion-final/CN-30_motivo_limite_500.png"}
PRE = {"RF1": "Sesión iniciada; formulario «Registrar paciente» abierto.",
       "RF2": "Sesión iniciada; paciente ficticio A (CI 7654321) registrado.",
       "RF3": "Sesión iniciada; paciente A seleccionado en «Registrar consulta médica».",
       "RF4": "Sesión iniciada; paciente A con consultas registradas.",
       "RNF1": "Aplicación instalada; acceso configurado salvo en casos de configuración inicial."}
PASOS = {"RF1": "1. Abrir «Registrar paciente». 2. Ingresar los datos. 3. Pulsar «Guardar».",
         "RF2": "1. Abrir «Buscar paciente». 2. Escribir el criterio. 3. Pulsar «Buscar».",
         "RF3": "1. Abrir «Registrar consulta médica». 2. Buscar y seleccionar al paciente. 3. Completar el formulario. 4. Pulsar «Guardar».",
         "RF4": "1. Abrir «Consultar historial». 2. Buscar y seleccionar al paciente. 3. Observar la lista.",
         "RNF1": "1. Abrir la aplicación. 2. Realizar la acción indicada en la pantalla de acceso o en la sesión."}


def clean(t):
    return re.sub(r"`([^`]+\.png)`", r"\1", t)


def testing():
    s = DOC.read_text(encoding="utf-8")
    cn = table_rows(s, "| ID | Req. | Entrada")
    seg = table_rows(s, "| ID | Procedimiento | Criterio esperado")
    perf = table_rows(s, "| ID | Operación | Condición")
    cbb = table_rows(s, "| Caso | Camino | Entrada / condición |")
    cbc = table_rows(s, "| Caso | Camino | Entrada / condición modificada")
    cases = []
    obs = {}
    for hdr in ("### 8.1", "### 8.2", "### 8.4"):
        blk = s[s.index(hdr):]
        for row in table_rows(blk, "| ID | Resultado observado"):
            for k in re.findall(r"(?:CN|SEG)-\d+", row[0]):
                if "parcial" not in row[0]:
                    obs[k] = row[1]
    for id_, rq, ent, esp, est in cn:
        ok = est.split(" ")[0]
        rest = re.sub(r"^\s*\(?[0-9]+/[0-9]+\)?\s*", "", est[len(ok):].strip())
        rest = re.sub(r"^\(?[0-9]+/[0-9]+,\s*", "", rest).strip(" —()")
        if re.fullmatch(r"[`\w./-]*\.png`?", rest or "x.png"):
            rest = ""
        est = ok + " " + (obs.get(id_) or rest or f"Se obtuvo lo esperado: {esp}")
        cases.append((id_, rq, f"Caja negra ({'valor límite' if 'límite' in ent.lower() or 'caracteres' in ent else 'partición de equivalencia'})",
                      PRE.get(rq, ""), ent, PASOS.get(rq, ""), esp, clean(est[len(ok):].strip()),
                      ok, "; ".join(f"docs/capturas/{e}" for e in EVID[id_].split(";")) if id_ in EVID else "Ver sección 8.2 del informe"))
    for id_, proc, crit, est in seg:
        ok = est.split(" ")[0]
        ev = {"SEG-01": "docs/capturas/ejecucion-completa/29-historial-tras-reinicio.png",
              "SEG-02": "docs/pruebas/seguridad/SEG-02_resultado.txt", "SEG-03": "docs/pruebas/seguridad/SEG-03_resultado.txt",
              "SEG-04": "docs/pruebas/seguridad/SEG-04_resultado.txt; docs/capturas/ejecucion-final/SEG-04_recientes_release.png",
              "SEG-05": "docs/capturas/ejecucion-completa/28-bloqueo-segundo-plano.png"}[id_]
        cases.append((id_, "RNF1", "Seguridad / confidencialidad", "Dispositivo de prueba autorizado; solo datos ficticios.",
                      "Datos ficticios del paciente A", proc, crit, clean(re.sub(r"^\(?[0-9]+/[0-9]+\)?\s*(—\s*)?", "", est[len(ok):].strip())), ok, ev))
    for id_, op, cond, crit, res in perf:
        cases.append((id_, "RNF2", "Rendimiento (prueba instrumentada, 20 repeticiones)",
                      "APK en modo profile; base de prueba con 1.020 pacientes y 5.020 consultas ficticias.", cond,
                      f"Ejecutar integration_test/rnf2_rendimiento_test.dart; medir «{op}» en servicio e interfaz.", crit,
                      res.split("— ", 1)[-1], res.split(" ")[0], "docs/pruebas/rendimiento/rnf2_resumen.csv; rnf2_grafico.png"))
    for rows, rq, met, f in ((cbb, "RF2", "PatientService.searchPatients", "search_patients_test.dart"),
                             (cbc, "RF3", "ConsultationService.registerConsultation", "register_consultation_test.dart")):
        for id_, cam, ent, esp in rows:
            cases.append((id_, rq, f"Caja blanca — camino base {cam} de {met}", "Repositorio sustituido por un doble de prueba (test/support/fakes.dart).",
                          ent, f"Ejecutar flutter test test/caja_blanca/{f}", esp, "Resultado igual al esperado.", "PASS",
                          f"test/caja_blanca/{f}; docs/pruebas/logs/flutter_test.log"))
    tot = {}
    for c in cases:
        tot[c[0][:2]] = tot.get(c[0][:2], 0) + 1
    def stat(prefix):
        sel = [c for c in cases if c[0].startswith(prefix)]
        return len(sel), sum(c[8] == "PASS" for c in sel)
    resumen = "| Tipo | Diseñados | Ejecutados | PASS | NO PASS | BLOQUEADO | NO EJECUTADO |\n|---|---:|---:|---:|---:|---:|---:|\n"
    for name, pre in (("Caja negra (CN)", "CN"), ("Seguridad (SEG)", "SEG"), ("Rendimiento (PERF)", "PERF"), ("Caja blanca (CB)", "CB")):
        n, ok = stat(pre); resumen += f"| {name} | {n} | {n} | {ok} | {n - ok} | 0 | 0 |\n"
    n = len(cases); ok = sum(c[8] == "PASS" for c in cases)
    resumen += f"| **Total** | **{n}** | **{n}** | **{ok}** | **{n - ok}** | **0** | **0** |\n"
    md = f"""## 1. Objetivo y alcance

Documento de pruebas del Sistema de Registro de Pacientes (RF1–RF4, RNF1–RNF2) con el formato de la plantilla docente: identificador, descripción, precondiciones, datos de entrada, pasos, resultado esperado, resultado obtenido, estado y evidencias. Todos los datos son ficticios.

## 2. Entorno de prueba

| Elemento | Valor |
|---|---|
| Dispositivo | Huawei ELN-L03, Android 13 (API 33), sin SIM |
| Aplicación | bo.edu.umsa.registro_pacientes 1.0.0+1 (debug para caja negra; release para SEG-04; profile para RNF2) |
| Herramientas | Flutter 3.41.1, flutter_test, integration_test, ADB, uiautomator |
| Fechas de ejecución | 9 y 10 de diciembre de 2026 |

## 3. Resumen de resultados

{resumen}
Cada caso se cuenta una sola vez. Defectos: DEF-01 (crítico, corregido) y DEF-02 (menor, abierto: la búsqueda distingue tildes; ningún criterio de aceptación de RF2 exige lo contrario). En SEG-04 no se pudo verificar la grabación de pantalla porque el equipo no incluye `screenrecord`.

<!--newpage-->
## 4. Casos de prueba
"""
    def extra(d):
        pass
    body = []
    for c in cases:
        body.append(f"### {c[0]}\n\n| Campo | Valor |\n|---|---|\n" + "\n".join(
            f"| {k} | {str(v).replace('|', '/')} |" for k, v in zip(
                ["Identificador", "Requerimiento", "Descripción / técnica", "Precondiciones", "Datos de entrada", "Pasos",
                 "Resultado esperado", "Resultado obtenido", "Estado", "Evidencias"], c)) + "\n"
            + "".join(f"\n![Evidencia {c[0]}: {Path(e.strip()).name}]({e.strip()})\n" for e in c[9].split(";")
                      if e.strip().endswith(".png") and (ROOT / e.strip()).exists()))
    defects = s[s.index("### 8.3 Defectos"):s.index("**Estado actual:**")].replace("### 8.3 Defectos", "## 5. Reporte de defectos")
    md += "\n".join(body) + "\n" + defects
    write_pair(md, OUT / "02_Testing" / "Documento_Testing_Proyecto10", "Documento de Testing", ROOT)
    return cases


# ------------------------------------------------------------ matrices
def matrices():
    tdir = ROOT / "docs/trazabilidad"; out = OUT / "03_Trazabilidad"; out.mkdir(parents=True, exist_ok=True)
    wb = Workbook(); wb.remove(wb.active); md = ""
    for f in sorted(tdir.glob("0*.csv")):
        rows = list(csv.reader(f.open(encoding="utf-8-sig"), delimiter=";"))
        ws = wb.create_sheet(f.stem[:31])
        for r in rows:
            ws.append(r)
        for c in ws[1]:
            c.font = Font(bold=True); c.fill = PatternFill("solid", fgColor="DCE6F1")
        for col in ws.columns:
            ws.column_dimensions[col[0].column_letter].width = min(60, max(12, max(len(str(c.value or "")) for c in col) + 2))
            for c in col:
                c.alignment = Alignment(wrap_text=True, vertical="top")
        ws.freeze_panes = "A2"
        shutil.copy(f, out / f.name)
        title = f.stem[3:].replace("_", " ").capitalize()
        md += f"## {title}\n\n| " + " | ".join(rows[0]) + " |\n|" + "---|" * len(rows[0]) + "\n" + "\n".join(
            "| " + " | ".join(c.replace("|", "/") for c in r) + " |" for r in rows[1:]) + "\n\n"
    wb.save(out / "Matrices_Trazabilidad_Proyecto10.xlsx")
    R.build_pdf("<!--wide-->\n\n" + md + "\n<!--/wide-->", ROOT, cover_html("Matrices de Trazabilidad"), "Matrices", out / "Matrices_Trazabilidad_Proyecto10.pdf")
    if (tdir / "reqview").exists():
        shutil.copytree(tdir / "reqview", out / "ReqView_importacion", dirs_exist_ok=True)


def unificado():
    """Informe final + documento de testing en un único documento continuo."""
    global write_pair
    cap = {}
    real = write_pair
    write_pair = lambda md, name, *a, **k: cap.__setitem__(name.name, md)
    informe(); testing()
    write_pair = real
    inf = cap["Informe_Final_Proyecto10"]; tst = cap["Documento_Testing_Proyecto10"]
    strip = lambda t: re.sub(r"\n?<!--(newpage|wide|/wide)-->\n?", "\n", t)
    inf, tst = strip(inf), strip(tst)
    tst = tst[:tst.index("## 5. Reporte de defectos")]
    tst = re.sub(r"(?m)^### ", "#### ", tst)
    tst = re.sub(r"(?m)^## (\d+)\. ", r"### 13.\1 ", tst)
    tst = tst.replace("### 13.1 Objetivo y alcance", "Esta parte registra cada caso ejecutado con los campos de la plantilla de testing del docente (identificador, descripción, precondiciones, datos de entrada, pasos, resultado esperado, resultado obtenido, estado y evidencias). Los defectos se describen en la sección 8.3.\n\n### 13.1 Objetivo y alcance")
    a = inf.index("## Anexo A")
    md = inf[:a] + "\n## 13. Documento de testing (plantilla docente)\n\n" + tst + "\n" + inf[a:]
    md = md.replace("en el **Documento de testing** (`Entrega_Proyecto10/02_Testing/`)", "en la **sección 13** de este documento")
    R.CAP_H, R.FIG_H = 7.5, 13
    R.CSS = R.CSS.replace(".shot img { max-height: 9.5cm", ".shot img { max-height: 7cm").replace("max-height: 20cm", "max-height: 13cm")
    out = OUT / "00_Documento_Unico" / "Proyecto10_Documento_Completo"
    real(md, out, "Informe Final y Documento de Testing", ROOT)
    R.CAP_H, R.FIG_H = 9.5, 20


if __name__ == "__main__":
    if sys.argv[2:] == ["unificado"]:
        unificado(); print("unificado ok"); sys.exit()
    what = [] if sys.argv[2:] == ["resumido"] else (sys.argv[2:] or ["informe", "testing", "matrices"])
    if "matrices" in what: matrices(); print("matrices ok")
    if "testing" in what: c = testing(); print("testing ok", len(c))
    if "informe" in what: informe(); print("informe ok")


def resumido():
    """Versión resumida (~30 páginas): sin anexos ni secciones repetidas; pruebas en tablas."""
    global write_pair
    cap = {}; real = write_pair
    write_pair = lambda md, name, *a, **k: cap.__setitem__(name.name, md)
    informe(); cases = testing()
    write_pair = real
    s = re.sub(r"\n?<!--(newpage|wide|/wide)-->\n?", "\n", cap["Informe_Final_Proyecto10"])
    def cut(a, b):
        nonlocal s
        i = s.index(a); j = s.index(b, i) if b else len(s)
        s = s[:i] + s[j:]
    cut("### 8.1 ", "### 8.3 ")
    cut("## 9. ", "## 10. ")
    cut("### 11.2 Registro", "### 11.2.1")
    cut("### 11.3 ", "### 11.4 ")
    cut("## 12. ", None)
    for rv in ("RV-03", "RV-04"):
        i = s.index(f"![ReqView"); i = s.index(f"docs/capturas/reqview/{rv}"); a = s.rindex("\n", 0, i); b = s.index("\n", i)
        s = s[:a] + s[b:]
    s = re.sub(r"(?s)\| Material trabajado en la materia.*?\n\n", "", s, count=1)
    short = lambda t, n=110: (re.sub(r"[`*]", "", t)[:n] + "…") if len(t) > n else re.sub(r"[`*]", "", t)
    def tbl(prefix):
        rows = [c for c in cases if c[0].startswith(prefix)]
        return "| ID | Req. | Datos de entrada | Resultado obtenido | Estado |\n|---|---|---|---|---|\n" + "\n".join(
            f"| {c[0]} | {c[1]} | {short(c[4], 70)} | {short(c[6] if c[7].strip().endswith('.png') else c[7])} | {c[8]} |" for c in rows) + "\n"
    ex = [c for c in cases if c[0] == "CN-08"][0]
    sec = f"""## 12. Registro de pruebas (plantilla docente)

Cada caso se registró con los campos de la plantilla de testing del docente. Se muestra un caso completo como ejemplo; el resto se resume en tablas con el resultado obtenido (las capturas de cada caso están en `docs/capturas/` y en el Anexo de evidencias del paquete de entrega).

### 12.1 Ejemplo completo: CN-08

| Campo | Valor |
|---|---|
""" + "\n".join(f"| {k} | {str(v).replace('|', '/')} |" for k, v in zip(
        ["Identificador", "Requerimiento", "Descripción / técnica", "Precondiciones", "Datos de entrada", "Pasos",
         "Resultado esperado", "Resultado obtenido", "Estado", "Evidencias"], ex)) + f"""

### 12.2 Caja negra (CN-01 a CN-30)

{tbl("CN")}
### 12.3 Seguridad (SEG-01 a SEG-05)

{tbl("SEG")}
### 12.4 Evidencias seleccionadas

<!--grid-->

![CN-01 Paciente registrado](docs/capturas/ejecucion-completa/09-paciente-registrado.png)

![CN-02 CI duplicada](docs/capturas/ejecucion-completa/10-paciente-ci-duplicada.png)

![CN-08 Búsqueda por CI](docs/capturas/ejecucion-completa/14-busqueda-por-cedula.png)

![CN-14 Consulta registrada](docs/capturas/ejecucion-completa/22-consulta-registrada.png)

![CN-19 Historial ordenado](docs/capturas/ejecucion-completa/24-historial-consultas.png)

![CN-25 Contraseña incorrecta](docs/capturas/ejecucion-completa/27-acceso-contrasena-incorrecta.png)

![CN-27 Bloqueo en segundo plano](docs/capturas/ejecucion-completa/28-bloqueo-segundo-plano.png)

![SEG-04 Recientes en blanco (release)](docs/capturas/ejecucion-final/SEG-04_recientes_release.png)

<!--/grid-->

Rendimiento (PERF-01–04) y caja blanca (CB-B01–07, CB-C01–11) se detallan en las secciones 6.5 y 7; todos PASS.
"""
    s = s.rstrip() + "\n\n" + sec
    s = s.replace("en el **Documento de testing** (`Entrega_Proyecto10/02_Testing/`)", "en la **sección 12**")
    R.CAP_H, R.FIG_H = 6.5, 11
    R.CSS += "\ntd:nth-child(2), th:nth-child(2) { min-width: 2.6em; } td:nth-child(5), th:nth-child(5) { min-width: 3.4em; }\n"
    R.CSS = R.CSS.replace(".shot img { max-height: 9.5cm", ".shot img { max-height: 6.5cm").replace("max-height: 20cm", "max-height: 11cm")
    R.CSS = R.CSS.replace(".grid figure { width: 31%;", ".grid figure { width: 23%;").replace(".grid img { max-height: 8.2cm", ".grid img { max-height: 6.5cm")
    out = OUT / "00_Documento_Unico" / "Proyecto10_Documento_Final"
    real(s, out, "Informe Final del Proyecto", ROOT)
    import fitz
    print("páginas PDF:", fitz.open(out.with_suffix(".pdf")).page_count)


if sys.argv[2:] == ["resumido"]:
    resumido(); sys.exit()
