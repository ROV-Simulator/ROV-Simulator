%% IMU_PARAMS  IMU and AHRS model (SYD Dynamics TM200).
% The accelerometer and gyroscope measure specific force and angular rate in the body frame
% (FRD) at the vehicle origin, with white noise, residual biases and thruster vibration. The
% AHRS outputs roll and pitch from a complementary filter on the simulated IMU, and a heading
% obtained by integrating the gyroscope (the TM200 is used without magnetometer).
% Sources: D = datasheet, M = measured on our BlueROV2, A = assumed.

Ts_imu_tick = 1/17.2;    % [s] sample time: 17.2 Hz, the output rate configured on our vehicle (M)
                         % (the noise is given as a density, so the per-sample std follows from the rate)

% noise_imu: noise densities and biases
%  (1)     accelerometer white noise density [m/s^2/sqrt(Hz)] (M, static recordings of the installed sensor)
%  (2)     accelerometer x/y bias: not modeled (0). It is not specified for the TM200, it is removed
%          by a table calibration, and its residual cannot be identified on a floating vehicle.
%  (3)     gyroscope white noise density [rad/s/sqrt(Hz)] (M)
%  (4)     gyroscope bias after the start-up calibration, 1-sigma per axis, drawn once per run [rad/s] (M)
%  (5:7)   accelerometer vibration density per N of horizontal thrust F_h, body x y z [m/s^2/sqrt(Hz)/N] (M)
%  (8:10)  accelerometer vibration density per N of vertical thrust F_v (M)
%  (11:13) gyroscope vibration density per N of horizontal thrust [rad/s/sqrt(Hz)/N] (M);
%          z was identified on a run without heading control, as an active heading controller
%          adds yaw motion that is not sensor noise
%  (14:16) gyroscope vibration density per N of vertical thrust (M)
% The vibration adds white noise with std (d_h*F_h + d_v*F_v)/sqrt(dt) per axis. It was fitted to
% recordings at 5-15 N of thrust (horizontal densities on three sessions, vertical on one).
% Remove entries (5:16) to switch the vibration off.
noise_imu = [9.05e-3; 0; 4.27e-4; 6.5e-4; ...
             3.824e-3; 5.631e-3; 7.758e-3; ...
             1.233e-3; 2.031e-3; 2.757e-3; ...
             2.059e-4; 3.647e-4; 1.483e-4; ...
             5.778e-5; 1.336e-4; 1.154e-4];

% Optional per-run gyroscope bias, for replaying a recorded run: replaces the random bias of
% noise_imu(4) by a bias that goes linearly from b_start (t = 0) to b_end (t = T_run) and then
% stays constant. Values in the frame of the recorded IMU data (x forward, y left, z up); the
% block converts them to FRD. on = 0 (default): random bias from noise_imu(4).
gyro_bias_run = [0, 0 0 0, 0 0 0, 1];   % [on, b_start x y z (rad/s), b_end x y z (rad/s), T_run (s)]
if exist('override_gyro_bias_run', 'var'), gyro_bias_run = override_gyro_bias_run; end

% Accelerometer bias along gravity (z). Default (on = 0): the offset along gravity is removed by the
% start-up calibration, so the z bias starts at zero and then grows at a rate drawn once per run,
% uniformly up to accel_az_drift_max (M: always in the same direction in the still recordings).
% on = 1 replays a recorded run: linear from bz_start (t = 0) to bz_end (t = T_run), then constant,
% in the frame of the recorded data (z up, + = gravity reads too high).
accel_az_drift_max = 1.1e-3/60;  % [m/s^2 per s] (M: up to 1.1e-3 m/s^2 per minute)
accel_bias_run = [0, 0, 0, 1, accel_az_drift_max];   % [on, bz_start (m/s^2), bz_end (m/s^2), T_run (s), max z drift rate (m/s^3)]
if exist('override_accel_bias_run', 'var'), accel_bias_run = override_accel_bias_run; end
if numel(accel_bias_run) < 5, accel_bias_run(5) = accel_az_drift_max; end

% Heading: integrated yaw rate with the TM200's own raw gyroscope bias (which the start-up
% calibration of the vehicle does not remove from the AHRS heading)
heading_white = deg2rad(0.003);          % [rad] white noise (M)
heading_bias  = deg2rad(2.0);            % [rad] turn-on offset, uniform in +-heading_bias (D)
heading_rate  = 0.0044;                  % [rad/s] raw gyroscope bias in the heading, uniform in +-heading_rate
                                         % (M: largest value over several power cycles, up to ~15 deg/min)
heading_ksf   = 2/600;                   % scale-factor error, uniform in +-heading_ksf (D: 2 deg/min dynamic
                                         % drift at an assumed turn rate of 10 deg/s)
heading_noise = [heading_white heading_bias heading_rate heading_ksf];

% Roll and pitch: complementary filter on the simulated accelerometer and gyroscope, plus errors (D)
ahrs_tau_cf = 2;                                 % [s] crossover time constant
ahrs_rp_err = [deg2rad(0.5) deg2rad(0.64) 100];  % [turn-on bias max (rad), Gauss-Markov sigma (rad), correlation time (s)]

% Thruster allocation for the vibration noise: F_h and F_v are the sums of the absolute forces of
% the horizontal (1-4) and vertical (5-8) thrusters, f = T_inv*tau, normalized so that pure surge,
% sway or heave give the net force. A pure turn (net force zero) therefore also causes vibration.
imu_tam = load('TAM.mat'); imu_T_inv = imu_tam.T_inv; clear imu_tam
