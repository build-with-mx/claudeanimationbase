"""Familia LETRAS METAL · RELIQ (piezas 21-24), una tinta, vector exacto.

21 reliq-metal      «RELIQ» metal con alas de plumas-navaja (~28 cm de ancho: pecho o espalda de
                    playera o sudadera)
22 reliq-daga       «RELIQ» donde la I es una daga: el pomo sale muy arriba de la palabra y la hoja
                    muy abajo (~22 cm de ancho)
23 espalda-daga     espalda de sudadera (~29 × 40 cm): «RELIQ» entero sobre la guarda de una daga
                    grande (la hoja va detrás y debajo, nunca parte una letra) y un núcleo de espinas
24 monograma-r      sigilo: la R sola con púas, una daga en el asta y una estrella (~10 cm, pecho o
                    manga)

Cómo están hechas las letras (segunda vuelta, revisión de dirección de arte):
- Cada letra es GEOMETRÍA EXACTA: astas y barras son polígonos de orillas rectas (nada de cintura
  ni de pluma que ondule), las contraformas se sacan corriendo cada orilla hacia adentro su grosor
  y cruzando las orillas corridas (esquinas en inglete, filosas).
- Peso parejo: astas H/7, barras 0.12·H (un poco más delgadas: corrección óptica), diagonales
  0.135·H. Letras condensadas con influencia gótica: cuenco de la R en punta, cortes en diagonal y
  la Q como una O angulosa con rincones calados.
- Cada asta vertical se alarga en una púa LARGA y delgada arriba y abajo. El largo NO es a mano:
  una `Envolvente` simétrica (arco apuntado, más alta al centro) dice hasta dónde llega cada punta
  y hacia dónde se abre (abanico), y se resuelve el largo exacto para que la punta caiga en ella.
  Las barras (brazos de la E, pie de la L) terminan en púas laterales que se curvan hacia la
  envolvente; algunas puntas se bifurcan (horquilla).
- Las púas son navajas de flancos casi rectos: el tramo más fino que 0.5 mm mide menos de 9 mm.
- Alas: 5 navajas curvas por lado en abanico de pluma, encimadas (cada una pasa sobre la de abajo
  con un hueco limpio), con barbas del lado convexo.
Ninguna letra sale de una fuente ni de otra marca.

Ejecutar:
  python3 letras.py                  todas las piezas (svg/, png/, vistas/, revisión y hoja-letras)
  python3 letras.py 21 23            solo esas piezas
  python3 letras.py 21 --rapido x.png  vista chica para iterar (no escribe archivos finales)
  python3 letras.py --hoja           solo la hoja de contacto (con los PNG ya hechos)
  REVISION=carpeta python3 letras.py 22  además guarda la imagen de la revisión de impresión
"""
import math
import os
import sys

import numpy as np
import shapely
from shapely.geometry import Point, Polygon

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil

# pesos (fracción de H)
ASTA = 1 / 7          # astas verticales
BARRA = 0.12          # barras horizontales
DIAG = 0.135          # diagonales
FINO_MAX = 9.0        # mm: largo máximo del tramo de una púa más fino que 0.5 mm


def _norm(a):
    return (a + 180.0) % 360.0 - 180.0


# ================================================================ geometría exacta

def poligono(pts):
    return T.Forma.de_poligonos([np.asarray(pts, float)])


def de_shapely(g):
    return T.Forma.de_shapely(g)


def interior(contorno, pesos):
    """Contraforma de un polígono cuyas orillas tienen grosores distintos: cada orilla se corre
    hacia adentro su grosor (mm) y los vértices nuevos son los cruces de las orillas corridas
    (esquinas en inglete: filosas y exactas)."""
    q = np.asarray(contorno, float)
    n = len(q)
    poly = Polygon(q)
    lineas = []
    for i in range(n):
        a, b = q[i], q[(i + 1) % n]
        d = (b - a) / np.linalg.norm(b - a)
        nl = np.array([d[1], -d[0]])
        m = (a + b) / 2
        if not poly.contains(Point(*(m + nl * 1e-3))):
            nl = -nl
        lineas.append((a + nl * pesos[i], d))
    out = []
    for i in range(n):
        (p1, d1), (p2, d2) = lineas[i - 1], lineas[i]
        t, _ = np.linalg.solve(np.array([d1, -d2]).T, p2 - p1)
        out.append(p1 + t * d1)
    return np.array(out)


def franja(a, b, w, ext=(0.0, 0.0)):
    """Banda recta de ancho w de a a b (puntas perpendiculares), alargada ext mm en cada punta."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = (b - a) / np.linalg.norm(b - a)
    n = np.array([-d[1], d[0]])
    a2, b2 = a - d * ext[0], b + d * ext[1]
    return np.array([a2 + n * w / 2, b2 + n * w / 2, b2 - n * w / 2, a2 - n * w / 2])


def semiplano(p, normal, R=4000.0):
    """Semiplano {x : (x − p)·normal ≤ 0} como polígono de shapely (para cortar en diagonal)."""
    p = np.asarray(p, float)
    n = np.asarray(normal, float) / np.linalg.norm(normal)
    t = np.array([-n[1], n[0]])
    return Polygon([p + t * R, p + t * R - n * R, p - t * R - n * R, p - t * R])


def _trazo_tabla(c, anchos, tapa='plana', sesgo=0.0):
    """Trazo por la polilínea c con un ancho por muestra (mm)."""
    c = np.asarray(c, float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))])
    L = max(s[-1], 1e-9)
    w = np.asarray(anchos, float)
    wm = max(float(w.max()), 1e-6)
    f = lambda u: np.interp(np.asarray(u, float) * L, s, w / wm)
    return T.Trazo(c, wm, f, sesgo=sesgo, tapa=tapa)


def espina(base, rumbo, ancho, largo, giro=0.0, tension=1.0, meter=0.8, q=1.3, hombro=0.0, colmillo=0,
           corte=0.55):
    """Púa larga que continúa un asta: arranca `meter` mm adentro con el ancho del asta y se afila
    como navaja de flancos casi rectos (exponente q, que se baja solo si hace falta para que el
    tramo más fino que 0.5 mm no pase de FINO_MAX).

    colmillo = ±1: la curva guía es la orilla del asta de ese lado (+1 = la orilla que queda a la
    izquierda de quien va por la púa) y todo el ancho crece hacia el otro lado: la orilla de afuera
    del asta sigue derecho en la púa y la de adentro se corta en diagonal (hombro de colmillo) hasta
    `hombro`·ancho en un largo de `corte`·ancho; luego sigue la navaja recta."""
    o = np.asarray(base, float)
    th = math.radians(rumbo)
    d = np.array([math.cos(th), math.sin(th)])
    c1 = T.clotoide(o, rumbo, largo, giro, tension)
    c = np.vstack([T.remuestrear(np.array([o - d * meter, o])), c1[1:]])
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))]) - meter
    x = np.clip(s / largo, 0, 1)
    w0 = ancho * (hombro if hombro else 1.0)
    if w0 > 0.5 and largo > FINO_MAX:
        q = min(q, math.log(0.5 / w0) / math.log(FINO_MAX / largo))
    w = w0 * (1 - x) ** q
    if hombro:
        h = corte * ancho
        w = np.where(s < h, np.maximum(w, ancho - (ancho - w0 * (1 - h / largo) ** q) * np.clip(s / h, 0, 1)), w)
    return _trazo_tabla(c, w, sesgo=float(colmillo))


def lado_convexo(t, u0=0.4, u1=0.9):
    """+1 si la orilla izquierda del trazo es la de afuera de la curva entre u0 y u1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


def barba(t, u, largo, lado=None, angulo=26.0, ancho=None, giro=-6.0, q=1.6, r=0.4):
    """Barba (espina larga que sigue la curva) en la orilla convexa de `t`, fundida con filete."""
    lado = lado or lado_convexo(t, max(0.0, u - 0.15), min(1.0, u + 0.3))
    w = ancho or max(0.42 * t.ancho_en(u), 1.1)
    b = T.brotar(t, u, lado, largo, giro=giro, angulo=angulo, ancho=w, tension=0.9, suelta=0.28, q=q)
    return T.filete(t.forma(), [b], r=r)


# ================================================================ envolvente simétrica

class Envolvente:
    """Silueta de las puntas: arco apuntado simétrico respecto a x = xc.

    arriba / abajo: (alto en el centro, alto en los extremos) en mm, medidos desde la línea de
    mayúsculas hacia arriba y desde la línea base hacia abajo. R: semiancho (mm) donde se alcanza el
    alto de los extremos. p: forma del arco (1 = rombo, 1.5-2 = arco gótico). abre: ángulo con la
    vertical del rumbo final de las púas (en el centro, en los extremos)."""

    def __init__(self, H, xc, R, arriba, abajo, abre=(3.0, 38.0), p=1.6):
        self.H, self.xc, self.R = H, xc, R
        self.arr, self.aba, self.abre, self.p = arriba, abajo, abre, p

    def _t(self, x):
        return min(1.0, abs(x - self.xc) / self.R)

    def alto(self, tipo, x):
        A0, A1 = self.arr if tipo == 'arriba' else self.aba
        return A1 + (A0 - A1) * (1 - self._t(x) ** self.p)

    def y_punta(self, tipo, x, peso=1.0):
        return -peso * self.alto('arriba', x) if tipo == 'arriba' else self.H + peso * self.alto('abajo', x)

    def rumbo_final(self, tipo, x):
        t = self._t(x)
        phi = self.abre[0] + (self.abre[1] - self.abre[0]) * t ** 1.2
        s = 1.0 if x >= self.xc else -1.0
        return (-90.0 + s * phi) if tipo == 'arriba' else (90.0 - s * phi)

    def resolver(self, base, rumbo, tipo, peso=1.0, tension=1.0, fin=None):
        """(largo, giro) de la púa que sale de `base` con `rumbo` y cuya punta cae en la envolvente
        (a `peso` de su alto). `fin`: rumbo final a mano (si no, el del abanico)."""
        base = np.asarray(base, float)
        auto = fin is None
        if auto:
            # el rumbo final depende de dónde cae la punta: unas pasadas bastan
            fin = self.rumbo_final(tipo, base[0])
        for _ in range(4):
            giro = _norm(fin - rumbo)
            v = T.clotoide((0.0, 0.0), rumbo, 100.0, giro, tension, paso=0.5)[-1] / 100.0
            lo, hi = 0.5, 600.0
            for _ in range(60):
                L = (lo + hi) / 2
                tip = base + v * L
                yt = self.y_punta(tipo, tip[0], peso)
                pasa = tip[1] < yt if tipo == 'arriba' else tip[1] > yt
                if pasa:
                    hi = L
                else:
                    lo = L
            if not auto:
                break
            nuevo = self.rumbo_final(tipo, (base + v * L)[0])
            if abs(_norm(nuevo - fin)) < 0.5:
                break
            fin = nuevo
        return L, giro


# ================================================================ letras

class Glifo:
    """Una letra con orilla izquierda en x0. Coordenadas normalizadas: x en H desde x0, y en H desde
    la línea de mayúsculas (0) hasta la línea base (1), hacia abajo."""

    def __init__(self, x0, H, env, ancho):
        self.x0, self.H, self.env, self.ancho = x0, H, env, ancho
        self.tinta = []         # cuerpo de la letra
        self.contras = []       # contraformas (se restan del cuerpo)
        self.puas = []          # púas (Trazo) que se suman después de calar
        self.extra = []         # formas que se suman tal cual (horquillas, barbas)
        self.encima = []        # formas que pasan por encima del resto con hueco

    def Q(self, x, y):
        return np.array([self.x0 + x * self.H, y * self.H])

    def pol(self, pts):
        f = poligono([self.Q(*p) for p in pts])
        self.tinta.append(f)
        return f

    def rect(self, x0, y0, x1, y1):
        return self.pol([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])

    def cuenco(self, pts, pesos):
        """Cuenco de orillas rectas: contorno exterior `pts` y grosor (fracción de H) por orilla."""
        q = np.array([self.Q(*p) for p in pts])
        self.tinta.append(poligono(q))
        self.contras.append(poligono(interior(q, [w * self.H for w in pesos])))

    def barra(self, a, b, w, corte_a=None, corte_b=None):
        """Barra recta de a a b (normalizados) de ancho w·H. corte_*: (punto, normal) normalizados
        de un corte recto en ese extremo (la barra se alarga y se corta ahí)."""
        A, B = self.Q(*a), self.Q(*b)
        g = Polygon(franja(A, B, w * self.H, (0.6 * self.H if corte_a else 0, 0.6 * self.H if corte_b else 0)))
        for c in (corte_a, corte_b):
            if c:
                g = g.intersection(semiplano(self.Q(*c[0]), c[1]))
        f = de_shapely(g)
        self.tinta.append(f)
        return f

    def pua(self, p, rumbo, ancho, tipo, peso=1.0, tension=1.0, fin=None, q=1.3, hombro=None,
            horquilla=None, largo=None, meter=0.8, lado=None, corte=0.55):
        """Púa que sale del centro p (normalizado) del extremo de un trazo, con `rumbo` y ancho·H en
        la base. Con `largo` (fracción de H) el largo es fijo; si no, la envolvente lo resuelve.
        lado: orilla que sigue derecho en la púa (−1 izquierda, +1 derecha en pantalla, 0 = púa
        centrada; None = la de afuera según el abanico). hombro: ancho tras el corte diagonal
        (fracción; por omisión 0.55 en púas de colmillo). horquilla = (u, lado, fracción del largo,
        ángulo): una rama que se abre de la púa (punta bifurcada)."""
        H = self.H
        w = ancho * H
        th = math.radians(rumbo)
        d = np.array([math.cos(th), math.sin(th)])
        perp = np.array([-d[1], d[0]])
        centro = self.Q(*p)
        if lado is None:
            lado = 1 if (self.env is None or centro[0] >= self.env.xc) else -1
        if lado:
            fuera = perp if perp[0] * lado > 0 else -perp
            base = centro + fuera * w / 2
            n_izq = np.array([d[1], -d[0]])
            colmillo = 1 if np.dot(-fuera, n_izq) > 0 else -1
            hombro = 0.55 if hombro is None else hombro
        else:
            base, colmillo = centro, 0
            hombro = 0.0 if hombro is None else hombro
        if largo is not None:
            L, giro = largo * H, (_norm(fin - rumbo) if fin is not None else 0.0)
        else:
            L, giro = self.env.resolver(base, rumbo, tipo, peso, tension, fin)
        t = espina(base, rumbo, w, L, giro, tension, q=q, hombro=hombro, meter=meter, colmillo=colmillo,
                   corte=corte)
        self.puas.append(t)
        if horquilla:
            u, lh, f, ang = horquilla
            b = T.brotar(t, u, lh, f * L, giro=-ang * 0.35, angulo=ang, ancho=max(0.62 * t.ancho_en(u), 1.0),
                         tension=0.9, suelta=0.3, q=1.25)
            self.extra.append(T.filete(t.forma(), [b], r=0.35))
        return t

    def final(self):
        f = T.unir(self.tinta)
        if self.contras:
            f = f - T.unir(self.contras)
        f = T.unir(f, self.puas, self.extra)
        for e in self.encima:
            f = T.cruzar(f, e, self.hueco_cruce)
        return f

    hueco_cruce = 0.9


A, B, D = ASTA, BARRA, DIAG


def letra_R(g, pierna_fin=None, pierna_peso=0.5, horquilla=True, cuerno=True, gavilan=0.0):
    g.rect(0, 0, A, 1)
    if gavilan:
        # la barra de arriba sale a la izquierda del asta y sube en púa (gavilán, como de guarda)
        g.rect(-0.02, 0, A / 2, B)
        g.pua((-0.02, B / 2), 180, B, None, largo=gavilan, fin=-118, tension=1.3, lado=0, q=1.2)
    # cuenco en punta: barra arriba, diagonal, lado derecho, diagonal de regreso y cierre al asta
    g.cuenco([(A / 2, 0), (0.39, 0), (0.575, 0.15), (0.575, 0.305), (0.345, 0.525), (A / 2, 0.525)],
             [B, D, A, D, B, A / 2])
    # pierna: diagonal del cuenco a la línea base; arriba se esconde en la barra del cuenco
    pie = (0.55, 1.0)
    g.barra((0.29, 0.40), pie, A, corte_a=((0, 0.44), (0, -1)))
    ang = math.degrees(math.atan2(pie[1] - 0.40, pie[0] - 0.29))
    g.pua((A / 2, 0), -90, A, 'arriba', 1.0, lado=-1)
    g.pua((A / 2, 1), 90, A, 'abajo', 1.0, lado=-1,
          horquilla=(0.42, -1, 0.26, 22) if horquilla else None)
    if cuerno:
        # cuerno del hombro del cuenco (equilibra la púa izquierda de la Q)
        g.pua((0.43, 0.035), -90, 0.085, 'arriba', 0.62, lado=0, hombro=0.0, meter=1.2, tension=1.3)
    # la pierna sigue en púa que se dobla hacia afuera como las demás (garra bajo la R)
    g.pua(pie, ang, A, 'abajo', pierna_peso, fin=pierna_fin, tension=0.9, lado=0)
    return 0.6


def brazo(g, y0, x1, grueso, largo, giro, tipo=None):
    """Brazo horizontal de la E o pie de la L: barra recta del asta a x1 y una púa lateral que la
    continúa `largo` (fracción de H) y se dobla `giro` grados (− hacia arriba, + hacia abajo)."""
    g.rect(A - 0.01, y0, x1 + 0.005, y0 + grueso)
    g.pua((x1, y0 + grueso / 2), 0, grueso, tipo, largo=largo, fin=giro, tension=1.4, lado=0, q=1.15)


def letra_E(g):
    g.rect(0, 0, A, 1)
    # brazos rectos del peso de barra que se alargan en púas laterales (arriba sube, abajo baja)
    brazo(g, 0, 0.25, B, 0.24, -30)
    brazo(g, 0.44, 0.19, B * 0.95, 0.17, 0)
    brazo(g, 1 - B, 0.25, B, 0.24, 30)
    g.pua((A / 2, 0), -90, A, 'arriba', 1.0)
    g.pua((A / 2, 1), 90, A, 'abajo', 1.0)
    return 0.44


def letra_L(g, cruz=True, arriba=1.0, abajo=1.0):
    g.rect(0, 0, A, 1)
    brazo(g, 1 - B, 0.27, B, 0.24, 30)
    if arriba:
        t = g.pua((A / 2, 0), -90, A * (1.06 if cruz else 1.0), 'arriba', arriba, lado=0 if cruz else None)
        if cruz:
            # cruz en la púa del centro: dos barbas iguales que se abren hacia arriba
            for lh in (-1, 1):
                b = T.brotar(t, 0.2, lh, 0.26 * t.L, giro=-6, angulo=38, ancho=0.5 * t.ancho_en(0.2),
                             tension=0.9, suelta=0.25, q=1.25)
                g.extra.append(T.filete(t.forma(), [b], r=0.35))
    if abajo:
        g.pua((A / 2, 1), 90, A * (1.06 if cruz else 1.0), 'abajo', abajo, lado=0 if cruz else None)
    return 0.44


def letra_I(g):
    g.rect(0, 0, A, 1)
    g.pua((A / 2, 0), -90, A, 'arriba', 1.0)
    g.pua((A / 2, 1), 90, A, 'abajo', 1.0)
    return A


def letra_Q(g, w=0.6, cola=1.45, izq_arriba=0.62, izq_abajo=0.55, gavilan=0.0):
    g.rect(0, 0, A, 1)
    if gavilan:
        g.rect(w - A / 2, 0, w + 0.02, B)
        g.pua((w + 0.02, B / 2), 0, B, None, largo=gavilan, fin=-62, tension=1.3, lado=0, q=1.2)
    g.rect(w - A, 0, w, 1)
    g.rect(A - 0.01, 0, w - A + 0.01, B)
    g.rect(A - 0.01, 1 - B, w - A + 0.01, 1)
    # rincones calados en diagonal (arriba a la izquierda y abajo a la derecha: O gótica)
    c = 0.11
    g.pol([(A - 0.01, B - 0.01), (A + c, B - 0.01), (A - 0.01, B + c)])
    g.pol([(w - A + 0.01, 1 - B + 0.01), (w - A - c, 1 - B + 0.01), (w - A + 0.01, 1 - B - c)])
    if izq_arriba:
        g.pua((A / 2, 0), -90, A, 'arriba', izq_arriba, lado=-1)
    if izq_abajo:
        g.pua((A / 2, 1), 90, A, 'abajo', izq_abajo, lado=-1)
    g.pua((w - A / 2, 0), -90, A, 'arriba', 1.0, lado=1)
    H = g.H
    if cola:
        # la cola: navaja que nace dentro de la O, cruza la esquina de abajo por ENCIMA (con hueco) y
        # baja en curva; `cola` = largo en H
        t = T.garra(g.Q(0.22, 0.52), 38, cola * H, 44 * min(1.0, cola / 1.45) ** 0.5, A * H * 1.1, tension=1.0,
                    vientre=0.3, raiz=0.0, p=1.3, q=1.5, sesgo=0.35)
        g.encima.append(t.forma())
    return w


def hueco_I(g):
    """Lugar de la I cuando la dibuja otra cosa (la daga)."""
    return A


ALFABETO = {'R': letra_R, 'E': letra_E, 'L': letra_L, 'I': letra_I, 'Q': letra_Q}


def palabra(texto, H, env_kw, hueco=0.1, especiales=None, kern=None, centro_en=None):
    """Letras de `texto` con el centro de la caja de avance en x = 0 (o, con `centro_en`, el centro
    de esa letra). env_kw: argumentos de la Envolvente. Devuelve (lista de Glifo, x0 de cada letra,
    ancho total)."""
    especiales = especiales or {}
    kern = kern or {}
    anchos = []
    for i, ch in enumerate(texto):
        # primera pasada a escala chica solo para medir el avance de cada letra
        g = Glifo(0, 10, Envolvente(10, 0, 10, (5, 5), (5, 5)), 0)
        anchos.append((especiales.get(i) or ALFABETO[ch])(g))
    xs, x = [], 0.0
    for i, ch in enumerate(texto):
        if i:
            x += kern.get(texto[i - 1] + ch, 0.0) * H
        xs.append(x)
        x += anchos[i] * H + hueco * H
    total = x - hueco * H
    c = total / 2 if centro_en is None else xs[centro_en] + anchos[centro_en] * H / 2
    xs = [v - c for v in xs]
    env = Envolvente(H, **env_kw)
    letras = []
    for i, ch in enumerate(texto):
        g = Glifo(xs[i], H, env, anchos[i])
        (especiales.get(i) or ALFABETO[ch])(g)
        letras.append(g)
    return letras, xs, total


# ================================================================ alas de plumas-navaja

def ala(raiz, H, largos=(1.85, 1.6, 1.37, 1.14, 0.93), anchos=(0.19, 0.18, 0.17, 0.16, 0.15),
        rumbos=(208.0, 194.0, 180.0, 166.0, 152.0), giros=(34.0, 32.0, 30.0, 28.0, 26.0),
        alturas=(0.1, 0.21, 0.32, 0.43, 0.54), tension=1.3, hueco=1.0,
        barbas=((0.46, 0.27), (0.68, 0.17)), raiz_limpia=0.35, vena=1.0):
    """Ala IZQUIERDA (la derecha es su espejo): navajas curvas que nacen escalonadas en la orilla de
    afuera del asta (raíz = (x de esa orilla, y de la línea de mayúsculas)) y se abren en abanico de
    pluma, de la de arriba (la más larga) a la de abajo. Cada navaja se levanta hacia la punta, pasa
    por ENCIMA de la de abajo con un hueco limpio (capas de pluma) y lleva barbas del lado convexo
    (abajo) que apuntan hacia la punta."""
    rx, ry = raiz
    plumas = []
    for i in range(len(largos)):
        t = T.garra((rx + 0.06 * H, ry + alturas[i] * H), rumbos[i], largos[i] * H, giros[i], anchos[i] * H,
                    tension=tension, vientre=0.24, raiz=0.9, p=1.0, q=1.4, sesgo=-0.3)
        lc = lado_convexo(t, 0.3, 0.95)
        hijos = [T.brotar(t, u, lc, fr * t.L, giro=-4, angulo=17, ancho=0.34 * t.ancho_en(u), tension=0.9,
                          suelta=0.35, q=1.2) for u, fr in barbas]
        f = T.filete(t.forma(), hijos, r=0.35)
        if vena:
            # vena calada a lo largo de la pluma, corrida hacia el lado que queda a la vista (abajo)
            f = f - T.linea_interior(t, 0.16, 0.7, desplaz=0.28 * lc, ancho=vena, minimo=0.62).forma()
        plumas.append(f)
    out = plumas[-1]
    for f in reversed(plumas[:-1]):
        out = T.unir(T.recortar_con_hueco(out, f, hueco), f)
    # junto a la raíz, las astillas que dejan los huecos al juntarse se quitan (apertura local)
    zona = T.Forma.de_poligonos([np.array([[rx - raiz_limpia * H, ry - H], [rx + H, ry - H],
                                           [rx + H, ry + 2 * H], [rx - raiz_limpia * H, ry + 2 * H]], float)])
    return T.unir((out & zona).abrir(0.32), out - zona)


# ================================================================ previas

def recorte(forma, ruta, caja_mm, dpi=150):
    """Vista de un pedazo (x0, y0, x1, y1 en mm) a `dpi`, para mirar de cerca."""
    x0, y0, x1, y1 = caja_mm
    ventana = T.Forma.de_poligonos([np.array([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], float)])
    f = forma & ventana
    cv = T.curvas_bezier(f, tol=0.03)
    m = T.rasterizar(cv, (x0, y0, x1 - x0, y1 - y0), dpi=dpi, sobre=3, migaja_px=0)
    T.vista_tela(m, ruta, dpi=dpi, alto_px=10000, margen_mm=0)


def rapido(forma, ruta, alto=900):
    cv = T.curvas_bezier(forma, tol=0.05)
    caja = T.lienzo_de(forma, 4)
    dpi = min(150, alto / (caja[3] / 25.4))
    m = T.rasterizar(cv, caja, dpi=dpi, sobre=3, migaja_px=0)
    T.vista_tela(m, ruta, dpi=dpi, alto_px=alto, margen_mm=4)
    return caja


# ================================================================ 21 · RELIQ metal con alas

def logo(H=50.0, alas=True, env_kw=None, ala_kw=None, kern=None, especiales=None):
    kw = dict(xc=0.0, R=1.45 * H, arriba=(1.08 * H, 0.42 * H), abajo=(1.0 * H, 0.42 * H), abre=(3.0, 52.0))
    kw.update(env_kw or {})
    kern = {'RE': 0.05, 'LI': 0.06} if kern is None else kern
    letras, xs, total = palabra('RELIQ', H, kw, kern=kern, especiales=especiales)
    forma = T.unir([g.final() for g in letras])
    datos = dict(letras=letras, xs=xs, total=total)
    if alas:
        akw = dict(ala_kw or {})
        izq = ala((xs[0], 0.0), H, **akw)
        # la derecha nace de la orilla de afuera del asta derecha de la Q
        der = ala((-(xs[-1] + letras[-1].ancho * H), 0.0), H, **akw).espejo(0.0)
        forma = T.unir(forma, izq, der)
        datos['alas'] = (izq, der)
    return forma, datos


def pieza_21():
    f, _ = logo()
    return f


# ================================================================ 22 · la I es una daga

def estrella(c, r_arriba, r_abajo, r_lado, ancho, diag=0.0):
    """Estrella de cuatro puntas de flancos cóncavos (pomo) con centro c (mm)."""
    piezas = [espina(c, -90, ancho, r_arriba, meter=0.6 * ancho, q=1.6),
              espina(c, 90, ancho, r_abajo, meter=0.6 * ancho, q=1.6)]
    for r in (0, 180):
        piezas.append(espina(c, r, ancho * 0.85, r_lado, meter=0.6 * ancho, q=1.6))
    if diag:
        for r in (45, 135, -45, -135):
            piezas.append(espina(c, r, ancho * 0.55, diag, meter=0.4 * ancho, q=1.5))
    return T.unir(piezas)


def daga_I(H, y_pomo=-1.3, y_guarda=-0.42, y_punta=2.5, guarda=0.3, ancho_hoja=A, raja=True):
    """Daga vertical en x = 0 cuya parte entre la línea de mayúsculas y la base ES la I (asta recta
    del ancho de las astas, que sigue derecha arriba y abajo como las demás astas). Arriba: guarda
    alta con gavilanes que suben en púa, puño con anillos calados y pomo de estrella; abajo de la
    base: la hoja sigue derecha, se cierra en ojiva y lleva un canal calado."""
    w = ancho_hoja * H
    y1 = H                                  # línea base
    yt = y_punta * H
    yg = y_guarda * H
    gb = 0.1 * H                            # grueso de la guarda
    # hoja: derecha desde la guarda hasta 1.3 H y luego ojiva hasta la punta
    ys = np.linspace(yg - gb / 2, yt, 700)
    k0 = 1.3 * H
    u = np.clip((ys - k0) / (yt - k0), 0, 1)
    mw = w / 2 * (1 - u ** 1.9)
    hoja = poligono(np.vstack([np.stack([mw, ys], 1), np.stack([-mw[::-1], ys[::-1]], 1)]))
    if raja:
        canal = T.Trazo(T.remuestrear(np.array([[0, y1 + 0.2 * H], [0, y1 + 0.95 * H]])), 0.3 * w,
                        P(0.25, 0.0, 0.0, 1.0, 1.4), minimo=T.HUECO_MIN + 0.15, tapa='redonda')
        hoja = hoja - canal.forma()
    # guarda: barra delgada con gavilanes que suben en púa y un rombo macizo al centro
    barra = poligono([(-guarda * H, yg - gb), (guarda * H, yg - gb), (guarda * H, yg), (-guarda * H, yg)])
    gav = [espina((sgn * guarda * H, yg - gb / 2), 90 - sgn * 90, gb, 0.4 * H, giro=-sgn * 62, tension=1.2,
                  meter=0.5, q=1.25) for sgn in (-1, 1)]
    rombo = poligono([(0, yg - gb - 0.17 * H), (0.12 * H, yg - gb / 2), (0, yg + 0.15 * H), (-0.12 * H, yg - gb / 2)])
    # puño: un poco más ancho arriba, con dos anillos calados
    yp = y_pomo * H
    pu = poligono([(-0.048 * H, yg - gb), (0.048 * H, yg - gb), (0.06 * H, yp + 0.08 * H), (-0.06 * H, yp + 0.08 * H)])
    anillos = T.unir([poligono([(-H, y - 0.011 * H), (H, y - 0.011 * H - 0.025 * H), (H, y + 0.011 * H - 0.025 * H),
                                (-H, y + 0.011 * H)]) for y in np.linspace(yg - gb - 0.24 * H, yp + 0.2 * H, 2)])
    pu = pu - anillos
    pomo = estrella((0, yp), 0.5 * H, 0.14 * H, 0.25 * H, 0.12 * H, diag=0.11 * H)
    # remates de la I en la línea de mayúsculas y en la base: cuñas en punta a cada lado, para que el
    # asta se lea como letra (I) y no como el palo de una cruz
    remates = []
    for y in (0.0, y1):
        for sgn in (-1, 1):
            x0 = sgn * w / 2
            dy = 0.09 * H if y == 0 else -0.09 * H
            remates.append(poligono([(x0 - sgn * 0.5, y), (x0 + sgn * 0.16 * H, y), (x0 - sgn * 0.5, y + dy)]))
    return T.unir(hoja, barra, gav, rombo, pomo, pu, remates)


def pieza_22(H=58.0):
    """«RELIQ» donde la I es una daga: el pomo sale muy arriba de la palabra y la hoja muy abajo. Sin
    alas (la versión limpia para anuncios y pecho chico); las púas forman el mismo arco simétrico."""
    from functools import partial
    kw = dict(xc=0.0, R=1.5 * H, arriba=(0.95 * H, 0.42 * H), abajo=(0.9 * H, 0.42 * H), abre=(4.0, 50.0))
    esp = {0: partial(letra_R, gavilan=0.42), 2: partial(letra_L, cruz=False, arriba=0.55, abajo=1.0),
           3: hueco_I, 4: partial(letra_Q, izq_arriba=0.55, izq_abajo=0.55, gavilan=0.42)}
    letras, xs, total = palabra('RELIQ', H, kw, kern={'RE': 0.05, 'LI': 0.1, 'IQ': 0.1}, especiales=esp)
    cuerpo = T.unir([g.final() for g in letras])
    daga = daga_I(H, y_pomo=-1.42, y_guarda=-0.7, y_punta=2.15, guarda=0.26).mover(xs[3] + A * H / 2, 0)
    # la daga pasa por encima de lo que la toque con un hueco limpio
    return T.unir(T.recortar_con_hueco(cuerpo, daga, 1.0), daga)


# ================================================================ 23 · espalda: la palabra es la guarda

CORTE = 1.35     # mm: cortes y huecos internos en la espalda de sudadera (felpa pide >= 1.2; margen)


def raja(c, ancho_c, ancho_e=0.6):
    """Raja grabada (para restar) por la polilínea c: `ancho_c` mm al centro, se afila a `ancho_e` mm."""
    return T.Trazo(T.remuestrear(np.asarray(c, float)), ancho_c, P(0.5, 0.0, 0.0, 1.2, 1.2), minimo=ancho_e)


def hoja_daga(y0, y1, ancho, recazo=24.0, punta=0.3):
    """Hoja de daga vertical en x = 0 de y0 (guarda) a y1 (punta): recazo angosto con hombros en
    punta, filos que corren casi paralelos y se cierran en ojiva, bisel grabado junto a cada filo y
    canal central que se afila. Devuelve (forma, contorno_derecho(y) para recortar ornamento)."""
    L = y1 - y0
    ys = np.linspace(y0, y1, 900)
    u = (ys - y0) / L
    w = np.full_like(ys, ancho / 2)
    # recazo: más angosto, con un hombro que sale en punta hacia afuera
    r = recazo / L
    w = np.where(u < r, ancho / 2 * (0.62 + 0.1 * (u / r) ** 3), w)
    hombro = np.exp(-((u - r) / 0.012) ** 2) * ancho * 0.16
    w = w + np.where(u >= r * 0.9, hombro, 0)
    # cuerpo que se angosta un poco y ojiva al final
    k = 1 - punta
    w = np.where(u > r, w * (1 - 0.1 * np.clip((u - r) / (k - r), 0, 1)), w)
    t = np.clip((u - k) / punta, 0, 1)
    w = w * np.where(u > k, np.clip(1 - t ** 2.0, 0, 1), 1.0)      # ojiva que acaba en punta
    der = np.stack([w, ys], 1)
    izq = np.stack([-w[::-1], ys[::-1]], 1)
    forma = T.Forma.de_poligonos([np.vstack([der, izq])])
    cortes = []
    # bisel: línea grabada a ~28 % del medio ancho de cada filo, que converge a la punta
    m = (u > r + 0.03) & (u < 0.92)
    xb = w[m] * 0.66
    for sg in (1, -1):
        cortes.append(raja(np.stack([sg * xb, ys[m]], 1), CORTE + 0.15, CORTE))
    # canal central que se afila
    m2 = (u > r + 0.05) & (u < k + 0.05)
    cortes.append(T.Trazo(T.remuestrear(np.stack([np.zeros(m2.sum()), ys[m2]], 1)), 3.0,
                          P(0.2, 0.6, 0.0, 1.0, 1.3), minimo=CORTE))
    return forma - T.unir(cortes), (ys, w)


class Jardin:
    """Hace crecer ramas sin choques: una rama nueva solo puede tocar a su padre; si choca con otra
    cosa (a menos de `hueco` mm) o entra en la zona prohibida, se prueba más corta y, si no cabe, se
    descarta. Así el núcleo se llena denso sin enredos ni tangentes."""

    def __init__(self, hueco=1.4, prohibido=None):
        self.hueco = hueco
        self.items = []
        self.prohibido = prohibido

    def poner(self, t):
        self.items.append((t, t.forma().a_shapely()))
        return len(self.items) - 1

    def cabe(self, gm, padre):
        b = gm.buffer(self.hueco)
        if self.prohibido is not None and b.intersects(self.prohibido):
            return False
        for i, (_, o) in enumerate(self.items):
            if i != padre and b.intersects(o) and b.intersection(o).area > 0.05:
                return False
        return True

    def brotar(self, padre, u, lado, largo, factores=(1.0, 0.8, 0.62, 0.48), **kw):
        tp, gp = self.items[padre]
        for f in factores:
            t = T.brotar(tp, u, lado, largo * f, **kw)
            if self.cabe(t.forma().a_shapely().difference(gp.buffer(0.3)), padre):
                return self.poner(t)
        return None

    def forma(self):
        return T.unir([t for t, _ in self.items])


def _atraviesa(g, c, radio):
    """True si la forma g pasa de lado a lado por el cruce c (no termina adentro)."""
    zona = c.buffer(radio)
    resto = g.intersection(zona).difference(c.buffer(0.6))
    partes = [p for p in getattr(resto, 'geoms', [resto]) if p.area > 1.0]
    return len(partes) >= 2


def tejer(formas, hueco=1.2, radio=9.0, paridad=0):
    """Entreteje formas que se cruzan: en cada cruce una pasa por encima (la de abajo se corta con un
    hueco de `hueco` mm solo en ese cruce) y en el siguiente al revés, como un enrejado. Si una de las
    dos termina dentro de la otra (una punta), esa va abajo y se esconde: nunca queda una raya suelta."""
    g = [f.a_shapely() for f in formas]
    out = list(g)
    n = len(g)
    for i in range(n):
        for j in range(i + 1, n):
            inter = g[i].intersection(g[j])
            if inter.is_empty or inter.area < 0.8:
                continue
            partes = sorted(getattr(inter, 'geoms', [inter]), key=lambda p: (p.centroid.y, p.centroid.x))
            for k, c in enumerate(partes):
                if c.area < 0.8:
                    continue
                ai, aj = _atraviesa(g[i], c, radio), _atraviesa(g[j], c, radio)
                if ai and aj:
                    arriba_, abajo_ = (i, j) if (i + j + k + paridad) % 2 == 0 else (j, i)
                elif ai:
                    arriba_, abajo_ = i, j
                elif aj:
                    arriba_, abajo_ = j, i
                else:
                    continue
                zona = c.buffer(radio * 1.6)
                out[abajo_] = out[abajo_].difference(g[arriba_].buffer(hueco).intersection(zona))
    return T.Forma.de_shapely(shapely.union_all(out))


def costillas(yg, e=1.0, hueco_hoja=17.0, grandes=None):
    """Mitad derecha del núcleo, que nace DETRÁS de la hoja (x = 0): un enrejado de navajas.
    Costillas (suben en curva hacia afuera): tres barridos enormes (14, 13, 11 mm) a alturas
    disparejas y tres medias entre ellos; cada barrido echa plumas (espinas medias) y cada pluma una
    aguja fina. Contra-barridos (bajan en curva) que se TEJEN con las costillas: en cada cruce una pasa
    por encima con hueco y en el siguiente al revés. Denso junto a la hoja, abierto hacia afuera.
    Devuelve la forma de la mitad derecha."""
    J = Jardin(CORTE + 0.2)
    #        y,   rumbo, largo, giro, ancho, tension
    grandes = grandes or [(-30, -36, 152, -60, 14.0, 0.85),
                          (12, 2, 150, -82, 13.0, 0.9),
                          (66, 40, 122, -96, 11.0, 0.9)]
    medias_c = [(-8, -14, 92, -54, 6.0, 0.9),
                (38, 22, 86, -70, 6.5, 0.9),
                (92, 62, 64, -70, 5.5, 0.9)]
    ids = []
    for y, r, L, gi, w, te in grandes + medias_c:
        t = T.garra((0, yg + y), r, L * e, gi, w, tension=te, contra=-6, vientre=0.3, raiz=0.75, p=1.1, q=1.85,
                    sesgo=0.3)
        ids.append(J.poner(t))
    # contra-barridos: salen de detrás de la hoja hacia afuera y abajo, y se doblan hacia abajo. Se
    # plantan antes que las plumas para que ninguna pluma nazca encima de un cruce.
    ids_c = []
    for y, r, L, gi, w in ((-40, 8, 118, 70, 5.0), (-2, 26, 110, 66, 5.5), (30, 40, 100, 62, 5.0),
                           (58, 52, 86, 58, 4.5)):
        t = T.garra((0, yg + y), r, L * e, gi, w, tension=0.8, contra=4, vientre=0.3, raiz=0.75, p=1.1, q=1.8,
                    sesgo=0.25)
        ids_c.append(J.poner(t))
    J.prohibido = shapely.box(-1, yg - 400, hueco_hoja, yg + 400)
    cortes = {}
    for i in ids[:3]:
        t = J.items[i][0]
        cortes[i] = T.linea_interior(t, 0.2, 0.58, desplaz=0.32 * lado_convexo(t, 0.2, 0.9), ancho=1.7,
                                     minimo=CORTE)
    hijos = {i: [] for i in ids + ids_c}

    def aguja_fina(i, u, lado, largo, angulo=30, giro=-20, ancho=1.5):
        return J.brotar(i, u, lado, largo, giro=giro, angulo=angulo, ancho=ancho, tension=0.8, suelta=0.3,
                        q=1.6)

    for k, i in enumerate(ids):
        t = J.items[i][0]
        lc = lado_convexo(t, 0.2, 0.95)
        grande = k < 3
        us = ((0.3, 0.6), (0.52, 0.55)) if grande else ((0.34, 0.55),)
        for u, f in us:
            ancho = max(0.42 * t.ancho_en(u), 3.2) if grande else 2.2
            r = J.brotar(i, u, lc, f * t.L * (1 - u), giro=-30, angulo=22, ancho=ancho, tension=0.7, suelta=0.3,
                         q=1.8)
            if r is None:
                continue
            hijos[i].append(r)
            tp = J.items[r][0]
            if tp.L >= 12:
                for uu, lado_, ff in ((0.35, 1, 0.5), (0.6, -1, 0.32)):
                    r2 = aguja_fina(r, uu, lado_ * lado_convexo(tp, 0.2, 0.95), ff * tp.L)
                    if r2 is not None:
                        hijos[i].append(r2)
        if grande:
            # agujas finas del lado de adentro (cortas) y una afuera cerca de la punta
            for u, lado_, ff in ((0.24, -1, 0.11), (0.42, -1, 0.09), (0.74, 1, 0.12)):
                r = aguja_fina(i, u, lado_ * lc, ff * t.L, angulo=34, giro=-12)
                if r is not None:
                    hijos[i].append(r)
    for i in ids_c:
        t = J.items[i][0]
        lc = lado_convexo(t, 0.2, 0.95)
        for u, lado_, ff, an in ((0.5, 1, 0.3, 26), (0.3, -1, 0.14, 32), (0.72, -1, 0.12, 30)):
            r = aguja_fina(i, u, lado_ * lc, ff * t.L, angulo=an, giro=-14, ancho=1.4)
            if r is not None:
                hijos[i].append(r)
    costilla = [T.unir([J.items[i][0]] + [J.items[h][0] for h in hijos[i]]) for i in ids]
    costilla = [c - cortes[i] if i in cortes else c for c, i in zip(costilla, ids)]
    contra_ = [T.unir([J.items[i][0]] + [J.items[h][0] for h in hijos[i]]) for i in ids_c]
    return tejer(costilla + contra_, hueco=CORTE)


def sin_islas(forma, area_min=3.0):
    """Quita los pedacitos sueltos (área < area_min mm²) que deja un recorte."""
    g = forma.a_shapely()
    partes = [p for p in getattr(g, 'geoms', [g]) if p.area >= area_min]
    return T.Forma.de_shapely(shapely.union_all(partes)) if partes else T.Forma()



def macizo(forma):
    """La forma con sus contraformas rellenas (para que lo que va detrás no asome por ellas)."""
    g = forma.a_shapely()
    return T.Forma.de_shapely(shapely.union_all([Polygon(p.exterior) for p in getattr(g, 'geoms', [g])]))


def gavilan(x0, y, H, lado, largo, grueso, giro=26.0):
    """Gavilán de la guarda que sale de la orilla de afuera de la R o de la Q (x0) hacia `lado`: barra
    que se afila y se dobla hacia abajo, con una barba que sube del lado convexo y otra corta abajo."""
    rumbo = 0.0 if lado > 0 else 180.0
    t = T.garra((x0 - lado * 2.0, y), rumbo, largo, lado * giro, grueso, tension=1.5, vientre=0.04, raiz=1.0,
                p=1.0, q=1.25)
    lc = lado_convexo(t, 0.3, 0.95)
    hijos = [T.brotar(t, 0.42, lc, 0.34 * largo, giro=-10, angulo=30, ancho=0.42 * t.ancho_en(0.42), tension=0.9,
                      suelta=0.3, q=1.3),
             T.brotar(t, 0.6, -lc, 0.18 * largo, giro=-6, angulo=26, ancho=0.34 * t.ancho_en(0.6), tension=0.9,
                      suelta=0.3, q=1.3)]
    return T.filete(t.forma(), hijos, r=0.5)


def pieza_23(H=56.0):
    """Espalda de sudadera (~29 × 40 cm). La palabra entera es la guarda de una daga grande: los
    gavilanes salen de la R y de la Q; el puño y el pomo de estrella quedan arriba de la palabra y la
    hoja empieza abajo de ella (ninguna letra se parte). Detrás de la hoja nace un costillar de navajas
    tejidas (núcleo de espinas), denso junto a la hoja y abierto hacia afuera. Cortes de 1.35 mm o más
    (la felpa tapa los más finos)."""
    from functools import partial
    y_cap = 112.0
    y_base = y_cap + H
    kw = dict(xc=0.0, R=1.45 * H, arriba=(1.0 * H, 0.45 * H), abajo=(0.5 * H, 0.42 * H), abre=(8.0, 52.0))
    esp = {2: partial(letra_L, cruz=False, arriba=0, abajo=0), 4: partial(letra_Q, cola=1.1)}
    Glifo.hueco_cruce = CORTE + 0.1
    try:
        letras, xs, total = palabra('RELIQ', H, kw, kern={'RE': 0.05, 'LI': 0.06}, especiales=esp)
        palabra_ = T.unir([g.final() for g in letras])
    finally:
        Glifo.hueco_cruce = 0.9
    # gavilanes: a media altura de las letras, de la orilla de afuera de la R y de la Q
    x_izq = xs[0]
    x_der = xs[-1] + letras[-1].ancho * H
    gav = T.unir(gavilan(x_izq, 0.5 * H, H, -1, 66.0, 0.25 * H), gavilan(x_der, 0.5 * H, H, 1, 66.0, 0.25 * H))
    palabra_ = T.unir(palabra_, gav).mover(0, y_cap)
    # puño y pomo arriba de la palabra
    y_pomo = 36.0
    y_fin_puno = y_cap - 13.0
    yy = np.linspace(y_pomo, y_fin_puno, 300)
    puno = _trazo_tabla(np.stack([np.zeros_like(yy), yy], 1), np.interp(yy, [y_pomo, y_pomo + 14, y_fin_puno],
                                                                     [8.5, 9.5, 11.0]))
    anillos = T.unir([raja(np.array([[-8, y - 1.2], [8, y + 1.2]]), CORTE + 0.1, CORTE + 0.1)
                      for y in np.linspace(y_pomo + 18, y_fin_puno - 10, 3)])
    virola = poligono([(-10.5, y_fin_puno - 6.0), (10.5, y_fin_puno - 6.0), (7.5, y_fin_puno), (-7.5, y_fin_puno)])
    pomo = estrella((0.0, y_pomo), 34.0, 7.0, 22.0, 8.5, diag=7.5)
    arriba_ = T.unir(puno.forma() - anillos, virola, pomo)
    # hoja: empieza bajo la línea base con recazo y hombros, canal y biseles calados
    y_hoja = y_base + 4.0
    hoja, _ = hoja_daga(y_hoja, 398.0, 30.0, recazo=20.0)
    daga = T.unir(arriba_, hoja)
    # núcleo de espinas detrás de la hoja (simétrico), recortado alrededor de la daga y de la palabra
    # el barrido de arriba sale casi horizontal y pasa bajo el gavilán (no sube a las letras)
    nuc = costillas(y_base + 84.0, e=0.9, grandes=[(-30, -4, 112, -40, 14.0, 0.85), (12, 2, 150, -82, 13.0, 0.9),
                                                   (66, 40, 122, -96, 11.0, 0.9)]).simetrico(0.0)
    nuc = T.recortar_con_hueco(nuc, daga, CORTE + 0.3)
    # alrededor de la palabra el núcleo deja aire (4 mm): las letras se leen limpias
    lleno = macizo(palabra_)
    nuc = T.recortar_con_hueco(nuc, lleno, 4.0)
    todo = T.unir(sin_islas(nuc), daga)
    todo = T.recortar_con_hueco(todo, lleno, 1.6)
    return T.unir(sin_islas(todo), palabra_)


# ================================================================ 24 · monograma R

def corona(c, r, n=8, span=66.0, ancho=2.8, desfase=-90.0, hueco=0.9, espinas_=((0.38, 0.3), (0.7, 0.22))):
    """Corona de espinas: `n` navajas en media luna que siguen el círculo (centro c, radio r mm), cada
    una pasa por ENCIMA de la siguiente con un hueco limpio (como las plumas del ala). Cada navaja
    echa espinas hacia AFUERA (u, largo como fracción de la navaja) que apuntan hacia su punta, y
    las navajas alternan un poco el radio para que la corona se vea tejida."""
    c = np.asarray(c, float)
    hojas = []
    for i in range(n):
        th = desfase + i * 360.0 / n
        ri = r + (0.9 if i % 2 else -0.9)
        p0 = c + ri * np.array([math.cos(math.radians(th)), math.sin(math.radians(th))])
        L = ri * math.radians(span)
        t = T.garra(p0, th + 90.0, L, span, ancho, tension=0.0, vientre=0.4, raiz=0.0, p=1.2, q=1.45)
        # recorriendo en el sentido del reloj, afuera del círculo queda a la izquierda (lado +1)
        hijos = [T.brotar(t, u, 1, f * L, giro=-6, angulo=34, ancho=0.62 * t.ancho_en(u), tension=0.9,
                          suelta=0.25, q=1.25) for u, f in espinas_]
        hojas.append(T.filete(t.forma(), hijos, r=0.3))
    out = hojas[-1]
    for f in reversed(hojas[:-1]):
        out = T.unir(T.recortar_con_hueco(out, f, hueco), f)
    # la primera tapa a la última (cierra el círculo)
    return T.unir(T.recortar_con_hueco(out - hojas[0], hojas[0], hueco), hojas[0])


def pieza_24(H=40.0):
    """Sigilo de la R (~10 cm, pecho o manga). La R ES una daga: el asta es el puño y sigue abajo en
    hoja hasta la punta; la barra de arriba sale a la izquierda como gavilán (la guarda, con el cuenco
    del otro lado); sobre el asta, el pomo es una estrella de cuatro puntas. Detrás, una corona de
    espinas que la daga, la estrella y las púas atraviesan (pasan por encima con un hueco limpio)."""
    env = Envolvente(H, xc=0.25 * H, R=0.8 * H, arriba=(0.7 * H, 0.45 * H), abajo=(0.75 * H, 0.55 * H),
                     abre=(10.0, 40.0))
    g = Glifo(0.0, H, env, 0.6)
    yc = -0.62                                    # centro de la estrella (fracción de H)
    # asta = puño: del pomo a la línea base; abajo sigue la hoja
    g.pol([(A * 0.2, yc), (A * 0.8, yc), (A, 0.0), (A, 1), (0, 1), (0, 0.0)])
    g.cuenco([(A / 2, 0), (0.39, 0), (0.575, 0.15), (0.575, 0.305), (0.345, 0.525), (A / 2, 0.525)],
             [B, D, A, D, B, A / 2])
    pie = (0.55, 1.0)
    g.barra((0.29, 0.40), pie, A, corte_a=((0, 0.44), (0, -1)))
    ang = math.degrees(math.atan2(pie[1] - 0.40, pie[0] - 0.29))
    g.pua(pie, ang, A, None, largo=0.95, fin=74, tension=1.0, lado=0)
    g.pua((0.43, 0.035), -90, 0.085, None, largo=0.62, fin=-58, lado=0, hombro=0.0, meter=1.2, tension=1.3)
    # gavilán: la barra de arriba cruza el asta y sale a la izquierda; remata en garra que baja
    g.rect(-0.24, 0, A / 2, B)
    g.pua((-0.24, B / 2), 180, B, None, largo=0.5, fin=132, tension=1.2, lado=0, q=1.2)
    # hoja: el asta sigue bajo la base, derecha y luego en ojiva hasta la punta
    w = A * H
    y0, yt = H - 0.5, 2.05 * H
    ys = np.linspace(y0, yt, 500)
    k0 = 1.25 * H
    u = np.clip((ys - k0) / (yt - k0), 0, 1)
    mw = w / 2 * (1 - u ** 1.9)
    cx = A / 2 * H
    hoja = poligono(np.vstack([np.stack([cx + mw, ys], 1), np.stack([cx - mw[::-1], ys[::-1]], 1)]))
    canal = T.Trazo(T.remuestrear(np.array([[cx, H + 0.16 * H], [cx, H + 0.72 * H]])), 0.3 * w,
                    P(0.25, 0.0, 0.0, 1.0, 1.4), minimo=T.HUECO_MIN + 0.15, tapa='redonda')
    estrella_ = estrella((cx, yc * H), 0.55 * H, 0.1 * H, 0.27 * H, 0.12 * H, diag=0.12 * H)
    frente = T.unir(g.final(), hoja - canal.forma(), estrella_)
    anillo = corona((0.25 * H, 0.5 * H), 0.9 * H, ancho=0.085 * H)
    return T.unir(T.recortar_con_hueco(anillo, macizo(frente), 1.1), frente)


def hoja():
    """Hoja de contacto: las piezas a la MISMA escala (tamaño real relativo), tinta hueso sobre tela
    casi negra, regla de 10 cm y el nombre de cada pieza. Lee los PNG ya exportados."""
    from PIL import Image, ImageDraw, ImageFont
    px_cm = 13.0
    tela, hueso, gris = (0x15, 0x15, 0x15), (0xe8, 0xdf, 0xcc), (0x8a, 0x84, 0x78)
    fuente = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
    f_nom, f_med, f_tit = (ImageFont.truetype(fuente, n) for n in (17, 13, 22))
    piezas = []
    for n in sorted(PIEZAS):
        nombre, titulo, _ = PIEZAS[n]
        im = Image.open(os.path.join(AQUI, 'png', nombre + '-hueso.png'))
        dpi = im.info.get('dpi', (300, 300))[0]
        a = im.getchannel('A')
        w_cm, h_cm = a.size[0] / dpi * 2.54, a.size[1] / dpi * 2.54
        a = a.resize((max(1, round(w_cm * px_cm)), max(1, round(h_cm * px_cm))), Image.LANCZOS)
        piezas.append((nombre, titulo.split(':')[0].split(' (')[0], a, w_cm, h_cm))
    sep, margen, pie = 60, 60, 70

    def rotulo(titulo, w_cm, h_cm):
        return '%s · %.1f × %.1f cm' % (titulo, w_cm, h_cm)
    lugar = [max(a.size[0], f_nom.getlength(n), f_med.getlength(rotulo(t, w, h))) for n, t, a, w, h in piezas]
    ancho = round(margen * 2 + sum(lugar) + sep * (len(piezas) - 1))
    alto_max = max(p[2].size[1] for p in piezas)
    alto = margen + 50 + alto_max + pie + 60
    rng = np.random.default_rng(1)
    base = np.full((alto, ancho, 3), tela, np.float32) + rng.normal(0, 2.2, (alto, ancho, 1)).clip(-6, 6)
    lienzo = Image.fromarray(base.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(lienzo)
    d.text((margen, margen - 20), 'RELIQ · LETRAS METAL  ·  todas las piezas a la misma escala (tamaño real relativo)',
           font=f_tit, fill=hueso)
    x, y_base = margen, margen + 50 + alto_max
    color = Image.new('RGB', (1, 1), hueso)
    for (nombre, titulo, a, w_cm, h_cm), w_lugar in zip(piezas, lugar):
        lienzo.paste(color.resize(a.size), (round(x + (w_lugar - a.size[0]) / 2), y_base - a.size[1]), a)
        d.text((x, y_base + 14), nombre, font=f_nom, fill=hueso)
        d.text((x, y_base + 38), rotulo(titulo, w_cm, h_cm), font=f_med, fill=gris)
        x += w_lugar + sep
    rx, ry, L = margen, alto - 40, round(10 * px_cm)
    d.line([(rx, ry), (rx + L, ry)], fill=hueso, width=2)
    for k in range(11):
        h = 10 if k in (0, 5, 10) else 5
        xx = rx + round(k * px_cm)
        d.line([(xx, ry - h), (xx, ry)], fill=hueso, width=2 if h == 10 else 1)
    d.text((rx + L + 12, ry - 14), '10 cm', font=f_med, fill=hueso)
    ruta = os.path.join(AQUI, 'vistas', 'hoja-letras.png')
    lienzo.save(ruta, optimize=True)
    print(ruta, lienzo.size)
    return ruta


PIEZAS = {
    21: ('21-reliq-metal', 'RELIQ metal con alas', pieza_21),
    22: ('22-reliq-daga', 'RELIQ: la I es una daga', pieza_22),
    23: ('23-espalda-daga', 'RELIQ sobre la guarda de una daga con núcleo de espinas (espalda)', pieza_23),
    24: ('24-monograma-r', 'Monograma R: la R con púas, el asta es una daga', pieza_24),
}


if __name__ == '__main__':
    nums = [int(a) for a in sys.argv[1:] if a.isdigit()]
    if not nums and len(sys.argv) == 1:
        nums = sorted(PIEZAS)
    if nums and '--rapido' in sys.argv:
        for n in nums:
            nombre, titulo, fn = PIEZAS[n]
            ruta = sys.argv[-1] if sys.argv[-1].endswith('.png') else '/tmp/%s.png' % nombre
            print(nombre, rapido(fn(), ruta, alto=900))
    if '--hoja' in sys.argv and not nums:
        hoja()
    if nums and '--rapido' not in sys.argv:
        for n in nums:
            nombre, titulo, fn = PIEZAS[n]
            r = T.exportar(fn(), AQUI, nombre, titulo=titulo,
                           nota='RELIQ · letras metal · una tinta · tamaño real',
                           carpeta_revision=os.environ.get('REVISION'))
            print(nombre, '%.1f × %.1f cm' % (r['ancho_cm'], r['alto_cm']), r['px'], 'nodos', r['nodos'],
                  'revisión', r['revision']['conteo'])
            for p in r['revision']['problemas']:
                if p[0] not in ('punta_larga', 'rincon_largo'):
                    print('   ', p)
        if len(sys.argv) == 1:
            hoja()
