#!/usr/bin/env python3
# Author: Théo Cornu
"""Construit reference.docx, RAPPORT.docx et RAPPORT.pdf.

Le script applique la mise en forme académique (Arial 11, justifié,
interligne 1,15, marges 2,5 cm, pagination, titres 15/13/11), puis construit
le document en deux passes pour insérer un sommaire et des listes paginés.
"""
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
MD = ROOT / "RAPPORT.md"
REF = ROOT / "reference.docx"
DOCX = ROOT / "RAPPORT.docx"
PDF = ROOT / "RAPPORT.pdf"
TMP = ROOT / ".rapport_build.md"

FONT = "Arial"
MONO = "Consolas"


def run(*cmd):
    result = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if result.returncode:
        sys.stderr.write(result.stdout + result.stderr)
        raise SystemExit(f"échec : {' '.join(cmd)}")
    return result.stdout


def replace_style(xml, style_id, block):
    pattern = r'<w:style [^>]*w:styleId="%s".*?</w:style>' % style_id
    if not re.search(pattern, xml, re.S):
        return xml.replace("</w:styles>", block + "\n</w:styles>")
    return re.sub(pattern, block, xml, flags=re.S)


def rpr(size, bold=False, color="171717", mono=False):
    font = MONO if mono else FONT
    weight = "<w:b/><w:bCs/>" if bold else ""
    return (f'<w:rPr><w:rFonts w:ascii="{font}" w:hAnsi="{font}" w:cs="{font}"/>'
            f'{weight}<w:color w:val="{color}"/>'
            f'<w:sz w:val="{size}"/><w:szCs w:val="{size}"/>'
            f'<w:lang w:val="fr-FR"/></w:rPr>')


def style(sid, name, based="Normal", ppr="", size=22, bold=False,
          color="171717", mono=False, custom=False, extra=""):
    custom_attr = ' w:customStyle="1"' if custom else ""
    return (f'<w:style w:type="paragraph" w:styleId="{sid}"{custom_attr}>'
            f'<w:name w:val="{name}"/><w:basedOn w:val="{based}"/>{extra}'
            f'<w:pPr>{ppr}</w:pPr>{rpr(size, bold, color, mono)}</w:style>')


def toc_style(level):
    indent = (level - 1) * 397
    return (f'<w:style w:type="paragraph" w:styleId="TOC{level}" w:customStyle="1">'
            f'<w:name w:val="Sommaire {level}"/><w:basedOn w:val="Normal"/>'
            f'<w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="9060"/></w:tabs>'
            f'<w:spacing w:before="0" w:after="20" w:line="240" w:lineRule="auto"/>'
            f'<w:ind w:left="{indent}"/><w:jc w:val="left"/></w:pPr>'
            f'{rpr(21, False, "171717")}</w:style>')


FOOTER = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:p><w:pPr><w:jc w:val="center"/></w:pPr>
<w:r><w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
<w:color w:val="404040"/><w:sz w:val="18"/></w:rPr>
<w:fldChar w:fldCharType="begin"/></w:r>
<w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>
<w:r><w:fldChar w:fldCharType="separate"/></w:r>
<w:r><w:t>1</w:t></w:r>
<w:r><w:fldChar w:fldCharType="end"/></w:r>
</w:p></w:ftr>'''


def make_reference():
    data = subprocess.run(["pandoc", "--print-default-data-file", "reference.docx"],
                          capture_output=True, check=True).stdout
    REF.write_bytes(data)
    with zipfile.ZipFile(REF) as z:
        parts = {n: z.read(n) for n in z.namelist()}

    styles = parts["word/styles.xml"].decode()
    styles = replace_style(styles, "Normal", style(
        "Normal", "Normal",
        ppr='<w:spacing w:before="0" w:after="120" w:line="276" w:lineRule="auto"/><w:jc w:val="both"/>'))
    styles = replace_style(styles, "BodyText", style(
        "BodyText", "Body Text",
        ppr='<w:spacing w:before="0" w:after="120" w:line="276" w:lineRule="auto"/><w:jc w:val="both"/>'))
    styles = replace_style(styles, "Compact", style(
        "Compact", "Compact",
        ppr='<w:spacing w:before="20" w:after="20" w:line="240" w:lineRule="auto"/><w:jc w:val="left"/>',
        size=20, custom=True))
    styles = replace_style(styles, "Heading1", style(
        "Heading1", "heading 1",
        ppr='<w:keepNext/><w:keepLines/><w:pageBreakBefore/>'
            '<w:spacing w:before="0" w:after="240"/><w:outlineLvl w:val="0"/>',
        size=30, bold=True,
        extra='<w:next w:val="BodyText"/><w:qFormat/>'))
    styles = replace_style(styles, "Heading2", style(
        "Heading2", "heading 2",
        ppr='<w:keepNext/><w:keepLines/><w:spacing w:before="280" w:after="100"/>'
            '<w:outlineLvl w:val="1"/>',
        size=26, bold=True,
        extra='<w:next w:val="BodyText"/><w:qFormat/>'))
    styles = replace_style(styles, "Heading3", style(
        "Heading3", "heading 3",
        ppr='<w:keepNext/><w:keepLines/><w:spacing w:before="220" w:after="80"/>'
            '<w:outlineLvl w:val="2"/>',
        size=22, bold=True,
        extra='<w:next w:val="BodyText"/><w:qFormat/>'))
    styles = replace_style(styles, "Caption", style(
        "Caption", "caption",
        ppr='<w:spacing w:before="60" w:after="240"/><w:jc w:val="center"/>',
        size=18, color="404040", extra='<w:qFormat/>'))
    styles = replace_style(styles, "CaptionedFigure", style(
        "CaptionedFigure", "Captioned Figure",
        ppr='<w:keepNext/><w:spacing w:before="160" w:after="0"/><w:jc w:val="center"/>',
        custom=True))
    styles = replace_style(styles, "SourceCode", style(
        "SourceCode", "Source Code",
        ppr='<w:spacing w:before="80" w:after="160" w:line="240" w:lineRule="auto"/>'
            '<w:shd w:val="clear" w:color="auto" w:fill="F4F4F4"/><w:jc w:val="left"/>',
        size=18, mono=True, custom=True))
    styles = replace_style(styles, "BlockText", style(
        "BlockText", "Block Text",
        ppr='<w:spacing w:before="120" w:after="120"/><w:ind w:left="425" w:right="425"/>',
        size=20))
    for sid, name, size, bold, color in [
        ("CoverTop", "Couverture haut", 22, False, "404040"),
        ("CoverType", "Couverture type", 26, True, "171717"),
        ("CoverTitle", "Couverture titre", 48, True, "171717"),
        ("CoverSub", "Couverture sous-titre", 26, False, "404040"),
        ("CoverText", "Couverture texte", 22, False, "171717"),
    ]:
        spacing = {"CoverTop": 120, "CoverType": 480, "CoverTitle": 0,
                   "CoverSub": 240, "CoverText": 60}[sid]
        styles = replace_style(styles, sid, style(
            sid, name,
            ppr=f'<w:spacing w:before="{spacing}" w:after="{spacing}"/><w:jc w:val="center"/>',
            size=size, bold=bold, color=color, custom=True))
    for level in (1, 2, 3):
        styles = replace_style(styles, f"TOC{level}", toc_style(level))
    parts["word/styles.xml"] = styles.encode()

    document = parts["word/document.xml"].decode()
    sect = ('<w:sectPr><w:footerReference w:type="default" r:id="rIdFooter1"/>'
            '<w:pgSz w:w="11906" w:h="16838"/>'
            '<w:pgMar w:top="1417" w:right="1417" w:bottom="1417" w:left="1417"'
            ' w:header="709" w:footer="709" w:gutter="0"/>'
            '<w:cols w:space="708"/><w:docGrid w:linePitch="360"/></w:sectPr>')
    document = re.sub(r"<w:sectPr>.*?</w:sectPr>", sect, document, flags=re.S)
    if "<w:sectPr" not in document:
        document = document.replace("</w:body>", sect + "</w:body>")
    parts["word/document.xml"] = document.encode()

    rels = parts["word/_rels/document.xml.rels"].decode()
    rels = rels.replace("</Relationships>",
                        '<Relationship Id="rIdFooter1" Type="http://schemas.openxmlformats.org/'
                        'officeDocument/2006/relationships/footer" Target="footer1.xml"/>'
                        "</Relationships>")
    parts["word/_rels/document.xml.rels"] = rels.encode()
    parts["word/footer1.xml"] = FOOTER.encode()

    types = parts["[Content_Types].xml"].decode()
    types = types.replace("</Types>",
                          '<Override PartName="/word/footer1.xml" ContentType="application/'
                          'vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>'
                          "</Types>")
    parts["[Content_Types].xml"] = types.encode()

    with zipfile.ZipFile(REF, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts.items():
            z.writestr(name, data)
    print("reference.docx écrit")


def headings():
    """Titres du rapport avec leur niveau, hors code et hors annexes de listes."""
    out = []
    in_code = False
    for line in MD.read_text().split("\n"):
        if line.startswith("```"):
            in_code = not in_code
            continue
        if in_code:
            continue
        match = re.match(r"^(#{1,3}) (.+?)\s*$", line)
        if not match or line.startswith("#!"):
            continue
        level = len(match.group(1))
        title = match.group(2).strip()
        if title in ("Sommaire", "Liste des figures", "Liste des tableaux"):
            continue
        out.append((level, title))
    return out


def captions():
    figures, tables = [], []
    for line in MD.read_text().split("\n"):
        match = re.match(r"^\*\*(Tableau) (\d+) — (.+?)\*\*$", line)
        if match:
            tables.append((match.group(2), match.group(3)))
        match = re.match(r"^!\[(Figure) (\d+) — (.+?)\]", line)
        if match:
            figures.append((match.group(2), match.group(3)))
    return figures, tables


def pdf_pages():
    pages = run("pdftotext", "-layout", str(PDF), "-").split("\f")
    return [[l.strip().replace("\u00a0", " ").replace("\u2019", "'")
             for l in page.split("\n")] for page in pages]


def find_page(pages, prefix):
    """Première page dont une ligne commence par le préfixe.

    Les lignes de sommaire sont écartées : elles portent des points de suite.
    """
    prefix = prefix.replace("\u00a0", " ").replace("\u2019", "'")
    for index, lines in enumerate(pages, start=1):
        for line in lines:
            if "..." in line or "…" in line:
                continue
            if line.startswith(prefix):
                return index
    return None


def short(title):
    """Préfixe sûr : les titres longs sont coupés par le rendu PDF."""
    text = title.replace("\u00a0", " ").replace("\u2019", "'")
    if len(text) <= 30:
        return text
    cut = text[:30]
    if " " in cut:
        cut = cut.rsplit(" ", 1)[0]
    return cut.rstrip(" ,;:—-")


def locate():
    pages = pdf_pages()
    heads = [(level, title, find_page(pages, short(title)))
             for level, title in headings()]
    figures, tables = captions()
    figs = [(num, text, find_page(pages, short(f"Figure {num} — {text}")))
            for num, text in figures]
    tabs = [(num, text, find_page(pages, short(f"Tableau {num} — {text}")))
            for num, text in tables]
    return heads, figs, tabs


def esc(text):
    return (text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;"))


def toc_block(entries):
    lines = ['```{=openxml}']
    for level, title, page in entries:
        if page is None:
            continue
        number = re.match(r"^([\d.]+|[A-D])\.?\s", title)
        text = title if number else title
        lines.append(
            f'<w:p><w:pPr><w:pStyle w:val="TOC{min(level, 3)}"/></w:pPr>'
            f'<w:r><w:t xml:space="preserve">{esc(text)}</w:t></w:r>'
            f'<w:r><w:tab/></w:r><w:r><w:t>{page}</w:t></w:r></w:p>')
    lines.append('```')
    return "\n".join(lines)


def list_block(items):
    lines = ['```{=openxml}']
    for _num, text, page in items:
        if page is None:
            continue
        lines.append(
            '<w:p><w:pPr><w:pStyle w:val="TOC1"/></w:pPr>'
            f'<w:r><w:t xml:space="preserve">{esc(text)}</w:t></w:r>'
            f'<w:r><w:tab/></w:r><w:r><w:t>{page}</w:t></w:r></w:p>')
    lines.append('```')
    return "\n".join(lines)


def section_replace(text, title, block):
    pattern = re.compile(r"(^#+ " + re.escape(title) + r"\s*\n)(.*?)(?=^#{1,2} |\Z)",
                         re.S | re.M)
    match = pattern.search(text)
    if not match:
        return text
    return text[:match.start(2)] + "\n" + block + "\n\n" + text[match.end(2):]


def prepare(located=None):
    text = MD.read_text()
    if located:
        heads, figs, tabs = located
        text = section_replace(text, "Sommaire", toc_block(heads))
        text = section_replace(text, "Liste des figures", list_block(figs))
        text = section_replace(text, "Liste des tableaux", list_block(tabs))
    text = re.sub(r"\]\(figures/fig(\d+)\.png\)",
                  lambda m: f"](figures/fig{m.group(1)}.png){{width="
                            f"{'12cm' if m.group(1) == '2' else '15.5cm'}}}", text)
    TMP.write_text(text)


def build():
    prepare()
    run("pandoc", str(TMP.name), "--reference-doc", str(REF.name), "-o", str(DOCX.name))
    run("libreoffice", "--headless", "--convert-to", "pdf", str(DOCX.name), "--outdir", ".")
    for _ in range(3):
        located = locate()
        missing = [t for _l, t, p in located[0] if p is None]
        prepare(located)
        run("pandoc", str(TMP.name), "--reference-doc", str(REF.name), "-o", str(DOCX.name))
        run("libreoffice", "--headless", "--convert-to", "pdf", str(DOCX.name), "--outdir", ".")
        again = locate()
        if [p for _l, _t, p in again[0]] == [p for _l, _t, p in located[0]]:
            break
    TMP.unlink(missing_ok=True)
    heads, figs, tabs = locate()
    print(f"pages : sommaire {len(heads)} entrées, {len(figs)} figures, {len(tabs)} tableaux")
    for level, title, page in heads[:6]:
        print(f"  {'  ' * (level - 1)}{title} → {page}")
    missing = [t for _l, t, p in heads if p is None]
    if missing:
        print("titres sans page détectée :", missing)


if __name__ == "__main__":
    if not REF.exists() or "--style" in sys.argv:
        make_reference()
    build()
