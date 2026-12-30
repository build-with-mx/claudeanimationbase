# -*- coding: utf-8 -*-
"""Temas de las zonas que quedan aparte: Nieve (El Valle del Coloso Dormido).
Uso:  python temas_zonas.py Nieve   (o todos)"""
import sys
from taller_musica import *
from temas_mundo import CANTO, CONTRA


# =====================================================================================
#  NIEVE — el valle del coloso que duerme en el hielo (Si menor, 72 ppm): frío, quieto y enorme
# =====================================================================================
def nieve():
    from jefes_comun import Armonia
    p = Pieza("Nieve", 72, "Si menor", "Una canción de cuna de celesta sobre la nieve; la flauta le contesta, un metal grave respira "
              "como el coloso y, al final, la melodía del juego sale entre la aurora",
              objetivo=-15.5, sala=3.4, semilla=61, cola=4.0)
    p.grupo("celesta", nivel=-18.5, sala=0.46, pa=300, eq=[(3600, 3.0, 1.5)])
    p.grupo("brillo", nivel=-28.0, sala=0.6, pa=500, eq=[(5000, 3.0, 2.0)])
    p.grupo("canto", nivel=-19.0, sala=0.42, pa=220)
    p.grupo("arpa", nivel=-25.0, sala=0.36, pa=80)
    p.grupo("cuerdas", nivel=-25.5, sala=0.40, pa=100, pb=8500)
    p.grupo("violines", nivel=-24.5, sala=0.42, pa=180)
    p.grupo("coro", nivel=-28.0, sala=0.62, pa=170, pb=8000)
    p.grupo("aliento", nivel=-25.0, sala=0.34, pa=45, pb=2600, eq=[(230, 3.0, 1.2)])
    p.grupo("bajo", nivel=-26.0, sala=0.14, pb=3500, eq=[(220, 3.0, 1.2)])
    p.grupo("tambor", nivel=-32.0, sala=0.30, pa=45)
    cel = p.pista("celesta", 8, "celesta", pan=-0.06)
    onda = p.pista("celesta que ondula", 8, "arpa", pan=0.25, vol=80)
    caja = p.pista("caja de música", 10, "brillo", pan=0.3)
    cris = p.pista("cristal", 98, "brillo", pan=-0.35, vol=78)
    fla = p.pista("flauta", 73, "canto", pan=0.08)
    ing = p.pista("corno inglés", 69, "canto", pan=-0.2, vol=70)
    oca = p.pista("ocarina", 79, "canto", pan=0.0)
    arpa = p.pista("arpa", 46, "arpa", pan=-0.28)
    cue = p.pista("cuerdas lentas", 49, "cuerdas", pan=0.1)
    trem = p.pista("trémolo", 44, "cuerdas", pan=-0.2, vol=76)
    vio = p.pista("violines", 48, "violines", pan=-0.25)
    cor = p.pista("corno", 60, "violines", pan=0.3, vol=76)
    coro = p.pista("coro ah", 52, "coro", pan=0.0)
    coro2 = p.pista("coro oh", 53, "coro", pan=0.1)
    tbn = p.pista("trombones", 57, "aliento", pan=0.2)
    tuba = p.pista("tuba", 58, "aliento", pan=-0.1)
    corg = p.pista("cornos graves", 60, "aliento", pan=-0.25)
    chelo = p.pista("chelos", 42, "bajo", pan=0.2)
    cb = p.pista("contrabajos", 43, "bajo", pan=0.1)
    timb = p.pista("timbales", 47, "tambor", pan=-0.2)
    pecho = p.pista("latido", 116, "tambor", pan=0.0, fijo=True)
    p.aire = 5.0                                          # que brille como el hielo
    p.melodia = cel
    p.cantos = [fla, oca]

    H = Armonia(p, {
        "Sim": ([11, 2, 6], "si1", "si2 fa#3 si3 re4 fa#4", "fa#3+si3+re4"),
        "Sim9": ([11, 2, 6, 1], "si1", "si2 fa#3 do#4 re4 fa#4", "fa#3+do#4+re4"),
        "Sol7": ([7, 11, 2, 6, 1], "sol1", "sol2 re3 si3 re4 fa#4", "si3+re4+fa#4"),
        "Re": ([2, 6, 9], "re2", "re3 la3 re4 fa#4 la4", "la3+re4+fa#4"),
        "La": ([9, 1, 4], "la1", "la2 mi3 la3 do#4 mi4", "la3+do#4+mi4"),
        "La4": ([9, 2, 4], "la1", "la2 mi3 la3 re4 mi4", "la3+re4+mi4"),
        "Mim9": ([4, 7, 11, 2, 6], "mi2", "mi3 si3 re4 fa#4 sol4", "si3+re4+sol4"),
        "Fa#m": ([6, 9, 1], "fa#1", "fa#2 do#3 la3 do#4 fa#4", "la3+do#4+fa#4"),
        "Fa#m7": ([6, 9, 1, 4], "fa#1", "fa#2 do#3 la3 do#4 mi4", "la3+do#4+mi4"),
        "Re/Fa#": ([2, 6, 9], "fa#1", "fa#2 re3 la3 re4 fa#4", "la3+re4+fa#4"),
        "La/Do#": ([9, 1, 4], "do#2", "do#3 la3 do#4 mi4 la4", "la3+do#4+mi4"),
        "Mi": ([4, 8, 11], "mi2", "mi3 si3 mi4 sol#4 si4", "si3+mi4+sol#4"),
        "Do7": ([0, 4, 7, 11], "do2", "do3 sol3 si3 mi4 sol4", "si3+mi4+sol4"),
        "Fa#4": ([6, 11, 1], "fa#1", "fa#2 do#3 fa#3 si3 do#4", "fa#3+si3+do#4"),
        "Fa#": ([6, 10, 1], "fa#1", "fa#2 do#3 fa#3 la#3 do#4", "fa#3+la#3+do#4")})

    # la canción de cuna: cae despacio, como un copo, y se queda a medias
    NANA = ("fa#6:1.5 mi6:.5 re6:1 si5:1 | do#6:1 re6:1 si5:2 | la5:1 re6:1 fa#6:1.5 mi6:.5 | mi6:3 -:1 | "
            "fa#6:1.5 sol6:.5 fa#6:1 re6:1 | mi6:1 fa#6:1 si5:2 | re6:1 do#6:1 si5:1 fa#5:1 | do#6:3 -:1")
    RESPONDE = ("fa#5:2 si4:1 re5:1 | do#5:1.5 mi5:.5 la4:2 | do#5:1 mi5:1 la5:1.5 fa#5:.5 | fa#5:3 re5:1 | "
                "si5:1.5 fa#5:.5 la5:1 sol5:1 | mi5:2 la5:1 do#6:1 | re6:1.5 la5:.5 fa#5:1 mi5:1 | sol5:1 re5:1 si4:2")

    def colchon(t, t1, vel=54, v0=64, v1=96, tr=0):
        for (a0, z0, a) in H.cambios(t, t1):
            cue.tenido(a0, z0 - a0 + 0.12, a["ac"], vel=vel, v0=v0, v1=v1, v2=v0 + 6, tr=tr)

    def voces(pista, t, t1, vel=54, v0=52, v1=98):
        for (a0, z0, a) in H.cambios(t, t1):
            pista.tenido(a0, z0 - a0 + 0.1, [q + 12 for q in a["ac"]], vel=vel, v0=v0, v1=v1, v2=v0)

    def hondo(t, t1, vel=58):
        for (a0, z0, a) in H.cambios(t, t1):
            r = a["r"] if a["r"] >= 28 else a["r"] + 12
            cb.tenido(a0, z0 - a0 + 0.05, [r], vel=vel, v0=74, v1=100, v2=76)
            chelo.tenido(a0, z0 - a0 + 0.05, [r + 12], vel=vel - 4, v0=74, v1=100, v2=76)

    def gotas(t, t1, vel=56, paso=0.5, forma=(0, 1, 2, 4, 3, 2, 4, 1)):
        """El arpa gotea: las notas del acorde, de abajo arriba, con huecos."""
        k = int(round((t1 - t) / paso))
        for i in range(k):
            q = i % len(forma)
            if q in (3, 6) and (i // len(forma)) % 2 == 0:
                continue
            a = H.en(t + i * paso)
            arpa.pon(t + i * paso, 2.2, a["ns"][forma[q]] + (12 if q >= 4 else 0), vel + (8 if q == 0 else 0) - (6 if q % 2 else 0))

    def respira(t, fuerte=70):
        """El coloso: cuatro compases; dos toma aire y dos lo suelta."""
        a0, a1 = H.en(t), H.en(t + 8)
        for (pista, tr, v) in ((tuba, 0, 0), (tbn, 12, -6)):
            r = a0["r"] + tr
            pista.pon(t + 0.5, 7.4, r if r >= 30 else r + 12, fuerte + v)
            r = a1["r"] + tr
            pista.pon(t + 8, 7.0, r if r >= 30 else r + 12, fuerte + v - 6)
            pista.rampa(t + 0.5, t + 7.0, 11, 26, 118, curva=1.4)
            pista.rampa(t + 7.0, t + 8.0, 11, 118, 84)
            pista.rampa(t + 8.0, t + 15.0, 11, 96, 24, curva=0.8)

    def late(t, compases, vel=64):
        """Su corazón: dos golpes muy hondos, uno cada dos compases."""
        for c in range(0, compases, 2):
            pecho.pon(t + 4 * c, 1.5, 43, vel, humano=False)
            pecho.pon(t + 4 * c + 0.75, 1.5, 41, vel - 14, humano=False)

    # ------------------------------------------------ entra: sólo nieve
    p.marca(0, "entra")
    H.pon(0, "Sim9:4 Sol7:4")
    colchon(0, 8, vel=48, v0=36, v1=88)
    arpa.rasgueo(0, "si2+fa#3+do#4+re4+fa#4", 4, vel=58, sep=0.14)
    arpa.rasgueo(4, "sol2+re3+si3+re4+fa#4", 4, vel=54, sep=0.14)
    caja.frase(1.5, "do#6:.5 fa#6 si6:1.5", vel=58, lig=1.2, exp=False, vib=0)
    caja.frase(5.5, "si6:.5 fa#6 re6:1.5", vel=54, lig=1.2, exp=False, vib=0)
    cris.tenido(0, 8.2, "fa#5+si5", vel=44, v0=40, v1=90, v2=60)

    # ------------------------------------------------ A: la celesta canta la canción de cuna
    a = 8.0
    p.marca(a, "cuna")
    H.pon(a, "Sim:4 Sol7:4 Re:4 La:4 Sim:4 Mim9:4 Sol7:4 Fa#m7:4")
    cel.frase(a, NANA, vel=84, arco=10, lig=0.7, exp=False, vib=0)
    arpa.frase(a, NANA, vel=44, arco=6, lig=0.7, exp=False, vib=0, tr=-12)
    colchon(a, a + 32, vel=48, v0=54, v1=84)
    for (a0, z0, x) in H.cambios(a, a + 32):
        arpa.rasgueo(a0, x["ns"][:4], 3.6, vel=56, sep=0.11)
    for t in (a + 14.5, a + 30.5):
        caja.frase(t, "do#6:.5 mi6 la6:1", vel=60, lig=1.2, exp=False, vib=0)
    respira(a + 16, fuerte=58)

    # ------------------------------------------------ B: la flauta le contesta; las cuerdas se abren
    b = a + 32
    p.marca(b, "responde")
    H.pon(b, "Sol7:4 La:4 Fa#m:4 Sim:4 Sol7:4 La:4 Re/Fa#:4 Mim9:4")
    fla.frase(b, RESPONDE, vel=84, arco=12, vib=46, lig=0.06)
    ing.frase(b + 16, "re5:3 si4:1 | do#5:2 mi5:2 | la4:2 re5:1 do#5:1 | si4:3 -:1", vel=62, arco=8, vib=30, lig=0.08)
    gotas(b, b + 32, vel=54)
    colchon(b, b + 32, vel=54, v0=66, v1=100)
    hondo(b, b + 32)
    voces(coro2, b + 16, b + 32, vel=50, v0=46, v1=92)
    cel.frase(b + 6, "mi6:.5 la6 do#7:1", vel=62, lig=1.0, exp=False, vib=0)
    cel.frase(b + 14, "re6:.5 fa#6 si6:1", vel=62, lig=1.0, exp=False, vib=0)
    cel.frase(b + 22, "do#6:.5 mi6 la6:1", vel=62, lig=1.0, exp=False, vib=0)
    cel.frase(b + 29, "si6:.5 fa#6 mi6 re6 si5:1", vel=62, lig=1.0, exp=False, vib=0)

    # ------------------------------------------------ C: el coloso respira
    c = b + 32
    p.marca(c, "coloso")
    H.pon(c, "Sim:4 Do7:4 Sim:4 Sol7:4 Mim9:4 Fa#4:2 Fa#:2")
    corg.frase(c, "si2:2 fa#3:2 | sol3:3 mi3:1 | fa#3:4 | re3:2 si2:2 | mi3:2 sol3:2 | fa#3:4", vel=80, arco=14, vib=0, lig=0.1)
    tbn.frase(c, "si2:2 fa#3:2 | sol3:3 mi3:1 | fa#3:4 | re3:2 si2:2 | mi3:2 sol3:2 | fa#3:4", vel=70, arco=14, vib=0, lig=0.1)
    for (a0, z0, x) in H.cambios(c, c + 24):
        r = x["r"] if x["r"] >= 30 else x["r"] + 12
        tuba.tenido(a0, z0 - a0 + 0.05, [r], vel=74, v0=70, v1=112, v2=70)
    hondo(c, c + 24, vel=62)
    trem.tenido(c, 8.1, "fa#4+si4", vel=48, v0=40, v1=92, v2=60)
    trem.tenido(c + 8, 8.1, "fa#4+si4+re5", vel=50, v0=46, v1=98, v2=64)
    trem.tenido(c + 16, 4.1, "sol4+si4+mi5", vel=54, v0=60, v1=104)
    trem.tenido(c + 20, 4.0, "fa#4+do#5", vel=56, v0=84, v1=118, v2=60)
    voces(coro, c, c + 24, vel=54, v0=44, v1=100)
    late(c, 6, vel=74)
    timb.redoble(c + 20, c + 24, n("fa#2"), 24, 62, paso=0.125)
    # carámbanos: gotas sueltas, arriba de todo
    for t, q in ((c + 1, "fa#6:.5 si6:1"), (c + 5.5, "sol6:.5 do7:1"), (c + 9, "re7:.5 si6:1"), (c + 13.5, "fa#6:.5 re7:1"),
                 (c + 17, "si6:.5 sol6:1"), (c + 21, "do#7:.5 si6 la#6:1.5")):
        cel.frase(t, q, vel=66, lig=1.2, exp=False, vib=0)
    arpa.gliss(c + 22.4, c + 24, n("fa#3"), n("fa#6"), [6, 8, 10, 11, 1, 3, 4], v0=36, v1=66)

    # ------------------------------------------------ D: la melodía del juego sale entre la aurora
    d = c + 24
    p.marca(d, "aurora")
    H.pon(d, "Sim:4 La:4 Sim:4 Mi:4 Fa#m:2 La/Do#:2 Re:2 Mi:2 Fa#m:2 La:2 Sim:4")
    oca.frase(d, CANTO, vel=84, tr=-5, arco=12, vib=48)
    fla.frase(d + 16, "re6:1 do#6:.5 si5:.5 la5:1 fa#5:1 | sol5:1.5 si5:.5 la5:2 | si5:1.5 la5:.5 fa#5:1 re5:1 | mi5:3 -:1",
              vel=70, tr=7, arco=8, vib=34)
    vio.frase(d, CANTO, vel=70, tr=-5, arco=12, vib=0, lig=0.12)
    cor.frase(d, CONTRA, vel=60, tr=-5, arco=8, vib=0, lig=0.1)
    gotas(d, d + 32, vel=58, forma=(0, 2, 3, 4, 3, 2, 4, 2))
    colchon(d, d + 32, vel=58, v0=74, v1=106)
    voces(coro, d, d + 32, vel=56, v0=60, v1=106)
    hondo(d, d + 32, vel=62)
    for i in range(16):                                   # la aurora: la celesta ondula muy arriba
        x = H.en(d + 2 * i)
        for k, q in enumerate((2, 3, 4, 3)):
            onda.pon(d + 2 * i + 0.5 * k, 1.2, x["ns"][q] + 24, 50 + (4 if k == 2 else 0))
    late(d, 8, vel=60)
    cris.tenido(d, 16, "si5+fa#6", vel=44, v0=50, v1=96)
    cris.tenido(d + 16, 16, "la5+fa#6", vel=44, v0=96, v1=50)

    # ------------------------------------------------ vuelta: otra vez sólo nieve
    e = d + 32
    p.marca(e, "vuelta")
    H.pon(e, "Sol7:4 La4:4")
    colchon(e, e + 8, vel=50, v0=70, v1=56)
    cel.frase(e, "fa#6:1 re6:1 do#6:1 si5:1 | mi6:1.5 re6:.5 la5:2", vel=70, lig=1.0, exp=False, vib=0)
    arpa.rasgueo(e, "sol2+re3+si3+re4+fa#4", 4, vel=58, sep=0.14)
    arpa.rasgueo(e + 4, "la2+mi3+la3+re4+mi4", 4, vel=52, sep=0.14)
    caja.frase(e + 6, "re6:.5 mi6 la6:1", vel=52, lig=1.2, exp=False, vib=0)

    f = e + 8
    p.marca(f, "repite")
    bucle = p.repite(a, f, 8.0)
    p.termina(f + 8.0, bucle=bucle)
    return p


TEMAS = {"Nieve": nieve}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
