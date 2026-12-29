"""CAZADOR: el viejo cazador de reliquias, el vecino que da las misiones. Ya venció a todos los jefes y ahora enseña.
Una idea y un color: capa con capucha turquesa oscuro (jade) de orilla dorada; nadie más en el refugio usa ese color. Barba plateada corta y cuadrada
partida en dos trencitas, cejas pobladas, cicatriz en la ceja, sonrisa de lado. A la espalda, una espada-reliquia enorme envuelta en tiras de tela
(asoma sobre su hombro derecho; guarda dispareja en V). En el cinturón, tres trofeos: cubito de piedra con núcleo turquesa (Guardián),
pluma roja anaranjada (Fénix) y escama verde jade (Dragón). Manos libres: platica con ellas.
    ../blender/venv/bin/python cazador.py [vistas|fotos|oficio|fila|lejos]
"""
from vecinos_base import *
from vecinos_base import _fotos

PIEL = "pielTrigo"
material("jade", Material(["#04262B", "#07343A", "#0B454B", "#10585D", "#166C70", "#1F8284", "#2E9A98", "#48B4AE", "#6CCCC2"], base=3, ruido=.3, filo=.9))
material("oroC", Material(["#5A3606", "#84540A", "#AE7610", "#D29A18", "#ECB92A", "#F8D24E", "#FFE78A"], base=4, metal=.25, rugoso=.5, ruido=.3, filo=1.1))
material("plata", Material(["#5C6474", "#7A8292", "#98A0AE", "#B4BBC6", "#CBD0D9", "#DEE2E8", "#EEF1F5"], base=3, ruido=.3, filo=.8))
material("tunica", Material(["#4A4032", "#655846", "#80725A", "#9A8C70", "#B2A486", "#C4B798", "#D2C6A8"], base=4, ruido=.3, filo=.8))
material("cueroZ", Material(["#1A0F0A", "#2A1810", "#3E2416", "#54321E", "#6C4328", "#855634", "#9E6C44"], base=3, ruido=.45, filo=1.0))
material("pantalon", Material(["#1E1612", "#2C211A", "#3C2E24", "#4E3D30", "#614D3D", "#75604C"], base=3, ruido=.4, filo=.8))
material("venda", Material(["#4E4636", "#6A604A", "#877B60", "#A39678", "#BBAF90", "#CEC3A4", "#DCD3B6"], base=4, ruido=.4, filo=.9))
material("hojaR", Material(["#22303A", "#34485A", "#4A6478", "#648296", "#84A2B2", "#A8C2CC", "#CCE0E4"], base=3, metal=.3, rugoso=.4, ruido=.3, filo=1.2))
material("piedraT", Material(["#3A332C", "#514838", "#6A5F4A", "#84775C", "#9C8E70", "#B2A484"], base=3, ruido=.6, filo=1.0))
material("plumaF", Material(["#7A1408", "#A8200A", "#D2360E", "#F05A14", "#FF8420", "#FFB040", "#FFD870"], base=3, ruido=.15, filo=.5))
material("escama", Material(["#0A3A1C", "#125228", "#1C6E36", "#2A8C46", "#40AA5A", "#62C676", "#90DE98"], base=3, metal=.2, rugoso=.4, ruido=.2, filo=1.0))
material("cicatriz", Material(["#E29488", "#F4B4A8", "#FFD2C8"], base=1, ruido=0, filo=0))

C = Cuerpo("Cazador", **puntos(cadera=18, cuello=34, hombro=(10, 31), brazo=(7, 6.5), rodilla=10, pierna=5, codo_x=3.5))
C.alto = 6.3


def forma(L, fn, mat, tono=0):
    """Llena donde fn(x, y, z) es verdad, con x, y, z en medidas del modelo (centros de cubito)."""
    x, y, z = L.rejilla(1)
    o = L.origen
    return L.forma(fn(x + o[0], y + o[1], z + o[2]), mat, tono)


# ───────────── CABEZA: capucha ancha y abierta, flequillo y barba de plata ─────────────
H = Lienzo(34, 36, 36, (-17, 24, -17), semilla=201)
H.dentro = NUM["jade"]
# la capucha: cascarón ancho de copa redonda, con piquito caído atrás; cae sobre los hombros
cp = caja(H, -11, 36, -7, 11, 52, 10, "jade"); H.bisel(cp.c, 3)
dm = caja(H, -8, 51, -6, 8, 54, 7, "jade", 1); H.bisel(dm.c, 1)
caja(H, -5, 54, -4, 5, 55, 5, "jade", 1)
fl = caja(H, -12, 32, -6, 12, 38, 10, "jade", -1); H.bisel(fl.c, 1, "y")      # el vuelo sobre los hombros
caja(H, -5, 32, -6, 5, 38, -3, None)                                           # abierta bajo la barbilla
caja(H, -4, 45, 10, 4, 51, 12, "jade", -1); caja(H, -2, 44, 12, 2, 48, 14, "jade", -2)
caja(H, -1, 42, 13, 1, 44, 15, "oroC")                                         # el piquito con su borlita de oro
for x in (-7, -3, 2, 6):                                                       # pliegues
    tono(H, x, 39, 9, x + 1, 50, 10, -2)
for z in (-2, 3, 7):
    tono(H, 10, 39, z, 11, 50, z + 1, -2); tono(H, -11, 39, z, -10, 50, z + 1, -2)
# la cabeza
caja(H, -3, 31, -3, 3, 35, 3, PIEL, -2)
hd = caja(H, -9, 33, -8, 9, 50, 8, PIEL)
H.bisel(hd.c, 1, "y")
# la orilla de la capucha: arco ancho alrededor de la cara (no un marco cuadrado), con el filo dorado en relieve
ARCO = {34: 8, 35: 8, 47: 7, 48: 7, 49: 5}                                     # renglón → dónde empieza la orilla (del centro hacia afuera); lo demás, 9
for y in range(34, 54):
    x0 = 0 if y >= 50 else ARCO.get(y, 9)
    x1 = {53: 7, 52: 9, 51: 10, 50: 11}.get(y, 12 if y >= 36 else 11)
    if x0:
        par(H, x0, y, -9, x1, y + 1, -6, "jade", 1)
    else:
        caja(H, -x1, y, -9, x1, y + 1, -6, "jade", 1)
    if y < 50:
        par(H, x0, y, -10, x0 + 2, y + 1, -9, "oroC", -1 if y < 36 else 0)
caja(H, -7, 50, -10, 7, 52, -9, "oroC"); tono(H, -7, 50, -10, 7, 51, -9, -1)
par(H, 5, 49, -10, 8, 50, -9, "oroC")
# pelo de plata: flequillo en picos (deja ver la frente y la cicatriz)
for x0, x1, y in ((-9, -7, 46), (-7, -4, 47), (-4, -1, 48), (-1, 2, 49), (2, 3, 48), (6, 9, 47)):
    caja(H, x0, y, -9, x1, 50, -8, "plata", 2 if (x0 + 9) % 2 else 3)
caja(H, -9, 48, -8, 9, 50, 0, "plata")
# la cara
cara(H, -8, PIEL, 39, sep=2, ojo=(2, 3), ceja=None, boca=None, chapas=True, nariz=False)
nz = caja(H, -1, 37, -10, 1, 40, -8, PIEL, 1); tono(H, -1, 37, -10, 1, 38, -8, -1)    # nariz
par(H, 1, 44, -9, 6, 46, -8, "plata", -3)                                             # cejas pobladas, en relieve; suben por fuera (alegres)
par(H, 5, 45, -9, 8, 47, -8, "plata", -3)
pinta(H, 4, 47, -8, 5, 49, -7, "cicatriz")
for (x, y) in ((4, 46), (4, 45), (3, 45), (3, 44)):                                   # la cicatriz que le cruza la ceja derecha
    caja(H, x, y, -9, x + 1, y + 1, -8, None)
    pinta(H, x, y, -8, x + 1, y + 1, -7, "cicatriz")
pinta(H, 3, 37, -8, 4, 39, -7, "cicatriz"); pinta(H, 4, 36, -8, 5, 37, -7, "cicatriz")
# barba corta y cuadrada, partida en dos trencitas con su anillo
jb = caja(H, -8, 30, -10, 8, 35, -6, "plata"); H.bisel(jb.c, 1, "y")
par(H, 7, 35, -9, 9, 39, -6, "plata", -1)
caja(H, -1, 28, -10, 1, 31, -6, None)                                          # la partidura
par(H, 2, 27, -10, 6, 30, -7, "plata", -1)
par(H, 2, 28, -10, 6, 29, -7, "oroC")
par(H, 3, 26, -10, 5, 27, -7, "plata", 1)
for x in (-6, -3, 3, 6):
    tono(H, x, 30, -10, x + 1, 34, -9, -2)
par(H, 1, 35, -10, 6, 37, -8, "plata", 2); par(H, 5, 34, -10, 8, 36, -8, "plata", 2)  # bigote
caja(H, -3, 33, -10, 3, 35, -9, None)                                          # la boca se abre paso en la barba
caja(H, -3, 33, -9, 3, 35, -8, "bocaV", -1); caja(H, -1, 34, -9, 2, 35, -8, "ojoBlanco")
caja(H, -4, 34, -10, -3, 36, -9, None); caja(H, -4, 34, -9, -3, 36, -8, "bocaV", -1)  # sonrisa de lado (sube de su lado izquierdo)
C.parte("Head", H)

# ───────────── PECHO: túnica crema, tahalí y la esclavina turquesa ─────────────
T = Lienzo(30, 26, 26, (-15, 14, -12), semilla=202)
T.dentro = NUM["tunica"]
pe = caja(T, -8, 19, -5, 8, 34, 5, "tunica"); T.bisel(pe.c, 1, "y")
caja(T, -4, 34, -4, 4, 36, 4, PIEL, -1)
for k in range(15):                                                            # tahalí de cuero: de su hombro derecho a la cadera izquierda
    x = 7 - k
    y = 33 - k
    caja(T, x - 2, y, -6, x + 1, y + 1, -5, "cueroZ", -1 if k % 4 == 0 else 0)
# esclavina: la capa sobre los hombros, abierta al frente, con orilla dorada
es = caja(T, -11, 29, -7, 11, 36, 7, "jade"); T.bisel(es.c, 1)
caja(T, -3, 29, -7, 3, 36, -5, None)
caja(T, -4, 31, -7, 4, 36, -5, None)
for s in (1, -1):
    a, b = sorted((s * 4, s * 9))
    caja(T, a, 22, -7, b, 30, -5, "jade")                                      # caídas del frente
    a, b = sorted((s * 3, s * 4))
    caja(T, a, 22, -7, b, 31, -5, "oroC")                                      # su filo
    a, b = sorted((s * 3, s * 9))
    caja(T, a, 21, -7, b, 22, -5, "oroC", -1)
    a, b = sorted((s * 7, s * 8))
    tono(T, a, 22, -7, b, 29, -6, -2)
caja(T, -11, 26, 5, 11, 30, 7, "jade", -1)                                     # atrás, de donde cuelga la capa
caja(T, -8, 23, -8, -5, 27, -7, "oroC"); caja(T, -7, 24, -9, -6, 26, -8, "turq")     # broche del gremio
caja(T, 5, 29, 7, 11, 33, 10, "cueroZ", -1)                                     # la correa que sujeta la espada
C.parte("UpperTorso", T)

# ───────────── LA ESPADA-RELIQUIA: enorme, envuelta en tiras de tela; va fija a la espalda, inclinada ─────────────
GX, GY, GZ = 16, 44, 11                                                        # el centro de la guarda (ahí gira)
S = Lienzo(28, 66, 8, (GX - 13, GY - 44, GZ - 2), semilla=212)
S.dentro = NUM["hojaR"]


def e(x0, y0, x1, y1, mat, d=0, z0=0, z1=3):
    return caja(S, GX + x0, GY + y0, GZ + z0, GX + x1, GY + y1, GZ + z1, mat, d)


e(-4, -37, 5, 0, "hojaR")
e(-3, -39, 4, -37, "hojaR", 1); e(-2, -41, 3, -39, "hojaR", 1); e(0, -42, 1, -41, "hojaR", 2)   # la punta
e(-4, -37, -3, 0, "hojaR", 2); e(4, -37, 5, 0, "hojaR", 2)                     # los filos
for i, y in enumerate(range(-35, -3, 4)):                                      # las tiras: cada una sube un poco al cruzar
    if i == 4:
        continue                                                               # aquí se soltó una y se ve la hoja
    d = (0, -2, 1)[i % 3]
    e(-5, y, 0, y + 4, "venda", d, -1, 4); e(0, y + 2, 6, y + 6, "venda", d, -1, 4)
    e(-5, y, 0, y + 1, "venda", d - 2, -1, 4); e(0, y + 2, 6, y + 3, "venda", d - 2, -1, 4)
e(5, -9, 7, -6, "venda", -1, 0, 3); e(6, -13, 7, -9, "venda", 1, 1, 2)         # el nudo y su punta suelta
e(-2, -18, 3, -16, "jade", 3, -1, 0)                                           # un brillo jade grabado en la hoja, donde se soltó la tira
# la guarda: una V dispareja (un brazo largo a 45°, el otro apenas un muñón), gruesa para que se lea de lejos
e(-3, 0, 4, 4, "oroC", 0, -1, 4)
for i in range(3):
    e(3 + 2 * i, 1 + 2 * i, 7 + 2 * i, 5 + 2 * i, "oroC", 0 if i % 2 else 1, -1, 4)
e(9, 7, 12, 10, "oroC", 2, -1, 4)
e(-6, 1, -2, 5, "oroC", -1, -1, 4); e(-7, 4, -4, 6, "oroC", 0, -1, 4)
e(-1, 0, 2, 2, "jade", 2, -2, 5)                                               # piedra jade al centro
for y in range(4, 13):                                                         # el puño encintado, gordo
    e(-1, y, 3, y + 1, "cueroZ", 2 if y % 3 == 0 else 0, -1, 3)
pm = e(-3, 13, 5, 18, "oroC", -1, -2, 4); S.bisel(pm.c, 1)
e(0, 14, 2, 17, "jade", 2, -3, 5)
C.extra("Espada", "UpperTorso", (GX, GY, GZ), S, giro=(0, 0, -35))

# ───────────── CADERA: faldón de la túnica, cinturón y los tres trofeos ─────────────
B = Lienzo(30, 20, 26, (-15, 6, -13), semilla=203)
B.dentro = NUM["pantalon"]
caja(B, -8, 14, -5, 8, 23, 5, "pantalon")
fa = caja(B, -9, 12, -6, 9, 22, 6, "tunica"); B.bisel(fa.c, 1, "y")
caja(B, -1, 12, -6, 1, 15, -5, None)                                           # abertura del faldón
tono(B, -9, 12, -6, 9, 13, 6, -2)
cn = caja(B, -10, 17, -7, 10, 20, 7, "cueroZ", -1)                               # cinturón
tono(B, -10, 17, -7, 10, 18, 7, -1)
caja(B, 1, 17, -8, 3, 20, -7, "oroC")
# trofeo del Guardián: cubito de piedra con núcleo turquesa (a su derecha)
caja(B, 6, 17, -8, 7, 18, -7, "cueroZ")
gc = caja(B, 4, 13, -9, 8, 17, -6, "piedraT"); caja(B, 5, 14, -10, 7, 16, -9, "turq")
caja(B, 4, 16, -9, 5, 17, -8, "piedraT", 2); caja(B, 7, 13, -9, 8, 14, -8, "piedraT", -2)
# trofeo del Fénix: pluma roja anaranjada, curvada (al centro)
caja(B, -1, 17, -8, 0, 18, -7, "cueroZ")
for (y, x0, x1, d) in ((16, -1, 0, -1), (15, -2, 1, 0), (14, -2, 1, 1), (13, -2, 1, 2), (12, -1, 2, 3), (11, 0, 2, 3), (10, 1, 2, 3)):
    caja(B, x0, y, -8, x1, y + 1, -7, "plumaF", d)
# trofeo del Dragón: escama verde jade (a su izquierda)
caja(B, -6, 17, -8, -5, 18, -7, "cueroZ")
caja(B, -8, 13, -8, -4, 17, -7, "escama"); caja(B, -7, 12, -8, -5, 13, -7, "escama", -2)
pinta(B, -8, 16, -8, -4, 17, -7, "escama", 2); pinta(B, -8, 13, -8, -7, 14, -7, "escama", -2); pinta(B, -5, 13, -8, -4, 14, -7, "escama", -2)
pinta(B, -7, 14, -8, -5, 15, -7, "escama", 2)
C.parte("LowerTorso", B)

# ───────────── BRAZOS: la capa cae sobre el hombro, manga crema, brazal de cuero ─────────────
A, G, N = brazo(C, "tunica", "cueroZ", PIEL, g=3, gm=4, sem=204)
hm = caja(A, 10, 27, -5, 18, 34, 5, "jade"); A.bisel(hm.c, 1)
caja(A, 10, 27, -5, 18, 28, 5, "oroC")
caja(A, 10, 26, -4, 17, 27, 4, "tunica", -2)
caja(G, 10, 18, -4, 18, 23, 4, "cueroZ", 1); caja(G, 10, 22, -4, 18, 23, 4, "cueroZ", -1)      # brazal
caja(G, 17, 19, -1, 19, 21, 1, "oroC", -1)
caja(G, 11, 16, -3, 17, 18, 3, "tunica", -1)
C.par("UpperArm", A); C.par("LowerArm", G); C.par("Hand", N)

# ───────────── PIERNAS: pantalón pardo, botas altas con vuelta ─────────────
P, Q, F = pierna(C, "pantalon", "cueroZ", "cueroZ", g=4, gz=4, largo_pie=9, sem=207)
caja(P, 8, 12, -4, 9, 20, 4, None)                                             # bajo el faldón el muslo es más angosto (no pelea con su orilla)
caja(Q, 1, 8, -5, 10, 11, 5, "cueroZ", 2)                                      # la vuelta de la bota
caja(Q, 1, 8, -5, 10, 9, 5, "cueroZ", -1)
caja(Q, 9, 4, -2, 10, 7, 1, "oroC", -1)                                        # hebilla
caja(F, 1, 2, -9, 10, 3, -6, "cueroZ", 2)
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── LA CAPA (cuelga atrás, en dos tramos) ─────────────
K1 = Lienzo(30, 16, 8, (-15, 16, 4), semilla=210)
K1.dentro = NUM["jade"]
caja(K1, -11, 19, 6, 11, 29, 8, "jade")
for x in (-8, -3, 3, 8):
    tono(K1, x, 19, 7, x + 1, 29, 8, -2)
C.extra("Capa", "UpperTorso", (0, 28, 7), K1, cuelga=dict(punta=(0, -9, 0), tope=22, dura=90, atras=True))
K2 = Lienzo(30, 18, 8, (-15, 4, 4), semilla=211)
K2.dentro = NUM["jade"]
caja(K2, -12, 7, 6, 12, 20, 8, "jade")
caja(K2, -12, 7, 6, 12, 9, 8, "oroC")
for x in (-8, -3, 3, 8):
    tono(K2, x, 9, 7, x + 1, 20, 8, -2)
for x, h in ((-12, 2), (-5, 1), (-4, 3), (6, 2), (11, 1)):                     # mordidas de tantos viajes
    caja(K2, x, 7, 6, x + 1, 7 + h, 8, None)
C.extra("Capa2", "Capa", (0, 20, 7), K2, cuelga=dict(punta=(0, -13, 0), tope=30, dura=70, atras=True))


def _motor(poner=True):
    """El motor del simulador ahora pide la tabla PERMISOS (se la pone simular.py) y mueve.py no se la pasa: se la pego aquí, en una copia temporal."""
    import shutil
    import mueve as MV
    if not poner:
        if MV.REPO.endswith("caz_repo"):
            shutil.rmtree(MV.REPO)
        return
    sim = MV.REPO + "/herramientas/simulador/"
    motor = open(sim + "motor.luau").read()
    if "PERMISOS" in motor and os.path.exists(sim + "permisos.luau"):
        d = os.path.join(AQUI, "caz_repo", "herramientas", "simulador")
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "motor.luau"), "w").write("local PERMISOS = (function()\n" + open(sim + "permisos.luau").read() + "\nend)()\n" + motor)
        MV.REPO = os.path.join(AQUI, "caz_repo")


def oficio_hoja():
    """Las cuatro animaciones de verdad: reposo, platicar, llamar, asentir (4 momentos de cada una)."""
    import oficio as OF
    import mueve as MV
    from PIL import Image
    _motor()
    fs = []
    for m in ("reposo", "platicar", "llamar", "asentir"):
        E = OF.vecinos([("Cazador", 0, 0, m)], [("espera", 3.2)])
        s = f"sal/caz_{m}.jpg"
        OF.hoja(E, s, momentos=[.4, 1.1, 1.8, 2.5], columnas=4, tam=(330, 380), vista=(28, 8), partes=1, zoom=.8)
        fs.append(Image.open(s))
    from PIL import ImageDraw, ImageFont
    h = Image.new("RGB", (fs[0].width, sum(f.height for f in fs)))
    y = 0
    for f, m in zip(fs, ("REPOSO", "PLATICAR", "LLAMAR", "ASENTIR")):
        h.paste(f, (0, y))
        ImageDraw.Draw(h).text((70, y + 4), m, fill="#FFE27A", font=ImageFont.load_default(18), stroke_width=2, stroke_fill="#000")
        y += f.height
    h.save("sal/Cazador_oficio.jpg", quality=90)
    for m in ("reposo", "platicar", "llamar", "asentir"):
        os.remove(f"sal/caz_{m}.jpg")
    _motor(False)


def fila():
    FO = _fotos()
    quien = ("Herrera", "Abuelo", "Cazador", "Jugador")
    paso = 7.5
    cosas = [dict(modelo=v, en=[-i * paso, 0, 0], pose={}) for i, v in enumerate(quien)]
    cx = -(len(quien) - 1) * paso / 2
    FO.tomar([dict(n="Cazador_fila", ancho=1800, alto=640, fov=10, camara=[cx - 4, 11, -85], mira=[cx, 3.4, 0], cosas=cosas,
                   extra=[dict(g="caja", t=[60, .4, 14], en=[cx, -.2, 0], c="#3A4258")], fondo="#2A3350", luz=dict(desde=[-12, 22, -20], radio=9), brillo=.3, brilloU=.88)], "caz_r")
    os.remove(os.path.join(AQUI, "sal", "caz_r.json"))


def lejos():
    """Silueta en negro a 50 studs y de frente a 30 studs, en chiquito, como en un celular; junto al Abuelo para no confundirlos."""
    FO = _fotos()
    from PIL import Image
    cosas = [dict(modelo="Cazador", en=[0, 0, 0], pose={}), dict(modelo="Abuelo", en=[-8, 0, 0], pose={})]
    com = dict(cosas=cosas, extra=[], fondo="#C8D0DC", luz=dict(desde=[-12, 22, -20], radio=9), brillo=.3, brilloU=.88)
    FO.tomar([dict(n="caz_l30", ancho=480, alto=270, fov=55, camara=[-4, 5, -30], mira=[-4, 3, 0], **com),
              dict(n="caz_l50", ancho=480, alto=270, fov=55, camara=[-4, 5, -50], mira=[-4, 3, 0], **com),
              dict(n="caz_l50b", ancho=480, alto=270, fov=55, camara=[-34, 5, -38], mira=[-4, 3, 0], **com)], "caz_r")
    os.remove(os.path.join(AQUI, "sal", "caz_r.json"))
    R = []
    for n, caja_ in (("caz_l30", (130, 80, 340, 180)), ("caz_l50", (170, 100, 310, 170)), ("caz_l50b", (170, 100, 310, 170))):
        b = Image.open(f"sal/{n}.png").convert("RGB").crop(caja_)
        d = np.abs(np.array(b).astype(int) - np.array((0xC8, 0xD0, 0xDC))).sum(2) > 24
        sil = Image.fromarray(np.where(d[..., None], 0, np.array((0xC8, 0xD0, 0xDC))).astype(np.uint8))
        R.append((b, sil))
        os.remove(f"sal/{n}.png")
    out = Image.new("RGB", (1260, 400), "#C8D0DC")                              # arriba: tamaño real de celular (30, 50 y 50 de lado); abajo: la de 30 al triple
    x = 0
    for b, sil in R:
        out.paste(b, (x, 0)); out.paste(sil, (x + b.width, 0))
        x += b.width * 2
    out.paste(R[0][0].resize((630, 300), Image.NEAREST), (0, 100)); out.paste(R[0][1].resize((630, 300), Image.NEAREST), (630, 100))
    out.save("sal/caz_lejos.png")


if __name__ == "__main__":
    pose = {}
    brazos(pose, hombro=(-15, 0, 14), codo=(-35, 0, 0))                         # platica: una mano abierta, la otra arriba
    brazos(pose, hombro=(-55, 0, -12), codo=(-55, 0, 0), lado="Left")
    final(C, "Cazador", pose, camara=(6.5, 5.0, -14), mira=(.4, 3.6, 0))
    if "oficio" in sys.argv:
        oficio_hoja()
    if "fila" in sys.argv:
        fila()
    if "lejos" in sys.argv:
        lejos()
