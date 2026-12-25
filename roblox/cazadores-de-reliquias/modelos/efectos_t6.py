# Tanda 6: el Leviatán. Su sello (el ojo del abismo visto desde arriba), la cinta de agua que dejan su cola y sus tentáculos, y lo que se
# adivina de él bajo el agua.
# Uso:  python -I efectos_t6.py   -> pinta éstas, rehace efectos.json y sus hojas de revisión
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from efectos_base import fx, ruido, azar_px, sal, contorno
from efectos_t1 import malla_cinta, acaba_cinta, aro_m, acaba_sello
from efectos_t2 import dy_env
from efectos_t3 import base, loc, A, M, F

PI = np.pi
mx = np.maximum


# ------------------------------------------------------------ FxSelloAbismo
def _glifos_mar(r, th, R0, R1, celdas, sem, giro=0.0):
    """Letras inventadas del fondo del mar: anzuelos, olitas, tridentes, ojos y burbujas entre dos radios."""
    rng = np.random.RandomState(sem)
    s = 2 * PI / celdas
    a = (th - giro) % (2 * PI)
    i = np.floor(a / s).astype(int) % celdas
    da = (a - (i + 0.5) * s) * (R0 + R1) / 2          # pixeles a lo ancho de la celda
    dr = r - (R0 + R1) / 2                            # pixeles a lo alto (hacia afuera)
    alto = (R1 - R0) / 2 - 1.0
    tipo = rng.randint(0, 6, celdas)[i]
    lado = (rng.randint(0, 2, celdas)[i] * 2 - 1)
    da = da * lado
    ad, adr = np.abs(da), np.abs(dr)
    m = np.zeros(r.shape, bool)
    # anzuelo: palo y media vuelta abajo
    m |= (tipo == 0) & (((np.abs(da + 1.6) < 0.8) & (dr > -alto + 2) & (dr < alto)) | ((np.abs(np.hypot(da - 0.4, dr + alto - 2.2) - 2.0) < 0.8) & (dr < -alto + 2.4)))
    # olita: dos tejas
    m |= (tipo == 1) & (np.abs(np.hypot(ad - 1.9, dr + 0.4) - 1.9) < 0.8) & (dr > -0.6) & (adr < alto)
    # tridente
    m |= (tipo == 2) & (((ad < 0.8) & (adr < alto)) | ((np.abs(ad - 2.6) < 0.8) & (dr > -0.5) & (dr < alto)) | ((np.abs(dr + 0.5) < 0.8) & (ad < 3.2)))
    # ojo: rombo con su punto
    m |= (tipo == 3) & ((np.abs(ad * 0.9 + adr - min(alto, 3.6)) < 0.8) | (np.hypot(da, dr) < 1.0))
    # burbujas: una grande y una chica
    m |= (tipo == 4) & ((np.abs(np.hypot(da + 1.2, dr + 1.2) - 1.9) < 0.75) | (np.hypot(da - 2.0, dr - 2.2) < 1.1))
    # marea: tres rayas que se acortan
    m |= (tipo == 5) & (((np.abs(dr + alto - 1.0) < 0.8) & (ad < 3.2)) | ((np.abs(dr) < 0.8) & (ad < 2.2)) | ((np.abs(dr - alto + 1.0) < 0.8) & (ad < 1.1)))
    return m & (ad < s * (R0 + R1) / 4 - 0.6)


@fx("FxSelloAbismo", "grande", familia="Hielo", nota="el ojo mira hacia arriba de la imagen; las olas del aro giran como las manecillas")
def sello_abismo():
    X, Y, r, th, h = base()
    # dos aros de letras
    h = mx(h, A * aro_m(r, 113, 3.0))
    h = mx(h, M * _glifos_mar(r, th, 101.5, 111.5, 28, 61))
    h = mx(h, M * aro_m(r, 100, 1.6))
    h = mx(h, M * _glifos_mar(r, th, 89.5, 99, 23, 67, giro=0.09))
    h = mx(h, A * aro_m(r, 87.5, 3.0))
    # aro de olas con gancho: lomo que sube, cresta que se enrosca; una grande y una chica
    n_olas = 10
    h = mx(h, M * aro_m(r, 63.5, 1.6))
    for i in range(n_olas):
        a = i * 2 * PI / n_olas + 0.12
        k = 1.0 if i % 2 == 0 else 0.76
        U, V = loc(X, Y, 64.3 * np.cos(a), 64.3 * np.sin(a), a + PI / 2)     # U a lo largo del aro, V hacia adentro
        U, V = U / k, -V / k                                                 # V hacia afuera
        top = 16.0
        lomo = top * sal(U, -22, -1) ** 1.3
        cuerpo = (U > -22) & (U <= 0) & (V > 0) & (V < lomo)
        h = np.where(cuerpo & (h < F), F, h)
        h = mx(h, A * ((U > -22) & (U <= 0.5) & (np.abs(V - lomo) < 1.5 / k)))
        ro, fi = np.hypot(U, V - (top - 7.5)), np.arctan2(V - (top - 7.5), U)   # el gancho: espiral que se cierra
        av = (PI / 2 - fi) % (2 * PI)                                           # 0 arriba, crece hacia adelante y abajo
        R = 7.5 - 3.4 * av / (1.45 * PI)
        h = mx(h, A * ((av < 1.45 * PI) & (np.abs(ro - R) < 1.5 / k)))
        h = mx(h, M * (np.hypot(U - 12.5, V - 3.5) < 1.6 / k))                  # la gota que salta
        h = mx(h, M * (np.hypot(U - 16.5, V - 8.0) < 1.1 / k))
    # seis ojos chicos, con la rendija hacia el centro
    h = mx(h, M * aro_m(r, 58.5, 1.6))
    for i in range(6):
        a = i * PI / 3 + PI / 6
        U, V = loc(X, Y, 45.0 * np.cos(a), 45.0 * np.sin(a), a + PI / 2)     # U a lo ancho, V radial
        ojo = np.abs(V) < 6.6 * np.clip(1 - (U / 10.5) ** 2, 0, 1) ** 0.8
        h = np.where(ojo, F, h)
        h = mx(h, A * contorno(ojo, 2))
        h = mx(h, A * ((np.abs(U) < 1.3 * np.clip(1 - (V / 5.0) ** 2, 0, 1) + 0.25) & (np.abs(V) < 4.4)))
        b = a + PI / 6                                                       # entre ojo y ojo, una burbuja
        h = mx(h, M * (np.abs(np.hypot(X - 45.0 * np.cos(b), Y - 45.0 * np.sin(b)) - 2.4) < 0.8))
    # el ojo grande: párpados de almendra, iris rayado y la rendija
    parp = np.abs(Y) < 23.0 * np.clip(1 - (X / 35.0) ** 2, 0, 1) ** 0.75
    h = np.where(parp, 0, h)
    h = np.where(parp, F, h)
    h = mx(h, A * contorno(parp, 3))
    h = mx(h, A * ((np.abs(Y) < 1.2) & (np.abs(X) > 33) & (np.abs(X) < 39)))          # lagrimales
    iris = r < 19.5
    h = mx(h, A * (aro_m(r, 19.5, 2.4) & parp))
    rayas = (np.abs(((th / (2 * PI) * 16) % 1.0) - 0.5) * r * 2 * PI / 16 < 0.9) & (r > 8.5) & (r < 16.5)
    h = mx(h, M * (rayas & iris))
    rend = np.abs(X) < 5.2 * np.clip(1 - (Y / 16.5) ** 2, 0, 1) ** 0.8
    h = np.where(rend, A, h)
    h = np.where(contorno(rend | (np.abs(X) < 7.2 * np.clip(1 - (Y / 18.5) ** 2, 0, 1) ** 0.8), 2) & ~rend, 0, h)   # un filo oscuro alrededor de la rendija
    return acaba_sello(h)


# ------------------------------------------------------------ FxCintaMarea
# Lámina de agua. Orilla de afuera (izquierda) de espuma blanca rota, cuerpo con vetas en diagonal, y a la derecha se deshace en hilos y cuadritos.
@fx("FxCintaMarea", "cinta", continua=True, familia="Hielo", nota="la orilla izquierda es la de afuera (la espuma); empata a lo largo")
def cinta_marea():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    x = X - 3.0
    h = np.zeros((m, n))
    fila4 = np.floor(Y / 4)
    fila2 = np.floor(Y / 2)
    # hasta dónde llega el cuerpo en cada renglón (escalones de 4)
    orilla = np.round(28 + 14 * ruido(fila4 * 14 / 64, 0 * Y, 3, pu=14) + 6 * ruido(fila4 * 58 / 64, 0 * Y + 4, 5, pu=58))
    dentro = (x >= 0) & (x < orilla)
    cuerpo = 0.5 - 0.3 * np.clip(x / 44.0, 0, 1) + 0.1 * (ruido(np.floor(X / 4) * 0.8, fila4 * 38 / 64, 8, pv=38) - 0.5)
    h = mx(h, dentro * cuerpo)
    # vetas en diagonal: gruesas cada 64, finas cada 32, cortadas a trozos
    for paso, grueso, cal, sem in ((64, 4.0, 0.80, 11), (32, 2.0, 0.64, 14), (64, 2.0, 0.58, 17)):
        fase = (Y + x * 1.5 + sem * 9) % paso
        roto = ruido(np.floor((Y + x * 1.5) / paso) % (m // paso) * 3 + 0.5, np.floor(x / 6) * 0.9, sem, pu=3 * m // paso) > 0.3
        h = mx(h, dentro * roto * (fase < grueso) * cal * (1 - 0.45 * np.clip(x / 44.0, 0, 1)))
    # la espuma de la orilla: blanca, de ancho disparejo y con huecos
    ancho = 2 + np.round(6 * ruido(fila4 * 51 / 64 + 0.3, 0 * Y, 21, pu=51) ** 1.6)
    hueco = ruido(fila4 * 35 / 64, 0 * Y + 2, 23, pu=35) < 0.3
    h = mx(h, 0.76 * (x >= 0) * (x < ancho + 2) * ~hueco)
    h = mx(h, 1.0 * (x >= 0) * (x < ancho) * ~hueco)
    h = np.where(hueco & (x >= 0) & (x < 3), 0.3, h)
    # borbotones que se meten al cuerpo desde la espuma
    rng = np.random.RandomState(66)
    for i in range(16):
        px, py, t = rng.uniform(7, 17), rng.uniform(0, m), rng.choice([1.0, 1.0, 2.0])
        h = mx(h, (0.8 + 0.2 * rng.rand()) * (np.abs(x - px) < t) * (np.abs(dy_env(Y, py, m)) < t))
    # a la derecha se deshace: hilos que siguen de largo y cuadritos sueltos
    hilo = ruido(Y * 212 / 256, 0 * Y + 7, 31, pu=212)
    largo = orilla + np.round(22 * np.clip(hilo - 0.45, 0, 1) / 0.55)
    h = mx(h, (hilo > 0.62) * (x >= orilla - 6) * (x < largo) * (0.5 - 0.3 * np.clip((x - orilla) / 22.0, 0, 1)))
    come = ruido(np.floor(X / 2) * 0.9, fila2 * 115 / 128, 37, pv=115) < sal(x, orilla - 12, orilla + 1) * 0.62
    h = np.where(come & (x > ancho + 3) & (x < orilla), 0, h)
    for i in range(34):
        px, py, t = rng.uniform(26, 57), rng.uniform(0, m), rng.choice([1.0, 1.0, 1.0, 2.0])
        h = mx(h, (0.34 + 0.4 * rng.rand()) * (1 - 0.5 * (px - 26) / 31) * (np.abs(x - px) < t) * (np.abs(dy_env(Y, py, m)) < t))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.5, 1.0), halo2=(10.0, 0.4))


# ------------------------------------------------------------ FxSerpiente y FxSombra
# Lo que se adivina bajo el agua. No son luz: son manchas (se tiñen casi de negro y tapan). El detalle va en la transparencia.
def _amplia(m, k):
    return np.repeat(np.repeat(m, k, 0), k, 1)


@fx("FxSerpiente", "cinta", familia="Hielo", nota="el Leviatán nadando, visto desde arriba: la cabeza arriba, la cola abajo; mancha oscura, no luz")
def serpiente():
    n, m = 64, 256
    y = np.arange(m) + 0.5
    X = np.abs(np.arange(n) + 0.5 - n / 2)[None, :].repeat(m, 0)
    Y = y[:, None].repeat(n, 1)
    # medio ancho del cuerpo en cada renglón: hocico, quijadas, cuello, lomo y cola que adelgaza
    w = np.interp(y, [3, 8, 22, 34, 44, 58, 74, 110, 150, 190, 222, 236], [0, 4, 7.5, 12, 11, 7, 8, 11.5, 11, 7.5, 3.5, 2.5])
    w = np.round(w * 0.5) * 2
    cuerpo = X < w[:, None]
    # la gola: cinco varillas a cada lado con su tela
    for (y0, y1, largo) in ((30, 22, 27), (35, 32, 30), (40, 44, 29), (45, 54, 24), (49, 62, 18)):
        f = np.clip((X - 8) / (largo - 8), 0, 1)
        cuerpo |= (X < largo) & (np.abs(Y - (y0 + (y1 - y0) * f)) < 2.6 * (1 - f) + 0.8)
    tela = (X < 22 - np.abs(Y - 40) * 0.45) & (Y > 27) & (Y < 58)
    # espinas a los lados del lomo, echadas hacia atrás
    for i in range(12):
        b = 70 + i * 12
        q = np.interp(b, y, w)
        largo = 7.5 * (1 - abs(i - 4) / 13)
        f = np.clip((X - q + 2) / (largo + 2), 0, 1)
        cuerpo |= (X >= q - 2) & (X < q + largo) & (np.abs(Y - (b + 7 * f)) < 3.2 * (1 - f) + 0.5)
    # la aleta de la cola: media luna
    f = np.clip((X - 1) / 21, 0, 1)
    cuerpo |= (X < 22) & (Y > 226 + 14 * f ** 1.5 + 2 * f) & (Y < 238 + 14 * f ** 0.8)
    a = np.where(cuerpo, 0.93, np.where(tela, 0.62, 0.0))
    # el lomo: una fila de placas en punta, por donde se ve algo de luz
    for i in range(16):
        b = 62 + i * 10.5
        q = np.interp(b, y, w) * 0.42
        a = np.where((X < q) & (np.abs(Y - (b + X * 0.9)) < 1.2), 0.5, a)
    a = np.where((np.abs(X - 5.5) < 1.6) & (np.abs(Y - 25) < 2), 0.25, a)      # los ojos
    # orilla comida por el agua, de a cuadritos
    come = azar_px(n // 2, m // 2, 91)
    a = np.where((_amplia(come, 2) > 0.86) & contorno(cuerpo, 2), 0.3, a)
    a = _amplia(a, 2)
    return np.ones_like(a), a


@fx("FxSombra", "grande", familia="Hielo", nota="mancha redonda de orilla rota: algo sube desde abajo; no es luz")
def sombra():
    n = 64
    c = np.arange(n) + 0.5 - n / 2
    X, Y = np.meshgrid(c, c)
    r, th = np.hypot(X, Y), np.arctan2(Y, X)
    i = (th / (2 * PI) * 18) % 18
    borde = 25.5 + 4.5 * (ruido(i * 1.0, 0 * i, 7, pu=18) - 0.5) * 2 + 2.0 * (np.abs((i % 1) - 0.5) * 2 - 0.5)
    a = np.where(r < borde - 5, 0.94, np.where(r < borde, 0.72, 0.0))
    a = np.where((r >= borde) & (r < borde + 2.2) & (azar_px(n, n, 5) > 0.55), 0.5, a)
    a = np.where((r < borde - 5) & (r > borde - 8) & (azar_px(n, n, 6) > 0.7), 0.72, a)
    a = _amplia(a, 4)
    return np.ones_like(a), a


if __name__ == "__main__":
    import efectos
    efectos.main(["FxSelloAbismo", "FxCintaMarea", "FxSerpiente", "FxSombra"])
