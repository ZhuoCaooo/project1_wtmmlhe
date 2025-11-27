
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
    for i = 1:8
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

for i = 6
    % Look into the trajactories from each data sell
    multiple_traj = data{i};

    %for traj_index = 1:numel(multiple_traj)
    for traj_index = 1:50
        % close all plots from the last run
        close all;
        % Extract the single_trajctories
        single_traj = multiple_traj{traj_index};
        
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
    
    
        % % Create a new figure for the plots
        %  figure;
        % 
        % % Plot the original y_position value
        %  plot(y_position);
        %  xlabel('Sample');
        %  ylabel('Y Position');
        %  title('Original Y Position');

        % Create a new figure for the subplots
        figure;
        
        % Plot the first subplot (ttc_left_foll)
        subplot(2, 2, 1); % 2 rows, 1 column, 1st subplot
        plot(ttc_right_foll);
        xlabel('Timesteps');
        ylabel('left foll');
        title('left foll');
        
        % Plot the second subplot (ttc_left_pre)
        subplot(2, 2, 2); % 2 rows, 1 column, 2nd subplot
        plot(ttc_right_pre);
        xlabel('Timesteps');
        ylabel('left pre');
        title('left pre');
                
        % Plot the second subplot (ttc_left_pre)
        subplot(2, 2, 3); % 2 rows, 1 column, 2nd subplot
        plot(ttc_pre);
        xlabel('Timesteps');
        ylabel('current pre');
        title('current pre');

        % Plot the second subplot (ttc_left_pre)
        subplot(2, 2, 4); % 2 rows, 1 column, 2nd subplot
        plot(x_speed);
        xlabel('Timesteps');
        ylabel('x_speed');
        title('x_speed');
    
        % Plot the WTMM
        figure;
        
        holder_exponents_table = wtmm(y_position, 'ScalingExponent','local'); % Get the table of Holder Exponents
        wtmm(y_position, 'ScalingExponent','local');  % Plot with wtmm
        xlabel('Sample');
        ylabel('log2(Scale)');
        title('Wavelet Transform Modulus Maxima (WTMM)');
    
    
        % Get the current axes within the figure
        ax = gca;
        
        % Find all lines in the axes
        h = findobj(ax, 'Type', 'line');
        
        % Print the number of lines found
        fprintf('Number of lines found: %d\n', numel(h));
        
        % Get all children of the axes
        children = ax.Children;
        
        % Initialize arrays to store x_data,numel(children)-1 because the last
        % children will be the image, not the matlab.line
        x_data = cell(1, numel(children)-1);
    
        % Extract x data from each line
        for i = 1:numel(children)-1
            x_data{i} = children(i).XData;
        end
        
        % Initialize arrays to store y_data
        y_data = cell(1, numel(children)-1);
        
        % Extract y data from each line
        for i = 1:numel(children)-1
            y_data{i} = children(i).YData;
        end
        
        % Sort the lines based on the minimum y-value
        [~, sorted_idx] = sort(cellfun(@min, y_data));
    
        % Determine the number of lines to select (up to 5 or the total number of lines)
        num_lines_to_select = min(7, numel(sorted_idx));
        
        % Select the lines with the most minimum values
        top_lines_idx = sorted_idx(1:num_lines_to_select);
        
        % Initialize arrays to store the x and y values of the selected lines
        selected_x_data = cell(1, numel(top_lines_idx));
        selected_y_data = cell(1, numel(top_lines_idx));
        
        % Extract the x and y values of the selected lines
        for i = 1:numel(top_lines_idx)
            idx = top_lines_idx(i);
            selected_x_data{i} = x_data{idx};
            selected_y_data{i} = y_data{idx};
        end
    
        % Initialize array to store x-values when y is half of maximum
        x_half_max_values = zeros(1, numel(selected_x_data));
        
        % Find the x-value when y is half of maximum for each selected line
        for i = 1:numel(selected_x_data)
            max_y = max(selected_y_data{i}); % Maximum y-value for the current line
            half_max_y = max_y / 2; % Half of maximum y-value
            
            % Find the index where y is closest to half of maximum y-value
            [~, idx] = min(abs(selected_y_data{i} - half_max_y));
            
            % Store the corresponding x-value
            x_half_max_values(i) = selected_x_data{i}(idx);
        end
        disp('x_half_max_values');
        disp(x_half_max_values);
        
        % Define the maximum time step
        max_time_step = length(y_position);
        
        % Define the window size for checking subsequent time steps
        window_size = 25;
        
        % Initialize arrays to store the average values and the logical mask for valid lines
        average_values = zeros(1, numel(x_half_max_values));
        valid_lines_mask = false(1, numel(x_half_max_values));
        
        % The check of whether the line is increasing or decreasing
        for i = 1:numel(x_half_max_values)
            % Get the current time step
            current_time_step = x_half_max_values(i);
            
            % Get the now position
            y_position_now = y_position(current_time_step);

            % Determine the range of time steps to consider
            start_time_step = current_time_step + 1; % Start one step ahead
            end_time_step = min(current_time_step + window_size, max_time_step); % End at max_time_step or after window_size steps
        
            % Check if the end_maneuver is available (assuming it's a single value)
            if end_maneuver >= 1
                % Extract the subsequent y values
                subsequent_y_values = y_position(start_time_step:end_time_step);
                
                % Calculate the average value of the current window
                current_window = y_position(current_time_step:end_time_step);
                average_window = mean(current_window);
                
                % Check if the average value within the subsequent window is decreasing or increasing
                if end_maneuver == 2 && average_window < y_position_now
                    % Mark the line as valid
                    valid_lines_mask(i) = true;

                elseif end_maneuver == 1 && average_window > y_position_now
                    % Mark the line as valid
                    valid_lines_mask(i) = true;

                end
            else
                % Handle the case where end_maneuver is not available or is lane keeping
                disp('End maneuver information is not available or is lane keeping.');
        
            end
        end
        
        
        % Use the logical mask to extract data only for valid lines
        selected_x_data_valid_1st = selected_x_data(valid_lines_mask);
        selected_y_data_valid_1st= selected_y_data(valid_lines_mask);
    
        % Initialize array to store x-values when y is half of maximum
        x_half_max_values_1st = zeros(1, numel(selected_x_data_valid_1st));
        
        % Find the x-value when y is half of maximum for each selected line
        for i = 1:numel(selected_x_data_valid_1st)
            max_y = max(selected_y_data_valid_1st{i}); % Maximum y-value for the current line
            half_max_y = max_y / 2; % Half of maximum y-value
            
            % Find the index where y is closest to half of maximum y-value
            [~, idx] = min(abs(selected_y_data_valid_1st{i} - half_max_y));
            
            % Store the corresponding x-value
            x_half_max_values_1st(i) = selected_x_data_valid_1st{i}(idx);
        end
        
        disp('x_half_max_values_1st');
        disp(x_half_max_values_1st);
        
        % Initialize arrays to store selected data after the second check
        selected_x_data_valid_2nd = {};
        selected_y_data_valid_2nd = {};
        
        % Loop over each identified time step
        for i = 1:numel(x_half_max_values_1st)
            % Get the current time step
            current_time_step = x_half_max_values_1st(i);
            
            % Extract the veh_info for the current time step
            veh_info_matlab = cell(veh_info{current_time_step});
            
            % Initialize flag for validity of current line
            line_valid = true;
            
            % Check maneuver type
            if end_maneuver == 2 % If maneuver type is 2 (e.g., lane change right)
                % Extract TTC values and  Check if any of the TTC values
                % are less than 10.5
                if any([ttc_right_pre(current_time_step), ttc_right_side(current_time_step), ttc_right_foll(current_time_step)] <= 10.5)
                    line_valid = false; % Mark the line as invalid
                    disp('line_valid = false, when gap==');
                    disp([ttc_right_pre(current_time_step), ttc_right_side(current_time_step), ttc_right_foll(current_time_step)]);

                end
            elseif end_maneuver == 1 % If maneuver type is 1 (e.g., lane change left)
                % Extract TTC value
                % Check if any of the TTC values are not greater than 10.5
                if any([ttc_left_pre(current_time_step), ttc_left_side(current_time_step), ttc_left_foll(current_time_step)] <= 10.5)
                    line_valid = false; % Mark the line as invalid
                    disp('line_valid = false, when gap==');
                    disp([ttc_left_pre(current_time_step), ttc_left_side(current_time_step), ttc_left_foll(current_time_step)]);
                end
            end
            
            % If the line is still valid after the second check
            if line_valid
                % Store the x and y data for the valid line
                selected_x_data_valid_2nd{end+1} = selected_x_data_valid_1st{i};
                selected_y_data_valid_2nd{end+1} = selected_y_data_valid_1st{i};
            end

            % If all lines are invalid, adjust the threshold to 0
            if isempty(selected_x_data_valid_2nd)
                selected_x_data_valid_2nd = selected_x_data_valid_1st;
                selected_y_data_valid_2nd = selected_y_data_valid_1st;
            end

        end


    
        % Initialize array to store x-values when y is half of maximum
        x_half_max_values_2nd = zeros(1, numel(selected_x_data_valid_2nd));
        
        % Find the x-value when y is half of maximum (half top) for each selected line
        for i = 1:numel(selected_x_data_valid_2nd)
            max_y = max(selected_y_data_valid_2nd{i}); % Maximum y-value for the current line
            half_max_y = max_y / 2; % Half of maximum y-value
            
            % Find the index where y is closest to half of maximum y-value
            [~, idx] = min(abs(selected_y_data_valid_2nd{i} - half_max_y));
            
            % Store the corresponding x-value
            x_half_max_values_2nd(i) = selected_x_data_valid_2nd{i}(idx);
        end
        
        disp('x_half_max_values_2nd');
        disp(x_half_max_values_2nd);
        
        % Initialize array to store x-values when line is at the top
        x_top_values = zeros(1, numel(selected_x_data_valid_2nd));

        % Find the x-value at the top for each selected line
        for i = 1:numel(selected_x_data_valid_2nd)
            min_y = min(selected_y_data_valid_2nd{i}); % Minimum y-value for the current line

            % Find the index where y is closest to half of manimum y-value
            [~, idx] = min(abs(selected_y_data_valid_2nd{i} - min_y));
            
            % Store the corresponding x-value
            x_top_values(i) = selected_x_data_valid_2nd{i}(idx);
        end
        
        % Initialize variables to store the maximum Holder exponent value and its corresponding x-value
        max_holder_exponent = -Inf; % Initialize with negative infinity to ensure the first value is always larger
        max_x_value = NaN; % Initialize with NaN in case no maximum is found
        
        % Iterate over each x_top_value
        for i = 1:numel(x_top_values)
            % Find the corresponding x-value in the holder_exponents_table
            x_top = x_top_values(i);
        
            % Find the row in the holder_exponents_table where the x-value matches
            idx = find(holder_exponents_table(:, 1) == x_top);
        
            % If idx is not empty, it means the x-value was found in the table
            if ~isempty(idx)
                % Get the Holder exponent value corresponding to the x-value
                holder_exponent = holder_exponents_table(idx, 2);
        
                % Update the maximum Holder exponent value and its corresponding x-value if needed
                if holder_exponent > max_holder_exponent
                    max_holder_exponent = holder_exponent;
                    max_x_value = x_top;
                end
            end
        end
        
        % Display the result
        if ~isnan(max_x_value)
            fprintf('Maximum Holder exponent value: %f\n', max_holder_exponent);
            fprintf('Corresponding x-value: %f\n', max_x_value);
        else
            disp('No maximum Holder exponent value found.');
        end

        
        % Plot of y_position after denoting LC execution time
        figure;
        % Plot the original y_position value
        plot(y_position);
        hold on; % Keep the current plot and settings
        
        % Plot the point where x = x_half_max_values_min_y
        plot(max_x_value, y_position(max_x_value), 'ro', 'MarkerSize', 8); % Plot a red circle marker
      
        % Label the axes and add a title
        xlabel('Sample');
        ylabel('Y Position');
        title('Original Y Position with LC Execution Start Time');
        
        % Show the legend
        legend('Y Position', 'LC Execution Start Time', 'Location', 'best');
        
        % Turn hold off
        hold off;
    end
end


