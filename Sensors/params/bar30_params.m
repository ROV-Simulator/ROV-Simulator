%% BAR30_PARAMS  Depth sensor model (Blue Robotics Bar30, MS5837-30BA pressure sensor).
% Model:  z_s    = depth of the sensor port (vehicle depth + rotated mounting offset, NED, positive down)
%         p      = p_atm + rho*g*z_s + n_p,   n_p ~ N(0, sigma_p^2), new sample every Ts_depth
%         sigma_p = sqrt(depth_noise_pa^2 + (depth_noise_thr*F_h)^2)
%         z_meas = (p - p_atm)/(rho*g)
% F_h is the horizontal thrust: the sum of the absolute horizontal thruster forces from the
% thruster allocation, normalized so that pure surge or sway gives F_h = |X| or |Y|.
% Sources: D = datasheet, M = measured on our BlueROV2, A = assumed.

water_density  = 1025;     % [kg/m^3] seawater, for the pressure <-> depth conversion
if exist('override_water_density', 'var'), water_density = override_water_density; end   % e.g. 997 for fresh water
gravity        = 9.81;     % [m/s^2]
atm_pressure   = 101325;   % [Pa]
depth_noise_pa = 40;       % [Pa] pressure noise at rest (M: larger of two still recordings, 31 and 40 Pa;
                           % the specified resolution of 20 Pa does not include the installation)
Ts_depth       = 0.05;     % [s] sample time, 20 Hz (M)

% Thrust-dependent noise (M): under forward thrust the recorded pressure noise increased in every
% session, attributed to the flow at the sensor port. Fitted at 5-15 N of horizontal thrust; no
% effect was seen for vertical thrust, so only F_h is used.
depth_noise_thr = 5.12;    % [Pa per N of horizontal thrust]; set 0 to switch the effect off
bar30_tam  = load('TAM.mat');                        % thruster allocation of the benchmark
bar30_T_h  = bar30_tam.T_inv(1:4, :);                % body wrench (FRD) -> forces of the 4 horizontal thrusters
bar30_NH   = sum(abs(bar30_tam.T_inv(1:4, 1)));      % normalization: pure surge X gives F_h = |X|
clear bar30_tam

depth_wrt_uuv = [-0.155; -0.015; 0.035];  % [m] sensor port relative to the vehicle origin, body FRD (M)
bar30_rx = depth_wrt_uuv(1); bar30_ry = depth_wrt_uuv(2); bar30_rz = depth_wrt_uuv(3);

if ~exist('sim_seed','var'), sim_seed = 1; end   % noise realization; the pressure noise uses seed sim_seed + 7
