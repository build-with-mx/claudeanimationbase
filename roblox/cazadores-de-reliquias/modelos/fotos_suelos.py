"""Fotos de los pisos: fotos_suelos.py <salida.png> [Pieza]  → desde arriba y con la cámara del juego."""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).resolve().parent
sal, pieza = Path(sys.argv[1]).resolve(), (sys.argv[2:] or ["SueloF"])[0]
TMP = AQUI / "sal/Suelos_tmp"
TMP.mkdir(parents=True, exist_ok=True)
E = 2.0
luz = dict(desde=[30, 80, 22], radio=110, sol="#ff9cb4", fuerza=1.1, base=0.8, cielo="#a06a9c", piso="#7a2c3c", contra="#8a5cff", contraF=0.3, contraDesde=[-20, 40, -60])
donde = "sal/Suelos" if (AQUI / "sal/Suelos.glb").exists() else "sal/Suelos_tmp/Suelos"
c0 = next(z["centro"] for z in json.loads((AQUI / (donde + ".json")).read_text())["piezas"] if z["nombre"] == pieza)
cosas = [dict(modelo="S", solo=pieza, en=[v * E for v in c0], giro=0, escala=E)]
lava = [dict(g="caja", t=[400, 1, 400], en=[0, -0.8, 0], c="#FF7A1E", neon=1)]
def ojo(x, z, g, baja=20, atras=22, alto=8):
    a, q = math.radians(g), math.radians(baja)
    f = [-math.sin(a) * math.cos(q), -math.sin(q), -math.cos(a) * math.cos(q)]
    c = [x + math.sin(a) * atras, alto, z + math.cos(a) * atras]
    return dict(camara=c, mira=[c[i] + f[i] * 50 for i in range(3)], fov=70)
fotos = [dict(n="a", ancho=1400, alto=1320, orto=150, camara=[0, 300, 0.01], mira=[0, 0, 0], fondo="#3A1226", brillo=.2, brilloU=.9, ambiente=.5, luz=dict(luz, base=1.2, fuerza=1.6), cosas=cosas, extra=lava)]
for i, (x, z, g) in enumerate(((0, 46, 0), (-40, 20, 60))):
    fotos.append(dict(n=f"b{i}", ancho=1100, alto=660, fondo="#3A1226", brillo=.3, brilloU=.86, ambiente=.12, luz=luz, cosas=cosas, extra=lava, **ojo(x, z, g)))
(TMP / "plan.json").write_text(json.dumps(dict(modelos=dict(S=str(AQUI / donde)), fotos=fotos)))
subprocess.run(["nice", "-n", "10", "node", "visor.mjs", str(TMP / "plan.json"), str(TMP), "0", "1"], cwd=AQUI, check=True, stdout=subprocess.DEVNULL)
A, B, C = [Image.open(TMP / f"{n}.png").convert("RGB") for n in ("a", "b0", "b1")]
h = Image.new("RGB", (1400 + 1100, 1320))
h.paste(A, (0, 0)), h.paste(B, (1400, 0)), h.paste(C, (1400, 660))
h.save(sal)
