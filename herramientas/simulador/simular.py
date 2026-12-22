#!/usr/bin/env python3
"""Ejecuta un juego en el simulador (sin Roblox Studio) con las pruebas que trae.

    python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias            # todas
    python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias jefe pvp   # algunas

Cada prueba es un archivo `pruebas/<nombre>.luau` del juego y corre en su propio proceso, en paralelo.
Con `--vista` ejecuta las escenas de `pruebas/vistas/` y las dibuja en 3D (ver vista.mjs).

Necesita el `luau` que descarga herramientas/revisar.sh. No sustituye probar en Studio.
"""
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
sys.path.insert(0, str(AQUI.parent))
from sourcemap import desde_arbol  # noqa: E402

LUAU = RAIZ / ".herramientas/bin/luau"


def cadena(t: str) -> str:
    n = 1
    while "]" + "=" * n + "]" in t:
        n += 1
    return "[" + "=" * n + "[\n" + t + "]" + "=" * n + "]"


def nodo(juego: Path, n: dict) -> str:
    rutas = [p for p in n.get("filePaths", []) if p.endswith(".luau")]
    fuente = f", fuente = {cadena((juego / rutas[0]).read_text('utf-8'))}" if rutas else ""
    hijos = ",\n".join(nodo(juego, h) for h in n.get("children", []))
    return f'{{ name = {json.dumps(n["name"])}, className = "{n["className"]}"{fuente}, children = {{ {hijos} }} }}'


def main() -> None:
    vista = "--vista" in sys.argv
    args = [a for a in sys.argv[1:] if a != "--vista"]
    juego = Path(args[0]).resolve()
    proyecto = json.loads((juego / "default.project.json").read_text("utf-8"))
    arbol = desde_arbol(juego, proyecto["name"], proyecto["tree"], False)
    comun = juego / "pruebas/comun.luau"
    base = (
        "local M = (function()\n" + (AQUI / "motor.luau").read_text("utf-8") + "\nend)()\n"
        "local FUENTES = " + nodo(juego, arbol) + "\n" + (comun.read_text("utf-8") if comun.exists() else "")
    )
    pruebas = sorted(p for p in (juego / "pruebas" / ("vistas" if vista else "")).glob("*.luau") if p != comun)
    if len(args) > 1:
        pruebas = [p for p in pruebas if p.stem in args[1:]]
    destino = RAIZ / ".herramientas/vista"
    destino.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp:
        def correr(p: Path):
            archivo = Path(tmp) / f"{p.stem}.luau"
            archivo.write_text(base + "\n" + p.read_text("utf-8"), "utf-8")
            try:
                r = subprocess.run([LUAU, "-O2", str(archivo)], capture_output=True, text=True, timeout=300)
            except subprocess.TimeoutExpired:
                return p.stem, False, "tardó más de 5 minutos"
            if vista:
                fotos = [x[4:] for x in r.stdout.splitlines() if x.startswith("FOTO")]
                (destino / f"{p.stem}.json").write_text("[" + ",\n".join(fotos) + "]", "utf-8")
                r.stdout = "\n".join(x for x in r.stdout.splitlines() if not x.startswith("FOTO")) + f"\n{len(fotos)} cuadros"
            return p.stem, r.returncode == 0 and "FALLA" not in r.stdout and "LISTO" in r.stdout, r.stdout + r.stderr

        mal = 0
        with ThreadPoolExecutor(4) as grupo:
            for nombre, ok, salida in grupo.map(correr, pruebas):
                print(f"{'✅' if ok else '❌'} {nombre}\n" + "\n".join("   " + x[:600] for x in salida.strip().splitlines()[:45]))
                mal += not ok
    if vista and not mal:
        subprocess.run(["node", str(AQUI / "vista.mjs"), str(destino), *[p.stem for p in pruebas]], check=True)
    sys.exit(1 if mal else 0)


if __name__ == "__main__":
    main()
