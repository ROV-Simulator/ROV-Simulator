function setup_sensors
%SETUP_SENSORS  Add the UUV sensor models to the MATLAB path and check that the
%   BlueROV2 benchmark simulator (von Benzon et al.) is installed.
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'library'), fullfile(root, 'params'), fullfile(root, 'replay'));
missing = {};
if isempty(which('ROV_Simulation.slx')), missing{end+1} = 'ROV_Simulation.slx'; end
if isempty(which('TAM.mat')), missing{end+1} = 'TAM.mat (thruster allocation)'; end
if ~isempty(missing)
    error('setup_sensors:benchmark', ['The BlueROV2 benchmark simulator was not found on the MATLAB path ' ...
        '(missing: %s). Install it first, then run setup_sensors again.'], strjoin(missing, ', '));
end
fprintf('UUV sensor models ready. Benchmark found at %s\n', fileparts(which('ROV_Simulation.slx')));
end
