"""Taller de pixel art en 3D: esculpe con cubitos, los pinta con pocos tonos y los convierte en mallas ligeras para Roblox.

Ejes de Roblox: +X = derecha del personaje, +Y = arriba, el frente mira a −Z. Un cubito = 1/ESCALA de stud = 1 pixel de la textura.
Cada Lienzo es una rejilla con material, tono y número de pieza; `Modelo` junta varias, reparte los colores en una sola imagen y
escribe el .glb (con sus ejes: −x, y, −z) y el .json que lee el juego.
"""
import hashlib
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

AIRE = 0
LADOS = {"der": (0, 1), "izq": (0, -1), "arriba": (1, 1), "abajo": (1, -1), "atras": (2, 1), "frente": (2, -1)}


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Material:
    """tonos de oscuro a claro; `base` = cuál es el normal; metal/rugoso para el brillo; luz = color neón (malla aparte)."""
    def __init__(self, tonos=None, base=4, metal=0.0, rugoso=0.92, ruido=1.0, filo=1.0, luz=None, derrame=2, fuerza=0.4):
        self.tonos = np.array([rgb(t) for t in (tonos or [luz])], np.uint8)
        self.base, self.metal, self.rugoso, self.ruido, self.filo = base, metal, rugoso, ruido, filo
        self.luz, self.derrame, self.fuerza = luz, derrame, fuerza


MATERIALES = {
    "piedra": Material(["#2B1A0C", "#452D17", "#634727", "#82633B", "#9C7C4F", "#B3925F", "#C4A46E", "#D3B680", "#E4CC9A", "#F7E8BF"], 5),
    "piedraOscura": Material(["#150E0A", "#221812", "#33251A", "#463424", "#594430", "#6D553D", "#826849", "#967B58"], 3),
    "oro": Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.25, 0.45, 0.5, 1.1),
    "musgo": Material(["#17260A", "#26400F", "#3A5C15", "#50781B", "#689722", "#86B52F", "#AAD046", "#CDE872"], 3, ruido=0.5, filo=0.6),
    "brasaRoca": Material(["#2A0C06", "#4E1207", "#841A08", "#C02A0A", "#EC4A0E", "#FF7F1A", "#FFC03A"], 2),
    "turquesa": Material(luz="#17F2D4", derrame=2, fuerza=0.42),
    "blanco": Material(luz="#FFF6D2", derrame=1, fuerza=0.3),
    "amarillo": Material(luz="#FFD34A", derrame=3, fuerza=0.4),
    "naranja": Material(luz="#FF9A1C", derrame=4, fuerza=0.42),
    "brasa": Material(luz="#FF3A10", derrame=2, fuerza=0.5),
    "brasaClara": Material(luz="#FFB02E", derrame=1, fuerza=0.4),
}
NOMBRES = [None] + list(MATERIALES)
NUM = {n: i for i, n in enumerate(NOMBRES) if n}


def material(nombre, m):
    """Agrega (o cambia) un material para este modelo."""
    if nombre not in NUM:
        NOMBRES.append(nombre)
        NUM[nombre] = len(NOMBRES) - 1
    MATERIALES[nombre] = m


# ───────────── dibujos planos (matrices de sí/no, [v][u], v hacia abajo) ─────────────
def hoja(ancho, alto):
    return np.zeros((alto, ancho), bool)


def rect(M, u, v, w, h, si=True):
    u, v = int(round(u)), int(round(v))
    M[max(0, v):max(0, v + int(h)), max(0, u):max(0, u + int(w))] = si
    return M


def marco(M, u, v, w, h, g):
    rect(M, u, v, w, g), rect(M, u, v + h - g, w, g), rect(M, u, v, g, h), rect(M, u + w - g, v, g, h)
    return M


def trazo(M, puntos, g):
    """Línea quebrada de grosor g por puntos (sólo horizontales y verticales)."""
    for (a, b), (c, d) in zip(puntos, puntos[1:]):
        rect(M, min(a, c), min(b, d), abs(c - a) + g, abs(d - b) + g)
    return M


def espiral(M, u, v, n, g=3, giro=0, espejo=False):
    """Greca cuadrada de n×n que entra girando hacia el centro."""
    P = hoja(n, n)
    e, k = n - g, 2 * g
    trazo(P, [(0, e), (0, 0), (e, 0), (e, e), (k, e), (k, k), (e - k, k), (e - k, e - k)], g)
    P = np.rot90(P, giro)
    if espejo:
        P = P[:, ::-1]
    M[v:v + n, u:u + n] |= P
    return M


def cuadros(M, u, v, n, g=3, punto=True):
    """Cuadros uno dentro de otro con un punto en medio."""
    marco(M, u, v, n, n, g)
    k = 2 * g
    if n - 2 * k > 2 * g:
        marco(M, u + k, v + k, n - 2 * k, n - 2 * k, max(2, g - 1))
    if punto:
        c = max(2, g - (n % 2 == 0) * 0)
        rect(M, u + (n - c) // 2, v + (n - c) // 2, c, c)
    return M


def rombo(M, cu, cv, r, g=3, medio=None):
    """Rombo de escalones. medio: "arriba" o "abajo" deja sólo esa mitad (una punta de flecha)."""
    v, u = np.mgrid[0:M.shape[0], 0:M.shape[1]]
    d = np.abs(u - cu) + np.abs(v - cv)
    s = (d <= r) & (d > r - g * 1.5)
    if medio == "arriba":
        s &= v <= cv
    elif medio == "abajo":
        s &= v >= cv
    M |= s
    return M


def letras(texto, escala=1):
    """Dibujo hecho a mano: renglones con # donde va."""
    r = [x for x in texto.strip("\n").split("\n")]
    a = max(len(x) for x in r)
    P = np.array([[c == "#" for c in x.ljust(a)] for x in r])
    return np.kron(P, np.ones((escala, escala), bool)).astype(bool)


def pegar(M, P, u, v):
    M[v:v + P.shape[0], u:u + P.shape[1]] |= P
    return M


# ───────────── ruido ─────────────
def ruido3(forma, celda, semilla):
    """Manchas suaves entre 0 y 1; `celda` = tamaño de la mancha en cubitos."""
    r = np.random.default_rng(semilla)
    c = (celda,) * 3 if np.isscalar(celda) else celda
    n = [int(np.ceil(f / k)) + 2 for f, k in zip(forma, c)]
    a = r.random(n).astype(np.float32)
    for eje, (f, k) in enumerate(zip(forma, c)):
        x = (np.arange(f) + 0.5) / k
        i = x.astype(int)
        t = x - i
        t = (t * t * (3 - 2 * t)).astype(np.float32)
        t = t.reshape([-1 if e == eje else 1 for e in range(3)])
        a = np.take(a, i, eje) * (1 - t) + np.take(a, i + 1, eje) * t
    return a


def escalones(n, paso, tope, semilla, salto=2):
    """Perfil quebrado de n lugares: camina a saltos y no pasa de ±tope (grietas, orillas rotas)."""
    r = np.random.default_rng(semilla)
    s, y, i = np.zeros(n, int), 0, 0
    while i < n:
        k = int(r.integers(max(2, paso // 2), paso + 2))
        s[i:i + k] = y
        i += k
        y = int(np.clip(y + r.integers(-salto, salto + 1), -tope, tope))
    return s


def correr(a, eje, d, fondo=0):
    """El arreglo visto desde el vecino: resultado[i] = a[i + d]."""
    b = np.full_like(a, fondo)
    o, s = [slice(None)] * 3, [slice(None)] * 3
    if d > 0:
        o[eje], s[eje] = slice(0, -d), slice(d, None)
    else:
        o[eje], s[eje] = slice(-d, None), slice(0, d)
    b[tuple(o)] = a[tuple(s)]
    return b


def matriz(giro):
    """Matriz de giro con grados (x, y, z) en el mismo orden que usa Roblox en CFrame.fromEulerAnglesYXZ."""
    x, y, z = np.radians(giro)
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


def girado(punto, centro, giro):
    """A dónde va a dar `punto` si algo gira alrededor de `centro` (para encadenar plumas, colas y cuellos ya girados)."""
    return tuple(float(v) for v in matriz(giro) @ (np.array(punto, float) - centro) + centro)


class Lienzo:
    """Rejilla de cubitos. `origen` = dónde queda su esquina (0,0,0), en cubitos, dentro del modelo."""
    def __init__(self, nx, ny, nz, origen=(0, 0, 0), semilla=1):
        self.m = np.zeros((nx, ny, nz), np.uint8)
        self.t = np.zeros((nx, ny, nz), np.float32)
        self.p = np.ones((nx, ny, nz), np.uint8)
        self.nada = np.zeros((nx, ny, nz), bool)
        self.alza = 0.0  # cuánto se despega de la piel (en cubitos); para luces pegadas encima
        self.cara = None  # si existe: cada cubito sólo enseña esa cara (número en LADOS), para no gastar triángulos tapados
        self.origen = np.array(origen, float)
        self.semilla = semilla
        self.dentro = NUM["brasaRoca"]  # de qué se ven las caras entre dos piezas pegadas

    def caja(self, x0, y0, z0, x1, y1, z1, mat="piedra", tono=0):
        z = np.s_[int(x0):int(x1), int(y0):int(y1), int(z0):int(z1)]
        self.m[z] = NUM[mat] if mat else AIRE
        self.t[z] = tono
        return Caras(self, (int(x0), int(y0), int(z0), int(x1), int(y1), int(z1)))

    def rejilla(self, paso=1):
        """Centros de los cubitos (x, y, z) en coordenadas de la rejilla, para dibujar formas con fórmulas.
        paso: tamaño del escalón. Con 3 o 4 las curvas salen de bloques grandes: se ven mejor y pesan mucho menos que con 1."""
        return np.meshgrid(*[(np.arange(n) // paso + 0.5) * paso for n in self.m.shape], indexing="ij", sparse=True)

    def forma(self, si, mat="piedra", tono=0):
        """Llena (mat) o quita (mat=None) los cubitos donde `si` es verdad. Sirve para bolas, conos, curvas: cualquier fórmula.
        Regresa las Caras de la caja que la envuelve: grabar, junta, grieta y musgo siguen la piel aunque sea curva."""
        si = np.broadcast_to(si, self.m.shape)
        self.m[si] = NUM[mat] if mat else AIRE
        self.t[si] = tono
        i = np.argwhere(si)
        a, b = i.min(0), i.max(0) + 1
        return Caras(self, (*map(int, a), *map(int, b)))

    def bola(self, cx, cy, cz, rx, ry=None, rz=None, mat="piedra", tono=0, paso=4):
        x, y, z = self.rejilla(paso)
        return self.forma(((x - cx) / rx) ** 2 + ((y - cy) / (ry or rx)) ** 2 + ((z - cz) / (rz or rx)) ** 2 <= 1, mat, tono)

    def cilindro(self, eje, a, b, desde, hasta, r, r2=None, mat="piedra", tono=0, paso=4):
        """eje 0, 1 o 2; (a, b) = centro en los otros dos ejes, en orden; r2 = radio al final (cono)."""
        q = self.rejilla(paso)
        o = [q[e] for e in range(3) if e != eje]
        f = (q[eje] - desde) / max(1e-6, hasta - desde)
        R = r + ((r if r2 is None else r2) - r) * f
        return self.forma((o[0] - a) ** 2 + (o[1] - b) ** 2 <= R * R * (f >= 0) * (f <= 1), mat, tono)

    def bisel(self, caja, n=2, ejes="xyz"):
        """Quita las aristas de una caja en escalón: agarran luz y se ve menos de juguete."""
        x0, y0, z0, x1, y1, z1 = caja
        X, Y, Z = np.ogrid[x0:x1, y0:y1, z0:z1]
        a = np.minimum(X - x0, x1 - 1 - X)
        b = np.minimum(Y - y0, y1 - 1 - Y)
        c = np.minimum(Z - z0, z1 - 1 - Z)
        q = np.zeros((x1 - x0, y1 - y0, z1 - z0), bool)
        if "z" in ejes:
            q |= (a + b < n)
        if "y" in ejes:
            q |= (a + c < n)
        if "x" in ejes:
            q |= (b + c < n)
        self.m[x0:x1, y0:y1, z0:z1][q] = AIRE

    def despostillar(self, caja, cuantos, tam=4, semilla=0):
        """Muerde las aristas: pedazos que ya se cayeron."""
        r = np.random.default_rng(semilla + self.semilla)
        x0, y0, z0, x1, y1, z1 = caja
        lim = [(x0, x1), (y0, y1), (z0, z1)]
        for _ in range(cuantos):
            libre = int(r.integers(3))
            p = [int(r.integers(a, b)) if e == libre else (a if r.random() < 0.5 else b - 1) for e, (a, b) in enumerate(lim)]
            k = r.integers(2, tam + 1, 3)
            s = tuple(slice(max(0, q - int(w)), q + int(w)) if e == libre else slice(max(0, q - int(w) // 2), q + (int(w) + 1) // 2) for e, (q, w) in enumerate(zip(p, k)))
            self.m[s] = AIRE

    def esquinero(self, caja, cual, largo=24, grosor=2, peldano=4, mat="oro", semilla=0, dibujo=True):
        """Placa de metal que abraza una esquina: orilla en escalera, raya al centro y grietas. cual = (±1, ±1, ±1)."""
        r = np.random.default_rng(semilla + 77)
        n = largo + peldano + grosor
        ex = []
        for e in range(3):
            a, b = caja[e], caja[e + 3]
            i = np.arange(n)
            ex.append(b + grosor - 1 - i if cual[e] > 0 else a - grosor + i)
        A, B, C = np.meshgrid(np.arange(n), np.arange(n), np.arange(n), indexing="ij")
        D = np.stack([A, B, C])
        o = np.sort(D, 0)
        cerca, p, q = o[0], o[1], o[2]
        # escalera distinta en cada cara
        cara = np.argmin(D, 0)
        si, raya, muesca = np.zeros_like(cerca, bool), np.zeros_like(cerca, bool), np.zeros_like(cerca, bool)
        for f in range(3):
            e1, e2 = [x for x in range(3) if x != f]
            u, v = D[e1], D[e2]
            forma = np.zeros((n, n), bool)
            alto = largo
            for k in range(0, largo, peldano):
                alto2 = max(peldano, largo - k + int(r.integers(-peldano, peldano + 1)) // 2 * 2)
                forma[k:k + peldano, :min(alto, alto2)] = True
                alto = min(alto, alto2)
            forma |= forma.T & (r.random() < 0.6)
            si |= (cara == f) & forma[np.minimum(u, n - 1), np.minimum(v, n - 1)]
            raya |= (cara == f) & (np.abs(u - v) <= 0) & (u + v > 6)
        si &= cerca <= grosor
        si &= ~((o[0] + o[1] < 2))  # sin filo: canto matado
        ix = np.ix_(ex[0], ex[1], ex[2])
        m, t = self.m[ix], self.t[ix]
        m[si] = NUM[mat]
        t[si] = 0
        t[si & raya & (cerca <= 1)] = -3
        for _ in range(3):  # rayones
            hasta = max(5, largo - 6)  # en placas chicas las grietas van pegadas a la esquina
            a, b, l = int(r.integers(4, hasta)), int(r.integers(4, hasta)), int(r.integers(3, 7))
            f = int(r.integers(3))
            e1, e2 = [x for x in range(3) if x != f]
            t[si & (cara == f) & (cerca <= 1) & (D[e1] >= a) & (D[e1] < a + l) & (np.abs(D[e2] - b - (D[e1] - a) // 2) < 1)] = -2
        self.m[ix], self.t[ix] = m, t

    def cortar(self, etiquetas, donde=None):
        """Reparte los cubitos en piezas (números desde 1)."""
        self.p[...] = etiquetas if donde is None else np.where(donde, etiquetas, self.p)

    # ── pintura final ──
    def hornear(self):
        """Color de cada cara visible. Regresa {lado: (visible, junta, color, metal, rugoso)}."""
        m, forma = self.m, self.m.shape
        solido = m > 0
        base = np.array([0] + [MATERIALES[n].base for n in NOMBRES[1:]], np.int16)
        cuanto = np.array([0] + [MATERIALES[n].ruido for n in NOMBRES[1:]], np.float32)
        filo = np.array([0] + [MATERIALES[n].filo for n in NOMBRES[1:]], np.float32)
        a, b, c = ruido3(forma, 9, self.semilla), ruido3(forma, 3.4, self.semilla + 1), np.random.default_rng(self.semilla + 2).random(forma, np.float32)
        r = (a > 0.6).astype(np.float32) - (a < 0.4) + (b > 0.66) * 1.0 - (b < 0.33) + (c > 0.95) * 1.0 - (c < 0.05)
        general = base[m] + self.t + r * cuanto[m] * 0.8
        f = filo[m]
        # resplandor de lo que brilla sobre lo que tiene junto
        tinte = np.zeros(forma + (3,), np.float32)
        peso = np.zeros(forma, np.float32)
        for i, n in enumerate(NOMBRES[1:], 1):
            mat = MATERIALES[n]
            if mat.luz and (m == i).any():
                foco = (m == i)
                cerca = foco.copy()
                for k in range(mat.derrame):
                    crece = cerca.copy()
                    for eje in range(3):
                        crece |= correr(cerca, eje, 1) | correr(cerca, eje, -1)
                    anillo = crece & ~cerca & (peso < 0.01)
                    peso[anillo] = mat.fuerza * (1 - k / (mat.derrame + 0.5))
                    tinte[anillo] = rgb(mat.luz)
                    cerca = crece
        caras = {}
        metal = np.array([0] + [MATERIALES[n].metal for n in NOMBRES[1:]], np.float32)
        rug = np.array([0] + [MATERIALES[n].rugoso for n in NOMBRES[1:]], np.float32)
        tope = np.array([1] + [len(MATERIALES[n].tonos) for n in NOMBRES[1:]], np.int16)
        tabla = np.zeros((len(NOMBRES), 12, 3), np.uint8)
        for i, n in enumerate(NOMBRES[1:], 1):
            tabla[i, :len(MATERIALES[n].tonos)] = MATERIALES[n].tonos
        pieza = np.where(solido, self.p, 0)
        for lado, (eje, s) in LADOS.items():
            vecino = correr(pieza, eje, s)
            visible = solido & (vecino != pieza)
            junta = visible & ((vecino != 0) | correr(self.nada, eje, s))
            afuera = correr(solido, eje, s)  # lo que hay delante de cada cara
            t = general + {"arriba": 0.4, "abajo": -1.2, "frente": 0.0, "atras": 0.0, "der": -0.35, "izq": -0.35}[lado]
            for e2 in range(3):
                if e2 == eje:
                    continue
                for s2 in (1, -1):
                    if e2 == 1:
                        brillo, sombra = (2.6, -2.6) if s2 > 0 else (-0.9, -1.2)
                    else:
                        brillo, sombra = (1.3, -1.6)
                    if lado == "abajo":
                        brillo = 0.3
                    al = correr(solido, e2, s2)
                    t += (~al) * brillo * f  # arista que sobresale: filo de luz
                    t += (al & ~correr(solido, e2, 2 * s2)) * (brillo * 0.35) * f
                    tapa = correr(afuera, e2, s2)
                    t += tapa * sombra  # rincón: sombra de contacto
                    t += (~tapa & correr(afuera, e2, 2 * s2)) * (sombra * 0.55)
                    t += (~tapa & ~correr(afuera, e2, 2 * s2) & correr(afuera, e2, 3 * s2)) * (sombra * 0.3 if e2 == 1 and s2 > 0 else 0)
            i = np.clip(np.floor(t + 0.5).astype(np.int16), 0, tope[m] - 1)
            col = tabla[m, i].astype(np.float32)
            col += (tinte - col) * peso[..., None]
            if junta.any():
                col[junta] = self._junta(lado, eje)[junta]
            caras[lado] = (visible, junta, np.clip(col, 0, 255).astype(np.uint8), metal[m], rug[m])
        return caras

    def _junta(self, lado, eje):
        """Lo que se ve entre dos trozos cuando se separan: roca al rojo, dibujo que se repite cada 32 (así pesa poco)."""
        mat = MATERIALES[NOMBRES[self.dentro]]
        r = ruido3((32, 32, 1), 5, 5)[..., 0] + ruido3((32, 32, 1), 2.2, 6)[..., 0] * 0.6
        t = np.clip(np.floor((r - 0.42) * 6.5), 0, len(mat.tonos) - 1).astype(int)
        col = mat.tonos[t].astype(np.float32)
        n = self.m.shape
        e1, e2 = [e for e in range(3) if e != eje]
        i, j = np.arange(n[e1]) % 32, np.arange(n[e2]) % 32
        plano = col[np.ix_(i, j)]
        return np.broadcast_to(np.expand_dims(plano, eje), n + (3,))


class Caras:
    """Las seis caras de una caja, vistas de frente: u hacia la derecha de quien mira, v hacia abajo."""
    def __init__(self, L, caja):
        self.L, self.c = L, caja

    def tam(self, lado):
        x0, y0, z0, x1, y1, z1 = self.c
        return {"frente": (x1 - x0, y1 - y0), "atras": (x1 - x0, y1 - y0), "der": (z1 - z0, y1 - y0), "izq": (z1 - z0, y1 - y0),
                "arriba": (x1 - x0, z1 - z0), "abajo": (x1 - x0, z1 - z0)}[lado]

    def hoja(self, lado):
        return hoja(*self.tam(lado))

    def donde(self, lado, M, h=0):
        """Índices de los cubitos marcados en M, a la altura h (0 = la piel, 1 = uno por fuera, −1 = uno por dentro)."""
        x0, y0, z0, x1, y1, z1 = self.c
        v, u = np.nonzero(M)
        k = np.full_like(u, 0)
        if lado == "frente":
            p = (x1 - 1 - u, y1 - 1 - v, k + z0 - h)
        elif lado == "atras":
            p = (x0 + u, y1 - 1 - v, k + z1 - 1 + h)
        elif lado == "der":
            p = (k + x1 - 1 + h, y1 - 1 - v, z1 - 1 - u)
        elif lado == "izq":
            p = (k + x0 - h, y1 - 1 - v, z0 + u)
        elif lado == "arriba":
            p = (x1 - 1 - u, k + y1 - 1 + h, z1 - 1 - v)
        else:
            p = (x0 + u, k + y0 - h, z1 - 1 - v)
        n = self.L.m.shape
        ok = np.ones(len(u), bool)
        for a, b in zip(p, n):
            ok &= (a >= 0) & (a < b)
        return tuple(a[ok] for a in p), ok

    def piel(self, lado, M, desde=6, hasta=-16):
        """Índices del primer cubito sólido que encuentra cada punto de M, y su altura."""
        v, u = np.nonzero(M)
        alto = np.full(M.shape, -99)
        falta = M.copy()
        for h in range(desde, hasta, -1):
            i, ok = self.donde(lado, falta, h)
            vv, uu = np.nonzero(falta)
            s = self.L.m[i] > 0
            vv, uu = vv[ok][s], uu[ok][s]
            alto[vv, uu] = h
            falta[vv, uu] = False
            if not falta.any():
                break
        return alto

    def en(self, lado, alto, mas=0):
        """Índices de los puntos con altura conocida, corridos `mas` hacia afuera."""
        partes = [[], [], []]
        for h in np.unique(alto[alto > -99]):
            i, _ = self.donde(lado, alto == h, int(h) + mas)
            for a, b in zip(partes, i):
                a.append(b)
        return tuple(np.concatenate(a) if a else np.zeros(0, int) for a in partes)

    def tono(self, lado, M, d, h=None):
        i = self.en(lado, self.piel(lado, M)) if h is None else self.donde(lado, M, h)[0]
        self.L.t[i] = np.clip(self.L.t[i] + d, -9, 9)

    def hundir(self, lado, M, prof=1):
        for k in range(prof):
            i, _ = self.donde(lado, M, -k)
            self.L.m[i] = AIRE

    def alzar(self, lado, M, alto=1, mat="piedra", tono=0, desde=1):
        for k in range(desde, alto + 1):
            i, _ = self.donde(lado, M, k)
            self.L.m[i], self.L.t[i] = NUM[mat], tono

    def grabar(self, lado, M, mat="turquesa", prof=1, sobre=("piedra", "piedraOscura")):
        """Símbolo hundido con la luz en el fondo. Sólo donde la piel es de piedra (respeta placas y musgo)."""
        alto = self.piel(lado, M)
        i = self.en(lado, alto)
        si = np.isin(self.L.m[i], [NUM[s] for s in sobre])
        v = np.zeros_like(self.L.m, bool)
        v[tuple(a[si] for a in i)] = True
        eje, s = LADOS[lado]
        for k in range(prof):
            self.L.m[correr(v, eje, s * k) if k else v] = AIRE
        fondo = correr(v, eje, s * prof)
        self.L.m[fondo], self.L.t[fondo] = NUM[mat], 0

    def junta(self, lado, puntos, hondo=-3, claro=1.6):
        """Línea de unión entre bloques: raya oscura con el canto de abajo iluminado."""
        M = self.hoja(lado)
        for (a, b), (c, d) in zip(puntos, puntos[1:]):
            rect(M, min(a, c), min(b, d), abs(c - a) + 1, abs(d - b) + 1)
        self.tono(lado, M, hondo)
        B = np.zeros_like(M)
        B[1:] = M[:-1]
        self.tono(lado, B & ~M, claro)
        return M

    def grieta(self, lado, u, v, du, dv, largo, semilla=0, hondo=-3, ramas=2):
        """Grieta que camina en una dirección temblando y se bifurca."""
        r = np.random.default_rng(semilla + 501)
        W, H = self.tam(lado)
        M = hoja(W, H)

        def anda(u, v, du, dv, n, k):
            for paso in range(n):
                if not (0 <= int(u) < W and 0 <= int(v) < H):
                    return
                M[int(v), int(u)] = True
                if r.random() < 0.35:
                    M[int(v), min(W - 1, int(u) + 1)] = True
                u += du + r.integers(-1, 2) * 0.7
                v += dv + r.integers(-1, 2) * 0.7
                if k and r.random() < 0.05 * k:
                    anda(u, v, dv * (1 if r.random() < 0.5 else -1), du, n // 3, k - 1)
        anda(u, v, du, dv, largo, ramas)
        self.tono(lado, M, hondo)
        L = np.zeros_like(M)
        L[1:, 1:] = M[:-1, :-1]
        self.tono(lado, L & ~M, 1)
        return M

    def brasa(self, lado, M, G, mats=("brasa",), semilla=0, sobre=("piedra", "piedraOscura", "oro")):
        """Pinta M en G (otro lienzo igual) como luz pegada a la piel, para encenderla después: grietas al rojo, venas, símbolos que despiertan."""
        i = self.en(lado, self.piel(lado, M))
        si = np.isin(self.L.m[i], [NUM[s] for s in sobre])
        i = tuple(a[si] for a in i)
        r = np.random.default_rng(semilla + 77)
        G.m[i] = np.array([NUM[q] for q in mats])[r.integers(0, len(mats), len(i[0]))]
        G.p[i] = self.L.p[i]
        if G.cara is None:
            G.cara, G.alza = np.full(G.m.shape, -1, np.int8), 0.16
        G.cara[i] = list(LADOS).index(lado)

    def musgo(self, lado, u0, u1, v0=0, largo=16, lleno=0.75, semilla=0, mat="musgo", grueso=2, sube=0):
        """Mata que cuelga desde la fila v0: larga al centro, deshilachada en las puntas."""
        r = np.random.default_rng(semilla + 31)
        W, H = self.tam(lado)
        M = hoja(W, H)
        n = max(1, u1 - u0)
        onda = ruido3((n, 1, 1), 5, semilla + 1)[:, 0, 0]
        hilo = np.repeat(r.random(n // 2 + 1), 2)[:n]
        for i in range(n):
            u = u0 + i
            if not 0 <= u < W:
                continue
            s = np.sin(np.pi * (i + 0.5) / n) ** 0.6
            l = int(largo * s * (0.35 + 0.65 * onda[i]) * (0.55 + 0.75 * hilo[i]) + 1.5)
            M[max(0, v0 - sube):max(0, min(H, v0 + l)), u] = True
        # huecos y hojitas sueltas
        h = np.kron(r.random((H // 2 + 1, W // 2 + 1)), np.ones((2, 2)))[:H, :W]
        filas = np.arange(H)[:, None]
        M &= h < lleno + (1 - lleno) * (filas < v0 + 3)
        self.mata(lado, M, r, mat, grueso)
        # la piedra de abajo queda en sombra
        S = np.zeros_like(M)
        S[1:] = M[:-1]
        self.tono(lado, S & ~M, -1)

    def mata(self, lado, M, r, mat="musgo", grueso=2):
        """Pone musgo sobre la piel: hojitas de 2×2, orilla oscura y copetes que sobresalen."""
        H, W = M.shape
        hoja2 = np.kron(r.random((H // 2 + 1, W // 2 + 1)), np.ones((2, 2)))[:H, :W]
        orilla = M & ~(np.roll(M, 1, 0) & np.roll(M, -1, 0) & np.roll(M, 1, 1) & np.roll(M, -1, 1))
        T = np.where(hoja2 > 0.8, 2, np.where(hoja2 > 0.55, 1, np.where(hoja2 < 0.25, -2, 0))) - orilla * (r.random((H, W)) < 0.6)
        alto = self.piel(lado, M)
        for h in range(1, grueso + 1):
            if h > 1:
                D = M & ~orilla & (np.kron(r.random((H // 3 + 1, W // 3 + 1)), np.ones((3, 3)))[:H, :W] < 0.5)
                alto2 = np.where(D, alto, -99)
            else:
                alto2 = alto
            for k in np.unique(alto2[alto2 > -99]):
                q = alto2 == k
                i, ok = self.donde(lado, q, int(k) + h)
                self.L.m[i] = NUM[mat]
                self.L.t[i] = T[q][ok] + (h > 1)

    def tapete(self, lado, u0, v0, u1, v1, lleno=0.55, semilla=0, mat="musgo", grueso=2):
        """Musgo acostado en manchas de orilla suelta (para la tapa y los rincones)."""
        W, H = self.tam(lado)
        r = np.random.default_rng(semilla + 61)
        a = ruido3((H, W, 1), 7, semilla + 3)[..., 0] * 0.65 + ruido3((H, W, 1), 2.6, semilla + 4)[..., 0] * 0.35
        v, u = np.mgrid[0:H, 0:W]
        cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
        d = np.hypot((u - cu) / max(1, (u1 - u0) / 2), (v - cv) / max(1, (v1 - v0) / 2))
        M = a - d * 0.42 > 0.62 - lleno * 0.5
        M &= d < 1.15
        # sin puntitos perdidos
        n = sum(np.roll(np.roll(M, x, 0), y, 1).astype(int) for x in (-1, 0, 1) for y in (-1, 0, 1))
        M &= n >= 4
        self.mata(lado, M, r, mat, grueso)
        return M


# ───────────── de cubitos a mallas ─────────────
def rectangulos(M, corte=0):
    """Cubre lo marcado en M con pocos rectángulos (v, u, alto, ancho). corte: no cruzar múltiplos de ese número."""
    M = M.copy()
    H, W = M.shape
    sale = []
    filas = np.nonzero(M.any(1))[0]
    for v in filas:
        fila = M[v]
        while True:
            u = int(fila.argmax())
            if not fila[u]:
                break
            resto = fila[u:]
            fin = int((~resto).argmax()) if not resto.all() else len(resto)
            if corte:
                fin = min(fin, corte - u % corte)
            h = 1
            lim = min(H - v, corte - v % corte) if corte else H - v
            while h < lim and M[v + h, u:u + fin].all():
                h += 1
            M[v:v + h, u:u + fin] = False
            sale.append((int(v), u, h, fin))
    return sale


class Modelo:
    def __init__(self, nombre, escala=8):
        self.nombre, self.escala = nombre, escala
        self.partes = []  # (nombre, padre, articulacion en cubitos, lienzo, número de pieza, extras)

    def pieza(self, nombre, padre, articulacion, lienzo, num=1, espejo=False, en=(0, 0, 0), giro=(0, 0, 0), **extra):
        """Una pieza que se mueve sola. `articulacion`: el punto (en cubitos, ya en su lugar final) donde gira respecto a `padre` ("" = suelta).
        espejo: el mismo lienzo volteado en X (la mano izquierda reusa la derecha y no gasta textura; `en`, `giro` y `articulacion` se dan ya volteados).
        en: corre todo el lienzo (para repetir una pluma o una escama muchas veces con un solo lienzo).
        giro: (x, y, z) en grados alrededor de la articulación, en la postura de descanso (plumas en abanico, cuernos, colas curvas).
        extra: datos para el juego, p. ej. fase=2 (sólo se ve en la segunda fase) o fase=1 (se cae al pasar a la segunda)."""
        self.partes.append((nombre, padre, tuple(float(x) for x in articulacion), lienzo, num, extra, espejo, tuple(en), tuple(giro)))

    def exportar(self, carpeta):
        carpeta = Path(carpeta)
        carpeta.mkdir(parents=True, exist_ok=True)
        cache, mallas = {}, []
        for nombre, padre, art, L, num, extra, espejo, en, giro in self.partes:
            if id(L) not in cache:
                cache[id(L)] = L.hornear()
            caras = cache[id(L)]
            porluz = {}
            for lado, (eje, s) in LADOS.items():
                visible, junta, col, metal, rug = caras[lado]
                mio = visible & (L.p == num)
                if L.cara is not None:
                    mio &= (L.cara < 0) | (L.cara == list(LADOS).index(lado))
                for i in np.nonzero(mio.any(tuple(e for e in range(3) if e != eje)))[0]:
                    corte = [slice(None)] * 3
                    corte[eje] = i
                    corte = tuple(corte)
                    ms, vs, js = L.m[corte], mio[corte], junta[corte]
                    for k in np.unique(ms[vs]):
                        luz = MATERIALES[NOMBRES[k]].luz
                        if not luz:
                            continue
                        for r in rectangulos(vs & (ms == k)):
                            porluz.setdefault(luz, []).append((eje, s, i, r, None))
                    normal = vs & ~np.isin(ms, [NUM[n] for n in NOMBRES[1:] if MATERIALES[n].luz])
                    if normal.any():
                        cs, me, ru = col[corte], metal[corte], rug[corte]
                        for zona, c in ((normal & ~js, 0), (normal & js, 32)):
                            if zona.any():
                                for r in rectangulos(zona, c):
                                    v, u, h, w = r
                                    z = np.s_[v:v + h, u:u + w]
                                    porluz.setdefault(None, []).append((eje, s, i, r, (cs[z], me[z], ru[z])))
            for luz, caras_ in porluz.items():
                mallas.append(dict(nombre=nombre, padre=padre, art=art, L=L, luz=luz, caras=caras_, extra=extra, espejo=espejo, en=en, giro=giro))
        self._atlas(mallas)
        return self._escribir(mallas, carpeta)

    def _atlas(self, mallas):
        """Acomoda los colores de todas las caras en una imagen; las repetidas se guardan una vez."""
        vistos = {}
        for m in mallas:
            m["donde"] = []
            for eje, s, i, (v, u, h, w), q in m["caras"]:
                if q is None:
                    m["donde"].append(None)
                    continue
                liso = (np.round(q[1] * 255).astype(np.uint8), np.round(q[2] * 255).astype(np.uint8))
                clave = (h, w, hashlib.md5(q[0].tobytes() + liso[0].tobytes() + liso[1].tobytes()).digest())
                if clave not in vistos:
                    vistos[clave] = dict(h=h, w=w, col=q[0], me=liso[0], ru=liso[1])
                m["donde"].append(vistos[clave])
        lista = sorted(vistos.values(), key=lambda r: (-r["h"], -r["w"]))
        self.area = sum((r["h"] + 2) * (r["w"] + 2) for r in lista)
        if not lista:  # puro neón: un cuadrito cualquiera
            lista = [dict(h=1, w=1, col=np.full((1, 1, 3), 128, np.uint8), me=np.zeros((1, 1), np.uint8), ru=np.full((1, 1), 235, np.uint8))]
        for W, H in ((128, 128), (256, 128), (256, 256), (512, 256), (512, 512), (1024, 512), (1024, 1024)):
            # repisas: cada renglón guarda su altura y lo que le queda libre
            repisas, y, ok = [], 0, True
            for r in lista:
                h, w = r["h"] + 2, r["w"] + 2
                mejor = None
                for e in repisas:
                    if e[2] + w <= W and h <= e[1] and (mejor is None or e[1] < mejor[1]):
                        mejor = e
                if mejor is None:
                    if y + h > H or w > W:
                        ok = False
                        break
                    mejor = [y, h, 0]
                    repisas.append(mejor)
                    y += h
                r["x"], r["y"] = mejor[2] + 1, mejor[0] + 1
                mejor[2] += w
            if ok:
                break
        assert ok, "no caben los colores en 1024×1024"
        self.W, self.H, self.usado = W, H, y / H
        A = np.zeros((H, W, 3), np.uint8)
        A[...] = lista[0]["col"].reshape(-1, 3).mean(0)
        B = np.zeros((H, W, 3), np.uint8)
        B[..., 1] = 235
        for r in lista:
            x, y, h, w = r["x"], r["y"], r["h"], r["w"]
            A[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(r["col"], ((1, 1), (1, 1), (0, 0)), "edge")
            B[y - 1:y + h + 1, x - 1:x + w + 1, 1] = np.pad(r["ru"], 1, "edge")
            B[y - 1:y + h + 1, x - 1:x + w + 1, 2] = np.pad(r["me"], 1, "edge")
        self.A, self.B = A, B

    def _escribir(self, mallas, carpeta):
        nodos, accesos, vistas, datos, materiales, geom = [], [], [], bytearray(), [], []
        ficha = dict(ejes="Roblox: +X derecha, +Y arriba, frente −Z", escala=self.escala, piezas=[])

        def guarda(b, destino=None):
            while len(datos) % 4:
                datos.append(0)
            vistas.append(dict(buffer=0, byteOffset=len(datos), byteLength=len(b), **({"target": destino} if destino else {})))
            datos.extend(b)
            return len(vistas) - 1

        def acceso(a, tipo, comp, destino):
            v = guarda(a.tobytes(), destino)
            d = dict(bufferView=v, componentType=comp, count=len(a), type=tipo)
            if tipo == "VEC3":
                d["min"], d["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
            accesos.append(d)
            return len(accesos) - 1

        def png(a):
            b = io.BytesIO()
            Image.fromarray(a).save(b, "PNG", optimize=True)
            return b.getvalue()

        imagenes = [dict(bufferView=guarda(png(self.A)), mimeType="image/png"), dict(bufferView=guarda(png(self.B)), mimeType="image/png")]
        materiales.append(dict(name="pixel", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicRoughnessTexture=dict(index=1), metallicFactor=1, roughnessFactor=1)))
        luces = {}
        total, cuenta = 0, {}
        conpiel = {m["nombre"] for m in mallas if not m["luz"]}  # la que es pura luz lleva el nombre de la pieza en su primera malla
        EPS = 0.012
        for m in mallas:
            L, V, N, U, I = m["L"], [], [], [], []
            for (eje, s, i, (v, u, h, w), q), d in zip(m["caras"], m["donde"]):
                plano = i + (1 if s > 0 else 0) + s * L.alza
                e1, e2 = [e for e in range(3) if e != eje]  # filas → e1, columnas → e2
                esq = []
                for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0)):
                    p = [0.0] * 3
                    p[eje] = plano
                    p[e1] = v + h * fv + (EPS if fv else -EPS)
                    p[e2] = u + w * fu + (EPS if fu else -EPS)
                    esq.append(p)
                n = [0.0] * 3
                n[eje] = float(s)
                k = len(V)
                V += esq
                N += [n] * 4
                if d:
                    x, y = d["x"], d["y"]
                    U += [((x + w * fu) / self.W, (y + h * fv) / self.H) for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0))]
                else:
                    U += [(0, 0)] * 4
                a, b, c = np.array(esq[0]), np.array(esq[1]), np.array(esq[2])
                bien = np.dot(np.cross(b - a, c - a), n) > 0
                I += [k, k + 1, k + 2, k, k + 2, k + 3] if bien else [k, k + 2, k + 1, k, k + 3, k + 2]
            V = np.array(V) + L.origen
            if getattr(L, "reves", False):  # cáscara volteada: sólo se ve por dentro (el borde de color de los rayos)
                N = [[-c for c in n] for n in N]
                I = [x for k in range(0, len(I), 3) for x in (I[k], I[k + 2], I[k + 1])]
            if m["espejo"]:
                V[:, 0] *= -1
                N = [[-n[0], n[1], n[2]] for n in N]
                I = [x for k in range(0, len(I), 3) for x in (I[k], I[k + 2], I[k + 1])]
            V = V + m["en"]
            if any(m["giro"]):
                R = matriz(m["giro"])
                V = (V - m["art"]) @ R.T + m["art"]
                N = np.array(N) @ R.T
            V = V / self.escala
            lo, hi = V.min(0), V.max(0)
            centro = (lo + hi) / 2
            V -= centro
            N = np.array(N)
            giro = np.array([-1, 1, -1])  # ejes del archivo
            V, N = (V * giro).astype(np.float32), (N * giro).astype(np.float32)
            nombre = m["nombre"]
            duena = not m["luz"]
            if m["luz"]:
                if nombre not in conpiel:
                    conpiel.add(nombre)
                    duena = True
                else:
                    cuenta[nombre] = cuenta.get(nombre, 0) + 1
                    nombre += "_luz" + (str(cuenta[nombre]) if cuenta[nombre] > 1 else "")
                if m["luz"] not in luces:
                    c = [((x / 255) ** 2.2) for x in rgb(m["luz"])]
                    materiales.append(dict(name="luz" + m["luz"][1:], pbrMetallicRoughness=dict(baseColorFactor=c + [1], metallicFactor=0, roughnessFactor=1), emissiveFactor=c))
                    luces[m["luz"]] = len(materiales) - 1
            tri = len(I) // 3
            total += tri
            assert tri <= 20000, f"{nombre}: {tri} triángulos (Roblox acepta 20 mil por pieza)"
            prim = dict(attributes=dict(POSITION=acceso(V, "VEC3", 5126, 34962), NORMAL=acceso(N, "VEC3", 5126, 34962)),
                        indices=acceso(np.array(I, np.uint32), "SCALAR", 5125, 34963), material=luces[m["luz"]] if m["luz"] else 0)
            if not m["luz"]:
                prim["attributes"]["TEXCOORD_0"] = acceso(np.array(U, np.float32), "VEC2", 5126, 34962)
            geom.append(dict(name=nombre, primitives=[prim]))
            nodos.append(dict(name=nombre, mesh=len(geom) - 1, translation=[float(x) for x in centro * giro]))
            ficha["piezas"].append(dict(nombre=nombre, padre=(m["padre"] if duena else m["nombre"]), articulacion=[round(float(x) / self.escala, 4) for x in m["art"]],
                                        centro=[round(float(x), 4) for x in centro], tam=[round(float(x), 4) for x in hi - lo], triangulos=tri,
                                        luz=bool(m["luz"]), junta=duena, color=m["luz"], atlas=self.W, **m["extra"]))
        ficha["triangulos"] = total
        g = dict(asset=dict(version="2.0", generator="taller"), scene=0, scenes=[dict(nodes=list(range(len(nodos))))], nodes=nodos, meshes=geom, materials=materiales,
                 textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], images=imagenes, samplers=[dict(magFilter=9728, minFilter=9728, wrapS=33071, wrapT=33071)],
                 accessors=accesos, bufferViews=vistas, buffers=[dict(byteLength=len(datos))])
        while len(datos) % 4:
            datos.append(0)
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        glb = struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos)
        (carpeta / f"{self.nombre}.glb").write_bytes(glb)
        (carpeta / f"{self.nombre}.json").write_text(json.dumps(ficha, ensure_ascii=False, indent=1))
        Image.fromarray(self.A).save(carpeta / f"{self.nombre}_color.png")
        print(f"{self.nombre}: {len(nodos)} mallas, {total} triángulos, textura {self.W}×{self.H} (usada {self.usado:.0%}), {len(glb) // 1024} KB")
        return ficha
