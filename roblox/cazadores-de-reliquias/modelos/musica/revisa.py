# -*- coding: utf-8 -*-
"""Revisiones de la música ya hecha.  Uso:  python revisa.py [Nombre ...]   (sin nombres: todos)
Mide duración, volumen (LUFS) y pico real con ffmpeg, el corte del bucle, las notas de la
melodía contra el acorde, el registro de cada instrumento, el reparto de energía por bandas y
que los jefes sean distintos entre sí.  Dibuja sal/hoja.png (espectrograma + melodía)."""
import json
import math
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

from taller_musica import FS, OBRA, SAL, RANGOS, lee_wav, nombre

ORDEN = ["Refugio", "Ruinas", "Roja", "Nieve", "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra",
         "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios", "Victoria", "Reliquia", "Nivel", "Caida"]


def abre(nom):
    wav = os.path.join(OBRA, "_rev_" + nom + ".wav")
    ogg = os.path.join(SAL, nom + ".ogg")
    if not os.path.exists(wav) or os.path.getmtime(wav) < os.path.getmtime(ogg):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", ogg, "-c:a", "pcm_s16le", wav], check=True)
    return lee_wav(wav)


def mide_ffmpeg(nom):
    r = subprocess.run(["ffmpeg", "-nostats", "-i", os.path.join(SAL, nom + ".ogg"), "-filter_complex",
                        "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    fin = r[r.rfind("Summary:"):]
    i = float(re.search(r"I:\s+(-?[\d.]+) LUFS", fin).group(1))
    lra = float(re.search(r"LRA:\s+(-?[\d.]+) LU", fin).group(1))
    pico = float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", fin).group(1))
    return i, lra, pico


def corte(x, desde, hasta):
    """Compara los 200 ms alrededor de los dos puntos del bucle."""
    a, z, k = int(round(desde * FS)), int(round(hasta * FS)), int(0.1 * FS)
    if a - k < 0 or z + k > len(x):
        return None
    u, v = x[a - k:a + k].mean(axis=1), x[z - k:z + k].mean(axis=1)
    cor = float(np.corrcoef(u, v)[0, 1])
    nivel = 10 * math.log10((v ** 2).mean() / max((u ** 2).mean(), 1e-12))
    # salto justo en la costura comparado con lo normal entre muestras vecinas
    salto = abs(float(x[z - 1].mean() - x[a].mean()))
    normal = float(np.abs(np.diff(u)).mean()) + 1e-9
    # la envolvente (volumen cada 10 ms) también debe coincidir
    e1 = np.sqrt((x[a - k:a + k] ** 2).mean(axis=1).reshape(-1, 441).mean(axis=1))
    e2 = np.sqrt((x[z - k:z + k] ** 2).mean(axis=1).reshape(-1, 441).mean(axis=1))
    env = float(np.max(np.abs(20 * np.log10((e2 + 1e-5) / (e1 + 1e-5)))))
    return cor, nivel, salto / normal, env


def bandas(x):
    m = x.mean(axis=1)
    nn = 1 << 16
    pot = np.zeros(nn // 2 + 1)
    for i in range(0, len(m) - nn, nn // 2):
        pot += np.abs(np.fft.rfft(m[i:i + nn] * np.hanning(nn))) ** 2
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    lim = [0, 150, 400, 1500, 5000, 30000]
    tot = pot.sum() + 1e-12
    return [100 * pot[(f >= lim[i]) & (f < lim[i + 1])].sum() / tot for i in range(5)]


def silencios(x, desde=0.0):
    """Tramos de más de 0.7 s casi mudos (por debajo de -50 dB) dentro del tema."""
    k = int(0.05 * FS)
    e = np.sqrt((x[: len(x) // k * k] ** 2).mean(axis=1).reshape(-1, k).mean(axis=1))
    mudo = e < 10 ** (-50 / 20.0)
    sal, ini = [], None
    for i, b in enumerate(mudo):
        if b and ini is None:
            ini = i
        if (not b or i == len(mudo) - 1) and ini is not None:
            if (i - ini) * 0.05 > 0.7 and i < len(mudo) - 2 and ini * 0.05 >= desde:
                sal.append((round(ini * 0.05, 1), round(i * 0.05, 1)))
            ini = None
    return sal


def partitura(nom):
    r = os.path.join(OBRA, nom + ".partitura.json")
    return json.load(open(r)) if os.path.exists(r) else None


def disonancias(par):
    """Notas largas de la melodía en tiempo fuerte que no son del acorde y no resuelven por paso."""
    if not par or not par["melodia"] or not par["acordes"]:
        return None
    mel = [p for p in par["pistas"] if p["nombre"] == par["melodia"]][0]["notas"]
    ac = sorted(par["acordes"])
    malas, total = [], 0
    for i, (t, d, num, v) in enumerate(mel):
        if d < 0.3 or t > max(q[0] for q in ac) + 1.9:
            continue
        clases = None
        for (ta, cl) in ac:
            if ta <= t + 0.05:
                clases = cl
        if clases is None:
            continue
        fuerte = abs(t - round(t)) < 0.06 and d >= 0.95
        if not fuerte:
            continue
        total += 1
        if num % 12 in clases:
            continue
        sig = mel[i + 1] if i + 1 < len(mel) else None
        resuelve = False
        if sig and abs(sig[2] - num) <= 2 and sig[0] - (t + d) < 0.3:
            cl2 = clases
            for (ta, cl) in ac:
                if ta <= sig[0] + 0.05:
                    cl2 = cl
            resuelve = sig[2] % 12 in cl2
        if not resuelve or d > 2.05:
            malas.append("%s en pulso %.1f (dura %.1f)" % (nombre(num), t, d))
    return total, malas


def registros(par):
    fuera = []
    for p in par["pistas"]:
        if p["kit"]:
            continue
        r = RANGOS.get(p["prog"])
        notas = [x[2] for x in p["notas"]]
        if r is None:
            fuera.append("%s (prog %d) sin registro anotado" % (p["nombre"], p["prog"]))
            continue
        if min(notas) < r[0] or max(notas) > r[1]:
            fuera.append("%s: %s..%s fuera de %s..%s" % (p["nombre"], nombre(min(notas)), nombre(max(notas)),
                                                       nombre(r[0]), nombre(r[1])))
    return fuera


# ------------------------------------------------------------------ dibujo ----
def _color(v):
    """0..1 -> negro, morado, naranja, amarillo claro."""
    puntos = np.array([[0, 0, 4], [60, 15, 110], [180, 55, 85], [250, 150, 30], [252, 250, 190]], float)
    v = np.clip(v, 0, 1) * (len(puntos) - 1)
    i = np.minimum(v.astype(int), len(puntos) - 2)
    u = (v - i)[..., None]
    return (puntos[i] * (1 - u) + puntos[i + 1] * u).astype(np.uint8)


def dibuja(nom, ancho=1500, alto_e=130, alto_m=90):
    x = abre(nom).mean(axis=1)
    par = partitura(nom)
    meta = json.load(open(os.path.join(SAL, nom + ".json")))
    dur = len(x) / FS
    nn = 4096
    pos = np.linspace(0, max(1, len(x) - nn), ancho).astype(int)
    v = np.hanning(nn)
    xx = np.concatenate([x, np.zeros(nn)])
    esp = np.abs(np.fft.rfft(np.stack([xx[q:q + nn] * v for q in pos]), axis=1))
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    fr = 60 * (12000 / 60.0) ** (np.arange(alto_e) / (alto_e - 1.0))
    filas = []
    for i in range(alto_e):
        a, b = fr[i] * 0.97, fr[i] * 1.03 + 11
        filas.append(esp[:, (f >= a) & (f < b)].max(axis=1))
    img_e = 20 * np.log10(np.array(filas)[::-1] + 1e-6)
    img_e = (img_e - (img_e.max() - 75)) / 75.0
    lienzo = np.zeros((alto_e + alto_m + 18, ancho, 3), np.uint8)
    lienzo[18:18 + alto_e] = _color(img_e)
    lienzo[18 + alto_e:] = (18, 18, 26)
    im = Image.fromarray(lienzo)
    d = ImageDraw.Draw(im)
    if par:
        todas = [q for p in par["pistas"] if not p["kit"] for q in p["notas"]]
        mel = [p for p in par["pistas"] if p["nombre"] == par["melodia"]]
        if mel:
            nmin = min(q[2] for q in mel[0]["notas"]) - 14
            nmax = max(q[2] for q in mel[0]["notas"]) + 4
        else:
            nmin, nmax = 36, 96
        tempos = par["tempos"]

        def seg(pulso):
            s = 0.0
            for i, (b, pm) in enumerate(tempos):
                sig = tempos[i + 1][0] if i + 1 < len(tempos) else 1e9
                if pulso <= b:
                    break
                s += (min(pulso, sig) - b) * 60.0 / pm
            return s

        def y_de(num):
            return 18 + alto_e + alto_m - 2 - (num - nmin) / float(nmax - nmin) * (alto_m - 4)

        for p in par["pistas"]:
            if p["kit"]:
                continue
            es_mel = p["nombre"] == par["melodia"]
            if es_mel:
                continue
            for (t, du, num, vel) in p["notas"]:
                if nmin <= num <= nmax:
                    d.line([(seg(t) / dur * ancho, y_de(num)), (max(seg(t) / dur * ancho + 1, seg(t + du) / dur * ancho), y_de(num))],
                           fill=(60, 70, 95))
        for p in mel:
            for (t, du, num, vel) in p["notas"]:
                d.line([(seg(t) / dur * ancho, y_de(num)), (max(seg(t) / dur * ancho + 1, seg(t + du) / dur * ancho - 1), y_de(num))],
                       fill=(120, 255, 170), width=2)
    for s in range(0, int(dur) + 1, 10):
        d.line([(s / dur * ancho, 12), (s / dur * ancho, 18)], fill=(200, 200, 200))
        d.text((s / dur * ancho + 2, 2), str(s), fill=(170, 170, 170))
    marcas = []
    if "bucle" in meta:
        marcas += [(meta["bucle"][0], (90, 255, 90)), (meta["bucle"][1], (90, 255, 90))]
    if "furia" in meta:
        marcas += [(meta["furia"]["entra"], (255, 70, 70)), (meta["furia"]["bucle"][0], (255, 200, 60)),
                   (meta["furia"]["bucle"][1], (255, 200, 60))]
    for (s, col) in marcas:
        d.line([(s / dur * ancho, 18), (s / dur * ancho, 18 + alto_e + alto_m)], fill=col)
    d.text((ancho - 260, 2), "%s  %s  %.0f s" % (nom, meta.get("tono", ""), dur), fill=(255, 255, 255))
    return im


def revisa(nom, dibujar=True):
    meta = json.load(open(os.path.join(SAL, nom + ".json")))
    x = abre(nom)
    i, lra, pico = mide_ffmpeg(nom)
    tam = os.path.getsize(os.path.join(SAL, nom + ".ogg")) / 1e6
    print("== %s: %.1f s, %.1f LUFS (rango %.1f), pico real %.1f dB, %.2f MB, %s, %s ppm" % (
        nom, len(x) / FS, i, lra, pico, tam, meta.get("tono", "-"), meta.get("ppm", "-")))
    avisos = []
    es_jefe = nom.startswith("Jefe")
    if "bucle" in meta:
        obj = -13.0 if es_jefe else -15.0
        if abs(i - obj) > 1.0:
            avisos.append("volumen fuera de %.0f ±1" % obj)
    if pico > -1.0:
        avisos.append("pico real por encima de -1 dB")
    if tam > 4.0:
        avisos.append("pesa más de 4 MB")
    if abs(meta["dura"] - len(x) / FS) > 0.05:
        avisos.append("la duración del json no coincide")
    bucles = []
    if "bucle" in meta:
        bucles.append(("bucle", meta["bucle"]))
    if "furia" in meta:
        bucles.append(("furia", meta["furia"]["bucle"]))
    for (cual, (a, z)) in bucles:
        c = corte(x, a, z)
        if c is None:
            avisos.append(cual + ": puntos fuera del archivo")
            continue
        print("   %s %.3f -> %.3f (%.1f s): parecido %.3f, nivel %+.2f dB, salto %.1fx, envolvente ±%.1f dB" % (
            cual, a, z, z - a, c[0], c[1], c[2], c[3]))
        if c[0] < 0.6 or abs(c[1]) > 1.5 or c[2] > 6:
            avisos.append(cual + ": el corte no coincide bien")
    if es_jefe:
        m = np.abs(x).max(axis=1)
        t0 = float(np.argmax(m > 10 ** (-30 / 20.0))) / FS
        g = 10 * math.log10((x[: int(0.6 * FS)] ** 2).mean() / (x ** 2).mean())
        print("   golpe de entrada: empieza a los %.3f s; los primeros 0.6 s están %+.1f dB respecto al promedio" % (t0, g))
        if t0 > 0.03 or g < -3:
            avisos.append("el golpe de entrada no es inmediato o es flojo")
        if "furia" in meta:
            a = int(meta["furia"]["entra"] * FS)
            antes = 10 * math.log10((x[a:a + int(0.15 * FS)] ** 2).mean() / (x ** 2).mean() + 1e-9)
            print("   entrada de furia a los %.2f s: en ese instante el archivo está a %+.0f dB (silencio antes del golpe)" % (
                meta["furia"]["entra"], antes))
    b = bandas(x)
    print("   energía: <150 Hz %.0f%% | 150-400 %.0f%% | 400-1500 %.0f%% | 1.5-5 k %.0f%% | >5 k %.1f%%" % tuple(b))
    if b[0] > 38:
        avisos.append("demasiado grave por debajo de 150 Hz")
    if b[2] + b[3] < 25:
        avisos.append("pocos medios: se perderá en bocina chica")
    s = silencios(x)
    if s:
        avisos.append("silencios largos: %s" % s)
    r = os.path.join(OBRA, nom + ".mezcla.json")
    if os.path.exists(r):
        mz = json.load(open(r))
        txt = ["%s %+.0f" % (g, v["lufs_sobre_180"] - mz["_mezcla_sobre_180"]) for g, v in mz.items()
               if isinstance(v, dict) and g in ("bajo", "tambores", "tambor", "percusion", "golpes")]
        print("   con pasa-altas de 180 Hz (bocina de celular), respecto a la mezcla: " + ", ".join(txt))
        for g, v in mz.items():
            if isinstance(v, dict) and g == "bajo" and v["lufs_sobre_180"] - mz["_mezcla_sobre_180"] < -17:
                avisos.append("el bajo casi desaparece en bocina chica")
        if mz.get("_secciones"):
            print("   volumen por sección (dB):  %-10s" % "" + " ".join("%6s" % q[:6] for q in mz["_secciones"]))
            for g, v in list(mz.items()) + [("TOTAL", {"secciones": mz["_total"]})]:
                if isinstance(v, dict) and "secciones" in v:
                    print("      %-18s %s" % (g, " ".join("%6s" % ("." if q < -70 else "%.0f" % q) for q in v["secciones"])))
    par = partitura(nom)
    if par:
        dz = disonancias(par)
        if dz:
            print("   melodía: %d notas largas en tiempo fuerte, %d dudosas %s" % (dz[0], len(dz[1]), dz[1][:8]))
        fr = registros(par)
        if fr:
            avisos.append("registro: " + "; ".join(fr))
    for a in avisos:
        print("   AVISO: " + a)
    if dibujar:
        dibuja(nom).save(os.path.join(OBRA, "hoja_" + nom + ".png"))
    return avisos


def jefes_distintos(nombres):
    datos = {}
    for nom in nombres:
        par = partitura(nom)
        if not par:
            continue
        mel = [p for p in par["pistas"] if p["nombre"] == par["melodia"]]
        inter = set()
        if mel:
            ns = [q[2] for q in mel[0]["notas"]]
            ds = [ns[i + 1] - ns[i] for i in range(len(ns) - 1)]
            inter = set(tuple(ds[i:i + 5]) for i in range(len(ds) - 4))
        datos[nom] = dict(tono=par["tono"], ppm=par["tempos"][0][1], compas=par["compas"],
                          inst=set((p["prog"], p["banco"]) for p in par["pistas"] if not p["kit"]), inter=inter)
    print("== ¿Son distintos los jefes?")
    for nom, d in datos.items():
        print("   %-13s %-26s %5.0f ppm  compás de %.1f pulsos  %d instrumentos" % (
            nom, d["tono"], d["ppm"], d["compas"], len(d["inst"])))
    ns = list(datos)
    for i in range(len(ns)):
        for j in range(i + 1, len(ns)):
            a, b = datos[ns[i]], datos[ns[j]]
            jac = len(a["inst"] & b["inst"]) / float(len(a["inst"] | b["inst"]))
            com = len(a["inter"] & b["inter"])
            prob = []
            if a["tono"].split()[0:2] == b["tono"].split()[0:2]:
                prob.append("mismo tono")
            if abs(a["ppm"] - b["ppm"]) < 3 and a["compas"] == b["compas"]:
                prob.append("mismo pulso y compás")
            if jac > 0.7:
                prob.append("instrumentos casi iguales (%.0f%%)" % (100 * jac))
            if com > 0:
                prob.append("%d giros de 6 notas en común" % com)
            if prob:
                print("   AVISO %s / %s: %s" % (ns[i], ns[j], ", ".join(prob)))


if __name__ == "__main__":
    pedidos = sys.argv[1:]
    hechos = [q for q in ORDEN if os.path.exists(os.path.join(SAL, q + ".ogg"))]
    cuales = [q for q in hechos if not pedidos or q in pedidos]
    for nom in cuales:
        revisa(nom)
    if not pedidos:
        jefes_distintos([q for q in hechos if q.startswith("Jefe")])
        ims = [Image.open(os.path.join(OBRA, "hoja_" + q + ".png")) for q in hechos]
        hoja = Image.new("RGB", (ims[0].width, sum(i.height + 4 for i in ims)), (0, 0, 0))
        y = 0
        for im in ims:
            hoja.paste(im, (0, y))
            y += im.height + 4
        hoja.save(os.path.join(SAL, "hoja.png"))
        print("hoja: sal/hoja.png")
