"""La Cima del Dragón Dormido: la arena del Dragón de Jade (patio de templo sobre las nubes, de noche) y su entrada (el campanario de la selva).
Un modelo: `Cima`.

Uso: cima.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Cima.glb/.json con todo)
Con lista de piezas escribe en sal/Cima_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.
Cada pieza trae su tamaño de cubito (`k`): 2 = cubitos de 1/4 de stud (muros, techos, árboles), 1.5 y 1 para lo que se ve de cerca, 4 para lo lejano.
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py, fundicion.py y nido.py; jade y dibujos del Dragón."""
import sys
import math
from fundicion import *
import nido as ND
import dragon as DR      # jade, jadeClaro, tela, hueso y sus dibujos (nube, perla, garra)

# ───────────── materiales: lo que queda detrás del dragón es rojo, naranja o claro ─────────────
material("laca", Material(["#2A0709", "#480D0E", "#6C1512", "#8F1E16", "#B02A1B", "#C93E26", "#DD5A36", "#EC7D50", "#F6A377"], 4, 0.04, 0.55, 0.5, 1.1))
material("lacaO", Material(["#1E060C", "#340A12", "#4E1018", "#6A181D", "#862222", "#A0312A", "#B84636"], 3, 0.04, 0.6, 0.5, 1.0))
material("lacaN", Material(["#4A1206", "#74200A", "#9E300E", "#C44514", "#E05E1C", "#F07C30", "#F89E52", "#FCC07E"], 4, 0.04, 0.55, 0.5, 1.1))
material("maderaV", Material(["#2A1810", "#43281A", "#5E3B26", "#7B5134", "#986A46", "#B4865C", "#CDA378", "#E2C198"], 4, 0, 0.9, 0.6, 0.9))
material("cal", Material(["#4D4437", "#6E6352", "#8E836E", "#ACA189", "#C6BBA1", "#DAD0B7", "#E9E1CB", "#F4EEDC", "#FCF9EC"], 6, 0, 0.95, 0.5, 0.8))
material("adobe", Material(["#3A1E12", "#5A2E1A", "#7C4224", "#9C5A30", "#B87642", "#CF945A", "#E2B47A"], 3, 0, 1.0, 0.7, 0.9))
material("zocalo", Material(["#1C2523", "#2A3734", "#3B4C47", "#4E625B", "#647A71", "#7C9288", "#97ABA0", "#B4C5BA", "#D2DED4"], 4, 0, 0.9, 0.8, 1.0))
material("zocaloC", Material(["#25302D", "#35443F", "#485A54", "#5D726A", "#758B82", "#8FA59A", "#ABBFB3", "#C8D8CC", "#E2ECE2"], 4, 0, 0.9, 0.8, 1.0))
material("tejaJ", Material(["#0C342B", "#134A3D", "#1D6452", "#2A8068", "#3E9C80", "#5AB698", "#7DCDB0", "#A5E1C8", "#CDF2E0"], 4, 0.06, 0.45, 0.5, 1.1))
material("bronceV", Material(["#1F3329", "#2D4A3A", "#40644C", "#568060", "#709C78", "#8FB693", "#B1CFB0", "#D3E6CE", "#EDF6E6"], 4, 0.12, 0.5, 0.6, 1.2))
material("bronceC", Material(["#2E1C0C", "#4A2F14", "#6B461E", "#8C602B", "#AB7C3C", "#C59A55", "#DAB877", "#EBD49C"], 4, 0.2, 0.45, 0.5, 1.1))
material("arce", Material(["#4A0C0A", "#74140C", "#A0200E", "#C83212", "#E64C16", "#F56E1E", "#FF9432", "#FFB95A", "#FFDB8C"], 4, 0, 0.9, 0.5, 0.8))
material("hiedraR", Material(["#33080F", "#560E18", "#7E171D", "#A62622", "#C83F26", "#E06230", "#F08C4A"], 3, 0, 0.9, 0.5, 0.7))
material("pizarraC", Material(["#292E30", "#383F41", "#495154", "#5B6567", "#6F7A7B", "#858F8F", "#9DA6A4", "#B6BDBA", "#CFD4D0"], 4, 0, 0.85, 0.7, 0.9))
material("telaC", Material(["#170828", "#26103F", "#391A5C", "#4E267A", "#673698", "#824CB2", "#A06CCB", "#BF93E0"], 3, 0, 0.95, 0.45, 0.6))
material("rocaA", Material(["#1A2133", "#273148", "#37445E", "#4A5976", "#61728F", "#7D8EA8", "#9EACC2", "#C1CBDA", "#E2E7EF"], 4, 0, 0.95, 0.7, 0.9))
material("nieve", Material(["#6F7AA0", "#8C96BA", "#AAB3D0", "#C5CCE2", "#DCE1F0", "#EEF1F9", "#FBFCFF"], 3, 0, 0.9, 0.4, 0.6))
material("nubeL", Material(["#34396A", "#474D84", "#5E649E", "#787EB6", "#959ACB", "#B4B8DD", "#D3D5EC", "#EDEEF9", "#FCFCFF"], 3, 0, 1.0, 0.4, 0.5))
material("pino", Material(["#0A1C22", "#102E2F", "#17433D", "#215A4B", "#2F745B", "#43906C", "#62AC82"], 2, 0, 0.95, 0.5, 0.7))
material("tablaP", Material(["#241710", "#3A261A", "#553926", "#724F34", "#8F6845", "#AB835A", "#C59F74"], 3, 0, 0.95, 0.6, 0.9))
material("musgoN", Material(["#0F2219", "#183424", "#234A30", "#31623D", "#447C4B", "#5C965C", "#7BAF72"], 2, 0, 0.95, 0.5, 0.7))
material("farolA", Material(luz="#FFB347", derrame=3, fuerza=0.42))
material("farolC", Material(luz="#FFF0C8", derrame=1, fuerza=0.3))
JC, JD, ORO, HUESO = "jadeClaro", "jade", "oro", "hueso"
LACAS = ("laca", "lacaO", "lacaN", "maderaV")
PIEDRA = ("zocalo", "zocaloC")
LUCES = ("farolA", "farolC")
TODO5 = CUATRO + ("arriba",)
MIOS = LACAS + PIEDRA + ("cal", "adobe", "tejaJ", "bronceV", "bronceC", "arce", "hiedraR", "pizarraC", "telaC", "rocaA", "nieve", "nubeL", "pino", "tablaP",
                         "oro", "hueso", "tronco", "hoja", "jadeClaro", "jade", "musgoN")


# ───────────── ayudas ─────────────
def resplandor(L, G=None, sobre=MIOS, pasos=((1.8, 1), (1.0, 2), (0.5, 3))):
    """La luz ámbar se pega a lo que tiene junto: aclara la piel vecina."""
    luz = np.isin(L.m, [NUM[n] for n in LUCES])
    if G is not None:
        luz |= G.m > 0
    if not luz.any():
        return
    sup = ND.superficie(L) & np.isin(L.m, [NUM[n] for n in sobre])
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
        L.t[M] = np.clip(L.t[M] + t, -9, 9)


def acabado(L, G=None, lados=TODO5, f=1.0):
    ND.filos(L, lados, 1.0 * f, 1.1 * f, 1.2 * f, mats=MIOS)
    resplandor(L, G)


def bloque(M, k):
    """La máscara M en pixel gordo de k (toma el centro de cada bloque)."""
    q = np.repeat(np.repeat(M[k // 2::k, k // 2::k], k, 0), k, 1)[:M.shape[0], :M.shape[1]]
    R = np.zeros_like(M)
    R[:q.shape[0], :q.shape[1]] = q
    return R


def caja_g(*cajas):
    """Caja de rejilla que envuelve varias."""
    a = np.array(cajas)
    return (*a[:, :3].min(0), *a[:, 3:].max(0))


def disco(L, cy, r, paso=4, cx=0):
    """Máscara [x, y, 1] de un círculo de escalones gordos, centrado en (cx, cy)."""
    x, y, z = ejes(L, (paso, paso, 1), (cx, cy, 0))
    return (x * x + y * y <= r * r) & (z == z)


def rama(L, pts, g0, g1, mat="tronco", paso=4, t0=-0.8, t1=0.8):
    """Rama gruesa por los puntos (centrados), en cubos acomodados a una rejilla: escalones gordos."""
    pts = [np.array(p, float) for p in pts]
    largo = [float(np.linalg.norm(b - a)) for a, b in zip(pts, pts[1:])]
    total, hecho = sum(largo), 0.0
    for (a, b), l in zip(zip(pts, pts[1:]), largo):
        n = max(1, int(np.ceil(l / paso)))
        for k in range(n + 1):
            f = (hecho + l * k / n) / total
            g = max(2, int(round((g0 + (g1 - g0) * f) / 2)) * 2)
            c = np.round((a + (b - a) * k / n) / paso) * paso
            L.cj(c[0] - g // 2, max(0, c[1] - g // 2), c[2] - g // 2, c[0] + g // 2, c[1] + g // 2, c[2] + g // 2, mat, t0 + (t1 - t0) * f)
        hecho += l


def techo(L, x0, x1, z0, z1, y, capas, aguas="4", puntas=((1, 1), (1, -1), (-1, 1), (-1, -1)), pg=6, ps=3, pn=3, canto=2, cumbrera=None, paso=4, pinta=True, avanza=2):
    """Techo de pagoda en capas: canto de oro, capas de teja que se meten y puntas que se alzan en las esquinas con remate de oro.
    capas = [(cuánto se mete respecto a la anterior, alto)…]. aguas "4" (se mete por los cuatro lados), "x" (cumbrera a lo largo de X) o "z".
    puntas: esquinas (sx, sz) que se alzan; pg = grueso, ps = cuánto sube cada escalón, pn = escalones. Regresa (caja de rejilla, y de arriba)."""
    cs = [L.cj(x0, y, z0, x1, y + canto, z1, ORO, -0.6)]
    yy, mx, mz = y + canto, 1, 1
    for i, (mete, alto) in enumerate(capas):
        mx += mete if aguas in ("4", "z") else 0
        mz += mete if aguas in ("4", "x") else 0
        if i == 0:
            mx, mz = 1 if aguas != "x" else 0, 1 if aguas != "z" else 0
        cs.append(L.cj(x0 + mx, yy, z0 + mz, x1 - mx, yy + alto, z1 - mz, "tejaJ", 0.25 * i - 0.3))
        yy += alto
    if cumbrera:
        g, alto = cumbrera
        if aguas == "x":
            cs.append(L.cj(x0, yy, (z0 + z1) // 2 - g, x1, yy + alto, (z0 + z1) // 2 + g, "tejaJ", 1.2))
        elif aguas == "z":
            cs.append(L.cj((x0 + x1) // 2 - g, yy, z0, (x0 + x1) // 2 + g, yy + alto, z1, "tejaJ", 1.2))
        yy += alto
    for sx, sz in puntas:
        px, pz = (x1 if sx > 0 else x0), (z1 if sz > 0 else z0)
        for j in range(pn):
            g = max(2, pg - 2 * j)
            d = j * avanza - (pg - 2)           # el primero queda metido; los demás se asoman cada vez más
            ax0, ax1 = sorted((px + sx * d, px + sx * (d + g)))
            az0, az1 = sorted((pz + sz * d, pz + sz * (d + g)))
            ultimo = j == pn - 1
            cs.append(L.cj(ax0, y + canto + j * ps - (0 if j else 0), az0, ax1, y + canto + (j + 1) * ps + (2 if ultimo else 0), az1, ORO if ultimo else "tejaJ", 0.6 if ultimo else 0.8))
    b = caja_g(*cs)
    if pinta:
        tejas(L, b, aguas, ((x0 + x1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, (z1 - z0) / 2), paso)
    return b, yy


def tejas(L, caja, aguas, c, h, paso=4):
    """Pinta las tejas: lomos claros y canales oscuros que bajan por cada agua, hileras, y en los cantos las bocas de teja."""
    r = L.r
    P = L.piel("arriba", caja)
    M = P.mats("tejaJ")
    a, b = plano(P, 1)
    if aguas == "4":
        enx = np.abs(b - c[1]) / h[1] >= np.abs(a - c[0]) / h[0]
    else:
        enx = np.full(P.n, aguas == "x")
    s = np.where(enx, a - c[0], b - c[1])
    q = np.floor(s) % paso
    P.tono(M & (q == 0), 1.3), P.tono(M & (q == 1), -1.5)
    P.tono(M & (gordo(r, P.n, paso) > 0.8), -0.7), P.tono(M & (gordo(r, P.n, paso) < 0.14), 0.7)
    if aguas == "4":       # limatesas: la arista entre dos aguas
        lima = np.abs(np.abs(b - c[1]) / h[1] - np.abs(a - c[0]) / h[0]) * min(h) < 1.3
        P.tono(M & lima, 2.2)
    for lado in CUATRO:
        Q = L.piel(lado, caja)
        Mq = Q.mats("tejaJ")
        a2, b2 = plano(Q, 1)
        q2 = np.floor(a2) % paso
        Q.tono(Mq & (q2 < paso // 2), 1.0), Q.tono(Mq & (q2 >= paso // 2), -1.1)
        oro = Q.mats(ORO)
        Q.tono(oro & (np.floor(a2) % (paso * 2) == 0), -1.6)


def laquear(L, lados=TODO5, sem=0, madera=0.80, f=1.0):
    """Laca roja vieja en tres tonos: zonas quemadas de sol (bermellón), zonas vino en lo bajo y desconchones con la madera asomando."""
    for i, lado in enumerate(lados):
        P = L.piel(lado)
        M = P.mats("laca")
        if not M.any():
            continue
        n1 = ruido3((*P.n, 1), 11, 40 + sem + i)[..., 0]
        n2 = ruido3((*P.n, 1), 5, 60 + sem + i)[..., 0] * 0.7 + gordo(L.r, P.n, 2) * 0.3
        P.mat(M & (n1 > 0.63), "lacaN", -0.4)
        P.mat(M & (n1 < 0.33), "lacaO", 0.3)
        des = M & (n2 > madera)
        P.mat(des, "maderaV", np.where(gordo(L.r, P.n, 2) > 0.5, 0.4, -0.8).astype(np.float32))
        S = np.zeros_like(des)                          # sombra del desconchón: la laca tiene grueso
        if lado != "arriba":
            S[:, :-1] = des[:, 1:]
            P.tono(S & ~des & P.mats(*LACAS[:3]), -1.6 * f)
            a, b = plano(P, 1)
            P.tono(P.mats(*LACAS) & (ruido3((P.n[0], 1, 1), 2.5, 80 + sem + i)[:, 0, 0] > 0.7)[:, None], -0.6)     # veta a lo alto


def encalar(L, lados=CUATRO, sem=0, cae=0.80, mugre_=8):
    """Muro encalado color hueso: manchas suaves, desconchones que enseñan el adobe, escurrimientos bajo el alero y mugre al pie."""
    r = L.r
    for i, lado in enumerate(lados):
        P = L.piel(lado)
        M = P.mats("cal")
        if not M.any():
            continue
        n1 = ruido3((*P.n, 1), 12, 20 + sem + i)[..., 0]
        P.tono(M & (n1 > 0.62), -0.9), P.tono(M & (n1 < 0.32), 0.7)
        n2 = ruido3((*P.n, 1), 8, 30 + sem + i)[..., 0] * 0.75 + gordo(r, P.n, 2) * 0.25
        des = M & (n2 > cae)
        a, b = plano(P, 1)
        t = np.where(np.floor(b / 3) % 2 == 0, 0.3, -0.5) + np.where((np.floor(a + 4 * (np.floor(b / 3) % 2)) % 8 == 0) | (np.floor(b) % 3 == 0), -2.0, 0)
        P.mat(des, "adobe", (t + np.zeros(P.n)).astype(np.float32))
        S = np.zeros_like(des)
        S[:, :-1] = des[:, 1:]
        P.tono(S & ~des & P.mats("cal"), 1.2)           # el canto de la cal sobre el hueco
        S = np.zeros_like(des)
        S[:, 1:] = des[:, :-1]
        P.tono(S & des, -1.4)
        lab = P.labios() & False
        # escurrimientos desde arriba
        cal = P.mats("cal")
        tope = cal & ~np.roll(cal, -1, 1)
        hilo = np.repeat(r.integers(0, 9, P.n[0] // 2 + 1), 2)[:P.n[0]]
        onda = ruido3((P.n[0], 1, 1), 9, 50 + sem + i)[:, 0, 0]
        for aa, bb in zip(*np.nonzero(tope)):
            l = int(hilo[aa] * max(0.0, (onda[aa] - 0.45) * 4))
            if l > 0:
                Mh = P.hoja()
                Mh[aa, max(0, bb - l):bb + 1] = True
                P.tono(Mh & cal, -1.1)


def empedrado(P, r, lajas, mat="pizarraC", junta=-2.8, zona=None, var=(-0.7, -0.3, 0, 0, 0.3, 0.7)):
    """Lajas pintadas vistas desde arriba: cada una con su tono, esquinas matadas, junta oscura, canto claro."""
    for (x0, z0, x1, z1) in lajas:
        M = P.rect(x0, z0, x1, z1)
        J = P.rect(x0, z0, x1, z0 + 1) | P.rect(x0, z0, x0 + 1, z1) | P.rect(x0, z1 - 1, x1, z1) | P.rect(x1 - 1, z0, x1, z1)
        for cx, cz in ((x0, z0), (x1 - 1, z0), (x0, z1 - 1), (x1 - 1, z1 - 1)):
            if r.random() < 0.5:
                P.rect(cx - 1, cz - 1, cx + 2, cz + 2, J)
        if zona is not None:
            M &= zona
        J &= M
        P.mat(M & ~J, mat, float(r.choice(var)))
        P.mat(J, mat, junta)
        B = M & ~J
        E = np.zeros_like(B)
        E[:, 1:] = B[:, :-1]
        P.tono(B & ~E, 0.9)
        E = np.zeros_like(B)
        E[:, :-1] = B[:, 1:]
        P.tono(B & ~E, -0.8)
        E = np.zeros_like(B)
        E[1:] = B[:-1]
        P.tono(B & ~E, 0.5)


def piedra_p(L, lados=CUATRO, alto=(6, 9), ancho=(10, 20), mats=PIEDRA, tapa=True, musgo_=0.0, mug=5, verde="musgoN"):
    """Sillares pintados en la piedra gris verdosa (y musgo si se pide)."""
    r = L.r
    for lado in lados:
        P = L.piel(lado)
        if not P.mats(*mats).any():
            continue
        sillares(P, r, alto, ancho, mats)
        if mug:
            T = np.zeros(P.n, np.float32)
            for k in range(mug):
                T[:, min(P.n[1] - 1, P.c0[1] + k)] = -1.2 * (1 - k / mug)
            P.tono(P.mats(*mats), T)
        if musgo_:
            escurre(P, r, (0, 0, 1, 2, 3, 5), musgo_, corte=0.5, mat=verde, sobre=mats)
    if tapa:
        P = L.piel("arriba")
        if P.mats(*mats).any():
            sillares(P, r, 10, (10, 20), mats, fuerza=0.8)
            if musgo_:
                tapete(P, r, 0.25 * musgo_, mat=verde, sobre=mats, orilla=1.0)


def columna(L, x, z, y0, y1, g=10, basa=6, sem=0, oro=True, mat="laca"):
    """Columna cuadrada laqueada sobre su basa de piedra, con anillo de oro arriba y abajo."""
    h = g // 2
    L.cj(x - h - 2, y0, z - h - 2, x + h + 2, y0 + basa, z + h + 2, "zocaloC", 0.2)
    L.cj(x - h, y0 + basa, z - h, x + h, y1, z + h, mat, 0)
    if oro:
        L.cj(x - h - 1, y0 + basa, z - h - 1, x + h + 1, y0 + basa + 2, z + h + 1, ORO, -0.4)
        L.cj(x - h - 1, y1 - 8, z - h - 1, x + h + 1, y1 - 6, z + h + 1, ORO, -0.4)
        L.cj(x - h - 2, y1 - 4, z - h - 2, x + h + 2, y1, z + h + 2, "lacaO", 0.6)


def enrosca(L, R, y0, y1, vueltas, g=3, alto=10, nseg=3, mat=JC, cx=0, cz=0, fase=0, caras=(0, 1, 2, 3)):
    """Cuerpo de dragón enroscado en un pilar cuadrado de medio lado R: banda que sube en escalones dando vueltas. Regresa dónde acaba (cara, x/z, y)."""
    n = int(round(vueltas * 4 * nseg))
    dy = (y1 - y0 - alto) / max(1, n - 1)
    w = 2 * R / nseg
    fin = None
    for i in range(n):
        f, j = (i // nseg + fase) % 4, i % nseg
        y = int(round(y0 + i * dy))
        a0, a1 = int(round(-R + j * w)) - (g if j == 0 else 0), int(round(-R + (j + 1) * w)) + (g if j == nseg - 1 else 0)
        t = 0.5 if i % 2 else -0.4
        fin = (f, (a0 + a1) / 2, y)
        if f not in caras:
            continue
        if f == 0:
            L.cj(cx + a0, y, cz - R - g, cx + a1, y + alto, cz - R, mat, t)
        elif f == 1:
            L.cj(cx + R, y, cz + a0, cx + R + g, y + alto, cz + a1, mat, t)
        elif f == 2:
            L.cj(cx - a1, y, cz + R, cx - a0, y + alto, cz + R + g, mat, t)
        else:
            L.cj(cx - R - g, y, cz - a1, cx - R, y + alto, cz - a0, mat, t)
    return fin


def escamar(L, mat=JC, lomo=ORO, lados=CUATRO, paso=4):
    """Pinta el cuerpo enroscado: lomo de oro arriba, panza clara abajo y escamas."""
    for lado in lados:
        P = L.piel(lado)
        M = P.mats(mat)
        if not M.any():
            continue
        up = np.zeros_like(M)
        up[:, :-1] = M[:, 1:]
        dn = np.zeros_like(M)
        dn[:, 1:] = M[:, :-1]
        a, b = plano(P, 1)
        P.tono(M & ((np.floor(a) + 2 * (np.floor(b / 3) % 2)) % paso == 0), -1.6)
        P.tono(M & (np.floor(b) % 3 == 0), -0.6)
        P.tono(M & ~dn, 1.6)
        if lomo:
            P.mat(M & ~up, lomo, 0.3)


def farolito(L, x, y, z, w=6, h=8, hilo=4, tapa="lacaO"):
    """Farol de papel que cuelga de (x, y, z): hilo, tapas y el cuerpo encendido (ámbar con el centro claro)."""
    a = w // 2
    L.cj(x - 1, y - hilo, z - 1, x + 1, y, z + 1, "lacaO", -1)
    L.cj(x - a + 1, y - hilo - 1, z - a + 1, x + a - 1, y - hilo, z + a - 1, tapa, 0.5)
    L.cj(x - a, y - hilo - 1 - h, z - a, x + a, y - hilo - 1, z + a, "farolA")
    L.cj(x - a, y - hilo - 1 - h + 2, z - a, x + a, y - hilo - 3, z + a, "farolC")
    L.cj(x - a + 1, y - hilo - 1 - h + 2, z - a - 0, x + a - 1, y - hilo - 3, z + a + 0, "farolC")
    L.cj(x - a + 1, y - hilo - 2 - h, z - a + 1, x + a - 1, y - hilo - 1 - h, z + a - 1, tapa, 0.5)
    L.cj(x - 1, y - hilo - 4 - h, z - 1, x + 1, y - hilo - 2 - h, z + 1, ORO, 0)


def leon(L, x, y, z, s=1.0, roto=False, mat="zocaloC"):
    """León‑dragón sentado mirando a −Z, con las patas de adelante firmes, melena en escalones, cuernos y hocico cuadrado. (x, y, z) = centro de su base.
    s = escala. roto: le falta media cara."""
    def c(x0, y0, z0, x1, y1, z1, m=mat, t=0.0):
        return L.cj(int(round(x + x0 * s)), int(round(y + y0 * s)), int(round(z + z0 * s)), int(round(x + x1 * s)), int(round(y + y1 * s)), int(round(z + z1 * s)), m, t)
    c(-8, 0, -4, 8, 12, 12, t=-0.3)             # ancas
    c(-7, 0, -9, 7, 16, 2, t=0.1)               # pecho
    c(-8, 0, -12, -3, 10, -6, t=0.3), c(3, 0, -12, 8, 10, -6, t=0.3)     # patas
    c(-9, 0, -14, -2, 3, -8, t=0.6), c(2, 0, -14, 9, 3, -8, t=0.6)       # garras
    c(-9, 12, -6, 9, 24, 6, t=-0.5)             # melena
    c(-10, 14, -3, 10, 21, 8, t=-0.8)
    c(-7, 14, -12, 7, 25, -2, t=0.4)            # cabeza
    c(-5, 14, -15, 5, 20, -11, t=0.7)           # hocico
    c(-8, 22, -11, 8, 25, -8, t=0.9)            # ceño
    c(-7, 25, -6, -4, 30, -2, JC, 0.5), c(4, 25, -6, 7, 30, -2, JC, 0.5)    # cuernos
    c(-2, 12, 10, 2, 22, 14, t=0.2), c(-2, 20, 8, 2, 24, 12, t=0.5)       # cola enroscada
    if roto:
        L.quita(*[int(round(v)) for v in (x + 1 * s, y + 17 * s, z - 16 * s, x + 11 * s, y + 31 * s, z - 1 * s)])
        L.quita(*[int(round(v)) for v in (x - 2 * s, y + 21 * s, z - 16 * s, x + 2 * s, y + 31 * s, z - 6 * s)])


def cara_leon(L, x, y, z, s=1.0, lado="frente"):
    """Pinta ojos, dientes y rizos de la melena."""
    P = L.piel(lado)
    def R(x0, y0, x1, y1):
        return P.rect(int(round(x + x0 * s)), int(round(y + y0 * s)), int(round(x + x1 * s)), int(round(y + y1 * s)))
    P.tono(R(-6, 20, -3, 22) | R(3, 20, 6, 22), -5)           # ojos
    P.tono(R(-5, 14, 5, 16), -3.5)                             # boca
    a, b = plano(P, 1)
    P.mat(R(-4, 15, 4, 17) & (np.floor(a - x) % 2 == 0), HUESO, 1.0)
    P.tono(R(-2, 18, 2, 20), -2)                               # nariz


# ═════════════════════════ EL PATIO ═════════════════════════
DRAGON_REL = None


def dragon_greca(w=38, h=22, g=3):
    """Dragón de greca (de lado, mirando a la derecha): cuerpo en S cuadrada, cabeza con cuernos y quijada, patas y cola."""
    M = hoja(w, h)
    trazo(M, [(1, 15), (8, 15), (8, 7), (16, 7), (16, 15), (24, 15), (24, 5), (30, 5)], g)
    rect(M, 29, 3, 8, 6), rect(M, 33, 9, 5, 2), rect(M, 30, 0, 2, 3), rect(M, 34, 1, 2, 2)      # cabeza, quijada, cuernos
    rect(M, 0, 12, 3, 3), rect(M, 0, 10, 2, 2)                                                    # cola
    rect(M, 11, 10, 2, 4), rect(M, 19, 18, 2, 3), rect(M, 5, 18, 2, 3), rect(M, 26, 10, 2, 3)   # patas
    rect(M, 34, 5, 2, 2, False)                                                                   # ojo
    return M


def muro(tipo="A"):
    """Paño de 32 × 15 × 7 studs (cubitos de 1/4). Frente hacia −Z; sin cara de atrás.
    A: zócalo de piedra, muro encalado con su ventana de luna (8 de diámetro, abierta) y celosía rota, tejadillo de jade a dos aguas, dos faroles, hiedra roja.
    B: el mismo, derrumbado hacia la derecha en escalones hasta 5 studs, con tejas regadas y un relieve de dragón partido."""
    A = tipo == "A"
    L = Lz(128, 60, 28, 901 + (not A), mx=2, my=2, k=2.0)
    r = L.r
    G = L.gemelo()
    L.cj(-64, 0, -9, 64, 4, 9, "zocalo", -0.5), L.cj(-64, 4, -8, 64, 10, 8, "zocalo", 0.1)
    xr = 64 if A else -6                      # hasta dónde llega el techo
    if A:
        L.cj(-64, 10, -4, 64, 44, 4, "cal")
    else:
        L.cj(-64, 10, -4, -6, 44, 4, "cal")
        for x0, x1, h in ((-6, 6, 38), (6, 22, 30), (22, 36, 24), (36, 50, 20), (50, 64, 14)):
            L.cj(x0, 10, -4, x1, h, 4, "cal")
            L.cj(x0, h - 3, -4, x1, h, 4, "adobe", -0.4)
        L.cj(36, 4, -8, 64, 10, 8, "zocalo", 0.1), L.cj(50, 14, -4, 64, 20, 4, "adobe", 0.2)
    # pilastras de laca en los extremos (la junta entre paños) y viga
    for x0, x1 in ((-64, -60), (60, 64)) if A else ((-64, -60),):
        L.cj(x0, 10, -6, x1, 44, 6, "laca", 0)
    L.cj(-64, 42, -6, xr, 46, 6, "laca", -0.3)
    b, yt = techo(L, -64, xr, -14, 14, 46, [(0, 3), (3, 3), (3, 3), (3, 2)], aguas="x", puntas=(), cumbrera=(2, 2))
    for sx in ((-1, 1) if A else (-1,)):      # puntas alzadas en los extremos: se juntan con las del paño vecino
        x0, x1 = sorted((sx * 64, sx * 58))
        L.cj(x0, 48, -14, x1, 51, -10, "tejaJ", 0.8)
        x2, x3 = sorted((sx * 64, sx * 61))
        L.cj(x2, 51, -14, x3, 54, -11, ORO, 0.6)
        L.cj(x2, 56, -3, x3, 60, 3, ORO, 0.4)                                # remate de la cumbrera
    if A:
        x, y, z = ejes(L)
        hueco = disco(L, 27, 16, 2)
        L.forma(disco(L, 27, 20, 2) & ~hueco & (z >= -6) & (z < -4), "laca", 0.4)           # el aro de la ventana
        L.forma(disco(L, 27, 18, 2) & ~hueco & (z >= -4) & (z < 4), "lacaO", 0.3)           # el canto, rojo por dentro
        L.forma(hueco & (z >= -8) & (z < 8), None)
        # celosía rota
        for x0, x1, y0, y1 in ((-7, -5, 11, 43), (5, 7, 30, 43), (-16, 0, 20, 22), (-16, 16, 32, 34), (10, 16, 20, 22)):
            L.forma(hueco & (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= -1) & (z < 1), "lacaO", 1.2)
        farolito(L, -42, 46, -11, 6, 8, 5), farolito(L, 42, 46, -11, 6, 8, 8)
        # hiedra roja: cuelga del alero sobre la cal
        for x0, y0, x1, y1, z0 in ((-58, 38, -44, 46, -6), (-56, 28, -50, 38, -5), (-48, 32, -44, 38, -5), (-60, 46, -46, 49, -15)):
            L.mata(x0, y0, z0, x1, y1, -4 if z0 > -10 else -9, "hiedraR")
    else:
        # relieve del dragón: placa de jade claro partida
        D = dragon_greca()
        L.cj(-54, 14, -5, -12, 40, -4, JC, -0.4)
        L.quita(-18, 30, -5, -12, 40, -4), L.quita(-15, 22, -5, -12, 30, -4)
        P = L.piel("frente")
        Md = P.pon(D, -34, 27) & P.mats(JC)
        i = P.idx(Md)
        L.m[i[0], i[1], i[2] - 1], L.t[i[0], i[1], i[2] - 1] = NUM["tejaJ"], -0.6
        # tejas y cascajo regados al pie
        for x0, z0, w, d, h, m in ((2, -13, 8, 4, 2, "tejaJ"), (14, -14, 6, 4, 3, "tejaJ"), (26, -12, 10, 3, 2, "tejaJ"), (44, -14, 6, 5, 2, "tejaJ"), (34, -13, 6, 4, 5, "cal"), (52, -12, 8, 3, 4, "adobe"),
                                   (8, -10, 10, 2, 5, "zocaloC")):
            L.cj(x0, 0, z0, x0 + w, h, z0 + d, m, float(r.choice([-0.5, 0, 0.6])))
        L.cj(-12, 46, -12, -6, 49, 12, "tejaJ", -0.5), L.quita(-10, 46, -15, -5, 60, -6)
        L.mata(-58, 36, -6, -50, 46, -4, "hiedraR")
    # ── pintura ──
    F = L.piel("frente")
    encalar(L, ("frente", "der", "izq"), 3 + A)
    piedra_p(L, ("frente", "der", "izq"), musgo_=0.7)
    laquear(L, ("frente", "der", "izq", "arriba"), 5)
    a, b = plano(F, 1)
    F.tono(F.mats("zocalo") & (np.floor(b) == 9), 1.2)
    sobre = ("cal", "adobe", "zocalo")
    if A:
        escurre(F, r, (0, 3, 5, 8, 12, 16), 1.4, corte=0.36, mat="hiedraR", sobre=sobre + ("hiedraR",), zona=F.rect(-60, 0, -30, 60))
        grieta(F, r, 30, 40, 22, 0.3), grieta(F, r, -26, 12, 14, -0.4, 1.0)
    else:
        grieta(F, r, -8, 40, 26, 0.2), grieta(F, r, -40, 44, 10, 0.3)
        tj = F.mats("tejaJ") & F.rect(-56, 12, -10, 42)
        F.mat(tj & F.rect(-17, 31, -14, 34), ORO, 1.0)           # el ojo
        escurre(F, r, (0, 2, 4, 6, 9), 1.2, corte=0.42, mat="hiedraR", sobre=sobre + ("hiedraR",), zona=F.rect(-60, 0, -44, 60))
        escurre(F, r, (0, 1, 2, 3), 1.0, corte=0.4, mat="musgoN", sobre=("cal", "adobe"), zona=F.rect(0, 0, 64, 60))
    acabado(L, G, ("frente", "der", "izq", "arriba"))
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()), P_(G))


def pabellon():
    """Torrecita de esquina de 28 × 40 × 28 studs (cubitos de 1/4): basamento de piedra (24 de lado, 2.5 de alto), cuatro columnas rojas, barandal,
    dos techos de jade con las puntas muy alzadas, campanitas, farol grande adentro y estandarte púrpura en las caras −Z y −X."""
    L = Lz(112, 160, 112, 911, mx=2, my=2, k=2.0)
    r = L.r
    G = L.gemelo()
    L.cj(-50, 0, -50, 50, 5, 50, "zocalo", -0.4), L.cj(-46, 5, -46, 46, 10, 46, "zocalo", 0.2)
    for sx in (-1, 1):
        for sz in (-1, 1):
            columna(L, sx * 36, sz * 36, 10, 72, 10, 6)
    # barandal: en +X y +Z entero; en −X y −Z deja el paso al centro
    for z0, z1, hueco in ((-41, -39, True), (39, 41, False)):
        for x0, x1 in (((-31, -14), (14, 31)) if hueco else ((-31, 31),)):
            L.cj(x0, 10, z0, x1, 22, z1, "lacaO", 0.4), L.cj(x0, 22, z0 - 1, x1, 24, z1 + 1, "laca", 0.6)
            L.cj(z0, 10, x0, z1, 22, x1, "lacaO", 0.4), L.cj(z0 - 1, 22, x0, z1 + 1, 24, x1, "laca", 0.6)
    L.cj(-44, 64, -44, 44, 72, 44, "laca", -0.3), L.quita(-38, 64, -38, 38, 70, 38)                   # vigas
    # farol grande adentro
    farolito(L, 0, 70, 0, 14, 18, 8)
    # primer techo
    b1, y1 = techo(L, -50, 50, -50, 50, 72, [(0, 3), (6, 4), (7, 4), (7, 4)], pg=10, ps=4, pn=4, avanza=3)
    # cuerpo alto
    L.cj(-24, y1, -24, 24, 112, 24, "cal", 0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 26, sx * 20))
            z0, z1 = sorted((sz * 26, sz * 20))
            L.cj(x0, y1, z0, x1, 112, z1, "laca", 0)
    L.cj(-27, 108, -27, 27, 112, 27, "laca", -0.4)
    b2, y2 = techo(L, -38, 38, -38, 38, 112, [(0, 3), (6, 4), (7, 4), (7, 4), (6, 4), (5, 4)], pg=10, ps=4, pn=4, avanza=3)
    # remate: aguja de oro
    L.cj(-5, y2, -5, 5, y2 + 4, 5, ORO, -0.4), L.cj(-3, y2 + 4, -3, 3, y2 + 10, 3, ORO, 0.3), L.cj(-5, y2 + 10, -5, 5, y2 + 15, 5, ORO, 0.8), L.cj(-2, y2 + 15, -2, 2, 160, 2, ORO, 0.4)
    # campanitas bajo las puntas
    for sx in (-1, 1):
        for sz in (-1, 1):
            for e, yy in ((53, 84), (41, 124)):
                L.cj(sx * e - 1, yy - 2, sz * e - 1, sx * e + 1, yy + 2, sz * e + 1, ORO, 0.4)
    # estandartes en −Z y −X
    L.cj(-12, 30, -45, 12, 72, -44, "telaC", 0), L.cj(-45, 30, -12, -44, 72, 12, "telaC", 0)
    L.cj(-14, 70, -46, 14, 72, -43, ORO, -0.3), L.cj(-46, 70, -14, -43, 72, 14, ORO, -0.3)
    for (x0, x1) in ((-12, -7), (-1, 4), (8, 12)):
        h = int(r.integers(3, 9))
        L.quita(x0, 30, -45, x1, 30 + h, -44), L.quita(-45, 30, x0, -44, 30 + h + 2, x1)
    # ── pintura ──
    piedra_p(L, CUATRO, (5, 5), (10, 20), musgo_=0.6)
    encalar(L, CUATRO, 9, 0.84)
    laquear(L, TODO5, 9)
    for lado in ("frente", "izq"):
        P = L.piel(lado)
        estandarte_p(P, G, 0, 30, 72, 24, 0 if lado == "frente" else 1)
    for lado in CUATRO:           # ventanas de celosía en el cuerpo alto y balaustres
        P = L.piel(lado)
        a, b = plano(P, 1)
        cal = P.mats("cal") & (b > y1) & (b < 108)
        v = cal & (np.abs(a) < 14) & (b > y1 + 4) & (b < 106)
        P.mat(v, "lacaO", -1.5)
        P.luz(G, v & (np.abs(a) < 12) & (b > y1 + 6) & (b < 104) & (np.floor(a) % 6 > 1) & (np.floor(b) % 6 > 1), "farolA", surco=0)
        ba = P.mats("lacaO") & (b > 10) & (b < 22) & (np.abs(a) < 34)
        P.tono(ba & (np.floor(a) % 4 == 0), -2.4), P.tono(ba & (np.floor(a) % 4 == 2), 1.0)
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def estandarte_p(P, G, a, b0, b1, w, k=0, mat="telaC"):
    """Pinta sobre una tela púrpura (centrada en a, de b0 a b1) el ribete, el rombo y la greca de oro del dragón, y la mugre."""
    T = P.mats(mat) & P.rect(a - w // 2, b0, a + w // 2, b1)
    P.mat(T & (P.rect(a - w // 2 + 1, b0, a - w // 2 + 2, b1) | P.rect(a + w // 2 - 2, b0, a + w // 2 - 1, b1)), ORO, -0.3)
    alto = b1 - b0
    D1, D2 = DR.perla_dibujo(7, 2), s_espiral(11, 2, k)
    P.mat(T & P.pon(D1, a, b1 - 12), ORO, 0.6)
    if alto > 34:
        P.mat(T & P.pon(D2, a, b1 - 30), ORO, 0.2)
    P.mat(T & (P.rect(a - w // 2 + 3, b1 - 22, a + w // 2 - 3, b1 - 21) | P.rect(a - w // 2 + 3, b1 - 3, a + w // 2 - 3, b1 - 2)), ORO, 0)
    aa, bb = plano(P, 1)
    P.tono(T & (bb < b0 + 10), -1.2)
    P.tono(T & (np.floor((aa - a) / 4) % 2 == 0), 0.5)


def puerta():
    """Puerta de luna de 52 × 46 × 12 studs (cubitos de 1/4): muro grueso (6) con un hueco redondo de 28 de diámetro que empieza a 3 del piso,
    aro de bronce con grecas ámbar, dos columnas rojas con dragones de oro enroscados, techo doble de jade y escalones al frente."""
    L = Lz(208, 184, 48, 921, mx=2, my=2, k=2.0)
    r = L.r
    G = L.gemelo()
    x, y, z = ejes(L)
    L.cj(-96, 0, -8, 96, 140, 16, "cal", 0)
    L.cj(-96, 0, -10, 96, 16, 16, "zocalo", 0)
    L.cj(-104, 0, -6, -96, 110, 14, "zocalo", -0.3), L.cj(96, 0, -6, 104, 110, 14, "zocalo", -0.3)        # contrafuertes
    # escalones
    for i in range(3):
        L.cj(-60 + 4 * i, 0, -24 + 4 * i, 60 - 4 * i, 4 + 4 * i, -8, "zocaloC", 0.2 * i - 0.2)
    L.cj(-70, 0, -20, -56, 14, -8, "zocalo", 0.3), L.cj(56, 0, -20, 70, 14, -8, "zocalo", 0.3)           # pretiles
    # hueco y aro
    CY = 68
    hueco = disco(L, CY, 56)
    aro = disco(L, CY, 68) & ~hueco
    L.forma(aro & (z >= -12) & (z < -8), "bronceV", 0)
    L.forma(disco(L, CY, 60) & ~hueco & (z >= -13) & (z < -12), "bronceV", 0.8)
    L.forma(disco(L, CY, 60) & ~hueco & (z >= -8) & (z < 16), "laca", -0.2)      # el canto del hueco, rojo por dentro
    L.forma(hueco & (z >= -14) & (z < 20), None)
    # columnas con su dragón de oro
    for sx in (-1, 1):
        cx = sx * 82
        L.cj(cx - 12, 0, -24, cx + 12, 10, 0, "zocaloC", 0.2)
        L.cj(cx - 9, 10, -21, cx + 9, 136, -3, "laca", 0)
        L.cj(cx - 11, 128, -23, cx + 11, 140, -1, "lacaO", 0.5), L.cj(cx - 10, 124, -22, cx + 10, 128, -2, ORO, -0.3), L.cj(cx - 10, 10, -22, cx + 10, 13, -2, ORO, -0.3)
        f = enrosca(L, 9, 18, 118, 2.25, 2, 9, 2, ORO, cx, -12, fase=0 if sx > 0 else 2, caras=(0, 1, 3))
        L.cj(cx - 7, 108, -27, cx + 7, 120, -21, ORO, 0.3), L.cj(cx - 4, 106, -30, cx + 4, 113, -27, ORO, 0.6)     # cabeza y hocico
        L.cj(cx - 7, 120, -25, cx - 4, 125, -22, HUESO, 0.5), L.cj(cx + 4, 120, -25, cx + 7, 125, -22, HUESO, 0.5)
    # cornisa y techo doble
    L.cj(-100, 136, -14, 100, 142, 18, "laca", -0.3)
    b1, y1 = techo(L, -98, 98, -19, 19, 142, [(0, 3), (4, 4), (5, 4)], pg=10, ps=4, pn=4, avanza=3, aguas="x")
    L.cj(-64, y1, -10, 64, 164, 12, "cal", 0)
    for x0 in (-66, -34, -4, 28, 60):
        L.cj(x0, y1, -12, x0 + 6, 164, 14, "laca", 0)
    L.cj(-70, 160, -14, 70, 164, 16, "laca", -0.4)
    b2, y2 = techo(L, -74, 74, -17, 17, 164, [(0, 3), (3, 4), (4, 3), (4, 3)], pg=8, ps=4, pn=4, avanza=3, aguas="x", cumbrera=(3, 3))
    for sx in (-1, 1):                         # remates de la cumbrera: colas de dragón de oro
        x0, x1 = sorted((sx * 74, sx * 66))
        L.cj(x0, y2 - 4, -4, x1, y2, 4, ORO, 0)
        x2, x3 = sorted((sx * 74, sx * 70))
        L.cj(x2, y2, -3, x3, 184, 3, ORO, 0.6)
    L.cj(-4, y2, -4, 4, 184, 4, ORO, 0.5)
    # faroles colgando del alero, a los lados del aro
    farolito(L, -62, 142, -15, 8, 12, 10), farolito(L, 62, 142, -15, 8, 12, 14)
    # ── pintura ──
    encalar(L, ("frente", "der", "izq"), 13, 0.83)
    piedra_p(L, ("frente", "der", "izq"), (7, 9), (12, 24), musgo_=0.5)
    laquear(L, ("frente", "der", "izq", "arriba"), 13)
    escamar(L, ORO, None, ("frente", "der", "izq"))
    F = L.piel("frente")
    a, b = plano(F, 1)
    br = F.mats("bronceV")
    rad = np.hypot(a, b - CY)
    F.tono(br, -0.9), F.mat(br & (rad > 65), ORO, -0.4), F.tono(br & (rad < 58.5) & (rad > 56), 1.6)
    Mg = F.hoja()
    for i in range(16):
        q = math.radians(i * 22.5 + 11.25)
        F.pon(s_espiral(7, 1, i % 4) if i % 2 == 0 else s_rombo(3, 2), 62.5 * math.cos(q), CY + 62.5 * math.sin(q), Mg)
    F.luz(G, Mg & (b > 14), "farolA", sobre=("bronceV",), surco=-2.0)
    cal = F.mats("cal")
    # paneles pintados en el muro: marcos y nubes de jade
    for sx in (-1, 1):
        marco_p(F, sx * 60 - 8, 100, sx * 60 + 8, 132, 1, -2.0)
    v = cal & (b > y1 + 2) & (b < 159)
    F.mat(v & (np.floor(a + 200) % 32 > 12) & (np.floor(a + 200) % 32 < 30) & (b > y1 + 3) & (b < 158), "lacaO", -1.2)
    F.luz(G, F.mats("lacaO") & (b > y1 + 4) & (b < 157) & (np.floor(a + 200) % 32 > 13) & (np.floor(a + 200) % 32 < 29) & (np.floor(a) % 4 != 0) & (np.floor(b) % 5 != 0) & (np.abs(a) < 60), "farolA", surco=0)
    grieta(F, r, -70, 100, 30, 0.2), grieta(F, r, 74, 60, 24, -0.3), grieta(F, r, 20, 138, 12, 0.6)
    acabado(L, G, ("frente", "der", "izq", "arriba"))
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()), P_(G))


def escalinata():
    """Escalinata de 32 × 8 (+6 de pilares) × 20 studs: ocho escalones que bajan hacia +Z hasta y = −8, con dos pilares bajos y sus leones‑dragón arriba."""
    L = Lz(128, 26, 80, 931, mx=2, my=2, bajo=32, k=2.0)
    r = L.r
    for i in range(8):
        L.cj(-52, -32, -40 + 10 * i, 52, -4 * i, -30 + 10 * i, "zocaloC", 0.25 * (i % 2) - 0.2)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 64, sx * 52))
        for i in range(4):                     # alfardas en escalones
            L.cj(x0, -32, -40 + 20 * i, x1, 4 - 8 * i, -20 + 20 * i, "zocalo", 0.2 * (i % 2))
        cx = sx * 58
        L.cj(cx - 6, 0, -40, cx + 6, 10, -28, "zocalo", 0.3), L.cj(cx - 7, 8, -41, cx + 7, 10, -27, "zocaloC", 0.5)
        leon(L, cx, 10, -33, 0.5, roto=sx > 0)
        cara_leon(L, cx, 10, -33, 0.5)
    piedra_p(L, CUATRO, (4, 4), (10, 20), musgo_=0.8, mug=0)
    P = L.piel("arriba")
    a, b = plano(P, 1)
    P.tono(P.mats("zocaloC") & (np.abs(a) < 52) & (b > 20), -0.8), P.tono(P.mats("zocaloC") & (np.abs(a) < 52) & (b > 0), -0.5)
    acabado(L)
    L.esconder("abajo", np.ones(L.m.shape, bool))
    return pieza(P_(L))


# ═════════════════════════ LOS BULTOS ═════════════════════════
def marco_campana():
    """Bastidor de 15 × 17 × 7 studs (cubitos de 1/4): dos postes rojos sobre pies de piedra, doble viga con cantos de oro y techito de jade.
    Hueco libre al centro: 12 de ancho × 11 de alto; el gancho de oro queda en (0, 11, 0)."""
    L = Lz(60, 68, 28, 941, mx=2, my=2, k=2.0)
    for sx in (-1, 1):
        cx = sx * 27
        L.cj(cx - 3, 0, -11, cx + 3, 3, 11, "zocalo", -0.3), L.cj(cx - 4, 0, -5, cx + 4, 5, 5, "zocaloC", 0.2)
        L.cj(cx - 3, 5, -3, cx + 3, 50, 3, "laca", 0)
        L.cj(cx - 2, 3, -9, cx + 2, 12, -3, "lacaO", 0.4), L.cj(cx - 2, 3, 3, cx + 2, 12, 9, "lacaO", 0.4)            # tornapuntas
        x0, x1 = sorted((sx * 24, sx * 16))
        L.cj(x0, 41, -2, x1, 46, 2, "lacaO", 0.5)                                                                   # cartela
        x0, x1 = sorted((sx * 30, sx * 28))
        L.cj(x0, 46, -4, x1, 54, 4, ORO, 0)
    L.cj(-28, 46, -3, 28, 50, 3, "laca", -0.3), L.cj(-28, 50, -4, 28, 54, 4, "lacaO", 0.5)
    L.cj(-1, 44, -1, 1, 46, 1, ORO, 0.5), L.cj(-2, 45, -2, 2, 46, 2, ORO, 0)
    techo(L, -30, 30, -14, 14, 54, [(0, 2), (3, 3), (3, 3), (3, 2)], aguas="x", puntas=(), cumbrera=(2, 2))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 30, sx * 25))
        for sz in (-1, 1):
            z0, z1 = sorted((sz * 14, sz * 10))
            L.cj(x0, 56, z0, x1, 59, z1, "tejaJ", 0.8)
            x2, x3 = sorted((sx * 30, sx * 27))
            z2, z3 = sorted((sz * 14, sz * 11))
            L.cj(x2, 59, z2, x3, 62, z3, ORO, 0.6)
        x2, x3 = sorted((sx * 30, sx * 27))
        L.cj(x2, 64, -3, x3, 68, 3, ORO, 0.4)
    piedra_p(L, CUATRO, (5, 5), (8, 14), musgo_=0.5, mug=0)
    laquear(L, TODO5, 21)
    acabado(L)
    return pieza(P_(L.sin_piso()))


BOTON = 5


def campana():
    """Campana de templo de 7.5 × 9.5 × 7.5 studs (cubitos de 1/8), con el origen en el punto de donde cuelga: baja hacia −Y.
    Bronce verde claro con franjas en relieve, hileras de botones, el dragón enroscado en la corona y una greca ámbar a media altura."""
    L = Lz(60, 1, 60, 945, mx=2, my=1, bajo=76, k=1.0)
    r = L.r
    G = L.gemelo()
    # corona: el dragón hecho asa, con dos cabezas
    L.cj(-9, -12, -3, 9, 0, 3, "bronceC", 0.3), L.quita(-4, -9, -4, 4, -4, 4)
    L.cj(-14, -14, -4, -8, -6, 4, "bronceC", 0.6), L.cj(8, -14, -4, 14, -6, 4, "bronceC", 0.6)
    L.cj(-16, -12, -2, -14, -9, 2, ORO, 0.4), L.cj(14, -12, -2, 16, -9, 2, ORO, 0.4)
    # el cuerpo: hombro en dos escalones, panza recta con dos franjas, y la boca que se abre
    niveles = [(-16, -12, 13, 0.6, 5, 1), (-22, -16, 20, 0.3, 7, 1), (-46, -22, 23, 0.0, 8, 2), (-50, -46, 25, 0.8, 9, 1), (-64, -50, 24, -0.1, 8, 2), (-70, -64, 27, 0.5, 9, 1), (-76, -70, 30, 0.8, 10, 2)]
    for y0, y1, R, t, c, ps in niveles:
        L.cj(-R, y0, -R, R, y1, R, "bronceV", t)
        chaflan(L, R, c, y0, y1, ps, c // 2)
    # botones en relieve (una hilera arriba, sólo al frente y atrás) y el disco donde se golpea
    L.cj(-5, -61, -25, 5, -51, -24, "bronceC", 0.8), L.cj(-3, -59, -26, 3, -53, -25, ORO, 0.5)
    # ── pintura ──
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        a, b = plano(P, 1)
        br = P.mats("bronceV")
        P.mat(br & (ruido3((*P.n, 1), 7, 70 + i)[..., 0] > 0.7) & (b < -20), "bronceC", -0.5)             # el bronce asoma bajo la pátina
        br = P.mats("bronceV")
        zona = P.mats("bronceV", "bronceC") & (b > -43) & (b < -34) & (np.abs(a) < 15)
        P.tono(zona, -1.6)
        Mg = P.hoja()
        for u in (-7, 7):
            P.pon(s_espiral(7, 1, i), u, -38.5, Mg)
        P.pon(s_rombo(1, 1), 0, -38.5, Mg)
        P.luz(G, Mg & zona, "farolA", surco=-1.5)
        for u in (-12, -6, 0, 6, 12):                       # botones pintados
            for v in (-58, -54, -30, -26):
                if abs(u) < 8 and lado == "frente" and v < -40:
                    continue
                P.tono(P.rect(u - 1, v, u + 1, v + 2), 2.4), P.tono(P.rect(u - 1, v - 1, u + 1, v), -2.2)
        P.tono(P.mats("bronceV", "bronceC") & ((np.floor(b) == -24) | (np.floor(b) == -33) | (np.floor(b) == -45) | (np.floor(b) == -52)), -1.8)
        P.tono(br & (b < -72), 1.0), P.tono(br & (b > -70) & (b < -68), -1.5)
        escurre(P, r, (0, 0, 1, 2, 3), 0.6, corte=0.52, mat="musgoN", sobre=("bronceV",))
    acabado(L, G)
    P = L.piel("abajo")
    P.tono(P.ok, -5)
    return pieza(P_(L), P_(G))


def pilar(rota=False):
    """Pilar del dragón de 10 × 26 × 10 studs (cubitos de 3/16): piedra gris verdosa de ancho parejo (9.75) con un dragón de jade claro y oro
    enroscado; arriba, cuenco de bronce con fuego ámbar. El roto (10 × 12 × 10) va quebrado y sin cuenco."""
    HT = 64 if rota else 138
    L = Lz(52, HT, 52, 951 + rota, mx=2, my=2, k=1.5)
    r = L.r
    G = L.gemelo()
    top = 64 if rota else 100
    L.cj(-26, 0, -26, 26, 6, 26, "zocalo", -0.2), L.cj(-25, 6, -25, 25, 10, 25, "zocaloC", 0.2)
    L.cj(-23, 10, -23, 23, top, 23, "zocaloC", -0.3)
    if rota:
        enrosca(L, 23, 12, 58, 1.0, 3, 12, 3, JC)
        L.quita(-27, 50, -27, 2, 66, 27), L.quita(2, 57, -27, 27, 66, -6), L.quita(-27, 44, 8, -10, 66, 27)
        L.cj(-26, 0, -26, -12, 9, -14, "zocaloC", 0.4)
    else:
        enrosca(L, 23, 12, 92, 2.0, 3, 12, 3, JC)
        L.cj(-25, 98, -25, 25, 104, 25, "zocaloC", 0.5)
        # la cabeza del dragón asoma al frente, bajo el capitel
        L.cj(-10, 82, -27, 10, 96, -23, JC, 0.8), L.cj(-6, 78, -28, 6, 86, -24, JC, 1.4)
        L.cj(-11, 96, -27, -7, 103, -24, ORO, 0.5), L.cj(7, 96, -27, 11, 103, -24, ORO, 0.5)
        L.cj(-8, 90, -28, -4, 93, -27, "farolA"), L.cj(4, 90, -28, 8, 93, -27, "farolA")
        # cuenco de bronce y fuego
        L.cj(-14, 104, -14, 14, 108, 14, "bronceV", -0.8), L.cj(-21, 108, -21, 21, 112, 21, "bronceV", -0.2), L.cj(-26, 112, -26, 26, 117, 26, "bronceV", 0.5)
        L.cj(-21, 117, -21, 21, 120, 21, "farolA")
        for x0, z0, x1, z1, h in ((-17, -17, -5, -3, 126), (5, -1, 17, 15, 125), (-9, 5, 3, 17, 124), (1, -17, 13, -7, 123), (-11, -9, 11, 9, 130), (-7, -7, 5, 5, 134), (-3, -5, 3, 1, 138)):
            L.cj(x0, 120, z0, x1, h, z1, "farolA")
        L.cj(-9, 120, -7, 7, 127, 7, "farolC"), L.cj(-5, 127, -5, 3, 131, 3, "farolC")
    # ── pintura ──
    piedra_p(L, CUATRO, (10, 13), (14, 24), musgo_=0.6)
    escamar(L, JC, ORO)
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        a, b = plano(P, 1)
        zo = P.mats("zocaloC") & (np.abs(a) < 23) & (b > 10) & (b < top)
        marco_p(P, -19, 14, 19, top - 4, 1, -1.6)
        if not rota:
            Mg = P.hoja()
            P.pon(s_espiral(9, 2, i), 0, 66 if lado in ("frente", "atras") else 48, Mg)
            P.luz(G, Mg & zo, "farolA", surco=-2.0)
            if lado == "frente":
                P.mat(P.rect(-5, 78, 5, 80) & (np.floor(a) % 2 == 0), HUESO, 1)
                P.tono(P.rect(-3, 83, -1, 85) | P.rect(1, 83, 3, 85), -4)
            br = P.mats("bronceV")
            P.tono(br & (b >= 115), 1.2)
            P.mat(br & (ruido3((*P.n, 1), 6, 90 + i)[..., 0] > 0.68), "bronceC", -0.3)
            greca(P, 113, -24, 24, 6, 3, -2.2, mats=("bronceV", "bronceC"))
        grieta(P, r, int(r.integers(-16, 16)), top - 3, int(r.integers(12, 26)), r.uniform(-0.4, 0.4))
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def copa(L, x0, y0, z0, x1, y1, z1, r, flecos=2, tono=0.0):
    """Nube plana de hojas: dos cajas cruzadas (orilla en escalón), tapa más chica encima y flecos colgando en la orilla."""
    dx, dz = max(3, (x1 - x0) // 6), max(3, (z1 - z0) // 6)
    L.cj(x0 + dx, y0, z0, x1 - dx, y1, z1, "arce", tono), L.cj(x0, y0 + 2, z0 + dz, x1, y1 - 1, z1 - dz, "arce", tono + 0.3)
    L.cj(x0 + dx + 4, y1, z0 + 5, x1 - dx - 4, y1 + 3, z1 - 5, "arce", tono + 0.9)
    for _ in range(flecos):
        w = int(r.integers(6, 12))
        if r.random() < 0.5:
            x = int(r.integers(x0 + dx, x1 - dx - w))
            z = z0 if r.random() < 0.5 else z1 - 3
            L.cj(x, y0 - int(r.integers(3, 7)), z, x + w, y0, z + 3, "arce", tono - 0.6)
        else:
            z = int(r.integers(z0 + dz, z1 - dz - w))
            x = x0 if r.random() < 0.5 else x1 - 3
            L.cj(x, y0 - int(r.integers(2, 5)), z, x + 3, y0 + 2, z + w, "arce", tono - 0.6)


def pinta_arce(L):
    r = L.r
    for lado in TODO5:
        P = L.piel(lado)
        M = P.mats("arce")
        if not M.any():
            continue
        g = gordo(r, P.n, 2)
        P.tono(M, np.where(g > 0.82, 2.2, np.where(g > 0.55, 0.9, np.where(g < 0.2, -1.8, 0))).astype(np.float32))
        if lado != "arriba":
            up = np.zeros_like(M)
            up[:, :-2] = M[:, 2:]
            dn = np.zeros_like(M)
            dn[:, 2:] = M[:, :-2]
            P.tono(M & ~up, 1.2), P.tono(M & ~dn, -1.8)
        else:
            E = M.copy()
            for d in (1, 2):
                E[d:] &= M[:-d]
                E[:-d] &= M[d:]
                E[:, d:] &= M[:, :-d]
                E[:, :-d] &= M[:, d:]
            P.tono(M & ~E & (g > 0.35), 1.3)
        T = P.mats("tronco")
        a, b = plano(P, 1)
        P.tono(T & (np.floor(a) % 3 == 0), -1.0)


def hojarasca(L, x0, z0, w, d, r, y=0):
    """Hojas caídas: mancha baja de orilla comida."""
    L.cj(x0 + 2, y, z0, x0 + w - 2, y + 1, z0 + d, "arce", float(r.choice([-1, 0, 1])))
    L.cj(x0, y, z0 + 2, x0 + w, y + 1, z0 + d - 2, "arce", float(r.choice([-1, 0, 1])))


def arce(chico=False):
    """Arce rojo viejo de 22 × 26 × 20 studs (cubitos de 1/4): tronco torcido y copa en cuatro nubes planas rojo‑naranja de orillas claras; hojas caídas al pie.
    El chico (11 × 13 × 11) crece en un macetón de piedra."""
    if chico:
        L = Lz(44, 52, 44, 962, mx=2, my=2, k=2.0)
        r = L.r
        L.cj(-9, 0, -9, 9, 3, 9, "zocalo", -0.4), L.cj(-11, 3, -11, 11, 9, 11, "zocaloC", 0), L.cj(-12, 9, -12, 12, 11, 12, "zocalo", 0.5), L.cj(-9, 10, -9, 9, 12, 9, "tronco", -1.5)
        rama(L, [(0, 12, 0), (3, 22, 1), (-2, 30, -1)], 5, 3, paso=2)
        rama(L, [(3, 22, 1), (10, 30, 4)], 3, 2, paso=2)
        copa(L, -22, 28, -20, 6, 35, 10, r, 2), copa(L, -4, 35, -8, 22, 42, 22, r, 2, 0.4), copa(L, -12, 42, -14, 10, 48, 6, r, 1, 0.8)
        L.cj(-16, 9, -14, -10, 12, -8, "arce", 0.5), hojarasca(L, 8, -22, 12, 8, r), hojarasca(L, -22, 10, 10, 10, r)
        piedra_p(L, CUATRO, (5, 5), (8, 14), musgo_=0.5, mug=0)
    else:
        L = Lz(88, 104, 80, 961, mx=2, my=2, k=2.0)
        r = L.r
        L.cj(-12, 0, -8, 10, 4, 12, "tronco", -1.2), L.cj(-18, 0, -2, -10, 2, 6, "tronco", -1.5), L.cj(8, 0, -12, 16, 2, -4, "tronco", -1.5)
        rama(L, [(0, 2, 2), (4, 18, 2), (-6, 34, -2), (-2, 52, 4)], 13, 7)
        rama(L, [(-6, 34, -2), (-24, 46, -8)], 6, 4)
        rama(L, [(-2, 50, 4), (18, 60, 12)], 6, 4)
        rama(L, [(-2, 52, 4), (-2, 72, -4)], 6, 4)
        copa(L, -44, 46, -32, -4, 57, 8, r, 3)
        copa(L, 2, 58, -8, 44, 69, 38, r, 3, 0.3)
        copa(L, -28, 72, -30, 24, 83, 14, r, 3, 0.6)
        copa(L, -14, 87, -12, 20, 96, 18, r, 1, 1.0)
        L.cj(-4, 99, -2, 10, 104, 8, "arce", 1.6)
        for x0, z0, w, d in ((-38, -38, 18, 10), (12, -40, 16, 8), (22, 16, 18, 14), (-42, 12, 12, 12), (-10, -24, 10, 8)):      # hojas caídas
            hojarasca(L, x0, z0, w, d, r)
    pinta_arce(L)
    acabado(L)
    return pieza(P_(L.sin_piso()))


def farol_piedra():
    """Farol de piedra de 4.5 × 11 × 4.5 studs (cubitos de 3/16): basa, poste, lucernario encendido, sombrero de puntas alzadas y musgo."""
    L = Lz(24, 59, 24, 971, mx=1, my=1, k=1.5)
    r = L.r
    L.cj(-12, 0, -12, 12, 4, 12, "zocalo", -0.4), L.cj(-9, 4, -9, 9, 8, 9, "zocaloC", 0.2)
    L.cj(-4, 8, -4, 4, 27, 4, "zocalo", 0.3), L.cj(-5, 16, -5, 5, 19, 5, "zocaloC", 0.6)
    L.cj(-9, 27, -9, 9, 31, 9, "zocaloC", 0.4)
    L.cj(-7, 31, -7, 7, 43, 7, "farolA"), L.cj(-4, 33, -8, 4, 41, 8, "farolC"), L.cj(-8, 33, -4, 8, 41, 4, "farolC")
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 8, sx * 5))
            z0, z1 = sorted((sz * 8, sz * 5))
            L.cj(x0, 31, z0, x1, 43, z1, "zocalo", 0.3)
            x0, x1 = sorted((sx * 12, sx * 9))
            z0, z1 = sorted((sz * 12, sz * 9))
            L.cj(x0, 45, z0, x1, 48, z1, "zocaloC", 0.8)
    L.cj(-12, 43, -12, 12, 46, 12, "zocalo", 0), L.cj(-9, 46, -9, 9, 49, 9, "zocalo", 0.4), L.cj(-5, 49, -5, 5, 52, 5, "zocaloC", 0.6)
    L.cj(-2, 52, -2, 2, 55, 2, "zocalo", 0.4), L.cj(-3, 55, -3, 3, 59, 3, "zocaloC", 0.9)
    piedra_p(L, CUATRO, (4, 4), (6, 10), musgo_=1.0, mug=3)
    acabado(L)
    return pieza(P_(L.sin_piso()))


def leon_roto():
    """Guardián de piedra de 10 × 12 × 9 studs (cubitos de 3/16): león‑dragón sentado sobre su base, con media cara partida y el pedazo caído."""
    L = Lz(52, 64, 48, 975, mx=2, my=2, k=1.5)
    r = L.r
    L.cj(-26, 0, -24, 26, 5, 24, "zocalo", -0.4), L.cj(-23, 5, -22, 23, 12, 22, "zocalo", 0.1), L.cj(-24, 10, -23, 24, 12, 23, "zocaloC", 0.5)
    leon(L, 0, 12, 2, 1.7, roto=True)
    L.cj(12, 12, -22, 22, 19, -14, "zocaloC", 0.5), L.cj(-22, 12, -21, -16, 15, -16, "zocaloC", 0)      # el pedazo de cara, caído
    piedra_p(L, CUATRO, (5, 7), (10, 18), mats=("zocalo",), musgo_=0.7, mug=3)
    cara_leon(L, 0, 12, 2, 1.7)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        zc = P.mats("zocaloC")
        P.tono(zc & (b > 30) & ((np.floor(a / 3) + np.floor(b / 3)) % 2 == 0), -0.9)                     # rizos de la melena
        P.tono(zc & (ruido3((*P.n, 1), 8, 33)[..., 0] > 0.62), -0.7)
        escurre(P, r, (0, 0, 1, 2, 4, 6), 0.9, corte=0.46, mat="musgoN", sobre=("zocaloC", "zocalo"))
        grieta(P, r, int(r.integers(-10, 10)), 50, 18, r.uniform(-0.3, 0.3))
    acabado(L)
    return pieza(P_(L.sin_piso()))


def estandarte():
    """Estandarte de 6 × 19 × 1.6 studs (cubitos de 3/16): asta roja con remate de oro, travesaño y tela púrpura rasgada con el rombo y la greca del dragón."""
    L = Lz(32, 101, 8, 981, mx=1, my=1, k=1.5)
    r = L.r
    L.cj(-16, 0, -4, -7, 3, 4, "zocalo", -0.3), L.cj(-14, 3, -3, -9, 5, 3, "zocaloC", 0.3)
    L.cj(-13, 5, -1, -10, 94, 2, "laca", 0)
    L.cj(-14, 94, -2, -9, 97, 3, ORO, 0), L.cj(-13, 97, -1, -10, 101, 2, ORO, 0.6)
    L.cj(-13, 86, 0, 16, 89, 1, "lacaO", 0.6), L.cj(14, 85, -1, 16, 90, 2, ORO, 0.3)
    w = 24
    fleco = np.repeat(r.integers(0, 10, w // 3 + 1), 3)[:w] + np.repeat(r.integers(0, 2, w // 6 + 1) * r.integers(4, 12, w // 6 + 1), 6)[:w]
    for i in range(w):
        L.cj(-9 + i, 26 + int(fleco[i]), 0, -8 + i, 86, 1, "telaC", 0)
    L.quita(2, 40, 0, 5, 46, 1), L.quita(-6, 58, 0, -4, 62, 1)
    laquear(L, TODO5, 31)
    for k, lado in enumerate(("frente", "atras")):
        P = L.piel(lado)
        s = 1 if lado == "frente" else -1
        estandarte_p(P, None, s * 3, 26, 86, 24, k)
    acabado(L)
    return pieza(P_(L.sin_piso()))


def caja_ofrenda():
    """Mesa de ofrendas de 8 × 4.5 × 6 studs (cubitos de 1/8): mesa baja laqueada con incensario de bronce (apagado), monedas, frutas de jade y rollos."""
    L = Lz(64, 36, 48, 985, mx=1, my=1, k=1.0)
    r = L.r
    L.cj(-32, 14, -24, 32, 18, 24, "laca", 0), L.cj(-29, 9, -21, 29, 14, 21, "lacaO", 0.3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 30, sx * 23))
            z0, z1 = sorted((sz * 22, sz * 15))
            L.cj(x0, 0, z0, x1, 14, z1, "laca", -0.3)
    L.cj(-10, 14, -25, 10, 19, 25, "telaC", 0), L.cj(-10, 6, -25, 10, 14, -24, "telaC", 0)                     # camino de mesa
    L.cj(-8, 19, -8, 8, 22, 8, "bronceV", -0.4), L.cj(-10, 22, -10, 10, 28, 10, "bronceV", 0.2), L.cj(-11, 26, -11, 11, 28, 11, "bronceC", 0.6)   # incensario
    L.cj(-7, 28, -7, 7, 31, 7, "bronceV", 0.6), L.cj(-4, 31, -4, 4, 33, 4, "bronceV", 0), L.cj(-2, 33, -2, 2, 36, 2, ORO, 0.6)
    L.cj(-13, 22, -3, -10, 25, 3, "bronceC", 0.3), L.cj(10, 22, -3, 13, 25, 3, "bronceC", 0.3)
    L.cj(-28, 18, -16, -14, 20, -2, HUESO, -0.5)                                                               # plato con frutas de jade
    for x, z, s, t in ((-25, -13, 5, 0), (-20, -9, 5, 0.6), (-24, -7, 4, -0.5)):
        L.cj(x, 20, z, x + s, 20 + s, z + s, "tejaJ", t)
    L.cj(-21, 24, -10, -18, 28, -7, "tejaJ", 1.2)
    for x, z, h in ((16, -18, 3), (21, -16, 5), (25, -19, 2), (18, -12, 2), (24, -11, 1)):                    # monedas
        L.cj(x, 18, z, x + 4, 18 + h, z + 4, ORO, 0.3 * h - 0.4)
    for z, y, t in ((8, 18, 0), (13, 18, 0.4), (10, 22, 0.8)):                                                 # rollos
        L.cj(12, y, z, 30, y + 4, z + 4, HUESO, t), L.cj(11, y, z, 13, y + 4, z + 4, "lacaO", 0.6), L.cj(29, y, z, 31, y + 4, z + 4, "lacaO", 0.6)
    L.cj(-28, 18, 8, -18, 27, 16, "maderaV", 0)                    # cajita
    laquear(L, TODO5, 41, madera=0.84)
    F = L.piel("frente")
    estandarte_p(F, None, 0, 6, 19, 20, 0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        P.tono(P.mats(ORO) & (b > 18) & (np.floor(b) % 2 == 0), -1.6)
        P.mat(P.mats("bronceV") & (ruido3((*P.n, 1), 5, 44)[..., 0] > 0.66), "bronceC", -0.4)
        P.tono(P.mats(HUESO) & (np.floor(a) % 6 == 0) & (b > 18), -1.2)
    T = L.piel("arriba")
    a, b = plano(T, 1)
    T.mat(T.mats("telaC") & ((np.abs(a) == 7.5) | (np.abs(a) == 8.5)), ORO, -0.2)
    acabado(L)
    return pieza(P_(L.sin_piso()))


# ═════════════════════════ EL PISO ═════════════════════════
def losa(tipo="lisa"):
    """Losa de 16 × 0.5 × 16 studs (cubitos de 1/4), cara de arriba plana a 0.25. Pizarra gris verdosa clara.
    lisa: cuatro losas en molinete y un taco al centro. rota: lajas irregulares, rajada y hundida en una esquina, con pasto y hojas de arce en las juntas.
    nube: con una nube de jade claro incrustada y filete de oro."""
    L = Lz(64, 2, 64, 991 + ("lisa", "rota", "nube").index(tipo), mx=1, my=1, k=2.0)
    r = L.r
    L.cj(-32, 0, -32, 32, 2, 32, "pizarraC")
    P = L.piel("arriba")
    a, b = plano(P, 1)
    if tipo == "lisa":
        empedrado(P, r, [(-32, -32, 6, -6), (6, -32, 32, 6), (-6, 6, 32, 32), (-32, -6, -6, 32), (-6, -6, 6, 6)])
        P.tono(P.rect(-3, -3, 3, 3), -1.0)
    elif tipo == "nube":
        empedrado(P, r, [(-32, -32, 0, -20), (0, -32, 32, -20), (-32, -20, -20, 20), (20, -20, 32, 20), (-32, 20, 0, 32), (0, 20, 32, 32), (-20, -20, 20, 20)])
        D = DR.nube(19, 3, 7)
        P.mat(P.rect(-17, -14, 17, 14) & ~P.rect(-16, -13, 16, 13), ORO, -0.5)
        P.mat(P.pon(D, 0, 0), JC, 0.6)
        S = P.pon(D, 0, 0)
        E = np.zeros_like(S)
        E[:, :-1] = S[:, 1:]
        P.tono(E & ~S & P.rect(-16, -13, 16, 13), -1.6)
    else:
        lajas = ND.partir(np.random.default_rng(23), -32, -32, 32, 32, 12, 26)
        empedrado(P, r, lajas)
        hund = (a + b * 0.6 > 22) | ((a > 14) & (b > 6))
        hund = bloque(hund, 4) & P.ok
        i = P.idx(hund)
        L.m[i] = AIRE
        P = L.piel("arriba")
        P.tono(hund, -1.2)
        grieta(P, r, -30, 4, 44, 1.0, -0.35, -3.0, 2), grieta(P, r, -6, -30, 26, 0.3, 1.0, -3.0, 1)
        n = ruido3((*P.n, 1), 5, 7)[..., 0]
        osc = np.zeros(P.n, bool)
        osc[P.ok] = L.t[P.idx(P.ok)] < -2
        P.mat(osc & (n > 0.5), "musgoN", tonos_hoja(r, P.n))
        for x0, z0 in ((-20, 10), (4, -18), (22, 18), (-8, 26), (16, -4)):                 # hojas de arce
            P.mat(P.rect(x0, z0, x0 + 2, z0 + 2) | P.rect(x0 + 1, z0 - 1, x0 + 3, z0 + 1), "arce", float(r.choice([0, 1, 2])))
    n1 = ruido3((*P.n, 1), 14, 3)[..., 0]
    P.tono(P.mats("pizarraC") & (n1 > 0.64), -0.5), P.tono(P.mats("pizarraC") & (n1 < 0.3), 0.4)
    for lado in CUATRO:
        Q = L.piel(lado)
        Q.tono(Q.ok, -1.4)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)))


def lecho():
    """El lecho del dragón: medallón de 44 × 0.5 × 44 studs (cubitos de 1/4), cara de arriba plana a 0.25: aro de jade con nubes, filete de oro,
    aro de hueso con greca y, al centro, el dragón enroscado visto desde arriba con su perla (la única luz); lo parten cuatro huellas de garra."""
    L = Lz(176, 2, 176, 995, mx=1, my=1, k=2.0)
    r = L.r
    G = L.gemelo(0.1)
    L.cj(-88, 0, -88, 88, 2, 88, "pizarraC")
    P = L.piel("arriba")
    empedrado(P, r, [(-88, -88, -44, -44), (44, -88, 88, -44), (-88, 44, -44, 88), (44, 44, 88, 88), (-44, -88, 44, -60), (-44, 60, 44, 88), (-88, -44, -60, 44), (60, -44, 88, 44)])
    a, b = plano(P, 2)          # pixel gordo de medio stud
    a, b = a / 2, b / 2
    ro = np.hypot(a, b)
    fi = np.arctan2(b, a) % (2 * np.pi)
    P.mat(ro <= 44, "tejaJ", -0.6)
    P.mat((ro <= 44) & (ro > 42.6), ORO, -1.6)
    P.mat((ro <= 37.5) & (ro > 36), ORO, -1.2)
    P.mat(ro <= 36, HUESO, -2.2)
    P.mat((ro <= 29.5) & (ro > 28.5), ORO, -1.4)
    P.mat(ro <= 28.5, HUESO, -0.4)
    # greca en el aro de hueso y nubes en el de jade
    sec = np.floor(fi / (2 * np.pi) * 24)
    P.tono((ro > 30.5) & (ro <= 34.5) & (sec % 2 == 0) & ((fi / (2 * np.pi) * 24) % 1 > 0.2), -1.8)
    P.tono((ro > 31.6) & (ro <= 33.4) & (sec % 2 == 0) & ((fi / (2 * np.pi) * 24) % 1 > 0.45), 1.8)
    P.tono((ro > 38.5) & (ro <= 41.5) & (np.floor(fi / (2 * np.pi) * 16) % 2 == 0), 1.6)
    # el dragón: espiral que sale del centro (cabeza) y da vuelta y media
    c0, r0, tmax = 2.25, 8.0, 2 * np.pi * 1.58
    cuerpo, lomo, tt, dd = np.zeros(P.n, bool), np.zeros(P.n, bool), np.zeros(P.n, np.float32), np.zeros(P.n, np.float32)
    for n in range(3):
        th = fi + 2 * np.pi * n
        w = 9.0 - 5.0 * (th / tmax)
        d = ro - (r0 + c0 * th)
        si = (th <= tmax) & (np.abs(d) < w / 2) & (ro <= 28)
        cuerpo |= si
        lomo |= si & (np.abs(d) < 1.1)
        tt[si], dd[si] = (th + np.zeros(P.n))[si], d[si]
    cab = (np.abs(a - 8.5) < 5.5) & (b > -10) & (b < 2) | (np.abs(a - 8.5) < 3.5) & (b > -15) & (b <= -10)       # cabeza y hocico
    cuernos = ((np.abs(a - 4.5) < 1.1) | (np.abs(a - 12.5) < 1.1)) & (b > 1) & (b < 7) | ((np.abs(a - 3) < 1.1) | (np.abs(a - 14) < 1.1)) & (b > -14) & (b < -11)
    patas = np.zeros(P.n, bool)
    for th in (2.3, 4.6, 7.0, 9.0):
        rr = r0 + c0 * th
        for s in (-1, 1):
            px, pz = (rr + s * 5.2) * math.cos(th), (rr + s * 5.2) * math.sin(th)
            patas |= (np.abs(a - px) < 2.2) & (np.abs(b - pz) < 2.2)
    P.mat((cuerpo | cab | patas) & (ro <= 28), "tejaJ", -0.4)
    P.tono(cab, 1.2)
    P.tono(cuerpo & ((np.floor(tt * (r0 + c0 * tt) / 2.4) + np.floor(dd / 1.5)) % 2 == 0), -1.5)
    P.mat(lomo & ~cab, ORO, -0.8)
    P.mat(cuernos, ORO, -0.6)
    P.tono(patas & ~cuerpo, -1.0)
    P.tono(cab & (((np.abs(a - 5.5) < 1.1) | (np.abs(a - 11.5) < 1.1)) & (np.abs(b + 5) < 1.1)), -6)                   # ojos
    todo = (cuerpo | cab | patas | cuernos) & (ro <= 28)
    borde = todo & ~(np.roll(todo, 2, 0) & np.roll(todo, -2, 0) & np.roll(todo, 2, 1) & np.roll(todo, -2, 1))
    P.tono(borde & P.mats("tejaJ"), -3.0)
    # la perla
    perla = (np.abs(a) < 2) & (np.abs(b) < 2)
    P.mat((np.abs(a) < 3) & (np.abs(b) < 3), ORO, -1.0)
    P.luz(G, perla, "farolA", surco=0)
    # las cuatro huellas de garra: tres tajos cada una, hundidos un cubito
    a1, b1 = plano(P, 1)
    for q in (40, 130, 215, 310):
        ang = math.radians(q)
        ux, uz = math.cos(ang), math.sin(ang)
        for j in (-1, 0, 1):
            cx, cz = 52 * ux - j * 9 * uz, 52 * uz + j * 9 * ux
            s = (a1 - cx) * ux + (b1 - cz) * uz
            d = -(a1 - cx) * uz + (b1 - cz) * ux
            largo = 24 - 5 * abs(j)
            taj = (np.abs(s) < largo) & (np.abs(d) < 3.4 * (1 - np.abs(s) / (largo + 8)))
            taj = bloque(taj, 4) & P.ok
            i = P.idx(taj)
            L.m[i] = AIRE
            L.t[i[0], i[1] - 1, i[2]] = -3.6
    filos_ = L.piel("arriba")
    for lado in CUATRO:
        Q = L.piel(lado)
        Q.tono(Q.ok, -1.4)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


# ═════════════════════════ LO QUE SE VE AFUERA ═════════════════════════
def pinta_lejos(L, mats, lados=TODO5, sem=5, f=0.9):
    for lado in lados:
        P = L.piel(lado)
        M = P.mats(*mats)
        if not M.any():
            continue
        P.tono(M & (ruido3((*P.n, 1), 9, sem)[..., 0] > 0.58), -f)
        P.tono(M & (ruido3((*P.n, 1), 7, sem + 4)[..., 0] > 0.7), f * 0.7)
    ND.filos(L, lados, 0.7, 0.8, 0.9, mats=mats)


def nevar(L, mat="nieve", sobre=("rocaA",), lleno=0.7, sem=3, desde=None):
    P = L.piel("arriba")
    M = P.mats(*sobre)
    M &= ruido3((*P.n, 1), 6, sem)[..., 0] < 0.25 + 0.6 * lleno
    if desde is not None:
        M &= (P.d - L.cy) >= desde
    P.mat(M, mat, (ruido3((*P.n, 1), 4, sem + 1)[..., 0] > 0.6) * 1.0)


def pino(L, x, y, z, h=9, s=1):
    L.cj(x, y, z, x + 1, y + h, z + 1, "tronco", -1)
    L.cj(x - 3, y + h - 5, z - 2, x + 3, y + h - 3, z + 3, "pino", 0)
    L.cj(x - 2 + s, y + h - 2, z - 1, x + 3 + s, y + h, z + 2, "pino", 0.8)
    L.cj(x - 1 - 2 * s, y + h - 8, z - 1, x + 2 - 2 * s, y + h - 7, z + 2, "pino", -0.6)


def pico():
    """Pico de 54 × 70 × 46 studs (cubitos de 1/2): piedra gris azulada en repisas, pinos torcidos, nieve arriba y niebla en la base."""
    L = Lz(108, 140, 92, 1001, mx=1, my=1, k=4.0)
    for x0, y0, z0, x1, y1, z1, t in ((-26, 0, -24, 30, 50, 28, 0), (-18, 50, -18, 22, 84, 20, 0.3), (-10, 84, -12, 14, 112, 12, 0.6), (-4, 112, -8, 8, 130, 6, 0.9), (0, 130, -4, 6, 140, 2, 1.2),
                                      (-54, 0, -34, -22, 30, 22, -0.4), (-48, 30, -26, -28, 58, 8, -0.1), (-44, 58, -20, -34, 76, -2, 0.4), (28, 0, -20, 54, 40, 40, -0.3), (34, 40, -6, 50, 66, 30, 0.2),
                                      (38, 66, 4, 46, 88, 20, 0.6), (-10, 0, -46, 30, 22, -24, -0.5), (-40, 0, 20, 4, 36, 46, -0.2), (4, 22, -38, 22, 40, -24, 0)):
        L.cj(x0, y0, z0, x1, y1, z1, "rocaA", t)
    for x0, z0, x1, z1, h in ((-54, -46, -12, -30, 6), (28, -40, 54, -18, 5), (-54, 20, -38, 46, 4), (0, 38, 54, 46, 5)):     # niebla al pie
        L.cj(x0, 0, z0, x1, h, z1, "nubeL", 1.5)
    for x, y, z, h, s in ((-52, 30, -30, 10, 1), (-30, 58, 2, 9, -1), (42, 40, -16, 11, 1), (24, 22, -44, 9, 1), (18, 84, -16, 7, -1)):
        pino(L, x, y, z, h, s)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        P.tono(P.mats("rocaA") & (np.floor(b / 7) % 2 == 0) & (ruido3((*P.n, 1), 12, 8)[..., 0] > 0.4), -0.6)       # estratos
    nevar(L, lleno=0.8, desde=44)
    pinta_lejos(L, ("rocaA", "pino", "nieve", "nubeL"), sem=11, f=0.7)
    return pieza(P_(L.sin_piso()))


def pagoda():
    """Pagoda lejana de 26 × 62 × 26 studs (cubitos de 1/2): cinco techos de jade sobre una aguja de roca, con ventanitas ámbar encendidas."""
    L = Lz(52, 124, 52, 1005, mx=1, my=1, k=4.0)
    for x0, y0, z0, x1, y1, z1, t in ((-14, 0, -14, 14, 22, 14, -0.3), (-11, 22, -11, 11, 40, 11, 0.1), (-14, 40, -14, 14, 46, 14, 0.5), (-22, 0, -8, -12, 14, 12, -0.5),
                                      (10, 0, -20, 22, 26, -4, -0.2), (-6, 0, 10, 12, 30, 22, 0)):
        L.cj(x0, y0, z0, x1, y1, z1, "rocaA", t)
    pino(L, -20, 14, 4, 8, 1)
    y = 46
    for i in range(5):
        w = 11 - i
        e = 23 - 2 * i
        L.cj(-w, y, -w, w, y + 8, w, "cal" if i % 2 == 0 else "laca", 0)
        for ex, ez in ((0, -1), (1, 0), (0, 1), (-1, 0)):         # ventanitas
            if ex == 0:
                z0 = ez * w - (1 if ez > 0 else 0)
                L.cj(-2, y + 2, z0, 2, y + 6, z0 + 1, "farolA")
            else:
                x0 = ex * w - (1 if ex > 0 else 0)
                L.cj(x0, y + 2, -2, x0 + 1, y + 6, 2, "farolA")
        L.cj(-e, y + 8, -e, e, y + 9, e, ORO, -0.6)
        L.cj(-e + 1, y + 9, -e + 1, e - 1, y + 10, e - 1, "tejaJ", -0.2), L.cj(-e + 5, y + 10, -e + 5, e - 5, y + 12, e - 5, "tejaJ", 0.5)
        for sx in (-1, 1) if i < 2 else ():
            for sz in (-1, 1):
                x0, x1 = sorted((sx * (e + 2), sx * (e - 1)))
                z0, z1 = sorted((sz * (e + 2), sz * (e - 1)))
                L.cj(x0, y + 9, z0, x1, y + 11, z1, ORO, 0.5)
        y += 12
    L.cj(-4, y, -4, 4, y + 3, 4, "tejaJ", 0.9), L.cj(-1, y + 3, -1, 1, 124, 1, ORO, 0.5), L.cj(-2, y + 7, -2, 2, y + 9, 2, ORO, 0.9), L.cj(-2, y + 12, -2, 2, y + 13, 2, ORO, 0.9)
    nevar(L, lleno=0.5, desde=20)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        P.mat(P.mats("cal") & (np.abs(a) > 6) & (np.abs(a) < 30) & (np.abs(np.abs(a) - (10.5 - np.floor((b - 46) / 12))) < 1.2), "laca", -0.3)
    pinta_lejos(L, ("rocaA", "pino", "nieve", "cal", "laca", "tejaJ"), sem=13, f=0.6)
    resplandor(L)
    return pieza(P_(L.sin_piso()))


def nube():
    """Trozo de mar de nubes de 70 × 12 × 40 studs (cubitos de 1/2): bloques planos y escalonados, lila azulado con las crestas casi blancas. Sin luz."""
    L = Lz(140, 24, 80, 1009, mx=1, my=1, k=4.0)
    for x0, z0, x1, z1, y0, y1, t in ((-70, -30, 50, 34, 0, 8, -0.6), (-40, -40, 70, 20, 0, 6, -1.0), (-60, 20, 20, 40, 0, 5, -1.2), (-52, -18, 20, 26, 8, 14, 0.6), (0, -30, 56, 10, 6, 12, 0.3),
                                      (-36, -8, 0, 16, 14, 20, 1.8), (16, -22, 40, 2, 12, 18, 1.6), (-24, -2, -8, 10, 20, 24, 3.0), (-66, -6, -52, 14, 8, 11, 0.8), (40, 10, 62, 28, 6, 10, 0.5)):
        L.cj(x0, y0, z0, x1, y1, z1, "nubeL", t)
    for lado in TODO5:
        P = L.piel(lado)
        M = P.mats("nubeL")
        if lado == "arriba":
            P.tono(M, 1.3)
            P.tono(M & (ruido3((*P.n, 1), 8, 4)[..., 0] > 0.6), 0.8)
        else:
            a, b = plano(P, 1)
            P.tono(M & (np.floor(b / 2) % 3 == 0), -0.5)
    ND.filos(L, TODO5, 0.9, 0.8, 1.6, mats=("nubeL",))
    L.esconder("abajo", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()))


def puente():
    """Puente colgante de 12 × 10 × 60 studs (cubitos de 1/2): tablas entre dos pares de postes, con la mitad caída y colgando."""
    L = Lz(24, 8, 120, 1013, mx=1, my=1, bajo=12, k=4.0)
    for z0, z1 in ((-60, -56), (56, 60)):
        for sx in (-1, 1):
            x0, x1 = sorted((sx * 12, sx * 9))
            L.cj(x0, -3, z0, x1, 8, z1, "tablaP", 0.4)
        L.cj(-12, -3, z0, 12, 0, z1, "rocaA", 0)
    for i, (z0, z1, y) in enumerate(((-56, -44, -1), (-44, -32, -2), (-32, -18, -3), (-18, -4, -4), (44, 56, -1), (34, 44, -2))):       # tablas en tramos, con comba
        L.cj(-8, y, z0, 8, y + 1, z1, "tablaP", 0.3 * (i % 2))
        for sx in (-1, 1):       # pasamanos
            x0, x1 = sorted((sx * 10, sx * 9))
            L.cj(x0, y + 6, z0, x1, y + 7, z1, "tablaP", -1.2)
            L.cj(x0, y + 1, z0 + 5, x1, y + 6, z0 + 6, "tablaP", -1.2)
    L.cj(-8, -12, -4, 8, -4, -3, "tablaP", -0.3), L.cj(-8, -9, 33, 6, -2, 34, "tablaP", -0.5)             # lo que cuelga
    for lado in ("arriba", "frente", "atras", "abajo"):
        P = L.piel(lado)
        a, b = plano(P, 1)
        M = P.mats("tablaP")
        P.tono(M & (np.floor(b) % 3 == 0), -2.0) if lado in ("arriba", "abajo") else P.tono(M & (np.floor(b) % 3 == 0) & (b < -2), -2.0)
    pinta_lejos(L, ("tablaP", "rocaA"), sem=15, f=0.5)
    return pieza(P_(L))


# ═════════════════════════ LA ENTRADA ═════════════════════════
def campanario():
    """Campanario viejo de 26 × 32 × 26 studs (cubitos de 1/4), comido por la selva: basamento de 1 stud con tres escalones al frente (−Z), cuatro columnas rojas
    descascaradas, techo doble de jade (una esquina caída), enredaderas, un arce chico a un lado y dos leones‑dragón en la escalera.
    Hueco libre de 13 × 13 a ras del basamento; la viga y el gancho de oro al centro, a 15 studs (ahí cuelga la Campana)."""
    L = Lz(104, 128, 104, 1021, mx=2, my=2, k=2.0)
    r = L.r
    L.cj(-48, 0, -40, 48, 4, 48, "zocalo", 0)
    for i in range(3):
        L.cj(-30, 0, -52 + 4 * i, 30, 1 + i, -40, "zocaloC", 0.3 * i - 0.2)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 42, sx * 30))
        L.cj(x0, 0, -52, x1, 6, -40, "zocalo", 0.3)
        leon(L, sx * 36, 6, -45, 0.42, roto=False)
        cara_leon(L, sx * 36, 6, -45, 0.42)
        for sz in (-1, 1):
            columna(L, sx * 31, sz * 31 + 4, 4, 70, 10, 5)
    L.cj(-38, 64, -34, 38, 70, 42, "laca", -0.3), L.quita(-33, 64, -29, 33, 70, 37)
    L.cj(-36, 62, 1, 36, 68, 7, "lacaO", 0.5)                                    # la viga de la campana
    L.cj(-1, 60, 3, 1, 62, 5, ORO, 0.5), L.cj(-2, 61, 2, 2, 62, 6, ORO, 0)        # el gancho, en (0, 15, 1)
    b1, y1 = techo(L, -46, 46, -41, 49, 70, [(0, 3), (5, 4), (7, 4), (7, 3)], pg=10, ps=4, pn=4, avanza=3, puntas=((1, 1), (-1, 1), (-1, -1)))
    L.cj(-22, y1, -18, 22, 98, 26, "cal", 0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 24, sx * 18))
            z0, z1 = sorted((sz * 24 + 4, sz * 18 + 4))
            L.cj(x0, y1, z0, x1, 98, z1, "laca", 0)
    b2, y2 = techo(L, -32, 32, -28, 36, 98, [(0, 3), (6, 4), (6, 4), (6, 3), (5, 3)], pg=8, ps=3, pn=4, avanza=3)
    L.cj(-4, y2, 0, 4, y2 + 4, 8, ORO, -0.3), L.cj(-2, y2 + 4, 2, 2, 124, 6, ORO, 0.4), L.cj(-4, 120, 0, 4, 124, 8, ORO, 0.8), L.cj(-1, 124, 3, 1, 128, 5, ORO, 0.5)
    # la esquina caída (frente derecha) y sus tejas en el piso
    L.quita(28, 70, -48, 54, 92, -22), L.quita(16, 70, -48, 28, 80, -36), L.quita(40, 70, -22, 54, 80, -10)
    for x0, z0, w, d, h, m in ((32, -50, 10, 6, 3, "tejaJ"), (44, -44, 8, 8, 5, "tejaJ"), (40, -34, 10, 5, 2, "tejaJ"), (34, -42, 6, 4, 6, "lacaO"), (46, -52, 6, 4, 2, ORO)):
        L.cj(x0, 0, z0, x0 + w, h, z0 + d, m, float(r.choice([-0.5, 0, 0.5])))
    # enredaderas y el arce que creció a un lado
    for x0, y0, z0, x1, y1, z1 in ((-50, 64, -44, -40, 74, -36), (-48, 56, -43, -42, 64, -38), (-44, 44, 38, -36, 66, 42), (20, 86, -30, 34, 96, -24), (24, 96, -28, 30, 100, -24),
                                   (-34, 98, 30, -22, 103, 38), (28, 4, 42, 40, 14, 48), (32, 14, 43, 38, 22, 47), (-46, 4, -40, -40, 12, -34)):
        L.mata(x0, y0, z0, x1, y1, z1, "hoja")
    rama(L, [(-46, 0, 20), (-44, 18, 24), (-46, 34, 18)], 7, 4, paso=2)
    copa(L, -52, 32, 2, -30, 41, 34, r, 2), copa(L, -50, 44, 12, -34, 50, 30, r, 1, 0.6)
    # ── pintura ──
    piedra_p(L, CUATRO, (4, 6), (10, 20), musgo_=1.2, verde="hoja")
    encalar(L, CUATRO, 23, 0.78)
    laquear(L, TODO5, 23, madera=0.70)
    pinta_arce(L)
    for lado in CUATRO:
        P = L.piel(lado)
        escurre(P, r, (0, 0, 2, 4, 7, 11, 16), 1.0, corte=0.52, mat="hoja", sobre=LACAS + ("cal", "tejaJ", "adobe", "oro"))
    tapete(L.piel("arriba"), r, 0.22, mat="hoja", sobre=("tejaJ", "zocalo", "zocaloC"), orilla=1.0)
    acabado(L)
    return pieza(P_(L.sin_piso()))


TOPES = dict(MuroJadeA=900, MuroJadeB=900, Pabellon=2700, PuertaLuna=2700, Escalinata=600, CampanaMarco=900, Campana=700, PilarDragon=1300, PilarDragonRoto=800, ArceRojo=1300, ArceChico=600,
             FarolPiedra=420, LeonRoto=900, EstandarteJade=280, CajaOfrenda=480, LosaCima=200, LosaCimaRota=240, LosaNube=260, LechoDragon=1100, PicoCima=700, PagodaLejana=900, NubeCima=420,
             PuenteCima=500, Campanario=2700)
MEDIDAS = dict(MuroJadeA=(32, 15, 7), MuroJadeB=(32, 15, 7), Pabellon=(28, 40, 28), PuertaLuna=(52, 46, 12), Escalinata=(32, 14.25, 20), CampanaMarco=(15, 17, 7), Campana=(7.5, 9.5, 7.5),
               PilarDragon=(10, 26, 10), PilarDragonRoto=(10, 12, 10), ArceRojo=(22, 26, 20), ArceChico=(11, 13, 11), FarolPiedra=(4.5, 11, 4.5), LeonRoto=(10, 12, 9), EstandarteJade=(6, 19, 1.6),
               CajaOfrenda=(8, 4.5, 6), LosaCima=(16, 0.5, 16), LosaCimaRota=(16, 0.5, 16), LosaNube=(16, 0.5, 16), LechoDragon=(44, 0.5, 44), PicoCima=(54, 70, 46), PagodaLejana=(26, 62, 26),
               NubeCima=(70, 12, 40), PuenteCima=(12, 10, 60), Campanario=(26, 32, 26))
PIEZAS = {
    "MuroJadeA": lambda: muro("A"), "MuroJadeB": lambda: muro("B"), "Pabellon": pabellon, "PuertaLuna": puerta, "Escalinata": escalinata, "CampanaMarco": marco_campana, "Campana": campana,
    "PilarDragon": pilar, "PilarDragonRoto": lambda: pilar(True), "ArceRojo": arce, "ArceChico": lambda: arce(True), "FarolPiedra": farol_piedra, "LeonRoto": leon_roto,
    "EstandarteJade": estandarte, "CajaOfrenda": caja_ofrenda, "LosaCima": lambda: losa("lisa"), "LosaCimaRota": lambda: losa("rota"), "LosaNube": lambda: losa("nube"), "LechoDragon": lecho,
    "PicoCima": pico, "PagodaLejana": pagoda, "NubeCima": nube, "PuenteCima": puente, "Campanario": campanario,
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
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Cima_tmp"
    revisar(hacer("Cima", PIEZAS, TOPES, carpeta, solo))
    print(f"{time.time() - t0:.0f} s")
