# Hitos de la selva — `sal/Hitos.glb` + `sal/Hitos.json`

Un modelo, una textura 1024×1024 (87 % de alto usado, 73 % de área), 33 mallas, 11784 triángulos. Se hace con
`nice -n 10 ../blender/venv/bin/python hitos.py` (≈17 s) y las fotos con `fotos_hitos.py`
(`hoja | acueducto | ceiba | zigurat | fachada | puente | puerta | cerca | lejos Pieza | pieza Pieza`).

**Escala:** el modelo crece ×2 en el juego (4 cubitos = 1 stud del juego; la copa usa cubos de 0.5 stud).
Todas las medidas de abajo son **studs del juego**, con frente = −Z y +X a la derecha, como en la ficha `.json`
(las coordenadas crudas del glb están giradas media vuelta: no usarlas).
Las luces salen aparte como mallas `<Pieza>_luz` / `_luz2` (turquesa, fuego).

| Pieza | ancho × alto × fondo | triángulos / tope | origen |
|---|---|---|---|
| AcueductoArco | 24.0 × 37.25 × 8.0 | 892 / 900 | centro del tramo, y=0 suelo; los pilares bajan a y=−2.5 |
| AcueductoFin | 16.0 × 37.25 × 8.0 | 650 / 800 | centro; embona por +X (medio pilar en x=+8); pilar hasta y=−2.5 |
| AcueductoCaido | 18.3 × 7.4 × 11.6 | 396 / 420 | y=0 fondo del estanque (baja a −1.1) |
| PuenteLado | 50.0 × 12.0 × 3.6 | 744 / 850 | y=0 camino; y de −2.05 a 9.95; z de −1.75 a +1.85 |
| CeibaTronco | 36.4 × 49.5 × 36.1 | 1846 / 1900 | centro del tronco, y=0 suelo |
| CeibaCopa | 63.5 × 26.0 × 66.0 | 1200 / 1500 | mismo origen; y de 42 a 68 |
| Zigurat | 44.0 × 20.0 × 49.0 | 2086 / 2400 | centro de los cuerpos; z de −27 a +22 |
| Estela | 7.2 × 16.0 × 4.0 | 176 / 420 | centro de la base |
| PuertaVerde | 40.0 × 30.0 × 10.0 | 1252 / 1300 | centro del paso |

## Para los bloques de choque

- **AcueductoArco:** medio pilar en cada orilla, x de ±8.5 a ±12 (pilar completo de 7 al juntar dos tramos), fondo z ±3.25
  (zócalo e imposta salen a ±4). Hueco libre 17 de ancho; recto hasta y≈13.5 y de ahí arco hasta la clave en y=22.
  Encima todo macizo hasta el canal: fondo del canal en y=31.5, hueco de 3.5 de ancho (z ±1.75), muretes hasta y≈33.5–34.75.
- **AcueductoFin:** medio pilar x +4.5…+8; el canal vuela hacia −X hasta x≈−8 (punta rota en escalera), mismo fondo y=31.5, centrado en z=0.
- **PuenteLado:** muro de z=−1.2 a +1.8. Pretil plano a y=6.2 entre x=±12; hacia las puntas baja en escalones de 0.5 hasta y≈2.7 en x=±25
  (el piso del juego sube de 0 a 3.6: el pretil queda ≈2.6 arriba). Almenas: dientes de 2 con huecos de 1, 0.5 más bajos; tramo mordido en x −8.5…−3.5 (baja hasta y≈3.5).
  Pilares: x ±10.5…±13.5, z −1.7…+1.8, hasta y≈8.5 de piedra y pebetero hasta 9.95. Bocas (sólo hundidas 1.5, no se pasa): central 11 de ancho, clave y=2.4; laterales de 6.
- **CeibaTronco:** tronco ≈11.5 de ancho abajo (de y=0 a 11), ≈10 de y=11 a 37, y se abre a ≈12 arriba (37–42).
  Contrafuertes (muros de 2 de grueso que salen del centro; ángulo medido desde el frente −Z girando hacia +X):
  38° → 17 studs · 84° → 15 · 130° → 16.5 · 180° → 17 · 230° → 15.5 · 276° → 16.5 · 322° → 17.
  Altura junto al tronco 26–33 studs; bajan casi en línea recta hasta ≈1.5 en la punta (un bloque en cuña por contrafuerte basta).
  Cueva: boca en z≈−8.5 (labio de z −8.5 a −5), 7 de ancho (x ±3.5) × 9 de alto con arco, fondo en z=−2.5; nicho final de 5×6 hasta z=−1.5 (ahí está la luz turquesa).
  Ramas: 5, a 0°, 75°, 150°, 215°, 285°, salen de y≈40.
- **CeibaCopa:** y de 42 a 68; sin choque (o un solo bloque alto). Lianas colgantes ≤12.
- **Zigurat:** cuerpos de 4 de alto con medio lado 22 / 17 / 12 / 7 (cimas en y=4, 8, 12, 16), centrados en (0,0). Esquina +X,+Z rota y con un árbol chico.
  Escalera: x ±5; escalón i (i=0…15) tiene la huella a y=i+1 y va de z=−27+1.25·i a z=−27+1.25·(i+1); el último llega a y=16 en z=−7.
  Alfardas: x de ±5 a ±7, macizas desde el suelo; tope y=9 de z=−22 a −17, y=13 de z=−17 a −12, y=17 de z=−12 a −7 (delante, de z=−27 a −22, están las cabezas).
  Cabezas de serpiente: una por lado, x de ±4.75 a ±9.75, z de −27 a −19, cráneo hasta y≈6 y penacho hasta y=12.
  Plataforma 14×14 en y=16; pilarcitos de 2×2 en las cuatro esquinas (x, z de ±5 a ±7) hasta y=20 / 18.5 / 19.5 / 17.5; centro libre 10×10.
- **Estela:** losa ≈5.5 × 15.3 × 1.5 inclinada ≈5° sobre una base de 7 × 1.
- **PuertaVerde:** hueco libre x ±10, alto 17, fondo completo. Jambas x ±10…±13.5 (z ±2.5) hasta y=16 y 11.5; troncos por fuera, de x ±13.5 a ±20.

## Lo flojo

- Canal del acueducto: hueco de 3.5 (se pidió 3.6). Copetes de hierba llegan a y=34.75.
- CeibaTronco mide 36.4 × 36.1 (se pidió 38): los contrafuertes llegan a 15–17, no todos a 17 en los ejes. Copa 63.5 en x.
- AcueductoCaido mide 7.4 de alto (se pidió 7).
- Contrafuertes y ramas de la ceiba son lienzos girados: sus pixeles no siguen la rejilla del mundo.
- PuertaVerde: los troncos se leen algo "de cajas"; es la pieza menos trabajada.
- La copa por debajo es un techo plano de hojas con vigas; no tiene claros de luz reales, sólo pintados.

## La fachada del templo del Guardián (segundo encargo)

Origen de todas: centro de la base, y=0 suelo, frente −Z. Las orillas en X son piedra lisa (se enciman 2 studs).
`TemploJambaB` es `TemploJamba` volteada en X al escribir el glb (`espejar()` en `hitos.py`): mismas caras de textura, cero gasto.
Luces: `<Pieza>_luz` turquesa y `_luz2` oro (ojos, rombo).

| Pieza | ancho × alto × fondo | triángulos / tope |
|---|---|---|
| TemploTorre | 18.0 × 44.0 × 12.0 | 676 / 1000 |
| TemploMuro | 25.0 × 23.0 × 10.0 | 540 / 700 |
| TemploMuroBajo | 25.0 × 17.0 × 11.0 | 458 / 600 |
| TemploJamba / TemploJambaB | 17.0 × 31.75 × 12.0 | 342 / 700 cada una |
| TemploCaido | 12.1 × 17.1 × 8.6 (y de −0.9 a 16.2) | 184 / 350 |

Choque:
- **TemploTorre:** zócalo x ±9, z ±6 hasta y=8; fuste x ±8.5, z −5…+5.25 hasta y=36 (la cara sale hasta z=−6 entre y=17.5 y 34);
  cornisa x ±9, z ±6 de y=36 a 38; corona x ±8, z ±5 hasta y=41 y almenas hasta 44 (la de en medio 43).
  Quebradura en +X: de x=3.5 a 8 la corona baja a y=39.5, y a 38 de x=5.5 a 8 al frente. Arbolito encima (sin choque).
- **TemploMuro:** zócalo z ±5 hasta y=2.5; paño z ±4 (pilastras x ±9.5…±12.5 a z ±4.75); cornisa z ±5 de y=19.5 a 21.5; pasto encima hasta 22–23.
- **TemploMuroBajo:** zócalo z ±5.5 hasta y=2; cuerpo z ±4.5. Orilla de arriba por tramos de x: −12.5…−7 → 17 · −7…−2 → 15 (16 atrás, z>0.5, de x −7 a −4.5) · −2…3 → 14 · 3…8.5 → 16 al frente (z<1.5) y 15 atrás · 8.5…12.5 → 14.5.
- **TemploJamba:** de y=0 a 14 todo el ancho (x ±8, z ±5.5; zócalo y moldura medio stud más). **Repisa a y=14**, libre de x=−8.25 a −1, z ±5.75.
  Parte alta x −1…+8, z ±5; tope en escalera: x −1…1.25 → 23 · 1.25…3.5 → 26 · 3.5…5.75 → 28.5 · 5.75…8 → 31 (29.5 en la mitad de adelante). En `TemploJambaB` todo con x cambiada de signo.
- **TemploCaido:** una cuña inclinada; caja x −7.4…4.7, y hasta 16.2, z −5…3.7.
