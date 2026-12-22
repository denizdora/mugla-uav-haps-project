# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

EE 563 course project designing and analyzing a two-hop **UAV → HAPS → Ground Station (GS)** communication link over forested terrain around Muğla, Türkiye, using **base MATLAB only** (no external toolboxes required).

## Repository Structure

| Path | Description |
|---|---|
| [`matlab/params_config.m`](matlab/params_config.m) | Central configuration file holding all editable inputs (positions, altitudes, frequencies, rain rates, RF chain, and HAPS platform limits). |
| [`matlab/calc_geometry.m`](matlab/calc_geometry.m) | Flat- vs. spherical-Earth slant range, elevation/zenith angles, rain-layer path length, and propagation delay. |
| [`matlab/calc_link_budget.m`](matlab/calc_link_budget.m) | Antenna-terminal reference-plane RF link budget (ITU-R P.618 and uniform-layer rain models, zero double-counting) with self-consistency assertions. |
| [`matlab/calc_haps_power.m`](matlab/calc_haps_power.m) | Bottom-up HAPS payload DC power budget, 12 h / 80% DoD night-time battery sizing, platform checks, and airship `v³` wind-drag curve. |
| [`matlab/run_all_analyses.m`](matlab/run_all_analyses.m) | Master script executing all 6 analysis phases, exporting tables, and generating 7 figures (300 DPI). |
| [`outputs/results_summary.txt`](outputs/results_summary.txt) | Full verified numerical output log from the baseline run. |
| [`outputs/summary_tables.xlsx`](outputs/summary_tables.xlsx) | Exported summary tables (`Geometry`, `Alt_Positions`, `Alt_Freq_Mod`, `Alt_Power_Aperture`). |
| `outputs/figures/` | Generated 300 DPI PNG plots (`fig1`–`fig7`). |
| [`docs/report_draft.md`](docs/report_draft.md) | 6–8 page technical report draft citing all verified results and figures. |
| [`docs/presentation_plan_2_students.md`](docs/presentation_plan_2_students.md) | 18-slide, 20-minute presentation plan split evenly between 2 students. |
| [`docs/qa_and_defense_guide.md`](docs/qa_and_defense_guide.md) | Proactive talking points, 22 likely instructor Q&As, and live MATLAB tweak cheat table. |

## Quick Start (MATLAB)

1. Open MATLAB and navigate to the `matlab/` folder (or run from the repository root):
   ```matlab
   cd matlab
   run_all_analyses
   ```
2. Close `outputs/summary_tables.xlsx` in Excel before running so MATLAB can overwrite it cleanly.
3. To explore design alternatives, edit any parameter inside [`matlab/params_config.m`](matlab/params_config.m) (save with `Ctrl+S`) and re-run `run_all_analyses`. All headers, tables, axis limits, legends, and figures update dynamically.

## Key Baseline Figures

| Operating Area & Rain-Layer Geometry | Coverage Boundaries (Geometric vs. Rain-Limited) |
|---|---|
| ![Muğla scenario geometry](outputs/figures/fig1_scenario_geometry_mugla.png) | ![Coverage boundaries](outputs/figures/fig7_coverage_boundaries.png) |

## Headline Baseline Results

- **Selected Architecture:** Sunglider-class fixed-wing HALE HAPS at `P1 = [0, -25]` km (`20 km` MSL) · **2.55 GHz FDMA** access (`20.0 MHz` total) · **31.15 GHz QPSK** feeder (`F1`, `17.50 MHz` occupied, `A1` dishes `0.15 m / 0.45 m`).
- **UAV 1–4 Access Margins:** `15.56–21.03 dB` clear sky (vs. TDMA `+6.35 dB` peak-power penalty).
- **HAPS → GS Feeder Margins (`F1`):** `36.30 dB` clear · `22.55 dB` @ 15 mm/h · `6.10 dB` @ 50 mm/h (ITU-R P.618).
- **HAPS Payload DC Draw:** `73.86 W` (`24.6%` of Sunglider `300 W`), `1.108 kWh` (`4.43 kg`) payload night battery.
- **Usable 50 mm/h Storm Radius:** `34.0 km` (`F1`, 31.15 GHz) vs. `22.5 km` (`F3`, 38.50 GHz) — compared to `70.50 km` geometric `15°` footprint.
