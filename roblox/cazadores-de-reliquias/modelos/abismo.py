"""La Fosa del Abismo: la arena del Leviatán (templo hundido en una bolsa de aire) y su entrada (el barco encallado en la selva).
Un modelo: `Abismo`.

Uso: abismo.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Abismo.glb/.json con todo)
Con lista de piezas escribe en sal/Abismo_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.
Cada pieza trae su tamaño de cubito (`k`): 2 = cubitos de 1/4 de stud (paños, galeón, barco), 1.5 y 1 para lo que se ve de cerca.
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py, fundicion.py y nido.py; materiales del Leviatán."""
import sys
import math
from fundicion import *
import nido as ND
import leviatan as LV      # al final: sus materiales (bronce, hueso, coral, lona, alga, pizarra, espuma, celeste, claro) son los que mandan

# la piedra del templo: más clara y más verde que la escama del Leviatán (él se recorta encima)
material("muroA", Material(["#0F1B22", "#172A33", "#213B46", "#2D505C", "#3C6773", "#4F808A", "#6799A0", "#85B2B4", "#A8CAC7", "#CDE1D9"], 5, 0.0, 0.75, 0.8, 1.0))
material("muroB", Material(["#0D1D1C", "#152E2B", "#1F423D", "#2B5950", "#3A7164", "#4E8A79", "#67A38F", "#87BCA6", "#ABD3BF", "#D0E6D8"], 5, 0.0, 0.75, 0.8, 1.0))
material("muroC", Material(["#161D2A", "#222C3D", "#313E53", "#43536B", "#586A84", "#70839C", "#8C9EB3", "#ABBAC9", "#CDD7DF", "#E6ECEE"], 5, 0.0, 0.75, 0.8, 1.0))
material("sal", Material(["#33342B", "#4F5043", "#6D6D5B", "#8B8A74", "#A7A58D", "#BFBCA4", "#D3D0BA", "#E3E0CD", "#F0EEE0"], 4, 0.0, 0.9, 0.6, 0.9))
material("arena", Material(["#3F301B", "#5F4A29", "#80663A", "#A1844E", "#BFA166", "#D6BC82", "#E8D5A2", "#F4E7C2"], 4, 0.0, 1.0, 0.6, 0.6))
material("tabla", Material(["#1B1009", "#301D10", "#4A2E18", "#674222", "#855A2E", "#A2743E", "#BD9054", "#D5AD70", "#E8C994"], 4, 0.0, 0.9, 0.6, 0.9))
material("tablaG", Material(["#1C1814", "#302920", "#483D2E", "#62533E", "#7D6B51", "#998667", "#B4A181", "#CDBC9D", "#E2D4B8"], 4, 0.0, 0.95, 0.6, 0.9))
material("charco", Material(["#0A1A26", "#0F2838", "#16394D", "#1E4C63", "#28627A", "#387B93", "#5298AD"], 3, 0.0, 0.5, 0.3, 0.5))
material("agua", Material(["#0B3550", "#124A68", "#1B6282", "#2A7D9C", "#429AB5", "#62B5CB", "#8BCEDD", "#B4E4EE", "#D8F8FF"], 4, 0.0, 0.45, 0.15, 0.4))
material("algaHonda", Material(["#071513", "#0C211F", "#13312D", "#1B433C", "#26574D", "#346D5F", "#478574"], 3, 0.0, 0.9, 0.5, 0.6))
material("arenaHonda", Material(["#11181B", "#1B2529", "#273438", "#354547", "#465857", "#5A6E69"], 2, 0.0, 1.0, 0.6, 0.6))
material("coralHondo", Material(["#170C13", "#26141E", "#381D2A", "#4E2837", "#673646", "#834857"], 3, 0.0, 0.8, 0.6, 0.9))
MURO = ("muroA", "muroB", "muroC")
PIEDRA = MURO + ("sal",)
LUCES = ("celeste", "claro")
TODO5 = CUATRO + ("arriba",)
MADERAS = ("tabla", "tablaG", "madera")

OLA = letras("""
.#####..
.#...#..
.#.#.#..
.#.###..
.#......
########""")
OJO_S = letras("""
..###..
.#####.
###.###
.#####.
..###..""")


# ───────────── ayudas ─────────────
def filos(L, lados=CUATRO, luz=1.0, sombra=1.1, canto=1.2, mats=PIEDRA):
    ND.filos(L, lados, luz, sombra, canto, mats)


def bloques(P, r, alto=(14, 18), ancho=(26, 44), sobre=MURO, pesos=(0.55, 0.25, 0.2), zona=None, b0=0, var=(-0.8, -0.4, 0, 0, 0.4, 0.8), mats=None):
    """Sillares grandes PINTADOS, cada uno de su azul: canto de arriba claro, junta oscura abajo y a la derecha."""
    na, nb = P.n
    base = P.mats(*sobre)
    if zona is not None:
        base &= zona
    mats = mats or sobre
    b = b0 + P.c0[1]
    while b < nb:
        h = int(r.integers(alto[0], alto[1] + 1))
        a = -int(r.integers(0, ancho[1]))
        while a < na:
            w = int(r.integers(ancho[0], ancho[1] + 1))
            a0, a1, c0, c1 = max(a, 0), min(a + w, na), max(b, 0), min(b + h, nb)
            if a1 > a0 and c1 > c0:
                M = np.zeros(P.n, bool)
                M[a0:a1, c0:c1] = True
                M &= base
                if M.any():
                    P.mat(M, str(r.choice(mats, p=pesos)), float(r.choice(var)))
                    T = np.zeros(P.n, np.float32)
                    T[a0:a1, c1 - 1] += 1.0
                    T[a0, c0 + 1:c1 - 1] += 0.5
                    T[a1 - 1, c0:c1] -= 1.6
                    T[a0:a1, c0] -= 2.4
                    P.tono(M, T)
            a += w
        b += h


def mojar(P, alto=10, f=1.4, mats=PIEDRA, verde=3, r=None):
    """La piedra se oscurece hacia el agua y agarra una raya de alga en la orilla."""
    T = np.zeros(P.n, np.float32)
    for k in range(alto):
        T[:, min(P.n[1] - 1, P.c0[1] + k)] = -f * (1 - k / alto)
    P.tono(P.mats(*mats), T)
    if verde and r is not None:
        M = P.rect(-999, 0, 999, verde) & (ruido3((P.n[0], 1, 1), 9, int(r.integers(1 << 30)))[:, 0, 0] > 0.42)[:, None]
        P.mat(M, "alga", tonos_hoja(r, P.n), sobre=mats)


def percebes(P, r, a, b, n=8, radio=7, sobre=None):
    """Racimo de percebes PINTADO: cuadritos de hueso con su hoyo oscuro y sombra abajo."""
    for k in range(n):
        ang, d = r.uniform(0, 6.28), r.uniform(0, radio) * (k > 0)
        g = int(r.choice([2, 2, 3]))
        a0, b0 = int(round(a + d * math.cos(ang))), int(round(b + d * math.sin(ang) * 0.8))
        P.tono(P.rect(a0, b0 - 1, a0 + g, b0), -1.6)
        P.mat(P.rect(a0, b0, a0 + g, b0 + g), "hueso", float(r.choice([-1.6, -0.6, 0.4])), sobre=sobre)
        if g == 3:
            P.tono(P.rect(a0 + 1, b0 + 1, a0 + 2, b0 + 2), -5)
        else:
            P.tono(P.rect(a0, b0, a0 + 1, b0 + 1), -2.5)


def hilo(P, G, pts, g=2, mat="celeste", surco=-2.0):
    """Hilo de agua con luz, en tramos rectos."""
    M = P.hoja()
    for (a0, b0), (a1, b1) in zip(pts, pts[1:]):
        P.rect(min(a0, a1), min(b0, b1), max(a0, a1) + g, max(b0, b1) + g, M)
    P.luz(G, M, mat, surco=surco)
    return M


def salar(L, sobre=PIEDRA, lleno=0.8, sem=3, mat="sal", tono=0.0):
    """Costra de sal pintada sobre lo que mira al cielo."""
    P = L.piel("arriba")
    M = P.mats(*sobre)
    if lleno < 1:
        M &= ruido3((*P.n, 1), 9, sem)[..., 0] < 0.3 + 0.4 * lleno
    T = (ruido3((*P.n, 1), 6, sem + 1)[..., 0] > 0.6) * 0.5 - (ruido3((*P.n, 1), 7, sem + 2)[..., 0] > 0.6) * 0.6 + tono
    P.mat(M, mat, T)
    return M


def cenefa(P, a0, a1, b, esc=2, dt=-3.0, mats=("bronce", "cardenillo"), D=OLA, claro=1.2):
    """Greca de olas cuadradas PINTADA de a0 a a1 con la base en b (centradas)."""
    D2 = np.kron(D, np.ones((esc, esc), bool))
    M = P.hoja()
    a = a0
    while a + D2.shape[1] <= a1:
        P.pon(D2, a + D2.shape[1] / 2, b + D2.shape[0] / 2, M)
        a += D2.shape[1]
    ok = P.mats(*mats)
    P.tono(M & ok, dt)
    E = np.zeros_like(M)
    E[:, :-1] = M[:, 1:]
    P.tono(E & ~M & ok, claro)
    return M


def rama(L, pts, g0, g1, mat="coral", paso=4, t0=-0.5, t1=2.0):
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


def coral_arbol(L, x, y, z, g, alto, niveles=3, mat="coral", abre=None, t=-0.6):
    """Coral en cajas: tronco parado y, arriba, dos brazos que se abren y suben más delgados (cada caja ~10 triángulos)."""
    r = L.r
    L.cj(x - g // 2, y, z - g // 2, x + g - g // 2, y + alto, z + g - g // 2, mat, t)
    if niveles <= 1:
        b = L.b(x - g // 2, y + alto - 2, z - g // 2, x + g - g // 2, y + alto, z + g - g // 2)
        L.t[b[0]:b[3], b[1]:b[4], b[2]:b[5]] = 3.0
        return
    g2 = max(2, g - 2)
    ejes_ = abre or [(1, 0), (-1, 0), (0, 1), (0, -1)]
    k = r.permutation(len(ejes_))[:2]
    for i in k:
        dx, dz = ejes_[i]
        d = int(r.integers(g + 1, g + 5))
        yy = y + alto - int(r.integers(g2 + 1, max(g2 + 2, alto // 2)))
        x1, z1 = x + dx * d, z + dz * d
        L.cj(min(x, x1) - g2 // 2, yy, min(z, z1) - g2 // 2, max(x, x1) + g2 - g2 // 2, yy + g2, max(z, z1) + g2 - g2 // 2, mat, t + 0.6)
        coral_arbol(L, x1, yy, z1, g2, int(alto * r.uniform(0.6, 0.95)), niveles - 1, mat, None, t + 1.1)


def pinta_madera(L, lados=CUATRO, paso=4, mats=MADERAS, veta=0.6, dt=-2.0, tapa=True):
    for lado in lados:
        tablas(L.piel(lado), L.r, paso, mats, dt, horizontal=True, veta=veta)
    if tapa:
        tablas(L.piel("arriba"), L.r, paso, mats, dt, horizontal=False, veta=veta)


def brillo(L, G=None, sobre=PIEDRA + ("bronce", "cardenillo", "hueso", "arena", "tabla", "tablaG", "madera", "pizarra", "alga", "coral"), pasos=((1.6, 1), (0.8, 2))):
    """La luz celeste se pega a lo que tiene junto: aclara la piel vecina (sin cambiarle el material)."""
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


def a_mundo(p, k=1.0, en=(0, 0, 0), giro=(0, 0, 0), art=(0, 0, 0)):
    """Punto centrado de un lienzo → octavos de stud en la pieza (ya corrido y girado)."""
    v = np.array(p, float) * k + np.array(en, float)
    return np.array(girado(v, np.array(art, float), giro))


# ═════════════════════════ EL TEMPLO ═════════════════════════
def pilar(L, sx, h, ancho=18, zf=-14):
    """Pilar grueso del extremo (tapa la junta con el paño vecino): basa en dos escalones, fuste y banda."""
    x0, x1 = sorted((sx * 88, sx * (88 - ancho)))
    L.cj(x0, 0, zf, x1, h, 18, "muroA", -0.4)
    L.cj(x0, 0, -18, x1, 12, 18, "muroC", 0.2)
    L.cj(x0, 12, zf - 2, x1, 20, 18, "muroA", 0)
    L.cj(x0, 92, -18, x1, 104, 18, "muroC", 0.4)
    L.cj(x0, 104, zf - 2, x1, 108, 18, "muroA", 0.2)
    return x0, x1


def muro(tipo="A"):
    """Paño de 44 × 40 (A) o 44 × 44 (B) × 9 studs, cubitos de 1/4. Frente hacia −Z; espalda en z = +18 (sin cara de atrás).
    A: muro ciego con zócalo, cenefa de bronce con olas y su signo celeste, cornisa, y arriba roto en escalones.
    B: lo mismo con el arco abierto de verdad (22 × 28 studs desde 4 del piso)."""
    A = tipo == "A"
    H = 160 if A else 176
    L = Lz(176, H, 36, 201 if A else 202, mx=2, my=2, k=2.0)
    r = L.r
    G = L.gemelo()
    if A:
        segs = [(-70, -50, 148), (-50, -26, 160), (-26, -6, 140), (-6, 16, 122), (16, 36, 106), (36, 54, 112), (54, 70, 124)]
        for x0, x1, h in segs:
            L.cj(x0, 0, 4, x1, h, 18, "muroA")
            if h < 152:
                L.cj(x0 + (6 if x0 < 0 else 0), h, 11, x1 - (0 if x0 < 0 else 6), h + 8, 18, "muroA", -0.3)
        pilar(L, -1, 160), pilar(L, 1, 136)
        L.quita(-88, 150, -14, -78, 161, 4), L.quita(76, 126, -14, 88, 137, 2)
        L.cj(-70, 0, -10, 70, 14, 4, "muroA", -0.4), L.cj(-70, 14, -5, 70, 20, 4, "muroC", 0.2)      # zócalo
        L.cj(-70, 66, 0, 70, 84, 4, "bronce", -0.3)                                                  # cenefa
        L.cj(-70, 84, -4, 70, 92, 4, "sal", -0.6)                                                    # cornisa
        L.cj(-70, 62, 1, 70, 66, 4, "muroC", 0.3)
        L.cj(-15, 58, -3, 15, 92, 0, "bronce", 0.3)                                                  # medallón del signo
        L.cj(-11, 92, -6, 11, 96, 4, "sal", 0)
        for x0, y0, x1, y1 in ((-58, 104, -40, 118), (20, 30, 44, 44), (-20, 110, 2, 122)):          # sillares salidos
            L.cj(x0, y0, 2, x1, y1, 4, "muroC", 0.3)
        # coral que ya es parte del muro (abajo a la derecha) y uno chico arriba
        coral_arbol(L, 50, 14, -7, 6, 26, 3, abre=[(1, 0), (-1, 0)])
        coral_arbol(L, 34, 20, 1, 4, 16, 2, abre=[(1, 0), (-1, 0)])
        coral_arbol(L, -52, 92, 1, 4, 14, 2, abre=[(1, 0), (-1, 0)])
        for x, l, w in ((-62, 22, 5), (-54, 12, 4), (-30, 16, 4), (26, 26, 6), (33, 14, 4), (60, 18, 5)):   # algas que cuelgan de la cornisa
            L.cj(x, 84 - l, -5, x + w, 84, -4, "alga", float(r.choice([-1, 0, 1])))
    else:
        segs = [(-70, -48, 176), (-48, -22, 164), (-22, 22, 152), (22, 44, 160), (44, 70, 144)]
        for x0, x1, h in segs:
            L.cj(x0, 0, -6, x1, h, 18, "muroA")
        L.cj(-48, 164, 8, -22, 172, 18, "muroA", -0.3), L.cj(44, 144, 8, 60, 154, 18, "muroA", -0.3)
        pilar(L, -1, 168), pilar(L, 1, 150)
        L.quita(-88, 158, -14, -78, 169, 4), L.quita(76, 140, -14, 88, 151, 2)
        L.cj(-58, 0, -14, 58, 16, 18, "muroA", -0.4)                                                 # alféizar
        L.cj(-56, 12, -15, 56, 16, 18, "sal", -0.5)
        arcos = [(44, 100), (40, 108), (34, 116), (26, 122), (16, 128)]
        for w, top in arcos:                                                                          # marco de sillares claros
            L.cj(-w - 11, 16, -10, w + 11, top + 11, -6, "sal", -0.4)
        for w, top in arcos:
            L.quita(-w, 16, -18, w, top, 19)
        # clave de bronce con la cabeza de la serpiente
        L.cj(-16, 126, -14, 16, 156, -6, "bronce", 0)                                                # cráneo
        L.cj(-20, 146, -15, 20, 156, -6, "bronce", 0.6)                                              # ceño ancho
        L.cj(-10, 112, -18, 10, 136, -14, "bronce", 0.4)                                             # hocico largo
        L.cj(-7, 106, -17, 7, 112, -14, "bronce", -0.4)                                              # quijada
        L.cj(-9, 104, -18, -6, 112, -16, "hueso", 1), L.cj(6, 104, -18, 9, 112, -16, "hueso", 1)     # colmillos
        L.cj(-16, 138, -16, -6, 142, -15, "celeste"), L.cj(-18, 142, -16, -10, 146, -15, "celeste")  # ojos rasgados
        L.cj(6, 138, -16, 16, 142, -15, "celeste"), L.cj(10, 142, -16, 18, 146, -15, "celeste")
        for sx in (-1, 1):                                                                           # aletas de la nuca
            x0, x1 = sorted((sx * 16, sx * 28))
            L.cj(x0, 134, -9, x1, 160, -7, "vela", 0.5)
            x0, x1 = sorted((sx * 28, sx * 34))
            L.cj(x0, 146, -9, x1, 166, -7, "vela", 1.2)
        L.cj(-4, 156, -12, 4, 168, -6, "coral", 0.5)                                                 # cresta
        # cadenas y cortinas de alga colgando dentro del hueco
        cadena(L, -28, 2, 70, 116, 2, "bronce", 9), cadena(L, 30, 4, 52, 116, 2, "bronce", 9)
        L.cj(-31, 64, 0, -25, 70, 4, "bronce", -0.5), L.cj(28, 44, 2, 32, 52, 6, "bronce", -0.5)
        for x, l, w, z in ((-44, 46, 6, 6), (-38, 26, 4, 8), (34, 24, 4, 6), (38, 52, 6, 8), (-18, 10, 4, 8)):
            top = next(t for ww, t in arcos if abs(x + w / 2) < ww)
            L.cj(x, top - l, z, x + w, top, z + 1, "alga", float(r.choice([-1, 0, 1])))
        # el pedazo de arco caído en el alféizar
        L.cj(14, 16, -16, 34, 25, -2, "sal", -0.2), L.cj(18, 25, -12, 30, 30, -4, "sal", 0.3), L.cj(-40, 16, -12, -32, 20, -4, "muroC", 0)
        coral_arbol(L, -66, 16, -10, 4, 18, 2, abre=[(1, 0), (0, -1)])
        coral_arbol(L, 62, 16, -11, 6, 22, 3, abre=[(-1, 0), (1, 0)])
        for x0, y0, x1, y1 in ((-66, 120, -52, 134), (52, 96, 68, 110)):
            L.cj(x0, y0, -8, x1, y1, -6, "muroC", 0.3)
    # ── pintura ──
    viejo(L, 7, 10, 0.5, 0.7, 0, de=("bronce",))
    F = L.piel("frente")
    bloques(F, r, (14, 18), (28, 46), b0=20 if A else 16)
    for lado in ("der", "izq"):
        bloques(L.piel(lado), r, (14, 18), (18, 30))
    bloques(L.piel("arriba"), r, (10, 14), (18, 30))
    if A:
        cenefa(F, -68, -16, 69, 2), cenefa(F, 18, 70, 69, 2)
        rem(F, -68, 69, 67, 4, 2.5), rem(F, -68, 69, 82, 4, 2.5)
        F.tono(F.rect(-11, 62, 11, 88), -1.6)
        marco_p(F, -13, 60, 13, 90, 1, -2.4)
        F.luz(G, F.pon(s_espiral(17, 3), 0, 75), "celeste")
        hilo(F, G, [(-38, 150), (-38, 126), (-33, 126), (-33, 96)], 2)
        hilo(F, G, [(-33, 62), (-33, 44), (-37, 44), (-37, 22)], 2)
        grieta(F, r, -38, 158, 30, 0.2), grieta(F, r, 40, 100, 26, -0.3), grieta(F, r, -6, 58, 22, 0.4)
        for a, b, n in ((44, 30, 10), (58, 46, 7), (-56, 28, 8), (-22, 100, 7), (24, 60, 6), (10, 24, 6), (62, 98, 6)):
            percebes(F, r, a, b, n)
    else:
        x, y = plano(F, 1)
        marco_ = F.mats("sal") & (F.d == L.cz - 10)
        F.tono(marco_ & ((np.floor(y / 12) % 2 == 0) & (np.abs(x) > 26) | (np.floor(x / 10) % 2 == 0) & (np.abs(x) <= 26) & (y > 100)), -0.9)
        F.tono(marco_ & ((y % 12 < 1) & (np.abs(x) > 26) | (x % 10 < 1) & (np.abs(x) <= 26) & (y > 100)), -2.0)
        br = F.mats("bronce", "cardenillo")
        F.tono(F.rect(-5, 130, -3, 134) | F.rect(3, 130, 5, 134), -4)                                 # narices
        F.tono(F.rect(-10, 112, 10, 114), -3.5)
        F.mat((F.rect(-5, 112, 5, 115)) & (np.floor(x / 2) % 2 == 0), "hueso", 1.0)                   # dientes
        F.tono(F.rect(-20, 146, 20, 148), -2.5)
        ve = F.mats("vela")
        F.mat(ve & (((y - x * 0.0) % 7 < 2)), "hueso", -0.5)                                          # rayos de las aletas
        F.luz(G, F.pon(s_rombo(4, 2), 0, 151), "celeste")
        hilo(F, G, [(-60, 150), (-60, 124), (-64, 124), (-64, 96)], 2)
        grieta(F, r, -60, 170, 24, 0.2), grieta(F, r, 58, 140, 30, -0.3)
        for a, b, n in ((-62, 40, 9), (64, 44, 8), (-50, 6, 7), (40, 8, 7), (60, 120, 6), (-64, 84, 6), (24, 22, 5)):
            percebes(F, r, a, b, n)
    filos(L, ("frente", "der", "izq", "arriba"))
    filos(L, ("frente", "der", "izq"), 1.0, 1.3, 1.5, mats=("bronce", "cardenillo"))
    salar(L, lleno=0.85)
    for lado in ("frente", "der", "izq"):
        P = L.piel(lado)
        escurre(P, r, (0, 2, 3, 5, 8, 12), 1.0, corte=0.4, mat="sal", sobre=MURO)
        escurre(P, r, (0, 0, 2, 4, 7, 11, 16), 1.0, corte=0.46, mat="alga", sobre=PIEDRA)
        mojar(P, 12, 1.6, r=r)
    brillo(L, G)
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()), P_(G))


def cascada():
    """Cascada de 10 × 44 × 5 studs, PINTADA: agua que cae en tres escalones con vetas largas y rompe en espuma de cubos. Espalda en z = 0.
    Sólo son luz el labio de cada escalón y unas pocas vetas delgadas."""
    L = Lz(40, 176, 20, 211, mx=2, my=2, k=2.0)
    r = np.random.default_rng(2117)
    # (y0, y1, x0, x1, cuánto sale): más ancha abajo
    tramos = [(118, 170, -9, 10, 5), (60, 118, -13, 11, 8), (8, 60, -14, 15, 12)]
    L.cj(-7, 170, 4, 8, 176, 10, "agua", 2)                                                       # el agua que asoma arriba
    for y0, y1, x0, x1, g in tramos:
        L.cj(x0, y0, 10 - g, x1, y1, 10, "agua", 0)
    # bordes que se deshilachan: mordidas y lenguas a los lados
    L.quita(-9, 150, 0, -6, 170, 10), L.quita(7, 118, 0, 10, 138, 10), L.quita(-13, 60, 0, -10, 84, 10), L.quita(8, 96, 0, 11, 118, 10), L.quita(12, 8, 0, 15, 30, 10)
    L.cj(-16, 64, 6, -13, 104, 10, "agua", -1), L.cj(15, 20, 3, 17, 52, 10, "agua", -1)
    # dos hilos sueltos
    L.cj(-19, 30, 7, -17, 142, 10, "agua", 1), L.cj(16, 70, 8, 18, 160, 10, "agua", 1)
    # espuma de cubos abajo
    L.cj(-20, 0, -8, 20, 4, 10, "agua", 3)
    for x0, y0, z0, x1, y1, z1, t in ((-20, 0, -10, -12, 8, -3, 1), (3, 0, -10, 12, 10, -3, 0), (-6, 4, -7, 2, 13, 0, 2), (13, 4, -4, 20, 12, 5, 1), (-16, 8, -3, -9, 14, 4, 0)):
        L.cj(x0, y0, z0, x1, y1, z1, "espuma", t)
    G = L.gemelo()
    filo = [170] + [t[1] for t in tramos]
    for lado in ("frente", "izq", "der"):
        P = L.piel(lado)
        ag = P.mats("agua")
        a, b = plano(P, 1)
        # el fondo: hondo, y más claro hacia el filo de cada escalón (donde el agua se quiebra) y al romper abajo
        T = np.full(P.n, -2.6) + 0 * a
        for f in filo:
            T += 3.6 * np.clip(1 - np.abs(f - b) / 14.0, 0, 1) * (b <= f)
        T += 2.6 * np.clip(1 - b / 16.0, 0, 1)
        # vetas verticales largas y disparejas de 1 a 3 cubitos
        na, nb = P.n
        for _ in range(26 if lado == "frente" else 8):
            x0 = int(r.integers(0, na)); w = int(r.choice([1, 1, 2, 2, 3])); y0 = int(r.integers(4, nb - 20)); l = int(r.integers(26, 100))
            dt = float(r.choice([-1.6, -1.0, 1.2, 1.8, 2.6, 3.2]))
            T[x0:x0 + w, y0:y0 + l] += dt
            if dt > 0:
                T[x0:x0 + w, y0:y0 + 3] += 1.2                                                # la gota de abajo, más clara
        P.tono(ag, np.clip(T, -4, 4))
        if lado == "frente":
            M = P.hoja()
            for (y0, y1, x0, x1, g) in tramos:                                                # el labio de cada escalón
                P.rect(x0 + 1, y1 - 2, x1 - 1, y1, M)
            P.luz(G, M & ag, "claro", surco=0)
            M = P.hoja()
            for x0, y0, l in ((-6, 126, 34), (5, 132, 30), (-10, 70, 38), (1, 64, 44), (8, 74, 22), (-9, 16, 34), (-1, 12, 40), (9, 22, 30)):   # pocas vetas delgadas
                P.rect(x0, y0, x0 + 1, y0 + l, M)
            P.luz(G, M & ag, "celeste", surco=-1.2)
    P = L.piel("arriba")
    P.tono(P.mats("agua"), 3.0)
    filos(L, ("frente", "der", "izq", "arriba"), 0.7, 0.8, 0.9, mats=("espuma",))
    L.esconder("atras", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso(), (0, 0, -20)), P_(G, (0, 0, -20)))


# ═════════════════════════ BARCOS ═════════════════════════
def casco(L, x0, largo, alto, manga, proa=48, castillo=None, mat="tabla", grosor=3, piso=3, borda=6, pantoque=((6, 6), (12, 3)), quilla=0.35, hueco_hasta=None, pasos=6):
    """Casco hueco a lo largo de +X (proa en +X, popa cortada en x0), centrado en z = 0 y con la quilla en y = 0.
    Todo en escalones gordos: la manga se cierra hacia la proa en `pasos` escalones y la quilla sube. Regresa las rejillas para seguir trabajando."""
    x, y, z = ejes(L, 1)
    u = x - x0
    f = np.clip((u - (largo - proa)) / proa, 0, 1)
    fs = np.floor(f * pasos) / pasos
    hb = np.round(manga / 2 * (1 - 0.8 * fs ** 1.4) / 2) * 2
    yq = np.round(fs * alto * quilla / 4) * 4
    top = alto + (castillo[1] * (u >= castillo[0]) if castillo else 0 * u)
    yy = y - yq
    enc = 0 * (yy + hb)
    for h, s in pantoque:
        enc = np.where(yy < h, np.maximum(enc, s), enc)
    hby = hb - enc
    dx = (u >= 0) & (u < largo)
    solido = dx & (yy >= 0) & (y < top) & (np.abs(z) < hby)
    L.forma(solido, mat)
    cub = top - borda
    hueco = dx & (u < (hueco_hasta or largo - 2 * grosor)) & (yy >= piso) & (np.abs(z) < hby - grosor) & (y < top)
    losa_c = (y >= cub - 3) & (y < cub)
    L.forma(hueco & ~losa_c, None)
    if castillo:      # mamparo del castillo de proa
        L.forma(dx & (u >= castillo[0]) & (u < castillo[0] + 3) & (y >= alto - borda - 3) & (y < top - borda) & (np.abs(z) < hby), mat, -0.5)
    return dict(u=u, y=y, z=z, yy=yy, hby=hby, hb=hb, top=top, cub=cub, solido=solido, hueco=hueco, yq=yq)


def vela_rota(L, x0, x1, y0, y1, z, sem=1, rombo=True, mat="lona"):
    """Vela rasgada colgando de su verga (plana en XY, 1 cubito de grueso): abajo en jirones, con el rombo rojo desteñido."""
    r = np.random.default_rng(sem)
    x = x0
    while x < x1:
        w = int(r.choice([4, 6, 8]))
        w = min(w, x1 - x)
        l = y0 + int(r.choice([0, 2, 6, 10, 16])) * (y1 - y0) // 44
        L.cj(x, l, z, x + w, y1, z + 1, mat, float(r.choice([-0.6, 0, 0, 0.5])))
        x += w
    P = L.piel("frente", L.b(x0, y0, z, x1, y1, z + 1))
    lo = P.mats(mat)
    xx, yy = plano(P, 1)
    P.tono(lo & (np.floor((yy - y0) / 9) % 2 == 0), -0.5)
    P.tono(lo & ((yy - y0) % 9 < 1), -1.4)
    if rombo:
        R = P.pon(s_rombo(max(5, (y1 - y0) // 5), 3), (x0 + x1) / 2, y0 + (y1 - y0) * 0.6)
        P.mat(R & lo, "coral", -0.6)
    return P


def farolito(sem=1, cadena_=4):
    """Farol que cuelga (su origen es de dónde cuelga): cadenita, tapa de bronce y la luz celeste."""
    L = Lz(8, 1, 8, sem, mx=1, my=1, bajo=14 + cadena_, k=2.0)
    h = -(14 + cadena_)
    L.cj(-1, -cadena_, -1, 1, 0, 1, "bronce", -1)
    L.cj(-3, -cadena_ - 2, -3, 3, -cadena_, 3, "bronce", 0.5), L.cj(-2, -cadena_ - 9, -2, 2, -cadena_ - 2, 2, "celeste")
    L.cj(-1, -cadena_ - 7, -3, 1, -cadena_ - 4, 3, "claro")
    L.cj(-3, h + 3, -3, 3, h + 5, 3, "bronce", -0.5), L.cj(-1, h, -1, 1, h + 3, 1, "bronce", 0.5)
    return L


def cabeza_serpiente(L, x, y, z, s=1, eje=0, mat="bronce"):
    """Mascarón: cabeza del Leviatán en bronce mirando a +X (eje 0) u otro eje; ojos celestes a los lados. (x, y, z) = nuca, centrada."""
    def c(a0, b0, c0, a1, b1, c1, m, t=0.0):
        if eje == 0:
            L.cj(x + a0 * s, y + b0 * s, z + c0 * s, x + a1 * s, y + b1 * s, z + c1 * s, m, t)
        else:
            L.cj(x + c0 * s, y + b0 * s, z + a0 * s, x + c1 * s, y + b1 * s, z + a1 * s, m, t)
    c(0, 0, -5, 10, 12, 5, mat, 0)             # cráneo
    c(8, 1, -4, 20, 8, 4, mat, 0.5)            # hocico
    c(8, -3, -3, 17, 0, 3, mat, -0.6)          # quijada
    c(2, 12, -6, 9, 15, 6, mat, 0.8)           # ceño
    c(-4, 10, -2, 3, 18, 2, "coral", 0.5)      # cresta
    c(-8, 6, -1, -2, 14, 1, "coral", 1.2)
    c(4, 7, -6, 9, 11, 6, "celeste")           # ojos (asoman a los dos lados)
    c(17, -1, -3, 19, 1, -2, "hueso", 1), c(17, -1, 2, 19, 1, 3, "hueso", 1), c(12, -1, -4, 14, 1, -3, "hueso", 1), c(12, -1, 3, 14, 1, 4, "hueso", 1)


def galeon():
    """Medio galeón de 52 × 36 × 24 studs estrellado contra la pared: la proa en alto hacia +X, recostado hacia el muro; el costado que mira
    a la arena está reventado y enseña las cuadernas y la bodega con luz; el tesoro se derrama. Casco y mástil en un lienzo girado; escombro y
    tesoro en otro, derecho. Cubitos de 1/4."""
    k = 2.0
    X0, LARGO, ALTO = -105, 168, 44
    H = Lz(210, 140, 64, 221, mx=2, my=2, k=k)
    r = H.r
    c = casco(H, X0, LARGO, ALTO, 56, proa=60, castillo=(104, 12), grosor=3, piso=3, borda=6)
    u, y, z, yy, hby = c["u"], c["y"], c["z"], c["yy"], c["hby"]
    cub = ALTO - 6
    # la popa partida: tablones de distinto largo
    jag = np.array([10, 2, 14, 6, 0, 12, 4, 16, 8])[(np.arange(H.m.shape[1]) // 5) % 9][None, :, None]
    H.forma((u < jag) & (u >= 0), None)
    # el boquete del costado (lado −Z) y las cuadernas
    lado = (z < 0) & (np.abs(z) >= hby - 3) & c["solido"]
    boq = ((u >= 26) & (u < 96) & (y >= 8) & (y < 36)) | ((u >= 36) & (u < 84) & (y >= 4) & (y < 44)) | ((u >= 96) & (u < 102) & (y >= 14) & (y < 28)) | ((u >= 18) & (u < 26) & (y >= 14) & (y < 26))
    H.forma(lado & boq, None)
    cuad = lado & boq & (u % 13 < 3) & (y < 40) & ~((u >= 52) & (u < 58) & (y > 20)) & ~((u >= 78) & (u < 84) & (y > 28)) & (np.abs(z) >= hby - 2)
    H.forma(cuad, "tablaG", 1.5)
    # luz en la bodega y lo que guarda
    fondo = c["hueco"] & (yy >= 3) & (yy < 5) & (u >= 12) & (u < 110)
    H.forma(fondo, "celeste")
    H.forma(fondo & (u >= 40) & (u < 84) & (np.abs(z + 4) < 8), "claro")
    xb = X0
    for u0, z0, w, h, m, t in ((34, 8, 10, 12, "tabla", -1), (46, 12, 8, 9, "tablaG", 0), (70, 6, 12, 10, "tabla", -1.5), (84, 10, 8, 14, "tablaG", -0.5), (58, 14, 9, 7, "bronce", 0)):
        H.cj(xb + u0, 5, z0, xb + u0 + w, 5 + h, z0 + w, m, t)
    for u0, u1, y1, z0, z1 in ((44, 74, 9, -24, -6), (50, 68, 12, -22, -10)):
        H.cj(xb + u0, 5, z0, xb + u1, y1, z1, "oro", 0.5)
    # mástil mayor (quebrado), cofa, verga puesta a lo largo y la vela del rombo
    mx = xb + 66
    H.cj(mx - 3, cub, -3, mx + 3, 122, 3, "madera", 1.0)
    H.cj(mx - 2, 122, -2, mx + 2, 132, 2, "madera", 1.5), H.cj(mx - 2, 132, -2, mx, 138, 0, "madera", 2)
    H.cj(mx - 8, 108, -8, mx + 8, 111, 8, "tabla", -0.5), H.cj(mx - 9, 111, -9, mx + 9, 113, 9, "tabla", 0.5)
    H.cj(mx - 34, 98, -7, mx + 30, 102, -3, "madera", 1.5)
    H.cj(mx - 5, 97, -8, mx + 5, 103, -2, "bronce", 0)
    vela_rota(H, mx - 30, mx + 26, 52, 98, -6, 3)
    # trinquete: un tocón en el castillo
    tx = xb + 126
    H.cj(tx - 3, 50, -3, tx + 3, 72, 3, "madera", 1.0), H.cj(tx - 3, 72, -3, tx, 78, 1, "madera", 1.6)
    # bauprés y mascarón
    for i in range(4):
        H.cj(xb + 160 + i * 9, 48 + i * 4, -2, xb + 172 + i * 9, 52 + i * 4, 2, "madera", 1.2)
    H.cj(xb + 163, 30, -2, xb + 168, 60, 2, "madera", 0.5)                                            # roda
    cabeza_serpiente(H, xb + 168, 34, 0, 1)
    # regala (canto de la borda) y cintón
    for sz in (-1, 1):
        z0, z1 = sorted((sz * 29, sz * 26))
        H.cj(xb + 16, ALTO - 2, z0, xb + 104, ALTO, z1, "tablaG", 0.8)
    # ── pintura ──
    pinta_madera(H, ("frente", "der", "izq"), 4)
    tablas(H.piel("arriba"), r, 4, MADERAS, -2.0, horizontal=True, veta=0.6)
    F = H.piel("frente")
    xx, yv = plano(F, 1)
    mad = F.mats("tabla")
    F.mat(mad & (yv >= ALTO - 14) & (yv < ALTO - 10) & (xx < xb + 104), "tablaG", 1.0)                 # cintón claro
    for uu in (112, 128, 144):                                                                        # portas del castillo
        placa(F, xb + uu, 34, xb + uu + 8, 42, "bronce", -0.5, 0, sobre=("tabla",))
        F.tono(F.rect(xb + uu + 2, 36, xb + uu + 6, 40), -6)
    for a, b, n in ((xb + 14, 10, 8), (xb + 100, 8, 9), (xb + 132, 22, 7), (xb + 24, 30, 6), (xb + 150, 30, 6)):
        percebes(F, r, a, b, n, sobre=MADERAS)
    escurre(F, r, (0, 0, 2, 4, 6, 10), 1.0, corte=0.44, mat="alga", sobre=MADERAS)
    viejo(H, 9, 8, 0.5, 0.7, 0, de=("bronce",))
    filos(H, TODO5, 0.8, 1.0, 1.0, mats=MADERAS + ("lona", "oro"))
    brillo(H, None, pasos=((2.2, 1), (1.4, 2), (0.7, 3)))
    H.esconder("atras", np.ones(H.m.shape, bool))
    art = (X0 * k, 0, 0)
    en = (-160 - X0 * k, 6, 16)
    giro = (9, 0, 14)
    art = tuple(a + e for a, e in zip(art, en))
    partes = [P_(H, en, giro, art)]
    for uu, yy_, zz, sem in ((204 - 6, 58, 0, 1), (66 + 28, 98, -5, 2), (20, ALTO, -27, 3)):            # faroles colgando (derechos)
        p = a_mundo((X0 + uu, yy_, zz), k, en, giro, art)
        partes.append(P_(farolito(225 + sem, 3 + sem), tuple(p)))
    # ── escombro, arena y tesoro (derecho) ──
    B = Lz(208, 44, 96, 222, mx=2, my=2, k=k)
    for x0, z0, x1, z1, h, m, t in ((14, -14, 50, 44, 8, "muroA", -0.5), (36, -8, 80, 44, 20, "muroA", 0), (60, -18, 104, 44, 32, "muroC", 0), (84, -30, 104, 10, 14, "muroA", 0.4), (70, -26, 90, -10, 8, "muroC", 0),
                                    (92, 0, 104, 44, 42, "muroA", 0.3)):
        B.cj(x0, 0, z0, x1, h, z1, m, t)
    for x0, z0, x1, z1, h, t in ((-66, -44, 16, -8, 3, -0.5), (-56, -40, 8, -10, 6, 0), (-44, -34, -4, -12, 9, 0.5), (-104, -30, -60, 0, 2, -0.5), (20, -48, 60, -24, 3, -0.3)):
        B.cj(x0, 0, z0, x1, h, z1, "arena", t)
    for x0, z0, x1, z1, y0, y1 in ((-40, -32, -8, -14, 9, 12), (-32, -28, -14, -16, 12, 15), (-52, -42, -36, -32, 6, 8), (0, -38, 12, -28, 6, 8)):     # el oro derramado
        B.cj(x0, y0, z0, x1, y1, z1, "oro", 0.5)
    B.cj(-104, 2, -24, -64, 6, -20, "madera", 1.2), B.cj(-98, 0, -14, -90, 12, -6, "tabla", -1), B.cj(-84, 2, -34, -74, 10, -26, "tablaG", 0)     # verga caída, barril, caja
    B.cj(26, 3, -46, 44, 7, -42, "tabla", 0), B.cj(40, 3, -40, 46, 14, -36, "tabla", -1), B.cj(-104, 0, 24, -80, 5, 48, "muroA", 0)
    B.cj(-70, 3, -48, -62, 13, -42, "barro", 0), B.cj(-68, 13, -46, -64, 16, -44, "barro", -1)            # ánfora
    bloques(B.piel("frente"), r, (10, 14), (16, 28)), bloques(B.piel("arriba"), r, (10, 14), (16, 28)), bloques(B.piel("izq"), r, (10, 14), (16, 28))
    pinta_madera(B, ("frente",), 3, tapa=False)
    Pa = B.piel("arriba")
    mon = Pa.mats("arena") & (ruido3((*Pa.n, 1), 2.2, 5)[..., 0] > 0.68)
    Pa.mat(mon, "oro", 1.5)
    filos(B, TODO5, 0.8, 1.0, 1.0, mats=PIEDRA + ("arena", "oro") + MADERAS)
    salar(B, MURO, 0.7, 4)
    B.esconder("atras", np.ones(B.m.shape, bool))
    partes.append(P_(B.sin_piso()))
    return partes


# ═════════════════════════ LOS BULTOS ═════════════════════════
def columna(rota=False):
    """Columna del templo (cubitos de 1/8), de 10 a 11 de ancho desde el piso: zócalo, tambores de pizarra con las esquinas matadas,
    aro ancho de bronce con olas y su signo celeste en las cuatro caras, coral y percebes trepando por una esquina.
    Alta (11 × 20 × 11): rota arriba y con su farol‑concha. Rota (11 × 11 × 11): quebrada, con sal y algas."""
    HT = 88 if rota else 160
    L = Lz(88, HT, 88, 231 + rota, mx=2, my=2, k=1.0)
    r = L.r
    G = L.gemelo()
    y0, y1 = (30, 58) if rota else (44, 72)             # el aro
    ft = 88 if rota else 126                            # hasta dónde llega el fuste
    L.cj(-44, 0, -44, 44, 10, 44, "muroA", -0.6), L.cj(-42, 10, -42, 42, 16, 42, "muroC", 0.2)
    tambores = [(16, y0, "muroA", 0.0), (y1, y1 + 30, "muroB" if not rota else "muroA", 0.2)] + ([] if rota else [(y1 + 30, ft, "muroA", -0.2)])
    for a, b, m, t in tambores:
        L.cj(-40, a, -40, 40, b, 40, m, t)
        chaflan(L, 40, 8, a, b)
    if not rota:
        L.cj(-41, y1 + 28, -41, 41, y1 + 32, 41, "muroC", 0.4)
        chaflan(L, 41, 8, y1 + 28, y1 + 32)
    # aro de bronce: banda con dos cantos
    for d, a, b, t in ((43, y0, y1, 0.0),):
        L.cj(-d, a, -(d - 8), d, b, d - 8, "bronce", t), L.cj(-(d - 8), a, -d, d - 8, b, d, "bronce", t)
        L.cj(-(d - 4), a, -(d - 4), d - 4, b, d - 4, "bronce", t - 0.5)
    for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1)):   # placa del signo en cada cara
        if sx:
            x0, x1 = sorted((sx * 40, sx * 44))
            L.cj(x0, y0 - 5, -11, x1, y1 + 5, 11, "bronce", 0.4)
        else:
            z0, z1 = sorted((sz * 40, sz * 44))
            L.cj(-11, y0 - 5, z0, 11, y1 + 5, z1, "bronce", 0.4)
    # roto arriba
    if rota:
        L.quita(-40, 74, -40, 4, 89, 40), L.quita(4, 80, -40, 40, 89, -8)

    else:
        L.quita(-40, 118, -40, -6, 127, -10), L.quita(10, 112, 6, 40, 127, 40), L.quita(-40, 122, 12, -16, 127, 40)
        # farol‑concha: copa de hueso en terrazas, cuatro garras de bronce y la perla de luz
        L.cj(-18, 118, -18, 18, 128, 18, "bronce", -0.4), L.cj(-12, 128, -12, 12, 132, 12, "bronce", 0.2)
        L.cj(-18, 132, -18, 18, 137, 18, "hueso", -0.6), L.cj(-24, 137, -24, 24, 142, 24, "hueso", 0.2)
        for sx in (-1, 1):
            for sz in (-1, 1):
                x0, x1 = sorted((sx * 26, sx * 18))
                z0, z1 = sorted((sz * 26, sz * 18))
                L.cj(x0, 137, z0, x1, 150, z1, "bronce", 0.6)
        L.cj(-16, 142, -16, 16, 154, 16, "celeste"), L.cj(-10, 142, -10, 10, 158, 10, "claro")
        L.cj(-4, 158, -4, 4, 160, 4, "celeste")
    # coral y percebes trepando por la esquina de enfrente‑izquierda (en el hueco de la esquina matada)
    coral_arbol(L, -40, 16, -40, 6, 30 if rota else 40, 2, abre=[(1, 0), (0, 1)])
    L.cj(-43, 10, -34, -39, 30, -30, "coral", 0.4), L.cj(-32, 10, -43, -28, 24, -39, "coral", 0.8)
    for bx0, by0, bz0, bx1, by1, bz1 in ((-26, 20, -43, -22, 24, -40), (36, 22, -43, 39, 25, -40), (40, y1 + 8, 10, 43, y1 + 12, 14), (8, 22, 40, 12, 26, 43)):     # percebes gordos
        L.cj(bx0, by0, bz0, bx1, by1, bz1, "hueso", -1.0)
    # ── pintura ──
    viejo(L, 3 + rota, 8, 0.5, 0.72, 0, de=("bronce",))
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        bloques(P, r, (22, 30), (30, 52), b0=16)
        br = P.mats("bronce", "cardenillo")
        ym = (y0 + y1) / 2
        P.tono(P.rect(-9, y0 - 3, 9, y1 + 3) & br, -1.4)
        marco_p(P, -10, y0 - 4, 10, y1 + 4, 1, -2.4)
        S = s_espiral(13, 2, i) if i % 2 == 0 else s_rombo(6, 2)
        P.luz(G, P.pon(S, 0, ym), "celeste")
        for a0 in (-32, 16):
            cenefa(P, a0, a0 + 16, y0 + 8, 2)
        P.tono((P.rect(-99, y0, 99, y0 + 4) | P.rect(-99, y1 - 4, 99, y1)) & br, 1.4), P.tono((P.rect(-99, y0 + 4, 99, y0 + 5) | P.rect(-99, y1 - 5, 99, y1 - 4)) & br, -2.2)
        rem(P, -38, 39, y0 + 1, 4, 2.5), rem(P, -38, 39, y1 - 3, 4, 2.5)
        for (a, b, n) in ((-30 + 17 * i, 22, 7), (20 - 9 * i, y1 + 12, 6), (26, 34 if not rota else 20, 5)):
            percebes(P, r, a, b, n, 6)
        grieta(P, r, int(r.integers(-30, 30)), ft - 4, int(r.integers(14, 30)), r.uniform(-0.4, 0.4))
    if not rota:
        for lado in CUATRO:
            P = L.piel(lado)
            hu = P.mats("hueso")
            xx, yy = plano(P, 1)
            P.tono(hu & (np.floor(xx / 4) % 2 == 0) & (yy > 130), -1.2)
    filos(L, TODO5)
    filos(L, CUATRO, 1.0, 1.3, 1.4, mats=("bronce", "cardenillo"))
    filos(L, TODO5, 0.8, 0.9, 1.0, mats=("hueso", "coral"))
    salar(L, lleno=0.9 if rota else 0.6, sem=5)
    for lado in CUATRO:
        P = L.piel(lado)
        escurre(P, r, (0, 2, 3, 5, 8), 1.0, corte=0.42, mat="sal", sobre=MURO)
        escurre(P, r, (0, 0, 2, 4, 7, 12, 18), 1.0, corte=0.45, mat="alga", sobre=PIEDRA)
        mojar(P, 10, 1.6, r=r)
    brillo(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def costillas():
    """Costillas de 20 × 18 × 9 studs (cubitos de 3/16): tres arcos de hueso clavados en el piso, cada uno más bajo, y un tramo de espinazo."""
    L = Lz(106, 96, 48, 241, mx=1, my=1, k=1.5)
    r = L.r

    def costilla(sx, z, h, s, g=6, rota=1.0):
        # (hasta qué fracción del alto, cuánto se mete hacia el centro)
        x, ya = s, 0
        for f, dx, gg in ((0.45, 0, g), (0.75, g - 1, g), (0.93, g + 3, g - 1), (1.0, g + 7, g - 2)):
            if f > rota:
                break
            x1 = s - dx
            yb = int(h * f)
            a0, a1 = sorted((sx * x1, sx * (x1 - gg)))
            L.cj(a0, max(0, ya - gg + 1), z, a1, yb, z + gg, "hueso", -0.6 + 1.6 * f)
            ya = yb
        if rota >= 1:       # la punta
            a0, a1 = sorted((sx * (s - g - 8), sx * (s - g - 16)))
            L.cj(a0, h - 4, z + 1, a1, h, z + g - 2, "hueso", 1.4)
    costilla(-1, -22, 96, 53), costilla(1, -22, 92, 53)
    costilla(-1, -4, 80, 48), costilla(1, -4, 84, 50, rota=0.7)
    costilla(-1, 14, 60, 42, rota=0.9), costilla(1, 14, 66, 44)
    # espinazo medio enterrado y arena
    for i, z in enumerate((-24, -12, 0, 12)):
        L.cj(-6, 0, z, 6, 5 + (i % 2), z + 9, "hueso", -1.2 + 0.4 * (i % 2))
    L.cj(-53, 0, -24, -40, 3, 24, "arena", -0.5), L.cj(40, 0, -22, 53, 3, 22, "arena", -0.5), L.cj(-16, 0, -20, 14, 2, 24, "arena", 0)
    for lado in CUATRO:
        P = L.piel(lado)
        hu = P.mats("hueso")
        P.tono(hu & (ruido3((*P.n, 1), 6, 3)[..., 0] > 0.6), -1.3)
        escurre(P, r, (0, 0, 2, 4, 7, 11), 1.0, corte=0.45, mat="alga", sobre=("hueso",))
        for _ in range(3):
            percebes(P, r, int(r.integers(-46, 46)), int(r.integers(6, 50)), 5, 4, sobre=("hueso",))
    filos(L, TODO5, 0.9, 1.1, 1.0, mats=("hueso", "arena"))
    return pieza(P_(L.sin_piso()))


def coral_rojo():
    """Coral rojo de 9 × 11 × 8 studs (cubitos de 3/16): tres troncos en cajas sobre una roca con percebes."""
    L = Lz(48, 58, 42, 251, mx=1, my=1, k=1.5)
    r = L.r
    L.cj(-22, 0, -18, 20, 6, 18, "muroA", -0.5), L.cj(-14, 6, -12, 14, 11, 12, "muroC", 0), L.cj(8, 0, -21, 24, 4, -8, "muroA", 0.3), L.cj(-24, 0, 6, -12, 5, 21, "muroC", -0.3)
    coral_arbol(L, -2, 8, 2, 8, 24, 3)
    coral_arbol(L, 12, 5, -8, 6, 18, 3, abre=[(1, 0), (0, -1)])
    coral_arbol(L, -15, 5, -6, 6, 14, 2, abre=[(-1, 0), (0, 1)])
    for lado in CUATRO:
        P = L.piel(lado)
        bloques(P, r, (6, 8), (10, 18))
        co = P.mats("coral")
        xx, yy = plano(P, 1)
        P.tono(co & (yy % 5 < 1), -1.2)
        percebes(P, r, int(r.integers(-16, 16)), 4, 6, 5, sobre=MURO)
    filos(L, TODO5, 1.0, 1.0, 1.2, mats=PIEDRA + ("coral",))
    salar(L, MURO, 0.6, 2)
    return pieza(P_(L.sin_piso()))


def coral_abanico():
    """Coral de abanico de 8 × 9 × 3 studs (cubitos de 3/16): una hoja plana con dedos de distinto alto y venas pintadas."""
    L = Lz(42, 48, 16, 261, mx=1, my=1, k=1.5)
    r = L.r
    L.cj(-12, 0, -8, 10, 4, 8, "muroA", -0.4), L.cj(-6, 4, -5, 6, 7, 5, "muroC", 0)
    L.cj(-3, 4, -2, 3, 16, 2, "coral", -1.5)
    L.cj(-15, 14, -1, 15, 26, 2, "coral", -0.5)
    for x0, x1, h in ((-21, -16, 34), (-15, -10, 42), (-9, -3, 48), (-2, 4, 44), (5, 10, 47), (11, 15, 38), (16, 21, 30)):
        L.cj(x0, 20 if abs(x0) > 15 else 26, -1, x1, h, 2, "coral", 0.4 + (h - 30) * 0.06)
    L.cj(-21, 18, -1, -15, 22, 2, "coral", -0.3), L.cj(15, 18, -1, 21, 22, 2, "coral", -0.3)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        co = P.mats("coral")
        xx, yy = plano(P, 1)
        P.tono(co & (np.abs(xx) % 6 < 1) & (yy > 12), -1.6)
        P.tono(co & ((yy + np.abs(xx) * 0.5) % 7 < 1) & (yy > 12), -0.9)
        hi = P.hoja()
        hi[:, 1:] = co[:, 1:] & ~co[:, :-1]
        P.tono(co & (yy > 40), 1.2)
    filos(L, TODO5, 1.0, 1.0, 1.4, mats=PIEDRA + ("coral",))
    return pieza(P_(L.sin_piso()))


def ancla():
    """Ancla de 10 × 14 × 5 studs (cubitos de 3/16) clavada de lado: caña y brazos de hierro, cepo, arganeo y uñas de bronce, con su cadena."""
    k = 1.5
    A = Lz(40, 76, 22, 271, mx=1, my=1, k=k)
    r = A.r
    A.cj(-3, 6, -3, 3, 58, 3, "hierro", 0)                                            # caña
    A.cj(-5, 54, -11, 5, 60, 11, "bronce", 0)                                         # cepo
    A.cj(-6, 60, -2, -3, 69, 2, "bronce", 0.5), A.cj(3, 60, -2, 6, 69, 2, "bronce", 0.5), A.cj(-6, 66, -2, 6, 69, 2, "bronce", 0.8)   # arganeo
    for sx in (-1, 1):                                                                # brazos en escalones y uñas
        for a, b, y0, y1 in ((0, 10, 0, 7), (8, 16, 4, 12), (14, 20, 10, 24)):
            x0, x1 = sorted((sx * a, sx * b))
            A.cj(x0, y0, -3, x1, y1, 3, "hierro", 0.3)
        x0, x1 = sorted((sx * 11, sx * 20))
        A.cj(x0, 18, -4, x1, 22, 4, "bronce", 0.4)
        x0, x1 = sorted((sx * 14, sx * 20))
        A.cj(x0, 22, -3, x1, 28, 3, "bronce", 0.8)
    A.cj(-5, 0, -4, 5, 5, 4, "hierro", -0.5)
    viejo(A, 5, 6, 0.6, 0.66, 0.3, de=("bronce",), hierro=0.5)
    for lado in CUATRO:
        P = A.piel(lado)
        percebes(P, r, int(r.integers(-3, 3)), int(r.integers(20, 50)), 4, 3)
    filos(A, TODO5, 1.0, 1.2, 1.3, mats=("hierro", "bronce", "cardenillo", "oxido"))
    en, giro = (-6, 14, 0), (0, 0, -34)
    art = (en[0], en[1] + 30 * k, en[2])
    partes = [P_(A, en, giro, art)]
    # montón donde se clavó y la cadena que cae del arganeo
    B = Lz(52, 20, 26, 272, mx=1, my=1, k=k)
    B.cj(-26, 0, -12, 4, 3, 12, "arena", -0.4), B.cj(-22, 3, -9, -4, 6, 9, "arena", 0.2), B.cj(-18, 0, -13, -6, 8, -6, "muroA", 0), B.cj(-12, 0, 5, 2, 5, 13, "muroC", 0)
    p = a_mundo((0, 66, 0), k, en, giro, art) / k
    px, py = int(round(p[0])), int(round(p[1]))
    cadena(B, px + 1, 0, 3, min(py, 19), 2, "hierro", 7)
    for i, x in enumerate(range(px - 12, px, 6)):
        B.cj(x, 1, -2 + (i % 2), x + 6, 3, 2 - (i % 2), "hierro", 0.5 - (i % 2))
    filos(B, TODO5, 0.9, 1.0, 1.0, mats=PIEDRA + ("arena", "hierro"))
    partes.append(P_(B.sin_piso()))
    return partes


def farol():
    """Farol de 3 × 11 × 3 studs (cubitos de 1/8): poste de bronce torcido con su lámpara celeste en jaula."""
    L = Lz(24, 88, 24, 281, mx=1, my=1, k=1.0)
    r = L.r
    L.cj(-12, 0, -12, 12, 4, 12, "muroA", -0.4), L.cj(-9, 4, -9, 9, 8, 9, "muroC", 0.2), L.cj(-6, 8, -6, 6, 11, 6, "bronce", 0.5)
    for x, y0, y1 in ((-3, 11, 30), (0, 28, 46), (-2, 44, 60)):                       # el poste, torcido en tres tramos
        L.cj(x - 3, y0, -3, x + 3, y1, 3, "bronce", 0)
    L.cj(-8, 58, -8, 8, 62, 8, "bronce", 0.4)                                         # plato
    L.cj(-7, 62, -7, 7, 78, 7, "celeste"), L.cj(-4, 65, -8, 4, 75, 8, "claro")
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 8, sx * 6))
            z0, z1 = sorted((sz * 8, sz * 6))
            L.cj(x0, 62, z0, x1, 78, z1, "bronce", 0.2)
    L.cj(-9, 78, -9, 9, 81, 9, "bronce", 0.6), L.cj(-6, 81, -6, 6, 84, 6, "bronce", 0), L.cj(-2, 84, -2, 2, 88, 2, "bronce", 1)
    viejo(L, 2, 8, 0.6, 0.66, 0, de=("bronce",))
    for lado in CUATRO:
        P = L.piel(lado)
        percebes(P, r, int(r.integers(-6, 6)), int(r.integers(6, 30)), 4, 3)
    filos(L, TODO5, 1.0, 1.2, 1.3, mats=PIEDRA + ("bronce", "cardenillo"))
    brillo(L)
    return pieza(P_(L.sin_piso()))


def tesoro():
    """Tesoro de 10 × 4.5 × 8 studs (cubitos de 1/8): cofre abierto, monedas, dos ánforas, un casco y una espada, medio enterrados en arena."""
    L = Lz(80, 36, 64, 291, mx=1, my=1, k=1.0)
    r = L.r
    for x0, z0, x1, z1, y1, t in ((-40, -28, 36, 30, 3, -0.6), (-34, -32, 20, 32, 3, -0.6), (-30, -22, 30, 26, 6, 0), (-22, -14, 24, 22, 9, 0.5), (24, -30, 40, -6, 2, -0.3)):
        L.cj(x0, 0, z0, x1, y1, z1, "arena", t)
    # cofre (ladeado en la arena) con la tapa abierta hacia atrás
    L.cj(-16, 6, 2, 14, 20, 22, "tabla", -0.5)
    L.quita(-13, 14, 5, 11, 21, 19)
    L.cj(-13, 14, 5, 11, 18, 19, "oro", 1.0), L.cj(-8, 18, 8, 6, 20, 16, "oro", 2.0)
    L.cj(-16, 20, 22, 14, 36, 26, "tabla", 0), L.cj(-16, 20, 20, 14, 24, 22, "tabla", -1)       # tapa
    for x in (-16, -3, 11):
        L.cj(x, 6, 1, x + 3, 20, 23, "bronce", 0.3), L.cj(x, 20, 21, x + 3, 36, 27, "bronce", 0.3)
    L.cj(-3, 14, 0, 2, 19, 2, "bronce", 1.0)
    # montoncitos de monedas
    for x0, z0, x1, z1, y0, y1 in ((-28, -12, -18, -2, 6, 8), (16, -8, 28, 4, 9, 11)):
        L.cj(x0, y0, z0, x1, y1, z1, "oro", 0.8)
    # ánforas: una parada y medio enterrada, otra acostada
    L.cj(22, 6, 14, 34, 20, 26, "barro", 0), L.cj(25, 20, 17, 31, 26, 23, "barro", 0.6)
    L.cj(-36, 3, 8, -20, 13, 18, "barro", -0.3), L.cj(-40, 5, 10, -36, 11, 16, "barro", 0.6)
    # casco con cresta y la espada clavada
    L.cj(-34, 3, -24, -22, 11, -12, "bronce", 0), L.cj(-32, 11, -22, -24, 14, -14, "bronce", 0.6), L.cj(-29, 11, -26, -27, 18, -10, "coral", 0.4)
    L.cj(30, 2, -22, 33, 26, -21, "hierro", 2.0), L.cj(26, 26, -23, 37, 28, -20, "bronce", 0.5), L.cj(30, 28, -23, 33, 36, -20, "bronce", -0.3)
    pinta_madera(L, CUATRO, 4)
    viejo(L, 4, 6, 0.5, 0.7, 0, de=("bronce",))
    F = L.piel("frente")
    F.tono(F.rect(-32, 5, -24, 8), -5)
    P = L.piel("arriba")
    mon = P.mats("arena") & (ruido3((*P.n, 1), 2.0, 7)[..., 0] > 0.66)
    P.mat(mon, "oro", 1.5)
    P.tono(P.mats("arena") & (ruido3((*P.n, 1), 6, 8)[..., 0] > 0.6), -0.8)
    for lado in CUATRO:
        Q = L.piel(lado)
        ba = Q.mats("barro")
        xx, yy = plano(Q, 1)
        Q.tono(ba & (yy % 6 < 1), -1.6)
        oro = Q.mats("oro")
        Q.tono(oro & ((np.floor(xx / 2) + np.floor(yy / 2)) % 2 == 0), -1.5)
    filos(L, TODO5, 0.9, 1.0, 1.1, mats=("arena", "oro", "barro", "bronce", "cardenillo") + MADERAS)
    return pieza(P_(L.sin_piso()))


# ═════════════════════════ EL PISO ═════════════════════════
def empedrar(L, lajas, zona=None, sem=5):
    """Pinta lajas de pizarra mojada vistas desde arriba: cada una con su tono, esquinas cortadas, junta oscura y charcos."""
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
        P.mat(M & ~J, "pizarra", float(r.choice([-0.5, -0.2, 0, 0, 0.3, 0.6])))
        P.mat(J & M, "pizarra", -2.6)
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
        if r.random() < 0.5 and x1 - x0 > 10 and z1 - z0 > 10:
            grieta(P, r, int(r.integers(x0 + 4, x1 - 3)), int(r.integers(z0 + 4, z1 - 3)), int(r.integers(6, 14)), r.uniform(-1, 1), r.uniform(-1, 1), -2.0, 0)
    piz = P.mats("pizarra")
    if zona is not None:
        piz &= zona
    T = ruido3((*P.n, 1), 14, sem)[..., 0] * 0.75 + ruido3((*P.n, 1), 4, sem + 1)[..., 0] * 0.25
    T = np.repeat(np.repeat(T[::2, ::2], 2, 0), 2, 1)[:P.n[0], :P.n[1]]
    ch = piz & (T > 0.66)
    P.mat(ch, "charco", 0.0)
    E = np.zeros_like(ch)
    E[:, :-1] = ch[:, 1:]
    P.tono(ch & ~E, 1.2)                                   # orilla de arriba: reflejo
    E = np.zeros_like(ch)
    E[:, 1:] = ch[:, :-1]
    P.tono(ch & ~E, -1.2)
    al = piz & ~ch & (ruido3((*P.n, 1), 6, sem + 3)[..., 0] > 0.84)
    P.mat(al, "alga", tonos_hoja(r, P.n) - 1.5)


ROTA = letras("""
##############
##############
############..
##########....
#########.....
#######.......
######......##
#####......###
###.......####
##.........###
#..........###
............##
.....##.....##
....####.....#""")


def losa(rota=False):
    """Losa de 14 × 0.5 × 14 studs (cubitos de 1/8): lajas de pizarra mojada con charcos pintados; cara de arriba a 0.25. Sin luz.
    La rota conserva ~55 % de la piedra, con orillas en escalones de un stud y un islote."""
    L = Lz(112, 4, 112, 311 + rota, mx=1, my=1, k=1.0)
    L.cj(-56, 0, -56, 56, 4, 56, "pizarra")
    zona = None
    if rota:
        K = np.kron(ROTA[::-1].T, np.ones((8, 8), bool))           # [x][z], el renglón de arriba del dibujo es +Z
        P = L.piel("arriba")
        zona = P.hoja()
        zona[L.cx - 56:L.cx + 56, L.cz - 56:L.cz + 56] = K
        L.m[~zona[:, None, :].repeat(L.m.shape[1], 1)] = 0
    empedrar(L, ND.partir(np.random.default_rng(17 if not rota else 18), -56, -56, 56, 56), zona, 5 + rota)
    for lado in CUATRO:
        P = L.piel(lado)
        P.tono(P.ok, -1.4)
    if rota:       # la orilla rota: canto claro arriba
        P = L.piel("arriba")
        Z = zona
        E = Z.copy()
        E[1:] &= Z[:-1]
        E[:-1] &= Z[1:]
        E[:, 1:] &= Z[:, :-1]
        E[:, :-1] &= Z[:, 1:]
        ori = Z & ~E
        ori[L.cx - 56, :] = ori[L.cx + 55, :] = False
        ori[:, L.cz - 56] = ori[:, L.cz + 55] = False
        P.tono(ori & P.mats("pizarra", "charco"), 1.4)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)))


def sello():
    """Medallón de 28 × 0.5 × 28 studs: el Leviatán enroscado mordiéndose la cola, visto desde arriba (cabeza hacia +Z), en mosaico de
    bronce, azul y hueso, dentro de un aro de olas cuadradas; al centro, el rombo rojo. Teselas de medio stud. Luz sólo en los ojos."""
    L = Lz(224, 4, 224, 321, mx=1, my=1, k=1.0)
    G = L.gemelo(0.1)
    L.cj(-112, 0, -112, 112, 4, 112, "pizarra")
    lajas = ND.partir(np.random.default_rng(19), -112, -112, 112, 112)
    n = 56
    u = np.arange(n)[:, None] + 0.5 - n / 2 + np.zeros((1, n))
    v = np.arange(n)[None, :] + 0.5 - n / 2 + np.zeros((n, 1))
    rr = np.hypot(u, v)
    ang = np.arctan2(v, u)
    C = np.zeros((n, n), int)   # 0 fondo, 1 bronce, 2 bronce claro, 3 azul, 4 azul oscuro, 5 hueso, 6 luz, 7 bronce oscuro, 8 fuera, 9 coral, 10 azul claro
    C[rr >= 28] = 8
    aro = (rr >= 23.4) & (rr < 28)
    C[aro] = 1
    p = ((ang + np.pi) / (2 * np.pi / 22)) % 1.0
    C[aro & (p < 0.5) & (rr >= 26.3) & (rr < 27.3)] = 4                                # ola cuadrada continua: arco de afuera, bajada, arco de adentro, subida
    C[aro & (p >= 0.5) & (rr >= 24.3) & (rr < 25.3)] = 4
    C[aro & (((p >= 0.4) & (p < 0.5)) | (p >= 0.9)) & (rr >= 24.3) & (rr < 27.3)] = 4
    C[aro & (p >= 0.12) & (p < 0.28) & (rr >= 24.5) & (rr < 25.5)] = 2
    C[(rr >= 22.2) & (rr < 23.4)] = 7
    C[(rr >= 22.2) & (rr < 23.4) & (np.floor((ang + np.pi) / (2 * np.pi / 44)) % 4 == 0)] = 5
    Cr = C.copy()
    # el cuerpo: aro que adelgaza de la nuca a la cola (t = 0 en la cabeza, crece hacia +X y da la vuelta)
    R0 = 14.0
    t = ((np.pi / 2 - ang) % (2 * np.pi)) / (2 * np.pi)
    w = 4.3 - 2.7 * t
    d = rr - R0
    cuerpo = (np.abs(d) < w) & (t > 0.03) & (t < 0.985)
    seg = np.floor(t * 46).astype(int)
    C[cuerpo] = 3
    C[cuerpo & (seg % 3 == 0) & (d > -w + 1.6)] = 4
    C[cuerpo & (d > w - 1.1)] = 10                                 # lomo claro
    C[cuerpo & (d < -w + 1.5)] = 5                                 # panza
    C[cuerpo & (d < -w + 1.5) & (seg % 2 == 0)] = 2
    pua = (d >= w) & (d < w + 2.1 - 1.2 * t) & (t > 0.08) & (t < 0.9) & (seg % 4 == 1)
    C[pua] = 5
    C[cuerpo & (t > 0.115) & (t < 0.15)] = 1                       # collar de bronce
    C[cuerpo & (t > 0.115) & (t < 0.15) & (np.abs(d) < 1.2)] = 2
    C[cuerpo & (t > 0.48) & (t < 0.505)] = 1
    C[(np.abs(d) < 3.4) & (t >= 0.985)] = 3                        # punta de la cola dentro del hocico (se pinta antes que la cabeza)
    # la cabeza: mira a −X y muerde la cola
    hv = v - R0
    ah = np.abs(hv)
    cab = ((u >= -5.5) & (u < 6.5) & (ah < 6.6)) | ((u >= -9.5) & (u < -5.5) & (ah < 5.0)) | ((u >= -13.5) & (u < -9.5) & (ah < 3.8))
    for s_ in (-1, 1):                                             # aletas de la nuca (antes que la cabeza) y cuernos de coral
        for i in range(4):
            C[(u >= 3.5 + i) & (u < 9.5 + i) & (np.abs(hv - s_ * (7.0 + i * 1.1)) < 0.6)] = 10 if i % 2 == 0 else 5
        C[(u >= 6.5) & (u < 11.5) & (np.abs(hv - s_ * 3.2) < 1.1)] = 9
        C[(u >= 10.5) & (u < 13.5) & (np.abs(hv - s_ * 4.6) < 1.1)] = 9
    C[cab] = 4
    C[cab & (ah >= 5.5) & (u >= -5.5)] = 3
    C[cab & (u >= 4.5)] = 3
    boca = (u < -4.5) & (u >= -13.5) & (ah < 0.6 + (-4.5 - u) * 0.17)
    C[boca] = 0
    C[(u < -6.5) & (u >= -18) & (ah < 1.1)] = 10                   # la cola, de la que muerde
    C[(u < -6.5) & (u >= -18) & (ah < 1.1) & (np.floor(u) % 3 == 0)] = 3
    borde = cab & ~boca & (u < -5.5) & (ah < 1.7 + (-4.5 - u) * 0.17)
    C[borde & (np.floor(u) % 2 == 0)] = 5                          # dientes
    C[cab & (u >= -4.5) & (u < 2.5) & (ah < 2.1)] = 1              # máscara de bronce de la frente con su rombo
    C[(np.abs(u + 1) + ah < 1.6)] = 2
    C[cab & (u >= -4.5) & (u < -1.5) & (np.abs(ah - 3.9) < 1.1)] = 6           # los ojos
    C[cab & (u >= -1.5) & (u < 0.5) & (np.abs(ah - 3.9) < 1.1)] = 0
    C[cab & (u >= 2.5) & (u < 3.5) & (ah < 6.6)] = 1                             # collar
    # centro: disco de bronce con el rombo rojo
    C[rr < 7.4] = 7
    C[rr < 6.4] = 1
    C[np.abs(u) + np.abs(v) < 5.0] = 9
    C[np.abs(u) + np.abs(v) < 2.9] = 5
    C[np.abs(u) + np.abs(v) < 1.2] = 9
    C[(rr >= 8.4) & (rr < 9.4) & (np.floor((ang + np.pi) / (2 * np.pi / 16)) % 2 == 0) & (C == 0)] = 4
    C = np.where(rr >= 22.2, Cr, C)
    K = np.kron(C, np.ones((4, 4), int))
    P = L.piel("arriba")
    i0, j0 = L.cx - 112, L.cz - 112
    full = np.full(P.n, 8)
    full[i0:i0 + 224, j0:j0 + 224] = K
    empedrar(L, lajas, zona=full == 8)
    r = L.r
    var = np.zeros(P.n, np.float32)
    var[i0:i0 + 224, j0:j0 + 224] = np.kron(r.choice([-0.5, 0, 0, 0.4], (n, n)), np.ones((4, 4)))
    for c, (m, tt) in {0: ("pizarra", -0.8), 1: ("bronce", 0.0), 2: ("bronce", 2.2), 3: ("vela", 0.6), 4: ("escama", 0.6), 5: ("hueso", 0.0), 6: ("vela", 3), 7: ("bronce", -2.0), 9: ("coral", 0.3),
                       10: ("vela", 3.0)}.items():
        P.mat(full == c, m, var + tt)
    lech = np.zeros(P.n, bool)
    lech[i0:i0 + 224, j0:j0 + 224] = (np.arange(224)[:, None] % 4 == 3) | (np.arange(224)[None, :] % 4 == 3)
    P.tono(lech & (full < 8) & (full > 0), -1.6), P.tono(lech & (full == 0), -0.7), P.tono(lech & (full > 8), -1.6)
    fig = (full != 0) & (full != 8)
    orilla = np.zeros(P.n, bool)
    orilla[1:] |= fig[:-1]
    orilla[:-1] |= fig[1:]
    orilla[:, 1:] |= fig[:, :-1]
    orilla[:, :-1] |= fig[:, 1:]
    P.tono(orilla & (full == 0), -1.4)
    P.luz(G, (full == 6) & ~lech, "celeste", surco=None)
    for lado in CUATRO:
        Q = L.piel(lado)
        Q.tono(Q.ok, -1.4)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


# ═════════════════════════ LA ENTRADA ═════════════════════════
def barco():
    """El barco encallado, 26 × 30 × 40 studs: la mitad de adelante de un barco viejo con la proa en alto (18°) hacia +Z. El corte mira a −Z
    y deja ver la bodega (13 de ancho × 11 de alto, a ras del piso) llena de luz: al fondo, un mamparo de agua que alumbra; en el piso, el agua
    que sale y escurre sobre el pasto. Casco en un lienzo girado; tierra, piedras, agua, lianas y el árbol, derechos. Cubitos de 1/4."""
    k = 2.0
    X0, LARGO, ALTO, MANGA, INC, HUNDE = -86, 132, 60, 60, 18, 10
    H = Lz(180, 116, 72, 331, mx=2, my=2, k=k)
    r = H.r
    c = casco(H, X0, LARGO, ALTO, MANGA, proa=52, castillo=(88, 10), mat="tablaG", grosor=4, piso=3, borda=6, pantoque=((5, 3),), quilla=0.3, hueco_hasta=74)
    u, y, z, yy, hby = c["u"], c["y"], c["z"], c["yy"], c["hby"]
    cub = ALTO - 6
    # cuadernas y vigas de la bodega (marcos cada 4 studs)
    H.forma(c["hueco"] & (u % 16 >= 9) & (u % 16 < 12) & ((np.abs(z) >= hby - 6) | (y >= cub - 6)) & (y < cub - 3) & (u < 68), "madera", 1.0)
    # el mamparo de agua que alumbra, con su marco
    H.forma(c["hueco"] & (u >= 70) & (u < 74) & (y < cub - 3), "celeste")
    H.forma(c["hueco"] & (u >= 69) & (u < 74) & (y < cub - 3) & (np.abs(z) < 13) & (y >= 12) & (y < 42), "claro")
    H.forma(c["hueco"] & (u >= 66) & (u < 70) & (y < cub - 3) & ((np.abs(z) >= 19) | (y >= 46)), "madera", 0.4)
    # el corte: derecho en el mundo (el casco va inclinado), con tablones de distinto largo
    jy = np.array([0, 6, 2, 10, 0, 4, 12, 2])[(np.arange(H.m.shape[1]) // 6) % 8][None, :, None]
    jz = np.array([0, 4, 1, 7, 2, 0, 5, 3, 8, 1])[(np.arange(H.m.shape[2]) // 6) % 10][None, None, :]
    corte = np.floor(y / 12) * 4
    H.forma(((u + 0.5) * math.sin(math.radians(INC)) + (y + 0.5) * math.cos(math.radians(INC)) < HUNDE - 1) & (u < 60), None)      # lo que quedaría bajo tierra
    H.forma((u < corte + jy) & (u < 50) & (y < cub - 3), None)
    H.forma((u < corte + jz + 2) & (u < 50) & (y >= cub - 3), None)
    for sz in (-1, 1):
        z0, z1 = sorted((sz * 31, sz * 30))
        H.cj(X0 + 20, ALTO - 16, z0, X0 + 90, ALTO - 12, z1, "tabla", 0.4), H.cj(X0 + 8, 20, z0, X0 + 84, 23, z1, "tabla", 0.0)
    # palo mayor quebrado, verga atravesada y jirones de vela
    mx = X0 + 56
    H.cj(mx - 3, cub, -3, mx + 3, cub + 50, 3, "madera", 1.0), H.cj(mx - 3, cub + 50, -3, mx, cub + 57, 1, "madera", 1.8)
    H.cj(mx - 5, cub + 36, -35, mx - 1, cub + 40, 31, "madera", 1.4)
    H.cj(mx - 6, cub + 35, -5, mx, cub + 41, 5, "bronce", 0)
    for z0, w, l in ((-33, 7, 22), (-26, 6, 30), (-20, 8, 34), (-12, 8, 28), (7, 5, 8), (20, 5, 14), (25, 5, 6)):
        H.cj(mx - 6, cub + 36 - l, z0, mx - 5, cub + 36, z0 + w, "lona", float(r.choice([-0.5, 0, 0.5])))
    # castillo, bauprés, roda y mascarón
    for i in range(4):
        H.cj(X0 + 132 + i * 10, 58 + i * 3, -2, X0 + 145 + i * 10, 62 + i * 3, 2, "madera", 1.2)
    # la roda sube en escalones como un cuello y arriba lleva el mascarón: la cabeza del Leviatán en bronce
    H.cj(X0 + 124, 24, -3, X0 + 131, 66, 3, "madera", 0.6), H.cj(X0 + 127, 60, -4, X0 + 135, 80, 4, "tabla", 0.2), H.cj(X0 + 126, 66, -5, X0 + 136, 71, 5, "bronce", 0.4)
    cabeza_serpiente(H, X0 + 131, 76, 0, 1)
    for sz in (-1, 1):                                                         # regala
        z0, z1 = sorted((sz * 31, sz * 28))
        H.cj(X0 + 24, ALTO - 2, z0, X0 + 88, ALTO, z1, "tabla", 0.5)
    # matas de hojas en la borda y la cubierta
    for x0, y0, z0, x1, y1, z1 in ((X0 + 30, ALTO, -31, X0 + 46, ALTO + 5, -24), (X0 + 62, ALTO, 22, X0 + 80, ALTO + 6, 31), (X0 + 92, 70, -24, X0 + 110, 75, -12), (X0 + 40, cub, 4, X0 + 54, cub + 4, 16),
                                   (X0 + 112, 70, 4, X0 + 124, 74, 14)):
        H.mata(x0, y0, z0, x1, y1, z1)
    # ── pintura ──
    pinta_madera(H, CUATRO, 4, tapa=False)
    tablas(H.piel("arriba"), r, 4, MADERAS, -2.0, horizontal=True, veta=0.6)
    for lado in ("frente", "atras"):
        P = H.piel(lado)
        xx, yv = plano(P, 1)
        mad = P.mats("tablaG")
        P.mat(mad & (yv >= ALTO - 16) & (yv < ALTO - 12) & (xx < X0 + 88), "tabla", 0.3)               # cintón oscuro
        for uu in (96, 112):
            placa(P, X0 + uu, 44, X0 + uu + 8, 52, "bronce", -0.5, 0, sobre=("tablaG",))
            P.tono(P.rect(X0 + uu + 2, 46, X0 + uu + 6, 50), -6)
        tapete(P, r, 0.2, 12, "hoja", sobre=MADERAS, zona=P.rect(-999, 0, X0 + 122, 999))
        escurre(P, r, (0, 0, 2, 4, 6, 9, 14, 20), 1.0, corte=0.44, mat="hoja", sobre=MADERAS, zona=P.rect(-999, 0, X0 + 122, 999))
    Ar = H.piel("arriba")
    tapete(Ar, r, 0.42, 10, "hoja", sobre=MADERAS, orilla=1.0, zona=Ar.rect(-999, -999, X0 + 122, 999))
    Iz = H.piel("izq", H.b(mx - 6, cub - 2, -34, mx - 5, cub + 36, 31))
    zz, yv = plano(Iz, 1)
    lo = Iz.mats("lona")
    Iz.tono(lo & (yv % 7 < 1), -1.3)
    Iz.mat(lo & (np.abs(np.abs(zz + 18) + np.abs(yv - (cub + 20)) - 8) < 1.6), "coral", -0.6)
    viejo(H, 9, 8, 0.6, 0.64, 0, de=("bronce",))
    filos(H, TODO5, 0.8, 1.0, 1.0, mats=MADERAS + ("lona",))
    brillo(H, None, sobre=MADERAS, pasos=((2.4, 1), (1.6, 2), (0.9, 3), (0.4, 4)))
    en = (-X0 * k, -HUNDE * k, -120)
    art = (0, -HUNDE * k, -120)
    giro = (0, -90, INC)
    partes = [P_(H, en, giro, art)]

    def donde(uu, yy_, zz=0):
        """Punto del casco (u, y, z en cubitos del casco) → cubitos derechos del mundo (x, y, z)."""
        return a_mundo((X0 + uu, yy_, zz), k, en, giro, art) / k
    # ── el suelo: agua que alumbra, tierra levantada, piedras, lianas ──
    S = Lz(104, 58, 160, 332, mx=2, my=2, k=k)
    S.cj(-24, 0, -66, 24, 1, -34, "celeste"), S.cj(-12, 0, -73, 10, 1, -60, "celeste"), S.cj(-6, 0, -80, 4, 1, -73, "celeste")
    S.cj(-12, 0, -62, 10, 1, -42, "claro"), S.cj(-5, 0, -70, 3, 1, -62, "claro")
    for sx in (-1, 1):
        for a, b, z0, z1, h, m, t in ((30, 52, -72, -40, 5, "tierra", 0), (31, 46, -66, -46, 10, "tierra", 0.5), (30, 40, -40, -8, 9, "piedra", -0.5), (32, 50, -30, 6, 5, "tierra", 0),
                                      (30, 42, -8, 30, 16, "tierra", 0.3), (30, 48, 26, 56, 24, "piedra", 0), (34, 52, 10, 40, 8, "piedra", -0.4), (26, 40, 50, 70, 14, "piedra", 0.3)):
            if sx > 0:
                z0, z1, h = z0 + 6, z1 + 4, h + 2
            x0, x1 = sorted((sx * a, sx * b))
            S.cj(x0, 0, z0, x1, h, z1, m, t)
    for z0, z1, h in ((-12, 14, 4), (14, 38, 12), (38, 62, 20)):                                       # la rampa de tierra bajo el casco
        S.cj(-28, 0, z0, 28, h, z1, "tierra", -0.6)
    S.cj(-20, 0, 58, 22, 30, 74, "piedra", 0), S.cj(-10, 0, 70, 12, 18, 80, "piedra", -0.4)            # peñas bajo la proa
    yt = int(donde(ALTO * 0.325, ALTO)[1])
    for x, l, w in ((-31, 30, 3), (-26, 16, 2), (-12, 8, 3), (16, 10, 2), (24, 22, 3), (29, 36, 3)):               # lianas que cuelgan del corte
        b = S.cj(x, yt - l, -62, x + w, yt + 1, -61, "hoja", -2.0)
        S.t[b[0]:b[3], b[1]:b[4]:5, b[2]:b[5]] = 1.0
    P = S.piel("arriba")
    tapete(P, r, 0.7, 9, "hoja", sobre=("tierra", "piedra"), orilla=1.0)
    for lado in CUATRO:
        Q = S.piel(lado)
        sillares(Q, r, 8, (10, 18), ("piedra",))
        escurre(Q, r, (0, 1, 2, 3, 5), 1.0, corte=0.4, mat="hoja", sobre=("tierra", "piedra"))
    ND.estratos(S, 3, ("tierra",), 0.8)
    filos(S, TODO5, 0.8, 1.0, 1.0, mats=("tierra", "piedra"))
    brillo(S, None, sobre=("tierra", "piedra", "hoja"))
    partes.append(P_(S.sin_piso()))
    # ── el árbol joven que creció en la cubierta ──
    T = Lz(36, 36, 36, 333, mx=1, my=1, k=k)
    T.cj(-2, 0, -2, 2, 20, 2, "tronco", 0), T.cj(-2, 11, -2, 9, 14, 1, "tronco", 0.5), T.cj(7, 11, -2, 10, 20, 1, "tronco", 0.8)
    T.mata(-12, 18, -10, 6, 25, 8), T.mata(-8, 25, -7, 4, 31, 5), T.mata(-5, 31, -4, 2, 36, 3), T.mata(4, 18, -8, 16, 24, 4), T.mata(-16, 14, 2, -8, 19, 10)
    p = donde(80, cub, 14)
    partes.append(P_(T.sin_piso(), tuple(float(q) * k for q in (p[0], p[1] - 2, p[2]))))
    return partes


# ═════════════════════════ LO QUE SE VE POR LOS ARCOS (lejos y con neblina: silueta y dos o tres planos de color) ═════════════════════════
def pinta_lejos(L, mats, lados=TODO5, sem=5, f=0.9):
    """Manchas grandes y calladas, y el canto de arriba un poco más claro."""
    for lado in lados:
        P = L.piel(lado)
        M = P.mats(*mats)
        P.tono(M & (ruido3((*P.n, 1), 9, sem)[..., 0] > 0.58), -f)
        P.tono(M & (ruido3((*P.n, 1), 7, sem + 4)[..., 0] > 0.7), f * 0.7)
    filos(L, lados, 0.7, 0.8, 0.9, mats=mats)


def bosque_alga():
    """Bosque de alga gigante de 18 × 30 × 8 studs: seis tallos de distinto alto que ondulan, con hojas, sobre un lomo de roca."""
    L = Lz(72, 120, 32, 811, mx=2, my=2, k=2.0)
    L.cj(-36, 0, -16, 36, 4, 16, "arenaHonda", -0.5), L.cj(-28, 4, -10, 20, 8, 12, "pizarra", -0.5)
    # (x, z, alto, tono, hacia dónde empieza la onda)
    for x, z, alto, t, s0 in ((-28, 8, 86, -1.4, 1), (-16, -6, 120, 0.8, -1), (-4, 10, 100, -1.0, 1), (7, -10, 74, 1.2, 1), (18, 4, 112, -0.2, -1), (28, -4, 58, 0.6, -1)):
        y, i = 4, 0
        while y < alto:
            h = min(28, alto - y)
            dx = s0 * (4, 0, -4, 0)[i % 4]
            g = 7 if alto - y > 56 else 5 if alto - y > 28 else 4
            L.cj(x + dx - g // 2, y, z - 2, x + dx + g - g // 2, y + h, z + 2, "algaHonda", t + 0.02 * y)
            if i % 2 == 1 and y + 10 < alto and (x + i) % 3 != 0:                                                  # hoja: sale del lado de afuera de la onda y cuelga
                sx = 1 if dx >= 0 else -1
                a0, a1 = sorted((x + dx + sx * 2, x + dx + sx * 12))
                L.cj(a0, y + 8, z, a1, y + 14, z + 2, "algaHonda", t + 1.4)
                if i % 4 == 1:
                    a0, a1 = sorted((x + dx + sx * 9, x + dx + sx * 13))
                    L.cj(a0, y + 2, z, a1, y + 9, z + 2, "algaHonda", t + 0.8)
            y, i = y + h, i + 1
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        al = P.mats("algaHonda")
        a, b = plano(P, 1)
        P.tono(al & (b % 11 < 1), -1.2)                                                       # nudos del tallo
    pinta_lejos(L, ("pizarra", "arenaHonda", "algaHonda"), f=0.6)
    return pieza(P_(L.sin_piso()))


def ruina_honda():
    """Ruina honda de 22 × 26 × 8 studs: tres columnas del templo a distinta altura, un pedazo de arquitrabe sobre dos, y una inclinada. Un solo glifo encendido."""
    L = Lz(88, 104, 32, 821, mx=2, my=2, k=2.0)
    L.cj(-44, 0, -16, 30, 5, 16, "pizarra", -1.0), L.cj(-44, 5, -13, -2, 9, 13, "pizarra", -0.4)
    # columna alta (izquierda) y la del medio, con su basa y su capitel
    for x0, x1, top in ((-40, -24, 88), (-12, 4, 88)):
        L.cj(x0 - 2, 9 if x0 < -20 else 5, -10, x1 + 2, 15, 10, "pizarra", 0.4)
        L.cj(x0, 15, -8, x1, top - 6, 8, "pizarra", 0.0)
        L.cj(x0 - 2, top - 6, -10, x1 + 2, top, 10, "pizarra", 0.6)
    L.cj(-44, 88, -11, 12, 99, 11, "pizarra", 0.2)                                            # arquitrabe: se rompe pasando la columna del medio
    L.cj(-44, 99, -9, -18, 104, 9, "pizarra", 0.8), L.quita(6, 94, -16, 12, 99, 16)
    L.cj(8, 5, -12, 22, 11, -2, "pizarra", 0.3), L.cj(14, 5, 2, 30, 9, 14, "pizarra", -0.6)   # el pedazo que cayó
    G = L.gemelo()
    P = L.piel("frente")
    a, b = plano(P, 1)
    pz = P.mats("pizarra")
    P.tono(pz & (b > 15) & (b < 82) & (b % 16 < 1), -1.6)                                     # tambores
    P.tono(pz & (b >= 90) & (b < 97) & (a % 8 < 1), -1.4)                                     # dentículos del arquitrabe
    P.luz(G, P.pon(s_rombo(3, 1), -4, 60), "celeste", surco=-1.5)
    # la inclinada: más baja, recargada hacia afuera
    C = Lz(20, 62, 20, 822, mx=1, my=1, k=2.0)
    C.cj(-10, 0, -10, 10, 5, 10, "pizarra", 0.4), C.cj(-8, 5, -8, 8, 56, 8, "pizarra", -0.3), C.cj(-8, 56, -8, 2, 62, 8, "pizarra", 0.3)
    Pc = C.piel("frente")
    a, b = plano(Pc, 1)
    Pc.tono(Pc.mats("pizarra") & (b % 16 < 1) & (b > 5), -1.6)
    for X in (L, C):
        pinta_lejos(X, ("pizarra",), sem=7, f=0.7)
        escurre_ = [X.piel(l) for l in ("frente",)]
        for Q in escurre_:
            escurre(Q, X.r, (0, 0, 2, 4, 7), 0.8, corte=0.5, mat="algaHonda", sobre=("pizarra",))
    L.esconder("abajo", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()), P_(G), P_(C.sin_piso(), (60, 4, 0), (0, 0, 11), (60, 4, 0)))


def loma_mar():
    """Loma de 40 × 9 × 14 studs: arena oscura y roca en escalones anchos, dos abanicos de coral y costillas asomadas."""
    L = Lz(160, 36, 56, 831, mx=2, my=2, k=2.0)
    L.cj(-80, 0, -28, 80, 5, 28, "arenaHonda", -0.6)
    L.cj(-72, 5, -22, 40, 9, 26, "arenaHonda", 0.0), L.cj(-60, 9, -14, 8, 13, 24, "arenaHonda", 0.5), L.cj(-50, 13, -6, -16, 17, 22, "arenaHonda", 1.0)
    L.cj(30, 0, -24, 72, 12, 18, "pizarra", -0.4), L.cj(40, 12, -16, 66, 19, 12, "pizarra", 0.3), L.cj(-80, 0, -26, -62, 8, -4, "pizarra", 0.0), L.cj(12, 5, -26, 30, 9, -12, "pizarra", 0.4)   # rocas
    for x, y, z, hs in ((-33, 17, 6, (7, 12, 16, 13, 8)), (53, 19, -2, (6, 11, 14, 9))):    # abanicos de coral: un pie y dedos de distinto alto
        n = len(hs)
        L.cj(x - 3, y - 2, z, x + 3, y + 3, z + 3, "coralHondo", -1.0)
        L.cj(x - 3 * n, y + 3, z, x + 3 * n, y + 7, z + 3, "coralHondo", -0.4)
        for i, h in enumerate(hs):
            L.cj(x - 3 * n + 6 * i, y + 7, z, x - 3 * n + 6 * i + 5, min(36, y + 4 + h), z + 3, "coralHondo", 0.2 + 0.08 * h)
    for i, (x, h) in enumerate(((-6, 15), (4, 12), (14, 8))):                                # costillas asomadas, medio enterradas
        y0 = 13 if x < 8 else 9
        L.cj(x, y0, -10, x + 4, y0 + h, -6, "hueso", -4.2), L.cj(x, y0 + h - 4, -6, x + 4, y0 + h, 2, "hueso", -3.6)
    pinta_lejos(L, ("arenaHonda", "pizarra", "coralHondo"), sem=9, f=0.7)
    return pieza(P_(L.sin_piso()))


def caida_png(destino="imagenes/Caida.png"):
    """Vetas de agua que cae, 256 × 256 en grises con transparencia, en bloques de 4 px; se repite sin costura a los cuatro lados."""
    from PIL import Image
    r = np.random.default_rng(4242)
    n = 64
    gris, alfa = np.zeros((n, n), np.uint8), np.zeros((n, n), np.uint8)
    while (alfa > 0).mean() < 0.30:
        x, w, y0, l = int(r.integers(0, n)), int(r.choice([1, 1, 1, 2])), int(r.integers(0, n)), int(r.integers(8, 34))
        v = int(r.choice([150, 180, 205, 230]))
        for i in range(l):                                               # i = 0 es la cabeza (abajo): más clara y llena; la cola se apaga
            y = (y0 - i) % n
            f = i / l
            for dx in range(w):
                c = (x + dx) % n
                gris[y, c] = max(gris[y, c], 255 if i < 2 else v - int(40 * f))
                alfa[y, c] = max(alfa[y, c], 255 if f < 0.55 else 190 if f < 0.8 else 120)
    g, a = np.kron(gris, np.ones((4, 4), np.uint8)), np.kron(alfa, np.ones((4, 4), np.uint8))
    Image.fromarray(np.dstack([g, g, g, a]), "RGBA").save(destino)
    print(f"{destino}: {g.shape[1]}×{g.shape[0]}, cubierto {(alfa > 0).mean() * 100:.0f} %")


TOPES = dict(MuroMarA=1300, MuroMarB=1300, Cascada=280, GaleonRoto=2700, ColumnaMar=1000, ColumnaMarRota=650, CostillasMar=550, CoralRojo=500, CoralAbanico=260, AnclaMar=420, FarolMar=260,
             TesoroMar=520, LosaMar=200, LosaMarRota=240, SelloMar=1000, BarcoEncallado=2700, BosqueAlga=420, RuinaHonda=420, LomaMar=420)
MEDIDAS = dict(MuroMarA=(44, 40, 9), MuroMarB=(44, 44, 9), Cascada=(10, 44, 5), GaleonRoto=(52, 36, 24), ColumnaMar=(11, 20, 11), ColumnaMarRota=(11, 11, 11), CostillasMar=(20, 18, 9),
               CoralRojo=(9, 11, 8), CoralAbanico=(8, 9, 3), AnclaMar=(10, 14, 5), FarolMar=(3, 11, 3), TesoroMar=(10, 4.5, 8), LosaMar=(14, 0.5, 14), LosaMarRota=(14, 0.5, 14),
               SelloMar=(28, 0.5, 28), BarcoEncallado=(26, 30, 40), BosqueAlga=(18, 30, 8), RuinaHonda=(22, 26, 8), LomaMar=(40, 9, 14))
PIEZAS = {
    "MuroMarA": lambda: muro("A"), "MuroMarB": lambda: muro("B"), "Cascada": cascada, "GaleonRoto": galeon, "ColumnaMar": columna, "ColumnaMarRota": lambda: columna(True),
    "CostillasMar": costillas, "CoralRojo": coral_rojo, "CoralAbanico": coral_abanico, "AnclaMar": ancla, "FarolMar": farol, "TesoroMar": tesoro,
    "LosaMar": losa, "LosaMarRota": lambda: losa(True), "SelloMar": sello, "BarcoEncallado": barco,
    "BosqueAlga": bosque_alga, "RuinaHonda": ruina_honda, "LomaMar": loma_mar,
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
    if args == ["imagen"]:
        caida_png()
        sys.exit()
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Abismo_tmp"
    revisar(hacer("Abismo", PIEZAS, TOPES, carpeta, solo))
