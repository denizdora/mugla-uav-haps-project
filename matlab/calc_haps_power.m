function PW = calc_haps_power(Pt_feeder_W, P)
% CALC_HAPS_POWER  Bottom-up DC power budget and night-time battery sizing
%   for the HAPS communication payload, plus platform feasibility checks and
%   airship wind-drag propulsive power scaling (EE 563 Week 4, Slides 16 & 22).
%
%   INPUTS:
%     Pt_feeder_W - Feeder RF transmit power after back-off [W]
%     P           - Parameter struct from params_config()
%
%   OUTPUT:
%     PW - Struct containing DC subsystem loads, total payload draw,
%          night-time battery sizing, platform pass/fail flags, and
%          airship propulsive power curve vs. wind speed.

    hp = P.haps_pwr;

    %% 1. Communication Payload DC Power Breakdown
    % Power amplifier DC draw = RF output power / PA efficiency at back-off
    P_PA_dc_W     = Pt_feeder_W / hp.pa_eff;
    P_rx_fe_W     = hp.P_rx_frontend_W;
    P_bb_mux_W    = hp.P_baseband_mux_W;
    P_gimbal_W    = hp.P_gimbal_pointing_W;
    P_thermal_W   = hp.P_thermal_ctrl_W;

    P_subtotal_W  = P_PA_dc_W + P_rx_fe_W + P_bb_mux_W + P_gimbal_W + P_thermal_W;
    % Account for DC-DC converter efficiency (bus draw > regulated load)
    P_payload_dc_W = P_subtotal_W / hp.dcdc_eff;
    P_dcdc_loss_W  = P_payload_dc_W - P_subtotal_W;

    %% 2. Night-Time Battery Sizing (EE 563 Week 4, Slide 22 formula)
    % E_required [Wh] = P [W] * t_night [h]
    % E_nominal  [Wh] = E_required / usable_fraction (e.g., 80% DoD)
    E_payload_req_kWh = (P_payload_dc_W * hp.t_night_h) / 1000.0;
    E_payload_nom_kWh = E_payload_req_kWh / hp.usable_dod;
    m_batt_payload_kg = (E_payload_nom_kWh * 1000.0) / hp.batt_Wh_per_kg;

    %% 3. Compare Against Every Candidate HAPS Platform Class
    n_plat = numel(P.platforms);
    plat_util_pct = zeros(1, n_plat);
    plat_pass     = false(1, n_plat);
    plat_total_E_kWh = zeros(1, n_plat);
    plat_total_m_kg  = zeros(1, n_plat);

    for i = 1:n_plat
        P_avail = P.platforms(i).P_payload_avail_W;
        plat_util_pct(i) = 100.0 * (P_payload_dc_W / P_avail);
        plat_pass(i)     = (P_payload_dc_W <= P_avail);

        % Total aircraft night energy only when verified propulsion power is supplied
        if isnan(P.platforms(i).P_flight_W)
            plat_total_E_kWh(i) = NaN;
            plat_total_m_kg(i)  = NaN;
        else
            P_total_W = P.platforms(i).P_flight_W + P_payload_dc_W;
            plat_total_E_kWh(i) = (P_total_W * hp.t_night_h / hp.usable_dod) / 1000.0;
            plat_total_m_kg(i)  = (plat_total_E_kWh(i) * 1000.0) / hp.batt_Wh_per_kg;
        end
    end

    %% 4. Airship Propulsive Power Scaling vs. Stratospheric Wind Speed
    % Idealized drag model (Week 4, Slide 16): drag ~ v^2, power ~ v^3
    v_ms = P.wind_sweep_ms;
    P_airship_ref = P.platforms(3).P_flight_ref_10ms_W;
    P_airship_wind_W = P_airship_ref * ((v_ms / 10.0) .^ 3);

    %% 5. Package Outputs
    PW.Pt_feeder_W       = Pt_feeder_W;
    PW.P_PA_dc_W         = P_PA_dc_W;
    PW.P_rx_fe_W         = P_rx_fe_W;
    PW.P_bb_mux_W        = P_bb_mux_W;
    PW.P_gimbal_W        = P_gimbal_W;
    PW.P_thermal_W       = P_thermal_W;
    PW.P_subtotal_W      = P_subtotal_W;
    PW.P_dcdc_loss_W     = P_dcdc_loss_W;
    PW.P_payload_dc_W    = P_payload_dc_W;
    PW.E_payload_req_kWh = E_payload_req_kWh;
    PW.E_payload_nom_kWh = E_payload_nom_kWh;
    PW.m_batt_payload_kg = m_batt_payload_kg;
    PW.plat_util_pct     = plat_util_pct;
    PW.plat_pass         = plat_pass;
    PW.plat_total_E_kWh  = plat_total_E_kWh;
    PW.plat_total_m_kg   = plat_total_m_kg;
    PW.wind_ms           = v_ms;
    PW.P_airship_wind_W  = P_airship_wind_W;
end
