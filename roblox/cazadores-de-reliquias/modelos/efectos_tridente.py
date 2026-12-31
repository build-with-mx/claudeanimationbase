# El sello del tridente del abismo: doce olas que dan la vuelta, tres hilos paralelos en tramos y, en medio, la concha con sus tres puntas.
import numpy as np
from efectos_base import fx
from efectos_px import _s, _sello, pon, nativo, H, M, C, W


@fx("FxSelloTridente", "grande", familia="Tridente")
def sello_tridente():
    X, Y, r, t = _s()
    a = np.arctan2(Y, X)
    n = 12
    f = np.mod(a / (2 * np.pi) * n, 1)
    cresta = 26.5 + 3.4 * np.sin(np.pi * f ** 1.6) ** 0.6
    pon(t, (r >= 25) & (r < cresta), C)                                                   # las olas, cargadas a un lado…
    pon(t, (r >= cresta - 1.2) & (r < cresta), W)                                         # …y su espuma
    for k, r0 in enumerate((21.5, 19, 16.5)):                                             # tres hilos paralelos, en nueve tramos
        pon(t, (np.abs(r - r0) < 0.6) & (np.mod(a / (2 * np.pi) * 9 + k * 0.33, 1) > 0.25), M if k != 1 else C)
    cy = 6.5                                                                              # la concha: un abanico abierto hacia arriba
    rc, ac = np.hypot(X, Y - cy), np.degrees(np.arctan2(-(Y - cy), X))
    abanico = (rc < 12) & (ac > 22) & (ac < 158)
    pon(t, abanico, C)
    pon(t, abanico & (rc > 10.4), W)
    t[abanico & (np.abs(np.mod(ac - 22, 19.43) - 9.7) > 8.6) & (rc > 2.5) & (rc < 10.4)] = 0  # sus costillas
    pon(t, (np.abs(X) < 3.2) & (np.abs(Y - cy - 1) < 1.2), W)                             # la bisagra
    for dx, h in ((-2.6, 4), (0, 6.5), (2.6, 4)):                                         # las tres puntas, juntas y paralelas
        pon(t, (np.abs(X - dx) < 0.8) & (Y < -6.5) & (Y > -6.5 - h), W)
    return _sello(t)


nativo("FxSelloTridente")
