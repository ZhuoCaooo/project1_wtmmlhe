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
end_maneuver_1_trajectories = cell(1, 500);
end_maneuver_2_trajectories = cell(1, 500);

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
        if end_maneuver == 1 && count_end_maneuver_1 < 500
            count_end_maneuver_1 = count_end_maneuver_1 + 1;
            end_maneuver_1_trajectories{count_end_maneuver_1} = {veh_info, maneuver_info};
        elseif end_maneuver == 2 && count_end_maneuver_2 < 500
            count_end_maneuver_2 = count_end_maneuver_2 + 1;
            end_maneuver_2_trajectories{count_end_maneuver_2} = {veh_info, maneuver_info};
        end

        % If we have stored the required number of trajectories for both end_maneuver values, break out of the loop
        if count_end_maneuver_1 == 500 && count_end_maneuver_2 == 500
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

% for traj = 1:length(good_tra_with_gt_6s)
for traj_index = 1:length(end_maneuver_2_trajectories)
% for traj_index = 15

        close all;
        disp(traj_index);
        % traj_index = good_tra_with_gt_6s(traj,1);
        % close all plots from the last run
        %close all;
        % Extract the single_trajctories
        single_traj = end_maneuver_2_trajectories{traj_index};

        % Extract the veh_info, with shape 1xtimelength, py.list
        veh_info = single_traj{1};

        % Extract the maneuver_info, with shape 1xtimelength, py.list
        maneuver_info = single_traj{2};

        % Extract the ground truth end_maneuver, int
        end_maneuver = maneuver_info{end};
        disp(['maneuver class == ', char(end_maneuver.real)]);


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

        % The signal data to be fitted
        x = 1:length(signal_using); % The x-axis data (sample indices)
        y = signal_using;           % The y-axis data (the signal)

        % The degree of the polynomial to fit
        degree = 5; % Change this as needed, e.g., linear (1), quadratic (2), cubic (3), etc.

        % Fit a polynomial of the specified degree
        p = polyfit(x, y, degree);

        % Generate the polynomial function from the coefficients
        y_fit = polyval(p, x); % Evaluate the polynomial at the x points

        % Plot the original signal and the polynomial fit
        figure;
        plot(x, y, 'b-', 'DisplayName', 'Original Signal'); % Original signal in blue
        hold on;
        plot(x, y_fit, 'r--', 'DisplayName', sprintf('Polynomial Fit (Degree %d)', degree)); % Polynomial fit in red
        xlabel('Sample');
        ylabel('Y Position');
        title('Polynomial Fitting of Signal');
        legend;
        hold off;

        signal_using = y_fit;
        
        % Compute the first derivative of the polynomial-fitted signal
        y_derivative = diff(signal_using); % or diff(y_fit)

        % To align the x-axis, remove the last x point since diff reduces length by 1
        x_derivative = x(1:end - 1);

        % Plot the derivative
        figure;
        plot(x_derivative, y_derivative, 'g-', 'DisplayName', 'Derivative of Signal'); % Derivative plot in green
        xlabel('Sample');
        ylabel('Derivative of Y Position');
        title('First Derivative of Polynomial-Fitted Signal');
        legend;
        
        % % Given constraints
        % min_steps = 25; % Number of following steps to check
        % threshold = 0.005; % The minimum value for the current point
        % 
        % % Find the indices where y_derivative is greater than 0
        % increasing_indices = find(y_derivative > 0);
        % 
        % % Loop through the valid indices to find the first instance meeting the conditions
        % first_satisfying_index = -1; % Default to -1 to indicate no point found
        % for idx = 1:(length(increasing_indices) - min_steps + 1)
        %     current_index = increasing_indices(idx);
        % 
        %     % Check if current value is > 0.005
        %     if y_derivative(current_index) > threshold
        %         % Check if the next 25 steps are all increasing
        %         if all(y_derivative(current_index:current_index + min_steps - 1) > 0)
        %             first_satisfying_index = current_index; % Store the first valid index
        %             break; % Exit loop once the first satisfying point is found
        %         end
        %     end
        % end

        % Given constraints
        min_steps = 25; % Number of following steps to check
        threshold = -0.005; % The minimum value for the current point

        % Find the indices where y_derivative is greater than 0
        increasing_indices = find(y_derivative < 0);

        % Loop through the valid indices to find the first instance meeting the conditions
        first_satisfying_index = -1; % Default to -1 to indicate no point found
        for idx = 1:(length(increasing_indices) - min_steps + 1)
            current_index = increasing_indices(idx);

            % Check if current value is < -0.005
            if y_derivative(current_index) < threshold
                % Check if the next 25 steps are all decreasing
                if all(y_derivative(current_index:current_index + min_steps - 1) < 0)
                    first_satisfying_index = current_index; % Store the first valid index
                    break; % Exit loop once the first satisfying point is found
                end
            end
        end


        % Display the result
        if first_satisfying_index ~= -1
            fprintf('First point satisfying constraints is at time index: %d\n', first_satisfying_index);
            peak_indices_all{traj_index} = first_satisfying_index;
        else
            fprintf('No point found that satisfies the given constraints.\n');
             peak_indices_all{traj_index} = length(signal_using)-50;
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
save('500_tra_rules_m2.mat','peak_indices_all');
% writecell(peak_indices_all, '500_tra_rules_m2.csv');