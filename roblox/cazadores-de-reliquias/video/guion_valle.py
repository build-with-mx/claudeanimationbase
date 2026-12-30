"""El guion del valle nevado: el coloso dormido abre los ojos, la grieta en la selva y, de golpe, la manada, el guerrero y el Alfa.

    GUION=valle python3 roblox/cazadores-de-reliquias/video/filma.py      (y lo mismo con calma.py y arma.py; la grabación es JefeAlba.wav,
                                                                           con Nieve.wav en la misma carpeta)
"""
# Empieza con la canción de cuna del valle y en ANTES entra la pelea de Alba: las dos están en si menor.
CANCION, ENTRA, PPM = "JefeAlba", 74.35, 156      # el golpazo con que se enfurece
B = 60 / PPM
ANTES, SUBE = 5.0, 3.39                         # del golpazo a que entra el tema: las cuerdas que suben
CUNA = ("Nieve.wav", 13.36, 2.0)                # grabación, desde qué segundo y cuánto se sube (dB)
TRUENOS = [(SUBE / B + n, f) for n, f in ((0, 0.6), (4, 0.5), (8, 0.55), (16, 0.7))]

QUE_FILMA = {
    "A_ojos": ("video-valle", "que=ojos abre=1.1 donde=5,-20 de=0 a=3.2 cam=0:12,6.5,4>0,31,-112:74|1:11.4,7,1.5>0,33,-112:73|3.2:9,11,-11>0,41,-112:62"),
    "B_grieta": ("video-valle", "que=grieta donde=1,20 corre=0,4 ve=0,0 de=0.3 a=2.2 cam=0:5,7,34>0,12,-2:70|1.8:3.4,6.4,27>0,12.5,-2:68"),
    "C_alfa": ("video-valle", "que=aulla donde=5,-49 contra=Alfa:1 ve=0,-76 de=0.3 a=4.6 cam=0:11,8.5,-42>0,17,-84:70|3.4:9,8.5,-47>0,16,-84:67"),
    "D_lobos": ("video-valle", "que=pelea donde=-13,-32 contra=LoboCristal:5@-61,-32+LoboCristal:6@-60,-26.5+LoboCristal:7@-62,-37.5+LoboCristal:8@-69,-31 "
                               "ve=-70,-32 pega=0.6 sigue=0.75 de=0.15 a=1.75 cam=0:-21,2.7,-31.5>-62,5,-32:54|1.25:-20.4,2.9,-31.5>-62,6,-32:67|1.6:-19.9,3,-31.5>-61,6.8,-32:73"),
    "E_guerrero": ("video-valle", "que=pelea donde=40,58 contra=Escarchado:1@56,60 ve=58,60 de=2 a=3.6 cam=0:30,6,62>56,6,59:66|1.6:30.4,6,62>54,6.4,59:66"),
    "F_fuego": ("video-valle", "que=pelea donde=-30,-34 arma=Fuego ataca=4@0.1 contra=LoboCristal:5@-58,-36+LoboCristal:6@-56,-26 ve=-56,-34 de=0.6 a=3.8 "
                               "cam=0:-10,8,-22>-50,13,-37:74|3.2:-11.5,8,-23>-50,14.5,-36:76"),
    "G_fin": ("video-valle", "que=ojos abre=0.6 donde=23,11 ve=0,-110 de=0.4 a=4.25 cam=0:26,7.5,24>0,33,-112:71|3.85:27.5,13,36>0,35,-112:73"),
}

LISTA = [
    ("A_ojos", 3.2, "duerme", None, {}),
    ("B_grieta", ANTES - 3.2, "nueva", None, dict(tramo=(3, 57))),
    ("C_alfa", SUBE, None, "alfa", dict(tramo=(13, 115))),     # se corta justo cuando revienta el hielo de su aullido: ahí entra el tema
    ("D_lobos", 4 * B, None, "lobos", dict(tramo=(1, 47))),
    ("E_guerrero", 4 * B, None, "guerrero", dict(tramo=(1, 47))),
    ("F_fuego", 8 * B, "reta", None, dict(chico=1, sin=range(33, 37))),     # (se salta el cuadro de tinta del golpe; letrero en un renglón: no tapa la cara del fénix)
    ("G_fin", 10 * B, "fin", None, dict(fin=1, tramo=(0, 115))),
]

LETREROS = {
    "es": dict(duerme=["SHHH...", "ESTÁ DORMIDO"], nueva=["NUEVA", "ZONA"], reta=["¿TE", "ATREVES?"], fin=["GRATIS EN ROBLOX"],
               n=dict(alfa="LOBO ALFA", lobos="LOBOS DE CRISTAL", guerrero="GUERRERO ESCARCHADO")),
    "en": dict(duerme=["SHHH...", "IT'S ASLEEP"], nueva=["NEW", "ZONE"], reta=["DO YOU", "DARE?"], fin=["FREE ON ROBLOX"],
               n=dict(alfa="ALPHA WOLF", lobos="CRYSTAL WOLVES", guerrero="FROSTBOUND WARRIOR")),
    "pt": dict(duerme=["SHHH...", "ESTÁ DORMINDO"], nueva=["NOVA", "ZONA"], reta=["VOCÊ TEM", "CORAGEM?"], fin=["GRÁTIS NO ROBLOX"],
               n=dict(alfa="LOBO ALFA", lobos="LOBOS DE CRISTAL", guerrero="GUERREIRO CONGELADO")),
}
COLOR = dict(alfa=(196, 150, 255), lobos=(110, 240, 226), guerrero=(150, 215, 255))
