"""Centinela de piedra: estatua guerrera del templo que despertó. El primito del Guardián.
Bloques pesados, hombreras de zigurat (la izquierda rota, con dos piedras flotando unidas por luz), casco de bloque con UN ojo turquesa
en la rendija, puños de mazo, piernas de pilar (plinto, fuste y capitel) y un mandoble de losa con filo de oro. 6.8 studs."""
from chico import *

C = Cuerpo("Centinela", raiz=(0, 18, 0), cintura=(0, 21, 0), cuello=(0, 38, 0), hombro=(13, 34, 0), codo=(17, 26.5, 0), muneca=(17, 19, 0),
           cadera=(6, 18, 0), rodilla=(6, 10, 0), tobillo=(6, 3.5, 0))


def lienzo(x0, y0, z0, x1, y1, z1, semilla):
    """Lienzo que abarca esa caja del modelo; regresa (L, caja en coordenadas del modelo, X, Y, Z del modelo)."""
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla=semilla)

    def caja(a, b, c, d, e, f, mat="piedra", tono=0):
        return L.caja(a - x0, b - y0, c - z0, d - x0, e - y0, f - z0, mat, tono)
    X, Y, Z = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1), np.arange(z0, z1), indexing="ij", sparse=True)
    return L, caja, X, Y, Z


def oros(L, b, cuales, largo=6, peldano=2, sem=0, mat="oro"):
    """Esquinero chico (el del taller pide 11 cubitos o más de largo): placa de oro que abraza la esquina, con la orilla en escalera."""
    n = largo + 2
    A, B, D = np.meshgrid(np.arange(n), np.arange(n), np.arange(n), indexing="ij")
    o = np.sort(np.stack([A, B, D]), 0)
    si = (o[0] <= 1) & ((o[1] - 1) // peldano + (o[2] - 1) // peldano < largo // peldano) & (o[0] + o[1] >= 2)
    raya = si & (o[0] == 0) & (o[1] == o[2]) & (o[1] > 2)
    for q in cuales:
        ex = [(b.c[e + 3] - np.arange(n)) if q[e] > 0 else (b.c[e] - 1 + np.arange(n)) for e in range(3)]
        ok = [(x >= 0) & (x < L.m.shape[e]) for e, x in enumerate(ex)]
        ix = np.ix_(*[x[k] for x, k in zip(ex, ok)])
        s2, r2 = si[np.ix_(*ok)], raya[np.ix_(*ok)]
        m, t = L.m[ix], L.t[ix]
        m[s2], t[s2] = NUM[mat], 0
        t[r2] = -2
        L.m[ix], L.t[ix] = m, t


def banda(b, v, alto=2, mat="oro", lados=("frente", "atras", "der", "izq"), tono=0):
    for l in lados:
        w, _ = b.tam(l)
        b.alzar(l, rect(b.hoja(l), 0, v, w, alto), 1, mat, tono)


def remaches(b, lado, v, cada=4, desde=1, tono=3):
    w, _ = b.tam(lado)
    M = b.hoja(lado)
    for u in range(desde, w, cada):
        M[v, u] = True
    b.tono(lado, M, tono, 1)


# ───────────── tronco: cadera con cinturón de oro, vientre oscuro de hiladas y pecho de losa con el símbolo ─────────────
T, caja, X, Y, Z = lienzo(-17, 12, -13, 17, 44, 13, 3)
cad = caja(-10, 16, -7, 10, 22, 7)
T.bisel(cad.c, 1)
banda(cad, 0, 3)                                                    # cinturón
for l in ("frente", "atras", "der", "izq"):
    remaches(cad, l, 1, 3)
h = cad.hoja("frente")                                              # hebilla: placa escalonada de oro
cad.alzar("frente", rect(h.copy(), 6, 0, 8, 6), 2, "oro")
cad.alzar("frente", rect(h.copy(), 8, 1, 4, 3), 3, "oro", 2)
cad.tono("frente", rect(h.copy(), 9, 2, 2, 1), -4, 3)
vie = caja(-10, 21, -7, 10, 28, 7, "piedraOscura", 1)
for v in (2, 5):
    vie.junta("frente", [(0, v), (19, v)], -2, 1), vie.junta("atras", [(0, v), (19, v)], -2, 1)
vie.junta("frente", [(6, 2), (6, 5)], -2, 1), vie.junta("frente", [(12, 0), (12, 2)], -2, 1), vie.junta("frente", [(10, 5), (10, 7)], -2, 1)
pec = caja(-13, 27, -9, 13, 40, 8)
T.bisel(pec.c, 1)
T.despostillar(pec.c, 7, 3, 4)
f = "frente"
pec.hundir(f, rect(pec.hoja(f), 5, 3, 16, 9), 1)                    # panel del símbolo
M = pec.hoja(f)
marco(M, 9, 4, 8, 7, 2), rect(M, 12, 7, 2, 1)                       # ojo cuadrado del templo
for u in (6, 18):                                                   # barras de conteo a los lados
    rect(M, u, 4, 2, 3), rect(M, u, 8, 2, 3)
pec.grabar(f, M, "turquesa")
pec.junta(f, [(0, 2), (4, 2)], -2, 1), pec.junta(f, [(21, 9), (25, 9)], -2, 1)
pec.grieta(f, 25, 0, -0.8, 0.7, 9, 3)
col = caja(-7, 39, -9, 7, 41, 8, "piedraOscura", 2)                 # gola de piedra
caja(-5, 40, -5, 5, 43, 5, "piedraOscura")                          # cuello: entra en el casco
M = pec.hoja("atras")                                               # espalda: losa con greca
pec.hundir("atras", rect(pec.hoja("atras"), 6, 3, 14, 8), 1)
espiral(M, 9, 3, 8, 2)
pec.grabar("atras", M, "turquesa")
for a, b in ((0, 6), (20, 26)):
    pec.junta("atras", [(a, 6), (b, 6)], -2, 1)
pec.musgo(f, 0, 7, 0, 7, .8, 5), pec.tapete("arriba", 0, 0, 8, 17, .7, 2)
pec.musgo("atras", 17, 26, 0, 6, .8, 7)
T.cortar(1)
T.cortar(2, Y >= 22)
C.parte("LowerTorso", T, 1), C.parte("UpperTorso", T, 2)

# ───────────── casco-cabeza: bloque con visera, rendija oscura y un solo ojo ─────────────
H, caja, X, Y, Z = lienzo(-14, 35, -14, 14, 64, 14, 5)
cab = caja(-8, 38, -8, 8, 47, 8)                                    # cara y quijada
gor = caja(-10, 46, -9, 10, 55, 10)                                 # gorro del casco: sobresale como visera
H.bisel(gor.c, 1)
H.despostillar(gor.c, 5, 3, 2)
f = "frente"
ren = rect(cab.hoja(f), 2, 1, 12, 5)                                # rendija
cab.hundir(f, ren, 2)
i, _ = cab.donde(f, ren, -2)
H.m[i], H.t[i] = NUM["piedraOscura"], -3
i, _ = cab.donde(f, rect(cab.hoja(f), 6, 2, 4, 3), -1)              # EL ojo: un escalón afuera del fondo, para que se vea desde arriba
H.m[i] = NUM["turquesa"]
for u in (3, 6, 9, 12):                                             # rejilla de la quijada
    cab.hundir(f, rect(cab.hoja(f), u, 7, 1, 2), 1)
    cab.tono(f, rect(cab.hoja(f), u, 7, 1, 2), -3)
for l in ("der", "izq"):                                            # carrilleras
    cab.alzar(l, rect(cab.hoja(l), 3, 2, 10, 7), 1, "piedra", 1)
    cab.tono(l, marco(cab.hoja(l), 3, 2, 10, 7, 1), -2, 1)
gor.alzar(f, rect(gor.hoja(f), 9, 2, 2, 7), 1, "oro", 1)            # nasal de oro
gor.tono(f, rect(gor.hoja(f), 0, 7, 20, 2), 1.5)
for l in ("der", "izq", "atras", "frente"):
    w, _ = gor.tam(l)
    if l != "frente":                                               # al frente va liso: dos paneles ahí parecían ojos
        gor.hundir(l, rect(gor.hoja(l), 4, 2, w - 8, 4), 1)
    gor.junta(l, [(0, 7), (w - 1, 7)], -2, 1)
gor.junta(f, [(5, 0), (5, 7)], -2, 1), gor.junta(f, [(15, 3), (15, 7)], -2, 1), gor.junta(f, [(11, 3), (19, 3)], -2, 1)
caja(-8, 55, -2, 8, 57, 2, "oro"), caja(-6, 57, -2, 6, 59, 2, "oro", 1), caja(-3, 59, -2, 3, 61, 2, "oro", 2), caja(-1, 61, -1, 1, 62, 1, "oro", 3)   # cresta de templo, atravesada
caja(-7, 55, -3, -5, 56, 3, "oro", -1), caja(5, 55, -3, 7, 56, 3, "oro", -1), caja(-1, 55, -3, 1, 60, -2, "oro", -2), caja(-1, 55, 2, 1, 60, 3, "oro", -2)
gor.tapete("arriba", 10, 12, 20, 19, .85, 3), gor.musgo("izq", 6, 19, 0, 7, .8, 2), gor.musgo("atras", 0, 9, 0, 9, .8, 4)
gor.grieta(f, 3, 0, 0.4, 1, 6, 2)
C.parte("Head", H)


# ───────────── hombreras de zigurat (la izquierda, rota) ─────────────
def hombrera(rota):
    A, caja, X, Y, Z = lienzo(6, 20, -13, 30, 50, 13, 7 + rota)
    caja(13, 23, -4, 21, 30, 4, "piedraOscura", 1)                  # el brazo: entra en la codera
    blo = caja(11, 29, -9, 25, 40, 9)
    A.bisel(blo.c, 1)
    A.despostillar(blo.c, 4, 3, 1 + rota)
    esc = caja(13, 40, -6, 23, 43, 6, "piedra", 1)                  # segundo escalón
    for l in ("der", "frente", "atras", "izq"):
        w, _ = blo.tam(l)
        blo.hundir(l, rect(blo.hoja(l), 3, 3, w - 6, 5), 1)
        blo.tono(l, rect(blo.hoja(l), 3, 3, w - 6, 5), -1, -1)
        blo.junta(l, [(0, 9), (w - 1, 9)], -2, 1)
    blo.tono("abajo", marco(blo.hoja("abajo"), 1, 1, 12, 16, 1), -2)
    if not rota:
        oros(A, blo, [(1, 1, -1), (1, 1, 1)], 6, 2, 5)
        oros(A, esc, [(1, 1, -1), (1, 1, 1), (-1, 1, -1), (-1, 1, 1)], 4, 2, 9)
        esc.tapete("arriba", 0, 5, 7, 12, .8, 6), blo.musgo("atras", 0, 7, 0, 6, .8, 3)
    else:
        oros(A, blo, [(1, 1, 1)], 6, 2, 6)
        oros(A, esc, [(-1, 1, 1), (-1, 1, -1)], 4, 2, 9)
        # mordida grande: se llevó la esquina de arriba, afuera y al frente; queda la roca al vivo en escalones
        q = lambda a, n: np.floor(a / n) * n
        r = ruido3(A.m.shape, 4, 12)
        fuera = (q(X - 11, 3) * .9 + q(Y - 29, 3) * 1.0 - q(Z + 9, 3) * .75 + (r - .5) * 5) > 14
        vivo = (A.m > 0) & ~fuera
        A.m[fuera] = AIRE
        orilla = np.zeros_like(vivo)
        for e in range(3):
            for s in (1, -1):
                orilla |= vivo & correr(fuera, e, s)
        A.m[orilla & (A.m != NUM["oro"])] = NUM["piedraOscura"]
        A.t[orilla] = 1 + (r[orilla] > .5) * 2
        blo.grieta("der", 2, 4, 1, .6, 9, 4), blo.grieta("frente", 9, 3, -.3, 1, 7, 5)
    return A


AD, AI = hombrera(0), hombrera(1)
C.parte("RightUpperArm", AD), C.parte("LeftUpperArm", AI, espejo=True)

# ───────────── antebrazos gordos con codera y símbolo; puños de mazo ─────────────
B, caja, X, Y, Z = lienzo(9, 13, -9, 25, 33, 9, 9)
ant = caja(13, 16, -4, 21, 27, 4, "piedraOscura", 2)
cod = caja(12, 25, -5, 22, 30, 5)                                   # codera: tapa la junta del codo
B.bisel(cod.c, 1)
cod.hundir("arriba", rect(cod.hoja("arriba"), 1, 1, 8, 8), 2)       # hueco donde entra el brazo
for l in ("der", "frente", "atras"):
    M = ant.hoja(l)
    rect(M, 3, 2, 2, 6), rect(M, 1, 4, 6, 2)                        # cruz del templo
    ant.grabar(l, M, "turquesa")
cod.musgo("der", 0, 6, 0, 5, .8, 1)
C.par("LowerArm", B)

G, caja, X, Y, Z = lienzo(8, 5, -10, 26, 24, 10, 11)
pun = caja(12, 9, -5, 22, 20, 5)
G.bisel(pun.c, 1)
G.despostillar(pun.c, 3, 2, 6)
banda(pun, 1, 2, "oro")                                             # zuncho de oro en la muñeca
for l in ("der", "frente", "atras"):                                # dientes del mazo
    w, _ = pun.tam(l)
    for u in (1, w - 4):
        pun.alzar(l, rect(pun.hoja(l), u, 5, 3, 4), 1, "piedra", 2)
for u in (3, 6):                                                    # dedos
    pun.junta("abajo", [(u, 1), (u, 8)], -3, 1)
    pun.junta("frente", [(u, 8), (u, 10)], -3, 1)
C.par("Hand", G)

# ───────────── piernas de pilar: capitel (muslo), fuste (espinilla) y plinto (pie) ─────────────
P, caja, X, Y, Z = lienzo(-3, 4, -11, 15, 24, 10, 13)
mus = caja(2, 11, -5, 11, 19, 5, "piedraOscura", 2)
cap = caja(1, 8, -6, 11, 12, 5)                                     # capitel: tapa la rodilla
cap2 = caja(1, 10, -7, 12, 12, 6, "piedra", 1)
cap.hundir("abajo", rect(cap.hoja("abajo"), 2, 2, 6, 7), 3)
for l in ("frente", "der", "atras"):
    w, _ = mus.tam(l)
    mus.junta(l, [(0, 4), (w - 1, 4)], -2, 1)
cap2.musgo("frente", 0, 5, 0, 4, .8, 2)
C.par("UpperLeg", P)

Q, caja, X, Y, Z = lienzo(-1, 0, -8, 13, 14, 8, 15)
fus = caja(3, 2, -4, 9, 11, 3, "piedraOscura", 2)
for l in ("frente", "der", "izq", "atras"):                         # estrías
    w, _ = fus.tam(l)
    for u in range(1, w - 1, 2):
        fus.tono(l, rect(fus.hoja(l), u, 0, 1, 9), -2.5)
C.par("LowerLeg", Q)

F, caja, X, Y, Z = lienzo(-3, 0, -12, 15, 10, 9, 17)
pli = caja(1, 0, -9, 11, 3, 5)
pl2 = caja(2, 3, -6, 10, 5, 4, "piedra", 1)
oros(F, pli, [(1, -1, -1), (-1, -1, -1)], 4, 2, 4)
pli.tapete("arriba", 0, 0, 6, 5, .8, 2)
C.par("Foot", F)

# ───────────── mandoble: losa tallada con filo de oro y símbolos que brillan; a dos manos ─────────────
gy = 19 - .15 * 18                                                   # por donde pasa el mango (16.3)
W, caja, X, Y, Z = lienzo(13, 6, -42, 21, 28, 18, 19)
W.origen = np.array([12.5, gy - 11, -42.0])                          # el mango queda centrado en x = 16.5 … 17.5 → 17, y = 16.3
caja = lambda a, b, c, d, e, f, mat="piedra", tono=0: W.caja(a, b, c + 42, d, e, f + 42, mat, tono)   # x, y locales; z del modelo
caja(3, 10, -3, 6, 12, 10, "piedraOscura", 1)                        # mango (x 3…6 local = 15.5…18.5)
for z in (-1, 5, 8):
    caja(3, 10, z, 6, 12, z + 1, "oro", -1)
caja(2, 9, 10, 7, 13, 12, "oro")                                     # pomo chato (para no taparle la cara cuando descansa en el mandoble)
caja(3, 8, 10, 6, 14, 11, "oro", 2)
caja(2, 4, -6, 7, 18, -3, "oro")                                     # guarda
caja(2, 3, -5, 7, 5, -2, "oro", 1), caja(2, 17, -5, 7, 19, -2, "oro", 1)
hoj = caja(3, 5, -34, 6, 17, -6)                                     # hoja de losa
caja(3, 7, -37, 6, 17, -34), caja(3, 10, -39, 6, 17, -37), caja(3, 13, -40, 6, 17, -39)
fil = caja(3, 4, -34, 6, 6, -6, "oro")                               # filo de oro (mira hacia abajo)
caja(4, 3, -33, 5, 4, -7, "oro", 2)
caja(3, 6, -37, 6, 8, -34, "oro"), caja(3, 9, -39, 6, 11, -37, "oro"), caja(3, 12, -40, 6, 14, -39, "oro")
caja(4, 17, -30, 5, 18, -8, "piedraOscura")                          # lomo
for l in ("der", "izq"):
    M = hoj.hoja(l)
    w = M.shape[1]
    D = hoja(28, 12)
    marco(D, 1, 3, 6, 6, 2)                                          # cuadro, raya, rombo, raya: se leen de la guarda a la punta
    rect(D, 9, 5, 4, 2)
    rombo(D, 18, 6, 3, 2)
    rect(D, 23, 5, 3, 2)
    pegar(M, D if l == "izq" else D[:, ::-1], 0, 0)
    hoj.grabar(l, M, "turquesa")
    hoj.grieta(l, 10, 0, .4, 1, 6, 3)
W.despostillar(hoj.c, 5, 2, 3)
C.arma(W)

# ───────────── lo que flota y lo que cuelga ─────────────
S1, caja, X, Y, Z = lienzo(-34, 36, -8, -17, 54, 8, 21)              # piedra grande del hombro roto, con su hilo de luz
p = caja(-30, 44, -4, -23, 51, 3)
S1.bisel(p.c, 1)
S1.despostillar(p.c, 4, 2, 2)
oros(S1, p, [(-1, 1, -1)], 4, 2, 2)
caja(-24, 42, -1, -23, 43, 0, "turquesa"), caja(-22, 41, 0, -21, 42, 1, "turquesa")
i, _ = p.donde("abajo", rect(p.hoja("abajo"), 2, 2, 3, 3), 0)
S1.m[i] = NUM["turquesa"]
C.extra("PiedraA", "UpperTorso", (-26.5, 47, 0), S1, flota=dict(eje=(0, 1, 0), gira=0, sube=1.6, fase=0))
S2, caja, X, Y, Z = lienzo(-36, 32, 0, -24, 44, 10, 23)
p = caja(-33, 36, 2, -28, 41, 7, "piedraOscura", 2)
S2.bisel(p.c, 1)
caja(-28, 38, 4, -27, 39, 5, "turquesa"), caja(-30, 42, 5, -29, 43, 6, "turquesa")
C.extra("PiedraB", "UpperTorso", (-30.5, 38, 4.5), S2, flota=dict(eje=(0, 1, 0), gira=0, sube=1.1, fase=2.4))


def cortina(x0, y1, z0, ancho, largos, sem, grueso=2):
    """Musgo que cuelga: mechones de 2 de ancho, de largos distintos, con copetes."""
    V, caja, X, Y, Z = lienzo(x0 - 2, y1 - max(largos) - 3, z0 - 2, x0 + ancho + 2, y1 + 2, z0 + grueso + 2, sem)
    r = np.random.default_rng(sem)
    caja(x0, y1 - 3, z0, x0 + ancho, y1, z0 + grueso, "musgo", 1)
    for k, n in enumerate(largos):
        if n:
            caja(x0 + 2 * k, y1 - n, z0 + (k % 2) * (grueso - 1), x0 + 2 * k + 2, y1 - 2, z0 + (k % 2) * (grueso - 1) + 1, "musgo", int(r.integers(-2, 2)))
            caja(x0 + 2 * k, y1 - n, z0, x0 + 2 * k + 1, y1 - n + 2, z0 + grueso, "musgo", 2)
    return V


C.extra("Musgo", "UpperTorso", (1, 39, 9), cortina(-8, 40, 8, 18, (9, 14, 17, 12, 16, 0, 13, 8, 10), 27), cuelga=dict(punta=(0, -15, 1), tope=55, dura=45, atras=True))
C.extra("MusgoHombro", "RightUpperArm", (19, 40, -10), cortina(14, 41, -11, 10, (8, 12, 6, 0, 9), 29, 1), cuelga=dict(punta=(0, -10, 0), tope=40, dura=60, atras=False))

if __name__ == "__main__":
    C.exportar("sal")
