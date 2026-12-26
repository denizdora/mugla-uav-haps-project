# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

> **Auto-generated document:** Every number and table below is pulled directly from [`outputs/metrics.json`](../outputs/metrics.json) by [`matlab/generate_docs.m`](../matlab/generate_docs.m). To update prose, edit [`docs/templates/report_draft.md.tpl`](templates/report_draft.md.tpl).

**Course:** EE 563 — UAV, HAPS, and Satellite Communications  
**Group Size:** 2 Students  
**Simulation Environment:** Base MATLAB (no external toolboxes required) — see [`matlab/`](../matlab)  
**Verified Outputs:** [`outputs/results_summary.txt`](../outputs/results_summary.txt), [`outputs/metrics.json`](../outputs/metrics.json), and [`outputs/summary_tables.xlsx`](../outputs/summary_tables.xlsx)

---

## Abstract

This report designs and evaluates a two-hop UAV–HAPS–Ground Station (GS) communication architecture delivering real-time imagery from {{NUM_UAVS}} forest-fire monitoring UAVs operating over coverage-less terrain around Muğla, Türkiye, to the Muğla Fire Management Center via a High-Altitude Platform Station (HAPS) at {{H_HAPS_KM}} km altitude (Mean Sea Level, MSL). All calculations adhere to ITU Region 1 frequency allocations, strict RF link-budget reference-plane accounting (zero double-counting of aperture efficiency, feeder loss, or receiver noise figure), and joint platform power constraints. Using a heavily commented base-MATLAB simulation suite, the baseline configuration—a Sunglider-class solar fixed-wing HALE HAPS at position **{{P1_ID}}** (`{{P1_XY}}` km), an S-band **FDMA** access link at **{{F_ACCESS_GHZ}} GHz** ({{ACCESS_MOD}}, {{BTOT_FDMA_MHZ}} MHz total, upward Balanis `cos²(ζ)` microstrip patch), and a **{{F1_GHZ}} GHz** feeder link ({{F1_MOD}}, {{F1_BOCC_MHZ}} MHz occupied)—achieves **{{UAV_MRG_MIN_DB}}–{{UAV_MRG_MAX_DB}} dB** access margins (`{{SK_UAV4_MRG_CLR_DB}} dB` SK worst-case), **{{F1_MRG_CLR_DB}} dB** clear-sky feeder margin, **{{F1_MRG_R15_DB}} dB** moderate-rain (15 mm/h) margin, and **{{F1_MRG_R50_P618_DB}} dB** severe-storm (50 mm/h, **P.618-based path-reduction approximation**; `{{F1_MRG_R50_UNIF_DB}} dB` uniform-layer bound) margin at a total payload DC draw of **{{A1_BUS_DC_W}} W** ({{A1_SG_UTIL_PCT}}% of available platform payload power). Accounting for off-zenith patch roll-off, **{{P1_ID}}** achieves a higher calculated weakest-link margin (`{{P1_WEAKEST_MRG_DB}} dB` nom / `{{P1_SK_WEAKEST_MRG_DB}} dB` SK) than **{{P2_ID}}** (`{{P2_WEAKEST_MRG_DB}} dB` nom / `{{P2_SK_UAV4_MRG_DB}} dB` SK).

---

## 1. Mission Scenario, Service Requirements & Operating Geometry

### 1.1 Service Demand & End-to-End Architecture

{{NUM_UAVS}} fixed-wing forest-fire monitoring UAVs patrol forested terrain south of Muğla without terrestrial cellular infrastructure, each generating **{{RB_NET_UAV_MBPS}} Mbit/s** of net compressed thermal/EO imagery (**{{RB_AGG_NET_MBPS}} Mbit/s** aggregate net rate). Adding a **{{OVERHEAD_PCT}}% framing, packetization, and telemetry overhead** yields:

$$R_{b,\text{info,UAV}} = {{RB_NET_UAV_MBPS}} \times {{OVERHEAD_MULT}} = {{RB_INFO_UAV_MBPS}}\text{ Mbit/s}, \qquad R_{b,\text{agg,info}} = {{NUM_UAVS}} \times {{RB_INFO_UAV_MBPS}} = {{RB_AGG_INFO_MBPS}}\text{ Mbit/s}$$

The communication path consists of two hops: **UAV 1–{{NUM_UAVS}} → HAPS (access links)**, where the HAPS demodulates, aggregates, and re-modulates all {{NUM_UAVS}} streams, followed by **HAPS → Muğla Fire Management Center (feeder link)**.

### 1.2 Coordinate System, Datum & Station-Keeping Envelope

All altitudes share a single datum (**MSL**) to eliminate reference-height errors:

* **Ground Station (Muğla Fire Management Center):** local origin `{{GS_XY}}` km (~{{GS_LAT_DEG}}° N, {{GS_LON_DEG}}° E), `h_GS = {{H_GS_KM}} km` MSL.
* **UAV Patrol Locations** (all cruising at `h_UAV = {{H_UAV_KM}} km` MSL to clear ~1–1.5 km coastal ridges and smoke plumes):
{{UAV_COORDS_BULLETS}}
* **HAPS Nominal Altitude & ITU-R F.2439-0 Station-Keeping Cylinder:** nominal `H = {{H_HAPS_KM}} km` MSL, horizontal flight radius `R_HAPS = {{R_HAPS_KM}} km`, vertical bounds `A_min = {{A_MIN_KM}} km` to `A_max = {{A_MAX_KM}} km`.
* **Candidate HAPS Horizontal Positions:** **{{P1_ID}}** `{{P1_XY}}` km (baseline, highest calculated weakest-link margin with `cos²(ζ)` patch pattern), **{{P2_ID}}** `{{P2_XY}}` km (directly above Muğla GS; higher feeder margin, lower UAV 4 off-zenith gain), and **{{P3_ID}}** `{{P3_XY}}` km (over distant fire edge).

![Muğla operating area and vertical cross-section](../outputs/figures/fig1_scenario_geometry_mugla.png)

### 1.3 Flat-Earth vs. Spherical-Earth Geometry Verification

For spherical Earth (`R_e = {{RE_KM}} km`), with `r_0 = R_e + h_0`, `r_1 = R_e + H`, and central Earth angle `β = x / R_e`:

$$d_{\text{sph}} = \sqrt{r_0^2 + r_1^2 - 2 r_0 r_1 \cos\beta}, \qquad \sin\theta = \frac{r_1\cos\beta - r_0}{d_{\text{sph}}}, \qquad \zeta = 90^\circ - \theta$$

Every geometry call in `calc_geometry.m` cross-checks this against the inverse formula `d_sph = -r_0 sin(θ) + √(r_1² - (r_0 cos θ)²)` to `< 10⁻⁶ km`.

{{TABLE_GEOMETRY}}

**Key geometric findings:**
* Flat-Earth slant-range error is small (≤ {{MAX_FLAT_ERR_ABS_PCT}}%) across the baseline geometry because elevation angles stay above {{MIN_EL_ALL_DEG}}°, but spherical-Earth geometry is used throughout for rigor and coverage-boundary accuracy.
* Under **station-keeping cylinder extremes** at **{{P1_ID}}** (`R_HAPS = {{R_HAPS_KM}} km`, `A = {{A_MIN_KM}}–{{A_MAX_KM}} km`), UAV 4 slant range increases from `{{P1_UAV4_D_SPH_KM}}` to `{{SK_UAV4_D_MAX_KM}} km` (off-zenith angle grows from `{{P1_UAV4_ZEN_DEG}}°` to `{{SK_UAV4_ZEN_MAX_DEG}}°`, lowering `cos²(ζ)` patch gain), and GS feeder range increases from `{{P1_GS_D_SPH_KM}}` to `{{SK_GS_D_MAX_KM}} km` (elevation drops from `{{P1_GS_EL_DEG}}°` to `{{SK_GS_EL_MIN_DEG}}°`). At **{{P2_ID}}**, UAV 4 moves out to `ζ = {{P2_SK_UAV4_ZEN_DEG}}°` (`θ = {{P2_SK_UAV4_EL_MIN_DEG}}°`).
* Notice the **rain-layer asymmetry** (`h_rain = {{H_RAIN_KM}} km`): UAVs at {{H_UAV_KM}} km traverse only `{{DH_RAIN_UAV_KM}} km` vertically (`L_rain = {{P1_UAV_LRAIN_MIN_KM}}–{{P1_UAV_LRAIN_MAX_KM}} km`), whereas the Muğla GS at {{H_GS_KM}} km traverses `{{DH_RAIN_GS_KM}} km` vertically (`L_rain = {{GS_LRAIN_MIN_KM}}–{{GS_LRAIN_MAX_KM}} km`).

---

## 2. Platform Selection, Payload DC Power & Night-Time Energy Budget

### 2.1 UAV & HAPS Platform Selection

* **UAVs:** Tactical fixed-wing electric/hybrid UAVs (multi-hour patrol endurance at {{H_UAV_KM}} km MSL, well above Muğla's ~1–1.5 km coastal ridges) equipped with an upward microstrip patch antenna modeled with a **Balanis `cos^q(ζ)` radiation pattern** (`q = {{PATCH_Q}}`, `HPBW = {{PATCH_HPBW_DEG}}°`, boresight peak `G₀ = {{UAV_GT_DBI}} dBi`, avoiding heavy gimbals) and a linearized {{PT_UAV_W}} W RF transmitter at {{F_ACCESS_GHZ}} GHz.
* **HAPS Comparison (Week 4 Taxonomy):**

{{TABLE_PLATFORMS}}

### 2.2 Bottom-Up HAPS Communication Payload DC Power & Battery Sizing

Total bus DC draw accounts for power amplifier drain efficiency (`η_PA = {{PA_EFF_PCT}}%` at output back-off) and DC-DC conversion (`η_DC = {{DCDC_EFF_PCT}}%`). Non-PA subsystem values (`{{RX_FE_W}}, {{BB_MUX_W}}, {{GIMBAL_W}}, {{THERMAL_W}} W`) are **assumed class-level engineering estimates** for a 4-channel regenerative relay, not vendor datasheet specifications:

{{TABLE_HAPS_POWER}}

*Night-time energy sizing check (Week 4 Slide 22, {{T_NIGHT_H}} h night, {{DOD_PCT}}% usable DoD, {{BATT_WH_KG}} Wh/kg Li-ion):*
* **Communication payload only ({{A1_ID}}):** $E_{\text{req}} = {{A1_BUS_DC_W}} \times {{T_NIGHT_H}} = {{A1_NIGHT_REQ_KWH}}\text{ kWh} \implies E_{\text{nom}} = {{A1_NIGHT_REQ_KWH}} / {{DOD_FRAC}} = {{A1_NIGHT_NOM_KWH}}\text{ kWh}$ (**{{A1_BATT_KG}} kg**).
* *Propulsion note:* Full-aircraft battery sizing for a Sunglider-class HALE (~78 m wingspan, 10 electric motors) requires multi-kW proprietary propulsion power data outside the scope of this communication payload study and is therefore intentionally omitted.

![HAPS payload DC power budget and airship wind scaling](../outputs/figures/fig2_haps_power_and_wind.png)

---

## 3. Frequency Regulations, Transmission & Multiple-Access Design

### 3.1 ITU Region 1 & Türkiye Regulatory Compliance

Because **Türkiye belongs to ITU Region 1**, the WRC-19 **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands (Region 2 Americas only) **cannot be used**. All selected bands are Region 1 / worldwide compliant:

* **UAV → HAPS Access Link ({{F_ACCESS_GHZ}} GHz):** Inside **WRC-23 HIBS (2500–2690 MHz)** and **CEPT ECC/DEC/(22)07 (2500–2620 MHz)**. In Türkiye, operational deployment requires mobile-operator coordination and **BTK frequency assignment**. UAV C2 control links are kept separate (e.g., 5030–5091 MHz aeronautical mobile allocation / SHGM SHT-İHA rules).
* **HAPS → GS Feeder Baseline {{F1_ID}} ({{F1_GHZ}} GHz):** Worldwide HAPS fixed-service band **31.0–31.3 GHz** (WRC-19 **Res. 167**), respecting out-of-band emission limits protecting passive Earth-exploration services in 31.3–31.8 GHz.
* **Feeder Alternatives:** **{{F3_ID}}** uses **{{F3_GHZ}} GHz** (worldwide HAPS FS 38.0–39.5 GHz). **{{F4_ID}}** (**{{F4_GHZ}} GHz**) is included **strictly as a rain-immune sub-6 GHz engineering benchmark**: under ITU RR **5.388A / Resolution 221 (Rev.WRC-23)**, `2110–2170 MHz` is identified **solely for HIBS service (access) links to IMT user terminals, not dedicated gateway/feeder links**, and it also requires impractical `{{F4_DTX_M}} m / {{F4_DRX_M}} m` dishes.

### 3.2 Symbol Rate, Bandwidth & FDMA vs. TDMA Comparison

Both baseline links use **{{ACCESS_MOD}}** (`{{ACCESS_BPSYM}}` bits/sym), rate-**{{ACCESS_RC}} FEC**, and root-raised-cosine shaping (`α = {{ACCESS_ALPHA}}`, required $E_b/N_0 = {{ACCESS_EBN0_REQ}}\text{ dB}$ for BER = $10^{-6}$ including 1.0 dB implementation loss):

* **Per-UAV Access Channel (FDMA):**
  $$R_s = \frac{R_{b,\text{info}}}{R_c \log_2 M} = \frac{{{RB_INFO_UAV_MBPS}}\text{ Mbit/s}}{{{ACCESS_RC}} \times {{ACCESS_BPSYM}}} = {{RS_FDMA_MSPS}}\text{ Msym/s}, \qquad B_{\text{occ}} = R_s(1+\alpha) = {{BOCC_FDMA_MHZ}}\text{ MHz}$$
  Allocating **{{CH_FDMA_MHZ}} MHz** channel spacing provides **{{GUARD_FDMA_MHZ}} MHz guard band** per channel → **{{BTOT_FDMA_MHZ}} MHz total RF bandwidth**.
* **Aggregated Feeder Link ({{F1_ID}}, {{F1_GHZ}} GHz {{F1_MOD}}):** $R_s = {{F1_RS_MSPS}}\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{{{F1_BOCC_MHZ}}\text{ MHz}}$.
* **Aggregated Feeder Link ({{F2_ID}}, {{F2_GHZ}} GHz {{F2_MOD}}):** $R_s = {{F2_RS_MSPS}}\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{{{F2_BOCC_MHZ}}\text{ MHz}}$ (half bandwidth, higher $E_b/N_0$ requirement: {{F2_EBN0_REQ}} dB).

{{TABLE_FDMA_TDMA}}

![FDMA channel plan and FDMA vs TDMA comparison](../outputs/figures/fig3_fdma_vs_tdma_and_spectrum.png)

---

## 4. RF Link Budgets (Reference-Plane Consistent)

All budgets refer carrier power $C$ and system noise temperature $T_{\text{sys}}$ back to the **receiver antenna terminal** ($T_{\text{sys}} = T_{a,\text{eff}} + (L_{\text{feed}}-1)T_{\text{phys}} + L_{\text{feed}} T_e$, without subtracting $L_{\text{feed}}$ a second time from $C$). Link margin is kept strictly separate from physical path loss. Every internal MATLAB consistency assertion (`C/N + 10log₁₀(B_n) = C/N₀` and `Eb/N₀ = C/N + 10log₁₀(B_n/R_b)`) passed to `< 10⁻⁶ dB`.

### 4.1 UAV 1–{{NUM_UAVS}} → HAPS Access Link ({{F_ACCESS_GHZ}} GHz, FDMA, {{ACCESS_MOD}}, {{P1_ID}})

UAV transmit gain follows the zenith-angle-dependent Balanis microstrip patch model $G_t(\zeta)\,[\text{dBi}] = {{UAV_GT_DBI}} + 10q\log_{10}(\cos\zeta)$ with `q = {{PATCH_Q}}` (`HPBW = {{PATCH_HPBW_DEG}}°`, `EIRP = {{UAV_EIRP_MIN_DBW}}–{{UAV_EIRP_MAX_DBW}} dBW`). The HAPS receiver uses `G_r = {{HAPS_GR_DBI}} dBi`, ground-looking `T_a = {{HAPS_TA_K}} K` → `T_sys = {{HAPS_TSYS_K}} K`, `G/T = {{HAPS_GOT_DB_K}} dB/K`:

{{TABLE_ACCESS_UAVS}}

At {{F_ACCESS_GHZ}} GHz, even a severe 50 mm/h storm reduces UAV 4 margin by only **{{UAV4_RAIN_DROP_DB}} dB** ({{UAV4_MRG_CLR_DB}} → {{UAV4_MRG_R50_DB}} dB). *Why {{PT_UAV_W}} W per UAV?* At `ζ = {{P1_UAV4_ZEN_DEG}}°`, the `cos²(ζ)` patch already rolls off by **`{{P1_UAV4_ROLLOFF_DB}} dB`** (`G_t = {{P1_UAV4_GT_DBI}} dBi`). Keeping **{{PT_UAV_W}} W** delivers `{{UAV4_MRG_CLR_DB}} dB` nominal (`{{SK_UAV4_MRG_CLR_DB}} dB` SK worst-case)—sensible headroom for banking and airframe shadowing.

### 4.2 Detailed Line-by-Line Budgets (Worst-Case UAV 4 & Baseline Feeder {{F1_ID}})

{{TABLE_DETAILED_LB}}

Notice how **sky-looking rain noise** degrades the GS receiver by **{{F1_GOT_RAIN_PEN_15_DB}} dB** in $G/T$ (`{{F1_GOT_CLR_DB_K}} → {{F1_GOT_R15_DB_K}} dB/K`) at 15 mm/h on top of the {{F1_AR_R15_P618_DB}} dB attenuation, whereas the ground-looking HAPS receiver already sees warm Earth (`{{HAPS_TA_K}} K`).

---

## 5. Channel Conditions: UAV Position, Rainfall & Propagation Delay

### 5.1 UAV Position Sweep

As a UAV flies outward from HAPS nadir (`0 → {{X_SWEEP_MAX_KM}} km`), slant range grows from `{{D_SWEEP_MIN_KM}}` to `{{D_SWEEP_MAX_KM}} km`, elevation drops to `{{EL_SWEEP_MIN_DEG}}°`, and the `cos²(ζ)` patch rolls off sharply—crossing `0 dB` margin at **`{{X_UAV_MAX_STR}}`** (clear sky and 50 mm/h curves practically overlap at {{F_ACCESS_GHZ}} GHz).

![UAV position sweep: range, elevation and link margin](../outputs/figures/fig4_uav_position_sweep.png)

### 5.2 Feeder Rainfall Impact: P.618-Based Approximation vs. Uniform-Layer Model

At {{F1_GHZ}} GHz (`{{P1_ID}}`, `L_rain = {{P1_GS_LRAIN_KM}} km`), rain both attenuates the signal and increases GS antenna noise temperature toward `T_m = {{F1_TM_RAIN_K}} K`. **Model caveat:** Our `P.618-approx.` applies ITU-R P.618's horizontal path-reduction factor $r_{0.01}$ (formally defined for the 0.01% exceedance rain rate $R_{0.01}$) across arbitrary rain rates $R$ rather than executing the full statistical exceedance-probability method for Muğla. Accordingly, both `P.618-approx.` and the conservative uniform-layer bound are reported side by side:

{{TABLE_FEEDER_RAIN}}

The conservative uniform-layer model assumes constant heavy rain across the entire {{P1_GS_LRAIN_KM}} km path and predicts outage above **{{F1_MAXR_UNIF}}**, whereas the `P.618-approx.` path-reduction accounts for localized storm cells and maintains **{{F1_MRG_R50_P618_DB}} dB margin at 50 mm/h** (`{{SK_GS_MRG_R50_DB}} dB` SK worst-case; max tolerable rate: **{{F1_MAXR_P618}}**).

![Feeder rainfall impact and sky-noise rise](../outputs/figures/fig5_rain_impact_comparison.png)

### 5.3 Total End-to-End Propagation Delay

One-way propagation delay $\tau_{\text{prop}} = (d_{\text{UAV–HAPS}} + d_{\text{HAPS–GS}}) / c$:
* **Theoretical minimum** (both hops at nadir, `A_min = {{A_MIN_KM}} km`): **{{TAU_MIN_MS}} ms ({{TAU_MIN_US}} μs)**
* **Baseline {{P1_ID}} (UAV 1–{{NUM_UAVS}}):** **{{TAU_P1_LIST}} ms**
* **Worst-case {{P1_ID}}** (SK cylinder edge, `A_max = {{A_MAX_KM}} km`, UAV 4): **{{TAU_MAX_MS}} ms ({{TAU_MAX_US}} μs)**

Stratospheric propagation delay is sub-millisecond—orders of magnitude smaller than video encoding, FEC interleaving, and packet-buffering latency (typically tens of milliseconds).

---

## 6. Alternative Design Comparisons & Coverage Boundaries

### 6.1 Complete Comparison Matrix (All Positions, Bands/Modulations & Power/Apertures)

**A. HAPS Position Comparison ({{F1_ID}}: {{F1_GHZ}} GHz {{F1_MOD}}, {{A1_ID}}):**

{{TABLE_ALT_POSITIONS}}

*Placement rationale (calculated RF physics, no arbitrary elevation cutoff):* Because the UAVs cruise at `{{H_UAV_KM}} km` MSL—above Muğla's ~1–1.5 km ridges—upward UAV→HAPS rays are **not** terrain-blocked even at **{{P2_ID}}**. Instead, the real constraint is the UAV upward patch pattern (`cos²(ζ)`, `HPBW = {{PATCH_HPBW_DEG}}°`): at **{{P2_ID}}**, UAV 4 views the HAPS at `ζ = {{P2_UAV4_ZEN_DEG}}°`, suffering **`{{P2_UAV4_ROLLOFF_DB}} dB`** roll-off (`G_t = {{P2_UAV4_GT_DBI}} dBi`), which pulls UAV 4 down to **`{{P2_UAV4_MRG_DB}} dB`** (`{{P2_SK_UAV4_MRG_DB}} dB` SK worst-case!). At **{{P1_ID}}**, UAV 4 sits at `ζ = {{P1_UAV4_ZEN_DEG}}°` (`{{P1_UAV4_ROLLOFF_DB}} dB`), keeping access at `{{UAV4_MRG_CLR_DB}} dB` and raising the **weakest-link margin to `{{P1_WEAKEST_MRG_DB}} dB`** (SK `{{P1_SK_WEAKEST_MRG_DB}} dB`). **{{P2_ID}}** is only a storm fallback if outer UAVs move closer or adopt gimbaled/higher-gain antennas.

**B. Feeder Frequency & Modulation Comparison (at {{P1_ID}}, {{A1_ID}}):**

{{TABLE_ALT_FREQ_MOD}}

*Note:* **{{F4_ID}}** is a non-compliant sub-6 GHz engineering benchmark only (Res. 221 allocates `2110–2170 MHz` strictly to HIBS service/access links, not feeder links).

**C. Power vs. Aperture Comparison (at {{P1_ID}}, {{F1_GHZ}} GHz {{F1_MOD}}):**

{{TABLE_ALT_APERTURE}}

*Note:* **{{A2_ID}}** and **{{A3_ID}}** are **not** iso-(`EIRP + G_r`) trades (`{{A2_ID}}` adds `{{A2_NET_DELTA_DB}} dB` net; `{{A3_ID}}` adds `{{A3_NET_DELTA_DB}} dB` net). **{{A1_ID}}** (`{{F1_DRX_M}} m`, `θ_3dB ≈ {{A1_GS_HPBW_DEG}}°`) is kept as the compact portable/rooftop baseline for easier tracking and lower wind load, while **{{A3_ID}}** (`{{A3_DRX_M}} m`, `θ_3dB ≈ {{A3_GS_HPBW_DEG}}°`) is the recommended fixed-site upgrade.

![Alternative design comparisons matrix](../outputs/figures/fig6_alternative_designs_matrix.png)

### 6.2 Geometric Footprint vs. Link-Budget-Limited Coverage Boundary

Around **{{P1_ID}}** (`H = {{H_HAPS_KM}} km`, `h_GS = {{H_GS_KM}} km`), geometric elevation thresholds yield large footprints, but **geometry alone does not guarantee service coverage**:

* Geometric $\theta_{\min} = {{EL_TH1}}^\circ$: radius = **{{GEO_R_15_KM}} km** ({{GEO_A_15_KM2}} km²)
* Geometric $\theta_{\min} = {{EL_TH2}}^\circ$: radius = **{{GEO_R_20_KM}} km** ({{GEO_A_20_KM2}} km²)
* Geometric $\theta_{\min} = {{EL_TH3}}^\circ$: radius = **{{GEO_R_30_KM}} km** ({{GEO_A_30_KM2}} km²)
* **Usable 50 mm/h storm boundary (Margin ≥ 0 dB):**
  * **{{F1_ID}} ({{F1_GHZ}} GHz {{F1_MOD}}):** **{{R_LIM_F1_50_KM}} km** (**~{{F1_COV_PCT_OF_15}}%** of the {{EL_TH1}}° geometric radius; Muğla GS sits at `{{P1_GS_X_KM}} km`)
  * **{{F3_ID}} ({{F3_GHZ}} GHz {{F3_MOD}}):** **{{R_LIM_F3_50_KM}} km**

![Coverage boundaries: geometric vs link-budget contours](../outputs/figures/fig7_coverage_boundaries.png)

---

## 7. Conclusions & Recommendations

1. **Selected Baseline (`{{P1_ID}} + Sunglider-class + {{F_ACCESS_GHZ}} GHz FDMA + {{F1_ID}} {{F1_GHZ}} GHz {{F1_MOD}} + {{A1_ID}}`):** Delivers {{RB_AGG_NET_MBPS}} Mbit/s net ({{RB_AGG_INFO_MBPS}} Mbit/s info) imagery with **{{UAV_MRG_MIN_DB}}–{{UAV_MRG_MAX_DB}} dB** access margins (`cos²(ζ)` patch modeled; `{{SK_UAV4_MRG_CLR_DB}} dB` SK), **{{F1_MRG_CLR_DB}} dB** clear-sky / **{{F1_MRG_R15_DB}} dB** moderate-rain / **{{F1_MRG_R50_P618_DB}} dB** severe-storm feeder margins (`P.618-approx.`, `{{SK_GS_MRG_R50_DB}} dB` SK, `{{F1_MRG_R50_UNIF_DB}} dB` uniform bound), beating **{{P2_ID}}** on weakest-link margin (`{{P1_WEAKEST_MRG_DB}}` vs. `{{P2_WEAKEST_MRG_DB}} dB` nom; `{{P1_SK_WEAKEST_MRG_DB}}` vs. `{{P2_SK_UAV4_MRG_DB}} dB` SK) at **{{A1_BUS_DC_W}} W** DC payload draw.
2. **Adaptive Operational Upgrades:** For extreme storm seasons (if outer UAVs move closer or use higher-gain tracking antennas), repositioning toward **{{P2_ID}}** (`{{P2_XY}}` km) adds **{{P2_MINUS_P1_R50_DB}} dB** at the GS (`{{P2_GS_MRG50_DB}} dB` @50 mm/h). For fixed-site GS installations, deploying **{{A3_ID}}** ({{A3_DRX_M}} m GS dish, `{{A3_GS_HPBW_DEG}}°` beamwidth) gains **{{A3_MINUS_A1_MRG_DB}} dB** with lower HAPS DC draw ({{A3_BUS_DC_W}} W), or implementing **ACM** (switching {{F2_ID}} {{F2_MOD}} ↔ {{F1_ID}} {{F1_MOD}}) saves 50% bandwidth in clear sky while preserving storm availability.
3. **Key Takeaway:** Always separate regulatory band eligibility (Region 1 ≠ Region 2), platform energy balance, rain-layer noise physics, and link-budget margins from pure geometric footprints.

---

## References

1. **EE 563 Course Slides:** *Week 4: HAPS Platforms and Types*; *RF Link Budgets for UAV, HAPS and Satellite Links*; *UAV and HAPS Link Calculations*; *Frequency Regulations for UAV and HAPS*.
2. **ITU Radio Regulations**, No. 1.66A (HAPS definition), WRC-19 **Res. 167** (31.0–31.3 GHz), WRC-23 **Res. 221** (HIBS).
3. **ITU-R Report F.2439-0 (2018):** Deployment and technical characteristics for HAPS fixed-service studies (station-keeping cylinder).
4. **ITU-R P.525-5:** Calculation of free-space attenuation.
5. **ITU-R P.838-3, P.839-4 & P.618:** Specific rain attenuation, rain height, and horizontal path-reduction factor (`P.618-approx.` used here).
6. **G. Karabulut Kurt et al. (2021):** *A Vision and Framework for the High Altitude Platform Station (HAPS) Networks of the Future*, arXiv:2007.15088.
7. **CEPT ECC/DEC/(22)07** & **SHGM SHT-İHA** (Türkiye UAV/BTK frequency assignment framework).
