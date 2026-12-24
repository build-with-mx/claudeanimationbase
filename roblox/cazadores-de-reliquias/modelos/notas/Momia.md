# Momia — Momia guardiana (nivel 8, 6.6 studs)

Bruto encorvado de vendas color hueso. **La idea:** media máscara funeraria de oro y lapislázuli rota en diagonal; por lo roto asoman un ojo verde y los dientes. Encima, la mitad que queda del nemes de franjas (se ve muchísimo desde la cámara del juego), y abajo unas manazas de garras negras.

- Archivo: `momia.py` (sin argumentos) → `sal/Momia.glb/.json/_color.png`. 24 mallas (19 piezas + 5 de luz), 3,818 triángulos, textura 256×256.
- Materiales (familia del Faraón): `venda` / `vendaVieja` / `vendaSucia` (tres tonos de lino), `oro`, `lapis`, `seco` (carne negra), `garra`; acentos mínimos de `turquesaOpaca` y `cornalina` en el collar y la hebilla.
- **Luz:** verde maldito `#4DFF5A` (ojo, rendija de la máscara, corazón del escarabajo, boquete de las costillas, hombro izquierdo rajado, tibia izquierda) y lima `#B6FF3C` (sólo la pupila).
- **Polvo al caer:** lino `#C2B79B` con algo de `#8B7645`, y chispas `#4DFF5A`.
- Esqueleto: los puntos de la tabla; sólo el cuello se adelantó 2 cubitos (z = −2) porque la cabeza va echada al frente.

## Piezas que se mueven solas (todas cuelgan)
| Pieza | Padre | Qué es |
|---|---|---|
| `VendaNuca` | UpperTorso | Venda larga (24 cubitos) que baja de la nuca por encima de la joroba; `atras=True`. |
| `VendaBrazoD` | RightLowerArm | Cabo de venda que cuelga detrás del codo derecho (14). |
| `VendaBrazoI` | LeftLowerArm | Lo mismo en el izquierdo, más larga y más amarilla (18). |
| `VendaCadera` | LowerTorso | Jirón que cuelga de la cadera izquierda, bajo el cinturón (15). |

Fijas en su parte: caída del nemes sobre el hombro derecho, venda de la sien y nudo de la nuca (Head); collar ancho, escarabajo, contrapeso del collar y espinazo a la vista (UpperTorso); cinturón, hebilla y delantal real (LowerTorso); pedazo de collar sobre el hombro derecho (RightUpperArm); brazaletes (el izquierdo roto).

Asimetrías: máscara y nemes sólo de SU derecha, collar roto del lado izquierdo, hombrera de oro sólo a la derecha, hombro y espinilla izquierdos rajados, brazalete izquierdo a la mitad.

## Fotos
`sal/Momia_vistas.png`, `sal/Momia_mueve.jpg` (`python mueve.py Momia`) y `sal/Momia_frente.png`: cuadro t = 1.9 s de `escena([("Momia",0,0,[("espera",1.2),("anda",1.2,13),("hace","golpe",.6)])])`, con `dibujar(E, [k], (-30, 9), (1000, 1000), carpeta)` (igual que `hoja`, pero sin el letrero del tiempo).

## Lo que no quedó como quería
- El collar, el escarabajo y el boquete de las costillas casi no se ven en la guardia: la cabeza encorvada los tapa. Lucen en la alerta y al alzar los brazos.
- Las manos son bloques con peines de garras: se leen bien de lejos, de cerca son toscas. Las garras salen gris azulado con la luz del visor (son negras con filo claro para que no se pierdan).
- El brazo ya está en el largo máximo que se anima bien (1.80); lo «larguísimo» lo dan las manos, que cuelgan hasta debajo de la rodilla.
- La venda de la nuca cuelga de la joroba (pecho) y no de la cabeza, para que no atraviese la joroba.
- 3,818 triángulos: queda un poco debajo de la meta (4,000–7,000); preferí no meter relieve que a 80 pixeles no se ve.
