"""FIERA: base de los enemigos de cuatro patas en pixel art, con el esqueleto que ya saben mover las animaciones del juego (client/Fieras.luau).

    from fiera import *
    F = Fiera("LoboCristal", alto=5.6, raiz=…, cintura=…, nuca=…, cabeza=…, hombro=…, codo=…, muneca=…, cadera=…, rodilla=…, corvejon=…,
              quijada=…, orejas=…, cola=…, cola2=…)          # puntos donde gira cada parte, en cubitos (8 = 1 stud), lado DERECHO (+X). Ver LOBO.
    F.parte("Head", L); F.par("UpperArm", L)                  # par = derecha y, volteada, izquierda
    F.exportar("sal")                                         # escribe el modelo y REVISA que sirva para el juego

Partes (con el nombre que usa el juego → qué es en el animal):
    LowerTorso = grupa · UpperTorso = pecho y cruz (lleva las patas de adelante) · Cuello · Head = cabeza con el hocico de arriba · Quijada · Orejas (las dos en una pieza)
    Right/Left + UpperArm = brazo (del hombro al codo) · LowerArm = antebrazo (del codo a la muñeca) · Hand = mano con sus dedos
    Right/Left + UpperLeg = muslo (de la cadera a la rodilla) · LowerLeg = pierna (de la rodilla al corvejón) · Foot = del corvejón al piso, con los dedos
    Cola = primer tramo de la cola · Cola2 = la punta
"""
from chico import *

DE = {"LowerTorso": ("", "raiz"), "UpperTorso": ("LowerTorso", "cintura"), "Cuello": ("UpperTorso", "nuca"), "Head": ("Cuello", "cabeza"),
      "Quijada": ("Head", "quijada"), "Orejas": ("Head", "orejas"), "Cola": ("LowerTorso", "cola"), "Cola2": ("Cola", "cola2")}
PATA = {"UpperArm": ("UpperTorso", "hombro"), "LowerArm": ("UpperArm", "codo"), "Hand": ("LowerArm", "muneca"),
        "UpperLeg": ("LowerTorso", "cadera"), "LowerLeg": ("UpperLeg", "rodilla"), "Foot": ("LowerLeg", "corvejon")}
# Dónde gira cada parte en un lobo parado (cubitos). Muévelos hasta un 12 % si el diseño lo pide.
LOBO = dict(raiz=(0, 28, 13), cintura=(0, 29, 2), nuca=(0, 31, -13), cabeza=(0, 38, -20), quijada=(0, 34, -23), orejas=(0, 42, -21), cola=(0, 30, 20), cola2=(0, 24, 29),
            hombro=(5, 26, -12), codo=(6, 17, -5.5), muneca=(6, 5, -9), cadera=(5, 26, 14), rodilla=(6, 16, 10), corvejon=(6, 9, 18))


class Fiera(Modelo):
    def __init__(self, tipo, alto=5.6, **puntos):
        super().__init__(tipo)
        falta = [p for p in LOBO if p not in puntos]
        assert not falta, f"faltan los puntos {falta}"
        self.puntos = {k: tuple(float(x) for x in v) for k, v in puntos.items()}
        self.alto = alto

    def parte(self, nombre, lienzo, num=1, espejo=False, **mas):
        if nombre in DE:
            padre, punto = DE[nombre]
            self.pieza(nombre, padre, self.puntos[punto], lienzo, num, espejo, **mas)
            return
        lado = "Right" if nombre.startswith("Right") else "Left"
        padre, punto = PATA[nombre[len(lado):]]
        x, y, z = self.puntos[punto]
        self.pieza(nombre, padre if padre in DE else lado + padre, (x if lado == "Right" else -x, y, z), lienzo, num, espejo, **mas)

    def par(self, x, lienzo, num=1):
        """La derecha y, con el mismo lienzo volteado, la izquierda. El lienzo se hace para la derecha (+X)."""
        self.parte("Right" + x, lienzo, num)
        self.parte("Left" + x, lienzo, num, espejo=True)

    extra = Cuerpo.extra

    def exportar(self, carpeta="sal"):
        f = super().exportar(carpeta)
        f["alto"] = self.alto
        (Path(carpeta) / f"{self.nombre}.json").write_text(json.dumps(f, ensure_ascii=False, indent=1))
        revisar_fiera(f, self.W)
        return f


def revisar_fiera(f, textura=0):
    ps = {p["nombre"]: p for p in f["piezas"]}
    juntas = {n: p for n, p in ps.items() if p["junta"]}
    mal, ojo = [], []
    for n in list(DE) + [l + x for l in ("Right", "Left") for x in PATA]:
        if n not in juntas:
            mal.append(f"falta la parte {n}")
    for n, p in juntas.items():
        if p["padre"] and p["padre"] not in juntas:
            mal.append(f"{n} cuelga de {p['padre']}, que no existe")
    if not mal:
        for n in ("RightFoot", "LeftFoot", "RightHand", "LeftHand"):
            piso = ps[n]["centro"][1] - ps[n]["tam"][1] / 2
            if abs(piso) > .13:
                mal.append(f"{n} queda a {piso * 8:.1f} cubitos del piso (debe estar en 0)")
        a = lambda n: np.array(ps[n]["articulacion"])
        for que, h, k, t in (("la pata de adelante", "RightUpperArm", "RightLowerArm", "RightHand"), ("la pata de atrás", "RightUpperLeg", "RightLowerLeg", "RightFoot")):
            e, w, d = np.linalg.norm(a(h) - a(k)), np.linalg.norm(a(k) - a(t)), np.linalg.norm(a(h) - a(t))
            if d / (e + w) > .93:
                ojo.append(f"{que} está casi estirada ({d / (e + w):.0%}): parada debe quedar un poco doblada (menos de 93 %) para que alcance al correr")
        cor = max(p["centro"][1] + p["tam"][1] / 2 for p in f["piezas"])
        if not f["alto"] - .5 <= cor <= f["alto"] + 1.5:
            ojo.append(f"lo más alto llega a {cor:.2f} studs y dijiste {f['alto']}")
    colores = {p["color"] for p in f["piezas"] if p["luz"]}
    if len(f["piezas"]) > 28:
        mal.append(f"{len(f['piezas'])} mallas (máximo 28 contando las _luz)")
    if f["triangulos"] > 9000:
        mal.append(f"{f['triangulos']} triángulos (máximo 9,000; meta 4,000 a 7,000)")
    if textura > 512:
        mal.append(f"textura de {textura} (máximo 512: usa espejo, repite lienzos o quita ruido)")
    if len(colores) > 3:
        ojo.append(f"{len(colores)} colores de luz: con 1 o 2 se lee mejor")
    print("\n".join(["  MAL  " + m for m in mal] + ["  ojo  " + m for m in ojo]) or "  sirve para el juego")
    return not mal
