%% SENSOR_PARAMS  Parameters of all sensor models in uuv_sensors_lib.
% Run this before simulating a model that contains the sensor blocks (run_sensors calls it).
% The files are run in the order they depend on each other. To change a default, set
% sim_seed or an override_* variable in the base workspace before calling this script
% (see the README for the list).
%
% Sources of the values: D = datasheet, M = measured on our BlueROV2, A = assumed.

bar30_params;   % also sets sim_seed = 1 if it is not defined
dvl_params;
usbl_params;
imu_params;
