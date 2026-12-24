# Centinela de piedra (`Centinela`, 6.8 studs)

Archivo: `centinela.py` → `sal/Centinela.glb/.json/_color.png`. 27 mallas, 5,376 triángulos, textura 256×256. `exportar`: sirve para el juego.
Fotos: `sal/Centinela_vistas.png`, `sal/Centinela_frente.png` (justo después del MACHAQUE, t = 2.77 de espera .6 + alerta + golpe), `sal/Centinela_mueve.jpg`.

**Idea**: estatua guerrera del templo, primito del Guardián. Se reconoce por las hombreras de zigurat (dos escalones) más altas que el cuello, el casco de bloque con cresta atravesada de oro y UN ojo turquesa en la rendija negra, y la losa-mandoble. En reposo descansa las dos manos en el mandoble clavado al frente, como estatua de guardia.

## Piezas
- Cuerpo (15 partes): cadera con cinturón y hebilla de oro; vientre de piedra oscura en hiladas; pecho de losa con panel hundido y símbolo (ojo cuadrado + barras de conteo) y greca en la espalda; gola y cuello oscuros.
- Hombreras = `UpperArm`. La derecha entera, con esquineros de oro; la **izquierda rota** (otro lienzo, volteado): le falta la esquina de arriba-afuera-frente y queda la roca al vivo en escalones.
- Antebrazo oscuro con codera clara (tapa el codo) y cruz turquesa en tres caras. Puño de mazo con dientes y un zuncho de oro.
- Piernas de pilar: muslo oscuro + capitel (tapa la rodilla), fuste con estrías, plinto con punteras de oro.
- `Arma`: mandoble de losa, 40 cubitos del puño a la punta (3 más que el de hoy), mango 12 por detrás (dos manos), filo de oro hacia −Y, cuatro símbolos turquesa por cada cara, pomo chato.

## Extras (se mueven solos)
| Pieza | Padre | Qué es | Cómo |
|---|---|---|---|
| `PiedraA` | UpperTorso | Trozo grande del hombro roto, con un esquinero de oro, luz por debajo y un hilo de dos cubitos de luz hacia el hombro | flota: sube 1.6, no gira |
| `PiedraB` | UpperTorso | Piedra oscura chica con dos chispas de luz | flota: sube 1.1, fase 2.4 |
| `Musgo` | UpperTorso | Manto de musgo en la espalda (9 mechones de largos distintos) | cuelga 15, tope 55°, dura 45, atras |
| `MusgoHombro` | RightUpperArm | Cuatro mechones que cuelgan del frente de la hombrera derecha | cuelga 10, tope 40°, dura 60 |

## Colores
- Luz: turquesa `#17F2D4` (ojo, pecho, antebrazos, mandoble, piedras). Un solo color de luz.
- Polvo al caer: piedra `#B3925F` con algo de piedra oscura `#463424`; chispas de oro `#F5BB2C` y turquesa `#17F2D4`.
- Materiales: los del taller, tal cual (`piedra`, `piedraOscura`, `oro`, `musgo`, `turquesa`).

## Lo que no quedó como quería
- La piedra es la arena tostada del taller (igual que el Guardián), no «gris verdosa»: preferí que sean de la misma familia a inventar otra piedra.
- En reposo y en la alerta los brazos y el mandoble tapan el símbolo del pecho y, vistos desde su derecha, parte de la cara (así es la postura de la animación; el ojo se ve bien desde el frente y desde su izquierda). Achaté el pomo para que estorbe menos.
- Es muy ancho y bajo (48 de ancho por 55 de alto): se lee como bloque pesado, pero las piernas se ven poco detrás de los puños.
- De lejos el oro y la piedra se parecen (los dos son cálidos); quité casi todas las bandas de oro para que no pareciera robot dorado.
- La hoja `_vistas` sale con mucho resplandor (el visor quema los cantos claros en modelos chicos); `_mueve` y `_frente` se parecen más a lo que se verá.
- Herramienta: `Lienzo.esquinero` del taller truena con `largo` < 11 (`r.integers(4, largo - 6)`); hice un esquinero chico (`oros`) dentro de mi archivo.
