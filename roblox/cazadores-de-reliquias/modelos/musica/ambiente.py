"""Sonidos que se repiten sin fin y sin que se note la costura: por ahora, la cascada del acueducto.

    python ambiente.py <carpeta de salida>

Todo se hace en círculo (el ruido nace de sus frecuencias, y lo que se pasa del final vuelve a entrar por el principio), así que el último
instante embona con el primero.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

FS = 44100


def ruido(n, forma, semilla):
    """Ruido que se repite cada `n` muestras; `forma(hz)` dice qué tanto hay de cada frecuencia."""
    r = np.random.default_rng(semilla)
    hz = np.fft.rfftfreq(n, 1 / FS)
    return np.fft.irfft(forma(np.maximum(hz, FS / n / 2)) * np.exp(2j * np.pi * r.random(len(hz))), n)


def vaiven(n, hasta, cuanto, semilla):
    """Sube y baja al azar, despacio (hasta `hasta` veces por segundo), alrededor de 1."""
    x = ruido(n, lambda f: ((f > 0.9 * FS / n) & (f < hasta)) * 1.0, semilla)
    return 1 + cuanto * x / x.std()


def cascada(dura=9.0):
    n = int(dura * FS)
    bandas = [(50, 160, 0.9), (160, 420, 1.0), (420, 1000, 0.95), (1000, 2200, 0.72), (2200, 4500, 0.46), (4500, 9000, 0.24), (9000, 15000, 0.1)]
    x = np.zeros(n)
    for i, (a, b, k) in enumerate(bandas):  # cada banda respira por su cuenta: por eso no suena a radio descompuesto
        s = ruido(n, lambda f: np.where((f >= a) & (f < b), 1 / np.sqrt(f), 0), 30 + i)
        x += k * s / s.std() * vaiven(n, 0.8 + i * 0.7, 0.13 + 0.02 * i, 60 + i)
    r = np.random.default_rng(9)
    for _ in range(int(dura * 170)):  # gorgoteo: burbujas que revientan, cada una un silbidito que sube
        f0, d = float(np.exp(r.uniform(np.log(320), np.log(1900)))), r.uniform(0.012, 0.05)
        t = np.arange(int(d * 4 * FS)) / FS
        g = np.sin(2 * np.pi * (f0 * t + f0 * r.uniform(0.6, 2.4) * t * t)) * np.exp(-t / d) * np.minimum(1, t / 0.0015)
        i = int(r.integers(n))
        x[(i + np.arange(len(g))) % n] += g * r.uniform(0.15, 0.95) * (520 / f0) ** 0.3
    x = np.tanh(x / x.std() * 0.42)
    return x / np.abs(x).max() * 0.72


def main():
    sal = Path(sys.argv[1])
    sal.mkdir(parents=True, exist_ok=True)
    for nombre, x in (("Cascada", cascada()),):
        crudo = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(FS), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(sal / f"{nombre}.ogg")], input=crudo, check=True)
        (sal / f"{nombre}.json").write_text(json.dumps({"dura": round(len(x) / FS, 3)}))
        print(nombre, f"{len(x) / FS:.2f} s, {(sal / f'{nombre}.ogg').stat().st_size // 1024} KB, media {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")


if __name__ == "__main__":
    main()
