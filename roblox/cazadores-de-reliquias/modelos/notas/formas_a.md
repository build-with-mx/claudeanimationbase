# Formas del Encargo A (criaturas y piedra tallada, de cubitos)

Programa: `formas_a.py`. `python formas_a.py` arma los cinco kits con sus fotos; `python formas_a.py PoderDragon` sólo ese; `nofotos` no toma fotos; `hoja` / `escena` sólo esa foto; `sinarmar` no vuelve a exportar; `ver=Pieza1,Pieza2` saca `sal/fa_ver_<Pieza>.png` (cuatro lados; con `arriba`, la cuarta es desde arriba).

**Todas las piezas salen a su medida final: factor de escala 1.** Medidas en studs, ejes de Roblox (+X derecha, +Y arriba, frente −Z). Cada pieza tiene su gozne (o su centro) en el origen del kit: `centro` de la ficha es dónde queda el centro de la malla respecto a ese origen. La luz va en `<Pieza>_luz` (un solo color por pieza).
El taller exporta un tamaño de cubito por modelo; aquí cada pieza lleva el suyo (`cubitosPorStud` en la ficha): se exporta con 1 cubito = 1 y luego se reescala cada malla dentro del `.glb` y de la ficha (`escalar_glb`). No se tocó `taller.py`.

## PoderDragon — 2832 triángulos, textura 256×256

| Pieza | Medidas x·y·z | De … a … | Triángulos (malla + luz) | Cubitos/stud | Origen |
|---|---|---|---|---|---|
| DragonCabeza | 10.0 · 8.5 · 13.0 | [-5.0, -2.0, -8.5] a [5.0, 6.5, 4.5] | 982 + 38 = 1020 | 4.0 | gozne cuello-quijada (atrás y abajo del cráneo); mira a −Z |
| DragonQuijada | 4.0 · 4.5 · 9.0 | [-2.0, -3.5, -7.5] a [2.0, 1.0, 1.5] | 324 + 0 = 324 | 4.0 | el mismo gozne que la cabeza |
| DragonCuerpo | 4.0 · 5.5 · 6.0 | [-2.0, -2.0, -3.0] a [2.0, 3.5, 3.0] | 234 + 20 = 254 | 4.0 | centro del tramo; se repite cada 4 studs en Z (mide 6: traslapa 1 por lado) |
| DragonPata | 10.0 · 8.5 · 7.0 | [-5.0, -5.0, -4.0] a [5.0, 3.5, 3.0] | 712 + 0 = 712 | 4.0 | centro del tramo (igual que DragonCuerpo) |
| DragonCola | 4.0 · 6.5 · 7.5 | [-2.0, -2.5, -1.0] a [2.0, 4.0, 6.5] | 486 + 36 = 522 | 4.0 | gozne adelante; se va hacia +Z |

## PoderSegador — 2302 triángulos, textura 256×128

| Pieza | Medidas x·y·z | De … a … | Triángulos (malla + luz) | Cubitos/stud | Origen |
|---|---|---|---|---|---|
| Segador | 17.3 · 24.0 · 9.3 | [-8.67, -0.0, -3.34] a [8.67, 24.0, 6.0] | 986 + 174 = 1160 | 3.0 | de piso: base en y=0, centrado; mira a −Z. Hombro derecho en (6, 14, 0) |
| SegadorBrazo | 5.3 · 7.0 · 10.7 | [-2.67, -4.34, -9.34] a [2.67, 2.67, 1.34] | 392 + 44 = 436 | 3.0 | gozne en el hombro; apunta a −Z. Puño: centro (0, 0, −8), hueco vertical (eje Y) de 0.67 |
| LunaNegra | 10.0 · 16.0 · 2.0 | [-6.0, -8.0, -1.0] a [4.0, 8.0, 1.0] | 576 + 130 = 706 | 3.0 | centro; plana de cara a −Z, cuernos hacia +X |

## PoderAlas — 4622 triángulos, textura 256×256

| Pieza | Medidas x·y·z | De … a … | Triángulos (malla + luz) | Cubitos/stud | Origen |
|---|---|---|---|---|---|
| HalconCuerpo | 6.0 · 4.0 · 11.5 | [-3.0, -2.0, -5.5] a [3.0, 2.0, 6.0] | 386 + 24 = 410 | 4.0 | centro; vuela a −Z. Hombros en (±1.25, 0.5, −0.75) |
| HalconAlaD | 13.5 · 2.0 · 10.5 | [-1.0, -0.5, -2.0] a [12.5, 1.5, 8.5] | 432 + 52 = 484 | 4.0 | gozne en el hombro; abierta a +X |
| HalconAlaI | 13.5 · 2.0 · 10.5 | [-12.5, -0.5, -2.0] a [1.0, 1.5, 8.5] | 432 + 52 = 484 | 4.0 | espejo de la D; abierta a −X |
| AveCuerpo | 6.0 · 5.0 · 11.8 | [-3.0, -2.0, -5.5] a [3.0, 3.0, 6.25] | 508 + 76 = 584 | 4.0 | centro; vuela a −Z. Hombros en (±1.25, 0.5, −0.75) |
| AveAlaD | 14.0 · 2.0 · 11.0 | [-1.0, -0.5, -1.5] a [13.0, 1.5, 9.5] | 628 + 176 = 804 | 4.0 | gozne en el hombro; abierta a +X |
| AveAlaI | 14.0 · 2.0 · 11.0 | [-13.0, -0.5, -1.5] a [1.0, 1.5, 9.5] | 628 + 176 = 804 | 4.0 | espejo de la D |
| AlaLuzD | 11.3 · 14.7 · 2.0 | [-1.34, -1.34, -1.0] a [10.0, 13.34, 1.0] | 444 + 82 = 526 | 3.0 | gozne en la raíz (broche); sube y se abre a +X; plana de cara a ±Z |
| AlaLuzI | 11.3 · 14.7 · 2.0 | [-10.0, -1.34, -1.0] a [1.34, 13.34, 1.0] | 444 + 82 = 526 | 3.0 | espejo de la D |

## PoderColoso — 2406 triángulos, textura 512×256

| Pieza | Medidas x·y·z | De … a … | Triángulos (malla + luz) | Cubitos/stud | Origen |
|---|---|---|---|---|---|
| PunoColoso | 9.3 · 8.0 · 12.5 | [-4.5, -4.0, -6.5] a [4.75, 4.0, 6.0] | 634 + 90 = 724 | 4.0 | centro; nudillos a −Z, muñequera a +Z |
| CabezaColoso | 18.8 · 17.3 · 9.5 | [-9.5, -0.75, -5.5] a [9.25, 16.5, 4.0] | 824 + 130 = 954 | 4.0 | de piso: base en y=0 (enterrada 0.75); mira a −Z |
| MonolitoA | 6.0 · 12.3 · 2.5 | [-3.0, -0.75, -1.25] a [3.0, 11.5, 1.25] | 224 + 42 = 266 | 4.0 | de piso, centrado |
| MonolitoB | 5.0 · 9.8 · 2.5 | [-2.5, -0.75, -1.25] a [2.5, 9.0, 1.25] | 190 + 28 = 218 | 4.0 | de piso, centrado |
| PiedraRuna | 3.0 · 3.0 · 3.0 | [-1.5, -1.5, -1.5] a [1.5, 1.5, 1.5] | 190 + 54 = 244 | 5.333 | centro |

## PoderFaraon — 2732 triángulos, textura 256×256

| Pieza | Medidas x·y·z | De … a … | Triángulos (malla + luz) | Cubitos/stud | Origen |
|---|---|---|---|---|---|
| MascaraFaraon | 16.0 · 19.3 · 8.0 | [-7.67, -0.67, -5.0] a [8.34, 18.67, 3.0] | 968 + 208 = 1176 | 3.0 | base en y=0 (enterrada 0.67), centrada; mira a −Z |
| ManoMomia | 9.8 · 10.3 · 5.3 | [-4.75, -0.75, -4.25] a [5.0, 9.5, 1.0] | 598 + 108 = 706 | 4.0 | de piso: base en y=0, centro del antebrazo; la palma mira a −Z |
| Calaverita | 2.7 · 3.0 · 3.2 | [-1.34, -1.34, -1.5] a [1.34, 1.67, 1.67] | 350 + 8 = 358 | 6.0 | centro; vuela a −Z |
| CalaveritaQuijada | 2.7 · 2.2 · 2.0 | [-1.34, -2.0, -1.34] a [1.34, 0.17, 0.67] | 134 + 0 = 134 | 6.0 | el origen de la calavera (gira en X ahí) |
| EscarabajoOro | 3.3 · 1.3 · 3.2 | [-1.67, -0.67, -1.67] a [1.67, 0.67, 1.5] | 306 + 52 = 358 | 6.0 | centro; vuela a −Z |

## Cómo se arman

- **Dragón**: cabeza y quijada en el mismo punto (la quijada abre girando en X, unos −20°). Tramos de cuerpo con centros cada 4 studs; cada tramo es una cuenta más gorda al centro, así que al doblar 25° no se abre hueco. `DragonPata` va en lugar de un tramo. La cola se pega con su origen a 3 studs del centro del último tramo.
- **Segador**: `SegadorBrazo` en (6, 14, 0) del Segador. El palo de la guadaña pasa por (0, 0, −8) del brazo, a lo largo de su eje Y.
- **Aves**: cada ala con su origen en el hombro (±1.25, 0.5, −0.75) del cuerpo; para aletear giran en Z. **AlaLuz**: las dos raíces juntas en la espalda del jugador (≈0.6 a cada lado del centro), giran en Y para abrir o cerrar.
- **Calaverita**: la quijada en el mismo punto que la calavera; abre girando en X (−25°).

## Lo que quedó flojo

- PoderColoso no cupo en 256×256: salió de 512×256 (piedra con ruido en piezas grandes).
- Medidas pasadas de lo pedido: Segador 24 de alto (pedían ≈20), alas de halcón y de ave ≈12.5–13 (≈11), AlaLuz 14.7 de alto (≈13), DragonCabeza 13 de largo contando melena y cuernos (el cráneo mide 9), CabezaColoso 16.5.
- DragonQuijada y los cuerpos de las aves son sencillos; las garras de DragonPata de lejos son un bulto claro.
- La capa del Segador se ve tiesa (tiras rectas) y por atrás es lisa.
- El ala de fuego deja cubitos casi sueltos en las puntas; las alas se esculpieron con escalones de medio stud, así que de cerca son toscas.
- PunoColoso es muy cúbico; EscarabajoOro, por chico, se lee como una V dorada.
- Los dibujos de luz van al ras (no hundidos) y con líneas rectas, para gastar pocos triángulos.
