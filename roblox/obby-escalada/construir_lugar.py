#!/usr/bin/env python3
"""Empaqueta src/ en ObbyEscalada.rbxlx, un lugar que se abre directo en Roblox Studio.

Hace lo mismo que `rojo build` para este proyecto, sin instalar nada:

    python3 construir_lugar.py

Estructura que genera (igual que default.project.json):
    ReplicatedStorage/ObbyCompartido/<src/shared/*.luau>     ModuleScripts
    ServerScriptService/Obby  <- src/server/init.server.luau  Script
        <src/server/*.luau>                                   ModuleScripts hijos
    StarterPlayer/StarterPlayerScripts/<src/client/*.client.luau>  LocalScripts
"""

from pathlib import Path
from xml.sax.saxutils import escape

RAIZ = Path(__file__).resolve().parent
SRC = RAIZ / "src"
SALIDA = RAIZ / "ObbyEscalada.rbxlx"

_contador = 0


def ref() -> str:
    global _contador
    _contador += 1
    return f"RBX{_contador:08X}"


def item(clase: str, nombre: str, hijos: list[str] = (), fuente: str | None = None) -> str:
    props = f'<string name="Name">{escape(nombre)}</string>'
    if fuente is not None:
        if "]]>" in fuente:
            raise ValueError(f"{nombre}: el código no puede contener ']]>'")
        props += f'<ProtectedString name="Source"><![CDATA[{fuente}]]></ProtectedString>'
    return (
        f'<Item class="{clase}" referent="{ref()}"><Properties>{props}</Properties>'
        + "".join(hijos)
        + "</Item>"
    )


def leer(ruta: Path) -> str:
    return ruta.read_text(encoding="utf-8")


def nombre_script(ruta: Path) -> tuple[str, str]:
    """Convención de Rojo: X.server.luau -> Script, X.client.luau -> LocalScript, X.luau -> ModuleScript."""
    n = ruta.name
    if n.endswith(".server.luau"):
        return "Script", n[: -len(".server.luau")]
    if n.endswith(".client.luau"):
        return "LocalScript", n[: -len(".client.luau")]
    return "ModuleScript", n[: -len(".luau")]


def scripts_de(carpeta: Path, excluir: set[str] = frozenset()) -> list[str]:
    salida = []
    for ruta in sorted(carpeta.glob("*.luau")):
        if ruta.name in excluir:
            continue
        clase, nombre = nombre_script(ruta)
        salida.append(item(clase, nombre, fuente=leer(ruta)))
    return salida


def main() -> None:
    compartido = item("Folder", "ObbyCompartido", scripts_de(SRC / "shared"))
    servidor = item(
        "Script",
        "Obby",
        scripts_de(SRC / "server", excluir={"init.server.luau"}),
        fuente=leer(SRC / "server" / "init.server.luau"),
    )
    cliente = item("StarterPlayerScripts", "StarterPlayerScripts", scripts_de(SRC / "client"))

    lugar = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">'
        + item("Workspace", "Workspace")
        + item("ReplicatedStorage", "ReplicatedStorage", [compartido])
        + item("ServerScriptService", "ServerScriptService", [servidor])
        + item("StarterPlayer", "StarterPlayer", [cliente])
        + "</roblox>"  # sin salto de línea al final: con uno, Roblox rechaza la subida
    )
    SALIDA.write_text(lugar, encoding="utf-8")
    print(f"Listo: {SALIDA.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
