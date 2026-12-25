# -*- coding: utf-8 -*-
"""El jefe final: el Dios Olvidado.  Uso:  python temas_dios.py JefeDios
Si bemol menor, 132 ppm.  Órgano, coro completo y campanas.  Cita la melodía del Refugio:
primero deformada (segundas y cuartas torcidas, cantada lenta por el coro) y, en plena furia,
tal como era, como si el dios recordara por un momento lo que fue."""
import re
import sys
from taller_musica import *
from taller_musica import _dur
from jefes_comun import Orq, Armonia, arma_jefe
from temas_mundo import CANTO


def estira(texto, k):
    """Multiplica por k todas las duraciones de una frase o de una lista de acordes."""
    return re.sub(r":([\d./]+)", lambda m: ":%g" % (_dur(m.group(1)) * k), texto)


def jefe_dios():
    p = Pieza("JefeDios", 132, "Sib menor", "El Dios Olvidado: órgano, coro completo y campanas sobre un pulso "
              "cruzado de tambores; el coro canta la melodía del Refugio deformada y, en la furia, tal como era",
              objetivo=-13.0, sala=3.2, semilla=111)
    O = Orq(p, canto=-19.0, cuerdas=-20.5, color=-21.5, tambores=-18.5, kit=-25.0, bajo=-21.5, metales=-17.5, coro=-17.5)
    p.grupo("organo", nivel=-20.0, sala=0.45, pa=45, pb=7500)
    org = p.pista("órgano", 19, "organo", pan=-0.1)
    toc = p.pista("órgano (tocata)", 19, "organo", banco=8, pan=0.15, vol=88)
    camp = p.pista("campanas tubulares", 14, "color", pan=-0.3)
    iglesia = p.pista("campana de iglesia", 14, "color", banco=8)
    arpa = p.pista("arpa", 46, "color", pan=0.3)
    p.melodia = O.cor
    p.cantos = [O.ah]
    H = Armonia(p, {
        "Sibm": ([10, 1, 5], "sib1", "sib3 reb4 fa4 sib4", "sib3+reb4+fa4"),
        "Solb": ([6, 10, 1], "solb1", "sib3 reb4 solb4 sib4", "sib3+reb4+solb4"),
        "Mibm": ([3, 6, 10], "mib2", "sib3 mib4 solb4 sib4", "sib3+mib4+solb4"),
        "Fa": ([5, 9, 0, 3], "fa1", "la3 do4 fa4 la4", "la3+do4+fa4"),
        "Si": ([11, 3, 6, 8], "si1", "si3 mib4 solb4 si4", "si3+mib4+solb4"),
        "Do7": ([0, 4, 6, 10], "do2", "sib3 do4 mi4 solb4", "sib3+mi4+solb4"),
        "Lab": ([8, 0, 3], "lab1", "lab3 do4 mib4 lab4", "lab3+do4+mib4"),
        "Reb": ([1, 5, 8], "reb2", "lab3 reb4 fa4 lab4", "lab3+reb4+fa4"),
        "Mib": ([3, 7, 10], "mib2", "sib3 mib4 sol4 sib4", "sib3+mib4+sol4"),
        "Fam": ([5, 8, 0], "fa1", "lab3 do4 fa4 lab4", "lab3+do4+fa4"),
        "Lab/Do": ([8, 0, 3], "do2", "lab3 do4 mib4 lab4", "lab3+do4+mib4")})
    # su propio tema: quinta que sube y un vecino de tritono
    DIVINO = ("sib4:1 fa5:1 mi5:1.5 fa5:.5 | solb5:2 reb5:1 sib4:1 | mib5:1 sib5:1 la5:1.5 sib5:.5 | do6:2 la5:2 | "
              "reb6:1.5 do6:.5 sib5:1 fa5:1 | solb5:1.5 mib5:.5 si4:2 | mib5:1 solb5:1 fa5:1.5 la4:.5 | sib4:3 -:1")
    ARM_D = "Sibm:4 Solb:4 Mibm:4 Fa:4 Sibm:4 Si:4 Mibm:2 Fa:2 Sibm:4"
    # la melodía del Refugio, torcida: mismo ritmo, pero las frases acaban en la segunda rebajada y en el tritono
    CITA = ("sib4:1.5 do5:.5 reb5:1 fa5:1 | mib5:1.5 reb5:.5 si4:2 | sib4:1.5 do5:.5 reb5:1 fa5:1 | solb5:1.5 fa5:.5 mi5:2 | "
            "lab5:1 solb5:.5 fa5:.5 mib5:1 do5:1 | reb5:1.5 fa5:.5 mi5:2 | fa5:1.5 mib5:.5 si4:1 lab4:1 | sib4:3 -:1")
    ARM_C = "Sibm:4 Si:4 Sibm:4 Do7:4 Lab:4 Reb:2 Do7:2 Fa:2 Si:2 Sibm:4"
    ARM_R = "Sibm:4 Lab:4 Sibm:4 Mib:4 Fam:2 Lab/Do:2 Reb:2 Mib:2 Fam:2 Lab:2 Sibm:4"

    def fragua(t, compases, nivel, tocata=True, tambores=True):
        """Órgano (acordes, pedal y tocata en semicorcheas), bajos en corcheas y el pulso cruzado
        de los tambores: acentos cada tres corcheas a lo largo de dos compases."""
        for c in range(compases):
            tt = t + 4 * c
            for i in range(8):
                g = (c * 8 + i) % 16
                acento = g in (0, 3, 6, 9, 12)
                a = H.en(tt + i * 0.5)
                O.grave(tt + i * 0.5, 0.5, a["r"] + (12 if (acento and g) else 0), (106 if acento else 82) + 2 * nivel, corto=True)
                if tambores and acento:
                    O.taiko.pon(tt + i * 0.5, 0.5, 46, 100 + 4 * nivel)
                    O.bombo.pon(tt + i * 0.5, 0.5, 43, 96 + 4 * nivel)
                    if nivel >= 2:
                        O.timb.pon(tt + i * 0.5, 0.5, a["r"] + 12 if a["r"] < 40 else a["r"], 96)
                if tambores and nivel >= 3 and not acento:
                    O.taiko.pon(tt + i * 0.5, 0.3, 60, 78)
                    O.taiko.pon(tt + i * 0.5 + 0.25, 0.2, 60, 66)
            for (a0, z0, a) in H.cambios(tt, tt + 4):
                org.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 24] + a["ac"], vel=78 + 3 * nivel, v0=100, v1=112)
            if tocata:
                for i in range(16):
                    a = H.en(tt + i * 0.25)
                    toc.pon(tt + i * 0.25, 0.22, a["ns"][[0, 2, 1, 2, 3, 2, 1, 2][i % 8]] + 12, (84 if i % 4 == 0 else 68) + 2 * nivel)
            if c % 2 == 0:
                camp.pon(tt, 6, H.en(tt)["ac"][0] + 12 if c % 4 == 0 else H.en(tt)["ac"][2], 96)
            if c % 8 == 0 and nivel >= 2:
                O.kit.pon(tt, 4, 57, 80 + 6 * nivel)
            if c % 4 == 3 and nivel >= 2 and tambores:
                for i, q in enumerate([60, 60, 55, 55, 50, 50, 46, 46]):
                    O.tom.pon(tt + 2 + i * 0.25, 0.3, q, 84 + 4 * i)

    def divino(t, nivel):
        """nivel 1 = cornos y trombones; 2 = todos los metales, cuerdas y coro; 3 = furia."""
        H.pon(t, ARM_D)
        fragua(t, 8, nivel)
        O.cor.frase(t, DIVINO, vel=104 + nivel, tr=-12, lig=0.03, vib=0, arco=8)
        O.tbn.frase(t, DIVINO, vel=100 + nivel, tr=-24, lig=0.03, vib=0, arco=8)
        if nivel >= 2:
            O.tpt.frase(t, DIVINO, vel=100 + nivel, lig=0.03, vib=0, arco=8)
            O.lentas.frase(t, DIVINO, vel=92, lig=0.08, vib=0, arco=8)
            for (a0, z0, a) in H.cambios(t, t + 32):
                O.oh.tenido(a0, z0 - a0, a["ac"], vel=86 + 3 * nivel, v0=90, v1=120, v2=94)
                if nivel == 2:
                    O.ah.tenido(a0, z0 - a0, [q + 12 for q in a["ac"]], vel=84, v0=90, v1=120, v2=94)
                O.trem.tenido(a0, z0 - a0, [q + 24 for q in a["ac"][1:]], vel=70, v0=80, v1=112, v2=86)
        if nivel >= 3:
            O.ah.frase(t, DIVINO, vel=106, lig=0.03, vib=0, arco=7)
        return t + 32

    def cita(t, k, nivel):
        """La melodía del Refugio deformada.  k = 2: lenta, la canta el coro (calma).  k = 1: los metales (furia)."""
        H.pon(t, estira(ARM_C, k))
        fragua(t, 8 * k, nivel + 1, tambores=True)
        frase = estira(CITA, k)
        O.ah.frase(t, frase, vel=104 + 2 * nivel, lig=0.05, vib=0, arco=9)
        O.oh.frase(t, frase, vel=104 + 2 * nivel, tr=-12, lig=0.05, vib=0, arco=9)
        O.cor.frase(t, frase, vel=(84 if nivel == 1 else 104), tr=-12, lig=0.04, vib=0, arco=8)
        camp.frase(t, frase, vel=90, tr=-12, lig=1.0, exp=False, vib=0)
        if nivel >= 2:
            O.tpt.frase(t, frase, vel=104, lig=0.03, vib=0, arco=8)
            O.tbn.frase(t, frase, vel=100, tr=-24, lig=0.03, vib=0, arco=8)
            O.lentas.frase(t, frase, vel=94, tr=12, lig=0.08, vib=0, arco=8)
        else:
            for (a0, z0, a) in H.cambios(t, t + 32 * k):
                O.trem.tenido(a0, z0 - a0, [q + 12 for q in a["ac"]], vel=66, v0=70, v1=110, v2=80)
            O.timb.redoble(t + 32 * k - 4, t + 32 * k, n("fa2"), 40, 116, paso=0.125)
        return t + 32 * k

    def recuerdo(t):
        """En mitad de la furia el dios recuerda: la melodía del Refugio tal como era (Si bemol dórico),
        lenta, con todo el coro, cuerdas, arpa y campanas; los tambores sólo laten."""
        H.pon(t, estira(ARM_R, 2))
        frase = estira(CANTO, 2)
        O.ah.frase(t, frase, vel=108, tr=-6, lig=0.06, vib=0, arco=10)
        O.oh.frase(t, frase, vel=106, tr=-18, lig=0.06, vib=0, arco=10)
        O.lentas.frase(t, frase, vel=98, tr=6, lig=0.1, vib=0, arco=10)
        O.cor.frase(t, frase, vel=96, tr=-18, lig=0.05, vib=0, arco=9)
        O.tpt.frase(t + 32, estira("re6:1 do#6:.5 si5:.5 la5:1 fa#5:1 | sol5:1.5 si5:.5 la5:2 | si5:1.5 la5:.5 fa#5:1 re5:1 | mi5:3", 2),
                    vel=96, tr=-6, lig=0.04, vib=0, arco=9)
        camp.frase(t, frase, vel=92, tr=-18, lig=1.0, exp=False, vib=0)
        for c in range(16):
            tt = t + 4 * c
            a = H.en(tt)
            O.bombo.ritmo(tt, "X.....x.", 0.5, 43, fuerte=100, medio=80)
            O.taiko.ritmo(tt, "X.....x.", 0.5, 46, fuerte=96, medio=76)
            for i in range(8):
                O.grave(tt + i * 0.5, 0.5, H.en(tt + i * 0.5)["r"], 96 if i % 4 == 0 else 76, corto=True)
            arpa.arpegio(tt, [q for q in a["ns"]] + [a["ns"][0] + 12, a["ns"][1] + 12], 0.25, 4, vel=76,
                         forma=[0, 1, 2, 3, 4, 5, 4, 3], dur=0.8)
            if c == 8:
                O.kit.pon(tt, 4, 57, 96)
        for (a0, z0, a) in H.cambios(t, t + 64):
            org.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 24] + a["ac"], vel=88, v0=100, v1=116)
            O.tbn.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 19], vel=84, v0=90, v1=114, v2=94)
            O.tuba.pon(a0, z0 - a0, a["r"], 88)
        O.timb.redoble(t + 60, t + 64, n("fa2"), 40, 120, paso=0.125)
        O.kit.redoble(t + 60, t + 64, 59, 24, 100, paso=0.125)
        O.taiko.redoble(t + 62, t + 64, [46, 55], 70, 124, paso=0.25)
        return t + 64

    def entrada(t):
        fin = O.entrada(t, 12.0, "sib1", "sib2+fa3+si3", semilla=37)
        iglesia.pon(t, 10, n("sib3"), 118)
        iglesia.pon(t + 6, 8, n("fa4"), 104)
        org.tenido(t + 0.5, 11.5, "sib1+sib2+fa3+sib3+si3+fa4", vel=90, v0=40, v1=127)
        O.ah.tenido(t + 3, 9, "fa4+sib4+fa5", vel=96, v0=30, v1=127)
        O.oh.tenido(t + 3, 9, "sib2+fa3+sib3", vel=96, v0=30, v1=127)
        for i in range(24):
            toc.pon(t + 6 + i * 0.25, 0.22, n("sib3") + [0, 7, 12, 13, 12, 7][i % 6] + 12 * (i // 12), 60 + 2 * i)
        return fin

    def enfurece(t):
        fin = O.furia(t, 8.0, "sib1", "sib2+fa3+sib3", "sib3+reb4+fa4", semilla=39)
        iglesia.pon(t + 0.75, 8, n("sib3"), 120)
        org.tenido(t + 1.2, 6.8, "sib1+sib2+fa3+sib3+reb4+fa4", vel=96, v0=50, v1=127)
        return fin

    def calma(t):
        p.marca(t, "divino")
        t = divino(t, 1)
        p.marca(t, "cita")
        t = cita(t, 2, 1)
        p.marca(t, "todos")
        return divino(t, 2)

    def furia(t):
        p.marca(t, "F1")
        t = divino(t, 3)
        p.marca(t, "Fcita")
        t = cita(t, 1, 2)
        p.marca(t, "recuer")
        t = recuerdo(t)
        p.marca(t, "Ffinal")
        return divino(t, 3)

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=144, tr_furia=1, x_calma=12, x_furia=12,
                     pulsos_furia=8, hueco=2.5, entrada_furia=enfurece)


TEMAS = {"JefeDios": jefe_dios}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
