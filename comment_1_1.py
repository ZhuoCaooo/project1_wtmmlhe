import os
import pickle
import numpy as np
import matplotlib.pyplot as plt
from scipy import signal
from scipy.fft import fft, fftfreq
from scipy.stats import mannwhitneyu
import pandas as pd
import seaborn as sns
from matplotlib.gridspec import GridSpec
from sklearn.decomposition import PCA
from sklearn.preprocessing import StandardScaler


def load_trajectory_data(input_dir="../output_p1_revision"):
    """
    Load all trajectory data from pickle files
    Returns a list of loaded trajectory data
    """
    all_trajectory_data = []
    for i in range(1, 61):
        number = "{0:0=2d}".format(i)
        filename = os.path.join(input_dir, f"result{number}.pickle")

        if os.path.exists(filename):
            with open(filename, 'rb') as f:
                try:
                    result = pickle.load(f)
                    all_trajectory_data.append(result)
                    print(f"Loaded {filename}")
                except Exception as e:
                    print(f"Error loading {filename}: {e}")
        else:
            print(f"File not found: {filename}")

    return all_trajectory_data


def extract_lateral_movements(all_data, sample_rate=25.0):
    """
    Extract lateral position changes (delta_y) from trajectory data with enhanced metadata
    Args:
        all_data: List of trajectory datasets
        sample_rate: Sampling rate in Hz, default is 25 Hz

    Returns:
        Dictionary with trajectory data and metadata
    """
    lane_change_data = []
    lane_keeping_data = []

    for dataset_idx, dataset in enumerate(all_data):
        for traj_idx, (trajectory, direction) in enumerate(dataset):
            # Check if it's a lane change trajectory or lane keeping
            is_lane_change = any(d != 0 for d in direction)

            # Extract delta_y (lateral position) from each trajectory
            lateral_positions = np.array([frame[2] for frame in trajectory])

            # Calculate time indices
            time_indices = np.arange(len(lateral_positions)) / sample_rate

            # Calculate lateral velocity and acceleration
            lat_velocity = np.zeros_like(lateral_positions)
            lat_velocity[1:] = np.diff(lateral_positions) * sample_rate

            lat_acceleration = np.zeros_like(lateral_positions)
            lat_acceleration[2:] = np.diff(lat_velocity[1:]) * sample_rate

            # Create metadata
            metadata = {
                "dataset_idx": dataset_idx,
                "traj_idx": traj_idx,
                "is_lane_change": is_lane_change,
                "length": len(lateral_positions),
                "duration": len(lateral_positions) / sample_rate,
                "max_lateral_pos": np.max(lateral_positions),
                "min_lateral_pos": np.min(lateral_positions),
                "range_lateral_pos": np.max(lateral_positions) - np.min(lateral_positions),
                "max_velocity": np.max(np.abs(lat_velocity)),
                "max_acceleration": np.max(np.abs(lat_acceleration))
            }

            traj_data = {
                "lateral_pos": lateral_positions,
                "time": time_indices,
                "velocity": lat_velocity,
                "acceleration": lat_acceleration,
                "direction": direction,
                "metadata": metadata
            }

            if is_lane_change:
                lane_change_data.append(traj_data)
            else:
                lane_keeping_data.append(traj_data)

    return {
        "lane_change": lane_change_data,
        "lane_keeping": lane_keeping_data
    }


def noise_quantification(trajectories, sample_rate=25.0):
    """
    Quantify noise in trajectories using multiple metrics

    Args:
        trajectories: List of trajectory data dictionaries
        sample_rate: Sampling rate in Hz

    Returns:
        Dictionary with detailed noise metrics and individual trajectory data
    """
    results = {
        "metrics": {},
        "individual_metrics": []
    }

    # Track all SNR values for distribution analysis
    all_snr_values = []
    all_jitter_values = []
    all_noise_std_values = []

    for traj in trajectories:
        lateral_pos = traj["lateral_pos"]

        if len(lateral_pos) < 10:  # Skip very short trajectories
            continue

        # Individual metrics for this trajectory
        traj_metrics = {}

        # 1. Calculate jitter (frame-to-frame changes)
        jitter = np.abs(np.diff(lateral_pos))
        avg_jitter = np.mean(jitter)
        traj_metrics["avg_jitter"] = avg_jitter
        all_jitter_values.append(avg_jitter)

        # 2. Standard deviation of jitter
        std_jitter = np.std(jitter)
        traj_metrics["std_jitter"] = std_jitter

        # 3. Signal-to-noise ratio estimation
        # Use a Savitzky-Golay filter to separate signal from noise
        window_length = min(15, len(lateral_pos) - (len(lateral_pos) % 2) - 1)  # Ensure odd and valid window
        if window_length >= 5:
            try:
                signal_component = signal.savgol_filter(lateral_pos, window_length, 3)
                noise_component = lateral_pos - signal_component

                # Calculate SNR
                signal_power = np.mean(signal_component ** 2)
                noise_power = np.mean(noise_component ** 2)

                if noise_power > 0:
                    snr = 10 * np.log10(signal_power / noise_power)
                    traj_metrics["snr_db"] = snr
                    all_snr_values.append(snr)

                # Noise standard deviation
                noise_std = np.std(noise_component)
                traj_metrics["noise_std"] = noise_std
                all_noise_std_values.append(noise_std)

                # Store signal and noise components for possible later visualization
                traj_metrics["signal_component"] = signal_component
                traj_metrics["noise_component"] = noise_component
            except Exception as e:
                print(f"Error in SNR calculation: {e}")

        # 4. Frequency domain analysis
        if len(lateral_pos) >= 32:  # Need enough points for meaningful frequency analysis
            # Apply FFT
            yf = fft(lateral_pos)
            xf = fftfreq(len(lateral_pos), 1 / sample_rate)

            # Get positive frequencies only
            pos_mask = xf > 0
            pos_freq = xf[pos_mask]
            pos_amplitude = np.abs(yf[pos_mask])

            if len(pos_freq) > 0:
                # Find dominant frequency
                max_idx = np.argmax(pos_amplitude)
                dominant_freq = pos_freq[max_idx]
                traj_metrics["dominant_freq"] = dominant_freq

                # Calculate power in different frequency bands
                # Low frequency: 0-0.5 Hz (slow movements)
                # Mid frequency: 0.5-2 Hz (intentional movements)
                # High frequency: >2 Hz (likely noise)
                low_mask = (pos_freq > 0) & (pos_freq <= 0.5)
                mid_mask = (pos_freq > 0.5) & (pos_freq <= 2.0)
                high_mask = pos_freq > 2.0

                low_power = np.sum(pos_amplitude[low_mask] ** 2) if np.any(low_mask) else 0
                mid_power = np.sum(pos_amplitude[mid_mask] ** 2) if np.any(mid_mask) else 0
                high_power = np.sum(pos_amplitude[high_mask] ** 2) if np.any(high_mask) else 0
                total_power = low_power + mid_power + high_power

                if total_power > 0:
                    traj_metrics["low_freq_power_ratio"] = low_power / total_power
                    traj_metrics["mid_freq_power_ratio"] = mid_power / total_power
                    traj_metrics["high_freq_power_ratio"] = high_power / total_power

                    # Store frequency analysis for potential visualization
                    traj_metrics["fft_freq"] = pos_freq
                    traj_metrics["fft_amplitude"] = pos_amplitude

        # Add to individual metrics
        results["individual_metrics"].append(traj_metrics)

    # Calculate aggregate metrics
    results["metrics"]["avg_jitter"] = np.mean(all_jitter_values) if all_jitter_values else None
    results["metrics"]["median_jitter"] = np.median(all_jitter_values) if all_jitter_values else None
    results["metrics"]["std_jitter"] = np.std(all_jitter_values) if all_jitter_values else None

    results["metrics"]["avg_snr_db"] = np.mean(all_snr_values) if all_snr_values else None
    results["metrics"]["median_snr_db"] = np.median(all_snr_values) if all_snr_values else None
    results["metrics"]["min_snr_db"] = np.min(all_snr_values) if all_snr_values else None
    results["metrics"]["max_snr_db"] = np.max(all_snr_values) if all_snr_values else None

    results["metrics"]["avg_noise_std"] = np.mean(all_noise_std_values) if all_noise_std_values else None

    # Add all raw values for distribution plots
    results["raw_values"] = {
        "snr_db_values": all_snr_values,
        "jitter_values": all_jitter_values,
        "noise_std_values": all_noise_std_values
    }

    return results


def oscillatory_pattern_analysis(trajectories, sample_rate=25.0):
    """
    Analyze trajectories for oscillatory patterns with enhanced detection

    Args:
        trajectories: List of trajectory data dictionaries
        sample_rate: Sampling rate in Hz

    Returns:
        Dictionary with oscillation metrics and per-trajectory data
    """
    results = {
        "metrics": {},
        "individual_metrics": [],
        "oscillatory_trajectories": []
    }

    # Thresholds for oscillation detection
    min_zero_crossings = 3  # Minimum number of zero crossings to consider oscillatory
    zero_crossing_density_threshold = 0.1  # Minimum density of zero crossings

    for traj_idx, traj in enumerate(trajectories):
        lateral_pos = traj["lateral_pos"]

        if len(lateral_pos) < 15:  # Skip very short trajectories
            continue

        # Calculate individual metrics
        traj_metrics = {"traj_idx": traj_idx}

        # Calculate first and second derivatives
        velocity = np.diff(lateral_pos)
        accel = np.diff(velocity) if len(velocity) > 1 else np.array([])

        if len(accel) < 3:
            continue

        # Find zero crossings in acceleration (indicator of oscillation)
        zero_crossings_indices = np.where(np.diff(np.signbit(accel)))[0]
        zero_crossings_count = len(zero_crossings_indices)
        zero_crossings_density = zero_crossings_count / len(accel)

        traj_metrics["zero_crossings_count"] = zero_crossings_count
        traj_metrics["zero_crossings_density"] = zero_crossings_density

        # Spectral analysis for oscillation frequency
        if len(lateral_pos) >= 32:
            # Apply FFT
            yf = fft(lateral_pos)
            xf = fftfreq(len(lateral_pos), 1 / sample_rate)

            # Get positive frequencies only
            pos_mask = xf > 0
            pos_freq = xf[pos_mask]
            pos_amplitude = np.abs(yf[pos_mask])

            if len(pos_freq) > 0:
                # Find peak frequencies (excluding very low freq components)
                relevant_mask = pos_freq > 0.1  # Frequencies above 0.1 Hz
                if np.any(relevant_mask):
                    relevant_freq = pos_freq[relevant_mask]
                    relevant_amplitude = pos_amplitude[relevant_mask]

                    # Find peaks in the frequency domain
                    peaks, _ = signal.find_peaks(relevant_amplitude, height=0.2 * np.max(relevant_amplitude))

                    if len(peaks) > 0:
                        # Sort peaks by amplitude
                        peak_amplitudes = relevant_amplitude[peaks]
                        peak_freqs = relevant_freq[peaks]
                        sorted_indices = np.argsort(peak_amplitudes)[::-1]  # Descending order

                        traj_metrics["peak_frequencies"] = peak_freqs[sorted_indices][:3].tolist()  # Top 3 peaks
                        traj_metrics["peak_amplitudes"] = peak_amplitudes[sorted_indices][:3].tolist()  # Top 3 peaks

                        # Dominant oscillation frequency
                        traj_metrics["dominant_freq"] = peak_freqs[sorted_indices][0] if len(
                            sorted_indices) > 0 else None

                        # Store FFT data for potential visualization
                        traj_metrics["fft_freq"] = pos_freq
                        traj_metrics["fft_amplitude"] = pos_amplitude

        # Check if this trajectory is considered oscillatory based on the metrics
        is_oscillatory = (
                zero_crossings_count >= min_zero_crossings and
                zero_crossings_density >= zero_crossing_density_threshold
        )

        traj_metrics["is_oscillatory"] = is_oscillatory

        if is_oscillatory:
            # Add extra metrics for oscillatory trajectories

            # Calculate amplitude of oscillation (peak-to-peak)
            # Use a bandpass filter to isolate the oscillatory component
            if "dominant_freq" in traj_metrics and traj_metrics["dominant_freq"] is not None:
                try:
                    # Design bandpass filter around dominant frequency
                    dominant_freq = traj_metrics["dominant_freq"]
                    low_cutoff = max(0.1, dominant_freq * 0.5)  # Lower bound
                    high_cutoff = min(sample_rate / 2 - 0.1, dominant_freq * 2.0)  # Upper bound

                    b, a = signal.butter(3, [low_cutoff, high_cutoff], btype='band', fs=sample_rate)
                    filtered_signal = signal.filtfilt(b, a, lateral_pos)

                    # Calculate peak-to-peak amplitude
                    amplitude = np.max(filtered_signal) - np.min(filtered_signal)
                    traj_metrics["oscillation_amplitude"] = amplitude

                    # Store filtered signal for visualization
                    traj_metrics["filtered_signal"] = filtered_signal
                except Exception as e:
                    print(f"Error in oscillation amplitude calculation: {e}")

            # Add to list of oscillatory trajectories
            results["oscillatory_trajectories"].append({
                "traj_idx": traj_idx,
                "lateral_pos": lateral_pos,
                "velocity": velocity,
                "acceleration": accel,
                "zero_crossings_indices": zero_crossings_indices,
                "metrics": traj_metrics
            })

        # Add metrics to individual results
        results["individual_metrics"].append(traj_metrics)

    # Calculate aggregate metrics
    oscillatory_count = len(results["oscillatory_trajectories"])
    total_trajectories = len(results["individual_metrics"])

    results["metrics"][
        "oscillatory_percentage"] = oscillatory_count / total_trajectories if total_trajectories > 0 else 0
    results["metrics"]["oscillatory_count"] = oscillatory_count
    results["metrics"]["total_trajectories"] = total_trajectories

    if oscillatory_count > 0:
        # Extract metrics from oscillatory trajectories
        zero_crossings_counts = [
            t["metrics"]["zero_crossings_count"]
            for t in results["oscillatory_trajectories"]
        ]

        zero_crossings_densities = [
            t["metrics"]["zero_crossings_density"]
            for t in results["oscillatory_trajectories"]
        ]

        dominant_freqs = [
            t["metrics"]["dominant_freq"]
            for t in results["oscillatory_trajectories"]
            if "dominant_freq" in t["metrics"] and t["metrics"]["dominant_freq"] is not None
        ]

        if zero_crossings_counts:
            results["metrics"]["avg_zero_crossings"] = np.mean(zero_crossings_counts)
            results["metrics"]["max_zero_crossings"] = np.max(zero_crossings_counts)

        if zero_crossings_densities:
            results["metrics"]["avg_zero_crossing_density"] = np.mean(zero_crossings_densities)

        if dominant_freqs:
            results["metrics"]["avg_dominant_freq"] = np.mean(dominant_freqs)
            results["metrics"]["dominant_freq_range"] = [np.min(dominant_freqs), np.max(dominant_freqs)]

    return results


def temporal_discontinuity_detection(trajectories, sample_rate=25.0):
    """
    Detect temporal discontinuities in trajectories with enhanced detection

    Args:
        trajectories: List of trajectory data dictionaries
        sample_rate: Sampling rate in Hz

    Returns:
        Dictionary with discontinuity metrics and affected trajectories
    """
    results = {
        "metrics": {},
        "individual_metrics": [],
        "discontinuous_trajectories": []
    }

    # Thresholds
    large_position_jump_threshold = 0.3  # m
    large_velocity_jump_threshold = 0.8  # m/s

    for traj_idx, traj in enumerate(trajectories):
        lateral_pos = traj["lateral_pos"]
        velocity = traj["velocity"]

        if len(lateral_pos) < 10:  # Skip very short trajectories
            continue

        # Calculate individual metrics
        traj_metrics = {"traj_idx": traj_idx}

        # 1. Check for large jumps in position
        position_changes = np.abs(np.diff(lateral_pos))
        large_position_jumps = np.where(position_changes > large_position_jump_threshold)[0]

        # 2. Check for large jumps in velocity
        velocity_changes = np.abs(np.diff(velocity[1:]))  # Skipping first element since velocity[0]=0
        large_velocity_jumps = np.where(velocity_changes > large_velocity_jump_threshold)[0]

        # Convert to timestamps
        large_position_jump_times = large_position_jumps / sample_rate if len(large_position_jumps) > 0 else []
        large_velocity_jump_times = large_velocity_jumps / sample_rate if len(large_velocity_jumps) > 0 else []

        # Combine all discontinuities (unique indices)
        all_jumps = np.unique(np.concatenate([large_position_jumps, large_velocity_jumps])) if len(
            large_position_jumps) > 0 or len(large_velocity_jumps) > 0 else np.array([])

        # Store metrics
        traj_metrics["large_position_jumps_count"] = len(large_position_jumps)
        traj_metrics["large_velocity_jumps_count"] = len(large_velocity_jumps)
        traj_metrics["total_discontinuities"] = len(all_jumps)
        traj_metrics["has_discontinuities"] = len(all_jumps) > 0

        if len(all_jumps) > 0:
            # Further analyze the discontinuities
            discontinuity_magnitudes = position_changes[all_jumps]
            traj_metrics["max_discontinuity_magnitude"] = np.max(discontinuity_magnitudes) if len(
                discontinuity_magnitudes) > 0 else 0
            traj_metrics["avg_discontinuity_magnitude"] = np.mean(discontinuity_magnitudes) if len(
                discontinuity_magnitudes) > 0 else 0

            # Store indices for visualization
            traj_metrics["discontinuity_indices"] = all_jumps.tolist()

            # Add to list of discontinuous trajectories
            results["discontinuous_trajectories"].append({
                "traj_idx": traj_idx,
                "lateral_pos": lateral_pos,
                "velocity": velocity,
                "discontinuity_indices": all_jumps,
                "metrics": traj_metrics
            })

        # Add metrics to individual results
        results["individual_metrics"].append(traj_metrics)

    # Calculate aggregate metrics
    discontinuous_count = len(results["discontinuous_trajectories"])
    total_trajectories = len(results["individual_metrics"])

    results["metrics"][
        "discontinuous_percentage"] = discontinuous_count / total_trajectories if total_trajectories > 0 else 0
    results["metrics"]["discontinuous_count"] = discontinuous_count
    results["metrics"]["total_trajectories"] = total_trajectories

    if discontinuous_count > 0:
        # Extract metrics from discontinuous trajectories
        discontinuity_counts = [
            t["metrics"]["total_discontinuities"]
            for t in results["discontinuous_trajectories"]
        ]

        max_magnitudes = [
            t["metrics"]["max_discontinuity_magnitude"]
            for t in results["discontinuous_trajectories"]
        ]

        results["metrics"]["avg_discontinuities_per_trajectory"] = np.mean(discontinuity_counts)
        results["metrics"]["max_discontinuities_in_trajectory"] = np.max(discontinuity_counts)
        results["metrics"]["avg_max_magnitude"] = np.mean(max_magnitudes)
        results["metrics"]["max_magnitude"] = np.max(max_magnitudes)

    return results


def generate_visualizations(trajectories, noise_results, oscillation_results, discontinuity_results, output_dir):
    """
    Generate comprehensive visualizations of trajectory characteristics

    Args:
        trajectories: Dictionary with lane change and lane keeping trajectory data
        noise_results: Dictionary with noise analysis results for both trajectory types
        oscillation_results: Dictionary with oscillation analysis results for both trajectory types
        discontinuity_results: Dictionary with discontinuity analysis results for both trajectory types
        output_dir: Directory to save visualizations
    """
    os.makedirs(output_dir, exist_ok=True)

    # Set Seaborn style for better visualizations
    sns.set(style="whitegrid")
    plt.rcParams.update({'font.size': 12})

    # 1. SNR Distribution Comparison
    plt.figure(figsize=(10, 6))
    lc_snr = noise_results["lane_change"]["raw_values"]["snr_db_values"]
    lk_snr = noise_results["lane_keeping"]["raw_values"]["snr_db_values"]

    if lc_snr and lk_snr:
        # Create comparison plot
        sns.kdeplot(lc_snr, label="Lane Change", fill=True, alpha=0.5)
        sns.kdeplot(lk_snr, label="Lane Keeping", fill=True, alpha=0.5)
        plt.title("Signal-to-Noise Ratio Distribution")
        plt.xlabel("SNR (dB)")
        plt.ylabel("Density")
        plt.legend()
        plt.grid(True)

        # Add vertical lines for means
        plt.axvline(np.mean(lc_snr), color='blue', linestyle='--', alpha=0.7)
        plt.axvline(np.mean(lk_snr), color='orange', linestyle='--', alpha=0.7)

        # Add statistical test result
        u_stat, p_value = mannwhitneyu(lc_snr, lk_snr, alternative='two-sided')
        plt.text(0.02, 0.95, f"Mann-Whitney U-test: p={p_value:.6f}",
                 transform=plt.gca().transAxes, fontsize=10)

        plt.savefig(os.path.join(output_dir, "snr_distribution_comparison.png"), dpi=300, bbox_inches='tight')
        plt.close()

    # 2. Noise Level by Trajectory Type
    plt.figure(figsize=(12, 6))

    # Create a DataFrame for noise metrics
    noise_data = []

    for traj_idx, metrics in enumerate(noise_results["lane_change"]["individual_metrics"]):
        if "noise_std" in metrics:
            noise_data.append({
                "traj_idx": traj_idx,
                "type": "Lane Change",
                "noise_std": metrics["noise_std"],
                "snr_db": metrics.get("snr_db", None)
            })

    for traj_idx, metrics in enumerate(noise_results["lane_keeping"]["individual_metrics"]):
        if "noise_std" in metrics:
            noise_data.append({
                "traj_idx": traj_idx,
                "type": "Lane Keeping",
                "noise_std": metrics["noise_std"],
                "snr_db": metrics.get("snr_db", None)
            })

    if noise_data:
        noise_df = pd.DataFrame(noise_data)

        # Create boxplot
        plt.subplot(1, 2, 1)
        sns.boxplot(x="type", y="noise_std", data=noise_df)
        plt.title("Noise Standard Deviation by Trajectory Type")
        plt.ylabel("Noise Std (m)")
        plt.xlabel("")

        plt.subplot(1, 2, 2)
        sns.boxplot(x="type", y="snr_db", data=noise_df)
        plt.title("Signal-to-Noise Ratio by Trajectory Type")
        plt.ylabel("SNR (dB)")
        plt.xlabel("")

        plt.tight_layout()
        plt.savefig(os.path.join(output_dir, "noise_level_comparison.png"), dpi=300, bbox_inches='tight')
        plt.close()

    # 3. Noise Examples (Signal vs Noise Components)
    plt.figure(figsize=(12, 8))

    # Find a good example from lane change trajectories
    example_idx = None
    for i, metrics in enumerate(noise_results["lane_change"]["individual_metrics"]):
        if "signal_component" in metrics and "noise_component" in metrics:
            example_idx = i
            break

    if example_idx is not None:
        lc_metrics = noise_results["lane_change"]["individual_metrics"][example_idx]
        signal_component = lc_metrics["signal_component"]
        noise_component = lc_metrics["noise_component"]
        original_signal = signal_component + noise_component

        time = np.arange(len(original_signal)) / 25.0  # Assuming 25 Hz

        plt.subplot(3, 1, 1)
        plt.plot(time, original_signal)
        plt.title("Original Lateral Position Signal")
        plt.ylabel("Position (m)")
        plt.grid(True)

        plt.subplot(3, 1, 2)
        plt.plot(time, signal_component)
        plt.title(f"Signal Component (Low-frequency)")
        plt.ylabel("Position (m)")
        plt.grid(True)

        plt.subplot(3, 1, 3)
        plt.plot(time, noise_component)
        plt.title(f"Noise Component (High-frequency), SNR: {lc_metrics.get('snr_db', 'N/A'):.2f} dB")
        plt.ylabel("Position (m)")
        plt.xlabel("Time (s)")
        plt.grid(True)

        plt.tight_layout()
        plt.savefig(os.path.join(output_dir, "signal_noise_decomposition_example.png"), dpi=300, bbox_inches='tight')
        plt.close()

    # 4. Oscillatory Trajectory Examples
    # Find good examples of oscillatory trajectories
    lc_oscillatory = oscillation_results["lane_change"]["oscillatory_trajectories"]

    if lc_oscillatory:
        # Sort by oscillation amplitude if available
        if "oscillation_amplitude" in lc_oscillatory[0]["metrics"]:
            lc_oscillatory.sort(key=lambda x: x["metrics"].get("oscillation_amplitude", 0), reverse=True)

        # Take top example
        example = lc_oscillatory[0]

        plt.figure(figsize=(12, 10))

        # Original signal
        lateral_pos = example["lateral_pos"]
        time = np.arange(len(lateral_pos)) / 25.0  # Assuming 25 Hz

        plt.subplot(4, 1, 1)
        plt.plot(time, lateral_pos)
        plt.title("Oscillatory Lane Change Trajectory (Lateral Position)")
        plt.ylabel("Position (m)")
        plt.grid(True)

        # Velocity
        velocity = example["velocity"]
        time_vel = np.arange(len(velocity)) / 25.0

        plt.subplot(4, 1, 2)
        plt.plot(time_vel, velocity)
        plt.title("Lateral Velocity")
        plt.ylabel("Velocity (m/s)")
        plt.grid(True)

        # Acceleration with zero crossings
        accel = example["acceleration"]
        time_accel = np.arange(len(accel)) / 25.0
        zero_crossings = example["zero_crossings_indices"]

        plt.subplot(4, 1, 3)
        plt.plot(time_accel, accel)
        for zc in zero_crossings:
            plt.axvline(x=zc / 25.0, color='r', linestyle='--', alpha=0.5)
        plt.title(f"Lateral Acceleration with Zero Crossings (Count: {len(zero_crossings)})")
        plt.ylabel("Accel. (m/s²)")
        plt.grid(True)

        # Frequency domain
        if "fft_freq" in example["metrics"] and "fft_amplitude" in example["metrics"]:
            freq = example["metrics"]["fft_freq"]
            amplitude = example["metrics"]["fft_amplitude"]

            plt.subplot(4, 1, 4)
            plt.plot(freq, amplitude)
            if "dominant_freq" in example["metrics"] and example["metrics"]["dominant_freq"] is not None:
                dominant_freq = example["metrics"]["dominant_freq"]
                plt.axvline(x=dominant_freq, color='r', linestyle='--', alpha=0.7)
                plt.text(dominant_freq, 0.8 * np.max(amplitude), f"{dominant_freq:.2f} Hz",
                         color='r', rotation=90, va='top')
            plt.title("Frequency Spectrum")
            plt.xlabel("Frequency (Hz)")
            plt.ylabel("Amplitude")
            plt.xlim([0, 5])  # Limit to 0-5 Hz range for better visualization
            plt.grid(True)

        plt.tight_layout()
        plt.savefig(os.path.join(output_dir, "oscillatory_trajectory_example.png"), dpi=300, bbox_inches='tight')
        plt.close()

    # 5. Discontinuity Examples
    lc_discontinuous = discontinuity_results["lane_change"]["discontinuous_trajectories"]

    if lc_discontinuous:
        # Sort by maximum discontinuity magnitude
        lc_discontinuous.sort(key=lambda x: x["metrics"].get("max_discontinuity_magnitude", 0), reverse=True)

        # Take top example
        example = lc_discontinuous[0]

        plt.figure(figsize=(12, 8))

        # Original signal with discontinuities marked
        lateral_pos = example["lateral_pos"]
        time = np.arange(len(lateral_pos)) / 25.0  # Assuming 25 Hz
        discontinuity_indices = example["discontinuity_indices"]

        plt.subplot(2, 1, 1)
        plt.plot(time, lateral_pos)
        for idx in discontinuity_indices:
            plt.axvline(x=idx / 25.0, color='r', linestyle='--', alpha=0.7)
            plt.plot(idx / 25.0, lateral_pos[idx], 'ro', markersize=8)
        plt.title(f"Trajectory with Temporal Discontinuities (Count: {len(discontinuity_indices)})")
        plt.ylabel("Lateral Position (m)")
        plt.grid(True)

        # Calculate position changes
        changes = np.abs(np.diff(lateral_pos))
        time_changes = np.arange(len(changes)) / 25.0

        plt.subplot(2, 1, 2)
        plt.plot(time_changes, changes)
        for idx in discontinuity_indices:
            if idx < len(time_changes):
                plt.axvline(x=idx / 25.0, color='r', linestyle='--', alpha=0.7)
                plt.plot(idx / 25.0, changes[idx], 'ro', markersize=8)
        plt.title("Magnitude of Position Changes")
        plt.ylabel("Change (m)")
        plt.xlabel("Time (s)")
        plt.grid(True)

        plt.tight_layout()
        plt.savefig(os.path.join(output_dir, "discontinuity_example.png"), dpi=300, bbox_inches='tight')
        plt.close()

    # 6. Comparative Summary Visualization
    plt.figure(figsize=(15, 10))
    gs = GridSpec(2, 3, figure=plt.gcf())

    # Row 1: Noise metrics
    ax1 = plt.subplot(gs[0, 0])
    lc_snr_mean = noise_results["lane_change"]["metrics"].get("avg_snr_db", 0)
    lk_snr_mean = noise_results["lane_keeping"]["metrics"].get("avg_snr_db", 0)

    data = {'Lane Change': lc_snr_mean, 'Lane Keeping': lk_snr_mean}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax1)
    ax1.set_title("Average Signal-to-Noise Ratio")
    ax1.set_ylabel("SNR (dB)")
    ax1.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax1.text(rect.get_x() + rect.get_width() / 2., height + 0.1,
                 f'{list(data.values())[idx]:.2f}',
                 ha='center', va='bottom', rotation=0)

    ax2 = plt.subplot(gs[0, 1])
    lc_noise_std = noise_results["lane_change"]["metrics"].get("avg_noise_std", 0)
    lk_noise_std = noise_results["lane_keeping"]["metrics"].get("avg_noise_std", 0)

    data = {'Lane Change': lc_noise_std, 'Lane Keeping': lk_noise_std}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax2)
    ax2.set_title("Average Noise Standard Deviation")
    ax2.set_ylabel("Std (m)")
    ax2.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax2.text(rect.get_x() + rect.get_width() / 2., height + 0.001,
                 f'{list(data.values())[idx]:.4f}',
                 ha='center', va='bottom', rotation=0)

    # Oscillation percentages
    ax3 = plt.subplot(gs[0, 2])
    lc_oscillation_pct = oscillation_results["lane_change"]["metrics"].get("oscillatory_percentage", 0) * 100
    lk_oscillation_pct = oscillation_results["lane_keeping"]["metrics"].get("oscillatory_percentage", 0) * 100

    data = {'Lane Change': lc_oscillation_pct, 'Lane Keeping': lk_oscillation_pct}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax3)
    ax3.set_title("Percentage of Oscillatory Trajectories")
    ax3.set_ylabel("Percentage (%)")
    ax3.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax3.text(rect.get_x() + rect.get_width() / 2., height + 0.5,
                 f'{list(data.values())[idx]:.1f}%',
                 ha='center', va='bottom', rotation=0)

    # Row 2: More metrics
    ax4 = plt.subplot(gs[1, 0])
    lc_disc_pct = discontinuity_results["lane_change"]["metrics"].get("discontinuous_percentage", 0) * 100
    lk_disc_pct = discontinuity_results["lane_keeping"]["metrics"].get("discontinuous_percentage", 0) * 100

    data = {'Lane Change': lc_disc_pct, 'Lane Keeping': lk_disc_pct}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax4)
    ax4.set_title("Percentage of Trajectories with Discontinuities")
    ax4.set_ylabel("Percentage (%)")
    ax4.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax4.text(rect.get_x() + rect.get_width() / 2., height + 0.5,
                 f'{list(data.values())[idx]:.1f}%',
                 ha='center', va='bottom', rotation=0)

    # Average zero crossings in oscillatory trajectories
    ax5 = plt.subplot(gs[1, 1])
    lc_zc = oscillation_results["lane_change"]["metrics"].get("avg_zero_crossings", 0)
    lk_zc = oscillation_results["lane_keeping"]["metrics"].get("avg_zero_crossings", 0)

    data = {'Lane Change': lc_zc, 'Lane Keeping': lk_zc}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax5)
    ax5.set_title("Average Zero Crossings in Oscillatory Trajectories")
    ax5.set_ylabel("Count")
    ax5.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax5.text(rect.get_x() + rect.get_width() / 2., height + 0.1,
                 f'{list(data.values())[idx]:.1f}',
                 ha='center', va='bottom', rotation=0)

    # Average discontinuities per trajectory
    ax6 = plt.subplot(gs[1, 2])
    lc_disc_avg = discontinuity_results["lane_change"]["metrics"].get("avg_discontinuities_per_trajectory", 0)
    lk_disc_avg = discontinuity_results["lane_keeping"]["metrics"].get("avg_discontinuities_per_trajectory", 0)

    data = {'Lane Change': lc_disc_avg, 'Lane Keeping': lk_disc_avg}
    bars = sns.barplot(x=list(data.keys()), y=list(data.values()), ax=ax6)
    ax6.set_title("Average Discontinuities per Affected Trajectory")
    ax6.set_ylabel("Count")
    ax6.grid(True, axis='y')

    # Add value labels on bars
    for idx, rect in enumerate(bars.patches):
        height = rect.get_height()
        ax6.text(rect.get_x() + rect.get_width() / 2., height + 0.05,
                 f'{list(data.values())[idx]:.1f}',
                 ha='center', va='bottom', rotation=0)

    plt.suptitle("Comparison of Trajectory Quality Metrics", fontsize=16)
    plt.tight_layout(rect=[0, 0, 1, 0.96])  # Adjust for suptitle
    plt.savefig(os.path.join(output_dir, "quality_metrics_summary.png"), dpi=300, bbox_inches='tight')
    plt.close()


def generate_detailed_report(noise_results, oscillation_results, discontinuity_results, output_file):
    """
    Generate a detailed text report of the analysis results

    Args:
        noise_results: Dictionary with noise analysis results
        oscillation_results: Dictionary with oscillation analysis results
        discontinuity_results: Dictionary with discontinuity analysis results
        output_file: File to save the report
    """
    with open(output_file, "w") as f:
        f.write("============================================================\n")
        f.write("           TRAJECTORY DATA QUALITY ANALYSIS REPORT          \n")
        f.write("============================================================\n\n")

        # Section 1: Noise Analysis
        f.write("1. NOISE QUANTIFICATION\n")
        f.write("=======================\n\n")

        f.write("Lane Change Trajectories:\n")
        f.write(f"  - Total Trajectories Analyzed: {len(noise_results['lane_change']['individual_metrics'])}\n")
        f.write(f"  - Average SNR: {noise_results['lane_change']['metrics'].get('avg_snr_db', 'N/A'):.2f} dB\n")
        f.write(f"  - Median SNR: {noise_results['lane_change']['metrics'].get('median_snr_db', 'N/A'):.2f} dB\n")
        f.write(
            f"  - SNR Range: {noise_results['lane_change']['metrics'].get('min_snr_db', 'N/A'):.2f} to {noise_results['lane_change']['metrics'].get('max_snr_db', 'N/A'):.2f} dB\n")
        f.write(f"  - Average Jitter: {noise_results['lane_change']['metrics'].get('avg_jitter', 'N/A'):.6f} m/frame\n")
        f.write(
            f"  - Average Noise Standard Deviation: {noise_results['lane_change']['metrics'].get('avg_noise_std', 'N/A'):.6f} m\n\n")

        f.write("Lane Keeping Trajectories:\n")
        f.write(f"  - Total Trajectories Analyzed: {len(noise_results['lane_keeping']['individual_metrics'])}\n")
        f.write(f"  - Average SNR: {noise_results['lane_keeping']['metrics'].get('avg_snr_db', 'N/A'):.2f} dB\n")
        f.write(f"  - Median SNR: {noise_results['lane_keeping']['metrics'].get('median_snr_db', 'N/A'):.2f} dB\n")
        f.write(
            f"  - SNR Range: {noise_results['lane_keeping']['metrics'].get('min_snr_db', 'N/A'):.2f} to {noise_results['lane_keeping']['metrics'].get('max_snr_db', 'N/A'):.2f} dB\n")
        f.write(
            f"  - Average Jitter: {noise_results['lane_keeping']['metrics'].get('avg_jitter', 'N/A'):.6f} m/frame\n")
        f.write(
            f"  - Average Noise Standard Deviation: {noise_results['lane_keeping']['metrics'].get('avg_noise_std', 'N/A'):.6f} m\n\n")

        f.write("Analysis of Noise Levels:\n")

        # Check if we have enough data for statistical comparison
        lc_snr = noise_results["lane_change"]["raw_values"]["snr_db_values"]
        lk_snr = noise_results["lane_keeping"]["raw_values"]["snr_db_values"]

        if lc_snr and lk_snr:
            u_stat, p_value = mannwhitneyu(lc_snr, lk_snr, alternative='two-sided')
            f.write(f"  - Mann-Whitney U-test for SNR difference: p-value = {p_value:.6f}\n")
            if p_value < 0.05:
                f.write(
                    "  - Statistical Test Result: Significant difference in noise levels between lane change and lane keeping trajectories\n")
            else:
                f.write(
                    "  - Statistical Test Result: No significant difference in noise levels between trajectory types\n")

        f.write("\nInterpretation of SNR values:\n")
        f.write("  - Greater than 20 dB: Excellent signal quality, minimal noise\n")
        f.write("  - 10-20 dB: Good signal quality, moderate noise\n")
        f.write("  - 0-10 dB: Poor signal quality, substantial noise\n")
        f.write("  - Less than 0 dB: Very poor signal quality, noise dominates\n\n")

        # Section 2: Oscillation Analysis
        f.write("\n2. OSCILLATORY PATTERN ANALYSIS\n")
        f.write("==============================\n\n")

        f.write("Lane Change Trajectories:\n")
        f.write(
            f"  - Total Trajectories Analyzed: {oscillation_results['lane_change']['metrics'].get('total_trajectories', 0)}\n")
        f.write(
            f"  - Oscillatory Trajectories: {oscillation_results['lane_change']['metrics'].get('oscillatory_count', 0)} ")
        f.write(f"({oscillation_results['lane_change']['metrics'].get('oscillatory_percentage', 0) * 100:.1f}%)\n")
        f.write(
            f"  - Average Zero Crossings: {oscillation_results['lane_change']['metrics'].get('avg_zero_crossings', 'N/A'):.2f}\n")

        if 'avg_dominant_freq' in oscillation_results['lane_change']['metrics']:
            f.write(
                f"  - Average Dominant Frequency: {oscillation_results['lane_change']['metrics'].get('avg_dominant_freq', 'N/A'):.2f} Hz\n")

            if 'dominant_freq_range' in oscillation_results['lane_change']['metrics']:
                f.write(
                    f"  - Dominant Frequency Range: {oscillation_results['lane_change']['metrics']['dominant_freq_range'][0]:.2f} to {oscillation_results['lane_change']['metrics']['dominant_freq_range'][1]:.2f} Hz\n")

        f.write("\nLane Keeping Trajectories:\n")
        f.write(
            f"  - Total Trajectories Analyzed: {oscillation_results['lane_keeping']['metrics'].get('total_trajectories', 0)}\n")
        f.write(
            f"  - Oscillatory Trajectories: {oscillation_results['lane_keeping']['metrics'].get('oscillatory_count', 0)} ")
        f.write(f"({oscillation_results['lane_keeping']['metrics'].get('oscillatory_percentage', 0) * 100:.1f}%)\n")
        f.write(
            f"  - Average Zero Crossings: {oscillation_results['lane_keeping']['metrics'].get('avg_zero_crossings', 'N/A'):.2f}\n")

        if 'avg_dominant_freq' in oscillation_results['lane_keeping']['metrics']:
            f.write(
                f"  - Average Dominant Frequency: {oscillation_results['lane_keeping']['metrics'].get('avg_dominant_freq', 'N/A'):.2f} Hz\n")

            if 'dominant_freq_range' in oscillation_results['lane_keeping']['metrics']:
                f.write(
                    f"  - Dominant Frequency Range: {oscillation_results['lane_keeping']['metrics']['dominant_freq_range'][0]:.2f} to {oscillation_results['lane_keeping']['metrics']['dominant_freq_range'][1]:.2f} Hz\n")

        f.write("\nImplications of Oscillatory Patterns:\n")
        f.write("  - Frequencies < 0.5 Hz: Likely intentional steering adjustments\n")
        f.write("  - Frequencies 0.5-1.5 Hz: Potential micro-corrections or control oscillations\n")
        f.write("  - Frequencies > 1.5 Hz: Likely noise or measurement artifacts\n")
        f.write(
            "  - High oscillation percentages in lane-keeping trajectories suggest challenging driving conditions or data quality issues\n\n")

        # Section 3: Discontinuity Analysis
        f.write("\n3. TEMPORAL DISCONTINUITY DETECTION\n")
        f.write("==================================\n\n")

        f.write("Lane Change Trajectories:\n")
        f.write(
            f"  - Total Trajectories Analyzed: {discontinuity_results['lane_change']['metrics'].get('total_trajectories', 0)}\n")
        f.write(
            f"  - Trajectories with Discontinuities: {discontinuity_results['lane_change']['metrics'].get('discontinuous_count', 0)} ")
        f.write(f"({discontinuity_results['lane_change']['metrics'].get('discontinuous_percentage', 0) * 100:.1f}%)\n")

        if discontinuity_results['lane_change']['metrics'].get('discontinuous_count', 0) > 0:
            f.write(
                f"  - Average Discontinuities per Affected Trajectory: {discontinuity_results['lane_change']['metrics'].get('avg_discontinuities_per_trajectory', 'N/A'):.2f}\n")
            f.write(
                f"  - Maximum Discontinuities in a Single Trajectory: {discontinuity_results['lane_change']['metrics'].get('max_discontinuities_in_trajectory', 'N/A')}\n")
            f.write(
                f"  - Average Maximum Discontinuity Magnitude: {discontinuity_results['lane_change']['metrics'].get('avg_max_magnitude', 'N/A'):.4f} m\n")
            f.write(
                f"  - Maximum Discontinuity Magnitude: {discontinuity_results['lane_change']['metrics'].get('max_magnitude', 'N/A'):.4f} m\n")

        f.write("\nLane Keeping Trajectories:\n")
        f.write(
            f"  - Total Trajectories Analyzed: {discontinuity_results['lane_keeping']['metrics'].get('total_trajectories', 0)}\n")
        f.write(
            f"  - Trajectories with Discontinuities: {discontinuity_results['lane_keeping']['metrics'].get('discontinuous_count', 0)} ")
        f.write(f"({discontinuity_results['lane_keeping']['metrics'].get('discontinuous_percentage', 0) * 100:.1f}%)\n")

        if discontinuity_results['lane_keeping']['metrics'].get('discontinuous_count', 0) > 0:
            f.write(
                f"  - Average Discontinuities per Affected Trajectory: {discontinuity_results['lane_keeping']['metrics'].get('avg_discontinuities_per_trajectory', 'N/A'):.2f}\n")
            f.write(
                f"  - Maximum Discontinuities in a Single Trajectory: {discontinuity_results['lane_keeping']['metrics'].get('max_discontinuities_in_trajectory', 'N/A')}\n")
            f.write(
                f"  - Average Maximum Discontinuity Magnitude: {discontinuity_results['lane_keeping']['metrics'].get('avg_max_magnitude', 'N/A'):.4f} m\n")
            f.write(
                f"  - Maximum Discontinuity Magnitude: {discontinuity_results['lane_keeping']['metrics'].get('max_magnitude', 'N/A'):.4f} m\n")

        f.write("\nImplications of Temporal Discontinuities:\n")
        f.write(
            "  - Discontinuities can cause significant issues for algorithms that rely on continuous trajectory data\n")
        f.write("  - They may trigger false positives in lane change detection methods that use thresholds\n")
        f.write(
            "  - Higher percentage of discontinuities in lane change trajectories could indicate data collection challenges during maneuvers\n\n")

        # Section 4: Summary and Recommendations
        f.write("\n4. SUMMARY OF DATA QUALITY ISSUES AND RECOMMENDATIONS\n")
        f.write("=================================================\n\n")

        f.write("Overall Data Quality Assessment:\n")

        # Create an overall quality assessment
        issues = []

        # Check noise levels
        avg_lc_snr = noise_results['lane_change']['metrics'].get('avg_snr_db', 0)
        if avg_lc_snr < 10:
            issues.append("High noise levels in lane change trajectories")

        # Check oscillations
        lc_osc_pct = oscillation_results['lane_change']['metrics'].get('oscillatory_percentage', 0)
        lk_osc_pct = oscillation_results['lane_keeping']['metrics'].get('oscillatory_percentage', 0)
        if lc_osc_pct > 0.3:
            issues.append("High percentage of oscillatory lane change trajectories")
        if lk_osc_pct > 0.3:
            issues.append("High percentage of oscillatory lane keeping trajectories")

        # Check discontinuities
        lc_disc_pct = discontinuity_results['lane_change']['metrics'].get('discontinuous_percentage', 0)
        if lc_disc_pct > 0.1:
            issues.append("Significant percentage of lane change trajectories with temporal discontinuities")

        if issues:
            f.write("  Data quality issues identified:\n")
            for issue in issues:
                f.write(f"  - {issue}\n")
        else:
            f.write("  No major data quality issues identified.\n")

        f.write("\nDefinition of 'Suboptimal Data Quality' in this Context:\n")
        f.write("  Based on the analysis, suboptimal data quality refers to trajectory data that exhibits:\n")
        f.write("  1. Low signal-to-noise ratio (SNR < 10 dB)\n")
        f.write("  2. Significant oscillatory patterns (especially in lane-keeping segments)\n")
        f.write("  3. Temporal discontinuities or abrupt jumps in position data\n")
        f.write("  4. High jitter in lateral position readings\n\n")

        f.write("Recommendations:\n")

        # Provide recommendations based on findings
        if avg_lc_snr < 10:
            f.write(
                "  - Consider applying appropriate filtering techniques to reduce noise while preserving key maneuver features\n")

        if lc_osc_pct > 0.3 or lk_osc_pct > 0.3:
            f.write(
                "  - For oscillatory trajectories, analysis methods should be adapted to handle frequent direction changes\n")
            f.write("  - Pre-processing with low-pass filters can help reduce high-frequency oscillations\n")

        if lc_disc_pct > 0.1:
            f.write("  - For trajectories with discontinuities, consider interpolation techniques to fill gaps\n")
            f.write("  - Algorithms should incorporate robustness against sudden jumps in position data\n")

        f.write("  - When developing lane change detection methods, consider the following:\n")
        f.write("    a. Use multi-scale approaches (like wavelets) that are inherently robust to noise\n")
        f.write("    b. Implement trajectory segmentation to isolate clean segments for analysis\n")
        f.write("    c. Incorporate data quality metrics as confidence weights in detection algorithms\n")

        f.write("\n============================================================\n")
        f.write("                      END OF REPORT                         \n")
        f.write("============================================================\n")


def analyze_step_patterns(trajectories, output_dir="step_pattern_analysis"):
    """
    Analyze step patterns (consecutive identical values) in trajectory data

    Args:
        trajectories: Dictionary with lane change and lane keeping trajectory data
        output_dir: Directory to save analysis results
    """
    os.makedirs(output_dir, exist_ok=True)

    results = {
        "lane_change": {
            "metrics": {},
            "individual_metrics": []
        },
        "lane_keeping": {
            "metrics": {},
            "individual_metrics": []
        }
    }

    for traj_type in ["lane_change", "lane_keeping"]:
        # Collect statistics on step patterns
        step_lengths = []
        traj_with_steps = 0
        step_percentages = []
        example_trajectories = []

        for traj_idx, traj in enumerate(trajectories[traj_type]):
            lateral_pos = traj["lateral_pos"]

            # Find consecutive identical values
            steps = []
            current_step_length = 1

            for i in range(1, len(lateral_pos)):
                if lateral_pos[i] == lateral_pos[i - 1]:
                    current_step_length += 1
                else:
                    if current_step_length > 1:  # Only count steps of length > 1
                        steps.append(current_step_length)
                    current_step_length = 1

            # Add the last step if it exists
            if current_step_length > 1:
                steps.append(current_step_length)

            # Calculate metrics
            has_steps = len(steps) > 0
            step_percentage = sum(steps) / len(lateral_pos) if has_steps else 0

            # Store individual metrics
            results[traj_type]["individual_metrics"].append({
                "traj_idx": traj_idx,
                "has_steps": has_steps,
                "num_steps": len(steps),
                "max_step_length": max(steps) if has_steps else 0,
                "avg_step_length": np.mean(steps) if has_steps else 0,
                "step_percentage": step_percentage,
                "steps": steps
            })

            # Collect aggregate data
            if has_steps:
                traj_with_steps += 1
                step_lengths.extend(steps)
                step_percentages.append(step_percentage)

                # Store example trajectories with significant step patterns
                if step_percentage > 0.2 and len(example_trajectories) < 5:
                    example_trajectories.append({
                        "traj_idx": traj_idx,
                        "lateral_pos": lateral_pos,
                        "steps": steps,
                        "step_percentage": step_percentage
                    })

        # Calculate aggregate metrics
        total_trajectories = len(trajectories[traj_type])
        results[traj_type]["metrics"]["total_trajectories"] = total_trajectories
        results[traj_type]["metrics"]["trajectories_with_steps_count"] = traj_with_steps
        results[traj_type]["metrics"][
            "trajectories_with_steps_percentage"] = traj_with_steps / total_trajectories if total_trajectories > 0 else 0

        if step_lengths:
            results[traj_type]["metrics"]["avg_step_length"] = np.mean(step_lengths)
            results[traj_type]["metrics"]["max_step_length"] = np.max(step_lengths)
            results[traj_type]["metrics"]["avg_step_percentage"] = np.mean(step_percentages)
            results[traj_type]["metrics"]["example_trajectories"] = example_trajectories

    # Generate visualizations
    generate_step_pattern_visualizations(results, output_dir)

    return results


def generate_step_pattern_visualizations(results, output_dir):
    """
    Generate visualizations for step pattern analysis

    Args:
        results: Dictionary with step pattern analysis results
        output_dir: Directory to save visualizations
    """
    # 1. Overall statistics comparison
    plt.figure(figsize=(12, 6))

    # Percentage of trajectories with steps
    lc_pct = results["lane_change"]["metrics"].get("trajectories_with_steps_percentage", 0) * 100
    lk_pct = results["lane_keeping"]["metrics"].get("trajectories_with_steps_percentage", 0) * 100

    plt.subplot(1, 2, 1)
    sns.barplot(x=["Lane Change", "Lane Keeping"], y=[lc_pct, lk_pct])
    plt.title("Percentage of Trajectories with Step Patterns")
    plt.ylabel("Percentage (%)")
    plt.ylim(0, 100)

    # Average step percentage within trajectories
    lc_avg_pct = results["lane_change"]["metrics"].get("avg_step_percentage", 0) * 100
    lk_avg_pct = results["lane_keeping"]["metrics"].get("avg_step_percentage", 0) * 100

    plt.subplot(1, 2, 2)
    sns.barplot(x=["Lane Change", "Lane Keeping"], y=[lc_avg_pct, lk_avg_pct])
    plt.title("Average Percentage of Trajectory with Constant Values")
    plt.ylabel("Percentage (%)")

    plt.tight_layout()
    plt.savefig(os.path.join(output_dir, "step_pattern_statistics.png"), dpi=300, bbox_inches='tight')
    plt.close()

    # 2. Distribution of step lengths
    plt.figure(figsize=(12, 6))

    lc_steps = []
    for traj in results["lane_change"]["individual_metrics"]:
        if traj["has_steps"]:
            lc_steps.extend(traj["steps"])

    lk_steps = []
    for traj in results["lane_keeping"]["individual_metrics"]:
        if traj["has_steps"]:
            lk_steps.extend(traj["steps"])

    plt.subplot(1, 2, 1)
    if lc_steps:
        sns.histplot(lc_steps, bins=range(1, max(lc_steps) + 2), kde=False)
        plt.title("Distribution of Step Lengths - Lane Change")
        plt.xlabel("Step Length (consecutive identical values)")
        plt.ylabel("Count")
        plt.xlim(1, min(max(lc_steps) + 1, 20))  # Limit x-axis for better visualization

    plt.subplot(1, 2, 2)
    if lk_steps:
        sns.histplot(lk_steps, bins=range(1, max(lk_steps) + 2), kde=False)
        plt.title("Distribution of Step Lengths - Lane Keeping")
        plt.xlabel("Step Length (consecutive identical values)")
        plt.ylabel("Count")
        plt.xlim(1, min(max(lk_steps) + 1, 20))  # Limit x-axis for better visualization

    plt.tight_layout()
    plt.savefig(os.path.join(output_dir, "step_length_distribution.png"), dpi=300, bbox_inches='tight')
    plt.close()

    # 3. Example trajectory with step patterns highlighted
    for traj_type in ["lane_change", "lane_keeping"]:
        if "example_trajectories" in results[traj_type]["metrics"]:
            examples = results[traj_type]["metrics"]["example_trajectories"]

            for i, example in enumerate(examples[:2]):  # Show at most 2 examples
                lateral_pos = example["lateral_pos"]
                time = np.arange(len(lateral_pos)) / 25.0  # Assuming 25 Hz

                plt.figure(figsize=(12, 8))

                # Full trajectory
                plt.subplot(2, 1, 1)
                plt.plot(time, lateral_pos)
                plt.title(f"{traj_type.replace('_', ' ').title()} Trajectory with Step Patterns")
                plt.ylabel("Lateral Position (m)")
                plt.grid(True)

                # Zoomed section showing steps
                plt.subplot(2, 1, 2)

                # Find a good window to zoom in
                longest_step = max(example["steps"])
                for j in range(1, len(lateral_pos)):
                    if lateral_pos[j] == lateral_pos[j - 1]:
                        start_idx = max(0, j - 5)
                        end_idx = min(len(lateral_pos), j + longest_step + 5)
                        break
                else:
                    start_idx = 0
                    end_idx = min(50, len(lateral_pos))

                zoom_window = range(start_idx, end_idx)
                zoom_time = time[zoom_window]
                zoom_pos = lateral_pos[zoom_window]

                plt.plot(zoom_time, zoom_pos, marker='o', markersize=4)

                # Highlight constant segments
                current_value = zoom_pos[0]
                segment_start = zoom_time[0]

                for t_idx, (t, pos) in enumerate(zip(zoom_time[1:], zoom_pos[1:])):
                    if pos != current_value:
                        # End of constant segment, draw highlighting if segment length > 1
                        if t - segment_start > 1 / 25.0:  # More than 1 timestep
                            plt.axvspan(segment_start, zoom_time[t_idx], alpha=0.3, color='yellow')
                        current_value = pos
                        segment_start = t

                # Highlight the last segment if constant
                if zoom_time[-1] - segment_start > 1 / 25.0:
                    plt.axvspan(segment_start, zoom_time[-1], alpha=0.3, color='yellow')

                plt.title(f"Zoomed View Showing Step Patterns (highlighted)")
                plt.xlabel("Time (s)")
                plt.ylabel("Lateral Position (m)")
                plt.grid(True)

                plt.tight_layout()
                plt.savefig(os.path.join(output_dir, f"{traj_type}_step_example_{i}.png"), dpi=300, bbox_inches='tight')
                plt.close()

    # 4. Detailed step pattern example with quantization visualization
    for traj_type in ["lane_change", "lane_keeping"]:
        if "example_trajectories" in results[traj_type]["metrics"] and results[traj_type]["metrics"][
            "example_trajectories"]:
            example = results[traj_type]["metrics"]["example_trajectories"][0]
            lateral_pos = example["lateral_pos"]
            time = np.arange(len(lateral_pos)) / 25.0  # Assuming 25 Hz

            # Create a zoomed section focused on showing step patterns
            window_size = 100  # Look at 100 timesteps (4 seconds at 25 Hz)
            start_idx = 0

            # Try to find a section with clear steps
            for i in range(len(lateral_pos) - window_size):
                section = lateral_pos[i:i + window_size]
                # Count constant segments
                changes = np.sum(np.abs(np.diff(section)) > 0)
                if changes < window_size / 10:  # If fewer than 10% of points change
                    start_idx = i
                    break

            end_idx = min(start_idx + window_size, len(lateral_pos))

            plt.figure(figsize=(12, 10))

            # Raw data with steps
            plt.subplot(3, 1, 1)
            plt.plot(time[start_idx:end_idx], lateral_pos[start_idx:end_idx], marker='o', markersize=4, linestyle='-')
            plt.title(f"{traj_type.replace('_', ' ').title()} Trajectory Showing Quantization Step Patterns")
            plt.ylabel("Lateral Position (m)")
            plt.grid(True)

            # Visualize as a step function
            plt.subplot(3, 1, 2)
            plt.step(time[start_idx:end_idx], lateral_pos[start_idx:end_idx], where='post')
            plt.title("Same Data Visualized as Step Function")
            plt.ylabel("Lateral Position (m)")
            plt.grid(True)

            # Calculate velocity to show impact of steps
            velocity = np.zeros_like(lateral_pos)
            velocity[1:] = np.diff(lateral_pos) * 25.0  # 25 Hz sampling rate

            plt.subplot(3, 1, 3)
            plt.plot(time[start_idx:end_idx], velocity[start_idx:end_idx])
            plt.title("Derived Velocity Showing Impact of Quantization")
            plt.xlabel("Time (s)")
            plt.ylabel("Lateral Velocity (m/s)")
            plt.grid(True)

            plt.tight_layout()
            plt.savefig(os.path.join(output_dir, f"{traj_type}_quantization_detail.png"), dpi=300, bbox_inches='tight')
            plt.close()

    # 5. Quantization analysis
    for traj_type in ["lane_change", "lane_keeping"]:
        if "example_trajectories" in results[traj_type]["metrics"] and results[traj_type]["metrics"][
            "example_trajectories"]:
            # Collect unique values from multiple trajectories
            unique_values = set()
            for example in results[traj_type]["metrics"]["example_trajectories"][:5]:
                unique_values.update(set(example["lateral_pos"]))

            unique_values = sorted(unique_values)

            if len(unique_values) > 1:
                # Calculate typical differences between consecutive values
                diffs = np.diff(unique_values)

                plt.figure(figsize=(10, 6))
                sns.histplot(diffs, kde=True)
                plt.title(f"Distribution of Quantization Steps in {traj_type.replace('_', ' ').title()} Trajectories")
                plt.xlabel("Difference Between Consecutive Unique Values (m)")
                plt.ylabel("Count")
                plt.grid(True)

                # Add text with statistics
                avg_diff = np.mean(diffs)
                median_diff = np.median(diffs)
                min_diff = np.min(diffs)

                plt.text(0.02, 0.95,
                         f"Average step size: {avg_diff:.6f} m\nMedian step size: {median_diff:.6f} m\nMinimum step size: {min_diff:.6f} m",
                         transform=plt.gca().transAxes, fontsize=10, verticalalignment='top',
                         bbox=dict(boxstyle='round', facecolor='white', alpha=0.8))

                plt.tight_layout()
                plt.savefig(os.path.join(output_dir, f"{traj_type}_quantization_analysis.png"), dpi=300,
                            bbox_inches='tight')
                plt.close()

                # Write quantization findings to file
                with open(os.path.join(output_dir, f"{traj_type}_quantization_details.txt"), 'w') as f:
                    f.write(f"Quantization Analysis for {traj_type.replace('_', ' ').title()} Trajectories\n")
                    f.write("=" * 60 + "\n\n")
                    f.write(f"Number of unique lateral position values: {len(unique_values)}\n")
                    f.write(f"Minimum value: {min(unique_values):.6f} m\n")
                    f.write(f"Maximum value: {max(unique_values):.6f} m\n")
                    f.write(f"Average quantization step: {avg_diff:.6f} m\n")
                    f.write(f"Median quantization step: {median_diff:.6f} m\n")
                    f.write(f"Minimum quantization step: {min_diff:.6f} m\n\n")

                    f.write("Histogram of quantization steps:\n")
                    hist, edges = np.histogram(diffs, bins=10)
                    for i in range(len(hist)):
                        f.write(f"{edges[i]:.6f} - {edges[i + 1]:.6f} m: {hist[i]} occurrences\n")


def generate_step_pattern_report(step_results, output_file):
    """
    Generate a detailed text report of the step pattern analysis results

    Args:
        step_results: Dictionary with step pattern analysis results
        output_file: File to save the report
    """
    with open(output_file, "w") as f:
        f.write("============================================================\n")
        f.write("       TRAJECTORY STEP PATTERN (QUANTIZATION) ANALYSIS      \n")
        f.write("============================================================\n\n")

        # Section 1: Step Pattern Statistics
        f.write("1. STEP PATTERN STATISTICS\n")
        f.write("=======================\n\n")

        for traj_type in ["lane_change", "lane_keeping"]:
            f.write(f"{traj_type.replace('_', ' ').title()} Trajectories:\n")
            metrics = step_results[traj_type]["metrics"]

            f.write(f"  - Total Trajectories Analyzed: {metrics.get('total_trajectories', 'N/A')}\n")
            f.write(f"  - Trajectories with Step Patterns: {metrics.get('trajectories_with_steps_count', 0)} ")
            f.write(f"({metrics.get('trajectories_with_steps_percentage', 0) * 100:.1f}%)\n")

            if metrics.get('trajectories_with_steps_count', 0) > 0:
                f.write(f"  - Average Step Length: {metrics.get('avg_step_length', 'N/A'):.2f} timesteps\n")
                f.write(f"  - Maximum Step Length: {metrics.get('max_step_length', 'N/A')} timesteps\n")
                f.write(
                    f"  - Average Percentage of Trajectory with Constant Values: {metrics.get('avg_step_percentage', 0) * 100:.1f}%\n")

            f.write("\n")

        # Section 2: Implications
        f.write("2. IMPLICATIONS OF STEP PATTERNS\n")
        f.write("==============================\n\n")

        f.write("Step patterns in trajectory data indicate quantization effects, where position\n")
        f.write("values are recorded at discrete intervals rather than as continuous measurements.\n\n")

        f.write("These patterns can affect trajectory analysis in several ways:\n")
        f.write("  - Derived velocity calculations will show artificial jumps rather than smooth transitions\n")
        f.write("  - Position changes appear delayed until they cross the quantization threshold\n")
        f.write("  - Rule-based detection methods using velocity thresholds may be triggered artificially\n")
        f.write("  - The true initiation of lane change movements may be obscured by quantization effects\n\n")

        # Section 3: Recommendations
        f.write("3. RECOMMENDATIONS FOR HANDLING STEP PATTERNS\n")
        f.write("=========================================\n\n")

        f.write("To address quantization effects in trajectory data:\n")
        f.write("  - Consider pre-processing with appropriate smoothing techniques\n")
        f.write("  - Use multi-scale approaches (like wavelets) that are inherently robust to quantization\n")
        f.write("  - When calculating derived measurements (velocity, acceleration), use larger windows\n")
        f.write("    to reduce the impact of sharp transitions\n")
        f.write("  - Be aware of the minimum detectable lateral movement, which is limited by the \n")
        f.write("    quantization step size\n\n")

        f.write("============================================================\n")
        f.write("                      END OF REPORT                         \n")
        f.write("============================================================\n")




def main():
    # Create output directory
    output_dir = "enhanced_trajectory_analysis"
    os.makedirs(output_dir, exist_ok=True)

    print("Loading trajectory data...")
    all_data = load_trajectory_data()

    print("Extracting and processing trajectory data...")
    trajectories = extract_lateral_movements(all_data)

    print(f"Found {len(trajectories['lane_change'])} lane change trajectories")
    print(f"Found {len(trajectories['lane_keeping'])} lane keeping trajectories")

    # Perform noise quantification
    print("Analyzing noise in lane change trajectories...")
    lc_noise = noise_quantification(trajectories["lane_change"])
    print("Analyzing noise in lane keeping trajectories...")
    lk_noise = noise_quantification(trajectories["lane_keeping"])

    # Perform oscillatory pattern analysis
    print("Analyzing oscillatory patterns in lane change trajectories...")
    lc_oscillation = oscillatory_pattern_analysis(trajectories["lane_change"])
    print("Analyzing oscillatory patterns in lane keeping trajectories...")
    lk_oscillation = oscillatory_pattern_analysis(trajectories["lane_keeping"])

    # Perform temporal discontinuity detection
    print("Detecting temporal discontinuities in lane change trajectories...")
    lc_discontinuity = temporal_discontinuity_detection(trajectories["lane_change"])
    print("Detecting temporal discontinuities in lane keeping trajectories...")
    lk_discontinuity = temporal_discontinuity_detection(trajectories["lane_keeping"])

    # Perform step pattern analysis
    print("Analyzing step patterns in trajectory data...")
    step_pattern_results = analyze_step_patterns(trajectories,
                                                 os.path.join(output_dir, "step_patterns"))

    # Combine results
    noise_results = {
        "lane_change": lc_noise,
        "lane_keeping": lk_noise
    }

    oscillation_results = {
        "lane_change": lc_oscillation,
        "lane_keeping": lk_oscillation
    }

    discontinuity_results = {
        "lane_change": lc_discontinuity,
        "lane_keeping": lk_discontinuity
    }

    # Generate visualizations
    print("Generating visualizations...")
    generate_visualizations(
        trajectories,
        noise_results,
        oscillation_results,
        discontinuity_results,
        os.path.join(output_dir, "visualizations")
    )

    # Generate detailed report
    print("Generating detailed report...")
    generate_detailed_report(
        noise_results,
        oscillation_results,
        discontinuity_results,
        os.path.join(output_dir, "data_quality_report.txt")
    )

    # Generate step pattern report
    print("Generating step pattern report...")
    generate_step_pattern_report(step_pattern_results,
                                 os.path.join(output_dir, "step_pattern_report.txt"))

    all_results = {
        "noise_analysis": noise_results,
        "oscillation_analysis": oscillation_results,
        "discontinuity_analysis": discontinuity_results,
        "step_pattern_analysis": step_pattern_results  # Add this line
    }

    with open(os.path.join(output_dir, "analysis_results.pkl"), "wb") as f:
        pickle.dump(all_results, f)

    print(f"Analysis complete. Results saved to {output_dir}")
    print(f"Detailed report is available at {os.path.join(output_dir, 'data_quality_report.txt')}")


if __name__ == "__main__":
    main()