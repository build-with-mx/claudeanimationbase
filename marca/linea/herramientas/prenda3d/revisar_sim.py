"""Revisa una simulación antes de seguir: ¿la tela quedó cruzada o un puño doblado?

Uso: python3 revisar_sim.py <carpeta_sim> [mapa.png]

Lee prenda.obj y uv.json y dice:
 · frente y espalda: en cuántos tramos la tela se regresa sobre sí misma al recorrerla de lado a lado, de la
   sisa al bajo (0 = bien; el pliegue que tuvo la espalda daba 14) y, como dato, cuánto mide en línea recta
   la franja central de 240 mm de tela en su fila más arrugada (una caída normal da 200 a 230 mm; la del
   pliegue daba 170);
 · puños: qué parte mira hacia afuera (100 % = bien; menos de 95 % = doblado o metido en la manga);
 · todas las piezas: triángulos volteados respecto a la tela que los rodea. En axilas y mangas son los
   pliegues normales del brazo; en el frente o la espalda, lejos de la sisa, son un defecto.
Con [mapa.png] dibuja en el patrón dónde están esos triángulos.
Termina con BIEN o REVISAR (y código de salida 1), para poder usarlo en una cadena de comandos.
"""
import sys, os, json
import numpy as np

D = sys.argv[1]
V = []; UV = []; F = []; G = []; nombres = []
for ln in open(os.path.join(D, 'prenda.obj')):
    p = ln.split()
    if not p: continue
    if p[0] == 'v': V.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': UV.append([float(x) for x in p[1:3]])
    elif p[0] == 'o': nombres.append(p[1])
    elif p[0] == 'f':
        F.append([int(q.split('/')[0]) - 1 for q in p[1:4]]); G.append(len(nombres) - 1)
V = np.array(V); UV = np.array(UV); F = np.array(F); G = np.array(G)
islas = {i['name']: i for i in json.load(open(os.path.join(D, 'uv.json')))['islands']}
avisos = []

def pieza(nombre):
    """triángulos de la pieza y posición de cada vértice en el patrón (mm)"""
    e = islas[nombre]; u0, v0 = e['offset']; s = e['scale']
    T = F[G == nombres.index(nombre.replace(' ', '_'))]
    return T, (UV - np.array([u0, v0])) / s, e['size_mm']

# 1) frente y espalda: filas del patrón, del bajo a la sisa
for nombre in ('Frente', 'Espalda'):
    if nombre not in islas: continue
    T, P2, (w, h) = pieza(nombre); idx = np.unique(T); lx = P2[idx, 0] - w / 2; ly = P2[idx, 1]; Q = V[idx]
    regresos = 0; cuerda = 1e9
    for yy in np.arange(20, 0.65 * h, 40):
        fila = []
        for x in np.arange(-150, 151, 10):
            k = (np.abs(ly - yy) < 9) & (np.abs(lx - x) < 9)
            fila.append(Q[k].mean(0) if k.any() else np.full(3, np.nan))
        fila = np.array(fila); dx = np.diff(fila[:, 0]); sentido = np.sign(np.nansum(dx))
        regresos += int((dx * sentido < -0.5).sum())
        cuerda = min(cuerda, np.linalg.norm(fila[27] - fila[3]))
    print('%-8s tramos donde la tela se regresa: %2d | la franja central de 240 mm mide %3.0f mm en línea recta  %s'
          % (nombre, regresos, cuerda, 'REVISAR' if regresos else 'bien'))
    if regresos: avisos.append(nombre + ': la tela está doblada sobre sí misma')

# 2) puños: ¿miran hacia afuera?
for nombre in islas:
    if not nombre.lower().startswith('pu'): continue
    T, _, _ = pieza(nombre); P = V[T]; n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    afuera = 100 * (((P.mean(1) - V[np.unique(T)].mean(0)) * n).sum(1) > 0).mean()
    print('%-8s mira hacia afuera el %3.0f %%  %s' % (nombre, afuera, 'bien' if afuera >= 95 else 'REVISAR'))
    if afuera < 95: avisos.append(nombre + ': puño doblado o metido en la manga')

# 3) triángulos volteados respecto a la tela de alrededor (120 mm en el patrón)
dibujo = None
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    grandes = [n for n in islas if islas[n]['size_mm'][0] > 250]
    dibujo = Image.new('RGB', (int(sum(islas[n]['size_mm'][0] + 20 for n in grandes)) + 10, int(max(islas[n]['size_mm'][1] for n in grandes)) + 40), (255, 255, 255))
    lapiz = ImageDraw.Draw(dibujo); ox = 10; alto = dibujo.size[1] - 10
for nombre in islas:
    T, P2, (w, h) = pieza(nombre); c2 = P2[T].mean(1)
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); ref = np.empty_like(n)
    for i in range(len(T)): ref[i] = n[((c2 - c2[i]) ** 2).sum(1) < 120 ** 2].sum(0)
    mal = (n * ref).sum(1) < 0
    print('%-15s triángulos volteados %4d de %5d' % (nombre, mal.sum(), len(T)))
    if dibujo is not None and w > 250:
        for i in range(len(T)):
            lapiz.polygon([(ox + P2[j, 0], alto - P2[j, 1]) for j in T[i]], fill=(230, 40, 40) if mal[i] else (228, 228, 228), outline=(180, 180, 180))
        lapiz.text((ox, 4), nombre, fill=(0, 0, 0)); ox += int(w) + 20
if dibujo is not None: dibujo.save(sys.argv[2])

print('REVISAR: ' + '; '.join(avisos) if avisos else 'BIEN: sin cruces en frente y espalda, puños hacia afuera')
sys.exit(1 if avisos else 0)
