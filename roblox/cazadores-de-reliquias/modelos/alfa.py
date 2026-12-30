"""Alfa de la manada (Tipo `Alfa`, 5.8 studs a escala de lobo; el juego lo agranda 1.6): el mismo animal de lobo_cristal.py, viejo y enorme.
Sale de `armar(alfa=True)`: melena de capa gris hielo, joroba, cabeza ancha, colmillos largos, cresta violeta despareja con un cristal roto,
placas de hielo en el hombro derecho, cicatriz sobre el ojo izquierdo (apagado), oreja izquierda mordida y dos esquirlas que flotan sobre el lomo."""
from lobo_cristal import *

if __name__ == "__main__":
    import sys
    F = armar(True)
    f = F.exportar("sal")
    print(F.nombre, f["triangulos"], "triángulos,", len(f["piezas"]), "mallas, textura", F.W, "×", F.H)
    if "fotos" in sys.argv:
        fotos(F.nombre)
