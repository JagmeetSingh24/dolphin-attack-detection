% Dolphin Attack FFT Plot Simulation
% Models the 30 kHz ultrasonic carrier modulated by a 5 kHz baseband signal
% and the resulting demodulated microphone output spectrum (Figure 4).

clear; clc; close all;

%% 1. Signal Parameters
Fs = 100e3;                 % Sampling frequency (100 kHz -> Nyquist = 50 kHz)
T  = 0.005;                 % Signal duration (5 ms)
t  = 0:1/Fs:T;              % Time vector
N  = length(t);             % Number of samples

fm = 5e3;                   % Baseband (modulating) frequency: 5 kHz
fc = 30e3;                  % Ultrasonic carrier frequency: 30 kHz

%% 2. Generate Signal (Baseband + Ultrasonic AM Carrier & Sidebands)
% AM signal with modulation index m = 2 yields equal-amplitude peaks at
% fc - fm (25 kHz), fc (30 kHz), and fc + fm (35 kHz)
m = 2;
s_ultrasonic = (1 + m * cos(2*pi*fm*t)) .* sin(2*pi*fc*t);

% Demodulated 5 kHz baseband component (~ -3 dB relative to 0 dB peaks)
s_baseband = 0.707 * sin(2*pi*fm*t);

% Combined microphone output
y = s_baseband + s_ultrasonic;

%% 3. Compute Single-Sided FFT in Normalized dB
Y  = fft(y);
P2 = abs(Y / N);            % Two-sided amplitude spectrum
halfN = floor(N/2) + 1;
P1 = P2(1:halfN);           % Single-sided amplitude spectrum

if mod(N, 2) == 0
    P1(2:end-1) = 2 * P1(2:end-1);
else
    P1(2:end) = 2 * P1(2:end);
end

% Convert magnitude to dB normalized to the maximum peak (0 dB)
mag_dB = 20 * log10(P1 / max(P1) + eps);

% Frequency vector (0 to Fs/2 = 50 kHz)
f = Fs * (0:floor(N/2)) / N;

%% 4. Plot FFT Spectrum
figure;
plot(f, mag_dB, 'LineWidth', 1.2);
grid on;
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
xlim([0 50e3]);
ylim([-80 5]);