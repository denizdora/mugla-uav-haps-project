% RUN_ALL_ANALYSES  Master script for Project 1: Forest Fire Monitoring
%   via UAV-HAPS (Mugla, Turkiye).
%
%   Executes all 6 technical phases end-to-end using BASE MATLAB ONLY:
%     Phase 1: Service requirements, 3D geometry (flat vs spherical), and
%              ITU-R F.2439-0 station-keeping cylinder worst-case check.
%     Phase 2: HAPS communication payload DC power budget, night-time
%              battery sizing, platform feasibility, and airship v^3 wind.
%     Phase 3: ITU Region 1 / Turkiye frequency compliance, FDMA vs TDMA
%              multiple-access trade-off, symbol rates, and bandwidths.
%     Phase 4: Complete UAV->HAPS and HAPS->GS link budgets (clear sky,
%              moderate rain 15 mm/h, heavy rain 50 mm/h; P.618 vs uniform).
%     Phase 5: UAV horizontal distance sweep, rainfall sweep, and total
%              end-to-end propagation delay (min / nominal / max).
%     Phase 6: ALL Alternative Design Comparisons (P1-P3 positions, F1-F4
%              frequencies/modulations, A1-A3 power/aperture options) and
%              2D coverage boundary maps (geometric vs link-budget limited).
%
%   OUTPUTS SAVED:
%     ../outputs/results_summary.txt          (complete formatted report)
%     ../outputs/summary_tables.xlsx (or CSV) (key tables for Excel review)
%     ../outputs/figures/fig1..fig7_*.png     (7 high-res 300 DPI figures)

clear; clc; close all;

%% 0. Load Configuration & Ensure Output Folders Exist
P = params_config();
if ~exist(P.out_dir, 'dir'), mkdir(P.out_dir); end
if ~exist(P.fig_dir, 'dir'), mkdir(P.fig_dir); end

% Open diary/text log so every verified number is saved cleanly
log_path = fullfile(P.out_dir, 'results_summary.txt');
fid = fopen(log_path, 'w');
assert(fid > 0, 'Could not open results_summary.txt for writing.');

prn = @(varargin) print_both(fid, varargin{:});

prn('=====================================================================\n');
prn(' PROJECT 1: FOREST FIRE MONITORING VIA UAV-HAPS (MUGLA, TURKIYE)\n');
prn(' Verified Base-MATLAB Calculation Summary (EE 563 Standards)\n');
prn('=====================================================================\n\n');
prn('Datum: MSL | Re = %.1f km | c = %.0f m/s | kB = %.4e J/K\n', ...
    P.Re_km, P.c, P.kB);
prn('Service: %d UAVs x %.2f Mbit/s net = %.2f Mbit/s agg net\n', ...
    P.num_uavs, P.Rb_net_per_uav/1e6, P.Rb_agg_net/1e6);
prn('With %.0f%% framing overhead: %.2f Mbit/s/UAV | %.2f Mbit/s agg info\n', ...
    P.framing_overhead*100, P.Rb_info_per_uav/1e6, P.Rb_agg_info/1e6);
prn('Rain model (primary): %s-approx. (uniform-layer also reported) | h_rain = %.1f km\n', ...
    upper(P.rain_model), P.h_rain_km);
patch_hpbw_deg = 2 * acosd(0.5 ^ (1 / P.access.patch_q));
prn('UAV upward patch: G0 = %.1f dBi, cos^%.1f(zeta) pattern (HPBW = %.0f deg)\n\n', ...
    P.access.Gt_dBi, P.access.patch_q, patch_hpbw_deg);

%% ========================================================================
%% PHASE 1: GEOMETRY & STATION-KEEPING ENVELOPE (P1, P2, P3)
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 1: 3D GEOMETRY (FLAT vs SPHERICAL) & STATION-KEEPING WORST CASE\n');
prn('---------------------------------------------------------------------\n');

n_uav = P.num_uavs;
n_pos = numel(P.haps_positions);

geom_uav = cell(n_pos, n_uav);
geom_gs  = cell(n_pos, 1);

% Collect table rows for spreadsheet export
p1_pos = {}; p1_link = {}; p1_x = []; p1_dflat = []; p1_dsph = [];
p1_err = []; p1_el = []; p1_zen = []; p1_lrain = []; p1_tau = [];

for ip = 1:n_pos
    hp = P.haps_positions(ip);
    prn('\n>> %s (H = %.1f km MSL)\n', hp.label, P.H_haps_km);
    prn('  %-28s %6s %7s %7s %6s %6s %6s %6s %7s\n', ...
        'Link', 'x[km]', 'd_fl', 'd_sph', 'err%', 'el[d]', 'ze[d]', 'Lr[km]', 'tau[ms]');

    for iu = 1:n_uav
        g = calc_geometry(P.uav_pos_km(iu,:), P.h_uav_km, ...
                          hp.pos_km, P.H_haps_km, P.h_rain_km, P);
        geom_uav{ip, iu} = g;
        prn('  %-28s %6.2f %7.2f %7.2f %6.3f %6.2f %6.2f %6.2f %7.4f\n', ...
            P.uav_names{iu}, g.x_km, g.d_flat_km, g.d_sph_km, ...
            g.flat_err_pct, g.el_sph_deg, g.zen_sph_deg, g.L_rain_km, g.delay_ms);

        p1_pos{end+1,1}  = hp.id;       %#ok<AGROW>
        p1_link{end+1,1} = P.uav_names{iu}; %#ok<AGROW>
        p1_x(end+1,1)    = g.x_km;      %#ok<AGROW>
        p1_dflat(end+1,1)= g.d_flat_km; %#ok<AGROW>
        p1_dsph(end+1,1) = g.d_sph_km;  %#ok<AGROW>
        p1_err(end+1,1)  = g.flat_err_pct; %#ok<AGROW>
        p1_el(end+1,1)   = g.el_sph_deg;   %#ok<AGROW>
        p1_zen(end+1,1)  = g.zen_sph_deg;  %#ok<AGROW>
        p1_lrain(end+1,1)= g.L_rain_km;    %#ok<AGROW>
        p1_tau(end+1,1)  = g.delay_ms;     %#ok<AGROW>
    end

    g_gs = calc_geometry(P.gs_pos_km, P.h_gs_km, ...
                         hp.pos_km, P.H_haps_km, P.h_rain_km, P);
    geom_gs{ip} = g_gs;
    prn('  %-28s %6.2f %7.2f %7.2f %6.3f %6.2f %6.2f %6.2f %7.4f\n', ...
        'HAPS -> Mugla GS (Feeder)', g_gs.x_km, g_gs.d_flat_km, g_gs.d_sph_km, ...
        g_gs.flat_err_pct, g_gs.el_sph_deg, g_gs.zen_sph_deg, g_gs.L_rain_km, g_gs.delay_ms);

    p1_pos{end+1,1}  = hp.id;
    p1_link{end+1,1} = 'HAPS -> Mugla GS';
    p1_x(end+1,1)    = g_gs.x_km;
    p1_dflat(end+1,1)= g_gs.d_flat_km;
    p1_dsph(end+1,1) = g_gs.d_sph_km;
    p1_err(end+1,1)  = g_gs.flat_err_pct;
    p1_el(end+1,1)   = g_gs.el_sph_deg;
    p1_zen(end+1,1)  = g_gs.zen_sph_deg;
    p1_lrain(end+1,1)= g_gs.L_rain_km;
    p1_tau(end+1,1)  = g_gs.delay_ms;
end

% Station-keeping cylinder worst case for Baseline P1 (R=3 km, A=19.5..20.5 km)
prn('\n>> Station-Keeping Cylinder Worst-Case Check (P1: R=%.1f km, A=%.1f-%.1f km):\n', ...
    P.R_haps_km, P.A_min_km, P.A_max_km);
g_u4_nom = geom_uav{1, 4};
g_u4_far = calc_geometry([0, 0], P.h_uav_km, [g_u4_nom.x_km + P.R_haps_km, 0], P.A_min_km, P.h_rain_km, P);
g_u4_maxd= calc_geometry([0, 0], P.h_uav_km, [g_u4_nom.x_km + P.R_haps_km, 0], P.A_max_km, P.h_rain_km, P);
g_gs_nom = geom_gs{1};
g_gs_far = calc_geometry([0, 0], P.h_gs_km, [g_gs_nom.x_km + P.R_haps_km, 0], P.A_min_km, P.h_rain_km, P);
g_gs_maxd= calc_geometry([0, 0], P.h_gs_km, [g_gs_nom.x_km + P.R_haps_km, 0], P.A_max_km, P.h_rain_km, P);
% Also compute P2 worst-case UAV 4 elevation for fair P1 vs P2 comparison
g_p2_u4_nom = geom_uav{2, 4};
g_p2_u4_far = calc_geometry([0, 0], P.h_uav_km, [g_p2_u4_nom.x_km + P.R_haps_km, 0], P.A_min_km, P.h_rain_km, P);
prn('  UAV 4 (nom->worst): x=%.1f->%.1f km | d=%.2f->%.2f km | el=%.2f->%.2f deg\n', ...
    g_u4_nom.x_km, g_u4_far.x_km, g_u4_nom.d_sph_km, g_u4_maxd.d_sph_km, ...
    g_u4_nom.el_sph_deg, g_u4_far.el_sph_deg);
prn('  GS    (nom->worst): x=%.1f->%.1f km | d=%.2f->%.2f km | el=%.2f->%.2f deg\n', ...
    g_gs_nom.x_km, g_gs_far.x_km, g_gs_nom.d_sph_km, g_gs_maxd.d_sph_km, ...
    g_gs_nom.el_sph_deg, g_gs_far.el_sph_deg);
prn('  P2 UAV 4 SK worst : x=%.1f->%.1f km | el=%.2f->%.2f deg (zeta=%.2f->%.2f deg)\n\n', ...
    g_p2_u4_nom.x_km, g_p2_u4_far.x_km, g_p2_u4_nom.el_sph_deg, g_p2_u4_far.el_sph_deg, ...
    g_p2_u4_nom.zen_sph_deg, g_p2_u4_far.zen_sph_deg);

%% ========================================================================
%% PHASE 2: HAPS PAYLOAD DC POWER & NIGHT-TIME BATTERY SIZING
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 2: HAPS PAYLOAD DC POWER & NIGHT-TIME BATTERY SIZING\n');
prn('---------------------------------------------------------------------\n');

n_ap = numel(P.aperture_options);
pwr_ap = cell(1, n_ap);
for ia = 1:n_ap
    ap = P.aperture_options{ia};
    pw = calc_haps_power(ap.Pt_W, P);
    pwr_ap{ia} = pw;
    prn('\n>> %s\n', ap.name);
    prn('  RF Tx Power = %.2f W | PA DC (eta=%.0f%%) = %.2f W\n', ...
        pw.Pt_feeder_W, P.haps_pwr.pa_eff*100, pw.P_PA_dc_W);
    prn('  Rx FE=%.1f W + Baseband=%.1f W + Gimbal=%.1f W + Thermal=%.1f W\n', ...
        pw.P_rx_fe_W, pw.P_bb_mux_W, pw.P_gimbal_W, pw.P_thermal_W);
    prn('  Subtotal = %.2f W | DC-DC loss (eta=%.0f%%) = %.2f W | TOTAL BUS DC = %.2f W\n', ...
        pw.P_subtotal_W, P.haps_pwr.dcdc_eff*100, pw.P_dcdc_loss_W, pw.P_payload_dc_W);
    prn('  Payload night energy (%.0f h, %.0f%% DoD): req=%.3f kWh | nom=%.3f kWh | batt=%.2f kg\n', ...
        P.haps_pwr.t_night_h, P.haps_pwr.usable_dod*100, ...
        pw.E_payload_req_kWh, pw.E_payload_nom_kWh, pw.m_batt_payload_kg);
    for ip = 1:numel(P.platforms)
        status = 'PASS'; if ~pw.plat_pass(ip), status = 'FAIL'; end
        if isnan(pw.plat_total_E_kWh(ip))
            prn('    vs %-42s (%.0f W): %5.1f%% [%s] | payload batt only (flight power multi-kW / N/A)\n', ...
                P.platforms(ip).name, P.platforms(ip).P_payload_avail_W, ...
                pw.plat_util_pct(ip), status);
        else
            prn('    vs %-42s (%.0f W): %5.1f%% [%s] | total batt=%.1f kWh (%.1f kg)\n', ...
                P.platforms(ip).name, P.platforms(ip).P_payload_avail_W, ...
                pw.plat_util_pct(ip), status, pw.plat_total_E_kWh(ip), pw.plat_total_m_kg(ip));
        end
    end
end
prn('\n');

%% ========================================================================
%% PHASE 3: MULTIPLE ACCESS (FDMA vs TDMA) & BANDWIDTH PLAN
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 3: TRANSMISSION & MULTIPLE-ACCESS DESIGN (FDMA vs TDMA)\n');
prn('---------------------------------------------------------------------\n');

% FDMA (Baseline): each UAV transmits continuously on its own channel
Rs_fdma_Hz   = P.Rb_info_per_uav / (P.access.Rc * log2(P.access.M));
Bocc_fdma_Hz = Rs_fdma_Hz * (1 + P.access.alpha_rrc);
Btot_fdma_Hz = P.num_uavs * P.access.fdma_chan_bw_Hz; % 4 x 5.0 MHz = 20.0 MHz

% TDMA (Comparison): all 4 UAVs share 1 wider channel at 4x burst rate
Rb_tdma_burst = P.num_uavs * P.Rb_info_per_uav * (1 + P.access.tdma_overhead);
Rs_tdma_Hz    = Rb_tdma_burst / (P.access.Rc * log2(P.access.M));
Bocc_tdma_Hz  = Rs_tdma_Hz * (1 + P.access.alpha_rrc);
% To keep identical Eb/N0 (same energy per bit), burst power scales by 4*(1+oh)
tdma_pwr_ratio = P.num_uavs * (1 + P.access.tdma_overhead);
Pt_tdma_W      = P.access.Pt_W * tdma_pwr_ratio;
tdma_pwr_pen_dB = 10 * log10(tdma_pwr_ratio);

% Differential slant-range propagation delay -> minimum guard time for TDMA
uav_ds_p1 = cellfun(@(g) g.d_sph_km, geom_uav(1,:));
dt_diff_us = ((max(uav_ds_p1) - min(uav_ds_p1)) * 1e3 / P.c) * 1e6;

prn('Access band: %.2f GHz (%s)\n', P.access.f_GHz, P.access.band_note);
prn('Modulation: QPSK (2 bits/sym), FEC Rc=%.2f, RRC alpha=%.2f\n', P.access.Rc, P.access.alpha_rrc);
prn('  FDMA (Selected): Rs=%.3f Msym/s/UAV | B_occ=%.3f MHz/UAV | Ch=%.1f MHz | Total=%.2f MHz\n', ...
    Rs_fdma_Hz/1e6, Bocc_fdma_Hz/1e6, P.access.fdma_chan_bw_Hz/1e6, Btot_fdma_Hz/1e6);
prn('    UAV Tx peak power = %.2f W (%.2f dBm) | Guard band = %.3f MHz/ch\n', ...
    P.access.Pt_W, 10*log10(P.access.Pt_W)+30, (P.access.fdma_chan_bw_Hz - Bocc_fdma_Hz)/1e6);
prn('  TDMA (Alternative, %.0f%% burst overhead): Rs=%.3f Msym/s | B_occ=%.3f MHz shared\n', ...
    P.access.tdma_overhead*100, Rs_tdma_Hz/1e6, Bocc_tdma_Hz/1e6);
prn('    UAV Tx peak power = %.2f W (%.2f dBm, +%.2f dB penalty!)\n', ...
    Pt_tdma_W, 10*log10(Pt_tdma_W)+30, tdma_pwr_pen_dB);
prn('    Min differential propagation guard time (P1) = %.2f us\n\n', dt_diff_us);

%% ========================================================================
%% PHASE 4: COMPLETE BASELINE LINK BUDGETS (P1, F1, A1)
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 4: COMPLETE BASELINE LINK BUDGETS (%s: [%.4g, %.4g] km, H=%.4g km)\n', ...
    P.haps_positions(1).id, P.haps_positions(1).pos_km(1), P.haps_positions(1).pos_km(2), P.H_haps_km);
prn('---------------------------------------------------------------------\n');

prn('\n>> UAV -> HAPS Access Link (%.2f GHz, FDMA, %s, Clear Sky vs 50 mm/h)\n', ...
    P.access.f_GHz, mod_str(P.access.M));
prn('  %-28s %6s %7s %7s %6s %6s %6s %7s %7s %6s\n', ...
    'UAV', 'd[km]', 'EIRP_W', 'L_FS', 'Ar50', 'Lpath', 'G/T', 'C/N0', 'Eb/N0', 'MrgClr');
for iu = 1:n_uav
    lb0  = calc_link_budget(P.access, geom_uav{1,iu}, 0,  P);
    lb50 = calc_link_budget(P.access, geom_uav{1,iu}, 50, P);
    prn('  %-28s %6.2f %7.2f %7.2f %6.3f %6.2f %6.2f %7.2f %7.2f %6.2f\n', ...
        P.uav_names{iu}, geom_uav{1,iu}.d_sph_km, lb0.EIRP_dBW, lb0.L_FS_dB, ...
        lb50.A_rain_dB, lb0.L_path_dB, lb0.GoT_dB_K, lb0.CN0_dBHz, lb0.EbN0_avail_dB, lb0.Margin_dB);
end

% Detailed line-by-line printout for worst-case UAV 4 (clear sky) and HAPS->GS
lb_u4_clr = calc_link_budget(P.access, geom_uav{1,4}, 0,  P);
lb_u4_r50 = calc_link_budget(P.access, geom_uav{1,4}, 50, P);
prn('\n>> Detailed Line-by-Line Budget: UAV 4 -> HAPS (%.2f GHz, %s)\n', ...
    P.access.f_GHz, P.haps_positions(1).id);
print_detailed_lb(prn, lb_u4_clr, lb_u4_r50, geom_uav{1,4});

prn('\n>> Detailed Line-by-Line Budget: HAPS -> Mugla GS (%s: %.2f GHz, %s, %s)\n', ...
    P.feeder_base.id, P.feeder_base.f_GHz, mod_str(P.feeder_base.M), P.haps_positions(1).id);
lb_gs_clr = calc_link_budget(P.feeder_base, geom_gs{1}, 0,  P);
lb_gs_r15 = calc_link_budget(P.feeder_base, geom_gs{1}, 15, P);
lb_gs_r50 = calc_link_budget(P.feeder_base, geom_gs{1}, 50, P);
print_detailed_lb(prn, lb_gs_clr, lb_gs_r15, geom_gs{1});

% Station-keeping worst-case link margins at P1 (and P2 UAV 4 for comparison)
%   Access UAV 4: check BOTH A_min (largest zeta / roll-off) and A_max (largest d)
lb_u4_sk_amin = calc_link_budget(P.access, g_u4_far,  0, P);
lb_u4_sk_amax = calc_link_budget(P.access, g_u4_maxd, 0, P);
if lb_u4_sk_amin.Margin_dB <= lb_u4_sk_amax.Margin_dB
    lb_u4_sk_clr = lb_u4_sk_amin; g_u4_sk_worst = g_u4_far;
else
    lb_u4_sk_clr = lb_u4_sk_amax; g_u4_sk_worst = g_u4_maxd;
end
lb_p2_u4_sk  = calc_link_budget(P.access,      g_p2_u4_far, 0,  P);
lb_gs_sk_clr = calc_link_budget(P.feeder_base, g_gs_maxd,   0,  P);
lb_gs_sk_r15 = calc_link_budget(P.feeder_base, g_gs_far,    15, P);
lb_gs_sk_r50 = calc_link_budget(P.feeder_base, g_gs_far,    50, P);
prn('\n>> Station-Keeping Worst-Case Link Margins (%s: R=%.1f km, A=%.1f-%.1f km):\n', ...
    P.haps_positions(1).id, P.R_haps_km, P.A_min_km, P.A_max_km);
prn('  P1 UAV 4 Access (Clr)    : d=%.2f km, zeta=%.2f deg, Gt=%.2f dBi -> Margin = %.2f dB (nom %.2f dB)\n', ...
    g_u4_sk_worst.d_sph_km, g_u4_sk_worst.zen_sph_deg, lb_u4_sk_clr.Gt_dBi, lb_u4_sk_clr.Margin_dB, lb_u4_clr.Margin_dB);
prn('  P2 UAV 4 Access (Clr)    : d=%.2f km, zeta=%.2f deg, Gt=%.2f dBi -> Margin = %.2f dB\n', ...
    g_p2_u4_far.d_sph_km, g_p2_u4_far.zen_sph_deg, lb_p2_u4_sk.Gt_dBi, lb_p2_u4_sk.Margin_dB);
prn('  P1 GS F1 (Clr, A_max)    : d=%.2f km, el=%.2f deg -> Margin = %.2f dB (nom %.2f dB)\n', ...
    g_gs_maxd.d_sph_km, g_gs_maxd.el_sph_deg, lb_gs_sk_clr.Margin_dB, lb_gs_clr.Margin_dB);
prn('  P1 GS F1 (15 mm/h, A_min): d=%.2f km, el=%.2f deg -> Margin = %.2f dB (nom %.2f dB)\n', ...
    g_gs_far.d_sph_km, g_gs_far.el_sph_deg, lb_gs_sk_r15.Margin_dB, lb_gs_r15.Margin_dB);
prn('  P1 GS F1 (50 mm/h, A_min): d=%.2f km, el=%.2f deg -> Margin = %.2f dB (nom %.2f dB)\n', ...
    g_gs_far.d_sph_km, g_gs_far.el_sph_deg, lb_gs_sk_r50.Margin_dB, lb_gs_r50.Margin_dB);

prn('\n>> Feeder Rain-Rate Table (%s, %s: %.2f GHz, %s) — P.618-approx. vs Uniform Layer\n', ...
    P.haps_positions(1).id, P.feeder_base.id, P.feeder_base.f_GHz, mod_str(P.feeder_base.M));
prn('  %7s %8s %9s %8s %8s %8s %10s %8s\n', ...
    'R[mm/h]', 'gam[dB/k]', 'Ar_P618ap', 'Ar_Unif', 'Ta[K]', 'Tsys[K]', 'Mrg_P618ap', 'Mrg_Unif');
for ir = 1:numel(P.rain_rates_table)
    R = P.rain_rates_table(ir);
    cfg_u = P.feeder_base; cfg_u.rain_model = 'uniform';
    lb_p = calc_link_budget(P.feeder_base, geom_gs{1}, R, P);
    lb_u = calc_link_budget(cfg_u,         geom_gs{1}, R, P);
    prn('  %7.0f %8.3f %9.2f %8.2f %8.1f %8.1f %10.2f %8.2f\n', ...
        R, lb_p.gamma_r_dB_km, lb_p.A_rain_p618_dB, lb_p.A_rain_unif_dB, ...
        lb_p.Ta_eff_K, lb_p.T_sys_K, lb_p.Margin_dB, lb_u.Margin_dB);
end

% Check antenna-gain & bandwidth numbers for Feeder options
prn('\n>> Feeder Option RF Characteristics:\n');
for io = 1:numel(P.feeder_options)
    fo = P.feeder_options{io};
    lbo = calc_link_budget(fo, geom_gs{1}, 0, P);
    prn('  %-34s: Gt=%.2f dBi | Gr=%.2f dBi | Rs=%.2f Msym/s | Bocc=%.2f MHz\n', ...
        fo.name, lbo.Gt_dBi, lbo.Gr_dBi, lbo.Rs_Hz/1e6, lbo.B_occ_Hz/1e6);
end
prn('\n');

%% ========================================================================
%% PHASE 5: POSITION SWEEP, RAINFALL SWEEP & TOTAL PROPAGATION DELAY
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 5: CHANNEL SWEEPS & END-TO-END PROPAGATION DELAY\n');
prn('---------------------------------------------------------------------\n');

% 5a. UAV horizontal distance sweep (0 to 70 km from HAPS nadir)
x_sweep = 0:1:70;
d_sweep = zeros(size(x_sweep));
el_sweep = zeros(size(x_sweep));
mrg_uav_clr = zeros(size(x_sweep));
mrg_uav_r50 = zeros(size(x_sweep));
lfs_uav = zeros(size(x_sweep));
for ix = 1:numel(x_sweep)
    gx = calc_geometry([0, 0], P.h_uav_km, [x_sweep(ix), 0], P.H_haps_km, P.h_rain_km, P);
    lb0  = calc_link_budget(P.access, gx, 0,  P);
    lb50 = calc_link_budget(P.access, gx, 50, P);
    d_sweep(ix)     = gx.d_sph_km;
    el_sweep(ix)    = gx.el_sph_deg;
    lfs_uav(ix)     = lb0.L_FS_dB;
    mrg_uav_clr(ix) = lb0.Margin_dB;
    mrg_uav_r50(ix) = lb50.Margin_dB;
end

% Maximum horizontal range where UAV access margin >= 0 dB
idx_ok = find(mrg_uav_clr >= 0);
x_uav_max_link_km = x_sweep(idx_ok(end));
if x_uav_max_link_km >= max(x_sweep)
    x_uav_max_str = sprintf('>%.0f km', max(x_sweep));
else
    x_uav_max_str = sprintf('~%.0f km', x_uav_max_link_km);
end
prn('UAV->HAPS max horizontal distance (Margin >= 0 dB, clear): %s (el=%.1f deg)\n', ...
    x_uav_max_str, el_sweep(idx_ok(end)));

% 5b. Total one-way propagation delay (UAV -> HAPS -> Mugla GS)
tau_all_p1 = zeros(1, n_uav);
for iu = 1:n_uav
    tau_all_p1(iu) = geom_uav{1,iu}.delay_ms + geom_gs{1}.delay_ms;
end
% Best-case (nadir both hops) & worst-case (station-keeping edge)
g_nadir_uav = calc_geometry([0,0], P.h_uav_km, [0,0], P.A_min_km, P.h_rain_km, P);
g_nadir_gs  = calc_geometry([0,0], P.h_gs_km,  [0,0], P.A_min_km, P.h_rain_km, P);
tau_min_ms  = g_nadir_uav.delay_ms + g_nadir_gs.delay_ms;
tau_max_ms  = g_u4_maxd.delay_ms + g_gs_maxd.delay_ms;

prn('One-Way End-to-End Propagation Delay (UAV -> HAPS -> GS):\n');
prn('  Theoretical min (both at nadir, A_min=%.1f km): %.4f ms (%.1f us)\n', P.A_min_km, tau_min_ms, tau_min_ms*1e3);
prn('  Baseline %s UAV 1..%d: %.4f, %.4f, %.4f, %.4f ms\n', P.haps_positions(1).id, n_uav, tau_all_p1);
prn('  Worst-case %s (SK edge, A_max=%.1f km, UAV 4): %.4f ms (%.1f us)\n', P.haps_positions(1).id, P.A_max_km, tau_max_ms, tau_max_ms*1e3);
prn('  (Note: propagation delay << framing/codec/buffering latency of tens of ms.)\n\n');

%% ========================================================================
%% PHASE 6: ALL ALTERNATIVE DESIGN COMPARISONS & COVERAGE BOUNDARIES
%% ========================================================================
prn('---------------------------------------------------------------------\n');
prn('PHASE 6: ALL ALTERNATIVE DESIGN COMPARISONS\n');
prn('---------------------------------------------------------------------\n');

% 6a. HAPS Position Comparison (P1 vs P2 vs P3)
prn('\n>> 6A. HAPS Position Comparison (%s: %.2f GHz %s Feeder, Access %.2f GHz):\n', ...
    P.feeder_base.id, P.feeder_base.f_GHz, mod_str(P.feeder_base.M), P.access.f_GHz);
prn('  %-5s %9s %9s %9s %9s %9s %9s\n', ...
    'Pos', 'UAV4_el', 'UAV4_Mrg', 'GS_el', 'GS_Mrg0', 'GS_Mrg15', 'GS_Mrg50');
pos_summary = zeros(n_pos, 6);
for ip = 1:n_pos
    lbu4 = calc_link_budget(P.access,      geom_uav{ip,4}, 0,  P);
    lbg0 = calc_link_budget(P.feeder_base, geom_gs{ip},    0,  P);
    lbg15= calc_link_budget(P.feeder_base, geom_gs{ip},    15, P);
    lbg50= calc_link_budget(P.feeder_base, geom_gs{ip},    50, P);
    pos_summary(ip,:) = [geom_uav{ip,4}.el_sph_deg, lbu4.Margin_dB, ...
                         geom_gs{ip}.el_sph_deg, lbg0.Margin_dB, lbg15.Margin_dB, lbg50.Margin_dB];
    prn('  %-5s %9.2f %9.2f %9.2f %9.2f %9.2f %9.2f\n', ...
        P.haps_positions(ip).id, pos_summary(ip,:));
end

% 6b. Feeder Frequency & Modulation Comparison (F1..F4 at P1)
prn('\n>> 6B. Feeder Frequency & Modulation Comparison (at P1, A1 Power/Dish):\n');
prn('  %-32s %7s %7s %7s %7s %7s %7s\n', ...
    'Option', 'Bocc[M]', 'Gt[dBi]', 'Gr[dBi]', 'Mrg0', 'Mrg15', 'Mrg50');
freq_summary = zeros(numel(P.feeder_options), 6);
for io = 1:numel(P.feeder_options)
    fo = P.feeder_options{io};
    l0  = calc_link_budget(fo, geom_gs{1}, 0,  P);
    l15 = calc_link_budget(fo, geom_gs{1}, 15, P);
    l50 = calc_link_budget(fo, geom_gs{1}, 50, P);
    freq_summary(io,:) = [l0.B_occ_Hz/1e6, l0.Gt_dBi, l0.Gr_dBi, ...
                          l0.Margin_dB, l15.Margin_dB, l50.Margin_dB];
    prn('  %-32s %7.2f %7.2f %7.2f %7.2f %7.2f %7.2f\n', fo.name, freq_summary(io,:));
end

% 6c. Power & Aperture Comparison (A1..A3 at P1)
prn('\n>> 6C. Power & Aperture Comparison (at %s, %.2f GHz %s):\n', ...
    P.haps_positions(1).id, P.feeder_base.f_GHz, mod_str(P.feeder_base.M));
prn('  %-56s %7s %7s %7s %7s\n', 'Option', 'P_dc[W]', 'Mrg0', 'Mrg15', 'Mrg50');
ap_summary = zeros(n_ap, 4);
for ia = 1:n_ap
    ap = P.aperture_options{ia};
    l0  = calc_link_budget(ap, geom_gs{1}, 0,  P);
    l15 = calc_link_budget(ap, geom_gs{1}, 15, P);
    l50 = calc_link_budget(ap, geom_gs{1}, 50, P);
    ap_summary(ia,:) = [pwr_ap{ia}.P_payload_dc_W, l0.Margin_dB, l15.Margin_dB, l50.Margin_dB];
    prn('  %-56s %7.2f %7.2f %7.2f %7.2f\n', ap.name, ap_summary(ia,:));
end

% 6d. Feeder Rainfall Sweep (0..60 mm/h) for F1..F4 (P.618 + F1 uniform)
R_sw = P.rain_rate_sweep;
mrg_f_p618 = zeros(numel(P.feeder_options), numel(R_sw));
mrg_f1_unif = zeros(1, numel(R_sw));
for io = 1:numel(P.feeder_options)
    fo = P.feeder_options{io};
    for ir = 1:numel(R_sw)
        lb = calc_link_budget(fo, geom_gs{1}, R_sw(ir), P);
        mrg_f_p618(io, ir) = lb.Margin_dB;
        if io == 1
            fu = fo; fu.rain_model = 'uniform';
            lbu = calc_link_budget(fu, geom_gs{1}, R_sw(ir), P);
            mrg_f1_unif(ir) = lbu.Margin_dB;
        end
    end
end

% Find max tolerable rain rate (Margin >= 0 dB) for each feeder option
prn('\n>> Max Tolerable Rain Rate at P1 (Margin >= 0 dB):\n');
for io = 1:numel(P.feeder_options)
    idx_r = find(mrg_f_p618(io,:) >= 0);
    if numel(idx_r) == numel(R_sw)
        prn('  %-32s: >%d mm/h (P.618-approx.)\n', P.feeder_options{io}.name, R_sw(end));
    elseif isempty(idx_r)
        prn('  %-32s: <1 mm/h (does not close)\n', P.feeder_options{io}.name);
    else
        prn('  %-32s: ~%d mm/h (P.618-approx.)\n', P.feeder_options{io}.name, R_sw(idx_r(end)));
    end
end
f1_unif_label = sprintf('%s: %.2f GHz %s', P.feeder_options{1}.id, ...
    P.feeder_options{1}.f_GHz, mod_str(P.feeder_options{1}.M));
idx_u = find(mrg_f1_unif >= 0);
if isempty(idx_u)
    prn('  %-32s: <1 mm/h (Uniform layer)\n', f1_unif_label);
elseif numel(idx_u) == numel(R_sw)
    prn('  %-32s: >%d mm/h (Uniform layer)\n', f1_unif_label, R_sw(end));
else
    prn('  %-32s: ~%d mm/h (Uniform layer)\n', f1_unif_label, R_sw(idx_u(end)));
end

% 6e. 2D Coverage Grid over Mugla (HAPS at Baseline P1)
% Compare geometric footprint (theta_min = 15, 20, 30 deg) vs. usable
% link-budget contour (Feeder Margin >= 0 dB at 30 & 50 mm/h heavy rain,
% showing that usable service boundary shrinks drastically vs geometry!).
[EE, NN] = meshgrid(P.cov_east_km, P.cov_north_km);
EL_uav_grid  = zeros(size(EE));
EL_gs_grid   = zeros(size(EE));
MRG_uav_grid = zeros(size(EE));
MRG_f1_r30   = zeros(size(EE));
MRG_f1_r50   = zeros(size(EE));
MRG_f3_r50   = zeros(size(EE));

p1_xy = P.haps_positions(1).pos_km;
for r = 1:size(EE, 1)
    for c = 1:size(EE, 2)
        pt = [EE(r,c), NN(r,c)];
        % UAV at pt -> HAPS at P1
        gu = calc_geometry(pt, P.h_uav_km, p1_xy, P.H_haps_km, P.h_rain_km, P);
        EL_uav_grid(r,c) = gu.el_sph_deg;
        lbu = calc_link_budget(P.access, gu, 0, P);
        MRG_uav_grid(r,c) = lbu.Margin_dB;

        % HAPS at P1 -> hypothetical GS at pt (for feeder rain footprint)
        gg = calc_geometry(pt, P.h_gs_km, p1_xy, P.H_haps_km, P.h_rain_km, P);
        EL_gs_grid(r,c) = gg.el_sph_deg;
        lbg30 = calc_link_budget(P.feeder_options{1}, gg, 30, P);
        lbg50 = calc_link_budget(P.feeder_options{1}, gg, 50, P);
        lb350 = calc_link_budget(P.feeder_options{3}, gg, 50, P);
        MRG_f1_r30(r,c) = lbg30.Margin_dB;
        MRG_f1_r50(r,c) = lbg50.Margin_dB;
        MRG_f3_r50(r,c) = lb350.Margin_dB;
    end
end

prn('\n>> Coverage Footprint Radii Around %s (H = %.4g km, h_GS = %.2f km):\n', ...
    P.haps_positions(1).id, P.H_haps_km, P.h_gs_km);
for th = P.el_thresholds
    % Spherical-Earth ground radius formula for given elevation threshold
    r0 = P.Re_km + P.h_gs_km;
    r1 = P.Re_km + P.H_haps_km;
    d_th = -r0*sind(th) + sqrt(r1^2 - (r0*cosd(th))^2);
    beta_th = acosd((r0^2 + r1^2 - d_th^2) / (2*r0*r1));
    x_th = P.Re_km * deg2rad(beta_th);
    prn('  Geometric footprint (theta_min = %2d deg): radius = %.2f km | area = %.0f km^2\n', ...
        th, x_th, pi*x_th^2);
end
% Compute exact link-limited GS radius for F1 & F3 at 50 mm/h rain
for io = [1, 3]
    rad_test = 0:0.5:100;
    r_lim = 0;
    for irad = 1:numel(rad_test)
        gg = calc_geometry([rad_test(irad), 0], P.h_gs_km, [0, 0], P.H_haps_km, P.h_rain_km, P);
        lb = calc_link_budget(P.feeder_options{io}, gg, 50, P);
        if lb.Margin_dB >= 0
            r_lim = rad_test(irad);
        end
    end
    prn('  Usable link radius at 50 mm/h rain (%s): %.1f km\n', P.feeder_options{io}.id, r_lim);
end

prn('\n=====================================================================\n');
prn('ALL ASSERTIONS PASSED. GENERATING TABLES & 7 FIGURES...\n');
prn('=====================================================================\n');
fclose(fid);

%% ========================================================================
%% EXPORT SUMMARY TABLES (Excel with CSV Fallback)
%% ========================================================================
T_geom = table(p1_pos, p1_link, p1_x, p1_dflat, p1_dsph, p1_err, p1_el, p1_zen, p1_lrain, p1_tau, ...
    'VariableNames', {'HAPS_Pos','Link','Horiz_km','d_Flat_km','d_Sph_km','Flat_Err_pct', ...
                      'El_deg','Zen_deg','L_rain_km','Delay_ms'});

T_pos = table({P.haps_positions.id}', pos_summary(:,1), pos_summary(:,2), ...
    pos_summary(:,3), pos_summary(:,4), pos_summary(:,5), pos_summary(:,6), ...
    'VariableNames', {'HAPS_Pos','UAV4_El_deg','UAV4_Mrg0_dB','GS_El_deg', ...
                      'GS_Mrg0_dB','GS_Mrg15_dB','GS_Mrg50_dB'});

T_freq = table(cellfun(@(s) s.name, P.feeder_options', 'UniformOutput', false), ...
    freq_summary(:,1), freq_summary(:,2), freq_summary(:,3), ...
    freq_summary(:,4), freq_summary(:,5), freq_summary(:,6), ...
    'VariableNames', {'Option','B_occ_MHz','Gt_dBi','Gr_dBi', ...
                      'Mrg0_dB','Mrg15_dB','Mrg50_dB'});

T_ap = table(cellfun(@(s) s.name, P.aperture_options', 'UniformOutput', false), ...
    ap_summary(:,1), ap_summary(:,2), ap_summary(:,3), ap_summary(:,4), ...
    'VariableNames', {'Option','P_payload_DC_W','Mrg0_dB','Mrg15_dB','Mrg50_dB'});

xlsx_path = fullfile(P.out_dir, 'summary_tables.xlsx');
try
    writetable(T_geom, xlsx_path, 'Sheet', 'Geometry');
    writetable(T_pos,  xlsx_path, 'Sheet', 'Alt_Positions');
    writetable(T_freq, xlsx_path, 'Sheet', 'Alt_Freq_Mod');
    writetable(T_ap,   xlsx_path, 'Sheet', 'Alt_Power_Aperture');
    fprintf('Exported Excel workbook: %s\n', xlsx_path);
catch ME
    warning('Excel export failed (%s). Falling back to CSV files.', ME.message);
    writetable(T_geom, fullfile(P.out_dir, 'geometry_table.csv'));
    writetable(T_pos,  fullfile(P.out_dir, 'alt_positions.csv'));
    writetable(T_freq, fullfile(P.out_dir, 'alt_freq_mod.csv'));
    writetable(T_ap,   fullfile(P.out_dir, 'alt_power_aperture.csv'));
end

%% ========================================================================
%% GENERATE 7 PUBLICATION-READY FIGURES (300 DPI, Base MATLAB Only)
%% ========================================================================
c_teal   = [0.00, 0.45, 0.48];
c_dark   = [0.10, 0.16, 0.22];
c_orange = [0.85, 0.35, 0.10];
c_blue   = [0.12, 0.42, 0.72];
c_purple = [0.48, 0.25, 0.62];
c_green  = [0.18, 0.58, 0.30];
c_gray   = [0.45, 0.48, 0.52];

% --- FIGURE 1: Mugla 2D Operating Area & 3D Geometry Sketch ---
f1 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1200 520]);
force_light_theme(f1);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

nexttile; hold on; grid on; box on;
% Station-keeping circle around P1
ang = linspace(0, 2*pi, 180);
plot(P.haps_positions(1).pos_km(1) + P.R_haps_km*cos(ang), ...
     P.haps_positions(1).pos_km(2) + P.R_haps_km*sin(ang), ...
     '--', 'Color', c_teal, 'LineWidth', 1.5, ...
     'DisplayName', sprintf('%s SK Cylinder (R=%.3g km)', P.haps_positions(1).id, P.R_haps_km));
% Links from P1 to UAVs & GS
for iu = 1:n_uav
    plot([P.haps_positions(1).pos_km(1), P.uav_pos_km(iu,1)], ...
         [P.haps_positions(1).pos_km(2), P.uav_pos_km(iu,2)], ...
         '-', 'Color', [0.0 0.45 0.48 0.55], 'LineWidth', 1.3, 'HandleVisibility', 'off');
end
plot([P.haps_positions(1).pos_km(1), P.gs_pos_km(1)], ...
     [P.haps_positions(1).pos_km(2), P.gs_pos_km(2)], ...
     '-', 'Color', c_orange, 'LineWidth', 2.2, ...
     'DisplayName', sprintf('Feeder Link (%s\\rightarrowGS)', P.haps_positions(1).id));
% Markers
scatter(P.uav_pos_km(:,1), P.uav_pos_km(:,2), 95, c_blue, 'filled', 'MarkerEdgeColor', c_dark, ...
        'DisplayName', sprintf('UAVs (h=%.3g km)', P.h_uav_km));
plot(P.gs_pos_km(1), P.gs_pos_km(2), 's', 'MarkerSize', 12, 'MarkerFaceColor', c_orange, ...
     'MarkerEdgeColor', c_dark, 'DisplayName', sprintf('Mugla GS (%.2f km)', P.h_gs_km));
pos_markers = {'^', 'd', 'v'};
pos_cols = {c_teal, c_purple, c_green};
for ip = 1:n_pos
    plot(P.haps_positions(ip).pos_km(1), P.haps_positions(ip).pos_km(2), pos_markers{ip}, ...
         'MarkerSize', 11, 'MarkerFaceColor', pos_cols{ip}, 'MarkerEdgeColor', c_dark, ...
         'DisplayName', sprintf('%s [%.4g, %.4g]', P.haps_positions(ip).id, ...
         P.haps_positions(ip).pos_km(1), P.haps_positions(ip).pos_km(2)));
end
% Labels offset cleanly so nothing overlaps the legend
text(P.gs_pos_km(1)+2.2, P.gs_pos_km(2)+2.5, 'Mugla GS', 'FontSize', 9, 'FontWeight', 'bold', 'Color', c_dark);
offsets = [2.2, 1.8; -18.5, 2.2; -20.5, -3.8; -8.0, -5.2];
short_u = {'UAV 1 (Ula)', 'UAV 2 (Gokova)', 'UAV 3 (Marmaris)', 'UAV 4 (Koycegiz)'};
for iu = 1:n_uav
    text(P.uav_pos_km(iu,1)+offsets(iu,1), P.uav_pos_km(iu,2)+offsets(iu,2), ...
         short_u{iu}, 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', c_dark);
end
xlabel('East Distance from Mugla GS (km)');
ylabel('North Distance from Mugla GS (km)');
title('Mugla Operating Area & Candidate HAPS Positions');
all_xy = [P.gs_pos_km; P.uav_pos_km; vertcat(P.haps_positions.pos_km)];
xlim([min(-38, min(all_xy(:,1))-12), max(44, max(all_xy(:,1))+12)]);
ylim([min(-56, min(all_xy(:,2))-10), max(16, max(all_xy(:,2))+10)]);
axis equal;
legend('Location', 'northeast', 'FontSize', 7.8);

nexttile; hold on; grid on; box on;
% Vertical cross-section dynamically anchored to P1->GS and P1->UAV4 horizontal distances
x_gs_p1 = geom_gs{1}.x_km;
x_u4_p1 = x_gs_p1 + geom_uav{1,4}.x_km;
x_pad   = max(4, 0.08 * max(x_u4_p1, 10));
x_left  = -x_pad;
x_right = x_u4_p1 + x_pad;
y_top   = max(24.5, max(P.A_max_km, P.H_haps_km) + 4.0);
patch([x_left x_right x_right x_left], [0 0 P.h_rain_km P.h_rain_km], [0.68 0.85 0.98], ...
      'FaceAlpha', 0.55, 'EdgeColor', c_blue, 'LineStyle', '--', 'LineWidth', 1.2, ...
      'DisplayName', sprintf('Rain Layer (h_r = %.3g km)', P.h_rain_km));
plot([x_left x_right], [P.A_min_km P.A_min_km], ':', 'Color', c_teal, 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot([x_left x_right], [P.A_max_km P.A_max_km], ':', 'Color', c_teal, 'LineWidth', 1.2, ...
     'DisplayName', sprintf('HAPS Alt Bounds (%.3g-%.3g km)', P.A_min_km, P.A_max_km));
plot([0, x_gs_p1], [P.h_gs_km, P.H_haps_km], '-', 'Color', c_orange, 'LineWidth', 2.2, ...
     'DisplayName', sprintf('%s\\rightarrowGS (Full Rain Path)', P.haps_positions(1).id));
plot([x_u4_p1, x_gs_p1], [P.h_uav_km, P.H_haps_km], '-', 'Color', c_blue, 'LineWidth', 2.2, ...
     'DisplayName', sprintf('UAV 4\\rightarrow%s (Partial Rain)', P.haps_positions(1).id));
plot(0, P.h_gs_km, 's', 'MarkerSize', 10, 'MarkerFaceColor', c_orange, 'MarkerEdgeColor', c_dark, 'HandleVisibility', 'off');
plot(x_gs_p1, P.H_haps_km, '^', 'MarkerSize', 12, 'MarkerFaceColor', c_teal, 'MarkerEdgeColor', c_dark, 'HandleVisibility', 'off');
plot(x_u4_p1, P.h_uav_km, 'o', 'MarkerSize', 9, 'MarkerFaceColor', c_blue, 'MarkerEdgeColor', c_dark, 'HandleVisibility', 'off');
text(0.04*x_right, P.h_gs_km + 0.85, sprintf('GS\n%.2f km', P.h_gs_km), 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', c_dark);
text(x_gs_p1 + 0.045*x_right, P.H_haps_km + 1.8, sprintf('HAPS %s (%.3g km)', P.haps_positions(1).id, P.H_haps_km), ...
     'FontSize', 9, 'HorizontalAlignment', 'left', 'FontWeight', 'bold', 'Color', c_teal);
text(x_u4_p1 - 0.04*x_right, max(1.0, P.h_uav_km - 1.0), sprintf('UAV 4\n%.3g km', P.h_uav_km), ...
     'FontSize', 8.5, 'HorizontalAlignment', 'right', 'FontWeight', 'bold', 'Color', c_dark);
xlabel('Illustrative Horizontal Distance along Link Plane (km)');
ylabel('Altitude (km MSL)');
title('Vertical Cross-Section: Altitude & Rain-Layer Interception');
xlim([x_left x_right]); ylim([0 y_top]);
legend('Location', 'northwest', 'FontSize', 8);

save_fig(f1, fullfile(P.fig_dir, 'fig1_scenario_geometry_mugla.png'));

% --- FIGURE 2: HAPS DC Payload Power Budget & Airship Wind-Speed Penalty ---
f2 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1200 490]);
force_light_theme(f2);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

nexttile; hold on; grid on; box on;
ap_stack = zeros(n_ap, 6);
for ia = 1:n_ap
    pw = pwr_ap{ia};
    ap_stack(ia,:) = [pw.P_PA_dc_W, pw.P_rx_fe_W, pw.P_bb_mux_W, ...
                      pw.P_gimbal_W, pw.P_thermal_W, pw.P_dcdc_loss_W];
end
b = bar(1:n_ap, ap_stack, 'stacked', 'BarWidth', 0.55);
cols_stack = [c_orange; c_blue; c_teal; c_purple; c_green; c_gray];
for k = 1:6, b(k).FaceColor = cols_stack(k,:); end
yline(P.platforms(1).P_payload_avail_W, '--', sprintf('Zephyr-class (%.0f W)', P.platforms(1).P_payload_avail_W), ...
      'Color', c_dark, 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'right', 'FontSize', 8);
yline(P.platforms(4).P_payload_avail_W, ':',  sprintf('Loon-class (%.0f W)', P.platforms(4).P_payload_avail_W), ...
      'Color', c_purple, 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'right', 'FontSize', 8);
yline(P.platforms(2).P_payload_avail_W, '-.', sprintf('Sunglider-class (%.0f W)', P.platforms(2).P_payload_avail_W), ...
      'Color', c_green, 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'right', 'FontSize', 8);
for ia = 1:n_ap
    tot_w = sum(ap_stack(ia,:));
    text(ia, tot_w + 8, sprintf('%.1f W', tot_w), 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 9, 'Color', c_dark);
end
ap_xlabels = { ...
    sprintf('%s: Balanced\\newline(%.2f W)', P.aperture_options{1}.id, P.aperture_options{1}.Pt_W), ...
    sprintf('%s: High Pwr\\newline(%.2f W)', P.aperture_options{2}.id, P.aperture_options{2}.Pt_W), ...
    sprintf('%s: Low Pwr\\newline(%.2f W)',  P.aperture_options{3}.id, P.aperture_options{3}.Pt_W)};
xticks(1:n_ap);
xticklabels(ap_xlabels);
ax = gca; ax.TickLabelInterpreter = 'tex';
ylabel('HAPS Payload DC Bus Power (W)');
title('HAPS Comm Payload DC Power vs. Platform Limits');
ylim([0, max(345, max(sum(ap_stack,2))*1.18)]);
legend({'PA DC', 'Rx Front-End', 'Baseband/Mux', 'Gimbal/Point', 'Thermal', 'DC-DC Loss'}, ...
       'Location', 'northwest', 'FontSize', 7.8, 'NumColumns', 2);

nexttile; hold on; grid on; box on;
pw_a1 = pwr_ap{1};
P_air_ref_kW = P.platforms(3).P_flight_ref_10ms_W / 1000;
plot(pw_a1.wind_ms, pw_a1.P_airship_wind_W/1000, '-', 'Color', c_orange, 'LineWidth', 2.4, ...
     'DisplayName', 'Airship Propulsive Power (P \propto v^3)');
v_marks = [10, 15, 20];
p_marks = P_air_ref_kW * ((v_marks / 10.0) .^ 3);
plot(v_marks, p_marks, 'o', 'MarkerSize', 7, 'MarkerFaceColor', c_orange, ...
     'MarkerEdgeColor', c_dark, 'HandleVisibility', 'off');
y_max_w = max(25, max(pw_a1.P_airship_wind_W/1000) * 1.08);
text(10, p_marks(1) + 0.044*y_max_w, sprintf('%.1f kW', p_marks(1)), 'FontSize', 8.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Color', c_dark);
text(14.5, p_marks(2) + 0.061*y_max_w, sprintf('%.1f kW (%.1f\\times)', p_marks(2), (15/10)^3), 'FontSize', 8.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Color', c_dark);
text(18.8, p_marks(3) + 0.068*y_max_w, sprintf('%.1f kW (%.1f\\times)', p_marks(3), (20/10)^3), 'FontSize', 8.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Color', c_dark);
xlabel('Stratospheric Wind Speed (m/s)');
ylabel('Station-Keeping Power (kW)');
title('Airship Wind Penalty (Idealized Drag \propto v^2, Power \propto v^3)');
xlim([min(pw_a1.wind_ms) max(pw_a1.wind_ms)]); ylim([0 y_max_w]);
legend('Location', 'northwest', 'FontSize', 8.5);

save_fig(f2, fullfile(P.fig_dir, 'fig2_haps_power_and_wind.png'));

% --- FIGURE 3: FDMA vs TDMA Trade-Off & Channel Allocation ---
f3 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1150 450]);
force_light_theme(f3);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

nexttile; hold on; grid on; box on;
ch_bw_MHz  = P.access.fdma_chan_bw_Hz / 1e6;
tot_bw_MHz = Btot_fdma_Hz / 1e6;
f_start    = P.access.f_GHz * 1e3 - tot_bw_MHz / 2; % Centered on P.access.f_GHz [MHz]
for iu = 1:n_uav
    fc = f_start + (iu - 0.5) * ch_bw_MHz;
    bw_occ = Bocc_fdma_Hz / 1e6;
    patch([fc-bw_occ/2, fc+bw_occ/2, fc+bw_occ/2, fc-bw_occ/2], [0 0 1 1], ...
          c_teal, 'FaceAlpha', 0.85, 'EdgeColor', c_dark, 'LineWidth', 1.2);
    text(fc, 0.5, sprintf('UAV %d\n%.2f MHz', iu, bw_occ), 'HorizontalAlignment', 'center', ...
         'Color', 'w', 'FontWeight', 'bold', 'FontSize', 8.5);
    text(fc, 1.07, sprintf('%.1f MHz', fc), 'HorizontalAlignment', 'center', 'FontSize', 8, 'FontWeight', 'bold', 'Color', c_dark);
end
xlabel('Frequency (MHz) — WRC-23 HIBS Band (2500-2690 MHz)');
ylabel('Normalized PSD');
title(sprintf('Selected FDMA Channel Plan (%d \\times %.1f MHz = %.1f MHz Total)', n_uav, ch_bw_MHz, tot_bw_MHz));
xlim([f_start - 0.6*ch_bw_MHz, f_start + tot_bw_MHz + 0.6*ch_bw_MHz]); ylim([0 1.28]); yticks([0 1]);

nexttile; hold on; grid on; box on;
cats = categorical({'Total RF BW [MHz]', 'Peak UAV Tx [W]'});
cats = reordercats(cats, {'Total RF BW [MHz]', 'Peak UAV Tx [W]'});
vals = [Btot_fdma_Hz/1e6, Bocc_tdma_Hz/1e6; P.access.Pt_W, Pt_tdma_W];
bg = bar(cats, vals, 'grouped');
bg(1).FaceColor = c_teal;
bg(2).FaceColor = c_orange;
y_max_f3 = max(26, max(vals(:)) * 1.3);
for i = 1:2
    text(i - 0.14, vals(i,1) + 0.027*y_max_f3, sprintf('%.1f', vals(i,1)), 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 9, 'Color', c_dark);
    text(i + 0.14, vals(i,2) + 0.027*y_max_f3, sprintf('%.1f', vals(i,2)), 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 9, 'Color', c_dark);
end
ylabel('Value (MHz or W)');
title('FDMA vs. TDMA Resource & Peak-Power Comparison');
ylim([0 y_max_f3]);
legend({'FDMA (Selected)', ...
        sprintf('TDMA (%.0f%% Overhead, +%.1f dB Peak)', P.access.tdma_overhead*100, tdma_pwr_pen_dB)}, ...
       'Location', 'northwest', 'FontSize', 8.5);

save_fig(f3, fullfile(P.fig_dir, 'fig3_fdma_vs_tdma_and_spectrum.png'));

% --- FIGURE 4: UAV Position Sweep (Range, Elevation & Margin) ---
f4 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1150 450]);
force_light_theme(f4);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

nexttile; hold on; grid on; box on;
yyaxis left;
plot(x_sweep, d_sweep, '-', 'Color', c_dark, 'LineWidth', 2.2, 'DisplayName', 'Slant Range d [km]');
ylabel('Slant Range (km)', 'Color', c_dark);
set(gca, 'YColor', c_dark);
ylim([max(0, min(d_sweep)-3), max(80, max(d_sweep)*1.1)]);
yyaxis right;
plot(x_sweep, el_sweep, '--', 'Color', c_orange, 'LineWidth', 2.2, 'DisplayName', 'Elevation Angle \theta [deg]');
ylabel('Elevation Angle (deg)', 'Color', c_orange);
set(gca, 'YColor', c_orange);
ylim([0 95]);
for iu = 1:n_uav
    xline(geom_uav{1,iu}.x_km, ':', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.0, 'HandleVisibility', 'off');
end
xlabel('UAV Horizontal Distance from HAPS Nadir (km)');
title(sprintf('UAV\\rightarrowHAPS Geometry Sweep (H=%.3g km, h_{UAV}=%.3g km)', P.H_haps_km, P.h_uav_km));
legend('Location', 'north', 'FontSize', 8.5);

nexttile; hold on; grid on; box on;
plot(x_sweep, mrg_uav_clr, '-', 'Color', c_teal, 'LineWidth', 2.4, 'DisplayName', 'Clear Sky (0 mm/h)');
plot(x_sweep, mrg_uav_r50, '--', 'Color', c_blue, 'LineWidth', 1.8, 'DisplayName', 'Heavy Storm (50 mm/h)');
yline(0, 'r:', 'LineWidth', 1.5, 'DisplayName', '0 dB Threshold');
for iu = 1:n_uav
    lb_u = calc_link_budget(P.access, geom_uav{1,iu}, 0, P);
    plot(geom_uav{1,iu}.x_km, lb_u.Margin_dB, 'o', 'MarkerSize', 7.5, 'MarkerFaceColor', c_orange, ...
         'MarkerEdgeColor', c_dark, 'HandleVisibility', 'off');
    text(geom_uav{1,iu}.x_km, lb_u.Margin_dB - 1.5, sprintf('U%d', iu), ...
         'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', c_dark);
end
xlabel('UAV Horizontal Distance from HAPS Nadir (km)');
ylabel('Link Margin above Req. E_b/N_0 (dB)');
title(sprintf('UAV\\rightarrowHAPS Margin (%.2f GHz, cos^%.0f\\zeta Patch)', P.access.f_GHz, P.access.patch_q));
xlim([min(x_sweep) max(x_sweep)]); ylim([min(-6, min(mrg_uav_r50)-2), max(24, max(mrg_uav_clr)+3)]);
legend('Location', 'southwest', 'FontSize', 8.5);

save_fig(f4, fullfile(P.fig_dir, 'fig4_uav_position_sweep.png'));

% --- FIGURE 5: Rainfall Impact on Feeder Options (P.618 vs Uniform Layer) ---
f5 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1150 470]);
force_light_theme(f5);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

nexttile; hold on; grid on; box on;
f_cols = [c_teal; c_blue; c_orange; c_green];
f_ls   = {'-', '-.', '-', '--'};
for io = 1:numel(P.feeder_options)
    plot(R_sw, mrg_f_p618(io,:), f_ls{io}, 'Color', f_cols(io,:), 'LineWidth', 2.2, ...
         'DisplayName', P.feeder_options{io}.name);
end
plot(R_sw, mrg_f1_unif, ':', 'Color', c_dark, 'LineWidth', 2.1, ...
     'DisplayName', sprintf('%s: %.2f GHz %s (Uniform Layer)', P.feeder_options{1}.id, ...
     P.feeder_options{1}.f_GHz, mod_str(P.feeder_options{1}.M)));
yline(0, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Link Failure (0 dB)');
xlabel('Rainfall Rate R (mm/h)');
ylabel('HAPS\rightarrowGS Link Margin (dB)');
title(sprintf('Feeder Margin vs. Rain Rate (%s, P.618-approx. vs. Uniform)', P.haps_positions(1).id));
xlim([min(R_sw) max(R_sw)]); ylim([min(-20, min(mrg_f1_unif)-4), max(45, max(mrg_f_p618(:))+5)]);
legend('Location', 'southwest', 'FontSize', 7.5);

nexttile; hold on; grid on; box on;
A_p618_curve = zeros(size(R_sw));
A_unif_curve = zeros(size(R_sw));
Ta_curve     = zeros(size(R_sw));
for ir = 1:numel(R_sw)
    lb = calc_link_budget(P.feeder_options{1}, geom_gs{1}, R_sw(ir), P);
    A_p618_curve(ir) = lb.A_rain_p618_dB;
    A_unif_curve(ir) = lb.A_rain_unif_dB;
    Ta_curve(ir)     = lb.Ta_eff_K;
end
yyaxis left;
plot(R_sw, A_p618_curve, '-', 'Color', c_teal, 'LineWidth', 2.2, 'DisplayName', 'A_{rain} P.618-approx. [dB]');
plot(R_sw, A_unif_curve, ':', 'Color', c_dark, 'LineWidth', 2.1, 'DisplayName', 'A_{rain} Uniform [dB]');
ylabel('Rain Attenuation (dB)', 'Color', c_teal);
set(gca, 'YColor', c_teal);
ylim([0 max(55, max(A_unif_curve)*1.12)]);
yyaxis right;
plot(R_sw, Ta_curve, '--', 'Color', c_orange, 'LineWidth', 2.2, 'DisplayName', 'GS Sky Temp T_a [K]');
ylabel('Effective Antenna Temp T_a (K)', 'Color', c_orange);
set(gca, 'YColor', c_orange);
ylim([0 300]);
xlabel('Rainfall Rate R (mm/h)');
title(sprintf('%s (%.2f GHz): Attenuation & Sky-Noise Rise (%s)', ...
      P.feeder_options{1}.id, P.feeder_options{1}.f_GHz, P.haps_positions(1).id));
xlim([min(R_sw) max(R_sw)]);
legend('Location', 'northwest', 'FontSize', 8);

save_fig(f5, fullfile(P.fig_dir, 'fig5_rain_impact_comparison.png'));

% --- FIGURE 6: All Alternative Design Comparisons Matrix ---
f6 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1280 460]);
force_light_theme(f6);
tiledlayout(1, 3, 'Padding', 'compact', 'TileSpacing', 'compact');

% Panel A: HAPS Positions (P1 vs P2 vs P3)
nexttile; hold on; grid on; box on;
bar_pos = [pos_summary(:,2), pos_summary(:,4), pos_summary(:,5), pos_summary(:,6)];
bp = bar(1:n_pos, bar_pos, 'grouped');
bp(1).FaceColor = c_blue;
bp(2).FaceColor = c_teal;
bp(3).FaceColor = c_green;
bp(4).FaceColor = c_orange;
yline(0, 'r--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
pos_xlabels = cell(1, n_pos);
for ip = 1:n_pos
    pos_xlabels{ip} = sprintf('%s\\newline[%.4g,%.4g]', P.haps_positions(ip).id, ...
                              P.haps_positions(ip).pos_km(1), P.haps_positions(ip).pos_km(2));
end
xticks(1:n_pos);
xticklabels(pos_xlabels);
ax = gca; ax.TickLabelInterpreter = 'tex';
ylabel('Link Margin (dB)');
title('A. HAPS Position Comparison');
legend({'UAV4 (Clr)', 'GS (Clr)', 'GS (15 mm/h)', 'GS (50 mm/h)'}, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', 7.8);

% Panel B: Frequency & Modulation (F1..F4)
nexttile; hold on; grid on; box on;
n_fo = numel(P.feeder_options);
bar_freq = freq_summary(:, 4:6);
bf = bar(1:n_fo, bar_freq, 'grouped');
bf(1).FaceColor = c_teal;
bf(2).FaceColor = c_green;
bf(3).FaceColor = c_orange;
yline(0, 'r--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
freq_xlabels = cell(1, n_fo);
for io = 1:n_fo
    fo = P.feeder_options{io};
    freq_xlabels{io} = sprintf('%s\\newline%.4gG %s', fo.id, fo.f_GHz, mod_str(fo.M));
end
xticks(1:n_fo);
xticklabels(freq_xlabels);
ax = gca; ax.TickLabelInterpreter = 'tex';
ylabel('Feeder Margin (dB)');
title('B. Frequency & Modulation Options');
legend({'Clear (0)', 'Mod (15 mm/h)', 'Storm (50 mm/h)'}, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', 7.8);

% Panel C: Power & Aperture (A1..A3)
nexttile; hold on; grid on; box on;
bar_ap = ap_summary(:, 2:4);
ba = bar(1:n_ap, bar_ap, 'grouped');
ba(1).FaceColor = c_teal;
ba(2).FaceColor = c_green;
ba(3).FaceColor = c_orange;
yline(0, 'r--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xticks(1:n_ap);
xticklabels({sprintf('%s: Balanced\\newline(%.0f W DC)', P.aperture_options{1}.id, ap_summary(1,1)), ...
             sprintf('%s: Hi-Pwr\\newline(%.0f W DC)',   P.aperture_options{2}.id, ap_summary(2,1)), ...
             sprintf('%s: Big GS\\newline(%.0f W DC)',   P.aperture_options{3}.id, ap_summary(3,1))});
ax = gca; ax.TickLabelInterpreter = 'tex';
ylabel('Feeder Margin (dB)');
title('C. Power vs. Dish Aperture Options');
legend({'Clear (0)', 'Mod (15 mm/h)', 'Storm (50 mm/h)'}, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', 7.8);

save_fig(f6, fullfile(P.fig_dir, 'fig6_alternative_designs_matrix.png'));

% --- FIGURE 7: Coverage Boundaries (Geometric vs Link-Budget Limited) ---
f7 = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 1200 540]);
force_light_theme(f7);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

% Left: UAV Access Elevation Footprint & Margin Contour
nexttile; hold on; grid on; box on;
contourf(EE, NN, MRG_uav_grid, 0:2:22, 'LineStyle', 'none');
colormap(gca, parula);
cb = colorbar; cb.Label.String = 'UAV\rightarrowHAPS Margin (dB)';
cb.Color = c_dark;
el_styles = {'k--', 'w--', 'r:'};
el_colors = {'k', 'w', 'r'};
el_lws    = [1.8, 1.6, 1.7];
for ith = 1:numel(P.el_thresholds)
    th_val = P.el_thresholds(ith);
    s_idx  = mod(ith - 1, numel(el_styles)) + 1;
    [ct, ht] = contour(EE, NN, EL_uav_grid, [th_val th_val], el_styles{s_idx}, 'LineWidth', el_lws(s_idx));
    clabel(ct, ht, 'FontSize', 8.5, 'Color', el_colors{s_idx}, 'LabelSpacing', 320);
end
scatter(P.uav_pos_km(:,1), P.uav_pos_km(:,2), 70, 'w', 'filled', 'MarkerEdgeColor', 'k');
plot(p1_xy(1), p1_xy(2), '^', 'MarkerSize', 11, 'MarkerFaceColor', c_orange, 'MarkerEdgeColor', 'k');
plot(P.gs_pos_km(1), P.gs_pos_km(2), 's', 'MarkerSize', 9, 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'k');
xlabel('East Distance from Mugla GS (km)');
ylabel('North Distance from Mugla GS (km)');
title('UAV Access Coverage: Margin (cos^2\zeta Patch) vs. \theta_{min}');
axis equal;
xlim([min(P.cov_east_km) max(P.cov_east_km)]);
ylim([min(P.cov_north_km) max(P.cov_north_km)]);

% Right: Feeder Geometric Footprint vs Usable Rain-Limited Service Boundary
nexttile; hold on; grid on; box on;
gs_el_styles = {'k--', 'b--', 'c:'};
gs_el_lws    = [1.8, 1.6, 1.7];
for ith = 1:numel(P.el_thresholds)
    th_val = P.el_thresholds(ith);
    s_idx  = mod(ith - 1, numel(gs_el_styles)) + 1;
    contour(EE, NN, EL_gs_grid, [th_val th_val], gs_el_styles{s_idx}, 'LineWidth', gs_el_lws(s_idx), ...
            'DisplayName', sprintf('Geometric \\theta_{min} = %.3g\\circ', th_val));
end
contour(EE, NN, MRG_f1_r30, [0 0], 'Color', c_green,  'LineWidth', 2.4, ...
        'DisplayName', sprintf('%s (%.2f GHz) Usable @ 30 mm/h', P.feeder_options{1}.id, P.feeder_options{1}.f_GHz));
contour(EE, NN, MRG_f1_r50, [0 0], 'Color', c_orange, 'LineWidth', 2.4, ...
        'DisplayName', sprintf('%s (%.2f GHz) Usable @ 50 mm/h', P.feeder_options{1}.id, P.feeder_options{1}.f_GHz));
contour(EE, NN, MRG_f3_r50, [0 0], 'Color', [0.75 0.08 0.08], 'LineWidth', 2.4, 'LineStyle', '-.', ...
        'DisplayName', sprintf('%s (%.2f GHz) Usable @ 50 mm/h', P.feeder_options{3}.id, P.feeder_options{3}.f_GHz));
plot(p1_xy(1), p1_xy(2), '^', 'MarkerSize', 11, 'MarkerFaceColor', c_teal, 'MarkerEdgeColor', 'k', ...
     'DisplayName', sprintf('HAPS %s [%.4g, %.4g]', P.haps_positions(1).id, p1_xy(1), p1_xy(2)));
plot(P.gs_pos_km(1), P.gs_pos_km(2), 's', 'MarkerSize', 10, 'MarkerFaceColor', c_orange, 'MarkerEdgeColor', 'k', ...
     'DisplayName', sprintf('Mugla GS [%.4g, %.4g]', P.gs_pos_km(1), P.gs_pos_km(2)));
xlabel('East Distance from Mugla GS (km)');
ylabel('North Distance from Mugla GS (km)');
title('Feeder Coverage: Geometric vs. Link-Budget Contours');
axis equal;
xlim([min(P.cov_east_km) max(P.cov_east_km)]);
ylim([min(P.cov_north_km) max(P.cov_north_km)]);
legend('Location', 'southoutside', 'NumColumns', 2, 'FontSize', 7.8);

save_fig(f7, fullfile(P.fig_dir, 'fig7_coverage_boundaries.png'));

fprintf('Saved 7 figures to: %s\n', P.fig_dir);
fprintf('Saved report summary to: %s\n', log_path);
close all;

%% ========================================================================
%% PHASE 7: EXPORT STRUCTURED METRICS (metrics.json) & RENDER MARKDOWN DOCS
%% ========================================================================
% Builds a complete snapshot of every scalar value and Markdown table from
% this MATLAB run, saves outputs/metrics.json, and renders README.md and
% docs/*.md from docs/templates/*.tpl (asserting zero unresolved tokens).
M = build_metrics_struct(P, geom_uav, geom_gs, ...
    g_u4_nom, g_u4_far, g_u4_maxd, g_gs_nom, g_gs_far, g_gs_maxd, g_p2_u4_far, ...
    pwr_ap, Rs_fdma_Hz, Bocc_fdma_Hz, Btot_fdma_Hz, ...
    Rs_tdma_Hz, Bocc_tdma_Hz, Pt_tdma_W, tdma_pwr_pen_dB, dt_diff_us, ...
    lb_u4_clr, lb_u4_r50, lb_gs_clr, lb_gs_r15, lb_gs_r50, ...
    lb_u4_sk_clr, lb_p2_u4_sk, lb_gs_sk_clr, lb_gs_sk_r15, lb_gs_sk_r50, ...
    x_sweep, d_sweep, el_sweep, x_uav_max_link_km, x_uav_max_str, patch_hpbw_deg, ...
    tau_min_ms, tau_all_p1, tau_max_ms, ...
    pos_summary, freq_summary, ap_summary, R_sw, mrg_f_p618, mrg_f1_unif);

json_path = fullfile(P.out_dir, 'metrics.json');
try
    json_text = jsonencode(M, 'PrettyPrint', true);
catch
    json_text = jsonencode(M);
end
fid_json = fopen(json_path, 'w', 'n', 'UTF-8');
assert(fid_json > 0, 'Could not open metrics.json for writing.');
fwrite(fid_json, json_text, 'char');
fclose(fid_json);
fprintf('Exported structured metrics: %s\n', json_path);

generate_docs(M);

%% ========================================================================
%% LOCAL HELPER FUNCTIONS
%% ========================================================================
function force_light_theme(fig_handle)
    % MATLAB R2025a+/R2026b defaults to the desktop dark theme; force a crisp
    % white publication theme for exported PNG figures.
    try
        theme(fig_handle, 'light');
    catch
        set(fig_handle, 'Color', 'w');
    end
end

function lbl = mod_str(M)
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

function print_both(fid, varargin)
    % Writes formatted output simultaneously to MATLAB Command Window and log file.
    fprintf(varargin{:});
    fprintf(fid, varargin{:});
end

function print_detailed_lb(prn, lb_a, lb_b, geom)
    % Prints a strict side-by-side line-by-line RF link budget table.
    prn('  %-34s %12s %12s\n', 'Parameter', sprintf('R=%.0f mm/h', lb_a.rain_rate_mmh), ...
        sprintf('R=%.0f mm/h', lb_b.rain_rate_mmh));
    prn('  %-34s %12.2f %12.2f\n', 'Slant Range d [km]',            geom.d_sph_km, geom.d_sph_km);
    prn('  %-34s %12.2f %12.2f\n', 'Elevation Angle [deg]',         geom.el_sph_deg, geom.el_sph_deg);
    prn('  %-34s %12.2f %12.2f\n', 'Tx Power Pt [dBW]',             lb_a.Pt_dBW, lb_b.Pt_dBW);
    prn('  %-34s %12.2f %12.2f\n', 'Tx Feeder Loss L_tx [dB]',      lb_a.L_tx_dB, lb_b.L_tx_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Tx Antenna Gain Gt [dBi]',      lb_a.Gt_dBi, lb_b.Gt_dBi);
    prn('  %-34s %12.2f %12.2f\n', 'EIRP [dBW]',                    lb_a.EIRP_dBW, lb_b.EIRP_dBW);
    prn('  %-34s %12.2f %12.2f\n', 'Free-Space Path Loss [dB]',     lb_a.L_FS_dB, lb_b.L_FS_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Rain Attenuation [dB] (prim)',  lb_a.A_rain_dB, lb_b.A_rain_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Gas + Cloud Loss [dB]',         lb_a.A_gas_dB+lb_a.A_cloud_dB, lb_b.A_gas_dB+lb_b.A_cloud_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Point + Pol + Other [dB]',      lb_a.L_point_dB+lb_a.L_pol_dB+lb_a.L_other_dB, lb_b.L_point_dB+lb_b.L_pol_dB+lb_b.L_other_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Total Path Loss L_path [dB]',   lb_a.L_path_dB, lb_b.L_path_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Rx Antenna Gain Gr [dBi]',      lb_a.Gr_dBi, lb_b.Gr_dBi);
    prn('  %-34s %12.1f %12.1f\n', 'Antenna Noise Temp Ta [K]',     lb_a.Ta_eff_K, lb_b.Ta_eff_K);
    prn('  %-34s %12.1f %12.1f\n', 'System Noise Temp Tsys [K]',    lb_a.T_sys_K, lb_b.T_sys_K);
    prn('  %-34s %12.2f %12.2f\n', 'Rx G/T [dB/K]',                 lb_a.GoT_dB_K, lb_b.GoT_dB_K);
    prn('  %-34s %12.2f %12.2f\n', 'Carrier Power C [dBW]',         lb_a.C_dBW, lb_b.C_dBW);
    prn('  %-34s %12.2f %12.2f\n', 'Noise Power N [dBW] (in Bn)',   lb_a.N_dBW, lb_b.N_dBW);
    prn('  %-34s %12.2f %12.2f\n', 'C/N0 [dB-Hz]',                  lb_a.CN0_dBHz, lb_b.CN0_dBHz);
    prn('  %-34s %12.2f %12.2f\n', 'C/N [dB]',                      lb_a.CN_dB, lb_b.CN_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Available Eb/N0 [dB]',          lb_a.EbN0_avail_dB, lb_b.EbN0_avail_dB);
    prn('  %-34s %12.2f %12.2f\n', 'Required Eb/N0 [dB]',           lb_a.EbN0_req_dB, lb_b.EbN0_req_dB);
    prn('  %-34s %12.2f %12.2f\n', 'LINK MARGIN [dB]',              lb_a.Margin_dB, lb_b.Margin_dB);
end

function save_fig(fig_handle, out_path)
    % Saves a figure cleanly at 300 DPI using exportgraphics (with print fallback).
    try
        exportgraphics(fig_handle, out_path, 'Resolution', 300, 'BackgroundColor', 'white');
    catch
        print(fig_handle, out_path, '-dpng', '-r300');
    end
    close(fig_handle);
end

function M = build_metrics_struct(P, geom_uav, geom_gs, ...
    g_u4_nom, g_u4_far, g_u4_maxd, g_gs_nom, g_gs_far, g_gs_maxd, g_p2_u4_far, ...
    pwr_ap, Rs_fdma_Hz, Bocc_fdma_Hz, Btot_fdma_Hz, ...
    Rs_tdma_Hz, Bocc_tdma_Hz, Pt_tdma_W, tdma_pwr_pen_dB, dt_diff_us, ...
    lb_u4_clr, lb_u4_r50, lb_gs_clr, lb_gs_r15, lb_gs_r50, ...
    lb_u4_sk_clr, lb_p2_u4_sk, lb_gs_sk_clr, lb_gs_sk_r15, lb_gs_sk_r50, ...
    x_sweep, d_sweep, el_sweep, x_uav_max_link_km, x_uav_max_str, patch_hpbw_deg, ...
    tau_min_ms, tau_all_p1, tau_max_ms, ...
    pos_summary, freq_summary, ap_summary, R_sw, mrg_f_p618, mrg_f1_unif)
    % Packages all computed scalars and formatted Markdown tables into struct M
    % for export to outputs/metrics.json and rendering via generate_docs.m.

    nl = sprintf('\n');
    n_uav = P.num_uavs;
    n_pos = numel(P.haps_positions);
    n_ap  = numel(P.aperture_options);
    n_fo  = numel(P.feeder_options);
    fmt_xy = @(xy) sprintf('[%.4g, %.4g]', xy(1), xy(2));
    fmt_signed = @(v) sprintf('%+.2f', v);

    % Helper: max tolerable rain rate string
    max_r_str = @(curve) local_max_rain_str(R_sw, curve);

    % Exact geometric centers of the UAV constellation
    uav_centroid = mean(P.uav_pos_km, 1);
    five_node_centroid = mean([P.gs_pos_km; P.uav_pos_km], 1);
    minimax_xy = fminsearch(@(pt) max(hypot(P.uav_pos_km(:,1) - pt(1), ...
                                            P.uav_pos_km(:,2) - pt(2))), ...
                            uav_centroid, optimset('TolX', 1e-6, 'TolFun', 1e-6));

    %% --- 1. Service, Constants & Coordinates ---
    M.RE_KM             = sprintf('%.1f', P.Re_km);
    M.NUM_UAVS          = sprintf('%d', n_uav);
    M.RB_NET_UAV_MBPS   = sprintf('%.2f', P.Rb_net_per_uav / 1e6);
    M.RB_AGG_NET_MBPS   = sprintf('%.2f', P.Rb_agg_net / 1e6);
    M.OVERHEAD_PCT      = sprintf('%.0f', P.framing_overhead * 100);
    M.OVERHEAD_MULT     = sprintf('%.2f', 1 + P.framing_overhead);
    M.RB_INFO_UAV_MBPS  = sprintf('%.2f', P.Rb_info_per_uav / 1e6);
    M.RB_AGG_INFO_MBPS  = sprintf('%.2f', P.Rb_agg_info / 1e6);

    M.GS_XY             = fmt_xy(P.gs_pos_km);
    M.GS_LAT_DEG        = sprintf('%.4f', P.gs_lat_deg);
    M.GS_LON_DEG        = sprintf('%.4f', P.gs_lon_deg);
    M.H_GS_KM           = sprintf('%.3f', P.h_gs_km);
    M.H_UAV_KM          = sprintf('%.3f', P.h_uav_km);
    M.H_HAPS_KM         = sprintf('%.1f', P.H_haps_km);
    M.R_HAPS_KM         = sprintf('%.1f', P.R_haps_km);
    M.A_MIN_KM          = sprintf('%.1f', P.A_min_km);
    M.A_MAX_KM          = sprintf('%.1f', P.A_max_km);
    M.H_RAIN_KM         = sprintf('%.1f', P.h_rain_km);
    M.DH_RAIN_UAV_KM    = sprintf('%.1f', max(0, P.h_rain_km - P.h_uav_km));
    M.DH_RAIN_GS_KM     = sprintf('%.2f', max(0, P.h_rain_km - P.h_gs_km));

    % UAV coordinate bullet list
    u_lines = cell(1, n_uav);
    for iu = 1:n_uav
        u_lines{iu} = sprintf('  * %s: `[%+.4g, %+.4g]` km', ...
            P.uav_names{iu}, P.uav_pos_km(iu,1), P.uav_pos_km(iu,2));
    end
    M.UAV_COORDS_BULLETS = strjoin(u_lines, nl);

    M.P1_ID = P.haps_positions(1).id; M.P1_XY = fmt_xy(P.haps_positions(1).pos_km);
    M.P2_ID = P.haps_positions(2).id; M.P2_XY = fmt_xy(P.haps_positions(2).pos_km);
    M.P3_ID = P.haps_positions(3).id; M.P3_XY = fmt_xy(P.haps_positions(3).pos_km);

    M.UAV_CENTROID_XY       = fmt_xy(uav_centroid);
    M.UAV_CENTROID_GS_KM    = sprintf('%.2f', norm(uav_centroid - P.gs_pos_km));
    M.FIVE_NODE_CENTROID_XY = fmt_xy(five_node_centroid);
    M.UAV_MINIMAX_XY        = fmt_xy(minimax_xy);
    M.UAV_MINIMAX_GS_KM     = sprintf('%.2f', norm(minimax_xy - P.gs_pos_km));

    %% --- 2. Geometry & Station-Keeping Scalars ---
    all_err = []; all_el = []; gs_lrains = [];
    for ip = 1:n_pos
        for iu = 1:n_uav
            all_err(end+1) = abs(geom_uav{ip,iu}.flat_err_pct); %#ok<AGROW>
            all_el(end+1)  = geom_uav{ip,iu}.el_sph_deg;        %#ok<AGROW>
        end
        all_err(end+1)   = abs(geom_gs{ip}.flat_err_pct); %#ok<AGROW>
        all_el(end+1)    = geom_gs{ip}.el_sph_deg;        %#ok<AGROW>
        gs_lrains(end+1) = geom_gs{ip}.L_rain_km;         %#ok<AGROW>
    end
    p1_uav_lrains = cellfun(@(g) g.L_rain_km, geom_uav(1,:));
    p1_uav_els    = cellfun(@(g) g.el_sph_deg, geom_uav(1,:));

    M.MAX_FLAT_ERR_ABS_PCT = sprintf('%.3f', max(all_err));
    M.MIN_EL_ALL_DEG       = sprintf('%.1f', min(all_el));
    M.P1_UAV_EL_MIN_DEG    = sprintf('%.1f', min(p1_uav_els));
    M.P1_UAV_LRAIN_MIN_KM  = sprintf('%.2f', min(p1_uav_lrains));
    M.P1_UAV_LRAIN_MAX_KM  = sprintf('%.2f', max(p1_uav_lrains));
    M.GS_LRAIN_MIN_KM      = sprintf('%.2f', min(gs_lrains));
    M.GS_LRAIN_MAX_KM      = sprintf('%.2f', max(gs_lrains));

    M.P1_UAV4_D_FLAT_KM    = sprintf('%.2f', g_u4_nom.d_flat_km);
    M.P1_UAV4_D_SPH_KM     = sprintf('%.2f', g_u4_nom.d_sph_km);
    M.P1_UAV4_FLAT_ERR_PCT = sprintf('%.3f', g_u4_nom.flat_err_pct);
    M.P1_UAV4_EL_DEG       = sprintf('%.2f', g_u4_nom.el_sph_deg);
    M.P1_UAV4_ZEN_DEG      = sprintf('%.2f', g_u4_nom.zen_sph_deg);
    M.P1_UAV4_LRAIN_KM     = sprintf('%.2f', g_u4_nom.L_rain_km);
    M.P1_UAV4_TAU_MS       = sprintf('%.4f', g_u4_nom.delay_ms);

    M.P2_UAV4_FLAT_ERR_PCT = sprintf('%.3f', geom_uav{2,4}.flat_err_pct);
    M.P2_UAV4_MRG_DB       = sprintf('%.2f', pos_summary(2,2));
    M.P2_GS_EL_DEG         = sprintf('%.2f', pos_summary(2,3));
    M.P2_GS_MRG50_DB       = sprintf('%.2f', pos_summary(2,6));
    M.P3_GS_MRG50_DB       = sprintf('%.2f', pos_summary(3,6));

    M.P1_GS_X_KM           = sprintf('%.1f', g_gs_nom.x_km);
    M.P1_GS_D_SPH_KM       = sprintf('%.2f', g_gs_nom.d_sph_km);
    M.P1_GS_EL_DEG         = sprintf('%.2f', g_gs_nom.el_sph_deg);
    M.P1_GS_LRAIN_KM       = sprintf('%.2f', g_gs_nom.L_rain_km);
    M.P1_GS_TAU_MS         = sprintf('%.4f', g_gs_nom.delay_ms);

    M.SK_UAV4_D_MAX_KM     = sprintf('%.2f', g_u4_maxd.d_sph_km);
    M.SK_UAV4_EL_MIN_DEG   = sprintf('%.2f', g_u4_far.el_sph_deg);
    M.SK_UAV4_ZEN_MAX_DEG  = sprintf('%.2f', g_u4_far.zen_sph_deg);
    M.SK_GS_X_MAX_KM       = sprintf('%.1f', g_gs_far.x_km);
    M.SK_GS_D_MAX_KM       = sprintf('%.2f', g_gs_maxd.d_sph_km);
    M.SK_GS_EL_MIN_DEG     = sprintf('%.2f', g_gs_far.el_sph_deg);
    M.P2_UAV4_ZEN_DEG      = sprintf('%.2f', geom_uav{2,4}.zen_sph_deg);
    M.P2_SK_UAV4_EL_MIN_DEG= sprintf('%.2f', g_p2_u4_far.el_sph_deg);
    M.P2_SK_UAV4_ZEN_DEG   = sprintf('%.2f', g_p2_u4_far.zen_sph_deg);
    M.SK_UAV4_MRG_CLR_DB   = sprintf('%.2f', lb_u4_sk_clr.Margin_dB);
    M.SK_UAV4_GT_DBI       = sprintf('%.2f', lb_u4_sk_clr.Gt_dBi);
    M.P2_SK_UAV4_MRG_DB    = sprintf('%.2f', lb_p2_u4_sk.Margin_dB);
    M.SK_GS_MRG_CLR_DB     = sprintf('%.2f', lb_gs_sk_clr.Margin_dB);
    M.SK_GS_MRG_R15_DB     = sprintf('%.2f', lb_gs_sk_r15.Margin_dB);
    M.SK_GS_MRG_R50_DB     = sprintf('%.2f', lb_gs_sk_r50.Margin_dB);
    M.PATCH_Q              = sprintf('%.1f', P.access.patch_q);
    M.PATCH_HPBW_DEG       = sprintf('%.0f', patch_hpbw_deg);
    lb_p2_u4_nom = calc_link_budget(P.access, geom_uav{2,4}, 0, P);
    M.P1_UAV4_GT_DBI       = sprintf('%.2f', lb_u4_clr.Gt_dBi);
    M.P1_UAV4_ROLLOFF_DB   = sprintf('%.2f', lb_u4_clr.Gt_dBi - P.access.Gt_dBi);
    M.P2_UAV4_GT_DBI       = sprintf('%.2f', lb_p2_u4_nom.Gt_dBi);
    M.P2_UAV4_ROLLOFF_DB   = sprintf('%.2f', lb_p2_u4_nom.Gt_dBi - P.access.Gt_dBi);
    M.P1_WEAKEST_MRG_DB    = sprintf('%.2f', min(pos_summary(1,2), pos_summary(1,6)));
    M.P2_WEAKEST_MRG_DB    = sprintf('%.2f', min(pos_summary(2,2), pos_summary(2,6)));
    M.P1_SK_WEAKEST_MRG_DB = sprintf('%.2f', min(lb_u4_sk_clr.Margin_dB, lb_gs_sk_r50.Margin_dB));
    M.P2_SK_WEAKEST_MRG_DB = sprintf('%.2f', lb_p2_u4_sk.Margin_dB);

    %% --- 3. Platform, Payload DC Power & Night-Energy Scalars ---
    pw1 = pwr_ap{1}; pw2 = pwr_ap{2}; pw3 = pwr_ap{3};
    M.A1_ID = P.aperture_options{1}.id; M.A1_PT_W = sprintf('%.2f', pw1.Pt_feeder_W);
    M.A2_ID = P.aperture_options{2}.id; M.A2_PT_W = sprintf('%.2f', pw2.Pt_feeder_W);
    M.A3_ID = P.aperture_options{3}.id; M.A3_PT_W = sprintf('%.2f', pw3.Pt_feeder_W);
    M.A3_DRX_M = sprintf('%.2f', P.aperture_options{3}.D_rx_m);

    M.PA_EFF_PCT      = sprintf('%.0f', P.haps_pwr.pa_eff * 100);
    M.DCDC_EFF_PCT    = sprintf('%.0f', P.haps_pwr.dcdc_eff * 100);
    M.DCDC_FRAC       = sprintf('%.2f', P.haps_pwr.dcdc_eff);
    M.RX_FE_W         = sprintf('%.1f', P.haps_pwr.P_rx_frontend_W);
    M.BB_MUX_W        = sprintf('%.1f', P.haps_pwr.P_baseband_mux_W);
    M.GIMBAL_W        = sprintf('%.1f', P.haps_pwr.P_gimbal_pointing_W);
    M.THERMAL_W       = sprintf('%.1f', P.haps_pwr.P_thermal_ctrl_W);
    M.T_NIGHT_H       = sprintf('%.0f', P.haps_pwr.t_night_h);
    M.DOD_PCT         = sprintf('%.0f', P.haps_pwr.usable_dod * 100);
    M.DOD_FRAC        = sprintf('%.2f', P.haps_pwr.usable_dod);
    M.BATT_WH_KG      = sprintf('%.0f', P.haps_pwr.batt_Wh_per_kg);

    M.A1_PA_DC_W      = sprintf('%.2f', pw1.P_PA_dc_W);
    M.A2_PA_DC_W      = sprintf('%.2f', pw2.P_PA_dc_W);
    M.A1_SUB_W        = sprintf('%.2f', pw1.P_subtotal_W);
    M.A1_BUS_DC_W     = sprintf('%.2f', pw1.P_payload_dc_W);
    M.A2_BUS_DC_W     = sprintf('%.2f', pw2.P_payload_dc_W);
    M.A3_BUS_DC_W     = sprintf('%.2f', pw3.P_payload_dc_W);
    M.A2_MINUS_A1_DC_W = sprintf('%.2f', pw2.P_payload_dc_W - pw1.P_payload_dc_W);
    M.A1_NIGHT_REQ_KWH = sprintf('%.3f', pw1.E_payload_req_kWh);
    M.A1_NIGHT_NOM_KWH = sprintf('%.3f', pw1.E_payload_nom_kWh);
    M.A1_BATT_KG      = sprintf('%.2f', pw1.m_batt_payload_kg);

    M.ZEPHYR_AVAIL_W    = sprintf('%.0f', P.platforms(1).P_payload_avail_W);
    M.SG_AVAIL_W        = sprintf('%.0f', P.platforms(2).P_payload_avail_W);
    M.STRATOBUS_AVAIL_W = sprintf('%.0f', P.platforms(3).P_payload_avail_W);
    M.LOON_AVAIL_W      = sprintf('%.0f', P.platforms(4).P_payload_avail_W);
    M.A1_ZEPHYR_UTIL_PCT = sprintf('%.1f', pw1.plat_util_pct(1));
    M.A2_ZEPHYR_UTIL_PCT = sprintf('%.1f', pw2.plat_util_pct(1));
    M.A1_SG_UTIL_PCT    = sprintf('%.1f', pw1.plat_util_pct(2));
    M.SG_FLIGHT_W       = 'N/A';
    M.SG_TOTAL_W        = 'N/A';
    M.A1_SG_TOTAL_KWH   = 'N/A';
    M.A1_SG_TOTAL_KG    = 'N/A';

    % Non-iso-(EIRP + Gr) net delta & GS dish HPBW (70 * lambda / D)
    l_a1_0 = calc_link_budget(P.aperture_options{1}, geom_gs{1}, 0, P);
    l_a2_0 = calc_link_budget(P.aperture_options{2}, geom_gs{1}, 0, P);
    l_a3_0 = calc_link_budget(P.aperture_options{3}, geom_gs{1}, 0, P);
    M.A2_NET_DELTA_DB = fmt_signed((l_a2_0.EIRP_dBW + l_a2_0.Gr_dBi) - (l_a1_0.EIRP_dBW + l_a1_0.Gr_dBi));
    M.A3_NET_DELTA_DB = fmt_signed((l_a3_0.EIRP_dBW + l_a3_0.Gr_dBi) - (l_a1_0.EIRP_dBW + l_a1_0.Gr_dBi));
    lam_f1_m = P.c / (P.feeder_options{1}.f_GHz * 1e9);
    M.A1_GS_HPBW_DEG = sprintf('%.2f', 70 * lam_f1_m / P.aperture_options{1}.D_rx_m);
    M.A3_GS_HPBW_DEG = sprintf('%.2f', 70 * lam_f1_m / P.aperture_options{3}.D_rx_m);

    p_ref_kw = P.platforms(3).P_flight_ref_10ms_W / 1000;
    M.AIRSHIP_10_KW = sprintf('%.1f', p_ref_kw);
    M.AIRSHIP_15_KW = sprintf('%.1f', p_ref_kw * (15/10)^3);
    M.AIRSHIP_20_KW = sprintf('%.1f', p_ref_kw * (20/10)^3);

    %% --- 4. Transmission, Multiple Access & Feeder Options ---
    F1 = P.feeder_options{1}; F2 = P.feeder_options{2};
    F3 = P.feeder_options{3}; F4 = P.feeder_options{4};
    M.F_ACCESS_GHZ    = sprintf('%.2f', P.access.f_GHz);
    M.ACCESS_MOD      = mod_str(P.access.M);
    M.ACCESS_BPSYM    = sprintf('%d', log2(P.access.M));
    M.ACCESS_RC       = sprintf('%.2f', P.access.Rc);
    M.ACCESS_ALPHA    = sprintf('%.2f', P.access.alpha_rrc);
    M.RRC_MULT        = sprintf('%.2f', 1 + P.access.alpha_rrc);
    M.ACCESS_EBN0_REQ = sprintf('%.1f', P.access.EbN0_req_dB);
    M.PT_UAV_W        = sprintf('%.2f', P.access.Pt_W);
    M.PT_UAV_DBM      = sprintf('%.2f', 10*log10(P.access.Pt_W) + 30);
    M.UAV_GT_DBI      = sprintf('%.1f', P.access.Gt_dBi);

    M.RS_FDMA_MSPS    = sprintf('%.3f', Rs_fdma_Hz / 1e6);
    M.BOCC_FDMA_MHZ   = sprintf('%.3f', Bocc_fdma_Hz / 1e6);
    M.CH_FDMA_MHZ     = sprintf('%.1f', P.access.fdma_chan_bw_Hz / 1e6);
    M.GUARD_FDMA_MHZ  = sprintf('%.3f', (P.access.fdma_chan_bw_Hz - Bocc_fdma_Hz) / 1e6);
    M.BTOT_FDMA_MHZ   = sprintf('%.2f', Btot_fdma_Hz / 1e6);
    M.TDMA_OH_PCT     = sprintf('%.0f', P.access.tdma_overhead * 100);
    M.BOCC_TDMA_MHZ   = sprintf('%.3f', Bocc_tdma_Hz / 1e6);
    M.PT_TDMA_W       = sprintf('%.2f', Pt_tdma_W);
    M.PT_TDMA_DBM     = sprintf('%.2f', 10*log10(Pt_tdma_W) + 30);
    M.TDMA_PEN_DB     = sprintf('%.2f', tdma_pwr_pen_dB);
    M.DT_DIFF_US      = sprintf('%.2f', dt_diff_us);

    lb_f1_0 = calc_link_budget(F1, geom_gs{1}, 0, P);
    lb_f2_0 = calc_link_budget(F2, geom_gs{1}, 0, P);
    M.F1_ID = F1.id; M.F1_GHZ = sprintf('%.2f', F1.f_GHz); M.F1_MOD = mod_str(F1.M);
    M.F1_RS_MSPS = sprintf('%.2f', lb_f1_0.Rs_Hz / 1e6);
    M.F1_BOCC_MHZ = sprintf('%.2f', lb_f1_0.B_occ_Hz / 1e6);
    M.F1_DTX_M = sprintf('%.2f', F1.D_tx_m); M.F1_DRX_M = sprintf('%.2f', F1.D_rx_m);
    M.F1_TM_RAIN_K = sprintf('%.0f', F1.Tm_rain_K);

    M.F2_ID = F2.id; M.F2_GHZ = sprintf('%.2f', F2.f_GHz); M.F2_MOD = mod_str(F2.M);
    M.F2_RS_MSPS = sprintf('%.2f', lb_f2_0.Rs_Hz / 1e6);
    M.F2_BOCC_MHZ = sprintf('%.2f', lb_f2_0.B_occ_Hz / 1e6);
    M.F2_EBN0_REQ = sprintf('%.1f', F2.EbN0_req_dB);

    M.F3_ID = F3.id; M.F3_GHZ = sprintf('%.2f', F3.f_GHz); M.F3_MOD = mod_str(F3.M);
    M.F3_MRG50_DB = sprintf('%.2f', freq_summary(3,6));

    M.F4_ID = F4.id; M.F4_GHZ = sprintf('%.2f', F4.f_GHz); M.F4_MOD = mod_str(F4.M);
    M.F4_DTX_M = sprintf('%.2f', F4.D_tx_m); M.F4_DRX_M = sprintf('%.2f', F4.D_rx_m);
    M.F4_MRG50_DB = sprintf('%.2f', freq_summary(4,6));

    M.A2_MRG50_DB = sprintf('%.2f', ap_summary(2,4));
    M.A3_MRG50_DB = sprintf('%.2f', ap_summary(3,4));

    %% --- 5. Link Budgets, Rain & Delays ---
    uav_mrgs  = zeros(1, n_uav);
    uav_eirps = zeros(1, n_uav);
    for iu = 1:n_uav
        lbu_tmp = calc_link_budget(P.access, geom_uav{1,iu}, 0, P);
        uav_mrgs(iu)  = lbu_tmp.Margin_dB;
        uav_eirps(iu) = lbu_tmp.EIRP_dBW;
    end
    M.UAV_EIRP_DBW      = sprintf('%.2f', lb_u4_clr.EIRP_dBW);
    M.UAV_EIRP_MIN_DBW  = sprintf('%.2f', min(uav_eirps));
    M.UAV_EIRP_MAX_DBW  = sprintf('%.2f', max(uav_eirps));
    M.HAPS_GR_DBI       = sprintf('%.2f', lb_u4_clr.Gr_dBi);
    M.HAPS_TA_K         = sprintf('%.1f', lb_u4_clr.Ta_eff_K);
    M.HAPS_TSYS_K       = sprintf('%.1f', lb_u4_clr.T_sys_K);
    M.HAPS_GOT_DB_K     = sprintf('%.2f', lb_u4_clr.GoT_dB_K);
    M.UAV_MRG_MIN_DB    = sprintf('%.2f', min(uav_mrgs));
    M.UAV_MRG_MAX_DB    = sprintf('%.2f', max(uav_mrgs));
    M.UAV4_MRG_CLR_DB   = sprintf('%.2f', lb_u4_clr.Margin_dB);
    M.UAV4_MRG_R50_DB   = sprintf('%.2f', lb_u4_r50.Margin_dB);
    M.UAV4_RAIN_DROP_DB = sprintf('%.2f', lb_u4_clr.Margin_dB - lb_u4_r50.Margin_dB);
    M.UAV_GAMMA50_DB_KM = sprintf('%.3f', lb_u4_r50.gamma_r_dB_km);

    L_feed_lin_f1 = 10 ^ (F1.L_feed_dB / 10);
    M.F1_PT_DBW            = sprintf('%.2f', lb_gs_clr.Pt_dBW);
    M.F1_LTX_DB            = sprintf('%.2f', lb_gs_clr.L_tx_dB);
    M.F1_GT_DBI            = sprintf('%.2f', lb_gs_clr.Gt_dBi);
    M.F1_EIRP_DBW          = sprintf('%.2f', lb_gs_clr.EIRP_dBW);
    M.F1_GR_DBI            = sprintf('%.2f', lb_gs_clr.Gr_dBi);
    M.F1_TA_CLR_K          = sprintf('%.1f', lb_gs_clr.Ta_eff_K);
    M.F1_TA_R15_K          = sprintf('%.1f', lb_gs_r15.Ta_eff_K);
    M.F1_TA_R50_K          = sprintf('%.1f', lb_gs_r50.Ta_eff_K);
    M.F1_FEED_NOISE_K      = sprintf('%.1f', (L_feed_lin_f1 - 1) * F1.T_phys_K);
    M.F1_RX_NOISE_REF_K    = sprintf('%.1f', L_feed_lin_f1 * lb_gs_clr.Te_K);
    M.F1_TSYS_CLR_K        = sprintf('%.1f', lb_gs_clr.T_sys_K);
    M.F1_GOT_CLR_DB_K      = sprintf('%.2f', lb_gs_clr.GoT_dB_K);
    M.F1_GOT_R15_DB_K      = sprintf('%.2f', lb_gs_r15.GoT_dB_K);
    M.F1_GOT_RAIN_PEN_15_DB = sprintf('%.2f', lb_gs_clr.GoT_dB_K - lb_gs_r15.GoT_dB_K);
    M.F1_AR_R15_P618_DB    = sprintf('%.2f', lb_gs_r15.A_rain_p618_dB);
    M.F1_AR_R50_P618_DB    = sprintf('%.2f', lb_gs_r50.A_rain_p618_dB);
    M.F1_AR_R50_UNIF_DB    = sprintf('%.2f', lb_gs_r50.A_rain_unif_dB);
    M.F1_GAMMA50_DB_KM     = sprintf('%.3f', lb_gs_r50.gamma_r_dB_km);
    M.F1_MRG_CLR_DB        = sprintf('%.2f', lb_gs_clr.Margin_dB);
    M.F1_MRG_R15_DB        = sprintf('%.2f', lb_gs_r15.Margin_dB);
    M.F1_MRG_R50_P618_DB   = sprintf('%.2f', lb_gs_r50.Margin_dB);
    cfg_f1_u = F1; cfg_f1_u.rain_model = 'uniform';
    lb_gs_r50_u = calc_link_budget(cfg_f1_u, geom_gs{1}, 50, P);
    M.F1_MRG_R50_UNIF_DB   = sprintf('%.2f', lb_gs_r50_u.Margin_dB);
    M.F1_MAXR_P618         = max_r_str(mrg_f_p618(1,:));
    M.F1_MAXR_UNIF         = max_r_str(mrg_f1_unif);

    M.P2_MINUS_P1_R50_DB   = fmt_signed(pos_summary(2,6) - pos_summary(1,6));
    M.A3_MINUS_A1_MRG_DB   = fmt_signed(ap_summary(3,2) - ap_summary(1,2));

    M.X_SWEEP_MAX_KM  = sprintf('%.0f', max(x_sweep));
    M.D_SWEEP_MIN_KM  = sprintf('%.1f', min(d_sweep));
    M.D_SWEEP_MAX_KM  = sprintf('%.1f', max(d_sweep));
    M.EL_SWEEP_MIN_DEG = sprintf('%.1f', min(el_sweep));
    M.X_UAV_MAX_KM    = sprintf('%.0f', x_uav_max_link_km);
    M.X_UAV_MAX_STR   = x_uav_max_str;

    M.TAU_MIN_MS      = sprintf('%.4f', tau_min_ms);
    M.TAU_MIN_US      = sprintf('%.1f', tau_min_ms * 1e3);
    M.TAU_P1_LIST     = strjoin(arrayfun(@(v) sprintf('%.4f', v), tau_all_p1, 'UniformOutput', false), ', ');
    M.TAU_P1_MIN_UAV_MS = sprintf('%.4f', min(tau_all_p1));
    M.TAU_P1_UAV4_MS  = sprintf('%.4f', tau_all_p1(4));
    M.TAU_MAX_MS      = sprintf('%.4f', tau_max_ms);
    M.TAU_MAX_US      = sprintf('%.1f', tau_max_ms * 1e3);

    %% --- 6. Coverage Footprint Radii ---
    th_radii = zeros(1, 3); th_areas = zeros(1, 3);
    for ith = 1:3
        th = P.el_thresholds(ith);
        r0 = P.Re_km + P.h_gs_km; r1 = P.Re_km + P.H_haps_km;
        d_th = -r0*sind(th) + sqrt(r1^2 - (r0*cosd(th))^2);
        beta_th = acosd((r0^2 + r1^2 - d_th^2) / (2*r0*r1));
        th_radii(ith) = P.Re_km * deg2rad(beta_th);
        th_areas(ith) = pi * th_radii(ith)^2;
    end
    r_lim_vec = zeros(1, 2);
    io_pair = [1, 3];
    for ii = 1:2
        rad_test = 0:0.5:100; r_lim = 0;
        for irad = 1:numel(rad_test)
            gg = calc_geometry([rad_test(irad), 0], P.h_gs_km, [0, 0], P.H_haps_km, P.h_rain_km, P);
            lb = calc_link_budget(P.feeder_options{io_pair(ii)}, gg, 50, P);
            if lb.Margin_dB >= 0, r_lim = rad_test(irad); end
        end
        r_lim_vec(ii) = r_lim;
    end
    M.EL_TH1 = sprintf('%.3g', P.el_thresholds(1));
    M.EL_TH2 = sprintf('%.3g', P.el_thresholds(2));
    M.EL_TH3 = sprintf('%.3g', P.el_thresholds(3));
    M.GEO_R_15_KM = sprintf('%.2f', th_radii(1));
    M.GEO_A_15_KM2 = local_fmt_int(round(th_areas(1)));
    M.GEO_R_20_KM = sprintf('%.2f', th_radii(2));
    M.GEO_A_20_KM2 = local_fmt_int(round(th_areas(2)));
    M.GEO_R_30_KM = sprintf('%.2f', th_radii(3));
    M.GEO_A_30_KM2 = local_fmt_int(round(th_areas(3)));
    M.R_LIM_F1_50_KM = sprintf('%.1f', r_lim_vec(1));
    M.R_LIM_F3_50_KM = sprintf('%.1f', r_lim_vec(2));
    M.F1_COV_PCT_OF_15 = sprintf('%.0f', 100 * r_lim_vec(1) / th_radii(1));

    %% --- 7. Pre-Formatted Markdown Tables (11 tables) ---
    % Table 1: Geometry
    rows = { ...
        '| HAPS Pos | Link | $x$ [km] | $d_{\text{flat}}$ [km] | $d_{\text{sph}}$ [km] | Flat Err. [%] | $\theta$ [deg] | $\zeta$ [deg] | $L_{\text{rain}}$ [km] | $\tau$ [ms] |'; ...
        '|---|---|---:|---:|---:|---:|---:|---:|---:|---:|'};
    for iu = 1:n_uav
        g = geom_uav{1,iu};
        rows{end+1} = sprintf('| **%s** `%s` | %s | %.2f | %.2f | %.2f | %.3f | %.2f | %.2f | %.2f | %.4f |', ...
            M.P1_ID, M.P1_XY, P.uav_names{iu}, g.x_km, g.d_flat_km, g.d_sph_km, ...
            g.flat_err_pct, g.el_sph_deg, g.zen_sph_deg, g.L_rain_km, g.delay_ms); %#ok<AGROW>
    end
    g = geom_gs{1};
    rows{end+1} = sprintf('| **%s** `%s` | **HAPS → Muğla GS** | %.2f | %.2f | %.2f | %.3f | %.2f | %.2f | **%.2f** | %.4f |', ...
        M.P1_ID, M.P1_XY, g.x_km, g.d_flat_km, g.d_sph_km, g.flat_err_pct, g.el_sph_deg, g.zen_sph_deg, g.L_rain_km, g.delay_ms);
    for ip = 2:n_pos
        gu4 = geom_uav{ip,4}; ggs = geom_gs{ip};
        pid = P.haps_positions(ip).id; pxy = fmt_xy(P.haps_positions(ip).pos_km);
        rows{end+1} = sprintf('| **%s** `%s` | UAV 4 | %.2f | %.2f | %.2f | %.3f | %.2f | %.2f | %.2f | %.4f |', ...
            pid, pxy, gu4.x_km, gu4.d_flat_km, gu4.d_sph_km, gu4.flat_err_pct, gu4.el_sph_deg, gu4.zen_sph_deg, gu4.L_rain_km, gu4.delay_ms); %#ok<AGROW>
        rows{end+1} = sprintf('| **%s** `%s` | HAPS → Muğla GS | %.2f | %.2f | %.2f | %.3f | %.2f | %.2f | **%.2f** | %.4f |', ...
            pid, pxy, ggs.x_km, ggs.d_flat_km, ggs.d_sph_km, ggs.flat_err_pct, ggs.el_sph_deg, ggs.zen_sph_deg, ggs.L_rain_km, ggs.delay_ms); %#ok<AGROW>
    end
    M.TABLE_GEOMETRY = strjoin(rows, nl);

    % Table 2: Platform comparison
    rows = { ...
        '| Platform Class | Lift / Control | Avail. Payload Power | Station-Keeping | Feasibility & Selection Rationale |'; ...
        '|---|---|---:|---|---|'; ...
        sprintf('| **Balloon (Loon-class)** | Buoyancy / wind-layer drift | ~%s W | Unbounded drift (`R = ∞`) | **Rejected:** cannot hold persistent fixed coverage over Muğla without a multi-balloon fleet. |', M.LOON_AVAIL_W); ...
        sprintf('| **Airship (Stratobus-class)** | Buoyancy + electric thrusters | ~%s W | Active hold (`R ≈ %.0f km`) | **Alternative:** ample payload power, but severe wind-drag power scaling ($P \\propto v^3$: **%s kW → %s kW → %s kW** at 10, 15, 20 m/s wind). |', M.STRATOBUS_AVAIL_W, P.platforms(3).R_sk_km, M.AIRSHIP_10_KW, M.AIRSHIP_15_KW, M.AIRSHIP_20_KW); ...
        sprintf('| **Fixed-Wing HALE (Zephyr-class)** | Aerodynamic lift | ~%s W | Loiter circle (`R ≈ %.0f km`) | **Marginal:** passes baseline DC draw at **%s%% utilization** (%s%% for %s), leaving limited growth margin. |', M.ZEPHYR_AVAIL_W, P.platforms(1).R_sk_km, M.A1_ZEPHYR_UTIL_PCT, M.A2_ZEPHYR_UTIL_PCT, M.A2_ID); ...
        sprintf('| **Fixed-Wing HALE (Sunglider-class)** | Aerodynamic lift | **~%s W** | Loiter circle (`R ≈ %.0f km`) | **Selected Baseline:** proven stratospheric flight capability, bounded loiter station-keeping, and **%s%% payload power utilization**. |', M.SG_AVAIL_W, P.platforms(2).R_sk_km, M.A1_SG_UTIL_PCT)};
    M.TABLE_PLATFORMS = strjoin(rows, nl);

    % Table 3: HAPS payload DC power
    rows = { ...
        sprintf('| Subsystem | %s: Balanced (%.2f W) | %s: High Pwr (%.2f W) | %s: Low Pwr (%.2f W) |', ...
                M.A1_ID, pw1.Pt_feeder_W, M.A2_ID, pw2.Pt_feeder_W, M.A3_ID, pw3.Pt_feeder_W); ...
        '|---|---:|---:|---:|'; ...
        sprintf('| Feeder PA DC Draw ($P_{\\text{tx}} / %.2f$) | %.2f W | %.2f W | %.2f W |', P.haps_pwr.pa_eff, pw1.P_PA_dc_W, pw2.P_PA_dc_W, pw3.P_PA_dc_W); ...
        sprintf('| 4-Ch Access Rx Front-End (assumed) | %.2f W | %.2f W | %.2f W |', pw1.P_rx_fe_W, pw2.P_rx_fe_W, pw3.P_rx_fe_W); ...
        sprintf('| Baseband Demod, Aggregation & FEC (assumed) | %.2f W | %.2f W | %.2f W |', pw1.P_bb_mux_W, pw2.P_bb_mux_W, pw3.P_bb_mux_W); ...
        sprintf('| 2-Axis Feeder Dish Gimbal & Pointing (assumed) | %.2f W | %.2f W | %.2f W |', pw1.P_gimbal_W, pw2.P_gimbal_W, pw3.P_gimbal_W); ...
        sprintf('| Stratospheric Thermal Control (assumed) | %.2f W | %.2f W | %.2f W |', pw1.P_thermal_W, pw2.P_thermal_W, pw3.P_thermal_W); ...
        sprintf('| Regulated Subtotal | %.2f W | %.2f W | %.2f W |', pw1.P_subtotal_W, pw2.P_subtotal_W, pw3.P_subtotal_W); ...
        sprintf('| DC-DC Converter Losses (`η = %s%%`) | %.2f W | %.2f W | %.2f W |', M.DCDC_EFF_PCT, pw1.P_dcdc_loss_W, pw2.P_dcdc_loss_W, pw3.P_dcdc_loss_W); ...
        sprintf('| **Total Payload DC Bus Power** | **%.2f W** | **%.2f W** | **%.2f W** |', pw1.P_payload_dc_W, pw2.P_payload_dc_W, pw3.P_payload_dc_W); ...
        sprintf('| **Payload Night Energy (%s h, %s%% DoD)** | **%.3f kWh (%.2f kg)** | **%.3f kWh (%.2f kg)** | **%.3f kWh (%.2f kg)** |', ...
                M.T_NIGHT_H, M.DOD_PCT, pw1.E_payload_nom_kWh, pw1.m_batt_payload_kg, ...
                pw2.E_payload_nom_kWh, pw2.m_batt_payload_kg, pw3.E_payload_nom_kWh, pw3.m_batt_payload_kg); ...
        sprintf('| Utilization vs. Zephyr / Sunglider / Stratobus | %.1f%% / **%.1f%%** / %.1f%% | %.1f%% / %.1f%% / %.1f%% | %.1f%% / %.1f%% / %.1f%% |', ...
                pw1.plat_util_pct(1), pw1.plat_util_pct(2), pw1.plat_util_pct(3), ...
                pw2.plat_util_pct(1), pw2.plat_util_pct(2), pw2.plat_util_pct(3), ...
                pw3.plat_util_pct(1), pw3.plat_util_pct(2), pw3.plat_util_pct(3))};
    M.TABLE_HAPS_POWER = strjoin(rows, nl);

    % Table 4: FDMA vs TDMA
    rows = { ...
        sprintf('| Metric | FDMA (Selected Baseline) | TDMA (Alternative, %s%% Overhead) |', M.TDMA_OH_PCT); ...
        '|---|---|---|'; ...
        sprintf('| Burst / Channel Symbol Rate | %s Msym/s per UAV | %.3f Msym/s shared |', M.RS_FDMA_MSPS, Rs_tdma_Hz / 1e6); ...
        sprintf('| Occupied / Total RF Bandwidth | %s MHz/ch (**%s MHz** allocated) | **%s MHz** shared |', M.BOCC_FDMA_MHZ, M.BTOT_FDMA_MHZ, M.BOCC_TDMA_MHZ); ...
        sprintf('| Peak UAV RF Transmit Power (equal $E_b/N_0$) | **%s W (%s dBm)** | **%s W (%s dBm, +%s dB penalty)** |', M.PT_UAV_W, M.PT_UAV_DBM, M.PT_TDMA_W, M.PT_TDMA_DBM, M.TDMA_PEN_DB); ...
        sprintf('| Timing / Guard Requirement | Frequency guard band (%s MHz) | Min diff. prop. guard time = **%s μs** + dynamic ranging |', M.GUARD_FDMA_MHZ, M.DT_DIFF_US); ...
        '| Overall Suitability | **Preferred** — continuous low-power PA, no tight sync | Penalizes small-UAV battery/PA linearity & complexity |'};
    M.TABLE_FDMA_TDMA = strjoin(rows, nl);

    % Table 5: UAV 1..N Access summary (with zenith-angle-dependent patch gain)
    rows = { ...
        '| UAV | $d_{\text{sph}}$ [km] | $\zeta$ [deg] | $G_t(\zeta)$ [dBi] | $L_{\text{FS}}$ [dB] | $A_{\text{rain}}$ @50 | $C/N_0$ [dB-Hz] | $E_b/N_0$ [dB] | Margin (Clr) |'; ...
        '|---|---:|---:|---:|---:|---:|---:|---:|---:|'};
    for iu = 1:n_uav
        gu = geom_uav{1,iu};
        l0 = calc_link_budget(P.access, gu, 0, P);
        l5 = calc_link_budget(P.access, gu, 50, P);
        rows{end+1} = sprintf('| %s | %.2f | %.2f | %.2f | %.2f | %.3f dB | %.2f | %.2f | **%.2f dB** |', ...
            P.uav_names{iu}, gu.d_sph_km, gu.zen_sph_deg, l0.Gt_dBi, l0.L_FS_dB, ...
            l5.A_rain_dB, l0.CN0_dBHz, l0.EbN0_avail_dB, l0.Margin_dB); %#ok<AGROW>
    end
    M.TABLE_ACCESS_UAVS = strjoin(rows, nl);

    % Table 6: Detailed line-by-line budget
    rows = { ...
        sprintf('| Budget Line Item | UAV 4 → HAPS (Clr) | UAV 4 → HAPS (50 mm/h) | HAPS → GS %s (Clr) | HAPS → GS %s (15 mm/h) |', M.F1_ID, M.F1_ID); ...
        '|---|---:|---:|---:|---:|'; ...
        sprintf('| Slant Range $d_{\\text{sph}}$ [km] | %.2f | %.2f | %.2f | %.2f |', g_u4_nom.d_sph_km, g_u4_nom.d_sph_km, g_gs_nom.d_sph_km, g_gs_nom.d_sph_km); ...
        sprintf('| Elevation Angle $\\theta$ [deg] | %.2f | %.2f | %.2f | %.2f |', g_u4_nom.el_sph_deg, g_u4_nom.el_sph_deg, g_gs_nom.el_sph_deg, g_gs_nom.el_sph_deg); ...
        sprintf('| Tx Power $P_t$ [dBW] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.Pt_dBW, lb_u4_r50.Pt_dBW, lb_gs_clr.Pt_dBW, lb_gs_r15.Pt_dBW); ...
        sprintf('| Tx Feeder Loss $L_{\\text{tx}}$ [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.L_tx_dB, lb_u4_r50.L_tx_dB, lb_gs_clr.L_tx_dB, lb_gs_r15.L_tx_dB); ...
        sprintf('| Tx Antenna Gain $G_t$ [dBi] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.Gt_dBi, lb_u4_r50.Gt_dBi, lb_gs_clr.Gt_dBi, lb_gs_r15.Gt_dBi); ...
        sprintf('| **EIRP [dBW]** | **%.2f** | **%.2f** | **%.2f** | **%.2f** |', lb_u4_clr.EIRP_dBW, lb_u4_r50.EIRP_dBW, lb_gs_clr.EIRP_dBW, lb_gs_r15.EIRP_dBW); ...
        sprintf('| Free-Space Path Loss $L_{\\text{FS}}$ [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.L_FS_dB, lb_u4_r50.L_FS_dB, lb_gs_clr.L_FS_dB, lb_gs_r15.L_FS_dB); ...
        sprintf('| Rain Attenuation $A_{\\text{rain}}$ (prim) [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.A_rain_dB, lb_u4_r50.A_rain_dB, lb_gs_clr.A_rain_dB, lb_gs_r15.A_rain_dB); ...
        sprintf('| Gas + Cloud Loss [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.A_gas_dB+lb_u4_clr.A_cloud_dB, lb_u4_r50.A_gas_dB+lb_u4_r50.A_cloud_dB, lb_gs_clr.A_gas_dB+lb_gs_clr.A_cloud_dB, lb_gs_r15.A_gas_dB+lb_gs_r15.A_cloud_dB); ...
        sprintf('| Pointing + Pol + Other [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.L_point_dB+lb_u4_clr.L_pol_dB+lb_u4_clr.L_other_dB, lb_u4_r50.L_point_dB+lb_u4_r50.L_pol_dB+lb_u4_r50.L_other_dB, lb_gs_clr.L_point_dB+lb_gs_clr.L_pol_dB+lb_gs_clr.L_other_dB, lb_gs_r15.L_point_dB+lb_gs_r15.L_pol_dB+lb_gs_r15.L_other_dB); ...
        sprintf('| **Total Path Loss $L_{\\text{path}}$ [dB]** | **%.2f** | **%.2f** | **%.2f** | **%.2f** |', lb_u4_clr.L_path_dB, lb_u4_r50.L_path_dB, lb_gs_clr.L_path_dB, lb_gs_r15.L_path_dB); ...
        sprintf('| Rx Antenna Gain $G_r$ [dBi] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.Gr_dBi, lb_u4_r50.Gr_dBi, lb_gs_clr.Gr_dBi, lb_gs_r15.Gr_dBi); ...
        sprintf('| Effective Antenna Temp $T_a$ [K] | %.1f | %.1f | %.1f | **%.1f** |', lb_u4_clr.Ta_eff_K, lb_u4_r50.Ta_eff_K, lb_gs_clr.Ta_eff_K, lb_gs_r15.Ta_eff_K); ...
        sprintf('| System Noise Temp $T_{\\text{sys}}$ [K] | %.1f | %.1f | %.1f | **%.1f** |', lb_u4_clr.T_sys_K, lb_u4_r50.T_sys_K, lb_gs_clr.T_sys_K, lb_gs_r15.T_sys_K); ...
        sprintf('| **Rx Figure of Merit $G/T$ [dB/K]** | **%.2f** | **%.2f** | **%.2f** | **%.2f** |', lb_u4_clr.GoT_dB_K, lb_u4_r50.GoT_dB_K, lb_gs_clr.GoT_dB_K, lb_gs_r15.GoT_dB_K); ...
        sprintf('| Received Carrier $C$ [dBW] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.C_dBW, lb_u4_r50.C_dBW, lb_gs_clr.C_dBW, lb_gs_r15.C_dBW); ...
        sprintf('| Noise Power $N$ (in $B_n = R_s$) [dBW] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.N_dBW, lb_u4_r50.N_dBW, lb_gs_clr.N_dBW, lb_gs_r15.N_dBW); ...
        sprintf('| $C/N_0$ [dB-Hz] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.CN0_dBHz, lb_u4_r50.CN0_dBHz, lb_gs_clr.CN0_dBHz, lb_gs_r15.CN0_dBHz); ...
        sprintf('| $C/N$ [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.CN_dB, lb_u4_r50.CN_dB, lb_gs_clr.CN_dB, lb_gs_r15.CN_dB); ...
        sprintf('| Available $E_b/N_0$ [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.EbN0_avail_dB, lb_u4_r50.EbN0_avail_dB, lb_gs_clr.EbN0_avail_dB, lb_gs_r15.EbN0_avail_dB); ...
        sprintf('| Required $E_b/N_0$ [dB] | %.2f | %.2f | %.2f | %.2f |', lb_u4_clr.EbN0_req_dB, lb_u4_r50.EbN0_req_dB, lb_gs_clr.EbN0_req_dB, lb_gs_r15.EbN0_req_dB); ...
        sprintf('| **LINK MARGIN (Nominal) [dB]** | **%.2f** | **%.2f** | **%.2f** | **%.2f** |', lb_u4_clr.Margin_dB, lb_u4_r50.Margin_dB, lb_gs_clr.Margin_dB, lb_gs_r15.Margin_dB); ...
        sprintf('| **Margin — SK Worst-Case [dB]** | **%.2f** | — | **%.2f** | **%.2f** |', lb_u4_sk_clr.Margin_dB, lb_gs_sk_clr.Margin_dB, lb_gs_sk_r15.Margin_dB)};
    M.TABLE_DETAILED_LB = strjoin(rows, nl);

    % Table 7: Feeder rain table
    rows = { ...
        '| Rain Rate $R$ [mm/h] | $\gamma_r$ [dB/km] | $A_{\text{rain}}$ (P.618-approx.) [dB] | $A_{\text{rain}}$ (Unif.) [dB] | $T_a$ [K] | $T_{\text{sys}}$ [K] | Margin (P.618-approx.) [dB] | Margin (Unif.) [dB] |'; ...
        '|---:|---:|---:|---:|---:|---:|---:|---:|'};
    for ir = 1:numel(P.rain_rates_table)
        R = P.rain_rates_table(ir);
        lbp = calc_link_budget(F1, geom_gs{1}, R, P);
        lbu = calc_link_budget(cfg_f1_u, geom_gs{1}, R, P);
        rows{end+1} = sprintf('| %.0f | %.3f | %.2f | %.2f | %.1f | %.1f | **%.2f** | **%.2f** |', ...
            R, lbp.gamma_r_dB_km, lbp.A_rain_p618_dB, lbp.A_rain_unif_dB, ...
            lbp.Ta_eff_K, lbp.T_sys_K, lbp.Margin_dB, lbu.Margin_dB); %#ok<AGROW>
    end
    M.TABLE_FEEDER_RAIN = strjoin(rows, nl);

    % Table 8: Alternative HAPS Positions (decided by calculated cos^2(zeta) patch physics)
    rows = { ...
        '| Position | UAV 4 $\zeta$ | $G_t(\zeta)$ [dBi] | UAV 4 Mrg (Clr) | GS Mrg (0) | GS Mrg (15) | GS Mrg (50) | Weakest Link |'; ...
        '|---|---:|---:|---:|---:|---:|---:|---:|'};
    for ip = 1:n_pos
        lb_u4_p = calc_link_budget(P.access, geom_uav{ip,4}, 0, P);
        weak_m  = min(pos_summary(ip,2), pos_summary(ip,6));
        rows{end+1} = sprintf('| **%s** `%s` | %.2f° | %.2f | %.2f dB | %.2f dB | %.2f dB | %.2f dB | **%.2f dB** |', ...
            P.haps_positions(ip).id, fmt_xy(P.haps_positions(ip).pos_km), ...
            geom_uav{ip,4}.zen_sph_deg, lb_u4_p.Gt_dBi, pos_summary(ip,2), ...
            pos_summary(ip,4), pos_summary(ip,5), pos_summary(ip,6), weak_m); %#ok<AGROW>
    end
    M.TABLE_ALT_POSITIONS = strjoin(rows, nl);

    % Table 9: Alternative Frequency & Modulation
    rows = { ...
        '| Option | $B_{\text{occ}}$ [MHz] | $G_t$ / $G_r$ [dBi] | Mrg (0) | Mrg (15) | Mrg (50) | Max $R$ (P.618-approx.) |'; ...
        '|---|---:|---:|---:|---:|---:|---:|'};
    for io = 1:n_fo
        rows{end+1} = sprintf('| **%s** | %.2f | %.2f / %.2f | %.2f | %.2f | **%.2f** | %s |', ...
            P.feeder_options{io}.name, freq_summary(io,:), max_r_str(mrg_f_p618(io,:))); %#ok<AGROW>
    end
    M.TABLE_ALT_FREQ_MOD = strjoin(rows, nl);

    % Table 10: Alternative Power & Aperture (explicitly discloses Δ(EIRP+Gr))
    rows = { ...
        '| Option | Payload DC [W] | Δ(EIRP+$G_r$) | Mrg (0) | Mrg (15) | Mrg (50) |'; ...
        '|---|---:|---:|---:|---:|---:|'; ...
        };
    deltas_ap = {'0.00 dB', [M.A2_NET_DELTA_DB ' dB'], [M.A3_NET_DELTA_DB ' dB']};
    for ia = 1:n_ap
        rows{end+1} = sprintf('| **%s** | %.2f | %s | %.2f | %.2f | **%.2f** |', ...
            P.aperture_options{ia}.name, ap_summary(ia,1), deltas_ap{ia}, ap_summary(ia,2:4)); %#ok<AGROW>
    end
    M.TABLE_ALT_APERTURE = strjoin(rows, nl);

    % Table 11: Live MATLAB What-If table
    rows = { ...
        '| Instructor "What If?" Question | Exact Field in `params_config.m` | Current Value | Suggested Test |'; ...
        '|---|---|---|---|'; ...
        sprintf('| *"Remove framing overhead (use raw net rates)"* | `P.framing_overhead` | `%.2f` | `0.0` |', P.framing_overhead); ...
        sprintf('| *"Try the exact %d-UAV centroid position"* | `P.haps_positions(1).pos_km` | `%s` | `%s` |', n_uav, M.P1_XY, M.UAV_CENTROID_XY); ...
        sprintf('| *"Use the conservative uniform rain model everywhere"* | `P.rain_model` | `''%s''` | `''uniform''` |', P.rain_model); ...
        sprintf('| *"Size the battery for a winter 14.5-hour night"* | `P.haps_pwr.t_night_h` | `%.1f` | `14.5` |', P.haps_pwr.t_night_h); ...
        sprintf('| *"Double feeder RF transmit power"* | `F1.Pt_W` | `%.2f` | `%.2f` |', F1.Pt_W, F1.Pt_W*2); ...
        sprintf('| *"Lower required Eb/N0 with stronger LDPC FEC"* | `F1.EbN0_req_dB` | `%.1f` | `3.0` |', F1.EbN0_req_dB); ...
        sprintf('| *"Double UAV patrol altitude"* | `P.h_uav_km` | `%.3f` | `%.3f` |', P.h_uav_km, P.h_uav_km*2); ...
        sprintf('| *"Increase Mugla rain height to 4.0 km"* | `P.h_rain_km` | `%.1f` | `4.0` |', P.h_rain_km)};
    M.TABLE_WHATIF_PARAMS = strjoin(rows, nl);
end

function s = local_max_rain_str(R_sw, curve)
    idx = find(curve >= 0);
    if numel(idx) == numel(R_sw)
        s = sprintf('>%d mm/h', R_sw(end));
    elseif isempty(idx)
        s = '<1 mm/h';
    else
        s = sprintf('~%d mm/h', R_sw(idx(end)));
    end
end

function s = local_fmt_int(n)
    % Inserts comma thousands separator for readability (e.g., 15614 -> 15,614).
    raw = sprintf('%d', n);
    len = length(raw);
    out = '';
    for k = 1:len
        out(end+1) = raw(k); %#ok<AGROW>
        rem_d = len - k;
        if rem_d > 0 && mod(rem_d, 3) == 0
            out(end+1) = ','; %#ok<AGROW>
        end
    end
    s = out;
end
