# El mapa del mundo: dónde quedó cada cosa

Todo en **pixeles del dibujo** (240 x 312; 1 pixel = 4 studs; `x = 120 + X/4`, `y = 180 + Z/4`). En la imagen guardada cada pixel va al doble.
Lo pinta `modelos/mapa.py [carpeta de salida]` (menos de 2 segundos) y estos mismos datos quedan en `src/client/Menu/LaminaMapa.luau`.

- `centro`: el centro del dibujo. `caja`: lo que ocupa (x0, y0, x1, y1, incluidos).
- `placa`: dónde conviene poner **el centro** de la placa de nivel para no tapar el dibujo. En los campamentos queda abajo a la derecha
  (tapa sólo la esquina); en los jefes, abajo al centro (la corona de la placa pisa uno o dos pixeles de los pies).
- Los letreros redondos `Altar` y `Forja` van justo arriba de su dibujo; el de `Coliseo`, en la arena misma (su centro).

| lugar | centro | placa (centro) | caja |
|---|---|---|---|
| Saqueador1 | (107, 136) | (116, 142) | (100, 132, 114, 141) |
| Saqueador2 | (132, 143) | (141, 149) | (125, 139, 139, 148) |
| Centinela1 | (134, 125) | (141, 132) | (127, 121, 141, 130) |
| Centinela2 | (91, 140) | (90, 147) | (84, 136, 98, 145) |
| Centinela3 | (152, 130) | (161, 136) | (145, 126, 159, 135) |
| Espiritu1 | (107, 99) | (117, 105) | (100, 94, 115, 104) |
| Espiritu2 | (132, 79) | (142, 85) | (125, 74, 140, 84) |
| Centinela4 | (108, 76) | (117, 82) | (101, 72, 115, 81) |
| Momia1 | (89, 103) | (98, 110) | (82, 98, 96, 109) |
| Chacal1 | (81, 76) | (94, 83) | (75, 70, 88, 82) |
| Esqueleto1 | (149, 102) | (160, 107) | (142, 98, 156, 106) |
| Brujo1 | (156, 86) | (165, 91) | (150, 82, 163, 90) |
| Saqueador3 | (141, 228) | (153, 227) | (134, 224, 148, 233) |
| Centinela5 | (99, 228) | (87, 229) | (92, 224, 106, 233) |
| Esqueleto2 | (91, 276) | (104, 278) | (84, 272, 98, 280) |
| Brujo2 | (148, 276) | (160, 277) | (142, 272, 155, 280) |
| JefePiedra | (120, 37) | (120, 53) | (108, 30, 132, 45) |
| JefeFaraon | (40, 108) | (40, 127) | (30, 100, 50, 117) |
| JefeGuerra | (197, 109) | (197, 127) | (186, 102, 209, 117) |
| JefeDragon | (33, 56) | (32, 79) | (15, 41, 51, 72) |
| JefeLeviatan | (32, 156) | (32, 168) | (9, 141, 56, 172) |
| JefeDios | (32, 192) | (32, 210) | (21, 178, 43, 206) |
| JefeFenix | (207, 48) | (207, 66) | (189, 39, 225, 57) |
| JefeAutomata | (207, 158) | (207, 170) | (196, 148, 218, 168) |
| JefeAlba | (207, 196) | (207, 208) | (199, 182, 215, 211) |
| Altar | (114, 180) | (105, 180) | (110, 175, 119, 185) |
| Forja | (132, 180) | (145, 178) | (126, 174, 138, 186) |
| Coliseo | (120, 255) | (120, 257) | (97, 235, 143, 276) |
| PuertaCima | (88, 91) | — | (82, 86, 94, 96) |
| PuertaAbismo | (83, 152) | — | (77, 147, 90, 158) |
| PuertaAtrio | (82, 178) | — | (76, 172, 88, 185) |
| PuertaNido | (159, 101) | — | (156, 96, 162, 106) |
| PuertaFundicion | (156, 158) | — | (152, 154, 160, 162) |
| PuertaTumba | (67, 115) | — | (64, 110, 69, 119) |
| PuertaFortaleza | (173, 115) | — | (170, 110, 176, 120) |

## Listones de zona (centro del listón, 13 de alto; se estira de en medio)

- `Ruinas` (120, 8): sobre el acantilado del norte, que es puro adorno.
- `Refugio` (120, 207): debajo de la plaza, al sur; deja libres el altar, la forja y el punto de aparición.
- `ZonaRoja` (120, 303) (el listón rojo): en el acantilado del sur, debajo del trono. Arriba de la zona estorbaría a los dos campamentos de la entrada.

## Cosas que conviene saber

- Placas que moví a mano para que no tapen al vecino: Brujo1 (165, 91), Centinela1 (141, 132), Centinela2 (90, 147) y las cuatro de la zona roja (Centinela5, Saqueador3, Esqueleto2, Brujo2), que taparían la lanza, la espada, la mano y el hacha.
- La estampa del Pedestal del Alba es la caja (180, 178)-(235, 214): la pieza `Alba` (55 x 36) se pone con su esquina en (180, 178) y tapa toda la tinta.
- El signo `Pregunta` queda bien centrado en (207, 204), sobre la torre.
- Las líneas de puntos salen de cada estampa a su puerta: campanario, barco, puerta de los sellos, pluma y elevador (en la tabla: `PuertaCima`, `PuertaAbismo`, `PuertaAtrio`, `PuertaNido`, `PuertaFundicion`).
- Cuadros: `MapaMundo.png` trae el 1 y el 2 lado a lado, `MapaMundoB.png` el 3 y el 4 (cada uno 480 x 624 ya al doble). Entre cuadros sólo cambia lo que se mueve (unos 1 600 pixeles de 74 880).
- Piezas (lámina `UiMapa`, en pixeles de la imagen ya al doble): Alba, Altar, Aro1, Aro2, Aro3, Aro4, Coliseo, Forja, Jefe1A, Jefe1R, Jefe1V, Jefe2A, Jefe2R, Jefe2V, Liston, ListonRojo, Nivel1A, Nivel1R, Nivel1V, Nivel2A, Nivel2R, Nivel2V, Pregunta, Senal1, Senal2, Vencido, Yo0, Yo1, Yo2, Yo3, Yo4, Yo5, Yo6, Yo7.
- Símbolos: no hay cruces ni «+» o «×» dentro de aros, cuadros o rombos (las gemas son bloques llenos con una esquina de brillo; la puerta de los sellos son aros concéntricos). Sólo el letrero `Coliseo` lleva dos espadas cruzadas.
- No se dibujó ningún cofre, cueva ni cuarto secreto, y no hay nada llamativo en (73, 54), (26, 133) ni (73, 255).

## La franja del refugio

- El suelo de la franja (x 70–169, y 160–214) sale de las letras de `Aldea.Plano` y `Afueras.Plano` (`suelo_refugio`); árboles, peñascos,
  plataneras, troje, carreta, empalizada y árboles secos, de `Afueras.Cosas`; las huertas, de `Afueras.Campos`; muñecos y dianas, de
  `Aldea.Practica`. Lo demás (casas, toldos, estanque, fuente, pozo, tablero, fogata, coloso) va a mano en `refugio()`.
- Todo eso se pinta al final con `refugio_despues`, recortado a la franja: nada se encima en los lugares de alrededor.
- Las estelas están más separadas que de verdad (cada 4 pixeles en vez de 2.5, y a y 168–171 / 188–191) para que se lean sueltas y no
  choquen con la puerta redonda. Colores en el orden de `Config.Sellos` (copiados en `COLOR_SELLO`).
- Los letreros `Altar` y `Forja` van a los lados de su dibujo (`LETRERO`): arriba, como los demás, taparían el mercado y el patio de práctica.
- Se mueve: humo de la forja y de la casa de paja, ventanas, chorro de la fuente, brillos del estanque y de las flores azules, la llama
  de las huertas, un vecino en la calzada, la fogata y ascuas en la orilla quemada.

## La zona roja

- El suelo (x 70–169, y 215–294) sale cuadro por cuadro de `RojaDatos.luau` (`suelo_rojo`): ceniza según su altura con la cara de cada
  escalón, lava, costra, hueso, tierra roja, calzada y patios. Flechas, árboles de brasas y basaltos, de sus mismas listas.
- Los gigantes van a mano, más grandes que de verdad para que se reconozcan: colmillos de la entrada, espada, lanza, yelmo, escudo (con su
  cara de fiera), mano, hacha, trono y la cara que vomita la lava. La espada caída que sirve de puente, en `espada_puente`.
- De los dos encapuchados sólo se pinta el de la derecha: con los dos no cabe el trono.
- Se mueve: la lava (`magma`), las llamas de los braseros y las torres, y las ascuas.
