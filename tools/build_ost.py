"""
ULTRA-SHIFT // 5-Track Procedural Stereo Soundtrack Synthesizer
Generates 5 distinct, multi-section, seamless-loop stereo Ogg Vorbis tracks:
  - bgm_title.ogg  : 118 BPM - Shift Protocol (Sleek Cyber-Noir Setup Theme)
  - bgm_stage1.ogg : 134 BPM - Neon Overdrive (Dark Synthwave / Hotline Miami x Ghostrunner)
  - bgm_stage2.ogg : 116 BPM - Level 37 // Resonance (Liminal Dreamcore / Control Vapor-Breakbeat)
  - bgm_stage3.ogg : 142 BPM - Orbital Iron-Shift (Cosmic Trance-DnB / Armored Core x Mario Galaxy)
  - bgm_stage4.ogg : 152 BPM - Sovereign of the Black Sun (Apocalyptic Cyber-Orchestral Boss)
"""
import math
import os
import subprocess
import wave
import numpy as np

SR = 44100
OUT_DIR = r"D:\Jam2026\neon_shift\assets\audio"
TMP_DIR = r"C:\Users\Dimtop\.gemini\antigravity\brain\4b63adc1-707c-4e62-acb4-8cefc89fd062\scratch\ost_tmp"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(TMP_DIR, exist_ok=True)

RNG = np.random.default_rng(20261130)


def m2f(midi_note: float) -> float:
    return 440.0 * (2.0 ** ((midi_note - 69.0) / 12.0))


def bandlimited_saw(phase: np.ndarray, harmonics: int = 12) -> np.ndarray:
    """Rich warm anti-aliased additive sawtooth."""
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1):
        out += np.sin(phase * k) * ((-1.0) ** (k + 1) / k)
    return out * (2.0 / math.pi)


def bandlimited_square(phase: np.ndarray, harmonics: int = 9) -> np.ndarray:
    out = np.zeros_like(phase)
    for k in range(1, harmonics * 2, 2):
        out += np.sin(phase * k) / k
    return out * (4.0 / math.pi)


def fft_lowpass_stereo(sig: np.ndarray, cutoff_hz: float, slope: float = 2.0) -> np.ndarray:
    """Smooth zero-phase circular FFT lowpass (100% seamless loop safe!)."""
    n = sig.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    resp = 1.0 / (1.0 + (freqs / max(cutoff_hz, 30.0)) ** (2.0 * slope))
    out = np.empty_like(sig)
    for ch in range(2):
        spec = np.fft.rfft(sig[:, ch])
        out[:, ch] = np.fft.irfft(spec * resp, n=n)
    return out


def fft_highpass_stereo(sig: np.ndarray, cutoff_hz: float) -> np.ndarray:
    n = sig.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    resp = (freqs / max(cutoff_hz, 10.0)) ** 2 / (1.0 + (freqs / max(cutoff_hz, 10.0)) ** 2)
    out = np.empty_like(sig)
    for ch in range(2):
        spec = np.fft.rfft(sig[:, ch])
        out[:, ch] = np.fft.irfft(spec * resp, n=n)
    return out


def add_circular(buf: np.ndarray, start_idx: int, chunk: np.ndarray) -> None:
    """Add stereo chunk into stereo buffer wrapping seamlessly around loop end."""
    n = buf.shape[0]
    m = chunk.shape[0]
    start = start_idx % n
    end = start + m
    if end <= n:
        buf[start:end] += chunk
    else:
        first = n - start
        buf[start:n] += chunk[:first]
        rem = m - first
        if rem <= n:
            buf[0:rem] += chunk[first:]
        else:
            buf[0:n] += chunk[first:first + n]


def stereo_pingpong_delay(sig: np.ndarray, delay_sec: float, feedback: float = 0.42, wet: float = 0.28, lp_hz: float = 3600.0) -> np.ndarray:
    """Circular stereo ping-pong echo (seamless across loop seam!)."""
    d = max(1, int(round(delay_sec * SR)))
    wet_buf = np.zeros_like(sig)
    cur = fft_lowpass_stereo(sig, lp_hz, 1.5)
    g = feedback
    for tap in range(1, 7):
        shifted = np.roll(cur, d * tap, axis=0)
        if tap % 2 == 1:
            shifted = shifted[:, ::-1]
        wet_buf += shifted * g
        g *= feedback
    return sig + wet_buf * wet


def stereo_plate_reverb(sig: np.ndarray, decay: float = 0.52, wet: float = 0.24, lp_hz: float = 4200.0) -> np.ndarray:
    """Lush circular multi-tap diffuse stereo reverb (zero seam click!)."""
    src = fft_lowpass_stereo(sig, lp_hz, 1.2)
    taps_l = [0.029, 0.047, 0.071, 0.103, 0.149, 0.211, 0.283, 0.379]
    taps_r = [0.031, 0.053, 0.079, 0.113, 0.163, 0.227, 0.307, 0.401]
    rev = np.zeros_like(sig)
    for k, (tl, tr) in enumerate(zip(taps_l, taps_r)):
        amp = (decay ** (k * 0.72)) * (0.28 if k < 4 else 0.20)
        sign = 1.0 if k % 2 == 0 else -1.0
        rev[:, 0] += np.roll(src[:, 0 if k % 2 == 0 else 1], int(tl * SR)) * amp * sign
        rev[:, 1] += np.roll(src[:, 1 if k % 2 == 0 else 0], int(tr * SR)) * amp * (-sign)
    rev = fft_lowpass_stereo(rev, lp_hz * 0.85, 1.0)
    return sig + rev * wet


def make_kick(punch_hz: float = 165.0, sub_hz: float = 45.0, dur: float = 0.28, drive: float = 1.65) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    freq = sub_hz + (punch_hz - sub_hz) * np.exp(-t * 28.0)
    ph = 2.0 * math.pi * np.cumsum(freq) / SR
    env = np.exp(-t * 10.5) * np.minimum(t / 0.0025, 1.0)
    click = np.sin(2.0 * math.pi * 1650.0 * t) * np.exp(-t * 140.0) * 0.22
    s = np.tanh((np.sin(ph) * 0.95 + click) * drive) * env
    return np.column_stack([s, s])


def make_snare(gated: bool = True, tone_hz: float = 195.0, dur: float = 0.28, bright: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(2.0 * math.pi * (tone_hz * np.exp(-t * 14.0) + 115.0) * t) * np.exp(-t * 19.0) * 0.55
    nl = RNG.uniform(-1.0, 1.0, n)
    nr = RNG.uniform(-1.0, 1.0, n)
    # 1-pole highpass for crisp sizzle
    nl = nl - np.convolve(nl, np.ones(5) / 5.0, mode="same")
    nr = nr - np.convolve(nr, np.ones(5) / 5.0, mode="same")
    if gated:
        gate = np.where(t < 0.145, np.exp(-t * 4.5), np.exp(-(t - 0.145) * 42.0) * math.exp(-0.145 * 4.5))
    else:
        gate = np.exp(-t * 16.0)
    atk = np.minimum(t / 0.002, 1.0)
    sl = np.tanh((body + nl * 0.72 * bright * gate) * 1.45) * atk
    sr = np.tanh((body + nr * 0.72 * bright * gate) * 1.45) * atk
    return np.column_stack([sl, sr])


def make_hat(open_hat: bool = False, pan: float = 0.0) -> np.ndarray:
    dur = 0.24 if open_hat else 0.055
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    noise = RNG.uniform(-1.0, 1.0, n)
    # High-pass metallic hat shimmer
    hp = noise - np.convolve(noise, np.ones(4) / 4.0, mode="same")
    metal = (
        np.sin(2.0 * math.pi * 6420.0 * t)
        + np.sin(2.0 * math.pi * 8310.0 * t) * 0.7
        + np.sin(2.0 * math.pi * 10470.0 * t) * 0.5
    ) * 0.18
    env = np.exp(-t * (13.0 if open_hat else 68.0)) * np.minimum(t / 0.001, 1.0)
    s = (hp * 0.75 + metal) * env
    gl = math.sqrt(0.5 * (1.0 - pan))
    gr = math.sqrt(0.5 * (1.0 + pan))
    return np.column_stack([s * gl, s * gr])


def make_crash(dur: float = 1.65) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    nl = RNG.uniform(-1.0, 1.0, n)
    nr = RNG.uniform(-1.0, 1.0, n)
    nl = nl - np.convolve(nl, np.ones(4) / 4.0, mode="same")
    nr = nr - np.convolve(nr, np.ones(4) / 4.0, mode="same")
    env = np.exp(-t * 2.4) * np.minimum(t / 0.006, 1.0)
    return np.column_stack([nl * env * 0.42, nr * env * 0.42])


def make_tom(start_hz: float = 180.0, end_hz: float = 72.0, dur: float = 0.26, pan: float = 0.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    freq = end_hz + (start_hz - end_hz) * np.exp(-t * 15.0)
    ph = 2.0 * math.pi * np.cumsum(freq) / SR
    s = np.tanh(np.sin(ph) * 1.4) * np.exp(-t * 9.5) * np.minimum(t / 0.003, 1.0)
    return np.column_stack([s * math.sqrt(0.5 * (1.0 - pan)), s * math.sqrt(0.5 * (1.0 + pan))])


def synth_supersaw_note(freq: float, dur: float, detune_cents: float = 10.0, harmonics: int = 10, atk: float = 0.008, rel: float = 0.06, vib_hz: float = 0.0, vib_cents: float = 0.0) -> np.ndarray:
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    vib = (2.0 ** (np.sin(2.0 * math.pi * vib_hz * t) * (vib_cents / 1200.0))) if vib_hz > 0.0 else 1.0
    cents = [-detune_cents, -detune_cents * 0.42, 0.0, detune_cents * 0.42, detune_cents]
    pans = [-0.85, -0.38, 0.0, 0.38, 0.85]
    l = np.zeros(n, dtype=np.float64)
    r = np.zeros(n, dtype=np.float64)
    for c, p in zip(cents, pans):
        f_inst = freq * (2.0 ** (c / 1200.0)) * vib
        ph = 2.0 * math.pi * np.cumsum(f_inst) / SR + RNG.uniform(0.0, 2.0 * math.pi)
        w = bandlimited_saw(ph, harmonics)
        l += w * math.sqrt(0.5 * (1.0 - p))
        r += w * math.sqrt(0.5 * (1.0 + p))
    env = np.minimum(t / max(atk, 0.001), 1.0)
    rel_n = min(n, max(1, int(rel * SR)))
    env[-rel_n:] *= np.linspace(1.0, 0.0, rel_n)
    scale = 0.28 * env
    return np.column_stack([l * scale, r * scale])


def synth_bass_note(freq: float, dur: float, grit: float = 1.6, sub_mix: float = 0.60, decay_rate: float = 7.5) -> np.ndarray:
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    ph = 2.0 * math.pi * freq * t
    ph2 = 2.0 * math.pi * (freq * 1.004) * t
    saw = (bandlimited_saw(ph, 8) + bandlimited_saw(ph2, 7)) * 0.5
    sub = np.sin(ph)
    # Envelope-modulated harmonic brightness
    bright = np.exp(-t * decay_rate) * 0.72 + 0.28
    sig = np.tanh((sub * sub_mix + saw * bright * 0.65) * grit)
    env = np.minimum(t / 0.004, 1.0)
    rel_n = min(n, int(0.025 * SR))
    env[-rel_n:] *= np.linspace(1.0, 0.0, rel_n)
    out = sig * env * 0.65
    return np.column_stack([out, out])


def synth_bell_ep_note(freq: float, dur: float, fm_idx: float = 1.8, ratio: float = 2.0, wobble_hz: float = 0.0, pan: float = 0.0) -> np.ndarray:
    """Warm glassy FM Rhodes / Poolrooms water-bell note."""
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    wob = (1.0 + np.sin(2.0 * math.pi * wobble_hz * t) * 0.0045) if wobble_hz > 0.0 else 1.0
    ph = 2.0 * math.pi * np.cumsum(np.full(n, freq) * wob) / SR
    mod = np.sin(ph * ratio) * fm_idx * np.exp(-t * 5.2)
    car = np.sin(ph + mod) * 0.75 + np.sin(ph * 2.0) * 0.20 * np.exp(-t * 3.5)
    env = np.minimum(t / 0.008, 1.0) * np.exp(-t * 1.9)
    rel_n = min(n, int(0.04 * SR))
    env[-rel_n:] *= np.linspace(1.0, 0.0, rel_n)
    s = car * env * 0.62
    return np.column_stack([s * math.sqrt(0.5 * (1.0 - pan)), s * math.sqrt(0.5 * (1.0 + pan))])


def synth_choir_organ_chord(midi_notes: list[float], dur: float, organ_mix: float = 0.45) -> np.ndarray:
    """Epic dark synthetic cathedral choir + pipe organ chord for Boss battle."""
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    l = np.zeros(n, dtype=np.float64)
    r = np.zeros(n, dtype=np.float64)
    for idx, mn in enumerate(midi_notes):
        f = m2f(mn)
        vib = 1.0 + np.sin(2.0 * math.pi * (4.8 + idx * 0.3) * t) * 0.004
        ph_l = 2.0 * math.pi * np.cumsum(f * 0.996 * vib) / SR
        ph_r = 2.0 * math.pi * np.cumsum(f * 1.004 * vib) / SR
        # Vocal formant-like harmonics (fundamental + 2nd + 3rd + soft 5th)
        v_l = np.sin(ph_l) * 0.55 + np.sin(ph_l * 2.0) * 0.28 + np.sin(ph_l * 3.0) * 0.16 + bandlimited_saw(ph_l, 7) * organ_mix
        v_r = np.sin(ph_r) * 0.55 + np.sin(ph_r * 2.0) * 0.28 + np.sin(ph_r * 3.0) * 0.16 + bandlimited_saw(ph_r, 7) * organ_mix
        l += v_l
        r += v_r
    norm = 0.28 / max(len(midi_notes), 1)
    env = np.minimum(t / 0.09, 1.0)
    rel_n = min(n, int(0.14 * SR))
    env[-rel_n:] *= np.linspace(1.0, 0.0, rel_n)
    return np.column_stack([l * norm * env, r * norm * env])


def apply_sidechain(sig: np.ndarray, kick_times_sec: list[float], depth: float = 0.52, release: float = 11.0) -> np.ndarray:
    n = sig.shape[0]
    duck = np.ones(n, dtype=np.float64)
    win = int(0.32 * SR)
    curve = 1.0 - depth * np.exp(-np.arange(win, dtype=np.float64) / SR * release)
    for kt in kick_times_sec:
        s = int(round(kt * SR)) % n
        e = s + win
        if e <= n:
            duck[s:e] = np.minimum(duck[s:e], curve)
        else:
            first = n - s
            duck[s:n] = np.minimum(duck[s:n], curve[:first])
            duck[0:win - first] = np.minimum(duck[0:win - first], curve[first:])
    return sig * duck[:, None]


def master_and_export(name: str, stereo: np.ndarray, target_rms: float = 0.22) -> str:
    # Remove any DC offset, warm analog saturation, normalize to balanced loudness
    stereo = stereo - np.mean(stereo, axis=0, keepdims=True)
    rms = float(np.sqrt(np.mean(stereo ** 2)) + 1e-9)
    stereo = stereo * (target_rms / rms)
    stereo = np.tanh(stereo * 1.15) * 0.90
    peak = float(np.max(np.abs(stereo)) + 1e-9)
    if peak > 0.96:
        stereo *= (0.96 / peak)

    wav_path = os.path.join(TMP_DIR, f"{name}.wav")
    ogg_path = os.path.join(OUT_DIR, f"{name}.ogg")
    pcm = np.clip(stereo * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    subprocess.run([
        "ffmpeg", "-y", "-v", "error",
        "-i", wav_path,
        "-c:a", "libvorbis", "-q:a", "4.5",
        ogg_path
    ], check=True)
    dur = stereo.shape[0] / SR
    sz = os.path.getsize(ogg_path)
    print(f"BUILT {name}.ogg | {dur:.2f}s | {sz/1024:.1f} KB")
    return ogg_path


# =========================================================================
# TRACK 0: TITLE / SETUP SCREEN — "SHIFT PROTOCOL" (118 BPM, 16 Bars, ~32.5s)
# =========================================================================
def build_bgm_title():
    bpm = 118.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    step = beat * 0.25
    bars = 16
    total_n = int(round(bars * bar * SR))

    pads = np.zeros((total_n, 2), dtype=np.float64)
    arp = np.zeros((total_n, 2), dtype=np.float64)
    bass = np.zeros((total_n, 2), dtype=np.float64)
    drums = np.zeros((total_n, 2), dtype=np.float64)

    # Atmospheric Am9 -> Fmaj7 -> Dm9 -> Em7
    chords = [
        [57, 60, 64, 67, 71], # Am9
        [53, 57, 60, 64, 67], # Fmaj9
        [50, 53, 57, 60, 64], # Dm9
        [52, 55, 59, 62, 67], # Em7
    ]
    roots = [33, 29, 38, 40] # A1, F1, D2, E2
    kick = make_kick(130.0, 44.0, 0.24, 1.35)
    hat_c = make_hat(False, 0.25)
    rim = make_snare(False, 340.0, 0.12, 0.45)

    kick_times = []
    for b in range(bars):
        ci = b % 4
        t0 = b * bar
        # Lush warm Juno pad every bar
        for note in chords[ci]:
            add_circular(pads, int(t0 * SR), synth_supersaw_note(m2f(note), bar * 1.02, 12.0, 7, 0.14, 0.18) * 0.26)
        # Pulsing deep analog bass on 8ths
        for s in range(0, 16, 2):
            oct_add = 12 if (s % 4 == 2) else 0
            add_circular(bass, int((t0 + s * step) * SR), synth_bass_note(m2f(roots[ci] + oct_add), step * 1.6, 1.25, 0.78, 9.5) * 0.58)
        # Crystalline electric piano / glass arp
        arp_notes = chords[ci] + [chords[ci][2] + 12, chords[ci][1] + 12, chords[ci][0] + 12]
        for s in range(16):
            if b >= 4 or s % 2 == 0:
                mn = arp_notes[(s + b * 2) % len(arp_notes)] + (12 if b >= 8 and s % 4 == 3 else 0)
                pan = math.sin(s * 0.7) * 0.65
                add_circular(arp, int((t0 + s * step) * SR), synth_bell_ep_note(m2f(mn), step * 2.4, 1.4, 2.0, 0.0, pan) * (0.36 if b >= 8 else 0.28))
        # Subtle pulse kick & soft rimshot from bar 4 onward
        for bt in range(4):
            kt = t0 + bt * beat
            if b >= 4 and (bt == 0 or bt == 2):
                add_circular(drums, int(kt * SR), kick * 0.62)
                kick_times.append(kt)
            if b >= 8 and (bt == 1 or bt == 3):
                add_circular(drums, int(kt * SR), rim * 0.34)
        for s in range(16):
            if b >= 4 and s % 2 == 1:
                add_circular(drums, int((t0 + s * step) * SR), hat_c * 0.22)

    pads = fft_lowpass_stereo(pads, 1750.0, 1.8)
    pads = stereo_plate_reverb(pads, 0.58, 0.36, 3600.0)
    arp = stereo_pingpong_delay(arp, step * 3.0, 0.44, 0.34, 4200.0)
    bass = apply_sidechain(fft_lowpass_stereo(bass, 850.0, 1.8), kick_times, 0.36, 10.0)
    mix = pads * 0.75 + bass * 0.78 + arp * 0.72 + drums * 0.68
    master_and_export("bgm_title", mix, target_rms=0.17)


# =========================================================================
# TRACK 1: STAGE 01 NEON SKYLINE — "NEON OVERDRIVE" (134 BPM, 24 Bars, ~43s)
# =========================================================================
def build_bgm_stage1():
    bpm = 134.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    step = beat * 0.25
    bars = 24
    total_n = int(round(bars * bar * SR))

    drums = np.zeros((total_n, 2), dtype=np.float64)
    bass = np.zeros((total_n, 2), dtype=np.float64)
    pads = np.zeros((total_n, 2), dtype=np.float64)
    lead = np.zeros((total_n, 2), dtype=np.float64)
    arp = np.zeros((total_n, 2), dtype=np.float64)

    kick = make_kick(178.0, 44.0, 0.27, 1.85)
    snare = make_snare(True, 195.0, 0.26, 1.15)
    hat_c = make_hat(False, 0.22)
    hat_o = make_hat(True, -0.25)
    crash = make_crash(1.5)
    toms = [make_tom(210, 95, 0.22, -0.5), make_tom(160, 72, 0.22, 0.0), make_tom(120, 52, 0.24, 0.5)]

    # 8-bar Hotline Miami / Carpenter Brut progression (Am -> Am -> F -> G -> Am -> F -> Dm -> E7)
    prog_roots = [33, 33, 29, 31, 33, 29, 38, 40]
    prog_chords = [
        [57, 60, 64, 69], # Am
        [57, 60, 64, 71], # Am9
        [53, 57, 60, 65], # F
        [55, 59, 62, 67], # G
        [57, 60, 64, 69], # Am
        [53, 57, 60, 64], # Fmaj7
        [50, 53, 57, 62], # Dm
        [52, 56, 59, 64], # E7
    ]

    # Catchy 8-bar anthemic cyberpunk synthwave lead melody (MIDI notes per 8th-note slot; 0 = rest)
    mel_b = [
        # Bar 0 (Am)        Bar 1 (Am)          Bar 2 (F)           Bar 3 (G)
        76, 0, 79, 76, 72, 0, 74, 0,   76, 0, 81, 79, 76, 0, 74, 72,
        72, 0, 76, 72, 69, 0, 72, 0,   74, 0, 79, 76, 74, 0, 71, 0,
        # Bar 4 (Am)        Bar 5 (F)           Bar 6 (Dm)          Bar 7 (E7)
        76, 0, 81, 84, 83, 0, 79, 76,  77, 0, 76, 72, 69, 0, 72, 74,
        77, 0, 81, 79, 77, 0, 76, 74,  76, 0, 79, 80, 83, 0, 80, 76,
    ]
    # Climax counter-lead (Section C, octave higher energetic hook)
    mel_c = [
        81, 0, 84, 83, 81, 79, 76, 0,  81, 0, 88, 86, 84, 0, 83, 79,
        81, 0, 84, 81, 77, 0, 81, 83,  86, 0, 83, 79, 74, 0, 79, 83,
        84, 0, 88, 86, 84, 83, 81, 76, 81, 0, 84, 81, 77, 0, 79, 81,
        86, 0, 84, 81, 77, 79, 81, 84, 83, 0, 80, 76, 83, 86, 88, 0,
    ]

    kick_times = []
    for b in range(bars):
        sec = b // 8 # 0=A (drive), 1=B (melody), 2=C (climax)
        ci = b % 8
        t0 = b * bar

        if b in (0, 8, 16):
            add_circular(drums, int(t0 * SR), crash * 0.72)

        # Punchy 4-on-the-floor kick + 80s gated snare + 16th hats
        for bt in range(4):
            kt = t0 + bt * beat
            add_circular(drums, int(kt * SR), kick * 0.92)
            kick_times.append(kt)
            if bt in (1, 3):
                add_circular(drums, int(kt * SR), snare * 0.84)
        for s in range(16):
            ht = t0 + s * step
            if s % 4 == 2:
                add_circular(drums, int(ht * SR), hat_o * (0.44 if sec >= 1 else 0.30))
            elif s % 2 == 1 or sec == 2:
                add_circular(drums, int(ht * SR), hat_c * (0.34 if s % 2 == 1 else 0.20))

        # Snappy tom fill at end of every 8-bar section!
        if ci == 7:
            for k, step_i in enumerate([10, 12, 13, 14, 15]):
                add_circular(drums, int((t0 + step_i * step) * SR), toms[k % 3] * 0.70)

        # Driving 16th-note rolling octave synthwave bass
        root = prog_roots[ci]
        for s in range(16):
            # Syncopated octave bounce
            off = 12 if (s % 4 == 2 or (s == 15 and ci % 2 == 1)) else 0
            vel = 0.88 if s % 4 == 0 else (0.76 if s % 2 == 0 else 0.64)
            add_circular(bass, int((t0 + s * step) * SR), synth_bass_note(m2f(root + off), step * 0.96, 1.85, 0.62, 11.0) * vel)

        # Lush stereo synthwave brass-pad chords
        for mn in prog_chords[ci]:
            add_circular(pads, int(t0 * SR), synth_supersaw_note(m2f(mn), bar * 0.98, 13.0, 8, 0.04, 0.12) * (0.26 if sec == 0 else 0.34))

        # 16th Acid Arpeggio (Sections A & C)
        if sec in (0, 2):
            ch = prog_chords[ci]
            arp_seq = [ch[0], ch[1], ch[2], ch[3], ch[2], ch[1], ch[3] + 12, ch[2]]
            for s in range(16):
                mn = arp_seq[s % len(arp_seq)]
                pan = math.sin(s * 0.85) * 0.68
                n_s = synth_supersaw_note(m2f(mn), step * 0.85, 7.0, 9, 0.004, 0.03)
                gl, gr = math.sqrt(0.5 * (1.0 - pan)), math.sqrt(0.5 * (1.0 + pan))
                add_circular(arp, int((t0 + s * step) * SR), np.column_stack([n_s[:, 0] * gl, n_s[:, 1] * gr]) * (0.48 if sec == 2 else 0.38))

        # Soaring Lead Melody (Sections B & C)
        if sec >= 1:
            mel = mel_b if sec == 1 else mel_c
            base_i = ci * 8
            for e in range(8):
                mn = mel[base_i + e]
                if mn > 0:
                    # Sustain into following rest if next slot is 0
                    dur_e = 1.9 if (e < 7 and mel[base_i + e + 1] == 0) else 0.95
                    ln = synth_supersaw_note(m2f(mn), dur_e * beat * 0.5, 11.0, 11, 0.008, 0.07, vib_hz=5.6, vib_cents=14.0)
                    add_circular(lead, int((t0 + e * beat * 0.5) * SR), ln * 0.72)

    bass = apply_sidechain(fft_lowpass_stereo(bass, 1250.0, 1.8), kick_times, 0.55, 12.0)
    pads = apply_sidechain(stereo_plate_reverb(fft_lowpass_stereo(pads, 2400.0, 1.5), 0.50, 0.30, 3800.0), kick_times, 0.58, 10.0)
    arp = stereo_pingpong_delay(fft_lowpass_stereo(arp, 4800.0, 1.5), step * 3.0, 0.38, 0.28, 4200.0)
    lead = stereo_pingpong_delay(stereo_plate_reverb(fft_lowpass_stereo(lead, 6200.0, 1.4), 0.45, 0.22, 4800.0), step * 3.0, 0.34, 0.25, 4500.0)
    drums = stereo_plate_reverb(drums, 0.35, 0.12, 4000.0)

    mix = drums * 0.96 + bass * 0.86 + pads * 0.58 + arp * 0.54 + lead * 0.80
    master_and_export("bgm_stage1", mix, target_rms=0.23)


# =========================================================================
# TRACK 2: STAGE 02 LIMINAL DREAMCORE — "LEVEL 37 // RESONANCE" (116 BPM, 24 Bars, ~49.6s)
# =========================================================================
def build_bgm_stage2():
    bpm = 116.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    step = beat * 0.25
    bars = 24
    total_n = int(round(bars * bar * SR))

    drums = np.zeros((total_n, 2), dtype=np.float64)
    bass = np.zeros((total_n, 2), dtype=np.float64)
    ep = np.zeros((total_n, 2), dtype=np.float64)
    bells = np.zeros((total_n, 2), dtype=np.float64)
    eerie = np.zeros((total_n, 2), dtype=np.float64)

    kick = make_kick(132.0, 40.0, 0.32, 1.55)
    snare = make_snare(False, 235.0, 0.22, 0.95)
    ghost = make_snare(False, 290.0, 0.10, 0.65)
    hat_c = make_hat(False, 0.30)
    hat_o = make_hat(True, -0.30)
    crash = make_crash(1.9)

    # Haunting nostalgic Dreamcore / Control progression: Dm9 -> Bbmaj7 -> Gm9 -> A7b9 / Eb(tritone!)
    prog_roots = [38, 34, 31, 33, 38, 34, 39, 33] # D2, Bb1, G1, A1, D2, Bb1, Eb2(eerie!), A1
    prog_chords = [
        [50, 53, 57, 60, 64], # Dm9
        [46, 53, 57, 62, 65], # Bbmaj7
        [43, 50, 53, 57, 62], # Gm9
        [45, 52, 55, 58, 61], # A7b9 (Hiss tension!)
        [50, 53, 57, 60, 64], # Dm9
        [46, 53, 57, 62, 65], # Bbmaj7
        [51, 55, 58, 62, 65], # Ebmaj7 (Liminal shift!)
        [45, 51, 55, 58, 61], # A7alt
    ]
    # Syncopated Jungle/Breakbeat drum pattern (16 steps)
    kick_steps = [0, 3, 10]
    snare_steps = [4, 12]
    ghost_steps = [7, 9, 15]

    # Eerie analog tape-drift melody (Sections B & C)
    eerie_mel = [
        74, 0, 0, 77, 76, 0, 72, 0,   70, 0, 74, 0, 69, 0, 0, 0,
        67, 0, 70, 74, 77, 0, 76, 0,  73, 0, 70, 69, 67, 0, 0, 0,
        74, 0, 81, 0, 79, 77, 76, 0,  74, 0, 77, 81, 82, 0, 79, 0,
        75, 0, 74, 70, 67, 0, 70, 74, 73, 0, 76, 79, 81, 0, 0, 0,
    ]

    kick_times = []
    for b in range(bars):
        sec = b // 8 # 0=Poolrooms nostalgic, 1=Control Hiss tension, 2=Full liminal breakbeat
        ci = b % 8
        t0 = b * bar

        if b in (8, 16):
            add_circular(drums, int(t0 * SR), crash * 0.65)

        # Breakbeat drums
        for s in kick_steps:
            if sec == 0 and s == 3 and b % 2 == 0:
                continue
            kt = t0 + s * step
            add_circular(drums, int(kt * SR), kick * (0.86 if sec >= 1 else 0.72))
            kick_times.append(kt)
        for s in snare_steps:
            add_circular(drums, int((t0 + s * step) * SR), snare * (0.82 if sec >= 1 else 0.60))
        if sec >= 1:
            for s in ghost_steps:
                add_circular(drums, int((t0 + s * step) * SR), ghost * 0.36)
        for s in range(16):
            if s % 2 == 0 or sec == 2:
                add_circular(drums, int((t0 + s * step) * SR), (hat_o if s == 14 else hat_c) * (0.28 if s % 2 == 0 else 0.18))

        # Deep hypnotic sub-bass pulse
        r_note = prog_roots[ci]
        for s in [0, 3, 6, 10, 14]:
            dur_s = 2.6 if s in (0, 6) else 1.8
            add_circular(bass, int((t0 + s * step) * SR), synth_bass_note(m2f(r_note), step * dur_s, 1.35, 0.85, 5.5) * 0.82)

        # Warm VHS-wobbled Rhodes / Electric Piano chords
        for idx_n, mn in enumerate(prog_chords[ci]):
            pan = (idx_n - 2.0) * 0.28
            add_circular(ep, int((t0 + idx_n * 0.018) * SR), synth_bell_ep_note(m2f(mn), bar * 0.96, 1.15, 2.0, wobble_hz=1.8, pan=pan) * 0.34)

        # Glassy echoing Poolrooms water-chimes
        ch = prog_chords[ci]
        bell_slots = [0, 3, 6, 10, 12] if sec != 1 else [0, 5, 11]
        for k, s in enumerate(bell_slots):
            mn = ch[(k + b) % len(ch)] + 12
            pan = -0.65 if k % 2 == 0 else 0.65
            add_circular(bells, int((t0 + s * step) * SR), synth_bell_ep_note(m2f(mn), beat * 1.4, 2.6, 3.0, wobble_hz=2.6, pan=pan) * (0.38 if sec == 2 else 0.30))

        # Eerie analog lead + sinister Hiss low-brass drone (Sections B & C)
        if sec >= 1:
            base_i = ci * 8
            for e in range(8):
                mn = eerie_mel[base_i + e]
                if mn > 0:
                    dur_e = 2.4 if (e < 7 and eerie_mel[base_i + e + 1] == 0) else 1.1
                    ln = synth_supersaw_note(m2f(mn), dur_e * beat * 0.5, 15.0, 6, 0.03, 0.14, vib_hz=4.4, vib_cents=24.0)
                    add_circular(eerie, int((t0 + e * beat * 0.5) * SR), ln * (0.58 if sec == 2 else 0.50))
            if sec == 1 and ci in (3, 6, 7):
                # Sinister Control / Hiss tritone brass swell
                add_circular(eerie, int(t0 * SR), synth_choir_organ_chord([r_note + 12, r_note + 18, r_note + 24], bar * 0.98, 0.35) * 0.48)

    bass = apply_sidechain(fft_lowpass_stereo(bass, 680.0, 2.0), kick_times, 0.44, 10.0)
    ep = stereo_plate_reverb(fft_lowpass_stereo(ep, 2800.0, 1.4), 0.62, 0.38, 3400.0)
    bells = stereo_pingpong_delay(stereo_plate_reverb(bells, 0.66, 0.42, 4800.0), step * 3.0, 0.48, 0.38, 4200.0)
    eerie = stereo_pingpong_delay(fft_lowpass_stereo(eerie, 3600.0, 1.5), step * 5.0, 0.40, 0.32, 3200.0)

    mix = drums * 0.88 + bass * 0.90 + ep * 0.68 + bells * 0.56 + eerie * 0.66
    master_and_export("bgm_stage2", mix, target_rms=0.20)


# =========================================================================
# TRACK 3: STAGE 03 ORBITAL ZERO-G — "ORBITAL IRON-SHIFT" (142 BPM, 24 Bars, ~40.6s)
# =========================================================================
def build_bgm_stage3():
    bpm = 142.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    step = beat * 0.25
    bars = 24
    total_n = int(round(bars * bar * SR))

    drums = np.zeros((total_n, 2), dtype=np.float64)
    bass = np.zeros((total_n, 2), dtype=np.float64)
    pads = np.zeros((total_n, 2), dtype=np.float64)
    arp = np.zeros((total_n, 2), dtype=np.float64)
    lead = np.zeros((total_n, 2), dtype=np.float64)

    kick = make_kick(185.0, 48.0, 0.24, 1.75)
    snare = make_snare(False, 225.0, 0.22, 1.25)
    hat_c = make_hat(False, 0.28)
    hat_o = make_hat(True, -0.28)
    crash = make_crash(1.6)
    toms = [make_tom(240, 110, 0.18, -0.5), make_tom(180, 82, 0.18, 0.5)]

    # Heroic Cosmic Cm -> Ab -> Eb -> Bb -> Fm -> Gm -> Ab -> G7 (Armored Core x Mario Galaxy!)
    prog_roots = [36, 32, 39, 34, 41, 43, 32, 31] # C2, Ab1, Eb2, Bb1, F2, G2, Ab1, G1
    prog_chords = [
        [60, 63, 67, 72], # Cm
        [56, 60, 63, 68], # Ab
        [58, 63, 67, 70], # Eb
        [58, 62, 65, 70], # Bb
        [53, 56, 60, 65], # Fm
        [55, 58, 62, 67], # Gm
        [56, 60, 63, 68], # Ab
        [55, 59, 62, 67], # G7
    ]

    # Uplifting heroic Mecha / Space Ace fanfare melody!
    hero_mel = [
        72, 0, 75, 79, 84, 0, 82, 79,   80, 0, 79, 75, 72, 0, 75, 0,
        79, 0, 82, 87, 86, 0, 82, 79,   82, 0, 86, 82, 77, 0, 74, 77,
        80, 0, 84, 82, 80, 0, 79, 77,   79, 0, 82, 86, 84, 0, 82, 79,
        80, 0, 84, 87, 86, 0, 84, 80,   79, 0, 83, 86, 91, 0, 86, 83,
    ]
    hyper_mel = [
        84, 82, 79, 75, 84, 0, 87, 86,  84, 0, 80, 79, 80, 84, 87, 0,
        87, 86, 82, 79, 87, 0, 91, 89,  86, 0, 82, 77, 82, 86, 89, 0,
        89, 87, 84, 80, 89, 0, 92, 89,  86, 0, 82, 79, 82, 86, 91, 0,
        92, 0, 91, 87, 84, 80, 84, 87,  91, 0, 86, 83, 91, 95, 96, 0,
    ]

    kick_times = []
    for b in range(bars):
        sec = b // 8
        ci = b % 8
        t0 = b * bar

        if b in (0, 8, 16):
            add_circular(drums, int(t0 * SR), crash * 0.78)

        # High-energy Liquid DnB / Trance-Breakbeat pattern!
        dnb_kicks = [0, 6, 10] if sec != 2 else [0, 4, 8, 12, 14]
        dnb_snares = [4, 12]
        for s in dnb_kicks:
            kt = t0 + s * step
            add_circular(drums, int(kt * SR), kick * 0.88)
            kick_times.append(kt)
        for s in dnb_snares:
            add_circular(drums, int((t0 + s * step) * SR), snare * 0.85)
        for s in range(16):
            add_circular(drums, int((t0 + s * step) * SR), (hat_o if s in (2, 10) else hat_c) * (0.34 if s % 2 == 0 else 0.22))
        if ci == 7:
            for k, step_i in enumerate([11, 12, 13, 14, 15]):
                add_circular(drums, int((t0 + step_i * step) * SR), toms[k % 2] * 0.65)

        # Galloping 16th-note hyper-trance rolling bass
        root = prog_roots[ci]
        for s in range(16):
            off = 12 if (s % 4 == 3 or s % 4 == 2) else 0
            if s % 4 == 0 and sec < 2:
                continue # classic trance off-beat gallop leaving room for kick punch!
            add_circular(bass, int((t0 + s * step) * SR), synth_bass_note(m2f(root + off), step * 0.92, 1.55, 0.58, 12.0) * 0.82)

        # Vast shimmering cosmic supersaw pads
        for mn in prog_chords[ci]:
            add_circular(pads, int(t0 * SR), synth_supersaw_note(m2f(mn), bar * 1.0, 15.0, 8, 0.08, 0.14) * 0.30)

        # Sparkling 16th-note celestial space-harp arpeggio
        ch = prog_chords[ci]
        arp_seq = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[3] + 12, ch[2] + 12, ch[1] + 12, ch[3] + 12, ch[0] + 24]
        for s in range(16):
            mn = arp_seq[s % len(arp_seq)]
            pan = math.cos(s * 0.78) * 0.72
            add_circular(arp, int((t0 + s * step) * SR), synth_bell_ep_note(m2f(mn), step * 1.6, 1.8, 2.0, 0.0, pan) * (0.42 if sec == 0 else 0.34))

        # Heroic Mecha Brass / Supersaw Fanfare (Sections B & C)
        if sec >= 1:
            mel = hero_mel if sec == 1 else hyper_mel
            base_i = ci * 8
            for e in range(8):
                mn = mel[base_i + e]
                if mn > 0:
                    dur_e = 1.95 if (e < 7 and mel[base_i + e + 1] == 0) else 0.95
                    ln = synth_supersaw_note(m2f(mn), dur_e * beat * 0.5, 10.0, 11, 0.01, 0.07, vib_hz=6.0, vib_cents=12.0)
                    add_circular(lead, int((t0 + e * beat * 0.5) * SR), ln * 0.76)

    bass = apply_sidechain(fft_lowpass_stereo(bass, 1450.0, 1.8), kick_times, 0.52, 13.0)
    pads = apply_sidechain(stereo_plate_reverb(fft_lowpass_stereo(pads, 3400.0, 1.4), 0.58, 0.34, 4800.0), kick_times, 0.55, 11.0)
    arp = stereo_pingpong_delay(arp, step * 3.0, 0.42, 0.34, 5400.0)
    lead = stereo_pingpong_delay(stereo_plate_reverb(lead, 0.48, 0.24, 5200.0), step * 3.0, 0.32, 0.24, 4800.0)

    mix = drums * 0.94 + bass * 0.84 + pads * 0.62 + arp * 0.58 + lead * 0.82
    master_and_export("bgm_stage3", mix, target_rms=0.23)


# =========================================================================
# TRACK 4: STAGE 04 CARCOSA ECLIPSE BOSS — "SOVEREIGN OF THE BLACK SUN" (152 BPM, 24 Bars, ~37.9s)
# =========================================================================
def build_bgm_stage4():
    bpm = 152.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    step = beat * 0.25
    bars = 24
    total_n = int(round(bars * bar * SR))

    drums = np.zeros((total_n, 2), dtype=np.float64)
    bass = np.zeros((total_n, 2), dtype=np.float64)
    choir = np.zeros((total_n, 2), dtype=np.float64)
    harp = np.zeros((total_n, 2), dtype=np.float64)
    lead = np.zeros((total_n, 2), dtype=np.float64)

    kick = make_kick(195.0, 42.0, 0.24, 2.2)
    snare = make_snare(True, 185.0, 0.24, 1.35)
    hat_c = make_hat(False, 0.25)
    hat_o = make_hat(True, -0.25)
    crash = make_crash(1.75)
    war_tom = make_tom(150.0, 48.0, 0.32, 0.0)

    # Dark Phrygian Dominant / Harmonic Minor Boss Progression (Dm -> Eb -> C -> A7 -> Dm -> Bb -> Gm -> A7)
    prog_roots = [38, 39, 36, 33, 38, 34, 31, 33] # D2, Eb2, C2, A1, D2, Bb1, G1, A1
    prog_chords = [
        [50, 53, 57, 62], # Dm
        [51, 55, 58, 63], # Eb (Phrygian doom!)
        [48, 52, 55, 60], # C
        [45, 49, 52, 57], # A (Major V!)
        [50, 53, 57, 62], # Dm
        [46, 50, 53, 58], # Bb
        [43, 46, 50, 55], # Gm
        [45, 49, 55, 57], # A7
    ]

    # Operatic Tragic Boss Melody (ULTRAKILL x Dark Souls x NieR!)
    boss_mel_b = [
        74, 0, 75, 74, 77, 0, 76, 74,   75, 0, 79, 77, 75, 0, 74, 70,
        72, 0, 75, 74, 72, 0, 70, 69,   73, 0, 76, 79, 81, 0, 79, 76,
        74, 0, 81, 82, 81, 0, 77, 74,   70, 0, 74, 77, 81, 0, 77, 74,
        79, 0, 77, 75, 74, 0, 70, 67,   69, 0, 73, 76, 81, 0, 85, 81,
    ]
    boss_mel_c = [
        86, 0, 87, 86, 89, 87, 86, 81,  87, 0, 91, 89, 87, 0, 86, 82,
        84, 0, 87, 86, 84, 82, 81, 79,  85, 0, 88, 91, 93, 0, 88, 85,
        86, 0, 89, 93, 94, 0, 93, 89,   86, 0, 82, 77, 82, 86, 89, 0,
        91, 0, 89, 87, 86, 82, 79, 82,  85, 0, 88, 91, 93, 97, 98, 0,
    ]

    kick_times = []
    for b in range(bars):
        sec = b // 8
        ci = b % 8
        t0 = b * bar

        if b in (0, 8, 16) or (sec == 2 and ci in (0, 4)):
            add_circular(drums, int(t0 * SR), crash * 0.85)

        # Relentless Double-Kick Industrial Metal / Boss War Drums!
        k_pat = [0, 2, 4, 6, 8, 10, 12, 14] if sec == 2 else [0, 2, 6, 8, 10, 14]
        for s in k_pat:
            kt = t0 + s * step
            add_circular(drums, int(kt * SR), kick * 0.90)
            if s % 4 == 0:
                kick_times.append(kt)
        for s in [4, 12]:
            add_circular(drums, int((t0 + s * step) * SR), snare * 0.92)
        if ci in (3, 7):
            for s in [12, 13, 14, 15]:
                add_circular(drums, int((t0 + s * step) * SR), war_tom * 0.72)
        for s in range(16):
            add_circular(drums, int((t0 + s * step) * SR), (hat_o if s % 4 == 2 else hat_c) * 0.30)

        # Screaming distorted industrial 16th-note boss bass
        root = prog_roots[ci]
        for s in range(16):
            off = 12 if (s % 4 == 2) else (1 if (s == 15 and ci == 0) else 0)
            add_circular(bass, int((t0 + s * step) * SR), synth_bass_note(m2f(root + off), step * 0.96, 2.35, 0.58, 10.0) * 0.88)

        # Cathedral Dark Choir + Pipe Organ chords!
        add_circular(choir, int(t0 * SR), synth_choir_organ_chord(prog_chords[ci], bar * 1.0, 0.42) * (0.78 if sec == 0 else 0.88))

        # Frantic Baroque Harpsichord / Bell Arpeggio (16th notes!)
        ch = prog_chords[ci]
        harp_seq = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[3] + 12, ch[2] + 12, ch[1] + 12, ch[3] + 12, ch[2] + 12]
        for s in range(16):
            mn = harp_seq[s % len(harp_seq)]
            pan = -0.68 if s % 2 == 0 else 0.68
            add_circular(harp, int((t0 + s * step) * SR), synth_bell_ep_note(m2f(mn), step * 1.1, 3.2, 3.0, 0.0, pan) * (0.44 if sec >= 1 else 0.34))

        # Dual-Octave Operatic Boss Lead Solo (Sections B & C)
        if sec >= 1:
            mel = boss_mel_b if sec == 1 else boss_mel_c
            base_i = ci * 8
            for e in range(8):
                mn = mel[base_i + e]
                if mn > 0:
                    dur_e = 1.95 if (e < 7 and mel[base_i + e + 1] == 0) else 0.95
                    ln_hi = synth_supersaw_note(m2f(mn), dur_e * beat * 0.5, 12.0, 12, 0.008, 0.06, vib_hz=6.2, vib_cents=16.0)
                    ln_lo = synth_supersaw_note(m2f(mn - 12), dur_e * beat * 0.5, 8.0, 9, 0.01, 0.06)
                    add_circular(lead, int((t0 + e * beat * 0.5) * SR), (ln_hi * 0.68 + ln_lo * 0.36))

    bass = apply_sidechain(fft_lowpass_stereo(bass, 1550.0, 1.8), kick_times, 0.45, 13.0)
    choir = apply_sidechain(stereo_plate_reverb(fft_lowpass_stereo(choir, 3800.0, 1.4), 0.64, 0.40, 4200.0), kick_times, 0.42, 10.0)
    harp = stereo_pingpong_delay(harp, step * 3.0, 0.35, 0.25, 5600.0)
    lead = stereo_pingpong_delay(stereo_plate_reverb(lead, 0.50, 0.26, 5200.0), step * 3.0, 0.30, 0.24, 4800.0)

    mix = drums * 0.96 + bass * 0.88 + choir * 0.78 + harp * 0.52 + lead * 0.80
    master_and_export("bgm_stage4", mix, target_rms=0.24)


if __name__ == "__main__":
    build_bgm_title()
    build_bgm_stage1()
    build_bgm_stage2()
    build_bgm_stage3()
    build_bgm_stage4()
    print("ALL 5 OST TRACKS GENERATED SUCCESSFULLY!")
