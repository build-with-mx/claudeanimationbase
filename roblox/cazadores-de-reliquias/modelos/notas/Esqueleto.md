# Esqueleto de guerra — soldado muerto del Señor de la Guerra (nivel 15, 7 studs)

Archivo: `esqueleto.py` (sin argumentos genera `sal/Esqueleto.glb/.json/_color.png`; con `fotos` también las tres fotos; `zoom` es la hoja de trabajo).
Presupuesto: **27 mallas (de 28), 6,080 triángulos, textura 256×256**. `exportar` dice «sirve para el juego».

Idea: calavera enorme que sonríe con dientes cuadrados (uno de oro, le falta otro) y brasas en las cuencas; el pecho abierto deja ver el corazón de brasa. De la familia del jefe: mismo hierro negro, obsidiana morada, oro viejo, rojo sangre y los galones en flecha del estandarte.

## Piezas que cuelgan
| Pieza | Padre | Qué es |
|---|---|---|
| `Penacho` → `Penacho2` | Head → Penacho | La cola de la cresta roja: cae por detrás del casco en dos tramos |
| `Capa` | UpperTorso | Media capa rota con agujeros, prendida al hombro izquierdo; cubre media espalda |
| `FaldonF` | LowerTorso | Faldón del frente: rojo con dos galones de oro viejo y orilla rota (pasa entre las piernas) |
| `FaldonA` | LowerTorso | Faldón de atrás, más largo, roto y con un agujero |

## Lo que va pegado
- **Head**: cráneo con ceño inclinado, cuencas hondas con brasa, nariz hueca, pómulos, maxilar y mandíbula con dientes cuadrados. Casco de hierro oxidado con ribete de oro viejo, frontal en punta y una sola carrillera (la derecha); **le falta el cuarto de adelante a su izquierda** y ahí se ve el cráneo rajado. Cresta fija de riel de hierro y penacho rojo.
- **UpperTorso**: columna con vértebras, tres costillas gordas por lado (una rota), esternón, clavículas, hueco con el **corazón de brasa**; **hombrera** de tres launas de hierro negro y obsidiana con filo de oro viejo, pico y una grieta de brasa, en su hombro derecho; broche de la capa en el izquierdo; dos flechas viejas clavadas en la espalda.
- **LowerTorso**: columna lumbar a la vista, pelvis con alas, cinturón de hierro y hebilla en rombo de oro viejo.
- Brazos: húmero gordo con cabeza redonda → codo, cúbito y radio separados (se ve luz entre los dos) con brazal de hierro → mano de cuatro dedos largos con garra oscura.
- Piernas: fémur → greba de hierro con rodillera en punta de obsidiana y oro viejo (el fémur entra en la greba) → pie de hueso con tres dedos y placa en el empeine.
- **Arma**: hacha doble. Mango de hueso con vendas rojas y cóndilo de remate (sale 18 cubitos por detrás del puño para la otra mano), ojo de obsidiana con rombo de brasa, dos hojas de hierro negro de 30 cubitos con grietas de brasa y filo claro; a la de arriba le volaron un cuerno. 46 cubitos del puño al final de las hojas (49 con el pico; hoy medía 39).

## Colores
- Luz: brasa **#FF6A1E** y brasa clara **#FFB02E** (ojos, corazón, hacha y grieta de la hombrera). Sólo esos dos.
- Polvo al caer: hueso **#CDBB98** con chispas de brasa **#FF6A1E**.
- Materiales: hueso #9B8563…#EEE4CB, hierro del jefe #2D3442, obsidiana #241B3B, oro viejo #BB8A22, rojo sangre #831820, óxido #763C17.

## Qué no quedó como quería
- La hombrera quedó a su derecha, del mismo lado que el hacha: viéndolo desde su derecha le tapa la cara (el retrato está tomado desde su izquierda).
- En la guardia carga el hacha parada detrás de la cabeza: desde el frente las hojas y la cresta se enciman un poco.
- Grebas, brazales, cinturón y pies NO llevan grietas de brasa: con ellas eran 31 mallas (cada pieza con luz gasta otra) y el tope es 28.
- La pelvis se ve sobre todo de lado: de frente la tapan la hebilla y el faldón.
- El hacha es delgada (3 cubitos, 1 en el filo): en la siega, vista de canto, se ve como una raya.
- La cabeza con la cresta llega a 8.5 studs (el tope sin aviso es 8.6).
