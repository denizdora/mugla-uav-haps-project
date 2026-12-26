# Presentation Defense & Instructor Q&A Guide

> **Auto-generated document:** All numbers and tables below are pulled directly from [`outputs/metrics.json`](../outputs/metrics.json) by [`matlab/generate_docs.m`](../matlab/generate_docs.m). To update wording, edit [`docs/templates/qa_and_defense_guide.md.tpl`](templates/qa_and_defense_guide.md.tpl).

**Project:** Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)  
**Companion Docs:** [report_draft.md](../docs/report_draft.md) · [presentation_plan_2_students.md](../docs/presentation_plan_2_students.md)  
**Source of Truth:** [results_summary.txt](../outputs/results_summary.txt) · [metrics.json](../outputs/metrics.json) · [params_config.m](../matlab/params_config.m)

---

## 1. Eight Proactive "Standout Points" to Drop During the Talk

Mentioning these briefly *before* the instructor asks shows deep systems-engineering judgment and pre-empts the hardest defense questions.

1. **Why `P1` Beats `P2` (Modeled `cos²(ζ)` Patch Pattern, Not Terrain):**  
   UAVs at `2.500 km` MSL already clear Muğla's 1–1.5 km ridges, so upward UAV→HAPS rays are **not** terrain-blocked. The real bottleneck is the Balanis `cos²(ζ)` upward patch (`HPBW = 90°`): at `P2`, UAV 4 (`ζ = 69.89°`) suffers **`-9.27 dB`** roll-off, dropping to **`2.84 dB`** (`1.67 dB` SK). `P1` keeps weakest-link margin at **`6.10 dB`** (`3.92 dB` SK).
2. **Flat-Earth Error Sign Flip (Fixed `x` vs. Fixed `θ`):**  
   Point out on Slide 5 that our flat-Earth range *underestimates* spherical range (`-0.130%` for UAV 4 at `P1`), whereas the course slides showed an *overestimate* (`+0.5%` at `θ = 30°`). Explain why: holding **horizontal arc `x` fixed** pulls the curved Earth surface *down* (increasing slant range), while holding **elevation angle `θ` fixed** lets the curved Earth drop away so the ray reaches altitude sooner.
3. **ITU Region 1 Regulatory Trap:**  
   Highlight on Slide 10 that Türkiye is in **ITU Region 1**, so the WRC-19 **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands (Region 2 Americas only) are **excluded**. Emphasize Res. 167 passive-service protection in **31.3–31.8 GHz** and national **BTK/SHGM** authorization.
4. **Zero Double-Counting Reference-Plane Discipline:**  
   State explicitly on Slide 13 that our MATLAB code (`calc_link_budget.m`) enforces strict reference-plane assertions (`< 10⁻⁶ dB`): `L_feed` and `NF` are referred into `T_sys` and **never** subtracted again from `C`; aperture efficiency `η_ap` is counted once; link margin is kept strictly separate from `L_path`.
5. **Ground-Looking vs. Sky-Looking Antenna Noise:**  
   Contrast the HAPS access receiver (sees warm Earth, `T_a = 290.0 K`, `T_sys = 638.9 K`, `G/T = -16.05 dB/K`) against the sky-looking Muğla GS dish (`T_a` jumps `45.0 K → 250.0 K` at 15 mm/h and `264.7 K` at 50 mm/h, adding an extra **`2.08 dB` `G/T` penalty** at 15 mm/h on top of rain attenuation).
6. **Why `0.25 W` RF Feeder Power Works at 20.0 km:**  
   Pre-empt skepticism on Slide 9 by noting a 20.0 km HAPS has ~**61 dB lower FSPL** than a 36,000 km GEO satellite (`31.64 km` vs. `~36,000 km`), so `0.25 W` with compact `0.15 m / 0.45 m` dishes still delivers `+36.30 dB` clear-sky margin. Consequently, payload DC draw (`73.86 W`) is dominated by **baseband, gimbal, Rx front-end, and thermal control**, not the PA (`1.00 W` DC).
7. **Payload-Only Night Sizing & Assumed Loads:**  
   Note on Slide 8 that Muğla's summer fire-season nights are ~**9.5–10 hours**, so our **12-hour** *payload-only* night-battery sizing (`1.108 kWh` / `4.43 kg`) builds in seasonal reserve. Non-PA subsystem powers (`12, 25, 15, 12 W`) are **assumed class-level estimates**, and multi-kW 78 m / 10-motor Sunglider propulsion power is intentionally left out of the comm-payload budget.
8. **Geometry ≠ Guaranteed Service Coverage:**  
   Close Slide 17 with the headline contrast from [fig7_coverage_boundaries.png](../outputs/figures/fig7_coverage_boundaries.png): the `θ_min = 15°` geometric radius is **70.50 km** (`15,614 km²`), while the **50 mm/h usable link radius** shrinks to **34.0 km (F1, 31.15 GHz)** and **22.5 km (F3, 38.50 GHz)**.

---

## 2. Likely Instructor Questions & Model Answers (25 Q&As)

### A. Geometry & Placement (Student 1)

**Q1. Why keep `P1` over `P2`? Isn't the UAV above Muğla's mountains?**  
*Model Answer:* Yes—at `2.500 km` MSL, the UAVs already clear the ~1–1.5 km coastal ridges, so upward UAV→HAPS rays are **not** terrain-blocked even at `P2`'s `20.1°` elevation. What actually favors `P1` is the **modeled Balanis `cos²(ζ)` upward patch pattern** (`HPBW = 90°`, `G₀ = 6.0 dBi`): at `P2`, UAV 4 views the HAPS at `ζ = 69.89°`, losing **`-9.27 dB`** (`G_t = -3.27 dBi`), so margin falls to **`2.84 dB`** (`1.67 dB` at SK edge—barely leaving room for banking). At `P1`, UAV 4 (`ζ = 59.20°`) stays at `9.74 dB`, so `P1` wins on weakest-link margin (`6.10 dB` vs. `2.84 dB` nom; `3.92` vs. `1.67 dB` SK).

**Q2. Why is your flat-Earth error negative (`-0.130%`), when the lecture slides showed a positive overestimate (`+0.5%`)?**  
*Model Answer:* It depends on what is held fixed. The slides held **elevation angle `θ`** fixed (e.g., `30°`), where flat Earth ignores the Earth curving away and **overestimates** slant range (`+0.465%` at 20 km). Our `calc_geometry.m` holds **horizontal ground arc `x`** fixed, where Earth curvature drops the lower terminal relative to the HAPS tangent plane, slightly increasing true slant range—so flat Earth **underestimates** it (`-0.130%` for UAV 4 at `P1`, `-0.155%` at `P2`).

**Q3. Why is using MSL everywhere so important here?**  
*Model Answer:* Muğla GS sits at `0.660 km` MSL, the UAVs fly at `2.500 km` MSL, the rain height is `3.2 km` MSL, and the HAPS is at `20.0 km` MSL. Mixing AGL and MSL would distort both vertical separation `Δh` and rain-layer thickness `L_rain`—especially critical for the UAVs, which only sit `0.7 km` below `h_rain`.

**Q4. How much does the ITU-R F.2439-0 station-keeping cylinder change your worst-case geometry and margins?**  
*Model Answer:* With `R_HAPS = 3.0 km` and `A = 19.5–20.5 km` around `P1`:
* UAV 4 range grows `34.05 → 36.90 km`, elevation drops `30.80° → 27.68°`, and clear margin drops `9.74 → 8.30 dB`.
* Muğla GS range grows `31.64 → 34.35 km`, elevation drops `37.57° → 33.77°`; feeder margin moves `36.30 → 35.54 dB` (clear), `22.55 → 21.13 dB` (15 mm/h), and `6.10 → 3.92 dB` (50 mm/h `P.618-approx.`).

---

### B. Platform Selection, DC Power & Energy (Student 1)

**Q5. Why not use a stratospheric balloon or airship instead of a fixed-wing HALE?**  
*Model Answer:* A **Loon-class balloon** (`~150 W` payload, passive buoyancy) cannot guarantee fixed station-keeping over Muğla without a fleet drifting in/out of favorable wind layers. A **Stratobus-class airship** (`~2500 W` payload) has ample power and tight station-keeping, but requires far more propulsive power against wind and remains a design concept rather than an operationally proven service platform. A **Sunglider-class fixed-wing HALE** (`~300 W` payload, bounded `3.0 km` loiter) meets our `73.86 W` draw at **24.6% utilization** with multi-week stratospheric flight heritage.

**Q6. Explain the airship wind penalty shown in Figure 2.**  
*Model Answer:* Under an idealized drag model, aerodynamic drag scales with airspeed squared ($F_D \propto v^2$), so propulsive power scales with **airspeed cubed** ($P = F_D v \propto v^3$). Doubling stratospheric wind from `10 m/s` to `20 m/s` multiplies required station-keeping power by **8×**—from **1.5 kW to 12.0 kW** (and `3.4×` or `5.1 kW` at `15 m/s`). Remember Week 4's caution: *design concept ≠ verified service availability*.

**Q7. Zephyr flew 67 days—why didn't you pick Zephyr-class as your primary baseline?**  
*Model Answer:* First, **a flight record is not a service-level guarantee** (time aloft ≠ useful mission time with full payload ≠ commercial availability). Second, our Zephyr-class budget (`100 W`) runs at **73.9% utilization** under `A1` (`81.8%` under `A2`), leaving tight margin for payload growth, aging, or winter heating. **Sunglider-class (`300 W`)** gives comfortable growth headroom (`24.6%` utilization).

**Q8. Why does increasing feeder RF power in `A2` (2.00 W vs. 0.25 W in `A1`) only increase total payload DC by 7.95 W?**  
*Model Answer:* Because `0.25 W` RF at `η_PA = 25%` (post output back-off) draws only `1.00 W` DC, while `2.00 W` draws `8.00 W` DC. Divided by the `88%` DC-DC converter efficiency, total bus power rises by **`7.95 W`** (**`73.86 W → 81.82 W`**). The dominant DC loads are baseband/mux (`25.0 W`), gimbal (`15.0 W`), Rx front-end (`12.0 W`), and thermal control (`12.0 W`).

**Q9. What about winter nights, battery aging, or total aircraft propulsion power?**  
*Model Answer:* At Muğla's latitude (`37.2153° N`), summer fire-season nights are ~9.5–10 h, while winter nights can reach ~14.5 h. Using `12 h` at `80%` usable DoD gives `1.108 kWh` (**4.43 kg**) for the **communication payload only** (non-PA subsystem loads are assumed class-level estimates). Total aircraft battery mass for a 78 m, 10-motor Sunglider-class HALE depends on multi-kW proprietary propulsion power and is outside our payload budget. End-of-life fade requires an extra ~15–20% cell reserve.

---

### C. Frequency Regulations & Multiple Access (Student 2)

**Q10. Why didn't you use 24 GHz or 26 GHz for the HAPS feeder link?**  
*Model Answer:* Under WRC-19, the **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands are allocated **only in ITU Region 2 (Americas)**. Türkiye is in **ITU Region 1**, so using them is non-compliant. We selected **31.15 GHz** (worldwide HAPS FS band **31.0–31.3 GHz**, WRC-19 **Res. 167**) while protecting passive Earth-exploration services in adjacent **31.3–31.8 GHz**.

**Q11. Can this system operate license-exempt in Türkiye (e.g., 2.4 / 5.8 GHz)?**  
*Model Answer:* No—license-exempt short-range device rules (Official Gazette 30608) cap transmit power and do not protect high-altitude wide-area operations from interference. Operational UAV/HAPS links require **BTK frequency assignment** under Electronic Communications Law No. 5809 (and SHGM SHT-İHA compliance for UAVs, including separate C2 in 5030–5091 MHz or licensed bands and VHF/UHF radio inside a CTR).

**Q12. Why did you choose FDMA over TDMA for the 4-UAV uplink?**  
*Model Answer:* Although TDMA uses slightly less RF bandwidth (`18.900 MHz` shared at 8% overhead vs. `20.00 MHz` allocated for 4×5.0 MHz FDMA), TDMA forces every small UAV to transmit **higher peak power**—**`8.64 W` (39.37 dBm) vs. `2.00 W` (33.01 dBm)**, a **`+6.35 dB` peak-power penalty**—to keep identical $E_b/N_0$. TDMA also requires dynamic ranging and at least **`52.85 μs`** differential propagation guard time across moving UAVs. FDMA keeps small-UAV PAs cooler, cheaper, and simpler.

**Q13. Is the HAPS a transparent (bent-pipe) relay or regenerative (decode-and-forward)?**  
*Model Answer:* **Regenerative (decode-and-forward).** Our payload budget explicitly allocates `25.0 W` for baseband demodulation, 4-stream aggregation/multiplexing, FEC re-encoding, and feeder modulation. This avoids relaying S-band thermal noise and inter-UAV interference onto the 31.15 GHz feeder link, letting us optimize each hop's modulation, FEC, and bandwidth independently.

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
* `R_b,net`: raw mission imagery (`5.00 Mbit/s` per UAV, `20.00 Mbit/s` aggregate).
* `R_b,info`: after +5% framing/packet overhead entering FEC (`5.25` / `21.00 Mbit/s`).
* `R_s`: symbol rate after FEC (`R_c = 0.75`) and QPSK (`2 bits/sym`) → **`3.500 Msym/s` per UAV**, **`14.00 Msym/s` feeder** (or `7.00 Msym/s` for 16QAM).
* `B_n`: matched-filter equivalent noise bandwidth (`B_n = R_s`), used in `N = k·T_sys·B_n`.
* `B_occ`: occupied RF bandwidth after RRC shaping (`α = 0.25`): `B_occ = R_s(1 + α)` → **`4.375 MHz`/UAV** (placed in `5.0 MHz` channels), **`17.50 MHz` feeder**.

**Q17. Why does the HAPS receiver have negative `G/T` (`-16.05 dB/K`) while the GS has `+16.24 dB/K`?**  
*Model Answer:* Two physical reasons: (1) the HAPS uses a wide-beam access antenna (`G_r = 12.00 dBi`) vs. the GS's high-gain 0.45 m tracking dish (`G_r = 41.47 dBi`); and (2) the HAPS looks **down at warm Earth** (`T_a = 290.0 K`, `T_sys = 638.9 K`), whereas the GS looks **up at cold sky** (`T_a = 45.0 K` clear, `T_sys = 333.6 K`).

**Q18. Why is Link Margin NOT included inside `L_path`?**  
*Model Answer:* Per the course reference-plane rule, `L_path` contains only **physical attenuation mechanisms** (`L_FS + A_rain + A_gas + A_cloud + L_point + L_pol + L_other`). Margin is a **performance outcome** (`Margin = (Eb/N0)_avail - (Eb/N0)_req`). Mixing margin into `L_path` risks double-counting allowances and hides true received carrier power `C`.

---

### E. Channel, Rain, Delay & Real-World Effects (Student 2)

**Q19. Why does heavy rain barely affect UAV 4 (`-0.01 dB`) yet hit the Muğla GS with `28.00 dB` attenuation?**  
*Model Answer:* Two compounding reasons: (1) **Frequency**—at `2.55 GHz` wavelengths are much larger than raindrops (`γ_r ≈ 0.009 dB/km` at 50 mm/h), whereas at `31.15 GHz` `γ_r = 9.407 dB/km`; and (2) **Rain-layer path length**—UAV 4 cruises at `2.500 km` (only `0.7 km` below `h_rain = 3.2 km`, giving `L_rain = 1.37 km`), while Muğla GS sits at `0.660 km` (full `2.54 km` column, giving `L_rain = 4.17 km`).

**Q20. Why do your `P.618-approx.` and Uniform-Layer rain models disagree at 50 mm/h?**  
*Model Answer:* The uniform-layer formula assumes `50 mm/h` fills the *entire* `4.17 km` slant path simultaneously (`39.19 dB` → `-5.09 dB`). Our `P.618-approx.` applies ITU-R P.618's horizontal path-reduction factor $r_{0.01}$ (formally defined for the 0.01% exceedance rate $R_{0.01}$) to arbitrary rain rates $R$, yielding `28.00 dB` (`6.10 dB`). Because it is not the full statistical `R_0.01` exceedance calculation for Muğla, we explicitly call it a **P.618-based approximation** and report **both** bounds.

**Q23. Why not use `F4` (2.15 GHz)? It keeps ~35 dB margin in 50 mm/h rain!**  
*Model Answer:* Primarily for **regulatory reasons**: under ITU RR **5.388A / Resolution 221 (Rev.WRC-23)**, `2110–2170 MHz` is identified **strictly for HIBS service (access) links to IMT user terminals, NOT dedicated gateway/feeder links**. Secondarily, the 14.5× longer wavelength demands impractical `0.60 m / 1.20 m` dishes. We keep `F4` strictly as a sub-6 GHz engineering benchmark.

**Q24. Does the UAV upward patch really deliver 6 dBi at 59° off zenith? And why 2 W per UAV?**  
*Model Answer:* No—and our `calc_link_budget.m` now **explicitly models** the Balanis `cos²(ζ)` patch pattern (`HPBW = 90°`, `G₀ = 6.0 dBi` at zenith). At `P1`, UAV 4 (`ζ = 59.20°`) gets **`0.19 dBi`** (`-5.81 dB` roll-off), leaving **`9.74 dB`** nominal (**`8.30 dB`** SK worst-case)—sensible headroom for banking and airframe shadowing. That makes **`2.00 W`** per UAV directly well-motivated rather than excessive.

**Q25. `A3` beats `A1` on both margin (`+2.04 dB`) and DC power—why keep `A1`? And are `A1–A3` iso-(`EIRP+Gr`)?**  
*Model Answer:* No—`A2` and `A3` are **not** constant-(`EIRP + G_r`) trades: `A2` adds `+3.57 dB` net and `A3` adds `+2.04 dB` net. We keep `A1` (`0.45 m` GS dish) as the compact portable/rooftop baseline because its beamwidth (`θ_3dB ≈ 1.50°`) is **2× wider** than `A3` (`0.90 m`, `0.75°`), giving 4× lower wind load and easier HAPS tracking. `A3` is the recommended fixed-site pedestal upgrade.

**Q21. If a 50 mm/h storm hits Muğla and `P1` loses margin under uniform rain, how would you mitigate it?**  
*Model Answer:* Four concrete options supported by our MATLAB results:
1. Reposition the HAPS northward toward **`P2 = [0, 0]` km** (`θ_GS = 90.00°`, **+8.68 dB** extra storm margin at 50 mm/h: `6.10 → 14.78 dB`).
2. Enlarge the ground dish to **`0.90 m` (`A3`)** (`+2.04 dB` margin with slightly *lower* HAPS DC draw: `73.18 W`).
3. Use **Adaptive Coding & Modulation (ACM)**—run `F2` (16QAM, `8.75 MHz`) in clear sky and drop to `F1` (QPSK) or lower-rate FEC/BPSK during storms.
4. Add a backup site-diversity GS or low-rate sub-6 GHz emergency channel.

**Q22. Is `0.2191 ms` propagation delay the actual video latency fire commanders see? What about terrain blockage & wildfire smoke?**  
*Model Answer:* No—`0.1195–0.2377 ms` is strictly the **RF speed-of-light propagation delay** (`(d₁ + d₂)/c`). Real end-to-end video latency is dominated by H.264/H.265 encoding, packetization, FEC interleaving, buffering, and demod/re-mod processing (typically tens to a few hundred milliseconds). Regarding **terrain/smoke**: `h_UAV = 2.500 km` MSL and `θ > 30.8°` clear typical Muğla ridges (~1–1.5 km), reducing terrain blockage and multipath. Fine smoke/ash particles at 2.55 GHz cause negligible attenuation (much smaller than wavelength), though thermal convection and local winds still challenge UAV attitude/pointing.

---

## 3. Live MATLAB "What-If?" Cheat Table

Keep [params_config.m](../matlab/params_config.m) open in MATLAB during Q&A. Changing any variable below and running `run_all_analyses` updates every table, assertion, figure, and Markdown document automatically:

| Instructor "What If?" Question | Exact Field in `params_config.m` | Current Value | Suggested Test |
|---|---|---|---|
| *"Remove framing overhead (use raw net rates)"* | `P.framing_overhead` | `0.05` | `0.0` |
| *"Try the exact 4-UAV centroid position"* | `P.haps_positions(1).pos_km` | `[0, -25]` | `[3.75, -31.25]` |
| *"Use the conservative uniform rain model everywhere"* | `P.rain_model` | `'p618'` | `'uniform'` |
| *"Size the battery for a winter 14.5-hour night"* | `P.haps_pwr.t_night_h` | `12.0` | `14.5` |
| *"Double feeder RF transmit power"* | `F1.Pt_W` | `0.25` | `0.50` |
| *"Lower required Eb/N0 with stronger LDPC FEC"* | `F1.EbN0_req_dB` | `4.5` | `3.0` |
| *"Double UAV patrol altitude"* | `P.h_uav_km` | `2.500` | `5.000` |
| *"Increase Mugla rain height to 4.0 km"* | `P.h_rain_km` | `3.2` | `4.0` |

---

## 4. Two-Student Q&A Hand-Off Matrix

To avoid talking over each other during Q&A, split questions cleanly along your presentation ownership:

| Question Topic | Primary Responder | Backup / Support |
|---|---|---|
| Geometry, `P1` placement, MSL datum, flat vs. spherical, station-keeping | **Student 1** | Student 2 (links `P1` to 31.15 GHz storm radius) |
| UAV / HAPS choice, Zephyr vs. Sunglider, airship `v³` wind, DC & night battery | **Student 1** | Student 2 (PA back-off / `A1–A3` RF trade-off) |
| ITU Region 1 / Türkiye BTK / SHGM, FDMA vs. TDMA, regenerative relay | **Student 2** | Student 1 (UAV peak power vs. UAV battery) |
| RF link budgets, `G/T`, no double-counting, `R_s` / `B_n` / `B_occ` | **Student 2** | — |
| Rain (P.618 vs. uniform), sky noise, delay, coverage boundaries, alternatives | **Student 2** | Student 1 (repositioning `P1 → P2` operational note) |
| Live MATLAB parameter tweaks | **Student 1** *(edits file)* | **Student 2** *(interprets updated margins)* |
