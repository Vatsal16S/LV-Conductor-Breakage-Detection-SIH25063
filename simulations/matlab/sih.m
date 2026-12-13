%% LV Line Monitoring with Voltage, Current & GPS Sensor Fusion
% Author: ChatGPT
% Description: Simulates LV conductor line with sensors and GPS-based fusion

clear; clc; close all;

%% Simulation parameters
fs = 8000;            % Sampling frequency (Hz)
t_end = 0.2;          % Simulation time (s)
t = (0:1/fs:t_end)';  % Time vector

f = 50;               % Grid frequency (Hz)
Vrms = 230;           % Voltage RMS (V)
Irms = 10;            % Current RMS (A)
phi = -30*pi/180;     % Power factor angle (lagging)

%% Generate ideal signals
v = sqrt(2)*Vrms*sin(2*pi*f*t);          % Voltage waveform
i = sqrt(2)*Irms*sin(2*pi*f*t + phi);    % Current waveform

%% Add sensor noise (simulate real sensors)
v_meas = v + 0.5*randn(size(v));         % Voltage + noise
i_meas = i + 0.05*randn(size(i));        % Current + noise

%% GPS Simulation
% 1 Hz PPS pulse with small jitter
gps_pps = square(2*pi*1*t);                     % PPS pulse
gps_jitter = 1e-4*randn(size(t));               % ~100 µs jitter
gps_time = t + gps_jitter;                      % GPS timestamped time

%% Feature Extraction (1 cycle = 20 ms window at 50Hz)
Ncycle = round(fs/f);  % Samples per cycle
Vrms_est = sqrt(movmean(v_meas.^2,Ncycle));
Irms_est = sqrt(movmean(i_meas.^2,Ncycle));

% Instantaneous power
p_inst = v_meas .* i_meas;

% Average Active Power (moving window)
P_avg = movmean(p_inst,Ncycle);

% Reactive Power estimate (Hilbert method)
i90 = imag(hilbert(i_meas)); % 90° shifted current
Q_inst = v_meas .* i90;
Q_avg = movmean(Q_inst,Ncycle);

% Apparent Power
S_est = Vrms_est .* Irms_est;

% Power Factor
PF_est = P_avg ./ S_est;

%% Sensor Fusion Logic (simple fault detection)
% If Voltage sag (>20% drop) AND Current spike (>20% increase) → Fault
V_threshold = 0.8*Vrms;
I_threshold = 1.2*Irms;
fault_detected = (Vrms_est < V_threshold) & (Irms_est > I_threshold);

%% Plot results
figure;

subplot(3,1,1);
plot(t,v_meas,'b',t,i_meas,'r');
title('Voltage & Current with Sensor Noise'); grid on;
xlabel('Time (s)'); ylabel('Amplitude');
legend('Voltage (V)','Current (A)');

subplot(3,1,2);
plot(t,P_avg,'k',t,Q_avg,'m',t,S_est,'g');
title('Power Estimates (Sensor Fusion Features)'); grid on;
xlabel('Time (s)'); ylabel('Power (W/var/VA)');
legend('Active P','Reactive Q','Apparent S');

subplot(3,1,3);
plot(t,PF_est,'b');
hold on; plot(t,fault_detected*max(PF_est),'r','LineWidth',2);
title('Power Factor & Fault Detection'); grid on;
xlabel('Time (s)'); ylabel('PF');
legend('Power Factor','Fault Detection Event');

%% Display GPS-timestamped event
event_idx = find(fault_detected,1);
if ~isempty(event_idx)
    fprintf('⚡ Fault detected at GPS time: %.6f s\n', gps_time(event_idx));
else
    fprintf('✅ No fault detected in simulation.\n');
end