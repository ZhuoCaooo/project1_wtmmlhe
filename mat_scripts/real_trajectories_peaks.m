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
        if end_maneuver == 1 && count_end_maneuver_1 <= number_of_tra
            count_end_maneuver_1 = count_end_maneuver_1 + 1;
            end_maneuver_1_trajectories{count_end_maneuver_1} = {veh_info, maneuver_info};
        elseif end_maneuver == 2 && count_end_maneuver_2 <= number_of_tra
            count_end_maneuver_2 = count_end_maneuver_2 + 1;
            end_maneuver_2_trajectories{count_end_maneuver_2} = {veh_info, maneuver_info};
        end

        % If we have stored the required number of trajectories for both end_maneuver values, break out of the loop
        if count_end_maneuver_1 == number_of_tra && count_end_maneuver_2 == number_of_tra
            break;
        end
    end
end


maneuver_1_exe_x_55 = zeros(1,length(end_maneuver_1_trajectories));
maneuver_2_exe_x_55 = zeros(1,length(end_maneuver_2_trajectories));

% Define the desired signal-to-noise ratio (SNR) in decibels
SNR = 45;

% Initialize cell array to store peak indices (Singularity points) for each profile
peak_indices_all = cell(1, length(end_maneuver_1_trajectories));
good_tra_with_gt_6s = [1,110;2,79;3,60;4,40;7,51;8,77;10,51;12,100;14,75;15,100;16,43;19,72;
    20,77;21,56;22,112;23,78;25,118;26,118;28,75;29,66;30,112;31,88;32,109;33,79;34,105;35,100;36,39;
    39,108;41,46;42,85;45,108;46,90;47,116;50,84;51,135;53,120;54,48;55,110;56,140;57,55;58,45;59,127;
    61,108;62,105;63,95;65,105;66,85;67,81;68,103;71,125];
bad_tra_with_gt_6s = [5,25;13,70;17,149;38,147;60,141];
oscilate_tra_with_gt_6s = [6,126;9,137;27,136];
slow_changing_tra_with_gt_6s = [24,22;43,22;44,22;48,30;49,20];

%for traj_index = 1:length(end_maneuver_2_trajectories)
for traj_index = 3
    % for traj= 1:length(good_tra_with_gt_6s)
        close all;
        disp(['traj_index == ', num2str(traj_index)]);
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

        % Create a new figure for the plots
        figure;

        % Plot the original y_position value
        plot(signal_using,'LineWidth',2);
        xlabel('Sample');
        ylabel('Y Position');
        title('Time variaotion of Y position');
        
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

        scales = 1:16; % Range of scales
        wavelet = 'gaus2'; % gaus2 wavelet
        % Compute wavelet coefficients
        coefficients = cwt(signal_using, scales, wavelet);

        % Compute energy at each scale
        energy = abs(coefficients).^2;

        % Integrate energy over all scales for each time step
        total_energy = trapz(energy, 1); % Integrate along the scale dimension

        % Compute average wavelet-based energy
        average_energy = total_energy / max(scales);
    

        % Create time and scale vectors for the plot
        t = 1:length(signal_using); % Time vector
        s = scales; % Scale vector

        % Plot the wavelet transform in 3D using mesh
        figure;
        mesh(t, s, abs(coefficients));
        view(-30, 60);
        xlabel('Time');
        ylabel('Scale');
        zlabel('Coefficient Magnitude');
        title('Wavelet Transform Coefficients');
    
        % Define the range of time steps to analyze
        start_time = 20;
        end_time = 150;

        % Compute the number of timesteps
        num_timesteps = length(average_energy);

        % Plot average energy distribution and smoothed signal
        figure;

        % Subplot for average energy distribution
        subplot(2,1,2);
        plot(start_time:end_time, average_energy(start_time:end_time));
        xlabel('Temporal Steps');
        ylabel('Average Energy');
        title(['Signal ', num2str(i), ' - Average Wavelet-Based Energy (Time Steps ', num2str(start_time), ' to ', num2str(end_time), ')']);

        % Subplot for  signal
        subplot(2,1,1);
        plot(start_time:end_time, signal_using(start_time:end_time)); % Assuming signal_smoothed is a vector
        xlabel('Temporal Steps');
        ylabel('Signal');
        title(['Signal ', num2str(i), ' - Signal (Time Steps ', num2str(start_time), ' to ', num2str(end_time), ')']);

        % Initialize variables
        peaks = [];
        peak_indices = [];
        peak_indexes = [];
        % Iterate through the average_energy array to find peaks
        for j = start_time+1:end_time-1
            % Check if the current value is greater than its neighbors
            if average_energy(j) > average_energy(j-1) && average_energy(j) > average_energy(j+1)
                peaks(end+1) = average_energy(j); % Store the peak value
                peak_indices(end+1) = j; % Store the peak index
            end
        end

        % If less than two peaks are found, handle this case
        if numel(peaks) < 1
            disp('Less than one peaks found.');
            continue; % Exit the script or handle as necessary
        end
        
        % Find the two highest peaks
        [sorted_peaks, sorted_indices] = sort(peaks, 'descend');
        peak1_value = sorted_peaks(1);
        peak1_index = peak_indices(sorted_indices(1));


        % Store identified indices for current profile
        peak_indices_all{traj_index} = [peak1_index];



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
        plot(peak_indices, signal_using(peak_indices), 'ro', 'MarkerSize', 15, 'LineWidth',2); % Plot red circles with size 8


        % Add labels and title
        xlabel('X Position');
        ylabel('Signal Value');
        title('Signal with Marked Singularity', 'LineWidth',2);

        % Hold off to end plotting
        hold off;

end

%save('1000_tra_peaks_m2.mat','peak_indices_all');
% writecell(peak_indices_all, '1000_tra_peaks_m1.csv');

%save('500_tra_peaks_m2.mat','peak_indices_all');
%writecell(peak_indices_all, '500_tra_peaks_m2_test.csv');