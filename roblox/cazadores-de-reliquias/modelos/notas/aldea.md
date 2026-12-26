# Aldea — notas del escultor

`sal/Aldea.glb` + `sal/Aldea.json` + `sal/Aldea_color.png`: 33 piezas (43 mallas contando las `_luz`), 11132 triángulos, UNA textura 1024×1024.
Programa: `aldea.py` (`aldea.py [carpeta] [Pieza,Pieza]`). Fotos: `fotos_aldea.py [hoja|escena|barrio|cerca n A,B|alto n A,B]`.
Convenciones de Selva/Ruinas: origen al centro de la base, y = 0 en el piso, frente hacia −Z, 8 cubitos = 1 stud. Todas las medidas de abajo
están en ese sentido (el de la ficha `.json`), en studs. Nombres, medidas y orígenes ya no se mueven.

## Tabla de piezas (medida real y triángulos)

| Pieza | ancho × alto × fondo (studs) | triángulos / tope | luz |
|---|---|---|---|
| `CasaA` | 18.00 × 17.00 × 16.00 | 790 / 1300 | sí |
| `CasaB` | 16.00 × 25.01 × 16.00 | 682 / 1500 | sí |
| `CasaC` | 26.00 × 16.00 × 16.00 | 1066 / 1400 | sí |
| `PuestoFruta` | 10.50 × 11.00 × 9.00 | 598 / 700 |  |
| `PuestoTela` | 10.50 × 11.00 × 9.00 | 434 / 650 |  |
| `PuestoPocion` | 10.50 × 12.00 × 9.00 | 634 / 700 | sí |
| `PuestoBarro` | 10.50 × 11.00 × 9.00 | 588 / 650 |  |
| `Costales` | 7.95 × 4.63 × 5.59 | 274 / 300 |  |
| `Poste` | 2.00 × 14.00 × 1.75 | 132 / 170 | sí |
| `Guirnalda` | 26.00 × 3.25 × 0.63 | 276 / 320 | sí |
| `Tablero` | 11.00 × 14.38 × 3.00 | 232 / 420 | sí |
| `Senal` | 6.50 × 12.00 × 1.50 | 186 / 240 |  |
| `MosaicoPlaza` | 36.00 × 0.25 × 36.00 | 536 / 700 |  |
| `OrillaLosa` | 8.00 × 0.50 × 4.00 | 82 / 110 |  |
| `Banca` | 8.00 × 3.63 × 2.75 | 112 / 150 |  |
| `Jardinera` | 9.00 × 4.63 × 3.38 | 152 / 300 |  |
| `Estanque` | 30.00 × 1.63 × 22.00 | 480 / 500 |  |
| `Fuente` | 14.00 × 11.75 × 14.00 | 850 / 850 |  |
| `Capibara` | 3.75 × 3.00 × 5.38 | 156 / 420 |  |
| `CapibaraCabeza` | 2.25 × 2.50 × 2.88 | 130 / 420 |  |
| `CapibaraBebe` | 1.75 × 2.13 × 3.38 | 146 / 200 |  |
| `Guacamaya` | 2.00 × 3.38 × 4.13 | 140 / 220 |  |
| `Llama` | 4.25 × 6.38 × 5.88 | 194 / 650 |  |
| `LlamaCabeza` | 1.25 × 4.13 × 2.50 | 74 / 650 |  |
| `Pozo` | 7.50 × 11.00 × 7.50 | 412 / 420 |  |
| `Huerto` | 15.75 × 4.63 × 10.75 | 466 / 600 |  |
| `Tendedero` | 13.00 × 8.25 × 1.50 | 194 / 260 |  |
| `Fogon` | 11.52 × 5.78 × 10.12 | 312 / 520 |  |
| `MunecoPie` | 3.50 × 1.38 × 3.50 | 58 / 90 |  |
| `MunecoCuerpo` | 7.24 × 8.00 × 2.00 | 158 / 360 |  |
| `Diana` | 5.99 × 8.49 × 4.61 | 126 / 260 |  |
| `Armero` | 10.00 × 8.50 × 2.50 | 370 / 380 |  |
| `Valla` | 8.00 × 4.25 × 0.75 | 92 / 130 |  |

Las parejas `Capibara`+`CapibaraCabeza` (286 triángulos juntas) y `Llama`+`LlamaCabeza` (268) quedan muy por debajo de su tope conjunto (420 y 650).

## Piezas que van juntas

- `CapibaraCabeza` sobre `Capibara`: su origen (el cuello) va en **(0, 2.6, −1.25)** del cuerpo. Juntas miden 3.75 × 4.7 × 7.1.
- `LlamaCabeza` sobre `Llama`: origen (base del cuello) en **(0, 6.0, −1.75)**. Juntas miden 4.25 × 9.9 × 8.0.
- `MunecoCuerpo` sobre `MunecoPie`: origen (pie del poste) en **(0, 1.4, 0)**.
- `Guirnalda`: su origen está en el piso, a media calle; las puntas de la cuerda quedan en x = ±13, y = 12.4 (el aro dorado de `Poste` está a y = 12.1–12.6);
  el centro cuelga a y = 10.4 y las banderas bajan hasta 9.25. Postes a 26 de distancia.
- `Fuente` sobre `MosaicoPlaza`: súbela 0.25.
- `Guacamaya`: trae su percha (un palito a y = 0.75–1); se puede parar encima de `Poste` (y = 14) o de `Senal` (y = 12).

## Bloques que chocan (ancho × alto × fondo, y su centro)

| Pieza | Bloque | tamaño | centro (x, y, z) |
|---|---|---|---|
| `CasaA` | cuerpo (muro + cuarto) | 15 × 9.5 × 13 | (0, 4.75, 0) |
| | leña y murete del lado +X | 1.5 × 3.75 × 7.5 | (8.25, 1.9, 1.25) |
| | techo (opcional) | 18 × 7.5 × 16 | (0, 13.25, 0) |
| `CasaB` | torre | 11 × 11.5 × 11 (zócalo 12 × 1.25 × 12) | (0, 5.75, 0) |
| | piso del balcón | 14.5 × 0.9 × 15 | (0, 11.95, −0.25) |
| | cuarto de arriba | 13.5 × 6.1 × 12 | (0, 15.45, 1) |
| | techo (opcional) | 16 × 6.5 × 16 | (0, 21.75, 0) |
| `CasaC` | taller + muro de atrás | 25 × 9 × 9.5 | (0, 4.5, 2.75) |
| | 4 postes del portal | 0.75 × 9 × 0.75 c/u | x = −11.25, −3.75, 3.75, 11.25; y = 4.5; z = −7 |
| | mesa de trabajo | 5 × 2.9 × 2 | (7.25, 1.45, −5) |
| | techo (opcional) | 26 × 7 × 16 | (0, 12.5, 0) |
| Puestos (los 4) | mostrador | 10.5 × 3.25 × 2.25 | (0, 1.63, −3.13) |
| | repisa de atrás | 10 × 7.25 × 1.25 (9.5 de alto en `PuestoPocion`) | (0, 3.63, 3.38) |
| | 4 postes | 0.5 × 8 × 0.5 c/u | x = ±4.75, z = ±3.75 |
| `Costales` | montón | 8 × 3 × 5.5 | (0.2, 1.5, −0.3) |
| `Tablero` | tabla y patas | 9.75 × 12.5 × 0.75 | (0, 6.25, 0) |
| `Senal`, `Poste` | palo | 0.75 × 12 × 0.75 / 0.5 × 14 × 0.5 (base 1.75) | (0, mitad, 0) |
| `Fuente` | tazón de abajo (ocho lados) | 14 × 1.4 × 14 | (0, 0.7, 0) |
| | columna | 2.25 × 10 × 2.25 | (0, 5, 0) |
| | tazón de en medio | 8 × 1 × 8 | (0, 5.75, 0) |
| `Pozo` | brocal | 5.5 × 2.75 × 5.5 | (0, 1.38, 0) |
| | 2 postes | 0.63 × 8 × 0.75 | x = ±2.8, y = 4 |
| `Fogon` | piedras | 4.5 × 1.1 × 4.5 | (0, 0.55, 0) |
| | 3 troncos-asiento | 3 × 1.9 × 1.75 c/u | (−4.25, 0.94, −2.5) girado 60°, (4.25, 0.94, −2.5) girado −60°, (0, 0.94, 5) sin girar |
| `Banca` | asiento | 8 × 2 × 2.5 | (0, 1, −0.13) |
| `Jardinera` | caja | 9 × 2 × 3.4 | (0, 1, 0) |
| `Estanque` | (sin bloque alto) orilla de 1.25 | 30 × 1.25 × 22 | (0, 0.63, 0) |
| `Huerto` | cerquita (4 lados) | 15.75 × 2 × 10.75, delgada | (0, 1, 0) |
| `Tendedero` | 2 postes | 0.5 × 8.25 × 0.5 | x = −6, +6 |
| `Armero` | mueble | 10 × 8.5 × 2.5 | (0, 4.25, 0) |
| `Diana` | paca y trípode | 6 × 8.5 × 4.5 | (0, 4.25, 0) |
| `MunecoPie` / `MunecoCuerpo` | base / cuerpo | 3.5 × 1.4 × 3.5 / 2.5 × 8 × 1.6 | (0, 0.7, 0) / (0, 4 desde su origen, 0) |
| `Valla` | tramo | 8 × 4.25 × 0.75 | (0, 2.1, 0) |
| `Capibara`, `Llama` | cuerpo | 3.75 × 3 × 5.4 / 2.5 × 6.4 × 5.9 | (0, 1.5, 0.6) / (0, 3.2, 0.9) |

## Alturas útiles

- Mostrador de los puestos: **3.25**. Mercancía encima hasta ~5.
- Toldos: la tela empieza a **8.0** (lo más alto 9.1); los picos de la orilla, al frente y atrás (z = ±4.5), bajan a **7.1**. Altura libre bajo el toldo: 8.0 (7.1 justo bajo los picos).
- `Banca`: asiento a **2.0**, respaldo a 3.6. Troncos del `Fogon`: asiento a **1.9**.
- `Estanque`: orilla a **1.25** (dos piedras a 1.6), agua a **0.875**; nenúfares a 1.0. El agua ocupa más o menos una elipse de 26 × 17.
- `Fuente`: agua del tazón de abajo a 1.25, del de en medio a 6.1, del de arriba a 9.1. Boca del jaguar en (0, 3.2, −3) echando a −Z.
- `CasaB`: vigas del balcón a **11.5**, piso de 12.0 a 12.4, barandal hasta ~14. El balcón sobresale de la torre 2.25 al frente (z de −5.5 a −7.75) y 1.75 a los lados:
  **sí cabe un personaje de 5 studs debajo** (sobran 6.5). La escalera de mano va recargada en el lado +X.
- `CasaC`: bajo el techo del portal hay **9.0** libres (los postes miden 9); el portal va de z = −8 a z = −2 (pared del taller en z = −2). Hamaca entre los postes de x = −11.25 y −3.75, a y = 2.4–4.3.
- `Tablero`: pergamino liso de 7.4 × 9.6, centro en (−0.06, 7.31), su cara en z = −0.375, mirando a −Z.
- `Poste`: farol colgado en (0.75, 9.5–10.5, 0), del lado +X.
- `Fogon` (apagado): la llama va en **(0, 1.2, 0)**; el fondo de la olla está a 1.75 y su boca a 3.1 (el vapor puede salir de (0, 3.2, 0)); punta del trípode a 5.8.
- **Chimeneas: las casas no tienen.** Si quieres humo, sugiero que salga de la cumbrera: `CasaA` (4, 17, 0), `CasaC` (−8, 16, 0), `CasaB` punta del techo (0, 25, 0). Si prefieres chimenea de verdad, la agrego (cambiaría un poco la silueta).

## Qué se hizo en los retoques

1. Agua (`Estanque`, `Fuente`, `Pozo`): material nuevo (centro #268A9E, claros #5FD0D6), rayitas horizontales de 3–8 × 1, brillos casi blancos ~2 %, dos cubitos más oscuros junto a la piedra. Costura del estanque arreglada.
   La fuente ahora usa dos cuadrantes distintos (cada uno dos veces) para que las rayitas queden horizontales en los cuatro.
2. Chorros de la fuente: **se quedan** — cuatro caídas de 3 × 1 que salen de un pico del tazón de en medio (una por lado, a 1.2 del centro de cada cara) y llegan al agua con mancha clara. El chorro del jaguar también se queda. Son textura normal (no luz).
3. Capibaras: pelo en rayitas diagonales, sin filo claro, lomo oscuro y panza clara, esquinas recortadas; nariz chica con dos hoyitos, boca apenas, ojos entrecerrados en las esquinas (se ven de frente y de lado). La naranja no se tocó.
4. `PuestoPocion`: frascos de vidrio con cuello, corcho y brillo; sólo la franja de líquido es `_luz` (10 frascos: rojo, azul, verde, morado).
5. `CasaA`: dos ventanas, puerta tapiada y enredadera atrás (ya tenía ventanas a los lados y la leña). `CasaC`: ventana en cada lateral, leña apilada, ventanuco tapiado y enredadera en el muro de atrás.

## Lo que no quedó como quería

- Varias piezas miden un poco menos que el encargo: `Fuente` 11.75 de alto (pedía 13), `Fogon` 11.5 × 5.8 × 10.1 (13 × 6 × 13), puestos 10.5 de ancho (11), `Poste` 2 × 14 × 1.75, `Senal` 6.5 × 12 × 1.5, `Diana` 6 × 8.5 × 4.6, `Guirnalda` 3.25 de alto.
- Los banderines de la `Guirnalda` son triángulos de tres escalones (no alcanzaban los triángulos para más).
- `Fuente` (850/850), `Estanque`, `Pozo` y `Armero` están al tope de triángulos: no admiten más detalle.
- El techo de `CasaC` es grande y liso (teja pareja); las cortinas/puertas son pintadas, no hundidas (salvo las de CasaA y CasaB).
- La textura va al 67 % de 1024² (el atlas lleno al 81 %): queda poco lugar para piezas nuevas en este mismo modelo.
- Las casas no tienen chimenea (ver arriba).
- La foto `Aldea_escena` usa un piso liso de color y el `Arco` de Ruinas como referencia; no es el lugar real.
