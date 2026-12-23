#!/usr/bin/env python3
"""Empaqueta un juego (proyecto Rojo) en un .rbxlx que se abre directo en Roblox Studio.

Hace lo mismo que `rojo build` para los casos que usamos, sin instalar nada:

    python3 herramientas/construir_lugar.py roblox/mundo-miniatura
    -> roblox/mundo-miniatura/<name del proyecto>.rbxlx

Lee el árbol con las mismas reglas que sourcemap.py (servicios, `$path`,
`init(.server|.client).luau`, sufijos `.server.luau` / `.client.luau`).
"""

import json
import sys
from pathlib import Path
from xml.sax.saxutils import escape

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sourcemap import desde_arbol  # noqa: E402

SCRIPTS = {"Script", "LocalScript", "ModuleScript"}
ENUMS = {"ScreenOrientation": {"LandscapeSensor": 2}}  # en el archivo van como número
_contador = 0


def ref() -> str:
    global _contador
    _contador += 1
    return f"RBX{_contador:08X}"


def item(raiz: Path, nodo: dict, arbol: dict) -> str:
    """`arbol` es la parte del default.project.json que describe este nodo (o {})."""
    clase = nodo["className"]
    props = f'<string name="Name">{escape(nodo["name"])}</string>'
    for nombre, valor in arbol.get("$properties", {}).items():
        if isinstance(valor, bool):
            props += f'<bool name="{nombre}">{str(valor).lower()}</bool>'
        elif valor in ENUMS.get(nombre, {}):
            props += f'<token name="{nombre}">{ENUMS[nombre][valor]}</token>'
        else:
            raise ValueError(f"{nodo['name']}.{nombre}: sólo se admiten propiedades true/false y las de ENUMS")
    if clase in SCRIPTS:
        rutas = [p for p in nodo.get("filePaths", []) if p.endswith((".luau", ".lua"))]
        fuente = (raiz / rutas[0]).read_text(encoding="utf-8") if rutas else ""
        if "]]>" in fuente:
            raise ValueError(f"{rutas[0]}: el código no puede contener ']]>'")
        props += f'<ProtectedString name="Source"><![CDATA[{fuente}]]></ProtectedString>'
    hijos = "".join(item(raiz, h, arbol.get(h["name"], {})) for h in nodo.get("children", []))
    return f'<Item class="{clase}" referent="{ref()}"><Properties>{props}</Properties>{hijos}</Item>'


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit("uso: construir_lugar.py <carpeta del juego con default.project.json>")
    raiz = Path(sys.argv[1]).resolve()
    proyecto = json.loads((raiz / "default.project.json").read_text(encoding="utf-8"))
    arbol = desde_arbol(raiz, proyecto["name"], proyecto["tree"], False)
    servicios = "".join(item(raiz, h, proyecto["tree"].get(h["name"], {})) for h in arbol.get("children", []))
    salida = raiz / f'{proyecto["name"]}.rbxlx'
    salida.write_text(
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">' + servicios + "</roblox>\n",
        encoding="utf-8",
    )
    print(f"Listo: {salida}")


if __name__ == "__main__":
    main()
