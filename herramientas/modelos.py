#!/usr/bin/env python3
"""Sube a Roblox los modelos hechos con el taller de pixel art y le dice al juego cómo está armado cada uno.

    python3 herramientas/modelos.py roblox/<juego> <carpeta con los .glb y .json> [JefePiedra …]

Por cada `<Tipo>.glb` + `<Tipo>.json`:
  1. lo sube a la cuenta dueña del juego, sólo si cambió desde la última vez (Roblox no deja corregir un .glb ya subido:
     cada cambio es un modelo nuevo, así que conviene subir cuando ya quedó);
  2. sube también su imagen de color, agrandada sin suavizar: es la que se ve en un aparato mientras Roblox le prepara el paquete de
     textura bueno (tarda horas la primera vez), y a su tamaño saldría borrosa. En el juego se llama `Piel<Tipo>`;
  3. escribe `src/server/Fichas/<Tipo>.luau`: qué pieza cuelga de cuál, dónde gira, en qué fase se ve, su color promedio, que es con el que se
     ve mientras baja su textura, y cuánta memoria de un celular ocupa (`pesa`, en MB).

Los números de los modelos se guardan en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` se los pone
al archivo que sube. Usa la misma llave que nube.py, con el permiso `assets` (leer y escribir). Para las imágenes pide Pillow.
"""

import hashlib
import io
import json
import math
import struct
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from nube import BASE, PAUSA, Falla, Juego, exigir, pedir  # noqa: E402


TIPOS = {"Model": "model/gltf-binary", "Image": "image/png", "Audio": "audio/ogg"}
A_LA_VEZ = 3
INTENTOS = 4
LADO, VECES = 2048, 4  # la imagen agrandada: cuántas veces, sin pasar de ese lado


def subir(juego: Juego, archivo: Path, nombre: str, clase: str = "Model", abierta: bool = False) -> int:
    """Sube un .glb (`Model`), un .png (`Image`) o un .ogg (`Audio`) y devuelve su número. Abierta: la piden las imágenes de la página del juego."""
    dueno = exigir("buscar al dueño", pedir("GET", f"/cloud/v2/universes/{juego.d['universo']}")).get("user") or ""
    if not dueno:
        raise Falla("el juego no es de una persona: falta decir a qué grupo suben los modelos")
    pet = {"assetType": clase, "displayName": nombre[:50], "description": "Pieza del juego",
           "creationContext": {"creator": {"userId": dueno.split("/")[-1]}}}
    if abierta:
        pet["creationContext"]["assetPrivacy"] = "OpenUse"
    r = subprocess.run(["curl", "-sS", "-m", "180", "-w", "\n%{http_code}", "-X", "POST", f"{BASE}/assets/v1/assets",
                        "--form-string", "request=" + json.dumps(pet), "-F", f"fileContent=@{archivo};type={TIPOS[clase]}"],
                       capture_output=True, text=True)
    texto, _, codigo = r.stdout.rpartition("\n")
    if codigo != "200":
        raise Falla(f"no se pudo subir {archivo.name}: {codigo} {texto[:300]} {r.stderr[:200]}")
    op = json.loads(texto)["path"].split("/")[-1]
    for _ in range(80):
        time.sleep(PAUSA)
        codigo, d = pedir("GET", f"/assets/v1/operations/{op}")
        if codigo == 200 and d.get("done"):
            p = d.get("response") or {}
            if not p.get("assetId"):
                raise Falla(f"{archivo.name}: Roblox no lo aceptó: {json.dumps(d.get('error') or d)[:300]}")
            estado = (p.get("moderationResult") or {}).get("moderationState")
            print(f"  {nombre}: subido ({estado})")
            return int(p["assetId"])
    raise Falla(f"{archivo.name}: Roblox no terminó de procesarlo")


def insistir(juego: Juego, archivo: Path, nombre: str, clase: str, abierta: bool = False) -> int:
    """Como `subir`, pero si Roblox pide ir más despacio espera y vuelve a intentar."""
    for intento in range(1, INTENTOS + 1):
        try:
            return subir(juego, archivo, nombre, clase, abierta)
        except Falla as e:
            if intento == INTENTOS or " 429 " not in f"{e} ":
                raise
            time.sleep(15 * intento)
    raise Falla("no se pudo")


def abrir(archivo: Path):
    """Un .glb: su descripción, sus datos y su imagen de color."""
    from PIL import Image

    b = archivo.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    d, datos = json.loads(b[20 : 20 + n]), b[28 + n :]
    cual = d["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    v = d["bufferViews"][d["images"][d["textures"][cual]["source"]]["bufferView"]]
    desde = v.get("byteOffset", 0)
    return d, datos, Image.open(io.BytesIO(datos[desde : desde + v["byteLength"]])).convert("RGB")


def tonos(archivo: Path) -> dict:
    """El color promedio de la textura de cada pieza, cara por cara según su tamaño."""
    d, datos, im = abrir(archivo)
    pixeles, ancho, alto = im.load(), im.width, im.height

    def leer(cual: int) -> list:
        a = d["accessors"][cual]
        v = d["bufferViews"][a["bufferView"]]
        letra, mide = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2)}[a["componentType"]]
        van = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        assert v.get("byteStride", mide * van) == mide * van
        desde = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        todo = struct.unpack_from(f"<{a['count'] * van}{letra}", datos, desde)
        return todo if van == 1 else [todo[i : i + van] for i in range(0, len(todo), van)]

    sale = {}
    for m in d["meshes"]:
        suma, pesa = [0.0, 0.0, 0.0], 0.0
        for z in m["primitives"]:
            if z.get("material") != 0:  # las luces ya traen su color
                continue
            puntos, uv, orden = (leer(x) for x in (z["attributes"]["POSITION"], z["attributes"]["TEXCOORD_0"], z["indices"]))
            for i in range(0, len(orden), 3):
                a, b, c = orden[i : i + 3]
                p, q, r = puntos[a], puntos[b], puntos[c]
                x0, x1, x2 = q[0] - p[0], q[1] - p[1], q[2] - p[2]
                y0, y1, y2 = r[0] - p[0], r[1] - p[1], r[2] - p[2]
                w = math.sqrt((x1 * y2 - x2 * y1) ** 2 + (x2 * y0 - x0 * y2) ** 2 + (x0 * y1 - x1 * y0) ** 2)
                for s, t in ((1 / 3, 1 / 3), (0.15, 0.7), (0.7, 0.15), (0.15, 0.15)):
                    u = [uv[a][k] * (1 - s - t) + uv[b][k] * s + uv[c][k] * t for k in range(2)]
                    color = pixeles[min(ancho - 1, max(0, int(u[0] * ancho))), min(alto - 1, max(0, int(u[1] * alto)))]
                    for k in range(3):
                        suma[k] += w * color[k] ** 2  # al cuadrado: se promedia la luz, no el número
                    pesa += w
        if pesa > 0:
            sale[m["name"]] = "".join(f"{round(math.sqrt(x / pesa)):02X}" for x in suma)
    return sale


def memoria(archivo: Path) -> float:
    """Los MB que ocupan sus texturas en un celular: en pixel art Roblox las guarda completas, cuatro bytes por punto, más sus reducciones."""
    from PIL import Image

    d, datos, _ = abrir(archivo)
    puntos = 0
    for i in d["images"]:
        v = d["bufferViews"][i["bufferView"]]
        desde = v.get("byteOffset", 0)
        im = Image.open(io.BytesIO(datos[desde : desde + v["byteLength"]]))
        puntos += im.width * im.height
    return puntos * 4 * 4 / 3 / 2**20


def agrandada(archivo: Path, destino: Path) -> Path:
    """La imagen de color de un .glb, agrandada cuadrito por cuadrito."""
    from PIL import Image

    im = abrir(archivo)[2]
    veces = max(1, min(VECES, LADO // max(im.size)))
    sale = destino / f"Piel{archivo.stem}.png"
    im.resize((im.width * veces, im.height * veces), Image.NEAREST).save(sale, optimize=True)
    return sale


def num(x: float) -> str:
    return f"{x:.4f}".rstrip("0").rstrip(".") or "0"


def ficha(tipo: str, d: dict, huella: str, colores: dict, pesa: float) -> str:
    """El armado como módulo de Luau. Medidas en studs, desde el piso, con el frente en -Z. La huella dice de cuál .glb es."""
    v = lambda p: f"V({', '.join(num(x) for x in p)})"
    piezas = d["piezas"]
    junta = {p["nombre"] for p in piezas if p["junta"]}
    # De qué tan alto es de pie (sin lo que sólo sale en la segunda fase), para que mida lo que dice Config.
    de_pie = [p for p in piezas if p.get("fase") != 2]
    alto = d.get("alto") or max(p["centro"][1] + p["tam"][1] / 2 for p in de_pie)
    filas = []
    for p in piezas:
        de = p["nombre"] if p["junta"] else p["padre"]
        assert de in junta, f"{tipo}: {p['nombre']} cuelga de {de}, que no existe"
        t = [f'n = "{p["nombre"]}"', f'de = "{de}"', f"centro = {v(p['centro'])}"]
        if p["junta"]:
            assert p["padre"] == "" or p["padre"] in junta, f"{tipo}: {p['nombre']} cuelga de {p['padre']}, que no existe"
            t += [f'junta = "{p["nombre"]}"', f'padre = "{p["padre"]}"', f"pivote = {v(p['articulacion'])}"]
        if p["luz"]:
            t.append(f'luz = C("{p["color"]}")')
        elif p["nombre"] in colores:
            t.append(f'tono = C("#{colores[p["nombre"]]}")')
        if p.get("fase"):
            t.append(f"fase = {p['fase']}")
        if p["junta"] and p.get("cuelga"):
            c = p["cuelga"]
            t.append(f"cuelga = {{ punta = {v(c['punta'])}, tope = {num(c['tope'])}, dura = {num(c['dura'])}, atras = {'true' if c['atras'] else 'false'} }}")
        elif p["junta"] and p.get("flota"):
            c = p["flota"]
            t.append(f"flota = {{ eje = {v(c['eje'])}, gira = {num(c['gira'])}, sube = {num(c['sube'])}, fase = {num(c['fase'])} }}")
        filas.append("\t\t{ " + ", ".join(t) + " },")
    return (f"-- Armado de {tipo} (lo escribe herramientas/modelos.py: no se edita a mano). Modelo {huella}.\n"
            + ("local V, C = Vector3.new, Color3.fromHex\n" if any(p["luz"] or p["nombre"] in colores for p in piezas) else "local V = Vector3.new\n") +
            f"return {{\n\talto = {num(alto)},\n\tpesa = {pesa:.1f},\n\tpiezas = {{\n" + "\n".join(filas) + "\n\t},\n}\n")


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    juego, carpeta, tipos = Juego(sys.argv[1], None), Path(sys.argv[2]), sys.argv[3:]
    destino = juego.carpeta / "src/server/Fichas"
    guardados, sin_imagen = juego.d.setdefault("modelos", {}), []
    for archivo in sorted(carpeta.glob("*.glb")):
        tipo = archivo.stem
        if tipos and tipo not in tipos:
            continue
        d = json.loads(archivo.with_suffix(".json").read_text("utf-8"))
        huella = hashlib.sha256(archivo.read_bytes()).hexdigest()[:16]
        (destino / f"{tipo}.luau").write_text(ficha(tipo, d, huella, tonos(archivo), memoria(archivo)), "utf-8")
        if guardados.get(tipo, {}).get("huella") == huella:
            print(f"  {tipo}: ya está subido tal cual")
        else:
            guardados[tipo] = {"id": subir(juego, archivo, f"{juego.carpeta.name} · {tipo}"), "huella": huella}
            juego.guardar()
        if "suelta" not in guardados[tipo]:
            sin_imagen.append(archivo)
    candado, mal = threading.Lock(), []

    def imagen(archivo: Path) -> None:
        with tempfile.TemporaryDirectory() as aparte:
            try:
                numero = insistir(juego, agrandada(archivo, Path(aparte)), f"{juego.carpeta.name} · Piel{archivo.stem}", "Image")
            except Falla as e:
                mal.append(f"{archivo.stem}: {e}")
                return
        with candado:
            guardados[archivo.stem]["suelta"] = numero
            juego.guardar()

    with ThreadPoolExecutor(A_LA_VEZ) as grupo:
        list(grupo.map(imagen, sin_imagen))
    if mal:
        raise Falla("no subió la imagen de:\n  " + "\n  ".join(mal))


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
