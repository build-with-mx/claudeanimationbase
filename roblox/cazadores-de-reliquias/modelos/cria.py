"""CRIA: base de las mascotas (la cría de cada jefe) en pixel art. Un cuerpo de pocas piezas que ya saben mover las animaciones del juego (client/Crias.luau).

    from cria import *
    C = Cria("CriaPiedra")                              # modo, alto y golpe salen de CRIAS
    C.cuerpo((0, 14, 0), L)                             # el cuerpo; el punto es donde se ladea (abajo del cuerpo)
    C.cabeza((0, 26, 0), L)                             # si va aparte del cuerpo; el punto es el cuello
    C.ojos((0, 30, -9), L)                              # una placa delgada que sobresale 1 cubito de la cara. Al parpadear y al dormir se mete 2.4 cubitos en
                                                        # la cabeza y deja ver lo que haya PINTADO en la cara debajo: el ojo cerrado (una raya o un arquito)
    C.brazos((11, 24, 0), L)                            # el DERECHO (+X), colgando recto; el izquierdo sale volteado. C.brazo("I", …) para uno distinto
    C.pies((6, 4, 0), L)                                # el DERECHO; el punto es el tobillo. En las que caminan, la suela en y = 0
    C.alas((9, 24, 4), L)                               # la DERECHA, abierta de lado hacia +X; el punto es donde nace
    C.quijada((0, 26, -8), L)                           # se abre hacia abajo
    C.cola(1, (0, 14, 9), L); C.cola(2, (0, 14, 17), L) # tramos de adelante hacia atrás (+Z), hasta 4: cada uno cuelga del anterior
    C.extra("Copete", "Head", (0, 40, 0), L, cuelga=dict(punta=(0, 8, 4), tope=30, dura=80))   # lo que cuelga o flota (como en chico.py)
    C.exportar("sal")                                   # escribe el modelo y REVISA que sirva para el juego

`brazos`, `alas` y `ojos` van en el cuerpo o la cabeza; con de="Head" (o el nombre de otra pieza) dices en cuál.
Todo en cubitos, con el frente hacia −Z y +X a SU derecha. Mide de 24 a 34 cubitos de alto: en el celular cada cubito se ve de 2 pixeles, así que son pocos y
grandes (la cara es un icono de 16×16). El juego la encoge a lo que diga CRIAS.
"""
from chico import *

# tipo: (cómo anda, cómo pega, alto en el juego en studs, cuánto se levanta del piso)
CRIAS = {
    "CriaPiedra": ("camina", "pisa", 2.6, 0), "CriaAlba": ("flota", "estocada", 3.1, .7), "CriaFaraon": ("flota", "hechiza", 2.7, .5),
    "CriaAutomata": ("camina", "embiste", 2.7, 0), "CriaGuerra": ("camina", "embiste", 2.7, 0), "CriaFenix": ("camina", "sopla", 2.4, 0),
    "CriaLeviatan": ("nada", "sopla", 2.2, 1.1), "CriaDragon": ("vuela", "sopla", 2.6, 1.0), "CriaDios": ("flota", "hechiza", 2.9, .5),
}


class Cria(Modelo):
    def __init__(self, tipo):
        super().__init__(tipo)
        self.modo, self.golpe, self.mide, self.sube = CRIAS[tipo]
        self.con_cabeza = False

    def cuerpo(self, punto, L, num=1): self.pieza("UpperTorso", "", punto, L, num)
    def cabeza(self, punto, L, num=1): self.con_cabeza = True; self.pieza("Head", "UpperTorso", punto, L, num)
    def _donde(self): return "Head" if self.con_cabeza else "UpperTorso"
    def quijada(self, punto, L, num=1): self.pieza("Quijada", self._donde(), punto, L, num)
    def cola(self, n, punto, L, num=1): self.pieza(f"Cola{n}", "UpperTorso" if n == 1 else f"Cola{n - 1}", punto, L, num)

    def ojos(self, punto, L, num=1, de=None): self.pieza("Ojos", de or self._donde(), punto, L, num)

    def brazo(self, lado, punto, L, num=1, espejo=False, de="UpperTorso"):
        self.pieza(("Right" if lado == "D" else "Left") + "UpperArm", de, punto, L, num, espejo)

    def brazos(self, punto, L, num=1, de="UpperTorso"):
        x, y, z = punto; self.brazo("D", punto, L, num, de=de); self.brazo("I", (-x, y, z), L, num, True, de)

    def pies(self, punto, L, num=1):
        x, y, z = punto; de = "" if self.modo == "camina" else "UpperTorso"  # al caminar, los pies no rebotan con el cuerpo
        self.pieza("RightFoot", de, punto, L, num); self.pieza("LeftFoot", de, (-x, y, z), L, num, True)

    def alas(self, punto, L, num=1, de="UpperTorso"):
        x, y, z = punto; self.pieza("AlaD", de, punto, L, num); self.pieza("AlaI", de, (-x, y, z), L, num, True)

    extra = Cuerpo.extra

    def exportar(self, carpeta="sal"):
        f = super().exportar(carpeta)
        cor = max(p["centro"][1] + p["tam"][1] / 2 for p in f["piezas"])
        f["alto"] = round(cor, 4)
        (Path(carpeta) / f"{self.nombre}.json").write_text(json.dumps(f, ensure_ascii=False, indent=1))
        revisar_cria(f, self.W, self.modo, self.mide)
        return f


def revisar_cria(f, textura, modo, mide):
    ps = {p["nombre"]: p for p in f["piezas"]}; juntas = {n: p for n, p in ps.items() if p["junta"]}; mal, ojo = [], []
    if "UpperTorso" not in juntas: mal.append("falta el cuerpo (C.cuerpo)")
    for n, p in juntas.items():
        if p["padre"] and p["padre"] not in juntas: mal.append(f"{n} cuelga de {p['padre']}, que no existe")
    piso = min(p["centro"][1] - p["tam"][1] / 2 for p in f["piezas"])
    if modo == "camina":
        if "RightFoot" not in ps: mal.append("camina y no tiene pies (C.pies)")
        elif abs(ps["RightFoot"]["centro"][1] - ps["RightFoot"]["tam"][1] / 2) > .07: mal.append("las suelas no están en y = 0")
    if modo == "vuela" and "AlaD" not in ps: mal.append("vuela y no tiene alas (C.alas)")
    if modo == "nada" and "Cola2" not in ps: mal.append("nada y le faltan tramos de cola (C.cola)")
    if piso < -.07: mal.append(f"algo queda {-piso * 8:.0f} cubitos bajo el piso")
    alto = f["alto"] * 8
    if "Ojos" not in ps and "Ojos_luz" not in ps: ojo.append("no parpadea ni cierra los ojos al dormir (C.ojos)")
    if not (18 if modo == "nada" else 23) <= alto <= 35: ojo.append(f"mide {alto:.0f} cubitos de alto: entre 24 y 34 el cuadrito queda del tamaño de los demás")
    ancho = max(p["centro"][0] + p["tam"][0] / 2 for p in f["piezas"]) - min(p["centro"][0] - p["tam"][0] / 2 for p in f["piezas"])
    if ancho * mide / f["alto"] > 4.2: ojo.append(f"en el juego medirá {ancho * mide / f['alto']:.1f} studs de ancho: junto al jugador estorba (máximo 4)")
    if len(f["piezas"]) > 16: mal.append(f"{len(f['piezas'])} mallas (máximo 16 contando las _luz)")
    if f["triangulos"] > 3000: mal.append(f"{f['triangulos']} triángulos (máximo 3,000; meta 1,000 a 2,400)")
    if textura > 256: mal.append(f"textura de {textura} (máximo 256: usa espejo, repite lienzos o quita ruido)")
    colores = {p["color"] for p in f["piezas"] if p["luz"]}
    if len(colores) > 2: ojo.append(f"{len(colores)} colores de luz: con 1 o 2 se lee mejor")
    print(f"  {alto:.0f} cubitos de alto, {len(f['piezas'])} mallas, {f['triangulos']} triángulos, textura de {textura}")
    print("\n".join(["  MAL  " + m for m in mal] + ["  ojo  " + m for m in ojo]) or "  sirve para el juego")
    return not mal
