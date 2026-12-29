# Postal 2: la nieve. Lo enorme: un coloso de piedra congelado adentro de un glaciar, con los ojos apenas encendidos, bajo la aurora.
import sys
from motor import *
from cazador2d import cazador
PRUEBA = len(sys.argv) > 1
NX, NY, NZ = 400, 520, 200
NIEVE, HIELO, PIEDRA, OJO, LOBO, CRISTAL, LOBO2 = 1, 2, 3, 4, 5, 6, 7
m = Mundo(NX, NY, NZ)
X, Y = np.mgrid[0:NX, 0:NY].astype(float)
n1 = ruido((NX, NY), 150, 7, 3); n2 = ruido((NX, NY), 45, 8, 2)
h = 8 + n1 * 13 + n2 * 3
h += 16 * np.exp(-(((X - 200) / 120) ** 2 + ((Y - 360) / 60) ** 2))  # la nieve se amontona al pie del glaciar
h += 9 * np.exp(-(((X - 118) / 54) ** 2 + ((Y - 222) / 30) ** 2))  # la loma de los lobos
cerca = np.clip((Y - 20) / 110, 0, 1); h = 15 + (h - 15) * (.3 + .7 * cerca)
h += 6 * np.exp(-(((X - 205) / 60) ** 2 + ((Y - 44) / 26) ** 2))
h = np.clip(h, 2, NZ - 1)
suelo = lambda x, y: h[int(np.clip(x, 0, NX - 1)), int(np.clip(y, 0, NY - 1))]
# --- el glaciar: un racimo de cristales enormes
CX, CY = 200, 352
def cristal(bx, by, radio, alto, ix=0, iy=0, giro=0., punta=.3, corte=(0, 0), lados=6):
    m.local((bx, by, 4), ejes_inclinados(ix, iy), (radio + alto * .5, radio + alto * .5, alto + 30), lambda U, V, W: prisma(U, V, W, radio, alto, lados, giro, punta, corte) & (W + 4 < NZ * 2), HIELO)
cristal(CX, CY + 6, 84, 180, 0, 0, math.pi / 2, .15, (.40, .2))
cristal(CX - 96, CY + 30, 40, 128, -13, 0, .3, .30, (-.5, .2))
cristal(CX + 98, CY + 24, 42, 140, 11, 2, .9, .30, (.6, .1))
cristal(CX - 140, CY + 40, 30, 84, -24, 0, .2, .35, (-.6, 0))
cristal(CX + 144, CY + 32, 28, 76, 22, 0, .7, .35, (.7, 0))
cristal(CX - 78, CY - 78, 20, 46, -16, -10, .5, .4, (-.5, -.3))
cristal(CX + 84, CY - 74, 17, 36, 18, -8, .1, .4, (.6, -.3))
cristal(CX + 30, CY + 56, 52, 158, 4, 8, .4, .25, (.3, 0))
# --- el coloso: encorvado, a medio paso, con una mano apoyada en el hielo por dentro (no esta tieso: se quedo queriendo salir)
z0 = 10; COY = CY - 4
Pc = lambda x, y, z: np.array([CX + x, COY + y, z0 + z], float)
def vg(a, b, ancho, fondo=None, r1=1., mat=PIEDRA): m.viga(Pc(*a), Pc(*b), ancho, fondo, mat, r1)
vg((-15, 4, 0), (-13, 0, 72), 18, 20, 1.1); vg((-16, 1, 0), (-16, 1, 9), 24, 28)  # pierna de atras
vg((17, -20, 0), (13, -6, 72), 18, 20, 1.1); vg((18, -24, 0), (18, -24, 9), 24, 28)  # pierna de adelante
vg((0, -2, 66), (0, -3, 80), 46, 24)  # cadera
vg((0, -3, 76), (2, -10, 122), 40, 26, 1.7)  # torso, echado hacia adelante
vg((2, -10, 117), (4, -11, 131), 88, 28)  # hombros
vg((-38, -8, 124), (-45, 0, 84), 18, 20); vg((-45, 0, 87), (-43, -6, 48), 20, 22, 1.3)  # brazo de atras
vg((40, -12, 124), (44, -16, 86), 18, 20); vg((44, -16, 89), (40, -26, 52), 20, 22, 1.3)  # brazo de adelante
vg((2, -12, 128), (2, -16, 137), 18, 18)  # cuello
vg((2, -16, 135), (0, -25, 161), 26, 26)  # cabeza, agachada
vg((0, -24, 153), (0, -26, 159), 32, 28)  # ceja
ex, ey, ez = int(CX + 1.5), int(COY - 27), int(z0 + 147); reg = m.g[ex - 14:ex + 14, ey - 14:ey, ez - 2:ez + 2]; xs = np.arange(ex - 14, ex + 14)[:, None, None] + .5
reg[(reg == PIEDRA) & (np.abs(np.abs(xs - CX - 1.5) - 7.5) < 4.2)] = OJO
# la nieve al final, para que tape los pies del hielo
viejo = m.g.copy(); m.terreno(h, NIEVE)
# --- dos lobos de escarcha en su loma
def lobo(cx, cy, giro, e=1.0, aulla=False, mat=LOBO):
    zb = suelo(cx, cy) - .5; c, s_ = math.cos(giro), math.sin(giro); P = lambda u, v, w: np.array([cx + (u * c - v * s_) * e, cy + (u * s_ + v * c) * e, zb + w * e])
    m.tubo([P(0, 0, 10), P(7, 0, 10.5), P(13, 0, 11.5)], [3.8 * e, 3.6 * e, 4.6 * e], mat)
    for sg in (1, -1):
        m.tubo([P(12.5, sg * 2.6, 9), P(13, sg * 2.6, 0)], [1.6 * e, 1.3 * e], mat); m.tubo([P(0, sg * 2.6, 9), P(-2, sg * 2.6, 4.5), P(-.5, sg * 2.6, 0)], [2.0 * e, 1.4 * e, 1.2 * e], mat)
    m.tubo(curva([P(-2, 0, 10), P(-7, 0, 8), P(-11, 0, 9.5)], 6), [2.2 * e, 2.6 * e, 1.0 * e], mat)
    if aulla:
        m.tubo([P(14, 0, 13), P(16, 0, 18)], [3.6 * e, 3.0 * e], mat); m.bola(P(16.5, 0, 19.5), 3.3 * e, mat); m.tubo([P(17, 0, 20), P(19.5, 0, 25.5)], [2.2 * e, 1.3 * e], mat)
        for sg in (1, -1): m.tubo([P(14.3, sg * 2, 20), P(12, sg * 2.4, 22.5)], [1.3 * e, .5 * e], mat)
    else:
        m.tubo([P(14, 0, 13), P(17, 0, 16)], [3.6 * e, 3.0 * e], mat); m.bola(P(18, 0, 16.5), 3.3 * e, mat); m.tubo([P(19, 0, 16), P(24, 0, 14.6)], [2.2 * e, 1.3 * e], mat)
        for sg in (1, -1): m.tubo([P(16.8, sg * 2, 19), P(16.2, sg * 2.5, 23)], [1.3 * e, .5 * e], mat)
    for u, alto in ((2, 4.5), (6, 6), (10, 5)): m.tubo([P(u, 0, 13), P(u - 1.5, 0, 13 + alto)], [1.5 * e, .5 * e], CRISTAL)
lobo(100, 216, .2, .95, True); lobo(140, 226, -.25, .8, False, LOBO2)

# --- la foto
cam = Camara((200, 4, 31), (200, 300, 85), 40)
luz_dir = np.array([-.50, .62, .60]); luz_dir /= np.linalg.norm(luz_dir)
opaco = np.zeros(256, np.float32); opaco[1:] = 1; opaco[HIELO] = .03
t0 = time.time(); S8 = luz_de_sol(m.g, luz_dir, opaco, .04); solido = np.ones(256, bool); solido[0] = False
dn = densidad(m.g, solido, 1); dn2 = densidad(m.g, solido, 4); grad = np.gradient(dn2 * .5 + dn * .5)
f = Foto(m, cam); print('rayos', round(f.seg, 1))
v = f.luz(m, luz_dir, S8, dn, dn2, amb=.34, sol=.80, cielo=(.5, .74, 1.0), grad=grad, liso=.6, ao=.5, ao2=.4)
vh = f.luz(m, luz_dir, S8, dn, dn2, amb=.34, sol=.80, cielo=(.5, .74, 1.0), grad=grad, liso=1., ao=0, ao2=.3, cerca=0.) + .16 * np.clip(f.ns @ (np.array([.5, -.7, .3]) / .91), 0, 1)
v = v + .16 * np.clip(f.ns @ (np.array([.5, -.7, .3]) / .91), 0, 1)
vn, som = luz_lisa(f, h, S8, luz_dir, .34, .85, .10); v = np.where(f.mat == NIEVE, vn, v)
# a traves del hielo: hasta donde llega el rayo antes de salir o de tocar al coloso
es = (f.mat == HIELO).ravel(); solC = np.ones(256, bool); solC[HIELO] = False
mC, tC, eC, cC = traza(m.g, cam.o, cam.D[es], solC, f.t.ravel()[es] + .01)
grueso = np.zeros(H * W); grueso[es] = np.where(np.isfinite(tC), tC, 400) - f.t.ravel()[es]; grueso = grueso.reshape(H, W); grueso_l = difumina(np.minimum(grueso, 200), 2)
dentro = np.zeros(H * W, np.uint8); dentro[es] = mC; dentro = dentro.reshape(H, W); ejeC = np.zeros(H * W, int); ejeC[es] = eC; ejeC = ejeC.reshape(H, W)
celC = np.zeros((H * W, 3), np.int64); celC[es] = cC; celC = celC.reshape(H, W, 3)

SOMBRA = (22, 30, 92)
R = {NIEVE: rampa((150, 190, 232), (30, 50, 128), (226, 250, 255), 6, .40, 1.16, .7, .7), PIEDRA: rampa((110, 120, 150), SOMBRA, (200, 240, 250), 5, .3, 1.2),
     LOBO: rampa((150, 180, 226), (30, 44, 120), (240, 252, 255), 5, .42, 1.3, .6, .7), LOBO2: rampa((136, 166, 216), (30, 44, 120), (240, 252, 255), 5, .42, 1.3, .6, .7), CRISTAL: rampa((120, 255, 236), (60, 200, 220), (230, 255, 250), 3, .85, 1.1), OJO: rampa((255, 214, 120), (255, 180, 90), (255, 240, 190), 2, 1, 1)}
HIE = np.array([(22, 52, 122), (30, 84, 158), (44, 124, 190), (72, 166, 214), (122, 206, 232), (180, 234, 244), (232, 252, 255)]) / 255.
g = f.grano(); img = np.zeros((H, W, 3))
for k, rp in R.items():
    q = f.mat == k
    if q.any(): img[q] = tonos(v, rp, g, jit=(.10 if k == NIEVE else .3), tr=.4)[q]
yy, xx = np.mgrid[0:H, 0:W]
# el hielo: claro donde es delgado o le pega la luz, hondo donde es grueso; vetas blancas
veta = ruido((NX, NZ), 26, 31, 3); vv = veta[np.clip(f.celda[..., 0], 0, NX - 1), np.clip(f.celda[..., 2], 0, NZ - 1)]
bh = .16 + .62 * np.clip(vh, 0, 1.1) + .30 * (1 - np.clip(grueso_l / 70, 0, 1)) + ((((xx + yy) % 83) < 6) | ((((xx + yy) % 83) > 11) & (((xx + yy) % 83) < 14))) * (f.n[..., 1] < 0) * .12
hielo = tonos(bh, HIE, g, jit=.12, tr=.35)
# el coloso visto a traves: su forma en azules hondos, mas borrosa donde hay mas hielo delante
D = cam.D.reshape(H, W, 3); nC = np.zeros((H, W, 3))
for k in range(3): nC[..., k] = np.where(ejeC == k, -np.sign(D[..., k]), 0)
es2 = f.mat == HIELO; hay_col = es2 & (dentro == PIEDRA); ojos = es2 & (dentro == OJO); tin = np.where(hay_col | ojos, grueso + f.t, 1e5)
vc = .38 + .30 * (nC[..., 2] > 0) + .20 * np.clip(nC @ np.array([-.75, -.6, .2]), 0, 1) - np.clip((grueso - 20) / 90, 0, .4) + .10 * np.clip((celC[..., 2] - 20) / 130, 0, 1)
orilla = (hay_col | ojos) & (np.roll(tin, (1, 1), (0, 1)) - tin > 6); hueco = (hay_col | ojos) & ((np.roll(tin, -1, 1) - tin > 6) | (np.roll(tin, -1, 0) - tin > 6))
vc = vc + orilla * .34 - hueco * .2
COL = np.array([(10, 22, 74), (14, 34, 96), (20, 50, 120), (30, 72, 146), (48, 104, 172), (84, 150, 204)]) / 255.
col = tonos(vc, COL, None, tr=.4); pasa = escalones(np.exp(-grueso / 170.) * .97, 6, .5)[..., None]
hielo = np.where(hay_col[..., None], col * pasa + hielo * (1 - pasa) * .9, hielo); hielo = np.where(ojos[..., None], C(255, 222, 140), hielo)
img = np.where(es2[..., None], hielo, img)

# --- el cielo de noche con la aurora turquesa
yy, xx = np.mgrid[0:H, 0:W]; HOR = int(cam.donde(cam.o + np.array([0, 1000., 0]))[1])
t = np.clip(yy / (HOR + 2), 0, 1)
cielo = degrada(escalones(t, 14, .55), [(10, 14, 52), (14, 24, 72), (18, 40, 98), (24, 62, 124), (40, 96, 150)])
q = np.random.default_rng(5)
for _ in range(150):
    x_, y_ = int(q.uniform(0, W)), int(q.uniform(0, HOR - 30)); cielo[y_, x_] = C(*[(230, 240, 255), (150, 190, 240), (110, 150, 220)][int(q.integers(3))])
for _ in range(9): x_, y_ = int(q.uniform(0, W - 2)), int(q.uniform(0, HOR - 60)); cielo[y_:y_ + 2, x_:x_ + 2] = C(240, 250, 255)
def aurora(base, amp, largo, fase, fuerza, sem):
    yb = base + amp * np.sin(xx[0] / W * 6.283 * 1.1 + fase) + amp * .4 * np.sin(xx[0] / W * 6.283 * 2.7 + fase * 2); raya = ruido((1, W + 4), 9, sem, 3)[0, :W] * .75 + ruido((1, W + 4), 60, sem + 1, 2)[0, :W] * .5
    d = (yb[None, :] - yy) / (largo * (.5 + raya[None, :])); a = np.where(d >= 0, np.exp(-d * 2.2) * (1 - np.exp(-d * 30)), 0)
    return np.clip(a * (.35 + raya[None, :]) * fuerza, 0, 1)
au = np.clip(aurora(96, 26, 74, .6, 1.0, 40) + aurora(64, 18, 54, 2.4, .6, 50), 0, 1); au = np.round(au * 2) / 2 * 0 + au
aa = escalones(au, 7, .7)
cielo = cielo + (degrada(aa, [(20, 80, 130), (26, 150, 170), (50, 220, 200), (150, 255, 226)]) - cielo) * np.clip(aa * 1.25, 0, 1)[..., None]
# montes lejanos pintados
for k, (alto, col_, col2, sem) in enumerate(((46, (30, 60, 122), (60, 110, 170), 61), (26, (22, 44, 104), (44, 84, 150), 62))):
    perfil = HOR + 2 - (ruido((1, W + 8), 70 - k * 20, sem, 4)[0, :W] ** 1.3 * alto).astype(int); qq = yy >= perfil[None, :]
    cielo = np.where(qq[..., None], C(*col_), cielo); cielo = np.where((qq & (yy <= perfil[None, :] + 1 + (xx % 7 < 3)))[..., None], C(*col2), cielo)
# --- niebla azul, contorno y juntar
dist = np.where(f.hay, f.t, 1e4); nie = escalones(np.clip(1 - np.exp(-np.maximum(dist - 90, 0) / 520), 0, 1) * .8, 8, .5)
cont = f.contorno(.05, f.mat) & ((f.mat != NIEVE) | f.contorno(.5)); img = np.where(cont[..., None], img * .45 + C(8, 14, 60) * .3, img)
img = img + (C(34, 84, 140) - img) * nie[..., None]
out = sobre(cielo, img, f.hay.astype(float))
filo = ((f.hay & ~np.roll(f.hay, (1, 1), (0, 1)) & (f.mat == HIELO)) | (np.isin(f.mat, (LOBO, LOBO2)) & ~np.isin(np.roll(f.mat, (1, 1), (0, 1)), (LOBO, LOBO2, CRISTAL)))); out = np.where(filo[..., None], out + (C(200, 255, 246) - out) * .8, out)
luzimg = np.zeros((H, W, 3)); luzimg[ojos] = C(255, 200, 110); luzimg[(f.mat == CRISTAL)] = C(60, 230, 210) * .6
luzimg += (degrada(aa, [(0, 0, 0), (10, 90, 90), (30, 170, 150), (60, 220, 190)]) * (~f.hay)[..., None]) * .5
for k in range(26):  # la sombra del cazador
    x_, y_ = 226 + k, 255 + int(k * .2)
    out[y_:y_ + 2, x_] = out[y_:y_ + 2, x_] * .6 + C(30, 50, 120) * .3
for k in range(5):  # sus huellas
    x_, y_ = 221 + (k % 2) * 5 + k, 259 + k * 2
    if y_ < H: out[y_, x_:x_ + 2] = out[y_, x_:x_ + 2] * .7 + C(40, 70, 140) * .25
cazador(out, 218, 254, tinte=(.62, .74, 1.0), filo=(170, 255, 240), lado=-1, luz=luzimg)
q = np.random.default_rng(12)
for _ in range(70):
    x_, y_ = int(q.uniform(0, W - 2)), int(q.uniform(20, H - 4)); l = int(q.choice([1, 1, 1, 2])); out[y_:y_ + l, x_:x_ + l] = C(*[(240, 250, 255), (170, 220, 250)][int(q.integers(2))])
out = brillo(out, luzimg, .7, (2, 6, 14), 14)
vistas(out, 'fotos/nieve' if PRUEBA else 'nieve'); print('listo', round(time.time() - t0, 1))
