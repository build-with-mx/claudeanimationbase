# Estampas de la maldición: fuego verde con caras, manos de momia, arena con escarabajos, la calavera gigante y la máscara del faraón.
import numpy as np
from estampas_base import *

M, H, AR, OR, TU, VE = "Maldicion", "MaldHueso", "MaldArena", "MaldOro", "MaldTufo", "MaldVenda"
for _k, _v in {
    H: "FFFFF0 F6F0C4 DCD896 AAB46C 6E8650 3A5440 122822",    # hueso: se enverdece en la sombra
    AR: "FFF6D2 F7DE9C E4BC68 C2924A 8E6238 583C2C 261A18",   # arena
    OR: "FFFFE0 FFF09A FFD246 F6A21E BE6612 6E3410 2A130C",   # oro
    TU: "58A868 3A8258 28624E 1B4844 123438 0B2229 05131A",   # humo verde hondo
    VE: "FFFBE6 F2E4B6 D6C086 AA9662 786A4C 4A4236 1E1C1C",   # vendas
}.items():
    ESCALAS[_k] = [C(x) for x in _v.split()]


def lenguas(L, t, lista, veces=1.0, baja=0.0):
    h = np.full((L.n, L.n), -1.0)
    for x, base, alto, ancho, s in lista:
        h = np.maximum(h, lengua(L, t, x, base, max(alto, 1), max(ancho, 0.6), s, veces) - baja)
    return h


def relieve(L, m, escala, base=3, luz=1, sombra=5, g=1):
    """Una forma plana con su orilla clara arriba a la izquierda y su orilla honda abajo a la derecha."""
    L.pon(m, base, escala)
    L.pon(m & ~np.roll(np.roll(m, -g, 0), -g, 1), sombra, escala)
    L.pon(m & ~np.roll(np.roll(m, g, 0), g, 1), luz, escala)


def craneo(L, x0, y0, k, abre=0.0, ojo=1.0, fino=True):
    """La calavera de frente. (x0, y0) = centro de la frente; k = tamaño (1 = 46 de ancho); abre = cuánto baja la quijada; ojo = lumbre."""
    X, Y = (L.X - x0) / k, (L.Y - y0) / k
    ab = abre / k
    # quijada (va detrás de la cara): ancha en los ángulos, mentón redondo
    jy = Y + ab
    ancho = np.where(jy > -34, 14.2 - 0.25 * (jy + 29), 13.0 * np.sqrt(np.clip(1 - ((-34 - jy) / 8.5) ** 2, 0, 1)))
    quij = (jy < -29.5) & (jy > -42.5) & (np.abs(X) < ancho)
    rama = (np.abs(np.abs(X) - 14.6 + (Y + 18) * 0.12) < 2.2) & (Y < -17) & (jy > -33)
    L.pon(rama, 3.6 + 0.9 * np.sign(X), H)
    if ab > 1.5:  # la boca abierta: fondo hondo y lumbre en la garganta
        L.pon((np.abs(X) < 12.4) & (Y < -27) & (jy > -31), 6, M)
        g = np.hypot(X, (Y + 30 + ab * 0.5) / max(0.5, ab * 0.07))
        L.pon((g < 8) & (Y < -29) & (jy > -31), 4, M)
        L.pon((g < 5.4) & (Y < -29.5) & (jy > -30.5), 3, M)
        L.pon((g < 2.8) & (Y < -30) & (jy > -30), 1, M)
    L.pon(quij, 2.0 + 1.6 * (X / 13) + 1.7 * np.clip((-34 - jy) / 8, 0, 1), H)
    L.pon(quij & (jy > -34), 1, H)  # dientes de abajo
    L.pon(quij & (jy > -34) & (np.mod(X + 1.9, 3.8) < 1.05), 5, H)
    L.pon(quij & (jy <= -34) & (jy > -35.1), 4, H)
    # cráneo y cara: los pómulos salen y la cara se angosta hacia los dientes
    bola(L, x0, y0, 23 * k, 1.25, H, aplasta=20 / 23, volumen=1.5)
    w = 12.2 + 8.6 * np.clip((Y + 21) / 13, 0, 1) ** 1.7
    cara = (Y <= -6) & (Y > -27) & (np.abs(X) < w)
    L.pon(cara & (L.tono < 0), 2.2 + 1.6 * (X / 17) + 1.0 * np.clip((-8 - Y) / 18, 0, 1), H)
    L.pon(cara & (np.abs(X) > w - 3.0) & (Y < -13) & (Y > -24), 4.4, H)  # el hueco bajo el pómulo
    L.pon((np.abs(np.abs(X) - 17.5) < 2.2) & (np.abs(Y + 10.5) < 1.6), 1, H)  # el pómulo brilla
    # dientes de arriba
    dien = (Y <= -26.5) & (Y > -31) & (np.abs(X) < 12.3)
    L.pon(dien, 0.5 + 1.0 * (X > 2), H)
    L.pon(dien & (np.mod(X + 1.9, 3.8) < 1.05), 5, H)
    L.pon((Y <= -25) & (Y > -26.5) & (np.abs(X) < 12.6), 4, H)
    # cuencas, enojadas
    for lado in (-1, 1):
        ex = (X - lado * 10.0) * lado  # positivo hacia afuera
        cuenca = (np.hypot(ex / 7.6, (Y + 4.2) / 7.6) < 1) & (Y < 1.0 + 0.55 * ex)
        L.pon((np.hypot(ex / 9.0, (Y + 4.0) / 9.0) < 1) & (Y < 2.8 + 0.55 * ex) & (L.cual == L._id(H)) & (L.tono >= 0), 4, H)
        L.pon(cuenca, 6, M)
        if ojo > 0:
            r = np.hypot(ex + 0.6, Y + 5.4)
            L.pon(cuenca & (r < 4.6 * ojo), 4, M)
            L.pon(cuenca & (r < 3.3 * ojo), 2, M)
            L.pon(cuenca & (r < 1.8 * ojo), 0, M)
    nariz = (Y <= -12.5) & (Y > -20.5) & (np.abs(X) < 1.0 + (-12.5 - Y) * 0.55)
    L.pon(nariz, 6, M)
    L.pon(nariz & (np.abs(X) < 0.6) & (Y < -17), 4, H)
    if fino and k > 0.7:  # grietas en la frente
        for a, b in (((8, 18), (5, 12)), ((5, 12), (9, 7)), ((5, 12), (1, 9)), ((-14, 13), (-11, 7))):
            linea(L, (x0 + a[0] * k, y0 + a[1] * k), (x0 + b[0] * k, y0 + b[1] * k), 0.7, 0.6, 4, H)


def carita(L, x, y, r, mira=0.0, tono=1.6):
    """Un alma: cabeza redonda de lumbre con dos ojos y la boca abierta."""
    bola(L, x, y, r, tono, M, volumen=1.2)
    if r >= 2.6:
        e = max(1.0, r * 0.26)
        for lado in (-1, 1):
            L.pon((np.abs(L.X - x - lado * r * 0.38 - mira) <= e * 0.62) & (np.abs(L.Y - y - r * 0.16) <= e * 0.8), 6, M)
        L.pon((np.abs(L.X - x - mira) <= e * 0.7) & (np.abs(L.Y - y + r * 0.46) <= e), 6, M)


def bicho(L, x, y, k, tono=2, ang=0.0):
    """Escarabajo de oro visto por encima, con la cabeza hacia `ang` (0 = arriba)."""
    dx, dy = L.X - x, L.Y - y
    u, v = (dx * np.cos(ang) - dy * np.sin(ang)) / k, (dx * np.sin(ang) + dy * np.cos(ang)) / k
    for q in (-1.6, 0.2, 2.0):  # patas
        L.pon((np.abs(v - q + 0.45 * np.abs(u)) < 0.5) & (np.abs(u) < 3.6), 5, OR)
    cuerpo = np.hypot(u / 2.4, (v + 0.4) / 3.0) <= 1
    L.pon(cuerpo, tono + 0.9 * (u > 0.2) + 1.0 * (v < -1.6), OR)
    L.pon(cuerpo & (np.abs(u) < 0.36) & (v < 1.2), 5, OR)
    L.pon(cuerpo & (np.abs(v - 1.3) < 0.36), 5, OR)
    L.pon((np.hypot(u, v - 2.9) <= 1.3), 4, OR)
    L.pon(cuerpo & (np.hypot(u + 0.9, v - 0.2) < 0.7), 0, OR)


# ---------------------------------------------------------------- las figuras
@estampa("EstMaldicionCalavera", modo="ciclo", n=96, amplia=1, nota="la calavera gigante en llamas verdes, de frente, riéndose: abajo del cuadro es el piso")
def _(L, i, t):
    muerde = np.abs(np.sin(2 * np.pi * t)) ** 0.7  # dos carcajadas por vuelta
    abre = 1.0 + 9.5 * muerde
    y0 = 60.0 + 1.6 * muerde
    lista = [(0, 1, 93, 17, 3.3), (-11, 1, 86, 13, 0.4), (12, 1, 88, 13, 2.2), (-22, 1, 73, 11, 4.4), (23, 1, 75, 11, 1.1),
             (-32, 1, 56, 9, 5.0), (33, 1, 58, 9, 0.7), (-40, 1, 38, 6.5, 2.9), (41, 1, 36, 6.5, 3.9)]
    h = lenguas(L, t, lista)
    tono_llama(L, h, M, (0.0, 0.16, 0.38, 0.66, 1.5))
    L.limpia()
    craneo(L, 0, y0, 0.9, abre, 0.85 + 0.25 * muerde)
    for lado in (-1, 1):  # lumbre que se le sale por los ojos
        hh = lengua(L, t * 2, lado * 10.5, y0 - 3, 15 + 4 * muerde, 3.6, 1.7 + lado, 1)
        L.pon((hh > 0.05) & (L.Y > y0 - 1.5), 3, M)
        L.pon((hh > 0.38) & (L.Y > y0 - 1.5), 1, M)
    L.contorno(M)
    r = np.random.RandomState(31)
    for j in range(14):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-42, 42) + 2 * np.sin(k * 9 + j), 12 + 78 * k, 2.2 if k < 0.6 else 1.2, 1 + int(k * 3), M)


@estampa("EstMaldicionMascara", modo="ciclo", n=96, amplia=1, nota="la máscara del faraón de frente, con los ojos encendidos: abajo del cuadro es el piso")
def _(L, i, t):
    fase = 2 * np.pi * t
    X, Y = L.X, L.Y
    late = 0.5 + 0.5 * np.sin(fase)
    # lumbre por detrás, sólo arriba y a los lados: la silueta del tocado queda limpia
    h = lenguas(L, t, [(-38, 30, 44, 7, 0.3), (38, 30, 46, 7, 2.5), (-27, 60, 30, 8, 4.1), (27, 60, 31, 8, 1.4), (-12, 74, 21, 8, 5.2), (12, 74, 21, 8, 3.0), (0, 78, 18, 7, 0.9)])
    tono_llama(L, h, M, (0.0, 0.2, 0.42, 0.68, 0.95))
    L.limpia()
    # el tocado: se abre hacia los hombros y cuelga en dos caídas
    yc = 55.0
    arriba = (Y >= 44) & (np.hypot(X / 27.0, (Y - 62) / 25.0) <= 1)
    ala = (Y < 62) & (Y >= 26) & (np.abs(X) <= 26.5 + (62 - Y) * 0.26)
    caida = (Y < 30) & (Y >= 3) & (np.abs(X) >= 15.5 - (30 - Y) * 0.05) & (np.abs(X) <= 35.5 - (30 - Y) * 0.34)
    toc = arriba | ala | caida
    raya = np.where(Y >= 44, np.hypot(X * 0.92, Y - 44) * 1.0, np.where(Y >= 26, 0, 0) + np.hypot(X * 0.92, 0) + (44 - Y) * 0.55)
    franja = np.mod(raya, 7.0) < 3.4
    lado_luz = np.clip((X + 6) / 30, -1, 1)  # la luz viene de la izquierda
    L.pon(toc & franja, 2.0 + 1.1 * lado_luz, OR)
    L.pon(toc & ~franja, 4.2 + 0.9 * lado_luz, M)
    L.pon(toc & (np.abs(np.mod(raya, 7.0) - 3.4) < 0.5), 5, OR)
    L.pon(caida & (Y < 6.5), 3, OR)
    L.pon(caida & (Y < 4.5), 5, OR)
    collar = (Y < 30) & (Y >= 3) & (np.abs(X) < 17) & ~caida  # el collar ancho, por hileras
    hil = np.mod(np.hypot(X * 0.8, Y - 34), 6.0)
    L.pon(collar, np.where(hil < 3, 2.4, 3.4) + 0.9 * (X > 0), OR)
    L.pon(collar & (hil >= 3) & (np.mod(np.arctan2(X, 34 - Y) * 14, 2.0) < 1.0), 3.6, M)
    L.pon(collar & (np.abs(hil - 3) < 0.45), 5, OR)
    # la banda de la frente y su joya cuadrada
    banda = (np.abs(Y - 74.5 + (X / 21.0) ** 2 * 5.5) <= 2.6) & (np.abs(X) < 22.5)
    L.pon(banda, 1.3 + 1.2 * lado_luz, OR)
    L.pon(banda & (np.abs(Y - 72.3 + (X / 21.0) ** 2 * 5.5) <= 0.6), 4, OR)
    # la cara de oro
    cara = (np.hypot(X / 16.2, (Y - yc - 1) / 20.0) <= 1) & (Y < 73.5)
    cara |= (np.abs(X) <= 10.5 - (yc - 14 - Y) * 0.55) & (Y <= yc - 12) & (Y >= yc - 22)
    s = (-(X / 16.0) * 0.55 + ((Y - yc) / 20.0) * 0.5 + np.sqrt(np.clip(1 - (X / 16.2) ** 2 - ((Y - yc) / 21.0) ** 2, 0, 1)) * 0.6)
    L.pon(cara, 2.75 - s * 1.75, OR)
    L.pon(cara & (np.abs(np.abs(X) - 15.4 + ((Y - yc) / 20.0) ** 2 * 9) < 1.0) & (X > 0), 4, OR)
    for lado in (-1, 1):  # orejas
        L.pon((np.abs(X - lado * 17.6) <= 1.8) & (np.abs(Y - yc - 3) <= 4.2), 2.4 + 0.9 * lado, OR)
    # la barba postiza, a rayas
    barba = (Y < yc - 20.5) & (Y >= 13) & (np.abs(X) <= 3.2 + (yc - 20 - Y) * 0.09)
    L.pon((Y < yc - 20) & (Y >= 11) & (np.abs(X) <= 4.6 + (yc - 20 - Y) * 0.09), 6, M)
    L.pon(barba, 1.2 + 0.8 * (X > 0), OR)
    L.pon(barba & (np.mod(Y, 4.0) < 1.6), 4.4, M)
    L.pon((np.abs(Y - 12) <= 1.6) & (np.abs(X) <= 5.4), 2, OR)
    # cejas, delineado y ojos encendidos
    for lado in (-1, 1):
        ex = (X - lado * 7.4) * lado
        ey = Y - (yc + 5.5)
        L.pon((np.abs(ey - 5.2 + 0.035 * ex * ex - 0.10 * ex) <= 1.0) & (ex > -5.2) & (ex < 9.5), 6, M)  # ceja
        ojo = np.abs(ey) < 3.1 * np.sqrt(np.clip(1 - (ex / 5.4) ** 2, 0, 1))
        L.pon((np.abs(ey) < 4.3 * np.sqrt(np.clip(1 - (ex / 6.6) ** 2, 0, 1))) | ((np.abs(ey + 0.6) <= 1.1) & (ex > 4) & (ex < 11.2)), 6, M)  # delineado y su cola
        L.pon(ojo, 3, M)
        L.pon(ojo & (np.hypot(ex, ey) < 3.4 + 0.8 * late), 1, M)
        L.pon(ojo & (np.hypot(ex, ey) < 1.9 + 0.7 * late), 0, M)
        hh = lengua(L, t * 2, lado * (7.4 + 2.0), yc + 6.5, 11 + 5 * late, 2.6, 2.0 + lado, 1)  # lumbre que le sale del ojo
        L.pon((hh > 0.05) & (Y > yc + 8.2), 3, M)
        L.pon((hh > 0.4) & (Y > yc + 8.2), 1, M)
    L.pon((np.abs(X - 0.5) <= 0.8) & (Y < yc + 3) & (Y > yc - 5.5), 3.6, OR)  # nariz
    L.pon((np.abs(X) <= 2.9) & (np.abs(Y - yc + 6.3) <= 0.8), 4.4, OR)
    L.pon((np.abs(X) <= 5.0 - np.abs(Y - yc + 11.2) * 1.6) & (np.abs(Y - yc + 11.2) <= 1.3), 5, OR)  # boca
    L.pon((np.abs(X) <= 3.6) & (np.abs(Y - yc + 13.6) <= 0.6), 1.2, OR)
    joya = np.maximum(np.abs(X), np.abs(Y - 79.5))
    L.pon(joya <= 5.2, 5, OR)
    L.pon(joya <= 4.2, 1.5, OR)
    L.pon(joya <= 2.7, 3, M)
    L.pon(joya <= 1.3 + 0.6 * late, 0, M)
    L.contorno(M)
    r = np.random.RandomState(7)
    for j in range(12):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-44, 44) + 2 * np.sin(k * 9 + j), 20 + 72 * k, 2.2 if k < 0.6 else 1.2, 1 + int(k * 3), M)


# ---------------------------------------------------------------- los golpes
@estampa("EstMaldicionEstalla", amplia=2, nota="la llamarada verde que grita: una cara de lumbre con la melena de llamas hacia arriba, que se rasga y suelta tres almas")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.40
    if i <= 1:
        return fogonazo(L, i, x0, y0 + 6, M, puntas=6)
    crece = 1 - (1 - np.clip((t - 0.04) / 0.30, 0, 1)) ** 2.8
    apaga = suave(0.6, 1.08, t)
    k = 0.5 + 0.5 * crece
    dx, dy = L.X - x0, L.Y - y0
    # la cabeza: frente ancha y quijada angosta
    ancho = 21.5 * k * np.where(dy > 0, 1, np.clip(1 + 0.020 * dy / k, 0.45, 1))
    alto = np.where(dy > 0, 19, 23) * k
    cab = 1 - np.hypot(dx / ancho, dy / alto) * (1 + 0.10 * np.sin(L.Y * 0.55 - t * 26 + np.sign(dx) * 1.2))
    # la melena: todas las llamas van hacia arriba, las de en medio más altas
    pelo = lenguas(L, t * 2, [(x * k, y0 - 3 * k + b, a * crece, w, s) for x, b, a, w, s in (
        (-21, -4, 30, 6.5, 0.6), (-13.5, 0, 40, 7.5, 2.9), (-5, 2, 37, 8, 4.7), (4, 2, 42, 8, 1.7), (13, 0, 37, 7.5, 3.8), (21, -4, 32, 6.5, 5.3))])
    # y la barba, hacia abajo, en tres jirones
    abajo = type("Abajo", (), {"X": L.X, "Y": 2 * y0 - L.Y, "n": L.n})
    barba = lenguas(abajo, t * 2, [(-9 * k, y0 + 6 * k, 15 * crece, 5, 1.1), (0, y0 + 9 * k, 17 * crece, 5.5, 3.3), (9.5 * k, y0 + 6 * k, 14 * crece, 5, 5.0)])
    h = np.maximum(np.maximum(cab * 1.15, pelo * 0.9), barba * 0.6)
    come = ruido(L.X * 0.16, L.Y * 0.16 - t * 5, 6)
    vivo = (h > 0) & (come > apaga * 1.05 - 0.04)
    q = suave(0.3, 0.9, t)  # se enfría: de lumbre a tufo
    for c, tono in zip((0.0, 0.13, 0.30, 0.52, 0.78 + 2 * q), (4, 3, 2, 1, 0)):
        L.pon(vivo & (h > c + 0.4 * q * (tono < 3)), min(5, tono + 2.4 * q * (tono > 1)), M)
    if q > 0.55:
        L.pon(vivo & (h > 0.16) & (come < 0.62), 1 + 5 * (q - 0.55), TU)
    if t < 0.7:  # la cara: ojos rasgados y la boca que se abre en un grito
        g = suave(0.06, 0.5, t)
        for lado in (-1, 1):
            ex, ey = dx * lado - 8.4 * k, dy - 3.5 * k
            ojo = (np.hypot(ex / (6.4 * k), ey / (5.2 * k)) < 1) & (ey < 1.4 + 0.66 * ex)
            L.pon(ojo, 6, M)
            L.pon(ojo & (np.hypot(ex + 1.2 * k, ey + 1.0) < 1.8 * (1 - 0.6 * g)), 1, M)
        by = -9.0 * k - 1.5 * g
        boca = np.hypot(dx / ((6.4 + 2.0 * g) * k), (dy - by) / ((3.4 + 5.0 * g) * k)) < 1
        L.pon(boca, 6, M)
        for s, o in ((1, by + (3.4 + 5.0 * g) * k), (-1, by - (3.4 + 5.0 * g) * k)):  # colmillos arriba y abajo
            for x in (-3.6, 0, 3.6) if s > 0 else (-2, 2):
                L.pon(boca & (np.abs(dx - x * k) < 1.7 * k * np.clip(1 - np.abs(dy - o) / (5.4 * k), 0, 1)) & ((o - dy) * s > -1), 1, H)
    for j, (ang, nace) in enumerate(((2.25, 0.34), (0.9, 0.40), (1.57, 0.48))):  # las almas se escapan hacia arriba
        k = (t - nace) / 0.5
        if 0 < k < 1:
            d = 6 + 24 * (1 - (1 - k) ** 1.8)
            x, y = x0 + np.cos(ang) * d + 2.4 * np.sin(k * 7 + j * 2), y0 + 4 + np.sin(ang) * d + 3 * k
            g = 6.6 * np.clip(k * 5, 0.4, 1) * (1 - 0.45 * k)
            cola = ang + np.pi + 0.6 * np.sin(k * 6 + j * 2)
            pico(L, x, y, cola, 0, 15 * (1 - 0.3 * k), g * 0.9, 3, M, 1.6, j)
            pico(L, x, y, cola, 0, 10 * (1 - 0.3 * k), g * 0.5, 2, M, 1.6, j)
            carita(L, x, y, g, tono=0.9 + 1.8 * k)
    L.limpia()
    L.contorno(M)
    brasas(L, t, 5, 24, 31, M, x0, y0, cae=-10)


@estampa("EstMaldicionBrota", amplia=2, nota="la mano de la momia que sale del piso entre fuego verde, agarra y se deshace en arena; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.03) / 0.2, 0, 1)) ** 2.4
    cierra = suave(0.22, 0.5, t)  # los dedos se cierran en garra
    deshace = suave(0.6, 1.0, t)
    y0 = -44 * (1 - sube) - 5 * deshace  # lo que falta por salir
    # fuego verde detrás
    h = lenguas(L, t * 1.6, [(-13, 1, 38 * sube, 8, 2.1), (14, 1, 42 * sube, 8, 4.0), (-22, 1, 24 * sube, 6, 5.2), (23, 1, 22 * sube, 6, 1.3), (0, 1, 30 * sube, 9, 0.4), (-6, 1, 50 * sube, 6, 3.3), (7, 1, 46 * sube, 6, 1.9)], baja=0.3 * deshace)
    tono_llama(L, h, M, (0.0, 0.2, 0.42, 0.66, 0.92))
    L.limpia()
    m = np.zeros((L.n, L.n), bool)

    def trazo(a, b, w0, w1):
        a, b = np.asarray(a, float), np.asarray(b, float)
        v = b - a
        u = np.clip(((L.X - a[0]) * v[0] + (L.Y - a[1]) * v[1]) / max(v @ v, 1e-6), 0, 1)
        return np.hypot(L.X - a[0] - u * v[0], L.Y - a[1] - u * v[1]) < w0 + (w1 - w0) * u
    m |= trazo((1.5, y0 - 2), (0, y0 + 27), 6.4, 5.6)  # antebrazo
    m |= np.hypot((L.X + 0.5) / 9.2, (L.Y - (y0 + 33)) / 8.6) <= 1  # palma
    unas = []
    for x, ang, l1, l2, w in ((-7.6, 1.98, 9.5, 9, 2.3), (-2.8, 1.72, 11.5, 10.5, 2.4), (2.4, 1.46, 11, 10, 2.4), (7.0, 1.2, 9, 8.5, 2.2)):
        a = np.array([x, y0 + 38.5])
        b = a + l1 * np.array([np.cos(ang), np.sin(ang)])
        dobla = ang + (1.5 * cierra + 0.15) * (1 if x < 0 else -1) * (0.75 if abs(x) > 5 else 0.45) - 0.55 * cierra * np.sign(x) * 0
        dobla = ang - np.sign(x + 0.1) * (0.2 + 1.25 * cierra) * (1.0 if abs(x) > 5 else 0.55)
        c = b + l2 * np.array([np.cos(dobla), np.sin(dobla) * (1 - 0.35 * cierra)])
        m |= trazo(a, b, w + 0.5, w) | trazo(b, c, w, w - 0.9)
        unas.append((b, c))
    a = np.array([8.0, y0 + 30.0])  # pulgar
    b = a + 8.5 * np.array([np.cos(0.45), np.sin(0.45)])
    c = b + 7.5 * np.array([np.cos(1.1 + 0.7 * cierra), np.sin(1.1 + 0.7 * cierra)])
    m |= trazo(a, b, 3.2, 2.6) | trazo(b, c, 2.5, 1.5)
    unas.append((b, c))
    m &= L.Y >= 1
    if deshace > 0:  # se la come la arena de arriba hacia abajo
        m &= ruido(L.X * 0.3, L.Y * 0.3, 3) * 0.6 + (62 - L.Y) / 62 * 0.75 > deshace * 1.25
    relieve(L, m, VE, 2, 0, 4)
    venda = np.mod(L.Y - y0 + 0.32 * L.X * np.where(L.Y - y0 > 26, -1, 1), 5.0) < 1.15
    L.pon(m & venda & (L.tono == 2), 3, VE)
    L.pon(m & venda & (L.tono == 0), 1, VE)
    for b, c in unas:  # uñas hondas
        v = c - b
        u = ((L.X - b[0]) * v[0] + (L.Y - b[1]) * v[1]) / max(v @ v, 1e-6)
        L.pon(m & (u > 0.72) & (np.hypot(L.X - c[0], L.Y - c[1]) < 3.2), 5, VE)
    palma = np.hypot(L.X + 0.5, L.Y - (y0 + 33))
    if sube > 0.9 and deshace < 0.6:  # el ojo de lumbre en la palma
        L.pon(m & (palma < 4.3), 5, M)
        L.pon(m & (palma < 3.2), 2 - cierra, M)
        L.pon(m & (palma < 1.6), 0, M)
    if i in (1, 2):
        estrella(L, 0, 7, (30, 25)[i - 1], (7, 4)[i - 1], 6, 0.0, 0, M, 0.3)
        L.quita(L.Y < 1)
    pie = 26 * sube * (1 - 0.6 * deshace)  # el montón de arena que levanta
    if pie > 2:
        curva = np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        o = (6.0 * (1 - 0.3 * t) + 1.4 * np.sin(L.X * 0.6 + 3)) * curva
        L.pon((L.Y - 1 < o) & (L.Y >= 1), 3.2 - 1.6 * (L.Y - 1) / np.maximum(o, 1) + 0.8 * (L.X > 2), AR)
    r = np.random.RandomState(4)
    for j in range(22):  # arena que cae al deshacerse
        k = (t - 0.58 - r.uniform(0, 0.25)) / 0.4
        x, y = r.uniform(-14, 14), r.uniform(18, 54)
        if 0 < k < 1:
            cuadro(L, x + 3 * k * np.sign(x), y - 26 * k * k - 4 * k, 2.4 if k < 0.5 else 1.3, 1 + int(k * 3), AR)
    L.limpia()
    L.contorno(M)
    brasas(L, t, 9, 14, 24, M, 0, 14, cae=-22, desde=0.04)


@estampa("EstMaldicionTajo", amplia=2, nota="el tajo maldito: filo de lumbre verde con la arena que se lleva por fuera")
def _(L, i, t):
    def orilla(atras, t):
        pica = np.abs(((atras * 7.5 + t * 1.1) % 1) - 0.5) * 2
        return pica ** 1.3 * (0.5 + 0.8 * ruido(atras * 7.5 + t * 1.1, t * 3, 4))
    m = medialuna(L, t, orilla, grueso=0.5, come=7)
    d = m["d"]
    tono = np.select([d < 0.08, d < 0.24, d < 0.38, d < 0.52, d < 0.66], [1, 0, 1, 2, 3], 4) + 2.0 * suave(0.4, 1, t)
    L.pon(m["si"], np.clip(tono, 0, 5), M)
    grano = ruido(L.X * 0.55 + t * 9, L.Y * 0.55, 9)  # por fuera, arena
    fuera = m["si"] & (d > 0.66 - 0.2 * grano)
    L.pon(fuera, 1.2 + 2.6 * (d - 0.5) + 1.6 * grano + 1.5 * suave(0.5, 1, t), AR)
    if 1 <= i <= 4:
        x, y = m["punta"](m["cabeza"], 0.93)
        estrella(L, x, y, (9, 11, 9, 6)[i - 1], 2.6, 4, 0.3, 0, M, 0.4)
    L.limpia()
    L.contorno(M)
    r = np.random.RandomState(13)
    for j in range(18):  # granos y chispas que se desprenden
        nace = r.uniform(0.05, 0.5)
        k = (t - nace) / 0.45
        if 0 <= k < 1:
            x, y = m["punta"](r.uniform(0.1, 0.95), 1 + 0.3 * k + 0.1 * r.uniform())
            cuadro(L, x, y - 7 * k * k, 2.2 if k < 0.5 else 1.2, 1 + int(k * 3), AR if j % 3 else M)


@estampa("EstMaldicionAura", modo="ciclo", n=48, amplia=2, nota="lumbre verde con almas que suben: va detrás del cuerpo")
def _(L, i, t):
    h = lenguas(L, t, [(-13, 3.5, 22, 6, 0.0), (13, 3.5, 24, 6, 2.2), (-6, 5, 33, 6.5, 4.4), (7, 5, 31, 6.5, 1.1), (0, 5.5, 40, 7.5, 3.3), (-18, 2, 13, 4.4, 5.0), (18, 2, 12, 4.4, 0.7)])
    tono_llama(L, h, M, (0.0, 0.2, 0.42, 0.66, 0.92))
    L.limpia(2)
    for j, x in enumerate((-15, 14, -3)):  # las almas que suben dando vueltas
        k = (t + j / 3) % 1
        y = 8 + 36 * k
        xx = x * (1 - 0.3 * k) + 3.2 * np.sin(2 * np.pi * (k * 2 + j * 0.3))
        g = 4.2 * np.clip(k * 6, 0, 1) * np.clip((1 - k) * 4, 0, 1)
        if g > 1.2:
            pico(L, xx, y, -np.pi / 2 + 0.4 * np.cos(2 * np.pi * (k * 2 + j * 0.3)), 0, 9, g * 0.8, 3, M, 1.2, j)
            carita(L, xx, y, g, tono=1.0)
    L.contorno(M)
    r = np.random.RandomState(4)
    for j in range(8):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-19, 19) + 2 * np.sin(k * 9 + j), 10 + 36 * k, 1.8, 1 + int(k * 3), M)


@estampa("EstMaldicionQueda", modo="ciclo", n=24, amplia=4, nota="un cráneo chico en el piso con su lumbre verde encima")
def _(L, i, t):
    h = lenguas(L, t, [(0, 9, 14, 5.2, 0.3), (-4.5, 8, 8.5, 3.2, 2.4), (4.8, 8, 8, 3.2, 4.1)])
    tono_llama(L, h, M, (0.0, 0.2, 0.42, 0.62, 0.88))
    X, Y = L.X, L.Y
    bola(L, 0, 7.6, 6.4, 1.3, H, volumen=1.4)
    L.pon((np.abs(X) <= 4.2) & (Y >= 1) & (Y < 4), 2.4 + (X > 0), H)
    L.pon((np.abs(X) <= 4.2) & (Y >= 1) & (Y < 3) & (np.mod(np.floor(X + 0.5), 2) == 0), 5, H)
    for lado in (-1, 1):
        L.pon((np.abs(X - lado * 2.7) <= 1.5) & (np.abs(Y - 7.3) <= 1.6), 6, M)
        L.pon((np.abs(X - lado * 2.7) <= 0.6) & (np.abs(Y - 7.0) <= 0.7), 1 if (i // 2) % 2 else 2, M)
    L.pon((np.abs(X) <= 0.6) & (np.abs(Y - 4.6) <= 0.8), 6, M)
    L.limpia(2)
    L.contorno(M)


@estampa("EstMaldicionBola", modo="ciclo", n=48, amplia=2, nota="el cráneo en llamas verdes que vuela masticando: el centro del cuadro es su centro")
def _(L, i, t):
    y0 = L.n / 2
    r, a = np.hypot(L.X, L.Y - y0), np.arctan2(L.Y - y0, L.X)
    h = np.full((L.n, L.n), -1.0)
    for k, (veces, lados, alto) in enumerate(((1, 6, 7.5), (-1, 5, 5.5), (2, 9, 3.0))):
        o = np.abs(np.sin(a * lados / 2 + (t * veces + k * 0.31) * np.pi)) ** 1.5
        borde = 14.0 + alto * o * (0.75 + 0.35 * np.sin(a * 2 + 2 * np.pi * t + k)) + 3.5 * np.clip(np.sin(a), 0, 1)
        h = np.maximum(h, 1 - r / borde)
    tono_llama(L, h, M, (0.0, 0.12, 0.26, 0.42, 0.9))
    L.limpia()
    muerde = np.abs(np.sin(2 * np.pi * t))
    craneo(L, 0, y0 + 5.5, 0.46, 0.5 + 3.4 * muerde, 1.15, fino=False)
    L.contorno(M)


@estampa("EstMaldicionOnda", n=128, amplia=1, nota="el aro de arena con lumbre verde que corre por el piso, visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i)
    pica = 4.5 * np.abs(np.sin(a * 7 + 0.7)) ** 1.5 + 3.0 * np.abs(np.sin(a * 13 + 2)) ** 2 + 2.4 * ruido(np.cos(a) * 9 + 20, np.sin(a) * 9 + 20, 2)
    o = fuera - 6 + pica
    d = (o - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 11 + 3 * np.sin(a * 3)) * np.sin(a * 5 + 1.3)
    raya = ruido(np.cos(a) * 12 + 20, np.sin(a) * 12 + 20 - r * 0.05, 4)
    si = (d > 0) & (d < 0.62 + 0.55 * raya) & (roto > suave(0.55, 1.08, t))
    grano = ruido(L.X * 0.6, L.Y * 0.6, 6)
    L.pon(si, np.clip(np.select([d < 0.16, d < 0.34], [3.2, 1.4], 2.4) + 1.8 * grano - 0.6 + t * 1.6, 0, 5), AR)  # la arena va por delante
    dentro = si & (d > 0.42 - 0.12 * grano)
    L.pon(dentro, np.clip(np.select([d < 0.52, d < 0.66, d < 0.84], [1, 0, 2], 3) + t * 2.2, 0, 5), M)  # y la lumbre detrás
    L.limpia()
    L.contorno(M)
    if i <= 1:
        disco(L, 0, L.n / 2, (12, 9)[i], 0, M)


@estampa("EstMaldicionSello", modo="fija", n=128, amplia=4, nota="el círculo maldito del piso: signos de las ruinas y el escarabajo en medio, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono, esc=M):
        L.pon((r >= r0) & (r <= r1), tono, esc)
    aro(56, 58.5, 3); aro(53.2, 56, 1); aro(51.6, 53.2, 3)
    aro(37.6, 39, 3, OR); aro(35.8, 37.6, 1, OR); aro(34.4, 35.8, 3, OR)
    for j in range(16):  # colmillos hacia afuera
        q = (j + 0.5) / 16 * 2 * np.pi
        b = (a - q + np.pi) % (2 * np.pi) - np.pi
        for g, tono in ((1.0, 3), (0.55, 1)):
            L.pon((r > 58) & (r < 58 + 5.2 * g) & (np.abs(b) * r < 3.4 * g * (1 - (r - 58) / (5.4 * g)).clip(0)), tono, M)
    for j in range(8):  # los signos de las ruinas, entre los dos aros
        q = j / 8 * 2 * np.pi
        cx, cy = 45.4 * np.cos(q), 45.4 * np.sin(q)
        signo(L, cx, L.n / 2 + cy, j, 10.5, 2 if j % 2 else 1, OR if j % 2 else M)
        q2 = (j + 0.5) / 8 * 2 * np.pi
        cuadro(L, 45.4 * np.cos(q2), L.n / 2 + 45.4 * np.sin(q2), 2.6, 2, M)
    for j in range(8):  # rayos escalonados hacia el centro
        q = (j + 0.5) / 8 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q), -x * np.sin(q) + y * np.cos(q)
        paso = np.floor((u - 18) / 4)
        w = 4.2 - paso * 0.9
        L.pon((u >= 18) & (u < 33.6) & (np.abs(v) < w), 3, M)
        L.pon((u >= 18) & (u < 33.6) & (np.abs(v) < w - 1.5), 1, M)
    aro(15.0, 16.6, 3, OR); aro(13.4, 15.0, 1, OR)
    L.quita(r < 13.4)
    hold = Lienzo(L.n)  # el escarabajo, grande, en un lienzo aparte para no tocar lo demás
    bicho(hold, 0, L.n / 2 - 0.5, 3.1, 2)
    si = hold.tono >= 0
    L.tono[si] = hold.tono[si]
    for nombre in hold.nombres:
        L.cual[si & (hold.cual == hold._id(nombre))] = L._id(nombre)
    L.contorno(M, 5)


@estampa("EstMaldicionHuella", modo="fija", n=96, amplia=5, nota="el piso maldito: arena regada, lo quemado y las grietas de lumbre verde, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 39 + 8 * ruido(np.cos(a) * 3 + 5, np.sin(a) * 3 + 5, 3) - 4 * np.abs(np.sin(a * 6 + 1)) ** 3
    m, trama = ruido(x * 0.22, y * 0.22, 5), (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    L.pon((r < orilla) & trama, 3, AR)
    L.pon(r < orilla - 4 - 3 * m, 3 + (m > 0.55), AR)
    L.pon((r < orilla - 11 - 5 * m) & trama, 5, TU)
    L.pon(r < orilla - 15 - 5 * m, 5, TU)
    L.pon((r < orilla - 19 - 4 * m) & (m > 0.5), 4, TU)
    g = np.random.RandomState(9)

    def grieta(q, ang, largo, w0, d0):
        d = d0
        while d < largo:
            paso = g.uniform(3.5, 6)
            sig = q + paso * np.array([np.cos(ang), np.sin(ang)])
            w = w0 * (1 - d / largo) + 0.45
            u = np.clip(((x - q[0]) * (sig - q)[0] + (y - q[1]) * (sig - q)[1]) / (paso * paso), 0, 1)
            dist = np.hypot(x - q[0] - u * (sig - q)[0], y - q[1] - u * (sig - q)[1])
            L.pon((dist < w + 1.0) & (L.tono >= 0), 5, M)
            L.pon(dist < w, 4 if d > largo * 0.7 else 3 if d > largo * 0.4 else 2, M)
            if d < largo * 0.4:
                L.pon(dist < w * 0.45, 1, M)
            if d > 8 and w0 > 1.2 and g.uniform() < 0.45:
                grieta(sig, ang + g.choice((-1, 1)) * g.uniform(0.6, 1.1), d + g.uniform(8, 15), 0.9, d)
            q, d = sig, d + paso
            ang += g.uniform(-0.5, 0.5)
    for j in range(7):
        grieta(np.zeros(2), (j + g.uniform(-0.3, 0.3)) / 7 * 2 * np.pi, g.uniform(24, 36), 1.7, 0.0)
    L.pon(r < 4.5, 1, M)
    L.pon(r < 2.8, 0, M)


@estampa("EstMaldicionBocanada", n=32, amplia=4, nota="una bocanada de lumbre verde que se vuelve tufo hondo")
def _(L, i, t):
    y0 = L.n * 0.46
    humo(L, t, 5, y0, [(0.5, M, 0.2, 3.4), (1, TU, 1.4, 4.8)])
    if t < 0.2:
        disco(L, 0, y0, 7 * (1 - t * 2.6), 0, M)
    L.limpia()
    L.contorno(M)


@estampa("EstMaldicionEstela", n=32, amplia=4, nota="copo de lumbre verde que se achica: la cola de lo que vuela")
def _(L, i, t):
    r = np.random.RandomState(33)
    y0, q = L.n / 2, 1 - t
    for j in range(6):
        a, l, g = j / 6 * 2 * np.pi + r.uniform(-0.3, 0.3), r.uniform(3, 6.5), r.uniform(4.6, 6.8)
        k = np.clip(t * r.uniform(0.95, 1.2), 0, 1)
        bola(L, np.cos(a) * l * (0.5 + 0.8 * k), y0 + np.sin(a) * l * (0.5 + 0.8 * k), g * (1 - k) ** 0.7, 0.6 + 4.2 * t, M, volumen=1.3)
    if q > 0.45:
        disco(L, 0, y0, 6.5 * q, 1, M)
        disco(L, 0, y0, 4.6 * q, 0, M)
    L.limpia()
    L.contorno(M, 5 if t < 0.8 else 6)


@estampa("EstMaldicionTornado", modo="ciclo", amplia=2, nota="el tornado de arena con escarabajos de oro: abajo del cuadro es el piso")
def _(L, i, t):
    fase = 2 * np.pi * t
    v = np.clip(L.Y / 61.0, 0, 1)
    cx = 5.0 * np.sin(v * 4.2 - fase) * (0.25 + 0.75 * v) * (1 - v * 0.3)  # el embudo culebrea
    w = (4.5 + 24.5 * v ** 0.72) * (1 + 0.07 * np.sin(v * 9 - fase * 2))
    w = np.where(v > 0.9, w * (1 - ((v - 0.9) / 0.1) ** 2 * 0.35), w)
    u = (L.X - cx) / np.maximum(w, 1e-3)
    dentro = (np.abs(u) <= 1) & (L.Y >= 1) & (L.Y <= 61 + 1.6 * np.sin(L.X * 0.5 + fase))
    giro = np.arcsin(np.clip(u, -1, 1))  # por dónde va cada punto de la vuelta
    banda = np.mod(v * 5.2 + giro / np.pi * 1.0 + t * 2, 1.0)  # franjas que suben dando vueltas
    luz = -u * 0.9 + 0.25
    tono = 2.6 - luz * 1.5 + np.select([banda < 0.16, banda < 0.5, banda < 0.62], [-1.4, 0, 1.3], 0.5)
    L.pon(dentro, np.clip(tono, 0, 5), AR)
    mota = ruido(giro * 5 + t * 16 * 0 + v * 3, v * 22 - t * 16, 3)
    L.pon(dentro & (mota > 0.72) & (np.abs(u) < 0.9), 0.6, AR)
    L.pon(dentro & (np.abs(u) > 0.9), 4.6, AR)
    for j in range(7):  # jirones que se desprenden de la orilla
        vv = (j / 7 + t) % 1
        y = 4 + 56 * vv
        ww = 4.5 + 24.5 * (y / 61) ** 0.72
        lado = 1 if j % 2 else -1
        ccx = 5.0 * np.sin(y / 61 * 4.2 - fase) * (0.25 + 0.75 * y / 61) * (1 - y / 61 * 0.3)
        pico(L, ccx + lado * ww * 0.96, y, (0.5 if lado > 0 else np.pi - 0.5), 0, 7 + 4 * vv, 2.4, 3.2 + (lado > 0), AR, 1.0, j)
    for b in bocanadas(4, 9, 15, 5.5):  # polvo en el pie
        k = (t + b["z"]) % 1
        bola(L, b["x"] * (0.4 + 0.9 * k) * 1.4, 3.5 + abs(b["y"]) * 0.2 + 3 * k, b["r"] * (0.5 + 0.6 * k) * (1 - k) ** 0.4, 2.2 + 2 * k, AR, hueco=suave(0.55, 1, k) * 0.9)
    for j in range(7):  # escarabajos de oro que dan la vuelta por delante
        q = fase + j * 2 * np.pi / 7 * 3
        y = 9 + 49 * ((j * 0.37 + 0.11) % 1)
        ww = 4.5 + 24.5 * (y / 61) ** 0.72
        ccx = 5.0 * np.sin(y / 61 * 4.2 - fase) * (0.25 + 0.75 * y / 61) * (1 - y / 61 * 0.3)
        if np.sin(q) > -0.15:
            bicho(L, ccx + np.cos(q) * (ww + 2.5), y + 2.2 * np.sin(q), 1.15 + 0.3 * np.sin(q), 1, ang=-np.pi / 2 if True else 0)
    for j in range(5):  # y chispas de lumbre verde
        q = -fase * 2 + j * 1.9
        y = 14 + 44 * ((j * 0.29 + 0.5) % 1)
        ww = 4.5 + 24.5 * (y / 61) ** 0.72
        if np.sin(q) > 0:
            cuadro(L, np.cos(q) * ww * 0.8, y, 2.2, 1, M)
    L.limpia()
    L.contorno(AR)


@estampa("EstMaldicionHaz", amplia=2, nota="la mirada del faraón: un haz de lumbre verde de arriba a abajo del cuadro; revienta abajo")
def _(L, i, t):
    abre = (0.18, 0.5, 1.0, 1.0, 0.92, 0.85, 0.76, 0.66, 0.56, 0.46, 0.36, 0.27, 0.19, 0.12, 0.07, 0.03)[i]
    w = 8.5 * abre
    tiembla = 1.3 * np.sin(L.Y * 0.55 + i * 2.1) * (abre > 0.3) + 0.9 * np.sin(L.Y * 1.3 - i * 1.3)
    d = np.abs(L.X + tiembla * 0.6)
    roto = (ruido(L.X * 0.1 + 3, L.Y * 0.22 + i * 0.9, 2) > suave(0.55, 1.0, t) * 0.8) | (i < 8)
    largo = (L.Y >= 5) & (L.Y <= 63)
    L.pon(largo & roto & (d < w + 1.6 * np.abs(np.sin(L.Y * 0.8 + i))), 4, M)
    L.pon(largo & roto & (d < w * 0.82), 3, M)
    L.pon(largo & roto & (d < w * 0.6), 2 if i > 8 else 1, M)
    L.pon(largo & roto & (d < w * 0.34), 0 if i < 10 else 1, M)
    for j in range(4):  # anillos que bajan por el haz
        y = 62 - ((i * 7.5 + j * 15) % 58)
        if 2 <= i <= 10:
            L.pon((np.abs(L.Y - y) < 1.2) & (np.abs(L.X) < w + 4.5), 2, M)
            L.pon((np.abs(L.Y - y) < 1.2) & (np.abs(L.X) < w + 2), 1, M)
    if 1 <= i <= 9:  # el reventón abajo
        g = (10, 15, 17, 16, 14, 12, 10, 8, 6)[i - 1]
        estrella(L, 0, 8, g + 6, g * 0.36, 8, 0.3 + i * 0.4, 3, M, 0.4)
        disco(L, 0, 8, g * 0.62, 1, M, aplasta=0.7)
        disco(L, 0, 8, g * 0.42, 0, M, aplasta=0.7)
        L.quita(L.Y < 1)
    L.limpia()
    L.contorno(M)
