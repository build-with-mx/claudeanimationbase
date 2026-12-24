"""Guardián de Piedra: cubo antiguo con esquinas de oro, musgo, símbolos turquesa y un núcleo dorado. 24 studs de alto."""
import sys
import numpy as np
from taller import *

E = 8            # cubitos por stud
W, H, D = 128, 120, 104       # cuerpo
PATA = 72        # alto de las piernas
MG = 8           # aire alrededor en la rejilla

material("costra", Material(["#0E0807", "#190D0A", "#28140E", "#3A1D13", "#52291A", "#6E3A24", "#8C4E30"], 3, ruido=1.4))


def cuerpo():
    L = Lienzo(W + 2 * MG, H + 2 * MG, D + 2 * MG, (-W / 2 - MG, PATA - MG, -D / 2 - MG), semilla=11)
    B = (MG, MG, MG, MG + W, MG + H, MG + D)
    C = L.caja(*B)
    L.bisel(B, 3)
    L.despostillar(B, 26, 5, semilla=3)

    # ── frente ──
    f = "frente"
    # paneles hundidos donde van las grecas
    for u in (16, W - 16 - 28):
        for v in (12, H - 12 - 28):
            C.hundir(f, rect(C.hoja(f), u, v, 28, 28), 1)
    C.hundir(f, rect(rect(C.hoja(f), 18, 43, 20, 34), W - 38, 43, 20, 34), 1)
    M = C.hoja(f)
    esp = lambda: espiral(hoja(22, 22), 0, 0, 22, 3)
    e = esp()
    pegar(M, e[::-1], 19, 15), pegar(M, e[::-1, ::-1], W - 19 - 22, 15)
    pegar(M, e, 19, H - 15 - 22), pegar(M, e[:, ::-1], W - 19 - 22, H - 15 - 22)
    for k, v in enumerate((45, 56, 67)):
        for u in (23, W - 23 - 10):
            q = hoja(10, 9)
            marco(q, 0, 0, 10, 9, 2)
            rect(q, 4, 3, 2, 3)
            if k == 1:
                q[3:6, 0:2] = False
                q[3:6, 8:10] = False
            pegar(M, q, u, v)
    rombo(M, 64, 17, 12, 3), rect(M, 63, 16, 3, 3)
    rombo(M, 64, H - 18, 12, 3), rect(M, 63, H - 19, 3, 3)
    # rayas que llevan la luz al núcleo
    for v in (31, 34):
        rect(M, 63, v, 3, 2), rect(M, 63, H - v - 2, 3, 2)
    for u in (35, 38):
        rect(M, u, 59, 2, 2), rect(M, W - u - 2, 59, 2, 2)
    # marco del núcleo: escalón de piedra, aro de oro y pozo
    nu, nv, n = 42, 38, 44
    C.alzar(f, rect(C.hoja(f), nu, nv, n, n), 3)
    C.alzar(f, rect(C.hoja(f), nu + 2, nv + 2, n - 4, n - 4), 4)
    pozo = rect(C.hoja(f), nu + 7, nv + 7, n - 14, n - 14)
    oro = pozo & ~rect(C.hoja(f), nu + 11, nv + 11, n - 22, n - 22)
    for k in range(4, -14, -1):
        i, _ = C.donde(f, pozo, k)
        L.m[i] = AIRE
    for k in range(3, -12, -1):
        i, _ = C.donde(f, oro if k > -4 else oro & ~rect(C.hoja(f), nu + 9, nv + 9, n - 18, n - 18), k)
        L.m[i] = NUM["oro"]
    i, _ = C.donde(f, pozo, -13)
    L.m[i] = NUM["piedraOscura"]
    C.tono(f, marco(C.hoja(f), nu + 4, nv + 4, n - 8, n - 8, 1), -3, 4)
    C.grabar(f, M, "turquesa")

    # ── costados ──
    for lado, esp2 in (("der", False), ("izq", True)):
        C.hundir(lado, rect(C.hoja(lado), 40 if esp2 else 20, 36, 44, 48), 1)
        M = C.hoja(lado)
        cu = 62 if esp2 else 42
        cuadros(M, cu - 18, 42, 36, 4)
        for d in (22, 27, 32):
            rect(M, cu - 1, 60 - d - 2, 3, 3 if d < 30 else 5), rect(M, cu - 1, 60 + d, 3, 3 if d < 30 else 5)
        rombo(M, cu, 16, 9, 3), rect(M, cu - 1, 15, 3, 3)
        # columna de rayas junto al frente
        cx = 20 if esp2 else D - 20
        trazo(M, [(cx - 6, 34), (cx - 6, 88)], 3)
        for v in (36, 50, 64, 78):
            marco(M, cx + 1, v, 9, 9, 2)
        C.grabar(lado, M)

    # ── espalda ──
    M = C.hoja("atras")
    C.hundir("atras", rect(C.hoja("atras"), 38, 34, 52, 52), 1)
    cuadros(M, 43, 39, 42, 4)
    for s in (1, -1):
        for d in (24, 29, 34):
            rect(M, 63, 60 + s * d - (3 if s < 0 else 0), 3, 3), rect(M, 64 + s * d - (3 if s < 0 else 0), 59, 3, 3)
        rombo(M, 64, 60 + s * 44, 8, 3, "arriba" if s < 0 else "abajo")
        pegar(M, (e if s > 0 else e[::-1]), 10, 82 if s > 0 else 16), pegar(M, (e if s > 0 else e[::-1])[:, ::-1], W - 32, 82 if s > 0 else 16)
    C.grabar("atras", M)

    # ── tapa y fondo ──
    M = C.hoja("arriba")
    cuadros(M, 48, 36, 32, 3)
    rombo(M, 64, 52, 27, 3)
    for d in (30, 35, 40):
        rect(M, 63, 52 - d, 3, 3), rect(M, 63, 52 + d - 3, 3, 3), rect(M, 64 - d - 6, 51, 3, 3), rect(M, 64 + d + 4, 51, 3, 3)
    C.grabar("arriba", M)
    M = C.hoja("abajo")
    marco(M, 36, 26, 56, 52, 3)
    C.grabar("abajo", M)

    # ── uniones de los bloques, grietas ──
    r = np.random.default_rng(5)
    for lado in ("frente", "atras", "der", "izq", "arriba"):
        a, b = C.tam(lado)
        v, k = int(r.integers(12, 18)), 0
        while v < b - 6:  # hiladas de piedra, cada una con sus cortes
            C.junta(lado, [(0, v), (a - 1, v)], -1.6, 0.8)
            alto = int(r.integers(16, 25))
            u = int(r.integers(10, 30))
            while u < a - 6:
                C.junta(lado, [(u, v), (u, min(b - 1, v + alto))], -1.6, 0.8)
                u += int(r.integers(24, 44))
            v += alto
        for k in range(6):
            bu, bv = (0, int(r.integers(b))) if k % 2 else (int(r.integers(a)), 0 if r.random() < 0.5 else b - 1)
            C.grieta(lado, bu, bv, 1 if bu == 0 else 0.3, (1 if bv == 0 else -1) if not k % 2 else 0.3, int(r.integers(16, 34)), semilla=k + a)

    # ── trozos: la capa del frente son 3×3 y la de atrás 2×2, con la orilla quebrada ──
    x, y, z = [np.arange(n)[tuple(slice(None) if e == q else None for q in range(3))] for e, n in enumerate(L.m.shape)]
    x, y, z = x - MG, y - MG, z - MG
    orilla = lambda s, t=5: escalones(200, 7, t, s, 3)
    fr, at, ar, ab, iz, de = z, D - 1 - z, H - 1 - y, y, x, W - 1 - x

    def tiembla(caras, coord, sem):
        """El corte sólo se quiebra cerca de la piel, según la cara más próxima."""
        d = np.stack(np.broadcast_arrays(*[c for c in caras]))
        k = d.argmin(0)
        s = np.zeros(d.shape[1:], int)
        for i in range(len(caras)):
            o = orilla(sem * 10 + i)
            c = np.broadcast_to(np.clip(coord[i], 0, 199), s.shape)
            s = np.where((k == i) & (d.min(0) < 9), o[c], s)
        return s
    capa = (z >= 46 + tiembla((ar, ab, iz, de), (x, x, y, y), 1)).astype(int)
    col3 = (x >= 42 + tiembla((fr, ar, ab), (y, z, z), 2)).astype(int) + (x >= 86 + tiembla((fr, ar, ab), (y, z, z), 3))
    ren3 = (y >= 38 + tiembla((fr, iz, de), (x, z, z), 4)).astype(int) + (y >= 82 + tiembla((fr, iz, de), (x, z, z), 5))
    col2 = (x >= 68 + tiembla((at, ar, ab), (y, z, z), 6)).astype(int)
    ren2 = (y >= 56 + tiembla((at, iz, de), (x, z, z), 7)).astype(int)
    # el marco del núcleo no se parte
    enmarco = (z < 20) & (x >= W - nu - n) & (x < W - nu) & (y >= H - nv - n) & (y < H - nv)
    et = np.where(capa == 0, 1 + col3 + 3 * ren3, 10 + col2 + 2 * ren2)
    et = np.where(enmarco, 5, et)
    et = np.where((capa == 0) & (et == 5) & ~enmarco & (z < 20), np.where(x < W - nu - n, 4, np.where(x >= W - nu, 6, np.where(y < H - nv - n, 2, 8))), et)
    L.cortar(et.astype(np.uint8))
    # raya oscura donde un día se va a partir
    hondo = np.minimum.reduce(np.broadcast_arrays(fr, at, ar, ab, iz, de))
    cambia = np.zeros_like(L.m, bool)
    for eje in range(3):
        cambia |= (correr(L.p, eje, 1, 0) != L.p)
    piel = hondo <= 2
    L.t[cambia & piel & (L.m == NUM["piedra"])] -= 4

    # ── oro y musgo ──
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                antes = L.m.copy()
                L.esquinero(B, (sx, sy, sz), 26 if sy > 0 else 24, 2, 4, semilla=sx + 3 * sy + 9 * sz)
                nuevo = (L.m == NUM["oro"]) & (antes != NUM["oro"])
                L.p[nuevo] = {(-1, -1, -1): 1, (1, -1, -1): 3, (-1, 1, -1): 7, (1, 1, -1): 9, (-1, -1, 1): 10, (1, -1, 1): 11, (-1, 1, 1): 12, (1, 1, 1): 13}[(sx, sy, sz)]
    for lado, us in (("frente", ((27, 52, 20), (80, 100, 24))), ("der", ((26, 56, 22), (66, 82, 14))), ("izq", ((24, 44, 16), (50, 78, 24))), ("atras", ((26, 56, 26), (74, 102, 20)))):
        for k, (a, b, l) in enumerate(us):
            C.musgo(lado, a, b, 0, l, 0.8, semilla=a + 7 * k + len(lado), sube=0)
            # la misma mata trepa a la tapa
    C.tapete("arriba", 20, 74, 60, 103, 0.8, 1), C.tapete("arriba", 74, 70, 112, 103, 0.8, 2)
    C.tapete("arriba", 0, 22, 34, 80, 0.7, 3), C.tapete("arriba", 94, 20, 127, 70, 0.75, 4), C.tapete("arriba", 24, 0, 84, 24, 0.7, 5)
    C.musgo("frente", 0, 17, 34, 18, 0.7, 11), C.musgo("frente", W - 15, W, 40, 22, 0.7, 12)
    C.tapete("frente", 22, H - 18, 48, H, 0.75, 6), C.tapete("frente", 84, H - 14, 104, H, 0.7, 7)
    C.tapete("der", 70, H - 26, 100, H, 0.7, 8), C.tapete("izq", 4, H - 24, 36, H, 0.7, 9), C.tapete("atras", 20, H - 20, 60, H, 0.7, 10)

    # ── grietas que se encienden al partirse: nacen en los cortes y se riegan por la piel ──
    G = Lienzo(*L.m.shape, L.origen, semilla=6)
    r = np.random.default_rng(8)
    for lado, us, vs in (("frente", (42, 86), (38, 82)), ("atras", (68,), (64,)), ("der", (58,), (38, 64, 82)), ("izq", (46,), (38, 64, 82)), ("arriba", (42, 86), (58,)), ("abajo", (42, 86), (46,))):
        a, b = C.tam(lado)
        T = C.hoja(lado)
        for u in us:
            for v in range(int(r.integers(4, 12)), b - 4, 19):
                T |= C.grieta(lado, u, v, (1, -1)[int(r.integers(2))], r.uniform(-0.7, 0.7), int(r.integers(9, 22)), int(r.integers(9999)), 0)
        for v in vs:
            for u in range(int(r.integers(4, 12)), a - 4, 23):
                T |= C.grieta(lado, u, v, r.uniform(-0.7, 0.7), (1, -1)[int(r.integers(2))], int(r.integers(9, 20)), int(r.integers(9999)), 0)
        C.brasa(lado, T, G, ("brasa", "brasa", "brasaClara"), 3)

    # ── por dentro: hueco, corazón de brasa y venas en las grietas ──
    casco = 13
    hueco = hondo >= casco
    hueco &= ~(enmarco & (z < 26))
    hueco &= (L.m != NUM["oro"]) & (L.m != NUM["piedraOscura"])
    L.m[hueco] = AIRE
    L.nada = hueco
    return L, G, et, hondo, cambia


def brasas(L, et, hondo, cambia):
    """El corazón al rojo que se asoma cuando el cubo se parte."""
    V = Lienzo(*L.m.shape, L.origen, semilla=5)
    V.m[(hondo >= 15) & (hondo < 18)] = NUM["brasa"]
    # costras de roca encima, una por trozo: con el cubo cerrado sólo se asoma el fuego de los cortes; abierto, se ven las placas
    cerca = cambia.copy()
    for _ in range(3):
        for eje in range(3):
            cerca |= correr(cerca, eje, 1) | correr(cerca, eje, -1)
    q = [np.minimum(np.arange(n) // 4 * 4 + 1, n - 1) for n in V.m.shape]  # orillas en escalones de 4: menos triángulos
    roto = ruido3(V.m.shape, 9, 31)[np.ix_(*q)]
    placa = (hondo >= 13) & (hondo < 15) & ~cerca & (roto > 0.3)
    V.m[placa] = NUM["costra"]
    V.t[placa] += (ruido3(V.m.shape, 5, 33)[placa] - 0.5) * 3
    ancho = cambia.copy()
    for eje in range(3):
        ancho |= correr(cambia, eje, -1)
    V.m[ancho & (hondo >= 3) & (hondo < 16)] = NUM["brasa"]
    V.m[cambia & (hondo >= 2) & (hondo < 4)] = NUM["brasaClara"]
    # nada delante del pozo del núcleo
    x, y, z = np.ogrid[0:V.m.shape[0], 0:V.m.shape[1], 0:V.m.shape[2]]
    V.m[(z - MG < 28) & (abs(x - MG - 64) < 24) & (abs(y - MG - 60) < 24)] = AIRE
    return V


def nucleo():
    """El ojo: aro de oro, naranja, amarillo y blanco en escalones. Va suelto para que salga, mire y dispare."""
    n, p = 22, 12
    L = Lienzo(n + 4, n + 4, p + 4, (-n / 2 - 2, PATA + 60 - n / 2 - 2, -D / 2 - 2 - 1), semilla=2)
    C = L.caja(2, 2, 2, 2 + n, 2 + n, 2 + p, "oro")
    f = "frente"
    for k, (q, mat) in enumerate(((2, "naranja"), (4, "amarillo"), (7, "blanco"))):
        M = rect(C.hoja(f), q, q, n - 2 * q, n - 2 * q)
        C.hundir(f, M, 1)
        i, _ = C.donde(f, M, -1)
        L.m[i] = NUM[mat]
    L.bisel((2, 2, 2, 2 + n, 2 + n, 2 + p), 2)
    return L


def pupila():
    L = Lienzo(8, 8, 5, (-4, PATA + 60 - 4, -D / 2 - 3), semilla=4)
    C = L.caja(1, 1, 1, 7, 7, 4, "piedraOscura", -2)
    i, _ = C.donde("frente", rect(C.hoja("frente"), 3, 1, 2, 2), 0)
    L.m[i] = NUM["blanco"]
    return L


MANO = W / 2 + 50   # dónde flota el puño (la izquierda es la misma, volteada)


def mano():
    """Puño de bloques: palma con banda de oro, tres dedos de dos huesos y pulgar."""
    cx, techo = MANO, PATA + 66
    a, h, p = 60, 36, 50
    piezas = {}
    L = Lienzo(a + 12, h + 12, p + 12, (cx - a / 2 - 6, techo - h - 6, -p / 2 - 6 - 4), semilla=22)
    B = (6, 6, 6, 6 + a, 6 + h, 6 + p)
    C = L.caja(*B)
    L.bisel(B, 3), L.despostillar(B, 12, 5, 9)
    for lado in ("frente", "atras", "der", "izq"):  # banda de oro junto a los nudillos
        w, q = C.tam(lado)
        C.alzar(lado, rect(C.hoja(lado), 0, q - 9, w, 7), 1, "oro")
        C.tono(lado, rect(C.hoja(lado), 0, q - 6, w, 1), -2.5)
        for u in range(5, w - 3, 9):
            C.tono(lado, rect(C.hoja(lado), u, q - 9, 1, 3), -2)
    for lado in ("frente", "der", "izq", "atras"):
        w, q = C.tam(lado)
        n = 21
        C.hundir(lado, rect(C.hoja(lado), (w - n) // 2 - 2, 1, n + 4, n + 3), 1)
        C.grabar(lado, pegar(C.hoja(lado), cuadros(hoja(n, n), 0, 0, n, 3), (w - n) // 2, 3))
    C.grabar("arriba", pegar(C.hoja("arriba"), cuadros(hoja(24, 24), 0, 0, 24, 3), (a - 24) // 2, (p - 24) // 2))
    for lado, v in (("frente", 14), ("atras", 11), ("der", 15), ("izq", 12), ("arriba", 13)):
        w, q = C.tam(lado)
        C.junta(lado, [(0, v), (13, v), (13, 0)], -2, 0.8), C.junta(lado, [(w - 12, 0), (w - 12, v + 4), (w - 1, v + 4)], -2, 0.8)
    for x in (1, -1):
        for z in (1, -1):
            L.esquinero(B, (x, 1, z), 16, 2, 3, semilla=x + 3 * z + 1)
    for k, lado in enumerate(("frente", "der", "izq", "atras")):
        C.grieta(lado, 5 + 9 * k, 0, 0.3, 1, 16, k + 3)
    C.tapete("arriba", 8, -8, 52, 24, 0.75, 4), C.musgo("frente", 14, 34, 0, 9, 0.8, 6), C.musgo("izq", 8, 30, 0, 12, 0.8, 6), C.musgo("atras", 22, 44, 0, 13, 0.8, 7)
    piezas["Palma"] = (L, (cx, techo - 8, -4))
    # dedos: nudillo que baja y punta que se dobla hacia adentro
    y0 = techo - h
    for k in range(3):
        fx = cx + (k - 1) * 20
        A = Lienzo(28, 36, 32, (fx - 14, y0 - 31, -p / 2 - 6 - 5), semilla=31 + k)
        b = (4, 4, 4, 23, 32, 28)
        c = A.caja(*b)
        A.bisel(b, 3), A.despostillar(b, 5, 4, k)
        for lado in ("frente", "der", "izq"):
            w, q = c.tam(lado)
            c.junta(lado, [(0, 13), (w - 1, 13)], -2.6, 1.2)
            c.junta(lado, [(w // 2 + k - 1, 13), (w // 2 + k - 1, q - 1)], -2, 0.8)
        c.grieta("frente", 4 + 3 * k, 26, 0.2, -1, 12, k + 1)
        if k == 1:
            c.grabar("frente", pegar(c.hoja("frente"), marco(hoja(9, 8), 0, 0, 9, 8, 2), 5, 3))
        else:
            c.musgo("frente", 2, 14, 0, 7, 0.75, k + 40)
        piezas[f"Dedo{k + 1}"] = (A, (fx - 0.5, y0 - 2, -p / 2 + 5))
        A = Lienzo(28, 32, 32, (fx - 14, y0 - 32, -p / 2 + 14), semilla=37 + k)
        b = (4, 4, 4, 23, 28, 28)
        c = A.caja(*b)
        A.bisel(b, 3), A.despostillar(b, 5, 4, k + 7)
        c.junta("abajo", [(0, 11), (18, 11)], -2.4, 0.8), c.junta("atras", [(0, 10), (18, 10)], -2.4, 1), c.junta("der", [(12, 0), (12, 23)], -2, 0.8), c.junta("izq", [(10, 0), (10, 23)], -2, 0.8)
        c.grieta("abajo", 7, 0, 0.1, 1, 14, k + 5), c.grieta("atras", 5 + 4 * k, 0, 0.1, 1, 14, k + 9)
        piezas[f"Punta{k + 1}"] = (A, (fx - 0.5, y0 - 24, -p / 2 + 15))
    # pulgar, del lado de adentro
    A = Lienzo(26, 40, 32, (cx - a / 2 - 21, y0 - 20, -22), semilla=51)
    b = (4, 4, 4, 22, 36, 26)
    c = A.caja(*b)
    A.bisel(b, 3), A.despostillar(b, 6, 4, 3)
    c.junta("izq", [(0, 15), (21, 15)], -2.6, 1.2), c.junta("frente", [(0, 15), (17, 15)], -2.6, 1.2), c.junta("atras", [(0, 15), (17, 15)], -2.6, 1.2)
    c.musgo("izq", 3, 16, 0, 8, 0.75, 44)
    piezas["Pulgar"] = (A, (cx - a / 2 + 1, y0 + 12, -6))
    return piezas


def pierna():
    cx = 32
    piezas = {}
    L = Lienzo(46, 28, 46, (cx - 23, PATA - 20, -23), semilla=61)  # muslo
    b = (6, 4, 6, 40, 24, 40)
    C = L.caja(*b)
    L.bisel(b, 2), L.despostillar(b, 5, 4, 3)
    M = rect(rect(C.hoja("frente"), 12, 0, 3, 20), 19, 0, 3, 20)
    C.grabar("frente", M), C.grieta("der", 6, 0, 0.2, 1, 16, 2), C.grieta("izq", 20, 0, -0.2, 1, 16, 3), C.grieta("atras", 14, 0, 0.2, 1, 16, 4)
    piezas["Muslo"] = (L, (cx, PATA, 0))
    L = Lienzo(54, 32, 54, (cx - 27, PATA - 40, -27), semilla=65)  # espinilla
    b = (6, 5, 6, 48, 27, 48)
    C = L.caja(*b)
    L.bisel(b, 3), L.despostillar(b, 8, 5, 5)
    M = rect(rect(C.hoja("frente"), 15, 0, 3, 22), 24, 0, 3, 22)
    rect(M, 18, 9, 6, 3)
    C.grabar("frente", M)
    C.junta("frente", [(33, 0), (33, 10), (41, 10)]), C.junta("der", [(0, 11), (20, 11), (20, 21)]), C.junta("izq", [(12, 0), (12, 12), (41, 12)]), C.junta("atras", [(0, 9), (41, 9)])
    C.tapete("frente", 24, 8, 46, 26, 0.8, 5), C.musgo("der", 4, 24, 0, 11, 0.8, 6), C.musgo("izq", 14, 34, 0, 9, 0.8, 7), C.tapete("arriba", 26, 14, 46, 46, 0.8, 9)
    piezas["Espinilla"] = (L, (cx, PATA - 18, 0))
    L = Lienzo(68, 48, 72, (cx - 34, -6, -40), semilla=71)  # pie con puntas de oro
    b = (8, 6, 8, 60, 42, 64)
    C = L.caja(*b)
    L.bisel(b, 3), L.despostillar(b, 12, 5, 9)
    for lado in ("frente", "der", "izq", "atras"):
        w, q = C.tam(lado)
        n = 19
        C.hundir(lado, rect(C.hoja(lado), (w - n) // 2 - 2, 6, n + 4, n + 4), 1)
        C.grabar(lado, pegar(C.hoja(lado), cuadros(hoja(n, n), 0, 0, n, 3), (w - n) // 2, 8))
        C.junta(lado, [(0, 7), (w // 4, 7), (w // 4, 0)], -2.2, 1), C.junta(lado, [(w - 9, 0), (w - 9, 14), (w - 1, 14)], -2.2, 1)
        C.grieta(lado, 6, q - 1, 0.4, -1, 14, w + q)
    for x in (1, -1):
        for z in (1, -1):
            L.esquinero(b, (x, -1, z), 18, 2, 4, semilla=x + 3 * z + 20)
    C.musgo("frente", 2, 15, 0, 16, 0.8, 8), C.musgo("der", 30, 52, 0, 15, 0.8, 9), C.musgo("izq", 8, 26, 0, 14, 0.8, 10), C.tapete("arriba", 30, 4, 58, 54, 0.6, 11)
    piezas["Pie"] = (L, (cx, 36, 0))
    return piezas


def punta():
    """Pirámide de cabeza que asoma por abajo cuando deja las piernas y flota."""
    sale = []
    y = PATA
    for k, (a, p, h) in enumerate(((84, 72, 14), (58, 50, 13), (36, 32, 12), (18, 16, 11))):
        L = Lienzo(a + 12, h + 10, p + 12, (-a / 2 - 6, y - h - 5, -p / 2 - 6), semilla=80 + k)
        b = (6, 5, 6, 6 + a, 5 + h, 6 + p)
        C = L.caja(*b)
        L.bisel(b, 2), L.despostillar(b, 10 - 2 * k, 5, k)
        for lado in ("frente", "der", "izq", "atras"):
            w, q = C.tam(lado)
            M = C.hoja(lado)
            if k < 3:
                marco(M, w // 2 - 5, 3, 10, 8, 2)
                for d in range(12, w // 2 - 4, 7):
                    rect(M, w // 2 - d - 2, 5, 4, 2), rect(M, w // 2 + d - 2, 5, 4, 2)
            else:
                rect(M, w // 2 - 1, 0, 3, q)
            C.grabar(lado, M)
            C.grieta(lado, w // 5, 0, 0.3, 1, 10, k + w)
        if k < 2:
            C.musgo("frente", 6, 26, 2, 12, 0.7, k + 1, grueso=1), C.musgo("der", 10, 34, 2, 12, 0.7, k + 2, grueso=1), C.musgo("atras", 30, 52, 2, 12, 0.7, k + 3, grueso=1)
        sale.append((f"Punta{'ABCD'[k]}", L, (0, y, 0)))
        y -= h
    return sale


def piedritas():
    r = np.random.default_rng(9)
    sale = []
    for s in (1, -1):
        for k, (dx, dy) in enumerate(((-14, -66), (3, -74), (16, -64))):
            n = 9 - k % 2 * 2
            cx, y = s * MANO + dx, PATA + 58 + dy
            L = Lienzo(n + 4, n + 4, n + 4, (cx - n / 2 - 2, y - n / 2 - 2, -8 - n / 2 + k * 5), semilla=90 + k + s)
            b = (2, 2, 2, 2 + n, 2 + n, 2 + n)
            L.caja(*b), L.bisel(b, 1), L.despostillar(b, 4, 3, k)
            sale.append((f"Piedrita{'D' if s > 0 else 'I'}{k + 1}", f"Palma{'D' if s > 0 else 'I'}", L, (cx, y, -8 + k * 5)))
    for k in range(8):
        n = int(r.integers(10, 18))
        a = k * np.pi / 4
        cx, y, cz = 84 * np.cos(a), PATA + 20 + 10 * (k % 3), 74 * np.sin(a)
        L = Lienzo(n + 6, n + 6, n + 6, (cx - n / 2 - 3, y - n / 2 - 3, cz - n / 2 - 3), semilla=100 + k)
        b = (3, 3, 3, 3 + n, 3 + n, 3 + n)
        C = L.caja(*b)
        L.bisel(b, 1), L.despostillar(b, 5, 3, k)
        for q, lado in enumerate(("frente", "der", "atras", "izq", "arriba", "abajo")):
            m2 = n // 2 + (q + k) % 3 - 1
            C.junta(lado, [(0, m2), (n - 1, m2)], -2.6, 1.2), C.junta(lado, [(m2, 0), (m2, m2 if q % 2 else n - 1)], -2.6, 1)
            C.grieta(lado, int(r.integers(1, n - 1)), 0, 0.3, 1, n // 2, k * 7 + q)
        if k % 3 == 0:
            for lado in ("frente", "arriba"):
                C.grabar(lado, marco(C.hoja(lado), 2, 2, 8, 8, 2))
        sale.append((f"Escombro{k + 1}", "", L, (cx, y, cz)))
    return sale


def hacer(carpeta):
    M = Modelo("JefePiedra", E)
    L, G, et, hondo, cambia = cuerpo()
    centro = (0, PATA + H / 2, 0)
    V = brasas(L, et, hondo, cambia)
    M.pieza("Corazon", "", centro, V, fase=2)
    for k in range(1, 14):
        i = np.argwhere((L.p == k) & (L.m > 0))
        c = (i.min(0) + i.max(0) + 1) / 2 + L.origen
        M.pieza(f"Trozo{k}", "Corazon", tuple(c), L, k)
        if ((G.p == k) & (G.m > 0)).any():
            M.pieza(f"Brasa{k}", f"Trozo{k}", tuple(c), G, k, fase=2)
    M.pieza("Nucleo", "Corazon", (0, PATA + 60, -D / 2 + 6), nucleo())
    M.pieza("Pupila", "Nucleo", (0, PATA + 60, -D / 2), pupila(), fase=2)
    brazo, pie = mano(), pierna()
    for q, s in (("D", 1), ("I", -1)):
        for n, (l, a) in brazo.items():
            padre = "" if n == "Palma" else (f"Dedo{n[-1]}{q}" if n.startswith("Punta") else f"Palma{q}")
            M.pieza(f"{n}{q}", padre, (a[0] * s, a[1], a[2]), l, espejo=s < 0)
        for n, (l, a) in pie.items():
            M.pieza(f"{n}{q}", {"Muslo": "Corazon", "Espinilla": f"Muslo{q}", "Pie": f"Espinilla{q}"}[n], (a[0] * s, a[1], a[2]), l, espejo=s < 0, fase=1)
    for n, l, a in punta():
        M.pieza(n, "Corazon", a, l, fase=2)
    for n, padre, l, a in piedritas():
        M.pieza(n, padre, a, l, **({"fase": 2} if n.startswith("Escombro") else {}))
    return M.exportar(carpeta)


if __name__ == "__main__":
    hacer(sys.argv[1] if len(sys.argv) > 1 else "sal")
