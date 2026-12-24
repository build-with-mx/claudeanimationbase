"""El Nido de Ceniza: la arena del Fénix (cráter de volcán) y su entrada (la Pluma Eterna). Un modelo: `Nido`.

Uso: nido.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Nido.glb/.json con todo)
Con lista de piezas escribe en sal/Nido_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.
Cada pieza trae su tamaño de cubito (`k`): 2 = cubitos de 1/4 de stud (paños, nido), 1.5 y 1 para lo que se ve de cerca.
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py y fundicion.py; materiales del Fénix."""
import sys
import math
from fundicion import *
from automata import superficie
import fenix as FX          # deja «pluma» en carmesí→amarillo, y trae oroViejo, magma, fuego y llama (las dos únicas luces)

material("basalto", Material(["#06060C", "#0D0E18", "#161827", "#212437", "#2E3349", "#3E445D", "#515973", "#6A738D", "#8993AB", "#B0B9CC"], 3, 0.0, 0.9, 0.7, 1.0))
material("basaltoM", Material(["#09050F", "#130B1B", "#1E132A", "#2B1D3B", "#3A294D", "#4C3860", "#614D76", "#7B6790", "#9A88AC"], 3, 0.0, 0.9, 0.7, 1.0))
material("cenizaN", Material(["#17131A", "#262128", "#373138", "#4A4449", "#5F595B", "#76706F", "#8E8884", "#A8A19A", "#C3BCB1", "#DDD6C8"], 5, 0.0, 1.0, 0.6, 0.6))
material("canon", Material(["#070506", "#100D0E", "#1B1718", "#2A2424", "#3C3432", "#524843", "#6D625A", "#8C8176", "#AFA597", "#D6CDBB"], 3, 0.0, 0.9, 0.6, 0.9))
material("tierraQ", Material(["#090505", "#140B09", "#20120D", "#2E1A12", "#3E2418", "#503120", "#64402A"], 2, ruido=0.8))
material("cascara", Material(["#1A1214", "#2E2122", "#463431", "#604A42", "#7C6455", "#98806A", "#B49D82", "#CFBB9C", "#E6D7B8"], 4, 0.0, 0.85, 0.6, 1.0))
ROCA = ("basalto", "basaltoM")
LUCES = ("fuego", "llama")
TODO5 = CUATRO + ("arriba",)


# ───────────── ayudas ─────────────
def prisma(L, x0, z0, x1, z1, h, y0=0, mat=None, tono=None, seg=(14, 40)):
    """Un prisma de basalto: caja en tambores (cada tambor con su tono y su junta oscura abajo)."""
    r = L.r
    mat = mat or ("basaltoM" if r.random() < 0.24 else "basalto")
    t0 = float(r.choice([-0.9, -0.5, 0, 0, 0.5, 0.9])) if tono is None else tono
    y = y0
    while y < h:
        y1 = min(h, y + int(r.integers(seg[0], seg[1])))
        if h - y1 < seg[0] // 2:
            y1 = h
        b = L.cj(x0, y, z0, x1, y1, z1, mat, t0 + float(r.choice([-0.5, 0, 0, 0.4])))
        if y > y0:
            L.t[b[0]:b[3], b[1], b[2]:b[5]] -= 2.3
            L.t[b[0]:b[3], b[1] + 1, b[2]:b[5]] += 0.5
        y = y1
    return (x0, y0, z0, x1, h, z1)


def filos(L, lados=CUATRO, luz=1.1, sombra=1.2, canto=1.3, mats=ROCA):
    """Pinta los cantos según el relieve: orilla que sale = clara, rincón = oscuro, labio de arriba = claro, bajo repisa = sombra."""
    for lado in lados:
        P = L.piel(lado)
        H = np.where(P.ok, P.d.astype(np.int32) * P.sg, -99999)

        def nb(da, db):
            V = np.roll(H, (-da, -db), (0, 1))
            if da > 0:
                V[-da:, :] = -99999
            if da < 0:
                V[:-da, :] = -99999
            if db > 0:
                V[:, -db:] = -99999
            if db < 0:
                V[:, :-db] = -99999
            return V
        ok = P.ok & (P.mats(*mats) if mats else True)
        if lado in ("arriba", "abajo"):
            alto, bajo = np.zeros(P.n, bool), np.zeros(P.n, bool)
            for da, db in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = nb(da, db)
                alto |= v > H
                bajo |= v < H
            P.tono(ok & bajo & ~alto, luz * 0.7), P.tono(ok & alto, -sombra)
        else:
            a1, a0, up = nb(1, 0), nb(-1, 0), nb(0, 1)
            P.tono(ok & (a0 < H), luz), P.tono(ok & (a1 < H) & ~(a0 < H), -sombra * 0.6)
            P.tono(ok & ((a0 > H) | (a1 > H)), -sombra)
            P.tono(ok & (up > H), -sombra), P.tono(ok & (nb(0, 2) > H) & ~(up > H), -sombra * 0.5)
            P.tono(ok & (up < H), canto)


def calor(L, G=None, sobre=ROCA, pasos=((2.2, 1), (1.0, 2), (0.0, 3), (-1.0, 4))):
    """Las orillas tomadas por la luz: la roca junto a lo que brilla se pinta de magma, cada vez más apagado."""
    luz = np.isin(L.m, [NUM[n] for n in LUCES])
    if G is not None:
        luz |= G.m > 0
    if not luz.any():
        return
    sup = superficie(L) & np.isin(L.m, [NUM[n] for n in sobre])
    d, dist = luz.copy(), np.full(L.m.shape, 99, np.int8)
    for i in range(1, pasos[-1][1] + 1):
        e = d.copy()
        e[1:] |= d[:-1]
        e[:-1] |= d[1:]
        e[:, 1:] |= d[:, :-1]
        e[:, :-1] |= d[:, 1:]
        e[:, :, 1:] |= d[:, :, :-1]
        e[:, :, :-1] |= d[:, :, 1:]
        dist[e & ~d] = i
        d = e
    for t, i in pasos:
        M = sup & (dist == i)
        L.m[M], L.t[M] = NUM["magma"], t


def veta(P, G, pts, g=3, nucleo=True):
    """Grieta de magma pintada con luz: tramos rectos gordos; los tramos pares llevan núcleo de llama."""
    M, N = P.hoja(), P.hoja()
    for k, ((a0, b0), (a1, b1)) in enumerate(zip(pts, pts[1:])):
        P.rect(min(a0, a1), min(b0, b1), max(a0, a1) + g, max(b0, b1) + g, M)
        if nucleo and k % 2 == 0 and g >= 3 and abs(a1 - a0) + abs(b1 - b0) > 3 * g:
            v = a0 == a1
            P.rect(min(a0, a1) + (1 if v else g), min(b0, b1) + (g if v else 1), max(a0, a1) + g - (1 if v else g), max(b0, b1) + g - (g if v else 1), N)
    P.luz(G, M, "fuego", surco=None)
    P.luz(G, N, "llama", surco=None)
    return M


def nevar(L, ymax=None, sobre=ROCA, lleno=1.0, sem=3, tono=0.0, mat="cenizaN", zona=None):
    """Ceniza pintada sobre lo que mira al cielo."""
    P = L.piel("arriba")
    M = P.mats(*sobre)
    if ymax is not None:
        M &= (P.d - L.cy) < ymax
    if zona is not None:
        M &= zona
    if lleno < 1:
        M &= ruido3((*P.n, 1), 7, sem)[..., 0] < 0.3 + 0.4 * lleno
    T = (ruido3((*P.n, 1), 4, sem + 1)[..., 0] > 0.56) * 0.8 - (ruido3((*P.n, 1), 5, sem + 2)[..., 0] > 0.58) * 0.9 + tono
    P.mat(M, mat, T)
    return M


def estratos(L, paso=3, mats=("cenizaN",), f=0.9):
    """Capas: cada tantos cubitos de alto cambia el tono (se ve en los costados y en cada terraza)."""
    y = np.arange(L.m.shape[1])[None, :, None] // paso
    band = (y % 2) * f - f / 2 - (y % 5 == 0) * 0.8 + (y % 7 == 3) * 0.6
    M = np.isin(L.m, [NUM[m] for m in mats])
    L.t[M] += np.broadcast_to(band, L.m.shape)[M]


def tronco(L, x0, y0, z0, x1, y1, z1, tono=None, brasa=0.0, mat="canon"):
    """Cañón de pluma quemado: caja larga con nudos, lomo claro y las puntas huecas (algunas con brasa adentro)."""
    r = L.r
    d = (x1 - x0, y1 - y0, z1 - z0)
    eje = int(np.argmax(d))
    b = L.cj(x0, y0, z0, x1, y1, z1, mat, float(r.choice([-1.2, -0.6, 0, 0.6])) if tono is None else tono)
    sl = [slice(b[0], b[3]), slice(b[1], b[4]), slice(b[2], b[5])]
    p = b[eje] + int(r.integers(5, 11))
    while p < b[eje + 3] - 4:
        s = list(sl)
        s[eje] = slice(p, p + 1)
        L.t[tuple(s)] -= 2.0
        s[eje] = slice(p + 1, p + 2)
        L.t[tuple(s)] += 0.8
        p += int(r.integers(9, 17))
    if eje != 1:
        s = list(sl)
        s[1] = slice(b[4] - 2, b[4])
        L.t[tuple(s)] += 1.0
        s[1] = slice(b[1], b[1] + 2)
        L.t[tuple(s)] -= 0.8
    o = [e for e in range(3) if e != eje]
    for fin in (b[eje], b[eje + 3] - 1):
        s = list(sl)
        s[eje] = slice(fin, fin + 1)
        L.t[tuple(s)] = 3.2
        s[o[0]], s[o[1]] = slice(b[o[0]] + 2, b[o[0] + 3] - 2), slice(b[o[1]] + 2, b[o[1] + 3] - 2)
        if r.random() < brasa:
            L.m[tuple(s)] = NUM["fuego"]
        else:
            L.t[tuple(s)] = -3.5
    return b


# ───────────── plumas ─────────────
def pluma2d(largo, ancho, q=None, muescas=((0.42, 1), (0.66, 1), (0.52, -1)), ojo=0.6):
    """Dibujo de una pluma parada, [x][y] con la raíz en y = 0: caña, barbas en escalones gordos, muescas y su «ojo» en rombo."""
    q = q or max(2, round(ancho / 11))
    X = np.arange(ancho)[:, None] + 0.5 - ancho / 2
    Y = np.arange(largo)[None, :] + 0.5
    f = Y / largo
    hw, a = np.zeros((1, largo)), 0.0
    for fin, w in ((0.14, 0.0), (0.20, 0.42), (0.28, 0.74), (0.58, 1.0), (0.70, 0.88), (0.80, 0.68), (0.88, 0.46), (0.95, 0.26), (1.01, 0.1)):
        hw = np.where((f >= a) & (f < fin), w, hw)
        a = fin
    cana = max(1.5, ancho * 0.05)
    lim = np.maximum(np.where(X < 0, 0.72, 1.0) * hw * ancho / 2, cana)
    F = np.abs(X) <= lim
    for fn, s in muescas:
        F &= ~((X * s > lim * 0.5) & (np.abs(Y - fn * largo) < q * 0.75))
    rel = np.clip((np.abs(X) - cana) / np.maximum(lim - cana, 1), 0, 1)
    raq = (np.abs(X) <= cana) & (f < 0.93) & F
    c = Y - np.floor(np.abs(X) / q) * q
    linea = (np.floor(c / (2.5 * q)) != np.floor((c + 1) / (2.5 * q))) & ~raq
    oj = np.full(F.shape, 9.0)
    if ojo:
        d = np.floor(np.abs(X) / q) * q / (0.36 * ancho) + np.floor(np.abs(Y - ojo * largo) / q) * q / (0.13 * largo)
        oj = np.where(F, d, 9.0)
    B = F.copy()
    B[1:] &= F[:-1]
    B[:-1] &= F[1:]
    B[:, 1:] &= F[:, :-1]
    B[:, :-1] &= F[:, 1:]
    B[0], B[-1], B[:, -1] = False, False, False
    return dict(F=F, rel=rel, raq=raq, linea=linea, ojo=oj, f=np.broadcast_to(f, F.shape).copy(), X=np.broadcast_to(X, F.shape).copy(), borde=F & ~B, q=q)


def tonos_pluma(D, viva):
    rel, raq, f, oj = D["rel"], D["raq"], D["f"], D["ojo"]
    if viva:
        t = np.select([raq, rel < 0.3, rel < 0.55, rel < 0.8], [-2.7, -1.4, 0.6, 2.8], 5.0) + 1.8 * f
        t = np.where(D["linea"], t - 1.5, t)
        t = np.where(oj <= 1.0, np.where(oj <= 0.4, -2.4, np.where(oj <= 0.72, 6.5, -1.2)), t)
    else:
        t = np.select([raq, rel < 0.3, rel < 0.55, rel < 0.8], [-3.2, -2.2, -1.2, -0.2], 0.9) + 1.0 * f
        t = np.where(D["linea"], t - 1.6, t)
        t = np.where(oj <= 1.0, np.where(oj <= 0.4, -3.0, np.where(oj <= 0.72, 2.6, -2.6)), t)
    return t


def pluma3d(largo, ancho, viva=True, sem=1, k=1.0, q=None, luz=True, niveles=(1, 2, 3), raquis=None, ojo=0.6, muescas=((0.42, 1), (0.66, 1), (0.52, -1))):
    """Pluma gigante de dos caras: filo delgado, barbas más gruesas y la caña al centro. Viva = carmesí con el filo de luz; si no, petrificada."""
    D = pluma2d(largo, ancho, q, muescas, ojo)
    F, rel, raq, f, oj, X = D["F"], D["rel"], D["raq"], D["f"], D["ojo"], D["X"]
    t = tonos_pluma(D, viva)
    mat = "pluma" if viva else "cenizaN"
    L = Lz(ancho, largo, 2 * niveles[2], sem, mx=2, my=2, mz=2, k=k)
    i0, j0 = L.cx - ancho // 2, L.cy

    def llena(M, half, m, tt=None):
        xs, ys = np.nonzero(M)
        for z in range(-half, half):
            L.m[xs + i0, ys + j0, z + L.cz] = NUM[m]
            if tt is not None:
                L.t[xs + i0, ys + j0, z + L.cz] = tt[xs, ys] if not np.isscalar(tt) else tt
    llena(F, niveles[0], mat, t)
    llena(F & ((rel < 0.6) | (oj <= 0.72)), niveles[1], mat, t)
    cw = np.abs(X) <= max(1.5, ancho * 0.05)
    llena(cw & F & (f < 0.93), niveles[2], raquis or mat, t if not raquis else -1.0)
    if viva and luz:
        llena(D["borde"] & (f > 0.2) & ~raq, niveles[0], "fuego", 0)
        llena(F & (f > 0.93), niveles[0], "llama", 0)
        llena(oj <= 0.4, niveles[1], "llama", 0)
    elif viva:
        llena(F & (f > 0.95), niveles[0], "fuego", 0)
    else:
        llena(D["borde"] & (X < 0) & (f > 0.3) & (f <= 0.9), niveles[0], "fuego", 0)
        llena(F & (f > 0.9), niveles[0], "fuego", 0)
        llena(F & (f > 0.95), niveles[0], "llama", 0)
        if ojo:
            llena(oj <= 0.4, niveles[1], "fuego", 0)
    return L


# ═════════════════════════ EL CRÁTER ═════════════════════════
def crater(tipo="A"):
    """Paño de pared de 40 × 46 × 9 studs (cubitos de 1/4): frente en z = −18…0, espalda en z = +18 (sin cara de atrás)."""
    L = Lz(160, 184, 36, 61 if tipo == "A" else 64, mx=2, my=2, k=2.0)
    r = L.r
    G = L.gemelo()
    L.cj(-80, 0, 6, 80, 150, 18, "basalto", -2)
    if tipo == "A":
        zonas = [(-80, -64, "extremo"), (-64, -24, "grupo"), (-24, 16, "canal"), (16, 64, "grupo"), (64, 80, "extremo")]
    else:
        zonas = [(-80, -64, "extremo"), (-64, -28, "grupo"), (-28, 28, "laja"), (28, 64, "grupo"), (64, 80, "extremo")]
    altos = [152, 156, 160, 164, 168, 172, 176, 180, 184]
    zant, hay184 = 0, False
    for x0, x1, que in zonas:
        if que == "extremo":
            h = 176 if x0 < 0 else 164
            prisma(L, x0, -13, x1, 18, h)
            L.quita(x0, h - 10, -13, x1, h + 1, -8)
            prisma(L, x0 + (0 if x0 < 0 else 6), -16, x1 - (6 if x0 < 0 else 0), -13, 96 if x0 < 0 else 120)
            continue
        if que == "laja":
            prisma(L, x0, -4, x1, 18, 172, mat="basalto", tono=-0.6, seg=(200, 201))
            L.quita(x0, 160, -4, x0 + 22, 173, 19), L.quita(x1 - 12, 166, -4, x1, 173, 19)
            continue
        x = x0
        while x < x1:
            w = int(r.choice([8, 10, 10, 12, 14])) if que == "grupo" else 10
            if x1 - (x + w) < 8:
                w = x1 - x
            zs = [z for z in ((-11, -9, -7, -5, -3) if que == "grupo" else (-2, -1, 0, 1)) if z != zant]
            zf = int(r.choice(zs))
            zant = zf
            h = int(r.choice(altos))
            if not hay184 and x > -30:
                h, hay184 = 184, True
            prisma(L, x, zf, x + w, 18, h)
            if r.random() < 0.45:
                d = int(r.choice([6, 10, 14]))
                L.quita(x, h - d, zf, x + w, h + 1, zf + int(r.choice([4, 8])))
            x += w
    # fila de enfrente: columnas rotas (repisas donde se junta la ceniza)
    repisas = []
    for x0, x1, que in zonas:
        if que != "grupo":
            continue
        x = x0
        while x < x1 - 6:
            w = int(r.choice([10, 12, 14, 16]))
            w = min(w, x1 - x)
            h = int(r.choice([10, 16, 24, 34, 48, 64, 84, 108, 124]))
            zf = int(r.choice([-18, -17, -15, -14]))
            if h:
                prisma(L, x, zf, x + w, -4, h)
                repisas.append((x, zf, x + w, h))
                if h > 40 and r.random() < 0.6:
                    L.quita(x, h - 8, zf, x + w // 2, h + 1, zf + 5)
            x += w
    # ceniza: montoncitos en las repisas y contra el pie del muro
    for x0, zf, x1, h in repisas:
        if r.random() < 0.9:
            L.cj(x0 + 1, h, zf + 2, x1 - 1, h + 2, -4, "cenizaN", 1.0)
            L.cj(x0 + 3, h + 2, zf + 5, x1 - 2, h + 5, -4, "cenizaN", 1.8)
    for x0, x1, hh in ((-80, -50, 5), (-30, 4, 4), (20, 44, 6), (56, 80, 4)) if tipo == "A" else ((-80, -56, 4), (-34, 36, 5), (50, 80, 6)):
        L.cj(x0, 0, -18, x1, hh, -6, "cenizaN", 0.3)
        L.cj(x0 + 5, hh, -14, x1 - 7, hh + 3, -6, "cenizaN", 1.0)
    F = L.piel("frente")
    if tipo == "A":
        veta(F, G, [(-7, 10), (-7, 50), (3, 50), (3, 92), (-11, 92), (-11, 126), (-3, 126), (-3, 156)], 5)
        veta(F, G, [(-14, 30), (-7, 30)], 4, nucleo=False), veta(F, G, [(3, 70), (14, 70), (14, 80)], 3, nucleo=False), veta(F, G, [(-11, 108), (-20, 108), (-20, 118)], 3, nucleo=False)
        veta(F, G, [(-46, 82), (-46, 104), (-52, 104), (-52, 132)], 2)
        veta(F, G, [(42, 8), (42, 30), (47, 30), (47, 52)], 2)
    else:
        veta(F, G, [(-50, 8), (-50, 40), (-44, 40), (-44, 64)], 2)
        veta(F, G, [(46, 96), (46, 122), (52, 122), (52, 150)], 2)
        fosil(L, G)
        F = L.piel("frente")
    for _ in range(7):
        grieta(F, r, int(r.integers(-70, 70)), int(r.integers(60, 170)), int(r.integers(12, 26)), r.uniform(-0.5, 0.5))
    filos(L, ("frente", "der", "izq", "arriba"))
    nevar(L, 150, lleno=0.9)
    nevar(L, None, lleno=0.3, sem=9, tono=-1.0)
    estratos(L)
    calor(L, G)
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()), P_(G))


def fosil(L, G):
    """La pluma petrificada de 34 studs hundida en la laja del paño B: gris ceniza, caña de oro viejo y un filo todavía encendido."""
    largo, ancho, pad, y0 = 138, 52, 12, 14
    D = pluma2d(largo, ancho, 4)
    W = ancho + 2 * pad

    def sesga(A, vacio):
        S = np.full((W, largo), vacio, A.dtype)
        for y in range(largo):
            s = int(round((y - largo / 2) * 0.11 / 4)) * 4
            S[pad + s:pad + s + ancho, y] = A[:, y]
        return S
    Fm, T, raq, f, X, oj, borde = (sesga(D["F"], False), sesga(tonos_pluma(D, False) + 1.2, 0.0), sesga(D["raq"], False), sesga(D["f"], 0.0), sesga(D["X"], 0.0),
                                   sesga(D["ojo"], 9.0), sesga(D["borde"], False))
    i0, j0, zs = L.cx - W // 2, L.cy + y0, L.cz - 4
    P = L.piel("frente")      # sombra pintada alrededor (la huella en la roca)
    H = Fm.copy()
    for _ in range(3):
        E = H.copy()
        E[1:] |= H[:-1]
        E[:-1] |= H[1:]
        E[:, 1:] |= H[:, :-1]
        E[:, :-1] |= H[:, 1:]
        H = E
    M = P.hoja()
    M[i0:i0 + W, j0:j0 + largo] = H
    P.tono(M, -1.6)

    def llena(Mk, hondo, m, tt):
        xs, ys = np.nonzero(Mk)
        for z in range(1, hondo + 1):
            L.m[xs + i0, ys + j0, zs - z] = NUM[m]
            L.t[xs + i0, ys + j0, zs - z] = tt[xs, ys] if not np.isscalar(tt) else tt
    llena(Fm, 2, "cenizaN", T)
    llena(raq, 3, "oroViejo", 0.0)
    P = L.piel("frente")
    M, N = P.hoja(), P.hoja()
    M[i0:i0 + W, j0:j0 + largo] = (borde & (X < 0) & (f > 0.26)) | (Fm & (f > 0.9))
    N[i0:i0 + W, j0:j0 + largo] = Fm & (f > 0.955)
    P.luz(G, M, "fuego", surco=None), P.luz(G, N, "llama", surco=None)
    R_ = P.hoja()             # remaches de la caña
    R_[i0:i0 + W, j0:j0 + largo] = raq & (np.arange(largo)[None, :] % 9 == 4)
    P.tono(R_, 2.5)


def colada():
    """Caída de magma de 9 × 40 × 4 studs (cubitos de 1/4): espalda en z = 0, escurre en escalones y acaba en un charco. Casi todo luz."""
    L = Lz(36, 160, 16, 66, mx=2, my=2, k=2.0)
    tramos = [(130, 160, 5, 8, 3), (92, 130, -4, 14, 4), (50, 92, 4, 10, 5), (3, 50, -2, 16, 6)]
    for i, (y0, y1, xc, w, g) in enumerate(tramos):
        x0, x1 = xc - w // 2, xc + w // 2
        L.cj(x0, y0, 8 - g, x1, y1, 8, "fuego")
        L.cj(x0 + 2 + (i % 2) * 2, y0 + 10, 8 - g - 1, x0 + 2 + (i % 2) * 2 + max(3, w // 3), y1 - (10 if i else 0), 8, "llama")
        if i:   # repisa de donde cae: labio de roca y encima el magma más claro, que se ensancha
            L.cj(x0 - 5, y1 - 5, 8 - g - 4, x1 + 4, y1, 8, "basalto", -0.5)
            L.cj(x0 - 3, y1, 8 - g - 3, x1 + 2, y1 + 3, 8, "llama")
    L.cj(-18, 0, -8, 18, 3, 8, "fuego"), L.cj(-11, 0, -5, 9, 4, 8, "llama")
    L.quita(-18, 0, -8, -11, 5, -4), L.quita(12, 0, -8, 18, 5, -3)
    L.cj(-18, 0, 1, -12, 5, 8, "basalto", 0), L.cj(12, 0, -1, 18, 4, 8, "basaltoM", 0), L.cj(3, 0, -8, 11, 2, -6, "magma", -1.5)
    filos(L, ("frente", "der", "izq", "arriba"))
    calor(L)
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso(), (0, 0, -16)))


# ═════════════════════════ LOS BULTOS ═════════════════════════
PRISMAS_COL = [  # (x0, z0, x1, z1, alto de la alta, alto de la baja)
    (-14, -14, 14, 14, 124, 80), (-16, 14, 12, 40, 112, 88), (-12, -40, 18, -14, 104, 66), (14, -18, 40, 12, 116, 74), (-40, -12, -14, 16, 98, 84),
    (12, 12, 36, 36, 92, 64), (-36, 16, -16, 36, 120, 88), (18, -36, 36, -18, 110, 78), (-36, -36, -12, -12, 86, 62)]


def columna(rota=False):
    """Columna de basalto en nueve prismas (cubitos de 1/8), de 10 a 11 de ancho desde el piso, con su aro ancho de oro viejo con espirales.
    Alta (11 × 20 × 11): va en la orilla, con brasero. Baja/rota (11 × 11 × 11): el escondite de en medio; quebrada arriba, con ceniza."""
    L = Lz(88, 88 if rota else 160, 88, 71 + rota, mx=2, my=2, k=1.0)
    r = L.r
    G = L.gemelo()
    cajas = []
    for x0, z0, x1, z1, h, hr in PRISMAS_COL:
        cajas.append(prisma(L, x0, z0, x1, z1, hr if rota else h, seg=(18, 40)))
    for n, (x0, y0, z0, x1, h, z1) in enumerate(cajas[1:]):      # tapas rotas en dos escalones
        if r.random() < (0.5 if rota else 0.0) and not (rota and n in (0, 5)):
            d = int(r.choice([5, 8, 12]))
            if abs(x0 + x1) > abs(z0 + z1):
                L.quita(x0 if x0 + x1 > 0 else (x0 + x1) // 2, h - d, z0, (x0 + x1) // 2 if x0 + x1 > 0 else x1, h + 1, z1)
            else:
                L.quita(x0, h - d, z0 if z0 + z1 > 0 else (z0 + z1) // 2, x1, h + 1, (z0 + z1) // 2 if z0 + z1 > 0 else z1)
    # zócalo: trozos caídos y ceniza al pie (hasta 11 de ancho)
    for x0, z0, x1, z1, h in ((-44, -30, -38, -8, 9), (20, -44, 34, -38, 7), (38, 14, 44, 34, 12), (-30, 38, -6, 44, 8))[:2 if rota else 0]:
        L.cj(x0, 0, z0, x1, h, z1, "basalto", float(r.choice([-0.5, 0.5])))
    for x0, z0, x1, z1, h in ((-44, -44, -22, -30, 5), (30, 28, 44, 44, 6), (-44, 30, -30, 44, 4), (34, -44, 44, -20, 4))[:4 if rota else 2]:
        L.cj(x0, 0, z0, x1, h, z1, "cenizaN", 0.5), L.cj(x0 + 3, h, z0 + 3, x1 - 3, h + 2, z1 - 3, "cenizaN", 1.2)
    # ── aro de oro viejo ──
    y0, y1 = (30, 56) if rota else (44, 68)
    for d, a, b, t in ((42, y0, y1, 0.0), (44, y0, y0 + 4, 1.0), (44, y1 - 4, y1, 1.0)):
        L.cj(-d, a, -(d - 8), d, b, d - 8, "oroViejo", t), L.cj(-(d - 8), a, -d, d - 8, b, d, "oroViejo", t)
        if rota or d == 42:
            L.cj(-(d - 4), a, -(d - 4), d - 4, b, d - 4, "oroViejo", t - 0.5)
    for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1)):     # garras del aro: lengüetas en terrazas hacia abajo y hacia arriba
        for (w, a, b) in ((10, y0 - 6, y0), (6, y0 - 10, y0 - 6), (10, y1, y1 + 5))[:3 if rota else 0]:
            if sx:
                x0, x1 = sorted((sx * 38, sx * 43))
                L.cj(x0, a, -w, x1, b, w, "oroViejo", 0.5)
            else:
                z0, z1 = sorted((sz * 38, sz * 43))
                L.cj(-w, a, z0, w, b, z1, "oroViejo", 0.5)
    if rota:
        L.cj(-12, 80, -12, 10, 83, 12, "cenizaN", 1.0), L.cj(-8, 83, -6, 6, 85, 8, "cenizaN", 1.6)
        L.cj(16, 74, -16, 38, 76, 10, "cenizaN", 0.6), L.cj(-34, 62, -34, -14, 64, -14, "cenizaN", 0.8)
    else:
        L.cj(-16, 118, -16, 16, 124, 16, "oroViejo", -0.5)      # collar y brasero en terrazas
        L.cj(-11, 124, -11, 11, 128, 11, "oroViejo", -1), L.cj(-17, 128, -17, 17, 134, 17, "oroViejo", 0), L.cj(-23, 134, -23, 23, 143, 23, "oroViejo", 0.5)
        L.cj(-25, 139, -25, 25, 143, 25, "oroViejo", 1.2)
        for sx in (-1, 1):
            for sz in (-1, 1):
                x0, x1 = sorted((sx * 25, sx * 17))
                z0, z1 = sorted((sz * 25, sz * 17))
                L.cj(x0, 143, z0, x1, 148, z1, "oroViejo", 1.0)
        L.cj(-20, 140, -20, 20, 144, 20, "magma", -1)
        L.cj(-14, 144, -12, 12, 146, 14, "magma", 1), L.cj(-10, 144, -10, 8, 150, 8, "fuego"), L.cj(4, 144, 6, 14, 147, 16, "fuego"), L.cj(-16, 144, -16, -8, 146, -6, "fuego")
        L.cj(-6, 150, -6, 6, 155, 4, "fuego"), L.cj(-5, 146, -4, 3, 157, 2, "llama"), L.cj(-2, 157, -2, 2, 160, 2, "llama")
    # ── pintura ──
    for lado in CUATRO:
        P = L.piel(lado)
        oro = P.mats("oroViejo")
        P.tono(P.rect(-36, y0 + 4, 36, y1 - 4) & oro, -0.6)
        for i, a in enumerate((-24, 0, 24)):
            S = s_espiral(13, 2, i + (0 if lado in ("frente", "atras") else 2))
            D_ = P.pon(S, a, (y0 + y1) / 2)
            P.tono(D_ & oro, -3.2)
            E = np.zeros_like(D_)
            E[:, :-1] = D_[:, 1:]
            P.tono(E & ~D_ & oro, 1.4)
        rem(P, -40, 41, y0 + 1, 4, 2.5), rem(P, -40, 41, y1 - 3, 4, 2.5)
        if not rota:
            rem(P, -22, 23, 140, 4, 2.5)
            P.tono(P.rect(-17, 129, 17, 133) & oro & (np.arange(P.n[0])[:, None] % 6 < 3), -1.6)
    if rota:
        veta(L.piel("frente"), G, [(-28, 4), (-28, 14), (-22, 14), (-22, 24)])
        veta(L.piel("frente"), G, [(24, 62), (24, 74)], nucleo=False)
        veta(L.piel("atras"), G, [(22, 62), (22, 72), (16, 72), (16, 84)])
        veta(L.piel("der"), G, [(-24, 2), (-24, 12), (-18, 12), (-18, 22)])
        veta(L.piel("izq"), G, [(4, 62), (4, 72), (-2, 72), (-2, 80)])
    else:
        veta(L.piel("frente"), G, [(20, 76), (20, 90), (26, 90), (26, 104)])
        veta(L.piel("izq"), G, [(-6, 6), (-6, 22), (0, 22), (0, 32)])
    filos(L, TODO5)
    filos(L, CUATRO, 1.0, 1.4, 1.5, mats=("oroViejo",))
    nevar(L, 12, lleno=1.0)
    nevar(L, None, lleno=0.95 if rota else 0.35, sem=5, tono=0.4 if rota else -0.6)
    estratos(L, 2)
    calor(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def huevo_lz(w, h, sem, paso=(6, 8, 6), k=1.0, ceniza=0, hoyo=True):
    """Huevo de roca con grietas encendidas. w × h en cubitos; `ceniza` = alto del montón de ceniza en que se hunde."""
    W = w + (10 if ceniza else 0)
    L = Lz(W, h, W, sem, mx=2, my=2, k=k)
    G = L.gemelo()
    yc = ceniza * 0.3 + (h - ceniza * 0.3) * 0.42
    x, y, z = ejes(L, paso, (0, yc, 0))
    ry = np.where(y < 0, yc - ceniza * 0.3, h - yc)
    L.forma((x / (w / 2)) ** 2 + (y / ry) ** 2 + (z / (w / 2)) ** 2 <= 1.0, "cascara")
    L.m[:, :L.cy, :] = 0
    if hoyo:   # un boquete: se le ve la luz de adentro
        a, b = int(w * 0.1), int(yc + h * 0.06)
        L.quita(a, b, -w, a + int(w * 0.22), b + int(h * 0.2), -int(w * 0.36))
        L.cj(a - 2, b - 2, -int(w * 0.36), a + int(w * 0.22) + 2, b + int(h * 0.2) + 2, -int(w * 0.36) + 2, "fuego")
        L.cj(a + 1, b + 2, -int(w * 0.36), a + int(w * 0.22) - 2, b + int(h * 0.2) - 3, -int(w * 0.36) + 2, "llama")
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        ca = P.mats("cascara")
        A, B = plano(P, 6, (0, yc))       # manchas de la cáscara: placas pintadas
        P.tono(ca & ((np.floor(A / 6) + np.floor(B / 6)) % 2 == 0) & (ruido3((*P.n, 1), 8, sem + i)[..., 0] > 0.45), -0.9)
        P.tono(ca & (np.abs(B - h * 0.12) < 2.5), -1.8), P.tono(ca & (np.abs(B + h * 0.18) < 1.5), -1.4)
        s = 1 if i % 2 == 0 else -1
        u = int(-s * w * 0.18)
        pts = [(u, h - 8), (u, int(yc + h * 0.22)), (u + s * 6, int(yc + h * 0.22)), (u + s * 6, int(yc)), (u + s * 1, int(yc)), (u + s * 1, int(yc - h * 0.2))]
        if lado != "frente" or not hoyo:
            veta(P, G, pts, 2 if w < 40 else 3, nucleo=w >= 40)
        else:
            veta(P, G, [(-int(w * 0.3), int(yc - h * 0.12)), (-int(w * 0.3), int(yc + h * 0.1)), (-int(w * 0.14), int(yc + h * 0.1)), (-int(w * 0.14), int(yc + h * 0.3))], 2, nucleo=False)
    filos(L, TODO5, 1.2, 1.0, 1.5, mats=("cascara",))
    calor(L, G, sobre=("cascara",), pasos=((1.5, 1), (0.0, 2)))
    if ceniza:
        c = W // 2
        L.cj(-c, 0, -c, c, ceniza // 2, c, "cenizaN", 0), L.cj(-c + 5, 0, -c + 4, c - 4, ceniza - 2, c - 6, "cenizaN", 0.6), L.cj(-c + 10, 0, -c + 10, c - 12, ceniza, c - 9, "cenizaN", 1.0)
        L.quita(-c, 0, -c, -c + 6, ceniza, -c + 8), L.quita(c - 8, 0, -c, c, ceniza, -c + 5), L.quita(c - 5, 0, c - 9, c, ceniza, c), L.quita(-c, 0, c - 5, -c + 9, ceniza, c)
        L.cj(-c + 2, 0, c - 14, -c + 9, ceniza // 2 + 3, c - 6, "basalto", 0), L.cj(c - 12, 0, -c + 6, c - 5, ceniza // 2 + 2, -c + 12, "basaltoM", 0)
        estratos(L, 2)
        filos(L, TODO5, 0.6, 0.8, 0.8, mats=("cenizaN",))
    return L, G


def huevo_fosil():
    L, G = huevo_lz(46, 72, 81, (8, 8, 8), 1.0, ceniza=12)
    return pieza(P_(L.sin_piso()), P_(G))


def escudo(sem=1, d=36):
    """Escudo redondo de oro viejo con espiral, parado (cara a −Z)."""
    L = Lz(d, d, 6, sem, mx=2, my=2, k=1.0)
    x, y, z = ejes(L, (4, 4, 1), (0, d / 2, 0))
    rr = np.hypot(x, y)
    L.forma((rr <= d / 2) & (np.abs(z) < 2), "oroViejo")
    L.forma((rr <= d / 2 - 5) & (z < 0) & (z > -3), "oroViejo", -0.5)
    L.forma((rr <= 5) & (z < 0) & (z > -5), "oroViejo", 1.5)
    P = L.piel("frente")
    a, b = plano(P, 1, (0, d / 2))
    r1 = np.hypot(a, b)
    P.tono((r1 > d / 2 - 9) & (r1 <= d / 2 - 7), -2.6)
    P.tono(P.pon(s_espiral(17, 2), 0, d / 2) & (r1 > 5), -2.8)
    filos(L, ("frente", "atras"), 1.2, 1.2, 1.4, mats=("oroViejo",))
    return L


def casco(sem=1):
    """Casco de oro viejo con cresta en terrazas (como el del Fénix)."""
    L = Lz(22, 26, 22, sem, mx=2, my=2, k=1.0)
    L.cj(-9, 0, -9, 9, 12, 9, "oroViejo", 0), L.cj(-10, 3, -10, 10, 6, 10, "oroViejo", 1), L.cj(-7, 12, -7, 7, 15, 7, "oroViejo", 0.5)
    L.cj(-2, 12, -11, 2, 18, 9, "oroViejo", 1), L.cj(-2, 18, -8, 2, 22, 5, "oroViejo", 1.2), L.cj(-2, 22, -4, 2, 25, 2, "oroViejo", 1.5)
    P = L.piel("frente")
    P.tono(P.rect(-7, 6, -2, 10) | P.rect(2, 6, 7, 10), -5)
    filos(L, TODO5, 1.2, 1.2, 1.4, mats=("oroViejo",))
    return L


def nido_grande():
    """El nido, 46 × 17 × 20 studs: trono de cañones quemados en media luna (alto atrás y a los lados, bajo al frente),
    dos huevos al centro, oro en la ceniza y plumas vivas en los dos cuernos. Base en cubitos de 1/4; lo fino en 1/8."""
    L = Lz(184, 68, 80, 91, mx=2, my=2, k=2.0)
    r = L.r
    for x0, z0, x1, z1, h in ((-92, 20, -74, 40, 34), (-76, 26, -60, 40, 44), (-92, 2, -80, 20, 22), (72, 22, 92, 40, 30), (58, 28, 74, 40, 40), (82, 4, 92, 22, 18),
                              (-92, -22, -84, -6, 10), (84, -24, 92, -8, 8)):
        prisma(L, x0, z0, x1, z1, h, seg=(10, 22))
    # lecho de ceniza en terrazas
    L.cj(-78, 0, -34, 78, 5, 36, "cenizaN", -0.5), L.cj(-62, 0, -40, 58, 3, -30, "cenizaN", -1.0)
    L.cj(-64, 5, -24, 64, 9, 36, "cenizaN", 0.0), L.cj(-50, 9, -14, 52, 13, 36, "cenizaN", 0.5), L.cj(-34, 13, -4, 38, 16, 36, "cenizaN", 1.0)
    # cañones trenzados como cabaña: los de X y los de Z se cruzan a distinta altura y sus puntas sobresalen
    logs = [
        (-86, 0, -30, -76, 10, 40, 0), (76, 0, -26, 86, 10, 40, 0),                      # Z, 1er piso
        (-92, 8, -38, -48, 18, -28, 1), (52, 8, -36, 92, 18, -26, 1),                     # X, cuernos de enfrente
        (-92, 8, 26, 92, 18, 36, 0),                                                      # X, atrás
        (-82, 16, -22, -72, 26, 40, 1), (72, 16, -16, 82, 26, 40, 0),                     # Z, 2º piso
        (-50, 20, 28, 50, 29, 36, 0),                                                     # X, atrás al centro (bajo: deja ver los huevos)
        (-92, 24, 22, -44, 34, 32, 1), (44, 24, 24, 92, 34, 34, 1),                       # X, torres de las esquinas
        (-92, 24, -8, -66, 33, 2, 1), (66, 24, -4, 92, 32, 6, 1),                         # X, costados (puntas hacia afuera)
        (-80, 32, 0, -70, 42, 40, 0), (70, 31, 6, 80, 41, 40, 0),                         # Z, 3er piso
        (-62, 32, 12, -52, 42, 40, 0), (54, 31, 14, 64, 41, 40, 0),
        (-92, 40, 20, -48, 50, 30, 1), (46, 39, 24, 90, 49, 34, 1),                       # X, 4º
        (-76, 48, 10, -66, 58, 40, 1), (64, 47, 14, 74, 57, 40, 1),                       # Z, remates
        (-90, 0, 31, -82, 68, 39, 1), (-60, 40, 31, -53, 64, 38, 1), (82, 0, 31, 90, 62, 39, 1), (52, 40, 31, 59, 68, 38, 1),   # cañones parados
    ]
    for x0, y0, z0, x1, y1, z1, br in logs:
        tronco(L, x0, y0, z0, x1, y1, z1, brasa=0.4 * br)
    # el respaldo detrás de los huevos (fondo oscuro para que la luz resalte)
    L.cj(-46, 16, 34, 44, 40, 40, "canon", -2.2)
    # monedas y brasas en la ceniza
    for x, h in ((-38, 38), (-20, 46), (-2, 34), (16, 42), (32, 36)):
        tronco(L, x, 16, 33, x + 9, h, 40, tono=float(r.choice([-1.6, -1.0, -0.4])))
    pass
    for x, y, z in ((-40, 9, -16),):
        L.cj(x, y - 1, z, x + 3, y, z + 2, "fuego")
    filos(L, TODO5)
    filos(L, TODO5, 0.5, 0.8, 0.9, mats=("cenizaN",))
    filos(L, CUATRO, 0.6, 0.9, 0.6, mats=("canon",))
    nevar(L, None, lleno=0.45, sem=4)
    P = L.piel("arriba")
    mon = P.hoja()
    for x, z in ((-30, -30), (-24, -33), (10, -34), (18, -28), (34, -22), (-44, -20), (2, -22), (-8, -30), (26, -34), (40, -30), (-18, -20), (-36, -36), (14, -18)):
        P.rect(x, z, x + 2, z + 2, mon)
    P.mat(mon & P.mats("cenizaN"), "oroViejo", 1.5)
    estratos(L, 2)
    calor(L, None, sobre=("cenizaN", "canon") + ROCA, pasos=((1.5, 1), (0.0, 2)))
    L.esconder("atras", np.ones(L.m.shape, bool))
    partes = [P_(L.sin_piso())]
    # ── huevos ──
    for (w, h, sem, en, giro) in ((54, 76, 92, (-30, 24, -4), (0, 20, -6)), (42, 58, 93, (52, 22, -24), (8, -30, 20))):
        E, EG = huevo_lz(w, h, sem, (6, 8, 6), 1.0)
        partes += [P_(E, en, giro, en), P_(EG, en, giro, en)]
    # ── oro de los que no volvieron ──
    for sem, d, en, giro in ((94, 36, (-98, 10, -58), (-24, -18, 8)), (95, 28, (96, 6, -62), (-30, 24, -10))):
        partes.append(P_(escudo(sem, d), en, giro, en))
    partes.append(P_(casco(97), (10, 10, -64), (0, 24, 10), (10, 10, -64)))
    # ── plumas vivas: dos abanicos en los cuernos de atrás (silueta) y un par asomando entre los cañones ──
    for i, (largo, ancho, en, giro) in enumerate((
            (64, 28, (-112, 40, 14), (-10, 10, 10)), (56, 24, (-136, 30, 2), (-8, 16, 24)),
            (62, 28, (116, 38, 14), (-10, -12, -12)), (52, 22, (138, 28, 4), (-8, -18, -24)))):
        Pl = pluma3d(largo, ancho, True, 100 + i, 1.5, q=3, luz=False, niveles=(1, 1, 2), ojo=0, muescas=((0.5, 1),))
        partes.append(P_(Pl, en, giro, en))
    return partes


def pluma_petrea():
    """Pluma gigante petrificada de 8 × 30 × 6 studs clavada en el piso, inclinada 14°: gris ceniza, filo y punta encendidos."""
    Pl = pluma3d(158, 24, False, 121, 1.5, q=3, niveles=(1, 2, 2), muescas=((0.42, 1),))
    partes = [P_(Pl, (-28, -2, 0), (0, 0, -14), (-28, -2, 0))]
    L = Lz(42, 10, 32, 122, mx=1, my=1, k=1.5)
    G = L.gemelo()
    L.cj(-21, 0, -16, 21, 2, 16, "cenizaN", -0.5), L.cj(-16, 2, -12, 14, 4, 13, "cenizaN", 0.5), L.cj(-10, 4, -7, 6, 6, 8, "cenizaN", 1)
    L.quita(-21, 0, -16, -15, 3, -10), L.quita(14, 0, -16, 21, 3, -11), L.quita(15, 0, 10, 21, 3, 16), L.quita(-21, 0, 11, -16, 3, 16)
    prisma(L, -19, -8, -12, 2, 9, seg=(20, 21)), prisma(L, -4, 6, 6, 14, 7, seg=(20, 21)), prisma(L, 4, -13, 12, -6, 5, seg=(20, 21))
    P = L.piel("arriba")
    veta(P, G, [(-8, -3), (-8, 4), (-2, 4)], 2, nucleo=False), veta(P, G, [(0, -6), (6, -6), (6, 0)], 2, nucleo=False)
    filos(L, TODO5), filos(L, TODO5, 0.5, 0.8, 0.8, mats=("cenizaN",))
    estratos(L, 2)
    calor(L, G, sobre=("cenizaN",) + ROCA, pasos=((1.5, 1), (0, 2)))
    en = (2, 0, 0)
    return partes + [P_(L.sin_piso(), en), P_(G, en)]


def monton_ceniza():
    """Duna de ceniza de 17 × 5 × 12 studs en capas, con huesos quemados, cañones y brasas."""
    L = Lz(90, 26, 64, 131, mx=1, my=1, k=1.5)
    for x0, z0, x1, z1, y0, y1 in ((-45, -32, 45, 32, 0, 4), (-40, -27, 36, 26, 4, 8), (-30, -20, 26, 22, 8, 12), (-20, -12, 14, 18, 12, 16), (-12, -4, 6, 12, 16, 19), (-8, 0, 0, 8, 19, 21)):
        L.cj(x0, y0, z0, x1, y1, z1, "cenizaN", 0)
    for q in ((-45, 0, -32, -36, 5, -24), (36, 0, -32, 45, 5, -20), (38, 0, 22, 45, 5, 32), (-45, 0, 24, -38, 5, 32), (-45, 0, -24, -42, 5, -10), (-40, 4, -27, -32, 9, -20), (28, 4, 16, 36, 9, 26),
              (20, 8, -20, 26, 13, -12), (-30, 8, 14, -24, 13, 22), (8, 12, -12, 14, 17, -4)):
        L.quita(*q)
    for i, z in enumerate((-18, -10, -2)):     # costillas quemadas
        h = 20 - 3 * i
        L.cj(26, 4, z, 29, h, z + 3, "hueso", -2.5 + i * 0.5), L.cj(20, h - 3, z, 29, h, z + 3, "hueso", -2), L.cj(18, h - 6, z, 21, h - 1, z + 3, "hueso", -1.5)
    craneo(L, -30, 8, -22)
    tronco(L, -40, 3, 8, -6, 8, 13, brasa=1.0), tronco(L, 6, 15, 6, 11, 26, 11, brasa=0.0)
    for x, y, z in ((-14, 12, -14), (4, 16, -2), (22, 8, 14), (-34, 4, -4), (38, 4, -8)):
        L.cj(x, y - 1, z, x + 3, y, z + 3, "fuego")
    L.cj(-13, 11, -13, -12, 12, -12, "llama")
    estratos(L, 2)
    filos(L, TODO5, 0.6, 0.9, 0.9, mats=("cenizaN",))
    P = L.piel("arriba")
    P.tono(P.mats("cenizaN") & (ruido3((*P.n, 1), 5, 7)[..., 0] > 0.6), -1.0)
    calor(L, None, sobre=("cenizaN", "hueso"), pasos=((1.5, 1), (0, 2)))
    return pieza(P_(L.sin_piso()))


# ═════════════════════════ EL PISO ═════════════════════════
def partir(r, x0, z0, x1, z1, mn=22, mx=44, out=None):
    """Parte un rectángulo en lajas irregulares (cortes rectos)."""
    out = [] if out is None else out
    w, d = x1 - x0, z1 - z0
    if max(w, d) <= mx and (max(w, d) < 2 * mn or r.random() < 0.35):
        out.append((x0, z0, x1, z1))
        return out
    if w >= d:
        c = x0 + int(round(w * r.uniform(0.36, 0.64) / 2)) * 2
        partir(r, x0, z0, c, z1, mn, mx, out), partir(r, c, z0, x1, z1, mn, mx, out)
    else:
        c = z0 + int(round(d * r.uniform(0.36, 0.64) / 2)) * 2
        partir(r, x0, z0, x1, c, mn, mx, out), partir(r, x0, c, x1, z1, mn, mx, out)
    return out


def empedrar(L, lajas, zona=None, junta=-1.5):
    """Pinta lajas de basalto vistas desde arriba: cada una con su tono, esquinas cortadas y la junta rojo muy oscuro."""
    P = L.piel("arriba")
    r = L.r
    for (x0, z0, x1, z1) in lajas:
        M = P.rect(x0, z0, x1, z1)
        J = P.rect(x0, z0, x1, z0 + 1) | P.rect(x0, z0, x0 + 1, z1) | P.rect(x0, z1 - 1, x1, z1) | P.rect(x1 - 1, z0, x1, z1)
        for cx, cz, sx, sz in ((x0, z0, 1, 1), (x1 - 1, z0, -1, 1), (x0, z1 - 1, 1, -1), (x1 - 1, z1 - 1, -1, -1)):
            n = int(r.integers(2, 5))
            for i in range(n):
                P.rect(min(cx + sx, cx + sx * (n - i)), cz + sz * (i + 1), max(cx + sx, cx + sx * (n - i)) + 1, cz + sz * (i + 1) + 1, J)
        if zona is not None:
            M &= zona
            J &= zona
        P.mat(M & ~J, "basaltoM" if r.random() < 0.07 else "basalto", float(r.choice([-1.6, -1.2, -0.8, -0.4, 0, 0.3])))
        P.mat(J & M, "magma", junta)
        B = M & ~J
        E = np.zeros_like(B)
        E[:, 1:] = B[:, :-1]
        P.tono(B & ~E, 1.0)
        E = np.zeros_like(B)
        E[:, :-1] = B[:, 1:]
        P.tono(B & ~E, -0.9)
        E = np.zeros_like(B)
        E[1:] = B[:-1]
        P.tono(B & ~E, 0.6)
        if r.random() < 0.5:
            grieta(P, r, int(r.integers(x0 + 4, x1 - 3)), int(r.integers(z0 + 4, z1 - 3)), int(r.integers(6, 14)), r.uniform(-1, 1), r.uniform(-1, 1), -2.0, 0)
    T = ruido3((*P.n, 1), 12, 5)[..., 0]
    P.tono(P.mats(*ROCA) & (T > 0.64), -0.7)
    P.tono(P.mats(*ROCA) & (T < 0.3) & (ruido3((*P.n, 1), 2.2, 6)[..., 0] > 0.6), 0.6)     # polvo de ceniza


def losa(viva=False):
    """Losa de 14 × 0.5 × 14 studs: lajas de basalto; cara de arriba a 0.25. Sin luz (las juntas, rojo muy oscuro); la «viva» las trae encendidas."""
    L = Lz(112, 4, 112, 141 + viva, mx=1, my=1, k=1.0)
    G = L.gemelo(0.1)
    L.cj(-56, 0, -56, 56, 4, 56, "basalto")
    lajas = partir(np.random.default_rng(7 if not viva else 8), -56, -56, 56, 56)
    empedrar(L, lajas)
    for lado in CUATRO:
        P = L.piel(lado)
        P.tono(P.ok, -1.0)
    if viva:
        P = L.piel("arriba")
        r = np.random.default_rng(3)
        M, N = P.hoja(), P.hoja()
        for i in r.permutation(len(lajas))[:5]:
            x0, z0, x1, z1 = lajas[i]
            P.rect(x1 - 1, z0 + 3, x1 + 1, z1 - 3, M), P.rect(x0 + 3, z1 - 1, x1 - 3, z1 + 1, M)
            P.rect(x1 - 2, z1 - 2, x1 + 2, z1 + 2, N)
        P.luz(G, M, "fuego", surco=None), P.luz(G, N, "llama", surco=None)
        calor(L, G, pasos=((1.5, 1), (0.0, 2), (-1.0, 3)))
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


def sello():
    """Medallón de 28 × 0.5 × 28 studs: un fénix de alas abiertas visto desde arriba (cabeza hacia +Z) en mosaico de oro viejo,
    carmesí y basalto, dentro de un aro de grecas. Teselas de medio stud. Luz sólo en el corazón y los ojos."""
    L = Lz(224, 4, 224, 151, mx=1, my=1, k=1.0)
    G = L.gemelo(0.1)
    L.cj(-112, 0, -112, 112, 4, 112, "basalto")
    lajas = partir(np.random.default_rng(11), -112, -112, 112, 112)
    n = 56
    u = np.arange(n)[:, None] + 0.5 - n / 2 + np.zeros((1, n))
    v = np.arange(n)[None, :] + 0.5 - n / 2 + np.zeros((n, 1))
    a = np.abs(u)
    fa = np.floor(a).astype(int)
    rr = np.hypot(u, v)
    ang = np.arctan2(v, u)
    C = np.zeros((n, n), int)                 # 0 fondo, 1 oro, 2 oro claro, 3 carmesí, 4 carmesí oscuro, 5 negro, 6 luz, 7 oro oscuro, 8 fuera
    C[rr >= 28] = 8
    aro = (rr >= 24.2) & (rr < 28)
    C[aro] = 1
    k = np.floor((ang + np.pi) / (2 * np.pi / 28)).astype(int)
    C[aro & (k % 2 == 0) & (rr >= 25.2) & (rr < 27)] = 5
    C[aro & (k % 2 == 1) & (rr >= 26.2) & (rr < 27.2)] = 7
    C[(rr >= 22.8) & (rr < 24.2)] = 4
    C[(rr >= 22.8) & (rr < 24.2) & (k % 7 == 3)] = 2
    Cr = C.copy()
    a, v = a / 1.14, v / 1.14
    fa = np.floor(a).astype(int)
    # cola: tres plumas con su ojo en rombo
    for t in np.arange(0, 10.5, 0.5):
        C[(np.abs(a - (2.5 + t * 0.95)) < 1.2) & (np.abs(v - (-7 - t * 0.95)) < 1.2)] = 3
    C[(np.abs(a - 12) + np.abs(v + 16.5) <= 3.2)] = 1
    C[(np.abs(a - 12) + np.abs(v + 16.5) <= 1.2)] = 3
    C[(a < 1.5) & (v < -5) & (v > -17)] = 3
    C[(a < 0.5) & (v < -5) & (v > -15)] = 7
    C[(a + np.abs(v + 18.5) <= 3.6)] = 1
    C[(a + np.abs(v + 18.5) <= 1.6)] = 3
    # alas
    top = np.select([a < 9, a < 15, a < 19, a < 21.5], [10, 12, 10, 7], -99)
    bot = np.select([a < 6, a < 9, a < 12, a < 15, a < 18, a < 20, a < 21.5], [-2, -5, -8, -7, -4, -1, 2], 99)
    ala = (a >= 3) & (v < top) & (v >= bot)
    C[ala] = 3
    C[ala & (fa % 3 == 0) & (v < top - 6)] = 5              # separación de plumas
    C[ala & (v < bot + 2) & (fa % 3 != 0)] = 2              # puntas de oro
    C[ala & (v >= top - 6) & (v < top - 3)] = 7             # cobijas
    C[ala & (v >= top - 6) & (v < top - 3) & ((fa + np.floor(v).astype(int)) % 2 == 0)] = 1
    C[ala & (v >= top - 3)] = 2                             # el brazo del ala
    C[ala & (v >= top - 1)] = 1
    # cuerpo y cabeza
    C[((a < 3.5) & (v >= -4) & (v < 7)) | ((a < 2.5) & (v >= -6) & (v < 9))] = 1
    C[(a < 3.5) & (v >= -4) & (v < 7) & (a >= 2.5)] = 7
    C[(a < 1.5) & (v >= -3) & (v < 6)] = 3
    C[(a + np.abs(v - 1.5) <= 1.6)] = 6
    C[(a < 1.5) & (v >= 9) & (v < 11)] = 1
    C[(a < 2.5) & (v >= 11) & (v < 14)] = 1
    C[(a >= 2.5) & (a < 4.5) & (v >= 9) & (v < 12)] = 3
    C[(a >= 4.5) & (a < 5.5) & (v >= 8) & (v < 10)] = 3
    C[(a < 1.5) & (v >= 14) & (v < 16)] = 2
    C[(a < 0.5) & (v >= 16) & (v < 18)] = 2
    C[(a >= 1) & (a < 2) & (v >= 12) & (v < 13)] = 6
    C = np.where(rr >= 22.8, Cr, C)
    K = np.kron(C, np.ones((4, 4), int))
    P = L.piel("arriba")
    i0, j0 = L.cx - 112, L.cz - 112
    full = np.full(P.n, 8)
    full[i0:i0 + 224, j0:j0 + 224] = K
    empedrar(L, lajas, zona=full == 8)
    r = L.r
    var = np.zeros(P.n, np.float32)
    var[i0:i0 + 224, j0:j0 + 224] = np.kron(r.choice([-0.5, 0, 0, 0.4], (n, n)), np.ones((4, 4)))
    for c, (m, t) in {0: ("basalto", -1.2), 1: ("oroViejo", 0.0), 2: ("oroViejo", 2.0), 3: ("pluma", 0.6), 4: ("pluma", -1.4), 5: ("basalto", -2.4), 6: ("pluma", 3), 7: ("oroViejo", -2.0)}.items():
        P.mat(full == c, m, var + t)
    lech = np.zeros(P.n, bool)
    lech[i0:i0 + 224, j0:j0 + 224] = (np.arange(224)[:, None] % 4 == 3) | (np.arange(224)[None, :] % 4 == 3)
    P.tono(lech & (full < 8) & (full > 0), -1.6), P.tono(lech & (full == 0), -0.7)
    fig = (full != 0) & (full != 8)
    orilla = np.zeros(P.n, bool)        # sombra fina alrededor del ave y del aro sobre el fondo
    orilla[1:] |= fig[:-1]
    orilla[:-1] |= fig[1:]
    orilla[:, 1:] |= fig[:, :-1]
    orilla[:, :-1] |= fig[:, 1:]
    P.tono(orilla & (full == 0), -1.2)
    P.luz(G, (full == 6) & ~lech, "fuego", surco=None)
    N = np.zeros(P.n, bool)
    N[i0:i0 + 224, j0:j0 + 224] = np.kron((a + np.abs(v - 1.5) <= 0.6), np.ones((4, 4), bool))
    P.luz(G, N & ~lech, "llama", surco=None)
    for lado in CUATRO:
        Q = L.piel(lado)
        Q.tono(Q.ok, -1.0)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


def grieta_piso():
    """Grieta con magma de 14 × 0.3 × 5 studs (cubitos de 0.15): costra quemada irregular, canal de fuego y vena de llama. Se camina encima."""
    L = Lz(93, 2, 33, 161, mx=1, my=1, k=1.2)
    for x0, z0, x1, z1 in ((-46, -5, -28, 6), (-32, -10, -10, 3), (-14, -6, 10, 10), (6, -1, 28, 16), (22, -12, 40, 6), (36, -16, 47, -4)):
        L.cj(x0, 0, z0, x1, 2, z1, "basalto", -1.0)
    for x0, z0, x1, z1 in ((-43, -1, -27, 2), (-30, -6, -12, -3), (-30, -3, -27, 2), (-15, -6, -12, 5), (-15, 2, 9, 5), (6, 2, 9, 12), (6, 9, 25, 12), (22, -7, 25, 12), (22, -8, 38, -5), (35, -13, 38, -5)):
        L.cj(x0, 1, z0, x1, 2, z1, "fuego")
    for x0, z0, x1, z1 in ((-11, 3, 5, 4),):
        L.cj(x0, 1, z0, x1, 2, z1, "llama")
    P = L.piel("arriba")
    P.tono(P.mats("basalto") & (ruido3((*P.n, 1), 4, 3)[..., 0] > 0.55), 1.0)
    calor(L, None, pasos=((2.0, 1), (0.5, 2), (-0.8, 3)))
    return pieza(P_(L.sin_piso()))


# ═════════════════════════ LA ENTRADA ═════════════════════════
def pluma_eterna():
    """La Pluma Eterna, 15 × 24 × 15 studs: anillo de prismas reventados hacia afuera (abierto a −Z), tierra quemada y ceniza,
    y en medio la pluma de fuego vivo de 21 studs, clavada e inclinada."""
    partes = []
    S = Lz(120, 12, 120, 171, mx=1, my=1, k=1.0)
    G = S.gemelo()
    x, y, z = ejes(S, (8, 1, 8))
    rr = np.hypot(x, z)
    S.forma((rr <= 58) & (y < 2) & (y > 0) & ~((np.abs(x) < 20) & (z < -44)), "tierraQ")
    S.forma((rr <= 42) & (y < 4) & (y > 0), "cenizaN", -0.5)
    S.forma((rr <= 28) & (y < 6) & (y > 0), "cenizaN", 0.3)
    x4, _, z4 = ejes(S, (4, 1, 4))
    S.forma((np.hypot(x4, z4) <= 14) & (y < 9) & (y > 0), "tierraQ", 1)
    S.forma((np.hypot(x4, z4) <= 8) & (y < 11) & (y > 0), "basalto", 0)
    S.cj(-12, 0, -60, 12, 2, -40, "cenizaN", -1), S.cj(-8, 2, -52, 8, 3, -40, "cenizaN", 0)
    P = S.piel("arriba")
    for pts in ([(4, 10), (4, 24), (12, 24), (12, 36)], [(-12, -2), (-26, -2), (-26, -14), (-38, -14)], [(8, -10), (8, -24), (20, -24)], [(-6, 12), (-6, 22), (-18, 22), (-18, 34)], [(14, 2), (30, 2), (30, 12)]):
        veta(P, G, pts, 2, nucleo=False)
    filos(S, TODO5, 0.6, 0.9, 0.8, mats=("cenizaN", "tierraQ", "basalto"))
    P.tono(P.mats("tierraQ") & (ruido3((*P.n, 1), 5, 2)[..., 0] > 0.55), -1.0)
    estratos(S, 2)
    calor(S, G, sobre=("cenizaN", "tierraQ", "basalto"), pasos=((2.0, 1), (0.5, 2), (-0.8, 3)))
    partes += [P_(S.sin_piso()), P_(G)]
    # anillo: nueve prismas reventados hacia afuera; más altos atrás
    r = np.random.default_rng(172)
    for i, q in enumerate((-144, -114, -84, -54, 180, 54, 84, 114, 144)):
        h = {180: 50, 144: 42, 114: 46, 84: 34, 54: 22}[abs(q)] + int(r.integers(-4, 5))
        w, d = int(r.choice([18, 20, 22])), int(r.choice([14, 16, 18]))
        T = Lz(w, h, d, 173 + i, mx=1, my=1, k=1.0)
        TG = T.gemelo()
        prisma(T, -w // 2, -d // 2, w // 2, d // 2, h, seg=(12, 26))
        c = int(r.choice([5, 8, 11]))
        T.quita(-w // 2, h - c, -d // 2, int(r.choice([-2, 0, 3])), h + 1, d // 2)
        if i % 2 == 0:
            T.quita(-w // 2, h - c - 6, -d // 2, w // 2, h + 1, -d // 2 + 5)
        if i % 3 == 0:
            veta(T.piel("frente"), TG, [(-2, 2), (-2, h // 2), (3, h // 2), (3, h - c - 4)], 2, nucleo=False)
        filos(T, TODO5)
        nevar(T, None, lleno=0.5, sem=i)
        calor(T, TG)
        a = math.radians(q)
        en = (38 * math.sin(a), -3, 38 * math.cos(a))
        giro = (float(r.integers(13, 25)), q, float(r.integers(-8, 9)))
        partes += [P_(T, en, giro, en), P_(TG, en, giro, en)]
    # la pluma
    Pl = pluma3d(166, 56, True, 185, 1.0, q=4, niveles=(2, 3, 5))
    en = (4, 6, 2)
    partes.append(P_(Pl, en, (5, 0, 7), en))
    # pavesas que suben
    F = Lz(40, 24, 8, 186, mx=1, my=1, k=1.0)
    F.cj(-12, 0, -2, -8, 4, 2, "llama"), F.cj(-4, 8, -1, -1, 11, 2, "fuego"), F.cj(-16, 13, -2, -13, 16, 1, "llama"), F.cj(-9, 20, -1, -7, 23, 1, "fuego"), F.cj(2, 2, 0, 5, 5, 3, "fuego")
    partes.append(P_(F, (-8, 168, 0)))
    return partes


TOPES = dict(CraterA=1300, CraterB=1300, Colada=260, ColumnaN=800, ColumnaNRota=950, NidoGrande=2600, PlumaPetrea=550, MontonCeniza=450, HuevoFosil=420,
             LosaN=200, LosaNViva=240, SelloFenix=1000, Grieta=140, PlumaEterna=1900)
MEDIDAS = dict(CraterA=(40, 46, 9), CraterB=(40, 46, 9), Colada=(9, 40, 4), ColumnaN=(11, 20, 11), ColumnaNRota=(11, 11, 11), NidoGrande=(46, 17, 20), PlumaPetrea=(8, 30, 6),
               MontonCeniza=(17, 5, 12), HuevoFosil=(7, 9, 7), LosaN=(14, 0.5, 14), LosaNViva=(14, 0.5, 14), SelloFenix=(28, 0.5, 28), Grieta=(14, 0.3, 5), PlumaEterna=(15, 24, 15))
PIEZAS = {
    "CraterA": lambda: crater("A"), "CraterB": lambda: crater("B"), "Colada": colada, "ColumnaN": columna, "ColumnaNRota": lambda: columna(True), "NidoGrande": nido_grande,
    "PlumaPetrea": pluma_petrea, "MontonCeniza": monton_ceniza, "HuevoFosil": huevo_fosil, "LosaN": losa, "LosaNViva": lambda: losa(True), "SelloFenix": sello, "Grieta": grieta_piso,
    "PlumaEterna": pluma_eterna,
}


def revisar(ficha):
    t = resumen(ficha, TOPES)
    mal = []
    for n, a in t.items():
        tam = [h - l for l, h in zip(a["lo"], a["hi"])]
        for e, (v, q) in enumerate(zip(tam, MEDIDAS[n])):
            if abs(v - q) > q * 0.06:
                mal.append(f"{n}: {'xyz'[e]} mide {v:.2f}, se pidió {q}")
        if a["tri"] > TOPES[n]:
            mal.append(f"{n}: {a['tri']} triángulos, tope {TOPES[n]}")
    print("\n".join(["REVISAR:"] + mal) if mal else "medidas y triángulos: bien")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:]]
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Nido_tmp"
    revisar(hacer("Nido", PIEZAS, TOPES, carpeta, solo))
