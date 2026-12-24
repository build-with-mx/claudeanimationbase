"""Piezas del templo en pixel art: losas, columnas, gradas, antorchas, lianas, matas, rocas… (8 cubitos por stud). Se repiten para armar escenarios."""
import sys
from taller import *

MATERIALES_EXTRA = {
    "pelo": Material(["#1C0F08", "#2E190D", "#472714", "#61381D", "#7A4A28"], 2),
    "camisa": Material(["#0D2148", "#15326B", "#1E468F", "#2B5CB3", "#4478D0"], 2),
    "pantalon": Material(["#0C0F1C", "#151A2D", "#20263F", "#2C3454"], 2),
    "cuero": Material(["#6E4322", "#8F5C33", "#B07A48", "#CC9762", "#E2B583"], 3),
    "hierro": Material(["#2A3140", "#4A5568", "#7E8CA3", "#B4C1D4", "#E6EEF8"], 3, 0.6, 0.35, 0.4, 1.2),
    "madera": Material(["#241206", "#3C200C", "#573214", "#75471F", "#93602F"], 2),
    "fuego": Material(luz="#FF7A12", derrame=2, fuerza=0.4),
    "llama": Material(luz="#FFC537", derrame=1, fuerza=0.4),
}
for k, v in MATERIALES_EXTRA.items():
    material(k, v)


def hiladas(C, lado, paso=20, ancho=(22, 40), sem=1, hondo=-2.2):
    """Bloques de piedra a soga: líneas de unión en hiladas con cortes alternados."""
    r = np.random.default_rng(sem)
    a, b = C.tam(lado)
    v = 0
    while v < b:
        alto = paso + int(r.integers(-3, 4))
        if v:
            C.junta(lado, [(0, v), (a - 1, v)], hondo, 1.2)
        u = int(r.integers(6, ancho[1]))
        while u < a - 5:
            C.junta(lado, [(u, v), (u, min(b - 1, v + alto))], hondo, 1.0)
            u += int(r.integers(*ancho))
        v += alto


def losa(con_luz, sem):
    """Piso de 16×16 studs."""
    n, h = 128, 8
    L = Lienzo(n, h + 6, n, (-n / 2, -h, -n / 2), semilla=sem)
    C = L.caja(0, 0, 0, n, h, n)
    r = np.random.default_rng(sem)
    f = "arriba"
    # losas de tamaños distintos, cada una con su tono y su altura
    ocupado = np.zeros((8, 8), bool)
    for j in range(8):
        for i in range(8):
            if ocupado[j, i]:
                continue
            w = 2 if i < 7 and not ocupado[j, i + 1] and r.random() < 0.6 else 1
            q = 2 if j < 7 and not ocupado[j + 1, i:i + w].any() and r.random() < 0.55 else 1
            ocupado[j:j + q, i:i + w] = True
            M = rect(C.hoja(f), i * 16, j * 16, w * 16, q * 16)
            C.tono(f, M, r.uniform(-1.2, 0.8))
            if r.random() < 0.22:
                C.hundir(f, M, 1)
            C.tono(f, rect(C.hoja(f), i * 16, j * 16, w * 16, 1) | rect(C.hoja(f), i * 16, j * 16, 1, q * 16), 1.5)
            C.tono(f, rect(C.hoja(f), i * 16, (j + q) * 16 - 1, w * 16, 1) | rect(C.hoja(f), (i + w) * 16 - 1, j * 16, 1, q * 16), -4)
    for k in range(5):
        C.grieta(f, int(r.integers(8, 120)), int(r.integers(8, 120)), r.uniform(-1, 1), r.uniform(-1, 1), int(r.integers(14, 34)), sem * 9 + k)
    if con_luz:
        M = C.hoja(f)
        cuadros(M, 46, 46, 36, 3)
        for s in (0, 1):
            rect(M, 63, 0 if s == 0 else 84, 2, 44)
            rect(M, 0 if s == 0 else 84, 63, 44, 2)
        C.grabar(f, M)
    for k in range(3):
        u, v = r.integers(0, 110, 2)
        C.tapete(f, int(u), int(v), int(u + r.integers(16, 34)), int(v + r.integers(16, 34)), 0.62, sem * 5 + k, grueso=1)
    return L


def columna():
    """Basa, fuste (se apila) y capitel."""
    sale = {}
    L = Lienzo(76, 44, 76, (-38, 0, -38), semilla=3)
    for k, (m, y0, y1) in enumerate(((4, 0, 16), (8, 16, 30), (12, 30, 38))):
        b = (m, y0, m, 76 - m, y1, 76 - m)
        C = L.caja(*b)
        L.bisel(b, 2), L.despostillar(b, 12, 6, k)
        for lado in ("frente", "der", "atras", "izq"):
            w, q = C.tam(lado)
            C.junta(lado, [(w // 3, 0), (w // 3, q - 1)]), C.junta(lado, [(w * 3 // 4, 0), (w * 3 // 4, q - 1)])
            C.grieta(lado, w // 2, 0, 0.4, 1, 14, k + w)
            if k == 1:
                C.grabar(lado, marco(marco(C.hoja(lado), w // 2 - 5, 2, 10, 10, 2), w // 2 - 14, 5, 5, 4, 2) | marco(C.hoja(lado), w // 2 + 9, 5, 5, 4, 2))
        C.musgo("frente", 6, 30, 0, 9, 0.8, k + 1), C.musgo("der", 30, 52, 0, 9, 0.8, k + 2), C.musgo("izq", 10, 34, 0, 9, 0.8, k + 5)
        C.tapete("arriba", 0, 40, 30, w, 0.7, k), C.tapete("arriba", 40, 0, w, 26, 0.7, k + 3)
    sale["Basa"] = L
    L = Lienzo(60, 128, 60, (-30, 0, -30), semilla=4)
    b = (8, 0, 8, 52, 128, 52)
    C = L.caja(*b)
    L.bisel(b, 2, "xz")
    L.despostillar(b, 22, 6, 5)
    for k, lado in enumerate(("frente", "der", "atras", "izq")):
        hiladas(C, lado, 21, (16, 30), 7 + k)
        C.hundir(lado, rect(C.hoja(lado), 9, 30, 26, 40), 1)
        M = cuadros(C.hoja(lado), 12, 34, 20, 3)
        rect(M, 21, 56, 3, 3), rect(M, 21, 61, 3, 5), rect(M, 21, 72, 3, 3), rect(M, 21, 18, 3, 5), rect(M, 21, 25, 3, 3)
        C.grabar(lado, M)
        C.grieta(lado, 4 + 9 * k, 100, 0.4, -1, 26, k + 3), C.grieta(lado, 30, 0, -0.3, 1, 26, k + 13)
        C.musgo(lado, 2 + 6 * k, 20 + 6 * k, 0, 46 - 6 * k, 0.75, k + 21), C.musgo(lado, 26 - 5 * k, 42 - 5 * k, 74, 40, 0.7, k + 31)
    sale["Fuste"] = L
    L = Lienzo(84, 48, 84, (-42, 0, -42), semilla=5)
    for k, (m, y0, y1, mat) in enumerate(((16, 0, 8, "oro"), (10, 8, 24, "piedra"), (4, 24, 42, "piedra"))):
        b = (m, y0, m, 84 - m, y1, 84 - m)
        C = L.caja(*b, mat)
        L.bisel(b, 2), L.despostillar(b, 10 if mat == "piedra" else 0, 6, k + 9)
        if mat == "piedra":
            for lado in ("frente", "der", "atras", "izq"):
                w, q = C.tam(lado)
                M = C.hoja(lado)
                if k == 2:
                    for x in range(8, w - 10, 14):
                        marco(M, x, 4, 9, 9, 2)
                    C.grabar(lado, M)
                else:
                    C.junta(lado, [(w // 3, 0), (w // 3, q - 1)]), C.junta(lado, [(w * 3 // 4, 0), (w * 3 // 4, q - 1)])
            C.musgo("frente", 10, 44, 0, 30, 0.7, k + 41), C.musgo("der", 20, 60, 0, 34, 0.7, k + 42), C.musgo("izq", 6, 40, 0, 30, 0.7, k + 43)
    sale["Capitel"] = L
    return sale


def muro():
    L = Lienzo(144, 136, 40, (-72, 0, -20), semilla=8)
    b = (8, 0, 8, 136, 128, 32)
    C = L.caja(*b)
    L.despostillar(b, 26, 8, 4)
    for lado in ("frente", "atras"):
        hiladas(C, lado, 21, (24, 46), 5)
        for u in (20, 84):
            C.hundir(lado, rect(C.hoja(lado), u - 4, 44, 32, 32), 1)
            C.grabar(lado, cuadros(C.hoja(lado), u, 48, 24, 3))
        for k in range(7):
            C.grieta(lado, 10 + 17 * k, 4 + 15 * k % 100, 0.5, 1, 26, k)
        C.musgo(lado, 4, 40, 0, 54, 0.7, 3), C.musgo(lado, 66, 90, 0, 36, 0.75, 4), C.musgo(lado, 104, 126, 0, 66, 0.7, 5)
    for lado in ("der", "izq"):
        hiladas(C, lado, 21, (14, 20), 6)
    return L


def altar():
    """Tarima con escalones y el símbolo grande que alumbra."""
    sale = {}
    L = Lienzo(144, 26, 144, (-72, 0, -72), semilla=12)
    b = (8, 0, 8, 136, 18, 136)
    C = L.caja(*b)
    L.bisel(b, 2, "xz"), L.despostillar(b, 16, 6, 3)
    for lado in ("frente", "der", "atras", "izq"):
        for u in (22, 48, 80, 106):
            C.junta(lado, [(u, 0), (u, 17)])
        C.junta(lado, [(0, 9), (127, 9)])
    f = "arriba"
    for k in range(1, 8):
        C.junta(f, [(k * 16, 0), (k * 16, 127)], -1.8, 0.6), C.junta(f, [(0, k * 16), (127, k * 16)], -1.8, 0.6)
    M = marco(marco(C.hoja(f), 12, 12, 104, 104, 4), 26, 26, 76, 76, 3)
    pegar(M, espiral(hoja(48, 48), 0, 0, 48, 5), 40, 40)
    C.grabar(f, M)
    sale["Altar"] = L
    L = Lienzo(144, 26, 48, (-72, 0, -24), semilla=13)
    b = (8, 0, 8, 136, 18, 40)
    C = L.caja(*b)
    L.bisel(b, 2), L.despostillar(b, 14, 6, 6)
    for lado, us in (("frente", (18, 47, 70, 101)), ("arriba", (25, 58, 86, 110)), ("atras", (30, 64, 90))):
        q = C.tam(lado)[1]
        for u in us:
            C.junta(lado, [(u, 0), (u, q - 1)])
        C.junta(lado, [(0, q // 2), (127, q // 2)], -1.8, 0.8)
        C.grieta(lado, 40, 0, 0.6, 1, 20, 3), C.grieta(lado, 96, 0, -0.5, 1, 20, 4)
    C.musgo("frente", 0, 26, 0, 12, 0.7, 7), C.musgo("frente", 98, 127, 0, 14, 0.7, 8), C.tapete("arriba", 90, 4, 127, 30, 0.6, 3), C.tapete("arriba", 0, 0, 24, 28, 0.6, 4)
    sale["Grada"] = L
    return sale


def antorcha():
    L = Lienzo(32, 74, 32, (-16, 0, -16), semilla=15)
    for k, (m, y0, y1, mat) in enumerate(((4, 0, 10, "piedra"), (8, 10, 34, "piedra"), (6, 34, 38, "oro"), (4, 38, 44, "madera"))):
        b = (m, y0, m, 32 - m, y1, 32 - m)
        C = L.caja(*b, mat)
        L.bisel(b, 1), L.despostillar(b, 6 if mat == "piedra" else 0, 4, k)
        if k == 1:
            for lado in ("frente", "der", "atras", "izq"):
                C.grabar(lado, marco(C.hoja(lado), 5, 6, 6, 8, 2))
    r = np.random.default_rng(4)  # fuego: lenguas de cubos, blancas abajo y rojas en la punta
    for x in range(7, 25, 2):
        for z in range(7, 25, 2):
            d = np.hypot(x - 15, z - 15)
            if d > 9.5:
                continue
            h = int(max(2, (30 - 3.0 * d) * r.uniform(0.55, 1.05)))
            for y in range(43, 43 + h, 2):
                f = (y - 43) / 28 + d / 16
                L.m[x:x + 2, y:y + 2, z:z + 2] = NUM["blanco" if f < 0.28 else "llama" if f < 0.62 else "fuego" if f < 0.95 else "brasa"]
    return L


def liana(sem, largo=96):
    L = Lienzo(28, largo, 20, (-14, -largo, -10), semilla=sem)
    r = np.random.default_rng(sem)
    for k in range(5):
        x, z, n = int(r.integers(4, 22)), int(r.integers(4, 14)), int(largo * r.uniform(0.35, 0.98))
        for y in range(0, n):
            Y = largo - 1 - y
            L.m[x, Y, z] = NUM["musgo"]
            L.t[x, Y, z] = -2
            if y % 3 == 0:
                for _ in range(2):
                    dx, dz = r.integers(-2, 2, 2)
                    a, b2 = np.clip(x + dx, 0, 25), np.clip(z + dz, 0, 17)
                    L.m[a:a + 2, Y - 1:Y + 1, b2:b2 + 2] = NUM["musgo"]
                    L.t[a:a + 2, Y - 1:Y + 1, b2:b2 + 2] = r.integers(-1, 3)
            if r.random() < 0.06:
                x = int(np.clip(x + r.integers(-1, 2), 3, 24))
    return L


def mata(sem):
    n = 40
    L = Lienzo(n, 34, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    for k in range(150):
        a, d = r.uniform(0, 2 * np.pi), r.uniform(0, 1) ** 0.7 * 15
        h = int((1 - (d / 17) ** 2) * 24 * r.uniform(0.35, 1))
        x, z = int(n / 2 + d * np.cos(a)), int(n / 2 + d * np.sin(a))
        w = int(r.integers(2, 5))
        L.m[x:x + w, max(0, h - 2):h + 1, z:z + w] = NUM["musgo"]
        L.t[x:x + w, max(0, h - 2):h + 1, z:z + w] = r.integers(-2, 3)
    return L


def roca(sem, w, h, d):
    L = Lienzo(w + 8, h + 8, d + 8, (-w / 2 - 4, -1, -d / 2 - 4), semilla=sem)
    b = (4, 0, 4, 4 + w, h, 4 + d)
    C = L.caja(*b, "piedra", -1)
    L.bisel(b, 3), L.despostillar(b, 16, 9, sem)
    for lado in ("frente", "der", "atras", "izq", "arriba"):
        a, q = C.tam(lado)
        C.junta(lado, [(0, q // 2), (a - 1, q // 2)]), C.junta(lado, [(a // 3, 0), (a // 3, q // 2)]), C.junta(lado, [(a * 2 // 3, q // 2), (a * 2 // 3, q - 1)])
        C.grieta(lado, a // 2, 0, 0.4, 1, q, sem + a)
    C.tapete("arriba", 0, 0, w * 2 // 3, d, 0.75, sem), C.musgo("frente", 2, w // 2, 0, h // 2, 0.8, sem)
    return L


def jugador():
    """Aventurero de bloques, sólo para dar escala en los dibujos."""
    M = Modelo("Jugador")
    L = Lienzo(44, 48, 20, (-22, 0, -10), semilla=2)
    L.caja(14, 0, 6, 21, 16, 14, "pantalon"), L.caja(23, 0, 6, 30, 16, 14, "pantalon")
    L.caja(13, 16, 5, 31, 34, 15, "camisa")
    L.caja(5, 16, 6, 12, 34, 14, "cuero"), L.caja(32, 16, 6, 39, 34, 14, "cuero")
    L.caja(5, 26, 6, 12, 34, 14, "camisa"), L.caja(32, 26, 6, 39, 34, 14, "camisa")
    L.caja(16, 35, 4, 28, 47, 16, "cuero"), L.caja(15, 42, 3, 29, 48, 17, "pelo"), L.caja(15, 37, 11, 29, 48, 17, "pelo")
    L.caja(18, 17, 14, 26, 32, 18, "madera")
    M.pieza("Cuerpo", "", (0, 0, 0), L)
    A = Lienzo(8, 44, 8, (-21 + 1, 12, -30), semilla=3)
    A.caja(3, 0, 3, 5, 8, 5, "madera"), A.caja(1, 8, 2, 7, 10, 6, "oro"), A.caja(2, 10, 3, 6, 40, 5, "hierro"), A.caja(3, 40, 3, 5, 43, 5, "hierro")
    M.pieza("Espada", "Cuerpo", (0, 12, 0), A)
    return M


def uno(nombre, L):
    M = Modelo(nombre)
    M.pieza(nombre, "", (0, 0, 0), L)
    return M


def hacer(carpeta):
    todo = [uno("LosaA", losa(False, 1)), uno("LosaB", losa(False, 2)), uno("LosaC", losa(True, 3)), uno("Muro", muro()), uno("Antorcha", antorcha()),
            uno("LianaA", liana(1)), uno("LianaB", liana(2, 72)), uno("Mata", mata(3)), uno("RocaA", roca(4, 44, 26, 36)), uno("RocaB", roca(5, 26, 20, 30)), jugador()]
    todo += [uno(n, l) for n, l in columna().items()] + [uno(n, l) for n, l in altar().items()]
    for m in todo:
        m.exportar(carpeta)


if __name__ == "__main__":
    hacer(sys.argv[1] if len(sys.argv) > 1 else "sal")
