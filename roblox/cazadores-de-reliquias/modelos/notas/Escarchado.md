# Escarchado (escarchado.py)

Soldado antiguo que salió andando del hielo. A su derecha: armadura de bronce verdoso con orillas de latón, hombrera de tres launas, peto con recuadro,
escarcela, greba. A su izquierda y en toda la espalda: costra de hielo facetado; racimo de 4 cristales en el hombro izquierdo (el mayor llega a 7 studs),
brazo, pierna y pie izquierdos tragados por el hielo. Casco apuntado abierto, cara en sombra, dos ojos azul claro, barba de carámbanos más larga a la izquierda.
23 mallas · 3,642 triángulos · textura 256×256 · casco a 7.75 studs (el cristalito del casco llega a 8.0).

- **Arma** (`Arma`): mazo a dos manos, 53 cubitos del puño a la punta y 16 por detrás; mango de madera negra con cuatro vendas, contera y casquillo de bronce;
  témpano de 10×15×12 sujeto con dos zunchos **paralelos** (cruzados hacían una cruz en la cara del mazo), corazón de luz visible por los dos lados y la punta.
- **Cuelgan**: `Faldon` (hijo de `LowerTorso`, `dura` 90, tope 40: tela helada con cenefas, tres barras partidas y carámbanos en el ruedo) y
  `Capa` (hija de `UpperTorso`, sólo sobre el hombro derecho, rota en diagonal, `atras=True`).
- **Luz** `#6FC4FF` (una sola): `Head_luz` (ojos), `UpperTorso_luz` (grieta del pecho, vetas de la espalda y corazón de los cristales), `LowerTorso_luz` (hebilla),
  `LeftUpperArm_luz` (cristal del hombro), `Arma_luz`.
- **Polvo al caer**: hielo `#3E8CCB` y `#8FD0E8` con destello `#CFF4FA`; del lado derecho, bronce `#5E7358`.
- Cuidado con símbolos: sin barra de nariz ni penacho (el lomo de latón corre hacia la nuca, no baja a la frente); una sola correa en diagonal que se corta antes de
  tocar la grieta (juntas hacían una X); los galones del faldón son barras, no ángulos; la cicatriz/grieta es una línea quebrada con ramales cortos.
- Usa las ayudas de `lobo_cristal.py` (`Z`, `ZZ`, `pon`, `pinta`, `tono`, `cajas`, `cristal`): tienen que ir juntos.

Lo que no quedó como quería
- La mitad de hielo, vista justo desde su izquierda, es una masa azul con poco dibujo: las facetas se leen de frente y de tres cuartos, no de perfil.
- La grieta del pecho queda medio tapada por la barba; se ve bien por debajo de ella y cuando levanta la cabeza.
- Sólo lo probé con los movimientos del Esqueleto: con el mazo en reposo sobre el hombro, la cabeza del mazo roza el casco. Habrá que mirarlo otra vez con sus movimientos propios.
- La textura salió de 256×256 (cabe con holgura en lo pedido); el hielo podría llevar más vetas de luz si sobran mallas (quedan 5).
