#!/usr/bin/env python3
"""
generar_musica.py - Compone musica navideña ORIGINAL para Pet Rush! (5 canciones)

  navidad_alegre    ~64 s, bucle alegre (la primera cancion del juego)
  noche_de_nieve    ~2:30, balada tranquila
  trineo_veloz      ~2:10, animada, con cascabeles
  villancico_suave  ~2:30, vals suave (3/4)
  fiesta_de_duendes ~2:15, saltarina

Todo se sintetiza aqui con numpy (campanitas, cascabeles, bajo y colchon de acordes). Las melodias son
originales (se generan con una semilla fija sobre progresiones de acordes; no copian ningun villancico ni
cancion): no tienen copyright de terceros. Reproducible: siempre sale lo mismo.

Uso:
  python3 generar_musica.py --salida RUTA/musica                       # crea las 5 (.ogg si hay ffmpeg, si no .wav)
  python3 generar_musica.py --salida RUTA/musica --solo trineo_veloz   # solo una
Requisitos: Python 3 + numpy. Para el .ogg hace falta ffmpeg en el PATH (si no, se queda el .wav).
"""

import argparse
import os
import shutil
import subprocess
import wave

import numpy as np

SR = 44100
BPM = 120
BEAT = 60.0 / BPM
STEP = BEAT / 2  # corchea
BAR = 8 * STEP  # 4/4 = 8 corcheas = 2 s

# Acordes (raiz grave, triada media) por pareja de compases.
C, AM, F, G = ("C", 36, (60, 64, 67)), ("Am", 33, (57, 60, 64)), ("F", 41, (60, 65, 69)), ("G", 43, (59, 62, 67))
CHORDS = [C, AM, F, G, C, F, G, C]  # 8 parejas = 16 compases por vuelta

# Melodia: por compas, lista de (corchea, nota MIDI, duracion en corcheas).
MELODY = [
    [(0, 76, 2), (2, 79, 1), (3, 76, 1), (4, 72, 2), (6, 76, 2)],
    [(0, 79, 2), (2, 81, 1), (3, 79, 1), (4, 76, 4)],
    [(0, 81, 2), (2, 84, 1), (3, 81, 1), (4, 76, 2), (6, 72, 2)],
    [(0, 74, 2), (2, 76, 1), (3, 74, 1), (4, 72, 4)],
    [(0, 77, 2), (2, 81, 1), (3, 77, 1), (4, 72, 2), (6, 77, 2)],
    [(0, 81, 2), (2, 84, 1), (3, 81, 1), (4, 77, 4)],
    [(0, 79, 1), (1, 81, 1), (2, 83, 2), (4, 79, 2), (6, 74, 2)],
    [(0, 79, 6)],
    [(0, 84, 2), (2, 83, 1), (3, 84, 1), (4, 79, 2), (6, 76, 2)],
    [(0, 79, 2), (2, 76, 1), (3, 79, 1), (4, 84, 4)],
    [(0, 81, 2), (2, 79, 1), (3, 77, 1), (4, 81, 2), (6, 84, 2)],
    [(0, 81, 2), (2, 77, 1), (3, 81, 1), (4, 77, 4)],
    [(0, 83, 2), (2, 81, 1), (3, 79, 1), (4, 83, 2), (6, 86, 2)],
    [(0, 83, 2), (2, 79, 1), (3, 74, 1), (4, 79, 4)],
    [(0, 76, 2), (2, 79, 1), (3, 84, 1), (4, 79, 2), (6, 76, 2)],
    [(0, 72, 8)],
]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def add(buf, start_s, sig, pan=0.0):
    """Mezcla 'sig' (mono) en buf (estereo) a partir de start_s, con panorama -1..1."""
    i = int(start_s * SR)
    if i >= buf.shape[0]:
        return
    n = min(len(sig), buf.shape[0] - i)
    left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    buf[i : i + n, 0] += sig[:n] * left
    buf[i : i + n, 1] += sig[:n] * right


def bell(freq, dur, amp):
    """Campanita tipo celesta: sintesis FM con caida rapida."""
    t = np.arange(int((dur + 0.6) * SR)) / SR
    env = np.exp(-t * 3.2)
    mod = 1.4 * np.exp(-t * 5.0) * np.sin(2 * np.pi * freq * 3.5 * t)
    sig = np.sin(2 * np.pi * freq * t + mod) * env + 0.25 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 6)
    sig[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return sig * amp


def bass(freq, dur, amp):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 2.2) * np.minimum(1, t / 0.01)
    return (np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t)) * env * amp


def pad(freqs, dur, amp):
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(1, t / 0.6) * np.minimum(1, (dur - t) / 0.8)
    sig = sum(np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 1.005 * t) for f in freqs)
    return sig * env * amp / len(freqs)


def jingle(rng, amp):
    """Cascabeles: ruido brillante muy corto."""
    n = int(0.09 * SR)
    noise = rng.standard_normal(n)
    noise = np.diff(noise, prepend=0)  # realce de agudos
    env = np.exp(-np.arange(n) / SR * 55)
    return noise * env * amp


def render():
    rng = np.random.default_rng(2026)
    laps = 2
    total = laps * 16 * BAR
    tail = 3.0
    buf = np.zeros((int((total + tail) * SR), 2))

    for lap in range(laps):
        base = lap * 16 * BAR
        for pair, (_, root, triad) in enumerate(CHORDS):
            t0 = base + pair * 2 * BAR
            add(buf, t0, pad([hz(m) for m in triad], 2 * BAR + 0.2, 0.16), 0.0)
            for beat in range(8):  # bajo en negras (cada 2 corcheas) con un pulso suave
                add(buf, t0 + beat * BEAT, bass(hz(root + (12 if beat % 4 == 2 else 0)), BEAT * 0.9, 0.30), -0.1)
        for bar, notes in enumerate(MELODY):
            for step, midi, length in notes:
                t = base + bar * BAR + step * STEP
                add(buf, t, bell(hz(midi), length * STEP, 0.30), 0.25)
                if lap == 1:  # segunda vuelta: armonia una tercera mas grave y eco suave
                    add(buf, t, bell(hz(midi - 4 if midi % 12 in (0, 5, 7) else midi - 3), length * STEP, 0.13), -0.35)
                    add(buf, t + STEP, bell(hz(midi), length * STEP, 0.06), 0.5)
        # Cascabeles en las corcheas de contratiempo.
        for bar in range(16):
            for step in (1, 3, 5, 7):
                add(buf, base + bar * BAR + step * STEP, jingle(rng, 0.07 if lap == 0 else 0.10), (-0.6, 0.6)[(step // 2) % 2])

    # Bucle sin cortes: la cola que sobra se suma al principio.
    n = int(total * SR)
    tail_n = buf.shape[0] - n
    buf[:tail_n] += buf[n:]
    out = buf[:n]
    out = np.tanh(out * 0.9)
    out = out / np.max(np.abs(out)) * 0.7
    return out


# ---------------------------------------------------------------------------------------------------
# Canciones nuevas (motor generico). Cada una se define por tonalidad, compas, tempo y "estilo".
# ---------------------------------------------------------------------------------------------------
MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]

RHYTHMS = {
    4: [
        [(0, 2), (2, 1), (3, 1), (4, 2), (6, 2)],
        [(0, 2), (2, 2), (4, 4)],
        [(0, 1), (1, 1), (2, 2), (4, 2), (6, 2)],
        [(0, 4), (4, 2), (6, 2)],
        [(0, 2), (2, 1), (3, 1), (4, 1), (5, 1), (6, 2)],
    ],
    3: [
        [(0, 2), (2, 2), (4, 2)],
        [(0, 3), (3, 1), (4, 2)],
        [(0, 2), (2, 1), (3, 1), (4, 2)],
        [(0, 4), (4, 2)],
    ],
}

SONGS = {
    "noche_de_nieve": dict(
        seed=11, bpm=76, beats=4, tonic=62, scale=MAJOR, target=150,
        prog=[[0, 5, 3, 4, 0, 5, 3, 4], [3, 4, 2, 5, 3, 4, 0, 0], [0, 2, 5, 3, 0, 4, 0, 4]],
        form="AABACAB", bass="half", kick=False, jingle=0.35, bell=0.30, pad=0.22, arp=True, rms=0.105,
    ),
    "trineo_veloz": dict(
        seed=23, bpm=148, beats=4, tonic=67, scale=MAJOR, target=130,
        prog=[[0, 0, 3, 4, 0, 5, 3, 4], [5, 3, 0, 4, 5, 3, 4, 4], [0, 4, 5, 2, 3, 0, 4, 0]],
        form="AABABCAB", bass="pulse", kick=True, jingle=1.0, bell=0.26, pad=0.12, arp=False, rms=0.115,
    ),
    "villancico_suave": dict(
        seed=37, bpm=96, beats=3, tonic=65, scale=MAJOR, target=150,
        prog=[[0, 3, 0, 4, 0, 3, 4, 0], [5, 2, 3, 0, 5, 3, 4, 4], [0, 5, 3, 4, 2, 5, 4, 0]],
        form="AABACAB", bass="waltz", kick=False, jingle=0.3, bell=0.30, pad=0.20, arp=True, rms=0.105,
    ),
    "fiesta_de_duendes": dict(
        seed=51, bpm=132, beats=4, tonic=69, scale=MINOR, target=135,
        prog=[[0, 0, 5, 6, 0, 3, 6, 4], [2, 6, 0, 5, 2, 6, 4, 4], [0, 5, 2, 6, 3, 6, 4, 0]],
        form="AABACAB", bass="walk", kick=True, jingle=0.8, bell=0.27, pad=0.14, arp=False, rms=0.11,
    ),
}


def degree_note(tonic, scale, deg):
    octave, i = divmod(deg, 7)
    return tonic + 12 * octave + scale[i]


def triad_notes(tonic, scale, deg):
    return [degree_note(tonic, scale, deg + k) for k in (0, 2, 4)]


def snap_to_chord(pdeg, chord_deg):
    """Grado de escala de la melodia mas cercano a una nota del acorde."""
    best, dist = pdeg, 99
    for k in (0, 2, 4):
        base = chord_deg + k
        for octave in (-14, -7, 0, 7, 14):
            c = base + octave
            if abs(c - pdeg) < dist:
                best, dist = c, abs(c - pdeg)
    return best


def make_section(rng, cfg, prog, label):
    """Una seccion de 8 compases: lista de compases, cada uno con notas (corchea, grado, duracion)."""
    steps = cfg["beats"] * 2
    lo, hi = 7, 17  # registro en grados de escala sobre la tonica
    p = 9
    bars = []
    rhythms = RHYTHMS[cfg["beats"]]
    motif = [rhythms[rng.integers(len(rhythms))] for _ in range(2)]
    for b in range(8):
        chord = prog[b]
        rhythm = motif[b % 2] if label != "C" else rhythms[rng.integers(len(rhythms))]
        notes = []
        for n, (start, length) in enumerate(rhythm):
            if n == 0:
                p = snap_to_chord(p, chord)
            else:
                p += int(rng.choice([-2, -1, -1, 1, 1, 2]))
                if start % 4 == 0:
                    p = snap_to_chord(p, chord)
            p = int(min(max(p, lo), hi))
            notes.append((start, p, length))
        if b == 7:  # final de seccion: nota larga en la tonica
            notes = [(0, 7 if label != "B" else 11, steps)]
            p = 7
        bars.append(notes)
    return bars


def kick(dur=0.22, amp=0.5):
    t = np.arange(int(dur * SR)) / SR
    f = 110 * np.exp(-t * 22) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14) * amp


def render_song(cfg):
    rng = np.random.default_rng(cfg["seed"])
    beat = 60.0 / cfg["bpm"]
    step = beat / 2
    bar_s = cfg["beats"] * beat
    steps = cfg["beats"] * 2
    tonic, scale = cfg["tonic"], cfg["scale"]
    prog_sets = [[d for d in p] for p in cfg["prog"]]
    form = cfg["form"]
    # Cada letra de la forma usa su progresion; las letras repetidas repiten melodia (A) tal cual.
    sections = {}
    for label in sorted(set(form)):
        idx = "ABC".index(label)
        sections[label] = (prog_sets[idx], make_section(np.random.default_rng(cfg["seed"] * 10 + idx), cfg, prog_sets[idx], label))
    n_sections = max(1, round(cfg["target"] / (8 * bar_s)))
    seq = (form * 3)[: max(n_sections, len(form))] if n_sections > len(form) else form[:n_sections]
    total = len(seq) * 8 * bar_s
    tail = 3.0
    buf = np.zeros((int((total + tail) * SR), 2))
    seen = {}
    for si, label in enumerate(seq):
        prog, bars = sections[label]
        seen[label] = seen.get(label, 0) + 1
        again = seen[label] > 1
        quiet = label == "C"
        t_sec = si * 8 * bar_s
        for b in range(8):
            t0 = t_sec + b * bar_s
            chord = triad_notes(tonic - 12, scale, prog[b])
            root = chord[0] - 12
            add(buf, t0, pad([hz(m) for m in chord], bar_s + 0.2, cfg["pad"] * (0.8 if quiet else 1.0)), 0.0)
            # bajo segun estilo
            if not quiet:
                if cfg["bass"] == "half":
                    add(buf, t0, bass(hz(root), bar_s * 0.95, 0.28), -0.1)
                    add(buf, t0 + 2 * beat, bass(hz(root + 7), beat * 1.8, 0.2), -0.1)
                elif cfg["bass"] == "waltz":
                    add(buf, t0, bass(hz(root), beat * 0.9, 0.30), -0.1)
                    for k in (1, 2):
                        add(buf, t0 + k * beat, bass(hz(root + 12), beat * 0.5, 0.12), -0.1)
                elif cfg["bass"] == "pulse":
                    for k in range(cfg["beats"] * 2):
                        add(buf, t0 + k * step, bass(hz(root + (12 if k % 4 == 2 else 0)), step * 0.85, 0.22), -0.1)
                else:  # walk
                    pattern = [0, 7, 12, 7]
                    for k in range(cfg["beats"]):
                        add(buf, t0 + k * beat, bass(hz(root + pattern[k % 4]), beat * 0.9, 0.26), -0.1)
            if cfg["kick"] and not quiet:
                for k in range(cfg["beats"]):
                    if k % 2 == 0:
                        add(buf, t0 + k * beat, kick(), 0.0)
            # arpegio suave de campanitas
            if cfg["arp"] and (again or quiet):
                for k, m in enumerate(chord + [chord[1] + 12]):
                    add(buf, t0 + k * (bar_s / 4), bell(hz(m + 12), bar_s / 4, 0.07), 0.45)
            # cascabeles en contratiempos
            if not quiet:
                for k in range(1, steps, 2):
                    add(buf, t0 + k * step, jingle(rng, 0.05 * cfg["jingle"]), (-0.6, 0.6)[(k // 2) % 2])
            # melodia
            amp = cfg["bell"] * (0.7 if quiet else 1.0)
            for start, pdeg, length in bars[b]:
                m = degree_note(tonic, scale, pdeg)
                add(buf, t0 + start * step, bell(hz(m), length * step, amp), 0.25)
                if again and not quiet:  # repeticiones: armonia en tercera y eco
                    add(buf, t0 + start * step, bell(hz(degree_note(tonic, scale, pdeg - 2)), length * step, amp * 0.42), -0.35)
                    add(buf, t0 + (start + 1) * step, bell(hz(m), length * step, amp * 0.2), 0.5)

    n = int(total * SR)
    tail_n = buf.shape[0] - n
    buf[:tail_n] += buf[n:]  # bucle sin cortes
    out = buf[:n]
    fade = int(0.01 * SR)
    out = np.tanh(out * 0.9)
    out *= cfg["rms"] / max(np.sqrt(np.mean(out**2)), 1e-9)  # volumen parecido entre canciones
    out = np.tanh(out * 1.0)
    peak = np.max(np.abs(out))
    if peak > 0.9:
        out *= 0.9 / peak
    out[:fade] *= np.linspace(0, 1, fade)[:, None]
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out


def guardar_wav(ruta, audio):
    pcm = (audio * 32767).astype("<i2")
    with wave.open(ruta, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def exportar(nombre, audio, carpeta):
    wav = os.path.join(carpeta, nombre + ".wav")
    guardar_wav(wav, audio)
    print(f"Creado {wav} ({len(audio) / SR:.1f} s)")
    if shutil.which("ffmpeg"):
        ogg = os.path.join(carpeta, nombre + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
        os.remove(wav)
        print(f"Creado {ogg}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--salida", required=True, help="carpeta donde se crean los .ogg (o .wav)")
    ap.add_argument("--solo", help="nombre de una sola cancion (navidad_alegre, " + ", ".join(SONGS) + ")")
    a = ap.parse_args()
    os.makedirs(a.salida, exist_ok=True)
    todas = ["navidad_alegre"] + list(SONGS)
    if a.solo and a.solo not in todas:
        raise SystemExit("--solo debe ser uno de: " + ", ".join(todas))
    for nombre in [a.solo] if a.solo else todas:
        audio = render() if nombre == "navidad_alegre" else render_song(SONGS[nombre])
        exportar(nombre, audio, a.salida)


if __name__ == "__main__":
    main()
