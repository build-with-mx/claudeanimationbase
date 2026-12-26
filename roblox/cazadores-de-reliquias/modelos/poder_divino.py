"""Piezas de ataque del Dios Olvidado, puestas cubo por cubo: el kit `PoderDivino`.

Uso: python poder_divino.py            arma el kit en sal/ y cuenta triángulos
     python poder_divino.py solo A,B   sólo arma esas piezas en un kit de prueba (sal/PoderDivino_prueba.*)

Medidas en studs, cubos de 0.5, frente −Z. Las piezas de piso nacen en y = 0, centradas en X y Z; los rayos van centrados en su eje y se encadenan en Z.
Las luces van en grises marcados (1 casi blanco, 0.75 claro, 0.5 el color vivo, 0.25 hondo): el juego las pinta de sol de día y de violeta en el eclipse.
Lo de textura (arenisca, mármol, jade y oro) va en tonos claros casi neutros.
Ningún dibujo lleva cruces ni signos de «+»: las grecas son líneas en escalón y las estrellas, rombos y cuadros.
"""
import sys
from pathlib import Path

import numpy as np

from a_mano import Monton

SAL = Path(__file__).resolve().parent / "sal"
MARMOL = ("#5F5B5C", "#7A7573", "#938E89", "#ABA69E", "#C2BDB3", "#D8D4CA", "#ECE9E1")        # mármol gris cálido, de sombra a canto
ARENA = ("#5E5646", "#7A705C", "#948A74", "#ADA38C", "#C4BBA4", "#D9D2BD", "#ECE7D6")         # arenisca: un pelo más amarilla
JADE = ("#1C2623", "#27332E", "#33443C", "#42574C", "#566E61", "#74897C", "#9DB0A4")          # jade oscuro, poco color
ORO = ("#6A5422", "#8A6E2C", "#A88A3A", "#C2A44E", "#D8BE6C", "#EAD694", "#F7EBC2")           # oro viejo, apagado
PIZARRA = ("#10172C", "#1A2442", "#26345A", "#354772", "#485C8E", "#6278AC", "#889CCA")       # la piedra azul noche de su plaza
ORO_VIVO = ("#5E3A0E", "#875518", "#B07622", "#D3982F", "#ECBA48", "#FBD878", "#FFF0BA")      # el oro de su corona


def _pon(M, cel, v):
    """Luz que no apaga a una más clara que ya esté (ni tapa un cubo de textura)."""
    cel = tuple(int(i) for i in cel)
    a = M.c.get(cel, 0)
    if not isinstance(a, tuple):
        M.c[cel] = max(a, v)


def _caja(M, x0, y0, z0, x1, y1, z1, v):
    """Caja de cubos [x0, x1) × [y0, y1) × [z0, z1): `v` es una luz (número), una textura (tono, paleta) o una función (x, y, z) -> eso."""
    for x in range(x0, x1):
        for y in range(y0, y1):
            for z in range(z0, z1):
                q = v(x, y, z) if callable(v) else v
                if q is None:
                    M.c.pop((x, y, z), None)
                elif isinstance(q, tuple):
                    M.c[(x, y, z)] = q
                else:
                    _pon(M, (x, y, z), q)


def _h(*a):
    """Azar fijo 0..1 por celda."""
    n = 0
    for i, v in enumerate(a):
        n = (n * 73856093 + int(v) * (19349663 + i * 83492791) + 12345) % 4294967296
    n = ((n ^ (n >> 13)) * 1274126177) % 4294967296
    return ((n ^ (n >> 16)) % 4096) / 4096.0


# ------------------------------------------------------------------ bloques del sello
def _greca(u, v, ancho):
    """Línea en escalón (onda cuadrada de 4 de alto, paso de 4) a lo ancho de una cara: v cuenta desde abajo de la franja (0…3)."""
    if not 1 <= u < ancho - 1 or not 0 <= v <= 3:
        return False
    k = (u - 1) % 4
    return (v == 3 and k in (0, 1)) or (v == 0 and k in (2, 3)) or k in (1, 3) and 0 < v < 3 or (k == 1 and v == 3) or (k == 3 and v == 0)


def bloque_sello():
    """Bloque entero (8 × 8 × 8): zócalo y cornisa de mármol con cantoneras de oro, cuerpo de sillares azul noche metido medio stud con postes
    de oro en las esquinas, y la greca de luz entre dos listones de oro en las cuatro caras."""
    M = Monton(0.5)
    def piel(x, y, z):
        ax, az = abs(x + 0.5), abs(z + 0.5)
        if y < 2 or y >= 14:
            canto = (y in (1, 15)) * 0.8 - (y in (0, 14)) * 0.6
            if ax > 5 and az > 5:                                      # cantonera
                return (3.4 + canto + (_h(x, y, z) - 0.5) * 0.8, ORO_VIVO)
            return (3.0 + canto + (_h(x // 4, y, z // 4) - 0.5) * 1.6 - (1.3 if (x % 4 == 0 or z % 4 == 0) and max(ax, az) > 7 else 0), MARMOL)
        if ax > 6 and az > 6:                                          # poste de la esquina
            return (3.6 + (_h(x, y // 2, z) - 0.5) * 1.2 - (1.4 if y % 4 == 0 else 0), ORO_VIVO)
        if y in (4, 11):                                               # los listones que encierran la greca
            return (3.8 + (_h(x, y, z) - 0.5) * 1.0, ORO_VIVO)
        if 5 <= y <= 10:
            return (0.9 + (_h(x // 2, y // 2, z // 2) - 0.5) * 0.8, PIZARRA)      # el fondo de la greca, hondo
        f = (y - 2) // 2
        junta = ((x if az > ax else z) + 8 + (f % 2) * 2) % 5 == 0
        return (3.3 + (_h(x // 3, f, z // 3) - 0.5) * 1.6 - (1.6 if junta else 0) + (0.7 if y % 2 else -0.3), PIZARRA)
    _caja(M, -8, 0, -8, 8, 2, 8, piel)
    _caja(M, -7, 2, -7, 7, 14, 7, piel)
    _caja(M, -8, 14, -8, 8, 16, 8, piel)
    luz = []
    for u in range(14):
        for v in range(4):
            if _greca(u, v, 14):
                luz += [(u - 7, 6 + v, -7), (u - 7, 6 + v, 6), (-7, 6 + v, u - 7), (6, 6 + v, u - 7)]
    for a in range(-4, 4):                                          # el cuadro del sol en la tapa: un marco y su centro
        for b in range(-4, 4):
            m = max(abs(a + 0.5), abs(b + 0.5))
            if m > 3 or m < 2:
                luz.append((a, 15, b))
    M.raya(luz, 0.75)
    return [M]


def bloque_roto():
    """Lo que queda del bloque (8 × 3 × 8): la base de mármol partida en gajos, cascajo azul noche encima con pedazos de oro y restos de la greca
    todavía encendidos."""
    M = Monton(0.5)
    luz = []
    for x in range(-8, 8):
        for z in range(-8, 8):
            gx, gz = (x + 8) // 4, (z + 8) // 4
            r = _h(gx, gz, 5)
            if (gx, gz) in ((0, 3), (3, 0)) or (r < 0.12 and (gx, gz) not in ((1, 1), (2, 2))):
                continue                                           # gajos que ya no están
            if (x + 8) % 4 == 3 and _h(gx, gz, 9) < 0.5 or (z + 8) % 4 == 3 and _h(gx, gz, 11) < 0.5:
                continue                                           # las grietas entre gajos
            alto = 1 + int(r * 2.2) + (1 if _h(x // 2, z // 2, 3) > 0.62 else 0) + (2 if (gx, gz) in ((1, 2), (2, 1)) and _h(x // 2, z // 2, 8) > 0.35 else 0)
            alto = min(alto, 6)
            for y in range(alto):
                if y < 2:
                    M.c[(x, y, z)] = (2.8 + (y == 1) * 0.9 + (r - 0.5) * 2.0, MARMOL)
                elif _h(x // 2, z // 2, 31) > 0.8:
                    M.c[(x, y, z)] = (3.4 + (y == alto - 1) * 0.9, ORO_VIVO)
                else:
                    M.c[(x, y, z)] = (3.0 + (y == alto - 1) * 1.0 + (_h(x // 2, y, z // 2) - 0.5) * 1.6, PIZARRA)
            if alto >= 4 and _h(x, z, 21) > 0.55:
                luz.append((x, alto - 1, z))
            elif alto <= 2 and (x + z) % 5 == 0 and _h(x, z, 4) > 0.4:
                luz.append((x, alto - 1, z))
    M.raya(luz, 0.75)
    return [M]


def pedazo_marmol():
    """Cascajo (2 × 2 × 2): un trozo de mármol de esquinas mordidas, con una cara todavía labrada."""
    M = Monton(0.5)
    for x in range(-2, 2):
        for y in range(4):
            for z in range(-2, 2):
                if (x, y, z) in ((-2, 3, -2), (1, 3, 1), (1, 0, -2), (-2, 3, 1), (1, 3, -2), (-2, 0, 1), (1, 2, 1), (-2, 2, -2)):
                    continue
                M.c[(x, y, z)] = (1.6 + y * 0.8 + (_h(x, y, z) - 0.5) * 1.8 - (1.2 if y == 1 and (x + z) % 2 == 0 else 0), MARMOL)
    return [M]


# ------------------------------------------------------------------ rayos y columnas


def rayo_engrane():
    """Tramo de rayo (3 × 3 × 8): barra cuadrada blanca con dientes de engrane a los cuatro lados, cada 2 studs; se encadena en Z."""
    M = Monton(0.5)
    _caja(M, -2, -2, -8, 2, 2, 8, 1.0)
    for z in range(-8, 8):
        if (z + 8) % 4 < 2:
            for a in (-1, 0):
                for (x, y) in ((-3, a), (2, a), (a, -3), (a, 2)):
                    _pon(M, (x, y, z), 0.5)
    return [M]


def columna_sol():
    """Columna de luz (6 × 16 × 6): cuadrada y hueca, de postes blancos en las esquinas y paredes del color vivo que se abren en almenas al subir;
    abajo, un marco ancho que salpica en escalones."""
    M = Monton(0.5)
    for y in range(32):
        for a in range(-4, 4):
            for (x, z) in ((a, -4), (a, 3), (-4, a), (3, a)):
                esquina = abs(x + 0.5) > 3 and abs(z + 0.5) > 3
                if esquina:
                    _pon(M, (x, y, z), 1.0 if y < 30 else 0.5)
                    continue
                lado = a + 4
                if (y < 12 and not (lado in (2, 5) and y % 6 >= 2)) or (12 <= y < 22 and (lado + y // 4) % 2 == 0) or (y < 28 and lado in (3, 4) and y % 4 < 2):
                    _pon(M, (x, y, z), 0.5 if y < 16 else 0.25)
    for a in range(-6, 6):                                           # el marco de abajo y lo que salpica
        for (x, z) in ((a, -6), (a, 5), (-6, a), (5, a)):
            m = min(abs(a + 0.5), 5.5)
            alto = 1 + (2 if m > 4 else 0) + (1 if int(m) % 2 == 0 else 0)
            for y in range(alto):
                _pon(M, (x, y, z), 0.5 if y == 0 else 0.25)
    for a in range(-5, 5):
        for (x, z) in ((a, -5), (a, 4), (-5, a), (4, a)):
            _pon(M, (x, 0, z), 1.0)
    return [M]


# ------------------------------------------------------------------ cristal y mano
def cristal_jade_dios():
    """Cristal del Dios (7 × 13 × 7): tres prismas de jade oscuro con venas de luz, sobre una garra de oro de cuatro uñas."""
    M = Monton(0.5)
    luz = []
    def prisma(bx, bz, w, y0, h, dx, veta):
        for i in range(h):
            y = y0 + i
            falta = h - 1 - i
            wy = min(w, 1 + falta)
            x0, z0 = int(round(bx + dx * i - wy / 2)), int(round(bz - wy / 2))
            for x in range(x0, x0 + wy):
                for z in range(z0, z0 + wy):
                    t = 2.2 + (1.4 if x == x0 else 0) + (0.8 if z == z0 else 0) - (1.2 if x == x0 + wy - 1 and wy > 1 else 0) - (0.7 if i % 6 == 5 else 0)
                    if falta < w:
                        t = 4.6 + (falta < 2) * 1.0
                    M.c[(x, y, z)] = (float(np.clip(t, 0, 6)), JADE)
            if veta and falta > w and wy > 2:
                u = x0 + 1 + (0, 0, 1, 2, 2, 3, 3, 2, 1, 1)[i % 10] % (wy - 2)
                luz.append((u, y, z0))
                luz.append((x0, y, z0 + 1 + (1, 1, 2, 2, 3, 3, 2, 1, 0, 0)[i % 10] % (wy - 2)))
                if i % 10 in (2, 7):                                  # ramas de la vena
                    luz.append((min(u + 1, x0 + wy - 1), y, z0))
    prisma(-3.6, 1.5, 4, 2, 16, -0.08, True)
    prisma(4.0, 1.0, 4, 2, 13, 0.1, True)
    prisma(0.0, 0.0, 6, 2, 24, 0.0, True)
    def oro(x, y, z):
        return (2.6 + y * 0.6 + (_h(x, y, z) - 0.5) * 1.2 + (1.0 if (x + z) % 3 == 0 else 0), ORO)
    for x in range(-6, 6):                                            # el aro de la garra
        for z in range(-6, 6):
            if max(abs(x + 0.5), abs(z + 0.5)) > 3:
                for y in (0, 1):
                    if y == 0 or max(abs(x + 0.5), abs(z + 0.5)) < 5:
                        M.c[(x, y, z)] = oro(x, y, z)
    for sx in (-1, 1):                                                # cuatro uñas: suben por las esquinas y se doblan hacia el cristal
        for sz in (-1, 1):
            for (d, y0, y1) in ((7, 0, 5), (6, 4, 8), (5, 7, 10)):
                x0 = d - 2 if sx > 0 else -d
                z0 = d - 2 if sz > 0 else -d
                for x in range(x0, x0 + 2):
                    for z in range(z0, z0 + 2):
                        for y in range(y0, y1):
                            M.c[(x, y, z)] = oro(x, y + 2, z)
    M.raya([c for c in luz if c in M.c], 0.75)
    return [M]


def mano_luz():
    """Mano de luz (9 × 12 × 4): palma abierta hacia −Z, cuatro dedos de distinto alto y el pulgar a un lado; orilla del color vivo, corazón blanco y,
    en la palma, el sello: un cuadro hondo con su centro blanco."""
    M = Monton(0.5)
    hay = set()
    for x in range(-3, 3):                                            # muñeca
        for y in range(0, 4):
            hay.add((x, y))
    for x in range(-7, 5):                                            # palma
        for y in range(4, 13):
            if not ((x in (-7, 4)) and y == 4):
                hay.add((x, y))
    for (x0, alto) in ((-7, 8), (-4, 10), (-1, 11), (2, 9)):          # dedos: 2 de ancho con hueco de 1 (el último, pegado a la orilla)
        for x in range(x0, x0 + (3 if x0 == 2 else 2)):
            for y in range(13, 13 + alto):
                if not (x0 == 2 and x == 4 and y >= 13 + alto - 1):
                    hay.add((x, y))
    for (x0, x1, y0, y1) in ((5, 7, 5, 10), (6, 9, 8, 13), (7, 9, 13, 16)):       # pulgar, hacia afuera en escalones
        for x in range(x0, x1):
            for y in range(y0, y1):
                hay.add((x, y))
    for (x, y) in hay:
        borde = any((x + a, y + b) not in hay for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        dedo = y >= 13 or x >= 5
        sello = max(abs(x + 1.5), abs(y - 8.5))
        v = 0.5 if borde else 1.0
        for z in (range(-1, 1) if (dedo or y < 4) else range(-2, 2) if not borde else range(-1, 1)):
            _pon(M, (x, y, z), v)
        if not dedo and y >= 4:
            if 2 < sello < 3.6:
                M.c[(x, y, -2)] = M.c[(x, y, 1)] = 0.25
    return [M]


PIEZAS = {
    "BloqueSello": bloque_sello, "BloqueRoto": bloque_roto, "RayoEngrane": rayo_engrane, "ColumnaSol": columna_sol, "CristalJadeDios": cristal_jade_dios,
    "ManoLuz": mano_luz, "PedazoMarmol": pedazo_marmol,
}
TOPES = dict(BloqueSello=2500, BloqueRoto=2500, RayoEngrane=900, ColumnaSol=2500, CristalJadeDios=2500, ManoLuz=2500, PedazoMarmol=900)


def resumen(ficha):
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3, mallas=0))
        a["tri"] += z["triangulos"]
        a["mallas"] += 1
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    mal = []
    for n, a in t.items():
        pasa = a["tri"] > TOPES.get(n, 2500)
        mal += [n] if pasa else []
        print(f"  {n:16s} {a['tri']:5d} tri {a['mallas']} mallas  " + " × ".join(f"{h - l:5.2f}" for l, h in zip(a["lo"], a["hi"]))
              + "   x %.2f…%.2f  y %.2f…%.2f  z %.2f…%.2f" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]) + ("   ¡PASA!" if pasa else ""))
    print(f"  total {ficha['triangulos']} triángulos (tope 22000), {len(ficha['piezas'])} mallas (tope 40) | fuera de tope: {mal or 'ninguna'}")
    return t


def dios_kit():
    """Arma el kit completo en sal/PoderDivino.glb/.json/_color.png (las piezas las pone `en_cubos.KITS["PoderDivino"]`)."""
    from facetas import Kit
    k = Kit("PoderDivino")
    resumen(k.exportar(SAL))
    return k


def prueba(nombres):
    import cubitos
    from facetas import Kit
    resumen(cubitos.exportar(Kit("PoderDivino_prueba"), SAL, a_mano={n: PIEZAS[n] for n in nombres}))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "solo":
        prueba(sys.argv[2].split(","))
    else:
        dios_kit()
