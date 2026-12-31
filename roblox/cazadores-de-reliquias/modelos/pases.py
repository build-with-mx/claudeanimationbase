"""Las imagenes publicas del juego: el icono, las portadas y los dibujos de los dos exclusivos.

    python pases.py <carpeta de las fotos> <salida>

- El icono y las portadas son fotos de la vista pruebas/vistas/portada.luau, tomadas con ESCALA=2; aqui solo se dejan a su medida.
- Los dos exclusivos se arman con los dibujos del propio juego, en un lienzo de 64 x 64 puntos. Los guarda ventas.py, junto con lo demas que se
  vende con Robux.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

N = 64
Y, X = np.mgrid[0:N, 0:N].astype(float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
TRAMA = np.tile(BAYER, (N // 4, N // 4))
TINTA = (12, 10, 26)


def tonos(v, escala):
    """v de 0 a 1 -> color de la escala, con tramado en los cambios."""
    n = len(escala) - 1
    k = np.clip(np.floor(np.clip(v, 0, 1) * n + TRAMA), 0, n).astype(int)
    return np.array(escala, float)[k]


def chico(im):
    """Quita la ampliacion con la que se guardan los dibujos del juego."""
    a = np.asarray(im)
    for k in (8, 4, 3, 2):
        if a.shape[0] % k == 0 and all((a[i::k, j::k] == a[::k, ::k]).all() for i in range(k) for j in range(k)):
            return Image.fromarray(a[::k, ::k])
    return im


def cuadro(carpeta, nombre, i, veces=4):
    im = Image.open(Path(carpeta) / f"{nombre}.png").convert("RGBA")
    lado = im.width // veces
    return chico(im.crop(((i % veces) * lado, (i // veces) * lado, (i % veces + 1) * lado, (i // veces + 1) * lado)))


def solo_lo_grande(im):
    """Deja solo la figura principal: fuera chispas sueltas."""
    a = np.asarray(im).copy()
    libre = a[..., 3] > 90
    mejor, visto = None, np.zeros(libre.shape, bool)
    for j, i in zip(*np.nonzero(libre)):
        if visto[j, i]:
            continue
        pila, trozo = [(j, i)], []
        visto[j, i] = True
        while pila:
            y, x = pila.pop()
            trozo.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    q = (y + dy, x + dx)
                    if 0 <= q[0] < libre.shape[0] and 0 <= q[1] < libre.shape[1] and libre[q] and not visto[q]:
                        visto[q] = True
                        pila.append(q)
        if mejor is None or len(trozo) > len(mejor):
            mejor = trozo
    queda = np.zeros(libre.shape, bool)
    for q in mejor:
        queda[q] = True
    a[~queda] = 0
    return Image.fromarray(a)


def pega(L, im, cx, cy, tenue=1.0, tinte=None):
    a = np.asarray(im, float)
    h, w = a.shape[:2]
    x0, y0 = round(cx - w / 2), round(cy - h / 2)
    for j in range(max(0, -y0), min(h, N - y0)):
        for i in range(max(0, -x0), min(w, N - x0)):
            if a[j, i, 3] > 90:
                c = a[j, i, :3] * tenue
                if tinte is not None:
                    c = c * .35 + np.array(tinte) * .65
                L[y0 + j, x0 + i] = c


def silueta(m):
    g = m.copy()
    g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    return g


def katana(L, a, b, curva):
    """Katana de a (mango) a b (punta); el filo queda del lado de abajo."""
    a, b = np.array(a, float), np.array(b, float)
    u = (b - a) / np.linalg.norm(b - a)
    v = np.array([-u[1], u[0]])
    s = (X - a[0]) * u[0] + (Y - a[1]) * u[1]
    largo = np.linalg.norm(b - a)
    guarda = largo * .25
    k = np.clip((s - guarda) / (largo - guarda), 0, 1)
    t = (X - a[0]) * v[0] + (Y - a[1]) * v[1] + curva * k * k
    ancho = 2.1 * np.clip((largo - s) / 7.0, 0, 1) ** .55
    hoja = (s > guarda) & (s < largo) & (np.abs(t) <= ancho)
    mango = (s > 0) & (s <= guarda - 1) & (np.abs(t) < 1.6)
    disco = (np.abs(s - guarda) < 1.1) & (np.abs(t) < 4.0)
    pomo = (np.abs(s + .5) < 1.6) & (np.abs(t) < 2.6)
    todo = hoja | mango | disco | pomo
    tinta = silueta(todo)
    luz = silueta(tinta)
    halo = silueta(luz)
    L[halo] = L[halo] * .3 + np.array((30, 210, 160)) * .7
    L[luz] = (170, 255, 226)
    L[tinta] = TINTA
    r = t / np.maximum(ancho, .5)
    acero = np.zeros(L.shape)
    acero[:] = (178, 192, 222)
    acero[r < -.3] = (104, 116, 160)
    acero[r > .3] = (236, 244, 255)
    acero[r > .72] = (64, 230, 172)
    L[hoja] = acero[hoja]
    L[hoja & (np.abs((s % 13) - 6 - t * .8) < .8) & (r < .72)] = (255, 255, 255)
    L[disco | pomo] = (222, 150, 44)
    L[(disco | pomo) & (t < -.6)] = (255, 220, 118)
    L[disco & (t > 2.6)] = (152, 88, 34)
    L[mango] = (16, 84, 74)
    L[mango & (((s + t) % 4) < 1.4)] = (240, 236, 214)


def nube(semilla, celdas):
    """Ruido suave de 0 a 1."""
    rng = np.random.default_rng(semilla)
    g = rng.random((celdas + 2, celdas + 2))
    x, y = X / N * celdas, Y / N * celdas
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fy) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fy


def katana_del_dragon(carpeta):
    """El dragon de jade con la katana entre los dientes."""
    d = np.hypot(X - 32, Y - 27)
    L = tonos(1.05 - d / 42, [(7, 12, 28), (8, 24, 44), (8, 44, 62), (10, 74, 82), (16, 104, 100)])
    cabeza = cuadro(carpeta, "EstDragonCabeza", 9)
    pega(L, cabeza, 32, 25)
    dientes = L.copy()
    katana(L, (7, 53), (59, 33), 7.0)
    colmillo = (dientes.min(axis=2) > 200) & (Y > 29) & (Y < 41)
    L[colmillo] = dientes[colmillo]
    return L


def poder_del_cosmos(carpeta):
    d = np.hypot(X - 32, (Y - 31) * 1.1)
    v = 1.0 - d / 44 + (nube(5, 4) - .5) * .55 + (nube(8, 9) - .5) * .25
    L = tonos(v, [(8, 6, 26), (18, 10, 48), (36, 16, 84), (64, 26, 128), (104, 44, 176), (176, 62, 200)])
    rng = np.random.default_rng(11)
    for _ in range(60):
        x, y = rng.integers(5, N - 5, 2)
        L[y, x] = [(255, 255, 255), (150, 200, 255), (236, 150, 255)][rng.integers(0, 3)]
    pega(L, solo_lo_grande(cuadro(carpeta, "EstCosmosPlaneta", 0)), 32, 31)
    return L


def poli(puntos):
    """La mascara de un poligono en el lienzo."""
    from PIL import ImageDraw
    im = Image.new("1", (N, N), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in puntos], fill=1)
    return np.asarray(im, bool)


def pieza(L, m, color):
    """Pinta una pieza con su contorno de tinta."""
    L[silueta(m) & ~m] = TINTA
    L[m] = color


TURQUESA = [(12, 38, 72), (21, 90, 136), (26, 147, 184), (52, 207, 214), (127, 234, 216), (207, 248, 228)]
ESMERALDA = [(10, 62, 58), (18, 112, 86), (36, 164, 112), (96, 208, 142)]
CORAL = [(134, 47, 102), (216, 72, 106), (255, 126, 108), (255, 188, 150)]
ORO = [(122, 74, 26), (204, 144, 42), (248, 203, 74), (255, 238, 156)]
CREMA = [(156, 132, 96), (224, 204, 156), (250, 238, 204)]


def pluma_de_corona(L, a, b, ancho, tono, coral=.64):
    """Una pluma de la corona, de a (donde nace) a b (la punta): forma de hoja, raquis de oro y pico coral. Devuelve su mascara."""
    a, b = np.array(a, float), np.array(b, float)
    largo = np.linalg.norm(b - a)
    u = (b - a) / largo
    s = ((X - a[0]) * u[0] + (Y - a[1]) * u[1]) / largo
    t = -(X - a[0]) * u[1] + (Y - a[1]) * u[0]
    sc = np.clip(s, 0, 1)
    medio = ancho * np.where(sc < .62, .22 + .78 * (sc / .62) ** .8, (1 - sc) / .38) + .2   # angosta abajo, ancha a dos tercios, punta aguda
    m = (s > 0) & (s < 1) & (np.abs(t) < medio)
    pieza(L, m, tono[1])
    L[m & (t > 0)] = tono[2]                       # la mitad que mira a la luz
    L[m & (t > medio * .5)] = tono[3]
    if coral > 0:
        pico = m & (s > coral + .1 * np.abs(t) / np.maximum(medio, .1))
        L[pico] = CORAL[1]
        L[pico & (t > 0)] = CORAL[2]
        L[pico & (t > medio - 1.1)] = CORAL[3]     # el filo claro
        L[m & (np.abs(t) < .5) & (s > .1) & (s < .62)] = ORO[2]
    return m


def serpiente_emplumada(carpeta):
    """La cabeza de la serpiente emplumada, de perfil, con la corona echada hacia atras y el cuello dando vuelta por abajo.
    Devuelve el lienzo y la mascara de las puntas de la corona, que van por encima del aro."""
    # cielo de amanecer, muy tranquilo: noche, violeta y una franja coral baja
    L = tonos(np.clip((Y - 4) / 50, 0, 1) ** 1.25, [(14, 14, 44), (24, 20, 68), (44, 28, 94), (78, 40, 118), (126, 56, 128), (188, 82, 122), (236, 124, 112)])
    # el cuello: baja por detras de la cabeza y da vuelta por abajo
    nudos = np.array([(25, 35), (13, 38), (8, 47), (15, 55), (30, 57), (47, 57), (64, 60)], float)
    q = np.linspace(0, len(nudos) - 1, 160)
    i = np.clip(q.astype(int), 0, len(nudos) - 2)
    f = (q - i)[:, None]
    camino = nudos[i] * (1 - f) + nudos[i + 1] * f
    for _ in range(3):                             # se redondea
        camino[1:-1] = (camino[:-2] + camino[1:-1] * 2 + camino[2:]) / 4
    recorrido = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(camino, axis=0).T))])
    d = np.hypot(X[..., None] - camino[:, 0], Y[..., None] - camino[:, 1])
    k = d.argmin(axis=2)
    cerca = d.min(axis=2)
    rumbo = np.gradient(camino, axis=0)[k]
    lado = (X - camino[k, 0]) * rumbo[..., 1] - (Y - camino[k, 1]) * rumbo[..., 0]   # > 0: por dentro de la vuelta (la panza)
    lado = lado / np.maximum(np.hypot(rumbo[..., 0], rumbo[..., 1]), 1e-6)
    garganta = poli([(22, 37), (40, 40), (56, 45), (56, 50), (20, 50)])
    cuello = (cerca < 9.5) | garganta              # la quijada pasa directo a la panza
    panza = cuello & ((lado >= 4.6) | (garganta & (cerca >= 9.5)))
    pieza(L, cuello, TURQUESA[3])
    # plumas del cuello: dos hileras de tejas en pico que se enciman, grandes
    hilera = np.floor((lado + 9.5) / 7.05)
    v = np.abs((lado + 9.5) / 7.05 - hilera - .5)
    a_lo_largo = recorrido[k] / 9 + hilera * .5 + v
    cual = np.floor(a_lo_largo)
    paso = a_lo_largo - cual
    pluma = cuello & ~panza
    verde = ((cual * 2 + hilera) % 3 == 0) & (recorrido[k] > 30)
    L[pluma & (paso < .45)] = TURQUESA[2]          # el nacimiento, a la sombra de la pluma de antes
    L[pluma & (paso > .78) & (hilera == 0)] = TURQUESA[4]   # la punta, a la luz, en el lomo
    for tono_v, cond in ((ESMERALDA[1], paso < .45), (ESMERALDA[2], paso >= .45), (ESMERALDA[3], (paso > .78) & (hilera == 0))):
        L[pluma & verde & cond] = tono_v
    L[pluma & (paso < .14)] = TURQUESA[0]          # el filo de cada pluma
    L[panza] = CREMA[1]                            # la panza crema, con su filo de oro y sus franjas
    L[panza & (lado >= 7.6)] = CREMA[2]
    L[panza & (lado < 5.7) & (cerca < 9.5)] = ORO[2]
    L[panza & (lado >= 5.7) & (recorrido[k] % 5 < 1)] = CREMA[0]
    # la corona, por delante del cuello: abanico cerrado de plumas anchas y disparejas, echadas hacia atras y arriba
    corona = np.zeros((N, N), bool)
    for (ax, ay), grados, largo, ancho, tono in (((29, 25), 101, 17, 3.4, ESMERALDA), ((26, 27), 141, 23, 3.8, ESMERALDA),
                                                 ((24, 31), 181, 20, 3.6, ESMERALDA), ((27, 26), 121, 27, 4.2, TURQUESA[1:5]),
                                                 ((25, 29), 161, 26, 4.2, TURQUESA[1:5])):
        g = np.radians(grados)
        corona |= pluma_de_corona(L, (ax, ay), (ax + largo * np.cos(g), ay - largo * np.sin(g)), ancho, tono, .76 if tono is ESMERALDA else .64)
    encima = (corona | silueta(corona)) & (np.hypot(X - 31.5, Y - 31.5) > 28.5)
    # la hilera corta de delante, esmeralda oscura, tapa el nacimiento
    for (ax, ay), grados, largo in (((28, 25), 111, 7), ((26, 27), 131, 9), ((24, 29), 151, 8), ((23, 31), 171, 9)):
        g = np.radians(grados)
        pluma_de_corona(L, (ax, ay), (ax + largo * np.cos(g), ay - largo * np.sin(g)), 2.6, [ESMERALDA[0], ESMERALDA[0], ESMERALDA[1], ESMERALDA[1]], coral=0)
    # la quijada, apenas abierta
    quijada = poli([(28, 39), (44, 41.5), (55, 42.5), (56, 45), (53, 47), (34, 46), (27, 42)])
    pieza(L, quijada, TURQUESA[2])
    L[quijada & (Y < 43)] = TURQUESA[3]
    L[quijada & (Y >= 45)] = ORO[1]
    boca = poli([(30, 38), (57, 38), (56, 42.4), (44, 41.4), (30, 39)])
    pieza(L, boca, CORAL[0])
    L[boca & (Y >= 40) & (X > 40)] = CORAL[1]
    for x in (45, 50):                             # dos dientes de abajo, chicos
        L[41, x] = (255, 255, 255)
    # la cabeza
    cabeza = poli([(21, 28), (27, 22), (41, 22), (51, 26), (57, 29), (58, 35), (55, 38), (24, 39), (20, 34)])
    pieza(L, cabeza, TURQUESA[3])
    L[cabeza & (Y >= 33)] = TURQUESA[2]
    L[cabeza & (X < 27) & (Y >= 30)] = TURQUESA[2]
    frente = poli([(27, 22), (41, 22), (51, 26), (57, 29), (56, 31), (49, 28), (40, 25), (27, 25)])
    L[frente & cabeza] = TURQUESA[4]
    L[poli([(30, 22), (40, 22), (46, 24), (45, 25), (39, 23.6), (30, 23.6)]) & cabeza] = CREMA[2]   # las placas claras de la frente
    L[cabeza & (Y >= 37.5)] = ORO[2]               # el labio de oro
    L[cabeza & (X > 54) & (Y > 30) & (Y < 36)] = TURQUESA[4]   # la punta del hocico, a la luz
    L[31:33, 54:56] = TURQUESA[0]                  # la nariz
    for x, h in ((53, 3), (48, 2), (43, 1)):   # colmillos chicos y claros
        L[38:38 + h, x:x + 2] = (255, 255, 255)
        L[38 + h - 1, x + 1] = CREMA[1]
    # el ojo ambar: uno solo, almendrado, con la ceja que le hace sombra
    ex, ey = (X - 36.5) / 6.2, (Y - 30.5) / 3.9
    ojo = (np.abs(ey) < 1 - ex ** 2) & (Y >= 28)
    pieza(L, ojo, (255, 180, 60))
    L[ojo & (Y < 29)] = (255, 232, 140)            # el borde claro de arriba
    L[ojo & (Y >= 32)] = (226, 128, 36)
    L[ojo & (X >= 36) & (X < 38)] = TINTA          # la pupila rasgada
    L[29:31, 34:36] = (255, 255, 255)              # el punto de luz
    L[poli([(28, 24.5), (33, 24.5), (44, 26.8), (44, 28.8), (33, 27.6), (28, 26.6)])] = TURQUESA[1]   # la ceja
    return L, encima



if __name__ == "__main__":
    fotos, salida = Path(sys.argv[1]), Path(sys.argv[2])
    for escena in ("duelo", "guardian", "dragon", "leviatan"):
        for f in sorted(fotos.glob(f"*-{escena}.png"))[-1:]:
            im = Image.open(f).convert("RGB")
            if im.size != (1920, 1080):
                im = im.resize((1920, 1080), Image.LANCZOS)
            im.save(salida / f"portada-{escena}.png", optimize=True)
            print("portada", escena)
    for f in sorted(fotos.glob("*-icono.png"))[-1:]:
        im = Image.open(f).convert("RGB").crop((0, 0, 950, 950))  # de 1024 x 1024: el cubo casi llena el cuadro
        a = np.asarray(im, float)
        y, x = np.mgrid[-1:1:950j, -1:1:950j]
        fuera = np.clip((np.maximum(abs(x), abs(y) * 0.96) - 0.72) / 0.28, 0, 1)[..., None]  # la orilla se apaga: chiquito, el cubo se recorta mejor
        im = Image.fromarray((a * (1 - 0.62 * fuera)).astype(np.uint8))
        im.resize((512, 512), Image.LANCZOS).save(salida / "icono-del-juego.png", optimize=True)
        print("icono")
