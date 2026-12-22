function S = run_sensors(truth)
%RUN_SENSORS  Simulate all sensors (uuv_sensors_lib) on a given motion.
%   S = run_sensors(truth)
%   truth: struct with t (N x 1, s) and eta, nu, nu_dot, tau (N x 6 each), e.g. from
%   log_truth (benchmark run) or built from a measured/ideal path.
%   Parameters come from sensor_params.m (base workspace; set sim_seed or override_*
%   there first). Optional base variable sensor_overrides (char): code run after sensor_params,
%   e.g. 'noise_imu(5:16) = 0;' to switch one error source off. Returns S.<output>.t / .d for every sensor output
%   (dvl, dvl_ranges, imu, ahrs_rp, heading, usbl, pressure_pa, depth_m).
M = 'sensor_replay';
evalin('base', 'sensor_params;');
if evalin('base', 'exist(''sensor_overrides'', ''var'')')   % optional: MATLAB code run after sensor_params (tests)
    evalin('base', 'eval(sensor_overrides);');
end
[t, i] = unique(truth.t(:), 'last');
f = {'eta','nu','nu_dot','tau'};
for k = 1:numel(f)
    X = truth.(f{k}); assignin('base', ['truth_' f{k}], [t, X(i,:)]);
end
assignin('base', 'truth_T', t(end));
load_system(M);
out = sim(M, 'CaptureErrors', 'on');
if ~isempty(out.ErrorMessage), error('run_sensors: %s', out.ErrorMessage); end
S = struct(); Y = out.yout;
for k = 1:Y.numElements
    e = Y.getElement(k); v = e.Values;
    S.(matlab.lang.makeValidName(e.Name)) = struct('t', v.Time, 'd', rows(v.Data, numel(v.Time)));
end
end

function X = rows(D, n)
% time along the first dimension: Simulink stores [n x k] or [k x 1 x n]
if size(D, 1) == n && ndims(D) == 2, X = D; else, X = reshape(D, [], n).'; end
end
