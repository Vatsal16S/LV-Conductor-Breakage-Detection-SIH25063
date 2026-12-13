%% stm32_lv_fault_detection.m
% Weighted sensor-fusion fault detection for LV lines (India ~230V)
% Simulates: STM32 node + voltage, current, 3-axis accel, NEO-6M GPS
% Produces plots and a final weighted score that indicates faults.
%
% Author: ChatGPT (Igris)
% Date: 2025-09-16

clear; close all; clc;
rng(1);

%% Simulation parameters
fs = 50;           % sampling rate (Hz)
T = 180;           % seconds
t = (0:1/fs:T-1/fs)'; 
N = length(t);

% Indian LV nominal (single-phase) ~230 V AC RMS (we'll simulate DC-equivalent reading)
V_nom = 230;      % volts (nominal)
I_nom = 10;       % A typical baseline load ~10 A (adjustable)

%% Simulated baseline sensor streams (normal conditions)
% Voltage sensor (RMS reading / DC-equivalent)
V_noise = 0.8*randn(N,1); % some measurement noise
V = V_nom + 1.5*sin(2*pi*0.1*t) + V_noise; % slow ripple & noise

% Current sensor (amps)
I_noise = 0.2*randn(N,1);
I = I_nom + 0.5*sin(2*pi*0.05*t) + I_noise; % baseline varying load

% 3-axis accelerometer (g)
ax = 0.01*randn(N,1);
ay = 0.01*randn(N,1);
az = 1 + 0.01*randn(N,1); % include gravity approx 1g
acc_mag = sqrt((ax).^2 + (ay).^2 + (az-1).^2); % motion magnitude excluding gravity bias

% NEO-6M GPS: simulate a mostly stationary pole node with occasional jitter/loss
lat0 = 19.075983; lon0 = 72.877655; alt0 = 10; % Mumbai example (stationary)
lat = lat0 + 1e-6*cumsum(0.5*randn(N,1));
lon = lon0 + 1e-6*cumsum(0.5*randn(N,1));
alt = alt0 + 0.05*randn(N,1);
gps_fix = true(N,1);

%% Simulate realistic fault events (breakage, surge, fluctuation, disturbance)
% We'll create a few events: (1) conductor break (current -> near 0), (2) surge,
% (3) oscillatory voltage sag, (4) mechanical shock (accel spike), (5) GPS fix loss.

events = struct();

% Event 1: Conductor break (current drops to near 0 for a period)
events.break.start = round(30*fs);
events.break.len   = round(6*fs); % 6 seconds
I(events.break.start:events.break.start+events.break.len) = ...
    0.05 + 0.05*rand(events.break.len+1,1); % near zero residual

% Voltage may also drop or show dip when break occurs (depending on system)
V(events.break.start:events.break.start+events.break.len) = ...
    V(events.break.start:events.break.start+events.break.len) - (40 + 5*randn(events.break.len+1,1));

% Event 2: Surge / short-circuit-like current spike
events.surge.start = round(80*fs);
events.surge.len   = round(1.5*fs);
I(events.surge.start:events.surge.start+events.surge.len) = ...
    I(events.surge.start:events.surge.start+events.surge.len) + (20 + 5*randn(events.surge.len+1,1));
V(events.surge.start:events.surge.start+events.surge.len) = ...
    V(events.surge.start:events.surge.start+events.surge.len) - (10 + 3*randn(events.surge.len+1,1));

% Event 3: Voltage sag / oscillation (e.g., upstream disturbance)
events.sag.start = round(120*fs);
events.sag.len   = round(8*fs);
V(events.sag.start:events.sag.start+events.sag.len) = ...
    V(events.sag.start:events.sag.start+events.sag.len) - 80.*(0.5 + 0.5*sin(2*pi*1*(0:(events.sag.len))/fs))';

% Event 4: Mechanical shock (accelerometer spike) — conductor hit
events.shock.start = round(60*fs);
events.shock.len = round(0.2*fs);
idx = events.shock.start:events.shock.start+events.shock.len;
ax(idx) = ax(idx) + (0.7 + 0.5*randn(length(idx),1));
ay(idx) = ay(idx) + (0.6 + 0.4*randn(length(idx),1));
az(idx) = az(idx) + (0.8 + 0.5*randn(length(idx),1));
acc_mag = sqrt((ax).^2 + (ay).^2 + (az-1).^2);

% Event 5: GPS fix loss during maintenance/obstruction
events.gps.loss.start = round(140*fs);
events.gps.loss.len = round(5*fs);
gps_fix(events.gps.loss.start:events.gps.loss.start+events.gps.loss.len) = false;
lat(~gps_fix) = NaN; lon(~gps_fix) = NaN; alt(~gps_fix) = NaN;

%% Sensor sensitivities and weights (adjust per deployment)
% Sensitivity: how responsive sensor is to faults (used for normalization scaling)
sens.V = 1;    % voltage sensitivity
sens.I = 1;    % current sensitivity (most relevant for conductor break)
sens.acc = 1;  % accelerometer sensitivity
sens.gps = 1;  % GPS sensitivity (low relevance for line faults, but useful for node relocation/loss)

% Weights: relevance of each sensor's output for final fault score
w.I = 0.45;    % current is most important for breakage
w.V = 0.30;
w.acc = 0.15;
w.gps = 0.10;
% Normalize weights to sum to 1
Wsum = w.I + w.V + w.acc + w.gps;
w.I = w.I / Wsum; w.V = w.V / Wsum; w.acc = w.acc / Wsum; w.gps = w.gps / Wsum;

%% Detection mapping -> map raw sensor values to "fault-likelihood" [0,1]
% We'll compute a per-sample score per sensor:
%   - current_score: large when sudden drop (break) OR large spike (short)
%   - voltage_score: high for big sags or overvoltage
%   - acc_score: high when motion/shock beyond threshold
%   - gps_score: high when fix lost or sudden jump

% Preallocate
score_I = zeros(N,1);
score_V = zeros(N,1);
score_acc = zeros(N,1);
score_gps = zeros(N,1);

% Parameters for mapping (tunable)
I_drop_thresh = 0.3 * I_nom;    % if current falls below 30% of nominal -> suspicious
I_spike_thresh = 1.8 * (I_nom + 5); % spike threshold (amps)
V_sag_thresh = V_nom - 40;      % big sag threshold (volts)
V_over_thresh = V_nom + 50;     % over-voltage threshold
acc_thresh = 0.4;               % g threshold for shock
gps_loss_penalty = 1.0;         % full likelihood when GPS lost

% Compute derivative (fast changes) for current to detect sudden change
dI = [0; diff(I)] * fs; % A/s approx

% For normalization we need expected dynamic ranges (choose reasonable values)
I_range = max(20, 5*I_nom); % max amplitude to scale spikes
V_range = 120;             % scale for voltage anomalies
acc_range = 4;             % g range for shocks

for k = 1:N
    % Current score: combine drop-likelihood and spike-likelihood + derivative
    drop_score = 0;
    if I(k) < I_drop_thresh
        % deeper drop => closer to 1
        drop_score = min(1, (I_drop_thresh - I(k)) / (I_drop_thresh + 1e-9));
    end
    spike_score = 0;
    if I(k) > I_spike_thresh
        spike_score = min(1, (I(k) - I_spike_thresh) / (I_range));
    end
    rapid_change_score = min(1, abs(dI(k)) / (5*I_nom)); % normalize derivative
    score_I(k) = sens.I * max([drop_score, spike_score, rapid_change_score]);
    
    % Voltage score: sag or overvoltage
    vscore = 0;
    if V(k) < V_sag_thresh
        vscore = min(1, (V_sag_thresh - V(k)) / V_range);
    elseif V(k) > V_over_thresh
        vscore = min(1, (V(k) - V_over_thresh) / V_range);
    end
    score_V(k) = sens.V * vscore;
    
    % Accelerometer: motion/shock magnitude above threshold
    score_acc(k) = sens.acc * min(1, max(0, (acc_mag(k) - acc_thresh)) / acc_range);
    
    % GPS: if fix lost => high score (node disturbed) else small score for sudden jumps
    if ~gps_fix(k)
        score_gps(k) = gps_loss_penalty;
    else
        % small score if sudden jump in lat/lon
        if k>1 && gps_fix(k-1) && gps_fix(k)
            dpos = hypot( (lat(k)-lat(k-1)), (lon(k)-lon(k-1)) );
            score_gps(k) = min(1, dpos / 1e-4); % normalize small jumps
        else
            score_gps(k) = 0;
        end
    end
end

% Ensure scores within [0,1]
score_I = max(0,min(1,score_I));
score_V = max(0,min(1,score_V));
score_acc = max(0,min(1,score_acc));
score_gps = max(0,min(1,score_gps));

% Final fused score (weighted sum)
final_score = w.I*score_I + w.V*score_V + w.acc*score_acc + w.gps*score_gps;

% Decision threshold (tunable)
fault_threshold = 0.5; % >0.5 indicates fault (adjust per ROC/tuning)

% Binary fault detection timeline
is_fault = final_score > fault_threshold;

%% Display summary statistics
fprintf('Simulation complete. Samples: %d (%.1f s at %.1f Hz)\n', N, T, fs);
fprintf('Weights: I=%.2f  V=%.2f  Acc=%.2f  GPS=%.2f\n', w.I, w.V, w.acc, w.gps);
fprintf('Fault threshold = %.2f\n', fault_threshold);
fprintf('Total fault seconds detected: %.1f s\n', sum(is_fault)/fs);

%% PLOTS
% 1) Current plot with annotated fault events (break/surge)
figure('Name','Current Sensor & Events','NumberTitle','off','Position',[50 50 900 400]);
plot(t, I,'LineWidth',1.2); hold on;
ymin = min(I)-1; ymax = max(I)+1;
% mark detected samples where current-based score > 0
idx_I_anom = find(score_I > 0.2);
plot(t(idx_I_anom), I(idx_I_anom), 'r.','MarkerSize',8);
% mark known simulated break and surge
plot(t(events.break.start:events.break.start+events.break.len), I(events.break.start:events.break.start+events.break.len),'m','LineWidth',1.6);
plot(t(events.surge.start:events.surge.start+events.surge.len), I(events.surge.start:events.surge.start+events.surge.len),'k','LineWidth',1.6);
xlabel('Time (s)'); ylabel('Current (A)'); grid on;
title('Current Sensor Readings (red = anomaly by score_I)'); legend('Current','Detected current anomaly','Simulated break (magenta)','Simulated surge (black)','Location','best');

% 2) Voltage plot
figure('Name','Voltage Sensor','NumberTitle','off','Position',[60 60 900 360]);
plot(t, V,'LineWidth',1.2); hold on;
idx_V_anom = find(score_V > 0.15);
plot(t(idx_V_anom), V(idx_V_anom),'r.','MarkerSize',8);
xlabel('Time (s)'); ylabel('Voltage (V)'); grid on;
title('Voltage Sensor (red = voltage anomaly)');

% 3) Accelerometer (3-axis + motion magnitude)
figure('Name','Accelerometer','NumberTitle','off','Position',[70 70 1000 600]);
subplot(4,1,1);
plot(t, ax); ylabel('Ax (g)'); grid on; title('Accel X');
subplot(4,1,2);
plot(t, ay); ylabel('Ay (g)'); grid on; title('Accel Y');
subplot(4,1,3);
plot(t, az); ylabel('Az (g)'); grid on; title('Accel Z');
subplot(4,1,4);
plot(t, acc_mag,'LineWidth',1.2); hold on;
idx_acc_anom = find(score_acc > 0.05);
plot(t(idx_acc_anom), acc_mag(idx_acc_anom),'r.','MarkerSize',6);
ylabel('Motion mag (g)'); xlabel('Time (s)'); grid on; title('Accel magnitude (red = accel-based anomaly)');

% 4) GPS lat/lon path & fix loss
figure('Name','GPS','NumberTitle','off','Position',[80 80 900 450]);
subplot(2,1,1);
plot(lon, lat, '-o','MarkerSize',2,'LineWidth',0.8); hold on;
plot(lon(~gps_fix), lat(~gps_fix),'rx','MarkerSize',10);
xlabel('Longitude'); ylabel('Latitude'); grid on; title('GPS path (NaNs = fix loss shown as red X)');
axis equal;
subplot(2,1,2);
plot(t, lat,'LineWidth',1.1); hold on;
plot(t, lon,'LineWidth',1.1);
xlabel('Time (s)'); ylabel('Degrees'); grid on; title('GPS lat & lon vs time');

% 5) Scores & final fused decision
figure('Name','Sensor Scores & Fusion','NumberTitle','off','Position',[100 100 1000 500]);
plot(t, score_I,'LineWidth',1.2); hold on;
plot(t, score_V,'LineWidth',1.0);
plot(t, score_acc,'LineWidth',1.0);
plot(t, score_gps,'LineWidth',1.0);
plot(t, final_score,'k--','LineWidth',2);
yline(fault_threshold,'r--','Threshold','LineWidth',1.6);
% highlight detected fault times
area(t, is_fault*1.02, 'FaceAlpha',0.15, 'EdgeColor','none','FaceColor',[1 0.6 0.6]);
xlabel('Time (s)'); ylabel('Score (0-1)'); grid on;
legend('score\_I','score\_V','score\_acc','score\_gps','final\_score','threshold','Location','northeastoutside');
title('Per-sensor scores and final fused score (shaded = fault detected)');

%% Print sample detections with timestamps
fault_changes = find(diff([0; is_fault])~=0);
fprintf('\nFault timeline transitions (time in s, transition type):\n');
for k=1:length(fault_changes)
    idx = fault_changes(k);
    tsec = t(idx);
    if is_fault(idx)
        fprintf('  %.2f s : FAULT START\n', tsec);
    else
        fprintf('  %.2f s : FAULT END\n', tsec);
    end
end

%% How to adapt this to real STM32 data (notes)
% - Replace simulated arrays (V,I,ax,ay,az,lat,lon) with real-time buffers read
%   from STM32 over UART/USB (CSV/NMEA frames).
% - Use MATLAB serialport:
%     s = serialport("COM3",115200);
%     configureTerminator(s,"LF");
%     while true
%       line = readline(s);
%       % parse CSV: e.g. "V,230.1,I,9.8,AX,0.01,AY,0.02,AZ,0.99,GPS,lat,lon,alt"
%       % update buffers and compute scores on sliding window
%       drawnow;
%     end
% - For NEO-6M NMEA parsing, parse GGA/RMC sentences to extract lat/lon and detect 'no fix'.
% - Tune thresholds/weights using labeled fault/non-fault recordings for this LV environment.

disp('Done. Review plots for sensor readings, current-change signatures, and fused fault detections.');
