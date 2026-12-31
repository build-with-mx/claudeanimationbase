# El sello de la serpiente emplumada: un escudo de plumas. Dos hileras de veinte plumas encimadas, aro de grecas escalonadas y espiral.
import numpy as np
from efectos_base import fx
from efectos_px import _s, _sello, pon, nativo, H, M, C, W


def _hilera(t, r, a, n, r0, r1, fase, lleno, raya):
    f = np.mod(a / (2 * np.pi) * n + fase, 1)
    q = np.clip((r - r0) / (r1 - r0), 0, 1)
    hoja = (r >= r0) & (r < r1) & (np.abs(f - 0.5) < 0.5 * np.clip((1 - q) / 0.3, 0, 1) ** 0.8 + 0.02)
    pon(t, hoja, lleno)
    pon(t, hoja & ((q > 0.78) | (np.abs(f - 0.5) < 0.07)), raya)        # punta y raquis
    t[hoja & (f < 0.11)] = 0                                            # la rendija entre pluma y pluma


@fx("FxSelloSerpiente", "grande", familia="Serpiente")
def sello_serpiente():
    X, Y, r, t = _s()
    a = np.arctan2(Y, X)
    _hilera(t, r, a, 20, 19.5, 30, 0.0, M, W)                                             # la hilera de afuera
    _hilera(t, r, a, 20, 12, 23, 0.5, C, W)                                               # la de adentro, encima
    pon(t, (np.abs(r - 12) < 0.6) | (np.abs(r - 8.4) < 0.5), M)                           # el aro de las grecas
    g = np.mod(a / (2 * np.pi) * 10, 1)
    paso = np.floor((r - 8.9) / 0.9)
    pon(t, (r >= 8.9) & (paso < 3) & (np.abs(g - 0.5) < (3 - paso) * 0.13), W)
    esp = np.mod(r - 1.7 * (a + np.pi) / np.pi, 3.4)                                      # la espiral de viento
    pon(t, (r < 7.6) & (r > 1.2) & (esp < 1.1), C)
    pon(t, r < 1.6, W)
    return _sello(t)


nativo("FxSelloSerpiente")
