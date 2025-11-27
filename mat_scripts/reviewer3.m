% Script to load trajectories, apply 5th degree polynomial fit, and plot WTMM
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
            disp(['Attempting to open file: ', filename]);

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

% Define some good trajectory indices to analyze (a smaller subset)
sel_tra_indices = [25];

% Loop through selected trajectories
for traj_idx = 1:length(sel_tra_indices)
    traj_index =sel_tra_indices(traj_idx);
    
    % Extract the single trajectory
    single_traj = end_maneuver_1_trajectories{traj_index};
    
    % Extract the veh_info
    veh_info = single_traj{1};
    
    % Initialize an array to store the y_position across all time steps
    y_position = zeros(1, length(veh_info));
    
    % Loop over each element of veh_info
    for j = 1:length(veh_info)
        % Convert the Python list element to a MATLAB array
        veh_info_matlab = cell(veh_info{j});
        
        % Extract the values of the y_position (3rd feature)
        y_position(j) = veh_info_matlab{3};
    end
    
    % Create time vector
    time_vector = 1:length(y_position);
    
    % Create a new figure for this trajectory - 2x2 layout now
    figure('Position', [100, 100, 1200, 800]);
    
    % 1. Original trajectory subplot
    subplot(2, 2, 1);
    plot(time_vector, y_position, 'LineWidth', 1.5);
    title(['Trajectory ', num2str(traj_index), ': Original Signal']);
    xlabel('Time Steps');
    ylabel('Y Position (m)');
    grid on;
    
    % 2. Fit 5th-degree polynomial to the trajectory
    p_coeffs = polyfit(time_vector, y_position, 5);
    y_position_poly = polyval(p_coeffs, time_vector);
    
    % 3. Polynomial fit subplot
    subplot(2, 2, 2);
    plot(time_vector, y_position, 'b-', 'LineWidth', 1.5);
    hold on;
    plot(time_vector, y_position_poly, 'r-', 'LineWidth', 1.5);
    title('Original vs Polynomial Fit (5th degree)');
    xlabel('Time Steps');
    ylabel('Y Position (m)');
    legend('Original', 'Polynomial Fit');
    grid on;
    
    % Get the Holder exponents without the 'Plot' parameter
    [localhexp_orig, wt_orig, wavscales_orig] = wtmm(y_position, 'ScalingExponent', 'local');
    [localhexp_poly, wt_poly, wavscales_poly] = wtmm(y_position_poly, 'ScalingExponent', 'local');
    
    % 4. Display Holder exponents for original signal
    subplot(2, 2, 3);
    
    % Convert the holder exponents table into a continuous signal
    % Initialize holder exponents array with NaN values
    holder_exponents = nan(1, length(y_position));
    
    % Fill in the holder exponents at the positions returned by WTMM
    if ~isempty(localhexp_orig)
        positions = localhexp_orig(:, 1);
        values = localhexp_orig(:, 2);
        for i = 1:length(positions)
            holder_exponents(positions(i)) = values(i);
        end
    end
    
    % Interpolate to fill NaN values for visualization
    valid_indices = ~isnan(holder_exponents);
    if sum(valid_indices) > 1
        holder_exponents = interp1(find(valid_indices), holder_exponents(valid_indices), 1:length(holder_exponents), 'linear', 'extrap');
    end
    
    % Smooth holder exponents
    smoothed_he = smoothdata(holder_exponents, 'movmean', 15);
    plot(time_vector, smoothed_he, 'LineWidth', 1.5);
    title('Holder Exponents (Original Signal)');
    xlabel('Time Steps');
    ylabel('Holder Exponent');
    grid on;
    
    % 5. Display Holder exponents for polynomial fit
    subplot(2, 2, 4);
    
    % Convert the holder exponents table into a continuous signal
    % Initialize holder exponents array with NaN values
    holder_exponents_poly = nan(1, length(y_position_poly));
    
    % Fill in the holder exponents at the positions returned by WTMM
    if ~isempty(localhexp_poly)
        positions = localhexp_poly(:, 1);
        values = localhexp_poly(:, 2);
        for i = 1:length(positions)
            holder_exponents_poly(positions(i)) = values(i);
        end
    end
    
    % Interpolate to fill NaN values for visualization
    valid_indices = ~isnan(holder_exponents_poly);
    if sum(valid_indices) > 1
        holder_exponents_poly = interp1(find(valid_indices), holder_exponents_poly(valid_indices), 1:length(holder_exponents_poly), 'linear', 'extrap');
    end
    
    % Smooth holder exponents
    smoothed_he_poly = smoothdata(holder_exponents_poly, 'movmean', 15);
    plot(time_vector, smoothed_he_poly, 'LineWidth', 1.5);
    title('Holder Exponents (Polynomial Fit)');
    xlabel('Time Steps');
    ylabel('Holder Exponent');
    grid on;
    
    % Smooth holder exponents
    smoothed_he_poly = smoothdata(holder_exponents_poly, 'movmean', 15);
    plot(time_vector, smoothed_he_poly, 'LineWidth', 1.5);
    title('Holder Exponents (Polynomial Fit)');
    xlabel('Time Steps');
    ylabel('Holder Exponent');
    grid on;
    
    % Adjust figure for better visibility
    sgtitle(['Trajectory ', num2str(traj_index), ' Analysis: Original vs 5th-degree Polynomial'], 'FontSize', 14);
    
    % Create separate figures for the WTMM plots
    
    % WTMM for original signal
    figure('Position', [100, 350, 600, 500]);
    wtmm(y_position, 'ScalingExponent', 'local');
    title(['WTMM on Original Signal - Trajectory ', num2str(traj_index)]);
    xlabel('Signal Time Steps');
    ylabel('log2(Scale)');
    
    % WTMM for polynomial fit
    figure('Position', [700, 350, 600, 500]);
    wtmm(y_position_poly, 'ScalingExponent', 'local');
    title(['WTMM on Polynomial Fit - Trajectory ', num2str(traj_index)]);
    xlabel('Signal Time Steps');
    ylabel('log2(Scale)');
end