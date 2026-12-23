#!/usr/bin/env python3
"""Empaqueta un juego (proyecto Rojo) en un .rbxlx que se abre directo en Roblox Studio.

Hace lo mismo que `rojo build` para los casos que usamos, sin instalar nada:

    python3 herramientas/construir_lugar.py roblox/mundo-miniatura
    -> roblox/mundo-miniatura/<name del proyecto>.rbxlx

Lee el árbol con las mismas reglas que sourcemap.py (servicios, `$path`,
`init(.server|.client).luau`, sufijos `.server.luau` / `.client.luau`).
"""

import base64
import json
import struct
import sys
from pathlib import Path
from xml.sax.saxutils import escape

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sourcemap import desde_arbol  # noqa: E402

SCRIPTS = {"Script", "LocalScript", "ModuleScript"}
ENUMS = {  # en el archivo van como número
    "ScreenOrientation": {"LandscapeSensor": 2},
    "LightingStyle": {"Realistic": 0, "Soft": 1},
    "ChatVersion": {"TextChatService": 1},
}
# La marca que Studio pone en Lighting. Sin ella, Roblox cree que el archivo es viejo y al abrirlo cambia LightingStyle a
# «Soft»; y desde un script no se puede volver a poner (medido en un servidor real, 0.751).
LUZ_AL_DIA = b"RBX_LightingTechnologyUnifiedMigration"
# Lo que un lugar hecho por código trae mal de fábrica si no se escribe (valores medidos en Roblox 0.751):
# sin sombras, chat viejo y cámara que se aleja 400 studs. Studio lo pone bien sólo en los lugares que crea él.
DE_FABRICA = {
    "Lighting": ("GlobalShadows", "LightingStyle"),
    "TextChatService": ("ChatVersion",),
    "StarterPlayer": ("CameraMaxZoomDistance",),
    "StarterGui": ("ScreenOrientation",),
}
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
        elif isinstance(valor, (int, float)):
            props += f'<float name="{nombre}">{valor}</float>'
        elif valor in ENUMS.get(nombre, {}):
            props += f'<token name="{nombre}">{ENUMS[nombre][valor]}</token>'
        else:
            raise ValueError(f"{nodo['name']}.{nombre}: sólo se admiten true/false, números con decimales y las de ENUMS")
    if "LightingStyle" in arbol.get("$properties", {}):
        # un atributo: cuántos hay, largo del nombre, nombre, tipo 3 (sí/no) y su valor
        datos = struct.pack("<II", 1, len(LUZ_AL_DIA)) + LUZ_AL_DIA + b"\x03\x01"
        props += f'<BinaryString name="AttributesSerialize"><![CDATA[{base64.b64encode(datos).decode()}]]></BinaryString>'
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
    for servicio, nombres in DE_FABRICA.items():
        puestas = proyecto["tree"].get(servicio, {}).get("$properties", {})
        for nombre in nombres:
            if nombre not in puestas:
                print(f"Aviso: falta {servicio}.{nombre} en default.project.json; Roblox usará su valor de fábrica")
    arbol = desde_arbol(raiz, proyecto["name"], proyecto["tree"], False)
    servicios = "".join(item(raiz, h, proyecto["tree"].get(h["name"], {})) for h in arbol.get("children", []))
    salida = raiz / f'{proyecto["name"]}.rbxlx'
    # Sin salto de línea al final: con uno, Roblox rechaza la subida («Place Content Corrupted», medido el 23-dic-2026).
    salida.write_text(
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">' + servicios + "</roblox>",
        encoding="utf-8",
    )
    print(f"Listo: {salida}")


if __name__ == "__main__":
    main()
