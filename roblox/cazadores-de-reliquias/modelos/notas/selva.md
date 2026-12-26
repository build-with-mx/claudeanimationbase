# Selva — notas de entrega

Modelo **`Selva`**: `sal/Selva.glb` + `sal/Selva.json` + `sal/Selva_color.png` (UNA textura 1024×1024, 68 % usada; 31 piezas, 7 836 triángulos).
Se genera con `selva.py` (`selva.py [carpeta] [Pieza,Pieza…]`) y las fotos con `fotos_selva.py hoja|talud|escena|tcerca|prueba|lejos|cerca nombre A,B,C`.
Fotos de entrega: `sal/Selva_hoja.png`, `sal/Selva_talud.png`, `sal/Selva_escena.png`. De revisión: `sal/Selva_t_cerca.png` (taludes de frente, sin perspectiva), `sal/Selva_lejos.png` (a 60 studs), `sal/Selva_c2.png` y `sal/Selva_c4.png`.

Todas las medidas de abajo están en el sentido del `.json` (el del juego): +X derecha, +Y arriba, **frente −Z**, origen al centro de la pieza a ras del piso.

## Piezas

| Pieza | Pedido | Medida real (ancho×alto×fondo) | y de abajo a arriba | Triángulos / tope |
|---|---|---|---|---|
| TaludA | 8×2×1.1 | 8.00 × 2.47 × 0.88 | -0.00 … 2.47 | 100 / 110 |
| TaludB | 8×2×1.1 | 8.00 × 2.47 × 0.88 | -0.00 … 2.47 | 104 / 110 |
| TaludC | 8×2×1.1 | 8.00 × 2.47 × 0.88 | -0.00 … 2.47 | 100 / 110 |
| TaludD | 4×2×1.1 | 4.00 × 2.47 × 0.75 | -0.00 … 2.47 | 50 / 70 |
| TaludRocaA | 8×4×1.5 | 8.00 × 4.47 × 1.50 | -0.00 … 4.47 | 138 / 150 |
| TaludRocaB | 8×4×1.5 | 8.00 × 4.47 × 1.50 | -0.00 … 4.47 | 142 / 150 |
| TaludRocaC | 4×4×1.5 | 4.00 × 4.47 × 1.25 | -0.00 … 4.47 | 78 / 90 |
| Junco | 4×7×3 | 3.88 × 6.75 × 3.00 | -0.00 … 6.75 | 126 / 130 |
| Nenufar | 5×0.6×5 | 4.63 × 0.50 × 4.38 | 0.12 … 0.63 | 98 / 100 |
| PiedraRio | 6×2×5 | 5.75 × 1.63 × 4.75 | -0.00 … 1.63 | 62 / 90 |
| Platanera | 12×13×12 | 11.97 × 12.99 × 11.35 | -0.00 … 12.99 | 376 / 420 |
| HojaGigante | 8×5.5×8 | 8.19 × 5.54 × 8.00 | -0.00 … 5.54 | 230 / 260 |
| Bambu | 8×24×8 | 7.45 × 23.38 × 6.10 | -0.00 … 23.38 | 332 / 420 |
| MataFlor | 7×4.5×7 | 7.00 × 4.50 × 6.50 | -0.00 … 4.50 | 196 / 220 |
| TroncoCaido | 20×5×6 | 19.13 × 4.88 × 4.38 | -0.00 … 4.88 | 296 / 380 |
| ArbolMuerto | 18×23×16 | 16.38 × 22.25 × 16.50 | -0.00 … 22.25 | 510 / 520 |
| HongoGigante | 12×14×12 | 12.00 × 14.00 × 12.00 | -0.00 … 14.00 | 372 / 400 |
| HongoMedio | 6×6×6 | 5.50 × 5.75 × 5.25 | -0.00 … 5.75 | 196 / 200 |
| Empalizada | 8×9×2 | 8.00 × 8.88 × 1.50 | -0.00 … 8.88 | 246 / 260 |
| Atalaya | 12×26×12 | 11.50 × 25.61 × 11.76 | -0.36 … 25.25 | 792 / 850 |
| Carreta | 11×7×7 | 11.42 × 6.91 × 6.44 | -0.00 … 6.91 | 350 / 480 |
| Barricada | 9×4.5×5 | 9.00 × 4.55 × 4.39 | -0.00 … 4.55 | 186 / 200 |
| Reja | 8×6×1.4 | 8.00 × 5.88 × 1.50 | -0.00 … 5.88 | 200 / 230 |
| Urna | 3.5×6×3.5 | 3.50 × 5.75 × 3.50 | -0.00 … 5.75 | 152 / 160 |
| Toldo | 15×10×12 | 15.00 × 9.63 × 12.00 | -0.00 … 9.63 | 380 / 460 |
| EsfingeChica | 9×8×14 | 9.00 × 9.06 × 13.63 | -0.74 … 8.32 | 298 / 700 |
| Costillar | 20×15×14 | 19.99 × 14.96 × 13.38 | -0.00 … 14.95 | 518 / 520 |
| CraneoBestia | 14×12×17 | 13.60 × 12.90 × 15.27 | -0.58 … 12.32 | 374 / 850 |
| Alambique | 6×7×5 | 6.00 × 6.75 × 3.75 | -0.00 … 6.75 | 348 / 380 |
| PlazaRunas | 34×0.3×34 | 33.00 × 0.25 × 33.00 | -0.00 … 0.25 | 374 / 620 |
| Huella | 10×0.25×6 | 10.00 × 0.13 × 5.50 | 0.12 … 0.25 | 112 / 160 |
| **Total** | | | | **7836** |

Piezas con mallas de luz aparte (`_luz`, ya sumadas arriba): HongoGigante, HongoMedio (motas turquesa), Atalaya (farol naranja), Urna (vela azul #7FD0FF), CraneoBestia (brasas naranja en las cuencas), Alambique (verde y naranja), PlazaRunas (runas turquesa).

## Cómo se ponen los taludes

- La **espalda** de la pieza es el plano z = 0 y va pegada a la pared de la meseta; todo sale hacia −Z (0.88 studs; roca 1.5). No tienen cara de atrás ni de abajo.
- El origen va en el **pie** del escalón. La orilla de pasto queda con su cara de arriba en **y = 2.09** (roca: 4.09) y las hebras llegan a 2.47 (4.47): tapa la junta con el piso de arriba.
- Los extremos de las siete piezas son iguales (misma banda de pasto, media lengua de 3 cubitos y tierra lisa), así que embonan en cualquier orden, también roca con tierra si se apilan (roca abajo de 4, tierra arriba de 2).
- Esquinas: se ponen dos piezas a 90° con el origen de cada una en la arista de la meseta. En la esquina que sale queda una muesca de 0.6 × 0.6 studs en el labio (se ve poco; una planta encima la borra).
- `TaludD` y `TaludRocaC` (4 de ancho) son para completar tramos.

## Agua

- `Nenufar`: su origen (y = 0) es la superficie del agua; las hojas quedan a 0.12 por encima.
- `PiedraRio`: la línea de espuma está pintada a y ≈ 0.9: se hunde 0.9 (origen a y = agua − 0.9).
- `Junco`: en la orilla, y = 0 del suelo.

## Otras

- `Huella`: va a lo largo de X; poner una cada **9 studs** (se enciman 1). Es una lámina a y = 0.25 sin cara de abajo.
- `PlazaRunas`: tapa plana a y = 0.25 (las runas de luz van 0.02 encima). Mide 33 × 33, no 34.
- `Atalaya`: la plataforma queda justo a y = 14.0; las patas bajan 0.36 bajo el piso.
- `EsfingeChica` (−0.74) y `CraneoBestia` (−0.58) van medio enterrados: bajan un poco del piso a propósito.

## Bloques de choque (studs, sentido del juego)

- **Atalaya**: 4 patas de 1 × 1 inclinadas, del piso en (±5.25, 0, ±5.25) a (±3.75, 14, ±3.75). Plataforma: bloque de 9 × 0.5 × 9 centrado en (0, 13.75, 0) (tapa a y = 14.0). Barandal hasta y = 15.9 en los cuatro lados, con hueco al frente (−Z) entre x = −1.1 y 1.1, donde llega la escalera (de z = −5.9 abajo a z = −4.6 arriba, 1.75 de ancho). Postes del techo de 0.5 en (±4, ±4) hasta y = 19; techo de 10.5 × 10.5 de y = 19 a 21.3.
- **Costillar**: cinco arcos en z = −6, −3, 0, 3, 6 (cada costilla ≈ 1 de fondo). Pies en x = ±9.4 (±8.4 los dos de las puntas). Hueco libre a lo largo de Z: **≥ 11 de ancho hasta 9 de alto** (15 de ancho en el piso) y 12.3 de alto en el centro, bajo el espinazo. Bloques sugeridos por lado: x de ±7.3 a ±10, y 0…6; x de ±5.5 a ±8.8, y 6…10.5; y arriba uno de x −6…6, y 10.6…15, todos de z −6.9 a 6.5.
- **CraneoBestia** (mira a −Z, ladeado 8°): bóveda ≈ 8 × 6.8 × 6.5 centrada en (0, 3.4, 4.3); hocico ≈ 4.5 × 3.5 × 8.5 centrado en (0, 1.7, −2.8). Cuerno entero a la derecha (+X) hasta x = 5.7, y = 12.3; cuerno roto a la izquierda hasta x = −7.9, y ≈ 8.
- **Toldo**: 4 postes de 0.5 × 0.5 en (±6.75, ±5.25), de 0 a 9.6. La tela es de 15 × 12 entre y = 8.25 y 9.1 (cenefas al frente y atrás bajan a 7.6): se pasa por debajo. Alfombra plana de 11 × 7.5; cojines y ánforas (hasta 3.1 de alto) dentro de x −5…6.3, z −2.5…3.3.
- **TroncoCaido** (a lo largo de X): tronco de x = −9.5 a 5.25, 3.25 de ancho (z ±1.6) y 3.25 de alto; pedazo quebrado de x = 5.25 a 8 (2.25 de alto, z −0.75…1.25); raíces hasta x = 9.6, y = 3.75. La boca hueca (extremo −X) es de adorno: 2 × 1.75, no se entra.
- **EsfingeChica** (mira a −Z): losa de arena de 9 × 13.6 muy baja; cuerpo ≈ 5 × 3.5 × 8.3 centrado en (0, 1.75, 1.9); pecho y cabeza con tocado ≈ 4.5 × 8.3 × 3 centrado en (0, 4.1, −2.5); patas delanteras bajas (1.4) de z = −6.75 a −2.5 en x = ±1.7.

## Lo que quedó flojo

- **Lomas en la escena**: de lejos, los taludes de 2 studs se leen como una raya clara con una faja café; funcionan, pero la loma no se siente alta si el piso de arriba es del mismo verde que el de abajo.
- **TaludRoca**: los helechos de la grieta casi no se ven y los sillares color arena compiten con la roca gris; la esquina que sale deja ver el canto de la roca sin pintar distinto.
- **MataFlor**: sigue siendo un montículo escalonado con flores; es la más cuadrada de las plantas.
- **Platanera**: se lee como platanera baja/palma; las hojas son tablas dobladas en tres tramos, sin rasgaduras.
- **ArbolMuerto**: ramas en escalera muy geométricas, blanco azulado; mide 16.4 × 22.3 × 16.5 (pedían 18 de ancho) y quedó al tope de triángulos.
- **PlazaRunas**: pálida, borde muy deshilachado y runas chicas; 33 en vez de 34.
- **CraneoBestia**: se entiende de frente; de lado es un bloque con musgo. Pasa de 12 de alto (12.3 sobre el piso).
- **EsfingeChica**: sobresale 8.3 del piso (pedían 8) y usa menos de la mitad de sus triángulos: podría tener más detalle.
- **Junco**: cabezas gruesas (media stud); en grupo tapan mucho.
- **Reja**: 1.5 de fondo (pedían 1.4); los barrotes no tienen punta (para que nada parezca cruz).
- **Costillar**: 518 de 520 triángulos, sin margen.
- No se probó nada dentro de Roblox: sólo en el visor del taller.
