# Reliq · térmica «Reliquias»: paquete para mandar a hacer la muestra

Aquí está lo que se le entrega a una costurera o a un taller para coser **una pieza**: la ficha técnica y
el patrón a tamaño real, en español y en inglés (para talleres que trabajan en inglés).

**Estado: provisional.** Ninguna medida está comprobada en tela todavía. La talla de esta versión
(«A medida 01») sale del prototipo 3D aprobado, llevado a una complexión delgada con caída holgada (una L/XL suelta):

| Medida de la prenda, en plano | cm |
|---|---|
| Ancho de pecho (de axila a axila) | 62 |
| Largo (del hombro junto al cuello a la orilla) | 76 |
| Hombros (de costura a costura) | 58 |
| Manga (de la costura del hombro a su orilla; va sin puño) | 54 |

Falta confirmarla contra una prenda que ya le quede bien a quien la va a usar. Con esas cuatro medidas se
corrige `medidas.json` y todo se vuelve a generar en un minuto.

**Versión 5: sin estampado.** La prenda va lisa, en negro lavado: el estampado de aerógrafo del concepto se quitó.
La distinguen el bordado «Reliq» (pecho y nuca), el cuello de canalé lila y los pespuntes lilas. El orden de trabajo
ya no tiene el paso de estampar (son 12 pasos). Si algún día se quiere un estampado, se agrega en otra versión.

**Desde la versión 4: pesada y forrada.** Largo de 76 cm. Tela waffle pesada de algodón (300 a 340 g/m², la común
pesa de 180 a 250) y **doble fondo donde van los bordados**: el frente lleva un forro de jersey de algodón
cosido junto con él, y la nuca una vista doble del mismo jersey. Así el revés de las puntadas del «Reliq»
no se ve ni se siente por dentro. Para que eso funcione, frente y espalda se cortan primero como bloques
(5 cm más grandes por lado), se bordan en plano, y solo después se recortan y se cosen. El
hombro de costura por fuera ahora se carga hacia la espalda (abierto se vería el forro). Peso calculado de
la prenda: unos 540 g, con el frente más pesado que la espalda.

**Desde la versión 2: sin puños.** La manga es de una sola pieza y termina en su propio dobladillo de 2.2 cm, como el
bajo (que ahora mide 2.8 cm, para que la orilla se note). La boca de la manga mide 26 cm de contorno.
La manga quedó en 54 cm (antes 57.5 con puño): sin puño nada la detiene en la muñeca y cuelga hasta donde
le alcanza el largo, así que se corta para que su orilla termine en la muñeca con el brazo colgando. Es la
medida que más conviene confirmar con la muestra: cada centímetro de más baja la orilla un centímetro.

## Qué hay aquí

| Archivo | Qué es | Para quién |
|---|---|---|
| `ficha-tecnica.pdf` | Hojas carta: dibujo con medidas, detalles, materiales, corte y acomodo en la tela, orden de trabajo, cortes de cómo queda por dentro (forro y vista), puntadas, acabados, estampado (ninguno en esta versión), cuidado, plan de la muestra, el bordado «Reliq» (dónde va, técnica con relieve, prueba y preguntas para el taller) y, al final, fotos reales de otras prendas con marcas numeradas | Para imprimir y entregar junto con el patrón |
| `tech-pack.pdf` | La misma ficha en inglés, con las medidas también en pulgadas | Talleres que trabajan en inglés |
| `patron-ploteo.pdf` | Patrón a tamaño real en una sola hoja de 90 cm de ancho (con forro y vista) | Centro de copiado con plotter («impresión de planos») |
| `patron-carta.pdf` | El mismo patrón en hojas carta para imprimir en casa y pegar; la primera hoja explica cómo | Si no hay plotter cerca |
| `patron.dxf` | El patrón para computadora, en milímetros | Talleres que cortan o escalan con programa |
| `pattern-plotter.pdf`, `pattern-letter.pdf`, `pattern.dxf` | El patrón con sus textos en inglés | Talleres que trabajan en inglés |
| `referencias/` | Las fotos reales de la ficha, recortadas, con su autor y licencia en `CREDITOS.md` | Referencia |
| `medidas.en.json` | Los textos de la prenda en inglés (las medidas se toman de `medidas.json`) | Para corregir la versión en inglés |
| `arte/` | El rótulo «Reliq» en vector a tamaño real: `rotulo-pecho.svg` (30 × 15.3 cm) y `rotulo-nuca.svg` (5.8 × 2.9 cm), más su vista en PNG | El taller de bordado: de aquí sale el ponchado |
| `patron.json` | Largo de cada costura y comprobaciones | Referencia |
| `medidas.json` | El archivo del que sale todo lo demás | Para corregir medidas o textos |

## Cómo usarlo

1. **Imprimir el patrón al 100 %.** En plotter: pedir «tamaño real, sin ajustar a la hoja». En casa: en la
   ventana de impresión elegir «tamaño real» o «100 %», nunca «ajustar a la página».
2. **Medir el cuadro de prueba** que viene impreso: debe medir 10 × 10 cm con regla. Si no, la impresión
   salió a otra escala y no sirve.
3. **Comprar** lo que dice la hoja 3 de la ficha: 2 m de térmica waffle pesada de 1.50 m de ancho (incluye
   los bloques y un cuadro para la prueba de bordado), 0.9 m de jersey negro para el forro, canalé lila para
   el cuello, hilo negro y lila, y cinta para los hombros.
4. **Lavar y secar dos veces las dos telas antes de cortar**: el algodón encoge de 3 a 5 %, y si encogen
   distinto las costuras se fruncen.
5. **Entregar** ficha y patrón. La hoja 5 trae el orden de trabajo y la 6 cómo queda por dentro.
6. **Bordado antes de coser.** Frente y espalda se cortan como bloques; al taller de bordado se le entregan los
   bloques, las hojas 8 y 9, la carpeta `arte/` y la foto de referencia del acabado (la guarda el dueño de la
   marca; no va en este repositorio, que es público). Primero la prueba en el cuadro de prueba, con un pedazo
   de forro detrás para sentir cómo queda. Los bloques bordados reposan 24 h y luego se recortan con el patrón.
7. **Sin estampado.** Esta versión no lleva estampado: no se estampa, pinta ni pega nada en las piezas.
8. **Medir la muestra** tendida en plano, anotar cada medida en la columna «Muestra» de la hoja 1,
   probársela y revisar por dentro que el bordado no se sienta. Los cambios se anotan en centímetros.

Para una primera muestra más fácil de coser, la ficha propone hacer las costuras de hombros y sisas por
dentro, como en una playera normal, y dejar la costura por fuera para la muestra definitiva.

## Cómo se corrige

Se cambian los números de `medidas_mm` en `medidas.json` (están en milímetros y son de la prenda, no del
cuerpo) y se vuelve a generar desde esta carpeta:

```
python3 ../../herramientas/confeccion/patron.py medidas.json .
python3 ../../herramientas/confeccion/ficha.py  medidas.json .
python3 ../../herramientas/confeccion/patron.py medidas.json . --idioma en
python3 ../../herramientas/confeccion/ficha.py  medidas.json . --idioma en
```

Los textos en inglés están en `medidas.en.json`; si un texto se cambia en español, hay que cambiarlo también
ahí (la herramienta avisa si las listas no tienen el mismo número de elementos).

Qué significa cada medida está en `../../herramientas/confeccion/LEEME.md`.

## Cómo se ve puesta

`prueba-de-talla/` trae esta talla (la versión 5: 76 cm de largo, tela pesada, frente forrado y sin estampado) simulada
en 3D sobre un maniquí delgado de proporciones estimadas:

| Archivo | Qué muestra |
|---|---|
| `largos.jpg` | De cuerpo entero y de frente, con la raya del largo de esta versión (76 cm) y dónde terminaría con 72 y con 80 cm |
| `cuerpo-tres-cuartos.jpg` | De cuerpo entero, girada |
| `frente.jpg`, `tres-cuartos.jpg`, `espalda.jpg` | La prenda de cerca |
| `detalle-rotulo.jpg`, `detalle-bordado.jpg`, `detalle-espalda.jpg` | Acercamientos del bordado del pecho y de la nuca; la hoja 8 de la ficha los usa |

Sirve para decidir proporciones (largo, ancho, dónde cae la manga) antes de cortar tela; no sustituye
probarse la muestra. Ahí la orilla de la manga termina justo en la muñeca. Una manga más larga no se pudo
probar bien: con 55 cm la orilla ya se apoya en la mano del maniquí, que está abierta y con el pulgar
separado, y sale chueca; en una persona la mano relajada sí pasa. Las rayas de 72 y 80 cm son una guía dibujada, no otra simulación. La tela de la simulación pesa
320 g/m² y el frente lleva el peso y la rigidez del forro sumados, de forma aproximada: el forro no se
simula como capa aparte. El pliegue que se ve en la espalda, junto a cada hombro, es de la simulación del
hombro caído y ya salía en la versión anterior. Va sin estampado, como esta versión: el «Reliq» del pecho y el de la
nuca son bordados simulados. Cómo se hacen estas pruebas: apartado «Otra talla u otro
cuerpo» de `../../herramientas/prenda3d/LEEME.md`.

## Lo que todavía no está resuelto

- **Bordado.** El rótulo ya está en vector (`arte/`), pero el archivo de máquina (ponchado) lo hace el taller
  de bordado, y el relieve se decide con la prueba de la hoja 9: un rótulo de 30 cm con espuma sobre tela
  térmica, que estira, puede quedar duro o fruncir. Si pasa, la ficha trae la salida (bajarlo a 17–20 cm).
  Los palos de las letras miden unos 16 mm (hasta 23): más que lo que aguanta un satén sobre espuma, así que
  quien poncha los parte en dos columnas o cambia a relleno. Las puntadas son aproximadas; el precio lo da la
  cotización del taller.
- **Peso.** Unos 540 g calculados, contra unos 370 g de una térmica común sin forro: abriga más. Si el frente
  (forrado y bordado) jala la prenda hacia adelante, en la muestra 2 se forra también la espalda.
- **Fotos de referencia.** Las hojas 10 y 11 traen seis fotos de otras prendas, con licencia libre, que solo
  muestran técnicas: la tela waffle, el bordado con espuma, el satén chico, el bastidor, el overlock y la
  recubridora. Ninguna foto libre muestra el revés de un bordado tapado con forro ni una vista de cuello doble:
  hay que tomarlas de la muestra (la lista está en la hoja 11) y ponerlas en lugar de las ajenas.
- **Tamaño de la celda waffle.** La ficha pide waffle de 320 g/m², pero no fija si la celda es grande o chica: se
  escoge con la muestra de tela (la hoja 10 enseña las dos).
- **Etiquetas tejidas.** Están dibujadas y medidas, pero no existen todavía: la muestra puede ir sin ellas.
- **Lavado y desgaste.** En producción se hace por lote sobre la prenda ya cosida; en una pieza única lo
  práctico es comprar la tela ya en negro lavado.
- **Otras tallas.** Solo existe esta.

## Privacidad

El repositorio es público. Aquí solo van medidas de la prenda; las medidas del cuerpo de quien la usa no se
guardan en ningún archivo.
