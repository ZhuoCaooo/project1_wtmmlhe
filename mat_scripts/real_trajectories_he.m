% This script is the testing of h.e.+wtmm method on real word traj, with
% both lc and lk
close all;
pickle = py.importlib.import_module('pickle');

% Check if the variable data exists
if ~exist('data', 'var')
    % Initialize an empty cell array to store the data from each pickle file
    data = cell(1, 60);
end

% Check if data is already loaded
if ~isempty(data{1})
    disp('Data is already loaded. Skipping loading process.');
else
    % Loop over the pickle files, store the trajectory information into data
    for i = 1:60
        % Construct the filename
        filename = sprintf('../output_6s/result%02d.pickle', i);

        % Check if the file exists
        if exist(filename, 'file') == 2
            disp(['Attempting to open file: ', filename]); % Add this line for debugging

            % Open the pickle file in read-binary mode
            fh = py.open(filename, 'rb');

            % Load the data from the pickle file into a Python variable
            P = pickle.load(fh);

            % Close the file handler
            fh.close();

            % Convert Python list to MATLAB cell array
            data{i} = cell(P);
        else
            % Display a message indicating that the file does not exist
            disp(['File does not exist: ', filename]);

            % If the file doesn't exist, store an empty cell in data
            data{i} = [];
        end
    end
    
    % Check if the first element of data is non-empty
    if ~isempty(data{1})
        disp('Data is loaded successfully.');
    else
        disp('No data loaded. Check file paths or existence.');
    end
end


% Initialize cell arrays to store trajectories for each end_maneuver
number_of_tra = 500;
end_maneuver_1_trajectories = cell(1, number_of_tra);
end_maneuver_2_trajectories = cell(1, number_of_tra);

% Initialize counters for each end_maneuver
count_end_maneuver_1 = 0;
count_end_maneuver_2 = 0;

for i = 1:length(data)
    % Look into the trajectories from each data cell
    multiple_traj = data{i};

    % Loop over each trajectory
    for traj_index = 1:length(multiple_traj)
        % Extract the single trajectory
        single_traj = multiple_traj{traj_index};
        
        % Extract the maneuver_info
        maneuver_info = single_traj{2};
        
        % Extract the end_maneuver
        end_maneuver = maneuver_info{end}.real;

        % Extract all the information from this trajectory
        veh_info = single_traj{1};
        
        % Increment the corresponding counter and store the trajectory
        if end_maneuver == 1 && count_end_maneuver_1 < number_of_tra
            count_end_maneuver_1 = count_end_maneuver_1 + 1;
            end_maneuver_1_trajectories{count_end_maneuver_1} = {veh_info, maneuver_info};
        elseif end_maneuver == 2 && count_end_maneuver_2 < number_of_tra
            count_end_maneuver_2 = count_end_maneuver_2 + 1;
            end_maneuver_2_trajectories{count_end_maneuver_2} = {veh_info, maneuver_info};
        end

        % If we have stored the required number of trajectories for both end_maneuver values, break out of the loop
        if count_end_maneuver_1 == number_of_tra && count_end_maneuver_2 == number_of_tra
            break;
        end
    end

end


% Initialize the plot
figure;
hold on;
good_tra_with_gt_6s = [1,25;2,98;3,50;4,40;7,51;8,77;10,51;11,48;12,100;14,75;15,50;16,43;18,17;19,67;
    20,89;21,56;22,112;23,32;25,118;26,118;28,73;29,66;30,128;31,88;32,87;33,79;34,47;35,108;36,39;37,120;
    39,108;40,55;41,46;42,99;45,119;46,48;47,116;50,84;51,145;52,41;53,120;54,48;55,90;56,152;57,55;58,45;59,127;
    61,108;62,105;63,95;64,93;65,105;66,92;67,42;68,41];

% Iterate over each trajectory in end_maneuver_1_trajectories
for traj = 1:length(good_tra_with_gt_6s)
    traj_index = good_tra_with_gt_6s(traj, 1);
    % Extract all the information from this trajectory
    veh_info = end_maneuver_1_trajectories{traj_index}{1};
    % Initialize an array to store the values of the third feature across all time steps
    y_position = zeros(1,length(veh_info));
    ttc_pre = zeros(1,length(veh_info));
    ttc_foll = zeros(1,length(veh_info));
    x_speed = zeros(1,length(veh_info));
    ttc_left_pre = zeros(1,length(veh_info));
    ttc_left_side = zeros(1,length(veh_info));
    ttc_left_foll = zeros(1,length(veh_info));
    ttc_right_pre = zeros(1,length(veh_info));
    ttc_right_side = zeros(1,length(veh_info));
    ttc_right_foll = zeros(1,length(veh_info));

    % Loop over each element of veh_info
    for j = 1:length(veh_info)
        % Convert the Python list element to a MATLAB array
        veh_info_matlab = cell(veh_info{j});
        
        % Extract the values of the third feature (assuming row indexing starts from 1)
        y_position(j) = veh_info_matlab{3};
        x_speed(j) = veh_info_matlab{6};
        ttc_pre(j) = veh_info_matlab{9};
        ttc_foll(j) = veh_info_matlab{10};
        ttc_left_pre(j) = veh_info_matlab{11};
        ttc_left_side(j) = veh_info_matlab{12};
        ttc_left_foll(j) = veh_info_matlab{13};
        ttc_right_pre(j) = veh_info_matlab{14};
        ttc_right_side(j) = veh_info_matlab{15};
        ttc_right_foll(j) = veh_info_matlab{16};
    end
    % Plot the timestep against y_position
    plot(y_position, 1:length(veh_info), 'LineWidth', 1);
    hold on; % Hold on for subsequent plots
end

% % Add labels and title
xlabel('Position (meters)', 'FontSize', 18);
ylabel('Timesteps', 'FontSize', 18);
title('Y Position of Lane Change Trajectories', 'FontSize', 18);

% Generate the legend dynamically for trajectories 1 to 25
legend_entries = cell(1, 50);
for i = 1:50
    legend_entries{i} = ['Trajectory ', num2str(i)];
end
legend_handle = legend(legend_entries);
set(legend_handle,'FontSize',12); % Set legend font size

% Hold off to end plotting
hold off;


maneuver_1_exe_x_55 = zeros(1,length(end_maneuver_1_trajectories));
maneuver_2_exe_x_55 = zeros(1,length(end_maneuver_2_trajectories));

% Define the desired signal-to-noise ratio (SNR) in decibels
SNR = 45;

% Initialize cell array to store peak indices (Singularity points) for each profile
peak_indices_all = cell(1, length(end_maneuver_1_trajectories));
good_tra_with_gt_6s = [1,110;2,79;3,69;4,40;7,51;8,77;10,51;12,100;14,85;15,90;16,43;19,85;
    20,85;21,56;22,112;23,95;25,118;26,99;28,90;29,66;30,120;31,75;32,112;33,80;34,105;35,105;36,39;
    39,108;41,46;42,90;45,108;46,90;47,116;50,84;51,135;53,110;54,105;57,55;58,72;59,127;
    61,108;62,110;63,95;65,105;66,85;67,81;68,103;71,125;73,98;74,70];
bad_tra_with_gt_6s = [5,25;13,70;17,149;18,104;38,147;60,141;64,107;37,120];
oscilate_tra_with_gt_6s = [6,126;9,137;27,136];
slow_changing_tra_with_gt_6s = [11,48;24,22;43,22;44,22;40,90;48,30;49,20;52,133];

for traj_index = 1:length(end_maneuver_1_trajectories)
%for traj_index = 4

        close all;
        disp(['traj_index == ', num2str(traj_index)]);
        % traj_index = good_tra_with_gt_6s(traj,1);
        % disp(traj_index);    

        % Extract the single_trajctories
        single_traj = end_maneuver_1_trajectories{traj_index};

        % Extract the veh_info, with shape 1xtimelength, py.list
        veh_info = single_traj{1};

        % Extract the maneuver_info, with shape 1xtimelength, py.list
        maneuver_info = single_traj{2};

        % Extract the ground truth end_maneuver, int
        end_maneuver = maneuver_info{end};
        % disp(['maneuver class == ', char(end_maneuver.real)]);


        % Initialize an array to store the values of the third feature across all time steps
        y_position = zeros(1,length(veh_info));
        ttc_pre = zeros(1,length(veh_info));
        ttc_foll = zeros(1,length(veh_info));
        x_speed = zeros(1,length(veh_info));
        ttc_left_pre = zeros(1,length(veh_info));
        ttc_left_side = zeros(1,length(veh_info));
        ttc_left_foll = zeros(1,length(veh_info));
        ttc_right_pre = zeros(1,length(veh_info));
        ttc_right_side = zeros(1,length(veh_info));
        ttc_right_foll = zeros(1,length(veh_info));

        y_position_noise = zeros(1,length(veh_info));

        % Loop over each element of veh_info
        for j = 1:length(veh_info)
            % Convert the Python list element to a MATLAB array
            veh_info_matlab = cell(veh_info{j});

            % Extract the values of the third feature (assuming row indexing starts from 1)
            y_position(j) = veh_info_matlab{3};
            x_speed(j) = veh_info_matlab{6};
            ttc_pre(j) = veh_info_matlab{9};
            ttc_foll(j) = veh_info_matlab{10};
            ttc_left_pre(j) = veh_info_matlab{11};
            ttc_left_side(j) = veh_info_matlab{12};
            ttc_left_foll(j) = veh_info_matlab{13};
            ttc_right_pre(j) = veh_info_matlab{14};
            ttc_right_side(j) = veh_info_matlab{15};
            ttc_right_foll(j) = veh_info_matlab{16};
        end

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
        
        % Define the expansion factor to determine the extent of extension
        expansion_factor = 1.2; % Adjust as needed

        % Calculate the number of points to add at each end
        num_points_to_add = round(length(signal_using) * (expansion_factor - 1) / 2);

        % Define the x-values for the original signal
        x = 1:length(signal_using);

        % Linear extrapolation at the beginning
        x_start = x(1:num_points_to_add); % x-values to fit for the start
        y_start = signal_using(1:num_points_to_add); % corresponding y-values

        % Fit a linear model to the beginning part
        coeff_start = polyfit(x_start, y_start, 1); % Linear fit
        x_start_pad = -num_points_to_add:0; % x-values for extrapolation at the beginning
        start_pad = polyval(coeff_start, x_start_pad); % extrapolate to get the new start pad

        % Linear extrapolation at the end
        x_end = x(end - num_points_to_add + 1:end); % x-values to fit for the end
        y_end = signal_using(end - num_points_to_add + 1:end); % corresponding y-values

        % Fit a linear model to the end part
        coeff_end = polyfit(x_end, y_end, 1); % Linear fit
        x_end_pad = 1:num_points_to_add; % x-values for extrapolation at the end
        end_pad = polyval(coeff_end, x_end_pad + length(signal_using)); % extrapolate to get the new end pad

        % Extend the signal using linear extrapolation
        extended_signal = [start_pad, signal_using, end_pad]; % new extended signal
        signal_using = extended_signal;
       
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
        if numel(h) < 1
            disp('Less than one lines found. Exiting script.');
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
        window_size = 15;  % Adjust as needed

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
        hold on;

        % Plot the local maxima
        plot(time_vector(local_maxima_positions), smoothed_holder_exponents(local_maxima_positions), 'ro', 'MarkerSize', 8);

        % Plot the local minima
        plot(time_vector(local_minima_positions), smoothed_holder_exponents(local_minima_positions), 'bo', 'MarkerSize', 8);

        hold off;

        % Add labels and title
        xlabel('Time');
        ylabel('Holder Exponent');
        title('Smoothed Holder Exponents with Local Extrema');

        % Add legend
        legend('Smoothed Holder Exponents', 'Local Maxima', 'Local Minima');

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

            % Skip to the next iteration if second_selection_indices is empty
            if isempty(second_selection_indices)
                continue;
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

            % <<<<<<<<>>>>>>> changed!!!>>>>>>>>.??????? when switing lc direction
            num_decreases = sum(diffs < 0);
            num_increases = sum(diffs > 0);
            num_still = sum(diffs == 0);

            % <<<<<<<<>>>>>>> changed!!!>>>>>>>>.??????? when switing lc direction
            is_increasing = num_decreases <= 15 && num_still <= 60 ; % Allow up to 10 decreases

            % is_decreasing = num_increases <= 15 && num_still <= 30 ; % Allow up to 10 increases

            next_loc = signal_using(min(numel(signal_using), point_index + next_loc));
            
            break_outer_loop = false;

            % Check if the mean of the next window is larger than the mean of the previous window
            % <<<<<<<<>>>>> changed!!!!!!!!!!!!???????? when switing lc direction
            if is_increasing && next_loc > signal_using(point_index)
            % if is_decreasing && next_loc < signal_using(point_index)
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

        % Plot circles at the peak indices
        plot(peak_indices, signal_using(peak_indices), 'ro', 'MarkerSize', 8); % Plot red circles with size 8


        % Add labels and title
        xlabel('X Position');
        ylabel('Signal Value');
        title('Signal with Marked Singularity');

        % Hold off to end plotting
        hold off;

end

% save('500_tra_he_m1.mat','peak_indices_all');
% writecell(peak_indices_all, '500_tra_he_m1_test.csv');