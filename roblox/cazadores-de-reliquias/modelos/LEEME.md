# El taller: con esto se esculpe y se pinta todo el juego

Jefes, enemigos, cofres, armas, equipo, ruinas, árboles, cielos, pisos e iconos salen de estos programas. No hay ningún modelo bajado de
internet: cada archivo de Python arma su pieza cubito por cubito (8 cubitos = 1 stud), la pinta y la guarda. Si se corre otra vez, sale idéntica.

| Qué | Archivos |
|---|---|
| Herramientas | `taller.py` (esculpir y pintar), `chico.py` (enemigos con esqueleto de persona), `fiera.py` (enemigos de cuatro patas), `fotos.py` + `visor.mjs` (retratos), `mueve.py` + `visor_mueve.mjs` (los ve moverse con las animaciones del juego; los de cuatro patas, con `mueve_fiera.py`; las mascotas, con `mueve_cria.py`) |
| Guías de estilo | `GUIA.md` (jefes), `GUIA_JEFES.md` (moverlos en el juego), `GUIA_CHICOS.md`, `GUIA_CRIAS.md` (mascotas), `GUIA_MUNDO.md`; lo que se pensó de cada uno está en `notas/` |
| Jefes | `guardian`, `alba`, `faraon`, `automata`, `guerra`, `fenix`, `leviatan`, `dragon`, `dios` |
| Enemigos chicos | `saqueador`, `centinela`, `espiritu`, `momia`, `chacal`, `esqueleto`, `brujo`; los del valle nevado: `lobo_cristal`, `alfa` (el mismo lobo, más grande y con cicatriz) y `escarchado` |
| Mascotas (la cría de cada jefe) | `cria_piedra`, `cria_alba`, `cria_faraon`, `cria_automata`, `cria_guerra`, `cria_fenix`, `cria_leviatan`, `cria_dragon`, `cria_dios`; lo que comparten (cómo se arma un cuerpo de pocas piezas que camina, flota, vuela o nada con `src/client/Crias.luau`) está en `cria` |
| Vecinos del refugio | `herrera`, `mercader`, `guardiana`, `maestra`, `cartografo`, `hortelana`, `abuelo`, `cazador` (el de las misiones): el mismo esqueleto que los enemigos chicos; lo que comparten (pieles, cara, manos, ropa) está en `vecinos_base` |
| Mundo | `naturaleza` (riscos y plantas), `ruinas` (ruinas y campamento), `fundicion`, `nido`, `abismo` (el templo hundido y el barco encallado), `cima` (el templo del Dragón sobre las nubes y su campanario), `atrio` (la plaza del cielo del Dios y la Puerta de los Ocho Sellos), `selva` (orillas de las lomas, plantas de hoja grande y lo de cada campamento), `hitos` (la ceiba, la pirámide, el acueducto, los puentes y la fachada del Templo hundido), `rio` (el agua que corre y la cascada, en cuatro cuadros), `aldea` (casas, mercado, estanque, fuente, huerto, animales y el patio de práctica del refugio), `batalla` (la zona roja: orillas de ceniza y lava, flechas del tamaño de un árbol, basaltos y los dos fortines), `gigantes` (las armas colosales, el yelmo, el trono y los puentes), `templo_guardian` (el patio del Guardián por dentro: su rostro, sus manos, los altares, las raíces), `tumba` (la cámara del Faraón; lo pintado en los muros sale de `egipto`), `fortaleza` (la del Señor de la Guerra), `suelos` (los pisos del templo y de la fortaleza, que no caben con lo demás), `alborada` (la cima de Alba: el reloj de sol, las espadas vencidas, las alas y lo que flota), `glaciar` (el coloso dormido, los riscos, la cueva, la cascada y la grieta por donde se entra al valle), `nieve` (orillas, pinos, guaridas y campamentos del valle), `templo`, `cofres`, `armas` (armas y equipo) |
| Efectos de poderes y armas | Se modelan con caras (`facetas.py`), se pasan a cubitos (`cubitos.py`; `en_cubos.py` dice de qué tamaño y cuáles no) y lo que es puro filo o pura luz se pone cubo por cubo (`a_mano.py`: tajos, rayos, espirales, soles). Las piezas: `hielo`, `golpe` (medias lunas, cráter y rocas que usan todos), `formas_a` (dragón, segador, halcón y alas, coloso, faraón), `formas_b` (fuego, rayo, roca, sombra, cosmos, luz), `formas_c` (el fuego y las plumas del Fénix, rojas y celestes), `poder_mar` (olas, chorro, espinas y remolino del Leviatán), `poder_jade` (cristales, llamas de nube, perla y plumas del Dragón), `poder_divino` (bloques, espadas, columnas de sol y de sombra, estrellas y el cristal del Dios), `escombros` (lo que sale volando y lo que sueltan los jefes: cubos del templo, chatarra, mármol, obsidiana, olas de arena, las alas de espadas de Alba) |
| Texturas ligeras | `adelgaza` acomoda bien juntos los recortes de color de cada modelo ya esculpido y le quita lo que sobra, sin cambiar un solo punto: un celular guarda cada textura completa en su memoria. También junta en el modelo `Puertas` lo que se ve desde el mapa de los cinco lugares apartados. `todo.py` lo corre solo |
| Imágenes | `cielos` (y dibujos de humo, llamas, astros), `baldosas` (materiales del mapa), `iconos`, `interfaz` (las piezas del menú: losas, botones, tarjetas, pedestal; también escribe `src/client/Menu/Lamina.luau`; y las de la pantalla de juego, en la lámina `UiHud`), `efectos` (sellos, estelas y partículas: `efectos_base` tiene los pinceles y `efectos_px` los dibujos en pixeles gordos y cuatro tonos; `efectos_t7`, la cortina de cada jefe con su cara) |
| Estampas (los dibujos grandes a todo color de poderes y armas) | `estampas` las pinta; `estampas_base` tiene los pinceles y la escala de siete tonos de cada familia; hay un archivo por familia: `estampas_fuego`, `_hielo`, `_rayo`, `_sombra`, `_cosmos`, `_maldicion`, `_runas`, `_espada`, `_lanza`, `_martillo`, `_alba`, `_arco`, `_guadana`, `_dragon`; las de los jefes: `estampas_guardian`, `_celeste` (el fuego azul del Fénix), `_jade` y `_dios`; y `estampas_chicos`, los golpes de los enemigos chicos. `lupa` agranda los cuadros de una para revisarla. `despierta` las repinta en el segundo color de su reliquia, el de los reworks (`EstFuegoEstalla` → `EstFuego2Estalla`): si cambia una de siempre, hay que volver a correrlo |
| Retratos (el viejo cazador y la herrera en el cuadro donde hablan) | `retratos.py <carpeta>`: una fila por persona y cuatro gestos (calma, habla, parpadea, contento), escritos en letras; sale `Retratos.png` |
| El terreno de la selva | `relieve` decide dónde hay lomas, río, senderos, árboles y piedras, y lo escribe en `src/shared/RelieveDatos.luau`. Si cambia, hay que volver a correr `rio` (pinta el agua sobre ese cauce) |
| El terreno de la zona roja | `roja` decide dónde hay lomas, lava, puentes y fortines, y qué se queda clavado en cada lugar; lo escribe en `src/shared/RojaDatos.luau`. `lava` pinta la lava en cuatro cuadros, y `agua`, el agua quieta y las cascadas del templo |
| El terreno del valle nevado | `valle` decide dónde están el lago, el camino, las terrazas y los campamentos, y qué hay encima; lo escribe en `src/shared/NieveDatos.luau`. `glaciar.py choques` y `nieve.py choques` miden las piezas y `choques_nieve` pasa esos bloques a `src/server/ChoquesNieve.luau` |
| Las afueras del refugio | `afueras` decide de qué es el suelo alrededor del refugio (senderos, huertas, orilla quemada) y qué hay encima, y lo escribe en `src/shared/Afueras.luau`. El plano de adentro, `src/shared/Aldea.luau`, se corrige a mano: una letra por cuadro de 4 studs |
| El mapa del menú | `mapa` pinta el mundo con los datos del juego (`RelieveDatos.luau`, `RojaDatos.luau`, `Aldea.luau`, `Afueras.luau` y `Config.luau`; del valle nevado sólo pinta su entrada), sus piezas sueltas y la flecha de «Guíame», y escribe `src/client/Menu/LaminaMapa.luau`. Si cambian `relieve`, `roja`, el refugio o sus afueras, o un campamento se muda, hay que volver a correrlo |
| Pantalla de carga | `portada` dibuja el título letra por letra y convierte en pixeles la foto `escena=carga` de `pruebas/vistas/portada.luau`. `boceto` pinta la misma escena en 128 × 72 cuadros y la escribe en `src/primero/Boceto.luau`, para que se vea sin haber bajado nada |
| Icono y portadas | `pases` deja a su medida las fotos de `pruebas/vistas/portada.luau`; van en `imagenes/` |
| Lo que se vende con Robux | `ventas` pinta los 32 dibujos de la ventana de compra con los iconos del juego (y los dos exclusivos, que dibuja `pases`); van en `imagenes/ventas/` y los sube `herramientas/tienda.py` |
| Música | [`musica/`](musica/LEEME.md): las canciones, escritas nota por nota |

## Cómo se usa

Python 3 con `bpy` (Blender como librería), `numpy` y `pillow`; para las fotos, además, Node con Playwright y three.js (el mismo que usa `herramientas/simulador/vista.mjs`).

```
cd roblox/cazadores-de-reliquias/modelos
python todo.py                 # arma todo y lo deja en .herramientas/ (sin nombres: todo; con nombres: sólo ésos)
python fotos_fenix.py          # retratos, en sal/
python mueve.py Saqueador      # el enemigo caminando y atacando
python mueve_fiera.py Alfa lado   # lo mismo, para los de cuatro patas
python choques.py              # ¿se choca donde se ve la piedra? (compara los bloques del servidor con lo esculpido)
python hundidos.py Campo       # camina por una sala y dice dónde tu cuerpo se mete en lo que se ve, o choca con nada
python estampas.py EstFuego     # las estampas de una familia, en imagenes/ (con --hoja salida.jpg, sólo la hoja para revisarlas)
python despierta.py <carpeta de imágenes> Fuego   # las mismas, en el segundo color (con --hoja salida.jpg, sólo para compararlas)
python estampas.py --medidas ../../..   # escribe src/shared/Hojas.luau: el juego lo necesita si una estampa es nueva o cambió de tamaño
```

Desde la raíz del repositorio, lo que cambió se sube a Roblox con `herramientas/modelos.py` (que también escribe su ficha en `src/server/Fichas/`),
`herramientas/imagenes.py` y `herramientas/texturas.py`; luego `herramientas/hornear.py`, que deja listas las de los modelos para los celulares
(publicar por la nube no lo hace solo, y en Studio no se nota), y al final `herramientas/nube.py publicar`.

## Cosas que cuestan caras si se olvidan

- **Una estampa se lee por su silueta**, vista por la espalda del jugador y en un celular: una figura clara y grande, con orilla oscura, tonos medios en
  las caras y blanco sólo en el filo. Nada que parezca otra cosa al girar (cruces, estrellas de seis picos, aros con mira, remolinos de cuatro ganchos).
- **Todo en pixel art, también los efectos**: un cubito o un pixel de un efecto mide de 0.3 a 0.5 studs en el juego. Más fino se ve como una
  línea lisa desde la cámara del jugador. La luz va en cuatro tonos parejos (1, 0.75, 0.5, 0.25), cada uno en su malla: el juego los pinta.
- **En el `.glb` todo está girado media vuelta** respecto a como sale en el juego: ahí (x, z) son (−x, −z). La ficha `.json` ya viene derecha
  (el frente mira a −Z). Al poner bloques para chocar, mide con la ficha y pasa `choques.py` y `hundidos.py`.
- Lo que brilla va en mallas aparte (`<pieza>_luz`): Roblox no recibe la luz de la textura.
- Una sola textura por modelo. Jefes: hasta 55,000 triángulos y 90 mallas; enemigos chicos, 9,000 y 28.
- **Esa textura ocupa memoria completa en el celular mientras una sola de sus piezas esté en el mundo.** Si de un lugar apartado se ve algo desde el
  mapa (su entrada), esa pieza va en la lista `PUERTAS` de `adelgaza.py`. Cuánto ocupa cada modelo queda en su ficha (`pesa`, en MB) y la prueba
  `ligero` no deja pasar de 70 MB a quien va entrando.
- Un cielo tiene seis caras vistas desde adentro; girando a la derecha se pasa por Lf → Bk → Rt → Ft, y Up queda sobre Lf.
