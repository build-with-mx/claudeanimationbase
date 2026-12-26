# La Tumba del Faraón Maldito (`tumba.py` y `egipto.py` → `sal/Tumba.glb/.json`)

41 piezas, 52 mallas, 13,354 triángulos, una textura de 1024×1024.

- `tumba.py` escribe todo; `tumba.py sal Pieza,Pieza` escribe sólo ésas en `sal/Tumba_tmp/` (pruebas).
- `egipto.py` dibuja lo pintado (dioses de perfil, la barca del sol, escarabajos, ojos de Horus, jeroglíficos) con polígonos y letras; `egipto.py hoja.png` saca la hoja de muestra.
- `fotos_tumba.py <salida.png> Pieza[:giro],…` las retrata con un jugador al lado.

## Medidas (studs del juego; frente −Z, y = 0 el suelo)

| Pieza | ancho × alto × fondo | triángulos | x | y | z | luces |
|---|---|---|---|---|---|---|
| MuroAnubis | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroHorus | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroRey | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroIsis | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroBarca | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroAlas | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MuroNicho | 17.0 × 30.5 × 0.5 | 6 | -8.5 … 8.5 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| FrisoT | 17.0 × 13.8 × 1.3 | 10 | -8.5 … 8.5 | 0.0 … 13.8 | -1.3 … 0.0 |  |
| PilastraT | 3.5 × 44.0 × 1.8 | 30 | -1.8 … 1.8 | 0.0 … 44.0 | -1.8 … 0.0 |  |
| PuertaSol | 14.0 × 16.8 × 1.8 | 78 | -7.0 … 7.0 | 0.0 … 16.8 | -1.8 … 0.0 | `#FFC45A` |
| PuertaRey | 14.0 × 16.8 × 1.8 | 78 | -7.0 … 7.0 | 0.0 … 16.8 | -1.8 … 0.0 |  |
| TapaFaraon | 16.5 × 40.0 × 8.0 | 726 | -8.3 … 8.3 | 0.0 … 40.0 | -8.0 … 0.0 | `#2CC858` |
| AtaudT | 8.0 × 19.0 × 3.8 | 406 | -4.0 … 4.0 | 0.0 … 19.0 | -3.8 … 0.0 |  |
| BasaT | 7.5 × 5.0 × 11.3 | 312 | -3.8 … 3.8 | 0.0 … 5.0 | -3.8 … 7.5 |  |
| PilarRey | 7.5 × 35.0 × 8.5 | 350 | -3.8 … 3.8 | 3.0 … 38.0 | -4.8 … 3.8 |  |
| PilarAnubis | 7.5 × 35.0 × 8.8 | 292 | -3.8 … 3.8 | 3.0 … 38.0 | -5.0 … 3.8 | `#FFC45A` |
| SolAlado | 74.0 × 14.8 × 3.0 | 1320 | -37.0 … 37.0 | -9.8 … 5.0 | -3.0 … 0.0 | `#FFC45A` |
| SolChico | 24.5 × 7.3 × 2.5 | 704 | -12.3 … 12.3 | -4.8 … 2.5 | -2.5 … 0.0 | `#FFC45A` |
| AnubisT | 13.0 × 33.0 × 12.3 | 510 | -6.5 … 6.5 | 0.0 … 33.0 | -6.8 … 5.5 | `#FFC45A` |
| CajaFaraon | 17.0 × 35.3 × 4.5 | 24 | -8.5 … 8.5 | 0.0 … 35.3 | -4.5 … 0.0 | `#2CC858` |
| GradasT | 31.0 × 4.0 × 15.5 | 44 | -15.5 … 15.5 | 0.0 … 4.0 | -15.5 … 0.0 |  |
| MuroAngosto | 12.0 × 30.5 × 0.5 | 6 | -6.0 … 6.0 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| EsquinaT | 6.5 × 30.5 × 0.5 | 6 | -3.3 … 3.3 | 0.0 … 30.5 | -0.5 … 0.0 |  |
| MontonA | 24.0 × 12.4 × 18.0 | 2590 | -12.0 … 12.0 | -0.4 … 12.0 | -12.0 … 6.0 |  |
| MontonB | 18.0 × 9.3 × 13.0 | 1240 | -9.0 … 9.0 | -0.3 … 9.0 | -9.0 … 4.0 |  |
| CofreT | 11.4 × 8.0 × 10.0 | 240 | -5.6 … 5.8 | -0.1 … 7.9 | -5.2 … 4.8 |  |
| VasosT | 14.9 × 6.4 × 6.4 | 608 | -9.7 … 5.2 | -0.2 … 6.3 | -4.0 … 2.4 |  |
| DunaT | 16.0 × 3.5 × 11.0 | 286 | -8.0 … 8.0 | 0.0 … 3.5 | -8.0 … 3.0 |  |
| PisoT | 54.0 × 0.3 × 32.0 | 730 | -27.0 … 27.0 | 0.0 … 0.3 | -16.0 … 16.0 | `#FFC45A` |
| CaminoT | 17.0 × 0.3 × 15.0 | 10 | -8.5 … 8.5 | 0.0 … 0.3 | -7.5 … 7.5 |  |
| LosasT | 24.0 × 0.3 × 24.0 | 10 | -12.0 … 12.0 | 0.0 … 0.3 | -12.0 … 12.0 |  |
| LosasTB | 24.0 × 0.3 × 24.0 | 10 | -12.0 … 12.0 | 0.0 … 0.3 | -12.0 … 12.0 |  |
| SelloT | 23.0 × 0.3 × 3.5 | 10 | -11.5 … 11.5 | 0.0 … 0.3 | -1.8 … 1.8 | `#2CC858` |
| CieloT | 25.0 × 0.3 × 25.0 | 10 | -12.5 … 12.5 | 0.0 … 0.3 | -12.5 … 12.5 |  |
| PilonT | 25.3 × 51.5 × 9.8 | 258 | -14.5 … 10.8 | 0.0 … 51.5 | -5.8 … 4.0 |  |
| PilonTB | 25.3 × 51.5 × 9.8 | 258 | -10.8 … 14.5 | 0.0 … 51.5 | -5.8 … 4.0 |  |
| PortalT | 32.5 × 34.5 × 9.8 | 98 | -16.3 … 16.3 | 0.0 … 34.5 | -5.3 … 4.5 |  |
| ObeliscoT | 4.5 × 27.0 × 4.5 | 144 | -2.3 … 2.3 | 0.0 … 27.0 | -2.3 … 2.3 | `#FFC45A` |
| PebeteroT | 5.0 × 4.8 × 5.0 | 320 | -2.5 … 2.5 | 0.0 … 4.8 | -2.5 … 2.5 |  |
| CuencoT | 5.0 × 2.3 × 5.0 | 228 | -2.5 … 2.5 | 0.0 … 2.3 | -2.5 … 2.5 |  |
| PasilloT | 23.0 × 20.0 × 0.5 | 6 | -11.5 … 11.5 | 0.0 … 20.0 | -0.5 … 0.0 |  |
| PasilloTB | 23.0 × 20.0 × 0.5 | 6 | -11.5 … 11.5 | 0.0 … 20.0 | -0.5 … 0.0 |  |

- Lo que va contra un muro tiene la espalda en z = 0 y no tiene caras atrás.
- `PilarRey` y `PilarAnubis` se paran sobre `BasaT` (por eso empiezan en y = 3); el tazón de fuego de la basa queda en z = +5.
- `CieloT` va volteado, con las estrellas hacia abajo. `SolAlado` y `SolChico` tienen su origen en el centro del sol.
- `PilonTB` y `PasilloTB` son los espejos de `PilonT` y `PasilloT`: en las tumbas de verdad los jeroglíficos también se voltean, para mirar hacia la puerta.

## Decisiones

- **Pintada de piso a techo**: es la única sala cerrada, y casi todo lo que ve la cámara son muros. Zócalo de colores, escena, friso de cobras y cielo de noche.
- **La pintura está vieja** (pedazos de yeso caídos, grietas, polvo al pie): sin eso parecía papel tapiz.
- **Estrellas de cinco puntas**, como las de las tumbas; con cuatro parecían cruces. El anj se usa con su lazo bien abierto.
- **La máscara del rey** lleva la raya del ojo corta: con el marco oscuro completo parecía que usaba lentes.
- Los montones de oro son lo que más triángulos lleva (3,830 entre los dos): se repiten las mismas piezas, no se hacen más.
