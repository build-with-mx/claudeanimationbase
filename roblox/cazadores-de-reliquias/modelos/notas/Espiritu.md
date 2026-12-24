# Espíritu errante (`Espiritu`, 6.4 studs)

Archivo: `espiritu.py` → `sal/Espiritu.glb/.json/_color.png`. 28 mallas (el tope), 3,530 triángulos, textura 256×256. `exportar`: sirve para el juego.
Fotos: `sal/Espiritu_vistas.png`, `sal/Espiritu_frente.png` (en guardia, t = 0.6), `sal/Espiritu_mueve.jpg`.

**Idea**: armadura vacía que flota. Se reconoce por el penacho de fuego azul que le sale del yelmo roto, la hombrera de pico (sólo la derecha; la izquierda está rota y arde), los dos ojos de llama caídos (tristes) en la rendija negra y la espada de hielo larguísima. De la rodilla para abajo se deshace hasta quedar en dos flamas.

## Piezas
- Yelmo: copa escalonada con nervio de oro pálido, visera con franja negra y dos ojos de llama (centro casi blanco), pico en cuña; le falta un pedazo arriba-atrás a su izquierda y por ahí sale el penacho.
- Tronco: peto abollado con rombo de oro pálido, filo de oro arriba, remaches, una placa que falta (se ve el fuego de adentro); gola con el cuello hecho de llamas; cintura de malla oscura; faldar de launas con cinturón y hebilla.
- Brazos: hombreras de tres launas (`UpperArm`); el **antebrazo flota**: donde iría el codo sólo hay una flama, luego la boca acampanada del brazal y la aleta del codo. Guantelete con dedos en punta y nudillos de oro.
- Piernas: quijote y rodillera con jirones de tela (`UpperLeg`); greba rota, sólo el frente, con fuego dentro (`LowerLeg`); **el pie es pura llama** (`Foot` es sólo malla de luz).
- `Arma`: espada de cristal de hielo, 44 cubitos del puño a la punta, 3 de grueso, facetas al sesgo, vena de luz, cristales junto a la guarda; guarda de plata con puntas de oro pálido.

## Extras (se mueven solos)
| Pieza | Padre | Qué es | Cómo |
|---|---|---|---|
| `Capa1` | UpperTorso | Tramo de arriba de la capa: pliegues, dos broches de oro pálido, agujeros y un rombo bordado ya desteñido | cuelga 13, tope 50°, dura 60, atras |
| `Capa2` | Capa1 | Tramo de abajo: 13 jirones de largos distintos con las puntas deshilachadas | cuelga 19, tope 55°, dura 42, atras |
| `Faldon` | LowerTorso | Jirón de tela al frente, entre las piernas, con un herrete de oro pálido | cuelga 14, tope 50°, dura 50 |

## Colores
- Luz: llama `#6FD6FF` y su centro `#EAFBFF` (sólo en los ojos y el corazón del penacho). El orbe que lanza: `#6FD6FF` con núcleo `#EAFBFF`.
- Polvo al caer: plata azulada `#7088A9` y tela `#2A364C`, con brasas `#6FD6FF` que suben (se apaga la llama y cae la armadura vacía).
- Materiales propios: `plata` (#161D2E…#F6FBFF), `acero` (lo oscuro de adentro), `oroPalido` (#C6AE5F), `tela` (gris azul #2A364C), `hielo` (#72C0E8).

## Lo que no quedó como quería
- Quedó más rechoncho que «elegante»: cabeza y guanteletes grandes sobre piernas cortas. Triste sí se ve (los ojos); esbelto, no.
- 28 mallas: está justo en el tope. Si hay que bajar, lo primero que quitaría es `Faldon` o el fuego de las grebas (2 mallas).
- 3,530 triángulos, debajo de la meta de 4,000: es ligero, pero el peto y la capa aguantarían más detalle.
- Los pies son sólo luz (sin malla con textura): `RightFoot`/`LeftFoot` existen y llegan al piso, pero si el juego espera color o sombra ahí, no los hay.
- El hueco del codo es a propósito (ahí va la flama); al doblar mucho el brazo se nota que el antebrazo no toca al brazo.
- Las llamas son cubos de luz quietos; en el juego les vendrían bien unas partículas cuadradas encima.
- La capa mide 1 cubito de grueso y de frente casi no se ve (sólo los jirones a los lados cuando se mueve).
- El pico de la visera, muy de cerca, puede parecer hocico.
