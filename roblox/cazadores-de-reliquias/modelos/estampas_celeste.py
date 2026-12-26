# Estampas del fuego azul del Fénix de Ceniza: las mismas del fuego, con otros tonos. Sólo las que usan sus ataques.
from estampas_base import *
import estampas_fuego  # noqa: F401  (registra las del fuego)

ESCALAS["Celeste"] = [C(x) for x in "F2FFFF 9AF2FF 48D2FF 1C96FF 1450E0 1A2496 0A0D42".split()]
ESCALAS["HumoAzul"] = [C(x) for x in "A6BCDC 7388B4 4D5D8C 35416B 242C4E 181D37 0C0F20".split()]
CAMBIA = {"Fuego": "Celeste", "Humo": "HumoAzul"}


def _de(fn):
    def pinta(L, i, t):
        r = fn(L, i, t)
        L.nombres = [CAMBIA.get(x, x) for x in L.nombres]
        return r
    return pinta


for _suf in ("Estalla", "Brota", "Onda", "Huella", "Bocanada", "Queda"):
    _f = REG["EstFuego" + _suf]
    estampa("EstCeleste" + _suf, modo=_f["modo"], n=_f["n"], amplia=_f["amplia"], nota="fuego azul: " + _f["nota"])(_de(_f["fn"]))
