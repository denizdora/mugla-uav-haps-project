function P = params_config()
% PARAMS_CONFIG  Central configuration file for Project 1:
%   Forest Fire Monitoring via UAV-HAPS (Mugla, Turkiye).
%
%   PURPOSE:
%     Stores ALL adjustable engineering inputs, physical constants,
%     regulatory band parameters, RF equipment specs, and HAPS platform
%     constraints in one structured MATLAB variable (P). Changing a value
%     here automatically propagates through geometry, link budgets, DC
%     payload power, sensitivity sweeps, coverage plots, and exported tables.
%
%   COURSE CONVENTIONS FOLLOWED (EE 563 / Week 4 & RF Link Budgets):
%     1. All altitudes share a single datum: Mean Sea Level (MSL) in km.
%     2. Logarithmic power uses dBW (1 W ref) and dBm = dBW + 30 (1 mW ref).
%     3. Antenna gain is in dBi and already includes aperture efficiency once.
%     4. Turkiye lies in ITU Region 1 -> 21.4-22 GHz & 24.25-27.5 GHz HAPS
%        bands (Region 2 Americas only) are EXCLUDED.
%     5. Design margin is kept strictly separate from physical path loss.
%
%   OUTPUT:
%     P - Struct containing all project constants and scenario parameters.

    %% 1. Fundamental Physical Constants
    P.c        = 2.99792458e8;        % Speed of light in vacuum [m/s]
    P.kB       = 1.380649e-23;        % Boltzmann constant [J/K] (exact SI)
    P.kB_dBW   = 10 * log10(P.kB);    % -228.5991 [dBW/(Hz*K)]
    P.Re_km    = 6371.0;              % Mean spherical Earth radius [km]
    P.T0_K     = 290.0;               % IEEE standard reference temperature [K]

    %% 2. Service & Traffic Requirements (from Project 1 specification)
    P.num_uavs         = 4;           % Number of forest-fire monitoring UAVs
    P.Rb_net_per_uav   = 5.0e6;       % Net imagery bit rate per UAV [bit/s]
    P.framing_overhead = 0.05;        % 5% packet/framing/telemetry overhead
                                      % (Set to 0.0 to evaluate raw 5 / 20 Mbit/s)

    % Effective information bit rates entering the FEC encoder [bit/s]
    P.Rb_info_per_uav  = P.Rb_net_per_uav * (1 + P.framing_overhead); % 5.25 Mbit/s
    P.Rb_agg_net       = P.num_uavs * P.Rb_net_per_uav;               % 20.0 Mbit/s
    P.Rb_agg_info      = P.num_uavs * P.Rb_info_per_uav;              % 21.0 Mbit/s

    %% 3. Mugla Operating Area & Local Coordinates (Datum: MSL)
    % Local tangent coordinate system [East, North] in km, centered at GS.
    % Reference point: Mugla Fire Management Center (~37.2153 N, 28.3636 E)
    P.gs_name    = 'Mugla Fire Management Center';
    P.gs_lat_deg = 37.2153;
    P.gs_lon_deg = 28.3636;
    P.gs_pos_km  = [0.0, 0.0];        % [East, North] [km]
    P.h_gs_km    = 0.660;             % Ground station antenna height [km MSL]

    % Four representative UAV patrol locations over Mugla forest zones
    P.uav_names = { ...
        'UAV 1 (Ula Forest)', ...
        'UAV 2 (Gokova Zone Center)', ...
        'UAV 3 (Marmaris Forest Edge)', ...
        'UAV 4 (Koycegiz / Outer Edge)'};
    P.uav_pos_km = [ ...
         5.0, -15.0;   % UAV 1: near-to-mid range
        -5.0, -25.0;   % UAV 2: near center of fire zone
       -10.0, -45.0;   % UAV 3: southwest coastal forest edge
        25.0, -40.0];  % UAV 4: southeast outer ridge (worst-case baseline)
    P.h_uav_km = 2.500;               % UAV flight altitude [km MSL]
                                      % Clears ~1-1.5 km terrain & smoke plumes

    % HAPS nominal altitude & ITU-R F.2439-0 station-keeping cylinder
    P.H_haps_km = 20.0;               % Nominal HAPS altitude [km MSL]
    P.R_haps_km = 3.0;                % Horizontal station-keeping radius [km]
    P.A_min_km  = 19.5;               % Lower altitude bound [km MSL]
    P.A_max_km  = 20.5;               % Upper altitude bound [km MSL]

    % Three candidate HAPS horizontal positions for Alternative Design study
    P.haps_positions(1).id     = 'P1';
    P.haps_positions(1).pos_km = [0.0, -25.0];
    P.haps_positions(1).label  = sprintf('P1: Forest-Zone Centroid [%.4g, %.4g] km (Baseline)', ...
                                         P.haps_positions(1).pos_km(1), P.haps_positions(1).pos_km(2));

    P.haps_positions(2).id     = 'P2';
    P.haps_positions(2).pos_km = [0.0, 0.0];
    P.haps_positions(2).label  = sprintf('P2: Directly Above Mugla GS [%.4g, %.4g] km', ...
                                         P.haps_positions(2).pos_km(1), P.haps_positions(2).pos_km(2));

    P.haps_positions(3).id     = 'P3';
    P.haps_positions(3).pos_km = [0.0, -40.0];
    P.haps_positions(3).label  = sprintf('P3: Over Distant Fire Edge [%.4g, %.4g] km', ...
                                         P.haps_positions(3).pos_km(1), P.haps_positions(3).pos_km(2));

    % Local rain height around Mugla (~37 N) per ITU-R P.839-4 [km MSL]
    P.h_rain_km = 3.2;

    % Discrete rain rates [mm/h] for summary tables + continuous sweep vector
    P.rain_rates_table = [0, 5, 15, 30, 50];  % Clear, Light, Moderate, Heavy, Storm
    P.rain_rate_sweep  = 0:1:60;              % Continuous sweep [mm/h]
    P.rain_model       = 'p618';              % Primary model: 'p618' or 'uniform'
                                              % (Both are computed and stored!)

    %% 4. Multiple Access & Modulation Summary (UAV -> HAPS Access Link)
    % Baseline choice: FDMA (4 non-overlapping frequency channels)
    %   - 2.55 GHz sits in WRC-23 HIBS 2500-2690 MHz & CEPT ECC/DEC/(22)07
    %     2500-2620 MHz bands (subject to BTK assignment in Turkiye).
    P.access.name            = 'UAV-to-HAPS Access (2.55 GHz, FDMA, QPSK)';
    P.access.f_GHz           = 2.55;      % Carrier frequency [GHz]
    P.access.band_note       = 'WRC-23 HIBS 2500-2690 MHz / Region 1 valid';
    P.access.Rb_info_bps     = P.Rb_info_per_uav; % Per-UAV channel rate [bit/s]
    P.access.M               = 4;         % QPSK (log2(4) = 2 bits/symbol)
    P.access.Rc              = 0.75;      % Rate-3/4 FEC coding
    P.access.alpha_rrc       = 0.25;      % Root-raised-cosine roll-off factor
    P.access.EbN0_req_dB     = 4.5;       % Required Eb/N0 for BER=1e-6 incl. 1 dB impl. loss
    P.access.fdma_chan_bw_Hz = 5.0e6;     % Allocated channel spacing (with guard band)
    P.access.tdma_overhead   = 0.08;      % Preamble + guard-time framing overhead for TDMA

    % UAV Transmitter RF parameters (2.55 GHz)
    %   Upward-facing microstrip patch modeled with Balanis cos^q(zeta) pattern:
    %     G_t(zeta) [dBi] = G0_dBi + 10*q*log10(cos(zeta))
    %   where zeta = 90 - el is the off-zenith angle.
    %   q = 2.0 gives HPBW = 90 deg (D0 = 2(q+1) = 7.78 dBi, ~66% eff -> 6.0 dBi).
    P.access.Pt_W              = 2.0;   % Post-back-off RF transmit power [W] (3.01 dBW / 33.01 dBm)
    P.access.L_tx_dB           = 1.0;   % Tx cable / feeder / connector loss [dB]
    P.access.use_tx_dish       = false; % UAV uses upward microstrip patch (no gimbal)
    P.access.use_patch_pattern = true;  % Enable zenith-angle-dependent patch roll-off
    P.access.patch_q           = 2.0;   % Power-cosine exponent (HPBW = 90 deg)
    P.access.Gt_dBi            = 6.0;   % Peak boresight (zenith zeta=0) gain [dBi]
    P.access.D_tx_m            = NaN;   % Not a parabolic dish
    P.access.eta_tx            = NaN;

    % HAPS Access Receiver RF parameters (2.55 GHz, GROUND-LOOKING -> warm Earth!)
    P.access.use_rx_dish     = false;     % Wide multi-beam / sector access antenna
    P.access.Gr_dBi          = 12.0;      % Minimum gain at service-area edge [dBi]
    P.access.D_rx_m          = NaN;
    P.access.eta_rx          = NaN;
    P.access.L_feed_dB       = 1.0;       % Rx feeder loss between antenna & LNA [dB]
    P.access.NF_dB           = 2.5;       % Receiver noise figure [dB]
    P.access.T_phys_K        = 250.0;     % Physical temp of HAPS RF feed [K] (stratosphere)
    P.access.Ta_clear_K      = 290.0;     % Warm Earth brightness temp [K] (ground-looking!)
    P.access.is_sky_looking  = false;     % Does NOT rise with rain like a sky-looking dish
    P.access.Tm_rain_K       = 265.0;     % Unused when is_sky_looking = false

    % Miscellaneous propagation & alignment losses (positive dB values)
    P.access.L_point_dB      = 0.5;       % UAV banking / pointing loss [dB]
    P.access.L_pol_dB        = 0.5;       % Polarization mismatch loss [dB]
    P.access.L_other_dB      = 1.0;       % Airframe / radome / implementation misc [dB]

    % ITU-R P.838-3 rain & clear-sky zenith atmospheric losses at 2.55 GHz
    % (Near-zero at S-band, illustrating why sub-6 GHz is rain-resilient)
    P.access.kr              = 0.000138;  % Specific attenuation coeff k (circ. pol.)
    P.access.ar              = 1.070;     % Specific attenuation exponent alpha
    P.access.A_gas_zenith_dB = 0.03;      % Oxygen + water-vapor zenith loss [dB]
    P.access.A_cloud_zenith_dB = 0.01;    % Liquid-water cloud zenith loss [dB]
    P.access.rain_model      = P.rain_model;

    %% 5. HAPS -> Ground Station Feeder Link Alternatives (ALL Region 1 Valid!)
    % Base template helper for common feeder properties
    feeder_base.Rb_info_bps  = P.Rb_agg_info; % 21.0 Mbit/s aggregated stream
    feeder_base.alpha_rrc    = 0.25;          % RRC roll-off factor
    feeder_base.Rc           = 0.75;          % Rate-3/4 FEC coding
    feeder_base.L_tx_dB      = 1.5;           % HAPS waveguide / diplexer loss [dB]
    feeder_base.eta_tx       = 0.60;          % HAPS parabolic dish aperture efficiency
    feeder_base.eta_rx       = 0.65;          % GS parabolic dish aperture efficiency
    feeder_base.use_tx_dish  = true;
    feeder_base.use_rx_dish  = true;
    feeder_base.L_feed_dB    = 1.0;           % GS waveguide loss before LNB/LNA [dB]
    feeder_base.NF_dB        = 2.0;           % GS low-noise block noise figure [dB]
    feeder_base.T_phys_K     = 290.0;         % GS ambient feed temperature [K]
    feeder_base.is_sky_looking = true;        % Sky-looking! Rain raises Ta toward Tm
    feeder_base.Tm_rain_K    = 265.0;         % Mean radiating temp of rain medium [K]
    feeder_base.L_point_dB   = 1.0;           % Gimbal tracking & HAPS motion loss [dB]
    feeder_base.L_pol_dB     = 0.3;           % Circular polarization mismatch [dB]
    feeder_base.L_other_dB   = 0.5;           % Radome / miscellaneous loss [dB]
    feeder_base.rain_model   = P.rain_model;

    % --- Frequency & Modulation Options (F1 - F4) ---
    % Helper to format modulation label dynamically from M
    mod_label = @(m) sprintf('%s', char(string(ternary_mod(m))));

    % F1 (Baseline): 31.15 GHz (WRC-19 Res. 167: 31.0-31.3 GHz worldwide) + QPSK
    %   Note: Must respect passive-service protection in adjacent 31.3-31.8 GHz.
    F1 = feeder_base;
    F1.id              = 'F1';
    F1.f_GHz           = 31.15;
    F1.band_note       = 'WRC-19 Res. 167 (31.0-31.3 GHz, Worldwide / Region 1)';
    F1.M               = 4;           % QPSK
    F1.EbN0_req_dB     = 4.5;         % BER 1e-6 incl. 1 dB impl. loss
    F1.Pt_W            = 0.25;        % 0.25 W (-6.02 dBW / 23.98 dBm) after 3 dB OBO
    F1.D_tx_m          = 0.15;        % Compact 15 cm HAPS gimbaled dish
    F1.D_rx_m          = 0.45;        % 45 cm tracking dish at Mugla GS
    F1.Ta_clear_K      = 45.0;        % Clear-sky antenna temp at 31 GHz [K]
    F1.kr              = 0.220;       % ITU-R P.838-3 approx. (circ. pol.)
    F1.ar              = 0.960;
    F1.A_gas_zenith_dB = 0.28;        % O2 + H2O absorption zenith [dB]
    F1.A_cloud_zenith_dB = 0.18;      % Cloud attenuation zenith [dB]
    F1.name            = sprintf('%s: %.2f GHz %s (Baseline)', F1.id, F1.f_GHz, mod_label(F1.M));

    % F2: 31.15 GHz + 16QAM (doubles spectral efficiency, needs +4 dB Eb/N0)
    F2 = F1;
    F2.id              = 'F2';
    F2.M               = 16;          % 16QAM (4 bits/symbol)
    F2.EbN0_req_dB     = 8.5;         % Higher SNR threshold than QPSK
    F2.name            = sprintf('%s: %.2f GHz %s', F2.id, F2.f_GHz, mod_label(F2.M));

    % F3: 38.50 GHz (WRC-19 worldwide HAPS FS 38.0-39.5 GHz) + QPSK
    F3 = F1;
    F3.id              = 'F3';
    F3.f_GHz           = 38.50;
    F3.band_note       = 'WRC-19 (38.0-39.5 GHz, Worldwide / Region 1)';
    F3.Ta_clear_K      = 55.0;        % Slightly warmer clear sky near 38.5 GHz [K]
    F3.kr              = 0.360;       % Stronger rain attenuation at 38.5 GHz
    F3.ar              = 0.915;
    F3.A_gas_zenith_dB = 0.45;
    F3.A_cloud_zenith_dB = 0.28;
    F3.name            = sprintf('%s: %.2f GHz %s', F3.id, F3.f_GHz, mod_label(F3.M));

    % F4: 2.15 GHz (HIBS IMT 2110-2170 MHz) + QPSK — Sub-6 BENCHMARK ONLY
    %   NOTE: ITU RR 5.388A / Resolution 221 (Rev.WRC-23) identifies
    %   2110-2170 MHz strictly for HIBS SERVICE (access) links to IMT user
    %   terminals, NOT dedicated gateway/feeder links. Kept as a rain-immune
    %   sub-6 GHz engineering benchmark (also requires huge dishes).
    F4 = F1;
    F4.id              = 'F4';
    F4.f_GHz           = 2.15;
    F4.band_note       = 'Sub-6 Benchmark Only (Res. 221 2110-2170 MHz is service-link only, not feeder)';
    F4.D_tx_m          = 0.60;        % Much larger 60 cm HAPS dish (~20.4 dBi)
    F4.D_rx_m          = 1.20;        % 1.20 m GS dish (~26.8 dBi)
    F4.Ta_clear_K      = 25.0;        % Cooler clear sky at S-band [K]
    F4.kr              = 0.000084;    % Nearly zero rain attenuation
    F4.ar              = 1.050;
    F4.A_gas_zenith_dB = 0.03;
    F4.A_cloud_zenith_dB = 0.01;
    F4.L_point_dB      = 0.3;         % Broader beam -> easier pointing
    F4.name            = sprintf('%s: %.2f GHz %s (Sub-6 Benchmark)', F4.id, F4.f_GHz, mod_label(F4.M));

    P.feeder_options = {F1, F2, F3, F4};
    P.feeder_base    = F1;

    % --- Power & Aperture Options at 31.15 GHz QPSK (A1 - A3) ---
    A1 = F1;
    A1.id    = 'A1';
    A1.name  = sprintf('%s: Balanced (Pt=%.2f W, Dtx=%.2f m, Drx=%.2f m)', ...
                       A1.id, A1.Pt_W, A1.D_tx_m, A1.D_rx_m);

    A2 = F1;
    A2.id    = 'A2';
    A2.Pt_W  = 2.0;                   % 8x RF power (+9.03 dB)
    A2.D_tx_m = 0.08;                 % Smaller 8 cm HAPS dish (-5.46 dB gain)
    A2.name  = sprintf('%s: High Power / Small Dish (Pt=%.1f W, Dtx=%.2f m, Drx=%.2f m)', ...
                       A2.id, A2.Pt_W, A2.D_tx_m, A2.D_rx_m);

    A3 = F1;
    A3.id    = 'A3';
    A3.Pt_W  = 0.10;                  % 0.4x RF power (-3.98 dB)
    A3.D_rx_m = 0.90;                 % Double GS dish diameter (+6.02 dB gain)
    A3.name  = sprintf('%s: Low Power / Large GS Dish (Pt=%.2f W, Dtx=%.2f m, Drx=%.2f m)', ...
                       A3.id, A3.Pt_W, A3.D_tx_m, A3.D_rx_m);

    P.aperture_options = {A1, A2, A3};

    %% 6. HAPS Communication Payload DC Power & Night-Energy Model
    % NOTE: Non-PA subsystem values (12, 25, 15, 12 W) are ASSUMED
    % class-level engineering estimates for a regenerative 4-channel relay,
    % not vendor datasheet specifications.
    P.haps_pwr.pa_eff               = 0.25;  % Assumed linearized PA drain efficiency at OBO
    P.haps_pwr.P_rx_frontend_W      = 12.0;  % Assumed: 4-ch access LNA + downconverter [W]
    P.haps_pwr.P_baseband_mux_W     = 25.0;  % Assumed: demod, agg, FEC, feeder mod [W]
    P.haps_pwr.P_gimbal_pointing_W  = 15.0;  % Assumed: 2-axis feeder dish gimbal/tracking [W]
    P.haps_pwr.P_thermal_ctrl_W     = 12.0;  % Assumed: stratospheric heaters/thermal mgmt [W]
    P.haps_pwr.dcdc_eff             = 0.88;  % Assumed DC-DC power conversion efficiency

    % Night-time energy storage assumptions (EE 563 Week 4, Slide 22)
    P.haps_pwr.t_night_h            = 12.0;  % Design night duration [h]
    P.haps_pwr.usable_dod           = 0.80;  % Usable fraction of battery capacity (80% DoD)
    P.haps_pwr.batt_Wh_per_kg       = 250.0; % Specific energy of Li-ion pack [Wh/kg]

    % Candidate HAPS platform classes for feasibility comparison
    P.platforms(1).name              = 'Fixed-Wing HALE (Zephyr-class)';
    P.platforms(1).lift_type         = 'Aerodynamic';
    P.platforms(1).P_payload_avail_W = 100.0;
    P.platforms(1).P_flight_W        = 350.0;
    P.platforms(1).R_sk_km           = 3.0;
    P.platforms(1).station_keeping   = 'Bounded loiter circle';

    P.platforms(2).name              = 'Fixed-Wing HALE (Sunglider-class, Selected)';
    P.platforms(2).lift_type         = 'Aerodynamic';
    P.platforms(2).P_payload_avail_W = 300.0;
    P.platforms(2).P_flight_W        = NaN;   % Unverified/multi-kW (78 m, 10-motor); payload-only battery reported
    P.platforms(2).R_sk_km           = 3.0;
    P.platforms(2).station_keeping   = 'Bounded loiter circle';

    P.platforms(3).name              = 'Stratospheric Airship (Stratobus-class)';
    P.platforms(3).lift_type         = 'Buoyant + Prop.';
    P.platforms(3).P_payload_avail_W = 2500.0;
    P.platforms(3).P_flight_ref_10ms_W = 1500.0; % Drag power scales as v^3
    P.platforms(3).P_flight_W        = 1500.0;   % Nominal at 10 m/s wind
    P.platforms(3).R_sk_km           = 1.0;
    P.platforms(3).station_keeping   = 'Active thruster hold';

    P.platforms(4).name              = 'Stratospheric Balloon (Loon-class)';
    P.platforms(4).lift_type         = 'Buoyant (Passive)';
    P.platforms(4).P_payload_avail_W = 150.0;
    P.platforms(4).P_flight_W        = 50.0;     % Pump/valves & avionics only
    P.platforms(4).R_sk_km           = Inf;      % Cannot guarantee single-spot hold
    P.platforms(4).station_keeping   = 'Wind-layer drift';

    % Wind-speed sweep for airship v^3 propulsive scaling (Week 4, Slide 16)
    P.wind_sweep_ms = 5:1:25;

    %% 7. Coverage Grid & Elevation Thresholds
    P.cov_east_km   = -80:2:80;       % East-West grid [km]
    P.cov_north_km  = -100:2:50;      % North-South grid [km]
    P.el_thresholds = [15, 20, 30];   % Geometric minimum elevation angles [deg]

    %% 8. Output Directories
    this_dir = fileparts(mfilename('fullpath'));
    P.root_dir = fileparts(this_dir);
    P.out_dir  = fullfile(P.root_dir, 'outputs');
    P.fig_dir  = fullfile(P.out_dir, 'figures');
end

function lbl = ternary_mod(M)
    % Returns human-readable modulation name from constellation order M.
    switch M
        case 2,  lbl = 'BPSK';
        case 4,  lbl = 'QPSK';
        case 8,  lbl = '8PSK';
        case 16, lbl = '16QAM';
        case 64, lbl = '64QAM';
        otherwise, lbl = sprintf('%d-ARY', M);
    end
end
