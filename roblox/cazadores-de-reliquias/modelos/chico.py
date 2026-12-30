"""CHICO: base común de los enemigos chicos de pixel art: el esqueleto de persona (15 partes) que ya saben mover las animaciones del juego.

    from chico import *
    C = Cuerpo("Saqueador", raiz=(0, 18, 0), cintura=(0, 21, 0), cuello=(0, 34, 0), hombro=(9, 31, 0), codo=(13, 24, 0), muneca=(13, 17, 0),
               cadera=(5, 18, 0), rodilla=(5, 10, 0), tobillo=(5, 3, 0))      # puntos donde gira cada parte, en cubitos, lado DERECHO (+X)
    C.parte("Head", L); C.par("UpperArm", L)                                  # par = derecha y, volteada, izquierda
    C.arma(L); C.extra("Capa", "UpperTorso", (0, 32, 5), L, cuelga=dict(punta=(0, -18, 2), tope=55, dura=60, atras=True))
    C.exportar("sal")                                                         # escribe el modelo y REVISA que sirva para el juego
"""
import json
from pathlib import Path
from taller import *

ALTO = dict(Saqueador=6, Centinela=6.8, Espiritu=6.4, Momia=6.6, Chacal=7, Esqueleto=7, Brujo=7, Escarchado=7.4)  # studs, del piso a la coronilla (cuernos, orejas y penachos pueden pasarse)
CENTRO = {"LowerTorso": ("", "raiz"), "UpperTorso": ("LowerTorso", "cintura"), "Head": ("UpperTorso", "cuello")}
LADO = {"UpperArm": ("UpperTorso", "hombro"), "LowerArm": ("UpperArm", "codo"), "Hand": ("LowerArm", "muneca"),
        "UpperLeg": ("LowerTorso", "cadera"), "LowerLeg": ("UpperLeg", "rodilla"), "Foot": ("LowerLeg", "tobillo")}
PUNTOS = ("raiz", "cintura", "cuello", "hombro", "codo", "muneca", "cadera", "rodilla", "tobillo")


# Lo que se ve entre dos piezas de un mismo lienzo: aquí es sombra, no roca al rojo como en los jefes (cámbialo por lienzo con L.dentro = NUM["…"]).
_nuevo = Lienzo.__init__
def _con_sombra(self, *a, **k):
    _nuevo(self, *a, **k)
    self.dentro = NUM["piedraOscura"]
Lienzo.__init__ = _con_sombra


class Cuerpo(Modelo):
    def __init__(self, tipo, **puntos):
        super().__init__(tipo)
        falta = [p for p in PUNTOS if p not in puntos]
        assert not falta, f"faltan los puntos {falta}"
        self.puntos = {k: tuple(float(x) for x in v) for k, v in puntos.items()}
        self.alto = ALTO.get(tipo, 6)

    def parte(self, nombre, lienzo, num=1, espejo=False, **mas):
        """Una de las 15: LowerTorso, UpperTorso, Head, o RightX / LeftX (X = UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot)."""
        if nombre in CENTRO:
            padre, punto = CENTRO[nombre]
            self.pieza(nombre, padre, self.puntos[punto], lienzo, num, espejo, **mas)
            return
        lado = "Right" if nombre.startswith("Right") else "Left"
        padre, punto = LADO[nombre[len(lado):]]
        x, y, z = self.puntos[punto]
        self.pieza(nombre, padre if padre in CENTRO else lado + padre, (x if lado == "Right" else -x, y, z), lienzo, num, espejo, **mas)

    def par(self, x, lienzo, num=1):
        """La derecha y, con el mismo lienzo volteado, la izquierda. x = UpperArm, LowerArm, Hand, UpperLeg, LowerLeg o Foot. El lienzo se hace para la derecha (+X)."""
        self.parte("Right" + x, lienzo, num)
        self.parte("Left" + x, lienzo, num, espejo=True)

    def arma(self, lienzo, num=1, agarre=None):
        """El arma en la mano derecha. `agarre`: el punto del mango que queda dentro del puño (en cubitos). La hoja apunta a −Z, el filo mira hacia −Y y el arma es DELGADA en X."""
        x, y, z = self.puntos["muneca"]
        self.pieza("Arma", "RightHand", agarre or (x, y - .15 * self.puntos["cadera"][1], z), lienzo, num)

    def extra(self, nombre, padre, punto, lienzo, num=1, espejo=False, en=(0, 0, 0), giro=(0, 0, 0), cuelga=None, flota=None):
        """Algo que se mueve aparte. `punto`: de dónde cuelga o alrededor de qué gira (cubitos).
        cuelga = dict(punta=(dx, dy, dz) desde `punto` hasta su orilla libre, tope=grados que se puede abrir, dura=rigidez 30 suave … 120 tiesa, atras=True si no debe meterse al cuerpo)
        flota  = dict(eje=(0, 1, 0), gira=vueltas en radianes por segundo, sube=cubitos que sube y baja, fase=0)   # si `punto` está lejos de la pieza, orbita"""
        e = {}
        if cuelga:
            p = [round(v / self.escala, 4) for v in cuelga["punta"]]
            e["cuelga"] = dict(punta=p, tope=cuelga.get("tope", 55), dura=cuelga.get("dura", 60), atras=bool(cuelga.get("atras", False)))
        if flota:
            e["flota"] = dict(eje=list(flota.get("eje", (0, 1, 0))), gira=flota.get("gira", 1), sube=round(flota.get("sube", 1) / self.escala, 4), fase=flota.get("fase", 0))
        self.pieza(nombre, padre, punto, lienzo, num, espejo, en, giro, **e)

    def exportar(self, carpeta="sal"):
        f = super().exportar(carpeta)
        f["alto"] = self.alto
        (Path(carpeta) / f"{self.nombre}.json").write_text(json.dumps(f, ensure_ascii=False, indent=1))
        revisar(f, self.W)
        return f


def revisar(f, textura=0):
    """Dice qué no serviría en el juego. MAL = hay que arreglarlo; ojo = piénsalo."""
    ps = {p["nombre"]: p for p in f["piezas"]}
    juntas = {n: p for n, p in ps.items() if p["junta"]}
    mal, ojo = [], []
    todas = list(CENTRO) + [l + x for l in ("Right", "Left") for x in LADO]
    for n in todas:
        if n not in juntas:
            mal.append(f"falta la parte {n}")
    for n, p in juntas.items():
        if p["padre"] and p["padre"] not in juntas:
            mal.append(f"{n} cuelga de {p['padre']}, que no existe")
    if not mal:
        piso = min(ps[n]["centro"][1] - ps[n]["tam"][1] / 2 for n in ("RightFoot", "LeftFoot"))
        if abs(piso) > .13:
            mal.append(f"las suelas están a {piso * 8:.1f} cubitos del piso (deben estar en 0)")
        c = ps["Head"]
        cor = c["centro"][1] + c["tam"][1] / 2
        if cor < f["alto"] - .35:
            ojo.append(f"la cabeza llega a {cor:.2f} studs y el enemigo debe medir {f['alto']}")
        if cor > f["alto"] + 1.6:
            ojo.append(f"la cabeza (con lo que lleva pegado) llega a {cor:.2f} studs: se pasa mucho de {f['alto']}")
        a = lambda n: np.array(ps[n]["articulacion"])
        s = a("LeftHip" if "LeftHip" in ps else "LeftUpperLeg")[1] / 2
        brazo = np.linalg.norm(a("RightUpperArm") - a("RightLowerArm")) + np.linalg.norm(a("RightLowerArm") - a("RightHand"))
        for que, v, lo, hi in (("los hombros", a("RightUpperArm")[1] / s, 3.1, 4.1), ("el largo del brazo", brazo / s, 1.2, 1.85), ("el cuello", a("Head")[1] / s, 3.3, 4.3), ("la rodilla", a("RightLowerLeg")[1] / s, .85, 1.35)):
            if not lo <= v <= hi:
                ojo.append(f"{que}: {v:.2f} veces media pierna; lo que mejor se mueve va de {lo} a {hi}")
        if "Arma" in ps:
            w = ps["Arma"]
            t, z = w["tam"], w["centro"][2]
            if not (t[2] == max(t)):
                mal.append("el lado más largo del arma debe ir en Z (la hoja apunta al frente, −Z)")
            if z > ps["RightHand"]["centro"][2]:
                mal.append("la hoja debe salir hacia el frente (−Z) desde la mano")
            if t[0] != min(t):
                mal.append("el arma debe ser delgada en X (el filo mira hacia −Y)")
            g = np.array(w["articulacion"])
            if any(abs(g[i] - ps["RightHand"]["centro"][i]) > ps["RightHand"]["tam"][i] / 2 for i in range(3)):
                mal.append("el agarre del arma no queda dentro de la mano derecha")
            eje = np.array(w["centro"])
            if abs(eje[1] - g[1]) > .45:
                ojo.append(f"el centro del arma está {abs(eje[1] - g[1]) * 8:.1f} cubitos arriba o abajo del mango: procura que la hoja quede centrada en él")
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
