#!/usr/bin/env python3
"""Ejecuta un juego en el simulador (sin Roblox Studio) con las pruebas que trae.

    python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias            # todas
    python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias jefe pvp   # algunas

Cada prueba es un archivo `pruebas/<nombre>.luau` del juego y corre en su propio proceso, en paralelo.
Con `--vista` ejecuta las escenas de `pruebas/vistas/` y las dibuja en 3D (ver vista.mjs), con los modelos propios que
haya en .herramientas/mallas (`<Tipo>.glb` y `<Tipo>.json`).
Con `--diferido` las señales llegan al final del momento (Workspace.SignalBehavior = Deferred): Roblox avisa que
algún día será lo normal, así que las pruebas deben pasar de las dos formas.
Con `--dato clave=valor` la prueba recibe ese dato en `M.datos.clave` (ver medir_jefes.py). `--dato ping=0.15` hace que cualquier prueba corra
como por internet: los mensajes tardan y cada pantalla ve a los demás donde estaban hace un momento. `--dato cuadros=12` la corre como en un
aparato que va a tropezones, y `cuadros=60` como en uno rápido (de fábrica va a 30; la que mide cuadro por cuadro, y no por segundos, trae
`-- CUADROS: 30` y siempre va así).
Una prueba larga puede partirse sola: si su archivo trae `-- PARTES: familia=Hielo | familia=Fuego`, corre una vez por cada parte.
Cada una tiene 8 minutos para terminar (con la máquina ocupada tardan el triple); la que necesite más lo dice con `-- MINUTOS: 9`.
Con `--corto` sólo se escribe lo que falló; con `--todo`, todo lo que imprima la prueba. `--a-la-vez=2` usa menos núcleos.

Necesita el `luau` que descarga herramientas/revisar.sh. No sustituye probar en Studio.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
sys.path.insert(0, str(AQUI.parent))
from sourcemap import desde_arbol  # noqa: E402

LUAU = RAIZ / ".herramientas/bin/luau"
CUADROS = "if M.datos.cuadros then M.aCuantos(tonumber(M.datos.cuadros)) end\n"


def cadena(t: str) -> str:
    n = 1
    while "]" + "=" * n + "]" in t:
        n += 1
    return "[" + "=" * n + "[\n" + t + "]" + "=" * n + "]"


def nodo(juego: Path, n: dict, arbol: dict) -> str:
    """`arbol` es la parte del default.project.json que describe este nodo: de ahí salen sus propiedades."""
    rutas = [p for p in n.get("filePaths", []) if p.endswith(".luau")]
    fuente = f", fuente = {cadena((juego / rutas[0]).read_text('utf-8'))}" if rutas else ""
    hijos = ",\n".join(nodo(juego, h, arbol.get(h["name"], {})) for h in n.get("children", []))
    props = ", ".join(f"{k} = {json.dumps(v)}" for k, v in arbol.get("$properties", {}).items())
    return f'{{ name = {json.dumps(n["name"])}, className = "{n["className"]}"{fuente}, props = {{ {props} }}, children = {{ {hijos} }} }}'


def mallas() -> str:
    """Tamaño de cada pieza de los modelos propios que haya en .herramientas/mallas (los que hace el taller de pixel art)."""
    filas = []
    for f in sorted((RAIZ / ".herramientas/mallas").glob("*.json")):
        piezas = ", ".join(f'["{p["nombre"]}"] = {{ {", ".join(map(str, p["tam"]))} }}' for p in json.loads(f.read_text("utf-8"))["piezas"])
        filas.append(f"M.mallas.{f.stem} = {{ {piezas} }}\n")
    return "".join(filas)


def texturas() -> str:
    """Los materiales de pixel art que haya en .herramientas/baldosas: vista.mjs los dibuja y el juego cree que están puestos."""
    f = RAIZ / ".herramientas/baldosas/baldosas.json"
    return "".join(f"M.texturas.{m} = true\n" for m in json.loads(f.read_text("utf-8"))) if f.exists() else ""


def cielos() -> str:
    """Los cielos pintados que haya en .herramientas/imagenes (los que sube imagenes.py)."""
    hay = sorted({f.name[5:-7] for f in (RAIZ / ".herramientas/imagenes").glob("Cielo*_Ft.png")})
    return "M.CIELOS = { " + ", ".join(f'"{c}"' for c in hay) + " }\n"


def efectos() -> str:
    """Los dibujos de los ataques (Fx… y las estampas Est…) que haya en .herramientas/imagenes."""
    hay = sorted(f.stem for f in (RAIZ / ".herramientas/imagenes").glob("Fx*.png")) + sorted(f.stem for f in (RAIZ / ".herramientas/imagenes").glob("Est*.png"))
    return "M.EFECTOS = { " + ", ".join(f'"{c}"' for c in hay) + " }\n"


def main() -> None:
    vista, diferido = "--vista" in sys.argv, "--diferido" in sys.argv
    corto, todo = "--corto" in sys.argv, "--todo" in sys.argv
    a_la_vez = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--a-la-vez=")), 4)
    args = [a for i, a in enumerate(sys.argv) if i and not a.startswith("--") and sys.argv[i - 1] != "--dato"]
    datos = dict(d.split("=", 1) for i, d in enumerate(sys.argv) if sys.argv[i - 1] == "--dato")
    juego = Path(args[0]).resolve()
    proyecto = json.loads((juego / "default.project.json").read_text("utf-8"))
    arbol = desde_arbol(juego, proyecto["name"], proyecto["tree"], False)
    comun = juego / "pruebas/comun.luau"
    motor = "".join(
        f"local {n} = (function()\n" + (AQUI / f).read_text("utf-8") + "\nend)()\n" for n, f in (("PERMISOS", "permisos.luau"), ("M", "motor.luau")))
    base = (
        ("M.diferido = true\n" if diferido else "") + ("M.conFotos = true\n" if vista else "") + (mallas() + texturas() + cielos() if vista else "") + efectos() +
        "local FUENTES = " + nodo(juego, arbol, proyecto["tree"]) + "\n" + (comun.read_text("utf-8") if comun.exists() else "")
    )
    pruebas = sorted(p for p in (juego / "pruebas" / ("vistas" if vista else "")).glob("*.luau") if p != comun)
    if len(args) > 1:
        faltan = [x for x in args[1:] if x not in {p.stem for p in pruebas}]
        if faltan:  # si no, una prueba mal escrita pasaría por buena
            sys.exit(f"No hay ninguna prueba que se llame: {', '.join(faltan)}")
        pruebas = [p for p in pruebas if p.stem in args[1:]]
    destino = RAIZ / ".herramientas/vista"
    destino.mkdir(parents=True, exist_ok=True)
    tareas = []  # (archivo, nombre, datos)
    for p in pruebas:
        partes = re.search(r"^-- PARTES: (.+)$", p.read_text("utf-8"), re.M)
        partes = [dict(x.strip().split("=", 1) for x in q.split(" y ")) for q in partes[1].split("|")] if partes else [{}]
        if set(partes[0]) & set(datos):  # ya le dijeron cuál quieren
            partes = [{}]
        tareas += [(p, p.stem + (f" ({', '.join(q.values())})" if q else ""), datos | q) for q in partes]
    # las más largas primero, para que las que van en paralelo terminen casi a la vez
    reloj = destino / f"duracion-{juego.name}.json"
    try:
        dura = json.loads(reloj.read_text())
    except (OSError, ValueError):  # no está, o justo la está escribiendo otra tanda
        dura = {}
    tareas.sort(key=lambda x: -dura.get(x[1], 1e9))

    with tempfile.TemporaryDirectory() as tmp:
        def correr(tarea):
            p, nombre, suyos = tarea
            archivo = Path(tmp) / f"{tareas.index(tarea)}-{p.stem}.luau"
            prueba = p.read_text("utf-8")
            if fijo := re.search(r"^-- CUADROS: (\d+)", prueba, re.M):
                suyos = suyos | {"cuadros": fijo[1]}
            suyos = ", ".join(f"[{json.dumps(k)}] = {json.dumps(v)}" for k, v in suyos.items())
            archivo.write_text(motor + f"M.datos = {{ {suyos} }}\n" + CUADROS + base + "\n" + prueba, "utf-8")
            minutos = int((re.search(r"^-- MINUTOS: (\d+)", prueba, re.M) or (0, 8))[1])
            inicio = time.time()
            try:
                r = subprocess.run([LUAU, "-O2", str(archivo)], capture_output=True, text=True, timeout=60 * minutos)
            except subprocess.TimeoutExpired:
                return nombre, False, f"tardó más de {minutos} minutos"
            dura[nombre] = round(time.time() - inicio, 1)
            if vista:
                fotos = [x[4:] for x in r.stdout.splitlines() if x.startswith("FOTO")]
                (destino / f"{p.stem}.json").write_text("[" + ",\n".join(fotos) + "]", "utf-8")
                r.stdout = "\n".join(x for x in r.stdout.splitlines() if not x.startswith("FOTO")) + f"\n{len(fotos)} cuadros"
            # los errores del juego sólo se enseñan si la prueba se cayó antes de contarlos
            errores = [x for x in r.stdout.splitlines() if x.startswith("ERROR DEL JUEGO")]
            r.stdout = "\n".join(x for x in r.stdout.splitlines() if not x.startswith("ERROR DEL JUEGO")) + "\n"
            if r.returncode or "LISTO" not in r.stdout:
                r.stderr += "\n".join(errores[:5])
            return nombre, r.returncode == 0 and "FALLA" not in r.stdout and "LISTO" in r.stdout, r.stdout + r.stderr

        mal = 0
        with ThreadPoolExecutor(a_la_vez) as grupo:
            for hecha in as_completed([grupo.submit(correr, x) for x in tareas]):
                nombre, ok, salida = hecha.result()
                # de las primeras 45 líneas se enseña todo; de ahí en adelante, sólo lo que no salió bien y el resumen
                lineas = [x for i, x in enumerate(salida.strip().splitlines()) if i < 45 or not x.startswith("ok ")]
                if todo:
                    lineas = salida.strip().splitlines()
                elif corto:
                    lineas = [] if ok else [x for x in lineas if not x.startswith("ok ")]
                print("\n".join([f"{'✅' if ok else '❌'} {nombre}", *("   " + (x if todo else x[:600]) for x in (lineas if todo else lineas[:90]))]), flush=True)
                mal += not ok
    aparte = reloj.with_suffix(f".{os.getpid()}")
    aparte.write_text(json.dumps(dura))
    aparte.replace(reloj)
    if vista and not mal:
        subprocess.run(["node", str(AQUI / "vista.mjs"), str(destino), *[p.stem for p in pruebas]], check=True)
    sys.exit(1 if mal else 0)


if __name__ == "__main__":
    main()
