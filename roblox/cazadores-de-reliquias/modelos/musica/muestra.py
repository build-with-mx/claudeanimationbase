# -*- coding: utf-8 -*-
"""Arma sal/muestra_jefes.mp3: unos 22 s por jefe (la entrada y un trozo de la furia), con fundidos de 0.6 s."""
import json
import subprocess

import numpy as np

from taller_musica import SAL

JEFES = ["JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan",
         "JefeDragon", "JefeDios"]
F = 44100


def lee(nombre):
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", "%s/%s.ogg" % (SAL, nombre), "-f", "f32le", "-ac", "2",
                            "-ar", str(F), "-"], capture_output=True).stdout
    return np.frombuffer(crudo, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def funde(x, seg=0.6):
    k = int(seg * F)
    x = x.copy()
    r = np.linspace(0.0, 1.0, k)[:, None]
    x[:k] *= r
    x[-k:] *= r[::-1]
    return x


trozos = []
for nombre in JEFES:
    j = json.load(open("%s/%s.json" % (SAL, nombre)))
    x = lee(nombre)
    a = x[: int(8.0 * F)]                                  # golpe, cortina y arranque
    f0 = j["furia"]["entra"]
    b = x[int((f0 - 0.3) * F): int((f0 + 14.3) * F)]       # el golpe de furia y lo que sigue
    k = int(0.6 * F)
    a, b = funde(a, 0.6), funde(b, 0.6)
    a[:k] = x[:k]                                           # el golpe inicial entra sin fundido
    trozos += [a, b[: len(b)], np.zeros((int(0.4 * F), 2))]
todo = np.concatenate(trozos).astype(np.float32)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(F), "-i", "-",
                "-b:a", "192k", SAL + "/muestra_jefes.mp3"], input=todo.tobytes(), check=True)
print("muestra_jefes.mp3: %.1f s" % (len(todo) / F))
