"""EJEMPLO mínimo de un enemigo chico con el esqueleto de persona. Sirve para ver cómo se usa chico.py: NO es el nivel de arte que se busca."""
from chico import *

material("cuero", Material(["#2b1a12", "#3b2417", "#4d3020", "#613e29", "#774e34", "#8f6243", "#a87954"], base=3, ruido=.6))
material("tela", Material(["#3f0f14", "#5a151a", "#781d20", "#962829", "#b23a33", "#cb5442"], base=3, ruido=.5))
material("piel", Material(["#6b3d28", "#855037", "#a06548", "#b97c5b", "#cf9572", "#e2b08d"], base=3, ruido=.4))
material("hierro", Material(["#3a4150", "#525b6c", "#6e7889", "#8d98a8", "#aeb8c5", "#d3dbe3", "#f0f4f7"], base=3, metal=.3, rugoso=.4, ruido=.4))

C = Cuerpo("Ejemplo", raiz=(0, 18, 0), cintura=(0, 21, 0), cuello=(0, 34, 0), hombro=(9, 31, 0), codo=(12, 24, 0), muneca=(12, 17, 0),
           cadera=(4.5, 18, 0), rodilla=(4.5, 10, 0), tobillo=(4.5, 3, 0))

# Tronco: cadera y pecho en un mismo lienzo, partidos en dos piezas. Se enciman 2 cubitos para que no se abra un hueco al doblarse.
T = Lienzo(32, 32, 24, (-16, 12, -12), semilla=2)
b = T.caja(8, 9, 7, 24, 24, 17, "cuero"); T.bisel(b.c, 1)                   # pecho (y 21 … 36)
T.cortar(2)
for u in (2, 11):
    b.alzar("frente", rect(b.hoja("frente"), u, 0, 3, 15), 1, "tela")       # correas
h = T.caja(9, 3, 8, 23, 11, 16, "tela"); T.cortar(1, np.indices(T.p.shape)[1] < 11)
h.alzar("frente", rect(h.hoja("frente"), 0, 0, 14, 2), 1, "oro")            # cinturón
C.parte("LowerTorso", T, 1); C.parte("UpperTorso", T, 2)

H = Lienzo(24, 24, 24, (-12, 32, -12), semilla=3)
c = H.caja(5, 2, 5, 19, 16, 19, "tela"); H.bisel(c.c, 1)
c.hundir("frente", rect(c.hoja("frente"), 3, 3, 8, 5), 1)
o = H.caja(8, 9, 6, 16, 12, 7, "piel")
for u in (1, 5):
    o.alzar("frente", rect(o.hoja("frente"), u, 1, 2, 1), 1, "amarillo")    # ojos
C.parte("Head", H)

A = Lienzo(20, 28, 20, (2, 8, -10), semilla=4)                              # brazo derecho: tres piezas de un lienzo
a = A.caja(5, 13, 5, 13, 26, 15, "tela"); A.cortar(1)
a = A.caja(6, 6, 6, 14, 16, 14, "cuero"); A.cortar(2, np.indices(A.p.shape)[1] < 16)
a = A.caja(6, 1, 5, 14, 9, 15, "piel"); A.cortar(3, np.indices(A.p.shape)[1] < 9)
C.par("UpperArm", A, 1); C.par("LowerArm", A, 2); C.par("Hand", A, 3)

P = Lienzo(16, 28, 24, (-3, -2, -14), semilla=5)
p = P.caja(3, 9, 9, 12, 21, 19, "cuero"); P.cortar(1)
p = P.caja(3, 3, 9, 12, 12, 19, "tela"); P.cortar(2, np.indices(P.p.shape)[1] < 12)
p = P.caja(3, 2, 6, 12, 6, 19, "cuero"); P.cortar(3, np.indices(P.p.shape)[1] < 6)
C.par("UpperLeg", P, 1); C.par("LowerLeg", P, 2); C.par("Foot", P, 3)

W = Lienzo(8, 16, 48, (8, 6, -38), semilla=6)                              # arma: el mango pasa por el puño (y = 14.3)
W.caja(3, 7, 34, 5, 10, 46, "cuero"); W.caja(2, 4, 31, 6, 13, 34, "oro"); w = W.caja(3, 5, 2, 5, 12, 31, "hierro")
C.arma(W)

K = Lienzo(24, 24, 6, (-12, 14, 5), semilla=7)
K.caja(3, 2, 1, 21, 20, 3, "tela")
C.extra("Capa", "UpperTorso", (0, 33, 6), K, cuelga=dict(punta=(0, -17, 1.5), tope=60, dura=60, atras=True))

if __name__ == "__main__":
    C.exportar("sal")
