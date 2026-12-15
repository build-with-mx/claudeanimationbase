"""Espalda B · Cruz y espadas: 30 × 38 cm (opción a la espalda del Sagrado Corazón).

Cruz alta de espinas (el trazo de `gorro_cruz`, a 34 cm) delante de dos espadas largas en
aspa (puños arriba, puntas hacia abajo y hacia fuera, cruzadas detrás del palo bajo el
travesaño). Una corona de espinas de dos ramas trenzadas cuelga del cruce y lo abraza (pasa
detrás del palo de arriba y delante de los brazos y del palo de abajo, con huecos), y detrás
del cruce un resplandor callado de rayos rectos (círculo de 15 cm).

Capas, de atrás hacia delante: rayos → espadas → corona → cruz → tramos de la corona que pasan
por delante de la cruz → goteos. Cada capa abre antes un hueco alrededor de sí misma
(`cortar`): las piezas se leen separadas y no se funden en una mancha. Al exportar, el
contorno oscuro llena esos huecos y quedan como líneas negras, igual que en las letras RELIQ.

    python3 marca/linea/reliq-chamarra/graficos/piezas/espalda_cruz.py
"""
import math
import os
import sys

from PIL import Image, ImageDraw

from comun import CONTORNO_MM, D, np, salida
import vector

RAPIDO = os.environ.get('ESPALDA_RAPIDO') == '1'   # prueba de composición a baja resolución

ANCHO, ALTO = 300, 380
YC = -66.0                                   # cruce de la cruz (centro del travesaño)
G = 20.0                                     # grosor de la cruz
EXT = dict(arriba=86.0, abajo=213.0, lado=84.0)   # del cruce al arranque de cada punta partida


# ================================================================ utilidades propias

def _dilatar(a, n):
    """Dilata una máscara booleana n píxeles (octágono: cruz y cuadrado alternados)."""
    for i in range(n):
        b = a.copy()
        b[1:] |= a[:-1]; b[:-1] |= a[1:]
        c = b.copy()
        if i % 2 == 0:
            c[:, 1:] |= b[:, :-1]; c[:, :-1] |= b[:, 1:]
        else:
            c[:, 1:] |= a[:, :-1]; c[:, :-1] |= a[:, 1:]
        a = c
    return a


def cortar(L, formas, margen, dentro=None, margen_dentro=2.0):
    """Hueco: borra la tinta bajo `formas` y `margen` mm alrededor.

    Igual que L.quitar(formas, margen=...), pero dilatando la máscara (12 px/mm) en vez de
    pintar discos por cada borde: las púas tienen cientos de polígonos y así es rápido.
    `dentro`: el hueco solo se abre sobre esas formas (engrosadas `margen_dentro`): sirve para
    separar la corona de la cruz sin morder el resto de la corona."""
    polys = [p for p in D._lista(formas) if len(p) >= 3]
    if not polys:
        return
    k = min(L.px_mm, 12)
    todo = np.vstack(polys)
    x0, y0 = todo.min(0) - margen - 1.0
    x1, y1 = todo.max(0) + margen + 1.0
    W, H = int(math.ceil((x1 - x0) * k)), int(math.ceil((y1 - y0) * k))

    def raster(ps):
        tmp = Image.new('L', (W, H), 0)
        d = ImageDraw.Draw(tmp)
        for p in ps:
            if len(p) >= 3:
                d.polygon([tuple(v) for v in (p - (x0, y0)) * k], fill=255)
        return np.asarray(tmp) > 127
    a = _dilatar(raster(polys), int(round(margen * k)))
    if dentro is not None:
        a &= _dilatar(raster(D._lista(dentro)), int(round(margen_dentro * k)))
    m = Image.fromarray((a * 255).astype(np.uint8))
    m = m.resize((int(round(W * L.k / k)), int(round(H * L.k / k))), Image.BILINEAR)
    m = m.point(lambda v: 255 if v >= 128 else 0)
    L.img.paste(0, (int(round((x0 + L.ancho / 2) * L.k)), int(round((y0 + L.alto / 2) * L.k))), m)


def limpiar(L, area_min=2.5, hueco_min=1.2):
    """Quita motas sueltas (< area_min mm²) y tapa agujeros diminutos (< hueco_min mm²):
    en serigrafía las motas se caen y los agujeros se tapan."""
    k = L.px_mm
    quit, tap = 0, 0
    for c in vector.contornos(L.mascara(), 0.5, area_min=0.5):
        a = vector.area(c) / k ** 2
        p = (c + 0.5) / k - (L.ancho / 2, L.alto / 2)
        if 0 < a < area_min:
            L.quitar([p], margen=0.15); quit += 1
        elif -hueco_min < a < 0:
            L.poner([p], margen=0.15); tap += 1
    return quit, tap


def espinoso(c, ancho, rng, tex=None, cada=9.0, largo_esp=(0.7, 1.7), angulo=(18, 42), lados=(1, -1),
             aspereza=0.10, puntas=(0.18, 0.18), sin_espinas=(0.0, 0.0), adelante=0.8,
             ancho_esp=0.34, curva_esp=0.12, pelos=0.9, largo_pelo=(1.0, 3.0), ancho_pelo=(0.8, 1.3),
             paso=0.3, afilado=1.25, veto=None, veto_pelo=None, alterna=False, tope=None,
             secuencia=None, adelante_esp=None):
    """Como D.espinoso, con lo que pide una pieza grande:

    - pelos (púas chiquitas del borde) de tamaño absoluto en mm, como en las letras del pecho,
      en vez de crecer con el grosor del trazo;
    - `tex`: azar aparte para la textura (pelos, muescas, aspereza): con la misma `rng` y otra
      `tex` salen dos brazos con las mismas púas grandes pero distinto borde;
    - `veto(base, punta)` → True: esa púa no va (antes prueba a la mitad del largo);
      `veto_pelo(base, punta)` igual para los pelos;
    - `alterna`: púas grandes de un lado y del otro por turnos; `secuencia`: lados en ese orden
      (equilibrado pero no de reloj); `adelante_esp`: como `adelante`, solo para las grandes;
    - `tope`: largo máximo de una púa grande en mm.
    Devuelve (partes, perfil): partes = [(s, polígono)], s = fracción del largo donde nace."""
    tex = rng if tex is None else tex
    c = D.remuestrear(c, paso)
    n = len(c)
    s = np.linspace(0, 1, n)
    base = np.asarray(ancho(s), float) if callable(ancho) else np.full(n, float(ancho))
    Lc = D.largo(c)
    r = D.ruido(n, tex, periodo=max(4, 3.0 / paso), octavas=3)
    w = base * D.ahusado(s, puntas[0], puntas[1], afilado * 0.7) * (1 + aspereza * r)
    for i in np.nonzero(tex.uniform(0, 1, n) < (paso / 12.0))[0]:
        k = int(tex.integers(2, 5))
        a, b = max(0, i - k), min(n, i + k + 1)
        x = np.abs(np.arange(a, b) - i) / k
        w[a:b] *= 1 - aspereza * 1.8 * (1 - np.clip(x, 0, 1))
    quads = D.trazo(c, w, paso)
    partes = []
    j = 0
    for i in range(n - 1):
        if w[i] <= 1e-4 and w[i + 1] <= 1e-4:
            continue
        partes.append((s[i], quads[j])); j += 1

    puestas = []        # púas grandes ya puestas (base, punta): dos púas no se cruzan

    def cruza(b, p):
        for b2, p2 in puestas:
            if _cortan(b, p, b2, p2) or min(D_seg(p, b2, p2), D_seg(b2, b, p), D_seg(p2, b, p)) < 1.8:
                return True
        return False

    def pua(g, sp, largo, ancho_f, ang, curva, lado=None, pelo=False, ancho_abs=None):
        p, t, nr = D.en(c, sp)
        wi = float(np.interp(sp, s, w))
        if wi < 0.25:
            return []
        if lado is None:
            lado = lados[int(g.integers(0, len(lados)))]
        ad = adelante if (pelo or adelante_esp is None) else adelante_esp
        sentido = 1 if g.uniform() < ad else -1
        d = D.rotar_vec(t * sentido, g.uniform(*ang) * lado * sentido)
        b = p + nr * lado * wi * 0.42
        lg = g.uniform(*largo) * (1 if pelo else wi)
        if tope and not pelo:
            lg = min(lg, tope)
        aw = ancho_abs if pelo else max(0.3, wi * ancho_f * g.uniform(0.75, 1.1))
        cv = g.uniform(-curva, curva) - 0.06 * lado * sentido
        if pelo:
            if veto_pelo is not None and veto_pelo(b, b + d * lg):
                return []
        else:
            malo = lambda q: (veto is not None and veto(b, q)) or cruza(b, q)
            if malo(b + d * lg):
                lg *= 0.5
                if malo(b + d * lg):
                    return []
            puestas.append((b, b + d * lg))
        return D.espina(b, d, lg, aw, curva=cv)

    for sp in tex.uniform(0.03, 0.97, int(Lc * pelos)):
        aw = tex.uniform(*ancho_pelo)
        for f in pua(tex, sp, largo_pelo, 0, (25, 70), 0.05, pelo=True, ancho_abs=aw):
            partes.append((sp, f))
    nesp = int(Lc / cada)
    if nesp > 0:
        pos = np.linspace(sin_espinas[0] + 0.05, 1 - sin_espinas[1] - 0.05, nesp)
        pos += rng.uniform(-0.4, 0.4, nesp) * (pos[1] - pos[0] if nesp > 1 else 0)
        lado0 = lados[int(rng.integers(0, len(lados)))]
        for i, sp in enumerate(np.clip(pos, 0.02, 0.98)):
            lado = (lado0 if i % 2 == 0 else -lado0) if alterna else None
            if secuencia is not None:
                lado = secuencia[i % len(secuencia)]
            for f in pua(rng, sp, largo_esp, ancho_esp, angulo, curva_esp, lado=lado):
                partes.append((sp, f))
    return partes, (lambda q: np.interp(q, s, w))


def _cortan(a, b, c, d):
    """¿Se cortan los segmentos a-b y c-d?"""
    def o(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return (o(a, b, c) * o(a, b, d) < 0) and (o(c, d, a) * o(c, d, b) < 0)


def D_seg(p, a, b):
    """Distancia del punto p al segmento a-b."""
    p, a, b = (np.asarray(v, float) for v in (p, a, b))
    ab = b - a
    t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-12), 0, 1)
    return float(np.linalg.norm(p - (a + t * ab)))


class Mapa:
    """Raster de obstáculos (4 px/mm, engrosado `margen` mm) para preguntar rápido si un punto
    cae sobre algo: así las púas y los rayos esquivan lo que va delante."""

    def __init__(self, formas_, margen, k=4):
        self.k = k
        im = Image.new('L', (ANCHO * k, ALTO * k), 0)
        d = ImageDraw.Draw(im)
        for p in D._lista(formas_):
            if len(p) >= 3:
                d.polygon([tuple(v) for v in (p + (ANCHO / 2, ALTO / 2)) * k], fill=255)
        self.a = _dilatar(np.asarray(im) > 127, int(round(margen * k)))

    def toca(self, pts):
        q = np.round((np.atleast_2d(pts) + (ANCHO / 2, ALTO / 2)) * self.k).astype(int)
        q[:, 0] = np.clip(q[:, 0], 0, self.a.shape[1] - 1)
        q[:, 1] = np.clip(q[:, 1], 0, self.a.shape[0] - 1)
        return bool(self.a[q[:, 1], q[:, 0]].any())


def formas(partes):
    return [p for _, p in partes]


def contorno_trazo(c, ancho_f, paso=0.5):
    """Contorno cerrado de un trazo liso (un solo polígono, para recortes limpios)."""
    c = D.remuestrear(c, paso)
    w = ancho_f(np.linspace(0, 1, len(c)))
    nr = D.normales(c)
    return np.vstack([c + nr * w[:, None] / 2, (c - nr * w[:, None] / 2)[::-1]])


def aguja(p0, p1, ancho_max, donde=0.28):
    """Aguja afilada en los dos extremos (más ancha a `donde` del largo): rayos del resplandor."""
    c = np.stack([np.linspace(p0[0], p1[0], 80), np.linspace(p0[1], p1[1], 80)], 1)

    def w(s):
        return np.where(s < donde, ancho_max * (s / donde) ** 0.55,
                        ancho_max * ((1 - s) / (1 - donde)) ** 1.15)
    return D.trazo(c, w, paso=0.25)


def nudo(c, rx, ry, p=1.6, n=200):
    """Nudo de lados cóncavos (como el centro de la cruz del gorro)."""
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return np.stack([c[0] + rx * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** p,
                     c[1] + ry * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** p], 1)


# ================================================================ cruz

SEMILLA_BRAZOS = int(os.environ.get('ESPALDA_BRAZOS', '37'))


def cruz(rng_forma, semilla_tex, veto=None, veto_pelo=None, semilla_brazos=None):
    """Cruz de espinas: cuatro brazos del centro hacia fuera (las púas apuntan a las puntas),
    puntas partidas en tres agujas, nudo central de lados cóncavos. Los brazos laterales son
    espejo uno del otro (mismas púas grandes) con distinto borde áspero."""
    F = []
    tex = np.random.default_rng(semilla_tex)

    def brazo(b, rng, tx, lados=(1, -1), alterna=False, cada=13.0, punta=1.9, secuencia=None,
              largo_esp=(0.75, 1.55), adelante_esp=None):
        a = np.array((0.0, YC)); b = np.array(b, float); d = b - a
        u = d / np.linalg.norm(d); nrm = np.array([-u[1], u[0]])
        lb = np.linalg.norm(d)
        a0 = a - u * G * 0.7               # empieza detrás del centro: cruce sin escalones
        cl = D.suave([a0, a0 + d * 0.35 + nrm * 1.2, a0 + d * 0.7 - nrm * 0.9, b], 40)
        pa = min(0.45, 30.0 / lb)
        partes, _ = espinoso(cl, lambda s: G * (1.08 - 0.26 * s), rng, tx, cada=cada,
                             largo_esp=largo_esp, angulo=(20, 40), lados=lados, alterna=alterna,
                             secuencia=secuencia, adelante_esp=adelante_esp,
                             puntas=(0, pa), sin_espinas=(min(0.5, 34 / lb), 0.0), adelante=0.85,
                             ancho_esp=0.30, pelos=0.55, largo_pelo=(1.2, 3.6), ancho_pelo=(0.9, 1.5),
                             veto=veto, veto_pelo=veto_pelo, tope=30)
        f = formas(partes)
        f += D.punta_partida(b - u * G * 0.9, d, G * punta, G * 0.40, n=3, abre=28, rng=rng)
        return f

    F += brazo((0, YC - EXT['arriba']), rng_forma, tex, alterna=True, cada=14)
    # palo de abajo: púas de tamaños muy distintos, lados equilibrados sin ir por turnos y una
    # de cada cuatro apuntando hacia arriba (como las letras; nunca se cruzan entre sí)
    sec = [1, -1, -1, 1, -1, 1, 1, -1, 1, -1, -1, 1, 1, -1, -1, 1, -1, 1]
    F += brazo((0, YC + EXT['abajo']), rng_forma, tex, cada=10.0, secuencia=sec,
               largo_esp=(0.45, 1.7), adelante_esp=0.75)
    s_lado = int(rng_forma.integers(0, 10 ** 6)) if not semilla_brazos else semilla_brazos
    der = brazo((EXT['lado'], YC), np.random.default_rng(s_lado), tex, punta=1.7)
    izq = brazo((EXT['lado'], YC), np.random.default_rng(s_lado), np.random.default_rng(semilla_tex + 7),
                punta=1.7)
    F += der + D.espejo(izq)
    F.append(nudo((0, YC), G * 1.05, G * 1.05))
    return F


# ================================================================ corona de espinas

CORONA = dict(c=(0.0, YC + 3.0), rx=37.0, ry=22.5, k=6, amp=2.4, grueso=4.6)


def elipse_corona(n=1600):
    """Elipse de la corona por largo de arco: u = 0..1 (0 = derecha, 0.25 = abajo, 0.5 = izquierda).
    Devuelve u, puntos, normales hacia fuera."""
    cx, cy = CORONA['c']
    th = np.linspace(0, 2 * np.pi, 8000)
    E = np.stack([cx + CORONA['rx'] * np.cos(th), cy + CORONA['ry'] * np.sin(th)], 1)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(E, axis=0), axis=1))])
    u = np.linspace(0, 1, n)
    th_u = np.interp(u * d[-1], d, th)
    E = np.stack([cx + CORONA['rx'] * np.cos(th_u), cy + CORONA['ry'] * np.sin(th_u)], 1)
    T = np.stack([-CORONA['rx'] * np.sin(th_u), CORONA['ry'] * np.cos(th_u)], 1)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    return u, E, np.stack([T[:, 1], -T[:, 0]], 1)


def corona_partes(rng, tex, veto=None):
    """Dos ramas espinosas trenzadas sobre una elipse (anillo visto un poco desde arriba).
    Devuelve [rama0, rama1], cada una [(u, polígono)] con u = fracción de la vuelta.
    Las ramas se cruzan en u = (m + 0.5) / 2k: en u = 0, 0.25, 0.5 y 0.75 (donde la corona
    pasa sobre los palos de la cruz) van separadas, y el paso por la cruz se lee limpio."""
    k, A, w0 = CORONA['k'], CORONA['amp'], CORONA['grueso']
    u, E, N = elipse_corona()
    ramas = []
    for sg in (1, -1):
        c = E + N * (sg * A * np.cos(2 * np.pi * k * u))[:, None]
        # más gruesa abajo (más cerca de quien mira); el lado -1 de espinoso queda hacia fuera
        partes, _ = espinoso(c, lambda s: w0 * (1 + 0.14 * np.sin(2 * np.pi * s)), rng, tex,
                             cada=5.0, largo_esp=(1.5, 2.7), angulo=(34, 64), lados=(-1,),
                             aspereza=0.10, puntas=(0, 0), adelante=0.5, ancho_esp=0.34,
                             curva_esp=0.10, pelos=0.30, largo_pelo=(0.9, 2.0), ancho_pelo=(0.8, 1.0),
                             tope=13, paso=0.25, veto=veto)
        # s de espinoso = fracción del largo de la rama (ondulada) → u de la elipse
        dl = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
        ramas.append([(float(np.interp(sp * dl[-1], dl, u)), f) for sp, f in partes])
    return ramas


def corona_cruces():
    """(u, rama de encima) de cada cruce de la trenza."""
    k = CORONA['k']
    return [((m + 0.5) / (2 * k), m % 2) for m in range(2 * k)]


def rango(ramas, j, u0, u1):
    """Partes de la rama j con u en [u0, u1] (u da la vuelta)."""
    span = u1 - u0
    if span >= 1 - 1e-9:
        return [p for _, p in ramas[j]]
    return [p for u, p in ramas[j] if (u - u0) % 1.0 <= span]


def dibujar_corona(L, ramas, u0=0.0, u1=1.0, margen_trenza=0.9, cura=0.008):
    """Pone las dos ramas en [u0, u1] y luego la trenza: en cada cruce, la rama de encima
    abre su hueco en la de abajo. `cura`: se repone un poco más allá de los extremos del tramo
    (los extremos caen donde las ramas van separadas, lejos de los huecos de la trenza)."""
    todo = u1 - u0 >= 1 - 1e-9
    a, b = (u0, u1) if todo else (u0 - cura, u1 + cura)
    L.poner(rango(ramas, 0, a, b), rango(ramas, 1, a, b))
    q = 1.0 / (4 * CORONA['k'])   # cuarto de periodo
    encima = [(uc, j) for uc, j in corona_cruces() if todo or (uc - u0) % 1.0 <= u1 - u0]
    for uc, j in encima:
        cortar(L, rango(ramas, j, uc - q, uc + q), margen_trenza)
    for uc, j in encima:
        L.poner(rango(ramas, j, uc - q - cura, uc + q + cura))


def formas_r(ramas):
    return [p for r in ramas for _, p in r]


def goteos_corona(rng):
    """Tres goteos finos que cuelgan de la parte baja de la corona, fuera del palo: largos
    distintos y sin espejo (hechos a mano, como los de las letras)."""
    u_, E_, N_ = elipse_corona()
    F = []
    for x, lg in ((18.0, 21.0), (29.5, 9.5), (-23.5, 14.5)):
        i = np.argmin(np.abs(E_[:, 0] - x) + (E_[:, 1] < CORONA['c'][1]) * 1e3)
        b = E_[i] + N_[i] * (CORONA['amp'] + 1.0)
        F += D.espina(b, (0, 1), lg * rng.uniform(0.97, 1.03), rng.uniform(1.45, 1.6),
                      curva=0.0, afilado=0.85)
    return F


# ================================================================ resplandor

def rayos_halo(rng, bloqueo=None, r0=50.0, r1=79.0, r_medio=71.0, r_corto=63.0, n=90, libre=12.5):
    """Resplandor callado: rayos rectos y radiales con ritmo largo-corto-mediano-corto (como
    una custodia); todos nacen en el círculo r0 y terminan en tres círculos, así se lee el aro
    aunque falten rayos. Se salta el rayo que pasaría detrás de algo de `bloqueo` (Mapa: las espadas).
    Devuelve [(inicio, fin, ancho)]; las púas de la cruz y de la corona esquivan estos rayos."""
    o = np.array((0.0, YC))
    R = []
    for i in range(n):
        a = i * 360.0 / n + 360.0 / n / 2
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        if min(abs(((a - b + 180) % 360) - 180) for b in (0, 90, 180, 270)) < libre:
            continue                        # junto a los palos de la cruz
        tipo = i % 4                        # largo, corto, mediano, corto
        rf = (r1, r_corto, r_medio, r_corto)[tipo] * rng.uniform(0.985, 1.015)
        pr = o + d[None] * np.linspace(r0, rf, 50)[:, None]
        if bloqueo is not None and bloqueo.toca(pr):
            continue
        R.append((i, o + d * r0, o + d * rf, (1.8, 1.25, 1.5, 1.25)[tipo]))
    # un rayo suelto (sin vecinos) parece un palito perdido: no va
    hay = {r[0] for r in R}
    return [r[1:] for r in R if (r[0] - 1) % n in hay or (r[0] + 1) % n in hay]


def dibujar_rayos(R):
    F = []
    for p0, p1, w in R:
        F += aguja(p0, p1, w, donde=0.2)
    return F


# ================================================================ espadas

ESP = dict(C=(0.0, 36.0), ang=28.0, dg=158.6, dt=129.0, hoja=13.0, puno=28.0)


def espada_local(rng, tex):
    """Espada en coordenadas propias: guarda en el origen, hoja hacia +y, puño hacia -y.
    Devuelve dict de partes (cada una lista de polígonos)."""
    Lb = ESP['dg'] + ESP['dt']
    w0 = ESP['hoja']
    P = {}

    def ancho_hoja(s):
        s = np.asarray(s, float)
        w = w0 * (1 - 0.30 * s)
        corte = 0.80
        m = s > corte
        w[m] = w0 * (1 - 0.30 * corte) * ((1 - s[m]) / (1 - corte)) ** 0.8
        return w
    eje = np.stack([np.zeros(400), np.linspace(2.0, Lb, 400)], 1)
    P['hoja'] = D.trazo(eje, ancho_hoja, paso=0.5)
    P['hoja_sil'] = [contorno_trazo(eje, ancho_hoja)]
    # canal calado en el centro de la hoja: 2.2 mm junto a la guarda, 1 mm al final, punta corta
    ce = np.stack([np.zeros(300), np.linspace(17.0, Lb * 0.78, 300)], 1)
    fin = 3.0 / (Lb * 0.78 - 17.0)
    P['cresta'] = D.trazo(ce, lambda s: np.where(s < 1 - fin, 2.2 - 1.2 * s,
                                                 1.0 * np.clip((1 - s) / fin, 0, 1) ** 0.7), paso=0.3)

    # guarda: nudo en rombo + lengüeta sobre la hoja + gavilanes que bajan y se enroscan hacia la hoja
    guarda = [nudo((0, 0), 6.4, 8.4, p=1.9)]
    guarda += D.espina((0, 6.0), (0, 1), 15, 4.4, afilado=1.0)
    for lado in (1, -1):
        g_rng = np.random.default_rng(int(rng.integers(0, 10 ** 6)))
        q = np.linspace(0, 1, 34)
        recta = np.stack([3 + 16.5 * q, 1.9 * q ** 2], 1)
        th = np.radians(np.linspace(-90, 205, 100))
        rr = np.linspace(6.0, 2.6, 100)
        Q = np.array((19.5, 7.9))
        curl = Q + np.stack([rr * np.cos(th), rr * np.sin(th)], 1)
        cl = np.vstack([recta, curl[1:]])
        cl[:, 0] *= lado
        partes, _ = espinoso(cl, lambda s: np.interp(s, [0, 0.35, 1], [6.2, 3.6, 1.7]), g_rng, tex,
                             cada=6.5, largo_esp=(1.3, 2.2), angulo=(30, 55), lados=(-lado,),
                             puntas=(0, 0.12), adelante=0.95, ancho_esp=0.38, pelos=0.30,
                             largo_pelo=(0.8, 1.6), ancho_pelo=(0.8, 1.0), tope=7.5, curva_esp=0.08)
        guarda += formas(partes)
    P['guarda'] = guarda

    # puño con virolas y vendas caladas en diagonal
    y1, y2 = -10.6, -10.6 - ESP['puno']
    pe = np.stack([np.zeros(60), np.linspace(y1 - 0.5, y2 + 0.5, 60)], 1)
    P['puno'] = D.trazo(pe, lambda s: 7.0 + 1.1 * np.sin(np.pi * s), paso=0.4)
    P['virolas'] = [np.array([(-5.0, y - 1.5), (5.0, y - 1.5), (5.0, y + 1.5), (-5.0, y + 1.5)])
                    for y in (y1, y2)]
    vendas = []
    y = y1 - 4.6
    while y > y2 + 2.5:
        vendas += D.trazo(np.array([(-5.8, y - 2.4), (5.8, y + 2.4)]), 1.0, paso=0.3)
        y -= 4.4
    P['vendas'] = vendas

    # pomo: nudo de lados cóncavos con una aguja larga, dos medianas y dos cortas de lado
    yp = y2 - 1.5 - 7.2
    pomo = [nudo((0, yp), 6.2, 6.6, p=1.9)]
    pomo += D.espina((0, yp - 4.0), (0, -1), 17.0, 4.0, afilado=1.15)
    for lado in (1, -1):
        pomo += D.espina((lado * 2.4, yp - 3.0), D.rotar_vec((0, -1), lado * 36), 10.5, 3.0,
                         curva=-0.06 * lado, afilado=1.15)
        pomo += D.espina((lado * 4.0, yp + 0.6), (lado, 0.25), 6.5, 2.6, curva=0.05 * lado)
    P['pomo'] = pomo
    return P


def colocar(P, lado):
    """Lleva la espada a su lugar. lado=1: puño arriba a la derecha, punta abajo a la izquierda;
    lado=-1: su espejo."""
    a = ESP['ang']
    u = np.array([math.sin(math.radians(a)), -math.cos(math.radians(a))])  # hacia el puño
    g = np.array(ESP['C']) + u * ESP['dg']
    out = {}
    for kq, v in P.items():
        f = D.mover(D.rotar(v, a), g[0], g[1])
        out[kq] = f if lado == 1 else D.espejo(f)
    return out


def silueta_espada(E):
    return E['hoja_sil'] + E['guarda'] + E['puno'] + E['virolas'] + E['pomo']


def dibujar_espada(L, E):
    """Hoja → puño → virolas → guarda → pomo, cada pieza con su filito de separación."""
    cortar(L, silueta_espada(E), 1.3)          # hueco contra lo de atrás (rayos, la otra espada)
    L.poner(E['hoja'])
    L.quitar(E['cresta'])
    L.poner(E['puno'])
    L.quitar(E['vendas'])
    cortar(L, E['virolas'], 1.0)
    L.poner(E['virolas'])
    cortar(L, E['guarda'], 1.0)
    L.poner(E['guarda'])
    cortar(L, E['pomo'], 1.0)
    L.poner(E['pomo'])


def puntos(formas_, cada=3):
    return np.vstack([p[::cada] for p in D._lista(formas_)])


# ================================================================ composición

def componer():
    L = D.Lienzo(ANCHO, ALTO, px_mm=4 if RAPIDO else 12, sobre=2 if RAPIDO else 3)
    rng = np.random.default_rng(2061)

    # espadas: la izquierda es espejo de una hermana (mismas espinas grandes, otro borde)
    s_esp = int(rng.integers(0, 10 ** 6))
    Ed = colocar(espada_local(np.random.default_rng(s_esp), np.random.default_rng(31)), 1)
    Ei = colocar(espada_local(np.random.default_rng(s_esp), np.random.default_rng(32)), -1)
    hojas = [puntos(E['hoja_sil'], 2) for E in (Ed, Ei)]
    puno_pts = [puntos(E['guarda'] + E['puno'] + E['virolas'] + E['pomo'], 2) for E in (Ed, Ei)]
    pts_esp = np.vstack(hojas + puno_pts)
    pts_puno = np.vstack(puno_pts)
    filos = np.vstack([puntos(E['hoja_sil'], 1) for E in (Ed, Ei)])     # contorno de las hojas
    u_, E_, N_ = elipse_corona()
    cx, cy = CORONA['c']
    # ejes de las hojas (guarda → punta) para que las púas no corran pegadas a lo largo de una hoja
    ua = np.array([math.sin(math.radians(ESP['ang'])), -math.cos(math.radians(ESP['ang']))])
    ejes = []
    for sx in (1, -1):
        g = np.array(ESP['C']) + ua * ESP['dg']; t = np.array(ESP['C']) - ua * ESP['dt']
        ejes.append((g * (sx, 1), t * (sx, 1)))

    def cerca(q, pts, r):
        return np.min(np.sum((pts - q) ** 2, axis=1)) < r * r

    def paralela_a_hoja(b, p):
        d = p - b
        for g, t in ejes:
            ab = t - g
            if min(D_seg(p, g, t), D_seg((b + p) / 2, g, t)) < ESP['hoja'] / 2 + 2.5:
                cosang = abs(np.dot(d, ab)) / (np.linalg.norm(d) * np.linalg.norm(ab) + 1e-9)
                if cosang > math.cos(math.radians(38)):
                    return True
        return False

    R = rayos_halo(np.random.default_rng(5), Mapa(silueta_espada(Ed) + silueta_espada(Ei), 2.6))

    def toca_rayo(b, p, margen=2.9):
        return any(min(D_seg(p, r0, r1), D_seg((b + p) / 2, r0, r1), D_seg(r0, b, p)) < margen + w / 2
                   or _cortan(b, p, r0, r1) for r0, r1, w in R)

    def veto_cruz(b, p):
        if toca_rayo(b, p):
            return True
        for q in (p, (b + p) / 2):
            if cerca(q, pts_puno, 4.5):                          # gavilanes, puño y pomo libres
                return True
            if ((q[0] - cx) / (CORONA['rx'] + 7)) ** 2 + ((q[1] - cy) / (CORONA['ry'] + 7)) ** 2 < 1:
                return True                                     # el cruce queda limpio
        if roza_filo(b, p):
            return True
        return paralela_a_hoja(b, p)

    def roza_filo(b, p):    # punta que muere junto al filo de una hoja deja una astilla de hoja
        return any(cerca(b + f * (p - b), filos, 2.2) for f in (1.0, 0.8))

    def veto_pelo_cruz(b, p):
        return cerca(b, E_, 8.5) or toca_rayo(b, p, 2.4)        # pasos de la corona limpios

    def sobre_cruz(q):      # dentro del anillo y encima de la cruz parecería un alfiler clavado;
        dentro = ((q[0] - cx) / CORONA['rx']) ** 2 + ((q[1] - cy) / CORONA['ry']) ** 2 < 1
        if dentro and (abs(q[0]) < G * 0.8 or abs(q[1] - YC) < G * 0.8):
            return True         # y sobre el filo de un palo se enreda con sus pelos
        return abs(abs(q[0]) - G * 0.5) < 4.5 or (abs(abs(q[1] - YC) - G * 0.5) < 4.5 and abs(q[0]) < EXT['lado'])

    def barba(b, p):        # púa que cuelga bajo el anillo junto al palo: ahí solo van los goteos
        return (p[1] > cy + CORONA['ry'] * 0.55 and abs(p[0]) < 33
                and (p[1] - b[1]) > 0.6 * abs(p[0] - b[0]))

    def junto_al_palo(b, p):    # donde la corona pasa por detrás del palo de arriba
        return b[1] < cy and min(abs(b[0]), abs(p[0])) < G * 0.5 + 9

    def veto_corona(b, p):
        m = (b + p) / 2
        return (cerca(p, pts_esp, 3.0) or cerca(m, pts_esp, 3.0) or sobre_cruz(p) or sobre_cruz(m)
                or barba(b, p) or junto_al_palo(b, p) or toca_rayo(b, p))

    ramas = corona_partes(np.random.default_rng(77), np.random.default_rng(78), veto=veto_corona)
    C = cruz(np.random.default_rng(404), 405, veto=veto_cruz, veto_pelo=veto_pelo_cruz,
             semilla_brazos=SEMILLA_BRAZOS)

    # 1. resplandor (no pasa detrás de las espadas; las púas lo esquivan)
    L.poner(dibujar_rayos(R))
    # 2. espadas
    dibujar_espada(L, Ed)
    dibujar_espada(L, Ei)
    # 3. corona completa (delante de rayos y espadas)
    cortar(L, formas_r(ramas), 1.3)
    dibujar_corona(L, ramas)
    # 4. cruz
    cortar(L, C, 1.4)
    L.poner(C)
    # 5. tramos de la corona que pasan por delante de la cruz: brazos y palo de abajo
    #    (de un punto sin cruce de la trenza a otro: u0 y u1 múltiplos de 1/2k)
    h = 1.0 / (2 * CORONA['k'])  # un cruce de la trenza a cada lado del palo
    for uc in (0.0, 0.25, 0.5):
        tr = rango(ramas, 0, uc - h, uc + h) + rango(ramas, 1, uc - h, uc + h)
        cortar(L, tr, 1.3, dentro=C, margen_dentro=1.4)
        dibujar_corona(L, ramas, uc - h, uc + h)
    # 6. goteos de la corona
    got = goteos_corona(np.random.default_rng(12))
    cortar(L, [p for p in got if p[:, 1].min() > cy + CORONA['ry'] + 3.5], 1.0)   # solo abajo:
    L.poner(got)                                                                  # cuelgan pegados
    qq = limpiar(L)
    print('motas quitadas %d, agujeros tapados %d' % qq)
    return L


def vista_rapida(L, ruta):
    """Vista de prueba con el contorno oscuro simulado (dilatación de la tinta)."""
    m = L.mascara()
    tinta = m > 0.5
    borde = _dilatar(tinta, int(round(CONTORNO_MM * L.px_mm)))
    im = np.zeros(m.shape + (3,), np.uint8); im[:] = (155, 155, 155)
    im[borde] = (20, 11, 13)
    im[tinta] = (111, 21, 35)
    Image.fromarray(im).save(ruta)


if __name__ == '__main__':
    import time
    t = time.time()
    L = componer()
    print('dibujo %.1f s' % (time.time() - t))
    if RAPIDO:
        out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/espalda-rapido.png'
        vista_rapida(L, out)
        print(out)
    else:
        salida(L, 'espalda-cruz', 'Reliq · Espalda B · Cruz y espadas · 30 × 38 cm')
        print('total %.1f s' % (time.time() - t))
