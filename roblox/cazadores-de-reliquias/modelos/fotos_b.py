"""Hojas y escenas de los kits de formas_b: python fotos_b.py <Kit> [hoja] [escena]. Sus cuadros temporales llevan el prefijo fb_."""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw
import fotos
from fotos import SAL

KIT = next((a for a in sys.argv[1:] if a[0].isupper()), "PoderFuego")
F = {z["nombre"]: z for z in json.loads((SAL / f"{KIT}.json").read_text())["piezas"]}
TODAS = [n for n in F if not n.endswith("_luz")]
PRE = "fb_" + KIT


def tomar(fs, n):
    fotos.tomar(fs, n, 2)
    (SAL / f"{n}.json").unlink()


def sola(n, en=(0, 0, 0), giro=0, escala=1, rot=None):
    otras = [x for x in F if x not in (n, n + "_luz")]
    d = dict(modelo=KIT, en=list(en), giro=giro, escala=escala, pose={x: dict(oculta=True) for x in otras})
    if rot:
        d["rot"] = rot
    return d


def caja(z):
    """Centro y tamaño de la pieza con su luz."""
    c, t = z["centro"], z["tam"]
    return c, t


def hoja(cual=None, lado=400, col=5, negro=False):
    cual = cual or TODAS
    fs = []
    for i, n in enumerate(cual):
        zs = [F[n]] + ([F[n + "_luz"]] if n + "_luz" in F else [])
        lo = [min(z["centro"][e] - z["tam"][e] / 2 for z in zs) for e in range(3)]
        hi = [max(z["centro"][e] + z["tam"][e] / 2 for z in zs) for e in range(3)]
        c, t = [(a + b) / 2 for a, b in zip(lo, hi)], max(b - a for a, b in zip(lo, hi))
        if negro:
            fs.append(dict(n=f"{PRE}_{i}", ancho=lado, alto=lado, fov=28, camara=[c[0] - t * 1.0, c[1] + t * 0.95, c[2] - t * 2.0], mira=c, cosas=[sola(n)], fondo="#ffffff", brillo=0, ambiente=0,
                           luz=dict(base=0, fuerza=0, contraF=0)))
        else:
            fs.append(dict(n=f"{PRE}_{i}", ancho=lado, alto=lado, fov=28, camara=[c[0] - t * 1.0, c[1] + t * 0.95, c[2] - t * 2.0], mira=c, cosas=[sola(n)], fondo="#24304a", brillo=.35, brilloU=.86))
    tomar(fs, PRE + "_plan")
    fil = -(-len(cual) // col)
    H = Image.new("RGB", (col * lado, fil * lado), (20, 26, 40))
    d = ImageDraw.Draw(H)
    for i, n in enumerate(cual):
        H.paste(Image.open(SAL / f"{PRE}_{i}.png").convert("RGB"), (i % col * lado, i // col * lado))
        (SAL / f"{PRE}_{i}.png").unlink()
        z = F[n]
        tri = z["triangulos"] + (F[n + "_luz"]["triangulos"] if n + "_luz" in F else 0)
        d.text((i % col * lado + 8, i // col * lado + 6), f"{n}  {z['tam'][0]:.0f}x{z['tam'][1]:.0f}x{z['tam'][2]:.0f}  {tri}t", fill=(255, 255, 255) if not negro else (200, 0, 0))
    H.save(SAL / (f"{KIT}_hoja.png" if not negro else f"{PRE}_negro.png"))


def escena(lugares=None, nombre=None, cam=None):
    """Todas las piezas en fila (o donde diga `lugares`: nombre → (x, y, z)), con muñecos de 5 studs, sobre pasto."""
    cosas, x = [], 0.0
    if lugares is None:
        lugares = {}
        for n in sorted(TODAS, key=lambda n: -F[n]["tam"][0]):
            c, t = F[n]["centro"], F[n]["tam"]
            piso = abs(c[1] - t[1] / 2) < 0.12 * t[1] + 0.6
            lugares[n] = (x + t[0] / 2 - c[0], 0 if piso else t[1] / 2 + 2.5 - c[1], 0)
            x += t[0] + 2.5
        for n in lugares:
            lugares[n] = (lugares[n][0] - x / 2, lugares[n][1], lugares[n][2])
    else:
        x = max(abs(p[0]) for ps in lugares.values() for p in (ps if isinstance(ps, list) else [ps])) * 2 + 20
    for n, ps in lugares.items():
        for p in (ps if isinstance(ps, list) else [ps]):
            cosas.append(sola(n, en=p[:3], giro=p[3] if len(p) > 3 else 0))
    piso = [dict(g="caja", t=[400, 1, 400], en=[0, -.5, 0], c="#3c5a34")]
    mono = [dict(g="caja", t=[2, 5, 1], en=[q, 2.5, -9], c="#d8b48a") for q in (-x * .3, x * .12)]
    d = x * 0.56 + 14
    f = dict(n=nombre or f"{KIT}_escena", ancho=1600, alto=820, fov=36, camara=cam or [-x * .06, d * .42, -d], mira=[0, 4, 0], cosas=cosas, extra=piso + mono, fondo="#7fa8d8", brillo=.5, brilloU=.8,
             luz=dict(desde=[-30, 50, -40], radio=x * .6 + 20))
    tomar([f], PRE + "_esc")


ESCENAS = {
    "PoderFuego": dict(lugares={"LenguaA": (-40, 0, -4), "LenguaB": (-30, 0, -2), "LenguaC": (-16, 0, 0), "FlorFuegoA": (8, 0, 6), "FlorFuegoB": (8, 0, 6), "AnilloFuego": (42, 0, 8),
                                "BolaFuego": [(-26, 12, -6, -80), (26, 6, -14, 70)], "Meteoro": (-4, 20, 4, -60), "MeteoroPedazo": [(-12, 17, 0), (3, 26, 6)]}),
}
ESCENAS["PoderRayo"] = dict(lugares={"RayoA": (-34, 0, 0), "RayoAFuera": (-48, 0, 6), "RayoB": (22, 0, 4), "RayoBFuera": (48, 0, 8), "CoronaRayo": (-6, 0, -6), "NubeTrueno": (-6, 27, 6),
                                     "Centella": [(-20, 6, -16, -80), (10, 9, -14, 60)]}, cam=[-10, 9, -78])
ESCENAS["PoderRoca"] = dict(lugares={"OlaRoca1": (40, 0, -6, -90), "OlaRoca2": (32, 0, -6, -90), "OlaRoca3": (22, 0, -6, -90), "OlaRoca4": (10, 0, -6, -90), "FlorRoca": (-14, 0, 6), "ColumnaRoca": (-40, 0, 0)})
ESCENAS["PoderSombra"] = dict(lugares={"FlorSombraA": (10, 0, 6), "FlorSombraB": (10, 0, 6), "TentaculoA": (-14, 0, -4), "TentaculoB": (-24, 0, 0), "OrbeNegro": [(-8, 10, -8), (30, 6, -10)],
                                       "SolNegro": (-44, 14, 8)})
ESCENAS["PoderCosmos"] = dict(lugares={"EstrellaC": [(-30, 5, -8), (-22, 12, 0), (6, 16, 4)], "PlanetaA": (-12, 7, 0), "AnilloSaturno": (-12, 7, 0), "PlanetaB": (4, 6, -6), "AgujeroNegro": (26, 10, 4)})
ESCENAS["PoderLuz"] = dict(lugares={"SolAlba": [(-8, 0.6, 4), (-36, 14, 10, 0, 1)], "SolAlbaB": [(-8, 1.0, 4)], "FlechaRa": [(14, 6, -8, -75), (24, 3, -14, 30)], "PuntaLanza": [(16, 11, -4, -80)],
                                    "Taladro": [(34, 8, 0, -70)]})

if __name__ == "__main__":
    a = [x for x in sys.argv[1:] if x[0].islower()]
    if not a or "hoja" in a:
        hoja()
    if "negro" in a:
        hoja(negro=True, lado=200, col=6)
    if not a or "escena" in a:
        escena(**ESCENAS.get(KIT, {}))
