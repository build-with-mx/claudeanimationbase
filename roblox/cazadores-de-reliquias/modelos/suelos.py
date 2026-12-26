"""Pisos con forma propia de las arenas (modelo «Suelos», crece ×2 en el juego; aquí un cubito = medio stud).
SueloF: la costra de basalto partida del Señor de la Guerra. Sus orillas son las mismas placas con que el juego decide dónde quema la lava
(tabla PLACAS de EscenarioGuerra.luau). Todo va pintado sobre una sola losa: lo único recortado es la orilla.
SueloG: el patio del Guardián de Piedra, con su cara de sello. Se pinta en templo_guardian.py; viaja aquí porque en la hoja del templo ya no cabe."""
import math
import re
import sys
from pathlib import Path

import numpy as np

import gigantes as GI
from gigantes import *
from hitos import dilata
from templo_guardian import suelo as suelo_g

AQUI = Path(__file__).resolve().parent
material("costraF", Material(["#2A2235", "#3A3048", "#4B3F5A", "#5D506D", "#6F6180", "#827392", "#9585A4", "#A998B6", "#BFAFC9"], 4, 0, 0.95, 0.55, 0.0))
material("costraT", Material(["#33263A", "#46364C", "#594760", "#6D5974", "#816C87", "#957F9A", "#A993AD", "#BDA9BF", "#D1C0D1"], 4, 0, 0.95, 0.55, 0.0))      # la misma, más tibia
material("calorF", Material(["#3A1E2A", "#542A30", "#713A36", "#8E4C3E", "#A8624A", "#C07C5C"], 2, 0, 0.95, 0.45, 0.0))                                      # piedra junto a la brasa
material("lechoF", Material(["#1E1420", "#2C1A26", "#40222A", "#5C2C2A", "#7E3A28", "#A84E26", "#D26A28"], 2, 0, 1.0, 0.9, 0.0))                             # lava que se enfrió
material("ascuaS", Material(luz="#B23A14", derrame=2, fuerza=0.3))


def placas():
    """[(tono, [polígonos])]: las que comparten altura y tono son la misma placa."""
    t = (AQUI.parent / "src/server/EscenarioGuerra.luau").read_text("utf-8")
    t = t[t.index("local PLACAS"):]
    filas = [[float(v) for v in re.findall(r"-?[\d.]+", q)] for q in re.findall(r"\{ ([-\d., ]+) \}", t[:t.index("\n}\n")])]
    sale, antes = [], None
    for q in filas:
        clave = (q[0], q[1])
        pol = [(q[i], q[i + 1]) for i in range(2, len(q), 2)]
        if clave == antes and any(p in sale[-1][1][-1] for p in pol):
            sale[-1][1].append(pol)
        else:
            sale.append((int(q[1]), [pol]))
        antes = clave
    return sale


def dentro(pol, x, z, holgura=0.0):
    """¿Está (x, z) dentro del polígono convexo, contando `holgura` studs de más?"""
    s = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pol, pol[1:] + pol[:1]))
    M = np.ones(np.broadcast(x, z).shape, bool)
    for a, b in zip(pol, pol[1:] + pol[:1]):
        dx, dz = b[0] - a[0], b[1] - a[1]
        d = ((x - a[0]) * dz - (z - a[1]) * dx) / math.hypot(dx, dz)
        M &= (d if s > 0 else -d) <= holgura
    return M


def vecinos(N):
    """Orillas entre regiones distintas: (la de arriba o izquierda, la de abajo o derecha)."""
    A, B = np.zeros(N.shape, bool), np.zeros(N.shape, bool)
    for e in (0, 1):
        q = np.moveaxis(N, e, 0)
        d = q[1:] != q[:-1]
        np.moveaxis(A, e, 0)[1:] |= d        # su vecino de −x o −z es otro: le da la luz
        np.moveaxis(B, e, 0)[:-1] |= d
    return A, B


def suelo_f():
    L = Zs(142, 0.5, 134, 901, k=2, m=0)
    r = L.r
    x, _, z = L.xyz(1)
    x3, z3 = np.broadcast_to(x, L.m.shape), np.broadcast_to(z, L.m.shape)
    PL = placas()
    X, Z = x3[:, 0, :], z3[:, 0, :]
    n = X.shape
    g1, g2 = ruido3((*n, 1), 9, 11)[..., 0], ruido3((*n, 1), 4, 12)[..., 0]
    quien = np.zeros(n, int)                                                # qué placa es cada cuadrito
    orilla = np.zeros(n, bool)
    for i, (_, pols) in enumerate(PL):
        D = np.zeros(n, bool)
        for p in pols:
            D |= dentro(p, X, Z, 0.35)
        quien[D & (quien == 0)] = i + 1
        orilla |= D
    lecho = np.hypot(X, Z) <= 59.5
    todo = orilla | lecho
    # la grieta: junto a la orilla de cada placa, con ancho disparejo; donde se juntan tres se abre más
    A, B = vecinos(quien)
    raya = (A | B) & todo
    cerca = np.zeros(n, np.float32)
    for k in range(1, 7):
        cerca += dilata(raya, k).astype(np.float32)
    # sólo entre dos placas o entre placa y lecho: la orilla de afuera se queda firme
    fuera = ~todo
    lejosDeFuera = ~dilata(fuera, 4)
    G = (quien == 0) & todo
    G |= dilata(raya, 1) & (g1 > 0.32) & lejosDeFuera
    G |= raya & lejosDeFuera
    G |= dilata(raya, 2) & (g1 > 0.62) & lejosDeFuera
    P_ok = todo
    L.m[:] = 0
    L.forma(np.broadcast_to(P_ok[:, None, :], L.m.shape), "costraF", 0.0)
    P = L.piel("arriba")
    assert P.n == n, (P.n, n)
    # ── cada placa se parte en losas de roca
    semillas = []
    for a in np.arange(-78, 79, 11.5):
        for b in np.arange(-74, 75, 11.5):
            semillas.append((a + r.uniform(-4.6, 4.6) + (5.7 if int(round((b + 74) / 11.5)) % 2 else 0), b + r.uniform(-4.6, 4.6)))
    semillas = np.array(semillas)
    ox, oz = (g2 - 0.5) * 3.2, (ruido3((*n, 1), 5, 13)[..., 0] - 0.5) * 3.2
    d = np.stack([np.hypot((X + ox - a), (Z + oz - b)) for a, b in semillas])
    losa = d.argmin(0) + 1 + quien * 1000
    tonos = {v: float(t) for v, t in zip(np.unique(losa), r.choice((-0.9, -0.5, -0.2, 0.0, 0.2, 0.5, 0.9), len(np.unique(losa))))}
    base = {1: -0.35, 2: 0.0, 3: 0.35}
    T = np.vectorize(tonos.get)(losa).astype(np.float32)
    for i, (tono, _) in enumerate(PL):
        T += np.where(quien == i + 1, base[tono], 0)
    P.tono(P.ok, T)
    tibias = np.isin(losa, [v for v in tonos if r.random() < 0.3]) & ~G
    P.mat(tibias, "costraT")
    a1, b1 = vecinos(losa)
    linea = b1 & ~G & P.ok
    P.tono(linea & (g2 > 0.22), -1.9)
    luzz = np.zeros(n, bool)
    luzz[1:, 1:] = linea[:-1, :-1]
    P.tono(luzz & ~linea & ~G, 0.75)
    # ── grietas finas que nacen de las grandes, y cuarteaduras
    for _ in range(46):
        k = r.integers(len(semillas))
        u, v = int((semillas[k][0]) * L.f), int((semillas[k][1]) * L.f)
        grieta(P, r, u, v, int(r.integers(9, 22)), r.uniform(-0.9, 0.9), r.uniform(-0.9, 0.9), hondo=-1.4)
    # ── ceniza que se junta y tizne
    P.tono((g1 > 0.7) & ~G, 0.55)
    P.tono((g1 < 0.24) & ~G, -0.5)
    # ── la orilla que da a la lava: quemada y tibia
    for k, t in ((7, -0.35), (4, -0.5), (2, -0.6)):
        P.tono(dilata(fuera, k) & todo & ~G, t)
    P.mat(dilata(fuera, 2) & todo & ~G & (g2 > 0.35), "calorF", 0.0)
    P.mat(dilata(fuera, 1) & todo & (g2 > 0.55), "calorF", 1.6)
    # ── las grietas grandes: piedra tibia, orilla oscura y brasa al fondo
    P.mat(dilata(G, 1) & ~G & todo, "calorF", -0.3)
    P.mat(dilata(G, 2) & ~dilata(G, 1) & ~G & todo & (g2 > 0.42), "calorF", 0.9)
    P.mat(G, "lechoF", 0.0)
    hondo = np.zeros(n, np.float32)
    for k in range(1, 5):
        hondo += (~dilata(~G, k)).astype(np.float32)
    P.tono(G, 0.6 + 0.0 * hondo)
    P.tono(G & dilata(~G, 1), -1.6)
    veta = np.abs(ruido3((*n, 1), 10, 21)[..., 0] - 0.5)
    ancho = G & (hondo >= 2)
    P.tono(ancho, -1.0), P.tono(ancho & (veta < 0.045), 3.2), P.tono(ancho & (veta >= 0.045) & (veta < 0.09), 1.2)
    # ── lo que arde, en cuadros de un stud
    H = L.gemelo(0.1)
    nx, nz = n[0] // 2, n[1] // 2
    m2 = (~dilata(~G, 1))[:nx * 2, :nz * 2].reshape(nx, 2, nz, 2).sum((1, 3))
    cerc = np.hypot(X, Z)[:nx * 2, :nz * 2].reshape(nx, 2, nz, 2).mean((1, 3))
    q = ruido3((nx, nz, 1), 5, 33)[..., 0]
    ve = np.abs(ruido3((nx, nz, 1), 6, 34)[..., 0] - 0.5)
    viva = (m2 >= 2) & (q > 0.4) & (cerc < 58) & (((hondo[:nx * 2, :nz * 2].reshape(nx, 2, nz, 2).mean((1, 3)) < 2)) | (ve < 0.07))
    V = np.zeros(n, bool)
    V[:nx * 2, :nz * 2] = np.kron(viva, np.ones((2, 2), int)).astype(bool)
    P.luz(H, V & G, "ascuaS", surco=0)
    # ── tajos de la espada del jefe: tres largos y hondos
    for cx, cz, an, lg in ((-36, 30, 24, 17), (40, 6, -38, 15), (8, -47, 8, 18), (6, 44, -16, 16)):
        c, s = math.cos(math.radians(an)), math.sin(math.radians(an))
        u, v = (X - cx) * c + (Z - cz) * s, -(X - cx) * s + (Z - cz) * c
        w = 0.75 * np.sqrt(np.clip(1 - (u / lg) ** 2, 0, 1))
        P.tono((np.abs(v) < w) & ~G, -2.6), P.tono((v > w) & (v < w + 0.55) & (np.abs(u) < lg * 0.9) & ~G, 1.0)
    L.sin_piso()
    return [P4(L), P4(H)]


PIEZAS = {"SueloF": suelo_f, "SueloG": suelo_g}

if __name__ == "__main__":
    solo = [q for q in sys.argv[1:] if q in PIEZAS] or None
    f = hacer_g("Suelos", PIEZAS, "sal/Suelos_tmp" if solo else "sal", solo)
    for z in f["piezas"]:
        print(f"  {z['nombre']:14s} {z['tam'][0] * 2:6.1f} × {z['tam'][1] * 2:5.2f} × {z['tam'][2] * 2:6.1f}   {z['triangulos']:5d} tri  {'luz ' + z['color'] if z['luz'] else ''}")
