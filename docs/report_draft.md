# Project 1: Forest Fire Monitoring via UAV–HAPS (Muğla, Türkiye)

**Course:** EE 563 — UAV, HAPS, and Satellite Communications  
**Group Size:** 2 Students  
**Simulation Environment:** Base MATLAB (no external toolboxes required) — see [`matlab/`](../matlab)  
**Verified Outputs:** [`outputs/results_summary.txt`](../outputs/results_summary.txt) and [`outputs/summary_tables.xlsx`](../outputs/summary_tables.xlsx)

---

## Abstract

This report designs and evaluates a two-hop UAV–HAPS–Ground Station (GS) communication architecture delivering real-time imagery from four forest-fire monitoring UAVs operating over coverage-less terrain around Muğla, Türkiye, to the Muğla Fire Management Center via a High-Altitude Platform Station (HAPS) at 20 km altitude (Mean Sea Level, MSL). All calculations adhere to ITU Region 1 frequency allocations, strict RF link-budget reference-plane accounting (zero double-counting of aperture efficiency, feeder loss, or receiver noise figure), and joint platform power constraints. Using a heavily commented base-MATLAB simulation suite, the baseline configuration—a Sunglider-class solar fixed-wing HALE HAPS at centroid position **P1** (`[0, -25]` km), an S-band **FDMA** access link at **2.55 GHz** (QPSK, 20.0 MHz total), and a **31.15 GHz** feeder link (QPSK, 17.50 MHz occupied)—achieves **15.56–21.03 dB** access margins, **36.30 dB** clear-sky feeder margin, **22.55 dB** moderate-rain (15 mm/h) margin, and **6.10 dB** severe-storm (50 mm/h, ITU-R P.618) margin at a total payload DC draw of **73.86 W** (24.6% of available platform payload power). All alternative HAPS positions (**P1–P3**), frequency/modulation schemes (**F1–F4**), power/aperture configurations (**A1–A3**), and geometric versus link-budget-limited coverage boundaries are quantitatively compared.

---

## 1. Mission Scenario, Service Requirements & Operating Geometry

### 1.1 Service Demand & End-to-End Architecture

Four fixed-wing forest-fire monitoring UAVs patrol forested terrain south of Muğla without terrestrial cellular infrastructure, each generating **5.00 Mbit/s** of net compressed thermal/EO imagery (**20.00 Mbit/s** aggregate net rate). Adding a **5% framing, packetization, and telemetry overhead** yields:

$$R_{b,\text{info,UAV}} = 5.00 \times 1.05 = 5.25\text{ Mbit/s}, \qquad R_{b,\text{agg,info}} = 4 \times 5.25 = 21.00\text{ Mbit/s}$$

The communication path consists of two hops: **UAV 1–4 → HAPS (access links)**, where the HAPS demodulates, aggregates, and re-modulates all four streams, followed by **HAPS → Muğla Fire Management Center (feeder link)**.

### 1.2 Coordinate System, Datum & Station-Keeping Envelope

All altitudes share a single datum (**MSL**) to eliminate reference-height errors:

* **Ground Station (Muğla Fire Management Center):** local origin `[0, 0]` km (~37.2153° N, 28.3636° E), `h_GS = 0.660 km` MSL.
* **UAV Patrol Locations** (all cruising at `h_UAV = 2.500 km` MSL to clear ~1–1.5 km coastal ridges and smoke plumes):
  * UAV 1 (Ula Forest): `[+5, -15]` km
  * UAV 2 (Gökova Zone Center): `[-5, -25]` km
  * UAV 3 (Marmaris Forest Edge): `[-10, -45]` km
  * UAV 4 (Köyceğiz / Outer Edge): `[+25, -40]` km
* **HAPS Nominal Altitude & ITU-R F.2439-0 Station-Keeping Cylinder:** nominal `H = 20.0 km` MSL, horizontal flight radius `R_HAPS = 3.0 km`, vertical bounds `A_min = 19.5 km` to `A_max = 20.5 km`.
* **Candidate HAPS Horizontal Positions:** **P1** `[0, -25]` km (forest-zone centroid, baseline), **P2** `[0, 0]` km (directly above Muğla GS), and **P3** `[0, -40]` km (over distant fire edge).

![Muğla operating area and vertical cross-section](../outputs/figures/fig1_scenario_geometry_mugla.png)

### 1.3 Flat-Earth vs. Spherical-Earth Geometry Verification

For spherical Earth (`R_e = 6371.0 km`), with `r_0 = R_e + h_0`, `r_1 = R_e + H`, and central Earth angle `β = x / R_e`:

$$d_{\text{sph}} = \sqrt{r_0^2 + r_1^2 - 2 r_0 r_1 \cos\beta}, \qquad \sin\theta = \frac{r_1\cos\beta - r_0}{d_{\text{sph}}}, \qquad \zeta = 90^\circ - \theta$$

Every geometry call in `calc_geometry.m` cross-checks this against the inverse formula `d_sph = -r_0 sin(θ) + √(r_1² - (r_0 cos θ)²)` to `< 10⁻⁶ km`.

| HAPS Pos | Link | $x$ [km] | $d_{\text{flat}}$ [km] | $d_{\text{sph}}$ [km] | Flat Err. [%] | $\theta$ [deg] | $\zeta$ [deg] | $L_{\text{rain}}$ [km] | $\tau$ [ms] |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **P1** `[0,-25]` | UAV 1 (Ula) | 11.18 | 20.77 | 20.78 | -0.051 | 57.33 | 32.67 | 0.83 | 0.0693 |
| **P1** `[0,-25]` | UAV 2 (Gökova) | 5.00 | 18.20 | 18.20 | -0.013 | 74.01 | 15.99 | 0.73 | 0.0607 |
| **P1** `[0,-25]` | UAV 3 (Marmaris) | 22.36 | 28.39 | 28.43 | -0.109 | 37.90 | 52.10 | 1.14 | 0.0948 |
| **P1** `[0,-25]` | UAV 4 (Köyceğiz) | 29.15 | 34.00 | 34.05 | -0.130 | 30.80 | 59.20 | 1.37 | 0.1136 |
| **P1** `[0,-25]` | **HAPS → Muğla GS** | 25.00 | 31.61 | 31.64 | -0.101 | 37.57 | 52.43 | **4.17** | 0.1055 |
| **P2** `[0,0]` | UAV 4 (worst) | 47.17 | 50.31 | 50.39 | -0.155 | 20.11 | 69.89 | 2.04 | 0.1681 |
| **P2** `[0,0]` | HAPS → Muğla GS | 0.00 | 19.34 | 19.34 | 0.000 | 90.00 | 0.00 | **2.54** | 0.0645 |
| **P3** `[0,-40]` | UAV 4 | 25.00 | 30.52 | 30.55 | -0.118 | 34.83 | 55.17 | 1.23 | 0.1019 |
| **P3** `[0,-40]` | HAPS → Muğla GS | 40.00 | 44.43 | 44.49 | -0.131 | 25.59 | 64.41 | **5.88** | 0.1484 |

**Key geometric findings:**
* Flat-Earth slant-range error is small (≤ 0.155%) across the 5–47 km baseline because elevation angles stay above 20°, but spherical-Earth geometry is used throughout for rigor and coverage-boundary accuracy.
* Under **station-keeping cylinder extremes** at **P1** (`R_HAPS = 3.0 km`, `A = 19.5–20.5 km`), UAV 4 slant range increases from `34.05` to `36.90 km` (minimum elevation drops from `30.80°` to `27.68°`), and GS feeder range increases from `31.64` to `34.35 km` (elevation drops from `37.57°` to `33.77°`).
* Notice the **rain-layer asymmetry** (`h_rain = 3.2 km`): UAVs at 2.5 km traverse only `0.7 km` vertically (`L_rain = 0.73–1.37 km`), whereas the Muğla GS at 0.66 km traverses `2.54 km` vertically (`L_rain = 2.54–5.88 km`).

---

## 2. Platform Selection, Payload DC Power & Night-Time Energy Budget

### 2.1 UAV & HAPS Platform Selection

* **UAVs:** Tactical fixed-wing electric/hybrid UAVs (multi-hour patrol endurance at 2.5 km MSL) equipped with an upward wide-beam patch antenna (`G_t = 6.0 dBi`, avoiding heavy gimbals) and a linearized 2.0 W RF transmitter at 2.55 GHz.
* **HAPS Comparison (Week 4 Taxonomy):**

| Platform Class | Lift / Control | Avail. Payload Power | Station-Keeping | Feasibility & Selection Rationale |
|---|---|---:|---|---|
| **Balloon (Loon-class)** | Buoyancy / wind-layer drift | ~150 W | Unbounded drift (`R = ∞`) | **Rejected:** cannot hold persistent fixed coverage over Muğla without a multi-balloon fleet. |
| **Airship (Stratobus-class)** | Buoyancy + electric thrusters | ~2,500 W | Active hold (`R ≈ 1 km`) | **Alternative:** ample payload power, but severe wind-drag power scaling ($P \propto v^3$: **1.5 kW → 5.1 kW → 12.0 kW** at 10, 15, 20 m/s wind) and lower operational maturity. |
| **Fixed-Wing HALE (Zephyr-class)** | Aerodynamic lift | ~100 W | Loiter circle (`R ≈ 3 km`) | **Marginal:** passes baseline DC draw at **73.9% utilization** (81.8% for A2), leaving limited growth margin. |
| **Fixed-Wing HALE (Sunglider-class)** | Aerodynamic lift | **~300 W** | Loiter circle (`R ≈ 3 km`) | **Selected Baseline:** proven stratospheric flight capability, bounded loiter station-keeping, and **24.6% payload power utilization** with strong margin for future sensors. |

### 2.2 Bottom-Up HAPS Communication Payload DC Power & Battery Sizing

Total bus DC draw accounts for power amplifier drain efficiency (`η_PA = 25%` at output back-off), receiver front-end, baseband/muxing, 2-axis gimbal tracking, stratospheric thermal management, and DC-DC conversion (`η_DC = 88%`):

| Subsystem | A1: Balanced (0.25 W) | A2: High Pwr (2.0 W) | A3: Low Pwr (0.10 W) |
|---|---:|---:|---:|
| Feeder PA DC Draw ($P_{\text{tx}} / 0.25$) | 1.00 W | 8.00 W | 0.40 W |
| 4-Ch Access Rx Front-End (LNA + downconv.) | 12.00 W | 12.00 W | 12.00 W |
| Baseband Demod, Aggregation & FEC | 25.00 W | 25.00 W | 25.00 W |
| 2-Axis Feeder Dish Gimbal & Pointing | 15.00 W | 15.00 W | 15.00 W |
| Stratospheric Thermal Control | 12.00 W | 12.00 W | 12.00 W |
| Regulated Subtotal | 65.00 W | 72.00 W | 64.40 W |
| DC-DC Converter Losses (`η = 88%`) | 8.86 W | 9.82 W | 8.78 W |
| **Total Payload DC Bus Power** | **73.86 W** | **81.82 W** | **73.18 W** |
| **Payload Night Energy (12 h, 80% DoD)** | **1.108 kWh (4.43 kg)** | **1.227 kWh (4.91 kg)** | **1.098 kWh (4.39 kg)** |
| Utilization vs. Zephyr / Sunglider / Stratobus | 73.9% / **24.6%** / 3.0% | 81.8% / 27.3% / 3.3% | 73.2% / 24.4% / 2.9% |

*Night-time energy sizing check (Week 4 Slide 22, 12 h night, 80% usable DoD, 250 Wh/kg Li-ion):*
* **Payload only (A1):** $E_{\text{req}} = 73.86 \times 12 = 0.886\text{ kWh} \implies E_{\text{nom}} = 0.886 / 0.80 = 1.108\text{ kWh}$ (**4.43 kg**).
* **Full Sunglider-class aircraft (500 W cruise + 73.86 W payload = 573.86 W):** $E_{\text{nom}} = 8.6\text{ kWh}$ (**34.4 kg**).

![HAPS payload DC power budget and airship wind scaling](../outputs/figures/fig2_haps_power_and_wind.png)

---

## 3. Frequency Regulations, Transmission & Multiple-Access Design

### 3.1 ITU Region 1 & Türkiye Regulatory Compliance

Because **Türkiye belongs to ITU Region 1**, the WRC-19 **21.4–22 GHz** and **24.25–27.5 GHz** HAPS bands (Region 2 Americas only) **cannot be used**. All selected bands are Region 1 / worldwide compliant:

* **UAV → HAPS Access Link (2.55 GHz):** Inside **WRC-23 HIBS (2500–2690 MHz)** and **CEPT ECC/DEC/(22)07 (2500–2620 MHz)**. In Türkiye, operational deployment requires mobile-operator coordination and **BTK frequency assignment**. UAV C2 control links are kept separate (e.g., 5030–5091 MHz aeronautical mobile allocation / SHGM SHT-İHA rules).
* **HAPS → GS Feeder Baseline F1 (31.15 GHz):** Worldwide HAPS fixed-service band **31.0–31.3 GHz** (WRC-19 **Res. 167**), respecting out-of-band emission limits protecting passive Earth-exploration services in 31.3–31.8 GHz.
* **Feeder Alternatives:** **F3** uses **38.50 GHz** (worldwide HAPS FS 38.0–39.5 GHz); **F4** uses **2.15 GHz** (WRC-23/Res. 221 HIBS 2110–2170 MHz).

### 3.2 Symbol Rate, Bandwidth & FDMA vs. TDMA Comparison

Both baseline links use **QPSK** ($M = 4$, 2 bits/sym), rate-**3/4 FEC** ($R_c = 0.75$), and root-raised-cosine shaping ($\alpha = 0.25$, required $E_b/N_0 = 4.5\text{ dB}$ for BER = $10^{-6}$ including 1.0 dB implementation loss):

* **Per-UAV Access Channel (FDMA):**
  $$R_s = \frac{R_{b,\text{info}}}{R_c \log_2 M} = \frac{5.25\text{ Mbit/s}}{0.75 \times 2} = 3.500\text{ Msym/s}, \qquad B_{\text{occ}} = R_s(1+\alpha) = 4.375\text{ MHz}$$
  Allocating **5.0 MHz** channel spacing provides **0.625 MHz guard band** per channel → **20.00 MHz total RF bandwidth** (e.g., 2540–2560 MHz).
* **Aggregated Feeder Link (F1, 31.15 GHz QPSK):** $R_s = 21.0 / 1.5 = 14.00\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{17.50\text{ MHz}}$.
* **Aggregated Feeder Link (F2, 31.15 GHz 16QAM):** $R_s = 21.0 / 3.0 = 7.00\text{ Msym/s}$, $B_{\text{occ}} = \mathbf{8.75\text{ MHz}}$ (half bandwidth, but +4.0 dB higher $E_b/N_0$ requirement: 8.5 dB).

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

All four UAVs share `EIRP = 3.01 - 1.00 + 6.00 = 8.01 dBW`, `G_r = 12.00 dBi`, ground-looking `T_a = 290.0 K` → `T_sys = 638.9 K`, `G/T = -16.05 dB/K`:

| UAV | $d_{\text{sph}}$ [km] | $L_{\text{FS}}$ [dB] | $A_{\text{rain}}$ @50 mm/h | $L_{\text{path}}$ (Clr) | $C/N_0$ [dB-Hz] | $E_b/N_0$ [dB] | Margin (Clr) |
|---|---:|---:|---:|---:|---:|---:|---:|
| UAV 1 (Ula) | 20.78 | 126.93 | 0.008 dB | 128.98 | 91.58 | 24.38 | **19.88 dB** |
| UAV 2 (Gökova) | 18.20 | 125.78 | 0.007 dB | 127.82 | 92.73 | 25.53 | **21.03 dB** |
| UAV 3 (Marmaris) | 28.43 | 129.65 | 0.010 dB | 131.72 | 88.84 | 21.64 | **17.14 dB** |
| **UAV 4 (Köyceğiz, Worst)** | **34.05** | **131.22** | **0.012 dB** | **133.30** | **87.26** | **20.06** | **15.56 dB** |

At 2.55 GHz, even a severe 50 mm/h storm reduces UAV 4 margin by only **0.02 dB** (15.56 → 15.54 dB).

### 4.2 Detailed Line-by-Line Budgets (Worst-Case UAV 4 & Baseline Feeder F1)

| Budget Line Item | UAV 4 → HAPS (Clr) | UAV 4 → HAPS (50 mm/h) | HAPS → GS F1 (Clr) | HAPS → GS F1 (15 mm/h) |
|---|---:|---:|---:|---:|
| Slant Range $d_{\text{sph}}$ [km] | 34.05 | 34.05 | 31.64 | 31.64 |
| Elevation Angle $\theta$ [deg] | 30.80 | 30.80 | 37.57 | 37.57 |
| Tx Power $P_t$ [dBW] | 3.01 | 3.01 | -6.02 | -6.02 |
| Tx Feeder Loss $L_{\text{tx}}$ [dB] | 1.00 | 1.00 | 1.50 | 1.50 |
| Tx Antenna Gain $G_t$ [dBi] | 6.00 | 6.00 | 31.58 | 31.58 |
| **EIRP [dBW]** | **8.01** | **8.01** | **24.06** | **24.06** |
| Free-Space Path Loss $L_{\text{FS}}$ [dB] | 131.22 | 131.22 | 152.32 | 152.32 |
| Rain Attenuation $A_{\text{rain}}$ (P.618) [dB] | 0.00 | 0.01 | 0.00 | 11.67 |
| Gas + Cloud Loss [dB] | 0.08 | 0.08 | 0.75 | 0.75 |
| Pointing + Pol + Other [dB] | 2.00 | 2.00 | 1.80 | 1.80 |
| **Total Path Loss $L_{\text{path}}$ [dB]** | **133.30** | **133.31** | **154.88** | **166.54** |
| Rx Antenna Gain $G_r$ [dBi] | 12.00 | 12.00 | 41.47 | 41.47 |
| Effective Antenna Temp $T_a$ [K] | 290.0 | 290.0 | 45.0 | **250.0** |
| System Noise Temp $T_{\text{sys}}$ [K] | 638.9 | 638.9 | 333.6 | **538.6** |
| **Rx Figure of Merit $G/T$ [dB/K]** | **-16.05** | **-16.05** | **16.24** | **14.16** |
| Received Carrier $C$ [dBW] | -113.29 | -113.30 | -89.35 | -101.01 |
| Noise Power $N$ (in $B_n = R_s$) [dBW] | -135.10 | -135.10 | -131.91 | -129.82 |
| $C/N_0$ [dB-Hz] | 87.26 | 87.24 | 114.02 | 100.27 |
| $C/N$ [dB] | 21.82 | 21.80 | 42.56 | 28.81 |
| Available $E_b/N_0$ [dB] | 20.06 | 20.04 | 40.80 | 27.05 |
| Required $E_b/N_0$ [dB] | 4.50 | 4.50 | 4.50 | 4.50 |
| **LINK MARGIN [dB]** | **15.56** | **15.54** | **36.30** | **22.55** |

Notice how **sky-looking rain noise** degrades the GS receiver by **2.08 dB** in $G/T$ (`16.24 → 14.16 dB/K`) at 15 mm/h on top of the 11.67 dB attenuation, whereas the ground-looking HAPS receiver already sees warm Earth (`290 K`).

---

## 5. Channel Conditions: UAV Position, Rainfall & Propagation Delay

### 5.1 UAV Position Sweep

As a UAV flies outward from HAPS nadir (`0 → 70 km`), slant range grows from `17.5` to `72.2 km`, elevation drops to `13.7°`, and access link margin stays well above `0 dB` across the entire 70 km sweep (clear sky and 50 mm/h storm curves practically overlap at 2.55 GHz).

![UAV position sweep: range, elevation and link margin](../outputs/figures/fig4_uav_position_sweep.png)

### 5.2 Feeder Rainfall Impact: ITU-R P.618 vs. Uniform-Layer Model

At 31.15 GHz (`P1`, `L_rain = 4.17 km`), rain both attenuates the signal and increases GS antenna noise temperature toward `T_m = 265 K`:

| Rain Rate $R$ [mm/h] | $\gamma_r$ [dB/km] | $A_{\text{rain}}$ (P.618) [dB] | $A_{\text{rain}}$ (Unif.) [dB] | $T_a$ [K] | $T_{\text{sys}}$ [K] | Margin (P.618) [dB] | Margin (Unif.) [dB] |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 (Clear) | 0.000 | 0.00 | 0.00 | 45.0 | 333.6 | 36.30 | 36.30 |
| 5 (Light) | 1.031 | 4.30 | 4.30 | 183.2 | 471.8 | 30.49 | 30.49 |
| 15 (Moderate) | 2.961 | 11.67 | 12.34 | 250.0 | 538.6 | 22.55 | 21.86 |
| 30 (Heavy) | 5.760 | 19.51 | 24.00 | 262.5 | 551.2 | 14.61 | 10.11 |
| 50 (Severe) | 9.407 | 28.00 | 39.19 | 264.7 | 553.3 | **6.10** | **-5.09** |

The conservative uniform-layer model assumes constant heavy rain across the entire 4.17 km path and predicts outage above **~43 mm/h**, whereas ITU-R P.618 path-reduction accounts for localized storm cells and maintains **+6.10 dB margin at 50 mm/h** (outage beyond **60 mm/h**).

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

| Position | UAV 4 $\theta$ | UAV 4 Mrg (Clr) | GS $\theta$ | GS Mrg (0) | GS Mrg (15) | GS Mrg (50) | Verdict |
|---|---:|---:|---:|---:|---:|---:|---|
| **P1 `[0,-25]` (Selected)** | 30.80° | 15.56 dB | 37.57° | 36.30 dB | 22.55 dB | **6.10 dB** | Best overall balance |
| **P2 `[0,0]` (Above GS)** | 20.11° | 12.11 dB | **90.00°** | **40.87 dB** | **31.46 dB** | **14.78 dB** | Maximum rain resilience; hurts outer UAVs |
| **P3 `[0,-40]` (Fire Edge)** | **34.83°** | **16.50 dB** | 25.59° | 33.03 dB | 16.05 dB | **-3.60 dB** | Fails in 50 mm/h storm! |

**B. Feeder Frequency & Modulation Comparison (at P1, A1):**

| Option | $B_{\text{occ}}$ [MHz] | $G_t$ / $G_r$ [dBi] | Mrg (0) | Mrg (15) | Mrg (50) | Max $R$ (P.618) | Trade-off |
|---|---:|---:|---:|---:|---:|---:|---|
| **F1: 31.15 GHz QPSK (Base)** | 17.50 | 31.58 / 41.47 | 36.30 | 22.55 | **6.10** | >60 mm/h | Compact dishes + storm survival |
| **F2: 31.15 GHz 16QAM** | **8.75** | 31.58 / 41.47 | 32.30 | 18.55 | 2.10 | ~55 mm/h | Half BW; 4 dB less fade margin |
| **F3: 38.50 GHz QPSK** | 17.50 | 33.42 / 43.31 | **37.56** | 19.19 | **-1.82** | ~46 mm/h | Best clear-sky; fails heavy storm |
| **F4: 2.15 GHz QPSK (HIBS)** | 17.50 | 20.40 / 26.77 | 35.29 | 35.28 | **35.26** | >60 mm/h | Rain-immune, but huge **0.60 m / 1.20 m** dishes! |

**C. Power vs. Aperture Comparison (at P1, 31.15 GHz QPSK):**

| Option | Config ($P_t$, $D_{\text{tx}}$, $D_{\text{rx}}$) | Payload DC [W] | Mrg (0) | Mrg (15) | Mrg (50) | Trade-off |
|---|---|---:|---:|---:|---:|---|
| **A1: Balanced (Base)** | 0.25 W, 0.15 m, 0.45 m | 73.86 | 36.30 | 22.55 | 6.10 | Best SWaP & GS cost |
| **A2: High Power / Small Dish** | 2.00 W, 0.08 m, 0.45 m | 81.82 | **39.87** | **26.12** | **9.67** | +3.6 dB & tiny HAPS dish, +8 W DC |
| **A3: Low Power / Large GS** | 0.10 W, 0.15 m, 0.90 m | **73.18** | 38.34 | 24.59 | 8.14 | +2.0 dB & lowest DC, heavier/costlier GS dish |

![Alternative design comparisons matrix](../outputs/figures/fig6_alternative_designs_matrix.png)

### 6.2 Geometric Footprint vs. Link-Budget-Limited Coverage Boundary

Around **P1** (`H = 20.0 km`, `h_GS = 0.66 km`), geometric elevation thresholds yield large footprints, but **geometry alone does not guarantee service coverage**:

* Geometric $\theta_{\min} = 15^\circ$: radius = **70.50 km** (15,614 km²)
* Geometric $\theta_{\min} = 20^\circ$: radius = **52.38 km** (8,619 km²)
* Geometric $\theta_{\min} = 30^\circ$: radius = **33.24 km** (3,472 km²)
* **Usable 50 mm/h storm boundary (Margin ≥ 0 dB):**
  * **F1 (31.15 GHz QPSK):** **34.0 km** (shrinks to **~48%** of the 15° geometric radius, yet still covers Muğla GS at 25.0 km!)
  * **F3 (38.50 GHz QPSK):** **22.5 km** (fails to reach Muğla GS at 25.0 km during 50 mm/h storms!)

![Coverage boundaries: geometric vs link-budget contours](../outputs/figures/fig7_coverage_boundaries.png)

---

## 7. Conclusions & Recommendations

1. **Selected Baseline (`P1 + Sunglider-class + 2.55 GHz FDMA + F1 31.15 GHz QPSK + A1`):** Delivers 20 Mbit/s net (21 Mbit/s info) fire-monitoring imagery from all four Muğla UAVs with **15.56–21.03 dB** access margins, **36.30 dB** clear-sky / **22.55 dB** moderate-rain / **6.10 dB** severe-storm feeder margins, **0.166–0.238 ms** one-way propagation delay, and **73.86 W** DC payload draw (24.6% of available Sunglider-class power).
2. **Adaptive Operational Upgrades:** For extreme storm seasons, repositioning the HAPS northward toward **P2** (`[0, 0]` km) adds **+8.7 dB** storm margin at the GS while still keeping UAV 4 at `12.11 dB` margin. Alternatively, deploying **A3** (0.90 m GS dish) gains **+2.04 dB** with lower HAPS DC draw, or implementing **ACM** (switching F2 16QAM ↔ F1 QPSK) saves 50% bandwidth in clear sky while preserving storm availability.
3. **Key Takeaway:** Always separate regulatory band eligibility (Region 1 ≠ Region 2), platform energy balance, rain-layer noise physics, and link-budget margins from pure geometric footprints.

---

## References

1. **EE 563 Course Slides:** *Week 4: HAPS Platforms and Types*; *RF Link Budgets for UAV, HAPS and Satellite Links*; *UAV and HAPS Link Calculations*; *Frequency Regulations for UAV and HAPS*.
2. **ITU Radio Regulations**, No. 1.66A (HAPS definition), WRC-19 **Res. 167** (31.0–31.3 GHz), WRC-23 **Res. 221** (HIBS).
3. **ITU-R Report F.2439-0 (2018):** Deployment and technical characteristics for HAPS fixed-service studies (station-keeping cylinder).
4. **ITU-R P.525-5:** Calculation of free-space attenuation.
5. **ITU-R P.838-3, P.839-4 & P.618:** Specific rain attenuation, rain height, and effective path-reduction prediction methods.
6. **G. Karabulut Kurt et al. (2021):** *A Vision and Framework for the High Altitude Platform Station (HAPS) Networks of the Future*, arXiv:2007.15088.
7. **CEPT ECC/DEC/(22)07** & **SHGM SHT-İHA** (Türkiye UAV/BTK frequency assignment framework).
