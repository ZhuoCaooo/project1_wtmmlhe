close all;
% Define parameters
num_profiles = 50;  % Number of profiles
timesteps = 600;    % Total number of timesteps
window_size = 25;   % Moving average window size

% Generate random parameters for each profile
X1_values = 5 + rand(1, num_profiles) * 10;  % Random initial constant values between 5 and 15
X2_values = rand(1, num_profiles) * 3;       % Random final constant values between 0 and 3
T1_values = 100 + round(rand(1, num_profiles) * 100); % Random T1 values between 100 and 200
T2_values = 50 + round(rand(1, num_profiles) * 200);  % Random T2 values between 50 and 250

% Create a cell array to store the signals
signals = cell(1, num_profiles);
% Create a cell array to store the turning points for each profile
turning_points = cell(1, num_profiles);
% Create a cell array to store the smoothed signals
signals_smoothed = cell(1, num_profiles);

% Create and plot the signals for each profile
figure;

% Plot original signals
subplot(1, 2, 1);
hold on;
for i = 1:num_profiles
    % Create the signal
    signal = ones(1, timesteps) * X1_values(i); % Initialize signal with X1
    signal(1:T1_values(i)) = X1_values(i); % Keep constant value X1 for the first T1 timesteps
    signal(T1_values(i)+1:T1_values(i)+T2_values(i)) = linspace(X1_values(i), X2_values(i), T2_values(i)); % Linearly decrease from X1 to X2 over T2 timesteps
    signal(T1_values(i)+T2_values(i)+1:end) = X2_values(i); % Remain constant at X2 for the remaining timesteps
    
    % Store the signal
    signals{i} = signal;
    
    % Store turning points
    turning_points{i} = [T1_values(i), T1_values(i) + T2_values(i)];
    
    % Plot the signal
    plot(signal);
end
hold off;
xlabel('Time');
ylabel('Signal Value');
title('Original Signals');
grid on;

% Plot smoothed signals
subplot(1, 2, 2);
hold on;
for i = 1:num_profiles
    % Smooth the signal using moving average
    signal_smoothed = movmean(signals{i}, window_size);
    
    % Store the smoothed signal
    signals_smoothed{i} = signal_smoothed;
    
    % Plot the smoothed signal
    plot(signal_smoothed);
end
hold off;
xlabel('Time');
ylabel('Signal Value');
title('Smoothed Signals');
grid on;

% Adjust subplot layout
sgtitle('Original and Smoothed Signals');

% Initialize cell array to store peak indices for each profile
peak_indices_all = cell(1, num_profiles);

% Define parameters for noise
SNR = 55; % Desired signal-to-noise ratio (SNR)

for i = 1:num_profiles
    close all;

    signal = signals{i};
    signal_smoothed = signals_smoothed{i};
    % Store the noisy signal
    signal_noisy = zeros(1, length(signal_smoothed));

    for j = 1:length(signal_smoothed)
        % Calculate the power of the signal
        signal_power = signal_smoothed(j)^2;

        % Calculate the power of noise required to achieve the desired SNR
        noise_power = signal_power / (10^(SNR / 10));

        % Generate Gaussian noise with the calculated power
        noise = sqrt(noise_power) * randn();

        % Add the noise to the original y_position value
        signal_noisy(j) = signal_smoothed(j) + noise;
    end

    % The used signal
    signal_using = signal_smoothed;
    
    % Calculate the midpoint value y0
    y0 = max(signal_using) / 2;
    
    % Find the index x0 where the signal value is closest to y0
    [~, x0] = min(abs(signal_using - y0));
    
    % Define points for the tangent line L
    x1 = max(1, x0 - 50);
    x2 = min(timesteps, x0 + 50);
    y1 = signal_using(x1);
    y2 = signal_using(x2);
    
    % Calculate the slope and intercept of the tangent line L
    slope_L = (y2 - y1) / (x2 - x1);
    intercept_L = y1 - slope_L * x1;
    
    % Define the tangent line L
    line_L = slope_L * (1:timesteps) + intercept_L;
    
    % Determine vertical offsets for parallel lines
    vertical_offsets = [0.5 * (max(signal_using) - min(signal_using)), -0.5 * (max(signal_using) - min(signal_using))];
    
    % Calculate the parallel lines
    l_start = line_L + vertical_offsets(1);
    l_end = line_L + vertical_offsets(2);
    
    % Find the indices where the parallel lines intersect with the signal
    [~, start_index] = min(abs(signal_using - l_start));
    [~, end_index] = min(abs(signal_using - l_end));
    
    % Store the peak indices
    peak_indices_all{i} = sort([x1, x2], 'ascend');
    
    % Plot original signal, tangent line, and parallel tangent lines
    figure;
    plot(signal, 'b');
    hold on;
    plot(1:timesteps, line_L, 'k--', 'LineWidth', 1.5);
    plot(1:timesteps, l_start, 'r--', 'LineWidth', 1.5);
    plot(1:timesteps, l_end, 'g--', 'LineWidth', 1.5);
    plot(start_index, signal(start_index), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
    plot(end_index, signal(end_index), 'go', 'MarkerSize', 10, 'LineWidth', 2);
    xlabel('Time');
    ylabel('Signal Value');
    title(['Original Signal with Peak Indices for Profile ', num2str(i)]);
    legend('Original Signal', 'Tangent Line L', 'Parallel Tangent l\_start', 'Parallel Tangent l\_end', 'Peak 1', 'Peak 2');
    grid on;
    hold off;
end

% Initialize arrays to store errors for each profile and each peak index
errors = zeros(2, 50);

% Iterate over each profile
for i = 1:50
    % Extract peak indices for current profile
    peak_indices = peak_indices_all{i};
    
    % Extract ground truth turning points for current profile
    ground_truth = turning_points{i};
    
    % Calculate errors for each peak index separately
    for j = 1:2
        errors(j, i) = abs(peak_indices(j) - ground_truth(j));
    end
end

% Compute average error and standard deviation across all profiles for each peak index
average_error = mean(errors, 2);
std_deviation_error = std(errors, 0, 2);  % Standard deviation calculation

% Display average errors and standard deviations for each peak index
disp(['Average error for peak index 1: ', num2str(average_error(1))]);
disp(['Average error for peak index 2: ', num2str(average_error(2))]);
disp(['Standard deviation of error for peak index 1: ', num2str(std_deviation_error(1))]);
disp(['Standard deviation of error for peak index 2: ', num2str(std_deviation_error(2))]);
