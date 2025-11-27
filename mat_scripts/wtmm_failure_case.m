%% Script to generate oscillatory lane change trajectories
% This script creates lane change trajectories with oscillations during the
% lane change maneuver itself, demonstrating cases where rule-based detection
% methods may fail due to these oscillations

close all; clear; clc;

%% Generate oscillatory lane change trajectories
timesteps = 150;    % Total number of timesteps
t_start = 50;       % True start of lane change (green line)
t_end = 120;        % True end of lane change (red line)

% Initial and final lateral positions
y_initial = 0;      % Initial lane position
y_final = 2.5;      % Final lane position

% Create the ideal lane change trajectory (straight line)
ideal_traj = zeros(1, timesteps);
for t = 1:timesteps
    if t < t_start
        ideal_traj(t) = y_initial;
    elseif t >= t_start && t <= t_end
        progress = (t - t_start) / (t_end - t_start);
        ideal_traj(t) = y_initial + progress * (y_final - y_initial);
    else
        ideal_traj(t) = y_final;
    end
end

% Create an oscillatory lane change trajectory
oscillatory_traj = ideal_traj;
t = 1:timesteps;

% Add oscillations primarily during the lane change maneuver
% with increasing amplitude during the middle of the lane change
amplitude = zeros(1, timesteps);
for i = 1:timesteps
    if i < t_start
        % Small oscillations before lane change
        amplitude(i) = 0.1;
    elseif i >= t_start && i <= t_end
        % Larger oscillations during lane change, peaking in the middle
        normalized_pos = (i - t_start) / (t_end - t_start);
        amplitude(i) = 0.3 * sin(pi * normalized_pos); % Peaks in the middle
    else
        % Small oscillations after lane change
        amplitude(i) = 0.1;
    end
end

% Generate oscillations with varying frequency
oscillations = amplitude .* sin(2 * pi * 0.08 * t);

% Add the oscillations to the trajectory
oscillatory_traj = oscillatory_traj + oscillations;

%% Plot the trajectories
figure('Position', [100, 100, 800, 400]);
plot(oscillatory_traj, 'b-', 'LineWidth', 2);
hold on;
plot(ideal_traj, 'k--', 'LineWidth', 1.5);

% Add vertical lines for true start and end
plot([t_start, t_start], [-2, 4], 'g--', 'LineWidth', 1.5);
plot([t_end, t_end], [-2, 4], 'r--', 'LineWidth', 1.5);

% Add labels and formatting
xlabel('Time Steps');
ylabel('Lateral Position (m)');
title('Lane Change Trajectory with Oscillations');
grid on;
ylim([-2, 4]);
legend('Trajectory', 'Ideal Path', 'True Start', 'True End', 'Trigger Line', 'Location', 'best');

%% Generate several oscillatory trajectories with varying degrees of oscillation
% This creates trajectories with different levels of oscillations before the actual lane change

% Parameters to control oscillations
osc_amplitude = 0.25;     % Max amplitude of oscillations (reduced for milder effect)
osc_frequency = 0.05;     % Frequency of oscillations (reduced for fewer oscillations)
num_oscillations = 3;     % Target number of oscillations before lane change

% Create the base trajectory
problematic_traj = zeros(1, timesteps);
for t = 1:timesteps
    if t < t_start
        problematic_traj(t) = y_initial;
    elseif t >= t_start && t <= t_end
        progress = (t - t_start) / (t_end - t_start);
        problematic_traj(t) = y_initial + progress * (y_final - y_initial);
    else
        problematic_traj(t) = y_final;
    end
end

% Add milder pre-maneuver oscillations
pre_oscillations = zeros(1, timesteps);
for i = 1:t_start
    % Create just a few mild oscillations before lane change
    % Use a ramp-up function to make oscillations appear only in the latter part
    distance_to_start = (t_start - i) / t_start;
    if distance_to_start < 0.6  % Only add oscillations in the latter 60% before lane change
        ramp_factor = 1 - (distance_to_start / 0.6);  % Ramp from 0 to 1
        
        % Calculate phase to create exactly num_oscillations oscillations
        phase = 2 * pi * num_oscillations * (1 - distance_to_start);
        
        pre_oscillations(i) = osc_amplitude * ramp_factor * sin(phase);
    end
end

% Add some milder oscillations during the lane change too
during_oscillations = zeros(1, timesteps);
for i = t_start+1:t_end
    normalized_pos = (i - t_start) / (t_end - t_start);
    amplitude = 0.15 * sin(pi * normalized_pos);  % Reduced from 0.2
    during_oscillations(i) = amplitude * sin(2 * pi * osc_frequency * i);
end

% Combine all oscillations
problematic_traj = problematic_traj + pre_oscillations + during_oscillations;

%% Plot the problematic trajectory (failure case)
figure('Position', [100, 100, 800, 400]);
plot(problematic_traj, 'b-', 'LineWidth', 2);
hold on;

% Add the ideal path
ideal_line = zeros(1, timesteps);
for t = 1:timesteps
    if t < t_start
        ideal_line(t) = y_initial;
    elseif t >= t_start && t <= t_end
        progress = (t - t_start) / (t_end - t_start);
        ideal_line(t) = y_initial + progress * (y_final - y_initial);
    else
        ideal_line(t) = y_final;
    end
end
plot(ideal_line, 'k--', 'LineWidth', 1.5);

% Add vertical lines for true start and end
plot([t_start, t_start], [-2, 4], 'g--', 'LineWidth', 1.5);
plot([t_end, t_end], [-2, 4], 'r--', 'LineWidth', 1.5);



% Add labels and formatting
xlabel('Time Steps');
ylabel('Lateral Position (m)');
title('Figure 1: The failure case in an oscillation example');
grid on;
ylim([-2, 4]);
legend('Trajectory', 'Ideal Path', 'True Start', 'True End', 'Location', 'best');

%% WTMM Analysis on the problematic trajectory
% If the WTMM function is available, perform analysis to show the challenge

% Check if wtmm function exists
if exist('wtmm', 'file') == 2
    % Plot the WTMM analysis
    figure;
    try
        % Get the Holder exponents and plot WTMM
        holder_exponents_table = wtmm(problematic_traj, 'ScalingExponent', 'local');
        wtmm(problematic_traj, 'ScalingExponent', 'local');
        xlabel('Sample');
        ylabel('log2(Scale)');
        title('WTMM Analysis of Oscillatory Lane Change Trajectory');
        
        % Compute wavelet coefficients
        scales = 1:16; % Range of scales
        wavelet = 'gaus2'; % gaus2 wavelet
        coefficients = cwt(problematic_traj, scales, wavelet);
        
        % Additional analysis with the holder exponents
        fprintf('\nTrajectory Analysis:\n');
        fprintf('Number of significant holder exponent values: %d\n', size(holder_exponents_table, 1));
        
        % Find local minima in holder exponents (potential singularities)
        if ~isempty(holder_exponents_table)
            holder_values = holder_exponents_table(:, 2);
            [~, potential_singularities] = findpeaks(-holder_values); % Find dips in Holder values
            
            if ~isempty(potential_singularities)
                fprintf('Number of potential singularities detected: %d\n', length(potential_singularities));
                fprintf('Locations of potential singularities: ');
                fprintf('%d ', holder_exponents_table(potential_singularities, 1));
                fprintf('\n');
                
                % How many "false" singularities occur before the actual lane change?
                false_positives = sum(holder_exponents_table(potential_singularities, 1) < t_start);
                fprintf('Number of false positives before actual lane change: %d\n', false_positives);
            else
                fprintf('No potential singularities detected.\n');
            end
        end
    catch ME
        warning('Error in WTMM analysis: %s', ME.message);
        fprintf('Make sure the wtmm function is correctly installed and working.\n');
    end
else
    % If wtmm function is not available, try basic wavelet analysis instead
    fprintf('WTMM function not found. Performing basic wavelet analysis instead.\n');
    
    try
        % Compute wavelet coefficients using cwt
        scales = 1:64;
        coefficients = cwt(problematic_traj, scales, 'mexh'); % Mexican hat wavelet
        
        % Plot the scalogram
        figure;
        imagesc(1:timesteps, scales, abs(coefficients));
        set(gca, 'YDir', 'normal');
        colormap('jet');
        colorbar;
        hold on;
        
        % Add lines for true start and end
        plot([t_start, t_start], [1, 64], 'g--', 'LineWidth', 1.5);
        plot([t_end, t_end], [1, 64], 'r--', 'LineWidth', 1.5);
        
        % If there's a false positive crossing, mark it
        if exist('first_fp', 'var')
            plot([first_fp, first_fp], [1, 64], 'm:', 'LineWidth', 1.5);
        end
        
        xlabel('Time Steps');
        ylabel('Scale');
        title('Wavelet Transform Magnitude');
    catch
        warning('Basic wavelet analysis failed. Check if Wavelet Toolbox is available.');
    end
end

%% Explanation of the oscillation challenge
fprintf('\n');
fprintf('EXPLANATION OF THE OSCILLATION CHALLENGE:\n');
fprintf('========================================\n');
fprintf('The generated trajectories demonstrate a key challenge in lane change detection:\n');
fprintf('- Oscillations in the lateral position can cross detection thresholds\n');
fprintf('  before the actual lane change begins, causing false positives.\n\n');
fprintf('This is particularly problematic for rule-based methods that use fixed\n');
fprintf('thresholds on lateral position or velocity to detect lane changes.\n\n');
fprintf('When using WTMM-based methods, these oscillations create confounding maxima\n');
fprintf('lines that make it difficult to identify the true lane change events.\n\n');
fprintf('The WTMM-LHE method proposed in the paper addresses this by using local\n');
fprintf('Holder exponents to filter out these confounding maxima and focus on the\n');
fprintf('singularities that correspond to the actual lane change initiation.\n');