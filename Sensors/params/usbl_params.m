%% USBL_PARAMS  USBL model (Cerulean ROVL MK V).
% The transceiver is mounted on a surface vessel (USV), the transponder on the vehicle.
% Noise is injected into the raw quantities: time of flight (range), bearing and elevation.
% The block outputs the noisy slant range, bearing and elevation in the transceiver frame
% ('usbl') and the same fix converted to the world frame ('usbl_ned'). No fix is produced
% beyond the rated range of 300 m. Each fix is released after the acoustic travel time.
% Frames: world NED; poses are [x y z roll pitch yaw] in m and rad.
% Sources: D = datasheet, M = measured on our BlueROV2, A = assumed.

Ts_usbl_tick    = 0.01;                    % [s] block update step for the timing logic
usbl_sound_speed = 1500;                   % [m/s]
T_usbl          = 1;                       % [s] ping period (M: 1.000 Hz in water; specified 1-5 Hz)
usv_pose_w      = [0; 0; -0.5; 0; 0; 0];   % pose of the surface vessel in the world frame (A); assumed exactly known
usbl_rx_wrt_usv = [0; 0; 0.5; 0; 0; 0];    % transceiver pose relative to the vessel (A): at the water surface
usbl_tx_wrt_uuv = [0; 0; -0.5; 0; 0; 0];   % transponder pose relative to the vehicle origin, body FRD (A): 0.5 m above

% Fix noise (D: Cerulean documentation, "Accuracy expectations": angular accuracy typically 2 deg
% between the two units, which is distinct from the 0.1 deg angular resolution; slant range
% resolution 0.1 m). In-water check at 1 m range (same pool): measured spread 0.054 m, below
% this value (readings at the 0.1 m resolution); a constant range offset is not modeled.
% Heading and position errors of the vessel (compass, GNSS) belong to the vessel pose and are
% not part of this model.
usbl_angle_sd = deg2rad(2);   % [rad] 1-sigma, bearing and elevation, independent of range
usbl_range_sd = 0.1;          % [m] 1-sigma slant range (applied as time-of-flight noise)

% Dropouts (M: 307 pings in water at 0.3-1.9 m slant range, 1 Hz: 33 missed = 10.7 %, in 19
% outages of 1-5 pings, mean 1.74). A ping that is not part of an outage starts one with
% probability p_start; the outage then lasts mean_len pings on average (geometric length).
% A dropped ping gives no fix and does not increase the counter. Measured at short range
% only; the dropout rate at longer range is not known. Set p_start = 0 to switch dropouts off.
usbl_dropout = [0.065, 1.74];   % [p_start per ping, mean outage length in pings]
