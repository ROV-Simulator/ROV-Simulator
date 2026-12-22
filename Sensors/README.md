# Sensor Models for Localization

This folder adds Simulink models of the four sensors most commonly used for underwater vehicle localization to the ROV Simulator:

| Sensor | Modeled after | What the model reproduces |
|---|---|---|
| Doppler velocity log (DVL) | Water Linked A50 | per-beam Doppler noise, scale-factor error, bottom detection over terrain, beam loss and loss of bottom lock, altitude-dependent ping rate, measured dropout patterns |
| Ultra-short baseline (USBL) | Cerulean ROVL MK V | noise on time of flight, bearing and elevation (range-dependent, anisotropic position error), travel-time latency, fixed update period, maximum range |
| Depth sensor | Blue Robotics Bar30 | pressure noise, including the increase with thrust |
| IMU with AHRS | SYD Dynamics TM200 | accelerometer and gyroscope white noise, residual biases, thruster vibration, AHRS roll/pitch and integrated heading |

Noise is injected into the raw quantities each sensor measures (travel times, arrival angles, Doppler shifts, pressure), so error structures such as the anisotropic USBL error and partial DVL beam loss follow from the measurement principle. All parameters marked as measured were identified on a BlueROV2 and validated against independent pool recordings.

The models run on the true motion of the ROV Simulator [1] without changing `ROV_Simulation.slx`, so the existing results of the simulator are not affected. They only need four signals from a vehicle model (see [Inputs](#inputs)), so they can also be used with other Simulink vehicle models that provide them.

## Requirements

- MATLAB and Simulink (tested with R2026b); no other toolboxes are needed
- The ROV Simulator app from this repository, version 1.0.1 (`ROV_Simulator.mlappinstall`) or 1.2.0 (`ROV Simulator 2024a_1.mlappinstall`)

In MATLAB R2026b and later, the Virtual Reality blocks of the simulator (`VR Sink` and two `VR Tracer` blocks) no longer exist and have to be deleted from `ROV_Simulation.slx`, together with the line in its InitFcn callback that sets the world file of `VR Sink`. On Linux and macOS, the Windows-style paths `"Dependencies\Workspaces\..."` in the model callbacks and in `Dependencies/Functions/NoiseSelection.m` have to be replaced, e.g. by `fullfile(fileparts(which("ROV_Simulation.slx")), "Dependencies", "Workspaces", "Sensors.mat")`.

## Installation

1. Install the ROV Simulator app by opening its `.mlappinstall` file in MATLAB.
2. Download this repository (Code → Download ZIP) or clone it:
   ```
   git clone https://github.com/ROV-Simulator/ROV-Simulator.git
   ```
3. In MATLAB, go to the `Sensors` folder and run `setup_sensors`. It adds the required paths and checks that the simulator is installed.

## Quick start: sensors on a simulator run

```matlab
setup_sensors
truth = log_truth('ROV_Simulation');     % run the simulator and log its true motion
S = run_sensors(truth);                  % simulate all sensors on that motion
plot(S.dvl.t, S.dvl.d(:, 1:3))           % DVL velocity in the body frame
```

`log_truth` runs the simulator model unchanged (signal logging is switched on for this run only) and returns the true motion. `run_sensors` feeds that motion to the sensor models. Because the controller of the simulator uses the true state, the vehicle motion does not depend on the sensors, so the same motion can be reused for any number of sensor configurations or noise realizations.

To use a different noise realization, set `sim_seed` before calling `run_sensors`:

```matlab
sim_seed = 2;
S2 = run_sensors(truth);
```

## Using the blocks in your own model

1. Open `Sensors/library/uuv_sensors_lib.slx`.
2. Drag the sensor blocks you need into your model.
3. Connect the block inputs to the vehicle signals listed below.
4. Run `sensor_params` before the simulation, e.g. in the model's InitFcn callback.

### Inputs

All blocks use the notation of Fossen [2]: world frame North-East-Down (NED), body frame forward-right-down (FRD).

| Input | Content | In `ROV_Simulation.slx` |
|---|---|---|
| `eta` | pose [x y z φ θ ψ]: position in NED (m) and roll, pitch, yaw (rad) | output 1 of `Body2World` |
| `nu` | body velocities [u v w p q r] (m/s, rad/s) | output 1 of `Equation of Motion` |
| `nu_dot` | body accelerations, time derivative of `nu` | output 2 of `Equation of Motion` |
| `tau` | applied thrust [X Y Z K M N] (N, N m) | output 1 of `Thruster Dynamics` |

The main USBL output is what a USBL topside unit measures: slant range, bearing (from the transceiver's x axis, positive towards y) and elevation (positive downwards) of the transponder in the transceiver frame, as reported for example by the ROVL. `usbl_ned` converts this fix to a world position, assuming the transceiver pose is known exactly. Both refer to the transponder, not to the vehicle origin; the transponder is mounted 0.5 m above the origin by default (`usbl_tx_wrt_uuv` in `usbl_params.m`), and the transceiver sits on a surface vessel with pose `usv_pose_w`.

`tau` is used by the IMU and depth sensor for the thrust-dependent noise. The thruster allocation for this is read from the simulator (`Parameters/TAM.mat`).

### Outputs

Each output is a time series `S.<name>.t`, `S.<name>.d`. Sensors with irregular timing add a counter as the last column, which increases whenever a new measurement is produced; an estimator only has to compare it with its previous value to detect a new measurement.

| Output | Columns of `d` | Rate |
|---|---|---|
| `dvl` | vx vy vz in the body frame (m/s, NaN when flagged invalid), counter | 3–15 Hz, depends on altitude |
| `dvl_ranges` | slant range of each of the four beams (m) | with each ping |
| `imu` | specific force ax ay az (m/s²), angular rate ωx ωy ωz (rad/s), counter | 17.2 Hz |
| `ahrs_rp` | roll, pitch (rad), counter | 17.2 Hz |
| `heading` | AHRS heading (rad), counter | 17.2 Hz |
| `usbl` | slant range (m), bearing (rad), elevation (rad) of the transponder in the transceiver frame, counter | 1 Hz, latency = travel time |
| `usbl_ned` | the same fix converted to the transponder position in the world frame, NED (m), counter | as `usbl` |
| `pressure_pa` | absolute pressure (Pa) | 20 Hz |
| `depth_m` | depth converted from pressure (m) | 20 Hz |

## Parameters

All parameters are set in `Sensors/params/`: `dvl_params.m`, `usbl_params.m`, `bar30_params.m`, `imu_params.m`, loaded together by `sensor_params.m`. Values are commented with their source (datasheet, measured, assumed).

Common settings, defined in the workspace before `sensor_params` runs:

| Variable | Effect |
|---|---|
| `sim_seed` | noise realization (default 1) |
| `override_seabed_depth` | mean seabed depth for the DVL (m, default 50) |
| `override_roughness` | seabed roughness (m, default 1) |
| `override_water_density` | water density for the depth sensor (kg/m³, default 1025; 997 for fresh water) |

## Limitations

- The USBL update rate and dropouts were measured at short range (0.3–1.9 m) only; the range and angular noise are taken from the manufacturer's specifications, with the range noise checked in water at 1 m.
- Sensor biases were identified from still recordings; the warm-up of the gyroscope bias after power-on is not modeled.
- All parameters were identified in a pool at low speed (up to about 0.3 m/s).


## Contributor

Lisa Paul Magoti, Department of Energy, Aalborg University.

## Acknowledgment

This work was supported by the ABBA project, funded by the Danish Energy Technology Development and Demonstration Programme (EUDP).

## References

[1] M. von Benzon, F. F. Sørensen, E. Uth, J. Jouffroy, J. Liniger, S. Pedersen, "An Open-Source Benchmark Simulator: Control of a BlueROV2 Underwater Robot," *Journal of Marine Science and Engineering*, vol. 10, no. 12, 2022 (the simulator in this repository).

[2] T. I. Fossen, *Handbook of Marine Craft Hydrodynamics and Motion Control*, 2nd ed., Wiley, 2021.
