"""Build the 18-slide 16:9 PowerPoint presentation for EE 563 Project 1:
Forest Fire Monitoring via UAV-HAPS (Mugla, Turkiye).

Schedule: 15:00 presentation (7:30 per student across Slides 1-16)
          + 5:00 Q&A (supported by Backup A & Backup B).

Usage:
    uv run --with python-pptx --with pillow scripts/build_presentation.py
"""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Iterable, Optional

from PIL import Image
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN
from pptx.oxml.ns import qn
from pptx.oxml.xmlchemy import OxmlElement
from pptx.util import Inches, Pt

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
ROOT = Path(__file__).resolve().parents[1]
METRICS_PATH = ROOT / "outputs" / "metrics.json"
FIG_DIR = ROOT / "outputs" / "figures"
OUT_PPTX = ROOT / "outputs" / "mugla_uav_haps_presentation.pptx"

# ---------------------------------------------------------------------------
# Palette (matched to the MATLAB figures)
# ---------------------------------------------------------------------------
NAVY = RGBColor(0x0D, 0x1F, 0x33)
NAVY_CARD = RGBColor(0x16, 0x30, 0x4A)
NAVY_LIGHT = RGBColor(0x21, 0x44, 0x66)
TEAL = RGBColor(0x00, 0x73, 0x77)
TEAL_SOFT = RGBColor(0xE6, 0xF4, 0xF4)
ORANGE = RGBColor(0xD9, 0x53, 0x19)
ORANGE_SOFT = RGBColor(0xFD, 0xF0, 0xEA)
GREEN = RGBColor(0x26, 0x7D, 0x4E)
GREEN_SOFT = RGBColor(0xEA, 0xF6, 0xEE)
RED = RGBColor(0xC0, 0x39, 0x2B)
RED_SOFT = RGBColor(0xFD, 0xED, 0xEC)
BG_LIGHT = RGBColor(0xF7, 0xF9, 0xFC)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
BORDER = RGBColor(0xD5, 0xDF, 0xE8)
ZEBRA = RGBColor(0xF0, 0xF4, 0xF8)
TEXT_DARK = RGBColor(0x1A, 0x24, 0x33)
TEXT_MUTED = RGBColor(0x52, 0x62, 0x75)
TEXT_LIGHT_MUTED = RGBColor(0xB8, 0xC8, 0xD8)

FONT_SANS = "Segoe UI"
FONT_MONO = "Consolas"

SLIDE_W = Inches(13.333)
SLIDE_H = Inches(7.5)


# ---------------------------------------------------------------------------
# Helpers: Data loading
# ---------------------------------------------------------------------------
def load_metrics() -> dict[str, str]:
    with METRICS_PATH.open("r", encoding="utf-8") as f:
        return json.load(f)


def parse_md_table(md: str) -> list[list[str]]:
    """Parse a GitHub Markdown table into rows (skipping separator line)."""
    rows: list[list[str]] = []
    for line in md.strip().splitlines():
        line = line.strip()
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if all(re.fullmatch(r":?-+:?", c) for c in cells):
            continue
        rows.append(cells)
    return rows


def clean_md(text: str) -> str:
    """Strip basic Markdown formatting/LaTeX delimiters for crisp table text."""
    text = text.replace("**", "").replace("`", "").replace("*", "")
    text = text.replace(r"\text{", "").replace("}", "")
    text = text.replace(r"\theta", "θ").replace(r"\zeta", "ζ").replace(r"\tau", "τ")
    text = text.replace(r"\gamma", "γ").replace(r"\eta", "η").replace(r"\alpha", "α")
    text = text.replace(r"\mu", "μ").replace(r"\Delta", "Δ").replace(r"\propto", "∝")
    text = text.replace(r"\le", "≤").replace(r"\ge", "≥").replace(r"\times", "×")
    text = text.replace(r"\to", "→").replace(r"\implies", "⇒")
    text = text.replace("$", "")
    text = text.replace("_flat", "_fl").replace("_sph", "_sph").replace("_rain", "_rain")
    text = text.replace("_occ", "_occ").replace("_path", "_path").replace("_FS", "_FS")
    text = text.replace("_tx", "_tx").replace("_sys", "_sys").replace("_net", "_net")
    return re.sub(r"\s+", " ", text).strip()


# ---------------------------------------------------------------------------
# Helpers: XML & Shapes
# ---------------------------------------------------------------------------
def set_slide_bg(slide, color: RGBColor) -> None:
    fill = slide.background.fill
    fill.solid()
    fill.fore_color.rgb = color


def add_rect(
    slide,
    left: float,
    top: float,
    w: float,
    h: float,
    fill: Optional[RGBColor] = None,
    border: Optional[RGBColor] = None,
    border_pt: float = 0.75,
    rounded: bool = False,
    radius: float = 0.04,
):
    shape_type = MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE
    shp = slide.shapes.add_shape(shape_type, Inches(left), Inches(top), Inches(w), Inches(h))
    if rounded:
        try:
            shp.adjustments[0] = radius
        except Exception:
            pass
    if fill is None:
        shp.fill.background()
    else:
        shp.fill.solid()
        shp.fill.fore_color.rgb = fill
    if border is None:
        shp.line.fill.background()
    else:
        shp.line.color.rgb = border
        shp.line.width = Pt(border_pt)
    shp.shadow.inherit = False
    return shp


def add_card(
    slide,
    left: float,
    top: float,
    w: float,
    h: float,
    fill: RGBColor = WHITE,
    border: Optional[RGBColor] = BORDER,
    accent_left: Optional[RGBColor] = None,
    accent_top: Optional[RGBColor] = None,
    accent_size: float = 0.065,
    rounded: bool = False,
):
    card = add_rect(slide, left, top, w, h, fill=fill, border=border, border_pt=0.75, rounded=rounded)
    if accent_left is not None:
        add_rect(slide, left, top, accent_size, h, fill=accent_left, border=None)
    if accent_top is not None:
        add_rect(slide, left, top, w, accent_size, fill=accent_top, border=None)
    return card


def add_textbox(
    slide,
    left: float,
    top: float,
    w: float,
    h: float,
    text: str = "",
    size: float = 11,
    bold: bool = False,
    italic: bool = False,
    color: RGBColor = TEXT_DARK,
    font: str = FONT_SANS,
    align: PP_ALIGN = PP_ALIGN.LEFT,
    valign: MSO_ANCHOR = MSO_ANCHOR.TOP,
    line_spacing: float = 1.15,
):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.vertical_anchor = valign
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    if text:
        p = tf.paragraphs[0]
        p.alignment = align
        p.line_spacing = line_spacing
        run = p.add_run()
        run.text = text
        run.font.name = font
        run.font.size = Pt(size)
        run.font.bold = bold
        run.font.italic = italic
        run.font.color.rgb = color
    return tf


def add_rich_paragraphs(
    tf,
    items: list[dict],
    default_size: float = 10.5,
    default_color: RGBColor = TEXT_DARK,
    default_font: str = FONT_SANS,
    space_after: float = 3.5,
    line_spacing: float = 1.15,
) -> None:
    """Populate a text_frame with formatted multi-run paragraphs.

    Each item is a dict with optional keys:
      runs: list of (text, {bold, italic, color, size, font})
      align: PP_ALIGN
      space_after, space_before, line_spacing
    """
    tf.word_wrap = True
    for idx, item in enumerate(items):
        p = tf.paragraphs[0] if idx == 0 else tf.add_paragraph()
        p.alignment = item.get("align", PP_ALIGN.LEFT)
        p.space_after = Pt(item.get("space_after", space_after))
        p.space_before = Pt(item.get("space_before", 0))
        p.line_spacing = item.get("line_spacing", line_spacing)
        for text, opts in item["runs"]:
            r = p.add_run()
            r.text = text
            r.font.name = opts.get("font", default_font)
            r.font.size = Pt(opts.get("size", default_size))
            r.font.bold = opts.get("bold", False)
            r.font.italic = opts.get("italic", False)
            r.font.color.rgb = opts.get("color", default_color)


def add_pill(
    slide,
    left: float,
    top: float,
    w: float,
    h: float,
    text: str,
    fill: RGBColor,
    text_color: RGBColor = WHITE,
    size: float = 9.0,
    bold: bool = True,
    border: Optional[RGBColor] = None,
    font: str = FONT_SANS,
):
    shp = add_rect(slide, left, top, w, h, fill=fill, border=border, border_pt=0.75, rounded=True, radius=0.45)
    tf = shp.text_frame
    tf.word_wrap = False
    tf.vertical_anchor = MSO_ANCHOR.MIDDLE
    tf.margin_left = Inches(0.06)
    tf.margin_right = Inches(0.06)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.CENTER
    r = p.add_run()
    r.text = text
    r.font.name = font
    r.font.size = Pt(size)
    r.font.bold = bold
    r.font.color.rgb = text_color
    return shp


def add_picture_fit(
    slide,
    img_path: Path,
    left: float,
    top: float,
    max_w: float,
    max_h: float,
    frame: bool = True,
    pad: float = 0.08,
):
    """Place an image preserving aspect ratio inside (left, top, max_w, max_h)."""
    if frame:
        add_rect(slide, left, top, max_w, max_h, fill=WHITE, border=BORDER, border_pt=0.75)
    inner_w = max_w - (2 * pad if frame else 0.0)
    inner_h = max_h - (2 * pad if frame else 0.0)
    inner_l = left + (pad if frame else 0.0)
    inner_t = top + (pad if frame else 0.0)

    with Image.open(img_path) as im:
        px_w, px_h = im.size
    img_ar = px_w / px_h
    box_ar = inner_w / inner_h
    if img_ar >= box_ar:
        w = inner_w
        h = w / img_ar
    else:
        h = inner_h
        w = h * img_ar

    x = inner_l + (inner_w - w) / 2.0
    y = inner_t + (inner_h - h) / 2.0
    return slide.shapes.add_picture(str(img_path), Inches(x), Inches(y), width=Inches(w), height=Inches(h))


def set_cell_border(cell, color_hex: str = "D5DFE8", width_emu: str = "9525") -> None:
    """Apply clean thin borders around a PowerPoint table cell."""
    tcPr = cell._tc.get_or_add_tcPr()
    for tag in ("a:lnL", "a:lnR", "a:lnT", "a:lnB"):
        existing = tcPr.find(qn(tag))
        if existing is not None:
            tcPr.remove(existing)
        ln = OxmlElement(tag)
        ln.set("w", width_emu)
        ln.set("cap", "flat")
        ln.set("cmpd", "sng")
        ln.set("algn", "ctr")
        solid = OxmlElement("a:solidFill")
        srgb = OxmlElement("a:srgbClr")
        srgb.set("val", color_hex)
        solid.append(srgb)
        ln.append(solid)
        prstDash = OxmlElement("a:prstDash")
        prstDash.set("val", "solid")
        ln.append(prstDash)
        tcPr.append(ln)


def clear_table_style(table) -> None:
    """Strip default themed banded shading so explicit fills/borders render cleanly."""
    tblPr = table._tbl.tblPr
    tblPr.set("firstRow", "0")
    tblPr.set("bandRow", "0")
    tblPr.set("firstCol", "0")
    tblPr.set("bandCol", "0")
    tblPr.set("lastRow", "0")
    tblPr.set("lastCol", "0")
    style_id = tblPr.find(qn("a:tableStyleId"))
    if style_id is not None:
        tblPr.remove(style_id)


def build_table(
    slide,
    left: float,
    top: float,
    w: float,
    h: float,
    headers: list[str],
    rows: list[list[str]],
    col_widths: list[float],
    header_fill: RGBColor = NAVY,
    zebra: bool = True,
    highlight_rows: Optional[dict[int, RGBColor]] = None,
    font_size: float = 9.5,
    header_size: float = 9.5,
    col_aligns: Optional[list[PP_ALIGN]] = None,
    bold_cols: Optional[set[int]] = None,
    bold_rows: Optional[set[int]] = None,
    cell_color_overrides: Optional[dict[tuple[int, int], RGBColor]] = None,
    cell_bold_overrides: Optional[set[tuple[int, int]]] = None,
    row_heights: Optional[list[float]] = None,
):
    n_rows = len(rows) + 1
    n_cols = len(headers)
    shape = slide.shapes.add_table(n_rows, n_cols, Inches(left), Inches(top), Inches(w), Inches(h))
    table = shape.table
    clear_table_style(table)

    total_w = sum(col_widths)
    for c, cw in enumerate(col_widths):
        table.columns[c].width = Inches(w * cw / total_w)

    if row_heights is not None:
        for r_idx, rh in enumerate(row_heights):
            table.rows[r_idx].height = Inches(rh)
    else:
        hdr_h = min(0.40, h * 0.24 if n_rows <= 4 else h / n_rows * 1.12)
        body_h = (h - hdr_h) / max(1, len(rows))
        table.rows[0].height = Inches(hdr_h)
        for r_idx in range(1, n_rows):
            table.rows[r_idx].height = Inches(body_h)

    highlight_rows = highlight_rows or {}
    bold_cols = bold_cols or set()
    bold_rows = bold_rows or set()
    cell_color_overrides = cell_color_overrides or {}
    cell_bold_overrides = cell_bold_overrides or set()

    def write_cell(r_idx: int, c_idx: int, text: str, bg: RGBColor, fg: RGBColor, fsz: float, is_bold: bool, align: PP_ALIGN):
        cell = table.cell(r_idx, c_idx)
        cell.fill.solid()
        cell.fill.fore_color.rgb = bg
        cell.vertical_anchor = MSO_ANCHOR.MIDDLE
        cell.margin_left = Inches(0.065)
        cell.margin_right = Inches(0.065)
        cell.margin_top = Inches(0.03)
        cell.margin_bottom = Inches(0.03)
        set_cell_border(cell, "D5DFE8", "6350")
        tf = cell.text_frame
        tf.word_wrap = True
        p = tf.paragraphs[0]
        p.alignment = align
        p.line_spacing = 1.08
        run = p.add_run()
        run.text = text
        run.font.name = FONT_SANS
        run.font.size = Pt(fsz)
        run.font.bold = is_bold
        run.font.color.rgb = fg

    for c_idx, htext in enumerate(headers):
        al = col_aligns[c_idx] if col_aligns else PP_ALIGN.LEFT
        write_cell(0, c_idx, htext, header_fill, WHITE, header_size, True, al)

    for r_i, rdata in enumerate(rows):
        if r_i in highlight_rows:
            bg = highlight_rows[r_i]
        elif zebra and r_i % 2 == 1:
            bg = ZEBRA
        else:
            bg = WHITE
        for c_idx, val in enumerate(rdata):
            al = col_aligns[c_idx] if col_aligns else PP_ALIGN.LEFT
            fg = cell_color_overrides.get((r_i, c_idx), TEXT_DARK)
            is_bold = (c_idx in bold_cols) or (r_i in bold_rows) or ((r_i, c_idx) in cell_bold_overrides)
            write_cell(r_i + 1, c_idx, val, bg, fg, font_size, is_bold, al)

    return table


def set_notes(slide, text: str) -> None:
    ns = slide.notes_slide
    ns.notes_text_frame.text = text.strip()


def add_chrome(
    slide,
    title: str,
    subtitle: str,
    badge_text: str,
    accent: RGBColor,
    slide_label: str,
    title_size: float = 20.5,
) -> None:
    set_slide_bg(slide, BG_LIGHT)
    # Top accent bar
    add_rect(slide, 0, 0, 13.333, 0.065, fill=accent)
    # Title & subtitle
    add_textbox(slide, 0.48, 0.13, 9.75, 0.44, title, size=title_size, bold=True, color=NAVY)
    add_textbox(slide, 0.48, 0.56, 9.75, 0.30, subtitle, size=10.5, color=TEXT_MUTED)
    # Top-right badge
    add_pill(slide, 10.42, 0.24, 2.43, 0.35, badge_text, fill=accent, text_color=WHITE, size=9.0, bold=True)
    # Subtle header divider
    add_rect(slide, 0.48, 0.92, 12.37, 0.015, fill=BORDER)
    # Footer divider + labels
    add_rect(slide, 0.48, 7.10, 12.37, 0.012, fill=BORDER)
    add_textbox(
        slide,
        0.48,
        7.15,
        9.8,
        0.26,
        "EE 563 Project 1  ·  Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)",
        size=8.5,
        color=TEXT_MUTED,
    )
    add_textbox(
        slide,
        11.2,
        7.14,
        1.65,
        0.26,
        slide_label,
        size=9.0,
        bold=True,
        color=NAVY,
        align=PP_ALIGN.RIGHT,
    )


def add_arrow_connector(slide, x1: float, y1: float, x2: float, y2: float, color: RGBColor, width_pt: float = 2.0, dashed: bool = False):
    """Draw a straight line with an end arrowhead using OOXML ln element."""
    conn = slide.shapes.add_connector(1, Inches(x1), Inches(y1), Inches(x2), Inches(y2))  # 1 = STRAIGHT
    conn.line.color.rgb = color
    conn.line.width = Pt(width_pt)
    ln = conn.line._get_or_add_ln()
    if dashed:
        prstDash = OxmlElement("a:prstDash")
        prstDash.set("val", "dash")
        ln.append(prstDash)
    tailEnd = OxmlElement("a:tailEnd")
    tailEnd.set("type", "triangle")
    tailEnd.set("w", "med")
    tailEnd.set("len", "med")
    ln.append(tailEnd)
    return conn


# ---------------------------------------------------------------------------
# Slide Builders
# ---------------------------------------------------------------------------
def build_slide_01_cover(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    set_slide_bg(slide, NAVY)

    # Decorative geometric accent bars on left & top-right
    add_rect(slide, 0, 0, 0.16, 7.5, fill=TEAL)
    add_rect(slide, 0.16, 0, 0.06, 7.5, fill=ORANGE)
    add_rect(slide, 9.7, 0, 3.633, 0.08, fill=ORANGE)
    add_rect(slide, 0.22, 0, 9.48, 0.08, fill=TEAL)

    # Subtle background concentric arcs (abstract HAPS footprint motif)
    for diam, op_col in [(6.2, RGBColor(0x11, 0x28, 0x40)), (4.5, RGBColor(0x14, 0x2F, 0x4B)), (2.8, RGBColor(0x18, 0x37, 0x56))]:
        ov = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(12.2 - diam / 2), Inches(2.55 - diam / 2), Inches(diam), Inches(diam))
        ov.fill.background()
        ov.line.color.rgb = op_col
        ov.line.width = Pt(1.5)
        ov.shadow.inherit = False

    # Eyebrow pill
    add_pill(
        slide,
        0.75,
        0.78,
        6.15,
        0.38,
        "EE 563  ·  UAV, HAPS & SATELLITE COMMUNICATIONS  ·  PROJECT 1",
        fill=NAVY_CARD,
        text_color=RGBColor(0x7E, 0xD6, 0xD9),
        size=9.5,
        bold=True,
        border=TEAL,
    )

    # Main Title & Subtitle
    add_textbox(
        slide,
        0.75,
        1.48,
        11.2,
        1.30,
        "Forest Fire Monitoring\nvia UAV–HAPS",
        size=44,
        bold=True,
        color=WHITE,
        line_spacing=1.08,
    )
    add_textbox(
        slide,
        0.75,
        3.08,
        10.5,
        0.55,
        "Two-Hop Communication Link Design & Trade-Off Analysis  —  Muğla, Türkiye",
        size=18.5,
        color=RGBColor(0xD3, 0xE2, 0xEF),
    )

    # Editable presenter / session line
    add_textbox(
        slide,
        0.75,
        3.74,
        10.5,
        0.36,
        "Student 1 Name  &  Student 2 Name    |    15 min Presentation  +  5 min Q&A",
        size=12.5,
        bold=True,
        color=RGBColor(0xF6, 0xAD, 0x7A),
    )

    # Role-split bar
    add_card(slide, 0.75, 4.34, 5.78, 0.66, fill=NAVY_CARD, border=TEAL, accent_left=TEAL, accent_size=0.08)
    tf1 = add_textbox(slide, 0.96, 4.43, 5.42, 0.50)
    add_rich_paragraphs(
        tf1,
        [
            {"runs": [("PART I  ·  SLIDES 1–8  ·  7:30 MIN  (STUDENT 1)", {"bold": True, "size": 9.0, "color": RGBColor(0x7E, 0xD6, 0xD9)})], "space_after": 2},
            {"runs": [("Mission, Muğla Geometry, Station-Keeping, Platforms & Payload Power", {"size": 10.5, "color": WHITE})], "space_after": 0},
        ],
    )

    add_card(slide, 6.72, 4.34, 5.86, 0.66, fill=NAVY_CARD, border=ORANGE, accent_left=ORANGE, accent_size=0.08)
    tf2 = add_textbox(slide, 6.93, 4.43, 5.50, 0.50)
    add_rich_paragraphs(
        tf2,
        [
            {"runs": [("PART II  ·  SLIDES 9–16  ·  7:30 MIN  (STUDENT 2)", {"bold": True, "size": 9.0, "color": RGBColor(0xF6, 0xAD, 0x7A)})], "space_after": 2},
            {"runs": [("ITU Region 1 Regs, FDMA/TDMA, Link Budgets, Rain & Trade-Offs", {"size": 10.5, "color": WHITE})], "space_after": 0},
        ],
    )

    # 4 Headline KPI cards
    kpis = [
        (f"{m['RB_AGG_INFO_MBPS']} Mbit/s", "4-UAV Aggregate Info Rate", "4 × 5.00 net + 5% framing", TEAL),
        (f"{m['H_HAPS_KM']} km MSL", "Sunglider HALE HAPS", "P1 [0, -25] km · Loiter R = 3 km", RGBColor(0x4E, 0xA8, 0xDE)),
        (f"{m['A1_BUS_DC_W']} W DC", "Payload Bus Power (A1)", f"{m['A1_SG_UTIL_PCT']}% of 300 W · {m['A1_BATT_KG']} kg batt.", GREEN),
        (f"+{m['F1_MRG_R50_P618_DB']} dB", "50 mm/h Storm Margin (F1)", "31.15 GHz QPSK · P.618-approx.", ORANGE),
    ]
    cw = 2.79
    gap = 0.223
    for i, (val, lbl, sub, acc) in enumerate(kpis):
        x = 0.75 + i * (cw + gap)
        add_card(slide, x, 5.36, cw, 1.40, fill=NAVY_CARD, border=NAVY_LIGHT, accent_top=acc, accent_size=0.07)
        add_textbox(slide, x + 0.16, 5.56, cw - 0.32, 0.48, val, size=23, bold=True, color=WHITE)
        add_textbox(slide, x + 0.16, 6.07, cw - 0.32, 0.28, lbl, size=10.5, bold=True, color=RGBColor(0xD3, 0xE2, 0xEF))
        add_textbox(slide, x + 0.16, 6.35, cw - 0.32, 0.28, sub, size=9.0, color=TEXT_LIGHT_MUTED)

    add_textbox(
        slide,
        0.75,
        7.02,
        11.8,
        0.28,
        "Base MATLAB simulation suite (no toolboxes) · GitHub: denizdora/mugla-uav-haps-project  ·  Metrics auto-loaded from outputs/metrics.json",
        size=8.5,
        color=TEXT_LIGHT_MUTED,
    )

    set_notes(
        slide,
        "SÜRE: 0:30 (Öğrenci 1 açılış) — Geçen: 0:00 → 0:30.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Hocam merhaba, EE 563 Proje 1 kapsamında Muğla bölgesinde UAV–HAPS tabanlı orman yangını izleme haberleşme link tasarımımızı sunacağız.\n"
        "- Görev paylaşımını kısaca belirtin: Ben (Öğrenci 1) Slayt 1–8 arasında (7:30) senaryoyu, Muğla geometrisini, station-keeping zarfını, platform seçimini ve HAPS güç/batarya hesabını anlatacağım. Arkadaşım (Öğrenci 2) Slayt 9–16 arasında (7:30) ITU Region 1 mevzuatını, FDMA/TDMA karşılaştırmasını, link budget hesabını, yağmur etkisini ve alternatif tasarımları sunacak; ardından 5 dakika soru-cevap yapacağız.\n"
        "- Tüm sayısal değerlerin, tabloların ve grafiklerin toolbox gerektirmeyen temel MATLAB simülasyonumuzdan (params_config.m → run_all_analyses.m → metrics.json) otomatik üretildiğini vurgulayın."
    )


def build_slide_02_mission(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Mission Scenario, Service Demand & Architecture",
        "Two-hop regenerative relay connecting 4 forest-fire monitoring UAVs to Muğla Fire Management Center",
        "STUDENT 1  ·  0:50",
        TEAL,
        "2 / 16",
    )

    # Diagram header label
    add_textbox(slide, 0.48, 1.05, 12.37, 0.28, "END-TO-END TWO-HOP REGENERATIVE COMMUNICATION ARCHITECTURE", size=9.0, bold=True, color=TEXT_MUTED)

    # Diagram outer tray
    add_card(slide, 0.48, 1.36, 12.37, 2.72, fill=WHITE, border=BORDER)

    # Box 1: 4 UAVs
    add_card(slide, 0.78, 1.66, 3.05, 2.12, fill=TEAL_SOFT, border=TEAL, accent_top=TEAL, accent_size=0.08, rounded=True)
    add_textbox(slide, 0.94, 1.82, 2.73, 0.34, "4 Tactical Fixed-Wing UAVs", size=12.5, bold=True, color=NAVY, align=PP_ALIGN.CENTER)
    tf_uav = add_textbox(slide, 0.94, 2.18, 2.73, 1.48)
    add_rich_paragraphs(
        tf_uav,
        [
            {"runs": [("Altitude: ", {"bold": True}), ("2.500 km MSL", {})], "align": PP_ALIGN.CENTER, "space_after": 3},
            {"runs": [("Ula · Gökova · Marmaris · Köyceğiz", {"size": 9.3, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 5},
            {"runs": [("Antenna: ", {"bold": True}), ("6.0 dBi upward patch", {})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("RF Tx: ", {"bold": True}), ("2.00 W (33.01 dBm) / UAV", {})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("Traffic: ", {"bold": True}), ("5.00 Mbit/s net each", {})], "align": PP_ALIGN.CENTER, "space_after": 0},
        ],
        default_size=9.8,
    )

    # Arrow 1: Access Link
    add_arrow_connector(slide, 3.90, 2.72, 5.05, 2.72, TEAL, width_pt=2.75)
    add_pill(slide, 3.85, 1.98, 1.24, 0.30, "ACCESS LINK", fill=TEAL, text_color=WHITE, size=7.8)
    tf_a1 = add_textbox(slide, 3.82, 2.30, 1.30, 0.38)
    add_rich_paragraphs(
        tf_a1,
        [{"runs": [("2.55 GHz FDMA", {"bold": True, "size": 8.6, "color": TEAL})], "align": PP_ALIGN.CENTER, "space_after": 0}],
    )
    tf_a1b = add_textbox(slide, 3.80, 2.84, 1.34, 0.68)
    add_rich_paragraphs(
        tf_a1b,
        [
            {"runs": [("QPSK · Rc = 0.75", {"size": 8.4, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 1},
            {"runs": [("4 × 5.25 Mbit/s", {"bold": True, "size": 8.5, "color": TEXT_DARK})], "align": PP_ALIGN.CENTER, "space_after": 1},
            {"runs": [("20.00 MHz total", {"size": 8.4, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 0},
        ],
    )

    # Box 2: HAPS
    add_card(slide, 5.12, 1.56, 3.16, 2.32, fill=NAVY, border=NAVY, accent_top=RGBColor(0x4E, 0xA8, 0xDE), accent_size=0.08, rounded=True)
    add_textbox(slide, 5.28, 1.72, 2.84, 0.34, "Sunglider-Class HALE HAPS", size=12.5, bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    tf_haps = add_textbox(slide, 5.28, 2.08, 2.84, 1.66)
    add_rich_paragraphs(
        tf_haps,
        [
            {"runs": [("P1 [0, -25] km · 20.0 km MSL", {"bold": True, "color": RGBColor(0x7E, 0xD6, 0xD9)})], "align": PP_ALIGN.CENTER, "space_after": 4},
            {"runs": [("Regenerative Relay", {"bold": True, "color": RGBColor(0xF6, 0xAD, 0x7A)})], "align": PP_ALIGN.CENTER, "space_after": 2},
            {"runs": [("Demod → 4-Ch Mux → FEC Re-encode", {"size": 9.2, "color": RGBColor(0xD3, 0xE2, 0xEF)})], "align": PP_ALIGN.CENTER, "space_after": 5},
            {"runs": [("Rx: 12.0 dBi wide-beam (S-band)", {"size": 9.3, "color": WHITE})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("Tx: 0.15 m gimbal dish · 0.25 W RF", {"size": 9.3, "color": WHITE})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("Bus DC: 73.86 W (24.6% of 300 W)", {"size": 9.1, "color": RGBColor(0x88, 0xE0, 0xAA)})], "align": PP_ALIGN.CENTER, "space_after": 0},
        ],
        default_size=9.8,
    )

    # Arrow 2: Feeder Link
    add_arrow_connector(slide, 8.35, 2.72, 9.50, 2.72, ORANGE, width_pt=2.75)
    add_pill(slide, 8.30, 1.98, 1.24, 0.30, "FEEDER LINK", fill=ORANGE, text_color=WHITE, size=7.8)
    tf_a2 = add_textbox(slide, 8.27, 2.30, 1.30, 0.38)
    add_rich_paragraphs(
        tf_a2,
        [{"runs": [("31.15 GHz (F1)", {"bold": True, "size": 8.6, "color": ORANGE})], "align": PP_ALIGN.CENTER, "space_after": 0}],
    )
    tf_a2b = add_textbox(slide, 8.25, 2.84, 1.34, 0.68)
    add_rich_paragraphs(
        tf_a2b,
        [
            {"runs": [("QPSK · Rc = 0.75", {"size": 8.4, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 1},
            {"runs": [("21.00 Mbit/s agg.", {"bold": True, "size": 8.5, "color": TEXT_DARK})], "align": PP_ALIGN.CENTER, "space_after": 1},
            {"runs": [("17.50 MHz occupied", {"size": 8.4, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 0},
        ],
    )

    # Box 3: Mugla GS
    add_card(slide, 9.56, 1.66, 2.99, 2.12, fill=ORANGE_SOFT, border=ORANGE, accent_top=ORANGE, accent_size=0.08, rounded=True)
    add_textbox(slide, 9.72, 1.82, 2.67, 0.34, "Muğla Fire Mgmt Center", size=12.5, bold=True, color=NAVY, align=PP_ALIGN.CENTER)
    tf_gs = add_textbox(slide, 9.72, 2.18, 2.67, 1.48)
    add_rich_paragraphs(
        tf_gs,
        [
            {"runs": [("Origin [0, 0] km · ", {"bold": True}), ("0.660 km MSL", {})], "align": PP_ALIGN.CENTER, "space_after": 3},
            {"runs": [("37.2153° N, 28.3636° E", {"size": 9.3, "color": TEXT_MUTED})], "align": PP_ALIGN.CENTER, "space_after": 5},
            {"runs": [("Antenna: ", {"bold": True}), ("0.45 m tracking dish", {})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("Gain: ", {"bold": True}), ("41.47 dBi (Ka-band)", {})], "align": PP_ALIGN.CENTER, "space_after": 2.5},
            {"runs": [("Output: ", {"bold": True}), ("Real-time EO/IR feed", {})], "align": PP_ALIGN.CENTER, "space_after": 0},
        ],
        default_size=9.8,
    )

    # Bottom 2 cards
    add_card(slide, 0.48, 4.30, 6.06, 2.62, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 0.72, 4.46, 5.60, 0.32, "Service Demand Derivation", size=13, bold=True, color=NAVY)
    tf_sd = add_textbox(slide, 0.72, 4.86, 5.60, 1.90)
    add_rich_paragraphs(
        tf_sd,
        [
            {"runs": [("•  Net Mission Payload: ", {"bold": True}), ("4 UAVs × 5.00 Mbit/s = ", {}), ("20.00 Mbit/s net", {"bold": True, "color": TEAL})]},
            {"runs": [("•  Framing & Telemetry Overhead: ", {"bold": True}), ("+5% packetization/header multiplier (× 1.05)", {})]},
            {"runs": [("     R_b,info,UAV = 5.00 × 1.05 = ", {"font": FONT_MONO, "size": 9.6}), ("5.25 Mbit/s", {"font": FONT_MONO, "size": 9.6, "bold": True, "color": TEAL})]},
            {"runs": [("     R_b,agg,info = 4 × 5.25 = ", {"font": FONT_MONO, "size": 9.6}), ("21.00 Mbit/s", {"font": FONT_MONO, "size": 9.6, "bold": True, "color": ORANGE})]},
            {"runs": [("•  Why Regenerative (Decode-and-Forward)? ", {"bold": True}), ("25 W baseband demodulates & re-encodes each stream — prevents relaying S-band noise onto the 31.15 GHz feeder and optimizes both hops independently.", {})]},
        ],
        default_size=10.3,
        space_after=6.5,
    )

    add_card(slide, 6.79, 4.30, 6.06, 2.62, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 7.03, 4.46, 5.60, 0.32, "Why HAPS for Muğla Wildfires?", size=13, bold=True, color=NAVY)
    tf_why = add_textbox(slide, 7.03, 4.86, 5.60, 1.90)
    add_rich_paragraphs(
        tf_why,
        [
            {"runs": [("•  Coverage-Less Forest Terrain: ", {"bold": True}), ("Steep coastal ridges (~1–1.5 km) south of Muğla block cellular and direct UAV–GS line-of-sight.", {})]},
            {"runs": [("•  High-Elevation Relay Advantage: ", {"bold": True}), ("At 20.0 km MSL, all 4 UAVs see > 30.8° elevation and sub-millisecond propagation delay.", {})]},
            {"runs": [("•  Lower Path Loss vs. GEO: ", {"bold": True}), ("31.64 km slant range gives ~61 dB lower FSPL than a 36,000 km satellite — enabling compact 0.25 W RF hardware.", {})]},
            {"runs": [("•  Reproducible Simulation: ", {"bold": True}), ("Base MATLAB suite (", {}), ("params_config.m → run_all_analyses.m", {"font": FONT_MONO, "size": 9.2, "color": TEAL}), (") executes all 6 analysis phases with assertions.", {})]},
        ],
        default_size=10.3,
        space_after=6.5,
    )

    set_notes(
        slide,
        "SÜRE: 0:50 (Öğrenci 1) — Geçen: 0:30 → 1:20.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Blok diyagramı soldan sağa takip edin: 4 adet UAV, termal/EO görüntüyü 2.55 GHz FDMA access link üzerinden regenerative bir Sunglider-sınıfı HAPS'e gönderiyor; HAPS bu 4 akışı birleştirip 31.15 GHz QPSK feeder link ile Muğla Orman Yangını Yönetim Merkezi'ne (GS) indiriyor.\n"
        "- %5 framing overhead hesabını özellikle söyleyin: 4 × 5.00 = 20.00 Mbit/s net veri, FEC girişinde 21.00 Mbit/s info rate oluyor.\n"
        "- HAPS'in bent-pipe değil regenerative (decode-and-forward) röle olduğunu vurgulayın — böylece S-band gürültüsü Ka-band feeder linke taşınmıyor ve iki hop bağımsız optimize edilebiliyor."
    )


def build_slide_03_geometry_map(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Muğla Operating Area, Altitudes & Rain-Layer Asymmetry",
        "All nodes share a single Mean Sea Level (MSL) datum; P1 is deliberately shifted north to protect the Ka-band feeder",
        "STUDENT 1  ·  1:00",
        TEAL,
        "3 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig1_scenario_geometry_mugla.png", 0.48, 1.03, 12.37, 4.46, frame=True, pad=0.07)

    cards = [
        (
            TEAL,
            "Single MSL Datum",
            [
                ("GS: ", "0.660 km   ·   "),
                ("UAVs 1–4: ", "2.500 km"),
            ],
            "Rain height h_rain = 3.2 km MSL; HAPS = 20.0 km MSL. Mixing AGL/MSL distorts Δh and rain-layer thickness L_rain.",
        ),
        (
            NAVY,
            "Why P1 [0, -25] Over P2?",
            [
                ("Req.: ", "θ_min,access ≥ 25°"),
            ],
            "Mountainous Muğla terrain: P1 stays 30.8° nom (27.7° SK PASS) vs. P2 20.1° (18.5° SK FAIL); P2 is storm fallback.",
        ),
        (
            ORANGE,
            "Rain-Layer Asymmetry",
            [
                ("UAVs: ", "0.7 km vert  ·  "),
                ("GS: ", "2.54 km vert"),
            ],
            "UAVs intercept only L_rain = 0.73–1.37 km, while Muğla GS traverses the full column (L_rain = 4.17 km at P1).",
        ),
    ]
    cw = 3.96
    gap = 0.245
    for i, (acc, heading, stat_pairs, body) in enumerate(cards):
        x = 0.48 + i * (cw + gap)
        add_card(slide, x, 5.62, cw, 1.36, fill=WHITE, border=BORDER, accent_left=acc)
        add_textbox(slide, x + 0.16, 5.72, cw - 0.28, 0.28, heading, size=11.0, bold=True, color=NAVY)
        tf = add_textbox(slide, x + 0.16, 6.02, cw - 0.28, 0.88)
        runs_line1 = []
        for k, v in stat_pairs:
            runs_line1.append((k, {"bold": True, "size": 9.3, "color": acc}))
            runs_line1.append((v, {"font": FONT_MONO, "size": 9.1, "color": TEXT_DARK}))
        add_rich_paragraphs(
            tf,
            [
                {"runs": runs_line1, "space_after": 3.5},
                {"runs": [(body, {"size": 9.1, "color": TEXT_MUTED})], "space_after": 0, "line_spacing": 1.12},
            ],
        )

    set_notes(
        slide,
        "SÜRE: 1:00 (Öğrenci 1) — Geçen: 1:20 → 2:20.\n\n"
        "ÖNE ÇIKAN SAVUNMA NOKTASI #1 (P1 vs. P2):\n"
        "- Açıkça söyleyin: saf en zayıf link margin'ine göre P2 (12.11 dB) P1'den (6.10 dB @50 mm/h) yüksektir. Ancak dağlık Muğla arazisi ve yukarı bakan UAV patch anteni için θ_min,access ≥ 25° şartı koyduk.\n"
        "- P1 bu şartı hem nominalde (30.80°) hem station-keeping sınırında (27.68°) geçiyor; P2 ise 20.11° (SK 18.46°) ile kalıyor. Bu yüzden P1 baseline, P2 ise fırtına modu yedeği (storm fallback).\n"
        "- Sağdaki dikey kesite dikkat çekin: Tüm yükseklikler tek MSL datum'unda; UAV'ler 3.2 km yağmur tavanının sadece 0.7 km altındayken, Muğla GS 2.54 km altında kalıyor (rain-layer asymmetry)."
    )


def build_slide_04_station_keeping(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "ITU-R F.2439-0 Station-Keeping Envelope & Drift Impact",
        "Fixed-wing HALE HAPS flies a bounded loiter cylinder (R_HAPS = 3.0 km, A = 19.5–20.5 km MSL) around P1",
        "STUDENT 1  ·  0:50",
        TEAL,
        "4 / 16",
    )

    # Left: Vector schematic of ITU-R F.2439-0 cylinder
    add_card(slide, 0.48, 1.06, 5.55, 5.88, fill=WHITE, border=BORDER)
    add_textbox(slide, 0.68, 1.22, 5.15, 0.30, "Station-Keeping Cylinder Schematic (P1)", size=12.0, bold=True, color=NAVY, align=PP_ALIGN.CENTER)

    cx = 3.60
    cyl_w = 2.66
    cyl_l = cx - cyl_w / 2
    top_y = 2.08
    bot_y = 3.72
    ell_h = 0.68

    # Cylinder body
    body = add_rect(slide, cyl_l, top_y + ell_h / 2, cyl_w, bot_y - top_y, fill=TEAL_SOFT, border=None)
    # Bottom ellipse
    eb = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cyl_l), Inches(bot_y), Inches(cyl_w), Inches(ell_h))
    eb.fill.solid()
    eb.fill.fore_color.rgb = RGBColor(0xD2, 0xEC, 0xEC)
    eb.line.color.rgb = TEAL
    eb.line.width = Pt(1.5)
    eb.shadow.inherit = False
    # Vertical side walls
    l1 = slide.shapes.add_connector(1, Inches(cyl_l), Inches(top_y + ell_h / 2), Inches(cyl_l), Inches(bot_y + ell_h / 2))
    l1.line.color.rgb = TEAL
    l1.line.width = Pt(1.5)
    l2 = slide.shapes.add_connector(1, Inches(cyl_l + cyl_w), Inches(top_y + ell_h / 2), Inches(cyl_l + cyl_w), Inches(bot_y + ell_h / 2))
    l2.line.color.rgb = TEAL
    l2.line.width = Pt(1.5)
    # Middle nominal plane ellipse (dashed)
    em = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cyl_l), Inches((top_y + bot_y) / 2), Inches(cyl_w), Inches(ell_h))
    em.fill.background()
    em.line.color.rgb = NAVY
    em.line.width = Pt(1.0)
    em_ln = em.line._get_or_add_ln()
    pd_m = OxmlElement("a:prstDash")
    pd_m.set("val", "dash")
    em_ln.append(pd_m)
    em.shadow.inherit = False
    # Top ellipse
    et = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cyl_l), Inches(top_y), Inches(cyl_w), Inches(ell_h))
    et.fill.solid()
    et.fill.fore_color.rgb = RGBColor(0xE8, 0xF6, 0xF6)
    et.line.color.rgb = TEAL
    et.line.width = Pt(1.75)
    et.shadow.inherit = False

    # Nominal HAPS marker at center
    mid_y = (top_y + bot_y) / 2 + ell_h / 2
    dot = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cx - 0.11), Inches(mid_y - 0.11), Inches(0.22), Inches(0.22))
    dot.fill.solid()
    dot.fill.fore_color.rgb = NAVY
    dot.line.color.rgb = WHITE
    dot.line.width = Pt(1.5)
    dot.shadow.inherit = False
    add_textbox(slide, cx - 0.90, mid_y + 0.13, 1.80, 0.25, "Nominal P1 (20.0 km)", size=8.8, bold=True, color=NAVY, align=PP_ALIGN.CENTER)

    # Radius arrow R_HAPS = 3.0 km on top face
    add_arrow_connector(slide, cx, top_y + ell_h / 2, cyl_l + cyl_w - 0.04, top_y + ell_h / 2, ORANGE, width_pt=1.8)
    add_textbox(slide, cx + 0.04, top_y + ell_h / 2 - 0.27, 1.28, 0.24, "R_HAPS = 3.0 km", size=8.5, bold=True, color=ORANGE)

    # Altitude labels on left side (well clear of cylinder wall and slant ray)
    lbl_x, lbl_w = 0.56, 1.50
    for txt, ly, col in [
        ("A_max = 20.5 km", top_y + ell_h / 2 - 0.13, TEAL),
        ("H_nom = 20.0 km", mid_y - 0.13, NAVY),
        ("A_min = 19.5 km", bot_y + ell_h / 2 - 0.13, TEAL),
    ]:
        add_textbox(slide, lbl_x, ly, lbl_w, 0.26, txt, size=8.5, bold=True, color=col, align=PP_ALIGN.RIGHT)
        tick = slide.shapes.add_connector(1, Inches(lbl_x + lbl_w + 0.04), Inches(ly + 0.13), Inches(cyl_l - 0.08), Inches(ly + 0.13))
        tick.line.color.rgb = col
        tick.line.width = Pt(0.9)

    # Worst-case corner dots
    wc_left = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cyl_l - 0.09), Inches(top_y + ell_h / 2 - 0.09), Inches(0.18), Inches(0.18))
    wc_left.fill.solid()
    wc_left.fill.fore_color.rgb = RED
    wc_left.line.color.rgb = WHITE
    wc_left.line.width = Pt(1.0)
    wc_right = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(cyl_l + cyl_w - 0.09), Inches(top_y + ell_h / 2 - 0.09), Inches(0.18), Inches(0.18))
    wc_right.fill.solid()
    wc_right.fill.fore_color.rgb = RED
    wc_right.line.color.rgb = WHITE
    wc_right.line.width = Pt(1.0)

    # Slant rays toward GS (bottom-left) and UAV 4 (bottom-right)
    add_arrow_connector(slide, cyl_l, top_y + ell_h / 2 + 0.09, 2.04, 5.55, ORANGE, width_pt=1.8, dashed=True)
    add_arrow_connector(slide, cyl_l + cyl_w, top_y + ell_h / 2 + 0.09, 5.06, 5.55, TEAL, width_pt=1.8, dashed=True)

    # Terminal badges at bottom
    add_pill(slide, 1.18, 5.62, 1.68, 0.36, "Muğla GS (0.66 km)", fill=ORANGE, size=8.5)
    add_textbox(slide, 1.04, 6.02, 1.96, 0.42, "Worst: x = 28.0 km\nd = 34.35 km · θ = 33.77°", size=8.4, color=TEXT_MUTED, align=PP_ALIGN.CENTER)

    add_pill(slide, 4.18, 5.62, 1.62, 0.36, "UAV 4 (2.50 km)", fill=TEAL, size=8.5)
    add_textbox(slide, 4.02, 6.02, 1.96, 0.42, "Worst: x = 32.2 km\nd = 36.90 km · θ = 27.68°", size=8.4, color=TEXT_MUTED, align=PP_ALIGN.CENTER)

    add_textbox(slide, 0.68, 6.53, 5.15, 0.30, "Red markers: max-range worst-case drift corners (+3.0 km horiz, 20.5 km alt)", size=8.3, italic=True, color=TEXT_MUTED, align=PP_ALIGN.CENTER)

    # Right side: Table + takeaway cards
    add_textbox(slide, 6.26, 1.12, 6.59, 0.32, "Nominal vs. Worst-Case Cylinder Edge at P1", size=13.0, bold=True, color=NAVY)
    build_table(
        slide,
        6.26,
        1.52,
        6.59,
        2.12,
        headers=["Link Endpoint", "Metric", "Nominal P1", "Worst-Case SK", "Shift"],
        rows=[
            ["UAV 4 (Köyceğiz)", "Horiz. Arc x", "29.15 km", "32.15 km", "+3.00 km"],
            ["UAV 4 (Köyceğiz)", "Slant Range d_sph", "34.05 km", "36.90 km", "+2.85 km (+0.70 dB)"],
            ["UAV 4 (Köyceğiz)", "Elevation θ", "30.80°", "27.68°", "-3.12°"],
            ["Muğla GS (Feeder)", "Horiz. Arc x", "25.00 km", "28.00 km", "+3.00 km"],
            ["Muğla GS (Feeder)", "Slant Range d_sph", "31.64 km", "34.35 km", "+2.71 km (+0.71 dB)"],
            ["Muğla GS (Feeder)", "Elevation θ", "37.57°", "33.77°", "-3.80°"],
        ],
        col_widths=[1.75, 1.45, 1.05, 1.15, 1.45],
        font_size=9.5,
        header_size=9.5,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.LEFT, PP_ALIGN.RIGHT, PP_ALIGN.RIGHT, PP_ALIGN.RIGHT],
        bold_cols={0},
        highlight_rows={1: TEAL_SOFT, 4: ORANGE_SOFT},
    )

    add_card(slide, 6.26, 3.88, 6.59, 1.42, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 6.50, 4.02, 6.18, 0.28, "Worst-Case Link Margins & θ_min ≥ 25° Check", size=12.0, bold=True, color=NAVY)
    tf_r1 = add_textbox(slide, 6.50, 4.35, 6.18, 0.86)
    add_rich_paragraphs(
        tf_r1,
        [
            {"runs": [("•  P1 SK Margin Impact: ", {"bold": True}), (f"UAV 4 clr: 15.56 → ", {}), (f"{m['SK_UAV4_MRG_CLR_DB']} dB", {"bold": True, "color": TEAL}), ("  |  GS clr: 36.30 → ", {}), (f"{m['SK_GS_MRG_CLR_DB']} dB", {"bold": True}), (f"  |  50 mm/h: 6.10 → {m['SK_GS_MRG_R50_DB']} dB.", {"bold": True, "color": ORANGE})]},
            {"runs": [("•  Elevation Check (≥ 25°): ", {"bold": True}), (f"P1 stays ", {}), (f"27.68° (PASS)", {"bold": True, "color": GREEN}), (" at SK edge; P2 drops to ", {}), (f"{m['P2_SK_UAV4_EL_MIN_DEG']}° (FAIL)", {"bold": True, "color": RED}), (".", {})]},
        ],
        default_size=9.7,
        space_after=4.5,
    )

    add_card(slide, 6.26, 5.48, 6.59, 1.46, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 6.50, 5.62, 6.18, 0.28, "50 mm/h Storm Safety Buffer", size=12.0, bold=True, color=NAVY)
    tf_r2 = add_textbox(slide, 6.50, 5.95, 6.18, 0.90)
    add_rich_paragraphs(
        tf_r2,
        [
            {"runs": [("•  Worst-Case GS Distance: ", {"bold": True}), ("Under 3.0 km southward drift, Muğla GS moves from 25.0 → ", {}), ("28.0 km", {"bold": True, "color": ORANGE}), (" — still ", {}), ("6.0 km inside", {"bold": True, "color": GREEN}), (" F1's 34.0 km 50 mm/h storm boundary.", {})]},
            {"runs": [("•  Why Loiter? ", {"bold": True}), ("Unlike balloons that drift indefinitely, fixed-wing solar HALE aircraft fly continuous circles to generate aerodynamic lift.", {})]},
        ],
        default_size=10.2,
        space_after=4.5,
    )

    set_notes(
        slide,
        "SÜRE: 0:50 (Öğrenci 1) — Geçen: 2:20 → 3:10.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Sabit kanatlı bir HAPS havada sabit kalamaz, aerodinamik taşıma için sürekli daire çizer. ITU-R F.2439-0 standardına göre R_HAPS = 3.0 km yarıçaplı ve ±0.5 km irtifalı (19.5–20.5 km MSL) bir station-keeping silindiri tanımladık.\n"
        "- En kötü köşede UAV 4 slant range 34.05 → 36.90 km (θ: 30.80° → 27.68° ≥ 25° PASS; margin 15.56 → 14.85 dB). Muğla GS ise 31.64 → 34.35 km (θ: 37.57° → 33.77°; clear 36.30 → 35.54 dB, 50 mm/h P.618-approx. 6.10 → 3.92 dB).\n"
        "- Karşılaştırma: P2 en kötü SK köşesinde 18.46°'ye düşüp 25° şartını sağlayamıyor. P1 güneye 3 km kaysa bile GS 28.0 km'de, yani fırtına sınırının güvenle içinde kalıyor."
    )


def build_slide_05_worked_calc_1(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Worked Calculation #1: Spherical Geometry & Delay",
        "Complete step-by-step verification for worst-case UAV 4 (P1) and end-to-end one-way propagation delay",
        "STUDENT 1  ·  1:15",
        TEAL,
        "5 / 16",
    )

    # Left: Worked math card
    add_card(slide, 0.48, 1.06, 6.08, 5.88, fill=WHITE, border=TEAL, accent_top=TEAL, accent_size=0.075)
    add_pill(slide, 0.72, 1.24, 2.55, 0.28, "WORKED CALCULATION #1", fill=TEAL, size=8.3)
    add_textbox(slide, 0.72, 1.58, 5.60, 0.32, "UAV 4 (Köyceğiz) → HAPS at P1 [0, -25] km", size=12.5, bold=True, color=NAVY)

    tf_m = add_textbox(slide, 0.72, 1.98, 5.60, 3.85)
    add_rich_paragraphs(
        tf_m,
        [
            {"runs": [("1. Spherical-Earth Parameters (R_e = 6371.0 km)", {"bold": True, "color": NAVY, "size": 10.3})], "space_after": 2.5},
            {"runs": [("r₀ = R_e + h_UAV = 6371.0 + 2.500 = 6373.50 km", {"font": FONT_MONO, "size": 9.5})], "space_after": 1.5},
            {"runs": [("r₁ = R_e + H_HAPS = 6371.0 + 20.0 = 6391.00 km", {"font": FONT_MONO, "size": 9.5})], "space_after": 1.5},
            {"runs": [("x = √(25² + (-15)²) = 29.15 km  →  β = x / R_e = 0.004576 rad", {"font": FONT_MONO, "size": 9.3})], "space_after": 7},
            {"runs": [("2. Slant Range: Flat vs. Spherical", {"bold": True, "color": NAVY, "size": 10.3})], "space_after": 2.5},
            {"runs": [("d_flat = √(x² + Δh²) = √(29.15² + 17.50²) = 34.00 km", {"font": FONT_MONO, "size": 9.4})], "space_after": 1.5},
            {"runs": [("d_sph  = √(r₀² + r₁² − 2r₀r₁ cos β) = ", {"font": FONT_MONO, "size": 9.4}), ("34.05 km", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": TEAL})], "space_after": 1.5},
            {"runs": [("Err    = (34.00 − 34.05) / 34.05 = ", {"font": FONT_MONO, "size": 9.4}), ("−0.130%", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": ORANGE})], "space_after": 7},
            {"runs": [("3. Elevation & Zenith Angles (Inverse-checked < 10⁻⁶ km)", {"bold": True, "color": NAVY, "size": 10.3})], "space_after": 2.5},
            {"runs": [("sin θ = (r₁ cos β − r₀) / d_sph  →  ", {"font": FONT_MONO, "size": 9.3}), ("θ = 30.80°", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": TEAL})], "space_after": 1.5},
            {"runs": [("ζ = 90° − θ = ", {"font": FONT_MONO, "size": 9.4}), ("59.20°", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": NAVY})], "space_after": 7},
            {"runs": [("4. One-Way End-to-End Propagation Delay (c = 299,792.458 km/s)", {"bold": True, "color": NAVY, "size": 10.3})], "space_after": 2.5},
            {"runs": [("τ_UAV4 = 34.05 / c = 0.1136 ms   |   τ_GS = 31.64 / c = 0.1055 ms", {"font": FONT_MONO, "size": 9.1})], "space_after": 2},
            {"runs": [("τ_total = 0.1136 + 0.1055 = ", {"font": FONT_MONO, "size": 9.6, "bold": True}), ("0.2191 ms (219.1 μs)", {"font": FONT_MONO, "size": 9.8, "bold": True, "color": TEAL})], "space_after": 2},
            {"runs": [("Envelope: 0.1195 ms (nadir min)  →  0.2377 ms (SK worst-case)", {"font": FONT_MONO, "size": 8.9, "color": TEXT_MUTED})], "space_after": 0},
        ],
    )

    # Bottom highlight strip inside left card: Sign-flip note
    add_card(slide, 0.72, 5.95, 5.60, 0.80, fill=ORANGE_SOFT, border=ORANGE, accent_left=ORANGE, accent_size=0.06)
    tf_sf = add_textbox(slide, 0.90, 6.03, 5.30, 0.65)
    add_rich_paragraphs(
        tf_sf,
        [
            {"runs": [("Why Negative Error (−0.130%) vs. Slides (+0.5%)?  ", {"bold": True, "size": 9.2, "color": ORANGE}), ("Holding ", {"size": 9.1}), ("horizontal arc x fixed", {"bold": True, "size": 9.1}), (" pulls curved Earth downward (longer d_sph → flat underestimates). Holding ", {"size": 9.1}), ("θ fixed", {"bold": True, "size": 9.1}), (" lets Earth curve away sooner (flat overestimates).", {"size": 9.1})], "space_after": 0, "line_spacing": 1.13},
        ],
    )

    # Right: P1 Geometry Summary Table + latency note
    add_textbox(slide, 6.78, 1.12, 6.07, 0.30, "Complete P1 Geometry Summary (H = 20.0 km MSL)", size=12.5, bold=True, color=NAVY)
    build_table(
        slide,
        6.78,
        1.50,
        6.07,
        2.78,
        headers=["Link (at P1)", "x [km]", "d_fl", "d_sph", "Err%", "θ [°]", "L_r [km]", "τ [ms]"],
        rows=[
            ["UAV 1 (Ula)", "11.18", "20.77", "20.78", "-0.051", "57.33", "0.83", "0.0693"],
            ["UAV 2 (Gökova)", "5.00", "18.20", "18.20", "-0.013", "74.01", "0.73", "0.0607"],
            ["UAV 3 (Marmaris)", "22.36", "28.39", "28.43", "-0.109", "37.90", "1.14", "0.0948"],
            ["UAV 4 (Köyceğiz)", "29.15", "34.00", "34.05", "-0.130", "30.80", "1.37", "0.1136"],
            ["HAPS → Muğla GS", "25.00", "31.61", "31.64", "-0.101", "37.57", "4.17", "0.1055"],
        ],
        col_widths=[1.62, 0.65, 0.62, 0.64, 0.66, 0.62, 0.66, 0.66],
        font_size=9.1,
        header_size=9.0,
        col_aligns=[PP_ALIGN.LEFT] + [PP_ALIGN.RIGHT] * 7,
        bold_cols={0},
        highlight_rows={3: TEAL_SOFT, 4: ORANGE_SOFT},
    )

    # Compact propagation delay bar / comparison card
    add_card(slide, 6.78, 4.46, 6.07, 1.32, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 7.02, 4.58, 5.65, 0.28, "End-to-End One-Way Delay Across P1 UAVs", size=11.3, bold=True, color=NAVY)
    delay_items = [
        ("Min Nadir (19.5 km)", 0.1195, NAVY_LIGHT),
        ("UAV 2 (Gökova)", 0.1663, TEAL),
        ("UAV 1 (Ula)", 0.1748, TEAL),
        ("UAV 3 (Marmaris)", 0.2004, TEAL),
        ("UAV 4 (Köyceğiz)", 0.2191, ORANGE),
        ("SK Worst (20.5 km)", 0.2377, RED),
    ]
    # Mini inline visual comparison bars
    by = 4.92
    for idx, (lbl, val, col) in enumerate(delay_items):
        row_x = 7.02 if idx < 3 else 10.02
        row_y = by + (idx % 3) * 0.26
        add_textbox(slide, row_x, row_y, 1.32, 0.22, lbl, size=8.0, color=TEXT_MUTED)
        bw = (val / 0.25) * 0.78
        add_rect(slide, row_x + 1.33, row_y + 0.05, bw, 0.13, fill=col)
        add_textbox(slide, row_x + 1.37 + bw, row_y, 0.62, 0.22, f"{val:.4f}", size=7.8, bold=True, color=col)

    add_card(slide, 6.78, 5.95, 6.07, 0.99, fill=TEAL_SOFT, border=TEAL, accent_left=TEAL, accent_size=0.06)
    tf_lat = add_textbox(slide, 7.00, 6.06, 5.68, 0.78)
    add_rich_paragraphs(
        tf_lat,
        [
            {"runs": [("Key Engineering Caveat:  ", {"bold": True, "size": 9.8, "color": NAVY}), ("0.219 ms is strictly RF speed-of-light propagation delay.", {"size": 9.6})], "space_after": 3},
            {"runs": [("Actual video latency seen by fire commanders is dominated by H.264/H.265 encoding, packetization, FEC interleaving, and buffering (tens to hundreds of ms).", {"size": 9.1, "color": TEXT_MUTED})], "space_after": 0},
        ],
    )

    set_notes(
        slide,
        "SÜRE: 1:15 (Öğrenci 1 — Çalışılmış Hesap #1) — Geçen: 3:10 → 4:25.\n\n"
        "ADIM ADIM HESAP AKIŞI:\n"
        "- UAV 4 (P1) için r₀, r₁ ve merkez açı β'yı gösterip düz Dünya (34.00 km) ile küresel Dünya (34.05 km) slant range karşılaştırmasını yapın: hata −0.130%.\n"
        "- ÖNE ÇIKAN SAVUNMA NOKTASI #2: Ders slaytlarındaki +%0.5'lik pozitif hatayla işaret farkını açıklayın. Biz yatay yay mesafesi x'i sabit tuttuğumuz için Dünya eğriliği yüzeyi aşağı çeker, d_sph > d_flat olur ve düz model küçük tahmin eder (−0.130%). Elevation θ sabit tutulursa ışın irtifaya erken ulaşır ve düz model büyük tahmin eder (+%0.465).\n"
        "- Son olarak tek yönlü yayılım gecikmesini kapatın: 0.1136 + 0.1055 = 0.2191 ms. Gerçek video gecikmesinin codec, interleaving ve buffer kaynaklı onlarca ms olduğunu kısaca hatırlatın."
    )


def build_slide_06_platforms(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "UAV & HAPS Platform Selection (Week 4 Taxonomy)",
        "Comparing stratospheric carrier classes against payload power, station-keeping, and operational maturity",
        "STUDENT 1  ·  1:00",
        TEAL,
        "6 / 16",
    )

    build_table(
        slide,
        0.48,
        1.10,
        12.37,
        3.25,
        headers=["Platform Class", "Lift / Control", "Avail. Payload", "Station-Keeping", "A1 Util.", "Feasibility & Selection Rationale"],
        rows=[
            [
                "Balloon (Loon-class)",
                "Buoyancy / wind drift",
                "~150 W",
                "Unbounded (R = ∞)",
                "49.2%",
                "REJECTED — Passive drift requires a multi-balloon fleet to stay over Muğla.",
            ],
            [
                "Airship (Stratobus-class)",
                "Buoyancy + thrusters",
                "~2,500 W",
                "Active (R ≈ 1 km)",
                "3.0%",
                "ALTERNATIVE — Ample power, but P ∝ v³ wind penalty; concept, not proven service.",
            ],
            [
                "Fixed-Wing HALE (Zephyr-class)",
                "Aerodynamic lift",
                "~100 W",
                "Loiter (R ≈ 3 km)",
                "73.9%",
                "MARGINAL — Tight margin (81.8% under A2); limited room for growth or winter heating.",
            ],
            [
                "Fixed-Wing HALE (Sunglider-class)",
                "Aerodynamic lift",
                "~300 W",
                "Loiter (R ≈ 3 km)",
                "24.6%",
                "SELECTED BASELINE — Bounded loiter, strong growth headroom & stratospheric heritage.",
            ],
        ],
        col_widths=[2.65, 1.65, 1.15, 1.48, 0.84, 4.60],
        font_size=10.2,
        header_size=10.0,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.LEFT, PP_ALIGN.RIGHT, PP_ALIGN.CENTER, PP_ALIGN.RIGHT, PP_ALIGN.LEFT],
        bold_cols={0},
        highlight_rows={0: RED_SOFT, 3: TEAL_SOFT},
        bold_rows={3},
        cell_color_overrides={(0, 5): RED, (3, 4): GREEN, (3, 5): TEAL},
    )

    # Bottom 2 cards
    add_card(slide, 0.48, 4.58, 6.06, 2.34, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 0.72, 4.74, 5.62, 0.30, "HALE ≠ HAPS  &  Flight Record Caveat", size=12.5, bold=True, color=NAVY)
    tf_h = add_textbox(slide, 0.72, 5.10, 5.62, 1.70)
    add_rich_paragraphs(
        tf_h,
        [
            {"runs": [("•  HALE ", {"bold": True, "color": NAVY}), ("describes the aircraft category (High-Altitude Long-Endurance), whereas ", {}), ("HAPS (ITU RR No. 1.66A)", {"bold": True, "color": ORANGE}), (" defines a radio station at 20–50 km at a nominally fixed point relative to Earth.", {})]},
            {"runs": [("•  Time Aloft ≠ Service Availability: ", {"bold": True, "color": NAVY}), ("Zephyr's 67-day endurance record proves flight capability, not commercial service availability (which depends on payload power, ground ops, airspace permits, and maintenance).", {})]},
            {"runs": [("•  No Free Hovering: ", {"bold": True, "color": NAVY}), ("Neither balloons nor fixed-wing HALE hover motionless.", {})]},
        ],
        default_size=10.0,
        space_after=6,
    )

    add_card(slide, 6.79, 4.58, 6.06, 2.34, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 7.03, 4.74, 5.62, 0.30, "Selected UAV, HAPS & Ground RF Hardware", size=12.5, bold=True, color=NAVY)
    tf_hw = add_textbox(slide, 7.03, 5.10, 5.62, 1.70)
    add_rich_paragraphs(
        tf_hw,
        [
            {"runs": [("•  UAVs (4× Tactical Fixed-Wing): ", {"bold": True, "color": TEAL}), ("Electric/hybrid patrol at 2.500 km MSL (clears ~1–1.5 km Muğla ridges). Upward wide-beam patch (6.0 dBi, no heavy gimbal) + 2.00 W linearized PA.", {})]},
            {"runs": [("•  HAPS Payload (Sunglider-class): ", {"bold": True, "color": TEAL}), ("Wide-beam 12.0 dBi S-band access Rx array + 0.15 m Ka-band parabolic dish on 2-axis tracking gimbal (0.25 W RF feeder Tx).", {})]},
            {"runs": [("•  Muğla GS: ", {"bold": True, "color": TEAL}), ("Fixed rooftop 0.45 m tracking dish (41.47 dBi at 31.15 GHz) with LNA/downconverter.", {})]},
        ],
        default_size=10.0,
        space_after=6,
    )

    set_notes(
        slide,
        "SÜRE: 1:00 (Öğrenci 1) — Geçen: 4:25 → 5:25.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Hafta 4 taksonomisindeki 4 platform sınıfını karşılaştırın: Balloon rüzgarla sürüklendiği için elendi; Airship yüksek güce sahip ama v³ rüzgar cezası var ve henüz konsept aşamasında; Zephyr %73.9 kullanım oranıyla (A2'de %81.8) çok sıkışık kalıyor; Sunglider-sınıfı %24.6 kullanım oranı ve kontrollü loiter dairesiyle baseline seçildi.\n"
        "- EE 563'teki iki kritik ayrımı vurgulayın: (1) HALE bir uçak sınıfı, HAPS ise ITU RR 1.66A'ya göre radyo istasyonu tanımıdır; (2) Zephyr'in 67 günlük uçuş rekoru tek başına ticari servis erişilebilirliği (service availability) garantisi değildir."
    )


def build_slide_07_power_and_wind(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "HAPS Payload DC Power & Airship Wind Penalty",
        "All three power/aperture designs fit within Sunglider limits, while airship station-keeping scales as v³",
        "STUDENT 1  ·  1:00",
        TEAL,
        "7 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig2_haps_power_and_wind.png", 0.48, 1.03, 12.37, 4.40, frame=True, pad=0.07)

    # Bottom 2 cards aligned under left & right panels
    add_card(slide, 0.48, 5.56, 6.06, 1.40, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 0.72, 5.68, 5.62, 0.28, "Left Panel: Payload DC Draw vs. Platform Limits", size=11.3, bold=True, color=NAVY)
    tf_l = add_textbox(slide, 0.72, 5.99, 5.62, 0.88)
    add_rich_paragraphs(
        tf_l,
        [
            {"runs": [("•  A1 (73.86 W): ", {"bold": True, "color": TEAL}), ("24.6% of Sunglider (300 W) vs. 73.9% of Zephyr (100 W).", {})]},
            {"runs": [("•  A2 (81.82 W) vs. A3 (73.18 W): ", {"bold": True}), ("Boosting RF Tx 8× (0.25 → 2.00 W) adds only ", {}), ("+7.95 W DC", {"bold": True, "color": ORANGE}), (" — baseband, gimbal, Rx FE & thermal dominate!", {})]},
        ],
        default_size=9.7,
        space_after=4,
    )

    add_card(slide, 6.79, 5.56, 6.06, 1.40, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 7.03, 5.68, 5.62, 0.28, "Right Panel: Airship P ∝ v³ Wind-Drag Penalty", size=11.3, bold=True, color=NAVY)
    tf_r = add_textbox(slide, 7.03, 5.99, 5.62, 0.88)
    add_rich_paragraphs(
        tf_r,
        [
            {"runs": [("•  Cubic Scaling: ", {"bold": True, "color": ORANGE}), ("F_D ∝ v²  →  P = F_D · v ∝ v³. Doubling stratospheric wind from ", {}), ("10 → 20 m/s", {"bold": True}), (" jumps power ", {}), ("8× (1.5 kW → 12.0 kW)", {"bold": True, "color": RED}), (".", {})]},
            {"runs": [("•  At 15 m/s: ", {"bold": True}), ("5.1 kW (3.4×). Note: Sunglider (78 m, 10 motors) propulsion is multi-kW & outside comm-payload scope.", {})]},
        ],
        default_size=9.7,
        space_after=4,
    )

    set_notes(
        slide,
        "SÜRE: 1:00 (Öğrenci 1) — Geçen: 5:25 → 6:25.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Sol grafik: A1 (73.86 W), A2 (81.82 W) ve A3 (73.18 W) toplam DC güçlerinin birbirine çok yakın olduğuna dikkat çekin. Çünkü RF çıkış gücünü 8 kat artırmak (0.25 → 2.00 W) sadece +7.95 W DC ekliyor; asıl tüketim baseband (25 W), gimbal (15 W), Rx front-end (12 W) ve termal kontrolden (12 W) geliyor.\n"
        "- Sağ grafik: Airship rüzgar sürükleme cezası P ∝ v³. Stratosferik rüzgarı 10 m/s'den 20 m/s'ye iki katına çıkarmak gereken itki gücünü 8 kat artırıyor (1.5 kW → 12.0 kW; 15 m/s'de 5.1 kW). Sunglider (78 m kanat açıklığı, 10 motor) itki gücü çok kW mertebesinde ve payload bütçemizin dışındadır."
    )


def build_slide_08_worked_calc_2(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Worked Calculation #2: HAPS DC Bus & 12 h Night Battery",
        "Bottom-up A1 payload power summation, DC-DC conversion loss, and night-time Li-ion energy sizing",
        "STUDENT 1  ·  1:05",
        TEAL,
        "8 / 16",
    )

    # Left: Bottom-up DC subsystem table
    add_pill(slide, 0.48, 1.07, 2.55, 0.28, "WORKED CALCULATION #2", fill=TEAL, size=8.3)
    add_textbox(slide, 0.48, 1.40, 6.00, 0.30, "A1 Baseline Payload DC Power Breakdown", size=12.5, bold=True, color=NAVY)

    build_table(
        slide,
        0.48,
        1.78,
        6.02,
        3.92,
        headers=["Payload Subsystem", "Basis / Efficiency", "DC Draw"],
        rows=[
            ["Feeder PA (Ka-band)", "0.25 W RF / η_PA = 25% (OBO)", "1.00 W"],
            ["4-Ch Access Rx Front-End", "Assumed: LNA + downconv.", "12.00 W"],
            ["Baseband, Mux & FEC", "Assumed: demod + re-encode", "25.00 W"],
            ["2-Axis Feeder Gimbal", "Assumed: GS dish tracking", "15.00 W"],
            ["Stratospheric Thermal", "Assumed: heaters & ctrl", "12.00 W"],
            ["Regulated Subtotal", "Sum of DC loads", "65.00 W"],
            ["DC-DC Converter Loss", "η_DC = 88% (65.00/0.88 − 65.00)", "8.86 W"],
            ["TOTAL PAYLOAD BUS DC", "24.6% of Sunglider 300 W", "73.86 W"],
        ],
        col_widths=[2.38, 2.58, 1.06],
        font_size=9.9,
        header_size=9.7,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.LEFT, PP_ALIGN.RIGHT],
        bold_cols={0},
        highlight_rows={5: ZEBRA, 7: TEAL_SOFT},
        bold_rows={5, 7},
        cell_color_overrides={(7, 2): TEAL, (7, 0): NAVY},
    )

    add_textbox(
        slide,
        0.48,
        5.82,
        6.02,
        0.54,
        "Comparison:  A2 (2.00 W RF) = 81.82 W DC  (+7.95 W)   |   A3 (0.10 W RF) = 73.18 W DC\nAll three alternatives pass Sunglider-class (300 W) with >72% power headroom.",
        size=9.2,
        color=TEXT_MUTED,
        line_spacing=1.25,
    )

    # Right: Night battery sizing math + 2 key checks
    add_card(slide, 6.76, 1.07, 6.09, 3.04, fill=WHITE, border=TEAL, accent_top=TEAL, accent_size=0.075)
    add_textbox(slide, 7.00, 1.24, 5.62, 0.32, "12 h Night-Time Battery Sizing (Li-ion, 250 Wh/kg)", size=12.3, bold=True, color=NAVY)
    tf_b = add_textbox(slide, 7.00, 1.64, 5.62, 2.34)
    add_rich_paragraphs(
        tf_b,
        [
            {"runs": [("Step 1 — Required Payload Night Energy (12 h):", {"bold": True, "size": 10.0, "color": NAVY})], "space_after": 2},
            {"runs": [("E_req = 73.86 W × 12 h = ", {"font": FONT_MONO, "size": 9.7}), ("0.886 kWh", {"font": FONT_MONO, "size": 9.9, "bold": True, "color": TEAL})], "space_after": 7},
            {"runs": [("Step 2 — Nominal Pack Energy (80% Usable DoD):", {"bold": True, "size": 10.0, "color": NAVY})], "space_after": 2},
            {"runs": [("E_nom = 0.886 / 0.80 = ", {"font": FONT_MONO, "size": 9.7}), ("1.108 kWh", {"font": FONT_MONO, "size": 9.9, "bold": True, "color": TEAL})], "space_after": 7},
            {"runs": [("Step 3 — Payload Battery Mass (250 Wh/kg):", {"bold": True, "size": 10.0, "color": NAVY})], "space_after": 2},
            {"runs": [("m_batt = 1108 Wh / 250 Wh/kg = ", {"font": FONT_MONO, "size": 9.7}), ("4.43 kg", {"font": FONT_MONO, "size": 10.3, "bold": True, "color": ORANGE})], "space_after": 9},
            {"runs": [("Propulsion Note ", {"bold": True, "size": 9.3, "color": TEXT_MUTED}), ("— Payload only! 78 m, 10-motor HALE propulsion is multi-kW (proprietary) and omitted from this comm-payload budget.", {"size": 8.9, "color": TEXT_MUTED})], "space_after": 0},
        ],
    )

    add_card(slide, 6.76, 4.28, 6.09, 2.04, fill=GREEN_SOFT, border=GREEN, accent_left=GREEN, accent_size=0.07)
    add_textbox(slide, 7.00, 4.42, 5.62, 0.28, "Two Proactive Sanity Checks", size=11.8, bold=True, color=GREEN)
    tf_sc = add_textbox(slide, 7.00, 4.76, 5.62, 1.44)
    add_rich_paragraphs(
        tf_sc,
        [
            {"runs": [("1. Why Does 0.25 W RF Suffice?  ", {"bold": True, "color": NAVY}), ("At 20 km MSL, FSPL is ~61 dB lower than a 36,000 km GEO satellite (31.64 km slant range), giving +36.30 dB clear-sky feeder margin with compact 0.15 m / 0.45 m dishes.", {})], "space_after": 7},
            {"runs": [("2. Seasonal Night Reserve:  ", {"bold": True, "color": NAVY}), ("Muğla summer fire-season nights last ~9.5–10 h, so our 12 h sizing builds a healthy reserve (winter ~14.5 h & EoL fade require +15–20% pack margin).", {})], "space_after": 0},
        ],
        default_size=9.9,
        line_spacing=1.14,
    )

    # Bottom handoff banner
    add_pill(
        slide,
        0.48,
        6.50,
        12.37,
        0.44,
        "HANDOFF TO STUDENT 2 (7:30)   →   ITU Region 1 Regulations  ·  FDMA vs. TDMA  ·  RF Link Budgets  ·  Rain Fade  ·  Design Trade-Offs",
        fill=NAVY,
        text_color=RGBColor(0xF6, 0xAD, 0x7A),
        size=10.0,
        bold=True,
    )

    set_notes(
        slide,
        "SÜRE: 1:05 (Öğrenci 1 — Çalışılmış Hesap #2 ve Devir) — Geçen: 6:25 → 7:30.\n\n"
        "ADIM ADIM HESAP AKIŞI:\n"
        "- A1 regüle yük toplamı: 1.00 + 12.00 + 25.00 + 15.00 + 12.00 = 65.00 W.\n"
        "- %88 DC-DC converter verimine bölünce toplam payload DC bus gücü 73.86 W çıkıyor (Sunglider 300 W bütçesinin %24.6'sı).\n"
        "- 12 saat gece, %80 DoD ve 250 Wh/kg Li-ion varsayımıyla: 0.886 kWh gerekli enerji → 1.108 kWh nominal paket → 4.43 kg sadece haberleşme payload bataryası (PA dışı 12/25/15/12 W değerleri sınıf bazlı mühendislik tahminidir; 78 m, 10 motorlu Sunglider itki gücü çok kW olduğundan uçak toplam bataryası kapsam dışıdır).\n"
        "- ÖNE ÇIKAN SAVUNMA NOKTALARI #6 ve #7: 20 km'de FSPL, 36.000 km GEO uyduya göre ~61 dB daha düşük olduğu için 0.25 W RF fazlasıyla yeterli; ayrıca Muğla yaz yangın sezonunda geceler ~9.5–10 saat olduğundan 12 saatlik boyutlandırma doğal bir rezerv sağlıyor.\n\n"
        "SÖZ DEVRİ (7:30): \"73.86 W payload güç tüketimi ve 4.43 kg gece bataryasıyla Sunglider-sınıfı HAPS platformumuz rahatlıkla yeterli kalıyor. Şimdi ITU Region 1 mevzuatı, FDMA/TDMA seçimi, RF link budget hesapları, yağmur etkisi ve alternatif karşılaştırmalar için sözü [İsim]'e bırakıyorum.\""
    )


def build_slide_09_regulations(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "ITU Region 1 & Türkiye Frequency Regulatory Compliance",
        "All selected access and feeder bands comply with ITU Region 1, WRC-19/23, CEPT, and national BTK/SHGM rules",
        "STUDENT 2  ·  0:50",
        ORANGE,
        "9 / 16",
    )

    # Top red alert banner
    add_card(slide, 0.48, 1.08, 12.37, 0.82, fill=RED_SOFT, border=RED, accent_left=RED, accent_size=0.09)
    tf_al = add_textbox(slide, 0.78, 1.18, 11.85, 0.62, valign=MSO_ANCHOR.MIDDLE)
    add_rich_paragraphs(
        tf_al,
        [
            {"runs": [("CRITICAL ITU REGION 1 TRAP:  ", {"bold": True, "size": 11.5, "color": RED}), ("Türkiye is in ", {"size": 11.0}), ("ITU Region 1", {"bold": True, "size": 11.0, "color": NAVY}), (" — therefore the WRC-19 HAPS bands ", {"size": 11.0}), ("21.4–22.0 GHz", {"bold": True, "size": 11.0, "color": RED}), (" and ", {"size": 11.0}), ("24.25–27.5 GHz", {"bold": True, "size": 11.0, "color": RED}), (" (Region 2 Americas only) are ", {"size": 11.0}), ("EXCLUDED", {"bold": True, "size": 11.0, "color": RED}), (" from our design.", {"size": 11.0})], "space_after": 0},
        ],
    )

    # Middle 4-row compliance table
    build_table(
        slide,
        0.48,
        2.12,
        12.37,
        2.62,
        headers=["Link / Option", "Center Freq.", "Applicable Allocation / Resolution", "Status & Regulatory Notes"],
        rows=[
            [
                "UAV → HAPS Access",
                "2.55 GHz",
                "WRC-23 HIBS (2500–2690 MHz)\nCEPT ECC/DEC/(22)07 (2500–2620 MHz)",
                "SELECTED BASELINE (20.00 MHz FDMA) — Requires mobile-operator coordination & BTK license.",
            ],
            [
                "HAPS → GS Feeder (F1 / F2)",
                "31.15 GHz",
                "Worldwide HAPS Fixed Service\n31.0–31.3 GHz (WRC-19 Res. 167)",
                "SELECTED BASELINE (17.50 / 8.75 MHz) — Strict OOBE limits protect passive 31.3–31.8 GHz.",
            ],
            [
                "Feeder Alternative F3",
                "38.50 GHz",
                "Worldwide HAPS Fixed Service\n38.0–39.5 GHz",
                "ALTERNATIVE — Compliant, higher antenna gain, but fails 50 mm/h storm (−1.82 dB).",
            ],
            [
                "Feeder Alternative F4",
                "2.15 GHz",
                "WRC-23 / Res. 221 HIBS\n2110–2170 MHz (service-link only!)",
                "SUB-6 BENCHMARK ONLY — Res. 221 is for IMT service/access links, NOT feeder; also needs 0.60 / 1.20 m dishes.",
            ],
        ],
        col_widths=[2.55, 1.35, 3.85, 4.62],
        font_size=9.8,
        header_size=9.8,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.CENTER, PP_ALIGN.LEFT, PP_ALIGN.LEFT],
        bold_cols={0, 1},
        highlight_rows={0: TEAL_SOFT, 1: TEAL_SOFT},
        cell_color_overrides={(0, 1): TEAL, (1, 1): ORANGE},
    )

    # Bottom 2 national regulatory cards
    add_card(slide, 0.48, 4.98, 6.06, 1.92, fill=WHITE, border=BORDER, accent_left=NAVY)
    add_textbox(slide, 0.72, 5.14, 5.62, 0.30, "National Spectrum: BTK (Law No. 5809)", size=12.2, bold=True, color=NAVY)
    tf_btk = add_textbox(slide, 0.72, 5.50, 5.62, 1.28)
    add_rich_paragraphs(
        tf_btk,
        [
            {"runs": [("•  No License-Exempt Operation: ", {"bold": True}), ("2.4 / 5.8 GHz SRD rules (Official Gazette 30608) cap power and give zero interference protection for high-altitude wide-area links.", {})]},
            {"runs": [("•  Licensed Assignment Required: ", {"bold": True}), ("Operational HAPS/UAV links require BTK authorization and coordination with terrestrial IMT licensees in 2500–2690 MHz.", {})]},
        ],
        default_size=10.0,
        space_after=6,
    )

    add_card(slide, 6.79, 4.98, 6.06, 1.92, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 7.03, 5.14, 5.62, 0.30, "Airspace & Safety: SHGM (SHT-İHA)", size=12.2, bold=True, color=NAVY)
    tf_shgm = add_textbox(slide, 7.03, 5.50, 5.62, 1.28)
    add_rich_paragraphs(
        tf_shgm,
        [
            {"runs": [("•  Separate C2 Control Link: ", {"bold": True}), ("Payload imagery is separated from UAV Command & Control (e.g., 5030–5091 MHz aeronautical mobile allocation or dedicated licensed band).", {})]},
            {"runs": [("•  Controlled Airspace & Permits: ", {"bold": True}), ("SHGM flight permissions apply to both 2.5 km patrol UAVs and stratospheric HAPS transit; VHF/UHF radio required inside CTR.", {})]},
        ],
        default_size=10.0,
        space_after=6,
    )

    set_notes(
        slide,
        "SÜRE: 0:50 (Öğrenci 2) — Geçen: 7:30 → 8:20.\n\n"
        "ÖNE ÇIKAN SAVUNMA NOKTASI #3:\n"
        "- İlk olarak Türkiye'nin ITU Region 1'de olduğunu net vurgulayın; bu nedenle WRC-19 kapsamındaki 21.4–22 GHz ve 24.25–27.5 GHz HAPS bantları (yalnızca Region 2 Amerika kıtası) KULLANILAMAZ ve tasarımdan çıkarıldı.\n"
        "- Seçtiğimiz bantları özetleyin: access için 2.55 GHz (WRC-23 HIBS / CEPT ECC/DEC/(22)07), feeder için 31.15 GHz (WRC-19 Res. 167; komşu 31.3–31.8 GHz pasif gözlem bandı korunarak).\n"
        "- Ulusal tarafta 5809 sayılı Kanun kapsamında BTK frekans tahsisi ve SHGM SHT-İHA uyarınca ayrı C2 kontrol linki gereksinimini belirtin. F4 (2.15 GHz) için ITU RR 5.388A / Res. 221 bandının feeder değil sadece HIBS service/access linki olduğunu vurgulayın."
    )


def build_slide_10_worked_calc_3(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Worked Calculation #3: Access BW & FDMA vs. TDMA",
        "4-channel FDMA plan avoids a +6.35 dB UAV peak-power penalty and eliminates 52.85 μs ranging guard times",
        "STUDENT 2  ·  1:10",
        ORANGE,
        "10 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig3_fdma_vs_tdma_and_spectrum.png", 0.48, 1.03, 12.37, 4.02, frame=True, pad=0.06)

    # Bottom left: Worked Calc #3
    add_card(slide, 0.48, 5.18, 6.08, 1.80, fill=WHITE, border=TEAL, accent_left=TEAL, accent_size=0.075)
    add_pill(slide, 0.72, 5.30, 2.50, 0.25, "WORKED CALCULATION #3", fill=TEAL, size=8.0)
    add_textbox(slide, 3.30, 5.29, 3.10, 0.26, "QPSK (2 b/sym) · Rc = 0.75 · α = 0.25", size=9.0, bold=True, color=TEXT_MUTED, align=PP_ALIGN.RIGHT)
    tf_c3 = add_textbox(slide, 0.72, 5.62, 5.64, 1.24)
    add_rich_paragraphs(
        tf_c3,
        [
            {"runs": [("R_s = R_b,info / (R_c · log₂M) = 5.25 / (0.75 × 2) = ", {"font": FONT_MONO, "size": 9.3}), ("3.500 Msym/s", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": TEAL})], "space_after": 4},
            {"runs": [("B_occ = R_s · (1 + α) = 3.500 × 1.25 = ", {"font": FONT_MONO, "size": 9.3}), ("4.375 MHz / UAV", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": TEAL})], "space_after": 4},
            {"runs": [("5.0 MHz channel spacing  →  0.625 MHz guard band / channel", {"font": FONT_MONO, "size": 9.2, "color": TEXT_MUTED})], "space_after": 4},
            {"runs": [("Total FDMA RF BW = 4 × 5.0 MHz = ", {"font": FONT_MONO, "size": 9.4, "bold": True}), ("20.00 MHz", {"font": FONT_MONO, "size": 9.8, "bold": True, "color": NAVY}), ("  (Feeder F1: 17.50 MHz)", {"font": FONT_MONO, "size": 8.9, "color": TEXT_MUTED})], "space_after": 0},
        ],
    )

    # Bottom right: Why FDMA beats TDMA
    add_card(slide, 6.77, 5.18, 6.08, 1.80, fill=WHITE, border=ORANGE, accent_left=ORANGE, accent_size=0.075)
    add_textbox(slide, 7.01, 5.29, 5.64, 0.28, "Why FDMA Beats TDMA for Small Forest-Fire UAVs", size=11.6, bold=True, color=NAVY)
    tf_td = add_textbox(slide, 7.01, 5.62, 5.64, 1.24)
    add_rich_paragraphs(
        tf_td,
        [
            {"runs": [("•  Peak Tx Power Penalty: ", {"bold": True}), ("TDMA (18.900 MHz, 8% burst OH, 15.12 Msym/s) forces ", {}), ("8.64 W peak (39.37 dBm)", {"bold": True, "color": RED}), (" vs. ", {}), ("2.00 W FDMA", {"bold": True, "color": TEAL}), (" — a ", {}), ("+6.35 dB penalty", {"bold": True, "color": ORANGE}), (" at equal Eb/N₀.", {})], "space_after": 4.5},
            {"runs": [("•  Timing & Sync Complexity: ", {"bold": True}), ("TDMA needs ≥ ", {}), ("52.85 μs", {"bold": True}), (" differential propagation guard time + dynamic ranging across moving UAVs. FDMA keeps small-UAV PAs cooler, simpler & linear.", {})], "space_after": 0},
        ],
        default_size=9.7,
        line_spacing=1.14,
    )

    set_notes(
        slide,
        "SÜRE: 1:10 (Öğrenci 2 — Çalışılmış Hesap #3) — Geçen: 8:20 → 9:30.\n\n"
        "ADIM ADIM HESAP AKIŞI:\n"
        "- Tek UAV access kanalı için: R_b,info = 5.25 Mbit/s, rate-0.75 FEC ve QPSK (2 bit/sym) ile R_s = 3.500 Msym/s.\n"
        "- RRC pulse shaping (α = 0.25) ile B_occ = 4.375 MHz. Kanal başına 5.0 MHz aralık (0.625 MHz guard band) verince toplam FDMA RF bant genişliği 4 × 5.0 = 20.00 MHz oluyor.\n"
        "- Sağ grafikte TDMA karşılaştırması: Sadece 1.1 MHz bant tasarrufu için (18.90 MHz) UAV tepe gücünü 2.00 W'tan 8.64 W'a (+6.35 dB ceza!) çıkarıyor, ayrıca en az 52.85 μs guard time ve dinamik ranging gerektiriyor. Bu yüzden FDMA seçildi.\n"
        "- Feeder linkte ise toplu 21.00 Mbit/s için F1 QPSK 14.00 Msym/s → 17.50 MHz kullanıyor (F2 16QAM bunu yarıya, 8.75 MHz'e indiriyor)."
    )


def build_slide_11_access_links(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "UAV → HAPS Access Link Budgets & Position Sweep",
        "2.55 GHz FDMA delivers 15.56–21.03 dB clear-sky margin and is virtually immune to 50 mm/h rainfall",
        "STUDENT 2  ·  0:55",
        ORANGE,
        "11 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig4_uav_position_sweep.png", 0.48, 1.03, 12.37, 3.80, frame=True, pad=0.06)

    # Bottom left: UAV 1-4 summary table
    add_textbox(slide, 0.48, 4.91, 8.05, 0.26, "UAV 1–4 → HAPS Access Summary (P1, 2.55 GHz, EIRP = 8.01 dBW, G/T = −16.05 dB/K)", size=9.8, bold=True, color=NAVY)
    build_table(
        slide,
        0.48,
        5.19,
        8.05,
        1.78,
        headers=["UAV", "d_sph [km]", "L_FS [dB]", "A_r @50", "C/N₀ [dB-Hz]", "Eb/N₀ [dB]", "Mrg (Clr)"],
        rows=[
            ["UAV 1 (Ula Forest)", "20.78", "126.93", "0.008 dB", "91.58", "24.38", "19.88 dB"],
            ["UAV 2 (Gökova Center)", "18.20", "125.78", "0.007 dB", "92.73", "25.53", "21.03 dB"],
            ["UAV 3 (Marmaris Edge)", "28.43", "129.65", "0.010 dB", "88.84", "21.64", "17.14 dB"],
            ["UAV 4 (Köyceğiz Outer)", "34.05", "131.22", "0.012 dB", "87.26", "20.06", "15.56 dB"],
        ],
        col_widths=[2.12, 0.96, 0.94, 0.95, 1.12, 0.98, 0.98],
        font_size=9.3,
        header_size=9.2,
        col_aligns=[PP_ALIGN.LEFT] + [PP_ALIGN.RIGHT] * 6,
        bold_cols={0, 6},
        highlight_rows={3: ORANGE_SOFT},
        cell_color_overrides={(0, 6): GREEN, (1, 6): GREEN, (2, 6): GREEN, (3, 6): TEAL},
    )

    # Bottom right: Ground-looking Rx & rain immunity card
    add_card(slide, 8.73, 4.94, 4.12, 2.03, fill=WHITE, border=BORDER, accent_left=TEAL)
    add_textbox(slide, 8.95, 5.08, 3.74, 0.30, "Ground-Looking Rx & Rain Immunity", size=11.0, bold=True, color=NAVY)
    tf_gl = add_textbox(slide, 8.95, 5.42, 3.74, 1.46)
    add_rich_paragraphs(
        tf_gl,
        [
            {"runs": [("•  Warm-Earth Noise: ", {"bold": True}), ("HAPS looks down at Earth → ", {}), ("T_a = 290.0 K, T_sys = 638.9 K, G/T = −16.05 dB/K", {"font": FONT_MONO, "size": 8.6, "color": NAVY}), (".", {})], "space_after": 5},
            {"runs": [("•  Rain Drop @50 mm/h: ", {"bold": True}), ("Only ", {}), ("−0.01 dB", {"bold": True, "color": GREEN}), (" (γ_r = 0.009 dB/km at 2.55 GHz; L_rain = 1.37 km).", {})], "space_after": 5},
            {"runs": [("•  Patch & 2 W Headroom: ", {"bold": True}), ("At ζ = 59.2°, patch drops ~3–6 dB + banking; ", {}), ("15.56 dB margin", {"bold": True, "color": TEAL}), (" (14.85 SK) absorbs it (or allows cutting P_t).", {})], "space_after": 0},
        ],
        default_size=9.5,
        line_spacing=1.14,
    )

    set_notes(
        slide,
        "SÜRE: 0:55 (Öğrenci 2) — Geçen: 9:30 → 10:25.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- En uzak devriye noktası olan UAV 4 (Köyceğiz, 34.05 km) bile clear sky'da 15.56 dB, 50 mm/h fırtınada ise 15.54 dB margin sağlıyor (sadece 0.01 dB yağmur kaybı!).\n"
        "- HAPS alıcısının G/T değerinin neden negatif (−16.05 dB/K) olduğunu açıklayın: iki sebep var — geniş hüzmeli 12 dBi access anteni VE yere baktığı için sıcak Dünya gürültüsü (T_a = 290 K → T_sys = 638.9 K).\n"
        "- Sağdaki position sweep grafiğinde clear sky ve 50 mm/h eğrilerinin 70 km boyunca neredeyse tamamen üst üste bindiğini gösterin.\n"
        "- Olası soru: UAV 4 HAPS'i 59.2° zenith dışı açıyla görürken patch gerçekten 6 dBi verir mi? Hayır, ~3–6 dB düşüş ve yatış (banking) kaybı olur; 15.56 dB (SK 14.85 dB) margin ve 2 W güç tam bu payı korumak için seçildi."
    )


def build_slide_12_worked_calc_4(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Worked Calculation #4: Feeder G/T, C/N₀ & Link Margin",
        "Line-by-line antenna-terminal reference-plane budget for baseline HAPS → Muğla GS (F1: 31.15 GHz QPSK, P1)",
        "STUDENT 2  ·  1:15",
        ORANGE,
        "12 / 16",
    )

    # Left: Concise line-by-line table (Clear vs 15 mm/h)
    add_textbox(slide, 0.48, 1.04, 6.50, 0.28, "HAPS → Muğla GS  (d = 31.64 km · θ = 37.57° · R_b,info = 21.00 Mbit/s)", size=10.0, bold=True, color=NAVY)
    build_table(
        slide,
        0.48,
        1.34,
        6.50,
        5.58,
        headers=["Budget Line Item", "Clear (0 mm/h)", "Mod. (15 mm/h)"],
        rows=[
            ["Tx Power P_t  |  Loss L_tx", "-6.02 dBW  |  1.50 dB", "-6.02 dBW  |  1.50 dB"],
            ["Tx Antenna Gain G_t (0.15 m)", "31.58 dBi", "31.58 dBi"],
            ["EIRP  (P_t − L_tx + G_t)", "24.06 dBW", "24.06 dBW"],
            ["Free-Space Loss L_FS", "152.32 dB", "152.32 dB"],
            ["Rain Attenuation A_rain (P.618-approx.)", "0.00 dB", "11.67 dB"],
            ["Gas + Cloud + Point/Pol/Other", "2.55 dB", "2.55 dB"],
            ["Total Path Loss L_path", "154.88 dB", "166.54 dB"],
            ["Rx Gain G_r (0.45 m)  |  T_a", "41.47 dBi  |  45.0 K", "41.47 dBi  |  250.0 K"],
            ["System Noise Temp T_sys", "333.6 K", "538.6 K"],
            ["Rx Figure of Merit  G/T", "16.24 dB/K", "14.16 dB/K"],
            ["Carrier C  |  Noise N (B_n = 14 MHz)", "-89.35 | -131.91 dBW", "-101.01 | -129.82 dBW"],
            ["C/N₀  |  C/N", "114.02 dB-Hz | 42.56 dB", "100.27 dB-Hz | 28.81 dB"],
            ["Avail. Eb/N₀  (req = 4.50 dB)", "40.80 dB", "27.05 dB"],
            ["MARGIN: Nominal  |  SK Worst-Case", "36.30  |  35.54 dB", "22.55  |  21.13 dB"],
        ],
        col_widths=[2.90, 1.80, 1.80],
        font_size=9.2,
        header_size=9.3,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.RIGHT, PP_ALIGN.RIGHT],
        bold_rows={2, 6, 9, 13},
        highlight_rows={2: ZEBRA, 6: ZEBRA, 9: TEAL_SOFT, 13: GREEN_SOFT},
        cell_color_overrides={
            (4, 2): ORANGE,
            (7, 2): ORANGE,
            (9, 1): TEAL,
            (9, 2): ORANGE,
            (13, 1): GREEN,
            (13, 2): GREEN,
        },
    )

    # Right: 3 stacked cards
    add_card(slide, 7.20, 1.06, 5.65, 2.72, fill=WHITE, border=ORANGE, accent_top=ORANGE, accent_size=0.075)
    add_pill(slide, 7.42, 1.22, 2.50, 0.26, "WORKED CALCULATION #4", fill=ORANGE, size=8.0)
    add_textbox(slide, 7.42, 1.54, 5.22, 0.28, "Step-by-Step Clear-Sky Feeder Equations", size=11.8, bold=True, color=NAVY)
    tf_w4 = add_textbox(slide, 7.42, 1.88, 5.22, 1.78)
    add_rich_paragraphs(
        tf_w4,
        [
            {"runs": [("EIRP = −6.02 − 1.50 + 31.58 = ", {"font": FONT_MONO, "size": 9.3}), ("24.06 dBW", {"font": FONT_MONO, "size": 9.5, "bold": True, "color": NAVY})], "space_after": 5},
            {"runs": [("T_sys = T_a + (L_feed−1)T_phys + L_feed·T_e", {"font": FONT_MONO, "size": 9.0, "bold": True, "color": TEXT_MUTED})], "space_after": 1.5},
            {"runs": [("      = 45.0 + 75.1 + 213.5 = ", {"font": FONT_MONO, "size": 9.2}), ("333.6 K", {"font": FONT_MONO, "size": 9.4, "bold": True, "color": TEAL})], "space_after": 5},
            {"runs": [("G/T = 41.47 − 10·log₁₀(333.6) = ", {"font": FONT_MONO, "size": 9.2}), ("16.24 dB/K", {"font": FONT_MONO, "size": 9.4, "bold": True, "color": TEAL})], "space_after": 5},
            {"runs": [("C/N₀ = EIRP − L_path + G/T − k = ", {"font": FONT_MONO, "size": 9.1}), ("114.02 dB-Hz", {"font": FONT_MONO, "size": 9.3, "bold": True, "color": NAVY})], "space_after": 5},
            {"runs": [("Eb/N₀ = 114.02 − 10·log₁₀(21e6) = ", {"font": FONT_MONO, "size": 9.0}), ("40.80 dB", {"font": FONT_MONO, "size": 9.3, "bold": True, "color": NAVY})], "space_after": 4},
            {"runs": [("Margin = 40.80 − 4.50 = ", {"font": FONT_MONO, "size": 9.6, "bold": True}), ("36.30 dB", {"font": FONT_MONO, "size": 10.2, "bold": True, "color": GREEN}), ("  (15 mm/h: 22.55 dB)", {"font": FONT_MONO, "size": 8.8, "color": TEXT_MUTED})], "space_after": 0},
        ],
    )

    add_card(slide, 7.20, 3.96, 5.65, 1.56, fill=TEAL_SOFT, border=TEAL, accent_left=TEAL, accent_size=0.07)
    add_textbox(slide, 7.44, 4.10, 5.20, 0.28, "Zero Double-Counting Reference-Plane Rule", size=11.4, bold=True, color=TEAL)
    tf_zd = add_textbox(slide, 7.44, 4.41, 5.20, 1.00)
    add_rich_paragraphs(
        tf_zd,
        [
            {"runs": [("•  ", {"bold": True}), ("L_feed and NF are referred into ", {}), ("T_sys", {"font": FONT_MONO, "size": 9.3, "bold": True}), (" at the antenna terminal — ", {}), ("never subtracted again from C", {"bold": True, "color": NAVY}), (" or re-added to kTB.", {})], "space_after": 3.5},
            {"runs": [("•  ", {"bold": True}), ("Aperture efficiency η_ap counted once; Link Margin kept strictly outside L_path. MATLAB assertions verify < ", {}), ("10⁻⁶ dB", {"font": FONT_MONO, "size": 9.1, "bold": True}), (".", {})], "space_after": 0},
        ],
        default_size=9.5,
        line_spacing=1.13,
    )

    add_card(slide, 7.20, 5.70, 5.65, 1.22, fill=ORANGE_SOFT, border=ORANGE, accent_left=ORANGE, accent_size=0.07)
    add_textbox(slide, 7.44, 5.83, 5.20, 0.28, "Sky-Looking Rain-Noise Penalty (+15 mm/h)", size=11.4, bold=True, color=ORANGE)
    tf_sn = add_textbox(slide, 7.44, 6.14, 5.20, 0.70)
    add_rich_paragraphs(
        tf_sn,
        [
            {"runs": [("Sky noise jumps ", {}), ("45.0 K → 250.0 K", {"bold": True, "color": ORANGE}), (", raising T_sys from 333.6 → 538.6 K. That cuts G/T by an extra ", {}), ("2.08 dB", {"bold": True, "color": RED}), (" on top of 11.67 dB rain attenuation.", {})], "space_after": 0},
        ],
        default_size=9.6,
        line_spacing=1.14,
    )

    set_notes(
        slide,
        "SÜRE: 1:15 (Öğrenci 2 — Çalışılmış Hesap #4) — Geçen: 10:25 → 11:40.\n\n"
        "ÖNE ÇIKAN SAVUNMA NOKTALARI #4 ve #5:\n"
        "- F1 (31.15 GHz) için EIRP → T_sys → G/T → C/N₀ → Eb/N₀ → Margin sırasını net adımlarla okuyun (clear sky: 36.30 dB; 15 mm/h: 22.55 dB).\n"
        "- Zero double-counting disiplinini mutlaka vurgulayın: L_feed ve NF, anten terminali referans düzleminde T_sys içine dahil edildi; C'den ikinci kez düşülmedi ve kTB'ye tekrar eklenmedi. MATLAB assertion'larımız tüm tutarlılıkları 10⁻⁶ dB hassasiyetle doğruluyor.\n"
        "- 15 mm/h yağmurda gökyüzü gürültüsü 45 K'dan 250 K'ya sıçradığı için 11.67 dB attenuation üzerine ayrıca 2.08 dB ekstra G/T cezası geldiğini belirtin."
    )


def build_slide_13_rain_impact(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Rain Attenuation & Sky-Noise Rise: P.618-approx. vs. Uniform",
        "At 50 mm/h on F1, P.618-approx. keeps +6.10 dB (+3.92 dB SK) while the uniform-layer bound fails (−5.09 dB)",
        "STUDENT 2  ·  0:55",
        ORANGE,
        "13 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig5_rain_impact_comparison.png", 0.48, 1.03, 12.37, 3.80, frame=True, pad=0.06)

    # Bottom left: Rain-rate table
    add_textbox(slide, 0.48, 4.91, 8.15, 0.25, "F1 (31.15 GHz, P1, L_rain = 4.17 km) — Attenuation, Sky Noise & Margin vs. Rain Rate", size=9.6, bold=True, color=NAVY)
    build_table(
        slide,
        0.48,
        5.18,
        8.15,
        1.80,
        headers=["R [mm/h]", "γ_r [dB/km]", "A_r (P.618ap)", "A_r (Unif.)", "T_a [K]", "T_sys [K]", "Mrg (P.618ap)", "Mrg (Unif.)"],
        rows=[
            ["0", "0.000", "0.00 dB", "0.00 dB", "45.0", "333.6", "36.30 dB", "36.30 dB"],
            ["5", "1.031", "4.30 dB", "4.30 dB", "183.2", "471.8", "30.49 dB", "30.49 dB"],
            ["15", "2.961", "11.67 dB", "12.34 dB", "250.0", "538.6", "22.55 dB", "21.86 dB"],
            ["30", "5.760", "19.51 dB", "24.00 dB", "262.5", "551.2", "14.61 dB", "10.11 dB"],
            ["50", "9.407", "28.00 dB", "39.19 dB", "264.7", "553.3", "6.10 dB", "-5.09 dB"],
        ],
        col_widths=[0.88, 1.00, 1.04, 1.04, 0.80, 0.90, 1.24, 1.25],
        font_size=9.1,
        header_size=8.9,
        col_aligns=[PP_ALIGN.CENTER] + [PP_ALIGN.RIGHT] * 7,
        bold_cols={0, 6, 7},
        highlight_rows={4: ORANGE_SOFT},
        cell_color_overrides={(4, 6): GREEN, (4, 7): RED, (4, 3): RED},
    )

    # Bottom right: Why models diverge
    add_card(slide, 8.83, 4.94, 4.02, 2.04, fill=WHITE, border=BORDER, accent_left=ORANGE)
    add_textbox(slide, 9.05, 5.08, 3.64, 0.28, "Why the Two Rain Models Diverge", size=11.0, bold=True, color=NAVY)
    tf_rn = add_textbox(slide, 9.05, 5.40, 3.64, 1.48)
    add_rich_paragraphs(
        tf_rn,
        [
            {"runs": [("•  Uniform Layer (~43 mm/h max): ", {"bold": True, "color": RED}), ("Assumes peak cloudburst fills all 4.17 km simultaneously → conservative worst-case bound.", {})], "space_after": 4.5},
            {"runs": [("•  P.618-approx. (>60 max): ", {"bold": True, "color": TEAL}), ("Applies P.618 horizontal r₀.₀₁ factor across arbitrary R (not full Muğla R₀.₀₁ exceedance stat.).", {})], "space_after": 4.5},
            {"runs": [("•  Sky-Temp Saturation: ", {"bold": True}), ("T_a rises sharply toward T_m = 265 K (264.7 K @50 mm/h).", {})], "space_after": 0},
        ],
        default_size=9.3,
        line_spacing=1.13,
    )

    set_notes(
        slide,
        "SÜRE: 0:55 (Öğrenci 2) — Geçen: 11:40 → 12:35.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- İki modeli birlikte raporlamanın dürüst gerekçesi: Kodumuz tam istatistiksel Muğla R₀.₀₁ exceedance yöntemi yerine ITU-R P.618 yatay yol küçültme faktörü r₀.₀₁'i her yağmur hızına uyguluyor; bu yüzden adına 'P.618-based approximation' (P.618-approx.) diyoruz ve muhafazakâr uniform sınırı (−5.09 dB, ~43 mm/h kesinti) yanına koyuyoruz.\n"
        "- Sağdaki turuncu kesikli eğriye dikkat çekin: anten gökyüzü sıcaklığı 45 K'dan hızla yükselip 50 mm/h'de 264.7 K'da (T_m = 265 K) doyuma ulaşıyor.\n"
        "- Sub-6 alternatifi F4 (2.15 GHz) tüm grafik boyunca ~35.3 dB'de düz çizgi olarak kalıyor."
    )


def build_slide_14_alternatives(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Alternative Trade-Offs: Positions, Bands & Power/Aperture",
        "Complete quantitative comparison across P1–P3 positions, F1–F4 feeder bands/modulations, and A1–A3 dish/power options",
        "STUDENT 2  ·  1:05",
        ORANGE,
        "14 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig6_alternative_designs_matrix.png", 0.48, 1.03, 12.37, 4.00, frame=True, pad=0.06)

    cols = [
        (
            TEAL,
            "A. HAPS Positions (θ_min ≥ 25°)",
            [
                ("P1 [0, -25]  ★", "PASS (30.8° / SK 27.7°) · 6.10 dB @50", TEAL),
                ("P2 [0, 0]", "12.11 dB worst-link (storm fallback) · FAIL 20.1°", NAVY),
                ("P3 [0, -40]", "PASS 34.8° · GS FAILS storm (−3.60 dB)", RED),
            ],
        ),
        (
            ORANGE,
            "B. Freq. & Modulation (P1, A1)",
            [
                ("F1: 31.15G QPSK ★", "17.5 MHz · 6.10 dB @50 (>60 max)", TEAL),
                ("F2: 31.15G 16QAM", "8.75 MHz · 2.10 dB @50 (~55 max)", NAVY),
                ("F3: 38.50G QPSK", "17.5 MHz · FAILS (−1.82 dB, ~46 max)", RED),
                ("F4: 2.15G QPSK", "Benchmark only (Res. 221 = service link)", TEXT_MUTED),
            ],
        ),
        (
            GREEN,
            "C. Power/Aperture (non-iso EIRP+G_r)",
            [
                ("A1: 0.45 m GS ★", "0.00 dB net · θ_3dB ≈ 1.50° (easy track)", TEAL),
                ("A2: 2.0 W RF", "+3.57 dB net · 81.82 W DC · 9.67 dB", NAVY),
                ("A3: 0.90 m GS", "+2.04 dB net · 0.75° beam (fixed-site)", GREEN),
            ],
        ),
    ]
    cw = 3.96
    gap = 0.245
    for i, (acc, title, items) in enumerate(cols):
        x = 0.48 + i * (cw + gap)
        add_card(slide, x, 5.14, cw, 1.84, fill=WHITE, border=BORDER, accent_top=acc, accent_size=0.065)
        add_textbox(slide, x + 0.15, 5.26, cw - 0.30, 0.28, title, size=10.8, bold=True, color=NAVY)
        tf = add_textbox(slide, x + 0.15, 5.58, cw - 0.30, 1.32)
        paras = []
        for label, desc, lcol in items:
            paras.append(
                {
                    "runs": [(label + ":  ", {"bold": True, "size": 9.0, "color": lcol}), (desc, {"size": 8.9, "color": TEXT_DARK})],
                    "space_after": 3.5 if len(items) == 4 else 6.0,
                    "line_spacing": 1.12,
                }
            )
        add_rich_paragraphs(tf, paras)

    set_notes(
        slide,
        "SÜRE: 1:05 (Öğrenci 2) — Geçen: 12:35 → 13:40.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Figure 6'daki üç paneli soldan sağa özetleyin:\n"
        "  (A) Konum: Açık söyleyelim — saf en zayıf link margin'inde P2 (12.11 dB) P1'i (6.10 dB) geçer (fırtına yedeği). Ama dağlık Muğla'da θ_min,access ≥ 25° şartını sadece P1 sağlar (30.8° nom / 27.7° SK vs. P2 20.1° / 18.5°). P3 fırtınada düşer (−3.60 dB).\n"
        "  (B) Frekans/Modülasyon: F2 (16QAM) bant genişliğini yarılar. F3 (38.5 GHz) fırtınada düşer. F4 (2.15 GHz) yalnızca sub-6 benchmark'tır çünkü Res. 221 feeder değil service link içindir (artı dev anten).\n"
        "  (C) Güç/Açıklık: A2 (+3.57 dB net) ve A3 (+2.04 dB net) eşit EIRP+G_r karşılaştırması değildir! A1, kompakt 0.45 m anteni ve 2× geniş hüzmesi (1.50° vs. 0.75°) sayesinde daha kolay takip ve düşük rüzgar yükü sunar; A3 sabit tesis yükseltmesidir."
    )


def build_slide_15_coverage(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Coverage Boundaries: Geometric vs. Link-Budget Reality",
        "Line-of-sight elevation footprints dramatically overstate usable Ka-band coverage during severe 50 mm/h storms",
        "STUDENT 2  ·  0:50",
        ORANGE,
        "15 / 16",
    )

    add_picture_fit(slide, FIG_DIR / "fig7_coverage_boundaries.png", 0.48, 1.03, 12.37, 4.42, frame=True, pad=0.06)

    cards = [
        ("70.50 km", "Geometric θ_min = 15° Radius", "15,614 km² area  ·  20°: 52.38 km (8,619 km²)\n30°: 33.24 km (3,472 km²)", NAVY, NAVY),
        ("34.0 km", "F1 (31.15 GHz) @ 50 mm/h", "48% of 15° geometric radius.\nMuğla GS at 25.0 km sits safely inside.", TEAL, TEAL),
        ("22.5 km", "F3 (38.50 GHz) @ 50 mm/h", "Only 32% of 15° geometric radius.\nMuğla GS at 25.0 km FALLS OUTSIDE!", RED, RED),
        ("Core Lesson", "Geometry ≠ Service Coverage", "Elevation checks only LoS. Rain fade, sky-noise rise & beam pointing define usable radius.", ORANGE, ORANGE),
    ]
    cw = 2.94
    gap = 0.203
    for i, (big, sub, body, acc, big_col) in enumerate(cards):
        x = 0.48 + i * (cw + gap)
        add_card(slide, x, 5.58, cw, 1.40, fill=WHITE, border=BORDER, accent_top=acc, accent_size=0.07)
        add_textbox(slide, x + 0.14, 5.70, cw - 0.28, 0.40, big, size=20 if i < 3 else 15.5, bold=True, color=big_col)
        add_textbox(slide, x + 0.14, 6.10, cw - 0.28, 0.25, sub, size=9.6, bold=True, color=NAVY)
        add_textbox(slide, x + 0.14, 6.36, cw - 0.28, 0.54, body, size=8.6, color=TEXT_MUTED, line_spacing=1.15)

    set_notes(
        slide,
        "SÜRE: 0:50 (Öğrenci 2) — Geçen: 13:40 → 14:30.\n\n"
        "ÖNE ÇIKAN SAVUNMA NOKTASI #8 (Hafta 4 Temel Çıkarımı):\n"
        "- Sol panel: 2.55 GHz UAV access linki 15° geometrik kapsama alanının (70.50 km yarıçap, 15,614 km²) tamamında güçlü kalıyor.\n"
        "- Sağ panel: Ka-band feeder gerçeği! 50 mm/h fırtınada F1'in kullanılabilir yarıçapı 70.50 km'den 34.0 km'ye (%48) düşüyor — GS 25.0 km'de olduğu için içeride kalıyor. F3 (38.50 GHz) ise 22.5 km'ye kadar daralıp GS'yi dışarıda bırakıyor!\n"
        "- Kapanış mesajı: Sadece geometrik görüş açısı (LoS) servis garantisi değildir; yağmur zayıflaması ve gökyüzü gürültüsü asıl sınırı belirler."
    )


def build_slide_16_conclusions(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    set_slide_bg(slide, NAVY)

    add_rect(slide, 0, 0, 13.333, 0.08, fill=TEAL)
    add_rect(slide, 8.8, 0, 4.533, 0.08, fill=ORANGE)

    add_pill(slide, 0.65, 0.42, 3.00, 0.32, "CONCLUSIONS & BASELINE SELECTION", fill=NAVY_CARD, text_color=RGBColor(0x7E, 0xD6, 0xD9), size=8.8, border=TEAL)
    add_pill(slide, 10.65, 0.42, 2.03, 0.32, "WRAP-UP  ·  0:30", fill=ORANGE, text_color=WHITE, size=8.8)

    add_textbox(slide, 0.65, 0.88, 12.0, 0.54, "Winning Architecture Meets All Power, Regulatory & Storm Targets", size=24, bold=True, color=WHITE)

    # Selected baseline banner
    add_pill(
        slide,
        0.65,
        1.56,
        12.03,
        0.54,
        "P1 [0, -25] km   ·   Sunglider HALE (20 km MSL)   ·   2.55 GHz FDMA Access   ·   31.15 GHz QPSK (F1)   ·   A1 Dishes (0.15 / 0.45 m)",
        fill=TEAL,
        text_color=WHITE,
        size=11.4,
        bold=True,
    )

    # 4 Outcome KPI cards
    cards = [
        ("15.56–21.03 dB", "Access Link Margin", "UAV 1–4 @ 2.55 GHz FDMA\nOnly −0.01 dB drop at 50 mm/h", TEAL),
        ("6.10 dB @50 mm/h", "Feeder Margin (F1)", "36.30 dB clr (35.54 SK) · P.618-approx.\nUniform bound: −5.09 dB @50", ORANGE),
        ("73.86 W DC", "HAPS Payload Budget", "24.6% of Sunglider 300 W\n1.108 kWh (4.43 kg) night battery", GREEN),
        ("0.166–0.238 ms", "Propagation Delay", "One-way UAV → HAPS → GS\n≪ codec & buffering latency", RGBColor(0x4E, 0xA8, 0xDE)),
    ]
    cw = 2.83
    gap = 0.236
    for i, (big, title, sub, acc) in enumerate(cards):
        x = 0.65 + i * (cw + gap)
        add_card(slide, x, 2.38, cw, 1.72, fill=NAVY_CARD, border=NAVY_LIGHT, accent_top=acc, accent_size=0.075)
        add_textbox(slide, x + 0.16, 2.60, cw - 0.32, 0.44, big, size=19.5 if i != 1 else 17.5, bold=True, color=WHITE)
        add_textbox(slide, x + 0.16, 3.08, cw - 0.32, 0.28, title, size=11.0, bold=True, color=RGBColor(0xD3, 0xE2, 0xEF))
        add_textbox(slide, x + 0.16, 3.38, cw - 0.32, 0.56, sub, size=9.2, color=TEXT_LIGHT_MUTED, line_spacing=1.2)

    # Adaptive Operational Upgrades strip
    add_textbox(slide, 0.65, 4.38, 12.0, 0.28, "ADAPTIVE UPGRADE PATHS FOR EXTREME STORM SEASONS", size=9.2, bold=True, color=RGBColor(0xF6, 0xAD, 0x7A))
    upgrades = [
        ("Reposition  P1 → P2", "+8.68 dB storm margin (14.78 dB @50 mm/h)\nUAV 4 remains healthy at 12.11 dB", TEAL),
        ("Upgrade GS Dish  A1 → A3", "0.90 m ground dish gives +2.04 dB margin\nLowers HAPS DC draw (73.86 → 73.18 W)", GREEN),
        ("Adaptive Coding & Mod. (ACM)", "Switch F2 (16QAM) ↔ F1 (QPSK)\nSaves 50% BW in clear sky (8.75 MHz)", ORANGE),
    ]
    uw = 3.85
    ugap = 0.24
    for i, (head, desc, col) in enumerate(upgrades):
        x = 0.65 + i * (uw + ugap)
        add_card(slide, x, 4.72, uw, 0.96, fill=NAVY_CARD, border=col, accent_left=col, accent_size=0.07)
        add_textbox(slide, x + 0.18, 4.84, uw - 0.28, 0.26, head, size=11.2, bold=True, color=WHITE)
        add_textbox(slide, x + 0.18, 5.12, uw - 0.28, 0.48, desc, size=9.1, color=RGBColor(0xD3, 0xE2, 0xEF), line_spacing=1.18)

    # Q&A / Live Demo callout box
    add_card(slide, 0.65, 5.94, 12.03, 0.96, fill=RGBColor(0x1C, 0x3D, 0x5A), border=ORANGE, accent_left=ORANGE, accent_size=0.09)
    add_textbox(slide, 0.96, 6.06, 8.2, 0.36, "5-Minute Q&A  &  Live MATLAB Parameter Demo", size=17.5, bold=True, color=WHITE)
    add_textbox(slide, 0.96, 6.45, 8.5, 0.30, "params_config.m  →  run_all_analyses.m  updates all tables, assertions, 7 figures & metrics.json live", size=10.2, font=FONT_MONO, color=RGBColor(0x7E, 0xD6, 0xD9))
    add_pill(slide, 9.85, 6.18, 2.55, 0.48, "Questions?  →  Backup A/B", fill=ORANGE, text_color=WHITE, size=10.5)

    add_textbox(slide, 0.65, 7.08, 10.0, 0.26, "EE 563 Project 1  ·  Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)", size=8.5, color=TEXT_LIGHT_MUTED)
    add_textbox(slide, 11.2, 7.08, 1.48, 0.26, "16 / 16", size=9.0, bold=True, color=WHITE, align=PP_ALIGN.RIGHT)

    set_notes(
        slide,
        "SÜRE: 0:30 (Öğrenci 2 kapanış) — Geçen: 14:30 → 15:00.\n\n"
        "KONUŞMA NOKTALARI:\n"
        "- Kazanan baseline mimarimizi tek cümlede özetleyin: P1 + Sunglider HALE + 2.55 GHz FDMA + 31.15 GHz QPSK (F1) + A1 antenler.\n"
        "- 4 temel KPI'ı ve aşırı fırtına sezonları için 3 adaptif iyileştirme yolunu (P1→P2 konumlama, A1→A3 0.90 m yer anteni, ACM F2↔F1) kısaca işaret edin.\n"
        "- Teşekkür edip 5 dakikalık soru-cevap bölümünü açın; istenirse params_config.m üzerinden canlı MATLAB parametresi değiştirebileceğimizi ve hemen arkada Backup A/B slaytlarının hazır olduğunu söyleyin."
    )


def build_slide_17_backup_a(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Backup A — Defense Cheat Sheet: Key Proofs & Misconceptions",
        "Pre-prepared technical proofs for the four most common EE 563 Q&A traps",
        "Q&A BACKUP  ·  A",
        NAVY,
        "Backup A",
    )

    cards = [
        (
            0.48, 1.12, TEAL,
            "1. Why P1 Over P2 & Flat-Earth Sign Flip",
            [
                ("•  P1 vs. P2 (θ_min,access ≥ 25°): ", "P2 wins pure worst-link margin (12.11 vs. 6.10 dB @50 mm/h) — storm fallback — but fails ≥25° (20.11°, SK 18.46°). P1 passes (30.80°, SK 27.68°)."),
                ("•  Flat-Earth Error Sign: ", "Holding horizontal arc x fixed → Earth curves down → flat underestimates (−0.130%). Slides held θ fixed (+0.5% overestimate)."),
                ("•  Verification: ", "calc_geometry.m cross-checks forward cosine law vs. inverse formula within 10⁻⁶ km on every link."),
            ],
        ),
        (
            6.79, 1.12, ORANGE,
            "2. Zero Double-Counting & P.618-approx. Caveat",
            [
                ("•  Antenna-Terminal Plane: ", "T_sys = T_a + (L_feed − 1)T_phys + L_feed·T_e refers all Rx losses/noise to antenna terminal — never re-subtract L_feed or re-add NF."),
                ("•  P.618-approx. Honesty: ", "Applies ITU-R P.618 horizontal r₀.₀₁ factor across arbitrary R (not full statistical Muğla R₀.₀₁ exceedance). Both P.618-approx. (+6.10 dB) & Uniform (−5.09 dB) reported."),
                ("•  Assertions: ", "calc_link_budget.m verifies C/N & Eb/N₀ consistency to < 10⁻⁶ dB."),
            ],
        ),
        (
            0.48, 4.10, GREEN,
            "3. Why F4 Fails, Patch Roll-Off & 2 W UAV Tx",
            [
                ("•  Why Not F4 (2.15 GHz)? ", "ITU RR 5.388A / Res. 221 allocates 2110–2170 MHz strictly to HIBS service (access) links — NOT feeder links — plus huge 0.6/1.2 m dishes."),
                ("•  UAV Patch @ ζ = 59.2°: ", "Real patch drops ~3–6 dB off zenith + banking; 15.56 dB (14.85 SK) absorbs it."),
                ("•  Why 2.00 W / UAV? ", "Deliberate roll-off & banking headroom; could cut Tx power or raise mod. order with tracking antennas."),
            ],
        ),
        (
            6.79, 4.10, NAVY_LIGHT,
            "4. A1 vs. A3, Regenerative Relay & Payload Scope",
            [
                ("•  A1 vs. A3 (non-iso EIRP+G_r): ", "A2 adds +3.57 dB net; A3 adds +2.04 dB net. A1 (0.45 m, θ_3dB ≈ 1.50°) trades margin for 2× easier tracking vs. A3 (0.90 m, 0.75°)."),
                ("•  Payload Scope: ", "12/25/15/12 W are assumed estimates; 78 m/10-motor propulsion is multi-kW (excluded)."),
                ("•  Hierarchy: ", "R_b,net (20) → R_b,info (21) → R_s=B_n (14) → B_occ (17.5 MHz)."),
            ],
        ),
    ]

    for x, y, acc, heading, bullets in cards:
        add_card(slide, x, y, 6.06, 2.78, fill=WHITE, border=BORDER, accent_top=acc, accent_size=0.07)
        add_textbox(slide, x + 0.22, y + 0.18, 5.62, 0.34, heading, size=11.8, bold=True, color=NAVY)
        tf = add_textbox(slide, x + 0.22, y + 0.60, 5.62, 2.02)
        paras = []
        for lead, body in bullets:
            if not body:
                paras.append({"runs": [(lead, {"font": FONT_MONO, "size": 9.3, "bold": True, "color": acc})], "space_after": 3.5})
            else:
                paras.append({"runs": [(lead, {"bold": True, "size": 9.8, "color": acc}), (body, {"size": 9.7, "color": TEXT_DARK})], "space_after": 7.5, "line_spacing": 1.15})
        add_rich_paragraphs(tf, paras)

    set_notes(
        slide,
        "SORU-CEVAP YEDEK SLAYT A — 15:00 dakikalık ana sunuma dahil değildir.\n"
        "5 dakikalık soru-cevap sırasında hoca aşağıdaki konulardan soru sorarsa bu slaytı açın:\n"
        "- Düz Dünya hatasındaki işaret farkı (sabit yatay yay x vs. sabit elevation θ)\n"
        "- Referans düzlemi tutarlılığı / L_feed, NF ve η_ap'nin çift sayılmaması\n"
        "- 20 km MSL'de neden 0.25 W RF çıkış gücünün yeterli olduğu\n"
        "- Regenerative vs. transparent röle ayrımı ve R_b,net / R_b,info / R_s / B_n / B_occ tanımları."
    )


def build_slide_18_backup_b(prs: Presentation, m: dict[str, str]) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_chrome(
        slide,
        "Backup B — Live MATLAB “What-If?” Table & Q&A Split",
        "Edit any field in matlab/params_config.m and run run_all_analyses to update every table, figure & doc live",
        "Q&A BACKUP  ·  B",
        NAVY,
        "Backup B",
    )

    add_textbox(slide, 0.48, 1.06, 8.20, 0.30, "Live MATLAB Parameter Tweak Cheat Table (matlab/params_config.m)", size=12.0, bold=True, color=NAVY)
    build_table(
        slide,
        0.48,
        1.42,
        8.25,
        5.04,
        headers=["Instructor “What-If?” Question", "Field in params_config.m", "Current", "Test"],
        rows=[
            ["Remove framing overhead (raw net rates)", "P.framing_overhead", "0.05", "0.0"],
            ["Try exact 4-UAV centroid position", "P.haps_positions(1).pos_km", "[0, -25]", "[3.75, -31.25]"],
            ["Use conservative uniform rain model", "P.rain_model", "'p618'", "'uniform'"],
            ["Size battery for winter 14.5 h night", "P.haps_pwr.t_night_h", "12.0", "14.5"],
            ["Double feeder RF transmit power", "F1.Pt_W", "0.25", "0.50"],
            ["Stronger LDPC FEC (lower req Eb/N₀)", "F1.EbN0_req_dB", "4.5", "3.0"],
            ["Double UAV patrol altitude", "P.h_uav_km", "2.500", "5.000"],
            ["Increase Muğla rain height to 4.0 km", "P.h_rain_km", "3.2", "4.0"],
        ],
        col_widths=[3.10, 2.75, 1.05, 1.35],
        font_size=9.3,
        header_size=9.3,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.LEFT, PP_ALIGN.CENTER, PP_ALIGN.CENTER],
        highlight_rows={2: ORANGE_SOFT, 4: TEAL_SOFT},
    )

    add_textbox(slide, 0.48, 6.56, 8.25, 0.32, "Tip: Close outputs/summary_tables.xlsx in Excel before running run_all_analyses so MATLAB overwrites cleanly.", size=8.9, italic=True, color=TEXT_MUTED)

    # Right: 2-student Q&A hand-off matrix
    add_textbox(slide, 8.98, 1.06, 3.87, 0.30, "2-Student Q&A Ownership Split", size=12.0, bold=True, color=NAVY)
    build_table(
        slide,
        8.98,
        1.42,
        3.87,
        3.92,
        headers=["Question Topic", "Primary", "Backup"],
        rows=[
            ["Geometry, P1 & MSL datum", "Student 1", "Student 2"],
            ["Station-keeping cylinder", "Student 1", "Student 2"],
            ["UAV/HAPS & airship v³", "Student 1", "Student 2"],
            ["DC power & night battery", "Student 1", "Student 2"],
            ["ITU Region 1 / BTK / SHGM", "Student 2", "Student 1"],
            ["FDMA vs. TDMA & relay", "Student 2", "Student 1"],
            ["RF budgets, G/T & ref. plane", "Student 2", "—"],
            ["Rain, delay & coverage", "Student 2", "Student 1"],
            ["Live MATLAB file edits", "Student 1", "Student 2"],
        ],
        col_widths=[2.13, 0.87, 0.87],
        font_size=9.0,
        header_size=9.0,
        col_aligns=[PP_ALIGN.LEFT, PP_ALIGN.CENTER, PP_ALIGN.CENTER],
        cell_color_overrides={
            (0, 1): TEAL, (1, 1): TEAL, (2, 1): TEAL, (3, 1): TEAL, (8, 1): TEAL,
            (4, 1): ORANGE, (5, 1): ORANGE, (6, 1): ORANGE, (7, 1): ORANGE,
        },
        cell_bold_overrides={(r, 1) for r in range(9)},
    )

    add_card(slide, 8.98, 5.52, 3.87, 1.36, fill=TEAL_SOFT, border=TEAL, accent_left=TEAL, accent_size=0.065)
    add_textbox(slide, 9.18, 5.64, 3.50, 0.26, "Quick Terrain & Smoke Answer", size=10.5, bold=True, color=TEAL)
    tf_ts = add_textbox(slide, 9.18, 5.93, 3.50, 0.88)
    add_rich_paragraphs(
        tf_ts,
        [
            {"runs": [("h_UAV = 2.5 km & θ > 30.8° clear ~1–1.5 km ridges. Fine smoke/ash at 2.55 GHz causes negligible attenuation, though local updrafts affect pointing.", {"size": 8.8, "color": TEXT_DARK})], "space_after": 0, "line_spacing": 1.15},
        ],
    )

    set_notes(
        slide,
        "SORU-CEVAP YEDEK SLAYT B — 15:00 dakikalık ana sunuma dahil değildir.\n"
        "- Soru-cevap sırasında MATLAB'de params_config.m dosyasını açık tutun. Öğrenci 1 parametreyi güncellerken Öğrenci 2 yeni margin sonuçlarını yorumlayabilir.\n"
        "- Sağdaki görev dağılımı tablosu sayesinde iki öğrenci birbirinin sözünü kesmeden soruları rahatça paylaşabilir."
    )


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main() -> None:
    m = load_metrics()
    prs = Presentation()
    prs.slide_width = SLIDE_W
    prs.slide_height = SLIDE_H

    # Part I — Student 1 (Slides 1–8 · 7:30)
    build_slide_01_cover(prs, m)
    build_slide_02_mission(prs, m)
    build_slide_03_geometry_map(prs, m)
    build_slide_04_station_keeping(prs, m)
    build_slide_05_worked_calc_1(prs, m)
    build_slide_06_platforms(prs, m)
    build_slide_07_power_and_wind(prs, m)
    build_slide_08_worked_calc_2(prs, m)

    # Part II — Student 2 (Slides 9–16 · 7:30)
    build_slide_09_regulations(prs, m)
    build_slide_10_worked_calc_3(prs, m)
    build_slide_11_access_links(prs, m)
    build_slide_12_worked_calc_4(prs, m)
    build_slide_13_rain_impact(prs, m)
    build_slide_14_alternatives(prs, m)
    build_slide_15_coverage(prs, m)
    build_slide_16_conclusions(prs, m)

    # Appendix / Q&A Backups (Slides 17–18 · 5:00 Q&A)
    build_slide_17_backup_a(prs, m)
    build_slide_18_backup_b(prs, m)

    OUT_PPTX.parent.mkdir(parents=True, exist_ok=True)
    prs.save(str(OUT_PPTX))
    print(f"Saved {len(prs.slides)} slides to: {OUT_PPTX}")
    print(f"File size: {OUT_PPTX.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
