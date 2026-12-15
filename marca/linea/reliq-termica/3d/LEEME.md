# Reliq · térmica en 3D (prototipo v5)

> **Ojo:** esta presentación muestra el concepto con estampado completo. La prenda que se manda a hacer (versión 5
> de la ficha) va **sin estampado**; cómo se ve lisa está en `../confeccion/prueba-de-talla/`.

La manga larga térmica como prenda 3D de verdad: patrón de 6 piezas (frente, espalda, dos mangas y cuello de
canalé en dos mitades) cosido y dejado caer sobre un maniquí con la simulación de tela de formfabric, con el
estampado de las imágenes aprobadas (`../frente-v2.jpg` y `../espalda-v1.jpg`) rehecho por capas sobre una
tela limpia, y fotografiado en Blender con luz de estudio.

| Archivo | Qué es |
|---------|--------|
| `hoja-3d.jpg` | Hoja de presentación: frente, espalda, puesta, tres detalles del bordado, paleta, detalles de confección y medidas. |
| `fotos/` | 15 fotos de estudio: 5 con maniquí (`frente`, `espalda`, `tres-cuartos`, `tres-cuartos-espalda`, `lado`), 2 sin maniquí como las de tienda en línea (`fantasma-frente`, `fantasma-espalda`) y 8 detalles (`detalle-cuello`, `-etiqueta`, `-frente`, `-espalda`, `-manga`, `-bajo`, y `-rotulo` y `-bordado`: el «Reliq» bordado del pecho de lado y muy de cerca). |
| `giro.mp4` | Video de una vuelta completa con la misma luz de estudio (5 s; renderizado a 800 px y ampliado a 1080×1080). |
| `visor.html` | Visor para girar la prenda con el dedo o el ratón. Un solo archivo, abre en computadora y celular, sin internet. Se ve más plano que las fotos: es para explorar, no para publicar. |
| `prenda.glb` | El modelo 3D con su textura y su relieve (para Blender, visores web, etc.). Solo la prenda, sin maniquí. Medidas en metros. |
| `textura.jpg` | El estampado ya acomodado sobre las 6 piezas del patrón (2048 px). |
| `patron.json` | Medidas y contorno de cada pieza en milímetros. |
| `prenda.ffbrc` | El proyecto de formfabric (patrón, costuras, telas y pose) para abrirlo y seguir editando. |
| `hoja.json` | Los textos y las fotos de la hoja (para cambiarlos sin tocar el diseño). |

Cómo se hizo y cómo repetirlo con otra prenda: `../../herramientas/prenda3d/LEEME.md`.

## Medidas usadas (propuesta, falta validar con muestra física)

Pecho en plano 60 cm · largo 78 cm · hombro a hombro 55.6 cm · manga 49.5 cm de una sola pieza, sin puño ·
boca de manga 26 cm de contorno (13 en plano) · dobladillos de 2.8 cm en el bajo y 2.2 cm en las mangas ·
cuello: 16 cm de ancho, canalé de 2.4 cm.
Malla de 14 mm, 260 cuadros de simulación, telas `cotton_jersey_knit` (cuerpo y mangas) y `rib_knit`
(cuello), 8 mm de separación con el maniquí. La tela cae con los brazos del maniquí a 33° del cuerpo y
después bajan hasta 11°. Comando: `python3 prenda.py 14 150 SIM CUFF=0 SE=260 SL=495`.

## Qué cambió en la v5

- **El «Reliq» del pecho quedó centrado.** En la imagen de concepto el cuello está corrido respecto al dibujo;
  ahora el centro se toma del eje del dibujo (el relicario y el vitral) y el rótulo va exactamente al centro de
  la pieza: 29.3 cm de ancho en esta talla de prueba, con su orilla de arriba a 6 cm de la costura del cuello.
- **Todo lo que dice «Reliq» va bordado, con relieve.** El rótulo se calcó limpio de la imagen de concepto
  (`herramientas/prenda3d/rotulo.py`) y se volvió bordado (`bordado.py`): en el pecho abulta como un cojín,
  hasta unos 2 mm, y el hilo corre a lo largo de cada trazo, como en la foto de referencia del acabado; en la
  nuca es el mismo rótulo en chico (5.6 cm en esta talla), en satén apenas realzado, porque sus trazos de 1 a
  3 mm no admiten espuma. Hilo vino (#822e44).
- Dos fotos nuevas de cerca: `detalle-rotulo` (el relieve visto de lado) y `detalle-bordado` (el hilo).

Lo de la v4 sigue: mangas de una sola pieza sin puño (49.5 cm) con su propio dobladillo, el dibujo de cada cara
termina antes de su dobladillo y los dobladillos se ven (banda con escalón, doble pespunte y orilla redonda).

Lo de las versiones anteriores sigue: fotos de estudio en Blender (fondo sin fin, cajas de luz, cámara de
85 mm), cuello de canalé cosido como pieza aparte, pose natural (el maniquí baja los brazos durante la
simulación y la tela los sigue), espalda lisa, maniquí sin cabeza y fotos sin maniquí, etiqueta tejida por
dentro de la nuca, tela en negro lavado con pelusa, tinta separada de la foto, humo que da la vuelta a la
prenda, costuras a la vista con hilo lila y etiqueta del costado.

## Qué es real y qué no

- **Simulado:** la forma, la caída, los pliegues, cómo cuelgan las mangas, hasta dónde llegan y la posición
  del cuello. Tal como salió, sin retoque: por eso en la sisa del frente, donde cuelga el brazo, la tela
  hace un pliegue marcado (se ve en `fotos/tres-cuartos.jpg`).
- **Corregido antes de simular:** el punto de partida de la espalda en tres zonas. Una franja de 17.5 cm de
  ancho al centro, del bajo hasta 32 cm de alto (ahí la pieza nacía cruzada sobre sí misma), y un parche de
  unos 15 cm junto a cada sisa. Lo hace la herramienta sola, moviendo la tela 5 cm como mucho. La caída de
  esas zonas sí es simulada.
- **Pintado en la textura, con relieve:** las rayas del canalé, las costuras, los pespuntes, los dobladillos
  y la etiqueta del costado. De cada dobladillo, el escalón y los pespuntes son relieve pintado; su grosor
  (tela doble) y la orilla redonda sí están en el modelo, agregados después de simular: la simulación no
  dobla la tela.
- **Agregado en Blender:** la etiqueta de la nuca (un rectángulo apoyado en la cara interior, no cosido en
  la simulación), el corte del cuello del maniquí y la luz. También el volumen del bordado: una malla fina
  pegada a la tela que se levanta lo que pide el mapa de relieve, con el hilo encima (dirección, brillo de
  seda y orilla dentada). No son puntadas simuladas una por una: es el aspecto que se busca. Cómo se borda
  de verdad (espuma, satén o relleno, densidad) lo decide el taller con una prueba; está en las hojas 6 y 7
  de la ficha técnica (`../confeccion/ficha-tecnica.pdf`). El visor web y el `.glb` muestran el bordado solo
  como color y relieve suave, sin los hilos.
- **Aproximado:** el estampado sale de dos imágenes de concepto, no de un arte para imprimir, así que de cerca
  se ve suave. Lo que las imágenes no dejan ver (costados del cuerpo, parte de atrás de las mangas) lleva solo
  humo continuado del frente, no dibujo. La manga derecha de la espalda repite en espejo la estatua de la
  izquierda, porque la imagen la cortaba. El «Reliq» chico de la nuca es el mismo rótulo del pecho, calcado y reducido (en la imagen venía mal escrito).
- **El largo de la manga es el del maniquí.** Los 49.5 cm dejan la orilla en la muñeca de este maniquí
  genérico; en una persona depende de su brazo y de sus hombros. Para coser se usa la medida de
  `../confeccion/`, no esta.
- **El cuello** son dos piezas con la forma del escote; en fábrica suele ser una tira recta de canalé que se
  estira al coserla. La medida final es la misma, el patrón de corte no.
- **Maniquí:** es el cuerpo genérico de formfabric (MPFB2, licencia CC0), no una talla real de cliente.
- **Colores de la paleta:** leídos de la imagen en pantalla; para tela e hilo reales hay que elegirlos con muestrario.
- **No son fotos:** son imágenes generadas por computadora. No sirven como prueba de que la prenda existe.
