# Postal 4: el mar de islas, de dia. Lo enorme: una tortuga gigante que nada con una isla y ruinas en el lomo.
import sys
from motor import *
from cazador2d import cazador, cangrejo2d
PRUEBA = len(sys.argv) > 1
NX, NY, NZ = 400, 520, 150
ARENA, AGUA, CAPA, RIM, PIEL, PIEL2, OJO, PASTO, TIERRA, RUINA, TRONCO, HOJA, HOJA2, CANG, CANG2, BLANCO, SURCO, PASTO2, ESCAMA = range(1, 20)
WZ = 22  # la altura del mar
m = Mundo(NX, NY, NZ)
X, Y = np.mgrid[0:NX, 0:NY].astype(float)
n1 = ruido((NX, NY), 80, 3, 3)
orilla = (Y - 56) * .16 + (X - 168) * .115 + (n1 - .5) * 6  # cuanto se mete uno al mar
h = WZ + 4.5 - orilla * 1.0; h = np.where(orilla > 0, WZ + 4.5 - orilla ** 1.15 * .9, np.minimum(h, WZ + 7 + n1 * 3)); h = np.clip(h, WZ - 19, NZ - 1)
m.terreno(h, ARENA)
suelo = lambda x, y: h[int(np.clip(x, 0, NX - 1)), int(np.clip(y, 0, NY - 1))]
# --- la tortuga: nada hacia la izquierda y un poco hacia nosotros
Fh = np.array([-.86, -.51, 0.]); Fh /= np.linalg.norm(Fh); Lh = np.cross((0, 0, 1.), Fh); UP = np.array([0, 0, 1.]); EJ = [Fh, Lh, UP]
O = np.array([232., 304., WZ])
T = lambda u, v, w: O + Fh * u + Lh * v + UP * w
def loc(f, mat, radio=130): m.local(O, EJ, radio, f, mat)
def caja_l(u0, u1, v0, v1, w0, w1, mat): loc(lambda U, V, W: (U >= u0) & (U < u1) & (V >= v0) & (V < v1) & (W >= w0) & (W < w1), mat)
RU, RV, RW = 74, 60, 38
domo = lambda U, V, W: ((U / RU) ** 2 + (V / RV) ** 2 + (np.maximum(W, 0) / RW) ** 2 + (np.minimum(W, 0) / 14) ** 2 <= 1)
loc(domo, CAPA)
def placas(U, V, W):  # las juntas entre placa y placa
    a = np.arctan2(V / RV, U / RU) / (2 * math.pi); fila = np.floor((W + 6) / 11); return domo(U, V, W) & ((np.abs(((a * 9 + fila * .5) % 1) - .5) > .455) | (np.abs(((W + 6) / 11) % 1 - .5) > .44))
loc(placas, SURCO)
loc(lambda U, V, W: (np.abs(np.sqrt((U / RU) ** 2 + (V / RV) ** 2) - 1.0) * 62 < 4.5) & (np.abs(W - 1) < 3.2), RIM)  # la orilla del caparazon
ni = ruido((NX, NY), 30, 9, 3)
def isla(U, V, W):
    a = ((U + 8) / 50) ** 2 + (V / 42) ** 2 + ((W - 26) / 30) ** 2 <= 1; b = ((U - 34) / 26) ** 2 + ((V + 8) / 24) ** 2 + ((W - 22) / 22) ** 2 <= 1; c = ((U + 44) / 22) ** 2 + ((V - 10) / 22) ** 2 + ((W - 22) / 18) ** 2 <= 1
    return (a | b | c) & (W > 10 + 7 * ni[np.clip((O[0] + Fh[0] * U + Lh[0] * V).astype(int), 0, NX - 1), np.clip((O[1] + Fh[1] * U + Lh[1] * V).astype(int), 0, NY - 1)])
loc(isla, TIERRA)
g = m.g; arriba = np.zeros_like(g, bool); arriba[:, :, :-1] = g[:, :, 1:] == 0; a2 = np.zeros_like(g, bool); a2[:, :, :-2] = g[:, :, 2:] == 0
pas = (g == TIERRA) & (arriba | a2); g[pas] = PASTO; g[pas & (np.broadcast_to(ni[:, :, None], g.shape) > .56)] = PASTO2
# las ruinas en lo alto: una plataforma de dos cuerpos con columnas (dos rotas) y un dintel; mas abajo, un arco solo
caja_l(-28, 8, -14, 14, 44, 58, RUINA); caja_l(-24, 4, -10, 10, 58, 62, RUINA)
for (u, v, alto) in ((-20, -7, 19), (0, -7, 19), (-20, 7, 10), (0, 7, 19), (-10, -7, 19), (-10, 7, 5)):
    loc(lambda U, V, W: ((U - u) ** 2 + (V - v) ** 2 < 2.6 ** 2) & (W >= 62) & (W < 62 + alto), RUINA); caja_l(u - 3, u + 3, v - 3, v + 3, 62, 64, RUINA); 
    if alto > 15: caja_l(u - 3, u + 3, v - 3, v + 3, 79, 81, RUINA)
caja_l(-24, 4, -10, -4, 81, 85, RUINA)
caja_l(30, 34, -20, -16, 36, 56, RUINA); caja_l(44, 48, -18, -14, 36, 56, RUINA); caja_l(28, 50, -21, -13, 56, 60, RUINA); caja_l(-52, -46, 4, 10, 34, 42, RUINA); caja_l(-58, -53, 12, 16, 33, 37, RUINA)
tc = m.techo()
def palma(u, v, alto, cae=(1, 0), sem=1):
    b = T(u, v, 0); b[2] = tc[int(b[0]), int(b[1])] - 1; d = Fh * cae[0] + Lh * cae[1]; top = b + d * alto * .32 + UP * alto
    m.tubo(curva([b, b + d * alto * .06 + UP * alto * .5, top], 8), [2.0, 1.6, 1.4], TRONCO); q = np.random.default_rng(sem)
    for k in range(9):
        a = k * 2 * math.pi / 9 + q.uniform(-.2, .2); r = np.array([math.cos(a), math.sin(a), 0]); L = q.uniform(13, 17)
        m.tubo(curva([top, top + r * L * .5 + UP * 3.5, top + r * L - UP * 3, top + r * L * 1.15 - UP * 8], 6), [1.7, 1.5, 1.1, .6], HOJA if k % 2 else HOJA2, aplasta=(1, 1, .7))
    m.bola(top, 2.4, HOJA2)
palma(-48, 20, 30, (-.8, .6), 1); palma(52, 4, 28, (1, .3), 3); palma(-58, 0, 22, (-1, 0), 6); palma(-38, 30, 18, (-.4, 1), 7)
m.tubo(curva([T(-8, 30, 31), T(-8, 43, 26), T(-8, 53, 14), T(-8, 60, 0)], 8), [1.8, 2.0, 2.2], BLANCO)  # una cascadita
# el cuello y la cabeza, levantados
m.tubo(curva([T(54, 0, -4), T(72, 0, 2), T(86, 1, 9), T(96, 2, 15)], 8), [18, 17, 15, 12.5], PIEL)  # cuello corto y grueso
loc(lambda U, V, W: ((U - 102) / 14.5) ** 2 + ((V - 2) / 12) ** 2 + ((W - 20) / 10.5) ** 2 <= 1, PIEL)
def pico(U, V, W):  # pico de tortuga marina: se afila y se curva hacia abajo
    s_ = np.clip((U - 108) / 12., 0, 1); r_ = 9.4 * (1 - s_) ** .6 + .3; return (U > 106) & (U < 120) & (((V - 2) / r_) ** 2 + ((W - (19 - 5.5 * s_ ** 1.7)) / (r_ * .85)) ** 2 <= 1)
loc(pico, PIEL); loc(lambda U, V, W: pico(U, V, W) & (U > 112.5), PIEL2)
cual = lambda X_, Y_, Z_: m.g[X_.astype(int), Y_.astype(int), Z_.astype(int)]
gar = lambda U: np.interp(U, [54, 72, 86, 100, 130], [-4, 2, 9, 15, 13]) - 4.5
loc(lambda U, V, W: (U > 60) & (U < 108) & (W < gar(U)), lambda X_, Y_, Z_: np.where(cual(X_, Y_, Z_) == PIEL, PIEL2, cual(X_, Y_, Z_)))  # la garganta, mas clara
def escamas(U, V, W):  # manchas grandes, como losas, en la cabeza y el cuello
    fila = np.floor((W - V * .5) / 9.); a_ = (U / 11. + .5 * (fila % 2)) % 1; b_ = ((W - V * .5) / 9.) % 1; return (U > 62) & (U < 112) & (W > gar(U) + 3) & (a_ > .13) & (a_ < .87) & (b_ > .15) & (b_ < .85)
loc(escamas, lambda X_, Y_, Z_: np.where(cual(X_, Y_, Z_) == PIEL, ESCAMA, cual(X_, Y_, Z_)))
loc(lambda U, V, W: (np.abs(W - (15.6 - (U - 104) * .30)) < .8) & (U > 107) & (U < 119), lambda X_, Y_, Z_: np.where(np.isin(cual(X_, Y_, Z_), (PIEL, PIEL2, ESCAMA)), OJO, cual(X_, Y_, Z_)))  # la boca
for sg in (1, -1):
    c = T(105, 2 + sg * 10.2, 23); m.bola(c, 3.8, OJO); q_ = c + Lh * sg * 2.6 + UP * 1.2 + Fh * 1.2; m.caja(q_[0] - 1, q_[0] + 1, q_[1] - 1, q_[1] + 1, q_[2] - 1, q_[2] + 1, BLANCO)
# las aletas: la de nuestro lado sale del agua
def aleta(U, V, W): return ((U + V * .42) / 19) ** 2 + ((V - 2) / 29) ** 2 + ((W - V * .30 - 3) / 4.6) ** 2 <= 1
m.local(T(54, 60, 0), [Fh, Lh, UP], 60, aleta, PIEL)  # la aleta de nuestro lado, levantada fuera del agua
m.local(T(54, 60, 0), [Fh, Lh, UP], 60, lambda U, V, W: aleta(U, V, W) & (W - V * .30 - 3 > .5) & (((U + V * .42) / 11. + .5 * (np.floor(V / 10.) % 2)) % 1 > .16) & ((V / 10.) % 1 > .16), lambda X_, Y_, Z_: np.where(cual(X_, Y_, Z_) == PIEL, ESCAMA, cual(X_, Y_, Z_)))
m.local(T(52, -66, -4), [Fh, Lh, UP], 50, lambda U, V, W: ((U - V * .5) / 20) ** 2 + ((V) / 30) ** 2 + ((W + 2) / 4.5) ** 2 <= 1, PIEL)
m.local(T(-60, 52, -6), [Fh, Lh, UP], 40, lambda U, V, W: ((U - V * .5) / 14) ** 2 + (V / 20) ** 2 + (W / 4) ** 2 <= 1, PIEL)
# --- el cangrejo acorazado, en la playa
def cangrejo(cx, cy, giro, e=1.0):
    z0 = suelo(cx, cy); c, s_ = math.cos(giro), math.sin(giro); P = lambda u, v, w: np.array([cx + (u * c - v * s_) * e, cy + (u * s_ + v * c) * e, z0 + w * e])
    m.bola(P(0, 0, 4.2), 5.2 * e, CANG, (1.45, 1.0, .62)); m.bola(P(0, .6, 6), 4.2 * e, CANG2, (1.4, .9, .5))
    for sg in (1, -1):
        for k, v in enumerate((-2.5, 0, 2.5)): m.tubo([P(sg * 5, v, 3.5), P(sg * 9.5, v + (k - 1) * 1.5, 5), P(sg * 11.5, v + (k - 1) * 2.2, 0)], [1.1 * e, 1.0 * e, .7 * e], CANG)
        m.tubo([P(sg * 5, -3, 4), P(sg * 8.5, -6.5, 5)], [1.5 * e, 1.5 * e], CANG); m.bola(P(sg * 9, -8.5, 5.4), 3.3 * e, CANG, (1.1, 1.25, .85)); m.bola(P(sg * 9, -8.5, 6.6), 2.4 * e, CANG2, (1.0, 1.1, .6)); m.tubo([P(sg * 8, -11, 4.4), P(sg * 6.5, -13.5, 4.2)], [1.2 * e, .7 * e], CANG)
        m.tubo([P(sg * 2, -3.6, 6), P(sg * 2, -4.2, 9)], [.7 * e, .7 * e], CANG); m.bola(P(sg * 2, -4.4, 9.6), 1.0 * e, OJO)
# --- el mar llena lo que queda abajo de su altura
fondo = m.techo().astype(float); bajo = m.g[:, :, :WZ]; fmat = np.zeros((NX, NY), np.uint8)
for z in range(WZ): q = bajo[:, :, z] > 0; fmat[q] = bajo[:, :, z][q]
bajo[bajo == 0] = AGUA

# --- la foto
cam = Camara((176, 4, WZ + 13), (214, 300, WZ + 34), 40)
luz_dir = np.array([-.50, -.42, .76]); luz_dir /= np.linalg.norm(luz_dir)
opaco = np.zeros(256, np.float32); opaco[1:] = 1; opaco[AGUA] = 0
t0 = time.time(); S8 = luz_de_sol(m.g, luz_dir, opaco, .04); solido = np.ones(256, bool); solido[0] = False; sol_ao = solido.copy(); sol_ao[AGUA] = False
dn = densidad(m.g, sol_ao, 1); dn2 = densidad(m.g, sol_ao, 4); grad = np.gradient(dn2 * .5 + dn * .5)
f = Foto(m, cam); print('rayos', round(f.seg, 1))
v = f.luz(m, luz_dir, S8, dn, dn2, amb=.42, sol=.66, cielo=(.55, .8, 1.0), grad=grad, liso=.7, ao=.7, ao2=.5)
va, som = luz_lisa(f, h, S8, luz_dir, .50, .60, .10); playa = (f.mat == ARENA) & (f.celda[..., 1] < 200); v = np.where(playa, va, v)
SOMBRA, LUZ = (20, 96, 140), (255, 255, 236)
R = {ARENA: rampa((240, 222, 170), (70, 150, 170), (255, 252, 226), 6, .52, 1.08, .55, .5), CAPA: rampa((70, 150, 136), (14, 70, 110), (214, 250, 210), 6, .34, 1.35), SURCO: rampa((34, 96, 104), (14, 70, 110), LUZ, 5, .34, 1.25), RIM: rampa((236, 214, 140), (60, 120, 130), LUZ, 5, .42, 1.2),
     PIEL: rampa((72, 178, 150), (16, 80, 120), (220, 255, 220), 6, .36, 1.3), ESCAMA: rampa((26, 108, 114), (12, 64, 104), (150, 226, 190), 6, .36, 1.3), PIEL2: rampa((196, 232, 186), (40, 130, 140), (255, 255, 236), 5, .45, 1.15), OJO: rampa((24, 34, 60), (10, 20, 50), (60, 80, 110), 2, 1, 1), PASTO: rampa((96, 196, 96), (16, 100, 110), (226, 250, 150), 6, .36, 1.25), PASTO2: rampa((70, 170, 100), (16, 100, 110), (200, 240, 140), 6, .36, 1.25),
     TIERRA: rampa((196, 160, 116), (60, 100, 130), LUZ, 5, .40, 1.2), RUINA: rampa((236, 226, 200), (80, 130, 160), (255, 255, 244), 6, .42, 1.1), TRONCO: rampa((150, 110, 80), (50, 70, 100), LUZ, 4, .45, 1.2), HOJA: rampa((60, 170, 90), (10, 84, 100), (210, 245, 130), 5, .36, 1.3), HOJA2: rampa((36, 140, 96), (10, 84, 100), (190, 235, 130), 5, .36, 1.3),
     CANG: rampa((236, 104, 70), (120, 40, 90), (255, 220, 160), 6, .42, 1.2), CANG2: rampa((250, 200, 150), (150, 70, 90), (255, 250, 226), 5, .5, 1.12), BLANCO: rampa((236, 252, 255), (150, 214, 236), (255, 255, 255), 3, .86, 1.05)}
g_ = f.grano(); img = np.zeros((H, W, 3))
for k, rp in R.items():
    q = f.mat == k
    if q.any(): img[q] = tonos(v, rp, g_, jit=(.22 if k in (ARENA,) else (.3 if k in (PIEL, ESCAMA) else .4)), tr=.4)[q]
# --- el agua: clara sobre la arena, honda mar adentro; olas, espuma y el reflejo de lo que tiene encima
yy, xx = np.mgrid[0:H, 0:W]; es = f.mat == AGUA; cx, cy = np.clip(f.celda[..., 0], 0, NX - 1), np.clip(f.celda[..., 1], 0, NY - 1)
fs = difumina(np.minimum(fondo, WZ), 1); hondo = np.clip(WZ - fs[cx, cy], 0, 30); bajo_m = fmat[cx, cy]
px, py = f.p[..., 0], f.p[..., 1]; nw = ruido((NX, NY), 24, 41, 2)[cx, cy]
ola = np.sin(py * .55 + px * .12 + nw * 9) ; ola2 = np.sin(py * 1.3 - px * .2 + nw * 14)
th = np.clip(hondo / 19., 0, 1) ** .7 + (ola > .93) * -.10 + (ola2 > .96) * -.07 + np.clip((f.t - 150) / 900, 0, .25) * -1
MAR = [(250, 250, 226), (196, 244, 226), (128, 232, 216), (78, 214, 212), (44, 190, 206), (30, 164, 196), (26, 142, 186)]
agua = degrada(escalones(th, 12, .5), MAR)
es_piel = np.isin(bajo_m, (PIEL, PIEL2, ESCAMA, CAPA, RIM, SURCO)) & (hondo < 16); agua = np.where(es_piel[..., None], agua * .55 + C(30, 130, 130) * .45 * (1 - hondo / 30)[..., None] + agua * .45 * (hondo / 30)[..., None], agua)
espuma = es & ((hondo < 1.5) | ((hondo < 3.3) & (hondo > 2.5) & (nw > .3)) | ((hondo < 5.6) & (hondo > 5.2) & (nw > .5)) | (es_piel & (hondo < 2.4)))
# reflejo
i = np.nonzero(es.ravel())[0]; Dr = cam.D[i] * np.array([1, 1, -1.]); solR = np.ones(256, bool); solR[0] = False; solR[AGUA] = False
mR, tR, eR, cR = traza(m.g, f.p.reshape(-1, 3)[i] + np.array([0, 0, .6]), Dr, solR)
base = np.zeros((256, 3)); 
for k, rp in R.items(): base[k] = rp[len(rp) // 2]
refl = np.zeros((H * W, 3)); fr = np.zeros(H * W); refl[i] = base[mR]; fr[i] = (mR > 0) * np.clip(1.1 - tR / 260., .0, 1) * .42; refl = refl.reshape(H, W, 3); fr = fr.reshape(H, W)
corr = ((yy % 3) == 0) * 1; refl = np.where(corr[..., None] > 0, np.roll(refl, 1, 1), refl); fr = np.where(corr > 0, np.roll(fr, 1, 1), fr) * (ola < .9)
agua = agua + (refl * .8 - agua) * escalones(fr, 4, .5)[..., None]
agua = np.where(espuma[..., None], C(255, 255, 250), agua)
img = np.where(es[..., None], agua, img)

# --- el cielo de dia y sus nubes gordas
HOR = int(cam.donde(cam.o + np.array([0, 1000., 0]))[1]); t = np.clip(yy / (HOR + 1), 0, 1)
cielo = degrada(escalones(t, 12, .5), [(64, 176, 226), (96, 198, 234), (140, 220, 238), (190, 238, 240), (226, 250, 244)])
def nubes(cielo, base_y, n, sem, r0, r1, x0=0, x1=W, alto=1.0):
    q = np.random.default_rng(sem); mk = np.zeros((H, W), bool)
    for _ in range(n):
        x_ = q.uniform(x0, x1); t_ = q.random(); r_ = q.uniform(r0, r1) * (1 - t_ * .5); y_ = base_y - r_ * .5 - t_ * q.uniform(0, r1 * 2.0 * alto) * (1 - abs((x_ - (x0 + x1) / 2) / ((x1 - x0) / 2)) ** 2)
        mk |= np.hypot((xx - x_) / 1.25, yy - y_) < r_
    mk &= yy < base_y; li = mk & np.roll(mk, (5, 4), (0, 1)) & np.roll(mk, (10, 8), (0, 1)); md = mk & np.roll(mk, (3, 2), (0, 1))
    cielo = np.where(mk[..., None], C(255, 255, 255), cielo); cielo = np.where((mk & ~md)[..., None], C(255, 255, 255), cielo); cielo = np.where(md[..., None], C(226, 246, 248), cielo); cielo = np.where(li[..., None], C(184, 230, 240), cielo); return cielo
cielo = nubes(cielo, HOR - 2, 46, 5, 9, 24, 250, 500, 1.2); cielo = nubes(cielo, HOR - 3, 30, 8, 7, 16, -30, 150, .8); cielo = nubes(cielo, HOR - 46, 10, 9, 5, 9, 60, 190, .2)
for k, (x_, w_, a_) in enumerate(((60, 46, 9), (400, 60, 12), (150, 26, 5))):  # islas lejanas
    q = (yy <= HOR) & (yy > HOR - a_ * np.clip(1 - ((xx - x_) / w_) ** 2, 0, 1) ** .6); cielo = np.where(q[..., None], C(120, 196, 206), cielo)
# --- bruma clara, contorno y juntar
dist = np.where(f.hay, f.t, 1e4); nie = escalones(np.clip(1 - np.exp(-np.maximum(dist - 120, 0) / 900), 0, 1) * .8, 8, .5)
cont = f.contorno(.05, np.where(f.mat == ESCAMA, PIEL, f.mat)) & ~es & (f.mat != ARENA); img = np.where(cont[..., None], img * .42 + C(10, 50, 90) * .3, img)
img = img + (C(206, 242, 240) - img) * nie[..., None]
out = sobre(cielo, img, f.hay.astype(float))
for k in range(20):
    x_, y_ = 118 + k, 247 + int(k * .35); out[y_:y_ + 2, x_] = out[y_:y_ + 2, x_] * .7 + C(60, 130, 160) * .22
cazador(out, 110, 246, tinte=(1.0, 1.0, 1.0), filo=(255, 255, 230), lado=-1)
cangrejo2d(out, 172, 251)
q = np.random.default_rng(3)
for _ in range(60):  # destellos del sol en el agua
    x_, y_ = int(q.uniform(0, W - 2)), int(q.uniform(HOR + 2, H - 30))
    if es[y_, x_] and not espuma[y_, x_]: out[y_, x_:x_ + int(q.choice([1, 2, 3]))] = C(255, 255, 255)
for (x_, y_) in ((330, 40), (346, 48), (70, 60)):  # gaviotas
    for k in range(4): out[y_ - abs(k - 1) + (k > 2), x_ + k] = C(60, 90, 120)
    out[y_ - 1, x_ + 4] = C(60, 90, 120)
vistas(out, 'fotos/mar' if PRUEBA else 'mar'); print('listo', round(time.time() - t0, 1))

if PRUEBA:
    for (x_, y_) in ((200, 240), (260, 250), (300, 258), (180, 232), (230, 262)): print((x_, y_), f.mat[y_, x_], np.round(f.p[y_, x_]), round(float(f.t[y_, x_])))
