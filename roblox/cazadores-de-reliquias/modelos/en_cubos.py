"""De qué tamaño van los cubos de cada pieza, cuáles se ponen a mano y qué ajustes lleva cada kit de efectos.

`facetas.Kit.exportar` pasa por aquí: se modela con caras (facetas.py), se convierte a cubos (cubitos.py) y lo que es puro filo o pura luz se pone
cubo por cubo (a_mano.py). Lo que no está en la tabla usa el tamaño de `regla`: los cubos se ven del mismo tamaño que los de jefes y mapa.
"""
import numpy as np

import a_mano
import cubitos

M = a_mano.PIEZAS
KITS = {
    "Hielo": dict(cubo={"RacimoA": .5, "RacimoB": .5, "RacimoC": .35, "FlorFuera": .9, "FlorCorazon": .75, "FlorDentro": .6, "Daga": .35, "Carambano": .35, "Nube": .75}),
    "Golpe": dict(a_mano={"Luna1": None, "Luna2": None, "Luna3": None, **{n: M[n] for n in M if n.startswith(("Luna", "Tajo", "Hoja", "Disco", "Giro", "Torbellino", "Gran"))}}),
    "PoderRayo": dict(a_mano={"RayoA": M["RayoA"], "RayoB": M["RayoB"], "Centella": M["Centella"], "RayoAFuera": None, "RayoBFuera": None, "CoronaRayo": None}),
    "PoderLuz": dict(a_mano={n: M[n] for n in ("SolAlba", "SolAlbaB", "FlechaRa", "PuntaLanza", "Taladro")}),
    "PoderCosmos": dict(a_mano={"AgujeroNegro": M["AgujeroNegro"]}),
    "PoderFuego": dict(cubo={"FlorFuegoB": .6}),
    "PoderRoca": dict(cubo={"FlorRoca": 1, "OlaRoca4": .9}, sueltos=3),
    "PoderSombra": dict(sueltos=5),
    "PoderFenix": dict(cubo={"FlorCelesteB": .6}, a_mano={"PlumaBrasa": lambda: a_mano.pluma(a_mano.PLUMA_FUEGO), "PlumaCeleste": lambda: a_mano.pluma(a_mano.PLUMA_CIELO), "FaroPaso": a_mano.faro}),
    "PoderMar": dict(cubo={"*": .75, "OlaBajaA": .5, "OlaBajaB": .5, "EstelaMar": .5, "ChorroMar": .5, "ChorroMarPunta": .5, "RemolinoMar": 1, "RemolinoMarB": .5,
                           "GotaMarA": .45, "GotaMarB": .3, "GotaMarC": .3, "EspumaMarA": .25, "EspumaMarB": .25, "EspinaMarA": .4, "EspinaMarB": .4, "EspinaMarC": .5,
                           "AnilloMar": .4, "CoronaMarB": .5}),
    "PoderJade": dict(a_mano={n: (lambda n=n: __import__("poder_jade").PIEZAS[n]()) for n in ("CristalJadeA", "CristalJadeB", "CristalJadeC", "NubeFuegoA", "NubeFuegoB", "NubeFuegoC", "GarraOla", "OlaNube", "PerlaAura", "ColumnaPerla", "PlumaJade", "OndaCampana", "EspiralA", "EspiralB")}),
    "PoderDivino": dict(a_mano={n: (lambda n=n: __import__("poder_divino").PIEZAS[n]()) for n in ("BloqueSello", "BloqueRoto", "RayoEngrane", "ColumnaSol", "CristalJadeDios", "ManoLuz", "PedazoMarmol")}),
}


def regla(copias):
    """El cubo según lo que mide la pieza de lado a lado."""
    P = np.concatenate([(p @ np.asarray(G, float).T) * s + np.asarray(e, float) for c, G, s, e in copias for p, *_ in c.caras])
    m = (P.max(0) - P.min(0)).max()
    return .25 if m < 3 else .35 if m < 6 else .5 if m < 20 else .75


def exportar(kit, carpeta):
    como = dict(KITS.get(kit.nombre, {}))
    suyo = como.pop("cubo", {})
    cubo = {n: suyo.get(n) or suyo.get("*") or regla(c) for n, c, *_ in kit.piezas}
    return cubitos.exportar(kit, carpeta, cubo=cubo, **como)
