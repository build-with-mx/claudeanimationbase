# Confección: del cuadro de medidas al patrón y a la ficha técnica

Estas herramientas preparan lo que un taller o una costurera necesitan para **coser una prenda de verdad**:
el patrón a tamaño real y la ficha técnica. Todo sale de un solo archivo de medidas, así que cambiar una
medida y volver a generar todo toma menos de un minuto.

Hoy sirven para un tipo de prenda: **manga larga de hombro caído con cuello de canalé** (la térmica Reliq),
con puños de canalé o **sin puños** (la manga de una sola pieza, terminada en dobladillo). Para otra prenda
(sudadera con gorro, pantalón) hay que escribir su propio trazo.

## Uso

Desde la carpeta de la prenda (por ejemplo `marca/linea/reliq-termica/confeccion/`):

```
python3 ../../herramientas/confeccion/patron.py medidas.json .
python3 ../../herramientas/confeccion/ficha.py  medidas.json .
```

En inglés (para talleres de fuera; las medidas salen en centímetros y en pulgadas):

```
python3 ../../herramientas/confeccion/patron.py medidas.json . --idioma en
python3 ../../herramientas/confeccion/ficha.py  medidas.json . --idioma en
```

Salen `tech-pack.pdf`, `pattern-plotter.pdf`, `pattern-letter.pdf` y `pattern.dxf`; `patron.json` es el mismo.
Los textos de la prenda en inglés se toman de `medidas.en.json` (ver «Idioma» abajo).

| Archivo que sale | Para qué |
|---|---|
| `patron-ploteo.pdf` | El patrón a tamaño real en **una sola hoja** de 90 cm de ancho. Se imprime en un centro de copiado con plotter. Piezas completas. |
| `patron-carta.pdf` | El mismo patrón en **hojas carta** para imprimir en casa y pegar. Medias piezas (se cortan con la tela doblada). La primera hoja trae las instrucciones y el mapa de armado. |
| `patron.dxf` | El patrón para talleres que cortan o escalan con computadora: DXF sencillo (R12), en milímetros, con capas `CORTE`, `COSTURA`, `PIQUETES`, `HILO`, `DOBLEZ` y `TEXTO`. |
| `patron.json` | Las medidas usadas, el largo de cada costura y las comprobaciones. |
| `ficha-tecnica.pdf` | Unas 7 hojas carta: dibujo plano con medidas, detalles, materiales, lista de corte y acomodo en la tela, orden de trabajo, cortes de cómo queda por dentro (con forro o vista), puntadas, acabados, estampado, cuidado y plan de la muestra. Con la clave `bordado`, 2 hojas más (8 y 9): dónde va cada bordado (dibujado sobre el plano con sus cotas), indicaciones para el taller, preguntas y prueba. Con `fotos_referencia`, al final, fotos reales con marcas numeradas (4 por hoja). |

`patron.py` termina con `BIEN` o `REVISAR`. Comprueba que la copa de la manga mida lo mismo que las dos
sisas, que la tira de cuello sea del 75 al 90 % del escote y que quede costado. Con puños, que la boca de la
manga no sea más de 1.6 veces el puño; sin puños, que la mano pase por la boca (23 cm de contorno o más) y
que el dobladillo de la manga, ya doblado, mida lo mismo que la manga a esa altura.

Con un tercer dato revisa además que el cuello pase por la cabeza:
`python3 patron.py medidas.json . 580` (contorno de cabeza en mm). Ese dato **solo se imprime en pantalla**,
no se guarda en ningún archivo.

`ficha.py` avisa si a alguna hoja no le cabe su contenido (imprime los milímetros libres de cada una).
Con `--html` deja también la página `_ficha.html` de la que sale el PDF, para revisarla.

## El archivo de medidas (`medidas.json`)

Todas las medidas son **de la prenda terminada, tendida en plano, en milímetros**. No son medidas del cuerpo.

| Clave | Qué es |
|---|---|
| `pecho` | Ancho de costado a costado (axila a axila), en plano. **No** es el contorno. |
| `largo` | Del punto alto del hombro (donde el hombro se une al cuello) a la orilla de abajo. |
| `hombros` | De costura de hombro a costura de hombro, en línea recta. |
| `inclinacion_hombro` | Grados que baja el hombro (14 si no se pone). |
| `sisa` | Altura de la sisa: de la punta del hombro a la axila, medida en vertical. |
| `manga` | De la costura del hombro al final del puño. Sin puños, a la orilla de la manga. |
| `alto_puno` | Alto del puño ya cosido. **Si no se pone (o vale 0), la prenda va sin puños.** |
| `boca_manga` | **Contorno completo** de la manga donde se une al puño (en plano mide la mitad). Sin puños, el contorno de su orilla. |
| `puno` | **Contorno completo** del puño sin estirar (en plano mide la mitad). Solo con puños. |
| `cuello_ancho` | Ancho del escote de costura a costura. |
| `cuello_caida_frente`, `cuello_caida_espalda` | Cuánto baja la costura del cuello al centro, desde el nivel del punto alto del hombro. |
| `canale_cuello` | Alto del canalé del cuello ya cosido. |
| `margen`, `dobladillo` | Margen de costura (10) y dobladillo del bajo (25) que el patrón ya incluye. |
| `dobladillo_manga` | Dobladillo de la boca de la manga (20). Solo sin puños. |
| `cuello_proporcion` | Largo de la tira de cuello como parte del escote (0.82). |
| `forro_frente` | 1 para forrar el frente («doble fondo»: tapa por dentro el revés del bordado del pecho). Mismo trazo que el frente; se hilvana a él y se cose como una sola capa. |
| `forro_sobre_doblez` | Cuántos mm antes del doblez del bajo termina el forro (5): así queda dentro del dobladillo y no abulta. |
| `margen_forro` | Margen del forro; 0 o ausente, el mismo que `margen`. |
| `vista_cuello` | Alto de la vista de la nuca bajo la costura del cuello, al centro de la espalda (80). Tapa por dentro el bordado chico. 0 o ausente: sin vista. |
| `vista_hombro` | Hasta dónde llega la vista a lo largo de cada hombro (50). |
| `vista_capas` | 2: la vista se corta doble y se voltea (orilla limpia, sin overlock); 1: una capa con overlock. |
| `ancho_tela_mm`, `ancho_forro_mm` | Ancho de la tela principal y del forro (1500): con eso se calcula cuánto comprar. |

**Bordado (opcional).** La clave `bordado` agrega las hojas 8 y 9. Con ella, frente y espalda se cortan
primero como **bloques** 5 cm más grandes por lado (se bordan en plano y después se recorta la pieza) y el acomodo
reserva un cuadro de 30 × 30 cm para la prueba de bordado. Lleva `aspecto` (cómo debe verse),
`rotulos` (cada uno con `lugar`, su nombre, obligatorio; `vista` frente o espalda; `bajo_cuello_mm`, de la
costura del cuello, al centro de la prenda, a la orilla de arriba del rótulo; `arte`, un SVG a tamaño real junto
a `medidas.json`; `posicion` y `tecnica`, textos; y `margen_arte_mm`, opcional, el margen que el SVG deja
alrededor del dibujo: 5 mm, como lo deja `../prenda3d/rotulo.py`), `fotos` (rutas a imágenes de referencia;
las que no existen se omiten con un aviso), `taller`, `preguntas`, `prueba`, `variantes` y `nota`. El dibujo
del rótulo sale del SVG (su ancho y alto menos el margen mandan) y se pone centrado en el plano, en el color
`colores.bordado`; la escala de cada figura se elige sola para que quepan en un renglón. Los textos de
`posicion` no cambian solos si cambia `bajo_cuello_mm`.

**Fotos de referencia (opcional).** La clave `fotos_referencia` lleva `nota` (el aviso de arriba), `fotos` y
`pendientes`. Cada foto: `archivo` (ya recortada, junto a `medidas.json`), `titulo`, `marcas` (cada una con `x`, `y`
en fracciones de la foto, de 0 a 1 desde arriba a la izquierda; `texto`; y `dx`, `dy`, opcionales, hacia dónde se
aparta el número del punto que señala), `autor`, `licencia` y `fuente`, que van al pie (las licencias libres lo
exigen o lo agradecen), más `ancho` (mm, para que una foto chica no salga borrosa) y `recortada` (false si se usa
completa). `pendientes` es la lista de fotos que hay que tomar de la muestra. Solo fotos con licencia libre (CC0,
dominio público, CC BY, CC BY-SA, Pexels, Unsplash), con su crédito en `referencias/CREDITOS.md`; nunca fotos de
tiendas o marcas.

El resto del archivo son los **textos de la ficha**: materiales, detalles, pasos de costura, puntadas,
acabados, estampado, cuidado y plan de la muestra. En esos textos se pueden usar `{tela}`, `{canale_cuello}`,
`{canale_punos}` (con puños), `{hombro}`, `{dobladillo}`, `{dobladillo_manga}`, `{boca}` (contorno de la boca
de la manga), `{margen}`, `{forro}` (cuánto forro comprar), `{forro_doblez}`, `{margen_forro}`, `{vista}`,
`{vista_hombro}`, `{hb}` y `{hb2}` (las hojas del bordado, 8 y 9): se cambian solos por la cantidad calculada. Al quitar o poner puños hay que
revisar esos textos a mano (materiales, detalles, pasos, puntadas): el dibujo, las tablas de medidas y el
patrón sí cambian solos.

## Idioma

Los textos fijos de las herramientas están en español dentro del código, envueltos en `_( )`, y su versión en
inglés está en `idioma.py`. Un texto que se arma con números se marca con `idioma.ya()` después de traducirlo, para
que no se pida dos veces. Los textos de cada prenda van en un `medidas.en.json` junto al `medidas.json`, **solo
con los textos** (las medidas, colores y archivos siempre salen del de español). Se mezclan así: un diccionario se
mezcla clave por clave, una lista de diccionarios elemento por elemento (por eso `fotos`, `rotulos` y `marcas` van
en el mismo orden) y cualquier otra lista se reemplaza entera. Si falta una traducción, `ficha.py` la lista al
terminar.

## Cómo está trazado

- Origen en el punto alto del hombro. El hombro baja 14° hasta su punta; la sisa es casi recta y sale a
  escuadra del hombro.
- **Manga de copa plana**: su orilla de arriba es recta y mide lo mismo que las dos sisas. Es el corte de
  las prendas de hombro caído: se cose en plano, antes de cerrar el costado.
- Cuello: una tira recta de canalé doblada a la mitad, más corta que el escote (82 %), que se cose estirada.
- Puños: rectángulos de canalé doblados a la mitad.
- Forro del frente: el mismo trazo del frente, más corto abajo. Vista de la nuca: sigue la curva del escote de la
  espalda y la del hombro; su orilla de abajo es una curva que baja `vista_cuello` al centro.
- Sin puños: la manga llega de una pieza hasta su orilla. Después de la línea de doblez, el margen del
  dobladillo **se abre en espejo** (la manga se va angostando hacia la boca; si el margen siguiera
  angostándose, al doblarlo hacia arriba quedaría más corto que la manga y jalaría). La línea de doblez va
  marcada con raya y punto y con un piquete en cada extremo.
- Los piquetes (rayitas en la orilla) marcan dónde casan las piezas.
- El acomodo sobre la tela centra las piezas grandes en los cuartos del ancho, así sirve igual para cortar
  con la tela abierta (patrón de plotter) o con las dos orillas dobladas al centro (patrón de hojas carta).

## Qué necesita

- Python con `reportlab` (PDF del patrón).
- `node` con `playwright` y Chromium, para pasar la ficha a PDF (ya vienen en la nube).
- La letra gótica de `../prenda3d/fuentes/` para el nombre de la marca en la ficha.

## Límites, dicho claro

- El patrón es una **propuesta**: ninguna medida está comprobada en tela. Se valida cosiendo una muestra,
  midiéndola contra la tabla de la ficha y corrigiendo el `medidas.json`.
- No hay escalado a otras tallas: cada talla es su propio archivo de medidas.
- El punto encoge al lavarse (3 a 5 %): la tela se lava antes de cortar.
- Las medidas del cuerpo de una persona **no se guardan en el repositorio** (es público): aquí solo van
  medidas de prenda.
