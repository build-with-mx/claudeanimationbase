# Reliq · térmica en 3D (prototipo v3)

La manga larga térmica como prenda 3D de verdad: patrón de 8 piezas (frente, espalda, dos mangas, cuello de
canalé en dos mitades y dos puños) cosido y dejado caer sobre un maniquí con la simulación de tela de
formfabric, con el estampado de las imágenes aprobadas (`../frente-v2.jpg` y `../espalda-v1.jpg`) rehecho por
capas sobre una tela limpia, y fotografiado en Blender con luz de estudio.

| Archivo | Qué es |
|---------|--------|
| `hoja-3d.jpg` | Hoja de presentación: frente, espalda, puesta, tres detalles, paleta, detalles de confección y medidas. |
| `fotos/` | 13 fotos de estudio: 5 con maniquí (`frente`, `espalda`, `tres-cuartos`, `tres-cuartos-espalda`, `lado`), 2 sin maniquí como las de tienda en línea (`fantasma-frente`, `fantasma-espalda`) y 6 detalles (`detalle-cuello`, `-etiqueta`, `-frente`, `-espalda`, `-manga`, `-bajo`). |
| `giro.mp4` | Video de una vuelta completa con la misma luz de estudio. **Pendiente:** se está renderizando; el de la v2 se quitó porque mostraba la prenda anterior. |
| `visor.html` | Visor para girar la prenda con el dedo o el ratón. Un solo archivo, abre en computadora y celular, sin internet. Se ve más plano que las fotos: es para explorar, no para publicar. |
| `prenda.glb` | El modelo 3D con su textura y su relieve (para Blender, visores web, etc.). Solo la prenda, sin maniquí. Medidas en metros. |
| `textura.jpg` | El estampado ya acomodado sobre las 8 piezas del patrón (2048 px). |
| `patron.json` | Medidas y contorno de cada pieza en milímetros. |
| `prenda.ffbrc` | El proyecto de formfabric (patrón, costuras, telas y pose) para abrirlo y seguir editando. |
| `hoja.json` | Los textos y las fotos de la hoja (para cambiarlos sin tocar el diseño). |

Cómo se hizo y cómo repetirlo con otra prenda: `../../herramientas/prenda3d/LEEME.md`.

## Medidas usadas (propuesta, falta validar con muestra física)

Pecho en plano 60 cm · largo 78 cm · hombro a hombro 55.6 cm · manga 51 cm (46 de manga + puño de 5) ·
boca de manga 30 cm fruncida a un puño de 24 cm · cuello: 16 cm de ancho, canalé de 2.4 cm.
Malla de 14 mm, 260 cuadros de simulación, telas `cotton_jersey_knit` (cuerpo y mangas) y `rib_knit`
(cuello y puños), 8 mm de separación con el maniquí. La tela cae con los brazos del maniquí a 33° del
cuerpo y después bajan hasta 11°.

## Qué cambió en la v3

- **Fotos de estudio.** Antes las imágenes salían del visor web; ahora se renderizan en Blender con fondo sin
  fin, cajas de luz suave, contraluces y cámara de 85 mm, como una sesión de producto.
- **Cuello y puños cosidos.** Ya no van pintados: son piezas de canalé aparte, cosidas en la simulación.
  El puño frunce la boca de la manga y el cuello tiene su propio grosor.
- **Pose natural.** El maniquí baja los brazos durante la simulación y la tela los sigue; las mangas
  cuelgan y se arrugan como en una persona parada.
- **Espalda lisa.** En las primeras pruebas de esta versión la espalda salía con un pliegue al centro, de la
  cadera al bajo. No era la tela metida entre los glúteos del maniquí: al colocar la pieza para empezar la
  simulación, el programa la dejaba doblada sobre sí misma en esa franja y ya nunca se abría. Ahora esa
  colocación se corrige antes de simular y la espalda cuelga limpia (revisado fila por fila con
  `revisar_sim.py`: ningún doblez).
- **Maniquí sin cabeza** como los de tienda, y además **fotos sin maniquí** ("fantasma").
- **Etiqueta tejida por dentro de la nuca**, visible por la abertura del cuello.
- La tela tiene pelusa y el tejido waffle ya no es una cuadrícula perfecta.

Lo de la v2 sigue: tela limpia en negro lavado, tinta separada de la foto, humo que da la vuelta a la prenda,
costuras a la vista con hilo lila, dobladillo y etiqueta del costado.

## Qué es real y qué no

- **Simulado:** la forma, la caída, los pliegues, cómo cuelgan las mangas, el fruncido de los puños y la
  posición del cuello. Tal como salió, sin retoque: por eso en la sisa del frente, donde cuelga el brazo,
  la tela hace un pliegue marcado (se ve en `fotos/tres-cuartos.jpg`).
- **Corregido antes de simular:** el punto de partida de la espalda en tres zonas. Una franja de 17.5 cm de
  ancho al centro, del bajo hasta 32 cm de alto (ahí la pieza nacía cruzada sobre sí misma), y un parche de
  unos 15 cm junto a cada sisa. Lo hace la herramienta sola, moviendo la tela 5 cm como mucho. La caída de
  esas zonas sí es simulada.
- **Pintado en la textura, con relieve:** las rayas del canalé, las costuras, los pespuntes, el dobladillo y
  la etiqueta del costado. El dobladillo no es un doblez real de tela.
- **Agregado en Blender:** la etiqueta de la nuca (un rectángulo apoyado en la cara interior, no cosido en
  la simulación), el corte del cuello del maniquí y la luz.
- **Aproximado:** el estampado sale de dos imágenes de concepto, no de un arte para imprimir, así que de cerca
  se ve suave. Lo que las imágenes no dejan ver (costados del cuerpo, parte de atrás de las mangas) lleva solo
  humo continuado del frente, no dibujo. La manga derecha de la espalda repite en espejo la estatua de la
  izquierda, porque la imagen la cortaba. El "Reliq" chico de la nuca se volvió a escribir (venía mal escrito).
- **El cuello** son dos piezas con la forma del escote; en fábrica suele ser una tira recta de canalé que se
  estira al coserla. La medida final es la misma, el patrón de corte no.
- **Maniquí:** es el cuerpo genérico de formfabric (MPFB2, licencia CC0), no una talla real de cliente.
- **Colores de la paleta:** leídos de la imagen en pantalla; para tela e hilo reales hay que elegirlos con muestrario.
- **No son fotos:** son imágenes generadas por computadora. No sirven como prueba de que la prenda existe.
