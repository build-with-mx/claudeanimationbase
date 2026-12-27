#!/usr/bin/env python3
"""¿Alguna reliquia le gana a todas? Un torneo de robots en la zona roja: todas contra todas, muchos duelos de cada pareja.

    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias                      # todas, 8 duelos por pareja
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 16 Arco Fuego        # sólo las parejas de esas dos
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 8 categoria=9        # en su forma final
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 2 nivel=50 categoria=7 nivel2=10 categoria2=2 reliquia2=10 rework2=0
                                                                                  # qué puede hacer alguien nuevo contra un veterano

Corre `pruebas/duelos.luau` del juego: dos robots iguales en nivel y categoría, cada uno con una sola reliquia. Los robots atinan,
esquivan la mitad y no se cansan: sirve para comparar unas con otras, no para saber cuánto dura una pelea entre personas.
Termina con error si alguna gana menos de 35% o más de 65% de sus duelos.
"""
import random
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from itertools import combinations
from pathlib import Path

AQUI = Path(__file__).resolve().parent
POR_PROCESO = 4  # parejas por proceso: más no cabe en el límite de tiempo del simulador


def main() -> None:
    juego, resto = sys.argv[1], sys.argv[2:]
    veces = next((int(a) for a in resto if a.isdigit()), 8)
    datos = [a for a in resto if "=" in a]
    texto = (Path(juego) / "src/shared/Habilidades.luau").read_text("utf-8")
    todas = re.findall(r'"(\w+)"', re.search(r"Habilidades\.Orden.*?= \{(.*?)\}", texto, re.S)[1])
    tipo = {f: re.search(rf"\n\t{f} = \{{.*?tipo = \"(\w+)\"", texto, re.S)[1] for f in todas}
    pedidas = [a for a in resto if a in todas]
    parejas = [p for p in combinations(todas, 2) if not pedidas or set(p) & set(pedidas)]
    desiguales = any(re.match(r"\w+2=", d) for d in datos)
    random.Random(7).shuffle(parejas)  # que a cada proceso le toque de todo un poco
    tandas = [parejas[i:i + POR_PROCESO] for i in range(0, len(parejas), POR_PROCESO)]

    def correr(n: int):
        orden = [sys.executable, str(AQUI / "simular.py"), juego, "duelos", "--dato", "parejas=" + "+".join("-".join(p) for p in tandas[n]),
                 "--dato", f"veces={veces}", "--dato", f"semilla={n + 1}"]
        for d in datos:
            orden += ["--dato", d]
        r = subprocess.run(orden, capture_output=True, text=True)
        salio = re.findall(r"DUELO (\w+) (\w+) (\d) (\S+) (\S+)", r.stdout)
        if len(salio) < veces * len(tandas[n]):
            print(f"Una tanda no terminó: {tandas[n]}\n{r.stdout[-1500:]}{r.stderr[-500:]}", file=sys.stderr)
        return salio

    gana: dict[tuple[str, str], list[float]] = {}
    dura: dict[str, list[float]] = {f: [] for f in todas}
    with ThreadPoolExecutor(4) as grupo:
        for salio in grupo.map(correr, range(len(tandas))):
            for a, b, quien, segundos, _ in salio:
                de_a = {"1": 1.0, "2": 0.0}.get(quien, 0.5)
                gana.setdefault((a, b), []).append(de_a)
                gana.setdefault((b, a), []).append(1 - de_a)
                dura[a].append(float(segundos))
                dura[b].append(float(segundos))

    if desiguales:
        segundo = [1 - n for p in parejas for n in gana.get(p, [])]
        segundos = sum(map(sum, dura.values())) / 2 / len(segundo)
        print(f"El segundo ganó {100 * sum(segundo) / len(segundo):.0f}% de {len(segundo)} duelos; duran {segundos:.0f} s")
        return

    def parte(f: str, contra) -> tuple[float, int]:
        x = [n for g in contra if g != f for n in gana.get((f, g), [])]
        return (100 * sum(x) / len(x) if x else float("nan")), len(x)

    print(f"{'':10}{'ganó':>6}{'':8}{'vs armas':>10}{'vs poderes':>12}{'dura':>7}   le va mejor / peor contra")
    mal = []
    for f in sorted((f for f in todas if dura[f]), key=lambda f: -parte(f, todas)[0]):
        total, n = parte(f, todas)
        margen = 100 / n ** 0.5  # casi siempre el valor de verdad está adentro
        cada = sorted((g for g in todas if (f, g) in gana), key=lambda g: -parte(f, [g])[0])
        extremos = " ".join(f"{g} {parte(f, [g])[0]:.0f}" for g in cada[:2]) + " / " + " ".join(f"{g} {parte(f, [g])[0]:.0f}" for g in cada[-2:])
        print(f"{f:10}{total:5.0f}% ±{margen:3.0f}  {parte(f, [g for g in todas if tipo[g] == 'arma'])[0]:9.0f}%"
              f"{parte(f, [g for g in todas if tipo[g] == 'poder'])[0]:11.0f}%{sum(dura[f]) / len(dura[f]):6.0f} s   {extremos}")
        if not 35 <= total <= 65 and not pedidas:
            mal.append(f"{f} ({total:.0f}%)")
    if mal:
        sys.exit("Fuera de lugar: " + ", ".join(mal))


if __name__ == "__main__":
    main()
