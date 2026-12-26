# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

EE 563 course project designing and analyzing a two-hop **UAV → HAPS → Ground Station (GS)** communication link over forested terrain around Muğla, Türkiye, using **base MATLAB only** (no external toolboxes required).

## Repository Structure

| Path | Description |
|---|---|
| [`matlab/params_config.m`](matlab/params_config.m) | Central configuration file holding all editable inputs (positions, altitudes, frequencies, rain rates, RF chain, and HAPS platform limits). |
| [`matlab/calc_geometry.m`](matlab/calc_geometry.m) | Flat- vs. spherical-Earth slant range, elevation/zenith angles, rain-layer path length, and propagation delay. |
| [`matlab/calc_link_budget.m`](matlab/calc_link_budget.m) | Antenna-terminal reference-plane RF link budget (`P.618-approx.` and uniform-layer rain models, zero double-counting) with self-consistency assertions. |
| [`matlab/calc_haps_power.m`](matlab/calc_haps_power.m) | Bottom-up HAPS payload DC power budget, 12 h / 80% DoD night-time battery sizing, platform checks, and airship `v³` wind-drag curve. |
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

- **Selected Architecture:** Sunglider-class fixed-wing HALE HAPS at `P1 = [0, -25]` km (`20.0 km` MSL) · **2.55 GHz FDMA** access (`20.00 MHz` total, Balanis `cos²(ζ)` patch `90°` HPBW) · **31.15 GHz QPSK** feeder (`F1`, `17.50 MHz` occupied, `A1` dishes `0.15 m / 0.45 m`).
- **UAV 1–4 Access Margins:** `9.74–20.69 dB` clear sky (`8.30 dB` SK worst-case; calculated with zenith-dependent `G_t(ζ)` roll-off: `-5.81 dB` at P1 vs. `-9.27 dB` at P2).
- **Weakest-Link Comparison (`P1` vs. `P2`):** `6.10 dB` at `P1` (feeder, `3.92 dB` SK) vs. `2.84 dB` at `P2` (UAV 4 patch roll-off, `1.67 dB` SK).
- **HAPS → GS Feeder Margins (`F1`):** `36.30 dB` clear (`35.54 dB` SK) · `22.55 dB` @ 15 mm/h (`21.13 dB` SK) · `6.10 dB` @ 50 mm/h (`P.618-approx.`, `-5.09 dB` uniform).
- **HAPS Payload DC Draw:** `73.86 W` (`24.6%` of Sunglider `300 W`; non-PA loads assumed class-level estimates), `1.108 kWh` (`4.43 kg`) payload-only night battery.
- **Usable 50 mm/h Storm Radius (`P.618-approx.`):** `34.0 km` (`F1`, 31.15 GHz) vs. `22.5 km` (`F3`, 38.50 GHz) — compared to `70.50 km` geometric `15°` footprint.
