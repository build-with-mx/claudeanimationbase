"""Dibujos egipcios en pixel art para la Tumba del Faraón: dioses de perfil, barca del sol, escarabajo alado, ojo de Horus, jeroglíficos…
Todo se dibuja aquí con polígonos y letras (nada copiado): cada pixel guarda una letra de color y `tumba.py` la cambia por su material.

Uso: egipto.py [archivo.png]     (hoja de muestra, ampliada)

Letras: k contorno · r R piel · w W lino · b B lapislázuli · t T turquesa · o O oro · n N negro · c C rojo tierra · g G verde · m yeso claro · 0 nada"""
import sys
import numpy as np
from PIL import Image, ImageDraw

COLOR = {"k": "#4E2614", "r": "#A6552C", "R": "#823C1C", "w": "#F2E8CE", "W": "#CDBC94", "b": "#2C50B4", "B": "#1A2F78", "t": "#36AA9C", "T": "#1A766E",
         "o": "#EDB43E", "O": "#B87C1C", "n": "#26222E", "N": "#4A4660", "c": "#B4452A", "C": "#7E2A18", "g": "#5C9440", "G": "#38682E", "m": "#E9D3A2", "p": "#8A5A34"}


class Dib:
    """Lienzo de letras. x hacia la derecha, y hacia ARRIBA (0, 0 = abajo a la izquierda)."""
    def __init__(s, w, h):
        s.w, s.h = int(w), int(h)
        s.im = Image.new("L", (s.w, s.h), 0)
        s.d = ImageDraw.Draw(s.im)

    def p(s, pts):
        return [(int(round(x)), int(round(s.h - 1 - y))) for x, y in pts]

    def pol(s, c, *pts):
        s.d.polygon(s.p(pts), fill=ord(c))
        return s

    def lin(s, c, *pts, g=1):
        q = s.p(pts)
        if g <= 1:
            s.d.line(q, fill=ord(c), width=1)
            return s
        r = (g - 1) / 2
        for a, b in zip(pts, pts[1:]):
            v = np.array(b, float) - a
            n = max(1e-6, np.hypot(*v))
            o = np.array([-v[1], v[0]]) / n * r
            s.d.polygon(s.p([a + o, b + o, b - o, a - o]), fill=ord(c))
        for x, y in pts:
            s.ova(c, x, y, r, r)
        return s

    def rec(s, c, x0, y0, x1, y1):
        """Rectángulo de x0 a x1 − 1 y de y0 a y1 − 1."""
        a, b = sorted((int(round(x0)), int(round(x1))))
        e, f = sorted((int(round(y0)), int(round(y1))))
        if b > a and f > e:
            s.d.rectangle([a, s.h - f, b - 1, s.h - 1 - e], fill=ord(c))
        return s

    def ova(s, c, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        x, y = np.meshgrid(np.arange(s.w), np.arange(s.h)[::-1])
        M = ((x - cx) / max(rx, 0.4)) ** 2 + ((y - cy) / max(ry, 0.4)) ** 2 <= 1.04
        a = np.array(s.im)
        a[M] = ord(c)
        s.pone(a)
        return s

    def pone(s, a):
        s.im = Image.fromarray(a)
        s.d = ImageDraw.Draw(s.im)

    def sello(s, texto, x, y, espejo=False):
        """Pega letras (la fila de abajo queda en y). «.» no pinta; «0» borra."""
        f = texto.strip("\n").split("\n")
        a = np.array(s.im)
        for j, fila in enumerate(f):
            fila = fila[::-1] if espejo else fila
            yy = s.h - 1 - (int(y) + len(f) - 1 - j)
            for i, c in enumerate(fila):
                if c not in ". " and 0 <= yy < s.h and 0 <= int(x) + i < s.w:
                    a[yy, int(x) + i] = 0 if c == "0" else ord(c)
        s.pone(a)
        return s

    def pega(s, o, x=0, y=0, contorno="k", espejo=False):
        """Pone otro dibujo encima (su esquina de abajo a la izquierda en x, y), con su contorno."""
        a, b = np.array(s.im), np.array(o.im)
        if espejo:
            b = b[:, ::-1]
        b = np.pad(b, 1)
        if contorno:
            M = b > 0
            D = M.copy()
            D[1:] |= M[:-1]
            D[:-1] |= M[1:]
            D[:, 1:] |= M[:, :-1]
            D[:, :-1] |= M[:, 1:]
            b[D & ~M] = ord(contorno)
        x, y = int(round(x)) - 1, int(round(s.h - y - o.h)) - 1
        x0, y0, x1, y1 = max(0, x), max(0, y), min(s.w, x + b.shape[1]), min(s.h, y + b.shape[0])
        if x1 > x0 and y1 > y0:
            t = b[y0 - y:y1 - y, x0 - x:x1 - x]
            z = a[y0:y1, x0:x1]
            z[t > 0] = t[t > 0]
        s.pone(a)
        return s

    def letras(s):
        """Matriz [fila de arriba a abajo][x] de códigos."""
        return np.array(s.im)

    def foto(s, k=6, fondo="#D9B47C"):
        a = s.letras()
        h = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)
        q = np.zeros((*a.shape, 3), np.uint8) + h(fondo)
        for c, v in COLOR.items():
            q[a == ord(c)] = h(v)
        return Image.fromarray(np.kron(q, np.ones((k, k, 1), np.uint8)))


# ───────────── cabezas de perfil (miran a la derecha). (x, y) = la base del cuello, u = tamaño ─────────────
def cabeza(q, cual, x, y, u):
    """Dibuja la cabeza en su propia capa y la pega. u ≈ alto de la cabeza / 3."""
    L = Dib(q.w, q.h)
    P = lambda *pts: [(x + a * u, y + b * u) for a, b in pts]
    if cual == "chacal":                                             # Anubis: hocico largo, orejas altas, peluca a rayas
        L.pol("n", *P((-0.7, -0.4), (0.9, -0.4), (0.9, 0.9), (3.4, 1.0), (3.6, 1.35), (1.7, 2.15), (0.9, 2.6), (-0.8, 2.5), (-1.3, 1.4)))
        L.pol("n", *P((-0.95, 2.2), (-0.2, 2.3), (-0.55, 5.0), (-1.05, 4.3)))
        L.pol("n", *P((0.15, 2.3), (0.95, 2.2), (0.95, 4.2), (0.55, 5.0)))
        L.pol("b", *P((-1.5, -1.5), (-0.2, -1.5), (0.05, 0.9), (-0.5, 2.3), (-1.3, 2.2), (-1.9, 0.9)))
        for i in range(6):
            b = -1.2 + i * 0.62
            L.lin("o", *P((-1.75, b), (-0.05, b - 0.25)))
        q.pega(L)
        q.lin("o", *P((0.75, 1.75), (1.45, 1.75)), g=1)
        q.rec("w", x + 0.95 * u, y + 1.75 * u, x + 0.95 * u + max(1, u * 0.3), y + 1.75 * u + max(1, u * 0.22))
        q.lin("N", *P((0.5, 2.7), (0.6, 4.2)))
        q.lin("N", *P((1.7, 1.55), (3.1, 1.3)))
    elif cual == "halcon":                                           # Horus: pico corto, ojo marcado, corona doble
        L.pol("t", *P((-1.6, -1.5), (-0.1, -1.5), (0.5, 0.1), (0.3, 2.2), (-1.4, 2.2), (-1.9, 0.9)))
        L.pol("w", *P((-0.3, 0.0), (0.9, 0.2), (1.7, 0.9), (1.5, 2.0), (0.5, 2.5), (-0.6, 2.3)))
        L.pol("o", *P((1.45, 1.75), (2.25, 1.05), (2.05, 0.65), (1.35, 1.05)))
        L.pol("c", *P((-1.5, 2.2), (1.45, 2.2), (1.55, 3.5), (0.5, 3.35), (-0.9, 3.5), (-1.45, 5.4), (-1.75, 5.4)))
        L.pol("w", *P((-0.8, 2.9), (1.0, 2.9), (0.75, 4.2), (0.35, 5.0), (0.35, 5.6), (-0.15, 5.6), (-0.15, 5.0), (-0.6, 4.2)))
        q.pega(L)
        for i in range(6):
            b = -1.2 + i * 0.6
            q.lin("B", *P((-1.65, b), (-0.25, b - 0.2)))
        q.rec("n", x + 0.75 * u, y + 1.45 * u, x + 0.75 * u + max(2, u * 0.42), y + 1.45 * u + max(1, u * 0.3))
        q.lin("n", *P((0.55, 1.95), (1.4, 1.95)))
        q.lin("n", *P((0.95, 1.35), (0.75, 0.65)))
        q.lin("n", *P((0.55, 1.5), (0.1, 1.1)))
    elif cual == "rey":                                              # el Faraón: nemes a rayas, cobra, barba
        L.pol("r", *P((-0.7, -0.4), (0.6, -0.4), (0.8, 0.35), (1.35, 0.45), (1.45, 0.9), (1.6, 1.15), (1.35, 1.5), (1.3, 2.3), (-0.4, 2.5)))
        L.pol("o", *P((-1.4, -1.6), (-0.35, -1.6), (-0.2, 0.4), (-0.05, 1.6), (1.35, 2.2), (1.25, 2.9), (0.2, 3.3), (-1.1, 2.9), (-1.9, 1.4), (-2.0, 0.2)))
        L.pol("o", *P((1.15, 2.4), (1.9, 2.5), (2.15, 3.2), (1.75, 3.9), (1.45, 3.5), (1.6, 3.1), (1.2, 2.9)))
        L.pol("B", *P((0.85, 0.3), (1.2, 0.3), (1.35, -0.75), (1.05, -0.95)))
        q.pega(L)
        for i in range(7):
            b = -1.35 + i * 0.6
            q.lin("b", *P((-1.95 + max(0, b - 1.4) * 0.6, b), (-0.05 + max(0, b - 0.6) * 0.45, b - 0.1)), g=max(1, round(u * 0.26)))
        q.rec("w", x + 0.65 * u, y + 1.45 * u, x + 1.15 * u, y + 1.45 * u + max(1, u * 0.24))
        q.rec("n", x + 0.85 * u, y + 1.45 * u, x + 0.85 * u + max(1, u * 0.22), y + 1.45 * u + max(1, u * 0.24))
        q.lin("n", *P((0.3, 1.8), (1.25, 1.85)))
        q.lin("n", *P((0.25, 1.4), (0.65, 1.42)))
        q.lin("C", *P((1.0, 0.75), (1.35, 0.75)))
    elif cual == "diosa":                                            # Isis / Hathor: pelo largo negro, disco del sol entre cuernos
        L.pol("o", *P((-0.7, -0.4), (0.55, -0.4), (0.7, 0.35), (1.2, 0.45), (1.3, 0.85), (1.5, 1.1), (1.25, 1.45), (1.15, 2.3), (-0.4, 2.4)))
        L.pol("n", *P((-1.6, -2.1), (-0.4, -2.1), (-0.1, 0.6), (0.2, 1.7), (1.2, 2.05), (1.0, 2.8), (0.1, 3.1), (-1.1, 2.7), (-1.7, 1.4)))
        L.pol("n", *P((0.35, -1.7), (0.95, -1.7), (0.85, 0.2), (0.4, 0.4)))
        L.pol("w", *P((-1.15, 3.0), (-1.5, 4.2), (-1.35, 5.2), (-1.0, 5.2), (-1.05, 4.2), (-0.5, 3.35), (0.5, 3.35), (1.05, 4.2), (1.0, 5.2), (1.35, 5.2), (1.5, 4.2), (1.15, 3.0)))
        L.ova("c", x, y + 4.35 * u, 0.98 * u)
        q.pega(L)
        q.lin("o", *P((-1.35, 2.35), (1.15, 2.35)), g=max(1, round(u * 0.3)))
        q.rec("w", x + 0.6 * u, y + 1.35 * u, x + 1.05 * u, y + 1.35 * u + max(1, u * 0.24))
        q.rec("n", x + 0.78 * u, y + 1.35 * u, x + 0.78 * u + max(1, u * 0.22), y + 1.35 * u + max(1, u * 0.24))
        q.lin("n", *P((0.3, 1.7), (1.15, 1.75)))
        q.lin("C", *P((0.95, 0.72), (1.25, 0.72)))
    elif cual == "ibis":                                             # Tot: pico largo curvo
        L.pol("b", *P((-1.5, -1.8), (-0.2, -1.8), (0.1, 0.6), (-0.1, 2.2), (-1.2, 2.2), (-1.8, 0.9)))
        L.pol("w", *P((-0.5, 0.2), (0.7, 0.6), (1.2, 1.3), (0.9, 2.2), (-0.1, 2.5), (-0.9, 2.1)))
        L.pol("n", *P((0.95, 1.95), (2.3, 1.7), (3.2, 0.8), (3.5, -0.3), (3.2, -0.3), (2.7, 0.7), (1.9, 1.15), (1.0, 1.25)))
        q.pega(L)
        q.rec("n", x + 0.35 * u, y + 1.55 * u, x + 0.35 * u + max(1, u * 0.35), y + 1.55 * u + max(1, u * 0.3))
        for i in range(5):
            b = -1.5 + i * 0.62
            q.lin("o", *P((-1.6, b), (-0.15, b - 0.1)))
    return q


def cetro(q, x, y0, y1, u, tipo="was"):
    """Bastón largo: `was` (cabeza de animal, pata partida), `loto` o `cayado`."""
    g = max(1, round(u * 0.34))
    L = Dib(q.w, q.h)
    L.lin("o", (x, y0), (x, y1), g=g)
    if tipo == "was":
        L.pol("o", (x - 0.3 * u, y1), (x + 1.5 * u, y1 - 0.5 * u), (x + 1.4 * u, y1 + 0.1 * u), (x + 0.3 * u, y1 + 0.8 * u), (x - 0.7 * u, y1 + 1.2 * u), (x - 0.4 * u, y1 + 0.4 * u))
        L.lin("o", (x, y0 + 0.6 * u), (x + 0.6 * u, y0), g=g)
    elif tipo == "loto":
        flor(L, x, y1, u * 0.9)
    q.pega(L)
    return q


def flor(q, x, y, u):
    """Flor de loto abierta: (x, y) = donde nace."""
    q.pol("g", (x - 0.35 * u, y), (x + 0.35 * u, y), (x + 1.0 * u, y + 1.1 * u), (x - 1.0 * u, y + 1.1 * u))
    q.pol("b", (x - 0.9 * u, y + 0.9 * u), (x - 1.5 * u, y + 2.2 * u), (x - 0.6 * u, y + 1.6 * u), (x, y + 2.5 * u), (x + 0.6 * u, y + 1.6 * u), (x + 1.5 * u, y + 2.2 * u), (x + 0.9 * u, y + 0.9 * u))
    q.pol("w", (x - 0.25 * u, y + 1.0 * u), (x, y + 1.9 * u), (x + 0.25 * u, y + 1.0 * u))
    return q


def papiro(q, x, y, h, u):
    """Mata de papiro: tallo y sombrilla."""
    q.lin("g", (x, y), (x, y + h), g=max(1, round(u * 0.4)))
    q.pol("t", (x - 0.4 * u, y + h), (x + 0.4 * u, y + h), (x + 1.3 * u, y + h + 1.5 * u), (x - 1.3 * u, y + h + 1.5 * u))
    q.lin("o", (x - 1.2 * u, y + h + 1.5 * u), (x + 1.2 * u, y + h + 1.5 * u))
    return q


def figura(h, cab, piel="r", falda="w", brazos="cetro", cinto="o", mujer=False, w=None):
    """Una figura de pie que mira a la derecha. h = altura hasta la coronilla (sin corona) en pixeles. Regresa (Dib, x del cuerpo)."""
    u = h / 18.6
    W, H = int(w or 15 * u), int(h + 6 * u)
    q, cx = Dib(W, H), W * 0.44
    P = lambda *pts: [(cx + a * u, b * u) for a, b in pts]
    osc = {"r": "R", "n": "N", "t": "T", "o": "O"}.get(piel, "R")
    # brazo de atrás
    L = Dib(W, H)
    if brazos in ("cetro", "guia"):
        L.lin(piel, *P((-2.7, 14.7), (-3.35, 12.1), (-2.9, 9.7)), g=max(2, round(0.95 * u)))
    elif brazos == "alza":
        L.lin(piel, *P((-2.4, 14.9), (1.2, 13.2), (3.4, 15.6)), g=max(2, round(0.9 * u)))
    elif brazos == "ofrenda":
        L.lin(piel, *P((-2.5, 14.7), (0.4, 11.9), (3.7, 13.1)), g=max(2, round(0.9 * u)))
    q.pega(L)
    # piernas (la de atrás un poco más oscura)
    if not mujer:
        L = Dib(W, H)
        L.pol(osc, *P((-1.3, 9.6), (0.3, 9.6), (0.0, 5.4), (-0.35, 0.9), (-1.5, 0.9), (-1.75, 4.2)))
        L.pol(osc, *P((-1.55, 1.0), (-0.3, 1.0), (1.35, 0.35), (1.35, 0.0), (-1.6, 0.0)))
        q.pega(L)
        L = Dib(W, H)
        L.pol(piel, *P((-0.5, 9.6), (1.4, 9.6), (2.05, 5.6), (2.75, 1.0), (1.65, 1.0), (0.85, 4.4)))
        L.pol(piel, *P((1.6, 1.0), (2.8, 1.0), (4.5, 0.35), (4.5, 0.0), (1.55, 0.0)))
        q.pega(L)
        L = Dib(W, H)
        L.pol(falda, *P((-1.45, 11.2), (1.4, 11.2), (2.2, 8.4), (3.0, 5.9), (0.9, 5.3), (-1.75, 6.0), (-1.8, 8.6)))
        q.pega(L)
        for a0, a1 in ((0.6, 1.0), (1.0, 1.9), (0.1, 0.1)):
            q.lin("W" if falda == "w" else "k", *P((a0, 10.4), (a1, 6.2)))
    else:
        L = Dib(W, H)
        L.pol(falda, *P((-1.3, 11.4), (1.25, 11.4), (1.55, 8.8), (1.75, 1.4), (-1.35, 1.4), (-1.55, 8.8)))
        L.pol(piel, *P((-0.9, 1.4), (0.3, 1.4), (1.9, 0.35), (1.9, 0.0), (-1.0, 0.0)))
        L.pol(piel, *P((0.7, 1.4), (1.7, 1.4), (3.1, 0.35), (3.1, 0.0), (0.6, 0.0)))
        q.pega(L)
        for b in (2.4, 4.6, 6.8):
            q.lin("O" if falda == "c" else "W", *P((-1.4, b), (1.65, b)))
    # torso de frente
    L = Dib(W, H)
    L.pol(piel if not mujer else falda, *P((-1.25, 10.9), (1.25, 10.9), (1.55, 12.6), (3.0, 14.9), (2.6, 15.6), (-2.6, 15.6), (-3.0, 14.9), (-1.5, 12.6)))
    q.pega(L)
    q.rec(cinto, cx - 1.35 * u, 10.7 * u, cx + 1.4 * u, 11.35 * u)
    # collar ancho
    L = Dib(W, H)
    L.pol("t", *P((-2.0, 15.7), (2.0, 15.7), (1.5, 14.3), (0.6, 13.6), (-0.6, 13.6), (-1.5, 14.3)))
    q.pega(L, contorno=None)
    q.lin("o", *P((-2.0, 15.2), (-1.35, 14.2), (-0.5, 13.55), (0.5, 13.55), (1.35, 14.2), (2.0, 15.2)))
    q.lin("c", *P((-1.3, 15.3), (-0.6, 14.6), (0.6, 14.6), (1.3, 15.3)))
    # cabeza
    cabeza(q, cab, cx - 0.1 * u, 15.9 * u, u * 1.02)
    # brazo de adelante
    L = Dib(W, H)
    if brazos == "cetro":
        cetro(q, cx + 5.4 * u, 0.2 * u, 14.6 * u, u)
        L.lin(piel, *P((2.7, 14.7), (3.3, 12.4), (5.4, 12.6)), g=max(2, round(0.95 * u)))
    elif brazos == "guia":
        L.lin(piel, *P((2.7, 14.7), (3.6, 12.9), (6.2, 13.4)), g=max(2, round(0.95 * u)))
    elif brazos == "alza":
        L.lin(piel, *P((2.6, 14.8), (4.3, 13.0), (5.2, 16.4)), g=max(2, round(0.9 * u)))
    elif brazos == "ofrenda":
        L.lin(piel, *P((2.6, 14.7), (2.9, 12.0), (5.2, 13.2)), g=max(2, round(0.9 * u)))
    q.pega(L)
    if brazos in ("cetro", "guia", "ofrenda"):
        q.lin("o", *P((3.0, 13.5), (3.7, 13.3)) if brazos != "ofrenda" else P((2.5, 13.2), (3.1, 13.2)), g=max(1, round(0.4 * u)))
    if brazos == "ofrenda":                                          # una jarra y un loto
        L = Dib(W, H)
        x, y = cx + 5.0 * u, 13.8 * u
        L.pol("c", (x - 0.5 * u, y), (x + 0.5 * u, y), (x + 1.0 * u, y + 1.2 * u), (x + 0.5 * u, y + 2.2 * u), (x + 0.7 * u, y + 2.7 * u), (x - 0.7 * u, y + 2.7 * u), (x - 0.5 * u, y + 2.2 * u), (x - 1.0 * u, y + 1.2 * u))
        q.pega(L)
        q.lin("o", (x - 0.8 * u, y + 1.2 * u), (x + 0.8 * u, y + 1.2 * u))
    if brazos in ("cetro", "guia"):                                  # llave de la vida en la mano de atrás: lazo grande y abierto
        x, y = cx - 2.9 * u, 9.0 * u
        L = Dib(W, H)
        g = max(1, round(u * 0.34))
        L.lin("o", (x, y - 3.4 * u), (x, y - 1.2 * u), g=g)
        L.lin("o", (x - 0.75 * u, y - 1.35 * u), (x + 0.75 * u, y - 1.35 * u), g=g)
        L.lin("o", (x, y - 1.2 * u), (x - 0.85 * u, y + 0.2 * u), (x - 0.55 * u, y + 1.15 * u), (x + 0.55 * u, y + 1.15 * u), (x + 0.85 * u, y + 0.2 * u), (x, y - 1.2 * u), g=g)
        q.pega(L)
        L = Dib(W, H)
        L.ova(piel, x + 0.1 * u, y + 0.55 * u, 0.75 * u, 0.62 * u)
        q.pega(L)
    return q, cx


# ───────────── escenas ─────────────
def agua(q, x0, x1, y, filas=3):
    for f in range(filas):
        for x in range(int(x0), int(x1)):
            z = (x + f * 3) % 8
            dy = z if z < 4 else 8 - z
            q.rec("b" if f % 2 == 0 else "t", x, y - f * 5 + dy, x + 1, y - f * 5 + dy + 2)
    return q


def barca(w, h):
    """La barca del sol entre dos chacales, sobre el agua. Cabe en 58 × 40."""
    q = Dib(w, h)
    agua(q, 0, w, 6, 2)
    c = w / 2
    L = Dib(w, h)
    L.pol("o", (1, 21), (6, 21), (10, 14), (w - 11, 14), (w - 7, 21), (w - 2, 21), (w - 6, 10), (w - 15, 7), (14, 7), (5, 10))
    q.pega(L)
    q.lin("O", (9, 10), (w - 10, 10))
    q.lin("c", (11, 12), (w - 12, 12))
    for x in (3, w - 4):                                              # proa y popa: flores de loto
        L = Dib(w, h)
        flor(L, x, 21, 1.9)
        q.pega(L)
    for x in (17, 25, w - 27, w - 19):                                # remos
        q.lin("p", (x + 4, 13), (x - 1, 3))
        q.rec("c", x - 3, 1, x, 4)
    for s in (-1, 1):
        chacal(q, c + s * 15, 14, 1.9, -s)
    L = Dib(w, h)                                                     # altar con el sol
    L.rec("c", c - 6, 14, c + 6, 17)
    L.rec("t", c - 4, 17, c + 4, 19)
    q.pega(L)
    L = Dib(w, h)
    L.ova("o", c, 28.5, 9.6)
    L.ova("c", c, 28.5, 7.0)
    q.pega(L)
    q.ova("O", c, 28.5, 7.9)
    q.ova("c", c, 28.5, 7.0)
    return q


def chacal(q, x, y, u, lado=1):
    """Chacal echado, como el que cuida las tumbas. (x, y) = el centro de su vientre; mira hacia `lado`."""
    S = lambda *pts: [(x + lado * a * u, y + b * u) for a, b in pts]
    L = Dib(q.w, q.h)
    L.pol("n", *S((-3.4, 0), (-3.6, 1.6), (-2.6, 2.4), (0.6, 2.3), (1.0, 4.0), (0.8, 6.6), (1.4, 5.7), (1.7, 6.7), (2.1, 5.3), (4.0, 4.6), (4.0, 4.1), (2.2, 3.7), (2.0, 1.6), (4.2, 0.8), (4.2, 0)))
    L.lin("n", *S((-3.3, 1.4), (-4.3, 0.2), (-4.3, -1.6)), g=max(1, round(0.6 * u)))
    q.pega(L)
    q.lin("o", *S((0.8, 3.1), (2.1, 3.1)), g=max(1, round(0.5 * u)))
    q.rec("o", x + lado * 1.9 * u, y + 4.7 * u, x + lado * 1.9 * u + max(1, 0.4 * u), y + 4.7 * u + max(1, 0.4 * u))
    return q


def alas(q, x, y, largo, u, lado=1, filas=3):
    """Ala extendida hacia `lado` desde (x, y): tres hileras de plumas de colores."""
    n = int(largo / u)
    for i in range(n):
        k = i / max(1, n - 1)
        X = x + lado * (i + 0.5) * u
        cae = u * (6.2 - 2.4 * k) * (0.72 + 0.5 * np.sin(np.pi * min(1, 0.25 + k * 0.75)))
        sube = u * 1.5 * np.sin(k * np.pi * 0.62)
        c = "btc"[i % 3]
        q.pol(c, (X - 0.48 * u, y + sube), (X + 0.48 * u, y + sube), (X + (0.48 + 0.35 * k) * u, y + sube - cae), (X + 0.35 * k * u, y + sube - cae - 0.6 * u), (X + (-0.48 + 0.35 * k) * u, y + sube - cae))
        q.lin("k", (X + 0.5 * lado * u, y + sube), (X + (0.5 * lado + 0.35 * k) * u, y + sube - cae))
    pts = []
    for i in range(n + 1):
        k = min(1, i / max(1, n - 1))
        pts.append((x + lado * i * u, y + u * 1.5 * np.sin(k * np.pi * 0.62)))
    q.lin("t", *[(a, b - 1.9 * u) for a, b in pts], g=max(1, round(u * 0.4)))
    q.lin("o", *pts, g=max(2, round(u * 1.1)))
    q.lin("O", *[(a, b - 0.7 * u) for a, b in pts])
    return q


def escarabajo(q, x, y, u, sol="c", patas=3):
    """Escarabajo visto desde arriba que levanta el sol. (x, y) = centro del cuerpo."""
    for s in (-1, 1):
        for a in ((1.4, 1.2, 3.0, 2.0, 2.6, 3.8), (1.6, -0.2, 3.4, -0.2, 3.6, -1.6), (1.3, -1.6, 2.8, -2.6, 2.4, -4.0))[:patas]:
            q.lin("n", *[(x + s * a[i] * u, y + a[i + 1] * u) for i in (0, 2, 4)], g=max(1, round(u * 0.42)))
    L = Dib(q.w, q.h)
    L.ova("b", x, y - 0.5 * u, 1.9 * u, 2.5 * u)
    L.ova("b", x, y + 1.7 * u, 1.65 * u, 1.05 * u)
    L.ova("o", x, y + 2.75 * u, 0.95 * u, 0.6 * u)
    q.pega(L)
    q.lin("o", (x, y + 0.9 * u), (x, y - 2.9 * u), g=1)
    q.lin("o", (x - 1.5 * u, y + 1.0 * u), (x + 1.5 * u, y + 1.0 * u), g=max(1, round(u * 0.3)))
    for s in (-1, 1):
        q.lin("t", (x + s * 0.9 * u, y + 0.4 * u), (x + s * 1.0 * u, y - 1.9 * u), g=max(1, round(u * 0.3)))
    if sol:
        L = Dib(q.w, q.h)
        L.ova("o", x, y + 5.3 * u, 1.75 * u)
        L.ova(sol, x, y + 5.3 * u, 1.2 * u)
        q.pega(L)
    return q


def cobra(q, x, y, u, lado=1):
    """Cobra erguida con capucha (ureo). (x, y) = la base."""
    L = Dib(q.w, q.h)
    S = lambda *pts: [(x + lado * a * u, y + b * u) for a, b in pts]
    L.lin("o", *S((-1.6, 0.4), (0.9, 0.4), (0.2, 1.8)), g=max(1, round(0.8 * u)))
    L.pol("o", *S((-0.7, 1.4), (0.7, 1.4), (1.05, 2.9), (0.75, 4.2), (-0.35, 4.2), (-0.8, 2.9)))
    L.pol("o", *S((-0.35, 4.0), (0.75, 4.0), (1.45, 4.5), (0.9, 5.2), (-0.3, 5.1)))
    q.pega(L)
    q.pol("b", *S((-0.3, 2.0), (0.35, 2.0), (0.45, 3.5), (-0.4, 3.5)))
    q.rec("c", x + lado * 0.5 * u, y + 4.6 * u, x + lado * 0.5 * u + max(1, 0.3 * u), y + 4.6 * u + max(1, 0.3 * u))
    return q


def ojo(q, x, y, u, c="n", iris="b"):
    """Ojo de Horus (derecho). (x, y) = la pupila."""
    g = max(1, round(u * 0.55))
    S = lambda *pts: [(x + a * u, y + b * u) for a, b in pts]
    q.pol("w", *S((-3.4, 0.1), (-1.6, 1.5), (0.4, 1.75), (2.4, 0.5), (3.4, -0.1), (1.2, -1.15), (-1.0, -1.15)))
    q.lin(c, *S((-3.8, 0), (-1.6, 1.6), (0.5, 1.85), (2.6, 0.6), (5.0, 0.0)), g=g)
    q.lin(c, *S((-3.8, 0), (-1.2, -1.25), (1.2, -1.25), (2.8, 0.2)), g=g)
    q.lin(c, *S((-4.2, 1.6), (-1.8, 3.1), (1.0, 3.3), (4.8, 1.6)), g=max(1, round(u * 0.75)))
    q.lin(c, *S((-0.9, -1.3), (-1.3, -4.0)), g=g)
    q.lin(c, *S((0.6, -1.3), (2.2, -3.2), (4.0, -3.7), (5.0, -2.9), (4.2, -2.2)), g=g)
    q.ova(iris, x, y + 0.2 * u, 1.35 * u)
    q.ova("n", x, y + 0.2 * u, 0.7 * u)
    return q


# ───────────── jeroglíficos (de fantasía: dibujitos, no dicen nada) ─────────────
JERO = [
    ".kk..\nkkk..\n.kkk.\n..kkk\n..k..",                      # pájaro
    ".k.k.\nk.k.k\n.....\n.k.k.\nk.k.k",                      # agua
    "..kk.\n..kk.\n..kk.\n..k..\n..k..",                      # pluma
    ".....\n.kkk.\nk.k.k\n.kkk.\n.k...",                      # ojo
    ".....\nkk...\nk.k.k\n...kk\n.....",                      # culebra
    ".kkk.\nk...k\nk.k.k\nk...k\n.kkk.",                      # sol
    ".kk..\n.kk..\n.kk..\n.kk..\n.kkkk",                      # pierna
    "kkkkk\nk...k\nk...k\nk...k\nkk.kk",                      # casa
    ".....\n.kkk.\nkkkkk\n.....\nkkkkk",                      # pan y raya
    "k.k.k\n.kkk.\nkkkkk\n.kkk.\nk...k",                      # escarabajo
    "k...k\nkkkkk\n.kkk.\n.....\nkkkkk",                      # canasta
    "..k..\n.k.k.\n.k.k.\n..k..\nkkkkk",                      # llama
    ".kkk.\n..k..\n.kkk.\n.kkk.\n..k..",                      # vasija
    ".....\nkkkk.\nkkkkk\n..kk.\n.....",                      # mano
]


def jero(i):
    f = JERO[i % len(JERO)].split("\n")
    return np.array([[c == "k" for c in x] for x in f])


def hoja_muestra(ruta):
    cosas = []
    for c, piel, falda, br, mu in (("chacal", "n", "o", "cetro", False), ("halcon", "r", "w", "guia", False), ("rey", "r", "w", "ofrenda", False), ("diosa", "o", "c", "alza", True), ("ibis", "r", "w", "cetro", False)):
        f, _ = figura(88, c, piel=piel, falda=falda, brazos=br, mujer=mu)
        cosas.append(f)
    cosas.append(barca(68, 52))
    q = Dib(68, 40)
    alas(q, 34, 26, 32, 3.2, 1)
    alas(q, 34, 26, 32, 3.2, -1)
    escarabajo(q, 34, 18, 2.6, patas=1)
    cosas.append(q)
    q = Dib(60, 44)
    ojo(q, 28, 24, 4.6)
    cosas.append(q)
    q = Dib(40, 30)
    cobra(q, 10, 2, 4.4, 1)
    cobra(q, 30, 2, 4.4, -1)
    cosas.append(q)
    k = 5
    ims = [c.foto(k) for c in cosas]
    W = 1900
    x = y = fila = 0
    sitios = []
    for im in ims:
        if x + im.width > W:
            x, y, fila = 0, y + fila + 10, 0
        sitios.append((x, y))
        x += im.width + 10
        fila = max(fila, im.height)
    h = Image.new("RGB", (W, y + fila), "#3a3040")
    for im, p in zip(ims, sitios):
        h.paste(im, p)
    h.save(ruta)
    print(ruta, h.size)


if __name__ == "__main__":
    hoja_muestra(sys.argv[1] if len(sys.argv) > 1 else "sal/Tumba_tmp/egipto.png")
