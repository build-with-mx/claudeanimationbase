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
| 3 | Estampado + malla con grosor + sombras + visor + GLB | `./hacer.sh SIM frente.jpg espalda.jpg fuentes/UnifrakturCook-Bold.ttf "Título" "Subtítulo"` | 3 min |
| 4 | Fotos, hoja resumen y video giratorio | `./entrega.sh SIM carpeta_de_salida` | 3 min |

Para probar rápido una medida: `python3 prenda.py 18 130 prueba L=820` (2 min, malla más gruesa).

### Qué es cada archivo

- `prenda.py`: las medidas (tabla `M`, en mm), las piezas, qué borde se cose con cuál, la pose del
  maniquí y la simulación. Para otra prenda se copia y se cambian piezas y costuras.
- `estampado.py`: pasa las dos fotos (frente y espalda) al patrón. La tabla `FOTOS` tiene puntos
  medidos a mano sobre cada foto (centro, escala, contorno visible, mangas); con fotos nuevas hay
  que volver a medirlos. Rellena con tela lisa lo que la foto no deja ver y pinta cuello y puños.
- `malla.py`: afina la malla, une las costuras, le da grosor a la tela y escribe el `.glb`.
- `visor.tpl.html` + `visor.py`: el visor 3D (hecho aquí, sin bibliotecas externas).
- `fotos.js`: abre el visor en un navegador sin pantalla para hornear las sombras suaves y sacar fotos.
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
- Donde una foto tapa parte de la prenda (las mangas sobre el cuerpo) se rellena con tela lisa;
  copiar el dibujo en espejo se nota.
- La textura de la tela se toma de una zona lisa de la propia foto; inventada parece papel cuadriculado.
