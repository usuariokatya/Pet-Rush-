#!/usr/bin/env python3
"""
generar_musica.py - Compone musica navideña ORIGINAL para Pet Rush! (7 canciones de generos distintos)

  navidad_alegre     ~64 s, campanitas en bucle (la primera cancion del juego, ya subida)
  trineo_veloz       pop festivo          (musica_generos.py)
  fiesta_de_duendes  jazz / swing con campanillas
  noche_de_nieve     lo-fi nevado
  aurora_neon        synthwave navideño
  gran_noche         orquestal epico
  villancico_suave   villancico acustico en 3/4

Todo se sintetiza con numpy/scipy (sin muestras de terceros). Las melodias son originales: se generan con una
semilla fija sobre escalas y acordes, no copian ningun villancico ni cancion. Reproducible: siempre sale lo mismo.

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

from musica_generos import SONGS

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
        audio = render() if nombre == "navidad_alegre" else SONGS[nombre]()
        exportar(nombre, audio, a.salida)


if __name__ == "__main__":
    main()
