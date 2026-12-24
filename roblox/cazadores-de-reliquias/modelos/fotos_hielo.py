"""Hoja del poder de Hielo: cada pieza sola y una escena con la flor, la ola y las dagas."""
import json, math, sys
from pathlib import Path
from fotos import tomar, SAL
from PIL import Image

KIT = next((a for a in sys.argv[1:] if a[0].isupper()), "Hielo")
F = {z["nombre"]: z for z in json.loads((SAL / f"{KIT}.json").read_text())["piezas"]}
TODAS = [n for n in F if not n.endswith("_luz")]


def sola(n, en=(0, 0, 0), giro=0, escala=1, rot=None):
    """Sólo esa pieza (y su luz) del kit."""
    otras = [x for x in F if x not in (n, n + "_luz")]
    return dict(modelo=KIT, en=list(en), giro=giro, escala=escala, pose={x: dict(oculta=True) for x in otras})


def hoja(cual=TODAS, lado=420, col=5):
    fs = []
    for i, n in enumerate(cual):
        z = F[n]
        c, t = z["centro"], max(z["tam"])
        fs.append(dict(n=f"h_{i}", ancho=lado, alto=lado, fov=28, camara=[c[0] - t * 1.0, c[1] + t * 0.95, c[2] - t * 2.0], mira=c, cosas=[sola(n)], fondo="#24304a", brillo=.35, brilloU=.86))
    tomar(fs, "h_plan")
    fil = -(-len(cual) // col)
    H = Image.new("RGB", (col * lado, fil * lado), (20, 26, 40))
    for i in range(len(cual)):
        H.paste(Image.open(SAL / f"h_{i}.png").convert("RGB"), (i % col * lado, i // col * lado))
        (SAL / f"h_{i}.png").unlink()
    H.save(SAL / f"{KIT}_hoja.png")
    print("hoja", cual)


def escena():
    piso = [dict(g="caja", t=[160, 1, 160], en=[0, -.5, 0], c="#3c5a34")]
    ola = [sola(f"Ola{i + 1}", en=(-30 + i * 6.5 + (i * i) * .55, 0, -6), giro=-90) for i in range(4)]
    flor = [sola(n, en=(14, 0, 4)) for n in ("FlorFuera", "FlorMedio", "FlorDentro", "FlorCorazon", "Losas")]
    mono = [dict(g="caja", t=[2, 5, 1], en=[-34, 2.5, -6], c="#d8b48a"), dict(g="caja", t=[2, 5, 1], en=[2, 2.5, -14], c="#d8b48a")]
    fs = [dict(n="Hielo_escena", ancho=1500, alto=820, fov=36, camara=[-6, 24, -64], mira=[-4, 6, 0], cosas=ola + flor + [sola("Nube", en=(14, 26, 4)), sola("Daga", en=(-22, 9, -14), giro=-70), sola("Carambano", en=(20, 14, 0)), sola("Carambano", en=(8, 17, 6))],
               extra=piso + mono, fondo="#7fa8d8", brillo=.5, brilloU=.8, luz=dict(desde=[-30, 50, -40], radio=60))]
    tomar(fs, "h_escena", 1)


if __name__ == "__main__":
    a = [x for x in sys.argv[1:] if x[0].islower()]
    if not a or "hoja" in a:
        hoja()
    if not a or "escena" in a:
        escena()
