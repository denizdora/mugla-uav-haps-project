# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

> **Auto-generated document:** Every number and table below is pulled directly from [`outputs/metrics.json`](../outputs/metrics.json) by [`matlab/generate_docs.m`](../matlab/generate_docs.m). To update prose, edit [`docs/templates/report_draft.md.tpl`](templates/report_draft.md.tpl).

**Course:** EE 563 — UAV, HAPS, and Satellite Communications  
**Group Size:** 2 Students  
**Simulation Environment:** Base MATLAB (no external toolboxes required) — see [`matlab/`](../matlab)  
**Verified Outputs:** [`outputs/results_summary.txt`](../outputs/results_summary.txt), [`outputs/metrics.json`](../outputs/metrics.json), and [`outputs/summary_tables.xlsx`](../outputs/summary_tables.xlsx)

---

## Abstract

This report designs and evaluates a two-hop UAV–HAPS–Ground Station (GS) communication architecture delivering real-time imagery from 4 forest-fire monitoring UAVs operating over coverage-less terrain around Muğla, Türkiye, to the Muğla Fire Management Center via a High-Altitude Platform Station (HAPS) at 20.0 km altitude (Mean Sea Level, MSL). All calculations adhere to ITU Region 1 frequency allocations, strict RF link-budget reference-plane accounting (zero double-counting of aperture efficiency, feeder loss, or receiver noise figure), and joint platform power constraints. Using a heavily commented base-MATLAB simulation suite, the baseline configuration—a Sunglider-class solar fixed-wing HALE HAPS at position **P1** (`[0, -25]` km), an S-band **FDMA** access link at **2.55 GHz** (QPSK, 20.00 MHz total, upward Balanis `cos²(ζ)` microstrip patch), and a **31.15 GHz** feeder link (QPSK, 17.50 MHz occupied)—achieves **9.74–20.69 dB** access margins (`8.30 dB` SK worst-case), **36.30 dB** clear-sky feeder margin, **22.55 dB** moderate-rain (15 mm/h) margin, and **6.10 dB** severe-storm (50 mm/h, **P.618-based path-reduction approximation**; `-5.09 dB` uniform-layer bound) margin at a total payload DC draw of **73.86 W** (24.6% of available platform payload power). Accounting for off-zenith patch roll-off, **P1** achieves a higher calculated weakest-link margin (`6.10 dB` nom / `3.92 dB` SK) than **P2** (`2.84 dB` nom / `1.67 dB` SK).

---

## 1. Mission Scenario, Service Requirements & Operating Geometry

### 1.1 Service Demand & End-to-End Architecture

4 fixed-wing forest-fire monitoring UAVs patrol forested terrain south of Muğla without terrestrial cellular infrastructure, each generating **5.00 Mbit/s** of net compressed thermal/EO imagery (**20.00 Mbit/s** aggregate net rate). Adding a **5% framing, packetization, and telemetry overhead** yields:

$$R_{b,\text{info,UAV}} = 5.00 \times 1.05 = 5.25\text{ Mbit/s}, \qquad R_{b,\text{agg,info}} = 4 \times 5.25 = 21.00\text{ Mbit/s}$$

The communication path consists of two hops: **UAV 1–4 → HAPS (access links)**, where the HAPS demodulates, aggregates, and re-modulates all 4 streams, followed by **HAPS → Muğla Fire Management Center (feeder link)**.

### 1.2 Coordinate System, Datum & Station-Keeping Envelope

All altitudes share a single datum (**MSL**) to eliminate reference-height errors:

* **Ground Station (Muğla Fire Management Center):** local origin `[0, 0]` km (~37.2153° N, 28.3636° E), `h_GS = 0.660 km` MSL.
* **UAV Patrol Locations** (all cruising at `h_UAV = 2.500 km` MSL to clear ~1–1.5 km coastal ridges and smoke plumes):
  * UAV 1 (Ula Forest): `[+5, -15]` km
  * UAV 2 (Gokova Zone Center): `[-5, -25]` km
  * UAV 3 (Marmaris Forest Edge): `[-10, -45]` km
  * UAV 4 (Koycegiz / Outer Edge): `[+25, -40]` km
* **HAPS Nominal Altitude & ITU-R F.2439-0 Station-Keeping Cylinder:** nominal `H = 20.0 km` MSL, horizontal flight radius `R_HAPS = 3.0 km`, vertical bounds `A_min = 19.5 km` to `A_max = 20.5 km`.
* **Candidate HAPS Horizontal Positions:** **P1** `[0, -25]` km (baseline, highest calculated weakest-link margin with `cos²(ζ)` patch pattern), **P2** `[0, 0]` km (directly above Muğla GS; higher feeder margin, lower UAV 4 off-zenith gain), and **P3** `[0, -40]` km (over distant fire edge).

![Muğla operating area and vertical cross-section](../outputs/figures/fig1_scenario_geometry_mugla.png)

### 1.3 Flat-Earth vs. Spherical-Earth Geometry Verification

For spherical Earth (`R_e = 6371.0 km`), with `r_0 = R_e + h_0`, `r_1 = R_e + H`, and central Earth angle `β = x / R_e`:

$$d_{\text{sph}} = \sqrt{r_0^2 + r_1^2 - 2 r_0 r_1 \cos\beta}, \qquad \sin\theta = \frac{r_1\cos\beta - r_0}{d_{\text{sph}}}, \qquad \zeta = 90^\circ - \theta$$

Every geometry call in `calc_geometry.m` cross-checks this against the inverse formula `d_sph = -r_0 sin(θ) + √(r_1² - (r_0 cos θ)²)` to `< 10⁻⁶ km`.

| HAPS Pos | Link | $x$ [km] | $d_{\text{flat}}$ [km] | $d_{\text{sph}}$ [km] | Flat Err. [%] | $\theta$ [deg] | $\zeta$ [deg] | $L_{\text{rain}}$ [km] | $\tau$ [ms] |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **P1** `[0, -25]` | UAV 1 (Ula Forest) | 11.18 | 20.77 | 20.78 | -0.051 | 57.33 | 32.67 | 0.83 | 0.0693 |
| **P1** `[0, -25]` | UAV 2 (Gokova Zone Center) | 5.00 | 18.20 | 18.20 | -0.013 | 74.01 | 15.99 | 0.73 | 0.0607 |
| **P1** `[0, -25]` | UAV 3 (Marmaris Forest Edge) | 22.36 | 28.39 | 28.43 | -0.109 | 37.90 | 52.10 | 1.14 | 0.0948 |
| **P1** `[0, -25]` | UAV 4 (Koycegiz / Outer Edge) | 29.15 | 34.00 | 34.05 | -0.130 | 30.80 | 59.20 | 1.37 | 0.1136 |
| **P1** `[0, -25]` | **HAPS → Muğla GS** | 25.00 | 31.61 | 31.64 | -0.101 | 37.57 | 52.43 | **4.17** | 0.1055 |
| **P2** `[0, 0]` | UAV 4 | 47.17 | 50.31 | 50.39 | -0.155 | 20.11 | 69.89 | 2.04 | 0.1681 |
| **P2** `[0, 0]` | HAPS → Muğla GS | 0.00 | 19.34 | 19.34 | 0.000 | 90.00 | 0.00 | **2.54** | 0.0645 |
| **P3** `[0, -40]` | UAV 4 | 25.00 | 30.52 | 30.55 | -0.118 | 34.83 | 55.17 | 1.23 | 0.1019 |
| **P3** `[0, -40]` | HAPS → Muğla GS | 40.00 | 44.43 | 44.49 | -0.131 | 25.59 | 64.41 | **5.88** | 0.1484 |

**Key geometric findings:**
* Flat-Earth slant-range error is small (≤ 0.155%) across the baseline geometry because elevation angles stay above 20.1°, but spherical-Earth geometry is used throughout for rigor and coverage-boundary accuracy.
* Under **station-keeping cylinder extremes** at **P1** (`R_HAPS = 3.0 km`, `A = 19.5–20.5 km`), UAV 4 slant range increases from `34.05` to `36.90 km` (off-zenith angle grows from `59.20°` to `62.32°`, lowering `cos²(ζ)` patch gain), and GS feeder range increases from `31.64` to `34.35 km` (elevation drops from `37.57°` to `33.77°`). At **P2**, UAV 4 moves out to `ζ = 71.54°` (`θ = 18.46°`).
* Notice the **rain-layer asymmetry** (`h_rain = 3.2 km`): UAVs at 2.500 km traverse only `0.7 km` vertically (`L_rain = 0.73–1.37 km`), whereas the Muğla GS at 0.660 km traverses `2.54 km` vertically (`L_rain = 2.54–5.88 km`).

---

## 2. Platform Selection, Payload DC Power & Night-Time Energy Budget

### 2.1 UAV & HAPS Platform Selection

* **UAVs:** Tactical fixed-wing electric/hybrid UAVs (multi-hour patrol endurance at 2.500 km MSL, well above Muğla's ~1–1.5 km coastal ridges) equipped with an upward microstrip patch antenna modeled with a **Balanis `cos^q(ζ)` radiation pattern** (`q = 2.0`, `HPBW = 90°`, boresight peak `G₀ = 6.0 dBi`, avoiding heavy gimbals) and a linearized 2.00 W RF transmitter at 2.55 GHz.
* **HAPS Comparison (Week 4 Taxonomy):**

| Platform Class | Lift / Control | Avail. Payload Power | Station-Keeping | Feasibility & Selection Rationale |
|---|---|---:|---|---|
| **Balloon (Loon-class)** | Buoyancy / wind-layer drift | ~150 W | Unbounded drift (`R = ∞`) | **Rejected:** cannot hold persistent fixed coverage over Muğla without a multi-balloon fleet. |
| **Airship (Stratobus-class)** | Buoyancy + electric thrusters | ~2500 W | Active hold (`R ≈ 1 km`) | **Alternative:** ample payload power, but severe wind-drag power scaling ($P \propto v^3$: **1.5 kW → 5.1 kW → 12.0 kW** at 10, 15, 20 m/s wind). |
| **Fixed-Wing HALE (Zephyr-class)** | Aerodynamic lift | ~100 W | Loiter circle (`R ≈ 3 km`) | **Marginal:** passes baseline DC draw at **73.9% utilization** (81.8% for A2), leaving limited growth margin. |
| **Fixed-Wing HALE (Sunglider-class)** | Aerodynamic lift | **~300 W** | Loiter circle (`R ≈ 3 km`) | **Selected Baseline:** proven stratospheric flight capability, bounded loiter station-keeping, and **24.6% payload power utilization**. |

### 2.2 Bottom-Up HAPS Communication Payload DC Power & Battery Sizing

Total bus DC draw accounts for power amplifier drain efficiency (`η_PA = 25%` at output back-off) and DC-DC conversion (`η_DC = 88%`). Non-PA subsystem values (`12.0, 25.0, 15.0, 12.0 W`) are **assumed class-level engineering estimates** for a 4-channel regenerative relay, not vendor datasheet specifications:

| Subsystem | A1: Balanced (0.25 W) | A2: High Pwr (2.00 W) | A3: Low Pwr (0.10 W) |
|---|---:|---:|---:|
| Feeder PA DC Draw ($P_{\text{tx}} / 0.25$) | 1.00 W | 8.00 W | 0.40 W |
| 4-Ch Access Rx Front-End (assumed) | 12.00 W | 12.00 W | 12.00 W |
| Baseband Demod, Aggregation & FEC (assumed) | 25.00 W | 25.00 W | 25.00 W |
| 2-Axis Feeder Dish Gimbal & Pointing (assumed) | 15.00 W | 15.00 W | 15.00 W |
| Stratospheric Thermal Control (assumed) | 12.00 W | 12.00 W | 12.00 W |
| Regulated Subtotal | 65.00 W | 72.00 W | 64.40 W |
| DC-DC Converter Losses (`η = 88%`) | 8.86 W | 9.82 W | 8.78 W |
| **Total Payload DC Bus Power** | **73.86 W** | **81.82 W** | **73.18 W** |
| **Payload Night Energy (12 h, 80% DoD)** | **1.108 kWh (4.43 kg)** | **1.227 kWh (4.91 kg)** | **1.098 kWh (4.39 kg)** |
| Utilization vs. Zephyr / Sunglider / Stratobus | 73.9% / **24.6%** / 3.0% | 81.8% / 27.3% / 3.3% | 73.2% / 24.4% / 2.9% |

*Night-time energy sizing check (Week 4 Slide 22, 12 h night, 80% usable DoD, 250 Wh/kg Li-ion):*
* **Communication payload only (A1):** $E_{\text{req}} = 73.86 \times 12 = 0.886\text{ kWh} \implies E_{\text{nom}} = 0.886 / 0.80 = 1.108\text{ kWh}$ (**4.43 kg**).
* *Propulsion note:* Full-aircraft battery sizing for a Sunglider-class HALE (~78 m wingspan, 10 electric motors) requires multi-kW proprietary propulsion power data outside the scope of this communication payload study and is therefore intentionally omitted.

![HAPS payload DC power budget and airship wind scaling](../outputs/figures/fig2_haps_power_and_wind.png)

---

## 3. Frequency Regulations, Transmission & Multiple-Access Design

### 3.1 ITU Region 1 & Türkiye Regulatory Compliance

Because **Türkiye belongs to ITU Region 1**, the WRC-19 **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands (Region 2 Americas only) **cannot be used**. All selected bands are Region 1 / worldwide compliant:

* **UAV → HAPS Access Link (2.55 GHz):** Inside **WRC-23 HIBS (2500–2690 MHz)** and **CEPT ECC/DEC/(22)07 (2500–2620 MHz)**. In Türkiye, operational deployment requires mobile-operator coordination and **BTK frequency assignment**. UAV C2 control links are kept separate (e.g., 5030–5091 MHz aeronautical mobile allocation / SHGM SHT-İHA rules).
* **HAPS → GS Feeder Baseline F1 (31.15 GHz):** Worldwide HAPS fixed-service band **31.0–31.3 GHz** (WRC-19 **Res. 167**), respecting out-of-band emission limits protecting passive Earth-exploration services in 31.3–31.8 GHz.
* **Feeder Alternatives:** **F3** uses **38.50 GHz** (worldwide HAPS FS 38.0–39.5 GHz). **F4** (**2.15 GHz**) is included **strictly as a rain-immune sub-6 GHz engineering benchmark**: under ITU RR **5.388A / Resolution 221 (Rev.WRC-23)**, `2110–2170 MHz` is identified **solely for HIBS service (access) links to IMT user terminals, not dedicated gateway/feeder links**, and it also requires impractical `0.60 m / 1.20 m` dishes.

### 3.2 Symbol Rate, Bandwidth & FDMA vs. TDMA Comparison

Both baseline links use **QPSK** (`2` bits/sym), rate-**0.75 FEC**, and root-raised-cosine shaping (`α = 0.25`, required $E_b/N_0 = 4.5\text{ dB}$ for BER = $10^{-6}$ including 1.0 dB implementation loss):

* **Per-UAV Access Channel (FDMA):**
  $$R_s = \frac{R_{b,\text{info}}}{R_c \log_2 M} = \frac{5.25\text{ Mbit/s}}{0.75 \times 2} = 3.500\text{ Msym/s}, \qquad B_{\text{occ}} = R_s(1+\alpha) = 4.375\text{ MHz}$$
  Allocating **5.0 MHz** channel spacing provides **0.625 MHz guard band** per channel → **20.00 MHz total RF bandwidth**.
* **Aggregated Feeder Link (F1, 31.15 GHz QPSK):** $R_s = 14.00\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{17.50\text{ MHz}}$.
* **Aggregated Feeder Link (F2, 31.15 GHz 16QAM):** $R_s = 7.00\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{8.75\text{ MHz}}$ (half bandwidth, higher $E_b/N_0$ requirement: 8.5 dB).

| Metric | FDMA (Selected Baseline) | TDMA (Alternative, 8% Overhead) |
|---|---|---|
| Burst / Channel Symbol Rate | 3.500 Msym/s per UAV | 15.120 Msym/s shared |
| Occupied / Total RF Bandwidth | 4.375 MHz/ch (**20.00 MHz** allocated) | **18.900 MHz** shared |
| Peak UAV RF Transmit Power (equal $E_b/N_0$) | **2.00 W (33.01 dBm)** | **8.64 W (39.37 dBm, +6.35 dB penalty)** |
| Timing / Guard Requirement | Frequency guard band (0.625 MHz) | Min diff. prop. guard time = **52.85 μs** + dynamic ranging |
| Overall Suitability | **Preferred** — continuous low-power PA, no tight sync | Penalizes small-UAV battery/PA linearity & complexity |

![FDMA channel plan and FDMA vs TDMA comparison](../outputs/figures/fig3_fdma_vs_tdma_and_spectrum.png)

---

## 4. RF Link Budgets (Reference-Plane Consistent)

All budgets refer carrier power $C$ and system noise temperature $T_{\text{sys}}$ back to the **receiver antenna terminal** ($T_{\text{sys}} = T_{a,\text{eff}} + (L_{\text{feed}}-1)T_{\text{phys}} + L_{\text{feed}} T_e$, without subtracting $L_{\text{feed}}$ a second time from $C$). Link margin is kept strictly separate from physical path loss. Every internal MATLAB consistency assertion (`C/N + 10log₁₀(B_n) = C/N₀` and `Eb/N₀ = C/N + 10log₁₀(B_n/R_b)`) passed to `< 10⁻⁶ dB`.

### 4.1 UAV 1–4 → HAPS Access Link (2.55 GHz, FDMA, QPSK, P1)

UAV transmit gain follows the zenith-angle-dependent Balanis microstrip patch model $G_t(\zeta)\,[\text{dBi}] = 6.0 + 10q\log_{10}(\cos\zeta)$ with `q = 2.0` (`HPBW = 90°`, `EIRP = 2.20–7.67 dBW`). The HAPS receiver uses `G_r = 12.00 dBi`, ground-looking `T_a = 290.0 K` → `T_sys = 638.9 K`, `G/T = -16.05 dB/K`:

| UAV | $d_{\text{sph}}$ [km] | $\zeta$ [deg] | $G_t(\zeta)$ [dBi] | $L_{\text{FS}}$ [dB] | $A_{\text{rain}}$ @50 | $C/N_0$ [dB-Hz] | $E_b/N_0$ [dB] | Margin (Clr) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| UAV 1 (Ula Forest) | 20.78 | 32.67 | 4.50 | 126.93 | 0.008 dB | 90.08 | 22.88 | **18.38 dB** |
| UAV 2 (Gokova Zone Center) | 18.20 | 15.99 | 5.66 | 125.78 | 0.007 dB | 92.39 | 25.19 | **20.69 dB** |
| UAV 3 (Marmaris Forest Edge) | 28.43 | 52.10 | 1.77 | 129.65 | 0.010 dB | 84.60 | 17.40 | **12.90 dB** |
| UAV 4 (Koycegiz / Outer Edge) | 34.05 | 59.20 | 0.19 | 131.22 | 0.012 dB | 81.44 | 14.24 | **9.74 dB** |

At 2.55 GHz, even a severe 50 mm/h storm reduces UAV 4 margin by only **0.01 dB** (9.74 → 9.73 dB). *Why 2.00 W per UAV?* At `ζ = 59.20°`, the `cos²(ζ)` patch already rolls off by **`-5.81 dB`** (`G_t = 0.19 dBi`). Keeping **2.00 W** delivers `9.74 dB` nominal (`8.30 dB` SK worst-case)—sensible headroom for banking and airframe shadowing.

### 4.2 Detailed Line-by-Line Budgets (Worst-Case UAV 4 & Baseline Feeder F1)

| Budget Line Item | UAV 4 → HAPS (Clr) | UAV 4 → HAPS (50 mm/h) | HAPS → GS F1 (Clr) | HAPS → GS F1 (15 mm/h) |
|---|---:|---:|---:|---:|
| Slant Range $d_{\text{sph}}$ [km] | 34.05 | 34.05 | 31.64 | 31.64 |
| Elevation Angle $\theta$ [deg] | 30.80 | 30.80 | 37.57 | 37.57 |
| Tx Power $P_t$ [dBW] | 3.01 | 3.01 | -6.02 | -6.02 |
| Tx Feeder Loss $L_{\text{tx}}$ [dB] | 1.00 | 1.00 | 1.50 | 1.50 |
| Tx Antenna Gain $G_t$ [dBi] | 0.19 | 0.19 | 31.58 | 31.58 |
| **EIRP [dBW]** | **2.20** | **2.20** | **24.06** | **24.06** |
| Free-Space Path Loss $L_{\text{FS}}$ [dB] | 131.22 | 131.22 | 152.32 | 152.32 |
| Rain Attenuation $A_{\text{rain}}$ (prim) [dB] | 0.00 | 0.01 | 0.00 | 11.67 |
| Gas + Cloud Loss [dB] | 0.08 | 0.08 | 0.75 | 0.75 |
| Pointing + Pol + Other [dB] | 2.00 | 2.00 | 1.80 | 1.80 |
| **Total Path Loss $L_{\text{path}}$ [dB]** | **133.30** | **133.31** | **154.88** | **166.54** |
| Rx Antenna Gain $G_r$ [dBi] | 12.00 | 12.00 | 41.47 | 41.47 |
| Effective Antenna Temp $T_a$ [K] | 290.0 | 290.0 | 45.0 | **250.0** |
| System Noise Temp $T_{\text{sys}}$ [K] | 638.9 | 638.9 | 333.6 | **538.6** |
| **Rx Figure of Merit $G/T$ [dB/K]** | **-16.05** | **-16.05** | **16.24** | **14.16** |
| Received Carrier $C$ [dBW] | -119.10 | -119.11 | -89.35 | -101.01 |
| Noise Power $N$ (in $B_n = R_s$) [dBW] | -135.10 | -135.10 | -131.91 | -129.82 |
| $C/N_0$ [dB-Hz] | 81.44 | 81.43 | 114.02 | 100.27 |
| $C/N$ [dB] | 16.00 | 15.99 | 42.56 | 28.81 |
| Available $E_b/N_0$ [dB] | 14.24 | 14.23 | 40.80 | 27.05 |
| Required $E_b/N_0$ [dB] | 4.50 | 4.50 | 4.50 | 4.50 |
| **LINK MARGIN (Nominal) [dB]** | **9.74** | **9.73** | **36.30** | **22.55** |
| **Margin — SK Worst-Case [dB]** | **8.30** | — | **35.54** | **21.13** |

Notice how **sky-looking rain noise** degrades the GS receiver by **2.08 dB** in $G/T$ (`16.24 → 14.16 dB/K`) at 15 mm/h on top of the 11.67 dB attenuation, whereas the ground-looking HAPS receiver already sees warm Earth (`290.0 K`).

---

## 5. Channel Conditions: UAV Position, Rainfall & Propagation Delay

### 5.1 UAV Position Sweep

As a UAV flies outward from HAPS nadir (`0 → 70 km`), slant range grows from `17.5` to `72.3 km`, elevation drops to `13.7°`, and the `cos²(ζ)` patch rolls off sharply—crossing `0 dB` margin at **`~56 km`** (clear sky and 50 mm/h curves practically overlap at 2.55 GHz).

![UAV position sweep: range, elevation and link margin](../outputs/figures/fig4_uav_position_sweep.png)

### 5.2 Feeder Rainfall Impact: P.618-Based Approximation vs. Uniform-Layer Model

At 31.15 GHz (`P1`, `L_rain = 4.17 km`), rain both attenuates the signal and increases GS antenna noise temperature toward `T_m = 265 K`. **Model caveat:** Our `P.618-approx.` applies ITU-R P.618's horizontal path-reduction factor $r_{0.01}$ (formally defined for the 0.01% exceedance rain rate $R_{0.01}$) across arbitrary rain rates $R$ rather than executing the full statistical exceedance-probability method for Muğla. Accordingly, both `P.618-approx.` and the conservative uniform-layer bound are reported side by side:

| Rain Rate $R$ [mm/h] | $\gamma_r$ [dB/km] | $A_{\text{rain}}$ (P.618-approx.) [dB] | $A_{\text{rain}}$ (Unif.) [dB] | $T_a$ [K] | $T_{\text{sys}}$ [K] | Margin (P.618-approx.) [dB] | Margin (Unif.) [dB] |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 0.000 | 0.00 | 0.00 | 45.0 | 333.6 | **36.30** | **36.30** |
| 5 | 1.031 | 4.30 | 4.30 | 183.2 | 471.8 | **30.49** | **30.49** |
| 15 | 2.961 | 11.67 | 12.34 | 250.0 | 538.6 | **22.55** | **21.86** |
| 30 | 5.760 | 19.51 | 24.00 | 262.5 | 551.2 | **14.61** | **10.11** |
| 50 | 9.407 | 28.00 | 39.19 | 264.7 | 553.3 | **6.10** | **-5.09** |

The conservative uniform-layer model assumes constant heavy rain across the entire 4.17 km path and predicts outage above **~43 mm/h**, whereas the `P.618-approx.` path-reduction accounts for localized storm cells and maintains **6.10 dB margin at 50 mm/h** (`3.92 dB` SK worst-case; max tolerable rate: **>60 mm/h**).

![Feeder rainfall impact and sky-noise rise](../outputs/figures/fig5_rain_impact_comparison.png)

### 5.3 Total End-to-End Propagation Delay

One-way propagation delay $\tau_{\text{prop}} = (d_{\text{UAV–HAPS}} + d_{\text{HAPS–GS}}) / c$:
* **Theoretical minimum** (both hops at nadir, `A_min = 19.5 km`): **0.1195 ms (119.5 μs)**
* **Baseline P1 (UAV 1–4):** **0.1748, 0.1663, 0.2004, 0.2191 ms**
* **Worst-case P1** (SK cylinder edge, `A_max = 20.5 km`, UAV 4): **0.2377 ms (237.7 μs)**

Stratospheric propagation delay is sub-millisecond—orders of magnitude smaller than video encoding, FEC interleaving, and packet-buffering latency (typically tens of milliseconds).

---

## 6. Alternative Design Comparisons & Coverage Boundaries

### 6.1 Complete Comparison Matrix (All Positions, Bands/Modulations & Power/Apertures)

**A. HAPS Position Comparison (F1: 31.15 GHz QPSK, A1):**

| Position | UAV 4 $\zeta$ | $G_t(\zeta)$ [dBi] | UAV 4 Mrg (Clr) | GS Mrg (0) | GS Mrg (15) | GS Mrg (50) | Weakest Link |
|---|---:|---:|---:|---:|---:|---:|---:|
| **P1** `[0, -25]` | 59.20° | 0.19 | 9.74 dB | 36.30 dB | 22.55 dB | 6.10 dB | **6.10 dB** |
| **P2** `[0, 0]` | 69.89° | -3.27 | 2.84 dB | 40.87 dB | 31.46 dB | 14.78 dB | **2.84 dB** |
| **P3** `[0, -40]` | 55.17° | 1.14 | 11.64 dB | 33.03 dB | 16.05 dB | -3.60 dB | **-3.60 dB** |

*Placement rationale (calculated RF physics, no arbitrary elevation cutoff):* Because the UAVs cruise at `2.500 km` MSL—above Muğla's ~1–1.5 km ridges—upward UAV→HAPS rays are **not** terrain-blocked even at **P2**. Instead, the real constraint is the UAV upward patch pattern (`cos²(ζ)`, `HPBW = 90°`): at **P2**, UAV 4 views the HAPS at `ζ = 69.89°`, suffering **`-9.27 dB`** roll-off (`G_t = -3.27 dBi`), which pulls UAV 4 down to **`2.84 dB`** (`1.67 dB` SK worst-case!). At **P1**, UAV 4 sits at `ζ = 59.20°` (`-5.81 dB`), keeping access at `9.74 dB` and raising the **weakest-link margin to `6.10 dB`** (SK `3.92 dB`). **P2** is only a storm fallback if outer UAVs move closer or adopt gimbaled/higher-gain antennas.

**B. Feeder Frequency & Modulation Comparison (at P1, A1):**

| Option | $B_{\text{occ}}$ [MHz] | $G_t$ / $G_r$ [dBi] | Mrg (0) | Mrg (15) | Mrg (50) | Max $R$ (P.618-approx.) |
|---|---:|---:|---:|---:|---:|---:|
| **F1: 31.15 GHz QPSK (Baseline)** | 17.50 | 31.58 / 41.47 | 36.30 | 22.55 | **6.10** | >60 mm/h |
| **F2: 31.15 GHz 16QAM** | 8.75 | 31.58 / 41.47 | 32.30 | 18.55 | **2.10** | ~55 mm/h |
| **F3: 38.50 GHz QPSK** | 17.50 | 33.42 / 43.31 | 37.56 | 19.19 | **-1.82** | ~46 mm/h |
| **F4: 2.15 GHz QPSK (Sub-6 Benchmark)** | 17.50 | 20.40 / 26.77 | 35.29 | 35.28 | **35.26** | >60 mm/h |

*Note:* **F4** is a non-compliant sub-6 GHz engineering benchmark only (Res. 221 allocates `2110–2170 MHz` strictly to HIBS service/access links, not feeder links).

**C. Power vs. Aperture Comparison (at P1, 31.15 GHz QPSK):**

| Option | Payload DC [W] | Δ(EIRP+$G_r$) | Mrg (0) | Mrg (15) | Mrg (50) |
|---|---:|---:|---:|---:|---:|
| **A1: Balanced (Pt=0.25 W, Dtx=0.15 m, Drx=0.45 m)** | 73.86 | 0.00 dB | 36.30 | 22.55 | **6.10** |
| **A2: High Power / Small Dish (Pt=2.0 W, Dtx=0.08 m, Drx=0.45 m)** | 81.82 | +3.57 dB | 39.87 | 26.12 | **9.67** |
| **A3: Low Power / Large GS Dish (Pt=0.10 W, Dtx=0.15 m, Drx=0.90 m)** | 73.18 | +2.04 dB | 38.34 | 24.59 | **8.14** |

*Note:* **A2** and **A3** are **not** iso-(`EIRP + G_r`) trades (`A2` adds `+3.57 dB` net; `A3` adds `+2.04 dB` net). **A1** (`0.45 m`, `θ_3dB ≈ 1.50°`) is kept as the compact portable/rooftop baseline for easier tracking and lower wind load, while **A3** (`0.90 m`, `θ_3dB ≈ 0.75°`) is the recommended fixed-site upgrade.

![Alternative design comparisons matrix](../outputs/figures/fig6_alternative_designs_matrix.png)

### 6.2 Geometric Footprint vs. Link-Budget-Limited Coverage Boundary

Around **P1** (`H = 20.0 km`, `h_GS = 0.660 km`), geometric elevation thresholds yield large footprints, but **geometry alone does not guarantee service coverage**:

* Geometric $\theta_{\min} = 15^\circ$: radius = **70.50 km** (15,614 km²)
* Geometric $\theta_{\min} = 20^\circ$: radius = **52.38 km** (8,619 km²)
* Geometric $\theta_{\min} = 30^\circ$: radius = **33.24 km** (3,472 km²)
* **Usable 50 mm/h storm boundary (Margin ≥ 0 dB):**
  * **F1 (31.15 GHz QPSK):** **34.0 km** (**~48%** of the 15° geometric radius; Muğla GS sits at `25.0 km`)
  * **F3 (38.50 GHz QPSK):** **22.5 km**

![Coverage boundaries: geometric vs link-budget contours](../outputs/figures/fig7_coverage_boundaries.png)

---

## 7. Conclusions & Recommendations

1. **Selected Baseline (`P1 + Sunglider-class + 2.55 GHz FDMA + F1 31.15 GHz QPSK + A1`):** Delivers 20.00 Mbit/s net (21.00 Mbit/s info) imagery with **9.74–20.69 dB** access margins (`cos²(ζ)` patch modeled; `8.30 dB` SK), **36.30 dB** clear-sky / **22.55 dB** moderate-rain / **6.10 dB** severe-storm feeder margins (`P.618-approx.`, `3.92 dB` SK, `-5.09 dB` uniform bound), beating **P2** on weakest-link margin (`6.10` vs. `2.84 dB` nom; `3.92` vs. `1.67 dB` SK) at **73.86 W** DC payload draw.
2. **Adaptive Operational Upgrades:** For extreme storm seasons (if outer UAVs move closer or use higher-gain tracking antennas), repositioning toward **P2** (`[0, 0]` km) adds **+8.68 dB** at the GS (`14.78 dB` @50 mm/h). For fixed-site GS installations, deploying **A3** (0.90 m GS dish, `0.75°` beamwidth) gains **+2.04 dB** with lower HAPS DC draw (73.18 W), or implementing **ACM** (switching F2 16QAM ↔ F1 QPSK) saves 50% bandwidth in clear sky while preserving storm availability.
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
