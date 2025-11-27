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
ylabel('Signal Value');
title('Smoothed Signals');
grid on;

% Adjust subplot layout
sgtitle('Original and Smoothed Signals');

% Initialize cell array to store peak indices for each profile
peak_indices_all = cell(1, num_profiles);

% Define the desired signal-to-noise ratio (SNR) in decibels
SNR = 45;

% % for traj_index = 1:length(end_maneuver_2_trajectories)
for traj_index = 33

        close all;
        disp(['traj_index == ', num2str(traj_index)]);
        % traj_index = good_tra_with_gt_6s(traj,1);
        % disp(traj_index);    

        % Extract the single_trajctories
        y_position = signals{traj_index};
        
       
        % Calculate Signal Power
        signal_power = mean(y_position.^2);

        % Calculate Noise Power based on desired SNR
        noise_power = signal_power / (10^(SNR / 10));

        % Generate Gaussian noise with the calculated noise power
        noise = sqrt(noise_power) * randn(size(y_position)); % Generate noise for the entire time series

        % Add Noise to the Entire Time Series
        y_position_noisy = y_position + noise;


        % Defining the using signal (noisy or not)
        signal_using = y_position;

        % % Create a new figure for the plots
        % figure;
        % 
        % % Plot the original y_position value
        % plot(signal_using);
        % xlabel('Sample');
        % ylabel('Y Position');
        % title('Time variaotion of Y position');
        
        % % Define the expansion factor to determine the extent of extension
        % expansion_factor = 1.2; % Adjust as needed
        % 
        % % Calculate the number of points to add at each end
        % num_points_to_add = round(length(signal_using) * (expansion_factor - 1) / 2);
        % 
        % % Define the x-values for the original signal
        % x = 1:length(signal_using);
        % 
        % % Linear extrapolation at the beginning
        % x_start = x(1:num_points_to_add); % x-values to fit for the start
        % y_start = signal_using(1:num_points_to_add); % corresponding y-values
        % 
        % % Fit a linear model to the beginning part
        % coeff_start = polyfit(x_start, y_start, 1); % Linear fit
        % x_start_pad = -num_points_to_add:0; % x-values for extrapolation at the beginning
        % start_pad = polyval(coeff_start, x_start_pad); % extrapolate to get the new start pad
        % 
        % % Linear extrapolation at the end
        % x_end = x(end - num_points_to_add + 1:end); % x-values to fit for the end
        % y_end = signal_using(end - num_points_to_add + 1:end); % corresponding y-values
        % 
        % % Fit a linear model to the end part
        % coeff_end = polyfit(x_end, y_end, 1); % Linear fit
        % x_end_pad = 1:num_points_to_add; % x-values for extrapolation at the end
        % end_pad = polyval(coeff_end, x_end_pad + length(signal_using)); % extrapolate to get the new end pad
        % 
        % % Extend the signal using linear extrapolation
        % extended_signal = [start_pad, signal_using, end_pad]; % new extended signal
        % signal_using = extended_signal;
        cwt(signal_using);
        % Plot the WTMM
        figure;
        holder_exponents_table = wtmm(signal_using, 'ScalingExponent','local'); % Get the table of Holder Exponents
        [localhexp,wt,wavscales] = wtmm(signal_using,ScalingExponent="local");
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


        % Compute wavelet modulus matrix
        modulus_matrix = abs(wt);

        % Initialize holder exponents matrix
        holder_exponents = zeros(1, size(modulus_matrix, 2)); % Initialize as row vector

        % Calculate holder exponents for each time point
        for he_time = 1:size(modulus_matrix, 2) % Loop over time points
            % Extract frequency spectrum at the current time point
            freq_spectrum = modulus_matrix(:, he_time);

            % Perform log-log analysis
            log_freq_spectrum = log(freq_spectrum);
            log_scales = log(wavscales); % Scales are 1, 2, 3, ..., ns

            % Fit a line to the log-log plot and find the slope
            p = polyfit(log_scales, log_freq_spectrum, 1);
            slope = p(1);

            % Holder exponent is the negative of the slope
            holder_exponents(he_time) = slope;
        end

        % Plot holder exponents versus time
        sampling_rate = 1; % Adjust this based on your actual sampling rate
        time_vector = (0:length(signal_using) - 1) / sampling_rate;

        % Define the window size for the moving average filter on H.E.
        % values
        window_size = 30;  % Adjust as needed

        % Apply the moving average filter to holder_exponents
        smoothed_holder_exponents = smoothdata(holder_exponents, 'movmean', window_size);

        % Define the window size (number of timesteps) to determine the
        % value drops interval
        window_size = 20;

        % Initialize empty arrays to store the positions of local maxima and minima
        local_maxima_positions = [];
        local_minima_positions = [];

        % Scan through the signal
        for i = 1:length(smoothed_holder_exponents)
            % Define the start and end indices of the current window
            start_index = max(1, i - window_size);
            end_index = min(length(smoothed_holder_exponents), i + window_size);

            % Extract the data within the current window
            window_data = smoothed_holder_exponents(start_index:end_index);

            % Find the position of the local maximum within the current window
            if smoothed_holder_exponents(i) == max(window_data)
                local_maxima_positions = [local_maxima_positions, i];
            end

            % Find the position of the local minimum within the current window
            if smoothed_holder_exponents(i) == min(window_data)
                local_minima_positions = [local_minima_positions, i];
            end
        end


        % Plot the smoothed holder exponents
        figure;
        plot(time_vector, smoothed_holder_exponents, 'LineWidth', 1.5);
        % hold on;
        % 
        % % Plot the local maxima
        % plot(time_vector(local_maxima_positions), smoothed_holder_exponents(local_maxima_positions), 'ro', 'MarkerSize', 8);
        % 
        % % Plot the local minima
        % plot(time_vector(local_minima_positions), smoothed_holder_exponents(local_minima_positions), 'bo', 'MarkerSize', 8);
        % 
        % hold off;

        % Add labels and title
        xlabel('Time');
        ylabel('H.E. Values');
        title('Time Variation of Local Holder Exponents');

        % % Add legend
        % legend(' Holder Exponents', 'Local Maxima', 'Local Minima');

        % Find the positions of all drops with correct position change direction
        drop_intervals = []; % Initialize an empty array to store drop intervals
        for max_pos = 1:length(local_maxima_positions)
            for min_pos = 1:length(local_minima_positions)
                if local_maxima_positions(max_pos) < local_minima_positions(min_pos)
                    drop_start = local_maxima_positions(max_pos);
                    drop_end = local_minima_positions(min_pos);
                    drop_intervals = [drop_intervals; [drop_start, drop_end]]; % Store the drop interval
                    break; % Exit the inner loop
                end
            end
        end

        if ~isempty(drop_intervals) % If drop intervals are found
            disp('Drop intervals found:');
            disp(drop_intervals);
        else
            disp('No drop found.');
        end
        
        for drop_interval_index = 1:size(drop_intervals, 1)
            drop_start = drop_intervals(drop_interval_index,1);
            drop_end = drop_intervals(drop_interval_index,2);

            % Initialize a variable to store the selected indices
            second_selection_indices = [];
            % Loop through the wtmm lines indices, the second selection is
            % carried to only look at the maxima line indices where corresponding
            % timesteps are within the h.e. values drop interval determined
            % above
            % Loop through the wtmm lines indices
            for index_i = 1:length(x_data)
                % Get the timesteps for the current index
                x_data_i = x_data{index_i};

                % If no drops can be determined, include all indices
                if drop_start == -1
                    second_selection_indices(end+1) = index_i;
                    % If drops can be determined, include indices only if x_position range falls within drop interval
                elseif drop_start <= x_data_i(end) && x_data_i(end) <= drop_end
                    second_selection_indices(end+1) = index_i;
                end
            end


            % Third Selection is carried out based on the scenario of second
            % selection outcome numbers, if numbers>2
            if length(second_selection_indices)>=1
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
            end
            % Find the two indices corresponding to the minimum y-values
            [~, sorted_idx] = sort(y_min_values);
            min_indices_sorted = min_indices(sorted_idx);

            % Extract the two indices with the minimum y-values
            third_selection_indices = min_indices_sorted(1:1);

            % % Display the selected indices
            % disp('Third Selection Indices (>=2):');
            % disp(third_selection_indices);




            % Then find the corresponding x-value using the indices
            third_selection_indices = sort(third_selection_indices, 'ascend');
            final_indices_1 = third_selection_indices(1);

            % Here only the x_values at the top (with position -1 at the orginal
            % array of x will be recored
            Final_x_value_1_list = x_data{final_indices_1};
            Final_x_value_1 = Final_x_value_1_list(end);

            % Store peak indices for current profile
            peak_indices_all{traj_index} = [Final_x_value_1];

            %This is to check whether at this point the trend of signal
            %value corresponds to the LC direction (left change =
            %increasing)
            window_size = 50;
            next_loc = 50;

            % Get the index of the point of interest
            point_index = peak_indices_all{traj_index};


            % Check if the next window is continuously increasing with a small range of decrease
            next_window_values = signal_using(min(numel(signal_using), point_index + 1) : min(numel(signal_using), point_index + window_size));
            diffs = diff(next_window_values);
            num_decreases = sum(diffs > 0);
            num_still = sum(diffs == 0);
            is_increasing = num_decreases <= 5 && num_still <= 30 ; % Allow up to 10 decreases

            next_loc = signal_using(min(numel(signal_using), point_index + next_loc));
            
            break_outer_loop = false;
            % Check if the mean of the next window is larger than the mean of the previous window
            if is_increasing && next_loc < signal_using(point_index)
                disp('Condition True');
                % disp(signal_using(point_index));
                % disp(mean_next_window);
                % disp(mean_previous_window);
                break_outer_loop = true; % Exit the loop

            else
                disp(['Condition False: == ' num2str(point_index)]);
            end

            % Check if we need to break out of the outer loop
            if break_outer_loop == true
                break;
            end
        
        end

        % Display the detected singualrity in this traj.
        disp('detected singualrity in this traj.');
        disp(peak_indices_all{traj_index})
        % Plot of y_position after denoting LC execution time
        figure;
        % Plot the original y_position value
        plot(signal_using);
        hold on; % Keep the current plot and settings

        % Extract peak indices for the current trajectory
        peak_indices = peak_indices_all{traj_index};

        % % Plot circles at the peak indices
        % plot(peak_indices, signal_using(peak_indices), 'ro', 'MarkerSize', 8); % Plot red circles with size 8


        % Add labels and title
        xlabel('Time');
        ylabel('Signal Value');
        title('Original Signal');

        % Hold off to end plotting
        hold off;

end
