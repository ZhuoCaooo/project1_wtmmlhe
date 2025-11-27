% close all;
% % Create a cell array to store the loaded variables
% peak_indices_all_cell = cell(1, 4); % 3 is the number of files you are loading
% 
% % Load each variable into the cell array
% peak_indices_all_cell{1} = load('good_tra_result_wtmm_vanilla.mat', 'peak_indices_all');
% peak_indices_all_cell{2} = load('good_tra_result_peaks.mat', 'peak_indices_all');
% peak_indices_all_cell{3} = load('good_tra_result_he.mat', 'peak_indices_all');
% peak_indices_all_cell{4} = load('good_tra_result_ground_truth.mat', 'ground_truth_all');
% peak_indices_all_cell{5} = load('good_tra_result_rules.mat', 'peak_indices_all');
% peak_indices_all_cell{6} = load('good_tra_result_tangent_lines.mat', 'peak_indices_all');
% 
% wtmm_vanilla_results = peak_indices_all_cell{1}.peak_indices_all;
% peaks_results = peak_indices_all_cell{2}.peak_indices_all;
% he_results = peak_indices_all_cell{3}.peak_indices_all;
% ground_truth = peak_indices_all_cell{4}.ground_truth_all;
% rules_results = peak_indices_all_cell{5}.peak_indices_all;
% tangent_lines_results = peak_indices_all_cell{6}.peak_indices_all;
% 
% % Extract ground truth values
% ground_truth_results = cell2mat(ground_truth);
% wtmm_vanilla_results = cell2mat(wtmm_vanilla_results);
% peaks_results = cell2mat(peaks_results);
% he_results = cell2mat(he_results);
% rules_results = cell2mat(rules_results);
% tangent_lines_results = cell2mat(tangent_lines_results);
% ground_truth_results = ground_truth_results + 5;
% % Calculate errors for each model
% error_wtmm = wtmm_vanilla_results - ground_truth_results;
% error_peaks = peaks_results - ground_truth_results;
% error_he = he_results - ground_truth_results;
% error_rules = rules_results - ground_truth_results;
% error_tangent_lines = tangent_lines_results - ground_truth_results;
% 
% % Define the value to subtract from
% subtract_value = 150; %6s traj.
% 
% % Compute the new values for wtmm_vanilla_results
% wtmm_vanilla_results_new = (subtract_value - wtmm_vanilla_results) / 25;
% 
% % Compute the new values for peaks_results
% peaks_results_new = (subtract_value - peaks_results) / 25;
% 
% % Compute the new values for he_results
% he_results_new = (subtract_value - he_results) / 25;
% 
% % Compute the new values for he_results
% rules_results_new = (subtract_value - rules_results) / 25;
% 
% % Compute the new values for ground_truth
% ground_truth_results_new = (subtract_value - ground_truth_results) / 25;
% 
% % Compute the new values for tangent_lines_results
% tangent_lines_results_new = (subtract_value - tangent_lines_results) / 25;
% 
% % Compute the empirical cumulative distribution functions
% [wtmm_f, wtmm_x] = ecdf(wtmm_vanilla_results_new);
% [peaks_f, peaks_x] = ecdf(peaks_results_new);
% [he_f, he_x] = ecdf(he_results_new);
% [rules_f, rules_x] = ecdf(rules_results_new);
% [truth_f, truth_x] = ecdf(ground_truth_results_new);
% [tangent_lines_f, tangent_lines_x] = ecdf(tangent_lines_results_new);
% 
% 
% % Compute the summary statistics
% wtmm_summary = [mean(wtmm_vanilla_results_new), median(wtmm_vanilla_results_new), min(wtmm_vanilla_results_new), max(wtmm_vanilla_results_new), std(wtmm_vanilla_results_new)];
% peaks_summary = [mean(peaks_results_new), median(peaks_results_new), min(peaks_results_new), max(peaks_results_new), std(peaks_results_new)];
% he_summary = [mean(he_results_new), median(he_results_new), min(he_results_new), max(he_results_new), std(he_results_new)];
% rules_summary = [mean(rules_results_new), median(rules_results_new), min(rules_results_new), max(rules_results_new), std(rules_results_new)];
% truth_summary = [mean(ground_truth_results_new), median(ground_truth_results_new), min(ground_truth_results_new), max(ground_truth_results_new), std(ground_truth_results_new)];
% tangent_lines_summary = [mean(tangent_lines_results_new), median(tangent_lines_results_new), min(tangent_lines_results_new), max(tangent_lines_results_new), std(tangent_lines_results_new)];
% 
% % Create a table
% summary_table = table(wtmm_summary', peaks_summary', he_summary', rules_summary', tangent_lines_summary', truth_summary', ...
%     'VariableNames', {'WTMM_Vanilla', 'Energy_Peaks', 'HE_Method', 'Rules_Based', 'Tangent_Lines', 'Ground_Truth'}, ...
%     'RowNames', {'Mean', 'Median', 'Minimum', 'Maximum', 'Standard Deviation'});
% 
% % Display the table
% disp(summary_table);
% 
% 
% % Compute PDFs from CDFs by deriving histograms
% num_bins = 50;  % Number of bins for histograms
% 
% % Get the common support (range) for the distributions
% x_min = min([wtmm_x; peaks_x; he_x; rules_x; truth_x]);
% x_max = max([wtmm_x; peaks_x; he_x; rules_x; truth_x]);
% 
% % Calculate histograms to approximate PDFs
% [wtmm_pdf, wtmm_edges] = histcounts(wtmm_vanilla_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% [peaks_pdf, peaks_edges] = histcounts(peaks_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% [he_pdf, he_edges] = histcounts(he_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% [rules_pdf, rules_edges] = histcounts(rules_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% [truth_pdf, truth_edges] = histcounts(ground_truth_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% [tangent_lines_pdf, tangent_lines_edges] = histcounts(tangent_lines_results_new, num_bins, 'Normalization', 'pdf', 'BinLimits', [x_min x_max]);
% % Approximate the bin centers
% bin_centers = (wtmm_edges(1:end-1) + wtmm_edges(2:end)) / 2;
% 
% % Calculate KL divergence comparing models with ground truth
% kl_wtmm_truth = compute_kl_divergence(wtmm_pdf, truth_pdf, bin_centers);
% kl_peaks_truth = compute_kl_divergence(peaks_pdf, truth_pdf, bin_centers);
% kl_he_truth = compute_kl_divergence(he_pdf, truth_pdf, bin_centers);
% kl_rules_truth = compute_kl_divergence(rules_pdf, truth_pdf, bin_centers);
% kl_tangent_lines_truth = compute_kl_divergence(tangent_lines_pdf, truth_pdf, bin_centers);
% 
% % Display KL divergence results
% fprintf('KL Divergence between WTMM Vanilla and Ground Truth: %.4f\n', kl_wtmm_truth);
% fprintf('KL Divergence between Peaks and Ground Truth: %.4f\n', kl_peaks_truth);
% fprintf('KL Divergence between HE and Ground Truth: %.4f\n', kl_he_truth);
% fprintf('KL Divergence between Rules-based and Ground Truth: %.4f\n', kl_rules_truth);
% fprintf('KL Divergence between TANGENT LINES and Ground Truth: %.4f\n', kl_tangent_lines_truth);
% 
% 
% 
% 
% % Combine error data into a table
% error_table = table(error_wtmm, error_peaks, error_he, error_rules, error_tangent_lines);
% 
% % Define new variable names
% error_table.Properties.VariableNames = {'WTMM', 'Wavelet Energy Peaks', 'WTMM-H.E.', 'Speed Threshold', 'Tangent Lines'};
% 
% % Define the CSV file name
% csvFileName = 'error_data.csv';
% 
% % Write the table to a CSV file
% writetable(error_table, csvFileName);
% 
% 
% 
% 
% % Function to calculate KL divergence
% function kl = compute_kl_divergence(p, q, bin_centers)
%     % Avoid log(0) by adding a small value (epsilon) to prevent NaNs
%     epsilon = 1e-10;
%     p = p + epsilon;
%     q = q + epsilon;
% 
%     % Calculate KL divergence
%     kl = sum(p .* log(p ./ q)) * (bin_centers(2) - bin_centers(1));  % Integral approximation
% end











% meta-tra
% Create a cell array to store the loaded variables
peak_indices_all_cell = cell(1, 4); % 3 is the number of files you are loading

% Load each variable into the cell array
peak_indices_all_cell{1} = load('500_tra_wtmm_m1.mat', 'peak_indices_all');
peak_indices_all_cell{2} = load('500_tra_peaks_m1.mat', 'peak_indices_all');
peak_indices_all_cell{3} = load('500_tra_he_m1.mat', 'peak_indices_all');
peak_indices_all_cell{4} = load('500_tra_rules_m1.mat', 'peak_indices_all');
peak_indices_all_cell{5} = load('500_tra_tangent_lines_m1.mat', 'peak_indices_all');

wtmm_vanilla_results = peak_indices_all_cell{1}.peak_indices_all;
peaks_results = peak_indices_all_cell{2}.peak_indices_all;
he_results = peak_indices_all_cell{3}.peak_indices_all;
rules_results = peak_indices_all_cell{4}.peak_indices_all;
tangent_lines_results = peak_indices_all_cell{5}.peak_indices_all;

% Extract ground truth values
wtmm_vanilla_results = cell2mat(wtmm_vanilla_results);
peaks_results = cell2mat(peaks_results);
he_results = cell2mat(he_results);
rules_results = cell2mat(rules_results);
tangent_lines_results = cell2mat(tangent_lines_results);

% Define the value to subtract from
subtract_value = 150; %6s traj.

% Compute the new values for wtmm_vanilla_results
wtmm_vanilla_results_new = (subtract_value - wtmm_vanilla_results) / 25;

% Compute the new values for peaks_results
peaks_results_new = (subtract_value - peaks_results) / 25;

% Compute the new values for he_results
he_results_new = (subtract_value - he_results) / 25;

% Compute the new values for he_results
rules_results_new = (subtract_value - rules_results) / 25;

% Compute the new values for tangent_lines_results
tangent_lines_results_new = (subtract_value - tangent_lines_results) / 25;

% Compute the empirical cumulative distribution functions
[wtmm_f, wtmm_x] = ecdf(wtmm_vanilla_results_new);
[peaks_f, peaks_x] = ecdf(peaks_results_new);
[he_f, he_x] = ecdf(he_results_new);
[rules_f, rules_x] = ecdf(rules_results_new);
[tangent_lines_f, tangent_lines_x] = ecdf(tangent_lines_results_new);

% Define the desired line width
line_width = 2; % Adjust the value to get the desired thickness

% Plot the empirical cumulative distribution functions with bolder lines
figure;
plot(wtmm_x, wtmm_f, 'LineWidth', line_width, 'DisplayName', 'WTMM-lines'); % WTMM lines with bolder lines
hold on;
plot(peaks_x, peaks_f, 'LineWidth', line_width, 'DisplayName', 'WTMM Energy Peaks'); % WTMM peaks with bolder lines
plot(he_x, he_f, 'LineWidth', line_width, 'DisplayName', 'WTMM-H.E.'); % H.E. with bolder lines
plot(rules_x, rules_f, 'LineWidth', line_width, 'DisplayName', 'Speed Threshold'); % Rules-based with bolder lines
plot(tangent_lines_x, tangent_lines_f, 'LineWidth', line_width, 'DisplayName', 'Tangent Lines'); % Rules-based with bolder lines

% Set labels and title with larger font sizes
xlabel('Time(s)', 'FontSize', 20);
ylabel('Cumulative Proportion', 'FontSize', 20);
title('Empirical Cumulative Distribution Function (ECDF)', 'FontSize', 20);

% Set the legend with a larger font size
legend('FontSize', 20); % Set the font size of the legend


% Compute the summary statistics
wtmm_summary = [mean(wtmm_vanilla_results_new), median(wtmm_vanilla_results_new), min(wtmm_vanilla_results_new), max(wtmm_vanilla_results_new), std(wtmm_vanilla_results_new)];
peaks_summary = [mean(peaks_results_new), median(peaks_results_new), min(peaks_results_new), max(peaks_results_new), std(peaks_results_new)];
he_summary = [mean(he_results_new), median(he_results_new), min(he_results_new), max(he_results_new), std(he_results_new)];
rules_summary = [mean(rules_results_new), median(rules_results_new), min(rules_results_new), max(rules_results_new), std(rules_results_new)];
tangent_lines_summary = [mean(tangent_lines_results_new), median(tangent_lines_results_new), min(tangent_lines_results_new), max(tangent_lines_results_new), std(tangent_lines_results_new)];

% Create a table
summary_table = table(wtmm_summary', peaks_summary', he_summary',rules_summary', tangent_lines_summary', 'VariableNames', {'WTMM Lines', 'WTMM Energy Peaks', 'WTMM-H.E', 'Speed Threshold', 'Tangent Lines'}, 'RowNames', {'Mean', 'Median', 'Minimum', 'Maximum', 'Standard Deviation'});

% Display the table
disp(summary_table);



% meta-tra
% Create a cell array to store the loaded variables
peak_indices_all_cell = cell(1, 4); % 3 is the number of files you are loading

% Load each variable into the cell array
peak_indices_all_cell{1} = load('500_tra_wtmm_m2.mat', 'peak_indices_all');
peak_indices_all_cell{2} = load('500_tra_peaks_m2.mat', 'peak_indices_all');
peak_indices_all_cell{3} = load('500_tra_he_m2.mat', 'peak_indices_all');
peak_indices_all_cell{4} = load('500_tra_rules_m2.mat', 'peak_indices_all');
peak_indices_all_cell{5} = load('500_tra_tangent_lines_m2.mat', 'peak_indices_all');

wtmm_vanilla_results = peak_indices_all_cell{1}.peak_indices_all;
peaks_results = peak_indices_all_cell{2}.peak_indices_all;
he_results = peak_indices_all_cell{3}.peak_indices_all;
rules_results = peak_indices_all_cell{4}.peak_indices_all;
tangent_lines_results = peak_indices_all_cell{5}.peak_indices_all;
% Extract ground truth values
wtmm_vanilla_results = cell2mat(wtmm_vanilla_results);
peaks_results = cell2mat(peaks_results);
he_results = cell2mat(he_results);
rules_results = cell2mat(rules_results);
tangent_lines_results = cell2mat(tangent_lines_results);

% Define the value to subtract from
subtract_value = 150; %6s traj.

% Compute the new values for wtmm_vanilla_results
wtmm_vanilla_results_new = (subtract_value - wtmm_vanilla_results) / 25;

% Compute the new values for peaks_results
peaks_results_new = (subtract_value - peaks_results) / 25;

% Compute the new values for he_results
he_results_new = (subtract_value - he_results) / 25;

% Compute the new values for he_results
rules_results_new = (subtract_value - rules_results) / 25;

% Compute the new values for tangent_lines_results
tangent_lines_results_new = (subtract_value - tangent_lines_results) / 25;

% Compute the empirical cumulative distribution functions
[wtmm_f, wtmm_x] = ecdf(wtmm_vanilla_results_new);
[peaks_f, peaks_x] = ecdf(peaks_results_new);
[he_f, he_x] = ecdf(he_results_new);
[rules_f, rules_x] = ecdf(rules_results_new);
[tangent_lines_f, tangent_lines_x] = ecdf(tangent_lines_results_new);

% Define the desired line width
line_width = 2; % Adjust the value to get the desired thickness

% Plot the empirical cumulative distribution functions with bolder lines
figure;
plot(wtmm_x, wtmm_f, 'LineWidth', line_width, 'DisplayName', 'WTMM-lines'); % WTMM lines with bolder lines
hold on;
plot(peaks_x, peaks_f, 'LineWidth', line_width, 'DisplayName', 'WTMM Energy Peaks'); % WTMM peaks with bolder lines
plot(he_x, he_f, 'LineWidth', line_width, 'DisplayName', 'WTMM-H.E.'); % H.E. with bolder lines
plot(rules_x, rules_f, 'LineWidth', line_width, 'DisplayName', 'Rules-based'); % Rules-based with bolder lines
plot(tangent_lines_x, tangent_lines_f, 'LineWidth', line_width, 'DisplayName', 'Tangent Lines'); % Rules-based with bolder lines

% Set labels and title with larger font sizes
xlabel('Time(s)', 'FontSize', 20);
ylabel('Cumulative Proportion', 'FontSize', 20);
title('Empirical Cumulative Distribution Function (ECDF)', 'FontSize', 20);

% Set the legend with a larger font size
legend('FontSize', 20); % Set the font size of the legend


% Compute the summary statistics
wtmm_summary = [mean(wtmm_vanilla_results_new), median(wtmm_vanilla_results_new), min(wtmm_vanilla_results_new), max(wtmm_vanilla_results_new), std(wtmm_vanilla_results_new)];
peaks_summary = [mean(peaks_results_new), median(peaks_results_new), min(peaks_results_new), max(peaks_results_new), std(peaks_results_new)];
he_summary = [mean(he_results_new), median(he_results_new), min(he_results_new), max(he_results_new), std(he_results_new)];
rules_summary = [mean(rules_results_new), median(rules_results_new), min(rules_results_new), max(rules_results_new), std(rules_results_new)];
tangent_lines_summary = [mean(tangent_lines_results_new), median(tangent_lines_results_new), min(tangent_lines_results_new), max(tangent_lines_results_new), std(tangent_lines_results_new)];
% Create a table
summary_table = table(wtmm_summary', peaks_summary', he_summary',rules_summary', tangent_lines_summary', 'VariableNames', {'WTMM Lines', 'WTMM Energy Peaks', 'WTMM-H.E', 'Speed Threshold', 'Tangent Lines'}, 'RowNames', {'Mean', 'Median', 'Minimum', 'Maximum', 'Standard Deviation'});

% Display the table
disp(summary_table);