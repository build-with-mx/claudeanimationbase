"""El río de la selva, pintado cuadrito por cuadrito en cuatro cuadros que se turnan: la corriente avanza por el cauce, la espuma lame las
orillas y donde cae la cascada salen aros. Sale un modelo plano (`Rio.glb` + `Rio.json`) con una sola textura: `Rio1` … `Rio4`.

Y con él su cascada (`Cascada1` … `Cascada4`): sale del canal del acueducto y cae en el estanque. Su origen es el punto CAIDA, a ras del agua.

    python rio.py [RelieveDatos.luau] [carpeta de salida, def sal] [foto.png]      # si cambia el terreno, se vuelve a correr
"""
import json
import re
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

LADO, PX = 4, 16  # studs por cuadro del terreno y pixeles por cuadro: un pixel mide un cuarto de stud
CUADROS = 4
CAIDA = (112.6, -447)  # donde acaba el canal (Relieve.CASCADA)
ALTO = 33.2  # del agua del estanque a la del canal
# De lo hondo a la espuma.
TONOS = np.array([(16, 84, 108), (22, 104, 124), (30, 126, 140), (46, 150, 154), (78, 180, 170), (132, 212, 192), (206, 242, 226), (244, 255, 248)], np.uint8)
azar = np.random.default_rng(55)


def leer(ruta):
    t = Path(ruta).read_text("utf-8")
    filas = re.findall(r'"([^"]+)"', re.search(r"Filas = \{(.*?)\n\t\}", t, re.S)[1])
    x0, z0 = (int(re.search(n + r" = (-?\d+)", t)[1]) for n in ("X0", "Z0"))
    matas = [(a, float(b), float(c), float(d)) for a, b, c, d in re.findall(r'\{ "(Nenufar|PiedraRio)", (-?[\d.]+), (-?[\d.]+), ([\d.]+)', t)]
    cauce = [(float(a), float(b)) for a, b in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", re.search(r"Cauce = \{(.*?)\n\t\}", t, re.S)[1])]
    return filas, x0, z0, matas, cauce


def ruido(forma, celda, semilla):
    """Ruido suave de 0 a 1, en bloques de `celda` pixeles."""
    r = np.random.default_rng(semilla)
    h, w = forma
    g = r.random((h // celda + 3, w // celda + 3))
    y, x = np.arange(h) / celda, np.arange(w) / celda
    i, j = y.astype(int), x.astype(int)
    fy, fx = (y - i)[:, None], (x - j)[None]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a, b, c, d = g[i][:, j], g[i][:, j + 1], g[i + 1][:, j], g[i + 1][:, j + 1]
    return a * (1 - fy) * (1 - fx) + b * (1 - fy) * fx + c * fy * (1 - fx) + d * fy * fx


def lejania(solido, hasta):
    """Distancia (en pixeles) de cada punto a lo sólido más cercano, hasta `hasta`."""
    inf = 1e6
    d = np.where(solido, 0.0, inf)
    for eje in (1,):
        for pasada in (1, -1):
            v = d if pasada == 1 else d[:, ::-1]
            for k in range(1, v.shape[1]):
                v[:, k] = np.minimum(v[:, k], v[:, k - 1] + 1)
    c = d ** 2
    r = c.copy()
    for k in range(1, hasta + 1):
        r[k:] = np.minimum(r[k:], c[:-k] + k * k)
        r[:-k] = np.minimum(r[:-k], c[k:] + k * k)
    return np.sqrt(r)


def pintar(filas, x0, z0, matas, cauce):
    agua = np.array([[c == "~" for c in f] for f in filas])
    arena = np.array([[c == "a" for c in f] for f in filas])
    iz, ix = np.nonzero(agua)
    i0, i1, k0, k1 = iz.min(), iz.max() + 1, ix.min(), ix.max() + 1
    # se pinta con un margen de un cuadro alrededor
    M = 1
    def corta(a):
        a = np.pad(a, M)
        return a[i0:i1 + 2 * M, k0:k1 + 2 * M]
    A, R = corta(agua), corta(arena)
    grande = lambda a: np.kron(a, np.ones((PX, PX), bool)).astype(bool)
    W, tierra = grande(A), grande(~A)
    alto, ancho = W.shape
    ox, oz = x0 + (k0 - M) * LADO, z0 + (i0 - M) * LADO  # la esquina, en studs
    pix = PX / LADO
    en = lambda x, z: ((x - ox) * pix, (z - oz) * pix)
    # el talud se mete 2 pixeles al agua; la rampa de arena, 5
    d = np.minimum(lejania(tierra, 60) - 2, np.where(grande(R).any(), lejania(grande(R), 60) - 5, 99))
    ondula = ruido(W.shape, 9, 1) * 4 - 2
    dd = d + ondula
    bloque = ruido(W.shape, 5, 2)
    base = np.select([dd < 6, dd < 13, dd < 24], [4, 3, 2], 1)
    base = np.where((dd >= 34) & (ruido(W.shape, 26, 3) > 0.52), 0, base)
    base = np.where((np.abs(dd - 13) < 3) & (bloque > 0.6), 3, base)
    base = np.where((np.abs(dd - 24) < 5) & (bloque > 0.62), 2, base)
    # hacia dónde corre en cada lugar
    P = np.array(cauce)
    lar = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    s = np.arange(0, lar[-1], 1.0)
    C = np.stack([np.interp(s, lar, P[:, 0]), np.interp(s, lar, P[:, 1])], 1)
    T = np.gradient(C, axis=0)
    T /= np.hypot(*T.T)[:, None]
    yy, xx = np.mgrid[0:A.shape[0] * 4, 0:A.shape[1] * 4]  # cada 4 pixeles basta
    pts = np.stack([ox + (xx + 0.5) * 4 / pix, oz + (yy + 0.5) * 4 / pix], -1).reshape(-1, 2)
    cerca = np.empty(len(pts), int)
    for k in range(0, len(pts), 4096):
        q = pts[k:k + 4096]
        cerca[k:k + 4096] = ((q[:, None] - C[None]) ** 2).sum(-1).argmin(1)
    F = T[cerca].reshape(*yy.shape, 2)  # dirección (x, z)
    # rayitas de corriente: nacen, corren, se apagan; cada una a su tiempo
    ys, xs = np.nonzero(W & (d > 4))
    n = len(ys) // 150
    cual = azar.choice(len(ys), n, replace=False)
    rayas = [(xs[c], ys[c], azar.integers(CUADROS), azar.choice([7, 10, 13, 16]), azar.random()) for c in cual]
    caida = np.array(en(CAIDA[0] - 1.9, CAIDA[1]))
    Y, X = np.mgrid[0:alto, 0:ancho]
    rad = np.hypot(X - caida[0], (Y - caida[1]))
    ang = np.arctan2(Y - caida[1], X - caida[0])
    piedras = [(*en(x, z), t) for q, x, z, t in matas if q == "PiedraRio"]
    lirios = [(*en(x, z), t) for q, x, z, t in matas if q == "Nenufar"]
    r1, r2 = ruido(W.shape, 7, 4), ruido(W.shape, 4, 5)
    cuadros = []
    for f in range(CUADROS):
        t = base.copy()
        # sombra bajo los lirios
        for x, y, k in lirios:
            t = np.where((np.abs(X - x - 3) / (9.5 * k) + np.abs(Y - y - 3) / (9 * k) < 1.25) & (t < 5), np.maximum(t - 1, 0), t)
        # corriente
        for x, y, fase, l, tono in rayas:
            j = (f + fase) % CUADROS
            largo = [l // 2, l, l, l // 2][j]
            px, py = float(x), float(y)
            avanza = j * 5
            for paso in range(avanza + largo):
                a, b = int(py), int(px)
                if not (0 <= a < alto and 0 <= b < ancho) or not W[a, b] or d[a, b] < 3:
                    break
                if paso >= avanza:
                    sube = 2 if tono > 0.8 and paso > avanza + largo * 0.45 else 1
                    t[a, b] = min(5, max(t[a, b], base[a, b] + sube))
                    if l > 12 and tono > 0.5 and a + 1 < alto and W[a + 1, b]:
                        t[a + 1, b] = max(t[a + 1, b], min(5, base[a + 1, b] + 1))
                vx, vz = F[min(a // 4, F.shape[0] - 1), min(b // 4, F.shape[1] - 1)]
                px, py = px + vx, py + vz
        # espuma de la orilla: crece y se encoge, y suelta una rayita que se va
        late = (np.floor(r1 * 8).astype(int) + f) % CUADROS
        franja = 1 + (r1 > 0.42) + (late < 2) * 1
        t = np.where(d <= franja, 6, t)
        t = np.where((d <= franja - 1.5) & (r2 > 0.55), 7, t)
        lejos = 4.5 + late * 1.3
        t = np.where((np.abs(d - lejos) < 0.75) & (r2 > 0.5) & (late > 0), 5, t)
        # las piedras parten la corriente
        for x, y, k in piedras:
            vx, vz = F[int(np.clip(y // 4, 0, F.shape[0] - 1)), int(np.clip(x // 4, 0, F.shape[1] - 1))]
            a, b = (X - x) * vx + (Y - y) * vz, -(X - x) * vz + (Y - y) * vx
            aro = np.hypot(a, b) - 12.5 * k
            t = np.where((aro > -4) & (aro < 1.4 + (late < 2)) & (r2 > 0.22), 6, t)
            for q in (0, 1):  # dos estelas que se abren río abajo
                corre = (a - 10 * k - (f + 2 * q) % CUADROS * 5) % 20
                t = np.where((a > 9 * k) & (a < 38 * k) & (np.abs(np.abs(b) - (8 * k + (a - 9 * k) * 0.32 - q * 5)) < 0.9) & (corre < 11 - q * 4), 5 + (a < 22 * k) * (1 - q), t)
        # al pie de la cascada hierve, y de ahí salen aros
        hervor = rad + (r1 - 0.5) * 7 + np.sin(ang * 5 + f * np.pi / 2) * 1.6
        aros = (rad + (r1 - 0.5) * 6 - f * 14 / CUADROS) % 14
        t = np.where((rad < 104) & (aros < 2.6 - rad / 62) & (r2 > 0.18 + rad / 240), np.where(rad < 56, 6, 5), t)
        t = np.where(hervor < 27, 6, t)
        t = np.where((hervor < 24) & (((np.floor(r2 * 9).astype(int) + f) % CUADROS) < 2), 7, t)
        t = np.where((hervor < 25) & (hervor > 12) & (r1 > 0.66), 5, t)
        cuadros.append(t)
    # destellos del sol: una rayita blanca que prende un instante
    libres = np.nonzero(W & (d > 8) & (rad > 60))
    for c in azar.choice(len(libres[0]), 170, replace=False):
        y, x, f = libres[0][c], libres[1][c], azar.integers(CUADROS)
        cuadros[f][y, x - 1:x + 2] = 7
        cuadros[(f + 1) % CUADROS][y, x] = 6
    return cuadros, A, (i0, k0, M), (ox, oz)


# La cascada son cuatro bloques de agua, cada uno más ancho y más afuera que el de arriba: x0, x1, y0, y1, medio ancho en z (studs).
BLOQUES = [(-1.0, 3.0, ALTO - 0.7, ALTO, 1.65), (-1.75, -0.35, 25.5, ALTO - 0.2, 1.65), (-2.5, -0.6, 13.5, 26.5, 2.0), (-3.25, -0.75, 0.0, 14.5, 2.5)]


def cortina():
    """El agua que cae, vista de frente: una tira por cuadro, de 2.5 studs a cada lado y tan alta como la cascada. Baja 12 pixeles cada vez
    y su dibujo se repite cada 48: por eso no se nota cuándo vuelve a empezar."""
    pix, vuelta, paso = PX // LADO, 48, 12
    alto, ancho = int(round(ALTO * pix)), 20
    r = np.random.default_rng(8)
    T = np.full((vuelta, ancho), 3)
    x = 0
    while x < ancho:  # hebras de uno a tres pixeles
        w = int(r.choice([1, 1, 2, 3]))
        tono = int(r.choice([2, 3, 4, 4, 5]))
        T[:, x:x + w] = tono
        for _ in range(2):  # y en cada una, tramos que brillan y otros hondos
            y, l = int(r.integers(vuelta)), int(r.integers(8, 22))
            T[(y + np.arange(l)) % vuelta, x:x + w] = min(7, tono + 2)
            T[(y + np.arange(2)) % vuelta, x:x + w] = min(7, tono + 3)
            y, l = int(r.integers(vuelta)), int(r.integers(5, 13))
            T[(y + np.arange(l)) % vuelta, x:x + w] = max(1, tono - 1)
        x += w
    tiras = []
    for f in range(CUADROS):
        c = T[(np.arange(alto) - f * paso) % vuelta].copy()
        salto = np.random.default_rng(20 + f)
        for x in range(ancho):  # abajo revienta en espuma, dispareja y distinta en cada cuadro
            h = int(9 + 7 * salto.random() + 4 * np.sin(x * 0.9 + f * 1.6))
            c[alto - h:, x] = 6
            c[alto - h // 2:, x] = 7
            if salto.random() < 0.35:
                c[alto - h - 5:alto - h - 2, x] = 7
        for y0 in (ALTO - 26.5, ALTO - 14.5):  # el borde de cada escalón, blanco
            a = int(round(y0 * pix))
            for x in range(ancho):
                c[a:a + 2 + int(salto.random() * 4), x] = 7 if salto.random() < 0.7 else 6
        tiras.append(c)
    return tiras


def rectangulos(A, tope=8):
    """Los cuadros de agua, juntados en rectángulos."""
    queda, r = A.copy(), []
    for i in range(A.shape[0]):
        for k in range(A.shape[1]):
            if not queda[i, k]:
                continue
            w = 1
            while w < tope and k + w < A.shape[1] and queda[i, k + w]:
                w += 1
            h = 1
            while h < tope and i + h < A.shape[0] and queda[i + h, k:k + w].all():
                h += 1
            queda[i:i + h, k:k + w] = False
            r.append((i, k, h, w))
    return r


def main():
    datos, sal = sys.argv[1] if len(sys.argv) > 1 else "../src/shared/RelieveDatos.luau", Path(sys.argv[2] if len(sys.argv) > 2 else "sal")
    filas, x0, z0, matas, cauce = leer(datos)
    cuadros, A, (i0, k0, M), (ox, oz) = pintar(filas, x0, z0, matas, cauce)
    if len(sys.argv) > 3:
        Image.fromarray(TONOS[np.where(np.kron(A, np.ones((PX, PX), bool)).astype(bool), cuadros[0], 0)]).save(sys.argv[3])
    R = rectangulos(A)
    # acomodo en la textura, con 2 pixeles de margen de su propio alrededor
    N, B = 1024, 2
    atlas = np.zeros((N, N, 3), np.uint8)
    atlas[...] = TONOS[2]
    piezas = sorted(((f, r) for f in range(CUADROS) for r in R), key=lambda q: (-q[1][2], -q[1][3]))
    x = y = fila = 0
    lugar = {}
    for f, (i, k, h, w) in piezas:
        a, b = w * PX + 2 * B, h * PX + 2 * B
        if x + a > N:
            x, y, fila = 0, y + fila, 0
        assert y + b <= N, "no cabe en la textura"
        atlas[y:y + b, x:x + a] = TONOS[np.pad(cuadros[f], B, "edge")[i * PX:(i + h) * PX + 2 * B, k * PX:(k + w) * PX + 2 * B]]
        lugar[f, i, k] = (x + B, y + B)
        x, fila = x + a, max(fila, b)
    y += fila
    tiras, lado = cortina(), []
    for f, c in enumerate(tiras):
        a, b = c.shape[1] + 2 * B, c.shape[0] + 2 * B
        assert y + b <= N, "no cabe la cascada en la textura"
        atlas[y:y + b, f * a:(f + 1) * a] = TONOS[np.pad(c, B, "edge")]
        lado.append((f * a + B, y + B))
    print(f"{A.sum()} cuadros de agua en {len(R)} rectángulos; textura usada hasta {(y + b) / N:.0%}")
    # el centro del río: el de sus cuadros de agua
    iz, ik = np.nonzero(A)
    cx = ox + (ik.min() + ik.max() + 1) / 2 * LADO
    cz = oz + (iz.min() + iz.max() + 1) / 2 * LADO
    from io import BytesIO
    b = BytesIO()
    Image.fromarray(atlas).save(b, "PNG", optimize=True)
    rug = BytesIO()
    Image.fromarray(np.full((4, 4, 3), (0, 150, 0), np.uint8)).save(rug, "PNG")  # apenas brillante
    trozos, vistas, accesos, nodos, mallas = bytearray(), [], [], [], []

    def guarda(q, destino=None):
        while len(trozos) % 4:
            trozos.append(0)
        vistas.append(dict(buffer=0, byteOffset=len(trozos), byteLength=len(q), **({"target": destino} if destino else {})))
        trozos.extend(q)
        return len(vistas) - 1

    def acceso(a, tipo, comp, destino):
        q = dict(bufferView=guarda(a.tobytes(), destino), componentType=comp, count=len(a), type=tipo)
        if tipo == "VEC3":
            q["min"], q["max"] = [float(c) for c in a.min(0)], [float(c) for c in a.max(0)]
        accesos.append(q)
        return len(accesos) - 1

    imagenes = [dict(bufferView=guarda(b.getvalue()), mimeType="image/png"), dict(bufferView=guarda(rug.getvalue()), mimeType="image/png")]
    ficha = dict(ejes="Roblox: +X derecha, +Y arriba, frente −Z", escala=1, piezas=[], centro=[cx, cz])

    def pon(nom, V, H, U, I):
        """Una malla: esquinas, hacia dónde mira cada una, su lugar en la textura y sus triángulos."""
        V = np.array(V, float)
        lo, hi = V.min(0), V.max(0)
        medio = (lo + hi) / 2
        giro = np.array([-1, 1, -1])  # ejes del archivo: media vuelta, así que el derecho de las caras no cambia
        P = ((V - medio) * giro).astype(np.float32)
        prim = dict(attributes=dict(POSITION=acceso(P, "VEC3", 5126, 34962), NORMAL=acceso((np.array(H, float) * giro).astype(np.float32), "VEC3", 5126, 34962),
                                    TEXCOORD_0=acceso(np.array(U, np.float32), "VEC2", 5126, 34962)), indices=acceso(np.array(I, np.uint32), "SCALAR", 5125, 34963), material=0)
        mallas.append(dict(name=nom, primitives=[prim]))
        nodos.append(dict(name=nom, mesh=len(mallas) - 1, translation=[float(c) for c in medio * giro]))
        ficha["piezas"].append(dict(nombre=nom, padre="", articulacion=[0, 0, 0], centro=[round(float(c), 4) for c in medio], tam=[round(float(c), 4) for c in hi - lo], triangulos=len(I) // 3, luz=False, junta=True, color=None, atlas=N))

    for f in range(CUADROS):
        V, U, I = [], [], []
        for i, k, h, w in R:
            u, v = lugar[f, i, k]
            q = len(V)
            for a, c in ((0, 0), (0, 1), (1, 1), (1, 0)):  # (fila, columna)
                V.append((ox + (k + c * w) * LADO - cx, 0, oz + (i + a * h) * LADO - cz))
                U.append(((u + c * w * PX) / N, (v + a * h * PX) / N))
            I += [q, q + 2, q + 1, q, q + 3, q + 2]
        # una carita al revés, medio stud abajo: así la pieza no es una hoja sin grueso (Roblox no las quiere)
        q, (a, _, c) = len(V), V[0]
        V += [(a, -0.5, c), (a + 1, -0.5, c), (a, -0.5, c + 1)]
        U += [U[0]] * 3
        I += [q, q + 1, q + 2]
        pon(f"Rio{f + 1}", V, [(0, 1, 0)] * q + [(0, -1, 0)] * 3, U, I)
    pix = PX / LADO
    for f in range(CUADROS):
        V, H, U, I = [], [], [], []

        def cara(esq, n, uv):
            """Un cuadro: sus cuatro esquinas en orden, hacia dónde mira y dónde está su dibujo (de la tira, en studs desde arriba)."""
            q = len(V)
            V.extend(esq)
            H.extend([n] * 4)
            U.extend(((lado[f][0] + a * pix) / N, (lado[f][1] + b * pix) / N) for a, b in uv)
            a, b, c = (np.array(e, float) for e in esq[:3])
            I.extend([q, q + 1, q + 2, q, q + 2, q + 3] if np.dot(np.cross(b - a, c - a), n) > 0 else [q, q + 2, q + 1, q, q + 3, q + 2])

        for x0_, x1_, y0_, y1_, m in BLOQUES:
            a, b = ALTO - y1_, ALTO - y0_  # de dónde a dónde de la tira
            for x_, n in ((x0_, -1), (x1_, 1)):
                cara([(x_, y1_, -m), (x_, y1_, m), (x_, y0_, m), (x_, y0_, -m)], (n, 0, 0), [(2.5 - m, a), (2.5 + m, a), (2.5 + m, b), (2.5 - m, b)])
            for z_, n in ((-m, -1), (m, 1)):
                w = x1_ - x0_
                cara([(x0_, y1_, z_), (x1_, y1_, z_), (x1_, y0_, z_), (x0_, y0_, z_)], (0, 0, n), [(0.5, a), (0.5 + w, a), (0.5 + w, b), (0.5, b)])
            cara([(x0_, y1_, -m), (x1_, y1_, -m), (x1_, y1_, m), (x0_, y1_, m)], (0, 1, 0), [(2.5 - m, a + x1_ - x0_), (2.5 - m, a), (2.5 + m, a), (2.5 + m, a + x1_ - x0_)])
        pon(f"Cascada{f + 1}", V, H, U, I)
    ficha["triangulos"] = sum(p["triangulos"] for p in ficha["piezas"])
    while len(trozos) % 4:
        trozos.append(0)
    g = dict(asset=dict(version="2.0", generator="rio"), scene=0, scenes=[dict(nodes=list(range(len(nodos))))], nodes=nodos, meshes=mallas,
             materials=[dict(name="pixel", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicRoughnessTexture=dict(index=1), metallicFactor=1, roughnessFactor=1))],
             textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], images=imagenes, samplers=[dict(magFilter=9728, minFilter=9728, wrapS=33071, wrapT=33071)],
             accessors=accesos, bufferViews=vistas, buffers=[dict(byteLength=len(trozos))])
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    glb = struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(trozos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(trozos), 0x004E4942) + bytes(trozos)
    sal.mkdir(parents=True, exist_ok=True)
    (sal / "Rio.glb").write_bytes(glb)
    (sal / "Rio.json").write_text(json.dumps(ficha, ensure_ascii=False, indent=1), "utf-8")
    Image.fromarray(atlas).save(sal / "Rio_color.png")
    print(f"Rio: {ficha['triangulos']} triángulos, {len(glb) // 1024} KB, centro en x {cx} z {cz}, mide {ficha['piezas'][0]['tam']}")


if __name__ == "__main__":
    main()
