clc; clear; close all;

% Simulation parameters
sim_time = 30; dt = 0.2; n = sim_time / dt;
time_array = (0:n-1)*dt;

% Simulate Voltage, Current, Accelerometer Data
voltage_data = nan(1, n);
current_data = nan(1, n);
accel_x = nan(1, n); accel_y = nan(1, n); accel_z = nan(1, n);

for i = 1:n
    if rand < 0.7
        voltage_data(i) = 220 + rand*5;
    end
    if rand < 0.5
        current_data(i) = 0.5 + 0.05*randn;
    end
    accel_x(i) = 0.1*randn;
    accel_y(i) = 0.1*randn;
    accel_z(i) = 9.8 + 0.1*randn;
end

% Plot voltage if readings exist
if any(~isnan(voltage_data))
    figure; plot(time_array, voltage_data, '-b');
    xlabel('Time (s)'); ylabel('Voltage (V)');
    title('Voltage Sensor Readings'); grid on;
end

% Plot current if readings exist
if any(~isnan(current_data))
    figure; plot(time_array, current_data, '-r');
    xlabel('Time (s)'); ylabel('Current (A)');
    title('Current Sensor Readings'); grid on;
end

% Plot accelerometer readings if exist
if any(~isnan(accel_x) | ~isnan(accel_y) | ~isnan(accel_z))
    figure;
    plot(time_array, accel_x, '-m', time_array, accel_y, '-c', time_array, accel_z, '-k');
    xlabel('Time (s)');
    ylabel('Acceleration (m/s^2)');
    legend('X','Y','Z');
    title('3-Axis Accelerometer Readings'); grid on;
end

%% Real-Time Neo-6M GPS Node Location Detection Section

% Serial port parameters (update for hardware)
serial_port = 'COM4'; baud_rate = 9600; % Change for actual STM32 hardware
try
    s = serial(serial_port, 'BaudRate', baud_rate, 'InputBufferSize', 600);
    set(s, 'Terminator', 'CR/LF'); fopen(s);

    node_pos = containers.Map('KeyType', 'char', 'ValueType', 'any');
    timeout_seconds = 30;
    disp('Fetching GPS data...');

    tic;
    while toc < timeout_seconds
        if s.BytesAvailable
            line = fgetl(s);
            % Format: "NodeID:GPRMC,123519,A,4807.038,N,01131.000,E,..."
            tokens = regexp(line, '^(\w+):(.*GPRMC.*)$', 'tokens');
            if ~isempty(tokens)
                nodeID = tokens{1}{1};
                nmea_sentence = tokens{1}{2};
                nmea = strsplit(nmea_sentence, ',');
                if numel(nmea) >= 7 && strcmp(nmea{3}, 'A')
                    lat_raw = nmea{4}; lat_hem = nmea{5};
                    lon_raw = nmea{6}; lon_hem = nmea{7};
                    lat_deg = floor(str2double(lat_raw) / 100);
                    lat_min = mod(str2double(lat_raw), 100);
                    lat = lat_deg + lat_min/60;
                    if strcmp(lat_hem, 'S'), lat = -lat; end
                    lon_deg = floor(str2double(lon_raw)/100);
                    lon_min = mod(str2double(lon_raw), 100);
                    lon = lon_deg + lon_min/60;
                    if strcmp(lon_hem, 'W'), lon = -lon; end
                    node_pos(nodeID) = [lat, lon];
                end
            end
        end
    end
    fclose(s); delete(s);

    % Display and plot node positions
    node_keys = keys(node_pos);
    latitudes = zeros(1, length(node_keys));
    longitudes = zeros(1, length(node_keys));
    for i = 1:length(node_keys)
        disp([node_keys{i}, ' => Lat: ', num2str(node_pos(node_keys{i})(1)), ', Lon: ', num2str(node_pos(node_keys{i})(2))]);
        latitudes(i) = node_pos(node_keys{i})(1);
        longitudes(i) = node_pos(node_keys{i})(2);
    end

    if ~isempty(node_keys)
        figure; geoscatter(latitudes, longitudes, 50, 'filled');
        geobasemap('streets'); title('Node Locations via NEO-6M GPS');
    end

catch ME
    disp('GPS node localization is in simulation (no serial connection found).');
    % Generate simulated GPS node positions
    node_lat = [28.6139, 28.6145, 28.6128] + 0.0002*randn(1,3);
    node_lon = [77.2090, 77.2101, 77.2085] + 0.0002*randn(1,3);
    figure; geoscatter(node_lat, node_lon, 50, 'filled');
    geobasemap('streets'); title('Simulated Node Locations');
end
