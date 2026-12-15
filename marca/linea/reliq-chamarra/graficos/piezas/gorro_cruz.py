"""Cruz de espinas (pieza de referencia del estilo): gorro, 9 × 12.5 cm.

Cuatro brazos que salen del centro hacia fuera (así las púas apuntan a las puntas), cada uno
termina en tres agujas; nudo central de lados cóncavos; goteos finos bajo el travesaño."""
from comun import D, np, salida


def cruz_espinas(rng, alto=112, ancho=74, grosor=8.6, cruce=0.31, goteo=True):
    y0, y1 = -alto / 2, alto / 2
    yc = y0 + alto * cruce
    F = []
    for b in ((0, y0 + 3.5), (0, y1 - 3.5), (-ancho / 2 + 3.5, yc), (ancho / 2 - 3.5, yc)):
        a = np.array((0.0, yc)); b = np.array(b, float); d = b - a
        u = d / np.linalg.norm(d); nrm = np.array([-u[1], u[0]])
        a = a - u * grosor * 0.7          # empieza detrás del centro: cruce sin escalones
        cl = D.suave([a, a + d * 0.35 + nrm * 0.6, a + d * 0.7 - nrm * 0.45, b], 30)
        lb = np.linalg.norm(d)
        f, _ = D.espinoso(cl, lambda s: grosor * (1.08 - 0.28 * s), rng, cada=max(8, lb / 6),
                          puntas=(0, 0.30), sin_espinas=(min(0.3, 12 / lb), 0.0))
        F += f
        F += D.punta_partida(b - u * grosor * 0.9, d, grosor * 1.9, grosor * 0.42, n=3, abre=30, rng=rng)
    t = np.linspace(0, 2 * np.pi, 200, endpoint=False); rr = grosor * 1.05
    F.append(np.stack([rr * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 1.6,
                       yc + rr * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 1.6], 1))
    if goteo:
        F += D.goteos(D.suave([(-ancho * 0.36, yc), (ancho * 0.36, yc)], 10), lambda s: grosor * 0.8,
                      rng, cada=9, largo_g=(3.5, 10), ancho_g=0.8)
    return F


if __name__ == '__main__':
    L = D.Lienzo(90, 125, px_mm=12)
    L.poner(cruz_espinas(np.random.default_rng(11)))
    salida(L, 'gorro-cruz', 'Reliq · cruz de espinas (gorro) · 9 × 12.5 cm')
