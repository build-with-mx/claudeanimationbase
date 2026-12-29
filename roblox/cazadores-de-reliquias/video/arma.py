#!/usr/bin/env python3
"""Arma el video: junta las tomas ya suavizadas (calma.py) con sus letreros, el logo y la música.

    python3 roblox/cazadores-de-reliquias/video/arma.py salida.mp4 es grabacion.wav [prueba]

Idiomas: es, en, pt. `grabacion.wav` es la canción del guion tocada por modelos/musica. `prueba` = a la mitad de tamaño y rápido.
"""
import math
import os
import subprocess
import sys

from PIL import Image, ImageEnhance

from guion import ALTO, ANCHO, ANTES, CALMA, COLOR, CPS, LETREROS, LISTA, RAIZ, TRABAJO
from letras import rotulo
from musica import arma as arma_musica

NEGRO = Image.new("RGB", (ANCHO, ALTO), (0, 0, 0))


def cabe(t, ancho, k):
    """La letra más grande (hasta k) con la que `t` cabe en `ancho`."""
    while k > 1 and (len(t) * 16 + 16) * k > ancho:
        k -= 1
    return k


def llega(x):
    """De 0 a 1, rápido al principio y suave al final."""
    return 1 - (1 - min(1, max(0, x))) ** 3


def pon(im, r, cx, cy, escala=1.0, alfa=1.0):
    if escala != 1:
        r = r.resize((max(1, round(r.size[0] * escala)), max(1, round(r.size[1] * escala))), Image.NEAREST)
    if alfa < 1:
        r = r.copy()
        r.putalpha(r.getchannel("A").point(lambda v: int(v * alfa)))
    im.paste(r, (round(cx - r.size[0] / 2), round(cy - r.size[1] / 2)), r)


def main():
    salida, idioma, grabacion, prueba = sys.argv[1], sys.argv[2], sys.argv[3], "prueba" in sys.argv
    dice = LETREROS[idioma]
    titulos, chicos, nombres = {}, {}, {}
    for q in {x[2] for x in LISTA if x[2]}:
        k = min(cabe(t, 1000, 7) for t in dice[q])
        titulos[q] = [rotulo(t, k) for t in dice[q]]
        chicos[q] = rotulo(" ".join(dice[q]), cabe(" ".join(dice[q]), 1000, 3))
    for q in {x[3] for x in LISTA if x[3]}:
        nombres[q] = rotulo(dice["n"][q], cabe(dice["n"][q], 980, 4), COLOR[q])
    logo = Image.open(RAIZ / ".herramientas/imagenes/PortadaTitulo.png").convert("RGBA")
    logo = logo.resize((round(logo.size[0] * 1.12), round(logo.size[1] * 1.12)), Image.LANCZOS)
    total = sum(x[1] for x in LISTA)
    n = round(total * CPS)
    audio = TRABAJO / "cancion.wav"
    arma_musica(audio, total, grabacion)
    w, h = (540, 960) if prueba else (ANCHO, ALTO)
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(CPS), "-i", "-",
                           "-i", str(audio), "-c:v", "libx264", "-crf", "24" if prueba else "22", "-preset", "veryfast" if prueba else "slow",
                           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", salida], stdin=subprocess.PIPE)
    ini, cual, antes, desde = 0.0, 0, None, 0.0
    for f in range(n):
        t = f / CPS
        while cual + 1 < len(LISTA) and t >= ini + LISTA[cual][1] - 1e-6:
            ini += LISTA[cual][1]
            cual += 1
        toma, dura, titulo, nombre, op = LISTA[cual]
        u, cierre = t - ini, "fin" in op
        if titulo != antes:
            antes, desde = titulo, t
        xs = sorted((CALMA / toma).glob("*.png"))
        im = Image.open(xs[min(len(xs) - 1, int(u / dura * len(xs) + 1e-6))]).convert("RGB")
        if toma == "C_aut":     # la Fundición es oscura: un poco más de vida
            im = ImageEnhance.Color(ImageEnhance.Contrast(im).enhance(1.1)).enhance(1.15)
        # desde que entra la música, cada corte llega con un empujón
        empuje = 0 if cierre or t < ANTES - 0.01 else (0.03 if op.get("chico") and toma[0] == "C" else 0.06) * (1 - llega(u / 0.2))
        aw, ah = im.size
        if empuje > 0:
            cw, ch = aw / (1 + empuje), ah / (1 + empuje)
            im = im.crop((round((aw - cw) / 2), round((ah - ch) / 2), round((aw + cw) / 2), round((ah + ch) / 2)))
        im = im.resize((ANCHO, ALTO), Image.BILINEAR if empuje > 0 else Image.NEAREST)
        a = t - desde
        if titulo and op.get("chico"):
            pon(im, chicos[titulo], ANCHO / 2, 245)
        elif titulo:
            r = titulos[titulo]
            for i, q in enumerate(r):
                x = llega((a - 0.09 * i - (0.5 if cierre else 0)) / 0.18)
                if x > 0:
                    pon(im, q, ANCHO / 2, 628 if cierre else 330 + i * r[0].size[1] * 0.86, 0.6 + 0.4 * x + 0.1 * math.sin(x * math.pi), x)
        if cierre:
            x = llega(u / 0.35)
            pon(im, logo, ANCHO / 2, 352 - 60 * (1 - x), 0.8 + 0.2 * x, x)
        elif nombre:
            pon(im, nombres[nombre], ANCHO / 2, 1395, 0.75 + 0.25 * llega(u / 0.1))    # (más abajo van los botones de TikTok)
        if t > total - 0.35:
            im = Image.blend(im, NEGRO, (t - total + 0.35) / 0.35 * 0.9)
        ff.stdin.write((im.resize((w, h), Image.BILINEAR) if prueba else im).tobytes())
    ff.stdin.close()
    ff.wait()
    print(f"{salida}: {total:.1f} s, {os.path.getsize(salida) / 1e6:.0f} MB")


main()
