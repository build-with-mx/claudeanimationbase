"""Fotos de armas y equipo.
Uso: fotos_armas.py [hoja|despiertas|equipo|mano|todo]
     fotos_armas.py ver Modelo Pieza[,Pieza…] [nombre] [giro]   (acercamiento para revisar; con + junta piezas: Espada+EspadaDespierta)
Las armas se dibujan a la mitad (escala 0.5): el .glb viene al doble."""
import json, math, subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image
from taller import matriz
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
FAM, RAR = "#30E0FF", "#FFD040"
FONDO = "#161A24"


def h(r, g, b):
    return "#%02X%02X%02X" % (r, g, b)


# color real de cada familia (Habilidades.luau) y de las rarezas (Botin.luau)
COLOR = dict(Espada=h(255, 214, 130), Lanza=h(255, 226, 160), Martillo=h(255, 180, 80), Alba=h(255, 234, 165), Arco=h(255, 205, 80), Guadana=h(190, 90, 255), Dragon=h(35, 225, 170),
             Fuego=h(255, 130, 30), Hielo=h(140, 225, 255), Rayo=h(125, 125, 255), Runas=h(255, 190, 70), Maldicion=h(150, 235, 90), Sombra=h(150, 60, 255), Cosmos=h(90, 220, 255),
             PocionVida=h(230, 50, 60), PocionEnergia=h(70, 150, 255), Amuleto=h(255, 190, 80), PiedraRegreso=h(120, 255, 200))
COLOR2 = dict(Espada=h(255, 110, 30), Lanza=h(125, 90, 235), Martillo=h(235, 90, 20), Alba=h(255, 180, 50), Arco=h(60, 200, 215), Guadana=h(255, 70, 150), Dragon=h(40, 130, 255),
              Fuego=h(255, 220, 80), Hielo=h(240, 252, 255), Rayo=h(255, 215, 120), Runas=h(255, 120, 30), Maldicion=h(255, 210, 90), Sombra=h(190, 120, 255), Cosmos=h(255, 90, 220))
RAREZAS = [h(200, 200, 200), h(70, 140, 255), h(170, 80, 255), h(255, 200, 40), h(255, 70, 110), h(60, 255, 200), h(255, 250, 200), h(255, 60, 0)]
ARMAS = ["Espada", "Lanza", "Martillo", "Alba", "Arco", "Guadana", "Dragon"]
CONJUROS = ["Fuego", "Hielo", "Rayo", "Runas", "Maldicion", "Sombra", "Cosmos"]
GEMAS = ["Gema" + n for n in CONJUROS]
OBJETOS = ["PocionVida", "PocionEnergia", "Amuleto", "PiedraRegreso"]


def plan(fotos, n="Armas_plan"):
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(SAL / m) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), "0", "1"])
    (SAL / f"{n}.json").unlink()


FICHAS = {}


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads((SAL / f"{modelo}.json").read_text())["piezas"]}
    return FICHAS[modelo]


def tinte(nombre, rareza=None):
    """Colores de las dos luces para esta arma: familia y rareza (comunes y raras usan el segundo color de la familia, como en el juego)."""
    base = nombre.replace("Despierta", "").replace("Gema", "")
    c1 = COLOR.get(base, FAM)
    c2 = RAREZAS[rareza - 1] if rareza and rareza >= 2 else COLOR2.get(base, COLOR.get(base, RAR))
    return {FAM: c1, RAR: c2}


def pon(modelo, pieza, p, rot=(0, 0, 0), escala=0.5, rareza=None, luces=None):
    """Una pieza con su ORIGEN en p, girada rot (grados x, y, z como en Roblox)."""
    c = np.array(ficha(modelo)[pieza]["centro"], float)
    en = np.array(p, float) + matriz(rot) @ (c * escala)
    return dict(modelo=modelo, solo=pieza, en=[float(v) for v in en], rot=list(rot), escala=escala, luces=luces if luces is not None else tinte(pieza, rareza))


def arma(nombre, p, rot=(0, 0, 0), despierta=False, rareza=None, modelo="Armas"):
    c = [pon(modelo, nombre, p, rot, rareza=rareza)]
    if despierta and nombre + "Despierta" in ficha(modelo):
        c.append(pon(modelo, nombre + "Despierta", p, rot, rareza=rareza))
    return c


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


LUZ = dict(desde=[40, 30, -14], radio=30, fuerza=2.6, base=1.05, cielo="#cfd8f0", piso="#5a5048", contraF=1.0, contraDesde=[20, -10, 30])


def limites(modelo, nombres):
    """Caja de varias piezas juntas, en studs reales, respecto al origen: (zmin, zmax, ymin, ymax, xmin, xmax)."""
    lo, hi = np.full(3, 9e9), np.full(3, -9e9)
    for n in nombres:
        for z in ficha(modelo).values():
            if z["nombre"] == n or (z["luz"] and z["padre"] == n):
                c, t = np.array(z["centro"]) / 2, np.array(z["tam"]) / 2
                lo, hi = np.minimum(lo, c - t / 2), np.maximum(hi, c + t / 2)
    return lo, hi


PARADA = (90, 0, 0)   # hoja hacia arriba, vista de lado desde +X (el filo queda a la derecha)


def fila(nombres, y, despierta=False, rareza=None, sep=0.7, modelo="Armas", rot=PARADA, centro=True):
    """Fila a lo largo de −Z (derecha de la foto), cada arma parada. Regresa cosas y ancho."""
    cosas, z = [], 0.0
    R = matriz(rot)
    for n in nombres:
        ps = [n] + ([n + "Despierta"] if despierta and n + "Despierta" in ficha(modelo) else [])
        lo, hi = limites(modelo, ps)
        esq = np.array([R @ np.array([x, yy, zz]) for x in (lo[0], hi[0]) for yy in (lo[1], hi[1]) for zz in (lo[2], hi[2])])
        a, b = esq.min(0), esq.max(0)
        # la foto mira hacia −X: la derecha de la imagen es −Z
        p = [0, y - (a[1] + b[1]) / 2 if centro else y - a[1], -z - b[2]]
        cosas += arma(n, p, rot, despierta, rareza, modelo)
        z += (b[2] - a[2]) + sep
    return cosas, z - sep


def foto_filas(n, filas, ancho=2600, px_stud=None, margen=0.8, fondo=FONDO, brillo=.3):
    """filas: lista de (cosas, ancho, y_centro, alto)."""
    W = max(f[1] for f in filas) + 2 * margen
    y0 = min(f[2] - f[3] / 2 for f in filas) - margen
    y1 = max(f[2] + f[3] / 2 for f in filas) + margen
    cosas = []
    for cs, w, y, _ in filas:
        for c in cs:
            c = dict(c)
            c["en"] = [c["en"][0], c["en"][1], c["en"][2] + w / 2]
            cosas.append(c)
    alto = int(ancho * (y1 - y0) / W)
    cy = (y0 + y1) / 2
    plan([dict(n=n, ancho=ancho, alto=alto, orto=y1 - y0, camara=[80, cy, 0], mira=[0, cy, 0], cosas=cosas, fondo=fondo, brillo=brillo, brilloU=.9, luz=dict(LUZ, radio=max(W, y1 - y0) * .6))])
    return alto


def ver(modelo, piezas, n=None, giro=0, ancho=1800):
    """Acercamiento de unas piezas (cada elemento puede ser A+B para encimarlas), de lado y en tres cuartos."""
    n = n or "Armas_ver"
    fotos = []
    for k, (rot, cam) in enumerate((((0, 0, 0), [80, 0, 0]), ((0, 0, 0), [60, 28, -42]))):
        cosas, z, hmax = [], 0.0, 0
        for grupo in piezas:
            ps = grupo.split("+")
            lo, hi = limites(modelo, ps)
            for q in ps:
                cosas.append(pon(modelo, q, [0, -(lo[1] + hi[1]) / 2, -z - hi[2]], (0, giro, 0), rareza=4))
            z += hi[2] - lo[2] + 0.8
            hmax = max(hmax, hi[1] - lo[1])
        z -= 0.8
        for c in cosas:
            c["en"][2] += z / 2
        alto = max(hmax + 1, (z + 1) * 0.42)
        fotos.append(dict(n=f"{n}_{k}", ancho=ancho, alto=int(ancho * 0.42), orto=alto if alto / 0.42 > z + 1 else (z + 1) * 0.42, camara=cam, mira=[0, 0, 0], cosas=cosas, fondo=FONDO, brillo=.3, brilloU=.9, luz=dict(LUZ, radio=max(z, hmax))))
    plan(fotos)
    im = [Image.open(SAL / f"{n}_{k}.png").convert("RGB") for k in range(2)]
    H = Image.new("RGB", (ancho, im[0].height * 2))
    for k in range(2):
        H.paste(im[k], (0, k * im[0].height))
        (SAL / f"{n}_{k}.png").unlink()
    H.save(SAL / f"{n}.png")


def filas_armas(despierta, rareza):
    f = []
    y = 0.0
    for nombres in (ARMAS, CONJUROS):
        R = matriz(PARADA)
        alto = 0
        for n in nombres:
            ps = [n] + ([n + "Despierta"] if despierta else [])
            lo, hi = limites("Armas", ps)
            alto = max(alto, hi[2] - lo[2])
        cs, w = fila(nombres, y - alto / 2, despierta, rareza, sep=0.9, centro=False)
        # fila() acomodó por abajo: súbelas para que todas apoyen el pomo en la misma línea
        f.append((cs, w, y, alto))
        y -= alto + 1.0
        f[-1] = (cs, w, f[-1][2] - 0, alto)
    return f


def hoja(n="Armas_hoja", despierta=False, rareza=4, extras=True):
    f = filas_armas(despierta, rareza)
    if extras and "GemaFuego" in ficha("Armas"):
        y = f[-1][2] - f[-1][3] / 2 - 2.2
        cs, w = fila([g for g in GEMAS + OBJETOS if g in ficha("Armas")], y, False, rareza, sep=1.3, rot=(0, -55, 0))
        f.append((cs, w, y, 2.6))
    foto_filas(n, f)


PIEL, ROPA = "#9C8468", "#5A5F6E"


def gira_y(p, g):
    q = math.radians(g)
    return [p[0] * math.cos(q) + p[2] * math.sin(q), p[1], -p[0] * math.sin(q) + p[2] * math.cos(q)]


def maniqui(o, g, jefe, cabeza=True):
    """Muñeco de cajas (torso 2×1.6×1 en el origen o) con el equipo de un jefe. Regresa (cosas, extra)."""
    def en(p):
        q = gira_y(p, g)
        return [o[0] + q[0], o[1] + q[1], o[2] + q[2]]
    ex = [caja([2, 1.6, 1], en([0, 0, 0]), ROPA, rot=[0, g, 0]), caja([1.2, 1.2, 1.2], en([0, 1.4, 0]), PIEL, rot=[0, g, 0]),
          caja([1, 2.3, 1], en([1.5, -0.35, 0]), PIEL, rot=[0, g, 0]), caja([1, 2.3, 1], en([-1.5, -0.35, 0]), PIEL, rot=[0, g, 0]),
          caja([0.95, 2.2, 1], en([0.5, -1.9, 0]), "#4A4E5C", rot=[0, g, 0]), caja([0.95, 2.2, 1], en([-0.5, -1.9, 0]), "#4A4E5C", rot=[0, g, 0])]
    E = "Equipo"
    cs = [pon(E, "Casco" + jefe, en([0, 1.4, 0]), (0, g, 0), luces={})]
    if jefe == "Faraon":
        cs.append(pon(E, "CollarFaraon", en([0, 0, 0]), (0, g, 0), luces={}))
    else:
        cs.append(pon(E, "Hombrera" + jefe, en([1.5, 0.215, 0]), (0, g, 0), luces={}))
        cs.append(pon(E, "Hombrera" + jefe, en([-1.5, 0.215, 0]), (0, g + 180, 0), luces={}))
    for i in range(1, 7):
        cs.append(pon(E, f"Capa{jefe}{i}", en([0, 0.72 - 0.75 * (i - 1), 0.6 + 0.012 * i * i]), (-2.0 * i, g, 0), luces={}))
    return cs, ex


def equipo(n="Equipo_hoja"):
    cosas, extra = [], []
    for k, (jefe, g) in enumerate((("Guardian", 28), ("Faraon", 28), ("Guerra", 28), ("Guardian", 205), ("Faraon", 205), ("Guerra", 205))):
        c, e = maniqui([-(k % 3 - 1) * 6.8, 0 if k < 3 else -8.2, 0], g, jefe)
        cosas += c
        extra += e
    plan([dict(n=n, ancho=2400, alto=1900, orto=17.6, camara=[4, 6 - 4.6, -80], mira=[0, -4.6, 0], cosas=cosas, extra=extra, fondo=FONDO, brillo=.28, brilloU=.9,
               luz=dict(LUZ, desde=[-14, 26, -30], radio=14, contraDesde=[18, 10, 24]))])


def mano(n="Armas_en_mano", armas=(("Espada", 4, False), ("Martillo", 5, False), ("Guadana", 3, False)), giro_arma=40, sep=7.0):
    """El Jugador del taller con cada arma en la mano derecha, visto con la cámara del juego: atrás y arriba, a unos 14 studs."""
    cosas = []
    for k, (a, rareza, desp) in enumerate(armas):
        x = (k - (len(armas) - 1) / 2) * sep
        cosas.append(dict(modelo="Jugador", en=[x, 0, 0], sin=["Espada"]))
        cosas += arma(a, [x + 1.72, 2.1, -0.3], (35, 35, 0), desp, rareza)
    for i in range(-2, 2):
        for j in range(-3, 1):
            cosas.append(dict(modelo=("LosaA", "LosaB", "LosaC")[(i + 2 * j) % 3], en=[i * 16 + 8, 0, j * 16 + 8], giro=90 * ((i + 2 * j) % 4)))
    plan([dict(n=n, ancho=2000, alto=1200, fov=40, camara=[2, 15, 24], mira=[1, 3.5, -2], cosas=cosas, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88,
               luz=dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a"))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que == "ver":
        ver(sys.argv[2], sys.argv[3].split(","), sys.argv[4] if len(sys.argv) > 4 else None, float(sys.argv[5]) if len(sys.argv) > 5 else 0)
    if que in ("hoja", "todo"):
        hoja()
    if que in ("despiertas", "todo"):
        hoja("Armas_despiertas", True, 8, False)
    if que in ("equipo", "todo"):
        equipo()
    if que in ("mano", "todo"):
        mano()
