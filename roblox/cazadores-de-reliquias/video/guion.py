"""El guion del video: qué se filma, en qué orden sale, cuánto dura cada toma y qué letreros lleva. Lo usan filma.py, calma.py y arma.py.

Éste es el de los jefes. Con `GUION=valle` antes de la orden se usa el de guion_valle.py, y sus tomas quedan en su propia carpeta."""
import importlib
import os
from pathlib import Path

AQUI = Path(__file__).resolve().parent
JUEGO = AQUI.parent
RAIZ = JUEGO.parents[1]
CUAL = os.environ.get("GUION", "")
TRABAJO = RAIZ / ".herramientas" / "video" / CUAL      # (fuera de git)
TOMAS, CALMA = TRABAJO / "tomas", TRABAJO / "calma"
ANCHO, ALTO, CPS = 1080, 1920, 30

# La canción: la pelea del Dragón de Jade. Su parte fuerte entra en el segundo 74.52 y en el video debe caer en ANTES.
CANCION, ENTRA, PPM = "JefeDragon", 74.52, 144.578
B = 60 / PPM                                    # un pulso
ANTES = 4.15
CUNA = None                                     # (grabación, segundo) de otra canción que suena hasta ANTES; sin ella, la misma pero lejana
TRUENOS = [(8, 0.55), (16, 0.55), (20, 0.55), (24, 0.7)]    # golpes hondos: en qué pulso contado desde ANTES, y qué tan fuertes

# ----- Lo que se filma: toma → (vista del simulador, datos) -----
_lejos = "cam=0:5,4,40>0,12,0:72|0.9:4.4,4,38>0,13,0:71"
_noche = "cielo=Cima lugar=118,110 atras=21 arriba=5 lado=2 frente=24 mira=15 campo=72 acerca=1.6"
QUE_FILMA = {
    "A_lev": ("video-jefe", "tipo=JefeLeviatan que=alerta giro=180 donde=3,30 corre=2,24 de=1.2 a=3.3 cam=0:4,4,42>0,15,0:72|1.8:4,4.4,39>0,20,0:74"),
    "B_cofre": ("video-cofre", "caso=infernal1:Fuego:8 donde=-2.7,-5.1 de=0.1 a=2.2 cam=0:0.8,3.2,-21.5>0,7.8,0:62|2.1:0.4,3.6,-17.5>0,8.6,0:61"),
    "C_gua": ("video-jefe", "tipo=JefePiedra que=alerta donde=6,22 de=0.62 a=1.46 cam=0:1.8,3.6,35>0,12,0:72|0.84:1.4,3.6,33>0,12.6,0:70"),
    "C_alb": ("video-jefe", "tipo=JefeAlba que=furia2 donde=5,24 de=0.03 a=0.48 cam=0:3,4,38>0,13,0:72|0.5:2.7,4,37>0,13.5,0:71"),
    "C_far": ("video-jefe", "tipo=JefeFaraon que=furia1 donde=5.4,16 de=0.85 a=1.3 cam=0:1.4,3.6,26>0,11.5,0:72|0.5:1.2,3.6,25>0,12,0:71"),
    "C_aut": ("video-jefe", "tipo=JefeAutomata que=furia4 donde=3,22 de=1.2 a=1.65 cam=0:5,3.6,35>0,14,0:72|0.5:4.6,3.6,34>0,14.5,0:71"),
    "C_gue": ("video-jefe", "tipo=JefeGuerra que=calma3 donde=6,24 de=0.2 a=0.65 cam=0:2,3.4,36>0,13,0:72|0.5:1.8,3.4,35>0,13.5,0:71"),
    "C_fen": ("video-jefe", "tipo=JefeFenix que=furia6 donde=3,25 de=0.8 a=1.25 " + _lejos),
    "C_dio": ("video-jefe", "tipo=JefeDios que=quieto furia=1 donde=6.5,25 de=0.2 a=0.65 cam=0:2,4,39>0,15,0:72|0.5:1.8,4,38>0,15.5,0:71"),
    "D_esp": ("video-poder", "familia=Espada de=0.2 a=1.06 " + _noche),
    "D_hie": ("video-poder", "familia=Hielo lejos=34 de=0.15 a=1.01 cielo=Cima lugar=118,110 atras=19 arriba=4.6 lado=2 frente=24 mira=14 campo=70 acerca=2"),
    "D_ray": ("video-poder", "familia=Rayo lejos=20 de=0.4 a=1.26 " + _noche),
    "D_fue": ("video-poder", "familia=Fuego de=0.95 a=1.81 " + _noche),
    "E_amigos": ("video-amigos", "tipo=JefeFenix que=calma4 de=0.35 a=2.05 cam=0:0,5,48>0,13,0:72|1.7:0,5,45.5>0,13.5,0:72"),
    "F_dra": ("video-jefe", "tipo=JefeDragon que=calma3 donde=5,27 de=0.7 a=2.40 cam=0:8,4,42>0,16,0:72|1.7:7,4,40>0,18,0:72"),
    "G_fin": ("video-jefe", "tipo=JefeLeviatan que=quieto giro=180 donde=-4.5,19 de=2.2 a=5.6 cam=0:1.5,5,48>1,22,0:70|3.5:1.5,5,45>1,22.5,0:70"),
}

# ----- Cómo se arma: (toma, cuánto dura, letrero de arriba, nombre de abajo, opciones) -----
# tramo=(desde, hasta): qué cuadros se usan (si son menos de los que tocan, sale en cámara lenta) · sin=…: cuadros que se saltan
# (los de blanco y negro de un golpe fuerte parpadean demasiado) · chico=1: letrero en un renglón · fin=1: el cierre, con el logo
LISTA = [
    ("A_lev", ANTES / 2, "reta", None, dict(tramo=(4, 56), sin=range(9, 13))),
    ("B_cofre", ANTES / 2, "cofre", None, {}),
    ("C_gua", 2 * B, "jefes", "gua", dict(tramo=(3, 24))),
    ("C_alb", B, "jefes", "alb", dict(chico=1, tramo=(4, 13))),
    ("C_far", B, "jefes", "far", dict(chico=1, tramo=(6, 14))),
    ("C_aut", B, "jefes", "aut", dict(chico=1)),
    ("C_gue", B, "jefes", "gue", dict(chico=1)),
    ("C_fen", B, "jefes", "fen", dict(chico=1)),
    ("C_dio", B, "jefes", "dio", dict(chico=1)),
    ("D_esp", 2 * B, "poder", "esp", {}),
    ("D_hie", 2 * B, "poder", "hie", dict(chico=1, sin=range(7, 12))),
    ("D_ray", 2 * B, "poder", "ray", dict(chico=1, tramo=(4, 19))),
    ("D_fue", 2 * B, "poder", "fue", dict(chico=1, tramo=(4, 20))),
    ("E_amigos", 4 * B, "amigos", None, dict(tramo=(0, 40))),
    ("F_dra", 4 * B, None, "dra", dict(tramo=(0, 46))),
    ("G_fin", 8 * B, "fin", None, dict(fin=1)),
]

LETREROS = {
    "es": dict(reta=["¿TE", "ATREVES?"], cofre=["ENCUENTRA", "TU RELIQUIA"], jefes=["9 JEFES", "GIGANTES"], poder=["14 ARMAS", "Y PODERES"],
               amigos=["PELEA CON", "TUS AMIGOS"], fin=["GRATIS EN ROBLOX"],
               n=dict(gua="GUARDIÁN", alb="ALBA", far="FARAÓN", aut="AUTÓMATA", gue="SEÑOR DE LA GUERRA", fen="FÉNIX", dio="EL DIOS OLVIDADO",
                      dra="DRAGÓN DE JADE", hie="HIELO", fue="FUEGO", esp="ESPADA", ray="RAYO")),
    "en": dict(reta=["DO YOU", "DARE?"], cofre=["FIND", "YOUR RELIC"], jefes=["9 GIANT", "BOSSES"], poder=["14 WEAPONS", "& POWERS"],
               amigos=["FIGHT WITH", "FRIENDS"], fin=["FREE ON ROBLOX"],
               n=dict(gua="GUARDIAN", alb="DAWN", far="PHARAOH", aut="AUTOMATON", gue="WARLORD", fen="PHOENIX", dio="THE FORGOTTEN GOD",
                      dra="JADE DRAGON", hie="ICE", fue="FIRE", esp="SWORD", ray="LIGHTNING")),
    "pt": dict(reta=["VOCÊ TEM", "CORAGEM?"], cofre=["ENCONTRE", "SUA RELÍQUIA"], jefes=["9 CHEFES", "GIGANTES"], poder=["14 ARMAS", "E PODERES"],
               amigos=["LUTE COM", "SEUS AMIGOS"], fin=["GRÁTIS NO ROBLOX"],
               n=dict(gua="GUARDIÃO", alb="ALBA", far="FARAÓ", aut="AUTÔMATO", gue="SENHOR DA GUERRA", fen="FÊNIX", dio="O DEUS ESQUECIDO",
                      dra="DRAGÃO DE JADE", hie="GELO", fue="FOGO", esp="ESPADA", ray="RAIO")),
}
COLOR = dict(gua=(110, 240, 220), alb=(255, 190, 215), far=(150, 255, 120), aut=(255, 205, 120), gue=(205, 165, 255), fen=(255, 160, 80),
             dio=(255, 240, 190), dra=(120, 245, 190), hie=(140, 225, 255), fue=(255, 165, 70), esp=(255, 214, 110), ray=(210, 180, 255))

if CUAL:
    globals().update({k: v for k, v in vars(importlib.import_module(f"guion_{CUAL}")).items() if k.isupper()})


def cuadros_de(toma, op):
    """Los cuadros filmados que sí se usan."""
    xs = sorted((TOMAS / toma).glob("*.png"))
    if "tramo" in op:
        xs = xs[op["tramo"][0]:op["tramo"][1]]
    return [p for q, p in enumerate(xs) if q not in op.get("sin", ())]
