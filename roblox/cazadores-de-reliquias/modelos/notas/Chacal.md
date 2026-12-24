# Chacal — sacerdote chacal (nivel 10, 7 studs)

Archivo: `chacal.py` (`python chacal.py` genera el modelo; `python chacal.py fotos` además las tres fotos).
3,480 triángulos · 24 mallas (con las `_luz`) · textura 256×128 · una sola luz.

**Idea:** estatua viva de obsidiana con cabeza de chacal. Se reconoce por las dos orejas altísimas forradas de oro (llegan a 8.5 studs), el hocico largo con colmillos y fuego verde en la boca, los ojos verdes rasgados bajo el ceño y el disco solar partido del báculo.
Familia del Faraón: oro, lapislázuli, lino y la misma luz verde; el costado izquierdo del pecho está rajado y deja salir la luz, como la mejilla del Faraón.

## Piezas extra (además de las 15 del esqueleto y el `Arma`)
| Pieza | Padre | Qué es | Cómo se mueve |
|---|---|---|---|
| `Cola` | LowerTorso | primer tramo de la cola, sale hacia atrás de una argolla de oro | cuelga (tope 45°, dura 75, no se mete al cuerpo) |
| `ColaPunta` | Cola | mechón con aro de oro y lapis y punta clara | cuelga de la cola (tope 55°, dura 45) |
| `Panel` | LowerTorso | panel frontal del faldellín: oro y lapislázuli con una gota de cornalina | cuelga de la hebilla (tope 40°, dura 70) |
| `Esquirla` | Arma | cuatro pedazos del disco (dos de oro, dos de luz) frente a sus dos caras | flota: gira sobre el eje X del disco (1.6 rad/s) y sube/baja 0.6 cubitos |

Lo que va pegado a su parte: tocado, diadema con gema, arete y orejas (Head); collar, pectoral con ojo de luz, contrapeso de la espalda y la rajadura verde (UpperTorso); cinturón, hebilla y arranque del faldellín (LowerTorso); medio faldellín en cada muslo (se abre al caminar); hombrera de oro sólo en el hombro derecho y vendas de lino sólo en el brazo izquierdo; oreja izquierda mordida.

Báculo: 42 cubitos del puño a la punta y 25 por atrás, 4 de grueso en X. El disco (15 de diámetro) va en −Z, abrazado por dos cuernos de oro; la mitad de arriba está corrida un cubito y por la rajadura en zigzag sale la luz. Empuñaduras de lino en el puño y a 8–13 cubitos por atrás (segunda mano). Contera de lapis con horquilla.

## Colores
- Luz: **#4DFF5A** (ojos, boca, pectoral, rajadura del pecho, disco y esquirlas).
- Polvo al caer: obsidiana **#2B3148** y oro **#E8A51C**; chispas de la luz #4DFF5A.
- Materiales: obsidiana #141824 (filos #3D4562), oro #E8A51C, lapislázuli #1B3FA0, lino #C6B998; acentos chicos de turquesa #288A86 y cornalina #B32C15.

## Lo que no quedó como quería
- Quedó por debajo de la meta de triángulos (3,480 de 4,000–7,000): es barato, pero todavía aguanta más relieve en pecho, espalda y faldellín, que hoy son sobre todo pintura.
- «Alto y delgado» sólo a medias: con la cabeza, las manos y los brazaletes grandes que pide la guía se ve más fornido que esbelto. Las piernas del esqueleto son cortas (cadera a 22 de 56).
- Las patas no son de perro de verdad (el esqueleto es de pierna recta): sólo lo sugieren el corvejón, la canilla flaca y la garra larga de tres dedos.
- El faldellín va partido en dos mitades pegadas a los muslos: por detrás se abre al dar el paso y se ve el hueco oscuro (la cola lo tapa en parte). Por delante lo cubre el panel.
- El collar es rígido: cuando sube mucho los brazos (alerta, estampa) el hombro lo atraviesa un poco.
- Las orejas se quedaron en 68 cubitos para que `exportar` no avise; podrían ser aún más altas.
- En el visor la obsidiana de manos y patas se ve gris azulada con la luz fuerte; en un cuarto oscuro del juego puede perderse el cuerpo negro y quedar sólo oro y verde.
- `Esquirla` cuelga de `Arma`, que no es parte del esqueleto: en `mueve.py` funciona; hay que confirmar que el juego acepta extras cuyo padre es el arma.
- `sal/Chacal_frente.png` es un cuadro de su guardia (t = 2.0 s) hecho con `mueve.hoja`, por eso lleva la marca «2.00» en la esquina.
