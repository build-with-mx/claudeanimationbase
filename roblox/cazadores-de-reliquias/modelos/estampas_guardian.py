# La estampa propia del Guardián del Templo: su golpe revienta en cubos de piedra con sus signos, sin marcos (todo lo demás es de las runas).
import numpy as np
from estampas_base import *
from estampas_runas import P, R, cubo


@estampa("EstGuardianEstalla", amplia=2, nota="el golpe del Guardián: un fogonazo de oro disparejo y sus cubos de piedra, con signos turquesa, que salen volando y caen")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    r = np.random.RandomState(41)
    if i <= 1:  # el fogonazo, con puntas disparejas
        g = (17, 26)[i]
        for j in range(9):
            a = (j + r.uniform(-0.25, 0.25)) / 9 * 2 * np.pi + 0.3
            pico(L, x0, y0, a, 1, g * r.uniform(0.75, 1.15), 4.6, 2, R)
            pico(L, x0, y0, a, 1, g * 0.68, 2.6, 0, R)
        disco(L, x0, y0, g * 0.42, 0, R)
        L.contorno(R, 4)
        return
    crece = 1 - (1 - np.clip((t - 0.04) / 0.36, 0, 1)) ** 2.6
    for j in range(11):  # las rachas de oro que se quedan atrás de los cubos
        a, lejos, w, nace = (j + r.uniform(-0.3, 0.3)) / 11 * 2 * np.pi, r.uniform(21, 31), r.uniform(3.6, 6.2), r.uniform(0, 0.05)
        k = np.clip((t - 0.06 - nace) / 0.44, 0, 1)
        if k < 1:
            for g, tono in ((1.0, 4), (0.7, 3), (0.4, 1)):
                pico(L, x0, y0 + 3 * k, a, lejos * 0.75 * k ** 1.4, lejos * crece, w * (1 - 0.65 * k) * g, min(5, tono + int(k * 1.6)), R)
    piezas = []
    for j in range(19):  # unos llegan lejos y otros se quedan cerca: que sea un montón volando, no un collar
        a = j * 2.399 + r.uniform(-0.25, 0.25)
        lejos = 5 + 24 * ((j + 0.6) / 19) ** 0.62
        piezas.append((1 - lejos / 29 + r.uniform(-0.25, 0.25), a, lejos, r.uniform(9, 14.5) if j % 3 else r.uniform(5, 8), r.randint(0, 8) if j % 5 != 1 else -1))
    for z, a, lejos, lado, runa in sorted(piezas):
        k = np.clip((t - 0.05) / 0.95, 0, 1)
        s = 1 - (1 - k) ** 2.5
        x, y = x0 + np.cos(a) * lejos * s * 1.08, y0 + np.sin(a) * lejos * s + 7 * s - 17 * k * k
        cubo(L, x, y, lado * (0.6 + 0.4 * min(1, k * 5)) * (1 - 0.8 * suave(0.55, 1, t)), calor=1 - k * 1.5, runa=runa, tono=2.7 + 0.6 * z)
    if t < 0.36:  # el corazón todavía encendido
        q = 1 - t / 0.36
        disco(L, x0, y0, 11 * q + 2, 2, R)
        disco(L, x0, y0, 7 * q + 1, 0, R)
    L.limpia(2)
    L.contorno(P, 6)
    brasas(L, t, 8, 20, 30, R, x0, y0)
    brasas(L, t, 19, 9, 27, "Turquesa", x0, y0)
