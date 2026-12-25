"""Piezas de ataque del Dragón de Jade, puestas cubo por cubo: el kit `PoderJade`.

Uso: python poder_jade.py            arma el kit en sal/ y cuenta triángulos
     python poder_jade.py solo A,B   sólo arma esas piezas en un kit de prueba (sal/PoderJade_prueba.*)

Medidas en studs, frente −Z (hacia allá vuela o avanza todo), las piezas de piso nacen en y = 0.
Las luces van en grises marcados (1 casi blanco, 0.75 claro, 0.5 el color vivo, 0.25 hondo): el juego las pinta de jade en calma y de violeta en furia.
Lo de textura (cristal y nube) va en jade muy pálido, casi neutro, porque el juego lo baña con ese mismo color.
"""
import sys
from pathlib import Path

import numpy as np

from a_mano import Monton, _azar, linea

SAL = Path(__file__).resolve().parent / "sal"
TAU = 2 * np.pi
JADE = ("#6F7F78", "#8A9A93", "#A4B4AC", "#BCCBC3", "#D1DED7", "#E3EDE8", "#F1F7F4", "#FCFEFD")      # cristal: jade muy pálido, de sombra a canto
NUBE = ("#7C8A8C", "#96A4A5", "#AEBBBB", "#C4D0CF", "#D8E2E0", "#E9F0EE", "#F7FBFA")                  # nube: igual de pálida, un pelo más fría


def _pon(M, cel, v):
    """Luz que no apaga a una más clara que ya esté."""
    cel = tuple(int(i) for i in cel)
    a = M.c.get(cel, 0)
    M.c[cel] = max(a, v) if not isinstance(a, tuple) else v


# ------------------------------------------------------------------ cristales de jade
def _prisma(M, bx, bz, w, h, dx, dz, vetas=None, claro=0.0):
    """Cristal de base cuadrada (w cubos) que sube h cubos corriéndose (dx, dz) por cubo y acaba en punta. El lado −X y el frente van más claros, la punta
    casi blanca. Si se da `vetas`, apunta ahí los cubos del frente (uno por renglón) para encender la veta."""
    for y in range(h):
        falta = h - 1 - y
        wy = min(w, 1 + falta)
        cx, cz = bx + dx * y, bz + dz * y
        x0, z0 = int(round(cx - wy / 2)), int(round(cz - wy / 2))
        for x in range(x0, x0 + wy):
            for z in range(z0, z0 + wy):
                t = 2.6 + claro + (1.5 if x == x0 else 0) + (0.9 if z == z0 else 0) - (1.2 if x == x0 + wy - 1 and wy > 1 else 0)
                if falta < w + 1:
                    t = 5.4 + (falta < 2) * 0.8 + (falta == 0) * 0.8
                elif y % 6 == 5:
                    t -= 0.7                                   # anillos de crecimiento
                M.c[(x, y, z)] = (float(np.clip(t, 0, 7)), JADE)
        if vetas is not None and falta > w and y >= 1:
            vetas.append((x0 + (wy // 2 + (0, 0, 1, 1, 0, 0, -1, -1)[y % 8]) % wy if wy > 2 else x0, y, z0))


def _racimo(cristales):
    """cristales: (x, z de la base, ancho, alto, corre en x, corre en z) en cubos; el primero es el mayor y lleva la veta encendida."""
    M = Monton(0.5, 2)
    vetas = []
    for k, (bx, bz, w, h, dx, dz) in reversed(list(enumerate(cristales))):
        _prisma(M, bx, bz, w, h, dx, dz, vetas if k < 2 else None, claro=0.5 if k == 0 else -0.3 * (k % 3))
    M.raya([v for v in vetas if v in M.c], 0.75)
    return [M]


def cristal_a():
    """Racimo chico (5 × 7 × 5): cinco cristales inclinados hacia −Z."""
    return _racimo([(0.5, 2.0, 3, 14, 0.03, -0.24), (-2.6, 1.0, 2, 9, -0.2, -0.26), (3.0, 0.5, 2, 7, 0.22, -0.3), (-0.6, -1.5, 2, 5, -0.05, -0.4), (2.2, 3.6, 2, 4, 0.1, 0.15)])


def cristal_b():
    """Racimo mediano (6 × 11 × 6)."""
    return _racimo([(0.0, 3.0, 4, 22, 0.02, -0.21), (-3.6, 1.6, 3, 15, -0.11, -0.24), (3.6, 1.0, 3, 12, 0.14, -0.27), (-1.0, -1.6, 2, 8, -0.04, -0.36),
                    (2.6, 4.4, 2, 6, 0.1, 0.1), (-4.0, 4.4, 2, 5, -0.2, 0.05)])


def cristal_c():
    """Racimo grande (7 × 15 × 7): la aguja mayor mide 15 studs."""
    return _racimo([(0.0, 4.0, 5, 30, 0.02, -0.19), (-3.9, 2.2, 3, 21, -0.07, -0.21), (3.6, 1.6, 4, 17, 0.08, -0.24), (-1.6, -1.4, 3, 12, -0.05, -0.3),
                    (3.2, -1.6, 2, 8, 0.1, -0.33), (-4.4, 5.6, 2, 7, -0.12, 0.0), (4.2, 5.6, 2, 6, 0.1, 0.1)])


# ------------------------------------------------------------------ fuego de dragón: lenguas que acaban en rizo de nube
def _flama2d(lenguas, ancho):
    """Dibujo plano {(u, y): tono} de `ancho` cubos. Cada lengua: (u de la base, ancho de la base, alto hasta el rizo, ladeo por cubo, vaivén, hacia dónde
    gira el rizo ±1, radio del rizo, ancho al empezar el rizo, fría). Es un trazo gordo que se adelgaza al subir y arriba se enrosca vuelta y cuarto, como
    las nubes del templo: corazón blanco, cuerpo del color vivo y pie hondo; las frías van en vivo y hondo."""
    G = {}
    for (u0, w0, h, lean, vaiven, giro, r0, w1, fria) in lenguas:
        pts = []
        for y in np.linspace(0, h, int(h * 4) + 1):
            pts.append((u0 + lean * y + vaiven * np.sin(np.pi * y / h), y, w0 + (w1 - w0) * (y / h) ** 0.8, 0.6 * y / h))
        x1 = u0 + lean * h
        for t in np.linspace(0, 1, int(r0 * 30) + 1):
            th = np.pi - t * 2.5 * np.pi
            r = r0 * (1 - 0.6 * t)
            pts.append((x1 + giro * (r0 + r * np.cos(th)), h + r * np.sin(th), w1 + (1.0 - w1) * min(1, t * 1.4), 0.6 + 0.4 * t))
        mejor = {}
        for (px, py, w, f) in pts:
            m = max(w / 2, 0.5)
            for u in range(int(np.floor(px - m)), int(np.ceil(px + m)) + 1):
                for y in range(max(0, int(np.floor(py - m))), int(np.ceil(py + m)) + 1):
                    d = np.hypot(u + 0.5 - px, y + 0.5 - py) / m
                    if d <= 1.0 and 0 <= u < ancho and d < mejor.get((u, y), (9, 0, 0))[0]:
                        mejor[(u, y)] = (d, f, w)
        for c, (d, f, w) in mejor.items():
            if fria:
                t = 0.5 if (d < 0.5 and w > 2.2) or f > 0.9 else 0.25
            elif f < 0.12 or (f < 0.3 and d > 0.62):
                t = 0.25 if d > 0.45 else 0.5                    # el pie, hondo
            elif f > 0.93:
                t = 1.0                                           # la punta del rizo
            else:
                t = 1.0 if d < 0.5 and w > 2.4 else 0.5
            G[c] = max(G.get(c, 0), t)
    return G


def _cruza(G1, G2, c1, c2, cubo=0.5):
    """Dos dibujos planos cruzados: el mayor de frente y, de lado, lenguas más bajas, para que se lea desde cualquier lado sin taparle el rizo.
    Las orillas van de 2 cubos de grueso, lo de adentro de 4 y el corazón de 6."""
    M = Monton(cubo)
    for G, c, eje in ((G1, c1, 0), (G2, c2, 2)):
        for (u, y), t in G.items():
            dentro = all((u + a, y + b) in G or y + b < 0 for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            muy = dentro and all((u + a, y + b) in G or y + b < 0 for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1)))
            for k in (range(-3, 3) if muy else range(-2, 2) if dentro else range(-1, 1)):
                _pon(M, (u - c, y, k) if eje == 0 else (k, y, u - c), t)
    return [M]


def nube_fuego_a():
    """Llama chica (5 × 5 × 5, cubos de 0.35): una lengua con su rizo y, cruzada, otra más baja que gira al revés."""
    return _cruza(_flama2d([(5.5, 8.0, 9.0, 0.0, 0.8, 1, 3.6, 2.6, False), (11.5, 3.0, 4.0, 0.15, 0.2, 1, 0.9, 1.4, True)], 14),
                  _flama2d([(8.5, 7.0, 6.0, 0.0, -0.5, -1, 2.4, 2.0, False), (2.5, 3.0, 3.5, -0.15, -0.2, -1, 0.9, 1.4, True)], 14), 7, 7, 0.35)


def nube_fuego_b():
    """Llama mediana (7 × 8 × 6): lengua mayor con rizo, una menor fría a su lado y dos bajas cruzadas."""
    return _cruza(_flama2d([(2.6, 3.4, 5.0, -0.1, -0.3, -1, 1.7, 1.6, True), (6.0, 6.0, 10.5, 0.0, 0.9, 1, 3.2, 2.2, False)], 14),
                  _flama2d([(8.6, 3.2, 3.5, 0.1, 0.3, 1, 1.5, 1.4, True), (4.2, 4.2, 5.5, 0.0, -0.4, -1, 1.9, 1.6, False)], 12), 7, 6)


def nube_fuego_c():
    """Llama grande (9 × 12 × 7): la lengua mayor acaba en un rizo gordo; a los lados y cruzadas, lenguas más bajas con rizo chico."""
    return _cruza(_flama2d([(3.6, 4.2, 8.0, -0.12, -0.4, -1, 2.4, 2.0, True), (13.0, 3.6, 6.0, 0.1, 0.3, 1, 2.0, 1.7, True), (8.5, 7.5, 17.0, -0.05, 1.2, 1, 4.5, 2.8, False)], 18),
                  _flama2d([(10.4, 3.6, 5.5, 0.1, 0.3, 1, 1.8, 1.5, True), (4.8, 4.8, 8.5, 0.0, -0.5, -1, 2.4, 1.8, False)], 14), 9, 7)


# ------------------------------------------------------------------ el zarpazo que vuela
def garra_ola():
    """Tres zarpazos paralelos en media luna (20 × 9 × 5), uno sobre otro y un poco ladeados, con el filo blanco hacia −Z. Origen al centro, en el piso."""
    M = Monton(0.5)
    R, cz = 29.0, 24.0
    for k, (yc, corta, atras) in enumerate(((3, 0.88, 2), (9, 1.0, 0), (15, 0.88, 2))):
        amax = np.degrees(np.arcsin(20 / R)) * corta
        ruido = _azar(40, 5 + k)
        for x in range(-20, 20):
            for z in range(-6, 8):
                px, pz = x + 0.5, z + 0.5 - atras
                r, a = np.hypot(px, pz - cz), np.degrees(np.arctan2(abs(px), cz - pz))
                f = a / amax
                if f >= 1 or r > R:
                    continue
                w = 5.2 * np.sqrt(1 - f * f) * (1 - 0.2 * f)
                fleco = ruido[int(a / 2.5) + (20 if px < 0 else 0)] * 2.2 * (1 - f * 0.5)
                if R - r >= max(1.0, w - fleco):
                    continue
                capa = int(R - r)
                v = 1.0 if capa < 1 else 0.5 if capa < 3 else 0.25
                y = yc + int(np.floor(0.09 * px))
                _pon(M, (x, y, z), v)
                if 1 <= capa and R - r < w - fleco - 1:            # el lomo, de dos cubos de alto
                    _pon(M, (x, y - 1, z), v)
    return [M]


# ------------------------------------------------------------------ la ola de nubes
G5 = ("#####", "#....", "#.###", "#...#", "#####")
G6 = (".####.", "#....#", "#.##.#", "#..#.#", ".###.#", ".....#")


def ola_nube():
    """Cresta de nubes en espiral (16 × 7 × 6) que corre por el piso hacia −Z: tres hileras de lomos, cada una más alta que la de adelante, con la greca
    encendida en el frente de cada lomo y el canto de arriba encendido. Se repite cada 15 studs: el dibujo es periódico y las orillas se enciman un stud."""
    M = Monton(0.5, 2)
    capas = ((-6, -2, 10, 0, 2, 4, G5, 0), (-2, 2, 15, 0, 5, 5, G6, 4), (2, 6, 10, 5, 9, 5, None, 0))      # z0, z1, periodo, fase, base, alto del lomo, greca, a qué altura
    rayas = []
    for x in range(-16, 16):
        xp = x % 30
        for j, (z0, z1, per, fase, base, amp, greca, gy) in enumerate(capas):
            u = (xp + fase) % per
            t = (u + 0.5) / per
            h = base + int(np.floor(amp * np.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + 0.5))
            for y in range(h):
                for z in range(z0, z1 + (1 if j < 2 else 0)):
                    tono = 2.0 + 2.6 * y / (base + amp) + (1.2 if y >= h - 2 else 0) - (1.0 if u in (0, per - 1) else 0) - 0.5 * j + (0.5 if z == z0 else 0)
                    M.c[(x, y, z)] = (float(np.clip(tono, 0, 6)), NUBE)
            rayas += [(x, h - 1, z0), (x, h - 1, z0 + 1)]
            if greca:
                gu = u - (per - len(greca[0])) // 2
                for y in range(gy, gy + len(greca)):
                    if 0 <= gu < len(greca[0]) and greca[len(greca) - 1 - (y - gy)][gu] == "#" and y < h - 1:
                        rayas.append((x, y, z0))
    M.raya([r for r in rayas if r in M.c], 1.0)
    return [M]


# ------------------------------------------------------------------ el aura de la perla
def perla_aura():
    """Aro de seis llamitas que se enroscan alrededor de la perla (9 × 9 × 9): cada una nace honda y delgada abajo y acaba gorda y blanca arriba, con un
    ganchito hacia afuera. El centro queda libre (cabe una esfera de 4 studs con holgura). Origen en el centro."""
    M = Monton(0.5)
    n, R = 80, 7.6
    for h in range(6):
        for i in range(n):
            f = i / (n - 1)
            lat, az = np.radians(-42 + 84 * f), h * TAU / 6 + f * np.radians(150)
            rr = R + (1.2 * (f - 0.88) / 0.12 if f > 0.88 else 0)                      # el ganchito
            c = rr * np.array([np.cos(lat) * np.cos(az), np.sin(lat), np.cos(lat) * np.sin(az)])
            g = 1 if f < 0.72 else 2
            v = 0.25 if f < 0.3 else 0.5 if f < 0.84 else 1.0
            q = np.floor(c - (g - 1) / 2).astype(int)
            for a in range(g):
                for b in range(g):
                    for d in range(g):
                        _pon(M, (q[0] + a, q[1] + b, q[2] + d), v)
    return [M]


# ------------------------------------------------------------------ la columna de luz
def columna_perla():
    """Columna de luz que cae (8 × 26 × 8): tubo hueco que arriba se deshace en barras, dos cintas blancas enroscadas por fuera y una corona que salpica
    en la base. Origen al centro, en el piso."""
    M = Monton(0.5)
    for x in range(-8, 8):
        for z in range(-8, 8):
            r = np.hypot(x + 0.5, z + 0.5)
            sector = int(np.floor((np.degrees(np.arctan2(z + 0.5, x + 0.5)) % 360) / 45))
            if 4.4 <= r < 5.5:                                     # el tubo
                for y in range(0, 52):
                    if y >= 46 and sector % 2:
                        continue
                    if y >= 36 and (sector % 4 == 1):
                        continue
                    if y % 13 == 12 and y < 36:                    # anillos huecos: se ve que es hueca
                        continue
                    M.c[(x, y, z)] = 0.5
            if 5.5 <= r < 7.9:                                     # la corona de la base: ocho picos que salpican hacia afuera
                pico = sector % 2 == 0
                alto = (1 if r >= 6.9 else 2) + (2 if pico and r >= 6.4 else 0) + (1 if pico and r >= 6.9 else 0)
                for y in range(alto):
                    _pon(M, (x, y, z), 1.0 if (pico and y >= alto - 1 and r >= 6.4) else 0.25)
    n = 150
    for h in range(2):                                             # las cintas
        antes = None
        for i in range(n):
            f = i / (n - 1)
            a = h * np.pi + f * TAU * 1.5
            p = np.array([6.6 * np.cos(a), 3 + f * 46, 6.6 * np.sin(a)])
            if antes is not None:
                for cel in linea(antes, p, 1):
                    for dy in (0, 1):
                        _pon(M, (cel[0], cel[1] + dy, cel[2]), 1.0)
            antes = p
    return [M]


# ------------------------------------------------------------------ pluma, campana y espirales
def pluma_jade():
    """Pluma de energía (1.6 × 0.65 × 6.5) que vuela a −Z: cañón blanco de punta a cola y barbas del color vivo con dos muescas."""
    M = Monton(0.325, 1, (-1, 0, 0))
    mitad = [0, 0, 1, 1, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 1, 2, 1, 0, 0, 0]
    for k, w in enumerate(mitad):
        z = k - 10
        for x in range(-w, w + 1):
            if x == 0:
                M.luz([(0, 0, z), (0, -1, z)], 1.0)
            else:
                M.luz([(x, 0, z)], 0.5)
    return [M]


def onda_campana():
    """La onda de la campana: aro de cubos de radio 10 y 2 de alto, en 24 tramos iguales separados por huecos parejos; cada tramo lleva una almena blanca.
    Origen al centro, en el piso; crece cambiándole la escala en X y Z."""
    M = Monton(0.5)
    for x in range(-20, 20):
        for z in range(-20, 20):
            r = np.hypot(x + 0.5, z + 0.5)
            if not 18.0 <= r < 20.0:
                continue
            u = (np.degrees(np.arctan2(z + 0.5, x + 0.5)) % 15.0) / 15.0
            if u > 0.74:                                           # hueco
                continue
            for y in (0, 1):
                M.c[(x, y, z)] = 0.5
            if 0.2 < u < 0.54:                                     # almena
                for y in (2, 3):
                    M.c[(x, y, z)] = 1.0
    return [M]


def espiral(r0, r1, alto=9.0, cubo=0.5):
    """Dos hilos enroscados que suben una vuelta, del radio r0 (abajo) al r1 (arriba): cola delgada y honda, cabeza gruesa y blanca."""
    M = Monton(cubo)
    n = 110
    for h in range(2):
        for i in range(n):
            f = i / (n - 1)
            a = h * np.pi + f * TAU
            r = (r0 + (r1 - r0) * f - 0.25) / cubo
            g = 1 if f < 0.42 else 2 if f < 0.78 else 3
            v = 0.25 if f < 0.26 else 0.5 if f < 0.8 else 1.0
            c = np.array([np.cos(a) * r, (0.25 + (alto - 1.5) * f) / cubo, np.sin(a) * r])
            q = np.floor(c).astype(int)
            for dy in range(g):
                for dr in range(2 if g > 1 else 1):                # la cabeza también engorda hacia adentro
                    p = np.floor(c - dr * np.array([np.cos(a), 0, np.sin(a)])).astype(int)
                    _pon(M, (p[0], q[1] + dy, p[2]), v)
    return [M]


PIEZAS = {
    "CristalJadeA": cristal_a, "CristalJadeB": cristal_b, "CristalJadeC": cristal_c,
    "NubeFuegoA": nube_fuego_a, "NubeFuegoB": nube_fuego_b, "NubeFuegoC": nube_fuego_c,
    "GarraOla": garra_ola, "OlaNube": ola_nube, "PerlaAura": perla_aura, "ColumnaPerla": columna_perla,
    "PlumaJade": pluma_jade, "OndaCampana": onda_campana,
    "EspiralA": lambda: espiral(5.0, 3.0), "EspiralB": lambda: espiral(3.0, 5.0),
}
TOPES = dict(CristalJadeA=900, CristalJadeB=900, CristalJadeC=2500, NubeFuegoA=900, NubeFuegoB=2500, NubeFuegoC=2500, GarraOla=2500, OlaNube=2500, PerlaAura=2500,
             ColumnaPerla=2500, PlumaJade=900, OndaCampana=2500, EspiralA=900, EspiralB=900)


def resumen(ficha):
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3, mallas=0))
        a["tri"] += z["triangulos"]
        a["mallas"] += 1
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    mal = []
    for n, a in t.items():
        pasa = a["tri"] > TOPES.get(n, 2500)
        mal += [n] if pasa else []
        print(f"  {n:14s} {a['tri']:5d} tri {a['mallas']} mallas  " + " × ".join(f"{h - l:5.2f}" for l, h in zip(a["lo"], a["hi"]))
              + "   x %.2f…%.2f  y %.2f…%.2f  z %.2f…%.2f" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]) + ("   ¡PASA!" if pasa else ""))
    print(f"  total {ficha['triangulos']} triángulos (tope 22000), {len(ficha['piezas'])} mallas (tope 40) | fuera de tope: {mal or 'ninguna'}")
    return t


def jade_kit():
    """Arma el kit completo en sal/PoderJade.glb/.json/_color.png (las piezas las pone `en_cubos.KITS["PoderJade"]`)."""
    from facetas import Kit
    k = Kit("PoderJade")
    resumen(k.exportar(SAL))
    return k


def prueba(nombres):
    import cubitos
    from facetas import Kit
    resumen(cubitos.exportar(Kit("PoderJade_prueba"), SAL, a_mano={n: PIEZAS[n] for n in nombres}))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "solo":
        prueba(sys.argv[2].split(","))
    else:
        jade_kit()
