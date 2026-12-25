# -*- coding: utf-8 -*-
"""Taller de música: de notas escritas a mano a un .ogg listo para el juego.

Camino: notas -> MIDI por grupos -> WAV por grupos (fluidsynth) -> mezcla
(ecualización, paneo, reverberación de sala) -> máster (compresión suave,
limitador, volumen medido en LUFS) -> .ogg + .json.

Todo se mide en "pulsos" (el pulso es la negra, o la negra con puntillo en
compases de 6/8 y 12/8).  Las notas se escriben con nombres en español:
    "mi5:1.5 fa#5:.5 sol5:1 si5:1"   (nota:duración en pulsos)
Si no se pone duración u octava, se repite la anterior.  "-" es silencio,
"re3+la3+fa4" es un acorde, "fa5>mi5" es un adorno (fa rápido antes de mi),
"!" acentúa, "?" suaviza y "^" hace la nota corta.
"""
import hashlib
import json
import math
import os
import random
import re
import struct
import subprocess
import sys

import numpy as np

# lo que sale no va en el repositorio: se queda en .herramientas/musica (sal/ = las canciones listas; obra/ = pedazos para revisar)
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../.herramientas/musica")
T = os.path.abspath(T)
OBRA = os.path.join(T, "obra")
SAL = os.path.join(T, "sal")
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
FS = 44100
# El MIDI se escribe en tiempo real, no en pulsos: la "negra" del archivo dura siempre 0.64 s y
# tiene 9600 pasos (15000 pasos por segundo).  fluidsynth reparte las notas en bloques de 64
# muestras y cuenta el tiempo en milisegundos enteros; las dos cosas coinciden cada 0.64 s, así
# que si un bucle dura un múltiplo exacto de 0.64 s la repetición sale idéntica muestra a muestra.
TPP = 9600
PASOS_SEG = 15000.0
REJA = 0.64

os.makedirs(OBRA, exist_ok=True)
os.makedirs(SAL, exist_ok=True)

# ---------------------------------------------------------------- notas ----
_SEMI = {"do": 0, "re": 2, "mi": 4, "fa": 5, "sol": 7, "la": 9, "si": 11}
_RE_NOTA = re.compile(r"^(do|re|mi|fa|sol|la|si)(#|b)?(-?\d)?$")
NOMBRES = ["do", "do#", "re", "mib", "mi", "fa", "fa#", "sol", "lab", "la", "sib", "si"]


def nota(txt, octava=None):
    """'fa#5' -> 78 (do4 = 60).  Devuelve (número, octava usada)."""
    m = _RE_NOTA.match(txt)
    if not m:
        raise ValueError("nota mal escrita: %r" % txt)
    o = int(m.group(3)) if m.group(3) is not None else octava
    if o is None:
        raise ValueError("falta la octava en %r" % txt)
    v = 12 * (o + 1) + _SEMI[m.group(1)] + {"#": 1, "b": -1, None: 0}[m.group(2)]
    return v, o


def n(txt):
    return nota(txt)[0]


def nombre(num):
    return "%s%d" % (NOMBRES[num % 12], num // 12 - 1)


def _dur(txt):
    if "/" in txt:
        a, b = txt.split("/")
        return float(a) / float(b)
    return float(txt)


def lee_frase(texto):
    """Convierte el texto en una lista de (inicio, duración, [notas], marca, adorno)."""
    t = 0.0
    dur = 1.0
    octava = None
    sal = []
    for ficha in texto.split():
        if ficha == "|":
            continue
        marca = ""
        while ficha and ficha[-1] in "!?^":
            marca += ficha[-1]
            ficha = ficha[:-1]
        if ":" in ficha:
            ficha, d = ficha.split(":")
            dur = _dur(d)
        if ficha == "-":
            t += dur
            continue
        adorno = None
        if ">" in ficha:
            a, ficha = ficha.split(">")
            adorno, octava = nota(a, octava)
        notas = []
        for parte in ficha.split("+"):
            v, octava = nota(parte, octava)
            notas.append(v)
        sal.append((t, dur, notas, marca, adorno))
        t += dur
    return sal, t


def largo(texto):
    return lee_frase(texto)[1]


# Registro real aproximado de cada instrumento (programa GM): (grave, agudo)
RANGOS = {
    79: (60, 91), 75: (60, 96), 77: (55, 91), 73: (60, 96), 72: (74, 108), 68: (58, 91), 69: (52, 81),
    71: (50, 91), 70: (34, 72), 46: (24, 103), 52: (43, 86), 53: (36, 81), 54: (43, 84), 48: (28, 103),
    49: (28, 103), 44: (28, 100), 45: (28, 96), 40: (55, 103), 41: (48, 91), 42: (36, 76), 43: (24, 67),
    47: (36, 60), 60: (34, 77), 57: (34, 72), 58: (24, 58), 56: (52, 86), 61: (34, 84), 19: (24, 96),
    14: (48, 81), 12: (45, 96), 13: (65, 108), 11: (53, 89), 9: (72, 108), 8: (60, 108), 10: (60, 96),
    108: (48, 96), 107: (43, 91), 106: (43, 84), 111: (58, 91), 104: (48, 89), 15: (48, 91),
    116: (24, 72), 117: (30, 72), 55: (36, 84), 6: (29, 89), 32: (28, 60), 38: (24, 60), 24: (40, 84),
    105: (48, 84), 110: (55, 96), 109: (58, 84), 112: (60, 108), 113: (55, 84), 114: (52, 88), 115: (48, 96),
    0: (21, 108), 16: (36, 96), 20: (36, 96), 62: (36, 84), 63: (36, 84), 78: (60, 96), 76: (60, 96),
    74: (60, 96), 21: (41, 89), 51: (36, 96), 50: (36, 96), 89: (36, 96), 91: (36, 96), 94: (36, 96),
    95: (36, 96), 88: (36, 96), 98: (48, 96), 119: (36, 96), 118: (36, 84), 59: (52, 82), 65: (49, 81),
}


# ---------------------------------------------------------------- pistas ----
class Pista:
    def __init__(self, pieza, nombre, prog, grupo, banco=0, pan=0.0, vol=100, kit=False, bend=2, fijo=False):
        self.pieza = pieza
        self.nombre = nombre
        self.prog = prog
        self.grupo = grupo
        self.banco = banco
        self.pan = pan
        self.vol = vol
        self.kit = kit
        self.bend = bend
        self.fijo = fijo      # no se transporta cuando la pieza sube de tono (tambores)
        self.notas = []   # [inicio, dur, nota, vel, desfase_seg]
        self.ccs = []     # [inicio, número, valor]
        self.bends = []   # [inicio, valor -1..1]

    # --- lo básico
    def pon(self, t, dur, num, vel, humano=True):
        az = self.pieza.azar
        dt = az.uniform(-0.008, 0.008) if humano else 0.0
        dv = az.randint(-6, 6) if humano else 0
        if not (self.kit or self.fijo):
            num += self.pieza.tr
        self.notas.append([t, dur, int(num), int(max(1, min(127, vel + dv))), dt])

    def cc(self, t, num, val):
        self.ccs.append([t, num, int(max(0, min(127, val)))])

    def rampa(self, t0, t1, num, v0, v1, paso=0.0625, curva=1.0):
        k = max(1, int(round((t1 - t0) / paso)))
        for i in range(k + 1):
            u = i / k
            self.cc(t0 + (t1 - t0) * u, num, v0 + (v1 - v0) * (u ** curva))

    def desliza(self, t0, t1, b0, b1, paso=0.03125, curva=1.0):
        """Mueve la afinación (pitch bend) de b0 a b1, en semitonos."""
        k = max(1, int(round((t1 - t0) / paso)))
        for i in range(k + 1):
            u = i / k
            self.bends.append([t0 + (t1 - t0) * u, (b0 + (b1 - b0) * (u ** curva)) / self.bend])

    # --- frases con vida
    def frase(self, t, texto, vel=84, tr=0, lig=0.06, corta=0.45, arco=10, exp=True, vib=40,
              suelto=False, crece=0):
        """Toca una frase. lig = traslape del ligado (pulsos); suelto = todas las notas cortas.
        arco = cuánto sube el volumen hacia el centro de la frase; crece = subida de principio a fin."""
        ev, fin = lee_frase(texto)
        if not ev:
            return t + fin
        seg = self.pieza.seg
        alturas = sorted(max(x[2]) for x in ev)
        medio = alturas[len(alturas) // 2]
        compas = self.pieza.compas
        for (ti, d, notas, marca, adorno) in ev:
            u = ti / fin if fin > 0 else 0
            v = vel + arco * (math.sin(math.pi * min(1.0, u * 1.15) ** 0.9) - 0.45) + crece * u
            v += max(-7, min(8, 0.55 * (max(notas) - medio)))
            pos = (t + ti) % compas
            if abs(pos) < 0.02 or abs(pos - compas) < 0.02:
                v += 4
            elif abs((t + ti) * 2 % 2 - 1) < 0.02:
                v -= 3
            if "!" in marca:
                v += 14
            if "?" in marca:
                v -= 14
            corta_esta = suelto or "^" in marca
            dd = d * corta if corta_esta else d + lig
            if corta_esta:
                dd = min(dd, d * 0.9)
            ini = t + ti
            if adorno is not None:
                ga = min(0.11, d * 0.3) * (self.pieza.ppm_en(ini) / 60.0)  # ~0.11 s
                ga = min(ga, d * 0.4)
                self.pon(ini - ga, ga + 0.02, adorno + tr, v - 12)
            for k, num in enumerate(notas):
                self.pon(ini, dd, num + tr, v - (3 if k < len(notas) - 1 and len(notas) > 1 else 0))
            dur_seg = seg(ini + d) - seg(ini)
            if not corta_esta and not self.kit:
                if exp and dur_seg >= 0.8:
                    self.rampa(ini, ini + d * 0.4, 11, 96, 122, curva=0.8)
                    self.rampa(ini + d * 0.45, ini + d, 11, 122, 90, curva=1.3)
                    self.cc(ini + d + 0.01, 11, 104)
                if vib and dur_seg >= 0.6:
                    self.cc(ini, 1, 0)
                    self.rampa(ini + d * 0.3, ini + d * 0.65, 1, 0, vib)
                    self.cc(ini + d, 1, 0)
        return t + fin

    def ritmo(self, t, patron, paso, num, veces=1, fuerte=112, medio=84, flojo=58, dur=None, humano=True):
        """Patrón de golpes: X fuerte, x medio, o flojo, . silencio."""
        fuerzas = {"X": fuerte, "x": medio, "o": flojo}
        patron = patron.replace(" ", "").replace("|", "")
        nums = num if isinstance(num, (list, tuple)) else [num]
        for r in range(veces):
            for i, c in enumerate(patron):
                if c in fuerzas:
                    for q in nums:
                        self.pon(t + (r * len(patron) + i) * paso, dur or paso * 0.9, q, fuerzas[c], humano)
        return t + veces * len(patron) * paso

    def arpegio(self, t, notas, paso, total, vel=70, forma=None, dur=None, onda=6, tr=0):
        """Arpegio que recorre 'notas' (lista de números) siguiendo 'forma' (índices)."""
        forma = forma or list(range(len(notas)))
        k = int(round(total / paso))
        for i in range(k):
            num = notas[forma[i % len(forma)] % len(notas)] + tr
            v = vel + onda * math.sin(2 * math.pi * i / len(forma)) + (5 if i % len(forma) == 0 else 0)
            self.pon(t + i * paso, dur or paso * 1.8, num, v)
        return t + total

    def redoble(self, t0, t1, num, v0, v1, paso=0.125, curva=1.5):
        k = max(1, int(round((t1 - t0) / paso)))
        nums = num if isinstance(num, (list, tuple)) else [num]
        for i in range(k):
            u = i / k
            for q in nums:
                self.pon(t0 + (t1 - t0) * u, paso * 1.5, q, v0 + (v1 - v0) * (u ** curva))

    def rasgueo(self, t, notas, dur, vel=72, sep=0.06, tr=0):
        """Acorde de arpa: las notas entran una tras otra, de grave a agudo."""
        if isinstance(notas, str):
            notas = [n(x) for x in notas.split("+")]
        for i, num in enumerate(notas):
            self.pon(t + i * sep, dur - i * sep, num + tr, vel - 4 + 2 * i)
        return t + dur

    def gliss(self, t0, t1, n0, n1, escala, v0=50, v1=90):
        """Glissando de arpa por las notas de la escala (clases de nota 0-11)."""
        notas = [q for q in range(min(n0, n1), max(n0, n1) + 1) if q % 12 in escala]
        if n1 < n0:
            notas.reverse()
        for i, q in enumerate(notas):
            u = i / max(1, len(notas) - 1)
            self.pon(t0 + (t1 - t0) * u, 1.5, q, v0 + (v1 - v0) * u)

    def tenido(self, t, dur, notas, vel=70, v0=80, v1=115, v2=None, tr=0):
        """Acorde largo con expresión que crece (v0 -> v1) y luego va a v2."""
        if isinstance(notas, str):
            notas = [n(x) for x in notas.split("+")]
        for num in notas:
            self.pon(t, dur, num + tr, vel)
        if v2 is None:
            self.rampa(t, t + dur, 11, v0, v1)
        else:
            self.rampa(t, t + dur * 0.5, 11, v0, v1)
            self.rampa(t + dur * 0.5, t + dur, 11, v1, v2)
        return t + dur


# ---------------------------------------------------------------- pieza ----
class Pieza:
    def __init__(self, nombre, ppm, tono, idea, compas=4.0, semilla=7, objetivo=-15.0,
                 sala=2.6, cola=3.0):
        self.nombre = nombre
        self.tono = tono
        self.idea = idea
        self.compas = compas
        self.tempos = [(0.0, float(ppm))]
        self.azar = random.Random(semilla)
        self.pistas = []
        self.grupos = {}      # nombre -> ajustes de mezcla
        self._niveles = {}
        self.extras = []      # sonidos hechos con numpy: (segundo, onda estéreo, nivel dB, envío a sala)
        self.objetivo = objetivo
        self.sala = sala
        self.cola = cola
        self.meta = {}
        self.melodia = None   # pista cuya melodía se revisa
        self.acordes = []     # [(pulso, [clases de nota])] para revisar disonancias
        self.tr = 0           # transporte general (la furia de un jefe suele subir un tono)
        self.cantos = []      # otras pistas con melodía, para compararlas con las famosas
        self.marcas = []      # [(pulso, nombre)] secciones, para ver cómo crece el arreglo
        self.aire = 3.0       # dB de realce por encima de 3 kHz en el máster

    # --- tiempo
    def tempo(self, pulso, ppm):
        self.tempos.append((float(pulso), float(ppm)))
        self.tempos.sort()

    def ppm_en(self, pulso):
        v = self.tempos[0][1]
        for (b, p) in self.tempos:
            if b <= pulso + 1e-9:
                v = p
        return v

    def seg(self, pulso):
        s = 0.0
        for i, (b, p) in enumerate(self.tempos):
            sig = self.tempos[i + 1][0] if i + 1 < len(self.tempos) else float("inf")
            if pulso <= b:
                break
            s += (min(pulso, sig) - b) * 60.0 / p
        return s

    def acorde(self, pulso, clases):
        """Anota la armonía (clases de nota 0-11) para revisar la melodía contra el acorde."""
        self.acordes.append((pulso, [(c + self.tr) % 12 for c in clases]))

    def marca(self, pulso, nombre):
        self.marcas.append((pulso, nombre))

    def _por_seccion(self, x, fin):
        """Volumen (dB) de un sonido en cada sección marcada."""
        sal = []
        ms = sorted(self.marcas) + [(fin, "fin")]
        for i in range(len(ms) - 1):
            a, z = int(self.seg(ms[i][0]) * FS), int(self.seg(ms[i + 1][0]) * FS)
            tr = x[a:z]
            sal.append(round(10 * math.log10(max(float((tr ** 2).mean()) * 2, 1e-10)), 1) if len(tr) else -99.0)
        return sal

    # --- instrumentos
    def grupo(self, nombre, nivel=-20.0, sala=0.2, pa=None, pb=None, eq=(), ancho=1.0):
        """nivel = volumen del grupo (LUFS propios) antes del máster; sala = cuánto va a la reverberación;
        pa/pb = filtros pasa-altas / pasa-bajas (Hz); eq = [(Hz, dB, ancho en octavas)]."""
        self.grupos[nombre] = dict(nivel=nivel, sala=sala, pa=pa, pb=pb, eq=list(eq), ancho=ancho)

    def pista(self, nombre, prog, grupo, **kw):
        if grupo not in self.grupos:
            raise ValueError("grupo sin definir: " + grupo)
        p = Pista(self, nombre, prog, grupo, **kw)
        self.pistas.append(p)
        return p

    def extra(self, pulso, onda, nivel=-20.0, sala=0.2):
        self.extras.append((pulso, onda, nivel, sala))

    # --- bucle: repite los primeros x pulsos de la sección después de su final
    def repite(self, a0, a1, x, mas=0.5):
        """Copia lo que empieza en [a0, a0+x+mas) al final de la sección (a1) y devuelve el bucle
        en segundos: [a0+x, a1+x]."""
        self.cuadra(a0, a1)
        for (t, cl) in list(self.acordes):
            if a0 <= t < a0 + x + 2:
                self.acordes.append((t - a0 + a1, cl))
        x0 = x
        x = x + mas
        for ev in list(self.extras):
            if a0 <= ev[0] < a0 + x - 1e-6:
                self.extras.append((ev[0] - a0 + a1,) + tuple(ev[1:]))
        for p in self.pistas:
            for ev in list(p.notas):
                if a0 - 0.2 <= ev[0] < a0 + x - 1e-6 and ev[0] < a1 - 0.3:
                    p.notas.append([ev[0] - a0 + a1] + ev[1:])
            for ev in list(p.ccs):
                if a0 <= ev[0] < a0 + x - 1e-6:
                    p.ccs.append([ev[0] - a0 + a1] + ev[1:])
            for ev in list(p.bends):
                if a0 <= ev[0] < a0 + x - 1e-6:
                    p.bends.append([ev[0] - a0 + a1] + ev[1:])
        return [self.seg(a0 + x0), self.seg(a1 + x0)]

    def calla(self, t):
        """Corta todo lo que siga sonando en el pulso t (para dejar un silencio limpio)."""
        for p in self.pistas:
            for ev in p.notas:
                if ev[0] < t and ev[0] + ev[1] > t:
                    ev[1] = t - ev[0]

    # --- MIDI
    def _pasos(self, pulso, dt=0.0):
        return max(0, int(round((self.seg(pulso) + dt) * PASOS_SEG)))

    def cuadra(self, a0, a1):
        """Retoca apenas el pulso del tramo [a0, a1] para que dure un múltiplo exacto de 0.64 s."""
        i = max(k for k, (b, _p) in enumerate(self.tempos) if b <= a0 + 1e-9)
        sig = self.tempos[i + 1][0] if i + 1 < len(self.tempos) else float("inf")
        if sig < a1 - 1e-9:
            raise ValueError("el tramo del bucle cruza un cambio de pulso")
        dur = (a1 - a0) * 60.0 / self.tempos[i][1]
        k = max(1, round(dur / REJA))
        self.tempos[i] = (self.tempos[i][0], (a1 - a0) * 60.0 / (k * REJA))

    def _midi(self, pistas, fin):
        def vl(x):
            b = [x & 0x7F]
            x >>= 7
            while x:
                b.append((x & 0x7F) | 0x80)
                x >>= 7
            return bytes(reversed(b))

        def trozo(evs):
            evs.sort(key=lambda e: (e[0], e[1]))
            d = bytearray()
            ant = 0
            for (tk, _o, dato) in evs:
                d += vl(tk - ant) + dato
                ant = tk
            d += b"\x00\xff\x2f\x00"
            return b"MTrk" + struct.pack(">I", len(d)) + bytes(d)

        trozos = []
        trozos.append(trozo([(0, 0, b"\xff\x51\x03" + struct.pack(">I", int(REJA * 1e6))[1:])]))
        libres = [c for c in range(16) if c != 9]
        for p in pistas:
            ch = 9 if p.kit else libres.pop(0)
            evs = []
            ini = [(0xB0 | ch, 0, p.banco), (0xB0 | ch, 32, 0), (0xC0 | ch, p.prog),
                   (0xB0 | ch, 7, p.vol), (0xB0 | ch, 10, int(round(64 + 63 * p.pan))),
                   (0xB0 | ch, 91, 0), (0xB0 | ch, 93, 0), (0xB0 | ch, 11, 104),
                   (0xB0 | ch, 101, 0), (0xB0 | ch, 100, 0), (0xB0 | ch, 6, p.bend), (0xB0 | ch, 38, 0)]
            if p.kit:
                ini = [(0xC0 | ch, p.prog), (0xB0 | ch, 7, p.vol), (0xB0 | ch, 10, int(round(64 + 63 * p.pan))),
                       (0xB0 | ch, 91, 0), (0xB0 | ch, 93, 0)]
            for k, m in enumerate(ini):
                evs.append((0, -20 + k, bytes(m)))
            # evita que dos notas iguales se pisen
            por_nota = {}
            for ev in sorted(p.notas, key=lambda e: e[0]):
                a = self._pasos(ev[0], ev[4])
                z = max(a + 10, self._pasos(ev[0] + ev[1], ev[4]))
                ult = por_nota.get(ev[2])
                if ult and ult[1] > a - 4:
                    ult[1] = max(ult[0] + 4, a - 4)
                reg = [a, z, ev[2], ev[3]]
                por_nota[ev[2]] = reg
                evs.append(reg)
            notas = [e for e in evs if isinstance(e, list)]
            evs = [e for e in evs if not isinstance(e, list)]
            for (a, z, num, vel) in notas:
                evs.append((a, 2, bytes((0x90 | ch, num, vel))))
                evs.append((z, 1, bytes((0x80 | ch, num, 0))))
            for (t, num, val) in p.ccs:
                evs.append((self._pasos(t), 0, bytes((0xB0 | ch, num, val))))
            for (t, val) in p.bends:
                v = int(max(0, min(16383, 8192 + val * 8191)))
                evs.append((self._pasos(t), 0, bytes((0xE0 | ch, v & 0x7F, v >> 7))))
            evs.append((self._pasos(fin), 3, bytes((0xB0 | ch, 11, 100))))
            trozos.append(trozo(evs))
        return b"MThd" + struct.pack(">IHHH", 6, 1, len(trozos), TPP) + b"".join(trozos)

    # --- de MIDI a sonido
    def _toca_grupo(self, g, fin):
        pistas = [p for p in self.pistas if p.grupo == g and p.notas]
        if not pistas:
            return None
        datos = self._midi(pistas, fin)
        clave = hashlib.sha1(datos + b"v4").hexdigest()[:16]
        carpeta = os.path.join(OBRA, self.nombre)
        os.makedirs(carpeta, exist_ok=True)
        mid = os.path.join(carpeta, g + ".mid")
        wav = os.path.join(carpeta, g + "." + clave + ".wav")
        with open(mid, "wb") as f:
            f.write(datos)
        if not os.path.exists(wav):
            for viejo in os.listdir(carpeta):
                if viejo.startswith(g + ".") and viejo.endswith(".wav"):
                    os.remove(os.path.join(carpeta, viejo))
            subprocess.run(["fluidsynth", "-ni", "-q", "-F", wav + ".tmp", "-T", "wav", "-O", "float",
                            "-r", str(FS), "-g", "0.5", "-R", "0", "-C", "0",
                            "-o", "synth.polyphony=512", SF2, mid],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            os.replace(wav + ".tmp", wav)
        return lee_wav(wav)

    def termina(self, fin, bucle=None, furia=None, solo_midi=False):
        """fin = último pulso con notas.  Hace todo el camino y escribe sal/<nombre>.ogg y .json."""
        total = int((self.seg(fin) + self.cola) * FS)
        self._guarda_partitura(fin)
        if solo_midi:
            return
        seco = np.zeros((total, 2), np.float32)
        envio = np.zeros((total, 2), np.float32)
        datos = {}
        for g, aj in self.grupos.items():
            x = self._toca_grupo(g, fin + self.cola * self.ppm_en(fin) / 60.0)
            if x is None:
                continue
            x = encaja(x, total)
            x = filtra(x, aj["pa"], aj["pb"], aj["eq"])
            if aj["ancho"] != 1.0:
                m = x.mean(axis=1, keepdims=True)
                x = m + (x - m) * aj["ancho"]
            l = lufs(x)
            x *= 10 ** ((aj["nivel"] - l) / 20.0)
            datos[g] = dict(nivel=aj["nivel"], lufs_sobre_180=round(lufs(filtra(x, 180, None, ())), 1),
                            secciones=self._por_seccion(x, fin))
            seco += x
            envio += x * aj["sala"]
        for (s, onda, nivel, sala) in self.extras:
            a = int(self.seg(s) * FS)
            o = onda[: max(0, total - a)].astype(np.float32)
            clave = id(onda)
            if clave not in self._niveles:
                self._niveles[clave] = max(-70, lufs_corto(onda.astype(np.float32)))
            o = o * 10 ** ((nivel - self._niveles[clave]) / 20.0)
            seco[a:a + len(o)] += o
            envio[a:a + len(o)] += o * sala
        mojado = reverbera(envio, self.sala)
        mezcla = seco + mojado
        datos["_mezcla_sobre_180"] = round(lufs(filtra(mezcla, 180, None, ())), 1)
        datos["_mezcla"] = round(lufs(mezcla), 1)
        datos["_secciones"] = [m[1] for m in sorted(self.marcas)]
        datos["_total"] = self._por_seccion(mezcla, fin)
        fin_s = self.seg(fin) + self.cola
        final = master(mezcla, self.objetivo, aire=self.aire)
        final = final[: int(fin_s * FS)]
        # fundido final corto
        k = int(0.4 * FS)
        final[-k:] *= np.linspace(1, 0, k)[:, None] ** 2
        for b in ([bucle] if bucle else []) + ([furia["bucle"]] if furia else []):
            a, z, k = int(round(b[0] * FS)), int(round(b[1] * FS)), int(0.1 * FS)
            cor = float(np.corrcoef(final[a - k:a, 0], final[z - k:z, 0])[0, 1])
            if cor > 0.9:
                cose(final, b[0], b[1])
            else:
                print("   OJO: los dos lados del bucle no se parecen (%.2f); no se cose" % cor)
        wav = os.path.join(OBRA, self.nombre + ".wav")
        escribe_wav(wav, final)
        ogg = os.path.join(SAL, self.nombre + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5",
                        "-ar", str(FS), "-ac", "2", ogg], check=True)
        j = {"dura": round(len(final) / FS, 3)}
        if bucle:
            j["bucle"] = [round(bucle[0], 4), round(bucle[1], 4)]
        if furia:
            j["furia"] = {"entra": round(furia["entra"], 4),
                          "bucle": [round(furia["bucle"][0], 4), round(furia["bucle"][1], 4)]}
        if bucle or furia:
            j["ppm"] = round(self.tempos[0][1], 2)
            j["tono"] = self.tono
            j["idea"] = self.idea
        j.update(self.meta)
        with open(os.path.join(SAL, self.nombre + ".json"), "w") as f:
            json.dump(j, f, ensure_ascii=False)
        with open(os.path.join(OBRA, self.nombre + ".mezcla.json"), "w") as f:
            json.dump(datos, f, ensure_ascii=False, indent=1)
        print("%s: %.1f s, %.1f LUFS, pico %.1f dB, %d kB" % (
            self.nombre, len(final) / FS, lufs(final), 20 * math.log10(np.abs(final).max() + 1e-9),
            os.path.getsize(ogg) // 1024))

    def _guarda_partitura(self, fin):
        d = {"nombre": self.nombre, "tono": self.tono, "compas": self.compas, "tempos": self.tempos,
             "fin": fin, "melodia": self.melodia.nombre if self.melodia else None,
             "acordes": self.acordes, "pistas": [],
             "cantos": [q.nombre for q in ([self.melodia] if self.melodia else []) + self.cantos]}
        for p in self.pistas:
            if not p.notas:
                continue
            d["pistas"].append({"nombre": p.nombre, "prog": p.prog, "banco": p.banco, "kit": p.kit,
                                "grupo": p.grupo,
                                "notas": [[round(e[0], 4), round(e[1], 4), e[2], e[3]] for e in sorted(p.notas)],
                                "seg": [round(self.seg(e[0]), 3) for e in sorted(p.notas)]})
        with open(os.path.join(OBRA, self.nombre + ".partitura.json"), "w") as f:
            json.dump(d, f)


# ---------------------------------------------------------------- sonido ----
def lee_wav(ruta):
    with open(ruta, "rb") as f:
        b = f.read()
    i = 12
    fmt = None
    while i < len(b) - 8:
        cid = b[i:i + 4]
        tam = struct.unpack("<I", b[i + 4:i + 8])[0]
        if cid == b"fmt ":
            fmt = struct.unpack("<HHIIHH", b[i + 8:i + 24])
        if cid == b"data":
            crudo = b[i + 8:i + 8 + tam] if tam and tam < len(b) else b[i + 8:]
            if fmt[0] == 3:
                x = np.frombuffer(crudo[: len(crudo) // 4 * 4], np.float32)
            elif fmt[5] == 16:
                x = np.frombuffer(crudo[: len(crudo) // 2 * 2], np.int16).astype(np.float32) / 32768.0
            else:
                raise ValueError("formato de wav no esperado")
            return x[: len(x) // fmt[1] * fmt[1]].reshape(-1, fmt[1]).copy()
        i += 8 + tam + (tam & 1)
    raise ValueError("wav sin datos: " + ruta)


def escribe_wav(ruta, x):
    y = np.clip(x, -1, 1)
    ruido = (np.random.RandomState(1).rand(*y.shape) - np.random.RandomState(2).rand(*y.shape)) / 32768.0
    d = np.round((y + ruido) * 32767).clip(-32768, 32767).astype("<i2")
    with open(ruta, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + d.nbytes) + b"WAVEfmt " +
                struct.pack("<IHHIIHH", 16, 1, x.shape[1], FS, FS * 2 * x.shape[1], 2 * x.shape[1], 16) +
                b"data" + struct.pack("<I", d.nbytes))
        f.write(d.tobytes())


def encaja(x, total):
    if len(x) >= total:
        return x[:total].copy()
    return np.vstack([x, np.zeros((total - len(x), x.shape[1]), np.float32)])


def _rapido(nn):
    """Siguiente tamaño cómodo para la transformada (potencias de 2, 3 y 5)."""
    mejor = 1 << (nn - 1).bit_length()
    for a in (1, 3, 5, 9, 15, 25, 27, 45, 75):
        k = a
        while k < nn:
            k *= 2
        mejor = min(mejor, k)
    return mejor


def filtra(x, pa=None, pb=None, eq=()):
    """Ecualiza en el dominio de la frecuencia (pasa-altas y pasa-bajas suaves + campanas)."""
    if not pa and not pb and not eq:
        return x
    nn = _rapido(len(x) + 2048)
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    g = np.ones(len(f))
    if pa:
        g *= 1.0 / np.sqrt(1.0 + (pa / np.maximum(f, 1e-3)) ** 4)
    if pb:
        g *= 1.0 / np.sqrt(1.0 + (f / pb) ** 4)
    for (f0, db, oct_) in eq:
        g *= 10 ** (db / 20.0 * np.exp(-0.5 * (np.log2(np.maximum(f, 1e-3) / f0) / (oct_ / 2.0)) ** 2))
    y = np.empty_like(x)
    for c in range(x.shape[1]):
        y[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], nn) * g, nn)[: len(x)]
    return y


_RI = {}


def respuesta_sala(seg=2.6, semilla=11):
    """Respuesta de una sala grande de piedra: primeros rebotes + cola de ruido que se apaga
    (los agudos se apagan antes que los graves)."""
    if (seg, semilla) in _RI:
        return _RI[(seg, semilla)]
    az = np.random.RandomState(semilla)
    nn = int((seg * 1.25 + 0.1) * FS)
    t = np.arange(nn) / FS
    ri = np.zeros((nn, 2))
    for c in range(2):
        ruido = az.randn(nn)
        F = np.fft.rfft(ruido)
        f = np.fft.rfftfreq(nn, 1.0 / FS)
        capas = [(0, 500, 1.15), (500, 2000, 1.0), (2000, 5000, 0.62), (5000, 12000, 0.33)]
        cola = np.zeros(nn)
        for (a, b, k) in capas:
            m = ((f >= a) & (f < b)).astype(float)
            banda = np.fft.irfft(F * m, nn)
            cola += banda * np.exp(-6.9 * t / (seg * k))
        entrada = np.minimum(1.0, t / 0.06) ** 1.5      # la cola tarda en formarse
        cola *= entrada
        cola /= np.sqrt((cola ** 2).sum())
        ri[:, c] = cola
        # primeros rebotes
        for k in range(9):
            tt = 0.011 + az.rand() * 0.075
            ri[int(tt * FS), c] += (0.16 if k < 4 else 0.1) * (1 if az.rand() > 0.4 else -1) * (1 - tt * 5)
    # se ajusta para que un sonido de registro medio salga con su mismo volumen
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    zona = (f > 300) & (f < 3000)
    pot = np.mean([np.mean(np.abs(np.fft.rfft(ri[:, c])[zona]) ** 2) for c in range(2)])
    ri /= math.sqrt(pot)
    pre = int(0.022 * FS)
    ri = np.vstack([np.zeros((pre, 2)), ri])
    _RI[(seg, semilla)] = ri
    return ri


def reverbera(x, seg=2.6):
    ri = respuesta_sala(seg)
    nn = _rapido(len(x) + len(ri))
    y = np.empty_like(x)
    for c in range(2):
        y[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], nn) * np.fft.rfft(ri[:, c], nn), nn)[: len(x)]
    return filtra(y, 220, 9000, ())


# --- volumen percibido (norma BS.1770)
def _curva_k(nn):
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    z = np.exp(-2j * np.pi * f / FS)

    def bicuad(b, a):
        return (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)

    G, Q, fc = 3.99984385397, 0.7071752369554193, 1681.9744509555319
    A = 10 ** (G / 40.0)
    w0 = 2 * np.pi * fc / FS
    al = np.sin(w0) / (2 * Q)
    b = [A * ((A + 1) + (A - 1) * np.cos(w0) + 2 * np.sqrt(A) * al), -2 * A * ((A - 1) + (A + 1) * np.cos(w0)),
         A * ((A + 1) + (A - 1) * np.cos(w0) - 2 * np.sqrt(A) * al)]
    a = [(A + 1) - (A - 1) * np.cos(w0) + 2 * np.sqrt(A) * al, 2 * ((A - 1) - (A + 1) * np.cos(w0)),
         (A + 1) - (A - 1) * np.cos(w0) - 2 * np.sqrt(A) * al]
    h1 = bicuad(b, a)
    Q, fc = 0.5003270373253953, 38.13547087613982
    w0 = 2 * np.pi * fc / FS
    al = np.sin(w0) / (2 * Q)
    b = [(1 + np.cos(w0)) / 2, -(1 + np.cos(w0)), (1 + np.cos(w0)) / 2]
    a = [1 + al, -2 * np.cos(w0), 1 - al]
    return np.abs(h1 * bicuad(b, a))


def _bloques_k(x):
    nn = _rapido(len(x))
    k = _curva_k(nn)
    e = np.zeros(len(x))
    for c in range(x.shape[1]):
        y = np.fft.irfft(np.fft.rfft(x[:, c], nn) * k, nn)[: len(x)]
        e += y * y
    ac = np.concatenate([[0.0], np.cumsum(e)])
    b = int(0.4 * FS)
    paso = int(0.1 * FS)
    if len(x) <= b:
        return np.array([ac[-1] / max(1, len(x))])
    idx = np.arange(0, len(x) - b, paso)
    return (ac[idx + b] - ac[idx]) / b


def lufs(x):
    """Volumen integrado con puertas (-70 absoluta y -10 relativa)."""
    z = _bloques_k(x)
    l = -0.691 + 10 * np.log10(np.maximum(z, 1e-12))
    z1 = z[l > -70]
    if len(z1) == 0:
        return -70.0
    rel = -0.691 + 10 * np.log10(z1.mean()) - 10
    z2 = z1[(-0.691 + 10 * np.log10(z1)) > rel]
    if len(z2) == 0:
        return -70.0
    return float(-0.691 + 10 * np.log10(z2.mean()))


def lufs_corto(x):
    """Para sonidos cortos: el tramo de 0.4 s más fuerte."""
    z = _bloques_k(x)
    return float(-0.691 + 10 * np.log10(max(z.max(), 1e-12)))


def comprime(x, umbral_db=-9.0, razon=2.0, ataque=0.03, suelta=0.35):
    """Compresor suave sobre toda la mezcla: une los grupos sin aplastar."""
    b = 256
    k = len(x) // b
    p = (x[: k * b] ** 2).sum(axis=1).reshape(k, b).mean(axis=1)
    niv = 10 * np.log10(np.maximum(p, 1e-10))
    ref = 10 * np.log10(np.maximum(np.percentile(p, 95), 1e-10))   # se ajusta al tema
    exceso = np.maximum(0.0, niv - (ref + umbral_db))
    red = exceso * (1 - 1 / razon)
    ca = math.exp(-b / FS / ataque)
    cs = math.exp(-b / FS / suelta)
    g = np.zeros(k)
    e = 0.0
    for i in range(k):
        c = ca if red[i] > e else cs
        e = c * e + (1 - c) * red[i]
        g[i] = e
    gs = np.interp(np.arange(len(x)), np.arange(k) * b + b / 2, g)
    return x * (10 ** (-gs / 20.0))[:, None].astype(np.float32)


def limita(x, techo_db=-2.0):
    """Limitador con vista adelantada: baja el volumen justo antes de cada pico."""
    techo = 10 ** (techo_db / 20.0)
    b = 16
    k = len(x) // b + 1
    pico = np.abs(encaja(x, k * b)).max(axis=1).reshape(k, b).max(axis=1)
    g = np.minimum(1.0, techo / np.maximum(pico, 1e-9))
    w = int(0.006 * FS / b)                       # 6 ms de vista adelantada
    gm = g.copy()
    for d in range(1, w + 1):
        gm[:-d] = np.minimum(gm[:-d], g[d:])
        gm[d:] = np.minimum(gm[d:], g[:-d])
    cs = math.exp(-b / FS / 0.09)
    s = np.empty(k)
    e = 1.0
    for i in range(k):
        e = gm[i] if gm[i] < e else cs * e + (1 - cs) * gm[i]
        s[i] = e
    nucleo = np.hanning(2 * w + 1)
    nucleo /= nucleo.sum()
    relleno = np.concatenate([np.full(w, s[0]), s, np.full(w, s[-1])])
    s2 = np.minimum(np.convolve(relleno, nucleo, "valid"), gm)
    gs = np.interp(np.arange(len(x)), np.arange(k) * b + b / 2, s2)
    y = x * gs[:, None].astype(np.float32)
    return np.clip(y, -techo, techo)


def master(x, objetivo, techo_db=-2.5, aire=3.0):
    x = filtra(x, 32, 17000, [(9000, aire, 3.4)] if aire else ())
    x = comprime(x)
    g = 10 ** ((objetivo - lufs(x)) / 20.0)
    y = x
    for _ in range(4):
        y = limita(x * g, techo_db)
        dif = objetivo - lufs(y)
        if abs(dif) < 0.08:
            break
        g *= 10 ** (dif / 20.0)
    return y.astype(np.float32)


def cose(x, desde, hasta, ms=40):
    """Hace que el salto hasta -> desde sea continuo: los últimos ms antes de 'hasta'
    se funden con lo que suena antes de 'desde' (que es la misma música)."""
    a = int(round(desde * FS))
    z = int(round(hasta * FS))
    k = int(ms / 1000.0 * FS)
    if a - k < 0 or z > len(x):
        return
    u = (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    x[z - k:z] = x[z - k:z] * (1 - u) + x[a - k:a] * u


# ----------------------------------------------------- sonidos hechos a mano ----
def _env(nn, ataque, caida):
    t = np.arange(nn) / FS
    return np.minimum(1.0, t / max(ataque, 1e-4)) * np.exp(-t / caida)


def remolino(dur, f0=200.0, f1=6000.0, semilla=3, sube=True):
    """Ruido que sube de grave a agudo y crece: la cortina de aura que se cierra."""
    az = np.random.RandomState(semilla)
    nn = int(dur * FS)
    sal = np.zeros((nn, 2))
    t = np.arange(nn) / nn
    bandas = 14
    f = np.fft.rfftfreq(nn, 1.0 / FS)
    for c in range(2):
        F = np.fft.rfft(az.randn(nn))
        for b in range(bandas):
            fc = f0 * (f1 / f0) ** (b / (bandas - 1.0))
            m = np.exp(-0.5 * (np.log2(np.maximum(f, 1) / fc) / 0.16) ** 2)
            banda = np.fft.irfft(F * m, nn)
            centro = b / (bandas - 1.0)
            if not sube:
                centro = 1 - centro
            env = np.exp(-0.5 * ((t - (0.12 + 0.82 * centro)) / 0.17) ** 2)
            sal[:, c] += banda * env * (0.5 + 0.5 * math.sin(2 * math.pi * (3.1 * t[0] + b * 0.37 + c * 0.25)))
    sal *= (t ** 1.6)[:, None] if sube else ((1 - t) ** 1.2)[:, None]
    k = int(0.03 * FS)
    sal[-k:] *= np.linspace(1, 0, k)[:, None]
    return sal / np.abs(sal).max()


def bombazo(dur=2.2, f0=110.0, f1=42.0, semilla=5):
    """Golpe enorme y grave con cuerpo en los medios (para que se oiga en bocinas chicas)."""
    az = np.random.RandomState(semilla)
    nn = int(dur * FS)
    t = np.arange(nn) / FS
    fr = f1 + (f0 - f1) * np.exp(-t / 0.07)
    fase = 2 * np.pi * np.cumsum(fr) / FS
    cuerpo = np.sin(fase) * np.exp(-t / 0.5) + 0.5 * np.sin(2 * fase) * np.exp(-t / 0.3) \
        + 0.35 * np.sin(3 * fase + 0.3) * np.exp(-t / 0.2) + 0.2 * np.sin(5 * fase) * np.exp(-t / 0.12)
    ruido = az.randn(nn, 2)
    ruido = filtra(ruido.astype(np.float32), 150, 3500, ()) * (np.exp(-t / 0.11))[:, None]
    sal = cuerpo[:, None] * 0.9 + ruido * 0.5
    return sal / np.abs(sal).max()


def metal(dur=1.2, base=520.0, semilla=9, brillo=1.0, caida=0.35):
    """Golpe de metal (yunque, placa, gong chico): parciales que no son armónicos."""
    az = np.random.RandomState(semilla)
    nn = int(dur * FS)
    t = np.arange(nn) / FS
    sal = np.zeros((nn, 2))
    razones = [1.0, 1.48, 2.09, 2.76, 3.41, 4.33, 5.07, 6.2, 7.9, 9.6]
    for i, r in enumerate(razones):
        f = base * r * (1 + az.uniform(-0.01, 0.01))
        if f > 15000:
            continue
        a = brillo ** i / (1 + i * 0.5)
        d = caida / (1 + i * 0.35)
        o = a * np.sin(2 * np.pi * f * t + az.uniform(0, 6.28)) * np.exp(-t / d)
        pan = az.uniform(0.3, 0.7)
        sal[:, 0] += o * (1 - pan)
        sal[:, 1] += o * pan
    clic = az.randn(nn, 2) * np.exp(-t / 0.004)[:, None] * 0.6
    sal += filtra(clic.astype(np.float32), 1500, None, ())
    return sal / np.abs(sal).max()


def gong(dur=6.0, base=82.0, semilla=4):
    """Gong grande: muchos parciales que florecen después del golpe."""
    az = np.random.RandomState(semilla)
    nn = int(dur * FS)
    t = np.arange(nn) / FS
    sal = np.zeros((nn, 2))
    for i in range(40):
        f = base * (1 + i * 0.83 + az.uniform(-0.2, 0.2)) * (1.0 if i else 1.0)
        a = 1.0 / (1 + i * 0.22)
        flor = np.minimum(1.0, t / (0.02 + 0.012 * i))        # los agudos tardan en abrir
        d = dur * 0.34 / (1 + i * 0.09)
        o = a * np.sin(2 * np.pi * f * t * (1 + 0.004 * np.exp(-t / 0.3)) + az.uniform(0, 6.28)) * flor * np.exp(-t / d)
        pan = az.uniform(0.25, 0.75)
        sal[:, 0] += o * (1 - pan)
        sal[:, 1] += o * pan
    return sal / np.abs(sal).max()


def a_db(x):
    return 20 * math.log10(max(x, 1e-9))
