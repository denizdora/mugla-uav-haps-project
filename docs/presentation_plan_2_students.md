# 20-Minute Group Presentation Plan (2 Students)

> **Auto-generated document:** All calculated numbers below are pulled directly from [`outputs/metrics.json`](../outputs/metrics.json) by [`matlab/generate_docs.m`](../matlab/generate_docs.m). To update slide wording, edit [`docs/templates/presentation_plan_2_students.md.tpl`](templates/presentation_plan_2_students.md.tpl).

**Project:** Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)  
**Total Duration:** **20 minutes** (**10:00 per student** + Q&A buffer)  
**Slide Count:** **18 slides** (~1.1 min/slide average)  
**Rule Compliance:** *Each student explains their own technical contribution AND walks through **at least one complete worked calculation** (Student 1 presents **two**, Student 2 presents **two**).*

---

## Role Split Overview

| Student | Slides | Time | Core Ownership | Worked Calculations Presented |
|---|---:|---:|---|---|
| **Student 1** | 1–9 | 10:00 | Mission, Muğla geometry, station-keeping, UAV/HAPS platform selection, DC payload power & night battery | 1. **Flat vs. spherical slant range & propagation delay** (Slide 5)<br>2. **HAPS DC payload power & 12 h night-battery sizing** (Slide 9) |
| **Student 2** | 10–18 | 10:00 | ITU Region 1 / Türkiye regulations, FDMA vs. TDMA, RF link budgets, rain/position sweeps, ALL alternatives & coverage boundaries | 1. **Symbol rate, occupied BW & TDMA power penalty** (Slide 11)<br>2. **Complete HAPS→GS G/T, C/N₀, Eb/N₀ & rain margin** (Slide 13) |

---

## Slide-by-Slide Blueprint

### Part I — Student 1 (Slides 1–9, 10:00)

| # | Slide Title | Time | Visual / Figure | Key Talking Points |
|---:|---|---:|---|---|
| 1 | Title & Team Split | 0:35 | Clean cover slide | Introduce Project 1 (Muğla forest fire monitoring), 2-student role split, MATLAB simulation architecture (`params_config.m` → `run_all_analyses.m`). |
| 2 | Mission Scenario & Service Demand | 1:00 | System block diagram | 4 UAVs (5.00 Mbit/s net each = 20.00 Mbit/s net; +5% framing = **21.00 Mbit/s** info) → HAPS (20.0 km MSL) → Muğla Fire Mgmt Center (`h_GS = 0.660 km`). Explain why coverage-less forest needs HAPS. |
| 3 | Muğla Operating Area & Altitudes | 1:10 | **`fig1_scenario_geometry_mugla.png`** | Point out the 4 named UAVs (Ula, Gökova, Marmaris, Köyceğiz at 2.500 km MSL), P1/P2/P3 candidates, single MSL datum, and **rain-layer asymmetry** (`h_rain = 3.2 km`). |
| 4 | Station-Keeping Envelope | 0:55 | ITU-R F.2439-0 cylinder sketch | Explain `R_HAPS = 3.0 km`, `A = 19.5–20.5 km`. Worst-case P1 drift: UAV 4 `el` drops `30.80° → 27.68°` (still `≥ 25°`!) and margin `15.56 → 14.85 dB`; GS `el` drops `37.57° → 33.77°` (`3.92 dB` @50 mm/h). |
| 5 | **Worked Calc #1: Geometry & Delay** | 1:25 | Equation + summary table | Walk through UAV 4 (P1): flat `34.00 km` vs. spherical `34.05 km` (`-0.130%` error), `θ = 30.80°`, `ζ = 59.20°`. Compute total one-way delay: `0.1136 + 0.1055 = 0.2191 ms` (range `0.1195–0.2377 ms`). |
| 6 | UAV & HAPS Platform Selection | 1:15 | Week 4 comparison table | Compare Balloon (drifts—rejected) vs. Airship (high power, `v³` wind penalty) vs. Zephyr-class (100 W, tight) vs. **Sunglider-class (300 W, selected)**. Distinguish UAV/HALE/HAPS definitions! |
| 7 | Airship Wind Penalty & Hardware | 1:00 | **`fig2_haps_power_and_wind.png` (Right)** | Highlight `P ∝ v³`: doubling wind from 10→20 m/s jumps airship power **8× (1.5 kW → 12.0 kW)**. Briefly list UAV patch (`6.0 dBi`, 2.00 W) & HAPS/GS dishes (`0.15 m / 0.45 m`). Note Sunglider multi-kW propulsion power is outside payload scope. |
| 8 | HAPS Payload DC Power Comparison | 1:05 | **`fig2_haps_power_and_wind.png` (Left)** | Show stacked DC bars for **A1 (73.86 W)**, **A2 (81.82 W)**, **A3 (73.18 W)** against Zephyr (100 W), Loon (150 W), Sunglider (300 W). Note non-PA subsystem powers are assumed class-level estimates. |
| 9 | **Worked Calc #2: DC & Night Battery** | 1:15 | Step-by-step math card | Show A1 bottom-up sum (`1.00 + 12.0 + 25.0 + 15.0 + 12.0 = 65.00 W / 0.88 = 73.86 W` = **24.6%** of Sunglider 300 W). Compute 12 h **payload-only** night energy at 80% DoD: `1.108 kWh` (**4.43 kg** Li-ion). Hand off to Student 2! |

---

### Part II — Student 2 (Slides 10–18, 10:00)

| # | Slide Title | Time | Visual / Figure | Key Talking Points |
|---:|---|---:|---|---|
| 10 | ITU Region 1 & Türkiye Regulations | 1:00 | Band map / compliance table | **Critical note:** Türkiye is ITU **Region 1** → exclude 21.4–22 & 24.25–27.5 GHz! Justify **2.55 GHz** (WRC-23 HIBS / CEPT) and **31.15 GHz** (WRC-19 Res. 167; protect 31.3–31.8 GHz passive). Mention BTK/SHGM permits. |
| 11 | **Worked Calc #3: Access BW & FDMA/TDMA** | 1:25 | **`fig3_fdma_vs_tdma_and_spectrum.png`** | Compute `R_s = 5.25 / (0.75×2) = 3.500 Msym/s`, `B_occ = 3.500×1.25 = 4.375 MHz` → 4 × 5.0 MHz = **20.00 MHz**. Contrast with TDMA: **8.64 W peak (+6.35 dB)** & **52.85 μs** guard time → justify **FDMA**. |
| 12 | UAV → HAPS Access Link Budgets | 1:00 | Access summary table + **`fig4_uav_position_sweep.png`** | Present UAV 1–4 margins (**15.56–21.03 dB**). Point out warm-Earth ground-looking `T_a = 290.0 K` (`T_sys = 638.9 K`, `G/T = -16.05 dB/K`) and why 2.55 GHz ignores 50 mm/h rain (`-0.01 dB`). |
| 13 | **Worked Calc #4: Feeder G/T & Margin** | 1:30 | Line-by-line F1 budget table | Step through **HAPS→GS F1 (31.15 GHz, P1)**: `EIRP = -6.02 - 1.50 + 31.58 = 24.06 dBW`; `T_sys = 45.0 + 75.1 + 213.5 = 333.6 K` → `G/T = 16.24 dB/K` (clear). Highlight **no double-counting** of `L_feed` or `NF`! Result: **36.30 dB** clear / **22.55 dB** @15 mm/h. |
| 14 | Rain Attenuation & Sky-Noise Rise | 1:10 | **`fig5_rain_impact_comparison.png`** | Compare **P.618-approx.** vs **Uniform Layer** at 31.15 GHz: at 50 mm/h, `P.618-approx.` gives `28.00 dB` (`6.10 dB` margin) while uniform gives `39.19 dB` (`-5.09 dB`!). Note `r_0.01` caveat and `T_a` rising `45.0 → 264.7 K`. |
| 15 | All Alternatives: Positions (P1–P3) | 1:00 | **`fig6_alternative_designs_matrix.png` (A)** | Openly note **P2** wins pure RF margin (`12.11 dB` vs. P1's `6.10 dB`) — storm fallback — but fails `θ_min,access ≥ 25°` (`20.11°`, SK `18.46°`). **P1** passes (`30.80°`, SK `27.68°`); **P3** fails storm (`-3.60 dB`). |
| 16 | All Alternatives: Bands & Power/Dish | 1:10 | **`fig6_alternative_designs_matrix.png` (B & C)** | **F1–F4:** F2 halves BW (`8.75 MHz`); F3 fails storm (`-1.82 dB`); F4 is a **benchmark only** (Res. 221 = service link, not feeder; `0.60/1.20 m`). **A1–A3:** disclose non-iso-(EIRP+Gr) (`+3.57 / +2.04 dB`); keep **A1** (`1.50°` beam) vs. **A3** (`0.75°` fixed-site upgrade). |
| 17 | Coverage Boundary Analysis | 1:00 | **`fig7_coverage_boundaries.png`** | Prove the Week 4 takeaway: **geometric 15° radius = 70.50 km (15,614 km²)**, but usable **50 mm/h link radius is only 34.0 km (F1)** and **22.5 km (F3)**. |
| 18 | Conclusions & Live MATLAB Demo | 0:45 | Summary + key KPIs | Restate winning baseline (`P1 + Sunglider + 2.55 GHz FDMA + 31.15 GHz QPSK + A1`). Offer to live-tweak `params_config.m` during Q&A. |

---

## Transition Cue & Rehearsal Tips

* **Smooth Handoff (at 10:00, Slide 9 → 10):** Student 1 closes with: *"So with 73.86 W payload DC draw and a 4.43 kg night battery fitting easily inside a Sunglider-class HALE HAPS, I'll hand over to [Name] to cover the ITU regulations, link budgets, rain performance, and alternative design trade-offs."*
* **Backup Demo:** Have `matlab/params_config.m` open in MATLAB in case the instructor asks *"what happens if you double rain rate or swap to 16QAM?"* — changing one line and running `run_all_analyses` updates every table, figure, and Markdown document automatically.

---

## Q&A Prep Cheat Sheet (EE 563 Common Misconceptions)

1. **"Is every HALE aircraft a HAPS?"**  
   *No.* HALE describes altitude–endurance category; HAPS (ITU RR No. 1.66A) is a **radio station** on an airborne object at 20–50 km associated with a nominally fixed point relative to Earth. A fixed-wing HALE can serve as a HAPS carrier.
2. **"Why didn't you subtract `L_feed_dB` from received carrier `C`?"**  
   Because `T_sys = T_a + (L_feed - 1)T_phys + L_feed·T_e` already refers all receiver losses and noise back to the **antenna terminal**. Subtracting `L_feed` from `C` as well would double-count feeder loss! (Same rule for `NF` and `η_ap`.)
3. **"Why not use 21.4–22 GHz or 24.25–27.5 GHz?"**  
   Those WRC-19 HAPS bands apply **only to ITU Region 2 (Americas)**. Türkiye is in **Region 1**, so we use 31.0–31.3 GHz (Res. 167), 38.0–39.5 GHz, and HIBS sub-6 GHz bands.
4. **"Can a balloon or fixed-wing HAPS hover motionless?"**  
   *No.* Balloons drift with stratospheric winds (changing altitude only to pick favorable wind layers). Fixed-wing solar HALE aircraft must fly continuously in a bounded loiter circle (`R_HAPS = 3.0 km`) to generate aerodynamic lift.
5. **"Does a 70.50 km geometric radius guarantee service everywhere inside?"**  
   *No.* Geometry only checks line-of-sight above `θ_min`. Antenna beam pointing, thermal noise, atmospheric absorption, rain fade, and sky-noise rise cut the **50 mm/h usable radius** from **70.50 km down to 34.0 km (F1)** or **22.5 km (F3)**.
6. **"Does a 67-day Zephyr flight record prove commercial service availability?"**  
   *No.* Time aloft ≠ useful mission time ≠ service availability (which depends on payload power, ground support, airspace permissions, maintenance, and replacement cycles).
