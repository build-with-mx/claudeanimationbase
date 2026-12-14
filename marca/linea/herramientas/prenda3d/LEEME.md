# Prendas en 3D

Con esto una prenda de la marca pasa de **patrón plano** a **modelo 3D que se puede girar**:
se dibujan las piezas en milímetros, se cosen, se dejan caer sobre un maniquí con una simulación
de tela (formfabric) y se les pone el estampado ya aprobado.

Sale: un visor para girar la prenda (un solo archivo `.html` que abre en computadora y celular),
fotos, un video giratorio y un modelo `.glb` (el formato 3D que aceptan Blender, visores web y la
mayoría de las tiendas).

**No es** un archivo para fábrica: las medidas son propuestas hasta tener una muestra física, y un
estampado sacado de una imagen de concepto queda aproximado.

## Pasos

Todo se corre desde esta carpeta. `SIM` es la carpeta de trabajo que tú elijas (fuera del repo, es pesada).

| # | Qué hace | Comando | Tarda |
|---|----------|---------|-------|
| 1 | Dibuja el patrón, lo cose y simula la caída | `python3 prenda.py 14 150 SIM` | 4 min |
| 2 | Vista rápida sin estampado, para revisar la forma | `python3 prev.py SIM/prenda.obj SIM/prev.png` | segundos |
| 3 | Estampado por capas + malla con grosor + maniquí + sombras + visor + GLB | `./hacer.sh SIM frente.jpg espalda.jpg fuentes/UnifrakturCook-Bold.ttf "Título" "Subtítulo"` | 3 min |
| 4 | Fotos, video giratorio y hoja de presentación | `./entrega.sh SIM carpeta_de_salida hoja.json` | 3 min |

Para probar rápido una medida: `python3 prenda.py 18 130 prueba L=820` (2 min, malla más gruesa).

### Qué es cada archivo

- `prenda.py`: las medidas (tabla `M`, en mm), las piezas, qué borde se cose con cuál, la pose del
  maniquí y la simulación. Para otra prenda se copia y se cambian piezas y costuras.
- `estampado.py`: arma la textura **por capas**, como un diseño y no como una foto pegada:
  tela nueva y limpia (negro lavado, con desgaste en costuras) → la tinta separada de cada foto →
  humo que sigue hacia los costados, la espalda y la vuelta de las mangas → confección (canalé de cuello
  y puños, costuras a la vista, dobladillo, etiqueta). También escribe el "mapa de material": qué tan
  alto queda cada punto (canalé, costuras, pespuntes) y dónde hay tejido waffle.
- `fotos_reliq.py`: los puntos medidos a mano sobre cada foto (centro, escala, contorno visible, mangas).
  Con fotos nuevas hay que volver a medirlos.
- `malla.py`: afina la malla, une las costuras, le da grosor a la tela y escribe el `.glb`.
- `normales.py`: el relieve (waffle, canalé, costuras) como mapa de normales para el `.glb`.
- `maniqui.py`: saca de formfabric el maniquí con su pose, para mostrar la prenda puesta.
- `visor.tpl.html` + `visor.py`: el visor 3D (hecho aquí, sin bibliotecas externas). El tejido waffle se
  calcula al dibujar, así se ve nítido a cualquier distancia. El maniquí se muestra como busto: se desvanece
  bajo el dobladillo y arriba del cuello. Con `?piso` en la dirección sale entero y con sombra en el suelo.
- `fotos.js`: abre el visor en un navegador sin pantalla para hornear las sombras suaves y sacar fotos.
- `hoja.tpl.html`: la hoja de presentación. Los textos (nombre, paleta, detalles, medidas) van en un
  `hoja.json` junto a la prenda.
- `hacer.sh`, `entrega.sh`: encadenan lo anterior.
- `ffenv.py`: conecta con el motor de formfabric.
- `fuentes/UnifrakturCook-Bold.ttf`: letra gótica libre (licencia SIL Open Font 1.1, de j. 'mach'
  wust y Peter Wiegel) para re-escribir textos pequeños que la imagen trae mal.

## El motor (una sola vez por máquina)

La simulación la hace formfabric (repositorio `build-with-mx/formfabric`). Su motor se compila
y el resultado se guarda en `.herramientas/formfabric-motor/` (carpeta que git ignora, pesa 12 MB):

```bash
cd /home/user/build-with-mx/formfabric/native
cargo build --release --locked -p ffb-py --no-default-features -j 4      # ~10 min
mkdir -p <repo>/.herramientas/formfabric-motor
cp target/release/libffb_engine.so <repo>/.herramientas/formfabric-motor/ffb_engine.abi3.so
```

Compilar descarga la versión de Rust que pide formfabric. Si formfabric está en otra carpeta:
`FORMFABRIC_DIR=/ruta python3 prenda.py …`. No hace falta instalar nada con pip.
También se usan `numpy`, `Pillow`, `node` con Playwright y `ffmpeg`, que ya vienen en la sesión en la nube.

## Lo que ya aprendimos (para no repetirlo)

- La simulación se corta a los 20 segundos por llamada; `prenda.py` ya la repite hasta completar
  los cuadros. Si la prenda sale arrugada bajo los brazos, faltaron cuadros.
- Malla de 14 mm y no más fina: con 10 mm la simulación se vuelve cada vez más lenta y no termina.
- `piel=` es la separación entre tela y maniquí (mm). Con 3 mm la espalda se pellizca entre los glúteos
  del maniquí; con 12 mm cae limpia. Va en los ajustes de la simulación (`sim_settings`), no en `body_set`.
- El final de la manga choca con la mano del maniquí y se arruga. `malla.py` rehace los últimos 8 cm de
  cada manga como tubo limpio, guiándose por el patrón para que el estampado no se mueva.
- Cuello y puños van **pintados** en el estampado. Cosidos como piezas aparte, la prenda se
  resbalaba de los hombros.
- Pegar la foto tal cual deja "pintados" sus pliegues y su luz. Mejor separar la tinta: se calcula el tono
  de la tela en cada zona de la foto y se pasa solo la diferencia a una tela nueva. El brillo solo no
  alcanza para distinguir humo tenue de un pliegue iluminado: se usa además que la tela de la foto es
  azulada y la tinta no, y solo cuenta lo que queda cerca de tinta clara de verdad.
- Antes de separar la tinta se quita la cuadrícula del tejido de la foto (un desenfoque leve); el tejido
  lo pone después el visor, igual en toda la prenda. Dos cuadrículas encimadas se ven mal.
- Donde una foto tapa parte de la prenda (las mangas sobre el cuerpo) el dibujo no se inventa: solo sigue
  el humo, desenfocado y sin color. Copiar el dibujo en espejo se nota (salen velas y cadenas fantasma).
- El tejido waffle muy marcado parece mosaico. Cuadros de 3.2 mm y poco contraste.
- En pliegues muy apretados (junto a la sisa) se llega a ver el revés de la tela. Si el revés se pinta
  más oscuro "porque es el interior", salen manchas negras con picos. El revés recibe su propia luz
  horneada (canal verde de `ao.png`; el rojo es el derecho) y `malla.py` adelgaza el grosor en esos pliegues.
- El maniquí entero bajo una prenda sin pantalón distrae; como busto que se desvanece, no.
