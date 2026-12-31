# El sello de las dagas del escarabajo: el escarabajo de alas abiertas que empuja su sol, dentro de una corona de dagas.
import numpy as np
from efectos_base import fx
from efectos_px import _s, _sello, _gajo, _lleno, pon, rombo, tramo_m, poligono, dil, nativo, H, M, C, W


@fx("FxSelloDagas", "grande", familia="Dagas")
def sello_dagas():
    X, Y, r, t = _s()
    ax = np.abs(X)
    pon(t, (r >= 27.4) & (r < 29.4), W)                                              # el aro de afuera
    u, v = _gajo(X, Y, 18, 0.09)
    pon(t, (u >= 21.5) & (u < 27) & (v < 1.7 * (1 - (u - 21.5) / 5.5) + 0.4), C)     # dieciocho dagas hacia adentro
    u, v = _gajo(X, Y, 6, 0.09)
    pon(t, (u >= 18.5) & (u < 27) & (v < 2.2 * (1 - (u - 18.5) / 8.5) + 0.4), W)     # seis, más largas
    pon(t, (r >= 16.6) & (r < 17.6), M)
    for (bx, by), wd in (((14.5, -9.5), 2.3), ((15.5, -4.5), 2.3), ((14.5, 0.5), 2.1), ((11.5, 4.5), 1.9)):    # cuatro plumas por ala, hacia arriba
        pon(t, tramo_m(ax, Y, 3.5, 1.5, bx, by, wd), C)
        pon(t, tramo_m(ax, Y, 3.5 + (bx - 3.5) * 0.5, 1.5 + (by - 1.5) * 0.5, bx, by, wd), W)
        pon(t, tramo_m(ax, Y, 3.5, 1.5, bx, by, 0.9), W)
    cu = poligono(X, Y, [(0, -4), (4, -1.5), (4.6, 6), (2.6, 12), (0, 13.5), (-2.6, 12), (-4.6, 6), (-4, -1.5)])
    t[dil(cu, True) & ~cu] = 0
    _lleno(t, cu, C, W)
    t[(ax < 0.6) & (Y > 3.5) & (Y < 12.5)] = H                                        # la raya de las dos tapas
    t[(np.abs(Y - 3) < 0.6) & (ax < 4)] = H
    sol = np.hypot(X, Y + 10) < 4.3
    t[dil(sol, True) & ~sol & (Y < -4)] = 0
    pon(t, sol, W)                                                                    # el sol que empuja
    pon(t, tramo_m(ax, Y, 2.5, -3.5, 5, -7.5, 1.0), W)                                # las patas que lo sostienen
    return _sello(t)


nativo("FxSelloDagas")
