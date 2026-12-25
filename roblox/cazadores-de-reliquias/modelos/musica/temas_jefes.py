# -*- coding: utf-8 -*-
"""Los jefes, primera parte: Piedra y Faraón.  Uso:  python temas_jefes.py JefePiedra"""
import sys
from taller_musica import *
from jefes_comun import Orq, Armonia, arma_jefe


def notas(txt):
    return [n(x) for x in txt.replace("+", " ").split()]


# =====================================================================================
#  JEFE DE PIEDRA — Re frigio, 124 ppm, 4/4 con acento 3+3+2.  Tambores tribales, marimba,
#  metales graves en ostinato y grito de flauta de pan.
# =====================================================================================
def jefe_piedra():
    p = Pieza("JefePiedra", 124, "Re frigio", "Gólem del templo: tambores tribales en 3+3+2, marimba, "
              "metales graves que machacan y grito de flauta de pan; melodía clara de cornos y trompetas",
              objetivo=-13.0, sala=2.2, semilla=31)
    O = Orq(p, canto=-18.0, color=-21.5, tambores=-18.5, kit=-23.0, bajo=-22.5, metales=-18.0)
    pan = p.pista("flauta de pan", 75, "canto", pan=-0.1, bend=4)
    mar = p.pista("marimba", 12, "color", pan=-0.3)
    xil = p.pista("xilófono", 13, "color", pan=0.3, vol=80)
    p.melodia = O.cor
    p.cantos = [O.tbn]

    TEMA = ("re5:.75 re5:.75 fa5:.5 sol5:1 la5:1 | fa5:.75 re5:.75 fa5:.5 sol5:2 | "
            "re5:.75 re5:.75 fa5:.5 sol5:1 la5:1 | do6:.75 sib5:.75 la5:.5 la5:2 | "
            "re6:1.5 do6:.5 sib5:.75 la5:.75 sol5:.5 | la5:.75 sol5:.75 fa5:.5 sol5:2 | "
            "fa5:.75 fa5:.75 sol5:.5 la5:1 fa5:1 | mib5:1 re5:3")
    # las trompetas no suben al re agudo: van una tercera por debajo en la cima
    TEMA_TPT = TEMA.replace("re6:1.5 do6:.5 sib5:.75 la5:.75 sol5:.5", "sib5:1.5 la5:.5 sol5:.75 fa5:.75 mib5:.5")
    #        nombre     clases       bajo (raíz, vecina)   marimba            acorde
    AC = {"Rem": ([2, 5, 9], "re2", "mib2", "re4 la4 re5", "re4+fa4+la4"),
          "Solm/Re": ([7, 10, 2], "re2", "do2", "re4 sol4 re5", "re4+sol4+sib4"),
          "Fa": ([5, 9, 0], "fa2", "do2", "do4 fa4 do5", "do4+fa4+la4"),
          "Sib": ([10, 2, 5], "sib1", "fa2", "sib3 fa4 sib4", "re4+fa4+sib4"),
          "Solm": ([7, 10, 2], "sol1", "re2", "sol3 re4 sol4", "re4+sol4+sib4"),
          "Mib": ([3, 7, 10], "mib2", "mib2", "mib4 sib4 mib5", "mib4+sol4+sib4"),
          "Do": ([0, 4, 7], "do2", "sol1", "do4 sol4 do5", "mi4+sol4+do5"),
          "La": ([9, 1, 4], "la1", "la1", "la3 mi4 la4", "mi4+la4+do#5")}
    ARM = ["Rem", "Solm/Re", "Rem", "Fa", "Sib", "Solm", "Fa", "Rem"]

    def grito(t, nota_txt, dur=2.0, vel=104):
        """Grito de flauta de pan: entra desde abajo y se cae al final."""
        pan.pon(t, dur, n(nota_txt), vel)
        pan.desliza(t, t + 0.3, -2.0, 0.0, curva=0.6)
        pan.desliza(t + dur * 0.7, t + dur, 0.0, -3.0, curva=2.0)
        pan.bends.append([t + dur + 0.05, 0.0])
        pan.rampa(t, t + dur, 11, 127, 80)
        pan.cc(t + dur + 0.05, 11, 104)

    def ritmo_base(t, compases, nivel):
        for c in range(compases):
            tt = t + 4 * c
            fuerza = 6 * min(nivel, 4)
            O.taiko.ritmo(tt, "X..X..X.", 0.5, 48, fuerte=92 + fuerza)
            O.kit.ritmo(tt, "X..X..X...X.X...", 0.25, 76, fuerte=74 + fuerza)
            if nivel >= 2:
                O.taiko.ritmo(tt, ".xx.xx.x", 0.5, 57, medio=70 + fuerza)
                O.kit.ritmo(tt, "x..x..x.x..x..x.", 0.25, 64, medio=72 + fuerza)
                O.kit.ritmo(tt, "..o..o....o..o.x", 0.25, 63, medio=70 + fuerza, flojo=58 + fuerza)
            if nivel >= 3:
                O.kit.ritmo(tt, "x.x.x.x.", 0.5, 82, medio=58)
                O.bombo.ritmo(tt, "X.....X.", 0.5, 43, fuerte=104)
            if nivel >= 4:
                O.taiko.ritmo(tt, "..xx.xxx..xx.xxx", 0.25, 62, medio=84)
                O.timb.ritmo(tt, "X..X..X.", 0.5, 50, fuerte=100)
            if c % 4 == 3 and nivel >= 1:      # relleno de toms que baja
                for i, q in enumerate([64, 64, 60, 60, 55, 55, 50, 50]):
                    O.tom.pon(tt + 2 + i * 0.25, 0.3, q, 78 + 5 * i + fuerza)
            if c % 8 == 0 and nivel >= 2:
                O.kit.pon(tt, 3, 57, 84 + fuerza)

    def fondo(t, arm, nivel, bajo_metal=True):
        """Bajo que machaca en 3+3+2, marimba y golpes de cuerdas."""
        for c, nom in enumerate(arm):
            tt = t + 4 * c
            clases, raiz, vecina, mrb, acorde = AC[nom]
            r, v = n(raiz), n(vecina)
            m = notas(mrb)
            ultimo = (c == len(arm) - 1 and nom == "Rem" and len(arm) == 8)
            if ultimo:                       # cadencia frigia: Mi bemol -> Re
                p.acorde(tt, AC["Mib"][0])
                p.acorde(tt + 1, clases)
                golpes = [(0, n("mib2"), 1.0), (1.5, r, 0.4), (3, r, 0.4)]
                m0 = notas(AC["Mib"][3])
            else:
                p.acorde(tt, clases)
                golpes = [(0, r, 0.6), (1.5, r, 0.6), (3, v, 0.4)]
                m0 = m
            for (dt, q, d) in golpes:
                O.grave(tt + dt, d, q, 98 + 3 * nivel)
                if bajo_metal and nivel >= 2:
                    O.tbn.pon(tt + dt, d * 0.8, q + 12, 92 + 3 * nivel)
                    O.tuba.pon(tt + dt, d * 0.8, q, 92 + 3 * nivel)
            for i in range(8):
                mm = m0 if (ultimo and i < 2) else m
                acento = i in (0, 3, 6)
                mar.pon(tt + i * 0.5, 0.4, mm[i % 3], (88 if acento else 66) + 2 * nivel)
                if nivel >= 2 and acento:
                    xil.pon(tt + i * 0.5, 0.3, mm[i % 3] + 12, 78 + 2 * nivel)
                if nivel >= 4:
                    xil.pon(tt + i * 0.5 + 0.25, 0.2, mm[(i + 1) % 3] + 12, 60)
            if nivel >= 2:
                ac = notas(AC["Mib"][4] if ultimo else acorde)
                for dt in (0, 1.5, 3):
                    acd = notas(acorde) if (ultimo and dt > 0) else ac
                    for q in acd:
                        O.vln.pon(tt + dt, 0.3, q + 12, 86 + 3 * nivel)
                        O.vla.pon(tt + dt, 0.3, q, 82 + 3 * nivel)
            if nivel >= 3:
                O.oh.tenido(tt, 4.0, notas(acorde), vel=74 + 4 * nivel, v0=84, v1=118, v2=90)
                if nivel >= 4:
                    O.ah.tenido(tt, 4.0, [q + 12 for q in notas(acorde)], vel=84, v0=84, v1=120, v2=90)

    def tema(t, nivel):
        """Los 8 compases del tema.  nivel 1 = cornos solos; 2 = trompetas y flauta; 3 = todos;
        4 = furia; 6 = lo canta el coro sobre los tambores."""
        fondo(t, ARM, min(nivel, 4), bajo_metal=(nivel != 6))
        ritmo_base(t, 8, min(nivel, 4))
        if nivel == 6:
            O.oh.frase(t, TEMA, vel=106, tr=-24, lig=0.03, vib=0, arco=6)
            O.ah.frase(t, TEMA, vel=102, tr=-12, lig=0.03, vib=0, arco=6)
            O.cor.frase(t + 16, "re5:1.5 do5:.5 sib4:.75 la4:.75 sol4:.5 | la4:.75 sol4:.75 fa4:.5 sol4:2 | "
                        "fa4:.75 fa4:.75 sol4:.5 la4:1 fa4:1 | mib4:1 re4:3", vel=96, lig=0.02, vib=0, arco=6)
            grito(t + 6, "la5", 1.8)
            grito(t + 14, "do6", 1.8)
            return t + 32
        O.cor.frase(t, TEMA, vel=(114 if nivel == 1 else 98 + 2 * nivel), tr=-12, lig=0.02, vib=0, arco=7)
        if nivel >= 2:
            O.tpt.frase(t, TEMA_TPT, vel=92 + 3 * nivel, lig=0.02, vib=0, arco=7)
            pan.frase(t, TEMA, vel=96, lig=0.03, vib=30, arco=6, exp=False)
        if nivel == 1:
            grito(t + 29, "re6", 2.5, vel=92)
        if nivel >= 3:
            O.vln.frase(t, TEMA, vel=88 + 2 * nivel, lig=0.05, vib=0, arco=6)
            # los trombones contestan en los huecos
            O.tbn.frase(t + 6, "la3:.5 do4:.5 re4:1", vel=104, lig=0.0, vib=0)
            O.tbn.frase(t + 14, "fa3:.5 la3:.5 do4:1", vel=104, lig=0.0, vib=0)
            O.tbn.frase(t + 22, "sol3:.5 sib3:.5 re4:1", vel=104, lig=0.0, vib=0)
            O.tbn.frase(t + 29, "re3:.75 fa3:.75 la3:.5 re4:1", vel=108, lig=0.0, vib=0)
        if nivel >= 4:
            O.ah.frase(t, TEMA, vel=98, tr=-12, lig=0.03, vib=0, arco=6)
            xil.frase(t, TEMA, vel=84, tr=12, suelto=True, exp=False, vib=0)
        return t + 32

    def puente(t, nivel):
        """Llamada de los metales graves, respuesta de la flauta, y una subida que desemboca en el tema."""
        arm = ["Rem", "Rem", "Rem", "Rem", "Sib", "Do", "Rem"]
        fondo(t, arm[:4], 1, bajo_metal=False)
        ritmo_base(t, 4, 1 if nivel == 1 else 3)
        for q in (-12, -24):
            (O.tbn if q == -12 else O.tuba).frase(t, "re4:.75 fa4:.75 re4:.5 mib4:1.5 re4:.5", vel=108, tr=q, lig=0, vib=0)
            (O.tbn if q == -12 else O.tuba).frase(t + 8, "re4:.75 fa4:.75 sol4:.5 lab4:1.5 sol4:.5", vel=110, tr=q, lig=0, vib=0)
        grito(t + 4.5, "re6", 2.5)
        xil.frase(t + 4, "la5:.25 re6 mib6 re6 la5 fa5 re5:.5", vel=88, suelto=True, exp=False, vib=0)
        grito(t + 12.5, "fa6", 2.5)
        xil.frase(t + 12, "do6:.25 re6 fa6 re6 do6 la5 fa5:.5", vel=90, suelto=True, exp=False, vib=0)
        if nivel >= 2:
            O.oh.frase(t + 4, "re4+la4:1.5! re4+la4:.5 re4+la4:1!", vel=104, lig=0, vib=0)
            O.oh.frase(t + 12, "re4+la4:1.5! re4+la4:.5 mib4+sib4:1!", vel=106, lig=0, vib=0)
        # subida
        u = t + 16
        fondo(u, arm[4:], 2 + (nivel > 1))
        tt = u + 12
        p.acorde(tt, AC["Mib"][0])
        p.acorde(tt + 2, AC["La"][0])
        for (dt, q) in [(0, "mib2"), (1.5, "mib2"), (2, "la1"), (3, "la1"), (3.5, "la1")]:
            O.grave(tt + dt, 0.5, q, 108)
            O.tbn.pon(tt + dt, 0.45, n(q) + 12, 104)
            O.tuba.pon(tt + dt, 0.45, n(q), 104)
        O.oh.tenido(tt, 2, "mib4+sol4+sib4", vel=90, v0=90, v1=110)
        O.oh.tenido(tt + 2, 2, "mi4+la4+do#5", vel=96, v0=100, v1=127)
        ritmo_base(u, 3, 2 + (nivel > 1))
        O.taiko.redoble(tt, tt + 4, [48, 57], 60, 122, paso=0.25)
        O.timb.redoble(tt + 2, tt + 4, 45, 50, 118, paso=0.125)
        sube = "sib4:1.5 re5:.5 fa5:2 | do5:1.5 mi5:.5 sol5:2 | re5:1.5 fa5:.5 la5:2 | sib5:2 la5:2"
        O.cor.frase(u, sube, vel=98, tr=-12, lig=0.04, vib=0, crece=14, arco=4)
        O.tpt.frase(u, sube, vel=94, lig=0.04, vib=0, crece=16, arco=4)
        O.vln.frase(u, sube, vel=90, tr=12 if nivel == 1 else 0, lig=0.06, vib=0, crece=14, arco=4)
        if nivel >= 2:
            O.ah.frase(u, sube, vel=96, tr=-12, lig=0.04, vib=0, crece=14, arco=4)
        return t + 32

    def entrada(t):
        fin = O.entrada(t, 10.0, "re2", "re3+la3+mib4")
        # el corazón de piedra se acelera
        for i, q in enumerate([2, 3.5, 4.75, 5.75, 6.5, 7.25, 7.75, 8.25, 8.75, 9.0, 9.25, 9.5, 9.75]):
            O.taiko.pon(t + q, 0.5, 48 if i % 2 == 0 else 55, 70 + 4 * i)
        grito(t + 5.5, "la5", 3.0, vel=100)
        mar.arpegio(t + 6, notas("re4 mib4 la4 re5"), 0.25, 4.0, vel=60, onda=3)
        mar.rampa(t + 6, t + 10, 11, 60, 127)
        mar.cc(t + 10, 11, 104)
        return fin

    def calma(t):
        for (nom, f, niv) in [("P1", tema, 1), ("P2", tema, 2), ("llama", puente, 1), ("todos", tema, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        for (nom, f, niv) in [("F1", tema, 4), ("Fllama", puente, 2), ("Fcoro", tema, 6), ("Ftodos", tema, 4)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=132, tr_furia=2, x_calma=12, x_furia=12,
                     pulsos_furia=8, entrada_furia=lambda t: O.furia(t, 8.0, "re2", "re3+la3+re4", "re4+la4+re5"))


# =====================================================================================
#  FARAÓN MALDITO — Mi frigio dominante (mi fa sol# la si do re), 112 ppm.  Darbuka,
#  chirimía (shenai) con adornos, cuerdas al unísono, salterio y coro grave.
# =====================================================================================
def jefe_faraon():
    p = Pieza("JefeFaraon", 112, "Mi frigio dominante", "Faraón maldito: darbuka, chirimía con adornos que serpentea, "
              "cuerdas al unísono, salterio y coro grave; en la furia el tambor va al doble",
              objetivo=-13.0, sala=2.4, semilla=41)
    O = Orq(p, canto=-18.0, color=-22.0, tambores=-19.5, kit=-19.5, bajo=-22.5, coro=-21.5, cuerdas=-19.0)
    she = p.pista("chirimía", 111, "canto", pan=-0.05, bend=2)
    oboe = p.pista("oboe", 68, "canto", pan=0.1, vol=74)
    sal = p.pista("salterio", 15, "color", pan=-0.35)
    arpa = p.pista("arpa", 46, "color", pan=0.35)
    p.melodia = she
    p.cantos = [O.vla]
    H = Armonia(p, {"Mi": ([4, 8, 11], "mi2", "mi4 sol#4 si4 mi5", "mi4+sol#4+si4"),
                    "Fa": ([5, 9, 0], "fa2", "fa4 la4 do5 fa5", "fa4+la4+do5"),
                    "Rem": ([2, 5, 9], "re2", "re4 fa4 la4 re5", "re4+fa4+la4"),
                    "Lam": ([9, 0, 4], "la1", "mi4 la4 do5 mi5", "mi4+la4+do5")})
    TEMA = ("fa5>mi5:1.5 fa5:.5 sol#5:1 la5:.5 sol#5:.5 | fa5:.5 sol#5:.5 fa5:.5 mi5:.5 fa5>mi5:2 | "
            "la5>sol#5:1.5 la5:.5 si5:1 do6:.5 si5:.5 | la5:.5 si5:.5 la5:.5 sol#5:.5 la5>sol#5:2 | "
            "mi6:1 do6:.5 si5:.5 do6:.5 la5:.5 si5:.5 sol#5:.5 | si5>la5:1.5 sol#5:.5 fa5:2 | "
            "mi5:.5 fa5:.5 sol#5:.5 la5:.5 sol#5:.5 fa5:.5 mi5:.5 re5:.5 | fa5>mi5:3 -:1")
    ARM_T = "Mi:4 Fa:2 Mi:2 Mi:4 Rem:2 Mi:2 Lam:4 Fa:4 Rem:4 Mi:4"
    # segunda idea: pesada, grave, al unísono
    PESO = ("mi4:1 mi4:.5 fa4:.5 mi4:1 si4:1 | la4:1.5 sol#4:.5 mi4:2 | mi4:1 mi4:.5 fa4:.5 mi4:1 do5:1 | si4:1.5 la4:.5 sol#4:2 | "
            "la4:1 la4:.5 do5:.5 la4:1 mi5:1 | re5:1.5 do5:.5 la4:2 | sol#4:1 si4:.5 la4:.5 fa4:1 re4:1 | mi4:4")
    ARM_P = "Mi:4 Lam:2 Mi:2 Mi:4 Mi:4 Lam:4 Rem:4 Mi:2 Rem:2 Mi:4"

    def darbuka(t, compases, nivel):
        """Maqsum: DUM tek . tek DUM . tek .   (en la furia, al doble)."""
        for c in range(compases):
            tt = t + 4 * c
            if nivel < 4:
                O.kit.ritmo(tt, "X.......X.......", 0.25, [64, 61], fuerte=106)       # dum
                O.kit.ritmo(tt, "..X...X.....X...", 0.25, 60, fuerte=98)              # tek
                O.kit.ritmo(tt, "....o.....o...oo", 0.25, 62, flojo=62)               # ka
                O.tom.ritmo(tt, "X.......X.......", 0.25, 45, fuerte=92)
                if nivel >= 2:
                    O.kit.ritmo(tt, "x.o.x.o.x.o.x.o.", 0.25, 54, medio=62, flojo=44)     # pandero
                    O.kit.pon(tt, 1, 81, 60)
                if nivel >= 3:
                    O.taiko.ritmo(tt, "X.......X.....x.", 0.25, 48, fuerte=100, medio=80)
                    O.kit.ritmo(tt, "....o.....o.....", 0.25, 69, flojo=60)
            else:
                O.kit.ritmo(tt, "X...X...X...X...", 0.25, [64, 61], fuerte=110)
                O.kit.ritmo(tt, ".X.X..X..X.X..X.", 0.25, 60, fuerte=100)
                O.kit.ritmo(tt, "..o..o.o..o..o.o", 0.25, 62, flojo=70)
                O.kit.ritmo(tt, "xoxoxoxoxoxoxoxo", 0.25, 54, medio=70, flojo=50)
                O.tom.ritmo(tt, "X...X...X...X...", 0.25, 45, fuerte=100)
                O.taiko.ritmo(tt, "X.....x.X...x.x.", 0.25, 48, fuerte=108, medio=88)
                O.bombo.ritmo(tt, "X.......X.......", 0.25, 43, fuerte=108)
            if c % 4 == 3:
                O.kit.ritmo(tt + 3, "xxXx", 0.25, 60, medio=84, fuerte=104)
                O.kit.ritmo(tt + 3.5, "Xx", 0.125, 62, medio=70, fuerte=84)
            if c % 8 == 0 and nivel >= 2:
                O.kit.pon(tt, 3, 57, 76 + 5 * nivel)

    def fondo(t, compases, nivel):
        for c in range(compases):
            tt = t + 4 * c
            for (dt, d, sube) in [(0, 0.8, 0), (1.5, 0.4, 0), (2, 0.8, 0), (3, 0.45, 1), (3.5, 0.4, 0)]:
                a = H.en(tt + dt)
                q = a["r"] + (1 if (sube and a["nombre"] == "Mi") else (7 if sube else 0))
                O.grave(tt + dt, d, q, 96 + 3 * nivel)
                if nivel >= 3 and dt in (0, 2):
                    O.tuba.pon(tt + dt, d, a["r"], 96)
                    O.tbn.pon(tt + dt, d, a["r"] + 12, 96)
                    O.timb.pon(tt + dt, 0.8, a["r"] + 12 if a["r"] < 40 else a["r"], 88)
            paso = 0.25 if nivel >= 3 else 0.5
            forma = [0, 2, 3, 2, 1, 2, 3, 2]
            for i in range(int(4 / paso)):
                a = H.en(tt + i * paso)
                j = forma[(i // 2) % 8] if paso == 0.25 else forma[i % 8]
                acento = (i * paso) % 1.5 < 0.01 or i == 0
                sal.pon(tt + i * paso, 0.4, a["ns"][j], (84 if acento else 62) + 2 * nivel)
            for (a0, z0, a) in H.cambios(tt, tt + 4):
                if nivel <= 2:
                    O.oh.tenido(a0, z0 - a0, [a["r"] + 12, a["r"] + 19], vel=70, v0=84, v1=108, v2=88)   # pedal grave
                else:
                    O.oh.tenido(a0, z0 - a0, [q - 12 for q in a["ac"]], vel=86, v0=90, v1=120, v2=94)
                    O.ah.tenido(a0, z0 - a0, a["ac"], vel=80, v0=90, v1=120, v2=94)
                    O.lentas.tenido(a0, z0 - a0, [a["ac"][0], a["ac"][2] + 0], vel=70, v0=84, v1=110)
                if nivel >= 2:
                    arpa.rasgueo(a0, a["ns"], min(2.0, z0 - a0), vel=74, sep=0.04)

    def trino(pista, t, dur, a, b, vel=84):
        k = int(dur / 0.125)
        for i in range(k):
            pista.pon(t + i * 0.125, 0.14, n(a) if i % 2 == 0 else n(b), vel + (4 if i == 0 else -4 * (i % 2)))

    def tema(t, nivel):
        H.pon(t, ARM_T)
        fondo(t, 8, nivel)
        darbuka(t, 8, nivel)
        she.frase(t, TEMA, vel=100 + nivel, lig=0.05, vib=36, arco=8)
        if nivel >= 2:
            oboe.frase(t, TEMA, vel=84, lig=0.05, vib=20, arco=8)
            O.vln.frase(t, TEMA, vel=84 + 3 * nivel, lig=0.06, vib=0, arco=8)
            O.vla.frase(t, TEMA, vel=84 + 3 * nivel, tr=-12, lig=0.06, vib=0, arco=8)
        if nivel >= 3:
            O.vc.frase(t, TEMA, vel=92, tr=-24, lig=0.06, vib=0, arco=8)
            O.cor.frase(t + 16, "do5:2 si4:1 la4:1 | la4:2 fa4:2 | la4:2 sol#4:1 fa4:1 | mi4:3", vel=96, lig=0.05, vib=0)
            O.cor.frase(t + 6, "si3:.5 re4 mi4:1", vel=92, lig=0.02, vib=0)
            O.cor.frase(t + 14, "si3:.5 re4 fa4:1", vel=92, lig=0.02, vib=0)
        if nivel >= 4:
            O.tpt.frase(t, TEMA.replace("fa5>mi5", "mi5").replace("la5>sol#5", "sol#5").replace("si5>la5", "la5"),
                        vel=96, tr=-12, lig=0.03, vib=0, arco=8)
        return t + 32

    def peso(t, nivel):
        H.pon(t, ARM_P)
        fondo(t, 8, nivel + 1)
        darbuka(t, 8, nivel + 1 if nivel < 3 else 4)
        for (pista, tr, v) in [(O.vla, 0, 100), (O.vln, 12, 92), (O.vc, -12, 100), (O.cor, 0 if nivel < 3 else -12, 96), (O.tbn, -12, 92)]:
            pista.frase(t, PESO, vel=v + 2 * nivel, tr=tr, lig=0.04, vib=0, arco=7)
        if nivel >= 2:
            O.oh.frase(t, PESO, vel=106, tr=-12, lig=0.03, vib=0, arco=6)
            O.tpt.frase(t, PESO, vel=92, tr=0, lig=0.03, vib=0, arco=6)
        # la chirimía contesta serpenteando
        she.frase(t + 6, "si5:.25 do6 si5 la5 sol#5:.5 si5:.5", vel=96, lig=0.03, vib=0)
        trino(she, t + 13, 1.0, "si5", "do6")
        she.frase(t + 14, "do6>si5:.5 la5:.5 la5>sol#5:1", vel=98, lig=0.03, vib=30)
        she.frase(t + 22.5, "la5:.25 do6 si5 re6:.5 do6:.25 la5 si5:.5", vel=98, lig=0.03, vib=0)
        trino(she, t + 28, 1.5, "mi5", "fa5")
        she.frase(t + 29.5, "sol#5:.25 si5 la5 do6 si5:.25 re6:.25 fa6>mi6:1", vel=102, lig=0.03, vib=30, crece=10)
        return t + 32

    def redoble_solo(t):
        """Cuatro compases de darbuka sola con gritos del coro."""
        H.pon(t, "Mi:4 Fa:4 Mi:4 Fa:2 Mi:2")
        darbuka(t, 4, 4)
        for c in range(4):
            tt = t + 4 * c
            a = H.en(tt)
            O.grave(tt, 1.0, a["r"], 110)
            O.oh.frase(tt, "mi4+si4:1! -:.5 mi4+si4:.5 fa4+do5:1! mi4+si4:1" if c % 2 == 0 else
                       "fa4+do5:1! -:.5 fa4+do5:.5 fa4+do5:1 mi4+si4:1!", vel=108, tr=-12, lig=0, vib=0, exp=False)
            sal.arpegio(tt, a["ns"], 0.25, 4.0, vel=78, forma=[0, 2, 3, 2, 1, 2, 3, 2])
        O.taiko.redoble(t + 12, t + 16, [48, 55], 60, 124, paso=0.25)
        she.frase(t + 8, "fa5>mi5:2 sol#5:1 si5:1 | mi5:.5 sol#5 fa5 la5 sol#5 si5 re6 fa6>mi6", vel=100, lig=0.04, vib=30, crece=12)
        return t + 16

    def entrada(t):
        fin = O.entrada(t, 9.0, "mi2", "mi3+si3+fa4", semilla=6)
        she.pon(t + 2.5, 4.0, n("si5"), 100)                          # lamento de la chirimía
        she.desliza(t + 2.5, t + 3.2, -1.0, 0.0)
        she.rampa(t + 2.5, t + 6.5, 11, 70, 127)
        she.rampa(t + 4, t + 6.5, 1, 0, 70)
        she.cc(t + 6.6, 1, 0)
        she.cc(t + 6.6, 11, 104)
        she.frase(t + 6.5, "do6:.25 si5 do6 la5 sol#5:.5 fa5:.25 mi5:.25 | fa5:.25 sol#5 fa5 la5 sol#5 si5 la5 do6", vel=100, lig=0.03, vib=0, crece=10)
        O.kit.redoble(t + 5.0, t + 9.0, 60, 40, 110, paso=0.125)
        O.kit.redoble(t + 1.0, t + 9.0, 82, 20, 80, paso=0.25)       # arena
        return fin

    def calma(t):
        for (nom, f, niv) in [("sola", tema, 1), ("unís", tema, 2), ("peso", peso, 1), ("todos", tema, 3)]:
            p.marca(t, nom)
            t = f(t, niv)
        return t

    def furia(t):
        p.marca(t, "F1")
        t = tema(t, 4)
        p.marca(t, "Fpeso")
        t = peso(t, 3)
        p.marca(t, "Ftamb")
        t = redoble_solo(t)
        p.marca(t, "Ftodos")
        return tema(t, 4)

    return arma_jefe(p, O, calma, furia, entrada, ppm_furia=116, tr_furia=2, x_calma=12, x_furia=12,
                     pulsos_furia=7, entrada_furia=lambda t: O.furia(t, 7.0, "mi2", "mi3+si3+mi4", "mi4+sol#4+si4"))


TEMAS = {"JefePiedra": jefe_piedra, "JefeFaraon": jefe_faraon}

if __name__ == "__main__":
    cuales = sys.argv[1:] or ["todos"]
    for nombre_, hacer in TEMAS.items():
        if "todos" in cuales or nombre_ in cuales:
            hacer()
