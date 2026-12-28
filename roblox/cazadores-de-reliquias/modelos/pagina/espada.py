# La espada del icono: hoja ancha de fuego, guarda de oro en V y mango de cuero. Se agarra del origen; la punta va hacia +Z.
from heroe import *
Q = dict(hoja=(255, 150, 24), hoja2=(240, 72, 18), hoja3=(255, 206, 60), nucleo=(255, 244, 170), oro=(250, 190, 62), oro2=(190, 116, 34), oro3=(255, 236, 150), cuero=(96, 54, 40), cuero2=(64, 34, 30), gema=(60, 236, 214), acero=(70, 40, 56))
NQ = {n: i + 1 for i, n in enumerate(Q)}
def espada(largo=62, ancho=11, brilla=True, paleta=None):
    q = dict(Q); q.update(paleta or {}); w, d, h = 31, 9, largo + 26; a = np.zeros((w, d, h), int); c = 15; my = 4
    def caja_(x0, y0, z0, x1, y1, z1, t): a[max(x0, 0):x1 + 1, max(y0, 0):y1 + 1, max(z0, 0):z1 + 1] = NQ[t] if t else 0
    caja_(c - 2, my - 2, 0, c + 2, my + 2, 3, 'oro'); caja_(c - 1, my - 1, -1, c + 1, my + 1, 0, 'oro2')
    for z in range(4, 18): caja_(c - 1, my - 1, z, c + 1, my + 1, z, 'cuero' if z % 4 < 2 else 'cuero2')
    for k in range(13):  # la guarda: una V dispareja
        z = 18 + k * 2 // 3; g = max(1, 3 - k // 5); caja_(c + k - 1, my - 2, z, c + k + 1, my + 2, z + g, 'oro' if k % 4 else 'oro3')
        if k < 10: z = 18 + k; caja_(c - k - 1, my - 2, z, c - k + 1, my + 2, z + g, 'oro' if k % 4 else 'oro3')
    caja_(c - 3, my - 2, 17, c + 3, my + 2, 22, 'oro2'); caja_(c - 1, my - 3, 18, c + 1, my + 3, 21, 'gema')
    r = np.random.default_rng(5)
    for z in range(23, h):
        t = (z - 23) / (h - 24); g = ancho / 2 * (1 - max(0, t - .72) / .28) if t > .72 else ancho / 2 * (.86 + .14 * math.sin(t * 7)); iz, de = g + (1.6 if (z % 9) < 3 else 0) * (t < .8), g + (1.6 if ((z + 4) % 11) < 3 else 0) * (t < .8)
        for x in range(w):
            e = x - c
            if -iz - .5 <= e <= de + .5:
                f = abs(e) / (g + .5); tn = 'nucleo' if f < .16 else ('hoja3' if f < .40 else ('hoja' if f < .74 else 'hoja2')); gr = 1 if f < .75 else 0
                a[x, my - gr:my + gr + 1, z] = NQ[tn]
    br = {NQ[k]: 1 for k in ('hoja', 'hoja2', 'hoja3', 'nucleo', 'gema')} if brilla else {NQ['gema']: 1}
    return vox('espada', a, list(q.values()), .1, (c + .5, my + .5, 11), br, azar=.02, grupo=3)
