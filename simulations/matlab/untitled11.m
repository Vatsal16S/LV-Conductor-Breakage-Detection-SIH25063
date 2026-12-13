%% stm32_sensor_sim.m
% Simulation of STM32 sensors: Voltage, Current, NEO-6M GPS, 3-axis Accelerometer
% Generates synthetic data, performs simple detection, and plots results.

clear; close all; clc;

%% Simulation parameters
fs = 50;               % sample rate (Hz)
T = 120;               % total time (s)
t = (0:1/fs:T-1/fs)';  % time vector
N = length(t);

rng(0); % reproducible

%% 1) Voltage sensor (e.g., battery / system voltage)
V_nom = 12.0; 
V_noise = 0.03*randn(N,1);
% baseline with small ripple and occasional spikes/dips
V = V_nom + 0.2*sin(2*pi*0.5*t) + V_noise;
% Insert occasional spikes and dips
idx_spike = randi([fs*5, N-fs*5], 6,1); % random events
for k=1:length(idx_spike)
    len = randi([round(fs*0.2), round(fs*2)]); % duration 0.2-2s
    if rand < 0.6
        V(idx_spike(k):min(N, idx_spike(k)+len)) = V(idx_spike(k):min(N, idx_spike(k)+len)) + (1.5 + rand*2); % spike
    else
        V(idx_spike(k):min(N, idx_spike(k)+len)) = V(idx_spike(k):min(N, idx_spike(k)+len)) - (1 + rand*2); % dip
    end
end

%% 2) Current sensor (amps)
I_base = 1.2 + 0.5*sin(2*pi*0.2*t); % baseline varying load
I_noise = 0.05*randn(N,1);
I = I_base + I_noise;
% occasional current surges
idx_surge = randi([fs*5, N-fs*5], 5,1);
for k=1:length(idx_surge)
    len = randi([round(fs*0.1), round(fs*1)]); % 0.1-1s
    I(idx_surge(k):min(N, idx_surge(k)+len)) = I(idx_surge(k):min(N, idx_surge(k)+len)) + (3 + rand*4);
end

%% 3) 3-axis accelerometer (g)
% small vibrations + occasional motion/shock events
ax = 0.02*randn(N,1) + 0.02*sin(2*pi*10*t);
ay = 0.02*randn(N,1) + 0.02*sin(2*pi*7*t);
az = 1 + 0.02*randn(N,1) + 0.02*sin(2*pi*5*t); % include gravity approx 1g
% Insert spikes
idx_acc = randi([fs*3, N-fs*3], 6,1);
for k=1:length(idx_acc)
    len = randi([round(fs*0.02), round(fs*0.5)]); % short shock
    ax(idx_acc(k):min(N, idx_acc(k)+len)) = ax(idx_acc(k):min(N, idx_acc(k)+len)) + (0.5 + rand*2).*sign(randn);
    ay(idx_acc(k):min(N, idx_acc(k)+len)) = ay(idx_acc(k):min(N, idx_acc(k)+len)) + (0.5 + rand*2).*sign(randn);
    az(idx_acc(k):min(N, idx_acc(k)+len)) = az(idx_acc(k):min(N, idx_acc(k)+len)) + (0.5 + rand*2).*sign(randn);
end
acc_mag = sqrt(ax.^2 + ay.^2 + (az-1).^2); % magnitude of motion excluding gravity bias approx

%% 4) NEO-6M GPS (latitude, longitude, altitude)
% Simulate a simple path: moving east then north, with occasional fix loss (NaN)
lat0 = 28.6139; lon0 = 77.2090; % example: New Delhi approx
% small movement: 0.00001 degrees per second ~ ~1.11m/s
lat = lat0 + cumsum( (1.0e-5).* (0.2*sin(2*pi*0.01*t) + 0.5) .* (1/fs) );
lon = lon0 + cumsum( (1.2e-5).* (0.3*cos(2*pi*0.008*t) + 0.5) .* (1/fs) );
alt = 215 + 0.5*sin(2*pi*0.005*t) + 0.5*randn(N,1);

% Insert GPS fix loss periods (NaNs)
gps_loss = false(N,1);
gps_fault_idx = [round(N*0.2), round(N*0.55), round(N*0.8)];
for i=1:length(gps_fault_idx)
    len = randi([round(fs*2), round(fs*8)]); % 2-8s loss
    s = gps_fault_idx(i);
    gps_loss(s:min(N,s+len)) = true;
end
lat(gps_loss) = NaN; lon(gps_loss) = NaN; alt(gps_loss) = NaN;

%% Detection thresholds
V_over = 14; V_under = 10; % volts
I_over = 5.0;            % amps
acc_thresh = 0.8;        % g (motion magnitude)
gps_fix_loss = isnan(lat);

% events
ev_V_over = find(V > V_over);
ev_V_under = find(V < V_under);
ev_I_over = find(I > I_over);
ev_acc = find(acc_mag > acc_thresh);
ev_gps_loss = find(gps_fix_loss);

%% Plotting
fprintf('Plotting... (%d samples @ %.1f Hz)\n', N, fs);

% 1) Voltage plot
figure('Name','Voltage Sensor','NumberTitle','off');
plot(t, V, 'LineWidth', 1.2); hold on;
if ~isempty(ev_V_over)
    plot(t(ev_V_over), V(ev_V_over),'r.','MarkerSize',10);
end
if ~isempty(ev_V_under)
    plot(t(ev_V_under), V(ev_V_under),'m.','MarkerSize',10);
end
xlabel('Time (s)'); ylabel('Voltage (V)'); grid on;
title('Voltage Sensor Readings');
legend('Voltage','Over-voltage','Under-voltage','Location','best');

% 2) Current plot
figure('Name','Current Sensor','NumberTitle','off');
plot(t, I, 'LineWidth', 1.2); hold on;
if ~isempty(ev_I_over)
    plot(t(ev_I_over), I(ev_I_over),'r.','MarkerSize',10);
end
xlabel('Time (s)'); ylabel('Current (A)'); grid on;
title('Current Sensor Readings');
legend('Current','Over-current','Location','best');

% 3) Accelerometer plots
figure('Name','Accelerometer','NumberTitle','off','Position',[50 50 1000 600]);
subplot(4,1,1);
plot(t, ax); ylabel('Ax (g)'); grid on; title('Accel X');
subplot(4,1,2);
plot(t, ay); ylabel('Ay (g)'); grid on; title('Accel Y');
subplot(4,1,3);
plot(t, az); ylabel('Az (g)'); grid on; title('Accel Z');
subplot(4,1,4);
plot(t, acc_mag,'LineWidth',1.2); hold on;
if ~isempty(ev_acc)
    plot(t(ev_acc), acc_mag(ev_acc),'r.','MarkerSize',6);
end
ylabel('Motion mag (g)'); xlabel('Time (s)'); grid on;
title('Accel motion magnitude and detected spikes');

% 4) GPS plots
% lat vs lon path
figure('Name','GPS Path','NumberTitle','off');
subplot(2,1,1);
plot(lon, lat, '-o','MarkerSize',2,'LineWidth',0.8); hold on;
% highlight points where GPS lost (skip NaNs when plotting)
plot(lon(gps_loss), lat(gps_loss),'rx','MarkerSize',8);
xlabel('Longitude'); ylabel('Latitude'); grid on;
title('GPS Path (lat vs lon)');
axis equal;

% lat/long over time
subplot(2,1,2);
plot(t, lat,'LineWidth',1.1); hold on;
plot(t, lon,'LineWidth',1.1);
plot(t(gps_loss), zeros(sum(gps_loss),1)+nan,'rx'); % purely to show on legend
xlabel('Time (s)'); ylabel('Degrees'); grid on;
legend('Latitude','Longitude');
title('GPS lat/long vs time (NaN indicates fix loss)');

% Annotate and summarize detections in a console and simple figure
fprintf('Detected events summary:\n');
fprintf(' Over-voltage events: %d samples\n', numel(ev_V_over));
fprintf(' Under-voltage events: %d samples\n', numel(ev_V_under));
fprintf(' Over-current events: %d samples\n', numel(ev_I_over));
fprintf(' Accel spikes: %d samples\n', numel(ev_acc));
fprintf(' GPS loss samples: %d samples\n', numel(ev_gps_loss));

%% Optional: Save figures to files
saveFigs = true;
if saveFigs
    figHandles = findobj('Type','figure');
    for k=1:numel(figHandles)
        fname = sprintf('sensor_plot_%02d.png', k);
        saveas(figHandles(k), fname);
    end
    fprintf('Saved %d figures as PNG files in current folder.\n', numel(figHandles));
end

%% Notes: How to adapt to real STM32 serial data
% - For real hardware, stream data from STM32 over USB/Serial (UART) in a simple CSV or JSON text format.
% - Use MATLAB's serialport: s = serialport("COM3",115200); then readline/flush and parse.
% - NMEA sentences from NEO-6M can be parsed with custom code or use instrument control toolbox; example parse GGA/GPRMC for lat/lon.
% - Replace simulated arrays (V, I, ax, ay, az, lat, lon) with buffers filled by incoming serial/parsing code, and update plots in realtime using 'drawnow' or animatedline.
%
% Example skeleton for real-time reading (pseudocode):
% s = serialport("COM3",115200);
% configureTerminator(s,"LF");
% while true
%   line = readline(s);
%   % parse CSV like: "V,12.03,I,1.2,AX,0.01,AY,0.02,AZ,0.98,GPS,lat,lon,alt"
%   % append to arrays and update plots
% end

disp('Simulation complete.');
