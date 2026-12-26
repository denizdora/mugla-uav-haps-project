"""Build a print-ready, comprehensive Turkish presentation study guide PDF
for EE 563 Project 1: Forest Fire Monitoring via UAV-HAPS (Mugla, Turkiye).

Renders self-contained HTML5/CSS3 (with all 7 MATLAB figures base64-embedded)
to A4 PDF via headless Google Chrome (or Microsoft Edge fallback).

Usage:
    $pyExe = py -c "import sys; print(sys.executable)"
    uv run --python "$pyExe" scripts/build_study_pdf.py
"""

from __future__ import annotations

import base64
import html
import json
import math
import subprocess
from pathlib import Path

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
ROOT = Path(__file__).resolve().parents[1]
METRICS_PATH = ROOT / "outputs" / "metrics.json"
FIG_DIR = ROOT / "outputs" / "figures"
SCRATCH_HTML = Path(
    r"C:\Users\Dell\.gemini\antigravity\brain\1c38d52d-40a9-4077-b190-046a4c154e33\scratch\calisma_rehberi_TR.html"
)
OUT_PDF = ROOT / "outputs" / "mugla_uav_haps_calisma_rehberi_TR.pdf"

CHROME_CANDIDATES = [
    Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
    Path(r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"),
    Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
]


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
def load_metrics() -> dict[str, str]:
    with METRICS_PATH.open("r", encoding="utf-8") as f:
        return json.load(f)


def fig_data_uri(filename: str) -> str:
    path = FIG_DIR / filename
    b64 = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:image/png;base64,{b64}"


def e(val: str) -> str:
    return html.escape(str(val))


def compute_derivation_values() -> dict[str, str]:
    """Compute intermediate step-by-step values matching MATLAB formulas exactly."""
    c = 2.99792458e8
    kB = 1.380649e-23
    T0 = 290.0
    Re = 6371.0

    # Geometry: UAV 4 -> P1
    x_u4 = math.hypot(25.0 - 0.0, -40.0 - (-25.0))
    dh_u4 = 20.0 - 2.5
    r0_u4 = Re + 2.5
    r1 = Re + 20.0
    beta_u4 = x_u4 / Re
    d_flat_u4 = math.hypot(x_u4, dh_u4)
    d_sph_u4 = math.sqrt(r0_u4**2 + r1**2 - 2 * r0_u4 * r1 * math.cos(beta_u4))
    el_u4 = math.degrees(math.asin((r1 * math.cos(beta_u4) - r0_u4) / d_sph_u4))
    zen_u4 = 90.0 - el_u4
    err_u4 = 100.0 * (d_flat_u4 - d_sph_u4) / d_sph_u4

    # Geometry: P1 -> GS
    x_gs = 25.0
    r0_gs = Re + 0.660
    beta_gs = x_gs / Re
    d_sph_gs = math.sqrt(r0_gs**2 + r1**2 - 2 * r0_gs * r1 * math.cos(beta_gs))
    el_gs = math.degrees(math.asin((r1 * math.cos(beta_gs) - r0_gs) / d_sph_gs))
    L_rain_gs = (3.2 - 0.660) / math.sin(math.radians(el_gs))

    # F1 (31.15 GHz) Dish gains & noise temp
    f_f1 = 31.15e9
    lam_f1 = c / f_f1
    Gt_f1 = 10 * math.log10(0.60) + 20 * math.log10(math.pi * 0.15 / lam_f1)
    Gr_f1 = 10 * math.log10(0.65) + 20 * math.log10(math.pi * 0.45 / lam_f1)
    FSPL_f1 = 20 * math.log10(4 * math.pi * d_sph_gs * 1e3 / lam_f1)
    Agas_f1 = 0.28 / math.sin(math.radians(el_gs))
    Acloud_f1 = 0.18 / math.sin(math.radians(el_gs))
    Atot_atm_f1 = Agas_f1 + Acloud_f1

    Lfeed_gs_lin = 10 ** (1.0 / 10.0)
    Te_gs = T0 * (10 ** (2.0 / 10.0) - 1.0)
    Tfeed_gs = (Lfeed_gs_lin - 1.0) * 290.0
    Trx_ref_gs = Lfeed_gs_lin * Te_gs
    Tsys_gs_clr = 45.0 + Tfeed_gs + Trx_ref_gs
    GoT_gs_clr = Gr_f1 - 10 * math.log10(Tsys_gs_clr)

    # Rain 15 mm/h & 50 mm/h on F1 (P.618 vs uniform)
    gamma_15 = 0.220 * (15.0**0.960)
    LG = L_rain_gs * math.cos(math.radians(el_gs))
    r_p618_15 = 1.0 / (1.0 + 0.78 * math.sqrt(LG * gamma_15 / 31.15) - 0.38 * (1.0 - math.exp(-2.0 * LG)))
    Ar_15_p618 = gamma_15 * L_rain_gs * r_p618_15
    att_lin_15 = 10 ** (-Ar_15_p618 / 10.0)
    Ta_15 = 45.0 * att_lin_15 + 265.0 * (1.0 - att_lin_15)
    Tsys_15 = Ta_15 + Tfeed_gs + Trx_ref_gs
    GoT_15 = Gr_f1 - 10 * math.log10(Tsys_15)

    gamma_50 = 0.220 * (50.0**0.960)
    r_p618_50 = 1.0 / (1.0 + 0.78 * math.sqrt(LG * gamma_50 / 31.15) - 0.38 * (1.0 - math.exp(-2.0 * LG)))
    Ar_50_p618 = gamma_50 * L_rain_gs * r_p618_50
    Ar_50_unif = gamma_50 * L_rain_gs

    # HAPS Access Rx (ground-looking, 2.55 GHz)
    Lfeed_ac_lin = 10 ** (1.0 / 10.0)
    Te_ac = T0 * (10 ** (2.5 / 10.0) - 1.0)
    Tfeed_ac = (Lfeed_ac_lin - 1.0) * 250.0
    Trx_ref_ac = Lfeed_ac_lin * Te_ac
    Tsys_ac = 290.0 + Tfeed_ac + Trx_ref_ac
    GoT_ac = 12.0 - 10 * math.log10(Tsys_ac)

    # GEO FSPL comparison
    fspl_geo_diff = 20 * math.log10(36000.0 / d_sph_gs)

    # TDMA power derivation
    Rb_agg_info = 21.0e6
    Rs_tdma = (Rb_agg_info * 1.08) / (0.75 * 2)
    Bocc_tdma = Rs_tdma * 1.25
    pt_pen_dB = 10 * math.log10(Rs_tdma / 3.5e6)

    # Link margin clear F1
    EIRP_f1 = 10 * math.log10(0.25) - 1.5 + Gt_f1
    Lpath_f1_clr = FSPL_f1 + Atot_atm_f1 + 1.0 + 0.3 + 0.5
    CN0_f1_clr = EIRP_f1 + GoT_gs_clr - Lpath_f1_clr - 10 * math.log10(kB)
    EbN0_f1_clr = CN0_f1_clr - 10 * math.log10(21.0e6)

    return {
        "x_u4": f"{x_u4:.2f}",
        "beta_u4": f"{beta_u4:.6f}",
        "beta_u4_deg": f"{math.degrees(beta_u4):.3f}",
        "d_flat_u4": f"{d_flat_u4:.2f}",
        "d_sph_u4": f"{d_sph_u4:.2f}",
        "el_u4": f"{el_u4:.2f}",
        "zen_u4": f"{zen_u4:.2f}",
        "err_u4": f"{err_u4:.3f}",
        "d_sph_gs": f"{d_sph_gs:.2f}",
        "el_gs": f"{el_gs:.2f}",
        "sin_el_gs": f"{math.sin(math.radians(el_gs)):.4f}",
        "L_rain_gs": f"{L_rain_gs:.2f}",
        "LG": f"{LG:.2f}",
        "lam_f1_mm": f"{lam_f1*1e3:.3f}",
        "Gt_f1": f"{Gt_f1:.2f}",
        "Gr_f1": f"{Gr_f1:.2f}",
        "FSPL_f1": f"{FSPL_f1:.2f}",
        "Agas_f1": f"{Agas_f1:.2f}",
        "Acloud_f1": f"{Acloud_f1:.2f}",
        "Atot_atm_f1": f"{Atot_atm_f1:.2f}",
        "Lfeed_lin": f"{Lfeed_gs_lin:.4f}",
        "Te_gs": f"{Te_gs:.2f}",
        "Tfeed_gs": f"{Tfeed_gs:.1f}",
        "Trx_ref_gs": f"{Trx_ref_gs:.1f}",
        "Tsys_gs_clr": f"{Tsys_gs_clr:.1f}",
        "GoT_gs_clr": f"{GoT_gs_clr:.2f}",
        "gamma_15": f"{gamma_15:.3f}",
        "r_p618_15": f"{r_p618_15:.4f}",
        "Ar_15_p618": f"{Ar_15_p618:.2f}",
        "Ta_15": f"{Ta_15:.1f}",
        "Tsys_15": f"{Tsys_15:.1f}",
        "GoT_15": f"{GoT_15:.2f}",
        "got_drop_15": f"{GoT_gs_clr - GoT_15:.2f}",
        "gamma_50": f"{gamma_50:.3f}",
        "r_p618_50": f"{r_p618_50:.4f}",
        "Ar_50_p618": f"{Ar_50_p618:.2f}",
        "Ar_50_unif": f"{Ar_50_unif:.2f}",
        "Te_ac": f"{Te_ac:.2f}",
        "Tfeed_ac": f"{Tfeed_ac:.1f}",
        "Trx_ref_ac": f"{Trx_ref_ac:.1f}",
        "Tsys_ac": f"{Tsys_ac:.1f}",
        "GoT_ac": f"{GoT_ac:.2f}",
        "fspl_geo_diff": f"{fspl_geo_diff:.1f}",
        "Rs_tdma": f"{Rs_tdma/1e6:.3f}",
        "Bocc_tdma": f"{Bocc_tdma/1e6:.3f}",
        "pt_pen_dB": f"{pt_pen_dB:.2f}",
        "EIRP_f1": f"{EIRP_f1:.2f}",
        "Lpath_f1_clr": f"{Lpath_f1_clr:.2f}",
        "CN0_f1_clr": f"{CN0_f1_clr:.2f}",
        "EbN0_f1_clr": f"{EbN0_f1_clr:.2f}",
        "ten_log_rb": f"{10*math.log10(21.0e6):.2f}",
        "ten_log_bn": f"{10*math.log10(14.0e6):.2f}",
    }


def build_html(m: dict[str, str], d: dict[str, str]) -> str:
    figs = {f"fig{i}": fig_data_uri(name) for i, name in enumerate([
        "fig1_scenario_geometry_mugla.png",
        "fig2_haps_power_and_wind.png",
        "fig3_fdma_vs_tdma_and_spectrum.png",
        "fig4_uav_position_sweep.png",
        "fig5_rain_impact_comparison.png",
        "fig6_alternative_designs_matrix.png",
        "fig7_coverage_boundaries.png",
    ], start=1)}

    css = r"""
    @page {
        size: A4;
        margin: 13mm 13mm 15mm 13mm;
        @top-left {
            content: "EE 563 Proje 1  ·  Muğla UAV–HAPS Sunum Çalışma Rehberi";
            font-family: 'Segoe UI', Arial, sans-serif;
            font-size: 7.5pt;
            color: #607082;
            border-bottom: 0.6pt solid #D5DFE8;
            padding-bottom: 2.5mm;
            width: 100%;
        }
        @bottom-left {
            content: "İngilizce Slayt + Türkçe Anlatım  ·  15 dk Sunum + 5 dk Soru-Cevap";
            font-family: 'Segoe UI', Arial, sans-serif;
            font-size: 7.5pt;
            color: #607082;
        }
        @bottom-right {
            content: "Sayfa " counter(page) " / " counter(pages);
            font-family: 'Segoe UI', Arial, sans-serif;
            font-size: 7.8pt;
            font-weight: 700;
            color: #0D1F33;
        }
    }
    @page :first {
        margin: 0;
        @top-left { content: none; border: none; }
        @bottom-left { content: none; }
        @bottom-right { content: none; }
    }

    * { box-sizing: border-box; }
    body {
        margin: 0;
        padding: 0;
        font-family: 'Segoe UI', Arial, sans-serif;
        font-size: 8.8pt;
        line-height: 1.42;
        color: #1A2433;
        background: #FFFFFF;
    }

    code, .mono {
        font-family: 'Consolas', 'Courier New', monospace;
        font-size: 8.1pt;
        background: #EEF3F7;
        color: #0D1F33;
        padding: 0.6pt 3pt;
        border-radius: 2.5pt;
    }

    /* ---------------- COVER PAGE ---------------- */
    .cover {
        width: 210mm;
        height: 297mm;
        background: #FFFFFF;
        display: flex;
        flex-direction: column;
        page-break-after: always;
    }
    .cover-hero {
        background: linear-gradient(135deg, #0D1F33 0%, #15314F 65%, #007377 100%);
        color: #FFFFFF;
        padding: 16mm 15mm 12mm 15mm;
        position: relative;
        border-bottom: 4pt solid #D95319;
    }
    .eyebrow {
        display: inline-block;
        font-size: 7.8pt;
        font-weight: 700;
        letter-spacing: 0.8pt;
        color: #7ED6D9;
        border: 0.9pt solid #00A0A6;
        background: rgba(13, 31, 51, 0.55);
        padding: 3pt 9pt;
        border-radius: 12pt;
        margin-bottom: 6mm;
    }
    .cover-hero h1 {
        font-size: 27pt;
        line-height: 1.12;
        margin: 0 0 3.5mm 0;
        font-weight: 800;
        letter-spacing: -0.3pt;
    }
    .cover-sub {
        font-size: 11.5pt;
        color: #D9E6F2;
        margin: 0 0 6mm 0;
    }
    .cover-baseline {
        background: rgba(0, 115, 119, 0.45);
        border: 0.8pt solid #5FC2C5;
        border-radius: 4pt;
        padding: 3.5mm 4.5mm;
        font-size: 8.6pt;
        font-weight: 600;
        color: #FFFFFF;
    }
    .cover-body {
        padding: 7.5mm 14mm 10mm 14mm;
        flex: 1;
        display: flex;
        flex-direction: column;
        gap: 4.5mm;
    }
    .kpi-grid {
        display: grid;
        grid-template-columns: repeat(4, 1fr);
        gap: 3mm;
    }
    .kpi {
        border: 0.8pt solid #D5DFE8;
        border-top: 3pt solid #007377;
        border-radius: 3.5pt;
        padding: 3mm 3.2mm;
        background: #F7FAFC;
    }
    .kpi.orange { border-top-color: #D95319; }
    .kpi.green  { border-top-color: #267D4E; }
    .kpi.navy   { border-top-color: #0D1F33; }
    .kpi-val { font-size: 13pt; font-weight: 800; color: #0D1F33; line-height: 1.1; }
    .kpi-lbl { font-size: 7.6pt; font-weight: 700; color: #34495E; margin-top: 1.5pt; }
    .kpi-sub { font-size: 6.9pt; color: #607082; margin-top: 1pt; }

    .cover-box-title {
        font-size: 9.8pt;
        font-weight: 800;
        color: #0D1F33;
        margin: 0 0 2mm 0;
        padding-bottom: 1.2mm;
        border-bottom: 1.4pt solid #007377;
        display: flex;
        justify-content: space-between;
        align-items: baseline;
    }
    .cover-box-title span.tag {
        font-size: 7.5pt;
        font-weight: 700;
        color: #D95319;
    }
    .tips-grid {
        display: grid;
        grid-template-columns: 1fr 1fr;
        gap: 3mm;
    }
    .tip-card {
        background: #F4F7FA;
        border-left: 3pt solid #007377;
        padding: 2.8mm 3.5mm;
        border-radius: 0 3pt 3pt 0;
        font-size: 8.1pt;
        line-height: 1.38;
    }
    .tip-card.orange { border-left-color: #D95319; background: #FDF4EE; }

    /* ---------------- SECTIONS ---------------- */
    .section-break { page-break-before: always; }
    h2.sec-title {
        font-size: 14pt;
        font-weight: 800;
        color: #0D1F33;
        margin: 0 0 2.5mm 0;
        padding: 2mm 0 2mm 3.5mm;
        border-left: 4.5pt solid #007377;
        border-bottom: 1pt solid #D5DFE8;
        break-after: avoid;
        page-break-after: avoid;
    }
    h2.sec-title.orange { border-left-color: #D95319; }
    h2.sec-title.navy   { border-left-color: #0D1F33; }
    h2.sec-title .sec-sub {
        display: block;
        font-size: 8pt;
        font-weight: 500;
        color: #526275;
        margin-top: 1pt;
    }

    h3.sub-title {
        font-size: 10.2pt;
        font-weight: 700;
        color: #0D1F33;
        margin: 4mm 0 1.8mm 0;
        break-after: avoid;
        page-break-after: avoid;
    }
    p { margin: 0 0 2.2mm 0; }
    ul { margin: 1mm 0 2mm 0; padding-left: 4.5mm; }
    li { margin-bottom: 1.1mm; }

    /* ---------------- CARDS & BOXES ---------------- */
    .card {
        border: 0.75pt solid #D5DFE8;
        border-radius: 3.5pt;
        padding: 3mm 3.6mm;
        margin-bottom: 3mm;
        background: #FFFFFF;
        break-inside: avoid;
        page-break-inside: avoid;
    }
    .card.teal-bg   { background: #EEF8F8; border-color: #9BD0D2; border-left: 3.2pt solid #007377; }
    .card.orange-bg { background: #FDF3EC; border-color: #EAB89B; border-left: 3.2pt solid #D95319; }
    .card.red-bg    { background: #FDEDEC; border-color: #E6B0AA; border-left: 3.2pt solid #C0392B; }
    .card.green-bg  { background: #ECF7F0; border-color: #A2D3B4; border-left: 3.2pt solid #267D4E; }
    .card.navy-bg   { background: #F0F4F8; border-color: #B9C8D8; border-left: 3.2pt solid #0D1F33; }

    .card-head {
        display: flex;
        justify-content: space-between;
        align-items: center;
        gap: 2mm;
        margin-bottom: 1.8mm;
        padding-bottom: 1.2mm;
        border-bottom: 0.6pt solid #E1E8EF;
    }
    .card-head strong {
        font-size: 9.5pt;
        color: #0D1F33;
    }
    .badge {
        display: inline-block;
        font-size: 6.9pt;
        font-weight: 700;
        padding: 1.2pt 5pt;
        border-radius: 8pt;
        color: #FFFFFF;
        background: #007377;
        white-space: nowrap;
    }
    .badge.orange { background: #D95319; }
    .badge.navy   { background: #0D1F33; }
    .badge.green  { background: #267D4E; }
    .badge.red    { background: #C0392B; }

    .two-col {
        display: grid;
        grid-template-columns: 1fr 1fr;
        gap: 3mm;
    }
    .three-col {
        display: grid;
        grid-template-columns: 1fr 1fr 1fr;
        gap: 2.5mm;
    }

    /* ---------------- FORMULA BLOCKS ---------------- */
    .calc-card {
        border: 0.9pt solid #007377;
        border-top: 3.2pt solid #007377;
        border-radius: 3.5pt;
        padding: 3.2mm 4mm;
        margin-bottom: 3.5mm;
        background: #FFFFFF;
        break-inside: avoid;
        page-break-inside: avoid;
    }
    .calc-card.orange { border-color: #D95319; border-top-color: #D95319; }
    .formula-box {
        font-family: 'Consolas', 'Courier New', monospace;
        font-size: 8.1pt;
        line-height: 1.48;
        background: #F4F7FA;
        border: 0.6pt solid #D5DFE8;
        border-left: 2.6pt solid #0D1F33;
        padding: 2.2mm 3mm;
        margin: 1.6mm 0 2mm 0;
        border-radius: 0 3pt 3pt 0;
        white-space: pre-wrap;
    }
    .formula-box.teal   { border-left-color: #007377; background: #F0F9F9; }
    .formula-box.orange { border-left-color: #D95319; background: #FEF6F1; }

    .step-lbl {
        font-size: 8.4pt;
        font-weight: 700;
        color: #0D1F33;
        margin: 2mm 0 0.6mm 0;
    }
    .highlight-ans {
        color: #007377;
        font-weight: 800;
    }
    .highlight-warn {
        color: #D95319;
        font-weight: 800;
    }
    .highlight-bad {
        color: #C0392B;
        font-weight: 800;
    }
    .highlight-ok {
        color: #267D4E;
        font-weight: 800;
    }

    /* ---------------- TABLES ---------------- */
    table {
        width: 100%;
        border-collapse: collapse;
        font-size: 7.9pt;
        margin: 1.5mm 0 2.5mm 0;
        break-inside: avoid;
        page-break-inside: avoid;
    }
    thead th {
        background: #0D1F33;
        color: #FFFFFF;
        font-weight: 700;
        text-align: left;
        padding: 3.2pt 4.5pt;
        border: 0.5pt solid #0D1F33;
    }
    thead th.r, tbody td.r { text-align: right; }
    thead th.c, tbody td.c { text-align: center; }
    tbody td {
        padding: 2.7pt 4.5pt;
        border: 0.5pt solid #D5DFE8;
        vertical-align: middle;
    }
    tbody tr:nth-child(even) td { background: #F4F7FA; }
    tbody tr.hl-teal td   { background: #E6F4F4 !important; font-weight: 600; }
    tbody tr.hl-orange td { background: #FDF0EA !important; font-weight: 600; }
    tbody tr.hl-green td  { background: #EAF6EE !important; font-weight: 600; }
    tbody tr.hl-red td    { background: #FDEDEC !important; }
    table.compact td, table.compact th { padding: 2.1pt 3.8pt; font-size: 7.45pt; }

    /* ---------------- SLIDE GUIDE & FIGURES ---------------- */
    .slide-card {
        border: 0.75pt solid #D5DFE8;
        border-left: 3.5pt solid #007377;
        border-radius: 3pt;
        padding: 2.6mm 3.4mm;
        margin-bottom: 2.6mm;
        background: #FFFFFF;
        break-inside: avoid;
        page-break-inside: avoid;
    }
    .slide-card.s2 { border-left-color: #D95319; }
    .slide-meta {
        display: flex;
        justify-content: space-between;
        align-items: center;
        margin-bottom: 1.3mm;
    }
    .slide-title { font-size: 9.1pt; font-weight: 800; color: #0D1F33; }
    .say-box {
        font-size: 8.3pt;
        line-height: 1.38;
        color: #1A2433;
    }
    .proactive {
        margin-top: 1.6mm;
        padding: 1.6mm 2.5mm;
        background: #FDF3EC;
        border-left: 2.5pt solid #D95319;
        font-size: 7.9pt;
        color: #2B3440;
    }
    .handoff {
        margin-top: 1.6mm;
        padding: 1.8mm 2.6mm;
        background: #0D1F33;
        color: #F6AD7A;
        border-radius: 2.5pt;
        font-size: 7.9pt;
        font-weight: 600;
    }
    .fig-wrap {
        margin: 1.8mm 0 2.6mm 0;
        border: 0.75pt solid #CBD6E2;
        border-radius: 3pt;
        padding: 2mm;
        background: #FFFFFF;
        text-align: center;
        break-inside: avoid;
        page-break-inside: avoid;
    }
    .fig-wrap img {
        max-width: 100%;
        height: auto;
        display: block;
        margin: 0 auto;
    }
    .fig-cap {
        font-size: 7.6pt;
        color: #4A5A6B;
        text-align: left;
        margin-top: 1.4mm;
        padding-top: 1.2mm;
        border-top: 0.5pt solid #E6ECF2;
        line-height: 1.34;
    }

    /* ---------------- Q&A CARDS ---------------- */
    .qa-cat {
        font-size: 9.6pt;
        font-weight: 800;
        color: #FFFFFF;
        background: #0D1F33;
        padding: 1.6mm 3mm;
        border-radius: 2.5pt;
        margin: 3mm 0 2mm 0;
        break-after: avoid;
        page-break-after: avoid;
    }
    .qa-cat.s1 { background: #007377; }
    .qa-cat.s2 { background: #D95319; }
    .qa-item {
        border: 0.65pt solid #D5DFE8;
        border-left: 2.8pt solid #007377;
        border-radius: 2.5pt;
        padding: 2mm 3mm;
        margin-bottom: 1.9mm;
        background: #FFFFFF;
        break-inside: avoid;
        page-break-inside: avoid;
        font-size: 8.15pt;
        line-height: 1.36;
    }
    .qa-item.s2 { border-left-color: #D95319; }
    .qa-q {
        display: flex;
        justify-content: space-between;
        align-items: flex-start;
        gap: 2mm;
        font-weight: 700;
        color: #0D1F33;
        margin-bottom: 0.8mm;
    }
    .qa-a { color: #24303F; }

    /* ---------------- CHECKLIST ---------------- */
    .checklist {
        list-style: none;
        padding-left: 0;
        margin: 1mm 0;
    }
    .checklist li {
        padding: 1.1mm 0 1.1mm 5.5mm;
        position: relative;
        font-size: 8.3pt;
        border-bottom: 0.4pt dashed #E1E8EF;
    }
    .checklist li::before {
        content: "☐";
        position: absolute;
        left: 0;
        top: 0.8mm;
        font-size: 9.5pt;
        color: #007377;
        font-weight: 700;
    }
    """

    html_doc = f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<title>EE 563 Proje 1 — Türkçe Sunum Çalışma Rehberi</title>
<style>{css}</style>
</head>
<body>

<!-- ==================== PAGE 1: COVER & TIMING ==================== -->
<div class="cover">
  <div class="cover-hero">
    <div class="eyebrow">EE 563  ·  UAV, HAPS &amp; SATELLITE COMMUNICATIONS  ·  PROJE 1</div>
    <h1>Muğla Orman Yangını İzleme<br>UAV–HAPS Sunum Çalışma Rehberi</h1>
    <p class="cover-sub">İki atlamalı haberleşme link tasarımı, tüm formül çıkarımları, 7 MATLAB grafiğinin okunuşu, slayt slayt Türkçe anlatım ve 25 soru-cevap savunma rehberi</p>
    <div class="cover-baseline">
      KAZANAN BASELINE: &nbsp; P1 [0, -25] km &nbsp;·&nbsp; Sunglider HALE HAPS (20.0 km MSL) &nbsp;·&nbsp; 2.55 GHz FDMA Access &nbsp;·&nbsp; 31.15 GHz QPSK Feeder (F1) &nbsp;·&nbsp; A1 Antenler (0.15 m / 0.45 m)
    </div>
  </div>

  <div class="cover-body">
    <div class="kpi-grid">
      <div class="kpi">
        <div class="kpi-val">{e(m['RB_AGG_INFO_MBPS'])} Mbit/s</div>
        <div class="kpi-lbl">Toplam Bilgi Hızı (Info)</div>
        <div class="kpi-sub">4 × 5.00 net + %5 framing</div>
      </div>
      <div class="kpi navy">
        <div class="kpi-val">{e(m['H_HAPS_KM'])} km MSL</div>
        <div class="kpi-lbl">Sunglider HALE HAPS</div>
        <div class="kpi-sub">Loiter R = {e(m['R_HAPS_KM'])} km · {e(m['A_MIN_KM'])}–{e(m['A_MAX_KM'])} km</div>
      </div>
      <div class="kpi green">
        <div class="kpi-val">{e(m['A1_BUS_DC_W'])} W DC</div>
        <div class="kpi-lbl">Payload Güç Tüketimi</div>
        <div class="kpi-sub">300 W'ın %{e(m['A1_SG_UTIL_PCT'])}'sı · {e(m['A1_BATT_KG'])} kg bat.</div>
      </div>
      <div class="kpi orange">
        <div class="kpi-val">+{e(m['F1_MRG_R50_P618_DB'])} dB</div>
        <div class="kpi-lbl">50 mm/h Fırtına Margin</div>
        <div class="kpi-sub">F1 31.15 GHz · P.618-approx.</div>
      </div>
    </div>

    <div>
      <div class="cover-box-title">
        <span>15:00 Sunum + 5:00 Soru-Cevap Tam Zaman Planı</span>
        <span class="tag">Öğrenci 1: 7:30  ·  Öğrenci 2: 7:30  ·  Q&amp;A: 5:00</span>
      </div>
      <table class="compact">
        <thead>
          <tr>
            <th class="c" style="width:7%;">Slayt</th>
            <th style="width:39%;">Slayt Konusu (İngilizce Slayt Başlığı)</th>
            <th class="c" style="width:14%;">Anlatıcı</th>
            <th class="c" style="width:9%;">Süre</th>
            <th class="c" style="width:12%;">Geçen</th>
            <th style="width:19%;">Önemli İçerik</th>
          </tr>
        </thead>
        <tbody>
          <tr><td class="c">1</td><td>Cover Slide &amp; Role Split</td><td class="c">Öğrenci 1</td><td class="c">0:30</td><td class="c">0:00–0:30</td><td>Giriş &amp; görev dağılımı</td></tr>
          <tr><td class="c">2</td><td>Mission Scenario, Service Demand &amp; Architecture</td><td class="c">Öğrenci 1</td><td class="c">0:50</td><td class="c">0:30–1:20</td><td>Regenerative blok şema</td></tr>
          <tr><td class="c">3</td><td>Muğla Operating Area &amp; Rain-Layer Asymmetry</td><td class="c">Öğrenci 1</td><td class="c">1:00</td><td class="c">1:20–2:20</td><td><strong>fig1</strong> · P1 &amp; MSL</td></tr>
          <tr><td class="c">4</td><td>ITU-R F.2439-0 Station-Keeping Envelope</td><td class="c">Öğrenci 1</td><td class="c">0:50</td><td class="c">2:20–3:10</td><td>Silindir &amp; en kötü drift</td></tr>
          <tr class="hl-teal"><td class="c">5</td><td><strong>Worked Calc #1:</strong> Spherical Geometry &amp; Delay</td><td class="c">Öğrenci 1</td><td class="c">1:15</td><td class="c">3:10–4:25</td><td>İşaret farkı &amp; 0.219 ms</td></tr>
          <tr><td class="c">6</td><td>UAV &amp; HAPS Platform Selection</td><td class="c">Öğrenci 1</td><td class="c">1:00</td><td class="c">4:25–5:25</td><td>HALE≠HAPS · Sunglider</td></tr>
          <tr><td class="c">7</td><td>HAPS Payload DC Power &amp; Airship Wind Penalty</td><td class="c">Öğrenci 1</td><td class="c">1:00</td><td class="c">5:25–6:25</td><td><strong>fig2</strong> · P ∝ v³</td></tr>
          <tr class="hl-teal"><td class="c">8</td><td><strong>Worked Calc #2:</strong> HAPS DC Bus &amp; Night Battery</td><td class="c">Öğrenci 1</td><td class="c">1:05</td><td class="c">6:25–7:30</td><td>73.86 W, 4.43 kg, Devir</td></tr>
          <tr><td class="c">9</td><td>ITU Region 1 &amp; Türkiye Frequency Compliance</td><td class="c">Öğrenci 2</td><td class="c">0:50</td><td class="c">7:30–8:20</td><td>Region 2 yasağı · BTK</td></tr>
          <tr class="hl-orange"><td class="c">10</td><td><strong>Worked Calc #3:</strong> Access BW &amp; FDMA vs. TDMA</td><td class="c">Öğrenci 2</td><td class="c">1:10</td><td class="c">8:20–9:30</td><td><strong>fig3</strong> · +6.35 dB ceza</td></tr>
          <tr><td class="c">11</td><td>UAV → HAPS Access Link Budgets &amp; Sweep</td><td class="c">Öğrenci 2</td><td class="c">0:55</td><td class="c">9:30–10:25</td><td><strong>fig4</strong> · 9.7–20.7 dB</td></tr>
          <tr class="hl-orange"><td class="c">12</td><td><strong>Worked Calc #4:</strong> Feeder G/T, C/N₀ &amp; Margin</td><td class="c">Öğrenci 2</td><td class="c">1:15</td><td class="c">10:25–11:40</td><td>Çift sayım yok! 36.3 dB</td></tr>
          <tr><td class="c">13</td><td>Rain Attenuation &amp; Sky-Noise Rise</td><td class="c">Öğrenci 2</td><td class="c">0:55</td><td class="c">11:40–12:35</td><td><strong>fig5</strong> · P.618 vs Unif.</td></tr>
          <tr><td class="c">14</td><td>Alternative Trade-Offs (P1–P3, F1–F4, A1–A3)</td><td class="c">Öğrenci 2</td><td class="c">1:05</td><td class="c">12:35–13:40</td><td><strong>fig6</strong> · A3 kazanımı</td></tr>
          <tr><td class="c">15</td><td>Coverage Boundaries: Geometric vs. Link-Budget</td><td class="c">Öğrenci 2</td><td class="c">0:50</td><td class="c">13:40–14:30</td><td><strong>fig7</strong> · 70.5→34.0 km</td></tr>
          <tr><td class="c">16</td><td>Conclusions, Winning Baseline &amp; Live Demo</td><td class="c">Öğrenci 2</td><td class="c">0:30</td><td class="c">14:30–15:00</td><td>Özet &amp; Q&amp;A açılışı</td></tr>
          <tr class="hl-green"><td class="c">A–B</td><td>Backup A (Savunma İspatları) &amp; Backup B (MATLAB)</td><td class="c">İkisi de</td><td class="c">5:00</td><td class="c">Soru-Cevap</td><td>Canlı demo &amp; 25 Q&amp;A</td></tr>
        </tbody>
      </table>
    </div>

    <div class="tips-grid">
      <div class="tip-card">
        <strong>Bu PDF Nasıl Kullanılır?</strong><br>
        Önce <strong>Bölüm 1</strong>'i okuyup tasarım mantığını ("neden?") oturtun. Ardından kendi kısmınızdaki 2 çalışılmış hesabı (<strong>Bölüm 2</strong>) kağıt üzerinde bir kez kendiniz yapın. Sonra <strong>Bölüm 3</strong>'teki slayt kartlarını PowerPoint <em>Presenter View</em> ile birlikte sesli prova edin.
      </div>
      <div class="tip-card orange">
        <strong>İngilizce Slayt + Türkçe Anlatım İpucu</strong><br>
        <code>EIRP</code>, <code>G/T</code>, <code>FSPL</code>, <code>FDMA/TDMA</code>, <code>QPSK</code>, <code>margin</code>, <code>station-keeping</code>, <code>MSL</code> gibi yerleşik EE terimlerini İngilizce söylemek tamamen doğaldır; zorlama Türkçe çeviri yapmayın. Bu rehber tam olarak sınıfta rahat konuşacağınız mühendislik Türkçesiyle yazıldı.
      </div>
    </div>

    <div class="card navy-bg" style="margin-bottom:0;">
      <strong style="color:#0D1F33; font-size:8.6pt;">Bu Rehberin İçindekiler</strong>
      <div class="three-col" style="margin-top:1.5mm; font-size:7.9pt;">
        <div><strong>Bölüm 1:</strong> Temel Kavramlar &amp; Tasarım Mantığı<br><strong>Bölüm 2:</strong> 4 Çalışılmış Hesap (Tam Çıkarım)</div>
        <div><strong>Bölüm 3:</strong> Slayt 1–16 Türkçe Konuşma &amp; 7 Grafik<br><strong>Bölüm 4:</strong> Yağmur, Alternatifler &amp; Kapsama</div>
        <div><strong>Bölüm 5:</strong> Tüm 25 Q&amp;A Sorusu ve Cevabı<br><strong>Bölüm 6:</strong> Canlı MATLAB &amp; Prova Listesi</div>
      </div>
    </div>
  </div>
</div>

<!-- ==================== BÖLÜM 1: TEMEL KAVRAMLAR ==================== -->
<h2 class="sec-title">Bölüm 1 — Temel Kavramlar ve Tasarım Mantığı <span class="sec-sub">Hoca en çok "bunu neden böyle seçtiniz?" diye sorar; tüm büyük resim burada.</span></h2>

<div class="two-col">
  <div class="card teal-bg">
    <div class="card-head"><strong>1. İki Atlamalı Mimari: Regenerative vs. Bent-Pipe</strong><span class="badge">Temel</span></div>
    <p>Projedeki haberleşme yolu <strong>UAV 1–4 → HAPS (Access Link) → Muğla GS (Feeder Link)</strong> şeklindedir. HAPS burada sadece sinyali yükseltip yansıtan <em>transparent (bent-pipe)</em> bir röle <strong>değildir</strong>; <strong>regenerative (decode-and-forward)</strong> çalışır.</p>
    <ul>
      <li><strong>Neden regenerative?</strong> 25 W'lık baseband birimi S-band'deki 4 akışı demodüle eder, tek 21.00 Mbit/s akışta birleştirir (mux), yeniden FEC kodlar ve Ka-band'e modüle eder.</li>
      <li><strong>Kazanç:</strong> S-band termal gürültüsü ve UAV'ler arası girişim Ka-band feeder linke <em>taşınmaz</em>; iki hop'un modülasyonu, FEC'i ve bant genişliği birbirinden bağımsız optimize edilir.</li>
    </ul>
  </div>

  <div class="card orange-bg">
    <div class="card-head"><strong>2. Trafik Hesabı: Net Rate vs. Info Rate</strong><span class="badge orange">Sık Soru</span></div>
    <p>4 UAV'nin her biri <strong>5.00 Mbit/s</strong> sıkıştırılmış termal/EO video üretir (toplam <strong>20.00 Mbit/s net</strong>). Gerçek haberleşme paketlerinde başlık, senkronizasyon ve telemetri ek yükü vardır; projede bu <strong>%5 framing overhead</strong> olarak eklendi:</p>
    <div class="formula-box orange">R_b,info,UAV = 5.00 × 1.05 = 5.25 Mbit/s
R_b,agg,info = 4 × 5.25    = 21.00 Mbit/s</div>
    <p style="margin-bottom:0;"><strong>Dikkat:</strong> <code>Eb/N0</code> ve sembol hızı <code>R_s</code> hesabında net hız (20 Mbit/s) değil, FEC girişine verilen <strong>info rate (21.00 Mbit/s)</strong> kullanılır.</p>
  </div>
</div>

<div class="card red-bg">
  <div class="card-head"><strong>3. Hafta 4 Platform Taksonomisi — 3 Klasik Sınav/Sunum Tuzağı</strong><span class="badge red">Kritik</span></div>
  <div class="three-col">
    <div>
      <strong>HALE ≠ HAPS</strong><br>
      <span style="font-size:8.1pt;"><code>HALE</code> (High-Altitude Long-Endurance) bir <em>uçak kategorisidir</em> (irtifa/dayanım). <code>HAPS</code> ise ITU RR No. 1.66A'ya göre 20–50 km irtifada Dünya'ya göre sabit bir noktayla ilişkilendirilmiş bir <em>radyo istasyonudur</em>. Sabit kanatlı bir HALE, HAPS taşıyıcısı olarak kullanılabilir.</span>
    </div>
    <div>
      <strong>67 Gün Uçuş ≠ Servis Garantisi</strong><br>
      <span style="font-size:8.1pt;">Zephyr'in 67 günlük uçuş rekoru etkileyicidir ama <em>havada kalma süresi ≠ tam payload ile görev süresi ≠ ticari service availability</em>. Erişilebilirlik; payload gücü, yer desteği, hava sahası izinleri, bakım ve yedek uçak döngüsüne bağlıdır.</span>
    </div>
    <div>
      <strong>"Hover" Yanılgısı</strong><br>
      <span style="font-size:8.1pt;">Ne balon ne de sabit kanatlı HALE havada <em>kıpırdamadan asılı</em> durabilir. Balonlar stratosferik rüzgarla sürüklenir (irtifa değiştirerek uygun rüzgar katmanı arar). Sabit kanatlı HALE ise aerodinamik taşıma üretmek için sürekli <strong>R = 3.0 km</strong> yarıçaplı loiter dairesi çizer.</span>
    </div>
  </div>
</div>

<div class="two-col">
  <div class="card teal-bg">
    <div class="card-head"><strong>4. Tek Datum (MSL) &amp; Yağmur Katmanı Asimetrisi</strong><span class="badge">Geometri</span></div>
    <p>Projede <strong>tüm irtifalar MSL (Mean Sea Level — Ortalama Deniz Seviyesi)</strong> cinsindendir. Yer seviyesine göre (AGL) ile karıştırırsanız hem <code>Δh</code> hem de yağmur yolu <code>L_rain</code> yanlış çıkar:</p>
    <ul>
      <li>Muğla GS: <code>0.660 km MSL</code> → 3.2 km yağmur tavanına dikey mesafe <strong>2.54 km</strong> (P1'de eğik yol <code>L_rain = 4.17 km</code>).</li>
      <li>UAV 1–4: <code>2.500 km MSL</code> (~1–1.5 km kıyı dağlarını ve dumanı aşar) → 3.2 km tavanına sadece <strong>0.70 km</strong> (eğik yol <code>0.73–1.37 km</code>).</li>
      <li>HAPS nominal: <code>20.0 km MSL</code> (silindir: <code>19.5–20.5 km</code>).</li>
    </ul>
  </div>

  <div class="card navy-bg">
    <div class="card-head"><strong>5. P1 [0, -25] km vs. P2 [0, 0] km (Balanis cos²ζ Patch)</strong><span class="badge navy">Stratejik</span></div>
    <p><strong>Gerçek fiziksel gerekçe (arazi değil!):</strong> UAV'ler 2.5 km MSL'de 1–1.5 km sırtların üzerinde uçtuğu için yukarı giden UAV→HAPS ışınlarını dağlar bloklamaz. Asıl belirleyici <strong><code>G_t(ζ) = 6.0 + 20·log₁₀(cos ζ)</code></strong> (HPBW = 90°) patch anten paternidir:</p>
    <ul>
      <li><strong>P1 KAZANIR:</strong> UAV 4 <code>ζ = 59.2°</code> (−5.81 dB) → <code>9.74 dB</code>; en zayıf link <strong><code>6.10 dB</code></strong> (SK <code>3.92 dB</code>).</li>
      <li><strong>P2 DÜŞER:</strong> UAV 4 <code>ζ = 69.9°</code> (−9.27 dB) → en zayıf link <strong><code>2.84 dB</code></strong> (SK <code>1.67 dB</code>!).</li>
    </ul>
  </div>
</div>

<div class="card">
  <div class="card-head"><strong>6. ITU Region 1 ve Türkiye Frekans Mevzuatı (Neden 24 / 26 GHz Yok?)</strong><span class="badge orange">Mevzuat</span></div>
  <p><strong>Türkiye, ITU Bölge 1 (Region 1)</strong> içindedir. Derslerde ve literatürde sıkça geçen WRC-19 <strong>21.4–22.0 GHz</strong> ve <strong>24.25–27.5 GHz</strong> HAPS bantları <em>yalnızca ITU Region 2 (Amerika kıtası)</em> içindir — Türkiye için kullanmak mevzuata aykırıdır! Bu nedenle tüm bantlarımız Region 1 / dünya genelinde geçerli seçildi:</p>
  <table class="compact">
    <thead>
      <tr>
        <th style="width:22%;">Link / Seçenek</th>
        <th class="c" style="width:12%;">Frekans</th>
        <th style="width:36%;">Geçerli Uluslararası Tahsis / Karar</th>
        <th style="width:30%;">Ulusal &amp; Koruma Notu</th>
      </tr>
    </thead>
    <tbody>
      <tr class="hl-teal"><td>UAV → HAPS Access</td><td class="c">2.55 GHz</td><td>WRC-23 HIBS (2500–2690 MHz) &amp; CEPT ECC/DEC/(22)07</td><td>BTK izni (5809) &amp; operatör koordinasyonu</td></tr>
      <tr class="hl-teal"><td>HAPS → GS Feeder (F1/F2)</td><td class="c">31.15 GHz</td><td>WRC-19 Res. 167 (31.0–31.3 GHz, dünya geneli)</td><td>31.3–31.8 GHz pasif EESS bandını koru</td></tr>
      <tr><td>Feeder Alt. F3</td><td class="c">38.50 GHz</td><td>WRC-19 HAPS FS (38.0–39.5 GHz, dünya geneli)</td><td>50 mm/h fırtınada düşer (−1.82 dB)</td></tr>
      <tr><td>Feeder Alt. F4</td><td class="c">2.15 GHz</td><td>WRC-23 / Res. 221 HIBS (yalnızca service/access!)</td><td><strong>Benchmark:</strong> feeder değil + 0.6/1.2 m anten</td></tr>
    </tbody>
  </table>
  <p style="margin-bottom:0; font-size:8pt;"><strong>Lisanssız SRD (2.4 / 5.8 GHz) neden olmaz?</strong> Resmi Gazete 30608 kısa menzilli cihaz kuralları gücü sınırlar ve yüksek irtifada girişim koruması vermez. Ayrıca SHGM <strong>SHT-İHA</strong> gereği görev verisi (payload) ile UAV komuta-kontrol (C2, örn. 5030–5091 MHz) linki ayrı tutulmalıdır.</p>
</div>

<!-- ==================== BÖLÜM 2: 4 ÇALIŞILMIŞ HESAP ==================== -->
<div class="section-break"></div>
<h2 class="sec-title orange">Bölüm 2 — 4 Çalışılmış Hesap (Adım Adım, Formülden Sonuca) <span class="sec-sub">Proje kuralı gereği her öğrenci en az bir tam hesabı anlatır; biz ikişer tane hazırladık.</span></h2>

<div class="calc-card">
  <div class="card-head">
    <strong>Çalışılmış Hesap #1 — Küresel Geometri &amp; Yayılım Gecikmesi (UAV 4 → P1)</strong>
    <span class="badge">Öğrenci 1  ·  Slayt 5</span>
  </div>
  <div class="step-lbl">1) Veriler (Tek MSL Datum, R_e = 6371.0 km)</div>
  <div class="formula-box teal">UAV 4 (Köyceğiz): [+25, -40] km, h_UAV = 2.500 km  |  HAPS P1: [0, -25] km, H = 20.0 km
Yatay yay mesafesi:  x = √((25 - 0)² + (-40 - (-25))²) = √(625 + 225) = {d['x_u4']} km
Dikey fark:          Δh = 20.0 - 2.500 = 17.50 km
Merkez uzaklıkları:  r₀ = 6371.0 + 2.500 = 6373.50 km   |   r₁ = 6371.0 + 20.0 = 6391.00 km
Merkez Dünya açısı:  β = x / R_e = {d['x_u4']} / 6371.0 = {d['beta_u4']} rad  ({d['beta_u4_deg']}°)</div>

  <div class="step-lbl">2) Düz Dünya vs. Küresel Dünya Slant Range &amp; İşaret Farkı</div>
  <div class="formula-box teal">Düz Dünya:      d_flat = √(x² + Δh²) = √({d['x_u4']}² + 17.50²) = {d['d_flat_u4']} km
Küresel Dünya:  d_sph  = √(r₀² + r₁² − 2·r₀·r₁·cos β) = <span class="highlight-ans">{d['d_sph_u4']} km</span>
Bağıl hata:     Err    = 100 × (d_flat − d_sph) / d_sph = <span class="highlight-warn">{d['err_u4']}%</span>
Elevation (θ):  sin θ  = (r₁·cos β − r₀) / d_sph  ⇒  θ = <span class="highlight-ans">{d['el_u4']}°</span>   |   Zenith: ζ = 90° − θ = {d['zen_u4']}°</div>
  <p style="font-size:8.1pt; margin-bottom:1.5mm;"><strong>⚠ Neden ders slaytları +%0.5 verirken biz −0.130% bulduk?</strong> Hangi büyüklüğü sabit tuttuğunuza bağlıdır! <em>Ders slaytlarında</em> <strong>elevation θ sabit</strong> (ör. 30°) tutulduğu için eğri Dünya aşağı kaçar, ışın 20 km'ye erken ulaşır → düz Dünya <em>büyük</em> tahmin eder (+%0.465). <em>Bizim kodumuzda</em> <strong>yatay yay x sabit</strong> tutulduğu için Dünya eğriliği terminali aşağı indirir, gerçek yol uzar (<code>d_sph &gt; d_flat</code>) → düz Dünya <em>küçük</em> tahmin eder (−0.130% P1, −0.155% P2). Ayrıca <code>calc_geometry.m</code> her linkte ters formül <code>d = −r₀·sin θ + √(r₁² − (r₀·cos θ)²)</code> ile <code>&lt; 10⁻⁶ km</code> sağlaması yapar.</p>

  <div class="step-lbl">3) Tek Yön Uçtan Uca Yayılım Gecikmesi (c = 299,792.458 km/s)</div>
  <div class="formula-box teal">τ_UAV4 = 34.05 km / 299,792.458 km/s = 0.1136 ms   |   τ_GS = 31.64 km / c = 0.1055 ms
τ_total (P1, UAV 4) = 0.1136 + 0.1055 = <span class="highlight-ans">0.2191 ms (219.1 μs)</span>
Aralık: En kısa (nadir, 19.5 km) = 0.1195 ms  ·  En uzun (SK köşe, 20.5 km, UAV 4) = 0.2377 ms</div>
  <p style="font-size:7.9pt; color:#4A5A6B; margin-bottom:0;"><strong>Not:</strong> 0.2191 ms sadece RF ışık hızı gecikmesidir. Operatörün ekranda gördüğü gerçek video gecikmesini H.264/H.265 codec, paketleme, FEC interleaving ve buffer (onlarca–yüzlerce ms) belirler.</p>
</div>

<div class="calc-card">
  <div class="card-head">
    <strong>Çalışılmış Hesap #2 — HAPS Payload DC Güç Bütçesi &amp; 12 s Gece Bataryası (A1)</strong>
    <span class="badge">Öğrenci 1  ·  Slayt 8</span>
  </div>
  <div class="two-col" style="gap:3mm;">
    <div>
      <div class="step-lbl" style="margin-top:0;">1) Alt Sistemlerden Toplama (A1, P_tx = 0.25 W)</div>
      <div class="formula-box teal">Feeder PA DC  = 0.25 W / 0.25 (η_PA) =  1.00 W
4-Ch Rx FE*   = 4 × (LNA + downconv) = 12.00 W
Baseband/Mux* = demod + agg + FEC    = 25.00 W
2-Axis Gimbal*= GS dish takip motoru = 15.00 W
Thermal Ctrl* = stratosfer ısıtıcı   = 12.00 W
-----------------------------------------------
Regüle Alt Toplam                    = 65.00 W
DC-DC Kaybı (η_DC = 0.88)            =  8.86 W
TOPLAM BUS DC = 65.00 / 0.88         = <span class="highlight-ans">73.86 W</span></div>
      <p style="font-size:7.6pt; margin-bottom:0;">*PA dışı yükler (<code>12, 25, 15, 12 W</code>) <strong>varsayılan sınıf bazlı mühendislik tahminleridir</strong> (datasheet değil). Sunglider (300 W): <code>%24.6</code> · A2: <code>81.82 W</code> · A3: <code>73.18 W</code>.</p>
    </div>
    <div>
      <div class="step-lbl" style="margin-top:0;">2) 12 Saat Gece Bataryası (%80 DoD, 250 Wh/kg)</div>
      <div class="formula-box teal">Gerekli enerji (yalnızca haberleşme payload):
  E_req = 73.86 W × 12 h = 886.3 Wh = 0.886 kWh
Nominal paket (%80 kullanılabilir DoD):
  E_nom = 0.886 / 0.80 = <span class="highlight-ans">1.108 kWh</span>
Payload batarya kütlesi (Li-ion):
  m_batt = 1108 Wh / 250 Wh/kg = <span class="highlight-warn">4.43 kg</span>
Uçuş itki notu: 78 m, 10 motorlu Sunglider
  itki gücü çok kW (ticari veri) → kapsam dışı.</div>
      <p style="font-size:7.7pt; margin-bottom:0;"><strong>Neden 0.25 W yetiyor?</strong> 20 km'deki FSPL, 36.000 km GEO uyduya göre <code>~{d['fspl_geo_diff']} dB</code> daha düşüktür! Muğla yaz geceleri ~9.5–10 saat sürdüğü için 12 saat hesabı ekstra rezerv bırakır.</p>
    </div>
  </div>
  <div class="step-lbl">3) Airship Rüzgar Cezası İdeal Modeli (P ∝ v³)</div>
  <p style="font-size:8pt; margin-bottom:0;">Sürükleme kuvveti <code>F_D ∝ v²</code> olduğundan itki gücü <code>P = F_D · v ∝ v³</code> olarak büyür. 10 m/s'de <code>1.5 kW</code> referans alınırsa: <strong>15 m/s → <code>1.5 × (1.5)³ = 5.1 kW (3.4×)</code></strong>, <strong>20 m/s → <code>1.5 × (2)³ = 12.0 kW (8.0×!)</code></strong>. Rüzgar ikiye katlanınca güç 8 katına çıkar.</p>
</div>

<div class="calc-card orange">
  <div class="card-head">
    <strong>Çalışılmış Hesap #3 — Sembol Hızı, Bant Genişliği ve FDMA vs. TDMA</strong>
    <span class="badge orange">Öğrenci 2  ·  Slayt 10</span>
  </div>
  <div class="two-col" style="gap:3mm;">
    <div>
      <div class="step-lbl" style="margin-top:0;">1) Tek UAV FDMA Access Kanalı (2.55 GHz)</div>
      <div class="formula-box orange">Modülasyon: QPSK (M=4 → log₂M = 2 bit/sym)
FEC: R_c = 0.75   |   RRC roll-off: α = 0.25
R_b,info = 5.25 Mbit/s  (5.00 × 1.05)

R_s   = R_b,info / (R_c · log₂M)
      = 5.25 / (0.75 × 2) = <span class="highlight-ans">3.500 Msym/s</span>
B_occ = R_s × (1 + α) = 3.500 × 1.25 = <span class="highlight-ans">4.375 MHz</span>
Kanal = 5.0 MHz (0.625 MHz guard band/kanal)
Toplam FDMA RF BW = 4 × 5.0 = <span class="highlight-warn">20.00 MHz</span></div>
    </div>
    <div>
      <div class="step-lbl" style="margin-top:0;">2) TDMA Alternatifi (%8 Burst Overhead)</div>
      <div class="formula-box orange">R_s,TDMA  = (21.00 × 1.08) / (0.75 × 2) = {d['Rs_tdma']} Msym/s
B_occ     = {d['Rs_tdma']} × 1.25 = {d['Bocc_tdma']} MHz (ortak)
Eşit Eb/N0 için tepe güç artışı:
  ΔP_dB = 10·log₁₀({d['Rs_tdma']} / 3.500) = <span class="highlight-bad">+{d['pt_pen_dB']} dB</span>
  P_peak = 2.00 W × 4.32 = <span class="highlight-bad">8.64 W (39.37 dBm)!</span>
Min. diferansiyel gecikme guard time (P1):
  Δτ = (34.05 − 18.20) km / c = <span class="highlight-warn">52.85 μs</span></div>
    </div>
  </div>
  <p style="font-size:8pt; margin-bottom:0;"><strong>Karar:</strong> TDMA sadece <code>1.1 MHz</code> bant kazandırır ama küçük UAV'nin PA'sını 4.3 kat yüksek tepe güce zorlar (batarya/ısınma/doğrusallık cezası) ve hareketli UAV'lerde dinamik ranging ister. <strong>FDMA</strong> bu görevde açık ara üstündür. <em>(Feeder linkte 21.00 Mbit/s için: F1 QPSK → <code>14.00 Msym/s, 17.50 MHz</code>; F2 16QAM → <code>7.00 Msym/s, 8.75 MHz</code>.)</em></p>
</div>

<div class="calc-card orange">
  <div class="card-head">
    <strong>Çalışılmış Hesap #4 — Feeder F1 (31.15 GHz) Tam Link Budget &amp; Zero Double-Counting</strong>
    <span class="badge orange">Öğrenci 2  ·  Slayt 12</span>
  </div>
  <div class="step-lbl" style="margin-top:0;">1) Dalga Boyu, Parabolik Anten Kazançları ve EIRP (η tek kez sayılır!)</div>
  <div class="formula-box orange">λ = c / f = 299,792,458 / (31.15×10⁹) = {d['lam_f1_mm']} mm    |    P1 → GS: d_sph = {d['d_sph_gs']} km, θ = {d['el_gs']}°
G_t = 10·log₁₀(0.60) + 20·log₁₀(π × 0.15 / λ) = <span class="highlight-ans">{d['Gt_f1']} dBi</span>   (0.15 m HAPS anteni)
G_r = 10·log₁₀(0.65) + 20·log₁₀(π × 0.45 / λ) = <span class="highlight-ans">{d['Gr_f1']} dBi</span>   (0.45 m GS anteni)
EIRP = P_t − L_tx + G_t = 10·log₁₀(0.25) − 1.50 + {d['Gt_f1']} = −6.02 − 1.50 + {d['Gt_f1']} = <span class="highlight-ans">{d['EIRP_f1']} dBW</span></div>

  <div class="step-lbl">2) Fiziksel Yol Kaybı L_path (Clear Sky vs. 15 mm/h Yağmur — Margin Burada YOK!)</div>
  <div class="formula-box orange">L_FS    = 20·log₁₀(4π × 31,640 / λ) ≈ 92.45 + 20·log₁₀(31.15) + 20·log₁₀({d['d_sph_gs']}) = {d['FSPL_f1']} dB
Atmosfer: (A_gas,zen + A_cloud,zen) / sin({d['el_gs']}°) = (0.28 + 0.18) / {d['sin_el_gs']} = {d['Atot_atm_f1']} dB
Diğer:    L_point (1.00) + L_pol (0.30) + L_other (0.50) = 1.80 dB
→ L_path (0 mm/h)  = {d['FSPL_f1']} + 0.00 + {d['Atot_atm_f1']} + 1.80 = <span class="highlight-ans">{d['Lpath_f1_clr']} dB</span>
→ 15 mm/h (P.618-approx.): γ_r = 0.220×15⁰·⁹⁶ = {d['gamma_15']} dB/km, L_rain = {d['L_rain_gs']} km, r_p618 = {d['r_p618_15']}
  A_rain = {d['gamma_15']} × {d['L_rain_gs']} × {d['r_p618_15']} = <span class="highlight-warn">{d['Ar_15_p618']} dB</span>  ⇒  L_path (15 mm/h) = 166.54 dB</div>

  <div class="step-lbl">3) Sistem Gürültü Sıcaklığı T_sys &amp; G/T (Anten Terminali Referans Düzlemi!)</div>
  <div class="formula-box orange">L_feed = 1.0 dB = 10^(1.0/10) = {d['Lfeed_lin']}  |  NF = 2.0 dB ⇒ T_e = 290·(10⁰·² − 1) = {d['Te_gs']} K
T_sys  = T_a + (L_feed − 1)·T_phys + L_feed·T_e
  • Açık hava (T_a = 45.0 K): 45.0 + {d['Tfeed_gs']} + {d['Trx_ref_gs']} = <span class="highlight-ans">{d['Tsys_gs_clr']} K</span>  ⇒  G/T = {d['Gr_f1']} − 10·log₁₀({d['Tsys_gs_clr']}) = <span class="highlight-ans">{d['GoT_gs_clr']} dB/K</span>
  • 15 mm/h yağmur: T_a = 45·10^(−11.67/10) + 265·(1−10^(−11.67/10)) = <span class="highlight-warn">{d['Ta_15']} K</span>
                    T_sys = {d['Tsys_15']} K  ⇒  G/T = <span class="highlight-warn">{d['GoT_15']} dB/K</span>  (<span class="highlight-bad">ekstra −{d['got_drop_15']} dB G/T cezası!</span>)</div>

  <div class="step-lbl">4) C, N, C/N₀, Eb/N₀ ve Link Margin (Açık Hava) — Zero Double-Counting!</div>
  <div class="formula-box orange">C     = EIRP + G_r − L_path = {d['EIRP_f1']} + {d['Gr_f1']} − {d['Lpath_f1_clr']} = −89.35 dBW   (L_feed DÜŞÜLMEZ!)
N     = 10·log₁₀(k_B · T_sys · B_n) = −228.60 + 25.23 + {d['ten_log_bn']} = −131.91 dBW   (NF EKLENMEZ!)
C/N₀  = EIRP − L_path + G/T − (−228.60) = <span class="highlight-ans">{d['CN0_f1_clr']} dB-Hz</span>   (C/N = 42.56 dB)
Eb/N₀ = C/N₀ − 10·log₁₀(21×10⁶) = {d['CN0_f1_clr']} − {d['ten_log_rb']} = <span class="highlight-ans">{d['EbN0_f1_clr']} dB</span>
MARGIN = Eb/N₀ − req = {d['EbN0_f1_clr']} − 4.50 = <span class="highlight-ok">36.30 dB</span> (SK: {e(m['SK_GS_MRG_CLR_DB'])})  |  15 mm/h: <span class="highlight-ok">22.55 dB</span> (SK: {e(m['SK_GS_MRG_R15_DB'])})  |  50 mm/h P.618ap: <span class="highlight-ok">6.10 dB</span> (SK: {e(m['SK_GS_MRG_R50_DB'])})</div>

  <div class="step-lbl">Kısa Karşılaştırma: HAPS Access Alıcısı (2.55 GHz — Yere Bakan Sıcak Dünya!)</div>
  <p style="font-size:7.95pt; margin-bottom:0;"><code>T_a = 290 K</code>, <code>T_phys = 250 K</code> (stratosfer), <code>L_feed = 1.0 dB</code>, <code>NF = 2.5 dB ⇒ T_e = {d['Te_ac']} K</code> → <code>T_sys = 290.0 + {d['Tfeed_ac']} + {d['Trx_ref_ac']} = {d['Tsys_ac']} K</code> → <code>G/T = 12.00 − 10·log₁₀({d['Tsys_ac']}) = {d['GoT_ac']} dB/K</code>. Yere baktığı için yağmurda <code>T_a</code> artmaz; 2.55 GHz'te 50 mm/h yağmur kaybı sadece <code>0.01 dB</code>'dir.</p>
</div>

<!-- ==================== BÖLÜM 3: SLAYT SLAYT REHBER ==================== -->
<div class="section-break"></div>
<h2 class="sec-title">Bölüm 3 — Slayt Slayt Türkçe Konuşma &amp; Grafik Rehberi <span class="sec-sub">Bölüm I: Öğrenci 1 (Slayt 1–8 · 7:30). İngilizce slayta bakarken Türkçe ne söyleyeceğiniz burada.</span></h2>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 1 — Cover Slide &amp; Role Split</span><span class="badge">Öğrenci 1 · 0:30 · 0:00–0:30</span></div>
  <div class="say-box">"Hocam merhaba. EE 563 Proje 1 kapsamında Muğla'daki orman yangınlarını izlemek için tasarladığımız UAV–HAPS haberleşme link mimarisini sunacağız. Sunum 15 dakika olacak ve ikiye böldük: ilk 7,5 dakikada ben senaryo, Muğla geometrisi, station-keeping, platform seçimi ve HAPS güç/batarya hesabını anlatacağım; sonraki 7,5 dakikada arkadaşım ITU Region 1 mevzuatını, FDMA/TDMA karşılaştırmasını, link budget'ları, yağmur etkisini ve alternatif tasarımları sunacak. Tüm sonuçlar temel MATLAB simülasyonumuzdan otomatik üretildi."</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 2 — Mission Scenario, Service Demand &amp; Architecture</span><span class="badge">Öğrenci 1 · 0:50 · 0:30–1:20</span></div>
  <div class="say-box">Blok diyagramı soldan sağa gösterin: <strong>4 UAV</strong> (2.5 km MSL) → <strong>2.55 GHz FDMA Access Link</strong> → <strong>Sunglider-sınıfı Regenerative HAPS</strong> (20 km MSL) → <strong>31.15 GHz QPSK Feeder Link</strong> → <strong>Muğla Yangın Yönetim Merkezi</strong> (0.66 km MSL). %5 framing overhead ile 20 Mbit/s net verinin 21 Mbit/s info rate olduğunu ve HAPS'in S-band gürültüsünü Ka-band'e taşımayan <em>decode-and-forward</em> bir röle olduğunu vurgulayın.</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 3 — Muğla Operating Area, Altitudes &amp; Rain-Layer Asymmetry</span><span class="badge">Öğrenci 1 · 1:00 · 1:20–2:20</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig1']}" alt="fig1">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> Muğla GS [0,0], 4 UAV (Ula, Gökova, Marmaris, Köyceğiz), aday P1/P2/P3 ve P1 etrafındaki 3 km loiter dairesi. <em>Sağ panel:</em> Mavi taralı 3.2 km yağmur tabakası — GS'nin turuncu hattı neredeyse tüm sütunu (2.54 km dikey) keserken UAV 4'ün mavi hattı sadece 0.7 km dikey keser.</div>
  </div>
  <div class="proactive"><strong>★ Proaktif Puan Noktası #1 (P1 vs. P2 — Anten Paterni!):</strong> "UAV'ler 2.5 km'de 1–1.5 km sırtları zaten aşıyor; asıl belirleyici Balanis cos²(ζ) patch paterni. P2'de UAV 4 (ζ=69.9°) −9.27 dB kaybedip 2.84 dB'ye (SK 1.67 dB) düşüyor; P1'de en zayıf link 6.10 dB (SK 3.92 dB)."</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 4 — ITU-R F.2439-0 Station-Keeping Envelope</span><span class="badge">Öğrenci 1 · 0:50 · 2:20–3:10</span></div>
  <div class="say-box">Soldaki silindiri gösterin: sabit kanatlı HAPS havada sabit duramaz, <code>R_HAPS = 3.0 km</code> yarıçaplı ve <code>19.5–20.5 km MSL</code> irtifa aralığında döner. Kırmızı köşe noktaları en kötü durumu temsil eder. Sağdaki tabloda UAV 4'ün <code>34.05 → 36.90 km</code> (<code>θ: 30.80° → 27.68°</code>), GS'nin <code>31.64 → 34.35 km</code> (<code>θ: 37.57° → 33.77°</code>) olduğunu söyleyin. Eklenen FSPL 0.72 dB'den az; güneye 3 km kaysa bile GS 28.0 km'de, yani fırtına sınırının güvenle içinde kalıyor.</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 5 — Worked Calculation #1: Spherical Geometry &amp; Delay</span><span class="badge">Öğrenci 1 · 1:15 · 3:10–4:25</span></div>
  <div class="say-box">Bölüm 2'deki <strong>Çalışılmış Hesap #1</strong>'i sırayla okuyun: <code>r₀, r₁, β</code> → <code>d_flat = 34.00 km</code> vs. <code>d_sph = 34.05 km</code> (<code>−0.130%</code> hata) → <code>θ = 30.80°</code> → tek yön toplam yayılım gecikmesi <code>0.1136 + 0.1055 = 0.2191 ms</code>. Sağ alttaki mini barlarla tüm aralığı (<code>0.1195–0.2377 ms</code>) işaret edip gerçek video gecikmesinin codec/buffering kaynaklı olduğunu belirtin.</div>
  <div class="proactive"><strong>★ Proaktif Puan Noktası #2:</strong> "Ders slaytlarındaki +%0.5'in aksine bizde hata negatif (−0.130%); çünkü biz θ'yı değil yatay yay x'i sabit tuttuk."</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 6 — UAV &amp; HAPS Platform Selection</span><span class="badge">Öğrenci 1 · 1:00 · 4:25–5:25</span></div>
  <div class="say-box">Tablodaki 4 sınıfı tek cümleyle eleyin: <em>Loon-class balon</em> rüzgarla sürüklendiği için elendi; <em>Stratobus airship</em> yüksek güçlü ama v³ rüzgar cezası var ve konsept aşamasında; <em>Zephyr</em> %73.9 kullanımda (A2'de %81.8) çok sıkışık; <strong>Sunglider-class HALE</strong> %24.6 kullanım ve kontrollü loiter ile baseline seçildi. Alttaki kartta <strong>HALE ≠ HAPS</strong> ve <strong>67 günlük rekor ≠ servis garantisi</strong> vurgusunu mutlaka yapın.</div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 7 — HAPS Payload DC Power &amp; Airship Wind Penalty</span><span class="badge">Öğrenci 1 · 1:00 · 5:25–6:25</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig2']}" alt="fig2">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> A1 (73.9 W), A2 (81.8 W) ve A3 (73.2 W) çubukları Zephyr (100 W), Loon (150 W) ve Sunglider (300 W) çizgilerinin altında; asıl dilim PA (turuncu) değil baseband/gimbal/Rx/thermal! <em>Sağ panel:</em> Rüzgar 10→20 m/s'ye çıkınca airship gücü 1.5 kW'tan 12.0 kW'a (8×) fırlıyor.</div>
  </div>
</div>

<div class="slide-card">
  <div class="slide-meta"><span class="slide-title">Slayt 8 — Worked Calculation #2: HAPS DC Bus &amp; Night Battery + Devir</span><span class="badge">Öğrenci 1 · 1:05 · 6:25–7:30</span></div>
  <div class="say-box">A1 tablosunu okuyun: <code>1.00 + 12 + 25 + 15 + 12 = 65.00 W ÷ 0.88 = 73.86 W DC</code> (%24.6 Sunglider; PA dışı yükler varsayılan tahmin). Sağda 12 saat <strong>payload-only</strong> gece bataryası: <code>0.886 kWh ÷ 0.80 DoD = 1.108 kWh</code> → <strong>4.43 kg</strong>. (78 m, 10 motorlu itki gücü çok kW olduğundan kapsam dışı.)</div>
  <div class="proactive"><strong>★ Proaktif Puan Noktaları #6 &amp; #7:</strong> "0.25 W RF yetiyor çünkü 20 km'de FSPL GEO'dan ~61 dB düşük. Yaz yangın geceleri ~9.5–10 saat olduğundan 12 saat hesabı ekstra rezerv bırakıyor."</div>
  <div class="handoff">SÖZ DEVRİ CÜMLESİ (7:30): "73.86 W payload güç tüketimi ve 4.43 kg gece bataryasıyla Sunglider-sınıfı platformumuz rahatlıkla yeterli kalıyor. Şimdi ITU Region 1 mevzuatı, FDMA/TDMA, link budget hesapları, yağmur etkisi ve alternatif karşılaştırmalar için sözü [Arkadaşının Adı]'na bırakıyorum."</div>
</div>

<div class="card teal-bg" style="margin-top:2.5mm;">
  <div class="card-head"><strong>Öğrenci 1 Hızlı Sayı Özeti — P1 Geometri &amp; Güç Kontrol Kartı</strong><span class="badge">Bölüm I Özeti</span></div>
  <table class="compact" style="margin:0;">
    <thead>
      <tr><th>P1 Bağlantısı</th><th class="r">x [km]</th><th class="r">d_flat [km]</th><th class="r">d_sph [km]</th><th class="r">Hata [%]</th><th class="r">θ [deg]</th><th class="r">L_rain [km]</th><th class="r">τ [ms]</th></tr>
    </thead>
    <tbody>
      <tr><td>UAV 1 (Ula)</td><td class="r">11.18</td><td class="r">20.77</td><td class="r">20.78</td><td class="r">−0.051</td><td class="r">57.33°</td><td class="r">0.83</td><td class="r">0.0693</td></tr>
      <tr><td>UAV 2 (Gökova)</td><td class="r">5.00</td><td class="r">18.20</td><td class="r">18.20</td><td class="r">−0.013</td><td class="r">74.01°</td><td class="r">0.73</td><td class="r">0.0607</td></tr>
      <tr><td>UAV 3 (Marmaris)</td><td class="r">22.36</td><td class="r">28.39</td><td class="r">28.43</td><td class="r">−0.109</td><td class="r">37.90°</td><td class="r">1.14</td><td class="r">0.0948</td></tr>
      <tr class="hl-teal"><td>UAV 4 (Köyceğiz)</td><td class="r">29.15</td><td class="r">34.00</td><td class="r">34.05</td><td class="r">−0.130</td><td class="r">30.80°</td><td class="r">1.37</td><td class="r">0.1136</td></tr>
      <tr class="hl-orange"><td>HAPS → Muğla GS</td><td class="r">25.00</td><td class="r">31.61</td><td class="r">31.64</td><td class="r">−0.101</td><td class="r">37.57°</td><td class="r">4.17</td><td class="r">0.1055</td></tr>
    </tbody>
  </table>
  <p style="font-size:7.6pt; color:#34495E; margin:1.6mm 0 0 0;"><strong>SK en kötü durum (R = 3.0 km, A = 19.5–20.5 km):</strong> P1 UAV 4 (ζ=62.3°, G_t=−0.66 dBi) → <code>Mrg = {e(m['SK_UAV4_MRG_CLR_DB'])} dB</code> · P2 UAV 4 (ζ=71.5°) → <code>{e(m['P2_SK_UAV4_MRG_DB'])} dB</code> · P1 GS → <code>Clr {e(m['SK_GS_MRG_CLR_DB'])} dB, R50 {e(m['SK_GS_MRG_R50_DB'])} dB</code>.</p>
</div>

<div class="section-break"></div>
<h2 class="sec-title orange">Bölüm 3 (Devam) — Slayt 9–16 Türkçe Konuşma &amp; Grafik Rehberi <span class="sec-sub">Bölüm II: Öğrenci 2 (Slayt 9–16 · 7:30).</span></h2>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 9 — ITU Region 1 &amp; Türkiye Frequency Regulatory Compliance</span><span class="badge orange">Öğrenci 2 · 0:50 · 7:30–8:20</span></div>
  <div class="say-box">Üstteki kırmızı uyarı bandıyla başlayın: Türkiye ITU Region 1'dedir, bu yüzden 21.4–22 ve 24.25–27.5 GHz (Region 2) hariç tutuldu. Seçtiğimiz 2.55 GHz (WRC-23 HIBS) ve 31.15 GHz (WRC-19 Res. 167, 31.3–31.8 pasif koruma) bantlarını, BTK 5809 lisans zorunluluğunu ve SHGM SHT-İHA ayrı C2 kuralını özetleyin.</div>
  <div class="proactive"><strong>★ Proaktif Puan Noktası #3:</strong> "Çoğu kaynak Amerika bantlarını (24/26 GHz) önerir; biz Türkiye'nin Region 1 konumunu kontrol edip tasarımdan bilerek çıkardık."</div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 10 — Worked Calculation #3: Access BW &amp; FDMA vs. TDMA</span><span class="badge orange">Öğrenci 2 · 1:10 · 8:20–9:30</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig3']}" alt="fig3">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> 2540–2560 MHz arasında 4 adet 5.0 MHz kanal (her biri 4.38 MHz dolu + 0.625 MHz guard band = 20.0 MHz). <em>Sağ panel:</em> TDMA bantta sadece 1.1 MHz kazandırırken (18.9 MHz) UAV tepe gücünü 2.0 W'tan 8.6 W'a (+6.35 dB) fırlatıyor.</div>
  </div>
  <div class="say-box">Çalışılmış Hesap #3'ü adımla söyleyin: <code>R_s = 5.25/(0.75×2) = 3.500 Msym/s</code>, <code>B_occ = 3.500×1.25 = 4.375 MHz</code> → <code>20.00 MHz</code>. TDMA'nın 52.85 μs guard time ve ranging yükünü ekleyip neden FDMA seçtiğimizi kapatın.</div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 11 — UAV → HAPS Access Link Budgets &amp; Position Sweep</span><span class="badge orange">Öğrenci 2 · 0:55 · 9:30–10:25</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig4']}" alt="fig4">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> Yatay mesafe 0→70 km gittikçe slant range 17.5→72.3 km'ye çıkar, elevation 13.7°'ye iner. <em>Sağ panel:</em> Modellenen <code>cos²(ζ)</code> patch eğrisi ~56 km'de 0 dB'ye iner! U1–U4 arası 9.74–20.69 dB; açık hava ve 50 mm/h eğrileri üst üste biner.</div>
  </div>
  <div class="say-box">Yere bakan HAPS alıcısında <code>T_a = 290 K</code>, <code>T_sys = 638.9 K</code> ve <code>G/T = −16.05 dB/K</code> olduğunu, 2.55 GHz'te 50 mm/h yağmurun sadece <code>0.01 dB</code> kayıp yaptığını söyleyin.</div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 12 — Worked Calculation #4: Feeder G/T, C/N₀ &amp; Link Margin</span><span class="badge orange">Öğrenci 2 · 1:15 · 10:25–11:40</span></div>
  <div class="say-box">Bölüm 2'deki <strong>Çalışılmış Hesap #4</strong> sırasını izleyin: <code>EIRP = 24.06 dBW</code> → <code>L_path = 154.88 dB</code> → <code>T_sys = 45 + 75.1 + 213.5 = 333.6 K</code> → <code>G/T = 16.24 dB/K</code> → <code>C/N₀ = 114.02 dB-Hz</code> → <code>Eb/N₀ = 40.80 dB</code> → <strong>36.30 dB margin</strong> (15 mm/h: <strong>22.55 dB</strong>).</div>
  <div class="proactive"><strong>★ Proaktif Puan Noktaları #4 &amp; #5:</strong> "L_feed ve NF'yi T_sys'e dahil ettik; C'den ikinci kez düşmedik (MATLAB assertion &lt; 10⁻⁶ dB). 15 mm/h yağmurda T_a 45→250 K fırlayarak 11.67 dB attenuation üzerine ekstra <strong>2.08 dB G/T cezası</strong> ekler."</div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 13 — Rain Attenuation &amp; Sky-Noise Rise: P.618-approx. vs. Uniform</span><span class="badge orange">Öğrenci 2 · 0:55 · 11:40–12:35</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig5']}" alt="fig5">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> F1 (düz turkuaz, <code>P.618-approx.</code>) 60 mm/h'ye kadar 0 dB üstünde; siyah noktalı çizgi (F1 Uniform) ~43 mm/h'de kesintiye girer; F3 (turuncu, 38.5 GHz) ~46 mm/h'de düşer; F4 (yeşil kesikli, 2.15 GHz benchmark) dümdüz 35.3 dB'dedir. <em>Sağ panel:</em> Turuncu kesikli T_a eğrisi 45 K'dan 264.7 K'ya hızla yükselip doyar.</div>
  </div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 14 — Alternative Trade-Offs (P1–P3, F1–F4, A1–A3)</span><span class="badge orange">Öğrenci 2 · 1:05 · 12:35–13:40</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig6']}" alt="fig6">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Panel A (Konum):</em> P2 tam GS üstünde +8.68 dB fırtına kazancı (14.78 dB); P3 yangın kenarında −3.60 dB ile başarısız! <em>Panel B (Frekans/Mod):</em> F2 16QAM bant yarılar (8.75 MHz); F3 −1.82 dB ile başarısız; F4 35.26 dB ama dev antenli. <em>Panel C (Güç/Anten):</em> A3 (0.90 m yer anteni) hem +2.04 dB margin artırır hem HAPS DC gücünü düşürür (73.18 W).</div>
  </div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 15 — Coverage Boundaries: Geometric vs. Link-Budget Reality</span><span class="badge orange">Öğrenci 2 · 0:50 · 13:40–14:30</span></div>
  <div class="fig-wrap">
    <img src="{figs['fig7']}" alt="fig7">
    <div class="fig-cap"><strong>Grafikte Neyi Gösterin?</strong> <em>Sol panel:</em> Modellenen <code>cos²(ζ)</code> patch paterniyle 2.55 GHz erişim ~56 km'de 0 dB'ye iner (70.50 km'lik 15° geometrik dairenin içinde!). <em>Sağ panel:</em> Siyah kesikli 15° daire dev gibi dururken 50 mm/h fırtınada F1 turuncu dairesi <strong>34.0 km</strong>'ye (GS 25 km içeride), F3 kırmızı kesikli dairesi ise <strong>22.5 km</strong>'ye (GS dışarıda!) daralır.</div>
  </div>
  <div class="proactive"><strong>★ Proaktif Puan Noktası #8:</strong> "Sunumun en güçlü kapanış dersi: 70.50 km geometrik yarıçap servis garantisi demek değildir; gerçek sınırı yağmur ve gökyüzü gürültüsü belirler."</div>
</div>

<div class="slide-card s2">
  <div class="slide-meta"><span class="slide-title">Slayt 16 — Conclusions, Winning Baseline &amp; Live MATLAB Demo</span><span class="badge orange">Öğrenci 2 · 0:30 · 14:30–15:00</span></div>
  <div class="say-box">"Özetle P1 + Sunglider HALE + 2.55 GHz FDMA + 31.15 GHz QPSK (F1) + A1 baseline mimarimiz; 9.74–20.69 dB access (cos²ζ patch modelli), 36.30 dB açık / 22.55 dB orta / 6.10 dB fırtına feeder margin, 73.86 W DC güç ve sub-ms gecikme ile tüm gereksinimleri karşılıyor. Sabit yer istasyonlarında A3 (0.90 m), açık havada ACM (F2↔F1) geçişi önerilebilir. Dinlediğiniz için teşekkürler; 5 dakikalık soru-cevaba ve istenirse MATLAB üzerinden canlı parametre denemesine hazırız."</div>
</div>

<div class="card orange-bg" style="margin-top:2.5mm;">
  <div class="card-head"><strong>Öğrenci 2 Hızlı Sayı Özeti — UAV 1–4 Access &amp; Yedek Slaytlar (Backup A / B)</strong><span class="badge orange">Bölüm II Özeti</span></div>
  <table class="compact" style="margin:0;">
    <thead>
      <tr><th>Access Linki (2.55 GHz, P1)</th><th class="r">d_sph</th><th class="r">ζ [°]</th><th class="r">G_t(ζ)</th><th class="r">L_FS</th><th class="r">C/N₀</th><th class="r">Eb/N₀</th><th class="r">Margin (Açık)</th></tr>
    </thead>
    <tbody>
      <tr><td>UAV 1 (Ula Forest)</td><td class="r">20.78 km</td><td class="r">32.67°</td><td class="r">4.50 dBi</td><td class="r">126.93</td><td class="r">90.08</td><td class="r">22.88</td><td class="r"><span class="highlight-ok">18.38 dB</span></td></tr>
      <tr><td>UAV 2 (Gökova Zone Center)</td><td class="r">18.20 km</td><td class="r">15.99°</td><td class="r">5.66 dBi</td><td class="r">125.78</td><td class="r">92.39</td><td class="r">25.19</td><td class="r"><span class="highlight-ok">20.69 dB</span></td></tr>
      <tr><td>UAV 3 (Marmaris Forest Edge)</td><td class="r">28.43 km</td><td class="r">52.10°</td><td class="r">1.77 dBi</td><td class="r">129.65</td><td class="r">84.60</td><td class="r">17.40</td><td class="r"><span class="highlight-ok">12.90 dB</span></td></tr>
      <tr class="hl-orange"><td>UAV 4 (Köyceğiz / Outer Edge)</td><td class="r">34.05 km</td><td class="r">59.20°</td><td class="r">0.19 dBi</td><td class="r">131.22</td><td class="r">81.44</td><td class="r">14.24</td><td class="r"><span class="highlight-ans">9.74 dB</span></td></tr>
    </tbody>
  </table>
  <div class="two-col" style="margin-top:2.2mm; font-size:7.8pt;">
    <div><strong>Backup A (Q&amp;A Tuzak İspatları):</strong> Düz Dünya işaret farkı · Zero double-counting · 0.25 W RF / 61 dB GEO farkı · Regenerative &amp; <code>R_b/R_s/B_n/B_occ</code> tanımları.</div>
    <div><strong>Backup B (Canlı MATLAB):</strong> 8 <code>params_config.m</code> test parametresi + 2-öğrenci Q&amp;A paylaşım matrisi (ayrıntılar Bölüm 5 ve 6'da).</div>
  </div>
</div>

<!-- ==================== BÖLÜM 4: ÖZET TABLOLAR ==================== -->
<div class="section-break"></div>
<h2 class="sec-title navy">Bölüm 4 — Yağmur Modelleri, Alternatifler ve Kapsama Özeti <span class="sec-sub">Ezberlenmesi gereken tüm karşılaştırma sayıları tek bakışta.</span></h2>

<h3 class="sub-title">4.1 Yağmur Zayıflaması: P.618-approx. vs. Uniform-Layer (P1, F1: 31.15 GHz, L_rain = 4.17 km)</h3>
<p style="font-size:7.9pt;"><strong>Model notu (önemli!):</strong> Özgül zayıflama <code>γ_r = k · R^α</code> (ITU-R P.838-3; <code>k=0.220, α=0.960</code>). Uniform model <code>A = γ_r · L_rain</code> varsayar. <code>P.618-approx.</code> ise tam istatistiksel Muğla <code>R₀.₀₁</code> aşım olasılığı hesabı yerine P.618 yatay yol küçültme faktörü <code>r₀.₀₁</code>'i keyfi <code>R</code> hızlarına uygular; bu yüzden her iki sınır yan yana verilir.</p>
<table class="compact">
  <thead>
    <tr><th class="c">R [mm/h]</th><th class="r">γ_r [dB/km]</th><th class="r">A_r (P.618ap)</th><th class="r">A_r (Unif.)</th><th class="r">T_a [K]</th><th class="r">T_sys [K]</th><th class="r">Mrg (P.618ap)</th><th class="r">Mrg (Unif.)</th></tr>
  </thead>
  <tbody>
    <tr><td class="c">0 (Açık)</td><td class="r">0.000</td><td class="r">0.00 dB</td><td class="r">0.00 dB</td><td class="r">45.0</td><td class="r">333.6</td><td class="r"><strong>36.30 dB</strong></td><td class="r"><strong>36.30 dB</strong></td></tr>
    <tr><td class="c">5 (Hafif)</td><td class="r">1.031</td><td class="r">4.30 dB</td><td class="r">4.30 dB</td><td class="r">183.2</td><td class="r">471.8</td><td class="r">30.49 dB</td><td class="r">30.49 dB</td></tr>
    <tr class="hl-teal"><td class="c">15 (Orta)</td><td class="r">2.961</td><td class="r">11.67 dB</td><td class="r">12.34 dB</td><td class="r">250.0</td><td class="r">538.6</td><td class="r">22.55 dB</td><td class="r">21.86 dB</td></tr>
    <tr><td class="c">30 (Yoğun)</td><td class="r">5.760</td><td class="r">19.51 dB</td><td class="r">24.00 dB</td><td class="r">262.5</td><td class="r">551.2</td><td class="r">14.61 dB</td><td class="r">10.11 dB</td></tr>
    <tr class="hl-orange"><td class="c">50 (Fırtına)</td><td class="r">9.407</td><td class="r">28.00 dB</td><td class="r"><span class="highlight-bad">39.19 dB</span></td><td class="r">264.7</td><td class="r">553.3</td><td class="r"><span class="highlight-ok">6.10 dB</span></td><td class="r"><span class="highlight-bad">−5.09 dB</span></td></tr>
  </tbody>
</table>
<p style="font-size:7.9pt; color:#526275;">Maks. dayanım: <strong>F1 (P.618-approx.) &gt;60 mm/h</strong> · F1 (Uniform) ~43 mm/h · F2 (16QAM) ~55 mm/h · F3 (38.5 GHz) ~46 mm/h · F4 (2.15 GHz benchmark) &gt;60 mm/h.</p>

<h3 class="sub-title">4.2 Tüm Alternatif Tasarım Karşılaştırmaları (P1–P3 · F1–F4 · A1–A3)</h3>
<table class="compact">
  <thead>
    <tr><th style="width:22%;">A. HAPS Konumu (cos²ζ)</th><th class="r">UAV 4 ζ</th><th class="r">G_t(ζ)</th><th class="r">UAV 4 Mrg</th><th class="r">GS 0</th><th class="r">GS 15</th><th class="r">GS 50</th><th class="r" style="width:14%;">En Zayıf</th></tr>
  </thead>
  <tbody>
    <tr class="hl-teal"><td>P1 [0, -25] (Baseline) ★</td><td class="r">59.20°</td><td class="r">0.19 dBi</td><td class="r">9.74 dB</td><td class="r">36.30</td><td class="r">22.55</td><td class="r">6.10</td><td class="r"><strong>6.10 dB</strong></td></tr>
    <tr><td>P2 [0, 0] (GS üstü)</td><td class="r">69.89°</td><td class="r">−3.27 dBi</td><td class="r">2.84 dB</td><td class="r">40.87</td><td class="r">31.46</td><td class="r">14.78</td><td class="r"><span class="highlight-warn">2.84 dB</span></td></tr>
    <tr class="hl-red"><td>P3 [0, -40] (Yangın kenarı)</td><td class="r">55.17°</td><td class="r">1.14 dBi</td><td class="r">11.64 dB</td><td class="r">33.03</td><td class="r">16.05</td><td class="r"><span class="highlight-bad">−3.60</span></td><td class="r"><span class="highlight-bad">−3.60 dB</span></td></tr>
  </tbody>
</table>

<table class="compact">
  <thead>
    <tr><th style="width:26%;">B. Frekans &amp; Mod. (P1, A1)</th><th class="r">B_occ</th><th class="r">G_t / G_r [dBi]</th><th class="r">0 mm/h</th><th class="r">15 mm/h</th><th class="r">50 mm/h</th><th style="width:26%;">Tek Cümle Yorum</th></tr>
  </thead>
  <tbody>
    <tr class="hl-teal"><td>F1: 31.15 GHz QPSK ★</td><td class="r">17.50 MHz</td><td class="r">31.58 / 41.47</td><td class="r">36.30 dB</td><td class="r">22.55 dB</td><td class="r">6.10 dB</td><td>Küçük anten + güvenli fırtına</td></tr>
    <tr><td>F2: 31.15 GHz 16QAM</td><td class="r">8.75 MHz</td><td class="r">31.58 / 41.47</td><td class="r">32.30 dB</td><td class="r">18.55 dB</td><td class="r">2.10 dB</td><td>Yarı bant; açık hava ACM için</td></tr>
    <tr class="hl-red"><td>F3: 38.50 GHz QPSK</td><td class="r">17.50 MHz</td><td class="r">33.42 / 43.31</td><td class="r">37.56 dB</td><td class="r">19.19 dB</td><td class="r"><span class="highlight-bad">−1.82 dB</span></td><td>50 mm/h'de kopuyor (~46 max)</td></tr>
    <tr><td>F4: 2.15 GHz QPSK (Bench.)</td><td class="r">17.50 MHz</td><td class="r">20.40 / 26.77</td><td class="r">35.29 dB</td><td class="r">35.28 dB</td><td class="r">35.26 dB</td><td>Res. 221 = service-only!</td></tr>
  </tbody>
</table>

<table class="compact">
  <thead>
    <tr><th style="width:32%;">C. Güç &amp; Anten (P1, F1)</th><th class="r">Payload DC</th><th class="r">Δ(EIRP+G_r)</th><th class="r">0 mm/h</th><th class="r">15 mm/h</th><th class="r">50 mm/h</th><th style="width:26%;">Tek Cümle Yorum</th></tr>
  </thead>
  <tbody>
    <tr class="hl-teal"><td>A1: 0.25 W · 0.15 / 0.45 m ★</td><td class="r">73.86 W</td><td class="r">0.00 dB</td><td class="r">36.30 dB</td><td class="r">22.55 dB</td><td class="r">6.10 dB</td><td>θ_3dB≈1.50° (kolay takip)</td></tr>
    <tr><td>A2: 2.00 W · 0.08 / 0.45 m</td><td class="r">81.82 W</td><td class="r">+3.57 dB</td><td class="r">39.87 dB</td><td class="r">26.12 dB</td><td class="r">9.67 dB</td><td>+7.95 W DC; eşit bütçe değil</td></tr>
    <tr class="hl-green"><td>A3: 0.10 W · 0.15 / 0.90 m</td><td class="r">73.18 W</td><td class="r">+2.04 dB</td><td class="r">38.34 dB</td><td class="r">24.59 dB</td><td class="r">8.14 dB</td><td>θ_3dB≈0.75° (sabit tesis)</td></tr>
  </tbody>
</table>

<h3 class="sub-title">4.3 Kapsama Sınırları: Geometrik Alan vs. Link-Budget Gerçeği (P1 Çevresinde)</h3>
<div class="three-col">
  <div class="card navy-bg" style="margin-bottom:0; text-align:center;">
    <strong style="font-size:12pt; color:#0D1F33;">70.50 km</strong><br>
    <span style="font-size:7.8pt;"><strong>θ_min = 15° Geometrik</strong> (15,614 km²)<br>20°: 52.38 km · 30°: 33.24 km</span>
  </div>
  <div class="card teal-bg" style="margin-bottom:0; text-align:center;">
    <strong style="font-size:12pt; color:#007377;">34.0 km (%48)</strong><br>
    <span style="font-size:7.8pt;"><strong>F1 (31.15 GHz) @50 mm/h</strong><br>Muğla GS (25.0 km) <span class="highlight-ok">İÇERİDE ✓</span></span>
  </div>
  <div class="card red-bg" style="margin-bottom:0; text-align:center;">
    <strong style="font-size:12pt; color:#C0392B;">22.5 km (%32)</strong><br>
    <span style="font-size:7.8pt;"><strong>F3 (38.50 GHz) @50 mm/h</strong><br>Muğla GS (25.0 km) <span class="highlight-bad">DIŞARIDA ✗</span></span>
  </div>
</div>

<!-- ==================== BÖLÜM 5: 22 SORU-CEVAP ==================== -->
<div class="section-break"></div>
<h2 class="sec-title orange">Bölüm 5 — 5 Dakikalık Soru-Cevap (Q&amp;A): Tüm 25 Olası Hoca Sorusu <span class="sec-sub">Her soruda hangi öğrencinin cevaplayacağı ve net, savunmaya hazır Türkçe model yanıt yer alıyor.</span></h2>

<div class="qa-cat s1">A. Geometri, Konumlandırma &amp; Station-Keeping (S1–S4 · Ana Yanıtlayıcı: Öğrenci 1)</div>

<div class="qa-item"><div class="qa-q"><span>S1. Neden P1 baseline? UAV'ler Muğla'nın dağlarının üstünde uçmuyor mu?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">Evet — 2.5 km MSL'deki UAV'ler ~1–1.5 km kıyı sırtlarını zaten aşıyor, bu yüzden yukarı giden UAV→HAPS ışınlarını arazi bloklamaz. P1'i kazandıran <strong>Balanis cos²(ζ) patch anten paterni (HPBW = 90°)</strong>: P2'de UAV 4 (ζ=69.89°) <strong>−9.27 dB</strong> kaybedip <strong>2.84 dB</strong>'ye (SK 1.67 dB!) düşerken, P1'in en zayıf linki <strong>6.10 dB</strong> (SK 3.92 dB) kalıyor.</div></div>

<div class="qa-item"><div class="qa-q"><span>S2. Düz Dünya hatanız neden negatif (−0.130%), ders slaytlarında neden pozitif (+%0.5) idi?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">Neyi sabit tuttuğunuza bağlı. Slaytlar elevation açısı θ'yı sabit tuttuğu için eğri Dünya aşağı kaçar ve düz model slant range'i büyük tahmin eder (+%0.465 @30°). Biz yatay yay x'i sabit tuttuğumuz için Dünya eğriliği alt terminali aşağı indirir, gerçek yol uzar ve düz model küçük tahmin eder (−0.130% P1, −0.155% P2).</div></div>

<div class="qa-item"><div class="qa-q"><span>S3. Her yerde MSL kullanmak neden bu kadar kritik?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">GS 0.660 km MSL, UAV 2.500 km MSL, yağmur tavanı 3.2 km MSL ve HAPS 20.0 km MSL'dedir. AGL ile MSL karıştırılırsa hem dikey ayrım Δh hem de yağmur sütunu L_rain bozulur — özellikle tavanın sadece 0.7 km altındaki UAV'lerde büyük hata yaratır.</div></div>

<div class="qa-item"><div class="qa-q"><span>S4. ITU-R F.2439-0 station-keeping silindiri en kötü durumda geometriyi ne kadar değiştirir?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">R_HAPS = 3.0 km ve 19.5–20.5 km aralığında P1 UAV 4 (A_min=19.5 km'de ζ=62.32°, G_t=−0.66 dBi) 9.74 → <strong>8.30 dB</strong>; P2 UAV 4 (ζ=71.54°) 2.84 → <strong>1.67 dB</strong>! GS F1 ise clear 36.30 → <strong>35.54 dB</strong>, 15 mm/h 22.55 → <strong>21.13 dB</strong>, 50 mm/h 6.10 → <strong>3.92 dB</strong>.</div></div>

<div class="qa-cat s1">B. Platform Seçimi, Güç &amp; Enerji (S5–S9 · Ana Yanıtlayıcı: Öğrenci 1)</div>

<div class="qa-item"><div class="qa-q"><span>S5. Neden sabit kanatlı HALE yerine balon veya airship seçmediniz?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">Loon-class balon (~150 W) pasif sürüklendiği için tek platformla Muğla üstünde sabit kalamaz. Stratobus airship (~2500 W) bol güce sahiptir ama yüksek rüzgarda P ∝ v³ cezası yer ve operasyonel olarak kanıtlanmış bir servis değil konsepttir. Sunglider-class HALE (~300 W) 73.86 W yükü %24.6 kullanımda taşır ve çok haftalık uçuş geçmişine sahiptir.</div></div>

<div class="qa-item"><div class="qa-q"><span>S6. Şekil 2'deki airship rüzgar cezasını açıklar mısınız?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">İdeal aerodinamik modelde sürükleme kuvveti v² ile, itki gücü ise P = F_D·v olduğundan v³ ile büyür. Stratosferik rüzgar 10 m/s'den 20 m/s'ye iki katına çıktığında gereken güç 8 katına çıkar (1.5 kW → 12.0 kW; 15 m/s'de 5.1 kW).</div></div>

<div class="qa-item"><div class="qa-q"><span>S7. Zephyr 67 gün uçtu; neden ana baseline olarak onu seçmediniz?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">Birincisi, uçuş rekoru ticari servis erişilebilirliği garantisi değildir. İkincisi, Zephyr-class bütçesi (~100 W) A1'de %73.9 (A2'de %81.8) kullanımda kalıp büyüme, yaşlanma ve kış ısıtması için çok az pay bırakıyor. Sunglider-class (~300 W) %24.6 ile güvenli pay sunar.</div></div>

<div class="qa-item"><div class="qa-q"><span>S8. A2'de feeder RF gücünü 8 kat artırmak (0.25 → 2.0 W) neden toplam DC'yi sadece 7.95 W artırdı?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">η_PA = %25'te 0.25 W RF sadece 1.00 W DC, 2.00 W RF ise 8.00 W DC çeker. Fark olan 7.00 W, %88 DC-DC verimine bölündüğünde bus gücü sadece 7.95 W artar (73.86 → 81.82 W). Asıl yükler baseband (25 W), gimbal (15 W), Rx FE (12 W) ve termal (12 W) alt sistemleridir.</div></div>

<div class="qa-item"><div class="qa-q"><span>S9. Kış geceleri, varsayılan alt sistem güçleri ve uçak itki gücü ne durumda?</span><span class="badge">Öğr. 1</span></div>
<div class="qa-a">Yaz geceleri ~9.5–10 saat, kış geceleri ~14.5 saattir. 12 saat (%80 DoD) ile yalnızca <strong>haberleşme payload</strong> bataryası 4.43 kg çıkar. 12/25/15/12 W değerleri sınıf bazlı <em>varsayılan mühendislik tahminidir</em>. 78 m, 10 motorlu Sunglider itki gücü çok kW olduğundan uçak toplam bataryası kapsam dışıdır.</div></div>

<div class="qa-cat s2">C. Frekans Mevzuatı &amp; Çoklu Erişim (S10–S13 · Ana Yanıtlayıcı: Öğrenci 2)</div>

<div class="qa-item s2"><div class="qa-q"><span>S10. Feeder linkte neden 24 GHz veya 26 GHz kullanmadınız?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">WRC-19'un 21.4–22 ve 24.25–27.5 GHz HAPS bantları yalnızca ITU Region 2 (Amerika kıtası) için geçerlidir. Türkiye Region 1'de olduğu için bunları kullanmak mevzuata aykırıdır. Biz dünya genelinde geçerli 31.0–31.3 GHz bandındaki (Res. 167) 31.15 GHz'i seçip komşu 31.3–31.8 GHz pasif gözlem bandını koruduk.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S11. Bu sistem Türkiye'de lisanssız (2.4 / 5.8 GHz) çalışabilir mi?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Hayır. Resmi Gazete 30608 lisanssız SRD kuralları gücü ciddi kısıtlar ve geniş alan yüksek irtifa linklerinde girişim koruması vermez. 5809 sayılı Kanun kapsamında BTK frekans tahsisi ve SHGM SHT-İHA izni (ayrı C2 linki, CTR içinde VHF/UHF) gereklidir.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S12. 4 UAV uplink için neden TDMA değil FDMA seçtiniz?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">TDMA %8 overhead ile biraz daha az bant kullansa da (18.90 vs. 20.00 MHz), aynı Eb/N₀ için küçük UAV'yi 2.00 W yerine 8.64 W tepe RF güce (+6.35 dB ceza!) zorlar. Ayrıca dinamik ranging ve en az 52.85 μs guard time ister. FDMA, UAV PA'sını serin, ucuz ve basit tutar.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S13. HAPS şeffaf (bent-pipe) röle mi yoksa regenerative mi?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Regenerative (decode-and-forward). Payload bütçemizde baseband demodülasyon, 4-akış birleştirme ve yeniden FEC kodlama için 25.0 W ayırdık. Böylece S-band gürültüsü Ka-band feeder linke aktarılmıyor ve iki hop bağımsız optimize ediliyor.</div></div>

<div class="qa-cat s2">D. RF Link Budget &amp; Referans Düzlemi (S14–S18 · Ana Yanıtlayıcı: Öğrenci 2)</div>

<div class="qa-item s2"><div class="qa-q"><span>S14. Alınan taşıyıcı güç C'den neden L_feed_dB çıkarmadınız?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">T_sys = T_a + (L_feed − 1)T_phys + L_feed·T_e denklemi tüm alıcı kayıplarını ve gürültüsünü zaten anten terminali referans düzlemine taşır. C = EIRP + G_r − L_path de aynı düzlemde hesaplandığı için C'den ayrıca L_feed çıkarmak kaybı çift saymak (double-counting) olur.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S15. Receiver Noise Figure (NF) değerini neden k·T_sys·B'ye eklemediniz?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">NF zaten T_e = 290(10^(NF/10) − 1) formülüyle T_sys içine dahil edildi. k·T_sys·B üzerine tekrar NF eklemek alıcı gürültüsünü çift saymak olur.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S16. R_b,net, R_b,info, R_s, B_n ve B_occ arasındaki fark nedir?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a"><strong>R_b,net:</strong> ham görev verisi (5.00 / 20.00 Mbit/s). <strong>R_b,info:</strong> +%5 framing sonrası FEC girişi (5.25 / 21.00 Mbit/s). <strong>R_s:</strong> FEC ve modülasyon sonrası sembol hızı (3.50 Msym/s UAV, 14.00 Msym/s F1 feeder, 7.00 Msym/s 16QAM). <strong>B_n:</strong> matched-filter gürültü bandı (B_n = R_s). <strong>B_occ:</strong> RRC (α=0.25) sonrası dolu RF bandı R_s(1+α) (4.375 MHz/UAV, 17.50 MHz feeder).</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S17. HAPS alıcısının G/T değeri neden negatif (−16.05 dB/K) iken GS'ninki +16.24 dB/K?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">İki fiziksel neden: (1) HAPS geniş hüzmeli 12 dBi access anteni kullanırken GS yüksek kazançlı 0.45 m parabolik anten (41.47 dBi) kullanır; (2) HAPS aşağıda sıcak Dünya'ya bakar (T_a = 290 K, T_sys = 638.9 K), GS ise yukarıda soğuk gökyüzüne bakar (açık hava T_a = 45 K, T_sys = 333.6 K).</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S18. Link margin neden L_path içine dahil edilmedi?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">L_path yalnızca fiziksel zayıflamaları (FSPL + yağmur + gaz + bulut + pointing + pol + diğer) içerir. Margin bir performans sonucudur: Margin = (Eb/N₀)_avail − (Eb/N₀)_req. L_path'e karıştırmak gerçek taşıyıcı güç C'yi gizler ve çift pay bırakma riski doğurur.</div></div>

<div class="qa-cat s2">E. Yağmur, Gecikme &amp; Gerçek Dünya Etkileri (S19–S22 · Ana Yanıtlayıcı: Öğrenci 2)</div>

<div class="qa-item s2"><div class="qa-q"><span>S19. Şiddetli yağmur UAV 4'ü neden neredeyse etkilemezken (0.01 dB) GS'de 28.00 dB kayıp yaratıyor?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">İki bileşik neden: (1) <strong>Frekans</strong> — 2.55 GHz dalga boyu yağmur damlasından çok büyüktür (γ_r = 0.009 dB/km @50 mm/h), oysa 31.15 GHz'te γ_r = 9.407 dB/km'dir; (2) <strong>Yol uzunluğu</strong> — UAV 4 2.5 km irtifada uçtuğu için L_rain = 1.37 km, GS ise 0.66 km'de olduğu için L_rain = 4.17 km'dir.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S20. 50 mm/h'de P.618-approx. ile Uniform-Layer neden bu kadar farklı?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Uniform model 50 mm/h sağanağın tüm 4.17 km eğik yolu aynı anda doldurduğunu varsayar (39.19 dB → −5.09 dB kesinti). <code>P.618-approx.</code> ise P.618 yatay yol küçültme faktörü r₀.₀₁'i (aslen %0.01 aşım hızı R₀.₀₁ için tanımlı) keyfi R değerlerine uygular ve 28.00 dB (+6.10 dB margin, SK 3.92 dB) verir. Tam istatistiksel R₀.₀₁ hesabı olmadığı için adını <strong>P.618-based approximation</strong> koyduk ve ikisini birden raporladık.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S21. Muğla'yı 50 mm/h fırtına vurduğunda P1 uniform modelde koparsa ne yaparsınız?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">MATLAB sonuçlarımızla desteklenen 4 somut çözüm: (1) Dış UAV yaklaştırılır veya takipli/yüksek kazançlı anten takılırsa HAPS'i P2 [0,0]'a kaydırmak (+8.68 dB → 14.78 dB GS); (2) Yer antenini 0.90 m yapmak (A3: +2.04 dB, daha az HAPS DC); (3) ACM kullanarak açık havada F2 16QAM, fırtınada F1 QPSK veya daha güçlü FEC/BPSK'ya düşmek; (4) Yedek site-diversity GS veya düşük hızlı sub-6 GHz acil kanal eklemek.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S22. 0.2191 ms gerçek video gecikmesi midir? Arazi ve yangın dumanı etkiler mi?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Hayır, 0.1195–0.2377 ms sadece RF ışık hızı yayılım gecikmesidir; gerçek gecikme codec, FEC interleaving ve buffering kaynaklıdır (onlarca ms). Arazi açısından h_UAV = 2.5 km ve θ &gt; 30.8° Muğla sırtlarını (~1–1.5 km) rahat aşar. İnce duman/kül partikülleri 2.55 GHz dalga boyundan çok küçük olduğu için zayıflama ihmal edilir, ancak termal hava akımları ve rüzgar UAV yönelimini (pointing) zorlayabilir.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S23. Neden F4 (2.15 GHz) seçilmedi? 50 mm/h yağmurda ~35 dB margin tutuyor!</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Asıl neden <strong>mevzuat</strong>: ITU RR 5.388A / Resolution 221 (Rev.WRC-23), 2110–2170 MHz bandını <strong>yalnızca IMT kullanıcı terminallerine yönelik HIBS service (access) linklerine</strong> tahsis eder — dedicated feeder/gateway linke değil! İkinci neden de 14.5× uzun dalga boyunun dev 0.60 / 1.20 m anten gerektirmesidir. F4 sadece teknik benchmark olarak tutuldu.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S24. UAV patch 59° zenith dışı açıda gerçekten 6 dBi verir mi? Ve neden 2 W?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Hayır — ve <code>calc_link_budget.m</code> artık <strong>Balanis cos²(ζ) patch paternini</strong> (HPBW = 90°, G₀ = 6.0 dBi) doğrudan modelliyor. P1 UAV 4 (ζ=59.2°) <strong>0.19 dBi</strong> (−5.81 dB kayıp) alır ve <strong>9.74 dB</strong> (SK 8.30 dB) margin kalır. 2 W çıkış gücü yatış/banking ve gövde gölgelemesi için tam yerinde bir güvenlik payı sağlar.</div></div>

<div class="qa-item s2"><div class="qa-q"><span>S25. A3 hem margin (+2.04 dB) hem DC güçte A1'i geçiyor; neden A1 baseline? Eşit EIRP+G_r mi?</span><span class="badge orange">Öğr. 2</span></div>
<div class="qa-a">Hayır — A2 (<strong>+3.57 dB</strong> net) ve A3 (<strong>+2.04 dB</strong> net) eşit EIRP+G_r karşılaştırmaları değildir. A1'i (0.45 m GS anteni) kompakt/taşınabilir baseline olarak tuttuk çünkü hüzme genişliği (<code>θ_3dB ≈ 1.50°</code>) A3'e (0.90 m, <code>0.75°</code>) göre <strong>2× geniştir</strong>: 4× az rüzgar yükü ve loiter yapan HAPS'i daha kolay takip sağlar. A3 sabit tesis yükseltmesidir.</div></div>

<!-- ==================== BÖLÜM 6: CANLI MATLAB & KONTROL LİSTESİ ==================== -->
<div class="section-break"></div>
<h2 class="sec-title navy">Bölüm 6 — Canlı MATLAB Hile Tablosu, Kod Haritası &amp; Kontrol Listesi <span class="sec-sub">Soru-cevapta hoca "şunu değiştirsek ne olur?" dediğinde veya kod sorulduğunda burayı kullanın.</span></h2>

<h3 class="sub-title">6.1 Canlı MATLAB "What-If?" Tablosu (<code>matlab/params_config.m</code>)</h3>
<p style="font-size:8pt;">Değeri değiştirip <code>Ctrl+S</code> yapın ve MATLAB komut satırında <code>run_all_analyses</code> çalıştırın. Tüm tablolar, grafikler ve <code>metrics.json</code> otomatik güncellenir. <em>(Çalıştırmadan önce Excel'de <code>summary_tables.xlsx</code> dosyasını kapalı tutun!)</em></p>
<table class="compact">
  <thead>
    <tr><th style="width:37%;">Hocanın "What-If?" Sorusu</th><th style="width:33%;">params_config.m Alanı</th><th class="c" style="width:13%;">Mevcut</th><th class="c" style="width:17%;">Test Değeri</th></tr>
  </thead>
  <tbody>
    <tr><td>"Framing overhead'i kaldır (ham net hız)"</td><td><code>P.framing_overhead</code></td><td class="c">0.05</td><td class="c">0.0</td></tr>
    <tr><td>"Tam 4-UAV merkezini dene"</td><td><code>P.haps_positions(1).pos_km</code></td><td class="c">[0, -25]</td><td class="c">[3.75, -31.25]</td></tr>
    <tr class="hl-orange"><td>"Her yerde muhafazakâr uniform yağmur kullan"</td><td><code>P.rain_model</code></td><td class="c">'p618'</td><td class="c">'uniform'</td></tr>
    <tr><td>"Kışın 14.5 saat geceye göre batarya boyutla"</td><td><code>P.haps_pwr.t_night_h</code></td><td class="c">12.0</td><td class="c">14.5</td></tr>
    <tr class="hl-teal"><td>"Feeder RF gücünü ikiye katla"</td><td><code>F1.Pt_W</code></td><td class="c">0.25</td><td class="c">0.50</td></tr>
    <tr><td>"Daha güçlü LDPC ile gereken Eb/N₀ düşür"</td><td><code>F1.EbN0_req_dB</code></td><td class="c">4.5</td><td class="c">3.0</td></tr>
    <tr><td>"UAV devriye irtifasını iki katına çıkar"</td><td><code>P.h_uav_km</code></td><td class="c">2.500</td><td class="c">5.000</td></tr>
    <tr><td>"Muğla yağmur yüksekliğini 4.0 km yap"</td><td><code>P.h_rain_km</code></td><td class="c">3.2</td><td class="c">4.0</td></tr>
  </tbody>
</table>

<div class="two-col" style="margin-top:3mm;">
  <div>
    <h3 class="sub-title" style="margin-top:0;">6.2 MATLAB Dosya Haritası ("Nerede Hesapladınız?")</h3>
    <table class="compact">
      <thead><tr><th style="width:40%;">Dosya</th><th>Tek Satır Görevi</th></tr></thead>
      <tbody>
        <tr><td><code>params_config.m</code></td><td>Tüm düzenlenebilir girdiler, bantlar, RF ve platform limitleri</td></tr>
        <tr><td><code>calc_geometry.m</code></td><td>Düz vs. küresel range, θ, ζ, L_rain, gecikme + ters sağlama</td></tr>
        <tr><td><code>calc_link_budget.m</code></td><td>EIRP, FSPL, P.618/uniform yağmur, T_sys, G/T + assertion</td></tr>
        <tr><td><code>calc_haps_power.m</code></td><td>DC güç toplamı, 12 s batarya, platform kontrolü, v³ eğrisi</td></tr>
        <tr><td><code>run_all_analyses.m</code></td><td>6 analiz fazını çalıştırır; Excel, JSON, 7 figür ve doc üretir</td></tr>
        <tr><td><code>generate_docs.m</code></td><td><code>metrics.json</code>'dan README ve docs/*.md şablonlarını doldurur</td></tr>
      </tbody>
    </table>
  </div>

  <div>
    <h3 class="sub-title" style="margin-top:0;">6.3 2 Öğrenci Q&amp;A Paylaşım Matrisi</h3>
    <table class="compact">
      <thead><tr><th style="width:52%;">Soru Konusu</th><th class="c">Ana</th><th class="c">Destek</th></tr></thead>
      <tbody>
        <tr><td>Geometri, P1, MSL, station-keeping</td><td class="c" style="color:#007377;font-weight:700;">Öğr. 1</td><td class="c">Öğr. 2</td></tr>
        <tr><td>Platform, Zephyr/Sunglider, v³, DC/batarya</td><td class="c" style="color:#007377;font-weight:700;">Öğr. 1</td><td class="c">Öğr. 2</td></tr>
        <tr><td>ITU Region 1, BTK/SHGM, FDMA/TDMA</td><td class="c" style="color:#D95319;font-weight:700;">Öğr. 2</td><td class="c">Öğr. 1</td></tr>
        <tr><td>Link budget, G/T, çift saymama</td><td class="c" style="color:#D95319;font-weight:700;">Öğr. 2</td><td class="c">—</td></tr>
        <tr><td>Yağmur, gecikme, alternatif &amp; kapsama</td><td class="c" style="color:#D95319;font-weight:700;">Öğr. 2</td><td class="c">Öğr. 1</td></tr>
        <tr><td>Canlı MATLAB dosya düzenleme</td><td class="c" style="color:#007377;font-weight:700;">Öğr. 1</td><td class="c">Öğr. 2</td></tr>
      </tbody>
    </table>
  </div>
</div>

<div class="card green-bg" style="margin-top:3.5mm;">
  <div class="card-head"><strong>6.4 Sunum Öncesi Son Kontrol Listesi</strong><span class="badge green">Prova</span></div>
  <ul class="checklist">
    <li><strong>PowerPoint Slayt 1</strong>'deki <code>Student 1 Name &amp; Student 2 Name</code> alanlarını ve Slayt 8 konuşmacı notundaki <code>[Arkadaşının Adı]</code> yerini doldurun.</li>
    <li><strong>Presenter View (Sunucu Görünümü)</strong> ile en az 2 kez kronometreli tam prova yapın: Slayt 8 sonunda tam <strong>7:30</strong>, Slayt 16 sonunda <strong>15:00</strong> olmalı!</li>
    <li><strong>Öğrenci 1 için 3 kilit sayı ezberi:</strong> <code>34.05 km / −0.130% / 0.2191 ms</code> · <code>73.86 W (%24.6) / 4.43 kg</code> · <code>Airship 1.5 → 12.0 kW (8×)</code>.</li>
    <li><strong>Öğrenci 2 için 3 kilit sayı ezberi:</strong> <code>20.00 MHz FDMA / +6.35 dB TDMA / 52.85 μs</code> · <code>36.30 / 22.55 / 6.10 dB</code> · <code>70.50 km → 34.0 km (F1) / 22.5 km (F3)</code>.</li>
    <li><strong>MATLAB hazır olsun:</strong> Arka planda <code>matlab/params_config.m</code> açık, <code>summary_tables.xlsx</code> kapalı olsun (canlı test sorusu gelirse 5 saniyede çalışsın).</li>
    <li><strong>Soru-cevapta birbirinin sözünü kesmeyin:</strong> Yukarıdaki 6.3 matrisine göre ana yanıtlayıcı başlasın, destek kişi sadece eksik kalan bağlantıyı tamamlasın.</li>
  </ul>
</div>

<div class="card navy-bg" style="margin-top:3.5mm; text-align:center;">
  <strong style="color:#0D1F33; font-size:9.3pt;">Altın Özet — Sunumun Tek Cümlelik Mesajı</strong>
  <p style="margin:1.5mm 0 0 0; font-size:8.6pt; color:#1A2433;">
    <em>"Türkiye (ITU Region 1) uyumlu <strong>P1 + Sunglider HALE + 2.55 GHz FDMA (cos²ζ patch) + 31.15 GHz QPSK (F1) + A1</strong> mimarisi, <strong>73.86 W DC</strong> (varsayılan tahmin) ve <strong>4.43 kg</strong> payload bataryasıyla 4 UAV'den 21.00 Mbit/s görüntüyü <strong>sub-ms gecikme</strong> ve <strong>+6.10 dB</strong> (<code>P.618-approx.</code>, SK 3.92 dB) en zayıf link margin'i ile ulaştırır — P2'yi (2.84 dB, SK 1.67 dB) hesaplı RF fiziğiyle geride bırakır."</em>
  </p>
</div>

</body>
</html>
"""
    return html_doc


def find_browser() -> Path:
    for p in CHROME_CANDIDATES:
        if p.exists():
            return p
    raise FileNotFoundError("Chrome veya Microsoft Edge bulunamadı.")


def main() -> None:
    m = load_metrics()
    d = compute_derivation_values()
    html_content = build_html(m, d)

    SCRATCH_HTML.parent.mkdir(parents=True, exist_ok=True)
    SCRATCH_HTML.write_text(html_content, encoding="utf-8")

    browser = find_browser()
    OUT_PDF.parent.mkdir(parents=True, exist_ok=True)
    if OUT_PDF.exists():
        OUT_PDF.unlink()

    cmd = [
        str(browser),
        "--headless=new",
        "--disable-gpu",
        "--no-pdf-header-footer",
        f"--print-to-pdf={OUT_PDF}",
        SCRATCH_HTML.as_uri(),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    if res.returncode != 0:
        raise RuntimeError(f"PDF export failed ({res.returncode}): {res.stderr}")
    if not OUT_PDF.exists() or OUT_PDF.stat().st_size == 0:
        raise RuntimeError("PDF file was not created or is empty.")

    print(f"Browser: {browser.name}")
    print(f"HTML: {SCRATCH_HTML} ({SCRATCH_HTML.stat().st_size:,} bytes)")
    print(f"PDF:  {OUT_PDF} ({OUT_PDF.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
