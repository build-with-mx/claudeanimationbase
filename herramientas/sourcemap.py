#!/usr/bin/env python3
"""Genera sourcemap.json a partir de un default.project.json de Rojo, sin instalar Rojo.

luau-lsp lo usa para saber qué Instance es cada archivo y así revisar los `require`
y las rutas como `script.Parent.Mecanismos`. Hace lo mismo que
`rojo sourcemap default.project.json -o sourcemap.json` para los casos que usamos:
servicios, carpetas con `$path`, `init(.server|.client).luau` y los sufijos
`.server.luau` / `.client.luau`.

    python3 herramientas/sourcemap.py roblox/obby-escalada
"""

import json
import sys
from pathlib import Path

SUFIJOS = [(".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript"),
           (".server.lua", "Script"), (".client.lua", "LocalScript"), (".lua", "ModuleScript")]
INITS = {"init.server.luau": "Script", "init.client.luau": "LocalScript", "init.luau": "ModuleScript",
         "init.server.lua": "Script", "init.client.lua": "LocalScript", "init.lua": "ModuleScript"}
# Hijos de servicios que Rojo reconoce por su nombre (no son carpetas).
CLASES_POR_NOMBRE = {"StarterPlayerScripts", "StarterCharacterScripts"}


def clasificar(archivo: Path):
    for sufijo, clase in SUFIJOS:
        if archivo.name.endswith(sufijo):
            return archivo.name[: -len(sufijo)], clase
    return None


def desde_ruta(raiz: Path, ruta: Path, nombre: str, clase: str | None) -> dict:
    rel = ruta.relative_to(raiz).as_posix()
    if ruta.is_file():
        info = clasificar(ruta)
        return {"name": nombre, "className": clase or (info[1] if info else "StringValue"), "filePaths": [rel]}

    nodo = {"name": nombre, "className": clase or "Folder", "filePaths": [], "children": []}
    for init, clase_init in INITS.items():
        if (ruta / init).exists():
            nodo["className"] = clase_init
            nodo["filePaths"].append((ruta / init).relative_to(raiz).as_posix())
            break
    for hijo in sorted(ruta.iterdir()):
        if hijo.name in INITS or hijo.name.startswith("."):
            continue
        if hijo.is_dir():
            nodo["children"].append(desde_ruta(raiz, hijo, hijo.name, None))
        elif (info := clasificar(hijo)):
            nodo["children"].append(desde_ruta(raiz, hijo, info[0], info[1]))
    return nodo


def desde_arbol(raiz: Path, nombre: str, arbol: dict, padre_es_datamodel: bool) -> dict:
    clase = arbol.get("$className") or (nombre if padre_es_datamodel or nombre in CLASES_POR_NOMBRE else None)
    if "$path" in arbol:
        nodo = desde_ruta(raiz, raiz / arbol["$path"], nombre, arbol.get("$className"))
        if clase and "$className" not in arbol:
            nodo["className"] = clase
    else:
        nodo = {"name": nombre, "className": clase or "Folder", "children": []}
    es_datamodel = nodo["className"] == "DataModel"
    for clave, sub in arbol.items():
        if not clave.startswith("$"):
            nodo.setdefault("children", []).append(desde_arbol(raiz, clave, sub, es_datamodel))
    return nodo


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("uso: sourcemap.py <carpeta del juego con default.project.json>")
    raiz = Path(sys.argv[1]).resolve()
    proyecto = json.loads((raiz / "default.project.json").read_text(encoding="utf-8"))
    mapa = desde_arbol(raiz, proyecto["name"], proyecto["tree"], False)
    (raiz / "sourcemap.json").write_text(json.dumps(mapa, indent=1, ensure_ascii=False), encoding="utf-8")
    print(f"sourcemap.json listo en {raiz.name}/")


if __name__ == "__main__":
    main()
