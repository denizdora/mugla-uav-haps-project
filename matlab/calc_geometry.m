function G = calc_geometry(pos_low_km, h_low_km, pos_high_km, h_high_km, h_rain_km, P)
% CALC_GEOMETRY  Computes flat-Earth and spherical-Earth slant range,
%   elevation/zenith angles, rain-layer path length, and one-way
%   propagation delay between a lower terminal (UAV or GS) and a HAPS.
%
%   INPUTS:
%     pos_low_km  - 1x2 horizontal [East, North] position of lower terminal [km]
%     h_low_km    - Altitude of lower terminal [km MSL]
%     pos_high_km - 1x2 horizontal [East, North] position of upper platform [km]
%     h_high_km   - Altitude of upper platform [km MSL] (same datum as h_low_km!)
%     h_rain_km   - Top height of the rain layer [km MSL] (ITU-R P.839)
%     P           - Parameter struct from params_config()
%
%   OUTPUT:
%     G - Struct with geometry metrics:
%         .x_km         Horizontal ground arc distance [km]
%         .dh_km        Vertical separation H - h0 [km]
%         .d_flat_km    Flat-Earth slant range [km]
%         .el_flat_deg  Flat-Earth elevation angle [deg]
%         .zen_flat_deg Flat-Earth zenith angle [deg]
%         .d_sph_km     Spherical-Earth slant range [km]
%         .el_sph_deg   Spherical-Earth elevation angle [deg]
%         .zen_sph_deg  Spherical-Earth zenith angle [deg]
%         .flat_err_pct Relative overestimate of flat-Earth range [%]
%         .L_rain_km    Slant path length inside the rain layer [km]
%         .delay_ms     One-way free-space propagation delay [ms]
%         .visible      True if elevation angle > 0 deg (above horizon)
%
%   SPECIAL HELPER (called with struct flag or separate local use):
%     See calc_station_keeping_worst.m logic embedded as a static call via
%     P.helper_mode = false. (A standalone helper function is also appended
%     for MATLAB R2016b+ local compatibility? No — call calc_geometry inside
%     scripts and use calc_geometry_worst below via second output? Keep it
%     simple: this file returns G and accepts standard inputs.)
%
%   EQUATIONS (EE 563 RF Link Budgets, Slides 15, 19-21):
%     Flat Earth:      d_flat = sqrt(x^2 + (H - h0)^2)
%                      theta  = atan2(H - h0, x),  zeta = 90 - theta
%     Spherical Earth: r0 = Re + h0,  r1 = Re + H,  beta = x / Re
%                      d_sph  = sqrt(r0^2 + r1^2 - 2*r0*r1*cos(beta))
%                      sin(theta) = (r1*cos(beta) - r0) / d_sph
%     Inverse check:   d_sph  = -r0*sin(theta) + sqrt(r1^2 - (r0*cos(theta))^2)
%     Rain layer path: L_rain = max(0, min(H, h_r) - h0) / sin(theta)

    % 1. Horizontal arc separation & vertical height difference
    x_km  = hypot(pos_high_km(1) - pos_low_km(1), ...
                  pos_high_km(2) - pos_low_km(2));
    dh_km = h_high_km - h_low_km;

    % 2. Flat-Earth approximation (valid only for short ranges / high elevation)
    d_flat_km    = hypot(x_km, dh_km);
    el_flat_deg  = atan2d(dh_km, x_km);
    zen_flat_deg = 90.0 - el_flat_deg;

    % 3. Spherical-Earth exact straight-ray geometry (no refraction)
    r0_km    = P.Re_km + h_low_km;    % Distance from Earth center to lower terminal
    r1_km    = P.Re_km + h_high_km;   % Distance from Earth center to upper platform
    beta_rad = x_km / P.Re_km;        % Central Earth angle [rad]

    % Law of cosines in triangle (Earth center, lower terminal, HAPS)
    d_sph_km = sqrt(max(0.0, r0_km^2 + r1_km^2 - 2.0 * r0_km * r1_km * cos(beta_rad)));

    % Project vector onto local vertical at the lower terminal to get sin(theta)
    if d_sph_km > 0
        sin_el = (r1_km * cos(beta_rad) - r0_km) / d_sph_km;
        sin_el = max(-1.0, min(1.0, sin_el)); % Guard against floating-point overshoot
        el_sph_deg = asind(sin_el);
    else
        el_sph_deg = 90.0;
    end
    zen_sph_deg = 90.0 - el_sph_deg;

    % Cross-check with the inverse slide formula when above the local horizon
    if el_sph_deg > 0.0
        d_sph_check = -r0_km * sind(el_sph_deg) + ...
                      sqrt(max(0.0, r1_km^2 - (r0_km * cosd(el_sph_deg))^2));
        assert(abs(d_sph_km - d_sph_check) < 1e-6, ...
            'Spherical-Earth slant range consistency check failed.');
    end

    % Relative error of flat-Earth range relative to spherical-Earth truth [%]
    if d_sph_km > 0
        flat_err_pct = 100.0 * (d_flat_km - d_sph_km) / d_sph_km;
    else
        flat_err_pct = 0.0;
    end

    % 4. Slant path length inside the rain layer (flat-layer model, Slide 15)
    %    Notice: a UAV at 2.5 km is below h_rain=3.2 km, so it only traverses
    %    0.7 km vertically; the GS at 0.66 km traverses 2.54 km vertically!
    dh_rain_km = max(0.0, min(h_high_km, h_rain_km) - h_low_km);
    visible    = (el_sph_deg > 0.0);
    if visible
        L_rain_km = dh_rain_km / sind(el_sph_deg);
    else
        L_rain_km = NaN;
    end

    % 5. One-way free-space propagation delay [ms]
    %    tau = d [m] / c [m/s] -> multiply by 1e3 to convert s to ms
    delay_ms = (d_sph_km * 1e3 / P.c) * 1e3;

    % Package results into output struct
    G.x_km         = x_km;
    G.dh_km        = dh_km;
    G.d_flat_km    = d_flat_km;
    G.el_flat_deg  = el_flat_deg;
    G.zen_flat_deg = zen_flat_deg;
    G.d_sph_km     = d_sph_km;
    G.el_sph_deg   = el_sph_deg;
    G.zen_sph_deg  = zen_sph_deg;
    G.flat_err_pct = flat_err_pct;
    G.dh_rain_km   = dh_rain_km;
    G.L_rain_km    = L_rain_km;
    G.delay_ms     = delay_ms;
    G.visible      = visible;
end
