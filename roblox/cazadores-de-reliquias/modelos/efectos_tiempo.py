# El sello de luz del Tiempo (gris: el juego lo tiñe). Una carátula: doce marcas y dos manecillas que no hacen cruz.
import numpy as np
from efectos_px import _s, _sello, pon, fx, nativo, H, M, C, W, PI


def _seg(X, Y, bx, by):
    u = np.clip((X * bx + Y * by) / (bx * bx + by * by), 0, 1)
    return np.hypot(X - u * bx, Y - u * by)


@fx("FxSelloTiempo", "grande", familia="Tiempo")
def sello_tiempo():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    diente = np.cos(th * 16) > 0.2                               # aro con dieciséis dientes
    pon(t, (r >= 26) & (r < np.where(diente, 30, 27.6)), M)
    pon(t, (r >= 24.6) & (r < 26), W)
    hora = (th / (2 * PI) * 12 + 0.5) % 1 - 0.5                 # doce marcas, cuatro más largas
    larga = np.abs((th / (2 * PI) * 4 + 0.5) % 1 - 0.5) < 0.17
    pon(t, (np.abs(hora) < 0.1) & (r >= np.where(larga, 16.5, 19.5)) & (r < 23), C)
    pon(t, (r >= 12.4) & (r < 13.2), M)
    pon(t, _seg(X, Y, 0, -17) < 0.9, W)                          # las doce…
    pon(t, _seg(X, Y, 8.2, 4.7) < 1.2, W)                        # …y las cuatro
    pon(t, r < 2.4, W)
    return _sello(t)


nativo("FxSelloTiempo")
