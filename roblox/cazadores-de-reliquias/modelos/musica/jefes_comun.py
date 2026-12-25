# -*- coding: utf-8 -*-
"""Lo que comparten todos los jefes: la orquesta con su mezcla, el golpe con remolino de la
entrada (la cortina de aura que se cierra) y la transformación de la furia."""
from taller_musica import *


class Orq:
    """Crea los grupos de mezcla y las pistas de orquesta de un jefe."""

    def __init__(self, p, **niveles):
        self.p = p
        base = dict(canto=-17.0, metales=-18.5, cuerdas=-20.0, coro=-21.0, bajo=-20.0, tambores=-17.5,
                    kit=-22.0, color=-21.0)
        base.update(niveles)
        p.grupo("canto", nivel=base["canto"], sala=0.32, pa=200)
        p.grupo("metales", nivel=base["metales"], sala=0.28, pa=70, eq=[(2600, 2.0, 2.0)])
        p.grupo("cuerdas", nivel=base["cuerdas"], sala=0.30, pa=110)
        p.grupo("coro", nivel=base["coro"], sala=0.50, pa=150, pb=9000)
        p.grupo("bajo", nivel=base["bajo"], sala=0.08, pb=3500, eq=[(240, 3.0, 1.2)])
        p.grupo("tambores", nivel=base["tambores"], sala=0.16, eq=[(210, 2.0, 1.5), (3500, 2.5, 2.0)])
        p.grupo("kit", nivel=base["kit"], sala=0.2, pa=100)
        p.grupo("color", nivel=base["color"], sala=0.3, pa=110)
        P = p.pista
        self.tpt = P("trompetas", 56, "metales", pan=0.25)
        self.cor = P("cornos", 60, "metales", pan=-0.3)
        self.tbn = P("trombones", 57, "metales", pan=0.3)
        self.tuba = P("tuba", 58, "metales", pan=0.1)
        self.vln = P("violines", 48, "cuerdas", pan=-0.35)
        self.vla = P("violas", 48, "cuerdas", pan=0.15)
        self.lentas = P("cuerdas lentas", 49, "cuerdas", pan=0.0)
        self.trem = P("trémolo", 44, "cuerdas", pan=-0.1)
        self.piz = P("pizzicato", 45, "cuerdas", pan=0.1)
        self.cb = P("contrabajos", 48, "bajo", pan=0.2)
        self.vc = P("chelos", 48, "bajo", pan=0.3)
        self.ah = P("coro ah", 52, "coro", pan=-0.1)
        self.oh = P("coro oh", 53, "coro", pan=0.1)
        self.timb = P("timbales", 47, "tambores", pan=-0.2)
        self.bombo = P("bombo", 116, "tambores", banco=8, fijo=True)
        self.taiko = P("taiko", 116, "tambores", pan=0.15, fijo=True)
        self.tom = P("tom", 117, "tambores", pan=-0.15, fijo=True)
        self.kit = P("batería de orquesta", 48, "kit", kit=True)

    # --- bajo: contrabajos y chelos una octava arriba (para que se oiga en bocina chica)
    def grave(self, t, dur, num, vel=92, corto=False):
        if isinstance(num, str):
            num = n(num)
        d = dur * 0.55 if corto else dur
        self.cb.pon(t, d, num, vel)
        self.vc.pon(t, d, num + 12, vel - 4)

    def golpe(self, t, raiz, vel=120, plato=True, metal=True, bombazo_db=-15.0):
        """El golpe enorme: bombo, timbal, taiko, plato, metales graves y un trueno hecho a mano."""
        if isinstance(raiz, str):
            raiz = n(raiz)
        self.bombo.pon(t, 3, 43, vel, humano=False)
        self.taiko.pon(t, 3, 48, vel - 4, humano=False)
        self.timb.pon(t, 3, raiz if raiz >= 40 else raiz + 12, vel - 2, humano=False)
        if plato:
            self.kit.pon(t, 4, 57, vel - 14, humano=False)
            self.kit.pon(t, 4, 59, vel - 20, humano=False)
        if metal:
            self.tbn.pon(t, 1.2, raiz + 12, vel - 6)
            self.tuba.pon(t, 1.2, raiz, vel - 6)
            self.cor.pon(t, 1.2, raiz + 24, vel - 10)
        self.grave(t, 1.5, raiz, vel - 8)
        if bombazo_db is not None:
            self.p.extra(t, bombazo(), nivel=bombazo_db, sala=0.35)

    def entrada(self, t0, pulsos, raiz, tension, remolino_db=-21.0, semilla=3):
        """Golpe en el primer instante, remolino que sube y redobles que crecen hasta arrancar."""
        p = self.p
        r = n(raiz) if isinstance(raiz, str) else raiz
        self.golpe(t0, r)
        dur = p.seg(t0 + pulsos) - p.seg(t0 + 0.4)
        p.extra(t0 + 0.4, remolino(dur, semilla=semilla), nivel=remolino_db, sala=0.3)
        self.trem.tenido(t0 + 0.6, pulsos - 0.65, tension, vel=84, v0=28, v1=127)
        self.cb.tenido(t0 + 1.5, pulsos - 1.55, [r, r + 12], vel=80, v0=40, v1=127)
        self.timb.redoble(t0 + pulsos * 0.5, t0 + pulsos, r + 12 if r < 40 else r, 34, 112, paso=0.125)
        self.kit.redoble(t0 + pulsos * 0.45, t0 + pulsos, 59, 18, 84, paso=0.125)
        return t0 + pulsos

    def furia(self, t0, pulsos, raiz, metal, voces, semilla=8):
        """La transformación: todo calla, golpe, y un rugido de metales y coro que crece."""
        p = self.p
        r = n(raiz) if isinstance(raiz, str) else raiz
        p.calla(t0)
        s = 0.75                                    # pulsos de silencio antes del golpe
        self.golpe(t0 + s, r, vel=124)
        d = pulsos - s
        self.tbn.tenido(t0 + s + 0.5, d - 0.55, [r + 12, r + 13], vel=96, v0=40, v1=127)   # choque de semitono
        self.tuba.tenido(t0 + s + 0.5, d - 0.55, [r], vel=96, v0=40, v1=127)
        if isinstance(metal, str):
            metal = [n(x) for x in metal.split("+")]
        if isinstance(voces, str):
            voces = [n(x) for x in voces.split("+")]
        self.cor.tenido(t0 + s + d * 0.25, d * 0.75 - 0.05, metal, vel=100, v0=50, v1=127)
        self.tpt.tenido(t0 + s + d * 0.55, d * 0.45 - 0.05, [q + 12 for q in metal[-2:]], vel=104, v0=60, v1=127)
        self.ah.tenido(t0 + s + d * 0.2, d * 0.8 - 0.05, voces, vel=100, v0=44, v1=127)
        self.oh.tenido(t0 + s + d * 0.2, d * 0.8 - 0.05, [q - 12 for q in voces], vel=100, v0=44, v1=127)
        self.trem.tenido(t0 + s + 0.3, d - 0.35, [q + 12 for q in metal], vel=90, v0=40, v1=127)
        self.timb.redoble(t0 + s + d * 0.3, t0 + pulsos, r + 12 if r < 40 else r, 44, 120, paso=0.125)
        self.kit.redoble(t0 + s + d * 0.4, t0 + pulsos, 59, 24, 96, paso=0.125)
        dur = p.seg(t0 + pulsos) - p.seg(t0 + s + 0.3)
        p.extra(t0 + s + 0.3, remolino(dur, f0=300, f1=8000, semilla=semilla), nivel=-20.0, sala=0.3)
        return t0 + pulsos


def arma_jefe(p, O, calma, furia, entrada, ppm_furia, tr_furia, x_calma, x_furia, pulsos_furia,
              hueco=2.0, entrada_furia=None):
    """Monta el archivo completo de un jefe:
    entrada -> A (calma) -> repetición para el bucle -> silencio -> entrada de furia -> B -> repetición.
    'entrada', 'calma' y 'furia' son funciones que reciben el pulso donde empiezan y devuelven donde acaban."""
    p.marca(0, "entra")
    a0 = entrada(0.0)
    a1 = calma(a0)
    bucle = p.repite(a0, a1, x_calma)
    p.marca(a1, "rep")
    F = a1 + x_calma + hueco
    p.calla(a1 + x_calma + 0.5)          # corta en seco: el hueco deja morir la cola antes de la furia
    p.tempo(F, ppm_furia)
    p.tr = tr_furia
    p.marca(F, "¡furia!")
    b0 = entrada_furia(F) if entrada_furia else F + pulsos_furia
    b1 = furia(b0)
    bucle_f = p.repite(b0, b1, x_furia)
    p.marca(b1, "rep")
    p.tr = 0
    p.termina(b1 + x_furia, bucle=bucle, furia={"entra": p.seg(F), "bucle": bucle_f})
    return p


class Armonia:
    """Lleva la cuenta de qué acorde suena en cada pulso.
    tabla: nombre -> (clases de nota, bajo, notas para arpegios, acorde para coro y cuerdas)."""

    def __init__(self, p, tabla):
        self.p = p
        self.tabla = {}
        for nom, (clases, bajo, arp, acorde) in tabla.items():
            self.tabla[nom] = dict(nombre=nom, clases=clases, r=n(bajo), ns=[n(x) for x in arp.split()],
                                   ac=[n(x) for x in acorde.split("+")])
        self.tramos = []

    def pon(self, t, lista):
        """lista: 'Mi:4 Fa:2 Mi:2 ...' (acorde:pulsos).  Devuelve el pulso final."""
        for ficha in lista.split():
            nom, d = ficha.split(":")
            d = float(eval(d))
            self.p.acorde(t, self.tabla[nom]["clases"])
            self.tramos.append((t, t + d, nom))
            t += d
        return t

    def en(self, t):
        for (a, z, nom) in reversed(self.tramos):
            if a - 1e-6 <= t < z - 1e-6:
                return self.tabla[nom]
        raise ValueError("sin acorde en el pulso %s" % t)

    def cambios(self, t0, t1):
        """Tramos (inicio, fin, acorde) entre t0 y t1."""
        return [(max(a, t0), min(z, t1), self.tabla[nom]) for (a, z, nom) in self.tramos
                if z > t0 + 1e-6 and a < t1 - 1e-6 and a >= t0 - 1e-6]
