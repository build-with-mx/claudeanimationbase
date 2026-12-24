# Guía del mundo en pixel art (cielo, naturaleza, ruinas, armas)

Lee primero `GUIA.md` (estilo y taller: todo lo de ahí vale aquí salvo lo que se diga distinto). Mira con Read: `ref/arena.png` y `ref/ataque.png` (referencias del usuario, **así quiere TODO**), `sal/guardian-templo.jpg` (hasta dónde llegó este taller; es el nivel mínimo) y `sal/templo.png`.

## Qué pasa hoy en el juego real (visto en Roblox Studio)
El piso y los muros ya traen textura de cuadritos y los enemigos son hermosos, pero el mundo se ve vacío: cielo azul de fábrica, pasto liso, árboles que son bolas verdes lisas, acantilados que son cajas grises repetidas, columnas simples, antorchas que son un poste con una bola amarilla, y las armas del jugador son cajitas de colores con orillas de neón. Tu trabajo es cambiar eso para que una captura cualquiera del juego parezca la referencia.

## Reglas técnicas (Roblox, celular)
- 8 cubitos = 1 stud. Un jugador mide 5 studs. En el juego se ve de 10 a 200 studs de distancia, con la cámara un poco arriba y detrás.
- **Son piezas que se repiten cientos de veces: aquí manda gastar pocos triángulos.** El relieve se *pinta* (cambia tonos: `C.tono`, o pinta `L.t`) y sólo se *esculpe* lo que cambia la silueta. Uniones, grietas finas y musgo plano van pintados, no hundidos. Cumple el tope de triángulos de cada pieza (lo dice `sal/<Modelo>.json`, campo `triangulos` por modelo; para contarlos por pieza mira cómo exporta `taller.py` o ábrelo con trimesh/pygltflib).
- Cada modelo (.glb) tiene UNA textura de 1024×1024 para todas sus piezas: si no cabe, reduce, repite lienzos o usa cubitos más gordos (`paso`).
- Cada cosa es una pieza suelta: `M.pieza(nombre, "", (0,0,0), L)` con su origen en (0,0,0): el punto donde se apoya, centrado en X y Z, piso en y = 0 (salvo lo que cuelga: su origen es el punto de donde cuelga, y baja hacia −Y; lo que va pegado a un muro: su espalda en z = 0 y mira a −Z). Aunque en el .glb queden todas encimadas en el origen, está bien: el juego las separa.
- Las partes con luz salen solas como `<pieza>_luz`, `<pieza>_luz2`… (una por color). Máximo 2 colores de luz por pieza.
- Nombres ASCII, sin espacios, los que pide la lista (el código del juego los busca por ese nombre exacto).
- Nada copiado de otros juegos; todo pintado por código desde cero.

## Paleta del mundo
Piedra cálida arena/ocre con sombras café-violáceas · musgo y hojas verde vivo con luces amarillo-verdosas y sombras verde-azuladas · acentos de oro viejo · luz turquesa (#2BF0E0 aprox., la del taller) en los símbolos · fuego naranja/amarillo · cielo y sombras lejanas azul profundo.

## Cómo trabajar
Carpeta `modelos/` (`cd` ahí). Python: `python archivo.py`. Escribe SÓLO tus archivos (los que dice tu encargo). No edites `taller.py`, `fotos.py`, `visor.mjs`, ni nada del repositorio, ni lo de otros; nada de git ni de internet, y no toques la computadora del usuario. La máquina es de 4 núcleos y hay más gente trabajando: una foto a la vez, con `nice -n 10`, y nada en bucle. Termina sólo los programas que tú abriste.

Ciclo: bloques grandes → foto → mirarla con Read → corregir silueta → detalle → foto → comparar con las referencias → corregir. **Mínimo cuatro vueltas de mirar y mejorar**; sé muy exigente: ¿se ve igual de rico y limpio que `sal/guardian-templo.jpg`?, ¿la silueta se lee de lejos?, ¿hay ruido o zonas vacías?

Entrega al final un resumen corto (en español): lista de piezas con su medida en studs y triángulos, qué fotos mirar, y lo que quedó flojo dicho con honestidad.
