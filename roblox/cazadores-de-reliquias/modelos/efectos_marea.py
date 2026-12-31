# El sello de luz de la marea (gris: el juego lo tiñe). Ondas y olas: nada de picos.
import numpy as np
from efectos_px import _s, _sello, pon, fx, nativo, H, M, C, W, PI


@fx("FxSelloMarea", "grande", familia="Marea")
def sello_marea():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    n = 11
    f = (th / (2 * PI) * n) % 1
    cresta = 26.2 + 3.3 * np.sin(PI * f ** 1.5) ** 0.6          # once lomos de ola, cargados hacia un lado
    pon(t, (r >= 25) & (r < cresta), M)
    pon(t, (r >= cresta - 1) & (r < cresta), W)
    pon(t, (r >= 24) & (r < 25.2), W)
    pon(t, np.abs(r - 20.3 - 1.1 * np.sin(th * 11)) < 0.6, C)   # dos ondas que dan la vuelta
    pon(t, np.abs(r - 17.0 - 1.1 * np.sin(th * 11 + 1.6)) < 0.6, M)
    pon(t, (r >= 13) & (r < 14.2), W)
    for r0, corte in ((10.2, 0.2), (7.2, -0.1)):                # ondas del centro, en tramos
        pon(t, (np.abs(r - r0) < 0.55) & (np.sin(th * 3 + r0) > corte), C)
    gota = (np.hypot(X, Y - 1.2) < 3.4) | ((Y < -0.5) & (Y > -6.2) & (np.abs(X) < 3.0 * (1 - np.clip((-0.5 - Y) / 5.7, 0, 1)) ** 0.8))
    pon(t, gota, W)                                             # la gota, con la punta hacia arriba
    return _sello(t)


nativo("FxSelloMarea")
