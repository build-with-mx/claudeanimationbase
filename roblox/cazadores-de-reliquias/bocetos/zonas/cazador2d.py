# El cazador chiquito, de espaldas, pintado a mano cuadrito por cuadrito: pelo claro en picos, bufanda roja al viento,
# hombreras de piedra y la espada de fuego baja e inclinada. Es el mismo en las cuatro postales; cambia la luz.
import numpy as np
FILAS = [
    "..........W...W...............",
    "......W..oHo.oHo..W...........",
    "......Ho.oHHoHHo.oH...........",
    ".....oHHoHHHHHHHoHHo..........",
    "....ooHHHHHWHHHHHHHoo.........",
    "...oHHHHWHHHHHHhHHHHHo........",
    "....ohHHHHHHHhHHHHHho.........",
    "....ohHHHhHHHHHHhHHho.........",
    "....ojhHHHHHhHHHHHhjo.........",
    ".....ojhhHHHHHHHhhjo..........",
    ".....oojjhhhhhhhjjooooo.......",
    "....ooeRRRRRRRRRRReeRRRoo.....",
    "...oSSorRRRRRRRRRroSSeRRRooo..",
    "..oSSSsorrrrrrrrrosSSSorRRReo.",
    "..oSssSoTTTyTTTTTToSssSoorrRRo",
    "..osssooTTyTTTLTTTooSsso..oorro",
    "..oTTooTTTyTTLTTTTToTTo.....oo",
    "..oTToTTTTyTLTTTTTToTTo.......",
    "..oTToTTTTyLTTTTTTToTTo.......",
    "..oGGotTTTLTTTTTTtoGGo........",
    "..oGGoLLLLLLGGLLLLLoGGo.......",
    "..oPPolLLLLLGGLLLLloPPon......",
    "...oootttttooottttto.obBn.....",
    ".....otTTTto.otTTTto..obBn....",
    ".....otTTTto.otTTTto...obBn...",
    ".....otTTto...otTTto....obBn..",
    ".....otTTto...otTTto.....obBn.",
    ".....oLLLlo...oLLLlo......obn.",
    "....oLLLLlo...oLLLLlo......oo.",
    "....ooooooo...ooooooo.........",
]
PAL = dict(o=(34, 22, 48), H=(222, 230, 250), h=(172, 186, 226), j=(128, 140, 194), W=(255, 255, 255), R=(214, 40, 52), r=(160, 22, 46), e=(246, 84, 70),
           T=(44, 48, 96), t=(30, 32, 66), y=(64, 72, 128), S=(176, 148, 112), s=(132, 106, 82), G=(250, 190, 62), P=(232, 170, 124), L=(118, 70, 44), l=(80, 46, 36),
           B=(255, 240, 160), b=(255, 150, 30), n=(214, 70, 20))
BRILLA = 'Bb'
def cazador(img, x, y, tinte=(1, 1, 1), filo=None, lado=-1, espejo=False, luz=None):
    """Lo pega con los pies en (x, y). `tinte` lo mete en la luz de la escena; `filo` pinta una orilla de luz del lado `lado` (-1 izquierda)."""
    f = [r[::-1] for r in FILAS] if espejo else FILAS; h = len(f); w = max(len(r) for r in f); x0, y0 = x - 10, y - h + 1; t = np.asarray(tinte, float)
    lleno = np.zeros((h, w), bool)
    for j, r in enumerate(f):
        for i, ch in enumerate(r): lleno[j, i] = ch != '.'
    for j, r in enumerate(f):
        for i, ch in enumerate(r):
            if ch == '.': continue
            c = np.asarray(PAL[ch], float) / 255
            if ch not in BRILLA: c = c * t
            if filo is not None and ch not in BRILLA + 'o':
                k = i + lado
                if 0 <= k < w and f[j][k] == 'o' if k < len(f[j]) else False: c = c + (np.asarray(filo, float) / 255 - c) * .8
            Y, X = y0 + j, x0 + i
            if 0 <= Y < img.shape[0] and 0 <= X < img.shape[1]:
                img[Y, X] = c
                if luz is not None and ch in BRILLA: luz[Y, X] = c
    return img
CANGREJO = [
    "......oo..........oo......",
    ".....oEEo........oEEo.....",
    ".....oeEo........oEeo.....",
    "..oo..oc..oooooo..co..oo..",
    ".oLLo.ocooKKKKKKooco.oLLo.",
    "oLCCLo.oKKKkKKkKKKo.oLCCLo",
    "oCCcCooKKKKkKKkKKKKooCcCCo",
    "oCc.oCoKkkkkkkkkkkKoCo.cCo",
    ".oo.oCCokKKKKKKKKkoCCo.oo.",
    "....oCCCoCCCCCCCCoCCCo....",
    ".....ooCCcCCCCCCcCCoo.....",
    "....oCooCCCCCCCCCCooCo....",
    "...oCo.oooCCCCCCooo.oCo...",
    "..oCo..oCo.oooo.oCo..oCo..",
    "..oo..oCo........oCo..oo..",
    "......oo..........oo......",
]
PALC = dict(o=(70, 28, 48), C=(236, 104, 70), c=(186, 62, 62), L=(255, 164, 110), K=(252, 222, 170), k=(216, 164, 124), E=(255, 255, 255), e=(30, 24, 40))
def cangrejo2d(img, x, y):
    """El cangrejo acorazado, con las patas en (x, y) y su sombra."""
    h = len(CANGREJO); w = len(CANGREJO[0])
    for i in range(3, w - 3): img[y + 1, x - w // 2 + i] = img[y + 1, x - w // 2 + i] * .72 + np.array([60, 130, 160]) / 255 * .2
    for j, r in enumerate(CANGREJO):
        for i, ch in enumerate(r):
            if ch != '.': img[y - h + 1 + j, x - w // 2 + i] = np.asarray(PALC[ch], float) / 255
    return img
def alacran2d(img, x, y, s=1.0, espejo=False, sol=-1):
    """Un alacran de perfil (mira a la derecha; `espejo` lo voltea), con las patas en (x, y). s = tamano. `sol` = de que lado le pega la luz (-1 izquierda)."""
    w, h = int(46 * s) + 6, int(34 * s) + 6; ox, oy = int(18 * s) + 3, h - 3 - int(9 * s)  # donde cae el (0, 0) del dibujo
    Y, X = np.mgrid[0:h, 0:w]; U = (X - ox + .5) / s; V = (Y - oy + .5) / s; t = np.zeros((h, w), int)  # 0 nada, 1 lejos, 2 cuerpo, 3 claro, 4 oro
    def elip(cx, cy, rx, ry, k): t[((U - cx) / rx) ** 2 + ((V - cy) / ry) ** 2 <= 1] = k
    def linea(p, q, g, k):
        p, q = np.array(p, float), np.array(q, float); d = q - p; L2 = d @ d; a = np.clip(((U - p[0]) * d[0] + (V - p[1]) * d[1]) / L2, 0, 1); t[np.hypot(U - p[0] - a * d[0], V - p[1] - a * d[1]) <= g] = k
    g = max(.75, .6 / s)
    linea((9, 0), (13, -6), 1.3, 1); linea((13, -6), (18, -9), 1.3, 1); elip(22, -10, 4.6, 3.3, 1); t[(U > 22) & (np.abs(V + 10) < (U - 22) * .6)] = 0  # pinza de atras, abierta
    for i, (cx, cy, r) in enumerate(((-10.5, .5, 3.0), (-14.5, -4, 2.8), (-15.5, -9.5, 2.6), (-13, -14.5, 2.5), (-8, -17.5, 2.4), (-3, -17, 2.2))): elip(cx, cy, r, r, 2); elip(cx - .7, cy - .8, r * .5, r * .5, 3)  # la cola, por segmentos
    t[(U >= -1.5) & (U <= 4.2) & (V >= -18.5 + (U + 1.5) * .3) & (V <= -15 + (U + 1.5) * 1.1) & (V <= -10.5)] = 4  # el aguijon
    for x0, pie in ((-6, -13), (-2, -7), (3, 8), (7, 14)):  # patas: salen, doblan y bajan
        rod = (x0 + (pie - x0) * .62, .5); linea((x0, 3), rod, g, 2); linea(rod, (pie, 9), g, 2)
    for cx, rx, ry in ((-7, 4.2, 3.0), (-2.5, 5, 3.6), (2.5, 5, 3.5), (7, 4.2, 3.2), (10.5, 3.2, 2.7)): elip(cx, 2, rx, ry, 2); elip(cx - .6, .6, rx * .55, ry * .4, 3)
    linea((11, 3), (16, 5), 1.5, 2); linea((16, 5), (20, 2.5), 1.5, 2); elip(25, 1.5, 5.2, 3.8, 2); elip(24, .2, 2.6, 1.3, 3); t[(U > 25) & (np.abs(V - 1.5) < (U - 25) * .6)] = 0  # pinza de adelante, abierta
    if espejo: t = t[:, ::-1]; ox = w - 1 - ox; sol = sol
    lleno = t > 0; P = np.pad(lleno, 1); borde = ~lleno & (P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:])
    luz = lleno & ~np.roll(P, (1, -sol), (0, 1))[1:-1, 1:-1]
    col = {1: (58, 28, 56), 2: (86, 42, 70), 3: (124, 62, 82), 4: (255, 206, 90)}
    for j in range(h):
        for i in range(w):
            Yp, Xp = y - (h - 3) + j, x - ox + i
            if not (0 <= Yp < img.shape[0] and 0 <= Xp < img.shape[1]): continue
            if borde[j, i]: img[Yp, Xp] = np.array((40, 16, 42)) / 255.
            elif lleno[j, i]: img[Yp, Xp] = np.array((255, 214, 110) if (luz[j, i] and t[j, i] > 1) else col[t[j, i]]) / 255.
    return img
def salamandra2d(img, x, y, s=1.0, luz=None):
    """Salamandra de brasa, de perfil y mirando a la izquierda, con las patas en (x, y): filo naranja arriba y brasas en el lomo."""
    w, h = int(72 * s) + 6, int(24 * s) + 6; ox, oy = int(28 * s) + 3, h - 3 - int(3 * s)
    Y, X = np.mgrid[0:h, 0:w]; U = (X - ox + .5) / s; V = (Y - oy + .5) / s; t = np.zeros((h, w), int)  # 1 lejos, 2 cuerpo, 3 panza clara, 4 brasa, 5 ojo
    def elip(cx, cy, rx, ry, k): t[((U - cx) / rx) ** 2 + ((V - cy) / ry) ** 2 <= 1] = k
    def linea(p, q, g, k):
        p, q = np.array(p, float), np.array(q, float); d = q - p; a = np.clip(((U - p[0]) * d[0] + (V - p[1]) * d[1]) / (d @ d), 0, 1); t[np.hypot(U - p[0] - a * d[0], V - p[1] - a * d[1]) <= g] = k
    linea((-7, -5), (-12, -1), 1.3, 1); linea((-12, -1), (-15, 2.4), 1.1, 1); linea((10, -5), (15, -2), 1.4, 1); linea((15, -2), (17, 2.4), 1.1, 1)  # patas del otro lado
    cola = [(12, -7, 4.6), (17, -6.4, 4.2), (22, -5.2, 3.7), (27, -3.6, 3.1), (31.5, -2.2, 2.5), (35.5, -2, 2.0), (39, -3.2, 1.6), (41.5, -5.5, 1.2), (42.5, -8, .9)]
    for cx, cy, r in cola: elip(cx, cy, r, r, 2)
    elip(0, -7.5, 14, 5.6, 2); elip(-1, -4.6, 10, 2.2, 3); elip(-15.5, -10, 6, 3.9, 2); elip(-21.5, -9.4, 4.6, 2.9, 2); t[(U < -19) & (U > -26.5) & (np.abs(V + 8.2) < .55)] = 1  # cuerpo, panza, cabeza y boca
    linea((-9, -5), (-13.5, -2.4), 1.6, 2); linea((-13.5, -2.4), (-17.5, 2.4), 1.2, 2); linea((7, -5), (11.5, -1.6), 1.8, 2); linea((11.5, -1.6), (9, 2.4), 1.2, 2)  # patas de este lado
    for u, v in ((-10, -9.4), (-4.5, -8.6), (1, -9.6), (6.5, -8.4), (12, -8), (18, -6.2), (24, -4.4)): t[(np.abs(U - u) < 1.4) & (np.abs(V - v) < 1.1)] = 4  # brasas en el lomo
    t[(np.abs(U + 19) < 1.1) & (np.abs(V + 11) < 1.0)] = 5
    lleno = t > 0; P = np.pad(lleno, 1); borde = ~lleno & (P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:]); filo = lleno & ~P[:-2, 1:-1]
    col = {1: (30, 16, 46), 2: (58, 34, 88), 3: (104, 56, 104), 4: (255, 204, 96), 5: (255, 236, 150)}
    for j in range(h):
        for i in range(w):
            Yp, Xp = y - (h - 3) + j, x - ox + i
            if not (0 <= Yp < img.shape[0] and 0 <= Xp < img.shape[1]) or not (borde[j, i] or lleno[j, i]): continue
            c_ = (16, 6, 28) if borde[j, i] else ((255, 140, 44) if (filo[j, i] and t[j, i] > 1) else col[t[j, i]])
            img[Yp, Xp] = np.array(c_) / 255.
            if luz is not None: luz[Yp, Xp] = np.array(c_) / 255. if c_[0] == 255 else 0
    return img
if __name__ == '__main__':
    from PIL import Image
    a = np.full((60, 190, 3), .5) * np.array([1.6, 1.1, .6]); cazador(a, 16, 52); cangrejo2d(a, 56, 50); alacran2d(a, 100, 52, 1.0); alacran2d(a, 150, 52, .6, True); b_ = np.full((40, 90, 3), .12); salamandra2d(b_, 40, 34); Image.fromarray((b_ * 255).astype(np.uint8)).resize((720, 320), Image.NEAREST).save('fotos/sal.png'); Image.fromarray((a * 255).astype(np.uint8)).resize((190 * 8, 60 * 8), Image.NEAREST).save('fotos/cazador.png')
