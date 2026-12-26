# Presentation Defense & Instructor Q&A Guide

> **Auto-generated document:** All numbers and tables below are pulled directly from [`outputs/metrics.json`](../outputs/metrics.json) by [`matlab/generate_docs.m`](../matlab/generate_docs.m). To update wording, edit [`docs/templates/qa_and_defense_guide.md.tpl`](templates/qa_and_defense_guide.md.tpl).

**Project:** Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)  
**Companion Docs:** [report_draft.md](../docs/report_draft.md) · [presentation_plan_2_students.md](../docs/presentation_plan_2_students.md)  
**Source of Truth:** [results_summary.txt](../outputs/results_summary.txt) · [metrics.json](../outputs/metrics.json) · [params_config.m](../matlab/params_config.m)

---

## 1. Eight Proactive "Standout Points" to Drop During the Talk

Mentioning these briefly *before* the instructor asks shows deep systems-engineering judgment and pre-empts the hardest defense questions.

1. **Why `{{P1_ID}}` Beats `{{P2_ID}}` (Modeled `cos²(ζ)` Patch Pattern, Not Terrain):**  
   UAVs at `{{H_UAV_KM}} km` MSL already clear Muğla's 1–1.5 km ridges, so upward UAV→HAPS rays are **not** terrain-blocked. The real bottleneck is the Balanis `cos²(ζ)` upward patch (`HPBW = {{PATCH_HPBW_DEG}}°`): at `{{P2_ID}}`, UAV 4 (`ζ = {{P2_UAV4_ZEN_DEG}}°`) suffers **`{{P2_UAV4_ROLLOFF_DB}} dB`** roll-off, dropping to **`{{P2_UAV4_MRG_DB}} dB`** (`{{P2_SK_UAV4_MRG_DB}} dB` SK). `{{P1_ID}}` keeps weakest-link margin at **`{{P1_WEAKEST_MRG_DB}} dB`** (`{{P1_SK_WEAKEST_MRG_DB}} dB` SK).
2. **Flat-Earth Error Sign Flip (Fixed `x` vs. Fixed `θ`):**  
   Point out on Slide 5 that our flat-Earth range *underestimates* spherical range (`{{P1_UAV4_FLAT_ERR_PCT}}%` for UAV 4 at `{{P1_ID}}`), whereas the course slides showed an *overestimate* (`+0.5%` at `θ = 30°`). Explain why: holding **horizontal arc `x` fixed** pulls the curved Earth surface *down* (increasing slant range), while holding **elevation angle `θ` fixed** lets the curved Earth drop away so the ray reaches altitude sooner.
3. **ITU Region 1 Regulatory Trap:**  
   Highlight on Slide 10 that Türkiye is in **ITU Region 1**, so the WRC-19 **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands (Region 2 Americas only) are **excluded**. Emphasize Res. 167 passive-service protection in **31.3–31.8 GHz** and national **BTK/SHGM** authorization.
4. **Zero Double-Counting Reference-Plane Discipline:**  
   State explicitly on Slide 13 that our MATLAB code (`calc_link_budget.m`) enforces strict reference-plane assertions (`< 10⁻⁶ dB`): `L_feed` and `NF` are referred into `T_sys` and **never** subtracted again from `C`; aperture efficiency `η_ap` is counted once; link margin is kept strictly separate from `L_path`.
5. **Ground-Looking vs. Sky-Looking Antenna Noise:**  
   Contrast the HAPS access receiver (sees warm Earth, `T_a = {{HAPS_TA_K}} K`, `T_sys = {{HAPS_TSYS_K}} K`, `G/T = {{HAPS_GOT_DB_K}} dB/K`) against the sky-looking Muğla GS dish (`T_a` jumps `{{F1_TA_CLR_K}} K → {{F1_TA_R15_K}} K` at 15 mm/h and `{{F1_TA_R50_K}} K` at 50 mm/h, adding an extra **`{{F1_GOT_RAIN_PEN_15_DB}} dB` `G/T` penalty** at 15 mm/h on top of rain attenuation).
6. **Why `{{A1_PT_W}} W` RF Feeder Power Works at {{H_HAPS_KM}} km:**  
   Pre-empt skepticism on Slide 9 by noting a {{H_HAPS_KM}} km HAPS has ~**61 dB lower FSPL** than a 36,000 km GEO satellite (`{{P1_GS_D_SPH_KM}} km` vs. `~36,000 km`), so `{{A1_PT_W}} W` with compact `{{F1_DTX_M}} m / {{F1_DRX_M}} m` dishes still delivers `+{{F1_MRG_CLR_DB}} dB` clear-sky margin. Consequently, payload DC draw (`{{A1_BUS_DC_W}} W`) is dominated by **baseband, gimbal, Rx front-end, and thermal control**, not the PA (`{{A1_PA_DC_W}} W` DC).
7. **Payload-Only Night Sizing & Assumed Loads:**  
   Note on Slide 8 that Muğla's summer fire-season nights are ~**9.5–10 hours**, so our **{{T_NIGHT_H}}-hour** *payload-only* night-battery sizing (`{{A1_NIGHT_NOM_KWH}} kWh` / `{{A1_BATT_KG}} kg`) builds in seasonal reserve. Non-PA subsystem powers (`12, 25, 15, 12 W`) are **assumed class-level estimates**, and multi-kW 78 m / 10-motor Sunglider propulsion power is intentionally left out of the comm-payload budget.
8. **Geometry ≠ Guaranteed Service Coverage:**  
   Close Slide 17 with the headline contrast from [fig7_coverage_boundaries.png](../outputs/figures/fig7_coverage_boundaries.png): the `θ_min = {{EL_TH1}}°` geometric radius is **{{GEO_R_15_KM}} km** (`{{GEO_A_15_KM2}} km²`), while the **50 mm/h usable link radius** shrinks to **{{R_LIM_F1_50_KM}} km ({{F1_ID}}, {{F1_GHZ}} GHz)** and **{{R_LIM_F3_50_KM}} km ({{F3_ID}}, {{F3_GHZ}} GHz)**.

---

## 2. Likely Instructor Questions & Model Answers (25 Q&As)

### A. Geometry & Placement (Student 1)

**Q1. Why keep `{{P1_ID}}` over `{{P2_ID}}`? Isn't the UAV above Muğla's mountains?**  
*Model Answer:* Yes—at `{{H_UAV_KM}} km` MSL, the UAVs already clear the ~1–1.5 km coastal ridges, so upward UAV→HAPS rays are **not** terrain-blocked even at `{{P2_ID}}`'s `20.1°` elevation. What actually favors `{{P1_ID}}` is the **modeled Balanis `cos²(ζ)` upward patch pattern** (`HPBW = {{PATCH_HPBW_DEG}}°`, `G₀ = {{UAV_GT_DBI}} dBi`): at `{{P2_ID}}`, UAV 4 views the HAPS at `ζ = {{P2_UAV4_ZEN_DEG}}°`, losing **`{{P2_UAV4_ROLLOFF_DB}} dB`** (`G_t = {{P2_UAV4_GT_DBI}} dBi`), so margin falls to **`{{P2_UAV4_MRG_DB}} dB`** (`{{P2_SK_UAV4_MRG_DB}} dB` at SK edge—barely leaving room for banking). At `{{P1_ID}}`, UAV 4 (`ζ = {{P1_UAV4_ZEN_DEG}}°`) stays at `{{UAV4_MRG_CLR_DB}} dB`, so `{{P1_ID}}` wins on weakest-link margin (`{{P1_WEAKEST_MRG_DB}} dB` vs. `{{P2_WEAKEST_MRG_DB}} dB` nom; `{{P1_SK_WEAKEST_MRG_DB}}` vs. `{{P2_SK_UAV4_MRG_DB}} dB` SK).

**Q2. Why is your flat-Earth error negative (`{{P1_UAV4_FLAT_ERR_PCT}}%`), when the lecture slides showed a positive overestimate (`+0.5%`)?**  
*Model Answer:* It depends on what is held fixed. The slides held **elevation angle `θ`** fixed (e.g., `30°`), where flat Earth ignores the Earth curving away and **overestimates** slant range (`+0.465%` at 20 km). Our `calc_geometry.m` holds **horizontal ground arc `x`** fixed, where Earth curvature drops the lower terminal relative to the HAPS tangent plane, slightly increasing true slant range—so flat Earth **underestimates** it (`{{P1_UAV4_FLAT_ERR_PCT}}%` for UAV 4 at `{{P1_ID}}`, `{{P2_UAV4_FLAT_ERR_PCT}}%` at `{{P2_ID}}`).

**Q3. Why is using MSL everywhere so important here?**  
*Model Answer:* Muğla GS sits at `{{H_GS_KM}} km` MSL, the UAVs fly at `{{H_UAV_KM}} km` MSL, the rain height is `{{H_RAIN_KM}} km` MSL, and the HAPS is at `{{H_HAPS_KM}} km` MSL. Mixing AGL and MSL would distort both vertical separation `Δh` and rain-layer thickness `L_rain`—especially critical for the UAVs, which only sit `{{DH_RAIN_UAV_KM}} km` below `h_rain`.

**Q4. How much does the ITU-R F.2439-0 station-keeping cylinder change your worst-case geometry and margins?**  
*Model Answer:* With `R_HAPS = {{R_HAPS_KM}} km` and `A = {{A_MIN_KM}}–{{A_MAX_KM}} km` around `{{P1_ID}}`:
* UAV 4 range grows `{{P1_UAV4_D_SPH_KM}} → {{SK_UAV4_D_MAX_KM}} km`, elevation drops `{{P1_UAV4_EL_DEG}}° → {{SK_UAV4_EL_MIN_DEG}}°`, and clear margin drops `{{UAV4_MRG_CLR_DB}} → {{SK_UAV4_MRG_CLR_DB}} dB`.
* Muğla GS range grows `{{P1_GS_D_SPH_KM}} → {{SK_GS_D_MAX_KM}} km`, elevation drops `{{P1_GS_EL_DEG}}° → {{SK_GS_EL_MIN_DEG}}°`; feeder margin moves `{{F1_MRG_CLR_DB}} → {{SK_GS_MRG_CLR_DB}} dB` (clear), `{{F1_MRG_R15_DB}} → {{SK_GS_MRG_R15_DB}} dB` (15 mm/h), and `{{F1_MRG_R50_P618_DB}} → {{SK_GS_MRG_R50_DB}} dB` (50 mm/h `P.618-approx.`).

---

### B. Platform Selection, DC Power & Energy (Student 1)

**Q5. Why not use a stratospheric balloon or airship instead of a fixed-wing HALE?**  
*Model Answer:* A **Loon-class balloon** (`~{{LOON_AVAIL_W}} W` payload, passive buoyancy) cannot guarantee fixed station-keeping over Muğla without a fleet drifting in/out of favorable wind layers. A **Stratobus-class airship** (`~{{STRATOBUS_AVAIL_W}} W` payload) has ample power and tight station-keeping, but requires far more propulsive power against wind and remains a design concept rather than an operationally proven service platform. A **Sunglider-class fixed-wing HALE** (`~{{SG_AVAIL_W}} W` payload, bounded `{{R_HAPS_KM}} km` loiter) meets our `{{A1_BUS_DC_W}} W` draw at **{{A1_SG_UTIL_PCT}}% utilization** with multi-week stratospheric flight heritage.

**Q6. Explain the airship wind penalty shown in Figure 2.**  
*Model Answer:* Under an idealized drag model, aerodynamic drag scales with airspeed squared ($F_D \propto v^2$), so propulsive power scales with **airspeed cubed** ($P = F_D v \propto v^3$). Doubling stratospheric wind from `10 m/s` to `20 m/s` multiplies required station-keeping power by **8×**—from **{{AIRSHIP_10_KW}} kW to {{AIRSHIP_20_KW}} kW** (and `3.4×` or `{{AIRSHIP_15_KW}} kW` at `15 m/s`). Remember Week 4's caution: *design concept ≠ verified service availability*.

**Q7. Zephyr flew 67 days—why didn't you pick Zephyr-class as your primary baseline?**  
*Model Answer:* First, **a flight record is not a service-level guarantee** (time aloft ≠ useful mission time with full payload ≠ commercial availability). Second, our Zephyr-class budget (`{{ZEPHYR_AVAIL_W}} W`) runs at **{{A1_ZEPHYR_UTIL_PCT}}% utilization** under `{{A1_ID}}` (`{{A2_ZEPHYR_UTIL_PCT}}%` under `{{A2_ID}}`), leaving tight margin for payload growth, aging, or winter heating. **Sunglider-class (`{{SG_AVAIL_W}} W`)** gives comfortable growth headroom (`{{A1_SG_UTIL_PCT}}%` utilization).

**Q8. Why does increasing feeder RF power in `{{A2_ID}}` ({{A2_PT_W}} W vs. {{A1_PT_W}} W in `{{A1_ID}}`) only increase total payload DC by {{A2_MINUS_A1_DC_W}} W?**  
*Model Answer:* Because `{{A1_PT_W}} W` RF at `η_PA = {{PA_EFF_PCT}}%` (post output back-off) draws only `{{A1_PA_DC_W}} W` DC, while `{{A2_PT_W}} W` draws `{{A2_PA_DC_W}} W` DC. Divided by the `{{DCDC_EFF_PCT}}%` DC-DC converter efficiency, total bus power rises by **`{{A2_MINUS_A1_DC_W}} W`** (**`{{A1_BUS_DC_W}} W → {{A2_BUS_DC_W}} W`**). The dominant DC loads are baseband/mux (`{{BB_MUX_W}} W`), gimbal (`{{GIMBAL_W}} W`), Rx front-end (`{{RX_FE_W}} W`), and thermal control (`{{THERMAL_W}} W`).

**Q9. What about winter nights, battery aging, or total aircraft propulsion power?**  
*Model Answer:* At Muğla's latitude (`{{GS_LAT_DEG}}° N`), summer fire-season nights are ~9.5–10 h, while winter nights can reach ~14.5 h. Using `{{T_NIGHT_H}} h` at `{{DOD_PCT}}%` usable DoD gives `{{A1_NIGHT_NOM_KWH}} kWh` (**{{A1_BATT_KG}} kg**) for the **communication payload only** (non-PA subsystem loads are assumed class-level estimates). Total aircraft battery mass for a 78 m, 10-motor Sunglider-class HALE depends on multi-kW proprietary propulsion power and is outside our payload budget. End-of-life fade requires an extra ~15–20% cell reserve.

---

### C. Frequency Regulations & Multiple Access (Student 2)

**Q10. Why didn't you use 24 GHz or 26 GHz for the HAPS feeder link?**  
*Model Answer:* Under WRC-19, the **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands are allocated **only in ITU Region 2 (Americas)**. Türkiye is in **ITU Region 1**, so using them is non-compliant. We selected **{{F1_GHZ}} GHz** (worldwide HAPS FS band **31.0–31.3 GHz**, WRC-19 **Res. 167**) while protecting passive Earth-exploration services in adjacent **31.3–31.8 GHz**.

**Q11. Can this system operate license-exempt in Türkiye (e.g., 2.4 / 5.8 GHz)?**  
*Model Answer:* No—license-exempt short-range device rules (Official Gazette 30608) cap transmit power and do not protect high-altitude wide-area operations from interference. Operational UAV/HAPS links require **BTK frequency assignment** under Electronic Communications Law No. 5809 (and SHGM SHT-İHA compliance for UAVs, including separate C2 in 5030–5091 MHz or licensed bands and VHF/UHF radio inside a CTR).

**Q12. Why did you choose FDMA over TDMA for the {{NUM_UAVS}}-UAV uplink?**  
*Model Answer:* Although TDMA uses slightly less RF bandwidth (`{{BOCC_TDMA_MHZ}} MHz` shared at {{TDMA_OH_PCT}}% overhead vs. `{{BTOT_FDMA_MHZ}} MHz` allocated for {{NUM_UAVS}}×{{CH_FDMA_MHZ}} MHz FDMA), TDMA forces every small UAV to transmit **higher peak power**—**`{{PT_TDMA_W}} W` ({{PT_TDMA_DBM}} dBm) vs. `{{PT_UAV_W}} W` ({{PT_UAV_DBM}} dBm)**, a **`+{{TDMA_PEN_DB}} dB` peak-power penalty**—to keep identical $E_b/N_0$. TDMA also requires dynamic ranging and at least **`{{DT_DIFF_US}} μs`** differential propagation guard time across moving UAVs. FDMA keeps small-UAV PAs cooler, cheaper, and simpler.

**Q13. Is the HAPS a transparent (bent-pipe) relay or regenerative (decode-and-forward)?**  
*Model Answer:* **Regenerative (decode-and-forward).** Our payload budget explicitly allocates `{{BB_MUX_W}} W` for baseband demodulation, {{NUM_UAVS}}-stream aggregation/multiplexing, FEC re-encoding, and feeder modulation. This avoids relaying S-band thermal noise and inter-UAV interference onto the {{F1_GHZ}} GHz feeder link, letting us optimize each hop's modulation, FEC, and bandwidth independently.

---

### D. RF Link Budgets & Reference Planes (Student 2)

**Q14. Why didn't you subtract `L_feed_dB` from the received carrier power `C`?**  
*Model Answer:* Because our receiver noise temperature equation,
$$T_{\text{sys}} = T_{a,\text{eff}} + (L_{\text{feed}} - 1)T_{\text{phys}} + L_{\text{feed}} T_e$$
already refers all receiver losses and noise **back to the antenna terminal**. Therefore, both `C` and `N` must be evaluated at that same antenna-terminal plane (`C = EIRP + G_r - L_path`). Subtracting `L_feed` from `C` as well would **double-count** feeder loss!

**Q15. Why isn't receiver Noise Figure (`NF`) added to `k · T_sys · B`?**  
*Model Answer:* Because `NF` is already converted into equivalent receiver noise temperature `T_e = 290(10^(NF/10) - 1)` inside `T_sys`. Adding `NF` again to `k · T_sys · B` would double-count receiver noise (directly violating the course calculation checklist!).

**Q16. Clarify the difference between `R_b,net`, `R_b,info`, `R_s`, `B_n`, and `B_occ` in your budget.**  
*Model Answer:*
* `R_b,net`: raw mission imagery (`{{RB_NET_UAV_MBPS}} Mbit/s` per UAV, `{{RB_AGG_NET_MBPS}} Mbit/s` aggregate).
* `R_b,info`: after +{{OVERHEAD_PCT}}% framing/packet overhead entering FEC (`{{RB_INFO_UAV_MBPS}}` / `{{RB_AGG_INFO_MBPS}} Mbit/s`).
* `R_s`: symbol rate after FEC (`R_c = {{ACCESS_RC}}`) and {{ACCESS_MOD}} (`{{ACCESS_BPSYM}} bits/sym`) → **`{{RS_FDMA_MSPS}} Msym/s` per UAV**, **`{{F1_RS_MSPS}} Msym/s` feeder** (or `{{F2_RS_MSPS}} Msym/s` for {{F2_MOD}}).
* `B_n`: matched-filter equivalent noise bandwidth (`B_n = R_s`), used in `N = k·T_sys·B_n`.
* `B_occ`: occupied RF bandwidth after RRC shaping (`α = {{ACCESS_ALPHA}}`): `B_occ = R_s(1 + α)` → **`{{BOCC_FDMA_MHZ}} MHz`/UAV** (placed in `{{CH_FDMA_MHZ}} MHz` channels), **`{{F1_BOCC_MHZ}} MHz` feeder**.

**Q17. Why does the HAPS receiver have negative `G/T` (`{{HAPS_GOT_DB_K}} dB/K`) while the GS has `+{{F1_GOT_CLR_DB_K}} dB/K`?**  
*Model Answer:* Two physical reasons: (1) the HAPS uses a wide-beam access antenna (`G_r = {{HAPS_GR_DBI}} dBi`) vs. the GS's high-gain {{F1_DRX_M}} m tracking dish (`G_r = {{F1_GR_DBI}} dBi`); and (2) the HAPS looks **down at warm Earth** (`T_a = {{HAPS_TA_K}} K`, `T_sys = {{HAPS_TSYS_K}} K`), whereas the GS looks **up at cold sky** (`T_a = {{F1_TA_CLR_K}} K` clear, `T_sys = {{F1_TSYS_CLR_K}} K`).

**Q18. Why is Link Margin NOT included inside `L_path`?**  
*Model Answer:* Per the course reference-plane rule, `L_path` contains only **physical attenuation mechanisms** (`L_FS + A_rain + A_gas + A_cloud + L_point + L_pol + L_other`). Margin is a **performance outcome** (`Margin = (Eb/N0)_avail - (Eb/N0)_req`). Mixing margin into `L_path` risks double-counting allowances and hides true received carrier power `C`.

---

### E. Channel, Rain, Delay & Real-World Effects (Student 2)

**Q19. Why does heavy rain barely affect UAV 4 (`-{{UAV4_RAIN_DROP_DB}} dB`) yet hit the Muğla GS with `{{F1_AR_R50_P618_DB}} dB` attenuation?**  
*Model Answer:* Two compounding reasons: (1) **Frequency**—at `{{F_ACCESS_GHZ}} GHz` wavelengths are much larger than raindrops (`γ_r ≈ {{UAV_GAMMA50_DB_KM}} dB/km` at 50 mm/h), whereas at `{{F1_GHZ}} GHz` `γ_r = {{F1_GAMMA50_DB_KM}} dB/km`; and (2) **Rain-layer path length**—UAV 4 cruises at `{{H_UAV_KM}} km` (only `{{DH_RAIN_UAV_KM}} km` below `h_rain = {{H_RAIN_KM}} km`, giving `L_rain = {{P1_UAV4_LRAIN_KM}} km`), while Muğla GS sits at `{{H_GS_KM}} km` (full `{{DH_RAIN_GS_KM}} km` column, giving `L_rain = {{P1_GS_LRAIN_KM}} km`).

**Q20. Why do your `P.618-approx.` and Uniform-Layer rain models disagree at 50 mm/h?**  
*Model Answer:* The uniform-layer formula assumes `50 mm/h` fills the *entire* `{{P1_GS_LRAIN_KM}} km` slant path simultaneously (`{{F1_AR_R50_UNIF_DB}} dB` → `{{F1_MRG_R50_UNIF_DB}} dB`). Our `P.618-approx.` applies ITU-R P.618's horizontal path-reduction factor $r_{0.01}$ (formally defined for the 0.01% exceedance rate $R_{0.01}$) to arbitrary rain rates $R$, yielding `{{F1_AR_R50_P618_DB}} dB` (`{{F1_MRG_R50_P618_DB}} dB`). Because it is not the full statistical `R_0.01` exceedance calculation for Muğla, we explicitly call it a **P.618-based approximation** and report **both** bounds.

**Q23. Why not use `{{F4_ID}}` (2.15 GHz)? It keeps ~35 dB margin in 50 mm/h rain!**  
*Model Answer:* Primarily for **regulatory reasons**: under ITU RR **5.388A / Resolution 221 (Rev.WRC-23)**, `2110–2170 MHz` is identified **strictly for HIBS service (access) links to IMT user terminals, NOT dedicated gateway/feeder links**. Secondarily, the 14.5× longer wavelength demands impractical `{{F4_DTX_M}} m / {{F4_DRX_M}} m` dishes. We keep `{{F4_ID}}` strictly as a sub-6 GHz engineering benchmark.

**Q24. Does the UAV upward patch really deliver 6 dBi at 59° off zenith? And why 2 W per UAV?**  
*Model Answer:* No—and our `calc_link_budget.m` now **explicitly models** the Balanis `cos²(ζ)` patch pattern (`HPBW = {{PATCH_HPBW_DEG}}°`, `G₀ = {{UAV_GT_DBI}} dBi` at zenith). At `{{P1_ID}}`, UAV 4 (`ζ = {{P1_UAV4_ZEN_DEG}}°`) gets **`{{P1_UAV4_GT_DBI}} dBi`** (`{{P1_UAV4_ROLLOFF_DB}} dB` roll-off), leaving **`{{UAV4_MRG_CLR_DB}} dB`** nominal (**`{{SK_UAV4_MRG_CLR_DB}} dB`** SK worst-case)—sensible headroom for banking and airframe shadowing. That makes **`{{PT_UAV_W}} W`** per UAV directly well-motivated rather than excessive.

**Q25. `{{A3_ID}}` beats `{{A1_ID}}` on both margin (`{{A3_MINUS_A1_MRG_DB}} dB`) and DC power—why keep `{{A1_ID}}`? And are `{{A1_ID}}–{{A3_ID}}` iso-(`EIRP+Gr`)?**  
*Model Answer:* No—`{{A2_ID}}` and `{{A3_ID}}` are **not** constant-(`EIRP + G_r`) trades: `{{A2_ID}}` adds `{{A2_NET_DELTA_DB}} dB` net and `{{A3_ID}}` adds `{{A3_NET_DELTA_DB}} dB` net. We keep `{{A1_ID}}` (`{{F1_DRX_M}} m` GS dish) as the compact portable/rooftop baseline because its beamwidth (`θ_3dB ≈ {{A1_GS_HPBW_DEG}}°`) is **2× wider** than `{{A3_ID}}` (`{{A3_DRX_M}} m`, `{{A3_GS_HPBW_DEG}}°`), giving 4× lower wind load and easier HAPS tracking. `{{A3_ID}}` is the recommended fixed-site pedestal upgrade.

**Q21. If a 50 mm/h storm hits Muğla and `{{P1_ID}}` loses margin under uniform rain, how would you mitigate it?**  
*Model Answer:* Four concrete options supported by our MATLAB results:
1. Reposition the HAPS northward toward **`{{P2_ID}} = {{P2_XY}}` km** (`θ_GS = {{P2_GS_EL_DEG}}°`, **{{P2_MINUS_P1_R50_DB}} dB** extra storm margin at 50 mm/h: `{{F1_MRG_R50_P618_DB}} → {{P2_GS_MRG50_DB}} dB`).
2. Enlarge the ground dish to **`{{A3_DRX_M}} m` (`{{A3_ID}}`)** (`{{A3_MINUS_A1_MRG_DB}} dB` margin with slightly *lower* HAPS DC draw: `{{A3_BUS_DC_W}} W`).
3. Use **Adaptive Coding & Modulation (ACM)**—run `{{F2_ID}}` ({{F2_MOD}}, `{{F2_BOCC_MHZ}} MHz`) in clear sky and drop to `{{F1_ID}}` ({{F1_MOD}}) or lower-rate FEC/BPSK during storms.
4. Add a backup site-diversity GS or low-rate sub-6 GHz emergency channel.

**Q22. Is `{{TAU_P1_UAV4_MS}} ms` propagation delay the actual video latency fire commanders see? What about terrain blockage & wildfire smoke?**  
*Model Answer:* No—`{{TAU_MIN_MS}}–{{TAU_MAX_MS}} ms` is strictly the **RF speed-of-light propagation delay** (`(d₁ + d₂)/c`). Real end-to-end video latency is dominated by H.264/H.265 encoding, packetization, FEC interleaving, buffering, and demod/re-mod processing (typically tens to a few hundred milliseconds). Regarding **terrain/smoke**: `h_UAV = {{H_UAV_KM}} km` MSL and `θ > {{P1_UAV_EL_MIN_DEG}}°` clear typical Muğla ridges (~1–1.5 km), reducing terrain blockage and multipath. Fine smoke/ash particles at {{F_ACCESS_GHZ}} GHz cause negligible attenuation (much smaller than wavelength), though thermal convection and local winds still challenge UAV attitude/pointing.

---

## 3. Live MATLAB "What-If?" Cheat Table

Keep [params_config.m](../matlab/params_config.m) open in MATLAB during Q&A. Changing any variable below and running `run_all_analyses` updates every table, assertion, figure, and Markdown document automatically:

{{TABLE_WHATIF_PARAMS}}

---

## 4. Two-Student Q&A Hand-Off Matrix

To avoid talking over each other during Q&A, split questions cleanly along your presentation ownership:

| Question Topic | Primary Responder | Backup / Support |
|---|---|---|
| Geometry, `{{P1_ID}}` placement, MSL datum, flat vs. spherical, station-keeping | **Student 1** | Student 2 (links `{{P1_ID}}` to {{F1_GHZ}} GHz storm radius) |
| UAV / HAPS choice, Zephyr vs. Sunglider, airship `v³` wind, DC & night battery | **Student 1** | Student 2 (PA back-off / `{{A1_ID}}–{{A3_ID}}` RF trade-off) |
| ITU Region 1 / Türkiye BTK / SHGM, FDMA vs. TDMA, regenerative relay | **Student 2** | Student 1 (UAV peak power vs. UAV battery) |
| RF link budgets, `G/T`, no double-counting, `R_s` / `B_n` / `B_occ` | **Student 2** | — |
| Rain (P.618 vs. uniform), sky noise, delay, coverage boundaries, alternatives | **Student 2** | Student 1 (repositioning `{{P1_ID}} → {{P2_ID}}` operational note) |
| Live MATLAB parameter tweaks | **Student 1** *(edits file)* | **Student 2** *(interprets updated margins)* |
