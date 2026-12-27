#!/usr/bin/env python3
"""
Procedural OST generator for 圣骸深潜 (Abyssal Carcass Deep-Dive).
Synthesizes 10 seamless bar-locked 24 kHz 16-bit stereo WAV loops using NumPy & SciPy.
Every track uses FFT circular convolution stereo reverb so reverb tails wrap
mathematically seamlessly across the loop boundary with zero clicks.
"""

import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 24000
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio", "bgm")


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def lp_filter(sig: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    c = np.clip(cutoff / (SR * 0.5), 0.002, 0.98)
    sos = butter(order, c, btype="low", output="sos")
    return sosfilt(sos, sig)


def bp_filter(sig: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    lo = np.clip(low / (SR * 0.5), 0.002, 0.96)
    hi = np.clip(high / (SR * 0.5), lo + 0.005, 0.98)
    sos = butter(order, [lo, hi], btype="band", output="sos")
    return sosfilt(sos, sig)


def hp_filter(sig: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    c = np.clip(cutoff / (SR * 0.5), 0.002, 0.98)
    sos = butter(order, c, btype="high", output="sos")
    return sosfilt(sos, sig)


def add_wrap(stereo: np.ndarray, start_s: float, mono: np.ndarray, pan: float = 0.0, gain: float = 1.0):
    """Add mono audio into stereo buffer with wrap-around for seamless looping."""
    n_total = stereo.shape[0]
    n_seg = len(mono)
    if n_seg == 0:
        return
    start_i = int(round(start_s * SR)) % n_total
    pan_c = np.clip(pan, -1.0, 1.0)
    ang = (pan_c + 1.0) * 0.25 * np.pi
    gl = np.cos(ang) * gain
    gr = np.sin(ang) * gain
    if start_i + n_seg <= n_total:
        stereo[start_i:start_i + n_seg, 0] += mono * gl
        stereo[start_i:start_i + n_seg, 1] += mono * gr
    else:
        first = n_total - start_i
        stereo[start_i:, 0] += mono[:first] * gl
        stereo[start_i:, 1] += mono[:first] * gr
        rem = n_seg - first
        if rem <= n_total:
            stereo[:rem, 0] += mono[first:] * gl
            stereo[:rem, 1] += mono[first:] * gr
        else:
            idx = (np.arange(n_seg) + start_i) % n_total
            np.add.at(stereo[:, 0], idx, mono * gl)
            np.add.at(stereo[:, 1], idx, mono * gr)


def circular_reverb(stereo: np.ndarray, rt60: float = 2.4, wet: float = 0.34, damp_hz: float = 3400.0, seed: int = 42) -> np.ndarray:
    """FFT circular stereo reverb — mathematically seamless at loop boundary."""
    n = stereo.shape[0]
    rng = np.random.default_rng(seed)
    ir_len = min(n, int(rt60 * SR))
    t = np.arange(ir_len, dtype=np.float64) / SR
    decay = np.exp(-6.9 * t / max(0.2, rt60))
    # Subtle pre-delay + early reflections + diffuse tail
    out = np.zeros_like(stereo)
    for ch in range(2):
        ir = rng.standard_normal(ir_len) * decay
        ir[:int(0.018 * SR)] *= 0.15
        # Add a few early cathedral reflections
        for tap_ms, tap_g in [(23 + ch * 4, 0.45), (41 + ch * 7, 0.32), (67 + ch * 5, 0.22)]:
            ti = int(tap_ms * 0.001 * SR)
            if ti < ir_len:
                ir[ti] += tap_g * (1.0 if ch == 0 else -1.0)
        ir = lp_filter(ir, damp_hz, order=2)
        ir /= (np.sqrt(np.sum(ir * ir)) + 1e-9)
        ir_pad = np.zeros(n, dtype=np.float64)
        ir_pad[:ir_len] = ir
        # Cross-feed slightly between L and R for natural spaciousness
        src = stereo[:, ch] * 0.82 + stereo[:, 1 - ch] * 0.18
        conv = np.fft.irfft(np.fft.rfft(src) * np.fft.rfft(ir_pad), n=n)
        out[:, ch] = stereo[:, ch] * (1.0 - wet * 0.45) + conv * wet
    return out


# ==================== Instruments ====================

def synth_cello_pad(midi: float, dur: float, cutoff: float = 780.0, vib_hz: float = 4.6, atk: float = 0.35, rel: float = 0.45) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    vib = 1.0 + 0.0035 * np.sin(2.0 * np.pi * vib_hz * t) * np.minimum(1.0, t / 0.5)
    sig = np.zeros(n, dtype=np.float64)
    for det in (-0.004, 0.0, 0.0045):
        ph = 2.0 * np.pi * np.cumsum(f0 * (1.0 + det) * vib) / SR
        # Band-limited sawtooth via additive harmonics (warm, zero aliasing)
        voice = np.zeros(n, dtype=np.float64)
        for h in range(1, 9):
            if f0 * h < SR * 0.42:
                voice += (1.0 / (h ** 1.15)) * np.sin(h * ph)
        sig += voice
    sig = lp_filter(sig / 3.0, cutoff, order=2)
    env = np.minimum(1.0, t / max(0.01, atk)) * np.minimum(1.0, (dur - t) / max(0.01, rel))
    return sig * np.clip(env, 0.0, 1.0)


def synth_organ(midi: float, dur: float, bright: float = 1.0, atk: float = 0.08, rel: float = 0.25) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    sig = np.zeros(n, dtype=np.float64)
    stops = [(0.5, 0.40), (1.0, 0.85), (1.5, 0.22), (2.0, 0.50), (3.0, 0.20 * bright), (4.0, 0.14 * bright)]
    for mult, amp in stops:
        if f0 * mult < SR * 0.44:
            sig += amp * np.sin(2.0 * np.pi * f0 * mult * t)
    sig = lp_filter(sig, 1800.0 + 1400.0 * bright, order=2)
    env = np.minimum(1.0, t / max(0.01, atk)) * np.minimum(1.0, (dur - t) / max(0.01, rel))
    return sig * np.clip(env, 0.0, 1.0) * 0.45


def synth_choir(midi: float, dur: float, vowel: str = "o", atk: float = 0.5, rel: float = 0.6) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    raw = np.zeros(n, dtype=np.float64)
    for det, v_rate in [(-0.005, 4.8), (0.0, 5.2), (0.0055, 4.5)]:
        vib = 1.0 + 0.005 * np.sin(2.0 * np.pi * v_rate * t)
        ph = 2.0 * np.pi * np.cumsum(f0 * (1.0 + det) * vib) / SR
        for h in range(1, 10):
            if f0 * h < SR * 0.42:
                raw += (1.0 / h) * np.sin(h * ph)
    formants = {
        "a": [(650, 820), (1050, 1280)],
        "o": [(420, 560), (780, 960)],
        "u": [(300, 420), (620, 780)],
    }.get(vowel, [(420, 560), (780, 960)])
    sig = np.zeros(n, dtype=np.float64)
    for lo, hi in formants:
        sig += bp_filter(raw, lo, hi, order=2)
    env = np.minimum(1.0, t / max(0.01, atk)) * np.minimum(1.0, (dur - t) / max(0.01, rel))
    return sig * np.clip(env, 0.0, 1.0) * 0.38


def synth_bronze_bell(midi: float, dur: float = 3.2, strike: float = 0.25) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    # Classic cast bronze bell inharmonic partials
    partials = [
        (0.5, 0.35, 1.4),
        (1.0, 0.70, 1.7),
        (1.2, 0.42, 2.3),
        (1.5, 0.30, 2.8),
        (2.0, 0.40, 3.3),
        (2.51, 0.22, 4.2),
        (3.01, 0.16, 5.0),
    ]
    sig = np.zeros(n, dtype=np.float64)
    for mult, amp, dec in partials:
        if f0 * mult < SR * 0.44:
            sig += amp * np.sin(2.0 * np.pi * f0 * mult * t) * np.exp(-dec * t)
    # Metallic hammer transient
    rng = np.random.default_rng(int(midi * 100) + 7)
    clang = bp_filter(rng.standard_normal(n), 1400, 4200, order=2) * np.exp(-42.0 * t) * strike
    env = np.minimum(1.0, t / 0.004) * np.minimum(1.0, (dur - t) / 0.25)
    return (sig + clang) * np.clip(env, 0.0, 1.0) * 0.45


def synth_pluck(midi: float, dur: float = 1.1, dark: float = 1400.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    sig = np.zeros(n, dtype=np.float64)
    for h in range(1, 8):
        if f0 * h < SR * 0.43:
            sig += (1.0 / (h ** 1.35)) * np.sin(2.0 * np.pi * f0 * h * t) * np.exp(-(1.8 + 0.9 * h) * t)
    sig = lp_filter(sig, dark, order=2)
    env = np.minimum(1.0, t / 0.003) * np.minimum(1.0, (dur - t) / 0.08)
    return sig * np.clip(env, 0.0, 1.0) * 0.6


def synth_brass_stab(midi: float, dur: float, grit: float = 0.25) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    sig = np.zeros(n, dtype=np.float64)
    for det in (-0.006, 0.0, 0.006):
        ph = 2.0 * np.pi * f0 * (1.0 + det) * t
        for h in range(1, 10):
            if f0 * h < SR * 0.43:
                sig += (1.0 / (h ** 0.85)) * np.sin(h * ph)
    sig = np.tanh(sig * (0.45 + grit * 0.8))
    sig = lp_filter(sig, 1450.0 + grit * 900.0, order=2)
    env = np.minimum(1.0, t / 0.035) * np.exp(-1.1 * t) * np.minimum(1.0, (dur - t) / 0.08)
    return sig * np.clip(env, 0.0, 1.0) * 0.52


def synth_bass(midi: float, dur: float, drive: float = 1.2, cutoff: float = 520.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f0 = midi_to_hz(midi)
    sub = np.sin(2.0 * np.pi * f0 * t)
    saw = np.zeros(n, dtype=np.float64)
    for h in range(1, 7):
        if f0 * h < SR * 0.42:
            saw += (1.0 / h) * np.sin(2.0 * np.pi * f0 * h * t)
    sig = np.tanh((sub * 0.7 + saw * 0.45) * drive)
    sig = lp_filter(sig, cutoff, order=3)
    env = np.minimum(1.0, t / 0.012) * np.exp(-1.6 * t / max(0.2, dur)) * np.minimum(1.0, (dur - t) / 0.05)
    return sig * np.clip(env, 0.0, 1.0) * 0.62


def synth_kick(dur: float = 0.26, f_hi: float = 135.0, f_lo: float = 38.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    freq = f_lo + (f_hi - f_lo) * np.exp(-26.0 * t)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    body = np.sin(ph) * np.exp(-10.5 * t)
    click = np.sin(2.0 * np.pi * 920.0 * t) * np.exp(-85.0 * t) * 0.25
    return np.tanh((body + click) * 1.35) * 0.72


def synth_anvil(dur: float = 0.42, base_hz: float = 420.0, seed: int = 11) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)
    metal = np.zeros(n, dtype=np.float64)
    for r, a, d in [(1.0, 0.5, 9.0), (1.47, 0.42, 11.0), (2.19, 0.34, 14.0), (3.41, 0.22, 18.0)]:
        metal += a * np.sin(2.0 * np.pi * base_hz * r * t) * np.exp(-d * t)
    hit = bp_filter(rng.standard_normal(n), 900, 4800, order=2) * np.exp(-28.0 * t) * 0.65
    low = np.sin(2.0 * np.pi * 110.0 * t) * np.exp(-18.0 * t) * 0.35
    return np.tanh((metal + hit + low) * 1.1) * 0.55


def synth_steam_tick(dur: float = 0.09, hi_hz: float = 4200.0, seed: int = 21) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)
    noise = hp_filter(rng.standard_normal(n), hi_hz, order=2)
    env = np.minimum(1.0, t / 0.002) * np.exp(-32.0 * t)
    return noise * env * 0.26


def synth_abyss_bed(n: int, root_midi: float, seed: int = 5) -> np.ndarray:
    """Seamless deep underwater / chamber pressure bed spanning the entire loop."""
    t = np.arange(n, dtype=np.float64) / SR
    dur = n / SR
    rng = np.random.default_rng(seed)
    # Periodic LFO (exact integer cycles over loop duration)
    lfo1 = 0.65 + 0.35 * np.sin(2.0 * np.pi * 2.0 * t / dur)
    lfo2 = 0.65 + 0.35 * np.cos(2.0 * np.pi * 3.0 * t / dur)
    f0 = midi_to_hz(root_midi)
    # Quantize drone frequencies to integer cycles of loop duration for zero-seam wrap!
    f_q1 = max(1, round(f0 * dur)) / dur
    f_q2 = max(1, round(f0 * 1.5 * dur)) / dur
    sub = (0.55 * np.sin(2.0 * np.pi * f_q1 * t) * lfo1 +
           0.22 * np.sin(2.0 * np.pi * f_q2 * t) * lfo2)
    # Periodic filtered noise via FFT zero-phase lowpass
    raw_l = rng.standard_normal(n)
    raw_r = rng.standard_normal(n)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = np.exp(-((freqs - 180.0) / 140.0) ** 2) * 0.7 + np.exp(-((freqs - 520.0) / 220.0) ** 2) * 0.25
    mask[0] = 0.0
    bed_l = np.fft.irfft(np.fft.rfft(raw_l) * mask, n=n)
    bed_r = np.fft.irfft(np.fft.rfft(raw_r) * mask, n=n)
    bed_l /= (np.std(bed_l) + 1e-9)
    bed_r /= (np.std(bed_r) + 1e-9)
    st = np.zeros((n, 2), dtype=np.float64)
    st[:, 0] = sub * 0.24 + bed_l * 0.055 * lfo1
    st[:, 1] = sub * 0.24 + bed_r * 0.055 * lfo2
    return st


def finalize_and_write(stereo: np.ndarray, out_path: str, target_rms_db: float = -15.5):
    # Remove any DC offset
    stereo = stereo - np.mean(stereo, axis=0, keepdims=True)
    # High-pass sub-rumble below 28 Hz
    stereo[:, 0] = hp_filter(stereo[:, 0], 28.0, order=2)
    stereo[:, 1] = hp_filter(stereo[:, 1], 28.0, order=2)
    # RMS loudness normalization
    rms = np.sqrt(np.mean(stereo ** 2) + 1e-12)
    target_rms = 10.0 ** (target_rms_db / 20.0)
    stereo = stereo * (target_rms / rms)
    # Gentle soft limiter keeping true peak <= -1.5 dBFS (~0.84)
    stereo = 0.84 * np.tanh(stereo / 0.84)
    pcm = np.clip(np.round(stereo * 32767.0), -32768, 32767).astype(np.int16)
    with wave.open(out_path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    peak_db = 20.0 * np.log10(np.max(np.abs(stereo)) + 1e-12)
    final_rms_db = 20.0 * np.log10(np.sqrt(np.mean(stereo ** 2)) + 1e-12)
    return stereo.shape[0] / SR, peak_db, final_rms_db


# ==================== 10 Track Compositions ====================

def gen_menu():
    # D Phrygian, 68 BPM, 8 bars (4/4) = 28.24s
    bpm, bars = 68.0, 8
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 26, seed=101)  # D1
    # Slow cello progression: Dm - Eb - C - Dm (2 bars each)
    chords = [(38, 45, 50, 53), (39, 46, 51, 55), (36, 43, 48, 52), (38, 45, 50, 53)]
    for i, ch in enumerate(chords):
        t0 = i * 2.0 * bar
        for k, note in enumerate(ch):
            add_wrap(st, t0, synth_cello_pad(note, 2.15 * bar, cutoff=640.0 + k * 80, atk=0.6, rel=0.7), pan=-0.35 + k * 0.24, gain=0.22)
    # Distant bronze diving-bell tolls
    bell_notes = [(0.0, 50), (2.0 * bar, 51), (4.0 * bar, 48), (6.0 * bar, 45), (7.0 * bar, 50)]
    for t0, note in bell_notes:
        add_wrap(st, t0, synth_bronze_bell(note, 4.2, strike=0.18), pan=0.32 if note % 2 else -0.30, gain=0.28)
    # Sparse glassy melody motif
    motif = [(1.0, 62), (2.5, 63), (4.0, 69), (6.0, 65), (9.0, 63), (11.0, 62), (14.0, 60),
             (17.0, 62), (19.0, 65), (21.5, 64), (24.0, 62), (27.0, 57), (29.0, 62)]
    for b_idx, note in motif:
        add_wrap(st, b_idx * beat, synth_pluck(note, 1.8, dark=1700.0), pan=np.sin(b_idx) * 0.45, gain=0.22)
    return circular_reverb(st, rt60=3.0, wet=0.44, damp_hz=2800.0, seed=101)


def gen_lab():
    # A Dorian, 76 BPM, 8 bars = 25.26s
    bpm, bars = 76.0, 8
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 33, seed=202)  # A1
    # Warm cello chords: Am9 - G6 - F#m7b5 - Em7
    chords = [(45, 52, 57, 60), (43, 50, 55, 59), (42, 49, 54, 57), (40, 47, 52, 55)]
    for i, ch in enumerate(chords):
        t0 = i * 2.0 * bar
        for k, note in enumerate(ch):
            add_wrap(st, t0, synth_cello_pad(note, 2.1 * bar, cutoff=720.0 + k * 70, atk=0.45, rel=0.55), pan=-0.32 + k * 0.22, gain=0.20)
    # Delicate brass clockwork ticks every half-beat
    for step in range(bars * 8):
        accent = 0.24 if step % 4 == 0 else (0.14 if step % 2 == 0 else 0.08)
        add_wrap(st, step * beat * 0.5, synth_steam_tick(0.05, 3600.0 if step % 2 == 0 else 5200.0, seed=200 + step), pan=0.22 if step % 2 else -0.22, gain=accent)
    # Contemplative bone-harp arpeggio
    arp_bars = [
        [57, 60, 64, 66, 64, 60, 57, 64],
        [57, 60, 64, 69, 66, 64, 60, 57],
        [55, 59, 62, 66, 62, 59, 55, 62],
        [55, 59, 64, 62, 59, 55, 52, 59],
        [54, 57, 60, 64, 60, 57, 54, 60],
        [54, 57, 62, 60, 57, 54, 57, 60],
        [52, 55, 59, 64, 59, 55, 52, 59],
        [52, 57, 59, 64, 60, 59, 57, 52],
    ]
    for b_i, notes in enumerate(arp_bars):
        for s_i, note in enumerate(notes):
            add_wrap(st, b_i * bar + s_i * beat * 0.5, synth_pluck(note, 1.0, dark=1550.0), pan=-0.38 + (s_i % 4) * 0.25, gain=0.24)
    return circular_reverb(st, rt60=2.2, wet=0.34, damp_hz=3200.0, seed=202)


def gen_reef():
    # E Minor, 108 BPM, 12 bars = 26.67s — damp industrial hydraulic groove
    bpm, bars = 108.0, 12
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 28, seed=303)  # E1
    prog = [40, 40, 43, 42, 40, 40, 45, 43, 40, 38, 43, 42]
    for b_i, root in enumerate(prog):
        t0 = b_i * bar
        # Driving hydraulic kick + anvil snare
        for k_b in [0.0, 1.5, 2.5]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.24, 132.0, 39.0), pan=0.0, gain=0.56)
        add_wrap(st, t0 + 1.0 * beat, synth_anvil(0.26, 360.0, seed=300 + b_i), pan=0.18, gain=0.28)
        add_wrap(st, t0 + 3.0 * beat, synth_anvil(0.30, 320.0, seed=340 + b_i), pan=-0.18, gain=0.34)
        for s in range(8):
            add_wrap(st, t0 + s * beat * 0.5, synth_steam_tick(0.06, 4400.0, seed=380 + s), pan=0.28 if s % 2 else -0.28, gain=0.16 if s % 2 else 0.10)
        # Syncopated bassline
        for off, semi in [(0.0, 0), (0.75, 0), (1.5, 7), (2.0, 0), (2.75, 5), (3.5, 3)]:
            add_wrap(st, t0 + off * beat, synth_bass(root + semi, beat * 0.65, drive=1.4, cutoff=560.0), pan=0.0, gain=0.38)
        # Tense cello pad every 2 bars
        if b_i % 2 == 0:
            add_wrap(st, t0, synth_cello_pad(root + 12, bar * 2.05, cutoff=820.0, atk=0.2, rel=0.3), pan=-0.35, gain=0.22)
            add_wrap(st, t0, synth_cello_pad(root + 19, bar * 2.05, cutoff=900.0, atk=0.25, rel=0.3), pan=0.35, gain=0.18)
        # Rhythmic staccato pluck riff
        riff = [12, 15, 19, 15, 14, 15, 12, 10] if b_i % 4 < 3 else [14, 15, 19, 22, 19, 17, 15, 14]
        for s, semi in enumerate(riff):
            add_wrap(st, t0 + s * beat * 0.5, synth_pluck(root + semi, 0.42, dark=1600.0), pan=-0.30 + (s % 4) * 0.20, gain=0.20)
    return circular_reverb(st, rt60=1.8, wet=0.28, damp_hz=3000.0, seed=303)


def gen_bell():
    # C Harmonic Minor, 114 BPM, 12 bars = 25.26s — clockwork bronze carillon & gothic organ
    bpm, bars = 114.0, 12
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 24, seed=404)  # C1
    prog = [36, 36, 44, 43, 36, 41, 44, 43, 36, 39, 41, 43]
    for b_i, root in enumerate(prog):
        t0 = b_i * bar
        # Pendulum kick & clockwork ticks
        for k_b in [0.0, 2.0, 3.5]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.24, 140.0, 40.0), pan=0.0, gain=0.52)
        for a_b in [1.0, 3.0]:
            add_wrap(st, t0 + a_b * beat, synth_anvil(0.28, 540.0, seed=400 + b_i), pan=0.25 if a_b == 1.0 else -0.25, gain=0.30)
        for s in range(8):
            add_wrap(st, t0 + s * beat * 0.5, synth_steam_tick(0.05, 5000.0, seed=420 + s), pan=-0.35 if s % 2 == 0 else 0.35, gain=0.18 if s % 2 == 0 else 0.11)
        # Organ chords
        add_wrap(st, t0, synth_organ(root + 12, bar * 1.02, bright=0.8), pan=-0.28, gain=0.24)
        add_wrap(st, t0, synth_organ(root + 15, bar * 1.02, bright=0.7), pan=0.28, gain=0.20)
        # Polyrhythmic bronze bell ostinato (3-step feel over 8 eighth-notes)
        bell_pat = [0, 3, 7, 11, 7, 3, 12, 7]
        for s in [0, 3, 6]:
            add_wrap(st, t0 + s * beat * 0.5, synth_bronze_bell(root + 24 + bell_pat[(b_i * 3 + s) % len(bell_pat)], 1.8, strike=0.22), pan=-0.42 + (s / 6.0) * 0.84, gain=0.22)
        # Bass
        for off in [0.0, 1.5, 2.0, 3.0]:
            add_wrap(st, t0 + off * beat, synth_bass(root, beat * 0.7, drive=1.25, cutoff=500.0), pan=0.0, gain=0.36)
    return circular_reverb(st, rt60=2.3, wet=0.34, damp_hz=3600.0, seed=404)


def gen_furnace():
    # F# Phrygian Dominant, 122 BPM, 12 bars = 23.61s — heavy molten forge
    bpm, bars = 122.0, 12
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 30, seed=505)  # F#1
    prog = [42, 42, 43, 42, 42, 47, 45, 43, 42, 43, 46, 43]
    for b_i, root in enumerate(prog):
        t0 = b_i * bar
        # Heavy forge kick + massive anvil on 1 and 3
        for k_b in [0.0, 0.75, 2.0, 2.75, 3.5]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.22, 150.0, 37.0), pan=0.0, gain=0.60)
        add_wrap(st, t0 + 1.0 * beat, synth_anvil(0.36, 460.0, seed=510 + b_i), pan=-0.22, gain=0.42)
        add_wrap(st, t0 + 3.0 * beat, synth_anvil(0.38, 390.0, seed=550 + b_i), pan=0.22, gain=0.45)
        for s in range(8):
            add_wrap(st, t0 + s * beat * 0.5, synth_steam_tick(0.08, 3200.0, seed=580 + s), pan=0.30 if s % 2 else -0.30, gain=0.20)
        # Aggressive distorted bass riff
        for off, semi in [(0.0, 0), (0.5, 0), (1.0, 1), (1.5, 0), (2.0, 4), (2.5, 1), (3.0, 0), (3.5, -2)]:
            add_wrap(st, t0 + off * beat, synth_bass(root + semi, beat * 0.48, drive=2.0, cutoff=680.0), pan=0.0, gain=0.42)
        # Blistering brass stabs
        if b_i % 2 == 0:
            add_wrap(st, t0, synth_brass_stab(root + 12, beat * 1.8, grit=0.45), pan=-0.38, gain=0.28)
            add_wrap(st, t0 + 2.0 * beat, synth_brass_stab(root + 13, beat * 1.4, grit=0.50), pan=0.38, gain=0.26)
        else:
            add_wrap(st, t0 + 1.5 * beat, synth_brass_stab(root + 16, beat * 1.5, grit=0.45), pan=0.32, gain=0.26)
    return circular_reverb(st, rt60=1.7, wet=0.25, damp_hz=2900.0, seed=505)


def gen_spire():
    # B Minor / Locrian, 96 BPM, 10 bars = 25.00s — eerie sacred-fungal choir & crystalline spores
    bpm, bars = 96.0, 10
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 35, seed=606)  # B1
    chords = [(47, 50, 53, 59), (48, 52, 55, 60), (45, 48, 52, 57), (47, 50, 54, 59), (46, 50, 53, 58)]
    for i, ch in enumerate(chords):
        t0 = i * 2.0 * bar
        vowel = ["o", "u", "a", "o", "u"][i]
        for k, note in enumerate(ch):
            add_wrap(st, t0, synth_choir(note + 12, 2.15 * bar, vowel=vowel, atk=0.55, rel=0.65), pan=-0.45 + k * 0.30, gain=0.22)
    for b_i in range(bars):
        t0 = b_i * bar
        root = chords[b_i // 2][0]
        # Hypnotic deep-sea sub pulse
        for k_b in [0.0, 1.5, 3.0]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.28, 110.0, 35.0), pan=0.0, gain=0.46)
        add_wrap(st, t0 + 2.0 * beat, synth_bass(root - 12, beat * 1.8, drive=1.1, cutoff=380.0), pan=0.0, gain=0.34)
        # Crystalline high-register spore chimes
        scale = [71, 72, 74, 77, 79, 83]
        for s in range(6):
            note = scale[(b_i * 5 + s * 2) % len(scale)]
            add_wrap(st, t0 + s * (bar / 6.0), synth_bronze_bell(note, 1.6, strike=0.10), pan=np.sin(b_i + s) * 0.55, gain=0.14)
    return circular_reverb(st, rt60=3.1, wet=0.46, damp_hz=3800.0, seed=606)


def gen_chamber():
    # G Minor, 116 BPM, 12 bars = 24.83s — majestic golden cathedral organ & choir
    bpm, bars = 116.0, 12
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 31, seed=707)  # G1
    chords = [
        (43, 50, 55, 58), (43, 50, 55, 58),
        (39, 46, 51, 55), (41, 48, 53, 57),
        (43, 50, 55, 58), (48, 55, 60, 63),
        (46, 53, 58, 62), (45, 52, 57, 61),
        (43, 50, 55, 58), (39, 46, 51, 55),
        (48, 55, 60, 63), (42, 50, 54, 57),
    ]
    melody = [67, 70, 74, 72, 70, 69, 67, 66, 67, 70, 75, 74]
    for b_i, ch in enumerate(chords):
        t0 = b_i * bar
        root = ch[0]
        # Ceremonial war percussion
        for k_b in [0.0, 1.5, 2.0, 3.0]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.24, 138.0, 39.0), pan=0.0, gain=0.52)
        add_wrap(st, t0 + 1.0 * beat, synth_anvil(0.30, 520.0, seed=700 + b_i), pan=-0.25, gain=0.26)
        add_wrap(st, t0 + 3.0 * beat, synth_anvil(0.30, 440.0, seed=740 + b_i), pan=0.25, gain=0.28)
        # Golden pipe organ + solemn choir
        for k, note in enumerate(ch):
            add_wrap(st, t0, synth_organ(note, bar * 1.04, bright=1.15), pan=-0.36 + k * 0.24, gain=0.20)
        if b_i % 2 == 0:
            add_wrap(st, t0, synth_choir(ch[2] + 12, bar * 2.08, vowel="a", atk=0.35, rel=0.45), pan=-0.30, gain=0.22)
            add_wrap(st, t0, synth_choir(ch[3] + 12, bar * 2.08, vowel="o", atk=0.35, rel=0.45), pan=0.30, gain=0.20)
        # Soaring brass/bell melody
        add_wrap(st, t0, synth_brass_stab(melody[b_i], beat * 2.2, grit=0.20), pan=0.12 if b_i % 2 else -0.12, gain=0.24)
        add_wrap(st, t0 + 2.5 * beat, synth_bronze_bell(melody[b_i] + 12, 1.5, strike=0.14), pan=-0.35 if b_i % 2 else 0.35, gain=0.16)
        add_wrap(st, t0, synth_bass(root - 12, beat * 3.5, drive=1.2, cutoff=480.0), pan=0.0, gain=0.34)
    return circular_reverb(st, rt60=2.6, wet=0.38, damp_hz=3500.0, seed=707)


def gen_endless():
    # C# Phrygian / Diminished, 126 BPM, 12 bars = 22.86s — relentless abyssal pressure
    bpm, bars = 126.0, 12
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 25, seed=808)  # C#1
    prog = [37, 37, 38, 43, 37, 40, 43, 42, 37, 38, 40, 44]
    for b_i, root in enumerate(prog):
        t0 = b_i * bar
        for k_b in [0.0, 0.75, 1.5, 2.5, 3.25]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.20, 145.0, 36.0), pan=0.0, gain=0.58)
        for a_b in [1.0, 2.75]:
            add_wrap(st, t0 + a_b * beat, synth_anvil(0.28, 490.0 if a_b == 1.0 else 330.0, seed=810 + b_i), pan=-0.28 if a_b == 1.0 else 0.28, gain=0.34)
        for s in range(8):
            add_wrap(st, t0 + s * beat * 0.5, synth_steam_tick(0.06, 4800.0, seed=850 + s), pan=0.38 if s % 2 else -0.38, gain=0.18)
        # Shifting dissonant arpeggio
        arp = [0, 1, 6, 7, 12, 7, 6, 1]
        for s, semi in enumerate(arp):
            add_wrap(st, t0 + s * beat * 0.5, synth_pluck(root + 24 + semi, 0.36, dark=2100.0), pan=-0.45 + (s / 7.0) * 0.90, gain=0.22)
        for off in [0.0, 1.0, 2.0, 3.0]:
            add_wrap(st, t0 + off * beat, synth_bass(root, beat * 0.65, drive=1.7, cutoff=620.0), pan=0.0, gain=0.40)
        if b_i % 3 == 0:
            add_wrap(st, t0, synth_brass_stab(root + 18, beat * 2.2, grit=0.42), pan=0.0, gain=0.24)
    return circular_reverb(st, rt60=2.2, wet=0.32, damp_hz=3400.0, seed=808)


def gen_boss():
    # D Minor / Phrygian, 132 BPM, 16 bars = 29.09s — peak adrenaline boss battle
    bpm, bars = 132.0, 16
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 26, seed=909)  # D1
    prog = [38, 38, 39, 38, 41, 41, 43, 45, 38, 38, 46, 45, 43, 41, 39, 37]
    theme = [62, 65, 63, 62, 69, 67, 65, 64, 62, 69, 70, 69, 67, 65, 63, 61]
    for b_i, root in enumerate(prog):
        t0 = b_i * bar
        # Double-time war drums & anvil
        for k_b in [0.0, 0.5, 1.5, 2.0, 2.5, 3.5]:
            add_wrap(st, t0 + k_b * beat, synth_kick(0.20, 156.0, 38.0), pan=0.0, gain=0.60)
        add_wrap(st, t0 + 1.0 * beat, synth_anvil(0.32, 440.0, seed=910 + b_i), pan=-0.24, gain=0.42)
        add_wrap(st, t0 + 3.0 * beat, synth_anvil(0.34, 370.0, seed=950 + b_i), pan=0.24, gain=0.44)
        for s in range(8):
            add_wrap(st, t0 + s * beat * 0.5, synth_steam_tick(0.06, 4600.0, seed=980 + s), pan=0.35 if s % 2 else -0.35, gain=0.18)
        # Galloping bass ostinato
        for s in range(8):
            semi = 0 if s % 4 != 3 else 7
            add_wrap(st, t0 + s * beat * 0.5, synth_bass(root + semi, beat * 0.42, drive=1.8, cutoff=680.0), pan=0.0, gain=0.40)
        # Colossal brass horn theme
        add_wrap(st, t0, synth_brass_stab(theme[b_i], beat * 2.6, grit=0.38), pan=-0.18 if b_i % 2 == 0 else 0.18, gain=0.30)
        add_wrap(st, t0, synth_brass_stab(theme[b_i] - 12, beat * 2.4, grit=0.42), pan=0.18 if b_i % 2 == 0 else -0.18, gain=0.24)
        # Tolling doom bell every 2 bars
        if b_i % 2 == 0:
            add_wrap(st, t0, synth_bronze_bell(root + 24, 2.6, strike=0.28), pan=-0.40 if (b_i // 2) % 2 == 0 else 0.40, gain=0.26)
        # Dramatic choir swell in second half (bars 8..15)
        if b_i >= 8 and b_i % 2 == 0:
            add_wrap(st, t0, synth_choir(root + 24, bar * 2.05, vowel="a", atk=0.25, rel=0.35), pan=-0.38, gain=0.24)
            add_wrap(st, t0, synth_choir(root + 31, bar * 2.05, vowel="o", atk=0.25, rel=0.35), pan=0.38, gain=0.22)
    return circular_reverb(st, rt60=2.0, wet=0.30, damp_hz=3300.0, seed=909)


def gen_ending():
    # F Lydian / D Minor cathartic resolution, 64 BPM, 8 bars = 30.00s
    bpm, bars = 64.0, 8
    beat = 60.0 / bpm
    bar = beat * 4.0
    n = int(round(bars * bar * SR))
    st = synth_abyss_bed(n, 29, seed=1010)  # F1
    chords = [
        (41, 48, 53, 57, 64),  # Fmaj7
        (38, 45, 50, 53, 60),  # Dm7
        (46, 53, 58, 62, 65),  # Bbmaj7
        (45, 52, 57, 60, 64),  # Am7
    ]
    for i, ch in enumerate(chords):
        t0 = i * 2.0 * bar
        for k, note in enumerate(ch):
            add_wrap(st, t0, synth_cello_pad(note, 2.2 * bar, cutoff=760.0 + k * 90, atk=0.7, rel=0.8), pan=-0.42 + k * 0.21, gain=0.18)
        add_wrap(st, t0, synth_choir(ch[2] + 12, 2.2 * bar, vowel="a" if i % 2 == 0 else "o", atk=0.75, rel=0.85), pan=-0.25, gain=0.22)
        add_wrap(st, t0, synth_choir(ch[3] + 12, 2.2 * bar, vowel="u" if i % 2 == 0 else "a", atk=0.75, rel=0.85), pan=0.25, gain=0.20)
        # Gentle resonant bronze chimes
        add_wrap(st, t0 + 0.5 * bar, synth_bronze_bell(ch[4], 4.0, strike=0.10), pan=0.35 if i % 2 else -0.35, gain=0.18)
        add_wrap(st, t0 + 1.5 * bar, synth_bronze_bell(ch[3] + 12, 3.6, strike=0.08), pan=-0.35 if i % 2 else 0.35, gain=0.15)
    return circular_reverb(st, rt60=3.4, wet=0.48, damp_hz=3200.0, seed=1010)


TRACKS = [
    ("menu", gen_menu),
    ("lab", gen_lab),
    ("reef", gen_reef),
    ("bell", gen_bell),
    ("furnace", gen_furnace),
    ("spire", gen_spire),
    ("chamber", gen_chamber),
    ("endless", gen_endless),
    ("boss", gen_boss),
    ("ending", gen_ending),
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    total_bytes = 0
    for name, fn in TRACKS:
        stereo = fn()
        if not np.all(np.isfinite(stereo)):
            raise RuntimeError(f"Non-finite samples in track {name}")
        out_path = os.path.join(OUT_DIR, f"{name}.wav")
        dur, peak_db, rms_db = finalize_and_write(stereo, out_path)
        size = os.path.getsize(out_path)
        total_bytes += size
        print(f"Generated {name:8s}.wav | {dur:5.2f}s | {size/1024/1024:4.2f} MB | peak={peak_db:5.2f} dB | rms={rms_db:6.2f} dB")
    print(f"All {len(TRACKS)} tracks generated ({total_bytes/1024/1024:.2f} MB total) in {OUT_DIR}")


if __name__ == "__main__":
    main()
