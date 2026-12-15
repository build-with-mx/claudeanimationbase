"""Espalda A · Corazón de las siete espadas (espalda, lienzo 30 × 38 cm).

Sagrado Corazón atravesado por siete dagas, como la Dolorosa: las hojas entran al corazón y los
puños salen en abanico (3 a cada lado y una abajo). Corona de espinas trenzada alrededor del
corazón, llamas arriba con una cruz de espinas y, detrás, un resplandor de custodia (rayos rectos
y ondulados alternados) en forma de óvalo en punta. Mismo trazo áspero y espinoso que las letras
RELIQ. Orden de atrás hacia delante: rayos, corona (lo de atrás), dagas, llamas, cruz, corazón,
corona (lo de delante). Cada objeto recorta un hueco antes de ponerse (`encima`).

Borrador rápido (sin vectores): BORRADOR=1 python3 .../espalda_corazon.py
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from comun import D, np, salida
from gorro_cruz import cruz_espinas
import vector

ANCHO, ALTO = 300, 380
HC = np.array([0.0, 20.0])          # centro del corazón (un poco abajo del centro del lienzo)
ANCHO_COR = 142.0                   # ancho del corazón
RC = np.array([0.0, -4.0])          # centro del resplandor
BORRADOR = os.environ.get('BORRADOR')
TMP = '/tmp/claude-0/s/060529322937/scratchpad/chamarra/agentes/espalda-corazon'


def encima(L, formas, margen=1.3):
    """Pone las formas delante de lo que ya hay: primero recorta un hueco alrededor."""
    L.quitar(formas, margen=margen)
    L.poner(formas)


def centroide(f):
    return np.asarray(f, float).mean(0)


def mezclar(L, otro, region=None):
    """L = L o (otro y región): pega la tinta de otro lienzo, solo dentro de la región."""
    im = otro.img if region is None else ImageChops.multiply(otro.img, region)
    L.img = ImageChops.lighter(L.img, im)
    L.d = ImageDraw.Draw(L.img)


def region(L, poligono, margen=0.0):
    R = D.Lienzo(ANCHO, ALTO, L.px_mm, L.sobre)
    R.poner(poligono, margen=margen)
    return R.img


# ---------------------------------------------------------------- corazón

def contorno_corazon():
    """Corazón serio: hombros anchos con la muesca poco honda (de ahí salen las llamas), punta
    larga y afilada un poco a la derecha, lóbulo izquierdo apenas más alto."""
    p = D.corazon((0, 0), ANCHO_COR, n=1200, punta=1.32)
    x, y = p[:, 0].copy(), p[:, 1].copy()
    arriba = np.clip(-y / 25.0, 0, 1) ** 1.5                  # peso suave: solo la mitad de arriba
    y -= 13.0 * np.exp(-(x / (ANCHO_COR * 0.15)) ** 2) * arriba
    # punta en V recta (sin el pellizco de la curva clásica): lados rectos en el último 30 %
    ymax = y.max()
    v = 0.62 * (ymax - y)
    m = (y > ymax - 46) & (np.abs(x) < v)
    x[m] = np.sign(x[m] + 1e-9) * (v[m] * 0.7 + np.abs(x[m]) * 0.3)
    t = (y - y.min()) / (y.max() - y.min())
    x += 4.0 * t ** 3
    y -= 2.6 * np.exp(-((x + ANCHO_COR * 0.27) / (ANCHO_COR * 0.18)) ** 2) * arriba
    return np.stack([x, y], 1) + HC


def corazon(rng, cont):
    """Relleno + borde áspero (púas hacia la punta) + rayado de grabado (se quita)."""
    n = len(cont)
    F = [cont]
    der = cont[: n // 2 + 1]                          # muesca → lóbulo derecho → punta
    izq = np.vstack([cont[:1], cont[n // 2:][::-1]])  # muesca → lóbulo izquierdo → punta
    for mitad, lado in ((der, -1), (izq, 1)):
        f, _ = D.espinoso(mitad, 2.8, rng, cada=21, largo_esp=(2.0, 3.6), angulo=(10, 20), lados=(lado,),
                          adelante=1.0, pelos=0.35, largo_pelo=(0.35, 0.8), aspereza=0.12,
                          puntas=(0.0, 0.0), sin_espinas=(0.22, 0.12), ancho_esp=0.30)
        F += f
    # rayado de grabado: líneas paralelas al borde, afiladas en los dos extremos
    K = []
    cerr = np.vstack([cont, cont[:1]])
    nr = D.normales(cerr)                     # hacia dentro (el contorno va en sentido horario)

    def raya(s0, s1, d, w):
        i0, i1 = int(s0 * n), int(s1 * n)
        seg = (cerr + nr * d)[i0:i1]
        K.extend(D.trazo(D.suave(seg[::8], 8), lambda s: w * D.ahusado(s, 0.4, 0.4, 0.7)))
    # sombra a la derecha: una línea larga paralela al borde (de la corona casi a la punta) y otra
    # más corta por dentro, como el filo interior de un corazón de grabado
    for k, (d, a, b) in enumerate(((5.5, 0.292, 0.44), (9.5, 0.325, 0.40))):
        raya(a, b, d, 1.5 - 0.15 * k)
    # brillo en el lóbulo izquierdo
    for k, (d, a, b) in enumerate(((7.0, 0.80, 0.91), (11.0, 0.815, 0.885))):
        raya(a, b, d, 1.25 - 0.15 * k)
    return F, K


# ---------------------------------------------------------------- corona de espinas

def corona(rng, cont, cy, k=7, amp=5.6, grosor=5.8, ry=16.0, giro=-6.0, holgura=5.0, atras=0.6,
           espinas_atras=0.25):
    """Dos ramas espinosas trenzadas en una banda elíptica un poco más ancha que el corazón, así
    asoman por los costados y dan la vuelta por detrás. Cada rama se parte en lo de delante
    (th entre 0 y pi) y lo de atrás (un tramo corto en cada costado; el resto lo tapa el corazón)."""
    filas = cont[np.abs(cont[:, 1] - cy) < 0.6][:, 0]
    rx = (filas.max() - filas.min()) / 2 + holgura
    cx = (filas.max() + filas.min()) / 2
    th = np.linspace(-atras, np.pi + atras, 2200)            # th en (0, pi): delante (abajo en pantalla)
    base = D.rotar(np.stack([rx * np.cos(th), ry * np.sin(th)], 1), giro) + (cx, cy)
    nb = D.rotar(np.array([[0.0, 1.0]]), giro)[0]           # las ramas suben y bajan dentro de la banda
    ramas, cruces, lineas = [], [], []
    # en los costados (donde la banda da la vuelta) las dos ramas se juntan en una sola soga
    q = np.clip((np.abs(np.cos(th)) - 0.82) / 0.16, 0, 1)
    junta = 1 - 0.8 * q * q * (3 - 2 * q)
    for fase in (np.pi / 2, 3 * np.pi / 2):
        off = amp * junta * np.sin(k * th + fase)
        c = base + nb[None] * off[:, None]
        f, perfil = D.espinoso(c, grosor, rng, cada=1e9, pelos=0.35, aspereza=0.16, puntas=(0.0, 0.0))
        # espinas solo hacia fuera de la banda (arriba o abajo), donde la rama va por el borde:
        # así no se meten en los huecos entre las ramas ni en los cruces. Atrás, solo junto al
        # costado (más allá quedan ocultas y podrían asomar por encima de los lóbulos)
        L = D.largo(c)
        for sp in np.sort(rng.uniform(0, 1, int(L / 4.8))):
            i = int(sp * (len(c) - 1))
            if abs(off[i]) < 0.45 * amp * junta[i] or not (-espinas_atras < th[i] < np.pi + espinas_atras):
                continue
            p, t, _ = D.en(c, sp)
            fuera = nb * np.sign(off[i])
            d = D.rotar_vec(fuera, rng.uniform(-50, 50))
            f += D.espina(p + fuera * grosor * 0.35, d, grosor * rng.uniform(1.3, 2.5),
                          grosor * 0.32 * rng.uniform(0.8, 1.1), curva=rng.uniform(-0.12, 0.12))
        delante, detras = [], []
        for g in f:
            g = np.asarray(g, float)
            j = int(np.argmin(np.sum((c - g.mean(0)) ** 2, 1)))
            (delante if 0.0 <= th[j] <= np.pi else detras).append(g)
        ramas.append((delante, detras))
        lineas.append(c)
    for m in range(0, k + 2):                              # cruces: k·th + pi/2 = m·pi
        t = (m * np.pi - np.pi / 2) / k
        if not (0 < t < np.pi) or abs(math.cos(t)) > 0.9:     # donde se juntan no hay cruce
            continue
        p = D.rotar(np.array([[rx * np.cos(t), ry * np.sin(t)]]), giro)[0] + (cx, cy)
        cruces.append((p, 0 if math.cos(k * t + np.pi / 2) > 0 else 1))

    return ramas, cruces, lineas, grosor


def dibuja_corona(L, ramas, cruces, lineas, grosor):
    """Cada rama en su propio lienzo. En cada cruce, la de encima corta un hueco limpio (una banda
    a lo largo de su línea central) solo en la de abajo; al final se juntan las dos."""
    capas = []
    for f in ramas:
        C = D.Lienzo(ANCHO, ALTO, L.px_mm, L.sobre)
        C.poner(f)
        capas.append(C)
    for p, arriba in cruces:
        c = lineas[arriba]
        seg = c[np.linalg.norm(c - p, axis=1) < 6.5]
        if len(seg) >= 2:
            capas[1 - arriba].quitar(D.trazo(seg, grosor + 2.4))
    C = capas[0]
    mezclar(C, capas[1])
    return C


# ---------------------------------------------------------------- daga

def daga(rng, esc=1.0):
    """Daga en coordenadas locales: punta en (0, 0) y puño hacia arriba (y negativa).
    Devuelve (formas, huecos, largo de la hoja)."""
    F, K = [], []
    Lb, wb = 74.0 * esc, 10.0 * esc
    # hoja: de la punta al guardamano; púas chicas hacia el puño (del corazón hacia fuera)
    hoja = np.stack([np.zeros(60), -np.linspace(0, Lb, 60)], 1)
    perfil = lambda s: wb * np.where(s < 0.9, (s / 0.9) ** 0.8, 1.0 - 0.22 * (s - 0.9) / 0.1)
    f, _ = D.espinoso(hoja, perfil, rng, cada=8.0 * esc, largo_esp=(0.8, 1.4), angulo=(12, 22),
                      lados=(1, -1), adelante=1.0, pelos=0.12, aspereza=0.025, puntas=(0.0, 0.0),
                      sin_espinas=(0.74, 0.06), ancho_esp=0.28)
    F += f
    # arista (se quita): línea al centro de la hoja
    K += D.trazo(np.stack([np.zeros(20), -np.linspace(Lb * 0.3, Lb * 0.94, 20)], 1),
                 lambda s: 0.9 + 0.4 * s)
    # guardamano: nudo en rombo y gavilanes que se curvan hacia la punta, con púas
    yg = -Lb - 2.0 * esc
    F.append(np.array([[0, yg - 6.0 * esc], [6.2 * esc, yg], [0, yg + 6.0 * esc], [-6.2 * esc, yg]]))
    for lado in (-1, 1):
        c = D.suave([(0, yg), (lado * 8 * esc, yg - 1.2 * esc), (lado * 15 * esc, yg + 0.6 * esc),
                     (lado * 19.5 * esc, yg + 5.5 * esc)], 20)
        f, _ = D.espinoso(c, lambda s: 5.0 * esc * (1 - 0.3 * s), rng, cada=7.0 * esc, largo_esp=(1.0, 1.9),
                          angulo=(16, 32), lados=(1, -1), adelante=1.0, puntas=(0.0, 0.5),
                          sin_espinas=(0.3, 0.12), aspereza=0.05, pelos=0.12)
        F += f
    # puño: bandas inclinadas separadas por huecos finos (amarre)
    y0, gl, nb = yg - 5.0 * esc, 21.0 * esc, 5
    paso = gl / nb
    for i in range(nb):
        ya, yb = y0 - i * paso, y0 - (i + 1) * paso + 1.0
        wa = 7.0 * esc * (1 + 0.07 * math.sin(math.pi * (i + 0.5) / nb))
        sk = 1.6 * esc
        F.append(np.array([[-wa / 2, ya + sk / 2], [wa / 2, ya - sk / 2], [wa / 2, yb - sk / 2],
                           [-wa / 2, yb + sk / 2]]))
    # pomo: rombo con punta partida en tres agujas
    yp = y0 - gl - 5.0 * esc
    F.append(np.array([[0, yp - 6.0 * esc], [4.6 * esc, yp], [0, yp + 5.2 * esc], [-4.6 * esc, yp]]))
    F += D.punta_partida((0, yp - 4.5 * esc), (0, -1), 14 * esc, 3.6 * esc, n=3, abre=24, rng=rng)
    return F, K, Lb


def rayo_corazon(cont, p, u):
    """Distancia desde p (dentro del corazón) hasta su borde en la dirección u."""
    a, b = cont, np.roll(cont, -1, axis=0)
    e, w = b - a, a - p
    den = u[0] * e[:, 1] - u[1] * e[:, 0]
    with np.errstate(divide='ignore', invalid='ignore'):
        t = (w[:, 0] * e[:, 1] - w[:, 1] * e[:, 0]) / den
        s = (w[:, 0] * u[1] - w[:, 1] * u[0]) / den
    ok = (np.abs(den) > 1e-9) & (s >= 0) & (s <= 1) & (t > 0)
    return float(t[ok].max())


def gota(p, largo_mm, ancho):
    """Goteo como los de las letras RELIQ: línea fina casi del mismo grosor que solo se afila al
    final (no baja de 0.7 mm hasta el último 15 %)."""
    c = np.stack([np.full(30, p[0]), p[1] + np.linspace(0, largo_mm, 30)], 1)
    return D.trazo(c, lambda s: ancho * np.where(s < 0.85, 1 - 0.3 * s, (1 - 0.3 * 0.85) * (1 - s) / 0.15))


def colocar_daga(rng, cont, ang, mira, visible, esc, gotas=0):
    """Daga colocada: la hoja apunta a `mira` y asoma `visible` mm fuera del corazón. Con `gotas`,
    cuelgan goteos finos del filo de abajo, cerca de la herida (solo en dagas casi horizontales)."""
    u = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
    F, K, Lb = daga(rng, esc)
    tb = rayo_corazon(cont, mira, u)
    G = mira + u * (tb + visible)     # guardamano
    punta = G - u * Lb
    F = D.mover(D.rotar(F, ang + 90), *punta)
    if gotas:
        borde = mira + u * (tb + 1.5)
        filo = np.array([borde, borde + u * (visible - 8)])
        filo = filo + np.array([0.0, 1.0]) * 4.0 * esc          # filo de abajo de la hoja
        for sp in np.sort(rng.uniform(0.15, 0.85, gotas)):
            F += gota(D.en(filo, sp)[0], rng.uniform(12, 21), 1.05 * rng.uniform(0.9, 1.1))
    return F, D.mover(D.rotar(K, ang + 90), *punta), G, u


# ---------------------------------------------------------------- llamas

def lengua(rng, base, h, wmax, b1, b2, b3, pico=0.25):
    """Lengua de fuego: línea central curva (Bézier) que se abre hacia fuera y acaba en un gancho
    hacia arriba; grosor que crece rápido y se afila en aguja. b1, b2, b3: desplazamiento lateral
    (mm) a 1/3, 2/3 y en la punta (b2 > b3: la punta regresa)."""
    base = np.asarray(base, float)
    c = D.bez(base, base + (b1, -h * 0.36), base + (b2, -h * 0.72), base + (b3, -h), 80)
    perfil = lambda s: wmax * np.minimum(1, (s + 0.10) / pico) ** 0.45 * (1 - s) ** 1.15
    F, _ = D.espinoso(c, perfil, rng, cada=22, largo_esp=(1.2, 2.0), angulo=(10, 20), lados=(1, -1),
                      adelante=1.0, puntas=(0.0, 0.10), sin_espinas=(0.35, 0.3), aspereza=0.08, pelos=0.45)
    return F


def llamas(rng, cont):
    """Dos lenguas por lado que salen detrás de la muesca, se abren y acaban en gancho; dejan
    libre la parte de arriba de la cruz (misma tinta: si el fuego quedara detrás, se perdería)."""
    top = cont[0]
    F = []
    for lado in (-1, 1):
        for dx, dy, h, w, b1, b2, b3 in ((19, -8, 62, 26, 8, 26, 16), (34, -14, 48, 22, 16, 36, 28)):
            j = rng.uniform(0.96, 1.04)
            F += lengua(rng, top + (lado * dx, dy), h * j, w, lado * b1, lado * b2, lado * b3)
        F += lengua(rng, top + (lado * 6, 2), 34, 15, lado * 2, lado * 8, lado * 4)   # junto al pie
    return F


# ---------------------------------------------------------------- resplandor

def vesica(d, a, b):
    """Distancia del centro al borde de un óvalo en punta (semiancho a, semialto b) en la dirección d."""
    R = (a * a + b * b) / (2 * a)
    dd = R - a
    r = []
    for cx in (-dd, dd):
        k = float(d[0] * cx)
        r.append(k + math.sqrt(max(k * k - dd * dd + R * R, 0)))
    return min(r)


def resplandor(rng, saltos, nucleo, estorbos, n=64, a=136.0, b=176.0, dentro=0.70, aire=10.0, aire_e=4.5):
    """Rayos rectos largos y ondulados cortos, alternados, dentro de un óvalo en punta.
    `saltos`: lista de (ángulo, medio ancho) en grados donde no va rayo. `nucleo`: puntos del
    corazón, las llamas y la cruz: cada rayo empieza al menos `aire` mm más allá de ellos.
    `estorbos`: puntos de las dagas; un rayo que pasaría a menos de `aire_e` mm de ellos empieza
    después de la daga o no se dibuja (así no quedan rayos rozando un gavilán o un puño)."""
    F = []
    ve = estorbos - RC
    v = nucleo - RC
    ang_n = np.degrees(np.arctan2(v[:, 1], v[:, 0]))
    dist_n = np.linalg.norm(v, axis=1)
    for i in range(n):
        ang = -90 + i * 360.0 / n
        if any(abs(((ang - s + 180) % 360) - 180) < h for s, h in saltos):
            continue
        d = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
        r1 = vesica(d, a, b)
        cerca = np.abs((ang_n - ang + 180) % 360 - 180) < 3.0
        libre = (dist_n[cerca].max() if cerca.any() else 0.0) + aire
        a_lo_largo = ve @ d
        de_lado = np.abs(ve[:, 0] * d[1] - ve[:, 1] * d[0])

        def choca(r_a, r_b):     # ¿el tramo [r_a, r_b] del rayo pasa junto a una daga?
            return bool(((de_lado < aire_e + 1.5) & (a_lo_largo > r_a - aire_e) &
                         (a_lo_largo < r_b + aire_e)).any())
        if i % 2 == 0:
            r0 = max(r1 * (dentro - 0.03), libre)
            if r1 - r0 < 22 or choca(r0, r1):
                continue
            F += D.espina(RC + d * r0, d, (r1 - r0) * rng.uniform(0.95, 1.03), 2.9 * rng.uniform(0.92, 1.05),
                          afilado=1.05)
        else:
            r0 = max(r1 * (dentro + 0.03), libre + 3)
            lr = min((r1 - r0) * 0.66, (r1 - r1 * (dentro + 0.03)) * 0.66) * rng.uniform(0.94, 1.05)
            if lr < 16 or choca(r0, r0 + lr):
                continue
            nrm = np.array([-d[1], d[0]])
            q = np.linspace(0, 1, 90)[:, None]
            cl = RC + d * r0 + d * lr * q + nrm * np.sin(q * np.pi * 2.0) * 1.6 * np.sin(np.pi * q) ** 0.6
            F += D.trazo(cl, lambda s: 2.4 * np.sin(np.pi * np.clip(s, 0, 1) ** 0.6) ** 1.1)
    return F


def angulo_desde(c, p):
    v = np.asarray(p, float) - c
    return math.degrees(math.atan2(v[1], v[0]))


# ---------------------------------------------------------------- pieza

def dibujar(px_mm=12, sobre=3):
    L = D.Lienzo(ANCHO, ALTO, px_mm=px_mm, sobre=sobre)
    cont = contorno_corazon()
    top = cont[0]
    rng = np.random.default_rng(7)

    # piezas
    Fc, Kc = corazon(np.random.default_rng(3), cont)
    Fl = llamas(np.random.default_rng(9), cont)
    cruz = D.mover(cruz_espinas(np.random.default_rng(11), alto=86, ancho=50, grosor=6.4), top[0], top[1] + 4 - 43)
    # dagas: 3 a cada lado (arriba, en medio, abajo) y una abajo, que entra por la punta
    # (ángulo del puño, hacia dónde apunta la hoja respecto al centro, hoja visible, escala)
    conf = ((-36, (10, -16), 26, 0.95), (4, (8, 4), 26, 1.0), (42, (6, 16), 25, 0.93),
            (216, (-10, -16), 26, 0.96), (176, (-8, 4), 26, 1.0), (138, (-6, 16), 25, 0.94),
            (90, (4, 40), 30, 1.04))
    dagas = [colocar_daga(np.random.default_rng(100 + i), cont, ang + rng.uniform(-1, 1), HC + off, vis, esc,
                          gotas=2 if i in (1, 4) else 0)
             for i, (ang, off, vis, esc) in enumerate(conf)]

    # corona de espinas: lo de delante va encima del corazón; lo de atrás, detrás (solo asoma
    # por los costados). Se quitan los pedacitos sueltos que dejan los cruces
    ramas, cruces, lineas, grosor = corona(np.random.default_rng(5), cont, HC[1] - 36.0)
    Cf = dibuja_corona(L, [r[0] for r in ramas], cruces, lineas, grosor)
    Cb = dibuja_corona(L, [r[1] for r in ramas], cruces, lineas, grosor)
    limpiar(Cf, isla=4.0, agujero=16.0)        # ojos chicos de la trenza: se tapan
    limpiar(Cb, isla=4.0, agujero=8.0)
    pts_corona = np.vstack([g for r in ramas for parte in r for g in parte])

    # 1 · resplandor: sin rayos detrás de la cruz ni junto a las dagas; aire alrededor del núcleo
    nucleo = np.vstack([cont, pts_corona] + [f for f in Fl + cruz if len(f) >= 3])
    estorbos = np.vstack([D.remuestrear(np.vstack([f, f[:1]]), 1.0) for F, K, G, u in dagas for f in F
                          if len(f) >= 3])
    L.poner(resplandor(np.random.default_rng(21), [(-90, 8)], nucleo, estorbos))

    # 2 · corona (lo de atrás) y dagas (delante de los rayos)
    L.img = ImageChops.subtract(L.img, engordar(Cb, 1.2).img)
    mezclar(L, Cb)
    for F, K, G, u in dagas:
        encima(L, F, 1.4)
        L.quitar(K)

    # 3 · llamas y, delante, la cruz de espinas clavada en la muesca del corazón
    encima(L, Fl, 1.2)
    encima(L, cruz, 1.3)

    # 4 · corazón: hueco alrededor de todo su borde áspero (así los lóbulos se leen contra el fuego)
    L.quitar(Fc, margen=1.2)
    L.poner(Fc)
    L.quitar(Kc)

    # 5 · corona (lo de delante): hueco solo contra el corazón (afuera se une con lo de atrás)
    H = D.Lienzo(ANCHO, ALTO, L.px_mm, L.sobre)
    H.poner(Fc)
    hueco = ImageChops.multiply(engordar(Cf, 1.2).img, engordar(H, 1.6).img)
    L.img = ImageChops.subtract(L.img, hueco)
    mezclar(L, Cf)
    limpiar(L)
    return L


def engordar(L, r_mm):
    """Copia del lienzo con la tinta engrosada r_mm (discos a lo largo de sus contornos)."""
    g = L.copia()
    s = L.sobre
    for c in vector.contornos(L.mascara(), 0.5, area_min=0.0):
        g._discos([tuple(v) for v in (c + 0.5) * s], r_mm * L.k, 255)
    return g


def limpiar(L, isla=2.0, agujero=1.5):
    """Quita islas de tinta de menos de `isla` mm² (no se imprimen bien) y tapa agujeros de
    menos de `agujero` mm². Usa los contornos de la máscara final (como al vectorizar)."""
    a = L.mascara()
    k, s = L.px_mm, L.sobre
    conts = vector.contornos(a, 0.5, area_min=0.0)
    if not conts:
        return
    signo = np.sign(vector.area(max(conts, key=lambda c: abs(vector.area(c)))))  # borde exterior
    n_i = n_a = 0
    for c in conts:
        ar = vector.area(c)
        mm2 = abs(ar) / k ** 2
        q = [tuple(v) for v in (c + 0.5) * s]
        if np.sign(ar) == signo and mm2 < isla:
            L.d.polygon(q, fill=0)
            L._discos(q, 0.3 * k * s, 0)
            n_i += 1
        elif np.sign(ar) != signo and mm2 < agujero:
            L.d.polygon(q, fill=255)
            L._discos(q, 0.15 * k * s, 255)
            n_a += 1
    print('limpieza: %d islas y %d agujeros' % (n_i, n_a))


def vista_rapida(L, ruta, fondo=(155, 155, 155)):
    m = L.img.reduce(L.sobre)
    dil = m.filter(ImageFilter.MaxFilter(2 * round(0.9 * L.px_mm) + 1))
    im = Image.new('RGB', m.size, fondo)
    im.paste((20, 11, 13), mask=dil)
    im.paste((111, 21, 35), mask=m)
    im.save(ruta)
    im.resize((200, round(200 * m.size[1] / m.size[0])), Image.LANCZOS).save(ruta.replace('.png', '-200.png'))


if __name__ == '__main__':
    if BORRADOR:
        L = dibujar(px_mm=4, sobre=2)
        os.makedirs(TMP, exist_ok=True)
        vista_rapida(L, os.path.join(TMP, 'borrador.png'))
        print('borrador listo')
    else:
        L = dibujar()
        salida(L, 'espalda-corazon', 'Reliq · Corazón de las siete espadas (espalda) · 30 × 38 cm')
