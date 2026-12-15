# Cruces góticas · chamarra Reliq

Doce cruces góticas sueltas, en rojo vino, para colocar donde quieras en la chamarra (Illustrator).
Miden 20 cm de alto (el ancho varía) y están a 300 dpi, así que se pueden achicar sin perder calidad.

| # | Nombre | Qué es |
|---|---|---|
| 01 | flordelis | puntas de flor de lis con collares, bisel tallado y rombo al centro |
| 02 | trebol | puntas de trébol gótico y una ventana de cuatro lóbulos al centro |
| 03 | ojival | brazos con punta de arco gótico y un medallón calado al centro |
| 04 | calada | hueca como vitral: ventanas de arco y rosetón |
| 05 | pinaculo | alta y delgada, con hojas enroscadas en los bordes |
| 06 | patriarcal | de doble travesaño, con puntas de lanza y rombos tallados |
| 07 | punal | la parte de abajo es una daga |
| 08 | facetada | muy afilada, con púas y aristas como metal |
| 09 | resplandor | con rayos detrás y estrellas caladas |
| 10 | forja | rizos de herrería antigua y flor al centro |
| 11 | corazon | sagrado corazón con llama y cruz en una mandorla |
| 12 | goteo | gotas que escurren del travesaño |

## Archivos

- `png/cruz-NN-nombre.png`: vino con contorno casi negro, **fondo transparente**, 300 dpi.
- `png/cruz-NN-nombre-sin-contorno.png`: solo vino (una tinta), fondo transparente, 300 dpi.
- `svg/cruz-NN-nombre.svg` y `.pdf`: vector a tamaño real con dos capas, `contorno` y `vino`.
  Si ocultas la capa `contorno` queda la versión de una tinta.
- `vistas/`: vistas previas sobre gris y sobre negro, y `hoja-cruces-gris.png` / `-negro.png` con las 12.

Los PNG tienen la orilla dura (sin píxeles medio transparentes), como lo piden DTF y DTG.

## En Illustrator

- **Archivo › Colocar** el PNG: ya trae el fondo transparente, no hay que quitar nada.
- Para cambiar el color o escalar a cualquier tamaño, mejor abre el **SVG o PDF** (es vector).
- Si achicas una cruz a menos de 8 cm, usa la versión sin contorno: el contorno se vuelve muy delgado.

## Volver a generarlas

    python3 marca/linea/reliq-chamarra/graficos/cruces/cruces_a.py      # cruces 1 a 6 (o solo: ... 3 5)
    python3 marca/linea/reliq-chamarra/graficos/cruces/cruces_b.py      # cruces 7 a 12
    python3 marca/linea/reliq-chamarra/graficos/cruces/hoja.py          # hoja de muestra

Usan `marca/linea/herramientas/graficos/` (dibujo en máscara y trazado a curvas Bézier).
