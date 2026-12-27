#!/usr/bin/env python3
"""¿Alguna reliquia le gana a todas? Un torneo de robots en la zona roja: todas contra todas, muchos duelos de cada pareja.

    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias                      # todas, 8 duelos por pareja
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 16 Arco Fuego        # sólo las parejas de esas dos
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 8 categoria=9        # en su forma final
    python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 2 nivel=50 categoria=7 nivel2=10 categoria2=2 reliquia2=10 rework2=0
                                                                                  # qué puede hacer alguien nuevo contra un veterano
Pelean como por internet, con 0.1 segundos de ida y vuelta (`ping=0` = en la misma casa): sin ese retraso, lo que se lanza de lejos parece
mejor de lo que es. Con «matriz» además enseña cada pareja: qué parte de los duelos le gana la del renglón a la de la columna.

Corre `pruebas/duelos.luau` del juego: dos robots iguales en nivel y categoría, cada uno con una sola reliquia. Los robots atinan,
esquivan la mitad y no se cansan: sirve para comparar unas con otras, no para saber cuánto dura una pelea entre personas.
La segunda tabla dice de cada ataque a cuántos les atina y cuánto quita cada vez que se usa («de cerca» es el golpe con el arma del poder).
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
    if not any(d.startswith("ping=") for d in datos):
        datos.append("ping=0.1")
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
                 "--dato", f"veces={veces}", "--dato", f"semilla={n + 1}", "--todo"]
        for d in datos:
            orden += ["--dato", d]
        r = subprocess.run(orden, capture_output=True, text=True)
        salio = re.findall(r"DUELO (\w+) (\w+) (\d) (\S+) (\S+)", r.stdout)
        if len(salio) < veces * len(tandas[n]):
            print(f"Una tanda no terminó: {tandas[n]}\n{r.stdout[-1500:]}{r.stderr[-500:]}", file=sys.stderr)
        return salio, re.findall(r"ATAQUE (\w+) (\w+) (\d+) (\d+) (\d+)", r.stdout)

    gana: dict[tuple[str, str], list[float]] = {}
    dura: dict[str, list[float]] = {f: [] for f in todas}
    ataques: dict[tuple[str, str], list[int]] = {}
    with ThreadPoolExecutor(4) as grupo:
        for salio, usos in grupo.map(correr, range(len(tandas))):
            for f, cual, *numeros in usos:
                x = ataques.setdefault((f, cual), [0, 0, 0])
                for i, v in enumerate(numeros):
                    x[i] += int(v)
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

    nombres = {"1": "básico", "1c": "de cerca", "2": "segundo", "3": "tercero", "4": "cuarto"}
    print(f"\n{'':10}" + "".join(f"{n:>16}" for n in nombres.values()) + f"{'remates':>9}   (a cuántos les atina · cuánto quita por uso)")
    for f in sorted((f for f in todas if dura[f]), key=lambda f: -parte(f, todas)[0]):
        linea = f"{f:10}"
        for cual in nombres:
            usos, atino, quito = ataques.get((f, cual), [0, 0, 0])
            linea += f"{100 * atino / usos:8.0f}% ·{quito / usos:5.1f}" if usos else f"{'':16}"
        quita = sum(x[2] for (g, _), x in ataques.items() if g == f)
        print(linea + f"{100 * ataques.get((f, 'r'), [0, 0, 0])[2] / max(quita, 1):8.0f}%")
    if "matriz" in resto:
        print(f"\n{'':10}" + "".join(f"{g[:5]:>6}" for g in todas))
        for f in todas:
            print(f"{f:10}" + "".join(f"{parte(f, [g])[0]:6.0f}" if (f, g) in gana else f"{'·':>6}" for g in todas))
    if mal:
        sys.exit("Fuera de lugar: " + ", ".join(mal))


if __name__ == "__main__":
    main()
