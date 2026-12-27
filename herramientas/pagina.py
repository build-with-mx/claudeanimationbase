#!/usr/bin/env python3
"""La página del juego en Roblox: nombre, descripción, icono y portadas.

    python3 herramientas/pagina.py ver     roblox/<juego>   # lo que dice hoy
    python3 herramientas/pagina.py cambiar roblox/<juego>   # la deja como dice <juego>/pagina.json
    python3 herramientas/pagina.py cambiar roblox/<juego> nombre   # sólo eso: nombre, descripcion, icono, portadas (uno o varios)

No cambia quién puede entrar: eso lo decide el dueño en create.roblox.com. Las imágenes sólo suben si cambiaron; sus números se
guardan en .herramientas/nube/<juego>.json, que no va a git. La llave de Roblox necesita `assets` (read, write).
"""

import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from modelos import insistir  # noqa: E402
from nube import Falla, Juego, exigir, pedir  # noqa: E402

CAMPOS = {"nombre": "displayName", "descripcion": "description", "icono": "icon", "portadas": "previews"}
NOMBRE, DESCRIPCION, PORTADAS = 50, 1000, 10  # los topes de Roblox


def medidas(archivo: Path) -> tuple[int, int]:
    b = archivo.read_bytes()
    if b[:8] != b"\x89PNG\r\n\x1a\n":
        raise Falla(f"{archivo.name} no es un .png")
    return int.from_bytes(b[16:20], "big"), int.from_bytes(b[20:24], "big")


def leer(juego: Juego) -> dict:
    """Lo que debe decir la página, ya revisado: un error aquí saldría a la vista de todos."""
    p = json.loads((juego.carpeta / "pagina.json").read_text("utf-8"))
    p["descripcion"] = "\n".join(p["descripcion"])
    if not 0 < len(p["nombre"]) <= NOMBRE or not 0 < len(p["descripcion"]) <= DESCRIPCION:
        raise Falla(f"el nombre lleva hasta {NOMBRE} letras y la descripción hasta {DESCRIPCION} (tiene {len(p['descripcion'])})")
    if len(p["portadas"]) > PORTADAS:
        raise Falla(f"caben {PORTADAS} portadas")
    for archivo, pide in [(p["icono"], (1, 1)), *((x["imagen"], (16, 9)) for x in p["portadas"])]:
        w, h = medidas(juego.carpeta / archivo)
        if w * pide[1] != h * pide[0]:
            raise Falla(f"{archivo} mide {w} × {h}: debe ser de {pide[0]} a {pide[1]}")
    return p


def ver(juego: Juego) -> None:
    d = exigir("leer la página", pedir("GET", f"/assets/v1/assets/{juego.d['lugar']}?readMask={','.join(CAMPOS.values())}"))
    print(f"Nombre: {d.get('displayName')}\nDescripción:\n{d.get('description') or '(vacía)'}")
    print(f"Icono: {'sí' if d.get('icon') else 'no'}\nPortadas: {len(d.get('previews') or [])}")


def cambiar(juego: Juego, cuales: list[str]) -> None:
    p, subidas = leer(juego), juego.d.setdefault("pagina", {})

    def imagen(archivo: str) -> str:
        ruta = juego.carpeta / archivo
        huella = hashlib.sha256(ruta.read_bytes()).hexdigest()[:16]
        if subidas.get(archivo, {}).get("huella") != huella:
            subidas[archivo] = {"id": insistir(juego, ruta, f"{juego.carpeta.name} · {ruta.stem}", "Image", abierta=True), "huella": huella}
            juego.guardar()
        return f"assets/{subidas[archivo]['id']}"

    lugar = juego.d["lugar"]
    como = {
        "nombre": lambda: p["nombre"], "descripcion": lambda: p["descripcion"], "icono": lambda: imagen(p["icono"]),
        "portadas": lambda: [{"asset": imagen(x["imagen"]), "altText": x["dice"]} for x in p["portadas"]],
    }
    pet = {"assetId": lugar, **{CAMPOS[x]: como[x]() for x in cuales}}
    mascara = ",".join(CAMPOS[x] for x in cuales)
    exigir("cambiar la página", pedir("PATCH", f"/assets/v1/assets/{lugar}?updateMask={mascara}", "--form-string", "request=" + json.dumps(pet)))
    print(f"Cambié: {', '.join(cuales)}")
    print(f"Lista: https://www.roblox.com/games/{lugar} (Roblox revisa las imágenes antes de enseñarlas)")


if __name__ == "__main__":
    que, cuales = sys.argv[1:2], sys.argv[3:]
    if len(sys.argv) < 3 or que not in (["ver"], ["cambiar"]) or not set(cuales) <= set(CAMPOS):
        sys.exit(__doc__)
    try:
        juego = Juego(sys.argv[2], None)
        if que == ["ver"]:
            ver(juego)
        else:
            cambiar(juego, cuales or list(CAMPOS))
    except Falla as e:
        sys.exit(f"MAL  {e}")
