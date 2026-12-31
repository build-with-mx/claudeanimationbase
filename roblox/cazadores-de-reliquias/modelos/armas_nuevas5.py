"""La Serpiente Emplumada lista para el juego.
Uso: armas_nuevas5.py [poder|armas|todo] [fotos]
Kits: PoderSerpiente (8 cubitos = 1 stud): cabeza, mandíbula, tramo, cola y pluma suelta, en plumaje de quetzal y de guacamaya.
      Armas6 (16 cubitos = 1 stud): la Pluma Real, lo que se le suma despierta y el huevo de mosaico."""
from armas import *
import math
import armas_nuevas2 as _B
import armas_nuevas3 as _C
import lobo_cristal as _W

lienzo, Z, ZZ, pon, cajas = _W.lienzo, _W.Z, _W.ZZ, _W.pon, _W.cajas


def sobre(L, si, mat, t=0, solo=None):
    """Pinta sin agregar forma."""
    _W.pinta(L, si, mat, t, solo)


def rnd(i, j=0, s=0):
    v = math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453
    return v - math.floor(v)


AMBAR, AGUA = "#FFB43C", "#5CF0D8"
for _n, _m in {
    "sTur": Material(["#063A44", "#0B6674", "#16A0A8", "#35D2CC", "#8CF2E4"], base=2, rugoso=.6, ruido=.2, filo=.8),
    "sEsm": Material(["#0B3B2A", "#14694A", "#22A06A", "#57D08E", "#8CE8B4"], base=2, rugoso=.6, ruido=.2, filo=.8),
    "sCor": Material(["#7A2430", "#C8483C", "#FF7A68", "#FFB4A0"], base=2, rugoso=.6, ruido=.15, filo=.7),
    "sPanza": Material(["#9C6C1C", "#C8922C", "#E8B648", "#FFD46C", "#FFE596", "#FFF3C4"], base=3, metal=.25, rugoso=.45, ruido=.25, filo=1.0),
    "sOro": Material(["#7A4A10", "#A86C18", "#D69A2C", "#F4BC48", "#FFD264", "#FFE89A", "#FFF8D4"], base=4, metal=.4, rugoso=.35, ruido=.25, filo=1.2),
    "sOsc": Material(["#021A20", "#04303A", "#07505C", "#0B6674"], base=1, rugoso=.8, ruido=.2, filo=.5),
    "sFau": Material(["#3A0E1E", "#5E1628", "#8A2234", "#B43444", "#D85460"], base=2, ruido=.3, filo=.6),
    "sDien": Material(["#B8B090", "#DCD6BC", "#F4F0DE", "#FFFFFF"], base=2, ruido=.2, filo=.8),
    "sNeg": Material(["#05060B", "#0B0D16", "#141724", "#1E2233"], base=1, ruido=.2, filo=.6),
    "sOjo": Material(["#A85A08", "#E08A14", "#FFB43C", "#FFD88A"], base=2, ruido=.1, filo=.6),
    "sAmbar": Material(luz=AMBAR, derrame=1, fuerza=.4),
    "gEsc": Material(["#4A0A18", "#96182A", "#E0382E", "#FF6A48", "#FF9A78"], base=2, rugoso=.6, ruido=.2, filo=.8),
    "gAma": Material(["#8A4A08", "#E09A18", "#FFD446", "#FFEFA0"], base=2, rugoso=.6, ruido=.2, filo=.8),
    "gCob": Material(["#101C5A", "#1E3CA8", "#3C74F0", "#8CB8FF"], base=2, rugoso=.6, ruido=.2, filo=.8),
    "gMar": Material(["#8A7A66", "#D8C8A8", "#FFF4DC"], base=1, rugoso=.6, ruido=.2, filo=.8),
    "gOsc": Material(["#1C0308", "#360612", "#5A0C1C", "#96182A"], base=1, rugoso=.8, ruido=.2, filo=.5),
    "gAgua": Material(luz=AGUA, derrame=1, fuerza=.4),
}.items():
    material(_n, _m)

# quién es quién en cada plumaje
QUETZAL = dict(lomo="sTur", seg="sEsm", punta="sCor", panza="sPanza", osc="sOsc", ojo="sAmbar", banda=None, cara=None, h1="mezcla", h2="sEsm")
GUACAMAYA = dict(lomo="gEsc", seg="gAma", punta="gCob", panza="gMar", osc="gOsc", ojo="gAgua", banda="gAma", cara="gMar", h1="gAma", h2="gCob")
R_ = dict(QUETZAL)


def con(plumaje, f):
    """Esculpe f con ese plumaje."""
    def g():
        R_.clear(); R_.update(plumaje)
        try:
            return f()
        finally:
            R_.clear(); R_.update(QUETZAL)
    return g


# ═════════════════════ 1 · EL PODER: LA SERPIENTE ═════════════════════
def pluma(L, raiz, d, w, largo, ancho, grueso=1.0, paso=1, mat="sTur", punta="sCor", otro="sEsm", corte=.72, raquis="sOro", banda=None):
    """Una pluma plana: nace en `raiz`, crece hacia `d`, se ensancha hacia `w` y termina en punta de otro color. Raquis de oro por las dos caras.
    paso=2 la hace de cuadros dobles (menos escalones)."""
    x, y, z = L.xyz
    d = np.array(d, float); d /= np.linalg.norm(d)
    w = np.array(w, float); w -= d * (w @ d); w /= np.linalg.norm(w)
    n = np.cross(d, w)
    q = lambda v, o: (np.floor((v - o) / paso) * paso + paso / 2.0) if paso > 1 else (v + .5 - o)
    X, Y, Zz = q(x, raiz[0]), q(y, raiz[1]), q(z, raiz[2])
    u = X * d[0] + Y * d[1] + Zz * d[2]
    a = X * w[0] + Y * w[1] + Zz * w[2]
    v = X * n[0] + Y * n[1] + Zz * n[2]
    f = u / float(largo)
    medio = ancho * np.minimum(1, .5 + 2.4 * f) * np.where(f < .68, 1.0, np.maximum(.3, 1 - (f - .68) / .32 * .75))
    si = (u >= -1) & (f <= 1) & (np.abs(a) <= np.maximum(medio, .55)) & (np.abs(v) <= grueso)
    si = np.broadcast_to(si, L.m.shape) & (L.m == 0)
    F = np.broadcast_to(f, L.m.shape); A = np.broadcast_to(np.abs(a), L.m.shape)
    L.m[si] = NUM[mat]; L.t[si] = np.where(F[si] < .3, -1.2, 0)
    if banda:
        b = si & (F > .42) & (F <= corte)
        L.m[b] = NUM[banda]; L.t[b] = 0
    else:
        b = si & (F < .22) & (A >= 1.2)
        L.m[b] = NUM[otro]; L.t[b] = 0
    p = si & (F > corte)
    L.m[p] = NUM[punta]; L.t[p] = np.where(F[p] > .9, 1.5, 0)
    if raquis:
        r = si & (A < 1.2) & (F <= corte)
        L.m[r] = NUM[raquis]; L.t[r] = 1


CORONA = [(-90, 21, 0), (-59, 26, 2), (-39, 24, 1), (-18, 30, 3), (0, 33, 4), (18, 28, 2), (40, 24, 3), (60, 28, 1), (90, 20, 0)]     # ángulo de abanico, largo, cuánto se echa atrás de más


def s_cabeza(corona=True):
    H = lienzo(-36, -10, -48, 36, 48, 30, 201, "sFau")
    p, e = R_["lomo"], "sOro"
    cajas(H, [(-13, -3, -18, 13, 13, 0), (-11, 13, -16, 11, 15, 0), (-16, -3, -28, 16, 10, -16), (-13, -3, -34, 13, 11, -18),
              (-11, -3, -40, 11, 8, -34), (-9, -3, -44, 9, 5, -40)], p)
    cajas(H, [(9, 11, -31, 15, 14, -15), (10, 14, -28, 14, 15, -18)], p, par=True)               # cejas, con el arco alto
    x, y, z = H.xyz
    X, Y, Zz = (np.broadcast_to(v, H.m.shape) for v in (x, y, z))
    es = H.m == NUM[p]
    H.t[es] = ((((Zz + 200) // 3 + (Y + 50) // 3) % 2) * 1.0 - .5)[es] - np.clip((Y[es] - 2) / 6.0, -1, 1)
    if R_["cara"]:                                                                               # la guacamaya lleva la cara clara, con rayitas
        sobre(H, ZZ(H, 12, -1, -36, 17, 9, -17), R_["cara"], 0, p)
        sobre(H, ZZ(H, 12, 1, -36, 17, 2, -29), p, 0, R_["cara"]); sobre(H, ZZ(H, 12, 4, -36, 17, 5, -30), p, 0, R_["cara"])
        sobre(H, Z(H, -12, 5, -48, 12, 9, -34), R_["seg"], 0, p)                                 # y el hocico amarillo
    sobre(H, Z(H, -17, -3, -50, 17, 0, 2), "sPanza", 0, p)                                       # labio de oro
    sobre(H, Z(H, -17, -3, -50, 17, 0, 2), "sPanza", 0, R_["cara"] or p)
    sobre(H, Z(H, -17, -3, -50, 17, -2, 2), "sFau", 0)                                           # paladar
    # la nuca: oscura, con un collar de oro del que nace la corona
    sobre(H, Z(H, -14, -3, -1, 14, 16, 1), R_["osc"], 0)
    sobre(H, Z(H, -14, 0, -4, 14, 16, -1), e, 1, p); sobre(H, Z(H, -14, 0, -5, 14, 16, -4), e, -2, p)
    # escamas de oro en la frente: placas alzadas que bajan al hocico
    for (x0, y0, z0, x1, y1, z1), t in (((-6, 15, -15, 6, 16, -5), 0), ((-7, 11, -32, 7, 12, -19), 0), ((-4, 12, -28, 4, 13, -20), 1)):
        pon(H, Z(H, x0, y0, z0, x1, y1, z1), e, t)
    for zz in range(-46, -4, 4):
        sobre(H, Z(H, -8, 4, zz, 8, 17, zz + 1), e, -2, e)
    sobre(H, Z(H, -1, 4, -48, 1, 17, -4), e, 2, e)
    # ojos bajo la ceja: salen de la cara para verse desde arriba y desde atrás
    pon(H, ZZ(H, 15, 3, -27, 17, 11, -18), "sNeg"); pon(H, ZZ(H, 16, 4, -26, 18, 11, -19), R_["ojo"])
    pon(H, ZZ(H, 17, 4, -24, 18, 10, -22), "sNeg")
    sobre(H, ZZ(H, 4, 4, -45, 6, 6, -42), "sNeg", 0)                                             # narices pintadas
    # colmillos cortos y dientes
    pon(H, ZZ(H, 7, -7, -42, 9, -3, -40), "sDien", 1); pon(H, ZZ(H, 7, -8, -42, 8, -7, -41), "sDien", 1)
    for zz in (-33,):
        pon(H, ZZ(H, 9, -5, zz, 10, -3, zz + 2), "sDien", 0)
    # corona: plumas disparejas en abanico alrededor de la nuca, echadas hacia atrás
    if corona:
        for i, (a, largo, atras) in enumerate(CORONA):
            r = math.radians(a)
            raiz = (10 * math.sin(r), 3 + 10 * math.cos(r), -4)
            d = (math.sin(r) * .8, math.cos(r) * .8, .62 + atras * .05)
            if R_["banda"]:
                k = dict(mat=R_["lomo"], banda=R_["banda"], punta=R_["punta"])
            else:
                k = dict(mat=R_["lomo"] if i % 2 else R_["seg"], otro=R_["seg"] if i % 2 else R_["lomo"], punta=R_["punta"])
            pluma(H, raiz, d, (math.cos(r), -math.sin(r), 0), largo, 3.4 if largo > 26 else 3.0, 1.0, 2, **k)
    return H


def s_mandibula():
    Q = lienzo(-17, -12, -48, 17, 4, 6, 202, "sFau")
    pz = R_["panza"]
    cajas(Q, [(-14, -9, -26, 14, -3, 2), (-11, -8, -36, 11, -3, -26), (-9, -7, -42, 9, -3, -36), (-11, -10, -22, 11, -9, 0)], pz)
    x, y, z = Q.xyz
    es = Q.m == NUM[pz]
    Q.t[es] = ((((np.broadcast_to(z, Q.m.shape) + 200) // 4) % 2) * 1.2 - .6)[es]              # anillos de la panza
    sobre(Q, ZZ(Q, 9, -6, -50, 17, -3, 4), R_["lomo"], -1, pz)                                   # costado
    sobre(Q, Z(Q, -12, -4, -41, 12, -3, 2), "sFau", 1); sobre(Q, Z(Q, -3, -4, -38, 3, -3, -8), "sCor", 0, "sFau")
    for zz in (-35, -30, -25):
        pon(Q, ZZ(Q, 7, -3, zz, 8, -1, zz + 2), "sDien", 0)
    pon(Q, ZZ(Q, 5, -3, -41, 7, 0, -39), "sDien", 1)
    return Q


PASO = 26             # cubitos: cada cuánto se repite el tramo (3.25 studs)
ASOMA = 7             # lo que asoma el cuello de adentro por cada punta (0.875 studs)


def cuerpo_serp(L, z0, z1, k=1.0, p=None):
    """El tubo de ocho lados."""
    a, b, c = int(round(13 * k)), int(round(11 * k)), int(round(8 * k))
    h, i, j = int(round(5 * k)), int(round(8 * k)), int(round(10 * k))
    cajas(L, [(-a, -h, z0, a, h, z1), (-b, -i, z0, b, i, z1), (-c, -j, z0, c, j, z1)], p or R_["lomo"])
    return a, b, c, h, i, j


def cuello(L, z0, z1):
    """El cuello de adentro: plumas oscuras, un poco más angosto que el tramo. Es lo que se ve cuando la serpiente dobla."""
    o = R_["osc"]
    cajas(L, [(-11, -4, z0, 11, 4, z1), (-8, -8, z0, 8, 8, z1)], o)
    x, y, z = L.xyz
    Y, Zz = np.broadcast_to(y, L.m.shape), np.broadcast_to(z, L.m.shape)
    es = L.m == NUM[o]
    L.t[es] = np.where(((Zz + 400 + ((Y + 52) // 4 % 2) * 2) % 4) == 0, 1.5, np.where(Y > 3, .6, -.3))[es]


def pinta_serp(L):
    """Hileras de plumas grandes que se enciman hacia atrás; abajo, la panza en anillos."""
    x, y, z = L.xyz
    Y, Zz = np.broadcast_to(y, L.m.shape), np.broadcast_to(z, L.m.shape)
    p = NUM[R_["lomo"]]
    es = L.m == p
    fila = (Y + 50) // 5                                    # y = 5…9 lomo, 0…4 segunda hilera, −5…−1 tercera
    zc = Zz + 400 + (fila % 2) * 4
    zl, yl = zc % 8, (Y + 50) % 5
    t = np.where(zl == 0, -1.6, np.where(zl == 7, 1.0, np.where(yl == 0, -.9, np.where(yl == 4, .3, (zl - 3.5) * .12)))) - np.where(Y >= 5, .7, 0)
    L.t[es] = t[es]
    uno = es & (fila == 10)
    if R_["h1"] == "mezcla":
        uno = uno & ((zc // 8) % 3 == 0)
        L.m[uno] = NUM[R_["seg"]]
    else:
        L.m[uno] = NUM[R_["h1"]]
    dos = es & (fila == 9)
    L.m[dos] = NUM[R_["h2"]]
    bajo = es & (Y < -5)
    L.m[bajo] = NUM[R_["panza"]]; L.t[bajo] = ((((Zz + 400) // 4) % 2) * 1.2 - .4)[bajo]


def plumas_lomo(L, z0, k=1.0, n=2, largo=13, lados=True):
    """Plumas alzadas: las del lomo, una tras otra, y una larga en cada hombro."""
    j, i, b = int(round(10 * k)), int(round(8 * k)), int(round(11 * k))
    m, o, c = R_["lomo"], R_["seg"], R_["punta"]
    for q in range(n):
        a = z0 + q * largo
        w = max(2, int(round(4 * k)))
        ml = m if R_["banda"] else o
        pon(L, Z(L, -w, j, a + 1, w, j + 1, a + largo - 3), ml, 0); pon(L, Z(L, -w + 1, j, a + largo - 3, w - 1, j + 1, a + largo), R_["banda"] or ml, 0)
        pon(L, Z(L, -1, j, a + largo, 1, j + 1, a + largo + 2), c, 0)
        sobre(L, Z(L, -1, j, a + 1, 1, j + 1, a + largo - 3), "sOro", 0, ml)
    if lados:
        a2, l2 = z0 + 4, n * largo - 6
        pon(L, ZZ(L, b, 1, a2, b + 1, i, a2 + l2 - 4), o, 0); pon(L, ZZ(L, b, 2, a2 + l2 - 4, b + 1, i - 1, a2 + l2 - 1), c, 0)
        sobre(L, ZZ(L, b, i // 2 + 1, a2, b + 1, i // 2 + 2, a2 + l2 - 4), o, 2, o)


def s_tramo():
    T = lienzo(-16, -12, -22, 16, 14, 24, 203, "sFau")
    cuerpo_serp(T, -13, 13)
    pinta_serp(T)
    plumas_lomo(T, -13)
    pon(T, Z(T, -16, -12, 13, 16, 14, 24), None)             # nada alzado pasa de la punta
    cuello(T, -13 - ASOMA, 13 + ASOMA)
    return T


def s_cola():
    C = lienzo(-34, -14, -22, 34, 34, 78, 204, "sFau")
    for q, (z0, z1, k) in enumerate(((-14, -4, 1.0), (-4, 6, .8), (6, 16, .6), (16, 24, .42))):
        cuerpo_serp(C, z0, z1, k)
    pinta_serp(C)
    plumas_lomo(C, -14, 1.0, 1, 10, False); plumas_lomo(C, -4, .8, 1, 10, False)
    # penacho: cinco plumas disparejas en un solo abanico tendido
    for i, (a, largo, sube) in enumerate(((-44, 26, .1), (-21, 38, .3), (3, 46, .16), (24, 33, .38), (46, 23, .04))):
        r = math.radians(a)
        if R_["banda"]:
            k = dict(mat=R_["lomo"], banda=R_["banda"], punta=R_["punta"])
        else:
            k = dict(mat=R_["lomo"] if i % 2 == 0 else R_["seg"], otro=R_["seg"] if i % 2 == 0 else R_["lomo"], punta=R_["punta"])
        pluma(C, (4 * math.sin(r), 0, 20), (math.sin(r), sube, math.cos(r)), (math.cos(r), 0, -math.sin(r)), largo, 3.6 if largo > 30 else 3.0, 1.0, 2, **k)
    cuello(C, -14 - ASOMA, -10)
    return C


def s_pluma():
    """Pluma suelta, acostada: punta a −Z, lo ancho en X. Raquis de oro, dos muescas disparejas y la punta de otro color."""
    P = lienzo(-6, 0, -22, 6, 3, 22, 205, "sOro")
    m, o, c = R_["lomo"], R_["seg"], R_["punta"]
    for z0, z1, w in ((-22, -19, 2), (-19, -15, 4), (-15, 12, 6), (12, 22, 1)):
        pon(P, Z(P, -w, 0, z0, w, 1, z1), m, 0)
    pon(P, Z(P, 3, 0, -1, 6, 1, 1), None); pon(P, Z(P, -6, 0, -9, -4, 1, -7), None)       # las dos muescas
    x, y, z = P.xyz
    X, Zz = np.broadcast_to(x, P.m.shape), np.broadcast_to(z, P.m.shape)
    A = np.where(X >= 0, X, -X - 1)
    es = P.m == NUM[m]
    u = A + ((Zz + 100) % 4) * .5                              # las barbas se enciman en dientes de sierra
    if R_["banda"]:
        P.m[es & (Zz < 2 + A * .7)] = NUM[R_["banda"]]
    else:
        P.m[es & (u < 3.2)] = NUM[o]
    P.m[es & (Zz < -13 + A * .7)] = NUM[c]
    P.t[es] = np.where(A == 5, 1.4, np.where((Zz + A) % 4 == 0, -.8, .2))[es]
    pon(P, Z(P, -1, 0, -15, 1, 3, 22), "sOro", 1)                                        # el raquis, alzado, y el cañón
    sobre(P, Z(P, -1, 0, 12, 1, 3, 22), "sOro", -1.5)
    return P


def piezas_poder():
    return dict(SerpienteCabeza=(con(QUETZAL, s_cabeza), 1500), SerpienteMandibula=(con(QUETZAL, s_mandibula), 170), SerpienteTramo=(con(QUETZAL, s_tramo), 270),
                SerpienteCola=(con(QUETZAL, s_cola), 1000), PlumaGrande=(con(QUETZAL, s_pluma), 90),
                SerpienteCabezaRoja=(con(GUACAMAYA, s_cabeza), 1500), SerpienteMandibulaRoja=(con(GUACAMAYA, s_mandibula), 170), SerpienteTramoRojo=(con(GUACAMAYA, s_tramo), 270),
                SerpienteColaRoja=(con(GUACAMAYA, s_cola), 1000), PlumaGrandeRoja=(con(GUACAMAYA, s_pluma), 90))


# origen de cada pieza, en cubitos: la nuca, la bisagra, el centro del tramo, la cara de adelante de la cola
ORIGEN_S = dict(SerpienteCabeza=(0, 0, 0), SerpienteMandibula=(0, -3, -2), SerpienteTramo=(0, 0, 0), SerpienteCola=(0, 0, -14), PlumaGrande=(0, 1.5, 0))
ROJA = dict(SerpienteCabeza="SerpienteCabezaRoja", SerpienteMandibula="SerpienteMandibulaRoja", SerpienteTramo="SerpienteTramoRojo", SerpienteCola="SerpienteColaRoja", PlumaGrande="PlumaGrandeRoja")
for _a, _b in ROJA.items():
    ORIGEN_S[_b] = ORIGEN_S[_a]


def kit8(nombre, piezas, origenes=None, carpeta="sal", escala=8):
    M = Modelo(nombre, escala)
    for n, (f, _) in piezas.items():
        M.pieza(n, "", (origenes or {}).get(n, (0, 0, 0)), f())
    f = M.exportar(carpeta)
    t = {}
    for z in f["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2); a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    for n, a in t.items():
        tope = piezas[n][1]
        print("  %-24s %4d tri (tope %d)%s  %s   x %.2f…%.2f  y %.2f…%.2f  z %.2f…%.2f" % (n, a["tri"], tope, "  ¡PASA!" if a["tri"] > tope else "", " × ".join("%.2f" % (h - l) for l, h in zip(a["lo"], a["hi"])),
                                                                                     a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]))
    from PIL import Image
    print("  hoja de color:", Image.open(Path(carpeta) / f"{nombre}_color.png").size, " triángulos:", f["triangulos"])
    return t


def hacer_poder():
    return kit8("PoderSerpiente", piezas_poder(), ORIGEN_S)


# ───────── tender la serpiente sobre una curva ─────────
def curva(pts, n=40):
    """Curva suave que pasa por los puntos."""
    P = [np.array(p, float) for p in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    sal = []
    for i in range(1, len(P) - 2):
        for k in range(n):
            t = k / n
            sal.append(.5 * ((2 * P[i]) + (-P[i - 1] + P[i + 1]) * t + (2 * P[i - 1] - 5 * P[i] + 4 * P[i + 1] - P[i + 2]) * t * t + (-P[i - 1] + 3 * P[i] - 3 * P[i + 1] + P[i + 2]) * t ** 3))
    sal.append(P[-2])
    return np.array(sal)


def marco(t, arriba=(0, 1, 0)):
    """Giro que pone el frente (−Z) de una pieza mirando hacia t, con el lomo lo más cerca que se pueda de `arriba`."""
    zz = -np.array(t, float); zz /= np.linalg.norm(zz)
    xx = np.cross(arriba, zz); xx /= np.linalg.norm(xx)
    yy = np.cross(zz, xx)
    return np.array([xx, yy, zz]).T


def tender(pts, tramos, k=1.0, abre=18, cabeza=None, arribas=None, cola=None, cola_arriba=None, cabeza_arriba=None, roja=False):
    """La serpiente sobre una curva que ACABA en la nuca; se arma de la cabeza hacia atrás. Regresa [(pieza, origen, giro)].
    arribas: hacia dónde mira el lomo en cada punto de la curva. cola / cabeza: hacia dónde apuntan si no siguen la curva."""
    C = curva(pts)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    D, p = d[-1], PASO / 8.0 * k
    assert D >= tramos * p - 1e-6, "la curva mide %.2f y hacen falta %.2f" % (D, tramos * p)
    en = lambda s: np.array([np.interp(s, d, C[:, i]) for i in range(3)])
    if arribas is None:
        up = lambda s: np.array([0, 1.0, 0])
    else:
        A = np.array(arribas, float)
        dp = d[::40][:len(A)]
        up = lambda s: np.array([np.interp(s, dp, A[:, i]) for i in range(3)])
    nom = (lambda n: ROJA[n]) if roja else (lambda n: n)
    sal = []
    Rc = marco(cabeza if cabeza is not None else C[-1] - C[-10], cabeza_arriba if cabeza_arriba is not None else up(D))
    sal.append((nom("SerpienteCabeza"), C[-1], Rc))
    sal.append((nom("SerpienteMandibula"), C[-1] + Rc @ (np.array([0, -3, -2]) / 8.0 * k), Rc @ matriz_((-abre, 0, 0))))
    for i in range(tramos):
        a, b = en(D - (i + 1) * p), en(D - i * p)
        sal.append((nom("SerpienteTramo"), (a + b) / 2, marco(b - a, up(D - (i + .5) * p))))
    s = D - tramos * p
    sal.append((nom("SerpienteCola"), en(s), marco(cola if cola is not None else en(s + .3 * k) - en(max(0, s - .3 * k)), cola_arriba if cola_arriba is not None else up(s))))
    return sal


def matriz_(rot):
    import fotos_armas as F
    return F.matriz(rot)


def cosas_de(F, piezas, k=1.0):
    return [F.pon("PoderSerpiente", n, [float(v) for v in p], tuple(float(v) for v in _C.euler(R)), k, luces={}) for n, p, R in piezas]


def dobleces(piezas):
    """Ángulo entre cada pieza y la que sigue (cabeza, tramos, cola)."""
    ejes = [R[:, 2] for n, p, R in piezas if "Mandibula" not in n]
    return [float(np.degrees(np.arccos(np.clip(a @ b, -1, 1)))) for a, b in zip(ejes, ejes[1:])]


# ───────── fotos del poder ─────────
FONDO = "#1A2058"
LUZ = dict(desde=[30, 34, -30], radio=34, fuerza=2.6, base=1.05, cielo="#cfd8f0", piso="#3a3848", contraF=1.0, contraDesde=[-20, 10, 30])
FRANJAS = ((0, 5.5, "#5A3A92"), (5.5, 12, "#3A2E84"), (12, 21, "#272A72"))


def suelo(F, camara=None, mira=None, c="#262250", lejos=70):
    """Piso índigo y, detrás, el cielo en franjas lisas."""
    ex = [F.caja([400, .2, 400], [0, -.1, 0], c)]
    if camara is not None:
        d = np.array([mira[0] - camara[0], 0, mira[2] - camara[2]], float); d /= np.linalg.norm(d)
        o = np.array([mira[0], 0, mira[2]]) + d * lejos
        g = float(np.degrees(np.arctan2(d[0], d[2])))
        for y0, y1, col in FRANJAS:
            ex.append(F.caja([600, y1 - y0, .2], [float(o[0]), (y0 + y1) / 2, float(o[2])], col, neon=1.0, rot=[0, g, 0]))
    return ex


def junta(F, n, nombres, cols, w, h):
    from PIL import Image
    H = Image.new("RGB", (cols * w, -(-len(nombres) // cols) * h))
    for i, q in enumerate(nombres):
        H.paste(Image.open(F.SAL / f"{q}.png").convert("RGB"), ((i % cols) * w, (i // cols) * h)); (F.SAL / f"{q}.png").unlink()
    H.save(F.SAL / f"{n}.png")


def fotos_cerca():
    """Las piezas de cerca: de lado, tres cuartos, de atrás y desde la cámara del juego; y doblada 30° para ver el cuello."""
    import fotos_armas as F
    k = dict(ancho=900, alto=700, fondo="#3A4660", brillo=.3, brilloU=.9, luz=LUZ)

    def grupo(g, roja=False, dobla=0):
        pts = [(0, 0, 14.4 - i * 1.3) for i in range(12)]
        if dobla:                                                      # un arco parejo: `dobla` grados por tramo
            r = 3.25 / 2 / math.sin(math.radians(dobla / 2))
            pts = [(r - r * math.cos(a), 0, r * math.sin(a)) for a in np.linspace(math.radians(dobla) * 3.6, 0, 14)]
        ps = tender(pts, 3, roja=roja, abre=16)
        if dobla:
            print("   dobleces:", ["%.0f" % a for a in dobleces(ps)])
        G = F.matriz((0, g, 0))
        o = np.array([0, 0, 5.0])
        return cosas_de(F, [(n, G @ (p - o), G @ R) for n, p, R in ps]) + [F.pon("PoderSerpiente", "PlumaGrandeRoja" if roja else "PlumaGrande", list(G @ np.array([4.5, 2.5, -1.0])), (20, g + 30, 0), 1, luces={})]
    # la cabeza queda en (0, 0, −5) antes de girar
    vistas = ((90, False, 0, [0, 4, -60], [0, 1, 0], 20), (205, False, 0, [0, 12, -60], [2, 1.5, 4], 9), (180, False, 0, [0, 26, -54], [0, 1.5, 4.5], 9), (0, False, 30, [-10, 40, -44], [1, 0, 0], 17),
              (90, True, 0, [0, 4, -60], [0, 1, 0], 20), (205, True, 0, [0, 12, -60], [2, 1.5, 4], 9), (35, True, 0, [0, 6, -60], [-2.5, 1, -4], 9), (0, True, 30, [-34, 16, -44], [1, 0, 0], 17))
    fs = [dict(n=f"_s{i}", fov=fov, camara=cam, mira=mira, cosas=grupo(g, r, db), **k) for i, (g, r, db, cam, mira, fov) in enumerate(vistas)]
    F.plan(fs, "Ps_plan")
    junta(F, "PoderSerpiente_cerca", [f"_s{i}" for i in range(8)], 4, 900, 700)


def camino_ola(x0, x1, z, fase=0.0, n=13):
    """Una curva amplia que serpentea y además sube y baja."""
    return [(x, 3.6 + 2.3 * math.sin((x - x0) / 6.0 + fase), z + 3.0 * math.sin((x - x0) / 5.6 + fase * 1.7)) for x in np.linspace(x0, x1, n)]


def fotos_escena():
    import fotos_armas as F
    cosas = []
    for roja, pts in ((False, camino_ola(-17, 22, -9)), (True, camino_ola(-21, 18, 10, 1.1))):
        ps = tender(pts[::-1], 12, roja=roja, abre=24)
        print("   dobleces %s: máx %.0f°" % ("guacamaya" if roja else "quetzal", max(dobleces(ps))))
        cosas += cosas_de(F, ps)
    cam, mira = [-10, 24, -58], [0, 2.2, 2]
    cosas.append(dict(modelo="Jugador", en=[-22, 0, -17], giro=140, sin=["Espada"]))
    F.plan([dict(n="PoderSerpiente_escena", ancho=1800, alto=1000, fov=38, camara=cam, mira=mira, cosas=cosas, extra=suelo(F, cam, mira), fondo=FONDO, brillo=.2, brilloU=.95, luz=dict(LUZ, fuerza=2.1))], "Ps_plan")


# ───────── la serpiente chiquita sobre los hombros ─────────
K_BUFANDA = 0.3
TORSO = np.array([0, 3.0, 0])                 # centro de la parte de arriba del torso del muñeco (2 × 1.6 × 1), parado en el piso
# De la cola a la nuca, medido desde el centro del torso (+X derecha del jugador, +Y arriba, +Z espalda)
BUFANDA = [(-2.2, -1.75, 1.8), (-1.62, -1.32, 1.12), (-.95, -.85, .93), (-.25, -.2, .93), (.43, .48, .95), (1.0, 1.08, .5), (1.35, 1.43, -.4)]
LOMOS = [(0, 0, 1), (0, 0, 1), (0, 0, 1), (0, 0, 1), (0, .25, 1), (.1, .8, .6), (.15, 1, .1)]
CABEZA_B = dict(cabeza=(.05, .12, -1), cabeza_arriba=(.2, 1, 0), cola=(.55, .42, -.72), cola_arriba=(0, .5, 1))


def bufanda(roja=False):
    return tender(BUFANDA, 5, K_BUFANDA, abre=0, arribas=LOMOS, roja=roja, **CABEZA_B)


def tabla_bufanda(ps):
    """Posición del origen y giro (x, y, z en grados, en el orden Y·X·Z) de cada pieza, desde el centro del torso; y dónde queda el centro de su caja."""
    import fotos_armas as F
    f = F.ficha("PoderSerpiente")
    filas = []
    for n, p, R in ps:
        e = _C.euler(R)
        assert np.allclose(F.matriz(e), R, atol=1e-6)
        c = p + R @ (np.array(f[n]["centro"], float) * K_BUFANDA)
        filas.append((n, p, e, c))
    return filas


def fotos_hombros():
    import fotos_armas as F
    ps = bufanda()
    print("   dobleces de la bufanda:", ["%.0f" % a for a in dobleces(ps)])
    for n, p, e, c in tabla_bufanda(ps):
        print("   %-20s pos %6.2f %6.2f %6.2f   giro %7.1f %7.1f %7.1f   centro %6.2f %6.2f %6.2f" % (n, *p, *e, *c))
    sueltas = lambda roja=False: cosas_de(F, [(n, p + TORSO, R) for n, p, R in bufanda(roja)], K_BUFANDA)
    luz = dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a")
    k = dict(ancho=800, alto=900, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88, luz=luz)

    def muneco(capa):
        cs, ex = F.maniqui(list(TORSO), 0, "Dragon")
        return [c for c in cs if capa and str(c.get("solo", "")).startswith("Capa")], ex
    vistas = [("juego", 40, [1.0, 8.6, 11.5], [-.6, 2.4, 0]), ("atras", 36, [-.5, 5.2, 11.5], [-.9, 2.5, 0]), ("frente", 30, [-2.5, 5.0, -11], [0.2, 3.2, 0]), ("lado", 36, [11, 5.0, 3.5], [0, 2.6, 1.2])]
    fs = []
    for capa in (False, True):
        for i, (n, fov, cam, mira) in enumerate(vistas):
            cs, ex = muneco(capa)
            fs.append(dict(n=f"_h{int(capa)}{i}", fov=fov, camara=cam, mira=mira, cosas=_C.losas(F) + cs + sueltas(roja=capa and i == 1), extra=ex, **k))
    F.plan(fs, "Ps_plan")
    junta(F, "PoderSerpiente_hombros", [f"_h{c}{i}" for c in (0, 1) for i in range(4)], 4, 800, 900)


# ═════════════════════ 2 · LA PLUMA REAL (Armas6) ═════════════════════
def pluma_real():
    """Pluma-espada: 99 cubitos (6.2 studs), 78 de la mano a la punta. La muerde por el cañón una cabecita de serpiente, de perfil, con la boca abierta."""
    P = Perfil(-80, 23, -13, 14)
    Zc, Y = P.Z, P.Y
    Zq, Yq = P.q(2)
    cy = np.where(Zq < -58, np.floor((-58 - Zq) * .2), 0.0)                               # la punta se dobla apenas hacia arriba
    hw = np.minimum(11, 1.5 + (-23 - Zq) * .9)
    hw = np.where(Zq < -48, 11 - (-48 - Zq) * .33, hw)
    d = np.abs(Yq - cy)
    hoja = (Zq < -23) & (Zq > -78) & (d < hw)
    hoja &= ~(((Zc > -44) & (Zc < -40) & (Y < -6)) | ((Zc > -42) & (Zc < -40) & (Y < -3)))     # dos muescas disparejas en el filo
    hoja &= ~((Zc > -57) & (Zc < -54) & (Y < -5.5))
    P.pon(hoja, "sTur", 1, -.6)
    dd = np.abs(Y - cy)
    u = dd + ((Zc + 200) % 6) * .55                                                        # las barbas se enciman en dientes de sierra
    P.pon(hoja & (u < 6.2), "sEsm", None, 0)
    P.pon(hoja & (u < 3), None, None, -1.2)
    P.pon(hoja & (u >= 9.6), None, None, 1.2)
    P.pon(hoja & (Zc + dd * .6 < -65), "sCor", None, -.4)
    P.pon(hoja & (Zc + dd * .6 < -72), None, None, .8)
    P.pon(hoja & (((Zc + 200 + dd) % 6) < 1), mas=-.9)
    P.pon(P.orilla(0, -1, hoja) & (Zc > -66), mas=1.2)
    P.pon(P.caja(-26, -18, -1.5, 1.5), "sOro", 1, 1)                                       # el cañón de oro, entre los colmillos
    P.pon(hoja & (dd < 1) & (Zc < -26) & (Zc > -70), "familia", 2)                         # el raquis encendido
    # la cabecita: cráneo, y las dos quijadas abiertas en V, por donde se ensancha la pluma
    t, o = "sTur", "sOro"
    cab = P.caja(-20, -8, -6, 8) | P.caja(-25, -20, 3, 9) | P.caja(-30, -25, 6, 10) | P.caja(-33, -30, 8, 10)
    P.pon(cab, t, 3, -1.2)
    P.pon(cab & (((Zc + 100) // 2 + (Y + 100) // 2) % 2 == 0), mas=.4)
    qui = P.caja(-24, -20, -7, -3) | P.caja(-29, -24, -9, -6) | P.caja(-31, -29, -9, -7) | P.caja(-20, -8, -6, -3)
    P.pon(qui, o, 3, -.5)
    P.pon(P.caja(-25, -20, 3, 4) | P.caja(-30, -25, 6, 7), o, None, 0)                     # labio de oro
    P.pon(P.caja(-22, -18, -3, 3), "sFau", 2, 0)
    P.pon(P.caja(-19, -15, 3, 7), "sOjo", None, 0); P.pon(P.caja(-18, -16, 4, 6), "sNeg", None, 0)      # ojo de ámbar
    P.pon(P.caja(-19, -18, 6, 7), "sOjo", None, 3)
    P.pon(P.caja(-20, -13, 7, 8), "sNeg", None, 1)                                         # ceja
    P.pon(P.caja(-32, -30, 6, 8) | P.caja(-30, -28, -6, -4), "sDien", 3, 1)                # colmillos
    P.pon(P.caja(-15, -9, 8, 10), "sEsm", 2, 0); P.pon(P.caja(-12, -7, 10, 12), "sCor", 1, -.4)     # crestita
    P.pon(P.caja(-8, -6, -4, 4), o, 3, 0)                                                  # collar
    s = P.pon(P.caja(-6, 10, -2.5, 2.5), o, 2, -.5)                                        # empuñadura de oro con vueltas de cuero turquesa
    P.pon(s & (((Zc + Y * .999 + 40) // 2) % 4 < 2), "sTur", None, -1)
    P.pon(s & (((Zc + Y * .999 + 40) // 2) % 4 == 0), mas=-1)
    P.pon(P.caja(10, 12, -4, 4), o, 3, 0)
    P.pon(P.caja(12, 14, -2.5, 2.5) | P.caja(14, 18, -3.5, 3.5) | P.caja(18, 20, -2.5, 2.5), "rareza", 2)      # pomo de jade
    P.pon(P.caja(20, 21, -1.5, 1.5), o, 1, -.5)
    return P.lienzo(151)


def pluma_real_d():
    """Despierta: tres plumas chicas de guacamaya que salen de la guarda hacia atrás y venitas de luz en las barbas."""
    P = Perfil(-80, 23, -13, 32)
    Zq, Yq = P.q(2)
    for ang, largo, an, z0 in ((66, 18, 3.0, -14), (38, 23, 3.4, -11), (12, 25, 3.0, -7)):      # en abanico, de la nuca hacia la mano: rojas, amarillas y con la punta azul
        c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        u = (Zq - z0) * c + (Yq - 9) * s
        q = -(Zq - z0) * s + (Yq - 9) * c
        f = u / largo
        w = an * np.minimum(1, .5 + 1.6 * f) * np.where(f < .7, 1.0, 1 - (f - .7) / .3 * .72)
        si = (u >= 0) & (f <= 1) & (np.abs(q) <= w)
        P.pon(si, "gEsc", 1, -.5)
        P.pon(si & (f > .4), "gAma", None, 0)
        P.pon(si & (f > .74), "gCob", None, .6)
        P.pon(si & (q < -w + 2), mas=-1.1)                                                  # la orilla de abajo, en sombra: que se cuenten las tres
    for z, s in ((-33, 1), (-45, 1), (-57, 1), (-34, -1), (-49, -1)):                       # venitas: dos escalones cada una, hacia la punta
        P.pon(P.caja(z - 3, z, min(3 * s, 4 * s), max(3 * s, 4 * s)) | P.caja(z - 6, z - 3, min(5 * s, 6 * s), max(5 * s, 6 * s)), "familia", 2)
    return P.lienzo(152)


def gema_serpiente():
    """Huevo de mosaico turquesa con una banda de pirámides de oro, crestita de tres plumas coral y una rendija encendida por la que asoma un ojo."""
    G = lienzo(-9, -11, -9, 9, 11, 9, 153, "sTur")
    capas = ((-11, -9, 5), (-9, -1, 8), (-1, 3, 7), (3, 6, 6), (6, 8, 4))
    for y0, y1, r in capas:
        c = r - 3 if r > 4 else 2
        cajas(G, [(-r, y0, -c, r, y1, c), (-c, y0, -r, c, y1, r)], "sTur")
    x, y, z = G.xyz
    X, Y, Zz = (np.broadcast_to(v, G.m.shape) for v in (x, y, z))
    es = G.m == NUM["sTur"]
    az = np.vectorize(lambda i, j, k: rnd(i * 7 + k * 3, j, 5))((X + 20) // 2, (Y + 21) // 2, (Zz + 20) // 2)
    G.t[es] = (np.floor(az * 4) - 1.5)[es] * .7 - .3
    G.m[es & (az > .84)] = NUM["sEsm"]
    U = X + Zz + 40                                                    # la banda de oro
    banda = es & (Y >= -6) & (Y < -1)
    G.m[banda] = NUM["sTur"]; G.t[banda] = -2
    P = (U + 1) % 6                                                    # piramiditas de tres escalones
    greca = banda & ((Y == -6) | (Y == -2) | ((Y == -5) & (P < 5)) | ((Y == -4) & (P >= 1) & (P <= 3)) | ((Y == -3) & (P == 2)))
    G.m[greca] = NUM["sOro"]; G.t[greca] = -1.5
    for x0, x1, y1 in ((-1, 1, 11), (-4, -2, 10), (2, 4, 10)):          # crestita de tres plumas coral
        pon(G, Z(G, x0, 8, -1, x1, y1, 1), "sCor", -.5)
        sobre(G, Z(G, x0, y1 - 1, -1, x1, y1, 1), "sCor", 1)
    # la rendija, al frente (−Z): baja en zigzag y se abre donde asoma el ojo
    for x0, y0, x1, y1 in ((0, 6, 1, 8), (1, 4, 2, 6), (0, 3, 2, 4), (-2, 3, 0, 4), (-3, 0, -2, 3), (2, 0, 3, 3), (-2, -1, 1, 0), (1, -1, 2, 0)):
        sobre(G, Z(G, x0, y0, -9, x1, y1, -3), "rareza")
    sobre(G, Z(G, -2, 0, -9, 2, 3, -6), "sOjo", 0); sobre(G, Z(G, -1, 0, -9, 1, 3, -6), "sNeg", 0); sobre(G, Z(G, -2, 2, -9, -1, 3, -6), "sOjo", 3)
    return G


ARMAS6 = dict(Serpiente=pluma_real, SerpienteDespierta=pluma_real_d, GemaSerpiente=gema_serpiente)
TOPES6 = dict(Serpiente=640, SerpienteDespierta=260, GemaSerpiente=320)


def hacer_armas6(carpeta="sal"):
    M = Modelo("Armas6")
    for n, f in ARMAS6.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen(luces("Armas6", carpeta), TOPES6.get)


def h_(r, g, b):
    return "#%02X%02X%02X" % (r, g, b)


L6 = {FAM: h_(46, 214, 220), RAR: h_(255, 122, 104)}            # normal
L6D = {FAM: h_(255, 96, 66), RAR: h_(255, 214, 74)}             # despierta


def fotos_armas6():
    import fotos_armas as F
    filas = []
    for piezas, lz in ((["Serpiente"], L6), (["Serpiente", "SerpienteDespierta"], L6D)):
        cosas, w, h = _B.fila(F, "Armas6", [(piezas, F.PARADA), (piezas, (90, 90, 0)), (piezas, (90, 180, 0)), (piezas, (90, 40, 0)), (["GemaSerpiente"], (0, -90, 0)), (["GemaSerpiente"], (0, -50, 0)), (["GemaSerpiente"], (0, 90, 0))], 1.2, 0.5, lz)
        for c in cosas:
            c["en"][1] -= h / 2
        filas.append((cosas, w + 1.2, h + 1.2, (0, 0, 0)))
    _C.hoja4(F, "Armas6_hoja", filas)


def fotos_mano6():
    """Con la cámara del juego (atrás y arriba, a 13 studs) y de lado; normal y despierta. Al final, el huevo de cerca."""
    import fotos_armas as F
    poses = [([2.3, 2.3, -0.5], (48, -22, 35)), ([2.4, 3.0, -1.4], (10, -14, 90))]
    luz = dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a")
    k = dict(ancho=800, alto=900, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88, luz=luz)
    fotos = []
    for i, (pose, desp, cam, mira, fov) in enumerate(((0, False, [2.5, 9.5, 11.5], [1.8, 3.2, -3], 40), (1, False, [2.5, 9.5, 11.5], [1.8, 3.2, -3], 40), (0, False, [12, 4.5, -2], [1.8, 3.2, -1.5], 34),
                                                      (0, True, [2.5, 9.5, 11.5], [1.8, 3.2, -3], 40), (1, True, [2.5, 9.5, 11.5], [1.8, 3.2, -3], 40))):
        mano, rot = poses[pose]
        cosas = _C.losas(F) + [dict(modelo="Jugador", en=[0, 0, 0], sin=["Espada"])]
        cosas.append(F.pon("Armas6", "Serpiente", mano, rot, 0.5, luces=L6D if desp else L6))
        if desp:
            cosas.append(F.pon("Armas6", "SerpienteDespierta", mano, rot, 0.5, luces=L6D))
        fotos.append(dict(n=f"_m{i}", fov=fov, camara=cam, mira=mira, cosas=cosas, **k))
    huevos = [F.pon("Armas6", "GemaSerpiente", [x, 0.72, 0], (0, g, 0), 0.5, luces=L6) for x, g in ((-1.2, 0), (0.2, 55), (1.5, 180))]
    fotos.append(dict(n="_m5", fov=20, camara=[-1.5, 2.6, -10], mira=[0.15, 0.7, 0], cosas=_C.losas(F) + huevos, **k))
    F.plan(fotos, "Ps_plan")
    junta(F, "Armas6_en_mano", [f"_m{i}" for i in range(6)], 3, 800, 900)


if __name__ == "__main__":
    import sys
    que = [a for a in sys.argv[1:]] or ["todo"]
    if "poder" in que or "todo" in que:
        hacer_poder()
    if "armas" in que or "todo" in que:
        hacer_armas6()
    for n, f in (("cerca", fotos_cerca), ("escena", fotos_escena), ("hombros", fotos_hombros), ("hoja", fotos_armas6), ("mano", fotos_mano6)):
        if n in que or "fotos" in que:
            f()
