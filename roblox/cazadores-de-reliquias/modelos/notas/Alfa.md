# Alfa (alfa.py → `lobo_cristal.armar(True)`)

El mismo animal, viejo y enorme: pelaje casi negro, melena de capa gris hielo que le tapa los hombros, joroba, cabeza y hocico más anchos,
colmillos largos, patas más gruesas con manos grandes, cresta violeta despareja de 10 cristales (uno roto con su astilla, otro truncado en la grupa).
28 mallas (el tope) · 4,764 triángulos · textura 256×256 · lo más alto 7.0 studs a escala de lobo (cristal mayor y esquirla); coronilla 5.4, orejas 6.25. El juego lo agranda 1.6.

- **Piezas extra**: `Melena` (fija, hija de `UpperTorso`: pechera y capa sobre los hombros), `EsquirlaA` (hija de `UpperTorso`, gira alrededor del cristal mayor)
  y `EsquirlaB` (hija de `LowerTorso`, gira al revés sobre la grupa): las dos con `flota`.
- **Asimetrías**: `RightUpperArm` lleva tres placas de hielo (lienzo propio, no espejo); ojo izquierdo apagado (blanco) con cicatriz malva en una sola diagonal; oreja izquierda mordida.
- **Luz** `#B98CFF` (una sola): `Head_luz` (sólo el ojo derecho), `UpperTorso_luz`, `LowerTorso_luz`, `EsquirlaA_luz`, `EsquirlaB_luz`.
- **Polvo al caer**: pelaje `#20243A`, melena `#B0B9D4`, esquirlas `#8A52E0` con destello `#EFE2FF`; del hombro, hielo `#8FD0E8`.

Lo que no quedó como quería
- El ojo ciego y la cicatriz se ven de cerca, pero de lejos la cara es una mancha oscura: lo que lo distingue a distancia es melena + cresta violeta + tamaño.
- Al aullar, donde el cuello se separa de la capa fija se ve una franja oscura (el corte del lienzo); con el movimiento no molesta, en foto fija sí se nota.
- No le queda ni una malla libre: si se quiere otra pieza suelta hay que quitar una esquirla.
