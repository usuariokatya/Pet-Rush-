#!/usr/bin/env python3
"""
musica_generos.py - Seis canciones navideñas ORIGINALES de generos distintos para Pet Rush!

Se sintetizan por completo con numpy/scipy (sin muestras ni material de terceros). Las melodias se generan
con una semilla fija a partir de acordes y escalas (recorridos por grados con motivos que se repiten), no copian
ningun villancico ni cancion conocida. Las progresiones de acordes son patrones muy comunes (no tienen autor).

  trineo_veloz       pop festivo      124 BPM  Sol mayor   bombo a negras, palmas, acordes sintetizados
  fiesta_de_duendes  jazz / swing     132 BPM  Fa mayor    swing, contrabajo caminando, piano electrico, vibrafono
  noche_de_nieve     lo-fi nevado      72 BPM  Do mayor    Rhodes con vaiven, bateria suelta, crujido de vinilo
  aurora_neon        synthwave        108 BPM  La menor    arpegio de sierra, bajo pulsante, caja con eco
  gran_noche         orquestal epico   84 BPM  Re menor    cuerdas, metales, timbales, coro, crescendo
  villancico_suave   acustico (3/4)    96 BPM  Sol mayor   guitarra con arpegio, shaker, glockenspiel

Uso desde generar_musica.py (no se ejecuta solo).
"""

import numpy as np
from scipy import signal

SR = 44100


def hz(m):
    return 440.0 * 2 ** ((np.asarray(m, dtype=float) - 69) / 12)


# ----------------------------------------------------------------------------------------------------------
# Mezclador estereo con envio a reverb
# ----------------------------------------------------------------------------------------------------------
class Mix:
    def __init__(self, seconds, tail=3.0):
        self.n = int(seconds * SR)
        self.total = self.n + int(tail * SR)
        self.dry = np.zeros((self.total, 2))
        self.wet = np.zeros((self.total, 2))

    def add(self, t, sig, pan=0.0, gain=1.0, send=0.0):
        i = int(t * SR)
        if i >= self.total or i < 0:
            return
        n = min(len(sig), self.total - i)
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        s = sig[:n] * gain
        self.dry[i : i + n, 0] += s * left
        self.dry[i : i + n, 1] += s * right
        if send > 0:
            self.wet[i : i + n, 0] += s * left * send
            self.wet[i : i + n, 1] += s * right * send

    def render(self, rng, reverb_seconds=1.6, reverb_mix=1.0, rms=0.11, lowpass_hz=None):
        ir_n = int(reverb_seconds * SR)
        t = np.arange(ir_n) / SR
        ir = np.stack([rng.standard_normal(ir_n), rng.standard_normal(ir_n)], axis=1) * np.exp(-t * 3.6 / reverb_seconds * 1.6)[:, None]
        ir *= 0.045
        wet = np.stack([signal.oaconvolve(self.wet[:, c], ir[:, c])[: self.total] for c in range(2)], axis=1)
        buf = self.dry + wet * reverb_mix
        # Bucle sin cortes: la cola se suma al principio.
        tail_n = self.total - self.n
        buf[:tail_n] += buf[self.n :]
        out = buf[: self.n]
        if lowpass_hz:
            sos = signal.butter(2, lowpass_hz / (SR / 2), output="sos")
            out = signal.sosfilt(sos, out, axis=0)
        out = np.tanh(out * 0.9)
        out *= rms / max(np.sqrt(np.mean(out**2)), 1e-9)
        out = np.tanh(out)
        peak = np.max(np.abs(out))
        if peak > 0.92:
            out *= 0.92 / peak
        fade = int(0.01 * SR)
        out[:fade] *= np.linspace(0, 1, fade)[:, None]
        out[-fade:] *= np.linspace(1, 0, fade)[:, None]
        return out


# ----------------------------------------------------------------------------------------------------------
# Instrumentos (todos devuelven una senal mono)
# ----------------------------------------------------------------------------------------------------------
def tvec(dur):
    return np.arange(int(dur * SR)) / SR


def lp(sig, cutoff):
    a = 1 - np.exp(-2 * np.pi * min(cutoff, SR / 2.2) / SR)
    return signal.lfilter([a], [1, -(1 - a)], sig)


def hp(sig, cutoff):
    return sig - lp(sig, cutoff)


def adsr(n, a=0.005, d=0.1, s=0.7, r=0.1):
    e = np.ones(n)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    if na:
        e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na)
    if nd > 0:
        e[na : na + nd] = np.linspace(1, s, nd)
        e[na + nd :] = s
    nr = min(nr, n)
    if nr:
        e[n - nr :] *= np.linspace(1, 0, nr)
    return e


def saw(freq, dur, detune=(0.0,), cutoff=3000.0):
    t = tvec(dur)
    out = np.zeros(len(t))
    for d in detune:
        ph = np.cumsum(np.full(len(t), freq * 2 ** (d / 1200))) / SR
        out += 2 * (ph % 1.0) - 1
    return lp(out / len(detune), cutoff)


def square(freq, dur, cutoff=2500.0, duty=0.5):
    ph = (np.cumsum(np.full(int(dur * SR), freq)) / SR) % 1.0
    return lp(np.where(ph < duty, 1.0, -1.0), cutoff)


def bell(freq, dur, amp=0.3):
    t = tvec(dur + 0.6)
    env = np.exp(-t * 3.2)
    mod = 1.4 * np.exp(-t * 5.0) * np.sin(2 * np.pi * freq * 3.5 * t)
    sig = np.sin(2 * np.pi * freq * t + mod) * env + 0.25 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 6)
    k = int(0.004 * SR)
    sig[:k] *= np.linspace(0, 1, k)
    return sig * amp


def vibes(freq, dur, amp=0.3, rate=5.5):
    """Vibrafono: seno con parcial 4x y vaiven suave."""
    t = tvec(dur + 0.8)
    env = np.exp(-t * 2.4)
    trem = 1 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t))
    sig = (np.sin(2 * np.pi * freq * t) + 0.2 * np.sin(2 * np.pi * freq * 4.0 * t) * np.exp(-t * 7)) * env * trem
    k = int(0.003 * SR)
    sig[:k] *= np.linspace(0, 1, k)
    return sig * amp


def glock(freq, dur, amp=0.3):
    t = tvec(dur + 0.5)
    sig = np.sin(2 * np.pi * freq * t) * np.exp(-t * 7) + 0.35 * np.sin(2 * np.pi * freq * 2.76 * t) * np.exp(-t * 14)
    k = int(0.002 * SR)
    sig[:k] *= np.linspace(0, 1, k)
    return sig * amp


def epiano(freq, dur, amp=0.2, drift=0.0):
    """Piano electrico tipo Rhodes: FM suave con caida y un poco de vaiven."""
    t = tvec(dur + 0.4)
    env = np.exp(-t * 1.9) * np.minimum(1, t / 0.004)
    mod = 0.9 * np.exp(-t * 4.0) * np.sin(2 * np.pi * freq * 1.0 * t)
    sig = np.sin(2 * np.pi * freq * (1 + drift) * t + mod) * env
    sig += 0.25 * np.sin(2 * np.pi * freq * 2 * t + 0.4 * mod) * np.exp(-t * 4.5)
    trem = 1 - 0.18 * (0.5 + 0.5 * np.sin(2 * np.pi * 4.2 * t))
    return sig * trem * amp


def pluck(freq, dur, amp=0.3, bright=1.0):
    """Cuerda pulsada (guitarra): armonicos con caida mas rapida cuanto mas agudos."""
    t = tvec(dur + 0.3)
    sig = np.zeros(len(t))
    for h in range(1, 14):
        if freq * h > 9000:
            break
        sig += (1.0 / h**1.1) * np.sin(2 * np.pi * freq * h * t * (1 + 0.0004 * h * h)) * np.exp(-t * (1.6 + 1.4 * h * bright))
    k = int(0.002 * SR)
    sig[:k] *= np.linspace(0, 1, k)
    return sig * amp


def upright(freq, dur, amp=0.35):
    t = tvec(dur)
    env = np.exp(-t * 3.0) * np.minimum(1, t / 0.006)
    sig = np.sin(2 * np.pi * freq * t) + 0.55 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 5) + 0.2 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 8)
    return sig * env * amp


def synth_bass(freq, dur, amp=0.3, cutoff=700.0):
    s = saw(freq, dur, (-6, 6), cutoff) + 0.6 * np.sin(2 * np.pi * freq * tvec(dur))
    return s * adsr(len(s), 0.004, 0.08, 0.7, 0.04) * amp


def strings(freq, dur, amp=0.18, attack=0.45, release=0.6):
    s = saw(freq, dur, (-9, -3, 4, 10), 2200.0)
    return s * adsr(len(s), attack, 0.2, 0.9, release) * amp


def brass(freq, dur, amp=0.2):
    n = int(dur * SR)
    s = saw(freq, dur, (-4, 4), 1500.0)
    swell = lp(s, 700) * 0.4 + s * np.linspace(0.3, 1, n) * 0.6
    return swell * adsr(n, 0.05, 0.15, 0.8, 0.12) * amp


def choir(freq, dur, amp=0.12):
    t = tvec(dur)
    sig = np.zeros(len(t))
    for formant, g in ((650, 1.0), (1080, 0.5), (2650, 0.2)):
        for h in range(1, 12):
            f = freq * h
            if f > 4000:
                break
            sig += g * np.exp(-((f - formant) / 380.0) ** 2) * np.sin(2 * np.pi * f * t + h)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.0 * t)
    sig = sig * vib
    sig /= max(np.max(np.abs(sig)), 1e-9)
    return sig * adsr(len(t), 0.6, 0.2, 0.9, 0.7) * amp


# Percusion
def kick(amp=0.6, f0=140, f1=48, decay=14):
    t = tvec(0.28)
    f = f1 + (f0 - f1) * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay) * amp


def snare(rng, amp=0.35, tone=190, noise=1.0):
    t = tvec(0.22)
    n = hp(rng.standard_normal(len(t)), 1500) * np.exp(-t * 22) * noise
    return (n + np.sin(2 * np.pi * tone * t) * np.exp(-t * 28) * 0.6) * amp


def clap(rng, amp=0.3):
    t = tvec(0.2)
    n = hp(rng.standard_normal(len(t)), 1200)
    e = np.exp(-t * 26) + 0.7 * np.exp(-np.maximum(t - 0.012, 0) * 60) * (t > 0.012) + 0.6 * np.exp(-np.maximum(t - 0.024, 0) * 60) * (t > 0.024)
    return n * e * amp * 0.6


def hat(rng, amp=0.12, dur=0.05, decay=60):
    t = tvec(dur)
    return hp(rng.standard_normal(len(t)), 7000) * np.exp(-t * decay) * amp


def ride(rng, amp=0.08):
    t = tvec(0.5)
    n = hp(rng.standard_normal(len(t)), 5000) * np.exp(-t * 9)
    ping = np.sin(2 * np.pi * 3200 * t) * np.exp(-t * 18) * 0.3
    return (n + ping) * amp


def brush(rng, amp=0.07, dur=0.12):
    t = tvec(dur)
    n = hp(rng.standard_normal(len(t)), 3000)
    return n * np.minimum(1, t / 0.02) * np.exp(-t * 14) * amp


def timp(freq, amp=0.7, dur=1.2):
    t = tvec(dur)
    f = freq * (1 + 0.25 * np.exp(-t * 18))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2)
    return body * amp


def jingle(rng, amp=0.05):
    n = int(0.09 * SR)
    noise = np.diff(rng.standard_normal(n), prepend=0)
    return noise * np.exp(-np.arange(n) / SR * 55) * amp


def shaker(rng, amp=0.06):
    t = tvec(0.09)
    return hp(rng.standard_normal(len(t)), 5500) * np.minimum(1, t / 0.015) * np.exp(-t * 40) * amp


# ----------------------------------------------------------------------------------------------------------
# Melodias generadas (originales): motivos de 2 compases que se repiten con variacion
# ----------------------------------------------------------------------------------------------------------
def snap(pitch, tones, scale_pcs):
    """Nota del acorde mas cercana (a menos de 6 semitonos)."""
    best, dist = pitch, 99
    for cand in range(pitch - 6, pitch + 7):
        if cand % 12 in tones and abs(cand - pitch) < dist:
            best, dist = cand, abs(cand - pitch)
    return best


def to_scale(pitch, scale_pcs):
    for d in (0, 1, -1, 2, -2):
        if (pitch + d) % 12 in scale_pcs:
            return pitch + d
    return pitch


def gen_melody(rng, chords, scale_pcs, rhythms, lo, hi, rest_p=0.0, start=None):
    """chords: lista (una por compas) de listas de notas MIDI del acorde. rhythms: plantillas [(paso, duracion), ...].
    Devuelve [(compas, paso, midi, duracion_en_pasos)]."""
    motif_rhythm = [rhythms[rng.integers(len(rhythms))] for _ in range(2)]
    motif_steps = [rng.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3]) for _ in range(12)]
    out = []
    p = start if start is not None else (lo + hi) // 2
    k = 0
    for b, chord in enumerate(chords):
        tones = {c % 12 for c in chord}
        rhythm = motif_rhythm[b % 2]
        repeat_motif = (b // 2) % 2 == 1  # segunda mitad de cada frase: repite el recorrido, adaptado al acorde
        for n, (step, length) in enumerate(rhythm):
            if rng.random() < rest_p and n > 0:
                continue
            move = motif_steps[(k if not repeat_motif else k - 4) % len(motif_steps)]
            k += 1
            p = p + move * (1 if rng.random() < 0.5 else 2) // 1
            p = int(np.clip(p, lo, hi))
            p = to_scale(p, scale_pcs)
            if n == 0 or step % 4 == 0:
                p = snap(p, tones, scale_pcs)
            p = int(np.clip(p, lo, hi))
            out.append((b, step, p, length))
        if b == len(chords) - 1:  # final de frase: nota larga del acorde
            root = min(chord)
            while root < lo:
                root += 12
            while root > hi:
                root -= 12
            out = [o for o in out if o[0] != b]
            out.append((b, 0, root, max(r[0] + r[1] for r in rhythm)))
            p = root
    return out


MAJ_PC = {0, 2, 4, 5, 7, 9, 11}
MIN_PC = {0, 2, 3, 5, 7, 8, 10}


def transpose_pcs(pcs, tonic):
    return {(p + tonic) % 12 for p in pcs}


def chord(root, kind):
    q = {
        "maj": (0, 4, 7),
        "min": (0, 3, 7),
        "maj7": (0, 4, 7, 11),
        "min7": (0, 3, 7, 10),
        "dom7": (0, 4, 7, 10),
        "min9": (0, 3, 7, 10, 14),
        "sus": (0, 5, 7),
        "dim": (0, 3, 6),
        "maj9": (0, 4, 7, 11, 14),
    }[kind]
    return [root + i for i in q]


# ----------------------------------------------------------------------------------------------------------
# Canciones
# ----------------------------------------------------------------------------------------------------------
def song_pop(seed=101):
    """Pop festivo: 124 BPM, Sol mayor, bombo a negras, palmas, acordes sintetizados a contratiempo."""
    rng = np.random.default_rng(seed)
    bpm, beat = 124, 60 / 124
    step = beat / 4  # semicorchea
    bar = 4 * beat
    G = 55  # sol
    verse = [(G, "maj"), (G + 9, "min"), (G + 5, "maj"), (G + 7, "maj")] * 2
    chorus = [(G + 5, "maj"), (G, "maj"), (G + 7, "maj"), (G + 9, "min")] * 2
    bridge = [(G + 9, "min"), (G + 5, "maj"), (G, "maj"), (G + 7, "sus")] * 2
    form = ["intro", "verse", "chorus", "verse", "chorus", "bridge", "chorus", "chorus", "outro"]
    bars = {"intro": 4, "verse": 8, "chorus": 8, "bridge": 8, "outro": 4}
    prog = {"verse": verse, "chorus": chorus, "bridge": bridge, "intro": chorus[:4], "outro": chorus[:4]}
    total_bars = sum(bars[s] for s in form)
    mix = Mix(total_bars * bar)
    scale = transpose_pcs(MAJ_PC, G % 12)
    rhythms = [
        [(0, 3), (3, 3), (6, 2), (8, 4), (12, 4)],
        [(0, 2), (2, 2), (4, 4), (8, 3), (11, 5)],
        [(0, 4), (4, 2), (6, 2), (8, 4), (12, 2), (14, 2)],
    ]
    t0 = 0.0
    melodies = {}
    for si, sec in enumerate(form):
        chords_sec = [chord(r, k) for r, k in prog[sec]][: bars[sec]]
        if sec in ("verse", "chorus", "bridge") and sec not in melodies:
            melodies[sec] = gen_melody(np.random.default_rng(seed + len(melodies) * 7), [[n + 12 for n in c] for c in chords_sec], scale, rhythms, 71, 88, rest_p=0.08 if sec == "verse" else 0.0)
        energy = {"intro": 0.6, "verse": 0.8, "chorus": 1.0, "bridge": 0.7, "outro": 0.6}[sec]
        for b in range(bars[sec]):
            tb = t0 + b * bar
            root, kind = prog[sec][b % len(prog[sec])]
            notes = chord(root, kind)
            drums = sec != "intro" or b >= 2
            for q in range(4):
                tq = tb + q * beat
                if drums:
                    mix.add(tq, kick(0.62 * energy), 0.0)
                    mix.add(tq + beat / 2, hat(rng, 0.13 * energy), 0.3)
                    if q in (1, 3):
                        mix.add(tq, clap(rng, 0.32 * energy), 0.0, send=0.25)
                if sec in ("chorus", "verse", "bridge"):
                    # acordes de sierra a contratiempo
                    for n_ in notes:
                        mix.add(tq + beat / 2, saw(hz(n_ + 12), beat * 0.38, (-7, 7), 3800) * adsr(int(beat * 0.38 * SR), 0.003, 0.1, 0.5, 0.05), -0.25 + 0.5 * ((n_ % 3) / 2), 0.07 * energy, 0.12)
                # bajo en corcheas
                for h in range(2):
                    bn = notes[0] - 12 + (12 if (q * 2 + h) % 4 == 3 else 0)
                    mix.add(tq + h * beat / 2, synth_bass(hz(bn), beat * 0.45, 0.30 * energy, 650), 0.0)
                if sec in ("chorus", "outro"):
                    mix.add(tq, jingle(rng, 0.06), 0.5 * (-1) ** q)
            if sec == "bridge":  # puente: campanas arpegiadas
                for k, n_ in enumerate(notes + [notes[0] + 12]):
                    mix.add(tb + k * beat, bell(hz(n_ + 24), beat, 0.14), 0.4, send=0.3)
        if sec in melodies:
            for (b, st, m, ln) in melodies[sec]:
                tn = t0 + b * bar + st * step
                dur = ln * step
                lead_amp = 0.3 if sec == "chorus" else 0.24
                mix.add(tn, bell(hz(m), dur, lead_amp), 0.15, send=0.25)
                if sec == "chorus":
                    mix.add(tn, square(hz(m), dur * 0.9, 2600) * adsr(int(dur * 0.9 * SR), 0.01, 0.1, 0.6, 0.06), -0.2, 0.06, 0.2)
        t0 += bars[sec] * bar
    return mix.render(rng, 1.3, 0.9, rms=0.115)


def song_swing(seed=202):
    """Jazz / swing con campanillas: 132 BPM, Fa mayor, ii-V-I, contrabajo caminando, piano electrico, vibrafono."""
    rng = np.random.default_rng(seed)
    bpm, beat = 132, 60 / 132
    bar = 4 * beat
    F = 53
    A = [(F + 2, "min7"), (F + 7, "dom7"), (F, "maj7"), (F + 9, "dom7"), (F + 2, "min7"), (F + 7, "dom7"), (F, "maj7"), (F, "maj7")]
    B = [(F + 5, "maj7"), (F + 5, "maj7"), (F + 4, "min7"), (F + 9, "dom7"), (F + 2, "min7"), (F + 7, "dom7"), (F, "maj7"), (F + 7, "dom7")]
    form = ["A", "A", "B", "A", "solo", "B", "solo", "A", "A"]
    prog = {"A": A, "B": B, "solo": A}
    total_bars = 8 * len(form)
    mix = Mix(total_bars * bar)
    swing = 2 / 3  # la segunda corchea cae a 2/3 de la negra
    scale = transpose_pcs({0, 2, 3, 4, 5, 7, 9, 10}, F % 12)  # mayor con blue notes
    rhythms = [[(0, 3), (3, 1), (4, 2), (6, 2)], [(0, 2), (2, 2), (4, 1), (5, 1), (6, 2)], [(1, 2), (3, 1), (4, 4)], [(0, 1), (1, 1), (2, 2), (4, 2), (6, 2)]]
    melodies = {}
    t0 = 0.0
    for si, sec in enumerate(form):
        pr = prog[sec]
        chords_sec = [chord(r, k) for r, k in pr]
        if sec not in melodies:
            melodies[sec] = gen_melody(np.random.default_rng(seed + si * 13), [[n + 24 for n in c] for c in chords_sec], scale, rhythms, 72, 91, rest_p=0.15 if sec != "solo" else 0.3)
        for b in range(8):
            tb = t0 + b * bar
            root, kind = pr[b]
            notes = chord(root, kind)
            nxt = pr[(b + 1) % 8][0]
            for q in range(4):
                tq = tb + q * beat
                # contrabajo caminando: fundamental, tercera, quinta, aproximacion cromatica a la siguiente
                walk = [notes[0], notes[1], notes[2], nxt + (-1 if rng.random() < 0.5 else 1)]
                bn = walk[q] - 12
                while bn < 33:
                    bn += 12
                mix.add(tq, upright(hz(bn), beat * 0.9, 0.42), -0.15)
                # ride swing: negra, y la "a" del tiempo 2 y 4
                mix.add(tq, ride(rng, 0.075), 0.35)
                if q in (1, 3):
                    mix.add(tq + beat * swing, ride(rng, 0.06), 0.35)
                    mix.add(tq, hat(rng, 0.09, 0.07, 40), -0.2)
                mix.add(tq + beat * 0.5, brush(rng, 0.03), -0.4)
            # piano electrico: acordes con sincopa
            for off in (0.0 + 0.0, 1.5 * beat, 2.0 * beat + beat * swing):
                if off == 1.5 * beat and b % 2:
                    continue
                for n_ in notes[1:]:
                    mix.add(tb + off, epiano(hz(n_ + 12), beat * 0.8, 0.10), -0.3 + 0.2 * (n_ % 3), send=0.15)
            if b % 2 == 0:
                mix.add(tb + beat, jingle(rng, 0.08), 0.6)
                mix.add(tb + 3 * beat, jingle(rng, 0.08), -0.6)
        for (b, st, m, ln) in melodies[sec]:
            # st en semicorcheas -> pasos de corchea con swing
            eighth = st / 2.0
            whole = int(eighth)
            frac = eighth - whole
            tn = t0 + b * bar + (whole // 2) * beat + (0 if whole % 2 == 0 else beat * swing) + frac * beat / 2
            dur = ln * beat / 4
            inst = vibes if sec != "solo" else bell
            amp = 0.30 if sec != "solo" else 0.26
            mix.add(tn, inst(hz(m), dur, amp), 0.2, send=0.3)
            if sec in ("B", "solo"):
                mix.add(tn, glock(hz(m + 12), dur, 0.08), 0.5, send=0.3)
        t0 += 8 * bar
    return mix.render(rng, 1.4, 0.9, rms=0.105)


def song_lofi(seed=303):
    """Lo-fi nevado: 72 BPM, Do mayor, Rhodes con vaiven, bateria suelta, crujido de vinilo."""
    rng = np.random.default_rng(seed)
    bpm, beat = 72, 60 / 72
    bar = 4 * beat
    C = 48
    A = [(C, "maj9"), (C + 9, "min9"), (C + 2, "min9"), (C + 7, "dom7")]
    B = [(C + 5, "maj9"), (C + 4, "min7"), (C + 9, "min9"), (C + 7, "dom7")]
    form = ["A", "A", "B", "A", "B", "A"]  # 6 secciones de 8 compases ~ 2:40
    prog = {"A": A * 2, "B": B * 2}
    bars_per = 8
    total_bars = bars_per * len(form)
    mix = Mix(total_bars * bar)
    scale = transpose_pcs({0, 2, 4, 7, 9}, C % 12)  # pentatonica mayor: suave y sin tensiones
    rhythms = [[(0, 6), (8, 4), (12, 4)], [(2, 4), (8, 6)], [(0, 3), (4, 3), (10, 6)]]
    t0 = 0.0
    melodies = {}
    for si, sec in enumerate(form):
        pr = prog[sec]
        chords_sec = [chord(r, k) for r, k in pr]
        if sec not in melodies:
            melodies[sec] = gen_melody(np.random.default_rng(seed + si * 5), [[n + 24 for n in c] for c in chords_sec], scale, rhythms, 76, 93, rest_p=0.35)
        intro = si == 0
        for b in range(bars_per):
            tb = t0 + b * bar
            root, kind = pr[b]
            notes = chord(root, kind)
            drift = 0.0007 * np.sin(si + b)
            for n_ in notes:
                mix.add(tb + 0.01 * rng.random(), epiano(hz(n_ + 12), bar * 0.95, 0.075, drift), -0.4 + 0.8 * ((n_ % 5) / 4), send=0.35)
            # sub bajo
            mix.add(tb, upright(hz(notes[0] - 12), beat * 1.8, 0.4) * 0.8, 0.0)
            mix.add(tb + 2.5 * beat, upright(hz(notes[0] - 12 + 7), beat * 1.2, 0.3) * 0.8, 0.0)
            if not intro or b >= 4:
                lay = lambda v: v * (0.85 + 0.3 * rng.random())
                mix.add(tb, kick(0.5, 120, 45, 11), 0.0)
                mix.add(tb + 2.5 * beat + 0.03, kick(0.4, 120, 45, 11), 0.0)
                mix.add(tb + beat + 0.02, snare(rng, lay(0.22), 170, 0.7), 0.0, send=0.2)
                mix.add(tb + 3 * beat + 0.02, snare(rng, lay(0.22), 170, 0.7), 0.0, send=0.2)
                for h in range(8):
                    mix.add(tb + h * beat / 2 + (0.035 if h % 2 else 0.0), hat(rng, lay(0.07), 0.04, 70), 0.3)
        for (b, st, m, ln) in melodies[sec]:
            tn = t0 + b * bar + st * beat / 4 + 0.03
            mix.add(tn, glock(hz(m), ln * beat / 4, 0.16), 0.3, send=0.5)
        t0 += bars_per * bar
    # crujido de vinilo y siseo
    n = mix.total
    crackle = np.zeros(n)
    pops = rng.random(n) < 0.00018
    crackle[pops] = rng.standard_normal(pops.sum()) * 0.5
    hiss = hp(rng.standard_normal(n), 4000) * 0.004
    mix.dry[:, 0] += crackle + hiss
    mix.dry[:, 1] += np.roll(crackle, 7) + hiss
    return mix.render(rng, 1.8, 1.0, rms=0.085, lowpass_hz=7500)


def song_synthwave(seed=404):
    """Synthwave navideño: 108 BPM, La menor, arpegio de sierra en semicorcheas, bajo pulsante, caja con eco."""
    rng = np.random.default_rng(seed)
    bpm, beat = 108, 60 / 108
    step = beat / 4
    bar = 4 * beat
    A_ = 45
    prog_main = [(A_, "min"), (A_ + 8, "maj"), (A_ + 3, "maj"), (A_ + 10, "maj")] * 2
    prog_alt = [(A_ + 8, "maj"), (A_ + 10, "maj"), (A_, "min"), (A_ + 7, "min")] * 2
    form = ["intro", "main", "alt", "main", "break", "alt", "main", "main"]
    bars = {"intro": 8, "main": 8, "alt": 8, "break": 8}
    prog = {"intro": prog_main, "main": prog_main, "alt": prog_alt, "break": prog_alt}
    total_bars = sum(bars[s] for s in form)
    mix = Mix(total_bars * bar)
    scale = transpose_pcs(MIN_PC, A_ % 12)
    rhythms = [[(0, 6), (6, 2), (8, 4), (12, 4)], [(0, 3), (4, 4), (8, 3), (12, 4)], [(2, 4), (8, 8)]]
    t0 = 0.0
    melodies = {}
    for si, sec in enumerate(form):
        pr = prog[sec]
        chords_sec = [chord(r, k) for r, k in pr]
        if sec in ("main", "alt") and sec not in melodies:
            melodies[sec] = gen_melody(np.random.default_rng(seed + si * 9), [[n + 24 for n in c] for c in chords_sec], scale, rhythms, 72, 91, rest_p=0.05)
        full = sec in ("main", "alt")
        for b in range(8):
            tb = t0 + b * bar
            root, kind = pr[b]
            notes = chord(root, kind)
            # pad ancho
            if sec != "intro" or b >= 4:
                for n_ in notes:
                    s = saw(hz(n_ + 12), bar + 0.1, (-12, -4, 5, 13), 1800.0) * adsr(int((bar + 0.1) * SR), 0.5, 0.3, 0.8, 0.5)
                    mix.add(tb, s, -0.5 + (n_ % 7) / 7, 0.045, 0.3)
            # arpegio 16avos
            if sec != "break" and (sec != "intro" or b >= 2):
                arp = notes + [notes[0] + 12, notes[1] + 12, notes[2] + 12]
                order = [0, 1, 2, 3, 4, 5, 4, 3]
                for k in range(16):
                    m = arp[order[k % 8] % len(arp)] + 12
                    cut = 1400 + 1800 * (0.5 + 0.5 * np.sin(2 * np.pi * (tb + k * step) / 12.0))
                    sg = saw(hz(m), step * 0.9, (-5, 5), cut) * adsr(int(step * 0.9 * SR), 0.002, 0.05, 0.6, 0.02)
                    mix.add(tb + k * step, sg, -0.3 if k % 2 else 0.3, 0.085, 0.22)
            # bajo pulsante a corcheas
            for h in range(8):
                oct_ = 12 if h % 4 == 2 else 0
                mix.add(tb + h * beat / 2, synth_bass(hz(notes[0] - 12 + oct_), beat * 0.4, 0.34, 500), 0.0)
            # bateria
            if sec != "break" and (sec != "intro" or b >= 4):
                for q in range(4):
                    mix.add(tb + q * beat, kick(0.6), 0.0)
                    mix.add(tb + q * beat + beat / 2, hat(rng, 0.10), 0.3)
                    if q in (1, 3):
                        mix.add(tb + q * beat, snare(rng, 0.30, 220, 1.2), 0.0, send=0.55)
            if sec == "break":
                mix.add(tb, bell(hz(notes[0] + 36), bar, 0.12), 0.5, send=0.4)
                mix.add(tb + 2 * beat, bell(hz(notes[2] + 36), bar, 0.1), -0.5, send=0.4)
        if sec in melodies:
            for (b, st, m, ln) in melodies[sec]:
                tn = t0 + b * bar + st * step
                dur = ln * step
                vib = 1 + 0.003 * np.sin(2 * np.pi * 5.5 * tvec(dur))
                n = int(dur * SR)
                ph = np.cumsum(hz(m) * vib[:n]) / SR
                lead = lp(2 * (ph % 1.0) - 1, 2400) * adsr(n, 0.01, 0.1, 0.8, 0.08)
                mix.add(tn, lead, 0.1, 0.11, 0.35)
                mix.add(tn, bell(hz(m + 12), dur, 0.1), 0.4, send=0.3)
        t0 += bars[sec] * bar
    return mix.render(rng, 2.0, 1.0, rms=0.115)


def song_epic(seed=505):
    """Orquestal epico: 84 BPM, Re menor -> Re mayor, cuerdas, metales, timbales, coro y crescendo."""
    rng = np.random.default_rng(seed)
    bpm, beat = 84, 60 / 84
    step = beat / 2
    bar = 4 * beat
    D = 50
    quiet = [(D, "min"), (D + 8, "maj"), (D + 10, "maj"), (D + 7, "min")] * 2
    rise = [(D, "min"), (D + 10, "maj"), (D + 8, "maj"), (D + 7, "maj")] * 2
    grand = [(D + 5, "maj"), (D, "maj"), (D + 7, "maj"), (D + 2, "min")] * 2
    form = ["intro", "quiet", "rise", "grand", "quiet", "rise", "grand", "grand_end"]
    prog = {"intro": quiet, "quiet": quiet, "rise": rise, "grand": grand, "grand_end": grand}
    total_bars = 8 * len(form)
    mix = Mix(total_bars * bar)
    scale_min = transpose_pcs(MIN_PC, D % 12)
    scale_maj = transpose_pcs(MAJ_PC, D % 12)
    rhythms = [[(0, 4), (4, 2), (6, 2)], [(0, 6), (6, 2)], [(0, 2), (2, 2), (4, 4)]]
    melodies = {}
    t0 = 0.0
    for si, sec in enumerate(form):
        pr = prog[sec]
        chords_sec = [chord(r, k) for r, k in pr]
        key = "grand" if sec.startswith("grand") else sec
        if key not in melodies and sec != "intro":
            melodies[key] = gen_melody(np.random.default_rng(seed + si * 11), [[n + 24 for n in c] for c in chords_sec], scale_maj if key == "grand" else scale_min, rhythms, 69, 88)
        level = {"intro": 0.35, "quiet": 0.5, "rise": 0.75, "grand": 1.0, "grand_end": 1.0}[sec]
        for b in range(8):
            tb = t0 + b * bar
            root, kind = pr[b]
            notes = chord(root, kind)
            for n_ in notes:
                mix.add(tb, strings(hz(n_ + 12), bar + 0.4, 0.17 * level, 0.5 if level < 0.9 else 0.2), -0.6 + (n_ % 5) * 0.3, send=0.45)
            # violonchelos/contrabajos: ostinato en corcheas
            if sec != "intro" or b >= 4:
                for h in range(8):
                    mix.add(tb + h * step, strings(hz(notes[0] - (12 if h % 2 == 0 else 5)), step * 0.8, 0.2 * level, 0.01, 0.05), -0.2, send=0.2)
            if level >= 0.75:
                mix.add(tb, timp(hz(notes[0] - 12), 0.8 * level), -0.2, send=0.3)
                if b % 2 == 1:
                    mix.add(tb + 2 * beat, timp(hz(notes[0] - 12), 0.55 * level), 0.2, send=0.3)
                    for k in range(4):  # redoble antes del compas siguiente
                        mix.add(tb + 3 * beat + k * beat / 4, timp(hz(notes[0] - 7), 0.35 * level, 0.5), 0.0, send=0.3)
            if level >= 1.0:
                for n_ in notes:
                    mix.add(tb, brass(hz(n_), beat * 1.8, 0.14), 0.3 * (1 if n_ % 2 else -1), send=0.3)
                for n_ in notes:
                    mix.add(tb, choir(hz(n_ + 24), bar, 0.07), 0.0 if n_ % 2 else 0.4, send=0.5)
            elif level >= 0.75 and b % 2 == 0:
                mix.add(tb, choir(hz(notes[1] + 24), bar * 2, 0.07), 0.0, send=0.5)
            if level <= 0.5:
                mix.add(tb + (b % 4) * beat, glock(hz(notes[2] + 36), beat, 0.09), 0.4, send=0.5)
        key = "grand" if sec.startswith("grand") else sec
        if key in melodies and sec != "intro":
            for (b, st, m, ln) in melodies[key]:
                tn = t0 + b * bar + st * step
                dur = ln * step
                if key == "quiet":
                    mix.add(tn, glock(hz(m + 12), dur, 0.18), 0.2, send=0.5)
                    mix.add(tn, strings(hz(m), dur, 0.1, 0.12, 0.2), 0.0, send=0.4)
                else:
                    mix.add(tn, brass(hz(m), dur, 0.16 * (0.8 if key == "rise" else 1.0)), 0.1, send=0.4)
                    mix.add(tn, strings(hz(m + 12), dur, 0.09, 0.08, 0.2), -0.2, send=0.4)
        t0 += 8 * bar
    return mix.render(rng, 2.6, 1.0, rms=0.115)


def song_acoustic(seed=606):
    """Villancico acustico en 3/4: 96 BPM, Sol mayor, guitarra con arpegio, shaker, bajo suave y glockenspiel."""
    rng = np.random.default_rng(seed)
    bpm, beat = 96, 60 / 96
    step = beat / 2
    bar = 3 * beat
    G = 55
    A = [(G, "maj"), (G + 5, "maj"), (G, "maj"), (G + 7, "maj"), (G + 9, "min"), (G + 5, "maj"), (G + 7, "maj"), (G, "maj")]
    B = [(G + 5, "maj"), (G, "maj"), (G + 9, "min"), (G + 7, "maj"), (G + 5, "maj"), (G + 4, "min"), (G + 7, "sus"), (G + 7, "maj")]
    form = ["A", "A", "B", "A", "B", "A", "B", "A", "outro"]
    prog = {"A": A, "B": B, "outro": A}
    bars = {"A": 8, "B": 8, "outro": 8}
    total_bars = sum(bars[s] for s in form)
    mix = Mix(total_bars * bar)
    scale = transpose_pcs(MAJ_PC, G % 12)
    rhythms = [[(0, 3), (3, 1), (4, 2)], [(0, 2), (2, 2), (4, 2)], [(0, 6)], [(0, 1), (1, 1), (2, 2), (4, 2)]]
    t0 = 0.0
    melodies = {}
    for si, sec in enumerate(form):
        pr = prog[sec]
        chords_sec = [chord(r, k) for r, k in pr]
        if sec not in melodies:
            melodies[sec] = gen_melody(np.random.default_rng(seed + si * 3), [[n + 24 for n in c] for c in chords_sec], scale, rhythms, 74, 91, rest_p=0.1)
        soft = sec == "outro"
        for b in range(8):
            tb = t0 + b * bar
            root, kind = pr[b]
            notes = chord(root, kind)
            # guitarra: bajo, y arpegio sobre 3 tiempos
            pattern = [notes[0], notes[2], notes[1] + 12, notes[2] + 12, notes[1] + 12, notes[2]]
            for k, m in enumerate(pattern):
                mix.add(tb + k * step, pluck(hz(m), step * 1.6, 0.20 * (0.8 if soft else 1.0)), -0.3 + 0.1 * (k % 3), send=0.2)
            mix.add(tb, upright(hz(notes[0] - 12), beat * 2.2, 0.28), 0.0)
            if not soft and b % 2 == 1:
                mix.add(tb + 2 * beat, upright(hz(notes[0] - 12 + 7), beat * 0.9, 0.2), 0.0)
            if not soft:
                for h in range(6):
                    mix.add(tb + h * step, shaker(rng, 0.05 if h % 2 else 0.08), 0.5)
                mix.add(tb + 1 * beat, jingle(rng, 0.035), -0.6)
        for (b, st, m, ln) in melodies[sec]:
            tn = t0 + b * bar + st * step
            mix.add(tn, glock(hz(m), ln * step, 0.22 if not soft else 0.14), 0.25, send=0.35)
            if sec == "B":
                mix.add(tn, pluck(hz(m - 12), ln * step, 0.14), -0.2, send=0.2)
        t0 += bars[sec] * bar
    return mix.render(rng, 1.5, 0.9, rms=0.095)


SONGS = {
    "trineo_veloz": song_pop,
    "fiesta_de_duendes": song_swing,
    "noche_de_nieve": song_lofi,
    "aurora_neon": song_synthwave,
    "gran_noche": song_epic,
    "villancico_suave": song_acoustic,
}
