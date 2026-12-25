# -*- coding: utf-8 -*-
"""Los jefes, segunda parte: Alba, Autómata y Señor de la Guerra.
Uso:  python temas_jefes2.py JefeAlba"""
import sys
from taller_musica import *
from jefes_comun import Orq, Armonia, arma_jefe


# =====================================================================================
#  ALBA — espada viviente de luz.  Duelo noble: Si menor que se abre a Re mayor, 156 ppm.
#  Violín solista, cuerdas en semicorcheas, órgano, clave y campanas.
# =====================================================================================
def jefe_alba():
    p = Pieza("JefeAlba", 156, "Si menor", "Duelo noble con una espada de luz: violín solista sobre cuerdas en "
              "semicorcheas, órgano y campanas; el segundo tema se abre a Re mayor",
              objetivo=-13.0, sala=2.8, semilla=51)
    O = Orq(p, canto=-17.5, cuerdas=-19.0, color=-22.0, tambores=-20.0, kit=-25.0, bajo=-22.0, metales=-18.5, coro=-21.0)
    p.grupo("organo", nivel=-22.5, sala=0.4, pa=60, pb=7000)
    vsolo = p.pista("violín solista", 40, "canto", pan=-0.05)
    org = p.pista("órgano", 19, "organo")
    clave = p.pista("clave", 6, "color", pan=0.3)
    camp = p.pista("campanas tubulares", 14, "color", pan=-0.3)
    iglesia = p.pista("campana de iglesia", 14, "color", banco=8, pan=0.0)
    p.melodia = vsolo
    p.cantos = [O.cor]
    H = Armonia(p, {
        "Sim": ([11, 2, 6], "si1", "si3 re4 fa#4 si4", "si3+re4+fa#4"),
        "Mim": ([4, 7, 11, 2], "mi2", "si3 mi4 sol4 si4", "si3+mi4+sol4"),
        "Sol": ([7, 11, 2], "sol1", "si3 re4 sol4 si4", "si3+re4+sol4"),
        "Fa#": ([6, 10, 1, 4], "fa#1", "la#3 do#4 fa#4 la#4", "la#3+do#4+fa#4"),
        "Re": ([2, 6, 9], "re2", "la3 re4 fa#4 la4", "la3+re4+fa#4"),
        "La": ([9, 1, 4], "la1", "la3 do#4 mi4 la4", "la3+do#4+mi4"),
        "Fa#m": ([6, 9, 1], "fa#1", "la3 do#4 fa#4 la4", "la3+do#4+fa#4")})
    TEMA = ("fa#5:1.5 si5:.5 la5:1 sol5:.5 fa#5:.5 | mi5:1.5 fa#5:.5 re5:2 | fa#5:1.5 si5:.5 do#6:1 re6:1 | "
            "do#6:1.5 si5:.5 la#5:2 | re6:1.5 la5:.5 fa#6:1 mi6:.5 re6:.5 | do#6:1.5 mi6:.5 la6:1 mi6:1 | "
            "si5:1 mi6:1 do#6:.5 si5:.5 la#5:1 | si5:3 -:1")
    ARM_T = "Sim:2 Re:2 Mim:2 Sol:2 Sim:4 Fa#:4 Re:4 La:4 Mim:2 Fa#:2 Sim:4"
    LUZ = ("re5:2 fa#5:1 la5:1 | si5:1.5 re6:.5 la5:2 | mi5:2 sol5:1 si5:1 | do#6:1.5 mi6:.5 la5:2 | "
           "fa#5:2 la5:1 do#6:1 | re6:1.5 fa#6:.5 si5:2 | si5:1 sol5:1 mi6:1.5 re6:.5 | do#6:2 la#5:2")
    # los cornos cantan lo mismo sin los saltos agudos
    LUZ_COR = ("re5:2 fa#5:1 la5:1 | si5:1.5 la5:.5 la5:2 | mi5:2 sol5:1 si5:1 | do#6:1.5 la5:.5 la5:2 | "
               "fa#5:2 la5:1 do#6:1 | re6:1.5 do#6:.5 si5:2 | si5:1 sol5:1 mi6:1.5 re6:.5 | do#6:2 la#5:2")
    ARM_L = "Re:4 Sol:2 Re:2 Mim:4 La:4 Fa#m:4 Sim:4 Sol:2 Mim:2 Fa#:4"

    def motor(t, compases, nivel):
        """Cuerdas en semicorcheas, bajo que salta de octava, clave, órgano y timbales."""
        for c in range(compases):
            tt = t + 4 * c
            for i in range(16):
                a = H.en(tt + i * 0.25)
                ns = a["ns"]
                acento = i % 4 == 0
                O.vla.pon(tt + i * 0.25, 0.16, ns[0] if i % 2 == 0 else ns[2], (88 if acento else 68) + 2 * nivel)
                if nivel >= 2:
                    O.vln.pon(tt + i * 0.25, 0.16, (ns[1] if i % 2 == 0 else ns[3]) + 12, (84 if acento else 64) + 2 * nivel)
            for i in range(8):
                a = H.en(tt + i * 0.5)
                O.grave(tt + i * 0.5, 0.5, a["r"] + (12 if i % 2 else 0), (98 if i % 4 == 0 else 84) + 2 * nivel, corto=True)
            for (a0, z0, a) in H.cambios(tt, tt + 4):
                clave.rasgueo(a0, a["ns"], 1.0, vel=80, sep=0.03)
                if z0 - a0 > 2.5:
                    clave.rasgueo(a0 + 2, a["ns"][1:], 1.0, vel=70, sep=0.03)
                if nivel >= 2:
                    org.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 24] + a["ac"], vel=70 + 4 * nivel, v0=96, v1=110)
                if nivel >= 4:
                    O.oh.tenido(a0, z0 - a0, a["ac"], vel=88, v0=92, v1=120, v2=96)
                    O.ah.tenido(a0, z0 - a0, [q + 12 for q in a["ac"]], vel=84, v0=92, v1=120, v2=96)
            if nivel >= 3:
                r = H.en(tt)["r"]
                O.timb.ritmo(tt, "X...x.x.X...x.xx" if c % 2 else "X...x.x.X.x.X...", 0.25, r + 12 if r < 40 else r, fuerte=100, medio=80)
                O.bombo.ritmo(tt, "X.......X.......", 0.25, 43, fuerte=96 + 3 * nivel)
            if nivel >= 4:
                O.taiko.ritmo(tt, "x.xxx.xxx.xxx.xx", 0.25, 55, medio=82)
                O.kit.ritmo(tt, "....X.......X...", 0.25, 40, fuerte=96)
            if c % 4 == 0 and nivel >= 2:
                camp.pon(tt, 4, H.en(tt)["ac"][2], 92)
                O.kit.pon(tt, 3, 57, 70 + 6 * nivel)

    def tema(t, nivel):
        """nivel 1 = violín solo; 2 = con violines y órgano; 3 = todos; 4 = furia; 5 = violín solo sobre coro."""
        H.pon(t, ARM_T)
        if nivel == 5:
            for (a0, z0, a) in H.cambios(t, t + 32):
                O.oh.tenido(a0, z0 - a0, a["ac"], vel=80, v0=84, v1=112, v2=88)
                O.ah.tenido(a0, z0 - a0, [q + 12 for q in a["ac"]], vel=76, v0=84, v1=112, v2=88)
                org.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 24], vel=70, v0=90, v1=104)
                camp.pon(a0, 4, a["ac"][2], 88)
                O.grave(a0, z0 - a0, a["r"], 88)
                clave.arpegio(a0, [q + 12 for q in a["ns"]], 0.25, z0 - a0, vel=70, forma=[0, 1, 2, 3, 2, 1])
            vsolo.frase(t, TEMA, vel=104, lig=0.06, vib=52, arco=10)
            O.timb.redoble(t + 28, t + 32, n("fa#2") + 12, 40, 112, paso=0.125)
            O.kit.redoble(t + 28, t + 32, 59, 20, 90, paso=0.125)
            return t + 32
        motor(t, 8, nivel)
        vsolo.frase(t, TEMA, vel=100 + nivel, lig=0.05, vib=46, arco=10)
        if nivel >= 2:
            O.cor.frase(t, "fa#4:4 | sol4:2 re4:2 | fa#4:4 | fa#4:2 mi4:2 | fa#4:4 | mi4:2 la4:2 | sol4:2 fa#4:2 | fa#4:3", vel=84 + 2 * nivel, lig=0.08, vib=0)
        if nivel >= 3:
            O.tpt.frase(t, TEMA, vel=90 + nivel, tr=-12, lig=0.03, vib=0, arco=8)
            O.lentas.frase(t, TEMA, vel=84, lig=0.1, vib=0, arco=8)
        if nivel >= 4:
            O.ah.frase(t, TEMA, vel=100, tr=-12, lig=0.03, vib=0, arco=6)
            camp.frase(t, "fa#5:4 | mi5:2 re5:2 | fa#5:4 | do#6:2 la#5:2 | re6:4 | do#6:2 mi6:2 | si5:2 do#6:1 la#5:1 | si5:3",
                       vel=92, tr=-12, lig=1.0, exp=False, vib=0)
        return t + 32

    def luz(t, nivel):
        """El segundo tema, en Re mayor: cornos y cuerdas cantan, el violín solista revolotea encima."""
        H.pon(t, ARM_L)
        motor(t, 8, min(nivel + 1, 4) if nivel < 3 else 4)
        O.cor.frase(t, LUZ_COR, vel=102 + 2 * nivel, tr=-12 if nivel < 3 else -24, lig=0.07, vib=0, arco=10)
        for (pista, tr, v) in [(O.lentas, 0, 90), (O.vc, -12, 90)]:
            pista.frase(t, LUZ, vel=v + 2 * nivel, tr=tr, lig=0.07, vib=0, arco=10)
        if nivel >= 2:
            O.tpt.frase(t, LUZ_COR, vel=94, tr=-12, lig=0.04, vib=0, arco=8)
            O.tbn.frase(t, LUZ_COR, vel=90, tr=-24, lig=0.04, vib=0, arco=8)
        if nivel >= 3:
            O.ah.frase(t, LUZ, vel=102, tr=-12, lig=0.03, vib=0, arco=6)
            O.oh.frase(t, LUZ, vel=100, tr=-24, lig=0.03, vib=0, arco=6)
        # revoloteo del violín: arpegios en semicorcheas que suben y bajan
        for (a0, z0, a) in H.cambios(t, t + 32):
            ns = [q + 12 for q in a["ns"]] + [a["ns"][0] + 24, a["ns"][1] + 24]
            vsolo.arpegio(a0, ns, 0.25, z0 - a0, vel=86 + 2 * nivel, forma=[0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 2, 3, 4, 3, 2, 1], dur=0.3)
            if nivel >= 2:
                camp.pon(a0, 4, a["ac"][2], 90)
        vsolo.rampa(t, t + 0.1, 11, 96, 96)
        return t + 32

    def entrada(t):
        fin = O.entrada(t, 14.0, "si1", "si3+fa#4+do5", semilla=13)
        iglesia.pon(t, 8, n("si3"), 112)
        iglesia.pon(t + 6, 8, n("fa#4"), 104)
        org.tenido(t + 1, 13, "si2+fa#3+si3+do#4+fa#4", vel=84, v0=30, v1=127)
        # escalas de cuerdas que suben en semicorcheas
        esc = [n(x) for x in "si3 do#4 re4 mi4 fa#4 sol4 la#4 si4 do#5 re5 mi5 fa#5 sol5 la#5 si5 do#6".split()]
        for i in range(32):
            O.vln.pon(t + 6 + i * 0.25, 0.2, esc[max(0, i - 16)] + (0 if i >= 16 else [0, 3, 0, 7][i % 4]), 56 + 2 * i)
            O.vla.pon(t + 6 + i * 0.25, 0.2, esc[max(0, i - 16)] - 12 + (0 if i >= 16 else [0, 3, 0, 7][i % 4]), 56 + 2 * i)
        vsolo.frase(t + 10, "si5:.25 re6 fa#6 re6 si6 fa#6 re6 si5 do#6 mi6 sol6 mi6 la#5 do#6 fa#6 la#6", vel=96, lig=0.02, vib=0, crece=14)
        return fin

    def calma(t):
        for (nom, f, niv) in [("solo", tema, 1), ("órgano", tema, 2), ("luz", luz, 1), ("todos", tema, 3), ("luz2", luz, 2)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", tema, 4), ("Fluz", luz, 3), ("Fsolo", tema, 5), ("Fluz2", luz, 3), ("Ftodos", tema, 4)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=164, tr_furia=2, x_calma=16, x_furia=16,
                     pulsos_furia=10, hueco=3.0,
                     entrada_furia=lambda t: O.furia(t, 10.0, "si1", "si2+fa#3+si3", "si3+re4+fa#4"))


# =====================================================================================
#  AUTÓMATA — máquina oxidada.  Do# menor en 7/8 (2+2+3), 136 ppm.  Yunques, bajo que
#  martilla, campanas tubulares y cuerdas cortadas.
# =====================================================================================
def jefe_automata():
    p = Pieza("JefeAutomata", 136, "Do# menor", "Máquina oxidada en 7/8: yunques y placas de metal, bajo que martilla, "
              "campanas tubulares, cuerdas cortadas y un tema de metales que cojea a propósito",
              compas=3.5, objetivo=-13.0, sala=1.9, semilla=61)
    O = Orq(p, canto=-18.0, metales=-17.5, cuerdas=-20.5, color=-21.0, tambores=-19.5, kit=-23.0, bajo=-21.5, coro=-21.5)
    camp = p.pista("campanas tubulares", 14, "color", pan=-0.3)
    acero = p.pista("tambores de acero", 114, "color", pan=0.3)
    bsin = p.pista("bajo de máquina", 38, "bajo", pan=0.0, vol=84)
    p.melodia = O.tpt
    yunque_g = metal(dur=1.0, base=430.0, semilla=9, caida=0.26)
    yunque_a = metal(dur=0.7, base=940.0, semilla=10, caida=0.15)
    placa = metal(dur=2.5, base=190.0, semilla=12, brillo=0.92, caida=0.8)
    vapor = remolino(0.9, f0=1800, f1=9500, semilla=14, sube=False)
    C = 3.5
    H = Armonia(p, {
        "Do#m": ([1, 4, 8], "do#2", "do#4 mi4 sol#4 do#5", "do#4+mi4+sol#4"),
        "La": ([9, 1, 4], "la1", "do#4 mi4 la4 do#5", "do#4+mi4+la4"),
        "Sol#": ([8, 0, 3, 6], "sol#1", "do4 re#4 fa#4 sol#4", "do4+re#4+fa#4"),
        "Mi": ([4, 8, 11], "mi2", "si3 mi4 sol#4 si4", "si3+mi4+sol#4"),
        "Fa#m": ([6, 9, 1], "fa#1", "do#4 fa#4 la4 do#5", "do#4+fa#4+la4"),
        "Do": ([0, 4, 7], "do2", "do4 mi4 sol4 do5", "do4+mi4+sol4"),
        "Si": ([11, 3, 6], "si1", "si3 re#4 fa#4 si4", "si3+re#4+fa#4"),
        "Sib": ([10, 2, 5], "sib1", "sib3 re4 fa4 sib4", "sib3+re4+fa4")})
    VAIVEN = {"Do#m": [0, 0, None, 0, None, 3, 2], "Fa#m": [0, 0, None, 0, None, 3, 2]}
    MAYOR = [0, 0, None, 0, None, 4, 2]
    TEMA = ("do#5:1 sol#5:1 fa#5:.5 mi5:1 | re#5:1 mi5:1 do#5:1.5 | do#5:1 sol#5:1 la5:.5 sol#5:1 | fa#5:1 mi5:1 re#5:1.5 | "
            "mi5:1 si5:1 la5:.5 sol#5:1 | fa#5:1 la5:1 do#6:1.5 | sol#5:1 fa#5:1 mi5:.5 re#5:1 | do#5:3.5")
    TEMA_TBN = TEMA.replace("fa#5:1 la5:1 do#6:1.5", "fa#5:1 la5:1 fa#5:1.5")     # sin el do# agudo
    ARM_T = "Do#m:3.5 Do#m:3.5 La:3.5 Sol#:3.5 Mi:3.5 Fa#m:3.5 Sol#:3.5 Do#m:3.5"
    FIG = "do#5:1 sol#5:1 mi5:1.5 | do5:1 sol5:1 mi5:1.5 | si4:1 fa#5:1 re#5:1.5 | sib4:1 fa5:1 re5:1.5"

    def maquina(t, compases, nivel, v0=0, v1=0):
        """El motor: bajo que martilla 2+2+3, yunques, tic-tac y cuerdas cortadas."""
        for c in range(compases):
            tt = t + C * c
            dv = int(v0 + (v1 - v0) * c / max(1, compases - 1))
            for i in range(7):
                a = H.en(tt + i * 0.5)
                off = VAIVEN.get(a["nombre"], MAYOR)[i]
                if off is None:
                    continue
                fuerte = i in (0, 3)
                O.grave(tt + i * 0.5, 0.5, a["r"] + off, (106 if fuerte else 90) + nivel + dv, corto=True)
                if nivel >= 2:
                    bsin.pon(tt + i * 0.5, 0.3, a["r"] + off + 12, (100 if fuerte else 84) + dv)
            p.extra(tt, yunque_g, nivel=-21.0 + nivel + dv * 0.2, sala=0.25)
            p.extra(tt + 2, yunque_g, nivel=-22.5 + nivel + dv * 0.2, sala=0.25)
            p.extra(tt + 1, yunque_a, nivel=-24.0 + nivel + dv * 0.2, sala=0.25)
            if nivel >= 3:
                p.extra(tt + 3, yunque_a, nivel=-24.0 + nivel, sala=0.25)
            O.kit.ritmo(tt, "xoxoxoxoxoxoxo", 0.25, 76, medio=62 + nivel * 2 + dv, flojo=44 + dv)
            O.bombo.ritmo(tt, "X.......X..x..", 0.25, 43, fuerte=98 + 2 * nivel + dv, medio=80 + dv)
            if nivel >= 2:
                O.kit.ritmo(tt, "....X.......X.", 0.25, 40, fuerte=92 + 2 * nivel)
                O.taiko.ritmo(tt, "X...x...X.x.x.", 0.25, 50, fuerte=96 + 2 * nivel, medio=78)
                for i in (0, 2, 4):
                    a = H.en(tt + i * 0.5)
                    for k, q in enumerate(a["ac"]):
                        O.vln.pon(tt + i * 0.5, 0.2, q + 12, 92 + nivel)
                        O.vla.pon(tt + i * 0.5, 0.2, q, 88 + nivel)
            if nivel >= 3:
                a = H.en(tt + 2.5)
                for i in (10, 11, 12, 13):
                    for q in a["ac"]:
                        O.vln.pon(tt + i * 0.25, 0.14, q + 12, 76 + 3 * (i - 10))
                r = H.en(tt)["r"]
                O.timb.ritmo(tt, "X.......X.....", 0.25, r + 12 if r < 40 else r, fuerte=100)
                O.kit.ritmo(tt, "..o...o...o.o.", 0.25, 56, flojo=64)
            if nivel >= 4:
                O.taiko.ritmo(tt, "..xx..xx..xxxx", 0.25, 60, medio=80)
            if c % 8 == 0 and nivel >= 2:
                O.kit.pon(tt, 3, 57, 78 + 4 * nivel)
            if c % 4 == 3:
                p.extra(tt + 2.5, vapor, nivel=-25.0 + nivel, sala=0.3)

    def tema(t, nivel):
        """nivel 1 = trombones; 2 = trompetas y cornos; 3 = todos; 4 = furia; 5 = coro."""
        H.pon(t, ARM_T)
        maquina(t, 8, min(nivel, 4))
        if nivel == 1:
            O.tbn.frase(t, TEMA_TBN, vel=108, tr=-12, lig=0.02, vib=0, arco=7)
            O.tpt.frase(t, TEMA, vel=58, lig=0.02, vib=0, arco=5)       # sombra lejana
            camp.frase(t, "do#5:3.5 | - | do#5:3.5 | re#5:3.5 | mi5:3.5 | - | re#5:3.5 | do#5:3.5", vel=84, tr=-12, lig=1, exp=False, vib=0)
            return t + 8 * C
        if nivel == 5:
            O.oh.frase(t, TEMA, vel=108, tr=-12, lig=0.03, vib=0, arco=6)
            O.ah.frase(t, TEMA, vel=104, lig=0.03, vib=0, arco=6)
            O.tpt.frase(t, TEMA, vel=70, lig=0.02, vib=0, arco=5)
            camp.frase(t, TEMA, vel=96, tr=-12, lig=0.6, exp=False, vib=0)
            acero.frase(t, TEMA, vel=90, suelto=True, exp=False, vib=0)
            return t + 8 * C
        O.tpt.frase(t, TEMA, vel=98 + 2 * nivel, lig=0.02, vib=0, arco=7)
        O.cor.frase(t, TEMA, vel=98 + 2 * nivel, tr=-12, lig=0.02, vib=0, arco=7)
        camp.frase(t, TEMA, vel=90, tr=-12, lig=0.6, exp=False, vib=0)
        # el acero contesta en los finales de compás
        acero.frase(t + 5.5, "sol#5:.25 mi5 do#5 mi5 sol#5:.5", vel=88, suelto=True, exp=False, vib=0)
        acero.frase(t + 12.5, "fa#5:.25 re#5 do5 re#5 fa#5:.5", vel=88, suelto=True, exp=False, vib=0)
        acero.frase(t + 19.5, "la5:.25 fa#5 do#5 fa#5 la5:.5", vel=88, suelto=True, exp=False, vib=0)
        if nivel >= 3:
            O.tbn.frase(t, TEMA_TBN, vel=100, tr=-12, lig=0.02, vib=0, arco=7)
            O.lentas.frase(t, TEMA, vel=90, lig=0.08, vib=0, arco=7)
            for (a0, z0, a) in H.cambios(t, t + 8 * C):
                O.oh.tenido(a0, z0 - a0, a["ac"], vel=80 + 3 * nivel, v0=88, v1=118, v2=92)
        if nivel >= 4:
            O.ah.frase(t, TEMA, vel=100, tr=0, lig=0.03, vib=0, arco=6)
            acero.arpegio(t, H.en(t)["ns"], 0.25, 0.01, vel=1)
        return t + 8 * C

    def quiebre(t, nivel):
        """La máquina se descompone: acordes que bajan por semitonos, y luego acumula presión."""
        H.pon(t, "Do#m:3.5 Do:3.5 Si:3.5 Sib:3.5 Do#m:3.5 Do:3.5 Si:3.5 Sib:3.5 Sol#:14")
        maquina(t, 4, 1)
        maquina(t + 4 * C, 4, 2)
        camp.frase(t, FIG, vel=96, tr=-12, lig=0.8, exp=False, vib=0)
        camp.frase(t + 4 * C, FIG, vel=100, tr=-12, lig=0.8, exp=False, vib=0)
        O.piz.frase(t, FIG, vel=88, suelto=True, exp=False, vib=0)
        acero.frase(t + 4 * C, FIG, vel=92, suelto=True, exp=False, vib=0)
        O.cor.frase(t + 4 * C, FIG, vel=92, tr=-12, lig=0.04, vib=0)
        for c in range(8):
            a = H.en(t + c * C)
            O.tbn.tenido(t + c * C, C, [a["r"] + 12, a["r"] + 19], vel=84 + 2 * c, v0=70, v1=112)
            for i in range(7):
                acero.pon(t + (4 + c % 4) * C * 0 + c * C + i * 0.5, 0.3, a["ns"][[0, 2, 1, 3, 2, 3, 1][i]] + 12, 60 + 3 * c) if c >= 4 or nivel > 1 else None
        # presión
        u = t + 8 * C
        maquina(u, 4, 3 if nivel == 1 else 4, v0=-14, v1=4)
        O.tbn.tenido(u, 14, "sol#2+re#3", vel=96, v0=50, v1=127)
        O.tuba.tenido(u, 14, "sol#1", vel=96, v0=50, v1=127)
        O.cor.tenido(u + 3.5, 10.5, "do4+fa#4", vel=96, v0=40, v1=127)
        O.tpt.tenido(u + 7, 7, "re#5+fa#5", vel=96, v0=40, v1=127)
        for i in range(28):
            O.trem.pon(u + i * 0.5, 0.55, n("sol#4") + min(i, 24) * 1 - (12 if i >= 12 else 0), 60 + 2 * i)
            if i >= 21:
                p.extra(u + i * 0.5, yunque_a, nivel=-25.0 + (i - 21), sala=0.25)
        O.kit.redoble(u + 7, u + 14, 40, 30, 116, paso=0.125)
        O.timb.redoble(u + 10.5, u + 14, n("sol#2"), 50, 120, paso=0.125)
        p.extra(u + 10.5, remolino(p.seg(u + 14) - p.seg(u + 10.5), f0=500, f1=9000, semilla=17), nivel=-22.0, sala=0.3)
        return t + 12 * C

    def entrada(t):
        fin = O.entrada(t, 10.5, "do#2", "do#3+sol#3+re4", semilla=16)
        p.extra(t, placa, nivel=-15.0, sala=0.4)
        H.pon(t, "Do#m:10.5")
        camp.pon(t, 6, n("do#4"), 110)
        camp.pon(t, 6, n("sol4"), 100)
        camp.pon(t + 7, 4, n("do#4"), 104)
        camp.pon(t + 7, 4, n("re4"), 96)
        # la máquina arranca: primero un tic, luego el martilleo
        O.kit.ritmo(t + 1, "x...x...x.x.x.xxxxxxxxxxxxxxxxxxxxxxxx", 0.25, 76, medio=70)
        for i in range(14):
            O.grave(t + 3.5 + i * 0.5, 0.3, n("do#2") + [0, 0, 12, 0, 12, 3, 2][i % 7], 60 + 4 * i, corto=True)
            bsin.pon(t + 3.5 + i * 0.5, 0.3, n("do#2") + [0, 0, 12, 0, 12, 3, 2][i % 7], 56 + 4 * i)
            if i % 7 in (0, 2, 4):
                p.extra(t + 3.5 + i * 0.5, yunque_g if i % 7 != 2 else yunque_a, nivel=-27.0 + i * 0.5, sala=0.25)
        return fin

    def calma(t):
        for (nom, f, niv) in [("T1", tema, 1), ("T2", tema, 2), ("quiebre", quiebre, 1), ("todos", tema, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", tema, 4), ("Fquieb", quiebre, 2), ("Fcoro", tema, 5), ("Ftodos", tema, 4)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=142, tr_furia=1, x_calma=14, x_furia=14,
                     pulsos_furia=7, hueco=2.5,
                     entrada_furia=lambda t: (p.extra(t + 0.75, placa, nivel=-15.0, sala=0.4),
                                              O.furia(t, 7.0, "do#2", "do#3+sol#3+do#4", "do#4+mi4+sol#4"))[1])


# =====================================================================================
#  SEÑOR DE LA GUERRA — sitio de fortaleza.  Do menor, galope en 12/8 a 140 ppm.
#  Redoblante de marcha, timbales, fanfarria de cornos y trombones, coro de hombres.
# =====================================================================================
def jefe_guerra():
    p = Pieza("JefeGuerra", 140, "Do menor", "Señor de la guerra espectral: galope en 12/8 con redoblante y timbales, "
              "fanfarria de trompetas, cornos y trombones, y coro de hombres que marcha",
              objetivo=-13.0, sala=2.3, semilla=71)
    O = Orq(p, metales=-17.0, cuerdas=-20.5, tambores=-19.0, kit=-19.5, bajo=-22.0, coro=-20.0)
    p.melodia = O.tpt
    p.cantos = [O.oh]
    T3 = 1.0 / 3.0
    H = Armonia(p, {
        "Dom": ([0, 3, 7], "do2", "do4 mib4 sol4 do5", "do4+mib4+sol4"),
        "Lab": ([8, 0, 3], "lab1", "do4 mib4 lab4 do5", "do4+mib4+lab4"),
        "Sib": ([10, 2, 5], "sib1", "re4 fa4 sib4 re5", "re4+fa4+sib4"),
        "Sol": ([7, 11, 2], "sol1", "re4 sol4 si4 re5", "re4+sol4+si4"),
        "Fam": ([5, 8, 0], "fa1", "do4 fa4 lab4 do5", "do4+fa4+lab4"),
        "Reb": ([1, 5, 8], "reb2", "reb4 fa4 lab4 reb5", "reb4+fa4+lab4"),
        "Mib": ([3, 7, 10], "mib2", "mib4 sol4 sib4 mib5", "mib4+sol4+sib4")})
    TEMA = ("do5:1 sol4:2/3 do5:1/3 mib5:1 re5:2/3 mib5:1/3 | fa5:1 mib5:2/3 do5:1/3 mib5:2 | "
            "sol5:1 fa5:2/3 re5:1/3 fa5:1 mib5:2/3 re5:1/3 | re5:1 si4:2/3 re5:1/3 sol5:2 | "
            "do5:1 sol4:2/3 do5:1/3 mib5:1 re5:2/3 mib5:1/3 | fa5:1 lab5:2/3 fa5:1/3 do6:1 sib5:2/3 lab5:1/3 | "
            "fa5:1 reb5:2/3 fa5:1/3 re5:1 si4:1 | do5:3 -:1")
    ARM_T = "Dom:4 Lab:4 Sib:4 Sol:4 Dom:4 Fam:4 Reb:2 Sol:2 Dom:4"
    MARCHA = ("sol4:2 sib4:1 sol4:1 | fa4:2 re4:2 | lab4:2 do5:1 lab4:1 | sol4:3 -:1 | do5:2 mib5:1 do5:1 | "
              "sib4:2 sol4:2 | lab4:1 do5:1 reb5:1.5 do5:.5 | si4:4")
    ARM_M = "Mib:4 Sib:4 Fam:4 Sol:4 Lab:4 Mib:4 Fam:2 Reb:2 Sol:4"

    def galope(t, compases, nivel):
        for c in range(compases):
            tt = t + 4 * c
            for k in range(4):
                tk = tt + k
                a = H.en(tk)
                r = a["r"]
                O.grave(tk, 0.5, r, 104 + nivel, corto=True)
                O.grave(tk + 2 * T3, 0.3, r + (12 if k % 2 else 0), 84 + nivel, corto=True)
                if nivel >= 2:
                    for q in a["ac"]:
                        O.vla.pon(tk, 0.2, q, 90 + nivel)
                        O.vla.pon(tk + 2 * T3, 0.15, q, 72 + nivel)
                        if nivel >= 3:
                            O.vln.pon(tk, 0.2, q + 12, 90)
                            O.vln.pon(tk + T3, 0.15, q + 12, 66)
                            O.vln.pon(tk + 2 * T3, 0.15, q + 12, 74)
                # redoblante
                if nivel == 1:
                    O.kit.ritmo(tk, "X.x", T3, 40, fuerte=78, medio=58)
                else:
                    O.kit.ritmo(tk, "Xxx", T3, 40, fuerte=92 + 3 * nivel, medio=62 + 3 * nivel)
                if nivel >= 4:
                    O.bombo.pon(tk, 0.5, 43, 104)
                    O.taiko.ritmo(tk, "X.x", T3, 50, fuerte=96, medio=76)
            if c % 4 == 3:                                   # redoble al final de cada cuatro compases
                O.kit.redoble(tt + 3, tt + 4, 40, 60, 112, paso=1.0 / 12)
            if c % 2 == 1 and nivel >= 2:
                O.kit.redoble(tt + 3 + 2 * T3, tt + 4, 40, 70, 96, paso=1.0 / 12)
            if nivel >= 2:
                r = H.en(tt)["r"]
                rt = r + 12 if r < 40 else r
                O.timb.pon(tt, 1, rt, 100)
                O.timb.pon(tt + 2, 1, H.en(tt + 2)["r"] + (12 if H.en(tt + 2)["r"] < 40 else 0), 92)
                O.timb.ritmo(tt + 3 + T3, "xx", T3, n("sol2"), medio=84)
                if nivel < 4:
                    O.bombo.pon(tt, 1, 43, 100)
                    if nivel >= 3:
                        O.bombo.pon(tt + 2, 1, 43, 92)
            if c % 8 == 0 and nivel >= 2:
                O.kit.pon(tt, 3, 57, 78 + 5 * nivel)

    def tema(t, nivel):
        """nivel 1 = cornos; 2 = trompetas y cornos; 3 = todos; 4 = furia; 5 = canta el coro con el redoblante."""
        H.pon(t, ARM_T)
        galope(t, 8, 4 if nivel == 5 else nivel)
        if nivel == 5:
            O.oh.frase(t, TEMA, vel=110, tr=-12, lig=0.02, vib=0, arco=6)
            O.ah.frase(t, TEMA, vel=104, lig=0.02, vib=0, arco=6)
            O.tbn.tenido(t + 24, 2, "reb3+lab3", vel=96, v0=60, v1=120)
            O.tbn.tenido(t + 26, 2, "re3+sol3", vel=100, v0=90, v1=127)
            O.cor.tenido(t + 24, 2, "fa4+lab4", vel=96, v0=60, v1=120)
            O.cor.tenido(t + 26, 2, "sol4+si4", vel=100, v0=90, v1=127)
            O.tpt.frase(t + 28, "do5:1/3 do5 do5 sol5:1/3 sol5 sol5 do5:1! -:1", vel=104, suelto=True, vib=0, exp=False)
            return t + 32
        O.cor.frase(t, TEMA, vel=(110 if nivel == 1 else 100 + nivel), tr=-12, lig=0.02, vib=0, arco=7)
        if nivel >= 2:
            O.tpt.frase(t, TEMA, vel=100 + 2 * nivel, lig=0.02, vib=0, arco=7)
            for (a0, z0, a) in H.cambios(t, t + 32):
                O.tbn.tenido(a0, z0 - a0 - 0.1, [a["r"] + 12, a["ac"][0] - 12 if a["ac"][0] - 12 > a["r"] + 12 else a["r"] + 19],
                             vel=88 + 2 * nivel, v0=96, v1=112, v2=96)
                O.tuba.pon(a0, z0 - a0 - 0.1, a["r"], 90)
        if nivel >= 3:
            O.lentas.frase(t, TEMA, vel=92, tr=12, lig=0.06, vib=0, arco=7)
            for (a0, z0, a) in H.cambios(t, t + 32):
                O.oh.tenido(a0, z0 - a0, [q - 12 for q in a["ac"]], vel=88, v0=90, v1=120, v2=94)
        if nivel >= 4:
            O.ah.frase(t, TEMA, vel=102, lig=0.02, vib=0, arco=6)
        return t + 32

    def marcha(t, nivel):
        """El coro de hombres marcha; las trompetas contestan con toques de tresillo."""
        H.pon(t, ARM_M)
        galope(t, 8, 2 if nivel == 1 else 4)
        O.oh.frase(t, MARCHA, vel=110, tr=-12, lig=0.03, vib=0, arco=7)
        O.vc.frase(t, MARCHA, vel=92, tr=-12, lig=0.05, vib=0, arco=7)
        O.cor.frase(t, MARCHA, vel=88 + 4 * nivel, tr=-12, lig=0.04, vib=0, arco=7)
        if nivel >= 2:
            O.ah.frase(t, MARCHA, vel=104, lig=0.03, vib=0, arco=7)
            O.tbn.frase(t, MARCHA, vel=96, tr=-12, lig=0.03, vib=0, arco=7)
        for (a0, z0, a) in H.cambios(t, t + 32):
            O.oh.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 19], vel=84, v0=90, v1=116, v2=92)
        for (dt, fr) in [(6, "fa4:1/3 fa4 fa4 sib4:1!"), (13, "sol4:1/3 sol4 sol4 re5:1/3 re5 re5 sol5:1!"),
                         (22, "sol4:1/3 sol4 sol4 sib4:1!"), (29, "re5:1/3 re5 re5 sol5:1/3 sol5 sol5 si4:1!")]:
            O.tpt.frase(t + dt, fr, vel=102, suelto=True, vib=0, exp=False, corta=0.7)
        O.timb.redoble(t + 28, t + 32, n("sol2"), 50, 118, paso=1.0 / 12)
        return t + 32

    def entrada(t):
        fin = O.entrada(t, 12.0, "do2", "do3+sol3+reb4", semilla=19)
        O.kit.redoble(t + 1, t + 12, 40, 24, 118, paso=1.0 / 12, curva=1.8)
        O.cor.frase(t + 3, "sol3:1/3 sol3 sol3 do4:1.5!", vel=96, suelto=True, vib=0, exp=False, corta=0.8)
        O.cor.frase(t + 5.5, "sol3:1/3 sol3 sol3 mib4:1.5!", vel=102, suelto=True, vib=0, exp=False, corta=0.8)
        O.tpt.frase(t + 8, "do4:1/3 do4 do4 sol4:1/3 sol4 sol4 do5:1/3 do5 do5 mib5:1! re5:1!", vel=104, suelto=True, vib=0, exp=False, corta=0.8, crece=10)
        O.tbn.tenido(t + 8, 4, "sol2+re3", vel=96, v0=60, v1=127)
        return fin

    def calma(t):
        for (nom, f, niv) in [("cornos", tema, 1), ("fanf", tema, 2), ("marcha", marcha, 1), ("todos", tema, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", tema, 4), ("Fmarch", marcha, 2), ("Fcoro", tema, 5), ("Ftodos", tema, 4)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=148, tr_furia=2, x_calma=12, x_furia=12,
                     pulsos_furia=8, hueco=2.0,
                     entrada_furia=lambda t: O.furia(t, 8.0, "do2", "do3+sol3+do4", "do4+mib4+sol4"))


TEMAS = {"JefeAlba": jefe_alba, "JefeAutomata": jefe_automata, "JefeGuerra": jefe_guerra}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
