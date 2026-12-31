# El sello de luz de la selva (gris: el juego lo tiñe). Hojas redondas y una flor de ocho pétalos: nada de picos.
import numpy as np
from efectos_px import _s, _sello, pon, fx, nativo, H, M, C, W, PI


@fx("FxSelloJungla", "grande", familia="Jungla")
def sello_jungla():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    n = 12
    f = (th / (2 * PI) * n) % 1
    lomo = 25.2 + 4.4 * np.sin(PI * f) ** 0.8                  # doce hojas redondas por fuera
    pon(t, (r >= 24.5) & (r < lomo), M)
    pon(t, (r >= lomo - 1) & (r < lomo), W)
    pon(t, (r >= 24.5) & (r < lomo - 1) & (np.abs(f - 0.5) < 0.07), C)   # su nervio
    pon(t, (r >= 23.3) & (r < 24.6), W)
    pon(t, np.abs(r - 20.2 - 1.2 * np.sin(th * 12)) < 0.6, C)   # la enredadera
    pon(t, (r >= 16.2) & (r < 17.3), W)
    g = (th / (2 * PI) * 8) % 1                                 # ocho pétalos redondos
    petalo = 5.2 + 9.6 * np.sin(PI * g) ** 0.55
    pon(t, (r < petalo) & (r >= 4.6), M)
    pon(t, (r < petalo) & (r >= petalo - 1.1), W)
    pon(t, (r >= 3.4) & (r < 4.6), C)
    pon(t, r < 2.6, W)
    return _sello(t)


nativo("FxSelloJungla")
