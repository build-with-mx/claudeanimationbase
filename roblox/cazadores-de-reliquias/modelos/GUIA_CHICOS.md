# Guía para esculpir los enemigos chicos en pixel art

Juego de Roblox «Cazadores de Reliquias» (ruinas antiguas). El usuario ama el jefe de cubos (el Guardián) y preguntó: **«¿Por qué los enemigos chicos no son pixel art, como los jefes?»**. Tiene razón: son lo primero que se ve al jugar. Hay que rehacer los siete con el mismo taller y el mismo tamaño de cuadrito. Antes rechazó otros enemigos por «horribles», «rígidos», genéricos o vacíos; dijo que **cuadrado no significa tieso**. Las animaciones ya están hechas y son muy fluidas: tú haces el cuerpo y ellas lo mueven.

Mira primero, con Read: `ref/frente.png` y `ref/vistas.png` (lo que mandó el usuario), `sal/frente.png` (el Guardián ya hecho), y el jefe de la zona de tu enemigo: `sal/JefeFaraon_frente.png` (para Momia y Chacal), `sal/JefeGuerra_frente.png` (para Esqueleto y Brujo). Los chicos deben verse **de la misma familia** que su jefe: mismos materiales y la misma luz.

## Qué se busca
1. **Una idea fuerte por enemigo**, que se reconozca en negro y a 60 studs, en la pantalla de un celular (ahí mide unos 80 pixeles de alto): silueta con algo que sobresalga (capucha, cuernos, orejas, penacho, hombreras, arma enorme, bolsa…), nada de «persona de cajas».
2. **Proporciones de monstruo de videojuego**: cabeza grande (14–18 cubitos), manos y antebrazos gordos, hombros o cadera con carácter, pies anchos, **arma descomunal**. Que se note su peso y su actitud ya en reposo.
3. **Cara con carácter**: es lo que más se mira. Ojos que brillan bajo una sombra, máscara rota, calavera, hocico… Dibújala cuadrito por cuadrito.
4. **Capas**: cuerpo → ropa o armadura que sobresale 1–3 cubitos → cinturones, placas, correas, vendas → filos claros, remaches, roturas, polvo. Ninguna cara grande lisa ni vacía, y tampoco ruido parejo por todas partes: el detalle se junta en cabeza, pecho y arma.
5. **3 o 4 familias de material + 1 color de luz.** Contraste fuerte de claro y oscuro entre partes vecinas (que el brazo se separe del pecho a la vista).
6. **Cosas que se mueven solas**: 1 a 4 piezas que cuelgan (capa, bufanda, vendas, faldón, penacho, cola) o flotan (piedras, brasas). Dan muchísima vida y ya las mueve el juego.
7. **Asimetría**: un hombro distinto, una venda suelta, un cuerno roto. Hecho a mano, no espejo perfecto (usa `par` para ahorrar y luego agrega lo distinto con `extra` o con otro lienzo).
8. Es una ruina viva: se nota el tiempo.

Todo se pinta desde cero. Nada copiado de juegos, series o películas.

## El esqueleto (obligatorio, para que las animaciones funcionen)
Lee `chico.py` (corto) y `ejemplo_chico.py` (cómo se usa; NO es el nivel de arte). `from chico import *` trae también todo el taller. La API del taller está en `GUIA.md`, sección «El taller» (lee ésa; lo demás de esa guía es para jefes).

- Medidas en **cubitos; 8 = 1 stud**. El frente mira a **−Z**, +X es SU derecha, el piso es y = 0. El enemigo se esculpe a su tamaño real en el juego (`ALTO`), así el cuadrito mide lo mismo que en los jefes.
- 15 partes con nombre fijo: `LowerTorso, UpperTorso, Head` y `Right…`/`Left…` + `UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot`. Se esculpe **de pie, brazos colgando rectos y piernas rectas** (la postura con carácter la ponen las animaciones). Lo que no se mueve aparte (hombreras, collar, cinturón, casco, bolsa en la espalda…) va en el mismo lienzo de su parte.
- Puntos de giro de partida (y, o (x, y)); muévelos hasta un 15 % si tu diseño lo pide. `exportar` avisa si algo se sale de lo que se anima bien:

| Tipo | mide | raíz/cadera | cintura | cuello | hombro | codo | muñeca | pierna x | rodilla | tobillo |
|---|---|---|---|---|---|---|---|---|---|---|
| Saqueador | 48 | 17 | 20 | 33 | 9, 30 | 12.5, 23.5 | 12.5, 17 | 4.5 | 9.5 | 3 |
| Centinela | 54 | 18 | 21 | 38 | 13, 34 | 17, 26.5 | 17, 19 | 6 | 10 | 3.5 |
| Espiritu | 51 | 19 | 22 | 36 | 10, 33 | 14, 25.5 | 14, 18.5 | 4.5 | 11 | 4 |
| Momia | 53 | 18 | 21 | 37 | 12, 33 | 15.5, 25 | 15.5, 17.5 | 5.5 | 10 | 3.5 |
| Chacal | 56 | 22 | 25 | 40 | 10, 37 | 13.5, 29.5 | 13.5, 22 | 4.5 | 13 | 5 |
| Esqueleto | 56 | 22 | 25 | 41 | 10, 38 | 12.5, 30 | 12.5, 22 | 4 | 12 | 3 |
| Brujo | 56 | 20 | 23 | 39 | 10.5, 36 | 14.5, 28 | 14.5, 20.5 | 5 | 11.5 | 3.5 |

- **Que no se abran huecos**: las partes vecinas se enciman 2–3 cubitos en cada articulación, y codos y rodillas llegan a doblarse 90–120°. Funciona muy bien que la parte de abajo entre en una manga, rodillera o codera más ancha. Entre dos piezas del mismo lienzo se ve `L.dentro` (por omisión, piedra oscura): pon el material que toque, p. ej. `L.dentro = NUM["tela"]`.
- **El arma**: `C.arma(L)`. La hoja apunta a **−Z**, el filo mira hacia **−Y**, y es **delgada en X** (3–6 cubitos). El mango pasa por el puño (unos 2.5–3 cubitos debajo de la muñeca). Que la hoja quede más o menos centrada en el mango. Largos de hoy, del puño a la punta: Saqueador 30, Centinela 37, Espíritu 44, Esqueleto 39 (hacha), Chacal 40 (báculo, con otros 22 por atrás). Centinela, Esqueleto y Chacal la agarran **a dos manos**: el mango sale al menos 10 cubitos por detrás del puño (+Z). Momia y Brujo pelean con las manos: hazlas grandes y con garras.
- **Lo que cuelga o flota**: `C.extra(nombre, padre, punto, L, cuelga=dict(punta=…, tope=…, dura=…, atras=…))` o `flota=dict(eje=…, gira=…, sube=…, fase=…)`. Una capa se ve mejor en 2 tramos (el de abajo cuelga del de arriba).

## Presupuesto (salen hasta 15 juntos en un celular)
Meta: 4,000–7,000 triángulos (tope 9,000), ≤ 28 mallas contando las `_luz`, textura ≤ 512×512 (mejor 256×512). Uno o dos colores de luz.

## Cómo trabajar
Carpeta `modelos/`; Python `python`. Escribe SÓLO tus archivos: `<tipo en minúsculas>.py`, `notas/<Tipo>.md` y lo que salga en `sal/` con el nombre de tu Tipo. No edites `taller.py`, `chico.py`, `mueve.py`, `fotos.py`, los visores ni nada más del repositorio. Si hallas un error de las herramientas, resuélvelo en tu archivo y cuéntalo. Nada de git ni internet. Otros usan esta misma computadora: no dejes procesos abiertos.

Ciclo: bloques grandes → **`python mueve.py <Tipo>`** (6 segundos: hoja con reposo, caminar, correr, alerta y todos sus ataques con las animaciones reales del juego) → corrige silueta y huecos → detalle → `vistas("<Tipo>")` de `fotos.py` (cuatro lados) → corrige… Mínimo cuatro vueltas. Para ver de cerca un momento: `from mueve import *; E = escena([("<Tipo>",0,0,[("espera",1),("hace","golpe",.6)])]); hoja(E,"sal/<Tipo>_zoom.jpg",n=6,vista="frente",tam=(560,620),columnas=3)` (gestos: `golpe`, `orbes` los que lanzan magia, `suelo` el Brujo, `alerta`).

Sé tu crítico más duro: ¿se ve tan rico y tan limpio como el Guardián?, ¿lo reconocerías en miniatura?, ¿la cara asusta o da curiosidad?, ¿se ve bien en movimiento, de lado y por detrás?, ¿las manos o el arma atraviesan el cuerpo?, ¿se abre algún hueco?

## Qué entregar por enemigo
1. `<tipo>.py` que genera el modelo de principio a fin sin argumentos; `exportar` debe decir que sirve para el juego (sin MAL).
2. Fotos finales, miradas por ti: `sal/<Tipo>_vistas.png`, `sal/<Tipo>_frente.png` (retrato 3/4 en su guardia o en pleno ataque, 1000×1000, con `retrato`/`tomar` o con `hoja(E, …, momentos=[t], columnas=1, tam=(1000,1000))`), `sal/<Tipo>_mueve.jpg`.
3. `notas/<Tipo>.md` corto: qué es cada pieza extra, colores (#hex) de su luz y de su polvo al caer, y qué no quedó como querías.
