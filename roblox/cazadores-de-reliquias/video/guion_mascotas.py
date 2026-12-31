"""El guion de las mascotas: el Dragón de Jade cae, su cría brota de sus restos y se va contigo; las otras ocho, cada una frente a su jefe.

    GUION=mascotas python3 roblox/cazadores-de-reliquias/video/filma.py      (y lo mismo con calma.py y arma.py; la grabación es Ruinas.wav,
                                                                              con JefeDragon.wav en la misma carpeta)
"""
# Hasta ANTES suena la pelea del Dragón; cuando brota la cría entra la canción del viaje, con todos los instrumentos.
CANCION, ENTRA, PPM = "Ruinas", 72.90, 111.94
B = 60 / PPM
ANTES = 3.8
CUNA = ("JefeDragon.wav", 74.52, 0.0)
TRUENOS = [(4, 0.4), (12, 0.5), (16, 0.6)]


def _retrato(jefe, x, lejos, camara, mira, extra=""):
    """La cría aterriza de su brinco enfrente de su jefe: ella a 9.5 studs de la cámara, él a `lejos`."""
    alto, ve = camara
    return ("video-mascota", f"que=retrato cual={jefe} donde=30,60 cria={x},{lejos - 9.5:g} de=0.5 a=1.06 brinca=0 {extra}"
                             f"cam=0:0.8,{alto},{lejos:g}>{mira},{ve},0:66|1.1:0.95,{alto - 0.1:g},{lejos - 0.4:g}>{mira},{ve},0:66")


QUE_FILMA = {
    "A_ruge": ("video-jefe", "tipo=JefeDragon que=alerta donde=5,30 de=1.8 a=3.85 cam=0:8,4,46>0,16,0:72|2:7,4,43>0,18,0:72"),
    "B_cae": ("video-mascota", "que=nace jefe=JefeDragon cual=JefeDragon donde=0,44 de=2.7 a=4.55 cam=0:3.4,4,59>0,9,0:62|1.8:3,4,57.6>0,8,0:62"),
    "C_nace": ("video-mascota", "que=nace jefe=JefeDragon cual=JefeDragon donde=5,30 de=5.4 a=7 cam=0:1,2.2,10>0.3,2.6,0:60|1.6:0.8,2.1,9.4>0.3,2.5,0:58"),
    "D_gua": _retrato("JefePiedra", 0.3, 42.5, (2.2, 2.2), 0.4),
    "D_alb": _retrato("JefeAlba", -1, 44, (2.2, 2.2), 0.4),
    "D_far": _retrato("JefeFaraon", 0.2, 40, (2.2, 2.2), 0.4),
    "D_aut": _retrato("JefeAutomata", 0.2, 42, (3.2, 2.6), 0.4),
    "D_gue": _retrato("JefeGuerra", 0.2, 41, (2.2, 2.2), 0.4),
    "D_fen": _retrato("JefeFenix", 0.2, 42.5, (2.2, 2.2), 0.4),
    "D_lev": _retrato("JefeLeviatan", -0.5, 57.5, (2.2, 2.2), 1.2),
    "D_dio": _retrato("JefeDios", 0.2, 52, (2.2, 2.2), 0.4),
    "E_pasea": ("video-mascota", "que=paseo cual=JefeDragon lugar=2022,1712 rumbo=0 antes=1.2 cielo=Nieve de=0.1 a=1.2 cam=0:-5,4,-15.5>2.6,2.6,0:52|1.5:-4.6,3.9,-14.6>2.6,2.6,0:52"),
    "E_pega": ("video-mascota", "que=pega cual=JefeLeviatan jefe=JefeFenix donde=4,26 de=0.1 a=1.2 golpe=0.1 cam=0:-3.4,3.4,36>0.6,7,0:66|1.1:-3.2,3.4,35>0.6,7,0:66"),
    "G_fin": ("video-mascota", "que=todas lugar=2000,1650 rumbo=180 cielo=Nieve donde=0,3 de=0 a=4.3 cam=0:0,6.6,-27.5>0,5,2:58|4.3:0,6.4,-25.5>0,5,2:58"),
}

LISTA = [
    ("A_ruge", 2.0, "vence", None, {}),
    ("B_cae", ANTES - 2.0, "vence", None, {}),
    ("C_nace", 4 * B, "cria", "dra", {}),
    *[(t, B, "nueve", t[2:], dict(chico=1)) for t in ("D_gua", "D_alb", "D_far", "D_aut", "D_gue", "D_fen", "D_lev", "D_dio")],
    ("E_pasea", 2 * B, "pelea", None, {}),
    ("E_pega", 2 * B, "pelea", None, dict(chico=1)),
    ("G_fin", 8 * B, "fin", None, dict(fin=1)),
]

LETREROS = {
    "es": dict(vence=["VENCE", "AL JEFE"], cria=["Y SU CRÍA", "SE VA CONTIGO"], nueve=["9 MASCOTAS"], pelea=["PELEAN", "A TU LADO"], fin=["GRATIS EN ROBLOX"],
               n=dict(gua="GUARDIANCITO", alb="ALBITA", far="FARAONCITO", aut="TUERCA", gue="GUERRERITO", fen="POLLUELO", lev="LEVIATANCITO",
                      dra="DRAGONCITO DE JADE", dio="DIOSECITO OLVIDADO")),
    "en": dict(vence=["BEAT", "THE BOSS"], cria=["ITS LITTLE ONE", "JOINS YOU"], nueve=["9 PETS"], pelea=["THEY FIGHT", "BY YOUR SIDE"], fin=["FREE ON ROBLOX"],
               n=dict(gua="LITTLE GUARDIAN", alb="DAWNLING", far="TINY PHARAOH", aut="SPROCKET", gue="LITTLE WARLORD", fen="ASH CHICK", lev="BABY LEVIATHAN",
                      dra="JADE HATCHLING", dio="LITTLE FORGOTTEN ONE")),
    "pt": dict(vence=["DERROTE", "O CHEFE"], cria=["O FILHOTE", "VAI COM VOCÊ"], nueve=["9 MASCOTES"], pelea=["LUTAM", "AO SEU LADO"], fin=["GRÁTIS NO ROBLOX"],
               n=dict(gua="GUARDIÃOZINHO", alb="ALBINHA", far="FARAOZINHO", aut="PARAFUSO", gue="GUERREIRINHO", fen="FILHOTE DE CINZAS", lev="BEBÊ LEVIATÃ",
                      dra="DRAGÃOZINHO DE JADE", dio="DEUSINHO ESQUECIDO")),
}
COLOR = dict(gua=(255, 200, 80), alb=(255, 170, 200), far=(90, 230, 190), aut=(110, 215, 240), gue=(255, 110, 110), fen=(255, 150, 70), lev=(100, 180, 255),
             dra=(110, 240, 180), dio=(255, 225, 130))
