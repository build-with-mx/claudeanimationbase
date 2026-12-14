# Reliq · térmica en 3D (prueba)

La manga larga térmica como prenda 3D de verdad: patrón de 4 piezas (frente, espalda y dos mangas)
cosido y dejado caer sobre un maniquí con la simulación de tela de formfabric, con el estampado de las
imágenes aprobadas (`../frente-v2.jpg` y `../espalda-v1.jpg`).

| Archivo | Qué es |
|---------|--------|
| `visor.html` | Visor para girar la prenda. Un solo archivo, abre en computadora y celular, sin internet. |
| `giro.mp4` | Video de una vuelta completa (6 s, 1080×1080). |
| `hoja-3d.jpg` | Hoja resumen: frente, tres cuartos, espalda y cuatro detalles. |
| `fotos/` | Las vistas sueltas. |
| `prenda.glb` | El modelo 3D con su textura (para Blender, visores web, etc.). Medidas en metros. |
| `textura.jpg` | El estampado ya acomodado sobre el patrón (2048 px). |
| `patron.json` | Medidas y contorno de cada pieza en milímetros. |
| `prenda.ffbrc` | El proyecto de formfabric (patrón, costuras y tela) para abrirlo y seguir editando. |

Cómo se hizo y cómo repetirlo con otra prenda: `../../herramientas/prenda3d/LEEME.md`.

## Medidas usadas (propuesta, falta validar con muestra física)

Pecho en plano 60 cm · largo 78 cm · hombro a hombro 55.6 cm · manga 51 cm (con puño de 5 cm) ·
contorno de puño 24 cm · cuello: 16 cm de ancho, rib de 2.4 cm. Malla de 14 mm, 150 cuadros,
tela `cotton_jersey_knit`, 12 mm de separación con el maniquí.

## Qué es real y qué no

- **Simulado:** la forma, la caída, los pliegues y cómo cuelgan las mangas.
- **Pintado en la textura:** el rib del cuello y de los puños (no son piezas cosidas aparte), las costuras.
- **Rehecho a mano en la malla:** los últimos 8 cm de cada manga. En la simulación chocaban con la mano
  del maniquí y se arrugaban; se reconstruyen como tubo limpio.
- **Aproximado:** el estampado sale de dos imágenes de concepto, no de un arte para imprimir. Lo que las
  imágenes no dejan ver (costados, bajo de las mangas) está relleno con tela lisa y humo suave. La manga
  derecha de la espalda repite en espejo la estatua de la izquierda, porque la imagen la cortaba.
  El "Reliq" chico de la nuca se volvió a escribir (en la imagen venía mal escrito).
- **Pendiente:** los pliegues que traían las fotos siguen "pintados" en la textura; con un arte plano
  de verdad se verían más limpios.
