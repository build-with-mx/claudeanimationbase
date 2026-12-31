# El sello de las cadenas del carcelero: una rueda de doce eslabones y, en medio, la placa con el ojo de la llave.
import numpy as np
from efectos_base import fx
from efectos_px import _s, _sello, pon, nativo, H, M, C, W


@fx("FxSelloCadenas", "grande", familia="Cadenas")
def sello_cadenas():
    X, Y, r, t = _s()
    a = np.arctan2(Y, X)
    n = 12
    f, par = np.mod(a / (2 * np.pi) * n, 1), np.mod(np.floor(a / (2 * np.pi) * n), 2) == 0
    pon(t, (r >= 22.5) & (r < 29.5) & par & (f > 0.04) & (f < 0.96), W)                  # los de frente: su marco…
    t[(r >= 24.5) & (r < 27.5) & par & (f > 0.2) & (f < 0.8)] = 0                        # …y su hueco
    pon(t, (r >= 25.2) & (r < 26.8) & (~par | (f < 0.2) | (f > 0.8)), C)                 # los de canto, que los unen
    g = np.mod(a / (2 * np.pi) * 9 + 0.3, 1)
    pon(t, (r >= 16.5) & (r < 18.5) & (g > 0.18), M)                                     # un aro de nueve tramos
    pon(t, (r >= 9.5) & (r < 11.5), C)                                                   # la placa
    ojo = (np.hypot(X, Y + 2.2) < 3.4) | ((Y > -2.2) & (Y < 6.2) & (np.abs(X) < 1.2 + (Y + 2.2) * 0.2))
    pon(t, ojo, W)
    return _sello(t)


nativo("FxSelloCadenas")
