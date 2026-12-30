#!/usr/bin/env python3
"""La música del video: la canción del guion, sorda y lejana al principio, sube hasta un respiro y truena justo cuando entra la parte fuerte
(ANTES), con un golpe hondo en cada cambio de parte. Si el guion pide una CUNA, hasta ANTES suena esa otra canción, clara y tranquila. El viento y los truenos se hacen aquí con números: no hay ningún sonido prestado.

    python3 roblox/cazadores-de-reliquias/video/musica.py salida.wav segundos grabacion.wav
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

from guion import ANTES, B, CUNA, ENTRA, TRUENOS

R = 48000


def db(x):
    return 10 ** (x / 20)


def lee(grabacion, desde, dura):
    crudo = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", f"{desde:.3f}", "-t", f"{dura:.3f}", "-i", str(grabacion),
                            "-ar", str(R), "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32).reshape(-1, 2).astype(float)


def arma(salida, dura, grabacion):
    x = lee(grabacion, ENTRA - ANTES, dura)
    n, k = len(x), int(ANTES * R)
    t = np.arange(n) / R
    azar = np.random.default_rng(7)
    # de sorda y lejana a completa
    f = np.fft.rfftfreq(n, 1 / R)
    graves = np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) / np.sqrt(1 + (f / 650) ** 4), n) for c in (0, 1)], 1)
    m = np.clip(t / (ANTES - 0.12), 0, 1)
    y = np.where((t < ANTES)[:, None], (graves + (x - graves) * (m ** 1.6)[:, None]) * db(-6.5 + 5 * m)[:, None], x)
    if CUNA:
        c = np.zeros_like(x)
        otra = lee(Path(grabacion).with_name(CUNA[0]), CUNA[1], ANTES)[:k]
        c[:len(otra)] = otra * np.clip(np.arange(len(otra)) / R / 0.05, 0, 1)[:, None]
        y = np.where((t < ANTES)[:, None], c * db(CUNA[2] if len(CUNA) > 2 else 0), x)
    # el respiro antes del golpe
    a, b, orilla = ANTES - 0.115, ANTES - 0.002, 0.012
    y *= (1 - 0.9 * np.clip((t - a) / orilla, 0, 1) * np.clip((b - t) / orilla, 0, 1))[:, None]
    # un viento que sube: ruido por una banda que se corre de 300 a 7000 Hz
    tr = 2048
    ventana, bandas = np.hanning(tr * 2), np.fft.rfftfreq(tr * 2, 1 / R)
    ruido, viento = azar.standard_normal((n, 2)), np.zeros((n, 2))
    for i in range(0, k - tr * 2, tr):
        centro = 300 * (7000 / 300) ** ((i / k) ** 1.3)
        banda = np.exp(-(np.log((bandas + 1) / centro) / 0.55) ** 2)
        for c in (0, 1):
            viento[i:i + tr * 2, c] += np.fft.irfft(np.fft.rfft(ruido[i:i + tr * 2, c] * ventana) * banda)
    viento *= ((m ** 2.2) * (t < ANTES - 0.1))[:, None]
    y += viento / max(1e-9, np.abs(viento).max()) * 0.20

    def trueno(cuando, fuerza, largo=1.1):
        i = int(cuando * R)
        q = np.arange(max(0, min(n - i, int(largo * R)))) / R
        if not len(q):
            return
        hondo = np.sin(2 * np.pi * np.cumsum(38 + 62 * np.exp(-q * 9)) / R) * np.exp(-q * 3.4) * np.clip(q / 0.004, 0, 1)
        z = azar.standard_normal((len(q), 2))
        z -= np.stack([np.convolve(z[:, c], np.ones(9) / 9, "same") for c in (0, 1)], 1)
        y[i:i + len(q)] += fuerza * (0.62 * hondo[:, None] + z * (np.exp(-q * 4.5) * 0.10)[:, None])

    if not CUNA:
        trueno(0.12, 0.5, 1.5)
    trueno(ANTES, 1.0, 1.6)
    for pulsos, fuerza in TRUENOS:
        trueno(ANTES + pulsos * B, fuerza)
    y *= db(-1.6) * np.clip((dura - t) / 1.3, 0, 1)[:, None] ** 1.3
    y = np.tanh(y * 1.05) / np.tanh(1.05)
    y *= min(1, db(-1.2) / np.abs(y).max())
    with wave.open(str(salida), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((y * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    arma(sys.argv[1], float(sys.argv[2]), sys.argv[3])
