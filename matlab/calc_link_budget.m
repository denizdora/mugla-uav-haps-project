function LB = calc_link_budget(cfg, geom, rain_rate_mmh, P)
% CALC_LINK_BUDGET  Evaluates a single RF link budget (UAV->HAPS or HAPS->GS)
%   following strict reference-plane accounting with zero double-counting.
%
%   REFERENCE PLANE CONVENTION (EE 563 RF Link Budgets, Slides 4, 11-14):
%     - Transmitter side: EIRP is evaluated at the Tx antenna radiating port
%         EIRP [dBW] = Pt [dBW] - L_tx [dB] + G_t [dBi]
%       where Pt is the ACTUAL carrier power after output back-off (OBO).
%     - Receiver side: System noise temperature T_sys is referred BACK to the
%       Rx antenna terminal:
%         T_sys = T_a_eff + (L_feed - 1)*T_phys + L_feed*T_e
%         T_e   = T0 * (10^(NF/10) - 1)
%       Therefore, carrier power C at that SAME antenna-terminal plane is:
%         C [dBW] = EIRP [dBW] + G_r [dBi] - L_path [dB]
%       IMPORTANT: Do NOT subtract L_feed again from C, and do NOT add NF
%       again to k*T_sys*B — either mistake would double-count losses/noise!
%     - Link margin is kept SEPARATE from physical attenuation L_path:
%         Margin [dB] = (Eb/N0)_avail - (Eb/N0)_req
%
%   INPUTS:
%     cfg           - Link configuration struct (P.access or feeder option)
%     geom          - Geometry struct from calc_geometry()
%     rain_rate_mmh - Rainfall rate R [mm/h] (0 for clear sky)
%     P             - Global constants struct from params_config()
%
%   OUTPUT:
%     LB            - Detailed struct of every RF budget line item.

    % Guard against terminals below the geometric horizon
    if ~geom.visible || geom.el_sph_deg <= 0.0
        LB.valid        = false;
        LB.Margin_dB    = -Inf;
        LB.EbN0_avail_dB = -Inf;
        LB.CN0_dBHz     = -Inf;
        LB.CN_dB        = -Inf;
        LB.L_FS_dB      = NaN;
        LB.A_rain_dB    = NaN;
        LB.L_path_dB    = NaN;
        return;
    end

    %% 1. Wavelength & Antenna Gains (efficiency counted ONCE)
    f_Hz     = cfg.f_GHz * 1e9;
    lambda_m = P.c / f_Hz;

    if isfield(cfg, 'use_tx_dish') && cfg.use_tx_dish
        % Parabolic dish gain: G = eta * (pi * D / lambda)^2
        Gt_dBi = 10 * log10(cfg.eta_tx) + 20 * log10(pi * cfg.D_tx_m / lambda_m);
    elseif isfield(cfg, 'use_patch_pattern') && cfg.use_patch_pattern
        % Balanis cos^q(zeta) upward microstrip patch radiation pattern:
        %   G_t(zeta) [dBi] = G0_dBi + 10*q*log10(cos(zeta)), zenith zeta = 90 - el
        cos_z  = max(1e-4, cosd(geom.zen_sph_deg));
        Gt_dBi = cfg.Gt_dBi + 10.0 * cfg.patch_q * log10(cos_z);
    else
        Gt_dBi = cfg.Gt_dBi;
    end

    if isfield(cfg, 'use_rx_dish') && cfg.use_rx_dish
        Gr_dBi = 10 * log10(cfg.eta_rx) + 20 * log10(pi * cfg.D_rx_m / lambda_m);
    else
        Gr_dBi = cfg.Gr_dBi;
    end

    %% 2. Transmitter EIRP
    Pt_dBW   = 10 * log10(cfg.Pt_W);
    Pt_dBm   = Pt_dBW + 30.0;
    EIRP_dBW = Pt_dBW - cfg.L_tx_dB + Gt_dBi;
    EIRP_dBm = EIRP_dBW + 30.0;

    %% 3. Free-Space Path Loss (FSPL) — two equivalent forms cross-checked
    d_m            = geom.d_sph_km * 1e3;
    L_FS_exact_dB  = 20 * log10(4.0 * pi * d_m / lambda_m);
    L_FS_course_dB = 92.45 + 20 * log10(cfg.f_GHz) + 20 * log10(geom.d_sph_km);
    assert(abs(L_FS_exact_dB - L_FS_course_dB) < 0.02, ...
        'FSPL unit-consistency check failed.');
    L_FS_dB = L_FS_exact_dB;

    %% 4. Rain Attenuation: Uniform-Layer & P.618-Based Path-Reduction Approx.
    % Specific rain attenuation gamma_r = k * R^alpha [dB/km] (ITU-R P.838-3)
    if rain_rate_mmh > 0
        gamma_r_dB_km = cfg.kr * (rain_rate_mmh ^ cfg.ar);
    else
        gamma_r_dB_km = 0.0;
    end

    % (a) Uniform-layer model (EE 563 RF Link Budgets, Slide 15)
    A_rain_unif_dB = gamma_r_dB_km * geom.L_rain_km;

    % (b) P.618-based horizontal path-reduction approximation (P.618-approx.):
    %     NOTE: Applies ITU-R P.618's horizontal reduction factor r_0.01
    %     (formally defined for the 0.01% exceedance rain rate R_0.01) to
    %     arbitrary rain rates R, rather than running the full statistical
    %     exceedance-probability method for Mugla. Always report alongside
    %     the conservative uniform-layer bound above.
    if rain_rate_mmh > 0 && geom.L_rain_km > 0
        LG_km  = geom.L_rain_km * cosd(geom.el_sph_deg); % Horizontal projection [km]
        r_p618 = 1.0 / (1.0 + 0.78 * sqrt(LG_km * gamma_r_dB_km / cfg.f_GHz) ...
                 - 0.38 * (1.0 - exp(-2.0 * LG_km)));
        r_p618 = max(0.25, min(1.0, r_p618));            % Clamp to physical bounds
    else
        r_p618 = 1.0;
    end
    A_rain_p618_dB = gamma_r_dB_km * geom.L_rain_km * r_p618;

    % Select primary rain loss according to config (both stay stored in LB)
    if strcmpi(cfg.rain_model, 'uniform')
        A_rain_dB = A_rain_unif_dB;
    else
        A_rain_dB = A_rain_p618_dB;
    end

    %% 5. Atmospheric Gas & Cloud Losses (cosecant elevation scaling)
    sin_el     = sind(geom.el_sph_deg);
    A_gas_dB   = cfg.A_gas_zenith_dB / sin_el;
    A_cloud_dB = cfg.A_cloud_zenith_dB / sin_el;

    %% 6. Total Physical Path Loss (positive dB sum, NO design margin here!)
    L_path_dB = L_FS_dB + A_rain_dB + A_gas_dB + A_cloud_dB + ...
                cfg.L_point_dB + cfg.L_pol_dB + cfg.L_other_dB;

    %% 7. Receiver System Noise Temperature & Figure of Merit G/T
    % Sky-looking receiver antenna noise rises during rain (radiative transfer):
    %   T_a_eff = T_a_clear * 10^(-A_rain/10) + T_m * (1 - 10^(-A_rain/10))
    % Ground-looking HAPS receiver already sees ~290 K warm Earth.
    if cfg.is_sky_looking
        atten_lin = 10 ^ (-A_rain_dB / 10.0);
        Ta_eff_K  = cfg.Ta_clear_K * atten_lin + cfg.Tm_rain_K * (1.0 - atten_lin);
    else
        Ta_eff_K  = cfg.Ta_clear_K;
    end

    L_feed_lin = 10 ^ (cfg.L_feed_dB / 10.0);          % Linear feed loss >= 1
    Te_K       = P.T0_K * (10 ^ (cfg.NF_dB / 10.0) - 1.0); % Equivalent Rx noise temp [K]
    T_sys_K    = Ta_eff_K + (L_feed_lin - 1.0) * cfg.T_phys_K + L_feed_lin * Te_K;
    GoT_dB_K   = Gr_dBi - 10 * log10(T_sys_K);         % Receiver G/T [dB/K]

    %% 8. Symbol Rate, Bandwidth & Link Performance Metrics
    bits_per_sym = log2(cfg.M);                        % 2 for QPSK, 4 for 16QAM
    Rs_Hz        = cfg.Rb_info_bps / (cfg.Rc * bits_per_sym); % Symbol rate [sym/s]
    B_occ_Hz     = Rs_Hz * (1.0 + cfg.alpha_rrc);      % Occupied RF bandwidth [Hz]
    Bn_Hz        = Rs_Hz;                              % Matched-filter noise BW [Hz]

    % Received carrier power at the antenna-terminal reference plane [dBW]
    % (Do NOT subtract L_feed_dB here; it is already referred in T_sys_K!)
    C_dBW = EIRP_dBW + Gr_dBi - L_path_dB;
    C_dBm = C_dBW + 30.0;

    % Integrated thermal noise power at the SAME antenna-terminal plane [dBW]
    N_dBW = 10 * log10(P.kB * T_sys_K * Bn_Hz);
    N_dBm = N_dBW + 30.0;

    % Carrier-to-noise spectral density [dB-Hz] and Carrier-to-noise ratio [dB]
    CN0_dBHz = EIRP_dBW + GoT_dB_K - L_path_dB - P.kB_dBW;
    CN_dB    = C_dBW - N_dBW;

    % Energy per information bit to noise density ratio [dB]
    EbN0_avail_dB = CN0_dBHz - 10 * log10(cfg.Rb_info_bps);

    % Available Link Margin [dB] (strictly separate from physical losses)
    Margin_dB = EbN0_avail_dB - cfg.EbN0_req_dB;

    %% 9. Self-Consistency Assertions (catches any unit/reference-plane bug!)
    assert(abs((C_dBW - 10 * log10(P.kB * T_sys_K)) - CN0_dBHz) < 1e-6, ...
        'Reference-plane mismatch between C_dBW and C/N0.');
    assert(abs((CN_dB + 10 * log10(Bn_Hz)) - CN0_dBHz) < 1e-6, ...
        'Consistency check failed: C/N + 10log10(Bn) != C/N0.');
    assert(abs((CN_dB + 10 * log10(Bn_Hz / cfg.Rb_info_bps)) - EbN0_avail_dB) < 1e-6, ...
        'Consistency check failed: Eb/N0 != C/N + 10log10(Bn/Rb).');

    %% 10. Package All Outputs
    LB.valid           = true;
    LB.lambda_m        = lambda_m;
    LB.f_GHz           = cfg.f_GHz;
    LB.rain_rate_mmh   = rain_rate_mmh;
    LB.Pt_dBW          = Pt_dBW;
    LB.Pt_dBm          = Pt_dBm;
    LB.Gt_dBi          = Gt_dBi;
    LB.Gr_dBi          = Gr_dBi;
    LB.L_tx_dB         = cfg.L_tx_dB;
    LB.EIRP_dBW        = EIRP_dBW;
    LB.EIRP_dBm        = EIRP_dBm;
    LB.L_FS_dB         = L_FS_dB;
    LB.gamma_r_dB_km   = gamma_r_dB_km;
    LB.r_p618          = r_p618;
    LB.A_rain_unif_dB  = A_rain_unif_dB;
    LB.A_rain_p618_dB  = A_rain_p618_dB;
    LB.A_rain_dB       = A_rain_dB;
    LB.A_gas_dB        = A_gas_dB;
    LB.A_cloud_dB      = A_cloud_dB;
    LB.L_point_dB      = cfg.L_point_dB;
    LB.L_pol_dB        = cfg.L_pol_dB;
    LB.L_other_dB      = cfg.L_other_dB;
    LB.L_path_dB       = L_path_dB;
    LB.Ta_eff_K        = Ta_eff_K;
    LB.Te_K            = Te_K;
    LB.T_sys_K         = T_sys_K;
    LB.GoT_dB_K        = GoT_dB_K;
    LB.Rb_info_bps     = cfg.Rb_info_bps;
    LB.Rs_Hz           = Rs_Hz;
    LB.B_occ_Hz        = B_occ_Hz;
    LB.Bn_Hz           = Bn_Hz;
    LB.C_dBW           = C_dBW;
    LB.C_dBm           = C_dBm;
    LB.N_dBW           = N_dBW;
    LB.N_dBm           = N_dBm;
    LB.CN0_dBHz        = CN0_dBHz;
    LB.CN_dB           = CN_dB;
    LB.EbN0_avail_dB   = EbN0_avail_dB;
    LB.EbN0_req_dB     = cfg.EbN0_req_dB;
    LB.Margin_dB       = Margin_dB;
end
