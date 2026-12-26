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
| **Student 1** | 1–9 | 10:00 | Mission, Muğla geometry, station-keeping, UAV/HAPS platform selection, DC payload power & night battery | 1. **Flat vs. spherical slant range & propagation delay** (Slide 5)<br>2. **HAPS DC payload power & {{T_NIGHT_H}} h night-battery sizing** (Slide 9) |
| **Student 2** | 10–18 | 10:00 | ITU Region 1 / Türkiye regulations, FDMA vs. TDMA, RF link budgets, rain/position sweeps, ALL alternatives & coverage boundaries | 1. **Symbol rate, occupied BW & TDMA power penalty** (Slide 11)<br>2. **Complete HAPS→GS G/T, C/N₀, Eb/N₀ & rain margin** (Slide 13) |

---

## Slide-by-Slide Blueprint

### Part I — Student 1 (Slides 1–9, 10:00)

| # | Slide Title | Time | Visual / Figure | Key Talking Points |
|---:|---|---:|---|---|
| 1 | Title & Team Split | 0:35 | Clean cover slide | Introduce Project 1 (Muğla forest fire monitoring), 2-student role split, MATLAB simulation architecture (`params_config.m` → `run_all_analyses.m`). |
| 2 | Mission Scenario & Service Demand | 1:00 | System block diagram | {{NUM_UAVS}} UAVs ({{RB_NET_UAV_MBPS}} Mbit/s net each = {{RB_AGG_NET_MBPS}} Mbit/s net; +{{OVERHEAD_PCT}}% framing = **{{RB_AGG_INFO_MBPS}} Mbit/s** info) → HAPS ({{H_HAPS_KM}} km MSL) → Muğla Fire Mgmt Center (`h_GS = {{H_GS_KM}} km`). Explain why coverage-less forest needs HAPS. |
| 3 | Muğla Operating Area & Altitudes | 1:10 | **`fig1_scenario_geometry_mugla.png`** | Point out the {{NUM_UAVS}} named UAVs (Ula, Gökova, Marmaris, Köyceğiz at {{H_UAV_KM}} km MSL), {{P1_ID}}/{{P2_ID}}/{{P3_ID}} candidates, single MSL datum, and **rain-layer asymmetry** (`h_rain = {{H_RAIN_KM}} km`). |
| 4 | Station-Keeping Envelope | 0:55 | ITU-R F.2439-0 cylinder sketch | Explain `R_HAPS = {{R_HAPS_KM}} km`, `A = {{A_MIN_KM}}–{{A_MAX_KM}} km`. Worst-case {{P1_ID}} drift: UAV 4 `ζ` grows `{{P1_UAV4_ZEN_DEG}}° → {{SK_UAV4_ZEN_MAX_DEG}}°` (`{{UAV4_MRG_CLR_DB}} → {{SK_UAV4_MRG_CLR_DB}} dB`); GS `{{P1_GS_EL_DEG}}° → {{SK_GS_EL_MIN_DEG}}°` (`{{SK_GS_MRG_R50_DB}} dB` @50 mm/h). Compare {{P2_ID}} UAV 4 SK (`{{P2_SK_UAV4_MRG_DB}} dB`!). |
| 5 | **Worked Calc #1: Geometry & Delay** | 1:25 | Equation + summary table | Walk through UAV 4 ({{P1_ID}}): flat `{{P1_UAV4_D_FLAT_KM}} km` vs. spherical `{{P1_UAV4_D_SPH_KM}} km` (`{{P1_UAV4_FLAT_ERR_PCT}}%` error), `θ = {{P1_UAV4_EL_DEG}}°`, `ζ = {{P1_UAV4_ZEN_DEG}}°`. Compute total one-way delay: `{{P1_UAV4_TAU_MS}} + {{P1_GS_TAU_MS}} = {{TAU_P1_UAV4_MS}} ms` (range `{{TAU_MIN_MS}}–{{TAU_MAX_MS}} ms`). |
| 6 | UAV & HAPS Platform Selection | 1:15 | Week 4 comparison table | Compare Balloon (drifts—rejected) vs. Airship (high power, `v³` wind penalty) vs. Zephyr-class ({{ZEPHYR_AVAIL_W}} W, tight) vs. **Sunglider-class ({{SG_AVAIL_W}} W, selected)**. Distinguish UAV/HALE/HAPS definitions! |
| 7 | Airship Wind Penalty & Hardware | 1:00 | **`fig2_haps_power_and_wind.png` (Right)** | Highlight `P ∝ v³`: doubling wind from 10→20 m/s jumps airship power **8× ({{AIRSHIP_10_KW}} kW → {{AIRSHIP_20_KW}} kW)**. Briefly list UAV patch (`{{UAV_GT_DBI}} dBi`, {{PT_UAV_W}} W) & HAPS/GS dishes (`{{F1_DTX_M}} m / {{F1_DRX_M}} m`). Note Sunglider multi-kW propulsion power is outside payload scope. |
| 8 | HAPS Payload DC Power Comparison | 1:05 | **`fig2_haps_power_and_wind.png` (Left)** | Show stacked DC bars for **{{A1_ID}} ({{A1_BUS_DC_W}} W)**, **{{A2_ID}} ({{A2_BUS_DC_W}} W)**, **{{A3_ID}} ({{A3_BUS_DC_W}} W)** against Zephyr ({{ZEPHYR_AVAIL_W}} W), Loon ({{LOON_AVAIL_W}} W), Sunglider ({{SG_AVAIL_W}} W). Note non-PA subsystem powers are assumed class-level estimates. |
| 9 | **Worked Calc #2: DC & Night Battery** | 1:15 | Step-by-step math card | Show {{A1_ID}} bottom-up sum (`{{A1_PA_DC_W}} + {{RX_FE_W}} + {{BB_MUX_W}} + {{GIMBAL_W}} + {{THERMAL_W}} = {{A1_SUB_W}} W / {{DCDC_FRAC}} = {{A1_BUS_DC_W}} W` = **{{A1_SG_UTIL_PCT}}%** of Sunglider {{SG_AVAIL_W}} W). Compute {{T_NIGHT_H}} h **payload-only** night energy at {{DOD_PCT}}% DoD: `{{A1_NIGHT_NOM_KWH}} kWh` (**{{A1_BATT_KG}} kg** Li-ion). Hand off to Student 2! |

---

### Part II — Student 2 (Slides 10–18, 10:00)

| # | Slide Title | Time | Visual / Figure | Key Talking Points |
|---:|---|---:|---|---|
| 10 | ITU Region 1 & Türkiye Regulations | 1:00 | Band map / compliance table | **Critical note:** Türkiye is ITU **Region 1** → exclude 21.4–22 & 24.25–27.5 GHz! Justify **{{F_ACCESS_GHZ}} GHz** (WRC-23 HIBS / CEPT) and **{{F1_GHZ}} GHz** (WRC-19 Res. 167; protect 31.3–31.8 GHz passive). Mention BTK/SHGM permits. |
| 11 | **Worked Calc #3: Access BW & FDMA/TDMA** | 1:25 | **`fig3_fdma_vs_tdma_and_spectrum.png`** | Compute `R_s = {{RB_INFO_UAV_MBPS}} / ({{ACCESS_RC}}×{{ACCESS_BPSYM}}) = {{RS_FDMA_MSPS}} Msym/s`, `B_occ = {{RS_FDMA_MSPS}}×{{RRC_MULT}} = {{BOCC_FDMA_MHZ}} MHz` → {{NUM_UAVS}} × {{CH_FDMA_MHZ}} MHz = **{{BTOT_FDMA_MHZ}} MHz**. Contrast with TDMA: **{{PT_TDMA_W}} W peak (+{{TDMA_PEN_DB}} dB)** & **{{DT_DIFF_US}} μs** guard time → justify **FDMA**. |
| 12 | UAV → HAPS Access Link Budgets | 1:00 | Access summary table + **`fig4_uav_position_sweep.png`** | Present UAV 1–{{NUM_UAVS}} margins (**{{UAV_MRG_MIN_DB}}–{{UAV_MRG_MAX_DB}} dB**). Point out warm-Earth ground-looking `T_a = {{HAPS_TA_K}} K` (`T_sys = {{HAPS_TSYS_K}} K`, `G/T = {{HAPS_GOT_DB_K}} dB/K`) and why {{F_ACCESS_GHZ}} GHz ignores 50 mm/h rain (`-{{UAV4_RAIN_DROP_DB}} dB`). |
| 13 | **Worked Calc #4: Feeder G/T & Margin** | 1:30 | Line-by-line {{F1_ID}} budget table | Step through **HAPS→GS {{F1_ID}} ({{F1_GHZ}} GHz, {{P1_ID}})**: `EIRP = {{F1_PT_DBW}} - {{F1_LTX_DB}} + {{F1_GT_DBI}} = {{F1_EIRP_DBW}} dBW`; `T_sys = {{F1_TA_CLR_K}} + {{F1_FEED_NOISE_K}} + {{F1_RX_NOISE_REF_K}} = {{F1_TSYS_CLR_K}} K` → `G/T = {{F1_GOT_CLR_DB_K}} dB/K` (clear). Highlight **no double-counting** of `L_feed` or `NF`! Result: **{{F1_MRG_CLR_DB}} dB** clear / **{{F1_MRG_R15_DB}} dB** @15 mm/h. |
| 14 | Rain Attenuation & Sky-Noise Rise | 1:10 | **`fig5_rain_impact_comparison.png`** | Compare **P.618-approx.** vs **Uniform Layer** at {{F1_GHZ}} GHz: at 50 mm/h, `P.618-approx.` gives `{{F1_AR_R50_P618_DB}} dB` (`{{F1_MRG_R50_P618_DB}} dB` margin) while uniform gives `{{F1_AR_R50_UNIF_DB}} dB` (`{{F1_MRG_R50_UNIF_DB}} dB`!). Note `r_0.01` caveat and `T_a` rising `{{F1_TA_CLR_K}} → {{F1_TA_R50_K}} K`. |
| 15 | All Alternatives: Positions ({{P1_ID}}–{{P3_ID}}) | 1:00 | **`fig6_alternative_designs_matrix.png` (A)** | Show `cos²(ζ)` patch physics deciding **{{P1_ID}}** over **{{P2_ID}}**: at {{P2_ID}}, UAV 4 `ζ = {{P2_UAV4_ZEN_DEG}}°` suffers `{{P2_UAV4_ROLLOFF_DB}} dB` roll-off → **`{{P2_UAV4_MRG_DB}} dB`** (`{{P2_SK_UAV4_MRG_DB}} dB` SK) vs. {{P1_ID}} weakest **`{{P1_WEAKEST_MRG_DB}} dB`** (`{{P1_SK_WEAKEST_MRG_DB}} dB` SK). **{{P3_ID}}** fails storm (`{{P3_GS_MRG50_DB}} dB`). |
| 16 | All Alternatives: Bands & Power/Dish | 1:10 | **`fig6_alternative_designs_matrix.png` (B & C)** | **{{F1_ID}}–{{F4_ID}}:** {{F2_ID}} halves BW (`{{F2_BOCC_MHZ}} MHz`); {{F3_ID}} fails storm (`{{F3_MRG50_DB}} dB`); {{F4_ID}} is a **benchmark only** (Res. 221 = service link, not feeder; `{{F4_DTX_M}}/{{F4_DRX_M}} m`). **{{A1_ID}}–{{A3_ID}}:** disclose non-iso-(EIRP+Gr) (`{{A2_NET_DELTA_DB}} / {{A3_NET_DELTA_DB}} dB`); keep **{{A1_ID}}** (`{{A1_GS_HPBW_DEG}}°` beam) vs. **{{A3_ID}}** (`{{A3_GS_HPBW_DEG}}°` fixed-site upgrade). |
| 17 | Coverage Boundary Analysis | 1:00 | **`fig7_coverage_boundaries.png`** | Prove the Week 4 takeaway: **geometric {{EL_TH1}}° radius = {{GEO_R_15_KM}} km ({{GEO_A_15_KM2}} km²)**, but usable **50 mm/h link radius is only {{R_LIM_F1_50_KM}} km ({{F1_ID}})** and **{{R_LIM_F3_50_KM}} km ({{F3_ID}})**. |
| 18 | Conclusions & Live MATLAB Demo | 0:45 | Summary + key KPIs | Restate winning baseline (`{{P1_ID}} + Sunglider + {{F_ACCESS_GHZ}} GHz FDMA + {{F1_GHZ}} GHz {{F1_MOD}} + {{A1_ID}}`). Offer to live-tweak `params_config.m` during Q&A. |

---

## Transition Cue & Rehearsal Tips

* **Smooth Handoff (at 10:00, Slide 9 → 10):** Student 1 closes with: *"So with {{A1_BUS_DC_W}} W payload DC draw and a {{A1_BATT_KG}} kg night battery fitting easily inside a Sunglider-class HALE HAPS, I'll hand over to [Name] to cover the ITU regulations, link budgets, rain performance, and alternative design trade-offs."*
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
   *No.* Balloons drift with stratospheric winds (changing altitude only to pick favorable wind layers). Fixed-wing solar HALE aircraft must fly continuously in a bounded loiter circle (`R_HAPS = {{R_HAPS_KM}} km`) to generate aerodynamic lift.
5. **"Does a {{GEO_R_15_KM}} km geometric radius guarantee service everywhere inside?"**  
   *No.* Geometry only checks line-of-sight above `θ_min`. Antenna beam pointing, thermal noise, atmospheric absorption, rain fade, and sky-noise rise cut the **50 mm/h usable radius** from **{{GEO_R_15_KM}} km down to {{R_LIM_F1_50_KM}} km ({{F1_ID}})** or **{{R_LIM_F3_50_KM}} km ({{F3_ID}})**.
6. **"Does a 67-day Zephyr flight record prove commercial service availability?"**  
   *No.* Time aloft ≠ useful mission time ≠ service availability (which depends on payload power, ground support, airspace permissions, maintenance, and replacement cycles).
