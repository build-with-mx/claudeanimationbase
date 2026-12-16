# Maquetas técnicas (flats) para Illustrator

Dibujos planos de 4 prendas de FXCKING STAR, cada una con **frente, espalda y lateral**,
listos para abrir y editar en Illustrator. Talla L oversize, **escala 1:5**
(1 cm del dibujo = 5 cm de prenda). Todas las medidas son de la **prenda**, nunca del cuerpo.

| Prenda | Archivo | Qué trae |
|---|---|---|
| Sudadera con gorro | `sudadera-gorro` | Gorro de 3 piezas con su forro por dentro, orilla del gorro, ojillos y cordones, bolsa canguro, resorte en puños y bajo |
| Sudadera de cuello redondo | `sudadera` | Cuello de resorte con V, hombro caído, resorte en puños y bajo |
| Playera oversize | `playera` | Manga corta de hombro caído, cuello de resorte, dobladillos con doble aguja |
| Jeans baggy | `jeans` | Pretina con presillas y botón, bragueta con pespunte en J, bolsas delanteras y de monedas, canesú, bolsas traseras, remaches, costado y entrepierna |

## Qué hay en cada carpeta

- `svg/<prenda>.svg` — **el que se edita**: las tres vistas juntas en una mesa de trabajo.
- `svg/<prenda>-frente.svg`, `-espalda.svg`, `-lateral.svg` — cada vista sola.
- `pdf/<prenda>.pdf` — las tres vistas en vector, para mandar o imprimir.
- `vistas/<prenda>.png` — vista previa con fondo gris; `vistas/hoja-maquetas.png` junta las 4 prendas.
- `capas-desde-grupos.jsx` — script de Illustrator que convierte los grupos en capas.
- `maquetas.py` y `geometria.py` — el programa que dibuja todo.

## Abrir en Illustrator

1. **Archivo › Abrir…** y elige el SVG (por ejemplo `svg/sudadera-gorro.svg`).
   Ábrelo, no lo "coloques": así todo queda editable.
2. **Archivo › Guardar como…** con otro nombre en formato `.ai`. Trabaja siempre en esa copia.
3. Ejecuta el script: **Archivo › Secuencias de comandos › Otra secuencia de comandos…**
   (en inglés: *File › Scripts › Other Script…*) y elige `capas-desde-grupos.jsx`.
   Al terminar sale un aviso; dale *Aceptar*.
4. Abre el panel **Ventana › Capas**. Verás estas capas (de abajo hacia arriba):

| Capa | Qué tiene |
|---|---|
| `forro` | El forro donde se ve desde afuera: dentro del gorro, dentro del cuello, la orilla interior de la pretina del jean. Gris oscuro (#3a3a3a). |
| `color-prenda` | El color de la prenda: **una forma por pieza** (cuerpo, mangas, puños, gorro, bolsa, pretina, piernas, bolsas…). Gris jaspeado #8f8f8f o mezclilla #3d4f66. |
| `sombras` | Pliegues y sombras suaves (negro al 12 %). |
| `costuras` | Pespuntes punteados (doble aguja en puños, bajos y jean). |
| `detalles` | Rayas del resorte, ojillos, remaches, botón, etiqueta, parche, remates. |
| `contorno` | Todas las líneas: silueta (0.5 mm) y uniones de piezas (0.35 mm). |
| `forro-guia` | Línea naranja punteada que marca la zona del **forro interior** del centro de la prenda. |
| `zona-estampado` | Rectángulos azules punteados con la medida en cm de cada zona de estampado. |
| `rotulos` | Títulos, FRENTE / ESPALDA / LATERAL, medidas y la nota de escala. |

> El script **no se ha probado en Illustrator real** (solo con un simulador). Si falla o no
> encuentra los grupos, no pasa nada: los mismos nombres aparecen como grupos dentro de
> "Capa 1" y se pueden usar igual. Si eso pasa, avísanos qué mensaje salió.

## Cambiar el color de una pieza

1. En el panel Capas abre la capa `color-prenda` y luego el grupo de la vista
   (`color-frente`, `color-espalda` o `color-lateral`).
2. Cada pieza tiene nombre, por ejemplo `frente-manga-izq`, `frente-gorro`, `frente-bolsa-canguro`,
   `espalda-canesu-der`. Haz clic en el circulito de la derecha para seleccionarla.
3. Cambia el **relleno** en el panel Color o Muestras. Repite en las otras vistas.

Consejo: bloquea la capa `contorno` (el candado) para no mover líneas por accidente.
Para pintar varias piezas iguales a la vez, selecciona una y usa **Selección › Igual › Color de relleno**.

## El forro (centro de la prenda por dentro)

- **Ver u ocultar** el forro: el ojo de las capas `forro` (lo que se ve desde afuera) y
  `forro-guia` (la línea naranja con la zona forrada).
- **Cambiar el color del forro**: selecciona las formas de la capa `forro` y cambia su relleno.
- Zona forrada en las prendas de arriba: el cuerpo central, de la unión del cuello hasta arriba
  del resorte o dobladillo, entre las sisas. En la sudadera con gorro también va forrado el gorro.
  En el jean: pretina, bolsas (vistas y fondo de bolsa) y bragueta.
- La línea naranja es una guía para el taller, no se imprime en la prenda.

## Zonas de estampado

Están en la capa `zona-estampado`, cada una en su propio grupo para ocultarla sola:

- Sudadera con gorro: pecho centro 28 × 26 cm (más corta para no tapar la bolsa canguro),
  pecho izquierdo 10 × 10, espalda 30 × 38, manga 8 × 30.
- Sudadera: pecho centro 28 × 35, pecho izquierdo 10 × 10, espalda 30 × 38, manga 8 × 30.
- Playera: pecho centro 28 × 35, pecho izquierdo 10 × 10, espalda 30 × 38, manga 8 × 10
  (la manga corta no da para 30 cm).
- Jeans: muslo frontal 16 × 22, bolsa trasera 11.6 × 8, costado 7 × 30.

Pecho centro y pecho izquierdo son opciones, por eso se enciman: oculta la que no uses.

## Escala

Todo está a **1:5**. Si mides en Illustrator una línea de 128 mm, en la prenda son 64 cm.
Para verla a tamaño real escala al 500 % (no hace falta para la ficha técnica).

## Volver a generar

Si cambias medidas o formas en `maquetas.py`, desde la carpeta del proyecto:

```bash
python3 marca/linea/maquetas/maquetas.py            # SVG + PDF + PNG
python3 marca/linea/maquetas/maquetas.py --solo-svg # solo los SVG, más rápido
```

Necesita Python con `skia-pathops`, `shapely`, `fonttools` y `Pillow`, y Chromium de Playwright
para el PDF y los PNG. Ojo: regenerar **reemplaza** los SVG; guarda tus cambios en tu `.ai`.

## Maquetas con estampados

`svg/con-estampados/<prenda>.svg` son las mismas maquetas con piezas de `../estampados-goticos/`
puestas en su lugar y a escala (capa `estampados`, entre las sombras y las costuras). En estas
versiones se quitaron las guías del forro y las zonas de estampado para que se vea limpio; las
maquetas sin estampar las conservan. Vista previa: `vistas/con-estampados/<prenda>.png`.

Para cambiar qué pieza va en cada lugar, edita la lista `COMBOS` de `con_estampados.py` y corre:

    python3 marca/linea/maquetas/con_estampados.py

Una pieza solo se reduce si no cabe en su zona (el corazón del muslo del jean va al 73 %).
