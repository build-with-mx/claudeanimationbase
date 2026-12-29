"""¿Se choca donde se ve la piedra? Compara los bloques que pone el servidor con la pieza esculpida que los viste en pantalla.

    python choques.py                 # avisa de las piezas a las que sus bloques les quedarían mejor volteados
    python choques.py Arco Mano       # enseña también esas

Los modelos se guardan girados media vuelta (Roblox los endereza al cargarlos): quien mida un `.glb` a mano pone los bloques al revés.
El número es lo que se separan, en studs, la piedra que se ve y el bloque; de lado a lado: como está, y girado 180°, 90° y 270°.
"""
import json
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
JUEGO, RAIZ = AQUI.parent, AQUI.parents[2]
KITS = ["Plantas", "Riscos", "Ruinas", "Campamento", "Fundicion", "Nido", "Abismo", "Cima", "Atrio", "Puertas"]
ESCENA = """
M.iniciar(FUENTES)
M.avanzar(1)
local grupos = {}
for _, p in M.workspace.Mapa:GetDescendants() do
	if p:IsA("BasePart") and p:GetAttribute("Cubre") then
		local g = grupos[p:GetAttribute("Cubre")] or { bloques = {} }
		grupos[p:GetAttribute("Cubre")] = g
		if p:GetAttribute("Traje") then g.que, g.en, g.mas = p:GetAttribute("Traje"), p:GetAttribute("TrajeEn"), p:GetAttribute("TrajeMas") end
		if p.CanCollide then table.insert(g.bloques, p) end
	end
end
local vistos = {}
for _, g in grupos do
	if g.que and #g.bloques > 0 and (vistos[g.que] or 0) < 2 then -- de cada pieza, dos bastan
		vistos[g.que] = (vistos[g.que] or 0) + 1
		local lista = {}
		for _, p in g.bloques do
			local c = g.en:Inverse() * p.CFrame
			local r, u, l, t = c.RightVector, c.UpVector, c.LookVector, p.Size
			table.insert(lista, `{c.X},{c.Y},{c.Z},{r.X},{r.Y},{r.Z},{u.X},{u.Y},{u.Z},{l.X},{l.Y},{l.Z},{t.X},{t.Y},{t.Z}`)
		end
		print("CHOQUE", g.que, `{g.mas.X},{g.mas.Y},{g.mas.Z}`, table.concat(lista, ";"))
	end
end
fin()
"""
azar = np.random.default_rng(3)


def mallas(ruta: Path) -> dict:
    """Los triángulos de cada pieza de un .glb, con sus luces."""
    crudo = ruta.read_bytes()
    largo = struct.unpack("<I", crudo[12:16])[0]
    g, datos = json.loads(crudo[20:20 + largo]), crudo[28 + largo:]

    def leer(i: int) -> np.ndarray:
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        tipo = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        ancho = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(datos, tipo, a["count"] * ancho, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, ancho)

    salen: dict = {}
    for n in g["nodes"]:
        for p in g["meshes"][n["mesh"]]["primitives"] if "mesh" in n else []:
            puntos = leer(p["attributes"]["POSITION"]) + np.array(n.get("translation", [0, 0, 0]))
            salen.setdefault(n["name"].split("_luz")[0], []).append(puntos[leer(p["indices"]).reshape(-1, 3)])
    return {k: np.concatenate(v) for k, v in salen.items()}


def regar(t: np.ndarray, cuantos: int = 1500) -> np.ndarray:
    """Puntos al azar sobre la superficie."""
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    q, u = t[azar.choice(len(t), cuantos, p=area / area.sum())], azar.random((cuantos, 2))
    pasa = u.sum(1) > 1
    u[pasa] = 1 - u[pasa]
    return q[:, 0] + (q[:, 1] - q[:, 0]) * u[:, :1] + (q[:, 2] - q[:, 0]) * u[:, 1:]


def separa(puntos: np.ndarray, bloques: list) -> float:
    """Piedra sin bloque, más bloque sin piedra."""
    sin_bloque, sin_piedra = np.full(len(puntos), 1e9), []
    for c, r, u, l, t in bloques:
        d = puntos - c
        fuera = np.maximum(np.abs(np.stack([d @ r, d @ u, d @ l], 1)) - t / 2, 0)
        sin_bloque = np.minimum(sin_bloque, np.linalg.norm(fuera, axis=1))
        q, cara = azar.random((160, 3)) - 0.5, azar.integers(0, 3, 160)
        q[np.arange(160), cara] = np.sign(q[np.arange(160), cara]) * 0.5
        q *= t
        orilla = c + q[:, :1] * r + q[:, 1:2] * u + q[:, 2:] * l
        sin_piedra.append(np.sqrt(((orilla[:, None] - puntos[None]) ** 2).sum(2)).min(1))
    return float(np.sqrt((sin_bloque ** 2).mean()) + np.sqrt((np.concatenate(sin_piedra) ** 2).mean()))


def main() -> None:
    esculpidas: dict = {}
    for kit in KITS:
        glb = RAIZ / f".herramientas/mallas/{kit}.glb"
        if glb.exists():
            esculpidas |= mallas(glb)
    escena = JUEGO / "pruebas/zz_choques.luau"
    try:
        escena.write_text(ESCENA, "utf-8")
        r = subprocess.run([sys.executable, str(RAIZ / "herramientas/simulador/simular.py"), str(JUEGO), "zz_choques", "--todo"], capture_output=True, text=True)
    finally:
        escena.unlink(missing_ok=True)
    salen = []
    for linea in r.stdout.splitlines():
        if "CHOQUE" not in linea:
            continue
        nombre, mas, lista = linea.split("CHOQUE", 1)[1].split()
        if nombre not in esculpidas:
            continue
        bloques = [(b[:3], b[3:6], b[6:9], b[9:12], b[12:15]) for b in (np.array(x.split(","), float) for x in lista.split(";"))]
        puntos, mide = regar(esculpidas[nombre]) * np.array(mas.split(","), float), []
        for giro in (180, 0, 90, 270):  # en el archivo está girada media vuelta: 180 es como sale en el juego
            a = np.radians(giro)
            x, z = puntos[:, 0], puntos[:, 2]
            mide.append(separa(np.stack([x * np.cos(a) + z * np.sin(a), puntos[:, 1], z * np.cos(a) - x * np.sin(a)], 1), bloques))
        salen.append((mide[0] - mide[1], nombre, mide))
    if not salen:
        sys.exit("No salió ninguna pieza:\n" + r.stdout[-800:] + r.stderr[-800:])
    mal = 0
    for gana, nombre, mide in sorted(salen, reverse=True):
        volteada = gana > 0.25 and mide[1] < mide[0] * 0.8  # en lo parejo de los dos lados, la diferencia es puro azar
        mal += volteada
        if volteada or nombre in sys.argv[1:]:
            print(("AL REVÉS  " if volteada else "          ") + f"{nombre:16}" + "  ".join(f"{x:.2f}" for x in mide))
    print(f"{len(salen)} piezas revisadas, {mal} al revés")
    sys.exit(1 if mal else 0)


if __name__ == "__main__":
    main()
