% This script demonstrates failure cases of the tangent lines method for lane change detection
% Based on the issues mentioned in Zhang et al. (2020)
close all; clear all; clc;

% Create a figure with multiple subplots to demonstrate different failure cases
figure('Position', [100, 100, 1200, 800]);

%% Case 1: Multiple steering angle changes (oscillations) during lane change
% Generate a synthetic trajectory with oscillations during lane change
num_points = 150;
t = 1:num_points;
true_start_point = 50; % Ground truth starting point of the lane change

% Create lane change trajectory with oscillations
traj1 = create_oscillating_trajectory(num_points, true_start_point);

% Apply tangent lines method
[detected_start1, visualization_data1] = tangent_lines_method_enhanced(traj1);

% Plot
subplot(2, 2, 1);
plot_failure_case(t, traj1, true_start_point, detected_start1, visualization_data1, ...
    'Case 1: Oscillations During Lane Change');

%% Case 2: Very gradual lane change (hard to find tangent)
% Generate a synthetic trajectory with a very gradual lane change
true_start_point2 = 40;
traj2 = create_gradual_trajectory(num_points, true_start_point2);

% Apply tangent lines method
[detected_start2, visualization_data2] = tangent_lines_method_enhanced(traj2);

% Plot
subplot(2, 2, 2);
plot_failure_case(t, traj2, true_start_point2, detected_start2, visualization_data2, ...
    'Case 2: Gradual Lane Change');

%% Case 3: Lane change with pre-maneuver oscillations
% Generate a synthetic trajectory with oscillations before the lane change
true_start_point3 = 60;
traj3 = create_pre_oscillation_trajectory(num_points, true_start_point3);

% Apply tangent lines method
[detected_start3, visualization_data3] = tangent_lines_method_enhanced(traj3);

% Plot
subplot(2, 2, 3);
plot_failure_case(t, traj3, true_start_point3, detected_start3, visualization_data3, ...
    'Case 3: Pre-maneuver Oscillations');

%% Case 4: S-shaped lane change (changes direction)
% Generate a synthetic trajectory with an S-shaped lane change
true_start_point4 = 50;
traj4 = create_s_shaped_trajectory(num_points, true_start_point4);

% Apply tangent lines method
[detected_start4, visualization_data4] = tangent_lines_method_enhanced(traj4);

% Plot
subplot(2, 2, 4);
plot_failure_case(t, traj4, true_start_point4, detected_start4, visualization_data4, ...
    'Case 4: S-shaped Lane Change');

% Add a main title to the figure
sgtitle('Failure Cases of Tangent Lines Method for Lane Change Detection', 'FontSize', 16);

%% Additional visualization for clearer understanding of why the method fails
figure('Position', [100, 100, 1200, 600]);

% Case 1 detailed analysis
subplot(2, 2, 1);
plot(t, traj1, 'b-', 'LineWidth', 2);
hold on;
plot([true_start_point, true_start_point], ylim, 'g--', 'LineWidth', 2);
plot([detected_start1, detected_start1], ylim, 'r--', 'LineWidth', 2);
% Plot the tangent line at the detected point
x_tangent = detected_start1-10:detected_start1+10;
y_tangent = visualization_data1.tangent_slope * (x_tangent - detected_start1) + traj1(detected_start1);
plot(x_tangent, y_tangent, 'r-', 'LineWidth', 2);
% Plot L_basic line
x_basic = 1:num_points;
y_basic = visualization_data1.L_basic_slope * (x_basic - visualization_data1.before_crossing_point) + traj1(visualization_data1.before_crossing_point);
plot(x_basic, y_basic, 'k--', 'LineWidth', 1.5);
title('Case 1: Why Tangent Method Fails with Oscillations');
legend('Trajectory', 'True Start', 'Detected Start', 'Tangent Line', 'L\_basic Line');
grid on;

% Case 3 detailed analysis
subplot(2, 2, 2);
plot(t, traj3, 'b-', 'LineWidth', 2);
hold on;
plot([true_start_point3, true_start_point3], ylim, 'g--', 'LineWidth', 2);
plot([detected_start3, detected_start3], ylim, 'r--', 'LineWidth', 2);
% Plot the tangent line at the detected point
x_tangent = detected_start3-10:detected_start3+10;
y_tangent = visualization_data3.tangent_slope * (x_tangent - detected_start3) + traj3(detected_start3);
plot(x_tangent, y_tangent, 'r-', 'LineWidth', 2);
% Plot L_basic line
x_basic = 1:num_points;
y_basic = visualization_data3.L_basic_slope * (x_basic - visualization_data3.before_crossing_point) + traj3(visualization_data3.before_crossing_point);
plot(x_basic, y_basic, 'k--', 'LineWidth', 1.5);
title('Case 3: Why Tangent Method Fails with Pre-maneuver Oscillations');
legend('Trajectory', 'True Start', 'Detected Start', 'Tangent Line', 'L\_basic Line');
grid on;

% Case 2 detailed analysis
subplot(2, 2, 3);
plot(t, traj2, 'b-', 'LineWidth', 2);
hold on;
plot([true_start_point2, true_start_point2], ylim, 'g--', 'LineWidth', 2);
plot([detected_start2, detected_start2], ylim, 'r--', 'LineWidth', 2);
% Plot the tangent line at the detected point
x_tangent = detected_start2-10:detected_start2+10;
y_tangent = visualization_data2.tangent_slope * (x_tangent - detected_start2) + traj2(detected_start2);
plot(x_tangent, y_tangent, 'r-', 'LineWidth', 2);
% Plot L_basic line
x_basic = 1:num_points;
y_basic = visualization_data2.L_basic_slope * (x_basic - visualization_data2.before_crossing_point) + traj2(visualization_data2.before_crossing_point);
plot(x_basic, y_basic, 'k--', 'LineWidth', 1.5);
title('Case 2: Why Tangent Method Fails with Gradual Lane Change');
legend('Trajectory', 'True Start', 'Detected Start', 'Tangent Line', 'L\_basic Line');
grid on;

% Case 4 detailed analysis
subplot(2, 2, 4);
plot(t, traj4, 'b-', 'LineWidth', 2);
hold on;
plot([true_start_point4, true_start_point4], ylim, 'g--', 'LineWidth', 2);
plot([detected_start4, detected_start4], ylim, 'r--', 'LineWidth', 2);
% Plot the tangent line at the detected point
x_tangent = detected_start4-10:detected_start4+10;
y_tangent = visualization_data4.tangent_slope * (x_tangent - detected_start4) + traj4(detected_start4);
plot(x_tangent, y_tangent, 'r-', 'LineWidth', 2);
% Plot L_basic line
x_basic = 1:num_points;
y_basic = visualization_data4.L_basic_slope * (x_basic - visualization_data4.before_crossing_point) + traj4(visualization_data4.before_crossing_point);
plot(x_basic, y_basic, 'k--', 'LineWidth', 1.5);
title('Case 4: Why Tangent Method Fails with S-shaped Lane Change');
legend('Trajectory', 'True Start', 'Detected Start', 'Tangent Line', 'L\_basic Line');
grid on;

% Add a main title to the figure
sgtitle('Detailed Analysis of Tangent Lines Method Failures', 'FontSize', 16);

%% Functions

function trajectory = create_oscillating_trajectory(num_points, start_point)
    % Create a trajectory with oscillations during the lane change
    trajectory = zeros(1, num_points);
    
    % Lane keeping phase
    trajectory(1:start_point) = 0.1 * sin(linspace(0, 2*pi, start_point));
    
    % Lane changing phase with oscillations
    x = linspace(0, 4*pi, num_points - start_point);
    lane_change = linspace(0, 3.5, num_points - start_point);
    oscillation = 0.4 * sin(x);
    
    trajectory(start_point+1:end) = lane_change + oscillation;
    
    % Add the final lane position
    trajectory(start_point+1:end) = trajectory(start_point+1:end) + trajectory(start_point);
end

function trajectory = create_gradual_trajectory(num_points, start_point)
    % Create a trajectory with a very gradual lane change
    trajectory = zeros(1, num_points);
    
    % Lane keeping phase with small noise
    trajectory(1:start_point) = 0.05 * randn(1, start_point);
    
    % Gradual lane change - so gradual it's hard to pinpoint the exact start
    pre_gradual = linspace(0, 0.1, 10); % Small pre-movement
    main_change = linspace(0.1, 3.5, num_points - start_point); % Fixed: correct length for remaining points
    
    trajectory(start_point-9:start_point) = pre_gradual;
    trajectory(start_point+1:end) = main_change;
    
    % Smooth the entire trajectory
    trajectory = smoothdata(trajectory, 'gaussian', 10);
end

function trajectory = create_pre_oscillation_trajectory(num_points, start_point)
    % Create a trajectory with oscillations before the actual lane change
    trajectory = zeros(1, num_points);
    
    % Oscillation phase before lane change
    pre_oscillation = 0.3 * sin(linspace(0, 3*pi, start_point));
    trajectory(1:start_point) = pre_oscillation;
    
    % Actual lane change
    lane_change = linspace(pre_oscillation(end), 3.5, num_points - start_point);
    trajectory(start_point+1:end) = lane_change;
    
    % Add some minor fluctuations during the lane change
    trajectory(start_point+1:end) = trajectory(start_point+1:end) + 0.1 * randn(1, length(trajectory(start_point+1:end)));
    
    % Smooth the entire trajectory
    trajectory = smoothdata(trajectory, 'gaussian', 5);
end

function trajectory = create_s_shaped_trajectory(num_points, start_point)
    % Create an S-shaped lane change trajectory
    trajectory = zeros(1, num_points);
    
    % Lane keeping phase
    trajectory(1:start_point) = 0.1 * sin(linspace(0, pi, start_point));
    
    % S-shaped lane change (first moves slightly in opposite direction, then changes lanes)
    x = linspace(0, pi, num_points - start_point);
    
    % Create S-shape using a combination of sine waves
    s_shape = -0.5 * sin(x) + linspace(0, 4, num_points - start_point);
    
    trajectory(start_point+1:end) = s_shape;
    
    % Add the final lane position and smooth
    trajectory(start_point+1:end) = trajectory(start_point+1:end) + trajectory(start_point);
    trajectory = smoothdata(trajectory, 'gaussian', 8);
end

function [phase_change_index, visualization_data] = tangent_lines_method_enhanced(lateral_positions)
    % Proper implementation of the tangent lines method according to Su et al. (2018)
    % This method detects lane change start by finding the tangent point closest to
    % the crossing point that is parallel to a reference line

    % Assuming 25Hz sampling rate (25 frames = 1 second)
    frames_per_second = 25;
    
    % Step 1: Define reference points - 4 seconds before and at crossing point (changed from 2 to 4 seconds)
    crossing_point = length(lateral_positions); % End of trajectory is crossing point
    before_crossing_point = max(1, crossing_point - 4*frames_per_second); % 4 seconds before crossing
    
    % Create a reference line (L_basic) connecting these points
    y1 = lateral_positions(before_crossing_point);
    y2 = lateral_positions(crossing_point);
    
    % Compute the slope of L_basic
    L_basic_slope = (y2 - y1) / (crossing_point - before_crossing_point);

    % Initialize variables
    num_timesteps = length(lateral_positions);
    tangent_slopes = zeros(num_timesteps, 1);
    tangent_dists = inf(num_timesteps, 1); % Distance to crossing point
    
    % Step 2: Compute the tangent slope at each timestep
    for t = 3:(num_timesteps - 2)
        % Use central difference with 2-point window for better slope estimation
        slope = (lateral_positions(t + 2) - lateral_positions(t - 2)) / 4;
        tangent_slopes(t) = slope;
        
        % Step 3: Identify points where the tangent is parallel to L_basic
        slope_diff = abs(slope - L_basic_slope);
        if slope_diff < 0.01 % Threshold for "parallel" (adjust as needed)
            % Calculate distance to crossing point
            tangent_dists(t) = crossing_point - t;
        end
    end
    
    % Step 4: Find the tangent point closest to crossing point (among valid candidates)
    valid_candidates = find(tangent_dists < inf & tangent_dists > frames_per_second);
    
    if isempty(valid_candidates)
        % If no valid points found, fall back to closest slope match
        [~, phase_change_index] = min(abs(tangent_slopes - L_basic_slope));
        warning('No valid tangent points found. Using closest slope match.');
    else
        % Find the candidate with minimum distance to crossing point
        [~, min_dist_idx] = min(tangent_dists(valid_candidates));
        phase_change_index = valid_candidates(min_dist_idx);
    end
    
    % Store additional data for visualization
    visualization_data.before_crossing_point = before_crossing_point;
    visualization_data.crossing_point = crossing_point;
    visualization_data.L_basic_slope = L_basic_slope;
    visualization_data.tangent_slope = tangent_slopes(phase_change_index);
    visualization_data.tangent_slopes = tangent_slopes;
    visualization_data.valid_candidates = valid_candidates;
end

function plot_failure_case(t, trajectory, true_start, detected_start, viz_data, title_text)
    % Plot a failure case with annotations
    
    % Plot the trajectory
    plot(t, trajectory, 'b-', 'LineWidth', 2);
    hold on;
    
    % Plot true start point
    plot(true_start, trajectory(true_start), 'go', 'MarkerSize', 10, 'LineWidth', 2);
    plot([true_start, true_start], ylim, 'g--', 'LineWidth', 1.5);
    
    % Plot detected start point
    plot(detected_start, trajectory(detected_start), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
    plot([detected_start, detected_start], ylim, 'r--', 'LineWidth', 1.5);
    
    % Plot crossing point (end of trajectory)
    crossing_point = length(trajectory);
    plot(crossing_point, trajectory(crossing_point), 'bs', 'MarkerSize', 8, 'LineWidth', 2);
    
    % Plot reference line (L_basic)
    before_crossing = viz_data.before_crossing_point;
    plot([before_crossing, crossing_point], [trajectory(before_crossing), trajectory(crossing_point)], 'k--', 'LineWidth', 1.5);
    
    % Error calculation
    error_value = abs(detected_start - true_start);
    
    % Add title with error information
    title([title_text, sprintf('\nError: %d frames', error_value)], 'FontSize', 12);
    
    % Add legend and grid
    legend('Trajectory', 'True Start', 'Detected Start', 'Crossing Point', 'Reference Line');
    grid on;
    xlabel('Time Frame');
    ylabel('Lateral Position');
    
    % Add error text to the plot
    if error_value > 10
        text(mean([true_start, detected_start]), min(trajectory) + 0.2*(max(trajectory)-min(trajectory)), ...
            'SIGNIFICANT ERROR', 'Color', 'red', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
    end
    
    hold off;
end