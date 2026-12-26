"""Fotos de la fortaleza del Señor de la Guerra.
Uso: fotos_fortaleza.py [pieza Nombre[,…] | cerca Nombre[,…] | lejos Nombre[,…] | silueta Nombre[,…] | hoja | fondo | entrada | lados | todo | luz] [tmp] [chica] [juego]
`tmp` usa sal/Fortaleza_tmp/Fortaleza.glb (pruebas); `juego` pone en las hojas de revisión la luz morada y oscura de la arena."""
import json
import math
import struct
import sys

import numpy as np
from PIL import Image

import fotos_gigantes as f
from fotos_gigantes import caja, jugador, como_jugador, SAL, AQUI

F = "Fortaleza"
f.F, f.TMP = F, SAL / "Fortaleza_tmp"
f.DONDE = {F: (f.TMP if "tmp" in sys.argv else SAL) / F}
f.caja_de.__defaults__, f.pon.__defaults__ = (F, 2.0), (0, 0, 0, 0, F, None)
TMP, CHICA, pon, caja_de, plan = f.TMP, f.CHICA, f.pon, f.caja_de, f.plan
JUEGO = "juego" in sys.argv
CIELO = "#3A1226"
SUELO = "#5E5468"
NEUTRA = dict(desde=[-46, 62, -56], radio=120, sol="#fff0dc", fuerza=2.5, base=1.0, cielo="#d8cfe6", piso="#5c4a58", contra="#c9a0ff", contraF=0.9, contraDesde=[30, 22, 40])
# la luz de la arena (medida en guerra_hoy.jpg: el verde casi desaparece y los muros reciben mucho menos que el piso)
ARENA = dict(desde=[30, 80, 22], radio=150, sol="#ff7a9c", fuerza=0.95, base=0.62, cielo="#8a4a86", piso="#7a2c3c", contra="#8a5cff", contraF=0.3, contraDesde=[-20, 40, -60])
LUZ = ARENA if JUEGO else NEUTRA
AMB = 0.08 if JUEGO else 0.45
FONDO = CIELO if JUEGO else "#5b4a5e"
FOCOS = [dict(c="#ff8a42", f=110, r=60, en=[x, 6, z]) for x, z in ((-68, 44), (68, 40), (-66, -44), (68, -36))] + [dict(c="#b48cff", f=330, r=75, en=[0, 38, z]) for z in (-20, 30)] + \
        [dict(c="#ff8a42", f=170, r=48, en=[x, 19, -58]) for x in (-17, 17)]
PIEZAS = ["Ciudadela", "Eclipse", "MurallaF", "MurallaFB", "TorreF", "TorreFTramo", "BocaLava", "Pendon", "PuertaF", "PuenteF", "Catapulta", "TorreAsedio", "Arcos", "ArmasF", "ParapetoF", "EstandarteF", "BraseroF",
          "EmblemaF", "PlacaF"]
CUELGA = dict(BocaLava=3.0, Pendon=28.5)                                   # cuánto se levanta para que no se entierre en las fotos sueltas


# ───────────── una pieza ─────────────
def una(p, giros=(0, 38, 90, 180), lado=640, sube=12, n=None, zoom=None, mira=None):
    y0 = CUELGA.get(p, 0)
    lo, hi = caja_de(p)
    lo, hi = [lo[0], lo[1] + y0, lo[2]], [hi[0], hi[1] + y0, hi[2]]
    n = n or f"p_{p}"
    if p in ("EmblemaF", "PlacaF", "PuenteF"):
        giros, sube = (0, 0, 35, 180), (89, 20, 30, 20)
    tam = [b - a for a, b in zip(lo, hi)]
    orto = zoom or 1.1 * max(max(tam), 0.8 * math.hypot(tam[0], tam[2])) + 1.5
    c = mira or [(a + b) / 2 for a, b in zip(lo, hi)]
    fs = []
    for i, g in enumerate(giros):
        a, s = math.radians(g), sube[i] if isinstance(sube, (list, tuple)) else sube
        q = math.radians(s)
        cam = [c[0] - 300 * math.sin(a) * math.cos(q), c[1] + 300 * math.sin(q), c[2] - 300 * math.cos(a) * math.cos(q)]
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=cam, mira=c, cosas=[pon(p, 0, y0, 0), jugador(hi[0] + 3, lo[2] + 2)], fondo=FONDO, brillo=.25, brilloU=.9, ambiente=AMB,
                       extra=[caja([900, 1, 900], [0, -0.52, 0], SUELO)], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs, f"plan_{n}", TMP)
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(TMP / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


CERCA = dict(Ciudadela=((0, -86, 0, 0), (-10, -40, -14, -8)), PuertaF=((0, -34, 0, 2), (16, 26, 200, 2)), TorreAsedio=((0, -30, 0, -4), (17, -14, -50, 0)), Catapulta=((0, -30, 0, 6), (24, 8, 250, 6)),
             Arcos=((8, -34, 0, 0), (-30, -18, 50, 0)), TorreF=((0, -36, 0, -8), (20, -26, -40, -4)), BocaLava=((0, -14, 0, 4), (8, -10, -40, 4)), EstandarteF=((0, -20, 0, -2), (12, 12, 220, 0)),
             EmblemaF=((0, -28, 0, 20), (0, 0, 0, 20)), ArmasF=((0, -10, 0, 8), (9, 6, 235, 8)), ParapetoF=((0, -9, 0, 8), (7, 7, 225, 8)), BraseroF=((0, -8, 0, 8), (6, -6, -45, 8)))


def cerca(p, n=None):
    """Dos fotos con la cámara del juego, de cerca."""
    n, fs = n or f"c_{p}", []
    y0 = CUELGA.get(p, 0)
    for i, (x, z, g, baja) in enumerate(CERCA.get(p, ((0, -20, 0, 4), (12, -12, -45, 4)))):
        y = 0.3 if p == "EmblemaF" else 0
        fs.append(dict(n=f"{n}_{i}", ancho=1100, alto=760, cosas=[pon(p, 0, y0, 0), jugador(x, z, 180 + g, y)], extra=[caja([900, 1, 900], [0, -0.52, 0], SUELO)], fondo=FONDO, brillo=.28, brilloU=.88, ambiente=AMB,
                       luz=dict(LUZ, radio=60), **como_jugador(x, z, g, y, atras=22 if p in ("Ciudadela", "PuertaF", "TorreF", "Arcos", "TorreAsedio", "EmblemaF") else 13, baja=baja)))
    plan(fs, f"plan_{n}", TMP)
    q = 2 if CHICA else 1
    h = Image.new("RGB", (2200 // q, 760 // q))
    for i in range(len(fs)):
        h.paste(Image.open(TMP / f"{n}_{i}.png").convert("RGB"), (i * 1100 // q, 0))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


def lejos(p, d=130, giros=(0, 25), amplia=3):
    """A 130 studs, del tamaño que tiene en una pantalla de 1080 líneas con el campo de 70°, ampliada sin suavizar."""
    lo, hi = caja_de(p)
    k = 540 / math.tan(math.radians(35)) / d
    y0 = CUELGA.get(p, 0)
    W, H = int((2 * max(-lo[0], hi[0], -lo[2], hi[2]) + 6) * k), int((hi[1] + y0 + 6) * k)
    fs = []
    for i, g in enumerate(giros):
        a, cy = math.radians(g), (hi[1] + y0) / 2
        fs.append(dict(n=f"gl{i}", ancho=W, alto=H, fov=2 * math.degrees(math.atan(H / k / 2 / d)), camara=[-d * math.sin(a), cy + 4, -d * math.cos(a)], mira=[0, cy, 0], cosas=[pon(p, 0, y0, 0)], fondo=FONDO, brillo=.24,
                       brilloU=.9, ambiente=AMB, extra=[caja([1500, 1, 1500], [0, -0.52, 0], SUELO)], luz=dict(LUZ, radio=70)))
    plan(fs, "plan_gl", TMP)
    ims = [Image.open(TMP / f"gl{i}.png").convert("RGB") for i in range(len(fs))]
    h = Image.new("RGB", (sum(i.width for i in ims) * amplia, ims[0].height * amplia))
    x = 0
    for i, im in enumerate(ims):
        h.paste(im.resize((im.width * amplia, im.height * amplia), Image.NEAREST), (x, 0))
        x += im.width * amplia
        (TMP / f"gl{i}.png").unlink()
    h.save(TMP / f"l_{p}.png")
    print("foto", TMP / f"l_{p}.png", h.size)


# ───────────── escenas: muchas copias (estiradas por eje) del mismo modelo en un solo .glb ─────────────
def matriz4(x, y, z, giro=0.0, s=(1, 1, 1), rot=None):
    from taller import matriz
    M = np.eye(4)
    R = matriz((0, giro, 0))
    if rot:
        R = R @ matriz(rot)
    M[:3, :3] = R @ np.diag(s)
    M[:3, 3] = x, y, z
    return M


def escena(lista, n="escena"):
    """lista = [(pieza, x, y, z, giro, (sx, sy, sz)[, rot])] en studs del juego. Escribe sal/Fortaleza_tmp/<n>.glb/.json para el visor."""
    d = (f.DONDE[F].with_suffix(".glb")).read_bytes()
    nj = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + nj]), d[20 + nj + 8:]
    ficha = {z["nombre"]: z for z in json.loads(f.DONDE[F].with_suffix(".json").read_text())["piezas"]}
    por = {}
    for nodo in g["nodes"]:
        z = ficha[nodo["name"]]
        por.setdefault(z["padre"] or z["nombre"], []).append((nodo, z))
    V = np.diag([-1.0, 1, -1, 1])
    nodos, piezas = [], []
    for i, q in enumerate(lista):
        p, x, y, z, giro, s = q[:6]
        M = matriz4(x, y, z, giro, s, q[6] if len(q) > 6 else None)
        for nodo, zf in por[p]:
            T = np.eye(4)
            T[:3, 3] = nodo["translation"]
            N = V @ M @ np.diag([2.0, 2, 2, 1]) @ V @ T
            nn = f"n{i}_{nodo['name']}"
            nodos.append(dict(name=nn, mesh=nodo["mesh"], matrix=[float(v) for v in N.T.ravel()]))
            piezas.append(dict(nombre=nn, padre="", articulacion=[0, 0, 0], centro=[0, 0, 0], tam=[1, 1, 1], triangulos=zf["triangulos"], luz=zf["luz"], junta=True, color=zf["color"]))
    g["nodes"], g["scenes"] = nodos, [dict(nodes=list(range(len(nodos))))]
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    TMP.mkdir(exist_ok=True)
    (TMP / f"{n}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(b), 0x004E4942) + b)
    (TMP / f"{n}.json").write_text(json.dumps(dict(piezas=piezas)))
    f.DONDE[n] = TMP / n
    print("escena", n, len(lista), "piezas,", sum(z["triangulos"] for z in piezas), "triángulos")
    return dict(modelo=n, en=[0, 0, 0], giro=0)


def lugares():
    """Dónde va cada cosa, según src/server/EscenarioGuerra.luau. Allí se mira a +Z de cada marco; estas piezas miran a −Z: por eso el +180."""
    P = []
    for x, z, g, ancho, alto in ((-51, -80, 0, 60, 62), (43, -80, 0, 42, 62), (-50, 79.4, 180, 62, 48), (50, 79.4, 180, 62, 58), (-81, 62, 90, 34, 42), (-81, -27, 90, 110, 46), (81, 20, -90, 118, 46), (81, -69, -90, 26, 54)):
        n = max(1, round(ancho / 20))
        q = math.radians(g)
        for i in range(n):
            u = (i - (n - 1) / 2) * ancho / n
            P.append(("MurallaFB" if (i + int(abs(x))) % 4 == 2 else "MurallaF", x + u * math.cos(q), -1, z - u * math.sin(q), g + 180, (ancho / n / 20, (alto + 2) / 48, 1)))
    for x, z, dia, alto in ((-66, -84, 19, 86), (72, -84, 20, 100), (-85, 36, 20, 64), (85, -48, 20, 70)):
        g = math.degrees(math.atan2(-x, -z)) + 180
        s = dia / 20
        y = -1.0
        while alto + 5 - y > 66 * 1.12:
            P.append(("TorreFTramo", x, y, z, g, (s, 1, s)))
            y += 24
        P.append(("TorreF", x, y, z, g, (s, (alto + 5 - y) / 66, s)))
    P.append(("Ciudadela", 0, 0, -77, 180, (1, 1, 1)))
    for x, y, z, g, s in ((-42, 41, -79, 0, 1), (42, 35, -79, 0, 1), (-80, 40, 3, 90, 1.12)):
        q = math.radians(g)
        P.append(("BocaLava", x + 1.0 * math.sin(q), y - 3, z + 1.0 * math.cos(q), g + 180, (s, s, s)))
    for s in (-1, 1):
        P.append(("Pendon", s * 28.5, 46, -76.15, 180, (1, 1, 1)))              # delante del cordón y debajo de las ménsulas del muro
    q = math.atan2(-50, 144)
    P.append(("Eclipse", 50, 107 - 50, -114, math.degrees(math.atan2(-50, 144)) + 180, (1, 1, 1)))
    P += [("PuertaF", 0, 0, 109, 180, (1, 1, 1)), ("PuenteF", 0, -0.3, 71, 0, (1, 1, 1)), ("Catapulta", -64, -0.6, -64, 205 + 180, (1, 1, 1)), ("Catapulta", 64, -0.6, 63, 140, (1, 1, 1)),
          ("TorreAsedio", 75, -0.6, -14, 90, (1, 1, 1)), ("Arcos", -73, -1, -8, 90, (1, 1, 1)), ("ArmasF", -60, 0, 8, 250, (1, 1, 1)), ("ArmasF", 60, 0, 15, 110, (1, 1, 1)),
          ("EstandarteF", -66, 0, 58, 230, (1, 1, 1)), ("EstandarteF", 74, 0, 26, 100, (1, 1, 1)), ("EmblemaF", 0, 0.02, 0, 180, (1, 1, 1))]
    for x, z, g in ((-62, -18, 115), (63, 6, 98), (52, -44, 48), (-34, -55, 24), (46, 44, 45)):
        P.append(("ParapetoF", x, 0, z, g, (1, 1, 1)))
    r = np.random.default_rng(4)
    for i in range(-2, 3):                                                  # el piso: PlacaF girada de a 90°, en rejilla
        for k in range(-2, 3):
            if abs(i) + abs(k) < 4:
                P.append(("PlacaF", i * 32 * 0.8, -0.06, k * 32 * 0.8, int(r.integers(4)) * 90, (0.8, 1, 0.8)))
    return P


def lago(n="lava"):
    """La lava del patio y las tres cortinas (las pone el juego; aquí sólo es para la foto)."""
    t = 1 / 64
    x0, z0, x1, z1, y = -84, -84, 84, 80, -0.14
    c = [[[[x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1]], [[x0 * t, z0 * t], [x1 * t, z0 * t], [x1 * t, z1 * t], [x0 * t, z1 * t]]]]
    for x, h, z in ((-42, 38, -75.0), (42, 32, -75.0)):
        c.append([[[x - 4.5, h, z], [x + 4.5, h, z], [x + 4.5, -1, z], [x - 4.5, -1, z]], [[.55, 0], [.55 + 26 * t, 0], [.55 + 26 * t, 38 * t], [.55, 38 * t]]])
    x, h, z = -76, 37, 3
    c.append([[[x, h, z - 5.4], [x, h, z + 5.4], [x, -1, z + 5.4], [x, -1, z - 5.4]], [[.55, 0], [.55 + 26 * t, 0], [.55 + 26 * t, 38 * t], [.55, 38 * t]]])
    f.hacer_lava(c, n)
    return [dict(modelo=n, en=[0, 0, 0], giro=0)], [dict(g="plano", t=[168, 164], en=[0, -0.2, -2], rot=[-90, 0, 0], c="#FFB03A", neon=1.0)]


def _patio(nombre, tomas, salida, col=1, alto=1000, ancho=1600, sin=()):
    cosas, ex = lago()
    E_ = escena([q for q in lugares() if q[0] not in sin])
    fs = []
    for i, (x, z, g, baja) in enumerate(tomas):
        fs.append(dict(n=f"{nombre}{i}", ancho=ancho, alto=alto, cosas=[E_, *cosas, jugador(x, z, 180 + g, 0.3)], extra=ex, fondo=CIELO, brillo=.32, brilloU=.86, ambiente=.08, niebla=["#4A1A34", 90, 420],
                       luz=dict(ARENA, radio=150), focos=FOCOS, **como_jugador(x, z, g, 0.3, atras=22, baja=baja)))
    plan(fs, f"plan_{nombre}", TMP)
    q = [t["n"] for t in fs]
    if salida:
        f.junta(q, salida, col)
    return q


def fondo():
    _patio("g_fondo", ((0, 62, 180, 20), (0, 62, 180, -6)), "Fortaleza_fondo" + ("_p" if "tmp" in sys.argv else ""), 1)


def lados():
    _patio("g_lados", ((4, 20, 90, 4), (-4, 20, -90, 4)), "Fortaleza_lados" + ("_p" if "tmp" in sys.argv else ""), 1)


def entrada():
    """Por fuera, a 40 studs de la puerta, con luz de día como en el juego (foto 6 de guerra_hoy)."""
    P = [q for q in lugares() if q[0] != "PlacaF"]
    # muro exterior a los lados de la puerta (en el juego hay un muro de piedra clara)
    E_ = escena(P)
    cosas, ex = lago()
    ex += [caja([700, 1, 300], [0, -0.52, 231], "#4E5A2A"), caja([20, 0.2, 120], [0, 0.04, 165], "#7A6C5C"), caja([24, 1, 26], [0, -0.52, 94], "#6A5E68")]
    for s in (-1, 1):
        ex.append(caja([90, 38, 6], [s * 74, 19, 108], "#8A7C70"))
    fs = []
    for i, (x, z, g, baja) in enumerate(((0, 158, 180, 14), (0, 158, 180, -6))):
        fs.append(dict(n=f"g_ent{i}", ancho=1400, alto=1000, cosas=[E_, *cosas, jugador(x, z, 0, 0)], extra=ex, fondo="#8FA6B8", brillo=.25, brilloU=.9, ambiente=.4, niebla=["#8FA6B8", 160, 700],
                       luz=dict(sol="#fff0d6", fuerza=2.6, base=.95, cielo="#cfdcf0", piso="#6a6250", contra="#8fb0ff", contraF=.5, desde=[-40, 60, 50], contraDesde=[30, 20, 40], radio=90), **como_jugador(x, z, g, 0, atras=22, baja=baja)))
    plan(fs, "plan_ent", TMP)
    f.junta([q["n"] for q in fs], "Fortaleza_entrada" + ("_p" if "tmp" in sys.argv else ""), 2)


def hoja(n=None):
    """Todas en fila con el Jugador, en tres renglones a la misma escala cada uno."""
    filas = [(["Ciudadela", "Eclipse", "TorreF", "PuertaF"], 6, {"PuertaF": -14, "TorreF": 0}, 108), (["MurallaF", "MurallaFB", "TorreFTramo", "Arcos", "TorreAsedio", "EstandarteF", "Pendon", "BocaLava"], 7, dict(TorreAsedio=-34, Arcos=-20), 60),
             (["EmblemaF", "PlacaF", "PuenteF", "Catapulta", "ArmasF", "ParapetoF", "BraseroF"], 32, dict(Catapulta=-40, ArmasF=-16, ParapetoF=-16), 48)]
    fs = []
    for k, (ps, sube, giros, alto) in enumerate(filas):
        x, cosas = 0.0, []
        for p in ps:
            lo, hi = caja_de(p)
            g = giros.get(p, 0)
            q = math.radians(g)
            es = [(X * math.cos(q) + Z * math.sin(q), -X * math.sin(q) + Z * math.cos(q)) for X in (lo[0], hi[0]) for Z in (lo[2], hi[2])]
            x0, x1, z0 = min(e[0] for e in es), max(e[0] for e in es), min(e[1] for e in es)
            y = CUELGA.get(p, 0) + (18 if p == "BocaLava" else 14 if p == "Pendon" else 0)
            x -= x1
            cosas.append(pon(p, x, y, 0, g))
            jx = x + x0 - 3.2
            cosas.append(jugador(jx, max(z0 + 2, -14), 180))
            x = jx - 4.0
        W = -x + 3
        cx, t = x / 2 + 1.5, math.radians(sube)
        cy = alto / 2 - (5 if k < 2 else 22)
        fs.append(dict(n=f"g_hoja{k}", ancho=2800, alto=int(2800 * alto / W), orto=alto, camara=[cx, cy + 300 * math.tan(t), -300], mira=[cx, cy, 0], cosas=cosas, fondo="#4a3a54", brillo=.22, brilloU=.9,
                       extra=[caja([1500, 1, 160], [0, -0.52, -40], SUELO)], luz=dict(NEUTRA, radio=W * .56, desde=[-46, 66, -70])))
    plan(fs, "plan_hoja", TMP)
    f.junta([q["n"] for q in fs], n or "Fortaleza_hoja" + ("_p" if "tmp" in sys.argv else ""), 1)


def prueba_luz():
    """Cajas del color de los bloques de hoy en sus lugares, para igualar la luz con guerra_hoy.jpg."""
    ex = [caja([200, 62, 2], [0, 30, -80], "#74626C"), caja([2, 46, 160], [-82, 22, 0], "#74626C"), caja([119, 0.6, 119], [0, -0.3, 0], "#6A5F6E"), caja([18, 6, 6], [-8.4, 47, -65], "#B6824C"), caja([9, 24, 0.4], [28.5, 35, -78], "#6430AA")]
    fs = [dict(n="luz", ancho=1200, alto=760, cosas=[jugador(0, 62, 0)], extra=ex, fondo=CIELO, brillo=0, ambiente=.08, niebla=["#4A1A34", 90, 420], luz=dict(ARENA, radio=150), focos=FOCOS, **como_jugador(0, 62, 180, 0, atras=22, baja=12))]
    plan(fs, "plan_luz", TMP)
    A = np.asarray(Image.open(TMP / "luz.png").convert("RGB")).astype(int)
    print("muro fondo", A[150:260, 300:480].reshape(-1, 3).mean(0).round(), "→ (46,19,34)·~1.35 por el dibujo del material")
    print("muro izq", A[200:300, 20:120].reshape(-1, 3).mean(0).round(), "piso cerca", A[620:700, 200:400].reshape(-1, 3).mean(0).round(), "piso lejos", A[400:430, 500:700].reshape(-1, 3).mean(0).round())


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("pieza", "cerca", "lejos", "silueta"):
        for p in (PIEZAS if sys.argv[2] == "todas" else sys.argv[2].split(",")):
            if que == "silueta":
                f.silueta(p, n=f"s_{p}")
            else:
                dict(pieza=una, cerca=cerca, lejos=lejos)[que](p)
    if que == "luz":
        prueba_luz()
    for n, g in dict(hoja=hoja, fondo=fondo, entrada=entrada, lados=lados).items():
        if que in (n, "todo"):
            g()
