#!/usr/bin/env python3
"""Le quita el parpadeo a las tomas (subidas y bajadas de luz muy seguidas) sin tocar los colores ni el movimiento, y las estira a los cuadros
que les tocan en el video (cámara lenta, si se filmaron menos). Busca sola cuánto hace falta para que en ningún segundo haya más de TOPE
destellos. Las tomas listas quedan en .herramientas/video/calma/<toma>/.

    python3 roblox/cazadores-de-reliquias/video/calma.py [tope=2.5]
"""
import shutil
import sys

import numpy as np
from PIL import Image

from destellos import alternos, luz, por_segundo
from guion import CALMA, CPS, LISTA, cuadros_de

TOPE = float(sys.argv[1]) if len(sys.argv) > 1 else 2.5    # (un poco menos de 3: los letreros y los cortes también cuentan)
W, H = 54, 96


def lineal(v):
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def pantalla(l):
    return np.where(l <= 0.0031308, l * 12.92, 1.055 * np.maximum(l, 1e-9) ** (1 / 2.4) - 0.055)


def lee(p):
    return np.asarray(Image.open(p).convert("RGB"))


def suaviza(a, s, eje):
    r = max(1, int(3 * s))
    k = np.exp(-(np.arange(-r, r + 1) / s) ** 2 / 2)
    k /= k.sum()
    m = [(0, 0)] * a.ndim
    m[eje] = (r, r)
    b = np.pad(a, m, mode="symmetric" if a.shape[eje] > r else "edge")
    return np.apply_along_axis(lambda x: np.convolve(x, k, "valid"), eje, b)


def estira(x, p):
    """Los cuadros en las posiciones `p` (con decimales: mezcla el de antes con el que sigue)."""
    a = np.floor(p).astype(int)
    b = np.minimum(a + 1, len(x) - 1)
    q = (p - a).reshape((-1,) + (1,) * (x.ndim - 1)).astype(np.float32)
    return x[a] * (1 - q) + x[b] * q


def barrido(x, m):
    """Mezcla cada cuadro con sus vecinos, como el barrido de una cámara de cine. m: de 0 (nada) a 1 (tres cuadros)."""
    if m <= 0:
        return x
    p = np.concatenate([x[:1], x, x[-1:]])
    return x * (1 - m) + (p[:-2] + p[1:-1] + p[2:]) / 3 * m


class Toma:
    def __init__(self, nombre, dura, op):
        self.nombre, self.dura, self.archivos = nombre, dura, cuadros_de(nombre, op)
        if not self.archivos:
            sys.exit(f"Falta filmar {nombre}: corre filma.py {nombre}")
        self.p = np.linspace(0, len(self.archivos) - 1, max(2, round(dura * CPS)))
        chicos = [luz(np.asarray(Image.open(q).convert("RGB").resize((W, H), Image.BOX))) for q in self.archivos]
        self.crudo = estira(np.stack(chicos), self.p)
        self.tope, self.mezcla = 0.16, 0.0          # cuánto puede apartarse la luz de su promedio, y cuánto barrido lleva
        self.prepara()

    def prepara(self):
        self.luz = barrido(self.crudo, self.mezcla)
        self.zonas = suaviza(suaviza(self.luz, 2, 1), 2, 2)
        self.media = suaviza(self.zonas, 6.5, 0)

    def gana(self):
        """Por cuánto se multiplica la luz de cada zona en cada cuadro."""
        d = self.zonas - self.media
        return (self.media + self.tope * np.tanh(d / self.tope) + 0.02) / (self.zonas + 0.02)

    def calma(self):
        """Un paso más de suavizado."""
        if self.mezcla < 1:
            self.mezcla += 0.5
            self.prepara()
        else:
            self.tope = max(0.035, self.tope * 0.82)

    def guarda(self):
        carpeta = CALMA / self.nombre
        carpeta.mkdir(parents=True)
        g = self.gana()
        todo = barrido(estira(np.stack([lineal(lee(p) / 255).astype(np.float32) for p in self.archivos]), self.p), self.mezcla)
        alto, ancho = todo.shape[1:3]
        for k, v in enumerate(todo):
            m = np.asarray(Image.fromarray(g[k].astype(np.float32), "F").resize((ancho, alto), Image.BICUBIC))[..., None]
            o = v * m
            mx = np.maximum(o.max(2, keepdims=True), 1e-6)
            o = np.where(mx > 1, o / mx + (1 - 1 / mx) * 0.35 * (1 - o / mx), o)    # lo que se pasa se aclara, no se quema
            Image.fromarray((np.clip(pantalla(np.clip(o, 0, 1)), 0, 1) * 255 + 0.5).astype(np.uint8)).save(carpeta / f"{k:03d}.png", compress_level=1)


def main():
    tomas = [Toma(n, dura, op) for n, dura, _, _, op in LISTA]
    # qué cuadro de qué toma sale en cada momento
    linea, i, ini = [], 0, np.cumsum([0] + [t.dura for t in tomas])
    for f in range(round(ini[-1] * CPS)):
        while i + 1 < len(tomas) and f / CPS >= ini[i + 1] - 1e-6:
            i += 1
        n = len(tomas[i].p)
        linea.append((i, min(n - 1, int((f / CPS - ini[i]) / tomas[i].dura * n + 1e-6))))
    for _ in range(40):
        g = [t.gana() for t in tomas]
        alt = alternos([tomas[a].luz[b] * g[a][b] for a, b in linea])
        cuenta = por_segundo(alt, len(linea))
        if max(cuenta) <= TOPE:
            break
        # se calman las tomas con un cambio dentro de algún segundo que se pasa (los cortes no cuentan: son del montaje)
        for a in {linea[f][0] for f, _ in alt if linea[f][0] == linea[max(0, f - 1)][0] and max(cuenta[max(0, f - CPS + 1):f + 1]) > TOPE}:
            tomas[a].calma()
    print(f"Peor segundo: {max(cuenta):.1f} destellos (tope {TOPE}).", "Suavizadas:", ", ".join(t.nombre for t in tomas if t.mezcla) or "ninguna")
    shutil.rmtree(CALMA, ignore_errors=True)
    for t in tomas:
        t.guarda()


main()
