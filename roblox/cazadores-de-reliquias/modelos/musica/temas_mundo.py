# -*- coding: utf-8 -*-
"""Temas del mundo: Refugio (la canción del juego), Ruinas y Roja.
Uso:  python temas_mundo.py Refugio   (o Ruinas, Roja, todos)"""
import sys
from taller_musica import *

# La melodía del juego (Mi dórico).  Ocho compases: pregunta, respuesta que sube al do#,
# cima en el re agudo y bajada con cadencia Re -> Mi menor.
CANTO = ("mi5:1.5 fa#5:.5 sol5:1 si5:1 | la5:1.5 sol5:.5 fa#5:2 | "
         "mi5:1.5 fa#5:.5 sol5:1 si5:1 | do#6:1.5 si5:.5 la5:2 | "
         "re6:1 do#6:.5 si5:.5 la5:1 fa#5:1 | sol5:1.5 si5:.5 la5:2 | "
         "si5:1.5 la5:.5 fa#5:1 re5:1 | mi5:3 -:1")
# Segunda vuelta: no cierra, deja la puerta abierta al puente
CANTO_ABRE = ("mi5:1.5 fa#5:.5 sol5:1 si5:1 | la5:1.5 sol5:.5 fa#5:2 | "
              "mi5:1.5 fa#5:.5 sol5:1 si5:1 | do#6:1.5 si5:.5 la5:2 | "
              "re6:1 do#6:.5 si5:.5 la5:1 fa#5:1 | sol5:1.5 si5:.5 la5:2 | "
              "si5:1.5 la5:.5 fa#5:1 la5:1 | fa#5:3 mi5:.5 fa#5:.5")
# Tercera vuelta: la misma con adornos
CANTO_ADORNO = ("mi5:1.5 fa#5:.5 sol5:1 si5:1 | si5>la5:1.5 sol5:.5 fa#5:2 | "
                "mi5:1.5 fa#5:.5 sol5:1 si5:1 | re6>do#6:1.5 si5:.5 la5:2 | "
                "re6:1 do#6:.5 si5:.5 la5:1 fa#5:1 | sol5:1.5 si5:.5 la5:2 | "
                "la5>si5:1.5 la5:.5 fa#5:1 re5:1 | mi5:3 -:1")
PUENTE = ("sol5:2 mi5:1 sol5:1 | fa#5:1.5 la5:.5 re6:2 | re6:1.5 si5:.5 fa#5:2 | sol5:1 fa#5:1 mi5:2 | "
          "mi6:2 re6:1 do6:1 | si5:1 re6:1 sol5:2 | la5:2 do#6:1.5 mi6:.5 | mi6:2 re#6:2")
CONTRA = ("sol4:3 si4:1 | fa#4:1 la4:1 re5:1 la4:1 | sol4:2 mi4:1 sol4:1 | mi4:1 la4:1 do#5:1 mi5:1 | "
          "fa#4:2 re5:2 | si4:1 re5:1 do#5:1 mi5:1 | re5:2 la4:1 fa#4:1 | sol4:1 la4:1 si4:2")

AC = {  # acordes para el arpa (de grave a agudo)
    "Mim": "mi3 si3 mi4 sol4 si4", "Re": "re3 la3 re4 fa#4 la4", "La": "la2 mi3 la3 do#4 mi4",
    "Sim": "si2 fa#3 si3 re4 fa#4", "Sol": "sol2 re3 sol3 si3 re4", "Do": "do3 sol3 do4 mi4 sol4",
    "Sol/Si": "si2 sol3 si3 re4 sol4", "Si4": "si2 fa#3 si3 mi4 fa#4", "Si": "si2 fa#3 si3 re#4 fa#4",
    "Re/Fa#": "fa#2 re3 la3 re4 fa#4", "Do7": "do3 sol3 si3 mi4 sol4", "Re4": "re3 la3 re4 sol4 la4", "Mim9": "mi3 si3 fa#4 sol4 si4",
}
COLCHON = {  # las mismas armonías para cuerdas (voces que se mueven por paso)
    "Mim": "si3+mi4+sol4", "Re": "la3+re4+fa#4", "La": "la3+do#4+mi4", "Sim": "si3+re4+fa#4",
    "Sol": "si3+re4+sol4", "Do": "do4+mi4+sol4", "Sol/Si": "si3+re4+sol4", "Si4": "si3+mi4+fa#4",
    "Re/Fa#": "la3+re4+fa#4", "Si": "si3+re#4+fa#4", "Do7": "si3+mi4+sol4", "Re4": "la3+re4+sol4", "Mim9": "si3+fa#4+sol4",
}
CORO = {
    "Mim": "sol4+si4+mi5", "Re": "fa#4+la4+re5", "La": "la4+do#5+mi5", "Sim": "fa#4+si4+re5",
    "Sol": "sol4+si4+re5", "Do": "sol4+do5+mi5", "Sol/Si": "sol4+si4+re5", "Si4": "fa#4+si4+mi5",
    "Re/Fa#": "fa#4+la4+re5", "Si": "fa#4+si4+re#5", "Do7": "sol4+si4+mi5", "Re4": "sol4+la4+re5", "Mim9": "fa#4+si4+mi5",
}
BAJO = {"Mim": "mi2", "Re": "re2", "La": "la1", "Sim": "si1", "Sol": "sol1", "Do": "do2", "Sol/Si": "si1",
        "Si4": "si1", "Si": "si1", "Re/Fa#": "fa#1", "Do7": "do2", "Re4": "re2", "Mim9": "mi2"}
CLASES = {"Mim": [4, 7, 11], "Re": [2, 6, 9], "La": [9, 1, 4], "Sim": [11, 2, 6], "Sol": [7, 11, 2],
          "Do": [0, 4, 7], "Re/Fa#": [2, 6, 9], "Sol/Si": [7, 11, 2], "Si4": [11, 4, 6], "Si": [11, 3, 6], "Do7": [0, 4, 7, 11],
          "Re4": [2, 7, 9], "Mim9": [4, 7, 11, 6]}


def ac(nombre, tr=0):
    return [n(x) + tr for x in AC[nombre].split()]


def refugio():
    p = Pieza("Refugio", 88, "Mi dórico", "Ocarina sola que canta la melodía del juego; el arpa le responde, "
              "luego cuerdas, coro lejano y tambor de mano; puente que abre el corazón y regreso",
              objetivo=-15.0, sala=3.0, semilla=21)
    p.grupo("ocarina", nivel=-19.5, sala=0.42, pa=250, eq=[(2800, -1.5, 1.5)])
    p.grupo("arpa", nivel=-24.0, sala=0.30, pa=70)
    p.grupo("cuerdas", nivel=-27.0, sala=0.36, pa=90, pb=9000)
    p.grupo("canto2", nivel=-21.0, sala=0.40, pa=150)
    p.grupo("coro", nivel=-28.0, sala=0.60, pa=160, pb=8000)
    p.grupo("bajo", nivel=-25.5, sala=0.12, pb=4000, eq=[(220, 2.5, 1.2)])
    p.grupo("tambor", nivel=-29.5, sala=0.22, pa=90)
    p.grupo("brillo", nivel=-31.0, sala=0.5, pa=400)
    oca = p.pista("ocarina", 79, "ocarina", pan=0.0)
    soplo = p.pista("soplo de flauta", 75, "ocarina", pan=0.0, vol=58)   # le da aire a la ocarina
    arpa = p.pista("arpa", 46, "arpa", pan=-0.28)
    vio = p.pista("violines", 48, "canto2", pan=-0.2)
    vla = p.pista("violas", 49, "canto2", pan=0.15)
    corno = p.pista("corno", 60, "canto2", pan=0.3, vol=84)
    cue = p.pista("colchón", 49, "cuerdas", pan=0.1)
    coro = p.pista("coro", 53, "coro", pan=0.0)
    coro2 = p.pista("coro ah", 52, "coro", pan=0.0)
    chelo = p.pista("chelo", 42, "bajo", pan=0.2)
    piz = p.pista("pizzicato", 45, "bajo", pan=0.15)
    tam = p.pista("tambor de mano", 48, "tambor", kit=True)
    cel = p.pista("celesta", 8, "brillo", pan=0.35)
    p.melodia = oca

    C = 4.0
    FORMA = [0, 1, 2, 3, 4, 3, 2, 1]

    def acordes(t, lista):
        """lista de (nombre, pulsos): anota la armonía para las revisiones."""
        for (nom, d) in lista:
            p.acordes.append((t, CLASES[nom]))
            t += d

    def arpa_fluye(t, lista, vel=62, paso=0.5):
        for (nom, d) in lista:
            arpa.arpegio(t, ac(nom), paso, d, vel=vel, forma=FORMA, dur=1.6)
            t += d

    def colchon(t, lista, vel=56, v0=70, v1=100):
        for i, (nom, d) in enumerate(lista):
            cue.tenido(t, d + 0.1, COLCHON[nom], vel=vel, v0=v0, v1=v1, v2=v0 + 6)
            t += d

    def voces(pista, t, lista, vel=58, v0=64, v1=104, tr=0):
        for (nom, d) in lista:
            pista.tenido(t, d + 0.08, CORO[nom], vel=vel, v0=v0, v1=v1, v2=v0, tr=tr)
            t += d

    def bajo_piz(t, lista, vel=66):
        for (nom, d) in lista:
            b = n(BAJO[nom])
            k = 0.0
            while k < d - 0.01:
                piz.pon(t + k, 1.2, b + (7 if (k % 4) == 2 else 0), vel - (8 if k % 4 else 0))
                piz.pon(t + k, 1.2, b + 12 + (7 if (k % 4) == 2 else 0), vel - 10 - (8 if k % 4 else 0))
                k += 2.0
            t += d

    def bajo_arco(t, lista, vel=62):
        for (nom, d) in lista:
            b = n(BAJO[nom])
            chelo.tenido(t, d + 0.05, [b + 12, b + 24], vel=vel, v0=78, v1=104, v2=80)
            t += d

    def tambor(t, compases, vel=0, pandero=True, relleno=True):
        for c in range(compases):
            tt = t + c * C
            tam.ritmo(tt, "X.o..Xo.", 0.5, 64, fuerte=84 + vel, medio=66 + vel, flojo=52 + vel)
            tam.ritmo(tt, "..x...xo", 0.5, 62, medio=58 + vel, flojo=46 + vel)
            if pandero:
                tam.ritmo(tt, "..x...x.", 0.5, 54, medio=50 + vel)
            if relleno and c % 4 == 3:
                tam.ritmo(tt + 3, "xoxx", 0.25, 60, medio=62 + vel, flojo=50 + vel)

    # ------------------------------------------------------------ entrada (2 compases)
    arpa.rasgueo(0, "mi2+si2+mi3+si3+fa#4", 4, vel=62, sep=0.12)
    arpa.frase(1.5, "si4:.5 mi5 fa#5 si5:2", vel=58, lig=1.0, exp=False, vib=0)
    arpa.rasgueo(4, "mi2+si2+mi3+sol3+si3", 4, vel=56, sep=0.12)
    arpa.frase(5.5, "sol4:.5 si4 mi5:1.5", vel=52, lig=1.0, exp=False, vib=0)
    cue.tenido(0, 8.2, "mi3+si3", vel=46, v0=50, v1=86, v2=60)

    # ------------------------------------------------------------ A1: ocarina sola y arpa que responde
    a = 8.0
    p.marca(0, "entra"); p.marca(a, "A1")
    ARM_A = [("Mim", 4), ("Re", 4), ("Mim", 4), ("La", 4), ("Sim", 2), ("Re/Fa#", 2), ("Sol", 2), ("La", 2),
             ("Sim", 2), ("Re", 2), ("Mim", 4)]
    acordes(a, ARM_A)
    oca.frase(a, CANTO, vel=82, arco=10, vib=46)
    soplo.frase(a, CANTO, vel=70, arco=8, vib=30)
    t = a
    for i, (nom, d) in enumerate(ARM_A):
        notas = ac(nom)
        arpa.rasgueo(t, [notas[0], notas[1], notas[2]], 3.5, vel=60, sep=0.09)
        if i % 2 == 0 and d == 4:
            arpa.pon(t + 2, 1.8, notas[3], 50)
            arpa.pon(t + 3, 1.2, notas[1] + 12, 46)
        t += d
    # respuestas del arpa mientras la ocarina sostiene
    arpa.frase(a + 6, "re4:.5 fa#4 la4 re5", vel=62, lig=0.9, exp=False, vib=0, crece=8)
    arpa.frase(a + 14, "mi4:.5 la4 do#5 mi5", vel=62, lig=0.9, exp=False, vib=0, crece=8)
    arpa.frase(a + 22, "la4:.5 do#5 mi5 la5", vel=62, lig=0.9, exp=False, vib=0, crece=8)
    arpa.frase(a + 29.5, "si4:.5 la4 sol4 fa#4 mi4:1", vel=60, lig=0.9, exp=False, vib=0)
    cue.tenido(a + 24, 4.05, "si3+re4", vel=44, v0=40, v1=70)   # las cuerdas asoman al final
    cue.tenido(a + 28, 4.1, "si3+mi4", vel=44, v0=70, v1=84, v2=70)

    # ------------------------------------------------------------ A2: entran cuerdas, tambor y coro lejano
    b = a + 32
    p.marca(b, "A2")
    ARM_A2 = ARM_A[:-1] + [("Sim", 4)]
    acordes(b, ARM_A2)
    oca.frase(b, CANTO_ABRE, vel=86, arco=11, vib=50)
    soplo.frase(b, CANTO_ABRE, vel=72, arco=8, vib=30)
    arpa_fluye(b, ARM_A2, vel=58)
    colchon(b, ARM_A2, vel=54, v0=72, v1=98)
    bajo_piz(b, ARM_A2)
    tambor(b, 8, vel=-4)
    voces(coro, b + 16, ARM_A2[4:], vel=52, v0=56, v1=96)
    cel.frase(b + 6, "fa#6:.5 la6 re7:1", vel=50, lig=1.0, exp=False, vib=0)
    cel.frase(b + 14, "la6:.5 do#7 mi7:1", vel=50, lig=1.0, exp=False, vib=0)

    # ------------------------------------------------------------ puente: se abre el corazón (Do mayor inesperado)
    c = b + 32
    p.marca(c, "puente")
    ARM_P = [("Do", 4), ("Re", 4), ("Sim", 4), ("Mim", 4), ("Do", 4), ("Sol/Si", 4), ("La", 4), ("Si4", 2), ("Si", 2)]
    acordes(c, ARM_P)
    arpa.gliss(c - 1.0, c - 0.05, n("sol3"), n("mi6"), [0, 2, 4, 6, 7, 9, 11], v0=40, v1=76)
    vio.frase(c, PUENTE, vel=80, arco=12, vib=42, lig=0.12)
    vla.frase(c, PUENTE, vel=66, arco=10, vib=30, tr=-12, lig=0.12)
    oca.frase(c + 16, "mi6:2 re6:1 do6:1 | si5:1 re6:1 sol5:2 | la5:2 do#6:1.5 mi6:.5 | mi6:2 re#6:2",
              vel=84, arco=10, vib=50)
    arpa_fluye(c, ARM_P, vel=64)
    colchon(c, ARM_P, vel=60, v0=80, v1=108)
    voces(coro2, c, ARM_P, vel=58, v0=66, v1=106)
    bajo_arco(c, ARM_P)
    tambor(c, 8, vel=0)
    cel.frase(c + 6, "la6:.5 re7 fa#7:1", vel=52, lig=1.0, exp=False, vib=0)
    cel.frase(c + 22, "re7:.5 si6 sol6:1", vel=52, lig=1.0, exp=False, vib=0)

    # ------------------------------------------------------------ A3: regreso con todo y contramelodía
    d = c + 32
    p.marca(d, "A3")
    acordes(d, ARM_A)
    oca.frase(d, CANTO_ADORNO, vel=90, arco=12, vib=54)
    soplo.frase(d, CANTO, vel=76, arco=8, vib=30)
    vla.frase(d, CANTO, vel=52, arco=9, vib=30, tr=-12, lig=0.12)
    corno.frase(d, CONTRA, vel=56, arco=8, vib=20, lig=0.1)
    arpa_fluye(d, ARM_A, vel=66)
    colchon(d, ARM_A, vel=60, v0=80, v1=106)
    voces(coro, d, ARM_A, vel=60, v0=66, v1=104)
    bajo_arco(d, ARM_A[:4])
    bajo_piz(d, ARM_A, vel=70)
    bajo_arco(d + 16, ARM_A[4:])
    tambor(d, 8, vel=2)
    tam.ritmo(d, "o.oo", 0.5, 82, veces=15, flojo=34)
    cel.frase(d + 6, "fa#6:.5 la6 re7:1", vel=54, lig=1.0, exp=False, vib=0)
    cel.frase(d + 14, "la6:.5 do#7 mi7:1", vel=54, lig=1.0, exp=False, vib=0)
    cel.frase(d + 22, "mi6:.5 la6 do#7 mi7", vel=54, lig=1.0, exp=False, vib=0)

    # ------------------------------------------------------------ vuelta: todo se apaga hasta dejar al arpa
    e = d + 32
    p.marca(e, "vuelta")
    ARM_V = [("Mim9", 4), ("Re", 4), ("Do7", 4), ("Re4", 4)]
    acordes(e, ARM_V)
    cel.frase(e, "mi6:1.5 fa#6:.5 sol6:1 si6:1 | la6:4", vel=58, lig=1.2, exp=False, vib=0)
    arpa.frase(e + 8, "sol5:1.5 fa#5:.5 mi5:1 si4:1", vel=58, lig=1.0, exp=False, vib=0)
    for i, (nom, dd) in enumerate(ARM_V):
        arpa.rasgueo(e + i * 4, ac(nom)[:4], 3.8, vel=60 - 3 * i, sep=0.1)
        cue.tenido(e + i * 4, 4.1, COLCHON[nom], vel=50 - 3 * i, v0=86 - 10 * i, v1=92 - 12 * i, v2=78 - 12 * i)
    arpa.frase(e + 13, "la4:.5 re5 sol5 la5:1.5", vel=52, lig=1.0, exp=False, vib=0)
    coro.tenido(e, 8.0, "sol4+si4", vel=48, v0=80, v1=40)
    tam.ritmo(e, "X.o..xo.", 0.5, 64, fuerte=70, medio=56, flojo=44)
    tam.ritmo(e + 4, "x....o..", 0.5, 64, medio=52, flojo=40)
    piz.pon(e, 2, n("mi2"), 60)
    piz.pon(e, 2, n("mi3"), 52)

    f = e + 16
    p.marca(f, "repite")
    x = 8.0
    bucle = p.repite(a, f, x)
    p.termina(f + x, bucle=bucle)
    return p


# =====================================================================================
#  RUINAS — la misma melodía, de viaje por la selva (La dórico, 112 ppm)
# =====================================================================================
def ruinas():
    from jefes_comun import Armonia
    p = Pieza("Ruinas", 112, "La dórico", "La melodía del juego a paso de aventura: flauta de pan y ocarina sobre "
              "pizzicato, marimba y tambores de selva; frase heroica de cornos y un rincón de misterio",
              objetivo=-15.0, sala=2.4, semilla=22)
    p.grupo("canto", nivel=-17.5, sala=0.36, pa=220)
    p.grupo("cornos", nivel=-19.5, sala=0.34, pa=90)
    p.grupo("cuerdas", nivel=-26.0, sala=0.32, pa=100, pb=9500)
    p.grupo("coro", nivel=-29.0, sala=0.55, pa=160, pb=8000)
    p.grupo("bajo", nivel=-24.0, sala=0.10, pb=4000, eq=[(230, 3.0, 1.2)])
    p.grupo("madera", nivel=-23.5, sala=0.24, pa=120)
    p.grupo("tambor", nivel=-24.5, sala=0.18, pa=70, eq=[(3500, 2.0, 2.0)])
    p.grupo("arpa", nivel=-26.0, sala=0.34, pa=90)
    pan = p.pista("flauta de pan", 75, "canto", pan=-0.1)
    oca = p.pista("ocarina", 79, "canto", pan=0.1, vol=92)
    cor = p.pista("cornos", 60, "cornos", pan=-0.25)
    tpt = p.pista("trompetas", 56, "cornos", pan=0.25, vol=70)
    cue = p.pista("colchón", 49, "cuerdas", pan=0.05)
    vio = p.pista("violines", 48, "cuerdas", pan=-0.3)
    trem = p.pista("trémolo", 44, "cuerdas", pan=0.2)
    coro = p.pista("coro", 53, "coro")
    piz = p.pista("pizzicato", 45, "bajo", pan=0.15)
    timb = p.pista("timbales", 47, "bajo", pan=-0.2, vol=84)
    mar = p.pista("marimba", 12, "madera", pan=-0.3)
    kal = p.pista("kalimba", 108, "madera", pan=0.3)
    arpa = p.pista("arpa", 46, "arpa", pan=0.3)
    kit = p.pista("tambores de selva", 48, "tambor", kit=True)
    p.melodia = pan
    p.cantos = [cor, oca]
    H = Armonia(p, {
        "Lam": ([9, 0, 4], "la1", "la2 mi3 la3 do4 mi4", "la3+do4+mi4"),
        "Sol": ([7, 11, 2], "sol1", "sol2 re3 sol3 si3 re4", "sol3+si3+re4"),
        "Re": ([2, 6, 9], "re2", "re3 la3 re4 fa#4 la4", "la3+re4+fa#4"),
        "Mim": ([4, 7, 11], "mi2", "mi3 si3 mi4 sol4 si4", "si3+mi4+sol4"),
        "Sol/Si": ([7, 11, 2], "si1", "si2 sol3 si3 re4 sol4", "si3+re4+sol4"),
        "Do": ([0, 4, 7], "do2", "do3 sol3 do4 mi4 sol4", "sol3+do4+mi4"),
        "Mi": ([4, 8, 11], "mi2", "mi3 si3 mi4 sol#4 si4", "si3+mi4+sol#4"),
        "Mi4": ([4, 9, 11], "mi2", "mi3 si3 mi4 la4 si4", "si3+mi4+la4"),
        "Fa7": ([5, 9, 0, 4, 11], "fa2", "fa3 do4 mi4 la4 si4", "do4+mi4+la4"),
        "Rem": ([2, 5, 9], "re2", "re3 la3 re4 fa4 la4", "la3+re4+fa4")})
    ARM_A = "Lam:4 Sol:4 Lam:4 Re:4 Mim:2 Sol/Si:2 Do:2 Re:2 Mim:2 Sol:2 Lam:4"
    HEROE = ("mi4:1 sol4:1 do5:1.5 re5:.5 | si4:2 sol4:1 si4:1 | la4:1 re5:1 mi5:1.5 re5:.5 | do5:3 -:1 | "
             "sol4:1 do5:1 mi5:1.5 re5:.5 | re5:2 si4:1 re5:1 | fa#4:1 la4:1 re5:1.5 mi5:.5 | mi5:4")

    def paso(t, compases, nivel):
        """Pizzicato que camina, marimba y tambores de selva."""
        for c in range(compases):
            tt = t + 4 * c
            for i in range(8):
                a = H.en(tt + i * 0.5)
                salto = [0, None, 12, 7, 0, None, 7, 12][i]
                if salto is None:
                    continue
                r = a["r"] if a["r"] >= 33 else a["r"] + 12
                piz.pon(tt + i * 0.5, 0.5, r + salto, (86 if i in (0, 4) else 70) + 2 * nivel)
                if i in (0, 4):
                    piz.pon(tt + i * 0.5, 0.5, r + 12, 70)
            if nivel >= 1:
                forma = [0, 2, 3, 4, 3, 2, 0, 2, 3, 4, 3, 2, 1, 3, 4, 3]
                for i in range(16):
                    a = H.en(tt + i * 0.25)
                    mar.pon(tt + i * 0.25, 0.3, a["ns"][forma[i]] + 12, (76 if i in (0, 6, 12) else 56) + 3 * nivel)
            kit.ritmo(tt, "xoxoxoxoxoxoxoxo", 0.25, 82, medio=50 + 2 * nivel, flojo=34)
            kit.ritmo(tt, "X..x..x.", 0.5, 64, fuerte=84 + 3 * nivel, medio=68 + 3 * nivel)
            if nivel >= 1:
                kit.ritmo(tt, "..x..xx.", 0.5, 61, medio=64 + 3 * nivel)
                kit.ritmo(tt, "....x..x", 0.5, 77, medio=58)
            if nivel >= 2:
                kit.ritmo(tt, "..x...x.", 0.5, 54, medio=58)
                timb.pon(tt, 1.5, H.en(tt)["r"] + 12 if H.en(tt)["r"] < 40 else H.en(tt)["r"], 78)
            if c % 4 == 3 and nivel >= 1:
                kit.ritmo(tt + 3, "xxxX", 0.25, 60, medio=70, fuerte=90)

    def colchon(t, t1, vel=58, v0=74, v1=104, voces=False):
        for (a0, z0, a) in H.cambios(t, t1):
            cue.tenido(a0, z0 - a0 + 0.08, a["ac"], vel=vel, v0=v0, v1=v1, v2=v0 + 4)
            if voces:
                coro.tenido(a0, z0 - a0 + 0.08, [q + 12 for q in a["ac"]], vel=56, v0=66, v1=100, v2=66)

    # ------------------------------------------------ entrada: el paso se pone en marcha (2 compases)
    p.marca(0, "entra")
    H.pon(0, "Lam:8")
    paso(0, 2, 0)
    mar.arpegio(4, H.en(4)["ns"], 0.25, 4, vel=54, forma=[0, 2, 3, 4, 3, 2], tr=12)
    arpa.rasgueo(0, "la2+mi3+la3+si3+mi4", 4, vel=64, sep=0.07)
    kal.frase(2, "mi5:.5 la5 si5 mi6:1", vel=64, lig=0.8, exp=False, vib=0)

    # ------------------------------------------------ A: flauta de pan
    a = 8.0
    p.marca(a, "A")
    H.pon(a, ARM_A)
    paso(a, 8, 1)
    pan.frase(a, CANTO, vel=88, tr=-7, arco=10, vib=40, lig=0.05)
    kal.frase(a + 6, "la5:.5 re6 mi6:1", vel=62, lig=0.8, exp=False, vib=0)
    kal.frase(a + 14, "la5:.5 re6 fa#6:1", vel=62, lig=0.8, exp=False, vib=0)
    kal.frase(a + 22, "la5:.5 re6 fa#6 la6", vel=62, lig=0.8, exp=False, vib=0)
    cue.tenido(a + 24, 8, "si3+mi4", vel=46, v0=40, v1=90)

    # ------------------------------------------------ A': ocarina arriba, cuerdas y contramelodía de cornos
    b = a + 32
    p.marca(b, "A2")
    H.pon(b, ARM_A)
    paso(b, 8, 2)
    pan.frase(b, CANTO, vel=90, tr=-7, arco=10, vib=40, lig=0.05)
    oca.frase(b, CANTO, vel=84, tr=5, arco=10, vib=44)
    cor.frase(b, CONTRA, vel=58, tr=-7, arco=8, vib=0, lig=0.08)
    colchon(b, b + 32)
    arpa.rasgueo(b, H.en(b)["ns"], 3, vel=66)
    arpa.gliss(b + 30.5, b + 32, n("mi3"), n("mi6"), [0, 2, 4, 6, 7, 9, 11], v0=44, v1=78)

    # ------------------------------------------------ B: frase heroica de los cornos
    c = b + 32
    p.marca(c, "héroe")
    H.pon(c, "Do:4 Sol:4 Re:4 Lam:4 Do:4 Sol:4 Re:4 Mi:4")
    paso(c, 8, 2)
    cor.frase(c, HEROE, vel=98, arco=10, vib=0, lig=0.06)
    tpt.frase(c + 16, "sol4:1 do5:1 mi5:1.5 re5:.5 | re5:2 si4:1 re5:1 | fa#4:1 la4:1 re5:1.5 mi5:.5 | mi5:4",
              vel=88, arco=8, vib=0, lig=0.05)
    vio.frase(c, "sol5:4 | sol5:4 | la5:4 | la5:2 mi5:2 | do6:4 | si5:4 | la5:2 re6:2 | si5:4", vel=64, vib=0, lig=0.1)
    colchon(c, c + 32, vel=62, v0=80, v1=110, voces=True)
    pan.frase(c + 13, "mi5:.5 la5 do6 mi6:1.5", vel=80, lig=0.05, vib=30)
    kit.pon(c, 3, 57, 72)
    kit.pon(c + 16, 3, 57, 78)
    timb.redoble(c + 30, c + 32, n("mi3"), 50, 96, paso=0.125)

    # ------------------------------------------------ C: rincón de misterio
    d = c + 32
    p.marca(d, "misterio")
    H.pon(d, "Lam:8 Fa7:8 Rem:8 Mi4:4 Mi:4")
    for i, fig in enumerate(["la4 mi5 si4 mi5 do5 mi5 si4 mi5", "fa4 do5 mi5 do5 la4 do5 si4 do5",
                             "re4 la4 fa5 la4 re5 la4 fa5 la4", "mi4 si4 mi5 si4 la4 si4 mi5 si4"]):
        ns = [n(x) for x in fig.split()]
        if i == 3:
            kal.arpegio(d + 24, ns, 0.5, 4, vel=70, dur=1.2)
            kal.arpegio(d + 28, [n(x) for x in "mi4 si4 mi5 si4 sol#4 si4 mi5 si4".split()], 0.5, 4, vel=76, dur=1.2)
        else:
            kal.arpegio(d + 8 * i, ns, 0.5, 8, vel=66 + 2 * i, dur=1.2)
    trem.tenido(d, 8, "la3+mi4", vel=50, v0=50, v1=90, v2=60)
    trem.tenido(d + 8, 8, "la3+do4+si4", vel=52, v0=56, v1=96, v2=60)
    trem.tenido(d + 16, 8, "la3+re4+fa4", vel=54, v0=60, v1=100, v2=70)
    trem.tenido(d + 24, 8, "si3+mi4+la4", vel=58, v0=64, v1=127)
    for i in range(3):
        coro.tenido(d + 8 * i, 8.1, [q + 12 for q in H.en(d + 8 * i)["ac"][:2]], vel=50, v0=50, v1=92, v2=60)
    oca.frase(d + 1, "la5:3 si5:1 | do6:2 mi6:2", vel=74, arco=6, vib=50)
    oca.frase(d + 9, "re6:3 do6:1 | si5:3", vel=74, arco=6, vib=50)
    pan.frase(d + 16, "la4:2 fa5:1.5 mi5:.5 | re5:4", vel=78, arco=6, vib=40)
    pan.frase(d + 28, "mi5:1 sol#5:1 si5:1.5 sol#5:.5", vel=84, vib=30, crece=12)
    for i in range(4):
        piz.pon(d + 8 * i, 2, H.en(d + 8 * i)["r"] + 12, 70)
        arpa.rasgueo(d + 8 * i, H.en(d + 8 * i)["ns"], 6, vel=60, sep=0.1)
        kit.ritmo(d + 8 * i, "X.....x.....x...", 0.5, 64, fuerte=70, medio=54)
    kit.ritmo(d, "o.o.o.o.", 0.5, 82, veces=6, flojo=36)
    paso(d + 24, 2, 1)
    cor.tenido(d + 24, 8, "mi3+si3+mi4", vel=70, v0=50, v1=124)
    timb.redoble(d + 28, d + 32, n("mi3"), 40, 104, paso=0.125)
    arpa.gliss(d + 30, d + 32, n("mi3"), n("mi6"), [4, 6, 8, 9, 11, 1, 2], v0=44, v1=84)

    # ------------------------------------------------ A'': todos
    e = d + 32
    p.marca(e, "todos")
    H.pon(e, ARM_A)
    paso(e, 8, 3)
    pan.frase(e, CANTO_ADORNO, vel=94, tr=-7, arco=10, vib=40, lig=0.05)
    oca.frase(e, CANTO, vel=88, tr=5, arco=10, vib=44)
    vio.frase(e, CANTO, vel=74, tr=5, arco=10, vib=0, lig=0.1)
    cor.frase(e, CONTRA, vel=70, tr=-7, arco=8, vib=0, lig=0.08)
    colchon(e, e + 32, vel=64, v0=84, v1=112, voces=True)
    kit.pon(e, 3, 57, 80)
    for i in range(0, 32, 8):
        arpa.rasgueo(e + i, H.en(e + i)["ns"], 3, vel=70)

    f = e + 32
    p.marca(f, "repite")
    bucle = p.repite(a, f, 12.0)
    p.termina(f + 12.0, bucle=bucle)
    return p


# =====================================================================================
#  ROJA — zona de jugador contra jugador (Fa frigio, 136 ppm): tensión
# =====================================================================================
def roja():
    from jefes_comun import Armonia, Orq
    p = Pieza("Roja", 136, "Fa frigio", "Zona roja: tambores secos, cuerdas graves que no paran, golpes cortos de metales "
              "y un motivo tenso de trompeta con sordina", objetivo=-15.0, sala=1.6, semilla=23)
    O = Orq(p, canto=-18.5, metales=-19.0, cuerdas=-20.5, bajo=-23.0, tambores=-19.0, kit=-22.0, coro=-25.0)
    p.grupos["tambores"]["sala"] = 0.06
    p.grupos["tambores"]["eq"] = [(85, -5.0, 1.6), (3500, 3.0, 2.0)]
    p.grupos["tambores"]["nivel"] = -19.5
    p.grupos["kit"]["sala"] = 0.08
    sor = p.pista("trompeta con sordina", 59, "canto", pan=0.1)
    p.melodia = sor
    H = Armonia(p, {
        "Fam": ([5, 8, 0, 3], "fa2", "fa3 lab3 do4 fa4", "fa3+do4+fa4"),
        "Solb": ([6, 10, 1], "solb2", "solb3 sib3 reb4 solb4", "solb3+reb4+solb4"),
        "Reb": ([1, 5, 8, 0], "reb2", "fa3 lab3 reb4 fa4", "fa3+lab3+reb4"),
        "Lab": ([8, 0, 3], "lab1", "mib3 lab3 do4 mib4", "mib3+lab3+do4"),
        "Sibm": ([10, 1, 5], "sib1", "fa3 sib3 reb4 fa4", "fa3+sib3+reb4"),
        "Do": ([0, 4, 7], "do2", "mi3 sol3 do4 mi4", "mi3+sol3+do4")})
    VAIVEN = {"Fam": [0, 0, 3, 0, 1, 0, -2, 0], "Solb": [0, 0, 4, 0, 2, 0, -1, 0], "Reb": [0, 0, 4, 0, 2, 0, -1, 0],
              "Lab": [0, 0, 4, 0, 2, 0, -2, 0], "Sibm": [0, 0, 3, 0, 2, 0, -2, 0], "Do": [0, 0, 4, 0, 1, 0, -2, 0]}
    MOTIVO = ("do5:1.5 reb5:.5 do5:1 lab4:1 | sib4:1.5 do5:.5 lab4:2 | do5:1.5 reb5:.5 mib5:1 do5:1 | reb5:3 do5:1 | "
              "fa5:1.5 mib5:.5 reb5:1 do5:1 | mib5:1.5 fa5:.5 do5:2 | sib4:1 do5:1 reb5:1 sib4:1 | do5:4")
    ARM_M = "Fam:4 Fam:4 Fam:4 Solb:3 Fam:1 Reb:4 Lab:4 Sibm:4 Do:4"

    def motor(t, compases, nivel, bajo=True):
        for c in range(compases):
            tt = t + 4 * c
            if bajo:
                for i in range(8):
                    a = H.en(tt + i * 0.5)
                    O.grave(tt + i * 0.5, 0.5, a["r"] + VAIVEN[a["nombre"]][i], (104 if i % 4 == 0 else 86) + 2 * nivel, corto=True)
            O.kit.ritmo(tt, "x.x.x.x.x.x.x.x.", 0.25, 77, medio=56 + 3 * nivel)
            if nivel >= 1:
                O.taiko.ritmo(tt, "X.....X...X.X...", 0.25, 48, fuerte=100 + 3 * nivel)
                O.taiko.ritmo(tt, "..x.x....x....x.", 0.25, 60, medio=78 + 3 * nivel)
            if nivel >= 2:
                O.kit.ritmo(tt, "....X.......X...", 0.25, 40, fuerte=92 + 3 * nivel)
                O.bombo.ritmo(tt, "X.......x.......", 0.25, 43, fuerte=104, medio=84)
            if nivel >= 3:
                O.kit.ritmo(tt, "..o...oo..o..o.o", 0.25, 38, flojo=58)
                for i in range(16):
                    a = H.en(tt + i * 0.25)
                    for k, q in enumerate(a["ns"][1:3]):
                        (O.vln if k else O.vla).pon(tt + i * 0.25, 0.14, q + 12, (88 if i % 4 == 0 else 70))
                O.timb.pon(tt, 1, H.en(tt)["r"] + 12 if H.en(tt)["r"] < 40 else H.en(tt)["r"], 96)
            if c % 4 == 3 and nivel >= 1:
                for i, q in enumerate([62, 62, 57, 57, 52, 48]):
                    O.tom.pon(tt + 2.5 + i * 0.25, 0.3, q, 84 + 5 * i)

    def golpes(t, compases, patron, vel=104):
        """Acordes cortos de metales en los sitios marcados (semicorcheas)."""
        patron = patron.replace(" ", "").replace("|", "")
        for i in range(int(compases * 16)):
            if patron[i % len(patron)] == "X":
                a = H.en(t + i * 0.25)
                for k, q in enumerate(a["ac"]):
                    (O.tbn if k < 2 else O.cor).pon(t + i * 0.25, 0.22, q, vel)
                    if k:
                        O.cor.pon(t + i * 0.25, 0.22, q, vel - 6)
                O.tuba.pon(t + i * 0.25, 0.22, a["r"], vel)

    # entrada: dos compases para que se sepa que aquí hay peligro
    p.marca(0, "entra")
    H.pon(0, "Fam:8")
    O.bombo.pon(0, 2, 43, 116)
    O.taiko.pon(0, 2, 48, 112)
    O.grave(0, 1.0, "fa2", 110)
    motor(4, 1, 1)
    O.kit.ritmo(0, "x.x.x.x.x.x.x.x.", 0.25, 77, medio=60)
    O.trem.tenido(0.5, 7.5, "do5+reb5", vel=60, v0=30, v1=110)

    a = 8.0
    p.marca(a, "R1")
    H.pon(a, "Fam:16 Solb:4 Fam:4 Solb:4 Do:4")
    motor(a, 8, 1)
    golpes(a, 8, "X.....X......... | ..........X.....", vel=100)
    O.trem.tenido(a + 16, 16, "do5", vel=54, v0=40, v1=100)
    O.trem.tenido(a + 16, 16, "do6", vel=50, v0=40, v1=100)

    b = a + 32
    p.marca(b, "R2")
    H.pon(b, ARM_M)
    motor(b, 8, 2)
    sor.frase(b, MOTIVO, vel=102, lig=0.03, vib=24, arco=8)
    O.vla.frase(b, MOTIVO, vel=84, lig=0.06, vib=0, arco=8)
    golpes(b, 8, "X............... | ......X.........", vel=96)
    O.trem.tenido(b, 16, "do6", vel=50, v0=50, v1=84, v2=60)
    O.trem.tenido(b + 16, 16, "fa6", vel=50, v0=50, v1=96, v2=70)

    c = b + 32
    p.marca(c, "R3")
    H.pon(c, "Solb:8 Fam:8 Solb:8 Do:8")
    motor(c, 4, 1, bajo=False)
    motor(c + 16, 4, 2)
    for i in range(16):                                   # pizzicato que acecha
        a_ = H.en(c + i)
        O.piz.pon(c + i, 0.4, a_["r"] + 12 + [0, 7, 12, 7][i % 4], 84)
        O.piz.pon(c + i + 0.5, 0.3, a_["r"] + 24, 62)
    O.grave(c, 3.0, "solb2", 100)
    O.grave(c + 8, 3.0, "fa2", 100)
    for i, (q, d) in enumerate([("solb3+reb4", 8), ("fa3+do4", 8), ("solb3+reb4+solb4", 8), ("sol3+do4+mi4+sol4", 8)]):
        O.tbn.tenido(c + 8 * i + 4, 4, [n(x) for x in q.split("+")][:2], vel=80 + 6 * i, v0=30, v1=120)
        O.cor.tenido(c + 8 * i + 4, 4, [n(x) for x in q.split("+")][-2:], vel=76 + 6 * i, v0=30, v1=120)
        O.kit.pon(c + 8 * i + 8 - 0.02, 0.2, 40, 100)
    O.vln.frase(c + 16, "reb6:4 | mib6:4 | mi6:2 fa6:2 | sol6:4", vel=80, lig=0.1, vib=0, crece=20)
    O.trem.tenido(c, 16, "reb5+solb5", vel=56, v0=40, v1=100)
    sor.frase(c + 2, "reb5:1.5 do5:.5 sib4:2", vel=90, lig=0.03, vib=24)
    sor.frase(c + 10, "do5:1.5 reb5:.5 lab4:2", vel=90, lig=0.03, vib=24)
    O.timb.redoble(c + 28, c + 32, n("do3"), 50, 118, paso=0.125)
    O.taiko.redoble(c + 30, c + 32, [48, 57], 70, 120, paso=0.25)

    d = c + 32
    p.marca(d, "R4")
    H.pon(d, ARM_M)
    motor(d, 8, 3)
    O.kit.pon(d, 3, 57, 96)
    for (pista, tr, v) in [(O.cor, 0, 104), (O.tpt, 0, 96), (O.vln, 12, 90), (O.vc, -12, 96), (sor, 0, 100)]:
        pista.frase(d, MOTIVO, vel=v, tr=tr, lig=0.03, vib=0, arco=8)
    golpes(d, 8, "X.....X.....X... | ..X.....X.......", vel=104)
    O.oh.tenido(d, 16, "fa3+do4", vel=80, v0=70, v1=110, v2=90)
    O.oh.tenido(d + 16, 4, "fa3+reb4", vel=84, v0=80, v1=112)
    O.oh.tenido(d + 20, 4, "mib3+do4", vel=84, v0=80, v1=112)
    O.oh.tenido(d + 24, 4, "fa3+reb4", vel=84, v0=80, v1=112)
    O.oh.tenido(d + 28, 4, "sol3+do4", vel=88, v0=80, v1=124)

    e = d + 32
    p.marca(e, "paros")
    H.pon(e, "Fam:4 Solb:4 Fam:4 Do:4")
    for i in range(4):                                    # golpes y silencios
        tt = e + 4 * i
        golpes(tt, 1, "X.....X.....X..." if i < 3 else "X...X...X.X.X.XX", vel=112)
        for dt in ((0, 1.5, 3) if i < 3 else (0, 1, 2, 2.5, 3, 3.5, 3.75)):
            O.taiko.pon(tt + dt, 0.5, 48, 112)
            O.bombo.pon(tt + dt, 0.5, 43, 104)
            O.grave(tt + dt, 0.4, H.en(tt)["r"], 108)
        O.kit.ritmo(tt, "x.x.x.x.x.x.x.x.", 0.25, 77, medio=64)
        if i < 3:
            O.piz.frase(tt + 2, "do5:.25 reb5 do5 lab4 fa4:.5", vel=84, suelto=True, exp=False, vib=0)
    O.trem.tenido(e, 16, "do5+fa5", vel=60, v0=60, v1=120)

    f = e + 16
    p.marca(f, "repite")
    bucle = p.repite(a, f, 12.0)
    p.termina(f + 12.0, bucle=bucle)
    return p


TEMAS = {"Refugio": refugio, "Ruinas": ruinas, "Roja": roja}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
