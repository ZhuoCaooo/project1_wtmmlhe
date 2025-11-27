close all;
% This is the scipt for synthetic testing of wtmm-he method
% Define parameters
num_profiles = 100;  % Number of profiles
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
ylabel('Lateral Position');
title('Smoothed Trajectories');
grid on;

% Adjust subplot layout
sgtitle('Original and Smoothed Signals');

% Initialize cell array to store peak indices for each profile
peak_indices_all = cell(1, num_profiles);


% Define parameters for noise
SNR = 55; % Desired signal-to-noise ratio (SNR)

for i = 33
    % close all;
    disp('ground truth turning_points:');
    disp(turning_points{i});

    signal = signals{i};
    signal_smoothed = signals_smoothed{i};


    % Calculate Signal Power
    signal_power = mean(signal_smoothed.^2); 

    % Calculate Noise Power based on desired SNR
    noise_power = signal_power / (10^(SNR / 10));

    % Generate Gaussian noise with the calculated noise power
    noise = sqrt(noise_power) * randn(size(signal_smoothed)); % Generate noise for the entire time series

    % Add Noise to the Entire Time Series
    signal_noisy = signal_smoothed + noise;

    % % Store the noisy signal
    % signal_noisy= zeros(1,length(signal));
    % for j = 1:length(signal)
    % 
    %     % Calculate the power of the signal
    %     signal_power = signal(j)^2;
    % 
    %     % Calculate the power of noise required to achieve the desired SNR
    %     noise_power = signal_power / (10^(SNR / 10));
    % 
    %     % Generate Gaussian noise with the calculated power
    %     noise = sqrt(noise_power) * randn();
    % 
    %     % Add the noise to the original y_position value
    %     signal_noisy(j) = signal(j) + noise;
    % end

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

    % The used signal for testing, important!!!!!!!
    signal_using = signal_smoothed;
    
    % Define the range of time steps to analyze
    start_time = 1;
    end_time = 600;

    % % Subplot for  signal
    % figure; 
    % plot(start_time:end_time, signal_using(start_time:end_time)); % Assuming signal_smoothed is a vector
    % xlabel('Temporal Steps');
    % ylabel('Signal');
    % title(['Signal ', num2str(i), ' - with noise level ( SNR = ', num2str(SNR), ')']);

    % Plot the WTMM
    figure;   
    holder_exponents_table = wtmm(signal_using, 'ScalingExponent','local'); % Get the table of Holder Exponents
    wtmm(signal_using, 'ScalingExponent','local');  % Plot with wtmm
    xlabel('Signal Timesteps');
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

    x_data = flip(x_data);

    y_data = flip(y_data);

    % Extract the all the holder exponents values from the table
    holder_exponents_values = holder_exponents_table(:, 2);

    % Create indexs from 1 to the number of rows in the table
    holder_exponents_index = holder_exponents_table(:, 1);
    if length(holder_exponents_values)>=6
        % Find local maxima
        [maxima_values, maxima_indices] = findpeaks(holder_exponents_values);
        % Find indices of maxima values >= 0
        positive_maxima_indices = maxima_indices(maxima_values >= 0);
        positive_maxima_values = maxima_values(maxima_values >= 0);
        % % Plot the original values with local maxima
        % figure;
        % plot(holder_exponents_index, holder_exponents_values)
        % hold on;
        % % plot(holder_exponents_index(maxima_indices), maxima_values, 'r*', 'MarkerSize', 10) % Plot maxima
        % plot(holder_exponents_index(positive_maxima_indices), positive_maxima_values, 'r*', 'MarkerSize', 10) % Plot maxima >= 0
        % hold off;
        % 
        % % Add labels and title
        % xlabel('Indices')
        % ylabel('Original Values of Holder Exponents')
        % title('Plot of Local Holder Exponents Time Variation')
        % legend('Original Values', 'Local Maxima','FontSize', 8)

    elseif length(holder_exponents_values)<=6
            maxima_indices = [1;length(holder_exponents_values)];
    end

               

    % Define the maximum distance allowed
    max_distance = 15;

    % Initialize the arrays to store selected maxima indices and near indices
    first_selection_indices = [];

    % Iterate over each holder exponent index
    for he_idx = 1:length(holder_exponents_index)
        % Check distance from each local maxima
        for j = 1:length(maxima_indices)
            idx_distance = abs(holder_exponents_index(he_idx) - holder_exponents_index(maxima_indices(j)));
            % Include if within maximum distance
            if idx_distance <= max_distance
                first_selection_indices = [first_selection_indices, he_idx];
            end
        end
    end
    % Include the indices of local maxima
    first_selection_indices = transpose(first_selection_indices);
    first_selection_indices = [first_selection_indices; maxima_indices];

    % Sort and remove duplicates
    first_selection_indices = unique(first_selection_indices);

    % Initialize a variable to store the selected indices
    second_selection_indices = [];

    % Loop through the first selection indices, the second selection is
    % carried to only look at the maxima line indices where corresponding
    % H.E. >0
    for index_i = 1:length(first_selection_indices)
        % Get the holder exponent value for the current index
        h_e_first_selection_value = holder_exponents_values(first_selection_indices(index_i));

        % Check if the holder exponent value is less than or equal to 0
        if h_e_first_selection_value <= -0.3
            % Ignore this value
            continue;
        else
            % Keep and store the index
            second_selection_indices = [second_selection_indices, first_selection_indices(index_i)];
        end
    end

    % Third Selection is carried out based on the scenario of second
    % selection outcome numbers, if numbers>2
    if length(second_selection_indices)>=2
        % Then look at the local maxima lines to find the lines with
        % minimuim y-values

        % Initialize array to store the minimium y-values of maximalines at
        % selected indices
        y_min_values = zeros(1, numel(second_selection_indices));
        min_indices = zeros(1, numel(second_selection_indices));

        % Find the minimum y-value for each selected line
        for n = 1:numel(second_selection_indices)
            % Extract x and y data for the current line
            x_data_current = x_data{second_selection_indices(n)};
            y_data_current = y_data{second_selection_indices(n)};

            % Find the minimum y-value for the current line
            min_y = min(y_data_current);

            % Store the minimum y-value and its index
            y_min_values(n) = min_y;
            min_indices(n) = second_selection_indices(n);
        end

        % Find the two indices corresponding to the minimum y-values
        [~, sorted_idx] = sort(y_min_values);
        min_indices_sorted = min_indices(sorted_idx);

        % Extract the two indices with the minimum y-values
        third_selection_indices = min_indices_sorted(1:2);

        % % Display the selected indices
        % disp('Third Selection Indices (>=2):');
        % disp(third_selection_indices);


        % Third Selection, if numbers<2
    elseif numel(second_selection_indices) < 2
        % Initialize variables to store the maximum holder exponent values and their indices
        max_values = zeros(1, numel(first_selection_indices));
        max_indices = zeros(1, numel(first_selection_indices));

        % Loop through the first selection indices
        for n = 1:numel(first_selection_indices)
            % Get the holder exponent value for the current index
            h_e_third_selection_value_sc2 = holder_exponents_values(first_selection_indices(n));

            % Store the value and its index
            max_values(n) = h_e_third_selection_value_sc2;
            max_indices(n) = first_selection_indices(n);
        end

        % Find the two maximum holder exponent values and their indices
        [sorted_values, sorted_idx] = sort(max_values, 'descend');
        third_selection_indices = max_indices(sorted_idx(1:2));

        % Display the selected indices
        disp('Third Selection Indices (<=2):');
        disp(third_selection_indices);
    end

    % Then find the corresponding x-value using the indices
    third_selection_indices = sort(third_selection_indices, 'ascend');
    final_indices_1 = third_selection_indices(1);
    final_indices_2 = third_selection_indices(2);
    % Here only the x_values at the top (with position -1 at the orginal
    % array of x will be recored
    Final_x_value_1_list = x_data{final_indices_1};
    Final_x_value_2_list = x_data{final_indices_2};
    Final_x_value_1 = Final_x_value_1_list(end);
    Final_x_value_2 = Final_x_value_2_list(end);

    % Store peak indices for current profile
    peak_indices_all{i} = [Final_x_value_1, Final_x_value_2];

    % Display the detected singualrity in this traj.
    disp('detected singualrity in this traj.');
    disp(peak_indices_all{i})


    % Set the absolute error threshold
    threshold = 600;

    % Check absolute error for each pair
    for pair_idx = 1:numel(peak_indices_all{i})
        % Get the corresponding pairs
        peak_pair = peak_indices_all{i}(pair_idx);
        turning_point_pair = turning_points{i}(pair_idx);

        % Compute the absolute errors for each pair
        absolute_errors = abs(peak_pair - turning_point_pair);

        % Check if any absolute error exceeds the threshold
        if any(absolute_errors > threshold)
            % Raise an alert
            disp(['Alert: Absolute error exceeds threshold for pair ', num2str(i), '! Script will stop.']);

            % Stop the script
            error(['Absolute error exceeds threshold for pair ', num2str(i), '! Script stopped.']);
        end
    end

    % Plot of y_position after denoting LC execution time
    figure;
    % Plot the original y_position value
    plot(signal_using,'Color', [1, 0.5, 0],'LineWidth', 2);
    hold on; % Keep the current plot and settings

    % Extract peak indices for the current trajectory
    peak_indices = peak_indices_all{traj_index};

    % Plot red triangles (upward-pointing) at peak indices
    plot(peak_indices, signal_using(peak_indices)-0.2, 'r^', 'MarkerSize', 10, 'LineWidth', 2); % Plot red triangles with size 8 and upward-pointing


    % Plot blue triangles (downward-pointing) at turning points
    plot(turning_points{i}, signal_using(turning_points{i})+ 0.2, 'bv', 'MarkerSize', 10, 'LineWidth', 2); % Plot blue triangles with size 16 and downward-pointing


    % Add labels and title
    xlabel('Time');
    ylabel('Lateral Position');
    title('Synthetic Trajectory Testing');

    % Add a legend
    legend('Trajectory Profile', 'Detected LC Start and End Points', 'Groud Truth LC Start and End Points');

    % Hold off to end plotting
    hold off;
    
end

% Initialize arrays to store errors for each profile and each peak index
errors = zeros(2, num_profiles);

% Iterate over each profile
for i = 1:num_profiles
    % Extract peak indices for current profile
    peak_indices = peak_indices_all{i};
    
    % Extract ground truth turning points for current profile
    ground_truth = turning_points{i};
    
    % Calculate errors for each peak index separately
    for j = 1:2
        errors(j, i) = abs(peak_indices(j) - ground_truth(j));
    end
end


% Compute average error across all profiles for each peak index
average_error = mean(errors, 2);

% Display average errors for each peak index
disp(['Average error for peak index 1: ', num2str(average_error(1))]);
disp(['Average error for peak index 2: ', num2str(average_error(2))]);