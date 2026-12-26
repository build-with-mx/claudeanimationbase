# La fortaleza del Señor de la Guerra (`fortaleza.py` → `sal/Fortaleza.glb/.json/_color.png`)

19 piezas, 31 mallas, 8,864 triángulos, una sola textura de 1024×1024, 1.1 MB.

- `fortaleza.py` (sin nada) escribe todo en `sal/`; `fortaleza.py sal Pieza,Pieza` escribe sólo esas en `sal/Fortaleza_tmp/` (pruebas); `fortaleza.py revisar [tmp]` mide el .glb ya escrito.
- `fotos_fortaleza.py hoja|fondo|entrada|lados` hace las fotos oficiales; `pieza|cerca|lejos|silueta Nombre [tmp]` las de trabajo.

## Medidas (studs del juego; frente −Z, y = 0 el suelo)

| Pieza | Triángulos / tope | ancho × alto × fondo | x | y | z |
|---|---|---|---|---|---|
| Ciudadela | 1,940 / 2,600 | 73.1 × 91.9 × 22.8 | ±36.6 | 0…91.9 | −22.8…0 |
| Eclipse | 594 / 900 | 97.0 × 98.0 × 2.0 | −50…47 | 0…98 | −2…0 |
| MurallaF | 212 / 260 | 20 × 48 × 5 | ±10 | 0…48 | −5…0 |
| MurallaFB | 304 / 320 | 20 × 48 × 5 | ±10 | 0…48 | −5…0 |
| TorreF | 594 / 700 | 24 × 66 × 24 | ±12 | 0…66 | ±12 |
| TorreFTramo | 94 / 200 | 19.9 × 24 × 20.9 | ±10 | 0…24 | ±10.5 |
| BocaLava | 530 / 600 | 15.5 × 15.2 × 8 | ±7.8 | −3…12.2 | −8…0 |
| Pendon | 58 / 160 | 9 × 28 × 0.8 | ±4.5 | −28…0 | −0.85…−0.1 |
| PuertaF | 1,422 / 1,600 | 59 × 52 × 16.9 | ±29.5 | 0…52 | ±8.45 |
| PuenteF | 10 / 200 | 22 × 0.6 × 20 | ±11 | 0…0.6 | ±10 |
| Catapulta | 584 / 650 | 19.9 × 17.1 × 28.8 | −10.2…9.7 | −0.3…16.8 | −18.1…10.7 |
| TorreAsedio | 800 / 800 | 17.6 × 49.4 × 20.3 | −8.7…8.9 | −0.3…49.1 | −12.3…8 |
| Arcos | 568 / 700 | 52.9 × 52.8 × 10.2 | −26.9…26 | −0.8…52 | −4.8…5.4 |
| ArmasF | 372 / 380 | 11.3 × 13.3 × 7.3 | −5.6…5.8 | −0.6…12.6 | −3.6…3.8 |
| ParapetoF | 150 / 220 | 10.2 × 7.8 × 3.9 | −5…5.2 | −0.2…7.6 | ±1.95 |
| EstandarteF | 162 / 260 | 12.3 × 35.8 × 3.1 | −6.1…6.2 | −0.3…35.4 | −1.4…1.6 |
| BraseroF | 156 / 160 | 6 × 6.6 × 6 | ±3 | 0…6.6 | ±3 |
| EmblemaF | 304 / 700 | 46 × 0.32 × 46 | ±23 | 0…0.32 | ±23 |
| PlacaF | 10 / 40 | 32 × 0.3 × 32 | ±16 | 0…0.3 | ±16 |

Lo que baja de y = 0 (hasta 0.8) son islotes, montones de ceniza y piedras ladeadas: van enterrados a propósito.

## Luces (`_luz`, sin textura, color sólido)

`Ciudadela_luz`, `MurallaF_luz`, `TorreF_luz`, `PuertaF_luz`, `BraseroF_luz`, `BocaLava_luz2`: `#FF6A1A` · `Ciudadela_luz2`, `BraseroF_luz2`, `BocaLava_luz`: `#FF9A2A` · `Eclipse_luz`: `#FF9C42` · `Eclipse_luz2`: `#C8401E` · `EmblemaF_luz`: `#B23A14`.

## Lo que pone el juego

- **Fuego** (la pieza sólo trae carbones): Ciudadela en (±17, 14, −18.75), con la orilla del tazón a y = 14 y los carbones hasta 14.5. BraseroF en (0, 6.1, 0), con los carbones hasta 6.6.
- **Cortina de lava** de `BocaLava`: desde z = −3. El labio llega a z = −3.4 a y = 0 y la barba se mete hacia atrás, así que la cortina cae por delante sin chocar.
- **Paso** de `PuertaF`: libre x −12…12, y 0…23, de punta a punta. Las púas del rastrillo acaban en y = 23.5 y las del zócalo llegan a z = ±8.45 (|x| de 15 a 26).
- `PlacaF` se puede girar de a 90° y poner en cualquier orden: las grietas cruzan las cuatro orillas en ±5.5 y las manchas de las orillas son iguales.

## Cómo se pone

- Todo mira a −Z; en los bloques el fondo mira a +Z: **girar 180° más**, también `EmblemaF` (se lee derecho desde −Z).
- `Pendon` del fondo: (±28.5, 46, −76.15). Con z = −78 queda enterrado en la muralla.
- `Eclipse`: su origen es el centro de la BASE (el disco queda 50 más arriba). Se ve desde la selva por encima de los riscos, como un sol negro: sirve de punto de referencia.
- `MurallaF/FB` casan entre ellas por las dos orillas (mismo perfil hasta y = 42.9; más arriba sólo hay almenas, metidas de la orilla) y tienen costados y espalda, porque a los lados de la entrada se ven por fuera.

## Lo flojo

- `Eclipse`: desde la entrada lo tapan en parte la Ciudadela y la torre de (72, −84). Es cosa de dónde se pone, no de la pieza.
- `PuenteF` y `PlacaF` son planas (todo pintado): con la cámara muy pegada se les nota.
- `TorreAsedio` está justo en su tope (800) y `ArmasF`, `BraseroF` y `MurallaFB` casi: para agregarles algo hay que quitar algo.
- La textura está llena (98 % del alto usado): una pieza nueva necesitaría otra hoja o bajar detalle.
- `Ciudadela`, `BocaLava`, `Pendon` y `Eclipse` no tienen caras atrás: sólo se ven bien por delante.

## El piso (`suelos.py` → `sal/Suelos.glb`)

`Suelos` lleva los dos pisos grandes: `SueloF`, la plataforma partida de la fortaleza con el emblema en el centro y las grietas encendidas, y `SueloG`, el patio del Guardián (ver `templo.md`).

| Pieza | ancho × alto × fondo | triángulos | x | y | z | luces |
|---|---|---|---|---|---|---|
| SueloF | 140.0 × 0.5 × 132.0 | 1042 | -70.0 … 70.0 | 0.0 … 0.5 | -67.0 … 65.0 | `#B23A14` |

Las placas de `SueloF` salen de la tabla `PLACAS` de `src/server/EscenarioGuerra.luau`: si cambian allá, hay que volver a correr `suelos.py`. `fotos_suelos.py <salida.png> [Pieza]` lo retrata.
