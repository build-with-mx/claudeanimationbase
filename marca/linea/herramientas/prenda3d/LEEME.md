# Prendas en 3D

Con esto una prenda de la marca pasa de **patrón plano** a **modelo 3D con fotos de estudio**:
se dibujan las piezas en milímetros, se cosen, se dejan caer sobre un maniquí con una simulación
de tela (formfabric), se les pone el estampado ya aprobado y se fotografían en Blender con luz de estudio.

Sale: fotos de producto (con maniquí y sin él), un video giratorio, una hoja de presentación, un visor
para girar la prenda (un solo archivo `.html` que abre en computadora y celular) y un modelo `.glb`
(el formato 3D que aceptan Blender, visores web y la mayoría de las tiendas).

**No es** un archivo para fábrica: las medidas son propuestas hasta tener una muestra física, y un
estampado sacado de una imagen de concepto queda aproximado.

## Pasos

Todo se corre desde esta carpeta. `SIM` es la carpeta de trabajo que tú elijas (fuera del repo, es pesada).

| # | Qué hace | Comando | Tarda |
|---|----------|---------|-------|
| 1 | Dibuja el patrón (8 piezas; 6 si va sin puños: `CUFF=0 SE=260`), lo cose, simula la caída y baja los brazos del maniquí | `python3 prenda.py 14 150 SIM` | 6 a 7 min |
| 2 | Revisa que la tela no haya quedado cruzada ni un puño (o la orilla de una manga) doblado (debe terminar en `BIEN`) | `python3 revisar_sim.py SIM SIM/revision.png` | segundos |
| 2b | Vista rápida sin estampado, para revisar la forma | `python3 prev.py SIM/prenda.obj SIM/prev.png` | segundos |
| 3 | Estampado por capas + malla con grosor + maniquí + sombras + visor + GLB | `./hacer.sh SIM frente.jpg espalda.jpg fuentes/UnifrakturCook-Bold.ttf "Título" "Subtítulo"` | 4 min |
| 4 | Fotos de estudio, video giratorio y hoja de presentación | `./entrega.sh SIM carpeta_de_salida hoja.json` | ~1 h 20 con Blender · 3 min sin él |

Para probar rápido una medida: `python3 prenda.py 22 80 prueba L=820` (1 a 2 min, malla más gruesa).
Para probar la luz o el encuadre de una foto: `estudio.py SIM SIM/prueba --prueba --tomas frente --lado 640 --muestras 32` (20 s).

**Tela pesada y forro.** `gsm=320` simula una tela del cuerpo de 320 g/m² (sin él, el jersey del simulador, de
176 g/m²): más peso, más grosor y más rigidez. `forro=170` simula el frente forrado como una tela doble (suma el
peso del forro y un poco de rigidez). Ejemplo: `python3 prenda.py 16 150 SIM <medidas> gsm=320 forro=170`. Es una
aproximación: el motor no tiene dos capas reales, y la vista de la nuca no se simula.

**Sin estampado.** `LISO=1 bash hacer.sh …` (o `estampado.py … --liso`) arma la textura sin la tinta del estampado:
tela lisa con los rótulos bordados, el canalé, las costuras y la etiqueta. Las fotos de concepto se siguen pasando
porque de ellas se calca el rótulo.

### Otra talla u otro cuerpo

Para ver cómo le queda una talla a una persona distinta del maniquí de fábrica:

1. **Las medidas de la prenda** salen del `medidas.json` de confección:
   `python3 ../confeccion/a_3d.py ../../reliq-termica/confeccion/medidas.json` imprime la línea
   `HC=… L=… NW=… FD=… BD=… SX=… SD=… AH=… SL=…` que pide `prenda.py` (y `CUFF=0 SE=…` si la prenda va sin puños).
2. **El maniquí** se pide en el mismo comando: `cuerpo=alto:1800,pecho:1000,cintura:820,cadera:980,hombros:395,brazo:565`
   (mm). `hombros` y `brazo` van de articulación a articulación, no con cinta: el de fábrica mide alto 1730,
   pecho 936, cintura 746, cadera 944, hombros 373 y brazo 520. Las medidas del cuerpo de una persona real
   **no se escriben en ningún archivo del repositorio** (es público): van solo en el comando.
3. **Antes de simular, mirar la colocación** (8 segundos): `python3 prenda.py 16 1 SIM <medidas> cuerpo=… solo=colocar`.
   La línea `triángulos cruzados en cada pasada` debe acabar en 0; si no, se cambia la separación de malla
   1 mm y se repite. La línea `colocación medida` dice dónde quedaron la boca de la manga y el puño.
4. **Simular con malla más gruesa en cuello y puños**: `python3 prenda.py 16 150 SIM <medidas> cuerpo=… pdf=22`
   y revisar con `revisar_sim.py`.
5. **Foto de cuerpo entero con marcas de largo**, para decidir hasta dónde llega:
   `estudio.py SIM SIM/estudio --tomas cuerpo-frente` y luego
   `python3 largos.py SIM SIM/estudio/cuerpo-frente.png largos.jpg 76 84`.

### Qué es cada archivo

- `prenda.py`: las medidas (tabla `M`, en mm), las 8 piezas (frente, espalda, dos mangas, cuello de canalé
  en dos mitades y dos puños; con `CUFF=0` son 6: sin puños, cada manga es una sola pieza de largo `SL` y
  `SE` es el contorno de su orilla), qué borde se cose con cuál, y la simulación en dos tiempos: primero la tela
  cae con los brazos del maniquí abiertos y después los brazos bajan poco a poco con la tela siguiéndolos.
  Antes de simular corrige la colocación de la espalda (ver "Lo que ya aprendimos").
  Para otra prenda se copia y se cambian piezas y costuras.
- `revisar_sim.py`: la revisión después de simular. Cuenta en cuántos tramos la tela del frente y de la
  espalda se regresa sobre sí misma y si los puños (sin puños, los últimos 6 cm de cada manga) miran hacia
  afuera, dice a cuántos milímetros de la muñeca terminó cada manga y dibuja un mapa de los dobleces.
- `estampado.py`: arma la textura **por capas**, como un diseño y no como una foto pegada:
  tela nueva y limpia (negro lavado, con desgaste en costuras) → la tinta separada de cada foto →
  humo que sigue hacia los costados, la espalda y la vuelta de las mangas → confección (canalé del cuello
  y de los puños sobre sus propias piezas, costuras a la vista, dobladillo como banda con relieve —también en
  la boca de cada manga si no hay puños—, etiqueta). También escribe el
  "mapa de material": qué tan alto queda cada punto (canalé, costuras, pespuntes) y dónde hay tejido waffle.
- `fotos_reliq.py`: los puntos medidos a mano sobre cada foto (centro, escala, contorno visible, mangas y
  la línea del dobladillo, donde se corta el dibujo). Con fotos nuevas hay que volver a medirlos.
- `malla.py`: afina la malla, une las costuras (también las fruncidas, como la del puño), le da grosor a la
  tela (más al canalé; en los dobladillos, tela doble con la orilla redonda) y escribe el `.glb`.
- `normales.py`: el relieve (waffle, canalé, costuras) como mapa de normales para el `.glb`.
- `maniqui.py`: saca de formfabric el maniquí con su pose, para mostrar la prenda puesta.
- `estudio.py`: **las fotos de estudio, con Blender.** Arma la escena (fondo sin fin, siete luces de caja
  suave, cámara de 85 mm), le pone a la tela relieve de waffle y pelusa, corta la cabeza del maniquí como
  en los de tienda, cose una etiqueta tejida por dentro de la nuca y saca 13 tomas: cinco generales con
  maniquí, dos "fantasma" (sin maniquí, como las de tienda en línea) y seis detalles; con rótulo, dos
  detalles más (`detalle-rotulo` y, si es bordado, `detalle-bordado`). También el giro. Si el rótulo es
  bordado, le pone encima su relieve como malla aparte (`relieve_bordado`) con material de hilo (`mat_hilo`).
- `rotulo.py`: calca un rótulo (texto o logo) de la imagen de concepto y lo deja limpio: silueta a buena
  resolución y el vector (`.svg`, con 5 mm de margen) a tamaño real para quien lo vaya a estampar o bordar.
  Quita o cierra sin avisar los trazos y rendijas de menos de 1 mm (`linea_min`), y en tamaño chico engorda
  el rótulo; solo imprime la medida y la línea mínima. El centrado en el eje del dibujo lo hace `estampado.py`
  con el centro que da `fotos_reliq.py`.
- `bordado.py`: convierte la silueta del rótulo en bordado. Dos estilos: `realce` (el de ahora: lomo como
  cojín de hasta 2.2 mm, hilo a lo largo de cada trazo, orilla dentada; con `cruza` es satén angosto, para
  letras chicas) y `plano` (relleno tatami y satén, casi sin relieve). Guarda color, fibras, relieve (16 bits)
  y dirección del hilo como imágenes, y estima el rango de puntadas. Se usa desde `estampado.py`; también
  solo: `python3 bordado.py <foto> <caja> <ancho_mm> <salida>`.
- `largos.py`: sobre una foto de cuerpo entero marca hasta dónde llegaría la prenda con otros largos
  (rayas punteadas), para decidir el largo sin volver a simular. Es una guía, no una simulación.
- `visor.tpl.html` + `visor.py`: el visor 3D para girar la prenda (hecho aquí, sin bibliotecas externas).
  El maniquí se desvanece bajo el dobladillo y arriba del cuello. Con `?piso` en la dirección sale entero.
- `fotos.js`: abre el visor en un navegador sin pantalla para hornear sus sombras y capturar la hoja.
- `hoja.tpl.html`: la hoja de presentación. Los textos (nombre, paleta, detalles, medidas) y qué fotos
  lleva van en un `hoja.json` junto a la prenda. Mide 2400 px de ancho y crece hacia abajo si los textos
  no caben (antes se cortaba la nota del pie).
- `hacer.sh`, `entrega.sh`: encadenan lo anterior.
- `ffenv.py`: conecta con el motor de formfabric.
- `fuentes/UnifrakturCook-Bold.ttf`: letra gótica libre (licencia SIL Open Font 1.1, de j. 'mach'
  wust y Peter Wiegel) para re-escribir textos pequeños que la imagen trae mal y para las etiquetas.

## El motor de tela (una sola vez por máquina)

La simulación la hace formfabric (repositorio `build-with-mx/formfabric`). Su motor se compila
y el resultado se guarda en `.herramientas/formfabric-motor/` (carpeta que git ignora, pesa 12 MB):

```bash
cd /home/user/build-with-mx/formfabric/native
cargo build --release --locked -p ffb-py --no-default-features -j 4      # ~10 min
mkdir -p <repo>/.herramientas/formfabric-motor
cp target/release/libffb_engine.so <repo>/.herramientas/formfabric-motor/ffb_engine.abi3.so
```

Compilar descarga la versión de Rust que pide formfabric. Si formfabric está en otra carpeta:
`FORMFABRIC_DIR=/ruta python3 prenda.py …`.
También se usan `numpy`, `Pillow`, `node` con Playwright y `ffmpeg`, que ya vienen en la sesión en la nube.

## Fotos de estudio: Blender (una sola vez por máquina, con permiso)

Blender se instala como módulo de Python (`bpy`), sin ventanas, en `.herramientas/blender/` (git la ignora;
pesa casi 1 GB). **Es una instalación: se le pregunta al usuario antes.** En la nube se pierde al cerrar
la sesión y hay que repetirla.

```bash
python3.11 -m venv <repo>/.herramientas/blender/venv                    # bpy 4.5 pide Python 3.11
<repo>/.herramientas/blender/venv/bin/pip install bpy==4.5.17 numpy pillow
```

Se usa siempre con ese Python: `<repo>/.herramientas/blender/venv/bin/python estudio.py SIM salida …`.
Sin tarjeta gráfica (4 núcleos) cada foto de 1600 px tarda ~4 min y cada detalle 2 a 3 min.
`entrega.sh` lo usa solo si está instalado; si no, saca las fotos del visor web.

## Lo que ya aprendimos (para no repetirlo)

Simulación:

- La simulación se corta a los 20 segundos por llamada; `prenda.py` ya la repite hasta completar
  los cuadros. Si la prenda sale arrugada bajo los brazos, faltaron cuadros.
- Malla de 14 mm **en todas las piezas** para el prototipo. Con cuello y puños a 10 mm la simulación se fue
  haciendo más lenta (de 1 a 19 s por cuadro) y al bajar los brazos la prenda terminó anudada. En otro
  maniquí: 16 mm y `pdf=22` (ver "Otro maniquí u otra manga").
- `piel=` es la separación entre tela y maniquí (mm) y va en los ajustes de la simulación (`sim_settings`),
  no en `body_set`. Con 12 mm el puño de 24 cm queda forzado sobre el antebrazo; con 8 mm queda bien.
- **El pliegue al centro de la espalda venía de la colocación, no de la simulación.** Al colocar una pieza,
  formfabric la separa del cuerpo siguiendo su silueta; donde el cuerpo tiene una hendidura (entre los
  glúteos) esa separación deja la tela doblada en Z sobre sí misma desde el cuadro 0. En la espalda ese
  cruce cuelga libre y nunca se deshace: la prenda cae con un rizo de tela escondido al centro, de la
  cadera al bajo, que casi no se ve en la vista rápida y sí con luz de estudio. Parece un pellizco entre
  los glúteos y no lo es: no se quita con más `piel`, ni colocando la pieza más lejos (empeora), ni con
  la corrección de cruces del motor. `prenda.py` ahora corrige la colocación antes de simular (`descruzar`):
  busca los triángulos volteados respecto a la tela que los rodea y vuelve a tender lisa esa zona.
  Solo la espalda: los cruces del frente y de las mangas se deshacen solos al simular.
  Medido en la térmica: 81 triángulos cruzados en una franja de 2 cm al centro (del bajo a 25 cm de alto) y
  dos pares junto a las sisas. La corrección vuelve a tender una franja de 17.5 cm de ancho al centro (hasta
  32 cm del bajo; la tela se mueve 27 mm como mucho) y un parche de unos 15 cm junto a cada sisa (hasta 50 mm).
  Es el punto de partida lo que se corrige; la caída de esas zonas sigue siendo simulada.
- Si un pliegue no se quita con nada, exporta el cuadro 0 (`diag=0`) y mira ahí primero.
- **La simulación es sensible.** Dejando caer la tela con los brazos a 25° del cuerpo (`brazo0=16`), 8 de 10
  corridas se volvieron inestables (en el registro la velocidad máxima se queda pegada en 1200 y cada cuadro
  tarda más, de 1 a 19 s); en las dos que se revisaron, la manga y el cuerpo estaban anudados en una axila.
  Con los brazos a 33° (`brazo0=8`, el valor de fábrica ahora) y `desenredo=normal` cae limpia. Aun así, un
  cambio pequeño puede dejar un puño doblado: después de simular se corre siempre `revisar_sim.py`, y si
  sale `REVISAR` se prueba otro `brazo0` (de 6 a 10).
- **Cuello de canalé como pieza cosida:** dos medias lunas con la forma exacta del escote (no una tira
  recta estirada), cosidas 1 a 1 al cuerpo y entre sí sobre los hombros. Así no se resbala. Lo que sí
  falló antes: el elástico de formfabric (`finish_add`), que tiraba la prenda de los hombros.
- **Puños como pieza cosida:** un rectángulo cerrado en tubo y cosido a la boca de la manga con fruncido
  (`ratio` = contorno de manga / contorno de puño). El puño tiene que colocarse **debajo** de la boca de la
  manga: si empieza más arriba, la costura lo jala y queda volteado dentro de la manga.
- En el antebrazo del maniquí la posición `along` no empieza en el codo: medido, el centro de la pieza
  queda a `260 × along − 61` mm del codo. `prenda.py` ya lo calcula.
- **Otro maniquí u otra manga** (probado con un maniquí más alto y delgado y una manga 6.5 cm más larga):
  - Los cruces de la colocación dependen de la separación de malla. Ahí quedaron en 0 con 15, 16, 17 y 18 mm
    y no con 12, 13, 14 ni 20. `solo=colocar` lo dice en 8 segundos; con cruces sin resolver la simulación
    se enreda (la velocidad se pega en 1200 y cada cuadro tarda más).
  - **Puños:** con malla de 15 o 16 mm en los puños salieron doblados las seis veces (una de sus tres filas
    de triángulos se regresa: el revisor dice "mira hacia afuera el 67 %"). No lo arregló colocar mejor la
    manga y el puño, ni un canalé 8 veces más rígido. Con `pdf=22` (malla de 22 mm solo en cuello y puños:
    dos filas) salieron bien las tres veces. La manga es más larga que el brazo y empuja el puño contra la
    mano; el puño de malla fina se arruga antes que la manga.
  - La colocación de manga y puño ya no se calcula con fórmula: **se mide y se corrige sola** hasta dejar la
    boca de la manga 3.5 mm antes de la muñeca y el puño 5 mm después de la boca, que es como quedan en el
    prototipo (línea `colocación medida`). La fórmula vieja dejaba ahí la manga 2 cm pasando la muñeca.
- **Manga sin puño (`CUFF=0`):**
  - Sin puño nada sujeta la manga en la muñeca: cuelga desde la sisa hasta donde le alcanza el largo. Por eso
    se coloca por arriba (la copa unos 40 mm por dentro de donde cae la costura del hombro) y la boca queda
    donde toque. No hay puño que calibrar: la línea `colocación medida` solo dice dónde arrancó la boca.
  - **Dónde termina la orilla** (medido, mm desde la muñeca; + = sobre la mano): en el maniquí de fábrica,
    `SL − 494` (manga de 46 cm: −33; de 49.5: −1). En el maniquí delgado de la prueba de talla (hombros de
    58 cm), `SL − 539` (54 cm: +1).
  - **La mano del maniquí estorba.** Está abierta, con el pulgar separado: su contorno pasa de 147 mm en la
    muñeca a 222 mm tres centímetros después, más `2π × piel`. Una boca de 26 cm que caiga sobre la base de
    la mano se atora y la manga se dobla sobre sí misma. Pasó con 51 cm en el maniquí de fábrica (la manga
    derecha: el revisor dice "mira hacia afuera el 87 %"; bajar `piel` a 5 no lo arregló) y con 55 cm en el
    delgado (una orilla 15 mm más abajo que la otra y abierta de un lado). Es un límite del maniquí, no de la
    prenda: en una persona la mano relajada pasa.
  - Lo que funciona: **cortar la manga para que su orilla termine en la muñeca del maniquí** (49.5 y 54 cm).
    `revisar_sim.py` lo comprueba: revisa que los últimos 6 cm de cada manga miren hacia afuera y dice a
    cuántos milímetros de la muñeca terminó cada orilla (la línea `su orilla termina de … a …`). Una orilla
    que cuelga libre queda pareja (4 a 6 mm entre su punto más alto y el más bajo); con más de 20 mm está
    apoyada en la mano y sale `REVISAR`.
- **Para mover una pieza ya colocada hay que EDITAR su punto**: `place_point_set(point=nombre, …)`. Repetir
  `name=` y `volume=` crea otro punto con el mismo nombre, `place_panel` sigue usando el primero y la pieza
  no se mueve (sin ningún error).
- **La manga solo responde a `along` por debajo de ~0.66.** Más allá el motor la deja en el mismo sitio (el
  1.12 del prototipo ya estaba en ese tope). El puño sí responde parejo: un largo de antebrazo por unidad.
- **Pose natural:** cambiar la pose con `body_pose` entre un cuadro y otro funciona y la tela la sigue.
  Primero se deja caer con los brazos a 33° del cuerpo y luego bajan en 60 pasos suaves hasta 11°, con los
  codos apenas doblados; 50 cuadros más de reposo. Bajarlos de golpe enreda las mangas con el cuerpo.
- `body_joints()` devuelve un diccionario con la lista en `joints`; la posición con pose es `posed_position`.

Textura y malla:

- Pegar la foto tal cual deja "pintados" sus pliegues y su luz. Mejor separar la tinta: se calcula el tono
  de la tela en cada zona de la foto y se pasa solo la diferencia a una tela nueva. El brillo solo no
  alcanza para distinguir humo tenue de un pliegue iluminado: se usa además que la tela de la foto es
  azulada y la tinta no, y solo cuenta lo que queda cerca de tinta clara de verdad.
- Antes de separar la tinta se quita la cuadrícula del tejido de la foto (un desenfoque leve); el tejido
  lo pone después el render, igual en toda la prenda. Dos cuadrículas encimadas se ven mal.
- Donde una foto tapa parte de la prenda (las mangas sobre el cuerpo) el dibujo no se inventa: solo sigue
  el humo, desenfocado y sin color. Copiar el dibujo en espejo se nota (salen velas y cadenas fantasma).
- **La foto es de la prenda tendida: debajo de la orilla de una cara asoma la otra.** En la foto del frente,
  bajo el dobladillo del frente se ve una franja de la espalda (y en la de la espalda, una del frente). Si
  ese pedazo se pasa al panel "como si fuera una sola pieza", en la orilla salen rayas que no son suyas: la
  línea del dobladillo de la foto, el borde entre las dos caras y hasta pelusas del piso. En el prototipo no
  se veía porque caía justo en la orilla; al alargar la prenda 2.6 cm quedó 5 cm adentro y lo señaló el
  usuario. Ahora cada foto lleva en `fotos_reliq.py` su línea `bajo` (la costura de arriba del dobladillo) y
  la tinta se corta poco antes; el dobladillo lo dibuja `estampado.py`. Con fotos nuevas hay que medirla.
- El dibujo crece o encoge con el ancho de la prenda (la escala se midió con 60 cm de pecho), para que en
  otra talla ocupe lo mismo que en el prototipo aprobado. Las mangas ya seguían su largo.
- **Un dobladillo solo pintado no se ve.** Era una raya de sombra y dos pespuntes tono sobre tono: en la foto
  general desaparecía, y el usuario pidió que esa orilla resaltara. Lo que funcionó, todo junto:
  - *Relieve:* la banda de 28 mm sube 0.85 mm, con un escalón corto (1.4 mm) donde termina el doblez, un labio
    encima y cada pespunte hundido.
  - *Desgaste en lo que sobresale:* una raya clara, pareja y tenue sobre el escalón y sobre el doblez de abajo, y
    encima las manchas de desgaste. Solo manchas se ve sucio; solo la raya pareja se ve pintada.
  - *Una raya de sombra* justo arriba del escalón, donde la banda se despega del cuerpo.
  - *Grosor de verdad:* `malla.py` hace la tela doble en esos 28 mm (hacia adentro, para no mover la cara de
    afuera) y cierra la orilla con un doblez redondo de tres filas de puntos en vez del canto recto.
  El mapa de material guarda el relieve en 8 bits, de −1.3 a +1.3 mm: la banda más la etiqueta ya llegan a 1.2.
- El tejido waffle muy marcado parece mosaico. Cuadros de 3.2 mm, poco contraste, y la cuadrícula un poco
  ondulada (un tejido real no es perfecto).
- En pliegues muy apretados (junto a la sisa) se llega a ver el revés de la tela. Si el revés se pinta
  más oscuro "porque es el interior", salen manchas negras con picos. En el visor web el revés recibe su
  propia luz horneada y `malla.py` adelgaza el grosor en esos pliegues.
- Una costura fruncida deja rendijas entre las dos piezas (no coinciden punto con punto): `malla.py`
  pega cada punto suelto al borde de la otra pieza.
- Si la prenda no trae puños como pieza, la boca de cada manga lleva su propio dobladillo de 22 mm (`HEM_M`
  en `estampado.py`, `DOBLADILLO_MANGA` en `malla.py`): la misma banda con relieve y la misma tela doble que
  el bajo, y el dibujo de la manga se desvanece 3 cm antes de la orilla. Ya no se rehace el final de la manga
  como tubo: si la orilla sale arrugada, el arreglo va en la simulación (ver "Manga sin puño").

Rótulos y bordado:

- **Centrar con el eje del dibujo, no con el del cuello.** En la imagen de concepto el cuello puede estar
  corrido; el rótulo se mide contra el eje del dibujo (en Reliq, el relicario y el vitral).
- Un rótulo bordado no se ve como bordado si solo se pinta: hace falta volumen y que el hilo siga el trazo.
  El volumen va como **malla aparte** encima de la tela (no como relieve de la textura, que se aplana de
  lado), con la zona fuera de las letras hundida bajo la tela.
- El brillo del hilo: en Blender el brillo anisótropo se estira **a lo largo de la tangente**; para que el
  hilo brille cruzado, como el de verdad, la tangente va perpendicular al hilo.
- Letras chicas (nuca, trazos de 1 a 3 mm): satén cruzado y casi plano. La espuma de relieve pide columnas
  de 3 mm o más.
- Las cifras de puntadas son estimados por área; las da el taller al ponchar.

Fotos de estudio (Blender):

- Las luces de área en vatios se pasan fácil: la primera prueba salió nueve veces sobreexpuesta. Los
  valores que quedaron están en `estudio.py`; se revisa siempre con `--prueba` antes del juego completo.
- El fondo se quema a blanco si es muy claro: con la vista "Standard" un gris de 0.41 da el gris claro de
  foto de producto. La tela negra necesita poca "pelusa" (sheen 0.3) o se ve gris.
- Gira la prenda, no la cámara: así la luz queda igual en todas las tomas, como en un estudio.
- Maniquí sin cabeza, cortado en el cuello con un plano inclinado. El cuerpo de formfabric trae pocas caras:
  se redondea una vez antes de cortarlo o se le ven los polígonos en el cuello.
- Las tomas sin maniquí ("fantasma") son las que más parecen foto de tienda, y dejan ver el interior del
  cuello con su etiqueta. La etiqueta se apoya en la **cara interior** de la tela; apoyada en la exterior
  menos el grosor quedaba medio enterrada.
- El interior de la nuca se ve de canto desde arriba: la cámara del detalle de etiqueta va casi horizontal.
- Tomas de cuerpo entero (`--tomas cuerpo-frente,cuerpo-tres-cuartos,cuerpo-lado,cuerpo-espalda`): solo salen si
  se piden. Ahí se ve el piso, y la luz que baña el fondo desde abajo dejaba una franja blanca detrás de los
  pies: en esas tomas se apaga sola. El encuadre lleva aire bajo los pies: con el cuerpo girado, el pie más
  cercano a la cámara se ve más grande y más abajo, y con el encuadre justo salía con los dedos cortados.
  Junto a cada foto se guarda `<toma>.json` con lo que abarca; `largos.py` lo lee para poner las rayas.
