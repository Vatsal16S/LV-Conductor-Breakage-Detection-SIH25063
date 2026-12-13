% MATLAB Simulation of a Conductor Line Fault Detection System
% -----------------------------------------------------------
% This script simulates an STM32-based node monitoring a conductor line.
% It uses data from current, voltage, and accelerometer sensors to
% calculate a weighted fault score. If the score exceeds a threshold,
% a fault is declared and its GPS location is logged.
%
% Author: Gemini AI
% Date:   September 16, 2025
% CORRECTION: Fixed ylabel syntax for yyaxis plot.

%% 1. System and Simulation Setup
clear; clc; close all;

fprintf('Starting conductor line fault detection simulation...\n');

% --- Simulation Parameters ---
simulation_time_sec = 120;       % Total simulation time in seconds
sample_rate_hz = 500;            % Higher sample rate to capture fast events
dt = 1/sample_rate_hz;           % Time step
t = 0:dt:simulation_time_sec;    % Time vector
num_samples = length(t);

% --- Node Definition ---
% Location of the sensor node on the conductor line (e.g., near Aundh, Pune)
node_location.Lat = 18.5583;
node_location.Lon = 73.8063;

% --- Fault Detection Parameters ---
% Weights for each sensor metric. Higher weight = more importance.
weights.current_deviation = 0.45; % High importance
weights.voltage_deviation = 0.25; % Medium importance
weights.accel_disturbance = 0.30; % High importance for physical breaks
FAULT_THRESHOLD = 1.5;            % If weighted score exceeds this, a fault is triggered.

%% 2. Sensor Data Generation with Fault Event

% --- Normal Operating Conditions ---
normal_voltage = 230; % Volts (AC RMS)
normal_current = 50;  % Amps
g = 9.81;             % Gravity

% Generate baseline data with noise
voltage = normal_voltage + 2 * randn(1, num_samples);
current = normal_current + 1.5 * randn(1, num_samples);
ax = 0.1 * randn(1, num_samples);
ay = 0.1 * randn(1, num_samples);
az = g + 0.1 * randn(1, num_samples); % Z-axis sees gravity

% --- Simulate the "Conductor Line Break" Fault ---
fault_time_sec = 75;
fault_idx = round(fault_time_sec * sample_rate_hz);

fprintf('Simulating a line break fault at t = %.1f seconds.\n', fault_time_sec);

% At the fault time, the line breaks:
% Current and Voltage drop to zero
current(fault_idx:end) = 0.01 * randn(1, num_samples - fault_idx + 1);
voltage(fault_idx:end) = 0.01 * randn(1, num_samples - fault_idx + 1);

% The physical break causes a massive, short-lived shock/vibration
shock_duration_idx = round(0.2 * sample_rate_hz); % A 200ms shock
shock_end_idx = fault_idx + shock_duration_idx;
shock_signal = 30 * randn(1, shock_duration_idx + 1); % Large random shock
ax(fault_idx:shock_end_idx) = ax(fault_idx:shock_end_idx) + shock_signal;
ay(fault_idx:shock_end_idx) = ay(fault_idx:shock_end_idx) + shock_signal;
az(fault_idx:shock_end_idx) = az(fault_idx:shock_end_idx) + shock_signal - g; % briefly overcomes gravity

% --- GPS Data Simulation ---
% GPS data is stable, used only for location reporting
lat = ones(1, num_samples) * node_location.Lat + 0.000005 * randn(1, num_samples);
lon = ones(1, num_samples) * node_location.Lon + 0.000005 * randn(1, num_samples);

%% 3. On-line Fault Detection Algorithm
fprintf('Running fault detection algorithm...\n');

fault_score = zeros(1, num_samples);
fault_detected = false;
fault_detection_time = -1;
fault_location = struct('Lat', [], 'Lon', []);

for i = 2:num_samples % Start from 2 to calculate derivatives
    % --- Calculate deviation metrics for each sensor ---
    
    % Metric 1: Current Deviation (normalized)
    metric_current = abs(current(i) - normal_current) / normal_current;
    
    % Metric 2: Voltage Deviation (normalized)
    metric_voltage = abs(voltage(i) - normal_voltage) / normal_voltage;
    
    % Metric 3: Accelerometer Disturbance
    accel_mag = sqrt(ax(i)^2 + ay(i)^2 + az(i)^2);
    metric_accel = abs(accel_mag - g) / g; % Normalized shock value

    % --- Calculate Final Weighted Fault Score ---
    fault_score(i) = (weights.current_deviation * metric_current) + ...
                     (weights.voltage_deviation * metric_voltage) + ...
                     (weights.accel_disturbance * metric_accel);

    % --- Check for Fault Trigger ---
    if ~fault_detected && (fault_score(i) > FAULT_THRESHOLD)
        fault_detected = true;
        fault_detection_time = t(i);
        fault_location.Lat = lat(i);
        fault_location.Lon = lon(i);
        
        fprintf('!!! FAULT DETECTED !!!\n');
        fprintf('Time: %.2f seconds\n', fault_detection_time);
        fprintf('Location: Lat %.4f, Lon %.4f\n', fault_location.Lat, fault_location.Lon);
    end
end

%% 4. Visualization of Results
figure('Name', 'Conductor Fault Detection Analysis', 'NumberTitle', 'off', 'WindowState', 'maximized');

% Plot 1: Electrical Sensor Readings (Voltage and Current)
% --- THIS BLOCK CONTAINS THE CORRECTION ---
subplot(3, 1, 1);
% Activate the left y-axis for the current
yyaxis left;
plot(t, current, 'r', 'DisplayName', 'Current (A)');
ylabel('Current (A)'); % Corrected syntax
ax_h = gca;
ax_h.YColor = 'r'; % Set axis color to match line color

% Activate the right y-axis for the voltage
yyaxis right;
plot(t, voltage, 'b', 'DisplayName', 'Voltage (V)');
ylabel('Voltage (V)'); % Corrected syntax
ax_h.YColor = 'b'; % Set axis color to match line color

title('Electrical Sensor Readings');
xlabel('Time (s)');
xline(fault_time_sec, '--k', 'Line Break', 'LineWidth', 2);
grid on;
legend('show');
% --- END OF CORRECTION ---

% Plot 2: Mechanical Sensor (Accelerometer)
subplot(3, 1, 2);
hold on;
plot(t, ax, 'DisplayName', 'Accel X');
plot(t, ay, 'DisplayName', 'Accel Y');
plot(t, az, 'DisplayName', 'Accel Z');
hold off;
title('3-Axis Accelerometer Reading');
xlabel('Time (s)');
ylabel('Acceleration ($m/s^2$)','Interpreter','latex');
xline(fault_time_sec, '--k', 'Physical Shock', 'LineWidth', 2);
grid on;
legend('show');

% Plot 3: Fault Score and Threshold
subplot(3, 1, 3);
plot(t, fault_score, 'm', 'LineWidth', 2, 'DisplayName', 'Fault Score');
hold on;
yline(FAULT_THRESHOLD, '--r', 'Fault Threshold', 'LineWidth', 2);
if fault_detected
    xline(fault_detection_time, '-.g', 'Fault Detected', 'LineWidth', 2);
end
hold off;
title('Calculated Fault Score');
xlabel('Time (s)');
ylabel('Weighted Score (Arbitrary Units)');
grid on;
legend('show');
ylim([0, FAULT_THRESHOLD * 2]); % Set y-axis for better visibility

% Overall Title with summary
if fault_detected
    summary_title = sprintf('FAULT DETECTED at t=%.2fs | Location: %.4f, %.4f', ...
        fault_detection_time, fault_location.Lat, fault_location.Lon);
else
    summary_title = 'No Fault Detected During Simulation';
end
sgtitle(summary_title, 'FontSize', 16, 'FontWeight', 'bold', 'Color', 'red');