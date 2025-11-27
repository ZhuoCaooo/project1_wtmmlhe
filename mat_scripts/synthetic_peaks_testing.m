close all;
% This is the scipt for synthetic testing of wtmm energy peaks method
% Define parameters
num_profiles = 50;  % Number of profiles
timesteps = 600;    % Total number of timesteps
window_size = 25;    % Moving average window size

% Generate random parameters for each profile
X1_values = 5 + rand(1, num_profiles) * 10;  % Random initial constant values between 5 and 15
X2_values = rand(1, num_profiles) * 3;   % Random final constant values between 0 and 3
T1_values = 100 + round(rand(1, num_profiles) * 100); % Random T1 values between 50 and 150
T2_values = 50 + round(rand(1, num_profiles) * 200); % Random T2 values between 50 and 250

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
peak_indices_all = cell(1, 50);


% Define parameters for noise
SNR = 55; % Desired signal-to-noise ratio (SNR)

for i = 1:50
    close all;
    % disp('ground truth turning_points:');
    % disp(turning_points{i});

    signal = signals{i};
    signal_smoothed = signals_smoothed{i};
    % Store the noisy signal
    signal_noisy= zeros(1,length(signal));

    % for j = 1:length(signal)
    % 
    %     % Calculate the power of the signal
    %     signal_power = signal(j)^2;
    % 
    %     % Calculate the power of noise required to achieve the desired SNR
    %     noise_power = signal_power / (10^(SNR / 10));
    % 
    %     % Generate Gaussian noise with the calculated power
    %     noise = sqrt(noise_power) * randn();
    % 
    %     % Add the noise to the original y_position value
    %     signal_noisy(j) = signal(j) + noise;
    % end

    for j = 1:length(signal_smoothed)

        % Calculate the power of the signal
        signal_power = signal_smoothed(j)^2;

        % Calculate the power of noise required to achieve the desired SNR
        noise_power = signal_power / (10^(SNR / 10));

        % Generate Gaussian noise with the calculated power
        noise = sqrt(noise_power) * randn();

        % Add the noise to the original y_position value
        signal_noisy(j) = signal_smoothed(j) + noise;
    end

    scales = 1:16; % Range of scales
    wavelet = 'gaus2'; % gaus2 wavelet

    % The used signal
    signal_using = signal_smoothed;

    % Compute wavelet coefficients
    coefficients = cwt(signal_using, scales, wavelet);

    % Compute energy at each scale
    energy = abs(coefficients).^2;
    
    % Integrate energy over all scales for each time step
    total_energy = trapz(energy, 1); % Integrate along the scale dimension
    
    % Compute average wavelet-based energy
    average_energy = total_energy / max(scales);
    
    % Define the range of time steps to analyze
    start_time = 50;
    end_time = 550;
    
    % Compute the number of timesteps
    num_timesteps = length(average_energy);
    
    % % Plot average energy distribution and smoothed signal
    % figure;
    % 
    % % Subplot for average energy distribution
    % subplot(2,1,2);
    % plot(start_time:end_time, average_energy(start_time:end_time));
    % xlabel('Temporal Steps');
    % ylabel('Average Energy');
    % title(['Signal ', num2str(i), ' - Average Wavelet-Based Energy (Time Steps ', num2str(start_time), ' to ', num2str(end_time), ')']);
    % 
    % % Subplot for  signal
    % subplot(2,1,1);
    % plot(start_time:end_time, signal_using(start_time:end_time)); % Assuming signal_smoothed is a vector
    % xlabel('Temporal Steps');
    % ylabel('Signal');
    % title(['Signal ', num2str(i), ' - Signal (Time Steps ', num2str(start_time), ' to ', num2str(end_time), ')']);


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
    if numel(peaks) < 2
        disp('Less than two peaks found.');
        return; % Exit the script or handle as necessary
    end
    
    % Find the two highest peaks
    [sorted_peaks, sorted_indices] = sort(peaks, 'descend');
    peak1_value = sorted_peaks(1); 
    peak2_value = sorted_peaks(2);
    peak1_index = peak_indices(sorted_indices(1));
    peak2_index = peak_indices(sorted_indices(2));
    peak_indexes = sort([peak1_index, peak2_index], 'ascend');
    peak1_index = peak_indexes(1);
    peak2_index = peak_indexes(2);
    
    % % Display the two highest peaks and their indices
    % disp(['Peak1 at index: ', num2str(peak1_index)]);
    % disp(['Peak2 at index: ', num2str(peak2_index)]);

    % Store peak indices for current profile
    peak_indices_all{i} = [peak1_index, peak2_index];

end

% Initialize arrays to store errors for each profile and each peak index
errors = zeros(2, 50);

% Iterate over each profile
for i = 1:50
    % Extract peak indices for current profile
    peak_indices = peak_indices_all{i};
    
    % Extract ground truth turning points for current profile
    ground_truth = turning_points{i};
    
    % Calculate errors for each peak index separately
    for j = 1:2
        errors(j, i) = abs(peak_indices(j) - ground_truth(j));
    end
end

% Compute average error and standard deviation across all profiles for each peak index
average_error = mean(errors, 2);
std_deviation_error = std(errors, 0, 2);  % Standard deviation calculation

% Display average errors and standard deviations for each peak index
disp(['Average error for peak index 1: ', num2str(average_error(1))]);
disp(['Average error for peak index 2: ', num2str(average_error(2))]);
disp(['Standard deviation of error for peak index 1: ', num2str(std_deviation_error(1))]);
disp(['Standard deviation of error for peak index 2: ', num2str(std_deviation_error(2))]);
