function truth = log_truth(model, stopTime)
%LOG_TRUTH  Run a vehicle model and return its true motion for run_sensors.
%   truth = log_truth('ROV_Simulation')        - original benchmark, default stop time
%   truth = log_truth('ROV_Simulation', 60)
%   The model file is NOT changed: logging is switched on for this run only.
%   truth.t (N x 1); truth.eta [N E D phi theta psi], truth.nu [u v w p q r],
%   truth.nu_dot [u_d .. r_d], truth.tau [X Y Z K M N] applied thrust (N x 6 each).
%   Signals: 'Body2World' out 1 (eta), 'Equation of Motion' out 1/2 (nu, nu_dot),
%   'Thruster Dynamics' out 1 (tau), as in ROV_Simulator 1.0.1 (von Benzon et al.).
if nargin < 1 || isempty(model), model = 'ROV_Simulation'; end
load_system(model);
src = {'eta','Body2World',1; 'nu','Equation of Motion',1; 'nu_dot','Equation of Motion',2; 'tau','Thruster Dynamics',1};
ph = zeros(size(src,1),1); old = cell(size(src,1),3);
for i = 1:size(src,1)
    p = get_param([model '/' src{i,2}],'PortHandles'); ph(i) = p.Outport(src{i,3});
    old(i,:) = {get_param(ph(i),'DataLogging'), get_param(ph(i),'DataLoggingNameMode'), get_param(ph(i),'DataLoggingName')};
    set_param(ph(i),'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',['truth_' src{i,1}]);
end
cleanup = onCleanup(@() restore(ph, old));
args = {'SignalLogging','on','SignalLoggingName','logsout_truth','CaptureErrors','on'};
if nargin >= 2, args = [args {'StopTime', num2str(stopTime)}]; end
out = sim(model, args{:});
if ~isempty(out.ErrorMessage), error('log_truth: %s', out.ErrorMessage); end
L = out.logsout_truth; truth = struct();
for i = 1:size(src,1)
    v = L.getElement(['truth_' src{i,1}]).Values;
    [t, X] = flatten(v);
    if i == 1, truth.t = t; else, X = interp1(uniqueT(t), X(uniqueI(t),:), truth.t); end
    truth.(src{i,1}) = X;
end
truth.model = model;
end

function [t, X] = flatten(v)
if isa(v, 'timeseries'), t = v.Time; X = rows(v.Data, numel(t)); return; end
f = fieldnames(v); t = v.(f{1}).Time; X = zeros(numel(t), numel(f));
for k = 1:numel(f), X(:,k) = reshape(v.(f{k}).Data, [], 1); end
end
function X = rows(D, n)
if size(D, 1) == n && ndims(D) == 2, X = D; else, X = reshape(D, [], n).'; end
end
function t = uniqueT(t), [t, ~] = unique(t, 'last'); end
function i = uniqueI(t), [~, i] = unique(t, 'last'); end
function restore(ph, old)
for i = 1:numel(ph)
    try, set_param(ph(i),'DataLogging',old{i,1},'DataLoggingNameMode',old{i,2},'DataLoggingName',old{i,3}); catch, end
end
end
