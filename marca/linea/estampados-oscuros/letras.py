"""Familia LETRAS METAL (piezas 21-23), una tinta, vector exacto.

21 fxcking-star-metal   «FXCKING STAR» metal: astas de navaja, púas en abanico radial arriba y abajo
                        y un ala (abanico de 4 navajas) que nace de la F y de la R (~29 × 8 cm, pecho)
22 star-metal           «STAR» donde la T ES la estrella de cuatro puntas (~22 × 12.5 cm): la versión
                        limpia para anuncios y pecho chico
23 espalda-daga         espalda de sudadera (~29 × 42 cm): la palabra arriba, una daga cuyo mango pasa
                        entre la N y la G, y un costillar de navajas tejidas que nace detrás de la hoja
                        (cortes de 1.35 mm o más: la felpa los tapa si son más finos)

(La antigua 24 «arco gótico» se descartó en la revisión de dirección de arte.)

Las letras se dibujan a mano con el motor `herramientas/graficos/trazos.py`. Tres pesos con
contraste fuerte (asta 0.18·H, medio 0.105·H, pelo 0.06·H: 3 a 1); cada asta es una cuchilla con
cintura que se alarga en púa o remata en rombo; las curvas (C, G, S, R) son trazos de pluma cuyo
ancho depende de la dirección. Las púas las PIDE cada letra y una `Silueta` las reparte en abanico
radial (arriba y abajo, de 10° en el centro a 55° en los extremos, largos alternados); si una púa
tendría que doblarse demasiado para seguir el abanico, la letra remata en púa corta. Ninguna letra
sale de una fuente.

Ejecutar:
  python3 letras.py                  todas las piezas (svg/, png/, vistas/, revisión y hoja-letras)
  python3 letras.py 21 23            solo esas piezas
  python3 letras.py 21 --rapido x.png  vista chica para iterar (no escribe archivos finales)
  python3 letras.py --hoja           solo la hoja de contacto (con los PNG ya hechos)
  REVISION=carpeta python3 letras.py 22  además guarda la imagen de la revisión de impresión
"""
import contextlib
import math
import os
import sys

import numpy as np
import shapely

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil

# pesos (fracción de H)
ASTA, MEDIO, PELO = 0.18, 0.105, 0.06
PLUMA_ANG = -8.0          # pluma casi horizontal: lo vertical sale grueso y lo horizontal fino
CRUCE = 0.9               # mm: hueco donde un trazo pasa sobre otro (playera)


def _norm(a):
    return (a + 180.0) % 360.0 - 180.0


# ================================================================ trazos básicos

def _trazo_tabla(c, anchos, tapa='plana', sesgo=0.0):
    """Trazo por la polilínea c con un ancho por muestra (mm)."""
    c = np.asarray(c, float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))])
    L = max(s[-1], 1e-9)
    w = np.asarray(anchos, float)
    wm = max(float(w.max()), 1e-6)
    f = lambda u: np.interp(np.asarray(u, float) * L, s, w / wm)
    return T.Trazo(c, wm, f, sesgo=sesgo, tapa=tapa)


def aguja(origen, rumbo, ancho, largo, giro=0.0, tension=0.9, q=1.8, meter=0.5, contra=0.0, recta=False,
          hombro=None):
    """Púa que continúa un trazo: arranca `meter` mm adentro con el ancho pleno y se afila como
    navaja. Con `hombro` (fracción, p. ej. 0.4) el afilado tiene dos tiempos: primero baja rápido
    hasta hombro·ancho en los primeros mm y luego sigue como aguja larga y delgada (no zanahoria).
    recta=True: flancos rectos (remate en rombo)."""
    o = np.asarray(origen, float)
    th = math.radians(rumbo)
    d = np.array([math.cos(th), math.sin(th)])
    c0 = T.remuestrear(np.array([o - d * meter, o]))
    c1 = T.clotoide(o, rumbo, largo, giro, tension, contra)
    c = np.vstack([c0, c1[1:]])
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))]) - meter
    x = np.clip((largo - s) / max(largo, 1e-9), 0, 1)
    if recta:
        w = ancho * x
    elif hombro:
        a = min(0.32 * largo, 1.6 * ancho)
        r = np.clip(1 - s / a, 0, 1)
        rapido_ = T._h(r, 1.6)
        w = ancho * (hombro * T._h(x, 1.35) + (1 - hombro) * rapido_)
    else:
        w = ancho * T._h(x, q)
    return _trazo_tabla(c, w)


def cuerpo_recto(a, b, ancho, cintura=0.08):
    a, b = np.asarray(a, float), np.asarray(b, float)
    c = T.remuestrear(np.array([a, b]))
    u = np.linspace(0, 1, len(c))
    w = ancho * (1 - cintura * np.sin(np.pi * u) ** 2)
    return _trazo_tabla(c, w)


def ancho_pluma(d, W, g, a=PLUMA_ANG):
    r = np.radians(np.asarray(d, float) - a)
    return np.abs(np.sin(r)) * W + np.abs(np.cos(r)) * g


def cuerpo_curvo(puntos, W, g, a=PLUMA_ANG, alfa=0.5):
    """Trazo suave que pasa por `puntos` con el ancho de una pluma ancha (W largo, g grosor)."""
    c = T.catmull_rom(puntos, alfa=alfa)
    t = T.tangentes(c)
    d = np.degrees(np.arctan2(t[:, 1], t[:, 0]))
    w = ancho_pluma(d, W, g, a)
    # suaviza el ancho (sin saltos en las esquinas cerradas)
    k = 9
    w = np.convolve(np.pad(w, k, mode='edge'), np.ones(2 * k + 1) / (2 * k + 1), mode='same')[k:-k]
    return _trazo_tabla(c, w), c, w


# ================================================================ silueta: púas en abanico radial

class Silueta:
    """Reparte las púas que piden las letras en un abanico radial simétrico.

    arriba / abajo: (largo en el centro, largo en los extremos) en mm a H = 39 (se escalan).
    abre: (ángulo con la vertical en el centro, en los extremos). alterna: factor de las púas
    cortas (largo, corto, largo…). doblez_max: si la púa tendría que doblarse más que esto para
    seguir el abanico, no se da (la letra remata en púa corta). sep: separación mínima (grados)
    entre púas vecinas del mismo lado."""

    def __init__(self, H, semiancho, arriba=(17.0, 46.0), abajo=(18.0, 50.0), abre=(8.0, 58.0),
                 alterna=0.55, doblez_max=60.0, sep=12.0, exp=1.3, eje_libre=0.0, barbas=True):
        self.H, self.R = H, semiancho
        self.arr, self.aba, self.abre = arriba, abajo, abre
        self.alterna, self.doblez_max, self.sep, self.exp = alterna, doblez_max, sep, exp
        self.eje_libre = eje_libre
        self.barbas = barbas
        self.esc = H / 39.0

    def _phi(self, x):
        t = min(1.0, abs(x) / self.R)
        return self.abre[0] + (self.abre[1] - self.abre[0]) * t ** self.exp

    def objetivo(self, tipo, x, phi=None):
        phi = self._phi(x) if phi is None else phi
        s = 1 if x >= 0 else -1
        return (-90.0 + s * phi) if tipo == 'arriba' else (90.0 - s * phi)

    def resolver(self, pedidos):
        """pedidos: lista de dicts (p, rumbo, tipo, peso). Devuelve por pedido None o
        dict(largo, giro, barba)."""
        out = [None] * len(pedidos)
        for tipo in ('arriba', 'abajo'):
            L0, L1 = self.arr if tipo == 'arriba' else self.aba
            idx = []
            for i, pd in enumerate(pedidos):
                libre = self.eje_libre[tipo == 'abajo'] if isinstance(self.eje_libre, tuple) else self.eje_libre
                if pd['tipo'] != tipo or pd['peso'] <= 0 or abs(pd['p'][0]) < libre:
                    continue
                if abs(_norm(self.objetivo(tipo, pd['p'][0]) - pd['rumbo'])) > self.doblez_max:
                    continue
                idx.append(i)
            for lado in (-1, 1):
                ids = sorted([i for i in idx if (pedidos[i]['p'][0] >= 0) == (lado > 0)],
                             key=lambda i: abs(pedidos[i]['p'][0]))
                phis = []
                for i in ids:
                    ph = self._phi(pedidos[i]['p'][0])
                    if phis:
                        ph = max(ph, phis[-1] + self.sep)
                    phis.append(ph)
                n = len(ids)
                for k, (i, ph) in enumerate(zip(ids, phis)):
                    pd = pedidos[i]
                    x = pd['p'][0]
                    fin = self.objetivo(tipo, x, ph)
                    if abs(_norm(fin - pd['rumbo'])) > self.doblez_max + 12:
                        continue
                    t = min(1.0, abs(x) / self.R)
                    largo_ = (L0 + (L1 - L0) * t ** 1.4) * self.esc * pd['peso']
                    corto = (n - 1 - k) % 2 == 1          # el de afuera es largo
                    if corto:
                        largo_ *= self.alterna
                    out[i] = dict(largo=largo_, giro=_norm(fin - pd['rumbo']),
                                  barba=self.barbas and (not corto) and largo_ > 17 * self.esc)
        return out


# ================================================================ letras

class Letra:
    """Una letra en x0 (orilla izquierda). Coordenadas normalizadas: x en H desde x0, y en H desde la
    línea de mayúsculas (0) a la línea base (1), hacia abajo.

    Cada extremo de un trazo lleva un remate: 'plano' (escondido en otro trazo), 'rombo' (punta
    corta de flancos rectos), 'pua' (púa corta de navaja) o ('auto', tipo, peso, respaldo): pide
    una púa larga a la silueta; si no se la da, usa el respaldo ('rombo' o 'pua')."""

    def __init__(self, x0, H, plan):
        self.x0, self.H, self.plan = x0, H, plan
        self.formas = []          # tinta
        self.encima = []          # trazos que pasan por encima de lo anterior con hueco
        self.rajas = []
        self.puas = []            # (trazo de la púa, largo, barba)

    def Q(self, x, y):
        return np.array([self.x0 + x * self.H, y * self.H])

    # ---- remates
    def _remate(self, punto, rumbo, ancho, spec):
        if spec is None or spec == 'plano':
            return None
        if spec[0] == 'auto' and spec[3] is None:
            r = self.plan.pedir(punto, rumbo, spec[1], spec[2])
            if r is None:
                return None
            t = aguja(punto, rumbo, ancho, r['largo'], r['giro'], tension=0.85, meter=0.4)
            self.puas.append((t, r['largo'], r['barba'], ancho))
            return t
        if spec == 'rombo':
            return aguja(punto, rumbo, ancho, max(0.16 * self.H, 1.0 * ancho), q=1.7, meter=0.4)
        if spec == 'pua':
            return aguja(punto, rumbo, ancho, max(0.13 * self.H, 1.1 * ancho), q=1.7, meter=0.4)
        if isinstance(spec, tuple) and spec[0] == 'pua':        # ('pua', largo_H, giro)
            return aguja(punto, rumbo, ancho, spec[1] * self.H, spec[2] if len(spec) > 2 else 0.0,
                         q=1.6, meter=0.4)
        _, tipo, peso, resp = spec
        r = self.plan.pedir(punto, rumbo, tipo, peso)
        if r is None:
            return self._remate(punto, rumbo, ancho, resp)
        t = aguja(punto, rumbo, ancho, r['largo'], r['giro'], tension=0.85, meter=0.4,
                  hombro=min(0.6, 3.0 / max(ancho, 1e-6)))
        self.puas.append((t, r['largo'], r['barba'], ancho))
        return t

    # ---- trazos
    def asta(self, a, b, ancho, ra='plano', rb='plano', cintura=0.08, raja=None, capa=None):
        """Cuchilla recta de a a b (puntos normalizados) con remates en los extremos."""
        A, B = self.Q(*a), self.Q(*b)
        w = ancho * self.H
        t = cuerpo_recto(A, B, w, cintura)
        rumbo = T.angulo_de(B - A)
        piezas = [t, self._remate(A, rumbo + 180, w, ra), self._remate(B, rumbo, w, rb)]
        f = T.unir([p for p in piezas if p is not None])
        (capa if capa is not None else self.formas).append(f)
        if raja:
            u0, u1 = raja
            c = t.tramo(u0, u1)
            self.rajas.append(T.Trazo(c, RAJA, P(0.5, 0.0, 0.0, 1.1, 1.1), minimo=RAJA_MIN))
        return t

    def curva(self, pts, W=ASTA, g=PELO, ra='plano', rb='plano', a=PLUMA_ANG, afila=(0.0, 0.0), capa=None):
        """Trazo de pluma suave por los puntos. afila = (fracción del largo al principio, al final) en
        la que el trazo se afila a cero siguiendo su curva (remate en gancho de navaja)."""
        t, c, w = cuerpo_curvo([self.Q(*p) for p in pts], W * self.H, g * self.H, a)
        if afila[0] or afila[1]:
            s = t.s / t.L
            k = np.ones_like(s)
            if afila[0]:
                k = np.minimum(k, T._h(np.clip(s / afila[0], 0, 1), 1.5))
            if afila[1]:
                k = np.minimum(k, T._h(np.clip((1 - s) / afila[1], 0, 1), 1.5))
            wt = np.interp(t.s, np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))]), w) * k
            t = _trazo_tabla(t.c, wt)
        r0 = T.angulo_de(c[0] - c[min(6, len(c) - 1)])
        r1 = T.angulo_de(c[-1] - c[max(-7, -len(c))])
        piezas = [t, self._remate(c[0], r0, w[0], ra), self._remate(c[-1], r1, w[-1], rb)]
        f = T.unir([p for p in piezas if p is not None])
        (capa if capa is not None else self.formas).append(f)
        return t

    def pelo(self, pts, ancho=PELO, ra='plano', rb='plano', curvo=True, capa=None):
        """Rasgo fino (casi parejo) por los puntos."""
        Ps = [self.Q(*p) for p in pts]
        c = T.catmull_rom(Ps) if curvo and len(Ps) > 2 else T.remuestrear(np.array(Ps))
        w = ancho * self.H
        u = np.linspace(0, 1, len(c))
        t = _trazo_tabla(c, w * (1 - 0.12 * np.sin(np.pi * u) ** 2))
        r0 = T.angulo_de(c[0] - c[min(6, len(c) - 1)])
        r1 = T.angulo_de(c[-1] - c[max(-7, -len(c))])
        piezas = [t, self._remate(c[0], r0, w, ra), self._remate(c[-1], r1, w, rb)]
        f = T.unir([p for p in piezas if p is not None])
        (capa if capa is not None else self.formas).append(f)
        return t

    def pico(self, p, rumbo, ancho, spec):
        """Púa suelta desde un punto de la letra (p. ej. el vértice de la A)."""
        if spec is None:
            return
        r = self._remate(self.Q(*p), rumbo, ancho * self.H, spec)
        if r is not None:
            self.formas.append(r)

    def final(self):
        f = T.unir(self.formas)
        for e in self.encima:
            f = T.cruzar(f, e, CRUCE)
        if self.rajas:
            f = f - T.unir(self.rajas)
        return f


RAJA = 0.95       # mm: ancho de las rajas en el centro (se afilan a RAJA_MIN en los extremos)
RAJA_MIN = T.HUECO_MIN


@contextlib.contextmanager
def cortes_de(raja, raja_min, cruce):
    """Cambia por un rato el ancho de rajas y cruces de las letras (la sudadera pide cortes más anchos)."""
    global RAJA, RAJA_MIN, CRUCE
    antes = RAJA, RAJA_MIN, CRUCE
    RAJA, RAJA_MIN, CRUCE = raja, raja_min, cruce
    try:
        yield
    finally:
        RAJA, RAJA_MIN, CRUCE = antes


def L_F(L):
    L.asta((0.1, 0.02), (0.1, 1.0), ASTA, ra=('pua', 0.2, -28), rb=('auto', 'abajo', 1.0, 'rombo'))
    L.pelo([(0.14, 0.06), (0.3, 0.02), (0.48, -0.03)], PELO, rb=('pua', 0.16, 40))
    L.pelo([(0.12, 0.47), (0.25, 0.46), (0.37, 0.43)], PELO, rb=('pua', 0.12, 40))
    return 0.47


def L_X(L):
    L.asta((0.55, 0.0), (0.06, 1.0), MEDIO * 0.85, ra=('auto', 'arriba', 0.75, 'pua'),
           rb=('auto', 'abajo', 0.85, 'pua'), cintura=0.0)
    L.asta((0.07, 0.0), (0.57, 1.0), ASTA, ra=('auto', 'arriba', 1.0, 'rombo'),
           rb=('auto', 'abajo', 0.9, 'rombo'), raja=(0.22, 0.78), capa=L.encima)
    return 0.62


def L_C(L):
    L.curva([(0.47, 0.2), (0.45, 0.06), (0.35, 0.0), (0.19, 0.01), (0.08, 0.16), (0.075, 0.5), (0.085, 0.84),
             (0.19, 0.995), (0.38, 0.99), (0.46, 0.92), (0.48, 0.8)], afila=(0.09, 0.07))
    L.pico((0.25, 0.005), -90, 0.075, ('auto', 'arriba', 0.75, None))
    return 0.5


def L_K(L):
    L.asta((0.1, 0.0), (0.1, 1.0), ASTA, ra=('auto', 'arriba', 1.0, 'rombo'), rb=('auto', 'abajo', 1.0, 'rombo'),
           raja=(0.16, 0.84))
    L.asta((0.15, 0.58), (0.49, 0.02), MEDIO, ra='plano', rb=('auto', 'arriba', 0.8, 'pua'), cintura=0.0)
    L.asta((0.25, 0.42), (0.56, 1.0), ASTA * 0.92, ra='plano', rb=('auto', 'abajo', 0.9, 'pua'))
    return 0.56


def L_I(L):
    L.asta((0.1, 0.0), (0.1, 1.0), ASTA, ra=('auto', 'arriba', 1.15, 'rombo'), rb=('auto', 'abajo', 1.0, 'rombo'))
    return 0.2


def L_N(L):
    L.asta((0.08, 0.04), (0.08, 1.0), MEDIO, ra='plano', rb=('auto', 'abajo', 1.0, 'pua'), cintura=0.0)
    L.asta((0.06, 0.0), (0.55, 1.0), ASTA, ra=('auto', 'arriba', 0.9, 'rombo'), rb='rombo', raja=(0.2, 0.8))
    L.asta((0.55, 0.0), (0.55, 0.96), MEDIO, ra=('auto', 'arriba', 1.0, 'pua'), rb='plano', cintura=0.0)
    return 0.63


def L_G(L):
    L.curva([(0.48, 0.2), (0.46, 0.06), (0.36, 0.0), (0.2, 0.01), (0.085, 0.16), (0.08, 0.5), (0.09, 0.84),
             (0.2, 0.995), (0.5, 0.985)], afila=(0.09, 0.0))
    L.pico((0.26, 0.008), -90, 0.075, ('auto', 'arriba', 0.75, None))
    L.pelo([(0.27, 0.53), (0.4, 0.51), (0.53, 0.5)], PELO * 1.1)
    L.asta((0.51, 0.49), (0.51, 0.99), MEDIO * 1.15, ra='plano', rb=('auto', 'abajo', 0.8, 'pua'), cintura=0.0)
    return 0.57


def L_S(L):
    L.curva([(0.47, 0.21), (0.45, 0.06), (0.36, 0.0), (0.18, 0.0), (0.065, 0.12), (0.075, 0.31), (0.25, 0.47),
             (0.42, 0.64), (0.43, 0.87), (0.32, 0.995), (0.12, 0.99), (0.04, 0.93), (0.02, 0.8)],
            afila=(0.07, 0.07))
    # púas fuera del eje vertical (arriba a la derecha, abajo a la izquierda) para que no lea "$"
    L.pico((0.39, 0.012), -74, 0.07, ('auto', 'arriba', 0.7, None))
    L.pico((0.1, 0.975), 108, 0.07, ('auto', 'abajo', 0.7, None))
    return 0.5


def L_T(L):
    L.pelo([(0.0, 0.06), (0.3, 0.02), (0.6, 0.06)], PELO * 1.1, ra=('pua', 0.12, -40), rb=('pua', 0.12, 40))
    L.asta((0.3, 0.03), (0.3, 1.0), ASTA, ra=('auto', 'arriba', 0.8, 'rombo'), rb=('auto', 'abajo', 1.0, 'rombo'))
    return 0.6


def L_A(L):
    L.asta((0.33, 0.02), (0.59, 1.0), ASTA, ra='plano', rb=('auto', 'abajo', 1.0, 'pua'), raja=(0.2, 0.8))
    L.asta((0.31, 0.05), (0.04, 1.0), MEDIO, ra='plano', rb=('auto', 'abajo', 0.85, 'pua'), cintura=0.0)
    L.pelo([(0.15, 0.63), (0.31, 0.62), (0.48, 0.6)], PELO)
    L.pico((0.32, 0.03), -90, ASTA * 0.7, ('auto', 'arriba', 1.0, 'rombo'))
    return 0.6


def L_R(L):
    L.asta((0.1, 0.0), (0.1, 1.0), ASTA, ra=('auto', 'arriba', 0.8, 'rombo'), rb=('auto', 'abajo', 0.9, 'rombo'),
           raja=(0.16, 0.84))
    L.curva([(0.1, 0.035), (0.33, 0.0), (0.47, 0.11), (0.475, 0.31), (0.37, 0.46), (0.2, 0.485), (0.08, 0.48)],
            W=ASTA * 0.9)
    L.asta((0.26, 0.46), (0.57, 1.0), ASTA * 0.92, ra='plano', rb=('auto', 'abajo', 1.0, 'pua'))
    return 0.57


ALFABETO = {'F': L_F, 'X': L_X, 'C': L_C, 'K': L_K, 'I': L_I, 'N': L_N, 'G': L_G, 'S': L_S,
            'T': L_T, 'A': L_A, 'R': L_R}


class _Plan:
    """Primera pasada: anota lo que piden las letras. Segunda: entrega lo que resolvió la silueta."""

    def __init__(self, respuestas=None):
        self.pedidos = []
        self.resp = respuestas
        self.i = 0

    def pedir(self, p, rumbo, tipo, peso):
        self.pedidos.append(dict(p=np.asarray(p, float), rumbo=_norm(rumbo), tipo=tipo, peso=peso))
        if self.resp is None:
            return None
        r = self.resp[self.i]
        self.i += 1
        return r


def avances(texto, H, hueco=0.09, espacio=0.32, kern=None):
    kern = kern or {}
    xs, x, prev = [], 0.0, None
    for ch in texto:
        if ch == ' ':
            x += espacio * H
            prev = None
            xs.append(None)
            continue
        if prev:
            x += kern.get(prev + ch, 0.0) * H
        xs.append(x)
        x += ALFABETO[ch](Letra(0, 10, _Plan())) * H + hueco * H
        prev = ch
    return xs, x - hueco * H


def palabra(texto, H, sil, hueco=0.09, espacio=0.32, kern=None, centro=0.0, especiales=None):
    """Letras de `texto` centradas en x = centro. Devuelve (lista de Letra, x de cada letra)."""
    xs, ancho = avances(texto, H, hueco, espacio, kern)
    x0 = centro - ancho / 2
    especiales = especiales or {}

    def dibujar(plan):
        letras = []
        for i, (ch, x) in enumerate(zip(texto, xs)):
            if x is None:
                continue
            L = Letra(x0 + x, H, plan)
            (especiales.get(i) or ALFABETO[ch])(L)
            letras.append(L)
        return letras
    p1 = _Plan()
    dibujar(p1)
    resp = sil.resolver(p1.pedidos)
    letras = dibujar(_Plan(resp))
    return letras, [x0 + x for x in xs if x is not None]


# ================================================================ remates finos

def lado_convexo(t, u0=0.4, u1=0.9):
    """+1 si la orilla izquierda del trazo es la de afuera de la curva entre u0 y u1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


def barba(t, u, largo, lado=None, angulo=30.0, ancho=None, giro=None):
    """Una barba (espina larga que sigue la curva) en la orilla convexa de `t`, fundida con filete."""
    lado = lado or lado_convexo(t, max(0.0, u - 0.15), min(1.0, u + 0.3))
    if giro is None:
        # que doble como su padre (el padre dobla hacia el lado cóncavo = -lado)
        giro = -8.0
    w = ancho or max(0.42 * t.ancho_en(u), 1.1)
    b = T.brotar(t, u, lado, largo, giro=giro, angulo=angulo, ancho=w, tension=0.9, suelta=0.28, q=1.8)
    return T.filete(t.forma(), [b], r=0.35)


def barbas_de(letras, H, minimo=24.0):
    """Una barba en las púas largas que la silueta marcó (alternas): a 40 % de la púa, del lado de
    afuera de la curva, de 0.3 del largo, a ~28° y doblando con ella."""
    out = []
    for L in letras:
        for t, largo_, con, w in L.puas:
            if not con or largo_ < minimo:
                continue
            u = 0.4
            lado = lado_convexo(t, 0.2, 0.95)
            b = T.brotar(t, u, lado, 0.3 * largo_, giro=-8.0, angulo=28.0, ancho=max(0.55 * t.ancho_en(u), 1.1),
                         tension=0.9, suelta=0.3, q=1.6)
            out.append(T.filete(t.forma(), [b], r=0.4))
    return out


# ================================================================ alas de murciélago

def ala(raiz, H, lado=-1, escala=1.0, largos=(1.65, 1.16, 0.75, 0.5), anchos=(0.27, 0.17, 0.125, 0.095),
        salidas=(190.0, 168.0, 147.0, 128.0), giros=(26.0, 24.0, 21.0, 18.0), alturas=(0.0, 0.1, 0.2, 0.3),
        tension=(1.6, 1.5, 1.4, 1.3), sesgo=-0.3, vientre=0.24, barba_u=0.52):
    """Ala del lado izquierdo (la derecha es su espejo): abanico de 4 cuchillas que nacen juntas en la
    orilla de la letra (raíz en mm, escondida en el asta) y se abren de arriba hacia abajo (de 10° sobre
    la horizontal a 52° bajo ella). Largos 100/70/45/30 %; cada una se levanta en la punta (curvatura que
    se cierra hacia la punta) y la principal termina a ~35° de la horizontal. Una barba en la principal."""
    rx, ry = raiz
    piezas = []
    ts = []
    for Lh, w, sal, gi, dy, te in zip(largos, anchos, salidas, giros, alturas, tension):
        c = T.clotoide((rx, ry + dy * H), sal, Lh * H * escala, gi, te)
        t = T.Trazo(c, w * H * escala, P(vientre, 0.7, 0.0, 1.0, 1.8), sesgo=sesgo, tapa='plana')
        ts.append(t)
        piezas.append(t)
    t = ts[0]
    if barba_u:
        lc = lado_convexo(t, 0.3, 0.9)
        piezas.append(T.brotar(t, barba_u, -lc, 0.3 * t.L, giro=-6, angulo=26, ancho=0.4 * t.ancho_en(barba_u),
                               tension=0.9, suelta=0.3, q=1.7))
    f = T.unir(piezas)
    f = T.Forma.de_shapely(f.a_shapely().buffer(0.8, quad_segs=12).buffer(-0.8, quad_segs=12))
    if lado > 0:
        f = f.espejo(rx)
    return f


# ================================================================ el logo

def separar(formas, holgura=0.8, roce=0.6):
    """Dos letras que se rozan sin querer (más cerca que `holgura` y encimadas menos de `roce` mm²)
    dejan un canal que se tapa al imprimir: a la de la derecha se le corta lo que entra en la holgura,
    y la punta queda limpia. Las uniones a propósito (encimadas de verdad) no se tocan."""
    g = [f.a_shapely() for f in formas]
    out = list(formas)
    for j in range(1, len(g)):
        for i in range(j):
            if g[i].distance(g[j]) < holgura and g[i].intersection(g[j]).area < roce:
                out[j] = sin_islas(T.recortar_con_hueco(out[j], formas[i], holgura), 1.0)
    return out


def logo_metal(H=34.0, texto='FXCKING STAR', sil_kw=None, alas=True, ala_kw=None, kern=None,
               especiales=None, espacio=0.32, raiz_ala=(0.36, 0.3), encima=None, barba_min=24.0,
               eje_entre=None, holgura=0.8):
    """Letras + púas en abanico + alas. Devuelve (forma, datos). `holgura`: hueco mínimo (mm) entre
    dos letras que casi se tocan sin querer."""
    xs, ancho = avances(texto, H, espacio=espacio, kern=kern)
    R = ancho / 2
    kw = dict()
    kw.update(sil_kw or {})
    sil = Silueta(H, R, **kw)
    letras, xs = palabra(texto, H, sil, espacio=espacio, kern=kern, especiales=especiales)
    finales = [L.final() for L in letras]
    if encima is not None:
        # la letra `encima` pasa sobre las demás con un hueco limpio
        top = finales[encima]
        finales = [f if i == encima else T.recortar_con_hueco(f, top, 1.6) for i, f in enumerate(finales)]
    finales = separar(finales, holgura)
    letras_finales = finales
    cuerpo = T.unir(finales)
    finos = barbas_de(letras, H, barba_min)
    forma = T.unir(cuerpo, finos)
    datos = dict(H=H, R=R, xs=xs, letras=letras, cuerpo=cuerpo)
    if alas:
        akw = dict(ala_kw or {})
        # raíz: dentro del asta de la primera letra, a media altura; la derecha, igual en la última
        x_izq = xs[0] + 0.1 * H
        izq = ala((x_izq, raiz_ala[0] * H), H, -1, **akw)
        x_der = xs[-1] + ALFABETO[texto[-1]](Letra(0, 10, _Plan())) * H - 0.12 * H
        der = ala((-x_der, raiz_ala[1] * H), H, -1, **akw).espejo(0.0)
        datos['alas'] = (izq, der)
        forma = T.unir(forma, izq, der)
        # raíz limpia: donde el ala entra a la letra no deben quedar muescas ni astillas de fondo
        for L, a_, (rx, ry) in ((letras[0], izq, (x_izq, raiz_ala[0] * H)),
                                (letras[-1], der, (x_der, raiz_ala[1] * H))):
            v = 0.32 * H
            ventana = T.Forma.de_poligonos([np.array([[rx - v, ry - v], [rx + v, ry - v], [rx + v, ry + v],
                                                      [rx - v, ry + v]], float)])
            parche = (T.unir(T.unir(L.formas), a_).cerrar(0.9) & ventana)
            if L.rajas:
                parche = parche - T.unir(L.rajas)
            forma = T.unir(forma, parche)
    x0, _, x1, _ = forma.caja()
    dx = -(x0 + x1) / 2
    if eje_entre is not None:
        # el eje (x = 0) cae a la mitad del hueco entre la letra i y la i+1 (cajas de avance)
        chs = [c for c in texto if c != ' ']
        fin_i = xs[eje_entre] + ALFABETO[chs[eje_entre]](Letra(0, 10, _Plan())) * H
        dx = -(fin_i + xs[eje_entre + 1]) / 2
    forma = forma.mover(dx, 0)
    datos['dx'] = dx
    return forma, datos


def pieza_21():
    f, _ = logo_metal(28.5)
    return f


# ================================================================ 22 · STAR: la T es la estrella

def T_estrella(L, yc=-0.15, arriba=30.0, abajo=45.0, rayo=0.9, diagonal=0.42):
    """La T de STAR hecha estrella de cuatro puntas: el asta sigue gruesa hasta la línea base y se
    alarga en el rayo de abajo (`abajo` mm); arriba del cruce sale el rayo corto (`arriba` mm); la barra
    son los rayos horizontales (`rayo`·H cada uno, flancos cóncavos) que pasan por ENCIMA de la S y la
    A; en el cruce, cuatro diagonales cortas. El cruce queda en yc (un poco sobre la línea de mayúsculas)."""
    H = L.H
    c = L.Q(0.3, yc)
    w = ASTA * 1.05 * H
    base = L.Q(0.3, 1.0)
    tallo = cuerpo_recto(c, base, w, cintura=0.1)
    piezas = [tallo,
              aguja(base, 90, w, abajo, 0, meter=0.4, hombro=0.42),
              aguja(c, -90, 0.8 * w, arriba, 0, meter=0.6, hombro=0.45)]
    for r in (0, 180):
        piezas.append(aguja(c, r, 0.13 * H, rayo * H, 0, meter=0.3 * w, q=2.3))
    for r in (45, 135, -45, -135):
        piezas.append(aguja(c, r, 0.075 * H, diagonal * H, 0, meter=0.15 * w, q=1.9))
    f = T.unir(piezas)
    L.formas.append(f)
    L.rajas.append(T.Trazo(T.remuestrear(np.array([L.Q(0.3, 0.16), L.Q(0.3, 0.86)])), RAJA,
                           P(0.5, 0.0, 0.0, 1.1, 1.1), minimo=RAJA_MIN))
    return 0.6


def pieza_22(H=40.0, alas=True):
    """STAR compacto (anuncios, pecho chico): la T es la estrella; alas que nacen de la S y la R."""
    def S_sin_tope(L):
        L.curva([(0.47, 0.21), (0.45, 0.06), (0.36, 0.0), (0.18, 0.0), (0.065, 0.12), (0.075, 0.31),
                 (0.25, 0.47), (0.42, 0.64), (0.43, 0.87), (0.32, 0.995), (0.12, 0.99), (0.04, 0.93), (0.02, 0.8)],
                afila=(0.07, 0.07))
        L.pico((0.1, 0.975), 108, 0.075, ('auto', 'abajo', 1.25, None))
        return 0.5

    def A_sin_tope(L):
        L.asta((0.33, 0.05), (0.59, 1.0), ASTA, ra=('pua', 0.09, 0), rb=('auto', 'abajo', 1.0, 'pua'), raja=(0.2, 0.8))
        L.asta((0.31, 0.05), (0.04, 1.0), MEDIO, ra='plano', rb=('auto', 'abajo', 0.85, 'pua'), cintura=0.0)
        L.pelo([(0.15, 0.63), (0.31, 0.62), (0.48, 0.6)], PELO)
        return 0.6

    f, d = logo_metal(H, 'STAR', especiales={0: S_sin_tope, 1: T_estrella, 2: A_sin_tope},
                      sil_kw=dict(arriba=(14.0, 30.0), abajo=(16.0, 36.0), eje_libre=(1.2 * H, 0.45 * H)),
                      kern={'ST': 0.06, 'TA': 0.06}, raiz_ala=(0.24, 0.3), encima=1, barba_min=99,
                      alas=alas, ala_kw=dict(largos=(1.5, 1.05, 0.68, 0.45)))
    return f


# ================================================================ 23 · espalda: logo + daga + núcleo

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


def estrella_pomo(c, H):
    """Pomo: estrella de cuatro puntas (la firma de la marca) como la T de la 22."""
    piezas = [aguja(c, -90, 0.2 * H, 1.15 * H, 0, meter=0.5, hombro=0.45)]
    for r in (0, 180):
        piezas.append(aguja(c, r, 0.13 * H, 0.95 * H, 0, meter=2.0, q=2.3))
    for r in (45, 135, -45, -135):
        piezas.append(aguja(c, r, 0.075 * H, 0.36 * H, 0, meter=1.0, q=1.9))
    return T.unir(piezas)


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


def costillas(yg, e=1.0, hueco_hoja=17.0):
    """Mitad derecha del núcleo, que nace DETRÁS de la hoja (x = 0): un enrejado de navajas.
    Costillas (suben en curva hacia afuera): tres barridos enormes (14, 13, 11 mm) a alturas
    disparejas y tres medias entre ellos; cada barrido echa plumas (espinas medias) y cada pluma una
    aguja fina. Contra-barridos (bajan en curva) que se TEJEN con las costillas: en cada cruce una pasa
    por encima con hueco y en el siguiente al revés. Denso junto a la hoja, abierto hacia afuera.
    Devuelve la forma de la mitad derecha."""
    J = Jardin(CORTE + 0.2)
    #        y,   rumbo, largo, giro, ancho, tension
    grandes = [(-30, -36, 152, -60, 14.0, 0.85),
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


def pieza_23(H=34.0):
    """Espalda de sudadera (~29 × 42 cm): estrella-pomo arriba; la palabra (sin alas) con la daga
    pasando POR DETRÁS (asoma entre las letras y en sus huecos); bajo la palabra, la guarda y un costillar
    de navajas que nace detrás de la hoja, denso junto a ella y abierto hacia afuera; la hoja baja hasta
    la punta con canal y biseles grabados."""
    y_cap = 70.0
    with cortes_de(1.6, CORTE, CORTE + 0.1):
        palabra_, d = logo_metal(H, alas=False, sil_kw=dict(arriba=(14.0, 40.0), abajo=(12.0, 30.0),
                                                            eje_libre=(0.3 * H, 0.3 * H)),
                                 kern={'NG': 0.44}, eje_entre=5, espacio=0.62,
                                 holgura=CORTE + 0.1)
    palabra_ = palabra_.mover(0, y_cap)
    yg = 228.0
    y_pomo = 26.0
    yy = np.linspace(y_pomo, yg, 400)
    mango = _trazo_tabla(np.stack([np.zeros_like(yy), yy], 1),
                         np.interp(yy, [y_pomo, y_pomo + 18, yg], [8.0, 9.5, 11.5]))
    pomo = estrella_pomo((0.0, y_pomo), 37.0)
    hoja, _ = hoja_daga(yg - 2, 400.0, 30.0)
    nuc = costillas(yg).simetrico(0.0)
    placa = T.Forma.de_poligonos([np.array([[0, yg - 16], [17, yg], [0, yg + 22], [-17, yg]], float)])
    calado = T.unir([aguja((0, yg + 1), r, w, L, 0, meter=0.0, q=1.6) for r, w, L in
                     ((-90, 3.4, 8.5), (90, 3.4, 11.5), (0, 3.0, 7.0), (180, 3.0, 7.0))])
    daga = T.unir(T.recortar_con_hueco(T.unir(mango.forma(), hoja), placa, CORTE), placa - calado)
    todo = T.unir(T.recortar_con_hueco(nuc, daga, CORTE + 0.3), daga)
    todo = T.unir(todo, pomo)
    todo = T.recortar_con_hueco(todo, palabra_, 1.6)
    return T.unir(sin_islas(todo), palabra_)


def sin_islas(forma, area_min=3.0):
    """Quita los pedacitos sueltos (área < area_min mm²) que deja un recorte."""
    g = forma.a_shapely()
    partes = [p for p in getattr(g, 'geoms', [g]) if p.area >= area_min]
    return T.Forma.de_shapely(shapely.union_all(partes)) if partes else T.Forma()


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
    d.text((margen, margen - 20), 'LETRAS METAL  ·  todas las piezas a la misma escala (tamaño real relativo)',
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
    21: ('21-fxcking-star-metal', 'FXCKING STAR metal', pieza_21),
    22: ('22-star-metal', 'STAR metal: la T es la estrella (versión limpia para anuncios)', pieza_22),
    23: ('23-espalda-daga', 'FXCKING STAR con daga y núcleo de espinas (espalda)', pieza_23),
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
                           nota='FXCKING STAR · letras metal · una tinta · tamaño real',
                           carpeta_revision=os.environ.get('REVISION'))
            print(nombre, '%.1f × %.1f cm' % (r['ancho_cm'], r['alto_cm']), r['px'], 'nodos', r['nodos'],
                  'revisión', r['revision']['conteo'])
            for p in r['revision']['problemas']:
                if p[0] not in ('punta_larga', 'rincon_largo'):
                    print('   ', p)
        if len(sys.argv) == 1:
            hoja()
