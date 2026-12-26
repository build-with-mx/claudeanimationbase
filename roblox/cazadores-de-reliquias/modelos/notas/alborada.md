# La cima de Alba, la Espada Viviente (`alborada.py` → `sal/Alborada.glb/.json`)

29 piezas, 42 mallas, 22,372 triángulos, una textura de 1024×1024.
La idea: toda la cima de la torre es un reloj de sol y la espada era su aguja. Cuando despertó, se arrancó del centro; alrededor quedaron las armas de quienes lo intentaron.

- `alborada.py` escribe todo; `alborada.py sal Pieza,Pieza` escribe sólo ésas en `sal/Alborada_tmp/` (pruebas).
- `fotos_alborada.py <salida.png> Pieza[:giro],…` las retrata con un jugador al lado; con `piso`, el reloj desde arriba y con la cámara del juego; con `escena`, todo en su lugar (`datos/alborada_lugares.json`).

## Medidas (studs del juego; frente −Z, y = 0 el suelo)

| Pieza | ancho × alto × fondo | triángulos | x | y | z | luces |
|---|---|---|---|---|---|---|
| SueloAlba | 144.0 × 0.3 × 144.0 | 1748 | -72.0 … 72.0 | 0.0 … 0.3 | -72.0 … 72.0 | `#FF8FA3` `#FFC27A` |
| ZocaloAlba | 6.8 × 1.0 × 6.8 | 164 | -3.5 … 3.3 | 0.0 … 1.0 | -3.3 … 3.5 | `#FF8FA3` |
| CascoteAlbaA | 4.7 × 4.3 × 4.0 | 54 | -2.3 … 2.4 | -1.3 … 3.0 | -2.0 … 2.0 |  |
| CascoteAlbaB | 5.1 × 3.1 × 4.0 | 62 | -2.6 … 2.5 | -1.3 … 1.9 | -2.0 … 2.0 |  |
| MuroAlbaA | 18.3 × 14.0 × 6.0 | 992 | -9.3 … 9.0 | 0.0 … 14.0 | -3.5 … 2.5 | `#FFC27A` |
| MuroAlbaB | 19.5 × 8.3 × 5.5 | 1020 | -9.5 … 10.0 | 0.0 … 8.3 | -3.0 … 2.5 |  |
| ColumnaAlba | 11.0 × 28.3 × 42.2 | 2164 | -5.5 … 5.5 | -0.3 … 28.0 | -36.7 … 5.5 |  |
| ColumnaRotaAlba | 9.0 × 13.8 × 40.6 | 1330 | -4.5 … 4.5 | -0.3 … 13.5 | -36.1 … 4.5 |  |
| PuertaAlba | 31.2 × 33.2 × 9.1 | 2064 | -15.8 … 15.4 | 0.0 … 33.2 | -4.9 … 4.3 | `#FF8FA3` `#FFC27A` |
| CaballeroAlbaA | 9.0 × 12.8 × 8.3 | 1120 | -4.5 … 4.5 | 0.0 … 12.8 | -4.8 … 3.5 | `#FF8FA3` |
| CaballeroAlbaB | 8.5 × 9.8 × 8.3 | 974 | -4.5 … 4.0 | 0.0 … 9.8 | -4.8 … 3.5 | `#FF8FA3` |
| EspadonAlbaA | 11.3 × 21.7 × 6.3 | 440 | -9.0 … 2.3 | -1.3 … 20.4 | -3.0 … 3.3 | `#FF8FA3` |
| EspadonAlbaB | 19.3 × 11.8 × 11.8 | 236 | -16.1 … 3.3 | -1.3 … 10.5 | -3.0 … 8.8 |  |
| EspadonAlbaC | 14.6 × 21.0 × 5.5 | 408 | -2.3 … 12.3 | -1.0 … 20.0 | -2.5 … 3.0 |  |
| EspadonAlbaD | 8.9 × 19.9 × 5.0 | 420 | -2.5 … 6.4 | -1.0 … 18.9 | -2.5 … 2.5 |  |
| EspadonAlbaE | 8.8 × 20.3 × 7.8 | 330 | -5.8 … 3.0 | -1.4 … 18.9 | -4.0 … 3.8 |  |
| OfrendaAlbaA | 7.3 × 5.3 × 6.3 | 1104 | -3.5 … 3.8 | 0.0 … 5.3 | -3.3 … 3.0 | `#FF8FA3` `#FFC27A` |
| OfrendaAlbaB | 8.0 × 8.3 × 6.3 | 860 | -3.8 … 4.3 | -0.5 … 7.8 | -3.3 … 3.0 | `#FFC27A` |
| OfrendaAlbaC | 8.3 × 11.4 × 8.6 | 756 | -3.3 … 5.1 | -0.1 … 11.3 | -5.6 … 3.0 | `#FFC27A` |
| MataAlbaA | 2.8 × 4.3 × 2.5 | 250 | -1.3 … 1.5 | 0.0 … 4.3 | -1.3 … 1.3 |  |
| MataAlbaB | 2.8 × 3.3 × 2.5 | 186 | -1.3 … 1.5 | 0.0 … 3.3 | -1.3 … 1.3 |  |
| TorreAlba | 33.0 × 30.0 × 3.5 | 244 | -16.5 … 16.5 | -30.0 … 0.0 | -2.0 … 1.5 |  |
| AlaAlbaA | 24.2 × 42.8 × 8.0 | 754 | -5.0 … 19.2 | -3.2 … 39.7 | -4.0 … 4.0 |  |
| AlaAlbaB | 24.2 × 42.8 × 8.0 | 754 | -19.2 … 5.0 | -3.2 … 39.7 | -4.0 … 4.0 |  |
| TrozoAlbaA | 44.0 × 44.0 × 36.0 | 1500 | -22.0 … 22.0 | -26.0 … 18.0 | -18.0 … 18.0 |  |
| TrozoAlbaB | 38.0 × 44.0 × 38.0 | 1222 | -18.0 … 20.0 | -24.0 … 20.0 | -20.0 … 18.0 |  |
| NubeAlbaA | 50.0 × 12.0 × 26.0 | 472 | -26.0 … 24.0 | -4.0 … 8.0 | -12.0 … 14.0 |  |
| NubeAlbaB | 38.0 × 12.0 × 14.0 | 306 | -20.0 … 18.0 | -4.0 … 8.0 | -6.0 … 8.0 |  |
| NubeAlbaC | 62.0 × 12.0 × 18.0 | 438 | -30.0 … 32.0 | -4.0 … 8.0 | -8.0 … 10.0 |  |

- `ColumnaAlba` y `ColumnaRotaAlba` traen su cadena: cuelga hacia −Z y se arrastra por el piso 35 studs.
- `EspadonAlbaB` está rota: su otra mitad quedó tirada hacia −x. `EspadonAlbaC` se curva hacia +x. Las demás ya vienen ladeadas (`LADEO`).
- `AlaAlbaB` es `AlaAlbaA` en espejo.
- `TorreAlba` es el cuerpo de la torre, por debajo de la orilla; `TrozoAlba…` y `NubeAlba…` flotan: por eso conservan sus caras de abajo (`GI.SIN_SUELO`).

## Lo que tiene que ser igual en el juego

El ladeo de cada espadón y las medidas de su bloque están en `ESPADONES` (`src/server/EscenarioAlba.luau`): el bloque que choca se inclina igual que la hoja que se ve.
El piso mide 0.22 de alto y sus luces llegan a 0.26; en el juego va 0.2 más abajo, para que los pies queden al ras y los avisos de los ataques (desde 0.30) encima.
Qué va en cada lugar: los muros, los caballeros, las columnas, las espadas y la puerta en `EscenarioAlba.luau`; el piso, la torre, las alas, el pasto y lo que flota en `src/client/Salas.luau`.

## Decisiones

- **Se llega parado en las VI**, la hora en que sale el sol, con él a la espalda: ella queda iluminada de frente. La puerta de regreso está en las XII.
- **Ninguna espada está derecha ni tiene la guarda recta**: un campo de espadas clavadas parece un campo de cruces. Por lo mismo se repintaron las armas que se ven a lo lejos en su cielo (`arma_alba` en `cielos.py`).
- **Las rayitas de luz del piso son cuadros sueltos**: una franja encendida parecía el aviso de un ataque.
- **El escudo de la ofrenda lleva unas alas en V**: con rayos parecía una rueda con una cruz.
- **Las grietas, los ojos de los caballeros y las rajaduras de las espadas son del rosa de su ojo**: todo se pone dorado cuando ella se enfurece, junto con el ojo de la puerta.
