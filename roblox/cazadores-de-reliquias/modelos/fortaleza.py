"""La fortaleza del Señor de la Guerra: ciudadela con su casco colosal, eclipse, murallas, torres, puerta, campo sitiado y emblema del piso. Un modelo: `Fortaleza`.

Uso: fortaleza.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Fortaleza.glb/.json con todo)
     fortaleza.py revisar [tmp]                 (lee el .glb ya escrito y comprueba medidas, pasos libres, planos, orillas, topes, nombres y colores)
Con lista de piezas escribe en sal/Fortaleza_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: la misma de `Gigantes`: crece ×2 en el juego; un cubito = 1/4 de stud DEL JUEGO. Todo se escribe en studs del juego; frente −Z, y = 0 el suelo.
Lo que va pegado a un muro tiene la espalda en z = 0 y sale hacia −Z (sin caras atrás). Herramientas de gigantes.py (se importan, no se copian)."""
import copy
import sys
import math
import gigantes as GI
from gigantes import *

# ───────────── materiales: claros, porque la luz de esa arena es morada y muy oscura ─────────────
material("piedraF", Material(["#2E2639", "#3F354B", "#52465F", "#665972", "#7A6C85", "#8E7F99", "#A293AC", "#B8A9C0", "#CEC0D4"], 4, 0, 0.95, 0.42, 0.8))      # la piedra de la fortaleza
material("piedraT", Material(["#332537", "#473447", "#5C4659", "#725A6B", "#88707F", "#9D8593", "#B29BA6", "#C6B1B9", "#DAC8CC"], 4, 0, 0.95, 0.42, 0.8))      # la misma, más tibia (sillares sueltos)
material("piedraC", Material(["#3A2F44", "#524459", "#6B5B70", "#857487", "#9E8D9E", "#B5A5B2", "#CABBC4", "#DDD0D5", "#EEE4E6"], 4, 0, 0.95, 0.42, 0.9))      # clara: cordones, cornisas, marcos
material("rocaN", Material(["#241C2E", "#33293F", "#443851", "#574965", "#6B5C79", "#80708E", "#9686A3"], 3, 0, 1.0, 0.7, 0.9))                              # islotes
material("yelmoF", Material(["#1B1830", "#28233F", "#383253", "#4A446A", "#5E5981", "#76729A", "#9491B3", "#B6B4CC", "#D8D6E4"], 4, 0.25, 0.5, 0.32, 1.1))      # hierro azul del casco
material("bronceF", Material(["#2A1414", "#4A2416", "#6E3B1C", "#945628", "#B67638", "#D0964E", "#E4B66E", "#F2D597", "#FBEBC0"], 4, 0.2, 0.55, 0.45, 1.0))
material("oroF", Material(["#4A2A10", "#7A4A1A", "#A86E28", "#D0963E", "#E2AC54", "#F0C672", "#F9DF9C"], 4, 0.15, 0.6, 0.35, 0.7))                             # hilo del pendón
material("huesoF", Material(["#3B2A2C", "#5C4438", "#80634C", "#A38566", "#C2A584", "#D9C2A2", "#EBDABE", "#F8EDD8"], 4, 0, 0.9, 0.45, 0.9))
material("telaM", Material(["#1C0B38", "#2C1254", "#3E1B74", "#512590", "#6430AA", "#7A45C2", "#9562D6", "#B389E8", "#D2B5F5"], 4, 0, 0.95, 0.35, 0.7))
material("maderaF", Material(["#23141A", "#3A2222", "#55332A", "#704834", "#8B5F42", "#A57A54", "#BF986C", "#D6B88C"], 4, 0, 0.95, 0.5, 0.9))
material("quemadaF", Material(["#1A141D", "#271E26", "#372B31", "#4A3A3F", "#5F4C4F", "#766163", "#927C7B"], 3, 0, 1.0, 0.6, 0.9))
material("hierroF", Material(["#1C1926", "#2B2838", "#3E3A4E", "#535066", "#6B6980", "#87869C", "#A7A7BA", "#CACAD8"], 3, 0.25, 0.55, 0.45, 1.1))
material("cuerdaF", Material(["#3E2A24", "#5C4234", "#7C5E46", "#9A7A5A", "#B69670", "#CEB28A", "#E2CCA6"], 3, 0, 0.95, 0.4, 0.7))
material("oxidoF", Material(["#2A1714", "#43251B", "#5E3623", "#7A4A2E", "#93603C", "#AB784E"], 3, 0, 1.0, 0.8, 0.7))
material("tibiaF", Material(["#35263A", "#503645", "#6E4A52", "#8E625F", "#AE7E6D", "#CC9C7E", "#E6BE98", "#F8DFB8"], 3, 0, 0.95, 0.35, 0.6))                              # piedra que recibe la luz de una ventana
material("huecoF", Material(["#120D1A", "#1A1324", "#241A30", "#30233E", "#3E2F4E"], 2, 0, 1.0, 0.4, 0.3))                                                     # hendiduras y cuencas
material("eclipseF", Material(["#0A0613", "#110A1F", "#190F2C", "#22153A", "#2D1D4A", "#3B285E", "#4D3776"], 2, 0, 1.0, 0.5, 0.5))
# incrustaciones del piso: medios tonos apagados (encima se tienden los avisos de los ataques)
material("bronceV", Material(["#3E2C33", "#523A38", "#694A3F", "#815D48", "#997253", "#AF8762", "#C29C75", "#D2B08A"], 4, 0.1, 0.8, 0.4, 0.4))
material("bronceO", Material(["#241A24", "#33252B", "#432F30", "#543B37", "#66493F", "#795A4A", "#8D6D58"], 3, 0.1, 0.8, 0.4, 0.4))
material("telaV", Material(["#38265A", "#48326E", "#5A4182", "#6C5295", "#8068A6", "#957FB6"], 3, 0, 0.95, 0.35, 0.3))
material("cobreV", Material(["#3A1E24", "#50282A", "#69352F", "#824436", "#9A563F", "#B06A4C"], 3, 0, 0.9, 0.35, 0.3))
material("eclA", Material(luz="#FF9C42", derrame=0, fuerza=0.0))
material("eclB", Material(luz="#C8401E", derrame=0, fuerza=0.0))
material("ascuaE", Material(luz="#B23A14", derrame=2, fuerza=0.3))
MURO = ("piedraF", "piedraT")
CLARA = ("piedraC",)
PIEDRA_F = MURO + CLARA + ("rocaN",)
LENA = ("maderaF", "quemadaF")
TODO_F = PIEDRA_F + ("yelmoF", "bronceF", "oroF", "huesoF", "telaM", "maderaF", "quemadaF", "hierroF", "cenizaG")
VAR_F = (-1.3, -0.8, -0.35, 0.0, 0.35, 0.8, 1.15)
SEIS = CUATRO + ("arriba", "abajo")


# ───────────── herramientas ─────────────
def solo_(L, *lados):
    """Sólo se escriben las caras de esos lados."""
    return sin_caras(L, *[q for q in SEIS if q not in lados])


def sin_orilla(L, *lados):
    """De esos lados quita sólo las caras del plano de más afuera (las que quedan metidas en otra parte); las otras, como la de abajo de una cornisa, se quedan."""
    for lado in lados:
        eje, mas = dict(izq=(0, 0), der=(0, 1), abajo=(1, 0), arriba=(1, 1), frente=(2, 0), atras=(2, 1))[lado]
        hay = np.where((L.m > 0).any(tuple(e for e in range(3) if e != eje)))[0]
        M = np.zeros(L.m.shape, bool)
        M[tuple(slice(None) if e != eje else int(hay[-1] if mas else hay[0]) for e in range(3))] = True
        L.esconder(lado, M)
    return L


def euler(R):
    return tuple(math.degrees(v) for v in (math.asin(max(-1.0, min(1.0, -R[1][2]))), math.atan2(R[0][2], R[2][2]), math.atan2(R[1][0], R[1][1])))


def hacia(p, q, gira=0.0):
    """(largo, giro) para que lo que va sobre +Y vaya de p a q, sin torcerse; gira = vuelta sobre su propio eje."""
    d = np.array(q, float) - np.array(p, float)
    l = float(np.linalg.norm(d))
    d = d / l
    x, y = math.degrees(math.acos(max(-1, min(1, d[1])))), math.degrees(math.atan2(d[0], d[2]))
    return l, euler(matriz((x, y, 0)) @ matriz((0, gira - y, 0)))


def degrada(P, puntos, mats=MURO + CLARA):
    """Tono según la altura (studs): puntos = [(y, tono), …]."""
    a, b = AB(P)
    ys, ts = zip(*puntos)
    P.tono(P.mats(*mats), np.broadcast_to(np.round(np.interp(b, ys, ts) * 3) / 3, P.n).astype(np.float32))


TONO_ORILLA = (0.35, -0.8, 0.0, 0.8, -0.35, 0.35, -1.1, 0.6, -0.2, 0.9, -0.6, 0.2, -0.9, 0.5)      # tono de los sillares que quedan a caballo entre dos tramos


def sillarF(P, r, alto=(12, 16), ancho=(20, 34), mats=MURO, var=VAR_F, filas=None, casa=None, zona=None, otro=0.22, gasta=0.35, fuerza=1.0):
    """Sillares GRANDES pintados: canto de arriba claro, junta oscura abajo y a un lado, esquinas gastadas, alguno de otra piedra. En cubitos.
    filas = alturas de las hiladas; casa = (a0, a1): orillas que tienen que casar con el tramo de junto (hiladas pares: junta en la orilla; nones: un sillar a caballo)."""
    na, nb = P.n
    T, Q = np.zeros(P.n, np.float32), np.zeros(P.n, bool)
    if filas is None:
        filas, b = [], P.c0[1]
        while b < nb:
            filas.append(b)
            b += alto if np.isscalar(alto) else int(r.integers(alto[0], alto[1] + 1))
        filas.append(nb)
    else:
        filas = [int(f + P.c0[1]) for f in filas]
    for i, (b, b1) in enumerate(zip(filas[:-1], filas[1:])):
        b, b1 = max(0, b), min(nb, b1)
        if b1 - b < 3:
            continue
        if casa:
            A0, A1 = int(casa[0] + P.c0[0]), int(casa[1] + P.c0[0])
            cs = [A0]
            x = A0 + int(r.integers(ancho[0], ancho[1] + 1)) // (2 if i % 2 else 1)
            while x < A1 - ancho[0] * (0.45 if i % 2 else 0.8):
                cs.append(x)
                x += int(r.integers(ancho[0], ancho[1] + 1))
            cs.append(A1)
        else:
            cs = [-int(r.integers(0, ancho[1]))]
            while cs[-1] < na:
                cs.append(cs[-1] + int(r.integers(ancho[0], ancho[1] + 1)))
        for j, (a, a1) in enumerate(zip(cs[:-1], cs[1:])):
            izq, der = casa and i % 2 and j == 0, casa and i % 2 and j == len(cs) - 2                 # orillas a caballo: sin junta y con el tono de la tabla
            v = float(r.choice(var))
            if izq or der:
                v = TONO_ORILLA[i % len(TONO_ORILLA)]
            a, a1 = max(a, 0), min(a1, na)
            if a1 - a < 1:
                continue
            Z = np.s_[a:a1, b:b1]
            T[Z] += v
            if not (izq or der) and r.random() < otro:
                Q[Z] = True
            T[a:a1, b1 - 1] += 1.5
            T[a:a1, b1 - 2] += 0.55
            T[a:a1, b] -= 3.0
            T[a:a1, b + 1] -= 0.8
            if not izq:
                T[a, b + 1:b1 - 1] += 0.6
            if not der:
                T[a1 - 1, b:b1] -= 2.6
                T[max(a, a1 - 2), b + 1:b1 - 1] -= 0.6
            if a1 - a > 8 and b1 - b > 7:
                if r.random() < gasta:                                 # una esquina que se cayó
                    n = int(r.integers(3, 6))
                    izq_, arr = r.random() < 0.5, r.random() < 0.65
                    for k in range(n):
                        aa = (a + k) if izq_ else (a1 - 2 - k)
                        for q in range(n - k):
                            T[aa, (b1 - 1 - q) if arr else (b + 1 + q)] -= 2.2 if q < n - k - 1 else -0.9
                if r.random() < 0.55:                                  # rayones del cincel
                    for _ in range(int(r.integers(1, 4))):
                        x, y, l = int(r.integers(a + 2, a1 - 5)), int(r.integers(b + 3, b1 - 3)), int(r.integers(2, 6))
                        T[x:min(a1 - 3, x + l), y] -= 1.0
                        T[x:min(a1 - 3, x + l), y - 1] += 0.5
    M = P.mats(*mats)
    if zona is not None:
        M &= zona
    P.tono(M, T * fuerza)
    if otro:
        P.mat(M & Q & P.mats("piedraF"), "piedraT")


def hollin(P, a, b, ra, rb, fuerza=2.4, mats=TODO_F, sem=3):
    """Mancha de hollín (centro y radios en studs), en escalones."""
    A, B = AB(P)
    q = 1 - np.sqrt(((A - a) / ra) ** 2 + ((B - b) / rb) ** 2)
    q = q + (ruido3((*P.n, 1), 5, sem)[..., 0] - 0.5) * 0.7
    P.tono(P.mats(*mats), (-np.round(np.clip(q, 0, 1) * fuerza * 2) / 2).astype(np.float32))


def fibra(L, mats=LENA, sem=0, lados=CUATRO, eje="b", tablas_=0, fuerza=1.0):
    """Veta de la madera a lo largo de la viga; tablas_ = ancho de cada tabla (cubitos)."""
    for k, lado in enumerate(lados):
        P = L.piel(lado)
        g = ruido3((*P.n, 1), (1.6, 15, 1) if eje == "b" else (15, 1.6, 1), sem + k)[..., 0]
        M = P.mats(*mats)
        P.tono(M & (g > 0.62), -1.2 * fuerza), P.tono(M & (g < 0.3), 0.9 * fuerza)
        if tablas_:
            a, b = plano(P, 1)
            v = np.floor((a if eje == "b" else b))
            t = np.random.default_rng(sem + 9).choice((-0.9, -0.4, 0, 0.4, 0.8), 200)[(np.floor(v / tablas_).astype(int) + 100) % 200]
            P.tono(M, np.broadcast_to(t, P.n).astype(np.float32))
            P.tono(M & (v % tablas_ == 0), -2.6), P.tono(M & (v % tablas_ == 1), 0.8)


def quema(L, y0, y1, lados=TODO5, sobre=("maderaF",), sem=5, brasa=0.0, G=None):
    """De y0 (nada) a y1 (todo) la madera se vuelve carbón, con la orilla dispareja."""
    for k, lado in enumerate(lados):
        P = L.piel(lado)
        if lado == "arriba":
            y = (P.d - L.cy) / L.f
        else:
            y = np.broadcast_to(AB(P)[1], P.n)
        q = (y - y0) / (y1 - y0) + (ruido3((*P.n, 1), 6, sem + k)[..., 0] - 0.5) * 0.9
        g = gordo(L.r, P.n, 2)
        P.mat((q > 0.5) & P.mats(*sobre), "quemadaF"), P.tono((q > 0.25) & P.mats(*sobre), -1.2)
        if brasa:
            P.mat((np.abs(q - 0.55) < 0.12) & (g < brasa) & P.mats("quemadaF"), "lavaG", 0.0)


VIGAS = {}


def viga(p, q, w, d=None, mat="maderaF", gira=0.0, sem=1, quemada=None, punta=0.0, sin=(), fajas=(), rota=False):
    """Palo cuadrado de p a q (studs). quemada = desde qué parte de su largo está hecho carbón; fajas = alturas con cincho de bronce; rota = la punta astillada."""
    d = d or w
    l, g = hacia(p, q, gira)
    l = round(l * 4) / 4
    clave = (l, w, d, mat, sem, quemada, punta, sin, fajas, rota)
    if clave not in VIGAS:
        L = Zs(w + 0.25, l + 0.25, d + 0.25, 900 + sem, m=0.25)
        L.B(-w / 2, 0, -d / 2, w / 2, l, d / 2, mat, 0.0)
        if rota:                                                         # astillas de distinto largo
            t = round(w / 3 * 4) / 4
            L.Q(-w, l - 1.75, -d, -w / 2 + t, l + 1, d), L.Q(w / 2 - t, l - 1.0, -d, w, l + 1, d), L.Q(-w, l - 0.75, 0, w, l + 1, d)
        fibra(L, (mat, "quemadaF"), sem)
        if quemada is not None:
            quema(L, l * quemada - 2, l * quemada + 2, brasa=0.35, sobre=(mat,), sem=sem)
        for y in fajas:
            y = y if y >= 0 else l + y
            for lado in CUATRO:
                P = L.piel(lado)
                a, b = AB(P)
                F = P.ok & (np.abs(b - y) < 0.5)
                P.mat(F, "bronceF", 0.0), P.tono(P.ok & (np.abs(b - y) < 0.5) & (np.abs(b - y) > 0.26), -0.9), P.tono(F & (np.abs(a) < 0.26) & (np.abs(b - y) < 0.26), 2.2), P.tono(P.ok & (np.abs(b - y + 0.62) < 0.13), -1.8)
        for lado in ("arriba", "abajo"):                                 # las cabezas: anillos del tronco
            P = L.piel(lado)
            a, b = AB(P)
            e = np.maximum(np.abs(a), np.abs(b))
            P.tono(P.mats(mat), 0.8), P.tono(P.mats(mat) & (np.floor(e * 4) % 2 == 1), -1.4)
        filos(L, lados=CUATRO)
        if punta:
            doblar(L, lambda x, y, z: (x * np.interp(y, [0, l], [1, punta]), y, z * np.interp(y, [0, l], [1, punta])), {})
        VIGAS[clave] = sin_caras(L, *sin) if sin else L
    return en_(VIGAS[clave], p, g)


def poligono(R, n=8):
    """Radio de un polígono regular de apotema R (una cara mirando a −Z) según el ángulo."""
    q = 2 * math.pi / n
    return lambda fi: R / np.cos((fi + q / 2) % q - q / 2)


def rodea(L, R, medio, n=8, arco=math.pi, alza_y=None):
    """Enrolla una hoja plana (x de −medio a medio, frente en −Z) alrededor de una torre de n caras y apotema R. arco = cuánto da la vuelta a cada lado."""
    rr, q = poligono(R, n), 2 * math.pi / n

    def f(x, y, z):
        fi = x / medio * arco / 2
        k = rr(fi) * (R - z) / R
        return k * np.sin(fi), y, -k * np.cos(fi)
    cs = []
    i = -(n // 2) + 0.5
    while i < n:
        fi = i * q
        if abs(fi) < arco / 2 - 1e-6:
            cs.append(L.cx + int(round(fi / (arco / 2) * medio * L.f)))
        i += 1
    return doblar(L, f, {0: sorted(cs)})


# ───────────── el emblema del jefe: rombo dentro de rombo y tres cheurones hacia abajo ─────────────
def armas_p(P, a, b, w, mat="oroF", tono=0.0, sobre=None, sombra=-1.8):
    """Pinta el emblema: (a, b) = centro del rombo (studs), w = ancho total. Sin aros ni barras cruzadas."""
    A, B = AB(P, 1)
    d = np.abs(A - a) + np.abs(B - b)
    u = w / 9.0
    M = ((d < 2.9 * u) & (d > 1.95 * u)) | (d < 0.85 * u)
    for i in range(3):
        y = b - (4.6 + 2.35 * i) * u
        M |= (np.abs(B - (y + np.abs(A - a) * 0.8)) < 0.62 * u) & (np.abs(A - a) < 3.0 * u)
    M = M & P.ok
    if sobre:
        M &= P.mats(*sobre)
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    P.tono(S & ~M, sombra)
    P.mat(M, mat, tono)
    g = ruido3((*P.n, 1), 4, 21)[..., 0]
    P.tono(M & (g > 0.6), 0.8), P.tono(M & (g < 0.33), -1.0)
    return M


def tela_pendon(sem, w, h, colas=((-0.5, 0.0, 0.80), (0.0, 0.5, 1.0)), rasga=(), emblema=(0, 0.27), dos=False, onda=0.22, cada=4.0):
    """Tela morada que cuelga de y = 0: colas = [(de, a, largo)] en partes del ancho y del largo, cada una en punta; rasga = huecos (x0, y0, x1, y1) en studs."""
    L = Zs(w, 0.25, 0.5, sem, bajo=h, m=0.25)
    L.B(-w / 2, -h, 0, w / 2, 0, 0.25, "telaM", 0.0)
    corta = max(l for _, _, l in colas)
    for x0, x1, l in colas:                                            # cada cola acaba en punta de escalones
        a, b = x0 * w, x1 * w
        n = 5
        baja = (b - a) * 0.9
        for i in range(n):
            y = -h * l + baja * i / n
            q = (b - a) / 2 * (1 - (i + 1) / n)
            L.Q(a, y, -1, a + q, y + baja / n, 1), L.Q(b - q, y, -1, b, y + baja / n, 1)
        L.Q(a, -h - 1, -1, b, -h * l, 1)
    for z in rasga:
        L.Q(z[0], z[1], -1, z[2], z[3], 1)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        g = np.floor((a + b * 0.05 + 40) / w * 9) % 3
        P.tono(P.ok & (g == 0), -1.3), P.tono(P.ok & (g == 1), 0.7)
        P.tono(P.ok, np.interp(b, [-h, -h * 0.6, 0], [-1.6, 0.0, 0.5]).astype(np.float32))
        n = ruido3((*P.n, 1), 6, sem)[..., 0]
        P.tono(P.ok & (n > 0.66), -1.0)
        orla = (np.abs(np.abs(a) - (w / 2 - 0.65)) < 0.26) & (b > -h * 0.72)
        P.mat(orla, "oroF", -0.8)
        P.tono(P.ok & (b > -0.8), -0.8)
        armas_p(P, emblema[0], -h * emblema[1], w * 0.78, sobre=("telaM",))
        P.tono(P.ok & (b < -h * 0.86 + gordo(L.r, P.n, 4) * 2.5), -1.4)  # chamuscado abajo
    filos(L, lados=("frente", "atras"))
    dobla(L, lambda x, y, z: (x, y, (0.1125 + 0.1 * z if dos else z) + onda * np.sin(-y * 0.55 + x * 0.35 + sem) * np.minimum(1, -y / 4)), cada)      # con dos caras: casi en el mismo plano, para que de canto no se vea hueco
    return solo_(L, "frente", "atras") if dos else solo_(L, "frente")


# ═════════════ EL ECLIPSE ═════════════
LENGUAS = ((12, 21.0, 15, 9), (41, 12.5, 12, -7), (66, 22.5, 16, 10), (95, 8.5, 11, 5), (121, 17.5, 14, -11), (148, 11.5, 12, 8), (175, 21.5, 15, 10), (203, 13.0, 12, -8), (229, 21.5, 15, 9), (255, 9.5, 11, -5), (281, 21.5, 16, -10), (311, 14.5, 13, 9), (340, 10.5, 11, -7))      # ángulo, largo, medio ancho y cuánto se ladea la punta (grados): 13, todas distintas
def eclipse():
    """Disco violeta casi negro (Ø 50) con corona de 13 lenguas disparejas en dos naranjas. Cubitos de 1 stud, plano (100 × 100 × 2), centro a y = 50."""
    def corona(L, base, largo, ancho):
        x, y, z = L.xyz(1)
        x, y = np.broadcast_to(x, L.m.shape), np.broadcast_to(y, L.m.shape) - 50
        d, an = np.hypot(x, y), np.degrees(np.arctan2(y, x)) % 360
        M = d <= base
        for a, l, w, lad in LENGUAS:
            t = np.clip((d - 26.0) / (l * largo + base - 26.0), 0, 1.0001)               # 0 al pie, 1 en la punta
            c = a + lad * t ** 1.4 + lad * 0.25 * np.sin(t * 5.5)                         # la lengua se ladea y culebrea
            dif = (an - c + 180) % 360 - 180
            M |= (t < 1) & (np.abs(np.radians(dif)) * d < np.radians(w * ancho) * 26.0 * np.clip(1 - t, 0, 1) ** 1.25 + 0.35)
        N = regiones((M & (d < 50))[:, :, 0])                            # sin cuadritos sueltos
        return np.broadcast_to((N == N[M.shape[0] // 2, L.cy + 50])[:, :, None], M.shape)
    B = Zs(100, 100, 6, 601, k=4)
    q = B.xyz(1)[2]
    B.forma(corona(B, 30.6, 1.0, 1.0) & (np.broadcast_to(q, B.m.shape) > 0) & (np.broadcast_to(q, B.m.shape) < 1), "eclB")
    A = Zs(100, 100, 6, 602, k=4)
    A.forma(corona(A, 28.2, 0.5, 0.72) & (np.broadcast_to(q, A.m.shape) > -1) & (np.broadcast_to(q, A.m.shape) < 0), "eclA")
    D = Zs(52, 76, 6, 603, k=4)
    x, y, z = D.xyz(1)
    x, y, z = [np.broadcast_to(v, D.m.shape) for v in (x, y, z)]
    d = np.hypot(x, y - 50)
    D.forma((d <= 25.1) & (z > -2) & (z < -1), "eclipseF")
    P = D.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    d = np.hypot(a, b - 50)
    P.tono(P.ok & (d > 21.0), 0.8), P.tono(P.ok & (d > 23.4), 1.2), P.tono(P.ok & (np.hypot(a + 5, b - 45) < 15), -0.8)
    for cx, cy, rr in ((-9, 58, 4), (7, 41, 5.5), (11, 60, 3), (-4, 35, 3), (-14, 45, 2.5), (2, 64, 2.2)):
        e = np.hypot(a - cx, b - cy)
        P.tono(P.ok & (e < rr), -1.0), P.tono(P.ok & (e >= rr) & (e < rr + 1) & (b < cy), 0.9)
    return pieza(P_(sin_caras(D, "atras")), *[P_(solo_(L, "frente")) for L in (A, B)])       # el disco lleva sus costados: una malla pintada sin grosor no se deja subir


# ═════════════ LOS MUROS ═════════════
FILAS_M = [0, 16, 32, 46, 60, 76, 92]                                   # hiladas de la muralla por abajo del cordón (cubitos)
FILAS_M2 = [100, 114, 130, 144, 158]                                     # y por arriba
def _lienzo_muro(sem):
    """El paño (20 × 40.5): pie en talud, cordón y paño de arriba. Todavía derecho; se dobla al final."""
    L = Zs(20, 40.5, 11, sem)
    L.B(-10, 0, -2.5, 10, 40.5, 0, "piedraF", 0.0)
    L.B(-10, 23, -3.75, 10, 25, -2.5, "piedraC", 0.0)                    # el cordón
    return L


def _acaba_muro(L, filas=FILAS_M, filas2=FILAS_M2):
    P = L.piel("frente")
    sillarF(P, np.random.default_rng(L.semilla), filas=filas, casa=(-40, 40))
    sillarF(P, np.random.default_rng(L.semilla + 50), filas=filas2, casa=(-40, 40))
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    C_ = P.mats("piedraC")
    P.tono(C_ & (np.floor(a * 4) % 20 == 0), -2.4), P.tono(C_ & (np.floor(a * 4) % 20 == 1), 0.7)
    degrada(P, [(0, -1.7), (7.9, -0.6), (8.1, -0.3), (22, 0.4), (26, 0.0), (36, 0.7), (39, -0.5)])
    tibio(P, 1.75, sem=61)
    sin_canto(P, -10, 10)
    for lado in ("der", "izq"):                                          # los extremos, con las mismas hiladas: se ven a los lados de la entrada
        P = L.piel(lado)
        for f, k in ((filas, 7), (filas2, 57)):
            sillarF(P, np.random.default_rng(L.semilla + k), filas=f, ancho=(14, 20), otro=0.12)
        degrada(P, [(0, -1.7), (7.9, -0.6), (22, 0.3), (36, 0.6), (39, -0.5)])
        tibio(P, 1.75, sem=61)


def _talud(x, y, z):
    return x, y, z * np.interp(y, [0, 8], [2.0, 1.0])


_ESPALDA = []


def _espalda():
    """La espalda lisa de la muralla (z = 0): sólo se ve por fuera, a los lados de la puerta. La misma para los dos tramos."""
    if not _ESPALDA:
        L = Zs(20, 41.5, 1, 628, m=0.25)
        L.B(-10, 0, -0.25, 10, 41.25, 0, "piedraF", -0.3)
        P = L.piel("atras")
        sillarF(P, L.r, filas=[0, 16, 32, 46, 60, 76, 92, 100, 114, 130, 144, 165], casa=(-40, 40))
        degrada(P, [(0, -1.4), (10, -0.6), (41, 0.3)])
        sin_canto(P, -10, 10)
        _ESPALDA.append(solo_(L, "atras"))
    return _ESPALDA[0]


def _cornisa(sem, merlones, quita=()):
    """Ménsulas, cornisa volada y almenas (de y = 36 a 48): merlones = [(x0, x1, alto)]; en las orillas siempre queda hueco, para que case."""
    L = Zs(20, 12.25, 11, sem, m=0.25)                                  # local: y − 36
    for x in (-8, -4, 0, 4, 8):
        L.B(x - 0.9, 0.5, -4.25, x + 0.9, 3, -2.5, "piedraC", -0.6), L.B(x - 0.9, 0, -3.5, x + 0.9, 0.5, -2.5, "piedraC", -1.0)
    L.B(-10, 3, -5, 10, 5.25, 0, "piedraC", 0.2)
    L.B(-10, 5.25, -4.75, 10, 7, -2.25, "piedraF", 0.2)
    for x0, x1, h in merlones:
        L.B(x0, 7, -4.75, x1, h - 36, -2.25, "piedraF", 0.4)
    for z in quita:
        L.Q(z[0], z[1] - 36, z[2], z[3], z[4] - 36, z[5])
    r = np.random.default_rng(sem)
    P = L.piel("frente")
    sillarF(P, r, filas=[21, 28, 38, 50], ancho=(14, 22), casa=(-40, 40), otro=0.15)
    a, b = AB(P)
    K = P.mats("piedraC") & (b > 3)
    P.tono(K & (np.floor(a * 4) % 27 == 0), -2.4), P.tono(K & (b > 4.9), 0.9), P.tono(K & (b < 3.3), -1.2)
    sin_canto(P, -10, 10)
    for lado in ("der", "izq", "atras"):
        sillarF(L.piel(lado), r, filas=[21, 28, 38, 50], ancho=(9, 16), otro=0.1)
    ceniza(L, 0.35, sobre=PIEDRA_F)
    filos(L, lados=CUATRO)
    M = np.zeros(L.m.shape, bool)
    M[:, :L.cy + L.q(5.25), :] = True                                   # más abajo está `_espalda`
    L.esconder("atras", M)
    return L


def muralla(tipo="A"):
    """Tramo de muralla (20 × 48 × 5) que casa con cualquiera: A con tronera encendida, B con boquete de catapulta."""
    s = 610 if tipo == "A" else 620
    L = _lienzo_muro(s)
    if tipo == "A":
        for x0, y0, x1, y1 in ((-7.5, 11.5, -3.0, 15.0), (3.5, 19.0, 8.0, 22.5)):                                 # sillares salidos
            L.B(x0, y0, -3.0, x1, y1, -2.5, "piedraF", 0.8)
        L.B(-0.25, 26.75, -3.25, 5.25, 27.75, -2.5, "piedraC", 0.5)      # repisa de la tronera
    else:                                                               # el boquete, en escalones
        for x0, y0, x1, y1 in ((-6, 12, 4.75, 20), (-4.5, 10.5, 2.5, 22.5), (-7.25, 14.5, -4, 18.0), (-2.5, 20, 5.25, 24.25), (0.75, 23, 4.0, 26.25), (3, 14.75, 6.25, 19)):
            L.Q(x0, y0, -9, x1, y1, -0.75)
    G = L.gemelo(0.2)
    _acaba_muro(L)
    P = L.piel("frente")
    if tipo == "A":
        grieta(P, L.r, -20, 84, 40, 0.3, -1.0), grieta(P, L.r, 24, 60, 26, -0.4, -1.0)
        ventana_p(P, G, 2.5, 28.5, 2.25, 5.75, 1.0, 0.75)
    else:
        a, b = AB(P)
        F = P.mats("piedraF", "piedraT", "piedraC", "tibiaF") & (P.d - L.cz > L.q(-1.2))
        P.mat(F, "huecoF", 0.5)
        P.tono(F & (gordo(L.r, P.n, 5) > 0.55), 1.2), P.tono(F & (gordo(L.r, P.n, 4) < 0.25), -1.0)
        hollin(P, -1, 24, 9.0, 13, 3.0, MURO + CLARA)
        for x, y, da in ((-6, 14, -0.9), (5, 17, 0.8), (-5, 20, -0.6), (3, 12, 0.7), (-1, 27, 0.2)):
            grieta(P, L.r, x * C, y * C, 22, da, 0.5 if y > 18 else -0.7, -2.6)
    ceniza(L, 0.4, sobre=PIEDRA_F)
    filos(L, lados=("frente",))
    doblar(L, _talud, {1: [L.cy + 8 * C]})
    G.dobla, G.cortes, G.caja = L.dobla, L.cortes, L.caja
    partes = [P4(sin_caras(L, "atras")), P4(G), P4(_espalda())]
    if tipo == "A":
        N = _cornisa(612, [(-8, -2, 48), (2, 8, 46.75)], [(-8, 46.5, -6, -6.5, 49, 0), (5.5, 45.25, -6, 8.5, 49, -3)])
    else:
        N = _cornisa(622, [(-8, -2, 44.5), (2, 8, 48)], [(-4.5, 43, -6, -1.5, 49, 0), (2, 46.25, -6, 3.5, 49, 0)])
    partes.append(P4(N, (0, 36, 0)))
    if tipo == "B":                                                     # piedras salidas, a medio caer, en la orilla del boquete
        S = canto(625, 3.25, 2.25, 2.25, 0.5)
        for x, y, z, g in ((-5.4, 11.9, -2.3, (10, 24, -8)), (-1.2, 10.4, -2.7, (-6, -18, 6)), (3.9, 11.8, -2.3, (6, 14, 12)), (-3.9, 21.2, -2.2, (4, -16, 24))):
            partes.append(en_(S, (x, y, z), g))
    return pieza(*partes)


# ═════════════ LAS TORRES ═════════════
R_T = 66.0 / (16 * math.tan(math.pi / 8))                               # apotema: 66 studs de vuelta (9.96)
_TRAMO = []


def _tramo_torre():
    """Media vuelta de torre lisa (33 × 24), enrollada; dos mitades iguales giradas dan la vuelta entera."""
    if not _TRAMO:
        L = Zs(33, 24, 3, 630)
        L.B(-16.5, 0, 0, 16.5, 24, 0.5, "piedraF", 0.0)
        L.B(-2.5, 16, -0.5, 2.0, 20, 0, "piedraF", 0.8)
        P = L.piel("frente")
        sillarF(P, L.r, filas=[0, 16, 32, 48, 64, 80, 96], casa=(-66, 66), ancho=(18, 30))
        a, b = AB(P)
        sin_canto(P, -16.5, 16.5, 24)                                   # arriba y a los lados sigue otro tramo
        grieta(P, L.r, 30, 70, 40, -0.3, -1.0), grieta(P, L.r, -30, 90, 30, 0.4, -1.0)
        filos(L, lados=("frente",))
        rodea(L, R_T, 16.5)
        _TRAMO.append(solo_(L, "frente", "arriba", "abajo", "der", "izq"))
    return _TRAMO[0]


def _piso8(sem, R):
    """Piso de ocho lados (apotema R) de un cubito de alto; sólo su cara de arriba."""
    n = math.ceil(R)
    c, e = int(round(R * math.tan(math.pi / 8))), 0.996 * R / n
    S = Zs(2 * n, 1, 2 * n, sem, k=4, m=0)
    S.B(-n, 0, -n, n, 1, n, "piedraF", -1.0)
    doblar(S, lambda x, y, z: (x * e, y, z * np.interp(np.abs(x), [0, c, n], [e, e, e * R * math.tan(math.pi / 8) / n])), {0: [S.cx - c, S.cx + c]})
    return solo_(S, "arriba")


def torre_tramo():
    """Tramo liso de torre (20 × 24 × 20): se pone debajo de TorreF para hacerla más alta."""
    T = _tramo_torre()
    return pieza(P4(T), en_(T, (0, 0, 0), (0, 180, 0)), P4(_piso8(641, R_T), (0, 22.98, 0)))


def _aro(sem, R, y0, y1, g, mat="piedraC", tono=0.0, arriba=True, abajo=True, paso=24, filas=None):
    """Media vuelta de cordón que rodea la torre: sale g studs del apotema R."""
    m = 8 * R * math.tan(math.pi / 8) / 2
    m = round(m * 4) / 4
    L = Zs(2 * m, y1 - y0, 2 * g + 1, sem, m=0.25)
    L.B(-m, 0, -g, m, y1 - y0, 0.25, mat, tono)
    P = L.piel("frente")
    if filas:
        sillarF(P, L.r, filas=filas, casa=(-int(m * C), int(m * C)), ancho=(14, 24))
    else:
        a, b = AB(P)
        P.tono(P.ok & (np.floor(a * 4) % paso == 0), -2.4), P.tono(P.ok & (np.floor(a * 4) % paso == 1), 0.8)
    filos(L, lados=("frente",))
    rodea(L, R, m)
    return solo_(L, "frente", *(("arriba",) if arriba else ()), *(("abajo",) if abajo else ()))


def torre():
    """Torre redonda (de ocho caras) de Ø 20 con corona volada, almenas disparejas y ventana encendida hacia −Z (24 × 66 × 24)."""
    T = _tramo_torre()
    partes = [P4(T), en_(T, (0, 0, 0), (0, 180, 0)), en_(T, (0, 24, 0), (0, 90, 0)), en_(T, (0, 24, 0), (0, 270, 0))]
    A = _aro(633, R_T, 0, 1.75, 0.6, abajo=False)
    B = _aro(634, R_T, 48, 50, 0.6, tono=0.2)
    K = _aro(635, 11.0, 0, 6.5, 1.0, "piedraF", 0.3, filas=[0, 13, 26], arriba=False, abajo=False)
    H = Zs(33, 4.5, 1, 642, m=0.25)                                       # el vuelo: del fuste a la corona, en sombra
    H.B(-16.5, 0, 0, 16.5, 4.5, 0.25, "piedraF", -1.6)
    P = H.piel("frente")
    a, b = AB(P)
    P.tono(P.ok, np.broadcast_to(np.interp(b, [0, 2, 4.5], [0.6, 0.0, -1.2]), P.n).astype(np.float32)), P.tono(P.ok & (np.floor(a * 4) % 22 == 0), -1.6)
    sin_canto(P, -16.5, 16.5, 4.5)
    rodea(H, R_T, 16.5)
    vuelo = H.dobla
    H.dobla = lambda x, y, z: (lambda q, k: (q[0] * k, y, q[2] * k))(vuelo(x, y, z), 1 + np.interp(y, [0, 4.5], [0.0, 0.2]))
    H = solo_(H, "frente")
    for g in (0, 180):
        partes.append(en_(H, (0, 47.75, 0), (0, g, 0)))
        partes += [en_(A, (0, 0, 0), (0, g, 0)), en_(B, (0, 47.5, 0), (0, g, 0)), en_(K, (0, 52, 0), (0, g, 0))]
    M = Zs(2.25, 3.25, 3.5, 636, m=0.25)                                 # ménsula en cuña: dos por cara, debajo de la corona
    M.B(-0.9, 0, -1.5, 0.9, 3.0, 0.5, "piedraC", -0.2)
    for lado in CUATRO:
        P = M.piel(lado)
        a, b = AB(P)
        P.tono(P.ok, np.broadcast_to(np.interp(b, [0, 3], [-1.8, 0.4]), P.n).astype(np.float32)), P.tono(P.ok & (np.abs(b - 1.6) < 0.13), -1.6)
    filos(M)
    doblar(M, lambda x, y, z: (x, y, np.where(np.asarray(z) < 0, z * np.interp(y, [0, 3], [0.3, 1.0]), z)), {})
    sin_caras(M, "atras", "arriba")
    N = [Zs(7, 9, 2.5, 637 + i, m=0.25) for i in range(3)]               # almenas: entera, mordida y partida
    for i, (Q, h) in enumerate(zip(N, (7.5, 7.0, 3.75))):
        Q.B(-2.9, 0, -1.1, 2.9, h, 1.1, "piedraF", 0.4)
        if i == 1:
            Q.Q(1.4, h - 2, -2, 4, h + 1, 2)
        if i == 2:
            Q.Q(-3.5, h - 1.5, -2, -0.5, h + 1, 2)
        for lado in CUATRO:
            sillarF(Q.piel(lado), Q.r, (12, 15), (12, 20), otro=0.2)
        ceniza(Q, 0.4, sobre=PIEDRA_F)
        filos(Q, lados=CUATRO)
        sin_caras(Q, "abajo")
    for i in range(8):
        g = 45 * i
        partes += [en_(M, girado((x, 49.1, -R_T - 0.45), (0, 49.1, 0), (0, g, 0)), (0, g, 0)) for x in (-2.4, 2.4)]
        partes.append(en_(N[(0, 1, 0, 2, 0, 0, 1, 2)[i]], girado((0, 58.5, -10.85), (0, 58.5, 0), (0, g, 0)), (0, g, 0)))
    partes.append(P4(_piso8(640, 12.0), (0, 57.5, 0)))                    # el piso de arriba: tapa el hueco y el canto del pretil
    V = Zs(5.5, 11, 3, 641, m=0.25)                                       # el paño de la ventana, pegado a la cara de enfrente
    V.B(-2.5, 0, 0, 2.5, 10.5, 0.5, "piedraC", 0.2), V.B(-2.5, 0, -0.75, 2.5, 1, 0, "piedraC", 0.4)
    G = V.gemelo(0.2)
    P = V.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    W = vano(a, b, 0, 1.5, 2.75, 7.5, 1.25)
    resplandor(P, W, ((1, 1.6, "tibiaF"), (2, 0.6, "tibiaF")), CLARA)
    P.mat(W, "hierroF")
    P.L.t[P.idx(W)] = -1.5
    P.luz(G, W & ~barrotes(a, 2.75), "brasaG", surco=0)
    filos(V)
    partes += [P4(solo_(V, "frente", "der", "izq", "arriba", "abajo"), (0, 34.5, -R_T - 0.5)), P4(G, (0, 34.5, -R_T - 0.5))]
    return pieza(*partes)


# ═════════════ LA BOCA DE LAVA ═════════════
def boca_lava():
    """Cabeza de fiera de piedra que vomita lava (15 × 15 × 8). Origen: centro del labio de abajo; espalda en z = 0."""
    partes, N = [], "piedraC"
    par = dupla(partes)
    ALT = [(-3, -1.6), (0, -0.6), (6, 0.0), (12, 0.5)]
    # ── el cráneo, con la boca hundida y la lava al fondo
    L = Zs(11, 11, 9, 650, bajo=3, m=0.25)
    L.B(-5.25, -3, -4.0, 5.25, 10.25, 0, N, -0.4)
    L.Q(-4.25, 0, -5, 4.25, 3.5, -1.0), L.Q(-3.5, 0, -5, 3.5, 5.0, -1.0)
    L.B(-4.75, -3, -3.4, 4.75, 0, 0, N, -0.1)
    G = L.gemelo(0.2)
    tallada(L, ALT, sem=1)
    P = L.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    B = (P.d - L.cz > L.q(-1.5)) & P.mats(N) & (b > 0)
    P.mat(B, "lavaG", 0.5)
    D = B.copy()
    for _ in range(3):
        D = ~dilata(~D)
    g = gordo(L.r, P.n, 2)
    P.luz(G, D | (B & (g > 0.6)) | (B & (b < 1)), "fuegoH", surco=0), P.luz(G, B & ~(D | (g > 0.6) | (b < 1)), "brasaG", surco=0)
    resplandor(P, B, ((2, 1.0, "tibiaF"), (4, -0.4, "tibiaF")), CLARA)
    P.tono(P.mats(N, "tibiaF") & (b < 0) & (b > -0.5), 1.2), P.tono(P.mats(N, "tibiaF") & (b < -0.5) & (b > -0.75), -1.8)
    for x, y, l, da in ((-12, -4, 7, 0.3), (10, -5, 6, -0.4), (2, -6, 5, 0.1)):
        grieta(P, L.r, x, y, l, da, -1.0, -2.0, 0)
    for lado in ("der", "izq", "abajo"):                                # por dentro de la boca, la piedra recibe la luz de la lava
        Q = L.piel(lado)
        if lado == "abajo":
            Q.mat(Q.mats(N) & (Q.d - L.cy > L.q(3)), "tibiaF", 0.6)
        else:
            a_, b_ = AB(Q)
            Q.mat(Q.mats(N) & (np.abs(Q.d - L.cx) < L.q(4.5)) & (b_ > 0), "tibiaF", 0.6)
    z0, z1 = L.cz - L.q(3.4), L.cz - L.q(1.0)                            # el labio de abajo: un charco de lava con la orilla de piedra tibia
    L.m[L.cx - 17:L.cx + 17, L.cy - 1, z0:z1] = NUM["tibiaF"]
    G.m[L.cx - 15:L.cx + 15, L.cy - 1, z0 + 1:z1], G.cara[L.cx - 15:L.cx + 15, L.cy - 1, z0 + 1:z1] = NUM["fuegoH"], IDX["arriba"]
    T = L.piel("arriba")
    T.tono(T.ok, -0.9)
    filos(L, lados=("frente", "der", "izq"))
    ancho = lambda y: np.interp(y, [-3, 0, 5, 7.5, 10.25], [0.7, 1.0, 1.0, 0.95, 0.72])
    f = lambda x, y, z: (x * ancho(y), y, z * np.interp(y, [-3, 0, 5, 10.25], [0.62, 0.85, 1.0, 1.0]))                # la quijada se mete: el labio queda en z = −3.4 y la barba más atrás, para que la cortina de lava (desde z = −3) caiga por delante
    for Q in (L, G):
        doblar(Q, f, {1: [Q.cy, Q.cy + 20]})
    partes += [P4(sin_caras(L, "atras")), P4(G)]
    # ── el hocico: una cuña baja que sale de entre las cejas, con fosas y arrugas
    H = Zs(7, 3.5, 6, 652, m=0.25)
    H.B(-2.75, 0, -2.75, 2.75, 3.0, 2.75, N, 0.3)
    tallada(H, [(0, -0.4), (3.0, 0.5)], sem=5)
    P = H.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    for s in (-1, 1):
        F = (np.abs(s * a - 1.5 - (b - 1.75) * 0.5) < 0.65) & (np.abs(b - 1.75) < 0.52)
        P.tono(dilata(F) & ~F & (b > 1.75), 1.2), P.mat(F, "huecoF", 0.4)
    P.tono(P.ok & (np.abs(a) < 0.26) & (b < 1.25), -2.0), P.tono(P.ok & (b < 0.5), -0.8)
    P = H.piel("arriba")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.ok, -1.0)
    s_ = 1 if P.n[1] and plano(P, 1)[1][0, 0] < 0 else -1
    for y in (-1.6, -0.4, 0.8):                                         # arrugas del gruñido, en V
        P.tono((np.abs(b - y - np.floor(np.abs(a) * 4) / 4 * 0.5) < 0.13) & P.ok, -1.8), P.tono((np.abs(b - y - 0.25 - np.floor(np.abs(a) * 4) / 4 * 0.5) < 0.13) & P.ok, 0.8)
    Q = H.piel("abajo")
    Q.mat(Q.ok, "tibiaF", 0.4)
    filos(H, lados=TODO5)
    doblar(H, lambda x, y, z: (x * np.interp(z, [-2.75, 2.75], [0.92, 1.05]) * np.interp(y, [0, 3], [1.12, 0.85]), 4.9 + y * np.interp(z, [-2.75, 0, 2.75], [0.86, 0.9, 1.45]), z - 5.25), {2: [H.cz]})
    partes.append(P4(sin_caras(H, "atras")))
    # ── los belfos: del hocico a las comisuras
    V = Zs(12, 3.25, 5, 653, m=0.25)
    V.B(0, 0, -1.0, 5.75, 2.75, 2, N, 0.1)
    tallada(V, [(0, -0.8), (2.75, 0.6)], sem=9)
    P = V.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(b - 0.62) < 0.13), -2.0), P.tono(P.ok & (np.abs(b - 0.38) < 0.13), 0.8)
    P.tono(P.ok & (np.abs(a - 3.4 - np.floor(b * 4) / 4 * 0.5) < 0.13) & (b > 0.8), -1.6), P.tono(P.ok & (np.abs(a - 4.4 - np.floor(b * 4) / 4 * 0.5) < 0.13) & (b > 0.8) & (b < 2), -1.6)
    Q = V.piel("abajo")
    Q.mat(Q.ok, "tibiaF", 0.8)
    filos(V, lados=TODO5)
    doblar(V, lambda x, y, z: (x * 0.96, 4.0 + y * np.interp(x, [0, 5.75], [0.9, 1.1]) - 0.105 * np.asarray(x, float) ** 2, z - 5.9 + 0.075 * np.asarray(x, float) ** 2), {0: [V.cx + 8, V.cx + 15]})
    par(sin_caras(V, "atras", "izq"))
    # ── las cejas, en V, y los ojos hundidos debajo
    E = Zs(12, 3.25, 4.5, 654, m=0.25)
    E.B(0, 0, -1.25, 5.75, 2.0, 2.0, N, 0.4)
    tallada(E, [(0, -0.8), (2, 0.7)], sem=13)
    P = E.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(b - 0.62) < 0.13), -1.8)
    for x in (1.2, 2.2, 3.4):
        P.tono(P.ok & (np.abs(a - x - np.floor(b * 4) / 4 * 0.4) < 0.13) & (b > 0.75), -1.2)
    T = E.piel("arriba")
    T.tono(T.ok, -0.9)
    filos(E, lados=TODO5 + ("abajo",))
    doblar(E, lambda x, y, z: (x, 8.15 + 0.42 * np.asarray(x, float) - 0.022 * np.asarray(x, float) ** 2 + y * np.interp(x, [0, 3, 5.75], [0.85, 1.1, 0.5]), z - 5.1 + 0.045 * np.asarray(x, float) ** 2), {0: [E.cx + 11, E.cx + 17]})
    par(sin_caras(E, "atras", "izq"))
    O = Zs(4.25, 2.75, 1.5, 656, m=0.25)
    O.B(-2, 0, 0, 2, 2.5, 0.25, "huecoF", 0.4)
    P = O.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    ojo = (b > 0.5) & (b < 2.0) & (np.abs(a) < 1.5) & (b > 0.5 + np.floor(np.maximum(0, a - 0.25) * 4) / 4 * 0.7)
    for s in (-1, 1):
        g = O.gemelo(0.2)
        P.luz(g, ojo if s > 0 else np.roll(ojo[::-1], -(P.n[0] - 2 * P.c0[0]), 0), "brasaG", surco=0)
        c = (s * 2.9, 7.0, -4.3)
        partes += [en_(g, c, (0, 0, s * 15))]
        partes.append(en_(solo_(O if s > 0 else espejo(O), "frente"), c, (0, 0, s * 15)))
    # ── cuernos, mechones de la melena y colmillos
    K = cuerno(657, [(3.0, 9.4), (5.2, 9.3), (6.7, 10.2), (7.2, 12.0)], 0.9, 0.18, mat="huesoF", cada=1.75, anillos=0.75)
    par(K, (0, 0, -2.4))
    R = [mechon(658 + i, w, l) for i, (w, l) in enumerate(((3.0, 3.5), (2.75, 2.75)))]
    for i, x, y, z, g in ((1, 4.2, 7.6, -1.5, -66), (0, 4.0, 5.6, -2.0, -97), (1, 4.9, 3.2, -0.6, -112), (0, 5.0, 1.3, -0.6, -140)):
        par(R[i], (x, y, z), (0, 0, g))
    partes.append(en_(R[0], (0.5, 8.4, -3.0), (0, 0, -4)))
    D = [colmillo_f(660 + i, w, h, 1.25, ch) for i, (w, h, ch) in enumerate(((1.75, 3.25, 0.35), (1.0, 1.5, 0.0), (1.4, 2.75, -0.3)))]
    par(D[0], (2.7, 4.7, -5.6), (0, 0, 180)), par(D[1], (1.0, 4.8, -6.5), (0, 0, 180))
    par(D[2], (4.0, -0.3, -2.8), (0, 0, 0))
    return pieza(*partes)


# ═════════════ EL PENDÓN ═════════════
def _asta_pendon(w):
    B = Zs(w, 0.8, 0.8, 656, m=0.25)
    B.B(-w / 2, 0, -0.4, w / 2, 0.75, 0.25, "bronceF", 0.0)
    P = B.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.floor(a * 4) % 9 == 0), -1.8)
    filos(B, lados=TODO5)
    return B


def pendon():
    """Estandarte morado rasgado pegado al muro (9 × 28 × 0.8). Origen: el centro de su orilla de arriba."""
    T = tela_pendon(655, 8.75, 27.75, colas=((-0.5, 0.0, 1.0), (0.0, 0.5, 0.78)), rasga=((-0.25, -20, 0.25, -14.5), (2.5, -17.5, 3.25, -15.5), (-3.5, -9.75, -2.75, -8.75)))
    return pieza(P4(T, (0, -0.2, -0.45)), P4(solo_(_asta_pendon(9.0), "frente", "arriba", "abajo", "der", "izq"), (0, -0.75, -0.35)))


# ═════════════ LA PUERTA ═════════════
def puerta():
    """Casa de la puerta: dos torreones y un puente cubierto de arco rebajado, con el rastrillo levantado y el casco del jefe encima. Paso libre 24 × 23 a lo largo de Z."""
    partes = []
    FIL = [0, 10, 20, 24, 38, 52, 66, 80, 96, 102, 116, 130, 144, 160, 170, 180, 194, 208]
    L = Zs(18, 52, 14, 660)                                             # un torreón, centrado en su eje (en el juego, x = ±20.5)
    L.B(-7.5, 0, -5, 7.5, 40.5, 5, "piedraF", 0.0)
    L.B(-8.5, 0, -6, 8.5, 5, 6, "piedraC", -0.6), L.B(-8, 5, -5.5, 8, 6, 5.5, "piedraC", 0.0)
    L.B(-8, 24, -5.5, 8, 25.5, 5.5, "bronceF", -0.3)
    L.B(-8.5, 40, -6, 8.5, 42.5, 6, "piedraC", 0.2)
    L.B(-9, 42.5, -6.5, 9, 45, 6.5, "piedraF", 0.2), L.Q(-6.75, 42.5, -4.25, 6.75, 46, 4.25)
    for x0, z0, x1, z1, h in ((-9, -6.5, -5, -4.25, 50.5), (-2, -6.5, 2, -4.25, 49), (5, -6.5, 9, -4.25, 47), (-9, 4.25, -5, 6.5, 48.5), (-2, 4.25, 2, 6.5, 51), (5, 4.25, 9, 6.5, 50), (-9, -1.75, -6.75, 1.75, 49.5), (6.75, -1.75, 9, 1.75, 50)):
        L.B(x0, 45, z0, x1, h, z1, "piedraF", 0.4)
    L.Q(-9, 49, -7, -7.5, 51, 0), L.Q(5, 48.5, 4, 6.5, 51, 7), L.Q(0.75, 47.75, -7, 2, 50, -4)                       # almenas mordidas
    for x in (-6, -2, 2, 6):
        for z in (-1, 1):
            L.B(x - 0.75, 38, min(z * 5, z * 6), x + 0.75, 40, max(z * 5, z * 6), "piedraC", -0.5)
    L.Q(6, 0, -7, 9, 3, -4.5)
    G = L.gemelo(0.2)
    for lado in CUATRO:
        P = L.piel(lado)
        ancho = 7.5 if lado in ("frente", "atras") else 5
        sillarF(P, L.r, filas=FIL, zona=np.broadcast_to(AB(P)[1] < 41, P.n) | np.broadcast_to(AB(P)[1] > 42, P.n))
        esquinas_p(P, L, [24, 38, 52, 66, 80, 96], a0=-ancho, a1=ancho), esquinas_p(P, L, [102, 116, 130, 144, 160], a0=-ancho, a1=ancho)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        K = P.mats("piedraC") & ((b < 6) | (b > 40))
        P.tono(K & (np.floor(a * 4) % 22 == 0), -2.2)
        Z = P.mats("bronceF")                                           # la faja de bronce, con sus remaches
        P.tono(Z & (np.floor(a * 4 + 402) % 9 < 2) & (np.abs(b - 24.75) < 0.26), 2.6), P.tono(Z & (np.floor(a * 4 + 402) % 9 < 2) & (np.abs(b - 24.37) < 0.13), -2.0)
        degrada(P, [(0, -1.6), (6, -0.8), (24, 0.0), (40, 0.5), (52, 0.8)])
        if lado != "frente":
            for y in ((29.0,) if lado == "atras" else (12.5, 29.0)):
                ventana_p(P, G, 0, y, 2.0, 5.5, 1.0, 0.75)
        grieta(P, L.r, int(L.r.integers(-16, 16)), 150, 60, 0.3, -1.0)
    manchas(L, "cardenillo", ("bronceF",), 0.15, 6, CUATRO)
    ceniza(L, 0.35, sobre=PIEDRA_F)
    filos(L, lados=CUATRO)
    L.sin_piso()
    for s, g in ((1, 0), (-1, 180)):
        partes += [en_(L, (s * 20.5, 0, 0), (0, g, 0)), en_(G, (s * 20.5, 0, 0), (0, g, 0))]
    # ── el puente cubierto: cuerpo, cornisa y almenas
    Rr = (13.25 ** 2 + 6.0 ** 2) / 12.0                                  # radio del arco: 6 de flecha en 26.5 de claro
    yc = 30.0 - Rr
    B = Zs(27, 20, 10, 661)                                             # local: y − 24
    x, y, z = B.xyz(1.0)
    B.forma((np.abs(x) < 13) & (y < 14) & (np.abs(z) < 4) & (np.hypot(x, y + 24 - yc) > Rr + 1.2), "piedraF", 0.0)
    B.B(-13, 13.5, -4.75, 13, 15, 4.75, "piedraC", 0.2)
    for x0, x1, h in ((-11.75, -8.25, 18.75), (7.75, 11.5, 17.25)):
        B.B(x0, 15, -4.25, x1, h, -2.75, "piedraF", 0.4), B.B(-x1, 15, 2.75, -x0, h - 0.5, 4.25, "piedraF", 0.4)
    B.B(-5.5, 15, -4.5, 5.5, 17, 4.5, "piedraC", 0.3)                    # el pedestal del casco
    for lado in ("frente", "atras"):
        P = B.piel(lado)
        sillarF(P, B.r, filas=[0, 12, 26, 40, 54, 68, 80], ancho=(16, 26))
        a, b = AB(P)
        P.tono(P.mats("piedraC") & (np.floor(a * 4 + 408) % 24 == 0), -2.2)
        degrada(P, [(0, -0.8), (8, 0.0), (18, 0.6)])
    ceniza(B, 0.35, sobre=PIEDRA_F)
    filos(B, lados=("frente", "atras"))
    M = np.zeros(B.m.shape, bool)
    M[:, :B.cy + B.q(13.5), :] = True                                   # los escalones del arco los tapan las dovelas
    for lado in ("der", "izq", "abajo"):
        B.esconder(lado, M)
    partes.append(P4(sin_orilla(B, "der", "izq"), (0, 24, 0)))
    m = round((Rr + 1.25) * math.asin(13.25 / Rr) * 4) / 4               # medio largo de la barra de dovelas
    A = Zs(2 * m, 2.5, 10, 665, m=0.25)
    A.B(-m, 0, -4.75, m, 2.5, 4.75, "piedraC", 0.1)
    n = 13                                                              # dovelas: nones, para que haya clave
    for lado in ("frente", "atras", "abajo"):
        P = A.piel(lado)
        a = np.broadcast_to(AB(P)[0], P.n)
        q = (a + m) / (2 * m) * n
        P.tono(P.ok, np.array(VAR_F)[(np.floor(q).astype(int) * 3 + 1) % 7].astype(np.float32) * 0.9)
        P.tono(P.ok & (q % 1.0 < 0.11), -2.6), P.tono(P.ok & (q % 1.0 >= 0.11) & (q % 1.0 < 0.2), 0.9)
        if lado == "abajo":
            P.tono(P.ok, -0.8)
    filos(A, lados=("frente", "atras"))
    an = math.asin(13.25 / Rr)
    doblar(A, lambda x, y, z: ((Rr + y) * np.sin(np.asarray(x, float) / m * an), yc + (Rr + y) * np.cos(np.asarray(x, float) / m * an), z), {0: [A.cx + int(round(m * C * v)) for v in (-0.75, -0.5, -0.25, 0, 0.25, 0.5, 0.75)]})
    partes.append(P4(sin_caras(A, "der", "izq", "arriba")))
    partes += joya((0, 34.6, -4.4)) + joya((0, 34.6, 4.4), (0, 180, 0))
    partes += [(Q, dict(k, en=(k["en"][0], k["en"][1] + 41 * C, k["en"][2]))) for Q, k in yelmo_chico()]
    # ── el rastrillo levantado: barrotes, travesaños y púas
    xs = (-10.5, -7, -3.5, 0, 3.5, 7, 10.5)
    H = Zs(25, 7, 2, 663, m=0.25)                                       # local: y − 25.25
    for i, x in enumerate(xs):
        H.B(x - 0.75, 0.75 if i in (1, 4) else 0, -0.5, x + 0.75, 6.25, 0.5, "hierroF", 0.0)
    H.B(-12, 2.25, -0.75, 12, 3.5, 0.75, "hierroF", 0.4)
    for lado in ("frente", "atras"):
        P = H.piel(lado)
        a, b = AB(P)
        for x in xs:
            P.tono(P.ok & (np.abs(a - x) < 0.26) & (np.abs(b - 2.9) < 0.26), 2.4)
        P.tono(P.ok, np.broadcast_to(np.interp(b, [0, 6], [0.4, -1.8]), P.n).astype(np.float32))
    manchas(H, "oxidoF", ("hierroF",), 0.22, 6, CUATRO)
    filos(H, lados=CUATRO)
    partes.append(P4(sin_caras(H, "arriba"), (0, 25.25, 0)))
    T = punta_f(664, 1.75, 1.75, 1.25)
    for i, x in enumerate(xs):
        partes.append(en_(T, (x, 26.0 if i in (1, 4) else 25.25, 0), (0, 0, 180)))
    # ── pendones al frente y púas en los zócalos
    for s in (-1, 1):
        partes += [(Q, dict(k, en=(k["en"][0] + s * 20.5 * C, k["en"][1] + 38.25 * C, k["en"][2] - 5.65 * C))) for Q, k in pendon()]
    Q = punta_f(669, 2.0, 3.0)
    for s in (-1, 1):
        for x in (15.0, 20.5, 26.0):
            partes += [en_(Q, (s * x, 2.6, -5.5), (-78, 0, 0)), en_(Q, (s * x, 2.6, 5.5), (78, 0, 0))]
    return pieza(*partes)


# ═════════════ EL PISO DEL PUENTE ═════════════
def puente_f():
    """Piso del puente levadizo (22 × 0.6 × 20): tablones viejos con flejes de hierro y orillas de tronco; arriba plano a y = 0.6 (el relieve va pintado)."""
    L = Zs(22, 0.75, 20, 670, m=0.25)
    r = L.r
    for i in range(10):                                                  # las puntas de los tablones, disparejas, debajo de los troncos de la orilla
        z0 = -10 + i * 2
        L.B(-10.5, 0, z0, 10.5, 0.5, z0 + 2, "maderaF", (-0.6, 0.2, -0.2, 0.7, 0.0, -0.9, 0.5, -0.3, 0.3, -0.5)[i])
    L.B(-11, 0, -10, -9.75, 0.5, 10, "maderaF", -1.4), L.B(9.75, 0, -10, 11, 0.5, 10, "maderaF", -1.4)
    P = L.piel("arriba")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    medio = np.abs(a) < 9.75
    fila = np.clip(np.floor((b + 10) / 2).astype(int), 0, 9)
    g = ruido3((*P.n, 1), (18, 1.5, 1), 4)[..., 0]
    P.tono(P.ok & medio & (g > 0.62), -1.0), P.tono(P.ok & medio & (g < 0.3), 0.8)
    for i, x, k in ((0, -3.2, 5), (3, 5.0, 4), (4, -6.8, 6), (6, 2.0, 5), (8, -1.0, 4), (9, 7.6, 5)):                              # nudos de la madera
        d = np.hypot((a - x) / 1.6, b + 9 - i * 2)
        P.tono(medio & (d < 0.3), -2.2), P.tono(medio & (np.abs(d - 0.5) < 0.12), -1.0)
    for i, x in ((1, -3.5), (3, 2.5), (5, 5.0), (6, -6.0), (8, 4.0)):    # tablones remendados: una junta a lo ancho y sus clavos
        J = medio & (fila == i)
        P.tono(J & (np.abs(a - x) < 0.13), -3.0), P.tono(J & (np.abs(a - x - 0.25) < 0.13), 0.9)
        P.tono(J & (np.abs(np.abs(a - x) - 0.75) < 0.13) & (np.abs(np.abs(b + 9 - i * 2) - 0.5) < 0.13), -2.6)
    for i, s in ((2, 3), (7, 8)):                                        # dos tablones quemados, de orilla carcomida
        q = ruido3((*P.n, 1), 8, s)[..., 0] + 0.25 - np.abs(a + (3 if i == 2 else -4)) / 26
        C_ = medio & (fila == i)
        P.mat(C_ & (q > 0.36), "quemadaF", 0.2), P.tono(C_ & (q > 0.36) & (q < 0.42), -1.4), P.tono(C_ & (q > 0.3) & (q <= 0.36), -1.8)
        P.tono(C_ & (q > 0.42) & (np.floor(a * 4 + 100) % 5 == 0), -1.0), P.tono(C_ & (q > 0.42) & (np.floor(b * 4) % 4 == 1), 0.9)      # cuarteadura del carbón
    P.tono(medio & (np.floor(b * 4 + 40) % 8 == 0), -3.4), P.tono(medio & (np.floor(b * 4 + 40) % 8 == 7), 1.0), P.tono(medio & (np.floor(b * 4 + 40) % 8 == 1), -0.8)
    for x in (-6.0, 6.0):                                                # flejes de hierro, con remaches y óxido
        F = (np.abs(a - x) < 0.75) & P.ok
        P.mat(F, "hierroF")
        P.L.t[P.idx(F)] = 0.0
        P.tono(F & (a - x < -0.5), 1.0), P.tono(F & (a - x > 0.5), -1.6), P.tono((np.abs(a - x - 0.87) < 0.13) & P.ok, -1.8)
        R = F & (np.abs(a - x) < 0.26) & (np.floor(b * 4 + 40) % 8 >= 3) & (np.floor(b * 4 + 40) % 8 < 5)
        P.tono(R, 2.4), P.tono(F & (np.abs(a - x) < 0.26) & (np.floor(b * 4 + 40) % 8 == 2), -1.8)
    manchas(L, "oxidoF", ("hierroF",), 0.25, 7, ("arriba",))
    for s in (-1, 1):                                                    # los troncos: lomo claro, orilla oscura, amarres
        T = (s * a > 9.75) & P.ok
        d = s * a - 9.75
        P.tono(T, np.interp(d, [0, 0.4, 0.8, 1.25], [-1.6, 0.9, 0.6, -0.8]).astype(np.float32))
        P.tono(T & (ruido3((*P.n, 1), (1.5, 14, 1), 9)[..., 0] > 0.62), -1.0)
        for z in (-6.5, 0.5, 7.0):
            K = T & (np.abs(b - z - s * 0.5) < 0.5)
            P.mat(K, "cuerdaF", 0.0), P.tono(K & (np.floor((a + b) * 4) % 3 == 0), -1.4)
    filos(L, lados=CUATRO)
    L.sin_piso()
    doblar(L, lambda x, y, z: (x, y * 1.2, z), {})                       # 0.5 de cubitos → 0.6 exactos
    return pieza(P4(L))


# ═════════════ LA CATAPULTA ═════════════
def rueda_f(sem, R, g, mat="maderaF", quemada=False):
    """Rueda maciza de ocho lados: tablones, llanta y maza de bronce; el eje va a lo largo de X y el centro en el origen."""
    L = Zs(g + 0.75, R, 2 * R, sem, bajo=R, m=0.25)
    L.B(-g / 2, -R, -R, g / 2, R, R, mat, 0.0)
    for lado in ("der", "izq"):
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        e = np.maximum(np.abs(a), np.abs(b))                              # en el octágono, esto es paralelo a la orilla
        P.tono(P.ok & (np.floor(a * 4 + 100) % 7 == 0), -2.6), P.tono(P.ok & (np.floor(a * 4 + 100) % 7 == 1), 0.8)
        P.tono(P.ok & (ruido3((*P.n, 1), (1.5, 12, 1), sem)[..., 0] > 0.62), -0.9)
        aro = e > R - 0.75
        P.mat(aro & P.ok, "bronceF", -0.3), P.tono((np.abs(e - R + 0.87) < 0.13) & P.ok, -2.2)
        P.tono(aro & (np.abs(e - R + 0.38) < 0.13) & (np.floor((a + b) * 4 + 100) % 7 < 2), 2.0)
        for c in (-R * 0.45, R * 0.45):                                   # dos travesaños clavados
            T = (np.abs(b - c) < 0.38) & (np.abs(a) < R - 1.0)
            P.mat(T & P.ok, "hierroF", 0.0), P.tono((np.abs(b - c + 0.5) < 0.13) & (np.abs(a) < R - 1.0) & P.ok, -1.6), P.tono(T & (np.floor(a * 4 + 100) % 6 == 2) & (np.abs(b - c) < 0.26), 2.0)
    for lado in ("arriba", "abajo", "frente", "atras"):
        P = L.piel(lado)
        P.mat(P.ok, "bronceF", -0.8)
        a, b = AB(P)
        P.tono(P.ok & (np.floor((a if lado in ("frente", "atras") else b) * 4 + 100) % 9 == 0), -1.4)
    if quemada:
        quema(L, -R * 0.4, R * 0.6, lados=("der", "izq"), sem=sem)
    filos(L, lados=CUATRO)
    doblar(L, lambda x, y, z: (lambda q: (x, q[0] * R, q[1] * R))(ochavo(np.asarray(y, float) / R, np.asarray(z, float) / R)), {1: [L.cy], 2: [L.cz]})
    M = Zs(g + 1.25, 1, 2, sem + 1, bajo=1, m=0.25)                       # la maza
    M.B(-g / 2 - 0.5, -0.75, -0.75, g / 2 + 0.5, 0.75, 0.75, "bronceF", 0.4)
    for lado in ("der", "izq"):
        P = M.piel(lado)
        a, b = AB(P)
        P.tono(P.ok & (np.maximum(np.abs(a), np.abs(b)) < 0.4), -2.4)
    filos(M, lados=SEIS)
    doblar(M, lambda x, y, z: (lambda q: (x, q[0] * 0.95, q[1] * 0.95))(ochavo(np.asarray(y, float) / 0.75, np.asarray(z, float) / 0.75)), {1: [M.cy], 2: [M.cz]})
    return [P4(L), P4(M)]


def catapulta():
    """Catapulta gigante quebrada sobre un islote de roca (22 de ancho): brazo partido, una rueda zafada, el bolaño al lado."""
    partes = [en_(penasco(680, 19.5, 2.5, 21, 0.8), (0.75, 0, 1.0), (0, 14, 0)), en_(penasco(681, 13, 2.0, 12, 0.78), (-4.2, 0, -6.0), (0, 40, 0)),
              en_(penasco(682, 10, 1.5, 9, 0.76), (5.4, 0, -8.4), (0, -20, 0)), en_(penasco(683, 6.5, 3.75, 6, 0.62), (-7.0, 0, 4.6), (0, 30, 5))]
    m, y, Q = "maderaF", 0.0, []
    for s in (-1, 1):                                                    # el bastidor (y = 0 el centro de los largueros; frente −Z)
        Q.append(viga((s * 3.6, y, 9.5), (s * 3.6, y, -9.5), 1.75, sem=1, fajas=(1.0, -1.0)))
        Q.append(viga((s * 3.6, y + 0.6, 4.6), (s * 3.2, y + 9.4, -0.6), 1.35, sem=2))
        Q.append(viga((s * 3.6, y + 0.6, -6.2), (s * 3.2, y + 9.4, -1.2), 1.35, sem=2, quemada=0.55 if s > 0 else None))
    Q.append(viga((-5.0, y + 9.6, -0.9), (5.0, y + 9.6, -0.9), 1.9, mat="maderaF", sem=3, fajas=(0.75, 3.4, -3.4, -0.75)))
    for z in (-7.4, 6.8):
        Q.append(viga((-3.6, y + 0.2, z), (3.6, y + 0.2, z), 1.25, sem=4, sin=("arriba", "abajo")))
    M = Zs(6.5, 1.5, 3, 684, bajo=1.5, m=0.25)                            # la madeja de cuerda que da la fuerza, entre los largueros
    M.B(-2.75, -1.25, -1.25, 2.75, 1.25, 1.25, "cuerdaF", 0.0)
    for lado in ("frente", "atras", "arriba"):
        P = M.piel(lado)
        a, b = plano(P, 1)
        P.tono(P.ok & (np.floor(a - b * 0.5 + 100) % 4 == 0), -2.0), P.tono(P.ok & (np.floor(a - b * 0.5 + 100) % 4 == 2), 0.9)
    filos(M, lados=TODO5)
    Q.append(P4(M, (0, y + 0.6, 2.2)))
    Q.append(viga((0, y + 0.8, 2.4), (0, y + 11.6, -2.7), 1.75, sem=5, quemada=0.75, fajas=(3.0,), rota=True))                  # el brazo, partido
    Q += [en_(soga(687, [(0, 0), (0.5, -2.0), (0.2, -4.2), (0.9, -6.0)], 0.3, 2.0), (2.2, y + 8.8, -1.6), (0, 30, 0))]
    R = rueda_f(686, 2.9, 1.25)
    for x, z in ((-5.35, 6.4), (5.35, 6.4), (5.35, -6.6)):
        Q += grupo(R, (0, 0, 0), (float(z * 5), 0, 0), (x, y - 0.4, z))
    gQ, mQ = (3.5, 8, 5), (0.6, 5.0, 0.6)                                 # ladeado: le falta la rueda de adelante
    partes += grupo(Q, (0, 0, 0), gQ, mQ)
    partes += grupo(R, (0, 0, 0), (0, 24, 74), (-7.4, 2.9, -7.4))          # la que se zafó, tirada en la roca
    # la otra mitad del brazo, caída al frente con su cuchara
    corte = tuple(a + b for a, b in zip(girado((0.2, 10.4, -3.1), (0, 0, 0), gQ), mQ))
    partes.append(viga(corte, (3.8, 3.4, -12.8), 1.5, sem=6, quemada=0.12, fajas=(-2.0,)))
    K = Zs(6.5, 3, 6.5, 685, m=0.25)
    K.B(-3, 0, -3, 3, 2.5, 3, "maderaF", -0.2), K.Q(-2.25, 0.75, -2.25, 2.25, 4, 2.25)
    fibra(K, sem=5, eje="a", tablas_=5)
    for lado in CUATRO:
        P = K.piel(lado)
        b = AB(P)[1]
        P.mat(P.ok & ((b > 1.9) | (b < 0.5)), "bronceF", 0.2)
        P.tono(P.mats("bronceF") & (np.floor(AB(P)[0] * 4 + 100) % 8 == 2), 2.0)
    P = K.piel("arriba")
    P.mat(P.ok & (P.d - K.cy > 8), "bronceF", 0.4), P.tono(P.ok & (P.d - K.cy < 8), -1.6)
    manchas(K, "cardenillo", ("bronceF",), 0.2, 6, CUATRO)
    filos(K, lados=TODO5)
    partes.append(en_(K, (4.0, 2.6, -13.4), (-46, -16, -6)))
    B = Zs(4.5, 2.25, 4.5, 688, bajo=2.25, m=0.25)                        # el bolaño de piedra
    B.B(-2.1, -2.1, -2.1, 2.1, 2.1, 2.1, "piedraF", 0.2)
    for lado in TODO5:
        P = B.piel(lado)
        g = ruido3((*P.n, 1), 4, 3)[..., 0]
        P.tono(P.ok & (g > 0.62), -1.2), P.tono(P.ok & (g < 0.32), 0.9)
    def bola(x, y, z):
        v = np.stack([np.asarray(q, float) * np.ones_like(np.asarray(x + y + z, float)) for q in (x, y, z)]) / 2.1
        n = np.sqrt((v ** 2).sum(0)) + 1e-9
        return tuple(v * np.max(np.abs(v), 0) / n * 2.3)
    doblar(B, bola, {0: [B.cx], 1: [B.cy], 2: [B.cz]})
    partes.append(en_(B, (-2.2, 3.6, -10.4), (10, 24, 14)))
    return pieza(*partes)


# ═════════════ LA TORRE DE ASEDIO ═════════════
def torre_asedio():
    """Torre de asalto a medio quemar, echada 7° hacia atrás sobre su islote: caja de tablones, piso de arriba en los puros huesos, puente caído y ariete de cabeza de carnero al frente (−Z)."""
    partes = [en_(penasco(690, 19, 2.75, 16.5, 0.84), (0, 0, 0.3), (0, 10, 0)), en_(penasco(691, 9, 2.0, 7, 0.76), (3.2, 0, -5.2), (0, -30, 0)), en_(penasco(692, 6, 4.0, 5.5, 0.6), (-5.0, 0, 5.4), (0, 40, 4))]
    Q, m, W, D = [], "maderaF", 6.0, 4.25
    k = lambda y: np.interp(y, [0, 48], [1.0, 0.8])
    # ── la caja, en dos pisos (y = 0 su piso)
    L = Zs(13.5, 30, 10, 695, m=0.25)
    L.B(-W, 0, -D, W, 29, D, m, 0.0)
    for y in (0, 14, 27.5):
        L.B(-W - 0.5, y, -D - 0.5, W + 0.5, y + 1.5, D + 0.5, m, -0.5)
    for lado in CUATRO:
        P = L.piel(lado)
        w = W if lado in ("frente", "atras") else D
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        pared = np.abs(P.d - (L.cz if lado in ("frente", "atras") else L.cx)) <= int((D if lado in ("frente", "atras") else W) * C)
        vig = ~pared & P.ok
        tablas_p(P, L.r, pared & (b < 14) & P.ok, 2.0, "h"), tablas_p(P, L.r, pared & (b > 14) & P.ok, 2.0, "v")
        poste = pared & (np.abs(a) > w - 1.25) & P.ok                    # los postes de las esquinas y una tornapunta por piso
        diag = pared & (np.abs(a) < w - 1.25) & ((np.abs(a / (w - 1.25) * 6.2 - (b - 7.8)) < 0.8) | (np.abs(-a / (w - 1.25) * 6.0 - (b - 21.5)) < 0.8))
        for Z, t in ((diag, 0.2), (poste, 0.3)):
            P.tono(dilata(Z, 1) & ~Z & pared, -1.8)
            P.L.t[P.idx(Z)] = t
            P.tono(Z & (ruido3((*P.n, 1), (1.6, 14, 1), 7)[..., 0] > 0.62), -1.1)
        P.tono(poste & (np.abs(a) < w - 1.0), 0.9)
        fv = np.floor(a * 4 + 100)
        P.tono(vig & (ruido3((*P.n, 1), (14, 1.6, 1), 8)[..., 0] > 0.6), -1.1)
        for y in (0, 14, 27.5):                                           # cinchos de bronce en las esquinas y clavos
            E = vig & (np.abs(b - y - 0.75) < 0.75) & (np.abs(a) > w - 1.25)
            P.mat(E, "bronceF", 0.0), P.tono(E & (np.abs(np.abs(a) - w + 0.4) < 0.26) & (np.abs(b - y - 0.75) < 0.26), 2.2)
            P.tono(vig & (np.abs(b - y - 0.75) < 0.13) & (fv % 11 == 5) & (np.abs(a) < w - 1.25), 2.2)
        if lado == "frente":                                             # cueros clavados y tablones que faltan
            for x0, y0, x1, y1 in ((-4.0, 17.0, 0.5, 24.0), (1.5, 2.5, 4.6, 6.0)):
                C_ = RR(P, x0, y0, x1, y1) & ~RR(P, x1 - 0.75, y0, x1, y0 + 0.75) & ~RR(P, x0, y1 - 1, x0 + 0.5, y1)
                P.mat(C_, "cueroG", 0.8), P.L.t.__setitem__(P.idx(C_), 0.9)
                P.tono(C_ & (gordo(L.r, P.n, 5) > 0.6), -0.9), P.tono(C_ & ~dilata(~C_, 0) & dilata(~C_, 1), 1.0), P.tono(dilata(C_, 1) & ~C_, -1.8)
                for x in (x0 + 0.4, (x0 + x1) / 2, x1 - 1.1):
                    P.tono(C_ & (np.abs(a - x) < 0.13) & (np.abs(b - y1 + 0.4) < 0.13), 2.4)
            hueco_tablas(P, L.r, 1.0, 16.5, 4.4, 24.5, 99, brasa=0.3, viga_=2.6), hueco_tablas(P, L.r, -2.1, 5.0, 2.1, 10.0, 2.0)
        elif lado == "atras":
            hueco_tablas(P, L.r, -4.0, 2.0, 0.0, 10.0, 2.0, viga_=-2.0), hueco_tablas(P, L.r, -1.0, 17, 3.8, 25, 99, brasa=0.3)
        else:
            hueco_tablas(P, L.r, -1.0, 8.0, 2.4, 12.0, 2.0, brasa=0.0), hueco_tablas(P, L.r, -2.6, 18.5, 1.0, 26, 99, brasa=0.35, viga_=-1.0)
    quema(L, 17, 33, lados=CUATRO, brasa=0.0, sobre=("maderaF", "cueroG"))
    P = L.piel("arriba")
    tablas_p(P, L.r, P.ok, 1.5, "h"), P.mat(P.ok, "quemadaF")
    filos(L, lados=TODO5)
    doblar(L, lambda x, y, z: (x * k(y), y, z * k(y)), {})
    Q.append(P4(L))
    # ── el piso de arriba, en los puros huesos
    q = lambda x, y, z: (x * float(k(y)), y, z * float(k(y)))
    for (x, z), h, r_ in (((5.4, -3.7), 45.5, True), ((-5.4, -3.7), 39.0, True), ((5.4, 3.7), 47.0, True), ((-5.4, 3.7), 43.5, True)):
        Q.append(viga(q(x, 28.5, z), q(x, h, z), 1.4, mat="quemadaF", sem=10, rota=r_, sin=("abajo",)))
    for p0, p1, w in (((-5.4, 37.0, -3.7), (6.6, 38.0, -3.7), 1.1), ((5.4, 41.5, -4.6), (5.4, 41.0, 4.6), 1.1), ((-5.6, 40.6, 3.7), (6.0, 41.2, 3.7), 1.1), ((-5.4, 36.5, -4.4), (-5.4, 38.0, 4.4), 1.1), ((5.0, 29.0, 3.7), (-5.0, 40.0, 3.7), 0.9)):
        Q.append(viga(q(*p0), q(*p1), w, mat="quemadaF", sem=11, sin=("abajo", "arriba") if w < 1 else ()))
    T = Zs(5.5, 9, 1, 698, m=0.25)                                        # los tablones que quedaron
    for i, h in enumerate((8.0, 5.5, 6.75)):
        T.B(-2.0 + i * 1.5, 0, -0.25, -0.5 + i * 1.5, h, 0.25, m, (0.3, -0.5, 0.0)[i])
    fibra(T, sem=12, lados=("frente", "atras"), tablas_=6)
    quema(T, 1.0, 5.5, lados=TODO5, brasa=0.25)
    filos(T, lados=CUATRO)
    sin_caras(T, "abajo")
    Q += [en_(T, q(-2.6, 29.0, -3.9), (0, 180, 0)), en_(T, q(5.6, 29.0, 1.0), (0, 90, 0))]
    # ── el puente de asalto, caído, colgando de una cuerda
    B = Zs(8, 8.25, 1.5, 699, m=0.25)
    B.B(-3.75, 0, -0.25, 3.75, 7.5, 0.25, m, 0.0), B.B(-3.75, 1.0, -0.5, 3.75, 2.0, -0.25, m, -0.6), B.B(-3.75, 5.25, -0.5, 3.75, 6.25, -0.25, m, -0.6)
    B.Q(-3.75, 6.5, -1, -2.25, 8, 1), B.Q(0, 7.0, -1, 1.5, 8, 1), B.Q(2.5, 6.5, -1, 4, 8, 1)
    fibra(B, sem=13, lados=("frente", "atras"), tablas_=6)
    quema(B, 3.0, 8.0, lados=("frente", "atras"), sem=9, brasa=0.25)
    filos(B, lados=CUATRO)
    Q.append(en_(sin_caras(B, "abajo"), q(0.2, 28.8, -4.9), (-122, 0, 5)))
    Q.append(en_(soga(687, [(0, 0), (0.5, -2.0), (0.2, -4.2), (0.9, -6.0)], 0.3, 3.0), q(3.4, 32.0, -4.4), (0, 60, 0)))
    # ── ruedas, metidas en la ceniza
    R = rueda_f(696, 3.0, 1.25)
    sin_caras(R[1][0], "izq")                                            # la maza no se ve por dentro
    for s in (-1, 1):
        for z in (-3.1, 3.3):
            Q += grupo(grupo(R, (0, 0, 0), (float(20 * z + 30 * s), 0, 0)), (0, 0, 0), (0, 0 if s > 0 else 180, 0), (s * 7.0, 0.6, z))
    # ── el ariete: tronco con cinchos y cabeza de carnero de bronce
    Q.append(viga((0, 8.2, -2.0), (0, 7.6, -7.4), 2.0, sem=12, fajas=(3.4,), sin=("abajo",)))
    Q += grupo(carnero(), (0, 0, 0), (4, 0, 0), (0, 6.0, -8.2))
    partes += grupo(Q, (0, 0, 0), (7, 0, 1.5), (0, 2.6, -1.4))
    return pieza(*partes)


# ═════════════ LOS ARCOS ═════════════
def arcos():
    """Acueducto roto a lo largo de X (52 × 52 × 10): tres pilares, un arco entero, el arranque del otro y el canal quebrado encima."""
    FIL = [0, 12, 26, 40, 54, 68, 82, 96, 110, 118, 128]
    P1 = Zs(9, 32, 9, 700, m=0.25)
    P1.B(-3.5, 0, -3.5, 3.5, 30, 3.5, "piedraF", 0.0), P1.B(-4.25, 0, -4.25, 4.25, 3, 4.25, "piedraC", -0.6)
    P1.B(-4.0, 27.5, -4.0, 4.0, 29.5, 4.0, "piedraC", 0.0), P1.B(-4.5, 29.5, -4.5, 4.5, 32, 4.5, "piedraC", 0.2)
    for lado in CUATRO:
        P = P1.piel(lado)
        sillarF(P, P1.r, filas=FIL, ancho=(12, 20))
        esquinas_p(P, P1, FIL[1:9], w=(2.5, 1.5), a0=-3.5, a1=3.5)
        degrada(P, [(0, -1.8), (8, -0.6), (32, 0.5)])
        tibio(P, 1.75)
        grieta(P, P1.r, int(P1.r.integers(-6, 6)), 90, 50, 0.2, -1)
        hollin(P, 0, 4, 4, 7, 1.4, MURO + CLARA)
    ceniza(P1, 0.4, sobre=PIEDRA_F)
    filos(P1)
    P1.sin_piso()
    partes = [en_(P1, (-21.75, 0, 0)), en_(P1, (0, 0, 0), (0, 90, 0))]
    P3 = Zs(9, 20, 9, 701, m=0.25)                                       # el que sólo llega a la mitad
    P3.B(-3.5, 0, -3.5, 3.5, 13.5, 3.5, "piedraF", 0.0), P3.B(-4.25, 0, -4.25, 4.25, 3, 4.25, "piedraC", -0.6)
    P3.B(-3.5, 13.5, -3.5, 1.75, 17, 3.5, "piedraF", 0.3), P3.B(-3.5, 17, -1.0, -0.5, 20, 3.5, "piedraF", 0.4)
    P3.Q(-4, 14.5, -4, -1.5, 18, -1.5), P3.Q(1.0, 11.0, -4, 4, 14, 0.5), P3.Q(0.0, 15.25, 1.5, 2, 18, 4)
    for lado in CUATRO:
        P = P3.piel(lado)
        sillarF(P, P3.r, filas=[0, 12, 26, 40, 54, 68, 82], ancho=(12, 20), gasta=0.8)
        esquinas_p(P, P3, FIL[1:5], w=(2.5, 1.5), a0=-3.5, a1=3.5)
        degrada(P, [(0, -1.8), (8, -0.6), (18, 0.2)])
        tibio(P, 1.75)
        grieta(P, P3.r, int(P3.r.integers(-8, 8)), 52, 34, 0.3, -1)
    ceniza(P3, 0.5, sobre=PIEDRA_F)
    filos(P3)
    P3.sin_piso()
    partes.append(en_(P3, (21.75, 0, 0), (0, 180, 0)))
    # ── el arco: una barra derecha con dovelas pintadas que se dobla en medio punto
    def anillo(sem, grados, n, ri=7.25, g=4.0, f=7.0, clave=False):
        lg = round(math.radians(grados) * (ri + g / 2) * 4) / 4
        L = Zs(lg, g + 1, f + 2, sem, m=0.25)
        L.B(-lg / 2, 0, -f / 2, lg / 2, g, f / 2, "piedraC", 0.0)
        if clave:
            L.B(-lg / n / 2, 0, -f / 2 - 0.75, lg / n / 2, g + 0.75, f / 2 + 0.75, "piedraC", 0.8)
        t = np.array(VAR_F)[(np.arange(n + 2) * 3 + 2) % 7]
        for lado in ("frente", "atras", "arriba", "abajo"):
            P = L.piel(lado)
            a, b = AB(P)
            u = (a + lg / 2) / lg * n
            P.tono(P.ok, np.broadcast_to(t[np.clip(np.floor(u).astype(int), 0, n)], P.n).astype(np.float32))
            P.tono(P.ok & (u % 1.0 < 0.075), -2.8), P.tono(P.ok & (u % 1.0 >= 0.075) & (u % 1.0 < 0.15), 0.8)
            if lado == "abajo":
                P.mat(P.ok & (gordo(L.r, P.n, 4) > 0.5), "piedraT"), P.tono(P.ok, -0.6)
            if lado in ("frente", "atras"):
                P.tono(P.ok & (np.abs(b - g + 0.75) < 0.13), -1.4), P.tono(P.ok & (np.abs(b - 0.6) < 0.13), -1.2)
            if clave and lado in ("frente", "atras"):                    # la clave lleva el rombo del señor
                u_, v_ = plano(P, 1)
                d = np.round(np.abs(u_) + np.abs(v_ - 9))
                P.mat(P.ok & ((d == 5) | (d == 4) | (d == 1)), "bronceF", 0.4), P.tono(P.ok & ((d == 6) | (d == 3) | (d == 2)), -1.8)
        filos(L, lados=("frente", "atras"))
        r0 = math.radians(grados)

        def h(x, y, z):
            an = np.asarray(x, float) / lg * r0                          # 0 = la clave
            return (ri + y) * np.sin(an), (ri + y) * np.cos(an), z
        return doblar(L, h, {0: [L.cx + int(round((-0.5 + i / n) * lg * C)) for i in range(1, n)]})
    A = anillo(703, 180, 9, clave=True)
    partes.append(P4(sin_puntas(A), (-10.875, 32, 0)))
    B = anillo(704, 60, 3)
    partes.append(en_(sin_puntas(B, "izq"), (10.875, 32, 0), (0, 0, 60)))
    # ── el muro sobre los arcos y el canal, quebrados en escalones hacia el tercer pilar
    D = Zs(35, 20, 11, 705)                                              # local: x + 10.875, y − 32
    x, y, z = [np.broadcast_to(v, D.m.shape) for v in D.xyz(1)]
    z1 = np.broadcast_to(D.xyz(0.25)[2], D.m.shape)
    borde = np.array([13, 13, 14, 14, 15, 15, 17, 17, 16, 16, 18, 18, 17, 17, 14, 14, 12, 12, 9, 9, 9])[np.clip(np.floor(y).astype(int), 0, 20)]
    D.forma((np.abs(z1) < 3.0) & (x > -14.5) & (x < borde) & (y < 12) & (np.hypot(x, y) > 10.0) & (np.hypot(x - 21.75, y) > 10.0), "piedraF", 0.0)
    D.B(-16, 11.5, -4.5, 16.5, 13.5, 4.5, "piedraC", 0.2)
    D.B(-15.5, 13.5, -4, 13.5, 17, 4, "piedraF", 0.2), D.B(-16, 17, -4.5, 10, 18.25, 4.5, "piedraC", 0.3)
    D.Q(-17, 15, -2.5, 18, 19, 2.5)                                       # el canal
    D.Q(8, 15.5, -5, 18, 19, 5), D.Q(-17, 16.5, -5, -11.5, 19, 0), D.Q(0, 17, 0, 5, 19, 5), D.Q(12.0, 12.5, -5, 18, 15, 0), D.Q(14.5, 11, 0, 18, 13, 5)
    D.B(-9.5, 18.25, -4.25, -5.5, 20, -2.5, "piedraF", 0.4), D.B(-3, 18.25, 2.5, -0.5, 19.5, 4.25, "piedraF", 0.4)
    for lado in ("frente", "atras", "der", "izq"):
        P = D.piel(lado)
        sillarF(P, D.r, filas=[0, 14, 28, 46, 54, 68, 73, 84], ancho=(14, 24))
        a, b = AB(P)
        P.tono(P.mats("piedraC") & (np.floor(a * 4 + 400) % 26 == 0), -2.2)
        degrada(P, [(0, -0.6), (12, 0.2), (20, 0.7)])
    P = D.piel("frente")
    grieta(P, D.r, 40, 66, 40, -0.6, -1.0), grieta(P, D.r, -44, 70, 40, 0.4, -1.0)
    ceniza(D, 0.4, sobre=PIEDRA_F)
    filos(D)
    M = np.zeros(D.m.shape, bool)
    M[:, :D.cy + D.q(11.5), :] = True                                   # los escalones del arco los tapan las dovelas; los vuelos de las cornisas y la punta quebrada sí se ven
    M[D.cx + D.q(15.5):, D.cy + D.q(8.5):, :] = False
    D.esconder("abajo", M)
    partes.append(P4(D, (-10.875, 32, 0)))
    S = canto(706, 5, 3.25, 4, 0.0, "piedraC")
    for x, y, z, g in ((13.4, -0.1, -2.2, (6, 18, 12)), (9.6, -0.2, 1.7, (-8, -30, -8)), (15.6, 0.0, 1.6, (4, 70, 14))):
        partes.append(en_(S, (x, y, z), g))
    return pieza(*partes)


# ═════════════ LAS ARMAS CLAVADAS ═════════════
def _espada_f(sem, largo, w=2.6):
    """Alfanje de gigante clavado de punta: hoja ancha que se curva, mellada, y guarda en V dispareja (nunca una barra derecha)."""
    yh = round(largo * 0.66 * 4) / 4
    L = Zs(w + 1, yh + 0.25, 0.75, sem, m=0.25)
    L.B(-w / 2, 0, -0.25, w / 2, yh, 0.25, "aceroG", 0.4)
    L.Q(w / 2 - 0.5, yh * 0.42, -1, w, yh * 0.42 + 0.75, 1)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        x = a                                                            # el filo, del lado de +X por las dos caras
        P.tono(P.ok & (x > w / 2 - 0.65), 1.5), P.tono(P.ok & (np.abs(x - w / 2 + 0.75) < 0.13), -0.9)
        P.tono(P.ok & (np.abs(x + w * 0.16) < 0.26), -1.7), P.tono(P.ok & (np.abs(x + w * 0.16 - 0.38) < 0.13), 0.8), P.tono(P.ok & (x < -w / 2 + 0.3), -0.9)
        P.tono(P.ok, np.interp(b, [0, 2.0, yh], [-2.4, -0.4, 0.3]).astype(np.float32))
        g = ruido3((*P.n, 1), 5, sem)[..., 0]
        P.mat(P.ok & (g > 0.68), "oxidoF", 0.0), P.tono(P.ok & (g < 0.3), 0.6)
    filos(L)
    lg = lambda y: (yh - np.asarray(y, float)) / yh                       # 0 = la guarda, 1 = la punta
    curvo = lambda x, y: x * np.interp(lg(y), [0, 0.5, 1], [0.82, 1.0, 0.8]) + 1.5 * lg(y) ** 2
    doblar(L, lambda x, y, z: (curvo(x, y), y, z), {1: [L.cy + int(yh * q * C) for q in (0.35, 0.7)]})
    partes = [P4(sin_orilla(L, "abajo", "arriba"))]
    M = Zs(1.25, largo - yh + 0.25, 1.25, sem + 1, m=0.25)                # el puño y su pomo ladeado
    M.B(-0.5, 0, -0.5, 0.5, largo - yh, 0.5, "cueroG", 0.6)
    for lado in CUATRO:
        P = M.piel(lado)
        bandas(P, ("cueroG",), 0.75, -1.8)
        b = AB(P)[1]
        P.mat(P.ok & (b > largo - yh - 0.75), "bronceF", 0.4), P.tono(P.ok & (np.abs(b - largo + yh + 0.87) < 0.13), -1.8)
    M.piel("arriba").mat(M.piel("arriba").ok, "bronceF", 0.8)
    doblar(M, lambda x, y, z: (x * np.interp(y, [0, largo - yh], [0.72, 1.2]), y, z * np.interp(y, [0, largo - yh], [0.72, 1.2])), {})
    filos(M)
    partes.append(en_(sin_caras(M, "abajo"), (0.1, yh, 0), (0, 0, 6)))
    for w_, l, g, t in ((1.0, 2.5, 52, 0.4), (0.9, 1.75, -66, 0.1)):         # la V: un brazo largo y otro corto, de distinta caída
        V = Zs(w_, l, 1.25, sem + 2, m=0.25)
        V.B(-w_ / 2, 0, -0.5, w_ / 2, l, 0.5, "bronceF", t)
        for lado in CUATRO:
            P = V.piel(lado)
            b = AB(P)[1]
            P.tono(P.ok, np.broadcast_to(np.interp(b, [0, l], [-1.2, 0.8]), P.n).astype(np.float32))
        filos(V)
        doblar(V, lambda x, y, z, l=l: (x * np.interp(y, [0, l], [1, 0.45]), y, z * np.interp(y, [0, l], [1, 0.6])), {})
        partes.append(en_(sin_caras(V, "abajo"), (0, yh - 0.2, 0), (0, 0, g)))
    return partes


def armas_f():
    """Puñado de armas clavadas (11 × 13 × 8): dos alfanjes muy ladeados, tres lanzas con jirones y un escudo recargado, con ceniza al pie."""
    partes = [en_(monticulo(714, 9.5, 6.75, 1.0), (0.2, 0, 0.4)), en_(monticulo(715, 5.0, 4.0, 0.75), (-2.6, 0, -1.6), (0, 30, 0))]
    E = _espada_f(710, 10.5)
    partes += grupo(E, (0, 0, 0), (5, 18, -33), (-0.4, 0.75, -0.9)) + grupo(E, (0, 0, 0), (-5, 200, -29), (0.5, 0.6, 0.6))
    N = lanza_f(711 - 700, 12.75)
    T = jiron(712, 1.75, 4.0)
    for x, z, g, y in ((0.4, 1.7, (2, 0, 4), 9.4), (1.9, 1.2, (3, 30, -13), 8.2), (-1.9, 1.6, (-3, -20, 14), 8.8)):
        partes += grupo(N, (0, 0, 0), g, (x, -0.1, z))
        q = girado((0.0, y, 0.0), (0, 0, 0), g)
        partes.append(en_(T, (x + q[0] + 0.1, q[1], z + q[2] - 0.4), (0, g[1] * 0.4, 0)))
    S = Zs(6.25, 8.0, 0.75, 713, m=0.25)                                  # el escudo: de puerta, abombado, con las armas del señor y una mordida
    S.B(-3, 0, -0.25, 3, 7.75, 0.25, "telaM", 0.0), S.Q(1.75, 6.75, -1, 4, 9, 1)
    for lado in ("frente", "atras"):
        P = S.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        D = P.ok.copy()
        for _ in range(3):
            D = ~dilata(~D)
        if lado == "frente":
            armas_p(P, 0, 5.4, 4.4, "bronceF", 0.8, ("telaM",))
            P.tono(P.mats("telaM") & (ruido3((*P.n, 1), 5, 9)[..., 0] > 0.64), -1.1)
            for x0, y0, l in ((-2.0, 6.6, 9), (0.8, 3.4, 7), (-1.6, 2.2, 6)):  # tajos
                for i in range(l):
                    P.tono(P.ok & (np.abs(a - x0 - i * 0.25) < 0.13) & (np.abs(b - y0 + i * 0.25) < 0.13), -2.4)
        else:
            P.mat(P.ok, "maderaF", -0.4), P.tono(P.ok & (np.floor(a * 4 + 100) % 5 == 0), -1.8)
        O = P.ok & ~D
        P.mat(O, "bronceF", 0.1), P.tono(dilata(O, 1) & D, -1.8), P.tono(O & (np.floor((a + b) * 4 + 100) % 9 < 2), 1.4)
    filos(S)
    ancho = lambda y: np.interp(y, [0, 2.75, 7.75], [0.3, 0.92, 1.0])
    doblar(S, lambda x, y, z: (x * ancho(y), y, z + 0.09 * (x * ancho(y)) ** 2), {0: [S.cx - 6, S.cx + 6], 1: [S.cy + 11]})
    partes.append(en_(S, (-2.5, 0.2, -2.9), (20, 14, 7)))
    return pieza(*partes)


# ═════════════ EL PARAPETO ═════════════
def parapeto():
    """Pedazo de parapeto derrumbado para cubrirse (10 × 7.6 × 3.4): la almena con su remate, el resto en escalones, piedras caídas y dos flechas de gigante."""
    FIL = [0, 6, 18, 28, 34]
    L = Zs(10.25, 8, 3.75, 720, m=0.25)
    L.B(-5, 0, -1.7, 5, 1.25, 1.7, "piedraC", -0.6)
    L.B(-4.5, 1.25, -1.25, 4.5, 3.25, 1.25, "piedraF", 0.0), L.B(-4.5, 3.25, -1.25, 2.75, 4.5, 1.25, "piedraF", 0.1), L.B(-4.5, 4.5, -1.25, -0.5, 6.5, 1.25, "piedraF", 0.3)
    L.B(-4.75, 6.5, -1.6, -0.25, 7.6, 1.6, "piedraC", -0.2)
    L.Q(-1.5, 6.75, -2, 0, 8, -0.25), L.Q(1.5, 3.75, -2, 3, 5, 0.25), L.Q(3.5, 0.5, -2, 5.2, 2, -1.25)
    for lado in CUATRO:
        P = L.piel(lado)
        sillarF(P, L.r, filas=FIL, ancho=(11, 18), gasta=0.6)
        esquinas_p(P, L, FIL[1:4], w=(2.0, 1.25), a0=-4.5 if lado in ("frente", "atras") else -1.25, a1=99)
        degrada(P, [(0, -1.7), (1.5, -0.7), (3.5, 0.0), (7.5, 0.4)])
        grieta(P, L.r, -4 if lado != "der" else 1, 24, 22, 0.4, -1)
        hollin(P, 3.0, 2.5, 3.2, 3.0, 1.6, MURO + CLARA)
    ceniza(L, 0.45, sobre=PIEDRA_F, celda=9)
    filos(L, canto=0.7)
    L.sin_piso()
    S = canto(721, 2.5, 1.75, 1.75)
    partes = [P4(L), en_(S, (3.2, 3.2, 0.1), (0, 24, 9)), en_(S, (0.9, 1.0, -0.75), (18, -10, 6)), en_(S, (3.55, 0.1, 0.55), (-8, 24, -8))]
    F = flecha_f(722, 3.5)
    partes += grupo(F, (0, 0, 0), (10, 0, -16), (0.4, 4.2, 0.2)) + grupo(F, (0, 0, 0), (-16, 40, 10), (1.6, 4.1, 0.3))
    return pieza(*partes)


# ═════════════ EL ESTANDARTE ═════════════
def estandarte_f():
    """Asta quebrada e inclinada 7° con el pendón del señor (12 × 36 × 3): amarrada con cuerda, remate en punta de lanza y el palo de arriba sólo hacia un lado."""
    b, g1, g2 = (-4.0, 0, 0), 5, 10
    x = Zs(1.75, 21.25, 1.75, 730, m=0.25)
    x.B(-0.7, 0, -0.7, 0.7, 21, 0.7, "maderaF", -0.2)
    x.Q(-0.8, 19.75, -1, -0.25, 22, 1), x.Q(0.25, 20.25, -1, 1, 22, 0)                         # astillas de la quebradura
    fibra(x, sem=5)
    y = Zs(1.5, 12.5, 1.5, 731, m=0.25)
    y.B(-0.55, 0, -0.55, 0.55, 12, 0.55, "maderaF", 0.0)
    fibra(y, sem=6)
    for L, fajas in ((x, (3, 9.5, 15.5)), (y, (3.0, 8.9, 11.6))):
        for lado in CUATRO:
            P = L.piel(lado)
            b_ = AB(P)[1]
            for h in fajas:
                F = P.ok & (np.abs(b_ - h) < 0.5)
                P.mat(F, "bronceF", 0.1), P.tono(P.ok & (np.abs(b_ - h) < 0.5) & (np.abs(b_ - h) > 0.26), -0.9), P.tono(P.ok & (np.abs(b_ - h + 0.62) < 0.13), -1.8)
        filos(L)
    q = girado((b[0], 20.0, 0), b, (0, 0, -g1))
    partes = [en_(sin_caras(x, "abajo"), b, (0, 0, -g1)), en_(sin_caras(y, "abajo", "arriba"), q, (0, 0, -g2))]
    A = Zs(2.25, 3, 2.25, 734, m=0.25)                                    # el amarre de cuerda
    A.B(-0.95, 0, -0.95, 0.95, 2.75, 0.95, "cuerdaF", 0.0)
    for lado in CUATRO:
        P = A.piel(lado)
        a_, b_ = plano(P, 1)
        P.tono(P.ok & (np.floor(b_ + a_ * 0.25) % 3 == 0), -2.2), P.tono(P.ok & (np.floor(b_ + a_ * 0.25) % 3 == 2), 0.8)
    filos(A, lados=TODO5)
    partes.append(en_(A, girado((b[0], 18.4, 0), b, (0, 0, -g1)), (0, 0, -g1 - 2)))
    partes.append(en_(moharra(735, 1.75, 4.0), girado((q[0], q[1] + 11.75, 0), q, (0, 0, -g2)), (0, 0, -g2)))
    c = girado((q[0], q[1] + 8.9, 0), q, (0, 0, -g2))
    fin = (5.9, c[1] - 0.5, 0)
    partes.append(viga(c, fin, 0.75, sem=9, sin=("abajo",), fajas=(-0.6,)))
    T = tela_pendon(732, 7.0, 18.5, colas=((-0.5, 0.0, 1.0), (0.0, 0.5, 0.8)), rasga=((-0.25, -14.0, 0.25, -11.5), (2.0, -12.5, 2.75, -11.0)), emblema=(0, 0.25), dos=True, onda=0.45, cada=4.5)
    partes.append(P4(T, ((c[0] + fin[0]) / 2 + 0.1, (c[1] + fin[1]) / 2 + 0.35, -0.12)))
    partes += [en_(monticulo(716, 4.0, 3.0, 1.0), (b[0] + 0.1, 0, 0))]
    S = canto(736, 2.0, 1.5, 1.5)
    partes += [en_(S, (b[0] + 1.3, 0.0, -0.4), (10, 24, 12)), en_(S, (b[0] - 0.65, 0.1, 0.5), (-8, -30, 14))]
    return pieza(*partes)


# ═════════════ EL BRASERO ═════════════
def brasero_f():
    """Brasero de hierro sobre garra (6 × 6.6 × 6), lleno de carbones y sin llama; el pie es una garra de tres dedos con uñas de bronce."""
    partes = [P4(L, (0, 3.1, 0)) for L in tazon_pie()]
    K = Zs(2.5, 2.75, 2.5, 743, m=0.25)
    K.B(-1.0, 0, -1.0, 1.0, 2.5, 1.0, "bronceF", -0.2)
    for lado in CUATRO:
        P = K.piel(lado)
        a, b = AB(P)
        P.tono(P.ok & (np.abs(a) < 0.26), 0.9), P.tono(P.ok & (np.abs(np.abs(a) - 0.6) < 0.13), -1.6), P.tono(P.ok & (np.abs(b - 1.9) < 0.13), -2.0)
    filos(K)
    doblar(K, lambda x, y, z: (x * np.interp(y, [0, 2.5], [0.7, 1.35]), y, z * np.interp(y, [0, 2.5], [0.7, 1.35])), {})
    partes.append(P4(sin_caras(K, "arriba", "abajo"), (0, 0.75, 0)))
    pts = [(0, 0), (1.3, 0.7), (2.2, 0.1), (2.5, -1.1)]
    g = cuerno(742, pts, 0.6, 0.12, mat="hierroF", cada=2.0, anillos=9)
    for lado in CUATRO:                                                  # la uña, de bronce
        P = g.piel(lado)
        P.mat(P.ok & (AB(P)[1] > 2.0), "bronceF", 0.3)
    g = sin_caras(g, "abajo", "arriba")
    for i in range(3):
        a = 90 + 120 * i
        partes.append(en_(g, girado((0.2, 1.02, 0), (0, 0, 0), (0, a, 0)), (0, a, 0)))
    return pieza(*partes)


# ═════════════ EL PISO ═════════════
def casco_dibujo(x, y):
    """El casco del señor visto de frente, para incrustarlo en el piso con DOS bronces (claro y oscuro) y contorno oscuro (la cara mide 13 de ancho y los cuernos 24).
    Regresa la lista (máscara, material, tono, con contorno) de atrás para adelante."""
    A, S = np.abs(x), []
    CLARO, OSC = "bronceV", "bronceO"

    def pon_(M, mat, t=0.0, orilla=False):
        S.append((M, mat, t, orilla))
    # abanico de la cimera: siete placas de distinto alto, una clara y una oscura
    an, r = np.degrees(np.arctan2(x, y - 1.5)), np.hypot(x, y - 1.5)
    k = np.clip(np.floor((an + 33.6) / 9.6), 0, 6).astype(int)
    alto = np.array([10.0, 11.3, 11.6, 12.8, 11.4, 11.6, 9.7])[k]
    F = (np.abs(an) < 33.6) & (r < alto) & (r > 6)
    for i in range(7):
        pon_(F & (k == i), CLARO if i % 2 else OSC, 0.5 if i % 2 else 0.4, True)
    # cuernos con anillas
    pts = [(5.6, 3.3), (8.1, 2.6), (10.1, 3.7), (11.0, 6.4), (10.7, 9.6), (9.2, 13.2)]
    lg = np.cumsum([0] + [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:])])
    D, T = np.full(A.shape, 99.0), np.zeros(A.shape)
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        dx, dy = q[0] - p[0], q[1] - p[1]
        t = np.clip(((A - p[0]) * dx + (y - p[1]) * dy) / (dx * dx + dy * dy), 0, 1)
        d = np.hypot(A - p[0] - t * dx, y - p[1] - t * dy)
        s = (lg[i] + t * (lg[i + 1] - lg[i])) / lg[-1]
        m = d < D
        D[m], T[m] = d[m], s[m]
    H = D < np.interp(T, [0, 0.45, 1], [1.95, 1.4, 0.15])
    pon_(H, CLARO, 0.9, True)
    for t0, g in ((0.13, 0.05), (0.42, 0.045), (0.66, 0.04)):
        pon_(H & (np.abs(T - t0) < g), OSC, 0.0)
    # domo oscuro con tres costillas claras
    q = (A / 6.5) ** 2 + ((y - 1.5) / 8.0) ** 2
    M = (q < 1) & (y > 1.0)
    pon_(M, OSC, 0.7, True), pon_(M & (q > 0.84), OSC, -0.6)
    pon_(M & (np.abs(A - 3.8 * np.sqrt(np.clip(1 - ((y - 1.5) / 8.0) ** 2, 0, 1))) < 0.55), CLARO, 0.2, True), pon_(M & (A < 0.8), CLARO, 0.8, True)
    # la cara: cuencas, pómulos, quijada y dientes
    pon_((A < 5.2) & (y < 2.5) & (y > -8.4), "huecoF", 1.4)
    pon_((A > 0.7) & (A < 4.8) & (y < -1.9 + A * 0.18) & (y > -3.7 + A * 0.1), CLARO, 0.2)
    pon_((A < 4.5) & (y < -4.2) & (y > -5.7), CLARO, -0.2)
    for c, w, l in ((-3.6, 0.9, 3.6), (-2.2, 0.62, 2.2), (-1.05, 0.62, 2.9), (0.1, 0.55, 2.0), (1.2, 0.6, 1.0), (2.3, 0.62, 2.6), (3.6, 0.9, 3.3)):
        t = (-5.2 - y) / l
        pon_((t >= 0) & (t < 1) & (np.abs(x - c) < w * (1 - t * (0.85 if l > 1.5 else 0.1))), CLARO, 0.9)
    ojo = (A > 1.2) & (A < 4.5) & (y < 0.1 + A * 0.36) & (y > -1.2 + np.maximum(0, A - 2.4) * 0.55)
    pon_(ojo, "cobreV", -0.9), pon_(ojo & (y > -0.45 + A * 0.36), "cobreV", 0.1)
    # carrilleras oscuras con orilla clara
    fuera, dentro = np.interp(y, [-9.8, -7.5, -3, 3], [4.7, 5.9, 7.1, 6.9]), np.interp(y, [-9.8, -7.5, -3, 3], [3.9, 4.0, 4.6, 4.9])
    C1 = (A < fuera) & (A > dentro) & (y < 2.6) & (y > -9.8)
    pon_(C1, OSC, 0.5, True), pon_(C1 & ((A > fuera - 0.6) | (y < -9.0)), CLARO, 0.3)
    # nasal, cejas de ala y rombo
    pon_((A < 0.75) & (y < 2.0) & (y > -4.4), CLARO, 0.7, True), pon_((A < 1.1) & (y > -4.7) & (y < -3.6), CLARO, 0.9)
    ce, gr = 1.4 + 0.36 * A, np.interp(A, [0, 3, 6, 9.0], [1.0, 1.25, 0.95, 0.1])
    Z = (np.abs(y - ce) < gr) & (A < 9.0)
    pon_(Z, CLARO, 0.7, True), pon_(Z & (y > ce + gr - 0.35), CLARO, 1.6), pon_(Z & (np.abs(y - ce + gr * 0.4) < 0.15), OSC, -0.6)
    d = A + np.abs(y - 2.3)
    pon_(d < 2.5, CLARO, 1.5, True), pon_(d < 1.7, "telaV", 0.4), pon_(d < 0.8, CLARO, 1.8)
    return S


CUNAS13 = (8.4, 5.2, 7.2, 9.3, 5.8, 8.0, 4.6, 8.8, 6.3, 7.0, 9.2, 5.0, 7.7)
def _zigzag(P, pts, g, signo=1):
    """Línea quebrada pintada por puntos (x, y, grueso), en escalones de un cubito."""
    A, B = AB(P, 1)
    A, B = np.broadcast_to(A, P.n), np.broadcast_to(B * signo, P.n)
    M = np.zeros(P.n, bool)
    for (x0, y0, g0), (x1, y1, g1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((A - x0) * dx + (B - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        M |= np.hypot(A - x0 - t * dx, B - y0 - t * dy) < (g0 + (g1 - g0) * t) * g / 2
    return M


def emblema():
    """El emblema del señor tendido en el piso (Ø 46, plano a y = 0.3), partido por dos grietas con brasa. El casco (22 de ancho) se lee derecho desde −Z (su «frente»): la cimera apunta a +Z."""
    L = Zs(46, 0.5, 46, 750, m=0.25)
    x, y, z = L.xyz(1)
    y1 = L.xyz(0.25)[1]
    L.forma((np.hypot(x, z) <= 23) & (y1 > 0) & (y1 < 0.25), "piedraF", -0.4)
    P = L.piel("arriba")
    a, b = AB(P, 1)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)              # b = +Z: arriba del dibujo
    d, an = np.hypot(a, b), np.degrees(np.arctan2(b, a)) % 360
    r = L.r
    R0, R1, R2 = 12.25, 12.9, 21.25                                      # aro de adentro y aro de afuera
    # ── las losas: un disco de cinco pedazos, un anillo de 13 y la orilla de 26
    q13 = 360 / 13
    for r0, r1, n, g0 in ((0, R0, 5, 20), (R1, R2, 13, 7 + q13 / 2), (R2 + 0.5, 24, 26, 3)):
        Z = (d >= r0) & (d < r1)
        i = np.floor(((an + g0) % 360) / (360 / n)).astype(int)
        P.tono(Z, r.choice((-0.5, -0.2, 0.1, 0.4), n + 1)[i].astype(np.float32))
        J = np.zeros(P.n, bool)
        J[1:] |= (i[1:] != i[:-1]) & Z[1:]
        J[:, 1:] |= (i[:, 1:] != i[:, :-1]) & Z[:, 1:]
        P.tono(J, -2.2 if r1 < 24 else -1.4), P.tono(np.roll(J, (1, 1), (0, 1)) & ~J & Z, 0.7)
        P.tono(Z & (d > r1 - 0.25), -1.8), P.tono(Z & (d < r0 + 0.25), 0.6)
    for r0, r1 in ((R0, R1), (R2, R2 + 0.5)):                            # dos aros de bronce viejo
        Z = (d >= r0) & (d < r1)
        P.mat(Z, "bronceV", 0.0), P.tono(Z & (d > r1 - 0.25), -1.2), P.tono(Z & (np.floor(an / 360 * 91) % 7 == 0), -1.0)
    # ── 13 cuñas largas y delgadas, de largo disparejo: una cara clara, otra oscura y contorno
    u = ((an + 7) % 360) / q13
    k = np.floor(u).astype(int) % 13
    lado = np.radians((u - np.floor(u) - 0.5) * q13) * d
    t = (d - R1 - 0.25) / np.array(CUNAS13)[k]
    W = (t >= 0) & (t < 1) & (np.abs(lado) < 1.5 * (1 - t) + 0.12)
    P.mat(dilata(W, 2) & ~W & (d > R1), "piedraF"), P.tono(dilata(W, 1) & ~W & (d > R1), -2.8), P.tono(dilata(W, 2) & ~dilata(W, 1) & (d > R1), -1.6)
    P.mat(W & (lado > 0), "bronceV", 0.6), P.mat(W & (lado <= 0), "bronceO", 0.8), P.tono(W & (np.abs(lado) < 0.13), 0.8)
    # ── el casco: contorno oscuro de cada parte y uno más ancho alrededor de todo
    q = 0.92
    S = casco_dibujo(a / q, (b + 1.7) / q)
    U = np.zeros(P.n, bool)
    for M, *_ in S:
        U |= M & P.ok
    P.mat(dilata(U, 2) & ~U & P.ok, "huecoF", 1.6), P.tono(dilata(U, 4) & ~dilata(U, 2), -1.2)
    for M, mat, t, orilla in S:
        M = M & P.ok
        if orilla:
            O = dilata(M, 1) & ~M & U
            P.mat(O, "huecoF")
            P.L.t[P.idx(O)] = 1.6
        P.mat(M, mat)
        P.L.t[P.idx(M)] = t
    g, h = ruido3((*P.n, 1), 7, 5)[..., 0], ruido3((*P.n, 1), 3, 8)[..., 0]
    V = P.mats("bronceV", "bronceO", "telaV")
    P.tono(V & (g > 0.62), -0.6), P.tono(V & (h > 0.7), -0.7), P.tono(V & (h < 0.25), 0.5)
    gasta = V & (g > 0.74) & (h > 0.52)                                  # donde ya se cayó el metal
    P.mat(gasta, "piedraF", -1.6)
    # ── las dos grietas del golpe
    N = _zigzag(P, GRIETA1, 1.3) | _zigzag(P, GRIETA2, 1.3)
    P.mat(dilata(N, 1) & ~N & P.ok, "piedraF"), P.tono(dilata(N, 1) & ~N & P.ok, -1.0)
    P.mat(N & P.ok, "huecoF", 1.2)
    M = (_zigzag(P, GRIETA1, 0.75) | _zigzag(P, GRIETA2, 0.75)) & P.ok
    P.mat(M, "cobreV", -1.9)
    for x_, z_, l, da, db in ((-9, 40, 26, 0.7, 0.5), (30, -20, 30, 0.8, 0.5), (-40, -34, 22, -0.8, -0.4), (52, 24, 24, 0.3, 0.9), (10, -60, 20, 0.5, -0.8)):
        grieta(P, r, x_, z_, l, da, db, -1.5)
    alza = lambda x, y, z: (x, y * 1.2, z)                                # 0.25 de cubito → 0.3 exactos
    L.dobla, L.cortes, L.caja = alza, {}, GI._caja(L)
    L.vale = 120
    hornea = L.hornear

    def canto_claro():                                                   # el canto (0.3) va dos tonos más claro que la orilla: casi siempre está en sombra y se veía como rayitas negras en el piso
        c = hornea()
        for l_ in CUATRO:
            c[l_] = (c[l_][0], c[l_][1], np.broadcast_to(np.array(MATERIALES["piedraF"].tonos[8], np.uint8), c[l_][2].shape), *c[l_][3:])
        return c
    L.hornear = canto_claro
    return pieza(P4(solo_(L, "arriba", *CUATRO)), P4(brasa_quebrada(751, GRIETA1, 0.42, ((0.03, 0.2), (0.24, 0.47), (0.52, 0.7), (0.76, 0.93)), 0.32)),
                 P4(brasa_quebrada(752, GRIETA2, 0.42, ((0.06, 0.3), (0.36, 0.45), (0.62, 0.78), (0.84, 0.95)), 0.32)))


def placa_f():
    """Losa de basalto cuarteada (32 × 0.3 × 32) para repetir girándola de a 90°: las grietas cruzan cada orilla en los mismos dos puntos (±5.5), así que siguen de una placa a otra y no se ve la unión.
    Las losas de adentro son de tamaños muy distintos y tres cambian un paso de tono; las rayas, unas gruesas y otras delgadas: así no se nota la repetición."""
    L = Zs(32, 0.5, 32, 760, m=0.25)
    L.B(-16, 0, -16, 16, 0.25, 16, "piedraF", -0.4)
    P = L.piel("arriba")
    r = np.random.default_rng(77)
    a, b = AB(P, 1)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    U = 5.5
    n = dict(N1=(-U, 16), N2=(U, 16), E1=(16, U), E2=(16, -U), S1=(U, -16), S2=(-U, -16), W1=(-16, -U), W2=(-16, U),
             a=(-8.4, 11.2), b=(2.2, 9.0), c=(10.9, 9.6), d=(-9.2, -1.4), e=(-0.6, -0.6), f=(9.4, -3.0), g=(-5.4, -9.6), i=(10.4, -10.2), j=(-3.4, 5.2), k=(3.4, 2.0))
    Z, G2 = np.zeros(P.n, bool), []
    for l, g in (("N1-a", 0.42), ("W2-a", 0.42), ("a-j", 0.55), ("j-b", 0.3), ("b-N2", 0.42), ("b-k", 0.3), ("k-e", 0.3), ("j-e", 0.3), ("b-c", 0.5), ("c-E1", 0.42), ("k-f", 0.3), ("c-f", 0.42), ("j-d", 0.6), ("d-W1", 0.42),
                 ("d-g", 0.55), ("e-g", 0.42), ("f-i", 0.6), ("g-S2", 0.42), ("i-S1", 0.42), ("i-E2", 0.42)):
        p, q = [n[k] for k in l.split("-")]
        pts = [p]
        k = max(2, int(math.hypot(q[0] - p[0], q[1] - p[1]) / 2.4))
        for j in range(1, k):                                            # la raya tiembla, menos cerca de la orilla
            t = j / k
            pts.append((p[0] + (q[0] - p[0]) * t + float(r.uniform(-0.6, 0.6)), p[1] + (q[1] - p[1]) * t + float(r.uniform(-0.6, 0.6))))
        pts.append(q)
        Z |= _zigzag(P, [(x, y, 1.0) for x, y in pts], g)
    Z &= P.ok
    N = regiones(P.ok & ~Z)
    fuera = np.maximum(np.abs(a), np.abs(b)) > 15.7
    orillas = set(np.unique(N[fuera & P.ok])) - {0}
    dentro = sorted((v for v in np.unique(N[N > 0]) if v not in orillas), key=lambda v: -int((N == v).sum()))
    tonos = dict(zip(dentro, (0.75, -1.0, -0.4, 0.6, -0.2, 0.3, 0.0)))    # un paso arriba y uno abajo en las más grandes
    for v in np.unique(N[N > 0]):
        M = N == v
        if v in orillas:                                                # las que siguen en la placa de junto: mismo tono en todas
            t = 0.35 if np.minimum(np.abs(a), np.abs(b))[M & fuera].min() < 4 else -0.35
        else:
            t = tonos.get(v, 0.0)
        P.tono(M, t)
    P.tono(Z, -2.4)
    S = np.zeros_like(Z)
    S[1:, :-1] = Z[:-1, 1:]
    P.tono(S & ~Z & P.ok, 0.8)
    for x, z, l, da, db in ((-24, 4, 20, 0.6, 0.7), (28, -20, 18, -0.5, 0.8), (-2, -26, 16, 0.8, 0.3)):
        grieta(P, r, x, z, l, da, db, -1.4)
    # la orilla: sin canto claro ni manchas cortadas (el horneado las pone; aquí se descuentan)
    m = MATERIALES["piedraF"]
    d = np.minimum(np.minimum(a + 16, 16 - a), np.minimum(b + 16, 16 - b)) * 4                   # 0.5 = el cubito de la orilla
    f_ = np.zeros(P.n, np.float32)
    for v in (a + 16, 16 - a, b + 16, 16 - b):
        f_ += np.where(np.abs(v * 4 - 0.5) < 0.1, 1.3, 0) + np.where(np.abs(v * 4 - 1.5) < 0.1, 1.3 * 0.35, 0)
    P.tono(P.ok, -f_ * m.filo)
    manchas = lambda f, s: (lambda A, B, D: (A > 0.6).astype(np.float32) - (A < 0.4) + (B > 0.66) * 1.0 - (B < 0.33) + (D > 0.95) * 1.0 - (D < 0.05))(ruido3(f, 9, s), ruido3(f, 3.4, s + 1), np.random.default_rng(s + 2).random(f, np.float32))
    R, H = manchas(L.m.shape, L.semilla), manchas((66, 1, 14), 1760)[:, 0]
    H[:9] = H[55:] = 0                                                   # lisa a media orilla y en las esquinas: ahí el espejo sería doble y dibujaría un copo
    borde = P.ok & (d < 8)
    i, peso = P.idx(borde), np.clip((8 - d[borde]) / 4, 0, 1)
    t = np.where(16 - np.abs(a) < 16 - np.abs(b), np.abs(b), np.abs(a))[borde] * 4                 # a lo largo de la orilla más cercana
    P.L.t[i] += (H[np.clip(t.astype(int), 0, 65), np.clip(d[borde].astype(int), 0, 13)] - R[i]) * m.ruido * 0.8 * peso     # en la orilla, las manchas son las mismas por los cuatro lados y en espejo: siguen de una placa a la otra
    doblar(L, lambda x, y, z: (x, y * 1.2, z), {})
    return pieza(P4(solo_(L, "arriba", *CUATRO)))


# ═════════════ LA CIUDADELA ═════════════
def ciudadela():
    """El torreón con el casco colosal del Señor de la Guerra encima del portón (74 × 92 × 22). Espalda en z = 0. Lo parejo se esculpe de un lado y se voltea."""
    partes = []

    def par(L, p=(0, 0, 0), giro=(0, 0, 0)):                            # la parte y su reflejo
        partes.append(en_(L, p, giro)), partes.append(en_(espejo(L), (-p[0], p[1], p[2]), (giro[0], -giro[1], -giro[2])))
    FILAS = [0, 14, 28, 44, 60, 76, 92, 108, 124, 140, 156, 172, 190, 208, 224, 240, 256, 264, 270, 284, 298, 314, 326, 336]
    # ── el torreón, una mitad (abajo, x de 9.5 a 23; arriba, de 0 a 24.5): jamba, contrafuerte, cordón, ménsulas, cornisa y pretil
    L = Zs(33, 84, 28, 800, m=0.25)                                     # x local = x − 16
    L.B(-6.5, 0, -10, 6, 59, 0, "piedraF", 0.0), L.B(-16, 59, -10, 6, 78.5, 0, "piedraF", 0.0)
    L.B(1.75, 0, -12, 6.5, 50, -10, "piedraF", 0.2), L.B(1.75, 50, -11, 6.5, 53, -10, "piedraC", 0.2)
    L.B(1.5, 0, -12.75, 7, 5.5, -10, "piedraC", -0.6)
    L.B(-6.5, 0, -11.75, -3.0, 26, -10, "piedraC", -0.1)
    L.B(-16, 66, -10.75, 6.5, 67.5, 0, "piedraC", 0.0)                  # cordón bajo las ventanas
    for x in (-16, -10.75, -5.25, 5.25):
        L.B(x - 1, 76, -12.5, x + 1, 78.5, -10, "piedraC", -0.5), L.B(x - 1, 74.75, -11.25, x + 1, 76, -10, "piedraC", -0.8)
    L.B(-16, 78.5, -13, 8.5, 81.5, 0, "piedraC", 0.2)
    L.B(-16, 81.5, -12.5, 8, 84, -9.5, "piedraF", 0.2), L.B(5, 81.5, -12.5, 8, 84, 0, "piedraF", 0.2)
    L.Q(-6.5, 0, -13, -6.5, 23, -8.5)
    G = L.gemelo(0.2)
    P = L.piel("frente")
    sillarF(P, np.random.default_rng(80), filas=FILAS, ancho=(20, 32))
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    degrada(P, [(0, -1.5), (10, -0.6), (40, 0.2), (64, 0.7), (73, 0.7), (78, -0.3), (81, 0.6), (84, 0.8)])
    K = P.mats("piedraC") & ((b > 78.5) | ((b > 65) & (b < 68)))
    P.tono(K & (np.floor(a * 4) % 24 == 0), -2.4), P.tono(K & (b > 81), 0.8), P.tono(K & (b < 79) & (b > 78.5), -1.0)
    J = P.mats("piedraC") & (a < -3) & (b < 26)                         # la jamba: sillares y una faja de bronce
    P.tono(J & (np.floor(b * 4) % 18 == 0), -2.4), P.tono(J & (np.floor(b * 4) % 18 == 17), 1.0)
    for y in (6.5, 20.5):
        F = J & (np.abs(b - y) < 1.0)
        P.mat(F, "bronceF", 0.0), P.tono(F & (np.abs(b - y) > 0.7), -1.2), P.tono(F & (np.abs(b - y) < 0.3) & (np.floor(a * 4) % 5 == 1), 2.4)
    ventana_p(P, G, -1.0, 68.75, 3.0, 6.5, 1.25, 0.75)
    tibio(P, 1.75)
    sin_canto(P, -16)                                                   # al centro sigue la otra mitad
    P = L.piel("der")
    sillarF(P, np.random.default_rng(81), filas=FILAS, ancho=(18, 28))
    degrada(P, [(0, -1.5), (10, -0.6), (40, 0.2), (64, 0.7), (82, 0.9)])
    tibio(P, 1.75)
    ceniza(L, 0.4, sobre=PIEDRA_F)
    filos(L, lados=("frente", "der"))
    M = np.zeros(L.m.shape, bool)
    M[:L.cx + L.q(-1.75), L.cy + L.q(27):L.cy + L.q(60.5), :] = True    # lo tapa el casco
    L.esconder("frente", M)
    M = np.zeros(L.m.shape, bool)
    M[:, L.cy + L.q(40):L.cy + L.q(74.5), :] = M[:, L.cy + L.q(78.5):, :] = True
    M[:L.cx + L.q(-14), :, :] = True                                    # el centro, donde sigue la otra mitad
    M[L.cx + L.q(-6.5), L.cy + L.q(23):, :] = True
    L.esconder("izq", M)
    L.sin_piso()
    sin_caras(L, "atras")
    par(L, (16, 0, 0)), partes.append(P4(G, (16, 0, 0)))
    Gz = L.gemelo(0.2)
    Gz.m, Gz.cara = G.m[::-1].copy(), G.cara[::-1].copy()               # las luces no gastan textura: la otra ventana es un gemelo volteado
    dx = 2 * L.cx - L.m.shape[0]
    partes.append(P4(Gz, (-16 + dx * C ** -1, 0, 0)))
    # ── almenas: tres distintas, repetidas y ladeadas
    Al = [Zs(7.5, 9, 3.5, 802 + i, m=0.25) for i in range(3)]
    for i, (Q, h, w) in enumerate(zip(Al, (6.25, 6.0, 4.0), (6.5, 6.0, 6.0))):
        Q.B(-w / 2, 0, -1.4, w / 2, h, 1.4, "piedraF", 0.5)
        if i == 0:
            Q.Q(w / 2 - 1.75, h - 1.5, -2, w, h, 2)
        if i == 1:
            Q.Q(-w, h - 2.0, -2, -w / 2 + 1.5, h, 2)
        if i == 2:
            Q.Q(-w, h - 2.25, -2, -0.75, h, 2), Q.Q(1.5, h - 1, -2, w, h, 2)
        for lado in ("frente", "der", "izq"):
            sillarF(Q.piel(lado), Q.r, (12, 15), (14, 20), otro=0.25)
        ceniza(Q, 0.4, sobre=PIEDRA_F)
        filos(Q)
        sin_caras(Q, "abajo", "atras")
    for x, i, y, g in ((20.75, 0, 84, 0), (10.5, 1, 84, 0), (0, 0, 85.75, 0), (-10.5, 2, 84, 3), (-20.75, 1, 84, 0)):
        partes.append(en_(Al[i], (x, y - 0.1, -11.0), (0, 0, g)))
    Z = Zs(9, 3, 3.5, 806, m=0.25)                                      # el pretil de en medio, más alto: la corona del torreón
    Z.B(-4.25, 0, -1.75, 4.25, 2, 1.25, "piedraC", 0.4)
    filos(Z)
    partes.append(P4(sin_caras(Z, "atras", "abajo"), (0, 84, -11.0)))
    # ── el portón, hundido entre las jambas, con las armas del jefe en bronce
    D = Zs(19.5, 30, 5, 808, m=0.25)
    D.B(-9.5, 0, -0.5, 9.5, 23, 0.25, "maderaF", 0.0), D.B(-9.5, 23, -2, 9.5, 30, 0.25, "piedraF", -1.8)
    P = D.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    W = P.mats("maderaF")
    t = np.random.default_rng(8).choice((-0.9, -0.4, 0.1, 0.6), 40)
    P.tono(W, t[(np.floor(a * 4 / 11).astype(int) + 20) % 40].astype(np.float32))
    P.tono(W & (np.floor(a * 4) % 11 == 0), -2.8), P.tono(W & (np.floor(a * 4) % 11 == 1), 0.9)
    P.tono(W & (ruido3((*P.n, 1), (1.6, 16, 1), 3)[..., 0] > 0.62), -1.0)
    P.tono(W, np.interp(b, [0, 5, 14, 23], [-1.2, 0.2, 0.2, -2.4]).astype(np.float32))
    for y in (3.0, 20.0):
        F = W & (np.abs(b - y) < 0.88)
        P.mat(F, "hierroF"), P.tono(F & (np.abs(b - y) > 0.6), -1.2), P.tono(F & (np.floor(a * 4) % 11 == 5) & (np.abs(b - y) < 0.3), 2.8)
    P.tono(W & (np.abs(a) < 0.26), -4.0)
    armas_p(P, 0, 14.2, 11.0, "bronceF", 0.3, ("maderaF",), sombra=-2.6)
    for s in (-1, 1):                                                   # las aldabas
        R_ = np.abs(np.hypot(a - s * 6.6, b - 10.5) - 1.1) < 0.3
        P.mat(R_, "hierroF", 0.8), P.mat((np.abs(a - s * 6.6) < 0.5) & (np.abs(b - 11.8) < 0.5), "bronceF", 1.0)
    D.sin_piso()
    partes.append(P4(solo_(D, "frente", "abajo"), (0, 0, -8.0)))
    # ── el casco
    X, H = 21.5, 26.0

    def domo(x, y, z, e=0.0):
        t, s = np.asarray(x, float) / X * math.pi / 2, np.asarray(y, float) / H * math.radians(82)
        k = np.cos(s) ** 0.8
        o = e - np.asarray(z, float)
        return (17.6 + o) * k * np.sin(t), 46.5 + (20.7 + o) * np.sin(s), -9.5 - (9.0 + o) * k * np.cos(t)
    CX = (-0.75, -0.5, -0.25, 0, 0.25, 0.5, 0.75)
    F = Zs(2 * X, H, 1, 812, m=0.25)
    F.B(-X, 0, 0, X, H, 0.25, "yelmoF", 0.0)
    P = F.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.ok, np.interp(b, [0, 8, H], [-1.4, 0.1, 1.4]).astype(np.float32))
    P.tono(P.ok, np.interp(np.abs(a), [0, 3, 10, 21], [0.5, 0.5, 0.0, -1.0]).astype(np.float32))
    for y in (8.5, 16.5):                                               # las placas remachadas
        P.tono(P.ok & (np.abs(b - y) < 0.13), -2.6), P.tono(P.ok & (np.abs(b - y + 0.25) < 0.13), -1.2), P.tono(P.ok & (np.abs(b - y - 0.25) < 0.13), 1.5)
        P.tono(P.ok & (np.floor(a * 4 + 400) % 8 < 2) & (np.abs(b - y - 1.25) < 0.26), 2.0), P.tono(P.ok & (np.floor(a * 4 + 400) % 8 < 2) & (np.abs(b - y - 0.87) < 0.13), -1.6)
    for x in (-15.5, -8.0, 8.0, 15.5):                                  # costillas de bronce
        B_ = np.abs(a - x) < 1.25
        P.tono((a - x > -1.76) & (a - x < -1.24), -2.2)
        P.mat(B_, "bronceF"), P.L.t.__setitem__(P.idx(B_), 0.0)
        P.tono(B_ & (a - x > 0.99), 1.4), P.tono(B_ & (a - x < -0.99), -1.6)
        P.tono(B_, np.interp(b, [0, H], [-0.8, 0.9]).astype(np.float32))
        P.tono(B_ & (np.floor(b * 4) % 11 < 2) & (np.abs(a - x) < 0.26), 2.6), P.tono(B_ & (np.floor(b * 4) % 11 == 10) & (np.abs(a - x) < 0.26), -2.2)
    r = np.random.default_rng(12)
    for _ in range(9):                                                  # abolladuras y rayones de batalla
        x, y, l = float(r.uniform(-19, 19)), float(r.uniform(3, 22)), int(r.integers(5, 11))
        for k in range(l):
            Z_ = P.mats("yelmoF") & (np.abs(a - x - k * 0.25) < 0.13) & (np.abs(b - y - k * 0.13) < 0.13)
            P.tono(Z_, 2.0)
            P.tono(P.mats("yelmoF") & (np.abs(a - x - k * 0.25) < 0.13) & (np.abs(b - y - k * 0.13 + 0.25) < 0.13), -1.4)
    filos(F, lados=("frente",))
    doblar(F, domo, {0: [F.cx + int(round(v * X * C)) for v in CX], 1: [F.cy + int(round(v * H * C)) for v in (0.2, 0.42, 0.64, 0.84)]})
    partes.append(P4(solo_(F, "frente")))
    # la cimera: espinazo de púas de bronce, de la frente a la coronilla
    S_, fz = curva([(-19.6, 49.0), (-18.9, 55.0), (-16.2, 61.5), (-11.0, 67.0)])
    R = Zs(5, S_ + 2, 9, 815, m=0.25)
    R.B(-1.75, 0, 0, 1.75, S_, 1.5, "bronceF", -0.2)
    n = 6
    for i in range(n):
        y0 = 1.0 + (S_ - 1.5) / n * i
        h = 0.9 + 0.3 * i
        R.B(-0.9, y0, -h, 0.9, y0 + (S_ - 1.5) / n - 0.75, 0, "bronceF", 0.7)
    P = R.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(a) > 1.1) & (np.abs(a) < 1.36), -1.8)
    filos(R, lados=("frente", "der", "izq"))

    def cresta(x, y, z):
        pz, py, c, sn = fz(y)
        return x, py + z * sn, pz + z * c
    doblar(R, cresta, {1: [R.cy + int(round(S_ * q * C)) for q in (0.25, 0.5, 0.75)]})
    partes.append(P4(sin_caras(R, "atras")))
    # el abanico de la cimera, como el del jefe: placas moradas de distinto alto, una junto a otra, detrás de las púas
    TT = []
    for i, top in enumerate((9.0, 11.0, 12.5)):
        T = Zs(4.5, 13, 2.5, 850 + i, m=0.25)
        T.B(-1.5, 0, -0.75, 1.5, top, 0.75, "telaM", 0.5)
        P = T.piel("frente")
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        P.tono(P.ok, np.interp(b, [2.5, 6, 12], [-2.0, 0.0, 1.3]).astype(np.float32))
        P.tono(P.ok & (np.abs(a) < 0.26), -1.3), P.tono(P.ok & (np.abs(a - 0.35) < 0.13), 0.7)
        P.tono(P.ok & (np.abs(a - 0.85) < 0.13) & (np.floor(b * 4) % 9 < 5), -1.0), P.tono(P.ok & (np.abs(a + 0.75) < 0.13) & (np.floor(b * 4 + 4) % 10 < 5), -1.0)
        P.mat(P.ok & (b > 3.0) & (b < 4.25), "bronceF", 0.3)
        filos(T)
        doblar(T, lambda x, y, z: (x * np.interp(y, [0, 13], [0.98, 1.52]), y, z), {})
        TT.append((sin_caras(T, "atras", "abajo"), top))
    for i, h in enumerate((5.0, 7.0, 8.5, 9.75, 8.0, 7.5, 4.5)):
        T, top = TT[0 if h < 6 else 1 if h < 8.2 else 2]
        q, r0 = math.radians((i - 3) * 9.6), 20.3 + h - top              # el pie queda hundido en el domo
        partes.append(en_(T, (r0 * math.sin(q), 46.5 + r0 * math.cos(q), -11.2 - 0.4 * (i % 2)), (0, 0, -(i - 3) * 9.6)))
    # las cejas: dos alas gruesas de bronce que bajan al centro
    J = Zs(42, 6, 7, 816, m=0.25)                                       # de x = 0 a 20.5
    J.B(0, 0, -2.5, 20.5, 5.5, 3, "bronceF", 0.0), J.B(0, 0, -3.25, 20.5, 1.75, -2.5, "bronceF", 0.7)
    P = J.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.ok & (np.abs(b - 2.0) < 0.26), -2.4), P.tono(P.ok & (b > 4.9), 0.8)
    P.tono(P.ok & (np.abs(b - 4.4) < 0.13), -1.6)
    P.tono(P.ok & (np.floor(a * 4) % 13 < 3) & (np.abs(b - 3.3) < 0.4), 2.2), P.tono(P.ok & (np.floor(a * 4) % 13 < 3) & (np.abs(b - 2.8) < 0.13), -2.0)
    P.tono(P.ok, np.interp(a, [0, 20.5], [-0.5, 0.7]).astype(np.float32))
    manchas(J, "cardenillo", ("bronceF",), 0.12, 8, ("frente", "arriba"))
    filos(J, lados=TODO5)

    def ceja(x, y, z):
        x = np.asarray(x, float)
        h = np.interp(x, [0, 5, 11, 16, 20.5], [5.2, 6.0, 5.6, 4.0, 1.0]) / 5.5
        return x, 43.0 + 0.2 * x + 0.006 * x * x + y * h, -18.4 + z * np.interp(x, [0, 12, 20.5], [1, 1, 0.6]) + 0.0105 * x * x
    doblar(J, ceja, {0: [J.cx + int(v * C) for v in (5, 10, 15)]})
    par(sin_caras(J, "atras", "izq"), (0.4, 0, 0))
    partes += joya((0, 49.6, -21.2))                                     # el rombo de la frente
    # ── la cara: cuencas negras, ojos, pómulos, quijada y colmillos de hueso viejo
    B = Zs(29, 22, 12, 820, m=0.25)                                       # local: y − 26, z + 16
    B.B(-13, 0, 1, 13, 20, 6, "huecoF", 0.2)
    B.B(-11.5, 0.5, -0.5, 11.5, 6.0, 5, "huesoF", 0.0), B.B(-11, 6.0, 0, 11, 7.5, 5, "huesoF", -0.8)
    P = B.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    H_ = P.mats("huesoF")
    raiz = np.min(np.stack([np.abs(a - x) / w for x, w in ((-9.0, 2.0), (-5.6, 1.5), (-2.6, 1.6), (0.3, 1.4), (3.2, 1.6), (6.1, 1.5), (9.2, 2.0))]), 0)      # sobre cada diente, el bulto de su raíz
    P.tono(H_ & (raiz < 0.45), 1.3), P.tono(H_ & (raiz > 0.95), -2.6), P.tono(H_ & (raiz > 0.72) & (raiz <= 0.95), -1.0)
    P.tono(H_, np.interp(b, [0.5, 2, 6, 7.5], [-1.4, 0.4, 0.6, -2.2]).astype(np.float32))
    N_ = P.mats("huecoF")
    for s in (-1, 1):                                                    # el resplandor de los ojos dentro de la cuenca
        d = np.hypot((a - s * 6.4) / 1.45, b - 15.2)
        P.mat(N_ & (d < 3.6) & (b < 19), "huecoF"), P.tono(N_ & (d < 3.6), 1.4), P.tono(N_ & (d < 2.7), 1.6)
    filos(B, lados=("frente", "abajo"))
    doblar(B, lambda x, y, z: (x, y + 26, z - 16 + 0.013 * np.asarray(x, float) ** 2), {0: [B.cx + int(v * C) for v in (-7, 0, 7)]})
    partes.append(P4(sin_caras(B, "atras", "arriba")))
    E = Zs(7.5, 4, 2, 824, m=0.25)                                       # el ojo: una cuña de luz con el centro más claro
    E.B(-3.5, 0, 0, 3.5, 3.25, 0.5, "huecoF", 0.8)
    P = E.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    ojo = (b > 0.25) & (b < 3.0) & (np.abs(a) < 3.1) & (b > 0.25 + np.floor(np.maximum(0, a - 0.75) * 2) / 2 * 0.75) & (b > 0.25 + np.floor(np.maximum(0, -a - 2.0) * 2) / 2 * 1.2)
    nucleo = (np.abs(a + 0.3) < 1.55) & (b > 1.5) & (b < 2.4)
    for s in (-1, 1):
        G1, G2 = E.gemelo(0.2), E.gemelo(0.3)
        flip = (lambda M: M) if s > 0 else (lambda M: M[::-1])
        q = P.n[0] - 2 * P.c0[0]
        P.luz(G1, np.roll(flip(ojo & ~nucleo), 0 if s > 0 else -q, 0), "brasaG", surco=0), P.luz(G2, np.roll(flip(nucleo), 0 if s > 0 else -q, 0), "fuegoH", surco=0)
        c = (s * 6.5, 39.4, -15.3)
        partes += [en_(Q, c, (0, 0, s * 13)) for Q in (G1, G2)]
        if s > 0:
            partes += [en_(solo_(E, "frente", "abajo"), c, (0, 0, 13)), en_(solo_(espejo(E), "frente", "abajo"), (-c[0], c[1], c[2]), (0, 0, -13))]
    K = Zs(12, 6, 6, 826, m=0.25)                                         # pómulo
    K.B(-5.5, 0, -1.75, 5, 5.25, 3, "huesoF", 0.4)
    P = K.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.ok, np.interp(b, [0, 1.5, 4.0, 5.25], [-2.2, -0.4, 0.8, 1.2]).astype(np.float32))
    P.tono(P.ok & (ruido3((*P.n, 1), 6, 4)[..., 0] > 0.66), -0.8)
    grieta(P, K.r, 8, 20, 16, 0.3, -1.0, -2.2), grieta(P, K.r, -12, 18, 8, -0.4, -1.0, -1.8)
    filos(K, lados=TODO5 + ("abajo",))
    doblar(K, lambda x, y, z: (x, y * np.interp(x, [-5.5, 5], [0.72, 1.0]) - 0.02 * np.maximum(0, x) ** 2, z + np.where(np.asarray(z) < 0, np.interp(y, [0, 5.25], [1.6, 0.0]), 0)), {0: [K.cx]})
    par(sin_caras(K, "atras"), (7.4, 33.2, -16.4), (0, -6, 10))
    N = Zs(5, 14, 5, 828, m=0.25)                                         # el nasal: una hoja que baja de las cejas
    N.B(-1.5, 1.5, -1.5, 1.5, 13, 1.5, "bronceF", 0.2), N.B(-2.0, 0, -1.75, 2.0, 2.5, 1.5, "bronceF", 0.5), N.B(-0.5, 0, -2.0, 0.5, 13, -1.5, "bronceF", 1.0)
    filos(N, lados=TODO5)
    partes.append(P4(sin_caras(N, "atras", "arriba"), (0, 32.0, -18.0)))
    # carrilleras de hierro, en tres láminas, con orilla de bronce
    V = Zs(8, 29, 10, 830, m=0.25)                                        # local: x − 14, y − 21
    V.B(-3.5, 0, -4, 3.5, 28, 4, "yelmoF", 0.0)
    P = V.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.ok, np.interp(b, [0, 28], [-1.0, 0.9]).astype(np.float32))
    for y in (9.0, 18.0):
        P.tono(np.abs(b - y) < 0.13, 1.8), P.tono(np.abs(b - y + 0.25) < 0.13, -2.6), P.tono(np.abs(b - y + 0.5) < 0.13, -1.4)
        P.tono((np.abs(b - y - 1.4) < 0.26) & (np.abs(np.abs(a) - 1.4) < 0.26), 2.2), P.tono((np.abs(b - y - 1.0) < 0.13) & (np.abs(np.abs(a) - 1.4) < 0.26), -1.6)
    Or = (np.abs(a) > 2.25) | (b < 1.5)
    P.mat(Or, "bronceF"), P.L.t.__setitem__(P.idx(Or), 0.3)
    P.tono((np.abs(np.abs(a) - 2.13) < 0.13) & (b > 1.5), -2.6), P.tono(Or & (np.floor(b * 4) % 9 == 0), -1.4)
    P2 = V.piel("der")
    a2, b2 = AB(P2)
    P2.tono(P2.ok, np.broadcast_to(np.interp(b2, [0, 28], [-1.6, 0.2]), P2.n).astype(np.float32))
    for y in (9.0, 18.0):
        P2.tono(np.broadcast_to(np.abs(b2 - y) < 0.13, P2.n), 1.4), P2.tono(np.broadcast_to(np.abs(b2 - y + 0.25) < 0.13, P2.n), -2.4)
    P2.mat(np.broadcast_to(a2 < -2.75, P2.n), "bronceF", 0.0)
    filos(V, lados=("frente", "der", "izq"))

    def carr(x, y, z):
        m_, w_ = np.interp(y, [0, 5, 11, 18, 28], [10.6, 12.2, 14.3, 14.6, 14.0]), np.interp(y, [0, 5, 11, 18, 28], [0.16, 0.62, 1.05, 0.95, 1.0])
        return m_ + np.asarray(x, float) * w_, y + 21, z - 13.0 + 0.6 * (np.asarray(x, float) > 0)
    doblar(V, carr, {1: [V.cy + v * C for v in (5, 11, 18)]})
    par(sin_caras(V, "atras", "arriba"))
    # los dientes: el rastrillo del portón
    for x, w, h, ch, co in ((-9.0, 3.75, 9.0, 0.4, None), (-5.6, 2.5, 5.4, 0, None), (-2.6, 2.75, 7.0, 0, None), (0.3, 2.25, 5.0, 0, None), (3.2, 2.75, 7.0, 0, 2.6), (6.1, 2.5, 6.0, 0, None), (9.2, 3.75, 8.4, -0.4, None)):
        d = colmillo_f(832, w, h, 2.75, ch, co)
        partes.append(en_(d, (x, 30.0 if h > 8 else 28.0 if h > 5.2 else 27.6, -15.6 + 0.013 * x * x), (0, 0, 180)))
    # ── los cuernos: seis caras (la de atrás no se hace), con anillas de bronce
    pts = [(12.0, 55.6), (19.5, 54.8), (27.5, 57.2), (32.4, 64.0), (33.6, 73.0), (31.6, 82.0), (27.6, 89.2)]
    lg, fc = curva(pts)
    corte = round(lg * 0.52 * 4) / 4
    talla = lambda s: np.interp(s, [0, lg * 0.5, lg], [1.0, 0.62, 0.1])
    zeta = lambda s: np.interp(s, [0, lg * 0.16, lg * 0.45, lg], [-10.8, -11.8, -13.5, -12.5])
    U = lamina6(840, corte, 4.4, "huesoF", [(1.25, 5.0, 0.9, "bronceF"), (corte * 0.52, corte * 0.52 + 2.0, 0.75, "bronceF"), (corte - 2.0, corte, 0.75, "bronceF")])
    pinta_cuerno(U, corte, desde=0, total=lg, sem=3)
    P = U.piel("frente")
    a, b = AB(P)
    B_ = P.mats("bronceF")
    P.tono(B_ & (np.floor(a * 4 + 400) % 9 < 2) & (np.floor(b * 4) % 8 == 3), 2.0)
    filos(U, lados=("frente",))
    enrolla6(U, fc, talla, zeta, 4.6)
    par(solo_(U, "frente", "arriba", "abajo"))
    U = lamina6(841, lg - corte, 2.75, "huesoF", [(6.0, 7.75, 0.75, "bronceF")])
    pinta_cuerno(U, lg - corte, desde=corte, total=lg, sem=4)
    filos(U, lados=("frente",))
    enrolla6(U, lambda s: fc(np.asarray(s, float) + corte), lambda s: talla(np.asarray(s, float) + corte) * 4.4 / 2.75, lambda s: zeta(np.asarray(s, float) + corte), 5.0)
    par(solo_(U, "frente", "arriba", "abajo"))
    # ── los pilares con brasero
    Pl = pilar_f()
    for s in (-1, 1):
        partes.append(P4(Pl, (s * 17, 0, -18.75)))
        partes += [P4(Q, (s * 17, 11, -18.75)) for Q in tazon()]
    return pieza(*partes)


def espejo(L):
    """El mismo lienzo volteado en X: comparte los cubitos y, al exportar, también la textura (no gasta nada más)."""
    E = copy.copy(L)
    E.oculto = {}
    f = getattr(L, "dobla", None) or (lambda x, y, z: (x, y, z))
    E.dobla = lambda x, y, z: (lambda q: (-q[0], q[1], q[2]))(f(x, y, z))
    E.cortes = dict(getattr(L, "cortes", None) or {})
    E.caja = L.__dict__.get("caja") or GI._caja(L)
    E.oculto = dict(L.oculto)
    E.espejo = True
    return E


def resplandor(P, M, pasos=((2, 1.2, "tibiaF"), (4, 0.0, "tibiaF"), (8, 0.7, "piedraT")), sobre=MURO + CLARA, sem=1):
    """La luz de una ventana sobre la piedra de junto: anillos lisos en escalones, cada vez más apagados; las juntas se siguen viendo."""
    D, antes, k = M.copy(), M.copy(), 0
    for n, t, mat in pasos:
        while k < n:
            D = dilata(D)
            k += 1
        an = D & ~antes & P.mats(*sobre)
        P.mat(an, mat, sobre=None if mat == "tibiaF" else MURO)
        P.tono(an, t)
        antes = D.copy()


def tibio(P, alto=1.75, mats=MURO + CLARA + ("rocaN",), sem=1):
    """El pie de lo que toca la lava: una orilla tibia y delgada (el resplandor del lago) en dos escalones de borde disparejo. Los sillares se emparejan ahí."""
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    g = gordo(np.random.default_rng(sem), P.n, 3)
    M = P.mats(*mats) & (b < alto * (0.7 + 0.6 * g))
    P.mat(M, "tibiaF")
    i = P.idx(M)
    P.L.t[i] = np.maximum(-3.0, P.L.t[i] * 0.35) + np.where(b[M] < alto * 0.4, 0.2, -1.2)


def vano(a, b, x, y, w, h, punta=0.0):
    """Máscara de una ventana: rectángulo con remate en punta de escalones (punta = alto del remate, studs)."""
    M = (np.abs(a - x) < w / 2) & (b > y) & (b < y + h - punta)
    if punta:
        M = M | ((b >= y + h - punta) & (b < y + h) & (np.abs(a - x) < w / 2 * (1 - np.floor((b - (y + h - punta)) * 4) / 4 / punta * 0.85)))
    return M


def barrotes(a, w):
    """Dos barrotes PARADOS (de un cubito). Nunca uno parado y uno acostado: con la luz detrás se ve una cruz."""
    q = round(w / 6 * 4) / 4
    return (np.abs(a - q + 0.125) < 0.13) | (np.abs(a + q - 0.125) < 0.13)


def ventana_p(P, G, x, y, w, h, punta=0.0, marco=0.75, reja=True, sobre=MURO + CLARA, luz=True):
    """Ventana encendida PINTADA con su marco claro, barrotes parados y resplandor. (x, y) = centro de abajo (studs)."""
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    W = vano(a, b, x, y, w, h, punta) & P.ok
    Mo = vano(a, b, x, y - marco, w + 2 * marco, h + 2 * marco, punta) & P.ok & ~W
    resplandor(P, W | Mo, sobre=sobre)
    P.mat(Mo, "piedraC")
    P.L.t[P.idx(Mo)] = 0.9
    P.tono(Mo & (b > y + h - punta), 0.6), P.tono(Mo & (np.floor((b - y) * 4) % 7 == 0), -1.6), P.tono(Mo & (b < y), 0.8)
    P.tono(dilata(W) & Mo, 1.0)
    S = np.zeros_like(Mo)
    S[:, :-1] = Mo[:, 1:]
    P.tono(S & ~Mo & ~W, -1.6)
    P.mat(W, "hierroF")
    P.L.t[P.idx(W)] = -1.5
    if luz:
        V = W.copy()
        if reja:
            V &= ~barrotes(a - x, w)
        P.luz(G, V, "brasaG", surco=0)
    return W | Mo


def lamina6(sem, largo, r, mat, relieve=(), n=5, dos=0.0, alto_z=1.0):
    """Hoja que se enrolla en prisma de seis caras alrededor de una curva: n caras (la de atrás no se hace). r = apotema en la base (studs). relieve = [(y0, y1, cuánto sale, mat)]."""
    q = 2 * r * math.tan(math.pi / 6)
    q = round(q * 4) / 4
    w = n * q
    L = Zs(w, largo, 2 * alto_z + 0.5, sem, m=0.25)
    L.B(-w / 2, 0, 0, w / 2, largo, 0.25, mat, 0.0)
    for y0, y1, g, m2 in relieve:
        L.B(-w / 2, y0, -g, w / 2, y1, 0, m2, 0.0)
    L.q6, L.w6, L.n6, L.r6 = q, w, n, r
    return L


def enrolla6(L, f, talla, zeta=lambda s: 0 * s, cada=4.0, extra=()):
    """Enrolla la hoja de lamina6 alrededor de la curva f (plano XY); talla(s) = cuánto se adelgaza; zeta(s) = cuánto se va en Z."""
    q, w, n, r = L.q6, L.w6, L.n6, L.r6

    def g(x, y, z):
        u = np.asarray(x, float) / q                                    # en qué cara va (0 = la de enfrente, hacia −Z)
        fi = u * math.pi / 3
        i = np.round(u)
        rr = (r / np.cos(fi - i * math.pi / 3)) * talla(y) - np.asarray(z, float) * (0.4 + 0.6 * talla(y))
        lado, frente = rr * np.sin(fi), rr * np.cos(fi)
        px, py, c, s = f(y)
        return px + lado * c, py + lado * s, zeta(y) - frente
    cx = [L.cx + int(round((i + 0.5) * q * C)) for i in range(-(n // 2) - 1, n // 2 + 1)]
    top = L.m.shape[1]
    ys = sorted({L.cy + int(round(v * C)) for v in np.arange(cada, 200, cada) if L.cy + v * C < top} | {L.cy + int(round(v * C)) for v in extra})
    return doblar(L, g, {0: cx, 1: ys})


def pinta_cuerno(L, largo, mat="huesoF", desde=0.0, total=None, sem=1):
    """Anillos de crecer, estrías y claridad que sube hacia la punta."""
    P = L.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    H = P.mats(mat)
    t = total or largo
    P.tono(H, np.interp(b + desde, [0, t * 0.12, t * 0.45, t * 0.8, t], [-3.0, -1.9, -0.3, 0.9, 1.6]).astype(np.float32))
    y, r = 0.0, np.random.default_rng(sem)
    onda = np.round(np.sin(a * 0.38 + sem) * 1.3) / 4
    while y < largo:
        K = H & (np.abs(b + onda - y) < 0.13)
        P.tono(K, -1.7), P.tono(H & (np.abs(b + onda - y - 0.25) < 0.13), 0.9)
        y += float(r.uniform(1.6, 3.0)) * (1.0 if y + desde < t * 0.6 else 1.6)
    g = ruido3((*P.n, 1), (1.8, 16, 1), sem)[..., 0]
    P.tono(H & (g > 0.7), -0.7), P.tono(H & (g < 0.24), 0.6)


TAZON = {}


def tazon():
    """Tazón de bronce y hierro (6 × 3 × 6) lleno de carbones; el mismo para la Ciudadela y BraseroF. Regresa los lienzos (con sus dos luces)."""
    if not TAZON:
        L = Zs(6.5, 4, 6.5, 741, m=0.25)
        L.B(-2.0, 0, -2.0, 2.0, 0.75, 2.0, "hierroF", -0.8), L.B(-2.5, 0.75, -2.5, 2.5, 2.0, 2.5, "hierroF", 0.0), L.B(-3, 2.0, -3, 3, 3.0, 3, "bronceF", 0.0)
        for lado in CUATRO:
            P = L.piel(lado)
            a, b = AB(P)
            H, B = P.mats("hierroF"), P.mats("bronceF")
            P.tono(H & (np.floor(a * 4 + 100) % 6 == 0), -1.8), P.tono(H & (np.floor(a * 4 + 100) % 6 == 1), 0.8)
            P.tono(B & (np.abs(b - 2.45) < 0.13), -2.0)
            P.tono(B & (np.floor(a * 4 + 102) % 8 < 2) & (b > 2.5) & (b < 2.8), 2.0)
        filos(L)
        k = 10
        L.quita(-k, 11, -k, k, 13, k)
        luces = carbones(L, -k, -k, k, k, 11, 741, 8, (8, 0))
        TAZON["x"] = [sin_orilla(L, "abajo"), *luces]
    return TAZON["x"]


def pilar_f():
    L = Zs(7, 11, 7, 850, m=0.25)
    L.B(-3, 0, -3, 3, 2.5, 3, "piedraC", -0.4), L.B(-2.25, 2.5, -2.25, 2.25, 9.25, 2.25, "piedraF", 0.0), L.B(-2.75, 9.25, -2.75, 2.75, 11, 2.75, "piedraC", 0.3)
    for lado in CUATRO:
        P = L.piel(lado)
        sillarF(P, np.random.default_rng(3), filas=[0, 10, 24, 37, 44], ancho=(14, 20), otro=0.1)
        degrada(P, [(0, -1.2), (6, 0.0), (11, 0.6)])
        tibio(P, 1.0)
        a, b = AB(P)
        d = np.abs(np.floor(a * 4) / 4 + 0.125) + np.abs(np.floor((b - 5.9) * 4) / 4 + 0.125)
        P.tono((d < 2.3) & P.mats(*MURO), -1.4)
        P.mat((d < 1.9) & P.mats(*MURO), "bronceF", 0.4), P.mat((d < 1.2) & P.mats("bronceF") & (np.abs(b - 5.9) < 1.5), "telaM", 0.4)
    filos(L, lados=CUATRO)
    return sin_caras(L.sin_piso(), "atras")


def colmillo_f(sem, w, h, d, chueco=0.0, corta=None, mat="huesoF"):
    """Colmillo de cuatro caras que se afila hacia +Y (se cuelga con giro 180): raíz parda, cuerpo claro, un par de rajaduras. corta = a qué alto se quebró."""
    hh = corta or h
    L = Zs(w, hh, d, sem, m=0.25)
    L.B(-w / 2, 0, -d / 2, w / 2, hh, d / 2, mat, 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        P.tono(P.ok, np.interp(b, [0, h * 0.18, h * 0.4, h], [-2.0, -0.4, 0.7, 1.6]).astype(np.float32))
        if lado in ("frente", "atras"):
            P.tono(P.ok & (a > w * 0.22), -1.3), P.tono(P.ok & (np.abs(a + w * 0.16) < 0.26), 0.9)
        if h > 6 and lado == "frente":
            grieta(P, L.r, int(w * 0.3), int(h * 1.2), int(h * 1.3), 0.1, 1.0, -1.8, 0)
    if corta:
        P = L.piel("arriba")
        P.tono(P.ok, -1.5)
    filos(L)
    k = lambda y: np.interp(y, [0, h * 0.35, h], [1.0, 0.8, 0.1])

    def g(x, y, z):
        t = np.maximum(0, y) / h
        return x * k(y) + chueco * t ** 1.7, y + (np.where(y > hh - 0.1, 0.3 * x, 0) if corta else 0), z * np.sqrt(k(y))
    doblar(L, g, {1: [L.cy + int(round(h * 0.35 * C))] if h * 0.35 < hh - 0.5 else []})
    return sin_caras(L, "abajo")


def sin_canto(P, x0=None, x1=None, y1=None):
    """Orillas donde la pared sigue en otra parte: quita el canto claro que ahí ponen el horneado y `filos` (izquierda x0, derecha x1, arriba y1; en studs)."""
    a, b = plano(P, 1)
    f = np.zeros(P.n, np.float32)
    f[P.ok] = np.array([0] + [MATERIALES[n].filo for n in NOMBRES[1:]], np.float32)[P.L.m[P.idx(P.ok)]]
    q = P.L.f
    for v, eje, s, mas, k in ((x0, a, 1, 1.0, 1.3), (x1, a, -1, -0.66, 1.3), (y1, b, -1, 1.2, 2.6)):
        if v is None:
            continue
        d = np.broadcast_to(np.floor((np.floor(eje) + 0.5 - v * q) * s), P.n)                              # 0 = el cubito de la orilla
        P.tono((d == 0) & P.ok, (-k * f - mas).astype(np.float32)), P.tono((d == 1) & P.ok, (-0.35 * k * f).astype(np.float32))


def dupla(partes):
    """Función que agrega una parte y su reflejo (x → −x) a `partes`; el reflejo no gasta textura."""
    def par(L, p=(0, 0, 0), giro=(0, 0, 0)):
        partes.append(en_(L, p, giro)), partes.append(en_(espejo(L), (-p[0], p[1], p[2]), (giro[0], -giro[1], -giro[2])))
    return par


def tallada(L, puntos, lados=("frente", "der", "izq", "arriba", "abajo"), mats=CLARA, sem=0, mancha=1.0):
    """Piedra esculpida (sin sillares): tono por altura, vetas gordas y cicatrices del cincel."""
    for k, lado in enumerate(lados):
        P = L.piel(lado)
        M = P.mats(*mats)
        if lado in CUATRO:
            degrada(P, puntos, mats)
        g = ruido3((*P.n, 1), 6, sem + k)[..., 0]
        P.tono(M & (g > 0.64), -0.9 * mancha), P.tono(M & (g < 0.3), 0.7 * mancha)
        q = ruido3((*P.n, 1), (5, 1.4, 1), sem + 20 + k)[..., 0]
        P.tono(M & (q > 0.74), -0.9 * mancha)


def mechon(sem, w, l):
    """Mechón de melena de piedra: cuña que se afila hacia +Y, con surcos, un poco curva."""
    L = Zs(w, l, 2, sem, m=0.25)
    L.B(-w / 2, 0, -0.75, w / 2, l, 0.75, "piedraC", -0.2)
    tallada(L, [(0, -1.2), (l * 0.5, 0.0), (l, 0.9)], lados=CUATRO, sem=sem)
    P = L.piel("frente")
    a, b = AB(P)
    for x in (-0.3, 0.45):
        P.tono(P.ok & (np.abs(a - x * w * 0.8) < 0.13), -1.7), P.tono(P.ok & (np.abs(a - x * w * 0.8 + 0.25) < 0.13), 0.7)
    filos(L)
    doblar(L, lambda x, y, z: (x * np.interp(y, [0, l * 0.5, l], [1.0, 0.85, 0.12]) - 0.5 * (y / l) ** 2, y, z * np.interp(y, [0, l], [0.8, 0.45])), {1: [L.cy + int(round(l * 0.5 * C))]})
    return sin_caras(L, "abajo", "atras")


def punta_f(sem, w, h, d=None, mat="hierroF", fin=0.08):
    """Púa de cuatro caras que se afila hacia +Y, con filo claro al centro."""
    d = d or w
    L = Zs(w, h, d, sem, m=0.25)
    L.B(-w / 2, 0, -d / 2, w / 2, h, d / 2, mat, 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        P.tono(P.ok, np.broadcast_to(np.interp(b, [0, h], [-1.2, 1.4]), P.n).astype(np.float32))
        P.tono(P.ok & (a > 0), -0.9), P.tono(P.ok & (np.abs(a + 0.13) < 0.13), 1.3)
        P.mat(P.ok & (b < 0.5), "bronceF", 0.2)
    filos(L)
    k = lambda y: np.interp(y, [0, h], [1.0, fin])
    doblar(L, lambda x, y, z: (x * k(y), y, z * k(y)), {})
    return sin_caras(L, "abajo", "arriba")


def joya(centro, giro=(0, 0, 0)):
    """El rombo de la frente del jefe: tres cuadros encimados y girados 45° (bronce, morado y oro). centro = el del rombo, en su espalda."""
    partes = []
    for i, (w, z, mat, t) in enumerate(((7.0, 0, "bronceF", 0.5), (4.75, -0.75, "telaM", 0.6), (2.25, -1.5, "oroF", 0.5))):
        Q = Zs(w, w, 3, 817 + i, m=0.25)
        Q.B(-w / 2, 0, -0.75, w / 2, w, 1, mat, t)
        filos(Q, lados=TODO5)
        g = (giro[0], giro[1], giro[2] + 45)
        partes.append(en_(sin_caras(Q, "atras"), girado((centro[0], centro[1] - w / 2, centro[2] + z * 0.55), centro, g), g))
    return partes


def esquinas_p(P, L, filas, mats=MURO, w=(3.5, 2.25), a0=None, a1=None):
    """Esquineros: en cada hilada, un sillar claro en cada orilla, uno largo y uno corto."""
    a, b = plano(P, 1)
    a, b = np.broadcast_to(np.floor(a), P.n), np.broadcast_to(np.floor(b), P.n)
    k = P.L.f
    for i, (y0, y1) in enumerate(zip(filas[:-1], filas[1:])):
        W = int(w[i % 2] * k)
        for s, orilla in ((1, a0), (-1, a1)):
            d = (a - orilla * k) if s > 0 else (orilla * k - 1 - a)
            Z = (d >= 0) & (d < W) & (b >= y0) & (b < y1) & P.mats(*mats)
            i_ = P.idx(Z)
            P.mat(Z, "piedraC")
            P.L.t[i_] = (0.3, -0.2, 0.0, 0.4, -0.4)[(i * 2 + (s > 0)) % 5]
            P.tono(Z & (b == y1 - 1), 1.4), P.tono(Z & (b == y0), -2.8), P.tono(Z & (d == W - 1), -2.4 if s > 0 else 0.6)


def yelmo_chico():
    """El casco del jefe en chico, con dos caras (se ve por fuera y por dentro): domo de hierro con costillas, cejas en V, ojos encendidos y cuernos. Base en y = 0; 7.5 de alto sin los cuernos."""
    partes = []
    L = Zs(9, 7.75, 8, 666, m=0.25)
    L.B(-4, 0, -3.5, 4, 7.5, 3.5, "yelmoF", 0.2)
    G = L.gemelo(0.2)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        P.tono(P.ok, np.interp(b, [0, 4, 7.5], [-1.2, 0.0, 1.0]).astype(np.float32))
        if lado in ("frente", "atras"):
            P.mat((np.abs(a) < 3.3) & (b > 2.0) & (b < 4.6), "huecoF", 0.4)
            P.mat((np.abs(a) < 2.6) & (b < 2.0), "huesoF", 0.2), P.tono((np.abs(a) < 2.6) & (b < 2.0) & (np.floor(a * 4 + 100) % 4 == 0), -2.6), P.tono((np.abs(a) < 2.6) & (b < 0.5), -1.0)
            P.mat((np.abs(np.abs(a) - 2.9) < 0.3) & (b < 4.6), "bronceF", 0.0), P.mat((np.abs(a) < 0.5) & (b > 0.9), "bronceF", 0.8)
            ojo = (np.abs(np.abs(a) - 1.6) < 0.8) & (b < 3.2 + np.floor(np.abs(a) * 4) / 4 * 0.35) & (b > 2.5 + np.floor(np.maximum(0, np.abs(a) - 1.4) * 4) / 4 * 0.4)
            P.luz(G, ojo, "brasaG", surco=0)
        for x in (-2.4, 2.4) if lado in ("frente", "atras") else (0,):
            P.mat((np.abs(a - x) < 0.5) & (b > 4.9) & P.ok, "bronceF", 0.2)
        P.tono(P.mats("yelmoF") & (np.floor(b * 4) == 19), -1.8)
    filos(L, lados=CUATRO)
    kx, kz = (lambda y: np.interp(y, [0, 2.5, 5, 7.5], [0.84, 1.0, 0.94, 0.5])), (lambda y: np.interp(y, [0, 2.5, 5, 7.5], [0.9, 1.0, 0.92, 0.45]))
    for Q in (L, G):
        doblar(Q, lambda x, y, z: (x * kx(y), y, z * kz(y)), {1: [Q.cy + 10, Q.cy + 20]})
    partes += [P4(sin_caras(L, "abajo")), P4(G)]
    E = Zs(9.5, 2, 2, 667, m=0.25)                                       # la ceja: media V de bronce
    E.B(0, 0, -0.75, 4.5, 1.25, 0.75, "bronceF", 0.4)
    P = E.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.floor(a * 4) % 6 == 3) & (np.abs(b - 0.7) < 0.13), 2.0)
    filos(E, lados=TODO5 + ("abajo",))
    doblar(E, lambda x, y, z: (x, 4.0 + 0.3 * np.asarray(x, float) + y * np.interp(x, [0, 4.5], [1.1, 0.7]), z - 3.7 + 0.03 * np.asarray(x, float) ** 2), {})
    sin_caras(E, "izq")
    for Q, s in ((E, 1), (espejo(E), -1)):
        partes += [en_(Q, (0, 0, 0)), en_(Q, (0, 0, 0), (0, 180, 0))]
    K = cuerno(668, [(3.0, 4.0), (6.0, 3.9), (8.8, 5.3), (9.9, 8.2), (9.0, 10.9)], 1.35, 0.2, mat="huesoF", cada=2.6, anillos=0.75)
    for lado in CUATRO:
        P = K.piel(lado)
        b = np.broadcast_to(AB(P)[1], P.n)
        P.mat(P.ok & (b > 1.4) & (b < 2.6), "bronceF", 0.4), P.tono(P.ok & ((np.abs(b - 1.4) < 0.13) | (np.abs(b - 2.6) < 0.13)), -1.6)
        P.mat(P.ok & (b > 6.6) & (b < 7.4), "bronceF", 0.6)
    dupla(partes)(K)
    return partes


GRIETA1 = [(-22.8, 3.0, 0.5), (-17.6, -0.6, 1.0), (-14.6, 1.9, 0.8), (-10.4, -5.4, 1.3), (-6.4, -8.4, 1.0), (-2.6, -12.4, 1.2), (3.4, -10.9, 0.9), (8.6, -15.4, 1.2), (12.6, -13.6, 0.8), (17.3, -14.8, 0.4)]


GRIETA2 = [(-6.6, 21.8, 0.4), (-9.4, 17.0, 0.9), (-7.9, 13.8, 0.8), (-13.0, 8.0, 1.1), (-11.6, 4.6, 0.8), (-14.6, 1.9, 1.0), (-10.4, -5.4, 1.2), (-12.8, -10.4, 1.0), (-8.9, -14.4, 0.9), (-10.4, -20.4, 0.4)]


def brasa_quebrada(sem, pts, ancho, tramos, y, mat="ascuaE"):
    """Listón de luz acostado que sigue una línea quebrada (x, z, grueso); tramos = [(de, a)] del largo que sí brillan. Dos triángulos por tramo recto."""
    p = np.array([(a, b) for a, b, _ in pts], float)
    s = np.concatenate([[0], np.cumsum(np.hypot(*(p[1:] - p[:-1]).T))])
    lg = round(float(s[-1]) * 4) / 4
    L = Zs(lg, 0.5, 1, sem, m=0.25)
    L.B(-lg / 2, 0, -0.5, lg / 2, 0.25, 0.5, "huecoF", 0.0)
    G = L.gemelo(0.0)
    P = L.piel("arriba")
    a = np.broadcast_to(AB(P)[0], P.n) + lg / 2
    M = np.zeros(P.n, bool)
    for q0, q1 in tramos:
        M |= (a > q0 * lg) & (a < q1 * lg)
    P.luz(G, M & P.ok, mat, surco=0)
    gr = [g for _, _, g in pts]
    # la normal en cada vértice es el promedio de sus dos tramos, para que las esquinas no se abran
    t = (p[1:] - p[:-1]) / np.hypot(*(p[1:] - p[:-1]).T)[:, None]
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    nv = np.concatenate([n[:1], (n[1:] + n[:-1]) / 2, n[-1:]])
    nv = nv / (np.hypot(*nv.T)[:, None] ** 2)

    def f(x, y_, z):
        u = np.asarray(x, float) + lg / 2
        w = np.asarray(z, float) * np.interp(u, s, gr) * ancho
        return np.interp(u, s, p[:, 0]) + w * np.interp(u, s, nv[:, 0]), y + 0 * u, np.interp(u, s, p[:, 1]) + w * np.interp(u, s, nv[:, 1])
    doblar(G, f, {0: [G.cx + int(round((v - lg / 2) * C)) for v in s[1:-1]] + [G.cx + int(round((q - 0.5) * lg * C)) for z in tramos for q in z]})
    return G


def regiones(M):
    """Numera los pedazos de M (máscara) que se tocan por los lados."""
    N = np.where(M, np.arange(1, M.size + 1).reshape(M.shape), 0)
    while True:
        V = N.copy()
        for eje, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
            Q = np.roll(N, s, eje)
            idx = [slice(None)] * 2
            idx[eje] = 0 if s > 0 else -1
            Q[tuple(idx)] = 0
            V = np.maximum(V, Q)
        V[~M] = 0
        # atajo: cada etiqueta toma la mayor que haya tocado
        u = np.zeros(M.size + 2, int)
        np.maximum.at(u, N[M], V[M])
        V = np.where(M, u[N], 0)
        if (V == N).all():
            return N
        N = V


def grupo(partes, centro, giro, mueve=(0, 0, 0)):
    """Gira y mueve juntas varias partes ya colocadas (centro y mueve en studs)."""
    R, c, m, sale = matriz(giro), np.array(centro, float) * C, np.array(mueve, float) * C, []
    for L, k in partes:
        art, en = np.array(k["articulacion"], float), np.array(k["en"], float)
        a2 = R @ (art - c) + c + m
        sale.append((L, dict(k, giro=euler(R @ matriz(k["giro"])), articulacion=tuple(a2), en=tuple(en - art + a2))))
    return sale


def ochavo(u, v, q=0.2929):
    """Lleva un cuadro (u, v de −1 a 1, cortado en el centro) a un octágono: las esquinas se meten, los medios se quedan."""
    k = 1 - q * np.abs(np.asarray(u, float) * np.asarray(v, float))
    return u * k, v * k


def penasco(sem, w, h, d, cierra=0.74, mat="rocaN", tono=0.0, lava=0.5, tapa="cenizaG", chueco=0.1):
    """Peñasco de ocho lados disparejos, con el pie al rojo donde toca la lava y ceniza encima."""
    L = Zs(w, h, d, sem, m=0.25)
    L.B(-w / 2, 0, -d / 2, w / 2, h, d / 2, mat, tono)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        sillarF(P, L.r, (7, 13), (9, 22), (mat,), otro=0, gasta=0.6)
        P.tono(P.ok, np.interp(b, [0, h], [-1.0, 0.8]).astype(np.float32))
        if lava:
            g = gordo(L.r, P.n, 3)
            P.mat(P.ok & (b < lava + (g - 0.5) * 0.7), "lavaG", np.interp(b, [0, lava + 0.3], [0.5, -2.8]).astype(np.float32))
    P = L.piel("arriba")
    a, b = AB(P)
    g = ruido3((*P.n, 1), 9, sem)[..., 0]
    P.tono(P.ok, 0.3), P.tono(P.ok & (g < 0.4), -1.0), P.tono(P.ok & (g > 0.62), 0.7)
    for _ in range(3):
        grieta(P, L.r, int(L.r.integers(-w, w)), int(L.r.integers(-d, d)), int(L.r.integers(12, 26)), float(L.r.uniform(-0.8, 0.8)), float(L.r.choice((-0.8, 0.8))), -1.6)
    if tapa:
        ceniza(L, 0.45, sobre=(mat,), celda=11)
    filos(L, lados=CUATRO)
    L.sin_piso()
    fi = np.random.default_rng(sem).uniform(0, 6.28, 3)

    def f(x, y, z):
        u, v = ochavo(np.asarray(x, float) / (w / 2), np.asarray(z, float) / (d / 2), 0.33)
        an = np.arctan2(v, u)
        k = 1 - chueco * (0.5 + 0.5 * np.sin(2 * an + fi[0])) - chueco * 0.6 * (0.5 + 0.5 * np.sin(5 * an + fi[1]))
        k = k * np.interp(y, [0, h], [1, cierra + 0.1 * np.sin(fi[2])])
        return u * k * w / 2, y + np.where(np.asarray(y) > h - 0.1, 0.06 * h * np.sin(an * 3 + fi[2]), 0), v * k * d / 2
    return doblar(L, f, {0: [L.cx], 2: [L.cz]})


def soga(sem, pts, r=0.35, cada=2.0):
    """Cuerda torcida que sigue los puntos (x, y) en el plano XY."""
    lg, f = curva(pts)
    L = Zs(2 * r, lg, 2 * r, sem, m=0.25)
    L.B(-r, 0, -r, r, lg, r, "cuerdaF", 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        P.tono(P.ok & (np.floor(a + b) % 4 == 0), -1.8), P.tono(P.ok & (np.floor(a + b) % 4 == 2), 0.8)
    por_curva(L, f, cada)
    return sin_caras(L, "abajo")


def tablas_p(P, r, zona, alto=1.75, eje="h", mats=("maderaF",), corta=(3.0, 6.0)):
    """Tablones pintados dentro de `zona`: eje h = acostados, v = parados; cada uno con su tono, su junta y sus clavos."""
    a, b = plano(P, 1)
    a, b = np.broadcast_to(np.floor(a), P.n), np.broadcast_to(np.floor(b), P.n)
    u, v = (a, b) if eje == "h" else (b, a)                              # u = a lo largo, v = de tablón a tablón
    n = int(alto * P.L.f)
    M = zona & P.mats(*mats)
    if not M.any():
        return
    f = np.floor((v + 400) / n).astype(int)
    for i in np.unique(f[M]):
        F = M & (f == i)
        t = float(r.choice((-0.9, -0.4, 0.0, 0.4, 0.9)))
        P.tono(F, t)
        x = float(u[F].min()) + int(r.integers(6, 30))
        while x < u[F].max() - 4:                                        # donde acaba un tablón y sigue otro
            P.tono(F & (u == x), -2.6), P.tono(F & (u == x + 1), 0.8), P.tono(F & (u > x), float(r.choice((-0.5, 0.5))))
            P.tono(F & ((u == x - 3) | (u == x + 3)) & (((v + 400) % n == 2) | ((v + 400) % n == n - 2)), -2.4)
            x += int(r.integers(int(corta[0] * 4), int(corta[1] * 4) + 6))
    P.tono(M & ((v + 400) % n == 0), -2.8), P.tono(M & ((v + 400) % n == n - 1), 1.0), P.tono(M & ((v + 400) % n == 1), -0.7)
    g = ruido3((*P.n, 1), (15, 1.6, 1) if eje == "h" else (1.6, 15, 1), int(r.integers(99)))[..., 0]
    P.tono(M & (g > 0.63), -1.0), P.tono(M & (g < 0.28), 0.7)


def hueco_tablas(P, r, x0, y0, x1, y1, alto=1.75, mats=LENA + ("cueroG",), brasa=0.0, viga_=None):
    """Tablones que faltan: hueco oscuro de orilla dispareja, con la sombra arriba y, si acaso, una viga que se asoma."""
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    f = np.floor((b + 100) / alto).astype(int)
    M = np.zeros(P.n, bool)
    for i in np.unique(f[(b > y0) & (b < y1)]):
        q0, q1 = [round(float(r.uniform(-1.4, 1.0)) * 4) / 4 for _ in range(2)]
        M |= (f == i) & (a > x0 + q0) & (a < x1 - q1) & (b > y0) & (b < y1)
    M &= P.mats(*mats)
    P.tono(dilata(M, 1) & ~M & P.mats(*mats), 1.0)
    P.mat(M, "huecoF")
    P.L.t[P.idx(M)] = 0.4
    S = np.zeros_like(M)
    S[:, :-3] = M[:, :-3] & ~M[:, 3:]
    P.tono(S & M, -1.4)
    if viga_ is not None:
        V = M & (np.abs(a - viga_) < 0.5)
        P.mat(V, "maderaF"), P.tono(V, -2.6), P.tono(M & (np.abs(a - viga_ + 0.38) < 0.13), 0.9)
    if brasa:
        O = dilata(M, 1) & ~M & P.mats(*mats) & (gordo(r, P.n, 2) < brasa)
        P.mat(O, "lavaG", 0.4)
    return M


def carnero():
    """Cabeza de carnero de bronce: hocico en cuña, ceño y dos cuernos enroscados que se abren. Origen: la nuca, abajo; mira a −Z."""
    partes = []
    A = Zs(4.25, 5, 7, 697, m=0.25)
    A.B(-1.75, 0, -3.5, 1.75, 4.0, 1.5, "bronceF", 0.2)
    for lado in ("der", "izq"):
        P = A.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        z = a                                                            # en los costados, la coordenada de la hoja es la Z de verdad
        P.tono(P.ok & (np.abs(b - 1.1) < 0.13) & (z < -0.6), -3.0), P.tono(P.ok & (b < 1.0) & (z < -0.6), -0.5)
        ojo = P.ok & (np.abs(b - 2.6) < 0.38) & (np.abs(z + 0.4) < 0.5)
        P.tono(dilata(ojo, 1) & ~ojo & P.ok, -1.2), P.L.t.__setitem__(P.idx(ojo), -4.2)
        P.tono(P.ok & (np.abs(b - 3.25 - (z + 0.4) * 0.35) < 0.26) & (np.abs(z + 0.5) < 1.0), 1.6)
        P.tono(P.ok & (np.abs(b - 2.1) < 0.26) & (np.abs(z + 3.0) < 0.3), -3.4)                                        # nariz
    P = A.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(np.abs(a) - 0.95) < 0.38) & (np.abs(b - 2.6) < 0.38), -3.4), P.tono(P.ok & (np.abs(b - 1.1) < 0.13), -3.0), P.tono(P.ok & (np.abs(a) < 0.26) & (b > 1.3), 1.0)
    P = A.piel("arriba")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(a) < 0.38), 0.9), P.tono(P.ok & (np.abs(np.abs(a) - 0.75) < 0.26), -1.2)
    filos(A, lados=TODO5)
    K = lambda z: np.interp(z, [-3.5, -1.0, 1.5], [0.6, 0.98, 1.0])
    doblar(A, lambda x, y, z: (x * K(z), 0.3 + y * np.interp(z, [-3.5, -1.0, 1.5], [0.62, 1.02, 1.08]) - np.interp(z, [-3.5, -1.0], [0.35, 0.0]), z), {2: [A.cz - 4]})
    partes.append(P4(A))
    H = cuerno_c(694, [(0, 0), (1.5, 1.0), (3.0, 0.5), (3.6, -1.2), (2.9, -2.8), (1.4, -3.2), (0.3, -2.2)], 0.85, 0.3, -2.2)
    dupla(partes)(H, (0.7, 3.4, -0.9), (0, -72, 0))
    return partes


def sin_puntas(L, *lados):
    """Quita sólo las tapas de los extremos en X (las otras caras de esos lados se quedan)."""
    x = np.where((L.m > 0).any((1, 2)))[0]
    for lado in lados or ("der", "izq"):
        P = L.piel(lado)
        orilla = [i for i in (int(x[0]), int(x[-1])) if (P.idx(P.ok & (P.d == i))[0].size)]
        M = np.zeros(L.m.shape, bool)
        for i in orilla:
            M[i] = True
        L.esconder(lado, M)
    return L


def cuerno_c(sem, pts, r0, r1, fuera, mat="bronceF", cada=1.7, anillos=0.75):
    """Cuerno de carnero: la curva del plano XY y, además, se va abriendo hacia un lado (Z) conforme avanza."""
    L = cuerno(sem, pts, r0, r1, mat=mat, cada=cada, anillos=anillos)
    g, lg = L.dobla, curva(pts)[0]

    def f(x, y, z):
        a, b, c = g(x, y, z)
        return a, b, c + np.interp(y, [0, lg * 0.3, lg], [0.0, 0.3 * fuera, fuera])
    L.dobla = f
    return L


def lanza_f(sem, largo):
    """Lanza de gigante: asta y hoja de laurel. Origen: el pie."""
    return [viga((0, 0, 0), (0, largo - 2.75, 0), 0.6, sem=sem, sin=("abajo", "arriba")), P4(moharra(sem + 700, 1.5, 3.0), (0, largo - 3.0, 0))]


def jiron(sem, w, h, onda=0.35):
    """Jirón de tela morada amarrado de una lanza."""
    T = Zs(w, 0.25, 0.5, sem, bajo=h, m=0.25)
    T.B(-w / 2, -h, 0, w / 2, 0, 0.25, "telaM", 0.0)
    T.Q(-w / 2, -h, -1, -w / 6, -h * 0.72, 1), T.Q(-w / 6, -h, -1, w / 6, -h * 0.9, 1), T.Q(w / 6 + 0.25, -h, -1, w / 2, -h * 0.55, 1)
    for lado in ("frente", "atras"):
        P = T.piel(lado)
        a, b = AB(P)
        P.tono(P.ok & (np.floor(a * 4 + 40) % 4 == 0), -1.5), P.tono(P.ok & (np.floor(a * 4 + 40) % 4 == 2), 0.6)
        P.tono(P.ok, np.broadcast_to(np.interp(b, [-h, 0], [-1.4, 0.5]), P.n).astype(np.float32))
        P.mat(P.ok & (b > -0.5), "oroF", -0.8)
    filos(T, lados=("frente", "atras"))
    dobla(T, lambda x, y, z: (x * np.interp(y, [-h, -h * 0.35, 0], [1.0, 1.0, 0.4]) + 0.3 * (y / h) ** 2 * w, y, 0.1125 + 0.1 * z + onda * np.sin(-y * 0.9 + sem) * np.minimum(1, -y / 1.5)), 2.0)
    return solo_(T, "frente", "atras")


def monticulo(sem, w, d, h, mat="cenizaG"):
    """Montón de ceniza de ocho lados, bajito y redondeado."""
    L = Zs(w, h, d, sem, m=0.25)
    L.B(-w / 2, 0, -d / 2, w / 2, h, d / 2, mat, 0.0)
    for lado in TODO5:
        P = L.piel(lado)
        g = ruido3((*P.n, 1), 6, sem)[..., 0]
        P.tono(P.ok & (g > 0.62), -1.0), P.tono(P.ok & (g < 0.33), 0.9)
        if lado != "arriba":
            P.tono(P.ok, np.broadcast_to(np.interp(AB(P)[1], [0, h], [-1.4, 0.0]), P.n).astype(np.float32))
    r = np.random.default_rng(sem).uniform(0, 6.28)

    def f(x, y, z):
        u, v = ochavo(np.asarray(x, float) / (w / 2), np.asarray(z, float) / (d / 2), 0.33)
        k = (1 - 0.14 * (0.5 + 0.5 * np.sin(3 * np.arctan2(v, u) + r))) * np.interp(y, [0, h], [1, 0.52])
        return u * k * w / 2, y * (1.15 - 0.3 * np.hypot(u, v)), v * k * d / 2
    L.sin_piso()
    return doblar(L, f, {0: [L.cx], 2: [L.cz]})


def moharra(sem, w, h, corta=0.33):
    """Hoja de lanza: laurel de acero con casquillo de bronce. Origen: el centro de su base."""
    H = Zs(w, h + 0.25, 0.75, sem, m=0.25)
    H.B(-w / 2, 0, -0.25, w / 2, h, 0.25, "aceroG", 0.6)
    for lado in ("frente", "atras"):
        P = H.piel(lado)
        a, b = AB(P)
        P.tono(P.ok & (a > 0), -1.3), P.tono(P.ok & (np.abs(a + 0.13) < 0.13), 1.6), P.mat(P.ok & (b < h / 6), "bronceF", 0.4), P.tono(P.ok & (np.abs(b - h / 6 - 0.13) < 0.13), -2.0)
    filos(H)
    m = h * corta
    doblar(H, lambda x, y, z: (x * np.interp(y, [0, m, h], [0.55, 1.0, 0.03]), y, z * np.interp(y, [0, m, h], [2.0 * w / 1.5, 1.0 * w / 1.5, 0.1])), {1: [H.cy + int(round(m * C))]})
    return sin_caras(H, "abajo", "arriba")


def flecha_f(sem, l):
    """Flecha de gigante clavada: asta delgada y dos plumas moradas. Origen: donde entra; sale hacia +Y."""
    A = Zs(0.5, l, 0.5, sem, m=0.25)
    A.B(-0.25, 0, -0.25, 0.25, l, 0.25, "maderaF", 0.4)
    for lado in CUATRO:
        P = A.piel(lado)
        b = AB(P)[1]
        P.mat(P.ok & (b > l - 0.5), "bronceF", 0.1), P.tono(P.ok & (np.floor(b * 4) % 5 == 0), -1.2)
    filos(A)
    V = Zs(1.75, 2.0, 0.25, sem + 1, m=0.25)
    V.B(-0.75, 0, 0, 0.75, 1.5, 0.25, "telaM", 0.2)
    for lado in ("frente", "atras"):
        P = V.piel(lado)
        a, b = AB(P)
        P.tono(P.ok & (np.floor((b - np.abs(a)) * 4 + 40) % 3 == 0), -1.6)
    filos(V, lados=("frente", "atras"))
    doblar(V, lambda x, y, z: (x, y + np.abs(x) * 0.6 - 0.2, 0.1125 + 0.1 * z), {0: [V.cx]})
    return [P4(sin_caras(A, "abajo")), P4(solo_(V, "frente", "atras"), (0, l - 2.2, -0.12))]


def tazon_pie():
    """El tazón de BraseroF: cuerpo de hierro en embudo, orilla de bronce y carbones. y = 0 su base; la orilla queda a y = 3."""
    L = Zs(6.5, 4, 6.5, 744, m=0.25)
    L.B(-2.75, 0, -2.75, 2.75, 2.0, 2.75, "hierroF", 0.0), L.B(-3, 2.0, -3, 3, 3.0, 3, "bronceF", 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        H, B = P.mats("hierroF"), P.mats("bronceF")
        P.tono(H, np.broadcast_to(np.interp(b, [0, 2], [-0.9, 0.5]), P.n).astype(np.float32))
        F = H & (np.abs(b - 1.0) < 0.26)                                 # cincho con remaches (las rayas acostadas no se tuercen en el embudo)
        P.mat(F, "bronceF", -0.3), P.tono(F & (np.floor(a * 4 + 100) % 6 == 2), 2.0), P.tono(H & (np.abs(b - 0.62) < 0.13), -1.8)
        P.tono(B & (np.abs(b - 2.4) < 0.13), -2.0), P.tono(B & (np.floor(a * 4 + 102) % 8 < 2) & (b > 2.5) & (b < 2.8), 1.6)
    k = 10
    L.quita(-k, 11, -k, k, 13, k)
    luces = carbones(L, -k, -k, k, k, 11, 754, 7, (7, 0))
    P = L.piel("arriba")
    P.tono(P.mats("bronceF"), -1.0)
    filos(L, canto=0.7)
    f = lambda x, y, z: (x * np.interp(y, [0, 2.0], [0.52, 1.0]), y, z * np.interp(y, [0, 2.0], [0.52, 1.0]))
    doblar(L, f, {1: [L.cy + 8]})
    for G in luces:
        G.dobla, G.cortes, G.caja = L.dobla, L.cortes, L.caja
    M = np.zeros(L.m.shape, bool)
    return [sin_caras(L, "abajo"), *luces]


def canto(sem, w, h, d, tono=0.3, mat="piedraF", canto_=0.8):
    """Un sillar suelto (sin juntas): sombra abajo, vetas, un par de esquinas caídas. Origen: el centro de su base."""
    S = Zs(w + 0.25, h + 0.25, d + 0.25, sem, m=0.25)
    S.B(-w / 2, 0, -d / 2, w / 2, h, d / 2, mat, tono)
    for k, lado in enumerate(TODO5):
        P = S.piel(lado)
        a, b = AB(P)
        g, q = ruido3((*P.n, 1), 4, sem + k)[..., 0], ruido3((*P.n, 1), (5, 1.4, 1), sem + 9 + k)[..., 0]
        P.tono(P.ok & (g > 0.62), -0.9), P.tono(P.ok & (g < 0.32), 0.7), P.tono(P.ok & (q > 0.74), -1.0)
        if lado != "arriba":
            P.tono(P.ok, np.broadcast_to(np.interp(b, [0, 0.5, h], [-1.6, -0.3, 0.4]), P.n).astype(np.float32))
            medio = (w if lado in ("frente", "atras") else d) / 2
            P.tono(P.ok & (medio - (1, -1)[k % 2] * a + h - b < 0.95), -1.6)                      # la esquina que se cayó
    filos(S, lados=TODO5, canto=canto_)
    return S


# ═════════════ exportar ═════════════
class ModF(ModG):
    """Como ModG, pero al cubrir cada plano pesa triángulos contra textura: `cubrir` encima rectángulos (pocos triángulos, mucha textura) y `partir_min` no."""
    VALE = 260                                                          # cuántos cuadritos de textura vale ahorrarse una cara (dos triángulos)

    @staticmethod
    def _cubre(L, eje, R, O):
        vale = getattr(L, "vale", ModF.VALE)
        cortes = getattr(L, "cortes", None)
        H, W = R.shape
        if cortes:
            e1, e2 = [e for e in range(3) if e != eje]
            V, U = [sorted({0, n} | {c for c in cortes.get(e, ()) if 0 < c < n}) for e, n in ((e1, H), (e2, W))]
        else:
            V, U = [0, H], [0, W]
        sale = []
        costo = lambda q: sum((h + 2) * (w + 2) + vale for _, _, h, w in q)
        for v0, v1 in zip(V, V[1:]):
            for u0, u1 in zip(U, U[1:]):
                r = R[v0:v1, u0:u1]
                if r.any():
                    a, b = GI.cubrir(r, O[v0:v1, u0:u1]), GI.partir_min(r)
                    sale += [(v0 + v, u0 + u, h, w) for v, u, h, w in min((a, b), key=costo)]
        return sale

    def _atlas(self, mallas):
        """Área que de verdad gasta cada pieza (lo repetido se cuenta una vez, a la primera que lo usa)."""
        self._esconde(mallas)
        for m in mallas:
            if getattr(m["L"], "espejo", False):                        # al voltear, cada cara mira para el otro lado: se declara al revés para que no salga de espaldas
                m["caras"] = [(e, -s, i + (1 if s > 0 else -1), r, q) for e, s, i, r, q in m["caras"]]
        vistos, self.gasto = set(), {}
        for m in mallas:
            for c in m["caras"]:
                if c[4] is not None:
                    h, w = c[3][2:]
                    k = (h, w, c[4][0].tobytes())
                    if k not in vistos:
                        vistos.add(k)
                        q = self.gasto.setdefault(m["nombre"], {})
                        q[m["L"].semilla] = q.get(m["L"].semilla, 0) + (h + 2) * (w + 2)
        try:
            GI.Mod._atlas(self, mallas)
        except AssertionError:
            self.di_gasto()
            raise

    def di_gasto(self, de=None):
        for n, q in sorted(self.gasto.items(), key=lambda z: -sum(z[1].values())):
            if de is None or n in de:
                print(f"   {n:12s} {sum(q.values()) / 1024 ** 2:6.1%}  " + " ".join(f"{s}:{a / 1024 ** 2:.1%}" for s, a in sorted(q.items(), key=lambda z: -z[1])[:9]))


def hacer_f(carpeta="sal", solo=None):
    M = ModF("Fortaleza")
    for n, f in PIEZAS.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  textura: {M.area / 1024 ** 2:.0%} de 1024²; caras escondidas que no se escriben: {sum(M.quitadas.values())}")
    return ficha, M


TOPES = dict(Ciudadela=2600, Eclipse=900, MurallaF=260, MurallaFB=320, TorreF=700, TorreFTramo=200, BocaLava=600, Pendon=160, PuertaF=1600, PuenteF=200, Catapulta=650, TorreAsedio=800, Arcos=700,
             ArmasF=380, ParapetoF=220, EstandarteF=260, BraseroF=160, EmblemaF=700, PlacaF=40)
MEDIDAS = dict(Ciudadela=(74, 92, 22), Eclipse=(100, 100, 2), MurallaF=(20, 48, 5), MurallaFB=(20, 48, 5), TorreF=(24, 66, 24), TorreFTramo=(20, 24, 20), BocaLava=(15, 15, 8), Pendon=(9, 28, 0.8),
               PuertaF=(58, 52, 17), PuenteF=(22, 0.6, 20), Catapulta=(22, 17, 30), TorreAsedio=(15, 50, 16), Arcos=(52, 52, 10), ArmasF=(11, 13, 8), ParapetoF=(10, 7.6, 3.4), EstandarteF=(12, 36, 3),
               BraseroF=(6, 6.6, 6), EmblemaF=(46, 0.3, 46), PlacaF=(32, 0.3, 32))                            # studs DEL JUEGO
PIEZAS = {"Ciudadela": ciudadela, "Eclipse": eclipse, "MurallaF": lambda: muralla("A"), "MurallaFB": lambda: muralla("B"), "TorreF": torre, "TorreFTramo": torre_tramo, "BocaLava": boca_lava, "Pendon": pendon,
          "PuertaF": puerta, "PuenteF": puente_f, "Catapulta": catapulta, "TorreAsedio": torre_asedio, "Arcos": arcos, "ArmasF": armas_f, "ParapetoF": parapeto, "EstandarteF": estandarte_f, "BraseroF": brasero_f,
          "EmblemaF": emblema, "PlacaF": placa_f}
GI.SIN_SUELO = ("Pendon", "BocaLava")                                    # éstas sí se ven por debajo de y = 0
GI.TOPES, GI.MEDIDAS = TOPES, MEDIDAS                                    # los usa revisar_g


# ═════════════ revisar: mide el .glb ya escrito ═════════════
MALLAS = {"Ciudadela": ("#FF6A1A", "#FF9A2A"), "Eclipse": ("#FF9C42", "#C8401E"), "MurallaF": ("#FF6A1A",), "MurallaFB": (), "TorreF": ("#FF6A1A",), "TorreFTramo": (), "BocaLava": ("#FF9A2A", "#FF6A1A"), "Pendon": (),
          "PuertaF": ("#FF6A1A",), "PuenteF": (), "Catapulta": (), "TorreAsedio": (), "Arcos": (), "ArmasF": (), "ParapetoF": (), "EstandarteF": (), "BraseroF": ("#FF6A1A", "#FF9A2A"), "EmblemaF": ("#B23A14",), "PlacaF": ()}
# Dónde pone el juego su fuego: (cuál, centro x, orilla y, centro z, ancho y fondo del tazón por dentro), en studs del juego respecto al origen de la pieza.
BRASEROS_F = dict(Ciudadela=[("−X", -17.0, 14.0, -18.75, 5.0, 5.0), ("+X", 17.0, 14.0, -18.75, 5.0, 5.0)], BraseroF=[("el suyo", 0.0, 6.1, 0.0, 5.0, 5.0)])


def leer_uv(ruta):
    """{malla pintada: (triángulos en studs del juego, sus UV)} y la hoja de color."""
    import io, json, struct
    from PIL import Image
    d = open(ruta, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + n]), d[20 + n + 8:]

    def lee(i, t, k):
        a = g["accessors"][i]
        return np.frombuffer(b, t, a["count"] * k, g["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, k)
    T = {}
    for nodo in g["nodes"]:
        pr = g["meshes"][nodo["mesh"]]["primitives"][0]
        if "TEXCOORD_0" in pr["attributes"] and "_luz" not in nodo["name"]:
            I = lee(pr["indices"], np.uint32, 1).reshape(-1, 3)
            V = (lee(pr["attributes"]["POSITION"], np.float32, 3) + np.array(nodo["translation"])) * [-1, 1, -1] * 2
            T[nodo["name"]] = (V[I], lee(pr["attributes"]["TEXCOORD_0"], np.float32, 2)[I])
    v = g["bufferViews"][g["images"][0]["bufferView"]]
    return T, np.asarray(Image.open(io.BytesIO(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])).convert("RGB"), float)


def color_medio(T, hoja, filtro=None, n=6000):
    """Color promedio (por área) de una pieza, tomando puntos al azar sobre sus caras."""
    V, U = T
    a = np.linalg.norm(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]), axis=1)
    if filtro is not None:
        a = a * filtro(V)
    r = np.random.default_rng(1)
    i = r.choice(len(V), n, p=a / a.sum())
    s, t = r.random(n), r.random(n)
    s, t = np.where(s + t > 1, 1 - s, s), np.where(s + t > 1, 1 - t, t)
    u = U[i, 0] + s[:, None] * (U[i, 1] - U[i, 0]) + t[:, None] * (U[i, 2] - U[i, 0])
    h = hoja[np.clip((u[:, 1] * len(hoja)).astype(int), 0, len(hoja) - 1), np.clip((u[:, 0] * hoja.shape[1]).astype(int), 0, hoja.shape[1] - 1)]
    return h.mean(0), h


def comprobar_f(ruta):
    """Nombres, colores, topes, medidas, grosor, pasos libres, pisos planos, espaldas, orillas que casan, carbones y tono de la piedra. Cada renglón dice «bien» o «¡¡ MAL»."""
    import json
    T, im = GI.leer_glb(ruta)
    UV, hoja = leer_uv(ruta)
    ficha = json.load(open(ruta[:-4] + ".json"))
    Z, malos = {}, []
    for n, (V, _) in T.items():
        Z.setdefault(n.split("_luz")[0], []).append(V)
    Z = {n: np.concatenate(v) for n, v in Z.items()}

    def di(ok, texto):
        print(("  bien   " if ok else "  ¡¡ MAL ") + texto)
        if not ok:
            malos.append(texto)

    def libre(n, lo, hi, que):
        P = GI.recorta(Z[n], np.array(lo) + 0.04, np.array(hi) - 0.04)
        if P:
            Q = np.concatenate(P)
            que += f"  → estorba en x[{Q[:, 0].min():.2f},{Q[:, 0].max():.2f}] y[{Q[:, 1].min():.2f},{Q[:, 1].max():.2f}] z[{Q[:, 2].min():.2f},{Q[:, 2].max():.2f}]"
        di(not P, f"{n}: {que}")

    def plano_a(V, y, area, que):
        c = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
        A = (np.abs(c[:, 1]) / 2)[(np.abs(V[..., 1] - y) < 0.011).all(1)].sum()
        di(A > area * 0.985 and V[..., 1].max() < y + 0.011, f"{que}: {A / area * 100:.1f} % a y = {y}, lo más alto {V[..., 1].max():.3f}")
    # ── nombres, luces, hoja, triángulos, medidas
    debe = {n + s: c for n, l in MALLAS.items() for s, c in [("", None)] + [("_luz" + ("" if i == 0 else str(i + 1)), q) for i, q in enumerate(l)]}
    hay = {p["nombre"]: p["color"] for p in ficha["piezas"]}
    di(debe == hay and set(T) == set(debe), f"{len(hay)} mallas con sus nombres y colores de luz" + ("" if debe == hay else f": {sorted(set(debe.items()) ^ set(hay.items()), key=str)}"))
    di(max(im[0] + im[1]) <= 1024 and len(im) == 2, f"una sola hoja de textura (color y brillo): {im}")
    for n, V in Z.items():
        lo, hi = V.min((0, 1)), V.max((0, 1))
        di(len(V) <= TOPES[n], f"{n:12s} {len(V):5d} de {TOPES[n]:5d} triángulos; {' × '.join(f'{v:.2f}' for v in hi - lo)} (se pidió {' × '.join(f'{v:g}' for v in MEDIDAS[n])}); x {lo[0]:.2f}…{hi[0]:.2f}, y {lo[1]:.2f}…{hi[1]:.2f}, z {lo[2]:.2f}…{hi[2]:.2f}")
    for p in ficha["piezas"]:
        if not p["luz"] and min(p["tam"]) * 2 < (0.5 if p["nombre"] == "Eclipse" else 0.28):
            di(False, f"{p['nombre']}: pintada y casi sin grosor ({min(p['tam']) * 2:.2f})")
    di(True, "grosor de las mallas pintadas: la más delgada mide " + "{:.2f} ({})".format(*min((min(p["tam"]) * 2, p["nombre"]) for p in ficha["piezas"] if not p["luz"])))
    alr = sum(int(((np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]) * N.mean(1)).sum(1) < 0).sum()) for V, N in T.values())
    di(alr == 0, f"caras al revés: {alr}")
    # ── lo que se cruza y lo que se pisa
    if "PuertaF" in Z:
        libre("PuertaF", (-12, 0, -12), (12, 23, 12), "paso libre x −12…12, y 0…23, de punta a punta")
        Q = np.concatenate(GI.recorta(Z["PuertaF"], (-11.5, 20, -5), (11.5, 26, 5)) or [np.array([[0, 99, 0]])])
        di(abs(Q[:, 1].min() - 23.5) < 0.1, f"PuertaF: los picos del rastrillo bajan hasta y = {Q[:, 1].min():.2f} (se pidió 23.5)")
    if "Ciudadela" in Z:
        libre("Ciudadela", (-9.4, 0.1, -20.5), (9.4, 20.9, -13), "frente al portón, despejado de y 0 a 20.9 (los dientes bajan hasta 21)")
    if "BocaLava" in Z:
        libre("BocaLava", (-4.25, -3, -9), (4.25, -0.1, -3.45), "por delante del labio, libre para la cortina de lava")
    if "PuenteF" in Z:
        plano_a(T["PuenteF"][0], 0.6, 22 * 20, "PuenteF: arriba plana")
    if "PlacaF" in Z:
        plano_a(T["PlacaF"][0], 0.3, 32 * 32, "PlacaF: arriba plana")
    if "EmblemaF" in Z:
        plano_a(T["EmblemaF"][0], 0.3, math.pi * 23 ** 2 * 0.99, "EmblemaF: arriba plano")
        y = T["EmblemaF_luz"][0][..., 1]
        di(0.31 <= y.min() and y.max() <= 0.325, f"EmblemaF: la brasa va a y = {y.min():.3f}…{y.max():.3f} (0.02 arriba)")
    # ── espaldas y suelo
    for n in ("Ciudadela", "MurallaF", "MurallaFB", "BocaLava", "Pendon", "Eclipse"):
        if n in Z:
            V = Z[n]
            di(V[..., 2].max() <= 0.011, f"{n}: espalda en z = {V[..., 2].max():.2f}")
    for n, V in Z.items():
        if n not in ("Pendon", "BocaLava", "Eclipse"):
            di(-1.0 < V[..., 1].min() < 0.25, f"{n}: pie en y = {V[..., 1].min():.2f}")
    # ── las murallas casan: el perfil del frente en las dos orillas de A y de B
    if "MurallaF" in Z and "MurallaFB" in Z:
        ys, perfiles = np.arange(0.3, 42.9, 0.37), {}
        for n in ("MurallaF", "MurallaFB"):
            for s in (-1, 1):
                E = []
                for t in T[n][0]:
                    for i in range(3):
                        p, q = t[i], t[(i + 1) % 3]
                        if abs(p[0] - 10 * s) < 0.02 and abs(q[0] - 10 * s) < 0.02 and abs(p[1] - q[1]) > 1e-4:
                            E.append((min(p[1], q[1]), max(p[1], q[1]), *(p if p[1] < q[1] else q)[1:3], *(q if p[1] < q[1] else p)[1:3]))
                E = np.array(E)
                perfiles[n, s] = np.array([min((e[3] + (y - e[2]) / (e[4] - e[2]) * (e[5] - e[3]) for e in E if e[0] <= y <= e[1]), default=9.0) for y in ys])
        P = np.stack(list(perfiles.values()))
        di(float(np.ptp(P, axis=0).max()) < 0.02 and P.max() < 1, f"murallas: el perfil de las cuatro orillas es el mismo (diferencia mayor {np.ptp(P, axis=0).max():.3f}) de y = 0.3 a 42.9; de ahí para arriba sólo hay almenas, metidas de la orilla")
    # ── la placa: las rayas cruzan cada orilla en los mismos lugares
    if "PlacaF" in UV:
        V, U = UV["PlacaF"]
        i = [k for k in range(len(V)) if (np.abs(V[k][:, 1] - 0.3) < 0.02).all()]
        def color(x, z):
            for k in i:
                M = np.stack([V[k][1] - V[k][0], V[k][2] - V[k][0]], 1)[[0, 2]]
                s, t = np.linalg.solve(M, np.array([x, z]) - V[k][0][[0, 2]])
                if s >= -1e-4 and t >= -1e-4 and s + t <= 1.0001:
                    u = U[k][0] + s * (U[k][1] - U[k][0]) + t * (U[k][2] - U[k][0])
                    return hoja[int(u[1] * len(hoja)), int(u[0] * hoja.shape[1])]
        lin = np.arange(-15.875, 16, 0.25)
        L = np.array([[color(*p).mean() for p in q] for q in ([(v, 15.875) for v in lin], [(v, -15.875) for v in lin], [(15.875, v) for v in lin], [(-15.875, v) for v in lin])])
        rayas = [sorted({round(float(lin[k])) for k in range(len(lin)) if q[k] < np.median(q) - 22}) for q in L]
        di(all(q == rayas[0] and q == [-v for v in q[::-1]] for q in rayas) and len(rayas[0]) > 0, f"PlacaF: las rayas cruzan las cuatro orillas en {rayas}")
        # tono igual en las dos orillas que se juntan, con cualquier giro
        S = np.stack([L, L[:, ::-1]]).reshape(8, -1)[:, np.abs(np.abs(lin) - 5.5) > 0.9]
        di(float(np.ptp(S, axis=0).max()) < 4, f"PlacaF: fuera de las rayas, las cuatro orillas llevan las mismas manchas, en espejo (diferencia mayor {np.ptp(S, axis=0).max():.0f} de 255)")
    # ── carbones: dónde va el fuego del juego
    for n, lista in BRASEROS_F.items():
        for cual, x, y, z, w, d in lista if n in Z else []:
            o, bajo, medio, alto = GI.carbon_medido(Z[n], x, y, z, w, d)
            di(abs(o - y) < 0.03 and bajo - y >= -0.3 and alto <= y + 0.8, f"{n}: brasero {cual} en ({x:g}, {y:g}, {z:g}): orilla {o:.2f}, carbones de {bajo:.2f} a {alto:.2f}, sin llama encima")
    # ── el tono de la piedra
    lo, hi = np.array([0x6E, 0x60, 0x78]), np.array([0x88, 0x7A, 0x94])
    luz = lambda c: float(np.dot(c, (0.299, 0.587, 0.114)))
    for n in ("MurallaF", "MurallaFB", "TorreF", "TorreFTramo", "Arcos", "ParapetoF", "PlacaF", "Ciudadela", "PuertaF"):
        if n in UV:
            c, h = color_medio(UV[n], hoja)
            if n in ("Ciudadela", "PuertaF"):                           # sólo lo que es piedra: morado grisáceo
                g = h[(h[:, 2] >= h[:, 1]) & (np.ptp(h, axis=1) < 42)]
                c = g.mean(0)
            di(luz(lo) - 6 <= luz(c) <= luz(hi) + 6, f"{n}: piedra promedio #{int(c[0]):02X}{int(c[1]):02X}{int(c[2]):02X} (luz {luz(c):.0f}; se pidió de {luz(lo):.0f} a {luz(hi):.0f}); más oscuro que #3A3046: {np.mean([luz(q) < luz((0x3A, 0x30, 0x46)) for q in h]) * 100:.0f} %")
    print("\nTODO BIEN" if not malos else f"\n{len(malos)} cosas MAL")
    return malos


if __name__ == "__main__":
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    if args and args[0] == "revisar":
        sys.exit(1 if comprobar_f("sal/Fortaleza_tmp/Fortaleza.glb" if "tmp" in args else "sal/Fortaleza.glb") else 0)
    solo = args[1].split(",") if len(args) > 1 and args[1] != "gasto" else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Fortaleza_tmp"
    ficha, M = hacer_f(carpeta, solo)
    if "gasto" in args:
        M.di_gasto()
    revisar_g(ficha)
    print(f"{time.time() - t0:.0f} s")
