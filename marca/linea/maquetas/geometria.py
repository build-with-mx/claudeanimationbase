# -*- coding: utf-8 -*-
"""Geometria para las maquetas planas (flats) de FXCKING STAR.

Todo se dibuja en CENTIMETROS DE PRENDA, con y hacia abajo. La escala 1:5
(1 cm de prenda = 2 mm de dibujo) se aplica solo al escribir el SVG.

- Curva: lista de segmentos Bezier cubicos (las rectas tambien son cubicas).
- sp(): curva suave (Catmull-Rom convertida a Bezier) que pasa por los puntos.
- Las piezas cerradas se convierten a pathops.Path para restar, unir e
  intersectar sin perder las curvas.
"""
import math

import pathops
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union


# ---------------------------------------------------------------- vectores
def ad(a, b):
    return (a[0] + b[0], a[1] + b[1])


def rs(a, b):
    return (a[0] - b[0], a[1] - b[1])


def mu(a, k):
    return (a[0] * k, a[1] * k)


def ln(a):
    return math.hypot(a[0], a[1])


def un(a):
    l = ln(a)
    return (a[0] / l, a[1] / l) if l > 1e-12 else (0.0, 0.0)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def rot(p, ang, c=(0.0, 0.0)):
    """Gira p alrededor de c (grados, sentido de las agujas con y hacia abajo)."""
    r = math.radians(ang)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(r) - y * math.sin(r), c[1] + x * math.sin(r) + y * math.cos(r))


def bez(p0, c1, c2, p1, t):
    u = 1 - t
    return (u * u * u * p0[0] + 3 * u * u * t * c1[0] + 3 * u * t * t * c2[0] + t * t * t * p1[0],
            u * u * u * p0[1] + 3 * u * u * t * c1[1] + 3 * u * t * t * c2[1] + t * t * t * p1[1])


# ---------------------------------------------------------------- curvas
class Curva(object):
    def __init__(self, a, segs=None):
        self.a = (float(a[0]), float(a[1]))
        self.segs = list(segs or [])   # [(c1, c2, p), ...]

    @property
    def fin(self):
        return self.segs[-1][2] if self.segs else self.a

    def rev(self):
        pts = [self.a]
        for s in self.segs:
            pts.append(s[2])
        segs = []
        for i in range(len(self.segs) - 1, -1, -1):
            c1, c2, p = self.segs[i]
            segs.append((c2, c1, pts[i]))
        return Curva(self.fin, segs)

    def tf(self, f):
        return Curva(f(self.a), [(f(c1), f(c2), f(p)) for c1, c2, p in self.segs])

    def __add__(self, otra):
        segs = list(self.segs)
        if ln(rs(otra.a, self.fin)) > 1e-6:
            segs.append(_rec(self.fin, otra.a))
        segs.extend(otra.segs)
        return Curva(self.a, segs)

    def muestras(self, n=16):
        pts = [self.a]
        p0 = self.a
        for c1, c2, p in self.segs:
            for i in range(1, n + 1):
                pts.append(bez(p0, c1, c2, p, i / float(n)))
            p0 = p
        return pts

    def pathops(self):
        p = pathops.Path()
        p.moveTo(*self.a)
        for c1, c2, q in self.segs:
            p.cubicTo(c1[0], c1[1], c2[0], c2[1], q[0], q[1])
        p.close()
        return p


def _rec(a, b):
    return (lerp(a, b, 1 / 3.0), lerp(a, b, 2 / 3.0), b)


def L(*pts):
    """Recta o quebrada (esquinas vivas)."""
    c = Curva(pts[0])
    for i in range(1, len(pts)):
        c.segs.append(_rec(pts[i - 1], pts[i]))
    return c


def sp(pts, t0=None, t1=None, k=1.0, cerrada=False):
    """Curva suave por los puntos (Catmull-Rom -> Bezier).

    t0/t1: direccion de la tangente al inicio/final (para que dos mitades
    espejadas empalmen sin pico en el centro, usa t0=(1,0)).
    """
    pts = [(float(p[0]), float(p[1])) for p in pts]
    n = len(pts)
    if n == 2 and t0 is None and t1 is None:
        return L(*pts)
    segs = []
    rango = range(n) if cerrada else range(n - 1)
    for i in rango:
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        if i > 0 or cerrada:
            p0 = pts[i - 1]
        elif t0 is not None:
            p0 = rs(p1, mu(un(t0), ln(rs(p2, p1))))
        else:
            p0 = rs(mu(p1, 2), p2)
        if i + 2 < n or cerrada:
            p3 = pts[(i + 2) % n]
        elif t1 is not None:
            p3 = ad(p2, mu(un(t1), ln(rs(p2, p1))))
        else:
            p3 = rs(mu(p2, 2), p1)
        # Catmull-Rom centripeta (alfa 0.5) -> Bezier (Barry-Goldman): sin lazos ni picos
        d1 = max(ln(rs(p1, p0)), 1e-6) ** 0.5
        d2 = max(ln(rs(p2, p1)), 1e-6) ** 0.5
        d3 = max(ln(rs(p3, p2)), 1e-6) ** 0.5
        a1 = 2 * d1 * d1 + 3 * d1 * d2 + d2 * d2
        c1 = ((d1 * d1 * p2[0] - d2 * d2 * p0[0] + a1 * p1[0]) / (3 * d1 * (d1 + d2)),
              (d1 * d1 * p2[1] - d2 * d2 * p0[1] + a1 * p1[1]) / (3 * d1 * (d1 + d2)))
        a2 = 2 * d3 * d3 + 3 * d3 * d2 + d2 * d2
        c2 = ((d3 * d3 * p1[0] - d2 * d2 * p3[0] + a2 * p2[0]) / (3 * d3 * (d3 + d2)),
              (d3 * d3 * p1[1] - d2 * d2 * p3[1] + a2 * p2[1]) / (3 * d3 * (d3 + d2)))
        if i == 0 and t0 is not None and not cerrada:
            c1 = ad(p1, mu(un(t0), ln(rs(c1, p1))))
        if i == n - 2 and t1 is not None and not cerrada:
            c2 = rs(p2, mu(un(t1), ln(rs(c2, p2))))
        if k != 1.0:
            c1 = lerp(p1, c1, k)
            c2 = lerp(p2, c2, k)
        segs.append((c1, c2, p2))
    c = Curva(pts[0], segs)
    return c


def mx(c, x0=0.0):
    """Espejo horizontal respecto a x = x0."""
    return c.tf(lambda p: (2 * x0 - p[0], p[1]))


def simetrica(mitad, x0=0.0):
    """Pieza cerrada a partir de la mitad derecha (de eje a eje, por x > x0)."""
    return mitad + mx(mitad, x0).rev()


def cerrar(*curvas):
    c = curvas[0]
    for o in curvas[1:]:
        c = c + o
    return c


def tf_curvas(items, f):
    return [i.tf(f) for i in items]


# ------------------------------------------------- muestreo por longitud
def _densos(c, n=40):
    pts = c.muestras(n)
    acum = [0.0]
    for i in range(1, len(pts)):
        acum.append(acum[-1] + ln(rs(pts[i], pts[i - 1])))
    return pts, acum


def longitud(c):
    return _densos(c)[1][-1]


def punto_en(c, s):
    """Punto a la fraccion s (0-1) de la longitud."""
    pts, acum = _densos(c)
    obj = s * acum[-1]
    for i in range(1, len(pts)):
        if acum[i] >= obj:
            t = (obj - acum[i - 1]) / max(acum[i] - acum[i - 1], 1e-12)
            return lerp(pts[i - 1], pts[i], t)
    return pts[-1]


def tangente_en(c, s, h=0.004):
    a = punto_en(c, max(0.0, s - h))
    b = punto_en(c, min(1.0, s + h))
    return un(rs(b, a))


def remuestrear(pts, paso):
    acum = [0.0]
    for i in range(1, len(pts)):
        acum.append(acum[-1] + ln(rs(pts[i], pts[i - 1])))
    total = acum[-1]
    if total < 1e-9:
        return [pts[0], pts[-1]]
    n = max(2, int(round(total / paso)) + 1)
    out = []
    j = 1
    for i in range(n):
        obj = total * i / float(n - 1)
        while j < len(acum) - 1 and acum[j] < obj:
            j += 1
        t = (obj - acum[j - 1]) / max(acum[j] - acum[j - 1], 1e-12)
        out.append(lerp(pts[j - 1], pts[j], min(max(t, 0), 1)))
    return out


def ajustar(pts, paso=1.6):
    """Convierte puntos densos en una curva Bezier suave y ligera."""
    r = remuestrear(pts, paso)
    if len(r) < 3:
        return L(r[0], r[-1])
    return sp(r)


def tramo(c, s0, s1, paso=1.6):
    pts, acum = _densos(c)
    tot = acum[-1]
    sel = []
    for i, p in enumerate(pts):
        if s0 * tot <= acum[i] <= s1 * tot:
            sel.append(p)
    sel = [punto_en(c, s0)] + sel + [punto_en(c, s1)]
    return ajustar(sel, paso)


def paralela(c, d, s0=0.0, s1=1.0, paso=1.6):
    """Linea paralela a c a distancia d (d>0 = a la derecha del sentido de avance,
    mirando la pantalla con y hacia abajo)."""
    pts, acum = _densos(c, 48)
    tot = acum[-1]
    sel = []
    for i in range(len(pts)):
        if s0 * tot - 1e-9 <= acum[i] <= s1 * tot + 1e-9:
            a = pts[max(i - 1, 0)]
            b = pts[min(i + 1, len(pts) - 1)]
            t = un(rs(b, a))
            n = (-t[1], t[0])
            sel.append(ad(pts[i], mu(n, d)))
    return ajustar(sel, paso)


def costillas(arriba, abajo, paso=0.9, margen=0.25, extremos=0.6):
    """Rayitas de resorte (rib) entre dos bordes que van en el mismo sentido."""
    la = longitud(arriba)
    n = max(2, int(la / paso))
    out = []
    for i in range(n + 1):
        s = i / float(n)
        if s * la < extremos or (1 - s) * la < extremos:
            continue
        a = punto_en(arriba, s)
        b = punto_en(abajo, s)
        d = un(rs(b, a))
        out.append(L(ad(a, mu(d, margen)), rs(b, mu(d, margen))))
    return out


def media_luna(espina, ancho, lado=1, paso=1.2):
    """Sombra en forma de media luna: grosor ancho*sen(pi*t) a un lado de la espina."""
    c = sp(espina)
    pts, acum = _densos(c, 30)
    tot = acum[-1]
    ida = []
    for i, p in enumerate(pts):
        t = acum[i] / tot
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        tg = un(rs(b, a))
        n = (-tg[1] * lado, tg[0] * lado)
        ida.append(ad(p, mu(n, ancho * math.sin(math.pi * t) ** 0.8)))
    borde = ajustar(ida, paso)
    return c + borde.rev()


def circulo(c, r):
    k = 0.5522847498 * r
    x, y = c
    return Curva((x + r, y), [
        ((x + r, y + k), (x + k, y + r), (x, y + r)),
        ((x - k, y + r), (x - r, y + k), (x - r, y)),
        ((x - r, y - k), (x - k, y - r), (x, y - r)),
        ((x + k, y - r), (x + r, y - k), (x + r, y)),
    ])


def caja(x, y, w, h):
    return L((x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y))


def caja_girada(centro, w, h, ang):
    pts = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2), (-w / 2, -h / 2)]
    return L(*[ad(rot(p, ang), centro) for p in pts])


# ---------------------------------------------------------------- pathops
def P(c):
    if isinstance(c, pathops.Path):
        return c
    return c.pathops()


def dif(a, b):
    return pathops.op(P(a), P(b), pathops.PathOp.DIFFERENCE)


def inter(a, b):
    return pathops.op(P(a), P(b), pathops.PathOp.INTERSECTION)


def uni(items):
    items = [P(i) for i in items]
    if not items:
        return pathops.Path()
    r = items[0]
    for i in items[1:]:
        r = pathops.op(r, i, pathops.PathOp.UNION)
    return r


def vacio(p):
    try:
        return abs(P(p).area) < 1e-6
    except Exception:
        return True


def contornos(path):
    """Lista de contornos [(inicio, [(tipo, pts)])] de un pathops.Path."""
    out = []
    actual = None
    for verbo, pts in P(path).segments:
        if verbo == "moveTo":
            actual = [pts[0], []]
            out.append(actual)
        elif verbo == "lineTo":
            actual[1].append(("L", pts))
        elif verbo == "curveTo":
            actual[1].append(("C", pts))
        elif verbo == "qCurveTo":
            actual[1].append(("Q", pts))
    return out


def a_shapely(path, n=12):
    polys = []
    for ini, segs in contornos(path):
        pts = [ini]
        p0 = ini
        for tipo, q in segs:
            if tipo == "L":
                pts.append(q[0])
                p0 = q[0]
            elif tipo == "C":
                for i in range(1, n + 1):
                    pts.append(bez(p0, q[0], q[1], q[2], i / float(n)))
                p0 = q[2]
            else:
                for qq in q:
                    pts.append(qq)
                p0 = q[-1]
        if len(pts) >= 3:
            pg = Polygon(pts).buffer(0)
            polys.append(pg)
    if not polys:
        return None
    r = polys[0]
    for pg in polys[1:]:
        r = r.symmetric_difference(pg)
    return r


def recortar(c, tapa, paso=1.2):
    """Quita de una linea abierta la parte que queda debajo de 'tapa' (shapely)."""
    if tapa is None or tapa.is_empty:
        return [c]
    ls = LineString(c.muestras(24))
    resto = ls.difference(tapa.buffer(0.05))
    if resto.is_empty:
        return []
    geoms = list(resto.geoms) if hasattr(resto, "geoms") else [resto]
    out = []
    for g in geoms:
        if g.length < 0.25:
            continue
        pts = list(g.coords)
        if abs(g.length - ls.length) < 1e-6:
            out.append(c)
        else:
            out.append(ajustar(pts, paso))
    return out


def union_shapely(geoms):
    geoms = [g for g in geoms if g is not None and not g.is_empty]
    return unary_union(geoms) if geoms else None


def recortar_dentro(c, limite, paso=1.2):
    """Deja solo la parte de una linea abierta que cae dentro de 'limite' (shapely)."""
    ls = LineString(c.muestras(24))
    dentro = ls.intersection(limite.buffer(-0.08))
    if dentro.is_empty:
        return []
    geoms = list(dentro.geoms) if hasattr(dentro, "geoms") else [dentro]
    return [ajustar(list(g.coords), paso) for g in geoms if g.geom_type == "LineString" and g.length > 0.25]
