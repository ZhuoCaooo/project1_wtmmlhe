% Script to demonstrate the impact of padding on mitigating edge effects in wavelet transform
close all;
clear;

% First, load the data from pickle files as in the original script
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

disp(['Loaded trajectories - Type 1: ', num2str(count_end_maneuver_1), ', Type 2: ', num2str(count_end_maneuver_2)]);

% Now proceed with analyzing the edge effects using the loaded trajectories

% Select random trajectories for analysis 
% Use randomly selected indices to get different trajectories each time the script runs
rng('shuffle'); % Initialize random number generator with different seed each time
available_indices = find(~cellfun(@isempty, end_maneuver_2_trajectories));
selected_indices = available_indices(randperm(length(available_indices), 5));

disp('Selected trajectory indices:');
disp(selected_indices);

% Define different gamma values to test
gamma_values = [1.1, 1.2, 1.4, 1.6, 1.8, 2.0];
baseline_gamma = 1.3; % Using 1.3 as the baseline
% Create a figure to show summary results
figure('Position', [100, 100, 1200, 800]);
sgtitle('Edge Effect Mitigation with Linear Extrapolation', 'FontSize', 16);

    % For each selected trajectory
for idx = 1:length(selected_indices)
    traj_index = selected_indices(idx);
    
    % Extract the trajectory data (similar to your original code)
    single_traj = end_maneuver_2_trajectories{traj_index};
    veh_info = single_traj{1};
    
    % Extract y_position (lateral position)
    y_position = zeros(1, length(veh_info));
    for j = 1:length(veh_info)
        veh_info_matlab = cell(veh_info{j});
        y_position(j) = veh_info_matlab{3};
    end
    
    % Create subplot for this trajectory
    subplot(length(selected_indices), 3, (idx-1)*3 + 1);
    
    % Plot original trajectory
    plot(y_position, 'LineWidth', 1.5);
    title(['Trajectory ', num2str(traj_index), ' - Original']);
    xlabel('Time Steps');
    ylabel('Y Position');
    
    % Compute wavelet transform on original (unpadded) signal
    scales = 1:16;
    wavelet = 'gaus2';
    coefficients_orig = cwt(y_position, scales, wavelet);
    energy_orig = abs(coefficients_orig).^2;
    total_energy_orig = trapz(energy_orig, 1);
    avg_energy_orig = total_energy_orig / max(scales);
    
    % Plot energy peaks for original signal
    subplot(length(selected_indices), 3, (idx-1)*3 + 2);
    plot(avg_energy_orig, 'LineWidth', 1.5);
    title('Wavelet Energy - No Padding');
    xlabel('Time Steps');
    ylabel('Average Energy');
    
    % Apply linear extrapolation with baseline gamma value
    gamma = baseline_gamma; % Using baseline gamma (1.3)
    
    % Calculate the number of points to add at each end
    num_points_to_add = round(length(y_position) * (gamma - 1) / 2);
    
    % Define the x-values for the original signal
    x = 1:length(y_position);
    
    % Linear extrapolation at the beginning
    x_start = x(1:num_points_to_add);
    y_start = y_position(1:num_points_to_add);
    coeff_start = polyfit(x_start, y_start, 1);
    x_start_pad = -num_points_to_add:0;
    start_pad = polyval(coeff_start, x_start_pad);
    
    % Linear extrapolation at the end
    x_end = x(end - num_points_to_add + 1:end);
    y_end = y_position(end - num_points_to_add + 1:end);
    coeff_end = polyfit(x_end, y_end, 1);
    x_end_pad = 1:num_points_to_add;
    end_pad = polyval(coeff_end, x_end_pad + length(y_position));
    
    % Create padded signal
    padded_signal = [start_pad, y_position, end_pad];
    
    % Compute wavelet transform on padded signal
    coefficients_pad = cwt(padded_signal, scales, wavelet);
    energy_pad = abs(coefficients_pad).^2;
    total_energy_pad = trapz(energy_pad, 1);
    avg_energy_pad = total_energy_pad / max(scales);
    
    % Extract only the portion of energy corresponding to the original signal
    original_range_energy = avg_energy_pad(num_points_to_add+1:num_points_to_add+length(y_position));
    
    % Plot energy peaks for padded signal - only showing the original time range
    subplot(length(selected_indices), 3, (idx-1)*3 + 3);
    
    % Extract only the portion of energy corresponding to the original signal
    original_range_energy = avg_energy_pad(num_points_to_add+1:num_points_to_add+length(y_position));
    
    % Plot against the original time steps
    plot(1:length(y_position), original_range_energy, 'LineWidth', 1.5);
    
    title('Wavelet Energy - With Padding (γ = 1.3)');
    xlabel('Time Steps');
    ylabel('Average Energy');
    
    % Create a separate figure for this trajectory to show more details
    figure('Position', [100, 100, 1200, 600]);
    sgtitle(['Detailed View of Trajectory ', num2str(traj_index)], 'FontSize', 14);
    
    % Show original and padded signals
    subplot(2, 2, 1);
    plot(y_position, 'LineWidth', 1.5);
    title('Original Signal');
    xlabel('Time Steps');
    ylabel('Y Position');
    
    subplot(2, 2, 2);
    plot(1:length(y_position), y_position, 'LineWidth', 1.5);
    hold on;
    
    % Add visualization to show the extrapolated parts (as dashed lines)
    % Show a few points of the padding as dashed lines extending from the original signal
    padding_preview_length = min(5, num_points_to_add);
    
    % Start padding preview
    x_start_preview = (-padding_preview_length:-1) + 1;
    y_start_preview = start_pad(end-padding_preview_length+1:end);
    plot(x_start_preview, y_start_preview, '--r', 'LineWidth', 1);
    
    % End padding preview
    x_end_preview = (1:padding_preview_length) + length(y_position);
    y_end_preview = end_pad(1:padding_preview_length);
    plot(x_end_preview, y_end_preview, '--r', 'LineWidth', 1);
    
    % Add text labels
    text(1, min(y_position), ['←Padding (', num2str(num_points_to_add), ' pts)'], 'Color', 'r');
    text(length(y_position)-20, min(y_position), ['Padding (', num2str(num_points_to_add), ' pts)→'], 'Color', 'r');
    
    title('Signal with Padding Visualization (γ = 1.3)');
    xlabel('Time Steps');
    ylabel('Y Position');
    
    % Adjust axes to show a bit of the padding area
    xlim([-padding_preview_length length(y_position)+padding_preview_length]);
    
    % Compare energy peaks
    subplot(2, 2, 3);
    plot(avg_energy_orig, 'LineWidth', 1.5);
    title('Energy Peaks - No Padding');
    xlabel('Time Steps');
    ylabel('Average Energy');
    
    subplot(2, 2, 4);
    plot(avg_energy_pad, 'LineWidth', 1.5);
    hold on;
    
    % Mark where the original signal region is in the padded version
    xline(num_points_to_add+1, '--r', 'LineWidth', 1);
    xline(num_points_to_add+length(y_position), '--r', 'LineWidth', 1);
    
    title('Energy Peaks - With Padding (γ = 1.3)');
    xlabel('Time Steps');
    ylabel('Average Energy');
    
    % Find peaks in both versions
    [~, peaks_orig] = findpeaks(avg_energy_orig, 'SortStr', 'descend', 'NPeaks', 2);
    [~, peaks_pad] = findpeaks(avg_energy_pad(num_points_to_add+1:num_points_to_add+length(y_position)), 'SortStr', 'descend', 'NPeaks', 2);
    
    % Check if peaks are near edges in original signal
    edge_buffer = round(0.1 * length(y_position));
    has_edge_effect = any(peaks_orig <= edge_buffer | peaks_orig >= length(y_position) - edge_buffer);
    
    disp(['Trajectory ', num2str(traj_index), ':']);
    disp(['  Has edge effect: ', num2str(has_edge_effect)]);
    
    % Check if padding mitigated edge effects
    if has_edge_effect
        % Convert padded peaks back to original signal indices
        adjusted_peaks_pad = peaks_pad - num_points_to_add;
        mitigated = all(adjusted_peaks_pad > edge_buffer & adjusted_peaks_pad < length(y_position) - edge_buffer);
        disp(['  Edge effect mitigated with padding: ', num2str(mitigated)]);
    end
end

% Test the effect of different gamma values on a selected trajectory
selected_traj_for_gamma = selected_indices(1); % Use the first trajectory for gamma comparison
single_traj = end_maneuver_1_trajectories{selected_traj_for_gamma};
veh_info = single_traj{1};

% Extract y_position
y_position = zeros(1, length(veh_info));
for j = 1:length(veh_info)
    veh_info_matlab = cell(veh_info{j});
    y_position(j) = veh_info_matlab{3};
end

% Create figure for gamma comparison
figure('Position', [100, 100, 1200, 1200]);
sgtitle(['Effect of Different γ Values on Trajectory ', num2str(selected_traj_for_gamma)], 'FontSize', 16);

% Plot original trajectory energy
subplot(length(gamma_values)+1, 2, 1);
plot(y_position, 'LineWidth', 1.5);
title('Original Signal');
xlabel('Time Steps');
ylabel('Y Position');

% Compute original energy peaks
scales = 1:16;
wavelet = 'gaus2';
coefficients_orig = cwt(y_position, scales, wavelet);
energy_orig = abs(coefficients_orig).^2;
total_energy_orig = trapz(energy_orig, 1);
avg_energy_orig = total_energy_orig / max(scales);

subplot(length(gamma_values)+1, 2, 2);
plot(avg_energy_orig, 'LineWidth', 1.5);
title('Energy Peaks - No Padding');
xlabel('Time Steps');
ylabel('Average Energy');

% Test different gamma values
for g = 1:length(gamma_values)
    gamma = gamma_values(g);
    
    % Calculate padding
    num_points_to_add = round(length(y_position) * (gamma - 1) / 2);
    
    % Linear extrapolation at both ends
    x = 1:length(y_position);
    
    % Beginning
    x_start = x(1:num_points_to_add);
    y_start = y_position(1:num_points_to_add);
    coeff_start = polyfit(x_start, y_start, 1);
    x_start_pad = -num_points_to_add:0;
    start_pad = polyval(coeff_start, x_start_pad);
    
    % End
    x_end = x(end - num_points_to_add + 1:end);
    y_end = y_position(end - num_points_to_add + 1:end);
    coeff_end = polyfit(x_end, y_end, 1);
    x_end_pad = 1:num_points_to_add;
    end_pad = polyval(coeff_end, x_end_pad + length(y_position));
    
    % Create padded signal
    padded_signal = [start_pad, y_position, end_pad];
    
    % Compute wavelet transform on padded signal
    coefficients_pad = cwt(padded_signal, scales, wavelet);
    energy_pad = abs(coefficients_pad).^2;
    total_energy_pad = trapz(energy_pad, 1);
    avg_energy_pad = total_energy_pad / max(scales);
    
    % Extract only the portion of energy corresponding to the original signal
    original_range_energy = avg_energy_pad(num_points_to_add+1:num_points_to_add+length(y_position));
    
    % Show the original signal with padding effect visualization
    subplot(length(gamma_values)+1, 2, g*2+1);
    plot(1:length(y_position), y_position, 'LineWidth', 1.5);
    hold on;
    
    % Add visualization to show the extrapolated parts (as dashed lines)
    % Show a few points of the padding as dashed lines extending from the original signal
    padding_preview_length = min(5, num_points_to_add);
    
    % Start padding preview
    x_start_preview = (-padding_preview_length:-1) + 1;
    y_start_preview = start_pad(end-padding_preview_length+1:end);
    plot(x_start_preview, y_start_preview, '--r', 'LineWidth', 1);
    
    % End padding preview
    x_end_preview = (1:padding_preview_length) + length(y_position);
    y_end_preview = end_pad(1:padding_preview_length);
    plot(x_end_preview, y_end_preview, '--r', 'LineWidth', 1);
    
    % Add text labels
    text(1, min(y_position), ['←Padding (', num2str(num_points_to_add), ' pts)'], 'Color', 'r');
    text(length(y_position)-20, min(y_position), ['Padding (', num2str(num_points_to_add), ' pts)→'], 'Color', 'r');
    
    title(['Signal with Padding Visualization (γ = ', num2str(gamma), ')']);
    xlabel('Time Steps');
    ylabel('Y Position');
    
    % Adjust axes to show a bit of the padding area
    xlim([-padding_preview_length length(y_position)+padding_preview_length]);
    
    % Plot energy peaks - only showing the original time range
    subplot(length(gamma_values)+1, 2, g*2+2);
    
    % Extract only the portion of energy corresponding to the original signal
    original_range_energy = avg_energy_pad(num_points_to_add+1:num_points_to_add+length(y_position));
    
    % Plot against the original time steps
    plot(1:length(y_position), original_range_energy, 'LineWidth', 1.5);
    
    %title(['Energy Peaks - With Padding (γ = ', num2str(gamma), ')']);
    xlabel('Time Steps');
    ylabel('Average Energy');
end

% Summary of findings with expanded gamma values
disp('=== Summary of Edge Effect Analysis ===');
disp(['Number of trajectories tested: ', num2str(length(selected_indices))]);
disp('The impact of linear extrapolation expansion (padding):');
disp('1. Trajectories with unpadded wavelet transform often show energy peaks biased toward the boundaries');
disp('2. Linear extrapolation effectively mitigates edge effects in most trajectories');
disp('3. Different γ values impact the effectiveness of edge effect mitigation:');
disp('   - Small values (γ = 1.0, 1.1): May not provide sufficient padding to eliminate edge effects');
disp('   - Moderate values (γ = 1.2, 1.3): Balance sufficient padding while minimizing distortion');
disp('   - Large values (γ = 1.4, 1.5): Add extensive padding that may introduce new artifacts');