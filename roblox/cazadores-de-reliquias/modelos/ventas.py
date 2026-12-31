"""Los dibujos de lo que se vende con Robux (512 x 512), como salen en la ventana de compra: Roblox los recorta en circulo.

    python ventas.py <carpeta de los dibujos> <Iconos.png de 32 por casilla> <salida>

Cada cosa lleva el icono que ya tiene en el juego (iconos.py), ampliado x11, sobre un resplandor del color de su jefe. Los dos pases son
los de pases.py con el marco redondo. Los nombres son las claves de src/shared/Ventas.luau: los busca herramientas/tienda.py.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import pases

AQUI = Path(__file__).resolve().parent
TINTA = np.array((12, 10, 26), float)
N, VECES = 47, 11  # 47 x 11 = 517: se le quitan las orillas para que mida 512
Y, X = np.mgrid[0:N, 0:N].astype(float)
TRAMA = np.tile(pases.BAYER, (N // 4 + 1, N // 4 + 1))[:N, :N]
JEFES = {  # el color de cada uno (Config.Cortinas)
    "Piedra": (43, 240, 224), "Alba": (255, 176, 140), "Faraon": (255, 182, 41), "Automata": (120, 190, 255), "Guerra": (255, 74, 58),
    "Fenix": (255, 106, 20), "Leviatan": (63, 168, 255), "Dragon": (107, 255, 184), "Dios": (150, 120, 255),
}
PUESTOS = {"cabeza": "Cabeza", "hombros": "Hombros", "espalda": "Espalda"}
ORO = (255, 190, 70)


def fondo(color, sem, chispas=9):
    """Un resplandor tramado que se apaga hacia la orilla, con motas cuadradas del mismo color y un aro."""
    c = np.array(color, float)
    escala = [TINTA, TINTA * .7 + c * .16, TINTA * .55 + c * .3, TINTA * .4 + c * .46, TINTA * .25 + c * .64]
    d = np.hypot(X - (N - 1) / 2, Y - (N - 1) / 2)
    n = len(escala) - 1
    k = np.clip(np.floor(np.clip(1.12 - d / 23, 0, 1) * n + TRAMA), 0, n).astype(int)
    L = np.array(escala)[k]
    rng = np.random.default_rng(sem)
    puestas = 0
    while puestas < chispas:
        x, y = rng.integers(4, N - 4, 2)
        if 16.5 < d[y, x] < 19.5:
            L[y, x] = c * .55 + 255 * .45 if puestas % 3 == 0 else c * .8
            puestas += 1
    L[d > 21.4] = c * .72
    L[d > 22.6] = TINTA
    return L


def encima(L, dibujo):
    """El icono al centro, con su orilla oscura y una sombra abajo para que se despegue del fondo."""
    a = np.asarray(dibujo, float)
    lleno = np.zeros((N, N), bool)
    ys, xs = np.nonzero(a[..., 3] > 90)
    dy, dx = round((N - 1) / 2 - (ys.min() + ys.max()) / 2), round((N - 1) / 2 - (xs.min() + xs.max()) / 2)
    lleno[ys + dy, xs + dx] = True
    sombra = np.zeros_like(lleno)
    sombra[2:] = lleno[:-2]
    dentro = np.hypot(X - (N - 1) / 2, Y - (N - 1) / 2) <= 21.4
    orilla = (pases.silueta(lleno) | sombra) & ~lleno & dentro
    L[orilla] = TINTA
    L[ys + dy, xs + dx] = a[ys, xs, :3]
    return L


def redondo(L, encima=None):
    """Un exclusivo, de 64 x 64: el aro va por donde Roblox recorta. Lo de `encima` (una mascara) se queda por delante del aro."""
    antes = L.copy()
    d = np.hypot(pases.X - 31.5, pases.Y - 31.5)
    L[d > 29.6] = (248, 203, 74)
    L[d > 31] = pases.TINTA
    if encima is not None:
        L[encima] = antes[encima]
    return L


def guardar(L, veces, archivo):
    im = Image.fromarray(np.clip(L, 0, 255).astype(np.uint8)).resize((L.shape[1] * veces, L.shape[0] * veces), Image.NEAREST)
    q = (im.width - 512) // 2
    im.crop((q, q, q + 512, q + 512)).save(archivo, optimize=True)
    print(archivo.name)


if __name__ == "__main__":
    dibujos, lamina, salida = sys.argv[1], Image.open(sys.argv[2]).convert("RGBA"), Path(sys.argv[3])
    salida.mkdir(parents=True, exist_ok=True)
    celdas = {x["nombre"]: x["celda"] for x in json.loads((AQUI / "datos/iconos_lista.json").read_text("utf-8"))}

    def icono(nombre):
        x, y = celdas[nombre] % 16 * 32, celdas[nombre] // 16 * 32  # 16 por renglón, como en iconos.py
        return lamina.crop((x, y, x + 32, y + 32))

    for i in (1, 2, 3):
        guardar(encima(fondo(ORO, 20 + i, 6 + 3 * i), icono(f"Monedas{i}")), VECES, salida / f"Monedas{i}.png")
    guardar(encima(fondo(ORO, 31, 9), icono("Reinicio")), VECES, salida / "Reinicio.png")
    for i, (jefe, color) in enumerate(JEFES.items()):
        for j, (puesto, dice) in enumerate(PUESTOS.items()):
            guardar(encima(fondo(color, 40 + i * 3 + j), icono(dice + jefe)), VECES, salida / f"Equipo_{puesto}_Jefe{jefe}.png")
    guardar(redondo(pases.katana_del_dragon(dibujos)), 8, salida / "Pase_Dragon.png")
    guardar(redondo(pases.poder_del_cosmos(dibujos)), 8, salida / "Pase_Cosmos.png")
    guardar(redondo(*pases.serpiente_emplumada(dibujos)), 8, salida / "Pase_Serpiente.png")
