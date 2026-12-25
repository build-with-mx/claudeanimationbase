"""Pasa a cubitos (pixel art en 3D) los kits de caras planas de facetas.py: mismas piezas, mismos nombres, mismas medidas y mismo origen.

Cada pieza se vuelve a esculpir sobre una rejilla: las caras dicen qué cubos hay y de qué tono; por dentro va maciza. Luego la pinta el mismo
Lienzo de los jefes (orillas con luz, rincones con sombra) y la exporta el mismo Modelo, así que el juego no nota la diferencia.

    exportar(kit, carpeta, cubo=0.5)                 todas las piezas con cubos de medio stud
    exportar(kit, carpeta, cubo={"*": .5, "Daga": .25}, fino=2)     fino: cuántos pixeles de textura por lado de cada cubo
"""
import json
import struct
from pathlib import Path

import numpy as np

from taller import LADOS, NUM, Lienzo, Material, Modelo, correr, material

EMPUJA = 0.32  # cuánto se mete la muestra bajo la piel (en cubos): la orilla que cae justo entre dos cubos se queda con el de adentro


def _triangulos(p, uv):
    for i in range(1, len(p) - 1):
        yield p[[0, i, i + 1]], (None if uv is None else uv[[0, i, i + 1]])


def _riega(tri, uv, paso):
    """Puntos parejos sobre un triángulo, separados `paso` a lo más, con su lugar en la textura."""
    lado = max(np.linalg.norm(tri[a] - tri[b]) for a, b in ((0, 1), (1, 2), (2, 0)))
    n = max(1, int(np.ceil(lado / paso)))
    i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1), indexing="ij")
    si = i + j <= n
    a, b = i[si] / n, j[si] / n
    # un pelín hacia el centro: nada cae justo en la orilla
    a, b = a * 0.998 + 0.001 / 3, b * 0.998 + 0.001 / 3
    c = 1 - a - b
    P = c[:, None] * tri[0] + a[:, None] * tri[1] + b[:, None] * tri[2]
    return P, (None if uv is None else c[:, None] * uv[0] + a[:, None] * uv[1] + b[:, None] * uv[2])


def _raya(q, paso, cubo):
    """Una tira de luz como rayita de un cubo de ancho (más, si la tira es más ancha): puntos por su eje."""
    q = np.asarray(q, float)
    k = len(q)
    largos = [np.linalg.norm(q[(i + 1) % k] - q[i]) for i in range(k)]
    if k == 3:
        i = int(np.argmin(largos))
        a0, a1, b0, b1 = q[i], q[(i + 1) % 3], q[(i + 2) % 3], q[(i + 2) % 3]
    else:
        i = 0 if largos[0] + largos[2] < largos[1] + largos[3] else 1
        a0, a1, b0, b1 = q[i], q[i + 1], q[(i + 3) % 4], q[(i + 2) % 4]
    ancho = max(np.linalg.norm(a1 - a0), np.linalg.norm(b1 - b0))
    n = max(1, int(round(ancho / cubo * 0.8)))
    m = max(2, int(np.ceil(max(np.linalg.norm(b0 - a0), np.linalg.norm(b1 - a1)) / paso)))
    f = (np.arange(n) + 0.5) / n
    g = np.linspace(0.02, 0.98, m)
    A, B = a0 + (a1 - a0) * f[:, None], b0 + (b1 - b0) * f[:, None]
    return (A[:, None] * (1 - g[None, :, None]) + B[:, None] * g[None, :, None]).reshape(-1, 3)


def _llena(hay):
    """Cubos encerrados por la cáscara (lo que el agua de afuera no alcanza)."""
    aire = ~np.pad(hay, 1)
    moja = np.zeros_like(aire)
    moja[0], moja[-1], moja[:, 0], moja[:, -1], moja[:, :, 0], moja[:, :, -1] = (True,) * 6
    while True:
        otra = moja.copy()
        for e in range(3):
            otra |= np.roll(moja, 1, e) | np.roll(moja, -1, e)
        otra &= aire
        otra |= moja & aire
        if (otra == moja).all():
            break
        moja = otra
    return ~moja[1:-1, 1:-1, 1:-1]


def _grande(a, n):
    return a.repeat(n, 0).repeat(n, 1).repeat(n, 2)


def _pule(hay, fijo, veces=1):
    """Rellena los hoyos de un cubo y quita las verrugas de un cubo: escalones limpios y menos triángulos. No toca lo de `fijo`."""
    for _ in range(veces):
        g = np.pad(hay, 1).astype(np.int8)
        n = sum(np.roll(g, s, e) for e in range(3) for s in (1, -1))[1:-1, 1:-1, 1:-1]
        nuevo = (hay & ~((n == 1) & ~fijo)) | (~hay & (n >= 5))
        if (nuevo == hay).all():
            break
        hay = nuevo
    return hay


def _sueltos(hay, menos):
    """Quita los montoncitos de menos de `menos` cubos que quedaron flotando lejos del cuerpo."""
    C = set(map(tuple, np.argwhere(hay)))
    todos, quita = len(C), []
    while C:
        cola = [C.pop()]
        junto = list(cola)
        while cola:
            x, y, z = cola.pop()
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    for c in (-1, 0, 1):
                        q = (x + a, y + b, z + c)
                        if q in C:
                            C.remove(q)
                            cola.append(q)
                            junto.append(q)
        if len(junto) < min(menos, todos):
            quita += junto
    hay = hay.copy()
    if quita:
        hay[tuple(np.array(quita).T)] = False
    return hay


def _rampas(tonos):
    """Dónde empieza cada escala de oscuro a claro dentro de una lista de tonos (piedra + turquesa + oro → tres)."""
    if len(tonos) <= 12:
        return [0]
    y = np.asarray(tonos, float) @ [0.3, 0.59, 0.11]
    return [0] + [i for i in range(1, len(y)) if y[i] < y[i - 1] - 40]


def _paleta(kit, tonos, ruido, filo):
    """Un material por escala de tonos (se comparte entre piezas del mismo kit)."""
    hexa = tuple("#%02X%02X%02X" % tuple(int(v) for v in t) for t in tonos)
    nombre = f"{kit}:{hexa}"
    if nombre not in NUM:
        material(nombre, Material(list(hexa), base=0, rugoso=0.9, ruido=ruido, filo=filo))
    return nombre


class _Rayas(Lienzo):
    """Las luces de una pieza: sólo las caras que dan al aire, pegadas encima del cuerpo (que va entero por debajo y así gasta menos)."""
    def __init__(self, cuerpo, prende, nombre):
        super().__init__(*cuerpo.m.shape, origen=tuple(cuerpo.origen), semilla=1)
        self.solido = cuerpo.m > 0
        self.m[prende & self.solido] = NUM[nombre]
        self.alza = 0.06

    def hornear(self):
        n = self.m.shape
        nada = np.zeros(n + (3,), np.uint8)
        cero = np.zeros(n, np.float32)
        return {lado: ((self.m > 0) & ~correr(self.solido, e, s), np.zeros(n, bool), nada, cero, cero) for lado, (e, s) in LADOS.items()}


def _corre(a, d, e):
    """a corrida d lugares sobre el eje e (entra vacío)."""
    b = np.zeros_like(a)
    n = a.shape[e]
    if abs(d) < n:
        de, a_ = [slice(None)] * 3, [slice(None)] * 3
        de[e], a_[e] = slice(max(0, -d), n - max(0, d)), slice(max(0, d), n - max(0, -d))
        b[tuple(a_)] = a[tuple(de)]
    return b


def _engorda(S, n):
    """Lo que es más delgado que n cubitos (láminas, púas, puntas) crece uno por lado, para que al pasar a cubos no se rompa."""
    E = S
    for e in range(3):
        E = np.logical_and.reduce([_corre(E, -k, e) for k in range(n)])
    for e in range(3):
        E = np.logical_or.reduce([_corre(E, k, e) for k in range(n)])
    for e in range(3):
        E = E | _corre(E, 1, e) | _corre(E, -1, e)
    flaco = S & ~E
    for e in range(3):
        flaco = flaco | _corre(flaco, 1, e) | _corre(flaco, -1, e)
    return S | flaco


def _forma(P, N, cubo, corte, finura=4, engorda=True):
    """Qué cubos hay: se hace primero con cubitos `finura` veces más chicos, se rellena por dentro y cada cubo se queda si está lleno al menos `corte`.
    Las puntas y las láminas más delgadas que un cubo se engordan antes. Regresa (hay, esquina)."""
    h = cubo / finura
    Q = P - N * h * 0.4
    lo = np.floor(P.min(0) / cubo + 1e-6).astype(int) - 1
    hi = np.ceil(P.max(0) / cubo - 1e-6).astype(int) + 1
    forma = tuple(hi - lo)
    fina = np.zeros(tuple(n * finura for n in forma), bool)
    I = np.floor(Q / h).astype(int) - lo * finura
    fina[tuple(np.clip(I, 0, np.array(fina.shape) - 1).T)] = True
    fina = _llena(fina)
    if engorda:
        fina = _engorda(fina, finura)
    x, y, z = forma
    parte = fina.reshape(x, finura, y, finura, z, finura).mean((1, 3, 5))
    A = parte >= corte
    g, ga = np.pad(parte, 1), np.pad(A, 1)
    junto = np.zeros_like(A)
    cima = np.zeros_like(A)
    for e in range(3):
        u, d = (np.roll(g, s, e)[1:-1, 1:-1, 1:-1] for s in (1, -1))
        au, ad = (np.roll(ga, s, e)[1:-1, 1:-1, 1:-1] for s in (1, -1))
        junto |= au | ad
        cima |= (parte >= u) & (parte >= d) & ((parte > u) | (parte > d))
    hay = A | ((parte >= 0.08) & ~junto & cima)
    g = np.pad(hay, 1)
    for e in range(3):
        hay |= (parte > 0.02) & np.roll(g, 1, e)[1:-1, 1:-1, 1:-1] & np.roll(g, -1, e)[1:-1, 1:-1, 1:-1]
    return hay, lo


def _cristales(lista, cubo, fino):
    """Cristales por escalones: capas cuadradas derechas que se recorren según su inclinación, un lado claro y otro oscuro, la punta blanca y una
    raya de luz al frente y atrás. lista: (cuerpo, G, s, p). Regresa {cubo: (tono, tonos)} y las rayas en pixeles finos."""
    hay, rayas = {}, set()
    medidos = []
    for c, G, s, p in lista:
        d = c.cristal
        a = G[:, 1] * s
        medidos.append((np.linalg.norm(a) * d["largo"], c, G * s, p, a * d["largo"]))
    for i, (largo, c, G, p, a) in enumerate(sorted(medidos, key=lambda m: m[0])):  # los grandes al final: mandan donde se enciman
        d = c.cristal
        r = np.random.default_rng(d["semilla"] * 31 + i)
        e = int(np.argmax(np.abs(a)))
        e1, e2 = [k for k in range(3) if k != e]
        sg = 1 if a[e] > 0 else -1
        r1, r2 = (d["radio"] * np.hypot(G[k, 0], G[k, 2]) for k in (e1, e2))
        n0, n1 = p[e] / cubo - sg * d["hunde"] * abs(a[e]) / cubo, (p[e] + a[e]) / cubo
        capas = range(int(np.round(n0)), int(np.round(n1))) if sg > 0 else range(int(np.round(n0)) - 1, int(np.round(n1)) - 1, -1)
        N = len(c.tonos) - 1
        nace, veta = r.uniform(-0.5, 0.5), r.integers(0, 5)
        cuantas = max(1, len(capas))
        for j, k in enumerate(capas):
            f = (j + 0.5) / cuantas
            g = d["base"] + (1 - d["base"]) * min(1.0, f / (1 - d["punta"])) if f < 1 - d["punta"] else max(0.0, (1 - f) / d["punta"])
            m1, m2 = (max(1, int(np.round(2 * q * g / cubo))) for q in (r1, r2))
            q1, q2 = p[e1] + a[e1] * f, p[e2] + a[e2] * f
            i1, i2 = int(np.round(q1 / cubo - m1 / 2)), int(np.round(q2 / cubo - m2 / 2))
            alto = 0.4 + f ** 1.25 * (N - 2.4) + nace
            for u in range(m1):
                for v in range(m2):
                    if min(m1, m2) >= 4 and u in (0, m1 - 1) and v in (0, m2 - 1):
                        continue  # esquinas matadas
                    lado = (u + 0.5) / m1 - 0.5 if e != 0 else (v + 0.5) / m2 - 0.5
                    t = alto + (1.1 if lado < -0.05 else -0.9 if lado > 0.05 else 0.3) * (m1 > 1)
                    if (j + u + v + veta) % 7 == 0:
                        t += 1.2
                    if j >= cuantas - max(1, round(cuantas * 0.12)):
                        t = N
                    cel = [0, 0, 0]
                    cel[e], cel[e1], cel[e2] = k, i1 + u, i2 + v
                    hay[tuple(cel)] = (min(max(t, 0), N), c.tonos)
            if d["filo"] and 0.24 < f and m1 * m2 >= 2:
                x = i1 * fino + (m1 * fino) // 2 - (1 if m1 % 2 == 0 else 0)
                for z in (i2 * fino, (i2 + m2) * fino - 1):
                    for w in range(fino):
                        cel = [0, 0, 0]
                        cel[e], cel[e1], cel[e2] = k * fino + w, x, z
                        rayas.add(tuple(cel))
    return hay, rayas


def esculpe(kit, copias, cubo, fino=2, luz="#EAFBFF", conluz=True, sololuz=False, ruido=0.0, filo=0.35, pule=2, corte=0.45, engorda=True, dura=0.0, escalones=True, sueltos=0):
    """Una pieza de facetas → un Lienzo. El lienzo mide `cubo / fino` por cubito."""
    paso = cubo / fino
    P, V, T, M, LP, LN = [], [], [], [], [], []
    mats = {}
    copias = [(c, np.asarray(G, float), s, np.asarray(p, float)) for c, G, s, p in copias]
    escalon = [q for q in copias if escalones and hasattr(q[0], "cristal")]
    if escalon and len(escalon) == len(copias):
        return _solo_cristales(kit, escalon, cubo, fino, luz, conluz, ruido, filo)
    for c, G, s, p in copias:
        vuelta = np.sign(np.linalg.det(G))
        cortes = _rampas(c.tonos)
        ks = np.array([mats.setdefault(_paleta(kit, c.tonos[a:b], ruido, filo), len(mats)) for a, b in zip(cortes, cortes[1:] + [len(c.tonos)])])
        llave = (c.tonos.astype(np.int64) * [65536, 256, 1]).sum(1)
        orden = np.argsort(llave)
        for pts, n, uv, col in c.hornear():
            Q, N = (pts @ G.T) * s + p, G @ n
            h, w = col.shape[:2]
            tono = orden[np.searchsorted(llave[orden], (col.astype(np.int64) * [65536, 256, 1]).sum(2))]
            for tri, u in _triangulos(Q, uv):
                pun, tex = _riega(tri, u, min(paso * 0.45, cubo / 4 * 0.7))
                x = np.clip((tex[:, 0] * w).astype(int), 0, w - 1)
                y = np.clip(((1 - tex[:, 1]) * h).astype(int), 0, h - 1)
                P.append(pun)
                V.append(np.broadcast_to(N, pun.shape))
                z = np.searchsorted(cortes, tono[y, x], "right") - 1
                T.append(tono[y, x] - np.array(cortes)[z])
                M.append(ks[z])
        if conluz or sololuz:
            for q in c.luces:
                r = (np.asarray(q) @ G.T) * s + p
                n = np.cross(r[1] - r[0], r[2] - r[0]) * vuelta
                r = _raya(r, paso * 0.5, paso)
                LP.append(r)
                LN.append(np.broadcast_to(n / max(1e-9, np.linalg.norm(n)), r.shape))
    P, V, T, M = np.concatenate(P), np.concatenate(V), np.concatenate(T).astype(float), np.concatenate(M)
    hay, lo = _forma(P, V, cubo, corte, engorda=engorda)
    if pule:
        hay = _llena(_pule(hay, np.zeros_like(hay), pule))
    if sueltos:
        hay = _sueltos(hay, sueltos)
    forma = hay.shape
    tope = np.array(forma) - 1
    lleno = _grande(hay, fino)
    # las luces: rayitas de un pixel fino sobre el cubo de más afuera que haya en ese punto; donde no hay cubo, no hay luz
    prende = np.zeros(lleno.shape, bool)
    if LP and not sololuz:
        LP, LN = np.concatenate(LP), np.concatenate(LN)
        falta = np.ones(len(LP), bool)
        for d in np.arange(1.0, -1.3, -0.5 / fino):
            I = np.clip(np.floor((LP + LN * d * cubo) / paso).astype(int) - lo * fino, 0, np.array(lleno.shape) - 1)
            si = falta & lleno[tuple(I.T)]
            prende[tuple(I[si].T)] = True
            falta &= ~si
    # los tonos, a pixeles finos: el promedio de lo pintado en cada uno; donde no hay nada, lo del cubo o lo del vecino
    R = P - V * EMPUJA * cubo
    I = np.clip(np.floor(R / cubo).astype(int) - lo, 0, tope)
    F = tuple(n * fino for n in forma)
    J = np.clip(np.floor(R / paso).astype(int) - lo * fino, 0, np.array(F) - 1)
    voto = np.zeros((len(mats),) + F)
    np.add.at(voto, (M,) + tuple(J.T), 1)
    fcual = voto.argmax(0)
    suyo = fcual[tuple(J.T)] == M
    suma, cuenta = np.zeros(F), np.zeros(F)
    np.add.at(suma, tuple(J[suyo].T), T[suyo])
    np.add.at(cuenta, tuple(J[suyo].T), 1)
    voto = np.zeros((len(mats),) + forma)
    np.add.at(voto, (M,) + tuple(I.T), 1)
    suyo = voto.argmax(0)[tuple(I.T)] == M
    sc, cc = np.zeros(forma), np.zeros(forma)
    np.add.at(sc, tuple(I[suyo].T), T[suyo])
    np.add.at(cc, tuple(I[suyo].T), 1)
    # lo que quedó sin pintar (rellenos, luces) toma el tono de junto
    med, sabe = np.where(cc > 0, sc / np.maximum(cc, 1), 0), cc > 0
    cual = voto.argmax(0)
    while not sabe[hay].all():
        g, gs = np.pad(med * sabe, 1), np.pad(sabe, 1).astype(float)
        gc = np.pad(cual, 1, mode="edge")
        num = sum(np.roll(g, s, e) for e in range(3) for s in (1, -1))[1:-1, 1:-1, 1:-1]
        den = sum(np.roll(gs, s, e) for e in range(3) for s in (1, -1))[1:-1, 1:-1, 1:-1]
        nuevo = ~sabe & (den > 0)
        for e in range(3):
            for s in (1, -1):
                v, vs = np.roll(gc, s, e)[1:-1, 1:-1, 1:-1], np.roll(gs, s, e)[1:-1, 1:-1, 1:-1]
                cual = np.where(nuevo & (vs > 0), v, cual)
        med = np.where(nuevo, num / np.maximum(den, 1), med)
        sabe |= nuevo

    def grande(a):
        return _grande(a, fino)
    t = np.where(cuenta > 0, suma / np.maximum(cuenta, 1), grande(med))
    if dura:  # más contraste entre pixeles vecinos
        t = grande(med) + (t - grande(med)) * (1 + dura)
    L = Lienzo(*F, origen=tuple(lo * fino), semilla=7)
    numeros = np.array([NUM[n] for n in mats], np.uint8)
    L.m[lleno] = numeros[np.where(cuenta > 0, fcual, grande(cual))][lleno]
    L.t[...] = t
    if not (sololuz or prende.any()):
        return L, None
    n = f"luz:{luz}"
    if n not in NUM:
        material(n, Material(luz=luz, derrame=1, fuerza=0.25))
    if sololuz:
        L.m[lleno] = NUM[n]
        return L, None
    return L, _Rayas(L, prende, n)


def _solo_cristales(kit, lista, cubo, fino, luz, conluz, ruido, filo):
    hay, rayas = _cristales(lista, cubo, fino)
    C = np.array(list(hay))
    lo, hi = C.min(0), C.max(0) + 1
    L = Lienzo(*((hi - lo) * fino), origen=tuple(lo * fino), semilla=7)
    for cel, (t, tonos) in hay.items():
        x, y, z = (np.array(cel) - lo) * fino
        s = np.s_[x:x + fino, y:y + fino, z:z + fino]
        L.m[s] = NUM[_paleta(kit, tonos, ruido, filo)]
        L.t[s] = t
    if not (conluz and rayas):
        return L, None
    n = f"luz:{luz}"
    if n not in NUM:
        material(n, Material(luz=luz, derrame=1, fuerza=0.25))
    prende = np.zeros(L.m.shape, bool)
    R = np.array(list(rayas)) - lo * fino
    R = R[((R >= 0) & (R < L.m.shape)).all(1)]
    prende[tuple(R.T)] = True
    return L, _Rayas(L, prende, n)


def _escala_glb(ruta, factor):
    """Cada pieza a su medida: multiplica sus vértices y su lugar."""
    b = ruta.read_bytes()
    nj = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + nj])
    datos = bytearray(b[20 + nj + 8:])
    for nodo in g["nodes"]:
        f = factor[nodo["name"].split("_luz")[0]]
        nodo["translation"] = [x * f for x in nodo["translation"]]
        ac = g["accessors"][g["meshes"][nodo["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
        o = g["bufferViews"][ac["bufferView"]].get("byteOffset", 0)
        a = np.frombuffer(bytes(datos[o:o + ac["count"] * 12]), np.float32) * np.float32(f)
        datos[o:o + ac["count"] * 12] = a.tobytes()
        a = a.reshape(-1, 3)
        ac["min"], ac["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    ruta.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos))
    fj = ruta.with_suffix(".json")
    ficha = json.loads(fj.read_text())
    for z in ficha["piezas"]:
        f = factor[z["nombre"].split("_luz")[0]]
        for k in ("articulacion", "centro", "tam"):
            z[k] = [round(x * f, 4) for x in z[k]]
    ficha["escala"] = 8
    fj.write_text(json.dumps(ficha, ensure_ascii=False, indent=1))
    return ficha


def exportar(kit, carpeta, cubo=0.5, fino=2, a_mano=None, **como):
    """kit: el de facetas. cubo y fino: un número, o {pieza: número, "*": número}. como: lo de `esculpe` (también por pieza).
    a_mano: {pieza: función que regresa Montones de a_mano.py}; sustituyen a la pieza del kit o se agregan."""
    carpeta = Path(carpeta)
    a_mano = dict(a_mano or {})

    def de(x, nombre):
        return x.get(nombre, x.get("*")) if isinstance(x, dict) else x
    M, factor = Modelo(kit.nombre, escala=1), {}

    def puestos(nombre, montones):
        for m in montones:
            L = m.lienzo()
            for capa in [L] + (m.rayas(L) or []):
                M.pieza(nombre, "", (0, 0, 0), capa)
            factor[nombre] = m.cubo / m.fino
    for nombre, copias, luz, conluz, sololuz, extra in kit.piezas:
        if nombre in a_mano:
            hace = a_mano.pop(nombre)
            if hace:
                puestos(nombre, hace())
            continue
        q, f = de(cubo, nombre), int(de(fino, nombre))
        L, brillo = esculpe(kit.nombre, copias, q, f, luz, conluz, sololuz, **{k: de(v, nombre) for k, v in como.items()})
        M.pieza(nombre, "", (0, 0, 0), L, **extra)
        if brillo is not None:
            M.pieza(nombre, "", (0, 0, 0), brillo, **extra)
        factor[nombre] = q / f
    for nombre, hace in a_mano.items():
        puestos(nombre, hace())
    M.exportar(carpeta)
    return _escala_glb(carpeta / f"{kit.nombre}.glb", factor)
