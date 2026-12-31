# Estampas: los efectos GRANDES a todo color. Cada una es una hoja de 4×4 cuadros en pixeles gordos, con contorno oscuro y una escala de tonos
# que cambia de color (blanco → amarillo → naranja → rojo → vino), como el pixel art de verdad. En el juego se ven de frente a la cámara y
# TAPAN lo de atrás: por eso se leen igual sobre el pasto de día que de noche.
# Los otros dibujos (`efectos*.py`) van en grises y el juego los tiñe; éstos no: su color es el de aquí.
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAL = os.path.join(AQUI, "imagenes")
REG = {}  # nombre -> dict(fn, modo, nota, n, amplia)


def C(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# De lo más caliente a lo más hondo: 0 núcleo, 1 claro, 2 medio, 3 vivo, 4 hondo, 5 oscuro, 6 contorno.
ESCALAS = {
    "Fuego": "FFFDE6 FFE96E FFB327 FF6B12 DB2A0C 86101A 2C0712",
    "Humo": "C98A6A 9A5A4C 74403F 553034 3B2129 271620 150B14",
    "Hielo": "FFFFFF D4FBFF 8CEBFF 3FC1FF 1F7BEB 163FA6 0A174A",
    "Rayo": "FFFFFF E6E2FF AFA8FF 7466FF 4A32E0 2A1890 110A3E",
    "Trueno": "FFFFFF FFF6B8 FFE15A FFB81F E07A12 7F3A14 2A130C",
    "Runas": "FFFBE0 FFE884 FFC23C FF8E1C CC5410 70290E 2B1008",
    "Turquesa": "F0FFFB A8FFF0 4DF7DC 16CDB6 0B8C8A 0A4F5A 052830",
    "Maldicion": "FBFFD8 DAFF76 92F73E 3FCF38 1A8E40 0E4E36 062520",
    "Sombra": "F8EAFF D79CFF A34BFF 6A17E0 3E0B98 200757 0B0322",
    "Cosmos": "FFFFFF CFF8FF 74E4FF 419DFF 7B4DFF BE38DC 2E0F5C",
    "Espada": "FFFDEE FFEBA4 FFC64C FF8C2A E44A18 8E2014 330A0D",
    "Lanza": "FFFBE4 FFE384 FFB43C C08EFF 8A50F4 4826B2 190C50",
    "Martillo": "FFF6D0 FFD066 FF9832 EB5C1A A03C1C 5E2F26 261410",
    "Alba": "FFFFFF FFF6CA FFE080 FFB64E FF8262 C64C7E 4C1C52",
    "Arco": "FFFFF2 FFF2A6 FFD44A FFAA20 32D4DA 118494 073842",
    "Guadana": "FFF2FF F3B8FF CC6CFF 9E32EE DA227E 62125C 1E0628",
    "Dragon": "F2FFF8 AAFFE0 42F7B9 14CD90 1698CC 115493 071E3E",
    "Dagas": "FFFDE8 C8FFE6 5CF5DA 1FD2BE 0D8F96 0A5164 062432",
    "Oro": "FFFFF0 FFF0A6 FFD255 F2A028 B4641A 6A3418 2A130C",
    "Marea": "FFFFFF E0FFF6 8CEEE6 34C4DE 1C86D6 14509E 0B2050",
    "Coral": "FFF6EE FFD6C4 FFA08C F0686C BC3E5A 74284C 2C1026",
    "Punos": "FFFFFF E0EFFF A6CAFF 6A98EC 3C60B0 24387A 0E173C",
    "Granito": "DCE6F4 B4C8E6 7FA4DC 587AB4 34508A 243560 18233F",
    "Jungla": "FBFFE2 DDF7A0 9CE35C 4FB648 20794A 0F4C42 06262A",
    "Flor": "FFFFFF FFE2F0 FF9FCD FF4FA3 CC227E 7A1560 2A0A2C",
    "Cadenas": "FFFFFF E4EAF8 B2BCD8 7A86AC 4A5478 28304E 10142A",
    "Carmin": "FFF4F0 FFC8CE FF8098 FF3E62 C61C48 761038 26081E",
    "Tiempo": "FFFCF2 FFE9CE FFCBA2 F79A78 C96660 7C3C58 2A1836",
    "Hora": "FFFFFF E6E4FF BAB6FF 8682F6 5450C6 302C86 141240",
    "Tridente": "FFFFFF E6F0FF BCD0F4 869EDA 5064AC 2B3674 111634",
    "Abisal": "F0FCFF B4E6FA 62B8E6 2A82C0 175892 0E3560 081A34",
    "Serpiente": "FBFFF0 CFF8E4 7FEAD8 34CFD6 1A93B8 155A88 0C2648",
    "Plumon": "FFFBEA FFE3C2 FFB58C FF7E6C D8486A 862F66 2E1642",
    "Viento": "FFFFFF FFF9E6 F6E8C4 DCD0B4 9FB0B4 5E7C90 243A52",
    "Piedra": "F2E6CE D9C4A0 B79C78 927658 6C5344 4A3734 241A1C",
}
ESCALAS = {k: [C(x) for x in v.split()] for k, v in ESCALAS.items()}
assert all(len(v) == 7 for v in ESCALAS.values())


def estampa(nombre, modo="una", nota="", n=64, amplia=4):
    """modo: 'una' (pasa una vez, 16 cuadros), 'ciclo' (da vueltas, 16 cuadros) o 'fija' (un solo dibujo).
    n: pixeles gordos por lado de cada cuadro. amplia: cuánto crece cada pixel (n·amplia·4 = lado de la hoja: 1024 o 512).
    La función recibe (L, i, t): el lienzo, el número de cuadro y el tiempo de 0 a 1 (en 'ciclo', el 1 es otra vez el 0)."""
    def deco(fn):
        REG[nombre] = dict(fn=fn, modo=modo, nota=nota, n=n, amplia=amplia)
        return fn
    return deco


# ---------------------------------------------------------------- lienzo
class Lienzo:
    """X: del centro a los lados; Y: del piso (0) hacia arriba. tono: -1 vacío, 0..6 en su escala; cual: qué escala usa cada pixel."""
    def __init__(self, n=64):
        self.n = n
        Y, X = np.mgrid[0:n, 0:n].astype(float)
        self.X, self.Y = X + 0.5 - n / 2, n - Y - 0.5
        self.tono = np.full((n, n), -1, int)
        self.cual = np.zeros((n, n), int)
        self.nombres = []

    def _id(self, escala):
        if escala not in self.nombres:
            self.nombres.append(escala)
        return self.nombres.index(escala)

    def pon(self, donde, tono, escala):
        t = np.broadcast_to(np.asarray(tono, float), (self.n, self.n))
        self.tono[donde] = np.clip(np.rint(t[donde]), 0, 6).astype(int)
        self.cual[donde] = self._id(escala)

    def quita(self, donde):
        self.tono[donde] = -1

    def contorno(self, escala, tono=6, esquinas=False):
        """Un pixel de orilla alrededor de todo lo pintado: es lo que lo despega del fondo."""
        lleno = self.tono >= 0
        v = np.zeros_like(lleno)
        v[1:] |= lleno[:-1]
        v[:-1] |= lleno[1:]
        v[:, 1:] |= lleno[:, :-1]
        v[:, :-1] |= lleno[:, 1:]
        if esquinas:
            v[1:, 1:] |= lleno[:-1, :-1]
            v[:-1, :-1] |= lleno[1:, 1:]
            v[1:, :-1] |= lleno[:-1, 1:]
            v[:-1, 1:] |= lleno[1:, :-1]
        self.pon(v & ~lleno, tono, escala)

    def limpia(self, minimo=3):
        """Borra los pixeles sueltos (menos de `minimo` llenos en su 3×3, contándolo a él)."""
        lleno = (self.tono >= 0).astype(int)
        s = np.zeros_like(lleno)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                s += np.roll(np.roll(lleno, dy, 0), dx, 1)
        self.quita((lleno == 1) & (s < minimo))

    def imagen(self):
        a = np.zeros((self.n, self.n, 4), np.uint8)
        for i, e in enumerate(self.nombres):
            for t in range(7):
                m = (self.tono == t) & (self.cual == i)
                a[m] = (*ESCALAS[e][t], 255)
        return a


# ---------------------------------------------------------------- pinceles
_T = np.random.RandomState(11).rand(128, 128)


def migajas(L, borde, ancho, tono, escala, sem=0, cubo=2):
    """La orilla de una mancha del piso que se deshace en migajas: pedacitos sueltos de `cubo` pixeles, en grupos y cada vez más ralos hacia
    afuera. `borde` = qué tan adentro queda cada pixel (0 = la orilla de afuera); a `ancho` ya es macizo. (En tablero, uno sí y uno no, sobre
    la nieve parecía bandera de carreras.)"""
    g = np.random.RandomState(100 + sem)
    n = -(-L.n // cubo)
    crece = lambda q: q.repeat(cubo, 0).repeat(cubo, 1)[:L.n, :L.n]
    v, u = np.mgrid[0:n, 0:n]
    azar = crece(0.5 * g.uniform(size=(n, n)) + 0.5 * ruido(u * 0.55, v * 0.55, sem + 3))
    k = np.clip(crece(np.broadcast_to(borde, (L.n, L.n))[cubo // 2::cubo, cubo // 2::cubo]) / ancho, 0, 1)
    L.pon((k > 0) & (azar < 0.14 + 0.72 * k), tono, escala)


def ruido(u, v, sem=0):
    u, v = np.asarray(u, float) + sem * 17.3, np.asarray(v, float) + sem * 9.1
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    a, b = u - i, v - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    g = lambda p, q: _T[p % 128, q % 128]
    return (g(i, j) * (1 - a) + g(i + 1, j) * a) * (1 - b) + (g(i, j + 1) * (1 - a) + g(i + 1, j + 1) * a) * b


def suave(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bola(L, x, y, r, tono, escala, luz=(-0.45, 0.8), volumen=1.6, hueco=0.0, aplasta=1.0):
    """Una bocanada con volumen: más clara de donde le da la luz, más oscura por debajo. hueco 0..1: se vacía hasta quedar en media luna."""
    if r < 0.7:
        return
    dx, dy = (L.X - x) / r, (L.Y - y) / (r * aplasta)
    d2 = dx * dx + dy * dy
    donde = d2 <= 1
    if hueco > 0:
        hx, hy = (L.X - x - luz[0] * r * 0.35 * hueco) / r, (L.Y - y + r * 0.45 * hueco) / r
        donde &= (hx * hx + hy * hy) > (hueco * 1.02) ** 2
    s = dx * luz[0] + dy * luz[1] + np.sqrt(np.clip(1 - d2, 0, 1)) * 0.55
    L.pon(donde, tono + 0.55 - s * volumen, escala)


def estrella(L, x, y, largo, ancho, puntas, giro, tono, escala, desigual=0.0):
    """Estrella de puntas afiladas (el golpe de luz). desigual: cuánto más cortas son las puntas impares."""
    dx, dy = L.X - x, L.Y - y
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx) - giro
    s = 2 * np.pi / puntas
    k = np.floor(a / s + 0.5)
    b = a - k * s
    l = largo * (1 - desigual * (np.mod(k, 2) != 0))
    u, v = r * np.cos(b), np.abs(r * np.sin(b))
    L.pon((u >= 0) & (u <= l) & (v <= ancho * (1 - u / np.maximum(l, 1e-6))), tono, escala)


def disco(L, x, y, r, tono, escala, r0=0.0, aplasta=1.0):
    d = np.hypot(L.X - x, (L.Y - y) / aplasta)
    L.pon((d <= r) & (d >= r0), tono, escala)


def cuadro(L, x, y, lado, tono, escala):
    L.pon((np.abs(L.X - x) <= lado / 2) & (np.abs(L.Y - y) <= lado / 2), tono, escala)


def pico(L, x, y, a, desde, hasta, ancho, tono, escala, onda=0.0, sem=0.0):
    """Un pico que sale de (x, y) en el ángulo a, entre esas dos distancias; afilado de los dos lados."""
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    if onda:
        v = v + onda * np.sin(np.hypot(dx, dy) * 0.42 + sem)
    q = np.clip((u - desde) / max(hasta - desde, 1e-3), 0, 1)
    L.pon((u >= desde) & (u <= hasta) & (np.abs(v) <= ancho * np.sqrt(np.clip(4 * q * (1 - q), 0, 1)) * (1.15 - 0.5 * q)), tono, escala)


def brasas(L, t, sem, n, abre, escala, x0=0.0, y0=0.0, cae=16, desde=0.08):
    """Cuadritos encendidos que salen volando, se enfrían y caen (cae negativo = suben)."""
    r = np.random.RandomState(sem)
    for _ in range(n):
        a, v, nace, vive = r.uniform(0, 2 * np.pi), abre * r.uniform(0.6, 1.15), r.uniform(0, 0.15), r.uniform(0.5, 0.85)
        k = (t - desde - nace) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2.2
        cuadro(L, x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k, 3.2 if k < 0.35 else 2.0 if k < 0.75 else 1.2,
               0 if k < 0.3 else 1 if k < 0.55 else 2 if k < 0.8 else 3, escala)


def lengua(L, t, x, base, alto, ancho, sem, veces=1.0):
    """Una lengua de fuego de pie: calor 0..1 (más de 0 = hay llama). Se mece y se afila hacia arriba; con `veces` entero, `t` da la vuelta en 1."""
    v = (L.Y - base) / alto
    w = np.clip(v, 0, 1)
    mece = np.sin((w * 1.5 - t * veces) * 2 * np.pi + sem) * (0.10 + 0.32 * w) * ancho
    perfil = np.sqrt(np.clip(w * 7, 0, 1)) * (1 - w) ** 0.75
    muerde = 0.30 * np.sin((w * 3.1 - t * 2 * veces) * 2 * np.pi + sem * 2.7 + np.sign(L.X - x) * 1.1) * w
    u = np.abs(L.X - x - mece) / np.maximum(ancho * perfil * (1 + muerde), 1e-3)
    return np.where((v >= 0) & (v <= 1), (1 - u) * (1 - 0.35 * w), -1)


def tono_llama(L, h, escala, cortes=(0.0, 0.16, 0.34, 0.52, 0.72)):
    for c, tono in zip(cortes, (4, 3, 2, 1, 0)):
        L.pon(h > c, tono, escala)


def linea(L, a, b, w0, w1, tono, escala):
    """Un trazo recto de a a b que cambia de grueso."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    v = b - a
    u = np.clip(((L.X - a[0]) * v[0] + (L.Y - a[1]) * v[1]) / max(v @ v, 1e-6), 0, 1)
    L.pon(np.hypot(L.X - a[0] - u * v[0], L.Y - a[1] - u * v[1]) < w0 + (w1 - w0) * u, tono, escala)


def quebrado(a, b, n, desvio, sem):
    """Los puntos de un rayo de a a b: n quiebres, cada uno desviado a un lado."""
    r = np.random.RandomState(sem)
    a, b = np.asarray(a, float), np.asarray(b, float)
    v = b - a
    lado = np.array([-v[1], v[0]]) / max(np.hypot(*v), 1e-6)
    s = np.sort((np.arange(1, n + 1) + r.uniform(-0.3, 0.3, n)) / (n + 1))
    return [a] + [a + v * q + lado * r.uniform(0.35, 1) * desvio * (-1 if j % 2 else 1) for j, q in enumerate(s)] + [b]


def tira(L, puntos, anchos, tono, escala):
    """Una tira quebrada de esquinas filosas: un ancho (de la mitad) por punto; 0 = termina en punta."""
    p = [np.asarray(q, float) for q in puntos]
    n = len(p)
    u = []
    for j in range(n - 1):
        v = p[j + 1] - p[j]
        u.append(v / max(np.hypot(*v), 1e-6))
    m = []
    for j in range(n):
        a, b = u[max(j - 1, 0)], u[min(j, n - 2)]
        s = np.array([-(a + b)[1], (a + b)[0]])
        s = s / max(np.hypot(*s), 1e-6)
        m.append(s * anchos[j] / max(0.5, abs(s @ np.array([-a[1], a[0]]))))
    si = np.zeros(L.X.shape, bool)
    for j in range(n - 1):
        c = (p[j] + m[j], p[j + 1] + m[j + 1], p[j + 1] - m[j + 1], p[j] - m[j])
        xs, ys = [q[0] for q in c], [q[1] for q in c]
        caja = (L.X >= min(xs) - 1) & (L.X <= max(xs) + 1) & (L.Y >= min(ys) - 1) & (L.Y <= max(ys) + 1)
        if not caja.any():
            continue
        x, y = L.X[caja], L.Y[caja]
        k = np.zeros(x.shape, bool)
        for tri in ((c[0], c[1], c[2]), (c[0], c[2], c[3])):
            g = [(tri[(q + 1) % 3][0] - tri[q][0]) * (y - tri[q][1]) - (tri[(q + 1) % 3][1] - tri[q][1]) * (x - tri[q][0]) for q in range(3)]
            k |= ((g[0] >= 0) & (g[1] >= 0) & (g[2] >= 0)) | ((g[0] <= 0) & (g[1] <= 0) & (g[2] <= 0))
        si[caja] |= k
    L.pon(si, tono, escala)


def rayo(L, puntos, ancho, escala, afila=0.35, tonos=(3, 1, 0)):
    """Un rayo por esos puntos: orilla de color, corazón blanco. afila: qué tan delgado termina (1 = igual)."""
    n = len(puntos) - 1
    for g, tono in zip((1.0, 0.66, 0.36), tonos):
        for j in range(n):
            w = [ancho * g * (1 - (1 - afila) * q / n) for q in (j, j + 1)]
            linea(L, puntos[j], puntos[j + 1], w[0], w[1], tono, escala)


def cristal(L, x, y, ang, largo, ancho, escala, tonos=(0, 1, 3, 4), hombro=0.7):
    """Un cristal tallado que crece desde (x, y) hacia `ang`: cara clara, cara media, cara honda y su filo. Se apoya en (x, y)."""
    dx, dy = L.X - x, L.Y - y
    u, v = (dx * np.cos(ang) + dy * np.sin(ang)) / max(largo, 1e-3), (-dx * np.sin(ang) + dy * np.cos(ang)) / max(ancho, 1e-3)
    if np.cos(ang) > 0:
        v = -v  # la luz le da siempre por la izquierda
    w = np.where(u < hombro, 0.72 + 0.28 * u / hombro, np.clip((1 - u) / (1 - hombro), 0, 1))
    si = (u >= 0) & (u <= 1) & (np.abs(v) <= w)
    L.pon(si, tonos[2], escala)
    L.pon(si & (v > -0.12 * w), tonos[1], escala)
    L.pon(si & (v < -0.62 * w), tonos[3], escala)
    L.pon(si & (np.abs(v - 0.30 * w) < max(0.13, 0.6 / max(ancho, 1e-3))) & (u > 0.12), tonos[0], escala)


SIGNOS = [  # los símbolos de las ruinas, en 7×7 (sencillos a propósito: girados en el sello no deben parecer otra cosa; nada de cruces dentro de un aro)
    "1000000110000010100001001000100010010000101111111", "0001000001010001000101001001010001000101000001000",
    "0001000010001000111001011101001110001000100001000", "0111110001010001000101000001101110101000100011100",
    "0001000001010001000101000001111111100000001111111", "1000001010001000101000010100001010001000101000001",
    "0010001010101010001000000000001000101010101000100", "0011100011111011000111101011110101111010111111111",
]
SIGNOS = [np.array([int(c) for c in s]).reshape(7, 7)[::-1] for s in SIGNOS]


def signo(L, x, y, cual, lado, tono, escala):
    """Un símbolo de las ruinas centrado en (x, y); `lado` = lo que mide entero (múltiplos de 7 salen parejos)."""
    k = lado / 7
    i, j = np.floor((L.X - x) / k + 3.5).astype(int), np.floor((L.Y - y) / k + 3.5).astype(int)
    si = (i >= 0) & (i < 7) & (j >= 0) & (j < 7)
    L.pon(si & (SIGNOS[cual % len(SIGNOS)][np.clip(j, 0, 6), np.clip(i, 0, 6)] == 1), tono, escala)


def bocanadas(sem, n, abre, radio):
    """Reparte n bocanadas alrededor del centro: a dónde llegan, tamaño, cuándo nacen y cuánto viven."""
    r = np.random.RandomState(sem)
    a = (np.arange(n) + r.uniform(-0.35, 0.35, n)) / n * 2 * np.pi
    lejos = abre * np.sqrt(r.uniform(0.05, 1, n))
    return [dict(x=np.cos(q) * l, y=np.sin(q) * l, r=radio * r.uniform(0.7, 1.25), nace=r.uniform(0, 0.13), vive=r.uniform(0.62, 0.95),
                 z=r.uniform(), sube=r.uniform(2, 9)) for q, l in zip(a, lejos)]


def humo(L, t, sem, y0, capas, n=6, radio=5.6, abre=8.0, sube=4.0):
    """Una bocanada suelta: se hincha en gajos, se abre por en medio como rosca y se deshace. capas = [(hasta qué edad, escala, tono al
    empezar, tono al acabar), …]. Cada familia usa su `sem`: así no salen todas con la misma silueta."""
    g = np.random.RandomState(sem)
    a0, k = g.uniform(0, 2 * np.pi), min(1.0, t * 1.06)
    s = 1 - (1 - k) ** 2.4
    gajos = sorted((g.uniform(), a0 + (j + g.uniform(-0.28, 0.28)) / n * 2 * np.pi, g.uniform(0.82, 1.12), g.uniform(0.72, 1.28), g.uniform(-0.12, 0.12)) for j in range(n))
    medio = (0.5, 0.0, 0.0, 1.12, 0.45)  # el de en medio se apaga primero
    for _, a, l, w, d in [*gajos[:n // 2], medio, *gajos[n // 2:]]:
        e = float(np.clip(k * (1 + d), 0, 0.999))
        r = radio * w * (0.62 + 0.5 * suave(0, 0.28, e)) * (1 - 0.95 * suave(0.55, 1.0, e))
        lejos = abre * l * (0.18 + 0.92 * s)
        antes = 0.0
        for hasta, esc, t0, t1 in capas:
            if e <= hasta or hasta >= 1:
                bola(L, np.cos(a) * lejos, y0 + np.sin(a) * lejos * 0.9 + sube * k * k, r, t0 + (t1 - t0) * (e - antes) / (hasta - antes), esc, volumen=1.5, hueco=0.0 if e < 0.52 else 0.58 + 0.40 * suave(0.52, 0.95, e))
                break
            antes = hasta


def fogonazo(L, i, x0, y0, escala, k=1.0, puntas=8):
    """Los dos primeros cuadros de todo golpe: la estrella blanca."""
    g = (13, 21)[i] * k
    estrella(L, x0, y0, g + 10 * k, g * 0.36, puntas, 0.2, 3, escala, 0.35)
    disco(L, x0, y0, g * 0.74, 2, escala)
    estrella(L, x0, y0, g + 6 * k, g * 0.24, puntas, 0.2, 0, escala, 0.35)
    disco(L, x0, y0, g * 0.58, 0, escala)
    L.contorno(escala, 4)


def medialuna(L, t, orilla, grueso=0.50, come=7):
    """El tajo que barre de izquierda a derecha por enfrente, visto por la espalda (lo que espera `E.tajo`; el cuerpo queda en el hueco).
    `orilla(atras, t)` 0..1 dice qué tanto se asoma el dibujo hacia afuera en cada parte: lenguas, picos, rayos… Devuelve
    si = dónde hay tajo · d = 0 en el filo de adentro, 1 en la orilla de afuera · s = 0 en la cola, 1 en la cabeza · u = por dónde va
    del barrido · punta(q) = el lugar (x, y) de la parte q (0..1) del barrido · cabeza = hasta dónde ha llegado."""
    ex, ey = L.X / 22.5, (L.Y - 24) / 17.5
    rho, ang = np.hypot(ex, ey), np.degrees(np.arctan2(ey, ex))
    ang = np.where(ang < -90, ang + 360, ang)
    u = (204 - ang) / 228
    cabeza, cola = -0.05 + 1.1 * suave(-0.02, 0.24, t), -0.1 + 1.0 * suave(0.14, 1.12, t) ** 1.15
    s = np.clip((u - cola) / max(cabeza - cola, 1e-3), 0, 1)
    gordo = grueso * np.sin(np.pi * s) ** 0.62 * np.clip((1 - s) * 9, 0, 1) ** 0.5 * (1 - 0.45 * suave(0.45, 1, t))
    atras = u + 0.16 * np.clip(rho - 1, 0, 1)  # lo de afuera se queda un poco atrás
    dentro, fuera = 1 - gordo * 0.80, 1 + gordo * 0.12 + (0.10 + 0.36 * orilla(atras, t)) * np.sin(np.pi * s) ** 0.55
    d = (rho - dentro) / np.maximum(fuera - dentro, 1e-3)
    si = (u > cola) & (u < cabeza) & (d > 0) & (d < 1) & (gordo > 0.02)
    if come:
        si &= ruido(L.X * 0.17, L.Y * 0.17 - t * 5, come) > suave(0.5, 1.05, t) * 0.95 - 0.02  # se deshace al final

    def punta(q, f=1.0):
        a = np.radians(204 - 228 * q)
        return 22.5 * np.cos(a) * f, 24 + 17.5 * np.sin(a) * f
    return dict(si=si, d=d, s=s, u=u, punta=punta, cabeza=min(cabeza, 1.0))


def aro_que_corre(L, i, ancho=20.0):
    """El aro del piso (n=128, visto desde arriba): r y a de cada pixel, k = qué tan abierto va (0..1), fuera = su radio y su ancho de ahora."""
    x, y = L.X, L.Y - L.n / 2
    k = 1 - (1 - min(1, (i + 1) / 15)) ** 2.3
    return np.hypot(x, y), np.arctan2(y, x), k, 10 + 47 * k, ancho * (1 - 0.88 * i / 15) + 1.5


def en_pedazos(L, antes, f, x0, y0, sem, n=34, lejos=20, cae=16):
    """Lo ya pintado (`antes` = (tono, cual)) se quiebra: cada pedazo sale por su lado, cae y se achica. f de 0 a 1."""
    tono, cual = antes
    r = np.random.RandomState(sem)
    lleno = np.argwhere(tono >= 0)
    if len(lleno) == 0:
        return
    cen = lleno[r.choice(len(lleno), min(n, len(lleno)), replace=False)].astype(float)
    de = np.argmin(((lleno[:, None, :] - cen[None]) ** 2).sum(2), 1)
    for j, c in enumerate(cen):
        p = lleno[de == j]
        x, y = c[1] + 0.5 - L.n / 2 - x0, L.n - c[0] - 0.5 - y0
        m = max(np.hypot(x, y), 1)
        v = lejos * r.uniform(0.6, 1.3)
        dx, dy = x / m * v * f + r.uniform(-3, 3) * f, y / m * v * f + 5 * f - cae * f * f
        radio = (np.hypot(*(p - c).T).max() + 0.6) * (1 - f) ** 0.6
        for fila, col in p[np.hypot(*(p - c).T) <= radio]:
            q, s = int(round(fila - dy)), int(round(col + dx))
            if 0 <= q < L.n and 0 <= s < L.n:
                L.tono[q, s] = min(5, tono[fila, col] + (1 if f > 0.6 else 0))
                L.cual[q, s] = cual[fila, col]


# ---------------------------------------------------------------- guardar y revisar
def cuadros(nombre):
    d = REG[nombre]
    lista = []
    for i in range(1 if d["modo"] == "fija" else 16):
        L = Lienzo(d["n"])
        d["fn"](L, i, i / 15 if d["modo"] == "una" else i / 16)
        lista.append(L)
    return lista


def hace(nombre):
    d = REG[nombre]
    lado = d["n"] * d["amplia"]
    cs = [x.imagen() for x in cuadros(nombre)]
    v = 1 if d["modo"] == "fija" else 4
    o = np.zeros((lado * v, lado * v, 4), np.uint8)
    for i, c in enumerate(cs):
        c[0], c[-1], c[:, 0], c[:, -1] = 0, 0, 0, 0  # que no se asome el cuadro vecino
        o[i // v * lado:(i // v + 1) * lado, i % v * lado:(i % v + 1) * lado] = c.repeat(d["amplia"], 0).repeat(d["amplia"], 1)
    # debajo de lo transparente va el color de la orilla: así no sale con un filo de otro color cuando el juego la suaviza
    vacio, lleno = o[..., 3] == 0, o[..., 3] > 0
    if lleno.any():
        usados, cuantos = np.unique(o[lleno][:, :3], axis=0, return_counts=True)
        o[vacio, :3] = usados[np.argmin(usados.astype(int).sum(1))]
    os.makedirs(SAL, exist_ok=True)
    Image.fromarray(o, "RGBA").save(os.path.join(SAL, nombre + ".png"), optimize=True)


def revisa(nombres, salida, fondo=((110, 150, 60), (18, 22, 40)), k=1.5):
    """Hoja para revisar: cada estampa sobre pasto de día y sobre noche."""
    filas, ancho = [], 0
    for n in nombres:
        cs = [x.imagen() for x in cuadros(n)]
        m = max(1, 64 // REG[n]["n"]) if REG[n]["modo"] != "fija" else 1
        cs = [c.repeat(m, 0).repeat(m, 1) for c in cs]
        for f in fondo:
            fila = np.zeros((cs[0].shape[0], cs[0].shape[1] * len(cs), 3), np.uint8) + np.array(f, np.uint8)
            for i, c in enumerate(cs):
                z = fila[:, i * c.shape[1]:(i + 1) * c.shape[1]]
                d = c[..., 3] > 0
                z[d] = c[..., :3][d]
            filas.append(fila)
            ancho = max(ancho, fila.shape[1])
    o = np.concatenate([np.pad(f, ((0, 0), (0, ancho - f.shape[1]), (0, 0))) for f in filas], 0)
    Image.fromarray(o).resize((int(o.shape[1] * k), int(o.shape[0] * k)), Image.NEAREST).save(salida, quality=90)
