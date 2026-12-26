# Gigantes de la zona roja — `sal/Gigantes.glb` + `sal/Gigantes.json`

**Publicada la versión final (3.ª vuelta: cenefas lisas, trono sin alfombra roja, braseros con carbones y sin llama).** 11 piezas, 29 mallas, 7540 triángulos, una textura 1024×1024 (color y brillo/metal, como Hitos, Ruinas y Roja).
Se hace con `python gigantes.py` (≈20 s) y se comprueba con `gigantes.py revisar`: medidas, topes, caras al revés, huecos libres, escalones y braseros, todo bien.
Fotos: `fotos_gigantes.py [todo | hoja | entrada | trono | lava | choques | lejania [roja]]` y `[pieza | cerca | lejos | giros | silueta] Nombre`.

**Escala:** el modelo crece ×2 en el juego (4 cubitos = 1 stud del juego). Todo lo de abajo está en **studs del juego**, frente = −Z, +X a la derecha, como en la ficha `.json`
(las coordenadas crudas del `.glb` están giradas media vuelta: no usarlas). Nombres, orígenes, huecos y escalones son los de siempre.

| Pieza | ancho × alto × fondo | se pidió | triángulos / tope | x | y | z |
|---|---|---|---|---|---|---|
| PuertaRoja | 42.3 × 33.5 × 9.1 | 42×33×9 | 990 / 1100 | −21 … 21.3 | 0 … 33.5 | −4.5 … 4.5 |
| EspadaGigante | 23.7 × 59.7 × 8.8 | 18×56×9 | 526 / 950 | −12 … 11.7 | −3.9 … 55.8 | −4 … 4.8 |
| LanzaGigante | 20.4 × 56.0 × 8.9 | 14×52×9 | 382 / 650 | −8.4 … 11.9 | −3.7 … 52.3 | −4.4 … 4.5 |
| YelmoGigante | 27.9 × 27.0 × 32.8 | 28×26×33 | 1192 / 1300 | −14 … 13.9 | −1 … 26 | −16.5 … 16.3 |
| EscudoGigante | 33.0 × 27.8 × 17.6 | 32×24×17 | 496 / 850 | −16.5 … 16.5 | −3.7 … 24 | −8.6 … 9 |
| HachaGigante | 27.7 × 39.3 × 10.1 | 28×36×10 | 776 / 800 | −14.1 … 13.6 | −3.2 … 36.2 | −5.1 … 5 |
| ManoGigante | 20.6 × 25.4 × 16.0 | 20×23×17 | 570 / 950 | −10 … 10.6 | −2.1 … 23.4 | −8.1 … 7.9 |
| TronoGigante | 48.0 × 46.1 × 24.0 | 48×46×24 | 1112 / 2000 | −24 … 24 | 0 … 46.1 | −12 … 12 |
| PuenteNegro | 44.0 × 10.0 × 3.6 | 44×11×3.4 | 692 / 850 | −22 … 22 | −2.1 … 7.9 | −1.9 … 1.7 |
| EspadaPuente | 21.5 × 4.5 × 70.0 | 24×4.5×70 | 278 / 750 | −11.9 … 9.6 | −0.1 … 4.5 | −28 … 42 |
| CaraVolcan | 30.1 × 30.0 × 13.1 | 30×30×13 | 526 / 1200 | −15 … 15.1 | −2 … 28 | −13.1 … 0 |

Las alturas mayores que lo pedido cuentan lo enterrado (y negativa). PuenteNegro medía 11.4 de alto con la llama; sin ella, 10 (la orilla de los braseros sigue en y = 7.4).

## Braseros: dónde poner el fuego
Studs del juego, respecto al origen de cada pieza y sin girarla. **y = altura promedio de los carbones** (medida en el `.glb`): ahí nace la llama. Los carbones llenan el tazón; ninguno sube más de 0.5 sobre la orilla.

| Pieza | brasero | x | y (carbones) | z | orilla del tazón | carbones, de … a | tazón por dentro (x × z) |
|---|---|---|---|---|---|---|---|
| PuertaRoja | −X, al frente | −16.75 | **6.35** | −4 | 6 | 6.25 … 6.5 | 3 × 0.5 |
| PuertaRoja | −X, atrás | −16.75 | **6.33** | 4 | 6 | 6 … 6.5 | 3 × 0.5 |
| PuertaRoja | +X, al frente | 16.75 | **6.33** | −4 | 6 | 6 … 6.5 | 3 × 0.5 |
| PuertaRoja | +X, atrás | 16.75 | **6.35** | 4 | 6 | 6.25 … 6.5 | 3 × 0.5 |
| PuenteNegro | −X | −10 | **7.65** | −0.05 | 7.4 | 7.4 … 7.9 | 4.5 × 3 |
| PuenteNegro | +X | 10 | **7.55** | −0.05 | 7.4 | 7.15 … 7.9 | 4.5 × 3 |

- **PuertaRoja:** detrás de cada brasero está el colmillo. Desde el centro hay 1 stud libre hacia el marfil en el lado −X (0.75 desde y = 8.2, por el aro de bronce) y 0.5 en el lado +X (el aro, de y 6.6 a 9). Si la llama gira con la cámara y es más ancha que eso, de lado se mete en el colmillo: se arregla corriéndola a z = ±4.3 (el brasero acaba en ±4.5).
- **PuenteNegro:** encima no hay nada.
- Las luces de los carbones son `_luz` (#FF6A1A) y #FF9A2A: `_luz2` en la puerta y `_luz3` en el puente.

## Luces: OJO, cuatro piezas cambiaron de luces respecto a la primera versión
Los colores van en la ficha `.json`; si el juego los tiene escritos a mano, hay que volver a leerlos.

| Pieza | luces |
|---|---|
| PuertaRoja | `_luz` #FF6A1A · `_luz2` #FF9A2A · `_luz3` #2BF0E0 |
| EspadaGigante | `_luz` #2BF0E0 |
| LanzaGigante | `_luz` #2BF0E0 |
| YelmoGigante | `_luz` #FF6A1A |
| EscudoGigante | `_luz` #2BF0E0 |
| HachaGigante | `_luz` #2BF0E0 |
| ManoGigante | `_luz` #2BF0E0 |
| TronoGigante | `_luz` #2BF0E0 |
| PuenteNegro | `_luz` #FF6A1A · `_luz2` #2BF0E0 · `_luz3` #FF9A2A |
| EspadaPuente | `_luz` #FF6A1A · `_luz2` #2BF0E0 |
| CaraVolcan | `_luz` #FF9A2A · `_luz2` #FFE08A · `_luz3` #FF6A1A |

- **YelmoGigante:** antes `_luz` turquesa y `_luz2` naranja; ahora sólo `_luz`, naranja (las brasas del techo). `_luz2` ya no existe.
- **ManoGigante:** antes `_luz` naranja y `_luz2` turquesa; ahora sólo `_luz`, turquesa (anillo y runa). `_luz2` ya no existe.
- **PuertaRoja (3.ª vuelta):** sin llama ya no hay #FFE08A. `_luz` pasa de #FFE08A a #FF6A1A (carbones y grieta); `_luz2` #FF9A2A (carbones) y `_luz3` #2BF0E0 (runas) siguen igual; `_luz4` ya no existe.
- **PuenteNegro (3.ª vuelta):** `_luz` #FF6A1A (bocas, ojos, carbones), `_luz2` #2BF0E0 (runa) y `_luz3` #FF9A2A (carbones) siguen igual; `_luz4` (#FFE08A, el corazón de la llama) ya no existe.
- **EspadaPuente `_luz2`:** mismo color, mismo centro y misma medida; sólo cambió el dibujo de dos runas.

## Qué cambió en la 3.ª vuelta
1. **Ni una greca.** En las contrahuellas y los costados del trono, el cincho del yelmo, las basas de la puerta y las dos caras del puente va una cenefa del mismo alto (5 cubitos; 7 en el cincho, como antes) y tono: rayita arriba, rayita abajo y cuadritos llenos de 3 × 3 separados por 3. Función `cenefa()`.
2. **Espirales:** las filas de runas de las dos espadas ya no llevan espiral (cambió por barritas escalonadas; siguen cuadro, rombo y arco). Contado con programa (`sal/Gigantes_tmp/ganchos.py`): ninguna cara de ninguna pieza lleva más de una. Quedan sueltas: respaldo del trono, mano, puente (una), puerta (una por basa, en caras distintas) y las dos carrilleras del yelmo (una cada una).
3. **TronoGigante:** fuera la alfombra; en escalones y asiento no queda ni un cubito rojo (contado en la textura, `sal/Gigantes_tmp/rojo.py`; antes 255): losas, ceniza y una fila de cuadritos oscuros al fondo de cada una.
4. **PuertaRoja y PuenteNegro:** braseros sin llama, llenos de carbones (cuadritos de 1–3 cubitos; oscuros en la textura, encendidos en `_luz`). El brasero de la puerta conserva su medida (3.5 × 1.5 × 1) y ahora lleva orilla de oro y costillas, como el del puente.
5. **Lo demás no se movió.** Comparado malla por malla con la versión anterior: 22 de 29 mallas idénticas vértice por vértice; sólo cambian las de PuertaRoja y PuenteNegro (braseros) y las runas de EspadaPuente. Los 123 choques son los mismos números.

La versión anterior quedó en `sal/Gigantes_tmp/publicado_v2.glb` / `.json` y su código en `sal/Gigantes_tmp/antes_cenefa.py`.

## Qué cambió en la 2.ª vuelta
1. **HachaGigante:** una sola hoja en abanico, de un solo filo; filo pulido claro y ancho con dos mellas, cuerpo de acero oscuro con placa de oro y signo turquesa encendido, medio enterrada (asoma 14.5 de alto). El mango sale del ojo hacia arriba y a +X, con vueltas de cuero, tela y cadena rota. Pico corto atrás.
2. **YelmoGigante:** cúpula redonda (escalones de 1–2 cubitos), nasal en medio de la boca, carrilleras, crin más alta y larga, cuerno +X entero y curvo hacia afuera y arriba, cuerno −X quebrado (la punta está tirada junto), abolladura con agujero en el lado −X (z ≈ 4) por donde entra luz.
3. **PuenteNegro:** braseros cuadrados, anchos y bajos.
4. **TronoGigante:** en vez del medio sol, corona rota de picos desiguales (uno partido, uno chueco), ladeada 4°. Los ojos turquesa siguen. Para sostener la corona, la cabeza lisa ahora es una cara de piedra con cejas y nariz de oro y colmillos; las costillas de los lados son curvas y quité una de las tres espadas de los hombros. Escalones, asiento y brazos, iguales.
5. **Ceniza:** promedio #867A84 (el piso va de #6E646E a #94888C); canto claro sólo de vez en cuando y tope #A69AA6 (ninguno lo pasa).
6. **Piedra negra:** promedio #60556C (se pidió #5F5469), con más diferencia entre bloques.
7. **Fuera de la lista** (también cambió la forma): **ManoGigante**, rehecha (dedos curvos con garras y coyunturas de hueso, palma que se angosta, runa encendida: la primera se leía como bloques); pendón de **LanzaGigante** (ondea y va rasgado); guarda curva y punta afilada de **EspadaPuente**; losas ladeadas al pie de la lanza, el hacha y la mano. Si se prefiere alguna de antes: el modelo de la primera versión está en `sal/Gigantes_tmp/publicado_v1.glb` / `.json` y su código en `sal/Gigantes_tmp/borrador0.py` (probado: da el mismo archivo, byte por byte).
8. **PuertaRoja, EspadaGigante, EscudoGigante y CaraVolcan:** misma forma; cambiaron sólo la ceniza y la piedra (el escudo quedó 0.2 studs más hundido). Comparadas lado a lado con la primera versión.

## Huecos libres (medidos sobre el `.glb`)
- **PuertaRoja:** x ±12, de y 0 a 17, todo el fondo.
- **YelmoGigante:** 10 × 10 de punta a punta, sin escalón (el nasal baja hasta y = 10.4); por dentro 14 de ancho hasta y = 8 y 11 de alto en medio.
- **EscudoGigante:** x −12…0, y 0…8, z 2…9.2. Entero: x −16.5…3.45, abierto por −X y por +Z. **No está centrado**: la peña queda del lado +X.
- **TronoGigante:** escalones confirmados: y = 2 (x ±24, z −12…12), y = 4 (x ±20, desde z −8), y = 6 (x ±16, desde z −4), asiento y = 8 (x ±12, z 0…8), todos planos. Brazos hasta y = 14 (el de −X, 14.25 por la tela). Sobre el asiento, libre hasta z = 7.4 (desde y ≈ 10 el tallado del respaldo sale medio stud).
- **PuenteNegro:** espalda en z = 1.70; el pretil sigue el piso 2.4–2.75 arriba (almenas gastadas; tramo mordido en x 4…7, baja hasta y ≈ 3.4).
- **EspadaPuente:** hoja plana a y = 1.7 de z −23 a 23 (nada sube de 1.75).
- **CaraVolcan:** boca de 11 de ancho, labio a y = 10 hasta z = −11; libre de y 10 a 14.7 (de ahí a 17 cuelgan los colmillos); espalda en z = 0.

## Choques
Cada bloque: centro, medida y giro **respecto al origen de la pieza, sin girar la pieza**. El giro es la `Orientation` de Roblox (grados; orden Y·X·Z). En el juego:
`bloque.Size = medida` y `bloque.CFrame = origen * CFrame.new(centro) * CFrame.fromOrientation(math.rad(gx), math.rad(gy), math.rad(gz))`, con `origen` = el CFrame donde se puso la pieza.
Los mismos números, para leerlos con un programa: `sal/Gigantes_choques.json` (`que`, `tipo`, `centro`, `medida`, `giro`). Se rehacen con `gigantes.py choques`. Foto con las cajas encima: `sal/Gigantes_choques.png`.

- **piso** = se camina encima · **muro** = tapa el paso · **alto** = queda arriba de donde llega el jugador: sólo sirve para tiros y cámara; se puede ahorrar.
- No llevan choque: telas, pendón, cadenas, montones de ceniza y la punta caída del cuerno (yelmo), espadas de los hombros del trono.
- «braseros» de la puerta sigue llegando a y = 7.25 (no se movió ningún choque): son 0.75 más que el carbón más alto, justo donde va el fuego.
- Comprobado con programa: ninguna caja se mete en los huecos de arriba, y debajo de y = 12 tapan del 89 % al 100 % de la piedra o el metal de cada pieza (con 0.4 de tolerancia).

### PuertaRoja
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| basa −X | muro | (−16.5, 1, 0) | (9, 2, 9) | 0 |
| basa −X, arriba | muro | (−16.62, 3.75, 0) | (8.25, 3.5, 8) | 0 |
| braseros −X | muro | (−16.75, 6.38, 0) | (3.5, 1.75, 9) | 0 |
| colmillo −X, tramo 1 (y 5.5–11) | muro | (−17.25, 8.25, 0) | (6.4, 5.52, 5.6) | (0, 0, −5.19) |
| colmillo −X, tramo 2 (y 11–16.5) | muro | (−16.5, 13.75, 0) | (6, 5.59, 5.2) | (0, 0, −10.3) |
| colmillo −X, tramo 3 (y 16.5–22.5) | alto | (−14.8, 19.5, 0) | (5.6, 6.46, 4.5) | (0, 0, −21.8) |
| colmillo −X, tramo 4 (y 22.5–27.7) | alto | (−11.95, 25.1, 0) | (5, 6.16, 3.8) | (0, 0, −32.4) |
| colmillo −X, tramo 5 (y 27.7–32.5) | alto | (−6.15, 30.1, 0) | (3.8, 9.59, 2.8) | (0, 0, −59.96) |
| basa +X | muro | (16.5, 1, 0) | (9, 2, 9) | 0 |
| basa +X, arriba | muro | (16.62, 3.75, 0) | (8.25, 3.5, 8) | 0 |
| braseros +X | muro | (16.75, 6.38, 0) | (3.5, 1.75, 9) | 0 |
| colmillo +X, tramo 1 (y 5.5–11) | muro | (17.1, 8.25, 0) | (6.4, 5.53, 5.6) | (0, 0, 6.23) |
| colmillo +X, tramo 2 (y 11–16.5) | muro | (16.05, 13.75, 0) | (6, 5.7, 5.2) | (0, 0, 15.26) |
| colmillo +X, tramo 3 (y 16.5–22) | alto | (13.95, 19.25, 0) | (5.6, 6.13, 4.5) | (0, 0, 26.15) |
| colmillo +X, tramo 4 (y 22–26) | alto | (11, 24, 0) | (5, 5.12, 3.8) | (0, 0, 38.66) |
| colmillo +X, tramo 5 (y 26–29.4) | alto | (5.65, 27.7, 0) | (3.2, 8.23, 2.8) | (0, 0, 65.61) |

### EspadaGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| hoja | muro | (−0.65, 17.47, 0) | (8, 38, 2.4) | (0, 0, −14) |
| losas del pie | piso | (−5.12, 0.62, 0.38) | (13.25, 1.25, 7.75) | 0 |
| guarda | alto | (4.31, 37.36, 0) | (11, 4, 3.5) | (0, 0, −14) |
| ala −X | alto | (−0.96, 43.05, 0) | (3, 4.5, 2.5) | (0, 0, −14) |
| mango | alto | (5.95, 43.91, 0) | (3, 9.5, 3) | (0, 0, −14) |
| pomo | alto | (7.88, 51.67, −0.12) | (6.5, 6.5, 4.75) | (0, 0, −14) |

### LanzaGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| cubo | muro | (6.31, 2.4, 0) | (3.8, 7, 3.8) | (0, 0, 16) |
| asta (toda) | muro | (−1.27, 28.84, 0) | (2.3, 48, 2.3) | (0, 0, 16) |
| losas del pie | piso | (7, 0.62, −0.12) | (8, 1.25, 7.75) | 0 |

### YelmoGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| pared −X, frente | muro | (−9.5, 5, −4.5) | (1.8, 10, 19) | 0 |
| pared −X, atrás | muro | (−8.85, 5, 9.75) | (1.5, 10, 9.5) | 0 |
| carrillera −X | muro | (−7.8, 5.75, −15.25) | (4.6, 11.5, 2.5) | 0 |
| pared +X, frente | muro | (9.5, 5, −4.5) | (1.8, 10, 19) | 0 |
| pared +X, atrás | muro | (8.85, 5, 9.75) | (1.5, 10, 9.5) | 0 |
| carrillera +X | muro | (7.8, 5.75, −15.25) | (4.6, 11.5, 2.5) | 0 |
| cara: frente y ceño | muro | (0, 13.4, −15.25) | (17.2, 3.2, 2.5) | 0 |
| cara: frente, arriba | alto | (0, 16.5, −14.62) | (12.4, 3, 3.25) | 0 |
| cara: nasal | muro | (0, 11.1, −15.45) | (2.8, 1.4, 2.1) | 0 |
| techo −X, frente | alto | (−7.4, 14.15, −4.5) | (1.8, 9.39, 19) | (0, 0, −27.93) |
| techo −X, medio | alto | (−6.95, 13.3, 7.88) | (1.6, 7.77, 5.75) | (0, 0, −31.85) |
| techo −X, atrás | alto | (−6.4, 12, 13) | (1.4, 5.81, 4.5) | (0, 0, −40.82) |
| techo +X, frente | alto | (7.4, 14.15, −4.5) | (1.8, 9.39, 19) | (0, 0, 27.93) |
| techo +X, medio | alto | (6.95, 13.3, 7.88) | (1.6, 7.77, 5.75) | (0, 0, 31.85) |
| techo +X, atrás | alto | (6.4, 12, 13) | (1.4, 5.81, 4.5) | (0, 0, 40.82) |
| techo, frente | alto | (0, 18.45, −4) | (10.4, 1.9, 18) | 0 |
| techo, medio | alto | (0, 16.9, 7.88) | (9.8, 2, 5.75) | 0 |
| techo, atrás | alto | (0, 14.1, 13.38) | (9, 2.2, 5.25) | 0 |
| crin | alto | (0, 21.75, 0.25) | (2, 5.5, 27.5) | 0 |
| cuerno +X, abajo | alto | (11.3, 14, −3.6) | (3.6, 6.21, 4) | (0, 0, −33.18) |
| cuerno +X, arriba | alto | (12.2, 20.8, −5) | (2, 8.55, 2.8) | (0, 0, 10.78) |
| cuerno −X, quebrado | alto | (−11.1, 13.5, −3.5) | (3.6, 5.16, 3.8) | (0, 0, 35.54) |

### EscudoGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| disco, orilla de abajo | muro | (0, 0.55, −6.01) | (19, 3, 2.25) | (32, 0, 0) |
| disco, abajo | muro | (0, 3.73, −4.02) | (26, 4.5, 2.25) | (32, 0, 0) |
| disco, en medio | muro | (0, 9.88, −0.18) | (32, 10, 2.25) | (32, 0, 0) |
| disco, arriba | muro | (3, 16.45, 3.93) | (20, 5.5, 2.25) | (32, 0, 0) |
| disco, hasta arriba | alto | (1.75, 21.12, 6.84) | (13.5, 5.5, 2.25) | (32, 0, 0) |
| cara de fiera | muro | (0, 10.09, −2.41) | (11, 11, 1.75) | (32, 0, 0) |
| peña, abajo | muro | (8.5, 3, 5.5) | (10, 6, 6) | 0 |
| peña, en medio | muro | (9, 9.25, 5.5) | (9, 6.5, 6) | 0 |
| peña, frente | muro | (9.25, 2.5, 2) | (5.5, 5, 1) | 0 |
| peña, arriba | muro | (9, 15, 6.5) | (7, 5, 4) | 0 |
| peña, punta | alto | (9.25, 19, 7.5) | (4.5, 3, 2) | 0 |

### HachaGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| hoja, cuello | muro | (−3.45, 8.29, 0) | (3, 8, 2.4) | (0, 0, −38) |
| hoja, en medio | muro | (0, 5.59, 0) | (5.75, 18, 2.2) | (0, 0, −38) |
| hoja, filo | muro | (3.45, 2.9, 0) | (3, 12, 1.5) | (0, 0, −38) |
| ojo | muro | (−6.6, 10.75, 0) | (5, 8.5, 4) | (0, 0, −38) |
| pico de atrás | muro | (−10.51, 13.87, 0) | (5, 2.1, 1.6) | (0, 0, −38) |
| mango | muro | (3.92, 24.9, 0) | (3.15, 26.75, 2.7) | (0, 0, −38) |
| losas del pie | piso | (−1, 0.62, 0) | (19, 1.25, 8.5) | 0 |

### ManoGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| muñeca y brazalete | muro | (−0.5, 3.05, 0.25) | (11.2, 6.1, 7.7) | 0 |
| palma | muro | (−0.5, 10.43, 0.35) | (13, 8.65, 5.5) | 0 |
| dedo de −X | alto | (−6.67, 16.57, 0.92) | (3.2, 5.62, 3.06) | (0, 0, 17) |
| dedo de −X, garra | alto | (−7.65, 19.78, −2.88) | (2.7, 3.34, 4.54) | (0, 0, 17) |
| dedo del anillo | alto | (−2.68, 17.67, 0.71) | (3.2, 6.34, 3.42) | (−4, 0, 6) |
| dedo del anillo, garra | alto | (−3.08, 21.13, −3.79) | (2.7, 3.73, 5.08) | (−4, 0, 6) |
| dedo de en medio | alto | (1.53, 17.76, 0.64) | (3.2, 6.52, 3.51) | (−5, 0, −5) |
| dedo de en medio, garra | alto | (1.87, 21.25, −4.04) | (2.7, 3.83, 5.21) | (−5, 0, −5) |
| dedo de +X | alto | (5.56, 16.76, 0.83) | (3.2, 5.98, 3.24) | (−2, 0, −16) |
| dedo de +X, garra | alto | (6.55, 20.06, −3.32) | (2.7, 3.53, 4.81) | (−2, 0, −16) |
| pulgar | muro | (6.82, 10, −1.36) | (3.2, 5.48, 3.3) | (−8, 24, −52) |
| pulgar, garra | muro | (8.09, 11.86, −5.91) | (2.7, 3.34, 3.81) | (−8, 24, −52) |
| losas del pie | piso | (−0.38, 0.62, 0.75) | (16.25, 1.25, 13) | 0 |

### TronoGigante
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| escalón 1 | piso | (0, 1, 0) | (48, 2, 24) | 0 |
| escalón 2 | piso | (0, 3, 2) | (40, 2, 20) | 0 |
| escalón 3 | piso | (0, 5, 4) | (32, 2, 16) | 0 |
| asiento | piso | (0, 7, 6) | (32, 2, 12) | 0 |
| brazo −X | muro | (−14, 11, 3.75) | (4, 6, 8.5) | 0 |
| brazo +X | muro | (14, 11, 3.75) | (4, 6, 8.5) | 0 |
| respaldo | muro | (0, 19, 9.88) | (32, 22, 4.25) | 0 |
| arma recargada −X | muro | (−21.14, 5.71, 10.94) | (1.8, 9, 1) | (6, 0, 20) |
| arma recargada +X | muro | (19.59, 7.32, 10.39) | (1.8, 9, 1) | (−8, 0, −14) |
| costillas −X | alto | (−18.25, 20.5, 10) | (4.5, 19, 1.5) | 0 |
| costillas +X | alto | (18.25, 20.5, 10) | (4.5, 19, 1.5) | 0 |
| cabeza | alto | (0, 34.25, 9.62) | (18.5, 8.5, 4.75) | 0 |
| corona | alto | (−0.16, 40.74, 9.38) | (19.5, 4.5, 5.25) | (0, 0, 4) |

### PuenteNegro
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| pretil plano | muro | (0, 1.65, 0.15) | (15, 7.5, 3.1) | 0 |
| pretil en rampa −X | muro | (−16.72, 1.55, 0.15) | (9.9, 4.4, 3.1) | (0, 0, 14.04) |
| pilar −X | muro | (−10, 2.65, −0.05) | (5, 9.5, 3.5) | 0 |
| pretil en rampa +X | muro | (16.72, 1.55, 0.15) | (9.9, 4.4, 3.1) | (0, 0, −14.04) |
| pilar +X | muro | (10, 2.65, −0.05) | (5, 9.5, 3.5) | 0 |

### EspadaPuente
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| hoja (se camina) | piso | (0, 0.85, 0) | (8, 1.7, 46) | 0 |
| punta, primer tramo | piso | (0, 0.85, −24.25) | (6.6, 1.7, 2.5) | 0 |
| punta, segundo tramo | piso | (0, 0.85, −26.5) | (3, 1.7, 2) | 0 |
| guarda, centro | piso | (0, 0.97, 24.5) | (9, 1.95, 3) | 0 |
| guarda, ala −X | piso | (−7.3, 0.88, 24.7) | (5.97, 1.75, 2) | (0, 13.57, 0) |
| guarda, punta del ala −X | piso | (−10.8, 0.7, 26.9) | (3.23, 1.4, 1.3) | (0, 68.2, 0) |
| guarda, ala +X | piso | (6.9, 0.9, 24.9) | (5.31, 1.8, 2) | (0, −19.8, 0) |
| mango | piso | (0, 1, 32) | (3.4, 2, 12) | 0 |
| pomo | muro | (0, 1.75, 40) | (5.5, 3.5, 4) | 0 |

### CaraVolcan
| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |
|---|---|---|---|---|
| cuerpo, abajo | muro | (0, 3.25, −4) | (26, 10.5, 8) | 0 |
| mentón | muro | (0, 3.25, −8.5) | (18, 10.5, 1) | 0 |
| labio de abajo (pila) | muro | (0, 9.25, −5.5) | (14, 1.5, 11) | 0 |
| columna −X | muro | (−11.75, 3.5, −10.5) | (5.5, 11, 5) | 0 |
| columna −X, arriba | muro | (−11.75, 10.75, −10.12) | (4, 3.5, 4.25) | 0 |
| colmillo −X | muro | (−11.75, 14.25, −9.75) | (2.5, 3.5, 3.5) | 0 |
| mejilla −X | muro | (−9.25, 12.75, −4.5) | (7.5, 8.5, 9) | 0 |
| costado −X | muro | (−14, 13.75, −3.25) | (2, 17.5, 6.5) | 0 |
| columna +X | muro | (11.75, 3.5, −10.5) | (5.5, 11, 5) | 0 |
| columna +X, arriba | muro | (11.75, 10.75, −10.12) | (4, 3.5, 4.25) | 0 |
| colmillo +X | muro | (11.75, 14.25, −9.75) | (2.5, 3.5, 3.5) | 0 |
| mejilla +X | muro | (9.25, 12.75, −4.5) | (7.5, 8.5, 9) | 0 |
| costado +X | muro | (14, 13.75, −3.25) | (2, 17.5, 6.5) | 0 |
| fondo de la boca | muro | (0, 13.5, −1.25) | (11, 7, 2.5) | 0 |
| labio de arriba y ojos | alto | (0, 19.25, −4.25) | (26, 4.5, 8.5) | 0 |
| nariz | alto | (0, 19.5, −9.88) | (7, 4, 2.75) | 0 |
| cejas y diadema | alto | (0, 23.25, −5) | (24.5, 3.5, 10) | 0 |
| tocado | alto | (0, 26.25, −4.38) | (24, 2.5, 8.75) | 0 |

## Lo flojo
- EspadaGigante mide 23.7 de ancho (se pidió 18) y LanzaGigante 20.4 (se pidió 14): es la inclinación más la guarda y el pendón; al pie ocupan 13.5 y 8.
- EspadaPuente mide 21.5 de ancho en la guarda (se pidió 24): las alas son disparejas a propósito. ManoGigante, 16 de fondo (se pidió 17).
- CaraVolcan de lado puro se lee como un bloque con tocado, no como cara: está pensada para verse de frente y de tres cuartos.
- TronoGigante: la cenefa del costado −X queda casi tapada por la tela; en el +X caben tres cuadritos.
- PuertaRoja gasta 990 triángulos (antes 874): los carbones de sus cuatro braseros cuestan más que los cubos de llama. El puente bajó de 744 a 692.
- En la foto de entrada, la cámara pedida (20° hacia abajo) corta lo alto de la puerta; por eso hay un segundo cuadro levantando la vista.
