%% DVL_PARAMS  Doppler velocity log model (Water Linked A50).
% Four-beam Janus DVL in X configuration. For each beam the slant range to the seabed is found
% by ray casting on the terrain below; beams without a seabed crossing are invalid. Noise is
% injected into the per-beam Doppler shift; the velocity is reconstructed by least squares over
% the valid beams (at least three needed) and rotated into the body frame. The update rate
% follows the A50 range modes, dropouts follow the patterns measured on our vehicle, and without
% bottom lock the DVL keeps sending reports that are flagged invalid.
% Sources: D = datasheet, M = measured on our BlueROV2, A = assumed.

Ts_dvl_tick = 0.01;      % [s] block update step for the timing logic
Frequency_t = 1000000;   % [Hz] carrier frequency (D)
dvl_sound_speed = 1500;  % [m/s]
dvl_wrt_uuv = [0; 0.095; 0.135; 0; 0; 0];   % DVL pose relative to the vehicle origin, body FRD [m, rad] (M)
beam_angle = deg2rad(22.5);                 % beam angle from the vertical (D)
azimuth_1 = deg2rad(45);                    % beam azimuths (D)
azimuth_2 = deg2rad(135);
azimuth_3 = deg2rad(225);
azimuth_4 = deg2rad(315);

max_altitude = 50;                          % [m] rated maximum altitude (D)
max_range = max_altitude/cos(beam_angle);   % [m] maximum slant range

% Timing and dropouts. dvl_timing is the parameter vector of the timing block; its entries 2-3
% (f_max, k_w) belong to an earlier timing rule and are no longer used by the block.
dvl_f_min = 4;           % [Hz] report rate without bottom lock (D)
dvl_f_max = 9.35;        % [Hz] (not used, see above)
dvl_k_w = (1/dvl_f_min)/(2*max_range/1500);  % (not used, see above)
dvl_T_per  = 10.04;      % [s] periodic outage: dvl_n_per consecutive reports invalid every 10.04 s, also at rest (M)
dvl_n_per  = 3;
dvl_rate_x = 0.24;       % [1/s] rate of additional outages while the horizontal speed exceeds dvl_v_x (M)
dvl_n_x    = 2;          % reports per additional outage (M)
dvl_v_x    = 0.05;       % [m/s]
dvl_timing = [dvl_f_min dvl_f_max dvl_k_w dvl_T_per dvl_n_per dvl_rate_x dvl_n_x dvl_v_x sim_seed];

% Update rate vs altitude: A50 range modes (D), 0.05-0.6 m 15 Hz | 0.3-3.0 m 10 Hz | 1.5-14 m 5-6 Hz |
% 7.7-36 m 7-8 Hz | 15 m to max 2-4 Hz. The modes overlap and the switching rule is not documented,
% so the model switches at the upper altitude of each mode and uses the mid values of the given
% rates. In the second mode the measured 9.35 Hz is used (M: one report every 107 ms at 0.7-0.9 m).
% The altitude is obtained from the two-way travel time of the beams.
dvl_modes = [0.6  3.0   14   36   inf;      % upper altitude of each range mode [m]
             15   9.35  5.5  7.5  3   ];    % update rate [Hz]
dvl_tof2alt = dvl_sound_speed/2*cos(beam_angle);   % two-way travel time of a slant beam -> altitude [m/s]

% Velocity noise and scale-factor error
% dvl_noise_pct: per-beam white noise as a fraction of |beam velocity| (M: identified while driving at
%   0.1-0.3 m/s), with a floor of the 0.1 mm/s velocity resolution (D), which reproduces the noise at rest.
% dvl_scale_max: scale-factor error, drawn once per run uniformly in +-dvl_scale_max (D: long-term accuracy
%   +-1.01 %), applied to all beam velocities.
dvl_noise_pct = 0.0536;
dvl_scale_max = 0.0101;
if exist('override_dvl_scale', 'var'), dvl_scale_max = override_dvl_scale; end

B_dvl = [ sin(beam_angle)*cos(azimuth_1), sin(beam_angle)*sin(azimuth_1), cos(beam_angle);   % beam unit vectors (rows)
   sin(beam_angle)*cos(azimuth_2), sin(beam_angle)*sin(azimuth_2), cos(beam_angle);
   sin(beam_angle)*cos(azimuth_3), sin(beam_angle)*sin(azimuth_3), cos(beam_angle);
   sin(beam_angle)*cos(azimuth_4), sin(beam_angle)*sin(azimuth_4), cos(beam_angle)];

% Seabed: depth map h(x, y) in the world frame (NED), 201 x 201 m grid with 1 m spacing (A).
% The terrain uses its own fixed random stream, so it is the same in every run and does not
% change the global random generator.
dvl_x_grid = -100:1:100;
dvl_y_grid = -100:1:100;
[dvl_Xg, dvl_Yg] = meshgrid(dvl_x_grid, dvl_y_grid);
dvl_seabed_depth = 50;   % [m] mean seabed depth
dvl_roughness    = 1;    % [m] standard deviation of the random terrain
if exist('override_seabed_depth', 'var'), dvl_seabed_depth = override_seabed_depth; end
if exist('override_roughness', 'var'), dvl_roughness = override_roughness; end
dvl_Zg = dvl_seabed_depth + dvl_roughness*randn(RandStream('mt19937ar', 'Seed', 1), size(dvl_Xg));
clear dvl_Xg dvl_Yg
