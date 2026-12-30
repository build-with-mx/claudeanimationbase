"""Lobo de cristal (Tipo `LoboCristal`, 5.6 studs) y su jefe de manada (`Alfa`, ver alfa.py): lobos del Valle del Coloso Dormido.
Pelaje azul noche con el vientre, la cara y la punta de la cola claros; del lomo les brota una cresta de cristales encendidos
(turquesa en la manada, violeta en el Alfa). Todo sale de `armar(alfa)`: el Alfa no es el mismo lobo pintado, cambia de cuerpo
(melena de capa, joroba, cabeza ancha, colmillos largos, cresta rota, placas de hielo, cicatriz, oreja mordida, esquirlas que flotan)."""
from fiera import *

# ───────────── ayudas: todo en coordenadas del modelo (cubitos; frente = −Z, +X su derecha) ─────────────
def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro="pelo", corre=(0, 0, 0)):
    """corre: unas centésimas de cubito para que dos partes vecinas no tengan caras en el mismo plano (parpadean)."""
    L = Lienzo(int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0 + corre[0], y0 + corre[1], z0 + corre[2]), semilla)
    L.xyz = np.ogrid[x0:x1, y0:y1, z0:z1]
    L.dentro = NUM[dentro]
    return L


def Z(L, x0, y0, z0, x1, y1, z1):
    x, y, z = L.xyz
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1)


def ZZ(L, x0, y0, z0, x1, y1, z1):
    return Z(L, x0, y0, z0, x1, y1, z1) | Z(L, -x1, y0, z0, -x0, y1, z1)


def pon(L, si, mat, tono=0):
    si = np.broadcast_to(si, L.m.shape)
    L.m[si] = NUM[mat] if mat else AIRE
    L.t[si] = tono


def pinta(L, si, mat, tono=0, solo=None):
    si = np.broadcast_to(si, L.m.shape) & (L.m > 0)
    if solo:
        si = si & np.isin(L.m, [NUM[s] for s in ([solo] if isinstance(solo, str) else solo)])
    L.m[si], L.t[si] = NUM[mat], tono


def tono(L, si, d):
    si = np.broadcast_to(si, L.m.shape)
    L.t[si] = np.clip(L.t[si] + d, -9, 9)


def cajas(L, lista, mat="pelo", par=False):
    """Lista de cajas (x0, y0, z0, x1, y1, z1); con par, a los dos lados."""
    for c in lista:
        pon(L, (ZZ if par else Z)(L, *c), mat)


def mechon(L, x0, x1, y0, z, largo=2, par=True, abajo=False, escarcha=True):
    """Mechón que apunta hacia atrás y abajo: dos escalones, el de abajo más largo. Su punta se escarcha al pintar el pelaje."""
    f = ZZ if par else Z
    if abajo:  # cuelga (panza, pecho, cola): el escalón de atrás baja más
        pon(L, f(L, x0, y0, z, x1, y0 + 1, z + largo + 1), "pelo"); pon(L, f(L, x0, y0 - 1, z + 1, x1, y0, z + largo + 1), "pelo")
        tip = f(L, x0, y0 - 1, z + largo, x1, y0, z + largo + 1)
    else:
        pon(L, f(L, x0, y0 + 1, z, x1, y0 + 2, z + largo), "pelo"); pon(L, f(L, x0, y0, z, x1, y0 + 1, z + largo + 1), "pelo")
        tip = f(L, x0, y0, z + largo, x1, y0 + 1, z + largo + 1)
    if escarcha:
        L.puntas = getattr(L, "puntas", []) + [tip]


def materiales(alfa):
    if alfa:  # casi negro azulado, melena gris hielo, cristal violeta
        pelo = ["#0D0F1C", "#171A2C", "#20243A", "#2B3049", "#3A4060", "#525A7C", "#6F7899", "#8C96B8", "#B0B9D4", "#D5DCEE", "#EEF1FA"]
        cris = ["#2A1260", "#42208A", "#5B2FA8", "#7340C6", "#8A52E0", "#B98CFF", "#D9BFFF", "#EFE2FF"]
        luz = "#B98CFF"
    else:
        pelo = ["#17171F", "#25252F", "#353440", "#464551", "#595864", "#6E6C77", "#89878F", "#A6A4AA", "#C2C0C4", "#DBD9DB", "#EFEEEE"]  # gris de piedra: la luz del valle ya lo pinta de azul
        cris = ["#0B4A5C", "#14707F", "#1E8F9E", "#29AAB2", "#35C4C4", "#57E8D8", "#9AF0E6", "#CFF4FA"]
        luz = "#57E8D8"
    material("pelo", Material(pelo, base=3, ruido=.06, filo=.3))
    material("cristal", Material(cris, base=2, metal=.1, rugoso=.3, ruido=.25, filo=.7))
    material("luzc", Material(luz=luz, derrame=1, fuerza=.3))
    material("hielo", Material(["#1F5FA8", "#2F76BA", "#3E8CCB", "#66AEDA", "#8FD0E8", "#B3E4F2", "#CFF4FA", "#F0FCFF"], base=3, metal=.1, rugoso=.3, ruido=.4, filo=1.4))
    material("trufa", Material(["#05060B", "#0B0D16", "#141724", "#1E2233", "#2B3046", "#3B4260"], base=1, rugoso=.5, ruido=.3, filo=1.2))
    material("boca", Material(["#12081A", "#1E0E26", "#2E1634", "#431F44", "#5A2B55"], base=1, ruido=.4, filo=.6))
    material("lengua", Material(["#4A2244", "#6B3158", "#8C466E", "#AB6185", "#C5809C"], base=2, ruido=.3, filo=.8))
    material("diente", Material(["#7C8CA8", "#A9B8CF", "#CFDBEA", "#EAF2FA", "#FFFFFF"], base=3, ruido=.2, filo=.8))
    material("ciego", Material(["#C8CEE0", "#DDE2F0", "#EEF1FA", "#FFFFFF"], base=2, ruido=.1, filo=.3))
    material("cicatriz", Material(["#8A7A96", "#A893AE", "#C4B0C8", "#DCCBDD"], base=2, ruido=.1, filo=.3))


# ───────────── pelaje: oscuro arriba, claro abajo, con la orilla en mechones que apuntan hacia atrás y abajo ─────────────
def pelaje(L, cortes, mechas=True, cola=0.0, escarcha=4.6):
    """cortes: [(y, índice del tono)] de arriba hacia abajo: por encima de y lleva ese tono. La orilla baja en diente de sierra hacia +Z."""
    x, y, z = L.xyz
    es = np.broadcast_to(L.m == NUM["pelo"], L.m.shape)
    yy = np.broadcast_to(y + ((z + 100) % 5) * .7 - cola * (z - 20), L.m.shape).astype(np.float32)
    idx = np.full(L.m.shape, float(cortes[-1][1]), np.float32)
    for yc, i in reversed(cortes[:-1]):
        idx[yy >= yc] = i
    L.t[es] = idx[es] - 3
    if mechas:  # mechones sueltos: rayitas cortas en diagonal (abajo y atrás), ni verticales ni parejas
        d = np.broadcast_to((2 * y + z + 200) % 9 == 0, L.m.shape) & np.broadcast_to(((z + 3 * y + 300) % 11) < 4, L.m.shape)
        L.t[es & d] += .45
        d2 = np.broadcast_to((2 * y + z + 204) % 9 == 0, L.m.shape) & np.broadcast_to(((z + 5 * y + 300) % 13) < 3, L.m.shape)
        L.t[es & d2] -= .45
    for tip in getattr(L, "puntas", []):
        tip = np.broadcast_to(tip, L.m.shape) & es
        L.t[tip] = np.maximum(L.t[tip] + 1.1, escarcha - 3)  # apenas: con las puntas muy claras, de lejos el lobo se veía como estática


def cristal(L, cx, y0, cz, alto, ancho, cae=.3, tx=0.0, roto=False, luz=True, pico=1):
    """Prisma de cristal que nace en (cx, y0, cz) (centro de su base), recostado hacia atrás (cae = cubitos en Z por cada uno de alto).
    La punta es un cincel: se corta en escalones desde adelante (pico=1) o desde atrás (pico=-1). roto: termina en un tajo plano con una astilla."""
    x, y, z = L.xyz
    for h in range(alto):
        falta = alto - h
        a = cx + int(round(tx * h)) - ancho // 2
        c = cz + int(round(cae * h)) - ancho // 2
        w = ancho
        rec = 0 if (roto or falta > ancho - 1) else ancho - falta            # cuánto se recorta el cincel
        z0, z1 = (c + rec, c + w) if pico > 0 else (c, c + w - rec)
        x0, x1 = a, a + w
        if rec and w >= 3 and falta == 1:
            x0, x1 = a + 1, a + w - 1
        if roto and falta == 1:
            x0, x1, z0, z1 = a, a + 1, c + w - 1, c + w                      # astilla que quedó
        caja = Z(L, x0, y0 + h, z0, x1, y0 + h + 1, z1)
        pon(L, caja, "cristal", 0)
        tono(L, caja & (z == z0), 1.2)                      # faceta de adelante clara
        tono(L, caja & (z == z1 - 1) & (z1 - z0 > 1), -1.5)  # la de atrás, honda
        tono(L, caja & (x == x0) & (z > z0), -.6)
        if falta == 1 and not roto:
            tono(L, caja, 4)                              # punta de escarcha
        if roto and falta == 2:
            tono(L, caja, 3)
        if luz and 1 <= h < alto - ancho and z1 - z0 >= 2:
            m = (z0 + z1) // 2 - (1 if (z1 - z0) % 2 == 0 and h % 3 == 0 else 0)
            pon(L, Z(L, x0, y0 + h, m, x1, y0 + h + 1, m + 1), "luzc")
    pon(L, Z(L, cx - ancho // 2, y0 - 2, cz - ancho // 2, cx - ancho // 2 + ancho, y0, cz - ancho // 2 + ancho), "cristal", -2)  # raíz hundida en el lomo


PUNTOS = dict(LOBO)
PUNTOS_ALFA = dict(LOBO, nuca=(0, 32, -13), cabeza=(0, 38, -21), quijada=(0, 34, -24), orejas=(0, 42, -21))


# ───────────── pecho y cruz ─────────────
def pecho(A):
    T = lienzo(-11, 12, -22, 11, 56, 9, 21)
    cajas(T, [(-6, 20, -17, 6, 36, 5), (-7, 22, -16, 7, 34, -3), (-5, 18, -16, 5, 20, -3), (-4, 17, -14, 4, 18, -6), (-4, 23, -19, 4, 33, -17), (-3, 20, -18, 3, 23, -16),
              (-4, 36, -15, 4, 38, -3), (-2, 38, -13, 2, 39, -6), (-4, 36, -3, 4, 37, 2)])
    pon(T, Z(T, -6, 20, -2, 6, 21, 5), None); pon(T, Z(T, -6, 20, 0, 6, 22, 5), None); pon(T, Z(T, -6, 20, 3, 6, 23, 5), None)      # el vientre sube hacia atrás
    pon(T, ZZ(T, 5, 35, -17, 6, 36, 5), None)
    mechon(T, -3, 3, 17, -6, 2, par=False, abajo=True); mechon(T, -2, 2, 16, -11, 2, par=False, abajo=True); mechon(T, -2, 2, 19, -2, 2, par=False, abajo=True)   # mechones bajo el pecho
    mechon(T, 6, 7, 29, 3, 2); mechon(T, 6, 7, 24, 1, 2); mechon(T, 7, 8, 31, -4, 2, escarcha=False)                                                             # y en el costillar
    if A:  # joroba: la cruz más alta que la grupa
        cajas(T, [(-6, 36, -16, 6, 40, -4), (-5, 40, -15, 5, 42, -5), (-3, 42, -13, 3, 43, -7), (-5, 37, -4, 5, 39, 1), (-4, 36, 1, 4, 38, 5), (-5, 15, -15, 5, 18, -5), (-4, 14, -13, 4, 15, -8)])
        mechon(T, -3, 3, 14, -6, 2, par=False, abajo=True); mechon(T, 6, 7, 33, 3, 2)
    pelaje(T, [(35, 1.5), (30, 2.6), (26, 4), (22, 5), (0, 7)] if not A else [(37, 0.6), (31, 1.5), (26, 2.5), (22, 3.5), (0, 5)])
    if A:
        for cx, y0, cz, al, an, cae, tx, roto, pico in ((0, 43, -10, 12, 5, .2, 0, False, 1), (2, 41, -3, 5, 4, .2, 0, True, 1), (-2, 42, -15, 6, 3, -.25, 0, False, -1), (-4, 40, -5, 7, 3, .3, -.35, False, 1),
                                                     (4, 40, -11, 5, 2, .2, .35, False, 1), (0, 38, 2, 6, 3, .45, 0, False, 1)):
            cristal(T, cx, y0, cz, al, an, cae, tx, roto, pico=pico)
    else:
        for cx, y0, cz, al, an, cae, tx, pico in ((-1, 39, -14, 5, 2, -.15, 0, -1), (0, 39, -10, 11, 4, .2, 0, 1), (1, 38, -4, 8, 3, .3, 0, 1), (-3, 37, -6, 4, 2, .25, -.25, 1), (0, 36, 2, 5, 3, .45, 0, 1)):
            cristal(T, cx, y0, cz, al, an, cae, tx, pico=pico)
    return T


# ───────────── grupa ─────────────
def grupa(A):
    G = lienzo(-9, 18, -2, 9, 48, 25, 22, corre=(.04, .05, 0))
    cajas(G, [(-5, 22, 0, 5, 35, 20), (-6, 24, 9, 6, 34, 20), (-4, 25, 20, 4, 32, 22)])
    pon(G, Z(G, -6, 22, 0, 6, 23, 22), None); pon(G, Z(G, -6, 22, 5, 6, 24, 22), None); pon(G, Z(G, -6, 22, 10, 6, 25, 22), None); pon(G, ZZ(G, 4, 34, 0, 5, 35, 14), None)
    pon(G, Z(G, -6, 34, 14, 6, 35, 22), None); pon(G, Z(G, -6, 33, 18, 6, 35, 22), None)
    cajas(G, [(-2, 35, 0, 2, 36, 12)])
    mechon(G, 5, 6, 30, 20, 2); mechon(G, 4, 5, 26, 22, 1)
    pelaje(G, [(34, 1.5), (30, 2.6), (26, 4), (23, 5), (0, 7)] if not A else [(34, 0.6), (30, 1.5), (26, 2.5), (23, 3.5), (0, 5)])
    if A:
        for cx, y0, cz, al, an, cae, tx, roto in ((0, 35, 7, 8, 4, .35, 0, False), (-2, 35, 11, 4, 2, .3, -.2, False), (1, 34, 15, 6, 3, .5, 0, False), (0, 33, 19, 3, 2, .4, 0, True)):
            cristal(G, cx, y0, cz, al, an, cae, tx, roto)
    else:
        for cx, y0, cz, al, an, cae, tx, pico in ((0, 35, 7, 7, 3, .3, 0, 1), (-1, 35, 12, 4, 2, .1, 0, -1), (1, 34, 16, 5, 3, .5, 0, 1)):
            cristal(G, cx, y0, cz, al, an, cae, tx, pico=pico)
    return G


# ───────────── cuello y melena ─────────────
def cuello(A):
    N = lienzo(-11, 16, -29, 11, 48, -3, 23, corre=(.05, .04, .04))
    cajas(N, [(-5, 25, -20, 5, 38, -11), (-4, 30, -24, 4, 40, -15), (-3, 33, -26, 3, 40, -19), (-6, 27, -19, 6, 39, -12), (-5, 22, -21, 5, 30, -17)])
    cajas(N, [(6, 27, -19, 7, 38, -12), (5, 31, -20, 6, 40, -16)], par=True)                 # dos capas de melena, cada una con su orilla en picos
    for y0, z0, la in ((36, -12, 3), (32, -12, 2), (28, -12, 3)):
        mechon(N, 5, 7, y0, z0, la)
    for y0, z0, la in ((38, -16, 2), (34, -16, 2)):
        mechon(N, 6, 7, y0, z0, la, escarcha=False)
    mechon(N, 4, 6, 25, -15, 2); cajas(N, [(-2, 40, -22, 2, 41, -17)])
    mechon(N, -4, -1, 21, -21, 2, par=False, abajo=True); mechon(N, 1, 4, 20, -21, 2, par=False, abajo=True); mechon(N, -1, 1, 39, -15, 3, par=False, escarcha=False)
    if A:  # melena de capa: le tapa los hombros y sube en lomo detrás de la cabeza; cada capa termina en picos escarchados
        cajas(N, [(-7, 26, -21, 7, 41, -11), (-8, 28, -19, 8, 40, -9), (-6, 40, -21, 6, 43, -10), (-6, 43, -21, 6, 44, -13), (-5, 44, -20, 5, 45, -15), (-3, 45, -19, 3, 46, -16), (-6, 21, -22, 6, 31, -17), (-5, 33, -25, 5, 43, -18)])
        for y0, z0, la, x0 in ((37, -9, 3, 7), (33, -9, 2, 7), (29, -9, 3, 7), (41, -10, 3, 4), (25, -13, 3, 6), (39, -9, 2, 6)):
            mechon(N, x0, x0 + 2, y0, z0, la)
        for y0, z0, la in ((35, -19, 2), (31, -19, 2)):
            mechon(N, 8, 9, y0, z0 + 4, la, escarcha=False)
        mechon(N, -1, 1, 42, -10, 3, par=False); mechon(N, -4, -2, 43, -13, 2, par=False); mechon(N, 2, 4, 44, -15, 2, par=False)
        mechon(N, -5, -2, 20, -22, 2, par=False, abajo=True); mechon(N, 1, 5, 19, -22, 3, par=False, abajo=True); mechon(N, -2, 1, 18, -21, 2, par=False, abajo=True)
        pelaje(N, [(43, 5.5), (36, 6.5), (0, 7.5)], mechas=False, escarcha=10)
        for c, t in (((-5, 28, -23, 5, 32, -22), 8), ((-4, 26, -23, 4, 28, -22), 8.5), ((-3, 24, -23, 3, 26, -22), 8.5), ((-1, 22, -23, 1, 24, -22), 9),
                     ((-4, 32, -24, 4, 35, -22), 6.5), ((-3, 30, -24, 3, 32, -23), 7), ((-1, 28, -24, 1, 30, -23), 8)):
            pon(N, Z(N, *c), "pelo", t - 3)
    else:
        pelaje(N, [(38, 1.5), (33, 2.6), (29, 4.5), (25, 6), (0, 7.5)])
        x, y, z = N.xyz
        tono(N, Z(N, -4, 19, -22, 4, 31, -19) & (N.m > 0), 1)      # pechera clara, en dos capas que cuelgan en pico
        for c, t in (((-4, 27, -22, 4, 31, -21), 7.5), ((-3, 25, -22, 3, 27, -21), 8), ((-2, 24, -22, 2, 25, -21), 8), ((-1, 23, -22, 1, 24, -21), 9),
                     ((-3, 31, -23, 3, 34, -21), 6), ((-2, 29, -23, 2, 31, -22), 6.5), ((-1, 28, -23, 1, 29, -22), 8)):
            pon(N, Z(N, *c), "pelo", t - 3)
    # la pechera y la orilla de atrás de la melena se quedan con el pecho (pieza 2): si giraran con el cuello, al aullar saldrían volando
    x, y, z = N.xyz
    N.cortar(2, np.broadcast_to((z >= -14) | ((y < 31) & (z < -16)), N.m.shape))
    return N


# ───────────── cabeza ─────────────
def cabeza(A):
    H = lienzo(-9, 30, -39, 9, 48, -15, 24, "boca")
    a = 6 if A else 5      # media anchura del cráneo
    m = 3                  # media anchura del hocico
    cajas(H, [(-a, 35, -28, a, 43, -19), (-a + 1, 34, -26, a - 1, 35, -20), (-a, 41, -29, a, 43, -28), (-m, 36, -35, m, 40, -28), (-2, 40, -31, 2, 41, -28)])
    cajas(H, [(a, 35, -25, a + 1, 41, -19), (a, 41, -28, a + 1, 42, -23)], par=True)      # carrillos de pelo y ceja
    mechon(H, a, a + 1, 38, -19, 1); mechon(H, a - 1, a + 1, 34, -22, 3); mechon(H, a, a + 1, 36, -19, 2, escarcha=False)
    if A:
        cajas(H, [(a + 1, 35, -23, a + 2, 39, -18), (a, 32, -22, a + 1, 34, -19)], par=True)
        cajas(H, [(-4, 36, -35, 4, 40, -28)])
        m = 4
    pon(H, ZZ(H, a - 1, 42, -29, a + 1, 43, -19), None)           # cantos del cráneo
    pelaje(H, [(42, 1.5), (40, 2.4), (38, 5), (0, 8)] if not A else [(42, 0.6), (40, 1.5), (38, 4), (0, 7)], mechas=False)
    x, y, z = H.xyz
    tono(H, Z(H, -1, 39, -35, 1, 44, -19) & (H.m > 0), -1)        # raya oscura del hocico a la frente
    pinta(H, Z(H, -m, 39, -35, m, 41, -29), "pelo", -1 if not A else -2)
    # trufa
    pon(H, Z(H, -2, 38, -36, 2, 40, -35), "trufa"); pon(H, Z(H, -1, 37, -36, 1, 38, -35), "trufa", -1)
    # labio negro, paladar y dientes de arriba
    pinta(H, Z(H, -m, 36, -35, m, 37, -28), "trufa", 1)
    pinta(H, Z(H, -m + 1, 36, -34, m - 1, 37, -28), "boca", 1)
    col = 3 if A else 2
    pon(H, ZZ(H, m - 1, 36 - col, -34, m, 36, -33), "diente", 1)                       # colmillos
    if A:
        pon(H, ZZ(H, m - 1, 34, -35, m, 36, -34), "diente")
    for zz in (-31, -29):
        pon(H, ZZ(H, m - 1, 35, zz, m, 36, zz + 1), "diente", -1)
    # ojos rasgados bajo la ceja: doblan la esquina para verse de frente y de lado
    tono(H, Z(H, -a, 39, -28, a, 41, -25) & (H.m > 0), -2.5)
    pon(H, ZZ(H, a - 2, 40, -28, a, 41, -27), "luzc")
    pon(H, ZZ(H, a - 1, 40, -27, a, 41, -25), "luzc")
    pon(H, ZZ(H, a - 3, 39, -28, a - 2, 40, -27), "luzc") if A else None
    if A:  # ojo izquierdo apagado y la cicatriz que lo cruza (una sola raya en diagonal, sin travesaño)
        pinta(H, Z(H, -a, 39, -28, -a + 3, 41, -25), "ciego", 1, "luzc")
        for k, (xx, yy) in enumerate(((-6, 43), (-6, 42), (-5, 42), (-5, 41), (-4, 39), (-4, 38), (-3, 37), (-3, 36))):
            pinta(H, Z(H, xx, yy, -30, xx + 1, yy + 1, -24), "cicatriz", 0, ["pelo", "trufa"])
    return H


def quijada(A):
    Q = lienzo(-6, 29, -37, 6, 41, -18, 25, "boca")
    cajas(Q, [(-2, 33, -34, 2, 36, -23), (-3, 33, -28, 3, 36, -21)])
    pon(Q, Z(Q, -2, 33, -34, 2, 34, -32), None)
    if A:
        cajas(Q, [(-3, 33, -34, 3, 36, -23), (-4, 33, -27, 4, 36, -21), (-2, 32, -31, 2, 33, -24)])
        pon(Q, Z(Q, -3, 33, -34, 3, 34, -32), None)
    pelaje(Q, [(0, 8)] if not A else [(0, 7)], mechas=False)
    cajas(Q, [(-1, 32, -30, 1, 33, -27)]); tono(Q, Z(Q, -1, 32, -30, 1, 33, -27), 5)         # barbilla
    w = 2 if A else 1
    pinta(Q, Z(Q, -w - 1, 35, -34, w + 1, 36, -23), "trufa", 1)
    pinta(Q, Z(Q, -w, 35, -33, w, 36, -22), "boca", 1)
    pinta(Q, Z(Q, -1, 35, -32, 1, 36, -25), "lengua")
    pon(Q, ZZ(Q, w, 36, -33, w + 1, 38 + (1 if A else 0), -32), "diente", 1)                  # colmillos de abajo
    for zz in (-30, -28, -26):
        pon(Q, ZZ(Q, w, 36, zz, w + 1, 37, zz + 1), "diente", -1)
    return Q


def orejas(A):
    O = lienzo(-9, 39, -26, 9, 52, -16, 26, "boca")
    a = 6 if A else 5
    cajas(O, [(a - 3, 41, -24, a + 1, 45, -20), (a - 2, 45, -23, a + 1, 47, -20), (a - 1, 47, -22, a + 1, 49, -20), (a, 49, -21, a + 1, 50, -20)], par=True)
    pelaje(O, [(0, 1.5 if not A else .8)], mechas=False)
    pinta(O, ZZ(O, a - 2, 43, -24, a, 45, -23), "boca", 3); pinta(O, ZZ(O, a - 1, 45, -23, a, 47, -22), "boca", 3)
    if A:  # oreja izquierda mordida
        pon(O, Z(O, -a - 1, 47, -25, -a + 3, 52, -18), None); pon(O, Z(O, -a, 45, -25, -a + 1, 47, -18), None); pon(O, Z(O, -a - 1, 46, -25, -a, 47, -18), None)
    return O


# ───────────── cola esponjada en dos tramos ─────────────
def cola(A):
    C1 = lienzo(-6, 8, 14, 6, 38, 42, 27)
    cajas(C1, [(-2, 27, 18, 2, 33, 24), (-3, 24, 21, 3, 32, 28), (-3, 22, 25, 3, 29, 31), (-2, 31, 22, 2, 33, 27)])
    mechon(C1, -2, 2, 23, 22, 2, par=False, abajo=True); mechon(C1, -2, 2, 30, 28, 1, par=False, escarcha=False)
    pelaje(C1, [(29, 1.5), (26, 3), (0, 4.5)] if not A else [(29, .6), (26, 1.5), (0, 2.5)], cola=0)
    C2 = lienzo(-6, 8, 14, 6, 38, 42, 28, corre=(.05, .04, .04))
    cajas(C2, [(-3, 19, 26, 3, 27, 33), (-3, 15, 29, 3, 22, 35), (-2, 12, 31, 2, 17, 36), (-1, 10, 33, 1, 13, 36)])
    mechon(C2, -2, 2, 23, 33, 1, par=False, escarcha=False); mechon(C2, -2, 2, 18, 35, 1, par=False, escarcha=False); mechon(C2, -1, 1, 13, 36, 0, par=False, escarcha=False); mechon(C2, -2, 2, 18, 27, 1, par=False, abajo=True, escarcha=False)
    pelaje(C2, [(22, 3), (18, 5), (15, 7), (0, 9)] if not A else [(22, 1.5), (18, 3), (15, 6), (0, 8.5)], cola=0)
    return C1, C2


# ───────────── patas ─────────────
PATA = [(24, 4), (16, 4.6), (8, 5.3), (0, 6)]
PATA_A = [(24, 1.5), (18, 2.5), (11, 3.5), (4, 5), (0, 6)]


def brazo(A, hielo=False):
    B = lienzo(1, 10, -20, 14, 40, 3, 31)
    cajas(B, [(4, 21, -16, 8, 32, -7), (4, 15, -11, 8, 23, -3)])
    mechon(B, 5, 7, 17, -3, 2, par=False); mechon(B, 5, 7, 14, -3, 2, par=False)
    for c in ((4, 30, -16, 8, 32, -14), (4, 28, -16, 8, 30, -15), (4, 21, -16, 8, 23, -13), (4, 31, -10, 8, 32, -7), (4, 29, -8, 8, 31, -7)):
        pon(B, Z(B, *c), None)
    cajas(B, [(8, 25, -14, 9, 30, -9), (8, 23, -12, 9, 25, -8), (8, 20, -10, 9, 23, -6)])                 # paleta del hombro
    pelaje(B, [(29, 2.6), (24, 4), (19, 5), (0, 6)] if not A else [(29, 1.5), (24, 2.5), (19, 3), (0, 3.5)])
    if hielo:  # placas de hielo que le crecieron en el hombro derecho: tres losas facetadas, desparejas
        for c, t in (((9, 24, -15, 10, 33, -8), 0), ((9, 22, -13, 10, 24, -9), -1), ((10, 26, -14, 11, 32, -10), 1.5), ((8, 32, -14, 10, 35, -9), 1), ((9, 35, -13, 10, 37, -10), 2),
                     ((11, 28, -13, 12, 31, -11), 3), ((9, 19, -9, 10, 23, -6), 0), ((10, 20, -8, 11, 22, -7), 2)):
            pon(B, Z(B, *c), "hielo", t)
        pon(B, Z(B, 10, 29, -13, 11, 30, -11), "luzc")
    return B


def antebrazo(A):
    B = lienzo(1, 1, -15, 11, 23, 0, 32, corre=(.06, 0, .04))
    w = 8 if A else 7
    cajas(B, [(4, 12, -9, w, 20, -4), (4, 7, -10, w, 13, -6), (4, 3, -11, w, 8, -7), (5, 9, -6, 6, 12, -5)])
    if A:
        mechon(B, 5, 7, 10, -6, 1, par=False); mechon(B, 5, 7, 6, -7, 1, par=False, escarcha=False)
    pelaje(B, PATA if not A else PATA_A)
    return B


def mano(A):
    B = lienzo(0, 0, -18, 11, 10, -3, 33, corre=(-.05, 0, -.05))
    cajas(B, [(4, 1, -11, 7, 7, -7), (3, 0, -14, 8, 3, -8), (3, 0, -15, 8, 2, -14)])
    if A:
        cajas(B, [(4, 1, -11, 8, 7, -7), (3, 0, -15, 9, 3, -8), (3, 0, -16, 9, 2, -15), (4, 3, -13, 8, 4, -8)])
    pon(B, Z(B, 5, 0, -16, 6, 2, -14), None)
    pelaje(B, [(0, 6.5)] if not A else [(0, 6)], mechas=False)
    for xx in ((3, 4, 6, 8) if A else (3, 4, 6, 7)):
        pon(B, Z(B, xx, 0, -17 if A else -16, xx + 1, 1, -16 if A else -15), "diente", -1 if xx in (4, 6) else 0)
    tono(B, Z(B, 3, 2, -14, 8, 3, -8), -1)
    return B


def muslo(A):
    B = lienzo(1, 10, 1, 13, 37, 27, 34)
    cajas(B, [(4, 21, 8, 8, 33, 20), (4, 14, 6, 8, 23, 15), (4, 17, 5, 8, 21, 7)])
    mechon(B, 5, 8, 27, 20, 1, par=False, escarcha=False); mechon(B, 6, 8, 23, 18, 2, par=False); mechon(B, 5, 7, 19, 15, 2, par=False, escarcha=False)
    for c in ((4, 31, 8, 8, 33, 11), (4, 29, 8, 8, 31, 9), (4, 32, 11, 8, 33, 13), (4, 31, 17, 8, 33, 20), (4, 29, 19, 8, 31, 20), (4, 21, 17, 8, 24, 20), (4, 24, 19, 8, 25, 20)):
        pon(B, Z(B, *c), None)
    cajas(B, [(8, 25, 10, 9, 31, 18), (8, 22, 9, 9, 25, 16), (8, 18, 8, 9, 22, 13)])
    pelaje(B, [(30, 2.6), (25, 4), (19, 5), (0, 6)] if not A else [(30, 1.5), (25, 2.5), (19, 3), (0, 3.5)])
    return B


def pierna(A):
    B = lienzo(1, 3, 3, 11, 23, 25, 35, corre=(.06, 0, .04))
    w = 8 if A else 7
    cajas(B, [(4, 13, 7, w, 19, 13), (4, 10, 10, w, 15, 16), (4, 7, 13, w, 12, 19)])
    pelaje(B, PATA if not A else PATA_A)
    return B


def pie(A):
    B = lienzo(0, 0, 6, 11, 15, 25, 36, corre=(-.05, 0, -.05))
    cajas(B, [(4, 6, 15, 7, 12, 20), (4, 9, 20, 7, 12, 21), (4, 2, 14, 7, 8, 18), (3, 0, 10, 8, 3, 17), (3, 0, 9, 8, 2, 10)])
    if A:
        cajas(B, [(4, 6, 15, 8, 12, 20), (4, 2, 14, 8, 8, 18), (3, 0, 9, 9, 3, 17), (3, 0, 8, 9, 2, 9)])
    pon(B, Z(B, 5, 0, 8, 6, 2, 10), None)
    pelaje(B, [(9, 5), (4, 6), (0, 6.5)] if not A else [(9, 3.5), (4, 5), (0, 6)], mechas=False)
    for xx in ((3, 4, 6, 8) if A else (3, 4, 6, 7)):
        pon(B, Z(B, xx, 0, 7 if A else 8, xx + 1, 1, 8 if A else 9), "diente", -1 if xx in (4, 6) else 0)
    tono(B, Z(B, 3, 2, 10, 8, 3, 17), -1)
    return B


def esquirla(n):
    """Esquirla de cristal que flota: nace en el origen y se coloca con `en`."""
    S = lienzo(-3, -4, -3, 3, 6, 3, 40 + n, "cristal")
    x, y, z = S.xyz
    if n == 0:
        for c, t in (((-1, -3, -1, 1, 3, 1), 0), ((-1, 3, -1, 0, 5, 0), 2), ((0, -4, 0, 1, -3, 1), -1)):
            pon(S, Z(S, *c), "cristal", t)
        pon(S, Z(S, -1, -1, 0, 1, 2, 1), "luzc")
    else:
        for c, t in (((-1, -2, -1, 1, 2, 1), 0), ((0, 2, 0, 1, 3, 1), 2), ((-1, -3, -1, 0, -2, 0), -1)):
            pon(S, Z(S, *c), "cristal", t)
        pon(S, Z(S, -1, 0, -1, 1, 1, 0), "luzc")
    return S


def armar(alfa=False):
    A = alfa
    materiales(A)
    F = Fiera("Alfa" if A else "LoboCristal", alto=5.8 if A else 5.6, **(PUNTOS_ALFA if A else PUNTOS))
    F.parte("LowerTorso", grupa(A)); F.parte("UpperTorso", pecho(A)); N = cuello(A)
    F.parte("Cuello", N, 1); F.extra("Melena", "UpperTorso", PUNTOS["nuca"], N, 2); F.parte("Head", cabeza(A))
    F.parte("Quijada", quijada(A)); F.parte("Orejas", orejas(A))
    c1, c2 = cola(A)
    F.parte("Cola", c1); F.parte("Cola2", c2)
    if A:
        F.parte("RightUpperArm", brazo(A, True)); F.parte("LeftUpperArm", brazo(A), espejo=True)
    else:
        F.par("UpperArm", brazo(A))
    F.par("LowerArm", antebrazo(A)); F.par("Hand", mano(A))
    F.par("UpperLeg", muslo(A)); F.par("LowerLeg", pierna(A)); F.par("Foot", pie(A))
    if A:  # giran despacio alrededor de la cresta (su punto de giro está en el eje del lomo, ellas a un lado)
        F.extra("EsquirlaA", "UpperTorso", (0, 51, -4), esquirla(0), en=(6, 51, -4), flota=dict(eje=(0, 1, 0), gira=.9, sube=1.5, fase=0))
        F.extra("EsquirlaB", "LowerTorso", (0, 44, 12), esquirla(1), en=(-5, 44, 12), flota=dict(eje=(0, 1, 0), gira=-1.3, sube=1.0, fase=2.1))
    return F


def cerca(tipo, nombre=None, lado=1, cara=False):
    """Fotos grandes para revisar: de lado y de tres cuartos (lado=-1: su otro costado), o la cara de cerca."""
    from fotos import tomar, retrato, SAL
    from PIL import Image
    k = dict(ancho=900, alto=800, fondo="#C6D8F0")
    if cara:
        fs = [retrato(tipo, "_c0", (-14 * lado, 6, -34), (0, 4.6, -3), fov=9, **k), retrato(tipo, "_c1", (16 * lado, 9, -30), (0, 4.6, -2), fov=10, **k)]
    else:
        fs = [retrato(tipo, "_c0", (-60 * lado, 6, -1), (0, 3.4, 0), fov=10, **k), retrato(tipo, "_c1", (-22 * lado, 9, -32), (0, 3.2, 0), fov=14, **k)]
    tomar(fs, "_cerca", 2)
    h = Image.new("RGB", (1800, 800))
    for i in range(2):
        h.paste(Image.open(SAL / f"_c{i}.png").convert("RGB"), (i * 900, 0)); (SAL / f"_c{i}.png").unlink()
    h.save(SAL / f"{nombre or tipo + '_cerca'}.png")


def retrato_vivo(tipo, guion, t, vista=(-38, 9), zoom=.85):
    """sal/<Tipo>_frente.png: un momento de sus animaciones de verdad, de tres cuartos."""
    import mueve
    E = mueve.escena([(tipo, 0, 0, guion)])
    return mueve.hoja(E, f"sal/{tipo}_frente.png", momentos=[t], columnas=1, tam=(1000, 1000), vista=vista, zoom=zoom, partes=1)


def lejos(tipo):
    """Cómo se ve chico (60 px de alto) sobre la nieve: sal/<Tipo>_lejos.png, ampliado 4 veces para poder mirarlo."""
    from fotos import tomar, retrato, SAL
    from PIL import Image
    k = dict(ancho=600, alto=400, fondo="#C6D8F0")
    tomar([retrato(tipo, "_l0", (-60, 6, -8), (0, 3.2, 0), fov=10, **k), retrato(tipo, "_l1", (-22, 9, -32), (0, 3.0, 0), fov=14, **k)], "_lejos", 2)
    h = Image.new("RGB", (800, 280), "#C6D8F0")
    for i in range(2):
        im = Image.open(SAL / f"_l{i}.png").convert("RGB").resize((120, 80), Image.LANCZOS); (SAL / f"_l{i}.png").unlink()
        h.paste(im, (20 + i * 130, 10)); h.paste(im.resize((240, 160), Image.NEAREST), (300 + i * 250, 10))
    h.save(SAL / f"{tipo}_lejos.png")


def fotos(tipo):
    import mueve_fiera
    from fotos import vistas
    vistas(tipo)
    mueve_fiera.hojas(tipo)
    if tipo == "Alfa":
        retrato_vivo(tipo, [("espera", .6), ("hace", "aullido", 1.0, 2.2)], 1.75, vista=(-98, 4), zoom=.72)
    else:
        retrato_vivo(tipo, [("anda", 1.8, 19)], 1.47)


if __name__ == "__main__":
    import sys
    F = armar(False)
    f = F.exportar("sal")
    print(F.nombre, f["triangulos"], "triángulos,", len(f["piezas"]), "mallas, textura", F.W, "×", F.H)
    if "fotos" in sys.argv:
        fotos(F.nombre)
