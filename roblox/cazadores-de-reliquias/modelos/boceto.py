"""El boceto de la portada: la misma escena (el cazador frente al Guardián, de noche), pintada con pocos cuadros grandes.

    python boceto.py <src/primero/Boceto.luau> [vista.png]

Se dibuja con marcos de color, sin imágenes: así la portada se ve completa desde el primer instante, aunque sus dibujos tarden en bajar.
"""
import sys
from pathlib import Path

import numpy as np

W, H = 128, 72
TONOS = {
    "n0": "#0B0A20", "n1": "#110F2C", "n2": "#19173C", "n3": "#232050", "n4": "#312C68",  # la noche, de arriba al horizonte
    "luna": "#F6ECC6", "luna2": "#DCC896", "halo": "#3E3878", "astro": "#BFC4F2",
    "lejos": "#282458", "medio": "#17143A", "cerca": "#0D0B24", "canto": "#2E4A74",  # ruinas a contraluz
    "hoja": "#1B3A34", "hoja2": "#2C5E3E", "musgo": "#4C8A3C", "musgo2": "#7DBB4E",
    "p0": "#2A2130", "p1": "#3C2F3A", "p2": "#4C3C42", "p3": "#5F4B4A", "p4": "#7A604F",  # losas
    "r0": "#4A3526", "r1": "#6E5136", "r2": "#96714A", "r3": "#BE9560", "r4": "#E0BE86",  # la piedra del Guardián
    "o0": "#A8621A", "o1": "#E89A22", "o2": "#FFD24A", "o3": "#FFF3B4",
    "t0": "#0A6F70", "t1": "#14B8A8", "t2": "#4DF0DC", "t3": "#C4FFF4",
    "a0": "#14143A", "a1": "#20225C", "a2": "#343A8E",  # la capa
    "m0": "#7E86A4", "m1": "#B8C0D6", "m2": "#F0F3FA", "cuero": "#3A241C",
}
NOMBRES = list(TONOS)
A = np.zeros((H, W), int)
azar = np.random.RandomState(12)


def r(x, y, w, h, c):
    A[max(0, y):max(0, y + h), max(0, x):max(0, x + w)] = NOMBRES.index(c)


def pinta(x, y, filas, tinta):
    """Un dibujito de letras; el punto deja lo de atrás."""
    for j, f in enumerate(filas):
        for i, q in enumerate(f):
            if q != "." and 0 <= y + j < H and 0 <= x + i < W:
                A[y + j, x + i] = NOMBRES.index(tinta[q])


def disco(cx, cy, radio, c):
    for y in range(H):
        for x in range(W):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 < radio * radio:
                A[y, x] = NOMBRES.index(c)


def cielo():
    bordes = [0, 9, 18, 27, 36, 45]
    for i in range(5):
        r(0, bordes[i], W, bordes[i + 1] - bordes[i], f"n{i}")
    for i in range(1, 5):  # entre un tono y otro, rayitas: así se degrada el pixel art
        for _ in range(11):
            x, ancho = azar.randint(0, W), azar.randint(3, 9)
            r(x, bordes[i], ancho, 1, f"n{i - 1}")
            r(azar.randint(0, W), bordes[i] - 1, azar.randint(3, 9), 1, f"n{i}")
    for _ in range(34):
        x, y = azar.randint(9, W), azar.randint(1, 34)
        r(x, y, 1, 1, ("astro", "luna", "t1", "n4")[azar.randint(0, 4)])
    disco(70, 13, 12.2, "halo")
    disco(70, 13, 10, "luna")
    for x, y, w, h in ((64, 9, 4, 2), (65, 11, 2, 1), (72, 15, 4, 3), (74, 14, 1, 1), (67, 17, 3, 1), (73, 7, 2, 1)):
        r(x, y, w, h, "luna2")


def ruinas():
    for i, w in enumerate((46, 38, 30, 22, 13)):  # la pirámide del fondo
        r(30 - w // 2, 40 - i * 4, w, 5, "lejos")
    r(28, 21, 5, 3, "lejos")
    r(29, 25, 2, 2, "t0")
    r(26, 40, 8, 5, "n1")
    for x, alto, entera in ((10, 20, True), (19, 11, False), (47, 25, True), (57, 25, True)):
        y = 45 - alto
        r(x, y, 5, alto, "medio")
        r(x + 4, y + (2 if entera else 0), 1, alto - 2, "canto")
        r(x - 1, 43, 7, 2, "medio")
        if entera:
            r(x - 1, y, 7, 2, "medio")
        else:
            r(x, y - 1, 3, 1, "medio")
            r(x, y - 2, 1, 1, "medio")
    r(45, 17, 19, 3, "medio")  # el dintel
    r(45, 19, 19, 1, "canto")
    r(49, 20, 2, 5, "hoja")
    r(53, 20, 1, 8, "hoja")
    r(55, 20, 2, 3, "hoja")


def piso():
    """Losas en fuga hacia debajo del Guardián; cuanto más cerca de él, más luz."""
    filas, fuga, fondo = [45, 47, 50, 54, 59, 65, 72], 101, 38
    tono = {}
    for y in range(45, H):
        j = next(i for i in range(6) if filas[i] <= y < filas[i + 1])
        paso, corre = 0.95 * (y + 0.5 - fondo), (j % 2) * 0.5
        for x in range(W):
            i = int(np.floor((x + 0.5 - fuga) / paso + corre))
            if (i, j) not in tono:
                centro = fuga + (i + 0.5 - corre) * 0.95 * ((filas[j] + filas[j + 1]) / 2 - fondo)
                luz = 4.3 - np.hypot((centro - fuga) / 15, (filas[j] - 50) / 9) + azar.rand() * 0.9 - 0.45
                tono[i, j] = f"p{int(np.clip(luz, 1, 4))}"
            junta = y == filas[j] or j > 0 and int(np.floor((x - 0.5 - fuga) / paso + corre)) != i
            A[y, x] = NOMBRES.index("p0" if junta else tono[i, j])
    for x, y, w in ((70, 47, 58), (60, 54, 68)):  # cintas de oro
        r(x, y, w, 1, "o0")
    r(78, 54, 42, 1, "o1")
    r(108, 60, 20, 12, "t0")  # el canal
    r(107, 59, 21, 1, "o1")
    r(107, 60, 1, 12, "p0")
    for x, y, w in ((111, 62, 6), (120, 63, 7), (109, 65, 4), (116, 66, 8), (122, 69, 5), (110, 69, 7), (113, 71, 4)):
        r(x, y, w, 1, "t1")
    for x, y, w in ((113, 62, 2), (122, 63, 3), (118, 66, 3), (112, 69, 2)):
        r(x, y, w, 1, "t2")


ESPIRAL = ("########", "#......#", "#.####.#", "#.#..#.#", "#.#.##.#", "#.#....#", "#.######", "#.......")
ROMBO = ("...##...", "..####..", ".##..##.", "##.##.##", "##.##.##", ".##..##.", "..####..", "...##...")
PAR = ("..####..", "..#..#..", "..####..", "........", "...##...", "........", "..####..", "..#..#..", "..####..")


def bloque(x, y, w, h, oro=0):
    """Una piedra con su luz arriba y a la izquierda, y esquinas de oro."""
    r(x, y, w, h, "r2")
    r(x, y, w, 1, "r4")
    r(x, y + 1, 1, h - 2, "r3")
    r(x + w - 1, y + 1, 1, h - 1, "r1")
    r(x, y + h - 1, w, 1, "r1")
    for i in range(oro):
        for a, b in ((x, y + i), (x, y + h - 1 - i)):
            r(a, b, oro - i, 1, "o1" if i else "o2")
        for b in (y + i, y + h - 1 - i):
            r(x + w - oro + i, b, oro - i, 1, "o1" if i else "o2")


def guardian():
    x, y = 85, 9
    r(x + 34, y + 2, 5, 31, "r0")  # su costado, en sombra
    r(x + 34, y + 3, 1, 29, "r1")
    for dx, dy in ((0, 0), (11, 0), (22, 0), (0, 11), (11, 11), (22, 11), (0, 22), (11, 22), (22, 22)):
        bloque(x + dx, y + dy, 12, 12)
        for _ in range(2):
            r(x + dx + azar.randint(2, 9), y + dy + azar.randint(2, 10), azar.randint(2, 4), 1, "r3" if azar.rand() < 0.5 else "r1")
    for g in (11, 22):
        r(x + g, y + 1, 1, 33, "r0")
        r(x + 1, y + g, 33, 1, "r0")
    for i in range(6):  # esquineros de oro, en escalones
        for b, c in ((y + i, "o2" if i < 1 else "o1"), (y + 33 - i, "o0" if i < 1 else "o1")):
            r(x, b, 6 - i, 1, c)
            r(x + 28 + i, b, 6 - i, 1, c)
    tinta = {"#": "t2"}
    der, abajo = [f[::-1] for f in ESPIRAL], ESPIRAL[::-1]
    pinta(x + 3, y + 3, ESPIRAL, tinta)
    pinta(x + 24, y + 3, der, tinta)
    pinta(x + 3, y + 24, abajo, tinta)
    pinta(x + 24, y + 24, [f[::-1] for f in abajo], tinta)
    pinta(x + 13, y + 2, ROMBO, tinta)
    pinta(x + 13, y + 24, ROMBO, tinta)
    pinta(x + 2, y + 13, PAR, tinta)
    pinta(x + 24, y + 13, PAR, tinta)
    r(x + 12, y + 12, 10, 10, "o0")  # el corazón
    r(x + 13, y + 13, 8, 8, "o1")
    r(x + 14, y + 14, 6, 6, "o2")
    r(x + 15, y + 15, 4, 4, "o3")
    for dx, dy, w, h in ((-1, -1, 9, 2), (1, 1, 3, 2), (6, 1, 1, 3), (12, -1, 5, 1), (20, -1, 15, 2), (24, 1, 2, 2), (31, 1, 3, 4), (33, 5, 2, 3)):  # musgo que le cuelga
        r(x + dx, y + dy, w, h, "musgo")
    for dx, dy, w in ((0, -1, 5), (22, -1, 6), (30, -1, 3), (32, 2, 1), (2, 1, 1)):
        r(x + dx, y + dy, w, 1, "musgo2")
    bloque(x + 10, y + 36, 14, 6)  # el cuello y el pie, que flotan uno sobre otro
    r(x + 13, y + 38, 2, 2, "t2")
    r(x + 16, y + 38, 2, 2, "t2")
    r(x + 19, y + 38, 2, 2, "t2")
    r(x + 11, y + 42, 12, 1, "t1")
    bloque(x + 6, y + 43, 22, 9, 3)
    pinta(x + 14, y + 45, ("######", "#....#", "#.##.#", "#....#", "######"), tinta)
    r(x + 4, y + 52, 26, 1, "p0")
    # sus puños
    bloque(x + 36, 24, 12, 11, 3)
    pinta(x + 39, 27, ("######", "#....#", "#.##.#", "#....#", "######"), tinta)
    r(x + 36, 23, 10, 1, "musgo")
    bloque(x - 14, 25, 11, 10, 2)
    pinta(x - 11, 27, ("#####", "#...#", "#.#.#", "#...#", "#####"), tinta)
    r(x - 13, 24, 6, 1, "musgo")


def cazador():
    x, y = 64, 31
    r(x - 1, y + 34, 20, 2, "p0")  # su sombra
    r(x + 2, y + 29, 5, 6, "cuero")
    r(x + 10, y + 29, 5, 6, "cuero")
    r(x + 2, y + 33, 5, 1, "o0")
    r(x + 10, y + 33, 5, 1, "o0")
    r(x - 2, y + 13, 4, 9, "a1")  # los brazos
    r(x - 2, y + 20, 4, 3, "cuero")
    r(x + 15, y + 12, 6, 4, "a1")
    r(x + 20, y + 10, 3, 4, "cuero")
    r(x + 1, y + 11, 15, 19, "a0")  # la capa
    for dx in (4, 12):
        r(x + dx, y + 13, 1, 16, "a1")
    r(x + 1, y + 12, 1, 18, "o1")
    r(x + 15, y + 12, 1, 18, "o1")
    for i in range(7):
        r(x + 1 + i * 2 + (i > 3), y + 29, 1, 2, "o3")
    r(x + 1, y + 28, 15, 1, "o1")
    pinta(x + 5, y + 16, ("...#...", "..#.#..", ".#.#.#.", "#.#o#.#", ".#.#.#.", "..#.#..", "...#..."), {"#": "o2", "o": "o3"})
    r(x - 3, y + 9, 7, 5, "m1")  # hombreras
    r(x - 3, y + 9, 7, 1, "m2")
    r(x - 3, y + 13, 7, 1, "o1")
    r(x + 13, y + 9, 7, 5, "m1")
    r(x + 13, y + 9, 7, 1, "m2")
    r(x + 13, y + 13, 7, 1, "o1")
    r(x + 4, y + 1, 9, 10, "m1")  # el casco
    r(x + 4, y + 1, 9, 2, "m2")
    r(x + 11, y + 3, 2, 8, "m0")
    r(x + 4, y + 7, 9, 1, "o1")
    r(x + 7, y - 2, 3, 6, "o2")
    r(x + 7, y - 2, 1, 6, "o3")
    r(x + 2, y + 1, 2, 5, "o1")
    r(x + 1, y - 1, 1, 4, "o1")
    r(x + 13, y + 1, 2, 5, "o1")
    r(x + 15, y - 1, 1, 4, "o1")
    for i in range(9):  # la espada, encendida
        r(x + 23 + i, y + 9 - i, 2, 2, "o3" if i % 3 else "m2")
        r(x + 24 + i, y + 11 - i, 1, 1, "o2")
    r(x + 32, y - 1, 1, 2, "o3")
    r(x + 21, y + 7, 2, 2, "o2")
    r(x + 24, y + 12, 2, 2, "o1")


def marco_de_hojas():
    r(0, 0, 7, H, "cerca")  # un pilar muy cerca, a la izquierda
    r(7, 0, 1, H, "medio")
    r(0, 0, 11, 3, "cerca")
    for x, y, w, h in ((0, 3, 9, 3), (2, 6, 5, 6), (0, 6, 3, 13), (5, 12, 2, 5), (9, 0, 9, 2), (11, 2, 4, 2), (20, 0, 7, 1)):
        r(x, y, w, h, "hoja")
    for x, y, w, h in ((1, 4, 4, 1), (3, 8, 2, 1), (0, 11, 2, 1), (10, 1, 4, 1), (6, 13, 1, 2), (22, 0, 3, 1)):
        r(x, y, w, h, "hoja2")
    for x, y, w, h in ((0, 62, 9, 10), (9, 65, 4, 7), (13, 68, 5, 4), (3, 59, 2, 3), (18, 70, 4, 2), (7, 60, 1, 3)):
        r(x, y, w, h, "hoja")
    for x, y, w, h in ((1, 63, 3, 1), (5, 66, 4, 1), (10, 67, 2, 1), (2, 69, 5, 1), (14, 69, 3, 1), (3, 59, 1, 2)):
        r(x, y, w, h, "hoja2")


def chispas():
    for x, y, c in ((92, 42, "t2"), (105, 45, "t2"), (88, 47, "t1"), (111, 40, "t1"), (84, 30, "o3"), (96, 20, "o3"), (89, 24, "o2"), (78, 38, "o2"), (75, 21, "o2"), (100, 5, "t2"), (120, 12, "t1"), (55, 30, "o1"), (124, 42, "o2")):
        r(x, y, 1, 1, c)


TIRA = 8  # la portada se abre por tiras: ningún rectángulo pasa de una a otra


def rectangulos(x0):
    """Lo de una tira, en rectángulos de un solo color. El color que más hay queda de fondo y no se cuenta."""
    fondo = int(np.bincount(A[:, x0:x0 + TIRA].ravel()).argmax())
    libre, lista = A[:, x0:x0 + TIRA] != fondo, []
    for y in range(H):
        for x in range(TIRA):
            if not libre[y, x]:
                continue
            c, mejor, ancho = A[y, x0 + x], (0, 1, 1), TIRA - x
            for alto in range(1, H - y + 1):
                j = y + alto - 1
                fila = (A[j, x0 + x:x0 + x + ancho] == c) & libre[j, x:x + ancho]
                n = len(fila) if fila.all() else int(fila.argmin())
                if n == 0:
                    break
                ancho = n
                mejor = max(mejor, (ancho * alto, ancho, alto))
            _, w, h = mejor
            libre[y:y + h, x:x + w] = False
            lista.append((x, y, w, h, int(c)))
    return fondo, lista


def letra(n):
    """Un número de 0 a 87, en una letra que no estorbe entre comillas."""
    assert 0 <= n < 88
    return chr(35 + n + (3 if n >= 56 else 0))


def main():
    for f in (cielo, ruinas, piso, guardian, cazador, marco_de_hojas, chispas):
        f()
    tiras = [rectangulos(x0) for x0 in range(0, W, TIRA)]
    usados = sorted({c for fondo, lista in tiras for c in [fondo] + [q[4] for q in lista]})
    renglones = ["".join([letra(usados.index(fondo))] + [letra(x * 9 + w) + letra(y) + letra(h) + letra(usados.index(c)) for x, y, w, h, c in lista]) for fondo, lista in tiras]
    Path(sys.argv[1]).write_text(
        "--!strict\n"
        "-- El boceto de la portada, hecho con marcos de color. Lo escribe modelos/boceto.py: no se edita a mano.\n"
        "-- Cada renglón es una tira de arriba abajo: su color de fondo y luego sus rectángulos, de cuatro letras cada uno: x·9 + ancho, y, alto y\n"
        "-- color. Una letra es un número, contando desde «#» y brincándose de la «[» a la «]».\n"
        "return {\n"
        f"\tancho = {W}, alto = {H}, tira = {TIRA},\n"
        "\ttonos = { " + ", ".join(f'"{TONOS[NOMBRES[k]][1:]}"' for k in usados) + " },\n"
        "\ttiras = {\n" + "".join(f'\t\t"{t}",\n' for t in renglones) + "\t},\n}\n", "utf-8")
    print(sum(len(q[1]) for q in tiras), "rectángulos,", sum(map(len, renglones)), "letras,", len(usados), "tonos")
    if len(sys.argv) > 2:
        from PIL import Image
        P = np.array([[int(TONOS[n][i:i + 2], 16) for i in (1, 3, 5)] for n in NOMBRES], "uint8")
        Image.fromarray(P[A]).resize((W * 8, H * 8), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
