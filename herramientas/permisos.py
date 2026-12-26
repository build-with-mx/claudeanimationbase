#!/usr/bin/env python3
"""Qué propiedades NO puede cambiar un juego en marcha, según la lista oficial de la API que Roblox publica con cada versión de Studio.

    python3 herramientas/permisos.py        # baja la lista de hoy y vuelve a escribir herramientas/simulador/permisos.luau

La documentación no siempre lo dice (de `MeshPart.RenderFidelity` dice que sí se puede, y Roblox se niega: el río de la selva se quedó
quieto por eso). El simulador lee ese archivo y se niega igual, con el mismo mensaje. No hace falta ninguna llave: es información pública.
"""
import json
import re
import urllib.request
from pathlib import Path

AQUI = Path(__file__).resolve().parent
VERSION = "https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64"
LISTA = "https://setup.rbxcdn.com/{}-Full-API-Dump.json"
# Permisos que un script del juego nunca tiene. Los demás (Basic, UI, Audio…) los trae cualquiera.
AJENOS = re.compile("Plugin|OpenCloud|Roblox|LocalUser|NotAccess|Internal|Assistant")


def baja(url: str) -> dict:
    with urllib.request.urlopen(url, timeout=90) as r:
        return json.load(r)


def pide(m: dict) -> str | None:
    """El permiso que falta para escribir esta propiedad, o None si cualquier script puede."""
    seguridad = m["Security"]["Write"]
    if seguridad != "None":
        return seguridad
    permisos = m.get("Capabilities")
    return next((p for p in (permisos.get("Write", []) if isinstance(permisos, dict) else []) if AJENOS.search(p)), None)


def main() -> None:
    version = baja(VERSION)
    clases = baja(LISTA.format(version["clientVersionUpload"]))["Classes"]
    renglones = []
    for c in sorted(clases, key=lambda c: c["Name"]):
        cerradas = {m["Name"]: p for m in c["Members"] if m["MemberType"] == "Property" and m["Name"].isidentifier() and (p := pide(m))}
        dentro = "".join(f" {n} = \"{p}\"," for n, p in sorted(cerradas.items()))
        renglones.append(f"\t{c['Name']} = {{ \"{c['Superclass'].strip('<>')}\", {{{dentro}{' ' if dentro else ''}}} }},\n")
    destino = AQUI / "simulador/permisos.luau"
    destino.write_text(
        "-- Lo escribe herramientas/permisos.py con la lista oficial de Roblox: no se edita a mano.\n"
        f"-- Studio {version['version']}. Cada clase: de cuál viene, y qué propiedades no puede cambiar el juego (con el permiso que piden).\n"
        "return {\n" + "".join(renglones) + "} :: { [string]: { any } }\n", "utf-8")
    print(f"{destino.relative_to(AQUI.parent)}: {len(renglones)} clases, {sum(r.count(' = ') - 1 for r in renglones)} propiedades cerradas (Studio {version['version']})")


if __name__ == "__main__":
    main()
