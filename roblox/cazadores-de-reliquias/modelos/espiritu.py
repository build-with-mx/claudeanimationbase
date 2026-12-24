"""Espíritu errante: armadura antigua VACÍA que flota, habitada por un fuego azul helado.
Yelmo de visera con dos rendijas tristes por las que sólo se ve la llama, peto abollado con filos de oro pálido, hombreras de pico
(la izquierda rota, por ahí se le escapa el fuego), antebrazos que flotan sobre una flama, faldón en jirones, grebas rotas y pies que
ya son pura llama. Capa raída en dos tramos y una espada larguísima de cristal de hielo. 6.4 studs."""
from chico import *

material("plata", Material(["#161D2E", "#243049", "#384A69", "#526789", "#7088A9", "#93AAC6", "#B9CCE0", "#DCE8F3", "#F6FBFF"], base=4, metal=.3, rugoso=.38, ruido=.5, filo=1.1))
material("acero", Material(["#07090F", "#0E121C", "#161C2A", "#20283A", "#2C364C", "#3A4660", "#4B5975"], base=2, metal=.2, rugoso=.6, ruido=.5))
material("oroPalido", Material(["#4D3F1E", "#7A6630", "#A48C46", "#C6AE5F", "#DFCB80", "#F1E3A6", "#FFF8D6"], base=3, metal=.25, rugoso=.45, ruido=.4, filo=1.1))
material("tela", Material(["#0C101A", "#141B29", "#1E283A", "#2A364C", "#384660", "#495A77", "#60728F"], base=3, ruido=.6, filo=.7))
material("hielo", Material(["#1F4E7E", "#2F74AB", "#4A9CD0", "#72C0E8", "#A0DDF6", "#CBEFFC", "#ECFAFF", "#FFFFFF"], base=4, metal=.1, rugoso=.2, ruido=.5, filo=1.3))
material("llama", Material(luz="#6FD6FF", derrame=2, fuerza=.45))
material("llamaClara", Material(luz="#EAFBFF", derrame=1, fuerza=.3))
material("ojo", Material(luz="#6FD6FF", derrame=1, fuerza=.22))        # la misma llama, pero casi sin teñir lo de junto: la rendija se queda negra

C = Cuerpo("Espiritu", raiz=(0, 19, 0), cintura=(0, 22, 0), cuello=(0, 36, 0), hombro=(10, 33, 0), codo=(14, 25.5, 0), muneca=(14, 18.5, 0),
           cadera=(4.5, 19, 0), rodilla=(4.5, 11, 0), tobillo=(4.5, 4, 0))


def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro="acero"):
    """Lienzo que abarca esa caja del modelo; regresa (L, caja en coordenadas del modelo, X, Y, Z del modelo)."""
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla=semilla)
    L.dentro = NUM[dentro]

    def caja(a, b, c, d, e, f, mat="plata", tono=0):
        return L.caja(a - x0, b - y0, c - z0, d - x0, e - y0, f - z0, mat, tono)
    X, Y, Z = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1), np.arange(z0, z1), indexing="ij", sparse=True)
    return L, caja, X, Y, Z


def banda(b, v, alto=1, mat="oroPalido", lados=("frente", "atras", "der", "izq"), tono=0, sale=1):
    for l in lados:
        w, _ = b.tam(l)
        b.alzar(l, rect(b.hoja(l), 0, v, w, alto), sale, mat, tono)


def flama(caja, cubos, mat="llama"):
    """Lenguas de fuego de cubos: lista de (x0, y0, z0, x1, y1, z1)."""
    for q in cubos:
        caja(*q, mat)


# ───────────── tronco: faldar de launas, cintura hueca y peto abollado con su símbolo ─────────────
T, caja, X, Y, Z = lienzo(-14, 12, -11, 14, 46, 12, 3)
fal = caja(-8, 16, -6, 8, 21, 6)                                    # faldar
T.bisel(fal.c, 1, "y")
for l in ("frente", "atras"):
    for u in (3, 6, 10, 13):
        fal.junta(l, [(u, 0), (u, 4)], -3, 1)
caja(-3, 16, -7, 3, 18, 7, None)                                    # escotadura al centro: asoman las piernas
cin = caja(-7, 20, -6, 7, 23, 6, "acero", 2)                        # cinturón
heb = caja(-2, 19, -7, 2, 23, -6, "oroPalido")
heb.tono("frente", rect(heb.hoja("frente"), 1, 1, 2, 2), -3)
vie = caja(-5, 22, -4, 5, 28, 4, "acero", 1)                        # cintura: malla oscura (está vacío)
for v in (1, 3, 5):
    for l in ("frente", "atras", "der", "izq"):
        w, _ = vie.tam(l)
        vie.junta(l, [(0, v), (w - 1, v)], -1.5, .8)
pet = caja(-9, 27, -7, 9, 37, 6)                                    # peto
T.bisel(pet.c, 1)
caja(-10, 33, -6, 10, 37, 5)                                        # hombros del peto
qui = caja(-2, 28, -8, 2, 36, -7, "plata", 1)                       # quilla al centro
f = "frente"
M = pet.hoja(f)                                                     # símbolo: llama dentro de un rombo, en oro pálido
rombo(M, 9, 4, 4, 1.4)
pet.alzar(f, M, 2, "oroPalido")
pet.alzar(f, rect(pet.hoja(f), 8, 3, 2, 3), 2, "oroPalido", 2)
banda(pet, 0, 1, lados=("frente", "atras"))                         # filo de arriba
pet.tono(f, rect(pet.hoja(f), 1, 9, 16, 1), -2)
for u, v, w, h in ((2, 2, 3, 3), (12, 6, 4, 2), (4, 6, 2, 2)):      # abolladuras
    pet.hundir(f, rect(pet.hoja(f), u, v, w, h), 1)
    pet.tono(f, rect(pet.hoja(f), u, v, w, h), -1.5, -1)
for u in (1, 16):
    for v in (1, 8):
        pet.tono(f, rect(pet.hoja(f), u, v, 1, 1), 3)
for l in ("der", "izq"):
    w, _ = pet.tam(l)
    pet.junta(l, [(w // 2, 0), (w // 2, 9)], -3, 1)
    pet.tono(l, rect(pet.hoja(l), 2, 7, 1, 1), 3), pet.tono(l, rect(pet.hoja(l), w - 3, 7, 1, 1), 3)
M = pet.hoja("atras")
trazo(M, [(8, 2), (8, 8)], 2)
pet.alzar("atras", M, 1, "plata", 1)
pet.junta("atras", [(2, 4), (15, 4)], -3, 1)
pet.grieta(f, 15, 1, -.5, 1, 6, 4, -3, 1), pet.grieta("atras", 4, 2, .6, 1, 7, 5, -3, 1)
hue = rect(pet.hoja(f), 13, 4, 4, 5)                                # placa que falta (a su izquierda): se ve el fuego de adentro
hue[4, 13] = hue[8, 16] = False
pet.hundir(f, hue, 2)
i, _ = pet.donde(f, hue, -2)
T.m[i], T.t[i] = NUM["acero"], -1
i, _ = pet.donde(f, rect(pet.hoja(f), 14, 5, 2, 3), -1)
T.m[i] = NUM["llama"]
i, _ = pet.donde(f, rect(pet.hoja(f), 15, 4, 1, 2), 0)
T.m[i] = NUM["llama"]
gol = caja(-5, 36, -5, 5, 39, 5)                                    # gola
banda(gol, 0, 1)
caja(-4, 37, -4, 4, 39, 4, "acero", -1)
flama(caja, [(-3, 37, -3, 3, 41, 3), (-5, 39, 2, -3, 42, 5), (3, 39, 1, 5, 43, 4), (-2, 39, 4, 1, 44, 6), (4, 43, 3, 5, 45, 4), (-5, 42, 4, -4, 44, 5)])   # el cuello es fuego
T.cortar(1)
T.cortar(2, Y >= 22)
C.parte("LowerTorso", T, 1), C.parte("UpperTorso", T, 2)

# ───────────── yelmo: visera de pico con dos rendijas tristes, cresta y una rotura por donde sale el penacho de fuego ─────────────
H, caja, X, Y, Z = lienzo(-12, 36, -13, 12, 66, 12, 5)
yel = caja(-7, 40, -7, 7, 50, 7)
H.bisel(yel.c, 1)
caja(-6, 50, -6, 6, 52, 6), caja(-4, 52, -5, 4, 54, 5, "plata", 1)  # copa
vis = caja(-6, 40, -9, 6, 50, -7, "plata", 1)                       # visera
f = "frente"
hueco = rect(vis.hoja(f), 0, 1, 12, 5)                              # la rendija: una franja negra…
vis.hundir(f, hueco, 1)
i, _ = vis.donde(f, hueco, -1)
H.m[i], H.t[i] = NUM["acero"], -3
ojos = np.pad(letras("""
............
....#..#....
..###..###..
..#......#..
"""), ((1, 5), (0, 0)))                                             # …y dentro, dos ojos de llama caídos hacia afuera (tristes)
i, _ = vis.donde(f, ojos, -1)
H.m[i] = NUM["ojo"]
blancos = vis.hoja(f)
blancos[3, 3] = blancos[3, 8] = True
i, _ = vis.donde(f, blancos, -1)
H.m[i] = NUM["llamaClara"]
pic = caja(-4, 40, -10, 4, 44, -9, "plata", -1)                      # pico de la visera, en cuña
caja(-2, 40, -11, 2, 43, -10, "plata", -1)
pic.tono(f, rect(pic.hoja(f), 0, 0, 8, 1), 2, 0)                    # canto claro arriba del pico (los lados quedan en sombra solos)
for z in range(-10, 6):                                             # sigue el perfil del yelmo, un cubito por encima
    col = H.m[11:13, :, z + 13].any(0)
    y = 36 + int(np.nonzero(col)[0].max()) + 1
    caja(-1, 49 if z == -10 else y - 1, z, 1, y + 1 + (-4 <= z <= 2) + (-2 <= z <= 0), z + 1, "oroPalido", (z % 3 == 0) * 1)
for l in ("der", "izq"):
    yel.junta(l, [(3, 0), (3, 9)], -3, 1), yel.junta(l, [(3, 5), (13, 5)], -3, 1)
    yel.tono(l, rect(yel.hoja(l), 5, 7, 1, 1), 3), yel.tono(l, rect(yel.hoja(l), 9, 7, 1, 1), 3)
    yel.alzar(l, rect(yel.hoja(l), 0, 9, 14, 1), 1, "oroPalido")
yel.junta("atras", [(0, 5), (13, 5)], -3, 1)
rota = (X <= -3) & (Y >= 47) & (Z >= 0) & ((X + 7) + (Y - 47) * .6 + Z * .5 < 7.5)      # le falta un pedazo arriba, atrás y a su izquierda
H.m[np.broadcast_to(rota, H.m.shape) & (H.m > 0)] = AIRE
caja(-5, 46, 1, -2, 48, 5, "acero", -1)
flama(caja, [(-6, 47, 1, -2, 51, 5), (-5, 51, 2, -2, 55, 5), (-5, 55, 3, -3, 59, 5), (-4, 59, 3, -3, 62, 4), (-7, 50, 4, -6, 53, 6), (-2, 52, 5, -1, 56, 6), (-6, 60, 5, -5, 61, 6), (-3, 63, 3, -2, 64, 4)])
flama(caja, [(-4, 48, 2, -3, 55, 4)], "llamaClara")
yel.grieta("frente", 2, 0, .3, 1, 5, 3, -3, 1)
C.parte("Head", H)


# ───────────── hombreras de pico (la izquierda rota y con fuego) y el brazo flaco de acero oscuro ─────────────
def hombrera(rota):
    A, caja, X, Y, Z = lienzo(4, 20, -10, 26, 50, 10, 7 + rota)
    caja(11, 26, -2, 16, 33, 2, "acero", 1)                         # brazo
    caja(10, 27, -3, 17, 30, 3)                                     # brazal
    l1 = caja(8, 30, -6, 17, 35, 6)                                 # tres launas que suben hacia afuera
    A.bisel(l1.c, 1, "xz")
    l2 = caja(10, 33, -5, 19, 38, 5, "plata", 1)
    A.bisel(l2.c, 1, "xz")
    banda(l2, 4, 1, lados=("frente", "atras", "der"))
    l1.tono("der", rect(l1.hoja("der"), 0, 4, 12, 1), -2)
    l1.tono("frente", rect(l1.hoja("frente"), 2, 1, 1, 1), 3), l1.tono("frente", rect(l1.hoja("frente"), 6, 1, 1, 1), 3)
    if not rota:
        caja(14, 37, -3, 21, 40, 3, "plata", 1), caja(17, 40, -2, 22, 42, 2, "plata", 2), caja(19, 42, -1, 23, 44, 1, "plata", 3)   # el pico
        caja(21, 44, -1, 23, 45, 1, "oroPalido", 1)
        caja(14, 37, -4, 21, 38, 4, "oroPalido")
    else:
        fuera = (Y >= 34) & ((X - 10) * .8 + (Y - 34) - np.abs(Z) * .3 + ruido3(A.m.shape, 3, 5) * 3 > 6.5)
        A.m[np.broadcast_to(fuera, A.m.shape) & (A.m > 0)] = AIRE
        caja(13, 33, -3, 17, 35, 3, "acero", -1)
        flama(caja, [(13, 35, -2, 16, 38, 2), (14, 38, -1, 16, 41, 1), (15, 41, 0, 16, 44, 1), (17, 36, 1, 18, 39, 2), (12, 38, -3, 13, 40, -2), (16, 45, 1, 17, 46, 2)])
        l1.grieta("frente", 7, 0, -.4, 1, 5, 2, -3, 1)
    return A


C.parte("RightUpperArm", hombrera(0)), C.parte("LeftUpperArm", hombrera(1), espejo=True)

# ───────────── antebrazos que flotan sobre una flama; guanteletes de dedos en punta ─────────────
B, caja, X, Y, Z = lienzo(7, 12, -8, 22, 32, 9, 9)
flama(caja, [(12, 22, -2, 16, 26, 2), (13, 26, -1, 15, 27, 1)])     # donde iría el codo sólo hay fuego
bra = caja(11, 16, -3, 17, 23, 3)
cam = caja(10, 21, -4, 18, 24, 4, "plata", 1)                       # boca acampanada
cam.hundir("arriba", rect(cam.hoja("arriba"), 1, 1, 6, 6), 1)
i, _ = cam.donde("arriba", rect(cam.hoja("arriba"), 1, 1, 6, 6), -1)
B.m[i], B.t[i] = NUM["acero"], -1
flama(caja, [(12, 22, -2, 16, 26, 2), (13, 26, -1, 15, 27, 1)])
caja(12, 20, 4, 16, 26, 5), caja(13, 24, 5, 15, 29, 6, "plata", 1), caja(13, 28, 6, 15, 30, 7, "oroPalido")   # aleta del codo
bra.alzar("der", rect(bra.hoja("der"), 2, 3, 2, 4), 1, "oroPalido")
bra.junta("frente", [(0, 5), (5, 5)], -3, 1)
C.par("LowerArm", B)

G, caja, X, Y, Z = lienzo(8, 8, -7, 21, 23, 7, 11)
pal = caja(11, 12, -3, 17, 18, 3, "acero", 2)                       # mano
caja(10, 17, -4, 18, 21, 4)                                         # puño del guantelete
caja(11, 14, -4, 17, 17, -2), caja(17, 13, -3, 18, 18, 3)           # dorso
caja(17, 16, -3, 19, 18, 3, "oroPalido")                            # nudillos
for z in (-3, -1, 1):                                               # dedos en punta
    caja(11, 11, z, 17, 13, z + 1 + (z == 1), "plata", 1)
    caja(16, 10, z, 18, 12, z + 1, "plata", 2)
C.par("Hand", G)

# ───────────── piernas: quijote y rodillera, jirones de faldón; greba rota con fuego dentro; el pie ya es pura llama ─────────────
P, caja, X, Y, Z = lienzo(-3, 2, -9, 13, 24, 9, 13)
P.dentro = NUM["tela"]
caja(2, 11, -3, 7, 21, 3, "acero", 1)                               # muslo
caja(1, 13, -5, 8, 20, -3)                                          # quijote
rod = caja(1, 9, -6, 8, 14, -3, "plata", 1)                         # rodillera
P.bisel(rod.c, 1, "xy")
caja(3, 11, -7, 6, 13, -6, "oroPalido")
caja(0, 12, -4, 1, 14, -2, "plata", 1), caja(8, 12, -4, 9, 14, -2, "plata", 1)
r = np.random.default_rng(3)
for (x0, x1, z0, z1), largos in (((8, 9, -3, 5), (11, 14, 9, 13)), ((1, 9, 4, 5), (12, 15, 10, 13)), ((0, 1, -2, 4), (10, 13, 9))):   # jirones: afuera, atrás, adentro
    n = len(largos)
    for k, lg in enumerate(largos):
        if x1 - x0 == 1:
            a, b = z0 + (z1 - z0) * k // n, z0 + (z1 - z0) * (k + 1) // n
            caja(x0, 20 - lg, a, x1, 20, b, "tela", int(r.integers(-1, 2)))
        else:
            a, b = x0 + (x1 - x0) * k // n, x0 + (x1 - x0) * (k + 1) // n
            caja(a, 20 - lg, z0, b, 20, z1, "tela", int(r.integers(-1, 2)))
C.par("UpperLeg", P)

Q, caja, X, Y, Z = lienzo(-2, 0, -8, 12, 16, 8, 15)
gre = caja(2, 5, -5, 7, 12, -2)                                     # greba: sólo queda el frente, mordido
caja(1, 9, -4, 2, 12, 0, "plata", 1), caja(7, 7, -4, 8, 12, 1, "plata", 1)
caja(2, 5, -5, 4, 7, -2, None), caja(6, 5, -5, 7, 6, -2, None), caja(4, 5, -5, 5, 6, -2, None)
gre.alzar("frente", rect(gre.hoja("frente"), 2, 0, 1, 6), 1, "oroPalido")
gre.grieta("frente", 4, 2, -.3, 1, 4, 2, -3, 0)
flama(caja, [(3, 6, -2, 6, 11, 1), (3, 4, -1, 6, 6, 1), (2, 8, 0, 3, 10, 1), (6, 7, 1, 7, 9, 2)])
C.par("LowerLeg", Q)

F, caja, X, Y, Z = lienzo(0, 0, -5, 10, 8, 5, 17)
flama(caja, [(3, 3, -2, 6, 6, 1), (3, 1, -1, 5, 3, 1), (4, 0, -1, 5, 1, 0), (6, 3, 0, 7, 5, 1), (2, 4, -1, 3, 5, 0)])
C.par("Foot", F)

# ───────────── espada: cristal de hielo larguísimo, con vena de luz y guarda de plata ─────────────
gy = 18.5 - .15 * 19                                                # por donde pasa el mango (15.65)
W = Lienzo(5, 18, 60, (11.5, gy - 9, -48), semilla=19)              # x local 1…4 = 12.5…15.5; y local 9 = el mango; z local = z + 48
caja = lambda a, b, c, d, e, f, mat="hielo", tono=0: W.caja(a, b, c + 48, d, e, f + 48, mat, tono)
caja(1, 8, -3, 4, 10, 6, "acero", 2)                                # mango
caja(1, 8, 0, 4, 10, 1, "oroPalido"), caja(1, 8, 3, 4, 10, 4, "oroPalido")
caja(1, 7, 6, 4, 11, 8, "plata"), caja(1, 8, 8, 4, 10, 9, "oroPalido")            # pomo
caja(0, 3, -6, 5, 15, -3, "plata")                                  # guarda: gavilanes que se doblan hacia la hoja
caja(0, 2, -8, 5, 5, -5, "plata", 1), caja(0, 13, -8, 5, 16, -5, "plata", 1)
caja(1, 1, -9, 4, 3, -7, "oroPalido"), caja(1, 15, -9, 4, 17, -7, "oroPalido")
caja(0, 8, -6, 5, 10, -3, "oroPalido")
hoj = caja(1, 6, -26, 4, 12, -6)                                    # hoja: se adelgaza en escalones
caja(1, 7, -36, 4, 11, -26), caja(1, 8, -41, 4, 11, -36), caja(1, 8, -43, 4, 10, -41), caja(1, 9, -44, 4, 10, -43)
caja(1, 12, -14, 4, 14, -7), caja(1, 12, -19, 4, 13, -14), caja(1, 4, -11, 4, 6, -6), caja(2, 11, -31, 3, 12, -27)   # cristales que le crecen junto a la guarda
caja(1, 13, -10, 4, 15, -8, None)
x, y, z = np.indices(W.m.shape)
faceta = ((y * 2 + z) // 7) % 3                                     # facetas: franjas al sesgo, claras y oscuras
W.t[(W.m == NUM["hielo"])] += (faceta[W.m == NUM["hielo"]] - 1) * 1.2
for l in ("der", "izq"):
    M = hoja(60, 18)
    for a, b in ((7, 16), (18, 24), (26, 30), (32, 34)):
        rect(M, a if l == "izq" else 60 - b, 8, b - a, 1)
    cara = Caras(W, (1, 0, 0, 4, 18, 60))
    cara.grabar(l, M, "llama", 1, ("hielo",))
C.arma(W)

# ───────────── capa raída en dos tramos ─────────────
K1, caja, X, Y, Z = lienzo(-14, 20, 5, 14, 41, 11, 21, "tela")
for k, x in enumerate(range(-11, 11, 2)):
    caja(x, 24, 7 + (k // 2 % 2), x + 2, 37, 8 + (k // 2 % 2), "tela", (k // 2 % 2) - (k % 5 == 0))
caja(-11, 35, 6, 11, 38, 8, "tela", 1)
caja(-11, 36, 5, -7, 39, 8, "oroPalido"), caja(7, 36, 5, 11, 39, 8, "oroPalido")       # broches
caja(-4, 27, 7, -2, 30, 9, None), caja(9, 24, 7, 11, 28, 9, None)   # agujeros
for z in (8, 9):                                                    # bordado desteñido: un rombo (lo que queda de su estandarte)
    cap = Caras(K1, (3, 4, z - 5 - 1, 25, 17, z - 5))
    M = rombo(cap.hoja("atras"), 11, 6, 5, 1.4)
    rect(M, 10, 5, 2, 2)
    cap.tono("atras", M, 2.6, 0)
C.extra("Capa1", "UpperTorso", (0, 37, 7), K1, cuelga=dict(punta=(0, -13, 1), tope=50, dura=60, atras=True))
K2, caja, X, Y, Z = lienzo(-16, 0, 5, 16, 28, 12, 23, "tela")
for k, (x, lg) in enumerate(zip(range(-13, 13, 2), (21, 16, 12, 18, 14, 9, 17, 20, 13, 15, 10, 19, 22))):
    q = (k + 1) // 2 % 2
    caja(x, 25 - lg, 7 + q, x + 2, 25, 8 + q, "tela", q - (k % 4 == 0))
    caja(x, 25 - lg, 7 + q, x + 1, 27 - lg, 8 + q, "tela", 2)       # hilachas claras en la punta
caja(-12, 23, 7, 12, 25, 9, "tela", 1)
caja(3, 13, 6, 5, 19, 10, None), caja(-9, 15, 6, -7, 18, 10, None)
C.extra("Capa2", "Capa1", (0, 25, 8), K2, cuelga=dict(punta=(0, -19, 1.5), tope=55, dura=42, atras=True))

K3, caja, X, Y, Z = lienzo(-6, 2, -11, 6, 22, -5, 25, "tela")           # jirón del faldón, entre las piernas
for k, (x, lg) in enumerate(zip(range(-3, 3, 2), (11, 15, 8))):
    caja(x, 19 - lg, -8, x + 2, 19, -7, "tela", k % 2)
    caja(x, 19 - lg, -8, x + 1, 21 - lg, -7, "tela", 2)
caja(-3, 17, -9, 3, 19, -7, "tela", 1)
caja(-1, 13, -9, 1, 16, -8, "oroPalido", -1)
C.extra("Faldon", "LowerTorso", (0, 19, -7), K3, cuelga=dict(punta=(0, -14, 0), tope=50, dura=50))

if __name__ == "__main__":
    C.exportar("sal")
