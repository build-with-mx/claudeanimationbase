# Bocetos: mapa más grande y jefes nuevos

**Nada de esta carpeta entra en el juego** (`default.project.json` sólo empaqueta `src/`). Son dibujos para decidir; se construye lo que se elija.

## Falta decidir

El mapa: **A** (por secciones; es la recomendación) o **B** (un solo mapa más grande). Los nueve jefes ya están decididos y esculpidos en pixel art; así quedarían en el A:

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
- Los guiones de Python apuntan a la carpeta temporal donde se hicieron: antes de usarlos hay que cambiar la ruta `S`.
- Pendientes ya vistos: la punta de la manecilla baja del Guardián del Tiempo queda a unos 7 studs y un salto normal no la libra (hay que bajarla).

## La escalera de los nueve jefes

Regla: cada uno es más difícil que el anterior para alguien de su nivel recomendado. Los cinco que ya existen (Guardián, Alba, Faraón, Autómata y Señor de la Guerra) están medidos; los demás son el punto de partida y se ajustan con `herramientas/simulador/medir_jefes.py` cuando entren (tiene que subir por lo menos 10% en cada escalón).

| # | Jefe | Nivel | Vida | Daño | Qué lo hace más difícil que el anterior |
|---|---|---|---|---|---|
| 1 | Guardián de Piedra | 5 | 2,200 | 26 | Enseña: quítate del cuadro, salta la onda, hazte a un lado. Dos fases |
| 2 | Alba, la Espada Viviente | 8 | 2,800 | 30 | Rápida y de cerca; a ratos no hay que pegarle, y sus espadas salen una tras otra |
| 3 | Faraón Maldito | 12 | 4,400 | 40 | Ataca de lejos y por varios lados a la vez |
| 4 | Autómata en Ruinas | 16 | 7,000 | 52 | El piso de la arena también ataca; su brazo llega lejos |
| 5 | Señor de la Guerra | 20 | 8,300 | 60 | Combos seguidos: casi no deja huecos para pegarle |
| 6 | Fénix | 25 | 11,000 | 76 | Vuela, y si no rompes sus cenizas a tiempo, renace |
| 7 | Leviatán | 30 | 14,500 | 92 | La arena se inunda por partes; tres fases |
| 8 | Dragón | 36 | 21,500 | 114 | Tres fases, fuego que se queda en el piso y ataques desde el aire |
| 9 | El dios | 45 | 30,500 | 140 | Mezcla lo aprendido con todos los demás; tres fases |
