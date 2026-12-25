# -*- coding: utf-8 -*-
"""Tonadas cortas, sin bucle: Victoria, Reliquia, Nivel y Caida.  Uso:  python tonadas.py [nombre]"""
import sys
from taller_musica import *


def _orquesta(p):
    p.grupo("metales", nivel=-17.0, sala=0.3, pa=80, eq=[(2600, 2.0, 2.0)])
    p.grupo("cuerdas", nivel=-20.0, sala=0.32, pa=100)
    p.grupo("coro", nivel=-21.0, sala=0.5, pa=150)
    p.grupo("brillo", nivel=-20.0, sala=0.4, pa=150)
    p.grupo("canto", nivel=-18.0, sala=0.4, pa=200)
    p.grupo("golpes", nivel=-19.0, sala=0.2)
    p.grupo("kit", nivel=-23.0, sala=0.25, pa=150)
    return dict(
        tpt=p.pista("trompetas", 56, "metales", pan=0.2), cor=p.pista("cornos", 60, "metales", pan=-0.3),
        tbn=p.pista("trombones", 57, "metales", pan=0.3), vln=p.pista("violines", 48, "cuerdas", pan=-0.3),
        trem=p.pista("trémolo", 44, "cuerdas"), bajo=p.pista("bajos", 48, "cuerdas", pan=0.2),
        coro=p.pista("coro", 52, "coro"), arpa=p.pista("arpa", 46, "brillo", pan=-0.3),
        glock=p.pista("campanitas", 9, "brillo", pan=0.3), oca=p.pista("ocarina", 79, "canto"),
        timb=p.pista("timbales", 47, "golpes"), kit=p.pista("platos", 48, "kit", kit=True))


def victoria():
    """Venciste a un jefe: la cabeza de la melodía del juego, ahora en mayor, y un final que se abre."""
    p = Pieza("Victoria", 132, "Mi mayor", "", objetivo=-14.0, sala=2.4, cola=2.0, semilla=5)
    o = _orquesta(p)
    p.melodia = o["vln"]
    E = [4, 6, 8, 9, 11, 1, 3]
    o["arpa"].gliss(0, 0.95, n("si3"), n("si5"), E, v0=50, v1=96)
    o["timb"].redoble(0, 1, n("si2"), 50, 110, paso=0.125)
    tema = "mi5:.5 fa#5:.5 sol#5:1 si5:2 | do6:1.5 mi6:.5 re6:2 | mi6:4"
    o["tpt"].frase(1, "mi5:.5 fa#5:.5 sol#5:1 si5:2 | do6:1.5 do6:.5 re6:2 | si5:4", vel=104, lig=0.02, vib=0, arco=6)
    o["cor"].frase(1, tema, vel=98, tr=-12, lig=0.02, vib=0, arco=6)
    o["vln"].frase(1, tema, vel=92, lig=0.06, vib=0, arco=6)
    for (t, d, ac, b) in [(1, 4, "mi4+sol#4+si4", "mi2"), (5, 2, "mi4+sol4+do5", "do2"), (7, 2, "fa#4+la4+re5", "re2"),
                          (9, 4, "sol#4+si4+mi5", "mi2")]:
        o["tbn"].tenido(t, d, [n(x) - 12 for x in ac.split("+")], vel=96, v0=96, v1=118)
        o["coro"].tenido(t, d, ac, vel=92, v0=90, v1=120)
        o["bajo"].tenido(t, d, [n(b), n(b) + 12], vel=96, v0=100, v1=118)
        o["timb"].pon(t, 1, n(b) + 12, 104)
        p.acorde(t, [n(x) % 12 for x in ac.split("+")])
    o["timb"].redoble(8, 9, n("mi3"), 60, 116, paso=0.125)
    o["kit"].pon(1, 3, 57, 96)
    o["kit"].pon(9, 5, 57, 112)
    o["kit"].pon(9, 5, 59, 100)
    o["glock"].frase(9, "mi6:.25 sol#6 si6 mi7 si6 sol#6 mi7:2", vel=84, lig=1.0, exp=False, vib=0)
    o["arpa"].gliss(8.2, 9, n("mi3"), n("mi6"), E, v0=60, v1=100)
    p.termina(13.0)


def reliquia():
    """Abriste un cofre: suspenso que sube... ¡tará!"""
    p = Pieza("Reliquia", 144, "Mi mayor", "", objetivo=-14.0, sala=2.2, cola=1.3, semilla=6)
    o = _orquesta(p)
    p.melodia = o["vln"]
    o["trem"].tenido(0, 2.9, "la3+re#4+sol4", vel=80, v0=40, v1=127)
    o["arpa"].frase(0, "la3:.25 re#4 sol4 la4 re#5 sol5 la5 re#6 sol6 la6:.5", vel=70, lig=1.0, exp=False, vib=0, crece=24)
    o["timb"].redoble(1.5, 3, n("si2"), 40, 112, paso=0.125)
    o["kit"].redoble(1.5, 3, 59, 20, 84, paso=0.125)
    for (pista, tr, v) in [(o["cor"], -12, 100), (o["vln"], 0, 96), (o["glock"], 12, 88)]:
        pista.frase(3, "si5:.5^ mi6:2.5!", vel=v, tr=tr, lig=0.0, vib=0, exp=False)
    o["tpt"].frase(3, "fa#5+si5:.5^ sol#5+si5:2.5!", vel=106, lig=0.0, vib=0, exp=False)
    o["tbn"].frase(3, "fa#3+si3+re#4:.5^ sol#3+si3+mi4:2.5", vel=100, lig=0, vib=0)
    o["coro"].tenido(3.5, 2.5, "sol#4+si4+mi5", vel=96, v0=100, v1=124)
    o["bajo"].frase(3, "si2:.5^ mi2+mi3:2.5", vel=100, lig=0, vib=0)
    o["kit"].pon(3.5, 4, 57, 108)
    o["timb"].pon(3.5, 2, n("mi3"), 108)
    o["glock"].frase(3.5, "mi6:.25 sol#6 si6 mi7:1.5", vel=86, lig=1.0, exp=False, vib=0)
    p.termina(6.0)


def nivel():
    """Subiste de nivel: un destello."""
    p = Pieza("Nivel", 150, "Mi mayor", "", objetivo=-14.0, sala=1.8, cola=0.75, semilla=7)
    o = _orquesta(p)
    p.melodia = o["oca"]
    for (pista, tr, v) in [(o["arpa"], 0, 92), (o["glock"], 12, 84)]:
        pista.frase(0, "mi5:.25 sol#5 si5 mi6:.5 sol#6:1.5", vel=v, tr=tr, lig=0.3, exp=False, vib=0, crece=10)
    o["oca"].frase(0, "mi5:.25 sol#5 si5 mi6:2", vel=96, lig=0.3, exp=False, vib=0, crece=10)
    o["vln"].tenido(0.75, 1.75, "sol#4+si4+mi5", vel=84, v0=100, v1=120)
    o["cor"].tenido(0.75, 1.75, "mi4+sol#4", vel=84, v0=100, v1=116)
    o["bajo"].tenido(0.75, 1.75, "mi2+mi3", vel=90, v0=100, v1=116)
    o["kit"].pon(0.75, 2, 81, 84)
    p.termina(2.6)


def caida():
    """Moriste: baja triste, pero la última nota mira hacia arriba (acorde de Re: ganas de volver)."""
    p = Pieza("Caida", 92, "Mi dórico", "", objetivo=-15.0, sala=3.0, cola=1.0, semilla=8)
    o = _orquesta(p)
    p.grupos["canto"]["nivel"] = -17.0
    p.melodia = o["oca"]
    o["oca"].frase(0, "si5:.5 la5:.5 sol5:1 mi5:1 fa#5:1.4", vel=88, vib=50, arco=6)
    o["glock"].frase(0, "si5:.5 la5:.5 sol5:1 mi5:1 fa#5:1.4", vel=54, tr=12, lig=1.0, exp=False, vib=0)
    o["arpa"].rasgueo(0, "mi3+si3+mi4+sol4", 2, vel=72, sep=0.07)
    o["arpa"].rasgueo(2, "do3+sol3+mi4", 1, vel=66, sep=0.07)
    o["arpa"].rasgueo(3, "re3+la3+re4+fa#4+la4", 2, vel=70, sep=0.09)
    o["vln"].tenido(0, 2, "si3+mi4+sol4", vel=60, v0=90, v1=104)
    o["vln"].tenido(2, 1, "do4+mi4+sol4", vel=60, v0=100, v1=90)
    o["vln"].tenido(3, 1.5, "re4+fa#4+la4", vel=62, v0=90, v1=112, v2=70)
    o["bajo"].frase(0, "mi2+mi3:2 do2+do3:1 re2+re3:1.5", vel=74, lig=0.05, vib=0)
    o["timb"].pon(0, 2, n("mi3"), 70)
    for (t, cl) in [(0, [4, 7, 11]), (2, [0, 4, 7]), (3, [2, 6, 9])]:
        p.acorde(t, cl)
    p.termina(4.5)


TEMAS = {"Victoria": victoria, "Reliquia": reliquia, "Nivel": nivel, "Caida": caida}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
