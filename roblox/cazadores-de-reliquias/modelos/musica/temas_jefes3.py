# -*- coding: utf-8 -*-
"""Los jefes, tercera parte: Fénix, Leviatán y Dragón.  Uso:  python temas_jefes3.py JefeFenix"""
import sys
from taller_musica import *
from jefes_comun import Orq, Armonia, arma_jefe


# =====================================================================================
#  FÉNIX DE CENIZA — Mi menor en 3/4 a 150 ppm; renace en Fa# menor.
#  Melodía que vuela (cuerdas agudas y coro), arpa, campanitas y taikos.
# =====================================================================================
def jefe_fenix():
    p = Pieza("JefeFenix", 150, "Mi menor", "Fénix de ceniza: melodía que vuela en 3/4 sobre arpegios de arpa y "
              "campanitas, con taikos; al morir renace un tono arriba (Fa# menor) con el coro completo",
              compas=3.0, objetivo=-13.0, sala=2.8, semilla=81)
    O = Orq(p, canto=-18.5, cuerdas=-17.5, color=-21.0, tambores=-19.5, kit=-25.0, bajo=-22.0, metales=-19.5, coro=-20.0)
    arpa = p.pista("arpa", 46, "color", pan=-0.3)
    glock = p.pista("campanitas", 9, "color", pan=0.3, vol=84)
    flau = p.pista("flautín", 72, "canto", pan=0.1)
    p.melodia = O.vln
    p.cantos = [O.cor]
    H = Armonia(p, {
        "Mim": ([4, 7, 11], "mi2", "mi3 si3 mi4 sol4 si4", "si3+mi4+sol4"),
        "Do": ([0, 4, 7], "do2", "do3 sol3 do4 mi4 sol4", "do4+mi4+sol4"),
        "Re": ([2, 6, 9], "re2", "re3 la3 re4 fa#4 la4", "la3+re4+fa#4"),
        "Sim": ([11, 2, 6], "si1", "si2 fa#3 si3 re4 fa#4", "si3+re4+fa#4"),
        "Sol": ([7, 11, 2], "sol1", "sol2 re3 sol3 si3 re4", "si3+re4+sol4"),
        "Lam": ([9, 0, 4], "la1", "la2 mi3 la3 do4 mi4", "la3+do4+mi4"),
        "Fa": ([5, 9, 0, 4], "fa1", "fa2 do3 fa3 la3 do4", "la3+do4+fa4"),
        "Si": ([11, 3, 6], "si1", "si2 fa#3 si3 re#4 fa#4", "si3+re#4+fa#4")})
    VUELO = ("si5:2 mi6:1 | re6:3 | do6:2 mi6:1 | sol6:3 | fa#6:2 mi6:1 | re6:2 la5:1 | si5:3 | -:1 si5:1 re6:1 | "
             "mi6:2 sol6:1 | si6:3 | la6:2 sol6:1 | mi6:3 | do6:2 mi6:1 | re#6:2 si5:1 | mi6:3 | mi6:2 -:1")
    VUELO_CORO = VUELO.replace("si6:3", "sol6:3")
    ARM_V = "Mim:3 Sol:3 Do:6 Re:6 Sim:6 Mim:3 Sol:3 Lam:3 Do:3 Fa:3 Si:3 Mim:6"
    CENIZA = ("mi5:2 re5:1 | si4:3 | re5:2 do5:1 | la4:3 | do5:2 si4:1 | sol4:2 la4:1 | si4:3 | si4:2 -:1 | "
              "mi5:2 fa#5:1 | sol5:3 | fa#5:2 mi5:1 | re5:3 | mi5:2 do5:1 | la4:2 do5:1 | si4:3 | re#5:3")
    ARM_C = "Mim:6 Re:6 Do:6 Si:6 Mim:6 Re:6 Do:3 Lam:3 Si:6"

    def aleteo(t, compases, nivel):
        """Arpa en corcheas, bajo que late y taikos en tres."""
        for c in range(compases):
            tt = t + 3 * c
            a = H.en(tt)
            arpa.arpegio(tt, a["ns"], 0.5, 3, vel=74 + 2 * nivel, forma=[0, 1, 2, 3, 4, 3], dur=1.2)
            if nivel >= 2:
                arpa.arpegio(tt, [q + 12 for q in a["ns"]], 0.25, 3, vel=60 + 2 * nivel, forma=[2, 3, 4, 3, 2, 1, 2, 3, 4, 3, 2, 1], dur=0.5)
                glock.pon(tt, 1.5, a["ac"][2] + 24, 76)
                glock.pon(tt + 1.5, 1.0, a["ac"][1] + 24, 62)
            for i in range(6):
                O.grave(tt + i * 0.5, 0.5, a["r"] + (12 if i in (2, 5) else 0), (100 if i == 0 else 78) + 2 * nivel, corto=True)
            O.taiko.ritmo(tt, "X..x.x", 0.5, 48, fuerte=94 + 3 * nivel, medio=74 + 3 * nivel)
            if nivel >= 2:
                O.taiko.ritmo(tt, "..xx.xx.xxxx", 0.25, 60, medio=72 + 3 * nivel)
                O.vla.ritmo(tt, "XxxXxxXxxXxx", 0.25, [a["ac"][0], a["ac"][1]], fuerte=84, medio=64, dur=0.14)
            if nivel >= 3:
                O.bombo.pon(tt, 1, 43, 100)
                O.timb.pon(tt, 1, a["r"] + 12 if a["r"] < 40 else a["r"], 96)
                O.kit.ritmo(tt, "..X..X", 0.5, 40, fuerte=84)
            if nivel >= 4:
                O.taiko.ritmo(tt, "X.xxX.xxX.xx", 0.25, 54, fuerte=96, medio=78)
            if c % 8 == 0:
                O.kit.pon(tt, 3, 57, 70 + 6 * nivel)
            if c % 8 == 7 and nivel >= 2:
                for i, q in enumerate([62, 60, 57, 55, 52, 48]):
                    O.tom.pon(tt + i * 0.5, 0.4, q, 80 + 5 * i)

    def armonia_larga(t, t1, nivel):
        for (a0, z0, a) in H.cambios(t, t1):
            O.cor.tenido(a0, z0 - a0, a["ac"][:2], vel=76 + 3 * nivel, v0=84, v1=112, v2=90)
            if nivel >= 3:
                O.tbn.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 19], vel=84, v0=90, v1=116, v2=92)
                O.oh.tenido(a0, z0 - a0, a["ac"], vel=84, v0=88, v1=118, v2=92)

    def vuelo(t, nivel):
        """nivel 1 = violines y flautín; 2 = con violas y cornos; 3 = todos; 4 = furia (coro y trompetas)."""
        H.pon(t, ARM_V)
        aleteo(t, 16, nivel)
        O.vln.frase(t, VUELO, vel=100 + nivel, lig=0.1, vib=0, arco=10)
        flau.frase(t, VUELO, vel=78 + 2 * nivel, lig=0.05, vib=30, arco=8)
        if nivel >= 2:
            O.lentas.frase(t, VUELO, vel=90, tr=-12, lig=0.1, vib=0, arco=10)
            armonia_larga(t, t + 48, nivel)
        if nivel >= 3:
            O.ah.frase(t, VUELO_CORO, vel=102, tr=-12, lig=0.04, vib=0, arco=8)
            glock.frase(t, VUELO, vel=80, lig=1.0, exp=False, vib=0)
        if nivel >= 4:
            O.tpt.frase(t, VUELO_CORO, vel=98, tr=-12, lig=0.04, vib=0, arco=8)
            O.oh.frase(t, VUELO_CORO, vel=100, tr=-24, lig=0.04, vib=0, arco=8)
        return t + 48

    def ceniza(t, nivel):
        """La parte oscura: baja por grados en cornos y chelos, y vuelve a levantar el vuelo."""
        H.pon(t, ARM_C)
        aleteo(t, 16, nivel)
        O.cor.frase(t, CENIZA, vel=102, tr=-12, lig=0.08, vib=0, arco=9)
        O.vc.frase(t, CENIZA, vel=96, tr=-12, lig=0.08, vib=0, arco=9)
        O.vla.frase(t, CENIZA, vel=88, lig=0.08, vib=0, arco=9)
        O.vln.frase(t + 24, "mi5:2 fa#5:1 | sol5:3 | fa#5:2 mi5:1 | re5:3 | mi5:2 do5:1 | la4:2 do5:1 | si4:3 | re#5:3",
                    vel=92, tr=12, lig=0.1, vib=0, crece=12)
        if nivel >= 2:
            O.tbn.frase(t, CENIZA, vel=98, tr=-12, lig=0.05, vib=0, arco=8)
            O.oh.frase(t, CENIZA, vel=104, tr=-12, lig=0.04, vib=0, arco=8)
            O.ah.frase(t + 24, "mi5:2 fa#5:1 | sol5:3 | fa#5:2 mi5:1 | re5:3 | mi5:2 do5:1 | la4:2 do5:1 | si4:3 | re#5:3",
                       vel=102, lig=0.04, vib=0, crece=10)
        for (a0, z0, a) in H.cambios(t, t + 48):
            O.trem.tenido(a0, z0 - a0, [q + 12 for q in a["ac"][1:]], vel=60 + 6 * nivel, v0=70, v1=110, v2=80)
        flau.frase(t + 9, "mi6:.5 si5 sol5 si5 mi6:1", vel=82, lig=0.03, vib=0)
        flau.frase(t + 21, "re#6:.5 si5 fa#5 si5 re#6:1", vel=82, lig=0.03, vib=0)
        arpa.gliss(t + 45, t + 48, n("si3"), n("si6"), [4, 6, 7, 9, 11, 0, 3], v0=50, v1=96)
        O.timb.redoble(t + 42, t + 48, n("si2"), 40, 116, paso=0.125)
        O.kit.redoble(t + 42, t + 48, 59, 20, 92, paso=0.125)
        return t + 48

    def entrada(t):
        fin = O.entrada(t, 12.0, "mi2", "mi3+si3+fa4", semilla=23)
        arpa.gliss(t + 8, t + 12, n("mi3"), n("si6"), [4, 6, 7, 9, 11, 0, 2], v0=40, v1=100)
        glock.arpegio(t + 6, [n(x) for x in "mi6 sol6 si6 mi7".split()], 0.25, 6, vel=60, onda=8)
        glock.rampa(t + 6, t + 12, 11, 60, 127)
        glock.cc(t + 12, 11, 104)
        flau.frase(t + 9, "si5:.25 mi6 sol6 si6 mi6 sol6 si6 mi7 sol6 si6 mi7 sol7", vel=84, lig=0.02, vib=0, crece=20)
        return fin

    def renace(t):
        fin = O.furia(t, 9.0, "mi2", "mi3+si3+mi4", "mi4+sol4+si4", semilla=25)
        # del silencio sale una chispa: campanitas y arpa suben antes que los metales
        glock.frase(t + 1.5, "si6:.5 mi7 si6 sol6 si6 mi7 sol7:1", vel=92, lig=1.0, exp=False, vib=0)
        arpa.gliss(t + 5, t + 9, n("mi3"), n("si6"), [4, 6, 7, 9, 11, 0, 2], v0=50, v1=110)
        flau.frase(t + 6, "si5:.25 mi6 sol6 si6 mi6 sol6 si6 mi7 sol6 si6 mi7 sol7", vel=90, lig=0.02, vib=0, crece=20)
        return fin

    def calma(t):
        for (nom, f, niv) in [("vuelo", vuelo, 1), ("ceniza", ceniza, 1), ("vuelo2", vuelo, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", vuelo, 4), ("Fceniz", ceniza, 2), ("Ftodos", vuelo, 4)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=152, tr_furia=2, x_calma=12, x_furia=12,
                     pulsos_furia=9, hueco=3.0, entrada_furia=renace)


# =====================================================================================
#  LEVIATÁN DEL ABISMO — Sol menor en 6/8 (pulso = negra con puntillo a 69).
#  Olas de cuerdas graves, órgano, coro femenino de sirena y lamentos de ballena.
# =====================================================================================
def jefe_leviatan():
    p = Pieza("JefeLeviatan", 69, "Sol menor", "Leviatán del abismo: olas en 6/8 de chelos y contrabajos, órgano, "
              "coro femenino que canta como sirena y lamentos que se deslizan como ballena; furia con todos los metales",
              compas=2.0, objetivo=-13.0, sala=3.4, semilla=91)
    O = Orq(p, canto=-19.0, cuerdas=-19.5, color=-23.0, tambores=-20.0, kit=-24.0, bajo=-20.5, metales=-18.5, coro=-17.5)
    p.grupo("organo", nivel=-22.0, sala=0.45, pa=50, pb=6500)
    p.grupo("ballena", nivel=-20.0, sala=0.7, pa=90, pb=5000)
    org = p.pista("órgano", 19, "organo")
    arpa = p.pista("arpa", 46, "color", pan=0.3)
    bal1 = p.pista("ballena (corno)", 60, "ballena", pan=-0.4, bend=12)
    bal2 = p.pista("ballena (chelo)", 42, "ballena", pan=0.4, bend=12)
    p.melodia = O.ah
    p.cantos = [O.tbn]
    T3 = 1.0 / 3.0
    gran_gong = gong(7.0, base=70.0, semilla=4)
    H = Armonia(p, {
        "Solm": ([7, 10, 2], "sol1", "sol2 re3 sol3 sib3 re4", "sib3+re4+sol4"),
        "Mib": ([3, 7, 10], "mib2", "mib2 sib2 mib3 sol3 sib3", "sib3+mib4+sol4"),
        "Dom": ([0, 3, 7], "do2", "do2 sol2 do3 mib3 sol3", "do4+mib4+sol4"),
        "Re": ([2, 6, 9, 0], "re2", "re2 la2 re3 fa#3 la3", "la3+re4+fa#4"),
        "Sib": ([10, 2, 5], "sib1", "sib1 fa2 sib2 re3 fa3", "sib3+re4+fa4"),
        "Lab": ([8, 0, 3], "lab1", "lab1 mib2 lab2 do3 mib3", "lab3+do4+mib4")})
    SIRENA = ("re5:1 sol5:2/3 la5:1/3 | sib5:2 | la5:1 sol5:2/3 fa5:1/3 | sol5:2 | mib5:1 sol5:2/3 do6:1/3 | re6:2 | "
              "do6:2/3 sib5:1/3 la5:2/3 sib5:1/3 | sol5:2 | sib5:1 sol5:1 | re6:1 do6:2/3 sib5:1/3 | do6:1 sol5:1 | la5:2 | "
              "do6:1 lab5:2/3 mib5:1/3 | fa#5:1 la5:1 | sol5:2 | sol5:1 -:1")
    ARM_S = "Solm:4 Mib:4 Dom:2 Re:2 Solm:4 Mib:2 Sib:2 Dom:2 Re:2 Lab:2 Re:2 Solm:4"
    ABISMO = ("sol3:1 sib3:1 | la3:1 re3:1 | sol3:1 re4:1 | do4:2/3 sib3:1/3 la3:1 | sib3:1 re4:1 | "
              "mib4:1 re4:2/3 do4:1/3 | re4:1 la3:1 | sol3:2")
    ARM_A = "Solm:2 Re:2 Solm:2 Dom:1 Re:1 Sib:2 Mib:2 Re:2 Solm:2"

    def lamento(t, nota_txt, dur, sube=5.0, vel=96):
        """Lamento de ballena: nace una cuarta abajo, sube despacio, tiembla y se deja caer."""
        for b in (bal1, bal2):
            b.pon(t, dur, n(nota_txt) - (12 if b is bal2 else 0), vel)
            b.desliza(t, t + dur * 0.45, -sube, 0.0, curva=0.7)
            b.desliza(t + dur * 0.75, t + dur, 0.0, -3.0, curva=2.0)
            b.bends.append([t + dur + 0.1, 0.0])
            b.rampa(t, t + dur * 0.4, 11, 50, 127)
            b.rampa(t + dur * 0.6, t + dur, 11, 127, 60)
            b.cc(t + dur + 0.1, 11, 104)
            b.rampa(t + dur * 0.4, t + dur * 0.75, 1, 0, 70)
            b.cc(t + dur, 1, 0)

    def olas(t, compases, nivel):
        """Cada compás es una ola: sube y baja en corcheas; el órgano sostiene; cada cuatro compases rompe."""
        for c in range(compases):
            tt = t + 2 * c
            for i in range(6):
                a = H.en(tt + i * T3)
                q = a["ns"][[0, 1, 2, 3, 2, 1][i]]
                v = [96, 74, 84, 92, 80, 70][i] + 2 * nivel
                O.vc.pon(tt + i * T3, T3 * 1.2, q + 12, v)
                if i in (0, 3) or nivel >= 3:
                    O.cb.pon(tt + i * T3, T3 * 1.6, a["ns"][0] if i < 3 else a["ns"][1], v)
                if nivel >= 2:
                    arpa.pon(tt + i * T3, 0.8, a["ns"][[2, 3, 4, 3, 4, 3][i]] + 12, v - 22)
            for (a0, z0, a) in H.cambios(tt, tt + 2):
                org.tenido(a0, z0 - a0 + 0.03, [a["r"] + 12] + a["ac"], vel=66 + 4 * nivel, v0=92, v1=108)
                if nivel >= 3:
                    O.tbn.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 19], vel=88, v0=90, v1=118, v2=94)
                    O.tuba.pon(a0, z0 - a0, a["r"], 90)
                    O.cor.tenido(a0, z0 - a0, a["ac"][:2], vel=84, v0=90, v1=116, v2=94)
            O.bombo.pon(tt, 2, 43, (100 if c % 2 == 0 else 78) + 2 * nivel)
            if nivel >= 2:
                O.timb.pon(tt, 1, H.en(tt)["r"] + 12 if H.en(tt)["r"] < 40 else H.en(tt)["r"], 84 + 3 * nivel)
            if nivel < 3:
                O.taiko.ritmo(tt, "X..x.x" if c % 2 == 0 else "X..xxx", T3, 48, fuerte=96 + 3 * nivel, medio=76 + 3 * nivel)
            if nivel >= 3:
                O.taiko.ritmo(tt, "X.xX.x", T3, 48, fuerte=100, medio=80)
                O.kit.ritmo(tt, "...X..", T3, 40, fuerte=88)
            if nivel >= 4:
                O.taiko.ritmo(tt, "..xx.xx.xx.x", T3 / 2, 58, medio=78)
            if c % 4 == 2:                                   # la ola que rompe
                O.kit.redoble(tt, tt + 2, 59, 16, 70 + 6 * nivel, paso=T3 / 2)
                O.timb.redoble(tt + 1, tt + 2, n("re3"), 30, 80 + 8 * nivel, paso=T3 / 2)
            if c % 4 == 0 and c > 0:
                O.kit.pon(tt, 4, 57, 62 + 7 * nivel)

    def sirena(t, nivel):
        """nivel 1 = coro de mujeres solo; 2 = con violines; 3 = furia: metales y coro completo."""
        H.pon(t, ARM_S)
        olas(t, 16, nivel if nivel < 3 else 4)
        O.ah.frase(t, SIRENA, vel=98 + 3 * nivel, lig=0.08, vib=0, arco=10)
        if nivel >= 2:
            O.vln.frase(t, SIRENA, vel=84 + 3 * nivel, lig=0.1, vib=0, arco=10)
            O.oh.frase(t, SIRENA, vel=92 + 3 * nivel, tr=-12, lig=0.08, vib=0, arco=10)
        if nivel >= 3:
            O.tpt.frase(t, SIRENA, vel=96, tr=-12, lig=0.05, vib=0, arco=8)
            O.vln.frase(t, SIRENA, vel=90, tr=12, lig=0.1, vib=0, arco=10)
        lamento(t + 6.5, "re4", 1.5, sube=7)
        lamento(t + 14.3, "sol4", 1.7, sube=5)
        lamento(t + 22.5, "la4", 1.5, sube=7)
        lamento(t + 30.3, "re4", 1.6, sube=12)
        return t + 32

    def abismo(t, nivel):
        """Lo profundo: chelos, trombones y órgano al unísono; arriba, la ballena."""
        H.pon(t, ARM_A)
        olas(t, 8, nivel + 1 if nivel == 1 else 4)
        for (pista, tr, v) in [(O.tbn, 0, 104), (O.lentas, 0, 96), (O.tuba, -12, 100), (org, -12, 96), (O.piz, 0, 90)]:
            pista.frase(t, ABISMO, vel=v + 2 * nivel, tr=tr, lig=0.06, vib=0, arco=9, exp=(pista is not org))
        if nivel >= 2:
            O.cor.frase(t, ABISMO, vel=104, tr=0, lig=0.05, vib=0, arco=8)
            O.oh.frase(t, ABISMO, vel=106, lig=0.05, vib=0, arco=8)
        for (a0, z0, a) in H.cambios(t, t + 16):
            O.ah.tenido(a0, z0 - a0, [q + 12 for q in a["ac"][1:]], vel=70 + 6 * nivel, v0=70, v1=112, v2=80)
        lamento(t + 2.2, "re5", 1.7, sube=5)
        lamento(t + 6.2, "la4", 1.7, sube=7)
        lamento(t + 10.2, "sib4", 1.7, sube=5)
        lamento(t + 13.6, "re5", 2.2, sube=12, vel=104)
        O.timb.redoble(t + 14, t + 16, n("re3"), 40, 116, paso=T3 / 2)
        return t + 16

    def entrada(t):
        fin = O.entrada(t, 6.0, "sol1", "sol2+re3+lab3", semilla=27, remolino_db=-22.0)
        p.extra(t, gran_gong, nivel=-17.0, sala=0.5)
        org.tenido(t + 0.5, 5.5, "sol1+sol2+re3+sol3+lab3", vel=84, v0=40, v1=127)
        lamento(t + 1.0, "re4", 2.4, sube=7, vel=104)
        lamento(t + 3.6, "sol4", 2.3, sube=12, vel=108)
        for i in range(12):                                  # la primera ola se levanta
            O.vc.pon(t + 4 + i * T3 / 2, 0.3, n("sol2") + [0, 7, 12, 15, 19, 24, 27, 31, 36, 31, 27, 24][i], 60 + 5 * i)
        return fin

    def enfurece(t):
        fin = O.furia(t, 5.0, "sol1", "sol2+re3+sol3", "sol4+sib4+re5", semilla=29)
        p.extra(t + 0.75, gran_gong, nivel=-16.0, sala=0.5)
        lamento(t + 1.2, "sol4", 3.6, sube=12, vel=112)
        return fin

    def calma(t):
        for (nom, f, niv) in [("sirena", sirena, 1), ("abismo", abismo, 1), ("sirena2", sirena, 2)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", sirena, 3), ("Fabism", abismo, 2), ("Ftodos", sirena, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=77, tr_furia=0, x_calma=6, x_furia=6,
                     pulsos_furia=5, hueco=1.5, entrada_furia=enfurece)


# =====================================================================================
#  DRAGÓN DE JADE — La hirajoshi (la si do mi fa), 140 ppm.  Koto y shamisen en ostinato,
#  shakuhachi, conjunto de taikos, gong y cuerdas.
# =====================================================================================
def jefe_dragon():
    p = Pieza("JefeDragon", 140, "La hirajoshi", "Dragón de jade en la cima: koto y shamisen en ostinato, shakuhachi "
              "que canta con quiebros, conjunto de taikos, gong y cuerdas al unísono",
              objetivo=-13.0, sala=2.2, semilla=101)
    O = Orq(p, canto=-17.5, cuerdas=-20.0, color=-20.5, tambores=-17.5, kit=-24.0, bajo=-22.0, metales=-19.5, coro=-21.5)
    shak = p.pista("shakuhachi", 77, "canto", pan=-0.05, bend=2)
    koto = p.pista("koto", 107, "color", pan=-0.3)
    sham = p.pista("shamisen", 106, "color", pan=0.3)
    p.melodia = shak
    p.cantos = [O.cor]
    gran_gong = gong(6.0, base=92.0, semilla=6)
    H = Armonia(p, {
        "La5": ([9, 4, 0, 11], "la1", "la3 mi4 la4 si4 do5 si4 la4 mi4", "la3+mi4+la4"),
        "Fa": ([5, 9, 0, 4], "fa1", "fa3 do4 mi4 fa4 la4 fa4 mi4 do4", "fa3+do4+fa4"),
        "Mi": ([4, 11, 9, 5], "mi2", "mi3 si3 mi4 fa4 si4 fa4 mi4 si3", "mi3+si3+mi4")})
    TEMA = ("mi5:2 fa5:.5 mi5:.5 do5:1 | si4:1 do5:1 la4:2 | mi5:2 fa5:.5 mi5:.5 la5:1 | si5:1.5 do6:.5 mi6:2 | "
            "do6:1.5 si5:.5 la5:1 fa5:1 | mi5:3 la5:.5 mi5:.5 | fa5:1 mi5:1 do5:1 si4:1 | la4:4")
    TEMA_SHAK = ("fa5>mi5:2 fa5:.5 mi5:.5 do5:1 | si4:1 do5:1 si4>la4:2 | fa5>mi5:2 fa5:.5 mi5:.5 la5:1 | do6>si5:1.5 do6:.5 mi6:2 | "
                 "do6:1.5 si5:.5 la5:1 fa5:1 | fa5>mi5:3 la5:.5 mi5:.5 | fa5:1 mi5:1 do5:1 si4:1 | si4>la4:4")
    TEMA_MET = TEMA.replace("do6:.5 mi6:2", "do6:.5 si5:2")      # los metales no suben al mi agudo
    ARM_T = "La5:4 La5:4 Fa:4 Mi:4 Fa:4 La5:4 Fa:3 Mi:1 La5:4"
    LUNA = ("la4:1 do5:.5 si4:.5 mi5:2 | fa5:1.5 mi5:.5 do5:2 | la4:1 do5:.5 mi5:.5 la5:2 | si5:1.5 la5:.5 fa5:2 | "
            "mi5:1 fa5:.5 la5:.5 do6:2 | si5:1 la5:1 fa5:1 la5:1 | mi5:1 do5:1 fa5:1 si5:1 | la5:4")
    ARM_L = "La5:4 Fa:4 La5:4 Mi:4 Fa:4 Mi:4 Fa:2 Mi:2 La5:4"

    def conjunto(t, compases, nivel):
        """Koto en corcheas, shamisen a contratiempo y los taikos: grande, mediano y el pequeño que no para."""
        for c in range(compases):
            tt = t + 4 * c
            for i in range(8):
                a = H.en(tt + i * 0.5)
                koto.pon(tt + i * 0.5, 0.7, a["ns"][i], (92 if i in (0, 4) else 72) + 2 * nivel)
                if nivel >= 3:
                    koto.pon(tt + i * 0.5 + 0.25, 0.3, a["ns"][i] + 12, 60 + 2 * nivel)
            a = H.en(tt)
            if nivel >= 2:
                sham.ritmo(tt, "x..x..x.x..x.x..", 0.25, a["ac"][0] + 12, medio=84 + 2 * nivel, dur=0.3)
                sham.ritmo(tt, "..x..x....x...xx", 0.25, a["ac"][1] + 12, medio=74 + 2 * nivel, dur=0.3)
            for (dt, v) in [(0, 108), (2, 100), (3.5, 80), (3.75, 86)]:
                O.grave(tt + dt, 0.5 if dt < 3 else 0.2, H.en(tt + dt)["r"], v + nivel, corto=dt >= 3)
            O.taiko.ritmo(tt, "X.......X.....x.", 0.25, 43, fuerte=104 + 3 * nivel, medio=84)
            O.taiko.ritmo(tt, "..x.x.x...x.x.xx", 0.25, 53, medio=78 + 3 * nivel)
            O.kit.ritmo(tt, "....x.......x...", 0.25, 77, medio=70)
            if nivel >= 2:
                O.taiko.ritmo(tt, "xxoxxxoxxxoxxxox", 0.25, 65, medio=70 + 3 * nivel, flojo=52)
            if nivel >= 3:
                O.bombo.ritmo(tt, "X.......X.......", 0.25, 43, fuerte=102)
                for q in a["ac"][:2]:
                    O.tbn.pon(tt, 1.5, q, 96)
                O.tuba.pon(tt, 1.5, a["r"], 96)
            if nivel >= 4:
                O.tom.ritmo(tt, "X..X..X.X..X.X..", 0.25, 50, fuerte=96)
                O.timb.ritmo(tt, "X.......X.......", 0.25, a["r"] + 12 if a["r"] < 40 else a["r"], fuerte=100)
            if c % 4 == 3:
                for i, q in enumerate([65, 65, 58, 58, 53, 53, 46, 43]):
                    O.taiko.pon(tt + 2 + i * 0.25, 0.3, q, 86 + 4 * i)
            if c % 8 == 0 and nivel >= 2:
                p.extra(tt, gran_gong, nivel=-23.0 + nivel, sala=0.4)

    def tema(t, nivel):
        """nivel 1 = shakuhachi solo; 2 = con cuerdas; 3 = todos; 4 = furia."""
        H.pon(t, ARM_T)
        conjunto(t, 8, nivel)
        shak.frase(t, TEMA_SHAK, vel=100 + nivel, lig=0.05, vib=56, arco=9)
        if nivel >= 2:
            O.vln.frase(t, TEMA, vel=86 + 3 * nivel, lig=0.07, vib=0, arco=8)
            O.vla.frase(t, TEMA, vel=86 + 3 * nivel, tr=-12, lig=0.07, vib=0, arco=8)
        if nivel >= 3:
            O.cor.frase(t, TEMA_MET, vel=100, tr=-12, lig=0.03, vib=0, arco=8)
            O.vc.frase(t, TEMA, vel=92, tr=-24, lig=0.05, vib=0, arco=8)
            for (a0, z0, a) in H.cambios(t, t + 32):
                O.trem.tenido(a0, z0 - a0, [q + 24 for q in a["ac"][1:]], vel=70, v0=80, v1=112, v2=86)
        if nivel >= 4:
            O.tpt.frase(t, TEMA_MET, vel=98, tr=0, lig=0.03, vib=0, arco=8)
            O.oh.frase(t, TEMA, vel=106, tr=-12, lig=0.03, vib=0, arco=6)
        return t + 32

    def luna(t, nivel):
        """La puerta de luna: cuerdas y cornos suben por la escala; el shakuhachi contesta."""
        H.pon(t, ARM_L)
        conjunto(t, 8, 2 if nivel == 1 else 4)
        for (pista, tr, v) in [(O.lentas, 12, 92), (O.vla, 0, 90), (O.cor, -12, 100), (O.vc, -12, 92)]:
            pista.frase(t, LUNA, vel=v + 2 * nivel, tr=tr, lig=0.07, vib=0, arco=9)
        if nivel >= 2:
            O.tpt.frase(t, LUNA, vel=96, lig=0.04, vib=0, arco=8)
            O.oh.frase(t, LUNA, vel=104, tr=-12, lig=0.04, vib=0, arco=8)
            O.ah.frase(t, LUNA, vel=100, lig=0.04, vib=0, arco=8)
        shak.frase(t + 2, "mi6:.25 fa6 mi6 do6 si5:1", vel=96, lig=0.03, vib=30)
        shak.frase(t + 6, "la5:.25 si5 do6 mi6:.25 fa6>mi6:1", vel=96, lig=0.03, vib=30)
        shak.frase(t + 10, "la5:.25 do6 mi6 fa6 mi6:1", vel=96, lig=0.03, vib=30)
        shak.frase(t + 14, "do6:.25 si5 la5 fa5 mi5:1", vel=96, lig=0.03, vib=30)
        shak.frase(t + 22, "fa6>mi6:1 do6:.5 si5:.5", vel=98, lig=0.03, vib=30)
        shak.frase(t + 28, "la5:.5 do6 mi6 fa6:.5 mi6:2", vel=100, lig=0.03, vib=40)
        p.extra(t, gran_gong, nivel=-21.0, sala=0.4)
        O.timb.redoble(t + 30, t + 32, n("mi3"), 50, 116, paso=0.125)
        return t + 32

    def solo_taikos(t):
        """Ocho compases de taikos solos con gritos del coro y el koto."""
        H.pon(t, "La5:16 Fa:8 Mi:8")
        for c in range(8):
            tt = t + 4 * c
            O.taiko.ritmo(tt, "X..X..X.X..X.X.." if c % 2 == 0 else "X.XX.XX.X.X.XXXX", 0.25, 43, fuerte=112)
            O.taiko.ritmo(tt, "xxoxxxoxxxoxxxox", 0.25, 65, medio=80, flojo=58)
            O.taiko.ritmo(tt, ".xx.xx.x.xx.x.xx" if c % 2 == 0 else "..x...x...x...x.", 0.25, 54, medio=90)
            O.bombo.ritmo(tt, "X.......X.......", 0.25, 43, fuerte=106)
            O.grave(tt, 1.0, H.en(tt)["r"], 108)
            a = H.en(tt)
            for i in range(8):
                koto.pon(tt + i * 0.5, 0.7, a["ns"][i], 84)
            if c % 2 == 1:
                O.oh.frase(tt + 2, "la3+mi4:.5! la3+mi4:.5 -:.5 la3+mi4:.5!", vel=112, lig=0, vib=0, exp=False)
            if c >= 4:
                O.tbn.tenido(tt, 4, [a["r"] + 12, a["r"] + 19], vel=90 + 4 * (c - 4), v0=60, v1=124)
        p.extra(t, gran_gong, nivel=-19.0, sala=0.4)
        shak.frase(t + 16, "do6:3 si5:.5 la5:.5 | fa5:2 mi5:2 | fa5>mi5:2 fa5:1 si5:1 | do6>si5:3 mi6:1", vel=102, lig=0.05, vib=56, crece=10)
        O.taiko.redoble(t + 30, t + 32, [43, 53], 80, 124, paso=0.125)
        return t + 32

    def entrada(t):
        fin = O.entrada(t, 12.0, "la1", "la2+mi3+sib3", semilla=31)
        p.extra(t, gran_gong, nivel=-15.0, sala=0.5)
        # los taikos se aceleran poco a poco
        tt, paso, i = t + 1.5, 1.6, 0
        while tt < t + 11.9:
            O.taiko.pon(tt, 0.5, 43 if i % 2 == 0 else 53, 64 + min(50, 3 * i))
            tt += paso
            paso = max(0.125, paso * 0.82)
            i += 1
        shak.pon(t + 3, 5.0, n("mi5"), 100)
        shak.desliza(t + 3, t + 3.6, -2.0, 0.0)
        shak.desliza(t + 7.2, t + 8.0, 0.0, -1.0)
        shak.bends.append([t + 8.1, 0.0])
        shak.rampa(t + 3, t + 8, 11, 70, 127)
        shak.rampa(t + 5, t + 8, 1, 0, 80)
        shak.cc(t + 8.1, 1, 0)
        shak.cc(t + 8.1, 11, 104)
        koto.frase(t + 8, "la3:.25 mi4 la4 si4 do5 mi5 fa5 la5 si5 do6 mi6 fa6:1", vel=80, lig=0.5, exp=False, vib=0, crece=20)
        return fin

    def enfurece(t):
        fin = O.furia(t, 8.0, "la1", "la2+mi3+la3", "la3+mi4+la4", semilla=33)
        p.extra(t + 0.75, gran_gong, nivel=-15.0, sala=0.5)
        return fin

    def calma(t):
        for (nom, f, niv) in [("solo", tema, 1), ("cuerd", tema, 2), ("luna", luna, 1), ("todos", tema, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        p.marca(t, "F1")
        t = tema(t, 4)
        p.marca(t, "Fluna")
        t = luna(t, 2)
        p.marca(t, "Ftaiko")
        t = solo_taikos(t)
        p.marca(t, "Ftodos")
        return tema(t, 4)

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=144, tr_furia=2, x_calma=12, x_furia=12,
                     pulsos_furia=8, hueco=2.0, entrada_furia=enfurece)


TEMAS = {"JefeFenix": jefe_fenix, "JefeLeviatan": jefe_leviatan, "JefeDragon": jefe_dragon}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
