# Detecting an Inaudible Voice-Command Attack (DolphinAttack)

A bench reproduction of the DolphinAttack, in which an inaudible ultrasonic
signal makes a microphone "hear" a command, a MATLAB sketch of the expected
spectrum, and a passive RC high-pass filter that separates the ultrasonic attack
signal from normal speech.

CURE lab, Computer Engineering, Fall 2025. I did this lab on my own. The lab
provided the attack setup (the ultrasonic speaker driving the microphone); I
designed and built the high-pass filter and the countermeasure, and wrote a
MATLAB sketch of the expected spectrum (`DolphinAttack.m`).

![Bench signal chain](docs/signal-chain.svg)

## Background

Voice assistants act on anything their microphone picks up. The DolphinAttack
hides a voice command on an ultrasonic carrier above 20 kHz: people can't hear
it, but the microphone's nonlinear behavior demodulates it back into the audio
band, where the device processes it as a real command
([Zhang et al., "DolphinAttack: Inaudible Voice Commands," ACM CCS 2017](https://arxiv.org/abs/1708.09537)).

This lab had three parts:

1. Simulate the attack with an ultrasonic speaker and a microphone, and analyze it in the FFT domain.
2. Design a passive high-pass filter that separates the ultrasonic signal from speech.
3. Use that filtered signal as an alarm to detect or interrupt the attack.

## Equipment

- Ultrasonic speaker (plus a second speaker for Part 3)
- Microphone module on a breadboard
- Oscilloscope with FFT (Keysight EDUX1052G)
- 680 pF capacitor and 22 kΩ resistor
- MATLAB (for `DolphinAttack.m`)

## Reproducing the setup

1. **Attack signal:** amplitude-modulate a 30 kHz carrier with a 5 kHz tone and
   drive the ultrasonic speaker with it.
2. **Receiver:** point the ultrasonic speaker at the microphone and view the
   microphone output on the oscilloscope's FFT. Expect a 5 kHz component (the
   demodulated "command") plus peaks at 25, 30 and 35 kHz.
3. **Filter:** connect the microphone output to a series 680 pF capacitor, put a
   22 kΩ resistor from the far side of the capacitor to ground, and take the
   output across the resistor to the oscilloscope.
4. **Countermeasure test:** connect the filter output to a second speaker aimed
   at the microphone, and measure the filter output's RMS voltage.

![RC high-pass filter schematic](docs/hpf-schematic.svg)

## Why the microphone produces the 5 kHz tone

A perfectly linear microphone would pass only the ultrasonic components. The
attack works because real microphones are slightly nonlinear. With a small
second-order term:

```
y = x + a2·x²,   where   x = (1 + m·cos ωm·t)·sin ωc·t
low-frequency part of a2·x² = a2·[ (1/2 + m²/4) + m·cos ωm·t + (m²/4)·cos 2ωm·t ]
```

The square-law term demodulates the envelope: a 5 kHz component with amplitude
`a2·m` and a 10 kHz harmonic with amplitude `a2·m²/4`. With m = 2:

```
5 kHz amplitude  = a2·m     = a2·2
10 kHz amplitude = a2·m²/4  = a2·1
ratio = 1/2  →  20·log10(1/2) ≈ −6 dB
```

So this model predicts a 10 kHz harmonic about 6 dB below the 5 kHz tone.
Checking that against a scope capture of the microphone output before the filter
is a next step.

## MATLAB sketch of the expected spectrum

`DolphinAttack.m` draws the spectrum I expected at the microphone output: a 30 kHz
carrier amplitude-modulated by a 5 kHz tone, plus a 5 kHz term, as a single-sided
FFT in dB. It's a sketch rather than a model: the 5 kHz term is added directly at
a fixed amplitude of 0.707 instead of being derived from the microphone's
nonlinearity.

To run it, open `DolphinAttack.m` in MATLAB and click **Run** (or type
`DolphinAttack` in the Command Window). It plots the spectrum from 0 to 50 kHz,
with peaks at 5, 25, 30 and 35 kHz.

| Parameter | Value |
| --- | --- |
| Sampling rate `Fs` | 100 kHz (Nyquist 50 kHz) |
| Duration `T` | 5 ms |
| Tone `fm` | 5 kHz |
| Carrier `fc` | 30 kHz |
| Modulation index `m` | 2 |
| Baseband amplitude | 0.707 (about −3 dB) |

Why `m = 2` gives three equal ultrasonic peaks:

```
(1 + m·cos 2πfm·t)·sin 2πfc·t = sin 2πfc·t + (m/2)·[sin 2π(fc + fm)t + sin 2π(fc − fm)t]
m = 2  →  each sideband amplitude = m/2 = 1, the same as the carrier
```

Strictly, m = 2 is overmodulation: the envelope 1 + 2·cos ωm·t goes negative for
part of each cycle. The spectrum math still holds, and I chose m = 2 so the
carrier and sidebands come out the same height, matching the equal-height peaks I saw.

## Filter design

Cutoff frequency of a first-order RC high-pass filter:

```
f_cutoff = 1 / (2πRC)
f_cutoff = 1 / (2π × 22 kΩ × 680 pF) = 1 / (2π × 1.496e-5 s) ≈ 10.6 kHz
```

Gain at a given frequency:

```
|H(f)| = (f / f_cutoff) / sqrt(1 + (f / f_cutoff)^2)
```

| Frequency | What it is | \|H(f)\| | Gain |
| --- | --- | --- | --- |
| 1 kHz | Normal speech | 0.094 | −20.6 dB |
| 5 kHz | Demodulated attack tone | 0.425 | −7.4 dB |
| 25 kHz | Lower sideband | 0.920 | −0.7 dB |
| 30 kHz | Carrier | 0.942 | −0.5 dB |
| 35 kHz | Upper sideband | 0.957 | −0.4 dB |

The AM sidebands sit at f_carrier ± f_tone = 30 ± 5 kHz = 25 and 35 kHz, so the
whole attack band passes with under 1 dB of loss while speech is cut by about
20 dB. A single RC stage rolls off at only 20 dB per decade, and as a passive
network it has no gain.

## Results

**Attack simulation:** the microphone output contained a 5 kHz baseband
component plus three peaks in the 30 kHz range. The MATLAB sketch draws the same
structure (a sketch, not a measurement):

![Expected spectrum with 5, 25, 30 and 35 kHz components](docs/fft-5-25-30-35khz.png)

**Filter:** the circuit responded strongly to the high-frequency signal and
ignored normal speech, so it can tell when ultrasonic energy is present. The
oscilloscope FFT of the filtered signal shows the ultrasonic peaks; the cursors
sit at 30.0 kHz and 35.1 kHz.

![Oscilloscope FFT after the high-pass filter](docs/scope-fft-after-hpf.jpg)

**Countermeasure:** driving a second speaker from the filter output did not
work. The filter output was only **6.4 mV RMS**, which had little to no effect
on the microphone compared with the attack signal. A passive RC filter has no
gain, and it can't drive a load. Its output impedance at 30 kHz is several
kilohms (assuming the microphone module drives it from a low impedance):

```
Xc     = 1 / (2πfC) = 1 / (2π × 30 kHz × 680 pF) ≈ 7.8 kΩ
|Zout| = R·Xc / sqrt(R² + Xc²) = (22 kΩ × 7.8 kΩ) / sqrt(22² + 7.8²) kΩ ≈ 7.4 kΩ
```

A speaker across the resistor sits in parallel with it, which pulls the output
down and raises the cutoff. The speaker's impedance at 30 kHz depends on the
part; for example, a piezo transducer of about 3 kΩ gives:

```
R_eff    = R ∥ RL = (22 kΩ × 3 kΩ) / (22 kΩ + 3 kΩ) ≈ 2.64 kΩ
f_cutoff = 1 / (2π × 2.64 kΩ × 680 pF) ≈ 88.7 kHz
```

That puts the 25–35 kHz attack band below the new cutoff (gain at 30 kHz drops
from −0.5 dB to about −9.9 dB). An 8 Ω speaker would be about −60 dB at 30 kHz.

| Filter on the breadboard | Countermeasure setup |
| --- | --- |
| ![Filter breadboard](docs/hpf-breadboard.jpg) | ![Countermeasure setup](docs/countermeasure-setup.jpg) |

## Limitations and next steps

- I ran out of lab time before building a complete defense.
- The filter output needs a buffer and gain before it can drive anything. Next I
  would put an op-amp stage between the filter and the speaker: its high input
  impedance wouldn't load the filter or shift its cutoff, and its low output
  impedance and gain could drive a transducer. A digital down-converter is the
  other option, either to disrupt the attack or to shift it down so it becomes
  audible to people nearby.
- Capture the microphone output before the filter to check the predicted 10 kHz
  harmonic.

## Files

| Path | What it is |
| --- | --- |
| `DolphinAttack.m` | MATLAB sketch of the expected microphone output spectrum |
| `docs/signal-chain.svg` | Block diagram of the bench setup |
| `docs/hpf-schematic.svg` | RC high-pass filter schematic |
| `docs/fft-5-25-30-35khz.png` | Expected spectrum drawn by the MATLAB sketch (5, 25, 30, 35 kHz) |
| `docs/scope-fft-after-hpf.jpg` | Oscilloscope FFT after the high-pass filter |
| `docs/hpf-breadboard.jpg` | Photo of the filter on the breadboard |
| `docs/countermeasure-setup.jpg` | Photo of the countermeasure setup |
