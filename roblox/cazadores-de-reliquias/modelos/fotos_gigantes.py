"""Fotos de lo que dejaron los gigantes (zona roja).
Uso: fotos_gigantes.py [pieza Nombre[,…] | lejos Nombre[,…] | giros Nombre[,…] | silueta Nombre[,…] | cerca Nombre[,…] | hoja | entrada | trono | lava | todo | lejania | choques] [tmp] [chica] [roja]
Los Gigantes se dibujan a escala 2 (así crecen en el juego); el Jugador a su tamaño. `tmp` usa sal/Gigantes_tmp/ (pruebas)."""
import json
import math
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

AQUI = Path(__file__).parent
SAL = AQUI / "sal"
TMP = SAL / "Gigantes_tmp"
F = "Gigantes"
E = 2.0
DONDE = {F: SAL / F}
CENIZA = "#625A68"            # (98, 90, 104): el piso del juego
CENIZA_C = "#857B88"
CIELO = "#C4694C"
FICHAS = {}
CHICA = "chica" in sys.argv
LUZ = dict(desde=[-46, 62, -56], radio=120, sol="#ffe2bd", fuerza=2.75, base=1.05, cielo="#eac4bb", piso="#6a4a50", contra="#ff9a6a", contraF=1.1, contraDesde=[30, 22, 40])

ROJA = "roja" in sys.argv     # luz parecida a la de la zona dentro del juego: todo rojo y sombras muy oscuras (para ver si se pierde el dibujo)
if ROJA:
    LUZ.update(sol="#ff9460", fuerza=2.5, base=0.62, cielo="#9a3f38", piso="#3c1418", contra="#c23a22", contraF=0.8)
    CIELO = "#8E2A22"


def plan(fotos, n="Gigantes_plan", sal=None):
    TMP.mkdir(exist_ok=True)
    if CHICA:
        for f in fotos:
            f["ancho"], f["alto"] = f["ancho"] // 2, f["alto"] // 2
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    ruta = TMP / f"{n}.json"
    ruta.write_text(json.dumps(dict(modelos={m: str(DONDE.get(m, SAL / m)) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(ruta), str(sal or SAL), "0", "1"])
    ruta.unlink()


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads(Path(str(DONDE.get(modelo, SAL / modelo)) + ".json").read_text())["piezas"]}
    return FICHAS[modelo]


def caja_de(p, modelo=F, e=E):
    """Caja de la pieza (con sus luces) en studs del juego."""
    lo, hi = [9e9] * 3, [-9e9] * 3
    for z in ficha(modelo).values():
        if z["nombre"] == p or z["padre"] == p:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], e * (z["centro"][i] - z["tam"][i] / 2)), max(hi[i], e * (z["centro"][i] + z["tam"][i] / 2))
    return lo, hi


def pon(pieza, x=0, y=0, z=0, giro=0, modelo=F, escala=None):
    """Una pieza con su origen en (x, y, z) (studs del juego) girada `giro` en Y."""
    escala = (E if modelo == F else 1.0) if escala is None else escala
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    px, py, pz = c[0] * escala, c[1] * escala, c[2] * escala
    return dict(modelo=modelo, solo=pieza, en=[x + px * math.cos(q) + pz * math.sin(q), y + py, z - px * math.sin(q) + pz * math.cos(q)], giro=giro, escala=escala)


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180, y=0):
    return dict(modelo="Jugador", en=[x, y, z], giro=giro)


# ───────────── la geometría tal como quedó escrita (sentido del juego) ─────────────
def triangulos(pieza, ruta=None, luces=True):
    """Triángulos (n, 3, 3) de una pieza leídos del .glb y puestos en el sentido del juego: studs del juego, frente −Z."""
    d = Path(ruta or str(DONDE[F]) + ".glb").read_bytes()
    nj = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + nj]), d[20 + nj + 8:]
    sale = []
    for nodo in g["nodes"]:
        n = nodo["name"]
        if n != pieza and not (luces and n.split("_luz")[0] == pieza):
            continue
        pr = g["meshes"][nodo["mesh"]]["primitives"][0]

        def lee(i, t, k):
            a = g["accessors"][i]
            return np.frombuffer(b, t, a["count"] * k, g["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, k)
        V = lee(pr["attributes"]["POSITION"], np.float32, 3) + np.array(nodo["translation"])
        I = lee(pr["indices"], np.uint32, 1).reshape(-1, 3)
        sale.append((V * [-1, 1, -1] * E)[I])
    return np.concatenate(sale)


def silueta(pieza, giros=(0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330), alto=260, sube=2, n=None):
    """La pieza en negro sobre el cielo, desde muchos lados (para revisar que se reconozca y que ninguna parezca una cruz o un gesto)."""
    T = triangulos(pieza)
    lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0)
    R = 1.06 * max(hi[1] - max(0, lo[1]), np.hypot(max(-lo[0], hi[0]) * 2, 0), max(-lo[2], hi[2]) * 2)
    W = alto
    col = 6 if len(giros) > 6 else len(giros)
    fil = math.ceil(len(giros) / col)
    h = Image.new("RGB", (W * col, W * fil), CIELO)
    for k, gr in enumerate(giros):
        a = math.radians(gr)
        # derecha de quien mira desde el lado `gr` (0 = de frente, desde −Z)
        der = np.array([-math.cos(a), 0, math.sin(a)])
        el = math.radians(sube)
        P = T @ np.stack([der, np.array([0, 1, 0])], 1)
        im = Image.new("RGB", (W * 2, W * 2), CIELO)
        dr = ImageDraw.Draw(im)
        dr.rectangle([0, int(W * 2 * 0.94), W * 2, W * 2], fill=CENIZA)
        Q = np.stack([W + P[..., 0] / R * W * 1.8, W * 2 * 0.94 - P[..., 1] / R * W * 1.8], -1)
        for t in Q:
            dr.polygon([tuple(p) for p in t], fill="#1a1420")
        dr.rectangle([0, int(W * 2 * 0.94), W * 2, W * 2], fill=CENIZA)
        dr.text((8, 6), f"{gr}", fill="white")
        h.paste(im.resize((W, W), Image.LANCZOS), ((k % col) * W, (k // col) * W))
    n = n or f"Gigantes_s_{pieza}"
    h.save(TMP / f"{n}.png")
    print("silueta", TMP / f"{n}.png")


# ───────────── revisar una pieza ─────────────
def una(pieza, giros=(0, 40, 90, 180), lado=640, sube=14, fondo="#5b4a5e", n=None, sal=None, zoom=None, mira=None):
    """Hoja de cuatro vistas con el Jugador al lado."""
    lo, hi = caja_de(pieza)
    tam = [h - l for l, h in zip(lo, hi)]
    orto = zoom or 1.12 * max(tam) + 2
    n = n or f"Gigantes_p_{pieza}"
    cy, cz, cx = (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[0] + hi[0]) / 2
    if mira:
        cx, cy, cz = mira
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        s = sube if not isinstance(sube, (list, tuple)) else sube[i]
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[cx - 300 * math.sin(a), cy + 300 * math.tan(math.radians(s)), cz - 300 * math.cos(a)], mira=[cx, cy, cz],
                       cosas=[pon(pieza), jugador(hi[0] + 3, lo[2] + 2)], fondo=fondo, brillo=.2, brilloU=.92,
                       extra=[caja([900, 1, 900], [0, -0.5 if lo[1] > -2.2 or pieza not in ("PuenteNegro", "CaraVolcan") else lo[1] - 0.5, 0], CENIZA)],
                       luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs, f"plan_{n}", TMP)
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(TMP / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


def lejos(piezas, d=150, giros=(-20, 35, 90, 180), n=None):
    """A 150 studs, con la cámara del juego (campo vertical de 70°), desde cuatro lados: recorte ampliado."""
    n = n or f"Gigantes_l_{piezas}"
    lo, hi = caja_de(piezas)
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=1600, alto=1100, fov=70, camara=[-d * math.sin(a), 9, -d * math.cos(a)], mira=[0, 9 + d * math.tan(math.radians(4)), 0],
                       cosas=[pon(piezas), jugador(4, lo[2] - 8, 180)], fondo=CIELO, brillo=.24, brilloU=.9, niebla=["#B4624C", 90, 520],
                       extra=[caja([1500, 1, 1500], [0, -0.5, 0], CENIZA)], luz=dict(LUZ, radio=60)))
    plan(fs, f"plan_{n}", TMP)
    q = 2 if CHICA else 1
    h = Image.new("RGB", (560 * 4, 560))
    for i in range(4):
        im = Image.open(TMP / f"{n}_{i}.png").convert("RGB")
        w, al = im.size
        im = im.crop((w // 2 - 280 // q, al // 2 - 330 // q, w // 2 + 280 // q, al // 2 + 230 // q)).resize((560, 560), Image.NEAREST)
        h.paste(im, (560 * i, 0))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


def como_jugador(x, z, giro=0, y=0, atras=13, alto=8, baja=20):
    """Cámara del juego detrás de un Jugador en (x, z) que mira hacia `giro` (0 = hacia +Z)."""
    a = math.radians(giro)
    ad = (math.sin(a), math.cos(a))
    c = [x - ad[0] * atras, y + alto, z - ad[1] * atras]
    t = math.tan(math.radians(baja))
    return dict(camara=c, mira=[c[0] + ad[0] * 30, c[1] - 30 * t, c[2] + ad[1] * 30], fov=70)


CERCA = {  # dónde se para el Jugador y hacia dónde mira (grados; 0 = +Z), y cuánto baja la cámara
    "PuertaRoja": ((-14, -17, 0, 0), (12, 16, 180, 0)), "EspadaGigante": ((2, -16, -10, -8), (13, 10, 230, -8)), "LanzaGigante": ((-2, -16, 10, -8), (-13, 10, 130, -8)),
    "YelmoGigante": ((0, -28, 0, 4), (0, -9, 0, 6)), "EscudoGigante": ((0, -22, 0, 4), (0, 16, 180, 6)), "HachaGigante": ((0, -17, 0, 0), (14, 12, 220, 0)), "ManoGigante": ((0, -18, 0, 0), (13, 11, 225, 0)),
    "TronoGigante": ((0, -26, 0, 4), (15, -14, -25, -4)), "PuenteNegro": ((0, -14, 0, 14), (0, 9, 180, 14)), "EspadaPuente": ((0, -30, 0, 16), (0, 14, 0, 16)), "CaraVolcan": ((0, -30, 0, 2), (10, -20, -30, -4))}


def cerca(pieza, n=None):
    """Dos fotos con la cámara del juego, de cerca."""
    n = n or f"Gigantes_c_{pieza}"
    fs = []
    for i, (x, z, giro, baja) in enumerate(CERCA[pieza]):
        y = 1.7 if pieza == "EspadaPuente" and abs(z) < 24 else 0
        fs.append(dict(n=f"{n}_{i}", ancho=1100, alto=800, cosas=[pon(pieza), jugador(x, z, 180 + giro, y)], extra=[caja([900, 1, 900], [0, -2.6 if pieza in ("PuenteNegro", "CaraVolcan") else -0.5, 0], CENIZA)],
                       fondo=CIELO, brillo=.26, brilloU=.88, niebla=["#B4624C", 110, 600], luz=dict(LUZ, radio=60), **como_jugador(x, z, giro, y, baja=baja)))
    plan(fs, f"plan_{n}", TMP)
    q = 2 if CHICA else 1
    h = Image.new("RGB", (2200 // q, 800 // q))
    for i in range(len(fs)):
        h.paste(Image.open(TMP / f"{n}_{i}.png").convert("RGB"), (i * 1100 // q, 0))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


# ───────────── las cuatro fotos de entrega ─────────────
def junta(nombres, salida, col=2, borra=True):
    """Pega varias fotos en una hoja."""
    ims = [Image.open(TMP / f"{n}.png").convert("RGB") for n in nombres]
    fil = math.ceil(len(ims) / col)
    an = [max(im.width for im in ims[i::col]) for i in range(col)]
    al = [max(im.height for im in ims[i * col:(i + 1) * col]) for i in range(fil)]
    h = Image.new("RGB", (sum(an), sum(al)))
    for i, im in enumerate(ims):
        h.paste(im, (sum(an[:i % col]), sum(al[:i // col])))
    h.save(SAL / f"{salida}.png")
    if borra:
        for n in nombres:
            (TMP / f"{n}.png").unlink()
    print("foto", SAL / f"{salida}.png", h.size)


def choques(piezas, n="Gigantes_choques"):
    """Las cajas de choque encima de cada pieza (verde = se pisa, azul = muro, amarillo = lo alto), de frente y de espaldas en tres cuartos."""
    import gigantes as g
    T, fs = g.choques(), []
    for p in piezas:
        lo, hi = caja_de(p)
        orto = 1.05 * max(hi[0] - lo[0], hi[1] - lo[1], (hi[2] - lo[2]) * .9) + 3
        cx, cy, cz = [(a + b) / 2 for a, b in zip(lo, hi)]
        ex = [caja([900, 1, 900], [0, -0.52, 0], CENIZA)] if p not in ("PuenteNegro", "CaraVolcan") else []
        for q, t, c, m, gi in T[p]:
            ex.append(dict(g="caja", t=[float(v) for v in m], en=[float(v) for v in c], rot=[float(v) for v in gi], c=dict(piso="#3BE06A", muro="#3FA0FF", alto="#FFD23F")[t], neon=1.0, a=.42))
        for i, gr in enumerate((28, 205)):
            a, s_ = math.radians(gr), 20
            fs.append(dict(n=f"g_ch_{p}{i}", ancho=520, alto=520, orto=orto, camara=[cx - 300 * math.sin(a), cy + 300 * math.tan(math.radians(s_)), cz - 300 * math.cos(a)], mira=[cx, cy, cz], cosas=[pon(p)], fondo="#5b4a5e",
                           brillo=0, extra=ex, luz=dict(LUZ, radio=orto * .8)))
    plan(fs, "plan_choques", TMP)
    junta([f["n"] for f in fs], n, 6)


def giros_lejos(pieza, d=150, giros=(0, 25, 55, 90, 180, 215, 245, 330), sube=4, amplia=4, lado=(1300, 520)):
    """Una pieza a 150 studs desde muchos lados, recortada y ampliada sin suavizar (para ver qué parece de lejos)."""
    lo, hi = caja_de(pieza)
    k = 540 / math.tan(math.radians(35)) / d
    R = 2 * max(-lo[0], hi[0], -lo[2], hi[2]) + 4
    W, H = int(R * k), int((hi[1] - min(0, lo[1]) + 8) * k)
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        cy = (hi[1] + min(0, lo[1])) / 2
        fs.append(dict(n=f"g_gl{i}", ancho=W, alto=H, fov=2 * math.degrees(math.atan(H / k / 2 / d)), camara=[-d * math.sin(a), cy + d * math.tan(math.radians(sube)), -d * math.cos(a)], mira=[0, cy, 0], cosas=[pon(pieza)],
                       fondo=CIELO, brillo=.24, brilloU=.9, niebla=["#8E3A30" if ROJA else "#B4624C", 90, 520], extra=[caja([1500, 1, 1500], [0, -0.5 + min(0, lo[1]), 0], CENIZA)], luz=dict(LUZ, radio=60)))
    plan(fs, "plan_gl", TMP)
    h = Image.new("RGB", (W * amplia * 4, H * amplia * math.ceil(len(giros) / 4)))
    for i in range(len(giros)):
        h.paste(Image.open(TMP / f"g_gl{i}.png").convert("RGB").resize((W * amplia, H * amplia), Image.NEAREST), (W * amplia * (i % 4), H * amplia * (i // 4)))
        (TMP / f"g_gl{i}.png").unlink()
    h.save(TMP / f"Gigantes_gl_{pieza}.png")
    print("foto", TMP / f"Gigantes_gl_{pieza}.png", h.size)


def lejania(d=150, n="Gigantes_lejos"):
    """Todas a 150 studs, del tamaño que tienen en una pantalla de 1080 líneas (5.14 puntos por stud), con la bruma de la zona; abajo, lo mismo de tres cuartos."""
    filas = []
    for gr in (0, 38):
        x, cosas = 0.0, []
        for p in ("EspadaGigante", "PuertaRoja", "LanzaGigante", "HachaGigante", "YelmoGigante", "ManoGigante", "EscudoGigante", "PuenteNegro", "CaraVolcan", "TronoGigante"):
            lo, hi = caja_de(p)
            q = math.radians(gr)
            es = [X * math.cos(q) + Z * math.sin(q) for X in (lo[0], hi[0]) for Z in (lo[2], hi[2])]
            x -= max(es)
            cosas.append(pon(p, x, dict(PuenteNegro=2.1, CaraVolcan=2.0).get(p, 0), 0, gr))
            x += min(es) - 7
        filas.append((x, cosas))
    k = 540 / math.tan(math.radians(35)) / d                        # puntos por stud: pantalla de 1080 líneas y campo de 70°
    W, H, fs = int(-min(x for x, _ in filas) * k) + 60, 400, []
    for i, (x, cosas) in enumerate(filas):
        cx = x / 2 + 3
        fs.append(dict(n=f"g_lejos{i}", ancho=W, alto=H, fov=2 * math.degrees(math.atan(H / k / 2 / d)), camara=[cx, 25, -d], mira=[cx, 25, 0], cosas=cosas + [jugador(cx + a, -14, 180) for a in (-20, 60)], fondo=CIELO,
                       brillo=.24, brilloU=.9, niebla=["#8E3A30" if ROJA else "#B4624C", 90, 520], extra=[caja([1500, 1, 1500], [0, -0.5, 0], CENIZA)], luz=dict(LUZ, radio=230)))
    plan(fs, "plan_lejos", TMP)
    junta([f["n"] for f in fs], n, 1)


def hoja():
    """Las once piezas en dos filas, sin encimar, con un Jugador junto a cada una."""
    filas = [(["EspadaGigante", "PuertaRoja", "LanzaGigante", "HachaGigante", "ManoGigante", "TronoGigante"], 7, {}, 66),
             (["YelmoGigante", "EscudoGigante", "CaraVolcan", "PuenteNegro", "EspadaPuente"], 24, dict(YelmoGigante=-38, EspadaPuente=62, EscudoGigante=-24), 58)]
    fs = []
    for k, (ps, sube, giros, alto) in enumerate(filas):
        x, cosas = 0.0, []
        for p in ps:
            lo, hi = caja_de(p)
            g = giros.get(p, -16)
            q = math.radians(g)
            es = [(X * math.cos(q) + Z * math.sin(q), -X * math.sin(q) + Z * math.cos(q)) for X in (lo[0], hi[0]) for Z in (lo[2], hi[2])]
            x0, x1, z0 = min(e[0] for e in es), max(e[0] for e in es), min(e[1] for e in es)
            y = 2.1 if p == "PuenteNegro" else 2.0 if p == "CaraVolcan" else 0
            x -= x1                                                  # de izquierda a derecha en la foto = de +X a −X
            cosas.append(pon(p, x, y, 0, g))
            jx = x + x0 - 3.2
            cosas.append(jugador(jx, max(z0 + 2, -14), 180))
            x = jx - 4.5
        W = -x + 3
        cx = x / 2 + 1.5
        t = math.radians(sube)
        cy = alto / 2 - (6 if k == 0 else 20)
        an = 2800
        fs.append(dict(n=f"g_hoja{k}", ancho=an, alto=int(an * alto / W), orto=alto, camara=[cx, cy + 300 * math.tan(t), -300], mira=[cx, cy, 0], cosas=cosas, fondo=CIELO, brillo=.22, brilloU=.9,
                       extra=[caja([1500, 1, 160], [0, -0.5, -52], CENIZA)], luz=dict(LUZ, radio=W * .56, desde=[-46, 66, -70])))
    plan(fs, "plan_hoja", TMP)
    junta(["g_hoja0", "g_hoja1"], "Gigantes_hoja", 1)


def entrada():
    """Lo que se ve al llegar: el Jugador a 30 studs de PuertaRoja con la cámara del juego; al lado, el mismo lugar levantando la vista."""
    # mirando hacia +Z la derecha es −X: la espada 40 a la derecha y 22 más allá, la lanza 42 a la izquierda y 20 más allá
    cosas = [pon("PuertaRoja"), pon("EspadaGigante", -40, 0, 22), pon("LanzaGigante", 42, 0, 20), jugador(0, -30, 180)]
    fs = []
    for i, baja in enumerate((20, -4)):
        fs.append(dict(n=f"g_entrada{i}", ancho=1500, alto=950, cosas=cosas, extra=[caja([1500, 1, 1500], [0, -0.5, 0], CENIZA)], fondo=CIELO, brillo=.26, brilloU=.88,
                       niebla=["#B4624C", 110, 620], luz=dict(LUZ, radio=80), **como_jugador(0, -30, 0, 0, baja=baja)))
    plan(fs, "plan_entrada", TMP)
    junta(["g_entrada0", "g_entrada1"], "Gigantes_entrada", 2)


def trono():
    """El trono de frente y de tres cuartos, con un Jugador en el asiento y otro al pie."""
    cosas = [pon("TronoGigante"), jugador(0, 3.5, 0, 8), jugador(9, -18, 180)]
    fs = [dict(n=f"g_trono{i}", ancho=1200, alto=1150, fov=34, camara=c, mira=m, cosas=cosas, fondo=CIELO, brillo=.26, brilloU=.9, niebla=["#B4624C", 160, 700],
               extra=[caja([900, 1, 900], [0, -0.5, 0], CENIZA)], luz=dict(LUZ, radio=44)) for i, (c, m) in enumerate((([0, 19, -96], [0, 21.5, 0]), ([-58, 30, -74], [0, 20.5, 0])))]
    plan(fs, "plan_trono", TMP)
    junta(["g_trono0", "g_trono1"], "Gigantes_trono", 2)


def hacer_lava(cuadros, n="lava", textura=None):
    """Modelo sólo para la foto: rectángulos con `Lava1.png` repetida (64 studs de lado, sin suavizar). cuadros = [[4 esquinas (x, y, z) del juego], [4 uv]]."""
    tex = Path(textura or AQUI / "imagenes" / "Lava1.png").read_bytes()
    V, U, I = [], [], []
    for P, uv in cuadros:
        k = len(V)
        V += [[-x, y, -z] for x, y, z in P]                          # el visor vuelve a girar media vuelta
        U += uv
        I += [k, k + 1, k + 2, k, k + 2, k + 3, k, k + 2, k + 1, k, k + 3, k + 2]                  # por los dos lados
    V, U, I = np.array(V, np.float32), np.array(U, np.float32), np.array(I, np.uint32)
    N = np.tile(np.array([[0, 1, 0]], np.float32), (len(V), 1))
    trozos, vistas = b"", []
    for q in (V.tobytes(), N.tobytes(), U.tobytes(), I.tobytes(), tex):
        vistas.append(dict(buffer=0, byteOffset=len(trozos), byteLength=len(q)))
        trozos += q + b"\0" * (-len(q) % 4)
    g = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name="Lava", mesh=0)], extensionsUsed=["KHR_materials_unlit"],
             meshes=[dict(primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, TEXCOORD_0=2), indices=3, material=0)])],
             materials=[dict(pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0), alphaMode="BLEND", doubleSided=True, extensions=dict(KHR_materials_unlit={}))],
             textures=[dict(source=0, sampler=0)], samplers=[dict(magFilter=9728, minFilter=9728, wrapS=10497, wrapT=10497)], images=[dict(bufferView=4, mimeType="image/png")],
             accessors=[dict(bufferView=0, componentType=5126, count=len(V), type="VEC3", min=V.min(0).tolist(), max=V.max(0).tolist()), dict(bufferView=1, componentType=5126, count=len(V), type="VEC3"),
                        dict(bufferView=2, componentType=5126, count=len(V), type="VEC2"), dict(bufferView=3, componentType=5125, count=len(I), type="SCALAR")],
             bufferViews=vistas, buffers=[dict(byteLength=len(trozos))])
    j = json.dumps(g).encode()
    j += b" " * (-len(j) % 4)
    (TMP / f"{n}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(trozos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(trozos), 0x004E4942) + trozos)
    (TMP / f"{n}.json").write_text(json.dumps(dict(piezas=[dict(nombre="Lava", padre="", articulacion=[0, 0, 0], centro=[0, 0, 0], tam=[1, 1, 1], triangulos=len(I) // 3, luz=False, junta=True, color=None)])))
    DONDE[n] = TMP / n


def lava():
    """La cara vomitando lava en su poza y la espada-puente cruzando el río (el río corre a lo largo de X, entre z = −42 y z = −14)."""
    y = -0.9
    t = 1 / 64
    piso = lambda x0, z0, x1, z1, a: [[[x0, a, z0], [x1, a, z0], [x1, a, z1], [x0, a, z1]], [[x0 * t, z0 * t], [x1 * t, z0 * t], [x1 * t, z1 * t], [x0 * t, z1 * t]]]
    X = -50                                                          # la espada, a la derecha de la foto
    u = 0.55                                                         # la cortina (en el juego la pone el juego; aquí sólo es para la foto)
    cort = [[[-4.5, 10, -11.62], [4.5, 10, -11.62], [4.5, -1, -11.62], [-4.5, -1, -11.62]], [[u, 0], [u + 26 * t, 0], [u + 26 * t, 13 * t], [u, 13 * t]]]
    hacer_lava([piso(-220, -42, 220, 0, y + 0.03), cort])
    O = "#FFBE3E"
    ex = [dict(g="plano", t=[440, 42], en=[0, y, -21], rot=[-90, 0, 0], c=O, neon=1.0),
          caja([9, 11, 0.6], [0, 4.5, -11.3], O, neon=1.0), caja([9, 0.35, 11], [0, 10.05, -6.0], O, neon=1.0),
          caja([900, 6, 300], [0, -3, -192], CENIZA),
          caja([300, 6, 120], [166, -3, 46], CENIZA), caja([300, 6, 120], [-166, -3, 46], CENIZA), caja([40, 1, 120], [0, -5, 46], CENIZA)]
    # el acantilado, a grandes bloques
    r = np.random.default_rng(7)
    for i, x in enumerate(np.arange(-150, 160, 13)):
        cerca_ = abs(x) < 26
        z0 = (0.05 if abs(x) < 20 else 2.5) if cerca_ else 24 + float(r.uniform(-4, 6))
        h = (33 if cerca_ else 22) + float(r.uniform(-4, 7))
        ex.append(caja([13.6, h, 40], [float(x), h / 2, z0 + 20], ["#5A5064", "#544A5E", "#61566B", "#50465A"][int(r.integers(4))]))
    adorno = []
    if (SAL / "Roja.json").exists():                                 # vecinos del otro modelo de la zona, sólo de ambiente
        try:
            for q, x, z, g, yy in (("BasaltoC", 25, 6, 20, 0), ("BasaltoA", 33, 9, 200, 0), ("BasaltoC", -25.5, 8, 170, 0), ("BasaltoB", -33, 13, 40, 0), ("BasaltoA", -74, 16, 90, 0), ("BasaltoC", 62, 18, 80, 0),
                                   ("CostraB", 24, -26, 30, y), ("CostraA", -22, -33, 80, y), ("CostraB", -78, -24, 200, y), ("CostraA", 9, -36, 10, y), ("ArbolBrasa", 46, -3, 30, 0), ("ArbolBrasa", -88, 4, 120, 0),
                                   ("MataCeniza", 17, -48, 0, 0), ("MataCeniza", -30, -46, 90, 0), ("MataCeniza", -64, -5, 40, 0)):
                adorno.append(pon(q, x, yy, z, g, modelo="Roja"))
        except KeyError as e:
            print("sin adorno:", e)
    fs = [dict(n=f"g_lava{i}", ancho=1500, alto=1000, fov=f, camara=c, mira=m, cosas=[pon("CaraVolcan"), pon("EspadaPuente", X, 0, -28), dict(modelo="lava", en=[0, 0, 0], giro=0), jugador(X, -33, 180, 1.7), jugador(6, -50, 180)] + adorno,
               extra=ex, fondo=CIELO, brillo=.3, brilloU=.86, niebla=["#B4624C", 120, 520], luz=dict(LUZ, radio=90, fuerza=2.3),
               focos=[dict(c="#ff8a2e", f=520, r=60, en=[0, 5, -26]), dict(c="#ff8a2e", f=160, r=40, en=[X + 14, 3, -28]), dict(c="#ff8a2e", f=160, r=40, en=[X - 14, 3, -28])])
          for i, (c, m, f) in enumerate((([-14, 30, -116], [-20, 7, -14], 44), ([-84, 26, -78], [-28, 4, -20], 44)))]
    plan(fs, "plan_lava", TMP)
    junta(["g_lava0", "g_lava1"], "Gigantes_lava", 2)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = TMP / F
    if que in ("pieza", "lejos", "silueta", "cerca", "giros"):
        for p in sys.argv[2].split(","):
            dict(pieza=una, lejos=lejos, silueta=silueta, cerca=cerca, giros=giros_lejos)[que](p)
    if que == "lejania":
        lejania(n="Gigantes_lejos_roja" if ROJA else "Gigantes_lejos")
    if que == "choques":
        choques(list(CERCA))
    for n, f in dict(hoja=hoja, entrada=entrada, trono=trono, lava=lava).items():
        if que in (n, "todo"):
            f()
