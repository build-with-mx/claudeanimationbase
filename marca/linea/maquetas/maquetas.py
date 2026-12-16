# -*- coding: utf-8 -*-
"""Maquetas planas (flats tecnicos) editables en Illustrator - FXCKING STAR.

Un solo comando regenera todo:

    python3 marca/linea/maquetas/maquetas.py            # SVG + PDF + PNG
    python3 marca/linea/maquetas/maquetas.py --solo-svg # solo los SVG (rapido)

Prendas (talla L oversize, medidas de PRENDA, nunca de cuerpo):
    sudadera-gorro  sudadera con gorro, bolsa canguro, cordones, resorte en punos y bajo
    sudadera        cuello redondo, resorte en cuello, punos y bajo, V de resorte
    playera         oversize manga corta, hombro caido, cuello de resorte
    jeans           baggy de pierna ancha, 5 bolsas

Cada SVG lleva estos grupos (de abajo hacia arriba), uno por capa de Illustrator:
    forro, color-prenda, sombras, costuras, detalles, contorno, forro-guia,
    zona-estampado, rotulos
Escala 1:5 -> 1 cm de prenda = 2 mm de dibujo; 1 unidad del SVG = 1 mm.
"""
import os
import subprocess
import sys
import tempfile

from fontTools.ttLib import TTFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from geometria import (L, sp, mx, simetrica, cerrar, paralela, tramo, costillas,  # noqa: E402
                       media_luna, circulo, caja, caja_girada, dif, inter, uni, vacio,
                       contornos, a_shapely, recortar, recortar_dentro, union_shapely, ad, rs, mu, un,
                       lerp, ln, rot, punto_en, tangente_en, ajustar, Curva)
import math  # noqa: E402

ESCALA = 2.0            # mm de dibujo por cm de prenda (1:5)
CAPAS = ["forro", "color-prenda", "sombras", "costuras", "detalles", "contorno",
         "forro-guia", "zona-estampado", "rotulos"]

TINTA = "#141414"
FORRO = "#3a3a3a"
GRIS = "#8f8f8f"
MEZCLILLA = "#3d4f66"
GUIA_FORRO = "#c2410c"
ZONA = "#1f5fa8"
METAL = "#b48a4e"
METAL_CLARO = "#c9c9c9"

W_SILUETA = 0.5
W_UNION = 0.35
W_COSTURA = 0.25
W_DETALLE = 0.3
W_RIB = 0.2
DASH_COSTURA = "1.2 0.8"
DASH_GUIA = "2.4 1.2"
DASH_ZONA = "3 1.5"

COST = 0.45   # distancia de una costura de pespunte a su union (cm de prenda)
GEMELA = 0.6  # separacion entre las dos agujas de una costura doble (cm)

# ------------------------------------------------------------------ texto
_FUENTES = {}


def _fuente(negrita):
    k = "b" if negrita else "r"
    if k not in _FUENTES:
        nombre = "LiberationSans-Bold.ttf" if negrita else "LiberationSans-Regular.ttf"
        ruta = os.path.join("/usr/share/fonts/truetype/liberation", nombre)
        try:
            f = TTFont(ruta)
            _FUENTES[k] = (f.getBestCmap(), f["hmtx"].metrics, f["head"].unitsPerEm)
        except Exception:
            _FUENTES[k] = None
    return _FUENTES[k]


def ancho_texto(texto, tam, negrita=False):
    """Ancho aproximado en mm (metricas de Liberation Sans = Arial)."""
    f = _fuente(negrita)
    if f is None:
        return len(texto) * tam * 0.55
    cmap, met, upm = f
    tot = 0
    for ch in texto:
        g = cmap.get(ord(ch))
        tot += met[g][0] if g in met else upm * 0.55
    return tot * tam / float(upm)


def esc(t):
    return t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


# ------------------------------------------------------------------ vista
class Vista(object):
    """Una vista (frente, espalda o lateral) dibujada en cm de prenda."""

    def __init__(self, clave, titulo, color):
        self.clave = clave
        self.titulo = titulo
        self.color = color
        self.piezas = []      # [id, path, cubre, color]
        self.forro = []       # [id, path]
        self.lineas = []      # (curva, z, ancho) uniones que no son borde de pieza
        self.costuras = []    # (curva, z)
        self.det_lineas = []  # (curva, z, ancho)
        self.det_formas = []  # (id, path, relleno, z)
        self.sombras = []     # (path, z)
        self.guia = []        # curvas cerradas de la zona con forro
        self.zonas = []       # (id, curva, texto, (x, y) cm)
        self.notas = []       # (x, y cm, texto, tam mm)
        self.lineas_dentro = []  # (curva, path limite): uniones que se ven dentro del forro
        self.color_zona = ZONA
        self.color_nota = GUIA_FORRO

    def pieza(self, ident, forma, cubre=False, color=None):
        self.piezas.append([ident, forma, cubre, color])

    def _idx(self, ident):
        for i, p in enumerate(self.piezas):
            if p[0] == ident:
                return i
        raise KeyError(ident)

    def tapa(self, z):
        """Lo que queda encima de la pieza z (para recortar lineas que pasan debajo)."""
        if z is None:
            return None
        i = self._idx(z)
        arriba = [p[1] for p in self.piezas[i + 1:] if p[2]]
        if not arriba:
            return None
        return a_shapely(uni(arriba))

    def visibles(self):
        out = []
        for i, (ident, forma, cubre, color) in enumerate(self.piezas):
            arriba = [p[1] for p in self.piezas[i + 1:] if p[2]]
            vis = dif(forma, uni(arriba)) if arriba else uni([forma])
            out.append((ident, vis, color))
        return out


# ------------------------------------------------------------------ SVG
def f2(v):
    s = "%.2f" % v
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


class Lienzo(object):
    def __init__(self, ox, oy):
        self.ox, self.oy = ox, oy

    def T(self, p):
        return (self.ox + ESCALA * p[0], self.oy + ESCALA * p[1])

    def d_curva(self, c, cerrar_=False):
        a = self.T(c.a)
        out = ["M%s %s" % (f2(a[0]), f2(a[1]))]
        for c1, c2, p in c.segs:
            q1, q2, q3 = self.T(c1), self.T(c2), self.T(p)
            out.append("C%s %s %s %s %s %s" % (f2(q1[0]), f2(q1[1]), f2(q2[0]), f2(q2[1]),
                                               f2(q3[0]), f2(q3[1])))
        if cerrar_:
            out.append("Z")
        return "".join(out)

    def d_path(self, path):
        out = []
        for ini, segs in contornos(path):
            a = self.T(ini)
            out.append("M%s %s" % (f2(a[0]), f2(a[1])))
            p0 = ini
            for tipo, q in segs:
                if tipo == "L":
                    b = self.T(q[0])
                    out.append("L%s %s" % (f2(b[0]), f2(b[1])))
                    p0 = q[0]
                elif tipo == "C":
                    q1, q2, q3 = self.T(q[0]), self.T(q[1]), self.T(q[2])
                    out.append("C%s %s %s %s %s %s" % (f2(q1[0]), f2(q1[1]), f2(q2[0]), f2(q2[1]),
                                                       f2(q3[0]), f2(q3[1])))
                    p0 = q[2]
                else:  # cuadraticas -> cubicas
                    pts = list(q)
                    ctrl = pts[:-1]
                    # descomponer TrueType: puntos implicitos entre controles
                    seq = []
                    for k in range(len(ctrl)):
                        if k < len(ctrl) - 1:
                            seq.append((ctrl[k], lerp(ctrl[k], ctrl[k + 1], 0.5)))
                        else:
                            seq.append((ctrl[k], pts[-1]))
                    for cq, fin in seq:
                        c1 = lerp(p0, cq, 2 / 3.0)
                        c2 = lerp(fin, cq, 2 / 3.0)
                        q1, q2, q3 = self.T(c1), self.T(c2), self.T(fin)
                        out.append("C%s %s %s %s %s %s" % (f2(q1[0]), f2(q1[1]), f2(q2[0]),
                                                           f2(q2[1]), f2(q3[0]), f2(q3[1])))
                        p0 = fin
            out.append("Z")
        return "".join(out)


def bbox_vista(v):
    todo = uni([p[1] for p in v.piezas] + [f[1] for f in v.forro])
    x0, y0, x1, y1 = todo.bounds
    return x0, y0, x1, y1


def svg_vista(v, lz):
    """Devuelve dict capa -> lista de lineas SVG para esta vista."""
    k = v.clave
    capas = dict((c, []) for c in CAPAS)
    vis = v.visibles()

    # forro visible (rellenos)
    if v.forro:
        capas["forro"].append('<g id="forro-%s">' % k)
        for ident, path in v.forro:
            capas["forro"].append('<path id="%s-%s" d="%s" fill="%s"/>' % (k, ident, lz.d_path(path), FORRO))
        capas["forro"].append("</g>")

    # color-prenda: una forma por pieza
    capas["color-prenda"].append('<g id="color-%s">' % k)
    for ident, path, color in vis:
        if vacio(path):
            continue
        capas["color-prenda"].append('<path id="%s-%s" d="%s" fill="%s"/>' % (
            k, ident, lz.d_path(path), color or v.color))
    capas["color-prenda"].append("</g>")

    # sombras: recortadas por dentro de la pieza visible donde caen
    vis_d = dict((i, p) for i, p, _ in vis)
    if v.sombras:
        capas["sombras"].append('<g id="sombras-%s">' % k)
        for n, (forma, z) in enumerate(v.sombras):
            s = inter(forma, vis_d[z]) if z else uni([forma])
            if vacio(s):
                continue
            capas["sombras"].append('<path id="%s-sombra-%d" d="%s" fill="#000000" fill-opacity="0.12"/>' % (
                k, n + 1, lz.d_path(s)))
        capas["sombras"].append("</g>")

    tapas = {}

    def tapa(z):
        if z not in tapas:
            tapas[z] = v.tapa(z)
        return tapas[z]

    # costuras (pespuntes)
    capas["costuras"].append('<g id="costuras-%s" fill="none" stroke="%s" stroke-width="%s" '
                             'stroke-dasharray="%s" stroke-linecap="butt">' % (k, TINTA, W_COSTURA, DASH_COSTURA))
    for c, z in v.costuras:
        for t in recortar(c, tapa(z)):
            capas["costuras"].append('<path d="%s"/>' % lz.d_curva(t))
    capas["costuras"].append("</g>")

    # detalles: formas (ojillos, remaches, etiquetas) y lineas (resorte, presillas)
    capas["detalles"].append('<g id="detalles-%s">' % k)
    for c, z, w in v.det_lineas:
        for t in recortar(c, tapa(z)):
            capas["detalles"].append('<path d="%s" fill="none" stroke="%s" stroke-width="%s" '
                                     'stroke-linecap="round"/>' % (lz.d_curva(t), TINTA, w))
    for ident, path, relleno, w in v.det_formas:
        capas["detalles"].append('<path id="%s-%s" d="%s" fill="%s" stroke="%s" stroke-width="%s" '
                                 'stroke-linejoin="round"/>' % (k, ident, lz.d_path(path), relleno, TINTA, w))
    capas["detalles"].append("</g>")

    # contorno: uniones (cada pieza) + silueta exterior mas gruesa
    capas["contorno"].append('<g id="contorno-%s" fill="none" stroke="%s" stroke-linejoin="round" '
                             'stroke-linecap="round">' % (k, TINTA))
    capas["contorno"].append('<g id="uniones-%s" stroke-width="%s">' % (k, W_UNION))
    for ident, path, _ in vis:
        if vacio(path):
            continue
        capas["contorno"].append('<path d="%s"/>' % lz.d_path(path))
    for ident, path in v.forro:
        capas["contorno"].append('<path d="%s"/>' % lz.d_path(path))
    for c, z, w in v.lineas:
        for t in recortar(c, tapa(z)):
            capas["contorno"].append('<path d="%s"/>' % lz.d_curva(t))
    for c, lim in v.lineas_dentro:
        for t in recortar_dentro(c, a_shapely(lim)):
            capas["contorno"].append('<path d="%s"/>' % lz.d_curva(t))
    capas["contorno"].append("</g>")
    silueta = uni([p for _, p, _ in vis] + [f[1] for f in v.forro])
    capas["contorno"].append('<path id="silueta-%s" d="%s" stroke-width="%s"/>' % (
        k, lz.d_path(silueta), W_SILUETA))
    capas["contorno"].append("</g>")

    # guia del forro interior
    if v.guia:
        capas["forro-guia"].append('<g id="forro-guia-%s" fill="none" stroke="%s" stroke-width="0.35" '
                                   'stroke-dasharray="%s">' % (k, GUIA_FORRO, DASH_GUIA))
        for c in v.guia:
            capas["forro-guia"].append('<path d="%s"/>' % lz.d_curva(c, True))
        capas["forro-guia"].append("</g>")

    # zonas de estampado
    if v.zonas:
        capas["zona-estampado"].append('<g id="zonas-%s">' % k)
        for ident, c, texto, pos in v.zonas:
            capas["zona-estampado"].append('<g id="%s-%s">' % (k, ident))
            capas["zona-estampado"].append(
                '<path d="%s" fill="none" stroke="%s" stroke-width="0.3" stroke-dasharray="%s"/>' % (
                    lz.d_curva(c, True), v.color_zona, DASH_ZONA))
            x, y = lz.T(pos)
            for j, renglon in enumerate(texto.split("\n")):
                capas["zona-estampado"].append(texto_svg(x, y + j * 3.0, renglon, 2.4, v.color_zona))
            capas["zona-estampado"].append("</g>")
        capas["zona-estampado"].append("</g>")
    return capas


def texto_svg(x, y, t, tam, color=TINTA, negrita=False, centro=False):
    if centro:
        x -= ancho_texto(t, tam, negrita) / 2.0
    peso = ' font-weight="bold"' if negrita else ""
    return ('<text x="%s" y="%s" font-family="Arial, Helvetica, sans-serif" font-size="%s"%s '
            'fill="%s">%s</text>' % (f2(x), f2(y), f2(tam), peso, color, esc(t)))


def armar_svg(prenda, vistas, solo=None):
    """SVG con las vistas lado a lado (o una sola si 'solo')."""
    sel = [v for v in vistas if solo is None or v.clave == solo]
    margen = 18.0
    sep = 34.0
    cajas = [bbox_vista(v) for v in sel]
    top_cm = min(c[1] for c in cajas)
    bot_cm = max(c[3] for c in cajas)
    cab = 30.0 if solo is None else 24.0
    pie = 16.0 + (12.0 if solo is None else 8.0)
    alto = cab + (bot_cm - top_cm) * ESCALA + pie
    x = margen
    lienzos = []
    for v, c in zip(sel, cajas):
        ox = x - c[0] * ESCALA
        oy = cab - top_cm * ESCALA
        lienzos.append(Lienzo(ox, oy))
        x += (c[2] - c[0]) * ESCALA + sep
    ancho = x - sep + margen
    ancho = max(ancho, 150.0)
    capas = dict((c, []) for c in CAPAS)
    for v, lz, c in zip(sel, lienzos, cajas):
        partes = svg_vista(v, lz)
        for cap in CAPAS:
            capas[cap].extend(partes[cap])
        # rotulo de la vista, centrado bajo el dibujo
        cx = lz.ox + ESCALA * (c[0] + c[2]) / 2.0
        yb = lz.oy + ESCALA * c[3] + 9.0
        capas["rotulos"].append(texto_svg(cx, yb, v.titulo, 4.2, TINTA, True, True))
        for (nx, ny, t, tam) in v.notas:
            px, py = lz.T((nx, ny))
            capas["rotulos"].append(texto_svg(px, py, t, tam, v.color_nota if t.startswith("Forro") else TINTA))
    # cabecera
    capas["rotulos"].insert(0, texto_svg(margen, 11.0, prenda["titulo"], 6.0, TINTA, True))
    capas["rotulos"].insert(1, texto_svg(margen, 17.5, prenda["sub"], 3.0, "#444444"))
    capas["rotulos"].append(texto_svg(margen, alto - 9.0, prenda["medidas"], 2.8, "#444444"))
    capas["rotulos"].append(texto_svg(
        margen, alto - 4.5,
        "Escala 1:5 (1 cm del dibujo = 5 cm de prenda). Lineas: contorno 0.5 mm, uniones 0.35, "
        "pespunte 0.25 punteado, detalles 0.3. Naranja punteado = forro interior. Azul punteado = zona de estampado.",
        2.3, "#444444"))
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<svg xmlns="http://www.w3.org/2000/svg" version="1.1" width="%smm" height="%smm" '
           'viewBox="0 0 %s %s">' % (f2(ancho), f2(alto), f2(ancho), f2(alto)),
           "<title>%s</title>" % esc(prenda["titulo"])]
    for cap in CAPAS:
        out.append('<g id="%s">' % cap)
        if cap == "rotulos":
            out.append('<g id="rotulos-textos">')
        out.extend(capas[cap])
        if cap == "rotulos":
            out.append("</g>")
        out.append("</g>")
    out.append("</svg>")
    return "\n".join(out) + "\n", ancho, alto


# ====================================================================
#                            PRENDAS DE ARRIBA
# ====================================================================
def manga_plana(S, U, ang, largo, fin_alto, fin_ancho, sisa, puno=True, blusa=0.9):
    """Manga derecha (frente/espalda). Devuelve dict con piezas y lineas.

    S: punto de hombro (caido)   U: punto de axila   ang: grados desde la vertical
    largo: del hombro al final (con puno)   fin_alto/fin_ancho: puno (o dobladillo)
    sisa: curva de S a U (compartida con el cuerpo)
    """
    a = math.radians(ang)
    d = (math.sin(a), math.cos(a))        # a lo largo de la manga
    n = (math.cos(a), -math.sin(a))       # hacia afuera/arriba
    m = (-n[0], -n[1])                    # hacia adentro/abajo
    E1 = ad(S, mu(d, largo))
    out = {}
    if puno:
        B1 = E1
        B2 = ad(E1, mu(m, fin_ancho))
        T1 = ad(rs(E1, mu(d, fin_alto)), mu(n, 0.3))
        T2 = ad(T1, mu(m, fin_ancho + 0.6))
        arriba = sp([S, ad(ad(S, mu(d, (largo - fin_alto) * 0.5)), mu(n, 0.55)),
                     ad(rs(T1, mu(d, 4.5)), mu(n, blusa)), T1])
        # el borde de abajo de la manga arranca en la axila en la direccion de la manga
        medio = ad(lerp(U, T2, 0.5), mu(m, 0.4))
        abajo = sp([U, medio, ad(rs(T2, mu(d, 4.5)), mu(m, blusa)), T2], t0=d)
        union_puno = L(T1, T2)
        borde_fin = L(B1, B2)
        out["puno"] = cerrar(L(T1, T2, B2, B1, T1))
        out["costillas"] = costillas(L(T1, T2), L(B1, B2), 0.85, 0.3, 0.55)
        out["union_fin"] = union_puno
        out["T"] = (T1, T2)
        out["B"] = (B1, B2)
    else:
        B1 = E1
        B2 = ad(E1, mu(m, fin_ancho))
        arriba = sp([S, ad(ad(S, mu(d, largo * 0.5)), mu(n, 0.35)), B1])
        medio = ad(lerp(U, B2, 0.5), mu(m, 0.25))
        abajo = sp([U, medio, B2], t0=d)
        borde_fin = L(B1, B2)
        out["union_fin"] = borde_fin
        out["T"] = (B1, B2)
        out["B"] = (B1, B2)
    out["arriba"] = arriba
    out["abajo"] = abajo
    out["manga"] = cerrar(sisa, abajo, L(abajo.fin, arriba.fin), arriba.rev())
    out["d"], out["n"], out["m"] = d, n, m
    out["borde_fin"] = borde_fin
    return out


def prenda_superior(tipo):
    if tipo == "sudadera-gorro":
        p = dict(W=32.0, Lg=72.0, rib=7.0, Wb=29.8, nh=12.5, nhy=0.6, nd=12.0, S=(35.0, 7.4),
                 U=(32.0, 35.0), ang=31.0, manga=53.0, puno=7.0, puno_w=11.0, bd=2.5)
    elif tipo == "sudadera":
        p = dict(W=32.0, Lg=71.0, rib=7.0, Wb=29.8, nh=9.8, nhy=0.4, nd=9.5, S=(35.0, 7.4),
                 U=(32.0, 35.0), ang=31.0, manga=53.0, puno=7.0, puno_w=11.0, bd=2.4, cuello=2.2)
    else:  # playera
        p = dict(W=30.0, Lg=74.0, rib=0.0, Wb=30.0, nh=9.8, nhy=0.4, nd=10.0, S=(31.0, 5.0),
                 U=(30.0, 27.0), ang=57.0, manga=25.0, puno=2.4, puno_w=21.0, bd=2.3, cuello=2.0)
    color = GRIS
    vistas = [frente_superior(tipo, p, color), espalda_superior(tipo, p, color),
              lateral_superior(tipo, p, color)]
    return vistas


def mitad_cuerpo(p, cuello, y_hem):
    """Mitad derecha del cuerpo (desde el centro del cuello hasta el centro del bajo)."""
    S, U, W = p["S"], p["U"], p["W"]
    HPS = cuello.fin
    hombro = sp([HPS, lerp(HPS, S, 0.5), S])
    hombro = L(HPS, S) if True else hombro
    sisa = sp([S, ad(lerp(S, U, 0.5), (0.35, 0)), U])
    hb = (p["Wb"] + 0.7, y_hem) if p["rib"] else (W, y_hem)
    if p["rib"]:
        lado = sp([U, (W, U[1] + 12), (W, y_hem - 6.5), (W - 0.15, y_hem - 3.0), hb], t0=(0, 1))
    else:
        lado = sp([U, (W, U[1] + 14), (W, y_hem)], t0=(0.05, 1), t1=(0, 1))
    bajo = L(hb, (0, y_hem))
    mitad = cerrar(cuello, hombro, sisa, lado, bajo)
    return mitad, sisa, lado, hombro, hb


def frente_superior(tipo, p, color):
    v = Vista("frente", "FRENTE", color)
    W, Lg, rib = p["W"], p["Lg"], p["rib"]
    y_hem = Lg - rib if rib else Lg
    nh, nhy, nd = p["nh"], p["nhy"], p["nd"]
    cuello = sp([(0, nd), (nh * 0.62, nd * 0.72), (nh, nhy)], t0=(1, 0), t1=(0.55, -1))
    mitad, sisa, lado, hombro, hb = mitad_cuerpo(p, cuello, y_hem)
    v.pieza("cuerpo-frente", simetrica(mitad))
    mg = manga_plana(p["S"], p["U"], p["ang"], p["manga"], p["puno"], p["puno_w"], sisa,
                     puno=bool(rib))
    v.pieza("manga-der", mg["manga"])
    v.pieza("manga-izq", mx(mg["manga"]))
    if rib:
        v.pieza("puno-der", mg["puno"])
        v.pieza("puno-izq", mx(mg["puno"]))
        bajo_rib = simetrica(cerrar(L((0, y_hem), hb, (p["Wb"], Lg), (0, Lg))))
        v.pieza("resorte-bajo", bajo_rib)
    _detalles_cuerpo(v, p, mg, sisa, lado, hombro, hb, y_hem, frente=True)

    if tipo == "sudadera-gorro":
        _gorro_frente(v, p)
        _canguro(v, p, y_hem)
    else:
        _cuello_redondo_frente(v, p, cuello, tipo)

    # guia del forro: cuerpo central, de la union del cuello al bajo, entre sisas
    _guia_forro(v, p, y_hem, frente=True)
    # zonas de estampado
    if tipo == "sudadera-gorro":
        v.zonas.append(("zona-pecho-centro", caja(-14, 15.5, 28, 26),
                        "Pecho centro 28 x 26 cm\n(arriba de la bolsa)", (-13.4, 37.6)))
    else:
        top = p["nd"] + 4.5
        v.zonas.append(("zona-pecho-centro", caja(-14, top, 28, 35), "Pecho centro 28 x 35 cm",
                        (-13.4, top + 33.6)))
    v.zonas.append(("zona-pecho-izquierdo", caja(8.0, p["nd"] + 5.5, 10, 10),
                    "Pecho izq.\n10 x 10 cm", (8.5, p["nd"] + 8.2)))
    return v


def _detalles_cuerpo(v, p, mg, sisa, lado, hombro, hb, y_hem, frente=True):
    """Costuras y sombras comunes a frente y espalda."""
    rib = p["rib"]
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else (lambda c: mx(c))
        lado_m = "der" if s == 1 else "izq"
        # sisa: pespunte de una aguja del lado del cuerpo
        v.costuras.append((f(paralela(sisa, -COST)), "cuerpo-" + v.clave))
        # hombro
        v.costuras.append((f(paralela(hombro, COST, 0.12, 1.0)), "cuerpo-" + v.clave))
        if rib:
            # puno: aguja doble del lado de la manga
            T1, T2 = mg["T"]
            uf = L(T1, T2)
            v.costuras.append((f(paralela(uf, COST, 0.03, 0.97)), "manga-" + lado_m))
            v.costuras.append((f(paralela(uf, COST + GEMELA, 0.03, 0.97)), "manga-" + lado_m))
            for c in mg["costillas"]:
                v.det_lineas.append((f(c), "puno-" + lado_m, W_RIB))
            # sombra de la blusa de la manga sobre el puno
            T1, T2 = mg["T"]
            d = mg["d"]
            esp = [lerp(T1, T2, 0.12), ad(lerp(T1, T2, 0.5), mu(d, -0.15)), lerp(T1, T2, 0.88)]
            v.sombras.append((f(media_luna(esp, 1.3, lado=1)), "manga-" + lado_m))
        else:
            B1, B2 = mg["B"]
            fin = L(B1, B2)
            v.costuras.append((f(paralela(fin, (p["puno"] - 0.3), 0.02, 0.98)), "manga-" + lado_m))
            v.costuras.append((f(paralela(fin, (p["puno"] - 0.3 - GEMELA), 0.02, 0.98)), "manga-" + lado_m))
        # sombra de la axila (pliegue en la manga junto a la sisa) y doblez del codo
        d, n, m = mg["d"], mg["n"], mg["m"]
        U = p["U"]
        if rib:
            esp = [ad(U, mu(d, 1.0)), ad(ad(U, mu(d, 8)), mu(n, 2.4)), ad(ad(U, mu(d, 15)), mu(n, 3.0))]
            v.sombras.append((f(media_luna(esp, 1.5, lado=1)), "manga-" + lado_m))
            # dos pliegues suaves a la altura del codo, saliendo del borde de abajo
            for frac, largo_p, grosor in ((0.42, 0.5, 0.55), (0.57, 0.33, 0.4)):
                a0 = punto_en(mg["abajo"], frac)
                ancho_m = abs((a0[0] - p["S"][0]) * n[0] + (a0[1] - p["S"][1]) * n[1])
                b0 = ad(ad(a0, mu(n, ancho_m * largo_p)), mu(d, -1.2))
                medio = ad(lerp(a0, b0, 0.5), mu(d, 0.25))
                v.sombras.append((f(media_luna([ad(a0, mu(n, 0.2)), medio, b0], grosor, lado=1)),
                                  "manga-" + lado_m))
        else:
            esp = [ad(U, mu(d, 0.6)), ad(ad(U, mu(d, 5.5)), mu(n, 2.0)), ad(ad(U, mu(d, 10)), mu(n, 2.2))]
            v.sombras.append((f(media_luna(esp, 1.2, lado=1)), "manga-" + lado_m))
        # sombra del costado (cuerpo, junto a la axila hacia abajo)
        W = p["W"]
        esp3 = [(W - 0.3, U[1] + 2), (W - 2.2, U[1] + 14), (W - 1.0, y_hem - 6)]
        v.sombras.append((f(media_luna(esp3, 1.7, lado=1)), "cuerpo-" + v.clave))
    if rib:
        # bajo: aguja doble sobre el cuerpo y rayas del resorte
        bajo = L((-hb[0], y_hem), (hb[0], y_hem))
        v.costuras.append((paralela(bajo, -COST, 0.01, 0.99), "cuerpo-" + v.clave))
        v.costuras.append((paralela(bajo, -(COST + GEMELA), 0.01, 0.99), "cuerpo-" + v.clave))
        arriba = L((-hb[0], y_hem), (hb[0], y_hem))
        abajo = L((-p["Wb"], p["Lg"]), (p["Wb"], p["Lg"]))
        for c in costillas(arriba, abajo, 0.9, 0.35, 0.7):
            v.det_lineas.append((c, "resorte-bajo", W_RIB))
        # blusa del cuerpo sobre el resorte
        for s in (1, -1):
            esp = [(s * 4, y_hem - 0.1), (s * 15, y_hem - 0.6), (s * 27, y_hem - 0.1)]
            v.sombras.append((media_luna(esp, 1.4, lado=-s), "cuerpo-" + v.clave))
    else:
        bajo = L((-p["W"], y_hem), (p["W"], y_hem))
        v.costuras.append((paralela(bajo, -(p["bd"] - 0.3), 0.004, 0.996), "cuerpo-" + v.clave))
        v.costuras.append((paralela(bajo, -(p["bd"] - 0.3 - GEMELA), 0.004, 0.996), "cuerpo-" + v.clave))


def _guia_forro(v, p, y_hem, frente=True):
    S, U, W = p["S"], p["U"], p["W"]
    top = (p["nd"] + 2.2) if frente else (p["bd"] + 2.2)
    if p.get("gorro") and frente:
        top = p["nd"] + 1.5
    hombro_y = p["nhy"] + 2.2
    x_sisa = S[0] - 2.2
    y_fin = y_hem - (1.5 if p["rib"] else p["bd"] + 1.2)
    mitad = cerrar(sp([(0, top), (p["nh"] * 0.6, top * 0.62 + 0.9), (p["nh"] + 0.6, hombro_y + 0.5)],
                      t0=(1, 0)),
                   L((p["nh"] + 0.6, hombro_y + 0.5), (x_sisa, S[1] + 2.0)),
                   sp([(x_sisa, S[1] + 2.0), (x_sisa - 0.6, (S[1] + U[1]) / 2), (W - 2.0, U[1] + 2.0)]),
                   L((W - 2.0, U[1] + 2.0), (W - 2.0, y_fin), (0, y_fin)))
    v.guia.append(simetrica(mitad))
    v.notas.append((-8.5, y_fin - 1.6, "Forro interior (cuerpo central)", 2.6))


def _cuello_redondo_frente(v, p, cuello, tipo):
    """Resorte del cuello, interior de espalda y forro visible por la abertura."""
    nh, nhy, nd, bd, cw = p["nh"], p["nhy"], p["nd"], p["bd"], p["cuello"]
    libre_x = nh - cw * 1.05
    # borde libre del frente (por dentro del resorte)
    libre = sp([(0, nd - cw), (libre_x * 0.6, (nd - cw) * 0.66), (libre_x, -0.15)], t0=(1, 0), t1=(0.45, -1))
    # borde libre de la espalda (arriba) visto por la abertura
    libre_esp = sp([(0, 0.35), (libre_x * 0.6, 0.18), (libre_x, -0.15)], t0=(1, 0))
    # costura interior de la espalda (union resorte-cuerpo), vista por dentro
    union_esp = sp([(0, bd), (libre_x * 0.55, bd * 0.8), (nh, nhy - 0.1)], t0=(1, 0))
    banda = cerrar(libre, L(libre.fin, cuello.fin), cuello.rev())
    v.pieza("cuello", simetrica(banda), cubre=True)
    abertura = simetrica(cerrar(libre_esp, libre.rev()))
    zona_union = simetrica(cerrar(L((0, -1.0), (nh + 1, -1.0)), L((nh + 1, -1.0), (nh + 1, nhy - 0.1)),
                                  union_esp.rev()))
    resorte_int = inter(abertura, zona_union)
    forro_vis = dif(abertura, zona_union)
    v.forro.append(("forro-cuello-espalda", forro_vis))
    # el resorte de la espalda por dentro va al fondo, debajo del cuerpo
    v.piezas.insert(0, ["cuello-interior", resorte_int, False, None])
    # rayas del resorte (frente e interior de espalda)
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        for c in costillas(f(libre), f(cuello), 0.75, 0.25, 0.7):
            v.det_lineas.append((c, "cuello", W_RIB))
        v.costuras.append((f(paralela(cuello, -COST, 0.0, 0.93)), "cuerpo-frente"))
        v.costuras.append((f(paralela(cuello, -(COST + GEMELA), 0.0, 0.92)), "cuerpo-frente"))
        for c in costillas(f(libre_esp), f(union_esp), 0.75, 0.2, 1.2):
            v.det_lineas.append((c, "cuello-interior", W_RIB))
    # etiqueta interior de la espalda
    v.det_formas.append(("etiqueta", caja(-2.2, bd + 0.15, 4.4, 2.2).pathops(), "#f2f2f2", W_DETALLE))
    if tipo == "sudadera":
        # V de resorte en el centro del cuello
        y0 = nd - 0.2
        vv = L((-1.9, y0 - 0.25), (1.9, y0 - 0.25), (0, y0 + 3.4), (-1.9, y0 - 0.25))
        v.pieza("v-cuello", vv, cubre=True)
        v.det_lineas.append((L((-0.75, y0 + 0.45), (0, y0 + 1.95)), None, W_RIB))
        v.det_lineas.append((L((0.75, y0 + 0.45), (0, y0 + 1.95)), None, W_RIB))
        v.costuras.append((L((-2.55, y0 + 0.15), (-0.45, y0 + 3.55)), "cuerpo-frente"))
        v.costuras.append((L((2.55, y0 + 0.15), (0.45, y0 + 3.55)), "cuerpo-frente"))


def _gorro_puntos():
    """Silueta y aberturas del gorro (vista de frente, mitad derecha)."""
    sil = sp([(0, -36.0), (7.8, -34.6), (12.6, -28.8), (14.6, -19.0), (14.2, -9.5), (13.0, -2.6), (12.5, 0.6)],
             t0=(1, 0))
    vista_ext = sp([(0, 12.0), (3.4, 6.2), (8.2, -2.4), (10.8, -13.0), (10.3, -23.5), (7.0, -30.4), (0, -32.8)],
                   t1=(-1, 0))
    abertura = sp([(0, 12.0), (2.2, 7.6), (6.4, -0.8), (8.3, -12.2), (7.8, -21.8), (5.0, -27.4), (0, -29.4)],
                  t1=(-1, 0))
    return sil, vista_ext, abertura


def _gorro_frente(v, p):
    sil, vista_ext, abertura = _gorro_puntos()
    nh, nhy, nd = p["nh"], p["nhy"], p["nd"]
    cuello = sp([(0, nd), (nh * 0.62, nd * 0.72), (nh, nhy)], t0=(1, 0), t1=(0.55, -1))
    R_sil = simetrica(cuello + sil.rev())
    R_ext = vista_ext + mx(vista_ext).rev()
    R_ab = abertura + mx(abertura).rev()
    gorro = dif(R_sil, R_ext)
    vista = dif(R_ext, R_ab)
    v.forro.append(("forro-gorro", R_ab.pathops()))
    v.pieza("gorro", gorro, cubre=True)
    v.pieza("gorro-orilla", vista, cubre=True)
    # dentro del gorro (se ve el forro): union del gorro con la espalda y del panel central
    lim = R_ab.pathops()
    v.lineas_dentro.append((sp([(-9.0, 2.2), (0, 4.6), (9.0, 2.2)]), lim))
    for s_ in (1, -1):
        v.lineas_dentro.append((sp([(s_ * 3.6, -31.0), (s_ * 4.4, -18.0), (s_ * 4.6, -6.0), (s_ * 4.3, 4.2)]), lim))
    # volumen del gorro por fuera, junto a la orilla
    v.sombras.append((media_luna([(10.9, -2.0), (12.0, -14.0), (9.6, -27.5)], 1.5, lado=1), "gorro"))
    v.sombras.append((media_luna([(-10.9, -2.0), (-12.0, -14.0), (-9.6, -27.5)], 1.5, lado=-1), "gorro"))
    # pespunte de la orilla (vista) y de la union del gorro al cuerpo
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        v.costuras.append((f(paralela(vista_ext, -COST, 0.12, 1.0)), "gorro-orilla"))
        v.costuras.append((f(paralela(cuello, -COST, 0.0, 0.97)), "cuerpo-frente"))
        # sombra bajo el gorro sobre el pecho
    # ojillos y cordones
    for s in (1, -1):
        ex, ey = s * 6.7, 0.6
        v.det_formas.append(("ojillo-" + ("der" if s > 0 else "izq"), circulo((ex, ey), 0.62).pathops(),
                             METAL_CLARO, W_DETALLE))
        v.det_formas.append(("ojillo-int-" + ("der" if s > 0 else "izq"), circulo((ex, ey), 0.27).pathops(),
                             FORRO, 0.15))
    for s in (1, -1):
        lado_m = "der" if s > 0 else "izq"
        espina = [(s * 6.7, 1.3), (s * 6.0, 9.0), (s * 5.3, 18.0), (s * 5.6, 26.5)]
        c = sp(espina)
        a = paralela(c, 0.42)
        b = paralela(c, -0.42)
        cordon = cerrar(a, L(a.fin, b.fin), b.rev())
        v.pieza("cordon-" + lado_m, cordon, cubre=True)
        # puntera (agujeta)
        fin = punto_en(c, 1.0)
        t = un(rs(fin, punto_en(c, 0.97)))
        nn = (-t[1], t[0])
        p1 = ad(fin, mu(nn, 0.5))
        p2 = ad(fin, mu(nn, -0.5))
        p3 = ad(p2, mu(t, 3.0))
        p4 = ad(p1, mu(t, 3.0))
        v.pieza("puntera-" + lado_m, cerrar(sp([p1, p4]), sp([p4, ad(lerp(p4, p3, 0.5), mu(t, 0.35)), p3]),
                                            L(p3, p2), L(p2, p1)), cubre=True, color="#2a2a2a")


def _canguro(v, p, y_hem):
    top = 43.0
    mitad = cerrar(L((0, top), (11.2, top)),
                   sp([(11.2, top), (12.4, top + 6.5), (15.0, top + 11.6), (18.6, top + 14.0)], t0=(0.12, 1)),
                   L((18.6, top + 14.0), (18.9, y_hem)), L((18.9, y_hem), (0, y_hem)))
    v.pieza("bolsa-canguro", simetrica(mitad), cubre=True)
    abertura = sp([(11.2, top), (12.4, top + 6.5), (15.0, top + 11.6), (18.6, top + 14.0)], t0=(0.12, 1))
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        v.costuras.append((f(paralela(abertura, -COST, 0.02, 0.98)), "bolsa-canguro"))
        v.costuras.append((f(paralela(abertura, -(COST + GEMELA), 0.03, 0.97)), "bolsa-canguro"))
        v.costuras.append((f(paralela(L((18.6, top + 14.0), (18.9, y_hem)), COST, 0.05, 0.92)), "bolsa-canguro"))
        # sombra de profundidad en la abertura (sobre el cuerpo, detras de la bolsa)
        v.sombras.append((f(media_luna([(11.4, top + 0.6), (13.9, top + 8.0), (18.4, top + 13.6)], 1.2,
                                       lado=-1)), "bolsa-canguro"))
        # presillas (remates) en las esquinas de la abertura
        v.det_lineas.append((f(L((10.6, top + 0.5), (11.9, top + 0.5))), None, W_DETALLE))
        v.det_lineas.append((f(L((18.0, top + 14.2), (19.4, top + 13.9))), None, W_DETALLE))
    v.costuras.append((L((-11.0, top + COST), (11.0, top + COST)), "bolsa-canguro"))
    v.costuras.append((L((-11.0, top + COST + GEMELA), (11.0, top + COST + GEMELA)), "bolsa-canguro"))
    v.sombras.append((media_luna([(-10.5, y_hem - 0.2), (0, y_hem - 1.2), (10.5, y_hem - 0.2)], 1.2, lado=1),
                      "bolsa-canguro"))


def espalda_superior(tipo, p, color):
    v = Vista("espalda", "ESPALDA", color)
    W, Lg, rib = p["W"], p["Lg"], p["rib"]
    y_hem = Lg - rib if rib else Lg
    nh, nhy, bd = p["nh"], p["nhy"], p["bd"]
    cuello = sp([(0, bd), (nh * 0.6, bd * 0.8), (nh, nhy)], t0=(1, 0))
    mitad, sisa, lado, hombro, hb = mitad_cuerpo(p, cuello, y_hem)
    v.pieza("cuerpo-espalda", simetrica(mitad))
    mg = manga_plana(p["S"], p["U"], p["ang"], p["manga"], p["puno"], p["puno_w"], sisa, puno=bool(rib))
    # en la espalda la manga derecha de la prenda queda a la derecha del dibujo
    v.pieza("manga-der", mg["manga"])
    v.pieza("manga-izq", mx(mg["manga"]))
    if rib:
        v.pieza("puno-der", mg["puno"])
        v.pieza("puno-izq", mx(mg["puno"]))
        v.pieza("resorte-bajo", simetrica(cerrar(L((0, y_hem), hb, (p["Wb"], Lg), (0, Lg)))))
    _detalles_cuerpo(v, p, mg, sisa, lado, hombro, hb, y_hem, frente=False)
    if tipo == "sudadera-gorro":
        sil, _, _ = _gorro_puntos()
        v.pieza("gorro", simetrica(cuello + sil.rev()), cubre=True)
        # panel central del gorro (3 piezas)
        for s in (1, -1):
            c = sp([(s * 4.2, -35.6), (s * 4.5, -24.0), (s * 4.75, -10.0), (s * 4.8, bd - 0.05)])
            v.lineas.append((c, "gorro", W_UNION))
            v.costuras.append((paralela(c, COST * s), "gorro"))
            v.costuras.append((paralela(c, (COST + GEMELA) * s), "gorro"))
        v.costuras.append((paralela(cuello, -COST, 0.0, 0.97), "cuerpo-espalda"))
        v.costuras.append((mx(paralela(cuello, -COST, 0.0, 0.97)), "cuerpo-espalda"))
        # sombras del gorro: volumen a los lados y sombra que proyecta sobre la espalda
        v.sombras.append((media_luna([(12.4, -2.0), (14.2, -14.0), (11.5, -29.5)], 2.4, lado=1), "gorro"))
        v.sombras.append((media_luna([(-12.4, -2.0), (-14.2, -14.0), (-11.5, -29.5)], 2.4, lado=-1), "gorro"))
        v.sombras.append((media_luna([(-10.5, 1.2), (0, bd + 0.1), (10.5, 1.2)], 2.2, lado=1), "cuerpo-espalda"))
    else:
        cw = p["cuello"]
        libre_x = nh - cw * 1.05
        libre = sp([(0, bd - cw), (libre_x * 0.6, bd - cw - 0.15), (libre_x, -0.15)], t0=(1, 0))
        banda = cerrar(libre, L(libre.fin, cuello.fin), cuello.rev())
        v.pieza("cuello", simetrica(banda), cubre=True)
        for s in (1, -1):
            f = (lambda c: c) if s == 1 else mx
            for c in costillas(f(libre), f(cuello), 0.75, 0.25, 0.8):
                v.det_lineas.append((c, "cuello", W_RIB))
            v.costuras.append((f(paralela(cuello, -COST, 0.0, 0.94)), "cuerpo-espalda"))
            v.costuras.append((f(paralela(cuello, -(COST + GEMELA), 0.0, 0.93)), "cuerpo-espalda"))
    _guia_forro(v, p, y_hem, frente=False)
    top = (bd + 7.0) if tipo != "sudadera-gorro" else 9.0
    v.zonas.append(("zona-espalda", caja(-15, top, 30, 38), "Espalda 30 x 38 cm", (-14.4, top + 2.6)))
    return v


def lateral_superior(tipo, p, color):
    """Perfil izquierdo de la prenda: el frente queda a la izquierda del dibujo."""
    v = Vista("lateral", "LATERAL", color)
    Lg, rib = p["Lg"], p["rib"]
    y_hem = Lg - rib if rib else Lg
    D = 14.0 if tipo != "playera" else 13.0     # medio fondo del cuerpo de perfil
    nd, bd = p["nd"], p["bd"]
    fx, bx = -D, D
    gorro = tipo == "sudadera-gorro"
    # cuello visto de lado: del centro del frente (abajo) al centro de la espalda (arriba)
    cuello_f = (-9.6, 10.6) if gorro else (-8.6, nd - 1.4)
    cuello_b = (9.2, 5.0) if gorro else (6.4, bd - 0.5)
    union = sp([cuello_f, lerp(cuello_f, cuello_b, 0.45), cuello_b])
    union = sp([cuello_f, ad(lerp(cuello_f, cuello_b, 0.5), (-0.6, -0.9)), cuello_b])
    cuerpo = cerrar(
        union.rev(),
        sp([cuello_f, (fx + 2.6, cuello_f[1] + 3.2), (fx + 0.2, cuello_f[1] + 10.0), (fx, 32.0), (fx, y_hem)],
           t1=(0, 1)),
        L((fx, y_hem), (bx, y_hem)),
        sp([(bx, y_hem), (bx + 0.1, 32.0), (bx - 0.3, 12.0), (bx - 3.0, cuello_b[1] + 2.0), cuello_b], t0=(0, -1)))
    v.pieza("cuerpo", cuerpo)
    if rib:
        v.pieza("resorte-bajo", cerrar(L((fx, y_hem), (bx, y_hem), (bx - 0.9, Lg), (fx + 0.9, Lg), (fx, y_hem))))
        for c in costillas(L((fx, y_hem), (bx, y_hem)), L((fx + 0.9, Lg), (bx - 0.9, Lg)), 0.9, 0.35, 0.8):
            v.det_lineas.append((c, "resorte-bajo", W_RIB))
        v.costuras.append((L((fx + 0.3, y_hem - COST), (bx - 0.3, y_hem - COST)), "cuerpo"))
        v.costuras.append((L((fx + 0.3, y_hem - COST - GEMELA), (bx - 0.3, y_hem - COST - GEMELA)), "cuerpo"))
    else:
        for dd in (p["bd"] - 0.3, p["bd"] - 0.3 - GEMELA):
            v.costuras.append((L((fx + 0.2, y_hem - dd), (bx - 0.2, y_hem - dd)), "cuerpo"))
    # costura de costado (se ve abajo de la manga)
    v.lineas.append((L((0.8, p["U"][1] - 6), (0.8, y_hem)), "cuerpo", W_UNION))

    if gorro:
        top = 43.0
        ab = sp([(fx + 0.05, top), (fx + 1.4, top + 5.0), (fx + 2.6, top + 10.0)])
        bolsa = cerrar(ab, L((fx + 2.6, top + 10.0), (fx + 2.7, y_hem), (fx, y_hem), (fx, top)))
        v.pieza("bolsa-canguro", bolsa, cubre=True)
        v.sombras.append((media_luna([(fx + 0.3, top + 0.8), (fx + 1.5, top + 5.4), (fx + 2.5, top + 9.6)],
                                     0.8, lado=1), "cuerpo"))

    # manga colgando delante del cuerpo (hombro caido: la union queda abajo del hombro)
    if rib:
        sx0, sx1, sy = -7.6, 8.6, 15.5
        cuff_t, cuff_t2 = (-6.9, 57.6), (1.5, 57.8)
        cuff_b, cuff_b2 = (-6.6, 64.6), (1.2, 64.7)
        frente_m = sp([(sx0, sy), (-8.6, 27.0), (-8.9, 40.0), (-8.3, 51.0), (-7.4, 55.8), cuff_t], t0=(-0.12, 1))
        atras_m = sp([(sx1, sy), (8.5, 27.0), (7.0, 40.0), (3.9, 51.0), (2.3, 55.6), cuff_t2], t0=(0, 1))
        sisa_m = sp([(sx0, sy), (-4.6, 11.0), (0.6, 9.6), (5.4, 10.8), (sx1, sy)])
        v.pieza("manga", cerrar(sisa_m, atras_m, L(cuff_t2, cuff_t), frente_m.rev()), cubre=True)
        v.pieza("puno", cerrar(L(cuff_t, cuff_t2, cuff_b2, cuff_b, cuff_t)), cubre=True)
        for c in costillas(L(cuff_t, cuff_t2), L(cuff_b, cuff_b2), 0.85, 0.3, 0.5):
            v.det_lineas.append((c, "puno", W_RIB))
        uf = L(cuff_t, cuff_t2)
        v.costuras.append((paralela(uf, -COST, 0.04, 0.96), "manga"))
        v.costuras.append((paralela(uf, -(COST + GEMELA), 0.05, 0.95), "manga"))
        v.costuras.append((paralela(sisa_m, -COST, 0.03, 0.97), "cuerpo"))
        # volumen de la manga y pliegues del codo
        v.sombras.append((media_luna([(7.8, 18.0), (6.6, 34.0), (3.0, 53.0)], 1.5, lado=1), "manga"))
        v.sombras.append((media_luna([(-8.4, 36.5), (-5.6, 38.6), (-2.6, 38.4)], 0.7, lado=-1), "manga"))
        v.sombras.append((media_luna([(-8.5, 41.5), (-6.0, 43.0), (-3.8, 42.6)], 0.5, lado=-1), "manga"))
        v.sombras.append((media_luna([(-7.0, 56.6), (-2.8, 57.2), (1.2, 56.9)], 0.9, lado=1), "manga"))
        v.zonas.append(("zona-manga", caja(-5.0, 18.5, 8, 30), "Manga\n8 x 30 cm", (-4.6, 21.1)))
    else:
        sy = 14.0
        sisa_m = sp([(-9.0, sy), (-4.8, 9.6), (0.6, 8.6), (5.8, 9.4), (9.8, sy)])
        fin_f, fin_b = (-11.0, 31.0), (8.9, 29.0)
        borde = sp([fin_f, (-1.2, 30.6), fin_b])
        frente_m = sp([(-9.0, sy), (-10.1, 22.0), fin_f], t0=(-0.1, 1))
        atras_m = sp([(9.8, sy), (9.6, 21.0), fin_b], t0=(0, 1))
        v.pieza("manga", cerrar(sisa_m, atras_m, borde.rev(), frente_m.rev()), cubre=True)
        for dd in (p["puno"] - 0.3, p["puno"] - 0.3 - GEMELA):
            v.costuras.append((paralela(borde, -dd, 0.03, 0.94), "manga"))
        v.costuras.append((paralela(sisa_m, -COST, 0.03, 0.97), "cuerpo"))
        v.sombras.append((media_luna([(8.4, 16.0), (6.4, 22.0), (3.6, 29.0)], 1.3, lado=1), "manga"))
        v.zonas.append(("zona-manga", caja(-5.0, 15.0, 8, 10), "Manga\n8 x 10 cm", (-4.6, 17.5)))

    if gorro:
        perfil = [cuello_f, (-11.3, 3.0), (-12.4, -8.0), (-11.6, -20.0), (-8.2, -29.0), (-1.8, -34.4),
                  (5.4, -35.0), (11.4, -30.6), (14.5, -21.5), (15.0, -11.0), (13.4, -2.4), (10.0, 3.8)]
        g_ext = sp(perfil + [cuello_b], t1=(-1, 0.45))
        v.pieza("gorro", cerrar(g_ext, union.rev()), cubre=True)
        frente_g = sp(perfil[:7], t1=(1, -0.05))
        # orilla (vista) de 2.6 cm que se adelgaza hasta cero en la coronilla
        pts = []
        for i in range(41):
            s_ = i / 40.0
            q = punto_en(frente_g, s_)
            t = tangente_en(frente_g, s_)
            n = (-t[1], t[0])
            ancho = 2.6 if s_ < 0.7 else 2.6 * max(0.0, 1 - (s_ - 0.7) / 0.3) ** 1.4
            ancho *= min(1.0, 0.3 + s_ / 0.08 * 0.7)
            pts.append(ad(q, mu(n, ancho)))
        interior = ajustar(pts, 1.4)
        v.pieza("gorro-orilla", cerrar(frente_g, interior.rev()), cubre=True)
        panel = sp([(-4.6, -28.4), (2.6, -31.0), (9.0, -27.6), (11.6, -19.0), (11.8, -9.0), (10.4, -0.6),
                    (8.2, 4.9)])
        v.lineas.append((panel, "gorro", W_UNION))
        v.costuras.append((paralela(panel, -COST), "gorro"))
        v.costuras.append((paralela(panel, -(COST + GEMELA)), "gorro"))
        v.costuras.append((paralela(frente_g, 2.6 + COST, 0.03, 0.68), "gorro"))
        v.sombras.append((media_luna([(-9.0, 2.0), (-9.6, -12.0), (-5.6, -24.5)], 2.0, lado=-1), "gorro"))
        v.sombras.append((media_luna([(13.2, -4.0), (14.0, -14.0), (12.0, -26.0)], 1.6, lado=1), "gorro"))
        # ojillo en la orilla y cordon que sale hacia el frente
        v.det_formas.append(("ojillo", circulo((-10.2, 6.4), 0.55).pathops(), METAL_CLARO, W_DETALLE))
        c = sp([(-10.4, 6.9), (-12.4, 12.0), (-14.0, 19.0), (-14.5, 26.5)])
        a_ = paralela(c, 0.42)
        b_ = paralela(c, -0.42)
        v.pieza("cordon", cerrar(a_, L(a_.fin, b_.fin), b_.rev()), cubre=True)
        fin = punto_en(c, 1.0)
        t = un(rs(fin, punto_en(c, 0.97)))
        nn = (-t[1], t[0])
        p1, p2 = ad(fin, mu(nn, 0.5)), ad(fin, mu(nn, -0.5))
        v.pieza("puntera", cerrar(L(p1, ad(p1, mu(t, 3.0)), ad(p2, mu(t, 3.0)), p2, p1)), cubre=True,
                color="#2a2a2a")
    else:
        # cuello de resorte: banda que sube desde la union, del frente a la espalda
        cw = p["cuello"]
        nup = un((0.22, -1.0))     # el resorte sube casi vertical
        libre = union.tf(lambda q: ad(q, mu(nup, cw)))
        v.pieza("cuello", cerrar(union, L(cuello_b, libre.fin), libre.rev(), L(libre.a, cuello_f)), cubre=True)
        for c in costillas(union, libre, 0.75, 0.2, 0.6):
            v.det_lineas.append((c, "cuello", W_RIB))
        v.costuras.append((paralela(union, -COST, 0.04, 0.96), "cuerpo"))
        # por la abertura se ve el interior del cuello de la espalda (forro)
        lente = cerrar(libre, sp([libre.fin, ad(lerp(libre.a, libre.fin, 0.55), mu(nup, 1.3)), libre.a]))
        v.forro.append(("forro-cuello", lente.pathops()))
    # sombra del costado del cuerpo (detras de la manga)
    v.sombras.append((media_luna([(bx - 0.2, 16.0), (bx - 2.0, 38.0), (bx - 0.4, y_hem - 4.0)], 1.6, lado=1),
                      "cuerpo"))
    return v


# ====================================================================
#                                 JEANS
# ====================================================================
def prenda_jeans():
    return [jeans_frente(), jeans_espalda(), jeans_lateral()]


def _pierna_der():
    """Mitad derecha del jean plano (de la pretina al dobladillo).

    Baggy: el costado baja casi recto desde la esquina de la pretina y se abre
    poco a poco hasta un bajo ancho; la entrepierna es casi recta.
    """
    exterior = sp([(21.7, 4.0), (23.9, 12.0), (25.9, 22.0), (27.9, 34.0), (30.3, 52.0), (32.6, 80.0),
                   (34.4, 112.5)], t0=(0.27, 1))
    dobladillo = sp([(34.4, 112.5), (21.4, 113.0), (8.4, 113.1)])
    interior = sp([(8.4, 113.1), (4.4, 72.0), (1.5, 38.6), (0.0, 34.5)], t1=(-0.5, -1))
    centro = L((0.0, 34.5), (0.0, 4.0))
    pierna = cerrar(L((0.0, 4.0), (21.7, 4.0)), exterior, dobladillo, interior, centro)
    return pierna, exterior, dobladillo, interior


def _presilla(v, x, y0=-0.6, y1=4.7, w=1.25, ident="presilla"):
    v.pieza(ident, cerrar(L((x - w / 2, y0), (x + w / 2, y0), (x + w / 2, y1), (x - w / 2, y1), (x - w / 2, y0))),
            cubre=True)
    v.det_lineas.append((L((x - w / 2 + 0.2, y0 + 0.55), (x + w / 2 - 0.2, y0 + 0.55)), None, W_DETALLE))
    v.det_lineas.append((L((x - w / 2 + 0.2, y1 - 0.55), (x + w / 2 - 0.2, y1 - 0.55)), None, W_DETALLE))


def _remache(v, c, ident):
    v.det_formas.append((ident, circulo(c, 0.42).pathops(), METAL, W_DETALLE))


def _pretina_y_forro(v, frente=True):
    v.forro.append(("forro-pretina", cerrar(sp([(-21.5, 0.0), (0.0, -1.7), (21.5, 0.0)]),
                                            L((21.5, 0.0), (-21.5, 0.0))).pathops()))
    v.pieza("pretina", cerrar(L((-21.5, 0.0), (21.5, 0.0), (21.7, 4.0), (-21.7, 4.0), (-21.5, 0.0))))
    for y in (COST, 4.0 - COST):
        v.costuras.append((L((-21.3, y), (21.3, y)), "pretina"))
    v.costuras.append((L((-21.3, 4.0 + COST), (21.3, 4.0 + COST)), None))


def _comunes_pierna(v):
    pierna, exterior, dobladillo, interior = _pierna_der()
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        lado_m = "der" if s > 0 else "izq"
        v.costuras.append((f(paralela(dobladillo, 1.5, 0.01, 0.99)), "pierna-" + lado_m))
        # entrepierna: pespunte de una aguja
        v.costuras.append((f(paralela(interior, COST, 0.0, 0.93)), "pierna-" + lado_m))
    # pliegues: pocos y distintos en cada pierna (rodilla, quiebre en el bajo, costado, entrepierna)
    pliegues = {
        "der": [([(6.0, 58.0), (11.0, 61.4), (16.0, 62.4)], 0.8, 1), ([(19.0, 67.0), (23.0, 66.2), (27.0, 64.0)], 0.5, 1),
                ([(10.0, 101.0), (17.0, 103.6), (24.0, 102.6)], 1.0, 1), ([(22.0, 108.6), (27.0, 107.3), (32.0, 104.8)], 0.7, 1),
                ([(28.4, 40.0), (31.0, 72.0), (32.8, 104.0)], 1.2, 1), ([(1.6, 38.5), (4.4, 44.5), (8.0, 47.5)], 0.8, 1)],
        "izq": [([(-5.0, 63.0), (-11.0, 64.8), (-18.0, 63.8)], 0.9, -1), ([(-21.0, 57.0), (-25.0, 58.6), (-28.4, 61.6)], 0.5, -1),
                ([(-12.0, 104.6), (-19.0, 106.8), (-26.0, 105.4)], 1.1, -1), ([(-24.0, 98.0), (-28.0, 98.8), (-32.0, 100.6)], 0.6, -1),
                ([(-28.4, 42.0), (-31.2, 76.0), (-32.8, 104.0)], 1.2, -1), ([(-1.6, 38.5), (-4.2, 45.4), (-7.6, 49.0)], 0.8, -1)],
    }
    for lado_m, lista in pliegues.items():
        for esp, g, ld in lista:
            v.sombras.append((media_luna(esp, g, lado=ld), "pierna-" + lado_m))
    return pierna, exterior, dobladillo, interior


def jeans_frente():
    v = Vista("frente", "FRENTE", MEZCLILLA)
    v.color_zona = "#9fd0ff"
    v.color_nota = "#ffb27f"
    pierna, exterior, dobladillo, interior = _pierna_der()
    _pretina_y_forro(v)
    v.pieza("pierna-izq", mx(pierna))
    v.pieza("pierna-der", pierna)
    # bolsas delanteras (vista de la bolsa en mezclilla)
    curva = sp([(13.2, 4.0), (14.0, 9.0), (16.8, 13.3), (21.2, 15.8), (25.3, 16.6)], t0=(0.08, 1))
    zona = cerrar(curva, L((25.3, 16.6), (40.0, 16.6), (40.0, 4.0), (13.2, 4.0)))
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        lado_m = "der" if s > 0 else "izq"
        v.pieza("bolsa-" + lado_m, inter(f(pierna), f(zona)), cubre=True)
        v.costuras.append((f(paralela(curva, COST, 0.03, 0.97)), "pierna-" + lado_m))
        v.costuras.append((f(paralela(curva, COST + GEMELA, 0.04, 0.96)), "pierna-" + lado_m))
        v.sombras.append((f(media_luna([(13.5, 4.6), (15.4, 11.0), (20.5, 15.2), (24.4, 16.2)], 1.0, lado=1)),
                          "bolsa-" + lado_m))
    # bolsa de monedas (en la pierna derecha de quien la usa = izquierda del dibujo)
    moneda = L((-15.8, 4.0), (-22.0, 4.0), (-22.5, 10.4), (-16.1, 10.4), (-15.8, 4.0))
    v.pieza("bolsa-monedas", moneda, cubre=True)
    v.costuras.append((L((-16.1, 4.0 + 1.0), (-22.1, 4.0 + 1.0)), "bolsa-monedas"))
    v.costuras.append((L((-16.6, 4.3), (-16.9, 9.9), (-21.8, 9.9), (-22.0, 4.3)), "bolsa-monedas"))
    # pretina con su traslape y el boton
    v.lineas.append((L((-1.9, 0.0), (-1.9, 4.0)), "pretina", W_UNION))
    v.det_formas.append(("boton", circulo((0.0, 2.0), 0.95).pathops(), METAL, W_DETALLE))
    v.det_formas.append(("boton-centro", circulo((0.0, 2.0), 0.45).pathops(), "#8a6a3a", 0.15))
    # bragueta: pespunte en J (lado izquierdo de quien la usa = derecha del dibujo)
    jota = sp([(3.9, 4.4), (3.9, 15.0), (3.6, 19.8), (2.2, 22.8), (0.2, 24.0)], t0=(0, 1))
    v.costuras.append((jota, "pierna-der"))
    v.costuras.append((paralela(jota, -GEMELA, 0.0, 0.94), "pierna-der"))
    v.det_lineas.append((L((0.3, 23.2), (0.3, 25.0)), None, 0.45))   # presilla de remate
    # pespunte del centro (tiro) hasta la entrepierna
    v.costuras.append((L((-COST, 24.5), (-COST, 34.0)), "pierna-izq"))
    # presillas del cinturon (piezas de mezclilla) y remaches
    for i, x in enumerate((-20.0, -11.0, 11.0, 20.0)):
        _presilla(v, x, ident="presilla-%d" % (i + 1))
    for s in (1, -1):
        _remache(v, (s * 13.6, 4.9), "remache-bolsa-%s" % ("der" if s > 0 else "izq"))
        _remache(v, (s * 24.2, 15.9), "remache-costado-%s" % ("der" if s > 0 else "izq"))
    _remache(v, (-16.4, 4.8), "remache-monedas-1")
    _remache(v, (-21.5, 4.8), "remache-monedas-2")
    _comunes_pierna(v)
    # forro: guia de la zona interior (pretina + bolsas/vistas + bragueta)
    guia = simetrica(cerrar(L((0.0, 0.5), (21.0, 0.5)),
                            sp([(21.0, 0.5), (22.6, 9.5), (23.8, 15.0)]),
                            sp([(23.8, 15.0), (19.6, 22.6), (11.6, 26.4), (0.0, 27.2)])))
    v.guia.append(guia)
    v.notas.append((-24.5, 31.0, "Forro interior (pretina, bolsas y bragueta)", 2.6))
    v.zonas.append(("zona-muslo-frontal", caja(-27.5, 40.0, 16, 22), "Muslo frontal\n16 x 22 cm", (-27.0, 42.6)))
    return v


def jeans_espalda():
    v = Vista("espalda", "ESPALDA", MEZCLILLA)
    v.color_zona = "#9fd0ff"
    v.color_nota = "#ffb27f"
    pierna, exterior, dobladillo, interior = _pierna_der()
    _pretina_y_forro(v)
    v.pieza("pierna-izq", mx(pierna))
    v.pieza("pierna-der", pierna)
    canesu_seam = sp([(0.0, 13.6), (12.0, 11.6), (23.3, 9.8)])
    canesu = cerrar(L((0.0, 4.0), (21.7, 4.0)), sp([(21.7, 4.0), (22.7, 7.6), (23.3, 9.8)]), canesu_seam.rev(),
                    L((0.0, 13.6), (0.0, 4.0)))
    for s in (1, -1):
        f = (lambda c: c) if s == 1 else mx
        lado_m = "der" if s > 0 else "izq"
        v.pieza("canesu-" + lado_m, inter(f(canesu), f(pierna)), cubre=True)
        v.costuras.append((f(paralela(canesu_seam, COST, 0.02, 0.98)), "pierna-" + lado_m))
        v.costuras.append((f(paralela(canesu_seam, COST + GEMELA, 0.02, 0.98)), "pierna-" + lado_m))
        # bolsa trasera de parche (pentagono)
        bolsa = L((3.4, 16.2), (18.2, 15.0), (17.8, 28.6), (10.9, 32.2), (4.0, 29.4), (3.4, 16.2))
        v.pieza("bolsa-trasera-" + lado_m, f(bolsa), cubre=True)
        lados = L((18.2, 15.0), (17.8, 28.6), (10.9, 32.2), (4.0, 29.4), (3.4, 16.2))
        v.costuras.append((f(paralela(lados, COST, 0.03, 0.97, paso=0.5)), "bolsa-trasera-" + lado_m))
        v.costuras.append((f(paralela(lados, COST + GEMELA, 0.04, 0.96, paso=0.5)), "bolsa-trasera-" + lado_m))
        borde = L((3.4, 16.2), (18.2, 15.0))
        v.costuras.append((f(paralela(borde, 1.6, 0.02, 0.98)), "bolsa-trasera-" + lado_m))
        v.costuras.append((f(paralela(borde, 1.6 + GEMELA, 0.02, 0.98)), "bolsa-trasera-" + lado_m))
        v.det_lineas.append((f(L((3.6, 16.6), (3.7, 18.4))), None, 0.45))
        v.det_lineas.append((f(L((17.9, 15.4), (17.9, 17.2))), None, 0.45))
        v.sombras.append((f(media_luna([(4.2, 16.4), (11.0, 16.4), (17.6, 15.3)], 0.8, lado=1)),
                          "bolsa-trasera-" + lado_m))
    # costura de centro trasero (doble)
    v.costuras.append((L((COST, 4.6), (COST, 33.6)), "pierna-der"))
    v.costuras.append((L((COST + GEMELA, 4.6), (COST + GEMELA, 32.6)), "pierna-der"))
    for i, x in enumerate((-20.0, -11.0, 0.0, 11.0, 20.0)):
        _presilla(v, x, ident="presilla-%d" % (i + 1))
    # parche de marca en la pretina (lado derecho de quien la usa = derecha del dibujo vista de espaldas)
    v.det_formas.append(("parche-marca", caja(13.0, 0.55, 5.6, 2.9).pathops(), "#b9a27a", W_DETALLE))
    v.costuras.append((caja(13.35, 0.9, 4.9, 2.2), None))
    _comunes_pierna(v)
    guia = simetrica(cerrar(L((0.0, 0.5), (21.0, 0.5)), sp([(21.0, 0.5), (22.4, 4.4)]),
                            L((22.4, 4.4), (0.0, 4.4))))
    v.guia.append(guia)
    v.notas.append((-20.5, 8.6, "Forro interior (pretina)", 2.6))
    v.zonas.append(("zona-bolsa-trasera", caja(5.0, 19.6, 11.6, 8.0), "Bolsa trasera\n11.6 x 8 cm",
                    (5.4, 22.0)))
    return v


def jeans_lateral():
    """Perfil izquierdo: frente a la izquierda, trasero a la derecha."""
    v = Vista("lateral", "LATERAL", MEZCLILLA)
    v.color_zona = "#9fd0ff"
    v.color_nota = "#ffb27f"
    sx_top, sx_bot = 1.4, 0.4          # costura de costado: recta
    pretina_top = sp([(-11.6, 0.0), (1.2, -1.1), (13.6, -2.2)])
    pretina_bot = sp([(-11.8, 4.0), (1.0, 2.9), (13.9, 1.8)])
    frente = sp([(-11.8, 4.0), (-12.6, 18.0), (-13.2, 34.0), (-13.3, 60.0), (-13.0, 112.6)], t0=(-0.08, 1))
    atras = sp([(13.9, 1.8), (15.5, 11.0), (16.4, 21.0), (15.8, 30.0), (14.6, 42.0), (13.8, 70.0),
                (13.4, 113.0)], t0=(0.25, 1))
    dobladillo = sp([(-13.0, 112.6), (0.0, 113.2), (13.4, 113.0)])
    # forro: el interior de la pretina asoma arriba (cintura vista casi de canto)
    v.forro.append(("forro-pretina", cerrar(pretina_top, sp([(13.6, -2.2), (1.4, -2.3), (-11.6, 0.0)])).pathops()))
    cuerpo = cerrar(pretina_bot, atras, dobladillo.rev(), frente.rev())
    v.pieza("pierna", cuerpo)
    v.pieza("pretina", cerrar(pretina_top, L((13.6, -2.2), (13.9, 1.8)), pretina_bot.rev(),
                               L((-11.8, 4.0), (-11.6, 0.0))))
    v.costuras.append((paralela(pretina_top, COST, 0.02, 0.98), "pretina"))
    v.costuras.append((paralela(pretina_bot, -COST, 0.02, 0.98), "pretina"))
    v.costuras.append((paralela(pretina_bot, COST, 0.02, 0.98), "pierna"))
    costado = L((sx_top, 2.95), (sx_bot, 113.15))
    v.lineas.append((costado, "pierna", W_UNION))
    # bolsa delantera: la abertura curva termina en la costura de costado
    curva = sp([(-6.4, 3.6), (-5.8, 9.0), (-3.4, 13.6), (1.25, 16.4)], t0=(0.08, 1))
    zona = cerrar(curva, L((1.25, 16.4), (sx_top - 0.05, 2.9), (-6.4, 3.6)))
    v.pieza("bolsa", inter(zona, cuerpo), cubre=True)
    v.costuras.append((paralela(curva, -COST, 0.04, 0.95), "pierna"))
    v.costuras.append((paralela(curva, -(COST + GEMELA), 0.05, 0.93), "pierna"))
    v.sombras.append((media_luna([(-6.0, 4.4), (-5.0, 10.5), (0.6, 15.8)], 0.8, lado=1), "bolsa"))
    _remache(v, (0.9, 15.7), "remache-costado")
    # canesu trasero: costura del costado hacia el trasero
    can = sp([(1.32, 9.6), (8.0, 11.0), (15.4, 12.6)])
    zona_c = cerrar(L((sx_top - 0.04, 2.9), (1.32, 9.6)), can,
                    L((15.4, 12.6), (20.0, 12.6), (20.0, 0.0), (sx_top, 0.0), (sx_top - 0.04, 2.9)))
    v.pieza("canesu", inter(zona_c, cuerpo), cubre=True)
    v.costuras.append((paralela(can, COST, 0.03, 0.97), "pierna"))
    v.costuras.append((paralela(can, COST + GEMELA, 0.03, 0.97), "pierna"))
    # orilla de la bolsa trasera (vista casi de canto, junto al trasero)
    orilla = sp([(11.4, 15.4), (12.0, 23.0), (13.0, 29.8)])
    v.lineas.append((orilla, "pierna", W_UNION))
    v.lineas.append((L((11.4, 15.4), (15.9, 14.6)), "pierna", W_UNION))
    v.costuras.append((paralela(orilla, -COST, 0.04, 0.96), "pierna"))
    v.costuras.append((paralela(orilla, -(COST + GEMELA), 0.06, 0.94), "pierna"))
    v.costuras.append((paralela(dobladillo, -1.5, 0.01, 0.99), "pierna"))
    # presilla en el costado y una atras
    for i, x in enumerate((sx_top, 9.6)):
        y_top = -1.1 + (x - 1.2) * (-0.0425)
        _presilla(v, x, y0=y_top - 0.5, y1=y_top + 5.2, ident="presilla-%d" % (i + 1))
    # pliegues variados
    v.sombras.append((media_luna([(-12.4, 46.0), (-10.4, 58.0), (-11.8, 70.0)], 1.0, lado=-1), "pierna"))
    v.sombras.append((media_luna([(-9.0, 100.5), (-3.0, 102.8), (3.0, 101.6)], 0.9, lado=1), "pierna"))
    v.sombras.append((media_luna([(2.0, 107.8), (7.0, 106.6), (12.0, 104.4)], 0.7, lado=1), "pierna"))
    v.sombras.append((media_luna([(14.2, 36.0), (12.4, 60.0), (13.2, 92.0)], 1.2, lado=1), "pierna"))
    v.sombras.append((media_luna([(15.4, 18.0), (14.0, 24.0), (14.8, 30.0)], 0.7, lado=1), "pierna"))
    v.zonas.append(("zona-costado", caja(-9.0, 40.0, 7, 30), "Costado\n7 x 30 cm", (-8.6, 42.6)))
    return v


# ====================================================================
#                              SALIDA
# ====================================================================
PRENDAS = [
    dict(clave="sudadera-gorro", titulo="FXCKING STAR - Sudadera con gorro oversize (maqueta tecnica)",
         sub="Talla L oversize - gorro de 3 piezas, bolsa canguro, cordones con ojillos, resorte en punos y bajo, "
             "forro interior en el cuerpo central y en el gorro",
         medidas="Medidas de prenda (cm): ancho de cuerpo 64 - largo total 72 - manga desde centro espalda 88 - "
                 "puno 7 - resorte del bajo 7 - alto del gorro 36",
         hace=lambda: prenda_superior("sudadera-gorro")),
    dict(clave="sudadera", titulo="FXCKING STAR - Sudadera cuello redondo oversize (maqueta tecnica)",
         sub="Talla L oversize - cuello de resorte con V, hombro caido, resorte en punos y bajo, "
             "forro interior en el cuerpo central",
         medidas="Medidas de prenda (cm): ancho de cuerpo 64 - largo total 71 - manga desde centro espalda 88 - "
                 "puno 7 - resorte del bajo 7 - cuello 2.2",
         hace=lambda: prenda_superior("sudadera")),
    dict(clave="playera", titulo="FXCKING STAR - Playera oversize manga corta (maqueta tecnica)",
         sub="Talla L oversize - hombro caido, cuello de resorte, dobladillos con doble aguja, "
             "forro interior en el cuerpo central",
         medidas="Medidas de prenda (cm): ancho de cuerpo 60 - largo total 74 - manga 25 desde el hombro caido - "
                 "abertura de manga 21 - cuello 2",
         hace=lambda: prenda_superior("playera")),
    dict(clave="jeans", titulo="FXCKING STAR - Jean baggy de pierna ancha, 5 bolsas (maqueta tecnica)",
         sub="Talla L - pretina con presillas, bragueta con pespunte en J, bolsas delanteras y de monedas, "
             "canesu, bolsas traseras de parche, remaches; forro interior en pretina y bolsas",
         medidas="Medidas de prenda (cm): cintura plana 43 - tiro delantero 32 - entrepierna 81 - "
                 "muslo plano 36 - bajo plano 26",
         hace=prenda_jeans),
]


def escribir(prenda, base):
    vistas = prenda["hace"]()
    salida = []
    svg, w, h = armar_svg(prenda, vistas)
    ruta = os.path.join(base, "svg", prenda["clave"] + ".svg")
    with open(ruta, "w", encoding="utf-8") as fh:
        fh.write(svg)
    salida.append((ruta, w, h))
    for v in vistas:
        sub = dict(prenda)
        sub["titulo"] = prenda["titulo"] + " - " + v.titulo
        s2, w2, h2 = armar_svg(sub, vistas, solo=v.clave)
        r2 = os.path.join(base, "svg", "%s-%s.svg" % (prenda["clave"], v.clave))
        with open(r2, "w", encoding="utf-8") as fh:
            fh.write(s2)
        salida.append((r2, w2, h2))
    return salida


RENDER_JS = r"""
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const trabajos = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const t of trabajos) {
    const svg = fs.readFileSync(t.svg, 'utf8');
    const html = `<!DOCTYPE html><html><head><style>
      @page { size: ${t.w}mm ${t.h}mm; margin: 0 }
      html,body { margin:0; padding:0; background:${t.fondo}; }
      svg { display:block; width:${t.w}mm; height:${t.h}mm; }
    </style></head><body>${svg.replace(/<\?xml[^>]*>/, '')}</body></html>`;
    await page.setContent(html, { waitUntil: 'load' });
    if (t.pdf) {
      await page.pdf({ path: t.pdf, width: `${t.w}mm`, height: `${t.h}mm`, printBackground: false,
                       margin: { top: 0, right: 0, bottom: 0, left: 0 }, pageRanges: '1' });
    }
    if (t.png) {
      const pxmm = t.pxmm;
      await page.setViewportSize({ width: Math.ceil(t.w * pxmm), height: Math.ceil(t.h * pxmm) });
      await page.evaluate(([w, h, pxmm]) => {
        const s = document.querySelector('svg');
        s.style.width = (w * pxmm) + 'px'; s.style.height = (h * pxmm) + 'px';
      }, [t.w, t.h, pxmm]);
      await page.screenshot({ path: t.png, fullPage: false });
    }
  }
  await browser.close();
})();
"""


def renderizar(trabajos):
    import json
    tmp = tempfile.mkdtemp(prefix="maquetas-")
    js = os.path.join(tmp, "render.js")
    with open(js, "w") as fh:
        fh.write(RENDER_JS)
    lista = os.path.join(tmp, "trabajos.json")
    with open(lista, "w") as fh:
        json.dump(trabajos, fh)
    env = dict(os.environ)
    # node busca playwright en la carpeta del script: se lo indicamos con NODE_PATH
    try:
        raiz = subprocess.check_output(["npm", "root", "-g"], text=True).strip()
        env["NODE_PATH"] = raiz + os.pathsep + env.get("NODE_PATH", "")
    except Exception:
        pass
    subprocess.check_call(["node", js, lista], env=env, cwd=AQUI)


def hoja_contacto(base, claves):
    """Hoja con las 4 prendas a la MISMA escala (las vistas salen a 4 px por mm)."""
    from PIL import Image, ImageDraw, ImageFont
    imgs = [Image.open(os.path.join(base, "vistas", k + ".png")).convert("RGB") for k in claves]
    ancho = max(i.width for i in imgs)
    alto = sum(i.height for i in imgs) + 40 * (len(imgs) + 1) + 70
    hoja = Image.new("RGB", (ancho + 80, alto), (190, 190, 190))
    d = ImageDraw.Draw(hoja)
    try:
        fnt = ImageFont.truetype("/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf", 40)
    except Exception:
        fnt = None
    d.text((40, 24), "FXCKING STAR - maquetas tecnicas (frente, espalda, lateral) - todas a escala 1:5",
           fill=(20, 20, 20), font=fnt)
    y = 90
    for im in imgs:
        hoja.paste(im, (40, y))
        y += im.height + 40
    r = 2400.0 / hoja.width
    if r < 1:
        hoja = hoja.resize((2400, int(hoja.height * r)), Image.LANCZOS)
    hoja.save(os.path.join(base, "vistas", "hoja-maquetas.png"))


def main():
    base = AQUI
    for sub in ("svg", "pdf", "vistas"):
        os.makedirs(os.path.join(base, sub), exist_ok=True)
    solo_svg = "--solo-svg" in sys.argv
    trabajos = []
    for prenda in PRENDAS:
        hechos = escribir(prenda, base)
        ruta, w, h = hechos[0]
        print("SVG", os.path.relpath(ruta, base), "%.0f x %.0f mm" % (w, h))
        trabajos.append(dict(svg=ruta, w=w, h=h, fondo="#ffffff",
                             pdf=os.path.join(base, "pdf", prenda["clave"] + ".pdf")))
        trabajos.append(dict(svg=ruta, w=w, h=h, fondo="#cfcfcf", pxmm=4,
                             png=os.path.join(base, "vistas", prenda["clave"] + ".png")))
        for r2, w2, h2 in hechos[1:]:
            nombre = os.path.splitext(os.path.basename(r2))[0]
            trabajos.append(dict(svg=r2, w=w2, h=h2, fondo="#cfcfcf", pxmm=6,
                                 png=os.path.join(base, "vistas", nombre + ".png")))
    if solo_svg:
        return
    renderizar(trabajos)
    hoja_contacto(base, [p["clave"] for p in PRENDAS])
    print("PDF y PNG listos en pdf/ y vistas/")


if __name__ == "__main__":
    main()
