"""Desgaste vintage para estampados de una tinta: grietas de plastisol viejo y desconchados.

Un estampado de serigrafía viejo no se ve «transparente»: la tinta se cuartea en una red de
grietas finas (por donde asoma la tela) y en las zonas más gastadas se caen pedacitos. Aquí se
imita eso QUITANDO tinta (nunca bajando la opacidad): el resultado sigue siendo una `Forma` de una
tinta, vector exacto, así `trazos.exportar` escribe el mismo SVG limpio y PNG de alfa duro.

Reglas que sigue (las de impresión de `trazos.revisar_impresion`):
- Solo se agrieta el INTERIOR de la tinta ancha: la forma encogida `margen` mm (1.2) y además
  abierta para que solo quede tinta de al menos `ancho_min` mm. Contornos, puntas de espinas y
  trazos finos quedan intactos (en una prenda real las grietas solo salen en las áreas anchas).
  Solo las puntas afiladas de las grietas transversales (0.6 mm) se acercan a ~0.9 mm de la
  orilla, para que crucen la franja y no parezcan rayitas sueltas a media tinta.
- Donde la tinta es ancha (zona de grietas de 8 mm o más) se cuartea en RED de celdas tipo
  Voronoi; en las franjas angostas (hoja de espada, aros, colas de ramas) en ESCALERA: grietas
  que cruzan la franja de orilla a orilla con separación irregular, como el plastisol estirado.
- Grietas de 0.6 a 0.9 mm (el mínimo de hueco imprimible es 0.5) que se afinan en sus extremos
  libres y terminan redondas (como pide ESTILO.md para rajas); donde una grieta llega a otra, se
  unen sin afinarse (unión en T). Nunca se cruzan cuatro brazos en un punto (se leería «X»).
  Con un solo extremo unido (a otra grieta o a la orilla) van más anchas de ese lado: la grieta
  se abrió desde ahí.
- En las franjas, la separación entre grietas y su inclinación siguen un ruido propio: tramos
  con varias grietas juntas y tramos limpios, vecinas con inclinación parecida. Las grietas van
  quebradas en pasos cortos (con pasos largos salen rectas y se leen como guiones de regla).
- Sin «letras» ni guiones: se quitan los grupos chicos de grietas que se leerían como Y, T, H o
  aros sueltos, y las grietas solas de menos de 10 mm que no llegan a la orilla por ningún lado
  (flotando a media tinta se leen como garabato). Los racimos de desconchados van solo en la
  tinta ancha.
- Aun a intensidad alta queda ~12 % de la tinta ancha sin grietas: el desgaste se lee por zonas.
- Al final se limpia: sin islas de tinta de menos de 2.6 mm, sin tinta de menos de 0.6 mm entre
  dos huecos y sin cinturas de hueco de menos de 0.5 mm.
- Todo depende de la `semilla`: misma semilla, mismo resultado.

Piezas
------
`campo_desgaste`  ruido suave que dice dónde está gastado (0 = nuevo, 1 = muy gastado).
`grietas`         red de cuarteaduras tipo Voronoi en lo ancho (celdas de 4 a 12 mm, orillas
                  quebradas, uniones en T, esquinas desportilladas) y escalera de grietas
                  transversales en las franjas, como Forma de HUECOS (lo que se le quita a la
                  tinta).
`desconchados`    racimos de escamas angulosas (1-5 mm) y celdas chicas caídas donde se cayó
                  la tinta.
`desgastar`       todo junto sobre una Forma: `desgastar(forma, semilla=0, intensidad=0.5)`.
`leer_svg`        Forma desde un SVG de una tinta ya exportado (para desgastar piezas hechas).

Ejemplo::

    import trazos as T, desgaste as D
    f = D.leer_svg('estampados-oscuros/svg/11-espada-gloria.svg')
    T.exportar(D.desgastar(f, semilla=3, intensidad=0.55), 'salida', '11-espada-gloria-vintage')

Recomendado: intensidad 0.55 para la línea (se ve vieja sin perder el dibujo: a 1 m se lee como
estampado lavado y de cerca como plastisol cuarteado), 0.8 para una pieza «archivo» muy gastada,
0.35 para un toque apenas visible. Si no gusta dónde cayó el desgaste, cambia la `semilla` (no la
intensidad). Desgasta solo piezas con tinta ancha (franjas de 5 mm o más): en trazos finos no
hay dónde y la pieza sale igual.

Demo (escribe FUERA del repositorio)::

    python3 desgaste.py [carpeta_salida] [intensidad ...] [--semilla N] [--pieza nombre] [--svg ruta]

Desgasta `estampados-oscuros/svg/11-espada-gloria.svg` (u otra pieza, o el SVG que se le dé) a
0.35, 0.55 y 0.8 y escribe en la carpeta el SVG, los PNG, las vistas sobre tela, la revisión, un
recorte 1:1 de la zona más agrietada y la miniatura de 200 px. Tarda ~1 min por intensidad (casi
todo es la revisión de impresión a 300 dpi).
"""
import math
import os
import re
import sys

import numpy as np
import pathops
import shapely
from shapely.geometry import LineString, MultiPoint, Point, Polygon, box
from shapely.ops import nearest_points

AQUI = os.path.dirname(os.path.abspath(__file__))
if AQUI not in sys.path:
    sys.path.insert(0, AQUI)
import trazos as T  # noqa: E402

GRIETA_MIN = 0.6     # mm: ancho de la grieta en sus puntas (hueco mínimo 0.5 + margen de píxeles)
GRIETA_MAX = 0.9     # mm: ancho de las grietas más abiertas
MARGEN = 1.2         # mm de tinta intacta junto a cualquier orilla
ANCHO_MIN = 5.0      # mm: solo se agrieta la tinta al menos así de ancha
ISLA_MIN = 2.6       # mm: islas de tinta (entre grietas) más chicas que esto se caen también:
                     # una celda de plastisol de menos de ~2.5 mm ya no se sostiene
ANCHO_RED = 8.0      # mm: zona de grietas al menos así de ancha se cuartea en red de celdas;
                     # más angosta (franjas), en escalera de grietas transversales
AREA_RED_MIN = 120.0 # mm²: una parte ancha más chica que esto se trata como franja


# ================================================================ ruido suave

def _pesos_cr(t):
    """Pesos de Catmull-Rom para los 4 vecinos (-1, 0, 1, 2)."""
    t2, t3 = t * t, t * t * t
    return ((-t3 + 2 * t2 - t) / 2, (3 * t3 - 5 * t2 + 2) / 2, (-3 * t3 + 4 * t2 + t) / 2, (t3 - t2) / 2)


def _bicubica(g, u, v):
    n = g.shape[0]
    i = np.floor(u).astype(int)
    j = np.floor(v).astype(int)
    wu = _pesos_cr(u - i)
    wv = _pesos_cr(v - j)
    out = np.zeros_like(u, float)
    for a in range(4):
        fila = np.zeros_like(u, float)
        jj = np.clip(j + a - 1, 0, n - 1)
        for b in range(4):
            fila += wu[b] * g[jj, np.clip(i + b - 1, 0, n - 1)]
        out += wv[a] * fila
    return out


class Ruido:
    """Ruido de valor 2D, suave (bicúbico) y con octavas giradas al azar (sin cuadrícula visible).
    `escala`: tamaño de las manchas grandes en mm. Devuelve valores alrededor de 0 (desv. ~0.6)."""

    def __init__(self, rng, caja, escala, octavas=3, persistencia=0.5):
        x0, y0, x1, y1 = caja
        self.cen = ((x0 + x1) / 2, (y0 + y1) / 2)
        R = math.hypot(x1 - x0, y1 - y0) / 2 + escala
        self.capas = []
        amp = 1.0
        for o in range(octavas):
            e = escala / 2 ** o
            n = int(2 * R / e) + 6
            self.capas.append((e, rng.standard_normal((n, n)), rng.uniform(0, 2 * math.pi), amp, R))
            amp *= persistencia
        self.norma = sum(c[3] for c in self.capas)

    def __call__(self, x, y):
        x = np.asarray(x, float) - self.cen[0]
        y = np.asarray(y, float) - self.cen[1]
        tot = np.zeros(np.broadcast(x, y).shape)
        for e, g, ang, amp, R in self.capas:
            co, si = math.cos(ang), math.sin(ang)
            u = (co * x - si * y + R) / e + 2
            v = (si * x + co * y + R) / e + 2
            tot = tot + amp * _bicubica(g, u, v)
        return tot / self.norma


class Campo:
    """Campo de desgaste en [0, 1]: 0 = tinta nueva (sin grietas), 1 = lo más gastado.
    `cobertura` = fracción del área de `muestras` que queda con algo de desgaste."""

    def __init__(self, ruido, muestras, cobertura):
        v = ruido(muestras[:, 0], muestras[:, 1])
        self.ruido = ruido
        cob = float(np.clip(cobertura, 0.01, 0.99))
        self.umbral = float(np.quantile(v, 1 - cob))
        # el 40 % más gastado de lo cubierto queda en 1 (meseta): el desgaste se lee por zonas
        self.tope = float(np.quantile(v, 1 - 0.4 * cob))
        if self.tope <= self.umbral:
            self.tope = self.umbral + 1e-3

    def __call__(self, x, y):
        v = self.ruido(x, y)
        a = np.clip((v - self.umbral) / (self.tope - self.umbral), 0, 1)
        return a * a * (3 - 2 * a)


def _muestras(zona, paso=2.0, minimo=0):
    """Puntos de una malla dentro de `zona` (shapely) para medir el campo. Si salen menos de
    `minimo`, se completa con puntos al azar (fijos) de su caja."""
    p = np.zeros((0, 2))
    if not zona.is_empty:
        x0, y0, x1, y1 = zona.bounds
        xs, ys = np.meshgrid(np.arange(x0, x1, paso), np.arange(y0, y1, paso))
        p = np.stack([xs.ravel(), ys.ravel()], 1)
        if len(p):
            shapely.prepare(zona)
            p = p[shapely.contains_xy(zona, p[:, 0], p[:, 1])]
    if len(p) < minimo:
        x0, y0, x1, y1 = zona.bounds if not zona.is_empty else (0, 0, 1, 1)
        p = np.vstack([p, np.random.default_rng(0).uniform((x0, y0), (x1 + 1e-6, y1 + 1e-6), (minimo, 2))])
    return p


def campo_desgaste(caja, semilla=0, intensidad=0.5, zona=None, escala=55.0):
    """Campo de desgaste sobre `caja` (x0, y0, x1, y1 mm). Con más intensidad cubre más área:
    ~50 % a 0.35, ~67 % a 0.55, ~88 % a 0.8 (medido sobre `zona` si se da)."""
    rng = np.random.default_rng([semilla, 11])
    ru = Ruido(rng, caja, escala, octavas=3, persistencia=0.45)
    z = zona if zona is not None and not zona.is_empty else box(*caja)
    m = _muestras(z, paso=max(1.0, math.sqrt(max(z.area, 1)) / 120), minimo=50)
    # aun muy gastado queda algo de tinta sana (~12 %): si todo se cuartea igual se lee como
    # textura pareja y no como desgaste
    cob = float(np.clip(0.2 + 0.85 * intensidad, 0.05, 0.9))
    return Campo(ru, m, cob)


# ================================================================ red de grietas

def _poisson(rng, caja, radio, factor=12):
    """Puntos con separación mínima variable `radio(x, y)` (lanzamiento de dardos con rejilla)."""
    x0, y0, x1, y1 = caja
    area = (x1 - x0) * (y1 - y0)
    prueba = rng.uniform((x0, y0), (x1, y1), (4000, 2))
    rmin = max(0.5, float(np.min(radio(prueba[:, 0], prueba[:, 1]))))
    n = int(factor * area / (rmin * rmin)) + 100
    cand = rng.uniform((x0, y0), (x1, y1), (n, 2))
    rc = radio(cand[:, 0], cand[:, 1])
    rmax = float(rc.max())
    celda = rmin
    k = int(math.ceil(rmax / celda))
    rej = {}
    out = []
    for (x, y), r in zip(cand, rc):
        ci, cj = int((x - x0) // celda), int((y - y0) // celda)
        kk = min(k, int(math.ceil(r / celda)))
        ok = True
        r2 = r * r
        for di in range(-kk, kk + 1):
            for dj in range(-kk, kk + 1):
                for (qx, qy) in rej.get((ci + di, cj + dj), ()):
                    if (qx - x) ** 2 + (qy - y) ** 2 < r2:
                        ok = False
                        break
                if not ok:
                    break
            if not ok:
                break
        if ok:
            rej.setdefault((ci, cj), []).append((x, y))
            out.append((x, y))
    return np.array(out)


def _grafo_voronoi(puntos, caja):
    """Vértices (N×2) y aristas (M×2 índices) de las celdas de Voronoi de `puntos`."""
    lin = shapely.voronoi_polygons(MultiPoint(puntos), only_edges=True, extend_to=box(*caja))
    c = shapely.get_coordinates(lin).reshape(-1, 2, 2)
    llaves = np.round(c.reshape(-1, 2), 5)
    V, inv = np.unique(llaves, axis=0, return_inverse=True)
    E = inv.reshape(-1, 2)
    E = E[E[:, 0] != E[:, 1]]
    E = np.unique(np.sort(E, axis=1), axis=0)
    return V.astype(float), E


def _fusionar_cortas(V, E, dmin):
    """Junta los extremos de las aristas más cortas que `dmin` (Voronoi deja muchas de menos de
    1 mm): así dos grietas nunca pasan casi pegadas dejando una astilla de tinta entre ellas."""
    padre = np.arange(len(V))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    lg = np.hypot(*(V[E[:, 0]] - V[E[:, 1]]).T)
    for i in np.argsort(lg):
        if lg[i] >= dmin:
            break
        a, b = raiz(E[i, 0]), raiz(E[i, 1])
        if a != b:
            padre[b] = a
    r = np.array([raiz(i) for i in range(len(V))])
    uniq, inv = np.unique(r, return_inverse=True)
    V2 = np.zeros((len(uniq), 2))
    np.add.at(V2, inv, V)
    V2 /= np.bincount(inv)[:, None]
    E2 = inv[E]
    E2 = E2[E2[:, 0] != E2[:, 1]]
    return V2, np.unique(np.sort(E2, axis=1), axis=0)


def _arista_quebrada(a, b, rng):
    """Polilínea de a a b como una cuarteadura: tramos casi rectos de 0.9-1.8 mm con quiebres
    pequeños y un arqueo leve (las puntas fijas en a y b)."""
    d = b - a
    L = float(np.hypot(*d))
    if L < 1e-6:
        return np.array([a, b])
    nrm = np.array([d[1], -d[0]]) / L
    k = max(1, int(round(L / rng.uniform(0.9, 1.8))))
    t = (np.arange(1, k) + rng.uniform(-0.3, 0.3, k - 1)) / k
    # quiebres chicos: con más se lee como garabato ondulado y no como cuarteadura
    des = rng.normal(0, 1, k - 1) * min(0.15, 0.03 * L + 0.05)
    des = des + rng.normal(0, 0.05) * L * np.sin(math.pi * t)
    medio = a + np.outer(t, d) + np.outer(des, nrm)
    return np.vstack([a, medio, b])


def _caminar(v, d, V, E, ady, en_red, usada, dentro, sigue, rng, grado):
    """Una grieta avanza desde el vértice v (llegando con dirección d) de arista en arista,
    prefiriendo seguir derecho. Se detiene al llegar a otra grieta (unión en T: devuelve True),
    al salir de la zona o al azar según el desgaste. Nunca entra a un vértice donde ya se juntan
    3 grietas (cuatro brazos se leen como una «X» dibujada, no como cuarteadura)."""
    seq, aris = [v], []
    while True:
        if not dentro[v] or rng.random() > sigue[v]:
            return seq, aris, False
        ops, pes = [], []
        for e2 in ady[v]:
            if usada[e2]:
                continue
            o = E[e2, 1] if E[e2, 0] == v else E[e2, 0]
            if grado[o] >= 3:
                continue
            d2 = V[o] - V[v]
            d2 = d2 / max(np.hypot(*d2), 1e-9)
            dev = math.degrees(math.acos(max(-1.0, min(1.0, float(d @ d2)))))
            if dev < 72:
                ops.append(e2)
                pes.append(math.exp(-(dev / 34.0) ** 2))
        if not ops:
            return seq, aris, False
        pes = np.array(pes) / sum(pes)
        e = ops[int(rng.choice(len(ops), p=pes))]
        usada[e] = True
        aris.append(e)
        nxt = E[e, 1] if E[e, 0] == v else E[e, 0]
        grado[v] += 1
        grado[nxt] += 1
        seq.append(nxt)
        if en_red[nxt]:
            return seq, aris, True
        en_red[nxt] = True
        d = V[nxt] - V[v]
        d = d / max(np.hypot(*d), 1e-9)
        v = nxt


def _perfil_grieta(pts, campo, rng, union_ini, union_fin, densidad, rango=1.0):
    """Anchos (mm, antes del mínimo suave de `_anchos`) a lo largo de la grieta: más abierta donde
    hay más desgaste y en las grietas principales (`rango` 1) que en las secundarias (0), con
    variación lenta, y afilada en los extremos libres."""
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    L = max(float(s[-1]), 1e-6)
    u = s / L
    w = campo(pts[:, 0], pts[:, 1]) if campo is not None else np.full(len(pts), 0.6)
    var = T._suave1d(rng.uniform(-1, 1, max(3, int(L / 7) + 2)), u)
    a = 0.3 * w + 0.25 * densidad + 0.35 * rango + 0.15 * var
    base = 0.28 + 0.56 * np.clip(a, 0, 1)
    Lt = min(4.0, 0.45 * L)
    # una grieta se abre desde donde nació (otra grieta o la orilla) y se cierra hacia su punta:
    # con un solo extremo unido, va más ancha de ese lado (no queda como raya pareja)
    if union_ini and not union_fin:
        base = base * (1.2 - 0.3 * u)
    elif union_fin and not union_ini:
        base = base * (0.9 + 0.3 * u)
    if not union_ini:
        base = base * np.clip(s / Lt, 0, 1) ** 0.9
    if not union_fin:
        base = base * np.clip((L - s) / Lt, 0, 1) ** 0.9
    return u, base


def _red_de_grietas(caja, semilla, densidad, zona, campo):
    """Cadenas de grietas como polilíneas recortadas a `zona` (shapely). Devuelve (piezas, uniones):
    piezas = [(puntos N×2, unión_al_inicio, unión_al_final, rango 0..1)], uniones = N×2 (vértices
    donde se juntan tres grietas)."""
    rng = np.random.default_rng([semilla, 23])
    x0, y0, x1, y1 = caja
    tam = Ruido(np.random.default_rng([semilla, 29]), caja, 38.0, octavas=2)
    tam_c = Campo(tam, _muestras(zona if not zona.is_empty else box(*caja), 3.0, minimo=50), 0.98)

    def celda(x, y):
        # tamaño de celda 4-12 mm: más chica donde hay más desgaste, con su propio ruido
        a = 0.55 * campo(x, y) + 0.45 * tam_c(x, y)
        return 12.0 - 8.0 * np.clip(a * (0.75 + 0.5 * densidad), 0, 1)

    pts = _poisson(rng, (x0 - 6, y0 - 6, x1 + 6, y1 + 6), lambda x, y: 0.86 * celda(x, y))
    V, E = _grafo_voronoi(pts, (x0 - 14, y0 - 14, x1 + 14, y1 + 14))
    # vértices un poco movidos: celdas menos regulares que un panal
    V = V + rng.normal(0, 1, V.shape) * (0.1 * celda(V[:, 0], V[:, 1]))[:, None]
    V, E = _fusionar_cortas(V, E, 1.7)
    nv = len(V)
    ady = [[] for _ in range(nv)]
    for i, (a, b) in enumerate(E):
        ady[a].append(i)
        ady[b].append(i)
    zona_p = zona.buffer(1.0)
    shapely.prepare(zona_p)
    dentro = shapely.contains_xy(zona_p, V[:, 0], V[:, 1])
    wv = campo(V[:, 0], V[:, 1])
    sigue = np.where(wv > 0, 0.55 + 0.4 * wv ** 0.7, 0.3)
    # las grietas nacen en ARISTAS que cruzan la zona (en una franja angosta casi ningún vértice
    # cae adentro): cada arista sembrada crece hacia sus dos extremos
    medio = (V[E[:, 0]] + V[E[:, 1]]) / 2
    shapely.prepare(zona)
    cand = np.nonzero(shapely.intersects_xy(zona, medio[:, 0], medio[:, 1]))[0]
    wm = campo(medio[:, 0], medio[:, 1])
    siembra = (0.12 + 0.8 * densidad) * wm ** 0.6
    en_red = np.zeros(nv, bool)
    grado = np.zeros(nv, int)
    usada = np.zeros(len(E), bool)
    semillas_e = rng.integers(0, 2 ** 31, len(E))
    cadenas = []
    for e0 in rng.permutation(cand):
        if usada[e0] or wm[e0] <= 0 or rng.random() > siembra[e0]:
            continue
        a, b = E[e0]
        if grado[a] >= 3 or grado[b] >= 3:
            continue
        u_a, u_b = bool(en_red[a]), bool(en_red[b])
        usada[e0] = True
        en_red[a] = en_red[b] = True
        grado[a] += 1
        grado[b] += 1
        dab = V[b] - V[a]
        dab = dab / max(np.hypot(*dab), 1e-9)
        lb, ab_, fb = ([b], [], u_b) if u_b else _caminar(b, dab, V, E, ady, en_red, usada, dentro, sigue, rng, grado)
        la, aa_, fa = ([a], [], u_a) if u_a else _caminar(a, -dab, V, E, ady, en_red, usada, dentro, sigue, rng, grado)
        seq = la[::-1] + lb
        aris = aa_[::-1] + [e0] + ab_
        u_vu, u_ida = fa, fb
        partes = []
        for va, vb, e in zip(seq[:-1], seq[1:], aris):
            r = np.random.default_rng(int(semillas_e[e]))
            p = _arista_quebrada(V[min(va, vb)], V[max(va, vb)], r)
            partes.append(p if va < vb else p[::-1])
        # sin suavizar: el vértice de una unión en T queda exacto en las dos grietas
        poli = np.vstack([partes[0]] + [p[1:] for p in partes[1:]])
        cadenas.append((poli, u_vu, u_ida))
    # recortar a la zona; los cortes son extremos libres (se afilan). Rango: las grietas largas
    # (las primeras en abrirse) son las principales y van más abiertas.
    out = []
    shapely.prepare(zona)
    for poli, u0, u1 in cadenas:
        g = LineString(poli).intersection(zona)
        partes = [p for p in getattr(g, 'geoms', [g]) if p.geom_type == 'LineString' and not p.is_empty]
        for parte in partes:
            c = np.asarray(parte.coords)
            ini = u0 and np.hypot(*(c[0] - poli[0])) < 1e-6
            fin = u1 and np.hypot(*(c[-1] - poli[-1])) < 1e-6
            # un pedacito suelto (sin tocar otra grieta) se lee como raya: pide más largo
            if parte.length < (3.0 if (ini or fin) else 6.0):
                continue
            rango = float(np.clip((parte.length - 6.0) / 26.0, 0, 1))
            out.append((c, ini, fin, rango))
    # uniones (vértices donde se juntan 3 grietas) dentro de la zona
    iu = np.nonzero(grado >= 3)[0]
    uniones = V[iu[shapely.contains_xy(zona, V[iu, 0], V[iu, 1])]] if len(iu) else np.zeros((0, 2))
    return out, uniones


def _partir_zona(zona, ancho_red=None):
    """Parte ancha de la zona (shapely): donde mide al menos `ancho_red` mm de ancho y forma
    manchas de al menos AREA_RED_MIN mm². Ahí cabe una red de celdas; lo demás son franjas (hoja
    de la espada, aros, colas de las ramas), que se agrietan de lado a lado como escalera."""
    r = (ancho_red or ANCHO_RED) / 2
    ancha = zona.buffer(-r, quad_segs=8).buffer(r, quad_segs=8)
    partes = [p for p in getattr(ancha, 'geoms', [ancha])
              if p.geom_type == 'Polygon' and p.area >= AREA_RED_MIN]
    return shapely.union_all(partes) if partes else Polygon()


class _Rejilla:
    """Puntos de las grietas ya hechas (cada 0.3 mm) en una rejilla, para preguntar rápido
    «¿hay una grieta a menos de r mm?» mientras crece una nueva."""

    def __init__(self, celda=1.0):
        self.c = celda
        self.d = {}

    def agregar(self, pts, ident, paso=0.3):
        pts = np.asarray(pts, float)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
        ss = np.linspace(0, s[-1], max(2, int(s[-1] / paso) + 2))
        xs, ys = np.interp(ss, s, pts[:, 0]), np.interp(ss, s, pts[:, 1])
        for x, y in zip(xs, ys):
            self.d.setdefault((int(x // self.c), int(y // self.c)), []).append((x, y, ident))

    def cerca(self, p, r, excluir=()):
        """(distancia, punto) de la grieta más cercana a menos de r mm (o None), sin contar las
        grietas cuyo identificador está en `excluir`."""
        x, y = p
        k = int(math.ceil(r / self.c))
        ci, cj = int(x // self.c), int(y // self.c)
        mejor = None
        for di in range(-k, k + 1):
            for dj in range(-k, k + 1):
                for (qx, qy, ident) in self.d.get((ci + di, cj + dj), ()):
                    if ident in excluir:
                        continue
                    dd = math.hypot(qx - x, qy - y)
                    if dd < r and (mejor is None or dd < mejor[0]):
                        mejor = (dd, np.array([qx, qy]))
        return mejor


def _ancho_en(zona, q, n, tope):
    """Ancho de la zona desde el punto q de su orilla, medido hacia adentro en dirección n."""
    rayo = LineString([q - 0.05 * n, q + tope * n]).intersection(zona)
    mejor = 0.0
    for parte in getattr(rayo, 'geoms', [rayo]):
        if parte.geom_type == 'LineString' and not parte.is_empty:
            c = np.asarray(parte.coords)
            if np.hypot(*(c[0] - q)) < 0.3:
                mejor = max(mejor, parte.length)
    return mejor


def _propagar(p0, rumbo, tope, zona, rej, rng, ident, quiebre=9.0, paso=(0.9, 1.8), padre=None):
    """Hace crecer una grieta desde p0 con rumbo (radianes): tramos de `paso` mm, cada uno
    desviado al azar (`quiebre` grados, sin acumularse: zigzag alrededor de una línea casi
    derecha) más una deriva lenta. Se detiene al salir de la zona (el último tramo se corta en la
    orilla), al llegar a menos de 0.9 mm de otra grieta (se pega a ella: unión en T) o al pasar
    de `tope` mm. Una rama que nace de la grieta `padre` no se vuelve a pegar a ella en sus
    primeros 2.5 mm. Devuelve (puntos N×2, terminó_en_unión)."""
    pts, largo = [np.asarray(p0, float)], 0.0
    while largo < tope:
        d = rng.uniform(*paso)
        rumbo += math.radians(rng.normal(0, 4))
        a = rumbo + math.radians(rng.normal(0, quiebre))
        if rng.random() < 0.3:             # quiebre marcado: la grieta es angulosa, no ondulada
            a += math.radians(rng.choice([-1, 1]) * rng.uniform(18, 32))
        nuevo = pts[-1] + d * np.array([math.cos(a), math.sin(a)])
        if not shapely.contains_xy(zona, *nuevo):
            c = LineString([pts[-1], nuevo]).intersection(zona)
            c = [g for g in getattr(c, 'geoms', [c]) if g.geom_type == 'LineString' and not g.is_empty]
            if c:
                fin = np.asarray(c[0].coords)[-1]
                if np.hypot(*(fin - pts[-1])) > 0.05:
                    pts.append(fin)
            return np.array(pts), False
        hit = rej.cerca(nuevo, 0.9, excluir=(ident, padre) if largo < 2.5 else (ident,))
        if hit is not None and largo > 0.5:
            pts.append(hit[1])
            return np.array(pts), True
        pts.append(nuevo)
        largo += d
    return np.array(pts), False


def _largo(pts):
    return float(np.hypot(*np.diff(pts, axis=0).T).sum()) if len(pts) > 1 else 0.0


def _escalera(semilla, densidad, zona, campo, existentes, ancho_red=None):
    """Grietas transversales en las franjas angostas de la zona: nacen en la orilla, cruzan la
    franja en zigzag casi derecho y terminan en la otra orilla, en otra grieta (unión en T) o a
    medio camino (grieta parcial, más común donde hay poco desgaste). En franjas de 5 mm o más,
    algunas se bifurcan cerca de una orilla (solo si la rama llega a la orilla). Nada corre a lo
    largo de la franja: en una tira angosta, dos transversales unidas por una tercera se leen
    como «H» o «I». Separación irregular (log-normal, mínimo 2.6 mm). Devuelve piezas como
    `_red_de_grietas`."""
    ancho_red = ancho_red or ANCHO_RED
    rng = np.random.default_rng([semilla, 37])
    shapely.prepare(zona)
    # ruidos propios: dónde se amontonan las grietas (tramos con varias juntas y tramos largos
    # sin ninguna) y hacia dónde se inclinan (las vecinas comparten inclinación, como si la tela
    # se hubiera estirado igual ahí): así la franja no se lee como regla ni como escalera de mano
    amontona = Ruido(np.random.default_rng([semilla, 43]), zona.bounds, 24.0, octavas=2)
    inclina = Ruido(np.random.default_rng([semilla, 47]), zona.bounds, 40.0, octavas=2)
    rej = _Rejilla()
    for i, (p, *_) in enumerate(existentes):
        rej.agregar(p, -1 - i)
    # siembra a lo largo de las orillas, más junta donde hay más desgaste
    sem = []
    for poli in getattr(zona, 'geoms', [zona]):
        if poli.geom_type != 'Polygon':
            continue
        for an in [poli.exterior] + list(poli.interiors):
            L = an.length
            s = rng.uniform(0, 4)
            while s < L:
                q = np.array(an.interpolate(s).coords[0])
                w = float(campo(q[0], q[1]))
                # separación irregular (log-normal): a veces dos grietas juntas, a veces un tramo
                # largo sin ninguna; así no se lee como regla o escalera de mano
                paso = (11.5 - 7.0 * w * (0.55 + 0.6 * densidad)) * float(np.clip(
                    math.exp(rng.normal(0, 0.55) - 0.9 * float(amontona(q[0], q[1]))), 0.4, 2.8))
                a = np.array(an.interpolate(max(0.0, s - 0.5)).coords[0])
                b = np.array(an.interpolate(min(L, s + 0.5)).coords[0])
                t = (b - a) / max(np.hypot(*(b - a)), 1e-9)
                n = np.array([-t[1], t[0]])
                if not shapely.contains_xy(zona, *(q + 0.2 * n)):
                    n = -n
                sem.append((q, n, w, paso))
                s += paso
    piezas, trans = [], []
    ident = 0
    for j in rng.permutation(len(sem)):
        q, n, w, paso = sem[j]
        if w <= 0.02 or rng.random() > np.clip((0.3 + 0.9 * densidad) * w ** 0.6, 0, 1):
            continue
        if rej.cerca(q, max(2.6, 0.6 * paso)) is not None:
            continue
        ancho = _ancho_en(zona, q, n, ancho_red * 1.6)
        if ancho < 1.4 or ancho > ancho_red * 1.2:
            continue                       # muy angosta, o ya es parte ancha (ahí va la red)
        # pocas parciales (las que se quedan a medio camino se leen como guion suelto)
        parcial = rng.random() < 0.08 + 0.2 * (1 - w)
        tope = ancho * (rng.uniform(0.4, 0.75) if parcial else 1.7)
        rumbo = math.atan2(n[1], n[0]) + math.radians(30 * float(inclina(q[0], q[1])) + rng.normal(0, 9))
        ident += 1
        # tramos cortos y quebrados: en una franja la grieta mide 3-6 mm y con pasos largos
        # saldría casi recta (un guion); con quiebres se lee como cuarteadura
        pts, union = _propagar(q, rumbo, tope, zona, rej, rng, ident, quiebre=10.0, paso=(0.7, 1.5))
        if _largo(pts) < (3.0 if parcial or union else 2.4):
            continue                       # una grieta suelta muy corta se lee como punto o guion
        rej.agregar(pts, ident)
        # la grieta se abrió desde la orilla: ahí va ancha (sin afilar) y se afila hacia su
        # punta; así no se lee como guion suelto con las dos puntas redondas
        piezas.append((pts, True, union, 0.35))
        trans.append((pts, w, paso, ident))
        # bifurcación: una rama sale cerca de un extremo, abierta 25-45°, hasta la orilla
        if not parcial and ancho >= 5.0 and rng.random() < 0.15 * w * densidad:
            s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
            u = rng.choice([rng.uniform(0.15, 0.35), rng.uniform(0.65, 0.85)])
            k = int(np.searchsorted(s, u * s[-1]))
            k = min(max(k, 1), len(pts) - 2)
            d = pts[k + 1] - pts[k - 1]
            base = math.atan2(d[1], d[0])
            if u < 0.5:
                base += math.pi            # la rama va hacia la orilla más cercana
            rumbo_r = base + rng.choice([-1, 1]) * math.radians(rng.uniform(25, 45))
            ident += 1
            r_pts, r_union = _propagar(pts[k], rumbo_r, ancho, zona, rej, rng, ident, padre=trans[-1][3])
            # solo si llega a la orilla: pegada a la grieta vecina haría una celdita (una «A»)
            if not r_union and 1.5 < _largo(r_pts):
                rej.agregar(r_pts, ident)
                piezas.append((r_pts, True, r_union, 0.2))
    return piezas


def _sin_garabatos(piezas, borde=None):
    """Quita los grupos de grietas que se leerían como letras o signos sueltos: una «Y», «T»,
    «H» o aro chico flotando a media tinta. Se queda con los grupos de al menos 12 mm, con los de
    7.5 a 12 mm que tienen pocas puntas sueltas (3 o menos) y con las grietas sueltas casi rectas
    de al menos 3 mm.

    Con `borde` (orilla de la zona agrietable): una grieta sola que no llega a la orilla por
    ningún lado y mide menos de 10 mm también se va. Sus dos puntas quedan redondas (no se pueden
    afilar a cero sin que se tape el hueco) y a media tinta se lee como guion o garabato, no como
    grieta: las grietas reales nacen en una orilla o en otra grieta."""
    if not piezas:
        return piezas
    lineas = [LineString(p[0]) for p in piezas]
    arbol = shapely.STRtree(lineas)
    a, b = arbol.query(lineas, predicate='dwithin', distance=0.05)
    padre = list(range(len(lineas)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    for i, j in zip(a, b):
        ri, rj = raiz(int(i)), raiz(int(j))
        if ri != rj:
            padre[rj] = ri
    grupos = {}
    for i in range(len(lineas)):
        grupos.setdefault(raiz(i), []).append(i)
    quedan = []
    for idx in grupos.values():
        cajas = np.array([lineas[i].bounds for i in idx])
        lado = max(cajas[:, 2].max() - cajas[:, 0].min(), cajas[:, 3].max() - cajas[:, 1].min())
        diag = math.hypot(cajas[:, 2].max() - cajas[:, 0].min(), cajas[:, 3].max() - cajas[:, 1].min())
        total = sum(lineas[i].length for i in idx)
        libres = sum((not piezas[i][1]) + (not piezas[i][2]) for i in idx)
        if borde is not None and len(idx) == 1 and total < 10.0:
            c = piezas[idx[0]][0]
            if min(borde.distance(Point(c[0])), borde.distance(Point(c[-1]))) > 0.4:
                continue
        if lado >= 12.0 or (lado >= 7.5 and libres <= 3) or (diag >= 3.0 and total <= 1.3 * diag):
            quedan += idx
    return [piezas[i] for i in sorted(quedan)]


def _cuerpo_grieta(pts, anchos, tramo=0.5):
    """Polígono (shapely) de una grieta de ancho variable: la línea se parte en tramos de ~0.5 mm
    y cada uno se engrosa con su ancho y uniones redondas. A diferencia de un Trazo, en los
    quiebres el ancho nunca se angosta (no deja «canales» que se tapen al imprimir)."""
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    n = max(1, int(round(s[-1] / tramo)))
    cortes = np.searchsorted(s, np.linspace(0, s[-1], n + 1))
    cortes[0], cortes[-1] = 0, len(pts) - 1
    lineas, radios = [], []
    for a, b in zip(cortes[:-1], cortes[1:]):
        if b <= a:
            continue
        lineas.append(LineString(pts[a:b + 1]))
        radios.append(float(np.mean(anchos[a:b + 1])) / 2)
    return shapely.union_all(shapely.buffer(np.array(lineas, dtype=object), np.array(radios), quad_segs=6))


def _anchos(base):
    """Ancho final de la grieta: máximo suave (norma 4) entre el perfil y GRIETA_MIN, igual que
    el `minimo` de un Trazo: las puntas quedan redondas de GRIETA_MIN y lo demás sin escalón."""
    return (np.maximum(base, 0) ** 4 + GRIETA_MIN ** 4) ** 0.25


def _astilla(pts, s, an, rng):
    """Astilla que se cayó de la orilla de una grieta: triángulo bajo y alargado (1.6-3.2 mm de
    largo, 0.35-0.7 mm de alto) pegado a un lado, así la grieta se ensancha de un lado como
    tinta desportillada y no como una bolita."""
    L = float(s[-1])
    s0 = rng.uniform(0.15, 0.85) * L
    largo = rng.uniform(1.6, 3.2)
    lado = rng.choice([-1, 1])
    sa, sb = max(0.0, s0 - largo * rng.uniform(0.35, 0.65)), min(L, s0 + largo / 2)
    ss = np.linspace(sa, sb, 7)
    p = np.stack([np.interp(ss, s, pts[:, 0]), np.interp(ss, s, pts[:, 1])], 1)
    t = np.gradient(p, axis=0)
    nrm = np.stack([t[:, 1], -t[:, 0]], 1) / np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-9)[:, None]
    w = np.interp(ss, s, an) / 2
    alto = rng.uniform(0.35, 0.7) * np.sin(np.linspace(0, math.pi, 7)) ** rng.uniform(0.6, 1.2)
    borde = p + lado * nrm * (w + alto)[:, None]
    adentro = p[::-1] - lado * nrm[::-1] * 0.05
    g = Polygon(np.vstack([borde, adentro]))
    return g if g.is_valid else g.buffer(0)


def _grietas(caja, semilla, densidad, zona, campo, zona_escalera=None):
    """Grietas como (geometría shapely de huecos, lista de líneas centrales). `zona`: donde van
    las líneas centrales de la red; `zona_escalera`: donde van las de las grietas transversales
    (puede ser un poco más grande: sus puntas son angostas). Sin ella, la misma `zona`.

    Además de las líneas, lo gastado se «desmorona» un poco: esquinas de celda desportilladas en
    las uniones y mellas chicas (1-1.5 mm) en las orillas de las grietas, así el ancho de la
    grieta no queda parejo como línea dibujada."""
    rng = np.random.default_rng([semilla, 31])
    # red de celdas en lo ancho (un poco metida en las franjas para que no corte en seco) y
    # escalera de grietas transversales en las franjas
    ancha = _partir_zona(zona)
    zesc = zona if zona_escalera is None else zona_escalera
    piezas, uniones = [], np.zeros((0, 2))
    if not ancha.is_empty:
        # la red llega hasta donde llegan las puntas de la escalera: las grietas que salen hacia
        # la orilla la cruzan casi toda (se afinan al final) y no quedan celdas «flotando» en
        # una banda al centro de la tinta
        zona_red = ancha.buffer(2.0, quad_segs=8).intersection(zesc)
        piezas, uniones = _red_de_grietas(caja, semilla, densidad, zona_red, campo)
    piezas = piezas + _escalera(semilla, densidad, zesc, campo, piezas)
    piezas = _sin_garabatos(piezas, zesc.boundary)
    cuerpos, lineas, mellas = [], [], []
    for pts, ini, fin, rango in piezas:
        u, w = _perfil_grieta(pts, campo, rng, ini, fin, densidad, rango)
        an = _anchos(w)
        cuerpos.append(_cuerpo_grieta(pts, an))
        lineas.append(LineString(pts))
        # mellas en las orillas (más en lo más gastado)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
        wm = float(np.mean(campo(pts[:, 0], pts[:, 1])))
        # (en una grieta corta, una mella se leería como perilla: «T» o alfiler)
        for _ in range(int(rng.poisson(s[-1] / 14.0 * densidad * wm ** 1.5)) if s[-1] >= 6.0 else 0):
            mellas.append(_astilla(pts, s, an, rng))
    for p in uniones:
        wv = float(campo(p[0], p[1]))
        if rng.random() < (0.05 + 0.4 * densidad) * wv:
            mellas.append(_hojuela(p + rng.normal(0, 0.15, 2), rng.uniform(0.45, 0.7), rng, alargar=1.2, lados=(3, 5)))
    if not cuerpos:
        return Polygon(), []
    g = shapely.union_all(cuerpos)
    if mellas:
        # las mellas no salen del área de las grietas (la orilla de la tinta queda entera), se
        # abren junto con las grietas (sin picos de menos de 0.56 mm) y solo quedan las que
        # siguen pegadas a una grieta: un puntito suelto se leería como polvo
        lim = zona.buffer(GRIETA_MAX / 2, quad_segs=8)
        m = shapely.union_all(mellas).intersection(lim)
        m = g.union(m).buffer(-0.28, quad_segs=4).buffer(0.28, quad_segs=4).difference(g)
        shapely.prepare(g)
        pegadas = [p for p in getattr(m, 'geoms', [m])
                   if p.geom_type == 'Polygon' and p.area > 0.05 and g.distance(p) < 0.02]
        if pegadas:
            g = g.union(shapely.union_all(pegadas).buffer(0.01, quad_segs=4))
    return g, lineas


def grietas(caja, semilla=0, densidad=0.5, zona=None, campo=None):
    """Red de cuarteaduras de plastisol viejo dentro de `caja` (x0, y0, x1, y1 mm), como Forma de
    HUECOS (réstala a la tinta). Donde la zona es ancha: celdas tipo Voronoi de 4 a 12 mm, orillas
    quebradas; cada grieta nace en una arista y crece hacia los dos lados hasta chocar con otra
    (unión en T) o apagarse. Donde es una franja angosta: grietas que la cruzan de lado a lado.
    Ancho de GRIETA_MIN a GRIETA_MAX: más abiertas las principales y las de lo más gastado.

    densidad: 0..1, cuántas grietas y qué tan cerradas son las celdas.
    zona: región (Forma o shapely) donde pueden ir las LÍNEAS CENTRALES de las grietas (el hueco
      queda dentro de la zona engrosada GRIETA_MAX/2). Sin zona: toda la caja.
    campo: función (x, y) → desgaste 0..1 (ver `campo_desgaste`); sin campo se crea uno.
    """
    if isinstance(zona, T.Forma):
        zona = zona.a_shapely()
    if zona is None:
        zona = box(*caja)
    if campo is None:
        campo = campo_desgaste(caja, semilla, densidad, zona)
    g, _ = _grietas(caja, semilla, densidad, zona, campo)
    return T.Forma.de_shapely(g)


# ================================================================ desconchados

def _hojuela(c, r, rng, alargar=1.5, lados=(5, 9)):
    """Hoyo anguloso (lo que deja una escama de tinta al caerse): 5-8 lados rectos, algo alargado
    (con 4 lados sale un rombo que se lee como dibujado)."""
    n = int(rng.integers(*lados))
    ang = np.sort((np.linspace(0, 2 * math.pi, n, endpoint=False)
                   + rng.uniform(-0.35, 0.35, n) * 2 * math.pi / n) % (2 * math.pi))
    rad = r * rng.uniform(0.6, 1.0, n)
    p = np.stack([np.cos(ang) * rad, np.sin(ang) * rad], 1)
    p[:, 0] *= rng.uniform(1.0, alargar)
    a = rng.uniform(0, math.pi)
    m = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
    g = Polygon(p @ m.T + c)
    if not g.is_valid:
        g = g.convex_hull
    # rincones apenas suavizados (un pico de hueco de 0 mm se tapa al imprimir)
    return g.buffer(0.15, quad_segs=4).buffer(-0.15, quad_segs=4)


def _partir(celda, hacia, rng, area=(2.5, 16.0)):
    """Pedazo de `celda` cortado por una quiebra casi recta (polilínea con quiebres de ~0.25 mm):
    el lado más cercano a `hacia`, si su área cae en `area` (mm²); si no, None."""
    cx, cy = celda.centroid.x, celda.centroid.y
    x0, y0, x1, y1 = celda.bounds
    D = math.hypot(x1 - x0, y1 - y0) + 2
    for _ in range(6):
        a = rng.uniform(0, math.pi)
        t = np.array([math.cos(a), math.sin(a)])
        n = np.array([-t[1], t[0]])
        o = np.array([cx, cy]) + n * rng.normal(0, 0.25) * math.sqrt(celda.area)
        u = np.linspace(-D, D, 9)
        linea = o + np.outer(u, t) + np.outer(rng.normal(0, 0.25, 9), n)
        lado = np.sign((np.asarray(hacia) - o) @ n) or 1.0
        semi = Polygon(np.vstack([linea, linea[::-1] + lado * n * 2 * D]))
        if not semi.is_valid:
            semi = semi.buffer(0)
        pz = celda.intersection(semi).buffer(-0.3, quad_segs=4).buffer(0.3, quad_segs=4)
        if area[0] <= pz.area <= area[1]:
            return pz
    return None


def desconchados(caja, semilla=0, intensidad=0.5, zona=None, campo=None, grietas_=None, n=None):
    """Racimos de desconchados en lo más gastado, como Forma de HUECOS:
    - con `grietas_`: 1-3 celdas de tinta (rodeadas de grietas) que se cayeron enteras o a la
      mitad, partidas por una quiebra casi recta: hoyos angulosos que siguen la red;
    - escamas chicas (1-2 mm) en la orilla de las grietas, separadas entre sí (sin «manchas»);
      sin celdas cerca, una escama grande (2.5-4.5 mm) sobre la grieta.

    zona: región donde deben caber completos (Forma o shapely). campo: desgaste 0..1.
    grietas_: huecos de las grietas (Forma o shapely), opcional. n: número de racimos (por
    omisión crece con la intensidad y con el área de la zona)."""
    if isinstance(zona, T.Forma):
        zona = zona.a_shapely()
    if zona is None:
        zona = box(*caja)
    if campo is None:
        campo = campo_desgaste(caja, semilla, intensidad, zona)
    if isinstance(grietas_, T.Forma):
        grietas_ = grietas_.a_shapely() if not grietas_.vacia else None
    rng = np.random.default_rng([semilla, 41])
    if zona.is_empty:
        return T.Forma()
    m = _muestras(zona, 1.5)
    # los racimos van en la tinta ancha (entre celdas de grietas); en una franja angosta un hoyo
    # suelto se leería como un punto dibujado
    ancha = _partir_zona(zona.buffer(-(GRIETA_MAX / 2 + 0.02), quad_segs=8))
    if not ancha.is_empty and len(m):
        z_c = ancha.buffer(1.0, quad_segs=8)
        shapely.prepare(z_c)
        m = m[shapely.contains_xy(z_c, m[:, 0], m[:, 1])]
    if len(m) == 0:
        return T.Forma()
    w = campo(m[:, 0], m[:, 1])
    if n is None:
        n = int(round(intensidad ** 1.6 * (1.5 + zona.area / 1500.0)))
    # centros: lo más gastado y, si hay grietas, sobre una grieta; separados ≥ 25 mm
    puntaje = w + rng.uniform(0, 0.25, len(w))
    if grietas_ is not None:
        cerca = shapely.dwithin(grietas_, shapely.points(m), 1.0)
        puntaje = puntaje + 0.5 * cerca
    centros = []
    for i in np.argsort(-puntaje):
        if len(centros) >= n or w[i] <= 0.2:
            break
        if all(np.hypot(*(m[i] - c)) > 25 for c in centros):
            centros.append(m[i])
    borde = grietas_.boundary if grietas_ is not None else None
    celdas = []
    if grietas_ is not None:
        # celdas de tinta rodeadas por completo de grietas (no tocan la orilla de la zona)
        resto = zona.difference(grietas_)
        orilla = zona.boundary
        for p in getattr(resto, 'geoms', [resto]):
            if p.geom_type == 'Polygon' and 3.0 < p.area < 90.0 and p.distance(orilla) > 0.3:
                celdas.append(p)
    shapely.prepare(zona)
    hoyos = []
    for c in centros:
        wc = float(campo(c[0], c[1]))
        R = 4.0 + 5.0 * wc
        propias = []
        # 1) pedazos de celda: la tinta se cae por celdas (orillas = grietas) o por media celda
        #    (una quiebra casi recta la parte); así el hoyo es anguloso y sigue la red
        if celdas:
            dist = np.array([p.distance(Point(c)) for p in celdas])
            n_c = int(rng.random() < 0.55 + 0.4 * intensidad * wc) + int(rng.random() < 0.25 * intensidad * wc)
            for j in np.argsort(dist)[:n_c]:
                if dist[j] > R:
                    break
                cel = celdas[j]
                if cel.area <= 12.0 and rng.random() < 0.35:
                    pz = cel
                else:
                    pz = _partir(cel, c, rng, area=(2.5, 16.0))
                if pz is not None and not pz.is_empty:
                    propias.append(pz.buffer(0.05, quad_segs=4))
        # 2) escamas chicas en la orilla de las grietas, separadas (sin juntarse en mancha)
        k = (0 if propias else 1) + int(rng.integers(0, 2) + 1.5 * wc * intensidad)
        for j in range(k):
            grande = j == 0 and not propias
            d = 0.0 if grande else rng.uniform(1.5, R)
            a = rng.uniform(0, 2 * math.pi)
            p = c + d * np.array([math.cos(a), math.sin(a)])
            r = rng.uniform(1.2, 2.2) if grande else rng.uniform(0.55, 1.0)
            if borde is not None:
                q = nearest_points(borde, Point(p))[0]
                if q.distance(Point(p)) < 3.0:
                    # la escama se desprende desde la orilla de la grieta hacia la tinta
                    p = np.array(q.coords[0]) + rng.normal(0, 0.2, 2)
            h = _hojuela(p, r, rng)
            if not zona.contains(h):
                # recortada a la zona (la orilla de la tinta queda entera); sin astillas
                h = h.intersection(zona).buffer(-0.3, quad_segs=4).buffer(0.3, quad_segs=4)
            if h.area < 0.8 or any(h.distance(o) < 1.6 for o in propias):
                continue
            propias.append(h)
        hoyos += propias
    if not hoyos:
        return T.Forma()
    return T.Forma.de_shapely(shapely.union_all(hoyos))


# ================================================================ todo junto

def _quitar_migajas(forma, zona, isla=ISLA_MIN, hoyo=0.9):
    """Quita las islas de tinta de menos de `isla` mm (lado mayor de su caja) y tapa los huecos de
    menos de `hoyo` mm que dejó el desgaste. Solo toca lo que está dentro de `zona` (el dibujo
    original queda igual) y con booleanas de pathops (las curvas de afuera no se re-muestrean)."""
    zp = zona.buffer(0.1, quad_segs=4)
    shapely.prepare(zp)
    quitar, tapar = [], []
    g = forma.a_shapely()
    for p in getattr(g, 'geoms', [g]):
        if p.geom_type != 'Polygon' or p.is_empty:
            continue
        x0, y0, x1, y1 = p.bounds
        if max(x1 - x0, y1 - y0) < isla and zp.contains(p):
            quitar.append(p)
            continue
        for r in p.interiors:
            a0, b0, a1, b1 = r.bounds
            if max(a1 - a0, b1 - b0) < hoyo and zp.contains(Polygon(r)):
                tapar.append(Polygon(r))
    if quitar:
        forma = forma - T.Forma.de_shapely(shapely.union_all(quitar).buffer(0.02, quad_segs=4))
    if tapar:
        forma = forma | T.Forma.de_shapely(shapely.union_all(tapar).buffer(0.02, quad_segs=4))
    return forma


def _asentar_huecos(hg, r=0.3):
    """Arregla lo que no imprime entre huecos vecinos: la tinta de menos de 2r mm que quedó entre
    dos huecos se cae también (cierre de los huecos) y las «cinturas» de hueco más angostas que
    0.5 mm (dos puntas de grieta casi tocándose, aunque sea en un solo punto) se abren a
    ~0.7 mm."""
    hg = hg.buffer(r, quad_segs=8).buffer(-r, quad_segs=8)
    for _ in range(3):
        abierto = hg.buffer(-0.27, quad_segs=8).buffer(0.27, quad_segs=8)
        cintura = hg.difference(abierto.buffer(0.01, quad_segs=4))
        cintura = [p for p in getattr(cintura, 'geoms', [cintura]) if p.area > 1e-6]
        if not cintura:
            break
        hg = hg.union(shapely.union_all(cintura).buffer(0.3, quad_segs=8))
        hg = hg.buffer(r, quad_segs=8).buffer(-r, quad_segs=8)
    return hg


def zona_agrietable(forma, margen=MARGEN, ancho_min=ANCHO_MIN):
    """Interior de la tinta ancha (shapely): la forma encogida `margen` mm y abierta para que solo
    queden partes de al menos `ancho_min` mm de ancho en la forma original."""
    g = forma.a_shapely() if isinstance(forma, T.Forma) else forma
    inter = g.buffer(-margen, quad_segs=12)
    ro = max(0.0, (ancho_min - 2 * margen) / 2)
    if ro > 0:
        inter = inter.buffer(-ro, quad_segs=12).buffer(ro, quad_segs=12)
    return inter


def desgastar(forma, semilla=0, intensidad=0.5, margen=MARGEN, ancho_min=ANCHO_MIN, desconchar=True):
    """Versión «vintage cuarteada» de una Forma de una tinta (vector exacto, alfa duro).

    intensidad: 0..1. ~0.35 desgaste ligero (algunas zonas cuarteadas), ~0.55 prenda muy lavada,
      ~0.8 muy viejo (casi todo cuarteado y con desconchados).
    margen: mm de tinta intacta junto a toda orilla. ancho_min: solo se agrieta la tinta al menos
      así de ancha (los trazos finos y las puntas quedan intactos).
    Devuelve una Forma lista para `trazos.exportar`."""
    forma = T.como_forma(forma)
    intensidad = float(np.clip(intensidad, 0, 1))
    if intensidad <= 0:
        return forma
    zona = zona_agrietable(forma, margen, ancho_min)
    if zona.is_empty:
        return forma
    caja = zona.bounds
    campo = campo_desgaste(caja, semilla, intensidad, zona)
    zona_espina = zona.buffer(-GRIETA_MAX / 2 - 0.02, quad_segs=12)
    hg, _ = _grietas(caja, semilla, intensidad, zona_espina, campo, zona_escalera=zona)
    if desconchar and not hg.is_empty:
        hg = hg.union(desconchados(caja, semilla, intensidad, zona, campo, hg).a_shapely())
    # las puntas de las grietas transversales (0.6 mm) llegan a ~0.9 mm de la orilla; nada pasa
    # de ahí: el contorno queda entero
    tope = forma.a_shapely().buffer(-(margen - GRIETA_MIN / 2 - 0.05), quad_segs=12)
    # el recorte puede dejar astillas de hueco más angostas que 0.5 mm: fuera. Después se
    # asientan los huecos (solo crecen: cierran tinta de menos de 0.6 mm entre dos huecos y
    # ensanchan cinturas); en ese orden nada vuelve a abrir un cuello de tinta
    hg = hg.intersection(tope).buffer(-0.27, quad_segs=8).buffer(0.27, quad_segs=8)
    hg = _asentar_huecos(hg)
    res = _quitar_migajas(forma - T.Forma.de_shapely(hg), zona)
    return res.limpiar()


# ================================================================ leer SVG de una tinta

_TOKEN = re.compile(r'[MmLlCcZzHhVv]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')


def _path_de_d(d, p):
    """Agrega a `p` (pathops.Path) los subcaminos de un atributo d (M, L, H, V, C, Z; absolutos o
    relativos)."""
    tok = _TOKEN.findall(d)
    i, cmd = 0, None
    x = y = sx = sy = 0.0
    abierto = False

    def num():
        nonlocal i
        v = float(tok[i])
        i += 1
        return v
    while i < len(tok):
        t = tok[i]
        if t.isalpha():
            cmd = t
            i += 1
            if cmd in 'Zz':
                if abierto:
                    p.close()
                    abierto = False
                x, y = sx, sy
                continue
        rel = cmd.islower()
        c = cmd.upper()
        if c == 'M':
            a, b = num(), num()
            x, y = (x + a, y + b) if rel else (a, b)
            if abierto:
                p.close()
            p.moveTo(x, y)
            sx, sy, abierto = x, y, True
            cmd = 'l' if rel else 'L'        # pares siguientes = líneas
        elif c == 'L':
            a, b = num(), num()
            x, y = (x + a, y + b) if rel else (a, b)
            p.lineTo(x, y)
        elif c == 'H':
            a = num()
            x = x + a if rel else a
            p.lineTo(x, y)
        elif c == 'V':
            b = num()
            y = y + b if rel else b
            p.lineTo(x, y)
        elif c == 'C':
            v = [num() for _ in range(6)]
            if rel:
                v = [v[k] + (x if k % 2 == 0 else y) for k in range(6)]
            p.cubicTo(*v)
            x, y = v[4], v[5]
        else:
            raise ValueError('comando SVG no soportado: %s' % cmd)
    if abierto:
        p.close()


def leer_svg(ruta):
    """Forma desde un SVG de una tinta (como los que escribe `trazos.exportar`): junta todos los
    <path> con regla par-impar. Las medidas quedan en mm del lienzo del SVG (viewBox en mm)."""
    with open(ruta) as fh:
        txt = fh.read()
    p = pathops.Path()
    for d in re.findall(r'<path\b[^>]*?\sd="([^"]+)"', txt):
        _path_de_d(d, p)
    p.fillType = pathops.FillType.EVEN_ODD
    return T.Forma(pathops.simplify(p, fix_winding=True))


# ================================================================ demo

def _recorte_denso(m, k_mm=60.0, dpi=T.DPI, ref=None):
    """Ventana (y0, x0, y1, x1 en px) de k_mm × k_mm donde el desgaste quitó más tinta
    (comparando con la máscara `ref` sin desgaste)."""
    k = int(round(k_mm * dpi / 25.4))
    dif = (ref & ~m) if ref is not None else ~m
    h, w = m.shape
    paso = max(1, k // 6)
    C = np.zeros((h + 1, w + 1), np.int64)
    C[1:, 1:] = np.cumsum(np.cumsum(dif, 0), 1)
    mejor, pos = -1, (0, 0)
    for y in range(0, max(1, h - k), paso):
        for x in range(0, max(1, w - k), paso):
            s = C[y + k, x + k] - C[y, x + k] - C[y + k, x] + C[y, x]
            if s > mejor:
                mejor, pos = s, (y, x)
    y, x = pos
    return y, x, min(h, y + k), min(w, x + k)


if __name__ == '__main__':
    import time
    from PIL import Image
    args = sys.argv[1:]

    def _opcion(nombre, defecto):
        if nombre in args:
            i = args.index(nombre)
            v = args[i + 1]
            del args[i:i + 2]
            return v
        return defecto
    import tempfile
    semilla = int(_opcion('--semilla', 3))
    nombre_pieza = _opcion('--pieza', '11-espada-gloria')
    ruta_svg = _opcion('--svg', None)
    if ruta_svg:
        nombre_pieza = os.path.splitext(os.path.basename(ruta_svg))[0]
    salida = args[0] if args else os.path.join(tempfile.gettempdir(), 'desgaste-demo')
    intensidades = [float(a) for a in args[1:]] or [0.35, 0.55, 0.8]
    repo = os.path.abspath(os.path.join(AQUI, '..', '..', '..', '..'))
    if os.path.abspath(salida).startswith(repo + os.sep):
        sys.exit('la demo no escribe dentro del repositorio: usa una carpeta temporal')
    pieza = ruta_svg or os.path.join(AQUI, '..', '..', 'estampados-oscuros', 'svg', nombre_pieza + '.svg')
    t0 = time.time()
    base = leer_svg(pieza)
    print('pieza %s leída: %.1f s, área de tinta %.0f mm²' % (nombre_pieza, time.time() - t0, base.area()))
    ref = T.rasterizar(T.curvas_bezier(base), T.lienzo_de(base))
    os.makedirs(os.path.join(salida, 'revision'), exist_ok=True)
    for it in intensidades:
        t0 = time.time()
        f = desgastar(base, semilla=semilla, intensidad=it)
        nombre = '%s-desgaste-%02d' % (nombre_pieza, round(it * 100))
        r = T.exportar(f, salida, nombre, titulo='%s · vintage %.2f' % (nombre_pieza, it),
                       carpeta_revision=os.path.join(salida, 'revision'),
                       nota='RELIQ · desgaste vintage (grietas) · una tinta · tamaño real')
        m = r['mascara']
        mismo = ref.shape == m.shape
        quitado = 1 - m.sum() / max(1, ref.sum()) if mismo else float('nan')
        print('%s: %.1f s  tinta quitada %.1f %%  revisión %s  %s' % (
            nombre, time.time() - t0, 100 * quitado, r['revision']['conteo'] or 'sin errores',
            'OK' if r['revision']['ok'] else 'CON ERRORES'))
        # recorte 1:1 (300 dpi) de la zona más agrietada, sobre tela negra, y miniatura de 200 px
        if mismo:
            y0, x0, y1, x1 = _recorte_denso(m, 60.0, ref=ref)
            T.vista_tela(m[y0:y1, x0:x1], os.path.join(salida, 'recortes', nombre + '-1a1.png'),
                         alto_px=10 ** 5, margen_mm=0, tinta=T.COLORES['hueso'])
        im = Image.open(r['vistas'][0])
        im.resize((round(im.width * 200 / im.height), 200), Image.LANCZOS).save(
            os.path.join(salida, 'vistas', nombre + '-200px.png'))
