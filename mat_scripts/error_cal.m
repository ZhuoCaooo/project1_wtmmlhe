load('maneuver_1_exe_x.mat');
load('maneuver_2_exe_x.mat');
load('maneuver_1_exe_x_noise_55.mat');
load('maneuver_2_exe_x_noise_55.mat');
load('maneuver_1_exe_x_noise_25.mat');
load('maneuver_2_exe_x_noise_25.mat');


% Calculate the absolute error between ground truth and noisy data
error = abs(maneuver_1_exe_x - maneuver_1_exe_x_noise_25);

% Calculate mean error
mean_error = mean(error);

% Calculate standard deviation of the error
std_deviation = std(error);

% Display the results
disp(['Mean Error: ', num2str(mean_error)]);
disp(['Standard Deviation: ', num2str(std_deviation)]);