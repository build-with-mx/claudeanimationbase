# El sello de los puños del coloso: el corazón cuadrado en su marco, dentro de dos anillos de bloques.
import numpy as np
from efectos_base import fx
from efectos_px import _s, _sello, pon, tramo_m, nativo, H, M, C, W


@fx("FxSelloPunos", "grande", familia="Punos")
def sello_punos():
    X, Y, r, t = _s()
    a = np.arctan2(Y, X)
    c = np.maximum(np.abs(X), np.abs(Y))
    for r0, r1, n, giro, tono in ((25.5, 29.5, 18, 0.0, W), (18.5, 21.5, 11, 0.2, C)):   # dos anillos de bloques, con sus juntas
        f = np.mod((a + giro) / (2 * np.pi) * n, 1)
        pon(t, (r >= r0) & (r < r1) & (f > 0.12) & (f < 0.88), tono)
        pon(t, (r >= r0 + 1.2) & (r < r1 - 1.2) & (f > 0.3) & (f < 0.7), M)
    for j, (q, l) in enumerate(((0.3, 16.5), (1.2, 13), (2.05, 16), (2.9, 12.5), (3.8, 16.5), (4.6, 13.5), (5.5, 15.5))):   # siete grietas desiguales
        x0, y0, x1, y1 = np.cos(q) * 8.5, np.sin(q) * 8.5, np.cos(q) * l, np.sin(q) * l
        mx, my = (x0 + x1) / 2 - np.sin(q) * 1.6 * (1 if j % 2 else -1), (y0 + y1) / 2 + np.cos(q) * 1.6 * (1 if j % 2 else -1)
        pon(t, tramo_m(X, Y, x0, y0, mx, my, 1.7), C)
        pon(t, tramo_m(X, Y, mx, my, x1, y1, 1.3), C)
    t[(c < 8.6)] = 0
    pon(t, (c >= 6) & (c < 7.6), W)                                                      # el marco
    pon(t, c < 4.4, C)                                                                   # el corazón
    pon(t, c < 2.6, W)
    return _sello(t)


nativo("FxSelloPunos")
