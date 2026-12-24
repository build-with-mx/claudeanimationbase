# Tanda 4: lo que hizo falta al ponerlos en el juego.
import numpy as np
from efectos_base import *  # noqa: F401,F403
from efectos_base import fx, ruido, azar_px, sal
from efectos_t1 import malla_cinta, acaba_cinta, fin_puntas, mx


# ------------------------------------------------------------ FxCintaTajo
# Tajo lleno: media luna gruesa que se lee de lejos y de día. Filo blanco ancho, cuerpo en escalones y borde de adentro deshilachado.
@fx("FxCintaTajo", "cinta", familia="Espada")
def cinta_tajo():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    yn = Y / (m - 1)                                   # 0 cola .. 1 punta
    x0 = 3.0
    lomo = np.clip(yn / 0.66, 0, 1) ** 0.8 * np.clip((1 - yn) / 0.34, 0, 1) ** 0.55
    anc = 57 * lomo
    xn = (X - x0) / np.maximum(anc, 1e-3)              # 0 filo .. 1 borde de adentro
    fleco = 0.30 * ruido(0 * X + 5, Y * 0.10, 4) + 0.22 * ruido(X * 0.05, Y * 0.03, 8)
    den = (X >= x0) & (xn < 1 - fleco)
    veta = ruido(X * 0.5, Y * 0.02, 12)
    h = den * (0.26 + 0.62 * np.clip(1 - xn / 0.86, 0, 1) ** 1.15) * (0.82 + 0.3 * veta)
    gf = np.maximum(1.5, anc * 0.17)
    filo = (X >= x0) & (X < x0 + gf) & (anc > 1.2)
    h = mx(h, filo * 1.0)
    # rayas claras que corren con el tajo
    raya = (ruido(X * 1.1 + 9, Y * 0.012, 31) > 0.70) & den & (xn > 0.24)
    h = mx(h, raya * 0.62 * (0.5 + 0.5 * yn))
    # la cola se corta en trazos
    cola = np.clip((0.34 - yn) / 0.34, 0, 1)
    h = h * ~((ruido(X * 0.6 + 2, Y * 0.05, 17) < 0.95 * cola) & (cola > 0))
    az = azar_px(n, m, 40)
    h = mx(h, ((az > 0.992) & (X > x0) & (xn < 1.25) & (xn > 0.8)) * 0.55)
    g, a = acaba_cinta(np.clip(h, 0, 1), halo=(3.0, 0.9), halo2=(8.0, 0.3))
    return fin_puntas(g, a, arriba=10, abajo=4)
