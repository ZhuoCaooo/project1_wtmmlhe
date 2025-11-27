close all;
% This is the scipt for synthetic testing of wtmm method, by just finding
% the two longest lines
% Define parameters
num_profiles = 50;  % Number of profiles
timesteps = 600;    % Total number of timesteps
window_size = 25;    % Moving average window size

% Generate random parameters for each profile
X1_values = 5 + rand(1, num_profiles) * 10;  % Random initial constant values between 5 and 15
X2_values = rand(1, num_profiles) * 3;   % Random final constant values between 0 and 3
T1_values = 100 + round(rand(1, num_profiles) * 100); % Random T1 values between 50 and 150
T2_values = 100 + round(rand(1, num_profiles) * 200); % Random T2 values between 100 and 300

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
    turning_points{i} = [T1_values(i), T1_values(i)+T2_values(i)];
    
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
peak_indices_all = cell(1, 50);


% Define parameters for noise
SNR = 25; % Desired signal-to-noise ratio (SNR)

for i = 1:50
    close all;
    disp('ground truth turning_points:');
    disp(turning_points{i});

    signal = signals{i};
    signal_smoothed = signals_smoothed{i};
    % Store the noisy signal
    signal_noisy= zeros(1,length(signal));

    for j = 1:length(signal)

        % Calculate the power of the signal
        signal_power = signal(j)^2;

        % Calculate the power of noise required to achieve the desired SNR
        noise_power = signal_power / (10^(SNR / 10));

        % Generate Gaussian noise with the calculated power
        noise = sqrt(noise_power) * randn();

        % Add the noise to the original y_position value
        signal_noisy(j) = signal(j) + noise;
    end

    % for j = 1:length(signal_smoothed)
    % 
    %     % Calculate the power of the signal
    %     signal_power = signal_smoothed(j)^2;
    % 
    %     % Calculate the power of noise required to achieve the desired SNR
    %     noise_power = signal_power / (10^(SNR / 10));
    % 
    %     % Generate Gaussian noise with the calculated power
    %     noise = sqrt(noise_power) * randn();
    % 
    %     % Add the noise to the original y_position value
    %     signal_noisy(j) = signal_smoothed(j) + noise;
    % end

    % The used signal
    %signal_using = signal_smoothed;
    signal_using = signal_noisy;

    % Define the range of time steps to analyze
    start_time = 1;
    end_time = 600;

    % % Subplot for  signal
    % figure; 
    % plot(start_time:end_time, signal_using(start_time:end_time)); % Assuming signal_smoothed is a vector
    % xlabel('Temporal Steps');
    % ylabel('Signal');
    % title(['Signal ', num2str(i), ' - Signal (Time Steps ', num2str(start_time), ' to ', num2str(end_time), ')']);

    % Plot the WTMM
    figure;   
    holder_exponents_table = wtmm(signal_using, 'ScalingExponent','local'); % Get the table of Holder Exponents
    wtmm(signal_using, 'ScalingExponent','local');  % Plot with wtmm
    xlabel('Sample');
    ylabel('log2(Scale)');
    title('Wavelet Transform Modulus Maxima (WTMM)');
    
    
    % Get the current axes within the figure
    ax = gca;

    % Find all lines in the axes
    h = findobj(ax, 'Type', 'line');

    % Check if less than two lines are found
    if numel(h) < 2
        disp('Less than two lines found. Exiting script.');
        return; % Exit the script
    end
    % Get all children of the axes
    children = ax.Children;

    % Initialize arrays to store x_data,numel(children)-1 because the last
    % children will be the image, not the matlab.line
    x_data = cell(1, numel(children)-1);
    
    % Extract x data from each line
    for j = 1:numel(children)-1
        x_data{j} = children(j).XData;
    end

    % Initialize arrays to store y_data
    y_data = cell(1, numel(children)-1);

    % Extract y data from each line
    for k = 1:numel(children)-1
        y_data{k} = children(k).YData;
    end

    % Sort the lines based on the minimum y-value
    [~, sorted_idx] = sort(cellfun(@min, y_data));

    % Determine the number of lines to select (up to 5 or the total number of lines)
    num_lines_to_select = min(5, numel(sorted_idx));

    % Select the lines with the most minimum values
    top_lines_idx = sorted_idx(1:num_lines_to_select);

    % Initialize arrays to store the x and y values of the selected lines
    selected_x_data = cell(1, numel(top_lines_idx));
    selected_y_data = cell(1, numel(top_lines_idx));

    % Extract the x and y values of the selected lines
    for m = 1:numel(top_lines_idx)
        idx = top_lines_idx(m);
        selected_x_data{m} = x_data{idx};
        selected_y_data{m} = y_data{idx};
    end

    % Initialize arrays to store information of the two lines with minimum y-values
    line1_info = zeros(1, 2); % [x_value, min_y] for line 1
    line2_info = zeros(1, 2); % [x_value, min_y] for line 2

    % Extract information for the two lines with minimum y-values
    for j = 1:min(2, numel(top_lines_idx)) % Extract information for up to 2 lines
        % Get the index of the current line
        idx = top_lines_idx(j);

        % Find the minimum y-value and its index for the current line
        min_y = min(selected_y_data{j});
        min_y_idx = find(selected_y_data{j} == min_y, 1); % Find only the first occurrence

        % Extract the x-value corresponding to the minimum y-value
        x_value = selected_x_data{j}(min_y_idx);

        % Store the information for the current line
        if j == 1
            line1_info = [x_value, min_y];
        else
            line2_info = [x_value, min_y];
        end
    end


    sorted_x_values = sort([line1_info(1), line2_info(1)], 'ascend');

    % Assign the sorted x-values to x1_value and x2_value
    x1_value = sorted_x_values(1);
    x2_value = sorted_x_values(2);

    % Store identified indices for current profile
    peak_indices_all{i} = [x1_value, x2_value];

    % Display the detected singualrity in this traj.
    disp('detected singualrity in this traj.');
    disp(peak_indices_all{i})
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