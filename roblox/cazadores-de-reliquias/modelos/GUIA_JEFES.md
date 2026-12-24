# Meter un jefe de cuadritos al juego

Ya está esculpido (GLB) y tiene notas con su coreografía. Falta que VIVA dentro del juego: su guion de movimiento, sus ataques
de verdad, sus pruebas y sus fotos. El modelo a igualar o superar es el **Guardián de Piedra**, que ya está publicado:
`src/client/Jefes/JefePiedra.luau` (guion), `src/server/Jefes/JefePiedra.luau` (ataques), `pruebas/guardian.luau`,
`pruebas/vistas/guardian.luau`. Léelos completos: son tu plantilla de estilo, orden y calidad.

El usuario rechazó tres veces jefes «horribles», «vacíos» y «rígidos». Lo que ama: un cuerpo de bloques que se mueve con
PESO y FLUIDEZ. Que sea cuadrado no quiere decir que sea tieso.

## Dónde trabajas
Tienes tu propia copia del proyecto (un worktree de git): `ARBOL` en tu encargo. Todo se corre desde ahí. Escribe sólo:

| Archivo | Qué es |
|---|---|
| `src/client/Jefes/<Tipo>.luau` | el guion (`Marioneta.Guion`). Con que exista, el juego lo usa |
| `src/server/Jefes/<Tipo>.luau` | el plan (`Tacticas.Plan`). Ya hay uno sencillo: lo reemplazas |
| `pruebas/<corto>.luau` | ya existe con la pelea completa y los premios: consérvalo y agrega lo tuyo |
| `pruebas/<corto>_golpes.luau` | nuevo: cada golpe pega cuando se ve y se puede esquivar como se dice |
| `pruebas/vistas/<corto>.luau` | nuevo: tiras de fotos de cada movimiento |

Lo compartido (`Marioneta`, `Pixel`, `Tacticas`, `Combate`, `Visuales`, `Formas`, `Dibujo`, `Config`…) **no se toca**: otro ayudante
está haciendo a otro jefe al mismo tiempo. Si de verdad te falta algo, resuélvelo dentro de tus archivos y cuéntalo en
`pide_compartido`. Los números de `Config.Enemigos.<Tipo>` (vida, daño, velocidad, alcance, espera, radio) sí los puedes probar
en tu copia, pero sólo esa línea, y repórtalos en `config`.
`src/server/Fichas/<Tipo>.luau` (qué pieza cuelga de cuál) ya está generado: no se edita.

## Cómo funciona
**Servidor** (`Tacticas.luau`, léelo completo): decide cuándo y a quién le pega. Un ataque es `(m, pos, ahora, furia) -> ()`: anuncia el
gesto, marca el piso, golpea, y pone `m.ocupado = ahora + lo que dura + descanso`. Herramientas:
- `anunciar(m, gesto, segundos, datos?)`: el guion empieza la acción `gesto`; `segundos` es lo que falta para el golpe. `datos` llega al guion en `g.d`.
- `zonaAvisada(m, forma, aviso, dano, efecto, mas?)` con cualquier `Formas.Forma`: `abanico` (r0, r1, angulo), `carril` (largo, ancho, huecos), `cruz` (ancho, frente, lados, atras), `corona` (r0, r1), `cuadro` (medio), `tablero` (medio, casilla, turno), `marco` (medio, ancho). `orden` dice hacia dónde se va encendiendo; `alto = 4.6`, que se puede saltar. `mas.una = {}` compartida hace que varias marcas que salen juntas le peguen a cada quien una sola vez: úsala siempre que se encimen.
- `cuadroAvisado` (+ `cae`), `ondaCuadrada` (se salta), `muro` (con huecos, o bajito para saltarlo), `barrido` (rayo que gira), `charco` (piso que quema), `orbe`/`anilloOrbes`, `seguir` + `apuntar` (persigue y luego se fija), `rayoQuePersigue`, `embestir`, `andar`.
- `luego(m, seg, f)` y `mientras(m, f)`: se cancelan solos si la pelea se reinicia o el jefe cae. No uses `task.delay` directo para golpes.
- `abrir(m, segundos)`: guardia abierta. Se le pega ×1.5, la barra lo dice y le late un contorno dorado. Úsalo cuando se atora o se cansa: es el premio por esquivar bien. En esos segundos el guion debe VERSE vencido (jadea, arma clavada, cabeza baja).
- `efecto`: `"empujar"`, `"atraer"`, `"elevar"`, `"aturdir"`, `"lento"`, `"congelar"`, `"quemar"` o nil. `mas.empuja` cambia la fuerza (90 = 18 studs).
- `Plan.cambio`: transformación a media vida (invulnerable mientras tanto; pone el atributo `Fase` = 2 en la raíz cuando el guion ya puede cambiar de piezas). `Plan.alerta`: al ver entrar al primero. `acercarse`: a qué distancia deja de caminar.

**Pantalla** (`Marioneta.luau`, léelo completo): el guion llena canales (`reposo` siempre; encima, la acción) y `armar` los convierte en postura.
En las acciones `t = 0` es el golpe: antes es negativo. `marcas` = lo que pasa en momentos exactos (sonido, destello, polvo, temblor).
`Marioneta.lugar(j, junta, punto)` da un punto del cuerpo en el mundo (el punto como en la escultura). `Marioneta.resorte` para todo lo que cuelga.
Las piezas de fase 2 aparecen solas al cambiar de fase. Efectos cuadrados: `Pixel` (`impacto, cubos, juntar, destello, columna, losas, onda, cuadros, rayo,
pico, zona, polvo, rafaga, trozos`…) con sus paletas (`VENENO`, `ESPECTRO`, `SANGRE`, `ARENA`, `BRASA`, `OBSIDIANA`…). Los avisos del piso los dibuja solo el
servidor con sus funciones: en el guion NO los repitas. Sonidos: `Dibujo.sonido(nombre, lugar, tono, volumen)`; la lista está en `Dibujo.luau`.
Temblor: `Dibujo.sacudir(cuanto, lugar)`.

## Qué se exige
**Movimiento**
1. Anticipación → golpe → arrastre → regreso. El aviso tiene una pose clara que se congela un instante antes de pegar; el golpe es rápido (0.08–0.15 s) y con curva `cae`; después el cuerpo se pasa y regresa.
2. Todo llega a destiempo: primero cadera, luego torso, hombro, brazo, arma, y al final lo que cuelga (resortes). Nunca se mueve todo junto ni en línea recta: los brazos van en arco.
3. Nunca está quieto: respira, cambia el peso, mira al jugador con la cabeza (y luego con el torso), parpadean sus luces.
4. Pesa: al pisar tiembla, levanta polvo, y el cuerpo se hunde y se recupera. Reacciona a los golpes (canal `golpeado`, ver Guardián).
5. Los pies no patinan ni se hunden en el piso; el arma no atraviesa el cuerpo ni el suelo. Nada se separa de donde va (salvo lo que flota).
6. La fase 2 se mueve distinto: más rápida, más rota o más salvaje. Y la muerte es una escena, no un desarme cualquiera.

**Pelea**
1. Cada ataque se distingue por la POSE antes que por el color del piso. Avisos de 0.6 s o más; los más fuertes, 0.9–1.3.
2. Todo se puede esquivar corriendo (21 studs/s), saltando (hasta 7 de alto) o esquivando (deslizón de 14 studs), también en celular. Los que persiguen se fijan antes de pegar.
3. Un golpe no quita más de media vida de un jugador típico de ese nivel, y los encimados no se suman.
4. En la secuencia hay ritmo: presión, respiro, premio (`abrir`). Al menos una ventana de guardia abierta en cada fase.
5. Más difícil que el anterior: lo mide `pruebas/escalera.luau` con un robot. La meta de tu jefe está en tu encargo.
6. Sirve con varios jugadores: marca a cada quien cuando toque (`Combate.entidades` + `Tacticas.valido`), no sólo al más cercano.
7. Cabe en su arena (mira `src/server/Escenario<…>.luau` y la zona en `Config`): lo que recorre la arena no puede salirse ni dejar un rincón siempre seguro.

**Rendimiento** (se juega en celular): no crear Instances en cada cuadro; máximo ~40 piezas nuevas por golpe además del aviso; sin luces permanentes (1 o 2 destellos por golpe);
`poner` + `armar` baratos (nada de buscar en el árbol del juego cada cuadro). Todo lo que crees se destruye, aunque el jefe caiga a media acción.

**Código**: en español y sin acentos en los nombres de variables; comentarios cortos que expliquen por qué; `--!strict`; mismo estilo del repo (tabulador, líneas largas permitidas, sin comentarios obvios).
No menciones herramientas, asistentes ni modelos de IA en ningún archivo. No escribas números de assets ni de cuentas.

## Cómo se revisa (desde ARBOL)
```bash
G=roblox/cazadores-de-reliquias
herramientas/revisar.sh $G                                          # tipos: «sin errores»
python3 herramientas/simulador/simular.py $G <prueba> [--diferido]   # ~30–60 s cada una; límite 5 min
python3 herramientas/simulador/simular.py $G --vista <escena>        # fotos en .herramientas/vista/<escena>-NNN-<nombre>.png
python3 hojavista.py <escena> <columnas> <salida.jpg> [ancho]   # las junta en una hoja
```
- Empieza con `QUE = { "tajo" }` en tu escena: dibujar sólo lo que estás corrigiendo tarda segundos; todo junto, minutos. Fotos de 520×400 bastan.
- El dibujante es una aproximación: sin partículas perfectas, y el blanco se quema más que en Roblox. Lo que importa ahí es la silueta, los tiempos y que nada atraviese nada.
- En la prueba empieza con `M.ponerModelos({ <Tipo> = piezasDe("<Tipo>") })` antes de `M.iniciar`, como en `guardian.luau`.
- MIRA las hojas con Read. Al menos tres vueltas de mirar, criticar y corregir por ataque. Mira cuadro por cuadro el golpe (cada 0.05 s) de los dos ataques principales.
- Lo que el simulador no trae (`ChangeState`, `GetFullName`, `GetComponents`, `CFrame.fromMatrix`…) no lo uses; si dudas de algo de Roblox, busca en `.herramientas/creator-docs/content/en-us/reference/engine/`.
- La máquina tiene 4 núcleos y otros ayudantes trabajan en ella: una cosa pesada a la vez; no dejes procesos abiertos.

## Al terminar
`revisar.sh` limpio; `<corto>`, `<corto>_golpes`, `jefe`, `guardian` y `escalera` en verde (normal y `--diferido`); hojas de fotos finales en
`juego/<Tipo>_<movimiento>.jpg`. No hagas commit. Sé honesto con lo que no quedó: es más útil que un «todo perfecto».
