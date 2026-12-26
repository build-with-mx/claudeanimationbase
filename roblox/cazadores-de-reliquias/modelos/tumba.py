"""La Tumba del Faraón Maldito en pixel art. Un modelo: `Tumba`.

Uso: tumba.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Tumba.glb/.json con todo)
     tumba.py choques                      (escribe la tabla de medidas para comparar con los bloques del juego)
Con lista de piezas escribe en sal/Tumba_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: el modelo crece ×2 en el juego: un cubito mide 1/4 de stud DEL JUEGO y aquí TODO se escribe en studs del juego
(lienzos `Zs`). Frente −Z, y = 0 el suelo. Lo que va contra un muro tiene la espalda en z = 0.
Los dibujos (dioses, barca, jeroglíficos) salen de egipto.py; el exportador y los lienzos en studs, de gigantes.py."""
import sys
import math
from gigantes import *
import gigantes as GI
import egipto as EG
from egipto import Dib, figura, barca, alas, escarabajo, cobra, ojo, jero, flor, papiro, chacal, cabeza

for _n, _m in {
    "tintaT": Material(["#2A130A", "#3A1C0E", "#4E2614", "#64351C"], 2, 0, 0.95, 0.4, 0.3),
    "yesoT": Material(["#6E4C2A", "#8A643A", "#A67E4C", "#BF9862", "#D6B27A", "#E6C893", "#F1DAAE", "#F9EBCB"], 4, 0, 0.95, 0.35, 0.5),
    "arenaT": Material(["#3A2214", "#54341D", "#724A29", "#906237", "#AC7B48", "#C6965D", "#DBB179", "#ECCB98", "#F8E4BC"], 4, 0, 0.95, 0.6, 0.9),
    "oroT": Material(["#4A2A06", "#6E430A", "#966110", "#BE831A", "#DDA22C", "#F0BC48", "#FAD572", "#FFEAA4", "#FFF7D6"], 4, 0.18, 0.5, 0.4, 1.1),
    "lapisT": Material(["#0A1036", "#101A52", "#182872", "#223896", "#2C4CB6", "#4168D0", "#6590E6", "#97BAF4"], 4, 0.05, 0.6, 0.4, 0.9),
    "turqT": Material(["#08302E", "#0E4A46", "#14655F", "#1E857C", "#33A698", "#5CC4B5", "#93E0D0", "#C8F4EA"], 4, 0.05, 0.6, 0.4, 0.9),
    "terraT": Material(["#360F08", "#54190E", "#762817", "#983820", "#B64A2C", "#CE6640", "#E28A60", "#F2B08A"], 4, 0, 0.9, 0.4, 0.8),
    "linoT": Material(["#7C6C4E", "#9C8A68", "#BCAA84", "#D6C8A2", "#EADFC0", "#F6EFDA", "#FFFBF0"], 4, 0, 0.95, 0.35, 0.7),
    "pielT": Material(["#3A180A", "#582710", "#78381A", "#984C26", "#B06036", "#C67A4E", "#DA9A70"], 3, 0, 0.9, 0.35, 0.7),
    "negroT": Material(["#0C0B12", "#15141C", "#201E2A", "#2D2B3A", "#3D3B4E", "#514F66", "#6A6984", "#8C8CA8", "#B4B6CC"], 3, 0.1, 0.5, 0.5, 1.2),
    "hojaT": Material(["#1E341A", "#2C4C24", "#3E6A30", "#558A40", "#74A856", "#9AC47A"], 3, 0, 0.95, 0.4, 0.7),
    "maderaT": Material(["#24110A", "#3A1D10", "#532C18", "#6E3F23", "#8A5530", "#A46E42", "#BE8A5A"], 3, 0, 0.9, 0.6, 0.9),
    "losaT": Material(["#2E231D", "#403128", "#544235", "#6A5443", "#826954", "#9A7F66", "#B1967A", "#C8AF92"], 4, 0, 1.0, 0.6, 0.8),
    "duna": Material(["#7A5630", "#96703F", "#B08A52", "#C6A066", "#D8B67E", "#E8CD9C", "#F5E3BE"], 3, 0, 1.0, 0.45, 0.5),
    "gemaR": Material(["#4A0A18", "#7E1228", "#B0203C", "#DC3E58", "#F4748A", "#FFB4C0"], 2, 0.1, 0.35, 0.3, 1.3),
    "gemaV": Material(["#06382A", "#0C5C42", "#14865E", "#28B07E", "#62D6A6", "#B0F4D6"], 2, 0.1, 0.35, 0.3, 1.3),
    "gemaA": Material(["#0A1E5C", "#12348E", "#1E50BE", "#3C78E0", "#78A8F6", "#C0DAFF"], 2, 0.1, 0.35, 0.3, 1.3),
    "solT": Material(luz="#FFC45A", derrame=2, fuerza=0.4),
    "malditoT": Material(luz="#2CC858", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)

TABLA = {"k": ("tintaT", 0), "r": ("pielT", 0.4), "R": ("pielT", -1), "w": ("linoT", 0.4), "W": ("linoT", -1.4), "b": ("lapisT", 0), "B": ("lapisT", -2), "t": ("turqT", 0), "T": ("turqT", -2),
         "o": ("oroT", 0.6), "O": ("oroT", -1.4), "n": ("negroT", -1), "N": ("negroT", 1), "c": ("terraT", 0), "C": ("terraT", -2), "g": ("hojaT", 0), "G": ("hojaT", -1.4), "m": ("yesoT", 0),
         "M": ("yesoT", -1), "p": ("maderaT", 1), "a": ("arenaT", 0), "A": ("arenaT", -1.4), "f": ("oroT", 1.6), "F": ("oroT", 2.8)}
PINTURA = ("tintaT", "yesoT", "oroT", "lapisT", "turqT", "terraT", "linoT", "pielT", "negroT", "hojaT", "maderaT")
GI.SIN_SUELO = tuple(GI.SIN_SUELO) + ("SolAlado", "SolChico")
CUATRO_ = ("frente", "atras", "der", "izq")
_cubre_g = GI.cubrir


def _cubre_sin_encimar(R, O):
    """El de gigantes.py deja que los rectángulos se encimen; en lo redondo eso repite el dibujo muchas veces y llena la textura."""
    e = _cubre_g(R, O)
    if sum(h * w for _, _, h, w in e) > 1.3 * R.sum() + 48:
        return partir_min(R)
    return e


GI.cubrir = _cubre_sin_encimar
NJ = len(EG.JERO)


# ───────────── ayudas ─────────────
def pinta(P, q, a=0, b=0, sobre=None, voltea=None, dt=0.0, tabla=TABLA, seca=False):
    """Pasa un dibujo de letras a la piel: (a, b) = el centro de su orilla de abajo (en «arriba», su centro), en cubitos.
    Se voltea solo donde hace falta para que quien mira la cara lo vea al derecho."""
    D = q.letras() if isinstance(q, Dib) else np.asarray(q)
    if voltea is None:
        voltea = P.lado in ("frente", "der")
    if voltea:
        D = D[:, ::-1]
    A = D.T if P.eje == 1 else D[::-1].T
    M = np.zeros(P.n, np.uint8)
    a0 = int(round(a + P.c0[0] - A.shape[0] / 2))
    b0 = int(round(b + P.c0[1] - (A.shape[1] / 2 if P.eje == 1 else 0)))
    x0, y0, x1, y1 = max(0, a0), max(0, b0), min(P.n[0], a0 + A.shape[0]), min(P.n[1], b0 + A.shape[1])
    if x1 <= x0 or y1 <= y0:
        return M > 0
    M[x0:x1, y0:y1] = A[x0 - a0:x1 - a0, y0 - b0:y1 - b0]
    if sobre:
        M[~P.mats(*sobre)] = 0
    for c in np.unique(M):
        if c and not seca:
            mat, tono = tabla[chr(c)]
            P.mat(M == c, mat, tono + dt)
    return M > 0


def estrellitas(q, x0, y0, x1, y1, sem=1, paso=9, c="o"):
    """Cielo pintado: estrellas de cinco puntas, como las de las tumbas, y puntitos, en tresbolillo."""
    r = np.random.default_rng(sem)
    for j, y in enumerate(range(int(y0) + 3, int(y1) - 2, max(4, int(paso * 0.6)))):
        for x in range(int(x0) + 3 + (j % 2) * (paso // 2), int(x1) - 2, paso):
            if r.random() < 0.8:
                q.sello("..o..\nooooo\n.ooo.\n.o.o." if r.random() < 0.4 else "o", x - 2, y - 2)
    return q


def bloques(q, x0, y0, x1, y1, largo=6, colores="bwcwtw", vertical=False, corre=0):
    """La orilla de cuadritos de colores que enmarca las pinturas egipcias."""
    q.rec("k", x0, y0, x1, y1)
    n = (y1 - y0 if vertical else x1 - x0)
    i = 0
    for s in range(-corre, int(n), largo):
        c = colores[i % len(colores)]
        i += 1
        a, b = max(0, s), min(n, s + largo - 1)
        if b <= a:
            continue
        if vertical:
            q.rec(c, x0, y0 + a, x1, y0 + b)
        else:
            q.rec(c, x0 + a, y0, x0 + b, y1)
    return q


def glifo(q, i, x, y, c="k"):
    """Un jeroglífico de 5×5 con su esquina de abajo a la izquierda en (x, y)."""
    D = jero(i)
    for v in range(5):
        for u in range(5):
            if D[v, u]:
                q.rec(c, x + u, y + 4 - v, x + u + 1, y + 5 - v)
    return q


def columna_glifos(q, x, y0, y1, sem=1, c="k", colores=None):
    """Columna de jeroglíficos entre dos rayas (9 de ancho desde x)."""
    r = np.random.default_rng(sem)
    q.rec("k", x, y0, x + 1, y1)
    q.rec("k", x + 8, y0, x + 9, y1)
    y, i = y1 - 7, int(r.integers(NJ))
    while y >= y0 + 1:
        i = (i + int(r.integers(1, NJ - 1))) % NJ
        glifo(q, i, x + 2, y, colores[int(r.integers(len(colores)))] if colores else c)
        y -= 7
    return q


def desgasta(L, lado="frente", lleno=0.16, grietas=3, celda=15, zona=None, abajo="arenaT"):
    """La pintura vieja: pedazos de yeso que se cayeron (se ve la piedra, con su orilla clara), grietas y polvo al pie."""
    P, r = L.piel(lado), L.r
    a = ruido3((*P.n, 1), celda, int(r.integers(1 << 30)))[..., 0] * 0.75 + ruido3((*P.n, 1), 5, int(r.integers(1 << 30)))[..., 0] * 0.25
    a = np.repeat(np.repeat(a[::2, ::2], 2, 0), 2, 1)[:P.n[0], :P.n[1]]
    M = a > np.quantile(a[P.ok], 1 - lleno)
    n = sum(np.roll(np.roll(M.astype(int), x, 0), y, 1) for x in (-1, 0, 1) for y in (-1, 0, 1))
    M = (n >= 5) & P.mats(*PINTURA)
    if zona is not None:
        M &= zona
    dentro = ~dilata(~M)
    P.mat(M, abajo, np.where(dentro, -0.7, -2.2).astype(np.float32))
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]                                             # canto claro del yeso, abajo de cada hueco
    P.tono(S & ~M, 1.2)
    for _ in range(grietas):
        grieta(P, r, int(r.integers(-P.c0[0] + 6, P.n[0] - P.c0[0] - 6)), int(r.integers(P.n[1] // 3, P.n[1] - P.c0[1] - 2)), int(r.integers(10, 26)), r.uniform(-0.6, 0.6), hondo=-2.4)
    return M


def polvillo(L, alto=8, fuerza=1.6, lados=("frente",)):
    """Todo se oscurece hacia el piso."""
    for lado in lados:
        P = L.piel(lado)
        T = np.zeros(P.n, np.float32)
        for k in range(alto):
            T[:, min(P.n[1] - 1, P.c0[1] + k)] = -fuerza * (1 - k / alto)
        P.tono(P.ok, T)


def arenisca(L, alto=(7, 11), ancho=(14, 26), lados=CUATRO_, tapa=True, mug=6, grietas=1, mats=("arenaT",)):
    r = L.r
    for lado in lados:
        P = L.piel(lado)
        sillares(P, r, alto, ancho, mats, var=(-1.0, -0.5, 0, 0, 0.5, 0.9))
        T = np.zeros(P.n, np.float32)
        for k in range(mug):
            T[:, min(P.n[1] - 1, P.c0[1] + k)] = -1.2 * (1 - k / mug)
        P.tono(P.mats(*mats), T)
        for _ in range(grietas):
            grieta(P, r, int(r.integers(-P.c0[0] + 4, max(-P.c0[0] + 5, P.n[0] - P.c0[0] - 4))), int(r.integers(P.n[1] // 3, max(P.n[1] // 3 + 1, P.n[1] - P.c0[1] - 2))), int(r.integers(10, 26)), r.uniform(-0.5, 0.5))
    if tapa:
        sillares(L.piel("arriba"), r, 14, (12, 24), mats, fuerza=0.8)


def raya(P, b0, b1, mat, tono=0.0, sobre=None, a0=-1000, a1=1000):
    M = P.rect(a0, b0, a1, b1)
    if sobre:
        M &= P.mats(*sobre)
    P.mat(M, mat, tono)
    return M


def plumas(P, M, colores=(("lapisT", 0), ("turqT", 0), ("terraT", 0)), ancho=6, alto=8, borde=("oroT", 0.4)):
    """Plumas en escama, como las de los ataúdes de los reyes: hileras a tresbolillo, cada pluma con su orilla de oro."""
    a, b = plano(P)
    fila = np.floor(b / alto).astype(int)
    x = a + (fila % 2) * (ancho / 2)
    col = np.floor(x / ancho).astype(int)
    u, v = x - col * ancho, b - fila * alto                          # v = 0 abajo de cada pluma
    punta = np.abs(u - ancho / 2 + 0.5) > ancho / 2 - 0.6 - np.maximum(0, 2 - v)     # orilla redondeada abajo
    raya_ = (np.abs(u - ancho / 2 + 0.5) < 0.6) & (v > 2)
    for i, (m, t) in enumerate(colores):
        P.mat(M & (fila % len(colores) == i), m, t)
    P.tono(M & raya_, 1.4)
    P.mat(M & (punta | (v < 1)), *borde)
    P.tono(M & (v >= alto - 1), -1.6)


# ───────────── muros pintados (17 × 30.5): lo que se ve alrededor de toda la sala ─────────────
MW, MH = 68, 122


def muro_base(escena, sem, MW=68):
    """Zócalo de colores, escena, cuadritos y cielo. La escena se dibuja de y = 18 a 104."""
    q = Dib(MW, MH)
    q.rec("m", 0, 0, MW, MH)
    q.rec("k", 0, 0, MW, 3)
    x = 0
    while x < MW:
        for c, w in (("b", 2), ("w", 1), ("o", 2), ("k", 1), ("c", 5), ("k", 1), ("o", 2), ("w", 1), ("b", 2)):
            q.rec(c, x, 3, min(MW, x + w), 13)
            x += w
    q.rec("k", 0, 13, MW, 14).rec("o", 0, 14, MW, 17).rec("O", 0, 14, MW, 15).rec("k", 0, 17, MW, 18)
    q.rec("k", 0, 103, MW, 104)
    bloques(q, 0, 104, MW, 108, 6)
    q.rec("k", 0, 108, MW, 109).rec("B", 0, 109, MW, MH)
    estrellitas(q, 0, 109, MW, MH, sem, 10)
    escena(q)
    bloques(q, 0, 18, 4, 103, 6, vertical=True)
    bloques(q, MW - 4, 18, MW, 103, 6, vertical=True)
    q.rec("k", 4, 18, 5, 103).rec("k", MW - 5, 18, MW - 4, 103)
    return q


def muro_t(escena, sem, lleno=0.13, MW=68):
    def f():
        L = Zs(MW / 4, 30.5, 1.0, sem, m=0)
        L.B(-MW / 8, 0, -0.5, MW / 8, 30.5, 0, "yesoT")
        pinta(L.piel("frente"), muro_base(escena, sem, MW), 0, 0)
        F = Dib(MW, MH)
        escena(F)                                                     # lo que se vino abajo es el fondo: a los personajes casi no les pasó nada
        desgasta(L, lleno=lleno, zona=~dilata(pinta(L.piel("frente"), F, 0, 0, seca=True), 2))
        polvillo(L, 10, 2.0)
        for lado in ("atras", "arriba", "abajo"):                     # los costados se quedan: una malla sin grosor no se puede subir
            sin_caras(L, lado)
        return [P4(L)]
    return f


def escena_dios(cab, piel, falda, brazos, sem, mujer=False, h=70):
    def f(q):
        fig, cx = figura(h, cab, piel=piel, falda=falda, brazos=brazos, mujer=mujer)
        q.pega(fig, 25 - cx, 18, contorno=None)
        columna_glifos(q, 52, 60, 101, sem, colores="kkbc")
        if brazos in ("ofrenda", "alza"):                             # mesa de ofrendas con lotos
            q.rec("p", 52, 20, 54, 32).rec("p", 47, 32, 59, 34).rec("k", 47, 31, 59, 32)
            for x in (49, 53, 57):
                flor(q, x, 34, 2.2)
        else:                                                         # lotos que crecen
            for x, a in ((53, 14), (57, 20), (61, 12)):
                q.lin("g", (x, 18), (x, 18 + a))
                flor(q, x, 18 + a, 1.9)
    return f


def escena_papiros(sem):
    """Papiros altos entre dos columnas de jeroglíficos (para los tramos angostos)."""
    def f(q):
        W = q.w
        if W > 40:
            for x, a in ((W / 2 - 8, 52), (W / 2 + 8, 58), (W / 2, 70)):
                papiro(q, x, 18, a, 3.0)
            columna_glifos(q, 6, 56, 101, sem, colores="kkbc")
            columna_glifos(q, W - 15, 56, 101, sem + 1, colores="kkbc")
        else:
            columna_glifos(q, W // 2 - 4, 20, 101, sem, colores="kkbc")
    return f


def otro_lado(escena):
    """La misma escena, mirando al otro lado (los jeroglíficos también se voltean, como en las tumbas de verdad)."""
    def f(q):
        F = Dib(q.w, q.h)
        escena(F)
        a, b = np.array(q.im), np.array(F.im)[:, ::-1]
        a[b > 0] = b[b > 0]
        q.pone(a)
    return f


def escena_barca(q):
    q.pega(barca(58, 40), 5, 64, contorno=None)


def escena_alas(q):
    L = Dib(MW, 44)
    alas(L, 34, 25, 28, 3.2, 1)
    alas(L, 34, 25, 28, 3.2, -1)
    escarabajo(L, 34, 17, 2.5, patas=1)
    q.pega(L, 0, 65, contorno=None)


def escena_nicho(q):
    """Nicho azul de noche para un ataúd de pie, entre dos papiros, con ojos de Horus arriba."""
    q.rec("k", 14, 18, 54, 90).rec("o", 15, 18, 53, 89).rec("O", 17, 18, 51, 87).rec("B", 18, 18, 50, 86)
    estrellitas(q, 18, 24, 50, 86, 5, 8)
    for x, s in ((9, 1), (59, -1)):
        papiro(q, x, 18, 44, 3.2)
        q.lin("G", (x + s * 2, 18), (x + s * 2, 44))
        flor(q, x + s * 2, 44, 1.7)
    ojo(q, 18, 95, 1.7)
    E = Dib(MW, MH)
    ojo(E, 18, 95, 1.7)
    a = np.array(E.im)[:, ::-1]
    b = np.array(q.im)
    b[a > 0] = a[a > 0]
    q.pone(b)


def friso():
    """Lo alto del muro (17 × 13.7, de y = 30.4 a 44): cobras de oro sobre lapislázuli y, encima, la noche pintada."""
    W, H = MW, 55
    q = Dib(W, H)
    q.rec("B", 0, 0, W, H)
    q.rec("o", 0, 0, W, 5).rec("O", 0, 0, W, 1).rec("k", 0, 5, W, 6)
    q.rec("b", 0, 6, W, 23)
    for i in range(6):
        x = 6 + i * 11.4
        cobra(q, x, 6, 2.5, 1)
        q.ova("k", x + 1.5, 20.6, 2.3).ova("c", x + 1.5, 20.6, 1.5)
    q.rec("k", 0, 23, W, 24)
    bloques(q, 0, 24, W, 28, 6, "cwtwow")
    q.rec("k", 0, 28, W, 29)
    estrellitas(q, 0, 29, W, H, 3, 10)
    L = Zs(17, 13.75, 3, 5, m=0)
    L.B(-8.5, 0, -0.5, 8.5, 13.75, 0, "lapisT")
    L.B(-8.5, 0, -1.25, 8.5, 1.25, 0, "oroT")
    L.B(-8.5, 5.75, -1.0, 8.5, 7.25, 0, "terraT")
    pinta(L.piel("frente"), q, 0, 0)
    P = L.piel("abajo")
    P.mat(P.ok, "oroT", -1.5)
    desgasta(L, lleno=0.05, grietas=2)
    for lado in ("atras", "der", "izq", "arriba"):
        sin_caras(L, lado)
    return [P4(L)]


def capitel_t(L, y0, w0, pasos, alto=1.0, sale=0.25, fondo=None, mat="turqT"):
    """Capitel de papiro abierto: escalones que se van ensanchando. fondo = None: cuadrado; si no, pegado al muro."""
    for i in range(pasos):
        w = w0 + i * sale
        L.B(-w, y0 + i * alto, -w, w, y0 + (i + 1) * alto, w if fondo is None else fondo, mat)


def petalos(P, M):
    """Pétalos de colores (rayas verticales) para capiteles y cornisas."""
    a, _ = plano(P)
    c = np.floor((a + 200) / 2).astype(int) % 6
    for i, (m, d) in enumerate((("lapisT", 0), ("linoT", 0), ("terraT", 0), ("oroT", 0), ("turqT", 0), ("linoT", 0))):
        P.mat(M & (c == i), m, d)
    P.tono(M & (np.floor(a + 200).astype(int) % 2 == 1), -0.9)


def aros(P, y, sobre, orden=("terraT", "linoT", "lapisT", "oroT", "terraT")):
    """Cinta de aros de colores desde la altura y (cubitos)."""
    for m in orden:
        g = 1 if m == "linoT" else 2
        raya(P, y, y + g, m, 0.3 if m == "oroT" else 0, sobre=sobre)
        y += g
    return y


def pilastra():
    """Media columna de arenisca que tapa la unión de dos muros (3.5 × 44 × 1.75)."""
    L = Zs(4, 44.1, 4, 6, m=0)
    L.B(-1.25, 0, -1.0, 1.25, 44, 0, "arenaT")
    L.B(-1.75, 0, -1.25, 1.75, 1.5, 0, "arenaT")
    capitel_t(L, 34.5, 1.25, 3, 1.25, 0.25, 0)
    L.B(-1.5, 38.25, -1.5, 1.5, 39.5, 0, "arenaT")
    P = L.piel("frente")
    q = Dib(9, 100)
    columna_glifos(q, 0, 0, 100, 61, colores="kkbc")
    pinta(P, q, 0, 24, sobre=("arenaT",))
    for lado in ("frente", "der", "izq"):
        P = L.piel(lado)
        P.tono(P.mats("arenaT"), 0.6)
        aros(P, 126, ("arenaT", "tintaT", "lapisT", "terraT"))
        aros(P, 12, ("arenaT",))
        petalos(P, P.mats("turqT"))
        P.mat(P.rect(-100, 153, 100, 158) & P.mats("arenaT"), "oroT", 0.5)
        P.mat(P.rect(-100, 4, 100, 6) & P.mats("arenaT"), "oroT", 0)
    sin_caras(L, "atras", "arriba", "abajo")
    desgasta(L, lleno=0.05, grietas=2)
    filos(L, ("arenaT", "oroT"), lados=("frente", "der", "izq"), luz=0.6, sombra=0.8, canto=0.8)
    polvillo(L, 10, 1.6, ("frente", "der", "izq"))
    return [P4(L)]


# ───────────── puertas falsas (13.4 × 16.6): todas iguales por fuera, para que la hueca no se delate ─────────────
def puerta(tipo):
    def f():
        L = Zs(14, 16.75, 4, 21 if tipo == "sol" else 22, m=0)
        G = L.gemelo(0.3)
        hoja_, marco_ = ("terraT", "lapisT") if tipo == "sol" else ("lapisT", "terraT")
        L.B(-6.75, 0, -1.0, 6.75, 14.25, 0, "yesoT")                  # jambas
        L.B(-5.0, 0, -1.25, 5.0, 13.25, 0, marco_)                    # marco de en medio
        L.B(-4.25, 0, -1.5, 4.25, 12.5, 0, "oroT")
        L.Q(-3.75, 0, -1.5, 3.75, 12.0, -0.75)
        L.B(-3.75, 0, -0.75, 3.75, 12.0, 0, hoja_)                    # la hoja, metida
        L.B(-6.75, 14.25, -1.25, 6.75, 14.75, 0, "oroT")              # bocel
        L.B(-6.5, 14.75, -1.0, 6.5, 15.5, 0, "lapisT")                # cornisa que se abre
        L.B(-6.75, 15.5, -1.5, 6.75, 16.25, 0, "lapisT")
        L.B(-7.0, 16.25, -1.75, 7.0, 16.75, 0, "oroT")
        P = L.piel("frente")
        q = Dib(54, 57)
        for s in (0, 1):
            columna_glifos(q, 0 if s == 0 else 45, 0, 57, 31 + s, colores="kbck")
        pinta(P, q, 0, 0, sobre=("yesoT",))
        a, b = plano(P)
        c = np.floor((a + 200) / 3).astype(int) % 4                    # la cornisa, de palmetas de colores
        M = P.rect(-100, 59, 100, 65) & P.mats("lapisT")
        for i, m in enumerate(("lapisT", "linoT", "terraT", "turqT")):
            P.mat(M & (c == i), m, 0)
        P.tono(M & (np.round(a + 200) % 3 == 0), -1.8)
        M = P.mats(marco_) & P.rect(-20, 0, 20, 53) & ~P.rect(-17, 0, 17, 50)      # el marco: cuadritos
        P.mat(M & (np.floor((b + 200) / 4).astype(int) % 3 == 0), "linoT", 0)
        P.mat(M & (np.floor((b + 200) / 4).astype(int) % 3 == 1), "turqT", 0)
        q = Dib(30, 48)
        if tipo == "sol":
            escarabajo(q, 15, 17, 3.1, sol="o")
            for x0 in (1, 27):
                q.rec("o", x0, 0, x0 + 2, 48)
            q.rec("o", 0, 1, 30, 3).rec("o", 0, 44, 30, 46)
        else:                                                         # cartucho con un halcón
            C_ = Dib(30, 48)
            C_.ova("o", 14.5, 12, 10, 10).ova("o", 14.5, 34, 10, 10).rec("o", 5, 12, 25, 34)
            C_.ova("B", 14.5, 12, 8, 8).ova("B", 14.5, 34, 8, 8).rec("B", 7, 12, 23, 34)
            q.pega(C_)
            q.rec("o", 4, 0, 26, 2)
            cabeza(q, "halcon", 13.5, 18, 4.0)
            glifo(q, 8, 12, 6, "o")
            for x0 in (0, 28):
                q.rec("o", x0, 0, x0 + 2, 48)
        pinta(P, q, 0, 0, sobre=(hoja_,))
        P.tono(P.rect(0, 0, 1, 48) & P.mats(hoja_), -2.5)               # la rendija entre las dos hojas
        if tipo == "sol":                                             # el sol que levanta el escarabajo
            M = P.pon(np.array([[(u - 3.5) ** 2 + (v - 3.5) ** 2 < 14.5 for u in range(8)] for v in range(8)]), 0, 33.5)
            P.luz(G, M, "solT", surco=0)
        desgasta(L, lleno=0.07, grietas=3)
        filos(L, ("yesoT", "oroT"), lados=("frente",), luz=0.8, sombra=0.8, canto=0.8)
        polvillo(L, 8, 1.8)
        sin_caras(L, "abajo")
        return [P4(L), P4(G)]
    return f


# ───────────── ataúdes con forma de rey ─────────────
# media cara (de la orilla a la nariz, de arriba a abajo). f oro, F claro, d oscuro, k línea, w blanco, i pupila, l labio, b azul
CARA = """
ffffffffffffff
fffffffffffFFF
fffffffffffFFF
fffbbbbbbbffFF
ffbbbbbbbbbffF
fbbffffffbbffF
fffffffffffffF
ffffkkkkkkffdF
bbkkkwwwwkkfdF
fbbkwwkkwwkfdF
fffkkwkkwkkfdF
ffffkkkkkkffdF
fffffbbbbfffdF
ffffffffffffdF
ffffffffffffdF
fffffffffffddF
ffffffffffddFF
fffffffffddFFF
fffffffffdkFFF
ffffffffffddkF
dfffffffffffff
dffffffffflCCC
ddfffffffllkkk
.ddfffffflllll
..dddfffffflll
...ddddfffffff
....dddddddddd
"""
CARITA = """
fffffffF
ffbbbbfF
fffffffF
bkkkkkfd
ffkwkwfd
fffkkffd
ffffffFd
dfffffFk
dffffclC
.dffffcc
..dddddd
"""
TABLA_CARA = {"f": ("oroT", 1.2), "F": ("oroT", 2.2), "d": ("oroT", -0.6), "k": ("negroT", -2), "w": ("linoT", 1), "l": ("terraT", 0.6), "C": ("terraT", -1.4), "c": ("terraT", 0), "b": ("lapisT", -0.6)}


def cara_rey(chica=False):
    f = (CARITA if chica else CARA).strip("\n").split("\n")
    return np.array([[ord(c) if c != "." else 0 for c in x + x[::-1]] for x in f], np.uint8)


# tramos del cuerpo: y0, y1, medio ancho, fondo (studs de la tapa grande)
TRAMOS = ((0, 3.5, 5.5, 7.5), (3.5, 4.5, 5.0, 6.5), (4.5, 9.0, 4.75, 4.5), (9.0, 13.0, 5.25, 5.0), (13.0, 16.5, 6.0, 5.0), (16.5, 21.0, 7.5, 5.0), (21.0, 25.0, 8.0, 4.5), (25.0, 26.5, 7.0, 4.0))


def bulto_rey(L, k=1.0):
    """El cuerpo por tramos de frente plano y cantos en escalón; cabeza con nemes, barba, brazos y bastones."""
    B = lambda x0, y0, z0, x1, y1, z1, m, t=0.0: L.B(x0 * k, y0 * k, z0 * k, x1 * k, y1 * k, z1 * k, m, t)
    for y0, y1, w, d in TRAMOS:
        B(-w, y0, -(d - 1.5), w, y1, 0, "lapisT")
        B(-(w - 1.0), y0, -d, w - 1.0, y1, 0, "lapisT")
    for s in (-1, 1):                                                 # antebrazos que suben al centro, puños y mangas
        for i in range(5):
            B(s * (7.5 - i), 15.5 + i * 0.5, -6.0, s * (6.5 - i), 18.0 + i * 0.5, -4, "oroT", 0.8)
        B(s * 6.5, 15.5, -5.5, s * 8.25, 21.0, -1.5, "oroT", 0.6)
        B(s * 0.5, 17.5, -7.0, s * 3.0, 20.5, -4, "oroT", 1.4)
    for s in (-1, 1):
        B(s * 2.0, 20.5, -6.25, s * 5.0, 27.0, -3, "lapisT")           # las caídas del nemes
        for y0, y1, w in ((26.5, 29.0, 7.25), (29.0, 31.0, 6.75), (31.0, 33.0, 6.0), (33.0, 34.5, 5.25)):
            B(s * 3.0, y0, -4.5, s * w, y1, -1, "lapisT")
    B(-4.75, 34.5, -6.0, 4.75, 36.0, -1, "lapisT")
    B(-3.75, 36.0, -5.0, 3.75, 37.0, -1.5, "lapisT")
    B(-3.5, 27.25, -7.0, 3.5, 34.0, -2, "oroT", 1.2)                    # cara
    B(-2.75, 26.75, -6.75, 2.75, 27.25, -3, "oroT", 1.2)
    B(-4.0, 34.0, -7.0, 4.0, 35.0, -2, "oroT", 0.4)                    # diadema


def paint_cuerpo(L, k, ancho, alto, cintas, sem):
    """Plumas, franja de jeroglíficos, cintas de oro, pies y nemes a rayas."""
    P = L.piel("frente")
    a, b = AB(P)
    M = P.mats("lapisT") & (b > 3.5 * k) & (b < 16.5 * k)
    plumas(P, M, ancho=ancho, alto=alto)
    w = 13 if k == 1 else 9
    y0, y1 = int(3.5 * k * 4), int(17.5 * k * 4)
    q = Dib(w, y1 - y0)
    q.rec("k", 0, 0, w, q.h).rec("m", 1, 0, w - 1, q.h)
    g = Dib(9, q.h)
    columna_glifos(g, 0, 0, q.h, sem, colores="kbcT")
    q.pega(g, (w - 9) // 2, 0, contorno=None)
    for y in cintas:
        M = P.rect(-100, int(y * 4), 100, int(y * 4) + (5 if k == 1 else 3)) & P.ok & (b < 16.5 * k) & (b > 3.5 * k)
        P.mat(M, "oroT", 0.4)
        if k == 1:
            P.mat(M & (np.floor((plano(P)[0] + 200) / 3).astype(int) % 3 == 0) & P.rect(-100, int(y * 4) + 1, 100, int(y * 4) + 4), "terraT", 0)
    pinta(P, q, 0, y0, sobre=("lapisT", "turqT", "terraT", "oroT", "linoT") if k == 1 else None)
    M = P.ok & (b < 4.5 * k)                                          # pies
    P.mat(M, "oroT", 0.4)
    P.mat(M & (b < 0.75 * k + 0.01), "lapisT", 0)
    P.mat(P.rect(-100, int(13 * k), 100, int(13 * k) + 2) & M, "terraT", 0)
    if k == 1:
        for s in (-1, 1):
            for i in range(4):
                P.tono(P.rect(s * (6 + i * 3), 4, s * (6 + i * 3) + 1, 11) & M, -2.2)
    d = np.hypot(a, (b - 27.0 * k))                                    # collar ancho
    M = P.mats("lapisT") & (b > 17.0 * k) & (b < 26.5 * k) & ~((np.abs(a) < 5.05 * k) & (b > 20.4 * k))
    g = 0.75 if k == 1 else 0.5
    for i, m in enumerate(("oroT", "turqT", "terraT", "lapisT", "oroT", "turqT", "linoT", "terraT", "lapisT", "oroT", "turqT")):
        P.mat(M & (d > (3.5 * k) + i * g) & (d <= (3.5 * k) + (i + 1) * g), m, 0)
    for lado in CUATRO_:                                              # nemes a rayas
        R = L.piel(lado)
        ra, rb = AB(R)
        gr = 1.0 if k == 1 else 0.5
        M = R.mats("lapisT") & (rb > (20.4 if lado == "frente" else 26.4) * k)
        if lado == "frente":
            M &= (rb > 26.4 * k) | (np.abs(ra) < 5.05 * k)
        R.mat(M & (np.floor(rb / gr + 0.01).astype(int) % 2 == 0), "oroT", 0.8)
    for lado in ("der", "izq", "atras"):
        R = L.piel(lado)
        ra, rb = AB(R)
        plumas(R, R.mats("lapisT") & (rb > 4.4 * k) & (rb < 21 * k), ancho=ancho, alto=alto)
        R.mat(R.ok & (rb < 4.5 * k) & R.mats("lapisT"), "oroT", 0)


def tapa_faraon():
    """La tapa colosal (16.5 × 40 × 8): el rey de oro y lapislázuli con su cayado y su látigo. Espalda en z = 0."""
    L = Zs(18, 41, 20, 31, m=0)
    G = L.gemelo(0.35)
    bulto_rey(L)
    L.B(-0.75, 29.0, -7.5, 0.75, 31.25, -7.0, "oroT", 2.0)             # nariz
    L.B(-1.0, 28.75, -7.75, 1.0, 29.75, -7.0, "oroT", 2.0)
    L.B(-0.75, 21.5, -7.25, 0.75, 26.75, -5, "lapisT")                 # barba
    L.B(-1.0, 20.75, -7.25, 1.0, 21.5, -5, "oroT")
    for y0, y1, w, z in ((35.0, 37.0, 0.75, 7.5), (37.0, 39.0, 1.25, 7.25), (39.0, 40.0, 0.75, 8.0)):       # la cobra
        L.B(-w, y0, -z, w, y1, -4.5, "oroT", 0.6)
    paint_cuerpo(L, 1.0, 8, 10, (7.0, 12.0), 41)
    P = L.piel("frente")
    a, b = AB(P)
    M = P.rect(-3, 86, 3, 107) & P.mats("lapisT")                     # la barba trenzada
    P.tono(M & (np.floor(b * 2).astype(int) % 2 == 0), -1.8)
    # cayado (izquierda de quien mira) y látigo (derecha), en relieve pintado: salen de los puños hacia los hombros
    for s in (-1, 1):
        for i in range(30):
            x, y = s * (7 + i * 0.75), 80 + i
            M = P.rect(round(x) - 2, y, round(x) + 2, y + 1) & P.ok & ~P.mats("linoT")
            M &= ~((np.abs(a) < 5.05) & (b > 26.7))
            P.mat(M, "oroT" if (i // 4) % 2 else "lapisT", 0.8)
            P.tono(P.rect(round(x) + (2 if s > 0 else -3), y, round(x) + (3 if s > 0 else -2), y + 1), -1.6)
    for s in (-1, 1):                                                 # pulseras
        for i, m in enumerate(("lapisT", "terraT", "turqT")):
            M = (np.abs(a - s * (4.0 + i * 0.75)) < 0.3) & P.mats("oroT") & (b > 15.0) & (b < 20.4)
            P.mat(M, m, 0.3)
        for i in range(3):                                            # dedos
            P.tono(P.rect(s * 2 if s > 0 else -12, 73 + i * 3, 12 if s > 0 else -2, 74 + i * 3) & P.mats("oroT"), -2.2)
    pinta(P, cara_rey(), 0, 109, tabla=TABLA_CARA, sobre=("oroT",))
    for x in range(-15, 16, 6):                                       # piedras de la diadema
        P.mat(P.rect(x, 137, x + 3, 139) & ~P.rect(-3, 0, 3, 200), "terraT" if (x // 6) % 2 else "turqT", 0)
    for s in (-1, 1):                                                 # ojos malditos
        P.luz(G, P.rect(s * 6.5 - 1.5, 125, s * 6.5 + 0.5, 127), "malditoT", surco=0)
    P.mat(P.rect(-2, 149, 2, 154) & P.mats("oroT"), "lapisT", 0)
    P.mat(P.rect(-3, 157, -1, 159) | P.rect(1, 157, 3, 159), "terraT", -1)
    for lado in CUATRO_:
        R, r = L.piel(lado), L.r
        for _ in range(2):
            grieta(R, r, int(r.integers(-14, 14)), int(r.integers(40, 140)), int(r.integers(14, 30)), r.uniform(-0.6, 0.6), hondo=-2.2)
    filos(L, lados=CUATRO_, luz=0.6, sombra=0.9, canto=0.8)
    polvillo(L, 8, 1.6, CUATRO_)
    L.sin_piso()
    return [P4(L), P4(G)]


def rey_chico(sem):
    L = Zs(9, 19, 9, sem, m=0)
    bulto_rey(L, 0.5)
    L.B(-0.25, 14.5, -3.75, 0.25, 15.5, -3.5, "oroT", 2)
    L.B(-0.5, 10.5, -3.75, 0.5, 13.25, -2.5, "lapisT")
    L.B(-0.5, 17.5, -3.75, 0.5, 19.0, -2.5, "oroT", 0.8)
    paint_cuerpo(L, 0.5, 6, 6, (4.0, 6.5), 47)
    P = L.piel("frente")
    a, b = AB(P)
    for s in (-1, 1):
        for i in range(12):
            x, y = s * (4 + i * 0.75), 41 + i
            P.mat(P.rect(round(x) - 1, y, round(x) + 1, y + 1) & P.ok & (b < 13.2), "oroT" if (i // 2) % 2 else "lapisT", 0.8)
        P.mat((np.abs(a - s * 2.1) < 0.3) & P.mats("oroT") & (b > 7.5) & (b < 10.2), "lapisT", 0.3)
    pinta(P, cara_rey(True), 0, 55, tabla=TABLA_CARA, sobre=("oroT",))
    return L


def ataud_pie():
    """Ataúd de pie junto al muro (8.25 × 19 × 3.75). Espalda en z = 0."""
    L = rey_chico(33)
    filos(L, lados=("frente", "der", "izq"), luz=0.6, sombra=0.8, canto=0.7)
    polvillo(L, 6, 1.6, ("frente", "der", "izq"))
    sin_caras(L, "atras", "abajo")
    return [P4(L)]


# ───────────── pilares con estatua (la sala tiene ocho) ─────────────
def redondo(L, r0, y0, y1, mat, tono=0.0, r1=None, en=(0, 0), paso=0.5):
    """Tambor de escalones (r0 abajo, r1 arriba)."""
    x, y, z = L.xyz(paso)
    y = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None] / L.f
    f = np.clip((y - y0) / max(1e-6, y1 - y0), 0, 1)
    r = r0 + ((r0 if r1 is None else r1) - r0) * f
    L.forma(((x - en[0]) ** 2 + (z - en[1]) ** 2 <= r * r) & (y > y0) & (y < y1), mat, tono)


def carbones_t(L, r, y, en=(0, 0)):
    """Brasas apagadas dentro de un tazón (la llama la pone el juego)."""
    q = L.r
    for i in range(int(r * 6)):
        a, d = q.uniform(0, 6.3), q.uniform(0, 0.75) * r
        s, h = q.uniform(0.3, 0.6), q.uniform(0.25, 0.75)
        L.B(en[0] + d * math.cos(a) - s, y, en[1] + d * math.sin(a) - s, en[0] + d * math.cos(a) + s, y + h, en[1] + d * math.sin(a) + s, "carbonG", float(q.uniform(-1, 4)))


def basa_t():
    """Pie de pilar con su tazón de fuego (7.5 × 4.5 × 11.25; el tazón en z = +5)."""
    L = Zs(8, 5.5, 16, 51, m=0)
    for y0, y1, s in ((0, 0.75, 0), (0.75, 2.25, 0.25), (2.25, 3.0, 0)):
        L.B(-3.75 + s, y0, -3.75 + s, 3.75 - s, y1, 7.5 - s, "arenaT")
    arenisca(L, 12, (12, 20), grietas=1, mug=4)
    for lado in CUATRO_:
        P = L.piel(lado)
        q = Dib(60, 6)
        bloques(q, 0, 1, 60, 5, 5, "bwcwto")
        q.rec("k", 0, 0, 60, 1).rec("k", 0, 5, 60, 6)
        pinta(P, q, 7 if P.eje == 0 else 0, 3, sobre=("arenaT",))
        raya(P, 9, 10, "oroT", 0.4, sobre=("arenaT",))
    redondo(L, 1.5, 3.0, 3.5, "oroT", -1, en=(0, 5))
    redondo(L, 2.0, 3.5, 4.0, "oroT", 0, en=(0, 5))
    redondo(L, 2.5, 4.0, 4.75, "oroT", 0, en=(0, 5))
    x, y, z = L.xyz(0.5)
    yy = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None] / L.f
    L.forma((x ** 2 + (z - 5) ** 2 < 3.6) & (yy > 4.25) & (yy < 4.75), None)
    carbones_t(L, 1.9, 4.25, (0, 5))
    for lado in CUATRO_:
        P = L.piel(lado)
        raya(P, 14, 16, "lapisT", 0, sobre=("oroT",))
        a, _ = plano(P)
        P.mat(P.rect(-100, 16, 100, 18) & P.mats("oroT") & (np.floor(a + 200).astype(int) % 4 == 0), "terraT", 0)
    P = L.piel("arriba")
    tapete(P, L.r, 0.5, 9, "duna", ("arenaT",))
    filos(L, ("arenaT", "oroT"), luz=0.7, sombra=0.8, canto=0.9)
    L.sin_piso()
    return [P4(L)]


def cabeza_rey_e(L, y, z, k=1.0):
    """Cabeza de estatua (3 × 3.5): cara, nemes a rayas y corona blanca con cobra. y = barbilla; z = el frente de la cara."""
    B = L.B
    B(-1.5, y, z, 1.5, y + 3.25, z + 2, "oroT", 1.2)
    for s in (-1, 1):
        B(s * 1.25, y - 2.5, z + 0.25, s * 2.5, y + 1.0, z + 2, "lapisT")
        B(s * 1.5, y + 0.0, z + 0.75, s * 3.0, y + 2.0, z + 2.5, "lapisT")
        B(s * 1.5, y + 2.0, z + 0.75, s * 2.5, y + 3.25, z + 2.5, "lapisT")
    B(-2.0, y + 3.25, z + 0.25, 2.0, y + 4.0, z + 2.5, "lapisT")
    B(-0.25, y + 1.0, z - 0.25, 0.25, y + 2.0, z, "oroT", 2)
    B(-0.5, y - 2.0, z - 0.25, 0.5, y, z + 1, "lapisT")


def estatua(L, cual, zf=-3.5):
    """Coloso de pie pegado al pilar, con los brazos cruzados (mira a −Z). De y = 3 a 33."""
    ropa = "linoT" if cual == "rey" else "negroT"
    carne = "oroT" if cual == "rey" else "negroT"
    B = L.B
    for y0, y1, w, z in ((3, 4, 1.75, -4.0), (4, 9, 1.5, zf + 0.25), (9, 13, 1.75, zf), (13, 17, 2.0, zf), (17, 22.5, 2.75, zf)):
        B(-w, y0, z, w, y1, -2, ropa)
        B(-w + 0.5, y0, z - 0.25, w - 0.5, y1, -2, ropa)
    for s in (-1, 1):
        for i in range(4):                                            # antebrazos y puños
            B(s * (3.0 - i * 0.75), 16.5 + i * 0.5, zf - 0.75, s * (2.25 - i * 0.75), 18.0 + i * 0.5, -2, carne, 0.8)
        B(s * 2.5, 16.5, zf - 0.25, s * 3.5, 21.0, -1.75, carne, 0.3)
        B(s * 0.25, 18.0, zf - 1.0, s * 1.5, 19.5, -2, carne, 1.4)
    P = L.piel("frente")
    a, b = AB(P)
    if cual == "rey":
        M = P.mats("linoT") & (b > 5) & (b < 16)
        plumas(P, M, (("linoT", 0), ("linoT", -1), ("oroT", 0)), 6, 6, ("terraT", 0.5))
    else:
        M = P.mats("negroT") & (b > 5) & (b < 16) & (np.floor(b / 1.5).astype(int) % 2 == 0)
        P.mat(M & (np.floor(b * 4).astype(int) % 6 < 2), "oroT", 0)
    q = Dib(9, 46)
    q.rec("m", 0, 0, 9, 46)
    columna_glifos(q, 0, 0, 46, 71 if cual == "rey" else 72, colores="kbc")
    pinta(P, q, 0, 17)
    d = np.hypot(a, b - 22.8)
    M = P.mats("linoT", "negroT") & (b > 19.4) & (b < 22.6)
    for i, m in enumerate(("oroT", "turqT", "terraT", "oroT", "lapisT", "turqT", "oroT", "terraT")):
        P.mat(M & (d > 0.75 + i * 0.5) & (d <= 1.25 + i * 0.5), m, 0)
    for s in (-1, 1):                                                 # cayado y látigo
        for i in range(17):
            x, y = s * (4 + i * 0.6), 78 + i
            P.mat(P.rect(round(x) - 1, y, round(x) + 1, y + 1) & P.ok, "oroT" if (i // 3) % 2 else "lapisT", 0.8)
        P.mat((np.abs(a - s * 2.0) < 0.3) & P.mats(carne) & (b > 16.5) & (b < 19.5), "oroT" if cual != "rey" else "lapisT", 0.6)


def pilar(cual):
    """Pilar de la sala con su coloso (7.5 × 38 × 8.5). Se para sobre `BasaT`: aquí y va de 3 a 38."""
    def f():
        L = Zs(8, 38, 10, 52 if cual == "rey" else 53, m=0)
        G = L.gemelo(0.3)
        L.B(-2.5, 3, -2.5, 2.5, 33, 2.5, "yesoT")
        capitel_t(L, 32.5, 2.5, 5, 1.0, 0.25)
        L.B(-3.75, 37.25, -3.75, 3.75, 38, 3.75, "arenaT")
        for lado in ("der", "izq", "atras"):
            P = L.piel(lado)
            q = Dib(20, 120)
            q.rec("m", 0, 0, 20, 120)
            columna_glifos(q, 0, 14, 104, 54, colores="kbcT")
            columna_glifos(q, 11, 14, 104, 55 if lado == "der" else 56, colores="kbcT")
            q.rec("k", 0, 13, 20, 14).rec("k", 0, 104, 20, 105)
            pinta(P, q, 0, 12, sobre=("yesoT",))
        for lado in CUATRO_:
            P = L.piel(lado)
            y = aros(P, 118, ("yesoT", "tintaT"))
            aros(P, 14, ("yesoT", "tintaT"))
            petalos(P, P.mats("turqT"))
            raya(P, 149, 152, "oroT", 0.4, sobre=("arenaT",))
            desgasta(L, lado, 0.06, 1, 11)
        estatua(L, cual)
        P = L.piel("frente")
        if cual == "rey":
            cabeza_rey_e(L, 22.75, -4.25)
            for y0, y1, w in ((26.75, 28.0, 1.75), (28.0, 29.5, 1.5), (29.5, 30.75, 1.25), (30.75, 31.5, 0.75), (31.5, 32.5, 1.0)):
                L.B(-w, y0, -3.75, w, y1, -1.5, "linoT")
            L.B(-0.5, 25.75, -4.75, 0.5, 27.75, -4, "oroT", 0.6)
            P = L.piel("frente")
            for lado in ("frente", "der", "izq"):
                R = L.piel(lado)
                _, rb = AB(R)
                R.mat(R.mats("lapisT") & (rb > 20) & (rb < 26.8) & (np.floor(rb * 2).astype(int) % 2 == 0) & (R.rect(-100, 0, 100, 200) if lado != "frente" else ~R.rect(-2, 0, 2, 91)), "oroT", 0.8)
            pinta(P, cara_rey(True)[:, 2:-2], 0, 92, tabla=TABLA_CARA, sobre=("oroT",))
        else:
            B = L.B
            for s in (-1, 1):                                         # peluca a rayas
                B(s * 1.0, 19.75, -4.25, s * 2.25, 23.5, -2, "lapisT")
                B(s * 1.0, 23.5, -3.5, s * 2.5, 26.5, -1, "lapisT")
            B(-1.25, 23.0, -4.25, 1.25, 27.0, -2, "negroT", 0.6)
            B(-0.75, 23.25, -6.25, 0.75, 24.75, -4.25, "negroT", 0.8)
            B(-0.5, 24.75, -5.5, 0.5, 25.25, -4.25, "negroT", 1)
            for s in (-1, 1):
                B(s * 0.5, 27.0, -3.5, s * 1.75, 29.0, -2.25, "negroT", 0.4)
                B(s * 0.75, 29.0, -3.5, s * 1.5, 30.75, -2.25, "negroT", 0.4)
            P = L.piel("frente")
            for lado in ("frente", "der", "izq"):
                R = L.piel(lado)
                _, rb = AB(R)
                R.mat(R.mats("lapisT") & (rb > 19.7) & (rb < 26.6) & (np.floor(rb * 2).astype(int) % 2 == 0), "oroT", 0.8)
            for s in (-1, 1):
                P.mat(P.rect(s * 4 - 1, 110, s * 4 + 1, 118), "oroT", 0)
                P.luz(G, P.rect(s * 3.5 - 1.5, 102, s * 3.5 + 0.5, 104), "solT", surco=-2)
            P.mat(P.rect(-3, 93, 3, 95), "negroT", 3)
        filos(L, ("linoT", "negroT", "oroT", "lapisT", "arenaT"), luz=0.6, sombra=0.8, canto=0.7)
        polvillo(L, 20, 1.2, CUATRO_)
        sin_caras(L, "abajo", "arriba")
        return [P4(L), P4(G)]
    return f


# ───────────── sol con alas ─────────────
def sol_alado(n, w, l0, l1, r, sem, cobras=True):
    """Disco del sol con dos cobras y alas de `n` plumas por lado (w de ancho cada una; largo de l0 junto al sol a l1 en la punta). Origen = el centro del sol; espalda en z = 0."""
    def f():
        ancho = 2 * (r + 0.5 + n * w)
        L = Zs(ancho + 2, r + 3.5, 6, sem, bajo=l0 + 1, m=0)
        G = L.gemelo(0.3)
        cols = ("lapisT", "terraT", "turqT")
        P0 = []
        for s in (-1, 1):
            for i in range(n):
                k = i / (n - 1)
                x0 = r - 0.25 + i * w
                sube = round((r * 0.42 * math.sin(min(1, k * 1.25) * math.pi * 0.72)) * 4) / 4
                y1 = round((r * 0.34 + sube) * 4) / 4
                l = round((l1 + (l0 - l1) * (1 - k) ** 0.8) * 4) / 4
                zz = 1.0 + (i % 2) * 0.25
                L.B(s * x0, y1 - l, -zz, s * (x0 + w), y1, 0, cols[i % 3])
                L.B(s * (x0 + w * .25), y1 - l - 0.5, -zz, s * (x0 + w * .75), y1 - l, 0, cols[i % 3])
                L.B(s * x0, y1 - l * 0.52, -zz - 0.25, s * (x0 + w), y1, 0, "turqT" if i % 2 else "lapisT")
                L.B(s * x0, y1 - max(1.0, l * 0.2), -zz - 0.5, s * (x0 + w), y1 + 0.5, 0, "oroT")
                P0.append((s, x0, y1, l))
        x, y, z = L.xyz(0.5)
        yy = np.floor((np.arange(L.m.shape[1]) - L.cy) / (0.5 * L.f)) * 0.5 + 0.25
        d = np.hypot(x, yy[None, :, None])
        L.forma((d < r) & (z < 0) & (z > -2.25), "oroT")
        L.forma((d < r - 0.75) & (z < 0) & (z > -2.5), "terraT")
        if cobras:
            for s in (-1, 1):
                X = lambda a: s * (r + a)
                L.B(X(-0.75), -r * 0.8, -2.75, X(0.5), r * 0.5, -1, "oroT", 0.5)
                L.B(X(-0.5), -r * 0.1, -3.0, X(1.0), r * 0.62, -1, "oroT", 0.8)
                L.B(X(-0.25), r * 0.62, -3.25, X(0.75), r * 0.62 + 1.0, -1.5, "oroT", 1.2)
        P = L.piel("frente")
        a, b = AB(P)
        for s, x0, y1, l in P0:
            M = P.rect(*(sorted((int(s * x0 * 4), int(s * (x0 + w) * 4)))[0], -400), sorted((int(s * x0 * 4), int(s * (x0 + w) * 4)))[1], 400)
            c = s * (x0 + w / 2)
            P.tono(M & (np.abs(a - c) < 0.26) & (b < y1 - l * 0.52) & P.mats(*cols), 1.8)
            P.mat(M & (b < y1 - l + 0.55) & P.mats(*cols), "oroT", 0.5)
            q = (np.floor((b - y1) * 2).astype(int) % 2 == 0) & (b < y1 - l * 0.2) & (b > y1 - l * 0.52)
            P.tono(M & q & P.mats("turqT", "lapisT"), -1.6)
            P.tono(M & (np.abs(a - s * x0) < 0.26) & P.mats(*cols), -1.8)
            P.tono(M & P.mats("oroT") & (np.abs(a - s * x0) < 0.26), -1.6)
        M = P.mats("terraT") & (np.hypot(a, b) < r)
        P.mat(M & (np.hypot(a, b) > r - 1.3), "terraT", -1)
        P.luz(G, M & (np.hypot(np.floor(a * 2) / 2 + .25, np.floor(b * 2) / 2 + .25) < r - 1.4), "solT", surco=0)
        filos(L, ("oroT",), lados=("frente",), luz=0.6, sombra=0.8, canto=0.8)
        desgasta(L, lleno=0.03, grietas=3, celda=9)
        sin_caras(L, "atras")
        return [P4(L), P4(G)]
    return f


# ───────────── Anubis sentado ─────────────
def anubis():
    """Anubis en su trono (13 × 33 × 11): piedra negra, oro y lapislázuli. Uno a cada lado del sarcófago."""
    L = Zs(14, 34, 14, 57, m=0)
    G = L.gemelo(0.3)
    B = L.B
    B(-6.5, 0, -5.5, 6.5, 1.5, 5.5, "arenaT")
    B(-4.75, 1.5, 0, 4.75, 10.5, 5.5, "yesoT")                          # trono
    B(-4.75, 10.5, 3.75, 4.75, 14.0, 5.5, "yesoT")
    for s in (-1, 1):
        B(s * 0.5, 1.5, -5.5, s * 3.5, 2.75, -1, "negroT", 0.4)         # pies
        B(s * 0.75, 2.75, -4.25, s * 3.25, 9.0, -1, "negroT")           # piernas
        B(s * 0.5, 8.75, -4.75, s * 4.0, 12.0, 3, "linoT")              # falda sobre los muslos
        B(s * 4.5, 13.5, -0.5, s * 6.25, 21.0, 2.25, "negroT")          # brazos
        B(s * 3.25, 11.75, -4.0, s * 5.25, 13.75, 2, "negroT", 0.4)     # antebrazos
        B(s * 3.0, 11.5, -5.25, s * 5.25, 12.75, -3.75, "negroT", 1)    # manos
        B(s * 5.0, 19.5, -0.25, s * 5.75, 21.75, 2.0, "negroT", 0.6)
    B(-1.0, 4.5, -4.25, 1.0, 9.0, -2, "linoT", -0.6)                    # paño de en medio
    B(-3.0, 12.0, -0.75, 3.0, 16.0, 3.75, "negroT")
    B(-4.5, 16.0, -1.25, 4.5, 21.5, 3.5, "negroT")
    for s in (-1, 1):                                                 # peluca
        B(s * 1.5, 16.5, -2.0, s * 3.75, 23.0, 1, "lapisT")
        B(s * 2.0, 22.5, -1.25, s * 3.5, 26.5, 3, "lapisT")
    B(-3.0, 19.0, 0, 3.0, 27.0, 3.5, "lapisT")
    B(-2.25, 22.25, -2.75, 2.25, 27.25, 1, "negroT", 0.5)               # cabeza
    B(-1.25, 22.5, -6.75, 1.25, 24.5, -2.75, "negroT", 0.8)             # hocico
    B(-1.0, 24.5, -5.5, 1.0, 25.25, -2.75, "negroT", 1)
    for s in (-1, 1):                                                 # orejas
        for y0, y1, a, b in ((27.0, 29.5, 0.5, 2.25), (29.5, 31.5, 0.75, 2.0), (31.5, 33.0, 1.0, 1.75)):
            B(s * a, y0, -1.5, s * b, y1, 0.25, "negroT", 0.4)
    P = L.piel("frente")
    a, b = AB(P)
    q = Dib(52, 6)
    q.rec("o", 0, 0, 52, 6).rec("B", 0, 1, 52, 5)
    for i in range(7):
        glifo(q, i * 3 + 1, 2 + i * 7, 0, "o")
    pinta(P, q, 0, 0, sobre=("arenaT",))
    for lado in ("der", "izq", "atras"):                              # tablero del trono: marcos de colores
        R = L.piel(lado)
        M = R.mats("yesoT")
        ra, rb = AB(R)
        if lado != "atras":
            raya(R, 0, 6, "lapisT", -1, sobre=("arenaT",))
            raya(R, 1, 2, "oroT", 0, sobre=("lapisT",))
            for (x0, y0, x1, y1), m in (((1, 7, 21, 41), "oroT"), ((2, 8, 20, 40), "lapisT"), ((4, 10, 18, 38), "oroT"), ((5, 11, 17, 37), "terraT")):
                R.mat(R.rect(x0, y0, x1, y1) & M | (R.rect(x0, y0, x1, y1) & R.mats("oroT", "lapisT", "terraT")), m, 0)
            f = Dib(12, 24)
            flor(f, 6, 13, 3.4)
            f.lin("g", (6, 0), (6, 13), g=2)
            pinta(R, f, 11, 12, sobre=("terraT",))
        else:
            sillares(R, L.r, 10, (12, 20), ("yesoT",))
    M = P.mats("linoT")                                               # falda plisada con cinto
    P.tono(M & (np.floor(a * 4).astype(int) % 3 == 0), -1.6)
    P.mat(P.rect(-4, 18, 4, 37) & P.mats("linoT") & (np.floor(b * 4).astype(int) % 6 < 2), "oroT", 0.4)
    P.mat(P.rect(-4, 18, 4, 37) & P.mats("linoT") & (np.floor(b * 4).astype(int) % 6 >= 4), "lapisT", 0)
    P.mat(P.ok & (b > 11.4) & (b < 12.0) & P.mats("linoT"), "oroT", 0.4)
    d = np.hypot(a, b - 22.4)                                         # collar
    M = P.mats("negroT") & (b > 15.5) & (b < 21.6) & (np.abs(a) < 5)
    for i, m in enumerate(("oroT", "turqT", "terraT", "oroT", "lapisT", "turqT", "oroT")):
        P.mat(M & (d > 2.4 + i * 0.6) & (d <= 3.0 + i * 0.6), m, 0)
    for s in (-1, 1):
        for y in (13.75, 18.5):                                       # brazaletes
            for lado in ("frente", "der" if s > 0 else "izq"):
                R = L.piel(lado)
                ra, rb = AB(R)
                R.mat(R.mats("negroT") & (rb > y) & (rb < y + 0.8) & ((np.abs(ra - s * 5.4) < 1) if lado == "frente" else (np.abs(ra - 0.8) < 1.6)), "oroT", 0.5)
        P.mat(P.rect(s * 5.5 - 1.5, 110, s * 5.5 + 1.5, 122) & P.mats("negroT"), "oroT", 0)
        P.mat(P.rect(s * 5.5 - 0.5, 110, s * 5.5 + 0.5, 121) & P.mats("oroT"), "terraT", 0)
        P.mat(P.rect(s * 6 - 3, 99, s * 6 + 3, 104) & P.mats("negroT"), "oroT", 0.4)
        P.luz(G, P.rect(s * 6 - 2, 100, s * 6 + 2, 103) & P.mats("oroT", "negroT"), "solT", surco=0)
        P.tono(P.rect(s * 7 - 1, 6, s * 7, 10), -2)
    for lado in CUATRO_:
        R = L.piel(lado)
        ra, rb = AB(R)
        R.mat(R.mats("lapisT") & (rb > 16.4) & (np.floor(rb * 4 / 3).astype(int) % 2 == 0), "oroT", 0.6)
    P.mat(P.rect(-3, 91, 3, 93) & P.mats("negroT"), "negroT", 3)        # trufa y boca
    P.tono(P.rect(-4, 92, 4, 93), -1)
    for lado in ("der", "izq"):
        R = L.piel(lado)
        R.tono(R.rect(-27, 92, -13, 93) & R.mats("negroT"), -2)
    filos(L, ("negroT", "linoT", "oroT", "arenaT", "yesoT"), luz=0.9, sombra=0.8, canto=1.1)
    tapete(L.piel("arriba"), L.r, 0.35, 8, "duna", ("arenaT", "negroT", "linoT"))
    polvillo(L, 10, 1.2, CUATRO_)
    L.sin_piso()
    return [P4(L), P4(G)]


# ───────────── la caja del sarcófago y su escalinata ─────────────
def caja_faraon():
    """La caja abierta (17 × 35.25 × 4.5): negra con cintas de oro; adentro, la luz maldita. Frente (lo abierto) hacia −Z."""
    L = Zs(18, 36, 10, 58, m=0)
    G = L.gemelo(0.2)
    L.B(-8.5, 0, -4.5, 8.5, 35.25, 0, "negroT")
    L.Q(-7.25, 1.25, -4.5, 7.25, 34.0, -0.75)
    for lado in ("frente", "der", "izq", "arriba"):
        R = L.piel(lado)
        a, b = plano(R)
        if lado == "frente":
            M = R.ok & (R.mats("negroT")) & ~R.rect(-29, 5, 29, 136)
            R.mat(M, "oroT", 0)
            R.mat(M & R.rect(-33, 1, 33, 140) & ~R.rect(-30, 4, 30, 137), "lapisT", -1)
            q = Dib(5, 140)
            for i in range(20):
                glifo(q, i * 7 + 2, 0, i * 7, "o")
            for s in (-1, 1):
                pinta(R, q, s * 31.5, 0, sobre=("lapisT",), dt=0.6)
        elif lado != "arriba":
            for y in (4, 48, 92, 134):
                raya(R, y, y + 4, "oroT", 0.2, sobre=("negroT",))
                raya(R, y + 1, y + 3, "terraT", 0, sobre=("oroT",))
        else:
            R.mat(R.ok, "oroT", 0.3)
    P = L.piel("frente")                                             # el fondo: verde de noche con los conjuros encendidos
    M = P.rect(-29, 5, 29, 136)
    a, b = plano(P)
    d = np.hypot(np.floor(a / 3) * 3 / 26, (np.floor(b / 3) * 3 - 74) / 70)
    P.mat(M, "gemaV", np.clip(1.2 - 3.4 * d, -2, 1.4).astype(np.float32))
    q = Dib(58, 131)
    r = np.random.default_rng(8)
    for x, y0, y1 in ((2, 26, 100), (11, 12, 116), (20, 4, 127), (29, 4, 127), (38, 4, 127), (47, 12, 116)):
        y, i = y1 - 7, int(r.integers(NJ))
        while y >= y0:
            i = (i + int(r.integers(1, NJ - 1))) % NJ
            glifo(q, i, x + 2, y, "k")
            y -= 7
    P.luz(G, pinta(P, q, 0, 5, seca=True) & M, "malditoT", surco=-1.6)
    filos(L, luz=0.6, sombra=0.8, canto=0.8)
    sin_caras(L, "atras")
    L.sin_piso()
    return [P4(L), P4(G)]


def gradas():
    """Los cuatro escalones del altar (31 × 4 × 15.4). Espalda en z = 0."""
    L = Zs(32, 4, 32, 59, m=0)
    for i, (w, d) in enumerate(((15.5, 15.5), (14.5, 13.75), (13.5, 12.0), (12.25, 10.25))):
        L.B(-w, i, -d, w, i + 1, 0, "arenaT")
    for lado in ("frente", "der", "izq"):
        P = L.piel(lado)
        for i in range(4):
            q = Dib(130, 4)
            bloques(q, 0, 0, 130, 3, 7 if i % 2 else 9, "bwcwtw" if i % 2 else "cotobo", corre=i * 2)
            q.rec("o", 0, 3, 130, 4)
            pinta(P, q, 0, i * 4, sobre=("arenaT",))
    P = L.piel("arriba")
    sillares(P, L.r, 9, (14, 24), ("arenaT",), fuerza=0.9)
    P.mat(P.rect(-13, -100, 13, 100), "oroT", 0.2)
    P.mat(P.rect(-11, -100, 11, 100), "lapisT", 0)
    a, b = plano(P)
    P.mat(P.rect(-11, -100, 11, 100) & (np.floor((b + 400) / 5).astype(int) % 2 == 0) & (np.abs(np.abs(a) - 5.5) < 1.1), "oroT", 0)
    tapete(P, L.r, 0.25, 11, "duna", ("arenaT", "lapisT", "oroT"))
    filos(L, ("oroT", "arenaT"), lados=("arriba",), luz=0.8, sombra=0.5, canto=0.8)
    sin_caras(L, "atras")
    L.sin_piso()
    return [P4(L)]


# ───────────── el tesoro ─────────────
def piel_monedas(L, mats=("oroT",)):
    """Cubre de moneditas: por arriba se ven redondas; de lado, apiladas."""
    r = L.r
    for lado in ("arriba",) + CUATRO_:
        P = L.piel(lado)
        M = P.mats(*mats)
        i, j = np.indices(P.n)
        if lado == "arriba":
            c = 4.6
            gi, gj = int(P.n[0] / c) + 4, int(P.n[1] / c) + 4
            cx = (np.arange(gi)[:, None] - 1 + r.uniform(0.2, 0.8, (gi, gj))) * c
            cy = (np.arange(gj)[None, :] - 1 + r.uniform(0.2, 0.8, (gi, gj))) * c
            tn = r.choice([-1.0, -0.3, 0.3, 0.9, 1.5], (gi, gj))
            D, T, X = np.full(P.n, 99.0), np.zeros(P.n), np.zeros(P.n)
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    a, b = np.clip((i / c).astype(int) + 1 + di, 0, gi - 1), np.clip((j / c).astype(int) + 1 + dj, 0, gj - 1)
                    dx, dy = i + 0.5 - cx[a, b], j + 0.5 - cy[a, b]
                    d = np.hypot(dx, dy)
                    m = d < D
                    D[m], T[m], X[m] = d[m], tn[a, b][m], (dx + dy)[m]
            t = np.where(D < 2.5, T + np.where(X < -1.5, 1.3, 0) - np.where(X > 1.7, 1.2, 0) - np.where(D < 0.8, 1.0, 0), -3.2)
        else:
            f = j // 2
            corre = r.integers(0, 5, P.n[1] // 2 + 2)[f]
            u = (i + corre) % 5
            t = r.choice([-0.8, -0.2, 0.4, 1.0], (P.n[1] // 2 + 2, P.n[0] // 5 + 3))[f, (i + corre) // 5] + np.where(j % 2 == 1, 0.7, -0.6) - np.where(u == 0, 2.2, 0)
        P.tono(M, t.astype(np.float32))


def altura(L, H, cella=1.0, paso=0.75, sem=0, ruido=1.4):
    """Mapa de alturas en escalones; H(x, z) en studs."""
    x, _, z = L.xyz(cella)
    n = ruido3((L.m.shape[0], 1, L.m.shape[2]), int(5 * L.f), sem)
    n = (n - n.mean()) / (n.std() + 1e-6)
    k = int(cella * L.f)
    n = np.repeat(np.repeat(n[k // 2::k][:, :, k // 2::k], k, 0), k, 2)[:L.m.shape[0], :, :L.m.shape[2]]
    h = H(x, z)
    h = np.floor((h + np.where(h > 0.4, n * ruido * 0.5, 0)) / paso) * paso
    y = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None] / L.f
    return (y > 0) & (y < h)


def copa(sem, gema="gemaR"):
    L = Zs(4, 5, 4, sem)
    redondo(L, 1.0, 0, 0.5, "oroT", 0.4)
    redondo(L, 0.5, 0.5, 1.75, "oroT")
    redondo(L, 0.85, 1.75, 2.25, "oroT")
    redondo(L, 1.5, 2.25, 4.25, "oroT", 0.4)
    x, _, z = L.xyz(0.5)
    y = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None] / L.f
    L.forma((x ** 2 + z ** 2 < 1.1) & (y > 2.75) & (y < 4.5), None)
    for lado in CUATRO_:
        P = L.piel(lado)
        a, b = plano(P)
        M = P.rect(-10, 11, 10, 14) & P.mats("oroT")
        P.mat(M & (np.floor((a + 100) / 3).astype(int) % 2 == 0), gema, 0.4)
        raya(P, 16, 17, "oroT", 2, sobre=("oroT",))
    filos(L, luz=0.8, sombra=0.8, canto=1.0)
    return L


def joya(lado_, mat, sem=1):
    L = Zs(lado_ + 1, lado_, lado_ + 1, sem)
    k = lado_ / 2
    L.B(-k, 0, -k, k, lado_, k, mat)
    for l in ("arriba",) + CUATRO_:
        P = L.piel(l)
        a, b = plano(P)
        b = b - (0 if l == "arriba" else k * 4)
        P.tono(P.ok & (np.abs(a) + np.abs(b) < k * 2.6), 1.1)
        P.tono(P.ok & (a + b > k * 3.2), 1.6)
    return L


def monedota(r, sem, cual=0):
    """Moneda grande con un pájaro (o un ojo) en relieve."""
    L = Zs(2 * r + 1, 0.5, 2 * r + 1, sem)
    redondo(L, r, 0, 0.5, "oroT", 0.6, paso=0.25)
    for lado in ("arriba", "abajo"):
        P = L.piel(lado)
        a, b = plano(P)
        d = np.hypot(a, b) / 4
        P.tono(P.ok & (d > r - 0.55), 1.0)
        P.tono(P.ok & (d <= r - 0.55) & (d > r - 0.85), -1.8)
        P.tono(P.pon(np.kron(jero(cual), np.ones((2, 2), int)) > 0, 0, 0) & (d < r - 0.8), -2.2)
    for lado in CUATRO_:
        P = L.piel(lado)
        P.tono(P.ok & (np.floor(plano(P)[0] + 200).astype(int) % 2 == 0), -1.4)
    return L


def gato(sem=5):
    """Gata de piedra negra con collar de oro (2.5 × 7 × 4.5). Mira a −Z."""
    L = Zs(4, 8, 7, sem)
    B = L.B
    B(-1.25, 0, -0.5, 1.25, 2.75, 2.25, "negroT")
    B(-1.0, 2.75, -0.75, 1.0, 4.0, 1.25, "negroT")
    B(-1.0, 0, -1.5, 1.0, 3.0, -0.25, "negroT", 0.4)
    B(-1.0, 0, -2.25, 1.0, 0.5, -1.25, "negroT", 0.8)
    B(-1.25, 4.0, -1.75, 1.25, 5.75, 0.25, "negroT", 0.6)
    B(-0.75, 4.0, -2.0, 0.75, 4.75, -1.75, "negroT", 1)
    for s in (-1, 1):
        B(s * 0.5, 5.75, -1.25, s * 1.25, 6.5, -0.5, "negroT", 0.6)
        B(s * 0.75, 6.5, -1.25, s * 1.25, 7.0, -0.75, "negroT", 0.6)
    B(1.25, 0, 0.5, 1.75, 0.5, 2.75, "negroT")
    P = L.piel("frente")
    P.mat(P.rect(-4, 12, 4, 15), "oroT", 0.6)
    P.mat(P.rect(-3, 9, 3, 12), "turqT", 0)
    P.mat(P.rect(-1, 9, 1, 11), "oroT", 1)
    P.mat(P.rect(-4, 20, -2, 21) | P.rect(2, 20, 4, 21), "oroT", 2)
    P.mat(P.rect(-1, 18, 1, 19), "oroT", 0.5)
    P.tono(P.rect(0, 0, 1, 9), -1.6)
    for lado in ("der", "izq"):
        R = L.piel(lado)
        R.mat(R.rect(-7, 13, 5, 15), "oroT", 0.3)
    filos(L, luz=0.9, sombra=0.8, canto=1.2)
    return L


def monton(W, F, H, muro, sem, cosas):
    """Montaña de oro pegada a un muro: W de ancho, F hacia el frente, H de alto; el muro queda en z = `muro`."""
    def f():
        L = Zs(W, H + 1.5, 2 * F, sem, m=0)
        def H_(x, z):
            r = np.sqrt((x / (W / 2)) ** 2 + (np.where(z < 0, z / F, z / (F * 1.3))) ** 2)
            return np.where(r < 1, H * np.clip(1.06 - r, 0, 1) ** 0.8, 0)
        M = altura(L, H_, sem=sem)
        x, _, z = L.xyz(0.25)
        L.forma(M & (z < muro), "oroT", 0.3)
        piel_monedas(L)
        r = L.r
        P = L.piel("arriba")                                          # piedras preciosas regadas
        for _ in range(int(W * 1.1)):
            a, b = r.uniform(-W * 1.7, W * 1.7), r.uniform(-F * 3.4, muro * 3.4)
            M = P.rect(a, b, a + 3, b + 3) & P.mats("oroT")
            m = str(r.choice(["gemaR", "gemaV", "gemaA", "gemaA"]))
            P.mat(M, m, 0)
            P.tono(P.rect(a, b, a + 1, b + 1) & M, 2.2)
        for lado in CUATRO_:
            P = L.piel(lado)
            T = np.zeros(P.n, np.float32)
            for k in range(5):
                T[:, min(P.n[1] - 1, P.c0[1] + k)] = -1.4 * (1 - k / 5)
            P.tono(P.ok, T)
        sin_caras(L, "atras")
        L.sin_piso()
        return [P4(L)] + cosas()
    return f


def cosas_a():
    M = rey_chico(91)                                                 # la máscara de oro, medio enterrada
    M.Q(-9, 0, -9, 9, 10.5, 9)
    filos(M, lados=CUATRO_, luz=0.6, sombra=0.8, canto=0.7)
    return [en_(M, (-4.5, -7.5, -6.5), (14, 18, -10)), en_(gato(), (4.5, 4.5, -3.0), (0, -14, 0)), en_(copa(92), (8.0, 1.4, -5.5), (18, 0, -16)),
            en_(copa(93, "gemaA"), (0.5, 0.6, -10.5), (76, 30, 0)), en_(monedota(2.0, 94, 0), (4.2, 2.2, -8.6), (-52, -16, 0)), en_(monedota(1.75, 95, 3), (-10, 0.8, -3), (-40, 42, 0)),
            en_(joya(1.75, "gemaV"), (-0.4, 8.6, -1.6), (35, 20, 45)), en_(joya(1.25, "gemaR"), (7.4, 0.6, -9.2), (35, 0, 45))]


def cosas_b():
    return [en_(copa(96, "gemaV"), (-4.5, 2.2, -4.2), (14, 0, 14)), en_(monedota(1.75, 97, 9), (3.8, 1.8, -5.6), (-50, -20, 0)), en_(joya(1.5, "gemaA"), (0.6, 5.4, -3.2), (35, 10, 45)),
            en_(copa(98), (5.8, 0.6, -2.6), (70, -50, 0))]


def cofre():
    """Cofre abierto lleno de oro (7.5 × 9 × 6)."""
    L = Zs(9, 6, 8, 101)
    L.B(-3.75, 0, -2.5, 3.75, 4.0, 2.5, "maderaT")
    L.Q(-3.25, 2.5, -2.0, 3.25, 4.0, 2.0)
    M = altura(L, lambda x, z: 3.0 + 1.9 * np.clip(1 - np.hypot(x / 3.6, z / 2.2), 0, 1), sem=4, paso=0.5, ruido=0.6)
    x, _, z = L.xyz(0.25)
    L.forma(M & (np.abs(x) < 3.25) & (np.abs(z) < 2.0), "oroT", 0.5)
    for lado in CUATRO_:
        P = L.piel(lado)
        a, b = plano(P)
        W = 15 if P.eje == 0 and lado in ("frente", "atras") else 10
        M = P.mats("maderaT")
        P.tono(M & (np.floor(b).astype(int) % 4 == 0), -1.6)
        P.mat(M & ((np.abs(a) > W - 2) | (b < 2) | (b > 14)), "oroT", 0.2)
        P.mat(M & (np.abs(np.abs(a) - 7) < 1) & (W == 15), "oroT", 0)
        if lado == "frente":
            P.mat(P.rect(-3, 7, 3, 15) & P.mats("maderaT", "oroT"), "oroT", 0.8)
            P.mat(P.rect(-1, 9, 1, 12), "negroT", -2)
    T = Zs(9, 3, 7, 102)
    T.B(-3.75, 0, -5.0, 3.75, 0.75, 0, "maderaT")
    T.B(-3.75, 0.75, -4.5, 3.75, 1.25, -0.5, "maderaT")
    T.B(-3.75, 1.25, -3.5, 3.75, 1.5, -1.5, "maderaT")
    for lado in ("arriba", "abajo") + CUATRO_:
        P = T.piel(lado)
        a, b = plano(P)
        M = P.mats("maderaT")
        if lado in ("arriba", "abajo"):
            P.tono(M & (np.floor(b).astype(int) % 4 == 0), -1.4)
            P.mat(M & ((np.abs(a) > 13) | (np.abs(np.abs(a) - 7) < 1) | (b < -18) | (b > -2)), "oroT", 0.2)
        else:
            P.mat(M, "oroT", 0)
    piel_monedas(L, ("oroT",)) if False else None
    P = L.piel("arriba")
    i = P.mats("oroT") & (np.abs(plano(P)[0]) < 13) & (np.abs(plano(P)[1]) < 8)
    P.tono(i & (L.r.random(P.n) < 0.3), -1.8)
    P.tono(i & (L.r.random(P.n) < 0.25), 1.6)
    for A in (L, T):
        filos(A, luz=0.7, sombra=0.8, canto=0.9)
    return [P4(L), en_(T, (0, 4.0, 2.5), (104, 0, 0)), en_(joya(1.5, "gemaV"), (1.2, 4.0, -0.4), (35, 20, 45)), en_(joya(1.0, "gemaR"), (-1.6, 3.9, -0.8), (35, 50, 45)), en_(monedota(1.25, 103, 0), (-4.2, 0.1, -3.8), (0, 30, 0)), en_(monedota(1.25, 104, 3), (4.4, 0.4, -3.4), (-24, -30, 0))]


def vaso(cab, sem):
    """Vaso canopo de alabastro con tapa de cabeza (2.75 × 5.5)."""
    L = Zs(4, 7, 5, sem)
    for y0, y1, r in ((0, 0.5, 1.0), (0.5, 1.5, 1.1), (1.5, 2.75, 1.35), (2.75, 3.5, 1.5), (3.5, 3.75, 1.1)):
        redondo(L, r, y0, y1, "linoT", -0.4)
    P = L.piel("frente")
    q = Dib(7, 11)
    q.rec("k", 0, 0, 7, 11).rec("m", 1, 0, 6, 11)
    glifo(q, sem, 1, 5, "k")
    glifo(q, sem + 4, 1, 0, "b") if False else None
    pinta(P, q, 0, 2, sobre=("linoT",))
    m = {"chacal": "negroT", "halcon": "turqT", "rey": "pielT", "mono": "terraT"}[cab]
    L.B(-1.0, 3.75, -1.0, 1.0, 5.25, 1.0, m, 0.4)
    if cab == "chacal":
        L.B(-0.5, 3.75, -2.0, 0.5, 4.5, -1.0, m, 0.8)
        for s in (-1, 1):
            L.B(s * 0.25, 5.25, -0.5, s * 1.0, 6.25, 0.25, m, 0.4)
    elif cab == "halcon":
        L.B(-0.25, 4.0, -1.5, 0.25, 4.5, -1.0, "oroT", 1)
    elif cab == "mono":
        L.B(-0.5, 3.75, -1.75, 0.5, 4.5, -1.0, m, 1.4)
        L.B(-1.25, 3.75, -0.5, 1.25, 5.0, 1.0, m, -1)
    else:
        L.B(-1.25, 3.5, -0.75, 1.25, 5.5, 1.25, "lapisT")
        L.B(-0.75, 3.75, -1.25, 0.75, 5.0, -0.75, m, 0.6)
    P = L.piel("frente")
    y = 19
    P.mat(P.rect(-3, y, -1, y + 1) | P.rect(1, y, 3, y + 1), "oroT" if cab in ("chacal", "mono") else "negroT", 1.6 if cab in ("chacal", "mono") else -2)
    if cab == "rey":
        for lado in ("der", "izq", "frente"):
            R = L.piel(lado)
            R.mat(R.mats("lapisT") & (np.floor(plano(R)[1]).astype(int) % 2 == 0), "oroT", 0.6)
    filos(L, luz=0.7, sombra=0.8, canto=0.9)
    return L


def vasos():
    return [en_(vaso("chacal", 1), (-2.6, 0, 0.4), (0, 12, 0)), en_(vaso("rey", 3), (0.4, 0, -0.6), (0, -6, 0)), en_(vaso("halcon", 5), (3.4, 0, 0.6), (0, -20, 0)), en_(vaso("mono", 9), (-5.0, 1.3, -2.4), (0, 40, 84)),
            en_(monedota(1.0, 111, 0), (2.0, 0, -3.0), (0, 0, 0)), en_(monedota(1.0, 112, 3), (3.2, 0.2, -2.6), (-18, 0, 10))]


def duna():
    """Arena que entró por el techo, pegada al muro (18 × 4 × 12)."""
    L = Zs(18, 5, 20, 121, m=0)
    def H_(x, z):
        r = np.sqrt((x / 9) ** 2 + (np.where(z < 0, z / 9.5, z / 9)) ** 2)
        return 4.4 * np.clip(1 - r, 0, 1) ** 1.15
    M = altura(L, H_, sem=9, paso=0.5, ruido=0.5)
    x, _, z = L.xyz(0.25)
    L.forma(M & (z < 3), "duna")
    P = L.piel("arriba")
    a, b = plano(P)
    n = ruido3((*P.n, 1), 9, 5)[..., 0] * 9
    P.tono(P.ok & (np.floor(b * 0.5 + a * 0.16 + n).astype(int) % 4 == 0), -1.2)
    P.tono(P.ok & (np.floor(b * 0.5 + a * 0.16 + n).astype(int) % 4 == 1), 0.8)
    filos(L, luz=0.6, sombra=0.3, canto=0.6)
    sin_caras(L, "atras")
    L.sin_piso()
    return [P4(L)]


# ───────────── pisos (0.25 de grueso) y techo ─────────────
def catmull(pts, n=14):
    """Curva suave que pasa por los puntos."""
    p = [np.array(v, float) for v in pts]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    s = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=i == len(p) - 3):
            a, b, c, d = p[i - 1:i + 3]
            s.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [tuple(v) for v in s]


TRAZOS = ((1.0, ((-4.7, 1.3), (-2.4, 3.0), (1.0, 3.45), (5.6, 1.5))), (0.75, ((-4.2, -0.1), (-2.2, 1.45), (0.4, 1.95), (2.9, 0.8), (6.0, 0.2))), (0.75, ((-4.2, -0.1), (-1.8, -1.2), (0.9, -1.35), (3.1, 0.6))),
          (1.0, ((-1.1, -1.4), (-1.2, -2.6), (-1.8, -4.1))), (0.75, ((0.4, -1.4), (1.6, -2.7), (3.3, -3.7), (5.1, -3.5), (5.6, -2.4), (4.7, -1.75), (3.9, -2.4))))


def ojo_grande(q, x, y, u, c, dg=0.0, solo=None):
    for g, pts in TRAZOS:
        q.lin(c, *[(x + a * u, y + b * u) for a, b in catmull(pts)], g=max(1, round(g * u * 0.62 + dg)))
    return q


def piso_ojo():
    """El cartucho del centro (54 × 32): lapislázuli gastado con el Ojo de Horus en oro."""
    L = Zs(54, 0.25, 32, 131, m=0)
    G = L.gemelo(0.3)
    x, _, z = L.xyz(0.25)
    d = np.where(np.abs(x) < 11, np.abs(z), np.hypot(np.abs(x) - 11, z))
    L.forma(np.broadcast_to(d < 16, L.m.shape) & ((np.arange(L.m.shape[1]) >= L.cy) & (np.arange(L.m.shape[1]) < L.cy + 1))[None, :, None], "lapisT", -0.6)
    P = L.piel("arriba")
    a, b = AB(P)
    d = np.where(np.abs(a) < 11, np.abs(b), np.hypot(np.abs(a) - 11, b))
    s = np.where(np.abs(a) < 11, a * np.sign(b), 11 + np.arctan2(np.abs(a) - 11, np.abs(b) + 1e-6) * 15)
    M = P.ok & (d > 14.2)                                             # la cuerda de oro
    P.mat(M, "oroT", 0)
    P.tono(M & (np.mod(s + (d - 15) * 1.3, 2.0) < 0.5), -2.0)
    P.tono(M & (np.mod(s + (d - 15) * 1.3, 2.0) > 1.4), 1.0)
    P.mat(P.ok & (d > 14.0) & (d <= 14.3), "tintaT", 0)
    P.mat(P.ok & (d > 13.0) & (d <= 13.6), "turqT", -0.4)
    P.mat(P.ok & (d > 15.7), "tintaT", 0.6)
    q = Dib(216, 128)
    r = np.random.default_rng(3)
    for j, y in enumerate(range(12, 118, 11)):                        # estrellitas del fondo
        for x0 in range(14 + (j % 2) * 9, 204, 18):
            q.sello("..o..\nooooo\n.ooo.\n.o.o." if r.random() < 0.55 else "o", x0, y)
    F = Dib(216, 128)
    D_ = np.zeros((128, 216), bool)
    X0, Y0, U = 101, 68, 13.0
    ojo_grande(F, X0, Y0, U, "k", 3)
    ojo_grande(F, X0, Y0, U, "o")
    ojo_grande(F, X0, Y0 + 1.6, U, "f", -4.5) if False else None
    B = Dib(216, 128)                                                 # el blanco del ojo
    B.pol("k", *[(X0 + p * U, Y0 + v * U) for p, v in catmull(TRAZOS[1][1])[:44] + catmull(TRAZOS[2][1])[::-1]])
    B.pol("W", *[(X0 + p * U, Y0 + v * U) for p, v in catmull(TRAZOS[1][1])[:44] + catmull(TRAZOS[2][1])[::-1]])
    B.ova("k", X0 - 2, Y0 + 2, 17.5)
    B.ova("t", X0 - 2, Y0 + 2, 15.5)
    B.ova("T", X0 - 2, Y0 + 2, 12.5)
    B.ova("n", X0 - 2, Y0 + 2, 8.5)
    B.ova("w", X0 + 3, Y0 + 8, 2.6)
    f = q.letras().copy()
    R = Dib(216, 128)                                                 # se borran las estrellas de junto al ojo
    ojo_grande(R, X0, Y0, U, "k", 12)
    f[(R.letras() > 0) | (B.letras() > 0)] = 0
    for A in (B, F):
        g = A.letras()
        f[g > 0] = g[g > 0]
    pinta(P, f, 0, 0, sobre=("lapisT",))
    N = Dib(216, 128)                                                 # el hilo de luz que corre por dentro de los trazos
    ojo_grande(N, X0, Y0, U, "k", -6.2)
    luz_ = pinta(P, N, 0, 0, sobre=("oroT",), seca=True)
    M = P.mats("oroT") & (d < 13)
    E = np.zeros_like(M)
    E[:, 1:] = M[:, 1:] & ~M[:, :-1]
    P.tono(E, 1.8)
    W = desgasta(L, "arriba", 0.10, 5, 17, abajo="losaT")
    P.luz(G, luz_ & ~W, "solT", surco=0)
    tapete(P, L.r, 0.10, 15, "duna", ("lapisT", "oroT", "losaT", "tintaT", "linoT", "turqT"))
    P.tono(P.mats("duna"), -1.7)
    L.sin_piso()
    return [P4(L), P4(G)]


def camino():
    """Un tramo del camino procesional (17 × 15): escarabajo alado sobre lapislázuli, con orillas de oro."""
    L = Zs(17, 0.25, 15, 132, m=0)
    L.B(-8.5, 0, -7.5, 8.5, 0.25, 7.5, "lapisT")
    P = L.piel("arriba")
    q = Dib(68, 60)
    q.rec("b", 0, 0, 68, 60)
    for s in (0, 1):
        q.rec("o", 0 if s == 0 else 64, 0, 4 if s == 0 else 68, 60).rec("k", 4 if s == 0 else 63, 0, 5 if s == 0 else 64, 60)
        bloques(q, 5 if s == 0 else 58, 0, 10 if s == 0 else 63, 60, 6, "bwcwto", vertical=True)
        q.rec("k", 10 if s == 0 else 57, 0, 11 if s == 0 else 58, 60)
    q.rec("B", 11, 0, 57, 60)
    A = Dib(68, 60)
    alas(A, 34, 33, 21, 2.6, 1)
    alas(A, 34, 33, 21, 2.6, -1)
    escarabajo(A, 34, 27, 2.0, patas=1)
    q.pega(A)
    for x, y in ((16, 50), (28, 54), (40, 54), (52, 50), (20, 6), (34, 4), (48, 6)):
        q.sello("..o..\nooooo\n.ooo.\n.o.o.", x - 2, y - 2)
    pinta(P, q, 0, 0)
    P.tono(P.ok, -0.7)
    desgasta(L, "arriba", 0.12, 3, 11, abajo="losaT", zona=~dilata(pinta(P, A, 0, 0, seca=True), 2))
    tapete(P, L.r, 0.06, 9, "duna", ("lapisT", "oroT", "losaT", "tintaT", "linoT", "turqT", "terraT"), zona=~pinta(P, A, 0, 0, seca=True))
    P.tono(P.mats("duna"), -1.7)
    L.sin_piso()
    return [P4(L)]


def losas_t(sem, arena, grietas):
    def f():
        L = Zs(24, 0.25, 24, sem, m=0)
        L.B(-12, 0, -12, 12, 0.25, 12, "losaT")
        P = L.piel("arriba")
        sillares(P, L.r, (18, 26), (18, 36), ("losaT",), var=(-0.9, -0.5, 0, 0, 0.4, 0.8))
        for _ in range(grietas):
            grieta(P, L.r, int(L.r.integers(-40, 40)), int(L.r.integers(-30, 40)), int(L.r.integers(12, 30)), L.r.uniform(-0.8, 0.8), hondo=-1.8)
        tapete(P, L.r, arena, 17, "duna", ("losaT",))
        P.tono(P.mats("duna"), -1.7)
        L.sin_piso()
        return [P4(L)]
    return f


def sello_t():
    """La raya que la maldición no deja cruzar (23 × 3.5): conjuros encendidos."""
    L = Zs(23, 0.25, 3.5, 135, m=0)
    G = L.gemelo(0.3)
    L.B(-11.5, 0, -1.75, 11.5, 0.25, 1.75, "negroT", -0.4)
    P = L.piel("arriba")
    P.mat(P.rect(-100, -7, 100, -6) | P.rect(-100, 6, 100, 7), "oroT", -0.6)
    q = Dib(92, 10)
    for i in range(8):
        D = np.kron(jero((0, 5, 9, 3, 11, 12, 10, 2)[i]), np.ones((2, 2), int))
        for v in range(10):
            for u in range(10):
                if D[v, u]:
                    q.rec("k", 1 + i * 11.5 + u, 9 - v, 2 + i * 11.5 + u, 10 - v)
    P.luz(G, pinta(P, q, 0, 0, seca=True), "malditoT", surco=-1)
    L.sin_piso()
    return [P4(L), P4(G)]


def cielo_t():
    """Techo pintado de noche (25 × 25). En el juego va volteado, con las estrellas hacia abajo."""
    L = Zs(25, 0.25, 25, 136, m=0)
    L.B(-12.5, 0, -12.5, 12.5, 0.25, 12.5, "lapisT", -1.6)
    P = L.piel("arriba")
    q = Dib(100, 100)
    for j, y in enumerate(range(5, 100, 10)):
        for x in range(5 + (j % 2) * 6, 100, 12):
            q.sello("..o..\nooooo\n.ooo.\n.o.o.", x - 2, y - 2)
    for s in (0, 97):
        q.rec("o", s, 0, s + 3, 100).rec("o", 0, s, 100, s + 3)
    pinta(P, q, 0, 0)
    desgasta(L, "arriba", 0.10, 4, 15)
    L.sin_piso()
    return [P4(L)]


# ───────────── fachada ─────────────
def pilon(s):
    """Torre de la entrada (24 × 45 × 8.5), más angosta arriba. s = 1: la que se ve a la derecha. El rey mira hacia la puerta."""
    def f():
        L = Zs(32, 46, 14, 141, m=0)
        X = lambda v: -s * v                                          # v crece hacia afuera
        for i in range(10):
            k = i / 9
            zf, xo = -(4.25 - round(2.75 * k * 4) / 4), 14.5 - round(5.0 * k * 4) / 4
            L.B(X(-9.5), i * 4, zf, X(xo), (i + 1) * 4, 4, "yesoT")
        L.B(X(-9.75), 39.5, -2.0, X(10.0), 40.5, 4, "oroT")
        for i, (y, z, g) in enumerate(((40.5, 1.75, 0), (41.5, 2.0, 0.25), (42.5, 2.5, 0.75), (43.5, 3.0, 1.0))):
            L.B(X(-9.5 - g), y, -z, X(9.75 + g), y + 1, 4, "lapisT")
        L.B(X(-10.75), 44.5, -3.25, X(11.0), 45.25, 4, "oroT")
        P = L.piel("frente")
        a, b = plano(P)
        v = -s * a                                                    # hacia afuera, en cubitos
        W, H = 104, 160
        q = Dib(W, H)
        bloques(q, 0, 12, W, 16, 8)
        q.rec("k", 0, 16, W, 17)
        x = 0
        while x < W:
            for c, w in (("b", 3), ("w", 1), ("o", 3), ("k", 1), ("c", 8), ("k", 1), ("o", 3), ("w", 1)):
                q.rec(c, x, 0, min(W, x + w), 12)
                x += w
        fig, cx = figura(86, "rey", piel="r", falda="w", brazos="cetro")
        q.pega(fig, 46 - cx, 17, contorno=None)
        for i, (g, h0) in enumerate(((78, 60), (87, 60))):
            columna_glifos(q, g, h0 - 30, 100, 151 + i, colores="kbc")
        for x, h in ((74, 16), (80, 24), (87, 14)):
            q.lin("g", (x + 2, 17), (x + 2, 17 + h - 6))
            flor(q, x + 2, 17 + h - 6, 1.8)
        q.rec("k", 0, 106, W, 107)
        bloques(q, 0, 107, W, 111, 8, "cwbwto")
        q.rec("k", 0, 111, W, 112)
        A = Dib(W, 46)
        alas(A, 47, 28, 36, 4.0, 1)
        alas(A, 47, 28, 36, 4.0, -1)
        escarabajo(A, 47, 18, 2.9, patas=1)
        q.pega(A, 0, 114)
        pinta(P, q.letras() if s < 0 else q.letras()[:, ::-1], -s * 14, 0, sobre=("yesoT",))
        c = np.floor((a + 400) / 3).astype(int) % 4                    # cornisa de palmetas
        for i, m in enumerate(("lapisT", "linoT", "terraT", "turqT")):
            P.mat(P.mats("lapisT") & (b > 162) & (c == i), m, 0)
        P.tono(P.rect(-200, 162, 200, 178) & (np.floor(a + 400).astype(int) % 3 == 0), -1.6)
        for lado in ("der", "izq"):
            R = L.piel(lado)
            sillares(R, L.r, (8, 11), (12, 22), ("yesoT",), fuerza=0.8)
            ra, rb = plano(R)
            R.mat(R.mats("lapisT") & (np.floor((ra + 400) / 3).astype(int) % 2 == 0), "terraT", 0)
        F = Dib(W, H)
        F.pega(fig, 46 - cx, 17, contorno=None)
        F.pega(A, 0, 114)
        desgasta(L, "frente", 0.12, 6, 21, zona=~dilata(pinta(P, F.letras() if s < 0 else F.letras()[:, ::-1], -s * 14, 0, seca=True), 2))
        filos(L, ("yesoT", "oroT", "lapisT"), luz=0.5, sombra=0.7, canto=0.6)
        polvillo(L, 12, 1.8, ("frente", "der", "izq"))
        sin_caras(L, "atras")
        L.sin_piso()
        # astas con banderines
        T = Zs(18, 52, 6, 143, m=0)
        T.B(-0.5, 0, -0.5, 0.5, 49, 0.5, "maderaT", 0.6)
        T.B(-0.75, 49, -0.75, 0.75, 50.5, 0.75, "oroT")
        T.B(-0.25, 50.5, -0.25, 0.25, 51.5, 0.25, "oroT", 1)
        for i, (x, y, h, z) in enumerate(((0.5, 45.0, 3.5, 0), (2.0, 45.25, 3.0, 0.25), (3.5, 45.0, 2.75, 0.25), (5.0, 45.25, 2.0, 0), (6.5, 45.75, 1.25, -0.25))):
            T.B(X(x), y, z - 0.25, X(x + 1.5), y + h, z + 0.25, "terraT", 0.4)
            T.B(X(x), y + h * 0.5 - 0.25, z - 0.25, X(x + 1.5), y + h * 0.5 + 0.25, z + 0.25, "oroT", 0.4)
        for lado in CUATRO_:
            R = T.piel(lado)
            for y in (20, 60, 100, 140, 176):
                raya(R, y, y + 3, "oroT", 0, sobre=("maderaT",))
        filos(T, luz=0.6, sombra=0.7, canto=0.8)
        T.sin_piso()
        return [P4(L), P4(T, (X(-8.0), 0, -5.0))]
    return f


def portal():
    """La puerta de la tumba (30 × 34 × 9): jambas con jeroglíficos y cornisa. Se pasa por x ±12, y 0–19.75."""
    L = Zs(34, 35, 14, 145, m=0)
    for s in (-1, 1):
        L.B(s * 12, 0, -4.0, s * 15.25, 31, 4.5, "yesoT")
        L.B(s * 12, 0, -4.5, s * 13.5, 20.0, -4.0, "arenaT")
    L.B(-15.25, 20.0, -4.0, 15.25, 31, 4.5, "yesoT")
    L.B(-13.5, 20.0, -4.5, 13.5, 21.5, -4.0, "arenaT")
    L.B(-15.5, 30.5, -4.5, 15.5, 31.5, 4.5, "oroT")
    for i, (y, z, g) in enumerate(((31.5, 4.25, 0), (32.25, 4.5, 0.25), (33.0, 5.0, 0.75))):
        L.B(-15.25 - g, y, -z, 15.25 + g, y + 0.75, 4.5, "lapisT")
    L.B(-16.25, 33.75, -5.25, 16.25, 34.5, 4.5, "oroT")
    P = L.piel("frente")
    a, b = plano(P)
    q = Dib(122, 124)
    for x, k in ((0, 160), (113, 161)):
        columna_glifos(q, x, 0, 82, k, colores="kbck")
    bloques(q, 0, 118, 122, 122, 7)
    q.rec("k", 0, 117, 122, 118).rec("k", 0, 86, 122, 87)
    bloques(q, 0, 82, 122, 86, 7, "cwbwto")
    pinta(P, q, 0, 0, sobre=("yesoT",))
    c = np.floor((a + 400) / 3).astype(int) % 4
    for i, m in enumerate(("lapisT", "linoT", "terraT", "turqT")):
        P.mat(P.mats("lapisT") & (b > 125) & (c == i), m, 0)
    P.tono(P.rect(-200, 126, 200, 135) & (np.floor(a + 400).astype(int) % 3 == 0), -1.6)
    q = Dib(6, 80)
    for i in range(11):
        glifo(q, i * 5 + 3, 0, i * 7 + 1, "b" if i % 2 else "c")
    for s in (-1, 1):
        pinta(P, q, s * 51, 0, sobre=("arenaT",))
    for lado in ("der", "izq"):
        R = L.piel(lado)
        sillares(R, L.r, (8, 11), (12, 20), ("yesoT",), fuerza=0.8)
    P2 = L.piel("abajo")
    P2.mat(P2.mats("yesoT", "arenaT"), "lapisT", -1.4)
    desgasta(L, "frente", 0.09, 5, 17)
    filos(L, ("yesoT", "oroT", "lapisT", "arenaT"), luz=0.6, sombra=0.7, canto=0.7)
    polvillo(L, 10, 1.6, ("frente", "der", "izq"))
    sin_caras(L, "atras")
    return [P4(L)]


def obelisco():
    """Obelisco de granito negro con letras de oro y punta encendida (4.25 × 27.5)."""
    L = Zs(6, 28, 6, 147, m=0)
    G = L.gemelo(0.3)
    L.B(-2.25, 0, -2.25, 2.25, 1.0, 2.25, "arenaT")
    L.B(-2.0, 1.0, -2.0, 2.0, 2.0, 2.0, "arenaT")
    for y0, y1, w in ((2, 9, 1.75), (9, 17, 1.5), (17, 24, 1.25)):
        L.B(-w, y0, -w, w, y1, w, "negroT")
    for i, w in enumerate((1.5, 1.25, 1.0, 0.75, 0.5, 0.25)):
        L.B(-w, 24 + i * 0.5, -w, w, 24.5 + i * 0.5, w, "oroT", 0.6)
    for n, lado in enumerate(CUATRO_):
        P = L.piel(lado)
        q = Dib(5, 86)
        for i in range(12):
            glifo(q, i * 5 + n, 0, i * 7, "o")
        pinta(P, q, 0, 11, sobre=("negroT",))
        raya(P, 94, 96, "oroT", 0.2, sobre=("negroT",))
        P.luz(G, P.rect(-10, 98, 10, 108) & P.mats("oroT"), "solT", surco=0)
    filos(L, luz=0.8, sombra=0.8, canto=1.0)
    L.sin_piso()
    return [P4(L), P4(G)]


def pebetero(alto):
    """Tazón de fuego de oro y lapislázuli. alto = 4.5 (de pie) o 2 (bajo)."""
    def f():
        L = Zs(7, 6, 7, 149, m=0)
        if alto > 3:
            redondo(L, 2.0, 0, 0.75, "arenaT")
            redondo(L, 1.25, 0.75, 1.5, "lapisT")
            redondo(L, 1.0, 1.5, 2.25, "oroT")
            redondo(L, 1.75, 2.25, 3.0, "lapisT")
            redondo(L, 2.5, 3.0, 4.5, "oroT")
        else:
            redondo(L, 1.5, 0, 0.5, "oroT", -0.6)
            redondo(L, 2.5, 0.5, 2.0, "oroT")
        x, _, z = L.xyz(0.5)
        y = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None] / L.f
        L.forma((x ** 2 + z ** 2 < 4.3) & (y > alto - 0.5) & (y < alto), None)
        carbones_t(L, 2.0, alto - 0.5)
        for lado in CUATRO_:
            P = L.piel(lado)
            a, _ = plano(P)
            t = int(alto * 4)
            raya(P, t - 4, t - 2, "lapisT", 0, sobre=("oroT",))
            P.mat(P.rect(-100, t - 4, 100, t - 2) & P.mats("lapisT") & (np.floor((a + 200) / 2).astype(int) % 3 == 0), "terraT", 0.4)
        filos(L, luz=0.8, sombra=0.8, canto=1.0)
        L.sin_piso()
        return [P4(L)]
    return f


def procesion(s):
    """Pared del pasillo (23 × 20): dioses que caminan hacia la tumba. s = 1 van a la derecha."""
    def f():
        L = Zs(23, 20, 1, 151 if s > 0 else 152, m=0)
        L.B(-11.5, 0, -0.5, 11.5, 20, 0, "yesoT")
        q = Dib(92, 80)
        q.rec("m", 0, 0, 92, 80).rec("k", 0, 0, 92, 2)
        x = 0
        while x < 92:
            for c, w in (("b", 2), ("w", 1), ("o", 2), ("k", 1), ("c", 5), ("k", 1), ("o", 2), ("w", 1)):
                q.rec(c, x, 2, min(92, x + w), 9)
                x += w
        q.rec("k", 0, 9, 92, 10).rec("o", 0, 10, 92, 12).rec("k", 0, 12, 92, 13)
        quien = (("rey", "r", "w", "ofrenda", False), ("diosa", "o", "c", "alza", True), ("chacal", "n", "o", "cetro", False)) if s > 0 else (("rey", "r", "w", "ofrenda", False), ("halcon", "r", "w", "cetro", False), ("ibis", "r", "w", "cetro", False))
        for i, (c, p, fa, br, mu) in enumerate(quien):
            fig, cx = figura(46, c, piel=p, falda=fa, brazos=br, mujer=mu)
            q.pega(fig, 70 - i * 28 - cx, 13, contorno=None)
        bloques(q, 0, 70, 92, 74, 7)
        q.rec("k", 0, 69, 92, 70).rec("k", 0, 74, 92, 75).rec("B", 0, 75, 92, 80)
        pinta(L.piel("frente"), q.letras() if s > 0 else q.letras()[:, ::-1], 0, 0)
        desgasta(L, lleno=0.09, grietas=3, zona=L.piel("frente").rect(-200, 67, 200, 200) | L.piel("frente").rect(-200, 0, 200, 13))
        polvillo(L, 8, 1.6)
        for lado in ("atras", "arriba", "abajo"):
            sin_caras(L, lado)
        return [P4(L)]
    return f


PIEZAS = {
    "MuroAnubis": muro_t(escena_dios("chacal", "n", "o", "cetro", 11), 11),
    "MuroHorus": muro_t(otro_lado(escena_dios("halcon", "r", "w", "cetro", 12)), 12),
    "MuroRey": muro_t(escena_dios("rey", "r", "w", "ofrenda", 13), 13),
    "MuroIsis": muro_t(otro_lado(escena_dios("diosa", "o", "c", "alza", 14, mujer=True)), 14),
    "MuroBarca": muro_t(escena_barca, 15),
    "MuroAlas": muro_t(escena_alas, 16),
    "MuroNicho": muro_t(escena_nicho, 17),
    "FrisoT": friso,
    "PilastraT": pilastra,
    "PuertaSol": puerta("sol"),
    "PuertaRey": puerta("rey"),
    "TapaFaraon": tapa_faraon,
    "AtaudT": ataud_pie,
    "BasaT": basa_t,
    "PilarRey": pilar("rey"),
    "PilarAnubis": pilar("anubis"),
    "SolAlado": sol_alado(16, 2.0, 11.0, 4.5, 5.25, 61),
    "SolChico": sol_alado(10, 1.0, 5.0, 2.25, 2.5, 62, cobras=False),
    "AnubisT": anubis,
    "CajaFaraon": caja_faraon,
    "GradasT": gradas,
    "MuroAngosto": muro_t(escena_papiros(171), 18, MW=48),
    "EsquinaT": muro_t(escena_papiros(173), 19, MW=26),
    "MontonA": monton(25, 12.5, 11.5, 6, 91, cosas_a),
    "MontonB": monton(19, 9.5, 8.5, 4, 92, cosas_b),
    "CofreT": cofre,
    "VasosT": vasos,
    "DunaT": duna,
    "PisoT": piso_ojo,
    "CaminoT": camino,
    "LosasT": losas_t(133, 0.16, 3),
    "LosasTB": losas_t(134, 0.3, 5),
    "SelloT": sello_t,
    "CieloT": cielo_t,
    "PilonT": pilon(1),
    "PilonTB": pilon(-1),
    "PortalT": portal,
    "ObeliscoT": obelisco,
    "PebeteroT": pebetero(4.5),
    "CuencoT": pebetero(2),
    "PasilloT": procesion(1),
    "PasilloTB": procesion(-1),
}


def main():
    a = [x for x in sys.argv[1:]]
    solo = None
    carpeta = "sal"
    for x in a:
        if x.split(",")[0] in PIEZAS:
            solo = x.split(",")
        else:
            carpeta = x
    if solo:
        carpeta = "sal/Tumba_tmp"
    f = hacer_g("Tumba", PIEZAS, carpeta, solo)
    for z in f["piezas"]:
        print(f"  {z['nombre']:16s} {z['tam'][0] * 2:6.1f} × {z['tam'][1] * 2:5.1f} × {z['tam'][2] * 2:5.1f}   {z['triangulos']:5d} tri  {'luz ' + z['color'] if z['luz'] else ''}")


if __name__ == "__main__":
    main()
