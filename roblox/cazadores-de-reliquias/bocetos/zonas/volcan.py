# Postal 3: el volcan. Manda el morado casi negro del basalto y UNA sola linea de lava: baja del crater,
# pasa por la rendija de la puerta del templo tallada en la roca, baja la escalinata y se va por el llano.
import sys
from motor import *
from motor import _caja3
from cazador2d import cazador, salamandra2d
PRUEBA = len(sys.argv) > 1
NX, NY, NZ = 400, 560, 226
BASALTO, TALLA, PUERTA, LAVA, OBSI, OJO, COLUMNA, BRASA = 1, 2, 3, 4, 5, 6, 7, 8
m = Mundo(NX, NY, NZ)
X, Y = np.mgrid[0:NX, 0:NY].astype(float)
CX, CY, YF, UMB = 200, 345, 180, 50   # centro del cono, plano de la fachada, altura del umbral
r = np.hypot(X - CX, Y - CY); ang = np.arctan2(Y - CY, X - CX)
surco = ruido((1, 720), 26, 3, 3)[0][((ang + math.pi) / (2 * math.pi) * 719).astype(int)]
n1 = ruido((NX, NY), 60, 4, 3)
cono = 212 * np.clip(1 - r / 280, 0, 1) ** 1.85 * (1 + (surco - .5) * .30 * np.clip(r / 120, 0, 1)) + n1 * 5 * np.clip(r / 60, 0, 1)
borde = 168 + ruido((NX, NY), 9, 5, 2) * 12; cono = np.where(r < 24, np.minimum(cono, borde - (24 - r) * 1.6), cono)
h = 12 + ruido((NX, NY), 90, 6, 3) * 2.2 + cono
h = np.where((np.abs(X - CX) < 23) & (Y >= YF) & (Y < YF + 20), np.maximum(h, UMB + 28 - ((X - CX) / 23) ** 2 * 12 - np.clip(Y - YF - 10, 0, 40) * .8), h)  # el fronton de roca donde se tallo la puerta
h = np.where((np.abs(X - CX) < 26) & (Y < YF) & (Y > YF - 9), np.minimum(h, UMB - 1), h)  # el corte delante de la fachada
h = np.clip(h, 2, NZ - 1); m.terreno(h, BASALTO)
# --- la fachada: podio, escalinata, marcos escalonados y la puerta cerrada con su rendija de lava
m.caja(CX - 25, CX + 25, YF - 7, YF, 0, UMB, TALLA)
for k in range(5): m.caja(CX - 10, CX + 10, YF - 7 - (k + 1) * 3, YF - 7 - k * 3, 0, UMB - 2 * (k + 1) + 1, TALLA)  # escalones
def arco(X_, Z_, ancho, alto, pasos=5):  # arco falso: se cierra por escalones hacia arriba
    t = np.clip((Z_ - UMB) / alto, 0, 1); k = np.floor(np.clip((t - .45) / .55, 0, 1) * pasos) / pasos; return (np.abs(X_ - CX) < ancho * (1 - k * .86)) & (Z_ >= UMB) & (Z_ < UMB + alto)
for k, (ancho, z_a, z_b) in enumerate(((25, 0, 21), (18, 21, 27), (12, 27, 30))): m.caja(CX - ancho, CX + ancho, YF - 4 + k, YF + 8, UMB + z_a, UMB + z_b, TALLA)  # el muro tallado, en tres cuerpos
for k, (ancho, alto, sale) in enumerate(((15, 24, 5), (12.5, 21.5, 6), (10, 19, 7))):  # tres marcos, cada uno mas salido
    m.forma((CX - 60, CX + 60, YF - sale, YF + 2, UMB, UMB + 70), lambda X_, Y_, Z_: arco(X_, Z_, ancho, alto), TALLA)
m.forma((CX - 60, CX + 60, YF - 8, YF + 3, UMB, UMB + 70), lambda X_, Y_, Z_: arco(X_, Z_, 7, 17), 0)
m.forma((CX - 60, CX + 60, YF - 2, YF + 3, UMB, UMB + 70), lambda X_, Y_, Z_: arco(X_, Z_, 7, 17), PUERTA)
m.caja(CX - 1, CX + 1, YF - 3, YF + 3, UMB, UMB + 15, LAVA)  # la rendija
for k in (-3, -2, 2, 3): m.caja(CX + k * 5 - 1, CX + k * 5 + 1, YF - 4, YF - 1, UMB + 23, UMB + 25, 0)  # nichos cuadrados, sueltos
# --- la linea de lava: del crater a la fachada, y de la puerta al llano
def canal(xs, ys, ancho):
    for x_, y_ in zip(xs, ys):
        for dx_ in np.arange(-ancho / 2, ancho / 2 + .01, .5):
            xi, yi = int(round(x_ + dx_)), int(round(y_))
            if 0 <= xi < NX and 0 <= yi < NY:
                col = m.g[xi, yi]; top = np.nonzero(col)[0]
                if len(top):
                    z = top.max(); t2 = np.nonzero(m.g[xi, max(yi - 1, 0)])[0]; cae = max(0, z - (t2.max() if len(t2) else 0)); col[max(z - 1 - cae, 0):z + 1] = LAVA
ys = np.arange(YF + 9, CY - 14, .5); canal(CX + 3.5 * np.sin((ys - YF) / 21.) * np.clip((ys - YF - 20) / 30, 0, 1) * np.clip((CY - 30 - ys) / 20, 0, 1), ys, 2.6)
ys = np.arange(YF - 7, YF - 24, -.5); canal(np.full(len(ys), CX), ys, 2.2)
m.caja(CX - 1, CX + 1, YF - 8, YF - 2, UMB - 1, UMB, LAVA)
ys = np.arange(YF - 23, 0, -.5); canal(CX + 16 * np.sin((YF - 40 - ys) / 30.) * np.clip((YF - 24 - ys) / 40, 0, 1), ys, 3.0)
# --- columnas de basalto (de seis lados) a los costados
suelo = lambda x, y: h[int(np.clip(x, 0, NX - 1)), int(np.clip(y, 0, NY - 1))]
def columnas(cx, cy, n, alto, sem, radio=7.0):
    q = np.random.default_rng(sem)
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            x_, y_ = cx + (i + (j % 2) * .5) * radio * 1.74, cy + j * radio * 1.5; d = math.hypot(x_ - cx, (y_ - cy) * 1.3) / (n * radio * 1.6)
            if d > 1 or q.random() < .12: continue
            a = alto * (1 - d ** 1.5) * q.uniform(.55, 1.0) + 3
            m.local((x_, y_, suelo(x_, y_) - 3), ejes_inclinados(0, 0), (radio + 2, radio + 2, a + 8), lambda U, V, W: prisma(U, V, W, radio * .98, a + 3, 6, 0, 0), COLUMNA)

# --- la salamandra de obsidiana, encima de las columnas de la derecha
def salamandra(cx, cy, cz, giro, e=1.0):
    c, s_ = math.cos(giro), math.sin(giro); P = lambda u, v, w: np.array([cx + (u * c - v * s_) * e, cy + (u * s_ + v * c) * e, cz + w * e])
    lomo = curva([P(-30, 6, 2.5), P(-22, -3, 2.5), P(-13, 3, 3), P(-5, -2, 4), P(4, 1, 5), P(11, 0, 7), P(16, -1, 10)], 8); m.tubo(lomo, [.8 * e, 1.6 * e, 2.6 * e, 3.6 * e, 3.8 * e, 3.2 * e, 2.6 * e], OBSI)
    m.bola(P(19, -1, 11.5), 3.4 * e, OBSI, (1.5, 1.1, .8)); m.tubo([P(20, -1, 11.5), P(25, -1, 11)], [2.6 * e, 1.6 * e], OBSI)
    for sg in (1, -1):
        m.tubo([P(9, sg * 2, 6), P(11, sg * 7, 5), P(13, sg * 8, 0)], [1.5 * e, 1.3 * e, 1.3 * e], OBSI); m.tubo([P(-5, sg * 2, 4), P(-7, sg * 7, 4), P(-4, sg * 9, 0)], [1.6 * e, 1.3 * e, 1.3 * e], OBSI)
        m.bola(P(21.5, sg * 2.6 - 1, 13), 1.1 * e, OJO)
    for k, (u, v_, w) in enumerate(((-18, -1, 4.6), (-11, 2, 5.8), (-5, -1.5, 7.6), (1, .5, 8.6), (7, .5, 9.6), (12.5, 0, 11.6))): m.bola(P(u, v_, w), 1.25 * e, BRASA, (1.5, 1, 1))
    for k, u in enumerate(()): pt = P(u, (3, -1.5, .5, 1, 0)[k], (5.5, 7, 8, 9.5, 11.5)[k]); m.tubo([pt, pt + np.array([0, 0, 3.5 * e])], [1.4 * e, .5 * e], OBSI)


# --- la foto
cam = Camara((196, 4, 33), (200, 300, 82), 40)
luz_dir = np.array([-.50, -.30, .80]); luz_dir /= np.linalg.norm(luz_dir)
opaco = np.zeros(256, np.float32); opaco[1:] = 1
t0 = time.time(); S8 = luz_de_sol(m.g, luz_dir, opaco, .05); solido = np.ones(256, bool); solido[0] = False
dn = densidad(m.g, solido, 1); dn2 = densidad(m.g, solido, 4); grad = np.gradient(dn2 * .5 + dn * .5)
esl = np.zeros(256, bool); esl[LAVA] = True; calor = _caja3(_caja3(densidad(m.g, esl, 2), 3), 6)  # cuanta lava hay cerca de cada lugar
f = Foto(m, cam); print('rayos', round(f.seg, 1))
v = f.luz(m, luz_dir, S8, dn, dn2, amb=.30, sol=.62, cielo=(.4, .7, 1.0), grad=grad, liso=.35, ao=.8, ao2=.6)
vt, som = luz_lisa(f, h, S8, luz_dir, .09, .50, .08); v = np.where(f.mat == BASALTO, vt * .7 + v * .3, v); v = v * (.72 + .28 * np.clip((f.t - 40) / 200, 0, 1))
qc = np.clip((f.celda + f.n.astype(int) * 2) // 2, 0, np.array(calor.shape) - 1); cal = calor[qc[..., 0], qc[..., 1], qc[..., 2]]
SOMBRA, LUZ = (10, 4, 24), (190, 150, 230)
R = {BASALTO: rampa((38, 22, 62), SOMBRA, LUZ, 6, .22, 1.5, .7, .35), TALLA: rampa((112, 80, 158), SOMBRA, LUZ, 6, .26, 1.45, .7, .4), PUERTA: rampa((26, 14, 44), SOMBRA, LUZ, 4, .3, 1.3),
     COLUMNA: rampa((58, 38, 92), SOMBRA, LUZ, 6, .22, 1.6, .7, .4), OBSI: rampa((30, 22, 60), (6, 4, 20), (200, 190, 255), 6, .12, 2.6, .7, .6), BRASA: rampa((255, 150, 40), (255, 110, 30), (255, 230, 140), 2, 1, 1), OJO: rampa((255, 190, 60), (255, 150, 40), (255, 240, 160), 2, 1, 1)}
g = f.grano(); img = np.zeros((H, W, 3))
for k, rp in R.items():
    q = f.mat == k
    if q.any(): img[q] = tonos(v, rp, g, jit=(.28 if k in (BASALTO, COLUMNA) else .18), tr=.4)[q]
# la lava: centro amarillo, costra anaranjada y roja
gl = f.grano(); lava = tonos(.35 + gl * .75, np.array([(214, 60, 20), (255, 120, 24), (255, 170, 40), (255, 222, 96), (255, 246, 190)]) / 255., None, tr=.3); es_lava = f.mat == LAVA; img = np.where(es_lava[..., None], lava, img)
# el calor pinta de naranja lo que esta junto a la lava
ca = escalones(np.clip(cal * 26, 0, 1) ** .8, 4, .6) * ~es_lava * f.hay
img = img + (C(255, 120, 40) - img) * (ca * .62)[..., None]

# --- el cielo: morado de ceniza, mas claro abajo; humo que sale del crater
yy, xx = np.mgrid[0:H, 0:W]; HOR = int(cam.donde(cam.o + np.array([0, 1000., 0]))[1]); kx, ky, _ = cam.donde((CX, CY, 12 + 172)); kx, ky = int(kx), int(ky)
t = np.clip(yy / (HOR + 2), 0, 1) - np.clip(1 - np.hypot(xx - kx, (yy - ky) * 1.2) / 150, 0, 1) * -.25
cielo = degrada(escalones(t, 16, .55), [(16, 8, 34), (24, 12, 48), (36, 18, 66), (54, 26, 86), (78, 38, 108), (104, 54, 128)])
g_ = np.clip(1 - np.hypot(xx - kx, (yy - ky) * 1.4) / 64, 0, 1) ** 1.5; cielo = cielo + escalones(g_, 6, .4)[..., None] * C(255, 104, 36) * .62
q = np.random.default_rng(5)
for _ in range(60): x_, y_ = int(q.uniform(0, W)), int(q.uniform(0, HOR * .5)); cielo[y_, x_] = C(*[(150, 120, 190), (100, 76, 150)][int(q.integers(2))])
hn = ruido((H, W), 14, 21, 3); humo = np.zeros((H, W), bool); th = np.full((H, W), 9.)
for i in range(46):  # bolas de humo que suben, se ensanchan y se van hacia la izquierda
    s_ = i / 45; cx_, cy_, r_ = kx - 190 * s_ ** 1.3, ky - 5 - 30 * s_ ** .6, 4 + 17 * s_ ** .8; dd = np.hypot((xx - cx_) / 1.3, yy - cy_) / r_ + (hn - .5) * .5
    q = dd < 1; humo |= q; th = np.where(q, np.minimum(th, s_ * 1.0 + .02 - (yy - cy_) / r_ * .22 + (dd > .72) * .08), th)
cielo = np.where(humo[..., None], degrada(escalones(np.clip(th, 0, 1), 7, .5), [(255, 176, 70), (246, 112, 56), (188, 70, 80), (104, 46, 98), (58, 30, 84), (44, 22, 68), (32, 16, 54)]), cielo)
# sierra lejana
perfil = HOR + 1 - (ruido((1, W + 8), 60, 31, 4)[0, :W] ** 1.4 * 30).astype(int); cielo = np.where((yy >= perfil[None, :])[..., None], C(44, 22, 72), cielo)
# --- bruma morada, contorno y juntar
dist = np.where(f.hay, f.t, 1e4); nie = escalones(np.clip(1 - np.exp(-np.maximum(dist - 120, 0) / 520), 0, 1) * .36, 7, .5) * ~es_lava
cont = f.contorno(.05, f.mat) & ((f.mat != BASALTO) | f.contorno(.4)) & ~es_lava; img = np.where(cont[..., None], img * .35 + C(8, 2, 20) * .5, img)
img = img + (C(50, 24, 82) - img) * nie[..., None]
out = sobre(cielo, img, f.hay.astype(float))
filo = f.hay & ~np.roll(f.hay, (1, 1), (0, 1)) & ~es_lava; out = np.where(filo[..., None], out + (C(150, 110, 200) - out) * .45, out)
luzimg = np.where(es_lava[..., None], lava, 0) * 1.0; luzimg[f.mat == OJO] = C(255, 170, 50); luzimg[f.mat == BRASA] = C(255, 140, 40)
es_s = np.isin(f.mat, (OBSI,)); fs_ = es_s & ~np.isin(np.roll(f.mat, (1, 1), (0, 1)), (OBSI, BRASA, OJO)); out = np.where(fs_[..., None], C(255, 150, 50), out)  # el filo de brasa de la salamandra
boca = (np.hypot((xx - kx) / 1.6, yy - ky - 1) < 5) & ~f.hay; luzimg[boca] = C(255, 150, 50); out = np.where(boca[..., None], C(255, 196, 90), out)
for k in range(70): out[224:226, 318 + k] = out[224:226, 318 + k] * .5
salamandra2d(out, 352, 223, 1.3)
cazador(out, 188, 252, tinte=(.62, .50, .78), filo=(255, 150, 60), lado=1, luz=luzimg)
q = np.random.default_rng(12)
for _ in range(34):  # chispas
    x_, y_ = int(np.clip(q.normal(250, 60), 0, W - 2)), int(q.uniform(60, H - 20)); out[y_, x_] = C(*[(255, 200, 90), (255, 130, 40)][int(q.integers(2))])
out = brillo(out, luzimg, .8, (2, 6, 16), 14)
vistas(out, 'fotos/volcan' if PRUEBA else 'volcan'); print('listo', round(time.time() - t0, 1))
