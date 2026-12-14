# Reliq · térmica en 3D (prototipo v2)

La manga larga térmica como prenda 3D de verdad: patrón de 4 piezas (frente, espalda y dos mangas)
cosido y dejado caer sobre un maniquí con la simulación de tela de formfabric, con el estampado de las
imágenes aprobadas (`../frente-v2.jpg` y `../espalda-v1.jpg`) rehecho por capas sobre una tela limpia.

| Archivo | Qué es |
|---------|--------|
| `visor.html` | Visor para girar la prenda. Un solo archivo, abre en computadora y celular, sin internet. |
| `giro.mp4` | Video de una vuelta completa (6 s, 1080×1080). |
| `hoja-3d.jpg` | Hoja de presentación: frente, espalda, tres cuartos, tres detalles, paleta, detalles de confección y medidas. |
| `hoja.json` | Los textos de esa hoja (para cambiarlos sin tocar el diseño). |
| `fotos/` | Las vistas sueltas. |
| `prenda.glb` | El modelo 3D con su textura y su relieve (para Blender, visores web, etc.). Solo la prenda, sin maniquí. Medidas en metros. |
| `textura.jpg` | El estampado ya acomodado sobre el patrón (2048 px). |
| `patron.json` | Medidas y contorno de cada pieza en milímetros. |
| `prenda.ffbrc` | El proyecto de formfabric (patrón, costuras y tela) para abrirlo y seguir editando. |

Cómo se hizo y cómo repetirlo con otra prenda: `../../herramientas/prenda3d/LEEME.md`.

## Medidas usadas (propuesta, falta validar con muestra física)

Pecho en plano 60 cm · largo 78 cm · hombro a hombro 55.6 cm · manga 51 cm (con puño de 5 cm) ·
contorno de puño 24 cm · cuello: 16 cm de ancho, rib de 2.4 cm. Malla de 14 mm, 150 cuadros,
tela `cotton_jersey_knit`, 12 mm de separación con el maniquí.

## Qué cambió en la v2

- **Tela nueva y limpia.** Antes la foto iba pegada con sus arrugas y su luz; ahora la tinta se separa de
  la foto y se pasa a un negro lavado parejo, con desgaste en costuras y orillas.
- **Tejido waffle con relieve**, y la tinta se asienta en él (entra menos al fondo de cada cuadro).
- **El estampado da la vuelta:** el humo del bajo sigue por los costados hasta la espalda y alrededor de las mangas.
- **Confección:** cuello de canalé lila, puños de canalé, costuras de hombro y sisa a la vista con hilo lila,
  dobladillo de doble pespunte, etiqueta tejida en el costado.
- **Se muestra puesta** en un maniquí tipo busto (en el visor se quita con el botón «Maniquí»).
- **Hoja de presentación** diseñada, con paleta, detalles y medidas.

## Qué es real y qué no

- **Simulado:** la forma, la caída, los pliegues y cómo cuelgan las mangas.
- **Pintado en la textura, con relieve:** el canalé del cuello y de los puños (no son piezas cosidas aparte),
  las costuras, los pespuntes, el dobladillo y la etiqueta.
- **Rehecho a mano en la malla:** los últimos 8 cm de cada manga. En la simulación chocaban con la mano
  del maniquí y se arrugaban; se reconstruyen como tubo limpio.
- **Aproximado:** el estampado sale de dos imágenes de concepto, no de un arte para imprimir, así que de cerca
  se ve suave. Lo que las imágenes no dejan ver (costados del cuerpo, parte de atrás de las mangas) lleva solo
  humo continuado del frente, no dibujo. La manga derecha de la espalda repite en espejo la estatua de la
  izquierda, porque la imagen la cortaba. El "Reliq" chico de la nuca se volvió a escribir (venía mal escrito).
- **Maniquí:** es el cuerpo genérico de formfabric (MPFB2, licencia CC0), no una talla real de cliente.
- **Colores de la paleta:** leídos de la imagen en pantalla; para tela e hilo reales hay que elegirlos con muestrario.
