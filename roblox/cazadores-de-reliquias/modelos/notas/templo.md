# El Templo hundido del Guardián, por dentro (`templo_guardian.py` → `sal/Templo.glb/.json`)

14 piezas, 31 mallas, 14,046 triángulos, una textura de 1024×1024. La fachada (lo que se ve desde la selva) es de `hitos.py`.
Es el escenario de la imagen de referencia del dueño: piedra tibia, signos turquesa que brillan, oro, musgo y lianas; el agua y el fuego los pone el juego.

- `templo_guardian.py` escribe todo; `templo_guardian.py sal Pieza,Pieza` escribe sólo ésas en `sal/Templo_tmp/` (pruebas).
- `fotos_templo_guardian.py <salida.png> Pieza[:giro],…` las retrata con un jugador al lado; con `piso`, el patio desde arriba y con la cámara del juego.
- El piso (`SueloG`) se pinta en el mismo archivo, pero viaja en el modelo `Suelos` (`suelos.py`), junto con el de la fortaleza.

## Medidas (studs del juego; frente −Z, y = 0 el suelo)

| Pieza | ancho × alto × fondo | triángulos | x | y | z | luces |
|---|---|---|---|---|---|---|
| RostroG | 80.0 × 97.0 × 29.0 | 1204 | -40.0 … 40.0 | 0.0 … 97.0 | -7.0 … 22.0 | `#FFC64A` `#FFF0B4` `#22E6D2` `#2E7CFF` `#9ADFFF` |
| ManoG | 22.5 × 27.5 × 14.5 | 506 | -12.5 … 10.0 | 0.0 … 27.5 | -7.0 … 7.5 | `#22E6D2` |
| ManoGB | 22.5 × 27.5 × 14.5 | 506 | -10.0 … 12.5 | 0.0 … 27.5 | -7.0 … 7.5 | `#22E6D2` |
| LadoG | 171.0 × 60.5 × 35.0 | 1452 | -88.0 … 83.0 | 0.0 … 60.5 | -3.5 … 31.5 | `#22E6D2` `#FFC64A` `#FFF0B4` |
| LadoGB | 174.0 × 54.0 × 34.5 | 1234 | -86.0 … 88.0 | 0.0 … 54.0 | -3.0 … 31.5 | `#22E6D2` `#FFC64A` |
| PilarG | 11.3 × 46.0 × 13.0 | 650 | -5.3 … 6.0 | 0.0 … 46.0 | -8.0 … 5.0 | `#22E6D2` |
| PilarGB | 10.0 × 34.0 × 13.0 | 368 | -5.0 … 5.0 | 0.0 … 34.0 | -8.0 … 5.0 | `#22E6D2` |
| IdoloG | 16.0 × 22.0 × 11.3 | 426 | -8.0 … 8.0 | 0.0 … 22.0 | -5.8 … 5.5 | `#22E6D2` `#FFC64A` `#FFF0B4` |
| RaizColosoG | 85.9 × 103.8 × 29.4 | 3194 | -39.9 … 46.0 | -2.1 … 101.6 | -101.4 … -72.0 |  |
| RaizCeibaG | 47.7 × 68.0 × 43.4 | 1264 | -105.0 … -57.3 | -2.1 … 65.9 | -65.3 … -21.9 |  |
| RaizPortalG | 101.0 × 64.6 × 29.4 | 2072 | -68.8 … 32.2 | -2.2 … 62.4 | 63.0 … 92.4 |  |
| RaizCaidoG | 19.0 × 17.8 × 13.0 | 116 | 78.3 … 97.2 | -1.7 … 16.1 | 38.1 … 51.2 |  |
| OrillaG | 34.8 × 4.3 × 4.8 | 142 | -17.5 … 17.3 | 0.0 … 4.3 | -2.5 … 2.3 |  |
| NenufarG | 10.3 × 0.3 × 8.5 | 174 | -5.0 … 5.3 | 0.0 … 0.3 | -4.5 … 4.0 |  |
| SueloG | 160.0 × 0.3 × 170.0 | 2714 | -80.0 … 80.0 | 0.0 … 0.2 | -78.0 … 92.0 | `#22E6D2` `#FFC64A` `#FFF0B4` |

- `ManoGB` es `ManoG` en espejo y `PilarGB`, el pilar roto. `RostroG` va al fondo con su puerta azul; sus dos braseros los prende el juego en (±18.5, 7, 2.6).
- Las raíces (`Raiz…G`) están en coordenadas del patio, no de la pieza: se ponen en el centro del templo sin moverlas.
- Lo que baja de y = 0 va enterrado a propósito.

## Lo que tiene que ser igual en el juego

`RAICES` y `REGIONES` son las mismas tablas de `src/server/EscenarioTemplo.luau`: el programa las compara al escribir y se detiene si alguna cambió de un solo lado.
El piso mide 0.22 de alto y sus luces llegan a 0.26: más arriba se encimarían con los avisos de los ataques (la huella está a 0.30).

## Decisiones

- **Frío lo del Guardián, tibio lo demás**: el rostro, las manos y las gradas de donde salen son de piedra de luna; los muros, los pilares y los ídolos, de la piedra del templo. Así se sabe qué es él.
- **El musgo se pinta antes que los signos**: al revés los tapaba y el templo se quedaba mudo.
- **El núcleo del relieve del guardián es cuadrado**: con cuatro cuadritos salidos parecía una cruz.
- Sin meandros ni remolinos de cuatro brazos: espirales cuadradas sueltas, siempre en espejo.
