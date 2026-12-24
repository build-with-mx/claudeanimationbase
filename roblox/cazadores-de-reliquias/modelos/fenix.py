"""El Fénix de Ceniza: ave de fuego hecha de plumas de bloques. 22 studs de alto, 40 de punta a punta.
Uso: fenix.py            → sal/JefeFenix.glb/.json
     fenix.py pluma      → sal/JefeFenixPrueba.* (hoja de plumas para afinarlas)"""
import math
import sys
import numpy as np
from taller import *

E = 8  # cubitos por stud

# ───────────── materiales ─────────────
# pluma: una sola rampa que va del vino casi negro al amarillo: el `tono` dice en qué parte de la llama está cada cubito
material("pluma", Material(["#16040A", "#2C0710", "#4A0B16", "#6E101B", "#93161D", "#B8211F", "#D63A1F", "#EC5A1E", "#F98322", "#FFAA2C", "#FFC83E", "#FFE27A"], 3, 0.0, 0.8, 0.3, 0.7))
material("ceniza", Material(["#0F0C0E", "#1B1619", "#292226", "#393034", "#4B4043", "#5F5354", "#756866", "#8C7F7A", "#A5988F", "#C2B6AA"], 3, 0.0, 0.95, 1.0, 1.0))
material("polvo", Material(["#2E282B", "#3A3336", "#4A4245", "#5A5052", "#6B6162", "#7B706E", "#8C817C", "#9C918A"], 3, 0.0, 1.0, 0.5, 0.35))
material("oroViejo", Material(["#241204", "#422407", "#663B0C", "#8A5613", "#AC721C", "#C98F2A", "#DFAC41", "#EEC966", "#F9E29A"], 4, 0.25, 0.5, 0.5, 1.1))
material("magma", Material(["#1A0606", "#330A07", "#5A1108", "#8C1C09", "#C2330B", "#EA5A10", "#FF8A1E", "#FFBE3C"], 2, 0.0, 0.9, 1.0, 0.6))
material("fuego", Material(luz="#FF6A14", derrame=3, fuerza=0.45))
material("llama", Material(luz="#FFD34A", derrame=2, fuerza=0.4))
material("azul", Material(luz="#8FE9FF", derrame=2, fuerza=0.4))
material("albo", Material(luz="#FFFFFF", derrame=2, fuerza=0.35))
# pluma de la segunda vida: del añil al blanco, como llama de gas
material("plumaLuz", Material(["#050B26", "#0A1846", "#102E70", "#1850A2", "#2478CC", "#3FA2E8", "#69C9F8", "#8FE9FF", "#C4F5FF", "#F0FCFF"], 3, 0.0, 0.8, 0.3, 0.7))
ROCA = ("ceniza", "oroViejo", "magma", "pluma", "polvo")
SUBE = 6   # todo el cuerpo va 6 cubitos más arriba que sus medidas de diseño: es lo que crecieron las patas


# ───────────── huesos: cada pieza se esculpe derecha y aquí se le da su postura de descanso ─────────────
def angulos(R):
    """Grados (x, y, z) de una matriz hecha con `matriz` (orden Y·X·Z)."""
    return (math.degrees(math.asin(max(-1, min(1, -R[1, 2])))), math.degrees(math.atan2(R[0, 2], R[2, 2])), math.degrees(math.atan2(R[1, 0], R[1, 1])))


class Arbol:
    """Guarda dónde quedó cada articulación ya girada para colgarle hijos."""
    def __init__(self, modelo, sube=0):
        self.M, self.n = modelo, {"": (np.array((0.0, sube, 0.0)), np.eye(3), np.zeros(3))}  # nombre → (articulación final, giro acumulado, articulación de diseño)

    def pon(self, nombre, padre, L, art, giro=(0, 0, 0), brazo=None, espejo=False, num=1, **extra):
        """art: articulación en las medidas con que se esculpió el lienzo. brazo: de la articulación del padre a ésta, visto en el
        marco del padre sin girar (si falta, sale de restar las dos articulaciones de diseño). giro: respecto al padre."""
        Jp, Rp, Dp = self.n[padre]
        art = np.array(art, float)
        brazo = art - Dp if brazo is None else np.array(brazo, float)
        J, R = Jp + Rp @ brazo, Rp @ matriz(giro)
        self.n[nombre] = (J, R, art)
        en, g = J - art, angulos(R)
        if espejo:  # la pieza izquierda: todo volteado en X
            J, en, g = J * (-1, 1, 1), en * (-1, 1, 1), (g[0], -g[1], -g[2])
        self.M.pieza(nombre, padre, tuple(J), L, num, espejo, tuple(en), tuple(round(a, 3) for a in g), **extra)
        return J

    def donde(self, nombre, punto):
        """A dónde fue a dar un punto de diseño de esa pieza."""
        J, R, D = self.n[nombre]
        return J + R @ (np.array(punto, float) - D)


# ───────────── plumas ─────────────
def silueta(largo, ancho, tallo=6, punta=(5, 5, 4), sesgo=1.0, muescas=()):
    """Silueta de una pluma de bloques que cuelga: [v][u], raíz arriba. Lados rectos y punta en escalones gordos.
    sesgo: 1 = la punta queda del lado del filo (u = 0), como cuchillo; 0.5 = punta al centro."""
    F = hoja(ancho, largo)
    n = len(punta)
    v0 = largo - sum(punta)
    quita = (ancho - max(3, ancho // 4)) / n
    for v in range(largo):
        a, b = 0.0, float(ancho)
        if v < tallo:  # cañón
            a, b = ancho * 0.25, ancho * 0.75
        elif v < tallo + 3:
            a, b = ancho * 0.12, ancho * 0.88
        if v >= v0:
            k, s = 0, v0
            for p in punta:
                s += p
                k += 1
                if v < s:
                    break
            a, b = max(a, quita * k * (1 - sesgo)), min(b, ancho - quita * k * sesgo)
        F[v, int(round(a)):max(int(round(a)) + 1, int(round(b)))] = True
    for f, hondo in muescas:  # barbas abiertas del lado de atrás: mordidas cuadradas
        v = int(largo * f)
        F[v:v + 3, ancho - hondo:] = False
    return F


def pluma(largo, ancho, bandas, sem=1, grosor=2, punta=(5, 5, 4), sesgo=1.0, tallo=6, muescas=((0.52, 3), (0.74, 2)), pico=3, raquis=2, mat="pluma"):
    """Pluma de bloques: placas encimadas, cada una más corta; la de arriba es la raíz oscura y la de abajo asoma como punta encendida.
    bandas: de la raíz a la punta, (hasta dónde llega 0–1, tono). Raíz en (0, 0, 0), cuelga hacia −Y, cara buena a −Z."""
    n = len(bandas)
    mg = 1
    L = Lienzo(ancho + 2 * mg, largo + 2 * mg, grosor + n - 1 + 2 * mg, (-ancho / 2 - mg, -largo - mg, -(n - 1) - mg), semilla=sem)
    F = silueta(largo, ancho, tallo, punta, sesgo, muescas)
    v, u = np.mgrid[0:largo, 0:ancho]
    cw = max(2, round(ancho / 6))
    uc = (ancho - 1) / 2
    tono = np.full((largo, ancho), bandas[-1][1], float)
    nivel = np.zeros((largo, ancho), int)
    for i in range(n - 2, -1, -1):  # de la penúltima a la raíz: cada una tapa a la anterior
        fin, t = bandas[i]
        S = v < fin * largo + (pico - (np.abs(u - uc) // cw)) * pico
        tono[S], nivel[S] = t, n - 1 - i
    canto = np.zeros_like(F)
    canto[:-1] = nivel[:-1] > nivel[1:]
    zb = mg + n - 1
    vv, uu = np.nonzero(F)
    x, y = mg + ancho - 1 - uu, mg + largo - 1 - vv
    for z in range(grosor):
        L.m[x, y, zb + z] = NUM[mat]
        L.t[x, y, zb + z] = tono[vv, uu]
    for h in range(1, n):
        s = nivel[vv, uu] >= h
        L.m[x[s], y[s], zb - h] = NUM[mat]
        L.t[x[s], y[s], zb - h] = tono[vv, uu][s]
    C = Caras(L, (mg, mg, mg, mg + ancho, mg + largo, zb + grosor))
    # filo claro, lomo oscuro, canto encendido donde acaba cada placa y la vena al centro
    izq = F & ~np.roll(F, 1, 1)
    der = F & ~np.roll(F, -1, 1)
    izq[:, 0] |= F[:, 0]
    der[:, -1] |= F[:, -1]
    C.tono("frente", izq, 1.0), C.tono("frente", der, -1.6), C.tono("frente", canto & F & ~der, 1.3)
    if raquis:
        R = hoja(ancho, largo)
        R[2:largo - sum(punta) + 2, int(uc - raquis / 2 + 0.5):int(uc - raquis / 2 + 0.5) + raquis] = True
        C.tono("frente", R & F, 1.5)
        C.tono("atras", (R & F)[:, ::-1], 1.5)
    return L


BANDAS_ALA = ((0.42, 0.0), (0.68, 2.0), (0.86, 5.0), (1.0, 7.0))


# ───────────── ayudas para esculpir con medidas del modelo ─────────────
class Hondo(Caras):
    """Caras que buscan la piel aunque esté muy adentro (formas curvas), pintan sólo ciertos materiales y saben de medidas del modelo."""
    o = np.zeros(3, int)

    def piel(self, lado, M, desde=6, hasta=-90):
        return super().piel(lado, M, desde, hasta)

    def tono(self, lado, M, d, h=None, solo=None):
        i = self.en(lado, self.piel(lado, M)) if h is None else self.donde(lado, M, h)[0]
        if solo:
            s = np.isin(self.L.m[i], [NUM[q] for q in solo])
            i = tuple(a[s] for a in i)
        self.L.t[i] = np.clip(self.L.t[i] + d, -9, 9)

    def pon(self, lado, M, mat, tono=0, mas=0, solo=None):
        """Cambia el material de la piel (mas=1: un cubito por fuera; mat=None: lo quita)."""
        alto = self.piel(lado, M)
        i = self.en(lado, alto, mas)
        if solo:
            j = self.en(lado, alto)
            s = np.isin(self.L.m[j], [NUM[q] for q in solo])
            i = tuple(a[s] for a in i)
        self.L.m[i], self.L.t[i] = NUM[mat] if mat else AIRE, tono

    def U(self, lado, q):
        """Columna u de una medida del modelo (X en frente/atrás/arriba/abajo; Z en los costados)."""
        x0, y0, z0, x1, y1, z1 = self.c
        o = self.o
        return {"frente": x1 - 1 - (q - o[0]), "arriba": x1 - 1 - (q - o[0]), "atras": (q - o[0]) - x0, "abajo": (q - o[0]) - x0,
                "der": z1 - 1 - (q - o[2]), "izq": (q - o[2]) - z0}[lado]

    def V(self, lado, q):
        """Renglón v de una altura Y del modelo (o de una Z, en arriba/abajo)."""
        x0, y0, z0, x1, y1, z1 = self.c
        return (z1 - 1 - (q - self.o[2])) if lado in ("arriba", "abajo") else (y1 - 1 - (q - self.o[1]))


class Obra:
    """Un lienzo que se trabaja con las medidas del modelo (cubitos del mundo, ya en su lugar de diseño)."""
    def __init__(self, x0, y0, z0, x1, y1, z1, sem=1):
        self.o = np.array((x0, y0, z0), int)
        self.L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), sem)

    def c(self, x0, y0, z0, x1, y1, z1):
        o = self.o
        return (int(x0 - o[0]), int(y0 - o[1]), int(z0 - o[2]), int(x1 - o[0]), int(y1 - o[1]), int(z1 - o[2]))

    def caras(self, x0, y0, z0, x1, y1, z1):
        C = Hondo(self.L, self.c(x0, y0, z0, x1, y1, z1))
        C.o = self.o
        return C

    def caja(self, x0, y0, z0, x1, y1, z1, mat="pluma", tono=0, bisel=0, ejes="xyz", muerde=0, tam=3, sem=0):
        b = self.c(x0, y0, z0, x1, y1, z1)
        self.L.caja(*b, mat, tono)
        if bisel:
            self.L.bisel(b, bisel, ejes)
        if muerde:
            self.L.despostillar(b, muerde, tam, sem)
        return self.caras(x0, y0, z0, x1, y1, z1)

    def par(self, x0, y0, z0, x1, y1, z1, *a, **k):
        """La misma caja a los dos lados (x0 < x1 son medidas del lado derecho)."""
        return self.caja(x0, y0, z0, x1, y1, z1, *a, **k), self.caja(-x1, y0, z0, -x0, y1, z1, *a, **k)

    def xyz(self, paso=1):
        x, y, z = self.L.rejilla(paso)
        return x + self.o[0], y + self.o[1], z + self.o[2]

    def forma(self, si, mat="pluma", tono=0):
        C = Hondo(self.L, self.L.forma(si, mat, tono).c)
        C.o = self.o
        return C

    def esquinas(self, caja, cuales, largo, grosor=1, peldano=3, mat="oroViejo", sem=0):
        for k, q in enumerate(cuales):
            self.L.esquinero(self.c(*caja), q, largo, grosor, peldano, mat, semilla=sem + k)


def engorda(S, n=1):
    """Crece una forma n cubitos (vecinos de cara: las esquinas quedan matadas)."""
    for _ in range(n):
        T = S.copy()
        for eje in range(3):
            T |= correr(S, eje, 1) | correr(S, eje, -1)
        S = T
    return S


def escamas(C, lado, u0, v0, u1, v1, pw=8, ph=6, oscuro=-1.6, claro=1.0, solo=("pluma",), zona=None):
    """Plumitas pintadas en hileras encimadas, como tejas."""
    Wd, Hd = C.tam(lado)
    D, B = hoja(Wd, Hd), hoja(Wd, Hd)
    for r, v in enumerate(range(v0, v1, ph)):
        for u in range(u0 - pw + (pw // 2) * (r % 2), u1, pw):
            rect(D, u, v, 1, ph - 2)
            rect(D, u + 1, v + ph - 2, 1, 1), rect(D, u + pw - 1, v + ph - 2, 1, 1)
            rect(D, u + 2, v + ph - 1, pw - 3, 1)
            rect(B, u + 2, v + ph - 2, pw - 3, 1)
    lim = rect(hoja(Wd, Hd), u0, v0, u1 - u0, v1 - v0)
    if zona is not None:
        lim &= zona
    C.tono(lado, D & lim, oscuro, solo=solo), C.tono(lado, B & lim, claro, solo=solo)


def tejas(O, x0, x1, ytop, filas, z0, pw=8, tonos=(-0.5, 0.5, 1.5), lado=-1, grosor=3, corre=0):
    """Hileras de plumas cortas en relieve (cobertoras): la de arriba es la más salida y cada una cuelga sobre la siguiente.
    filas: altos de cada hilera. lado −1: cara al frente (−Z), +1: a la espalda. z0: plano más salido."""
    y = ytop
    for r, h in enumerate(filas):
        ya = y - h
        prof = max(1, grosor - r)
        za, zb = (z0 + r, z0 + r + prof) if lado < 0 else (z0 - r - prof, z0 - r)
        O.caja(x0, ya, za, x1, y, zb, "pluma", tonos[min(r, len(tonos) - 1)])
        L, o = O.L, O.o
        off = (pw // 2) * (r % 2) + corre
        for xs in range(x0 - pw + off, x1 + pw, pw):
            # entre pluma y pluma: una ranura; cada punta redondeada en escalón
            for dx, dy in ((0, 4), (1, 2), (pw - 1, 2), (2, 1), (pw - 2, 1)):
                xx = xs + dx
                if x0 <= xx < x1:
                    L.m[xx - o[0], ya - o[1]:ya - o[1] + dy, za - o[2]:zb - o[2]] = AIRE
            for xx in range(max(x0, xs + 2), min(x1, xs + pw - 1)):  # punta clara
                L.t[xx - o[0], ya - o[1]:ya - o[1] + 1, za - o[2]:zb - o[2]] += 1.5
            for xx in (xs + 1, xs + pw - 1):
                if x0 <= xx < x1:
                    L.t[xx - o[0], ya - o[1] + 2:ya - o[1] + 3, za - o[2]:zb - o[2]] += 1.0
        y = ya + 2 + (h // 3)


def remaches(C, lado, puntos, mat="oroViejo", n=2, tono=1.5):
    for (u, v) in puntos:
        C.alzar(lado, rect(C.hoja(lado), u, v, n, n), 1, mat, tono)


# ───────────── el cuerpo ─────────────
TY = [40, 46, 54, 64, 78, 92, 104, 112, 118, 124]
TA = [8, 14, 24, 31, 37, 42, 42, 34, 25, 18]
TB = [6, 10, 18, 24, 28, 31, 29, 23, 18, 14]
TC = [9, 8, 6, 4, 1, -2, -1, 1, 3, 4]
CY = 94          # altura del corazón
HOMBRO = (38, 104, 10)


def rombo_pecho(x, y):
    return np.abs(x) / 12 + np.abs(y - CY) / 14


def torso():
    O = Obra(-56, 32, -48, 56, 132, 48, 21)
    L = O.L
    x, y, z = O.xyz(4)
    a, b, c = np.interp(y, TY, TA), np.interp(y, TY, TB), np.interp(y, TY, TC)
    p = 2.6
    cuerpo = ((np.abs(x) / a) ** p + (np.abs(z - c) / b) ** p <= 1) & (y > 40) & (y < 124)
    cuerpo = np.broadcast_to(cuerpo, L.m.shape).copy()
    C = O.forma(cuerpo, "pluma", -0.5)
    x1, y1, z1 = O.xyz(1)
    c1 = np.interp(y1, TY, TC)
    cap3 = engorda(cuerpo, 3) & ~cuerpo
    cap2 = engorda(cuerpo, 2) & ~cuerpo
    X = np.abs(x1)
    rc = rombo_pecho(x1, y1)

    # ── pecho: bajo las placas, roca al rojo con fisuras de luz ──
    ybot = 74 + 4 * np.floor(X / 12)
    zona = (z1 < c1 - 4) & (y1 >= ybot - 2) & (y1 < 112) & (X < 43)
    piel = cuerpo & engorda(~cuerpo, 2)
    L.m[piel & zona], L.t[piel & zona] = NUM["magma"], 0
    f = "frente"
    Fz = C.hoja(f)
    cu = C.U(f, 0)
    rect(Fz, cu - 2, C.V(f, 111), 3, 111 - 72)                      # esternón
    for s in (1, -1):
        rect(Fz, cu + (14 if s > 0 else -40), C.V(f, 89), 27, 2)    # entre placa alta y baja
        for k, (du, Y0, n) in enumerate(((9, 106, 16), (22, 102, 12), (30, 84, 9), (16, 80, 8))):
            Fz |= C.grieta(f, cu + s * du, C.V(f, Y0), s * 0.5, 0.9, n, 40 + k + (s > 0) * 7, 0, 1)
    C.grabar(f, Fz, "fuego", 1, sobre=("magma",))

    # ── pozo del corazón: aro de oro en dos escalones y fondo de luz ──
    frente = (z1 < c1 - 6)
    aro1, aro2 = (rc >= 1.0) & (rc < 1.3), (rc >= 1.3) & (rc < 1.55)
    for aro, n in ((aro1, 5), (aro2, 3)):
        q = engorda(cuerpo, n) & frente & aro
        L.m[q], L.t[q] = NUM["oroViejo"], 0
    L.m[(rc < 1.0) & (z1 < -19)] = AIRE
    L.m[(rc < 1.0) & (z1 >= -19) & (z1 < -17)] = NUM["fuego"]
    q = (rc >= 1.0) & (rc < 1.3) & (z1 >= -30) & (z1 < -19) & cuerpo
    L.m[q], L.t[q] = NUM["ceniza"], -2

    # ── gola de oro al pie del cuello, con su pico que baja al corazón ──
    gola = cap2 & (y1 >= 112) & (y1 < 119)
    pico = cap3 & (z1 < c1) & (((X < 14) & (y1 >= 110) & (y1 < 113)) | ((X < 8) & (y1 >= 106) & (y1 < 111)))
    L.m[gola | pico], L.t[gola | pico] = NUM["oroViejo"], 0
    L.t[gola & (y1 >= 115) & (y1 < 116)] = -3
    L.t[gola & (y1 >= 112) & (y1 < 113)] = -1.5

    # ── espalda: dos placas de ceniza con el sello del ave ──
    lomo = cap3 & (z1 > c1 + 4) & (y1 >= 78 + 4 * np.floor(X / 14)) & (y1 < 112) & (X < 37) & (X > 1.5)
    L.m[lomo], L.t[lomo] = NUM["ceniza"], 0
    Ca = O.caras(-56, 40, -48, 56, 124, 34)
    tr = "atras"
    S = Ca.hoja(tr)
    cu2, cv2 = Ca.U(tr, 0), Ca.V(tr, 97)
    rombo(S, cu2, cv2, 8, 3), rect(S, cu2 - 1, cv2 - 1, 3, 3)
    for s in (1, -1):
        for k, (du, h) in enumerate(((13, 9), (18, 14), (23, 19), (28, 13))):
            rect(S, cu2 + s * du - 1, cv2 + 5 - h, 3, h)
    rombo(S, cu2, cv2 + 15, 7, 3, "abajo")
    Ca.grabar(tr, S, "fuego", 1, sobre=("ceniza",))
    for s in (1, -1):
        Ca.junta(tr, [(cu2 + s * 17, Ca.V(tr, 111)), (cu2 + s * 17, Ca.V(tr, 105))], -2.4, 1.0)
        Ca.grieta(tr, cu2 + s * 9, Ca.V(tr, 82), s * 0.3, -1, 12, 3 + s)
        Ca.grieta(tr, cu2 + s * 33, Ca.V(tr, 110), -s * 0.4, 1, 12, 7 + s)

    # ── broche de la cola ──
    B = O.caja(-14, 47, 19, 14, 62, 32, "oroViejo", 0, bisel=2)
    B.grabar("atras", rombo(B.hoja("atras"), 14, 7, 5, 2), "fuego", 1, sobre=("oroViejo",))
    B.tono("atras", marco(B.hoja("atras"), 2, 2, 24, 11, 1), -2)

    # ── plumaje pintado ──
    for lado in ("frente", "der", "izq", "atras"):
        Wl, Hl = C.tam(lado)
        escamas(C, lado, 0, 2, Wl, Hl, 8, 6)

    # ── ceniza encima de los hombros ──
    Cz = O.caras(-56, 40, -48, 56, 124, 48)
    Cz.tapete("arriba", 8, 40, 46, 84, 0.7, 3, "polvo", 1), Cz.tapete("arriba", 66, 44, 104, 88, 0.7, 4, "polvo", 1)
    return O, cuerpo


def placa(cuerpo):
    """Placa del pecho (la derecha; la izquierda es su espejo): roca volcánica que abraza al cuerpo. Se cae en la fase 2."""
    O = Obra(-56, 32, -48, 56, 132, 48, 23)
    x1, y1, z1 = O.xyz(1)
    c1 = np.interp(y1, TY, TC)
    rc = rombo_pecho(x1, y1)
    ybot = 74 + 4 * np.floor(x1 / 12)
    fuera = engorda(cuerpo, 4) & ~cuerpo
    fina = engorda(cuerpo, 3) & ~cuerpo
    P = fuera & (z1 < c1 - 3) & (x1 > 1.5) & (y1 >= ybot) & (y1 < 111) & (rc >= 1.62)
    baja = (y1 < 90) & (x1 > 13)
    P &= ~(baja & ~fina)
    P &= ~((y1 >= 90) & (y1 < 91) & (x1 > 13))
    C = O.forma(P, "ceniza", 0)
    f = "frente"
    Wd, Hd = C.tam(f)
    r = np.random.default_rng(4)
    S = C.hoja(f)
    espiral(S, C.U(f, 35), C.V(f, 108), 13, 3)
    C.grabar(f, S, "fuego", 1, sobre=("ceniza",))
    C.junta(f, [(C.U(f, 18), C.V(f, 110)), (C.U(f, 18), C.V(f, 100)), (C.U(f, 8), C.V(f, 100))], -2.4, 1.0)
    for k in range(6):
        C.grieta(f, int(r.integers(2, Wd - 2)), int(r.integers(0, Hd - 6)), r.uniform(-0.6, 0.6), 1, int(r.integers(8, 18)), k + 11)
    remaches(C, f, [(C.U(f, 6), C.V(f, 108)), (C.U(f, 38), C.V(f, 94)), (C.U(f, 6), C.V(f, 78))])
    C.tapete("arriba", 0, 0, Wd, 14, 0.8, 5, "polvo", 1)
    return O


def corazon():
    """El corazón de fuego: cristal en rombo que flota dentro del pecho."""
    O = Obra(-12, CY - 16, -38, 12, CY + 16, -18, 5)
    x, y, z = O.xyz(2)
    d = np.abs(x) / 9 + np.abs(y - CY) / 12 + np.abs(z + 27) / 7
    O.forma(d <= 1.0, "llama")
    return O


CUELLO = ((114, 127, 20, 17), (124, 137, 17.5, 15), (134, 147, 15.5, 13.5))


def cuello(k):
    y0, y1, r0, r1 = CUELLO[k]
    R = int(r0 + 4)
    O = Obra(-R, y0 - 2, 2 - R, R, y1 + 2, 2 + R, 41 + k)
    ym = (y0 + y1) // 2
    L = O.L
    L.cilindro(1, R, R, y0 - O.o[1], ym + 1 - O.o[1], r0, r0, "pluma", -0.6, 3)
    L.cilindro(1, R, R, ym - O.o[1], y1 - O.o[1], r1, r1, "pluma", 0.3, 3)
    C = O.caras(-R, y0, 2 - R, R, y1, 2 + R)
    for lado in ("frente", "der", "izq", "atras"):
        Wl, Hl = C.tam(lado)
        escamas(C, lado, 0, 1, Wl, Hl, 8, 6)
    if k == 2:  # torques de oro bajo la cabeza
        L.cilindro(1, R, R, y1 - 4 - O.o[1], y1 - 1 - O.o[1], r1 + 1.5, r1 + 1.5, "oroViejo", 0, 3)
    return O


def cabeza():
    """Cabeza de rapaz con casco: de la peineta de la cresta baja una escalera limpia de terrazas de oro hasta la visera, y de ahí sigue
    el lomo del pico, que apunta al frente y sólo dobla la punta. Ceño en V sobre los ojos blancos, guarda de mejilla y penacho de oreja."""
    O = Obra(-34, 126, -52, 34, 192, 36, 51)
    # cráneo de plumas y nuca en escalones
    C = O.caja(-16, 138, -14, 16, 168, 18, "pluma", 0, bisel=3)
    O.caja(-13, 142, 16, 13, 162, 23, "pluma", -0.6, bisel=2)
    O.caja(-9, 147, 21, 9, 158, 28, "pluma", -1.2, bisel=2)
    for lado in ("der", "izq", "atras"):
        Wl, Hl = C.tam(lado)
        escamas(C, lado, 0, 0, Wl, Hl, 7, 5)
    # penacho de oreja: tres plumas encimadas como tejas que apuntan atrás (la de arriba, la más larga) y se encienden hacia la punta
    for (ya, yb, zf, xf, t0) in ((141, 147, 14, 18, 0.0), (146, 152, 21, 19, 0.7), (151, 157, 28, 20, 1.4)):
        O.par(16, ya, 1, xf, yb, zf - 7, "pluma", t0)
        O.par(16, ya + 1, zf - 7, xf - 1, yb, zf - 3, "pluma", t0 + 2.2)
        O.par(16, ya + 3, zf - 3, xf - 1, yb, zf, "pluma", t0 + 4.4)
    # ── casco: terrazas de oro, cada una más alta y más atrás (el contorno de perfil es una sola escalera) ──
    for (hx, ya, yb, za, zb) in ((17, 156, 163, -21, -9), (17, 161, 167, -17, -2), (16, 165, 171, -12, 9), (14, 169, 175, -5, 21), (9, 173, 179, 4, 22)):
        T = O.caja(-hx, ya, za, hx, yb, zb, "oroViejo", 0.0)
        Wt, Ht = T.tam("arriba")
        T.tono("arriba", rect(T.hoja("arriba"), 0, Ht - 1, Wt, 1), 1.2)        # filo claro al frente de cada peldaño
        T.tono("arriba", rect(T.hoja("arriba"), hx - 2, 0, 4, Ht), 1.6)    # quilla: una raya clara que sube de peldaño en peldaño hasta la cresta
        T.tono("frente", rect(T.hoja("frente"), hx - 2, 0, 4, yb - ya), 1.6)
    O.caja(-14, 158, 16, 14, 171, 22, "oroViejo", -0.6)                        # cubrenuca
    O.caja(-12, 160, 21, 12, 168, 24, "oroViejo", -1.2)
    # sien: placa oscura con remache, y la aleta del ceño que sube hacia atrás pegada al casco
    O.par(16, 149, -13, 18, 157, 2, "oroViejo", -1.3)
    # ── cara: antifaz de oro oscuro de sien a sien ──
    O.caja(-17, 143, -17, 17, 157, -14, "oroViejo", -1.3)
    O.par(8, 146, -17, 17, 154, -15, None)                                     # cuencas hundidas
    O.par(8, 146, -15, 17, 154, -14, "ceniza", -3)
    for (a, b, ya) in ((9, 13, 147), (9, 15, 148), (10, 17, 149), (12, 17, 150), (15, 17, 151)):   # ojos blancos rasgados: suben hacia afuera
        O.par(a, ya, -16, b, ya + 1, -15, "blanco")
    O.par(17, 148, -14, 18, 151, -8, "blanco")                                 # y dan la vuelta a la sien: se ven de lado
    # ceño: tres losas por lado, pegadas a la visera, que bajan en V hacia el pico y vuelan sobre el ojo
    for (xa, xb, ya, yb, za, t) in ((2, 8, 150, 157, -25, 1.6), (7, 13, 153, 160, -25, 1.6), (12, 20, 156, 163, -24, 1.6)):
        for b in O.par(xa, ya, za, xb, yb, -13, "oroViejo", t):
            b.tono("frente", rect(b.hoja("frente"), 0, yb - ya - 1, xb - xa, 1), -2.2)
    # guarda de mejilla: baja de la sien y acaba en punta hacia la comisura
    for (ya, yb, za, zb, t) in ((140, 149, -16, -1, 0.4), (137, 141, -14, -5, 0.8), (135, 138, -12, -8, 1.2)):
        O.par(15, ya, za, 19, yb, zb, "oroViejo", t)
    O.par(9, 139, -17, 16, 146, -14, "oroViejo", 0.2)                          # la mejilla también se ve de frente, a los lados del pico
    O.par(18, 142, -13, 19, 147, -4, "oroViejo", -1.6)                         # panel hundido de la guarda
    # diadema con el rombo de fuego
    D = O.caja(-6, 156, -24, 6, 168, -17, "oroViejo", 0.4)
    D.grabar("frente", rombo(D.hoja("frente"), 6, 5, 4, 2), "fuego", 1, sobre=("oroViejo",))
    # ── pico de arriba, oro claro: corto, grueso, en cuña (ancho arriba), apunta al frente y sólo la punta baja en gancho ──
    O.caja(-9, 146, -19, 9, 157, -15, "ceniza", -2)                            # cera oscura: separa el pico del antifaz
    for (hx, ya, yb, za, zb) in ((8, 150, 156, -28, -16), (7, 146, 150, -28, -16), (5, 143, 146, -28, -16),
                                 (7, 150, 155, -35, -28), (6, 146, 150, -35, -28), (4, 143, 146, -35, -28),
                                 (6, 148, 153, -41, -35), (5, 144, 148, -41, -35), (3, 142, 144, -41, -35),
                                 (4, 142, 150, -45, -41), (3, 138, 144, -45, -40), (2, 135, 139, -45, -41)):
        O.caja(-hx, ya, za, hx, yb, zb, "oroViejo", 2.0)
    for (ya, yb, za, zb) in ((155, 158, -31, -16), (154, 156, -38, -31), (151, 154, -43, -38)):
        O.caja(-2, ya, za, 2, yb, zb, "oroViejo", 3.2)                         # lomo del pico: sigue la quilla del casco
    O.par(7, 151, -25, 8, 153, -22, "fuego")                                   # narinas que arden
    O.caja(-4, 142, -35, 4, 143, -15, "fuego")                                 # la comisura brilla por dentro
    return O


def mandibula():
    O = Obra(-12, 126, -44, 12, 146, -4, 55)
    for (hx, ya, yb, za, zb, t) in ((5, 137, 142, -31, -10, 0.2), (4, 137, 141, -36, -31, 0.5), (2, 138, 141, -39, -36, 0.8)):
        O.caja(-hx, ya, za, hx, yb, zb, "oroViejo", t)
    O.caja(-5, 133, -22, 5, 138, -10, "pluma", 0)
    return O


ALA_J = ((38, 104, 10), (66, 104, 10), (98, 104, 10))
ALA_GIRO = ((0, 12, 40), (0, 0, -28), (0, 0, -20))


def ala(k):
    """Los tres tramos del ala derecha, esculpidos en línea recta hacia +X: hueso con filo de roca, casquillo de oro y cobertoras."""
    if k == 0:
        O = Obra(24, 66, -8, 76, 126, 28, 31)
        O.caja(34, 97, 3, 70, 111, 17, "pluma", -1, bisel=2)
        O.caja(46, 109, 2, 70, 114, 18, "ceniza", 0, bisel=1, muerde=5, sem=1)
        H = O.caja(30, 95, -1, 50, 118, 21, "oroViejo", 0, bisel=2)
        O.caja(32, 116, 1, 48, 121, 19, "ceniza", 0, bisel=1, muerde=4, sem=2)
        Es = espiral(H.hoja("frente"), 4, 5, 13, 3)
        H.grabar("frente", Es, "magma", 1, sobre=("oroViejo",))
        H.tono("frente", Es, 4, h=-1)
        H.tono("frente", marco(H.hoja("frente"), 1, 2, 18, 19, 1), -2)
        tejas(O, 38, 70, 99, (12, 11, 10), 0, 8)
        tejas(O, 38, 70, 99, (10, 9), 20, 8, lado=1)
    elif k == 1:
        O = Obra(54, 66, -8, 108, 124, 28, 32)
        O.caja(62, 97, 3, 102, 111, 17, "pluma", -1, bisel=2)
        O.caja(74, 109, 2, 102, 114, 18, "ceniza", 0, bisel=1, muerde=5, sem=2)
        H = O.caja(60, 95, 0, 74, 115, 20, "oroViejo", 0, bisel=2)
        H.tono("frente", rect(H.hoja("frente"), 6, 0, 2, 20), -2.5)
        tejas(O, 64, 102, 99, (12, 11, 10), 0, 8, corre=3)
        tejas(O, 64, 102, 99, (10, 9), 20, 8, lado=1)
    else:
        O = Obra(86, 70, -8, 130, 134, 28, 33)
        O.caja(94, 98, 4, 114, 110, 16, "pluma", -1, bisel=2)
        O.caja(112, 99, 5, 120, 108, 15, "pluma", -0.5, bisel=2)
        O.caja(104, 108, 3, 118, 113, 17, "ceniza", 0, bisel=1, muerde=4, sem=3)
        H = O.caja(92, 95, 1, 105, 114, 19, "oroViejo", 0, bisel=2)
        H.tono("frente", rect(H.hoja("frente"), 6, 0, 2, 19), -2.5)
        for (xa, xb, ya, yb, t) in ((98, 106, 112, 120, 0.5), (102, 109, 118, 125, 1), (106, 111, 123, 129, 1.5)):  # garra del ala
            O.caja(xa, ya, 6, xb, yb, 14, "oroViejo", t, bisel=1)
        tejas(O, 96, 120, 100, (12, 10, 9), 0, 8, corre=2)
        tejas(O, 96, 120, 100, (10, 8), 20, 8, lado=1)
    return O


CADERA = (13, 52, 4)
PIERNA = (26, -16)     # muslo echado al frente y caña hacia atrás (grados, ya acumulados)
MUSLO, CANA = 22, 32
RODILLA = (CADERA[0], CADERA[1] - MUSLO, CADERA[2])
TOBILLO_Y = SUBE + CADERA[1] - MUSLO * math.cos(math.radians(PIERNA[0])) - CANA * math.cos(math.radians(PIERNA[1]))   # a qué altura queda el tobillo, ya en el piso


def pata():
    piezas = {}
    cx, cy, cz = CADERA
    O = Obra(cx - 17, cy - 30, cz - 17, cx + 17, cy + 12, cz + 17, 61)   # muslo: calzón de plumas en cono, corto para que luzca la caña
    L = O.L
    for (ya, yb, r, t) in ((cy - 8, cy + 8, 13, -0.5), (cy - 16, cy - 6, 11, 0.3), (cy - 23, cy - 14, 8, 1.0)):
        L.cilindro(1, 17, 17, ya - O.o[1], yb - O.o[1], r, r, "pluma", t, 3)
    C = O.caras(cx - 17, cy - 23, cz - 17, cx + 17, cy + 8, cz + 17)
    for lado in ("frente", "der", "izq", "atras"):
        Wl, Hl = C.tam(lado)
        escamas(C, lado, 0, 0, Wl, Hl, 7, 5)
    piezas["Muslo"] = (O, CADERA)
    kx, ky, kz = RODILLA
    O = Obra(kx - 12, ky - CANA - 6, kz - 12, kx + 12, ky + 6, kz + 16, 63)     # caña larga: hueso de ceniza, greba de oro, rodillera, tobillera y espolón
    O.caja(kx - 4, ky - CANA - 2, kz - 4, kx + 4, ky + 3, kz + 5, "ceniza", -1, bisel=1)
    G = O.caja(kx - 6, ky - 24, kz - 7, kx + 6, ky - 4, kz + 3, "oroViejo", 0, bisel=1)
    O.caja(kx - 7, ky - 7, kz - 8, kx + 7, ky + 1, kz + 7, "oroViejo", 0.5, bisel=1)
    O.caja(kx - 7, ky - CANA + 1, kz - 7, kx + 7, ky - CANA + 7, kz + 7, "oroViejo", 0.5, bisel=1)
    O.caja(kx - 2, ky - CANA + 5, kz + 6, kx + 2, ky - CANA + 11, kz + 13, "oroViejo", 1, bisel=1)
    G.tono("frente", rect(G.hoja("frente"), 5, 2, 2, 16), -2.5)
    piezas["Pata"] = (O, RODILLA)
    O = Obra(cx - 26, -2, cz - 52, cx + 26, 20, cz + 36, 65)  # garra: tres dedos al frente y uno atrás, uñas de oro
    O.caja(cx - 7, 2, cz - 8, cx + 7, 14, cz + 9, "ceniza", 0, bisel=2, muerde=4, sem=2)
    for (ha, ya, yb, za, zb, mat, t) in ((4, 1, 10, -20, -6, "ceniza", 0), (4, 1, 9, -32, -19, "ceniza", 0.5), (3, 0, 8, -39, -31, "oroViejo", 0), (2, 0, 6, -44, -38, "oroViejo", 1), (1, 0, 4, -47, -43, "oroViejo", 1.5)):
        O.caja(cx - ha, ya, cz + za, cx + ha, yb, cz + zb, mat, t, bisel=1)
    for s in (1, -1):
        for (dx, ya, yb, za, zb, mat, t, an) in ((7, 1, 10, -18, -6, "ceniza", 0, 8), (10, 1, 9, -27, -16, "ceniza", 0.5, 8), (13, 0, 8, -34, -26, "oroViejo", 0, 6), (15, 0, 6, -39, -33, "oroViejo", 1, 4), (16, 0, 4, -42, -38, "oroViejo", 1.5, 2)):
            xa = cx + s * dx - an // 2
            O.caja(xa, ya, cz + za, xa + an, yb, cz + zb, mat, t, bisel=1)
    for (ha, ya, yb, za, zb, mat, t) in ((4, 1, 10, 8, 21, "ceniza", 0), (3, 0, 8, 20, 28, "oroViejo", 0), (2, 0, 6, 27, 33, "oroViejo", 1)):
        O.caja(cx - ha, ya, cz + za, cx + ha, yb, cz + zb, mat, t, bisel=1)
    piezas["Garra"] = (O, (cx, TOBILLO_Y, cz))
    return piezas


COLA_A, COLA_B = 56, 90      # largo de los dos tramos de caña de cada pluma de la cola
RUEDA = -40                  # cuánto ruedan sobre su caña las plumas de afuera (grados)


def pluma_cola():
    return pluma(COLA_A, 11, ((0.5, -0.5), (1.0, 1.0)), 71, punta=(3, 3), sesgo=0.5, tallo=4, muescas=(), pico=2, raquis=1)


def pluma_cola2():
    """Segundo tramo de la cola: más ancho, con barbas abiertas, del carmesí al naranja (lo que sigue es el ojo, ya encendido)."""
    return pluma(COLA_B, 19, ((0.26, 0.5), (0.5, 2.0), (0.76, 3.5), (1.0, 5.0)), 72, punta=(4, 4, 3), sesgo=0.5, tallo=6, muescas=((0.34, 4), (0.56, 4), (0.78, 3)), pico=3, raquis=2)


def ojo_cola():
    """Punta de la cola: un «ojo» en rombo de placas encimadas con su símbolo de luz y tres lenguas al final. Flota tras su caña."""
    largo, ancho = 62, 39
    mg = 1
    L = Lienzo(ancho + 2, largo + 2, 7, (-ancho / 2 - 1, -largo - 1, -4), semilla=73)
    v, u = np.mgrid[0:largo, 0:ancho]
    uc = (ancho - 1) / 2
    cv = 30
    du, dv = np.abs(u - uc), np.abs(v - cv)
    d = (du // 4 * 4) / 19 + (dv // 4 * 4) / 24
    ojo = d <= 1.0
    cana = (du < 3.5) & (v < 10)
    lenguas = (v >= cv + 12) & (((du < 2.5) & (v < largo)) | ((np.abs(du - 9) < 2.5) & (v < cv + 24)) | ((np.abs(du - 9) < 1.5) & (v < cv + 28)))
    F = cana | ojo | lenguas
    tono = np.where(d <= 0.42, -0.5, np.where(d <= 0.68, 2.0, np.where(d <= 0.86, 5.0, 7.0)))
    tono = np.where(ojo, tono, np.where(lenguas, 7.0, 0.0))
    nivel = np.where(ojo, np.where(d <= 0.42, 3, np.where(d <= 0.68, 2, np.where(d <= 0.86, 1, 0))), 0)
    vv, uu = np.nonzero(F)
    x, y = mg + ancho - 1 - uu, mg + largo - 1 - vv
    zb = 4
    for z in (zb, zb + 1):
        L.m[x, y, z], L.t[x, y, z] = NUM["pluma"], tono[vv, uu]
    for h in (1, 2, 3):
        s = nivel[vv, uu] >= h
        L.m[x[s], y[s], zb - h], L.t[x[s], y[s], zb - h] = NUM["pluma"], tono[vv, uu][s]
    C = Caras(L, (mg, mg, 1, mg + ancho, mg + largo, zb + 2))
    S = hoja(ancho, largo)
    rombo(S, int(uc), cv, 8, 3), rect(S, int(uc) - 1, cv - 1, 3, 3)
    C.grabar("frente", S, "fuego", 1, sobre=("pluma",))
    return L


# ───────────── la segunda vida: huevo, plumas de luz, halo y corona ─────────────
def abanico_luz(plumas, sem=91, paso=2, punta=(6, 6, 5), bandas=((0.34, 0.0), (0.58, 2.0), (0.8, 4.0)), tallo=8, muescas=((0.5, 3), (0.72, 2)), sesgo=1.0, rombos=(), aro=None, blanco=0.12):
    """Plumas de luz dibujadas en un solo lienzo, para que todo el abanico sea una pieza. plumas: (x, y, z, ángulo, largo, ancho) en medidas
    del modelo; ángulo 0 = cuelga, 90 = hacia +X, 180 = hacia arriba. Cuerpo de `plumaLuz` (añil → celeste), vena de luz azul y punta de luz blanca.
    paso: tamaño del escalón con que se dibuja lo que va inclinado."""
    lo, hi = np.array([1e9] * 3), np.array([-1e9] * 3)
    for (px, py, pz, ang, largo, ancho) in plumas:
        a = math.radians(ang)
        for v in (0, largo):
            for u in (-ancho / 2, ancho / 2):
                q = np.array((px + v * math.sin(a) + u * math.cos(a), py - v * math.cos(a) + u * math.sin(a), pz))
                lo, hi = np.minimum(lo, q), np.maximum(hi, q)
    for (x, y, z, r) in rombos:
        lo, hi = np.minimum(lo, (x - r, y - r, z)), np.maximum(hi, (x + r, y + r, z))
    lo = np.floor(lo / paso) * paso - (4, 4, 4)
    hi = np.ceil(hi / paso) * paso + (4, 4, 5)
    O = Obra(*lo.astype(int), *hi.astype(int), sem)
    L, o = O.L, O.o
    nx, ny = L.m.shape[:2]
    X, Y = np.meshgrid(np.arange(nx), np.arange(ny), indexing="ij")
    xs, ys = (X // paso) * paso + paso / 2 + o[0], (Y // paso) * paso + paso / 2 + o[1]
    for (px, py, pz, ang, largo, ancho) in plumas:
        F = silueta(largo, ancho, tallo, punta, sesgo, muescas)
        a = math.radians(ang)
        v = (xs - px) * math.sin(a) - (ys - py) * math.cos(a)
        lat = (xs - px) * math.cos(a) + (ys - py) * math.sin(a)
        vi, ui = np.floor(v).astype(int), np.floor(ancho / 2 - lat).astype(int)
        ok = (vi >= 0) & (vi < largo) & (ui >= 0) & (ui < ancho)
        si = np.zeros(ok.shape, bool)
        si[ok] = F[vi[ok], ui[ok]]
        vv = v + (np.abs(lat) // max(2, round(ancho / 6)) - 2) * 3          # las bandas acaban en pico, como en las plumas rojas
        tono = np.full(ok.shape, bandas[-1][1] + 2.0)
        for fin, t in reversed(bandas):
            tono[vv < fin * largo] = t
        blanca = si & (vv >= bandas[-1][0] * largo + blanco * largo)
        vena = si & (np.abs(lat) < 1.3) & (v > 3) & ~blanca
        raiz = si & (vv < bandas[0][0] * largo)
        iz = int(round(pz)) - o[2]
        for z, donde in ((iz - 1, raiz), (iz, si), (iz + 1, si)):
            m, t = L.m[:, :, z], L.t[:, :, z]
            m[donde], t[donde] = NUM["plumaLuz"], tono[donde]
            m[donde & blanca] = NUM["albo"]
            t[donde & vena & ~blanca] = 9
    if aro:      # aro en escalones que une las raíces: dos placas encimadas, la de adelante más angosta y clara
        ax, ay, az, r0, r1 = aro
        q = 4
        d = np.hypot((X // q) * q + q / 2 + o[0] - ax, (Y // q) * q + q / 2 + o[1] - ay)
        iz = int(round(az)) - o[2]
        for zz, a, b, t in ((iz, r0, r1, 1.0), (iz + 1, r0, r1, 1.0), (iz - 1, r0 + 2, r1 - 2, 5.0), (iz - 2, r0 + 2, r1 - 2, 5.0)):
            m, tt = L.m[:, :, zz], L.t[:, :, zz]
            si = (d >= a) & (d < b)
            m[si], tt[si] = NUM["plumaLuz"], t
    for (x, y, z, r) in rombos:
        d = (np.abs(xs - x) + np.abs(ys - y)) <= r
        iz = int(round(z)) - o[2]
        for zz in (iz - 3, iz - 2, iz - 1, iz, iz + 1):
            L.m[:, :, zz][d] = NUM["albo"]
    return O


LUZ_ALA = tuple((99 + 3 * k, 100, 8 + k, 58 + 13.5 * k, (86, 92, 98, 102, 104, 102, 96)[k], 17) for k in range(7))


def ala_luz():
    """Las plumas nuevas de la mano del ala (fase 2): siete cuchillas de luz más largas que las rojas que reemplazan. Medidas del tercer tramo del ala."""
    return abanico_luz(LUZ_ALA, 91, paso=3)


HALO = (0, 150, 42)     # centro del halo, en medidas del torso: detrás de la cabeza
HALO_R = 40


def halo():
    """Rueda de plumas de luz que flota detrás de la cabeza: un aro en escalones, doce plumas (largas y cortas alternadas)
    y una brasa blanca en rombo entre pluma y pluma. Gira despacio sobre su centro."""
    cx, cy, cz = HALO
    ps, rs = [], []
    for k in range(12):
        a = math.radians(30 * k)
        ps.append((cx + (HALO_R + 2) * math.sin(a), cy - (HALO_R + 2) * math.cos(a), cz, 30 * k, 56 if k % 2 == 0 else 38, 15 if k % 2 == 0 else 13))
        b = math.radians(30 * k + 15)
        rs.append((cx + (HALO_R + 1) * math.sin(b), cy - (HALO_R + 1) * math.cos(b), cz, 4))
    return abanico_luz(ps, 93, punta=(5, 4, 3), tallo=5, muescas=(), sesgo=0.5, rombos=rs, aro=(cx, cy, cz, HALO_R - 6, HALO_R + 4), bandas=((0.3, 0.0), (0.5, 2.5), (0.7, 5.0)), blanco=0.2)


def corona():
    """Corona de fuego blanco-azul (fase 2, en lugar de la cresta): aro cuadrado que flota sobre el casco, siete lenguas de añil a celeste
    con la punta de luz blanca y la llama mayor al centro, echada atrás. El cuerpo es `plumaLuz` (no se quema en la foto); sólo las puntas son luz."""
    O = Obra(-30, 176, -30, 30, 250, 46, 97)
    y0 = 184

    def lengua(x, z, alto, g, atras=0.0, fuera=(0, 0)):
        """Llama de bloques: cada tramo más angosto, más corto y más claro; la punta es luz. `atras` la echa hacia la nuca y `fuera` la abre."""
        anchos = list(range(g, 1, -2))
        n = len(anchos)
        pesos = np.array([n - 0.6 * i for i in range(n)])
        cortes = np.concatenate([[0], np.cumsum(pesos) / pesos.sum()])
        for i, w in enumerate(anchos):
            ya, yb = y0 + int(alto * cortes[i]), y0 + int(alto * cortes[i + 1]) + (0 if i == n - 1 else 1)
            luz = i >= n - max(1, n // 3)
            xx, zz = x + i * fuera[0], z + i * fuera[1] + int(round(atras * alto * cortes[i]))
            O.caja(xx - w // 2, ya, zz - w // 2, xx - w // 2 + w, yb, zz - w // 2 + w, "albo" if luz else "plumaLuz", 1.5 + 6 * i / max(1, n - 2))

    for (xa, za, xb, zb) in ((-19, -15, 19, -11), (-19, 21, 19, 25), (-19, -15, -15, 25), (15, -15, 19, 25)):
        R = O.caja(xa, y0 - 1, za, xb, y0 + 4, zb, "plumaLuz", 0.5)
        for lado in ("frente", "atras", "der", "izq"):
            Wl, Hl = R.tam(lado)
            R.tono(lado, rect(R.hoja(lado), 0, 0, Wl, 1), 5.5)
    for (x, z, alto, g, fx, fz) in ((-17, -13, 26, 8, -1, -1), (17, -13, 26, 8, 1, -1), (-17, 23, 32, 8, -1, 1), (17, 23, 32, 8, 1, 1), (0, -13, 36, 8, 0, -1), (-17, 5, 22, 6, -1, 0), (17, 5, 22, 6, 1, 0)):
        lengua(x, z, alto, g, 0.0, (fx, fz))
    y0 = 178
    lengua(0, 8, 62, 12, 0.22)                                                 # la llama mayor sale de la peineta del casco
    return O


HUEVO_CORTE = 44        # altura media por donde se parte el huevo
SELLO = ("......#......",
         ".....###.....",
         "....##.##....",
         "...##...##...",
         "..##..#..##..",
         ".##..###..##.",
         "##..#####..##",
         ".##..###..##.",
         "..##..#..##..",
         "...##...##...",
         "....##.##....",
         ".....###.....",
         "......#......")


def cubo(S, n=1):
    """Crece una forma n cubitos en escuadra (las esquinas siguen cuadradas: los escalones no se achaflanan)."""
    for _ in range(n):
        for eje in range(3):
            S = S | correr(S, eje, 1) | correr(S, eje, -1)
    return S


def huevo():
    """El huevo de ceniza (entre las dos vidas): cáscara de placas grandes de roca con las juntas a la vista, cinto de oro roto, un nido de
    cañones quemados y, al frente, la losa con el sello del ave. Abajo las juntas todavía arden en naranja (el fuego viejo); arriba ya
    asoma el fuego nuevo, azul. Son dos piezas: se parte en zigzag y adentro guarda un hueco de magma para el núcleo."""
    R, yc, hb, ht = 35, 33, 33, 57
    O = Obra(-46, -4, -46, 46, 96, 46, 95)
    L, o = O.L, O.o
    x4, y4, z4 = O.xyz(4)
    rad = (np.abs(x4) ** 2.6 + np.abs(z4) ** 2.6) ** (1 / 2.6) / R
    egg = (rad ** 2 + ((y4 - yc) / np.where(y4 < yc, hb, ht)) ** 2 <= 1) & (y4 > 0)
    egg = np.broadcast_to(egg, L.m.shape).copy()
    O.forma(egg, "magma", -0.5)
    x1, y1, z1 = O.xyz(1)
    x2, y2, z2 = [np.broadcast_to(q, L.m.shape) for q in O.xyz(2)]
    capa = cubo(egg, 2) & ~egg
    # placas: cada cubito de la cáscara es de la semilla que le queda más cerca (midiendo en escuadra: las juntas salen rectas y en diagonal)
    r = np.random.default_rng(12)
    n = 17
    ys = 4 + 82 * (np.arange(n) + 0.5) / n
    th = np.arange(n) * 2.399963 + r.uniform(-0.25, 0.25, n)
    rr = R * np.sqrt(np.clip(1 - ((ys - yc) / np.where(ys < yc, hb, ht)) ** 2, 0, 1))
    S = np.stack([rr * np.cos(th), ys, rr * np.sin(th)], 1)
    S = np.concatenate([S, [[0, 59, -30]]])                            # la losa del sello, al frente
    peso = np.zeros(n + 1)
    peso[n] = 22                                                       # ...que es la más grande
    claro = np.append(r.choice([-0.6, 0.0, 0.0, 0.7, 1.3], n), 0.4)
    faltan = (3, 9, 14)                                                # placas que ya se cayeron: se ve la roca al rojo

    def cerca(donde):
        i = np.nonzero(donde)
        P = np.stack([x2[i], y2[i], z2[i]], 1)
        d = np.abs(P[:, None, :] - S[None, :, :]).sum(2) - peso[None, :]
        k = np.argsort(d, 1)[:, :2]
        d1, d2 = np.take_along_axis(d, k[:, :1], 1)[:, 0], np.take_along_axis(d, k[:, 1:], 1)[:, 0]
        return i, k[:, 0], d2 - d1

    i, cual, hueco = cerca(capa)
    pone = (hueco >= 4) & ~np.isin(cual, faltan)
    j = tuple(a[pone] for a in i)
    L.m[j], L.t[j] = NUM["ceniza"], claro[cual[pone]]
    # corte en zigzag y hueco del núcleo
    ang = np.arctan2(z1, x1)
    w = (ang / (2 * np.pi) * 6) % 1
    corte = HUEVO_CORTE - 4 + 4 * np.floor(np.abs(2 * w - 1) * 3.999)
    arriba = np.broadcast_to(y1 >= corte, L.m.shape)
    L.p[arriba] = 2
    cinta = np.broadcast_to((y1 >= corte - 1) & (y1 < corte + 2), L.m.shape)
    L.m[capa & cinta] = AIRE
    # luz: las juntas de abajo arden en naranja; arriba, las que rodean el sello y las placas caídas ya son azules
    piel = egg & cubo(~egg, 1)
    i, cual, hueco = cerca(piel)
    yy, zz = y2[i], z2[i]
    sup = arriba[i]
    lum = (hueco < 2.2) & ((~sup & ((yy < 30) | np.isin(cual, faltan))) | (sup & (np.isin(cual, faltan) | ((cual == n) & (zz < -8)))))
    for parte, mat in ((~sup, "fuego"), (sup, "azul")):
        j = tuple(a[lum & parte] for a in i)
        L.m[j] = NUM[mat]
    borde = piel & np.broadcast_to((y1 >= corte - 1) & (y1 < corte), L.m.shape)
    L.m[borde] = NUM["fuego"]
    ax, az = np.abs(x1), np.abs(z1)
    hoyo = np.broadcast_to(((ax < 18) & (az < 18) & (y1 >= 32) & (y1 < 60)) | ((ax < 13) & (az < 13) & (y1 >= 28) & (y1 < 64)), L.m.shape)
    pared = cubo(hoyo, 2) & ~hoyo & egg
    L.m[pared], L.t[pared] = NUM["magma"], 3
    L.m[hoyo] = AIRE
    # cinto de oro roto, arriba
    cap3 = cubo(egg, 3) & ~egg
    oro = cap3 & np.broadcast_to((y1 >= 72) & (y1 < 78) & (np.cos(3 * ang + 0.9) > -0.35), L.m.shape)
    L.m[oro], L.t[oro] = NUM["oroViejo"], 0
    L.t[oro & np.broadcast_to((y1 >= 74) & (y1 < 76), L.m.shape)] = -2.5
    # el sello del ave, en su losa
    C = O.caras(-46, 0, -46, 46, 96, 46)
    f = "frente"
    Sg = C.hoja(f)
    dib = np.kron(np.array([[c == "#" for c in fila] for fila in SELLO]), np.ones((2, 2), bool))
    cu, cv = C.U(f, 0), C.V(f, 58)
    pegar(Sg, dib, cu - 13, cv - 13)
    C.grabar(f, Sg, "azul", 1, sobre=("ceniza",))
    # ceniza posada en la coronilla
    C.tapete("arriba", 30, 30, 62, 62, 0.7, 6, "polvo", 1)
    # nido: cañones de pluma quemados alrededor del pie
    for k in range(14):
        a = k * 2 * math.pi / 14 + r.uniform(-0.1, 0.1)
        d, h = r.uniform(26, 34), int(r.integers(6, 16))
        x, z = int(d * math.cos(a)), int(d * math.sin(a))
        t = float(r.uniform(-1.5, 1.0))
        O.caja(x - 2, 0, z - 2, x + 3, h, z + 3, "pluma", t)
        O.caja(x - 1, h, z - 1, x + 2, h + 3, z + 2, "pluma", t + (5 if k % 3 == 0 else 1.5))
    return O


def nucleo():
    """Lo que late dentro del huevo: un cristal de luz blanca."""
    O = Obra(-16, 26, -16, 16, 66, 16, 96)
    x, y, z = O.xyz(2)
    O.forma(np.abs(x) / 11 + np.abs(y - 46) / 15 + np.abs(z) / 11 <= 1, "albo")
    return O


def hacer(carpeta):
    M = Modelo("JefeFenix", E)
    A = Arbol(M, SUBE)
    T, cuerpo = torso()
    A.pon("Torso", "", T.L, (0, 84, 0))
    P = placa(cuerpo)
    A.pon("PlacaD", "Torso", P.L, (20, CY, -30), fase=1)
    A.pon("PlacaI", "Torso", P.L, (20, CY, -30), espejo=True, fase=1)
    A.pon("Corazon", "Torso", corazon().L, (0, CY, -27))
    # cuello en S y cabeza
    A.pon("Cuello1", "Torso", cuello(0).L, (0, 116, 2), (12, 0, 0))
    A.pon("Cuello2", "Cuello1", cuello(1).L, (0, 126, 2), (-8, 0, 0))
    A.pon("Cuello3", "Cuello2", cuello(2).L, (0, 136, 2), (-14, 0, 0))
    A.pon("Cabeza", "Cuello3", cabeza().L, (0, 146, 2), (10, 0, 0))
    A.pon("Mandibula", "Cabeza", mandibula().L, (0, 141, -11), (0, 0, 0))
    # cresta: abanico de cinco plumas altas, la del centro manda
    PC = pluma(50, 13, ((0.38, 0.0), (0.62, 2.0), (0.83, 5.0), (1.0, 7.0)), 81, punta=(5, 4, 3), sesgo=0.5, muescas=())
    PD = pluma(36, 11, ((0.4, 0.0), (0.66, 2.0), (0.85, 5.0), (1.0, 7.0)), 82, punta=(4, 3, 3), sesgo=0.5, muescas=())
    for k, (dx, g, a, P, o) in enumerate(((0, 0, 20, PC, 0), (7, -24, 28, PC, 1), (-7, 24, 28, PC, 1), (12, -50, 38, PD, 2), (-12, 50, 38, PD, 2))):
        A.pon(f"Cresta{k + 1}", "Cabeza", P, (0, 0, 0), (a, 0, 180 + g), brazo=(dx, 30 - abs(dx) * 0.45, 9 + o * 2.5), fase=1)
    # alas
    P1 = pluma(82, 17, BANDAS_ALA, 3)
    P2 = pluma(70, 17, BANDAS_ALA, 4, punta=(5, 4, 4))
    P3 = pluma(56, 16, ((0.45, 0.0), (0.7, 2.0), (0.87, 5.0), (1.0, 7.0)), 5, punta=(4, 4, 4))
    alas = [ala(0), ala(1), ala(2)]
    AL = ala_luz()
    acum = np.cumsum([g[2] for g in ALA_GIRO])
    plumas = (
        (0, P3, ((46, 2), (54, 9), (62, 16))),
        (1, P2, ((72, 24), (80, 32), (88, 40), (95, 48))),
        (2, P1, ((101, 58), (105, 74), (109, 90), (113, 106), (116, 122))),
    )
    for q, s in (("D", False), ("I", True)):
        for k in range(3):
            A.pon(f"Ala{k + 1}{q}", f"Ala{k}{q}" if k else "Torso", alas[k].L, ALA_J[k], ALA_GIRO[k], espejo=s)
        n = 0
        for k, P, lista in plumas:
            for i, (px, th) in enumerate(lista):
                n += 1
                A.pon(f"Pluma{n}{q}", f"Ala{k + 1}{q}", P, (0, 0, 0), (0, 0, th - acum[k]), brazo=(px - ALA_J[k][0], 100 - ALA_J[k][1], 6 + n * 0.8 - ALA_J[k][2]), espejo=s, **({"fase": 1} if k == 2 else {}))
        A.pon(f"AlaLuz{q}", f"Ala3{q}", AL.L, ALA_J[2], espejo=s, fase=2)
        # patas
        pz = pata()
        A.pon(f"Muslo{q}", "Torso", pz["Muslo"][0].L, pz["Muslo"][1], (PIERNA[0], 0, 0), espejo=s)
        A.pon(f"Pata{q}", f"Muslo{q}", pz["Pata"][0].L, pz["Pata"][1], (PIERNA[1] - PIERNA[0], 0, 0), espejo=s)
        A.pon(f"Garra{q}", f"Pata{q}", pz["Garra"][0].L, pz["Garra"][1], (-PIERNA[1], -8, 0), brazo=(0, -CANA, 0), espejo=s)
    # cola: cinco plumas larguísimas en abanico; cada una baja hacia atrás, corre casi a ras del piso y alza su ojo al final
    CA, CB, CO = pluma_cola(), pluma_cola2(), ojo_cola()
    for k, (phi, baja, corre, sube, rueda) in enumerate(((-50, 126, 100, 46, RUEDA), (-25, 120, 96, 50, RUEDA / 2), (0, 114, 91, 54, 0), (25, 120, 96, 50, -RUEDA / 2), (50, 126, 100, 46, -RUEDA))):
        A.pon(f"Cola{k + 1}", "Torso", CA, (0, 0, 0), (baja, phi, 180), brazo=((k - 2) * 5, 54 - 84, 28))
        A.pon(f"ColaMedia{k + 1}", f"Cola{k + 1}", CB, (0, 0, 0), angulos(matriz((baja - corre, 0, 0)) @ matriz((0, rueda, 0))), brazo=(0, -(COLA_A - 3), 0))
        A.pon(f"ColaOjo{k + 1}", f"ColaMedia{k + 1}", CO, (0, 0, 0), (sube, 0, 0), brazo=(0, -(COLA_B - 3), 0))
    # segunda vida: corona en lugar de la cresta, halo tras la espalda y, entre las dos, el huevo (fase 3: sólo se ve mientras renace)
    A.pon("Corona", "Cabeza", corona().L, (0, 146, 2), fase=2)
    A.pon("Halo", "Torso", halo().L, HALO, fase=2)
    HV = huevo()
    M.pieza("HuevoAbajo", "", (0, 0, 0), HV.L, 1, fase=3)
    M.pieza("HuevoArriba", "HuevoAbajo", (0, HUEVO_CORTE, 0), HV.L, 2, fase=3)
    M.pieza("HuevoNucleo", "HuevoAbajo", (0, 46, 0), nucleo().L, fase=3)
    return M.exportar(carpeta)


def prueba(carpeta):
    M = Modelo("JefeFenixPrueba", E)
    A = Arbol(M)
    P = pluma(76, 16, BANDAS_ALA, 3)
    Q = pluma(62, 15, ((0.40, 0.0), (0.66, 2.0), (0.85, 5.0), (1.0, 7.5)), 4, punta=(4, 4, 4))
    B = Lienzo(20, 20, 20, (-10, -10, -10), 2)
    B.caja(2, 2, 2, 18, 18, 18, "ceniza")
    A.pon("Base", "", B, (0, 0, 0))
    for k in range(5):
        A.pon(f"Pluma{k}", "Base", P, (0, 0, 0), (0, 0, 62 + 15 * k), brazo=(22 + 4 * k, 0, k * 1.0))
    for k in range(4):
        A.pon(f"PlumaS{k}", "Base", Q, (0, 0, 0), (0, 0, 18 + 10 * k), brazo=(-14 + 9 * k, 0, 6 - k * 1.0))
    A.pon("Sola", "Base", P, (0, 0, 0), (0, 0, 0), brazo=(-60, 30, 0))
    A.pon("Sola2", "Base", Q, (0, 0, 0), (0, 0, 0), brazo=(-84, 30, 0))
    return M.exportar(carpeta)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else ""
    f = prueba("sal") if que == "pluma" else hacer("sal")
    if que:
        g = {}
        for p in f["piezas"]:
            k = p["nombre"].split("_")[0].rstrip("0123456789DI") if que != "todo" else p["nombre"]
            g[k] = g.get(k, 0) + p["triangulos"]
        print("  ".join(f"{k} {v}" for k, v in g.items()))
