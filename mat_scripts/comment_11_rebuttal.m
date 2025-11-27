% Comprehensive demonstration of factors affecting Hölder exponents in constant regions
clear all; close all;

% Create time vector
t = 0:0.01:10;
N = length(t);

%% 1. MICROSTRUCTURES DEMONSTRATION
% Create a signal that appears constant but has tiny variations
signal1 = ones(size(t));
% Add almost imperceptible microstructure at t=4.5
idx = (t >= 4.45 & t <= 4.55);
signal1(idx) = signal1(idx) + 0.0005*sin(100*t(idx));

%% 2. NUMERICAL PRECISION EFFECTS DEMONSTRATION
% Create a signal with floating point precision variations
signal2 = ones(size(t));
% Add random noise at the level of numerical precision
rng(1); % For reproducibility
idx = (t >= 4.45 & t <= 4.55);
signal2(idx) = signal2(idx) + 1e-7*randn(size(t(idx)));

%% 3. EDGE EFFECTS DEMONSTRATION
% Create a signal that's constant but we'll analyze near a boundary
signal3 = ones(size(t));
% We'll compute Hölder exponents with different padding methods

%% 4. SCALE AVERAGING EFFECTS DEMONSTRATION
% Create a composite signal with different frequency components
signal4 = ones(size(t));
% Add very low amplitude, high frequency component
signal4 = signal4 + 0.001*sin(50*t);

%% 5. NEIGHBORING FEATURES INFLUENCE DEMONSTRATION
% Create a signal with a clear feature that influences nearby regions
signal5 = ones(size(t));
% Add a sharp peak at t=5
peak_idx = find(abs(t-5) < 0.05);
signal5(peak_idx) = 1.05;

%% CALCULATE HÖLDER EXPONENTS FOR ALL SIGNALS
% Function to calculate Hölder exponents
calculate_holder = @(sig, use_padding) compute_local_holder(sig, t, use_padding);

% Calculate Hölder exponents for each signal
[he1, wt1] = calculate_holder(signal1, true);
[he2, wt2] = calculate_holder(signal2, true);
[he3_nopad, wt3_nopad] = calculate_holder(signal3, false);
[he3_pad, wt3_pad] = calculate_holder(signal3, true);
[he4, wt4] = calculate_holder(signal4, true);
[he5, wt5] = calculate_holder(signal5, true);

%% PLOT RESULTS
figure('Position', [100, 100, 1200, 1500]);

% 1. MICROSTRUCTURES
subplot(5,2,1);
plot(t, signal1);
title('1. Signal with Microstructures');
ylabel('Amplitude');
xlim([0 10]);
ylim([0.999 1.001]);

subplot(5,2,2);
plot(t, he1);
title('Hölder Exponents - Microstructures');
ylabel('Hölder Exponent');
xlim([0 10]);
ylim([-0.5 2]);

% 2. NUMERICAL PRECISION
subplot(5,2,3);
plot(t, signal2);
title('2. Signal with Numerical Precision Variations');
ylabel('Amplitude');
xlim([0 10]);
ylim([0.9999 1.0001]);

subplot(5,2,4);
plot(t, he2);
title('Hölder Exponents - Numerical Precision');
ylabel('Hölder Exponent');
xlim([0 10]);
ylim([-0.5 2]);

% 3. EDGE EFFECTS
subplot(5,2,5);
plot(t, signal3);
title('3. Constant Signal (Edge Effects Analysis)');
ylabel('Amplitude');
xlim([0 10]);
ylim([0.999 1.001]);

subplot(5,2,6);
plot(t, he3_nopad, 'b-', t, he3_pad, 'r--');
title('Hölder Exponents - Edge Effects');
ylabel('Hölder Exponent');
legend('No Padding', 'With Padding');
xlim([0 10]);
ylim([-0.5 2]);

% 4. SCALE AVERAGING
subplot(5,2,7);
plot(t, signal4);
title('4. Signal with Scale Interactions');
ylabel('Amplitude');
xlim([0 10]);
ylim([0.998 1.002]);

subplot(5,2,8);
plot(t, he4);
title('Hölder Exponents - Scale Averaging Effects');
ylabel('Hölder Exponent');
xlim([0 10]);
ylim([-0.5 2]);

% 5. NEIGHBORING FEATURES
subplot(5,2,9);
plot(t, signal5);
title('5. Signal with Neighboring Feature Influence');
xlabel('Time');
ylabel('Amplitude');
xlim([0 10]);
ylim([0.99 1.06]);

subplot(5,2,10);
plot(t, he5);
title('Hölder Exponents - Neighboring Feature Influence');
xlabel('Time');
ylabel('Hölder Exponent');
xlim([0 10]);
ylim([-0.5 2]);

%% Function to compute local Holder exponent
function [holder_exponents, wt_coefs] = compute_local_holder(signal, t, use_padding)
    % Apply padding if requested
    if use_padding
        pad_length = 100;
        padded_signal = [ones(1,pad_length)*signal(1), signal, ones(1,pad_length)*signal(end)];
    else
        padded_signal = signal;
        pad_length = 0;
    end
    
    % Calculate wavelet transform
    scales = 2.^(0:0.25:6);
    coefs = cwt(padded_signal, scales, 'morl');
    wt_coefs = coefs;
    modulus = abs(coefs);
    
    % Calculate local Hölder exponents using robust regression
    holder_exponents = zeros(size(t));
    for i = 1:length(t)
        idx = i + pad_length;
        log_scales = log(scales)';
        log_modulus = log(modulus(:,idx));
        
        % Filter out any infinite or NaN values
        valid = isfinite(log_modulus);
        if sum(valid) > 3
            % Use robust regression
            [p,~] = robustfit(log_scales(valid), log_modulus(valid), 'huber');
            holder_exponents(i) = p(2); % Slope coefficient
        else
            holder_exponents(i) = NaN;
        end
    end
    
    % Apply light smoothing to reduce noise
    holder_exponents = movmean(holder_exponents, 5, 'omitnan');
end