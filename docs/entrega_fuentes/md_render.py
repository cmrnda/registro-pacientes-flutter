"""Convierte un Markdown sencillo (títulos, párrafos, listas, tablas, código,
imágenes) a HTML imprimible (PDF con Chrome) y a DOCX (python-docx)."""
import base64, html, re, subprocess
from pathlib import Path
import markdown
from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

CAP_H, FIG_H = 9.5, 20
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

CSS = """
@page { size: Letter; margin: 2.5cm 2.2cm 2.2cm 2.5cm;
  @bottom-center { content: counter(page); font: 9pt Arial; color: #555; } }
@page :first { @bottom-center { content: none; } }
body { font: 10.5pt/1.45 Arial, sans-serif; color: #111; }
h1 { font-size: 17pt; color: #0B3A6E; border-bottom: 2px solid #0B3A6E; padding-bottom: 4px; }
h2 { font-size: 14pt; color: #0B3A6E; page-break-after: avoid; margin-top: 22px; border-bottom: 1px solid #9DB4CF; padding-bottom: 3px; }
h3 { font-size: 12pt; color: #1F4E79; page-break-after: avoid; }
h4 { font-size: 11pt; page-break-after: avoid; }
table { border-collapse: collapse; width: 100%; margin: 8px 0 12px; font-size: 8.6pt; page-break-inside: auto; }
tr { page-break-inside: avoid; }
th { background: #DCE6F1; text-align: left; }
td:first-child, th:first-child { white-space: nowrap; }
th, td { border: 1px solid #9AA9BA; padding: 3px 5px; vertical-align: top; word-break: break-word; }
code { font: 8.6pt Consolas, monospace; background: #F1F3F5; padding: 0 2px; }
pre { background: #F6F8FA; border: 1px solid #D0D7DE; padding: 6px; font-size: 8pt; white-space: pre-wrap; page-break-inside: avoid; }
pre code { background: none; }
figure { text-align: center; margin: 10px 0 14px; page-break-inside: avoid; }
figure img { max-width: 100%; max-height: 20cm; }
figcaption { font-size: 9pt; color: #333; margin-top: 4px; }
.cover { text-align: center; page-break-after: always; padding-top: 1cm; }
.cover h1 { page-break-before: avoid; border: none; font-size: 22pt; }
.cover p { margin: 4px 0; }
.toc { page-break-after: always; }
.toc h2 { page-break-before: avoid; }
.toc ol { list-style: none; padding-left: 0; } .toc li { margin: 2px 0; } .toc li.l3 { padding-left: 18px; font-size: 9.5pt; }
.wide { page: wide; } @page wide { size: Letter landscape; margin: 1.8cm 2cm; }
.wide table { font-size: 8.2pt; } .wide figure img { max-height: 15.5cm; }
.toc li { display: flex; } .toc li a { flex: 1; color: #111; text-decoration: none; border-bottom: 1px dotted #999; margin-right: 6px; }
.shot img { max-height: 9.5cm; border: 1px solid #ccc; }
.grid { display: flex; flex-wrap: wrap; gap: 8px; justify-content: center; }
.grid figure { width: 31%; margin: 4px 0; } .grid img { max-height: 8.2cm; border: 1px solid #ccc; }
h2.newpage { page-break-before: always; }
.case { page-break-inside: avoid; margin-bottom: 14px; }
.case td:first-child { width: 28%; background: #F3F6FA; font-weight: bold; }
"""

FIG = re.compile(r"^!\[(.*?)\]\((.*?)\)\s*$")


def slug(t, i):
    return f"s{i}"


def to_html(md_text, base: Path, cover_html="", toc=True, title="Documento", pages=None):
    pages = pages or {}
    lines = md_text.splitlines()
    out, fig, heads, n = [], 0, [], 0
    newpage = False
    for ln in lines:
        st = ln.strip()
        if st in ("<!--wide-->", "<!--grid-->"):
            out.append(f'\n<div class="{st[4:-3]}" markdown="1">\n'); continue
        if st in ("<!--/wide-->", "<!--/grid-->"):
            out.append("\n</div>\n"); continue
        if st == "<!--newpage-->":
            newpage = True; continue
        if ln.strip() == "<!--grid-->":
            imgs = []
            i += 1
            while i < len(lines) and lines[i].strip() != "<!--/grid-->":
                mm = FIG.match(lines[i].strip())
                if mm:
                    imgs.append(mm)
                i += 1
            i += 1
            from PIL import Image
            cols = 4
            t = d.add_table(rows=(len(imgs) + cols - 1) // cols, cols=cols)
            for k, mm in enumerate(imgs):
                fig += 1
                cell = t.cell(k // cols, k % cols); cp = cell.paragraphs[0]; cp.alignment = WD_ALIGN_PARAGRAPH.CENTER
                img = base / mm.group(2); w, h = Image.open(img).size
                cp.add_run().add_picture(str(img), height=Cm(min(7.5, 3.8 * h / w)))
                c2 = cell.add_paragraph(); c2.alignment = WD_ALIGN_PARAGRAPH.CENTER
                r = c2.add_run(f"Figura {fig}. "); r.bold = True; r.font.size = Pt(7.5)
                c2.add_run(mm.group(1)).font.size = Pt(7.5)
            continue
        m = FIG.match(ln.strip())
        if m:
            fig += 1
            p = (base / m.group(2)).resolve()
            data = base64.b64encode(p.read_bytes()).decode()
            mime = "image/png" if p.suffix.lower() == ".png" else "image/svg+xml"
            cls = ' class="shot"' if "capturas" in m.group(2) else ""
            out.append(f'\n<figure{cls}><img src="data:{mime};base64,{data}"/>'
                       f"<figcaption><b>Figura {fig}.</b> {html.escape(m.group(1))}</figcaption></figure>\n")
            continue
        h = re.match(r"^(#{2,3}) (.+)$", ln)
        if h:
            n += 1
            heads.append((len(h.group(1)), h.group(2), f"s{n}"))
            out.append(f'{h.group(1)} {h.group(2)} {{#s{n}{" .newpage" if newpage else ""}}}'); newpage = False
            continue
        out.append(ln)
    body = markdown.markdown("\n".join(out), extensions=["tables", "fenced_code", "attr_list", "sane_lists", "md_in_html"])
    toc_html = ""
    if toc:
        def plain(t):
            return html.escape(re.sub(r"[`*]", "", t))
        items = "".join(f'<li class="l{l}"><a href="#{a}">{plain(t)}</a><span>{pages.get(a, "")}</span></li>' for l, t, a in heads)
        toc_html = f'<div class="toc"><h2>Índice</h2><ol>{items}</ol></div>'
    to_html.heads = heads
    return (f"<!DOCTYPE html><html lang='es'><head><meta charset='utf-8'><title>{html.escape(title)}</title>"
            f"<style>{CSS}</style></head><body>{cover_html}{toc_html}{body}</body></html>")


def html_to_pdf(html_path: Path, pdf_path: Path):
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={pdf_path}", html_path.resolve().as_uri()],
                   check=True, capture_output=True, timeout=240)


# ---------------------------------------------------------------- DOCX
INLINE = re.compile(r"(\*\*.+?\*\*|`[^`]+`|\[[^\]]+\]\([^)]+\)|<[^>]+>)")


def add_runs(par, text, size=None, bold=False):
    for part in INLINE.split(text):
        if not part:
            continue
        if part.startswith("**") and part.endswith("**"):
            r = par.add_run(part[2:-2]); r.bold = True
        elif part.startswith("`") and part.endswith("`"):
            r = par.add_run(part[1:-1]); r.font.name = "Consolas"; r.font.size = Pt(8.5)
        elif part.startswith("[") and "](" in part:
            r = par.add_run(part[1:part.index("](")])
        elif part.startswith("<") and part.endswith(">"):
            r = par.add_run(part[1:-1])
        else:
            r = par.add_run(part)
        if bold:
            r.bold = True
        if size and not r.font.size:
            r.font.size = size


def field(par, instr):
    r = par.add_run()
    for tag, txt in (("begin", None), (None, instr), ("separate", None), (None, "Actualice el campo (F9)"), ("end", None)):
        if tag:
            e = OxmlElement("w:fldChar"); e.set(qn("w:fldCharType"), tag); r._r.append(e)
        elif txt == instr:
            e = OxmlElement("w:instrText"); e.set(qn("xml:space"), "preserve"); e.text = instr; r._r.append(e)
        else:
            e = OxmlElement("w:t"); e.text = txt; r._r.append(e)


def shade(cell, color):
    tcPr = cell._tc.get_or_add_tcPr(); s = OxmlElement("w:shd")
    s.set(qn("w:val"), "clear"); s.set(qn("w:color"), "auto"); s.set(qn("w:fill"), color); tcPr.append(s)


def new_doc():
    d = Document()
    sec = d.sections[0]
    sec.page_width, sec.page_height = Cm(21.59), Cm(27.94)
    sec.left_margin = Cm(2.5); sec.right_margin = Cm(2.2); sec.top_margin = Cm(2.5); sec.bottom_margin = Cm(2.2)
    st = d.styles["Normal"]; st.font.name = "Arial"; st.font.size = Pt(10.5)
    for s, sz in (("Heading 1", 16), ("Heading 2", 14), ("Heading 3", 12), ("Heading 4", 11)):
        d.styles[s].font.name = "Arial"; d.styles[s].font.size = Pt(sz); d.styles[s].font.color.rgb = RGBColor(0x0B, 0x3A, 0x6E)
    fp = sec.footer.paragraphs[0]; fp.alignment = WD_ALIGN_PARAGRAPH.CENTER; field(fp, "PAGE")
    sec.different_first_page_header_footer = True
    return d


def cover_docx(d, lines):
    for i, (t, sz, b) in enumerate(lines):
        p = d.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(t); r.font.size = Pt(sz); r.bold = b
    d.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


def toc_docx(d):
    d.add_heading("Índice", 1)
    field(d.add_paragraph(), 'TOC \\o "1-3" \\h \\z \\u')
    d.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


def md_to_docx(d, md_text, base: Path, shift=0):
    lines = md_text.splitlines(); i = 0; fig = 0
    while i < len(lines):
        ln = lines[i]
        if ln.startswith("```"):
            j = i + 1
            while j < len(lines) and not lines[j].startswith("```"):
                j += 1
            p = d.add_paragraph(); r = p.add_run("\n".join(lines[i + 1:j])); r.font.name = "Consolas"; r.font.size = Pt(8)
            i = j + 1; continue
        m = FIG.match(ln.strip())
        if m:
            fig += 1
            p = d.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            from PIL import Image
            img = base / m.group(2)
            w, h = Image.open(img).size
            maxh = CAP_H if "capturas" in m.group(2) else FIG_H
            avail = (d.sections[-1].page_width - d.sections[-1].left_margin - d.sections[-1].right_margin) / 360000 - 0.5
            width = min(avail, avail if w / h > avail / maxh else maxh * w / h)
            p.add_run().add_picture(str(img), width=Cm(width))
            c = d.add_paragraph(); c.alignment = WD_ALIGN_PARAGRAPH.CENTER
            r = c.add_run(f"Figura {fig}. "); r.bold = True; r.font.size = Pt(9)
            c.add_run(m.group(1)).font.size = Pt(9)
            i += 1; continue
        h = re.match(r"^(#{1,4}) (.+)$", ln)
        if h:
            lvl = max(1, len(h.group(1)) - shift)
            hp = d.add_heading(level=min(lvl, 4)); add_runs(hp, h.group(2))
            i += 1; continue
        if ln.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in re.split(r"(?<!\\)\|", lines[i].strip())[1:-1]]
                if not all(re.fullmatch(r":?-{3,}:?", c) for c in cells):
                    rows.append(cells)
                i += 1
            ncol = max(len(r) for r in rows)
            t = d.add_table(rows=len(rows), cols=ncol); t.style = "Table Grid"
            for ri, row in enumerate(rows):
                for ci in range(ncol):
                    cell = t.cell(ri, ci); cell.text = ""
                    add_runs(cell.paragraphs[0], row[ci] if ci < len(row) else "", size=Pt(8), bold=(ri == 0))
                    if ri == 0:
                        shade(cell, "DCE6F1")
            d.add_paragraph(); continue
        b = re.match(r"^(\s*)([-*]|\d+\.) (.+)$", ln)
        if b:
            p = d.add_paragraph(style="List Bullet" if b.group(2) in "-*" else "List Number")
            add_runs(p, b.group(3)); i += 1; continue
        if ln.strip() in ("---", ""):
            i += 1; continue
        if ln.strip() in ("<!--wide-->", "<!--/wide-->"):
            from docx.enum.section import WD_SECTION
            land = ln.strip() == "<!--wide-->"
            sec = d.add_section(WD_SECTION.NEW_PAGE)
            sec.orientation = WD_ORIENT.LANDSCAPE if land else WD_ORIENT.PORTRAIT
            W, H = Cm(21.59), Cm(27.94)
            sec.page_width, sec.page_height = (H, W) if land else (W, H)
            i += 1; continue
        if ln.strip() == "<!--newpage-->":
            d.add_paragraph().add_run().add_break(WD_BREAK.PAGE); i += 1; continue
        if ln.strip().startswith("<"):
            i += 1; continue
        para = [ln.strip()]; i += 1
        while i < len(lines) and lines[i].strip() and not re.match(r"^(#|\||```|!\[|\s*[-*] |\s*\d+\. )", lines[i]):
            para.append(lines[i].strip()); i += 1
        add_runs(d.add_paragraph(), " ".join(para))


def case_table_docx(d, title, fields):
    d.add_heading(title, 3)
    t = d.add_table(rows=len(fields), cols=2); t.style = "Table Grid"
    for r, (k, v) in enumerate(fields):
        t.cell(r, 0).text = ""; add_runs(t.cell(r, 0).paragraphs[0], k, size=Pt(8.5), bold=True); shade(t.cell(r, 0), "F3F6FA")
        t.cell(r, 1).text = ""; add_runs(t.cell(r, 1).paragraphs[0], v, size=Pt(8.5))
        t.cell(r, 0).width = Cm(4.5); t.cell(r, 1).width = Cm(12)
    d.add_paragraph()


def build_pdf(md_text, base, cover, title, pdf_path: Path, toc=True):
    """Dos pasadas: genera el PDF, localiza la página de cada título y vuelve a
    generar el índice con los números de página reales."""
    import fitz
    hp = pdf_path.with_suffix(".tmp.html")
    pages = {}
    for _ in range(2):
        hp.write_text(to_html(md_text, base, cover, toc=toc, title=title, pages=pages), encoding="utf-8")
        html_to_pdf(hp, pdf_path)
        doc = fitz.open(pdf_path); heads = to_html.heads; pages = {}
        start = 2
        for lvl, t, a in heads:
            txt = re.sub(r"[`*]", "", t).strip()[:40]
            for pno in range(start, doc.page_count):
                if doc[pno].search_for(txt):
                    pages[a] = pno + 1; start = pno; break
        doc.close()
    hp.unlink()
