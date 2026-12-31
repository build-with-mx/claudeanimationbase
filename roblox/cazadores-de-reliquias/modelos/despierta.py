# El segundo color de cada reliquia, el del Rework II: toma sus estampas ya pintadas (EstFuegoEstalla.png…) y las vuelve a pintar color por
# color (EstFuego2Estalla.png…). La forma no cambia ni un cuadrito: el rival la sigue reconociendo.
#   python despierta.py <carpeta de imágenes> [Familia …]      escribe ahí mismo las nuevas
#   python despierta.py <carpeta> --hoja <salida.jpg> [Familia …]   arriba como son, abajo como quedan
import glob, math, os, sys
import numpy as np
from PIL import Image

# --- color en OKLab: ahí «igual de claro» se ve igual de claro ---
def hx(s): return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))
def lab(c):
    c = np.asarray(c, float) / 255
    r, g, b = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    l, m, s = (float(x) ** (1 / 3) for x in (.41222 * r + .53633 * g + .05145 * b, .21190 * r + .68070 * g + .10740 * b, .08830 * r + .28172 * g + .62998 * b))
    return np.array([.21045 * l + .79362 * m - .00407 * s, 1.97800 * l - 2.42859 * m + .45059 * s, .02590 * l + .78277 * m - .80868 * s])
def rgb(q):
    l, m, s = ((q[0] + a * q[1] + b * q[2]) ** 3 for a, b in ((.39634, .21580), (-.10556, -.06385), (-.08948, -1.29149)))
    c = np.clip([4.07674 * l - 3.30771 * m + .23097 * s, -1.26844 * l + 2.60976 * m - .34132 * s, -.00420 * l - .70342 * m + 1.70761 * s], 0, 1)
    return tuple(int(round(float(x) * 255)) for x in np.clip(np.where(c <= .00313, c * 12.92, 1.055 * c ** (1 / 2.4) - .055), 0, 1))

# Una rampa: colores de oscuro a claro. Sueltos, cada uno va en su propia claridad; en pares, (claridad de origen, color).
def rampa(tonos):
    p = [(a, lab(hx(b))) for a, b in tonos] if isinstance(tonos[0], tuple) else [(float(lab(hx(b))[0]), lab(hx(b))) for b in tonos]
    p.sort(key=lambda q: q[0])
    def f(L):
        if L <= p[0][0]: return p[0][1]
        for (a, x), (b, y) in zip(p, p[1:]):
            if L <= b:
                t = (L - a) / max(1e-6, b - a)
                return x * (1 - t) + y * t
        return p[-1][1]
    return f
# Qué colores toma un grupo: de qué tono a qué tono (grados), con cuánto color por lo menos y entre qué claridades.
def entre(h0, h1, color=0.0, oscuro=0.0, claro=1.01):
    return lambda L, C, h: C >= color and oscuro <= L <= claro and (h0 <= h <= h1 if h0 <= h1 else (h >= h0 or h <= h1))
def todo(L, C, h): return True
def hueso(L, C, h): return C < .11 and 95 <= h <= 130 # las calaveras se quedan de hueso

# De cada familia, (grupo, rampa) en orden; el color que no cae en ninguno se queda como está.
TONOS = {
    # filo azul rey; el acero sigue siendo acero
    'Espada': [(entre(230, 290, .015, .3, .97), ['#343c64', '#53648e', '#7c92b8', '#b2c6de', '#e4eef8']),
               (todo, ['#0a0c34', '#1a2a96', '#2562ee', '#41a9ff', '#86e0ff', '#d2f8ff', '#f8ffff'])],
    # rubí con su mismo oro
    'Lanza': [(entre(260, 320, .05), ['#3a0618', '#a80f36', '#f0304e', '#ff8a92'])],
    # geoda: roca con amatista por dentro
    'Martillo': [(entre(0, 110, .10), ['#5a1690', '#8a34f0', '#b86cff', '#e0a8ff', '#fbe8ff']), (entre(80, 110, .04, .9), ['#f0dcff', '#fdf2ff'])],
    # el alba ya es cielo de día: azul, con su oro y su blanco
    'Alba': [(entre(300, 40, .07, 0, .8), ['#141a5c', '#2c50d0', '#4aa2ff', '#8cdcff'])],
    # el caparazón tornasol: del turquesa al violeta, y el oro se vuelve menta
    'Dagas': [(entre(60, 125, .06), ['#0a3a3c', '#12907e', '#36e0b8', '#a4ffe4', '#f2fffa']),
              (entre(150, 240, .02), ['#180a3e', '#4a1cae', '#8a44f6', '#bc84ff', '#ecd8ff', '#fbf4ff'])],
    # el agua del abismo: verde que brilla, sobre un fondo violeta
    'Marea': [(entre(160, 285, .015), [(.24, '#160a3c'), (.40, '#3a2296'), (.58, '#1e8c86'), (.76, '#38e2a8'), (.88, '#a2ffd8'), (.97, '#f0fff8'), (1, '#ffffff')])],
    # el corazón de la montaña se enciende: el granito arde en ámbar y lo que era ámbar es escarcha
    'Punos': [(entre(230, 310, .02), ['#1c0c08', '#6a2c0c', '#d07414', '#ffac34', '#ffd87c', '#fff2c8', '#ffffff']),
              (entre(40, 110, .04), ['#122a6a', '#2a70e4', '#7cbcff', '#d6edff', '#ffffff'])],
    # primavera: la hoja se vuelve cerezo en flor y la flor, oro y crema
    'Jungla': [(entre(95, 200, .03), ['#2c0a2a', '#8a2264', '#e45aa4', '#ff9ccc', '#ffd8ea', '#fff6fa']),
               (entre(310, 20, .04), ['#5a2a14', '#c8702a', '#ffb84c', '#ffe08c', '#fff6d2', '#ffffff'])],
    # oro macizo: el hierro se vuelve oro y su luz carmesí, blanco de fragua
    'Cadenas': [(entre(335, 45, .04), ['#3a2208', '#a8782c', '#ffdf96', '#fff4d2', '#ffffff']),
                (entre(230, 310, .008), ['#241004', '#6e3a08', '#c8800c', '#ffc132', '#ffe68a', '#fffbe2'])],
    # medianoche: la arena se vuelve cielo de noche y el violeta, luz de luna
    'Tiempo': [(entre(265, 325, .03), ['#2e1c10', '#94642a', '#ffca62', '#ffe8a8', '#fffbec']),
               (entre(325, 110, .02), ['#0a0828', '#2a2888', '#5854e8', '#8c88ff', '#cecbff', '#ffffff'])],
    # arrecife vivo: el nácar se vuelve mar de atardecer (violeta abajo, durazno arriba: roja, el agua parecería sangre) y su chispa de coral, agua marina
    'Tridente': [(entre(335, 70, .035), ['#06303e', '#0f7c92', '#3fd4ea', '#a6f6ff', '#f0ffff']),
                 (entre(200, 315, .008), ['#140e36', '#3e2670', '#7a4aa8', '#c88ad6', '#ffb8a4', '#ffe6d8', '#ffffff'])],
    # guacamaya: el quetzal turquesa se vuelve escarlata con la punta naranja, y su plumón coral, amarillo de sol
    'Serpiente': [(entre(150, 285, .03), [(.2, '#22081a'), (.36, '#74102c'), (.5, '#b01a2a'), (.66, '#dc2c2a'), (.79, '#f4482e'), (.87, '#ff7a3c'), (.97, '#ffe9b8')]),
                  (entre(335, 75, .05), [(.3, '#0a1838'), (.5, '#17407e'), (.62, '#2a78d6'), (.655, '#3a8cf0'), (.675, '#ffb81c'), (.8, '#ffd44a'), (.9, '#ffeca0'), (.98, '#fffbe6')])],
    # del sol a la luna llena: plata y violeta
    'Arco': [(entre(180, 230, .03), ['#1a0a44', '#5a24c0', '#9a5cff']),
             (entre(50, 120, 0, .78), [(.80, '#8fa4e8'), (.88, '#c3d2ff'), (.95, '#eef3ff'), (1, '#ffffff')])],
    # fuego de almas
    'Guadana': [(todo, [(.19, '#060a1e'), (.35, '#10264e'), (.57, '#1470b8'), (.59, '#18a8c8'), (.70, '#34e0e4'), (.86, '#b0fbff'), (.98, '#f4ffff')])],
    # el dragón de jade se vuelve de oro, con la melena carmesí
    'Dragon': [(entre(220, 270, .03), ['#2e0a10', '#a01a18', '#f0481c']), (entre(150, 180, .015), ['#ffa21c', '#ffc93c', '#ffeb94', '#fffbe4'])],
    # tan caliente que arde azul
    'Fuego': [(todo, ['#07071c', '#0f1c6e', '#1f4fe0', '#2f95ff', '#62d2ff', '#b8f4ff', '#f4feff'])],
    # aurora boreal
    'Hielo': [(todo, [(.23, '#1a0a4e'), (.41, '#5a1cb8'), (.59, '#b53cf2'), (.77, '#ff80e4'), (.89, '#9deeff'), (.96, '#e2fdff'), (1, '#ffffff')])],
    # el rayo rojo de las tormentas altas
    'Rayo': [(entre(260, 300, .03), [(.20, '#22060e'), (.34, '#5a0c1c'), (.48, '#a8142c'), (.61, '#e82c44'), (.77, '#ff94a0'), (.92, '#ffdfe2')]),
             (entre(50, 110, .05, .8), [(.83, '#ff8a5c'), (.91, '#ffd0b0'), (.97, '#fff2e8')])],
    # las runas se encienden de turquesa, como las del Guardián
    'Runas': [(entre(30, 110, .095), ['#06343a', '#0a6a70', '#0fb0a4', '#2ee6cc', '#8cfce8', '#e4fff9'])],
    # la maldición madura: púrpura, con el oro y la arena de siempre
    'Maldicion': [(hueso, [(.59, '#7d6c8a'), (.75, '#b6a8a6'), (.87, '#dcd2b2'), (.95, '#f6eece'), (1, '#fffcf0')]),
                  (entre(100, 240, .03), [(.24, '#150828'), (.38, '#34106e'), (.57, '#5a18b8'), (.75, '#8026e8'), (.88, '#b25cff'), (.95, '#e0a4ff'), (.99, '#fbeaff')])],
    # eclipse total: sólo queda la corona del sol alrededor de lo negro
    'Sombra': [(entre(270, 325, .02, .2), [(.23, '#2a0c06'), (.31, '#5e1606'), (.35, '#8e2606'), (.48, '#e85c10'), (.62, '#ffb224'), (.78, '#fff0a0'), (.95, '#fffdf0')]),
               (entre(270, 325, 0, 0, .2), ['#07050c', '#0d0a12'])],
    # una estrella que revienta
    'Cosmos': [(entre(270, 300, .03), [(.17, '#200624'), (.25, '#38083a'), (.33, '#640f58'), (.58, '#e0206e')]), (entre(300, 330, .05), ['#ff4f9a']),
               (entre(200, 262, .02), [(.69, '#ff9a3a'), (.86, '#ffdc70'), (.95, '#fff6d0')])],
}
# Lo que se tiende en el piso nunca va de rojo: rojo en el piso es «aquí va a caer un golpe».
EN_PISO = {
    'Lanza': [(entre(260, 320, .05), ['#1e0c14', '#4c1a28', '#a8465a', '#ffb0b4'])],
    'Tridente': [(entre(335, 70, .035), ['#5a3a34', '#c89a8c', '#ffe0d2', '#fff8f2']),
                 (entre(200, 315, .008), ['#062430', '#0e4a5c', '#1f8ea2', '#58d8e6', '#b6f6fb', '#f0ffff'])],
    'Serpiente': [(entre(150, 285, .03), ['#0a1838', '#17407e', '#2a78d6', '#66b4ff', '#bfe4ff', '#f6fcff']),
                  (entre(335, 75, .05), ['#4a2a06', '#b07810', '#ffc83c', '#ffe68a', '#fffbe0'])],
    'Dragon': [(entre(220, 270, .03), ['#1c100c', '#4a2412', '#9a5418']), (entre(150, 180, .015), ['#ffa21c', '#ffc93c', '#ffeb94', '#fffbe4'])],
    'Rayo': [(entre(260, 300, .03), [(.20, '#14080e'), (.34, '#2e121c'), (.48, '#5c2836'), (.61, '#e87c8a'), (.77, '#ffb8c0'), (.92, '#ffeaec')]),
             (entre(50, 110, .05, .8), [(.83, '#ffc0a0'), (.91, '#ffe0cc'), (.97, '#fff6f0')])],
}
PISO = ('Sello', 'Huella')
# Dibujos con su propia rampa: la nube del rayo rojo es de tormenta, casi negra (roja entera parecía un hongo).
SUELTAS = {
    ('Rayo', 'Nube'): [(entre(260, 300, .03), [(.20, '#0c0910'), (.34, '#1f1420'), (.48, '#3c1e2c'), (.61, '#84283a'), (.77, '#ff94a0'), (.92, '#ffdfe2')]), TONOS['Rayo'][1]],
}
# El reventón de las runas es el del Guardián (ver Estampas.luau).
PRESTADA = {('Runas', 'Estalla'): 'EstGuardianEstalla'}

def cambia(c, grupos):
    q = lab(c)
    L, C, h = float(q[0]), math.hypot(q[1], q[2]), math.degrees(math.atan2(q[2], q[1])) % 360
    for cabe, tonos in grupos:
        if cabe(L, C, h): return rgb(rampa(tonos)(L))
    return c
def pinta(im, familia, pieza):
    grupos = SUELTAS.get((familia, pieza)) or (EN_PISO.get(familia) if pieza in PISO else None) or TONOS[familia]
    a = np.array(im.convert('RGBA'))
    colores, cual = np.unique(a[..., :3].reshape(-1, 3), axis=0, return_inverse=True)
    nuevos = np.array([cambia(tuple(int(x) for x in c), grupos) for c in colores], np.uint8)
    a[..., :3] = nuevos[cual.reshape(-1)].reshape(a[..., :3].shape)
    return Image.fromarray(a)
def piezas(carpeta, familia):
    for ruta in sorted(glob.glob(os.path.join(carpeta, f'Est{familia}[A-Z]*.png'))):
        pieza = os.path.basename(ruta)[3 + len(familia):-4]
        otra = PRESTADA.get((familia, pieza))
        yield os.path.join(carpeta, otra + '.png') if otra else ruta, pieza

def hoja(carpeta, salida, familias):
    lado, filas = 128, []
    for f in familias:
        filas.append([(p, im, pinta(im, f, p)) for p, im in ((p, Image.open(r).convert('RGBA')) for r, p in piezas(carpeta, f)) if p not in ('Bocanada', 'Estela')])
    H = Image.new('RGB', (max(map(len, filas)) * lado, len(filas) * lado * 2), (74, 96, 58))
    for i, fila in enumerate(filas):
        for k, (p, antes, ahora) in enumerate(fila):
            for z, im in enumerate((antes, ahora)):
                if p not in PISO: # una hoja de 4×4 cuadros: se enseña uno de en medio
                    c = im.width // 4
                    im = im.crop((2 * c, c, 3 * c, 2 * c))
                im = im.resize((lado - 4, lado - 4), Image.NEAREST)
                H.paste(im, (k * lado + 2, (i * 2 + z) * lado + 2), im)
    H.save(salida, quality=90)
    print(salida, H.size)

if __name__ == '__main__':
    carpeta, resto = sys.argv[1], sys.argv[2:]
    if resto and resto[0] == '--hoja':
        hoja(carpeta, resto[1], resto[2:] or list(TONOS))
    else:
        for f in resto or TONOS:
            n = 0
            for ruta, p in piezas(carpeta, f):
                pinta(Image.open(ruta), f, p).save(os.path.join(carpeta, f'Est{f}2{p}.png'), optimize=True)
                n += 1
            print(f, n)
