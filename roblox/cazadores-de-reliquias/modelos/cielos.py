# -*- coding: utf-8 -*-
"""Cielos, astros y partículas de «Cazadores de Reliquias» (numpy + PIL, sin 3D).

Uso:  ../blender/venv/bin/python cielos.py [ruinas|selva|guerra|sangre|alba|fundicion|nido|abismo|cima|astros|particulas|agua|todo]

Convención de caras (la oficial de Roblox, vista desde adentro): girando a la
derecha Lf -> Bk -> Rt -> Ft -> Lf; Up se pega arriba de Lf sin girar; Dn abajo.
Todo se pinta como función de la DIRECCIÓN 3D de cada cuadrito, así que las
costuras no existen por construcción; los sellos (islas, pájaros, estrellas
grandes, brasas) se pegan en cuadritos de una sola cara, lejos de los bordes.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAL = os.path.join(AQUI, "imagenes")
os.makedirs(SAL, exist_ok=True)

N = 256                      # cuadritos por cara
K = N / (math.pi / 2)        # cuadritos por radián en el centro de una cara
G = math.pi / 180
CARAS = ["Lf", "Bk", "Rt", "Ft", "Up", "Dn"]
ARRIBA = np.array([0.0, 1.0, 0.0])
BAYER = np.array([[0.125, 0.625], [0.875, 0.375]])


def hx(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float64)


def mezcla(a, b, t):
    return np.asarray(a, dtype=np.float64) * (1 - t) + np.asarray(b, dtype=np.float64) * t


def frente(az):
    return np.array([math.cos(az), 0.0, math.sin(az)])


def derecha(az):
    return np.array([-math.sin(az), 0.0, math.cos(az)])


def direccion(az, el):
    return frente(az) * math.cos(el) + ARRIBA * math.sin(el)


def dirs_cara(cara, n=N):
    """Dirección (sin normalizar -> normalizada) de cada cuadrito de una cara."""
    c = (np.arange(n) + 0.5) / n * 2 - 1
    u, v = np.meshgrid(c, c)          # u a la derecha, v hacia abajo
    f0, r0 = frente(0), derecha(0)
    if cara in ("Lf", "Bk", "Rt", "Ft"):
        az = {"Lf": 0, "Bk": 90, "Rt": 180, "Ft": 270}[cara] * G
        d = frente(az)[None, None] + u[..., None] * derecha(az) - v[..., None] * ARRIBA
    elif cara == "Up":
        d = ARRIBA[None, None] + u[..., None] * r0 + v[..., None] * f0
    else:
        d = -ARRIBA[None, None] + u[..., None] * r0 - v[..., None] * f0
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def buscar(d, n=N):
    """Dirección -> (índice de cara, x, y) en cuadritos. Inversa de dirs_cara."""
    d = np.asarray(d)
    x, y, z = d[..., 0], d[..., 1], d[..., 2]
    ax, ay, az = np.abs(x), np.abs(y), np.abs(z)
    cara = np.zeros(d.shape[:-1], dtype=np.int64)
    u = np.zeros(d.shape[:-1])
    v = np.zeros(d.shape[:-1])
    lados = (ay <= ax) & (ay <= az) | ((ay < np.maximum(ax, az)))
    lados = ay < np.maximum(ax, az)
    # Lf: frente +x, derecha +z
    m = lados & (ax >= az) & (x > 0)
    cara[m] = 0; u[m] = z[m] / x[m]; v[m] = -y[m] / x[m]
    # Bk: frente +z, derecha -x
    m = lados & (az > ax) & (z > 0)
    cara[m] = 1; u[m] = -x[m] / z[m]; v[m] = -y[m] / z[m]
    # Rt: frente -x, derecha -z
    m = lados & (ax >= az) & (x <= 0)
    cara[m] = 2; u[m] = -z[m] / -x[m]; v[m] = -y[m] / -x[m]
    # Ft: frente -z, derecha +x
    m = lados & (az > ax) & (z <= 0)
    cara[m] = 3; u[m] = x[m] / -z[m]; v[m] = -y[m] / -z[m]
    m = (~lados) & (y > 0)
    cara[m] = 4; u[m] = z[m] / y[m]; v[m] = x[m] / y[m]
    m = (~lados) & (y <= 0)
    cara[m] = 5; u[m] = z[m] / -y[m]; v[m] = -x[m] / -y[m]
    px = np.clip(((u + 1) / 2 * n).astype(np.int64), 0, n - 1)
    py = np.clip(((v + 1) / 2 * n).astype(np.int64), 0, n - 1)
    return cara, px, py


class Lienzo:
    """Las 5 caras grandes juntas (o la de abajo sola) como lista plana de cuadritos."""

    def __init__(self, caras, n):
        self.caras = caras
        self.n = n
        self.D = np.concatenate([dirs_cara(c, n).reshape(-1, 3) for c in caras])
        c = np.arange(n)
        px, py = np.meshgrid(c, c)
        self.px = np.tile(px.reshape(-1), len(caras))
        self.py = np.tile(py.reshape(-1), len(caras))
        self.el = np.arcsin(np.clip(self.D[:, 1], -1, 1)) / G      # grados
        self.az = np.arctan2(self.D[:, 2], self.D[:, 0]) / G       # grados (-180..180)
        self.bayer = BAYER[self.py % 2, self.px % 2]
        self.rgb = np.zeros((len(self.D), 3), dtype=np.float64)

    def cara(self, nombre):
        i = self.caras.index(nombre)
        return self.rgb.reshape(len(self.caras), self.n, self.n, 3)[i]

    def angulo_a(self, v):
        return np.arccos(np.clip(self.D @ v, -1, 1)) / G


def bandas(L, el_ef, paradas, ancho=1.3):
    """Degradado en bandas escalonadas con un poco de tramado en cada cambio."""
    ini = np.array([p[0] for p in paradas], dtype=np.float64)
    col = np.array([hx(p[1]) for p in paradas])
    i = np.searchsorted(ini, el_ef + (L.bayer - 0.5) * ancho, side="right") - 1
    return col[np.clip(i, 0, len(col) - 1)]


# ----------------------------------------------------------------------------
# Nubes de racimo: unión de bolitas pintada de atrás hacia adelante, con
# sombreado escalonado por bolita (medias lunas), panza oscura y orilla de luz.
# ----------------------------------------------------------------------------
class Nube:
    def __init__(self, az, el, bolas, luz, paleta, base=True, alto=None, tapa=True,
                 orilla=True, quita=0.17, enc=0.13, z1=0.17, z2=0.40):
        self.az, self.el = az * G, el * G
        self.bolas = bolas              # (x, y, rx, ry, tmax)
        lx, ly = luz
        m = math.hypot(lx, ly)
        self.luz = (lx / m, ly / m)
        self.paleta = np.array([np.asarray(p, dtype=np.float64) for p in paleta])
        self.base = base
        self.alto = alto if alto else max(b[1] + b[3] for b in bolas)
        self.tapa = tapa
        self.orilla = orilla
        self.quita, self.enc = quita, enc
        self.z1, self.z2 = z1, z2
        self.cosm = math.cos(self.el + 0.5 * self.alto / K)
        xs = [b[0] - b[2] for b in bolas] + [b[0] + b[2] for b in bolas]
        ys = [b[1] - b[3] for b in bolas] + [b[1] + b[3] for b in bolas]
        self.caja = (min(xs) - 3, max(xs) + 3, min(ys) - 3, max(ys) + 3)

    def local(self, D):
        """Coordenadas del dibujo en cuadritos: X a lo largo del horizonte, Y = altura.
        Las bases planas siguen una altura constante y se ven horizontales desde donde mires."""
        el = np.arcsin(np.clip(D[:, 1], -1, 1))
        az = np.arctan2(D[:, 2], D[:, 0])
        da = (az - self.az + math.pi) % (2 * math.pi) - math.pi
        X = da * self.cosm * K
        Y = (el - self.el) * K
        x0, x1, y0, y1 = self.caja
        ok = (X > x0) & (X < x1) & (Y > y0) & (Y < y1) & (el < 84 * G)
        return X, Y, ok

    def borde_base(self, X):
        if not self.base:
            return np.full_like(X, -1e9)
        # base plana con escaloncitos largos
        return np.floor(1.0 + 1.1 * np.sin(X * 0.11 + self.az * 7) + 0.7 * np.sin(X * 0.043 + self.az * 3))

    def tono(self, X, Y, solo_mascara=False):
        t = np.full(X.shape, -1, dtype=np.int64)
        lx, ly = self.luz
        for bola in self.bolas:
            x, y, rx, ry, tmax = bola[:5]
            if len(bola) > 5:
                lx, ly = bola[5], bola[6]
            dx = (X - x) / rx
            dy = (Y - y) / ry
            ins = dx * dx + dy * dy < 1
            if not ins.any():
                continue
            if solo_mascara:
                t[ins] = 1
                continue
            tb = np.full(X.shape, min(3, tmax) - 1, dtype=np.int64)      # media luna de sombra
            ex = dx - self.quita * lx
            ey = dy - self.quita * ly
            tb[ex * ex + ey * ey < (1 - self.enc) ** 2] = min(3, tmax)   # lado iluminado
            if tmax >= 4:
                ex = dx - 0.60 * lx
                ey = dy - 0.60 * ly
                tb[ex * ex + ey * ey < 0.44 ** 2] = 4                   # brillo de la cima
            t[ins] = tb[ins]
        t[Y < self.borde_base(X)] = -1
        return t

    def pinta(self, L):
        X, Y, ok = self.local(L.D)
        idx = np.nonzero(ok)[0]
        if len(idx) == 0:
            return
        X, Y = X[idx], Y[idx]
        t = self.tono(X, Y)
        d = t >= 0
        top = len(self.paleta) - 1
        if self.tapa == "abajo":
            H = self.alto
            ond = 0.06 * H * np.abs(np.sin(X * math.pi / (0.5 * H) + self.az * 5))
            t2 = t + (Y - ond < self.z2 * H) + (Y - ond < self.z1 * H)
            t = np.where(d, np.minimum(t2, top - 2), t)
        elif self.tapa:
            H = self.alto
            p = 0.62 * H
            ond = 0.07 * H * np.abs(np.sin(X * math.pi / p + self.az * 5)) \
                + 0.035 * H * np.abs(np.sin(X * math.pi / (0.37 * p) + self.az * 2))
            z = Y - ond
            baja = np.zeros(X.shape, dtype=np.int64)
            baja[z < self.z2 * H] = 1
            baja[z < self.z1 * H] = 2
            t2 = np.maximum(t - baja, np.where(baja == 2, 1, 0))
            t2 = np.where(Y < 0.03 * H + 1.6 + 0.3 * ond, 0, t2)
            t = np.where(d, t2, t)
        if self.orilla == "brasa":
            # orilla al rojo vivo del lado de la luz: dos pasos (tono más alto y el siguiente)
            lx, ly = self.luz
            f1 = self.tono(X + 1.2 * lx, Y + 1.2 * ly, True) < 0
            f2 = self.tono(X + 2.6 * lx, Y + 2.6 * ly, True) < 0
            f3 = self.tono(X + 4.4 * lx, Y + 4.4 * ly, True) < 0
            t = np.where(f3 & d, np.maximum(t, top - 2), t)
            t = np.where(f2 & d, top - 1, t)
            t = np.where(f1 & d, top, t)
        elif self.orilla:
            lx, ly = self.luz
            sx = 1.0 if lx > 0.25 else (-1.0 if lx < -0.25 else 0.0)
            fuera = self.tono(X + sx, Y + 1.0, True) < 0
            fuera |= self.tono(X, Y + 1.0, True) < 0
            arriba = Y > self.z1 * self.alto if self.tapa else np.ones_like(fuera)
            t = np.where(fuera & d & arriba, np.minimum(t + 1, top), t)
            # orilla de sombra por abajo, del lado contrario a la luz
            fuera2 = self.tono(X - sx, Y - 1.0, True) < 0
            t = np.where(fuera2 & d & ~fuera, np.maximum(t - 1, 0), t)
        L.rgb[idx[d]] = self.paleta[np.clip(t[d], 0, top)]


def cumulo(rng, W, H, sesgo=0.0, rmin=4.0, lobulos=None):
    """Racimo con base plana: lista de bolitas (x, y, rx, ry, tmax) de atrás hacia adelante."""
    n = lobulos or (3 if W / H > 2.0 else 2)
    pos = np.linspace(-0.5, 0.5, n + 2)[1:-1] * W * 0.92
    pos = pos + rng.uniform(-0.04, 0.04, n) * W
    ppal = int(np.argmin(np.abs(pos - sesgo * 0.3 * W)))
    lob = []
    for i in range(n):
        dist = abs(i - ppal)
        h = H if dist == 0 else H * rng.uniform(0.50, 0.72) * (0.8 ** (dist - 1))
        w = W / n * (0.80 if dist == 0 else 0.66)
        lob.append((pos[i], w, h))

    def env(x):
        e = 0.0
        for (xc, w, h) in lob:
            q = 1 - ((x - xc) / w) ** 2
            if q > 0:
                e = max(e, h * q ** 0.55)
        return e

    bolas = []
    for (xc, w, h) in lob:                      # cuerpo: elipses anchas al fondo
        bolas.append((xc, 0.0, w * 0.95, h * 0.62, 3))
    bot = []
    cont = []                                   # contorno: bolitas cuya cima toca el perfil
    x = -0.5 * W
    while x < 0.5 * W:
        e = env(x)
        if e > 0.10 * H:
            r = max(rmin, rng.uniform(0.16, 0.27) * H * (0.5 + 0.5 * e / H))
            cima = e * rng.uniform(0.88, 1.03)
            y = max(cima - r, r * 0.2)
            cont.append((x, y, r * rng.uniform(1.0, 1.18), r, 4))
            if r > 1.6 * rmin and rng.random() < 0.75:      # botoncito que asoma detrás
                th = rng.uniform(35, 145) * G
                rb = r * rng.uniform(0.38, 0.52)
                bot.append((x + 0.92 * r * math.cos(th), y + 0.92 * r * math.sin(th), rb, rb, 4))
            x += r * rng.uniform(0.8, 1.25)
        else:
            x += rmin * 0.7
    cont.sort(key=lambda b: -b[1])
    bolas += bot + cont
    fr = []                                     # frente: bultos grandes a media altura
    nf = max(2, int(round(W / (0.5 * H))))
    xs = np.linspace(-0.36 * W, 0.36 * W, nf) + rng.uniform(-0.05, 0.05, nf) * W
    for x in xs:
        e = env(x)
        if e < 0.3 * H:
            continue
        r = max(rmin, rng.uniform(0.22, 0.32) * H * (0.55 + 0.45 * e / H))
        y = e * rng.uniform(0.34, 0.56)
        fr.append((x, y, r * rng.uniform(1.1, 1.4), r, 3))
    fr.sort(key=lambda b: -b[1])
    bolas += fr
    return bolas


# ----------------------------------------------------------------------------
# Guardado, cámara y prueba de costuras
# ----------------------------------------------------------------------------
def guardar_cielo(nombre, L, Ldn):
    caras = {}
    for c in CARAS[:5]:
        a = np.clip(L.cara(c), 0, 255).astype(np.uint8)
        caras[c] = a
        Image.fromarray(a).resize((1024, 1024), Image.NEAREST).save(
            os.path.join(SAL, "Cielo%s_%s.png" % (nombre, c)), optimize=True)
    dn = np.clip(Ldn.cara("Dn"), 0, 255).astype(np.uint8)
    Image.fromarray(dn).resize((256, 256), Image.NEAREST).save(
        os.path.join(SAL, "Cielo%s_Dn.png" % nombre), optimize=True)
    caras["Dn"] = np.asarray(Image.fromarray(dn).resize((N, N), Image.NEAREST))
    return np.stack([caras[c] for c in CARAS])


def vista(cubo, az, cab, ancho=1280, alto=720, fov=70.0, risco=None):
    """Camarita: mira hacia az (grados) con cabeceo cab; fov vertical como Roblox."""
    az, cab = az * G, cab * G
    f = direccion(az, cab)
    r = derecha(az)
    u = np.cross(r, f)
    if u[1] < 0:
        u = -u
    t = math.tan(fov * G / 2)
    xs = (np.arange(ancho) + 0.5 - ancho / 2) / (alto / 2) * t
    ys = -(np.arange(alto) + 0.5 - alto / 2) / (alto / 2) * t
    X, Y = np.meshgrid(xs, ys)
    d = f[None, None] + X[..., None] * r + Y[..., None] * u
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    c, px, py = buscar(d)
    img = cubo[c, py, px].copy()
    if risco is not None:
        el = np.arcsin(d[..., 1]) / G
        a = np.arctan2(d[..., 2], d[..., 0]) / G
        h = 13 + 1.5 * np.sign(np.sin(a * G * 9)) * (np.sin(a * G * 23) > 0.2)
        img[el < h] = risco
    return img


def panorama(cubo, el0=-8, el1=90, ppg=4):
    az = (np.arange(360 * ppg) + 0.5) / ppg * G
    el = (el1 - (np.arange((el1 - el0) * ppg) + 0.5) / ppg) * G
    A, E = np.meshgrid(az, el)
    d = np.stack([np.cos(A) * np.cos(E), np.sin(E), np.sin(A) * np.cos(E)], -1)
    c, px, py = buscar(d)
    return cubo[c, py, px]


def costuras(cubo):
    """Para cada borde de cada cara: diferencia con el cuadrito vecino del otro lado
    de la costura, comparada con la diferencia entre dos filas vecinas de adentro."""
    peor = 0.0
    filas = []
    for ci, cara in enumerate(CARAS):
        D = dirs_cara(cara)
        img = cubo[ci].astype(np.float64)
        for nom, sl, sl2, paso in (("arriba", (0, slice(None)), (1, slice(None)), (-1, 0)),
                                   ("abajo", (N - 1, slice(None)), (N - 2, slice(None)), (1, 0)),
                                   ("izq", (slice(None), 0), (slice(None), 1), (0, -1)),
                                   ("der", (slice(None), N - 1), (slice(None), N - 2), (0, 1))):
            # dirección un cuadrito más allá del borde
            c = (np.arange(N) + 0.5) / N * 2 - 1
            ext = 1 + 1.0 / N
            if nom == "arriba":
                u, v = c, np.full(N, -ext)
            elif nom == "abajo":
                u, v = c, np.full(N, ext)
            elif nom == "izq":
                u, v = np.full(N, -ext), c
            else:
                u, v = np.full(N, ext), c
            f0, r0 = frente(0), derecha(0)
            if cara in ("Lf", "Bk", "Rt", "Ft"):
                a = {"Lf": 0, "Bk": 90, "Rt": 180, "Ft": 270}[cara] * G
                d = frente(a)[None] + u[:, None] * derecha(a) - v[:, None] * ARRIBA
            elif cara == "Up":
                d = ARRIBA[None] + u[:, None] * r0 + v[:, None] * f0
            else:
                d = -ARRIBA[None] + u[:, None] * r0 - v[:, None] * f0
            c2, px, py = buscar(d)
            otro = cubo[c2, py, px].astype(np.float64)
            dif = np.abs(img[sl] - otro).mean()
            dentro = np.abs(img[sl] - img[sl2]).mean()
            filas.append((cara, nom, CARAS[int(np.bincount(c2).argmax())], dif, dentro))
            peor = max(peor, dif - dentro)
    return filas, peor


def informe_costuras(nombre, cubo):
    filas, peor = costuras(cubo)
    txt = ["Costuras de Cielo%s (dif. media 0-255 entre los dos lados del borde | entre dos filas vecinas de adentro)" % nombre]
    for (a, n, b, dif, den) in filas:
        txt.append("  %s %-6s -> %s : %6.2f | %6.2f" % (a, n, b, dif, den))
    m = max(f[3] for f in filas)
    md = np.mean([f[3] for f in filas])
    mi = np.mean([f[4] for f in filas])
    txt.append("  peor borde %.2f, media de bordes %.2f, media de adentro %.2f" % (m, md, mi))
    s = "\n".join(txt)
    open(os.path.join(SAL, "Cielo%s_costuras.txt" % nombre), "w").write(s + "\n")
    print(txt[0]); print(txt[-1])


def vistas(nombre, cubo, v1, v2, extra=()):
    Image.fromarray(vista(cubo, *v1)).save(os.path.join(SAL, "Cielo%s_vista1.png" % nombre))
    Image.fromarray(vista(cubo, *v2)).save(os.path.join(SAL, "Cielo%s_vista2.png" % nombre))
    for i, (v, risco) in enumerate(extra):
        Image.fromarray(vista(cubo, *v, risco=risco)).save(
            os.path.join(SAL, "Cielo%s_vista%d.png" % (nombre, i + 3)))
    Image.fromarray(panorama(cubo)).save(os.path.join(SAL, "Cielo%s_panorama.png" % nombre))


def sello(L, cara, cx, cy, mapa, colores):
    """Pega un dibujito (matriz de índices, 0 = nada) en cuadritos de una cara."""
    if cara not in L.caras:
        return
    a = L.cara(cara)
    h, w = mapa.shape
    x0, y0 = int(cx - w // 2), int(cy - h // 2)
    assert x0 >= 4 and y0 >= 4 and x0 + w <= L.n - 4 and y0 + h <= L.n - 4, "sello muy cerca del borde"
    for k, col in colores.items():
        m = mapa == k
        a[y0:y0 + h, x0:x0 + w][m] = col


# ----------------------------------------------------------------------------
# CIELO RUINAS
# ----------------------------------------------------------------------------
SOL_RUINAS = (300.0, 24.0)     # hacia dónde se supone el sol (az, altura)

BANDAS_RUINAS = [
    (-90, "#E7B288"), (-9, "#EFBC8C"), (-3, "#F6C792"), (2, "#FBD29C"), (6, "#FEDCAA"),
    (10, "#FFE6B9"), (14, "#F6ECC6"), (17.5, "#DDEDCD"), (21, "#BBE8D3"), (25, "#95DFD6"),
    (29.5, "#6FD2D8"), (34.5, "#4FC0D9"), (40, "#39ABD6"), (46, "#2C94CE"), (53, "#257EC3"),
    (61, "#2069B4"), (70, "#1C57A3"), (80, "#194892"),
]

NUBE_RUINAS = ["#7C86C9", "#A9A2DA", "#E3C9D6", "#FFE9C4", "#FFFBEC"]


LEJOS_RUINAS = ["#A9A2DA", "#A9A2DA", "#DFC4D2", "#FFEED0", "#FFFBEC"]


def paleta_nube(base, bruma, t):
    return [mezcla(hx(c), bruma, t) for c in base]


def isla(variante, espejo=False):
    """Isla flotante con ruinas, en silueta azulada.
    1 cuerpo, 2 luz, 3 bruma de abajo, 4 cascada, 5 sombra."""
    w = (44, 36, 40)[variante]
    h_r = 21                      # alto reservado para ruinas
    h_p = int(w * 0.60)           # alto de la piedra
    m = np.zeros((h_r + h_p + 3, w + 6), dtype=np.int64)
    cx = m.shape[1] // 2
    y0 = h_r                      # fila del suelo

    def caja(x, y, an, al, t=1, luz=True, sombra=True):
        """x desde la izquierda de la losa, y hacia arriba desde el suelo."""
        xa = 3 + x
        m[y0 - y - al:y0 - y, xa:xa + an] = t
        if t == 1 and luz:
            m[y0 - y - al:y0 - y, xa] = 2
        if t == 1 and sombra and an >= 3:
            m[y0 - y - al:y0 - y, xa + an - 1] = 5

    # piedra de abajo: cono invertido escalonado con dos puntas
    for j in range(h_p):
        t = j / h_p
        medio = (w / 2) * (1 - t) ** 1.25 + 0.6
        des = 2.2 * math.sin(j * 0.8 + variante * 2) * t
        a = int(round(cx - medio + des)) + (1 if j % 4 == 3 else 0)
        b = int(round(cx + medio + des))
        m[y0 + 2 + j, max(a, 0):max(b, a + 1)] = 1
        corte = int(round(cx + medio * 0.25 + des + (1 if j % 3 else -1)))
        m[y0 + 2 + j, max(corte, a):max(b, a + 1)] = 5
    px = cx + (w // 4 + 1) * (1 if variante % 2 else -1)
    hp2 = int(h_p * 0.6)
    for j in range(hp2):
        medio = max(0.6, 3.6 * (1 - j / hp2) ** 0.8)
        xa, xb = int(round(px - medio)), int(round(px + medio)) + 1
        m[y0 + 2 + j, xa:xb] = np.where(m[y0 + 2 + j, xa:xb] == 0, 1, m[y0 + 2 + j, xa:xb])
    # bruma: la parte baja se deshace con tramado
    ini = y0 + 2 + h_p * 0.5
    for y in range(int(ini), m.shape[0]):
        for x in range(m.shape[1]):
            if m[y, x] in (1, 5):
                t = (y - ini) / (h_p * 0.5)
                if t > 0.6 or (t > 0.22 and (x + y) % 2 == 0):
                    m[y, x] = 3
    # losa de arriba con pasto que sobresale
    m[y0:y0 + 2, 2:w + 4] = 1
    m[y0 + 1, 2:w + 4] = 5
    m[y0, 2:w + 4] = 2
    m[y0 + 1, 1] = 0
    for x in (5, 9, 16, w - 6, w - 1):       # raíces / lianas colgando
        m[y0 + 2:y0 + 4 + (x % 3), x] = np.where(m[y0 + 2:y0 + 4 + (x % 3), x] == 0, 5, m[y0 + 2:y0 + 4 + (x % 3), x])

    if variante == 0:         # templo con frontón, una columna rota y torre
        caja(4, 0, 22, 1, luz=False, sombra=False)
        caja(5, 1, 20, 1, luz=False, sombra=False)
        for x in (6, 11, 16):
            caja(x, 2, 2, 9)
        caja(21, 2, 2, 5); caja(22, 7, 1, 1, luz=False)
        caja(5, 11, 15, 2, sombra=False); m[y0 - 13, 8:23] = 2
        caja(7, 13, 11, 1, sombra=False); caja(9, 14, 7, 1, sombra=False); caja(11, 15, 3, 1, sombra=False)
        caja(30, 0, 7, 9); caja(29, 9, 9, 1, sombra=False)
        for x in (29, 32, 35, 37):
            caja(x, 10, 1, 1, luz=False)
        caja(33, 4, 2, 3, t=0)
        caja(39, 0, 3, 2, luz=False); caja(40, 2, 1, 1, luz=False)
    elif variante == 1:       # gran arco y obelisco
        caja(3, 0, 3, 10); caja(13, 0, 3, 10)
        caja(2, 10, 15, 2, sombra=False); m[y0 - 12, 5:20] = 2
        caja(4, 12, 11, 1, sombra=False); caja(7, 13, 5, 1, sombra=False)
        caja(6, 9, 1, 1, luz=False); caja(12, 9, 1, 1, luz=False)
        caja(23, 0, 4, 2, sombra=False); caja(24, 2, 3, 13); caja(25, 15, 1, 2, luz=False)
        caja(30, 0, 2, 4); caja(19, 0, 2, 1, luz=False)
    else:                     # torre partida, columnas y árbol
        caja(5, 0, 8, 12); caja(5, 12, 5, 2); caja(5, 14, 3, 2); caja(5, 16, 1, 1)
        caja(8, 6, 2, 3, t=0); caja(8, 1, 2, 3, t=0)
        caja(4, 4, 1, 1, luz=False); caja(13, 8, 1, 1, luz=False)
        caja(17, 0, 2, 7); caja(16, 7, 4, 1, sombra=False)
        caja(22, 0, 2, 4)
        caja(31, 0, 2, 5, luz=False)                     # tronco
        caja(28, 5, 8, 5, sombra=False); caja(29, 10, 6, 2, sombra=False); caja(27, 6, 1, 3, luz=False)
        caja(36, 6, 1, 2, luz=False); m[y0 - 12:y0 - 10, 32:35] = 2; m[y0 - 10:y0 - 6, 31] = 2
        m[y0 - 8:y0 - 5, 36:39] = 5
    # cascada desde la orilla
    xc = 4 if variante != 1 else w + 1
    for j in range(1, int(h_p * 0.95)):
        if j < h_p * 0.55 or j % 2 == 0:
            m[y0 + j, xc] = 4
    if espejo:
        m = m[:, ::-1]
    return m


PAJARO = [np.array([[1, 0, 1], [0, 1, 0]]), np.array([[1, 0, 1], [0, 1, 0]]), np.array([[0, 1, 0], [1, 0, 1]])]


def bandada(L, rng, cara, cx, cy, n, color, sentido=1):
    for i in range(n):
        fila = (i + 1) // 2
        lado = 1 if i % 2 else -1
        x = cx - sentido * fila * 5 + rng.integers(-1, 2)
        y = cy + lado * fila * 3 + rng.integers(-1, 2)
        sello(L, cara, x, y, PAJARO[rng.integers(0, len(PAJARO))], {1: color})


def pinta_ruinas(L, sellos=True):
    rng = np.random.default_rng(7)
    sol = direccion(SOL_RUINAS[0] * G, SOL_RUINAS[1] * G)
    ang = L.angulo_a(sol)
    brillo = np.exp(-(ang / 48.0) ** 2)
    L.rgb[:] = bandas(L, L.el - 7.5 * brillo, BANDAS_RUINAS)

    def luz_para(az):
        s = math.sin((SOL_RUINAS[0] - az) * G)
        return (0.95 * s + (0.15 if s >= 0 else -0.15), 0.85)

    bruma_lejos = hx("#FBE3BE")
    bruma_media = hx("#E4EBD2")

    # --- capa lejana: hilera de cúmulos chicos pegados al horizonte ---
    az = 5.0
    while az < 358:
        W = rng.uniform(26, 58)
        H = W * rng.uniform(0.30, 0.42)
        b = cumulo(rng, W, H, rng.uniform(-1, 1), rmin=3.4)
        pal = paleta_nube(LEJOS_RUINAS, bruma_lejos, 0.30)
        Nube(az, rng.uniform(13.0, 16.0), b, luz_para(az), pal).pinta(L)
        az += W / K / G * rng.uniform(0.7, 1.5)

    # --- capa media ---
    medias = [(12, 17, 84, 38, 0.6), (64, 18.5, 66, 32, -0.5), (124, 16.5, 78, 36, 0.2), (160, 18.5, 58, 30, 0.7),
              (215, 17, 78, 40, -0.6), (249, 18.5, 56, 28, 0.5), (304, 16.5, 74, 34, -0.4), (343, 19, 60, 28, 0.4)]
    for (a, e, W, H, s) in medias:
        b = cumulo(rng, W, H, s, rmin=3.5)
        Nube(a, e, b, luz_para(a), paleta_nube(NUBE_RUINAS, bruma_media, 0.22)).pinta(L)

    # --- islas flotantes muy a lo lejos ---
    if sellos:
        col_i = {1: hx("#7A9DCB"), 2: hx("#B4D0E2"), 3: hx("#A8C8D8"), 4: hx("#F1F8EE"), 5: hx("#6689BE")}
        col_j = {1: hx("#8DADD1"), 2: hx("#BFD8E4"), 3: hx("#B6D2DA"), 4: hx("#F1F8EE"), 5: hx("#7B9CC8")}
        sello(L, "Ft", 139, 60, isla(0), col_i)
        sello(L, "Bk", 140, 66, isla(1, True), col_j)
        sello(L, "Rt", 138, 62, isla(2), col_i)

    # --- capa cercana: cúmulos enormes ---
    cerca = [(40, 24, 150, 82, 0.5), (138, 27, 112, 62, -0.6), (224, 23.5, 150, 92, 0.4), (323, 27.5, 118, 62, -0.3)]
    for (a, e, W, H, s) in cerca:
        b = cumulo(rng, W, H, s, rmin=6.0)
        Nube(a, e, b, luz_para(a), [hx(c) for c in NUBE_RUINAS], z1=0.10, z2=0.27).pinta(L)

    if sellos:
        pj = hx("#3F4C86")
        bandada(L, rng, "Lf", 128, 66, 7, pj)
        bandada(L, rng, "Rt", 84, 52, 5, pj, -1)
        bandada(L, rng, "Ft", 196, 44, 6, pj)


def hacer_cielo(nombre, pinta, v1, v2, extra=()):
    L = Lienzo(CARAS[:5], N)
    pinta(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta(Ld, False)
    cubo = guardar_cielo(nombre, L, Ld)
    informe_costuras(nombre, cubo)
    vistas(nombre, cubo, v1, v2, extra)


def ruinas():
    hacer_cielo("Ruinas", pinta_ruinas, (285, 12), (40, 30),
                extra=[((185, 4), (128, 110, 98)), ((95, 12), None), ((228, 40), None)])


# ----------------------------------------------------------------------------
# CIELO SELVA (noche del Guardián)
# ----------------------------------------------------------------------------
BANDAS_SELVA = [
    (-90, "#061722"), (-2, "#226389"), (5, "#1E5B86"), (11, "#1B5380"), (17, "#184A78"), (23, "#15416F"),
    (29, "#133965"), (35.5, "#11315B"), (42.5, "#0F2A51"), (50, "#0D2447"), (58, "#0B1F3E"),
    (67, "#0A1A36"), (77, "#08162E"),
]
COPA_LEJOS = ["#0E2B45", "#123552", "#174262", "#1D5273", "#296C86"]
COPA_CERCA = ["#061722", "#081E2B", "#0B2A38", "#113C46", "#1C5A5A"]
LUNA_SELVA = (40.0, 38.0)      # de dónde se supone la luz de la luna (az, altura)


def azar_az(az, paso, semilla):
    """Valor fijo 0..1 por franja de azimut (franjas de `paso` grados), para rayos de aurora."""
    i = np.floor((az % 360.0) / paso).astype(np.int64)
    return ((i * 7919 + semilla * 104729) * 2654435761 % 4294967296) / 4294967296.0


def estrellas(L, rng, n, forma, colores, peso=None, el_min=6.0):
    if "Up" not in L.caras:
        return
    k = 0
    intentos = 0
    h, w = forma.shape
    while k < n and intentos < n * 60:
        intentos += 1
        v = rng.normal(size=3)
        v /= np.linalg.norm(v)
        if v[1] < math.sin(el_min * G):
            continue
        if peso is not None and rng.random() > peso(v):
            continue
        c, px, py = buscar(v[None])
        c, px, py = int(c[0]), int(px[0]), int(py[0])
        if max(h, w) > 1 and not (5 <= px < N - 5 - w and 5 <= py < N - 5 - h):
            continue
        cara = L.cara(CARAS[c])
        col = colores[rng.integers(0, len(colores))]
        for j in range(h):
            for i in range(w):
                if forma[j, i]:
                    cara[py + j, px + i] = mezcla(cara[py + j, px + i], col[:3], forma[j, i] * col[3])
        k += 1


def pinta_selva(L, sellos=True):
    rng = np.random.default_rng(21)
    luna = direccion(LUNA_SELVA[0] * G, LUNA_SELVA[1] * G)
    brillo = np.exp(-(L.angulo_a(luna) / 50.0) ** 2)
    L.rgb[:] = bandas(L, L.el - 9.0 * brillo, BANDAS_SELVA)

    # --- vía de estrellas: franja clara a lo largo de un círculo máximo ---
    ea = direccion(120 * G, 0)
    eb = direccion(210 * G, 64 * G)
    nv = np.cross(ea, eb); nv /= np.linalg.norm(nv)
    eb2 = np.cross(nv, ea)
    delta = np.arcsin(np.clip(L.D @ nv, -1, 1)) / G
    largo = np.arctan2(L.D @ eb2, L.D @ ea)
    dl = delta + 2.4 * np.sin(3 * largo + 0.7) + 1.1 * np.sin(8 * largo + 2.0)
    an = 8.0 + 3.0 * np.sin(2 * largo + 1.0) + 1.5 * np.sin(7 * largo)
    dt = np.abs(dl) + (L.bayer - 0.5) * 2.2
    via = np.zeros(len(L.D), dtype=np.int64)
    via[dt < an] = 1
    via[dt < 0.42 * an] = 2
    carril = (np.abs(dl - 0.12 * an - 1.2 * np.sin(11 * largo)) < 0.9 + 0.7 * np.sin(5 * largo + 0.5)) & (np.sin(4 * largo + 1) > -0.3)
    via[carril & (via == 2)] = 1
    L.rgb[via == 1] += np.array([7, 13, 30.0])
    L.rgb[via == 2] += np.array([20, 27, 58.0])

    # --- velos de aurora turquesa ---
    niv_col = [None, (hx("#3D78E0"), 0.17), (hx("#22C4D6"), 0.30), (hx("#2BF0E0"), 0.50), (hx("#A4FFEA"), 0.72)]
    nivel = np.zeros(len(L.D), dtype=np.int64)
    velos = [(250.0, 75.0, 33.0, 17.0, 1), (95.0, 60.0, 37.0, 14.0, 2), (330.0, 50.0, 27.0, 12.0, 3), (170.0, 42.0, 30.0, 11.0, 4)]
    for (c, mitad, e0, alto, sem) in velos:
        da = (L.az - c + 180.0) % 360.0 - 180.0
        x = da * G
        borde = e0 + 3.2 * np.sin(5.0 * x + sem) + 1.6 * np.sin(11.0 * x + 2.3 * sem) + 4.0 * np.sin(1.7 * x + sem * 0.7)
        env = np.clip(1 - (np.abs(da) / mitad) ** 4, 0, 1)
        rayo = 0.50 + 0.50 * azar_az(L.az, 0.72, sem)
        rayo2 = 0.55 + 0.45 * azar_az(L.az, 3.1, sem + 9)
        hh = L.el - borde
        alt = alto * (0.55 + 0.45 * rayo2) * (0.6 + 0.4 * rayo)
        v = np.where(hh >= 0, np.exp(-hh / alt * 2.3), 0.0)
        inten = env * (0.62 + 0.38 * rayo) * v * (0.75 + 0.25 * rayo2)
        inten = inten + (L.bayer - 0.5) * 0.07
        n = np.zeros(len(L.D), dtype=np.int64)
        n[inten > 0.10] = 1
        n[inten > 0.24] = 2
        n[inten > 0.45] = 3
        n[inten > 0.70] = 4
        n[L.el > 70] = 0
        nivel = np.maximum(nivel, n)
    for k in (1, 2, 3, 4):
        col, alfa = niv_col[k]
        m = nivel == k
        L.rgb[m] = L.rgb[m] * (1 - alfa) + col * alfa

    # --- estrellas cuadradas de tres tamaños (más un destello en cruz) ---
    if sellos:
        def cerca_via(v):
            d = abs(math.asin(max(-1, min(1, float(v @ nv))))) / G
            return 0.16 + 0.84 * math.exp(-(d / 9.0) ** 2)
        uno = np.array([[1.0]])
        dos = np.ones((2, 2))
        tres = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0.0]])
        cruz = np.array([[0, 0, .55, 0, 0], [0, 0, 1, 0, 0], [.55, 1, 1, 1, .55], [0, 0, 1, 0, 0], [0, 0, .55, 0, 0]])
        tenues = [(120, 160, 215, 0.55), (150, 190, 230, 0.7), (110, 190, 200, 0.5), (190, 170, 225, 0.55)]
        vivas = [(232, 244, 255, 1.0), (200, 255, 246, 1.0), (255, 244, 205, 1.0)]
        estrellas(L, rng, 1500, uno, tenues, cerca_via)
        estrellas(L, rng, 520, uno, [(210, 230, 250, 0.9), (190, 245, 240, 0.9)], cerca_via)
        estrellas(L, rng, 150, dos, [(214, 232, 252, 0.95), (188, 240, 236, 0.9), (250, 236, 200, 0.9)], cerca_via)
        estrellas(L, rng, 46, tres, vivas)
        estrellas(L, rng, 14, cruz, vivas, el_min=24.0)

    # --- copas de árboles gigantes en silueta: capa lejana y capa cercana ---
    def luz_para(az):
        sn = math.sin((LUNA_SELVA[0] - az) * G)
        return (0.8 * sn, 0.9)

    for (paleta, relleno, r0, r1, a0, alt_fn, z) in (
            (COPA_LEJOS, 16.5, 0.30, 0.42, 3.0, lambda r: r.uniform(4.5, 8.5), (0.22, 0.48)),
            (COPA_CERCA, 14.0, 0.34, 0.50, 11.0, lambda r: r.uniform(3.0, 6.5), (0.30, 0.58))):
        pal = [hx(c) for c in paleta]
        L.rgb[L.el < relleno + 0.6] = pal[0]
        az = a0
        while az < 360 + a0 - 4:
            gigante = rng.random() < 0.2
            alto_g = alt_fn(rng) + (rng.uniform(3.5, 6.0) if gigante else 0.0)       # grados sobre el relleno
            H = alto_g * K * G + 4
            W = H * rng.uniform(1.5, 2.4) if not gigante else H * rng.uniform(1.15, 1.5)
            b = cumulo(rng, W, H, rng.uniform(-1, 1), rmin=3.0)
            Nube(az, relleno - 1.2, b, luz_para(az), pal, z1=z[0], z2=z[1]).pinta(L)
            az += W / K / G * rng.uniform(0.55, 0.85) / math.cos(relleno * G)


def selva():
    hacer_cielo("Selva", pinta_selva, (250, 14), (60, 34),
                extra=[((120, 6), (70, 64, 58)), ((190, 50), None)])


# ----------------------------------------------------------------------------
# CIELO GUERRA (eclipse del Señor de la Guerra)
# ----------------------------------------------------------------------------
BANDAS_GUERRA = [
    (-90, "#1A0A1C"), (-3, "#8E2A3C"), (3, "#742440"), (8, "#5E2042"), (13, "#4C1C42"), (18, "#3E1941"),
    (24, "#33163E"), (30, "#2A1439"), (37, "#221134"), (45, "#1C0E2E"), (54, "#170C29"), (64, "#130A24"),
    (75, "#100820"),
]
HUECO_GUERRA = [(7, "#7A45A8"), (11, "#623694"), (15, "#4E2A80"), (19, "#3D2069"), (23, "#2E1855"), (27, "#221242")]
REMOLINO = ["#140920", "#1F0E31", "#301647", "#4A2166", "#8A3A8C", "#F07A4A"]
TORMENTA = ["#120817", "#1B0C22", "#2A1030", "#4A1634", "#9A2A30", "#F2622A"]


class NubeCenit(Nube):
    """Racimo dibujado alrededor del cenit (proyección plana centrada arriba)."""

    def local(self, D):
        ro = np.arccos(np.clip(D[:, 1], -1, 1))
        az = np.arctan2(D[:, 2], D[:, 0])
        X = ro * np.cos(az) * K
        Y = ro * np.sin(az) * K
        x0, x1, y0, y1 = self.caja
        ok = (X > x0) & (X < x1) & (Y > y0) & (Y < y1) & (ro < 80 * G)
        return X, Y, ok


def rayo(L, rng, cara, x, y, largo, col, halo, rama=True):
    if cara not in L.caras:
        return
    a = L.cara(cara)
    pts = []
    xx = x
    for j in range(largo):
        pts.append((xx, y + j))
        r = rng.random()
        if r < 0.30:
            xx -= 1; pts.append((xx, y + j))
        elif r < 0.60:
            xx += 1; pts.append((xx, y + j))
        elif r < 0.68:
            xx += 2 * (1 if rng.random() < 0.5 else -1); pts.append((xx, y + j)); pts.append((xx - 1, y + j))
    if rama:
        j0 = largo // 3
        bx, by = [p for p in pts if p[1] == y + j0][0]
        sg = 1 if rng.random() < 0.5 else -1
        for j in range(largo // 3):
            bx += sg * (1 if rng.random() < 0.7 else 0)
            pts.append((bx, by + j)); 
            if rng.random() < 0.5:
                bx += sg; pts.append((bx, by + j))
    for (px, py) in pts:
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                qx, qy = px + dx, py + dy
                if 5 <= qx < N - 5 and 5 <= qy < N - 5:
                    a[qy, qx] = mezcla(a[qy, qx], halo, 0.35)
    for (px, py) in pts:
        if 5 <= px < N - 5 and 5 <= py < N - 5:
            a[py, px] = col


def pinta_guerra(L, sellos=True):
    rng = np.random.default_rng(33)
    L.rgb[:] = bandas(L, L.el, BANDAS_GUERRA)
    # hueco del cenit: anillos de luz violeta del eclipse
    ro = 90.0 - L.el
    hu = bandas(L, ro, [(-1, "#9A5CC0")] + HUECO_GUERRA + [(31, "#000000")], ancho=1.6)
    m = ro + (L.bayer - 0.5) * 1.6 < 31
    L.rgb[m] = hu[m]

    if sellos:        # unas cuantas estrellas dentro del hueco
        estrellas(L, rng, 40, np.array([[1.0]]), [(236, 214, 255, 0.9), (255, 226, 190, 0.8)], el_min=66.0)

    # relámpagos lejanos (antes de las nubes: quedan detrás de ellas)
    if sellos:
        col, halo = hx("#F3E6FF"), hx("#A070E8")
        rayo(L, rng, "Lf", 150, 44, 44, col, halo)
        rayo(L, rng, "Rt", 96, 52, 36, col, halo)
        rayo(L, rng, "Bk", 176, 60, 30, col, halo, rama=False)
        rayo(L, rng, "Ft", 70, 48, 40, col, halo)

    # --- remolino: brazos en espiral alrededor del hueco, hechos de racimos ---
    bolas = []
    brazos = 5
    for j in range(brazos):
        th0 = j * 2 * math.pi / brazos + rng.uniform(-0.15, 0.15)
        ro_g = 18.0
        while ro_g < 70.0:
            sp = (ro_g - 18.0) / 52.0
            th = th0 + 1.9 * math.log(ro_g / 17.0)
            r = 7.0 + 15.0 * sp
            rr = ro_g * G * K
            tmax = 5 if sp < 0.14 else (4 if sp < 0.45 else 3)
            lx, ly = -math.cos(th), -math.sin(th)
            for k in range(4):           # racimo: una bola grande y tres chicas alrededor
                rk = r * (rng.uniform(0.85, 1.15) if k == 0 else rng.uniform(0.42, 0.72))
                des = 0.0 if k == 0 else r * rng.uniform(0.55, 1.05)
                an = rng.uniform(0, 2 * math.pi)
                x = rr * math.cos(th) + des * math.cos(an)
                y = rr * math.sin(th) + des * math.sin(an)
                clave = math.hypot(x, y) + rng.uniform(-0.5, 0.5) * r
                bolas.append((clave, x, y, rk * rng.uniform(1.0, 1.2), rk, tmax if k == 0 else max(3, tmax - 1), lx, ly))
            ro_g += r / (G * K) * rng.uniform(0.95, 1.35)
    # pared del ojo: anillo cerrado de bolitas
    n = 30
    for i in range(n):
        th = i * 2 * math.pi / n + rng.uniform(-0.05, 0.05)
        rr = (18.0 + 2.2 * math.sin(3 * th + 1) + rng.uniform(-1.2, 1.2)) * G * K
        r = rng.uniform(4.5, 9.5)
        bolas.append((rr, rr * math.cos(th), rr * math.sin(th), r, r, 5, -math.cos(th), -math.sin(th)))
    bolas.sort(key=lambda b: -b[0])
    lista = [b[1:] for b in bolas]
    pal = [hx(c) for c in REMOLINO]
    nb = NubeCenit(0, 0, lista, (0, 1), pal, base=False, tapa=False, orilla=False, quita=0.20, enc=0.15)
    nb.pinta(L)

    # --- tormenta en el horizonte, encendida por abajo por las brasas ---
    az = 8.0
    palt = [hx(c) for c in TORMENTA]
    while az < 360:
        W = rng.uniform(70, 130)
        H = W * rng.uniform(0.34, 0.5)
        b = cumulo(rng, W, H, rng.uniform(-1, 1), rmin=4.5)
        b = [(x, y, rx, ry, 2) for (x, y, rx, ry, t) in b]
        Nube(az, rng.uniform(15.0, 19.0), b, (rng.uniform(-0.3, 0.3), -1.0), palt, tapa="abajo", orilla="brasa",
             z1=0.16, z2=0.36).pinta(L)
        az += W / K / G * rng.uniform(1.0, 1.5)

    # --- brasas que suben ---
    if sellos:
        def bajas(v):
            el = math.asin(v[1]) / G
            return math.exp(-max(el - 10, 0) / 16.0)
        uno = np.array([[1.0]])
        estrellas(L, rng, 420, uno, [(255, 122, 42, 1.0), (255, 176, 58, 1.0), (224, 66, 30, 0.9), (255, 214, 120, 1.0)], bajas, el_min=9.0)
        estrellas(L, rng, 70, np.ones((2, 2)), [(255, 140, 44, 1.0), (255, 196, 80, 1.0)], bajas, el_min=11.0)
        estrellas(L, rng, 60, np.array([[1.0], [0.6], [0.3]]), [(255, 150, 50, 1.0)], bajas, el_min=11.0)


def guerra():
    hacer_cielo("Guerra", pinta_guerra, (30, 14), (200, 62),
                extra=[((150, 34), None), ((270, 6), (60, 50, 56))])


# ----------------------------------------------------------------------------
# CIELO SANGRE (zona de jugadores contra jugadores)
# ----------------------------------------------------------------------------
SOL_SANGRE = (300.0, 7.0)
BANDAS_SANGRE = [
    (-90, "#2A0810"), (-8, "#B8301E"), (-3, "#F2702C"), (2, "#FF9A3A"), (6, "#FF7E32"), (10, "#F3602C"),
    (14, "#E04828"), (18, "#C83628"), (22.5, "#AC292B"), (27.5, "#90222E"), (33, "#771D30"), (39.5, "#601930"),
    (47, "#4C162D"), (55, "#3B132A"), (64, "#2E1026"), (74, "#240D21"), (84, "#1C0A1C"),
]
NEGRA = ["#10050A", "#180810", "#260C16", "#57131A", "#B8261C", "#FF6A28"]
HUMO_S = ["#160A10", "#211017", "#301820", "#48222A", "#6E3430"]


def rasgada(rng, W, grueso):
    """Nube larga y rota: cadena de elipses chatas con puntas deshilachadas."""
    bolas = []
    x = -W / 2
    y = 0.0
    while x < W / 2:
        q = 1 - abs(2 * x / W) ** 1.6
        rx = rng.uniform(9, 22) * (0.5 + 0.5 * q) * grueso / 4.5
        ry = grueso * rng.uniform(0.6, 1.15) * (0.35 + 0.65 * q)
        y += rng.uniform(-0.5, 0.5) * grueso * 0.5
        y = max(-grueso, min(grueso, y))
        bolas.append((x, y, max(rx, 3.0), max(ry, 1.6), 2))
        if rng.random() < 0.6:     # jirón que cuelga o se levanta
            bolas.append((x + rng.uniform(-0.5, 0.5) * rx, y + rng.choice([-1, 1]) * ry * rng.uniform(0.7, 1.2),
                          max(3.0, rx * rng.uniform(0.3, 0.6)), max(1.4, ry * rng.uniform(0.4, 0.7)), 2))
        x += rx * rng.uniform(0.7, 1.5)
    return bolas


def pinta_sangre(L, sellos=True):
    rng = np.random.default_rng(54)
    sol = direccion(SOL_SANGRE[0] * G, SOL_SANGRE[1] * G)
    ang = L.angulo_a(sol)
    brillo = np.exp(-(ang / 55.0) ** 2)
    L.rgb[:] = bandas(L, L.el - 13.0 * brillo + 3.5, BANDAS_SANGRE)

    def luz_para(az):
        sn = math.sin((SOL_SANGRE[0] - az) * G)
        return (0.55 * sn, -1.0)

    pal = [hx(c) for c in NEGRA]
    pal_lejos = [mezcla(c, hx("#C83628"), 0.25) for c in pal]
    # capa lejana: jirones finos cerca del horizonte
    az = 4.0
    while az < 360:
        W = rng.uniform(40, 90)
        Nube(az, rng.uniform(14.5, 22.0), rasgada(rng, W, rng.uniform(2.4, 3.6)), luz_para(az), pal_lejos,
             base=False, tapa=False, orilla="brasa").pinta(L)
        az += W / K / G * rng.uniform(0.6, 1.3)
    # columnas de humo que suben detrás de los riscos
    for (az0, viento, alto) in ((35.0, 0.55, 120), (118.0, -0.45, 100), (200.0, 0.5, 130), (262.0, -0.4, 90), (338.0, 0.45, 110)):
        bolas = []
        y = -8.0
        while y < alto:
            t = max(y, 0) / alto
            r = 5.0 + 15.0 * t ** 0.8
            xc = viento * alto * 0.75 * t ** 2.0
            for k in range(3):
                rk = r * rng.uniform(0.6, 1.1)
                x = xc + rng.uniform(-0.75, 0.75) * r
                yk = y + rng.uniform(-0.4, 0.4) * r
                bolas.append((yk + rng.uniform(-1.2, 1.2) * r, x, yk, rk * rng.uniform(1.0, 1.25), rk, 4 if t < 0.8 else 3))
            y += r * rng.uniform(0.8, 1.1)
        bolas.sort(key=lambda b: -b[0])
        bolas = [b[1:] for b in bolas]
        sn = math.sin((SOL_SANGRE[0] - az0) * G)
        Nube(az0, 9.0, bolas, (0.9 * sn + 0.1, 0.45), [hx(c) for c in HUMO_S], base=False, tapa=False,
             orilla=False, quita=0.22, enc=0.16).pinta(L)
    # capa media y cercana: nubes negras rasgadas, cada vez más grandes
    for (a0, n, e0, e1, w0, w1, g0, g1) in ((20.0, 9, 23, 34, 90, 150, 5.5, 8.0), (0.0, 6, 36, 52, 150, 230, 9.0, 14.0)):
        for i in range(n):
            az = a0 + i * 360.0 / n + rng.uniform(-8, 8)
            W = rng.uniform(w0, w1)
            Nube(az, rng.uniform(e0, e1), rasgada(rng, W, rng.uniform(g0, g1)), luz_para(az), pal,
                 base=False, tapa=False, orilla="brasa").pinta(L)
    if sellos:      # pavesas
        def bajas(v):
            el = math.asin(v[1]) / G
            return math.exp(-max(el - 10, 0) / 14.0)
        estrellas(L, rng, 260, np.array([[1.0]]), [(255, 150, 50, 1.0), (255, 208, 96, 1.0), (255, 96, 40, 0.9)], bajas, el_min=9.0)
        estrellas(L, rng, 40, np.ones((2, 2)), [(255, 170, 60, 1.0)], bajas, el_min=11.0)


def sangre():
    hacer_cielo("Sangre", pinta_sangre, (295, 14), (110, 32),
                extra=[((200, 6), (70, 44, 44)), ((20, 48), None)])


# ----------------------------------------------------------------------------
# CIELO ALBA (cima de la torre rota, arriba de las nubes, al amanecer)
# ----------------------------------------------------------------------------
SOL_ALBA = (300.0, 11.0)       # mismo rumbo que SOL_RUINAS, muy bajo
BANDAS_ALBA = [
    (-900, "#FFF6D8"), (2.5, "#FFEDBE"), (5.5, "#FFE0A2"), (8.5, "#FFD08E"), (11.5, "#FFBE88"), (14.5, "#FFAC8E"),
    (18, "#FF9C9A"), (22, "#FF8FA3"), (26.5, "#EE86AE"), (31, "#D680BA"), (36, "#BA7AC4"), (41.5, "#9C74C8"),
    (47.5, "#8068C2"), (54, "#675CB6"), (61, "#5250A6"), (69, "#424594"), (78, "#353A82"), (88, "#2A3070"),
    (99, "#21275F"), (112, "#1A1F4F"), (128, "#141841"), (148, "#0F1235"),
]
MAR_SOL = ["#5C58AA", "#9A78C2", "#F08CA8", "#FFB58A", "#FFE9A8"]       # valle lila-azul -> cresta de oro
MAR_NOCHE = ["#222968", "#343B86", "#5655A4", "#8A7ABE", "#D6A4CC"]
BRUMA_SOL, BRUMA_NOCHE = "#FFE6BA", "#8A80C4"
FILAS_ALBA = [  # (altura de la base, altura de la cima, cuánta bruma): olas de cúmulos, de lejos a cerca
    (-1.6, -0.2, 0.66), (-2.8, -0.9, 0.58), (-4.4, -1.8, 0.50), (-6.6, -3.0, 0.41), (-9.6, -4.6, 0.32), (-13.5, -6.8, 0.23),
    (-18.5, -9.6, 0.15), (-25.0, -13.5, 0.08), (-33.5, -18.5, 0.03), (-45.0, -25.5, 0.0), (-60.0, -36.0, 0.0),
]


def lado_sol(az):
    """1 mirando al sol, 0 del lado contrario."""
    return 0.5 + 0.5 * np.cos((az - SOL_ALBA[0]) * G)


def ef_alba(D):
    """Altura «efectiva» para el degradado: hacia el sol las bandas cálidas suben; del lado contrario baja la noche."""
    sh = frente(SOL_ALBA[0] * G)
    c = 0.5 + 0.5 * (D @ sh)
    el = np.arcsin(np.clip(D[..., 1], -1, 1)) / G
    ang = np.arccos(np.clip(D @ direccion(SOL_ALBA[0] * G, SOL_ALBA[1] * G), -1, 1)) / G
    return el * 2.0 ** (1 - 2 * c) + 12.0 * (1 - c) ** 2 - 6.5 * np.exp(-(ang / 30.0) ** 2)


def torre_alba(w, h, variante=0, espada=False):
    """Torre rota en silueta. 1 cuerpo, 2 luz (orilla izquierda), 5 sombra, 3 ventana, 6 espada, 7 filo de la espada."""
    he = 36 if espada else 0
    m = np.zeros((h + he, w + 20), dtype=np.int64)
    x0 = 10
    m[he:, x0:x0 + w] = 1
    m[he:, x0] = 2
    if w >= 9:
        m[he:, x0 + 1] = 2
    m[he:, x0 + w - max(2, w // 5):x0 + w] = 5
    y = he + 9 + variante * 3                         # cornisas
    while y < h + he - 4:
        m[y, x0 - 1:x0 + w + 1] = 2
        m[y + 1, x0 - 1:x0 + w + 1] = 5
        m[y + 1, x0 - 1] = 1
        for k, xv in enumerate(range(x0 + 3, x0 + w - 3, 4)):       # ventanas
            if (k + y + variante) % 3 != 0 and y + 7 < h + he:
                m[y + 4:y + 7, xv:xv + (2 if w >= 12 else 1)] = 3
        y += 13 + (variante % 2) * 2
    # la cima rota: escalones que bajan hacia un lado, un diente que queda en pie y pedazos sueltos
    corte = [0, 0, 1, 1, 2, 4, 5, 5, 7, 9, 9, 10, 12, 12, 13, 15, 15, 16, 18, 18, 19, 21, 21, 22]
    for i in range(w):
        c = corte[min(int(i * (20 if variante != 1 else 14) / w), len(corte) - 1)]
        if variante == 2 and i >= w - 3:
            c = 3
        m[he:he + c, x0 + i] = 0
        if c > 0 and m[he + c, x0 + i] in (1, 5):
            m[he + c, x0 + i] = 2
    for (dx, dy, n) in ((w + 1, 4, 2), (w - 2, -3, 2), (w + 3, 12, 1), (w // 2 + 2, 2, 1)):
        yy, xx = he + dy, x0 + dx
        if 0 <= yy and xx + n <= m.shape[1] and espada is False:
            m[yy:yy + n, xx:xx + n] = 1
    if espada:                                        # un espadón enorme clavado en la punta, ladeado
        e = arma_alba(he + 12, "espadon", 11)[:, :m.shape[1] - 4]
        d = m[:he + 12, 4:4 + e.shape[1]]
        d[e > 0] = np.array([0, 6, 7, 5])[e[e > 0]]
    return m


def arma_alba(h, tipo, giro):
    """Silueta de un arma gigante hincada en las nubes, siempre ladeada (derecha y con la guarda recta, de lejos parecía una cruz).
    1 cuerpo, 2 filo de luz, 3 sombra."""
    g = math.radians(giro)
    jj, ii = np.mgrid[0:h, 0:int(h * math.tan(g)) + 20]
    x, y = ii + 0.5 - 9, h - jj - 0.5
    u, v = x * math.sin(g) + y * math.cos(g), x * math.cos(g) - y * math.sin(g)      # a lo largo, desde el pie; y a lo ancho
    largo = h / math.cos(g) - 1.5
    m = np.zeros(jj.shape, dtype=np.int64)
    if tipo == "espadon":                             # hoja ancha con canal, guarda de alas que suben hacia el puño
        a, u0, n = max(1.9, h / 15), largo * 0.66, np.abs(v)
        m[(u < u0) & (n <= a)] = 1
        m[(u < u0) & (n <= a) & (v > a - 1.1)] = 3
        m[(u < u0 - 3) & (n < 0.55)] = 3
        m[(u < u0) & (n <= a) & (v < 1 - a)] = 2
        alza = u - u0 - 0.5 * (n - a)
        ala = (n > a - 1) & (n < a * 3.1) & (alza > -0.4) & (alza < 3.4 - 0.22 * (n - a))
        m[ala | ((n <= a) & (u >= u0) & (u < u0 + 2.6))] = 1
        m[ala & (alza > 2.3 - 0.22 * (n - a))] = 2
        m[(n < a * 0.55) & (u >= u0 + 2.6) & (u < largo * 0.93)] = 3
        m[(n < a * 0.95) & (u >= largo * 0.93) & (u < largo)] = 2
    elif tipo == "sable":                             # hoja curva, sin guarda que se cruce; el puño con su cordón
        w = v + h * 0.2 * (u / largo) ** 2 - h * 0.05
        a, u0 = max(1.8, h / 17), largo * 0.68
        m[(u < u0) & (np.abs(w) <= a)] = 1
        m[(u < u0) & (np.abs(w) <= a) & (w < 1 - a)] = 2
        m[(u < u0) & (np.abs(w) <= a) & (w > a - 1.1)] = 3
        m[(u >= u0) & (u < u0 + 1.7) & (np.abs(w) <= a + 1.3)] = 2
        pu = (u >= u0 + 1.7) & (u < largo) & (np.abs(w) <= a * 0.72)
        m[pu] = np.where((u[pu] // 2) % 2 == 0, 1, 3)
    else:                                             # lanza con la punta ancha y su banderín roto
        m[(np.abs(v) <= 0.95) & (u < largo * 0.82)] = 1
        t = (u - largo * 0.86) / (largo * 0.14)
        punta = np.abs(v) <= h * 0.075 * np.where(t < 0, 1 + t * 2.4, 1 - t)
        m[punta & (t > -0.4) & (t < 1)] = 1
        m[punta & (t > -0.4) & (t < 1) & (v < -0.3)] = 2
        caida = largo * 0.76 - u
        tela = (v > 0.9) & (caida > 0.32 * v + np.sin(v * 0.8)) & (caida < h * 0.19 - 0.1 * v + np.sin(v * 0.8)) & (v < h * 0.34 - (caida * 1.7) % 4)
        m[tela] = 1
        m[tela & (caida < 0.32 * v + np.sin(v * 0.8) + 1.4)] = 2
    return m


LUNA_ALBA = np.array([[0, 0, 1, 1, 1, 0, 0, 0],
                      [0, 1, 1, 0, 0, 0, 0, 0],
                      [1, 1, 0, 0, 0, 0, 0, 0],
                      [1, 1, 0, 0, 0, 0, 0, 0],
                      [1, 1, 0, 0, 0, 0, 0, 0],
                      [1, 1, 1, 0, 0, 0, 0, 0],
                      [0, 1, 1, 1, 0, 0, 1, 0],
                      [0, 0, 1, 1, 1, 1, 0, 0]])


def pinta_alba(L, sellos=True):
    rng = np.random.default_rng(1107)
    sol = direccion(SOL_ALBA[0] * G, SOL_ALBA[1] * G)
    ang = L.angulo_a(sol)
    # rayos anchos y escalonados que salen del sol: dentro de un rayo el degradado se adelanta una o dos bandas
    e1 = np.cross(ARRIBA, sol)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(sol, e1)
    th = np.arctan2(L.D @ e2, L.D @ e1)
    s = np.sin(th * 7 + 0.6) + 0.6 * np.sin(th * 12 + 2.2)
    lejos = 1.3 * (ang / 72.0) ** 2                 # los rayos se adelgazan hasta acabar en punta
    nivel = ((s > 0.3 + lejos).astype(np.int64) + (s > 1.05 + lejos)) * (ang > 7)
    ini = np.array([b[0] for b in BANDAS_ALBA], dtype=np.float64)
    col = np.array([hx(b[1]) for b in BANDAS_ALBA])
    i = np.searchsorted(ini, ef_alba(L.D) + (L.bayer - 0.5) * 1.3, side="right") - 1
    L.rgb[:] = col[np.clip(i - nivel, 0, len(col) - 1)]

    def luz_para(az):
        sn = math.sin((SOL_ALBA[0] - az) * G)
        return (0.95 * sn + (0.15 if sn >= 0 else -0.15), 0.85)

    def pal_mar(az, bruma=0.0, sombra=0.0):
        """Paleta de una ola. bruma: se va al color del horizonte; sombra: toda la paleta baja de tono (pierde las crestas)."""
        w = float(lado_sol(az)) ** 0.8
        hz = mezcla(hx(BRUMA_NOCHE), hx(BRUMA_SOL), w)
        p = [mezcla(mezcla(hx(a), hx(b), w), hz, bruma) for a, b in zip(MAR_NOCHE, MAR_SOL)]
        if sombra:
            q = [mezcla(p[0], mezcla(hx("#1C2260"), hx("#3F3C90"), w), 0.6)] * 2 + p
            r = []
            for k in range(len(p)):
                x = k + 2 - 1.8 * sombra
                j = int(math.floor(x))
                r.append(mezcla(q[j], q[min(j + 1, len(q) - 1)], x - j))
            p = r
        return p

    # nubes altas y largas encendidas por abajo, más del lado del sol
    altas = [(318, 19, 120, 3.6), (286, 24, 150, 4.6), (262, 15.5, 90, 3.0), (338, 27, 110, 4.2), (238, 22, 120, 3.8), (12, 18, 100, 3.4),
             (205, 17, 90, 3.0), (48, 24, 120, 3.8), (166, 21, 100, 3.2), (96, 16, 110, 3.2), (300, 36, 170, 5.5), (130, 27, 90, 3.0)]
    for (az, el, W, gr) in altas:
        w = lado_sol(az)
        base = [mezcla(hx(a), hx(b), w) for a, b in zip(["#2C2F78", "#3A3C8C", "#5550A4", "#7E6CBC", "#B48CCC", "#E8B0CC"],
                                                        ["#8A6CC0", "#B878C0", "#EE86AE", "#FFA890", "#FFD08E", "#FFF6D8"])]
        sn = math.sin((SOL_ALBA[0] - az) * G)
        Nube(az, el, rasgada(rng, W, gr), (0.7 * sn, -1.0), base, base=False, tapa=False, orilla="brasa").pinta(L)

    # --- mar de nubes: primero el fondo (valles), luego las olas de lejos a cerca ---
    bajo = L.el < -0.2
    wq = np.floor(np.clip(lado_sol(L.az), 0, 1) ** 0.8 * 12 + 0.5) / 12.0
    lej = np.clip(np.floor(np.exp(L.el / 7.0) * 6 + 0.5) / 6.0, 0, 1)
    valle = mezcla(hx(MAR_NOCHE[0]), hx(MAR_SOL[0]), wq[:, None])
    hz = mezcla(hx(BRUMA_NOCHE), hx(BRUMA_SOL), wq[:, None])
    fondo = valle * (1 - 0.75 * lej[:, None]) + hz * 0.75 * lej[:, None]
    L.rgb[bajo] = fondo[bajo]
    # lo que queda justo debajo de la torre: cúmulos vistos desde arriba, en sombra
    hondo = L.el < -40
    if hondo.any():
        i = np.nonzero(hondo)[0]
        gx = L.D[i, 0] / -L.D[i, 1] / 0.2
        gz = L.D[i, 2] / -L.D[i, 1] / 0.2
        t = np.zeros(len(i), dtype=np.int64)
        lx, lz = frente(SOL_ALBA[0] * G)[0], frente(SOL_ALBA[0] * G)[2]
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                ix, iz = np.floor(gx) + dx, np.floor(gz) + dz
                hh = np.sin(ix * 127.1 + iz * 311.7) * 43758.5453
                hh = hh - np.floor(hh)
                h2 = np.sin(ix * 269.5 + iz * 183.3) * 24634.6345
                h2 = h2 - np.floor(h2)
                cx, cz, r = ix + 0.25 + 0.5 * hh, iz + 0.25 + 0.5 * h2, 0.42 + 0.3 * hh
                d = np.hypot(gx - cx, gz - cz) / r
                d2 = np.hypot(gx - cx - 0.22 * r * lx, gz - cz - 0.22 * r * lz) / r
                tb = (d < 1).astype(np.int64) + (d2 < 0.72) + (d2 < 0.36)
                t = np.maximum(t, tb)
        pal = np.array(pal_mar(SOL_ALBA[0] + 90, 0.0, 0.8))
        L.rgb[i] = pal[np.clip(t, 0, 3)]

    def torre(cara, cx, pie, w, h, variante, espada, lej):
        m = torre_alba(w, h, variante, espada)
        az = {"Lf": 0, "Bk": 90, "Rt": 180, "Ft": 270}[cara] + math.atan((cx - 128) / 128.0) / G
        w_ = lado_sol(az)
        if math.sin((SOL_ALBA[0] - az) * G) < 0:      # la orilla de luz, del lado del sol
            m = m[:, ::-1]
        hz = mezcla(hx(BRUMA_NOCHE), hx(BRUMA_SOL), w_)
        cu = mezcla(mezcla(hx("#4F4C9C"), hx("#8E78C2"), w_), hz, lej)
        col = {1: cu, 2: mezcla(cu, mezcla(hx("#A898D8"), hx("#FFD9A6"), w_), 0.6), 5: mezcla(cu, hx("#34347E"), 0.32),
               3: mezcla(cu, hx("#2A2A6C"), 0.55), 6: mezcla(cu, mezcla(hx("#C8B8E4"), hx("#FFDFA0"), w_), 0.6),
               7: mezcla(cu, hx("#FFF6D8"), 0.85)}
        sello(L, cara, cx, pie - m.shape[0] // 2, m, col)

    def arma(cara, cx, pie, h, lado, tipo, lej):
        az = {"Lf": 0, "Bk": 90, "Rt": 180, "Ft": 270}[cara] + math.atan((cx - 128) / 128.0) / G
        w_ = lado_sol(az)
        hz = mezcla(hx(BRUMA_NOCHE), hx(BRUMA_SOL), w_)
        cu = mezcla(mezcla(hx("#5E5AA8"), hx("#B596CC"), w_), hz, lej)
        m = arma_alba(h, tipo, {"espadon": 19, "sable": 24, "lanza": 15}[tipo])[:, ::lado]
        sello(L, cara, cx, pie - h // 2, m, {1: cu, 2: mezcla(cu, hx("#FFF6D8"), 0.55), 3: mezcla(cu, hx("#34347E"), 0.25)})

    def isla_alba(cara, cx, cy, variante, espejo, lej):
        az = {"Lf": 0, "Bk": 90, "Rt": 180, "Ft": 270}[cara] + math.atan((cx - 128) / 128.0) / G
        w_ = lado_sol(az)
        hz = mezcla(hx(BRUMA_NOCHE), hx(BRUMA_SOL), w_)
        cu = mezcla(mezcla(hx("#5552A2"), hx("#9A80C6"), w_), hz, lej)
        sello(L, cara, cx, cy, isla(variante, espejo),
              {1: cu, 2: mezcla(cu, mezcla(hx("#A898D8"), hx("#FFD9A6"), w_), 0.6), 3: mezcla(cu, hz, 0.55), 4: mezcla(cu, hx("#FFF6D8"), 0.7),
               5: mezcla(cu, hx("#34347E"), 0.3)})

    # qué siluetas se pintan después de cada fila (así las olas de más cerca les tapan el pie)
    siluetas = {
        1: [lambda: arma("Ft", 234, 139, 30, 1, "lanza", 0.62), lambda: arma("Bk", 60, 138, 28, -1, "sable", 0.55)],
        2: [lambda: torre("Lf", 164, 146, 12, 46, 1, False, 0.42), lambda: torre("Bk", 118, 146, 11, 40, 2, False, 0.35),
            lambda: arma("Rt", 196, 143, 44, 1, "sable", 0.5), lambda: arma("Lf", 226, 142, 38, -1, "espadon", 0.55)],
        3: [lambda: torre("Ft", 92, 150, 18, 62, 0, True, 0.2), lambda: torre("Rt", 78, 150, 15, 54, 2, False, 0.22),
            lambda: arma("Ft", 30, 147, 50, -1, "lanza", 0.42)],
    }
    if sellos:
        isla_alba("Lf", 60, 92, 1, False, 0.35)
        isla_alba("Bk", 196, 96, 2, True, 0.3)
    for k, (e0, e1, bruma) in enumerate(FILAS_ALBA):
        H = (e1 - e0) * G * K
        cosr = math.cos(e0 * G)
        az = rng.uniform(0, 20)
        fin = az + 360
        sombra = min(1.0, max(0.0, (-e0 - 22) / 30.0))
        while az < fin:
            W = H * rng.uniform(2.3, 3.5)
            b = cumulo(rng, W, H * rng.uniform(0.8, 1.1), rng.uniform(-1, 1), rmin=max(1.3, min(6.0, H * 0.2)))
            Nube(az % 360, e0 + rng.uniform(-0.12, 0.12) * (e1 - e0), b, luz_para(az % 360), pal_mar(az, bruma, sombra),
                 base=False, tapa=H > 6, z1=0.22, z2=0.50).pinta(L)
            az += W / K / G / cosr * rng.uniform(0.45, 0.72)
        if sellos:
            for f in siluetas.get(k, []):
                f()

    if sellos:
        sello(L, "Bk", 216, 40, LUNA_ALBA, {1: hx("#FFF6E0")})
        rs = np.random.default_rng(88)

        def noche(v):
            e = float(ef_alba(v))
            return 0.0 if e < 60 else min(1.0, (e - 60) / 50.0)
        estrellas(L, rs, 110, np.array([[1.0]]), [(255, 246, 224, 1.0), (200, 196, 255, 0.9), (255, 200, 210, 0.8)], noche, el_min=14.0)
        estrellas(L, rs, 16, np.ones((2, 2)), [(255, 246, 224, 1.0), (255, 214, 190, 1.0)], noche, el_min=20.0)
        cruz = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], dtype=np.float64)
        estrellas(L, rs, 5, cruz, [(255, 250, 236, 1.0)], noche, el_min=30.0)


def alba():
    L = Lienzo(CARAS[:5], N)
    pinta_alba(L, True)
    Ld = Lienzo(["Dn"], N)          # Dn sale de 256: un cuadrito por punto, misma función de dirección que los lados
    pinta_alba(Ld, False)
    cubo = guardar_cielo("Alba", L, Ld)
    informe_costuras("Alba", cubo)
    vistas("Alba", cubo, (292, 6), (118, 10), extra=[((30, 2), None), ((215, 18), None), ((300, -22), None)])
    Image.fromarray(panorama(cubo, el0=-36)).save(os.path.join(SAL, "CieloAlba_panorama.png"))


# ----------------------------------------------------------------------------
# CIELO FUNDICIÓN (la caverna del Autómata en Ruinas): no es cielo, es la bóveda
# de una caverna colosal con un hueco en el techo por donde entra el día.
# ----------------------------------------------------------------------------
LUZ_FUNDICION = (120.0, 30.0)    # rumbo hacia donde CAEN los rayos del hueco (lo más claro de la bóveda); el cielo más crema del hueco queda al lado contrario (az 300)
BANDAS_FUNDICION = [
    (-90, "#0A0607"), (-30, "#160A0A"), (-12, "#3A1509"), (-5, "#8A3A12"), (-1, "#E28A2C"), (3, "#C8641E"), (6, "#9A4520"), (10, "#6E3324"),
    (14, "#52292C"), (19, "#44283A"), (25, "#3C2B44"), (32, "#352F4A"), (40, "#2F3850"), (48, "#2B4253"), (56, "#2B4C55"), (64, "#30575A"),
]
CIELO_HUECO = [(-1, "#FFF7E0"), (7, "#FBEED0"), (13, "#E6EEDC"), (19, "#C6E5EA"), (26, "#A6D7EE"), (34, "#8CC7EA"), (44, "#7AB8E2")]
CAPAS_FUNDICION = ["#51607C", "#1F1B30", "#0F0A12"]      # lejos (pálido y azulado), medio, cerca (casi negro)
AMBAR_F = "#FFB629"


def _dif(az, a0):
    return (az - a0 + 180.0) % 360.0 - 180.0


def _azar3(D, celda, semilla):
    """Valor fijo 0..1 por bloque cúbico de direcciones: da piedra en bloques sin costuras."""
    q = np.floor(D * celda + 100.0).astype(np.int64)
    h = (q[:, 0] * 73856093 + q[:, 1] * 19349663 + q[:, 2] * 83492791 + semilla * 1299721) % 4294967296
    h = (h * 2654435761) % 4294967296
    return h / 4294967296.0


def _local(L, az0, el0):
    """Coordenadas planas (x a la derecha, y arriba, en grados) alrededor de un punto de la bóveda: rectas de verdad (círculos máximos), sin costuras."""
    c = direccion(az0 * G, el0 * G)
    r = derecha(az0 * G)
    u = np.cross(c, r)
    if u[1] < 0:
        u = -u
    dc = L.D @ c
    x = np.arctan2(L.D @ r, dc) / G
    y = np.arcsin(np.clip(L.D @ u, -1, 1)) / G
    return x, y, dc > 0.25


def _engrane(x, y, r, dientes=12, alto=None, rayos=4, giro=0.0):
    """Engrane visto de frente: aro con dientes cuadrados, rayos y cubo. x, y en grados respecto a su centro."""
    alto = alto or r * 0.16
    rr = np.hypot(x, y)
    th = np.arctan2(y, x) + giro
    diente = np.cos(th * dientes) > 0.0
    aro = (rr <= r) & (rr > r * 0.72)
    dnt = (rr > r) & (rr <= r + alto) & diente
    cubo = rr <= r * 0.26
    ray = (np.abs(np.sin(th * rayos / 2.0)) * rr < r * 0.085) & (rr <= r * 0.8)
    hoyo = rr <= r * 0.09
    return (aro | dnt | cubo | ray) & ~hoyo


def _cabeza(x, y, s=1.0, chueca=0.0):
    """Cabeza de autómata colgada: (silueta, ojo, rendija). x, y en grados; s = tamaño."""
    x = x / s + chueca * y / s
    y = y / s
    caja = (np.abs(x) < 4.6) & (y > -3.0) & (y < 2.4)
    techo = (np.abs(x) < 5.4) & (y >= 2.4) & (y < 3.5)
    quijada = (np.abs(x) < 3.6) & (y > -4.3) & (y <= -3.0)
    dientes = quijada & (y < -3.6) & (np.floor((x + 20) / 0.9) % 2 == 0)
    chim = (x > -3.9) & (x < -2.1) & (y >= 3.5) & (y < 5.6)
    boca = (x > -4.3) & (x < -1.7) & (y >= 5.0) & (y < 5.8)
    ant = ((np.abs(x - 2.6) < 0.35) & (y >= 3.5) & (y < 5.6)) | ((x > 2.25) & (x < 3.9) & (np.abs(y - 5.6) < 0.35)) | ((np.abs(x - 3.6) < 0.35) & (y >= 5.6) & (y < 7.0))
    sil = caja | techo | (quijada & ~dientes) | chim | boca | ant
    rendija = (np.abs(x) < 3.9) & (y > 0.1) & (y < 1.7)
    ojo = (np.abs(x - 1.3) < 1.15) & (y > -0.3) & (y < 2.0)
    return sil, ojo, rendija


def pinta_fundicion(L, sellos=True):
    rng = np.random.default_rng(71)
    az, el, D = L.az % 360.0, L.el, L.D
    ro = 90.0 - el
    azl, _ = LUZ_FUNDICION
    hacia = np.cos(_dif(az, azl) * G)                 # 1 = del lado donde caen los rayos

    # --- roca de la bóveda: bandas café-violeta abajo, verde azulado arriba, partida en bloques ---
    L.rgb[:] = bandas(L, el, BANDAS_FUNDICION, ancho=1.6)
    b1, b2 = _azar3(D, 7.0, 3), _azar3(D, 2.6, 5)
    roca = el > 9
    tono = 1.0 + (b1 - 0.5) * 0.20 + (b2 - 0.5) * 0.16
    L.rgb[roca] *= tono[roca, None]
    veta = roca & (b2 > 0.78) & (el > 22)           # manchones verde azulado (humedad)
    L.rgb[veta] = mezcla(L.rgb[veta], hx("#1E4A4C"), 0.35)
    # el lado donde pega la luz del hueco se ve un poco más claro y frío
    cl = np.clip(hacia, 0, 1)[:, None] * np.clip((el - 18) / 40.0, 0, 1)[:, None]
    L.rgb[:] = mezcla(L.rgb, hx("#4A6A78"), 0.0) * (1 - 0.22 * cl) + hx("#4A6A78") * 0.22 * cl

    def capa_color(k, mas=0.0):
        """Color de la capa k (0 lejos, 2 cerca) con el resplandor de los hornos por abajo."""
        col = np.tile(hx(CAPAS_FUNDICION[k]), (len(el), 1))
        g = np.clip((24.0 - el) / 24.0, 0, 1) * (0.55, 0.42, 0.22)[k]
        col = col * (1 - g[:, None]) + hx("#A04A1C") * g[:, None]
        return col * (1.0 + mas)

    def pon(M, k, mas=0.0, filo=None):
        col = capa_color(k, mas)
        L.rgb[M] = col[M]
        if filo is not None:
            L.rgb[filo & M] = mezcla(col[filo & M], hx("#FFB629"), 0.45)

    def puente(k, az0, el0, medio, grueso=1.1, arm=3.2, paso=9.0, pilares=True):
        x, y, ok = _local(L, az0, el0)
        ok = ok & (np.abs(x) < medio)
        via = ok & (np.abs(y) < grueso)
        cuerda = ok & (np.abs(y + arm) < grueso * 0.45)
        f = (x / paso) % 1.0
        cruz = ok & (y < 0) & (y > -arm) & ((np.abs(f - (-y / arm)) < 0.09) | (np.abs((1 - f) - (-y / arm)) < 0.09) | (f < 0.07))
        M = via | cuerda | cruz
        if pilares:
            pil = ok & (y < 0) & (np.abs(((x / (paso * 2.5)) % 1.0) - 0.5) < 0.05) & (el > 2)
            M |= pil
        pon(M, k, 0.0, via & (y < -grueso * 0.55))
        pon(via & (y > grueso * 0.5), k, 0.35)

    def tubo(k, az0, el0, ang, largo, grueso=1.6):
        x, y, ok = _local(L, az0, el0)
        ca, sa = math.cos(ang * G), math.sin(ang * G)
        s, t = x * ca + y * sa, -x * sa + y * ca
        M = ok & (np.abs(s) < largo) & (np.abs(t) < grueso)
        aros = M & (((s + 100) % 7.0) < 0.9)
        pon(M, k)
        pon(M & (t > grueso * 0.35), k, 0.4)
        pon((ok & (np.abs(s) < largo) & (np.abs(t) < grueso * 1.35) & (((s + 100) % 7.0) < 0.9)), k, -0.15)

    def cadena(k, az0, el1, el0, gancho=True, w=0.42):
        d = _dif(az, az0) * np.cos(el * G)
        M = (np.abs(d) < w) & (el < el1) & (el > el0) & ((np.floor(el / 0.75) % 2 == 0) | (np.abs(d) < w * 0.45))
        if gancho:
            M |= (np.abs(d) < w * 2.4) & (el <= el0) & (el > el0 - 1.0)
            M |= (np.abs(d - w * 2.0) < w * 0.9) & (el <= el0 - 1.0) & (el > el0 - 2.6)
            M |= (d > -w * 2.6) & (d < w * 2.9) & (el <= el0 - 2.6) & (el > el0 - 3.4)
            M |= (np.abs(d + w * 2.2) < w * 0.8) & (el <= el0 - 1.9) & (el > el0 - 2.9)
        pon(M, k)

    def engrane(k, az0, el0, r, dientes, piso, giro=0.0, monte=True):
        """Engrane a medio enterrar: sólo se ve de `piso` grados (bajo su centro) para arriba, y un montón de roca lo tapa por abajo."""
        x, y, ok = _local(L, az0, el0)
        M = ok & _engrane(x, y, r, dientes, giro=giro) & (y > piso + 1.6 * np.sin(x * 0.5))
        pon(M, k)
        rr = np.hypot(x, y)
        pon(M & (rr > r * 0.9) & (rr <= r) & (y > 0), k, 0.45)                    # canto que agarra la luz de arriba
        pon(M & (rr <= r * 0.78) & (rr > r * 0.72), k, -0.25)

    def rayos(fuerza):
        """Rayos de luz escalonados que bajan del hueco hacia el rumbo LUZ_FUNDICION."""
        tot = np.zeros(len(el))
        for (c, w, f) in ((-31, 5.0, 0.45), (-17, 7.5, 0.75), (0, 10.0, 1.0), (15, 6.0, 0.7), (27, 4.0, 0.4), (-45, 3.0, 0.25), (41, 3.5, 0.25)):
            d = _dif(az, azl + c)
            ancho = w * (0.55 + 0.45 * np.clip((ro - 20) / 50.0, 0, 1))             # se abren al bajar
            tot = np.maximum(tot, f * (np.abs(d) * np.sin(np.clip(ro, 8, 90) * G) < ancho * 0.5))
        baja = np.clip(1.0 - (ro - 22.0) / 62.0, 0, 1)
        baja = np.floor(baja * 5.0 + L.bayer * 0.9) / 5.0                           # escalones
        t = (tot * baja * fuerza * (ro > 14) * (el > 3))[:, None]
        L.rgb[:] = L.rgb * (1 - t) + hx("#FFF0C4") * t

    # --- capa lejana: pálida y azulada ---
    engrane(0, 122, 27, 19.0, 14, -9.0, giro=0.1)
    engrane(0, 338, 24, 12.0, 10, -6.0, giro=0.4)
    puente(0, 215, 23, 46, 0.8, 2.4, 7.0)
    tubo(0, 20, 42, 12, 30, 1.2)
    tubo(0, 268, 34, -8, 26, 1.0)
    for a0, e1, e0 in ((150, 70, 36), (170, 66, 30), (40, 68, 40), (310, 70, 38), (255, 64, 31)):
        cadena(0, a0, e1, e0, w=0.3)
    # cascadas delgadas de metal fundido, a lo lejos
    for (a0, e1, e0, w) in ((28, 31, 3, 0.5), (96, 26, 3, 0.4), (163, 34, 3, 0.55), (236, 28, 3, 0.4), (301, 33, 3, 0.5), (345, 22, 3, 0.35)):
        d = _dif(az, a0 + 0.6 * np.sin(el * 0.5)) * np.cos(el * G)
        M = (np.abs(d) < w) & (el < e1) & (el > e0)
        L.rgb[M & ~((np.floor(el / 1.1 + a0) % 5 == 0))] = hx("#FF9A22")
        L.rgb[(np.abs(d) < w * 0.4) & (el < e1 - 2) & (el > e0)] = hx("#FFE28A")
        hal = (np.abs(d) < w * 3.2) & ~(np.abs(d) < w) & (el < e1) & (el > e0)
        L.rgb[hal] = mezcla(L.rgb[hal], hx("#D8601C"), 0.30)
        boca = (np.abs(d) < w * 4) & (el >= e1) & (el < e1 + 1.4)                   # el canal de donde cae
        L.rgb[boca] = capa_color(1)[boca]
    rayos(0.30)

    # --- capa media ---
    engrane(1, 22, 30, 13.0, 10, -5.0, giro=0.2)
    engrane(1, 196, 20, 21.0, 16, -4.0, giro=0.05)
    puente(1, 92, 33, 40, 1.2, 3.6, 9.0)
    tubo(1, 300, 47, 18, 34, 1.9)
    tubo(1, 330, 38, 82, 14, 1.5)
    tubo(1, 150, 52, -14, 22, 1.5)
    # cabeza colgada de su grúa, con el ojo apenas encendido: el guiño
    x, y, ok = _local(L, 250, 41)
    viga = ok & (x > -17) & (x < 9) & (np.abs(y - 13.5) < 1.0)
    torre = ok & (np.abs(x + 15) < 1.3) & (y < 13.5) & (el > 8)
    tirante = ok & (x > -15) & (x < -4) & (np.abs((y - 13.5) + (x + 4) * 0.9 + 9.9) < 0.6) & (y < 13.5)
    cab = ok & ((np.abs(np.abs(x) - 3.0) < 0.35) & (y >= 5.0) & (y < 13.5) & ((np.floor(y / 0.8) % 2 == 0) | (np.abs(np.abs(x) - 3.0) < 0.16)))
    sil, ojo, ren = _cabeza(x, y, 1.5, 0.06)
    pon(viga | torre | tirante | cab | (ok & sil), 1)
    pon(ok & sil & (y > 3.6) & (y < 5.2), 1, 1.1)
    pon(viga & (y > 13.9), 1, 1.1)
    pon(ok & sil & (np.abs(x + 0.06 * y) < 6.9) & (np.abs(x + 0.06 * y) > 6.0) & (y > -4.5) & (y < 3.6), 1, 0.6)
    L.rgb[ok & ren] = hx("#0C080E")
    L.rgb[ok & ojo] = hx("#7A4A16")
    xo, yo = x / 1.5 + 0.06 * y / 1.5 - 1.3, y / 1.5 - 0.85
    L.rgb[ok & (np.abs(xo) < 0.75) & (np.abs(yo) < 0.75)] = hx("#E89A26")
    L.rgb[ok & (np.abs(xo) < 0.3) & (np.abs(yo) < 0.3)] = hx("#FFE9A6")
    halo = ok & ~ojo & (np.abs(xo) < 2.0) & (np.abs(yo) < 2.0) & sil
    L.rgb[halo] = mezcla(L.rgb[halo], hx("#A85A1A"), 0.35)
    for a0, e1, e0 in ((70, 62, 44), (118, 66, 47), (205, 60, 42), (285, 62, 50)):
        cadena(1, a0, e1, e0, w=0.42)
    rayos(0.16)

    # --- capa cercana: casi negra, con filo ámbar por abajo ---
    engrane(2, 302, 12, 24.0, 16, 2.0, giro=0.12)
    puente(2, 338, 37, 30, 1.5, 4.4, 10.0, pilares=False)
    tubo(2, 196, 49, 9, 21, 2.3)
    tubo(2, 213, 40, 84, 9, 1.9)
    # grúa y cabeza apagada, cerca
    x, y, ok = _local(L, 62, 39)
    viga = ok & (x > -10) & (x < 24) & (np.abs(y - 16.0) < 1.3)
    torre = ok & (np.abs(x - 21) < 1.8) & (y < 16.0) & (el > 6)
    f = ((y + 60) / 5.0) % 1.0
    celos = ok & (np.abs(x - 21) < 1.8) & (y < 16.0) & ((np.abs(f - (x - 19.2) / 3.6) < 0.12) | (f < 0.1))
    tirante = ok & (x > 6) & (x < 21) & (np.abs((y - 16.0) + (21 - x) * 0.0 + (x - 6) * 0.72 - 0.0) < 0.7) & (y < 16.0) & (y > 4)
    cab = ok & ((np.abs(np.abs(x) - 3.6) < 0.45) & (y >= 4.4) & (y < 16.0) & ((np.floor(y / 1.0) % 2 == 0) | (np.abs(np.abs(x) - 3.6) < 0.2)))
    sil, ojo, ren = _cabeza(x, y, 1.45, -0.09)
    pon(viga | torre | tirante | cab | (ok & sil), 2)
    L.rgb[celos] = capa_color(2, 0.9)[celos]
    pon(viga & (y > 16.6), 2, 0.9)
    pon(ok & sil & (y > 3.5) & (y < 4.6), 2, 0.9)
    L.rgb[ok & ren] = hx("#07050A")
    L.rgb[ok & ojo] = hx("#2A2630")                                                   # ojo apagado
    xo, yo = x / 1.45 - 0.09 * y / 1.45 - 1.3, y / 1.45 - 0.85
    L.rgb[ok & (np.abs(xo) < 0.45) & (np.abs(yo) < 0.45)] = hx("#0B080E")
    for a0, e1, e0 in ((8, 60, 33), (135, 58, 36), (172, 62, 45), (236, 60, 47), (322, 58, 46)):
        cadena(2, a0, e1, e0, w=0.6)

    # --- perfil de roca y hornos en el horizonte (queda detrás del muro de la arena) ---
    pico = 5.0 + 5.0 * azar_az(az, 9.0, 4) + 3.0 * azar_az(az + 3.0, 4.0, 9) + 2.0 * np.sin(az * G * 3)
    horno = (azar_az(az, 9.0, 12) > 0.72)
    M = (el < pico) & (el > -40)
    L.rgb[M] = mezcla(hx("#1A0C0C"), hx("#3A1408"), np.clip((2 - el[M]) / 14.0, 0, 1)[:, None])
    bocaH = M & horno & (el > 0.8) & (el < 3.4) & (np.abs((az % 9.0) - 4.5) < 1.6)
    L.rgb[bocaH] = hx("#FFB629")
    L.rgb[bocaH & (el < 2.4) & (np.abs((az % 9.0) - 4.5) < 0.8)] = hx("#FFE9A6")
    chim = horno & (np.abs((az % 9.0) - 7.2) < 0.6) & (el >= pico) & (el < pico + 5.0)
    L.rgb[chim] = hx("#1A0C0C")

    # --- el hueco del techo ---
    Rh = (24.0 + 4.0 * np.sin((az * 2 + 40) * G) + 2.5 * np.sin((az * 3 + 70) * G) + 3.0 * (azar_az(az, 9.0, 21) - 0.5) + 2.0 * (azar_az(az + 4, 5.0, 23) - 0.5))
    Rh = np.where(ro < 6, 24.0, Rh)
    borde = Rh + 5.0 + 5.0 * azar_az(az + 2.0, 7.0, 31) + 3.0 * (_azar3(D, 9.0, 8) > 0.5)
    anillo = (ro >= Rh) & (ro < borde)
    # piedra rota en bloques alrededor del hueco: tostada donde pega el sol, con musgo encendido
    sol = np.clip(hacia * 0.5 + 0.5, 0, 1)
    b3 = _azar3(D, 11.0, 14)
    piedra = mezcla(hx("#3A2E3A"), hx("#B79462"), (np.floor(sol * 4 + 0.5) / 4.0)[:, None]) * (0.86 + 0.28 * b3)[:, None]
    L.rgb[anillo] = piedra[anillo]
    junta = anillo & (_azar3(D, 11.0, 14) != _azar3(D + np.array([0.012, 0.0, 0.012]), 11.0, 14))
    L.rgb[junta] *= 0.72
    musgo = anillo & ((_azar3(D, 16.0, 40) > 0.70) | (ro < Rh + 1.6))
    L.rgb[musgo] = mezcla(hx("#1F4A30"), hx("#A6DC4A"), (np.floor(sol * 3 + 0.5) / 3.0)[:, None])[musgo] * (0.8 + 0.3 * _azar3(D, 16.0, 41))[musgo, None]
    # el tiro del hueco: del lado contrario al sol se ve su pared iluminada
    pared = 1.5 + 7.5 * np.clip(hacia, 0, 1) ** 0.7
    tiro = (ro < Rh) & (ro >= Rh - pared)
    fila = np.floor((Rh - ro) / 2.0)
    pt = mezcla(hx("#6E5A52"), hx("#F1D9A0"), np.clip(sol * 1.1 - 0.12 * fila, 0, 1)[:, None]) * (0.9 + 0.2 * _azar3(D, 13.0, 15))[:, None]
    L.rgb[tiro] = pt[tiro]
    L.rgb[tiro & (((Rh - ro) % 2.0) < 0.45)] *= 0.78
    # el cielo de afuera: crema hacia el sol (rumbo contrario a los rayos), azul claro al otro lado
    hueco = ro < Rh - pared
    sol_v = direccion((azl + 180.0) * G, 66 * G)
    cie = bandas(L, L.angulo_a(sol_v), CIELO_HUECO, ancho=2.2)
    L.rgb[hueco] = cie[hueco]
    # raíces y lianas que cuelgan de la orilla, a contraluz
    for i in range(34):
        a0 = rng.uniform(0, 360)
        largo = rng.uniform(3.0, 13.0) * (1.25 if rng.random() < 0.3 else 0.8)
        w = rng.uniform(0.5, 0.9)
        fase = rng.uniform(0, 6.28)
        verde = rng.random() < 0.45
        d = _dif(az, a0) * np.sin(np.clip(ro, 3, 90) * G) + 0.4 * np.sin(ro * 0.55 + fase)
        r1 = np.interp(a0, np.arange(0, 361, 1.0), 24.0 + 4.0 * np.sin((np.arange(0, 361, 1.0) * 2 + 40) * G) + 2.5 * np.sin((np.arange(0, 361, 1.0) * 3 + 70) * G))
        M = (np.abs(d) < w * (0.45 + 0.55 * np.clip((ro - (r1 - largo)) / largo, 0, 1))) & (ro < r1 + 3.0) & (ro > r1 - largo) & (np.abs(_dif(az, a0)) < 40)
        L.rgb[M] = hx("#2C5A2A") if verde else hx("#2A1C18")
        if verde:                                                                   # hojitas encendidas
            hj = (np.abs(d) < w + 0.7) & (ro < r1 + 1.0) & (ro > r1 - largo) & (np.floor(ro / 1.1 + i) % 3 == 0) & (np.abs(_dif(az, a0)) < 40)
            L.rgb[hj] = hx("#8FD048") if math.cos(_dif(a0, azl) * G) > -0.2 else hx("#3F7A34")
    # estalactitas alrededor (cerca, oscuras)
    cel = azar_az(az, 6.0, 61)
    frac = (az % 6.0) / 6.0
    est = (cel > 0.55) & (ro >= borde - 1.0) & (ro < borde + (2.0 + 9.0 * cel) * (1.0 - np.abs(frac - 0.5) * 2.0))
    L.rgb[est] = mezcla(hx("#1A1420"), hx("#5A4A44"), (np.clip(hacia, 0, 1) * 0.6)[:, None])[est]

    # --- chispas cuadradas que suben de los hornos ---
    if sellos:
        def bajas(v):
            e = math.asin(v[1]) / G
            return math.exp(-max(e - 8, 0) / 15.0)
        uno = np.array([[1.0]])
        estrellas(L, rng, 380, uno, [(255, 182, 41, 1.0), (255, 140, 40, 1.0), (255, 233, 166, 1.0), (226, 90, 30, 0.9)], bajas, el_min=7.0)
        estrellas(L, rng, 90, np.ones((2, 2)), [(255, 182, 41, 1.0), (255, 214, 120, 1.0)], bajas, el_min=9.0)
        estrellas(L, rng, 50, np.array([[1.0], [0.6], [0.3]]), [(255, 160, 50, 1.0)], bajas, el_min=10.0)
        # polvo dorado dentro de los rayos
        def en_rayo(v):
            e = math.asin(v[1]) / G
            a = math.atan2(v[2], v[0]) / G
            return 1.0 if abs((a - azl + 180) % 360 - 180) < 30 and 20 < e < 62 else 0.0
        estrellas(L, rng, 70, uno, [(255, 244, 214, 0.8), (206, 234, 240, 0.7)], en_rayo, el_min=20.0)


def fundicion():
    L = Lienzo(CARAS[:5], N)
    pinta_fundicion(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta_fundicion(Ld, False)
    cubo = guardar_cielo("Fundicion", L, Ld)
    informe_costuras("Fundicion", cubo)
    vistas("Fundicion", cubo, (95, 38), (250, 44), extra=[((60, 66), None), ((320, 30), None), ((190, 30), None)])


# ----------------------------------------------------------------------------
# CIELO NIDO (la boca del volcán del Fénix de Ceniza): noche cubierta de humo.
# Nubes de panza encendida y lomo frío, claros índigo con estrellas, el humo
# abierto en espiral en el cenit con la constelación del ave, y un cometa de ceniza.
# ----------------------------------------------------------------------------
COMETA_NIDO = (20.0, 30.0)       # (azimut desde +X hacia +Z, altura): de ese lado va la luz del juego
BANDAS_NIDO = [
    (-90, "#0A0508"), (-20, "#1A080C"), (-6, "#4A1410"), (0, "#7A2616"), (4, "#642020"), (8, "#4E1C2A"), (12, "#3C1B36"),
    (16, "#2E1D44"), (21, "#252252"), (27, "#1F2862"), (34, "#1B2A6C"), (42, "#182668"), (51, "#14205C"), (61, "#111A4E"), (72, "#0E1542"),
]
HUECO_NIDO = [(-1, "#3146A8"), (5, "#2A3D9C"), (9, "#24348C"), (13, "#1E2C7C"), (17, "#19256C"), (21, "#151F5E")]
HUMO_NIDO = ["#0E0A22", "#171436", "#221F4C", "#37347A", "#55275E", "#86203A", "#C44E2C", "#F6963E"]     # sombra fría -> lomo morado azulado -> vino -> carmesí -> cobre -> orilla al rojo
ESPIRAL_NIDO = ["#0E0A22", "#171436", "#242150", "#37347A", "#4C4A98"]
FILO_FRIO = "#7C86D8"
# la constelación del ave, en grados alrededor del cenit (y = hacia donde apunta la cabeza): estrellas (x, y, tamaño) y líneas entre ellas
AVE_NIDO = [(0, 10.5, 2), (0, 6.5, 1), (0, 2, 3), (0, -3, 1), (-2.8, -9.5, 2), (2.8, -9.5, 2), (0, -7, 1),            # 0 cabeza, 1 cuello, 2 corazón, 3 vientre, 4-5 cola, 6 cola centro
            (-4.5, 4.5, 1), (-9.5, 8.5, 2), (-15, 5, 2), (-11.5, 0.5, 1), (-6.5, -1.5, 1),                              # ala izquierda: 7 hombro, 8 codo, 9 punta, 10, 11
            (4.5, 4.5, 1), (9.5, 8.5, 2), (15, 5, 2), (11.5, 0.5, 1), (6.5, -1.5, 1)]                                   # ala derecha: 12–16
AVE_LINEAS = [(0, 1), (1, 2), (2, 3), (3, 6), (6, 4), (6, 5), (2, 7), (7, 8), (8, 9), (9, 10), (10, 11), (11, 3), (2, 12), (12, 13), (13, 14), (14, 15), (15, 16), (16, 3)]


class NubeNido(Nube):
    def filo_frio(self, L, col, sx):
        """Orilla de luz fría (cielo y cometa) en el lomo de la nube."""
        X, Y, ok = self.local(L.D)
        idx = np.nonzero(ok)[0]
        if len(idx) == 0:
            return
        X, Y = X[idx], Y[idx]
        d = self.tono(X, Y, True) >= 0
        fuera = (self.tono(X + sx, Y + 1.2, True) < 0) | (self.tono(X, Y + 1.2, True) < 0)
        L.rgb[idx[d & fuera & (Y > 0.42 * self.alto)]] = col


def _punto(az, el):
    """Cuadrito (cara, x, y) que mira hacia (az, el) en grados."""
    c, px, py = buscar(direccion(az * G, el * G)[None])
    return CARAS[int(c[0])], int(px[0]), int(py[0])


def _pluma_nido(x, y, largo, ancho, ang):
    """Pluma gigante petrificada: (silueta, raquis, barbas, lado izquierdo). x, y en grados desde su base; ang = cuánto se ladea (grados, + hacia la derecha)."""
    ca, sa = math.cos(ang * G), math.sin(ang * G)
    s = x * sa + y * ca                      # a lo largo
    t = x * ca - y * sa                      # a lo ancho
    t = t + 0.0022 * (s - largo * 0.5) ** 2 - 0.0022 * (largo * 0.5) ** 2      # un poco curva
    f = np.clip(s / largo, 0, 1)
    w = ancho * np.sin(np.pi * np.clip((f - 0.08) / 0.92, 0, 1) ** 0.7) ** 0.75
    w = w - 0.55 * (((s - np.abs(t) * 1.0) % 3.4) < 0.9)                         # orilla aserrada por las barbas
    w = np.floor(w / 0.7) * 0.7                                                  # escalones gordos
    w = np.where(f < 0.14, np.maximum(w, 0.6), w)                                # el cañón
    sil = (s > -6) & (s < largo) & (np.abs(t) < w + 0.01)
    raquis = sil & (np.abs(t) < 0.45 * (1.15 - f))
    barbas = sil & ~raquis & (((s - np.abs(t) * 1.0) % 3.4) < 0.5) & (f > 0.14)
    muesca = (np.abs(t) > w * 0.35) & ((((s - np.abs(t) * 1.0) + 1.0) % 10.2) < 1.9) & (f > 0.3) & (f < 0.85) & (t > 0)
    return sil & ~muesca, raquis, barbas & ~muesca, t < 0


def pinta_nido(L, sellos=True):
    rng = np.random.default_rng(88)
    az, el, D = L.az % 360.0, L.el, L.D
    ro = 90.0 - el
    azc, elc = COMETA_NIDO
    cometa = direccion(azc * G, elc * G)
    angc = L.angulo_a(cometa)

    # --- el cielo: resplandor del volcán abajo, franja índigo, noche arriba; más claro hacia el cometa ---
    L.rgb[:] = bandas(L, el - 6.0 * np.exp(-(angc / 38.0) ** 2), BANDAS_NIDO, ancho=1.6)
    hu = bandas(L, ro, HUECO_NIDO, ancho=1.6)
    m = ro + (L.bayer - 0.5) * 1.6 < 23
    L.rgb[m] = hu[m]
    if sellos:
        uno = np.array([[1.0]])
        mas = np.array([[0, 0.55, 0], [0.55, 1, 0.55], [0, 0.55, 0]])
        estrellas(L, rng, 520, uno, [(214, 222, 255, 0.85), (255, 236, 200, 0.8), (150, 170, 240, 0.7), (120, 140, 220, 0.55)], el_min=20.0)
        estrellas(L, rng, 40, np.ones((2, 2)), [(226, 232, 255, 0.9), (255, 230, 190, 0.9)], el_min=24.0)
        estrellas(L, rng, 14, mas, [(240, 244, 255, 1.0), (255, 226, 170, 1.0)], el_min=26.0)

    def luz_para(a):
        return math.sin((azc - a) * G)

    # --- el humo en espiral alrededor del hueco del cenit ---
    bolas = []
    brazos = 4
    for j in range(brazos):
        th0 = j * 2 * math.pi / brazos + rng.uniform(-0.2, 0.2) + 0.5
        ro_g = 23.0
        while ro_g < 60.0:
            sp = (ro_g - 23.0) / 40.0
            th = th0 + 1.7 * math.log(ro_g / 22.0)
            r = 7.0 + 13.0 * sp
            rr = ro_g * G * K
            tmax = 4 if sp < 0.3 else 3
            lx, ly = -math.cos(th), -math.sin(th)
            for k in range(4):
                rk = r * (rng.uniform(0.85, 1.15) if k == 0 else rng.uniform(0.42, 0.72))
                des = 0.0 if k == 0 else r * rng.uniform(0.55, 1.05)
                an = rng.uniform(0, 2 * math.pi)
                xb = rr * math.cos(th) + des * math.cos(an)
                yb = rr * math.sin(th) + des * math.sin(an)
                clave = math.hypot(xb, yb) + rng.uniform(-0.5, 0.5) * r
                if np.dot(direccion(th, (90.0 - ro_g) * G), cometa) > math.cos(27 * G):      # nada de humo delante del cometa
                    continue
                if np.dot(direccion(th, (90.0 - ro_g) * G), direccion(252 * G, 56 * G)) > math.cos(13 * G):     # ni sobre el penacho del volcán
                    continue
                bolas.append((clave, xb, yb, rk * rng.uniform(1.0, 1.2), rk, tmax if k == 0 else 3, lx, ly))
            ro_g += r / (G * K) * rng.uniform(0.95, 1.35)
    n = 26
    for i in range(n):                              # la pared del hueco: anillo de bolitas encendidas por dentro
        th = i * 2 * math.pi / n + rng.uniform(-0.05, 0.05)
        rr = (23.0 + 2.4 * math.sin(3 * th + 1) + rng.uniform(-1.2, 1.2)) * G * K
        r = rng.uniform(4.5, 9.0)
        bolas.append((rr, rr * math.cos(th), rr * math.sin(th), r, r, 4, -math.cos(th), -math.sin(th)))
    bolas.sort(key=lambda b: -b[0])
    nb = NubeCenit(0, 0, [b[1:] for b in bolas], (0, 1), [hx(c) for c in ESPIRAL_NIDO], base=False, tapa=False, orilla=False, quita=0.20, enc=0.15)
    nb.pinta(L)
    X, Y, ok = nb.local(L.D)                        # la orilla que mira al hueco arde con la luz del volcán que sube por él
    idx = np.nonzero(ok)[0]
    if len(idx):
        X, Y = X[idx], Y[idx]
        d = nb.tono(X, Y, True) >= 0
        rr = ro[idx]
        for (f, col, hasta) in ((0.90, "#55275E", 46.0), (0.935, "#86203A", 54.0), (0.965, "#C44E2C", 50.0), (0.985, "#F6963E", 36.0)):
            orilla = d & (nb.tono(X * f, Y * f, True) < 0) & (rr < hasta)
            L.rgb[idx[orilla]] = hx(col)

    # --- la constelación del ave dentro del hueco (el guiño) ---
    giro = (azc + 180.0) * G                        # la cabeza apunta al lado contrario del cometa: se ve derecha al mirar hacia él
    X = ro * np.cos(az * G - giro)                  # hacia la cabeza
    Y = ro * np.sin(az * G - giro)
    bx, by = Y, X                                   # x del ave = a la derecha de quien mira hacia el cometa
    cerca = ro < 24
    lin = np.zeros(len(el), dtype=bool)
    for (a, b) in AVE_LINEAS:
        x0, y0, x1, y1 = AVE_NIDO[a][0], AVE_NIDO[a][1], AVE_NIDO[b][0], AVE_NIDO[b][1]
        dx, dy = x1 - x0, y1 - y0
        ll = math.hypot(dx, dy)
        u = ((bx - x0) * dx + (by - y0) * dy) / ll
        w = np.abs(-(bx - x0) * dy + (by - y0) * dx) / ll
        lin |= cerca & (u > 0.9) & (u < ll - 0.9) & (w < 0.24) & ((u % 1.4) < 0.8)
    L.rgb[lin] = mezcla(L.rgb[lin], hx("#9FB0FF"), 0.8)
    for i, (x0, y0, tam) in enumerate(AVE_NIDO):
        q = np.maximum(np.abs(bx - x0), np.abs(by - y0))
        p = np.minimum(np.abs(bx - x0), np.abs(by - y0))
        r = (0.36, 0.55, 0.75)[tam - 1]
        cruz = cerca & (q < r * 2.3) & (p < 0.2) if tam > 1 else np.zeros(len(el), dtype=bool)
        L.rgb[cruz] = hx("#B9C4FF") if i != 2 else hx("#FF9A3A")
        L.rgb[cerca & (q < r)] = hx("#FFFFFF") if i != 2 else hx("#FFD34A")
    cz = cerca & (np.maximum(np.abs(bx), np.abs(by - 2)) < 0.3)
    L.rgb[cz] = hx("#FFF6D8")                                       # el corazón del ave, encendido

    # --- nubes de humo enormes: lomo frío morado azulado, panza encendida por el volcán ---
    pal = [hx(c) for c in HUMO_NIDO]
    pal_lejos = [mezcla(c, hx("#2A2458"), 0.35) for c in pal]
    for (a0, e0, W, H, lejos) in ((112.0, 31.0, 150, 54, False), (196.0, 29.0, 160, 58, False), (300.0, 34.0, 128, 48, False), (345.0, 41.0, 104, 38, True),
                                  (160.0, 42.0, 80, 28, True)):
        sn = luz_para(a0)
        b = cumulo(rng, W, H, rng.uniform(-1, 1), rmin=5.0)
        b = [(xb, yb, rx, ry, 3, 0.75 * sn, 0.66) for (xb, yb, rx, ry, tm) in b]
        nb = NubeNido(a0, e0, b, (0.35 * sn, -1.0), pal_lejos if lejos else pal, tapa="abajo", orilla="brasa", z1=0.20, z2=0.44)
        nb.pinta(L)
        nb.filo_frio(L, hx(FILO_FRIO) if abs(_dif(a0, azc)) < 110 else hx("#565CA8"), 1.0 if sn > 0.2 else (-1.0 if sn < -0.2 else 0.0))

    # --- picos lejanos: pálidos y azulados; uno es un volcán con un penacho de lava delgado ---
    for (a0, alto, medio, sem, volcan) in ((78.0, 46.0, 34.0, 3, False), (158.0, 41.0, 28.0, 5, False), (252.0, 51.0, 34.0, 7, True), (322.0, 40.0, 26.0, 9, False)):
        d = _dif(az, a0)
        perfil = alto * (1.0 - (np.abs(d) / medio) ** 1.15) + 9.0 * (np.abs(d) / medio)
        perfil = np.floor(perfil / 1.3) * 1.3 + 1.6 * (azar_az(az + 0.9, 2.5, sem) - 0.5) + 2.2 * (azar_az(az + 1.7, 6.0, sem + 1) - 0.5)
        if volcan:
            perfil = np.minimum(perfil, alto - 4.0 + 1.2 * (np.abs(d) > 2.0))
        M = (el < perfil) & (np.abs(d) < medio)
        claro = (d * luz_para(a0) > 0)
        col = np.where(claro[:, None], hx("#34316E"), hx("#262350"))
        col = col * (0.92 + 0.16 * _azar3(D, 9.0, sem))[:, None]
        cap = (el > perfil - 2.2 - 1.5 * azar_az(az + 0.9, 2.5, sem + 3))
        col = np.where(cap[:, None], np.where(claro[:, None], hx("#5A5AA8"), hx("#3C3A7A")), col)
        bruma = np.clip((34.0 - el) / 16.0, 0, 1)[:, None]
        col = col * (1 - 0.55 * bruma) + hx("#5A1C2C") * 0.55 * bruma
        L.rgb[M] = col[M]
        if volcan:
            cima = alto - 4.0
            for (k, fase) in ((-0.55, 0.0), (0.2, 1.3), (0.75, 2.2)):                 # ríos de lava que bajan por el cono
                dd = d - k * (cima - el) - 0.5 * np.sin(el * 0.9 + fase)
                rio = M & (np.abs(dd) < 0.3) & (el > cima - 13 + 4 * abs(k) * 3) & (el < cima + 1)
                L.rgb[rio] = hx("#FF6A14")
                L.rgb[rio & (el > cima - 4)] = hx("#FFD34A")
            boca = (np.abs(d) < 2.2) & (el >= cima - 0.2) & (el < cima + 0.9)
            L.rgb[boca] = hx("#FF8A2A")
            res = (np.abs(d) < 7) & (el >= cima) & (el < cima + 7) & ~M
            g = (np.clip(1 - np.hypot(d / 7.0, (el - cima) / 7.0), 0, 1) * 0.55)[:, None]
            L.rgb[res] = (L.rgb * (1 - g) + hx("#C8421E") * g)[res]
            dd = d - 0.35 * np.sin(el * 0.8) - 0.012 * (el - cima) ** 2              # el penacho: chorro delgado que se ladea
            pen = (np.abs(dd) < 0.42) & (el >= cima) & (el < cima + 11)
            L.rgb[pen] = hx("#FF6A14")
            L.rgb[pen & (np.abs(dd) < 0.2) & (el < cima + 7)] = hx("#FFE27A")
            for (sg, j0) in ((-1, 0), (1, 0), (-1, 1), (1, 1)):                      # gotas que caen en arco, en cuadritos
                for j in range(1, 6):
                    cx0 = sg * (0.8 + (1.1 + 0.5 * j0) * j) + 0.012 * 121
                    cy0 = cima + 10.5 - j0 * 2.5 - 0.42 * j * j
                    g = (np.abs(d - cx0) < 0.3) & (np.abs(el - cy0) < 0.3)
                    L.rgb[g] = hx("#FFB02E") if j < 4 else hx("#E0521C")

    # --- el cometa de ceniza: cola escalonada hacia arriba y a la derecha, halo en cuadros ---
    x, y, ok = _local(L, azc, elc)
    ca, sa = math.cos(40 * G), math.sin(40 * G)
    s, t = x * ca + y * sa, -x * sa + y * ca                     # s a lo largo de la cola
    sq = np.floor(s / 1.4) * 1.4
    for (largo, w0, col, alfa) in ((40.0, 4.6, "#5A4A78", 0.55), (32.0, 3.2, "#A8506A", 0.75), (23.0, 2.1, "#FF8A3A", 0.9), (13.0, 1.1, "#FFD98A", 1.0)):
        w = w0 * np.clip(1.0 - sq / largo, 0, 1) ** 0.8
        M = ok & (s > 0) & (sq < largo) & (np.abs(t) < np.maximum(w, 0.0)) & ((L.bayer < 1.1 - 0.75 * sq / largo))
        L.rgb[M] = mezcla(L.rgb[M], hx(col), alfa)
    for (r, col, alfa) in ((10.5, "#6A3A6E", 0.35), (7.0, "#B0503A", 0.5), (4.6, "#FF8A2A", 0.8), (3.0, "#FFD34A", 1.0), (1.5, "#FFF6D8", 1.0)):
        q = np.maximum(np.abs(np.floor(x / 0.7) * 0.7 + 0.35), np.abs(np.floor(y / 0.7) * 0.7 + 0.35)) + 0.5 * np.minimum(np.abs(x), np.abs(y))
        M = ok & (q < r) & ((alfa >= 0.8) | (L.bayer < 0.8))
        L.rgb[M] = mezcla(L.rgb[M], hx(col), alfa)
    if sellos:      # ceniza que se desprende de la cola
        for i in range(46):
            ss, tt = rng.uniform(4, 42), rng.normal(0, 1.2)
            tt *= 1.0 + ss / 14.0
            xx, yy = ss * ca - tt * sa, ss * sa + tt * ca
            c = cometa + (derecha(azc * G) * xx + np.cross(cometa, derecha(azc * G)) * -yy) * G
            c = c if np.cross(cometa, derecha(azc * G))[1] < 0 else cometa + (derecha(azc * G) * xx + np.cross(cometa, derecha(azc * G)) * yy) * G
            cc, px, py = buscar((c / np.linalg.norm(c))[None])
            col = ((255, 214, 140), (196, 170, 190), (255, 150, 70), (140, 128, 160))[i % 4]
            L.cara(CARAS[int(cc[0])])[int(py[0]), int(px[0])] = col

    # --- el borde del cráter: columnas de basalto a contraluz, con grietas al rojo; baja donde está el cometa ---
    ac = np.floor((az + 0.7) / 2.0) * 2.0 + 0.3                                     # centro de cada columna (2° de ancho; ninguna junta cae en una costura)
    h1 = azar_az(az + 0.7, 2.0, 41)
    borde = 25.0 + 3.5 * np.sin((ac * 2 + 50) * G) + 2.5 * np.sin((ac * 5 + 20) * G) + 4.0 * azar_az(ac + 1.3, 8.0, 43) + 2.2 * h1
    for a0 in (97.0, 176.0, 231.0, 316.0, 352.0):                                   # agujas: suben en escalera
        borde = borde + 8.0 * np.clip(1.0 - np.abs(_dif(ac, a0)) / 5.0, 0, 1)
    borde = borde - 8.0 * np.exp(-(_dif(ac, azc + 2.0) / 22.0) ** 2)                # el portillo del cometa
    borde = np.floor(borde / 0.7) * 0.7
    M = el < borde
    frac = ((az + 0.7) % 2.0) / 2.0
    roca = mezcla(hx("#0E0D1E"), hx("#141228"), (h1 > 0.5).astype(float)[:, None])
    roca = roca * (0.9 + 0.25 * _azar3(D, 14.0, 6))[:, None]
    roca = np.where(((frac < 0.17) & M & (el > borde - 3.0 - 6.0 * h1))[:, None], roca * 0.6, roca)     # junta entre columnas: sólo cerca de la cresta
    tapa = M & (el > borde - 0.9)
    roca = np.where(tapa[:, None], np.where((np.cos(_dif(az, azc) * G) > 0)[:, None], hx("#4A4C8E"), hx("#2C2C5C")), roca)
    g = np.clip((17.0 - el) / 17.0, 0, 1)[:, None]                                  # resplandor de la lava por abajo
    roca = roca * (1 - 0.7 * g) + hx("#6A1C12") * 0.7 * g
    L.rgb[M] = roca[M]
    for (a0, largo) in ((70.0, 13.0), (128.0, 10.0), (190.0, 14.0), (268.0, 11.0), (333.0, 12.0)):       # vetas de lava en zigzag, como las de los muros
        b0 = 25.0 + 3.5 * math.sin((a0 * 2 + 50) * G)
        dd = _dif(az, a0) - 1.1 * (np.abs(((el + a0) / 3.2) % 2.0 - 1.0) - 0.5) * 2.0 - 0.08 * (b0 - el)
        veta = M & (np.abs(dd) < 0.3) & (el > b0 - largo) & (el < borde - 1.2)
        L.rgb[veta] = hx("#FF6A14")
        L.rgb[veta & (el > b0 - 4.0)] = hx("#FFD34A")

    # --- plumas gigantes petrificadas que asoman tras el borde ---
    for (a0, e0, largo, ancho, ang, grieta_s) in ((47.0, 19.0, 40.0, 7.5, 16.0, 19.0), (137.0, 19.0, 32.0, 6.4, -24.0, None), (300.0, 19.0, 41.0, 7.8, -9.0, 24.0)):
        x, y, ok = _local(L, a0, e0)
        sil, raq, bar, izq = _pluma_nido(x, y, largo, ancho, ang)
        sil, raq, bar = sil & ok, raq & ok, bar & ok
        hacia = luz_para(a0) > 0                       # el cometa queda a la derecha
        luzado = ~izq if hacia else izq
        piedra = np.where(luzado[:, None], hx("#5C5886"), hx("#37335A")) * (0.9 + 0.2 * _azar3(D, 12.0, 17))[:, None]
        g = np.clip((30.0 - el) / 14.0, 0, 1)[:, None]
        piedra = piedra * (1 - 0.5 * g) + hx("#6A2420") * 0.5 * g
        L.rgb[sil] = piedra[sil]
        L.rgb[bar] = L.rgb[bar] * 0.6
        L.rgb[raq] = mezcla(hx("#7A6A4A"), hx("#3A3040"), np.clip((30.0 - el[raq]) / 14.0, 0, 1)[:, None])
        ca2, sa2 = math.cos(ang * G), math.sin(ang * G)
        s2, t2 = x * sa2 + y * ca2, x * ca2 - y * sa2
        t2 = t2 + 0.0022 * (s2 - largo * 0.5) ** 2 - 0.0022 * (largo * 0.5) ** 2
        fuera = sil & ~(_pluma_nido(x + (0.5 if hacia else -0.5), y + 0.45, largo, ancho, ang)[0])
        L.rgb[fuera] = hx("#8A90DC")                    # canto de luz fría
        if grieta_s:
            gr = sil & (np.abs(t2 - 1.4 - 0.5 * np.sign(np.sin(s2 * 1.1))) < 0.3) & (s2 > grieta_s - 6) & (s2 < grieta_s)
            L.rgb[gr] = hx("#FF6A14")
        L.rgb[M & sil & (el < borde - 0.9)] = roca[M & sil & (el < borde - 0.9)]      # su pie queda detrás de las columnas

    if sellos:
        # --- aves de fuego chiquitas volando en fila, muy lejos ---
        ave = np.array([[1, 0, 0, 0, 1], [0, 1, 0, 1, 0], [0, 0, 2, 0, 0]])
        for i in range(7):
            cara, px, py = _punto(61.0 + i * 3.3, 30.5 + i * 1.15 + (0.6 if i % 2 else 0.0))
            if cara in L.caras and 8 <= px < N - 8 and 8 <= py < N - 8:
                a = L.cara(cara)
                dib = ave if i % 3 else ave[::-1]                 # unas con las alas arriba y otras abajo
                for j in range(3):
                    for k in range(5):
                        if dib[j, k]:
                            a[py + j, px + k] = (255, 226, 122) if dib[j, k] == 2 else (255, 140, 44)
                a[py + 1, px - 1] = mezcla(a[py + 1, px - 1], (224, 82, 28), 0.7)      # la estela
                a[py + 1, px - 3] = mezcla(a[py + 1, px - 3], (224, 82, 28), 0.4)
        # --- ceniza encendida que sube hacia el hueco ---
        def sube(v):
            e = math.asin(v[1]) / G
            return 0.25 + 0.75 * math.exp(-max(e - 22, 0) / 22.0) if e < 66 else 0.2
        uno = np.array([[1.0]])
        estrellas(L, rng, 520, uno, [(255, 122, 42, 1.0), (255, 176, 58, 1.0), (224, 66, 30, 0.9), (255, 214, 120, 1.0)], sube, el_min=18.0)
        estrellas(L, rng, 80, np.ones((2, 2)), [(255, 140, 44, 1.0), (255, 196, 80, 1.0)], sube, el_min=22.0)
        estrellas(L, rng, 70, np.array([[1.0], [0.6], [0.3]]), [(255, 150, 50, 1.0)], sube, el_min=22.0)


def nido():
    L = Lienzo(CARAS[:5], N)
    pinta_nido(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta_nido(Ld, False)
    cubo = guardar_cielo("Nido", L, Ld)
    informe_costuras("Nido", cubo)
    vistas("Nido", cubo, (COMETA_NIDO[0] + 8, 40), (COMETA_NIDO[0], 78), extra=[((252, 40), None), ((120, 44), None), ((205, 46), None)])
    # como se verá en el juego: el muro de la arena tapa todo lo que queda debajo de 25°
    for i, (a, cab) in enumerate(((COMETA_NIDO[0] - 10, 30), (265, 34))):
        img = vista(cubo, a, cab)
        f, r = direccion(a * G, cab * G), derecha(a * G)
        u = np.cross(r, f)
        u = -u if u[1] < 0 else u
        t = math.tan(35 * G)
        X, Y = np.meshgrid((np.arange(1280) + 0.5 - 640) / 360 * t, -(np.arange(720) + 0.5 - 360) / 360 * t)
        d = f[None, None] + X[..., None] * r + Y[..., None] * u
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        e = np.arcsin(d[..., 1]) / G
        z = np.arctan2(d[..., 2], d[..., 0]) / G
        muro = e < 23.5 + 1.5 * np.sign(np.sin(z * G * 13)) * (np.sin(z * G * 31) > 0.1)
        img[muro] = (26, 24, 46)
        img[muro & (e > 21.0) & (np.sin(z * G * 31) > 0.6)] = (44, 42, 78)
        Image.fromarray(img).save(os.path.join(SAL, "CieloNido_vista%d.png" % (6 + i)))


# ----------------------------------------------------------------------------
# CIELO ABISMO (arena del Leviatán): no es un cielo, es el mar visto desde el fondo
# ----------------------------------------------------------------------------
SOL_ABISMO = (50.0, 52.0)        # (azimut desde +X hacia +Z, altura) del centro del sol roto: de ese lado va la luz del juego
CLARO_ABISMO = (50.0, 67.0)      # centro de la mancha de claridad de la superficie
BANDAS_ABISMO = [
    (-90, "#02070D"), (-12, "#030B14"), (-4, "#06182A"), (1, "#0A2A40"), (5, "#0E3B56"), (10, "#124A68"), (15, "#165878"), (21, "#196486"),
    (28, "#1C7092"), (36, "#207C9C"), (45, "#2488A6"), (55, "#2A94AE"), (66, "#32A2B8"), (78, "#3CB0C0"),
]
SUPERFICIE = ["#1F829E", "#2A98AE", "#3BAEBE", "#55C5CC", "#7FDAD8", "#ADECE4", "#D6F8F0", "#F6FFFB"]
HAZ_ABISMO = "#C4F6EE"
LEJOS_ABISMO = ["#0B3B55", "#06273A", "#031520"]       # tinta de cada capa de siluetas: lejos (se funde con el agua), medio, cerca (casi negro)

ESTATUA_ABISMO = """
..#...##...#..
..#..####..#..
.############.
.############.
##############
##..######..##
##..######..##
##############
######..######
######..######
##############
###........###
##############
.############.
..##########..
..##########.."""
MANO_ABISMO = """
.#.#.#...
.#.#.#.#.
.#.#.#.#.
.#####.#.
.#######.
.#######.
..#####..
..####...
..####...
..####...
..####..."""
BARCO_ABISMO = """
.........#.................
.........#........#........
....#....#........#........
....#..#####......#........
....#....#......#####......
..#####..#........#........
....#....#........#......##
#...#....#........#....####
##########################.
.##.##.##.##.##.##.##.###..
.#######################...
..##.##.##.##.##.##.###....
...##################......"""
MEDUSA_ABISMO = np.array([[0, 1, 1, 1, 0], [1, 2, 2, 1, 1], [1, 1, 1, 1, 1], [3, 0, 3, 0, 3], [3, 0, 3, 0, 3], [0, 0, 3, 0, 3], [0, 0, 3, 0, 0]])


def _h1(i, s):
    """Azar fijo 0..1 por número entero (arreglos)."""
    h = (np.asarray(i).astype(np.int64) * 374761393 + s * 668265263) % 4294967296
    h = ((h ^ (h >> 13)) * 1274126177) % 4294967296
    return ((h ^ (h >> 16)) % 65536) / 65536.0


def _arte(txt):
    r = txt.strip("\n").split("\n")
    w = max(len(x) for x in r)
    return np.array([[c == "#" for c in x.ljust(w)] for x in r])[::-1]       # [y hacia arriba][x]


def _estampa(A, x, y, paso, sesgo=0.0):
    """¿Cae (x, y) —grados desde la esquina de abajo a la izquierda— dentro del dibujo A? `sesgo` lo ladea."""
    x = x - sesgo * y
    i, j = np.floor(x / paso).astype(np.int64), np.floor(y / paso).astype(np.int64)
    ok = (i >= 0) & (i < A.shape[1]) & (j >= 0) & (j < A.shape[0])
    return ok & A[np.clip(j, 0, A.shape[0] - 1), np.clip(i, 0, A.shape[1] - 1)]


def _dir_local(az0, el0, x, y):
    """Inversa de `_local`: dirección que queda a (x, y) grados del punto (az0, el0)."""
    c, r = direccion(az0 * G, el0 * G), derecha(az0 * G)
    u = np.cross(c, r)
    u = -u if u[1] < 0 else u
    x, y = np.asarray(x, dtype=np.float64) * G, np.asarray(y, dtype=np.float64) * G
    return (np.cos(y) * np.cos(x))[..., None] * c + (np.cos(y) * np.sin(x))[..., None] * r + np.sin(y)[..., None] * u


def _cuadritos(L, d, col, t=1.0):
    """Pinta (mezclando t) el cuadrito que mira hacia cada dirección de d. Un cuadrito suelto no hace costura."""
    c, px, py = buscar(np.atleast_2d(d), L.n)
    for k in range(len(c)):
        nom = CARAS[int(c[k])]
        if nom in L.caras:
            i = L.caras.index(nom) * L.n * L.n + int(py[k]) * L.n + int(px[k])
            L.rgb[i] = mezcla(L.rgb[i], col[k] if np.ndim(col) > 1 else col, t[k] if np.ndim(t) > 0 else t)


def _algas(az, el, paso, sem, alto0, alto1, ancho, vaiven, hueco):
    """Bosque de algas: un tallo por cada `paso` grados de azimut (los que tocan), que sube ondulando hasta su altura, con hojas alternadas."""
    i = np.floor(az / paso)
    hay = (_h1(i, sem) > hueco) & (np.sin(az * G * 2 + sem) + 0.9 * np.sin(az * G * 5 + sem * 2.3) > -0.25)
    centro = (i + 0.5 + 0.3 * (_h1(i, sem + 1) - 0.5)) * paso
    alto = alto0 + (alto1 - alto0) * _h1(i, sem + 2) ** 0.7
    fase = _h1(i, sem + 3) * 6.28
    elq = np.floor(el / 0.7) * 0.7
    x = (az - centro) * np.cos(el * G) - vaiven * np.sin(elq * 0.32 + fase) * np.clip(elq / 12.0, 0.2, 1.0)
    g = ancho * (0.55 + 0.45 * np.clip((alto - el) / 6.0, 0, 1))
    tallo = np.abs(x) < g / 2
    lado = np.where(np.floor(el / 2.4 + fase) % 2 == 0, 1.0, -1.0)
    hoja = (x * lado > 0) & (x * lado < g * 0.5 + 1.1 * ancho) & ((el / 2.4 + fase) % 1.0 < 0.42) & (el > 2.5)
    return hay & (el < alto) & (el > -30) & (tallo | hoja)


def pinta_abismo(L, sellos=True):
    rng = np.random.default_rng(707)
    az, el, D = L.az % 360.0, L.el, L.D
    azs, els = SOL_ABISMO
    sol = direccion(azs * G, els * G)
    angs = L.angulo_a(sol)
    angc = L.angulo_a(direccion(CLARO_ABISMO[0] * G, CLARO_ABISMO[1] * G))

    # --- el agua: negro azulado abajo, azul profundo al horizonte, turquesa arriba; más clara del lado del sol ---
    L.rgb[:] = bandas(L, el + 9.0 * np.exp(-(angs / 48.0) ** 2), BANDAS_ABISMO, ancho=0.9)

    # --- la superficie, muy arriba: parches cuadrados de claridad (cuadrícula sobre el plano del agua) ---
    sube = np.maximum(D[:, 1], 0.05)
    X, Z = D[:, 0] / sube, D[:, 2] / sube
    c1 = 6.0 / 128.0                                                       # parche = 6 cuadritos en el cenit
    i1, j1 = np.floor(X / c1), np.floor(Z / c1)
    xc, zc = (i1 + 0.5) * c1, (j1 + 0.5) * c1
    n1 = _h1(i1 * 7919 + j1 * 104729, 1)
    n2 = _h1(np.floor(X / c1 / 2 + 0.5) * 7919 + np.floor(Z / c1 / 2) * 104729, 2)
    n3 = _h1(np.floor(X / c1 / 5) * 7919 + np.floor(Z / c1 / 5 + 0.5) * 104729, 3)
    ola = np.sin(xc * 9.0 + 2.2 * np.sin(zc * 7.0)) * np.sin(zc * 11.0 + 2.2 * np.sin(xc * 5.0))
    red = 1.0 - np.abs(np.sin(xc * 6.0 + 1.7 * np.sin(zc * 9.0 + 1.0)))         # crestas finas de la red de luz
    ventana = np.clip((48.0 - (90.0 - el)) / 10.0, 0, 1)                         # el círculo por donde se ve el cielo desde abajo del agua
    b = 6.6 * np.exp(-(angc / 27.0) ** 2) + 1.3 * ventana + (n1 - 0.5) * 1.7 + (n2 - 0.5) * 1.3 + (n3 - 0.5) * 1.6 + ola * 1.0 + (red > 0.86) * 1.2 - 1.9
    b = b - 3.0 * np.clip((34.0 - el) / 14.0, 0, 1) ** 2                         # hacia el horizonte los parches se van apagando, de uno en uno
    idx = np.floor(b).astype(np.int64)
    pal = np.array([hx(c) for c in SUPERFICIE])
    m = (idx >= 0) & (el > 20)
    L.rgb[m] = pal[np.clip(idx[m], 0, len(pal) - 1)]
    m = (idx == -1) & (el > 24) & (n1 > 0.62)                                   # fuera de la mancha: parches sueltos apenas más claros
    L.rgb[m] = mezcla(L.rgb[m], pal[0], 0.55)

    # --- el sol, roto en pedazos por el oleaje ---
    xs_, ys_, ok = _local(L, azs, els)
    p = 1.7
    ci, cj = np.floor(xs_ / p), np.floor(ys_ / p)
    hs = _h1(ci * 7919 + cj * 104729, 11)
    rc = np.hypot((ci + 0.5) * p * 0.85, (cj + 0.5) * p)                         # un poco estirado a lo ancho
    blanco, clarito = hx("#FFFFFF"), hx("#D6F8F0")
    m = ok & (rc < 4.4) & (hs > 0.2)
    L.rgb[m] = blanco
    m = ok & (rc < 4.4) & (hs <= 0.2)
    L.rgb[m] = pal[5]
    m = ok & (rc >= 4.4) & (rc < 8.2) & (hs > 0.5 + (rc - 4.4) * 0.1)
    L.rgb[m] = blanco
    m = ok & (rc >= 4.4) & (rc < 9.5) & (hs <= 0.5 + (rc - 4.4) * 0.1) & (hs > 0.3)
    L.rgb[m] = clarito
    m = ok & (rc >= 8.2) & (rc < 14.0) & (hs > 0.9)
    L.rgb[m] = blanco
    m = ok & (rc >= 9.5) & (rc < 15.0) & (hs > 0.74) & (hs <= 0.9)
    L.rgb[m] = clarito

    # --- haces de luz que bajan del sol, inclinados, anchos y suaves (rectas de verdad: salen todos del sol) ---
    abajo = -ARRIBA - sol * np.dot(-ARRIBA, sol)
    abajo /= np.linalg.norm(abajo)
    lado = np.cross(sol, abajo)
    P = D - (D @ sol)[:, None] * sol
    th = np.arctan2(P @ lado, P @ abajo) / G                                    # 0 = derecho hacia abajo
    fuerza = np.zeros(len(D))
    for (t0, w, f, largo) in ((-62, 7, 0.55, 62), (-43, 11, 0.9, 80), (-24, 6, 0.6, 66), (-8, 13, 1.0, 88), (13, 7, 0.7, 72), (29, 12, 0.95, 84), (48, 6, 0.55, 60),
                              (66, 9, 0.7, 70), (-84, 8, 0.5, 52), (88, 7, 0.45, 50), (118, 10, 0.4, 36), (-120, 9, 0.4, 34), (160, 12, 0.35, 28)):
        s = np.clip(1.0 - np.abs(_dif(th, t0)) / w, 0, 1) ** 0.7 * f * np.clip((angs - 5.0) / 6.0, 0, 1) * np.clip((largo - angs) / (largo * 0.55), 0, 1)
        fuerza = np.maximum(fuerza, s)
    fuerza = fuerza * np.clip((el + 4.0) / 14.0, 0, 1)
    nivel = np.floor(fuerza * 5.0 + 0.3)
    L.rgb[:] = mezcla(L.rgb, hx(HAZ_ABISMO), (np.clip(nivel, 0, 5) * 0.07)[:, None])

    # --- muy al fondo, casi invisible: la sombra larguísima de otro leviatán ---
    t = (_dif(az, 285.0) + 52.0) / 104.0                                       # 0 = cola, 1 = cabeza
    lomo = 35.0 + 4.5 * np.sin(t * 9.5) + 5.0 * (t - 0.5)
    grueso = np.where(t > 0.9, 2.6, 0.5 + 2.0 * np.sin(np.pi * np.clip(t / 0.95, 0, 1)) ** 0.7)
    espina = ((az % 3.0) < 1.0) & (t > 0.15) & (t < 0.88)
    m = (t > 0) & (t < 1) & (el > lomo - grueso) & (el < lomo + grueso * 0.7 + 1.1 * espina)
    m |= (t > 0.93) & (t < 1.03) & (el > lomo - 3.6) & (el < lomo - 2.0)        # la quijada
    m |= (t > -0.04) & (t <= 0.0) & (np.abs(el - lomo) < 2.2)                   # la aleta de la cola
    L.rgb[m] = mezcla(L.rgb[m], hx("#0B3550"), 0.15)

    # --- la sombra enorme de una ballena cruzando frente a la claridad ---
    bx, by, ok = _local(L, 104.0, 63.0)
    ca, sa = math.cos(-12 * G), math.sin(-12 * G)
    wx, wy = bx * ca - by * sa, bx * sa + by * ca
    wx, wy = np.floor(wx / 0.6) * 0.6 + 0.3, np.floor(wy / 0.6) * 0.6 + 0.3
    tt = np.clip((wx + 19.0) / 38.0, 0, 1)                                      # 0 = cola, 1 = hocico
    lom = 5.2 * np.sin(np.pi * tt ** 0.62) ** 0.75
    pan = -4.2 * np.sin(np.pi * tt ** 0.8) ** 0.9 - 1.6 * np.exp(-((tt - 0.78) / 0.12) ** 2)
    ballena = (np.abs(wx) < 19.0) & (wy < lom) & (wy > pan)
    ballena |= (wx > -25.0) & (wx <= -18.0) & (np.abs(wy - 1.0) < (-18.0 - wx) * 0.95 + 0.6) & (np.abs(wy - 1.0) > (-21.5 - wx) * 1.3)      # la cola
    ballena |= (wx > 1.0) & (wx < 9.0) & (wy < pan + 1.0) & (wy > pan - (9.0 - wx) * 0.9) & (wy > pan - 6.5)                              # la aleta
    ballena |= (wx > -8.0) & (wx < -4.5) & (wy >= lom - 0.2) & (wy < lom + (wx + 8.0) * 0.5)                                              # aleta del lomo
    ballena &= ok
    L.rgb[ballena] = mezcla(L.rgb[ballena], hx("#0A3148"), 0.8)
    m = ballena & (wy < pan + 1.3) & (np.abs(wx) < 18)                           # la panza recibe un poco de luz del fondo
    L.rgb[m] = mezcla(L.rgb[m], hx("#1C6C88"), 0.45)
    m = ballena & (tt > 0.5) & (tt < 0.9) & (wy < pan + 3.2) & (wy > pan + 1.3) & (np.floor(wy / 0.6) % 2 == 0)      # pliegues de la garganta
    L.rgb[m] = mezcla(L.rgb[m], hx("#06202F"), 0.5)

    # --- dos mantas ---
    for (a0, e0, tam, giro) in ((20.0, 50.0, 1.0, 22.0), (8.0, 40.0, 0.62, 8.0)):
        mx, my, ok = _local(L, a0, e0)
        ca, sa = math.cos(giro * G), math.sin(giro * G)
        ux, uy = (mx * ca - my * sa) / tam, (mx * sa + my * ca) / tam
        ux, uy = np.floor(ux / 0.5) * 0.5 + 0.25, np.floor(uy / 0.5) * 0.5 + 0.25
        yc = uy + 0.07 * ux * ux                                                 # las puntas de las alas caen
        manta = (np.abs(ux) < 6.5) & (yc < 2.3 * (1 - np.abs(ux) / 6.5) ** 0.9 + 0.3) & (yc > -2.6 * (1 - np.abs(ux) / 6.5) ** 1.4 - 0.2)
        manta |= (np.abs(np.abs(ux) - 1.0) < 0.5) & (uy >= 2.0) & (uy < 3.6)     # cuernitos
        manta |= (np.abs(ux) < 0.3) & (uy < -2.0) & (uy > -9.0)                  # la cola
        manta &= ok
        L.rgb[manta] = mezcla(L.rgb[manta], hx("#082A3E"), 0.78)
        m = manta & (np.abs(ux) < 1.6) & (uy > -1.2) & (uy < 1.4)
        L.rgb[m] = mezcla(L.rgb[m], hx("#2A88A0"), 0.4)                          # la panza clara

    # --- franja baja: ciudad hundida, barcos, estatua caída y bosque de algas en tres capas que se aclaran con la distancia ---
    fondo = L.rgb.copy()
    tinta = [hx(c) for c in LEJOS_ABISMO]

    def capa(m, k, peso, filo=None):
        L.rgb[m] = mezcla(fondo[m], tinta[k], peso)
        if filo is not None:
            L.rgb[filo & m] = mezcla(L.rgb[filo & m], hx("#3BAEBE"), 0.22)

    # lejos: torres y columnas
    w = 2.25
    i = np.floor(az / w)
    f = az / w - i
    alto = 5.0 + 13.0 * _h1(i, 21) ** 1.8 + 3.0 * np.sin(az * G * 3 + 1.0)
    alto = np.where(_h1(i, 22) < 0.28, 3.5 + 2.0 * _h1(i, 23), alto)
    corona = np.where((f > 0.3) & (f < 0.7), 1.4, 0.0) * (_h1(i, 24) > 0.45)
    lejos = el < np.floor((alto + corona) / 0.7) * 0.7
    lejos &= ~((el > alto * 0.45) & (el < alto * 0.62) & (f > 0.36) & (f < 0.64) & (_h1(i, 25) > 0.4) & (alto > 9))          # ventanas
    col = (_h1(np.floor(az / 9.0), 26) > 0.62) & ((az % 1.5) < 0.6) & (el < 12.5) | ((_h1(np.floor(az / 9.0), 26) > 0.62) & (el > 12.5) & (el < 14.0) & ((az % 9.0) > 0.6) & ((az % 9.0) < 8.2))
    lejos |= col
    lejos |= _estampa(_arte(BARCO_ABISMO), _dif(az, 128.0) + 9.0, el - 5.0, 0.62, -0.25)
    alga_l = _algas(az, el, 3.0, 31, 9.0, 19.0, 0.5, 0.6, 0.35)
    capa((lejos | alga_l) & (el > -30), 0, 0.5)
    # medio: ruinas grandes con arcos, la estatua gigante caída con su mano, y un casco de barco
    def claro_de(az, a0, ancho):
        return np.abs(_dif(az, a0)) < ancho

    def medio_f(az, el):
        w = 6.0
        i = np.floor(az / w)
        f = az / w - i
        alto = 4.5 + 10.0 * _h1(i, 41) ** 1.5
        alto = np.where(_h1(i, 42) < 0.4, 3.0 + 1.5 * _h1(i, 43), alto)
        alto = np.floor((alto - 2.2 * (f < 0.12) * _h1(i, 44) * 2 - 1.5 * ((f > 0.8) & (_h1(i, 45) > 0.5))) / 0.7) * 0.7
        m = el < alto
        arco = (alto > 8) & (np.abs(f - 0.5) < 0.22) & (el > 2.0) & (el < alto * 0.62 - 9.0 * np.abs(f - 0.5) ** 2 * 6)
        m &= ~arco
        m &= ~(claro_de(az, 214.0, 27.0) | claro_de(az, 318.0, 19.0)) | (el < 3.5)
        m |= _estampa(_arte(ESTATUA_ABISMO), _dif(az, 207.0) + 8.4, el - 2.5, 1.2, 0.22)
        m |= _estampa(_arte(MANO_ABISMO), _dif(az, 230.0) + 4.5, el - 3.0, 1.0, -0.1)
        m |= _estampa(_arte(BARCO_ABISMO), _dif(az, 318.0) + 14.0, el - 3.5, 1.1, 0.3)
        m |= _algas(az, el, 4.5, 51, 12.0, 24.5, 0.8, 0.9, 0.45) & ~claro_de(az, 214.0, 27.0) & ~claro_de(az, 318.0, 19.0)
        return m & (el > -30)

    def cerca_f(az, el):
        suelo = 2.6 + 1.6 * np.sin(az * G * 4 + 0.5) + 1.2 * np.sin(az * G * 11 + 2.0)
        suelo = np.floor((suelo + 2.4 * (_h1(np.floor(az / 3.75), 61) > 0.7)) / 0.7) * 0.7
        suelo = np.where(claro_de(az, 214.0, 27.0) | claro_de(az, 318.0, 19.0), np.minimum(suelo, 2.8), suelo)
        m = el < suelo
        m |= _algas(az, el, 7.5, 71, 15.0, 29.0, 1.25, 1.3, 0.5) & ~claro_de(az, 214.0, 24.0) & ~claro_de(az, 318.0, 16.0)
        return m & (el > -30)

    todo = medio_f(az, el)
    capa(todo, 1, 0.85)
    filo = todo & ~medio_f(az, el + 0.42)                                       # la luz de arriba toca los cantos
    L.rgb[filo] = mezcla(L.rgb[filo], hx("#2A98AE"), 0.3)
    ex, ey = _dif(az, 207.0) + 8.4 - 0.22 * (el - 2.5), el - 2.5                 # ojos y boca huecos de la estatua: se ve el agua de atrás, y en los ojos queda luz
    hueco = ((np.abs(ex - 3.6) < 1.2) | (np.abs(ex - 13.2) < 1.2)) & (ey > 10.8) & (ey < 13.2)
    L.rgb[hueco] = mezcla(fondo[hueco], hx("#2BD9FF"), 0.38)
    hueco = (ex > 3.6) & (ex < 13.2) & (ey > 4.8) & (ey < 6.0)
    L.rgb[hueco] = mezcla(fondo[hueco], tinta[0], 0.5)
    # cerca: lomas del fondo, escombros y las algas más altas, casi negras
    todo = cerca_f(az, el)
    capa(todo, 2, 0.96)
    filo = todo & ~cerca_f(az, el + 0.42) & (el > 1.0)
    L.rgb[filo] = mezcla(L.rgb[filo], hx("#1F829E"), 0.3)
    L.rgb[el <= -30] = hx(BANDAS_ABISMO[0][1])
    if sellos:
        # luces celestes del templo hundido, pocas y tenues
        for (a, e) in ((38.0, 6.5), (96.0, 5.0), (171.0, 8.0), (246.0, 5.5), (297.0, 7.0), (341.0, 6.0)):
            _cuadritos(L, direccion(a * G, e * G)[None], hx("#2BD9FF"), 0.8)
            _cuadritos(L, direccion((a + 0.36) * G, e * G)[None], hx("#2BD9FF"), 0.45)
        # el banco de peces que gira en espiral: los de adelante claros, los de atrás apagados
        for k in range(9):                                                       # anillos de un embudo que se abre hacia arriba
            R = 1.8 + 1.0 * k
            n = int(10 + 5.5 * k)
            th_ = (np.arange(n) + rng.uniform(0, 1)) * 2 * math.pi / n + rng.uniform(-0.12, 0.12, n)
            th_ = th_[rng.uniform(0, 1, n) > 0.12]
            fx = R * np.cos(th_) + 0.5 * math.sin(k * 1.3)
            fy = -12.0 + 3.0 * k + 0.34 * R * np.sin(th_) + rng.uniform(-0.25, 0.25, len(th_))
            cerca_ = np.sin(th_) < 0
            colp = np.where(cerca_[:, None], hx("#D6F8F0"), hx("#62BCCB"))
            _cuadritos(L, _dir_local(150.0, 44.0, fx, fy), colp, np.where(cerca_, 0.95, 0.65))
            _cuadritos(L, _dir_local(150.0, 44.0, fx + 0.37 * np.where(cerca_, 1.0, -1.0), fy), colp, np.where(cerca_, 0.95, 0.0))
        # medusas que alumbran muy tenue
        for (a, e) in ((112.0, 34.0), (176.0, 30.0), (203.0, 44.0), (236.0, 52.0), (262.0, 31.0), (318.0, 45.0), (348.0, 33.0), (124.0, 56.0), (66.0, 36.0), (290.0, 58.0)):
            cara, px, py = _punto(a, e)
            if cara in L.caras and 8 <= px < L.n - 8 and 8 <= py < L.n - 8:
                A_ = L.cara(cara)
                for (k, colm, tm) in ((1, "#7AD6E6", 0.62), (2, "#E6FCFF", 0.8), (3, "#62C2DC", 0.36)):
                    ys, xs2 = np.nonzero(MEDUSA_ABISMO == k)
                    A_[py + ys - 3, px + xs2 - 2] = mezcla(A_[py + ys - 3, px + xs2 - 2], hx(colm), tm)
        # burbujas en columnas
        for (a, e1) in ((27.0, 58.0), (71.0, 40.0), (104.0, 50.0), (139.0, 26.0), (166.0, 56.0), (192.0, 38.0), (231.0, 34.0), (254.0, 60.0), (277.0, 42.0), (306.0, 30.0), (333.0, 52.0), (357.0, 44.0)):
            e = 3.0 + rng.uniform(0, 2)
            while e < e1:
                dx = 0.7 * math.sin(e * 0.5 + a) + rng.uniform(-0.3, 0.3)
                d = direccion((a + dx / max(0.3, math.cos(e * G))) * G, e * G)[None]
                _cuadritos(L, d, hx("#D6F8F0"), 0.75 if e > 12 else 0.5)
                if rng.uniform() < 0.3:
                    _cuadritos(L, direccion((a + (dx + 0.37) / max(0.3, math.cos(e * G))) * G, (e + 0.37) * G)[None], hx("#ADECE4"), 0.55)
                e += rng.uniform(1.1, 3.6)


def abismo():
    L = Lienzo(CARAS[:5], N)
    pinta_abismo(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta_abismo(Ld, False)
    cubo = guardar_cielo("Abismo", L, Ld)
    informe_costuras("Abismo", cubo)
    vistas("Abismo", cubo, (SOL_ABISMO[0] + 10, 38), (SOL_ABISMO[0], 80), extra=[((150, 34), None), ((214, 14), None), ((305, 24), None)])
    # como se verá en el juego: paredes rotas con arcos (tapan de 3° a 28° salvo en los huecos) y el jefe, azul oscuro, recortado contra el agua
    for i, (a, cab) in enumerate(((SOL_ABISMO[0] + 6, 30), (212, 26))):
        img = vista(cubo, a, cab)
        f, r = direccion(a * G, cab * G), derecha(a * G)
        u = np.cross(r, f)
        u = -u if u[1] < 0 else u
        t = math.tan(35 * G)
        X, Y = np.meshgrid((np.arange(1280) + 0.5 - 640) / 360 * t, -(np.arange(720) + 0.5 - 360) / 360 * t)
        d = f[None, None] + X[..., None] * r + Y[..., None] * u
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        e = np.arcsin(d[..., 1]) / G
        z = np.arctan2(d[..., 2], d[..., 0]) / G % 360
        tramo = z % 40.0
        hueco = (tramo > 12) & (tramo < 30) & (e < 25.0 - 0.09 * (tramo - 21.0) ** 2 * 1.2) & (np.floor(z / 40.0) % 2 == 0)
        muro = (e < 27.0 + 1.5 * np.sign(np.sin(z * G * 13)) * (np.sin(z * G * 31) > 0.1)) & ~hueco | (e < 3)
        img[muro] = (20, 34, 44)
        img[muro & (e > 24.5) & (np.sin(z * G * 31) > 0.6)] = (36, 58, 70)
        jefe = (np.abs(X) < 0.16) & (Y > -0.2) & (Y < 0.42) | (np.abs(X) < 0.3) & (Y > 0.3) & (Y < 0.55)
        img[jefe] = (16, 48, 65)
        img[jefe & (np.abs(X) < 0.05) & (Y > 0.4) & (Y < 0.46)] = (43, 217, 255)
        Image.fromarray(img).save(os.path.join(SAL, "CieloAbismo_vista%d.png" % (6 + i)))


# ----------------------------------------------------------------------------
# CIELO CIMA (arena del Dragón de Jade): de noche, por encima de las nubes
# ----------------------------------------------------------------------------
LUNA_CIMA = (270.0, 11.0, 12.8)     # (azimut desde +X hacia +Z, altura del centro, radio): el centro de la cara Ft, detrás de la puerta redonda del templo
BANDAS_CIMA = [
    (-90, "#9C7CBC"), (-6, "#8A6EB4"), (2.5, "#7862AC"), (6, "#6857A4"), (10, "#594D9A"), (15, "#4B448F"), (21, "#3E3B84"), (28, "#323277"),
    (36, "#282A69"), (46, "#1F225B"), (57, "#181B4D"), (69, "#121541"), (80, "#0E1138")]
LUNA_TONOS = ["#E9D7AA", "#F6E6BE", "#FCF1D2"]        # mares, cara, canto alumbrado: marfil cálido, casi el mismo valor
ROCA_CIMA = [("#5F56A2", "#8078BE"), ("#3D3C7E", "#5F5EA6"), ("#23244F", "#44467F")]      # (cuerpo, canto) de lejos a cerca
NUBES_CIMA = [  # (altura de la base, alto de los lomos, cuántos lomos en la vuelta, sombra, cuerpo, lomo, canto) de lejos a cerca
    (1.2, 1.5, 60, "#7A70B6", "#8E86C6", "#B4AEDC", "#D8D2EE"),
    (-0.4, 2.2, 40, "#6A66AE", "#807EC2", "#AAAADA", "#D6D6F0"),
    (-2.8, 3.0, 30, "#5758A2", "#6E70B8", "#9A9ED4", "#CED2EE"),
    (-6.4, 4.2, 24, "#484A94", "#5E62AC", "#8A90CC", "#C4CAEC"),
    (-11.5, 5.6, 18, "#3B3E86", "#5054A0", "#7C84C4", "#BAC2E8"),
    (-19.0, 7.6, 12, "#303378", "#444892", "#6E76BA", "#AEB8E2"),
    (-30.0, 10.0, 9, "#272A6A", "#383C84", "#5E66AC", "#9EA8D8")]

PAGODA_CIMA = """
......#......
......#......
.....rrr.....
r...rrrrr...r
.rrrrrrrrrrr.
....#w#w#....
r...#####...r
.rrrrrrrrrrr.
...##w#w##...
r..#######..r
.rrrrrrrrrrr.
...#w#W#w#...
...#######...
"""
PINO_CIMA = """
..###.....
.#####.#..
..##..###.
...#.#####
...##.##..
....##....
....#.....
...##.....
"""
RIZO_CIMA = """
.####.
#....#
#.##.#
#..#.#
.###.#
.....#
"""
# la constelación del dragón, en grados alrededor de (azimut de la luna, 47° de altura): (x, y, tamaño de la estrella)
DRAGON_ESTRELLAS = [(-58, 4, 1), (-52, -3, 2), (-45, -8, 1), (-38, -4, 2), (-32, 4, 1), (-25, 9, 2), (-17, 6, 1), (-10, -2, 2), (-3, -8, 1), (5, -6, 2), (12, 2, 1), (19, 8, 2),
                    (26, 6, 1), (32, 0, 2), (38, 2, 1),                                       # 0-14 el lomo en ondas, de la cola (izquierda) al cuello
                    (43, 8, 2), (49, 11, 2), (55, 8, 1), (57, 3, 2), (50, 2, 1),              # 15-19 la cabeza: nuca, frente, nariz, hocico, quijada
                    (41, 15, 1), (47, 18, 1), (62, 0, 1), (64, 5, 1),                         # 20-21 cuernos, 22-23 bigote
                    (67, 12, 3),                                                              # 24 la perla que persigue
                    (-13, -10, 1), (-7, -12, 1), (22, -1, 1), (27, -4, 1),                    # 25-28 patas
                    (-63, 9, 1), (-63, -1, 1)]                                                # 29-30 la cola en horquilla
DRAGON_LINEAS = [(i, i + 1) for i in range(18)] + [(18, 19), (19, 14), (15, 20), (16, 21), (18, 22), (22, 23), (7, 25), (25, 26), (12, 27), (27, 28), (0, 29), (0, 30)]


def _arte_k(txt):
    """Dibujo de texto a matriz de letras ([y hacia arriba][x]; "." = nada)."""
    r = txt.strip("\n").split("\n")
    w = max(len(x) for x in r)
    return np.array([list(x.ljust(w, ".")) for x in r])[::-1]


def _estampa_k(A, x, y, paso):
    """Letra del dibujo A que cae en (x, y) —grados desde su esquina de abajo a la izquierda—; "." si queda fuera."""
    i, j = np.floor(x / paso).astype(np.int64), np.floor(y / paso).astype(np.int64)
    ok = (i >= 0) & (i < A.shape[1]) & (j >= 0) & (j < A.shape[0])
    return np.where(ok, A[np.clip(j, 0, A.shape[0] - 1), np.clip(i, 0, A.shape[1] - 1)], ".")


def _pico_cima(az, el, a0, ancho, alto, sem, paso=0.7):
    """Pico de roca como pilar (paisaje de tinta): sube casi a plomo, en escalones, con un hombro más bajo a un lado. Regresa (dentro, altura de la cima ahí)."""
    x = _dif(az, a0)
    u = np.abs(np.floor(x / paso) * paso + paso / 2) / ancho
    lado = 1.0 if _h1(np.array(sem), 5) > 0.5 else -1.0
    xq = np.floor(x / paso) * paso + paso / 2
    u = np.abs(xq + lado * ancho * 0.12) / (ancho * 0.58)                                  # el pilar mayor, un poco cargado a un lado
    t = np.floor(alto * (1.0 - 0.9 * np.clip(u, 0, 1) ** 3.0) / paso) * paso
    u2 = np.abs(xq - lado * ancho * 0.6) / (ancho * 0.4)                                   # hombro
    t2 = np.floor(alto * (0.5 + 0.22 * float(_h1(np.array(sem), 6))) * (1.0 - 0.9 * np.clip(u2, 0, 1) ** 3.0) / paso) * paso
    u3 = np.abs(xq + lado * ancho * 0.72) / (ancho * 0.28)                                 # aguja suelta del otro lado
    t3 = np.floor(alto * (0.3 + 0.2 * float(_h1(np.array(sem), 8))) * (1.0 - 0.9 * np.clip(u3, 0, 1) ** 3.0) / paso) * paso
    falda = np.floor(alto * 0.16 * (1.0 - np.clip(np.abs(xq) / (ancho * 1.25), 0, 1)) / paso) * paso + 1.0
    cima = np.maximum(np.maximum(np.where(u < 1, t, -99.0), np.where(u2 < 1, t2, -99.0)), np.maximum(np.where(u3 < 1, t3, -99.0), np.where(np.abs(xq) < ancho * 1.25, falda, -99.0)))
    return el < cima, cima


def pinta_cima(L, sellos=True):
    rng = np.random.default_rng(808)
    az, el, D = L.az % 360.0, L.el, L.D
    azl, ell, rl = LUNA_CIMA
    luna_d = direccion(azl * G, ell * G)
    angl = L.angulo_a(luna_d)
    dl = _dif(az, azl)                                           # grados de azimut desde la luna

    # --- la noche: índigo arriba, violeta tibio al horizonte, más claro alrededor de la luna ---
    L.rgb[:] = bandas(L, el - 9.0 * np.exp(-(angl / 42.0) ** 2), BANDAS_CIMA, ancho=0.9)
    fondo_horiz = hx(BANDAS_CIMA[1][1])

    # --- vía láctea: franja tenue de parches cuadrados, lejos de la luna ---
    nv = direccion(300.0 * G, 25.0 * G)
    v1 = np.cross(nv, ARRIBA)
    v1 /= np.linalg.norm(v1)
    v2 = np.cross(nv, v1)
    largo = np.arctan2(D @ v2, D @ v1) / G                       # a lo largo de la franja (−180…180)
    cruza = np.arcsin(np.clip(D @ nv, -1, 1)) / G                 # a lo ancho
    ci, cj = np.floor(largo / 2.5), np.floor(cruza / 2.5)
    p1 = _h1(ci * 7919 + cj * 104729, 3)
    p2 = _h1(np.floor(largo / 7.5) * 7919 + np.floor(cruza / 5.0) * 104729, 4)
    f = (1.0 - np.abs((cj + 0.5) * 2.5) / 15.0) + (p1 - 0.5) * 0.55 + (p2 - 0.5) * 0.5 + 0.18 * np.sin((ci + 0.5) * 2.5 * G * 4)
    polvo = (np.abs(cj + 0.5 - 0.6 * np.sin(ci * 0.35)) < 0.8) & (p2 < 0.55)            # la veta oscura del centro
    m = (el > 20) & (f > 0.5) & ~polvo
    L.rgb[m] = mezcla(L.rgb[m], hx("#5C5CB8"), 0.17)
    m = (el > 22) & (f > 0.78) & ~polvo
    L.rgb[m] = mezcla(L.rgb[m], hx("#7C74C8"), 0.2)
    m = (el > 24) & (f > 1.02) & ~polvo
    L.rgb[m] = mezcla(L.rgb[m], hx("#A89ADC"), 0.17)

    if sellos:
        # --- estrellas de cuadritos en tres tamaños (más en la vía láctea), ninguna cerca de la luna ---
        def peso(v):
            if math.degrees(math.acos(max(-1.0, min(1.0, float(v @ luna_d))))) < rl + 9.0:
                return 0.0
            return 0.3 + 0.7 * max(0.0, 1.0 - abs(math.degrees(math.asin(float(v @ nv)))) / 14.0)
        blanca, azul, calida, jade = [255, 255, 255, 1.0], [200, 214, 255, 0.9], [255, 236, 200, 0.9], [216, 255, 240, 0.9]
        estrellas(L, rng, 620, np.array([[1.0]]), [[200, 206, 255, 0.5], [214, 220, 255, 0.7], azul, calida], peso, el_min=21.0)
        estrellas(L, rng, 90, np.array([[1.0, 0.75], [0.75, 0.5]]), [blanca, azul, calida], peso, el_min=24.0)
        estrellas(L, rng, 22, np.array([[0, 0.55, 0], [0.55, 1.0, 0.55], [0, 0.55, 0]]), [blanca, calida, jade], peso, el_min=27.0)
        estrellas(L, rng, 7, np.array([[0, 0, 0.4, 0, 0], [0, 0, 0.7, 0, 0], [0.4, 0.7, 1.0, 0.7, 0.4], [0, 0, 0.7, 0, 0], [0, 0, 0.4, 0, 0]]), [blanca, jade], peso, el_min=32.0)

        # --- la constelación del dragón: de lado a lado por encima de la luna; líneas punteadas muy tenues uniendo sus estrellas ---
        c0 = (azl, 47.0)
        for (i, j) in DRAGON_LINEAS:
            (x0, y0, _), (x1, y1, _) = DRAGON_ESTRELLAS[i], DRAGON_ESTRELLAS[j]
            n = int(math.hypot(x1 - x0, y1 - y0) / 1.05)
            t = (np.arange(1, n) + 0.0) / n
            _cuadritos(L, _dir_local(c0[0], c0[1], x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), hx("#A8B2F6"), 0.42)
        for (x, y, g) in DRAGON_ESTRELLAS:
            col = hx("#D8FFF0") if g == 3 else hx("#FFFFFF")
            _cuadritos(L, _dir_local(c0[0], c0[1], np.array([x]), np.array([y])), col, 1.0)
            if g >= 2:
                for (ex, ey) in ((0.36, 0), (-0.36, 0), (0, 0.36), (0, -0.36)):
                    _cuadritos(L, _dir_local(c0[0], c0[1], np.array([x + ex]), np.array([y + ey])), col, 0.62 if g == 2 else 0.9)
            if g == 3:
                for (ex, ey) in ((0.72, 0), (-0.72, 0), (0, 0.72), (0, -0.72)):
                    _cuadritos(L, _dir_local(c0[0], c0[1], np.array([x + ex]), np.array([y + ey])), col, 0.4)

    # --- la luna gigante: disco de escalones, marfil cálido en tres tonos casi iguales, y halo escalonado de cuadritos ---
    xl, yl, okl = _local(L, azl, ell)
    q = 1.4                                                       # el halo va en cuadros de 4 cuadritos
    rq = np.hypot(np.floor(xl / q) * q + q / 2, np.floor(yl / q) * q + q / 2)
    for (r1, col, t) in ((rl * 1.62, "#5A5CC8", 0.2), (rl * 1.42, "#6C70D8", 0.3), (rl * 1.25, "#8F96F0", 0.36), (rl * 1.12, "#B7B4F2", 0.42)):
        m = okl & (rq < r1)
        L.rgb[m] = mezcla(L.rgb[m], hx(col), t)
    q = 0.7
    xq, yq = np.floor(xl / q) * q + q / 2, np.floor(yl / q) * q + q / 2
    disco = okl & (np.hypot(xq, yq) < rl)
    L.rgb[disco] = hx(LUNA_TONOS[1])
    q2 = 1.4
    xm, ym = np.floor(xl / q2) * q2 + q2 / 2, np.floor(yl / q2) * q2 + q2 / 2
    mar = np.zeros(len(el), bool)
    for (mx, my, mr, ma) in ((-4.6, 4.4, 3.4, 1.25), (-1.2, 6.6, 2.4, 1.0), (3.6, 1.6, 4.4, 0.9), (5.8, -3.2, 2.6, 1.2), (-5.4, -3.4, 2.2, 1.0), (0.8, -6.4, 2.0, 1.4)):
        mar |= np.hypot((xm - mx) / ma, ym - my) < mr
    L.rgb[disco & mar] = hx(LUNA_TONOS[0])
    canto = disco & (np.hypot(xq + 1.6, yq - 1.6) > rl - 0.5) & (xq < 2.0) & (yq > -2.0) & ~mar       # canto alumbrado, arriba a la izquierda
    L.rgb[canto] = hx(LUNA_TONOS[2])

    # --- los picos: tres capas de distancia. Frente a la luna (±20° de azimut) no se levanta nada: ahí manda el dragón ---
    libre = np.abs(dl) < rl + 7.0
    pag, pino = _arte_k(PAGODA_CIMA), _arte_k(PINO_CIMA)
    ambar, ambar_c = hx("#FFB347"), hx("#FFF0C8")
    lejos = [(a, w, h, 0, 0, 0) for (a, w, h) in ((4, 4.5, 7.5), (17, 3.0, 5.5), (26, 4.0, 8.5), (52, 3.5, 6.5), (63, 5.0, 9.0), (76, 3.0, 6.0), (86, 4.0, 8.0), (108, 3.5, 7.0), (117, 3.0, 5.0),
                                                 (143, 4.5, 9.0), (152, 3.0, 6.5), (160, 3.5, 7.5), (186, 4.0, 8.5), (197, 3.0, 6.0), (228, 4.0, 8.0), (238, 3.0, 6.0), (245, 2.5, 4.5),
                                                 (296, 2.5, 4.5), (303, 3.5, 7.0), (311, 3.0, 5.5), (337, 4.5, 9.0), (346, 3.0, 6.5))]
    # (azimut, medio ancho, alto, pagoda, pinos, cascada)
    medio = [(11, 5.0, 14.5, 0, 2, 0), (47, 4.5, 11.0, 0, 2, 0), (70, 5.5, 12.5, 1, 1, 1), (112, 4.5, 13.0, 0, 2, 0), (148, 5.0, 11.5, 0, 1, 0), (192, 5.5, 15.0, 0, 2, 1),
             (233, 5.0, 11.5, 1, 1, 0), (305, 4.5, 12.5, 0, 2, 0), (339, 5.0, 11.0, 1, 1, 1)]
    cerca = [(33, 8.0, 13.5, 1, 1, 1), (92, 7.0, 19.5, 0, 2, 0), (127, 8.5, 14.0, 1, 1, 1), (171, 7.0, 17.5, 0, 2, 1), (212, 8.0, 20.0, 0, 2, 1), (323, 8.0, 13.5, 1, 1, 1), (356, 6.5, 18.5, 0, 2, 0)]
    bruma = lambda c, e, t0: mezcla(c, fondo_horiz, np.clip((4.5 - e) / 9.0, 0, 1)[:, None] * t0)
    for k, picos in enumerate((lejos, medio, cerca)):
        cuerpo, filo = hx(ROCA_CIMA[k][0]), hx(ROCA_CIMA[k][1])
        paso = (0.35, 0.35, 0.7)[k]
        for n, (a0, w, h, con_pag, con_pino, con_agua) in enumerate(picos):
            cerca_de = np.abs(_dif(az, a0)) < w * 1.6 + 5.0
            if not cerca_de.any():
                continue
            ii = np.nonzero(cerca_de)[0]
            a_, e_ = az[ii], el[ii]
            dentro, cima = _pico_cima(a_, e_, a0, w, h, k * 100 + n, paso=max(paso, 0.7))
            dentro &= ~libre[ii] | (e_ < 2.6)
            x = _dif(a_, a0)
            col = np.tile(cuerpo, (len(ii), 1))
            # estratos: columnas más oscuras, y el lado que mira a la luna más claro
            veta = _h1(np.floor(x / (paso * 2)) + n * 31, 7 + k)
            col = np.where((veta > 0.7)[:, None], col * 0.86, col)
            hacia = np.sign(_dif(azl, a0)) if abs(_dif(azl, a0)) > 1 else 1.0
            _, cima_l = _pico_cima(a_ + hacia * paso * 2, e_, a0, w, h, k * 100 + n, paso=max(paso, 0.7))
            lado_luz = dentro & (cima_l < e_)
            col[lado_luz] = filo
            arriba = dentro & (cima - e_ < paso * 1.01)
            col[arriba] = filo
            # nieve en las cimas más altas
            if h > 12.0:
                nieve = dentro & (cima - e_ < paso * 2.01) & (cima > h * 0.8)
                col[nieve] = mezcla(filo, hx("#D6D8F2"), 0.6)
            # cascada: hilo claro que cae del hombro a las nubes
            if con_agua:
                xc = (0.35 if n % 2 else -0.4) * w
                agua = dentro & (np.abs(x - xc) < paso * 0.75) & (e_ < h * 0.62)
                col[agua] = mezcla(cuerpo, hx("#C8D2FA"), 0.75)
                col[agua & (np.floor(e_ / paso) % 3 == 0)] = mezcla(cuerpo, hx("#EEF2FF"), 0.8)
            L.rgb[ii[dentro]] = bruma(col[dentro], e_[dentro], (0.9, 0.7, 0.45)[k])
            # pinos torcidos y pagodas, parados en la cima
            if k == 0:
                continue
            sellitos = []
            lado_p = 1.0 if _h1(np.array(k * 100 + n), 5) > 0.5 else -1.0
            if con_pag:
                sellitos.append((pag, -lado_p * w * 0.12, paso, True))
            for j in range(con_pino):
                sellitos.append((pino, (lado_p * 0.6 if j == 0 else -lado_p * 0.72) * w, paso, False))
            for (A, dx, p, es_pag) in sellitos:
                ancho_s = A.shape[1] * p
                _, c1 = _pico_cima(np.array([a0 + dx]), np.array([0.0]), a0, w, h, k * 100 + n, paso=max(paso, 0.7))
                base = float(c1[0]) - (p if not es_pag else 0.0)
                if base < 1.0:
                    continue
                sx = x - dx + ancho_s / 2
                if not es_pag and dx > 0:
                    sx = ancho_s - sx                                  # el pino del otro lado, volteado
                letra = _estampa_k(A, sx, e_ - base, p)
                s = (letra != ".") & ~libre[ii]
                tono = mezcla(cuerpo, hx("#141433"), 0.35) if es_pag else mezcla(cuerpo, hx("#12322F"), 0.45)
                L.rgb[ii[s]] = tono
                if es_pag:
                    techo = s & (letra == "r")                                       # aleros: teja de jade a la luz de la luna, el canto de arriba más claro
                    L.rgb[ii[techo]] = mezcla(tono, hx("#3E9C80"), 0.4)
                    L.rgb[ii[techo & (_estampa_k(A, sx, e_ - base + p, p) != "r")]] = mezcla(tono, hx("#7DCDB0"), 0.55)
                    L.rgb[ii[s & (letra == "w")]] = ambar
                    L.rgb[ii[s & (letra == "W")]] = ambar_c
        if k == 2:
            # el puente colgante, larguísimo, entre dos picos cercanos: tablas punteadas, cuerda de arriba y tirantes
            a1, e1, a2, e2 = 96.0, 13.0, 121.0, 11.0
            t = (az - a1) / (a2 - a1)
            ent = (t > 0) & (t < 1)
            cat = e1 + (e2 - e1) * t - 6.2 * 4 * t * (1 - t) * 0.5
            tabla = ent & (np.abs(el - cat) < 0.2)
            cuerda = ent & (np.abs(el - cat - 1.4 + 1.0 * 4 * t * (1 - t) * 0.5) < 0.19)
            tirante = ent & (el > cat) & (el < cat + 1.4 - 1.0 * 4 * t * (1 - t) * 0.5) & (np.floor(az / 0.36) % 5 == 0)
            L.rgb[tabla & (np.floor(az / 0.36) % 4 != 3)] = hx("#17183A")
            L.rgb[cuerda | tirante] = mezcla(hx("#17183A"), hx("#3D3C7E"), 0.35)
            farol = ent & (np.abs(el - cat - 0.4) < 0.2) & (np.floor(az / 0.36) % 20 == 10)
            L.rgb[farol] = ambar

    # --- el mar de nubes: capas de lomos en espiral (nube oriental, en escalones) que se pierden hacia abajo ---
    rizo = _arte(RIZO_CIMA)
    marfil = hx("#F2E4CC")
    for k, (base, alto, cuantos, sombra, cuerpo, lomo, canto) in enumerate(NUBES_CIMA):
        per = 360.0 / cuantos
        fase = (k * 0.37 % 1.0) * per
        i = np.floor((az + fase) / per)
        t = (az + fase) / per - i
        tam = 0.55 + 0.45 * _h1(i % cuantos, 20 + k)                                 # lomos grandes y chicos
        paso = max(0.35, round(alto / 3.0 / 0.35) * 0.35 * 0.5)
        tq = (np.floor(t * per / paso) * paso + paso / 2) / per
        arco = np.sqrt(np.clip(1.0 - ((tq - 0.5) / 0.5) ** 2, 0, 1))
        cima = base + np.floor(alto * tam * arco / paso) * paso
        d = cima - el
        dentro = d > 0
        col = np.tile(hx(cuerpo), (len(el), 1))
        col[d < paso * 2.01] = hx(lomo)
        col[d < paso * 1.01] = hx(canto)
        col[d > alto * 0.75 + 2 * paso] = hx(sombra)
        # el rizo: espiral cuadrada en el corazón de cada lomo grande
        pr = paso
        rx = (t - 0.5) * per + rizo.shape[1] * pr / 2
        ry = el - (base + alto * tam - paso * 2 - rizo.shape[0] * pr)
        es_rizo = _estampa(rizo, np.where(i % 2 == 0, rx, rizo.shape[1] * pr - rx), ry, pr) & (tam > 0.7) & (k >= 1)
        col[es_rizo & dentro] = hx(canto if k < 5 else lomo)
        # la luna toca los cantos de las nubes que tiene debajo
        toque = np.exp(-(dl / 26.0) ** 2) * (0.75 if k < 4 else 0.45)
        cl = (d < paso * 1.01) | es_rizo
        col[cl] = mezcla(col[cl], marfil, toque[cl][:, None])
        L.rgb[dentro] = col[dentro]
    # lo más hondo: se apaga en cuadros grandes
    sube = np.maximum(-D[:, 1], 0.05)
    X, Z = D[:, 0] / sube, D[:, 2] / sube
    h3 = _h1(np.floor(X * 3.0) * 7919 + np.floor(Z * 3.0) * 104729, 31)
    hondo = el < -38.0
    L.rgb[hondo] = mezcla(hx("#272A6A"), hx("#1C1F54"), np.clip((-38.0 - el[hondo]) / 20.0, 0, 1)[:, None])
    m = hondo & (h3 > 0.72)
    L.rgb[m] = mezcla(L.rgb[m], hx("#383C84"), 0.5)

    if sellos:
        # --- farolitos de papel que suben: grupos de 6 a 12, ámbar, más chicos cuanto más lejos (ninguno delante de la luna) ---
        for (a, e, n, tam) in ((28, 26, 11, 2), (64, 44, 8, 1), (104, 30, 12, 2), (139, 55, 7, 1), (168, 36, 9, 2), (203, 27, 10, 2), (229, 58, 6, 1),
                               (318, 30, 10, 2), (341, 50, 7, 1), (3, 66, 6, 1), (298, 62, 6, 1), (243, 34, 8, 1)):
            for j in range(n):
                fx = rng.uniform(-6.0, 6.0) + 2.0 * math.sin(j * 1.7)
                fy = (j - n / 2) * 1.5 + rng.uniform(-0.7, 0.7)
                if e + fy < 21.0 or e + fy > 80.0:
                    continue
                g = tam if j % 3 else max(1, tam - 1)
                d0 = lambda ex, ey: _dir_local(a, e, np.array([fx + ex]), np.array([fy + ey]))
                if g == 1:
                    _cuadritos(L, d0(0, 0), ambar, 0.95)
                    _cuadritos(L, d0(0, -0.36), hx("#B85A2A"), 0.6)
                else:
                    for (ex, ey, c_, t_) in ((0, 0, ambar_c, 1.0), (0.36, 0, ambar, 1.0), (0, 0.36, ambar, 1.0), (0.36, 0.36, ambar, 1.0),
                                             (0, -0.36, hx("#D06A2A"), 0.95), (0.36, -0.36, hx("#B85A2A"), 0.95), (0.18, 0.72, hx("#8A4A3A"), 0.6)):
                        _cuadritos(L, d0(ex, ey), c_, t_)


def cima():
    L = Lienzo(CARAS[:5], N)
    pinta_cima(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta_cima(Ld, False)
    cubo = guardar_cielo("Cima", L, Ld)
    informe_costuras("Cima", cubo)
    a = LUNA_CIMA[0]
    vistas("Cima", cubo, (a, 14), (a, 52), extra=[((110, 16), None), ((30, 18), None), ((200, 20), None), ((335, 30), None)])
    # como se verá en el juego (monigote): el muro del patio y el dragón (jade y oro) recortado contra la luna
    img = vista(cubo, a, 10)
    f, r = direccion(a * G, 10 * G), derecha(a * G)
    u = np.cross(r, f)
    u = -u if u[1] < 0 else u
    t = math.tan(35 * G)
    X, Y = np.meshgrid((np.arange(1280) + 0.5 - 640) / 360 * t, -(np.arange(720) + 0.5 - 360) / 360 * t)
    d = f[None, None] + X[..., None] * r + Y[..., None] * u
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    e = np.arcsin(d[..., 1]) / G
    z = (np.arctan2(d[..., 2], d[..., 0]) / G - a + 180.0) % 360.0 - 180.0
    muro = e < 4.0 + 1.0 * (np.floor(z / 6.0) % 2 == 0)
    img[muro] = (120, 52, 40)
    img[muro & (e > 3.0)] = (62, 156, 128)
    img[e < -1.0] = (92, 104, 100)
    jefe = (np.abs(z + 0.5) < 4.0) & (e > -1.0) & (e < 13.0) | (np.hypot(z + 0.5, (e - 16.0) * 1.1) < 4.0) | (np.abs(np.abs(z + 0.5) - 9.0) < 4.5) & (e > 9.0) & (e < 23.0 - np.abs(z) * 0.4)
    img[jefe] = (33, 117, 86)
    img[jefe & (np.abs(e - 9.5) < 0.5)] = (208, 160, 53)
    Image.fromarray(img).save(os.path.join(SAL, "CieloCima_vista7.png"))


# ----------------------------------------------------------------------------
# EL ATRIO DEL CIELO OLVIDADO: el mismo cielo de día (CieloAtrio) y en el eclipse (CieloEclipse). El juego cambia uno por otro a media pelea:
# el astro va en el mismo lugar exacto y las nubes y las islas tienen la misma forma; sólo cambia la luz.
# ----------------------------------------------------------------------------
ASTRO_DIOS = (270.0, 13.0, 11.0)      # (azimut desde +X hacia +Z, altura del centro, radio): el centro de la cara Ft, detrás del trono
BANDAS_DIOS = {
    False: [(-90, "#F6E7BC"), (-6, "#F7E9C0"), (3, "#F4E6BE"), (7, "#E8E4C6"), (11, "#D6E2D2"), (16, "#BEDCDE"), (23, "#A4D2E6"), (31, "#8CC6EA"),
            (41, "#78BAEA"), (53, "#66ACE6"), (66, "#589EDE"), (79, "#4C92D6")],
    True: [(-90, "#6A3C6E"), (-6, "#66396E"), (3, "#5C356E"), (7, "#52316C"), (11, "#482C68"), (16, "#3E2762"), (23, "#34225A"), (31, "#2B1D52"),
           (41, "#231848"), (53, "#1C133E"), (66, "#160F34"), (79, "#110B2B")]}
NUBES_DIOS = {  # (base, alto de los lomos, cuántos en la vuelta) y, por luz: sombra, cuerpo, lomo, canto. De lejos a cerca
    "forma": [(1.4, 1.6, 54), (-0.2, 2.4, 38), (-2.6, 3.2, 28), (-6.2, 4.4, 22), (-11.5, 5.8, 16), (-19.0, 7.8, 12), (-30.0, 10.0, 9)],
    False: [("#E6D9B4", "#F2E8CA", "#FBF4DE", "#FFE9A0"), ("#E2D4AE", "#F0E6C8", "#FCF6E2", "#FFE28A"), ("#DCCDA8", "#EFE5C8", "#FDF8E6", "#FFDC78"),
            ("#D6C6A4", "#EEE4CA", "#FEFAEA", "#FFD768"), ("#CFBFA2", "#ECE2CC", "#FFFCEE", "#FFD25C"), ("#C8B8A0", "#E8DECC", "#FFFDF2", "#FFCE52"),
            ("#C0B09E", "#E2D8CA", "#FFFEF6", "#FFCA4A")],
    True: [("#3A2A66", "#44326E", "#56407E", "#8A5AD8"), ("#33265E", "#3E2E6A", "#503C7A", "#9462E0"), ("#2C2258", "#372A64", "#4A3876", "#9C68E8"),
           ("#261E52", "#30265E", "#433472", "#A46EF0"), ("#201A4A", "#2A2258", "#3C306C", "#AC74F6"), ("#1A1642", "#241E50", "#352B64", "#B26BFF"),
           ("#15123A", "#1E1A48", "#2E265C", "#B26BFF")]}
ISLAS_DIOS = [  # (azimut, altura de su piso, medio ancho, hondo, distancia 0–2, templete 0/1/2)
    (8, 9.0, 2.2, 3.0, 0, 1), (31, 13.5, 1.8, 2.4, 0, 0), (58, 7.5, 2.4, 3.2, 0, 2), (83, 15.0, 1.6, 2.2, 0, 1), (127, 10.5, 2.2, 3.0, 0, 0), (152, 16.0, 1.8, 2.4, 0, 2),
    (176, 8.0, 2.4, 3.2, 0, 1), (214, 14.0, 2.0, 2.6, 0, 2), (236, 9.5, 1.8, 2.4, 0, 0), (304, 10.5, 1.8, 2.4, 0, 1), (331, 15.5, 2.0, 2.6, 0, 2), (351, 6.5, 1.6, 2.2, 0, 0),
    (20, 6.0, 4.0, 5.5, 1, 2), (69, 11.0, 3.6, 5.0, 1, 1), (107, 5.5, 4.2, 6.0, 1, 2), (163, 12.0, 3.8, 5.2, 1, 1), (198, 5.0, 4.0, 5.6, 1, 2), (242, 16.0, 3.2, 4.4, 1, 0),
    (298, 16.5, 3.2, 4.4, 1, 0), (342, 9.0, 3.8, 5.2, 1, 1),
    (44, 12.0, 6.5, 9.0, 2, 2), (93, 14.5, 5.5, 8.0, 2, 1), (140, 7.5, 7.0, 10.0, 2, 2), (186, 15.5, 5.5, 8.0, 2, 1), (226, 6.0, 6.5, 9.0, 2, 2), (316, 6.5, 6.5, 9.0, 2, 2)]
MANO_DIOS = [(0, -3.2), (-2.0, -1.0), (2.0, -1.0), (-2.2, 1.6), (-0.8, 2.1), (0.8, 2.1), (2.2, 1.6), (-2.9, 4.2), (-0.9, 5.3), (0.9, 5.5), (2.7, 4.5), (3.9, 0.4)]
MANO_LINEAS = [(0, 1), (0, 2), (1, 3), (2, 6), (3, 4), (4, 5), (5, 6), (3, 7), (4, 8), (5, 9), (6, 10), (2, 11)]


def pinta_dios(L, sellos=True, noche=False):
    rng = np.random.default_rng(909)
    az, el, D = L.az % 360.0, L.el, L.D
    aza, ela, ra = ASTRO_DIOS
    astro_d = direccion(aza * G, ela * G)
    anga = L.angulo_a(astro_d)
    da = _dif(az, aza)
    bandas_ = BANDAS_DIOS[noche]

    # --- el aire: azul claro arriba y oro pálido al horizonte; de noche, violeta hondo y magenta apagado. Más claro alrededor del astro ---
    L.rgb[:] = bandas(L, el - (11.0 if not noche else 8.0) * np.exp(-(anga / 40.0) ** 2), bandas_, ancho=0.9)
    fondo_horiz = hx(bandas_[1][1])

    if sellos and noche:
        def peso(v):
            g_ = math.degrees(math.acos(max(-1.0, min(1.0, float(v @ astro_d)))))
            return 0.0 if g_ < ra * 1.9 else (0.3 if g_ < 46.0 else 1.0)                # pocas estrellas donde van las manos, para que se lean
        blanca, lila, calida = [241, 236, 255, 1.0], [206, 180, 255, 0.9], [255, 236, 200, 0.9]
        estrellas(L, rng, 560, np.array([[1.0]]), [[190, 170, 240, 0.5], [214, 200, 255, 0.7], lila, calida], peso, el_min=20.0)
        estrellas(L, rng, 80, np.array([[1.0, 0.75], [0.75, 0.5]]), [blanca, lila, calida], peso, el_min=23.0)
        estrellas(L, rng, 20, np.array([[0.35, 0.8, 0.35], [0.8, 1.0, 0.8], [0.35, 0.8, 0.35]]), [blanca, lila], peso, el_min=27.0)      # cuadro entero: nada de «+»
        # lluvia de estrellas fugaces: rayitas cortas, todas cayendo hacia el mismo lado
        for (a, e, n) in ((18, 44, 5), (52, 62, 4), (88, 38, 6), (121, 55, 5), (158, 42, 4), (196, 60, 5), (222, 36, 6), (318, 40, 6), (346, 58, 4), (300, 66, 4), (240, 70, 4), (70, 76, 4)):
            for j in range(n):
                _cuadritos(L, _dir_local(a, e, np.array([-j * 0.36]), np.array([j * 0.36])), hx("#F1ECFF") if j < 2 else hx("#B26BFF"), (1.0, 0.95, 0.7, 0.5, 0.32, 0.2)[j])
        # seis manos de luz, en constelación, alrededor del eclipse: muy tenues, con los dedos hacia afuera
        for k in range(6):
            ang = (12.0 + k * 31.2) * G
            cx_, cy_ = math.cos(ang) * 33.0, math.sin(ang) * 33.0
            giro = ang - math.pi / 2
            pts = [(cx_ + (x * math.cos(giro) - y * math.sin(giro)) * 1.8, cy_ + (x * math.sin(giro) + y * math.cos(giro)) * 1.8) for (x, y) in MANO_DIOS]
            for (i, j) in MANO_LINEAS:
                (x0, y0), (x1, y1) = pts[i], pts[j]
                n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 0.9))
                t = np.arange(1, n) / n
                _cuadritos(L, _dir_local(aza, ela, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), hx("#A98CF0"), 0.45)
            for n_, (x, y) in enumerate(pts):
                _cuadritos(L, _dir_local(aza, ela, np.array([x]), np.array([y])), hx("#F1ECFF"), 0.85 if n_ >= 7 else 0.6)

    # --- el astro: de día, sol blanco liso con dos anillos de luz en escalones; en el eclipse, disco negro con corona de fuego de puntas desiguales ---
    xl, yl, okl = _local(L, aza, ela)
    rr = np.hypot(xl, yl)
    q = 1.4
    xq2, yq2 = np.floor(xl / q) * q + q / 2, np.floor(yl / q) * q + q / 2
    rq = np.hypot(xq2, yq2)
    q1 = 0.7
    xq, yq = np.floor(xl / q1) * q1 + q1 / 2, np.floor(yl / q1) * q1 + q1 / 2
    if not noche:
        for (r1, col, t) in ((ra * 2.3, "#FFF6D8", 0.16), (ra * 1.9, "#FFF8DC", 0.22), (ra * 1.5, "#FFFAE4", 0.3)):
            m = okl & (rq < r1)
            L.rgb[m] = mezcla(L.rgb[m], hx(col), t)
        for (r0, r1) in ((ra * 1.72, ra * 1.86), (ra * 1.3, ra * 1.5)):                     # los dos anillos
            m = okl & (rq >= r0) & (rq < r1)
            L.rgb[m] = mezcla(L.rgb[m], hx("#FFFFF4"), 0.7)
        L.rgb[okl & (rr < ra)] = hx("#FFFEF4")
    else:
        for (r1, col, t) in ((ra * 2.3, "#6A3CA8", 0.18), (ra * 1.9, "#7E48C4", 0.24), (ra * 1.5, "#9A5CE4", 0.3)):
            m = okl & (rq < r1)
            L.rgb[m] = mezcla(L.rgb[m], hx(col), t)
        ang = np.arctan2(yq, xq)
        sec = np.floor((ang / G + 180.0) / (360.0 / 26))
        punta = ra * (1.14 + 0.62 * _h1(sec, 77) ** 1.6)                                    # cada lengua, de largo distinto
        medio_ = np.abs((ang / G + 180.0) / (360.0 / 26) - sec - 0.5) * 2                    # 0 en el eje de la lengua, 1 en su orilla
        largo = ra + (punta - ra) * (1 - medio_ ** 1.2)
        rqq = np.hypot(xq, yq)
        fuego = okl & (rqq < largo)
        L.rgb[fuego] = hx("#B26BFF")
        L.rgb[fuego & (rqq < ra + (largo - ra) * 0.55)] = hx("#D9B8FF")
        L.rgb[fuego & (rqq < ra + (largo - ra) * 0.25 + 0.5)] = hx("#F1ECFF")
        L.rgb[okl & (rr < ra)] = hx("#06030E")

    # --- islas flotantes con templetes, en tres distancias; ninguna delante del astro ---
    if not noche:
        ROCA = [("#D9D3C6", "#B7B4BC", "#F4EEDC"), ("#CFC6B6", "#A39C9E", "#F6EFDA"), ("#C2B6A2", "#8C8280", "#F8F0D8")]      # (piso y templo, panza, canto)
        ORO, SOMB, LUZT = hx("#F5BB2C"), hx("#8E8894"), None
    else:
        ROCA = [("#4A3A78", "#3A2C66", "#7A5CC0"), ("#3A2E68", "#2A2052", "#8A62D8"), ("#2A224E", "#1A1438", "#9C68EE")]
        ORO, SOMB, LUZT = hx("#B8963F"), hx("#140F2C"), hx("#B26BFF")
    for (a0, e0, w, h, k, templo) in ISLAS_DIOS:
        if abs(_dif(np.array([a0]), aza)[0]) < ra + w + 8.0:
            continue
        cerca_de = (np.abs(_dif(az, a0)) < w + 1.0) & (el > e0 - h - 1.0) & (el < e0 + w * 1.8 + 1.0)
        if not cerca_de.any():
            continue
        ii = np.nonzero(cerca_de)[0]
        p = (0.35, 0.35, 0.7)[k]
        x = _dif(az[ii], a0)
        xs = np.floor(x / p) * p + p / 2
        e_ = np.floor((el[ii] - e0) / p) * p + p / 2
        piso, panza, canto = (hx(c) for c in ROCA[k])
        velo = (0.5, 0.28, 0.08)[k]
        piso, panza, canto = mezcla(piso, fondo_horiz, velo), mezcla(panza, fondo_horiz, velo), mezcla(canto, fondo_horiz, velo * 0.6)
        col = L.rgb[ii].copy()
        fx = np.abs(xs) / w
        hondo_ = np.floor(h * np.clip(1 - fx, 0, 1) ** 0.75 * (0.75 + 0.25 * np.cos(xs * 2.2 / w * 3.0)) / p) * p      # panza en escalones, con dientes
        roca = (fx < 1) & (e_ < 0) & (e_ > -hondo_)
        col[roca] = panza
        col[roca & (e_ > -p * 2.01)] = piso
        col[roca & (e_ > -p * 1.01)] = canto
        col[roca & (e_ < -hondo_ + p * 1.01) & (np.floor(xs / p) % 3 == 0)] = mezcla(panza, SOMB, 0.5)
        if templo:
            b = w * 0.62                                                                   # medio ancho del templete
            alto_c = w * (0.75 if templo == 1 else 1.05)
            grada = (np.abs(xs) < b + p) & (e_ > 0) & (e_ < p * 1.01)
            cols = (np.abs(xs) < b) & (e_ > p) & (e_ < p + alto_c)
            col[grada] = canto
            col[cols] = mezcla(piso, SOMB, 0.55)                                           # el fondo, en sombra
            col[cols & (np.floor((xs + b) / p) % 3 == 0)] = canto                            # columnas
            dintel = (np.abs(xs) < b + p) & (e_ > p + alto_c) & (e_ < p + alto_c + p * 1.01)
            col[dintel] = ORO
            ee = e_ - (p + alto_c + p)
            techo = (ee > 0) & (np.abs(xs) < b + p - np.floor(ee / p) * p * (1.0 if templo == 1 else 2.0))
            col[techo] = piso
            col[techo & (np.abs(xs) > b + p - np.floor(ee / p) * p * (1.0 if templo == 1 else 2.0) - p * 1.01)] = canto
            if LUZT is not None:
                col[cols & (np.abs(xs) < p * 1.01) & (e_ < p + alto_c * 0.6)] = LUZT       # una luz encendida adentro
            else:
                col[cols & (np.abs(xs) < p * 1.01) & (e_ < p + alto_c * 0.6)] = ORO
        L.rgb[ii] = col

    # --- el mar de nubes: capas de lomos en escalones que se pierden hacia abajo; el canto, de oro (o violeta) ---
    for k, (base, alto, cuantos) in enumerate(NUBES_DIOS["forma"]):
        sombra, cuerpo, lomo, canto = NUBES_DIOS[noche][k]
        per = 360.0 / cuantos
        fase = (k * 0.41 % 1.0) * per
        i = np.floor((az + fase) / per)
        t = (az + fase) / per - i
        tam = 0.5 + 0.5 * _h1(i % cuantos, 60 + k)
        paso = max(0.35, round(alto / 3.0 / 0.35) * 0.35 * 0.5)
        tq = (np.floor(t * per / paso) * paso + paso / 2) / per
        arco = np.sqrt(np.clip(1.0 - ((tq - 0.5) / 0.5) ** 2, 0, 1))
        cima_ = base + np.floor(alto * tam * arco / paso) * paso
        d = cima_ - el
        dentro = d > 0
        col = np.tile(hx(cuerpo), (len(el), 1))
        col[d < paso * 3.01] = hx(lomo)
        col[d < paso * 1.01] = hx(canto)
        col[d > alto * 0.75 + 2 * paso] = hx(sombra)
        toque = np.exp(-(da / 30.0) ** 2) * (0.55 if k < 4 else 0.3)                        # el astro aclara lo que tiene debajo
        cl = d < paso * 3.01
        col[cl] = mezcla(col[cl], hx("#FFFFF4") if not noche else hx("#D9B8FF"), toque[cl][:, None] * (1.0 if not noche else 0.5))
        L.rgb[dentro] = col[dentro]
    sube = np.maximum(-D[:, 1], 0.05)
    X, Z = D[:, 0] / sube, D[:, 2] / sube
    h3 = _h1(np.floor(X * 3.0) * 7919 + np.floor(Z * 3.0) * 104729, 33)
    hondo = el < -38.0
    c0, c1, c2 = (("#E2D8CA", "#CDBFAE", "#F2EADC") if not noche else ("#1E1A48", "#141034", "#2E265C"))
    L.rgb[hondo] = mezcla(hx(c0), hx(c1), np.clip((-38.0 - el[hondo]) / 20.0, 0, 1)[:, None])
    m = hondo & (h3 > 0.72)
    L.rgb[m] = mezcla(L.rgb[m], hx(c2), 0.5)


def _cielo_dios(nombre, noche):
    L = Lienzo(CARAS[:5], N)
    pinta_dios(L, True, noche)
    Ld = Lienzo(["Dn"], 64)
    pinta_dios(Ld, False, noche)
    cubo = guardar_cielo(nombre, L, Ld)
    informe_costuras(nombre, cubo)
    a = ASTRO_DIOS[0]
    vistas(nombre, cubo, (a, 14), (a, 52), extra=[((110, 16), None), ((30, 18), None), ((200, 20), None), ((335, 30), None)])


def atrio():
    _cielo_dios("Atrio", False)


def eclipse_cielo():
    """El cielo del eclipse (`CieloEclipse`). No se llama `eclipse` porque así se llama ya el astro de más abajo."""
    _cielo_dios("Eclipse", True)


# ----------------------------------------------------------------------------
# ASTROS (fondo negro puro: Roblox los suma al cielo). 64x64 cuadritos x8 = 512.
# ----------------------------------------------------------------------------
def _malla(n=64):
    yy, xx = np.mgrid[0:n, 0:n]
    X = xx + 0.5 - n / 2
    Y = yy + 0.5 - n / 2
    return X, Y, np.sqrt(X * X + Y * Y), BAYER[yy % 2, xx % 2]


def guardar_astro(nombre, img):
    a = np.clip(img, 0, 255).astype(np.uint8)
    Image.fromarray(a).resize((512, 512), Image.NEAREST).save(os.path.join(SAL, nombre + ".png"), optimize=True)


def luna():
    X, Y, R, B = _malla()
    img = np.zeros((64, 64, 3))
    rd = R + (B - 0.5) * 1.6
    for r, c in ((31.0, (4, 26, 30)), (28.6, (7, 44, 48)), (26.2, (11, 66, 70)), (24.2, (18, 96, 98)), (22.8, (30, 134, 132))):
        img[rd < r] = c
    RD = 21.0
    disco = R < RD
    img[disco] = hx("#E6F4EC")
    # luz arriba a la izquierda, sombra de la orilla abajo a la derecha
    img[disco & (np.hypot(X + 4.5, Y + 4.5) < 14.5)] = hx("#F8FFF4")
    img[disco & (np.hypot(X + 3.2, Y + 3.2) > 20.2)] = hx("#C2E2DC")
    img[disco & (np.hypot(X + 2.0, Y + 2.0) > 21.6)] = hx("#9DCBCD")
    # mares: manchas hechas de bolitas
    mar = np.zeros_like(disco)
    for (x, y, r) in ((-7, -6, 5.2), (-2.5, -8.5, 4.0), (-10.5, -1, 3.6), (5, 3, 5.6), (9.5, 7, 3.8), (1.5, 8, 3.4),
                      (-6, 9.5, 3.0), (10, -8, 2.6), (2, -1.5, 2.4)):
        mar |= np.hypot(X - x, Y - y) < r
    mar &= R < RD - 1.2
    img[mar] = hx("#BEDDD8")
    mar2 = np.zeros_like(disco)
    for (x, y, r) in ((-6.5, -6, 2.8), (5.5, 3.5, 3.2), (9.5, 7.5, 1.8), (-10.5, -0.5, 1.6)):
        mar2 |= np.hypot(X - x, Y - y) < r
    img[mar2 & mar] = hx("#A2CCCD")
    # cráteres: hoyo con sombra arriba-izquierda y labio claro abajo-derecha
    for (x, y, r) in ((-13, 7, 2.6), (12, -3, 2.2), (-1, 14, 2.4), (6, -13, 2.0), (-3.5, 2.5, 1.6), (15, 9, 1.5),
                      (-14.5, -8, 1.5), (3.5, 16.5, 1.2), (-9, 15, 1.3), (14.5, -11, 1.2), (0.5, -16, 1.3)):
        d = np.hypot(X - x, Y - y)
        hoyo = (d < r) & (R < RD - 0.8)
        img[hoyo] = hx("#B4D6D4")
        img[hoyo & (np.hypot(X - x - 0.9, Y - y - 0.9) > r - 0.25)] = hx("#86B6BF")
        labio = (d >= r) & (d < r + 1.0) & (X - x + Y - y > 0.6) & (R < RD - 0.5)
        img[labio] = hx("#FFFFFF")
    # orilla turquesa
    img[(R >= RD) & (R < RD + 1.0)] = hx("#8CF3E4")
    img[(R >= RD - 1.0) & (R < RD) & (X + Y < -2)] = hx("#FFFFFF")
    guardar_astro("Luna", img)


def sol():
    X, Y, R, B = _malla()
    img = np.zeros((64, 64, 3))
    rd = R + (B - 0.5) * 2.0
    for r, c in ((31.0, (34, 14, 2)), (27.5, (62, 28, 4)), (23.5, (98, 50, 8)), (19.5, (150, 86, 16)), (16.0, (205, 130, 30))):
        img[rd < r] = c
    th = np.arctan2(Y, X)
    # rayos escalonados: 8 largos y 8 cortos
    for (n, desfase, r0, largo, w0, cols) in (
            (8, math.pi / 8, 12.0, 9.5, 2.6, ("#FFB52E", "#F58A22", "#D9641A")),
            (8, 0.0, 12.0, 17.5, 3.6, ("#FFD24A", "#FFA92A", "#EE7A1E"))):
        paso = 2 * math.pi / n
        fi = (th - desfase + paso / 2) % paso - paso / 2
        a = R * np.cos(fi)                 # a lo largo del rayo
        p = np.abs(R * np.sin(fi))         # a lo ancho
        q = (a - r0) / largo
        ancho = np.floor(w0 * (1 - q) * 2 + 0.5) / 2
        rayo = (q >= -0.2) & (q < 1) & (p < ancho)
        img[rayo & (q >= 0.62)] = hx(cols[2])
        img[rayo & (q < 0.62)] = hx(cols[1])
        img[rayo & (q < 0.30)] = hx(cols[0])
    img[R < 13.2] = hx("#FF9F26")
    img[R < 12.2] = hx("#FFC938")
    img[R < 10.6] = hx("#FFE46A")
    img[np.hypot(X + 1.2, Y + 1.2) < 8.4] = hx("#FFF4A8")
    img[np.hypot(X + 2.2, Y + 2.2) < 5.4] = hx("#FFFDE6")
    guardar_astro("Sol", img)


def eclipse():
    X, Y, R, B = _malla()
    img = np.zeros((64, 64, 3))
    th = np.arctan2(Y, X)
    rayo = (0.50 + 0.30 * np.sin(4 * th + 0.6) + 0.22 * np.sin(7 * th + 2.1) + 0.16 * np.sin(13 * th + 4.0)
            + 0.10 * np.sin(22 * th + 1.0))
    rayo = np.clip(rayo, 0.05, 1.2)
    # escalonar el ángulo para que los rayos salgan en gajos
    largo = 2.2 + 8.0 * rayo ** 1.7
    RD = 15.0
    inten = np.exp(-(R - RD) / largo) * np.clip((31.5 - R) / 9.0, 0, 1) ** 0.7 + (B - 0.5) * 0.09
    for u, c in ((0.065, "#2A1660"), (0.12, "#4A2390"), (0.20, "#7B33B4"), (0.31, "#B23C9C"), (0.44, "#E2503E"),
                 (0.60, "#FF8A2E"), (0.80, "#FFC65A")):
        img[inten > u] = hx(c)
    img[(R >= RD) & (R < RD + 1.6)] = hx("#FFE9A6")
    img[(R >= RD) & (R < RD + 0.8)] = hx("#FFFBE8")
    img[R < RD] = 0
    img[R > 31.0] = 0
    # anillo de diamante: cuenta brillante arriba a la derecha
    bx, by = 10.5, -10.5
    d = np.maximum(np.abs(X - bx), np.abs(Y - by))
    cr = ((np.abs(X - bx) < 0.6) & (np.abs(Y - by) < 5.2)) | ((np.abs(Y - by) < 0.6) & (np.abs(X - bx) < 5.2))
    img[cr & (R >= RD)] = hx("#FFD98A")
    cr2 = ((np.abs(X - bx) < 0.6) & (np.abs(Y - by) < 3.2)) | ((np.abs(Y - by) < 0.6) & (np.abs(X - bx) < 3.2))
    img[cr2 & (R >= RD - 1)] = hx("#FFFFFF")
    img[(d < 1.6) & (R >= RD - 1.5)] = hx("#FFFFFF")
    guardar_astro("Eclipse", img)


def astros():
    luna(); sol(); eclipse()
    hoja = Image.new("RGB", (512 * 3, 512), (0, 0, 0))
    fondos = ((12, 34, 78), (60, 150, 205), (40, 18, 60))
    for i, n in enumerate(("Luna", "Sol", "Eclipse")):
        a = np.asarray(Image.open(os.path.join(SAL, n + ".png")).convert("RGB")).astype(np.int64)
        f = np.zeros_like(a); f[:] = fondos[i]
        f[:, :256] = (0, 0, 0)
        hoja.paste(Image.fromarray(np.clip(a + f, 0, 255).astype(np.uint8)), (512 * i, 0))
    hoja.save(os.path.join(SAL, "Astros_hoja.png"))


# ----------------------------------------------------------------------------
# PARTÍCULAS
# ----------------------------------------------------------------------------
def sangrar(rgba):
    """Los cuadritos transparentes toman el color del vecino (para que no salga orilla oscura)."""
    a = rgba.astype(np.float64)
    hay = a[..., 3] > 0
    col = a[..., :3] * hay[..., None]
    peso = hay.astype(np.float64)
    if not hay.any():
        return rgba
    media = col.reshape(-1, 3).sum(0) / peso.sum()
    for _ in range(40):
        if peso.min() > 0:
            break
        c2 = np.zeros_like(col); p2 = np.zeros_like(peso)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                c2 += np.roll(np.roll(col, dy, 0), dx, 1)
                p2 += np.roll(np.roll(peso, dy, 0), dx, 1)
        nuevo = (peso == 0) & (p2 > 0)
        col[nuevo] = c2[nuevo] / p2[nuevo][:, None]
        peso[nuevo] = 1
    col[peso == 0] = media
    out = rgba.copy()
    t = ~hay
    out[t, :3] = np.clip(np.round(col[t]), 0, 255).astype(np.uint8)
    return out


def tira(nombre, cuadros, fondo=(22, 18, 30)):
    """Guarda 16 cuadros de 32x32 como tira de 4x4 (1024x1024) y una hoja de revisión."""
    hoja = np.zeros((128, 128, 4), dtype=np.uint8)
    for i, c in enumerate(cuadros):
        assert c.shape == (32, 32, 4)
        op = c[..., 3] > 0
        assert not op[:2].any() and not op[-2:].any() and not op[:, :2].any() and not op[:, -2:].any(), \
            "%s cuadro %d invade el margen" % (nombre, i)
        y, x = (i // 4) * 32, (i % 4) * 32
        hoja[y:y + 32, x:x + 32] = sangrar(c)
    Image.fromarray(hoja, "RGBA").resize((1024, 1024), Image.NEAREST).save(
        os.path.join(SAL, nombre + ".png"), optimize=True)
    # hoja de revisión sobre fondo oscuro (y medio fondo claro para ver orillas)
    f = np.zeros((128, 128, 3), dtype=np.float64)
    f[:] = fondo
    al = hoja[..., 3:4] / 255.0
    rev = (hoja[..., :3] * al + f * (1 - al)).astype(np.uint8)
    Image.fromarray(rev).resize((768, 768), Image.NEAREST).save(os.path.join(SAL, nombre + "_hoja.png"))
    return rev


def gif(nombre, cuadros, fondo=(22, 18, 30), ms=70, vueltas=1):
    ims = []
    for c in cuadros:
        al = c[..., 3:4] / 255.0
        rgb = (c[..., :3] * al + np.array(fondo, dtype=np.float64) * (1 - al)).astype(np.uint8)
        ims.append(Image.fromarray(rgb).resize((192, 192), Image.NEAREST))
    ims[0].save(os.path.join(SAL, nombre + "_ciclo.gif"), save_all=True, append_images=ims[1:],
                duration=ms, loop=0)


def suelta(nombre, c):
    assert c.shape == (16, 16, 4)
    Image.fromarray(sangrar(c), "RGBA").resize((128, 128), Image.NEAREST).save(
        os.path.join(SAL, nombre + ".png"), optimize=True)


def sierra(x):
    return x - math.floor(x)


FUEGO = [hx("#B5261B"), hx("#EE5A1C"), hx("#FF9A1E"), hx("#FFD445"), hx("#FFF6C8")]


def llama():
    cuadros = []
    yy, xx = np.mgrid[0:32, 0:32]
    X = xx + 0.5 - 16.0             # centro
    Y = 29.5 - (yy + 0.5)           # altura sobre la base (0 = abajo), base en la fila 29
    # lenguas: (x base, alto máx, ancho, vueltas por ciclo, fase, vaivén)
    lenguas = [(0.3, 25.0, 6.6, 2, 0.00, 1.5), (-4.8, 17.0, 4.6, 3, 0.45, 1.2), (5.0, 15.5, 4.4, 3, 0.10, -1.3),
               (-1.6, 21.0, 4.8, 1, 0.70, -1.0), (2.4, 19.0, 4.4, 2, 0.55, 1.0)]
    capas = [(1.00, 0.0), (0.78, 0.3), (0.57, 0.9), (0.37, 1.6), (0.19, 2.3)]   # (escala, base levantada)
    for f in range(16):
        t = f / 16.0
        tono = np.full((32, 32), -1, dtype=np.int64)
        for k, (esc, sube) in enumerate(capas):
            m = np.zeros((32, 32), dtype=bool)
            # bulbo de la base
            rx, ry = 8.6 * (0.22 + 0.78 * esc), 6.0 * (0.25 + 0.75 * esc)
            resp = 1 + 0.06 * math.sin(2 * math.pi * (2 * t) + 1.0)
            m |= ((X - 0.4 * math.sin(2 * math.pi * t)) / (rx * resp)) ** 2 + ((Y - 4.2 - sube) / ry) ** 2 < 1
            for (xb, hmax, w0, vueltas, fase, vai) in lenguas:
                s = sierra(vueltas * t + fase)
                h = hmax * (0.70 + 0.30 * s) * (1 + 0.07 * math.sin(2 * math.pi * t + xb)) / 1.07 * (0.30 + 0.70 * esc)
                w = w0 * (0.12 + 0.88 * esc)
                yb = sube
                q = np.clip((Y - yb) / max(h, 1e-6), 0, 1)
                ancho = w * (1 - q) ** 0.62 * np.minimum(1, (q / 0.16) ** 0.5 + 0.35)
                cx = xb * (0.4 + 0.6 * esc) + vai * q * q * 1.3 * np.sin(2 * math.pi * (t * vueltas + fase) + q * 2.5)
                m |= (np.abs(X - cx) < ancho) & (Y >= yb) & (Y < yb + h)
                # punta que se desprende al reiniciar la lengua y sigue subiendo
                if k <= 2:
                    edad = s * 16.0 / vueltas          # cuadros desde el reinicio
                    if edad < 4.6:
                        cima = hmax * (0.30 + 0.70 * 1.0) + 1.2 + edad * 1.9
                        r = (2.3 - edad * 0.48) * (1.0 - 0.33 * k)
                        cxp = xb + vai * 1.3 * math.sin(2 * math.pi * fase + 2.5) + vai * 0.35 * edad
                        if r > 0.55 and cima < 26.5:
                            m |= ((X - cxp) / r) ** 2 + ((Y - cima) / (r * 1.25)) ** 2 < 1
            tono[m] = k
        c = np.zeros((32, 32, 4), dtype=np.uint8)
        d = tono >= 0
        c[d, :3] = np.array(FUEGO)[tono[d]].astype(np.uint8)
        c[d, 3] = 255
        # chispas sueltas: cuadritos que suben por los lados y se apagan
        for (x0, y0, dx, f0, dur, col) in ((-9.5, 10, -0.25, 1, 7, 3), (10.0, 13, 0.3, 6, 6, 3), (-4.0, 21, -0.2, 11, 4, 2),
                                           (7.5, 17, 0.15, 14, 6, 3), (-11.0, 6, -0.1, 9, 5, 2)):
            e = (f - f0) % 16
            if e < dur:
                px = int(round(16 + x0 + dx * e * 2 + 0.8 * math.sin(e * 1.3)))
                py = int(round(29 - (y0 + e * 1.7)))
                if 2 <= px < 30 and 2 <= py < 30:
                    cc = col if e < dur - 2 else (1 if e < dur - 1 else 0)
                    if e == dur - 1 and (f % 2):
                        continue
                    c[py, px, :3] = FUEGO[cc].astype(np.uint8)
                    c[py, px, 3] = 255
        c[:2] = 0; c[30:] = 0; c[:, :2] = 0; c[:, 30:] = 0
        cuadros.append(c)
    tira("Llama", cuadros)
    gif("Llama", cuadros)
    return cuadros


def chispas():
    yy, xx = np.mgrid[0:16, 0:16]
    X = np.abs(xx + 0.5 - 8.0); Y = np.abs(yy + 0.5 - 8.0)
    # Chispa: cuadrito brillante con halo escalonado en cruz
    c = np.zeros((16, 16, 4), dtype=np.uint8)
    c[..., :3] = 255
    a = np.zeros((16, 16))
    a[(X + Y) < 6.2] = 46
    a[(np.maximum(X, Y) < 3) & ((X + Y) < 4.2)] = 110
    a[((X < 1) & (Y < 6)) | ((Y < 1) & (X < 6))] = 150
    a[(X + Y) < 2.2] = 215
    a[((X < 1) & (Y < 3)) | ((Y < 1) & (X < 3))] = 235
    a[(X < 1) & (Y < 1)] = 255
    c[..., 3] = a
    suelta("Chispa", c)
    # Luciérnaga: bolita con halo redondo
    c2 = np.zeros((16, 16, 4), dtype=np.uint8)
    c2[..., :3] = 255
    R = np.sqrt(X * X + Y * Y)
    a = np.zeros((16, 16))
    a[R < 6.1] = 34
    a[R < 4.7] = 78
    a[R < 3.3] = 140
    a[R < 2.2] = 255
    c2[..., 3] = a
    suelta("Luciernaga", c2)
    # Rombo: rombo macizo con orilla más suave y brillo
    c3 = np.zeros((16, 16, 4), dtype=np.uint8)
    c3[..., :3] = 255
    a = np.zeros((16, 16))
    a[(X + Y) < 6.2] = 120
    a[(X + Y) < 5.2] = 255
    c3[..., 3] = a
    gris = ((X + Y) < 5.2) & ((xx + 0.5 - 8.0) + (yy + 0.5 - 8.0) > 1.2)
    c3[gris, :3] = 205
    c3[((X + Y) < 5.2) & ((xx - 8.0) + (yy - 8.0) < -3.5), :3] = 255
    suelta("Rombo", c3)
    # hoja de revisión
    tam = 128
    rev = Image.new("RGB", (tam * 3 + 40, tam * 2 + 30), (22, 18, 30))
    for i, n in enumerate(("Chispa", "Luciernaga", "Rombo")):
        im = Image.open(os.path.join(SAL, n + ".png"))
        rev.paste(im, (10 + i * (tam + 10), 10), im)
        claro = Image.new("RGB", (tam, tam), (70, 120, 90))
        tinte = Image.new("RGBA", (tam, tam), (43, 240, 224, 255))
        tinte.putalpha(im.split()[3])
        claro.paste(tinte, (0, 0), tinte)
        rev.paste(claro, (10 + i * (tam + 10), 20 + tam))
    rev.save(os.path.join(SAL, "Sueltas_hoja.png"))


B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def _racimo(bolas, luz, tonos, quita=0.2, enc=0.16):
    """Pinta bolitas (x, y, r) en 32x32 con sombreado de media luna. Devuelve índice de tono (-1 = nada)."""
    yy, xx = np.mgrid[0:32, 0:32]
    X = xx + 0.5; Y = yy + 0.5
    t = np.full((32, 32), -1, dtype=np.int64)
    lx, ly = luz
    for (x, y, r) in bolas:
        if r < 0.7:
            continue
        dx = (X - x) / r; dy = (Y - y) / r
        ins = dx * dx + dy * dy < 1
        tb = np.zeros((32, 32), dtype=np.int64)
        tb[(dx - quita * lx) ** 2 + (dy - quita * ly) ** 2 < (1 - enc) ** 2] = 1
        if tonos > 2:
            tb[(dx - 0.5 * lx) ** 2 + (dy - 0.5 * ly) ** 2 < 0.5 ** 2] = 2
        t[ins] = tb[ins]
    return t


def _cuadro(t, colores, alfa=255, roe=0.0):
    c = np.zeros((32, 32, 4), dtype=np.uint8)
    d = t >= 0
    if roe > 0:
        yy, xx = np.mgrid[0:32, 0:32]
        d &= B4[yy % 4, xx % 4] >= roe
    c[d, :3] = np.array(colores)[t[d]].astype(np.uint8)
    c[d, 3] = alfa
    c[:2] = 0; c[30:] = 0; c[:, :2] = 0; c[:, 30:] = 0
    return c


def humo():
    rng = np.random.default_rng(5)
    cols = [hx("#B7B7C4"), hx("#DEDEE6"), hx("#FFFFFF")]
    semillas = [(rng.uniform(0, 2 * math.pi), rng.uniform(0.3, 1.0), rng.uniform(0.75, 1.15)) for _ in range(7)]
    cuadros = []
    for f in range(16):
        t = f / 15.0
        fin = 0.0 if t < 0.5 else (t - 0.5) / 0.5          # 0..1: se deshace
        enc = 1.0 - 0.72 * fin ** 1.3
        bolas = [(16.0, 18.0 - 3.0 * t, (2.6 + 6.4 * min(t, 0.5) ** 0.55 * 1.45) * (1.0 - 0.9 * fin ** 0.8))]
        for (an, dist, tam) in semillas:
            d = dist * (1.8 + 8.2 * t ** 0.7)
            r = tam * (1.9 + 4.6 * min(t, 0.55) ** 0.6 * 1.35) * enc
            bolas.append((16 + d * math.cos(an), 18.0 - 3.5 * t + d * math.sin(an) * 0.85, r))
        tono = _racimo(bolas, (-0.6, -0.8), 3)
        alfa = 235 if t < 0.5 else int(235 - 175 * fin)
        roe = 0.0 if fin < 0.6 else (fin - 0.6) * 0.9
        cuadros.append(_cuadro(tono, cols, alfa, roe))
    tira("Humo", cuadros, fondo=(40, 60, 46))


def polvo():
    rng = np.random.default_rng(8)
    cols = [hx("#C9BFB2"), hx("#E9E2D6"), hx("#FFFFFF")]
    sem = [(sg, rng.uniform(0.35, 1.0), rng.uniform(0.7, 1.2), rng.uniform(0, 1)) for sg in (-1, 1) for _ in range(4)]
    cuadros = []
    piso = 28.0
    for f in range(16):
        t = f / 15.0
        fin = 0.0 if t < 0.45 else (t - 0.45) / 0.55
        enc = 1.0 - 0.7 * fin ** 1.3
        bolas = [(16.0, piso - 2.5 - 2.0 * t, (2.4 + 4.2 * min(t, 0.45) ** 0.5) * (1.0 - 0.9 * fin ** 0.8))]
        for (sg, dist, tam, alt) in sem:
            x = 16 + sg * dist * (2.0 + 9.6 * t ** 0.6)
            r = tam * (1.8 + 5.2 * min(t, 0.5) ** 0.5) * enc
            r = min(r, 13.6 - abs(x - 16))
            y = piso - r * 0.7 - alt * 6.0 * t
            bolas.append((x, y, r))
        tono = _racimo(bolas, (0.0, -1.0), 3)
        yy = np.mgrid[0:32, 0:32][0]
        tono[yy + 0.5 > piso] = -1                       # base plana: se apoya en el piso
        alfa = 225 if t < 0.45 else int(225 - 170 * fin)
        roe = 0.0 if fin < 0.6 else (fin - 0.6) * 0.9
        cuadros.append(_cuadro(tono, cols, alfa, roe))
    tira("Polvo", cuadros, fondo=(70, 56, 44))


def hoja():
    yy, xx = np.mgrid[0:32, 0:32]
    X = xx + 0.5 - 16; Y = yy + 0.5 - 16
    cuadros = []
    for f in range(16):
        fi = 2 * math.pi * f / 16 + 0.4
        vuelta = math.cos(2 * math.pi * f / 16 + 0.9)          # voltereta: ancho aparente
        wf = max(abs(vuelta), 0.22)
        a = X * math.cos(fi) + Y * math.sin(fi)                 # a lo largo
        b = (-X * math.sin(fi) + Y * math.cos(fi)) / wf         # a lo ancho
        q = (a + 1.0) / 8.6
        dentro = (np.abs(q) < 1) & (np.abs(b) < 4.3 * np.clip(1 - q * q, 0, 1) ** 0.9 * (1 + 0.25 * q))
        c = np.zeros((32, 32, 4), dtype=np.uint8)
        haz = vuelta >= 0
        claro, medio, oscuro = (("#8FE05A", "#57B83C", "#2F8436") if haz else ("#C6E878", "#93C854", "#5E9A3E"))
        c[dentro, :3] = hx(medio).astype(np.uint8)
        c[dentro & (b < -0.2), :3] = hx(claro).astype(np.uint8)
        vena = dentro & (np.abs(b * wf) < 0.55)
        c[vena, :3] = hx(oscuro).astype(np.uint8)
        nerv = dentro & (np.abs((np.abs(b) * 0.9 - (a % 3.2)) ) < 0.45) & (wf > 0.6) & (np.abs(b) > 0.8)
        c[nerv, :3] = hx(oscuro if haz else medio).astype(np.uint8)
        tallo = (a > -12.2) & (a <= -7.2) & (np.abs(b * wf) < 0.62)
        c[tallo, :3] = hx(oscuro).astype(np.uint8)
        c[dentro | tallo, 3] = 255
        c[:2] = 0; c[30:] = 0; c[:, :2] = 0; c[:, 30:] = 0
        cuadros.append(c)
    tira("Hoja", cuadros, fondo=(36, 54, 64))
    gif("Hoja", cuadros, fondo=(36, 54, 64), ms=90)


def destello():
    yy, xx = np.mgrid[0:32, 0:32]
    X = xx + 0.5 - 16; Y = yy + 0.5 - 16
    R = np.hypot(X, Y)
    th = np.arctan2(Y, X)
    rng = np.random.default_rng(3)
    trozos = [(rng.uniform(0, 2 * math.pi), rng.uniform(0.7, 1.0), rng.integers(1, 3)) for _ in range(11)]
    cuadros = []
    for f in range(16):
        c = np.zeros((32, 32, 4), dtype=np.uint8)
        c[..., :3] = 255

        def pon(m, gris=255, alfa=255):
            c[m, :3] = gris
            c[m, 3] = np.maximum(c[m, 3], alfa)

        # estrella de 4 puntas que crece y luego se encoge
        tam = (2.5, 5.5, 9.0, 11.5, 9.5, 7.0, 4.5, 2.5, 0, 0, 0, 0, 0, 0, 0, 0)[f]
        if tam > 0:
            ax, ay = np.abs(X), np.abs(Y)
            est = (ax / tam) ** 0.55 + (ay / tam) ** 0.55 < 1
            dia = (np.abs(X + Y) / (tam * 0.5)) ** 0.6 + (np.abs(X - Y) / (tam * 0.5)) ** 0.6 < 1.25
            pon(est | dia, 255, 255)
            if f >= 2:
                pon(((ax / tam) ** 0.55 + (ay / tam) ** 0.55 < 1.18) & ~(est | dia), 225, 150)
        # rayos: 8 rayas que salen y se alejan
        if 2 <= f <= 10:
            k = f - 2
            r0 = 3.0 + 1.25 * k
            r1 = min(13.4, 7.0 + 1.9 * k)
            if k > 4:
                r0 = r1 - max(1.0, 5.5 - (k - 4) * 1.3)
            for j in range(8):
                an = j * math.pi / 4 + math.pi / 8
                a = X * math.cos(an) + Y * math.sin(an)
                p = np.abs(-X * math.sin(an) + Y * math.cos(an))
                larga = 1.0 if j % 2 == 0 else 0.72
                m = (a > r0) & (a < r0 + (r1 - r0) * larga) & (p < (0.95 if k < 4 else 0.6))
                pon(m, 255 if k < 5 else 215, 255 if k < 6 else 255 - (k - 5) * 45)
        # anillo fino que se abre
        if 3 <= f <= 9:
            rr = 4.0 + (f - 3) * 1.55
            pon((np.abs(R - rr) < 0.55) & (B4[yy % 4, xx % 4] > (f - 3) / 9.0), 235, 200 - (f - 3) * 22)
        # cuadritos que vuelan y se apagan
        if f >= 3:
            k = f - 3
            for (an, vel, tm) in trozos:
                d = 4.5 + vel * (9.0 * (1 - math.exp(-k / 4.5)))
                px = int(math.floor(16 + d * math.cos(an)))
                py = int(math.floor(16 + d * math.sin(an) + 0.04 * k * k))
                t2 = tm if k < 8 else 1
                if k > 9 and (int(an * 10) + k) % 3 == 0:
                    continue
                if 2 <= px and px + t2 <= 30 and 2 <= py and py + t2 <= 30:
                    c[py:py + t2, px:px + t2, :3] = 255 if k < 6 else 205
                    c[py:py + t2, px:px + t2, 3] = max(60, 255 - max(0, k - 5) * 28)
        c[:2, :, 3] = 0; c[30:, :, 3] = 0; c[:, :2, 3] = 0; c[:, 30:, 3] = 0
        c[c[..., 3] == 0, :3] = 0
        cuadros.append(c)
    tira("Destello", cuadros, fondo=(46, 30, 60))


def particulas():
    llama(); chispas(); humo(); polvo(); hoja(); destello()


# ----------------------------------------------------------------------------
# AGUA del Abismo: crestas de luz (Olas) y burbuja suelta
# ----------------------------------------------------------------------------
def olas():
    """Olas.png (256×256, rejilla de 64×64 cuadritos de 4 puntos): sólo la red de crestas de luz del agua poco profunda, casi blanca, con dos fuerzas de
    opacidad. Se repite sin costura en los dos sentidos: la red son las orillas entre celdas sembradas en un toro (todas las distancias dan la vuelta)."""
    n = 64
    rng = np.random.default_rng(4107)
    # semillas repartidas en una rejilla de 5×5 con desorden: celdas de tamaño parecido, ninguna gigante
    g = 5
    P = np.array([((i + 0.5 + rng.uniform(-0.38, 0.38)) * n / g, (j + 0.5 + rng.uniform(-0.38, 0.38)) * n / g) for i in range(g) for j in range(g)])
    peso = rng.uniform(0.85, 1.2, len(P))
    yy, xx = np.mgrid[0:n, 0:n]
    X = xx + 0.5 + 1.6 * np.sin(2 * math.pi * (yy + 0.5) / n * 3 + 0.7)          # la red ondula un poco (ondas que también dan la vuelta)
    Y = yy + 0.5 + 1.6 * np.sin(2 * math.pi * (xx + 0.5) / n * 2 + 2.1)
    dx = np.abs(X[..., None] - P[:, 0]) % n
    dy = np.abs(Y[..., None] - P[:, 1]) % n
    dx, dy = np.minimum(dx, n - dx), np.minimum(dy, n - dy)
    d = np.hypot(dx, dy) * peso
    o = np.argsort(d, axis=-1)
    d1 = np.take_along_axis(d, o[..., :1], -1)[..., 0]
    d2 = np.take_along_axis(d, o[..., 1:2], -1)[..., 0]
    a, b = o[..., 0], o[..., 1]
    par = (np.minimum(a, b) * 31 + np.maximum(a, b) * 17) % 7                     # cada tramo de la red tiene su fuerza
    borde = d2 - d1
    fuerte = (borde < 0.55) & (par < 4)
    suave = ((borde < 0.55) & (par >= 4)) | ((borde >= 0.55) & (borde < 1.15) & (par < 2))
    nudo = (np.take_along_axis(d, o[..., 2:3], -1)[..., 0] - d1) < 1.0             # donde se juntan tres crestas, un nudo más ancho
    fuerte |= nudo
    c = np.zeros((n, n, 4), dtype=np.uint8)
    c[..., :3] = (226, 250, 255)
    c[suave, 3] = 120
    c[fuerte, :3] = (240, 254, 255)
    c[fuerte, 3] = 235
    c[c[..., 3] == 0, :3] = 0
    cub = (c[..., 3] > 0).mean()
    im = sangrar(c)
    Image.fromarray(im, "RGBA").resize((256, 256), Image.NEAREST).save(os.path.join(SAL, "Olas.png"), optimize=True)
    # prueba de costura: la diferencia al dar la vuelta contra la diferencia entre dos filas/columnas vecinas de adentro
    al = c[..., 3].astype(np.float64)
    dv, dh = np.abs(np.diff(al, axis=0)).mean(1), np.abs(np.diff(al, axis=1)).mean(0)
    v_borde, v_dentro, v_max = np.abs(al[0] - al[-1]).mean(), dv.mean(), dv.max()
    h_borde, h_dentro, h_max = np.abs(al[:, 0] - al[:, -1]).mean(), dh.mean(), dh.max()
    print("Olas: cubierta %.1f %% (fuerte %.1f %%, suave %.1f %%) | costura arriba-abajo %.1f (adentro: media %.1f, peor %.1f), izq-der %.1f (adentro: media %.1f, peor %.1f)" % (
        100 * cub, 100 * fuerte.mean(), 100 * (suave & ~fuerte).mean(), v_borde, v_dentro, v_max, h_borde, h_dentro, h_max))
    # hoja de revisión: 3×3 repetida sobre agua, y otra copia girada y corrida encima, como la usará el juego
    t = np.tile(c, (3, 3, 1)).astype(np.float64)
    f = np.zeros(t.shape[:2] + (3,))
    f[:] = (18, 74, 96)
    t2 = np.roll(np.rot90(t), (23, 41), (0, 1))
    for capa_, k in ((t2, 0.45), (t, 0.8)):
        al = capa_[..., 3:4] / 255.0 * k
        f = f * (1 - al) + capa_[..., :3] * al
    Image.fromarray(f.astype(np.uint8)).resize((768, 768), Image.NEAREST).save(os.path.join(SAL, "Olas_hoja.png"))


def burbuja():
    """Burbuja.png (64×64; 16×16 cuadritos de 4 puntos, orilla vacía de 1 cuadrito): aro de 1 cuadrito, brillo en escuadra arriba a la izquierda y otro chico
    abajo a la derecha, por dentro un velo del 10 %. En grises claros: el juego la tiñe."""
    yy, xx = np.mgrid[0:16, 0:16]
    X, Y = xx + 0.5 - 8.0, yy + 0.5 - 8.0
    R = np.hypot(X, Y)
    c = np.zeros((16, 16, 4), dtype=np.uint8)
    dentro = R < 7.0
    aro = dentro & (R >= 5.95)
    c[dentro, :3] = 255
    c[dentro, 3] = 26                                               # el velo
    c[aro, :3] = 232
    c[aro & (X + Y > 3), :3] = 205                                  # el aro, un poco más gris abajo a la derecha
    c[aro & (X + Y < -6), :3] = 250
    c[aro, 3] = 255
    for (x, y) in ((4, 3), (5, 3), (6, 3), (3, 4), (3, 5), (3, 6), (4, 4)):       # brillo en escuadra
        c[y, x] = (255, 255, 255, 255)
    for (x, y) in ((11, 11), (10, 12)):                             # brillo chico
        c[y, x] = (255, 255, 255, 215)
    op = c[..., 3] > 0
    assert not op[0].any() and not op[-1].any() and not op[:, 0].any() and not op[:, -1].any(), "la burbuja invade la orilla"
    assert op.any(0).sum() == 14 and op.any(1).sum() == 14
    Image.fromarray(sangrar(c), "RGBA").resize((64, 64), Image.NEAREST).save(os.path.join(SAL, "Burbuja.png"), optimize=True)
    f = np.zeros((16, 48, 3))
    for i, fondo in enumerate(((18, 74, 96), (6, 20, 30), (120, 190, 200))):
        al = c[..., 3:4] / 255.0
        f[:, i * 16:(i + 1) * 16] = c[..., :3] * np.array((0.75, 0.95, 1.0)) * al + np.array(fondo) * (1 - al)
    Image.fromarray(f.astype(np.uint8)).resize((576, 192), Image.NEAREST).save(os.path.join(SAL, "Burbuja_hoja.png"))


# ----------------------------------------------------------------------------
# CIELO NIEVE (El Valle del Coloso Dormido): noche azul con la aurora grande naciendo detrás del coloso (azimut 270)
# ----------------------------------------------------------------------------
COLOSO_NIEVE = 270.0
BANDAS_NIEVE = [(-90, "#0D1F46"), (-30, "#102650"), (-12, "#142F5E"), (-4, "#1B4470"),
                (0, "#2C8496"), (5, "#287A92"), (9, "#226B8C"), (13, "#1D5C84"), (18, "#194E7A"), (24, "#16426F"), (31, "#133764"),
                (39, "#102D59"), (48, "#0E254E"), (58, "#0C1F45"), (69, "#0A1A3D"), (80, "#091636")]
AURORA_NIEVE = [None, (hx("#6E52CC"), 0.36), (hx("#2A8FC8"), 0.46), (hx("#1FC4AE"), 0.62), (hx("#3CEBC0"), 0.80), (hx("#9CFFD8"), 0.92)]
SIERRA_NIEVE = [  # (base, alto, frecuencias, semilla, cuerpo, sombra, nieve, nieve en sombra) de lejos a cerca: cada capa más pálida que la de adelante
    (8.5, 8.0, (5, 11, 23), 1.0, "#3F8AA6", "#357A9C", "#B4E6EA", "#7FC2D6"),
    (6.5, 6.5, (7, 13, 29), 2.3, "#2B6890", "#235A84", "#8FD0E0", "#5FA6C8"),
    (4.5, 5.0, (9, 17, 31), 4.1, "#1C4A78", "#173E6A", "#6DB4D2", "#4688B6"),
]


def _tri(x):
    return np.abs(((x / math.pi) % 2.0) - 1.0)


def pinta_nieve(L, sellos=True):
    rng = np.random.default_rng(85)
    a = L.az * G
    da0 = (L.az - COLOSO_NIEVE + 180.0) % 360.0 - 180.0
    # el horizonte se aclara a turquesa frío, un poco más del lado del coloso
    L.rgb[:] = bandas(L, L.el - 3.0 * np.exp(-(da0 / 70.0) ** 2) * (L.el > 0), BANDAS_NIEVE)

    # --- franja de estrellas: un círculo máximo inclinado, apenas más claro ---
    ea, eb = direccion(20 * G, 0), direccion(110 * G, 58 * G)
    nv = np.cross(ea, eb); nv /= np.linalg.norm(nv)
    eb2 = np.cross(nv, ea)
    delta = np.arcsin(np.clip(L.D @ nv, -1, 1)) / G
    largo = np.arctan2(L.D @ eb2, L.D @ ea)
    dl = np.abs(delta + 2.2 * np.sin(3 * largo + 0.4) + 1.0 * np.sin(7 * largo + 2.0)) + (L.bayer - 0.5) * 2.2
    an = 7.5 + 2.5 * np.sin(2 * largo + 1.0)
    L.rgb[(dl < an) & (L.el > 0)] += np.array([4, 8, 20.0])
    L.rgb[(dl < 0.4 * an) & (L.el > 0)] += np.array([8, 12, 26.0])

    if sellos:
        def cerca(v):
            d = abs(math.asin(max(-1, min(1, float(v @ nv))))) / G
            return 0.14 + 0.86 * math.exp(-(d / 9.0) ** 2)
        uno, dos = np.array([[1.0]]), np.ones((2, 2))
        tres = np.array([[.45, 1, .45], [1, 1, 1], [.45, 1, .45]])      # cuadro de 3 con las esquinas apagadas (ni cruz ni rombo de cuatro puntas)
        raya = np.array([[.5, 1, 1, .5]])
        estrellas(L, rng, 1300, uno, [(120, 160, 215, 0.5), (150, 190, 230, 0.65), (110, 190, 200, 0.5), (170, 170, 228, 0.5)], cerca, el_min=14.0)
        estrellas(L, rng, 420, uno, [(210, 230, 250, 0.9), (190, 245, 240, 0.9)], cerca, el_min=14.0)
        estrellas(L, rng, 120, dos, [(214, 232, 252, 0.95), (188, 240, 236, 0.9)], cerca, el_min=16.0)
        estrellas(L, rng, 30, tres, [(232, 244, 255, 1.0), (200, 255, 246, 1.0)], el_min=20.0)
        estrellas(L, rng, 12, raya, [(232, 244, 255, 0.9)], el_min=24.0)

    # --- la aurora: cortinas con la orilla de abajo viva, rayitos hacia arriba y puntas violetas ---
    nivel = np.zeros(len(L.D), dtype=np.int64)
    velos = [  # (centro, medio ancho, altura de la orilla en el centro, cuánto sube hacia los lados, alto, semilla, fuerza)
        (270.0, 84.0, 18.5, 18.0, 23.0, 1, 1.30),      # la grande: nace detrás del coloso y sube a los dos lados
        (246.0, 112.0, 39.0, 5.0, 18.0, 2, 0.92, 0.11), # la segunda, más arriba: un listón que cruza en diagonal     # la segunda, más arriba y más abierta
        (300.0, 72.0, 56.0, 4.0, 12.0, 3, 0.60, -0.10),# la tercera, alta y tenue, inclinada al otro lado       # la tercera, alta y tenue
        (90.0, 66.0, 30.0, 3.0, 15.0, 4, 0.66, 0.07),       # velos que envuelven el resto del cielo
        (5.0, 52.0, 37.0, 3.0, 13.0, 5, 0.58, -0.06),
        (172.0, 50.0, 38.0, 3.0, 13.0, 6, 0.56, 0.05),
    ]
    for (c0, mitad, e0, sube, alto, sem, fuerza, *cae) in velos:
        da = (L.az - c0 + 180.0) % 360.0 - 180.0
        x = da * G
        borde = e0 + (cae[0] * da if cae else 0.0) + sube * (np.abs(da) / mitad) ** 1.35 + 2.4 * np.sin(6.0 * x + sem) + 1.2 * np.sin(13.0 * x + 2.3 * sem) + 2.6 * np.sin(2.0 * x + 0.7 * sem)
        env = np.clip(1 - (np.abs(da) / mitad) ** 4, 0, 1)
        rayo = azar_az(L.az, 0.72, sem)
        rayo2 = azar_az(L.az, 3.6, sem + 9)
        pliegue = 0.74 + 0.26 * np.sin(9.0 * x + 1.3 * sem)             # la tela: tramos que dan la cara y tramos de canto
        hh = L.el - borde
        alt = alto * (0.5 + 0.5 * rayo2) * (0.62 + 0.38 * rayo)
        v = np.where(hh >= 0, np.exp(-np.maximum(hh, 0) / alt * 2.3), np.where(hh > -0.55, 0.42, 0.0))
        inten = fuerza * env * (0.70 + 0.30 * rayo) * v * (0.78 + 0.22 * rayo2) * pliegue * np.clip((76.0 - L.el) / 14.0, 0, 1)
        inten = inten + (L.bayer - 0.5) * 0.06
        n = np.zeros(len(L.D), dtype=np.int64)
        for k, u in enumerate((0.07, 0.13, 0.24, 0.40, 0.62)):
            n[inten > u] = k + 1
        nivel = np.maximum(nivel, n)
    nivel[L.el < 0] = 0
    for k in range(1, 6):
        col, alfa = AURORA_NIEVE[k]
        m = nivel == k
        L.rgb[m] = L.rgb[m] * (1 - alfa) + col * alfa

    # --- pocas nubes, delgadas y altas, con la panza teñida por la aurora ---
    for (c0, e0, mitad, grueso, sem) in ((28.0, 48.0, 30.0, 1.0, 1.0), (140.0, 22.0, 26.0, 0.9, 2.0), (212.0, 50.0, 22.0, 0.8, 3.0)):
        da = (L.az - c0 + 180.0) % 360.0 - 180.0
        x = da * G
        centro = e0 + 1.3 * np.sin(4.0 * x + sem) + 0.25 * da * 0.2
        g = grueso * np.clip(1 - (da / mitad) ** 2, 0, 1) * (0.55 + 0.45 * np.sin(11.0 * x + sem) ** 2)
        d = L.el - centro
        nube = (np.abs(d) < g) & (g > 0.25)
        L.rgb[nube] = hx("#1F4674")
        L.rgb[nube & (d < -g * 0.35)] = hx("#27808E")

    # --- la cordillera lejana: tres capas de picos nevados, cada una más pálida ---
    for (base, alto, fr, sem, cuerpo, sombra, nieve, nieve_s) in SIERRA_NIEVE:
        def cresta(aa, fino=0.15):
            return base + alto * (0.55 * _tri(aa * fr[0] + sem) + 0.30 * _tri(aa * fr[1] + 2.1 * sem) + fino * _tri(aa * fr[2] + 0.7 * sem))
        h = cresta(a)
        sube = cresta(a + 0.004, 0.0) > cresta(a, 0.0)                                     # de qué lado cae la ladera: el que sube queda alumbrado
        m = L.el < h
        L.rgb[m] = np.where(sube[m][:, None], hx(cuerpo), hx(sombra))
        orilla = base + alto * 0.42 + 1.3 * _tri(a * 61 + sem)            # hasta dónde baja la nieve, en picos
        nv_ = m & (L.el > orilla)
        L.rgb[nv_] = np.where(sube[nv_][:, None], hx(nieve), hx(nieve_s))
    piso = L.el < 1.5
    L.rgb[piso] = bandas(L, np.minimum(L.el, -4.5), BANDAS_NIEVE)[piso]


def _monigote_nieve(cubo, az, cab, medio=15.0, alto=18.0):
    """Como se verá en el juego: el piso de nieve, los riscos y el bloque de hielo con el coloso adentro."""
    img = vista(cubo, az, cab)
    f, r = direccion(az * G, cab * G), derecha(az * G)
    u = np.cross(r, f)
    u = -u if u[1] < 0 else u
    t = math.tan(35 * G)
    X, Y = np.meshgrid((np.arange(1280) + 0.5 - 640) / 360 * t, -(np.arange(720) + 0.5 - 360) / 360 * t)
    d = f[None, None] + X[..., None] * r + Y[..., None] * u
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    e = np.arcsin(d[..., 1]) / G
    z = (np.arctan2(d[..., 2], d[..., 0]) / G - COLOSO_NIEVE + 180.0) % 360.0 - 180.0
    risco = e < 6.0 + 4.0 * azar_az(z + 180.0, 7.0, 3) * (np.abs(z) > medio * 0.8)
    img[risco] = (44, 70, 128)
    img[risco & (e > 5.2 + 4.0 * azar_az(z + 180.0, 7.0, 3) * (np.abs(z) > medio * 0.8))] = (214, 230, 248)
    k = alto / 18.0
    bloque = (np.abs(z) < medio * (1 - 0.25 * np.clip(e / alto, 0, 1))) & (e < alto - np.abs(z) * 0.25 * k) & (e > -1)
    img[bloque] = (74, 146, 214)
    coloso = (np.abs(z) < 5.5 * k) & (e < 13 * k) & (e > 0) | (np.hypot(z, (e - 14.2 * k)) < 2.6 * k)
    img[bloque & coloso] = (40, 78, 150)
    img[(np.abs(np.abs(z) - 1.0 * k) < 0.45 * k) & (np.abs(e - 14.5 * k) < 0.3 * k)] = (255, 200, 90)
    img[e < -1.0] = (176, 194, 226)
    return img


def nieve():
    L = Lienzo(CARAS[:5], N)
    pinta_nieve(L, True)
    Ld = Lienzo(["Dn"], 64)
    pinta_nieve(Ld, False)
    cubo = guardar_cielo("Nieve", L, Ld)
    informe_costuras("Nieve", cubo)
    a = COLOSO_NIEVE
    vistas("Nieve", cubo, (a, 12), (a, 35), extra=[((180, 16), None), ((0, 16), None), ((90, 16), None), ((a, 62), None)])
    Image.fromarray(_monigote_nieve(cubo, a, 10)).save(os.path.join(SAL, "CieloNieve_vista7.png"))                 # desde la llegada
    Image.fromarray(_monigote_nieve(cubo, a, 26, 34.0, 45.0)).save(os.path.join(SAL, "CieloNieve_vista8.png"))    # ya cerca del coloso



def agua():
    olas(); burbuja()


if __name__ == "__main__":
    que = sys.argv[1:] or ["todo"]
    todo = "todo" in que
    if todo or "ruinas" in que:
        ruinas()
    if todo or "selva" in que:
        selva()
    if todo or "guerra" in que:
        guerra()
    if todo or "sangre" in que:
        sangre()
    if todo or "alba" in que:
        alba()
    if todo or "fundicion" in que:
        fundicion()
    if todo or "nido" in que:
        nido()
    if todo or "abismo" in que:
        abismo()
    if todo or "cima" in que:
        cima()
    if todo or "nieve" in que:
        nieve()
    if todo or "atrio" in que:
        atrio()
    if todo or "eclipse" in que:
        eclipse_cielo()
    if todo or "astros" in que:
        astros()
    if "llama" in que:
        llama()
        chispas()
    if todo or "particulas" in que:
        particulas()
    if "agua" in que or "olas" in que:
        olas()
    if "agua" in que or "burbuja" in que:
        burbuja()
