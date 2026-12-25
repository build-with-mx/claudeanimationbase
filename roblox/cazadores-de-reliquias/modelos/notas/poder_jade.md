# PoderJade — las piezas de ataque del Dragón de Jade

Kit de cubos puestos a mano (`poder_jade.py`; se conecta en `en_cubos.KITS["PoderJade"]`). Se arma con `python poder_jade.py` → `sal/PoderJade.glb/.json/_color.png`.
`python poder_jade.py solo PiezaA,PiezaB` arma sólo esas en `sal/PoderJade_prueba.*`.
Fotos: `sal/PoderJade_hoja.png` (cada pieza con todas sus mallas de luz) y `sal/PoderJade_siluetas.png` (frente, lado, diagonal, arriba y picada de cada una).

14 piezas, 36 mallas, 12,000 triángulos, textura de 256×256. Frente −Z, medidas en studs.

## Colores
- **Luz en grises marcados**, una malla por tono: la primera lleva el nombre de la pieza y las demás `_luz`, `_luz2` (el color de cada una viene en el `.json`):
  `#FEFEFF` = 1 (casi blanco), `#BEBEBF` = 0.75 (claro), `#7F7F80` = 0.5 (el color vivo), `#404041` = 0.25 (hondo). El juego las pinta de jade (`#4DFFC0` / `#D8FFF0`) en calma y de violeta (`#B070FF` / `#F0E0FF`) en furia.
- **Textura** (sólo `CristalJade*` y `OlaNube`): jade muy pálido, casi neutro, para bañarlo con el color del poder. En esas piezas la malla con nombre de pieza es la de textura y `_luz` la veta o la greca encendida.

## Piezas (medida real X × Y × Z, origen)

| Pieza | Mide | Cubo | Triángulos / mallas | Origen | Qué es |
|---|---|---|---|---|---|
| `CristalJadeA` | 5.0 × 7.0 × 4.5 | 0.5 | 292 / 2 | centro, en el piso | cinco cristales inclinados a −Z; textura + veta 0.75 |
| `CristalJadeB` | 6.0 × 11.0 × 5.5 | 0.5 | 464 / 2 | centro, en el piso | seis cristales |
| `CristalJadeC` | 7.0 × 15.0 × 6.5 | 0.5 | 640 / 2 | centro, en el piso | siete cristales; la aguja mayor mide 15 |
| `NubeFuegoA` | 4.2 × 4.55 × 4.2 | 0.35 | 622 / 3 | centro, en el piso | una lengua con rizo de nube, cruzada con otra baja |
| `NubeFuegoB` | 6.0 × 7.0 × 6.0 | 0.5 | 614 / 3 | centro, en el piso (x de −3.5 a 2.5) | lengua mayor con rizo y tres menores |
| `NubeFuegoC` | 9.0 × 11.0 × 7.0 | 0.5 | 1,200 / 3 | centro, en el piso | lengua mayor con rizo gordo y cuatro menores |
| `GarraOla` | 20.0 × 8.5 × 4.5 | 0.5 | 1,410 / 3 | centro, en el piso (z de −2.5 a 2.0) | tres medias lunas paralelas, filo blanco a −Z |
| `OlaNube` | 16.0 × 7.0 × 6.0 | 0.5 | 556 / 2 | centro, en el piso | tres hileras de lomos de nube con greca encendida |
| `PerlaAura` | 8.0 × 6.5 × 8.0 | 0.5 | 1,220 / 3 | **el centro de la perla** (y de −3.0 a 3.5) | seis llamitas enroscadas; el hueco libre mide más de 6 studs de ancho |
| `ColumnaPerla` | 8.0 × 26.0 × 8.0 | 0.5 | 2,150 / 3 | centro, en el piso | tubo hueco (radio 2.5), dos cintas (radio 3.3) y corona en la base |
| `PlumaJade` | 1.63 × 0.65 × 6.5 | 0.325 | 124 / 2 | su centro | cañón blanco y barbas del color vivo; punta en z = −3.25 |
| `OndaCampana` | 20.0 × 2.0 × 20.0 | 0.5 | 988 / 2 | centro, en el piso | aro de radio 9–10 en 24 tramos con almena |
| `EspiralA` | 10.0 × 9.0 × 9.0 | 0.5 | 822 / 3 | centro, en el piso | dos hilos, radio 5 abajo → 3 arriba |
| `EspiralB` | 10.0 × 9.0 × 9.0 | 0.5 | 898 / 3 | centro, en el piso | dos hilos, radio 3 abajo → 5 arriba |

Topes: grandes ≤ 2,500 (`CristalJadeC`, `NubeFuegoB/C`, `GarraOla`, `OlaNube`, `PerlaAura`, `ColumnaPerla`, `OndaCampana`), chicas ≤ 900 (las demás). Todas cumplen.

## Cómo se encadenan
- **Cristales en fila** (ataque 4): uno cada 6 studs sobre el carril, alternando A, B, C (o creciendo A → B → C al alejarse). Ya vienen inclinados a −Z: se gira la pieza para que −Z apunte hacia donde corre el carril. Brotan con escala Y 0 → 1.15 → 1.
- **Aliento y charco**: `NubeFuegoC` donde pega el chorro, `NubeFuegoB` y `A` regadas sobre las casillas que quedan ardiendo (giro en Y al azar: están cruzadas, se leen igual de cualquier lado). Parpadeo: escala Y 0.85–1.15.
- **Zarpazo**: `GarraOla` nace en la mano y vuela a −Z (su −Z hacia el blanco); se puede estirar en X hasta 1.3 sin que se note.
- **Ola de nubes**: `OlaNube` una junto a otra **cada 15 studs en X** (mide 16: los dos lados se enciman un stud con cubos idénticos, el dibujo se repite cada 15). Corre hacia −Z; para la onda del mazazo se ponen cuatro en cuadro.
- **Perla**: `PerlaAura` con su origen en el centro de la perla; gira en Y (las llamitas suben en el sentido contrario a las agujas visto desde arriba; girarla hacia el otro lado se ve como que «se enrosca»). Encima, `ColumnaPerla` con el origen en el piso bajo la perla cuando descarga.
- **Plumas**: `PlumaJade` sueltas, −Z hacia adelante; van bien en abanico de 5 o 7.
- **Campana**: `OndaCampana` crece cambiando la escala en X y Z (radio 10 × escala); el alto no se escala. Los huecos entre tramos son parejos, así que no se nota el giro: no hace falta girarla.
- **Espirales**: `EspiralA` (se cierra al subir) para lo que absorbe o carga; `EspiralB` (se abre al subir) para lo que estalla. Una encima de otra (B sobre A, a y + 9) hacen un reloj de arena. Giran en Y.

## Lo flojo
- `NubeFuegoA/B` son chicas para lo que quieren dibujar: el rizo se lee de frente, de lado se ve más como una flama gorda.
- `NubeFuegoA` mide 4.2 × 4.55 (no 5 × 5) y `PerlaAura` 8 × 6.5 × 8 (no 9 × 9 × 9); `CristalJadeA/B/C` quedaron medio stud más cortos en Z.
- `PerlaAura` son seis llamitas sueltas, no un aro cerrado: girando se ve aro.
