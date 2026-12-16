"""Dibujo de gráficos para prendas, en milímetros y listos para imprimir o bordar.

Se dibuja en una máscara de alta resolución (una por tinta): `poner` agrega, `quitar` recorta
(con margen, para separar una pieza de otra). Al final `exportar` traza la máscara a curvas
Bézier (vector.py) y escribe un SVG a tamaño real con una capa por tinta, un PNG a 300 dpi con
fondo transparente y, con `exportar.js`, un PDF vectorial y vistas previas.

Coordenadas: milímetros, origen al centro del lienzo, x a la derecha, y hacia abajo.
Todas las formas son listas de polígonos (arreglos N×2); un trazo se guarda como muchos
cuadriláteros pequeños, así nunca se cruza consigo mismo aunque la curva sea cerrada.

También: `achurado` (sombreado de grabado: líneas que siguen la forma y engruesan con la sombra),
`texto_a_mascara` (letras de una fuente TTF en el lienzo), `pdf_tintas` (PDF con tintas directas
para serigrafía) y `vectorizar_png` (PNG de colores planos → SVG por capas).
"""
import json
import math
import os
import re
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import vector

AQUI = os.path.dirname(os.path.abspath(__file__))
DPI = 300
VINO = '#6f1523'
CONTORNO = '#140b0d'


# ---------------------------------------------------------------- lienzo

def _lista(formas):
    """Aplana formas anidadas a una lista de polígonos."""
    out = []
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return [formas]
    for f in formas:
        out += _lista(f) if not (isinstance(f, np.ndarray) and f.ndim == 2) else [f]
    return out


class Lienzo:
    """Máscara de una tinta. `px_mm` = resolución final; se dibuja `sobre` veces más fino."""

    def __init__(self, ancho, alto, px_mm=12, sobre=3):
        self.ancho, self.alto, self.px_mm, self.sobre = ancho, alto, px_mm, sobre
        self.k = px_mm * sobre
        self.img = Image.new('L', (round(ancho * self.k), round(alto * self.k)), 0)
        self.d = ImageDraw.Draw(self.img)

    def _px(self, p):
        p = (np.asarray(p, float) + (self.ancho / 2, self.alto / 2)) * self.k
        return [tuple(v) for v in p]

    def _pinta(self, formas, v, margen=0.0):
        for p in _lista(formas):
            if len(p) < 2:
                continue
            q = self._px(p)
            if len(q) >= 3:
                self.d.polygon(q, fill=v)
            if margen > 0:
                self._discos(q, margen * self.k, v)

    def _discos(self, q, r, v):
        """Discos de radio r (px) a lo largo del borde cerrado q: engrosar exacto, sin ondas."""
        p = np.asarray(q + [q[0]], float)
        paso = max(0.75, r / 6)
        for a, b in zip(p[:-1], p[1:]):
            n = max(1, int(np.linalg.norm(b - a) / paso))
            for t in np.arange(n) / n:
                x, y = a + (b - a) * t
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=v)

    def poner(self, *formas, margen=0.0):
        """Agrega tinta (engrosada `margen` mm si se pide)."""
        self._pinta(formas, 255, margen)

    def quitar(self, *formas, margen=0.0):
        """Recorta la tinta bajo las formas, más `margen` mm alrededor (para separar piezas)."""
        self._pinta(formas, 0, margen)

    def linea(self, pts, ancho, v=255):
        """Línea de grosor constante `ancho` mm con puntas redondas."""
        q = self._px(pts)
        self.d.line(q, fill=v, width=max(1, round(ancho * self.k)), joint='curve')
        r = ancho * self.k / 2
        for x, y in (q[0], q[-1]):
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=v)

    def circulo(self, c, r, v=255):
        x, y = self._px([c])[0]
        r *= self.k
        self.d.ellipse((x - r, y - r, x + r, y + r), fill=v)

    def mascara(self):
        """Máscara final (0..1) a `px_mm`, con bordes suavizados."""
        im = self.img.reduce(self.sobre) if self.sobre > 1 else self.img
        return np.asarray(im, np.float32) / 255.0

    def copia(self):
        c = Lienzo.__new__(Lienzo)
        c.__dict__.update(self.__dict__)
        c.img = self.img.copy()
        c.d = ImageDraw.Draw(c.img)
        return c

    def tinta_px(self):
        """Fracción del lienzo con tinta (para revisar que no quedó vacío)."""
        return float(np.asarray(self.img.reduce(4), np.float32).mean() / 255)


# ---------------------------------------------------------------- curvas

def bez(p0, p1, p2, p3, n=48):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = (np.asarray(v, float) for v in (p0, p1, p2, p3))
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


def bez2(p0, p1, p2, n=32):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2 = (np.asarray(v, float) for v in (p0, p1, p2))
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2


def suave(pts, n=24, cerrada=False):
    """Curva Catmull-Rom (centrípeta) que pasa por todos los puntos."""
    p = np.asarray(pts, float)
    if cerrada:
        p = np.vstack([p[-1], p, p[0], p[1]])
    else:
        p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]

        def tj(ti, a, b):
            return ti + max(np.linalg.norm(b - a), 1e-6) ** 0.5
        t0 = 0.0
        t1 = tj(t0, p0, p1); t2 = tj(t1, p1, p2); t3 = tj(t2, p2, p3)
        t = np.linspace(t1, t2, n, endpoint=False)[:, None]
        a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
        a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
        a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
        b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
        b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
        out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    out.append(p[-2][None] if not cerrada else p[1][None])
    return np.vstack(out)


def largo(c):
    return float(np.linalg.norm(np.diff(c, axis=0), axis=1).sum())


def remuestrear(c, paso=0.4):
    """Puntos a distancia constante `paso` mm a lo largo de la curva."""
    c = np.asarray(c, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    n = max(2, int(math.ceil(d[-1] / paso)) + 1)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, c[:, 0]), np.interp(s, d, c[:, 1])], 1)


def tangentes(c):
    t = np.gradient(c, axis=0)
    return t / (np.linalg.norm(t, axis=1, keepdims=True) + 1e-12)


def normales(c):
    t = tangentes(c)
    return np.stack([-t[:, 1], t[:, 0]], 1)


def en(c, s):
    """Punto, tangente y normal a la fracción `s` (0..1) del largo de la curva."""
    c = np.asarray(c, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    x = s * d[-1]
    i = int(np.clip(np.searchsorted(d, x) - 1, 0, len(c) - 2))
    f = (x - d[i]) / max(d[i + 1] - d[i], 1e-12)
    p = c[i] * (1 - f) + c[i + 1] * f
    t = c[i + 1] - c[i]
    t = t / (np.linalg.norm(t) + 1e-12)
    return p, t, np.array([-t[1], t[0]])


# ---------------------------------------------------------------- perfiles y ruido

def ruido(n, rng, periodo=10, octavas=3):
    """Ruido suave en [-1, 1] aprox. `periodo` en muestras para la octava más grande."""
    out = np.zeros(n)
    amp, tot = 1.0, 0.0
    x = np.arange(n)
    for _ in range(octavas):
        m = max(2, int(n / max(periodo, 1)) + 2)
        v = rng.uniform(-1, 1, m)
        xs = np.linspace(0, n - 1, m)
        out += amp * np.interp(x, xs, v)
        tot += amp
        amp *= 0.5
        periodo = max(1, periodo / 2.3)
    return out / tot


def ahusado(s, punta_a=0.15, punta_b=0.15, curva=0.6):
    """Perfil 0..1 que se afila en los dos extremos (fracciones del largo). punta_x = 0: extremo romo."""
    s = np.asarray(s, float)
    w = np.ones_like(s)
    if punta_a > 0:
        m = s < punta_a
        w[m] = (s[m] / punta_a) ** curva
    if punta_b > 0:
        m = s > 1 - punta_b
        w[m] = np.minimum(w[m], ((1 - s[m]) / punta_b) ** curva)
    return w


# ---------------------------------------------------------------- trazos

def trazo(c, ancho, paso=0.35):
    """Trazo de ancho variable a lo largo de la curva `c`.

    `ancho` puede ser un número, un arreglo (uno por punto tras remuestrear) o una función de
    s (0..1). Devuelve cuadriláteros consecutivos (sin cruces aunque la curva sea muy cerrada)."""
    c = remuestrear(c, paso)
    n = len(c)
    s = np.linspace(0, 1, n)
    if callable(ancho):
        w = np.asarray(ancho(s), float)
    elif np.ndim(ancho) == 0:
        w = np.full(n, float(ancho))
    else:
        w = np.interp(s, np.linspace(0, 1, len(ancho)), np.asarray(ancho, float))
    nr = normales(c)
    izq = c + nr * (w[:, None] / 2)
    der = c - nr * (w[:, None] / 2)
    quads = []
    for i in range(n - 1):
        if w[i] <= 1e-4 and w[i + 1] <= 1e-4:
            continue
        quads.append(np.array([izq[i], izq[i + 1], der[i + 1], der[i]]))
    return quads


def espina(base, direccion, largo_mm, ancho_base, curva=0.0, punta=0.0, afilado=1.25):
    """Espina: trazo que va de `ancho_base` a 0 desde `base` en `direccion`.
    `curva` dobla la espina (fracción del largo, + a la izquierda de la dirección)."""
    base = np.asarray(base, float)
    d = np.asarray(direccion, float)
    d = d / (np.linalg.norm(d) + 1e-12)
    n = np.array([-d[1], d[0]])
    tip = base + d * largo_mm
    ctrl = base + d * largo_mm * 0.5 + n * curva * largo_mm
    c = bez2(base, ctrl, tip, 24)
    return trazo(c, lambda s: ancho_base * (1 - s) ** afilado + punta, paso=max(0.12, largo_mm / 80))


def rotar_vec(v, grados):
    a = math.radians(grados)
    ca, sa = math.cos(a), math.sin(a)
    return np.array([v[0] * ca - v[1] * sa, v[0] * sa + v[1] * ca])


def espinoso(c, ancho, rng, cada=9.0, largo_esp=(0.7, 1.7), angulo=(18, 42), lados=(1, -1),
             aspereza=0.10, puntas=(0.18, 0.18), sin_espinas=(0.0, 0.0), adelante=0.8,
             ancho_esp=0.34, curva_esp=0.12, pelos=0.9, largo_pelo=(0.15, 0.45), paso=0.3,
             afilado=1.25):
    """Trazo áspero con púas, en el estilo de las letras Reliq.

    c: línea central; ancho: grosor máximo (mm) o función de s (0..1).
    Púas grandes: una cada `cada` mm, de largo `largo_esp` × grosor local, a `angulo` grados del
    trazo, delgadas (`ancho_esp` × grosor) y muy filosas. `adelante`: fracción que apunta en el
    sentido del trazo. `lados`: 1 = izquierda del sentido, -1 = derecha.
    Pelos: púas chiquitas (`pelos` por mm de borde) que dan el borde áspero de pluma seca.
    `puntas`: fracción del largo que se afila en cada extremo (0 = extremo romo).
    Devuelve (formas, perfil): perfil(s) da el grosor en s."""
    c = remuestrear(c, paso)
    n = len(c)
    s = np.linspace(0, 1, n)
    base = np.asarray(ancho(s), float) if callable(ancho) else np.full(n, float(ancho))
    L = largo(c)
    r = ruido(n, rng, periodo=max(4, 3.0 / paso), octavas=3)
    w = base * ahusado(s, puntas[0], puntas[1], afilado * 0.7) * (1 + aspereza * r)
    # muescas: mordidas pequeñas y agudas
    for i in np.nonzero(rng.uniform(0, 1, n) < (paso / 12.0))[0]:
        k = int(rng.integers(2, 5))
        a, b = max(0, i - k), min(n, i + k + 1)
        x = np.abs(np.arange(a, b) - i) / k
        w[a:b] *= 1 - aspereza * 1.8 * (1 - np.clip(x, 0, 1))
    formas = trazo(c, w, paso)
    wmax = max(float(base.max()), 1e-6)

    def pua(sp, factor_largo, factor_ancho, ang_rango, curva):
        p, t, nr = en(c, sp)
        wi = float(np.interp(sp, s, w))
        if wi < 0.25:
            return []
        lado = lados[int(rng.integers(0, len(lados)))]
        sentido = 1 if rng.uniform() < adelante else -1
        d = rotar_vec(t * sentido, rng.uniform(*ang_rango) * lado * sentido)
        b = p + nr * lado * wi * 0.42
        lg = rng.uniform(*factor_largo) * wi
        return espina(b, d, lg, max(0.3, wi * factor_ancho * rng.uniform(0.75, 1.1)),
                      curva=rng.uniform(-curva, curva) - 0.06 * lado * sentido)

    # pelos: púas chiquitas y abundantes
    for sp in rng.uniform(0.03, 0.97, int(L * pelos)):
        formas += pua(sp, largo_pelo, 0.22, (25, 70), 0.05)
    # púas grandes
    nesp = int(L / cada)
    if nesp > 0:
        pos = np.linspace(sin_espinas[0] + 0.05, 1 - sin_espinas[1] - 0.05, nesp)
        pos += rng.uniform(-0.4, 0.4, nesp) * (pos[1] - pos[0] if nesp > 1 else 0)
        for sp in np.clip(pos, 0.02, 0.98):
            formas += pua(sp, largo_esp, ancho_esp, angulo, curva_esp)
    return formas, (lambda q: np.interp(q, s, w))


def punta_partida(p, d, largo_mm, ancho_mm, n=3, abre=26.0, rng=None):
    """Extremo que se abre en `n` agujas (como tridente de espinas) desde el punto p hacia d."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    formas = []
    angs = np.linspace(-abre, abre, n) if n > 1 else [0.0]
    for i, a in enumerate(angs):
        f = 1.0 if abs(a) < 1e-6 else 0.72
        j = rng.uniform(0.9, 1.08) if rng is not None else 1.0
        formas += espina(p, rotar_vec(d, a), largo_mm * f * j, ancho_mm * (1 if abs(a) < 1e-6 else 0.7),
                         curva=0.10 * np.sign(a))
    return formas


def goteos(c, perfil, rng, cada=6.0, largo_g=(3, 10), ancho_g=0.7, abajo=(0, 1), tramo=(0.1, 0.9)):
    """Goteos finos que cuelgan del trazo (como las líneas verticales de las letras Reliq)."""
    c = remuestrear(c, 0.4)
    formas = []
    for sp in np.sort(rng.uniform(tramo[0], tramo[1], int(largo(c) / cada))):
        p, t, nr = en(c, sp)
        lado = 1 if np.dot(nr, abajo) > 0 else -1
        b = p + nr * lado * perfil(sp) * 0.3
        formas += espina(b, abajo, rng.uniform(*largo_g), ancho_g * rng.uniform(0.7, 1.2), curva=0.0)
    return formas


# ---------------------------------------------------------------- figuras

def poligono_reg(c, r, n, giro=0.0):
    a = np.radians(giro) + np.arange(n) * 2 * np.pi / n
    return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a)], 1)


def elipse(c, rx, ry, n=180, giro=0.0):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    p = np.stack([rx * np.cos(a), ry * np.sin(a)], 1)
    return rotar(p, giro) + c


def corazon(c, ancho, n=400, punta=1.0):
    """Corazón clásico, centrado en c, `ancho` mm de lado a lado."""
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    x = 16 * np.sin(t) ** 3
    y = -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t))
    y = np.where(y > 0, y * punta, y)
    p = np.stack([x, y], 1)
    p -= (p.max(0) + p.min(0)) / 2
    p *= ancho / (p[:, 0].max() - p[:, 0].min())
    return p + c


def rayos(c, r0, r1, n, ancho_base, giro=0.0, alterno=0.6, salto=(), rng=None, ondulados=False):
    """Resplandor: n rayos rectos y afilados; uno de cada dos mide `alterno` del largo.
    `salto`: ángulos (grados) cerca de los que no se dibuja rayo (para dejar libre una zona)."""
    formas = []
    for i in range(n):
        a = giro + i * 360.0 / n
        if any(abs(((a - s + 180) % 360) - 180) < 360.0 / n * 0.6 for s in salto):
            continue
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        lr = (r1 - r0) * (1 if i % 2 == 0 else alterno)
        if rng is not None:
            lr *= rng.uniform(0.92, 1.06)
        b = np.asarray(c, float) + d * r0
        if ondulados and i % 2 == 1:
            nrm = np.array([-d[1], d[0]])
            q = np.linspace(0, 1, 60)[:, None]
            cl = b + d * lr * q + nrm * np.sin(q * np.pi * 3) * ancho_base * 0.5
            formas += trazo(cl, lambda s: ancho_base * 0.8 * (1 - s) ** 1.1)
        else:
            formas += espina(b, d, lr, ancho_base * (1 if i % 2 == 0 else 0.75))
    return formas


def llama(base, altura, ancho_b, inclinacion=0.0, ondas=1.2, rng=None, fase=0.0):
    """Lengua de fuego: trazo en S que se afila hacia arriba."""
    base = np.asarray(base, float)
    q = np.linspace(0, 1, 80)
    x = np.sin(q * np.pi * ondas + fase) * ancho_b * 0.45 * q + inclinacion * altura * q ** 1.6
    y = -altura * q
    cl = base + np.stack([x, y], 1)
    return trazo(cl, lambda s: ancho_b * (1 - s) ** 1.15 * (0.75 + 0.25 * np.sin(s * np.pi)))


# ---------------------------------------------------------------- achurado (sombreado de grabado)

def _bilineal(a, x, y):
    """Valor de la rejilla `a` en (x, y) continuos (columna, fila), interpolado."""
    h, w = a.shape
    x = np.clip(x, 0, w - 1.0001)
    y = np.clip(y, 0, h - 1.0001)
    j, i = x.astype(int), y.astype(int)
    fx, fy = x - j, y - i
    return ((a[i, j] * (1 - fx) + a[i, j + 1] * fx) * (1 - fy)
            + (a[i + 1, j] * (1 - fx) + a[i + 1, j + 1] * fx) * fy)


def _encoger(m, n):
    """Máscara booleana encogida n píxeles (octágono: cruz y cuadrado alternados; nunca menos de n)."""
    m = m.copy()
    m[0], m[-1], m[:, 0], m[:, -1] = False, False, False, False
    for i in range(n):
        e = m.copy()
        e[1:] &= m[:-1]; e[:-1] &= m[1:]
        e[:, 1:] &= m[:, :-1]; e[:, :-1] &= m[:, 1:]
        if i % 2:
            e[1:, 1:] &= m[:-1, :-1]; e[:-1, :-1] &= m[1:, 1:]
            e[1:, :-1] &= m[:-1, 1:]; e[:-1, 1:] &= m[1:, :-1]
        m = e
    return m


def _crecer(m, n):
    """Máscara booleana engrosada n píxeles (octágono, como `_encoger`)."""
    m = m.copy()
    for i in range(n):
        e = m.copy()
        e[1:] |= m[:-1]; e[:-1] |= m[1:]
        e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
        if i % 2:
            e[1:, 1:] |= m[:-1, :-1]; e[:-1, :-1] |= m[1:, 1:]
            e[1:, :-1] |= m[:-1, 1:]; e[:-1, 1:] |= m[1:, :-1]
        m = e
    return m


def _rampa(a, pendiente, g, mm=1.5):
    """Rejilla `a` que no sube más de `pendiente` por mm desde un valor bajo vecino (hasta `mm`):
    un tope que cae de golpe (costura entre dos sistemas de líneas) cae en rampa y la línea se afila."""
    h, w = a.shape
    d1, d2 = pendiente / g, pendiente * math.sqrt(2) / g
    for _ in range(int(math.ceil(mm * g))):
        p = np.pad(a, 1, mode='edge')
        b = a.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx or dy:
                    np.minimum(b, p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] + (d2 if dx and dy else d1), out=b)
        a = b
    return a


def _caja(a, n, veces=2):
    """Promedio de la rejilla `a` en un cuadrado de n celdas de radio, `veces` pasadas (≈ gaussiano)."""
    a = np.asarray(a, float)
    for _ in range(veces):
        for eje in (0, 1):
            p = np.pad(a, [(n + 1, n) if e == eje else (0, 0) for e in (0, 1)], mode='edge')
            c = np.cumsum(p, axis=eje)
            m = a.shape[eje]
            a = (np.take(c, np.arange(2 * n + 1, 2 * n + 1 + m), axis=eje)
                 - np.take(c, np.arange(m), axis=eje)) / (2 * n + 1)
    return a


def _minimo(a, n):
    """Mínimo de la rejilla `a` en un cuadrado de n celdas de radio (por filas y luego columnas)."""
    for eje in (0, 1):
        a = np.moveaxis(a, eje, 0)
        b = a.copy()
        for d in range(1, min(n, len(a) - 1) + 1):
            np.minimum(b[d:], a[:-d], out=b[d:])
            np.minimum(b[:-d], a[d:], out=b[:-d])
        a = np.moveaxis(b, 0, eje)
    return a


def _semilla_cercana(sx, sy, h, w):
    """Para cada celda de una rejilla h × w, el índice del punto (sx, sy, en celdas) más cercano.
    Inundación por saltos (jump flooding), toda en numpy."""
    idx = np.full((h, w), -1, np.int64)
    ix, iy = np.rint(sx).astype(int), np.rint(sy).astype(int)
    ok = (ix >= 0) & (ix < w) & (iy >= 0) & (iy < h)
    idx[iy[ok], ix[ok]] = np.nonzero(ok)[0]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    sx, sy = sx.astype(np.float32), sy.astype(np.float32)
    mejor = np.full((h, w), np.inf, np.float32)
    m = idx >= 0
    mejor[m] = (xx[m] - sx[idx[m]]) ** 2 + (yy[m] - sy[idx[m]]) ** 2
    s = 1 << int(math.ceil(math.log2(max(h, w, 2))))
    saltos = []
    while s > 1:
        s //= 2
        saltos.append(s)
    for s in saltos + [2, 1]:
        for dy in (-s, 0, s):
            for dx in (-s, 0, s):
                if (dx == 0 and dy == 0) or abs(dy) >= h or abs(dx) >= w:
                    continue
                c = np.full((h, w), -1, np.int64)
                c[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)] = \
                    idx[max(0, dy):h - max(0, -dy), max(0, dx):w - max(0, -dx)]
                pos = np.flatnonzero(c >= 0)
                ci = c.ravel()[pos]
                d = (xx.ravel()[pos] - sx[ci]) ** 2 + (yy.ravel()[pos] - sy[ci]) ** 2
                mej = d < mejor.ravel()[pos]
                idx.ravel()[pos[mej]] = ci[mej]
                mejor.ravel()[pos[mej]] = d[mej]
    return idx


def _guias_campo(guias, X, Y, forma_g, g, extension):
    """Campos (φ, η) en mm de una guía sobre la rejilla X, Y: las líneas van por las curvas de nivel
    de φ (φ crece de una línea a la siguiente); η corre a lo largo de ellas (para el juego cruzado)."""
    if callable(guias):
        guias = ('campo', guias)
    if isinstance(guias, (int, float, np.integer, np.floating)):
        a = math.radians(float(guias))
        d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
        return X * n[0] + Y * n[1], X * d[0] + Y * d[1]
    if isinstance(guias, np.ndarray) and guias.ndim == 2:
        guias = ('curvas', [guias])
    if isinstance(guias, (list, tuple)) and len(guias) and not isinstance(guias[0], str):
        guias = ('curvas', list(guias))
    tipo = guias[0]
    if tipo == 'anillos':
        c = np.asarray(guias[1], float)
        achatado = float(guias[2]) if len(guias) > 2 else 1.0
        giro = math.radians(float(guias[3])) if len(guias) > 3 else 0.0
        dx, dy = X - c[0], Y - c[1]
        u = dx * math.cos(giro) + dy * math.sin(giro)
        v = (-dx * math.sin(giro) + dy * math.cos(giro)) / achatado
        r = np.hypot(u, v)
        return r, r * np.arctan2(v, u)
    if tipo == 'eje':
        p0, p1 = np.asarray(guias[1], float), np.asarray(guias[2], float)
        k = float(guias[3]) if len(guias) > 3 else 0.25
        e = (p1 - p0) / max(np.linalg.norm(p1 - p0), 1e-9)
        T = (X - p0[0]) * e[0] + (Y - p0[1]) * e[1]           # a lo largo del eje, del pie a la boca
        U = (X - p0[0]) * -e[1] + (Y - p0[1]) * e[0]          # a lo ancho
        # medio ancho de la forma a cada altura del eje, suavizado: la curva de cada anillo
        tb = np.floor(T * g).astype(int)
        t0 = int(tb.min())
        R = np.zeros(int(tb.max()) - t0 + 1)
        np.maximum.at(R, tb[forma_g] - t0, np.abs(U[forma_g]))
        n = max(1, int(round(0.8 * g)))
        R = np.convolve(np.pad(R, n, mode='edge'), np.ones(2 * n + 1) / (2 * n + 1), mode='valid')
        Rc = np.maximum(R[tb - t0], 1e-6)
        v = np.clip(np.abs(U) / Rc, 0, 1)
        return T + k * Rc * np.sqrt(1 - v * v), U
    if tipo == 'campo':
        r = guias[1](X, Y)
        if isinstance(r, tuple):
            return np.asarray(r[0], float), np.asarray(r[1], float)
        r = np.asarray(r, float)
        # sin η: el cruce se inclina respecto de la dirección media de las líneas
        gy, gx = np.gradient(r)
        a = math.atan2(float(gy[forma_g].mean()), float(gx[forma_g].mean())) if forma_g.any() else 0.0
        return r, -X * math.sin(a) + Y * math.cos(a)
    if tipo == 'curvas':
        x0, y0 = X[0, 0] - 0.5 / g, Y[0, 0] - 0.5 / g
        h, w = X.shape
        sx, sy, ss, sig, ant = [], [], [], [], []
        n0 = 0
        for c in guias[1]:
            c = np.asarray(c, float)
            cerrada = len(c) > 2 and np.linalg.norm(c[0] - c[-1]) < 1e-6
            if not cerrada:   # se alarga en recta: las líneas siguen más allá de los extremos
                t0 = c[0] - c[min(3, len(c) - 1)]
                t1 = c[-1] - c[max(-4, -len(c))]
                t0 /= max(np.linalg.norm(t0), 1e-9)
                t1 /= max(np.linalg.norm(t1), 1e-9)
                c = np.vstack([c[0] + t0 * extension, c, c[-1] + t1 * extension])
            dd = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
            q = np.arange(0, dd[-1], 0.5 / g)
            sx.append((np.interp(q, dd, c[:, 0]) - x0) * g - 0.5)
            sy.append((np.interp(q, dd, c[:, 1]) - y0) * g - 0.5)
            ss.append(q - (0 if cerrada else extension))
            n = len(q)
            nx, pv = np.arange(n0 + 1, n0 + n + 1), np.arange(n0 - 1, n0 + n - 1)
            nx[-1], pv[0] = (n0, n0 + n - 1) if cerrada else (n0 + n - 1, n0)   # vecinas en su curva
            sig.append(nx)
            ant.append(pv)
            n0 += n
        sx, sy, ss = np.concatenate(sx), np.concatenate(sy), np.concatenate(ss)
        sig, ant = np.concatenate(sig), np.concatenate(ant)
        idx = _semilla_cercana(sx, sy, h, w)
        # afinado: punto más cercano en los dos tramos vecinos de esa semilla (φ y η continuos)
        yy, xx = np.mgrid[0:h, 0:w].astype(float)
        mejor_d = np.full((h, w), np.inf)
        mejor_s = np.zeros((h, w))
        for a_, b_ in ((ant[idx], idx), (idx, sig[idx])):
            ax, ay, vx, vy = sx[a_], sy[a_], sx[b_] - sx[a_], sy[b_] - sy[a_]
            l2 = vx * vx + vy * vy
            t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / np.maximum(l2, 1e-12), 0, 1)
            d = np.hypot(xx - ax - t * vx, yy - ay - t * vy)
            m = d < mejor_d
            mejor_d[m] = d[m]
            mejor_s[m] = (ss[a_] + t * np.sqrt(l2) / g)[m]
        return mejor_d / g, mejor_s
    raise ValueError('achurado: guía no reconocida: %r' % (guias,))


def _rellenar_trazo(d, Q, w, k):
    """Dibuja (255) un trazo de ancho variable: puntos Q (px), anchos w (mm), k px/mm. En trozos
    cortos (sin cruces consigo mismo); en los quiebres, un disco redondea la unión."""
    n = len(Q)
    if n < 2:
        return
    t = np.gradient(Q, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-12
    nr = np.stack([-t[:, 1], t[:, 0]], 1) * (w[:, None] * k / 2)
    L, R = (Q + nr).tolist(), (Q - nr).tolist()
    sg = np.diff(Q, axis=0)
    ang = np.arctan2(sg[:, 1], sg[:, 0])
    giro = np.abs((np.diff(ang) + np.pi) % (2 * np.pi) - np.pi)
    quiebres = set((np.nonzero(giro > 0.45)[0] + 1).tolist())
    a, acum = 0, 0.0
    for i in range(1, n):
        if i < n - 1:
            acum += giro[i - 1]
        if not (i == n - 1 or i in quiebres or i - a >= 40 or acum > 1.6):
            continue
        d.polygon([tuple(p) for p in L[a:i + 1] + R[a:i + 1][::-1]], fill=255)
        if i in quiebres and w[i] > 0:
            r = w[i] * k / 2
            x, y = Q[i]
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        a, acum = i, 0.0


def _tono_en(tono, x, y):
    """Tono (0..1) en los puntos x, y (mm): función de arreglos, función de números o constante."""
    if not callable(tono):
        return np.full(len(x), float(tono))
    try:
        t = np.asarray(tono(x, y), float)
    except (TypeError, ValueError):
        t = np.asarray(np.vectorize(lambda a, b: float(tono(a, b)))(x, y), float)
    return np.broadcast_to(t, x.shape).astype(float)


def achurado(lienzo, forma, guias, tono, paso_mm=1.6, ancho_max=None, ancho_min=0.6, cruzado=None,
             punta=True, desde=0.2, hasta=0.7, punta_mm=3.0, alternas=0.2, margen=0.8, hueco_min=0.8,
             contorno_mm=0.9, respetar=True, unir=35.0, largo_min=1.2, fase=0.0, res=None):
    """Sombreado de grabado: líneas que se recortan del vino (como `lienzo.quitar`), siguen la forma
    y engruesan con la sombra. Al exportar, el contorno oscuro llena cada corte (más angosto que
    2 × contorno_mm): la línea se imprime oscura.

    Ideas de draw-beautiful (github.com/bumicodes/draw-beautiful, (c) 2026 bumicodes, MIT),
    pasadas a milímetros de tela: el ancho de la línea es el tono; las líneas siguen la forma
    (anillos en lo torneado, a lo largo en una hoja); el ancho se limita contra el hueco con la
    línea vecina, así una sombra nunca se cierra en mancha; la línea se afila en punta donde gana la
    luz; el segundo juego cruza a otro ángulo y con otro paso (sin rejilla, cuerda ni moaré).

    Una llamada por parte (copa, nudo, pie…), de atrás hacia delante, antes de pintar lo que va
    delante de ella. El cruce va de preferencia en la misma llamada (`cruzado`); una segunda llamada
    con respetar=True toma las líneas de la primera como orillas (ver `unir`): las cruza donde las
    corta a `unir` grados o más y se detiene antes donde corren casi paralelas.
    forma: polígono(s) en mm que limitan la zona sombreada (se unen). Las líneas quedan a `margen`
        mm o más de su orilla y, con respetar=True, de toda orilla de la tinta que ya hay en el
        lienzo (silueta, ventanas, cortes, otro achurado), salvo donde se unen a ella (`unir`).
    unir: con respetar=True, una línea que llega a una orilla de la tinta cortándola a `unir` grados
        o más (35) en un tramo recto sigue hasta tocarla y se funde con el contorno: la sombra sale
        de una línea y no flota (ley 4). En esquinas, donde corre casi paralela a la orilla o donde
        la orilla de `forma` cae dentro de la tinta, se queda a `margen`. Solo toca con su ancho
        entero: las puntas afiladas no entran en esa franja, y un extremo libre que quedaría romo se
        afila hacia dentro. unir=0 o None: nunca toca la orilla.
    guias: hacia dónde corren las líneas.
        - un número: rectas paralelas a ese ángulo en grados (0 horizontal, 90 vertical,
          45 baja a la derecha «\\», -45 sube a la derecha «/»).
        - una curva (arreglo N×2) o una lista de curvas: líneas paralelas a ellas cada `paso_mm`
          (en una hoja de daga, sus filos: las líneas se juntan hacia la punta; alrededor de un
          corazón, su orilla cerrada repitiendo el primer punto al final; una orilla suavizada da
          líneas más tranquilas). Las curvas abiertas se alargan en recta por sus extremos.
        - ('anillos', centro[, achatado, giro]): círculos (o elipses: alto/ancho, girada `giro`°).
        - ('eje', p0, p1[, curva]): anillos de un objeto torneado (cáliz, vela, mango) con eje de
          p0 (pie) a p1 (boca): cruzan el eje y se curvan como el frente de un aro visto desde
          arriba; curva = alto/ancho de esa elipse (0.25; negativa: visto desde abajo). La curva de
          cada anillo sale del medio ancho de la forma a esa altura.
        - ('campo', f) o f: f(X, Y) → φ (o (φ, η)) en mm; las líneas van por las curvas de nivel de φ.
          En un volumen redondo (esfera, corazón) da líneas que rodean el bulto: paralelos
          alrededor de un eje, o φ = x·dx + y·dy - c·z(x, y) sobre un relieve z (contorno cruzado).
    tono: f(x, y) → 0..1 (arreglos de numpy en mm; 0 = luz plena, 1 = sombra más honda) o un número.
        Las líneas nacen con `ancho_min` donde el tono pasa `desde` y llegan a su ancho máximo en
        `hasta`. alternas: una de cada cuatro líneas nace en `desde`, otra en desde + alternas/2 y
        las demás en desde + alternas: la orilla de la luz se degrada en vez de cortarse en seco.
    paso_mm: distancia entre líneas (1.4 o más: ancho_min + hueco_min; con menos no hay línea que
        quepa). Ancho máximo = min(ancho_max, paso - hueco_min, 2 × contorno_mm - 0.2);
        ancho_max=None = 0.75 × contorno_mm (ley 1: el contorno manda).
        Queda siempre `hueco_min` de vino entre líneas y el corte nunca se abre en ranura de tela.
        Donde las líneas se juntan (orilla de un torneado, centro de unos anillos) se afilan y
        sigue una de cada dos (o de cada cuatro). Donde una línea dobla en seco (vuelta en U en la
        punta de una cresta, unión en V de dos caras) se corta y cada lado se afila hacia la esquina.
    ancho_min: línea más delgada (0.6 mm: imprime 0.5). Un tramo que no llega a este ancho no se
        dibuja, salvo como punta afilada de una línea más gruesa (punta=True: punta_mm de largo como
        mucho, más corta si el tono cae rápido). largo_min: tramos más cortos se quitan (motas).
    cruzado: segundo juego, solo en la sombra honda. Un número (el tono donde empieza, p. ej. 0.6)
        o dict(desde=0.6, hasta=0.95, angulo=45, factor=1.25, guias=None, fase=0): cruza a las
        primeras con `angulo` grados (30-60) y un paso de `factor` × paso_mm (15-30 % más ancho);
        con `guias` sigue otras guías en vez de inclinar las primeras. Cumple hueco_min por su
        lado (los rombos de vino miden hueco_min o más en los dos sentidos), se apaga donde
        cruzaría a las primeras a menos de 30° (entra suave hasta 40°: si no, cuerda y cuñas de
        vino) y sus tramos miden tres pasos o más.
    fase: corre las líneas una fracción del paso. res: celdas por mm de la rejilla de cálculo.
    Devuelve {'lineas': tramos dibujados, 'largo_mm': largo total}."""
    from PIL import ImageChops
    nada = {'lineas': 0, 'largo_mm': 0.0}
    polys = [np.asarray(p, float) for p in _lista([forma]) if len(p) >= 3]
    if not polys:
        return nada
    k, s, kc = lienzo.k, lienzo.sobre, lienzo.px_mm
    W2, H2 = lienzo.ancho / 2, lienzo.alto / 2
    pts = np.vstack(polys)
    # caja de trabajo en píxeles del lienzo (múltiplos de `sobre`), con 2 mm de holgura
    X0 = max(0, int(math.floor((pts[:, 0].min() - 2 + W2) * kc)) * s)
    Y0 = max(0, int(math.floor((pts[:, 1].min() - 2 + H2) * kc)) * s)
    X1 = min(lienzo.img.width // s * s, int(math.ceil((pts[:, 0].max() + 2 + W2) * kc)) * s)
    Y1 = min(lienzo.img.height // s * s, int(math.ceil((pts[:, 1].max() + 2 + H2) * kc)) * s)
    if X1 - X0 < 4 * s or Y1 - Y0 < 4 * s:
        return nada
    bx0, by0 = X0 / k - W2, Y0 / k - H2            # mm de la esquina de la caja
    bw, bh = (X1 - X0) / k, (Y1 - Y0) / k
    wc, hc = (X1 - X0) // s, (Y1 - Y0) // s

    def mascara_forma(escala, w, h):
        im = Image.new('L', (w, h), 0)
        dr = ImageDraw.Draw(im)
        for p in polys:
            dr.polygon([tuple(v) for v in ((p - (bx0, by0)) * escala)], fill=255)
        return np.asarray(im) > 127

    # zona: donde puede haber línea (dentro de la forma y de la tinta, a `margen` o más de toda orilla)
    forma_c = mascara_forma(kc, wc, hc)
    tinta_c = np.asarray(lienzo.img.reduce(s, box=(X0, Y0, X1, Y1))) >= 128
    zona = forma_c & tinta_c if respetar else forma_c
    mpx = int(math.ceil(margen * kc)) + 1
    zona = _encoger(zona, mpx)
    # banda: lo que queda a menos de `margen` de una orilla de la tinta (y los cortes y la tela pegados
    # a ella). Una línea entra ahí solo si cruza esa orilla a `unir`° o más: llega a la orilla y se une
    # al contorno o a la línea (así nace del lado de la sombra, como en un grabado)
    banda = None
    ext = int(math.ceil((margen + 0.4) * kc))
    if unir and respetar:
        # la tinta a menos de `margen` de su orilla, y lo que no es tinta (cortes, tela) junto a ella
        # hasta `margen` + 0.4 mm fuera de la forma: ahí la línea sigue sin cortar nada y llega
        # entera a la orilla (sin astilla de vino entre su final y el contorno)
        banda = ((forma_c & tinta_c & ~zona & _crecer(~tinta_c, mpx + 1))
                 | (_crecer(forma_c, ext) & ~tinta_c & _crecer(tinta_c, int(math.ceil(contorno_mm * kc)) + 1)))
        if not banda.any():
            banda = None
    if not zona.any() and banda is None:
        return nada

    # rejilla de cálculo de los campos (g celdas por mm)
    g = float(res or min(max(4.0, 6.0 / paso_mm), math.sqrt(3.0e6 / (bw * bh))))
    gw, gh = max(2, int(math.ceil(bw * g))), max(2, int(math.ceil(bh * g)))
    X, Y = np.meshgrid(bx0 + (np.arange(gw) + 0.5) / g, by0 + (np.arange(gh) + 0.5) / g)
    forma_g = mascara_forma(g, gw, gh)
    phi, eta = _guias_campo(guias, X, Y, forma_g, g, extension=bw + bh)
    # las líneas se buscan en la forma (y, si se unen a la orilla, un poco más allá de ella)
    forma_l = forma_g if banda is None else _crecer(forma_g, int(math.ceil((margen + 0.4) * g)))
    if banda is not None:
        tg = tinta_c[np.clip(((Y - by0) * kc).astype(int), 0, hc - 1),
                     np.clip(((X - bx0) * kc).astype(int), 0, wc - 1)].astype(float)
        gyT, gxT = np.gradient(tg)
        nb = max(1, int(math.ceil((margen + 0.4) * g / 2)))
        Jxx, Jyy, Jxy = _caja(gxT * gxT, nb), _caja(gyT * gyT, nb), _caja(gxT * gyT, nb)
        a_n = 0.5 * np.arctan2(2 * Jxy, Jxx - Jyy)
        nx_o, ny_o = np.cos(a_n), np.sin(a_n)      # normal de la orilla más cercana
        # en una esquina de la orilla no hay una sola dirección: ahí la línea no se une
        recta_o = np.hypot(Jxx - Jyy, 2 * Jxy) > 0.5 * (Jxx + Jyy + 1e-12)
        bi, bj = np.nonzero(banda)
        bgi = np.clip(((bi + 0.5) / kc * g).astype(int), 0, gh - 1)
        bgj = np.clip(((bj + 0.5) / kc * g).astype(int), 0, gw - 1)
        b_tinta = tinta_c[bi, bj]

    if ancho_max is None:
        ancho_max = 0.75 * contorno_mm
    # capas: (campo de líneas F, paso, ancho máximo, desde, hasta, largo mínimo, alternas)
    capas = [(phi / paso_mm + fase, paso_mm, min(ancho_max, paso_mm - hueco_min, 2 * contorno_mm - 0.2),
              desde, hasta, largo_min, alternas)]
    if cruzado is not None:
        cz = dict(cruzado) if isinstance(cruzado, dict) else {'desde': float(cruzado)}
        ang = math.radians(cz.get('angulo', 45.0))
        paso2 = paso_mm * cz.get('factor', 1.25)
        if cz.get('guias') is not None:
            phi2 = _guias_campo(cz['guias'], X, Y, forma_g, g, extension=bw + bh)[0]
        else:
            phi2 = phi * math.cos(ang) + eta * math.sin(ang)
        capas.append((phi2 / paso2 + cz.get('fase', 0.0), paso2,
                      min(ancho_max, paso2 - hueco_min, 2 * contorno_mm - 0.2),
                      cz.get('desde', 0.6), cz.get('hasta', 0.95), max(largo_min, 3 * paso2), 0.0))

    hojas = []                                      # (dibujo de cada capa, dónde puede ir)
    h_mm = 0.2                                      # paso de muestreo a lo largo de cada línea
    n_lineas, total = 0, 0.0
    primero = None
    for capa, (F, paso, wtope, t_desde, t_hasta, lmin, alt) in enumerate(capas):
        if wtope < ancho_min - 1e-6:
            continue
        gyF, gxF = np.gradient(F, 1.0 / g)
        gm = np.maximum(np.hypot(gxF, gyF), 1e-9)
        sep = 1.0 / gm                              # distancia real entre líneas vecinas (mm)
        if primero is None:
            primero = (gxF / gm, gyF / gm)
        else:   # el cruce solo donde corta a las primeras a 30° o más (si no, cuerda y cuñas de vino)
            seno = np.abs(primero[0] * gyF / gm - primero[1] * gxF / gm)
            sep = sep * np.clip((seno - 0.5) / (0.64 - 0.5), 0, 1)
        # dónde puede ir esta capa: la zona, y la banda donde cruza la orilla a `unir`° o más
        deja = zona.copy()
        if banda is not None:
            cos_l = np.abs(gxF / gm * nx_o + gyF / gm * ny_o)   # 0: la línea cruza la orilla de frente
            ok = ~b_tinta | ((cos_l[bgi, bgj] <= math.cos(math.radians(unir))) & recta_o[bgi, bgj])
            deja[bi[ok], bj[ok]] = True
        hoja = Image.new('L', (X1 - X0, Y1 - Y0), 0)
        dib = ImageDraw.Draw(hoja)
        hojas.append((hoja, deja))
        sep = _rampa(sep, 0.5, g)                   # sin finales romos en costuras
        # lo más junto que quedan a una línea sus vecinas: decide parejo cuál sigue y cuál se va
        sep = _minimo(sep, int(math.ceil((wtope + hueco_min) * g)))
        onda = np.abs(np.mod(F, 2.0) - 1.0)         # cruza 0.5 en cada línea (F = n + 0.5)
        onda[~forma_l] = 0.0
        # cada línea, como lazo cerrado de la onda, remuestreada cada h_mm
        lp = []
        for c in vector.contornos(onda, 0.5, area_min=0.0):
            c = np.vstack([c, c[:1]])
            dd = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
            if dd[-1] / g < lmin:
                continue
            q = np.linspace(0, dd[-1], max(4, int(dd[-1] / (h_mm * g))), endpoint=False)
            lp.append(np.stack([np.interp(q, dd, c[:, 0]), np.interp(q, dd, c[:, 1])], 1))
        if not lp:
            continue
        P = np.vstack(lp)
        cx, cy = P[:, 0], P[:, 1]                   # en celdas de la rejilla
        mx, my = bx0 + (cx + 0.5) / g, by0 + (cy + 0.5) / g
        pi_t = np.clip(((my - by0) * kc).astype(int), 0, hc - 1)
        pj_t = np.clip(((mx - bx0) * kc).astype(int), 0, wc - 1)
        tinta_t = tinta_c[pi_t, pj_t]
        # el centro de la línea a medio ancho o más del borde de donde puede ir: si no, el recorte
        # se comería un lado y quedaría una línea más delgada de lo que se imprime
        deja_d = _encoger(deja, int(math.ceil(0.5 * wtope * kc)))
        zona_t = (zona & deja_d)[pi_t, pj_t]
        # solo lo que de veras es línea (F = n + 0.5): no los tramos del lazo que van por la orilla de
        # la forma ni por un salto del campo
        en_linea = np.abs(np.mod(_bilineal(F, cx, cy), 1.0) - 0.5) < 0.15
        dentro_t = deja_d[pi_t, pj_t] & en_linea
        # donde las líneas se juntan sigue una de cada dos (o de cada cuatro, ocho)
        num = np.floor(_bilineal(F, cx, cy)).astype(np.int64)     # número de cada línea
        sep_t = _bilineal(sep, cx, cy)
        junta = wtope + hueco_min - 0.02            # más juntas que esto, una de cada dos se va
        mult = np.ones(len(P))
        for m in (2, 4, 8):
            mult = np.where((sep_t * mult < junta) & (num % m == 0), m, mult)
        se = sep_t * mult                           # distancia a la vecina que sigue
        # la que se queda (más ancha) y la que se va (solo punta) dejan hueco_min entre las dos
        apretada = se < junta
        tope_t = np.where(apretada, 2 * se - 2 * hueco_min - np.minimum(wtope, 2 * se - hueco_min),
                          np.minimum(wtope, se - hueco_min))
        umbral_t = t_desde + alt * np.array([0.0, 1.0, 0.5, 1.0])[num % 4]
        tono_t = np.zeros(len(P))
        if dentro_t.any():
            tono_t[dentro_t] = _tono_en(tono, mx[dentro_t], my[dentro_t])
        permitido = np.ones(len(P), bool)
        if capa > 0:   # el cruce solo en manchas de sombra de tres pasos de ancho o más (sin rayas sueltas)
            mc = np.zeros(forma_g.shape, bool)
            mc[forma_g] = _tono_en(tono, X[forma_g], Y[forma_g]) >= t_desde
            r = max(1, int(round(1.5 * paso * g)))
            mc = _crecer(_encoger(mc, r), r)
            permitido = mc[np.clip(np.rint(cy).astype(int), 0, gh - 1), np.clip(np.rint(cx).astype(int), 0, gw - 1)]
        bordes = np.concatenate([[0], np.cumsum([len(v) for v in lp])])
        for a, b in zip(bordes[:-1], bordes[1:]):
            dentro = dentro_t[a:b]
            if not dentro.any():
                continue
            t, tope, td = tono_t[a:b].copy(), tope_t[a:b], umbral_t[a:b]
            fuera = dentro & ~tinta_t[a:b]
            if fuera.any() and tinta_t[a:b].any():
                # fuera de la tinta (al cruzar una orilla) la línea sigue con el tono de la tinta más
                # cercana a lo largo de ella (el lazo es cerrado: se busca en las dos vueltas)
                N = b - a
                malo = np.concatenate([~tinta_t[a:b]] * 2)
                pos = np.arange(2 * N)
                prev = np.maximum.accumulate(np.where(malo, -1, pos))[N:]
                nxt = np.minimum.accumulate(np.where(malo, 2 * N, pos)[::-1])[::-1][:N]
                d_p = np.arange(N) + N - prev
                d_n = nxt - np.arange(N)
                cerca_v = np.where(d_p <= d_n, prev, nxt) % N
                t[fuera] = t[cerca_v[fuera]]
            cuerpo = dentro & (t >= td) & (tope >= ancho_min - 0.02) & permitido[a:b]
            if not cuerpo.any():
                continue
            n = b - a
            Pm = np.stack([mx[a:b], my[a:b]], 1)
            if cuerpo.all() and abs(vector.area(Pm)) < (3 * paso) ** 2:
                continue                            # anillito del centro: fuera
            # esquinas: donde la línea dobla en seco dentro de la zona (vuelta en la punta de una
            # cresta, unión en V de dos caras) se corta y cada lado se afila hacia la esquina
            sg = np.roll(Pm, -1, axis=0) - Pm
            rumbo = np.arctan2(sg[:, 1], sg[:, 0])
            giro = (rumbo - np.roll(rumbo, 1) + np.pi) % (2 * np.pi) - np.pi
            giro = np.convolve(np.concatenate([giro[-3:], giro, giro[:3]]), np.ones(7), 'valid')
            # (una vuelta que pasa por lo que no es línea es el lazo dando la vuelta por la orilla)
            linea_v = np.convolve(np.concatenate([dentro[-3:], dentro, dentro[:3]]).astype(float),
                                  np.ones(7), 'valid') > 6.5
            esq = np.nonzero((np.abs(giro) > 1.0) & dentro & (linea_v | tinta_t[a:b]))[0]
            libre = ~cuerpo
            libre[esq] = True
            cerrado = not libre.any()               # anillo entero con cuerpo
            # el lazo empieza en una esquina o a la mitad del hueco sin cuerpo más largo: así las
            # puntas de los dos lados caben y ningún tramo da la vuelta por el final
            r0 = 0
            if len(esq):
                r0 = int(esq[0])
            elif not cerrado:
                b0 = int(np.argmax(cuerpo))
                e = np.diff(np.concatenate([[0], np.roll(libre, -b0).astype(np.int8), [0]]))
                ini, fin = np.nonzero(e == 1)[0], np.nonzero(e == -1)[0]
                j = int(np.argmax(fin - ini))
                r0 = (b0 + (ini[j] + fin[j]) // 2) % n
            orden = np.roll(np.arange(n), -r0)
            Pm, t, tope, td = Pm[orden], t[orden], tope[orden], td[orden]
            dentro, cuerpo = dentro[orden], cuerpo[orden]
            en_tinta = tinta_t[a:b][orden]
            en_zona = zona_t[a:b][orden]
            sl = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Pm, axis=0), axis=1))])
            if len(esq):   # distancia (a lo largo del lazo) a la esquina más cercana
                largo = sl[-1] + float(np.linalg.norm(Pm[0] - Pm[-1]))
                s_esq = sl[(esq - r0) % n]
                s_esq = np.sort(np.concatenate([s_esq - largo, s_esq, s_esq + largo]))
                j = np.clip(np.searchsorted(s_esq, sl), 1, len(s_esq) - 1)
                d_esq = np.minimum(sl - s_esq[j - 1], s_esq[j] - sl)
            if not cerrado:
                # un cuerpo que casi no pisa la tinta (la línea apenas roza la orilla) no cuenta
                e = np.diff(np.concatenate([[0], cuerpo.astype(np.int8), [0]]))
                for i0, i1 in zip(np.nonzero(e == 1)[0], np.nonzero(e == -1)[0]):
                    if (cuerpo[i0:i1] & en_tinta[i0:i1]).sum() * h_mm < lmin:
                        cuerpo[i0:i1] = False
            u = np.clip((t - td) / np.maximum(t_hasta - td, 1e-6), 0, 1)
            w = np.where(cuerpo, np.minimum(tope, ancho_min + (wtope - ancho_min) * u), 0.0)
            if punta and not cerrado:
                # puntas: desde el final del cuerpo hacia la luz, sin salir de la zona
                idx = np.arange(n)
                hito = cuerpo | ~dentro
                ant = np.maximum.accumulate(np.where(hito, idx, -1))
                sig = np.minimum.accumulate(np.where(hito, idx, n)[::-1])[::-1]
                d_ant = np.where((ant >= 0) & cuerpo[np.maximum(ant, 0)], sl - sl[np.maximum(ant, 0)], np.inf)
                d_sig = np.where((sig < n) & cuerpo[np.minimum(sig, n - 1)], sl[np.minimum(sig, n - 1)] - sl, np.inf)
                # la punta se afila sola; si el tope (la vecina) la aprieta antes, ahí termina: sin
                # pelos de menos de lo que se imprime
                cola = (td - t) / np.maximum(td, 1e-6)
                p_ant = ancho_min * np.clip(1 - np.maximum(d_ant / punta_mm, cola), 0, 1) ** 0.8
                p_sig = ancho_min * np.clip(1 - np.maximum(d_sig / punta_mm, cola), 0, 1) ** 0.8
                tope0 = np.maximum(tope, 0) + 1e-9
                corta_a = dentro & ~cuerpo & (p_ant > tope0)
                corta_s = dentro & ~cuerpo & (p_sig > tope0)
                d_ant = np.where(np.maximum.accumulate(np.where(corta_a, idx, -1)) > ant, np.inf, d_ant)
                d_sig = np.where(np.minimum.accumulate(np.where(corta_s, idx, n)[::-1])[::-1] < sig,
                                 np.inf, d_sig)
                wp = np.where(d_ant <= d_sig, p_ant, p_sig)
                dp = np.minimum(d_ant, d_sig)
                # (las puntas no entran en la banda de la orilla: solo el cuerpo se une a ella)
                w = np.where(dentro & ~cuerpo & np.isfinite(dp) & en_zona, wp, w)
                # entre dos cuerpos: si el hueco es corto se llena con el ancho mínimo; si las dos
                # puntas se juntan en una cintura que no se imprime, se cortan con hueco_min de vino
                entre = np.isfinite(d_ant) & np.isfinite(d_sig) & dentro & ~cuerpo
                e = np.diff(np.concatenate([[0], entre.astype(np.int8), [0]]))
                for i0, i1 in zip(np.nonzero(e == 1)[0], np.nonzero(e == -1)[0]):
                    gap = float(d_ant[i0] + d_sig[i0])
                    if gap < 2 * hueco_min:
                        w[i0:i1] = np.maximum(w[i0:i1], np.minimum(ancho_min, np.maximum(tope[i0:i1], 0)))
                    elif w[i0:i1].min() < 0.8 * ancho_min:
                        m = 0.5 * gap
                        w[i0:i1] *= np.clip((np.abs(d_ant[i0:i1] - m) - 0.5 * hueco_min)
                                            / max(m - 0.5 * hueco_min, 1e-6), 0, 1) ** 0.8
            if len(esq):
                w = w * np.clip(d_esq / (0.5 * punta_mm), 0, 1) ** 0.8
            if cerrado:
                tramos = [(0, n)]
            else:
                e = np.diff(np.concatenate([[0], (w > 0.02).astype(np.int8), [0]]))
                tramos = list(zip(np.nonzero(e == 1)[0], np.nonzero(e == -1)[0]))
                if len(tramos) > 1 and tramos[0][0] == 0 and tramos[-1][1] == n:
                    tramos[0] = (tramos.pop()[0] - n, tramos[0][1])   # da la vuelta: un solo tramo
            for i0, i1 in tramos:
                tr = np.arange(i0, i1 + (2 if cerrado else 0)) % n
                if punta and not cerrado and len(tr) > 2:
                    # un final romo dentro de la tinta (la línea se apaga por falta de sitio o llega
                    # a una orilla de lado) se afila hacia dentro; un final fuera de la tinta es una
                    # línea que se unió a una orilla: queda así
                    st = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Pm[tr], axis=0), axis=1))])
                    lt = min(0.5 * punta_mm, 0.4 * st[-1])
                    wt = w[tr].copy()
                    # romo: a 0.6 mm del final todavía tiene casi el ancho mínimo (una punta de luz
                    # ya va en menos de la mitad)
                    if en_tinta[tr[0]] and np.interp(0.6, st, wt) > 0.5 * ancho_min:
                        wt *= np.clip(st / lt, 0, 1) ** 0.8
                    if en_tinta[tr[-1]] and np.interp(st[-1] - 0.6, st, wt) > 0.5 * ancho_min:
                        wt *= np.clip((st[-1] - st) / lt, 0, 1) ** 0.8
                    w[tr] = wt
                cu = cuerpo[tr] & (w[tr] >= 0.5 * ancho_min)   # cuerpo que se ve
                if cu.sum() * h_mm < lmin or w[tr].max() < 0.95 * ancho_min:
                    continue                        # mota, o línea que no llega al ancho mínimo
                _rellenar_trazo(dib, (Pm[tr] - (bx0, by0)) * k, w[tr], k)
                n_lineas += 1
                total += float(np.linalg.norm(np.diff(Pm[tr], axis=0), axis=1).sum())
    # solo donde la capa puede ir (zona o franja de unión, en píxeles del lienzo); luego se recorta
    for hoja, deja in hojas:
        recorte = Image.fromarray(deja.astype(np.uint8) * 255).resize(hoja.size, Image.BILINEAR)
        hoja = ImageChops.multiply(hoja, recorte.point(lambda v: 255 if v >= 128 else 0))
        lienzo.img.paste(0, (X0, Y0), hoja)
    return {'lineas': n_lineas, 'largo_mm': round(total, 1)}


# ---------------------------------------------------------------- texto

def texto_a_mascara(lienzo, texto, fuente_ttf, alto_mm, centro=(0, 0), v=255, giro=0.0,
                    alineado='centro', interlineado=1.4, rasgos=None):
    """Escribe `texto` con una fuente TTF/OTF en el lienzo: v=255 pone tinta, v=0 la recorta.

    alto_mm: alto de las mayúsculas (la «H» de la fuente). centro (mm): a lo ancho, el centro de
    la tinta de cada línea (o su orilla, con alineado 'izquierda'/'derecha'); a lo alto, la mitad
    de las mayúsculas (las colas de g, p, y cuelgan). Varias líneas con '\\n', a `interlineado`
    × alto. giro en grados, como `rotar` (positivo = horario). rasgos: rasgos OpenType de raqm,
    p. ej. ['-liga'] o ['ss01']. Usa raqm si Pillow lo trae (kerning, ligaduras, acentos).
    Al exportar, la letra queda en curvas como el resto (no hace falta la fuente en Illustrator);
    antes de usar una fuente en productos, revisa que su licencia lo permita.
    Devuelve la caja de la tinta (x0, y0, x1, y1) en mm, o None si no hay tinta."""
    from PIL import ImageFont, features
    motor = ImageFont.Layout.RAQM if features.check('raqm') else ImageFont.Layout.BASIC
    alto_h = -ImageFont.truetype(fuente_ttf, 1000, layout_engine=motor).getbbox('H', anchor='ls')[1]
    k = lienzo.k
    cap = alto_mm * k
    fuente = ImageFont.truetype(fuente_ttf, cap * 1000 / (alto_h or 700), layout_engine=motor)
    lineas = texto.split('\n')
    piezas = []   # (imagen de la tinta de cada línea, x, y de su esquina en px desde el centro)
    for i, ln in enumerate(lineas):
        # getbbox da la tinta a lo alto, pero a lo ancho da el avance (con márgenes de la letra):
        # se dibuja la línea con holgura y se mide su tinta real
        x0, y0, x1, y1 = fuente.getbbox(ln, anchor='ls', features=rasgos)
        m = int(cap * 0.3) + 4
        im = Image.new('L', (int(x1 - x0) + 2 * m, int(y1 - y0) + 2 * m), 0)
        ImageDraw.Draw(im).text((m - x0, m - y0), ln, fill=255, font=fuente, anchor='ls', features=rasgos)
        b = im.getbbox()
        if b is None:
            continue
        w = b[2] - b[0]
        by = cap / 2 + (i - (len(lineas) - 1) / 2) * interlineado * cap      # línea base
        bx = {'centro': -w / 2, 'izquierda': 0, 'derecha': -w}[alineado]
        piezas.append((im.crop(b), round(bx), round(by + b[1] - m + y0)))
    if not piezas:
        return None
    rx0 = min(x for _, x, _ in piezas) - 2
    ry0 = min(y for _, _, y in piezas) - 2
    rx1 = max(x + im.width for im, x, _ in piezas) + 2
    ry1 = max(y + im.height for im, _, y in piezas) + 2
    tmp = Image.new('L', (rx1 - rx0, ry1 - ry0), 0)
    for im, x, y in piezas:
        tmp.paste(im, (x - rx0, y - ry0), im)
    ox, oy = rx0, ry0
    if giro:
        a = math.radians(giro)
        ca, sa = math.cos(a), math.sin(a)
        esq = np.array([[rx0, ry0], [rx1, ry0], [rx1, ry1], [rx0, ry1]], float) @ [[ca, sa], [-sa, ca]]
        ox, oy = np.floor(esq.min(0)).astype(int)
        ex, ey = np.ceil(esq.max(0)).astype(int)
        # píxel (X, Y) de la salida = punto q = (X + ox, Y + oy) girado; se lee en tmp en Mᵀq - r0
        tmp = tmp.transform((ex - ox, ey - oy), Image.AFFINE,
                            (ca, sa, ca * ox + sa * oy - rx0, -sa, ca, -sa * ox + ca * oy - ry0),
                            resample=Image.BICUBIC)
    px, py = lienzo._px([centro])[0]
    X, Y = round(px + ox), round(py + oy)
    lienzo.img.paste(v, (X, Y), mask=tmp)
    b = tmp.getbbox()
    if b is None:
        return None
    return ((X + b[0]) / k - lienzo.ancho / 2, (Y + b[1]) / k - lienzo.alto / 2,
            (X + b[2]) / k - lienzo.ancho / 2, (Y + b[3]) / k - lienzo.alto / 2)


# ---------------------------------------------------------------- transformaciones

def rotar(formas, grados, centro=(0, 0)):
    a = math.radians(grados)
    m = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
    ce = np.asarray(centro, float)
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return (formas - ce) @ m.T + ce
    return [rotar(f, grados, centro) for f in formas]


def mover(formas, dx, dy):
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return formas + (dx, dy)
    return [mover(f, dx, dy) for f in formas]


def escalar(formas, sx, sy=None, centro=(0, 0)):
    sy = sx if sy is None else sy
    ce = np.asarray(centro, float)
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return (formas - ce) * (sx, sy) + ce
    return [escalar(f, sx, sy, centro) for f in formas]


def espejo(formas, x0=0.0):
    """Copia reflejada respecto a la vertical x = x0."""
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        f = formas.copy()
        f[:, 0] = 2 * x0 - f[:, 0]
        return f[::-1]
    return [espejo(f, x0) for f in formas]


def simetrico(formas, x0=0.0):
    return list(formas) + espejo(formas, x0)


# ---------------------------------------------------------------- exportar

def _dilatar(lienzo, conts, r_mm):
    """Lienzo nuevo = tinta engrosada r_mm (contorno exterior)."""
    g = lienzo.copia()
    k = lienzo.k
    s = lienzo.sobre
    r = r_mm * k
    for c in conts:
        g._discos([tuple(v) for v in (c + 0.5) * s], r, 255)
    return g


def _svg_capas(ruta, capas, caja, titulo, nota='', recortar=False):
    """SVG a tamaño real con un grupo <g id> por tinta, de abajo arriba: capas = [(id, color, d)].
    caja = (x, y, ancho, alto) en mm; recortar=True recorta el dibujo a la caja."""
    f = lambda v: ('%.3f' % v).rstrip('0').rstrip('.')
    X0, Y0, VW, VH = caja
    svg = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<svg xmlns="http://www.w3.org/2000/svg" width="%smm" height="%smm" viewBox="%s %s %s %s">'
           % (f(VW), f(VH), f(X0), f(Y0), f(VW), f(VH)),
           '<title>%s</title>' % titulo]
    if nota:
        svg.append('<desc>%s</desc>' % nota)
    if recortar:
        svg.append('<defs><clipPath id="recorte"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath></defs>'
                   % (f(X0), f(Y0), f(VW), f(VH)))
        svg.append('<g clip-path="url(#recorte)">')
    for cid, col, dd in capas:
        svg.append('<g id="%s"><path fill="%s" fill-rule="evenodd" d="%s"/></g>' % (cid, col, dd))
    if recortar:
        svg.append('</g>')
    svg.append('</svg>')
    with open(ruta, 'w') as fh:
        fh.write('\n'.join(svg) + '\n')
    return ruta


def exportar(tinta, carpeta, nombre, titulo='', contorno_mm=0.0, color=VINO, color_contorno=CONTORNO,
             err=0.5, nota='', recorte=None):
    """Escribe <nombre>.svg (vector, tamaño real, una capa por tinta) y <nombre>-300dpi.png.

    contorno_mm > 0 agrega una capa «contorno» (anillo oscuro alrededor, como el borde de las
    letras). recorte = (x, y, ancho, alto) en mm desde la esquina superior izquierda del lienzo:
    el archivo muestra solo esa zona (máscara de recorte en el SVG; en Illustrator queda como
    grupo con máscara). Sirve para módulos repetibles: se dibuja con margen y copias desplazadas
    y se recorta el módulo exacto. Devuelve un dict con medidas y archivos."""
    os.makedirs(carpeta, exist_ok=True)
    a = tinta.mascara()
    d, conts = vector.mascara_a_trazado(a, tinta.px_mm, err=err)
    W, H = tinta.ancho, tinta.alto
    capas = []
    dil = None
    if contorno_mm > 0:
        dil = _dilatar(tinta, conts, contorno_mm)
        d2, _ = vector.mascara_a_trazado(dil.mascara(), tinta.px_mm, err=err)
        capas.append(('contorno', color_contorno, d2 + d))   # anillo: exterior engrosado menos la tinta
    capas.append(('vino', color, d))
    X0, Y0, VW, VH = recorte if recorte else (0.0, 0.0, W, H)
    ruta_svg = _svg_capas(os.path.join(carpeta, nombre + '.svg'), capas, (X0, Y0, VW, VH),
                          titulo or nombre, nota, recortar=bool(recorte))
    # PNG a 300 dpi con alfa duro (sin píxeles semitransparentes: así lo piden DTG y DTF)
    k300 = DPI / 25.4
    tam = (round(W * k300), round(H * k300))

    def alfa(lz):
        m = np.asarray(lz.img.resize(tam, Image.BOX), np.uint8)
        return m >= 128
    rgba = np.zeros((tam[1], tam[0], 4), np.uint8)
    if dil is not None:
        m = alfa(dil)
        rgba[m] = tuple(int(color_contorno[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    m = alfa(tinta)
    rgba[m] = tuple(int(color[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    ruta_png = os.path.join(carpeta, nombre + '-300dpi.png')
    im = Image.fromarray(rgba, 'RGBA')
    if recorte:
        im = im.crop(tuple(round(v * k300) for v in (X0, Y0, X0 + VW, Y0 + VH)))
        W, H = VW, VH
    im.save(ruta_png, dpi=(DPI, DPI), optimize=True)
    return {'svg': ruta_svg, 'png': ruta_png, 'ancho_mm': W, 'alto_mm': H,
            'nodos': d.count('C'), 'contornos': len(conts)}


def pdf_y_vistas(svgs, carpeta_vistas=None, fondos=('#9b9b9b', '#141414'), ancho_px=1400):
    """PDF vectorial (mismo nombre que el SVG) y vistas previas PNG con Chromium."""
    args = {'svgs': [os.path.abspath(s) for s in svgs], 'vistas': carpeta_vistas and os.path.abspath(carpeta_vistas),
            'fondos': list(fondos), 'ancho': ancho_px}
    env = dict(os.environ)
    raiz = subprocess.run(['npm', 'root', '-g'], capture_output=True, text=True).stdout.strip()
    env['NODE_PATH'] = raiz
    r = subprocess.run(['node', os.path.join(AQUI, 'exportar.js'), json.dumps(args)], env=env,
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr[-2000:])
    return r.stdout


def hoja_repetida(svg_modulo, nx, ny, ruta_svg, titulo=''):
    """SVG con el módulo repetido nx × ny veces (cada copia con su recorte): una hoja lista para
    colocar sobre una pieza de la prenda y recortar con su forma en Illustrator."""
    import re
    s = open(svg_modulo).read()
    m = re.search(r'viewBox="([-\d.]+) ([-\d.]+) ([\d.]+) ([\d.]+)"', s)
    x0, y0, w, h = (float(v) for v in m.groups())
    cuerpo = s[s.index('<g id="contorno">') if '<g id="contorno">' in s else s.index('<g id="vino">'):]
    cuerpo = cuerpo[:cuerpo.rindex('</svg>')]
    if cuerpo.rstrip().endswith('</g>') and 'clip-path' in s:
        cuerpo = cuerpo.rstrip()[:-4]   # quita el cierre del grupo con recorte del módulo
    f = lambda v: ('%.3f' % v).rstrip('0').rstrip('.')
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<svg xmlns="http://www.w3.org/2000/svg" width="%smm" height="%smm" viewBox="0 0 %s %s">'
           % (f(w * nx), f(h * ny), f(w * nx), f(h * ny)), '<title>%s</title>' % titulo,
           '<defs><clipPath id="m"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath></defs>'
           % (f(x0), f(y0), f(w), f(h))]
    for j in range(ny):
        for i in range(nx):
            out.append('<g transform="translate(%s %s)"><g clip-path="url(#m)">%s</g></g>'
                       % (f(i * w - x0), f(j * h - y0), cuerpo.replace('id="contorno"', 'class="contorno"')
                          .replace('id="vino"', 'class="vino"')))
    out.append('</svg>')
    with open(ruta_svg, 'w') as fh:
        fh.write('\n'.join(out) + '\n')
    return ruta_svg



# ---------------------------------------------------------------- tintas directas y PNG ajenos

_NUM = r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?'
_A_MM = {'mm': 1.0, 'cm': 10.0, 'in': 25.4, 'pt': 25.4 / 72, 'pc': 25.4 / 6, 'px': 25.4 / 96, '': 25.4 / 96}


def _nums(s):
    return [float(v) for v in re.findall(_NUM, s or '')]


def _rgb(h):
    h = h.lstrip('#')
    h = ''.join(c * 2 for c in h) if len(h) == 3 else h
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def _cmyk(h):
    """CMYK (0..1) del color hex con la fórmula simple: APROXIMADO, solo para verlo en pantalla."""
    r, g, b = (v / 255 for v in _rgb(h))
    k = 1 - max(r, g, b)
    if k > 0.9999:
        return (0.0, 0.0, 0.0, 1.0)
    return tuple(round(v, 3) for v in ((1 - r - k) / (1 - k), (1 - g - k) / (1 - k), (1 - b - k) / (1 - k), k))


def _trazar_d(p, d):
    """Agrega a `p` (trazado de reportlab) el texto `d` de un SVG: M L H V C Z, absolutos o relativos."""
    x = y = x0 = y0 = 0.0
    for cmd, args in re.findall(r'([A-DF-Za-df-z])([^A-DF-Za-df-z]*)', d):
        C, rel, v = cmd.upper(), cmd.islower(), _nums(args)
        if C == 'Z':
            p.close()
            x, y = x0, y0
            continue
        n = {'M': 2, 'L': 2, 'H': 1, 'V': 1, 'C': 6}.get(C)
        if n is None:
            raise ValueError('pdf_tintas: comando de trazado «%s» no soportado (solo M L H V C Z)' % cmd)
        for i in range(0, len(v), n):
            a = v[i:i + n]
            if C == 'H':
                a = [a[0] + (x if rel else 0), y]
            elif C == 'V':
                a = [x, a[0] + (y if rel else 0)]
            elif rel:
                a = [q + (x if j % 2 == 0 else y) for j, q in enumerate(a)]
            if C == 'M' and i == 0:
                p.moveTo(*a)
                x0, y0 = a
            elif C == 'C':
                p.curveTo(*a)
            else:
                p.lineTo(*a)
            x, y = a[-2:]


def pdf_tintas(svg_path, pdf_path, tintas=None):
    """PDF vectorial a tamaño real en el que cada capa del SVG es una tinta directa (spot color).

    Lee nuestros SVG por capas (<g id="contorno">, <g id="vino">; también hojas repetidas con
    class, translate y recortes) y pinta cada trazado con relleno par-impar, en el orden del SVG
    (contorno abajo, vino encima, sin sobreimpresión). Cada capa sale como una separación con
    nombre (/Separation /Vino): el impresor saca una película por tinta sin adivinar colores, e
    Illustrator la abre como muestra de tinta directa.
    tintas: {capa: 'Nombre'} o {capa: ('Nombre', '#hex' o (c, m, y, k) en % o de 0 a 1)}. Por omisión el
    nombre es la capa con mayúscula y el color, el relleno del SVG. El CMYK alterno sale del hex
    y es APROXIMADO (solo pantalla y pruebas); el color real es la tinta del impresor (Pantone o
    muestra física). Va anotado en el asunto del PDF.
    Devuelve {'pdf', 'ancho_mm', 'alto_mm', 'tintas': {nombre: (c, m, y, k)}}."""
    import xml.etree.ElementTree as ET
    from reportlab.lib.colors import CMYKColorSep
    from reportlab.pdfgen import canvas as rl

    raiz = ET.parse(svg_path).getroot()
    tag = lambda e: e.tag.rsplit('}', 1)[-1]
    medida = lambda s: _nums(s)[0] * _A_MM[re.sub(_NUM, '', s).strip()]
    W, H = medida(raiz.get('width')), medida(raiz.get('height'))
    vb = _nums(raiz.get('viewBox')) or [0.0, 0.0, W, H]
    recortes = {e.get('id'): e for e in raiz.iter() if tag(e) == 'clipPath'}
    pt = 72 / 25.4
    c = rl.Canvas(pdf_path, pagesize=(W * pt, H * pt), invariant=1)
    c.setTitle(next((e.text for e in raiz.iter() if tag(e) == 'title' and e.text), os.path.basename(svg_path)))
    c.translate(0, H * pt)                         # de aquí en adelante, unidades y ejes del SVG
    c.scale(W * pt / vb[2], -H * pt / vb[3])
    c.translate(-vb[0], -vb[1])
    usadas = {}

    def tinta(capa, color):
        t = (tintas or {}).get(capa) or (capa.capitalize() if capa else 'Tinta ' + color.lstrip('#'))
        nombre, col = (t, color) if isinstance(t, str) else t
        cmyk = _cmyk(col) if isinstance(col, str) else tuple(float(v) for v in col)
        if max(cmyk) > 1:                          # el impresor suele dar el CMYK en %
            cmyk = tuple(v / 100 for v in cmyk)
        usadas[nombre] = (col if isinstance(col, str) else '', cmyk)
        return CMYKColorSep(*cmyk, spotName=nombre)

    def transformar(tr):
        for nombre, args in re.findall(r'(\w+)\s*\(([^)]*)\)', tr or ''):
            v = _nums(args)
            if nombre == 'translate':
                c.translate(v[0], v[1] if len(v) > 1 else 0)
            elif nombre == 'scale':
                c.scale(v[0], v[-1])
            elif nombre == 'matrix':
                c.transform(*v)
            elif nombre == 'rotate':
                cx, cy = v[1:3] if len(v) == 3 else (0, 0)
                c.translate(cx, cy)
                c.rotate(v[0])
                c.translate(-cx, -cy)
            else:
                raise ValueError('pdf_tintas: transformación «%s» no soportada' % nombre)

    def recortar(cp):
        p = c.beginPath()
        for r in cp:
            if tag(r) == 'rect':
                p.rect(*(float(r.get(a, 0)) for a in ('x', 'y', 'width', 'height')))
            elif tag(r) == 'path':
                _trazar_d(p, r.get('d', ''))
            else:
                raise ValueError('pdf_tintas: recorte con <%s> no soportado' % tag(r))
        c.clipPath(p, stroke=0, fill=0, fillMode=rl.FILL_NON_ZERO)

    def pintar(e, capa, color, regla):
        for h in e:
            t = tag(h)
            if t in ('title', 'desc', 'defs', 'metadata', 'clipPath'):
                continue
            if t not in ('g', 'path'):
                raise ValueError('pdf_tintas: elemento <%s> no soportado (solo g y path)' % t)
            col, reg = h.get('fill', color), h.get('fill-rule', regla)
            if t == 'path':
                if col != 'none':
                    c.setFillColor(tinta(capa, col))
                    p = c.beginPath()
                    _trazar_d(p, h.get('d', ''))
                    c.drawPath(p, stroke=0, fill=1,
                               fillMode=rl.FILL_EVEN_ODD if reg == 'evenodd' else rl.FILL_NON_ZERO)
                continue
            c.saveState()
            transformar(h.get('transform'))
            m = re.match(r'url\(#(.+)\)', h.get('clip-path', ''))
            if m:
                recortar(recortes[m.group(1)])
            pintar(h, h.get('id') or ''.join((h.get('class') or '').split()[:1]) or capa, col, reg)
            c.restoreState()

    pintar(raiz, '', '#000000', 'nonzero')
    c.setSubject('Tintas directas: ' + '; '.join(
        '%s (%s %s)' % (n, h + ', CMYK aprox.' if h else 'CMYK', '/'.join('%d' % round(v * 100) for v in k))
        for n, (h, k) in usadas.items()) + '. El CMYK es solo para pantalla: se imprime con la tinta directa.')
    c.setCreator('dibujo.py · pdf_tintas')
    c.showPage()
    c.save()
    return {'pdf': pdf_path, 'ancho_mm': W, 'alto_mm': H, 'tintas': {n: k for n, (h, k) in usadas.items()}}


def _desmezclar(rgba, colores):
    """Cobertura (0..1) de cada color de la paleta (el primero es el fondo) en cada píxel.

    Cada píxel se toma como mezcla de a lo más dos colores (la orilla con antialias entre dos
    zonas): se elige el par cuyo segmento en RGB pasa más cerca y se reparte según la posición.
    Así el gris de la orilla entre contorno y fondo se reparte entre esos dos y no se lee como
    vino, aunque el vino sea el color más cercano a ese gris."""
    P = np.asarray(colores, np.float32)
    K, (h, w) = len(P), rgba.shape[:2]
    cob = np.zeros((K, h, w), np.float32)
    for y0 in range(0, h, 256):                    # por franjas: imágenes grandes sin gastar memoria
        q = rgba[y0:y0 + 256].reshape(-1, 4).astype(np.float32) / 255
        x = q[:, :3] * q[:, 3:] + P[0] * (1 - q[:, 3:])     # lo transparente cuenta como fondo
        mejor = np.full(len(x), np.inf, np.float32)
        c = np.zeros((K, len(x)), np.float32)
        for i in range(K):
            for j in range(i + 1, K):
                d = P[j] - P[i]
                t = np.clip((x - P[i]) @ d / (d @ d), 0, 1)
                r = ((x - P[i] - t[:, None] * d) ** 2).sum(1)
                m = r < mejor
                mejor[m] = r[m]
                c[:, m] = 0
                c[i, m] = 1 - t[m]
                c[j, m] = t[m]
        cob[:, y0:y0 + 256] = c.reshape(K, -1, w)
    return cob


def _gris(m):
    return Image.fromarray((np.clip(m, 0, 1) * 255 + 0.5).astype(np.uint8))


def _limpiar(m, lim):
    """Mapa m (0..1) sin islas ni huecos de menos de `lim` px²."""
    quitar, tapar = Image.new('L', m.shape[::-1], 0), Image.new('L', m.shape[::-1], 0)
    dq, dt = ImageDraw.Draw(quitar), ImageDraw.Draw(tapar)
    for c in vector.contornos(m, 0.5, area_min=0):
        ar = vector.area(c)                        # > 0 isla de tinta, < 0 hueco
        if abs(ar) < lim:
            (dq if ar > 0 else dt).polygon([tuple(p) for p in c], fill=255, outline=255)
    m = m.copy()
    m[np.asarray(quitar) > 0] = 0
    m[np.asarray(tapar) > 0] = 1
    return m


def vectorizar_png(png_path, svg_path, tintas={'vino': VINO, 'contorno': CONTORNO}, dpi=None, fondo='#ffffff',
                   px_mm=12, mancha_mm2=0.1, solape_mm=0.15, suave=0.7, err=0.5, titulo='', nota=''):
    """PNG de colores planos (fondo transparente o blanco, con o sin antialias) → SVG por capas a
    tamaño real, como los de `exportar` (una capa <g id> por tinta; 'contorno' abajo, las demás
    encima en el orden de `tintas`). Para los PNG del usuario: trabaja sobre una copia.

    1. Cada píxel se reparte entre los dos colores (tintas o `fondo`) de cuya mezcla sale: el
       antialias entre contorno y fondo no se vuelve un halo de vino. El vino que aun así toca
       fondo y contorno a la vez (franja de 1 px por ruido o JPEG) pasa a contorno.
    2. Por tinta se quitan islas y se tapan huecos de menos de `mancha_mm2` mm²; lo que así quede
       sin tinta dentro de la silueta pasa al contorno (no quedan poros de tela).
    3. El contorno se extiende `solape_mm` por debajo del vino (queda tapado, no cambia el
       dibujo): sin rendijas entre capas (en `pdf_tintas` el vino calado borra ese traslape). La capa
       vino queda igual al PNG: ocultando el contorno sale la versión de una tinta.
    4. Cada tinta se suaviza `suave` px (quita la escalera de los PNG de orilla dura) y se traza
       con vector.mascara_a_trazado a `px_mm`, con error máximo `err` px. 0.7 conserva las
       puntas de las púas; 1.0-1.5 deja más lisas las formas sin púas y los JPEG.
    Medidas: con los dpi del PNG (o `dpi`; 300 si no trae). Devuelve dict con medidas y nodos.
    Revisa el resultado encima del PNG: lo que el PNG no tiene, el vector tampoco lo inventa."""
    im = Image.open(png_path)
    if dpi is None:
        dpi = float((im.info.get('dpi') or (300, 300))[0]) or 300.0
        dpi = round(dpi) if abs(dpi - round(dpi)) < 0.01 else dpi   # el PNG guarda px por metro
    rgba = np.asarray(im.convert('RGBA'))
    h, w = rgba.shape[:2]
    k = dpi / 25.4                                 # px del PNG por mm
    nombres = sorted(tintas, key=lambda n: n != 'contorno')
    cob = _desmezclar(rgba, [np.array(_rgb(fondo)) / 255] + [np.array(_rgb(tintas[n])) / 255 for n in nombres])
    del rgba
    con_contorno = nombres[0] == 'contorno' and len(nombres) > 1     # cob[1] = contorno
    if con_contorno:
        cls = cob.argmax(0)
        cerca = lambda m: np.asarray(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
        franja = cerca(cls == 0) & cerca(cls == 1)
        for i in range(2, len(cob)):
            m = franja & (cls == i)
            cob[1][m] += cob[i][m]
            cob[i][m] = 0
    sil = _limpiar(1 - cob[0], mancha_mm2 * k * k)       # silueta de toda la tinta
    for i in range(1, len(cob)):
        cob[i] = _limpiar(cob[i], mancha_mm2 * k * k)
    if con_contorno:   # lo que la limpieza dejó sin tinta dentro de la silueta, al contorno (sin poros)
        cob[1] = np.maximum(cob[1], sil - cob[2:].sum(0))
    if con_contorno and solape_mm > 0:
        # borde difuminado del contorno: llega a 0.5 (tras ×4) a ≈ 1.15 σ de su orilla
        e = np.asarray(_gris(cob[1]).filter(ImageFilter.GaussianBlur(solape_mm * k / 1.15)), np.float32) / 255
        cob[1] = np.minimum(1, cob[1] + np.minimum(cob[2:].max(0), np.clip(4 * e, 0, 1)))
    s = px_mm / k
    w2, h2 = int(w * s), int(h * s)
    capas, nodos = [], {}
    for i, n in enumerate(nombres, 1):
        g = _gris(cob[i])
        if suave > 0:
            g = g.filter(ImageFilter.GaussianBlur(suave))
        caja = (0, 0, min(w, w2 / s), min(h, h2 / s))     # escala exacta px_mm en x y en y
        a = np.asarray(g.resize((w2, h2), Image.BICUBIC, box=caja), np.float32) / 255
        d, _ = vector.mascara_a_trazado(a, px_mm, err=err)
        if d:
            capas.append((n, tintas[n], d))
            nodos[n] = d.count('C')
    W, H = w / k, h / k
    _svg_capas(svg_path, capas, (0.0, 0.0, W, H), titulo or os.path.splitext(os.path.basename(svg_path))[0], nota)
    return {'svg': svg_path, 'ancho_mm': W, 'alto_mm': H, 'dpi': dpi, 'nodos': nodos}
