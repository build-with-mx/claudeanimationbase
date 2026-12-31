"""Las dos reliquias nuevas: Dagas del Escarabajo y Marea. Modelos `Armas2`, `PoderDagas` y `PoderMarea`.

Uso: armas_nuevas.py [armas|dagas|marea|todo] [fotos]

`Armas2`: 16 cubitos = 1 stud (el juego lo reduce a la mitad). Origen = centro de la empuñadura, hoja a −Z, filo a −Y, delgada en X.
`PoderDagas` y `PoderMarea`: 8 cubitos = 1 stud; cada pieza con su origen en su bisagra.
"""
from armas import *

TURQ, MARV = "#2EE2CD", "#7FE2F5"
for _n, _m in {
    "esmalte": Material(["#04252B", "#073A42", "#0B555C", "#107476", "#189690", "#22BAA9", "#2EE2CD", "#8AF5E4"], 3, 0.2, 0.4, 0.25, 0.9),
    "cueroVino": Material(["#1E060C", "#330A14", "#4C101E", "#681829", "#842436", "#A03648"], 3, ruido=0.4),
    "mar": Material(["#062338", "#0B3F63", "#12659A", "#1C93C8", "#35C0E6", "#7FE2F5", "#C9F6FF", "#FFFFFF"], 3, 0.1, 0.35, 0.25, 0.9),
    "coralR": Material(["#6E1F2E", "#9C3040", "#CC4A58", "#FF707C", "#FF9AA0", "#FFC6C6"], 3, ruido=0.3),
    "nacar": Material(["#4E5E90", "#7686B4", "#9EACD0", "#C4CEE6", "#E4E8F2", "#FBF8F6"], 3, 0.1, 0.4, 0.25),
    "crema": Material(["#A88A66", "#D2BA92", "#EEDDB8", "#FFF4DC", "#FFFFFF"], 2, ruido=0.2),
    "espuma": Material(["#C9F6FF", "#EAFBFF", "#FFFFFF"], 1, ruido=0.2),
    "velo": Material(["#1E7F7A", "#35A69C", "#5CC8BA", "#8FE2D4"], 1, ruido=0.2),
    "aguaB": Material(["#062338", "#0B3F63", "#12659A", "#1C93C8", "#35C0E6", "#7FE2F5", "#C9F6FF"], 3, 0.05, 0.75, 0.08, 0.5),
    "panza": Material(["#35C0E6", "#7FE2F5", "#C9F6FF", "#FFFFFF"], 2, ruido=0.15),
    "luzTurq": Material(luz=TURQ, derrame=0),
    "luzMar": Material(luz=MARV, derrame=0),
}.items():
    material(_n, _m)


# ═════════════════════════ DAGAS DEL ESCARABAJO ═════════════════════════
def ala_dura(Z):
    """Lomo y filo de la hoja (el ala dura de un escarabajo): ancha en medio y picuda, con el pico caído hacia el filo."""
    u = np.clip((-22 - esc(Z, 2)) / 30, 0, 1)
    arriba = 4 + 2 * np.sin(np.pi * u * 0.9) - 8 * u ** 4
    abajo = -4 - 5.5 * np.sin(np.pi * np.minimum(u * 1.15, 1)) * (1 - u ** 3)
    return arriba, abajo


def dagas():
    P = Perfil(-56, 22, -18, 18)
    Z, Y = P.Z, P.Y
    arriba, abajo = ala_dura(Z)
    hoja = P.pon((Y < arriba) & (Y > abajo) & (Z < -20) & (Z > -52), "esmalte", 1)
    f = (arriba - Y) / np.maximum(arriba - abajo, 1)
    P.pon(hoja, tono=0)
    P.pon(hoja, mas=np.round(-2.5 + 5.5 * f)[hoja])                       # oscuro en el lomo, vivo hacia el filo
    P.pon(hoja & (arriba - Y > 1) & (arriba - Y < 2.2) & (Z > -47), "oro", tono=1)      # costura de oro
    P.pon(hoja & (arriba - Y > 3) & (((Z - Y * 2) // 1) % 6 == 0), mas=-1.5)            # muescas finas
    filo_luz(P, hoja)
    # el escarabajo de la guarda, visto desde arriba, con la cabeza hacia la hoja
    alas = False
    for s in (-1, 1):
        alas = alas | P.pon(P.cuna((-14, s * 4), (-5.5, s * 11.5), 6, 2.5), "esmalte", 1, 1)   # alas duras entreabiertas, en V hacia la mano
        for z in (-20.5, -17.5):
            P.pon(P.caja(z - 0.6, z + 0.6, s * 5 - 0.2 * (s < 0) * 0, s * 8) if s > 0 else P.caja(z - 0.6, z + 0.6, -8, -5), "oro", 1, -2)   # patitas
    P.pon(alas & (P.orilla(0, 1, alas) | P.orilla(0, -1, alas)), "oro", tono=0)
    cuerpo = P.pon(P.disco(-15, 0, 5.5, rz=6.5), "oro", 3)
    P.pon(cuerpo & (np.abs(Z + 18.5) < 0.6), mas=-2.5)                    # donde acaba el pecho
    P.pon(cuerpo & (np.abs(Y) < 0.6) & (Z > -18), mas=-2.5)               # la raya de las alas
    P.pon(cuerpo & (Z > -18) & (np.abs(Y) > 1) & (np.abs(Y) < 4), mas=1)
    P.pon(P.caja(-25, -20, -3, 3), "oro", 3, 1)                           # la cabeza
    P.pon(P.caja(-27, -25, 1, 3) | P.caja(-27, -25, -3, -1), "oro", 2, -1)
    P.pon(P.caja(-24, -22, -3, -2) | P.caja(-24, -22, 2, 3), "esmalte", tono=-2)        # ojitos
    P.pon(P.caja(-16, -13, -1.5, 1.5), "rareza", 4)                       # la gema del lomo
    # mango de cuero vino y el aro del pomo
    mango(P, "cueroVino", -10, 10)
    aro = P.pon(P.disco(14.5, 0, 4.2) & ~P.disco(14.5, 0, 1.8) & (Z > 10), "oro", 2)
    P.pon(aro & (Z > 15), mas=-1.5)
    return P.lienzo(71)


def dagas_d():
    """Despierta: al escarabajo se le abren dos pares de alas de luz y a la hoja le sale otra uña."""
    P = Perfil(-56, 22, -30, 30)
    Z, Y = P.Z, P.Y
    for s in (-1, 1):
        # cada ala, de plumas rectas escalonadas que se abren en V hacia ADELANTE (hacia la hoja); nada pasa de z = −9 hacia la mano
        for k, (z0, z1, y0, y1) in enumerate(((-22, -10, 9, 12), (-29, -14, 12, 15), (-36, -19, 15, 18), (-42, -25, 18, 20), (-46, -32, 20, 22))):
            w = P.pon(P.caja(z0, z1, y0, y1) if s > 0 else P.caja(z0, z1, -y1, -y0), "velo", 0, -1 + 0.5 * k)
            if k >= 2:
                P.pon(w & (P.Z < z0 + 2), "familia")                      # la punta de cada pluma, de luz
            P.pon(w & (np.abs(np.abs(P.Y) - y0 - 0.5) < 0.6) & (P.Z > z0 + 4), mas=-1.5)   # venas
        for k, (z0, z1, y0, y1) in enumerate(((-17, -9, 12, 15), (-21, -11, 15, 17))):     # el par chico, detrás del grande
            w = P.pon((P.caja(z0, z1, y0, y1) if s > 0 else P.caja(z0, z1, -y1, -y0)) & ~P.hay(), "velo", 0, 1.5 + 0.5 * k)
    u = P.pon(P.cuna((-38, 5.5), (-48, 12), 5, 1.5), "esmalte", 0, 1)
    P.pon(P.caja(-49, -46, 10, 12.5), "familia", 0)
    return P.lienzo(72)


# ═════════════════════════ MAREA ═════════════════════════
# La hoja, dibujada a mano: cada letra son 2×2 cubitos. Arriba la punta (z = −86); a la izquierda el lomo (+Y), a la derecha el filo (−Y).
# D agua honda · M media · V viva · T el tubo oscuro · E espuma · F filo de luz
OLA = """
......EEEE......
...DDEEEEEED....
.EEDDDDEEMMMM...
.EDDDDMMMMMMMEE.
.DDDMMMMMVVVVEEE
DDDMMMMVVVVVVVEM
DDDMMMVVVTTTTVVM
DDMMMVVVTTTTTTVM
DDMMMVVVTTTTTTVM
DDMMMVVVVTTTTTVM
DDMMMVVVVTTT..EE
DDMMMVVVVF....EE
DDMMMVVVVF....EE
DDMMMVVVVF.....E
DDMMMVVVVF......
.DDMMMVVVF......
.DDMMMVVVVF.....
.DDMMMVVVVF.....
.DDMMMVVVVF.....
.DDMMMVVVVF.....
.DDMMMVVVVF.....
..DDMMVVVVF.....
..DDMMVVVVF.....
..DDMMVVVVF.....
..DDMMVVVVF.....
...DDMMVVVF.....
...DDMMVVVF.....
...DDMMVVVF.....
...DDMMVVVF.....
...DDMMVVVF.....
....DMMVVVF.....
....DMMVVVF.....
....DMMVVVF.....
....DMMVVVF.....
....DMMVVVF.....
....DMMVVVF.....
""".split()
assert all(len(r) == 16 for r in OLA) and len(OLA) == 36


def lomo_ola(z):
    """Por dónde van el lomo (+Y) y el filo (−Y) de la ola a la altura z."""
    r = OLA[int(np.clip((z + 86) // 2, 0, 35))]
    return 15 - 2 * (len(r) - len(r.lstrip("."))), -17 + 2 * (len(r) - len(r.rstrip(".")))


def marea():
    P = Perfil(-92, 20, -24, 24)
    Z, Y = P.Z, P.Y
    fi = np.floor((Z + 86) / 2).astype(int)
    co = np.floor((15 - Y) / 2).astype(int)
    dentro = (fi >= 0) & (fi < 36) & (co >= 0) & (co < 16)
    letra = np.where(dentro, np.array([list(r) for r in OLA])[np.clip(fi, 0, 35), np.clip(co, 0, 15)], ".")
    # tres franjas de agua que siguen la curva: honda en el lomo, media, viva en el filo
    P.pon(letra == "D", "mar", 1, -2)
    P.pon(letra == "M", "mar", 1, 0)
    P.pon(letra == "V", "mar", 1, 1.6)
    P.pon(letra == "T", "mar", 0, -3)                                     # el tubo: chico y oscuro, bajo el rizo
    P.pon(letra == "F", "familia", 0)
    P.pon(letra == "E", "espuma", 2, 0)                                   # la espuma, en racimos
    hoja = letra != "."
    P.pon((letra == "V") & P.orilla(0, 1, letra == "T"), mas=1.5)         # el brillo del agua sobre el tubo
    P.pon((letra == "M") & (((Z + Y * 0.5) // 1) % 9 == 0) & (Z > -62), mas=1)      # hilos claros que suben con la ola
    P.pon(P.caja(-73, -71, -20, -18) | P.caja(-58, -56, -16, -14), "espuma", 0, 0)       # gotas sueltas
    # la concha de abanico: cinco costillas en crema y coral, abierta hacia la hoja, con su perla
    Zc, Yc = P.q(2, -8, 0)
    a = np.degrees(np.arctan2(Yc, -(Zc + 8)))
    dd = np.hypot(Zc + 8, Yc)
    k = np.floor((a + 75) / 30)
    onda = np.where(np.abs(((a + 75) % 30) - 15) < 9, 15.5, 13.5)
    concha = P.pon((dd <= onda) & (Z < -8.5) & (np.abs(a) < 75), "crema", 3, 0)
    P.pon(concha & (k % 2 == 1), "coralR", tono=1)
    P.pon(concha & (np.abs(((np.degrees(np.arctan2(Y, -(Z + 8))) + 75) % 30) - 15) > 12.4) & (dd > 4), mas=-2)       # el surco entre costilla y costilla
    P.pon(concha & (dd > onda - 1.6), mas=1.5)
    P.pon(concha & (dd < 5.5), "crema", 4, -1.5)
    P.pon(P.caja(-17, -12, -2.5, 2.5), "rareza", 5)                       # la perla
    # mango de coral trenzado
    m = mango(P, "coralR", -8.5, 10, anillos=None)
    P.pon(m & (((Z - Y * 0.999) // 2) % 3 == 0), mas=-1)
    P.pon(P.caja(10, 12, -3.5, 3.5), "crema", 3, -1)
    P.pon(P.disco(14.5, 0, 3.2) & (Z > 11.5), "coralR", 2, 1)
    P.pon(P.caja(13.5, 15.5, -1, 1), "crema", 3, 2)
    return P.lienzo(73)


CORAL = """
o...o.
C...C.
CC.CC.
.CCC..
..CC..
..CCC.
...CCC
""".split()


def marea_d():
    """Despierta: dos ramas de coral por el lomo, dos aletas de agua junto a la concha y gotas pegadas al filo."""
    P = Perfil(-92, 20, -30, 30)
    fi = None
    for z, g in ((-28, 2), (-50, 2)):                     # cada rama sale del lomo y sube hacia la punta; `o` son las puntas claras
        y = lomo_ola(z)[0] - 2 * g
        for i, r in enumerate(CORAL):
            for j, q in enumerate(r):
                if q != ".":
                    P.pon(P.caja(z + (i - 6) * g, z + (i - 5) * g, y + (5 - j) * g, y + (6 - j) * g), "coralR", 2, 2.5 if q == "o" else -0.5)
    for s in (-1, 1):
        for k, (z0, z1, y0, y1) in enumerate(((-13, -4, 16, 19), (-10, 1, 19, 22), (-5, 5, 22, 24), (0, 8, 24, 26))):     # aleta de agua, en escalones hacia atrás
            w = P.pon(P.caja(z0, z1, y0, y1) if s > 0 else P.caja(z0, z1, -y1, -y0), "mar", 0, -1 + k)
            P.pon(w & (P.Z > z1 - 3), "familia" if k % 2 else "espuma")
    for z, g in ((-27, 1.2), (-40, 1), (-52, 1.2)):
        y = lomo_ola(z)[1] - 3.5
        P.pon(P.caja(z - g, z + g, y - g, y + g), "familia", 0)
    return P.lienzo(74)


def gema_marea():
    """Caracol de mar en bulto: la vuelta gorda con la boca redonda por delante (y la gota viva asomando) y la torre de vueltas que se achican hasta la punta."""
    L, c = cubo(34, 75)
    x, y, z = L.rejilla(2)
    x, y, z = x - c, y - c, z - c
    x3, y3, z3 = [q - c for q in L.rejilla(3)]
    L.forma((x3 / 9.5) ** 2 + ((y3 + 5) / 8.5) ** 2 + (z3 / 9.5) ** 2 <= 1, "nacar", 0.5)          # la vuelta gorda
    for k, (y0, y1, r) in enumerate(((1, 6, 7), (6, 10, 5), (10, 14, 3))):       # la torre, vuelta por vuelta
        L.forma((y >= y0) & (y < y1) & ((x - 1.5) ** 2 + (z - 1.5) ** 2 <= r * r), "nacar", 1.5 - 0.5 * k)
    X, Y, Z = np.broadcast_arrays(*[q - c for q in L.rejilla(1)])
    hay = L.m > 0
    for y0 in (1, 6, 10):                                                 # la veta coral: la costura de cada vuelta
        v = hay & (Y >= y0) & (Y < y0 + 1.2)
        L.m[v] = NUM["coralR"]
        L.t[v] = 1
    v = hay & (np.abs(Y + 3 - X * 0.35) < 0.9) & (Y < 1)
    L.m[v] = NUM["coralR"]
    L.t[v] = 0.5
    L.t[hay & (Y < -10)] = -1.5
    # la boca: redonda, por delante, honda y azul; adentro, la gota
    boca = (X + 2) ** 2 + (Y + 5.5) ** 2
    L.m[hay & (boca <= 4.6 ** 2) & (Z < -6.5)] = AIRE
    hay = L.m > 0
    fondo = hay & (boca <= 4.6 ** 2) & (Z < -3)
    L.m[fondo] = NUM["mar"]
    L.t[fondo] = -2.5
    aro = hay & (boca > 4.6 ** 2) & (boca <= 6.6 ** 2) & (Z < -3)
    L.m[aro] = NUM["nacar"]
    L.t[aro] = 2.5
    L.caja(c - 4, c - 9, c - 9, c, c - 3, c - 7, "familia", 0)            # la gota viva
    L.caja(c - 3, c - 3, c - 9, c - 1, c - 1, c - 7, "familia", 0)
    return L


ARMAS2 = dict(Dagas=dagas, DagasDespierta=dagas_d, Marea=marea, MareaDespierta=marea_d, GemaMarea=gema_marea)
TOPES2 = dict(Dagas=800, DagasDespierta=380, Marea=900, MareaDespierta=420, GemaMarea=360)


def hacer_armas2(carpeta="sal"):
    M = Modelo("Armas2")
    for n, f in ARMAS2.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen(luces("Armas2", carpeta), TOPES2.get)


# ═════════════════════════ LA BALLENA DE AGUA (PoderMarea) ═════════════════════════
def masa(nx, ny, nz, origen, sem, paso):
    """Lienzo y sus coordenadas del modelo (x, y, z) en escalones de `paso`, para modelar con fórmulas."""
    L = Lz(nx, ny, nz, origen, sem)
    q = L.rejilla(paso)
    return L, q[0] + origen[0], q[1] + origen[1], q[2] + origen[2]


def fina(L):
    """Coordenadas del modelo cubito por cubito (para pintar)."""
    q = L.rejilla(1)
    return q[0] + L.origen[0], q[1] + L.origen[1], q[2] + L.origen[2]


def agua(L, techo, suelo, panza=-4.5):
    """Pinta la piel de agua: honda en el lomo, viva a los lados, panza clara con surcos."""
    x, y, z = fina(L)
    x, y, z = np.broadcast_arrays(x, y, z)
    hay = L.m > 0
    f = (y - suelo) / np.maximum(techo - suelo, 1)            # 0 abajo, 1 arriba
    L.t[hay] = np.clip(np.round(2.2 - 5.2 * f), -2.5, 1.5)[hay]
    p = hay & (y < panza)
    L.m[p] = NUM["panza"]
    L.t[p] = 0
    L.t[p & ((np.floor(x + 0.001) % 4) == 0) & (y < panza - 1)] = -1.5      # surcos
    L.t[hay & ~p & (y < panza + 1.5)] = 2
    return x, y, z, hay


def espumas(L, lugares, alto=1):
    """Cubitos de espuma parados sobre la piel (x, z, lado) en coordenadas del modelo."""
    o = L.origen
    for (x, z, g) in lugares:
        i, k = int(x - o[0]), int(z - o[2])
        col = np.nonzero(L.m[i, :, k])[0]
        if len(col):
            j = col.max() + 1
            L.m[i:i + g, j:j + alto, k:k + g] = NUM["espuma"]
            L.t[i:i + g, j:j + alto, k:k + g] = 0


def gruesa(L, px, py, pz):
    """Coordenadas del modelo en escalones (px, py, pz) sobre una rejilla común a todas las piezas, para que casen sin escalón."""
    x, y, z = fina(L)
    return np.floor(x / px) * px + px / 2, np.floor(y / py) * py + py / 2, np.floor(z / pz) * pz + pz / 2


def boca_y(z):
    """La boca: sale del hocico, baja un poco y sube en curva hacia el ojo."""
    t = np.clip((z + 45) / 34, 0, 1)
    return -2.5 - 5 * t + 6.5 * t ** 3.5


def ballena_cabeza():
    L = Lz(36, 38, 52, (-18, -20, -48), 81)
    x, y, z = gruesa(L, 4, 3, 3)
    u = np.clip(-z / 46, 0, 1)
    romo = np.sqrt(np.clip(1 - (np.clip(u - 0.72, 0, 1) / 0.28) ** 2, 0, 1))        # el hocico, romo y redondo
    a = 16.8 * (1 - 0.5 * u ** 2.2) * (0.3 + 0.7 * romo)
    techo = 14.5 - 1.5 * u - 9.5 * u ** 2.6                                # la frente: una sola curva que baja al hocico
    suelo = -14.5 - 2.4 * np.sin(np.pi * np.clip(u * 1.25, 0, 1)) + 8.5 * u ** 3   # la garganta, abombada
    cy, b = (techo + suelo) / 2, (techo - suelo) / 2 * (0.35 + 0.65 * romo)
    e = 2.6 - 0.7 * np.clip(u / 0.3, 0, 1)                                # casa con el lomo y se redondea hacia adelante
    L.forma(((np.abs(x) / np.maximum(a, .1)) ** e + (np.abs(y - cy) / np.maximum(b, .1)) ** e <= 1) & (z < 4) & (z > -44), "aguaB", 0)
    X, Y, Z, hay = agua(L, 14.5, -15.5, -99)
    # la garganta: clara, con seis surcos que corren hacia atrás
    by = np.where(Z > -11, -5.0, np.minimum(boca_y(Z), -3.0))
    g = hay & (Y < by - 0.5)
    L.m[g] = NUM["panza"]
    L.t[g] = -1
    ang = np.degrees(np.arctan2(X, -(Y - 1)))
    L.t[g & ((np.floor((ang + 84) / 6) % 4) == 0) & (np.abs(ang) < 80)] = 1.5
    L.t[hay & (np.abs(Y - boca_y(Z)) < 0.75) & (Z < -10)] = -3              # la boca
    for s in (-1, 1):                                                     # el ojo, de luz, con su brillo blanco arriba
        lado = hay & (X * s > 11)
        L.t[lado & (np.abs(Z + 11.5) < 3.5) & (Y > 0) & (Y < 7)] = -2.5
        L.m[lado & (np.abs(Z + 11.5) < 2.5) & (Y > 1) & (Y < 6)] = NUM["luzMar"]
        br = lado & (Z > -14) & (Z < -12) & (Y > 4) & (Y < 6)
        L.m[br] = NUM["espuma"]
        L.t[br] = 0
        nina = lado & (Z > -13) & (Z < -10) & (Y > 1) & (Y < 3)
        L.m[nina] = NUM["aguaB"]
        L.t[nina] = -3
    # espuma en racimos: uno junto al respiradero y otro en la frente
    espumas(L, ((-3, -7, 3),), 2)
    espumas(L, ((1, -4, 2), (-5, -3, 1), (2, -9, 1), (3, -27, 2), (0, -30, 1), (5, -25, 1)))
    return L


def tramo(largo, a0, a1, b0, b1, sem, paso, cy0=0.0, cy1=0.0, extra=6):
    """Un tramo del cuerpo hacia +Z con el frente redondo (entra en la pieza de adelante)."""
    n = lambda v: int(np.ceil(v / paso) * paso)
    w, h = n(2 * max(a0, a1) + 2), n(2 * max(b0, b1) + 8)
    L, x, y, z = masa(w, h, n(largo + extra + 2), (-w / 2, -h / 2, -n(extra)), sem, paso)
    v = np.clip(z / largo, 0, 1)
    a, b, cy = a0 + (a1 - a0) * v ** 1.3, b0 + (b1 - b0) * v ** 1.3, cy0 + (cy1 - cy0) * v
    tapa = np.sqrt(np.clip(1 - (np.minimum(z, 0) / extra) ** 2, 0, 1))
    L.forma(((np.abs(x) / np.maximum(a * tapa, .1)) ** 2.6 + (np.abs(y - cy) / np.maximum(b * tapa, .1)) ** 2.6 <= 1) & (z < largo), "aguaB", 0)
    return L


def ballena_lomo():
    L = Lz(36, 42, 42, (-18, -21, -7), 82)
    x, y, z = gruesa(L, 4, 3, 4)
    v = np.clip(z / 34, 0, 1)
    a, b = 16.8 - 3.8 * v ** 1.3, 14.5 - 3.5 * v ** 1.3
    tapa = np.sqrt(np.clip(1 - (np.minimum(z, 0) / 6) ** 2, 0, 1))        # el frente redondo, que entra en la cabeza
    L.forma(((np.abs(x) / np.maximum(a * tapa, .1)) ** 2.6 + (np.abs(y) / np.maximum(b * tapa, .1)) ** 2.6 <= 1) & (z < 34), "aguaB", 0)
    x, y, z = fina(L)
    L.forma((np.abs(x) < 1.5) & (z > 18) & (z < 28) & (y > 10) & (y < 12 + np.clip((z - 18) * 0.8, 0, 5) - np.clip(z - 25, 0, 9) * 1.5 + 0 * x) & (y < 19), "aguaB", 0)   # la aletita del lomo
    agua(L, 14.5, -14.5, -5)
    espumas(L, ((-5, 4, 2), (-2, 6, 1), (-6, 8, 1)))
    espumas(L, ((4, 29, 2), (1, 31, 1)))
    return L


def ballena_talle():
    L = tramo(24, 13, 6, 11, 5.5, 83, 4, 0, 1, extra=5)
    agua(L, 11, -11, -3.5)
    espumas(L, ((-3, 4, 2), (2, 12, 2)))
    return L


def ballena_cola():
    L, x, y, z = masa(54, 18, 42, (-27, -9, -6), 84, 3)
    v = np.clip(z / 19, 0, 1)
    a, b = 6 - 3 * v, 5.5 - 3 * v
    tapa = np.sqrt(np.clip(1 - (np.minimum(z, 0) / 5) ** 2, 0, 1))
    L.forma(((np.abs(x) / np.maximum(a * tapa, .1)) ** 2 + (np.abs(y - 1) / np.maximum(b * tapa, .1)) ** 2 <= 1) & (z < 22), "aguaB", 0)
    L2, x, y, z = masa(54, 18, 42, (-27, -9, -6), 84, 3)                  # la gran cola en media luna, acostada
    w = np.abs(x) / 24
    hoja = (z > 13 + 9 * w ** 1.5) & (z < 21 + 9 * w - 5 * w ** 3) & (w <= 1) & (np.abs(fina(L)[1] - 1) < 1.6)
    L.m[np.broadcast_to(hoja, L.m.shape) & (L.m == 0)] = NUM["aguaB"]
    X, Y, Z, hay = agua(L, 6.5, -4.5, -99)
    orilla = hay & (np.abs(Y - 1) < 1.5) & (Z > 19 + 9 * np.abs(X) / 24 - 5 * (np.abs(X) / 24) ** 3) & (np.abs(X) > 3)
    L.m[orilla] = NUM["espuma"]                                           # espuma en la orilla de atrás
    L.t[orilla] = 0
    L.t[hay & ~orilla & (np.abs(Y - 1) < 1.5) & (Z > 12) & (np.abs(X) > 4)] = 1
    return L


def ballena_aleta():
    """La de nadar, derecha: remo largo y plano hacia +X y hacia atrás. Pareja por arriba y por abajo: sirve volteada."""
    L, x, y, z = masa(32, 4, 20, (-2, -2, -4), 85, 2)
    q = np.clip(x / 29, 0, 2)
    L.forma((x > -1) & (q <= 1) & (z > -3 + 12 * q ** 1.4) & (z < 5 + 10 * q - 2 * q ** 4) & (np.abs(y) < 1.6 + 0 * x), "aguaB", 0)
    X, Y, Z = np.broadcast_arrays(*fina(L))
    hay = L.m > 0
    L.t[hay] = np.clip(np.round(-1.5 + 3.5 * X / 29), -2, 2)[hay]
    orilla = hay & (Z > 3 + 10 * X / 29 - 2 * (X / 29) ** 4) & (X > 6)
    L.m[orilla] = NUM["espuma"]
    L.t[orilla] = 0
    return L


BALLENA = dict(BallenaCabeza=(ballena_cabeza, 520), BallenaLomo=(ballena_lomo, 380), BallenaTalle=(ballena_talle, 200), BallenaCola=(ballena_cola, 260), BallenaAleta=(ballena_aleta, 120))
# dónde va el origen de cada pieza respecto a la anterior, en cubitos (8 = 1 stud): cabeza y lomo comparten la nuca
CADENA = dict(BallenaLomo=(0, 0, 0), BallenaTalle=(0, 0, 34), BallenaCola=(0, 1, 24), BallenaAleta=(15, -8, 8))


def hacer_marea(carpeta="sal"):
    M = Modelo("PoderMarea")
    for n, (f, _) in BALLENA.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen8(carpeta, "PoderMarea", {n: t for n, (_, t) in BALLENA.items()})


def resumen8(carpeta, nombre, topes):
    """Tabla por pieza para los kits a 8 cubitos por stud: triángulos (con sus luces) y caja en studs."""
    f = json.loads((Path(carpeta) / f"{nombre}.json").read_text())
    t = {}
    for z in f["piezas"]:
        n = z["padre"] if z["luz"] and not z["junta"] else z["nombre"]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    for n, a in t.items():
        print(f"  {n:16s} {a['tri']:4d} tri (tope {topes.get(n)})  " + " × ".join(f"{h - l:.2f}" for l, h in zip(a["lo"], a["hi"])) + "   x %.2f…%.2f  y %.2f…%.2f  z %.2f…%.2f" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2])
              + ("   ¡PASA!" if topes.get(n) and a["tri"] > topes[n] else ""))
    print("  total", f["triangulos"], "| textura", f["piezas"][0].get("atlas"))
    return t


# ═════════════════════════ ESCARABAJOS Y SU REINA (PoderDagas) ═════════════════════════
def bicho(L, c):
    """Lo que comparten los dos escarabajos: cabeza con cuernito, pecho de oro y patas. c = índice del centro en x."""
    L.caja(c - 3, 3, 2, c + 3, 7, 6, "oro", 1)                            # cabeza
    L.caja(c - 1, 5, 0, c + 1, 8, 2, "oro", 2)                            # cuernito
    L.caja(c - 5, 3, 6, c + 5, 9, 11, "oro", 0)                           # pecho
    L.caja(c - 8, 3, 8, c + 8, 4, 15, "oro", -2)                          # las patas, en una sola hoja pintada
    for z in (10, 13):
        L.t[c - 8:c + 8, 3, z] = 2
    for s in (-3, 2):
        L.m[c + s, 5, 2], L.t[c + s, 5, 2] = NUM["esmalte"], 3            # ojitos pintados


def escarabajo_a():
    """Alas cerradas: 18 cubitos de largo, frente a −Z, centro en el origen."""
    L = Lz(18, 10, 18, (-9, -5, -9), 91)
    c = 9
    bicho(L, c)
    L.caja(c - 6, 3, 11, c + 6, 8, 17, "esmalte", 1)                      # el caparazón
    L.caja(c - 5, 8, 11, c + 5, 9, 16, "esmalte", 2)
    L.caja(c - 4, 3, 17, c + 4, 7, 18, "esmalte", 0)
    L.t[c - 1:c + 1, 8, 11:16] = -1.5                                      # la raya de las alas
    L.m[c - 6:c + 6, 3:9, 11] = NUM["oro"]                                 # un filete de oro
    L.m[c - 2:c + 2, 8, 12:14] = NUM["oro"]
    return L


def escarabajo_b():
    """Volando: el caparazón abierto en V y dos alas claras a los lados."""
    L = Lz(34, 14, 20, (-17, -5, -9), 92)
    c = 17
    bicho(L, c)
    L.caja(c - 4, 3, 11, c + 4, 7, 18, "esmalte", -2)                     # la panza, a la vista
    for s in (-1, 1):
        for k in range(2):                                                # cada media concha sube en escalones hacia afuera
            x0 = c + 2 + 4 * k if s > 0 else c - 2 - 4 * k - 4
            L.caja(x0, 7 + k * 2, 10 + k, x0 + 4, 9 + k * 2, 17 + k, "esmalte", 1 + k)
        x0 = c + 6 if s > 0 else c - 17
        L.caja(x0, 6, 9, x0 + 11, 7, 16, "velo", 2)                       # el ala clara
        L.t[x0:x0 + 11, 6, 12] = 0
    return L


def de_frente(P, semilla, fondo=None):
    """Un Perfil dibujado DE FRENTE: su Z hace de X (derecha) y el relieve sale hacia adelante y hacia atrás por igual."""
    hm = int(P.h.max())
    nz = 2 * hm + 3
    cz = nz // 2
    L = Lz(P.nz, P.ny, nz, (P.z0, P.y0, -nz / 2), semilla)
    for k in range(hm + 1):
        si = P.h >= k
        for z in {cz + k, cz - k}:
            L.m[:, :, z][si] = P.m[si]
            L.t[:, :, z][si] = P.t[si]
    return L


def reina_cuerpo():
    """La Reina de frente (40 de ancho × 56 de alto): peineta de cuernitos, ojos de luz, pecho de oro, panza turquesa en franjas y seis patas recogidas."""
    P = Perfil(-18, 18, -28, 28)
    X, Y = P.Z, P.Y
    xq, yq = P.q(2)
    panza = P.pon((np.abs(xq) < 10 - np.clip(-6 - yq, 0, 99) * 0.5) & (Y > -26) & (Y < 4), "esmalte", 4, 0)
    P.pon(panza, mas=np.where((np.floor((Y + 26) / 3) % 2) == 0, 1.5, -1.0)[panza])         # franjas
    P.pon(panza & (np.abs(X) < 1), "oro", tono=0)                         # una costura de oro al centro
    P.pon(panza & (np.abs(X) > 8 - np.clip(-6 - Y, 0, 99) * 0.5), mas=-1.5)
    pecho = P.pon(P.caja(-11, 11, 4, 16) | P.caja(-9, 9, 16, 18), "oro", 5, 0)
    P.pon(pecho & (Y < 6), mas=-2)
    P.pon(pecho & (Y > 14), mas=1.5)
    P.pon(P.rombo(0, 10, 3.2) , "rareza", 5)                              # la joya del pecho (rombo)
    P.pon(P.rombo(0, 10, 5) & ~P.rombo(0, 10, 3.2), "oro", tono=-2)
    cab = P.pon(P.caja(-7, 7, 18, 25), "oro", 4, 1)
    P.pon(P.caja(-7, 7, 18, 19), mas=-2.5)
    for s in (-1, 1):
        P.pon(P.caja(s * 4.5 - 1.5, s * 4.5 + 1.5, 20, 23), "luzTurq", 4)                 # ojos de luz
        P.pon(P.caja(s * 2.5 - 1, s * 2.5 + 1, 16.5, 19) , "oro", 5, -1)                  # quijaditas
    for k, (x, alto) in enumerate(((-6, 2), (-3, 3), (0, 3), (3, 3), (6, 2))):            # la peineta: cinco cuernitos
        P.pon(P.caja(x - 1, x + 1, 25, 25 + alto), "oro", 2, 2 if k % 2 == 0 else 0)
    P.pon(P.caja(-1, 1, 27, 28), "esmalte", 2, 3)
    # seis patas recogidas contra el cuerpo: tres codos por lado, cada uno más abajo
    for s in (-1, 1):
        for k, y in enumerate((9, 0, -9)):
            w = 4 - k
            a = P.caja(10 - k, 10 - k + w + 2, y, y + 2) if s > 0 else P.caja(-(10 - k + w + 2), -(10 - k), y, y + 2)
            b = P.caja(10 - k + w, 10 - k + w + 2, y - 5, y + 2) if s > 0 else P.caja(-(10 - k + w + 2), -(10 - k + w), y - 5, y + 2)
            P.pon(a | b, "oro", 2, -1.5)
    return de_frente(P, 93)


def reina_ala():
    """Caparazón derecho, abierto: origen en la bisagra (hombro). Igual por delante y por detrás."""
    P = Perfil(-2, 30, -6, 22)
    X, Y = P.Z, P.Y
    xq, yq = P.q(3)
    t = np.clip(xq / 28, 0, 1)
    ala = P.pon((xq > -1) & (xq < 28) & (yq > -3 + 14 * t ** 1.3 - 2) & (yq < 5 + 16 * t ** 0.8 - 9 * t ** 4), "esmalte", 2, 0)
    P.pon(ala, mas=np.round(-1 + 3 * t)[ala])
    P.pon(ala & (P.orilla(0, 1, ala) | P.orilla(1, 0, ala)), "oro", tono=1)        # filete de oro por arriba
    P.pon(ala & (((X - Y) // 1) % 7 == 0) & ~P.orilla(0, 1, ala), mas=-1.5)       # muescas
    P.pon(P.caja(-2, 3, -2, 4), "oro", 3, -1)                                     # la bisagra
    return de_frente(P, 94)


def reina_velo():
    """Membrana derecha, debajo del caparazón: origen en la misma bisagra."""
    P = Perfil(-2, 30, -22, 6)
    X, Y = P.Z, P.Y
    xq, yq = P.q(3)
    t = np.clip(xq / 28, 0, 1)
    velo = P.pon((xq > -1) & (xq < 28) & (yq < 3 - 2 * t) & (yq > -4 - 20 * np.sin(np.pi * t ** 0.8) * (1 - 0.3 * t)), "velo", 0, 0)
    P.pon(velo, mas=np.round(2 * t)[velo])
    for q in (0.35, 0.75, 1.2):                                                    # venas pintadas, en abanico desde la bisagra
        P.pon(velo & P.barra((0, 0), (28 * np.cos(q), -28 * np.sin(q)), 1.2), mas=-2)
    P.pon(velo & (P.orilla(0, -1, velo)), "luzTurq")                                # la orilla de abajo, de luz
    return de_frente(P, 95)


DAGAS = dict(EscarabajoA=(escarabajo_a, 130), EscarabajoB=(escarabajo_b, 170), ReinaCuerpo=(reina_cuerpo, 500), ReinaAla=(reina_ala, 150), ReinaVelo=(reina_velo, 150))
HOMBRO = (9, 14, 0)      # la bisagra derecha de la Reina, en cubitos desde su origen (la izquierda: −x)


def hacer_dagas(carpeta="sal"):
    M = Modelo("PoderDagas")
    for n, (f, _) in DAGAS.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen8(carpeta, "PoderDagas", {n: t for n, (_, t) in DAGAS.items()})


def con_silueta(archivo, sombra, chica=1):
    """Pega debajo de la foto su silueta negra (sacada aparte, sin luz ni resplandor), para juzgar si se entiende de un vistazo."""
    from PIL import Image
    import os
    im = Image.open(archivo).convert("RGB")
    a = np.asarray(Image.open(sombra).convert("RGB")).astype(int)
    si = (np.abs(a - a[2, 2]).sum(2) > 90) | (np.asarray(im).astype(int).sum(2) > 660)        # lo que brilla también cuenta
    sil = Image.fromarray(np.where(si[..., None], 0, 255).astype(np.uint8).repeat(3, 2))
    if chica != 1:
        sil = sil.resize((int(sil.width * chica), int(sil.height * chica)), Image.NEAREST)
    H = Image.new("RGB", (im.width, im.height + sil.height), (255, 255, 255))
    H.paste(im, (0, 0))
    H.paste(sil, (0, im.height))
    H.save(archivo)
    os.remove(sombra)


# ═════════════════════════ FOTOS ═════════════════════════
def fotos_armas2():
    import fotos_armas as F
    F.COLOR.update(Dagas=F.h(46, 226, 205), Marea="#35C0E6", GemaMarea="#35C0E6")
    F.COLOR2.update(Dagas=F.h(255, 206, 84), Marea=F.h(255, 112, 124), GemaMarea=F.h(255, 112, 124))
    cosas, z = [], 0.0
    for grupo, rot in ((["Dagas"], F.PARADA), (["Marea"], F.PARADA), (["GemaMarea"], (0, -60, 0)), (["GemaMarea"], (0, 125, 0)), (["Dagas", "DagasDespierta"], F.PARADA), (["Marea", "MareaDespierta"], F.PARADA),
                       (["Dagas", "DagasDespierta"], (90, 90, 0)), (["Marea", "MareaDespierta"], (90, 90, 0))):
        lo, hi = F.limites("Armas2", grupo)
        R = F.matriz(rot)
        esq = np.array([R @ np.array([x, yy, zz]) for x in (lo[0], hi[0]) for yy in (lo[1], hi[1]) for zz in (lo[2], hi[2])])
        a, b = esq.min(0), esq.max(0)
        for q in grupo:
            cosas.append(F.pon("Armas2", q, [0, -a[1] - 3.3 + (2 if q == "GemaMarea" else 0), -z - b[2]], rot, rareza=4))
        z += (b[2] - a[2]) + 1.3
    for c in cosas:
        c["en"][2] += (z - 1.3) / 2
    hoja = dict(n="Armas2_hoja", ancho=2600, alto=int(2600 * 7.6 / (z + .3)), orto=7.6, camara=[80, 0, 0], mira=[0, 0, 0], cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, radio=16))
    F.plan([hoja, dict(hoja, n="Armas2_sombra", fondo="#FF00FF", brillo=0, brilloU=0)])
    con_silueta(F.SAL / "Armas2_hoja.png", F.SAL / "Armas2_sombra.png", 0.5)
    # en la mano, con la cámara del juego: atrás y arriba, a 13 studs
    cosas = []
    for k, (a, desp) in enumerate((("Dagas", False), ("Dagas", True), ("Marea", False), ("Marea", True))):
        x = (k - 1.5) * 5.2
        cosas.append(dict(modelo="Jugador", en=[x, 0, 0], sin=["Espada"]))
        cosas += F.arma(a, [x + 1.72, 2.1, -0.3], (78, 20, 0), desp, 4, "Armas2")
        if a == "Dagas":
            cosas += F.arma(a, [x - 1.72, 2.1, -0.3], (78, -20, 180), desp, 4, "Armas2")
    for i in range(-2, 2):
        for j in range(-3, 1):
            cosas.append(dict(modelo=("LosaA", "LosaB", "LosaC")[(i + 2 * j) % 3], en=[i * 16 + 8, 0, j * 16 + 8], giro=90 * ((i + 2 * j) % 4)))
    F.plan([dict(n="Armas2_en_mano", ancho=2200, alto=1000, fov=50, camara=[0, 9.5, 11], mira=[0, 3.0, -1], cosas=cosas, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88,
                 luz=dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a"))])


def fotos_marea():
    import fotos_armas as F
    from taller import matriz
    def ballena(o, cabeceo, curva, giro=0, luz=MARV):
        """La ballena armada: o = la nuca; cabeceo = grados de la cabeza; curva = cuánto dobla cada unión (hacia abajo)."""
        G = lambda rx: (rx, giro, 0)
        cs = []
        R = matriz(G(cabeceo))
        cs.append(F.pon("PoderMarea", "BallenaCabeza", o, G(cabeceo + curva), 1, luces={MARV: luz}))
        cs.append(F.pon("PoderMarea", "BallenaLomo", o, G(cabeceo), 1, luces={}))
        for s in (1, -1):
            d = np.array(CADENA["BallenaAleta"]) / 8 * np.array([s, 1, 1])
            cs.append(F.pon("PoderMarea", "BallenaAleta", np.array(o) + R @ d, (cabeceo - 15, giro, -30 if s > 0 else 210), 1, luces={}))
        p = np.array(o) + R @ (np.array(CADENA["BallenaTalle"]) / 8)
        R2 = matriz(G(cabeceo - curva))
        cs.append(F.pon("PoderMarea", "BallenaTalle", p, G(cabeceo - curva), 1, luces={}))
        p = p + R2 @ (np.array(CADENA["BallenaCola"]) / 8)
        cs.append(F.pon("PoderMarea", "BallenaCola", p, G(cabeceo - 2 * curva), 1, luces={}))
        return cs
    fotos = []
    for k, (cam, giro) in enumerate((([60, 2, 0], 0), ([42, 12, -38], 0), ([0, 2, -60], 0))):
        fotos.append(dict(n=f"PoderMarea_escena_{k}", ancho=1100, alto=800, orto=13 if k < 2 else 9, camara=cam, mira=[0, 0.5, 2.5 if k < 2 else 0], cosas=ballena([0, 0, 0], 8, -15), fondo=F.FONDO, brillo=.3, brilloU=.9,
                          luz=dict(F.LUZ, desde=[30, 40, -24], radio=14)))
    fotos.append(dict(n="PoderMarea_escena_3", ancho=1100, alto=800, orto=13, camara=[60, 2, 0], mira=[0, 0.5, 2.5], cosas=ballena([0, 0, 0], 8, -15), fondo="#FFFFFF", brillo=0, brilloU=2, luz=dict(desde=[0, 1, 0], radio=14, fuerza=0, base=0, cielo="#000000", piso="#000000")))
    F.plan(fotos)
    from PIL import Image
    H = Image.new("RGB", (2200, 1600))
    for k in range(4):
        H.paste(Image.open(F.SAL / f"PoderMarea_escena_{k}.png").convert("RGB"), ((k % 2) * 1100, (k // 2) * 800))
        (F.SAL / f"PoderMarea_escena_{k}.png").unlink()
    H.save(F.SAL / "PoderMarea_escena.png")


def fotos_dagas():
    import fotos_armas as F
    lz = {TURQ: TURQ, RAR: "#FFCE54"}
    def reina(o, abre=0, giro=0):
        cs = [F.pon("PoderDagas", "ReinaCuerpo", o, (0, giro, 0), 1, luces=lz)]
        for s in (1, -1):
            h = np.array(o) + F.matriz((0, giro, 0)) @ (np.array(HOMBRO) / 8 * np.array([s, 1, 1]))
            cs.append(F.pon("PoderDagas", "ReinaAla", h, (0, giro + (0 if s > 0 else 180), abre), 1, luces=lz))
            cs.append(F.pon("PoderDagas", "ReinaVelo", h, (0, giro + (0 if s > 0 else 180), abre * 0.5), 1, luces=lz))
        return cs
    cosas = reina([6.5, 0, 0], 8)
    rng = np.random.default_rng(5)
    for k in range(6):                                                    # el enjambre, visto desde arriba y de tres cuartos
        p = [-3.4 - (k % 2) * 4.3 - 0.5 * (k // 2 % 2), 2.9 - (k // 2) * 2.9, 0]
        cosas.append(F.pon("PoderDagas", "EscarabajoB" if (k + k // 2) % 2 else "EscarabajoA", p, (50, 180 + float(rng.uniform(-25, 25)), 0), 1.25, luces=lz))
    F.plan([dict(n="PoderDagas_escena", ancho=2400, alto=1000, orto=9.4, camara=[0, 0, -80], mira=[0, 0.2, 0], cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, desde=[-20, 30, -40], radio=16, contraDesde=[20, -10, 30]))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("armas", "todo"):
        hacer_armas2()
    if que in ("marea", "todo"):
        hacer_marea()
    if que in ("dagas", "todo"):
        hacer_dagas()
    if "fotos" in sys.argv and que in ("dagas", "todo"):
        fotos_dagas()
    if "fotos" in sys.argv and que in ("armas", "todo"):
        fotos_armas2()
    if "fotos" in sys.argv and que in ("marea", "todo"):
        fotos_marea()
