# /// script
# dependencies = ["numpy", "scipy"]
# ///
# Synthesizes ALL sound effects + 3 music loops for Not A Fake Game from oscillators and noise (100% original).
# usage: uv run tools/make_audio.py   -> project/audio/*.wav, *.ogg
import numpy as np, wave, os, subprocess
from scipy.signal import lfilter, butter
R = 32000
OUT = '/workspace/not-a-fake-game/project/audio'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(42)
def T(d): return np.arange(int(d * R)) / R
def env(t, a=0.004, d=0.2): return np.minimum(1, t / max(a, 1e-5)) * np.exp(-np.maximum(0, t - a) / d)
def lowp(x, fc, order=2): b, a = butter(order, min(fc / (R / 2), 0.99)); return lfilter(b, a, x)
def highp(x, fc, order=2): b, a = butter(order, fc / (R / 2), 'high'); return lfilter(b, a, x)
def sweep(f0, f1, d, curve=1.0):
    t = T(d); f = f0 + (f1 - f0) * (t / d) ** curve
    return t, np.sin(2 * np.pi * np.cumsum(f) / R)
def bell(f, t, dec=0.4): return (np.sin(2*np.pi*f*t) + 0.4*np.sin(2*np.pi*2.0*f*t)*np.exp(-t*5) + 0.2*np.sin(2*np.pi*3.01*f*t)*np.exp(-t*9)) * env(t, 0.002, dec)
def mix(n, parts):
    x = np.zeros(n)
    for off, s in parts:
        o = int(off * R); m = min(len(s), n - o)
        if m > 0: x[o:o+m] += s[:m]
    return x
def norm(x, g):
    m = np.max(np.abs(x)) or 1; x = x / m * g
    f = min(len(x), int(0.006 * R)); x[-f:] *= np.linspace(1, 0, f); return x
def save(name, x, g=0.8):
    x = norm(np.asarray(x, float), g)
    with wave.open(f'{OUT}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32000).astype('<i2').tobytes())
noise = lambda d: rng.standard_normal(int(d * R))

# --- SFX ---------------------------------------------------------------
for i, (f0, f1) in enumerate(((1500, 520), (1700, 600), (1350, 480))):
    t, s = sweep(f0, f1, 0.075, 0.5)
    click = highp(noise(0.075), 3000) * env(t, 0.0005, 0.006) * 0.3
    save(f'shoot{i}', s * env(t, 0.001, 0.03) + click, 0.5)
t = T(0.06); save('hit', highp(noise(0.06), 1800) * env(t, 0.0005, 0.012) + 0.6 * np.sin(2*np.pi*900*t) * env(t, 0.001, 0.015), 0.45)
t, s = sweep(380, 1100, 0.13, 0.7); save('pop', s * env(t, 0.002, 0.05) + 0.2 * lowp(noise(0.13), 2500) * env(t, 0.001, 0.02), 0.6)
t, s = sweep(420, 160, 0.16, 0.8); save('lose_troop', lowp(s * env(t, 0.002, 0.06), 1500), 0.55)
x = mix(int(0.6 * R), [(k * 0.055, bell(f, T(0.4), 0.18)) for k, f in enumerate((784, 988, 1175, 1568))]); save('gate_good', x, 0.7)
t = T(0.5); f = 330 - 160 * t / 0.5 + 18 * np.sin(2*np.pi*9*t); s = np.sign(np.sin(2*np.pi*np.cumsum(f)/R))
save('gate_bad', lowp(s, 1400) * env(t, 0.01, 0.2), 0.5)
t, s = sweep(300, 1600, 0.35, 1.6); x = s * env(t, 0.02, 0.25) + mix(len(t), [(0.25, bell(2093, T(0.3), 0.15))]); save('gate_power', x, 0.6)
t = T(0.08); save('gate_tick', bell(1320, t, 0.03), 0.4)
def boom(d, cut, thump_f, g):
    t = T(d); n = lowp(noise(d), cut) * env(t, 0.002, d * 0.28)
    _, th = sweep(thump_f, 40, d, 0.4); th *= env(t, 0.002, d * 0.2)
    crackle = highp(noise(d), 4000) * env(t, 0.001, 0.03) * 0.4
    return n + 1.4 * th + crackle
save('explode', boom(0.6, 1800, 160, 1), 0.8)
save('explode_big', boom(1.6, 1200, 120, 1) + mix(int(1.6*R), [(0.12, boom(0.9, 900, 90, 1) * 0.7)]), 0.9)
t = T(0.35); save('coin', mix(len(t), [(0, bell(1976, t, 0.07)), (0.055, bell(2637, t, 0.14))]), 0.45)
t = T(1.2); f = 70 + 25 * np.sin(2*np.pi*6*t) + 40 * env(t, 0.2, 0.5); ph = 2*np.pi*np.cumsum(f)/R
saw = 2 * ((ph / (2*np.pi)) % 1) - 1; growl = lowp(saw + 0.5 * np.sign(np.sin(ph * 1.5)), 900) * env(t, 0.08, 0.6)
save('boss_roar', np.round(growl * 10) / 10 + 0.3 * lowp(noise(1.2), 500) * env(t, 0.05, 0.4), 0.8)
t, s = sweep(110, 35, 0.35, 0.5); save('stomp', s * env(t, 0.002, 0.12) + 0.4 * lowp(noise(0.35), 400) * env(t, 0.002, 0.08), 0.8)
t = T(0.05); save('click', bell(1600, t, 0.012) * 0.8 + highp(noise(0.05), 5000) * env(t, 0.0005, 0.004) * 0.3, 0.4)
x = mix(int(0.7 * R), [(k * 0.07, bell(f, T(0.5), 0.2)) for k, f in enumerate((523, 659, 784, 1047, 1319))]); save('upgrade', x, 0.6)
t = T(0.7); save('star', bell(1568, t, 0.35) + 0.5 * bell(2349, t, 0.2), 0.6)
seq = [(523.25, 0), (659.25, .11), (783.99, .22), (1046.5, .33), (783.99, .55), (1046.5, .66), (1318.5, .8)]
x = mix(int(2.4 * R), [(st, bell(f, T(1.4), 1.0 if i == 6 else 0.22) + 0.35 * np.sin(2*np.pi*f/2*T(1.4)) * env(T(1.4), 0.01, 0.3)) for i, (f, st) in enumerate(seq)])
save('win', x, 0.8)
parts = []
for k, f in enumerate((392, 370, 349, 294)):
    d = 0.8 if k == 3 else 0.3; t = T(d)
    s = np.sign(np.sin(2*np.pi*f*t + (0.8*np.sin(2*np.pi*6*t) if k == 3 else 0)))
    parts.append((k * 0.3, lowp(s, 1000) * env(t, 0.01, d * 0.5)))
save('lose', mix(int(1.8 * R), parts), 0.6)
t, s = sweep(200, 900, 0.25, 0.6); save('whoosh', lowp(noise(0.25), 2500) * env(t, 0.08, 0.1) * 0.6 + 0.2 * s * env(t, 0.05, 0.08), 0.5)

# --- MUSIC -------------------------------------------------------------
NOTE = lambda m: 440.0 * 2 ** ((m - 69) / 12)
def osc_pulse(f, t, duty=0.25): return np.where(((f * t) % 1.0) < duty, 1.0, -1.0)
def osc_tri(f, t): return 2 * np.abs(2 * ((f * t) % 1.0) - 1) - 1
def kick(): t = T(0.25); _, s = sweep(150, 45, 0.25, 0.3); return s * env(t, 0.001, 0.09)
def snare(): t = T(0.2); return highp(noise(0.2), 1200) * env(t, 0.001, 0.05) * 0.6 + np.sin(2*np.pi*190*t) * env(t, 0.001, 0.03) * 0.5
def hat(o=False): t = T(0.12 if o else 0.04); return highp(noise(len(t) / R), 7000) * env(t, 0.0005, 0.04 if o else 0.012) * 0.35

def song(name, bpm, prog, scale, bars_melody_seed, minor=False, swing=0.0, lead_duty=0.25, drums=True, gain=0.65, energy=1.0):
    beat = 60 / bpm; bar = beat * 4; nb = len(prog); n = int(nb * bar * R)
    x = np.zeros(n); lead = np.zeros(n); bass = np.zeros(n); pad = np.zeros(n); dr = np.zeros(n)
    r = np.random.default_rng(bars_melody_seed)
    # melody motif (2 bars) reused with variation -> catchy
    rhythm_bank = [[1, 0, 1, 1, 0, 1, 1, 0], [1, 1, 0, 1, 1, 0, 1, 1], [1, 0, 0, 1, 1, 1, 0, 1], [1, 0, 1, 0, 1, 1, 1, 0]]
    motif = [(rhythm_bank[r.integers(4)], r.integers(-2, 3, 8)) for _ in range(2)]
    for b, (root, chord) in enumerate(prog):
        t0 = b * bar
        # pad: soft detuned saw chord, lowpassed later
        tt = T(bar)
        for iv in chord:
            f = NOTE(root + iv + 48)
            for det in (-0.004, 0.004):
                ph = f * (1 + det) * tt
                pad[int(t0 * R):int(t0 * R) + len(tt)] += (2 * (ph % 1) - 1) * 0.12 * (np.minimum(1, tt / 0.05) * np.exp(-tt / (bar * 0.8)))
        # bass: root/fifth eighths
        for k in range(8):
            m = root + 36 + (7 if k in (3, 7) else 0) + (12 if k == 5 else 0)
            tt = T(beat / 2 * 0.95); s = osc_tri(NOTE(m), tt) * env(tt, 0.004, 0.12)
            o = int((t0 + k * beat / 2) * R); bass[o:o + len(s)] += s * 0.55
        # lead: motif on chord tones / scale
        rh, steps = motif[b % 2]
        var = (b // 2) % 4
        for k in range(8):
            if not rh[k] or (var == 3 and k > 5): continue
            tones = [root + iv for iv in chord]
            base = tones[(k + var) % len(tones)] + 72
            m = base + (scale[(int(steps[k]) + var) % len(scale)] if k % 3 == 2 else 0)
            dur = beat / 2 * (1.6 if k == 7 or not rh[(k + 1) % 8] else 0.85)
            tt = T(dur); s = osc_pulse(NOTE(m), tt, lead_duty) * env(tt, 0.006, dur * 0.6) * (1 + 0.1 * np.sin(2*np.pi*5*tt))
            o = int((t0 + k * beat / 2 + (swing * beat / 2 if k % 2 else 0)) * R); lead[o:o + len(s)] += s * 0.22
        if drums:
            for k in range(4):
                bt = t0 + k * beat
                for s, when in ((kick(), bt) if k in (0, 2) or (energy > 1 and k == 3) else (None, 0),
                                (snare(), bt) if k in (1, 3) else (None, 0)):
                    if s is None: continue
                    o = int(when * R); dr[o:o + len(s)] += s[:max(0, min(len(s), n - o))]
                for h in range(2):
                    s = hat(h == 1 and k == 3); o = int((bt + h * beat / 2) * R); dr[o:o + len(s)] += s[:max(0, min(len(s), n - o))]
    x = lowp(lead, 3800) + lowp(bass, 900) + lowp(pad, 1600) * 0.8 + dr * 0.8
    # simple echo on lead for space
    d = int(beat * 0.75 * R); echo = np.zeros(n); echo[d:] = lowp(lead, 2500)[:-d] * 0.25; x += echo
    x = norm(x, gain)
    tmp = f'{OUT}/{name}.wav'
    with wave.open(tmp, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{name}.ogg'], check=True)
    os.remove(tmp)

MAJ, MIN, SUS = [0, 4, 7], [0, 3, 7], [0, 5, 7]
song('music_menu', 96, [(0, MAJ), (9 - 12, MIN), (5 - 12, MAJ), (7 - 12, MAJ)] * 2, [0, 2, 4, 7, 9], 11, swing=0.15, lead_duty=0.5, gain=0.55)
song('music_run', 128, [(0, MAJ), (7 - 12, MAJ), (9 - 12, MIN), (5 - 12, MAJ), (0, MAJ), (7 - 12, MAJ), (5 - 12, MAJ), (7 - 12, SUS)] * 2, [0, 2, 4, 7, 9], 5, gain=0.6)
song('music_boss', 140, [(9 - 12, MIN), (5 - 12, MAJ), (7 - 12, MAJ), (4 - 12, MAJ)] * 2, [0, 3, 5, 7, 10], 23, lead_duty=0.125, energy=2, gain=0.62)
print("audio ok", sorted(os.listdir(OUT)))
