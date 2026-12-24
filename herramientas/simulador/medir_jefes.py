#!/usr/bin/env python3
"""Mide con confianza qué tan difícil es cada jefe: muchas peleas de cada uno, repartidas en varios procesos.

    python3 herramientas/simulador/medir_jefes.py roblox/cazadores-de-reliquias                    # todos, 12 peleas de cada uno
    python3 herramientas/simulador/medir_jefes.py roblox/cazadores-de-reliquias 24 JefeAlba        # 24 de uno

En una sola pelea la suerte pesa mucho; aquí sale el promedio y su margen (±, casi siempre el valor de verdad está adentro).
Corre `pruebas/escalera.luau` del juego: un robot del nivel recomendado, con equipo típico y sin pociones. La mitad de las
peleas va en modo diferido. Termina con error si algún jefe no es por lo menos 10% más difícil y más largo que el anterior.
"""
import re
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

AQUI = Path(__file__).resolve().parent
DE_A = 3  # peleas por proceso: más no cabe en el límite de tiempo del simulador


def main() -> None:
    juego = sys.argv[1]
    veces = next((int(a) for a in sys.argv[2:] if a.isdigit()), 12)
    config = (Path(juego) / "src/shared/Config.luau").read_text("utf-8")
    todos = re.findall(r'"(\w+)"', re.search(r"OrdenJefes = \{(.*?)\}", config, re.S)[1])
    jefes = [a for a in sys.argv[2:] if a in todos] or todos
    tandas = [(j, k % 2) for k in range(-(-veces // DE_A)) for j in jefes]

    def correr(tanda):
        jefe, diferido = tanda
        orden = [sys.executable, str(AQUI / "simular.py"), juego, "escalera", "--dato", f"solo={jefe}", "--dato", "tramo=1-99", "--dato", f"veces={DE_A}"]
        r = subprocess.run(orden + (["--diferido"] if diferido else []), capture_output=True, text=True)
        peleas = re.findall(rf"PELEA {jefe} (\S+) (\S+) (\S+)", r.stdout)
        if len(peleas) < DE_A:
            print(f"{jefe}: una tanda no terminó\n{r.stdout[-1500:]}{r.stderr[-500:]}", file=sys.stderr)
        return jefe, [tuple(map(float, p)) for p in peleas]

    salio = {j: [] for j in jefes}
    with ThreadPoolExecutor(4) as grupo:
        for jefe, peleas in grupo.map(correr, tandas):
            salio[jefe] += peleas
    antes, mal = None, []
    for jefe in jefes:
        p = salio[jefe]
        if len(p) < 2:
            continue
        barras, dura = [x[0] for x in p], [x[1] for x in p]
        media, margen = statistics.mean(barras), 2 * statistics.stdev(barras) / len(p) ** 0.5
        print(f"{jefe:14} {media:5.2f} ± {margen:.2f} barras (de {min(barras):.1f} a {max(barras):.1f}) · {statistics.mean(dura):4.0f} s · "
              f"golpe mayor {max(x[2] for x in p) * 100:.0f}% · {len(p)} peleas" + (f" · {media / antes[0]:.2f} veces el anterior" if antes else ""))
        if antes and (media < antes[0] * 1.1 or statistics.mean(dura) < antes[1]):
            mal.append(jefe)
        antes = media, statistics.mean(dura)
    if mal and len(jefes) == len(todos):
        sys.exit(f"Le falta dificultad a: {', '.join(mal)}")


if __name__ == "__main__":
    main()
