# Saqueador — ladrón de tumbas (nivel 1, 6 studs)

Archivo: `saqueador.py` (sin argumentos genera `sal/Saqueador.glb/.json/_color.png`; con `fotos` también las tres fotos; `zoom` es la hoja de trabajo).
Presupuesto: **21 mallas, 4,846 triángulos, textura 256×256**. `exportar` dice «sirve para el juego».

Idea: un duende codicioso de capucha roja en punta. Sólo se le ven dos ojos amarillos (el derecho abierto y malo, el izquierdo entrecerrado, de tramposo) entre la visera de la capucha y la bufanda. Todo lo que trae es robado.

## Piezas que cuelgan
| Pieza | Padre | Qué es |
|---|---|---|
| `BufandaA` → `BufandaA2` | Head → BufandaA | La punta larga de la bufanda, en dos tramos, sale del nudo atrás a su izquierda; el tramo de abajo tiene rayas color arena y la orilla rota |
| `BufandaB` | Head | La punta corta, junto a la otra |

Cuelgan de la cabeza a propósito: cuando voltea a mirar, la bufanda lo sigue.

## Lo que va pegado (no se mueve aparte)
- **Head**: capucha honda con visera, punta que sube en escalones y cae hacia atrás con una moneda cosida; rollo de bufanda que tapa cuello y boca; amuleto de oro al frente; nudo de la bufanda.
- **UpperTorso**: camisa arena, chaleco de cuero abierto, dos correas cruzadas con hebilla grande de oro, manto de la capucha con orilla en picos; **hombrera de piedra** en su hombro izquierdo (trozo de estatua del templo: esquinero de oro, musgo y un símbolo turquesa que todavía brilla); **costal** de arpillera a la espalda, cargado a su derecha, con remiendos, monedas, una **copa** con rubíes y la **cabeza de un idolillo** de oro que asoma junto a la capucha (se ve desde el frente).
- **LowerTorso**: faja roja, cinturón con hebilla, bolsa de monedas, punta de la faja colgando y una daga a la espalda.
- Brazos: manga de camisa → guante enorme de cuero oscuro con puño ancho (la manga entra en el guante: al doblar el codo no se abre) → puño de tres dedos gordos con nudillos de oro.
- Piernas: bombacho arena inflado (tapa la rodilla) → bota vendada → babucha roja de punta enroscada con bolita de oro.
- **Arma**: cimitarra ancha de acero, curva, con dos mellas, óxido, ojo en la punta, guarda de oro con rubí y pomo en gancho. 39 cubitos del puño a la punta (hoy medía 30): se ve enorme a propósito.

## Colores
- Luz: ojos **#FFD23A**; símbolo de la hombrera y joya del ídolo **#17F2D4** (poquito, es el turquesa del templo).
- Polvo al caer: arena **#D6BB8B** con chispas de oro **#F5BB2C** (y algún trapo rojo **#BC2414**).
- Materiales: rojo quemado (capucha) #701C14, rojo vivo (bufanda y faja) #BC2414, arena #BFA273, cuero #72452A, guante #412D20, arpillera #716440, acero #8B99A6, oro del taller.

## Qué no quedó como quería
- Las correas cruzadas y el chaleco casi no se ven: en su guardia va encorvado y el antebrazo izquierdo le tapa el pecho; lo que luce es la hebilla.
- La capucha de frente parece gorro de punta (de mago) más que capucha caída; de lado sí se ve doblada. Lo dejé porque la silueta se reconoce de lejos.
- Hombrera y costal son del lienzo del pecho (no giran con el brazo): cuando alza mucho el brazo izquierdo, el brazo se mete un poco en la piedra.
- La hoja es de 2 cubitos de grueso: de canto casi desaparece (pasa con cualquier espada delgada).
- `L.esquinero` del taller truena con piezas chicas (`largo` menor que 11): hice el esquinero de la hombrera a mano en mi archivo.
