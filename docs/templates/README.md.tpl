# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

EE 563 course project designing and analyzing a two-hop **UAV → HAPS → Ground Station (GS)** communication link over forested terrain around Muğla, Türkiye, using **base MATLAB only** (no external toolboxes required).

## Repository Structure

| Path | Description |
|---|---|
| [`matlab/params_config.m`](matlab/params_config.m) | Central configuration file holding all editable inputs (positions, altitudes, frequencies, rain rates, RF chain, and HAPS platform limits). |
| [`matlab/calc_geometry.m`](matlab/calc_geometry.m) | Flat- vs. spherical-Earth slant range, elevation/zenith angles, rain-layer path length, and propagation delay. |
| [`matlab/calc_link_budget.m`](matlab/calc_link_budget.m) | Antenna-terminal reference-plane RF link budget (`P.618-approx.` and uniform-layer rain models, zero double-counting) with self-consistency assertions. |
| [`matlab/calc_haps_power.m`](matlab/calc_haps_power.m) | Bottom-up HAPS payload DC power budget, {{T_NIGHT_H}} h / {{DOD_PCT}}% DoD night-time battery sizing, platform checks, and airship `v³` wind-drag curve. |
| [`matlab/generate_docs.m`](matlab/generate_docs.m) | Auto-renders `README.md` and `docs/*.md` from `docs/templates/*.tpl` using `outputs/metrics.json`. |
| [`matlab/run_all_analyses.m`](matlab/run_all_analyses.m) | Master script executing all 6 analysis phases, exporting tables & `metrics.json`, generating 7 figures (300 DPI), and rendering all Markdown docs. |
| [`outputs/results_summary.txt`](outputs/results_summary.txt) | Full verified numerical output log from the latest run. |
| [`outputs/metrics.json`](outputs/metrics.json) | Machine-readable snapshot of all calculated values and Markdown tables feeding `docs/`. |
| [`outputs/summary_tables.xlsx`](outputs/summary_tables.xlsx) | Exported summary tables (`Geometry`, `Alt_Positions`, `Alt_Freq_Mod`, `Alt_Power_Aperture`). |
| `outputs/figures/` | Generated 300 DPI PNG plots (`fig1`–`fig7`). |
| `docs/templates/` | Editable Markdown templates with placeholder tokens replaced from `metrics.json`. |
| [`docs/report_draft.md`](docs/report_draft.md) | Auto-generated 6–8 page technical report draft citing all live results and figures. |
| [`docs/presentation_plan_2_students.md`](docs/presentation_plan_2_students.md) | Auto-generated 18-slide, 20-minute presentation plan split evenly between 2 students. |
| [`docs/qa_and_defense_guide.md`](docs/qa_and_defense_guide.md) | Auto-generated proactive talking points, 25 likely instructor Q&As, and live MATLAB tweak cheat table. |

## Quick Start (MATLAB)

1. Open MATLAB and run from the `matlab/` folder:
   ```matlab
   cd matlab
   run_all_analyses
   ```
2. Close `outputs/summary_tables.xlsx` in Excel before running so MATLAB can overwrite it cleanly.
3. To explore design alternatives, edit any parameter inside [`matlab/params_config.m`](matlab/params_config.m) (save with `Ctrl+S`) and re-run `run_all_analyses`. All headers, tables, figures, **`metrics.json`**, **`README.md`**, and **`docs/*.md`** update automatically.
4. If you only edit prose inside `docs/templates/*.tpl`, run `generate_docs` to re-render the Markdown files without recomputing plots.

## Key Baseline Figures

| Operating Area & Rain-Layer Geometry | Coverage Boundaries (Geometric vs. Rain-Limited) |
|---|---|
| ![Muğla scenario geometry](outputs/figures/fig1_scenario_geometry_mugla.png) | ![Coverage boundaries](outputs/figures/fig7_coverage_boundaries.png) |

## Headline Results (Auto-Pulled from `outputs/metrics.json`)

- **Selected Architecture:** Sunglider-class fixed-wing HALE HAPS at `{{P1_ID}} = {{P1_XY}}` km (`{{H_HAPS_KM}} km` MSL) · **{{F_ACCESS_GHZ}} GHz FDMA** access (`{{BTOT_FDMA_MHZ}} MHz` total, Balanis `cos²(ζ)` patch `{{PATCH_HPBW_DEG}}°` HPBW) · **{{F1_GHZ}} GHz {{F1_MOD}}** feeder (`{{F1_ID}}`, `{{F1_BOCC_MHZ}} MHz` occupied, `{{A1_ID}}` dishes `{{F1_DTX_M}} m / {{F1_DRX_M}} m`).
- **UAV 1–{{NUM_UAVS}} Access Margins:** `{{UAV_MRG_MIN_DB}}–{{UAV_MRG_MAX_DB}} dB` clear sky (`{{SK_UAV4_MRG_CLR_DB}} dB` SK worst-case; calculated with zenith-dependent `G_t(ζ)` roll-off: `{{P1_UAV4_ROLLOFF_DB}} dB` at P1 vs. `{{P2_UAV4_ROLLOFF_DB}} dB` at P2).
- **Weakest-Link Comparison (`P1` vs. `P2`):** `{{P1_WEAKEST_MRG_DB}} dB` at `{{P1_ID}}` (feeder, `{{P1_SK_WEAKEST_MRG_DB}} dB` SK) vs. `{{P2_WEAKEST_MRG_DB}} dB` at `{{P2_ID}}` (UAV 4 patch roll-off, `{{P2_SK_UAV4_MRG_DB}} dB` SK).
- **HAPS → GS Feeder Margins (`{{F1_ID}}`):** `{{F1_MRG_CLR_DB}} dB` clear (`{{SK_GS_MRG_CLR_DB}} dB` SK) · `{{F1_MRG_R15_DB}} dB` @ 15 mm/h (`{{SK_GS_MRG_R15_DB}} dB` SK) · `{{F1_MRG_R50_P618_DB}} dB` @ 50 mm/h (`P.618-approx.`, `{{F1_MRG_R50_UNIF_DB}} dB` uniform).
- **HAPS Payload DC Draw:** `{{A1_BUS_DC_W}} W` (`{{A1_SG_UTIL_PCT}}%` of Sunglider `{{SG_AVAIL_W}} W`; non-PA loads assumed class-level estimates), `{{A1_NIGHT_NOM_KWH}} kWh` (`{{A1_BATT_KG}} kg`) payload-only night battery.
- **Usable 50 mm/h Storm Radius (`P.618-approx.`):** `{{R_LIM_F1_50_KM}} km` (`{{F1_ID}}`, {{F1_GHZ}} GHz) vs. `{{R_LIM_F3_50_KM}} km` (`{{F3_ID}}`, {{F3_GHZ}} GHz) — compared to `{{GEO_R_15_KM}} km` geometric `{{EL_TH1}}°` footprint.
