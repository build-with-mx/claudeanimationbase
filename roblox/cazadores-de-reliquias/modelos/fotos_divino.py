"""Hoja del kit PoderDivino con cada pieza entera (todas sus mallas de luz juntas): python fotos_divino.py [Kit]
`fotos_b.py` cuenta `_luz2` como pieza aparte y la esconde de su dueña; aquí se junta todo y se encuadra con la caja completa.
Escribe sal/<Kit>_hoja.png (de frente-arriba, como la cámara del juego) y sal/<Kit>_lados.png (de lado)."""
import json, sys
from PIL import Image, ImageDraw
import fotos
from fotos import SAL

KIT = next((a for a in sys.argv[1:] if a[0].isupper()), "PoderDivino")
F = {z["nombre"]: z for z in json.loads((SAL / f"{KIT}.json").read_text())["piezas"]}
TODAS = [n for n in F if "_luz" not in n]


def hoja(nombre, mira_de, lado=400, col=4):
    fs = []
    for i, n in enumerate(TODAS):
        zs = [F[x] for x in F if x.split("_luz")[0] == n]
        lo = [min(z["centro"][e] - z["tam"][e] / 2 for z in zs) for e in range(3)]
        hi = [max(z["centro"][e] + z["tam"][e] / 2 for z in zs) for e in range(3)]
        c, t = [(a + b) / 2 for a, b in zip(lo, hi)], max(b - a for a, b in zip(lo, hi)) * 1.25
        otras = {x: dict(oculta=True) for x in F if x.split("_luz")[0] != n}
        fs.append(dict(n=f"fd_{i}", ancho=lado, alto=lado, fov=28, camara=[c[0] + t * mira_de[0], c[1] + t * mira_de[1], c[2] + t * mira_de[2]], mira=c,
                       cosas=[dict(modelo=KIT, en=[0, 0, 0], giro=0, escala=1, pose=otras)], fondo="#24304a", brillo=.2, brilloU=.9))
    fotos.tomar(fs, "fd_plan", 2)
    (SAL / "fd_plan.json").unlink()
    H = Image.new("RGB", (col * lado, -(-len(TODAS) // col) * lado), (20, 26, 40))
    d = ImageDraw.Draw(H)
    for i, n in enumerate(TODAS):
        H.paste(Image.open(SAL / f"fd_{i}.png").convert("RGB"), (i % col * lado, i // col * lado))
        (SAL / f"fd_{i}.png").unlink()
        zs = [F[x] for x in F if x.split("_luz")[0] == n]
        d.text((i % col * lado + 8, i // col * lado + 6), f"{n}  {sum(z['triangulos'] for z in zs)}t  {len(zs)} mallas", fill=(255, 255, 255))
    H.save(SAL / f"{KIT}_{nombre}.png")


if __name__ == "__main__":
    hoja("hoja", (-0.9, 0.8, -2.0))
    hoja("lados", (2.0, 0.5, -1.0))
