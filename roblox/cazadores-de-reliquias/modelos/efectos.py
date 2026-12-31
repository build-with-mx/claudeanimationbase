# Biblioteca de efectos de luz (partículas, sellos de piso y cintas).
# Uso:  python -I efectos.py            -> pinta todo y hace las hojas
#       python -I efectos.py FxAro ...  -> sólo esas (y su hoja de revisión)
#       python -I efectos.py --hojas    -> sólo rehace las hojas de lo ya pintado
# Sale a imagenes/Fx*.png, imagenes/efectos.json y hojas imagenes/Fx_rev_*.jpg
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import efectos_base as B  # noqa: E402
import efectos_t1  # noqa: E402,F401
for _m in ("efectos_t2", "efectos_t3", "efectos_t4", "efectos_t5", "efectos_t6", "efectos_px", "efectos_t7", "efectos_dagas", "efectos_marea", "efectos_punos", "efectos_jungla", "efectos_cadenas", "efectos_tiempo", "efectos_tridente", "efectos_serpiente"):
    try:
        __import__(_m)
    except ImportError:
        pass


def pinta(nombre):
    t = time.time()
    r = B.REG[nombre]
    B.AHORA.update(grano=B.GRANO_DE.get(nombre, 4 if nombre.startswith("FxSello") else B.GRANO[r["tipo"]]), impar=False)
    g, a = r["fn"]()
    B.guarda(nombre, g, a)
    print("%-18s %dx%d  %.1fs" % (nombre, g.shape[1], g.shape[0], time.time() - t))


def hojas(nombres):
    """Agrupa: cintas juntas (4 por hoja), lo demás de 3 en 3."""
    cintas = [n for n in nombres if B.REG[n]["tipo"] == "cinta"]
    otras = [n for n in nombres if B.REG[n]["tipo"] != "cinta"]
    for i in range(0, len(cintas), 4):
        print("hoja", B.hoja(cintas[i:i + 4]))
    for i in range(0, len(otras), 3):
        print("hoja", B.hoja(otras[i:i + 3]))


def main(args):
    solo_hojas = "--hojas" in args
    nombres = [a for a in args if not a.startswith("--")] or list(B.REG)
    for n in nombres:
        if n not in B.REG:
            sys.exit("no existe: " + n)
    if not solo_hojas:
        for n in nombres:
            pinta(n)
        B.escribe_json()
    hojas([n for n in nombres if os.path.exists(os.path.join(B.SAL, n + ".png"))])


if __name__ == "__main__":
    main(sys.argv[1:])
