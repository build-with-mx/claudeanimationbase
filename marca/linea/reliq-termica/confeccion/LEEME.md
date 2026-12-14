# Reliq · térmica «Reliquias»: paquete para mandar a hacer la muestra

Aquí está lo que se le entrega a una costurera o a un taller para coser **una pieza**: la ficha técnica y
el patrón a tamaño real.

**Estado: provisional.** Ninguna medida está comprobada en tela todavía. La talla de esta versión
(«A medida 01») sale del prototipo 3D aprobado, llevado a una complexión delgada con caída holgada (una L/XL suelta):

| Medida de la prenda, en plano | cm |
|---|---|
| Ancho de pecho (de axila a axila) | 62 |
| Largo (del hombro junto al cuello a la orilla) | 80 |
| Hombros (de costura a costura) | 58 |
| Manga (de la costura del hombro al final del puño) | 57.5 |

Falta confirmarla contra una prenda que ya le quede bien a quien la va a usar. Con esas cuatro medidas se
corrige `medidas.json` y todo se vuelve a generar en un minuto.

## Qué hay aquí

| Archivo | Qué es | Para quién |
|---|---|---|
| `ficha-tecnica.pdf` | 5 hojas carta: dibujo con medidas, detalles, materiales, acomodo en la tela, orden de costura, puntadas, acabados, cuidado y plan de la muestra | Para imprimir y entregar junto con el patrón |
| `patron-ploteo.pdf` | Patrón a tamaño real en una sola hoja de 90 cm × 2.36 m | Centro de copiado con plotter («impresión de planos») |
| `patron-carta.pdf` | El mismo patrón en 21 hojas carta para imprimir en casa y pegar; la primera hoja explica cómo | Si no hay plotter cerca |
| `patron.dxf` | El patrón para computadora, en milímetros | Talleres que cortan o escalan con programa |
| `patron.json` | Largo de cada costura y comprobaciones | Referencia |
| `medidas.json` | El archivo del que sale todo lo demás | Para corregir medidas o textos |

## Cómo usarlo

1. **Imprimir el patrón al 100 %.** En plotter: pedir «tamaño real, sin ajustar a la hoja». En casa: en la
   ventana de impresión elegir «tamaño real» o «100 %», nunca «ajustar a la página».
2. **Medir el cuadro de prueba** que viene impreso: debe medir 10 × 10 cm con regla. Si no, la impresión
   salió a otra escala y no sirve.
3. **Comprar** lo que dice la hoja 3 de la ficha: 1.6 m de tela térmica tipo waffle (panal) de 1.50 m de
   ancho, canalé para cuello y puños, hilo negro y lila, y cinta para los hombros.
4. **Lavar y secar la tela antes de cortar**: el punto de algodón encoge de 3 a 5 %.
5. **Entregar** ficha y patrón. La hoja 4 trae el orden de costura.
6. **Primera muestra lisa, sin estampado.** Sirve para probar el corte antes de gastar en el arte.
7. **Medir la muestra** tendida en plano, anotar cada medida en la columna «Muestra» de la hoja 1, y
   probársela. Los cambios se anotan en centímetros.

Para una primera muestra más fácil de coser, la ficha propone hacer las costuras de hombros y sisas por
dentro, como en una playera normal, y dejar la costura por fuera para la muestra definitiva.

## Cómo se corrige

Se cambian los números de `medidas_mm` en `medidas.json` (están en milímetros y son de la prenda, no del
cuerpo) y se vuelve a generar desde esta carpeta:

```
python3 ../../herramientas/confeccion/patron.py medidas.json .
python3 ../../herramientas/confeccion/ficha.py  medidas.json .
```

Qué significa cada medida está en `../../herramientas/confeccion/LEEME.md`.

## Cómo se ve puesta

`prueba-de-talla/` trae esta talla simulada en 3D sobre un maniquí delgado de proporciones estimadas:

| Archivo | Qué muestra |
|---|---|
| `largos.jpg` | De cuerpo entero y de frente, con la raya del largo de esta versión (80 cm) y dónde terminaría con 76 y con 84 cm |
| `cuerpo-tres-cuartos.jpg` | De cuerpo entero, girada |
| `frente.jpg`, `tres-cuartos.jpg`, `espalda.jpg` | La prenda de cerca |

Sirve para decidir proporciones (largo, ancho, dónde cae la manga) antes de cortar tela; no sustituye
probarse la muestra. Las rayas de 76 y 84 cm son una guía dibujada, no otra simulación. El estampado que se
ve es el arte de concepto, por eso sale borroso. Cómo se hacen estas pruebas: apartado «Otra talla u otro
cuerpo» de `../../herramientas/prenda3d/LEEME.md`.

## Lo que todavía no está resuelto

- **Estampado.** El arte que existe (las imágenes de la carpeta de arriba) es de concepto: a tamaño real
  queda en unos 35 a 45 puntos por pulgada, muy lejos de lo que pide una impresión. Hay que rehacerlo antes
  de estampar. La hoja 5 de la ficha lista los caminos posibles (sublimación, aerógrafo a mano, DTF por
  zonas, serigrafía).
- **Etiquetas tejidas.** Están dibujadas y medidas, pero no existen todavía: la muestra puede ir sin ellas.
- **Lavado y desgaste.** En producción se hace por lote sobre la prenda ya cosida; en una pieza única lo
  práctico es comprar la tela ya en negro lavado.
- **Otras tallas.** Solo existe esta.

## Privacidad

El repositorio es público. Aquí solo van medidas de la prenda; las medidas del cuerpo de quien la usa no se
guardan en ningún archivo.
