# Brujo — Brujo de brasas (nivel 17, 7 studs)

Hechicero del Señor de la Guerra. **La idea:** una capucha picuda enorme que se dobla hacia atrás, con diadema de hierro y dos cuernos de bloque (el izquierdo roto); adentro no hay cara, sólo negrura con dos ojos de brasa y una boca dentada que arde. Mangas de campana de las que salen manos de hueso negro con garras incandescentes, y tres carbones que le dan vueltas.

- Archivo: `brujo.py` (sin argumentos) → `sal/Brujo.glb/.json/_color.png`. 28 mallas (21 piezas + 7 de luz: justo en el tope), 3,884 triángulos, textura 256×256. La punta de la capucha llega a 8.25 studs.
- Materiales (familia del Señor de la Guerra): `tunica` (morado casi negro), `hierro`, `oroViejo` (galones, broche, rombo y picos del jefe), `laca` (estola, grimorio, jirón), `hueso` (calaveras), `carbon` (manos, piernas, piedra de los carbones), `negro` (el hueco) y `quemado` (tela comida por el fuego: carbón → rojo → naranja, pintado, sin luz).
- **Luz:** brasa `#FF6A12` (boca, garras, carbones 1 y 3) y llama `#FFB02E` (ojos, carbón 2).
- **Polvo al caer:** ceniza morada `#2C2349` con hollín `#1E1818`, y chispas `#FF6A12` / `#FFB02E`.
- Esqueleto: los puntos de la tabla (el cuello 1 cubito al frente).

## Piezas que se mueven solas
| Pieza | Padre | Cómo | Qué es |
|---|---|---|---|
| `PanoD`, `PanoI` | Right/LeftUpperLeg | cuelga | Los dos paños del frente (un lienzo, en espejo). Cuelgan de cada muslo: de frente tapan las piernas y al andar se abren con el paso. Juntos forman una estola roja con galón de oro viejo. Orilla quemada. |
| `PanoAtras` | LowerTorso | cuelga, `atras=True` | Paño trasero con el rombo de oro viejo del jefe y la orilla quemada. |
| `Brasa1` | LowerTorso | flota (gira 1.9, radio 21, altura del pecho) | Carbón: piedra negra reventada, al rojo por dentro, con dos chispas de cola. |
| `Brasa2` | LowerTorso | flota (gira 1.4, radio 23, altura de la cadera) | Igual, de llama amarilla. |
| `Brasa3` | Head | flota (gira −2.3, radio 17) | Ronda el pico de la capucha, al revés que las otras. |

Fijas en su parte: diadema, cuernos, remiendo y los dos picos de oro viejo en la espalda de la capucha (Head); esclavina de orilla quemada, broche, collar de tres calaveras, cadenas y el **grimorio encadenado a la espalda** con su runa (UpperTorso); cinturón de hierro, hebilla con brasa, faldilla y jirón rojo (LowerTorso); galones de las mangas; grebas con púa en la rodilla y botas de punta enroscada.

Asimetrías: cuerno izquierdo roto, manga izquierda más comida por el fuego, jirón rojo sólo a la derecha, roturas de la capucha de un lado.

## Fotos
`sal/Brujo_vistas.png`, `sal/Brujo_mueve.jpg` (`python mueve.py Brujo`) y `sal/Brujo_frente.png`: cuadro t = 3.6 s (lanzando con las palmas) de `escena([("Brujo",0,0,[("espera",1.2),("anda",1.2,7),("anda",1.0,14),("hace","orbes",.6),("hace","suelo",1.0,1.9)])])`, con `dibujar(E, [k], (-28, 8), (1000, 1000), carpeta)`.

## Lo que no quedó como quería
- **28 mallas, sin holgura.** Para que cupieran los carbones con costra (2 mallas cada uno) las orillas quemadas de faldón, mangas y esclavina van pintadas y NO alumbran; sólo alumbran ojos, boca, garras y carbones. Si el juego pinta una chispa o una luz en la orilla del faldón, mejor.
- El libro va en la espalda y no en el cinturón (en la cadera chocaba con las mangas y con los paños). No hay incensario.
- Los carbones a veces pasan por delante del pecho o de la capucha y tapan las calaveras un instante.
- En la guardia, de lejos, mangas + manos + faldón se amontonan y la parte baja se lee como una mancha oscura con puntas naranjas; lo que identifica es la capucha con la cara.
- Los paños del frente cuelgan de los muslos: al dar zancadas largas se meten un poco en la faldilla fija de la cadera.
- Las «grietas al rojo» quedaron en roturas quemadas chicas (capucha y paños); no hay grietas grandes que alumbren.
