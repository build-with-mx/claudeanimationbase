"""Clavos: los tres clavos de la Pasión, 7.5 × 7.5 cm (esquina de la bolsa o nuca bajo el gorro).

Tres clavos forjados de sección cuadrada, cabeza arriba y punta abajo: uno vertical al frente y
dos cruzados en diagonal detrás (el que va de arriba a la izquierda a abajo a la derecha, un poco
doblado cerca de la punta). Los amarra por el cruce una corona de espinas: dos ramas trenzadas
que pasan por detrás de los clavos arriba y por delante abajo.

- Clavo: cabeza plana e irregular con espolones en las puntas y borde de arriba áspero (como los
  travesaños de RELIQ), vástago que se afila poco a poco y acaba en aguja, borde áspero de púas
  chiquitas que apuntan hacia la punta y una arista calada a lo largo (el filo entre dos caras:
  le da volumen). La arista mide 0.85 mm y deja siempre 0.85 mm de tinta a cada lado.
- Corona: trenza de dos ramas (los cruces calados), púas largas puestas a mano en las dos alas,
  hacia fuera e inclinadas en el sentido en que corre la rama; ninguna púa toca un clavo.
- Dos goteos finos: bajo la cabeza del clavo del centro y bajo el ala izquierda de la corona.

Capas, de atrás hacia delante: arco de atrás de la corona → clavo diagonal de atrás → clavo
diagonal de delante → clavo vertical → arco de delante. Cada capa abre antes un hueco alrededor
de sí misma; al exportar, el contorno oscuro llena esos huecos y quedan como líneas negras.
Al final se quitan motas y pedacitos colgados de un cuello finísimo, y se tapan agujeritos.

    python3 marca/linea/reliq-chamarra/graficos/piezas/clavos.py
    CLAVOS_DEPURAR=1 python3 ...   # además lista dónde quedó cada púa de la corona
"""
import math

from PIL import Image, ImageChops, ImageDraw

from comun import D, np, salida
import vector

LADO = 75.0
LIM = 35.4                  # ninguna tinta pasa de ±35.4 mm (con el contorno: 72.6 mm)
C = np.array([0.0, -1.5])   # cruce de los tres clavos
ANG = 38.0                  # inclinación de los clavos diagonales respecto a la vertical
CC = C + (0.0, 2.6)         # centro de la corona: un poco bajo el cruce (se ven salir los clavos)


# ================================================================ utilidades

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


class Mapa:
    """Máscara booleana del lienzo a k px/mm, para preguntar si un punto cae sobre algo."""

    def __init__(self, formas, k=8, crecer=0.0):
        self.k = k
        n = int(LADO * k)
        im = Image.new('L', (n, n), 0)
        d = ImageDraw.Draw(im)
        for p in D._lista(formas):
            if len(p) >= 3:
                d.polygon([tuple(v) for v in (p + LADO / 2) * k], fill=255)
        a = np.asarray(im) > 127
        self.a = _dilatar(a, int(round(crecer * k))) if crecer > 0 else a

    def toca(self, p):
        i, j = int((p[1] + LADO / 2) * self.k), int((p[0] + LADO / 2) * self.k)
        if not (0 <= i < self.a.shape[0] and 0 <= j < self.a.shape[1]):
            return False
        return bool(self.a[i, j])

    def segmento(self, a, b, n=10, desde=0.0):
        return any(self.toca(a + (b - a) * q) for q in np.linspace(desde, 1, n))


def cortar(L, formas, margen, dentro=None, margen_dentro=2.0):
    """Hueco: borra la tinta bajo `formas` y `margen` mm alrededor (como L.quitar con margen,
    pero dilatando una máscara: rápido con cientos de púas). `dentro`: el hueco solo se abre
    sobre esas formas engrosadas `margen_dentro`."""
    polys = [p for p in D._lista(formas) if len(p) >= 3]
    if not polys:
        return
    k = 12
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


def limpiar(L, area_min=2.0, hueco_min=1.6):
    """Quita motas sueltas (< area_min mm²) y tapa agujeros diminutos (< hueco_min mm²): en
    serigrafía las motas se caen y los agujeros se tapan. También quita los pedacitos que solo
    cuelgan de un cuello de menos de 0.3 mm (al trazar las curvas se separarían)."""
    k = L.px_mm
    quit, tap = 0, 0
    a = np.asarray(L.img) > 127                          # a la resolución fina del lienzo
    r = int(round(0.18 * L.k))
    abierto = _dilatar(~_dilatar(~a, r), r)
    for c in vector.contornos(abierto.astype(np.float32), 0.5, area_min=2):
        ar = vector.area(c) / L.k ** 2
        if 0 < ar < area_min:
            L.quitar([(c + 0.5) / L.k - (L.ancho / 2, L.alto / 2)], margen=0.3); quit += 1
    for c in vector.contornos(L.mascara(), 0.5, area_min=0.5):
        ar = vector.area(c) / k ** 2
        p = (c + 0.5) / k - (L.ancho / 2, L.alto / 2)
        if 0 < ar < area_min:
            L.quitar([p], margen=0.15); quit += 1
        elif -hueco_min < ar < 0:
            L.poner([p], margen=0.15); tap += 1
    # lo mismo visto como el PNG de 300 dpi: ahí una punta que solo toca en una esquina ya es mota
    k3 = D.DPI / 25.4
    tam = (round(L.ancho * k3), round(L.alto * k3))
    m3 = (np.asarray(L.img.resize(tam, Image.BOX), np.float32) >= 128).astype(np.float32)
    for c in vector.contornos(m3, 0.5, area_min=0.5):
        ar = vector.area(c) / k3 ** 2
        p = (c + 0.5) / k3 - (L.ancho / 2, L.alto / 2)
        if 0 < ar < area_min:
            L.quitar([p], margen=0.25); quit += 1
        elif -hueco_min < ar < 0:
            L.poner([p], margen=0.25); tap += 1
    return quit, tap


def gota(p, largo_mm, ancho, d=(0.0, 1.0)):
    """Goteo como los de las letras RELIQ: línea fina casi pareja que solo se afila al final."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    c = np.asarray(p, float) + np.linspace(0, largo_mm, 40)[:, None] * d
    return D.trazo(c, lambda s: ancho * np.where(s < 0.78, 1 - 0.18 * s, (1 - 0.18 * 0.78) * (1 - s) / 0.22))


def _cortan(a, b, c, d):
    def o(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return (o(a, b, c) * o(a, b, d) < 0) and (o(c, d, a) * o(c, d, b) < 0)


def _dseg(p, a, b):
    p, a, b = (np.asarray(v, float) for v in (p, a, b))
    ab = b - a
    t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-12), 0, 1)
    return float(np.linalg.norm(p - (a + t * ab)))


def pelos(c, w, tex, densidad, largo_p, ancho_p, tramo=(0.02, 0.98), adelante=0.8, lados=(1, -1),
          ang=(18, 40), veto=None, w_min=1.0):
    """Púas chiquitas del borde (tamaño absoluto en mm), como el borde áspero de las letras.
    Devuelve lista de (s, formas)."""
    out = []
    s = np.linspace(0, 1, len(c))
    for sp in np.sort(tex.uniform(tramo[0], tramo[1], int(D.largo(c) * densidad))):
        p, t, nr = D.en(c, sp)
        wi = float(np.interp(sp, s, w))
        if wi < w_min:
            continue
        lado = lados[int(tex.integers(0, len(lados)))]
        sentido = 1 if tex.uniform() < adelante else -1
        d = D.rotar_vec(t * sentido, tex.uniform(*ang) * lado * sentido)
        b = p + nr * lado * wi * 0.45
        lg = tex.uniform(*largo_p)
        if veto is not None and veto(b, b + d * lg):
            continue
        out.append((sp, D.espina(b, d, lg, tex.uniform(*ancho_p), curva=tex.uniform(-0.08, 0.08))))
    return out


# ================================================================ clavo

def eje_clavo(H, T, doblez=None):
    """Eje del vástago de H (bajo la cabeza) a T (punta). doblez = (s, grados): desde la
    fracción s el resto del clavo gira esos grados, con el codo redondeado."""
    H, T = np.asarray(H, float), np.asarray(T, float)
    if doblez is None:
        return np.stack([np.linspace(H[0], T[0], 200), np.linspace(H[1], T[1], 200)], 1)
    sb, g = doblez
    K = H + (T - H) * sb
    T2 = K + D.rotar_vec(T - K, g)
    r = 6.0
    u1 = (K - H) / np.linalg.norm(K - H)
    u2 = (T2 - K) / np.linalg.norm(T2 - K)
    a, b = K - u1 * r, K + u2 * r
    tramo1 = np.stack([np.linspace(H[0], a[0], 120), np.linspace(H[1], a[1], 120)], 1)
    codo = D.bez2(a, K, b, 24)
    tramo2 = np.stack([np.linspace(b[0], T2[0], 80), np.linspace(b[1], T2[1], 80)], 1)
    return np.vstack([tramo1[:-1], codo[:-1], tramo2])


def cabeza_local(W2, Hh, g, giro=0.0):
    """Cabeza en coordenadas del clavo: x a lo ancho, y hacia arriba (0 = cara de abajo).
    Losa plana e irregular: abajo casi recta con el borde un poco caído (remachado), arriba
    apenas abombada, puntas en filo."""
    j = lambda e=0.14: g.uniform(-e, e)
    abajo = [(-W2 * 0.9, -0.45 + j()), (-W2 * 0.55, -0.08 + j(0.05)), (0, 0.0),
             (W2 * 0.55, -0.08 + j(0.05)), (W2 * 0.9, -0.45 + j())]
    arriba = [(W2 * 0.9, Hh * 0.84 + j()), (W2 * 0.5, Hh * 0.99 + j()), (0, Hh * 1.04),
              (-W2 * 0.45, Hh * 0.98 + j()), (-W2 * 0.9, Hh * 0.82 + j())]
    der = [(W2, Hh * 0.38 + j())]
    izq = [(-W2, Hh * 0.38 + j())]
    p = np.vstack([D.suave(abajo, 8), der, D.suave(arriba, 8), izq])
    return D.rotar(p, giro)


def clavo(H, T, w0, cab_w, cab_h, tex, semilla, doblez=None, arista=0.42, cab_giro=0.0,
          puas=(), espolon=(2.4, 2.4)):
    """Un clavo. puas = [(s, lado, largo)]: púas largas a mano (lado 1 = izquierda del sentido
    cabeza→punta). Devuelve dict: 'cuerpo' (formas), 'arista' (formas a calar), 'eje', 'perfil'."""
    g = np.random.default_rng(semilla)
    c = D.remuestrear(eje_clavo(H, T, doblez), 0.3)
    n = len(c)
    s = np.linspace(0, 1, n)
    sc = 0.45
    u = np.clip((s - sc) / (1 - sc), 0, 1)
    w = w0 * (1 - 0.25 * s) * (1 - u ** 2) ** 0.95
    w *= 1 + 0.03 * D.ruido(n, tex, periodo=14, octavas=2)
    # muescas: mordidas pequeñas del borde (hierro forjado)
    for i in np.nonzero(tex.uniform(0, 1, n) < 0.018)[0]:
        k = int(tex.integers(2, 5))
        a, b = max(0, i - k), min(n, i + k + 1)
        x = np.abs(np.arange(a, b) - i) / k
        w[a:b] *= 1 - 0.12 * (1 - np.clip(x, 0, 1))
    cuerpo = D.trazo(c, w, 0.3)
    for _, f in pelos(c, w, tex, 0.5, (0.7, 1.6), (0.42, 0.58), tramo=(0.05, 0.86), ang=(14, 34)):
        cuerpo += f
    for sp, lado, lg in puas:
        p, t, nr = D.en(c, sp)
        wi = float(np.interp(sp, s, w))
        b = p + nr * lado * wi * 0.4
        d = D.rotar_vec(t, 24 * lado)
        cuerpo += D.espina(b, d, lg, wi * 0.36, curva=-0.07 * lado)

    # cabeza
    u0 = (c[1] - c[0]) / np.linalg.norm(c[1] - c[0])   # hacia la punta
    nn = np.array([u0[1], -u0[0]])                       # a la derecha del clavo visto de pie
    arriba = -u0

    def mundo(q):
        q = np.asarray(q, float)
        return np.asarray(H, float) + q[..., :1] * nn + q[..., 1:2] * arriba
    W2, Hh = cab_w / 2, cab_h
    cuerpo.append(mundo(cabeza_local(W2, Hh, g, cab_giro)))
    cuerpo.append(mundo(np.array([(-w0 * 0.45, -0.6), (w0 * 0.45, -0.6), (w0 * 0.45, 1.2), (-w0 * 0.45, 1.2)])))  # sin rendija
    for lado, lg in zip((-1, 1), espolon):
        b = mundo(D.rotar(np.array([[lado * W2 * 0.86, Hh * 0.4]]), cab_giro)[0])
        d = D.rotar_vec(nn * lado, -lado * g.uniform(2, 9))   # casi horizontal, un poco hacia arriba
        cuerpo += D.espina(b, d, lg * g.uniform(0.9, 1.1), Hh * 0.55, curva=0.06 * lado)
    # borde de arriba de la cabeza: púas chiquitas hacia arriba, como el borde de las letras
    top = mundo(D.rotar(np.array([(x, Hh * (1.0 - 0.18 * (x / W2) ** 2) - 0.45)
                                  for x in np.linspace(-W2 * 0.75, W2 * 0.75, 30)]), cab_giro))
    lado_top = 1 if np.dot(D.normales(top)[15], arriba) > 0 else -1
    for _, f in pelos(top, np.full(len(top), 1.0), tex, 0.75, (0.6, 1.1), (0.42, 0.55), lados=(lado_top,),
                      adelante=0.5, ang=(40, 80), w_min=0.5):
        cuerpo += f

    # arista calada: el filo entre dos caras del vástago, corrido hacia un lado; línea de 0.85 mm
    # que deja siempre ≥ 0.85 mm de tinta a cada lado (si no, la tira se cierra al imprimir):
    # termina, con remate corto, donde el vástago ya es muy delgado
    nr = D.normales(c)
    wl = np.array([w[max(0, i - 10):i + 11].min() for i in range(n)])     # lo más angosto cerca
    wl = np.convolve(np.pad(wl, 8, mode='edge'), np.ones(17) / 17, mode='valid')
    off = arista * wl / 2
    cabe = 2 * (wl / 2 - np.abs(off) - 0.85) >= 0.85     # cabe una línea de 0.85 mm
    m = s > 0.06
    fin = int(np.argmax(m & ~cabe))                     # primer punto donde ya no cabe
    m &= np.arange(n) < fin
    ca = c[m] + nr[m] * off[m][:, None]
    la = D.largo(ca)
    f0, f1 = 2.0 / la, 2.8 / la                           # remates cortos: casi todo mide 0.85 mm
    ar = D.trazo(ca, lambda q: 0.85 * np.minimum(1.0, np.minimum((q / f0) ** 0.5, ((1 - q) / f1) ** 0.7)),
                 paso=0.25)
    return {'cuerpo': cuerpo, 'arista': ar, 'eje': c, 'perfil': w}


def clavos():
    tex = np.random.default_rng(3101)
    u = np.array([math.sin(math.radians(ANG)), math.cos(math.radians(ANG))])
    v = np.array([-u[0], u[1]])
    # clavo vertical: el más grande, al frente
    V = clavo((0, -31.2), (0, 35.3), 6.1, 14.0, 3.8, tex, 11, arista=0.22, cab_giro=-1.5,
              puas=[(0.13, -1, 3.2), (0.74, 1, 2.6)], espolon=(2.6, 2.3))
    # diagonal A: cabeza arriba a la izquierda, punta abajo a la derecha (doblado), delante de B
    A = clavo(C - u * 30.0, C + u * 42.5, 5.5, 12.2, 3.4, tex, 12, doblez=(0.64, 11.0), arista=0.22,
              cab_giro=2.5, puas=[(0.16, 1, 2.8), (0.82, -1, 2.2)], espolon=(2.2, 2.6))
    # diagonal B: cabeza arriba a la derecha, punta abajo a la izquierda
    B = clavo(C - v * 30.0, C + v * 42.0, 5.5, 12.2, 3.4, tex, 13, arista=-0.22, cab_giro=-3.5,
              puas=[(0.15, -1, 2.9), (0.8, 1, 2.4)], espolon=(2.5, 2.2))
    return V, A, B


# ================================================================ corona

# púas grandes de la corona, puestas a mano para que las dos alas pesen lo mismo sin ser espejo:
# (ángulo en la elipse en grados: 0 = extremo derecho, 90 = abajo, 180 = izquierdo, 270 = arriba;
#  hacia fuera?, largo en mm, inclinación en grados hacia donde corre la rama)
PUAS_CORONA = [(-40, True, 5.0, 26), (-19, True, 6.0, 30), (-7, False, 2.4, 25), (3, True, 6.6, 32),
               (25, True, 5.0, 36),
               (168, True, 6.2, 30), (181, False, 2.6, 25), (191, True, 6.8, 28),
               (213, True, 5.6, 22)]
GIRO_CORONA = -4.0


def corona(rng, tex, mapa, mapa_puas, haz, a=20.2, b=7.8, giro=GIRO_CORONA, centro=CC, k=12, amp=0.85):
    """Corona de espinas: dos ramas trenzadas en anillo alrededor del cruce, con púas largas hacia
    fuera. `mapa_puas`: clavos muy engrosados (las púas grandes no se les acercan); `mapa`: menos
    engrosados (para los pelos); `haz(p)`: True si p queda entre los clavos (ahí el arco de atrás
    no se ve). Devuelve (trenza, puas, eje): trenza = [(rama, cuadrilátero, encima, núcleo,
    delante)], puas = {'delante': [...], 'atras': [...]}."""
    th = np.linspace(-np.pi / 2, 1.5 * np.pi, 1200)
    rho = 1 + 0.035 * np.sin(2 * th + 0.9) + 0.025 * np.sin(3 * th + 2.1)   # hecha a mano: no es elipse exacta
    P = D.remuestrear(D.rotar(np.stack([a * rho * np.cos(th), b * rho * np.sin(th)], 1), giro) + centro, 0.25)
    n = len(P)
    s = np.linspace(0, 1, n)
    q = D.rotar(P - centro, -giro)
    ang = np.arctan2(q[:, 1] / b, q[:, 0] / a)          # ángulo en la elipse
    frente_i = np.sin(ang) > 0
    nrP = D.normales(P)
    # vueltas de la trenza: un poco irregulares (como ramas torcidas a mano), cierran exacto
    fase = 2 * np.pi * (k * s + 0.08 * np.sin(2 * np.pi * 2 * s + 0.7) + 0.04 * np.sin(2 * np.pi * 5 * s + 2.0)) + 0.6
    trenza = []
    ejes, perfiles = [], []
    for rama, (signo, w0) in enumerate(((1, 2.05), (-1, 1.65))):
        c = P + nrP * (signo * amp * np.sin(fase))[:, None]
        w = (w0 + 0.2 * np.sin(ang)) * (1 + 0.07 * D.ruido(n, tex, periodo=12, octavas=3))
        for i in np.nonzero(tex.uniform(0, 1, n) < 0.02)[0]:
            kk = int(tex.integers(2, 5))
            a_, b_ = max(0, i - kk), min(n, i + kk + 1)
            x = np.abs(np.arange(a_, b_) - i) / kk
            w[a_:b_] *= 1 - 0.2 * (1 - np.clip(x, 0, 1))
        quads = D.trazo(c, w, 0.25)
        cf = np.cos(fase) * signo                        # > 0: esta rama va encima de la otra
        nq = len(quads)
        for j, qd in enumerate(quads):
            i = min(n - 1, int(round((j + 0.5) / nq * (n - 1))))
            trenza.append((rama, qd, cf[i] > 0, cf[i] > 0.7, bool(frente_i[i])))
        ejes.append(c); perfiles.append(w)

    fuera = lambda p: abs(p[0]) > LIM or abs(p[1]) > LIM
    puestas = []

    def cruza(b0, p):
        for b2, p2 in puestas:
            if _cortan(b0, p, b2, p2) or min(_dseg(p, b2, p2), _dseg(b2, b0, p), _dseg(p2, b0, p)) < 1.4:
                return True
        return False
    veto = lambda b0, p: fuera(p) or mapa_puas.segmento(b0, p, 16, desde=0.15) or cruza(b0, p)
    puas = {'atras': [], 'delante': []}
    # púas grandes: salen del borde de la trenza, inclinadas en el sentido en que corre la rama
    for grados, afuera, lg, incl in PUAS_CORONA:
        tt = math.radians(grados + rng.uniform(-2, 2))
        i = int(np.argmin(np.abs(np.angle(np.exp(1j * (ang - tt))))))
        pt, t, nr = D.en(P, s[i])
        hacia = -nr if afuera else nr                    # -nr = hacia fuera del anillo
        a_ = math.radians(incl + rng.uniform(-5, 5))
        d = hacia * math.cos(a_) + t * math.sin(a_)
        b0 = pt + hacia * (amp + 1.0) * 0.8
        lg *= rng.uniform(0.94, 1.06)
        if veto(b0, b0 + d * lg):
            lg *= 0.65
            if veto(b0, b0 + d * lg):
                if DEPURAR:
                    print('  púa %4d° fuera' % grados)
                continue
        puestas.append((b0, b0 + d * lg))
        if DEPURAR:
            print('  púa %4d° %s base (%.1f, %.1f) punta (%.1f, %.1f)' % (grados, 'delante' if frente_i[i] else 'atrás',
                                                                         *b0, *(b0 + d * lg)))
        f = D.espina(b0, d, lg, rng.uniform(0.95, 1.12) * (1 if afuera else 0.85),
                     curva=rng.uniform(-0.1, 0.1))
        puas['delante' if frente_i[i] else 'atras'].extend(f)
    # pelos: púas chiquitas en el borde de las dos ramas
    vp = lambda b0, p: fuera(p) or mapa.segmento(b0, p, 5)
    for c, w in zip(ejes, perfiles):
        for sp, f in pelos(c, w, tex, 0.4, (0.6, 1.2), (0.42, 0.55), ang=(25, 60), adelante=0.8, w_min=0.5):
            i = min(n - 1, int(round(sp * (n - 1))))
            b0 = f[0][0]
            if frente_i[i]:
                puas['delante'].extend(f)
            elif not vp(b0, f[-1][1]) and not haz(b0):
                puas['atras'].extend(f)
    return trenza, puas, P


def poner_trenza(L, trenza):
    """Dibuja la trenza entera: primero las ramas de abajo, luego abre un hueco en cada cruce y
    pone la rama de encima."""
    L.poner([qd for _, qd, enc, _, _ in trenza if not enc])
    for rama in (0, 1):
        nucleo = [qd for r, qd, _, nu, _ in trenza if nu and r == rama]
        otra = [qd for r, qd, enc, _, _ in trenza if r != rama and not enc]
        cortar(L, nucleo, 0.85, dentro=otra, margen_dentro=0.15)
    L.poner([qd for _, qd, enc, _, _ in trenza if enc])


def raster(L, polys):
    """Máscara (imagen L 0/255 del tamaño del lienzo) de unos polígonos en mm."""
    im = Image.new('L', L.img.size, 0)
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon(L._px(p), fill=255)
    return im


# ================================================================ composición

DEPURAR = False


def dibujar():
    L = D.Lienzo(LADO, LADO, px_mm=12, sobre=3)
    V, A, B = clavos()
    sil = V['cuerpo'] + A['cuerpo'] + B['cuerpo']
    mapa = Mapa(sil, k=8, crecer=1.3)
    mapa_puas = Mapa(sil, k=8, crecer=2.4)
    t38 = math.tan(math.radians(ANG))
    yh = C[1] + 1.0
    haz = lambda p: p[1] < yh and abs(p[0]) < (yh - p[1]) * t38 + 3.2
    trenza, puas, anillo = corona(np.random.default_rng(4401), np.random.default_rng(4402), mapa, mapa_puas, haz)

    # la trenza se dibuja entera en su propio lienzo y se reparte: mitad de atrás (sobre el eje
    # mayor de la elipse, menos la cuña entre los clavos) y mitad de delante
    T = D.Lienzo(LADO, LADO, px_mm=12, sobre=3)
    poner_trenza(T, trenza)
    eje_mayor = D.rotar(np.array([[-60.0, 0], [60, 0], [60, 60], [-60, 60]]), GIRO_CORONA) + CC
    m_delante = raster(L, [eje_mayor])
    cuna = np.array([(-3.2, yh), (3.2, yh), ((yh + 45) * t38 + 3.2, -45), (-(yh + 45) * t38 - 3.2, -45)])
    m_atras = ImageChops.multiply(ImageChops.invert(m_delante), ImageChops.invert(raster(L, [cuna])))

    L.img.paste(255, mask=ImageChops.multiply(T.img, m_atras))       # arco de atrás
    L.poner(puas['atras'])
    cortar(L, B['cuerpo'], 1.2)
    L.poner(B['cuerpo']); L.quitar(B['arista'])
    cortar(L, A['cuerpo'], 1.2)
    L.poner(A['cuerpo']); L.quitar(A['arista'])
    cortar(L, V['cuerpo'], 1.3)
    L.poner(V['cuerpo']); L.quitar(V['arista'])
    delante = [qd for _, qd, _, _, fr in trenza if fr] + puas['delante']
    cortar(L, delante, 1.1, dentro=sil, margen_dentro=2.5)
    L.img.paste(255, mask=ImageChops.multiply(T.img, m_delante))     # arco de delante
    L.poner(puas['delante'])
    # goteos: bajo la cabeza del clavo del centro y bajo el arco de delante
    gotas = gota((4.85, -31.3), 7.6, 0.8)
    abajo = anillo[anillo[:, 1] > CC[1] + 1]           # mitad de abajo del eje de la corona
    x = -18.6
    yb = abajo[np.argmin(np.abs(abajo[:, 0] - x)), 1]
    gotas += gota((x, yb + 0.5), 8.4, 0.8)
    L.poner(gotas)
    q, t = limpiar(L)
    q2, t2 = limpiar(L)
    q, t = q + q2, t + t2
    print('limpieza: %d motas quitadas, %d agujeros tapados' % (q, t))
    return L


if __name__ == '__main__':
    import os
    DEPURAR = os.environ.get('CLAVOS_DEPURAR') == '1'
    L = dibujar()
    salida(L, 'clavos', 'Reliq · los tres clavos · 7.5 × 7.5 cm', ancho_px=1000)
