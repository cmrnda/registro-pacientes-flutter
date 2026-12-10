"""Presentación de defensa (11 diapositivas) con resultados reales. Uso: python generar_presentacion.py <raíz>"""
import sys
from pathlib import Path
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.util import Cm, Pt

ROOT = Path(sys.argv[1]); OUT = ROOT / "Entrega_Proyecto10/09_Presentacion"; OUT.mkdir(parents=True, exist_ok=True)
AZUL = RGBColor(0x0B, 0x3A, 0x6E)
p = Presentation(); p.slide_width, p.slide_height = Cm(33.867), Cm(19.05)


def slide(title, bullets=(), img=None, table=None, img_w=None):
    s = p.slides.add_slide(p.slide_layouts[6])
    tb = s.shapes.add_textbox(Cm(1.5), Cm(0.8), Cm(31), Cm(2)).text_frame
    tb.text = title; r = tb.paragraphs[0].runs[0]; r.font.size = Pt(30); r.font.bold = True; r.font.color.rgb = AZUL
    left_w = Cm(14) if (img or table) else Cm(30)
    if bullets:
        tf = s.shapes.add_textbox(Cm(1.5), Cm(3.2), left_w, Cm(14)).text_frame; tf.word_wrap = True
        for i, b in enumerate(bullets):
            para = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
            para.text = "• " + b; para.font.size = Pt(17); para.space_after = Pt(8)
    if img:
        x = Cm(16.5) if bullets else Cm(1.5)
        w = img_w or (Cm(16) if bullets else Cm(30))
        pic = s.shapes.add_picture(str(ROOT / img), x, Cm(3.2), width=w)
        if pic.height > Cm(15.3):
            ratio = Cm(15.3) / pic.height; pic.height = Cm(15.3); pic.width = int(pic.width * ratio)
    if table:
        rows, cols = len(table), len(table[0])
        x = Cm(16.5) if bullets else Cm(1.5)
        t = s.shapes.add_table(rows, cols, x, Cm(3.4), Cm(16 if bullets else 30), Cm(0.9 * rows)).table
        for i, row in enumerate(table):
            for j, v in enumerate(row):
                c = t.cell(i, j); c.text = str(v)
                for para in c.text_frame.paragraphs:
                    para.font.size = Pt(13 if bullets else 15); para.font.bold = i == 0
    return s


s = slide("Proyecto 10 — Sistema de Registro de Pacientes",
          ["Ingeniería de Software III (INF-382) — UMSA, FCPN, Carrera de Informática",
           "Docente: Edgar Enriquez Ralde · Gestión 2026",
           "Integrantes: [completar]",
           "Aplicación Android (Flutter) para registrar pacientes, buscar, registrar consultas y consultar historial"])
slide("Requerimientos", ["RF1 Registrar paciente", "RF2 Buscar paciente (CI exacta o nombre parcial)",
                         "RF3 Registrar consulta médica", "RF4 Consultar historial",
                         "RNF1 Confidencialidad: contraseña PBKDF2, base SQLCipher, FLAG_SECURE, bloqueo",
                         "RNF2 Rendimiento: cada operación < 2 s"], img="docs/diagramas/renders/casos_de_uso.png")
slide("Arquitectura y clases", ["Capas: presentación (screens), lógica (services), persistencia (repositories), modelo",
                                "AppException centraliza mensajes de validación",
                                "AuthService + DatabaseService garantizan RNF1"],
      img="docs/diagramas/renders/clases_nucleo.png")
slide("Trazabilidad (requerimiento → caso de uso → clase → prueba)", table=[
    ["Req.", "CU", "Clase / método", "Pruebas", "Estado"],
    ["RF1", "CU-01", "PatientService.registerPatient", "CN-01..07, 29", "PASS"],
    ["RF2", "CU-02", "PatientService.searchPatients", "CN-08..13, CB-B01..07", "PASS · DEF-02"],
    ["RF3", "CU-03", "ConsultationService.registerConsultation", "CN-14..18, 30, CB-C01..11", "PASS"],
    ["RF4", "CU-04", "ConsultationService.getPatientHistory", "CN-19..21", "PASS"],
    ["RNF1", "CU-00, 05", "AuthService, DatabaseService, MainActivity", "CN-22..28, SEG-01..05", "PASS"],
    ["RNF2", "CU-01..04", "Servicios y repositorios", "PERF-01..04", "PASS"]])
slide("Caja blanca — searchPatients", ["N = 16, E = 21, P = 6, R = 7", "V(G) = R = E − N + 2 = P + 1 = 7",
                                         "7 caminos base → CB-B01..07: 7/7 PASS", "Cobertura de líneas del método: 100 %"],
      img="docs/diagramas/drawio/08_mccabe_busqueda.png", img_w=Cm(12))
slide("Caja blanca — registerConsultation", ["N = 20, E = 29, P = 10, R = 11", "V(G) = 11 por los tres métodos",
                                               "|| descompuesto y try/catch como decisión", "11 caminos base → CB-C01..11: 11/11 PASS"],
      img="docs/diagramas/drawio/09_mccabe_consulta.png", img_w=Cm(12))
slide("Caja negra y seguridad", ["30 casos CN ejecutados en Huawei ELN-L03 (Android 13): 30 PASS",
                                 "Particiones de equivalencia y valores límite",
                                 "SEG-02: base cifrada, sqlite3 «file is not a database»",
                                 "SEG-04 (release): captura bloqueada, recientes en blanco"],
      img="docs/capturas/ejecucion-final/SEG-04_recientes_release.png", img_w=Cm(8))
slide("Rendimiento (RNF2)", ["1.020 pacientes y 5.020 consultas ficticias", "20 repeticiones por escenario, modo profile",
                             "Peor caso en interfaz: 142,1 ms (historial)", "Todos los escenarios < 2.000 ms → PASS"],
      img="docs/pruebas/rendimiento/rnf2_grafico.png")
slide("Defectos", table=[["ID", "Descripción", "Severidad", "Estado"],
                         ["DEF-01", "No abría la base cifrada en Android (PRAGMA con execute)", "Crítica", "Corregido"],
                         ["DEF-02", "Búsqueda distingue tildes («Maria» ≠ «María»)", "Menor", "Abierto (usabilidad)"]])
slide("Resultados", table=[["Tipo", "Ejecutados", "PASS", "NO PASS"], ["Caja negra", 30, 30, 0], ["Seguridad", 5, 5, 0],
                           ["Rendimiento", 4, 4, 0], ["Caja blanca", 18, 18, 0], ["Total", 57, 57, 0]])
slide("Conclusiones y limitaciones", ["RF1–RF4 y RNF1–RNF2 implementados y verificados con evidencia",
                                      "Limitaciones: grabación de pantalla no verificable en el equipo; un solo dispositivo; DEF-02 abierto",
                                      "Proyecto ReqView: archivos de importación listos, falta verificación manual",
                                      "Software académico; no validado para datos clínicos reales"])
p.save(OUT / "Presentacion_Proyecto10.pptx"); print("ok", len(p.slides))
