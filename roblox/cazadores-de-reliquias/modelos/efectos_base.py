# Base de la biblioteca de efectos: lienzo de "calor", escalones, halo, tiras,
# cintas, simulación teñida y hojas de revisión.
# Idea: cada dibujo es un campo de calor 0..1 a baja resolución. El calor se
# corta en escalones (gris = temperatura, alfa = cuánto cubre), se amplía con
# vecino más cercano y por debajo se le pega un resplandor liso.
import json
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAL = os.path.join(AQUI, "imagenes")

# ---------------------------------------------------------------- registro
REG = {}  # nombre -> dict(fn, tipo, modo, continua, familia, nota)


def fx(nombre, tipo, modo="fija", continua=False, familia="Hielo", nota=None, brillo=3.0):
    def deco(fn):
        REG[nombre] = dict(fn=fn, tipo=tipo, modo=modo, continua=continua,
                           familia=familia, nota=nota, brillo=brillo)
        return fn
    return deco


# ---------------------------------------------------------------- grano
# Pixel art de verdad: el pixel se tiene que notar desde la cámara del juego y parecerse al tamaño de los cubitos (0.3 a 0.5 studs). Cada
# dibujo se piensa fino y al final se junta en pixeles gordos de n×n.
GRANO = {"tira": 2, "grande": 2, "cinta": 4, "suelta": 4}
GRANO_DE = {}
AHORA = dict(grano=1, impar=False)


def engruesa(g, a, n):
    """Cada bloque de n×n se queda con su n-ésimo pixel más fuerte: una línea de 1 pixel sobrevive entera y el polvo suelto se borra."""
    h, w = g.shape
    b = lambda x: x[:h // n * n, :w // n * n].reshape(h // n, n, w // n, n).swapaxes(1, 2).reshape(h // n, w // n, n * n)
    G, A = b(g), b(a)
    i = np.argsort(-(G * A), -1, kind="stable")[..., n - 1:n]
    return np.take_along_axis(G, i, -1)[..., 0], np.take_along_axis(A, i, -1)[..., 0]


# ---------------------------------------------------------------- mallas
def malla(n, m=None, impar=False):
    """Coordenadas en pixeles desde el centro. impar: el centro cae justo en
    un pixel (para líneas de 1 pixel simétricas)."""
    m = m or n
    if impar:
        AHORA["impar"] = True
    Y, X = np.mgrid[0:m, 0:n].astype(float)
    if impar:
        return X - n // 2, Y - m // 2
    return X - (n - 1) / 2, Y - (m - 1) / 2


def polar(X, Y):
    return np.hypot(X, Y), np.arctan2(Y, X)


def pliega(X, Y, n, giro=0.0):
    """Dobla el plano en n gajos con espejo: u a lo largo del eje del gajo,
    v >= 0 hacia un lado."""
    r = np.hypot(X, Y)
    s = 2 * np.pi / n
    a = ((np.arctan2(Y, X) - giro + s / 2) % s) - s / 2
    return r * np.cos(a), np.abs(r * np.sin(a))


def gira(X, Y, ang):
    c, s = np.cos(ang), np.sin(ang)
    return X * c + Y * s, -X * s + Y * c


# ---------------------------------------------------------------- ruido
_T = np.random.RandomState(7).rand(64, 64)


def ruido(U, V, sem=0, pu=64, pv=64):
    """Ruido de valores suave; pu/pv = periodo en celdas (para empatar)."""
    U = np.asarray(U, float)
    V = np.asarray(V, float)
    i = np.floor(U).astype(int)
    j = np.floor(V).astype(int)
    fu = U - i
    fv = V - j
    fu = fu * fu * (3 - 2 * fu)
    fv = fv * fv * (3 - 2 * fv)

    def t(a, b):
        return _T[(b % pv + sem * 7) % 64, (a % pu + sem * 13) % 64]
    a = t(i, j) * (1 - fu) + t(i + 1, j) * fu
    b = t(i, j + 1) * (1 - fu) + t(i + 1, j + 1) * fu
    return a * (1 - fv) + b * fv


def fbm(U, V, oct=3, sem=0, pu=None, pv=None):
    s = 0.0
    amp = 1.0
    tot = 0.0
    f = 1
    for o in range(oct):
        s = s + amp * ruido(U * f, V * f, sem + o * 3,
                            (pu * f) if pu else 64, (pv * f) if pv else 64)
        tot += amp
        amp *= 0.5
        f *= 2
    return s / tot


def azar_px(n, m, sem):
    return np.random.RandomState(sem).rand(m, n)


# ---------------------------------------------------------------- formas
def sal(x, a, b):
    """Escalón suave 0..1 entre a y b."""
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def dist_tramo(X, Y, x0, y0, x1, y1):
    dx, dy = x1 - x0, y1 - y0
    L2 = dx * dx + dy * dy + 1e-9
    t = np.clip(((X - x0) * dx + (Y - y0) * dy) / L2, 0, 1)
    return np.hypot(X - (x0 + t * dx), Y - (y0 + t * dy)), t


def tramo(X, Y, x0, y0, x1, y1, w0, w1=None, c0=1.0, c1=None, dur=0.35):
    """Calor de un tramo que adelgaza: w = medio ancho, c = calor en el eje."""
    w1 = w0 if w1 is None else w1
    c1 = c0 if c1 is None else c1
    d, t = dist_tramo(X, Y, x0, y0, x1, y1)
    w = w0 + (w1 - w0) * t
    c = c0 + (c1 - c0) * t
    return c * np.clip(1 - d / np.maximum(w, 1e-6), 0, 1) ** dur


def linea(X, Y, x0, y0, x1, y1, w=1.0):
    """Máscara nítida de una línea de ancho w."""
    d, _ = dist_tramo(X, Y, x0, y0, x1, y1)
    return d < w / 2


def erosiona(m, k=1):
    m = m.copy()
    for _ in range(k):
        p = np.pad(m, 1, constant_values=False)
        m = m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m


def contorno(m, k=1):
    return m & ~erosiona(m, k)


def difumina(a, sigma, envuelve_y=False):
    """Desenfoque gaussiano separable (rápido: reduce si es muy ancho)."""
    if sigma <= 0.01:
        return a
    f = int(sigma // 4)
    if f >= 2 and not envuelve_y:
        h, w = a.shape
        ch = Image.fromarray(a.astype(np.float32), "F").resize(
            (max(1, w // f), max(1, h // f)), Image.BOX)
        b = difumina(np.asarray(ch, float), sigma / f)
        return np.asarray(Image.fromarray(b.astype(np.float32), "F").resize(
            (w, h), Image.BICUBIC), float).clip(0, None)
    r = int(3 * sigma + 1)
    x = np.arange(-r, r + 1)
    k = np.exp(-x * x / (2.0 * sigma * sigma))
    k /= k.sum()
    out = a
    for eje in (0, 1):
        modo = "wrap" if (eje == 0 and envuelve_y) else "constant"
        pad = [(0, 0), (0, 0)]
        pad[eje] = (r, r)
        p = np.pad(out, pad, mode=modo)
        acc = np.zeros_like(out, dtype=float)
        n = out.shape[eje]
        for i, kv in enumerate(k):
            acc += kv * (p[i:i + n, :] if eje == 0 else p[:, i:i + n])
        out = acc
    return out


# ---------------------------------------------------------------- 3D chico
def pinta3d(n, V, caras, luz=(-0.5, -0.7, 0.55), tonos=(0.26, 0.4, 0.56, 0.76, 1.0),
            amb=0.12, tono_cara=None):
    """Sólido convexo de caras planas, vista recta (+z hacia el ojo), un tono
    por cara según la luz. Regresa gris y alfa."""
    X, Y = malla(n)
    g = np.zeros((n, n))
    a = np.zeros((n, n))
    zb = np.full((n, n), -1e9)
    L = np.array(luz, float)
    L /= np.linalg.norm(L)
    V = np.asarray(V, float)
    for ci, cara in enumerate(caras):
        P = V[list(cara)]
        nrm = np.cross(P[1] - P[0], P[2] - P[0])
        nn = np.linalg.norm(nrm)
        if nn < 1e-9:
            continue
        nrm /= nn
        if np.dot(nrm, P.mean(0)) < 0:
            nrm = -nrm
        if nrm[2] <= 0.02:
            continue
        luzc = amb + (1 - amb) * max(0.0, float(np.dot(nrm, L)))
        if tono_cara is not None:
            luzc = tono_cara(ci, nrm, luzc)
        k = min(len(tonos) - 1, int(luzc * len(tonos)))
        tono = tonos[k]
        for i in range(1, len(cara) - 1):
            A, B, C = P[0], P[i], P[i + 1]
            den = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
            if abs(den) < 1e-9:
                continue
            w0 = ((B[1] - C[1]) * (X - C[0]) + (C[0] - B[0]) * (Y - C[1])) / den
            w1 = ((C[1] - A[1]) * (X - C[0]) + (A[0] - C[0]) * (Y - C[1])) / den
            w2 = 1 - w0 - w1
            z = w0 * A[2] + w1 * B[2] + w2 * C[2]
            m = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6) & (z > zb)
            g[m] = tono
            a[m] = 1.0
            zb[m] = z[m]
    return g, a


def rot_y(V, a):
    c, s = np.cos(a), np.sin(a)
    V = np.asarray(V, float)
    return np.stack([V[:, 0] * c + V[:, 2] * s, V[:, 1], -V[:, 0] * s + V[:, 2] * c], 1)


def rot_x(V, a):
    c, s = np.cos(a), np.sin(a)
    V = np.asarray(V, float)
    return np.stack([V[:, 0], V[:, 1] * c - V[:, 2] * s, V[:, 1] * s + V[:, 2] * c], 1)


def rot_z(V, a):
    c, s = np.cos(a), np.sin(a)
    V = np.asarray(V, float)
    return np.stack([V[:, 0] * c - V[:, 1] * s, V[:, 0] * s + V[:, 1] * c, V[:, 2]], 1)


# ---------------------------------------------------------------- escalones
# (umbral de calor, gris, alfa)
RAMPA = [(0.07, 0.17, 0.34), (0.20, 0.27, 0.55), (0.36, 0.40, 0.75),
         (0.54, 0.58, 0.90), (0.72, 0.80, 1.0), (0.90, 1.0, 1.0)]
# para humo: más cuerpo en los tonos bajos
RAMPA_HUMO = [(0.08, 0.14, 0.30), (0.22, 0.24, 0.55), (0.38, 0.36, 0.78),
              (0.56, 0.54, 0.92), (0.74, 0.78, 1.0), (0.90, 1.0, 1.0)]
# para sellos: línea limpia, pocos tonos
RAMPA_SELLO = [(0.10, 0.22, 0.45), (0.28, 0.36, 0.7), (0.5, 0.6, 0.92),
               (0.8, 1.0, 1.0)]


def escalona(h, rampa=RAMPA):
    g = np.zeros_like(h, dtype=float)
    a = np.zeros_like(h, dtype=float)
    for u, gr, al in rampa:
        m = h >= u
        g[m] = gr
        a[m] = al
    return g, a


def amplia(x, k):
    return np.repeat(np.repeat(x, k, 0), k, 1)


def ventana(h, w, margen, fundido, lados=True, puntas=True):
    """1 adentro, 0 en la orilla (margen libre + fundido suave)."""
    y = np.arange(h)[:, None] + 0.5
    x = np.arange(w)[None, :] + 0.5
    v = np.ones((h, w))
    if lados:
        v = v * sal(np.minimum(x, w - x), margen, margen + fundido)
    if puntas:
        v = v * sal(np.minimum(y, h - y), margen, margen + fundido)
    return v


def acaba(g, a, k, halo=(6.0, 1.1), halo2=None, gris_halo=0.3, extra=None,
          margen=None, fundido=None, lados=True, puntas=True, envuelve_y=False):
    """Amplía con vecino más cercano y pega debajo el resplandor liso.
    halo = (sigma en pixeles finales, fuerza). extra = resplandor ya hecho a
    tamaño final. Regresa (gris, alfa) finales."""
    n = AHORA["grano"]
    if n > 1:
        mitad = n // 2 if AHORA["impar"] else 0
        g, a = engruesa(np.roll(g, (mitad, mitad), (0, 1)), np.roll(a, (mitad, mitad), (0, 1)), n)
        G, A = (np.roll(amplia(x, k * n), (-mitad * k, -mitad * k), (0, 1)) for x in (g, a))
    else:
        G, A = amplia(g, k), amplia(a, k)
    E = G * A
    ha = np.zeros_like(E)
    if halo:
        ha = ha + difumina(E, halo[0], envuelve_y) * halo[1]
    if halo2:
        ha = ha + difumina(E, halo2[0], envuelve_y) * halo2[1]
    if extra is not None:
        ha = ha + extra
    ha = np.clip(ha, 0, 0.85)
    # el halo sube un poco de gris donde es más fuerte
    gh = gris_halo + 0.35 * ha
    ao = A + ha * (1 - A)
    go = np.where(ao > 1e-6, (G * A + gh * ha * (1 - A)) / np.maximum(ao, 1e-6), gris_halo)
    h, w = ao.shape
    if margen is None:
        margen = max(3, int(round(0.04 * w)))
    if fundido is None:
        fundido = margen
    ao = ao * ventana(h, w, margen, fundido, lados, puntas)
    return go, ao


def calor(h, k, rampa=RAMPA, **kw):
    g, a = escalona(h, rampa)
    return acaba(g, a, k, **kw)


def tira(cuadros):
    """16 cuadros (gris, alfa) de 128 -> hoja de 512 en orden de lectura."""
    G = np.zeros((512, 512))
    A = np.zeros((512, 512))
    for i, (g, a) in enumerate(cuadros):
        r, c = divmod(i, 4)
        G[r * 128:(r + 1) * 128, c * 128:(c + 1) * 128] = g
        A[r * 128:(r + 1) * 128, c * 128:(c + 1) * 128] = a
    return G, A


def calor_tira(hs, rampa=RAMPA, halo=(3.0, 0.9), **kw):
    """Lista de 16 calores de 64x64 -> tira."""
    kw.setdefault("margen", 3)
    kw.setdefault("fundido", 5)
    return tira([calor(h, 2, rampa, halo=halo, **kw) for h in hs])


# ---------------------------------------------------------------- archivos
def a_rgba(g, a):
    g8 = np.clip(g * 255 + 0.5, 0, 255).astype(np.uint8)
    a8 = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return np.dstack([g8, g8, g8, a8])


def guarda(nombre, g, a):
    os.makedirs(SAL, exist_ok=True)
    Image.fromarray(a_rgba(g, a), "RGBA").save(os.path.join(SAL, nombre + ".png"))


def lee(nombre):
    im = np.asarray(Image.open(os.path.join(SAL, nombre + ".png")).convert("RGBA"), float) / 255
    return im[..., 0], im[..., 3]


def escribe_json():
    d = {}
    for n, r in REG.items():
        if os.path.exists(os.path.join(SAL, n + ".png")):
            e = {"tipo": r["tipo"], "modo": r["modo"], "continua": bool(r["continua"])}
            if r["nota"]:
                e["nota"] = r["nota"]
            d[n] = e
    with open(os.path.join(SAL, "efectos.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)


# ---------------------------------------------------------------- simulación
DIA = (0x5c / 255, 0x8a / 255, 0x2e / 255)
NOCHE = (0x0c / 255, 0x10 / 255, 0x20 / 255)
COLORES = {
    "Espada": (255, 214, 130), "Lanza": (255, 226, 160), "Martillo": (255, 180, 80),
    "Dagas": (46, 226, 205), "Marea": (34, 150, 232), "Punos": (128, 176, 255), "Cadenas": (255, 78, 104), "Tiempo": (255, 176, 140), "Tridente": (222, 238, 255), "Serpiente": (46, 214, 220), "Jungla": (96, 214, 84), "Alba": (255, 234, 165), "Arco": (255, 205, 80), "Guadana": (190, 90, 255),
    "Dragon": (35, 225, 170), "Fuego": (255, 130, 30), "Hielo": (140, 225, 255),
    "Rayo": (125, 125, 255), "Runas": (255, 190, 70), "Maldicion": (150, 235, 90),
    "Sombra": (150, 60, 255), "Cosmos": (90, 220, 255),
}


def simula(imagen, color, brillo=3.0, suma=True, fondo=NOCHE):
    """Cómo se ve en el juego: gris x color x brillo, sumado a lo de atrás
    (luz) o tapándolo (humo). imagen = (gris, alfa). Regresa RGB 0..1."""
    g, a = imagen
    col = np.array(color, float)
    if col.max() > 1.5:
        col = col / 255.0
    c = np.clip(g[..., None] * col[None, None, :] * brillo, 0, 1)
    f = np.ones(g.shape + (3,)) * np.array(fondo, float)[None, None, :]
    if suma:
        out = f + c * a[..., None]
    else:
        out = f * (1 - a[..., None]) + c * a[..., None]
    return np.clip(out, 0, 1)


def _img(rgb, w, h, filtro=Image.NEAREST):
    im = Image.fromarray(np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8))
    return im.resize((w, h), filtro)


def _fila(nombre, P=256):
    """Una fila de la hoja de revisión."""
    r = REG[nombre]
    ga = lee(nombre)
    g, a = ga
    col = COLORES[r["familia"]]
    tipo = r["tipo"]
    br = r["brillo"]
    if tipo == "cinta":
        # 128x512: gris, día suma, noche suma, día tapa, y dos veces seguida
        fila = Image.new("RGB", (128 * 4 + 16 + 128, 512), (40, 40, 40))
        vistas = [np.dstack([g * a] * 3), simula(ga, col, br, True, DIA),
                  simula(ga, col, br, True, NOCHE), simula(ga, col, br * 0.67, False, DIA)]
        for i, v in enumerate(vistas):
            fila.paste(_img(v, 128, 512), (i * 128, 0))
        doble = (np.vstack([g, g]), np.vstack([a, a]))
        fila.paste(_img(simula(doble, col, br, True, NOCHE), 64, 512, Image.BILINEAR), (528, 0))
        fila.paste(_img(simula(doble, col, br, True, DIA), 64, 512, Image.BILINEAR), (592, 0))
        return fila
    alto = P + (136 if tipo == "tira" else 0)
    fila = Image.new("RGB", (P * 4 + 68, alto), (40, 40, 40))
    filtro = Image.NEAREST if g.shape[0] <= P else Image.LANCZOS
    vistas = [np.dstack([g * a] * 3), simula(ga, col, br, True, DIA),
              simula(ga, col, br, True, NOCHE), simula(ga, col, br * 0.67, False, DIA)]
    for i, v in enumerate(vistas):
        fila.paste(_img(v, P, P, filtro), (i * P, 0))
    if tipo == "tira":
        uno = (g[:128, 128:256], a[:128, 128:256])
        seis = (g[128:256, 128:256], a[128:256, 128:256])
        fila.paste(_img(simula(seis, col, br, True, DIA), 60, 60, Image.LANCZOS), (P * 4 + 4, 4))
        fila.paste(_img(simula(seis, col, br, True, NOCHE), 60, 60, Image.LANCZOS), (P * 4 + 4, 68))
        fila.paste(_img(simula(uno, col, br, True, NOCHE), 60, 60, Image.LANCZOS), (P * 4 + 4, 132))
        # los 16 cuadros en fila, de noche y de día
        cs = [(g[(i // 4) * 128:(i // 4 + 1) * 128, (i % 4) * 128:(i % 4 + 1) * 128],
               a[(i // 4) * 128:(i // 4 + 1) * 128, (i % 4) * 128:(i % 4 + 1) * 128]) for i in range(16)]
        gg = np.hstack([c[0] for c in cs])
        aa = np.hstack([c[1] for c in cs])
        an = P * 4 + 68
        ch = an // 16
        fila.paste(_img(simula((gg, aa), col, br, True, NOCHE), ch * 16, ch, Image.LANCZOS), (0, P))
        fila.paste(_img(simula((gg, aa), col, br, True, DIA), ch * 16, ch, Image.LANCZOS), (0, P + 68))
    else:
        fila.paste(_img(simula(ga, col, br, True, DIA), 60, 60, Image.LANCZOS), (P * 4 + 4, 4))
        fila.paste(_img(simula(ga, col, br, True, NOCHE), 60, 60, Image.LANCZOS), (P * 4 + 4, 68))
        fila.paste(_img(simula(ga, col, br * 0.67, False, DIA), 60, 60, Image.LANCZOS), (P * 4 + 4, 132))
    return fila


def hoja(nombres, archivo=None, P=256):
    """Hoja de revisión: por imagen, gris sobre negro | día (luz) | noche
    (luz) | día (tapando) | miniaturas de 60."""
    filas = [_fila(n, P) for n in nombres]
    cintas = REG[nombres[0]]["tipo"] == "cinta"
    if cintas:
        W = sum(f.width for f in filas) + 8 * (len(filas) - 1)
        H = max(f.height for f in filas)
        im = Image.new("RGB", (W, H), (40, 40, 40))
        x = 0
        for f in filas:
            im.paste(f, (x, 0))
            x += f.width + 8
    else:
        W = max(f.width for f in filas)
        H = sum(f.height for f in filas) + 6 * (len(filas) - 1)
        im = Image.new("RGB", (W, H), (40, 40, 40))
        y = 0
        for f in filas:
            im.paste(f, (0, y))
            y += f.height + 6
    archivo = archivo or os.path.join(SAL, "Fx_rev_%s.jpg" % nombres[0][2:])
    im.save(archivo, quality=92)
    return archivo
