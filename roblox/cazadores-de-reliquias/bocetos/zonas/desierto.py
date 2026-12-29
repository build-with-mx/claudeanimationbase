# Postal 1: el desierto al atardecer. Lo enorme: el esqueleto de una bestia antigua, con las costillas como arcos.
import sys
from motor import *
from motor import _caja3
from cazador2d import cazador, alacran2d
PRUEBA = len(sys.argv) > 1
NX, NY, NZ = 400, 540, 170
ARENA, HUESO, HUECO, ROCA, ORO, DIENTE = 1, 2, 3, 4, 5, 6
m = Mundo(NX, NY, NZ)
# --- las dunas
X, Y = np.mgrid[0:NX, 0:NY].astype(float)
n1 = ruido((NX, NY), 190, 3, 2); n2 = ruido((NX, NY), 70, 5, 2)
d = X * .50 + Y * .36 + n1 * 170; p = (d / 120) % 1; duna = np.where(p < .72, (p / .72) ** 1.25, ((1 - p) / .28) ** .8)  # subida larga y caida corta
h = 8 + n1 * 12 + duna * (7 + n2 * 9)
cerca = np.clip((Y - 30) / 120, 0, 1); h = 13 + (h - 13) * (.2 + .8 * cerca)
h += 7 * np.exp(-(((X - 152) / 80) ** 2 + ((Y - 40) / 26) ** 2))  # la duna donde esta parado el cazador
h = np.clip(h, 2, NZ - 1); m.terreno(h, ARENA)
suelo = lambda x, y: h[int(np.clip(x, 0, NX - 1)), int(np.clip(y, 0, NY - 1))]
# --- el espinazo: sale de la arena al fondo, hace lomo y baja al craneo
DX = -62
esp = curva([(30, 520, 4), (80, 470, 34), (128, 420, 70), (176, 366, 92), (222, 312, 96), (258, 262, 78), (282, 226, 50), (296, 204, 30)], 30) + np.array([DX, 0, 0])
largo = np.r_[0, np.cumsum(np.linalg.norm(np.diff(esp, axis=0), axis=1))]; T = largo[-1]
def en(u): return np.array([np.interp(u * T, largo, esp[:, k]) for k in range(3)])
m.tubo(esp, [3, 6, 7.5, 7.5, 6.5, 5.5], HUESO)
for u in np.arange(.06, .97, .034):  # vertebras y sus picos
    p = en(u); g = 5.5 + 4.5 * math.sin(min(u * 1.25, 1) * math.pi) ** .7; m.bola(p, g, HUESO)
    tg = en(u + .01) - en(u - .01); tg /= np.linalg.norm(tg); alto = 6 + 13 * math.sin(min(u * 1.2, 1) * math.pi)
    m.tubo([p, p + np.array([-tg[0] * 5, -tg[1] * 5, alto])], [3.2, 1.6], HUESO)
r = np.random.default_rng(4)
for i, u in enumerate(np.linspace(.20, .80, 10)):  # las costillas, por pares
    p = en(u); tg = en(u + .01) - en(u - .01); tg[2] = 0; tg /= np.linalg.norm(tg); lado = np.array([-tg[1], tg[0], 0]); f = math.sin((u - .10) / .78 * math.pi) ** .6
    ancho, alto = 58 * f, (p[2] - 6) * 1.02
    for sg in (1, -1):
        fin = 1.9
        if (i, sg) in ((2, -1), (6, -1), (8, 1)): fin = (.95, 1.25, .8)[i % 3]  # algunas rotas
        a = np.linspace(.05, fin, 40); pts = p[None] + lado[None] * (sg * ancho * np.sin(a) ** .9)[:, None] + np.array([0, 0, 1.])[None] * (-(1 - np.cos(a)) * alto * .62)[:, None] + tg[None] * (np.sin(a) * 9)[:, None]
        m.tubo(pts, [5.0, 4.6, 4.0, 3.2, 2.2], HUESO)
# --- el craneo: hocico largo, cuencas hondas, dos cuernos hacia atras; medio hundido
F = np.array([.40, -.91, .07]); F /= np.linalg.norm(F); Vv = np.cross((0, 0, 1), F); Vv /= np.linalg.norm(Vv); Ww = np.cross(F, Vv); EJ = [F, Vv, Ww]
O = np.array([292. + DX, 204., suelo(292 + DX, 204) + 9])
def craneo(U, V, W):
    cr = ((U - 2) / 17) ** 2 + (V / 16) ** 2 + ((W - 14) / 14) ** 2 <= 1
    t = np.clip((U - 10) / 48, 0, 1); hoc = (U > 10) & (U < 58) & (np.abs(V) < 13 - 7 * t) & (W > 3) & (W < 24 - 14 * t ** .6)
    punta = ((U - 57) / 6) ** 2 + (V / 7) ** 2 + ((W - 7.5) / 5) ** 2 <= 1
    ceja = ((U - 17) / 9) ** 2 + ((np.abs(V) - 12) / 6) ** 2 + ((W - 25) / 4.5) ** 2 <= 1
    quij = ((U - 6) / 8) ** 2 + ((np.abs(V) - 14) / 5) ** 2 + ((W - 7) / 8) ** 2 <= 1
    return cr | hoc | punta | ceja | quij
m.local(O, EJ, 75, craneo, HUESO)
m.local(O, EJ, 75, lambda U, V, W: ((U - 20) / 7) ** 2 + ((np.abs(V) - 13.5) / 6) ** 2 + ((W - 16) / 6) ** 2 <= 1, HUECO)  # las cuencas
m.local(O, EJ, 75, lambda U, V, W: ((U - 56) / 3) ** 2 + ((np.abs(V) - 4) / 2.2) ** 2 + ((W - 10.5) / 3) ** 2 <= 1, HUECO)  # la nariz
for u_, largo_, gordo in ((25, 8, 3.0), (35, 5, 2.4), (44, 10, 3.2), (53, 6, 2.4)):  # pocos colmillos, triangulares y disparejos
    for sg in (1, -1):
        t = (u_ - 10) / 48; v_ = sg * (11.6 - 7 * t); b = O + F * u_ + Vv * v_ + Ww * 4.5; m.tubo([b, b - Ww * largo_ + F * 1.5], [gordo, .35], DIENTE, paso=.4)
for sg in (1, -1):  # los cuernos, largos y hacia atras
    pts = curva([O - F * 2 + Vv * sg * 10 + Ww * 24, O - F * 22 + Vv * sg * 21 + Ww * 37, O - F * 46 + Vv * sg * 27 + Ww * 46, O - F * 68 + Vv * sg * 24 + Ww * 62], 12); m.tubo(pts, [6.5, 6, 4.5, 3, 1.4], HUESO)
# el cuello
for k in range(4): p = en(.93 + k * .022); m.bola(p + np.array([0, 0, -2]), 8.5, HUESO)
m.terreno(np.minimum(h + 0, h), ARENA)  # la arena tapa lo que quedo abajo
# --- dos alacranes de arenisca con filos de oro, lejos, en la duna de la derecha
def alacran(cx, cy, giro, e=1.0):
    z0 = suelo(cx, cy) + 2; c, s_ = math.cos(giro), math.sin(giro); P = lambda u, v, w: np.array([cx + (u * c - v * s_) * e, cy + (u * s_ + v * c) * e, z0 + w * e])
    for k, (u, g) in enumerate(((0, 3.4), (4, 3.9), (8, 3.5))): m.bola(P(u, 0, 4), g * e, ROCA, (1, 1.15, .8))
    m.tubo([P(-1, 0, 7.3), P(9, 0, 7.3)], [1.5 * e, 1.5 * e], ORO)
    cola = curva([P(-2, 0, 4.5), P(-9, 0, 8), P(-12, 0, 16), P(-8, 0, 23), P(-1, 0, 24)], 8); m.tubo(cola, [2.8 * e, 2.4 * e, 2.1 * e, 2.0 * e], ROCA); m.tubo([P(-1, 0, 24), P(4, 0, 19)], [2.3 * e, .9 * e], ORO)
    for sg in (1, -1):
        m.tubo(curva([P(9, sg * 2, 4), P(14, sg * 7, 6), P(18, sg * 6, 7)], 6), [1.9 * e, 1.9 * e], ROCA); m.bola(P(21, sg * 6, 7.5), 3.6 * e, ROCA, (1.3, 1, .9)); m.tubo([P(22, sg * 6, 9.5), P(28, sg * 5, 10)], [1.9 * e, .9 * e], ORO); m.tubo([P(22, sg * 6, 6), P(27, sg * 5, 6)], [1.6 * e, .8 * e], ORO)
        for u in (1, 4, 7): m.tubo([P(u, sg * 2, 3), P(u, sg * 8, 6), P(u + 1, sg * 11, 0)], [1.3 * e, 1.2 * e], ROCA)

# --- la foto
cam = Camara((196, 4, 33), (190, 300, 62), 40)
sol_dir = np.array([-.42, .86, .20]); sol_dir /= np.linalg.norm(sol_dir)
opaco = np.zeros(256, np.float32); opaco[1:] = 1
t0 = time.time(); S8 = luz_de_sol(m.g, sol_dir, opaco, .035); solido = np.ones(256, bool); solido[0] = False
dn = densidad(m.g, solido, 1); dn2 = densidad(m.g, solido, 4); grad = np.gradient(dn2 * .5 + dn * .5)
f = Foto(m, cam); print('rayos', round(f.seg, 1), 'luces', round(time.time() - t0 - f.seg, 1))
v = f.luz(m, sol_dir, S8, dn, dn2, amb=.36, sol=.95, cielo=(.45, .72, 1.0), grad=grad, liso=.75)
v = v + .30 * np.clip(f.ns @ (np.array([.5, -.7, .35]) / .93), 0, 1) * f.ao  # relleno: la arena devuelve luz
# la arena se alumbra con la forma lisa de la duna, no con los escalones
hs = difumina(h, 2); gx, gy = np.gradient(hs); nh = np.stack([-gx, -gy, np.ones_like(hs)], -1); nh /= np.linalg.norm(nh, axis=-1, keepdims=True)
cx, cy = np.clip(f.celda[..., 0], 0, NX - 1), np.clip(f.celda[..., 1], 0, NY - 1); zs = hs[cx, cy]; som = np.zeros((H, W))
for dx_, dy_, dz_ in ((0, 0, 2), (0, 0, 5), (3, 0, 3), (-3, 0, 3), (0, 3, 3), (0, -3, 3)):
    som += S8[np.clip(cx + dx_, 0, NX - 1), np.clip(cy + dy_, 0, NY - 1), np.clip((zs + dz_).astype(int), 0, NZ - 1)] / 255. / 6
va = .30 + .08 * nh[cx, cy, 2] + 1.55 * np.clip(nh[cx, cy] @ sol_dir, 0, 1) * som
rizo = (np.sin((f.p[..., 0] * .5 + f.p[..., 1] * .36 + n1[cx, cy] * 170) * 1.9) > .86) & (f.z < 170)
v = v + .07 * (f.mat == HUESO) + .25 * (f.mat == DIENTE); va = va - rizo * .07; v = np.where(f.mat == ARENA, va, v)
SOMBRA, LUZ = (96, 40, 92), (255, 238, 170)
R = {ARENA: rampa((224, 132, 62), SOMBRA, (255, 226, 140), 6, .34, 1.18, .6, .5), HUESO: rampa((240, 210, 170), (150, 70, 110), (255, 252, 224), 6, .40, 1.12, .6, .55),
     DIENTE: rampa((255, 240, 204), (170, 96, 110), (255, 255, 236), 4, .62, 1.05, .5, .5), HUECO: rampa((70, 30, 60), (40, 16, 50), (120, 60, 70), 3, .5, 1), ROCA: rampa((150, 70, 58), (70, 24, 70), LUZ, 5, .40, 1.25), ORO: rampa((255, 206, 70), (200, 110, 40), (255, 250, 200), 3, .8, 1.2)}
g = f.grano(); img = np.zeros((H, W, 3))
for k, rp in R.items():
    q = f.mat == k
    if q.any(): img[q] = tonos(v, rp, g, jit=(.30 if k == ARENA else .35), tr=.5)[q]

# --- el cielo: de ciruela arriba a oro en el horizonte, con el sol enorme y bajo
yy, xx = np.mgrid[0:H, 0:W]; HOR = int(cam.donde(cam.o + np.array([0, 1000., 0]))[1]); sx, sy = cam.donde(cam.o + sol_dir * 1000)[:2]; sx, sy = int(sx), int(sy) + 6
t = np.clip(yy / (HOR + 4), 0, 1); dsol = np.hypot((xx - sx) * .8, (yy - sy) * 1.15) / 250
tt = np.clip(t * .78 + (1 - np.clip(dsol, 0, 1)) * .34, 0, 1)
cielo = degrada(escalones(tt, 18, .55), [(104, 50, 104), (156, 62, 100), (212, 84, 84), (242, 120, 66), (252, 160, 70), (255, 198, 92), (255, 226, 130)])
# nubes largas y delgadas
nb = ruido((H * 5, W), 60, 11, 4)[::5] * .7 + ruido((H * 3, W), 22, 12, 2)[::3] * .3
banda = np.exp(-((yy - HOR * .36) / 26.) ** 2) * .9 + np.exp(-((yy - HOR * .70) / 12.) ** 2) * .7
nube = (nb * banda) > .40; nube2 = (nb * banda) > .47
cielo = np.where(nube[..., None], degrada(escalones(tt + .10, 18, .55), [(86, 40, 96), (128, 50, 100), (176, 62, 92), (222, 92, 76), (250, 140, 70), (255, 190, 100), (255, 226, 150)]) * .96, cielo)
borde = nube & ~np.roll(nube, -1, 0); cielo = np.where(borde[..., None], np.clip(cielo * 1.0 + C(60, 40, 10) * np.clip(1.2 - dsol * 1.6, 0, 1)[..., None], 0, 1), cielo)
disco = np.hypot(xx - sx, yy - sy); cielo = np.where((disco < 34)[..., None], C(255, 244, 190), cielo); cielo = np.where((disco < 29)[..., None], C(255, 252, 226), cielo)
halo = escalones(np.clip(1 - (disco - 34) / 60, 0, 1) ** 2 * .5, 6); cielo = np.where((disco >= 34)[..., None], cielo + (C(255, 240, 170) - cielo) * halo[..., None], cielo)
# dunas lejanas, pintadas: dos hileras que se pierden en la bruma
for k, (alto, col, sem) in enumerate(((16, (244, 150, 84), 21), (9, (226, 116, 74), 22))):
    perfil = HOR - 2 + k * 3 - (ruido((1, W + 8), 90 - k * 30, sem, 3)[0, :W] * alto).astype(int); q = yy >= perfil[None, :]; cielo = np.where(q[..., None], C(*col), cielo)
# --- la bruma dorada que se come lo lejano
dist = np.where(f.hay, f.t, 1e4); nie = escalones(np.clip(1 - np.exp(-np.maximum(dist - 70, 0) / 330), 0, 1) * .92, 9, .5)
bruma = degrada(np.clip(1 - np.hypot((xx - sx) * .7, (yy - sy)) / 300, 0, 1), [(230, 108, 78), (248, 150, 84), (255, 206, 120)])
cont = f.contorno(.05, f.mat) & ((f.mat != ARENA) | f.contorno(.5)); img = np.where(cont[..., None], img * .42 + C(70, 20, 60) * .25, img)
img = img + (bruma - img) * nie[..., None]
out = sobre(cielo, img, f.hay.astype(float))
# filo de luz del sol en lo que tiene el cielo arriba a la izquierda
filo = f.hay & ~np.roll(f.hay, (1, 1), (0, 1)) & (f.mat == HUESO); out = np.where(filo[..., None], out + (C(255, 244, 190) - out) * .75, out)
# --- los alacranes (dibujados a mano) con su sombra
for (x_, y_, s_, e_) in ((44, 214, 1.05, False), (447, 199, .6, True)):
    for k in range(int(30 * s_)):
        xx_, yy_ = x_ - int(8 * s_) + k, y_ + 1 + int(k * .22)
        if 0 <= xx_ < W and yy_ < H: out[yy_:yy_ + 2, xx_] = out[yy_:yy_ + 2, xx_] * .55 + C(90, 30, 70) * .32
    alacran2d(out, x_, y_, s_, e_)
# --- el cazador y su sombra larga
for k in range(34):
    x_, y_ = 140 + k, 253 + int(k * .26)
    for dy_ in range(2 if k < 26 else 1):
        if y_ + dy_ < H and x_ < W: out[y_ + dy_, x_] = out[y_ + dy_, x_] * .5 + C(90, 30, 70) * .36
cazador(out, 132, 252, tinte=(.72, .56, .66), filo=(255, 226, 150), lado=-1)
# polvo de oro en el aire
q = np.random.default_rng(9)
for _ in range(46):
    x_, y_ = int(q.uniform(0, W - 2)), int(q.uniform(HOR - 90, H - 8)); l = int(q.choice([1, 1, 1, 2])); out[y_:y_ + l, x_:x_ + l] = C(*[(255, 236, 160), (255, 204, 110)][int(q.integers(2))])
luzimg = np.zeros((H, W, 3)); luzimg[disco < 34] = C(255, 220, 140); luzimg = np.where(f.hay[..., None], 0, luzimg)
out = brillo(out, luzimg, .55, (3, 9, 22), 14)
vistas(out, 'fotos/desierto' if PRUEBA else 'desierto'); print('listo', round(time.time() - t0, 1))
if PRUEBA:
    for (x_, y_) in ((40, 186), (70, 184), (100, 182), (130, 180), (160, 178), (300, 240), (360, 235), (420, 225)): print((x_, y_), f.mat[y_, x_], np.round(f.p[y_, x_]), round(float(f.t[y_, x_])))
