# -*- coding: utf-8 -*-
"""¿Alguna melodía nuestra se parece a una famosa?
Compara los intervalos (y el ritmo, cuando lo recordamos) de cada melodía contra una lista de
motivos conocidos, escritos de memoria y transportables a cualquier tono.  Si 6 notas seguidas
coinciden en intervalos, hay que cambiar la melodía.  Una salvedad: cuando las 6 notas van todas
por grados conjuntos (trozos de escala o bordaduras, que están en miles de canciones) sólo cuenta
si además el ritmo es casi el mismo (90 % o más); si no, se anota como aviso.
También vigila los arranques prohibidos.
Uso:  python parecidos.py [Nombre ...]"""
import json
import os
import sys

from taller_musica import OBRA, lee_frase, nombre

FAMOSAS = {
    # --- canciones de ocarina y temas de la saga que NO debemos rozar
    "nana de la princesa": "si4:2 re5:1 la4:2 sol4:.5 la4:.5 si4:2 re5:1 la4:3 si4:2 re5:1 la5:2 sol5:1 re5:2 do5:.5 si4:.5 la4:3",
    "bosque perdido": "fa4:.5 la4 si4:1 fa4:.5 la4 si4:1 fa4:.5 la4 si4 mi5 re5:1 si4:.5 do5 si4 sol4 mi4:2.5 re4:.5 mi4 sol4 mi4:3",
    "canción del tiempo": "la4:1 re4:2 fa4:1 la4:1 re4:2 fa4:1 la4:.5 do5 si4:1 sol4 fa4:.5 sol4 la4:1 re4 do4:.5 mi4 re4:3",
    "canción del sol": "la4:1 fa4 re5 la4 fa4 re5",
    "canción de la yegua": "re5:.5 si4 la4:2 re5:.5 si4 la4:2 re5:.5 si4 la4:1 si4 la4:2",
    "canción de la tormenta": "re4:.5 fa4 re5:1 re4:.5 fa4 re5:1 mi5:1.5 fa5:.5 mi5 fa5 mi5 do5 la4:2 la4:1 re4 fa4:.5 sol4 la4:2 la4:1 re4 fa4:.5 sol4 mi4:2",
    "tema principal de la saga": "sib4:2 fa4:1.5 sib4:.5 sib4:.25 do5 re5 mib5 fa5:2.5 fa5:.5 fa5:1/3 solb5 lab5 sib5:2.5 sib5:1/3 sib5 lab5 solb5 lab5:.66 solb5:.33 fa5:2 fa5:1 mib5:.5 mib5:.25 fa5 solb5:2 fa5:.5 mib5 reb5:.5 reb5:.25 mib5 fa5:2 mib5:.5 reb5 do5:.5 do5:.25 re5 mi5:2 sol5:1 fa5:2",
    "valle del desierto": "do#5:.5 fa#5 sol#5 la5:1.5 do#5:.5 fa#5 sol#5 la5:1.5 re5:.5 fa#5 sol#5 la5:1.5 re5:.5 fa#5 sol#5 la5:1.5 si4:.5 mi5 fa#5 sol#5:1.5 si4:.5 mi5 fa#5 sol#5:1.5 la5:.5 sol#5 mi5 do#5",
    "canción de la curación": "si4:1 la4 fa4 si4 la4 fa4 si4 la4 mi4:.5 re4 mi4:2",
    "fuente del hada": "la5:.5 re5 sib4 sol4 sol5 re5 sib4 sol4 fa#5 re5 sib4 sol4 sol5 re5 sib4 sol4 sol5 do5 la4 fa4 fa5 do5 la4 fa4",
    "minueto del bosque": "re5:1 re6 si5 la5 si5 la5",
    "bolero del fuego": "fa4:1 re4 fa4 re4 la4 fa4 la4 fa4",
    "serenata del agua": "re4:1 fa4 la4 la4 si4",
    "réquiem del espíritu": "re4:1 fa4 re4 la4 fa4 re4",
    "nocturno de la sombra": "si4:1 la4 la4 re4 si4 la4 fa4",
    "preludio de la luz": "re5:1 la4 re5 la4 si4 re5",
    "objeto encontrado": "la4:.5 la#4 si4 do5:2",
    "secreto descubierto": "sol5:.25 fa#5 re#5 la4 sol#4 mi5 sol#5 do6",
    # --- otras músicas muy conocidas
    "sangre de dragón (coro)": "si3:1 si3 si3 si3:.5 la3 si3:1 re4 do#4:.5 si3 la3 si3:1 si3 si3 si3:.5 la3 si3:1 re4 mi4:.5 fa#4 mi4 re4 do#4 si3:2",
    "sangre de dragón (tema)": "si4:1 do#5 re5:2 re5:1 mi5 fa#5:2 fa#5:1 la5 mi5:2 re5:1 do#5 si4:2",
    "el pirata": "la3:.5 do4 re4:1 re4 re4:.5 mi4 fa4:1 fa4 fa4:.5 sol4 mi4:1 mi4 re4:.5 do4 do4 re4:1.5 la3:.5 do4 re4:1 re4 re4:.5 mi4 fa4:1 fa4 fa4:.5 sol4 mi4:1 mi4 re4:.5 do4 re4:2 la3:.5 do4 re4:1 re4 re4:.5 fa4 sol4:1 sol4 sol4:.5 la4 sib4:1 sib4 la4:.5 sol4 la4 re4:1.5",
    "megalovanía": "re4:.25 re4 re5:.5 la4:.75 lab4:.5 sol4 fa4 re4:.25 fa4 sol4",
    "ángel de un ala (golpes)": "mi4:.5 mi4 mi4 mi4 sol4 mi4 mi4 mi4 mi4 sib4 mi4 mi4",
    "ángel de un ala (coro)": "mi4:1 fa#4 sol4 la4 sol4 fa#4 mi4 re#4 mi4",
    "duelo de los destinos (ostinato)": "mi4:.5 sol4 fa#4 mi4 re#4 mi4 fa#4 sol4 fa#4 mi4 re#4 mi4",
    "duelo de los destinos (coro)": "mi4:1 sol4 fa#4 mi4 si4 la4 sol4 fa#4 mi4",
    "duelo de los destinos (metales)": "mi4:1 sol4 la4 si4 la4 sol4 mi4 sol4 la4 si4 re5 si4",
    "dies irae": "fa4:1 mi4 fa4 re4 mi4 do4 re4 re4 fa4 fa4 sol4 fa4 mi4 re4 do4 mi4 fa4 mi4 re4",
    "tetris": "mi5:1 si4:.5 do5 re5:1 do5:.5 si4 la4:1 la4:.5 do5 mi5:1 re5:.5 do5 si4:1.5 do5:.5 re5:1 mi5 do5 la4 la4:2 re5:1.5 fa5:.5 la5:1 sol5:.5 fa5 mi5:1.5 do5:.5 mi5:1 re5:.5 do5 si4:1 si4:.5 do5 re5:1 mi5 do5 la4 la4",
    "guerra de las galaxias": "sol4:1/3 sol4 sol4 do5:2 sol5 fa5:1/3 mi5 re5 do6:2 sol5:1 fa5:1/3 mi5 re5 do6:2 sol5:1 fa5:1/3 mi5 fa5 re5:2",
    "marcha imperial": "sol4:1 sol4 sol4 mib4:.75 sib4:.25 sol4:1 mib4:.75 sib4:.25 sol4:2 re5:1 re5 re5 mib5:.75 sib4:.25 solb4:1 mib4:.75 sib4:.25 sol4:2",
    "tema de la fuerza": "sol4:1 do5:2 re5:1.5 mib5:.25 fa5 mib5:2 sol4:1 sol4 do5:1.5 re5:.5 mib5:1 sol4 mib5 do5 sol5:2 fa5",
    "lechuza del mago": "si4:1 mi5:1.5 sol5:.5 fa#5:1 mi5:2 si5:1 la5:3 fa#5:3 mi5:1.5 sol5:.5 fa#5:1 re#5:2 fa5:1 si4:3",
    "tronos": "sol4:3 do4 mib4:.5 fa4 sol4:2 do4 mib4:.5 fa4 re4:3 fa4:3 sib3 mib4:.5 re4 fa4:2 sib3 mib4:.5 re4 do4:3",
    "la comarca": "do4:.5 re4 mi4:1 sol4 mi4 re4 do4:2 mi4:.5 sol4 la4:1 do5 si4 sol4 mi4:1.5 fa4:.25 mi4 re4:2",
    "el fontanero": "mi5:.5 mi5 mi5 do5 mi5 sol5:1 sol4 do5 sol4 mi4 la4 si4 sib4:.5 la4 sol4 mi5 sol5 la5 fa5 sol5 mi5 do5 re5 si4",
    "fanfarria de victoria": "do5:1/3 do5 do5 do5:1 lab4 sib4 do5:.66 sib4:.33 do5:3",
    "preludio de cristal": "do4:.25 re4 mi4 sol4 do5 re5 mi5 sol5 do6 re6 mi6 sol6",
    "mangas verdes": "la4:1 do5:2 re5:1 mi5:1.5 fa#5:.5 mi5:1 re5:2 si4:1 sol4:1.5 la4:.5 si4:1 do5:2 la4:1 la4:1.5 sol#4:.5 la4:1 si4:2 sol#4:1 mi4:2",
    "feria de Scarborough": "re4:2 re4:1 la4:2 la4:1 mi4:1.5 fa4:.5 mi4:1 re4:3 la4:1 do5 re5:2 do5:1 la4 si4 sol4 la4:3",
    "oda a la alegría": "mi4:1 mi4 fa4 sol4 sol4 fa4 mi4 re4 do4 do4 re4 mi4 mi4:1.5 re4:.5 re4:2",
    "para Elisa": "mi5:.5 re#5 mi5 re#5 mi5 si4 re5 do5 la4:1.5",
    "rey de la montaña": "la3:.5 si3 do4 re4 mi4 do4 mi4:1 re#4:.5 si3 re#4:1 re4:.5 sib3 re4:1 la3:.5 si3 do4 re4 mi4 do4 mi4 la4 sol4 mi4 do4 mi4 sol4:2",
    "cabalgata": "si3:.75 fa#4:.25 si4:.5 re5:1.5 si4 re5:.75 si4:.25 re5:.5 fa#5:1.5 re5 fa#5:.75 re5:.25 fa#5:.5 la5:1.5 la4 re5:.75 la4:.25 re5:.5 fa#5:3",
    "réquiem de un sueño": "sib4:1 la4 sol4 re4 sib4 la4 sol4 re4 sib4 la4 sol4 la4 sib4 la4 sol4 re4",
    "parque de dinosaurios": "sib4:1 la4:.5 sib4:1 fa4 mib4 sib4:1 la4:.5 sib4:1 fa4 mib4 sib4:1 la4:.5 sib4:1 re5 re5 mib5:2",
    "el arqueólogo": "mi4:.75 fa4:.25 sol4:.5 do5:2.5 re4:.75 mi4:.25 fa4:3 sol4:.75 la4:.25 si4:.5 fa5:2.5 la4:.75 si4:.25 do5:1 re5 mi5",
    "canto del anillo de mundos": "mi4:1 fa#4 sol4 fa#4 la4 sol4 fa#4 mi4 si4 do#5 re5 do#5 la4 do#5 si4",
    "encantador de serpientes": "re4:.5 mi4 fa4 mi4 re4:1 re4:.5 mi4 fa4 la4 mi4 fa4 re4:1",
    "misirlou": "mi4:1 fa4:.5 sol#4:1 la4:.5 si4:1 do5:.5 re#5:1 do5:.5 si4 la4 sol#4:1 fa4:.5 mi4:2",
    "sakura": "la4:1 la4 si4:2 la4:1 la4 si4:2 la4:1 si4 do5 si4 la4 si4:.5 la4 fa4:2 mi4:1 do4 mi4 fa4 mi4 mi4:.5 do4 si3:2",
    "himno de cumpleaños": "sol4:.75 sol4:.25 la4:1 sol4 do5 si4:2 sol4:.75 sol4:.25 la4:1 sol4 re5 do5:2",
    "estrellita": "do4:1 do4 sol4 sol4 la4 la4 sol4:2 fa4:1 fa4 mi4 mi4 re4 re4 do4:2",
    "campanas (villancico)": "sib4:1 la4:.5 sib4 sol4:1 sib4:1 la4:.5 sib4 sol4:1",
    "titanic": "fa4:1.5 fa4:.5 fa4:1 fa4 mi4 fa4:2 fa4:1 mi4 fa4:2 sol4:1 la4:2 sol4:2",
    "el bueno y el malo": "la4:.25 re5 la4 re5 la4:1 fa4 sol4 re4:2",
    "misión imposible": "sol4:1.5 sol4 sib4:1 do5 sol4:1.5 sol4 fa4:1 fa#4",
    "piratas (tema de amor)": "re4:1 fa4 sol4 la4:2 sol4:1 fa4 mi4 re4:2",
    "corazón valiente": "la4:1 re5:2 mi5:1 fa#5:2 mi5:1 re5:2 si4:1 la4:3",
    "último mohicano": "re5:1 do5:.5 re5 la4:2 re5:1 do5:.5 re5 mi5:1 fa5 mi5 re5 do5",
    "gladiador": "re4:2 mi4:1 fa4 mi4:2 re4:1 do4 re4:3",
}

PROHIBIDOS = {  # arranques de tres notas (intervalos) que no queremos al empezar una melodía
    "Si-Re-La (nana)": (3, -5), "Fa-La-Si (bosque)": (4, 2), "La-Re-Fa (tiempo)": (-7, 3),
    "La-Re-Fa hacia arriba": (5, 3), "Re-La-Fa (sol)": (7, -4), "La-Fa-Re' (sol)": (-4, 9),
    "Re-Si-La (yegua)": (-3, -2), "Re-Fa-Re' (tormenta)": (3, 9),
}


def intervalos(notas):
    return [notas[i + 1] - notas[i] for i in range(len(notas) - 1)]


def linea(texto):
    ev, _ = lee_frase(texto)
    return [e[2][-1] for e in ev], [e[1] for e in ev]


def linea_de_pista(p):
    """De una pista saca la voz de arriba, nota por nota (sin adornos ni dobles)."""
    notas = sorted(p["notas"])
    sal, durs = [], []
    for i, (t, d, num, v) in enumerate(notas):
        if d < 0.13:
            continue
        if sal and abs(t - sal[-1][0]) < 0.05:
            if num > sal[-1][1]:
                sal[-1] = (t, num)
            continue
        sal.append((t, num))
    ts = [q[0] for q in sal]
    durs = [ts[i + 1] - ts[i] for i in range(len(ts) - 1)] + [1.0]
    return [q[1] for q in sal], durs, ts


def parecido_ritmo(d1, d2):
    """1.0 si las duraciones guardan la misma proporción."""
    a = [x / sum(d1) for x in d1]
    b = [x / sum(d2) for x in d2]
    return 1.0 - sum(abs(x - y) for x, y in zip(a, b)) / 2.0


def compara(notas, durs, ts, quien, largo=6):
    hallazgos = []
    iv = intervalos(notas)
    for nom, texto in FAMOSAS.items():
        fn, fd = linea(texto)
        fiv = intervalos(fn)
        for i in range(len(iv) - (largo - 2)):
            trozo = iv[i:i + largo - 1]
            if max(durs[i:i + largo - 1]) > 6:      # hay un silencio largo en medio: no es un giro
                continue
            for j in range(len(fiv) - (largo - 2)):
                if trozo == fiv[j:j + largo - 1]:
                    rit = parecido_ritmo(durs[i:i + largo - 1], fd[j:j + largo - 1])
                    escala = all(abs(x) <= 2 for x in trozo) and rit < 0.9
                    hallazgos.append((quien, nom, ts[i], [nombre(q) for q in notas[i:i + largo]], rit, escala))
    return hallazgos


def revisa(nom):
    par = json.load(open(os.path.join(OBRA, nom + ".partitura.json")))
    cantos = par.get("cantos") or ([par["melodia"]] if par["melodia"] else [])
    malos = 0
    suaves = [0]
    for p in par["pistas"]:
        if p["nombre"] not in cantos:
            continue
        notas, durs, ts = linea_de_pista(p)
        iv = intervalos(notas)
        if len(iv) >= 2 and p["nombre"] == par["melodia"]:
            for q, par_iv in PROHIBIDOS.items():
                if tuple(iv[:2]) == par_iv:
                    print("   CAMBIAR %s/%s: arranca como %s" % (nom, p["nombre"], q))
                    malos += 1
        vistos = set()
        for (quien, fam, t, ns, rit, escala) in compara(notas, durs, ts, p["nombre"]):
            clave = (fam, tuple(ns))
            if clave in vistos:
                continue
            vistos.add(clave)
            if escala:
                if "-v" in sys.argv:
                    print("   (grados conjuntos, ritmo %.0f%%) %s/%s pulso %.1f %s ~ «%s»" % (100 * rit, nom, quien, t, " ".join(ns), fam))
                suaves[0] += 1
            else:
                print("   CAMBIAR %s/%s pulso %.1f: %s = «%s» (ritmo %.0f%%)" % (nom, quien, t, " ".join(ns), fam, 100 * rit))
                malos += 1
        # coincidencias de 5 notas con ritmo casi igual: sólo aviso
        for (quien, fam, t, ns, rit, escala) in compara(notas, durs, ts, p["nombre"], largo=5):
            if rit > 0.93 and "-v" in sys.argv and (fam, tuple(ns)) not in vistos:
                vistos.add((fam, tuple(ns)))
                print("   aviso %s/%s pulso %.1f: 5 notas %s con ritmo igual a «%s»" % (nom, quien, t, " ".join(ns), fam))
    print("%s: %d melodías revisadas (%s), %d por cambiar, %d roces por grados conjuntos con otro ritmo" % (
        nom, len(cantos), ", ".join(cantos), malos, suaves[0]))
    return malos


if __name__ == "__main__":
    pedidos = [q for q in sys.argv[1:] if q != "-v"]
    todos = sorted(f[:-15] for f in os.listdir(OBRA) if f.endswith(".partitura.json"))
    total = 0
    for nom in todos:
        if nom != "prueba" and (not pedidos or nom in pedidos):
            total += revisa(nom)
    print("Motivos famosos en la lista: %d.  Por cambiar: %d" % (len(FAMOSAS), total))
