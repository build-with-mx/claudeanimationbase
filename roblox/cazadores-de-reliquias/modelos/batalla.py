"""El campo de batalla (zona roja) en pixel art para «Cazadores de Reliquias»: UN modelo, `Roja`
(orillas de ceniza, basalto y brasa, flechas de gigante, árbol de brasas, restos de la batalla y los dos fortines).

Uso: batalla.py [carpeta] [Pieza,Pieza…]
Mismas reglas que selva.py, naturaleza.py y ruinas.py (de ahí salen el lienzo `Z`, los taludes, las láminas y el exportador `Mod`):
bloques gordos, el relieve se PINTA, varias partes hacen UNA pieza. Medidas en cubitos: 8 = 1 stud. Frente −Z, piso y = 0.
"""
import sys
from selva import *

for _n, _m in {
    # ceniza: el MISMO tono que el piso del juego (#6E646E abajo … #94888C arriba); el índice 5 es la cara de arriba. Tope #A69AA6, sin filo.
    "ceniza": Material(["#4E4458", "#5F5460", "#6E646E", "#776C76", "#7F747D", "#857A84", "#8C818A", "#94888C", "#A69AA6"], 5, ruido=0.45, filo=0.0),
    "pastoC": Material(["#4A4256", "#5A5066", "#6E646E", "#82767E", "#94888C", "#A69AA6", "#BCB0B8"], 3, ruido=0.3, filo=0.0),
    "paja": Material(["#2A1C2C", "#432E38", "#654842", "#8C664C", "#B4895C", "#D4AE74", "#ECD09A"], 3, ruido=0.3, filo=0.0),
    # losas del sendero: gris cálido de la familia del piso, con juntas oscuras
    "losa": Material(["#3C3038", "#5A4C56", "#6E616A", "#7E7078", "#86787F", "#8F8287", "#978A8E"], 4, ruido=0.45, filo=0.0),
    # el resplandor pintado dentro del portón
    "calor": Material(["#6A2C2C", "#8A3A28", "#AC4E26", "#CC6A2A", "#E68A34", "#F6AC4A", "#FFCC72"], 2, ruido=0.4, filo=0.0),


    # tierra quemada color vino
    "vino": Material(["#1C0E1C", "#2C1324", "#41182C", "#571F33", "#6E2A39", "#873A41", "#9F4F4D", "#B66A5E"], 3, ruido=0.6),
    # basalto: violeta oscuro con cantos lila
    "basalto": Material(["#151028", "#1F1838", "#2C224A", "#3B2F5E", "#4E4073", "#67578B", "#8878A9", "#9A8CB4"], 3, ruido=0.6, filo=0.7),
    # costra de lava fría: «negra» que en realidad es violeta casi negro
    "costra": Material(["#120C18", "#1A1220", "#24182A", "#302035", "#3E2A40", "#50384C", "#66495C", "#806070"], 2, ruido=0.6, filo=1.1),
    "rojoVivo": Material(["#3A0D0A", "#6A1408", "#A81F08", "#DE3A0A", "#FF6A14", "#FF9A22", "#FFC83E", "#FFEE8A"], 3, ruido=0.3, filo=0.0),
    "bronce": Material(["#24160E", "#402A10", "#614214", "#855E1A", "#A87C28", "#C59B40", "#DDBB64", "#F2DC98"], 4, 0.25, 0.5, 0.5, 1.15),
    "cardenillo": Material(["#173C3A", "#235650", "#357466", "#4F947E", "#74B298"], 2, ruido=0.5),
    "cuero": Material(["#26100C", "#3E1A10", "#5A2A16", "#783C1E", "#96542C", "#B27040"], 2, ruido=0.5),
    "astil": Material(["#1E141E", "#30202A", "#463034", "#5E4240", "#78584C", "#93725C", "#AE8E70", "#C8AC8A"], 3, ruido=0.6),
    "plumaV": Material(["#26091A", "#3E0E24", "#5A132E", "#781A36", "#96283E", "#B24048", "#CC6458"], 3, ruido=0.3, filo=0.5),
    "plumaH": Material(["#6A5A4A", "#8E7C64", "#B09E80", "#CCBC9C", "#E4D8BA", "#F6EED8"], 3, ruido=0.3, filo=0.5),
    "sillarN": Material(["#2A2236", "#392F48", "#473D56", "#534960", "#5F5469", "#6F637B", "#83768F", "#9C8EA6"], 4, ruido=0.6, filo=0.8),
    "sillarV": Material(["#3C1C2A", "#532836", "#64323F", "#703C49", "#7C4652", "#8E545C", "#A26668", "#B67C78"], 4, ruido=0.6, filo=0.8),
    "telaR": Material(["#2E060C", "#4C0A12", "#70101A", "#961822", "#B8262A", "#D44236", "#E8684C"], 3, ruido=0.4, filo=0.6),
    "telaA": Material(["#060822", "#0A1036", "#101A50", "#1A286C", "#283C8A", "#3C56A6", "#5E7CC2"], 3, ruido=0.4, filo=0.6),
    "carbonV": Material(["#100A16", "#1A1020", "#26182A", "#342234", "#442E3E", "#583E4A", "#6E505A", "#886A70"], 2, ruido=0.7),
    "hojaB": Material(["#5A0C0A", "#8C160C", "#C02A0E", "#E84A14", "#FF7620", "#FFA23A", "#FFCE6A"], 3, ruido=0.4),
    "lavaLuz": Material(luz="#FF8A1E", derrame=3, fuerza=0.5),
    "lavaAma": Material(luz="#FFC84A", derrame=2, fuerza=0.45),
}.items():
    material(_n, _m)


# ═════════════ ayudas ═════════════
def cambia(L, **pares):
    """Cambia materiales de un lienzo ya pintado: viejo="nuevo" o viejo=("nuevo", +tono). Así se reúsan las formas de la selva con otra piel."""
    m0 = L.m.copy()
    for a, b in pares.items():
        nuevo, dt = (b, 0.0) if isinstance(b, str) else b
        s = m0 == NUM[a]
        L.m[s] = NUM[nuevo]
        L.t[s] += dt
    return L


def euler(Rm):
    """Los grados (x, y, z) que le dan esa matriz a `matriz` del taller (orden Y·X·Z)."""
    x = -np.arcsin(np.clip(Rm[1, 2], -1, 1))
    return tuple(float(np.degrees(v)) for v in (x, np.arctan2(Rm[0, 2], Rm[2, 2]), np.arctan2(Rm[1, 0], Rm[1, 1])))


def inclina(partes, giro, centro=(0, 0, 0)):
    """Gira un grupo de partes (que ya pueden venir giradas) alrededor de `centro`."""
    G, c, sale = matriz(giro), np.array(centro, float), []
    for L, kw in partes:
        art, en = np.array(kw["articulacion"], float), np.array(kw["en"], float)
        Rm = matriz(kw["giro"]) if any(kw["giro"]) else np.eye(3)
        art2 = G @ (art - c) + c
        sale.append((L, dict(en=tuple(en - art + art2), giro=euler(G @ Rm), articulacion=tuple(art2))))
    return sale


def crece(M):
    D = M.copy()
    D[1:] |= M[:-1]
    D[:-1] |= M[1:]
    D[:, 1:] |= M[:, :-1]
    D[:, :-1] |= M[:, 1:]
    return D


def grieta_brasa(P, G, x, y, largo, r, luz=0.5, mat="lavaLuz", tramo=(3, 7), sube=1):
    """Grieta PINTADA al rojo vivo que camina en tramos derechos desde (x, y) centradas; algunos tramos llevan encima una rayita de luz (lienzo G)."""
    a, b = int(x + P.c0[0]), int(y + P.c0[1])
    M, Q = P.hoja(), P.hoja()
    k = 0
    while k < largo:
        n = min(int(r.integers(*tramo)), largo - k)
        b0, b1 = (b + k, b + k + n) if sube > 0 else (b - k - n, b - k)
        b0, b1 = max(0, b0), max(0, min(P.n[1], b1))
        if 0 <= a < P.n[0] and b1 > b0:
            M[a, b0:b1] = True
            if r.random() < luz and n >= 3:
                Q[a, b0 + 1:b1] = True
        k += n
        a += int(r.choice([-1, 1]))
    M &= P.ok
    P.tono(crece(M) & ~M, -1.6)
    T = r.choice([0.0, 1.0, 1.0, 2.0, 3.0], P.n).astype(np.float32)
    P.mat(M, "rojoVivo", T)
    if G is not None and (Q & M).any():
        P.luz(G, Q & M, mat, surco=0)
    return M


def sillares2(P, r, alto=(9, 12), ancho=(14, 24), base="sillarN", otro="sillarV", cuanto=0.24, fuerza=1.0, var=(-1.7, -0.9, 0, 0.3, 1.1, 1.8)):
    """Sillares PINTADOS de dos piedras (negra y vino): cada uno con su tono, canto de arriba claro, junta oscura abajo y a la derecha."""
    na, nb = P.n
    T, V = np.zeros(P.n, np.float32), np.zeros(P.n, bool)
    b = 0
    while b < nb:
        b1 = min(nb, b + int(r.integers(alto[0], alto[1] + 1)))
        a = -int(r.integers(0, ancho[1]))
        while a < na and b1 - b >= 2:
            w = int(r.integers(ancho[0], ancho[1] + 1))
            a0, a1 = max(a, 0), min(a + w, na)
            if a1 > a0:
                T[a0:a1, b:b1] += r.choice(var)
                T[a0:a1, b1 - 1] += 1.0
                T[a0, b + 1:b1 - 1] += 0.5
                T[a1 - 1, b:b1] -= 1.6
                T[a0:a1, b] -= 2.2
                if r.random() < cuanto:
                    V[a0:a1, b:b1] = True
            a += w
        b = b1
    M = P.mats(base)
    P.tono(M, T * fuerza)
    P.mat(V & M, otro)


def quemado(P, r, fuerza=0.7, arriba=0.7, abajo=-0.4):
    """Hollín en manchas y la piedra más clara arriba que abajo."""
    na, nb = P.n
    a = ruido3((na, nb, 1), (11, 15, 1), int(r.integers(1 << 30)))[:, :, 0]
    T = np.where(a > 0.62, -1.2 * fuerza, 0.0) + np.where(a < 0.25, 0.5, 0.0) + np.linspace(abajo, arriba, nb)[None, :]
    P.tono(P.ok, T.astype(np.float32))


def texto(dibujo, signo="#"):
    """Dibujo de texto → máscara [v][u] (v hacia abajo), como las del taller."""
    return np.array([[c == signo for c in fila_] for fila_ in dibujo])


def ceniza_top(L, r, sobre, umbral=0.5, celda=7):
    """Ceniza clara PINTADA en lo que mira al cielo."""
    v = musgo_top(L, r, sobre, umbral, "ceniza", celda)
    g = gordo(r, L.m.shape, 2)
    L.t[v] = np.where(g > 0.75, 0.4, np.where(g < 0.25, -1.3, -0.4))[v]
    return v


# ═════════════ 1. LAS ORILLAS DEL TERRENO ═════════════
def hueso_p(P, a, b, w=6):
    M = P.hoja()
    M[a:a + w, b] = True
    M[a, b + 1] = M[a + w - 1, b + 1] = True
    P.tono(crece(M) & ~M, -1.3)
    P.mat(M, "hueso", 0.0)


def punta_p(P, a, b):
    """Punta de flecha oxidada (triángulo que apunta abajo) con un cachito de asta."""
    M = P.hoja()
    for k, w in enumerate((1, 3, 5)):
        M[a - w // 2:a + w // 2 + 1, b + k] = True
    P.tono(crece(M) & ~M, -1.3)
    T = np.zeros(P.n, np.float32)
    T[a, :] = 1.5
    P.mat(M, "oxido", T)
    S = P.hoja()
    S[a, b + 3:b + 6] = True
    P.mat(S, "astil", 0.5)



def mechones(W, y, donde, sem):
    """Matitas secas paradas en el borde: tres briznas juntas (se leen como pasto, no como clavos)."""
    Hb = Z(-W // 2, W // 2, y, y + 4, -3, -1, sem, dy=0.75)
    for x, alto in donde:
        for k, a in enumerate((max(1, alto - 2), alto, max(1, alto - 1))):
            Hb.lam(2, -2, [(x + k, y, x + k + 1, y + a, 0.6 + 1.2 * (k == 1))], "pastoC")
    return Hb


def labio_ceniza(W, y, lg, bultos, sem):
    """El labio de la selva vestido de ceniza: la cara de arriba es EL MISMO tono del piso (la orilla se pierde en él),
    el canto claro sólo salta en uno de cada 3 o 4 cubitos y el frente se va oscureciendo hacia abajo."""
    Lb, _ = labio(W, y, lg, bultos, [], sem)
    cambia(Lb, hoja="ceniza")
    r = np.random.default_rng(sem + 9)
    X, Y, Zz = Lb.xyz()
    Yg = np.broadcast_to(Y, Lb.m.shape)
    q = sel(Lb, "ceniza")
    sol = Lb.m > 0
    g = gordo(r, Lb.m.shape, 2)
    mot = np.where(g > 0.8, 0.7, np.where(g < 0.2, -0.8, 0.0))
    t = np.select([Yg == y - 1, Yg == y - 2, Yg == y - 3, Yg >= y - 5], [-0.4, -0.9, -1.5, -2.3], -2.6) + mot
    punta = (Yg < y - 5) & ~correr(sol, 1, -1)
    t = np.where(punta, -3.6, t)
    claro = np.zeros(Lb.m.shape, bool)
    x = 1
    while x < W:
        claro[x] = True
        x += int(r.integers(3, 5))
    claro &= (Yg == y - 1) & ~correr(sol, 2, -1)
    t = np.where(claro, 2.8, t)
    Lb.t[q] = t[q]
    return Lb


def orilla_ceniza(tipo):
    """Las formas son las de los taludes de la selva (`labio`, `cara_tierra`, `piedras_talud`) con otra piel: ceniza, tierra vino, piedra negra y brasas."""
    W = 32 if tipo == "D" else 64
    if tipo == "A":
        lg = [(-26, 4, 3), (-24, 2, 6), (-15, 3, 2), (-7, 5, 4), (-4, 2, 7), (6, 3, 3), (19, 4, 5), (21, 2, 8)]
        sem, bu, he, piedras, cosas = 211, [(9, 16, 7, 2)], [(-20, 3), (24, 2)], [(-21, -11, 6, 9), (2, 7, 3, 6)], [("hueso", 40, 3, 7), ("punta", 52, 2)]
    elif tipo == "B":
        lg = [(-27, 3, 5), (-18, 4, 2), (-11, 2, 5), (-1, 5, 3), (1, 2, 6), (11, 3, 2), (20, 4, 4)]
        sem, bu, he, piedras, cosas = 221, [(-10, -4, 7, 1), (24, 29, 7, 1)], [(14, 3)], [(14, 23, 5, 9)], [("hueso", 7, 5, 6), ("punta", 24, 3), ("hueso", 49, 2, 8)]
    elif tipo == "C":
        lg = [(-27, 4, 6), (-22, 3, 3), (-16, 4, 8), (-14, 2, 10), (-8, 3, 4), (-1, 4, 7), (10, 5, 6), (12, 2, 9), (18, 3, 4), (23, 4, 7)]
        sem, bu, he, piedras, cosas = 231, [(-9, -1, 7, 3), (15, 22, 6, 2)], [(-26, 2), (7, 3)], [(-25, -20, 3, 9)], [("punta", 14, 2), ("hueso", 43, 2, 8)]
    else:
        lg = [(-11, 4, 4), (-9, 2, 7), (-2, 3, 2), (5, 4, 5)]
        sem, bu, he, piedras, cosas = 241, [], [(-8, 2)], [(-4, 4, 4, 9)], [("hueso", 20, 2, 6)]
    E = cara_tierra(W, 12, sem, lg, piedras=4 if W > 32 else 2, raices=2 if tipo in "AB" else 1)
    cambia(E, tierraS="vino", roca=("costra", 0.3), tronco=("rojoVivo", 1.3), hoja=("pastoC", -1.6))
    P = E.piel("frente")
    for c in cosas:
        (hueso_p if c[0] == "hueso" else punta_p)(P, *c[1:])
    Lb = labio_ceniza(W, 16, lg, bu, sem + 1)
    partes = [E, Lb, mechones(W, 16, he, sem + 60)]
    S = piedras_talud(W, piedras, sem + 2)
    cambia(S, roca=("costra", 0.9), hoja=("ceniza", -0.8))
    partes.append(S)
    return [P_(p) for p in partes]



def orilla_pena(tipo):
    """Escalón doble: columnas de basalto de seis lados, unas más salidas que otras, con el mismo labio de ceniza arriba (y = 4)."""
    W = 32 if tipo == "C" else 64
    h = W // 2
    sem = {"A": 251, "B": 261, "C": 271}[tipo]
    K = Z(-h, h, 0, 29, -12, 0, sem)
    r = K.r
    G = K.gemelo(0.3)
    # (x0, x1, alto, sale, cara): cara = la columna es de seis lados de verdad (cara de en medio 2 cubitos más salida); en los extremos siempre sale 5
    if tipo == "A":
        cols = [(-32, -26, 28, 5, 0), (-26, -14, 28, 9, 1), (-14, -5, 17, 12, 0), (-5, 4, 28, 6, 0), (7, 18, 24, 11, 1), (18, 26, 10, 12, 0), (26, 32, 28, 5, 0)]
        ranura, lg, he, cae = (4, 7), [(-28, 4, 6), (-2, 4, 4), (0, 2, 8), (22, 3, 7)], [(12, 3)], [(-23, -17, 11, 5), (20, 24, 7, 4)]
    elif tipo == "B":
        cols = [(-32, -26, 28, 5, 0), (-26, -17, 13, 12, 0), (-17, -8, 28, 8, 0), (-5, 7, 25, 11, 1), (7, 15, 19, 9, 0), (15, 26, 28, 8, 1), (26, 32, 28, 5, 0)]
        ranura, lg, he, cae = (-8, -5), [(-25, 3, 4), (-14, 4, 7), (-12, 2, 10), (9, 4, 5)], [(-20, 3)], [(-4, 2, 12, 3), (18, 23, 9, 6)]
    else:
        cols = [(-16, -10, 28, 5, 0), (-10, 0, 28, 10, 1), (3, 10, 15, 12, 0), (10, 16, 28, 5, 0)]
        ranura, lg, he, cae = (0, 3), [(-13, 3, 6), (6, 3, 7)], [(8, 2)], [(-8, -3, 11, 5)]
    K.cj(-h, 0, -4, h, 28, 0, "vino", -2.0)  # el fondo
    cabezas = []
    for x0, x1, alto, sale, cara in cols:
        t = float(r.choice([-0.6, 0, 0.6]))
        if alto < 22:
            K.cj(x0, 0, -5, x1, 28, 0, "basalto", t - 0.9)   # otra columna detrás, más alta
        if cara:
            K.cj(x0, 0, -sale + 2, x1, alto, 0, "basalto", t)
            K.cj(x0 + 3, 0, -sale, x1 - 3, alto, -sale + 2, "basalto", t)
        else:
            K.cj(x0, 0, -sale, x1, alto, 0, "basalto", t)
        if alto < 28:
            cabezas.append((x0, x1, alto, sale, cara))
    P = K.piel("frente")
    T = np.zeros(P.n, np.float32)
    for x0, x1, alto, sale, cara in cols:   # seis lados pintados: canto claro, cara de en medio y los dos costados; dos fracturas, no ladrillos
        a0, a1 = x0 + h, x1 + h
        w = x1 - x0
        if w >= 8:
            q = 3 if cara else max(2, w // 4)
            T[a0:a0 + q] += 0.3
            T[a0] += 1.0
            T[a0 + q] += 1.5
            T[a1 - q:a1] -= 1.5
        else:
            T[a0] += 0.8
            T[a1 - 1] -= 1.2
        y = int(r.integers(5, 12))
        while y < alto - 4:
            T[a0:a1, y] -= 1.7
            T[a0:a1, y - 1] += 0.9
            y += int(r.integers(10, 15))
        T[a0:a1, max(0, alto - 1)] += 1.4   # canto de la cabeza
    g = gordo(r, P.n, 2)
    T += np.where(g > 0.85, 0.7, np.where(g < 0.12, -0.7, 0))
    T[:, :3] -= 1.2
    T[:, 3:6] -= 0.5
    T[:, 23:] -= 0.8   # sombra del labio
    P.tono(P.mats("basalto"), T)
    for x0, x1, alto, sale, cara in cabezas:     # ceniza en las cabezas que quedaron a media altura
        K.cj(x0 + (3 if cara else 0), alto - 1, -sale, x1 - (3 if cara else 0), alto, -5, "ceniza", -0.4)
    for x0, x1, sale, baja in cae:     # ceniza que se derramó del labio por delante de las columnas
        K.cj(x0, 28 - baja, -sale - 1, x1, 29, -4, "ceniza", -1.0)
    X, Y, Zz = K.xyz()
    s = sel(K, "ceniza")
    g = gordo(r, K.m.shape, 2)
    K.t[s] += np.where(g > 0.8, 0.7, np.where(g < 0.2, -0.8, 0))[s]
    # la grieta con brasa: en la ranura, el fondo al rojo vivo
    a0, a1 = ranura[0] + h, ranura[1] + h
    P = K.piel("frente")
    M = P.hoja()
    M[a0:a1, 2:24] = True
    Tq = np.zeros(P.n, np.float32)
    Tq[a0:a1, :] = np.linspace(3.8, -2.5, 29)[None, :] + r.choice([-1, 0, 1], (a1 - a0, 29))
    P.mat(M & P.mats("vino"), "rojoVivo", Tq)
    Q = P.hoja()
    Q[a0 + 1, 3:11] = True
    Q[a0, 12:16] = True
    P.luz(G, Q, "lavaLuz", surco=0)
    K.sin("atras", "abajo")
    Lb = labio_ceniza(W, 32, lg, [], sem + 1)
    return [P_(K), P_(G), P_(Lb)] + ([P_(mechones(W, 32, he, sem + 60))] if W > 32 else [])



def orilla_brasa(tipo):
    """La orilla que da a la lava (la lava llega a y = 1.1): costra negra partida arriba y, justo sobre la lava, roca al rojo vivo."""
    W = 32 if tipo == "C" else 64
    h = W // 2
    sem = {"A": 431, "B": 441, "C": 451}[tipo]
    E = Z(-h, h, 0, 16, -3, 0, sem)
    r = E.r
    E.cj(-h, 0, -3, h, 13, 0, "costra")
    G = E.gemelo(0.3)
    P = E.piel("frente")
    a, b = np.arange(W)[:, None], np.arange(16)[None, :]
    fin = np.minimum(a, W - 1 - a)
    o = np.where(fin[:, 0] < 4, 0, escalones(W, 4, 2, sem + 1, 1))[:, None]
    g, g1 = gordo(r, P.n, 2), r.random(P.n)
    P.tono(P.ok, (np.where(g > 0.8, 0.8, np.where(g < 0.15, -0.8, 0)) - 0.8).astype(np.float32))
    corte = (r.random((W, 1)) < 0.09) & (fin > 3)    # la franja se corta: columnitas de costra que la cruzan
    tope = 11 + o
    hot = (b <= tope) & (b >= 7) & ~corte
    Th = np.where(b <= 9, 3.6, np.where(b == 10, 2.0, np.where(b == 11, 0.6, -0.8))) + np.where(g1 > 0.84, 1.6, 0) - np.where(g1 < 0.14, 1.4, 0)
    P.mat(hot, "rojoVivo", Th.astype(np.float32))
    P.mat((b == tope + 1) & ~corte, "rojoVivo", -2.0)
    M, x = P.hoja(), 3
    while x < W - 6:
        w = int(r.integers(4, 10))
        M[x:min(W - 3, x + w), 9] = True
        x += w + int(r.integers(4, 9))
    P.luz(G, M & ~np.broadcast_to(corte, P.n), "lavaLuz", surco=0)
    E.sin("atras", "abajo", "arriba")
    if tipo == "A":
        lg, parte = [(-25, 3, 2), (-6, 4, 1), (15, 3, 2)], [(-22, -12), (-1, 10), (20, 27)]
        rocas, puas = [(-17, -10, 7, 9), (23, 27, 9, 11)], [(-27, 2), (4, 3), (15, 2)]
    elif tipo == "B":
        lg, parte = [(-17, 4, 2), (3, 3, 1), (22, 3, 2)], [(-28, -21), (-10, 1), (10, 19)]
        rocas, puas = [(-4, 4, 9, 10), (-27, -23, 7, 8)], [(-18, 3), (6, 2), (24, 2)]
    else:
        lg, parte = [(-4, 3, 2)], [(-11, -5), (2, 11)]
        rocas, puas = [(5, 11, 8, 10)], [(-13, 2), (-1, 3)]
    Lb, _ = labio(W, 16, lg, [], [], sem + 2)
    cambia(Lb, hoja=("costra", 1.4))
    for x0, x1 in parte:   # la costra, partida: tramos donde es más delgada y deja ver la roca al rojo
        Lb.quita(x0, 6, -9, x1, 13, 0)
    s = sel(Lb, "costra")
    raja = s & (ruido3(Lb.m.shape, (5, 40, 4), sem + 5) > 0.7)   # rajas oscuras en la costra
    Lb.t[raja] -= 2.2
    Pb = Lb.piel("frente")
    for x in r.choice(np.arange(-h + 5, h - 5), 4 if W > 32 else 2, replace=False):     # rajas encendidas que suben por la costra
        Pb.mat(Pb.rect(x, 11, x + 1, 14), "rojoVivo", 1.5)
        Pb.mat(Pb.rect(x + 1, 14, x + 2, 16), "rojoVivo", -0.5)
    A = Lb.piel("arriba")      # ceniza que todavía queda encima, del lado de la tierra
    u, v = np.indices(A.n)
    n = ruido3((A.n[0], A.n[1], 1), (7, 4, 1), sem + 7)[:, :, 0]
    A.mat(A.ok & (n > 0.55), "ceniza", -1.2)
    # pedruscos de costra que asoman a ras de la lava (dan el fondo de 1.1)
    Rk = Z(-h, h, 0, 14, -9, -2, sem + 3)
    for x0, x1, sale, alto in rocas:
        Rk.cj(x0, 6, -sale, x1, alto, -2, "costra", 1.0)
    X, Y, Zz = Rk.xyz()
    q = sel(Rk, "costra") & (Y < 10)
    Rk.m[q] = NUM["rojoVivo"]
    Rk.t[q] = 0.5
    moteado(Rk, r, ("costra", "rojoVivo"), 2, 0.6)
    Rk.sin("abajo", "atras")
    Hb = Z(-h, h, 16, 20, -4, -2, sem + 4, dy=0.75)     # esquirlas de costra paradas en el borde
    for x, alto in puas:
        Hb.lam(2, -3, [(x, 16, x + 3, 16 + alto - 1, 1.5), (x + 1, 16 + alto - 1, x + 2, 16 + alto, 2.5)], "costra")
    return [P_(E), P_(G), P_(Lb), P_(Rk), P_(Hb)]


# ═════════════ 2. LO QUE QUEDÓ DE LA BATALLA ═════════════
def monton(sem, capas, mat="ceniza", piedras=()):
    """Tierra levantada: capas (medio ancho x, medio fondo z, alto) apiladas, la de abajo vino y arriba ceniza; piedras (x0, z0, x1, z1, alto)."""
    w = max(max(c[0] for c in capas), max([max(abs(p[0]), abs(p[2])) for p in piedras] + [0])) + 1
    d = max(max(c[1] for c in capas), max([max(abs(p[1]), abs(p[3])) for p in piedras] + [0])) + 1
    L = Z(-w, w, 0, max(max(c[2] for c in capas), max([p[4] for p in piedras] + [0])) + 1, -d, d, sem)
    y = 0
    for k, (a, b, alto) in enumerate(capas):
        L.cj(-a, y, -b, a, alto, b, mat, -0.8 if k == 0 else -0.4)
        y = alto
    for x0, z0, x1, z1, alto in piedras:
        L.cj(x0, 0, z0, x1, alto, z1, "costra", 1.0)
    moteado(L, L.r, ("vino", mat, "costra"), 2, 0.4)
    v = ceniza_top(L, L.r, ("costra",), 0.55, 5)
    s = sel(L, "ceniza")
    L.m[s & (ruido3(L.m.shape, (5, 5, 5), sem + 9) > 0.72)] = NUM["vino"]
    return L.sin_piso()



def pluma(sem, rota=0):
    """Una pluma enorme de lámina (plano z = 0) pegada al asta: sale hacia +x, de y = 128 a 215. Vino con franjas hueso al sesgo, mordida y deshilachada."""
    L = Z(4, 27, 126, 218, -1, 1, sem)
    r = L.r
    if rota == 0:
        rs = [(5, 130, 11, 144), (5, 144, 19, 160), (5, 160, 24, 176), (5, 176, 14, 180), (5, 180, 25, 205), (10, 205, 25, 212)]
    elif rota == 1:
        rs = [(5, 130, 12, 146), (5, 146, 23, 166), (5, 166, 16, 169), (5, 169, 25, 188), (5, 188, 13, 193), (5, 193, 23, 209)]
    else:
        rs = [(5, 132, 10, 146), (5, 146, 20, 164), (5, 164, 25, 190), (5, 190, 19, 194), (5, 194, 24, 206), (14, 206, 22, 214)]
    L.lam(2, 0, [(a, b, c, d, 0.0) for a, b, c, d in rs], "plumaV")
    X, Y, Zz = L.xyz()
    s = sel(L, "plumaV")
    sesgo = Y - X * 3 // 4         # las barbas bajan hacia el asta
    diente = (X // 3) % 2 * 3      # el cambio de color, mordido
    hue = s & ((sesgo + diente < 141) | ((sesgo >= 148) & (sesgo < 154)) | ((Y >= 203 + diente) & (X >= 12)) | ((X >= 15) & (X < 19) & (Y >= 184) & (Y < 189)))
    L.m[np.broadcast_to(hue, L.m.shape)] = NUM["plumaH"]
    s = sel(L, "plumaV", "plumaH")
    sol = L.m > 0
    t = np.where(sesgo % 5 == 0, -0.9, 0.0) + np.where(X < 7, 2.0, 0) + np.where(X == 7, -1.5, 0) + 0 * Zz   # barbas y el cañón claro
    t = t + (~correr(sol, 0, 1)) * 1.2 + (~correr(sol, 1, 1)) * 1.0 + (~correr(sol, 1, -1)) * -1.4 + (Y - 170) / 45.0
    L.t[s] += np.broadcast_to(t, L.m.shape)[s]
    return L


def asta(sem, y0, y1, cuero=(), aros=(), g=9, astilla=0):
    """Asta de madera vieja de `g` cubitos de grueso (centrada en x, z = 0…): vueltas de cuero PINTADAS y argollas de bronce de bulto."""
    a, b = -(g // 2), g - g // 2
    L = Z(a - 2, b + 2, y0, y1 + astilla + 1, a - 2, b + 2, sem)
    r = L.r
    L.cj(a, y0, a, b, y1, b, "astil")
    if astilla:   # donde se quebró: astillas de distinto alto
        L.cj(a, y1, a, a + 3, y1 + astilla, a + 3, "astil", 1.0)
        L.cj(b - 4, y1, b - 3, b - 1, y1 + astilla * 2 // 3, b, "astil", 1.5)
        L.cj(a + 3, y1, b - 3, a + 5, y1 + astilla // 3, b - 1, "astil", 0.5)
    veta(L, r, "astil", 1, 1.0, nudos=0.15)
    X, Y, Zz = L.xyz()
    s = sel(L, "astil")
    for c0, c1 in cuero:
        q = s & (Y >= c0) & (Y < c1)
        L.m[np.broadcast_to(q, L.m.shape)] = NUM["cuero"]
        t = np.where((X + Zz + Y) % 4 == 0, -1.5, 0.6) + np.where((Y == c0) | (Y == c1 - 1), -1.2, 0)
        L.t[q] = np.broadcast_to(t, L.m.shape)[q]
        L.t[s & (Y == c0 - 1)] -= 1.5
    for c0, c1 in aros:
        L.cj(a - 1, c0, a - 1, b + 1, c1, b + 1, "bronce", 0.0)
        q = sel(L, "bronce") & (Y >= c0) & (Y < c1)
        L.t[q] += np.broadcast_to(np.where(Y == c1 - 1, 1.2, np.where(Y == c0, -1.5, 0.0)) + np.where((X + Zz) % 5 == 0, 1.0, 0.0), L.m.shape)[q]
        M = np.zeros(L.m.shape, bool)
        M[:, [c0 - y0, c1 - 1 - y0], :] = True   # los cantos del aro, de 1 cubito, no se dibujan
        L.esconder("arriba", M & (L.m == NUM["bronce"])), L.esconder("abajo", M & (L.m == NUM["bronce"]))
        L.t[s & (Y == c0 - 1)] -= 1.6
    return L


def flecha_a():
    A = asta(301, -8, 217, cuero=[(46, 60), (112, 128)], aros=[(60, 64), (108, 112), (213, 217)])
    X, Y, Zz = A.xyz()
    s = sel(A, "astil")
    A.t[s & (Y < 14)] -= 1.2
    A.t[s & (Y >= 210)] += 1.2   # la muesca de la cuerda
    A.sin("abajo")
    partes = [P_(A)] + [P_(pluma(302 + k, k), (0.5, 0, 0.5), (0, g, 0), (0.5, 0, 0.5)) for k, g in enumerate((20, 140, 260))]
    partes = inclina(partes, (6, 0, -8))
    M = monton(306, [(17, 15, 3), (11, 10, 6)], piedras=[(-20, -6, -11, 3, 7), (9, 7, 18, 15, 6), (5, -18, 13, -11, 4), (-10, 10, -4, 17, 9)])
    return partes + [P_(M, (2, 0, 2))]


def flecha_b():
    """Quebrada a la mitad: el pedazo de arriba quedó colgando de las astillas, con las plumas casi en el piso."""
    A = asta(311, -8, 98, cuero=[(40, 52)], aros=[(52, 56)], astilla=12)
    A.sin("abajo")
    pie = inclina([P_(A)], (0, 0, 5))
    U = asta(312, 0, 104, cuero=[(22, 36)], aros=[(36, 40)])
    X, Y, Zz = U.xyz()
    U.t[sel(U, "astil") & (Y < 5)] += 1.5
    cuelga = [P_(U)] + [P_(pluma(313 + k, (k + 1) % 3), (0.5, -110, 0.5), (0, g, 0), (0.5, 0, 0.5)) for k, g in enumerate((0, 120, 240))]
    q = girado((0, 100, 0), np.zeros(3), (0, 0, 5))
    cuelga = mueve(inclina(cuelga, (4, 0, -152)), (q[0] + 3, q[1] + 2, q[2]))
    M = monton(316, [(14, 12, 3), (9, 8, 5)], piedras=[(-15, 3, -9, 10, 4)])
    return pie + cuelga + [P_(M)]




def arbol_brasa():
    """Árbol carbonizado de tronco torcido, con el corazón encendido y tres copas anchas de brasa, de distinto tamaño y altura."""
    L = Z(-58, 58, 0, 137, -58, 58, 321)
    r = L.r
    Mt = "carbonV"
    for x0, y0, z0, x1, y1, z1, t in ((-9, 0, -10, 13, 20, 9, -0.3), (-2, 20, -8, 16, 40, 7, 0.0), (3, 40, -7, 18, 60, 6, 0.3), (-4, 58, -6, 9, 78, 6, 0.0), (-13, 76, -5, -1, 100, 6, 0.4)):
        L.cj(x0, y0, z0, x1, y1, z1, Mt, t)
    for b in ((-17, 0, -3, -9, 7, 5), (13, 0, -2, 22, 5, 6), (0, 0, 9, 9, 9, 16)):   # raíces
        L.cj(*b, Mt, 0.2)
    for a, b in (((16, 46, -4), (32, 54, 3)), ((26, 54, -4), (32, 70, 2)),       # rama que sale a la derecha y sube
                 ((-24, 64, -18), (-3, 71, -11))):                              # rama corta al frente izquierdo
        L.cj(*a, *b, Mt, 0.5)
    X, Y, Zz = L.xyz()
    s = sel(L, Mt)
    g = ruido3(L.m.shape, (3, 14, 3), 5)
    L.t[s] += np.where(g > 0.7, 1.2, np.where(g < 0.3, -1.3, 0.0))[s]
    sol = L.m > 0
    L.t[s & ~correr(sol, 1, 1)] += 2.0
    L.t[s & ~correr(sol, 1, -1)] -= 1.2
    degrade(L, (Mt,), 1, -0.5, 0.9)
    L.quita(-1, 22, -8, 9, 38, -4)       # el corazón
    L.cj(0, 23, -5, 8, 37, -3, "lavaLuz")
    X, Y, Zz = L.xyz()
    borde = sel(L, Mt) & (X >= -3) & (X < 11) & (Y >= 20) & (Y < 40) & (Zz >= -8) & (Zz < -4)
    L.m[borde] = NUM["rojoVivo"]
    L.t[borde] = (r.random(L.m.shape) * 3 - 1.5)[borde]
    G = L.gemelo(0.25)
    for lado, x, y, largo in (("frente", 0, 2, 20), ("frente", 8, 40, 30), ("frente", -8, 70, 26), ("der", 0, 4, 34), ("izq", -1, 30, 40)):
        grieta_brasa(L.piel(lado), G, x, y, largo, r, luz=0.55, tramo=(5, 10))
    H = Z(-58, 58, 0, 137, -58, 58, 322)
    copas = (  # tres: la grande arriba a la izquierda, la mediana a la derecha y la chica abajo al frente
        [(-38, 101, -20, 14, 122, 24), (-26, 118, -14, 6, 136, 16), (-52, 98, -10, -36, 114, 16), (6, 96, -4, 28, 112, 28), (-30, 104, 24, 4, 119, 54)],
        [(18, 68, -30, 54, 84, 10), (30, 82, -22, 46, 94, 2), (40, 62, 6, 56, 76, 24)],
        [(-46, 66, -44, -14, 80, -14), (-38, 78, -38, -22, 87, -20), (-20, 62, -56, -6, 72, -36)],
    )
    for cajas in copas:
        for b in cajas:
            H.cj(*b, "hojaB")
    H.lam(2, 2, [(-57, 100, -52, 109, 0), (28, 100, 34, 108, 0)], "hojaB")
    H.lam(2, -10, [(54, 66, 58, 78, 0)], "hojaB")
    s = sel(H, "hojaB")
    X, Y, Zz = [np.broadcast_to(q, H.m.shape) for q in H.xyz()]
    alt = np.zeros(H.m.shape, np.float32)
    for y0, y1, cajas in ((96, 136, copas[0]), (62, 94, copas[1]), (62, 87, copas[2])):
        q = np.zeros(H.m.shape, bool)
        for b in cajas:
            g_ = H.b(*b)
            q[g_[0]:g_[3], g_[1]:g_[4], g_[2]:g_[5]] = True
        alt[q] = np.clip((Y - y0) / (y1 - y0), 0, 1)[q] * 3.6 - 2.6
    celdas = r.choice([-1.8, -0.8, 0.0, 0.0, 0.9, 1.8], [n // 3 + 1 for n in H.m.shape])
    v = celdas[np.ix_(*[np.arange(n) // 3 for n in H.m.shape])]
    H.t[s] += (alt + v)[s]
    H.t[s & (ruido3(H.m.shape, (4, 4, 4), 77) > 0.74)] = -3.0
    sol = H.m > 0
    H.t[s & ~correr(sol, 1, 1)] += 0.7
    H.t[s & ~correr(sol, 1, -1)] -= 1.4
    return [P_(L.sin_piso()), P_(G), P_(H)]


def col_hex(L, cx, cz, R, y1, t=0.0, lleno=False):
    """Columna de basalto: un prisma (con una cara salida al frente y atrás si es de las grandes) y los seis lados PINTADOS."""
    c = max(3, int(round(R * 0.42)))
    cajas = [(cx - R, 0, cz - R + c, cx + R, y1, cz + R - c), (cx - R + c, 0, cz - R, cx + R - c, y1, cz + R)] if lleno else [(cx - R, 0, cz - R, cx + R, y1, cz + R)]
    for b in cajas:
        L.cj(*b, "basalto", t)


def pinta_columnas(L, r, cols):
    X, Y, Zz = L.xyz()
    Xg, Yg, Zg = np.broadcast_arrays(X, Y, Zz)
    Xg, Yg, Zg = np.broadcast_to(X, L.m.shape), np.broadcast_to(Y, L.m.shape), np.broadcast_to(Zz, L.m.shape)
    hecho = np.zeros(L.m.shape, bool)
    for cx, cz, R, y1, giro in sorted(cols, key=lambda q: -q[3]):
        s = (L.m == NUM["basalto"]) & (Xg >= cx - R) & (Xg < cx + R) & (Zg >= cz - R) & (Zg < cz + R) & (Yg < y1) & ~hecho
        hecho |= s
        dx, dz = Xg - cx, Zg - cz
        q = max(3, int(R * 0.45))
        for d, o in ((dx, dz), (dz, dx)):      # cada cara: un tercio claro, el de en medio y el tercio en sombra, con sus filos
            cara = s & (np.abs(o) >= np.abs(d))
            L.t[cara & (d < -R + q)] += 1.3
            L.t[cara & (d >= R - q)] -= 1.9
            L.t[cara & ((d == -R + q) | (d == -R))] += 1.0
        y = int(r.integers(6, 14))
        while y < y1 - 6:     # fracturas a lo ancho
            L.t[s & (Yg == y)] -= 1.8
            L.t[s & (Yg == y - 1)] += 0.9
            y += int(r.integers(14, 22))
        L.t[s & (Yg == y1 - 3)] += 1.3
        tapa = s & (Yg >= y1 - 2)
        L.m[tapa] = NUM["ceniza"]
        L.t[tapa] = np.where(Yg == y1 - 1, -0.4, -2.0)[tapa]
        L.t[tapa & (Yg == y1 - 1) & (np.maximum(np.abs(dx + 0.5), np.abs(dz + 0.5)) >= R - 1) & ((dx + dz) % 4 == 0)] = 2.6   # canto claro, salteado
    g = gordo(r, L.m.shape, 2)
    L.t[hecho] += np.where(g > 0.86, 0.8, np.where(g < 0.12, -0.8, 0))[hecho]


def basalto(tipo):
    if tipo == "A":
        W, H, D, sem = 80, 72, 72, 331
        cols = [(2, 6, 15, 72, 1), (-25, 2, 14, 50, 1), (27, 8, 13, 58, 0), (-9, -22, 13, 30, 0), (17, -21, 12, 42, 1), (-18, 25, 11, 24, 0), (6, 30, 8, 38, 0)]
        gr = [("frente", 17, 4, 28)]
    elif tipo == "B":
        W, H, D, sem = 56, 48, 56, 341
        cols = [(-8, 4, 14, 48, 1), (16, -3, 12, 33, 1), (-10, -18, 10, 20, 1), (10, 19, 9, 24, 0)]
        gr = [("frente", -8, 14, 28)]
    else:
        W, H, D, sem = 112, 112, 88, 351
        cols = [(-6, 8, 17, 112, 1), (26, 14, 15, 90, 1), (-36, 6, 14, 76, 1), (8, -23, 14, 60, 1), (-20, -20, 13, 40, 0), (43, -10, 13, 50, 0), (-43, -18, 11, 28, 0), (2, 34, 14, 80, 0)]
        gr = [("frente", 9, 4, 44), ("der", -10, 6, 36), ("atras", -4, 40, 52)]
    L = Z(-W // 2 - 2, W // 2 + 2, 0, H + 1, -D // 2 - 2, D // 2 + 2, sem)
    r = L.r
    for cx, cz, R, alto, lleno in cols:
        col_hex(L, cx, cz, R, alto, float(r.choice([-0.6, -0.3, 0, 0.4, 0.6])), bool(lleno))
    pinta_columnas(L, r, cols)
    degrade(L, ("basalto",), 1, -1.4, 0.5)
    G = L.gemelo(0.3)
    for lado, x, y, largo in gr:
        grieta_brasa(L.piel(lado), G, x, y, largo, r, luz=0.55, tramo=(5, 10))
    return [P_(L.sin_piso()), P_(G)]




def fumarola():
    """Cráter chiquito y roto: un labio alto y picudo atrás, bajo y abierto al frente, piedras sueltas y la boca de brasa a la vista."""
    L = Z(-22, 22, 0, 23, -22, 22, 361)
    r = L.r
    for b, t in (((-10, 0, 9, 3, 21, 18), 0.8), ((3, 0, 7, 14, 13, 17), 0.0), ((-17, 0, 2, -10, 14, 13), 0.3), ((11, 0, -5, 18, 8, 7), 0.6),
                 ((-18, 0, -10, -11, 6, 2), -0.2)):
        L.cj(*b, "costra", t)
    L.cj(-12, 0, -11, 12, 3, 9, "costra", -0.5)
    L.cj(-19, 0, -20, -14, 3, -15, "costra", 1.2)
    moteado(L, r, ("costra",), 2, 0.8)
    X, Y, Zz = [np.broadcast_to(q, L.m.shape) for q in L.xyz()]
    boca = (np.maximum(np.abs(X + 0.5) * 0.9, np.abs(Zz + 1)) < 11)
    q = sel(L, "costra") & boca                     # la boca y la pared de adentro, al rojo
    L.m[q] = NUM["rojoVivo"]
    d = np.maximum(np.abs(X + 0.5), np.abs(Zz + 1))
    L.t[q] = (np.where(Y < 3, 3.4 - d / 4.0, np.where(Y < 8, 0.0, np.where(Y < 13, -1.2, -2.2))) + r.choice([-1, 0, 0, 1.5], L.m.shape))[q]
    ceniza_top(L, r, ("costra",), 0.55)
    sol = L.m > 0
    L.t[sel(L, "costra") & ~correr(sol, 1, 1)] += 1.0
    G = L.gemelo(0.3)
    P = L.piel("arriba")
    P.luz(G, P.rect(-6, -6, 4, 2) & P.mats("rojoVivo"), "lavaLuz", surco=0)
    P.luz(G, P.rect(-2, -4, 2, 0) & P.mats("rojoVivo"), "lavaAma", surco=0) if False else None
    for lado in ("frente", "der", "izq", "atras"):     # rajas encendidas por fuera
        P = L.piel(lado)
        for k in range(2):
            x = int(r.integers(-13, 11))
            P.mat(P.rect(x, 0, x + 1, 4) | P.rect(x + 1, 4, x + 2, 7), "rojoVivo", 1.0)
    return [P_(L.sin_piso()), P_(G)]


FIERA = ["#..........#",
         "##........##",
         "............",
         "###......###",
         "..###..###..",
         "..oo#..#oo..",
         "............",
         "....####....",
         ".....##.....",
         ".#........#.",
         ".##########.",
         ".#v.v..v.v#.",
         "..v......v.."]


def cara_fiera(P, cx, cy, k=1, G=None, oscuro=-3.0, ojos="rojoVivo"):
    """La cara de fiera PINTADA (cejas, ojos, nariz, colmillos) centrada en (cx, cy) centradas; k = tamaño del cuadrito."""
    kr = lambda D: np.kron(D, np.ones((k, k), bool))
    M = P.pon(kr(texto(FIERA)), cx, cy)
    P.tono(M, oscuro)
    O = P.pon(kr(texto(FIERA, "o")), cx, cy)
    if G is not None:
        P.luz(G, O, "lavaLuz", surco=-2)
    else:
        P.mat(O, ojos, 1.5)
    P.mat(P.pon(kr(texto(FIERA, "v")), cx, cy), "hueso", 0.5)
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    P.tono(S & ~M & ~O, 0.9)


def disco(sem, R, g, mat):
    """Disco en el plano x-y (centro en el origen), de grueso g hacia +z."""
    L = Z(-R - 1, R + 1, -R - 1, R + 1, 0, g + 1, sem)
    a, b = int(round(R * 0.92)), int(round(R * 0.42))
    c = int(round(R * 0.7))
    L.cj(-R, -b, 0, R, b, g, mat), L.cj(-b, -R, 0, b, R, g, mat), L.cj(-c, -c, 0, c, c, g, mat)
    return L


def restos():
    """Rueda rota, escudo redondo de bronce con cara de fiera, casco abollado y tablas, medio enterrados."""
    r = np.random.default_rng(371)
    Rd = cambia(rueda(372, True), miel=("astil", 0.5))
    partes = [P_(Rd, (-16, 10, 3), (-24, 12, 8), (-16, 10, 3))]
    # el escudo: disco de bronce con borde y botón, recargado
    E = disco(373, 13, 3, "bronce")
    E.cj(-3, -3, -1, 3, 3, 0, "bronce", 1.0)
    P = E.piel("frente")
    a, b = np.indices(P.n)
    d = np.hypot(a - P.c0[0] + 0.5, b - P.c0[1] + 0.5)
    P.tono(P.ok, np.where(d > 10.5, -1.6, np.where(d > 9.5, 1.0, 0.0)).astype(np.float32))
    cara_fiera(P, 0, 0, 1)
    P.mat(P.ok & (d > 10.5) & (ruido3((P.n[0], P.n[1], 1), (5, 5, 1), 9)[:, :, 0] > 0.62), "cardenillo", 0.5)
    Pa = E.piel("atras")
    Pa.tono(Pa.ok, -2.0)
    partes.append(P_(E, (10, 10, 2), (38, -18, 6), (10, 10, 2)))
    # el casco abollado
    C = Z(-7, 7, 0, 13, -7, 7, 374)
    C.cj(-6, 0, -6, 6, 6, 6, "bronce", -1.0), C.cj(-5, 6, -5, 5, 10, 5, "bronce", -0.5), C.cj(-1, 10, -4, 1, 12, 5, "bronce", 0.8)
    C.quita(2, 7, -6, 6, 10, -3)   # la abolladura
    Pc = C.piel("frente")
    Pc.tono(Pc.rect(-4, 2, 4, 5), -4.0)     # la rendija de los ojos
    Pc.mat(Pc.rect(-1, 0, 1, 5), "bronce", 1.0)
    moteado(C, C.r, ("bronce",), 2, 0.5)
    X, Y, Zz = C.xyz()
    q = sel(C, "bronce") & (ruido3(C.m.shape, (4, 4, 4), 3) > 0.68)
    C.m[q] = NUM["cardenillo"]
    partes.append(P_(C.sin_piso(), (-4, -2, -14), (10, 30, -14), (-4, 0, -14)))
    # tablas
    T1 = Z(-14, 14, 0, 2, -2, 2, 375)
    T1.cj(-14, 0, -2, 14, 2, 2, "astil"), T1.quita(10, 0, -2, 14, 2, 0)
    veta(T1, T1.r, "astil", 0, 1.0)
    partes += [P_(T1, (16, 0, -19), (0, 20, 0), (16, 0, -19))]
    M = monton(376, [(24, 17, 2)])
    partes.append(P_(M, (-2, 0, 4)))
    return partes


def lanza(sem, largo, tela=False):
    """Lanza de tamaño normal: asta de 2 de grueso y punta de hierro en hoja (sin travesaño: nada que parezca cruz)."""
    L = Z(-2, 2, -6, largo + 1, -1, 1, sem)
    L.cj(-1, -6, -1, 1, largo - 12, 1, "astil")
    veta(L, L.r, "astil", 1, 0.8)
    L.cj(-1, largo - 15, -1, 1, largo - 12, 1, "cuero", 0.5)
    L.cj(-2, largo - 12, -1, 2, largo - 5, 1, "hierro", 0.5), L.cj(-1, largo - 5, -1, 1, largo, 1, "hierro", 1.5)
    X, Y, Zz = L.xyz()
    L.t[sel(L, "hierro") & (X >= 0)] -= 1.2
    q = sel(L, "hierro") & (L.r.random(L.m.shape) < 0.25)
    L.m[q] = NUM["oxido"]
    return L.sin("abajo")


def estacas():
    """Lanzas clavadas chuecas, en abanico (ninguna se cruza con otra), una con un jirón de tela roja."""
    partes = []
    datos = [((-13, 0, 6), (13, 0, 11), 60, 381), ((-4, 0, -8), (-15, 0, 3), 68, 382), ((6, 0, 7), (14, 0, -6), 65, 383), ((13, 0, -5), (-9, 0, -11), 56, 384)]
    for base, giro, largo, sem in datos:
        partes.append(P_(lanza(sem, largo), base, giro, base))
    # el jirón: cuelga derecho desde cerca de la punta de la segunda
    base, giro, largo, _ = datos[1]
    p = girado((base[0], base[1] + largo - 16, base[2]), np.array(base, float), giro)
    T = Z(0, 12, -22, 2, 0, 1, 385)
    T.lam(2, 0, [(0, -4, 10, 1, 0.5), (0, -14, 7, -4, 0.0), (2, -21, 5, -14, -0.8), (8, -9, 10, -4, -0.5)], "telaR")
    X, Y, Zz = T.xyz()
    s = sel(T, "telaR")
    T.t[s] += np.broadcast_to(np.where(X % 4 == 0, -1.0, 0.0) + 0 * Y + 0 * Zz, T.m.shape)[s]
    partes.append(P_(T, (p[0] + 1, p[1], p[2])))
    M = monton(386, [(21, 18, 2), (9, 7, 4)])
    partes.append(P_(M, (0, 0, 0)))
    return partes





def mata_ceniza():
    """Paja quemada, peinada por el viento: todas las hojas se ladean hacia el mismo lado, cada una de su alto."""
    W, H = 28, 17
    c = W // 2
    L = N.Lz(W, H, W, (-W / 2, 0, -W / 2), semilla=391)
    r = np.random.default_rng(391)
    for eje, k, hojas in ((2, c, ((-10, 7), (-7, 12), (-3, 9), (-1, 16), (3, 11), (6, 6))), (0, c - 1, ((-9, 10), (-5, 14), (-1, 8), (3, 12)))):
        M, T = np.zeros((W, H), bool), np.zeros((W, H), np.float32)
        for a, h in hojas:
            tono, y0 = float(r.choice([-0.6, 0.2, 0.9])), 0
            for corre_, hasta in ((0, 0.42), (1, 0.68), (3, 0.88), (5, 1.0)):  # cada tramo, más ladeado
                y1 = max(y0 + 1, round(h * hasta))
                q = np.s_[c + a + corre_:c + a + corre_ + 2, max(0, y0 - 1):y1]
                M[q] = True
                T[q] = tono - 2.2 + 5.2 * np.arange(max(0, y0 - 1), y1)[None, :] / H
                y0 = y1
        N.carta(L, eje, k, M, "paja", T)
    return [P_(L)]


def flor_brasa():
    """Flores de tallo negro, tres pétalos rojos en copa (desiguales) y corazón encendido."""
    partes = []
    for k, (x, z, y, alt, hoja_) in enumerate(((-4, -3, 9, (5, 7, 6), (-9, 2, -4, 5)), (4, 4, 12, (7, 5, 6), None))):
        L = Z(-11, 11, 0, 24, -11, 11, 395 + k)
        L.lam(2, z, [(x, 0, x + 1, y, -0.5)], "costra")
        if hoja_:
            L.lam(2, z, [(hoja_[0], hoja_[1], hoja_[2], hoja_[3], 1.0)], "costra")
        atras, iz, de = alt
        L.lam(2, z + 3, [(x - 3, y, x + 4, y + atras, 0.6)], "telaR")
        L.lam(0, x - 4, [(z - 3, y, z + 3, y + iz - 1, 1.2)], "telaR")
        L.lam(0, x + 4, [(z - 3, y, z + 3, y + de - 1, 0.9)], "telaR")
        L.lam(2, z - 2, [(x - 2, y, x + 3, y + 3, 0)], "lavaLuz")
        if k == 0:
            L.lam(1, y + 2, [(x - 2, z - 2, x + 3, z + 2, 0)], "lavaLuz")
        s = sel(L, "telaR")
        sol = L.m > 0
        L.t[s & ~correr(sol, 1, 1)] += 2.0      # el canto de cada pétalo, claro
        partes.append(P_(L.sin_piso()))
    return partes



def huesitos():
    """Dos costillas curvas que asoman y un hueso largo."""
    L = Z(-12, 12, 0, 8, -8, 8, 398)
    for z, x in ((-4, -12), (3, -10)):
        L.lam(2, z, [(x, 0, x + 3, 5, -0.8), (x + 3, 4, x + 9, 7, 0.8)], "hueso")
    L.cj(7, 0, -5, 10, 2, 5, "hueso", 0.0), L.cj(6, 0, -8, 12, 3, -5, "hueso", 0.8), L.cj(7, 0, 5, 12, 2, 7, "hueso", 0.8)
    moteado(L, L.r, ("hueso",), 2, 0.5)
    s = sel(L, "hueso")
    L.t[s] -= 2.0
    return [P_(L.sin_piso())]


def costra(tipo):
    """Placa de costra negra que flota en la lava: y = 0 es la superficie de la lava y la cara de arriba, plana, queda a y = 0.85."""
    if tipo == "A":
        cajas, sem = [(-22, -12, 18, 14), (-16, -18, 22, 8), (-8, -18, 12, 18)], 401
    else:
        cajas, sem = [(-32, -18, 26, 22), (-24, -28, 32, 12), (-12, -28, 18, 28), (-28, -8, 32, 20)], 411
    x0, z0 = min(c[0] for c in cajas), min(c[1] for c in cajas)
    x1, z1 = max(c[2] for c in cajas), max(c[3] for c in cajas)
    L = Z(x0 - 1, x1 + 1, 0, 7, z0 - 1, z1 + 1, sem, dy=-0.2)
    r = L.r
    for a, b, c, d in cajas:
        L.cj(a, 0, b, c, 7, d, "costra", 0.8)
    X, Y, Zz = L.xyz()
    s = sel(L, "costra")
    sol = L.m > 0
    orilla = s & ~(correr(sol, 0, 1) & correr(sol, 0, -1) & correr(sol, 2, 1) & correr(sol, 2, -1))
    q = orilla & (Y < 3)      # la orilla, al rojo vivo junto a la lava
    L.m[q] = NUM["rojoVivo"]
    L.t[q] = np.broadcast_to(2.5 - Y * 1.6 + 0 * X + 0 * Zz, L.m.shape)[q] + r.choice([-1, 0, 0, 1.5], int(q.sum()))
    # arriba: placas cuarteadas, con brasa en algunas rajas
    P = L.piel("arriba")
    na, nb = P.n
    v = ruido3((na, nb, 1), (9, 9, 1), sem + 3)[:, :, 0]
    celda = np.floor(v * 7).astype(int)
    raja = (celda != np.roll(celda, 1, 0)) | (celda != np.roll(celda, 1, 1))
    g = gordo(r, P.n, 2)
    P.tono(P.ok, (np.where(g > 0.8, 0.8, np.where(g < 0.15, -0.8, 0)) + celda % 3 * 0.5 - 0.3).astype(np.float32))
    P.tono(raja, -2.0)
    P.tono(np.roll(raja, -1, 1) & ~raja, 0.9)
    P.mat(raja & (ruido3((na, nb, 1), (14, 14, 1), sem + 4)[:, :, 0] > 0.6), "rojoVivo", (r.random(P.n) * 2.5 - 0.5).astype(np.float32))
    borde = P.ok & ~(np.roll(P.ok, 1, 0) & np.roll(P.ok, -1, 0) & np.roll(P.ok, 1, 1) & np.roll(P.ok, -1, 1))
    P.tono(borde, 1.0)
    # el resplandor: lámina de luz a ras de la lava, 2 cubitos más ancha que la placa
    Gl = Z(x0 - 3, x1 + 3, 0, 1, z0 - 3, z1 + 3, sem + 1, dy=-0.6)
    for a, b, c, d in cajas:
        Gl.cj(a - 2, 0, b - 2, c + 2, 1, d + 2, "lavaLuz")
    Gl.sin("abajo", "frente", "atras", "der", "izq")
    return [P_(L.sin("abajo")), P_(Gl)]



def laja():
    """Sendero de losas viejas medio enterradas en ceniza. A lo largo de X; una cada 9 studs (traslapan 1).
    El cuarto de stud de la izquierda va un pelo más bajo: queda debajo de la losa vecina y no parpadea."""
    partes = []
    # (x0, z0, x1, z1, tono): tres hiladas trabadas que llegan a los dos extremos
    losas = [(-40, -16, -27, 1, 0), (-40, 3, -30, 16, -1), (-25, -17, -9, -2, 1), (-28, 1, -11, 15, 0.3), (-7, -15, 8, 0, -0.5),
             (-9, 2, 5, 17, 1), (10, -17, 25, -2, 0.5), (7, 1, 21, 15, -0.5), (27, -14, 40, 2, 1), (23, 4, 40, 17, 0)]
    losas = [l for l in losas if l[3] - l[1] > 4]
    for k, (a0, a1, dy) in enumerate(((-40, -32, -0.2), (-32, 40, 0.0))):
        # el fondo (junta oscura y ceniza suelta) va en su propio lienzo: así las losas no lo parten en pedacitos
        F = Z(-40, 40, 0, 1, -24, 24, 423 + k, dy=dy)
        F.veo = np.full(F.m.shape, N.bits("arriba"), np.uint8)
        for x0, z0, x1, z1, mat, t in ((-40, -18, 40, 18, "losa", -4.0), (-4, -23, 26, -18, "ceniza", -0.8), (-26, 18, -8, 23, "ceniza", -0.6)):
            if min(x1, a1) > max(x0, a0):
                F.cj(max(x0, a0), 0, z0, min(x1, a1), 1, z1, mat, t)
        P = F.piel("arriba")
        g = gordo(np.random.default_rng(421), P.n, 2)
        P.tono(P.ok, np.where(g > 0.8, 0.8, np.where(g < 0.2, -0.8, 0)).astype(np.float32))
        L = Z(-40, 40, 0, 2, -24, 24, 421 + k, dy=dy)
        r = np.random.default_rng(421)
        for x0, z0, x1, z1, t in losas:
            if min(x1, a1) > max(x0, a0):
                L.cj(max(x0, a0), 0, z0, min(x1, a1), 2, z1, "losa", t)
        L.sin("abajo")
        P = L.piel("arriba")
        piedra = P.mats("losa")
        g = gordo(r, P.n, 3)
        P.tono(piedra, np.where(g > 0.82, 0.8, np.where(g < 0.18, -1.0, 0)).astype(np.float32))
        P.tono(piedra & ~(np.roll(piedra, -1, 1)), 1.0)       # canto gastado
        P.tono(piedra & ~(np.roll(piedra, 1, 0)), -1.2)
        for x, z, n in ((-30, -10, 7), (-20, 6, 9), (2, -9, 8), (-2, 8, 6), (18, -12, 7), (32, 9, 8)):
            if a0 <= x < a1:
                grieta(P, r, x, z, n, 0.6, 0.8, -2.0, 0)
        P.mat(piedra & (ruido3((P.n[0], P.n[1], 1), (6, 6, 1), 7)[:, :, 0] > 0.76), "ceniza", -0.8)   # ceniza que les cayó encima
        partes += [P_(F), P_(L)]
    return partes


# ═════════════ 3. LOS FORTINES ═════════════
BAJO = 34    # cuánto bajan las murallas del piso del patio (4.25 studs)


def acabar_fuerte(L, r, lados=CUATRO, tapa=True, grietas=3):
    for lado in lados:
        P = L.piel(lado)
        sillares2(P, r)
        quemado(P, r)
        for _ in range(grietas if lado in ("frente", "atras") else 1):
            grieta(P, r, int(r.integers(-P.c0[0] + 6, P.n[0] - P.c0[0] - 6)), int(r.integers(20, max(21, P.n[1] - P.c0[1] - 8))), int(r.integers(10, 26)), 0.0, -1.0, -2.6, 1)
    if tapa:
        sillares2(L.piel("arriba"), r, (12, 16), (12, 22), fuerza=0.8)


def remate_bronce(L, y0, y1):
    """Lo de arriba de las almenas, forrado de bronce viejo con cardenillo."""
    X, Y, Zz = L.xyz()
    q = sel(L, "sillarN", "sillarV") & (Y >= y0) & (Y < y1)
    L.m[np.broadcast_to(q, L.m.shape)] = NUM["bronce"]
    t = np.where(Y == y0, -2.0, np.where(Y == y1 - 1, 0.3, -0.3)) + np.where((X + Zz) % 6 == 0, 1.0, 0) + 0 * X
    L.t[q] = np.broadcast_to(t, L.m.shape)[q]
    v = q & np.broadcast_to(ruido3(L.m.shape, (6, 3, 6), 17) > 0.66, L.m.shape)
    L.m[v] = NUM["cardenillo"]


def aspillera(L, G, lado, x, y, w=3, h=16):
    """Ventana angosta con luz naranja, con su marco oscuro pintado."""
    x, w = x - 1, w + 2
    P = L.piel(lado)
    P.tono(P.rect(x - 2, y - 2, x + w + 2, y + h + 3), -1.4)
    P.tono(P.rect(x - 2, y + h + 1, x + w + 2, y + h + 3), 2.2)   # dintel claro
    P.luz(G, P.rect(x, y, x + w, y + h), "lavaLuz", surco=-2.6)


def fuerte_muro():
    L = Z(-56, 56, -BAJO, 106, -17, 17, 501)
    r = L.r
    G = L.gemelo(0.3)
    L.cj(-56, -BAJO, -12, 56, 80, 12, "sillarN")
    L.cj(-56, 80, -14, 56, 86, 14, "sillarN", 0.4)   # cornisa
    for x0, x1 in ((-56, -45), (-31, -7), (7, 31), (45, 56)):   # almenas anchas; en los extremos, medias: embonan con la de junto
        L.cj(x0, 86, -14, x1, 104, 14, "sillarN")
    L.cj(-12, -BAJO, -17, 12, 46, -12, "sillarN", -0.3), L.cj(-9, 46, -15, 9, 58, -12, "sillarN", 0.2)   # contrafuerte por fuera
    L.muerde(L.b(-31, 86, -14, 31, 104, 14), 3, (3, 6), 1, 1.0)   # gastadas
    L.quita(45, 98, -14, 56, 104, 2), L.quita(-22, 96, 4, -7, 104, 14)
    acabar_fuerte(L, r)
    remate_bronce(L, 101, 104)
    aspillera(L, G, "frente", -34, 34), aspillera(L, G, "atras", -34, 34), aspillera(L, G, "frente", 30, 34), aspillera(L, G, "atras", 30, 34)
    Pa = L.piel("atras")
    T = np.zeros(Pa.n, np.float32)
    T[:, BAJO:BAJO + 6] = np.linspace(-1.6, -0.2, 6)[None, :]   # mugre junto al piso del patio
    Pa.tono(Pa.ok, T)
    return [P_(L.sin("abajo")), P_(G)]


def fuerte_roto():
    """El mismo muro reventado: en medio (x de −3 a 3 studs) sólo mide 1.75 de alto; por ahí se entra brincando."""
    L = Z(-56, 56, -BAJO, 74, -18, 18, 511)
    r = L.r
    for x0, x1, alto in ((-56, -42, 72), (-42, -33, 54), (-33, -24, 34), (-24, 24, 14), (24, 31, 28), (31, 43, 50), (43, 56, 72)):
        L.cj(x0, -BAJO, -12, x1, alto, 12, "sillarN")
    L.cj(-56, 60, -14, -44, 66, 14, "sillarN", 0.4), L.cj(46, 60, -14, 56, 66, 14, "sillarN", 0.4)   # lo que queda de la cornisa
    L.quita(-42, 44, 4, -33, 54, 12), L.quita(31, 40, -12, 37, 50, -4)
    # sillares caídos: por dentro (+z) sobre el piso del patio; por fuera (−z) un montón que baja hasta el fondo
    L.cj(-40, 0, 12, -28, 8, 18, "sillarN", 0.5), L.cj(27, 0, 12, 41, 7, 17, "sillarV", 0.3), L.cj(30, 7, 12, 38, 12, 16, "sillarN", 0.6)
    L.cj(-38, -BAJO, -18, -24, 6, -12, "sillarN", 0.3), L.cj(-34, 6, -16, -27, 12, -12, "sillarV", 0.2), L.cj(25, -BAJO, -17, 36, 9, -12, "sillarN", 0.5)
    acabar_fuerte(L, r, grietas=4)
    P = L.piel("arriba")
    P.tono(P.rect(-24, -12, 24, 12), -0.8)
    ceniza_top(L, r, ("sillarN", "sillarV"), 0.6, 9)
    return [P_(L.sin("abajo"))]


def fuerte_puerta():
    """Portón abierto: hueco libre de 10 × 12 studs (x de −5 a 5, y de 0 a 12), piso a y = 0."""
    L = Z(-80, 80, -BAJO, 146, -24, 24, 521)
    r = L.r
    G = L.gemelo(0.3)
    for s in (-1, 1):   # torretas macizas
        x0, x1 = (40, 80) if s > 0 else (-80, -40)
        L.cj(x0, -BAJO, -20, x1, 122, 20, "sillarN")
        L.cj(x0, 122, -24, x1, 130, 24, "sillarN", 0.4)
        for a0, a1 in ((x0, x0 + 14), (x1 - 14, x1)):
            L.cj(a0, 130, -24, a1, 144, -8, "sillarN"), L.cj(a0, 130, 8, a1, 144, 24, "sillarN")
    L.cj(-40, -BAJO, -20, 40, 0, 20, "sillarN", -0.3)   # el umbral: su cara de arriba es el piso, a y = 0
    L.cj(-40, 104, -14, 40, 126, 14, "sillarN")      # el dintel
    for x0, x1 in ((-40, -28), (-12, 12), (28, 40)):
        L.cj(x0, 126, -14, x1, 136, 14, "sillarN")
    L.muerde(L.b(40, 130, -24, 80, 144, 24), 2, (3, 6), 2, 1.0), L.muerde(L.b(-80, 130, -24, -40, 144, 24), 2, (3, 6), 3, 1.0)
    acabar_fuerte(L, r)
    remate_bronce(L, 141, 144), remate_bronce(L, 133, 136)
    # la cara de fiera, de bronce, sobre el dintel por fuera; ojos de luz
    L.cj(-15, 100, -18, 15, 128, -14, "bronce", -0.5)
    L.cj(-15, 128, -18, -9, 133, -14, "bronce", 0.3), L.cj(9, 128, -18, 15, 133, -14, "bronce", 0.3)   # orejas
    P = L.piel("frente", L.b(-15, 100, -18, 15, 134, -14))
    moteado(L, r, ("bronce",), 2, 0.4)
    cara_fiera(P, 0, 113, 2, G)
    aspillera(L, G, "frente", -62, 60), aspillera(L, G, "frente", 59, 60), aspillera(L, G, "atras", -62, 60), aspillera(L, G, "atras", 59, 60)
    # la reja levantada: sólo asoman los picos
    Rj = Z(-40, 40, 94, 105, -1, 1, 522)
    Rj.lam(2, 0, [(-40, 101, 40, 104, -0.5)] + [(x, 97, x + 5, 101, 0.3) for x in range(-36, 36, 13)] + [(x + 1, 96, x + 4, 97, 1.5) for x in range(-36, 36, 13)], "hierro")
    # por dentro del arco, una luz cálida pintada: sube desde el piso y baja desde el dintel
    for lado, caja_ in (("der", L.b(-80, 0, -18, -40, 104, 18)), ("izq", L.b(40, 0, -18, 80, 104, 18)), ("abajo", L.b(-40, 104, -12, 40, 126, 12))):
        P = L.piel(lado, caja_)
        a, b = np.indices(P.n)
        T = np.zeros(P.n, np.float32)
        if lado == "abajo":
            T += 2.0 - np.abs(a + 0.5 - P.c0[0]) / 14.0
        else:
            y = b - P.c0[1]
            x = a - P.c0[0]
            T += 4.0 - y / 20.0 - np.abs(x + 0.5) / 12.0
        g = gordo(r, P.n, 4)
        T += np.where(g > 0.75, 0.8, np.where(g < 0.25, -0.8, 0)) - np.where((b % 10 == 0), 1.6, 0)
        P.mat(P.ok, "calor", T.astype(np.float32))
    P = L.piel("frente", L.b(-80, 0, -20, 80, 104, 20))
    a, b = np.indices(P.n)
    x, y = a - P.c0[0], b - P.c0[1]
    jamba = P.ok & (y >= 0) & (((x >= -44) & (x < -40)) | ((x >= 40) & (x < 44)))
    P.mat(jamba, "calor", (3.6 - y / 30.0 - np.where((x == -44) | (x == 43), 1.6, 0) - np.where(b % 10 == 0, 1.6, 0)).astype(np.float32))
    P = L.piel("frente", L.b(-40, 104, -14, 40, 126, 14))
    a, b = np.indices(P.n)
    y = b - P.c0[1]
    P.mat(P.ok & (y >= 104) & (y < 108), "calor", (2.6 - (y - 104) * 0.5 + 0 * a).astype(np.float32))
    for lado, caja_, xz in (("der", L.b(-80, 0, -18, -40, 104, 18), -3), ("izq", L.b(40, 0, -18, 80, 104, 18), -3)):
        P = L.piel(lado, caja_)
        P.luz(G, P.rect(xz, 52, xz + 6, 68), "lavaAma", surco=0)
    Pp = L.piel("arriba", L.b(-40, -BAJO, -20, 40, 0, 20))   # losas del paso, con el reflejo tibio en medio
    Pp.tono(Pp.ok, 0.8)
    a, b = np.indices(Pp.n)
    Pp.mat(Pp.ok & (((a - Pp.c0[0] + 0.5) / 34.0) ** 2 + ((b - Pp.c0[1] + 0.5) / 18.0) ** 2 < 1) & (gordo(r, Pp.n, 3) > 0.35), "calor", -1.0)
    return [P_(L.sin("abajo")), P_(G), P_(Rj)]


def fuerte_torre():
    """La torre de la esquina: maciza, corona de almenas, brasero grande encendido y ventanas angostas con luz."""
    L = Z(-52, 52, -BAJO, 202, -52, 52, 531)
    r = L.r
    G = L.gemelo(0.3)
    L.cj(-44, -BAJO, -44, 44, 150, 44, "sillarN")
    L.cj(-48, -BAJO, -48, 48, 8, 48, "sillarN", -0.4)     # zócalo
    L.cj(-48, 150, -48, 48, 158, 48, "sillarN", 0.3)
    L.cj(-52, 158, -52, 52, 176, 52, "sillarN", 0.0)
    for sx in (-1, 1):
        for sz in (-1, 1):    # almenas de esquina
            L.cj(min(sx * 52, sx * 34), 176, min(sz * 52, sz * 34), max(sx * 52, sx * 34), 190, max(sz * 52, sz * 34), "sillarN")
    for a0, a1 in ((-12, 12),):   # y una en medio de cada lado
        L.cj(a0, 176, -52, a1, 188, -42, "sillarN"), L.cj(a0, 176, 42, a1, 188, 52, "sillarN")
        L.cj(-52, 176, a0, -42, 188, a1, "sillarN"), L.cj(42, 176, a0, 52, 188, a1, "sillarN")
    L.quita(34, 182, -52, 52, 190, -40), L.quita(-52, 184, 36, -44, 190, 52)   # mordidas
    L.quita(-44, 120, -44, -36, 150, -38)
    acabar_fuerte(L, r, grietas=4)
    remate_bronce(L, 187, 190)
    X, Y, Zz = L.xyz()
    q = sel(L, "sillarN", "sillarV") & (Y >= 158) & (Y < 162)     # banda de bronce bajo la corona
    L.m[np.broadcast_to(q, L.m.shape)] = NUM["bronce"]
    L.t[q] = np.broadcast_to(np.where((X + Zz) % 8 < 2, 1.5, -1.0) + 0 * Y, L.m.shape)[q]
    for lado in CUATRO:
        aspillera(L, G, lado, -2, 52, 4, 20), aspillera(L, G, lado, -24, 108, 3, 16), aspillera(L, G, lado, 21, 108, 3, 16)
    # el brasero: copa de bronce y fuego de luz en escalones
    L.cj(-14, 176, -14, 14, 182, 14, "bronce", -1.0), L.cj(-20, 182, -20, 20, 188, 20, "bronce", 0.0)
    L.cj(-15, 188, -15, 15, 189, 15, "lavaLuz")
    for b in ((-20, 188, -20, 20, 192, -16), (-20, 188, 16, 20, 192, 20), (-20, 188, -16, -16, 192, 16), (16, 188, -16, 20, 192, 16)):   # el borde de la copa
        L.cj(*b, "bronce", 0.2)
    for x, z, a, alto, m in ((-10, -8, 4, 197, "lavaLuz"), (9, -7, 3, 194, "lavaLuz"), (-8, 8, 3, 195, "lavaLuz"), (8, 9, 4, 198, "lavaLuz"), (0, 0, 5, 196, "lavaLuz")):
        L.cj(x - a, 189, z - a, x + a, alto, z + a, m)        # lenguas separadas, cada una con su punta
        L.cj(x - 1, alto, z - 1, x + 2, alto + (4 if a == 5 else 3), z + 2, "lavaAma" if a >= 4 else m)
    return [P_(L.sin("abajo")), P_(G)]


LLAMA = ["......#......",
         ".....##......",
         ".....###.....",
         "....####.....",
         "...#####..#..",
         "...######.#..",
         "..#########..",
         ".##########..",
         ".###########.",
         ".####.######.",
         ".###...#####.",
         ".###...####..",
         "..###..###...",
         "...######....",
         ".....##......"]
GARRA = ["...#....#....#",
         "..##...##...##",
         "..##...##...##",
         ".##...##...##.",
         ".##...##...##.",
         ".##...##...##.",
         "##...##...##..",
         "##...##...##..",
         "##...##...#...",
         "#....##...#...",
         "#....#........",
         ".....#........"]



def pendon(tela, dibujo, sem):
    """Estandarte de tela rasgada. Origen: el punto de arriba, en medio; espalda en z = 0; baja hacia −Y."""
    L = Z(-18, 18, -80, 0, -4, 0, sem)
    r = L.r
    L.cj(-18, -5, -4, 18, 0, 0, "bronce")
    L.lam(2, -2, [(-15, -60, 15, -5, 0.0), (-15, -78, -7, -60, -0.5), (-3, -80, 6, -60, -0.6), (10, -70, 15, -60, -0.4)], tela)
    X, Y, Zz = L.xyz()
    s = sel(L, "bronce")
    L.t[s] += np.broadcast_to(np.where((X < -15) | (X >= 15), 1.6, np.where((X + 40) % 7 == 0, -1.5, 0.0)) + np.where(Y == -1, 0.8, np.where(Y == -5, -1.5, 0)) + 0 * Zz, L.m.shape)[s]
    s = sel(L, tela)
    g = gordo(r, L.m.shape, 3)
    t = np.where(g > 0.8, 0.7, np.where(g < 0.2, -0.7, 0)) + np.where((X + 40) % 9 == 0, -1.2, 0) + (Y + 40) / 50.0
    L.t[s] += np.broadcast_to(t, L.m.shape)[s]
    cen = s & ((Y >= -10) | (X < -12) | (X >= 12)) & (Y >= -60)     # cenefa oscura
    L.t[cen] -= 1.8
    fil = s & (((Y >= -13) & (Y < -11)) | (((X == -11) | (X == 10)) & (Y >= -55) & (Y < -13)) | ((Y >= -57) & (Y < -55) & (X >= -11) & (X < 11)))
    L.m[np.broadcast_to(fil, L.m.shape)] = NUM["bronce"]     # ribete dorado
    P = L.piel("frente", L.b(-18, -80, -2, 18, -5, -1))
    P.tono(P.rect(9, -38, 12, -32), -4.0), P.tono(P.rect(-10, -52, -7, -47), -4.0)     # rasgaduras
    D = texto(dibujo)
    D = np.kron(D, np.ones((1, 1), bool))
    P.mat(P.pon(D, 0, -32), "plumaH", 1.0, sobre=(tela,))
    return [P_(L)]


# ═════════════ el modelo ═════════════
TOPES = dict(CenizaA=110, CenizaB=110, CenizaC=110, CenizaD=70, PenaA=160, PenaB=160, PenaC=90, BrasaA=120, BrasaB=120, BrasaC=75,
             FlechaA=230, FlechaB=220, ArbolBrasa=520, BasaltoA=170, BasaltoB=120, BasaltoC=260, Fumarola=90, Restos=230, Estacas=170, MataCeniza=200, FlorBrasa=56,
             Huesitos=60, CostraA=80, CostraB=110, Laja=150, FuerteMuro=260, FuerteRoto=260, FuertePuerta=420, FuerteTorre=520, PendonRojo=60, PendonAzul=60)
PIEZAS = {"CenizaA": lambda: orilla_ceniza("A"), "CenizaB": lambda: orilla_ceniza("B"), "CenizaC": lambda: orilla_ceniza("C"), "CenizaD": lambda: orilla_ceniza("D"),
          "PenaA": lambda: orilla_pena("A"), "PenaB": lambda: orilla_pena("B"), "PenaC": lambda: orilla_pena("C"),
          "BrasaA": lambda: orilla_brasa("A"), "BrasaB": lambda: orilla_brasa("B"), "BrasaC": lambda: orilla_brasa("C"),
          "FlechaA": flecha_a, "FlechaB": flecha_b, "ArbolBrasa": arbol_brasa, "BasaltoA": lambda: basalto("A"), "BasaltoB": lambda: basalto("B"), "BasaltoC": lambda: basalto("C"),
          "Fumarola": fumarola, "Restos": restos, "Estacas": estacas, "MataCeniza": mata_ceniza, "FlorBrasa": flor_brasa, "Huesitos": huesitos,
          "CostraA": lambda: costra("A"), "CostraB": lambda: costra("B"), "Laja": laja,
          "FuerteMuro": fuerte_muro, "FuerteRoto": fuerte_roto, "FuertePuerta": fuerte_puerta, "FuerteTorre": fuerte_torre,
          "PendonRojo": lambda: pendon("telaR", LLAMA, 541), "PendonAzul": lambda: pendon("telaA", GARRA, 542)}


def hacer(carpeta="sal", solo=None):
    M = Mod("Roja")
    for n, f in PIEZAS.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²")
    resumen(ficha, TOPES)
    return ficha


if __name__ == "__main__":
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    solo = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    hacer(carpeta, solo)
