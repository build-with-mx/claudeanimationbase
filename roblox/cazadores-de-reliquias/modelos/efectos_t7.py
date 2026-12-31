# La cortina de aura que cierra la entrada de cada jefe: dos telas de luz que empatan por los cuatro lados (el piso es el borde de ARRIBA de la
# imagen, así que las lenguas apuntan hacia abajo) y la cara de cada jefe hecha de luz, sacada de su icono.
import json
import os

import numpy as np
from PIL import Image

from efectos_base import AQUI, fx, acaba, ruido
from efectos_px import C, CH_, CW, H, M, W, _cinta, borde, cierra, corridas, lienzo, limpia, nativo, pon, tonos

PI = np.pi


def cierra_tela(t, halo=(5.0, 0.45)):
    """Como una cinta, pero sin orillas: se repite también hacia los lados."""
    g, a = tonos(np.hstack([t, t, t]))
    g, a = acaba(g, a, 8, halo=halo, lados=False, puntas=False, envuelve_y=True)
    n = t.shape[1] * 8
    return g[:, n:2 * n], a[:, n:2 * n]


def _dx(X, cx):
    """Distancia de lado, dando la vuelta."""
    return (X - cx + CW / 2) % CW - CW / 2


def _dy(Y, y0):
    return (Y - y0) % CH_


# ---------------------------------------------------------------- FxCortina: la tela de atrás. Tapa casi todo: un pliegue por tira, con vetas que suben
@fx("FxCortina", "cinta", continua=True, familia="Runas", nota="empata por los cuatro lados; el piso es el borde de arriba")
def cortina():
    X, Y, t = _cinta()
    onda = np.round(1.2 * np.sin(2 * PI * Y / 64) + 0.8 * np.sin(2 * PI * Y / 32 + 1.3)).astype(int)
    xo = (X + onda) % CW
    lomo = 0.5 + 0.5 * np.cos(2 * PI * (xo - 7.5) / CW)                                # la luz cae en el lomo del pliegue
    gruesa = np.take_along_axis(np.repeat(corridas(74, CW // 2, CH_, 9, 22), 2, 1), xo, 1)
    fina = np.take_along_axis(corridas(75, CW, CH_, 4, 11), xo, 1)
    h = 0.16 + 0.42 * lomo + 0.42 * (gruesa - 0.5) + 0.16 * (fina - 0.5) * (gruesa > 0.5)
    t[:] = H
    t[h >= 0.36] = M
    t[h >= 0.66] = C
    t[(h >= 0.74) & (fina > 0.8)] = W
    t[(h < 0.0) & (fina < 0.5)] = 0                                                     # rendijas por las que se ve afuera
    return cierra_tela(t)


# ---------------------------------------------------------------- FxCortinaLengua: la de adelante. Lenguas sueltas que suben, con aire entre ellas
@fx("FxCortinaLengua", "cinta", continua=True, familia="Runas", nota="empata por los cuatro lados; el piso es el borde de arriba")
def cortina_lengua():
    X, Y, t = _cinta()
    #        x   y0  largo ancho dobla
    lenguas = [(3.0, 2, 30, 3.4, 1.6), (11.0, 17, 34, 3.8, -1.8), (6.5, 36, 26, 3.0, 1.4), (14.5, 48, 28, 3.2, -1.4),
               (8.0, 6, 13, 1.9, -0.8), (0.0, 30, 14, 1.9, 0.9), (12.0, 57, 11, 1.6, 0.6), (3.5, 45, 12, 1.7, -0.7)]
    for tono, encoge, corta in ((H, 0.0, 1.0), (M, 0.9, 0.94), (C, 1.7, 0.8), (W, 2.5, 0.55)):
        for cx, y0, L, an, dob in lenguas:
            al = _dy(Y, y0) / L
            d = _dx(X, cx + dob * np.sin(np.clip(al, 0, 1) * PI * 1.4))
            med = an * np.clip(np.sin(np.clip(al, 0, 1) ** 0.62 * PI), 0, 1) ** 0.75   # panza abajo, punta larga arriba
            pon(t, (al >= 0) & (al < corta) & (np.abs(d) < med - encoge), tono)
    limpia(t, env=True)
    rng = np.random.RandomState(73)
    for _ in range(10):                                                                # chispas sueltas
        x, y = rng.randint(CW), rng.randint(CH_)
        if t[y, x] == 0:
            t[y, x] = C
            t[(y + 1) % CH_, x] = max(t[(y + 1) % CH_, x], M)
    return cierra_tela(t, halo=(4.0, 0.5))


# ---------------------------------------------------------------- las caras
COLUMNAS = 16  # las de la lámina de iconos: la misma que en iconos.py


def _casilla(nombre):
    orden = [x["nombre"] for x in sorted(json.load(open(os.path.join(AQUI, "datos/iconos_lista.json"), encoding="utf-8")), key=lambda x: x["celda"])]
    i = orden.index(nombre)
    im = Image.open(os.path.join(AQUI, "imagenes/Iconos.png")).convert("RGBA")
    n = im.width // COLUMNAS
    x, y = i % COLUMNAS * n, i // COLUMNAS * n
    return np.asarray(im.crop((x, y, x + n, y + n)).resize((32, 32), Image.NEAREST), float) / 255


def _faraon(t):
    """De lejos el tocado se comía la cara: el tocado se apaga y los ojos y la barba se agrandan."""
    y, x = np.mgrid[:32, :32]
    rostro = (x >= 9) & (x <= 22) & (y >= 9) & (y <= 24)
    cobra = (x >= 13) & (x <= 18) & (y <= 8)
    t[~rostro & ~cobra & (t > 0)] -= 1
    for x0 in (10, 19):
        t[13:15, x0:x0 + 3] = W
    t[24:30, 14:18] = np.array([C, M, C, M, C, M])[:, None]


RETOQUES = {"JefeFaraon": _faraon}


def cara(nombre, tonos_):
    """El icono en cuatro tonos de luz: qué color del dibujo le toca a cada tono. El contorno y lo negro se quedan sin luz."""
    im = np.round(_casilla(nombre) * 255).astype(int)
    t = lienzo(32)
    for tono, lista in tonos_.items():
        for c in lista.split():
            t[(im[..., 3] > 128) & (im[..., :3] == [int(c[i:i + 2], 16) for i in (0, 2, 4)]).all(-1)] = tono
    RETOQUES.get(nombre, lambda _: None)(t)
    return cierra(t, 8, 256, halo=(7.0, 0.55), halo2=(18.0, 0.3), margen=2, fundido=6)


CARAS = {
    "Piedra": {W: "fff0a0 d2fff6", C: "62e8d8 f8cb4a f0e1b6 d3ba8a", M: "a98a62 d98f27 86d84e", H: "6b4f3e 8f4a1c"},
    "Alba": {W: "ff8cb4 f4ead0 ffffff", C: "f8cb4a e0488c d6c6a6", M: "d98f27", H: "8f4a1c 141c5c 8a7672"},
    "Faraon": {W: "fff4b0 96eb5a f0564a ffffff", C: "f8cb4a", M: "d98f27", H: "3d62d8 8f4a1c"},
    "Automata": {W: "ffa028 ffe078 f4d08a ffffff", C: "5cc0a0 d0964c 86d84e", M: "9c6234 2f8478", H: "5a3420 1c4a4a"},
    "Guerra": {W: "ff7a1e fff4b0 ffd250", C: "f8cb4a d98f27 e6dcc0 f0564a", M: "8f4a1c 5c4a94 b8aa92 c2263a", H: "3a2c6a 1c1638 6e5c5c 6e1426"},
    "Fenix": {W: "fff27a ffdc50 ffb08a ffffff", C: "ff821e f8cb4a d98f27 f0564a", M: "c2263a 8f4a1c", H: "b0301a 6e1426"},
    "Leviatan": {W: "ffffff 6ae8ff 7fd4e0 f8cb4a", C: "2f8cae 5cc0a0 e6dcc0 d98f27 f0564a", M: "1f5a7c 2f8478", H: "12304e 1c4a4a 8f4a1c 6e1426"},
    "Dragon": {W: "baffdf a868ff e2c4ff ffffff", C: "2be0a8 f8cb4a e6dcc0", M: "17a07c b8aa92 d98f27", H: "0d5a55 6e5c5c 8f4a1c"},
    "Dios": {W: "fff4b0 ffffff d8e4ff 6ae8ff", C: "f8cb4a 3d62d8", M: "d98f27 3448b0 2438a6", H: "1e2a7a 8f4a1c 141c5c"},
}
for _n, _d in CARAS.items():
    fx("FxCara" + _n, "grande", familia="Runas", nota="la cara de su jefe, hecha de luz")(lambda n=_n, d=_d: cara("Jefe" + n, d))

nativo("FxCortina", "FxCortinaLengua", *("FxCara" + n for n in CARAS))
