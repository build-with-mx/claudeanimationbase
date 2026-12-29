# Bocetos: zonas nuevas, mapa más grande y jefes

**Nada de esta carpeta entra en el juego** (`default.project.json` sólo empaqueta `src/`). Son dibujos para decidir; se construye lo que se elija.

## Falta decidir

**Cuál zona nueva se hace primero.** Cada una tendría su tema y enemigos para los niveles 20 a 45 (hoy los campamentos llegan al 17):

| 1 · Desierto | 2 · Nieve |
|---|---|
| ![El esqueleto de un gigante al atardecer](zonas/desierto.png) | ![Un coloso dormido dentro del glaciar](zonas/nieve.png) |

| 3 · Volcán | 4 · Mar |
|---|---|
| ![Un templo al pie del volcán, con la lava saliendo por su puerta](zonas/volcan.png) | ![Una tortuga con una isla en el lomo](zonas/mar.png) |

Son postales, no el juego. Las pintan `zonas/{desierto,nieve,volcan,mar}.py` con `zonas/motor.py` (cubitos, sol y niebla, terminado en pixel art de 480 × 270) y `zonas/cazador2d.py` (los dibujitos a mano): se corren dentro de la carpeta, con `numpy` y `pillow`.

**El mapa:** **A** (por secciones; es la recomendación) o **B** (un solo mapa más grande). Los nueve jefes ya están decididos y esculpidos en pixel art; así quedarían en el A:

![Opción A con los nueve jefes](mapas/mapa-opcion-A-jefes.jpg)

| | A · por secciones | B · un solo mapa |
|---|---|---|
| Cómo es | El refugio queda en medio, con una puerta a cada sección. Cada una con su tema, luz, música, enemigos y jefes | Las mismas ruinas, más grandes y sin paredes, con los jefes en la orilla |
| Lo que carga un celular | unas 1,500 piezas (hoy, 2,400) | unas 5,600 piezas |
| De donde apareces a cada jefe | 20 a 40 s a pie, o al instante con las piedras de viaje | 22 a 44 s a pie |
| Agregar después | cabe otra sección sin mover nada | hay que volver a acomodar el mapa |

![Opción A](mapas/mapa-opcion-A.jpg)
![Opción B](mapas/mapa-opcion-B.jpg)

## Ideas anteriores de jefes

Quedan de reserva por si se quieren más secciones; el Fénix y el Leviatán ya tienen versión nueva.

| # | Jefe | Nivel | Dónde | Su regla | Premio |
|---|---|---|---|---|---|
| 1 | Reina Gorgona | 9 | Selva · Jardín de las Estatuas | Cuando le brillan los ojos hay que voltearse o esconderse detrás de una estatua | Poder del Veneno |
| 2 | Guardián del Tiempo | 16 | Desierto · Reloj Enterrado | Sus manecillas barren el piso (la baja se brinca, bajo la alta te quedas quieto) y a veces regresa el tiempo 3 s | Poder del Tiempo |
| 3 | Fénix de Fuego Azul | 24 | Volcán · Nido del Cráter | Vencido se vuelve huevo: hay que romperlo o renace | Poder del Fénix: quema a los demás y a ti te cura |
| 4 | Leviatán | 28 | Mar · Ciudad Hundida | Sube la marea: hay que treparse a una columna; al bajar descansa la cabeza y ahí se le pega | Poder de la Marea |
| 5 | Señor de los Vientos | 32 | Cielo · Islas Flotantes | Sus ráfagas empujan al vacío: hay que cubrirse con las columnas | Poder del Viento |
| 6 | El Primer Cazador (final) | 40 | Cripta bajo el refugio; es la estatua encapuchada | Pelea con la misma arma y poder que traes; si los cambias, tarda en cambiar los suyos | Cualquier reliquia, o una que sólo él tiene |

![Reina Gorgona](jefes/jefe-1-gorgona.jpg)
![Guardián del Tiempo](jefes/jefe-2-tiempo.jpg)
![Fénix de Fuego Azul](jefes/jefe-3-fenix.jpg)
![Leviatán](jefes/jefe-4-leviatan.jpg)
![Señor de los Vientos](jefes/jefe-5-viento.jpg)
![El Primer Cazador](jefes/jefe-6-cazador.jpg)

Por si se quieren más: Rey del Invierno (nieve) y una serpiente emplumada de jade.

## Para volver a dibujarlos

- `jefes/<jefe>.luau` construye el lugar y el cuerpo quieto del jefe con las herramientas de `src/server/Obra.luau` (unas 250 piezas cada uno, la mitad del jefe). En una **copia** del juego se guarda como `src/server/Idea.luau`, con `jefes/_escena.luau` como `pruebas/vistas/idea.luau`, y se corre `simular.py <copia> idea --vista`. `jefes/_tarjetas.py` les pone los letreros.
- `mapas/`: `geo.py` tiene las medidas de las dos opciones; `Opcion.luau` arma el mundo, `pinta.py` lo dibuja desde arriba, `letras.py` le pone los nombres y `numeros.py` cuenta piezas y segundos.
- Los guiones de Python de `jefes/` y `mapas/` apuntan a la carpeta temporal donde se hicieron: antes de usarlos hay que cambiar la ruta `S`.
- Pendientes ya vistos: la punta de la manecilla baja del Guardián del Tiempo queda a unos 7 studs y un salto normal no la libra (hay que bajarla).

## Los nueve jefes

Ya están todos en el juego. Su nivel, su vida y qué tan difícil salió cada uno, medido, están en el [README](../README.md#cada-uno-más-difícil-que-el-anterior).
