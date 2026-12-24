"""El Dios Olvidado (JefeDios): deidad de mármol, obsidiana y oro que flota sentada, con un disco solar de tres anillos detrás,
cabeza-máscara de tres caras con corona escalonada, estrella en el vacío del pecho, manto en escalinata, seis manos y seis reliquias.
30 studs de alto (240 cubitos). Fase 2 (eclipse): piezas `Noche*` (el mármol vuelto noche con grietas violeta y estrellas),
`Sombra*` (las seis manos duplicadas en sombra) y `Brillo*` (las reliquias encendidas); la máscara serena se cae.
Uso: dios.py [carpeta]"""
import sys
import numpy as np
from taller import *

E = 8
YD = 152          # altura del centro del disco solar
RD = 74           # radio del aro
ZC = -8           # centro de la cabeza (z)
YN = 116          # altura de la estrella del pecho (antes de bajar el cuerpo)
BAJA = -14        # el cuerpo se esculpe 14 cubitos más arriba y se baja al armar: así el disco asoma por encima de la corona

# ───────────── materiales ─────────────
material("marmol", Material(["#27232F", "#3E3842", "#575056", "#70686A", "#89807C", "#A0978C", "#B3AB9D", "#C5BEAE", "#D5CFBF", "#E4DFD1"], 5, 0.0, 0.9, 0.6, 1.0))
material("obsidiana", Material(["#05050A", "#0B0C16", "#141626", "#1F2238", "#2D3150", "#42476D", "#5F6690", "#8A92BC", "#C3CBEA"], 2, 0.06, 0.55, 0.5, 1.25))
material("oroSol", Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.16, 0.55, 0.5, 1.1))
material("noche", Material(["#090516", "#140A2B", "#221047", "#361A69", "#54289A", "#8048D2", "#BE93FF"], 2))
material("marmolNoche", Material(["#05041A", "#0A0829", "#110E3C", "#191552", "#231E69", "#302A82", "#433D9E", "#5F59BA", "#8680D6", "#B5B0EE"], 3, 0.05, 0.5, 0.6, 1.15))
material("oroNoche", Material(["#170C14", "#2C1A12", "#472D12", "#654416", "#845E1D", "#A07A2A", "#B8963F", "#CDB25E", "#E0CE8A"], 3, 0.25, 0.42, 0.5, 1.1))
material("luzDios", Material(luz="#FFF2B8", derrame=2, fuerza=0.38))
material("celeste", Material(luz="#7FE8FF", derrame=2, fuerza=0.42))
material("violeta", Material(luz="#B26BFF", derrame=2, fuerza=0.42))
material("estrella", Material(luz="#F1ECFF", derrame=1, fuerza=0.3))
material("sombra", Material(luz="#22114C", derrame=0, fuerza=0.0))
# los materiales de los otros jefes, para sus reliquias
material("lapis", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#1B3FA0", "#2853BE", "#3F6FD8", "#6C97EC", "#A6C4F8"], 4, 0.12, 0.5, 0.7, 1.0))
material("marfil", Material(["#2B2646", "#463F63", "#685F7C", "#8D8494", "#B0A6A8", "#CEC4B8", "#E2D9C8", "#EFE8D8", "#F9F4E6"], 5, 0.3, 0.42, 0.3, 1.15))
material("cuero", Material(["#04061A", "#080D2C", "#0F1742", "#18235A", "#243274", "#344690", "#4C60AE", "#6C80C8"], 2, 0.0, 0.8, 0.5, 0.9))
material("bronce", Material(["#1D0C12", "#351712", "#502612", "#6E3A16", "#8D531F", "#AB6F2B", "#C68C3C", "#DEAD57", "#F1CF82"], 4, 0.3, 0.5, 0.55, 1.1))
material("cardenillo", Material(["#07201F", "#0C3431", "#134A45", "#1C6358", "#2A7D6C", "#3F9A82", "#5FB699", "#8CD1B3", "#BFE9CF"], 4, 0.05, 0.9, 0.9, 0.8))
material("pluma", Material(["#16040A", "#2C0710", "#4A0B16", "#6E101B", "#93161D", "#B8211F", "#D63A1F", "#EC5A1E", "#F98322", "#FFAA2C", "#FFC83E", "#FFE27A"], 3, 0.0, 0.8, 0.3, 0.7))
material("jade", Material(["#07392B", "#0E5540", "#167A58", "#229E73", "#37BF8E", "#5CD9A8", "#8FECC5", "#C2F8E0", "#EAFFF4"], 3, 0.1, 0.28, 0.35, 1.5))
material("verde", Material(luz="#4DFF5A", derrame=2, fuerza=0.4))
material("rosa", Material(luz="#FF8FA3", derrame=2, fuerza=0.42))
material("ambar", Material(luz="#FFB629", derrame=2, fuerza=0.42))
material("fuego", Material(luz="#FF6A14", derrame=2, fuerza=0.45))
material("jadeLuz", Material(luz="#6BFFB8", derrame=2, fuerza=0.42))
material("losaNoche", Material(["#070912", "#0D111E", "#151A2C", "#1E243A", "#29314B", "#37405F", "#495375", "#606B90"], 3, 0.05, 0.75, 0.8, 1.0))
SOLIDOS = ("marmol", "obsidiana", "oroSol", "piedra", "oro", "noche", "marmolNoche", "oroNoche", "lapis", "marfil", "cuero", "bronce", "cardenillo", "pluma", "jade")
LUCES = [NUM[n] for n in NOMBRES[1:] if MATERIALES[n].luz]


# ───────────── ayudas ─────────────
class Piel(Caras):
    """Caras que además saben medir en cubitos del modelo."""
    def __init__(self, L, caja, o):
        super().__init__(L, caja)
        self.mo = tuple(int(c + o[e % 3]) for e, c in enumerate(caja))


class Obra:
    """Lienzo al que se le habla con medidas del modelo (cubitos: x derecha, y arriba, z atrás); él resta su origen."""
    def __init__(self, x0, y0, z0, x1, y1, z1, semilla=1, mg=4):
        self.o = np.array((x0 - mg, y0 - mg, z0 - mg))
        self.L = Lienzo(x1 - x0 + 2 * mg, y1 - y0 + 2 * mg, z1 - z0 + 2 * mg, tuple(self.o), semilla)
        self.L.dentro = NUM["noche"]

    def b(self, x0, y0, z0, x1, y1, z1):
        o = self.o
        x0, x1, y0, y1, z0, z1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1), min(z0, z1), max(z0, z1)
        return (int(x0 - o[0]), int(y0 - o[1]), int(z0 - o[2]), int(x1 - o[0]), int(y1 - o[1]), int(z1 - o[2]))

    def caja(self, x0, y0, z0, x1, y1, z1, mat="marmol", tono=0, bisel=0, ejes="xyz"):
        c = self.b(x0, y0, z0, x1, y1, z1)
        self.L.caja(*c, mat, tono)
        if bisel:
            self.L.bisel(c, bisel, ejes)
        return Piel(self.L, c, self.o)

    def caras(self, x0, y0, z0, x1, y1, z1):
        return Piel(self.L, self.b(x0, y0, z0, x1, y1, z1), self.o)

    def xyz(self, paso=1):
        x, y, z = self.L.rejilla(paso)
        return x + self.o[0], y + self.o[1], z + self.o[2]

    def nada(self, x0, y0, z0, x1, y1, z1):
        """Aire que nunca se ve (queda entre dos piezas pegadas): sus caras se pintan con el dibujo repetido de las juntas y casi no gastan textura."""
        c = self.b(x0, y0, z0, x1, y1, z1)
        z = np.s_[max(0, c[0]):c[3], max(0, c[1]):c[4], max(0, c[2]):c[5]]
        self.L.nada[z] = self.L.m[z] == AIRE


def pinta(C, lado, M, mat, tono=0, desde=10):
    """Incrustación al ras: cambia el material de la piel (no gasta triángulos)."""
    i = C.en(lado, C.piel(lado, M, desde))
    C.L.m[i], C.L.t[i] = NUM[mat], tono


def alza(C, lado, M, alto=1, mat="marmol", tono=0):
    """Relieve que sigue la piel."""
    al = C.piel(lado, M, 10)
    for k in range(1, alto + 1):
        i = C.en(lado, al, k)
        C.L.m[i], C.L.t[i] = NUM[mat], tono


def hunde(C, lado, M, prof=1):
    al = C.piel(lado, M, 10)
    for k in range(prof):
        C.L.m[C.en(lado, al, -k)] = AIRE


def luz(C, lado, M, mat="celeste", prof=1):
    C.grabar(lado, M, mat, prof, sobre=SOLIDOS)


def sim(M):
    """Lo dibujado de un lado se repite en el otro."""
    return M | M[:, ::-1]


def mapa(W, H):
    """Mapa de alturas para tallar una cara: R(u, v, ancho, alto, cuánto sale) sube (o hunde, con negativo) un rectángulo y, si no se dice otra cosa, su espejo."""
    A = np.zeros((H, W), int)

    def R(u, v, w, h, sale, espejo=True):
        m = rect(hoja(W, H), u, v, w, h)
        if espejo:
            m = m | m[:, ::-1]
        A[m] = np.maximum(A[m], sale) if sale > 0 else sale
        return m
    return A, R


def relieve(K, lado, A, mat="marmol"):
    """Talla el mapa de alturas A sobre una cara plana."""
    for h in range(1, int(A.max()) + 1):
        K.alzar(lado, A >= h, h, mat, 0, desde=h)
    for d in range(1, int(-A.min()) + 1):
        i, _ = K.donde(lado, A <= -d, -(d - 1))
        K.L.m[i] = AIRE


def tinta(K, lado, M, mat, h0=1, h1=8):
    """Cambia el material de todo un relieve (no sólo su piel)."""
    for h in range(h0, h1 + 1):
        i, _ = K.donde(lado, M, h)
        s = K.L.m[i] > 0
        K.L.m[tuple(a[s] for a in i)] = NUM[mat]


def piramides(M, u, v, ancho, paso=8, alto=3, arriba=True):
    """Friso de pirámides de escalones: el dibujo de la casa."""
    for k in range(0, ancho - paso + 1, paso):
        for j in range(alto):
            w = max(2, paso - 2 - 2 * j)
            fila = v + (alto - 1 - j if arriba else j)
            rect(M, u + k + (paso - w) // 2, fila, w, 1)
    return M


def hiladas(C, lado, paso=14, ancho=(18, 34), sem=1, hondo=-1.6, claro=0.8):
    """Sillares: líneas de unión en hiladas con cortes alternados."""
    r = np.random.default_rng(sem)
    a, b = C.tam(lado)
    v = int(r.integers(paso // 2, paso))
    while v < b - 3:
        C.junta(lado, [(0, v), (a - 1, v)], hondo, claro)
        v += paso + int(r.integers(-2, 3))
    v0 = 0
    for v1 in list(range(paso, b, paso)) + [b]:
        u = int(r.integers(6, ancho[1]))
        while u < a - 5:
            C.junta(lado, [(u, v0), (u, min(b - 1, v1))], hondo, claro)
            u += int(r.integers(*ancho))
        v0 = v1


def piel3(L, mats):
    """Cubitos de esos materiales que dan al aire."""
    s = L.m > 0
    aire = np.zeros(s.shape, bool)
    for eje in range(3):
        for d in (1, -1):
            aire |= ~correr(s, eje, d)
    return np.isin(L.m, [NUM[x] for x in mats]) & aire


def grietas3(L, sem, mats=("marmol",), celda=24, ancho=0.03, manchas=0.5):
    """Grietas largas que rodean la piedra por todas sus caras (el corte de una nube de ruido con la piel), sólo por zonas."""
    n = ruido3(L.m.shape, celda, sem + 700)
    zona = ruido3(L.m.shape, 46, sem + 701) > manchas
    return piel3(L, mats) & (np.abs(n - 0.5) < ancho) & zona


def agrietar(L, sem):
    """Fase 1: las grietas son sombra. (En la fase 2 las mismas grietas se encienden: ver `anochecer`.)"""
    g = grietas3(L, sem)
    L.t[g] -= 3
    return g


def tapas(L):
    """Lo que mira hacia arriba recibe todo el sol: se pinta más oscuro para que el mármol y el oro no se quemen."""
    s = L.m > 0
    arriba = s & ~correr(s, 1, 1)
    L.t[arriba & (L.m == NUM["marmol"])] -= 2.5
    L.t[arriba & (L.m == NUM["oroSol"])] -= 2.5


def anochecer(L, sem, estrellas=True, cuantas=0.003):
    """Fase 2: el mármol se vuelve noche, el oro se apaga, las luces pasan a violeta, las grietas se encienden y salen estrellas."""
    g = grietas3(L, sem)
    L.m[L.m == NUM["marmol"]] = NUM["marmolNoche"]
    L.m[L.m == NUM["oroSol"]] = NUM["oroNoche"]
    L.m[np.isin(L.m, [NUM["celeste"], NUM["luzDios"]])] = NUM["violeta"]
    L.m[g] = NUM["violeta"]
    if estrellas:
        r = np.random.default_rng(sem + 5)
        piel = piel3(L, ("marmolNoche",))
        p = piel & (r.random(L.m.shape) < cuantas)
        cruz = p.copy()                                   # cada estrella es una cruz de cinco cubitos
        for eje in range(3):
            for d in (1, -1):
                cruz |= correr(p, eje, d)
        L.m[cruz & piel] = NUM["estrella"]


def separa(L, apagado="obsidiana"):
    """Saca las luces a otro lienzo igual (para encenderlas en la fase 2); en su lugar queda piedra apagada."""
    G = Lienzo(*L.m.shape, tuple(L.origen), L.semilla)
    es = np.isin(L.m, LUCES)
    s = L.m > 0
    n = np.zeros(L.m.shape, np.int8)
    cual = np.full(L.m.shape, -1, np.int8)
    for k, (lado, (eje, d)) in enumerate(LADOS.items()):
        libre = es & ~correr(s, eje, d)
        n += libre
        cual[libre] = k
    ve = es & (n > 0)
    G.m[ve] = L.m[ve]
    G.cara = np.where(n == 1, cual, -1).astype(np.int8)
    G.alza = 0.16
    L.m[es], L.t[es] = NUM[apagado], -1
    return G


# ───────────── disco solar ─────────────
GLIFOS = """
#####  ..#..  #####  ..#..  #.#.#  ....#  #####  .###.  ..#..  #####  ##.##  #...#
#...#  .#.#.  ....#  ..#..  .###.  ...##  .###.  #...#  .###.  .....  #...#  .....
#.#.#  #...#  ###.#  #####  #####  ..###  ..#..  #.#.#  #.#.#  #####  .....  ..#..
#...#  .#.#.  #...#  ..#..  .###.  .####  .###.  #...#  ..#..  .....  #...#  .....
#####  ..#..  #####  ..#..  #.#.#  #####  #####  .###.  ..#..  #####  ##.##  #...#
"""


def glifo(k, escala=3):
    """Doce signos del calendario (cuadrícula de 5×5, línea de 3 cubitos)."""
    filas = [r.split() for r in GLIFOS.strip("\n").split("\n")]
    return letras("\n".join(f[k % 12] for f in filas), escala)


def crece(M, n=1):
    for _ in range(n):
        P = np.pad(M, 1)
        M = P[1:-1, 1:-1] | P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:] | P[:-2, :-2] | P[:-2, 2:] | P[2:, :-2] | P[2:, 2:]
    return M


def orilla(S, n, m=0):
    """Franja de S pegada a su borde: de m a n cubitos hacia adentro (sigue los escalones)."""
    return S & crece(~S, n) & ~crece(~S, m)


def disco():
    """Calendario de tres anillos: el eje (detrás de la nuca), el anillo de obsidiana con sus doce casillas y el aro de mármol con picos de oro,
    que ya viene partido en dos medias lunas para el eclipse."""
    R = RD
    A = Obra(-92, YD - 92, 31, 92, YD + 92, 43, semilla=31)
    L = A.L
    x, y, _ = A.xyz(4)
    z = A.xyz(1)[2]
    dy = y - YD
    r = np.hypot(x, dy)
    capa = (z > 31) & (z < 43)
    hoyo = (x / 46) ** 2 + (dy / 58) ** 2 <= 1
    L.forma((r <= R) & ~hoyo & capa, "marmol")
    for s in (1, -1):  # picos de los cuatro rumbos: pirámides de oro
        for k, hw in enumerate((18, 13, 8, 3)):
            a = R - 2 + 4 * k
            A.caja(s * a, YD - hw, 31 + k, s * (a + 4), YD + hw, 43 - k, "oroSol")
            A.caja(-hw, YD + s * a, 31 + k, hw, YD + s * (a + 4), 43 - k, "oroSol")
    for sx in (1, -1):  # picos de las diagonales: esquinas en escalera
        for sy in (1, -1):
            for k, (d, n) in enumerate(((44, 14), (50, 11), (55, 8))):
                A.caja(sx * d, YD + sy * d, 31 + k, sx * (d + n), YD + sy * (d + n), 43 - k, "oroSol")
    K = A.caras(-92, YD - 92, 31, 92, YD + 92, 43)
    v, u = np.mgrid[0:184, 0:184]
    rr = np.hypot(u - 91.5, v - 91.5)
    for f in ("frente", "atras"):
        marm = np.zeros((184, 184), bool)
        i, ok = K.donde(f, np.ones((184, 184), bool), 0)
        marm[v.ravel()[ok], u.ravel()[ok]] = L.m[i] == NUM["marmol"]
        pinta(K, f, orilla(marm, 5, 2) & (rr > RD - 12), "oroSol")        # filete de oro por fuera
        pinta(K, f, orilla(marm, 3) & (rr < RD - 8), "obsidiana")         # y de obsidiana por dentro
        for s in (1, -1):  # tres casillas de luz en la panza de cada luna
            for k, dv in enumerate((-26, 0, 26)):
                cu, cv = 91.5 + s * (60 if dv == 0 else 54.5), 91.5 + dv
                u0, v0 = int(round(cu - 9.5)), int(round(cv - 9.5))
                pinta(K, f, rect(K.hoja(f), u0, v0, 19, 19), "obsidiana")
                luz(K, f, pegar(K.hoja(f), glifo(k * 2 + (s > 0) + (f == "atras") * 3), u0 + 2, v0 + 2), "luzDios")
    # corte de las dos medias lunas
    X = np.arange(L.m.shape[0])[:, None, None] + A.o[0] + 0.5
    quiebre = escalones(L.m.shape[1], 9, 3, 5, 2)[None, :, None]
    L.cortar(np.where(X > quiebre, 1, 2).astype(np.uint8))
    cambia = (correr(L.p, 0, 1, 0) != L.p)
    L.t[cambia & (L.m > 0)] -= 3

    B = Obra(-64, YD - 64, 35, 64, YD + 64, 44, semilla=32)
    x, y, _ = B.xyz(4)
    z = B.xyz(1)[2]
    r = np.hypot(x, y - YD)
    B.L.forma((r <= 64) & (r > 24) & (z > 35) & (z < 44), "obsidiana")
    K = B.caras(-64, YD - 64, 35, 64, YD + 64, 44)
    for f in ("frente", "atras"):
        v, u = np.mgrid[0:128, 0:128]
        rr = np.hypot(u - 63.5, v - 63.5)
        pinta(K, f, (rr > 26) & (rr <= 29), "oroSol")
        pinta(K, f, (rr > 56) & (rr <= 58.5), "oroSol")
        for k in range(8):  # ocho casillas de oro con su signo
            a = np.radians(22.5 + 45 * k)
            cu, cv = 63.5 + 41 * np.cos(a), 63.5 - 41 * np.sin(a)
            u0, v0 = int(round(cu - 9.5)), int(round(cv - 9.5))
            pinta(K, f, rect(K.hoja(f), u0, v0, 19, 19), "oroSol")
            pinta(K, f, rect(K.hoja(f), u0 + 1, v0 + 1, 17, 17), "obsidiana")
            luz(K, f, pegar(K.hoja(f), glifo(k + 4 + (f == "atras") * 5), u0 + 2, v0 + 2), "celeste")
        g = np.random.default_rng(4 + (f == "atras"))  # estrellas de oro entre las casillas
        for k in range(26):
            a, d = g.uniform(0, 2 * np.pi), g.uniform(59, 62)
            pinta(K, f, rect(K.hoja(f), int(63.5 + d * np.cos(a)), int(63.5 + d * np.sin(a)), 2, 2), "oroSol", 2)

    H = Obra(-28, YD - 28, 30, 28, YD + 28, 48, semilla=33)
    x, y, _ = H.xyz(4)
    z = H.xyz(1)[2]
    r = np.hypot(x, y - YD)
    H.L.forma((r <= 28) & (((z > 30) & (z < 35)) | ((z > 44) & (z < 48))), "obsidiana")
    H.L.forma((r <= 20) & (z > 35) & (z < 44), "obsidiana")
    K = H.caras(-28, YD - 28, 30, 28, YD + 28, 48)
    v, u = np.mgrid[0:56, 0:56]
    rr = np.hypot(u - 27.5, v - 27.5)
    d1 = np.abs(u - 27.5) + np.abs(v - 27.5)
    pinta(K, "atras", (rr > 23) & (rr <= 26), "oroSol")
    pinta(K, "atras", (d1 <= 19) & (d1 > 15), "oroSol")
    luz(K, "atras", cuadros(K.hoja("atras"), 19, 19, 18, 3), "luzDios")
    pinta(K, "frente", (rr > 23) & (rr <= 26), "oroSol")
    return A, B, H


# ───────────── cabeza de tres caras y corona ─────────────
def cara_ira(K, f, c=25):
    """Costado derecho: ceño de obsidiana en V, ojos rasgados de luz, nariz ancha y boca abierta con colmillos y fuego adentro."""
    W, H = K.tam(f)
    A, R = mapa(W, H)
    cej = hoja(W, H)
    for i in range(5):
        cej |= R(c + 1 + 5 * i, 20 - 3 * i, 7, 5, 4)
    R(c - 5, 17, 10, 14, 4, False), R(c - 8, 29, 16, 5, 5, False)                       # nariz
    R(c + 13, 28, 10, 5, 2), R(c + 15, 33, 8, 3, 1)                                      # pómulos
    ojo = R(c + 6, 25, 6, 3, -1) | R(c + 10, 23, 8, 3, -1) | R(c + 16, 20, 7, 3, -1)
    boca = R(c - 17, 37, 34, 11, -3, False)
    D = hoja(W, H)
    for u in (c - 14, c - 8, c - 2, c + 4, c + 10):
        rect(D, u, 37, 4, 4)
    for u in (c - 11, c - 5, c + 1, c + 7):
        rect(D, u, 44, 4, 4)
    rect(D, c - 17, 37, 4, 8), rect(D, c + 13, 37, 4, 8)                                 # colmillos
    A[D & boca] = -1
    R(c - 10, 50, 20, 4, 2, False)
    relieve(K, f, A)
    tinta(K, f, cej, "obsidiana", 1, 4)
    pinta(K, f, ojo, "luzDios")
    pinta(K, f, boca & ~D, "obsidiana")
    pinta(K, f, rect(hoja(W, H), c - 12, 41, 24, 3) & ~D, "luzDios")
    pinta(K, f, sim(rect(hoja(W, H), c + 14, 29, 8, 2) | rect(hoja(W, H), c + 16, 32, 6, 2)), "oroSol")
    pinta(K, f, rect(hoja(W, H), c - 1, 3, 2, 2) | rect(hoja(W, H), c - 3, 5, 6, 2) | rect(hoja(W, H), c - 5, 7, 10, 2), "oroSol")
    K.tono(f, sim(rect(hoja(W, H), c + 6, 10, 8, 1) | rect(hoja(W, H), c + 3, 13, 6, 1)), -2)


def cara_tristeza(K, f, c=25):
    """Costado izquierdo: cejas caídas, ojos cerrados que lloran luz celeste, nariz larga y boca hacia abajo."""
    W, H = K.tam(f)
    A, R = mapa(W, H)
    cej = hoja(W, H)
    for i in range(5):
        cej |= R(c + 1 + 5 * i, 11 + 2 * i, 7, 4, 3)
    R(c - 3, 13, 6, 20, 3, False), R(c - 5, 30, 10, 4, 4, False)
    R(c + 14, 30, 8, 4, 1)
    ojo = R(c + 6, 24, 13, 2, -1) | R(c + 5, 25, 3, 3, -1) | R(c + 17, 25, 3, 3, -1)
    lag = R(c + 10, 28, 3, 21, -1, False) | R(c - 14, 28, 3, 9, -1, False) | R(c - 14, 40, 3, 4, -1, False)
    boca = R(c - 7, 41, 14, 2, -1, False) | R(c - 9, 42, 2, 4, -1, False) | R(c + 7, 42, 2, 4, -1, False)
    R(c - 5, 44, 10, 2, 2, False), R(c - 7, 49, 14, 5, 1, False)
    relieve(K, f, A)
    tinta(K, f, cej, "obsidiana", 1, 3)
    pinta(K, f, ojo | lag, "celeste")
    pinta(K, f, boca, "obsidiana")
    v, u = np.mgrid[0:H, 0:W]
    pinta(K, f, np.abs(u - c + 0.5) + np.abs(v - 5.5) <= 4, "oroSol")
    K.tono(f, sim(rect(hoja(W, H), c + 9, 34, 9, 6)), -1)


def rostro_luz(K, f):
    """Lo que hay detrás de la máscara: un hueco de obsidiana con un eclipse por cara (aro de luz con cuatro rayos y dos ojos severos adentro)."""
    W, H = K.tam(f)
    N = lambda: hoja(W, H)
    hunde(K, f, rect(N(), 4, 4, W - 8, H - 8), 2)
    pinta(K, f, rect(N(), 2, 2, W - 4, H - 4), "obsidiana", -1)
    v, u = np.mgrid[0:H, 0:W]
    cu, cv = (W - 1) / 2, (H - 1) / 2
    r = np.hypot((np.floor(u / 2) * 2 + 1 - 0.5) - cu, (np.floor(v / 2) * 2 + 1 - 0.5) - cv)
    aro = (r <= 21.5) & (r > 17)
    rayos = rect(N(), W // 2 - 2, 4, 4, 4) | rect(N(), W // 2 - 2, H - 8, 4, 4) | rect(N(), 5, H // 2 - 2, 3, 4) | rect(N(), W - 8, H // 2 - 2, 3, 4)
    rayos |= sim(rect(N(), W // 2 + 17, 9, 3, 3) | rect(N(), W // 2 + 17, H - 12, 3, 3))
    c = W // 2
    ojos = sim(rect(N(), c + 3, 27, 11, 3) | rect(N(), c + 5, 26, 7, 1) | rect(N(), c + 5, 30, 7, 1))
    tercero = np.abs(u - cu) * 2 + np.abs(v - 17.5) <= 6
    pinta(K, f, aro | rayos | ojos | tercero, "luzDios")


def cabeza(noche=False):
    Hd = Obra(-54, 138, -50, 54, 246, 28, semilla=41)
    L = Hd.L
    C = Hd.caja(-30, 152, -38, 30, 208, 22, bisel=1)
    for s in (1, -1):
        Hd.caja(s * 27, 152, 18, s * 33, 208, 25, "obsidiana")              # pilastras de atrás
        Hd.caja(s * 29, 164, -41, s * 35, 198, -32, bisel=1)                # orejas
        Hd.caja(s * 31, 170, -42, s * 36, 192, -34, "obsidiana")
    x, y, z = Hd.xyz(2)
    r = np.hypot(np.abs(x) - 40, y - 180)
    L.forma((r <= 9) & (z > -45) & (z < -39), "oroSol")                     # discos de las orejas
    L.forma((r <= 5) & (z > -46) & (z < -39), "obsidiana")
    L.forma((r <= 2.5) & (z > -47) & (z < -39), "oroSol")
    # ── corona ──
    B = Hd.caja(-33, 208, -43, 33, 214, 26, "oroSol", bisel=1)
    Dr = Hd.caja(-28, 214, -36, 28, 224, 20, "marmol", bisel=1)
    Hd.caja(-24, 224, -32, 24, 227, 16, "oroSol")
    Ob = Hd.caja(-19, 227, -27, 19, 235, 11, "obsidiana", bisel=1)
    Hd.caja(-14, 235, -22, 14, 238, 6, "oroSol", bisel=1)
    Hd.caja(-8, 238, -16, 8, 241, 0, "oroSol")
    Hd.caja(-3, 241, -11, 3, 243, -5, "oroSol")
    for lado in ("frente", "atras", "der", "izq"):
        W, H = B.tam(lado)
        M = B.hoja(lado)
        for u in range(4, W - 5, 7):
            rect(M, u, 2, 3, 2)
        pinta(B, lado, M, "obsidiana")
        W, H = Dr.tam(lado)
        pinta(Dr, lado, piramides(Dr.hoja(lado), 2 + (W - 4) % 8 // 2, 3, W - 4, 8, 4), "obsidiana")
        W, H = Ob.tam(lado)
        M = Ob.hoja(lado)
        for u in range(3 + (W - 6) % 6 // 2, W - 4, 6):
            rect(M, u, 3, 2, 2)
        pinta(Ob, lado, M, "oroSol")
    # penacho: placa de oro al frente con el sol
    Pn = Hd.caja(-15, 208, -49, 15, 226, -43, "oroSol", bisel=1)
    Hd.caja(-11, 226, -48, 11, 234, -43, "oroSol", bisel=1)
    Hd.caja(-7, 234, -47, 7, 240, -43, "oroSol", bisel=1)
    Hd.caja(-3, 240, -46, 3, 244, -43, "oroSol")
    f = "frente"
    pinta(Pn, f, rect(Pn.hoja(f), 4, 2, 22, 14), "obsidiana")
    v, u = np.mgrid[0:18, 0:30]
    d = np.abs(u - 14.5) + np.abs(v - 8.5)
    luz(Pn, f, ((d <= 6.5) & (d > 3.5)) | (d <= 1.5), "luzDios")
    Kp = Hd.caras(-11, 226, -48, 11, 244, -43)
    pinta(Kp, f, rect(Kp.hoja(f), 9, 2, 4, 4) | rect(Kp.hoja(f), 9, 10, 4, 3), "obsidiana")
    # aletas escalonadas a los lados
    for s in (1, -1):
        Hd.caja(s * 30, 204, -16, s * 39, 221, 0, "marmol", bisel=1)
        Hd.caja(s * 30, 221, -16, s * 39, 224, 0, "oroSol")
        Hd.caja(s * 37, 213, -15, s * 46, 229, -1, "marmol", bisel=1)
        Hd.caja(s * 37, 229, -15, s * 46, 232, -1, "oroSol")
    x, y, z = Hd.xyz()
    ax = np.abs(x)
    for a, b0, b1, z0, z1 in ((30, 204, 221, -16, 0), (37, 213, 229, -15, -1)):
        franja = (ax > a + 4) & (ax < a + 7) & (y > b0 + 4) & (y < b1 - 3) & (((z > z0) & (z < z0 + 1)) | ((z > z1 - 1) & (z < z1)))
        L.m[np.broadcast_to(franja, L.m.shape) & (L.m == NUM["marmol"])] = NUM["obsidiana"]
    # ── caras de los costados ──
    Kc = Hd.caras(-30, 152, -32, 30, 208, 18)
    cara_ira(Kc, "der")
    cara_tristeza(Kc, "izq")
    Hd.nada(-30, 152, 22, 30, 208, 23)                                     # la nuca queda tapada por el disco
    pinta(C, "frente", rect(C.hoja("frente"), 2, 2, 56, 52), "obsidiana", -1)
    L.despostillar(Dr.c, 4, 4, 2)
    tapas(L)
    if noche:
        anochecer(L, 41, estrellas=False)
        rostro_luz(C, "frente")
    else:
        agrietar(L, 41)
    return Hd


def arete():
    """Colgante del disco de la oreja (derecho)."""
    A = Obra(35, 140, -47, 45, 172, -39, semilla=47, mg=2)
    A.caja(38, 164, -45, 42, 172, -41, "oroSol")
    A.caja(37, 157, -46, 43, 164, -40, "obsidiana", bisel=1)
    A.caja(36, 149, -46, 44, 157, -40, "oroSol", bisel=1)
    A.caja(38, 145, -45, 42, 149, -41, "oroSol")
    A.caja(39, 141, -44, 41, 145, -42, "oroSol")
    return A


def mascara():
    """La cara serena: losa de mármol tallada (ceño, párpados pesados, pómulos, labios) con banda y tercer ojo de oro."""
    W, H, c = 58, 58, 29
    Mk = Obra(-29, 150, -52, 29, 208, -38, semilla=43)
    L = Mk.L
    K = Mk.caja(-29, 150, -42, 29, 208, -38)
    f = "frente"
    N = lambda: hoja(W, H)
    A, R = mapa(W, H)
    R(0, 0, 29, 5, 2)                                                                   # banda de la frente
    v, u = np.mgrid[0:H, 0:W]
    d3 = np.abs(u - 28.5) + np.abs(v - 10.5)
    A[d3 <= 6.5] = 2                                                                    # tercer ojo
    R(c + 7, 15, 17, 5, 4), R(c + 2, 16, 6, 5, 4), R(c + 23, 17, 5, 5, 3)               # ceño
    R(c - 4, 15, 8, 17, 5, False), R(c - 5, 28, 10, 10, 7, False)                       # nariz
    R(c - 8, 33, 16, 5, 5, False), R(c - 3, 32, 6, 5, 8, False)
    R(c + 6, 21, 20, 3, 2)                                                              # párpado pesado
    ojo = R(c + 10, 24, 12, 1, -1) | R(c + 8, 25, 16, 3, -1) | R(c + 10, 28, 12, 1, -1)
    R(c + 7, 29, 18, 2, 1)                                                              # párpado de abajo
    R(c + 17, 33, 10, 7, 1), R(c + 19, 34, 8, 4, 2)                                     # pómulos, hacia las sienes
    R(c - 7, 41, 14, 1, 2, False), R(c - 11, 42, 22, 2, 2, False)                       # labios
    boca = R(c - 12, 44, 24, 1, -1, False)
    R(c - 8, 45, 16, 3, 3, False), R(c - 10, 45, 20, 1, 2, False)
    R(c - 7, 50, 14, 6, 2, False), R(c - 5, 51, 10, 5, 3, False)                        # mentón
    relieve(K, f, A)
    # colores
    banda = rect(N(), 0, 0, W, 5)
    tinta(K, f, banda | (d3 <= 6.5), "oroSol", 0, 2)
    M = N()
    for uu in range(3, W - 4, 7):
        rect(M, uu, 1, 3, 3)
    pinta(K, f, M & ~(d3 <= 7.5), "obsidiana")
    pinta(K, f, (d3 <= 4.5) & (d3 > 2), "obsidiana")
    pinta(K, f, d3 <= 2, "luzDios")
    pinta(K, f, sim(rect(N(), c + 7, 24, 18, 5) | rect(N(), c + 25, 26, 3, 2)), "obsidiana")
    pinta(K, f, sim(rect(N(), c + 11, 24, 10, 1) | rect(N(), c + 9, 25, 14, 3) | rect(N(), c + 11, 28, 10, 1)), "celeste")
    pinta(K, f, sim(rect(N(), c + 6, 23, 20, 1)), "oroSol")                             # filo de oro del párpado
    pinta(K, f, boca, "obsidiana")
    pinta(K, f, rect(N(), c - 2, 49, 4, 9), "oroSol")
    K.tono(f, sim(rect(N(), c + 9, 8, 14, 1) | rect(N(), c + 11, 11, 10, 1)), -2)
    K.tono(f, sim(rect(N(), c + 9, 9, 14, 1) | rect(N(), c + 11, 12, 10, 1)), 1)
    K.tono(f, rect(N(), c - 11, 41, 22, 3), -1)
    K.grieta(f, c + 19, 5, -0.25, 1, 30, 4, -3)
    # contorno: la quijada se cierra en escalones
    v2 = np.arange(H)[:, None]
    ancho = np.where(v2 < 36, 29, np.where(v2 < 42, 27, np.where(v2 < 47, 24, np.where(v2 < 52, 20, np.where(v2 < 56, 15, 10)))))
    fuera = np.abs(np.arange(W)[None, :] - 28.5) > ancho
    for h in range(-4, 10):
        i, _ = K.donde(f, fuera, h)
        L.m[i] = AIRE
    L.despostillar(Mk.b(-29, 186, -42, 29, 208, -38), 3, 4, 6)
    return Mk


# ───────────── torso: pirámide invertida con el vacío de la estrella ─────────────
def torso(noche=False):
    T = Obra(-80, 74, -36, 80, 166, 32, semilla=11)
    L = T.L
    gr = [(60, 130, 148, -28, 24), (47, 112, 130, -26, 22), (35, 98, 112, -24, 20), (24, 86, 98, -21, 17)]
    G = [T.caja(-hw, y0, z0, hw, y1, z1, bisel=1) for hw, y0, y1, z0, z1 in gr]
    T.caja(-14, 76, -14, 14, 86, 12, "obsidiana")              # espiga de la cintura (entra en el regazo)
    T.caja(-13, 148, -22, 13, 158, 8)                          # cuello (entra en la cabeza)
    T.caja(-24, 148, -31, 24, 152, 15, "oroSol", bisel=1)      # gola
    f = "frente"
    N = lambda K, lado=f: K.hoja(lado)
    # grada 1: friso de pirámides y pectoral de oro
    K, c = G[0], 60
    pect = rect(N(K), c - 25, 0, 50, 6) | rect(N(K), c - 20, 6, 40, 4)
    banda = rect(N(K), 2, 6, 116, 9) & ~pect
    pir = piramides(N(K), 6, 8, 108, 12, 5)
    hunde(K, f, banda & ~pir, 1)
    pinta(K, f, banda & ~pir, "obsidiana")
    pinta(K, f, rect(N(K), 0, 0, 120, 2) | rect(N(K), 2, 16, 116, 1), "oroSol")
    alza(K, f, pect, 2, "oroSol")
    M = N(K)
    for uu in (c - 22, c - 15, c + 11, c + 18):
        rect(M, uu, 2, 4, 3)
    pinta(K, f, M, "obsidiana")
    v, u = np.mgrid[0:18, 0:120]
    d = np.abs(u - 59.5) + np.abs(v - 4.5)
    pinta(K, f, (d <= 4.5) & (d > 2), "obsidiana")
    pinta(K, f, d <= 2, "celeste")
    # grada 2: grecas de luz a los lados del vacío
    K, c = G[1], 47
    pinta(K, f, rect(N(K), 0, 0, 94, 2), "oroSol")
    pinta(K, f, sim(rect(N(K), c + 27, 2, 18, 16)), "obsidiana")
    luz(K, f, sim(espiral(N(K), c + 28, 3, 15, 3)), "celeste")
    # grada 3: rombos de oro
    K, c = G[2], 35
    pinta(K, f, rect(N(K), 0, 0, 70, 2), "oroSol")
    v, u = np.mgrid[0:14, 0:70]
    d = np.abs(np.abs(u - 34.5) - 26) + np.abs(v - 7.5)
    pinta(K, f, d <= 5, "obsidiana")
    pinta(K, f, (d <= 3) & (d > 1), "oroSol")
    # grada 4: pirámides hacia abajo
    K = G[3]
    pinta(K, f, rect(N(K), 0, 0, 48, 2), "oroSol")
    pir = piramides(N(K), 4, 4, 40, 8, 4, arriba=False)
    hunde(K, f, pir, 1)
    pinta(K, f, pir, "obsidiana")
    # costados y espalda
    for k, K in enumerate(G):
        for lado in ("der", "izq"):
            if k:
                hiladas(K, lado, 9, (12, 22), 20 + k)
                W, H = K.tam(lado)
                pinta(K, lado, rect(N(K, lado), 0, 0, W, 2), "oroSol")
                pinta(K, lado, piramides(N(K, lado), 4 + (W - 8) % 8 // 2, 5, W - 8, 8, 3), "obsidiana")
        hw, y0, y1, z0, z1 = gr[k]
        T.nada(-hw, y0, z1, hw, y1, z1 + 1)                       # la espalda queda tapada por el disco
    # hombreras: bloques de obsidiana con marco de oro, cornisa y remate
    for s in (1, -1):
        T.caja(s * 52, 126, -30, s * 76, 130, 26, "oroSol")
        T.caja(s * 50, 130, -32, s * 78, 148, 28, "obsidiana", bisel=2)
        T.caja(s * 48, 146, -34, s * 80, 150, 30, "oroSol", bisel=1)
        T.caja(s * 54, 150, -28, s * 74, 154, 24, "obsidiana", bisel=1)
        T.caja(s * 58, 154, -22, s * 70, 157, 18, "oroSol")
        K = T.caras(s * 50, 130, -32, s * 78, 146, 28)
        v, u = np.mgrid[0:16, 0:28]
        d = np.abs(u - 13.5) + np.abs(v - 7.5)
        for lado in ("frente", "atras"):
            pinta(K, lado, marco(N(K, lado), 3, 2, 22, 12, 2) | ((d <= 3.5) & (d > 1.5)), "oroSol")
        lado = "der" if s > 0 else "izq"
        pinta(K, lado, marco(N(K, lado), 4, 2, 52, 12, 2) | piramides(N(K, lado), 10, 6, 40, 8, 3), "oroSol")
    # vacío del pecho, forrado de obsidiana y con filete de oro
    x, y, z = T.xyz()
    dy, dx = np.abs(y - YN), np.abs(x)
    hueco = ((dy < 9) & (dx < 21)) | ((dy < 15) & (dx < 15)) | ((dy < 21) & (dx < 8))
    forro = ((dy < 11) & (dx < 23)) | ((dy < 17) & (dx < 17)) | ((dy < 23) & (dx < 10))
    L.m[np.broadcast_to(forro, L.m.shape) & (L.m == NUM["marmol"])] = NUM["obsidiana"]
    Kv = T.caras(-32, YN - 28, -28, 32, YN + 28, 24)
    v, u = np.mgrid[0:56, 0:64]
    dv, du = np.abs(v - 27.5), np.abs(u - 31.5)
    f2 = ((dv < 11) & (du < 23)) | ((dv < 17) & (du < 17)) | ((dv < 23) & (du < 10))
    pinta(Kv, "frente", crece(f2, 2) & ~f2, "oroSol")
    L.m[np.broadcast_to(hueco, L.m.shape)] = AIRE
    L.despostillar(G[1].c, 4, 4, 2)
    L.despostillar(G[3].c, 4, 4, 3)
    tapas(L)
    if noche:
        anochecer(L, 11)
    else:
        agrietar(L, 11)
    return T


def nucleo():
    """La estrella del pecho: cubo de luz con brazos de oro que acaban en puntas celestes (tres ejes) y cuatro destellos en las diagonales."""
    c = (0, YN, -2)
    N = Obra(-19, YN - 19, -19, 19, YN + 19, 15, semilla=15, mg=2)
    for eje, (a, b) in enumerate(((13, 19), (13, 19), (11, 15))):
        for largo, g, mat in ((b, 2, "celeste"), (a, 4 if eje < 2 else 3, "oroSol")):
            lo = [c[e] - g for e in range(3)]
            hi = [c[e] + g for e in range(3)]
            lo[eje], hi[eje] = c[eje] - largo, c[eje] + largo
            N.caja(*lo, *hi, mat)
    for sx in (1, -1):
        for sy in (1, -1):
            N.caja(sx * 9, YN + sy * 9, -4, sx * 13, YN + sy * 13, 0, "celeste")
    N.caja(c[0] - 7, c[1] - 7, c[2] - 7, c[0] + 7, c[1] + 7, c[2] + 7, "luzDios")
    return N


# ───────────── manto en escalinata ─────────────
HWM = (42, 54, 68)


def falda(noche=False):
    sale = []
    for k, hw in enumerate(HWM):
        y1 = 86 - 18 * k
        y0 = y1 - 18
        zf, zb = -46 - 14 * k, 22 + 2 * k
        zs = -28 - 15 * k
        F = Obra(-hw - 2, y0 - 12, zf - 4, hw + 2, y1 + 12, zb + 2, semilla=61 + k)
        L = F.L
        F.caja(-16, y0, zs, 16, y1, zb)                               # macizo detrás de la escalinata
        for j in (1, 2):
            F.caja(-16, y0, zs - 5 * j, 16, y1 - 6 * j, zs - 5 * j + 5)
        x, y, z = F.xyz()
        esc = (np.abs(x) < 16) & (z < zs + 4) & (L.m > 0)
        arriba = esc & (~correr(L.m > 0, 1, 1) | ~correr(L.m > 0, 2, -1))
        L.m[arriba & (np.abs(x) < 7)] = NUM["obsidiana"]             # tapete de la escalinata
        L.m[arriba & (np.abs(x) < 5)] = NUM["oroSol"]
        for s in (1, -1):
            F.caja(s * 16, y0, zs - 12, s * 22, y1 + 1, zs + 4, "obsidiana")            # alfardas
            F.caja(s * 15, y1 + 1, zs - 13, s * 23, y1 + 3, zs + 5, "oroSol")
            K = F.caja(s * 22, y0, zf, s * hw, y1, zb, bisel=1)       # costados: las piernas bajo el manto
            f = "frente"
            W, H = K.tam(f)
            N = lambda lado=f: K.hoja(lado)
            if k == 0:
                pinta(K, f, rect(N(), 0, 0, W, 2), "oroSol")
                v, u = np.mgrid[0:H, 0:W]
                d = np.abs(u - W / 2 + 0.5) + np.abs(v - 10)
                pinta(K, f, d <= 6, "obsidiana")
                pinta(K, f, (d <= 4) & (d > 2), "oroSol")
            elif k == 1:
                pinta(K, f, rect(N(), 0, 0, W, 2), "oroSol")
                pinta(K, f, rect(N(), W // 2 - 9, 3, 18, 14), "obsidiana", -1)
                pinta(K, f, espiral(N(), W // 2 - 6, 4, 12, 2, espejo=s < 0), "oroSol")
                pinta(K, f, rect(N(), 3, 5, 2, 10) | rect(N(), W - 5, 5, 2, 10), "oroSol")
            else:
                pinta(K, f, rect(N(), 0, 0, W, 1), "oroSol")
                u0 = W // 2 - 10
                pinta(K, f, rect(N(), u0, 1, 20, 17), "obsidiana", -1)
                pinta(K, f, espiral(N(), u0 + 3, 3, 14, 3, espejo=s < 0), "oroSol")
                pinta(K, f, rect(N(), u0 - 7, 4, 3, 11) | rect(N(), u0 + 24, 4, 3, 11), "oroSol")
                pinta(K, f, rect(N(), u0 - 11, 6, 2, 7) | rect(N(), u0 + 29, 6, 2, 7), "obsidiana")
            lado = "der" if s > 0 else "izq"
            W, H = K.tam(lado)
            pinta(K, lado, rect(N(lado), 0, 0, W, 2), "oroSol")
            pir = piramides(N(lado), 5 + (W - 10) % 10 // 2, 5, W - 10, 10, 4)
            hunde(K, lado, pir, 1)
            pinta(K, lado, pir, "obsidiana")
            for uu in range(22, W - 8, 22):
                K.junta(lado, [(uu, 11), (uu, H - 1)], -1.6, 0.8)
            K.junta(lado, [(0, 11), (W - 1, 11)], -1.6, 0.8)
            hiladas(K, "atras", 9, (12, 22), 70 + k)
            W, H = K.tam("arriba")
            pinta(K, "arriba", marco(N("arriba"), 0, 0, W, H, 3), "oroSol")
            if W > 20:
                pinta(K, "arriba", marco(N("arriba"), 6, 6, W - 12, H - 12, 2), "obsidiana")
            L.despostillar(K.c, 3 + k, 4, 5 + k)
        Kb = F.caras(-16, y0, zs, 16, y1, zb)
        hiladas(Kb, "atras", 9, (10, 18), 75 + k)
        if k:                                                         # espiga oscura que entra en la placa de arriba
            F.caja(-HWM[k - 1] + 6, y1, zs + 17, HWM[k - 1] - 6, y1 + 9, zb - 8, "obsidiana")
            F.nada(-HWM[k - 1], y1, -46 - 14 * (k - 1), HWM[k - 1], y1 + 1, 22 + 2 * (k - 1))
        if k == 0:
            F.nada(-24, y1, -21, 24, y1 + 1, 17)                      # debajo del torso
        if k < 2:
            F.nada(-hw, y0 - 1, zf, hw, y0, zb)
        else:                                                         # flecos de oro y obsidiana, y el sello de abajo
            for i, xx in enumerate(range(-65, 64, 8)):
                if abs(xx + 3) < 18:
                    continue
                h, mat = (9, "oroSol") if i % 2 == 0 else (6, "obsidiana")
                F.caja(xx, y0 - h + 3, zf - 1, xx + 6, y0 + 2, zf + 3, mat)
                F.caja(xx + 1, y0 - h, zf - 1, xx + 5, y0 - h + 3, zf + 3, mat)
            Ka = F.caras(-hw, y0, zf, hw, y1, zb)
            W, H = Ka.tam("abajo")
            N = lambda: Ka.hoja("abajo")
            pinta(Ka, "abajo", rect(N(), 6, 6, W - 12, H - 12), "obsidiana", -1)
            for g in (10, 22, 34):
                pinta(Ka, "abajo", marco(N(), g, g, W - 2 * g, H - 2 * g, 3), "oroSol")
            luz(Ka, "abajo", cuadros(N(), W // 2 - 9, H // 2 - 9, 18, 3), "celeste")
        tapas(L)
        if noche:
            anochecer(L, 61 + k)
        else:
            agrietar(L, 61 + k)
        sale.append(F)
    return sale


def peldano(ancho, sem):
    P = Obra(-ancho // 2, -3, -6, ancho // 2, 3, 6, semilla=sem)
    b = P.b(-ancho // 2, -3, -6, ancho // 2, 3, 6)
    P.L.caja(*b, "marmol")
    P.L.bisel(b, 1)
    K = Piel(P.L, b, P.o)
    pinta(K, "arriba", rect(K.hoja("arriba"), ancho // 2 - 5, 0, 10, 12), "oroSol")
    pinta(K, "frente", rect(K.hoja("frente"), ancho // 2 - 5, 0, 10, 6), "oroSol")
    P.L.despostillar(b, 5, 4, sem)
    return P


# ───────────── manos de estatua ─────────────
def mano(tipo, noche=False):
    """Mano derecha, larga y delgada: palma hacia el frente (−Z), dedos hacia arriba, pulgar del lado de −X (hacia el cuerpo).
    "A": abierta. "B": bendición (índice y medio estirados, los otros dos doblados bajo el pulgar)."""
    Mn = Obra(-28, -48, -15, 16, 44, 10, semilla=71 + (tipo == "B") * 2, mg=3)
    L = Mn.L
    P = Mn.caja(-13, -14, -5, 13, 10, 5, bisel=1)                     # palma
    Mn.caja(-11, -19, -4, 11, -14, 4, bisel=1)
    Mn.caja(-8, -25, -4, 8, -19, 4)                                   # muñeca
    b = Mn.b(-8, -44, -5, 8, -33, 5)                                  # antebrazo roto
    L.caja(*b, "marmol")
    Mn.caja(-5, -46, -3, 5, -38, 3, "obsidiana")
    L.despostillar(b, 3, 4, 3)
    Mn.caja(-11, -34, -7, 11, -24, 7, "oroSol", bisel=1)              # brazalete
    Mn.caja(-12, -31, -8, 12, -27, 8, "obsidiana")
    Br = Mn.caras(-12, -31, -8, 12, -27, 8)
    for lado in ("frente", "atras", "der", "izq"):
        W, H = Br.tam(lado)
        M = Br.hoja(lado)
        for u in range(2, W - 3, 5):
            rect(M, u, 1, 2, 2)
        pinta(Br, lado, M, "oroSol")

    def dedo(x0, x1, largo, y0=10):
        a, c = y0 + round(largo * 0.42), y0 + round(largo * 0.74)
        Mn.caja(x0, y0 - 2, -4, x1, a, 4)
        Mn.caja(x0, a, -5, x1, c, 3)
        Mn.caja(x0, c, -6, x1, y0 + largo - 4, 2)
        Mn.caja(x0, y0 + largo - 4, -6, x1, y0 + largo, 2, "oroSol", bisel=1)

    dedo(-13, -7, 26 if tipo == "A" else 28)
    dedo(-6, 0, 30)
    f = "frente"
    N = lambda lado=f: P.hoja(lado)
    v, u = np.mgrid[0:24, 0:26]
    d = np.abs(u - 12.5) + np.abs(v - 12.5)
    if tipo == "A":
        dedo(1, 7, 27)
        dedo(8, 13, 20)
        Mn.caja(-18, -12, -5, -12, 0, 3)                              # pulgar
        Mn.caja(-22, -4, -6, -16, 8, 2)
        Mn.caja(-25, 5, -7, -19, 13, 1)
        Mn.caja(-25, 12, -7, -19, 16, 1, "oroSol", bisel=1)
        pinta(P, f, (d <= 9.5) & (d > 7), "oroSol")                   # sello de la palma
        pinta(P, f, (d <= 7) & (d > 5), "obsidiana")
        luz(P, f, ((d <= 4.5) & (d > 1.5)), "celeste")
        pinta(P, "atras", marco(N("atras"), 6, 6, 14, 13, 2), "oroSol")
        pinta(P, "atras", rect(N("atras"), 8, 8, 10, 9), "obsidiana")
        pinta(P, "atras", rect(N("atras"), 11, 11, 4, 3), "oroSol")
    else:
        Mn.caja(1, 6, -11, 13, 12, 4, bisel=1)                        # nudillos
        Mn.caja(1, -4, -11, 7, 8, -5)                                 # anular y meñique doblados
        Mn.caja(8, -2, -11, 13, 8, -5)
        Mn.caja(1, -6, -11, 7, -3, -6, "oroSol")
        Mn.caja(8, -4, -11, 13, -1, -6, "oroSol")
        Mn.caja(-17, -12, -6, -11, -1, 2)                             # pulgar cruzado
        Mn.caja(-15, -10, -13, -4, -4, -6)
        Mn.caja(-5, -10, -13, 0, -4, -7, "oroSol", bisel=1)
        pinta(P, "atras", (d <= 9.5) & (d > 7), "oroSol")             # el sello va en el dorso
        pinta(P, "atras", (d <= 7) & (d > 5), "obsidiana")
        luz(P, "atras", ((d <= 4.5) & (d > 1.5)), "celeste")
    if noche:                                                         # mano de sombra: silueta lisa y oscura; el oro y el sello arden en violeta
        s = L.m > 0
        enciende = np.isin(L.m, LUCES) | (L.m == NUM["oroSol"])
        L.m[s] = NUM["sombra"]
        L.m[enciende] = NUM["violeta"]
    else:
        tapas(L)
        agrietar(L, 71)
    return Mn


# ───────────── las seis reliquias ─────────────
def reliquias():
    """Recuerdos de los otros jefes. Cada una regresa (lienzo, lienzo de sus luces): las luces son piezas `Brillo*` que sólo se ven en la fase 2."""
    sale = {}
    # cubo de arenisca (el Guardián)
    O = Obra(-11, -11, -11, 11, 11, 11, semilla=91, mg=3)
    C = O.caja(-11, -11, -11, 11, 11, 11, "piedra", bisel=1)
    for k, lado in enumerate(("frente", "atras", "der", "izq")):
        M = cuadros(C.hoja(lado), 4, 4, 14, 3) if k < 2 else espiral(C.hoja(lado), 4, 4, 14, 3)
        luz(C, lado, M, "turquesa")
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                O.L.esquinero(C.c, (sx, sy, sz), 7, 1, 3, "oro", semilla=sx + 2 * sy + 4 * sz)
    C.tapete("arriba", 3, 3, 19, 19, 0.5, 1)
    C.musgo("frente", 13, 21, 1, 7, 0.75, 2)
    sale["Cubo"] = O
    # máscara dorada (el Faraón)
    O = Obra(-15, -20, -9, 15, 17, 8, semilla=92, mg=3)
    L = O.L
    O.caja(-14, -8, -2, 14, 14, 6, "oro", bisel=1)
    O.caja(-10, 14, -2, 10, 16, 5, "oro")
    for s in (1, -1):
        O.caja(s * 8, -17, -3, s * 14, -8, 3, "oro")
    x, y, z = O.xyz()
    franja = np.broadcast_to(np.floor(y / 3) % 2 == 0, L.m.shape)
    L.m[franja & (L.m == NUM["oro"])] = NUM["lapis"]
    K = O.caja(-8, -12, -7, 8, 11, -1, "oro", bisel=1)
    O.caja(-2, -19, -6, 2, -12, -2, "lapis")
    O.caja(-2, -15, -6, 2, -14, -2, "oro")
    O.caja(-1, 9, -9, 1, 15, -7, "oro")
    f = "frente"
    N = lambda: K.hoja(f)
    alza(K, f, rect(N(), 7, 8, 2, 7) | rect(N(), 6, 13, 4, 2), 1, "oro")
    pinta(K, f, sim(rect(N(), 9, 5, 6, 1)) | rect(N(), 5, 18, 6, 1), "lapis")
    luz(K, f, sim(rect(N(), 10, 7, 4, 2)), "verde")
    sale["Mascara"] = O
    # espada (Alba)
    O = Obra(-14, -29, -4, 14, 27, 4, semilla=93, mg=2)
    O.caja(-3, -20, -2, 3, 9, 2, "marfil", bisel=1, ejes="y")
    O.caja(-2, -25, -1, 2, -20, 1, "marfil")
    O.caja(-1, -29, -1, 1, -25, 1, "marfil")
    Kh = O.caras(-3, -20, -2, 3, 9, 2)
    for lado in ("frente", "atras"):
        Kh.tono(lado, rect(Kh.hoja(lado), 2, 0, 2, 29), -2)
    O.caja(-10, 8, -2, 10, 12, 2, "oroSol")
    for s in (1, -1):
        O.caja(s * 9, 10, -2, s * 13, 16, 2, "oroSol")
        O.caja(s * 11, 14, -1, s * 14, 19, 1, "oroSol")
    K = O.caja(-4, 6, -3, 4, 14, 3, "oroSol", bisel=1)
    for lado in ("frente", "atras"):
        pinta(K, lado, rect(K.hoja(lado), 1, 2, 6, 4), "obsidiana")
        luz(K, lado, rect(K.hoja(lado), 3, 2, 2, 4), "rosa")
    O.caja(-2, 14, -2, 2, 22, 2, "cuero")
    O.caja(-3, 22, -3, 3, 27, 3, "oroSol", bisel=1)
    sale["Espada"] = O
    # engrane (el Autómata)
    O = Obra(-16, -16, -5, 16, 16, 5, semilla=94, mg=2)
    L = O.L
    x, y, z = O.xyz(2)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    az = np.abs(O.xyz()[2])
    L.forma((((r <= 15.5) & (np.cos(8 * a) > 0.1) & (r > 9)) | (r <= 11.5)) & (az < 3), "bronce")
    L.forma((r <= 9) & (r > 5) & (az < 5) & ~((np.abs(x) < 2) | (np.abs(y) < 2)), None)
    L.forma((r <= 5) & (az < 4), "oro")
    L.forma((r <= 2.5) & (az < 5), "ambar")
    n = ruido3(L.m.shape, 7, 5)
    L.m[(L.m == NUM["bronce"]) & (n > 0.62)] = NUM["cardenillo"]
    sale["Engrane"] = O
    # pluma de fuego (el Fénix)
    O = Obra(-9, -23, -3, 9, 24, 4, semilla=95, mg=2)
    L = O.L
    for i, (y0, y1, hw) in enumerate(((-14, -10, 4), (-10, -4, 7), (-4, 4, 8), (4, 10, 7), (10, 15, 5), (15, 19, 3), (19, 23, 1))):
        O.caja(-hw, y0, -1, hw, y1, 2, "pluma", i * 1.2 - 1)
    for yy in range(-9, 14, 5):                                       # barbas: muescas en la orilla
        for s in (1, -1):
            c = O.b(s * 4, yy, -1, s * 9, yy + 1, 2)
            L.m[c[0]:c[3], c[1]:c[4], c[2]:c[5]] = AIRE
    O.caja(-1, -23, -2, 1, 17, 3, "oroSol")
    K = O.caras(-8, -14, -1, 8, 23, 2)
    v, u = np.mgrid[0:37, 0:16]
    d = np.abs(u - 7.5) + np.abs(v - 21) * 0.6
    for lado in ("frente", "atras"):
        pinta(K, lado, (d <= 4.5) & (np.abs(u - 7.5) > 1), "fuego")
    sale["Pluma"] = O
    # cristal de jade (el Dragón)
    O = Obra(-11, -20, -7, 11, 20, 7, semilla=96, mg=2)
    K = O.caja(-5, -12, -5, 5, 10, 5, "jade", bisel=2, ejes="y")
    O.caja(-4, 10, -4, 4, 14, 4, "jade", 1, bisel=1, ejes="y")
    O.caja(-2, 14, -2, 2, 18, 2, "jade", 2)
    O.caja(-3, -16, -3, 3, -12, 3, "jade", -1)
    O.caja(-1, -19, -1, 1, -16, 1, "jade", -1)
    O.caja(4, -12, -3, 9, -1, 3, "jade", -1, bisel=1, ejes="y")
    O.caja(5, -1, -2, 8, 3, 2, "jade", 1)
    O.caja(-9, -10, -2, -4, -3, 3, "jade", bisel=1, ejes="y")
    O.caja(-8, -3, -1, -5, 1, 2, "jade", 1)
    O.caja(-6, -9, -6, 6, -6, 6, "oroSol")
    for lado in ("frente", "atras"):
        pinta(K, lado, trazo(K.hoja(lado), [(4, 2), (4, 7), (6, 7), (6, 12)], 1) | rect(K.hoja(lado), 4, 2, 2, 5), "jadeLuz")
    sale["Jade"] = O
    return {n: (O, separa(O.L, "obsidiana" if n not in ("Pluma", "Jade") else ("pluma" if n == "Pluma" else "jade"))) for n, O in sale.items()}


# ───────────── armar ─────────────
MANOS = {  # nombre: (lienzo, lado, centro, giro)
    "ManoAltaD": ("A", 1, (102, 202, -10), (-10, 15, -22)),          # palma en alto: «alto»
    "ManoMediaD": ("B", 1, (130, 146, -18), (-125, 25, 0)),         # señala al jugador (hacia abajo y al frente)
    "ManoBajaD": ("A", 1, (106, 82, -20), (120, 180, 12)),           # palma hacia arriba y al frente: ofrece
    "ManoAltaI": ("B", -1, (-102, 202, -10), (-6, -12, 18)),         # bendición
    "ManoMediaI": ("A", -1, (-130, 142, -18), (-55, -15, 8)),        # se estira a agarrar
    "ManoBajaI": ("B", -1, (-106, 84, -16), (0, -20, 168)),          # señala al piso
}
RELIQUIAS = ("Cubo", "Mascara", "Espada", "Engrane", "Pluma", "Jade")
RADIO, ALTO_R, ANG0 = 118, 30, 25                                              # órbita de las reliquias (cubitos)


def lugar_reliquia(k, t=0.0, radio=RADIO, alto=ALTO_R):
    a = np.radians(ANG0 + 60 * k) + 2 * np.pi * t
    return (round(float(radio * np.sin(a))), alto, round(float(-radio * np.cos(a))))


def lugar_sombra(c, lado):
    """Dónde aparece la mano de sombra de cada mano: más afuera, más atrás y girada en el abanico."""
    a = np.radians(-20 * lado)
    dx, dy = c[0], c[1] - YD
    x, y = dx * np.cos(a) - dy * np.sin(a), dx * np.sin(a) + dy * np.cos(a)
    return (round(float(x * 1.2)), max(44, round(float(YD + y * 1.2))), c[2] + 22)        # nunca tan abajo que la mano se meta en el piso


def losa(sem, signo=False):
    """Piso de su arena para la foto de ataque (16×16 studs): losas de piedra de noche con juntas de mármol, estrellas de oro y, en una, el sol de rombos."""
    n, h = 128, 8
    L = Lienzo(n, h + 4, n, (-n / 2, -h, -n / 2), semilla=sem)
    C = L.caja(0, 0, 0, n, h, n, "losaNoche")
    r = np.random.default_rng(sem)
    f = "arriba"
    N = lambda: C.hoja(f)
    for j in range(2):
        for i in range(2):
            C.tono(f, rect(N(), i * 64, j * 64, 64, 64), float(r.uniform(-1.0, 0.6)))
    lineas = rect(N(), 0, 0, n, 2) | rect(N(), 0, 0, 2, n) | rect(N(), 63, 0, 2, n) | rect(N(), 0, 63, n, 2)
    M = C.piel(f, lineas)
    i = C.en(f, M)
    L.m[i], L.t[i] = NUM["marmol"], -2
    v, u = np.mgrid[0:n, 0:n]
    for cu, cv in ((64, 64), (0, 0), (0, 127), (127, 0), (127, 127)):
        d = np.abs(u - cu + 0.5) + np.abs(v - cv + 0.5)
        pinta(C, f, d <= 5, "oroSol", -2)
    for k in range(7):                                                # estrellas chicas
        cu, cv = int(r.integers(8, 120)), int(r.integers(8, 120))
        pinta(C, f, rect(N(), cu - 1, cv, 3, 1) | rect(N(), cu, cv - 1, 1, 3), "oroSol", -1)
    if signo:
        d = np.abs(u - 31.5) + np.abs(v - 95.5)
        pinta(C, f, ((d <= 20) & (d > 16)) | ((d <= 10) & (d > 6)) | (d <= 2), "oroSol", -2)
    for k in range(2):
        C.grieta(f, int(r.integers(10, 118)), int(r.integers(10, 118)), float(r.uniform(-1, 1)), float(r.uniform(-1, 1)), 34, sem + k)
    return L


def piso_cielo(carpeta="sal"):
    for nombre, L in (("JefeDiosLosaA", losa(401)), ("JefeDiosLosaB", losa(402)), ("JefeDiosLosaC", losa(403, True))):
        M = Modelo(nombre, E)
        M.pieza(nombre, "", (0, 0, 0), L)
        M.exportar(carpeta)


def hacer(carpeta="sal"):
    M = Modelo("JefeDios", E)

    def cuerpo(nombre, padre, art, L, **mas):
        M.pieza(nombre, padre, (art[0], art[1] + BAJA, art[2]), L, en=(0, BAJA, 0), **mas)

    cuerpo("Torso", "", (0, 100, 0), torso().L, fase=1)
    cuerpo("NocheTorso", "Torso", (0, 100, 0), torso(True).L, fase=2)
    cuerpo("Nucleo", "Torso", (0, YN, -2), nucleo().L)
    cuerpo("Cabeza", "Torso", (0, 152, ZC), cabeza().L, fase=1)
    cuerpo("NocheCabeza", "Cabeza", (0, 152, ZC), cabeza(True).L, fase=2)
    cuerpo("Mascara", "Cabeza", (0, 180, -40), mascara().L, fase=1)
    Ar = arete()
    cuerpo("AreteD", "Cabeza", (40, 171, -43), Ar.L)
    cuerpo("AreteI", "Cabeza", (-40, 171, -43), Ar.L, espejo=True)
    A, B, H = disco()
    M.pieza("Disco", "Torso", (0, YD, 38), H.L)
    M.pieza("AnilloMedio", "Disco", (0, YD, 39), B.L)
    M.pieza("LunaD", "Disco", (0, YD, 37), A.L, 1)
    M.pieza("LunaI", "Disco", (0, YD, 37), A.L, 2)
    nombres = ("Regazo", "MantoMedio", "MantoBajo")
    for k, (F, Fn) in enumerate(zip(falda(), falda(True))):
        cuerpo(nombres[k], "Torso" if k == 0 else nombres[k - 1], (0, 86 - 18 * k, 0), F.L, fase=1)
        cuerpo("Noche" + nombres[k], nombres[k], (0, 86 - 18 * k, 0), Fn.L, fase=2)
    P1, P2 = peldano(30, 81), peldano(22, 82)
    M.pieza("Peldano1", "MantoBajo", (0, 12, -82), P1.L, en=(0, 12, -82), giro=(0, 6, 0))
    M.pieza("Peldano2", "MantoBajo", (0, 8, -92), P2.L, en=(3, 8, -92), giro=(0, -9, 3))
    M.pieza("Peldano3", "MantoBajo", (0, 4, -102), P2.L, en=(-4, 4, -102), giro=(4, 14, -4))
    lz = {"A": mano("A"), "B": mano("B")}
    ln = {"A": mano("A", True), "B": mano("B", True)}
    for n, (q, s, c, g) in MANOS.items():
        M.pieza(n, "", c, lz[q].L, espejo=s < 0, en=c, giro=g)
    for n, (q, s, c, g) in MANOS.items():
        c2 = lugar_sombra(c, s)
        M.pieza(n.replace("Mano", "Sombra"), "", c2, ln[q].L, espejo=s < 0, en=c2, giro=g, fase=2)
    for k, (n, (O, G)) in enumerate(reliquias().items()):
        c = lugar_reliquia(k)
        g = (0, float(-(ANG0 + 60 * k)), 0)
        M.pieza("Reliquia" + n, "", c, O.L, en=c, giro=g)
        M.pieza("Brillo" + n, "Reliquia" + n, c, G, en=c, giro=g, fase=2)
    ficha = M.exportar(carpeta)
    print(f"  área de textura usada: {M.area / (M.W * M.H):.0%}")
    return ficha


if __name__ == "__main__":
    piso_cielo(sys.argv[1] if len(sys.argv) > 1 else "sal")
    f = hacer(sys.argv[1] if len(sys.argv) > 1 else "sal")
    for z in sorted(f["piezas"], key=lambda z: -z["triangulos"])[:16]:
        print(f"  {z['nombre']:16s} {z['triangulos']:6d}")
