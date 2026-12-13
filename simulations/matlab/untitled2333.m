% MATLAB Simulation for an STM32-based Sensor System
% ---------------------------------------------------
% This script simulates the data stream from an STM32 microcontroller
% connected to a voltage sensor, current sensor, 3-axis accelerometer,
% and a NEO-6M GPS module.
%
% Author: Gemini AI
% Date:   September 16, 2025

%% 1. Simulation Setup
clear; clc; close all;

fprintf('Starting STM32 sensor data simulation...\n');

% Simulation parameters
simulation_time_sec = 120;       % Total simulation time in seconds
sample_rate_hz = 100;            % Main sampling frequency in Hz (for ADC and IMU)
dt = 1/sample_rate_hz;           % Time step
t = 0:dt:simulation_time_sec;    % Time vector
num_samples = length(t);

%% 2. Sensor Data Generation

% --- Voltage Sensor Simulation ---
% Simulates a battery voltage, e.g., a 3S LiPo battery (12.6V fully charged)
% The voltage slowly decreases over time with some noise.
v_initial = 12.6; % Volts
v_final = 11.1;   % Volts
voltage_noise_std = 0.05; % Standard deviation of noise
% Create a linear discharge curve with added Gaussian noise
voltage = linspace(v_initial, v_final, num_samples) + voltage_noise_std * randn(1, num_samples);

% --- Current Sensor Simulation ---
% Simulates a system with a base current draw and occasional high-current events
% (e.g., a motor spinning up).
base_current = 0.15; % Amps (STM32 and sensors)
current_noise_std = 0.02; % Amps
current = base_current + current_noise_std * randn(1, num_samples);

% Add a high-current event (e.g., motor runs from t=20s to t=35s)
event1_start_idx = round(20 * sample_rate_hz);
event1_end_idx = round(35 * sample_rate_hz);
event1_current = 5.0; % Amps
event1_noise = 0.5;
current(event1_start_idx:event1_end_idx) = event1_current + event1_noise * randn(1, event1_end_idx - event1_start_idx + 1);

% Add a second, shorter event (from t=80s to t=85s)
event2_start_idx = round(80 * sample_rate_hz);
event2_end_idx = round(85 * sample_rate_hz);
event2_current = 3.5; % Amps
event2_noise = 0.3;
current(event2_start_idx:event2_end_idx) = event2_current + event2_noise * randn(1, event2_end_idx - event2_start_idx + 1);

% --- 3-Axis Accelerometer Simulation (e.g., MPU-6050) ---
% Simulates a device that is mostly stationary but experiences some events.
% Units are in m/s^2.
g = 9.81; % Acceleration due to gravity
accel_noise_std = 0.1; % m/s^2

% Initialize with device lying flat (Z-axis sees gravity)
ax = 0 + accel_noise_std * randn(1, num_samples);
ay = 0 + accel_noise_std * randn(1, num_samples);
az = g + accel_noise_std * randn(1, num_samples);

% Add a "shake" event along the X-axis (from t=50s to t=55s)
shake_start_idx = round(50 * sample_rate_hz);
shake_end_idx = round(55 * sample_rate_hz);
shake_time = t(shake_start_idx:shake_end_idx) - t(shake_start_idx);
ax(shake_start_idx:shake_end_idx) = ax(shake_start_idx:shake_end_idx) + 4 * sin(2*pi*5*shake_time); % 5 Hz shake

% Add a "tap" event on the Y-axis (a sharp impulse around t=95s)
tap_idx = round(95 * sample_rate_hz);
ay(tap_idx-5:tap_idx+5) = ay(tap_idx-5:tap_idx+5) + 6;

% --- NEO-6M GPS Module Simulation ---
% GPS updates are slow (typically 1 Hz). We'll simulate a slow-moving object.
gps_update_rate_hz = 1;
gps_samples_to_hold = round(sample_rate_hz / gps_update_rate_hz);

% Pre-allocate arrays
lat = zeros(1, num_samples);
lon = zeros(1, num_samples);
alt = zeros(1, num_samples);
sats = zeros(1, num_samples);

% Starting position (Pune, India)
current_lat = 18.5204;
current_lon = 73.8567;
current_alt = 560; % meters
current_sats = 8;

lat_drift = 0.000005; % Simulates movement/drift
lon_drift = 0.000005;
alt_drift = 0.5; % meters

for i = 1:num_samples
    % Check if it's time for a GPS update
    if mod(i-1, gps_samples_to_hold) == 0 && i > 1
        % Update values to simulate movement and signal variation
        current_lat = current_lat + (rand - 0.45) * lat_drift;
        current_lon = current_lon + (rand - 0.45) * lon_drift;
        current_alt = current_alt + (rand - 0.5) * alt_drift;
        current_sats = randi([7, 11]); % Number of satellites varies
    end
    % Assign the current (held) value
    lat(i) = current_lat;
    lon(i) = current_lon;
    alt(i) = current_alt;
    sats(i) = current_sats;
end

fprintf('Simulation data generated. Now plotting results...\n');

%% 3. Visualization of Sensor Data
figure('Name', 'STM32 Sensor Simulation', 'NumberTitle', 'off', 'WindowState', 'maximized');

% Plot 1: Voltage Sensor
subplot(3, 2, 1);
plot(t, voltage, 'b');
title('Voltage Sensor Reading');
xlabel('Time (s)');
ylabel('Voltage (V)');
grid on;
ylim([v_final-0.5, v_initial+0.5]);

% Plot 2: Current Sensor
subplot(3, 2, 2);
plot(t, current, 'r');
title('Current Sensor Reading');
xlabel('Time (s)');
ylabel('Current (A)');
grid on;

% Plot 3: 3-Axis Accelerometer
subplot(3, 2, 3);
hold on;
plot(t, ax, 'LineWidth', 1);
plot(t, ay, 'LineWidth', 1);
plot(t, az, 'LineWidth', 1);
hold off;
title('3-Axis Accelerometer Reading');
xlabel('Time (s)');
ylabel('Acceleration ($m/s^2$)','Interpreter','latex');
legend('X-axis', 'Y-axis', 'Z-axis');
grid on;

% Plot 4: GPS Altitude and Number of Satellites
subplot(3, 2, 4);
yyaxis left;
plot(t, alt, 'k-', 'LineWidth', 1.5);
ylabel('Altitude (m)');
ylim([min(alt)-5, max(alt)+5]);

yyaxis right;
plot(t, sats, 'm:');
ylabel('Number of Satellites');
ylim([0, 15]);

title('GPS Altitude & Satellite Count');
xlabel('Time (s)');
grid on;
legend('Altitude', '# Satellites');

% Plot 5: GPS Latitude vs. Time
subplot(3, 2, 5);
plot(t, lat, 'Color', [0, 0.5, 0]);
title('GPS Latitude');
xlabel('Time (s)');
ylabel('Latitude (degrees)');
grid on;
% Use sprintf to format the y-axis labels for better readability
ytickformat('%.4f');

% Plot 6: GPS Longitude vs. Time
subplot(3, 2, 6);
plot(t, lon, 'Color', [0.5, 0.2, 0]);
title('GPS Longitude');
xlabel('Time (s)');
ylabel('Longitude (degrees)');
grid on;
ytickformat('%.4f');

sgtitle('Simulation of STM32 with Multiple Sensors', 'FontSize', 16, 'FontWeight', 'bold');

fprintf('Plotting complete.\n');