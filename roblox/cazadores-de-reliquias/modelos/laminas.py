"""La lámina de iconos sale a 32 puntos por casilla. Roblox la quiere a 64 y con color debajo de lo transparente (si no, las orillas
se ven negras), y la barra de abajo no recorta láminas: las armas, los poderes y los objetos van también cada uno en su imagen."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

AQUI = Path(__file__).resolve().parent
FAMILIAS = "Espada Lanza Martillo Dagas Cadenas Alba Arco Guadana Punos Tridente Dragon Fuego Hielo Marea Jungla Rayo Runas Maldicion Sombra Tiempo Cosmos Serpiente".split()
COLUMNAS = 16  # la misma que en iconos.py y en src/shared/Iconos.luau
OBJETOS = "PocionVida PocionEnergia Amuleto PiedraRegreso".split()


def iconos(de: Path, a: Path) -> None:
    lamina = np.array(Image.open(de / "Iconos.png").convert("RGBA")).repeat(2, 0).repeat(2, 1)
    rgb, opaco = lamina[..., :3].astype(int), lamina[..., 3] > 0
    for _ in range(6):  # el color de la orilla se corre hacia lo transparente
        suma, cuantos = np.zeros_like(rgb), np.zeros(opaco.shape, int)
        for corre in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = np.roll(opaco, corre, (0, 1))
            suma += np.roll(rgb, corre, (0, 1)) * q[..., None]
            cuantos += q
        nuevo = ~opaco & (cuantos > 0)
        rgb[nuevo] = suma[nuevo] // cuantos[nuevo][:, None]
        opaco |= nuevo
    lamina[..., :3] = rgb
    a.mkdir(parents=True, exist_ok=True)
    Image.fromarray(lamina.astype("uint8")).save(a / "Iconos.png", optimize=True)
    lista = json.loads((AQUI / "datos/iconos_lista.json").read_text("utf-8"))
    orden = [x["nombre"] for x in sorted(lista, key=lambda x: x["celda"])]
    for nombre in FAMILIAS + OBJETOS:
        y, x = (64 * v for v in divmod(orden.index(nombre), COLUMNAS))
        Image.fromarray(lamina[y:y + 64, x:x + 64].astype("uint8")).resize((256, 256), Image.NEAREST).save(a / f"Icono_{nombre}.png", optimize=True)
