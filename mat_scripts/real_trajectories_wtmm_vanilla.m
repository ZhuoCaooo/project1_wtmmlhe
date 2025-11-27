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

    % If we have stored the required number of trajectories for both end_maneuver values, break out of the loop
    if count_end_maneuver_1 == 500 && count_end_maneuver_2 == 500
        break;
    end
end


% % Initialize the plot
% figure;
% hold on;

% Iterate over each trajectory in end_maneuver_1_trajectories
for traj_index = 1:500
    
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
    % % Plot the timestep against y_position
    % plot(y_position, 1:length(veh_info), 'LineWidth', 1);
    % hold on; % Hold on for subsequent plots
end

% % % Add labels and title
% xlabel('Position (meters)', 'FontSize', 18);
% ylabel('Timesteps', 'FontSize', 18);
% title('Y Position of Lane Change Trajectories', 'FontSize', 18);
% 
% % Generate the legend dynamically for trajectories 1 to 25
% legend_entries = cell(1, 50);
% for i = 1:50
%     legend_entries{i} = ['Trajectory ', num2str(i)];
% end
% legend_handle = legend(legend_entries);
% set(legend_handle,'FontSize',12); % Set legend font size
% 
% % Hold off to end plotting
% hold off;


maneuver_1_exe_x_55 = zeros(1,length(end_maneuver_1_trajectories));
maneuver_2_exe_x_55 = zeros(1,length(end_maneuver_2_trajectories));

% Define the desired signal-to-noise ratio (SNR) in decibels
SNR = 45;

% Initialize cell array to store peak indices (Singularity points) for each profile
peak_indices_all = cell(1, length(end_maneuver_1_trajectories));
ground_truth_all = cell(1, length(end_maneuver_1_trajectories));
good_tra_with_gt_6s = [1,110;2,79;3,69;4,40;7,51;8,77;10,51;12,100;14,85;15,90;16,43;19,85;
    20,85;21,56;22,112;23,95;25,118;26,99;28,90;29,66;30,120;31,75;32,112;33,80;34,105;35,105;36,39;
    39,108;41,46;42,90;45,108;46,90;47,116;50,84;51,135;53,110;54,105;57,55;58,72;59,127;
    61,108;62,110;63,95;65,105;66,85;67,81;68,103;71,125;73,98;74,70];
bad_tra_with_gt_6s = [5,25;13,70;17,149;18,104;38,147;60,141;64,107;37,120];
oscilate_tra_with_gt_6s = [6,126;9,137;27,136];
slow_changing_tra_with_gt_6s = [11,48;24,22;43,22;44,22;40,90;48,30;49,20;52,133];

for traj_index = 1:length(maneuver_2_exe_x_55)
% for traj_index = 33
% for traj = 1:length(good_tra_with_gt_6s)

        close all;
        % grount_truth = good_tra_with_gt_6s(traj,2);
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
        
        %Define the extent of expansion
        expansion_factor = 1.2; % Adjust as needed

        % Determine the number of points to add at each end
        num_points_to_add = round(length(signal_using) * (expansion_factor - 1) / 2);

        % Extend the signal at the beginning and end
        extended_signal = [repelem(signal_using(1), num_points_to_add), signal_using, repelem(signal_using(end), num_points_to_add)];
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


        %sorted_x_values = sort([line1_info(1), line2_info(1)], 'ascend');
        sorted_x_values = sort([line1_info(1)], 'ascend');
        % Assign the sorted x-values to x1_value and x2_value
        x1_value = sorted_x_values(1);

        % Store identified indices for current profile
        peak_indices_all{traj_index} = [x1_value];
        
        % % Store ground truth for current profile
        % ground_truth_all{traj_index} = [grount_truth];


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
% save('good_tra_result_wtmm_vanilla.mat','peak_indices_all');
% save('good_tra_result_ground_truth.mat','ground_truth_all');
save('500_tra_wtmm_m2.mat','peak_indices_all');
% writecell(peak_indices_all, '500_tra_wtmm_m2.csv');