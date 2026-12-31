# Cazadores de Reliquias

Mundo abierto en ruinas antiguas para Roblox: supervivencia contra guardianes y nueve jefes, y peleas entre jugadores (PvP), con armas y poderes que se consiguen, suben de nivel y despiertan.

## Cómo probarlo

1. Descarga `CazadoresDeReliquias.rbxlx` y ábrelo con Roblox Studio (doble clic).
2. Pulsa **Reproducir / Play** (F5). El mapa, los enemigos y los menús se crean solos al empezar.
3. Para probar el PvP tú solo: arriba, junto al botón de reproducir, abre la lista de modos → **Servidor y clientes / Server & Clients** → 2 jugadores → Reproducir (F7). Se abren dos ventanas de juego.
4. Para que guarde en Studio: primero publica el juego, luego **Archivo → Configuración de la experiencia / Experience Settings → Seguridad → Habilitar acceso de Studio a los servicios de API** → Guardar. Sin eso, Studio empieza de cero cada vez. Studio usa una partida aparte de la del juego publicado.

### Ver todo sin jugar horas: menú → Pruebas (el frasco, arriba a la derecha)

Esta pestaña **sólo le sale a quien hizo el juego** (Roblox dice qué cuenta es) y a cualquiera dentro de Roblox Studio. A los demás jugadores no les aparece y, aunque un tramposo mandara los pedidos, el servidor no les hace caso.

En el juego publicado, quien lo hizo entra **con todo al máximo**: nivel 50, los 5 atributos llenos, las 21 armas y poderes en su forma final, al nivel 50 y con los 4 ataques despiertos (Rework II), todo el equipo, las runas al máximo y 20 de cada objeto. Se repone cada vez que entra. **Su partida normal espera guardada aparte** y nada de esta pestaña la cambia: con «Volver a mi partida» regresa a ella tal como estaba.

1. **Un toque y a probar**: primero las armas y luego los poderes; eliges uno y sales con él en la mano (los poderes, sin pasar por el altar).
2. **Viajes**: refugio, altar, ruinas, zona roja, el valle nevado, los nueve jefes, las cinco armas escondidas y las puertas de los lugares lejanos: el elevador, la Pluma Eterna, el barco encallado, el campanario y la Puerta de los Ocho Sellos.
3. **Ayudas**: nivel 50, monedas y esencias, objetos, equipo de jefes, cumplir lo que piden las armas escondidas (y volver a clavarlas para repetir la escena), altar sin espera, cofres llenos, jefes de vuelta, no poder morir, ver una victoria PvP y empezar de cero.
4. **Reliquia a la medida**: cualquiera de las 21 en el paso (1 a 9), el nivel y el rework que quieras, para ver cómo la tiene alguien que va empezando. También enseña cómo mueres con ella.
5. **Runas**: subirlas de una en una o quitarlas.

**Prestar nivel.** En esa misma pestaña salen los demás que están en tu partida, cada uno con tres botones: 10, 25 y 50 (con 50, todo al máximo). Juega con una copia que trae sus puntos repartidos, su arma y su poder ya crecidos y lo de los jefes de por ahí; **su partida de verdad espera guardada aparte** y regresa a ella, tal como estaba, al salir del juego, con «Volver a mi partida», cuando se lo quites o a los tres minutos de que te vayas. Lo que gane así no se queda —ni el premio de un jefe al que le pegó con lo prestado— y la copia prestada nunca se guarda (lo que compre con Robux, sí: va a su partida de verdad), y sólo puede pelear contigo o con otro que traiga nivel prestado: a los demás los aplastaría. Los niveles están en `Config.Prestamos` y lo que trae cada uno en `src/server/Pruebas.luau`; prueba `prestamo`.

Mientras el juego está en pruebas, cada aparato anota cuántos cuadros por segundo hubo durante cada ataque y cada pelea con un jefe (`[Testigo] cuadros por segundo`), y cómo le fue con él: con cuánta vida lo dejó al caer, cuánto duró la pelea y cuántos golpes dio con el arma y cuántos con el poder; se leen con `nube.py partidas`. Si baja de 28 cuadros por segundo, apunta además en qué lugar, cuánto tardaron la tarjeta de video y el procesador, cuánto se llevó cada uno de nuestros programas (`src/client/Gasto.luau`) y qué acababa de pasar (`[Testigo] lento`).

> Antes de abrir el juego al público: «Volver a mi partida» (con todo al máximo las peleas entre jugadores no serían justas) y quitar los `[Testigo]` de `Cliente.client.luau`.

## Controles

| Acción | PC | Celular | Mando |
|---|---|---|---|
| Golpe básico de lo que llevas | Clic | Tocar la pantalla (dejar el dedo quieto golpea sin parar) | R2 |
| Las 3 habilidades de lo que llevas | Q, E, R | Los botones alrededor del de saltar | X, Y, L2 |
| Cambiar arma ↔ poder | F, 1 y 2, o la barra | Tocarlo en la barra | L1 / R1 |
| Saltar, y dos veces más en el aire | Espacio | El botón de saltar de Roblox | A |
| Esquivar (también en el aire) | Shift izquierdo o G | 👟 | B |
| Paso veloz (desde el nivel 6) | Z | 💫 | Cruceta izquierda |
| 🎯 Fijar la mirada | Ctrl izquierdo | El botón chico de la mira | Cruceta derecha |
| Usar un objeto | Sacarlo de la barra y clic | El botón de la bolsa: los enseña 4 segundos y tocas uno | Sacarlo de la barra y R2 |
| Abrir cofre, jalar arma, altar | T | Tocar el letrero | El botón del letrero |
| Menú | M | 🎒 | Cruceta abajo (la cruceta lo recorre, L1/R1 cambian de pestaña, la palanca derecha gira al héroe, B lo cierra) |

Hay **un solo grupo de botones**: el de lo que llevas en la mano, sea arma o poder. Con el poder en la mano, el golpe básico lanza tu poder si el rival está lejos y pega con su arma conjurada si está cerca (la Espada de brasas del fuego, el Khopesh maldito del Faraón…).

### Moverse y pelear

- **Combo de cuatro**: el cuarto golpe seguido es un remate: pega 60% más, abarca más y empuja. Los tres primeros frenan un poco al rival. Si pasas 0.75 segundos sin pegar, vuelve a empezar.
- **Un solo ritmo**: el golpe básico tarda lo mismo aunque cambies entre arma y poder: cambiar de mano no da golpes de más.
- **Esquivar**: 0.4 segundos sin recibir daño (0.2 contra otra persona). Con la mirada fija se brinca de lado o hacia atrás sin dejar de ver al rival. Pegar a media esquiva no la corta: primero acabas de quitarte.
- **Esquiva justa**: si un golpe te pasa justo al empezar a esquivar, tu siguiente golpe es el remate.
- **Saltos en el aire**: cada uno gasta 10 de energía. Se recuperan al pisar.
- **Paso veloz**: apareces hasta 46 pasos adelante (en celular, junto al rival señalado). No atraviesa paredes y descansa 15 segundos.
- **Las embestidas no te sacan volando**: van a 200 studs por segundo y a esa rapidez la física de Roblox convierte cualquier escalón en un vuelo dando vueltas. Por eso el camino se mide antes de salir (hasta dónde hay paso, a qué altura va el suelo y si cabes donde terminas) y mientras dura tu cuerpo no choca con nada (`src/client/Empuje.luau`). Lo mismo con esquivas y empujones. Y entre jugadores nunca se choca: nadie puede empujar a otro.
- **Pegar desde lo alto no se vale**: a quien se queda trepado, los enemigos chicos le tiran hasta allá (piedras o su disparo) y los jefes lo bajan al centro de su arena. Brincar allá arriba no lo evita.

Todo se ajusta en `Config` (`Combo`, `Esquivar`, `SaltoAire`, `PasoVeloz`). Lo prueban `pruebas/movimiento.luau`, `pruebas/embestida.luau` y `pruebas/trepar.luau`.

La barra de abajo es la normal de Roblox: ahí van las armas, el poder unido a ti y los objetos (pociones, amuleto, piedra de regreso). En PC se apunta con el ratón (basta tocar el cuerpo del enemigo). En celular y con mando se apunta solo al rival más conveniente (el que esté cerca y hacia donde miras tú o la cámara; una flecha lo señala); si tocas a uno, el golpe va para él. Lo que se lanza de lejos se adelanta solo: va adonde el rival **va a estar**, no a donde estaba (cuenta lo que tarda en salir, lo que tarda en llegar y el retraso de la conexión); quien cambia de rumbo o esquiva, se salva. Con la **mirada fija** tu personaje ve siempre hacia donde apunta la cámara, camines hacia donde camines, y los ataques salen hacia el centro de la pantalla. En celular se juega con la pantalla acostada.

En pantallas angostas (menos de 1024 px, como los celulares) la barra de Roblox sólo enseña 3 casillas; las demás cosas siguen en su inventario. Por eso ahí los objetos van en una bolsa, un solo botón chico, y las armas se equipan también desde el menú: la que elijas pasa a la casilla 1 y ahí se queda, para ir y venir entre ella y tu poder. En PC cada tecla conserva su arma (lo prueba `pruebas/casillas.luau`). Si aprietas Shift 5 veces seguidas, Windows abre una ventana suya: para eso está la G.

El chat, la lista de jugadores y la barra de objetos los pone Roblox y siempre quedan encima: por eso el juego deja libres esos lugares y los esconde mientras el menú está abierto.

### Al entrar

Mientras llega el juego se ve su **pantalla de carga**: el Guardián, el título, una barra que avanza con lo que ya llegó y un consejo que va cambiando. Se abre sola, como una reja de piedra, en cuanto el refugio está vestido. Mientras se ve, los toques y las teclas no hacen nada en el juego.

**La primera vez en un aparato** hay que bajar todos los dibujos, y puede tardar un minuto o más. Por eso:

- Lo primero que se ve no depende de internet: la misma escena en cuadros grandes y el título en letras. El dibujo de verdad toma su lugar cuando llega.
- Se pide en orden: la portada y los botones, luego el refugio de adentro hacia afuera, después los golpes y los sonidos, y al final la música y lo que está lejos.
- Detrás de la portada se trabaja sin miedo a trabarse: más de la mitad de cada cuadro es para vestir el mundo, así un celular lento avanza lo mismo por segundo que uno rápido.
- No se abre a medias: espera a que estén los botones y lo que te rodea. Si algo se atora, a los 12 segundos ya se puede entrar con un toque (a los 30, si lo que falta son los botones), a los 45 entra solo y al minuto y medio se quita pase lo que pase.
- Si aun así falta algo, nada se ve descompuesto: cada pieza del mundo sale de su color, sin su textura; los botones, en círculos lisos con su dibujito, y el menú, con recuadros de colores. Conforme llega, cada cosa toma su lugar.

**Novedades.** A quien ya había jugado le sale una sola vez una nota corta con lo nuevo desde su última partida: en el refugio, ya sin la portada, y se cierra con un toque. Para anunciar algo se agrega otra tanda al final de `src/shared/Novedades.luau` (cuatro renglones o menos; las viejas no se quitan, porque cada partida guarda cuántas ha visto). Las dos últimas se pueden volver a leer en menú → Guía. La pinta `src/client/Novedades.luau`; prueba `novedades`.

### Una pantalla que no estorba

- La **misión** se lee completa unos segundos cuando cambia y luego se dobla en un pergamino junto a los botones de Roblox; se toca para volver a leerla.
- La **poción de vida** sale sola de la bolsa, parpadeando, cuando te queda menos de la mitad.
- Los **enemigos chicos** sólo llevan su nivel («Nv 8»); el nombre lo enseña el más cercano de cada tipo, y ninguno se encima con otro.
- Los **anuncios** salen de uno en uno en el hueco de arriba: primero qué pasó y abajo, en chico, el detalle. Dos de lo mismo se juntan en uno.
- Contra un jefe ese hueco es de **su barra de vida** (más abajo le taparía la cara): la misión se guarda y los anuncios pasan un momento justo debajo.
- Un jefe vencido tarda de 2 a 4 minutos en regresar. Mientras, su sala vacía, el letrero de su puerta, su ficha del menú y la de su lugar en el mapa dicen **cuánto falta** (`pruebas/vuelve.luau`).
- **Ayudas para quien empieza**: con el primer enemigo cerca, un letrero enseña a golpear y luego el golpe seguido; si ya abriste un ataque fuerte y no lo usas, una mano señala su botón (hasta que lo sacas tres veces). El botón de un ataque **brinca** cuando ya se puede usar otra vez. Y al caer, debajo de «Caíste» sale **lo que más te habría ayudado** en esa pelea: pociones que traías y no tomaste (o, con un jefe, para cuántas te alcanza si no llevabas), ataques fuertes que no sacaste, esquivas, niveles o qué reliquia sirve más contra ese rival. Ante un jefe se turna con **cómo se le gana** (`Config.TrucosJefe`, que también sale en su ficha: menú → Jefes), y si le quedaba un cuarto de su vida o menos, en vez de «Caíste» dice «¡Casi! Le quedaba 12 %» (`src/client/Consejero.luau`; lo prueba `pruebas/consejos.luau`).
- Los **letreros de «usar»** (altar, forja, puertas, armas escondidas) salen al acercarte y se quitan con el menú abierto y en las escenas.
- **A tu manera**: respeta el tamaño de letra que elijas en los ajustes de Roblox y también «Reducir movimiento»: con él, la cámara no tiembla ni se abre ni voltea sola, y el menú aparece sin deslizarse (`pruebas/quieta.luau`). En los ajustes del juego se apagan los destellos fuertes.
- **Sin parpadeos que hagan daño**: más de tres destellos por segundo le pueden hacer daño a quien es sensible a la luz. Los que cambian la pantalla entera (el cuadro de tinta en blanco y negro de un golpe fuerte y el pantallazo de color) salen, entre los dos, cuando mucho una vez por segundo, y ninguno tapa la pelea; un jefe se pinta de blanco cada 0.6 segundos cuando mucho, y los demás golpes sólo le encienden la orilla; un dibujo que queda pegado a tu cámara no la llena; y si la cámara acaba dentro del gigante de tu ataque (corriste hacia el jefe y él se quedó atrás), el gigante se quita. Lo prueba `pruebas/destellos.luau`, y `herramientas/simulador/medir_destellos.py` filma peleas enteras y los cuenta.

Todo está dibujado en **pixel art**: botones, barras, recuadros, avisos, letreros y números de daño (con una flechita: arriba si el golpe entró más fuerte y abajo si entró más flojo por quién le gana a quién; verde si eso te conviene, roja si no). Sólo hay dos letras: la de pixeles para lo corto y una angosta para lo que hay que leer. Lo único que se queda como lo pone Roblox es la barra de objetos, el botón de saltar, el chat y la lista de jugadores.

Lo prueban `pruebas/carga.luau`, `pruebas/pantalla.luau`, `pruebas/letreros.luau`, `pruebas/reales.luau` y `pruebas/menu.luau`; `pruebas/vistas/celular.luau` lo dibuja en el tamaño de un celular de verdad, con su muesca.

### En el idioma de cada quien

Quien tiene su Roblox en español lo ve en **español**; quien lo tiene en portugués, en **portugués de Brasil**; y quien lo tiene en cualquier otro idioma, en **inglés**, todos en la misma partida y sin hacer nada. En menú → Ajustes hay un botón para cada uno: cambia en ese momento y queda guardado en su partida.

- El código, el servidor y el registro siguen en español: cada texto se traduce **al pintarlo** (`src/client/Idioma.luau`), con las parejas de `src/client/Ingles.luau` y `src/client/Portugues.luau`. Los de la pantalla de carga van aparte, en `src/primero/Lengua.luau`, porque sale antes que todo; ahí está también a quién le toca cada idioma.
- Una pareja puede tener huecos: `"Vence a {1} enemigos"` sirve para todas las cantidades. Los nombres de las personas van con `{=1}`: nunca se traducen, aunque alguien se llame «Fuego».
- **Un texto nuevo necesita su inglés y su portugués.** `herramientas/revisar.sh` lo avisa con archivo y renglón (lo busca `herramientas/textos.py`); lo que sólo va al registro se apunta en `textos-sin-ingles.txt`. Quien mida un texto —letras, renglones— tiene que medir `Idioma.di(texto)`; escribirlo ya lo traducen `Kit`, `Piezas` e `Interfaz`.
- La lista de jugadores de Roblox la llena cada aparato (`src/client/Marcador.luau`), para que diga «Nivel» o «Level» según quién mira.
- **Otro idioma más:** su archivo de parejas junto a `Ingles.luau`, su renglón en `Lengua.Hay`, `Lengua.Portada`, `Idioma.luau` (`PAREJAS`), `Config.Idiomas`, el botón en `Menu/Ajustes.luau` y las tablas de `herramientas/textos.py`; sus letras tienen que estar en las dos tipografías.
- Roblox puede traducir solo los juegos a quien lo prenda en su cuenta. En los tres idiomas que tenemos le decimos que no toque lo nuestro; en los demás sí lo dejamos.
- El nombre y la descripción de la página, y lo que dice la ventana de compra, los traduce Roblox en Creator Hub → Audiencia → Localización: el juego no los puede cambiar.

Lo prueba `pruebas/ingles.luau`. Además, cualquier otra prueba se puede jugar en inglés con `--dato idioma=en`, o en portugués con `idioma=pt`: al terminar dice qué salió en pantalla sin traducir.

## El mundo

| Zona | Dónde | Qué hay |
|---|---|---|
| 🏛️ Refugio | Centro | Zona segura: un pueblo con vecinos, mercado, patio de práctica, Cofre del Elegido, forja y altar de los poderes. Alrededor, las huertas (este), el camino de las estelas (oeste) y la orilla quemada (sur) |
| 🌿 Ruinas olvidadas | Norte: una selva con lomas, un río, un acueducto roto y una ceiba gigante | Doce campamentos, cofres comunes y raros |
| 🗿 Templo hundido | Final de las ruinas | Guardián de Piedra (nivel 5) |
| 💀 Tumba del Faraón | Oeste de las ruinas | Faraón Maldito (nivel 12) |
| ⚙️ La Fundición Hundida | Bajo tierra: se baja en el elevador que está junto a un brazo de máquina medio enterrado, entre el refugio y las ruinas (X 142, Z −86) | Autómata en Ruinas (nivel 16) |
| 👹 Fortaleza en llamas | Este de las ruinas | Señor de la Guerra (nivel 20) |
| 🔥 El Nido de Ceniza | El cráter de un volcán, lejísimos: se llega tocando la Pluma Eterna, que arde sin apagarse junto a la entrada de la fortaleza (X 158, Z −310) | Fénix de Ceniza (nivel 25) |
| 🌊 La Fosa del Abismo | El fondo del mar: se llega metiéndose a la bodega de un barco encallado en plena selva, entre el refugio y las ruinas (X −146, Z −102) | Leviatán del Abismo (nivel 30) |
| 🐉 La Cima del Dragón Dormido | El patio de un templo en la punta de una montaña, por encima de las nubes: se llega tocando la campana dormida de un campanario que se comió la selva, al fondo de las ruinas (X −126, Z −350) | Dragón de Jade (nivel 36) |
| ☀️ El Atrio del Cielo Olvidado | Una plaza que flota en el cielo. Se llega por la Puerta de los Ocho Sellos, al final del camino de las estelas, al oeste del refugio (X −150, Z 0): cada jefe que vences enciende su sello y su estela, y con los ocho encendidos la piedra rueda y se abre | El Dios Olvidado (nivel 45) |
| ❄️ El Valle del Coloso Dormido | Un valle nevado donde siempre es de noche, con aurora. Se entra a pie por la Grieta Helada, un pasillo de hielo entre las peñas del fondo de las ruinas (X 158, Z −478) | Cinco campamentos para los niveles 22 a 45, dos cofres raros y uno infernal, y un coloso que duerme de pie adentro del hielo |
| ☠️ Zona roja | Sur: el campo de batalla de los gigantes, con un río de lava, dos fortines y un trono | PvP, con un coliseo en el centro, cuatro campamentos y cofres infernales |

Cada lugar tiene su propia luz, cielo, niebla y música (`Config.Climas` y `Efectos.luau`); cambian al entrar.

### El refugio

Lo primero que se ve al entrar: casas, mercado con toldos, estanque con capibaras, fuente, fogata, huerto y ocho **vecinos** de pixel art, cada uno en su oficio.

| Vecino | Dónde | Qué te da |
|---|---|---|
| **El viejo cazador** | En la plaza, junto a donde apareces | Las misiones, su premio y los encargos (abajo) |
| La herrera | En la forja | Te enseña la primera mejora y el primer rework; después, consejos de esencias |
| El mercader | En el puesto de pociones | La tienda («Comprar») |
| La guardiana | Junto al altar | Consejos de poderes |
| La maestra de armas | En la entrada del patio | La guía de pelea («Aprender») |
| El cartógrafo | Junto al tablero del mapa | A dónde te conviene ir; el tablero abre el mapa («Ver mapa») |
| La hortelana y el abuelo | En el huerto y en la fogata | Pistas del mundo |

- **El viejo cazador** es lo primero que se ve: te llama a gritos, trae un «!» dorado encima y te habla sin que toques nada la primera vez. Platica en un cuadro grande con su retrato (se pasa con un toque, T, E, Enter o A); mientras tanto se esconde la pantalla de juego. Si te alejas, se acaba.
- Hablan **sólo cuando te acercas**, con un globo chico sobre su cabeza, y lo que dicen depende de tu partida: lo que te falta, el jefe que sigue, los puntos que no has usado (`src/client/Charlas.luau`).
- **Patio de práctica** (noreste): tres muñecos y dos dianas a los que se les puede pegar con todo. Un tablero lleva la cuenta: daño, golpes, daño por segundo y tu mejor marca. No dan experiencia, monedas ni misiones: las reliquias sólo suben peleando de verdad.
- **Las ocho estelas** (oeste): una por cada jefe que abre la puerta del último. Al leerla se abre el mapa en ese jefe, y de ahí «Guíame» te lleva. Se enciende cuando lo vences (cada quien ve las suyas).
- El suelo de adentro está en `src/shared/Aldea.luau` y el de afuera en `src/shared/Afueras.luau` (una letra por cuadro de 4 studs). `src/server/EscenarioRefugio.luau` pone lo que choca; `src/client/Vecindario.luau`, el piso, el pasto, los animales, lo sembrado y las banderas; `src/client/Vecinos.luau` mueve a la gente.

Lo prueba `pruebas/refugio.luau`.

### La selva

Las ruinas del norte tienen terreno de verdad: **lomas en escalones** que se suben caminando, un **río** que se cruza por dos puentes o a pie (te llega a las rodillas y salpica), una **cascada** que cae del acueducto roto, una pirámide con escalinata y una ceiba hueca. Cada campamento tiene su propio rincón: torres de vigía, cárcel, barricadas, un círculo de piedras, un jardín de momias, un pantano…

- El terreno se decide en `modelos/relieve.py`, que lo escribe en `src/shared/RelieveDatos.luau`; `src/shared/Relieve.luau` le dice a los demás qué tan alto está el piso en cada punto. `src/server/EscenarioSelva.luau` pone lo que choca y `src/client/Selva.luau` lo que sólo se ve: orillas de pasto, plantas, el agua que corre, los pájaros.
- **Los campamentos**: de todo el grupo te atacan cuando mucho dos a la vez, y entre una tanda y otra hay hueco para pegarles. Si no les has pegado te siguen poco (`correa`), así que salirte del campamento te salva y los de junto no se meten; si les pegaste de lejos, te persiguen mucho más. Lo que pegan se midió con robots que juegan como en un celular (`pruebas/campamentos.luau`): alguien de su nivel que esquiva la mitad de los golpes casi no cae.
- **Las peleas siguen al terreno**: los golpes, los avisos en el piso y lo que se avienta suben y bajan con las lomas, los enemigos trepan los escalones y donde hay un campamento el piso es parejo.
- Nada te tapa la pelea: lo que queda entre la cámara y tú, o entre la cámara y el enemigo al que le vas a pegar (copas, troncos, plantas, postes, columnas), se vuelve casi transparente hasta que deja de estorbar. También los ataques: una llamarada que se atraviesa se aclara y sigues viendo a tu personaje. Y las antorchas: si la cámara pasa pegada a una, su llama se aclara en vez de llenarte la pantalla. El jefe igual: si queda entre la cámara y tú se aclara entero, y si es sólo una pieza (su escudo, una pata), ella sola; el blanco de tus golpes le pinta entonces nada más la orilla. Lo que tenga a la cámara adentro no se dibuja. Con un poste a la espalda la cámara se queda en su lugar en vez de pegarse a tu cabeza; un muro sí la detiene. Con la espalda en un muro la cámara se te pega: ahí tu golpe sale más chico, pero nunca sin dibujo. **En las salas de los jefes nada la detiene** (la pelea te arrincona, y brincaba a tu nuca a cada rato): las columnas, los montones y lo que cuelga se aclaran, y el muro que le queda delante deja de dibujarse mientras tanto. Sólo la Tumba, que es un cuarto cerrado, conserva sus muros.
- Y nada que ande suelto se te pega a la cámara: un enemigo chico que se te mete por la espalda (con su arma y, al caer, con sus pedazos), un cofre al que ya le diste la espalda o un vecino se quitan solos al quedar junto a ella, y se ven enteros en cuanto se separan (`pegado` y `restos` en `src/client/Dibujo.luau`, prueba `pruebas/pegado.luau`).
- Si un celular va a tropezones, el juego quita solo el pasto suelto (`Paisaje.aligerar`) y suelta menos adornos en cada golpe, según a cuántos cuadros vaya (`Dibujo.cupo`); en pantallas táctiles, de entrada crece la mitad. Los estallidos iguales salen del mismo emisor (`Vfx.motas`: cambiarle algo a uno le cuesta a un celular), y de un jefe medio transparente no se dibujan sus luces ni lo que quede pegado a la cámara. Lo prueba `pruebas/veloz.luau`.

Lo prueban `pruebas/relieve.luau`, `pruebas/paisaje.luau` y `pruebas/lugares.luau`.

### La zona roja

Aquí pelearon unos gigantes y dejaron todo clavado: se entra por debajo de dos **colmillos**, y adentro hay una espada, una lanza, un hacha y una mano más altas que los árboles, un **yelmo** por el que se camina, un escudo que hace de refugio y, al fondo, el **trono**.

- Un **río de lava** rodea el coliseo. Se cruza por dos puentes de piedra, por la espada que cayó de plano o brincando de costra en costra. También se puede atravesar corriendo, pero quema 6 % de tu vida por segundo (12 como mínimo): entre más vida, más duele, para que nadie viva ahí adentro.
- Los **dos fortines** (rojo al oeste, azul al este) tienen torre, muralla y cofre infernal. Todo lugar tiene dos salidas o más, para que nadie quede encerrado, y nadie puede subirse a donde los demás no llegan.
- El terreno se decide en `modelos/roja.py`, que lo escribe en `src/shared/RojaDatos.luau`. `src/server/EscenarioRoja.luau` pone lo que choca, `src/server/Lava.luau` lo que quema, `src/client/Roja.luau` lo que sólo se ve y `src/client/Mosaicos.luau` mueve la lava (cuatro dibujos que se turnan sobre una pieza que alumbra sola); la de la fortaleza del Señor de la Guerra es la misma, y así se mueven también el agua y las cascadas del templo.
- En celulares y tabletas, lo chico (pasto, piedritas, orillas) sólo está puesto alrededor de ti; se guarda cuando te alejas y vuelve antes de que llegues. Las **sombras**, igual: las hace lo que tienes cerca (lo altísimo, desde más lejos), porque en un celular de verdad costaban tanto como dibujar todo lo demás.

La prueban `pruebas/relieve.luau` (parte `roja`), `pruebas/pvp.luau` y `pruebas/lugares.luau`.

### El valle nevado

Para los niveles 22 a 45: los jefes de ahí ya te quedaban grandes y los enemigos de las ruinas, chicos.

- **Al llegar**, la primera vez de cada partida la cámara te presenta al **coloso**: una montaña de piedra azul encerrada en el hielo. Respira cada 13 segundos, abre los ojos un momento y se oye retumbar. No pelea ni se le puede pegar.
- **Quién vive ahí**: el **lobo de cristal** (nivel 22, de cuatro en cuatro: se avienta, muerde o da un zarpazo), el **guerrero escarchado** (32, lento, con un mazo que escarcha) y el **lobo alfa** (40), que está solo con tres de su manada: a él le toca atacar primero, embiste a quien le corre sin dejarse alcanzar y con su aullido te frena y te echa encima a los demás. El primero de la manada que te ve se planta y gruñe. Ver `trucos`, `salta` y `con` en `Config`.
- **Se mueven en cuatro patas** (`src/client/Fieras.luau`): cada pata pisa donde le toca según a qué velocidad van, el lomo se dobla y la cola y las orejas van detrás. En un escalón se paran como una mesa, mirando qué tan alto está el piso debajo de cada pata, para que ninguna se entierre (`mesa` en `Visuales.luau`).
- El terreno (lago congelado, camino, terrazas) se decide en `modelos/valle.py`, que lo escribe en `src/shared/NieveDatos.luau`; `src/server/EscenarioNieve.luau` pone lo que choca y `src/client/Valle.luau` lo que sólo se ve. Está lejos del mapa, como las salas de los jefes apartados: sus texturas, su cielo y sus sonidos se bajan hasta que te acercas a la grieta.
- El hielo del lago resbala menos de un paso: se midió en un servidor de Roblox para que no estorbe al pelear.

Lo prueban `pruebas/valle.luau`, `pruebas/relieve.luau`, `pruebas/campamentos.luau` y `pruebas/lugares.luau`.

### La música

Toda es propia: el refugio suena a **ocarina** antigua, las ruinas y la zona roja tienen su tema, el valle nevado duerme con una canción de cuna de cajita de música, y **cada jefe tiene su canción de pelea**, con un golpe al
cerrarse la puerta, una parte tranquila que da vueltas y otra furiosa a la que salta cuando baja de media vida. También hay tonadas cortas para la victoria,
una reliquia nueva, subir de nivel y caer. Se escriben nota por nota en [`modelos/musica/`](modelos/musica/LEEME.md) y las toca `src/client/Musica.luau`; si una
no ha cargado en 8 segundos, suena en su lugar una de la biblioteca gratuita de Roblox.

### Todo en pixel art

Las piezas están hechas de cubitos y pintadas a mano por código, cuadrito por cuadrito. El servidor las pide a Roblox al encender; **si alguna no llega, en su lugar queda la versión de bloques** y el juego sigue igual.

- **Seres**: los 10 enemigos chicos, los 4 cofres y los jefes, con piezas sueltas que se mueven, flotan y brillan.
- **Lo que llevas**: las 21 armas y poderes (y cómo se ven despiertos), las gemas de los poderes, los objetos de la barra y el equipo de los jefes. Sus luces toman el color de la familia y de su categoría, y en su forma final sueltan lo de su tipo.
- **El paisaje**: riscos e islas flotantes, árboles, lianas, helechos, columnas, muros, arcos, braseros, tiendas y las ruinas gigantes (cabezas, manos y arcos rotos). Lo viste cada pantalla por su cuenta (`src/client/Paisaje.luau`): el servidor sólo pone los bloques con los que se choca, así que en un celular se dibuja menos sin que cambie el mapa. Los lugares apartados (la torre de Alba, la Fundición, el Nido, la Fosa) se visten cuando te acercas a su entrada y se guardan al rato de irte. Cada tierra tiñe su piedra: arenisca al oeste, basalto al este, quemada en la zona roja.
- **La pantalla**: los 198 iconos salen de `modelos/iconos.py`. Ningún texto enseña un emoji de fábrica, ni en el menú ni en los avisos ni en el mundo: los que manda el servidor se cambian por su dibujo (`src/shared/Iconos.luau`), y el emoji sólo se ve mientras la lámina no ha bajado. Lo revisa `pruebas/emojis.luau`.
- **Cielo, fuego y aire**: un cielo pintado por lugar, con su sol, su luna o su eclipse; llamas de cuadritos; hojas, luciérnagas, polvo o chispas según dónde estés.
- **Cabe en un celular con poca memoria.** Según su documentación, en pixel art Roblox guarda enteras las texturas, sin comprimir, así que cada modelo trae la suya del tamaño justo (`modelos/adelgaza.py`) y cada quien carga sólo con lo que ve: al entrar, unos 55 MB del mapa (antes 193; son cuentas sin comprimir: un Android de verdad reportó bastante menos); la sala de un jefe apartado y el cielo de cada zona, hasta que llega ahí (si llega de golpe, de un viaje, sigue el de antes mientras baja). Lo cuida `pruebas/ligero.luau`.
- **Da igual en qué orden lleguen los modelos**: lo que lleva piezas de dos espera a los dos (`con` e `y` en `src/client/Paisaje.luau`); `pruebas/orden.luau` los entrega en cuatro órdenes distintos y nada se puede quedar incompleto.
- **El suelo y la piedra** usan 19 texturas propias en lugar de las de fábrica, teñidas con el color de cada pieza. Las pone `herramientas/nube.py` al publicar; si abres el archivo del repositorio a mano, verás los materiales de fábrica y los modelos de bloques.
- Para volver a los materiales de fábrica: `python3 herramientas/texturas.py roblox/cazadores-de-reliquias --quitar Slate Grass …` y publicar.

![El mapa del mundo, como sale en el menú](imagenes/mapa.png)

Lo pinta `modelos/mapa.py` con los datos del propio juego: si el terreno o un campamento cambian de lugar, se vuelve a correr y se suben sus imágenes.

## Reliquias: 11 armas y 11 poderes, 88 ataques (y 11 armas conjuradas)

| | De cofres y jefes | De un jefe | Escondidas | Con pase |
|---|---|---|---|---|
| **Armas** | Espada, Lanza, Martillo, Dagas del Escarabajo, Cadenas del Carcelero | | Hoja del Alba, Arco de Ra, Guadaña del Olvido, Puños del Coloso, Tridente del Abismo | Katana del Dragón |
| **Poderes** | Fuego, Hielo, Marea, Selva, Tiempo (sólo en los infernales) | Guardián, Faraón, Rayo, Eclipse | | Cosmos, Serpiente Emplumada |

### Cómo se ve cada una

Los ataques son dibujos grandes de pixel art a todo color (las *estampas*), con su figura propia. El cuarto golpe seguido, el ataque 4 y el remate del Rework II son los más vistosos.

**Cada rework se nota a simple vista, porque cada reliquia tiene un segundo color.** Con el Rework I el ataque es el mismo, pero lo que sale en fila va uno de cada color y se le suman piezas nuevas (`src/client/Ecos.luau`). Con el Rework II va entero en el segundo color, lo que se le suma va en el de siempre y al final remata. La forma nunca cambia, para que el rival sepa qué viene, y nada se dibuja más allá de donde de verdad pega. Con ese mismo color cae quien recibe el golpe final, jugador o enemigo, y también lo toma el altar cuando la reliquia que se une a ti ya está despierta. Si el segundo color no ha bajado todavía, sale el de siempre. Lo revisan `pruebas/peso.luau` (todos los ataques, con cada rework) y `pruebas/colores.luau`.

**También cambian el cuerpo y el sonido.** Despierto, cada ataque tiene su propia pose, más grande y en el aire (las que acaban en `+` en `src/client/Animaciones.luau`), y a los fuertes se les suma un sonido propio de la reliquia (`VOCES` en `Ecos.luau`). Con el Rework II, además, **tu personaje remata con el mismo gesto que su figura gigante**: levanta la espada y la baja junto con la gigante, llama al rayo con el brazo en alto, guarda la katana justo cuando cae el dragón, cierra las manos con las de sombra… Hay uno por reliquia (`Remate<Familia>`; en `REMATE` está a los cuántos segundos pega cada uno). Si ya empezaste otra cosa manda lo que pediste, y si vas corriendo (o echas a correr a medio gesto) sólo se mueve de la cintura para arriba. Lo prueba `pruebas/gestos.luau`.

**Tu propio ataque nunca tapa el aviso de un enemigo.** Los sellos, las huellas y las ondas que un jugador tiende en el piso se aclaran mientras un aviso les queda encima, y luego vuelven (`avisa` y `cede`, en `src/client/Vfx.luau`). Lo que tienden los jefes no cambia. Lo prueba `pruebas/avisos.luau` con todos los ataques.

| Arma | Su segundo color | Poder | Su segundo color |
|---|---|---|---|
| ⚔️ Espada | Zafiro | 🔥 Fuego | Fuego azul |
| 🔱 Lanza | Rubí | ❄️ Hielo | Aurora |
| 🔨 Martillo | Amatista | ⚡ Rayo | Rayo rojo |
| 🌅 Alba | Cielo abierto | 🗿 Runas | Turquesa |
| 🏹 Arco de Ra | Luna llena | 💀 Maldición | Llama púrpura |
| 🌙 Guadaña | Fuego de almas | 🌑 Eclipse | Corona de sol |
| 🐉 Katana | Dragón de oro | 🌌 Cosmos | Supernova |
| 🐞 Dagas | Tornasol | 🐚 Marea | Abismo |
| 🥊 Puños | Corazón encendido | 🌺 Selva | Primavera |
| ⛓️ Cadenas | Oro macizo | 🕰️ Tiempo | Medianoche |
| 🪸 Tridente | Arrecife vivo | 🐍 Serpiente | Guacamaya |

**Con el ataque 4 sale alguien de verdad**, esculpido y del tamaño de un jefe, detrás de donde pegas y de frente a ti: oscurece, aparece hecho de luz, golpe y reventón. La cámara se voltea un poco hacia allá y abre la vista para que quepa entero (se apaga con «Destellos», en Ajustes). Si el aparato va a tropezones salen menos figuras gigantes, y el ataque se dibuja con sus estampas.

**Cada golpe que conecta revienta con el dibujo de su familia**, más grande si fue fuerte o si el que lo recibe es un jefe. Lo que avientan los enemigos se dibuja más chico que lo tuyo (`Vfx.talla`) y lo esculpido se achica al pasar junto a la cámara (`Vfx.llevar`): nada tapa la pantalla.

**Quien embiste pasa de largo.** Por eso, cuando el Rework II remata una embestida, el vencido revienta donde quedó (a tu espalda) y la figura del remate sale frente a ti, donde sí la ves (`frente` en `Combate.ejecutar`).

**Los enemigos chicos que pegan de cerca también tienen su dibujo**: el sablazo del saqueador, el puño del centinela, la mano vendada de la momia y el hacha en llamas del esqueleto. Aparece justo cuando duele (lo prueba `pruebas/chicos.luau`).

| Arma | Quién sale | Poder | Quién sale |
|---|---|---|---|
| ⚔️ Luna cortante | Una espada como torre da el tajo, sube y cae de punta | 🔥 Meteoro | El Fénix baja con la bola de fuego |
| 🔱 Lluvia de lanzas | Cuatro lanzas gigantes en corona y, en medio, la de oro | ❄️ Ventisca | El Leviatán se alza entre el hielo |
| 🔨 Juicio del Titán | El martillo del titán | ⚡ Tormenta | El Autómata descarga sus rayos |
| 🌅 Juicio del amanecer | La Espada Viviente, con el sol a su espalda | 🗿 Despertar del coloso | El Guardián da tres martillazos |
| 🏹 Lluvia de Ra | El halcón gigante dispara desde el aire | 💀 Juicio del faraón | El Faraón Maldito |
| 🌘 Luna negra | El Segador, con una guadaña más grande que él | 🌑 Eclipse | El Señor de la Guerra |
| 🐉 Dragón celeste | El Dragón de Jade lanza su espíritu | 🌌 Agujero negro | El hoyo se lo traga todo y revienta |
| 🐞 Mil escarabajos | La Reina abre las alas, suelta su enjambre y da el último corte | 🐚 Maremoto | Una ballena de agua salta de la ola |
| 🥊 Furia del gigante | El coloso del valle sale de la tierra y golpea con los dos puños juntos | 🌺 Flor devoradora | Una flor gigante se abre bajo el rival y se cierra de un mordisco |
| ⛓️ Bajo llave | El Carcelero, un gigante de hierro con cabeza de candado, deja caer una celda (a un jefe se la avienta) y la cierra | 🕰️ Hora detenida | La Tortuga del Tiempo, con un reloj por caparazón, deja caer las patas cuando sus manecillas llegan a las doce |
| 🪸 Estampida del mar | Tres caballos de espuma galopan hacia ti y caen con las patas sobre el rival; donde pisan brota un arrecife | 🐍 Vuelo de la serpiente | La Serpiente Emplumada te lleva montado, rodea al rival, se levanta sobre él como cobra y le cae con la boca abierta (con Rework II son dos, una de cada color) |

| Familia | Su figura | En los ataques |
|---|---|---|
| ⚔️ Espada | La espada gigante | Tajos de oro con cola de brasa; el cuarto son dos cortes en X que rajan el piso. Corte giratorio con aro de filos, Estocada con corona de hojas, Luna cortante. Remate: la espada cae y se clava |
| 🔱 Lanza | La falange de luz | Puntas de oro y violeta; el Barrido y la Lluvia hacen brotar cercas y coronas de lanzas con banderines. Remate: la cerca se cierra y la lanza gigante brota del piso |
| 🔨 Martillo | El martillo del titán | Rompe el piso en losas con lava entre las grietas. Remate: el martillo del titán, al rojo vivo |
| 🌅 Alba | La Hoja alada | Tajos que son alas; un sol tallado en oro cuyo rayo barre el piso (con Rework II, dos soles). Remate: la Hoja del Alba con las alas abiertas |
| 🏹 Arco de Ra | El arco gigante y el Ojo de Ra | En cada tiro se tensa un arco de luz; el cuarto lanza un halcón. En la Lluvia, el Ojo de Ra dispara desde el cielo. Remate: el halcón cae en picada |
| 🌘 Guadaña | La segadora | Medias lunas violetas con calaveras y almas; en Luna negra aparece la segadora delante de la luna. Remate: siega de lado a lado |
| 🐉 Katana | El dragón entero | Zarpazos de jade y fauces que muerden; un dragón que ondula sube en la Espiral y sale volando en Dragón celeste (despierto, dos que se cruzan). Remate: cae en picada y asoma rugiendo |
| 🐞 Dagas | La Reina escarabajo | Una hoja en cada mano: cortes de lado a lado, muy seguidos. Danza de filos con dos hojas gigantes, Vuelo con alas de caparazón y el enjambre. Remate: el caparazón se cierra sobre el rival |
| 🥊 Puños | El coloso del valle | Uno, dos… puñetazos que revientan en piedra, nieve y ámbar. Ráfaga con puños de montaña, uno de cada lado; Avalancha con una ola de nieve que corre contigo, y Furia del gigante. Remate: un puño de piedra cae del cielo |
| 🪸 Tridente | Los caballos del mar | Cada estocada saca tres chorros de agua que siguen de largo. Lo avientas y regresa a tu mano con el mar detrás; te jala por encima del agua, entre dos delfines, y la Estampida. Remate: el tridente gigante cae del cielo y a su alrededor crece un arrecife |
| 🔥 Fuego | El fénix | Llamaradas, anillo y meteoro. Remate: el fénix abre las alas |
| ❄️ Hielo | El ciervo de escarcha | Picos y flor de hielo gigante. Remate: el ciervo |
| 🐚 Marea | La ballena de agua | Gotas que revientan, un remolino que jala, una ola que se monta y el maremoto. Remate: la ola se levanta y la ballena salta encima |
| 🌺 Selva | La flor gigante | Espinas que florecen donde pegan, una jaula de raíces, la Flor de vida que te cura y la flor devoradora: se abre de frente, se clava sobre el rival y revienta en pétalos. Remate: la flor brota del piso y estalla |
| ⚡ Rayo | El león | Relámpagos y una nube de tormenta que cubre el cielo. Remate: el león |
| 🗿 Guardián | El coloso | Monolitos, puños de piedra que caen y el coloso con su rayo |
| 💀 Faraón | La máscara y la calavera | Calaveras en llamas, tornado de arena con escarabajos y la máscara de oro con rayos en los ojos. Remate: la calavera gigante que ríe |
| ⛓️ Cadenas | El Carcelero | La cadena de su mano cuelga con su propio peso y se estira al golpear (`src/client/Cadena.luau`): latigazos y un candado que revienta. Un anzuelo que trae al rival hasta ti, un torbellino de tres vueltas y la celda que cae y se cierra. Remate: el candado gigante se cierra de golpe |
| 🕰️ Tiempo | La Tortuga del Tiempo | Agujas de reloj, un reloj de arena que frena a todos, un deslice entre dos segundos y la tortuga que para su reloj. A quien detiene se le ve la carátula a los pies, con sus engranes trabados y la arena quieta en el aire. Remate: el reloj de arena gigante se voltea |
| 🌑 Eclipse | El sol negro con ojo | Espinas, tentáculos y el eclipse que abre su ojo. Remate: dos manos de sombra |
| 🌌 Cosmos | La galaxia | Noche estrellada, Saturno y una galaxia que se vuelve agujero negro y luego supernova |
| 🐍 Serpiente | La serpiente emplumada | Vive en tus hombros mientras es tu poder: respira, te mira, sigue con la vista al enemigo y muerde cuando pegas (`src/client/Estola.luau`, la cuida `pruebas/estola.luau`). Al atacar crece y su cuerpo pasa por donde pasó su cabeza, como un tren por su vía (`src/client/Sierpe.luau`): se lanza a morder, te lleva de pie en su cabeza y, en el último, se levanta como cobra. Remate: una columna de plumas que se enrosca y muerde arriba |

Debilidades (armas: +15% o −13% de daño; poderes: +30% o −23%; entre jugadores, la mitad: se nota, pero no decide la pelea): espada > lanza > dagas > martillo > cadenas > espada; alba > guadaña > tridente > puños > arco > alba; fuego > hielo > selva > guardián > rayo > faraón > eclipse > tiempo > marea > fuego. Los de pase no tienen ventajas ni debilidades.

### Cada una con su tope: categorías por tipo y formas finales

No todas llegan a Infernal. Cada reliquia tiene un **tipo**, y su tipo decide hasta qué categoría llega y en qué termina. Todas suben los mismos 9 pasos y **en cada paso todas valen lo mismo**: una Espada legendaria en su paso 7 pega igual que un Fuego divino en el suyo. Al pasar de su tope sigue como «Legendario +1, +2…» y en el paso 9 toma su **forma final**, con nombre propio.

| Tipo (su tope) | Su don | En su forma final | Quiénes y cómo se llaman al final |
|---|---|---|---|
| 🟡 Legendario | **Maestría** | Todos sus ataques vuelven 13% antes y llegan 12% más lejos | Espada «Filo del Primer Rey», Lanza «Colmillo del Gran Cazador» |
| 🔴 Mítico | **Coloso** | +20% de área, efectos 50% más largos y +15% de daño a jefes | Martillo «Puño del Titán», Hielo «Invierno sin Fin», Selva «Primavera Eterna», Runas «Corazón del Coloso» |
| 🟢 Secreto | **Manantial** | Sus habilidades gastan 30% menos energía y vuelven 30% antes | Katana «Garra del Dragón Celeste», Maldición «Ira de las Arenas», Marea «Mar sin Orillas», Cosmos «Corazón de Galaxia» |
| 🌟 Divino | **Bendición** | Te cura 15% de lo que pegas (cuando mucho, 1% de tu vida por segundo) | Dagas «Enjambre Eterno», Hoja del Alba «Amanecer Eterno», Arco «Ojo de Ra», Rayo «Juicio del Cielo», Tridente «Siete Mares», Tiempo «Instante Eterno», Serpiente «Viento del Quinto Sol» |
| 🔥 Infernal | **Brasa eterna** | Lo que golpea sigue ardiendo: 15% más de daño en 3 segundos | Fuego «Sol Enterrado», Eclipse «Eclipse Total», Guadaña «Última Cosecha», Puños «Corazón de la Montaña», Cadenas «Cadena Perpetua» |

El don despierta a la mitad en el paso 4 y completo en la forma final. Los cinco valen parecido: en una pelea larga contra un jefe, tener tu forma final equivale a pegar entre 11% y 15% más (lo revisa `pruebas/finales.luau`).

**Cómo suben.** En la forja del refugio (menú → Reliquias → su gema → Evolucionar), o de golpe si te sale mejor en un cofre o de un jefe:

| Paso | Categoría | Daño | Recarga | Nivel de la reliquia | Esencias | Monedas |
|---|---|---|---|---|---|---|
| 1 | Común | — | — | 1 | | |
| 2 | Raro | +10% | — | 3 | 1 | 100 |
| 3 | Épico | +20% | — | 8 | 2 | 300 |
| 4 | Legendario | +32% | 5% antes | 15 | 4 | 800 |
| 5 | Mítico, o su tope +1 | +45% | 10% antes | 22 | 7 | 1 800 |
| 6 | Secreto, o su tope +… | +60% | 10% antes | 29 | 11 | 3 500 |
| 7 | Divino, o su tope +… | +75% | 12% antes | 36 | 16 | 6 000 |
| 8 | Infernal, o su tope +… | +90% | 15% antes | 43 | 22 | 9 000 |
| 9 | **Forma final** | +105% | 15% antes | 50 | 27 | 12 000 |

- Los cofres y los jefes nunca sueltan una reliquia por encima de su tope, ni una forma final: esa sólo se forja.
- Los exclusivos suben solos, junto con la mejor arma (o poder) que tengas ganada jugando. Contra enemigos y jefes pegan 15% más que el promedio de las que se ganan jugando (`Config.PegaMas`; lo decidió el dueño); entre jugadores, igual que las demás. Su forma final se paga aparte y cuesta lo mismo que el camino entero de las demás.
- Los números están en `Config.Reliquia.Evolucion`, `Botin.Rarezas` y `Botin.Tipos`; el tope y el nombre final de cada una, en `Habilidades`.

**Qué tan seguido sale una.** Los cofres del mapa no siempre traen reliquia. Cada cofre seguido sin ella sube 1% la probabilidad del siguiente (es una sola cuenta para todos los cofres) y regresa a cero cuando sale una:

| Cofre | Empieza en | A la larga | Vuelve a llenarse en |
|---|---|---|---|
| Común | 2% | 9 de cada 100 | 10 minutos |
| Raro | 8% | 13 de cada 100 | 30 minutos |
| Infernal | 25% | 27 de cada 100 | 1 hora |

Dando vueltas al mapa sin parar salen unas seis por hora (antes de la versión 97, más de treinta), y una Legendaria cada cinco horas, más o menos.

- El primer cofre del mapa de tu vida siempre trae una que no tienes. Cuando un cofre no trae nada nuevo, paga el doble de monedas.
- Siempre traen una: el dorado (Fuego, Hielo, Marea o Selva), el de la Tienda (2,500 monedas ganadas jugando) y el que regala el cazador cada diez encargos o por el del día.
- **La Reliquia del Tiempo sólo sale en los cofres infernales**: es una de cada cuatro reliquias que dan (`propia` en `Config.Cofres.Infernal` y `Config.PartePropia`).
- Los jefes: 35% de una al azar y, aparte, la suya (10%, más 5% por cada victoria sin que salga). El Rayo sólo lo suelta el Autómata en Ruinas.
- Tu probabilidad de hoy está en el menú (Jefes → Cofres). Los números: `Config.Cofres`, `Config.SubeCofre`, `Config.PrimerCofre`, `Config.Jefe` y `Botin.Tablas`; `pruebas/tesoro.luau` abre miles de cofres con el servidor de verdad para comprobarlos.

**Cuando sale de un cofre se ve.** La reliquia sube del cofre, se queda de perfil frente a ti con la luz de su categoría por detrás y se va contigo; si ya la tenías, se deshace en monedas (`Efectos.tesoro`; lo revisa `pruebas/tesoro.luau`).

### Entre más alta, más fuerte y más difícil de abrir

Cada arma y cada poder tiene su propio nivel (1 a 50) y **sólo sube si lo usas**: por la vida que quitas con él y por los enemigos o jugadores que vences usándolo. Si peleas con los dos, cada uno aprende según el daño que hizo. No se suben con monedas, ni por llevarlos puestos, ni con cofres, ni con tu nivel de jugador.

Cada nivel da +1% de daño. El primer ataque siempre está abierto; los demás piden nivel según el paso en que esté:

| Paso | Ataque 2 | Ataque 3 | Ataque 4 | Rework I | Rework II |
|---|---|---|---|---|---|
| 1 | 2 | 5 | 9 | 7 a 17 | 20 a 28 |
| 2 | 3 | 6 | 11 | 8 a 19 | 22 a 31 |
| 3 | 4 | 8 | 13 | 9 a 21 | 24 a 33 |
| 4 | 5 | 10 | 15 | 10 a 22 | 26 a 36 |
| 5 | 6 | 12 | 18 | 11 a 24 | 28 a 39 |
| 6 | 7 | 14 | 21 | 12 a 26 | 30 a 42 |
| 7 | 8 | 16 | 24 | 13 a 28 | 32 a 45 |
| 8 y 9 | 9 | 18 | 27 | 14 a 30 | 35 a 48 |

- Si te sale una reliquia que ya tienes en un paso más alto, la tuya sube y conserva su nivel. **Los ataques que ya abriste no se cierran**; los que faltan piden lo del paso nuevo.
- En la zona roja, lo que agregan el paso, el nivel y los atributos (también la vida y la energía) cuenta la mitad: manda la habilidad.
- La tabla está en `Config.Reliquia.Niveles`.

### El menú

Ocupa toda la pantalla, con marco de ruina en pixel art. Seis pestañas grandes a la izquierda y tres chicas arriba (Guía, Ajustes y, sólo para quien hizo el juego, Pruebas):

| Pestaña | Qué tiene |
|---|---|
| **Misiones** | Dos mitades: **CAMINO**, la misión de ahora (qué pide, cuánto llevas, qué paga y «GUÍAME») con la lista de lo que ya hiciste y lo que sigue, y el botón **INVITAR AMIGOS**; y **ENCARGOS**, los tres que te ofrece el cazador o el que traes. Un punto rojo avisa que hay premio esperándote |
| **Héroe** | Tu personaje en 3D (se gira con el dedo, el ratón o la palanca derecha), lo que llevas puesto (arma, poder, 3 de equipo y 3 runas: tocas una casilla y eliges), los objetos que llevas (pociones, amuleto, piedra: tocas uno, lees qué hace y lo usas), la misión de ahora completa y los atributos con su «+» |
| **Reliquias** | Dividida en dos secciones que nunca se mezclan: **ARMAS** y **PODERES**, con un botón grande cada una. Cada tarjeta abre su ficha: sus 4 ataques con el «antes » después» de despertarlos, su gema (el camino de sus 9 pasos, su don y su forma final) y sus botones: Equipar (o Unir, en el altar), Evolucionar y **REWORK**, que enseña con palomitas lo que pide y, si estás lejos, te lleva a la forja |
| **Jefes** | El álbum: cada jefe con su nivel, su runa, lo que suelta **con tu probabilidad de hoy** y su equipo; la última tarjeta son las tablas de los cofres |
| **Mapa** | Dos mitades: **MUNDO**, el mundo pintado, con dónde estás, qué jefe vive en cada lugar y de qué nivel es cada sitio (verde, a tu medida; amarillo, te va a costar; rojo, peligroso), la ficha del que toques y su botón «GUÍAME»; y **SECRETOS**, las pistas de las armas escondidas y lo que piden. En el mapa no salen los cofres ni los lugares secretos |
| **Tienda** | Cuatro partes: **OBJETOS** (se pagan con monedas, dentro del refugio), y lo que se compra con Robux: **MONEDAS**, **EQUIPO** (te ves con el conjunto de cada jefe puesto antes de decidir) y **EXCLUSIVOS**. El cofre que compras se abre ahí mismo: tiembla, se abre y sale tu reliquia con su categoría (un toque lo adelanta). No ofrece «otro» a propósito. **Reiniciar atributos** no cobra al tocarlo: abre su hoja, con los puntos que te devuelve y las dos formas de pagarlo |

Los textos largos de ayuda salen con el botón «?» de cada pestaña. El código está en `src/client/Menu/` (un archivo por pestaña; `Kit.luau` son las piezas:
losas, botones, tarjetas) y el arte lo pinta `modelos/interfaz.py` (el del mapa, `modelos/mapa.py`). La forja abre la sección de Armas en la tuya y el altar la de Poderes en el tuyo.

### «Guíame»

Eliges un lugar en el mapa y en el piso aparecen flechas de luz que corren hacia allá por los caminos y los puentes, una columna de luz en la meta y, encima, una flecha turquesa con lo que falta. Se apaga sola al llegar (o con «DEJAR»).

- El camino lo busca cada aparato con el buscador de rutas de Roblox. Si te sales más de 14 studs, busca otro; si no hay por dónde, al menos señala derecho.
- A los jefes que viven aparte (Fundición, Nido, Fosa, Cima, Atrio) y al valle nevado te lleva hasta su puerta. Si ya estás en uno de esos lugares y quieres ir a otro, primero te lleva a la salida.
- Encerrado con un jefe, en una escena o con el menú abierto no se ve: ahí estorbaría.
- El Pedestal del Alba sale como un dibujo a tinta con un «?» hasta que lo encuentres.
- También te lleva con un amigo (menú → Mapa → AMIGOS): lo sigue aunque se mueva y se apaga al llegar con él.
- Los lugares están en `src/shared/Sitios.luau`; dónde va cada uno en el dibujo, en `src/client/Menu/LaminaMapa.luau` (lo escribe `modelos/mapa.py`). La prueba `sitios` revisa que coincidan con el mundo.

### Las misiones del viejo cazador

Veinte, de «El viejo cazador» a «Leyenda viva»: las primeras nueve enseñan a jugar una cosa a la vez (hablar, abrir tu primer poder, cambiar de arma a poder, cazar, repartir un punto, pegar con el poder, encontrar cofres, subir una reliquia, vencer al primer jefe), luego la primera mejora y el primer rework, y después un jefe tras otro.

- Unas se pagan solas; las que dicen **«regresa»** se cobran con él. Hasta el primer jefe, unas flechas doradas en el piso te llevan de una a otra.
- **Ninguna deja atorado a nadie**: las lecciones se dan por hechas si ya juegas como si las supieras (por ejemplo, con nivel 4 ya no te pide tu primera cacería).
- **La forja enseña el rework**: la primera vez la Herrera explica qué es y qué te falta, con palomitas y taches, y un dedo señala dónde tocar hasta que queda hecho.
- **Encargos**: al vencer al Guardián se abren. Tres a escoger (cazar a los de tu nivel, pegar con tu poder, abrir cofres, esquivar a tiempo o la revancha con un jefe); se pagan solos al cumplirlos y ya hay otros tres. Cada diez, un cofre raro gratis. Pagan más o menos la mitad de lo que ya da hacer eso: ayudan, no reemplazan jugar.
- **Encargo del día**: una vez al día, el primero de los tres lleva la orilla dorada, pide un poco más (12 enemigos, 4 cofres, 6 esquivas, dos jefes…) y regala el cofre él solo. Es el mismo para todos los de tu nivel, cambia a la medianoche del centro de México (las 6:00 UTC; también con el juego abierto) y avisa una vez al entrar. Sin rachas ni cuentas regresivas: quien falta un día no pierde nada, y si terminas el de ayer, el de hoy te sigue esperando. Lo prueba `pruebas/diario.luau`.
- Nada de esto da nivel de reliquia: armas y poderes sólo suben usándolos.
- Las listas y premios están en `Config.Misiones`; los encargos se calculan en `src/shared/Trabajos.luau`; lo que se dice, en `src/client/Relatos.luau`. El servidor decide y paga (`src/server/Misiones.luau`): el aparato sólo platica. Lo prueba `pruebas/misiones.luau`.

### Invitar amigos

«INVITAR AMIGOS» (menú → Misiones, y con el cazador antes del primer jefe) abre la ventana de Roblox, donde cada quien escoge a quién mandarle el aviso. Sale sólo si Roblox dice que esa cuenta puede invitar (los controles de los papás pueden apagarlo) y no se regala nada por invitar. Cuando el invitado llega a la misma partida, se les avisa a los dos (`src/client/Invita.luau`, `src/server/Llegadas.luau`, prueba `invita`).

Al que llega así le sale también la invitación a la fiesta de quien lo trajo, y lo espera minuto y medio, porque todavía está entrando.

### La fiesta y tus amigos en el mapa

En menú → Mapa → **AMIGOS** están todos los de la partida: primero quien te está invitando, luego tu fiesta, tus amigos de Roblox y los demás.

- **Fiesta**: hasta cuatro. Cualquiera invita y cada quien se sale cuando quiere; no hay jefe ni se puede sacar a nadie. A quien invitas le sale una tarjeta arriba, con dos botones (en PC, Y y N; con mando se contesta en el menú); si no contesta en 25 segundos se quita, y si dice que no, no puedes insistirle por dos minutos.
- **Entre los de una fiesta no hay daño**, ni en la zona roja: ni golpes, ni zonas, ni fuego. Al salir quedan cinco segundos de paz para que nadie traicione a quemarropa.
- En tu pantalla ves la **vida de cada compañero** y con qué pelea, y su placa sale turquesa y a través de los muros.
- Si a alguien se le va el internet y regresa antes de tres minutos, vuelve a la misma fiesta.
- **En el mapa** salen tus compañeros (turquesa) y tus amigos (dorado), con «GUÍAME» para llegar con ellos. Dónde anda exactamente alguien sólo lo ven sus amigos y su fiesta; de los demás se ve nada más la zona. Y en la **zona roja** a un amigo que no va en tu fiesta no se le ve: el mapa no sirve para cazar a nadie.
- La fiesta no reparte experiencia ni sube reliquias: cada quien gana por lo que pega, igual que siempre.
- Los números están en `Config.Fiesta`. Decide el servidor (`src/server/Fiesta.luau`, y `Combate.seVale` pregunta antes de cada golpe); el aparato pinta (`src/client/Fiesta.luau`, `Menu/Amigos.luau`). Pruebas `fiesta` e `invita`.

### La misión y la flecha dorada

Dicen siempre algo que **ya puedes hacer con tu nivel** (lo decide `src/shared/Rumbo.luau`; prueba `rumbo`). El mapa del menú recomienda lo mismo.

- Si el jefe que sigue te queda grande: qué cazar, hasta qué nivel y cuánto llevas («Caza espíritus hasta el nivel 12 para retar al Faraón Maldito (7/12)»), y la flecha te lleva al campamento más cercano de los más fuertes que aguantas. Cuando los campamentos ya te quedan chicos (tres niveles o más), te manda a vencer otra vez a un jefe que ya venciste y que esté en su arena.
- Para la primera mejora y el primer rework dice qué te falta: nivel de tu reliquia, esencia o monedas; y con todo listo, la forja.
- Con un premio esperándote, primero el viejo cazador; con un encargo a medias, el encargo.
- Con el nivel que pide el jefe, la misión de siempre y la flecha a su puerta. Si de todos modos llegas a la puerta sin nivel, el aviso lo dice con números antes de que se cierre: «Es de nivel 12 y vas en 7».
- Si estás en un lugar de los que quedan aparte, la flecha primero te lleva a la salida. Encerrado con un jefe no sale.

### Zona de mejoras (menú → Héroe y Reliquias)

- **Atributos**: vida, arma, poder, velocidad y energía. Tres puntos por cada nivel del jugador.
- **Nivel de cada arma y poder**: ahí se ve cuánto llevas, cuánto falta y el daño que da. Sólo sube usándolos.
- **Rework**: rehace un ataque a la vez, con esencias de jefe y monedas, y le suben **todos** sus atributos. Toca un ataque en Mejoras y verás cada número, antes y después:

  | | Daño | Área | Alcance (y velocidad de lo que vuela) | Duración de su efecto | Recarga | Energía | Además |
  |---|---|---|---|---|---|---|---|
  | Rework I | +15% | +10% | +8% | +15% | −8% | −10% | se le suma su segundo color y piezas nuevas |
  | Rework II | +30% | +20% | +15% | +30% | −15% | −20% | va entero en su segundo color, con un remate propio de cada reliquia (en el golpe básico, el cuarto golpe seguido) |

  El daño del rework multiplica también lo que ya traes por tus puntos y por el nivel de la reliquia. En la zona roja, contra otro jugador, todo ese daño extra cuenta la mitad.

### Los poderes no se cambian como si nada

El poder queda unido a ti. Para cambiarlo hay que ir al **altar del refugio**, pagar 150 monedas y después esperar 10 minutos. Cada poder conserva su nivel. Los poderes exclusivos (Cosmos y Serpiente) se unen gratis la primera vez.

## Armas escondidas

No salen en cofres. Hay una de cada una por jugador; se sacan a jalones (tocar rápido) y tienen su escena. La Hoja del Alba además **está viva**: al sacarla de la piedra abre el ojo, se te va de las manos y te reta en su torre. Si la vences es tuya; si pierdes, vuelve a su piedra y puedes intentarlo otra vez. El menú → 🗝️ Secretos sólo da pistas. Ubicación (secreto del creador):

| Arma | Dónde está | Pide |
|---|---|---|
| 🌅 Hoja del Alba (legendaria) | Rincón noroeste de las ruinas, puerta tapada con hiedra (X −186, Z −505) | Nivel 8, vencer al Guardián, Espada en nivel 5… y vencerla a ella |
| 🏹 Arco de Ra (mítico) | Tumba del Faraón, detrás de la puerta pintada del fondo a la izquierda; por debajo sale un hilo de sol (X −376, Z −188) | Nivel 14, vencer al Faraón, Lanza en nivel 7 |
| 🌘 Guadaña del Olvido (secreta) | Cripta al oeste de la zona roja (X −187, Z 300) | Nivel 22, vencer al Señor de la Guerra, abrir 2 cofres infernales |
| 🥊 Puños del Coloso (secreta) | Valle nevado, rincón noroeste de la terraza, detrás de las losas de hielo y entre dos manos de piedra (X 1907, Z 1527) | Nivel 28, vencer al Fénix, Martillo en nivel 10 |
| 🪸 Tridente del Abismo (secreto) | La cueva que tapa la cascada de la laguna del barco encallado, en su orilla sur (X −184, Z −81) | Nivel 34, vencer al Leviatán, Lanza en nivel 12 |

## Jefes

### La cortina de aura

Al entrar con un jefe, la puerta **se cierra detrás de ti con una cortina de su color**, con su cara encendida, y empieza su canción. La primera vez de cada visita al
juego la cámara te lo presenta con su nombre, y él espera un segundo más antes de atacar. Las reglas:

- Se cierra cuando alguien ya entró de verdad (8 studs), le pegó al jefe o se quedó en la puerta más de un segundo y medio.
- **Quien venga a ayudar puede entrar; de adentro nadie sale** hasta vencerlo, caer o usar la Piedra de Regreso. Si el equipo entero cae, se abre a los 3 segundos.
- Desde afuera no se le puede pegar.
- Si queda entre la cámara y tú, la tela se hace invisible y sólo quedan sus rayos en el piso: se ve la pelea desde el primer momento.
- Cuando el jefe se enfurece, la cortina cambia al color de su furia; cuando lo vences, se rompe en pedazos.

Los tiempos están en `Config.Cortina` y la puerta de cada jefe, en su `jefe.cortina`.

### Sus escenarios

Cada jefe tiene su propio escenario, con otra forma, otro suelo, otra luz y otra canción:

| Jefe | Escenario | Cómo es |
|---|---|---|
| 🗿 Guardián de Piedra | Templo hundido en la selva | De noche, con luna azul: patio de losas sobre agua turquesa, con su cara hecha sello en el centro; al fondo, su rostro de piedra del alto de una torre, entre dos cascadas y dos manos que sostienen el fuego; un templo a cada lado, ídolos, signos turquesa que brillan y raíces enormes que lo abrazan todo |
| 🌅 Alba, la Espada Viviente | Pedestal del Alba | La cima de una torre sobre un mar de nubes, al amanecer: todo el piso es un reloj de sol y ella era su aguja. La rodean dos alas de piedra gigantes, caballeros arrodillados y las armas de todos los que no pudieron con ella. Sólo se llega despertándola |
| 💀 Faraón Maldito | Cámara funeraria | El único con techo: sala larga pintada de piso a techo (dioses, la barca del sol, jeroglíficos, un cielo azul de estrellas de oro), pilares con reyes y chacales, el Ojo de Horus en el piso, montañas de oro, arena que cae y un sarcófago colosal que se está abriendo entre dos Anubis en su trono |
| ⚙️ Autómata en Ruinas | La Fundición Hundida | Sala redonda bajo tierra con el techo caído: engranes del tamaño de una casa que dan vueltas en los muros, un crisol que se vacía en un canal, rejillas con el horno encendido debajo y montones de chatarra. Sus columnas sirven para esconderse. Se baja y se sube en elevador |
| 👹 Señor de la Guerra | Fortaleza en llamas | Plataforma partida sobre lava, puente levadizo, murallas y torres con ventanas encendidas, bocas de piedra que vomitan lava, una ciudadela con un yelmo colosal de cuernos, los restos del sitio (catapultas, una torre de asedio que aún arde, espadas de gigante clavadas) y un eclipse que se ve desde la selva |
| 🔥 Fénix de Ceniza | El Nido de Ceniza | La boca de un volcán dormido, de noche: paredes de roca en prismas por donde escurre magma, plumas gigantes hechas piedra, un nido con huevos y un ave de oro en el piso. Las seis columnas bajas sirven para esconderse… hasta que renace y las tira |
| 🌊 Leviatán del Abismo | La Fosa del Abismo | Un templo redondo hundido en el fondo del mar, dentro de una bolsa de aire: por los arcos rotos se ve el agua, de los muros caen cascadas y al fondo está el galeón que él estrelló. El piso es agua que llega al tobillo. Sus columnas altas detienen el chorro y las olas… hasta que se enfurece y saca los tentáculos por cuatro de ellas |
| 🐉 Dragón de Jade | La Cima del Dragón Dormido | De noche sobre un mar de nubes: patio de losas verdes entre muros con tejas de jade, un pabellón en cada esquina, arces rojos, y al fondo una puerta redonda con la luna gigante detrás. Los pilares sirven para esconderse de su aliento; las cuatro campanas, para aturdirlo |
| 🌞 El Dios Olvidado | El Atrio del Cielo Olvidado | Una plaza de piedra azul noche con juntas de oro, frente a un sol blanco: un trono con un hueco redondo por donde pasa la luz, los ocho pedestales con el emblema de cada jefe, y la cara y la mano caídas de una estatua suya. A media pelea el sol **se eclipsa** y todo se vuelve de noche |

Cada uno avisa todo lo que va a hacer. Del segundo en adelante, todos **quedan con la guardia abierta** unos segundos después de sus golpes grandes: ahí reciben la mitad más de daño. Al Autómata le pasa cuando el puño o la garra se le quedan clavados en el piso; al Fénix, cuando aterriza, después de su rueda de luz y mientras es huevo; al Leviatán, cuando se le clava la mordida o cae tendido fuera del agua; al Dragón, cuando acaba de soplar, cuando se le clava la maza de la cola y cuando cae del cielo; al Dios, cuando su rueda se apaga, cuando se le pegan las manos al piso y cuando rompes su cristal. Con Alba también hay que saber cuándo no pegar: si cierra el ojo se queda a oscuras, no le entra nada y te devuelve el golpe.

Cuando uno de sus golpes suelta una **onda por el piso**, la onda primero se levanta en la orilla del golpe y un instante después corre (0.3 segundos, `NACE` en `src/server/Tacticas.luau`): quien se acaba de quitar del cuadro alcanza a verla y a brincarla.

| Jefe | Qué hace | Cuando baja de media vida |
|---|---|---|
| 🗿 Guardián de Piedra | Puños que flotan sobre ti y caen, tres martillazos con onda para saltar, anillo de orbes, y se hace bola y rueda | Se arrodilla y abre su ojo: rayo que persigue, lluvia de bloques y un estallido en ocho direcciones que va y vuelve |
| 🌅 Alba, la Espada Viviente | Cae de punta desde el cielo, gira acostada por una franja, hace llover sus seis espadas y manda tajos de luz de ida y vuelta. Cada tanto cierra el ojo: si le pegas así, contesta con un giro | Suelta la roca y las cadenas, y aparece el caballero que la empuña: tajos en abanico, las seis espadas salen de sus alas como flechas, y el Juicio, donde se clava entre dos ondas y una cruz de luz |
| 💀 Faraón Maldito | Gancho y mayal, plaga de escarabajos por casillas, muro de arena con dos huecos y sellos que revientan | Se le parte la máscara: rayo del cráneo que barre la sala, cerco de sus cuatro vasos y mordida de cobra |
| ⚙️ Autómata en Ruinas | Dispara el puño con una cadena y se le queda clavado, lanza engranes por carriles (la segunda tanda sale por los huecos de la primera), echa vapor que empuja, barre la sala con el rayo del ojo (se salta o te escondes tras una columna), y si te le pegas te azota. Además **su fundición pelea con él**: las losas revientan bajo tus pies | Se arma con chatarra el brazo que le faltaba: garrazos que vuelven a apuntar, un imán que te jala antes del garrazo, descargas de tres en tres, el rayo va y vuelve, y las ondas salen dobles |
| 👹 Señor de la Guerra | Tajo de media luna, pisotón que abre cinco grietas y luego truena por los huecos que dejaron, embestida con el escudo (si choca con sus propios picos se estrella) y cruz de obsidiana que le deja la espada atorada | Revienta su armadura y suelta el escudo: látigo que se estira hasta donde estés, látigo en círculo, tijera de brazos de sombra y doble cruz |
| 🔥 Fénix de Ceniza | Cruza la sala volando y deja un camino en llamas, lanza abanicos de plumas (las columnas bajas las detienen), hace llover brasas donde pisas y aletea ondas de fuego que se saltan. Si te le quedas a la espalda, te barre con la cola | Se consume y queda hecho huevo: hay 7 segundos para pegarle, y si lo rompes antes nace mareado. Renace con fuego celeste, tira las columnas y suma columnas de fuego y una rueda de cuatro rayos para saltar |
| 🌊 Leviatán del Abismo | No camina: asoma el cuello, el lomo y la cola por donde quiere. Muerde donde estás, barre con la cola de ida y vuelta (se salta), dispara un chorro que deja el agua hirviendo (las columnas lo detienen), manda una ola que cruza la sala (se pasa por sus huecos o detrás de una columna) y se zambulle para cazarte con la aleta de fuera, como tiburón. Además **el templo hace agua**: bajo tus pies revientan géiseres | Rompe cuatro columnas y por ahí salen cuatro tentáculos que azotan por su cuenta. Muerde dos veces, el chorro barre la sala, brotan espinas por casillas y un remolino jala a todos hacia el centro |
| 🐉 Dragón de Jade | Mide sesenta studs: importa por dónde lo rodeas. Zarpazos con las dos manos que sueltan un filo volando, filas de cristales que al rato truenan, un aliento que barre medio patio (te salvas bajo su barbilla o detrás de un pilar), la cola a ras del piso y luego la maza, y dos brincos encima de ti. Con su rugido caen los faroles que flotan en el cielo. **Si le pegas a una campana encendida, se corta lo que esté haciendo y queda aturdido** | Se le rompe la piel de estatua y se ilumina de violeta: su perla sale a cazarte (pégale a ella y se desploma), suelta dos dragones de luz trenzados, vuela y se deja caer sobre ti, y bate las alas con filas de plumas con huecos. Sus campanas, malditas, doblan solas |
| 🌞 El Dios Olvidado | Nadie recuerda su nombre, pero él sí recuerda a los que venciste: **cada ataque es el recuerdo de uno de los ocho jefes.** Deja caer bloques como el Guardián (cuatro se quedan de pie y sirven para taparse), gira una rueda de cinco rayos con un hueco que hay que seguir, corta la plaza con espadas de luz, aplaude dos palmas gigantes y se le pegan al piso, manda las olas del Leviatán y abre los ojos del Faraón: **si lo estás viendo, te pega; voltéate**. Además siempre te vuela una flecha de luz. La regla es una sola: **lo dorado pega alto y te quitas; lo violeta va a ras del piso y lo saltas** | Eclipsa el sol, y cada golpe de luz trae su sombra: juzga media plaza y luego la otra, une estrellas con rayos, cruza dos medias lunas y siembra un cristal que lo cura si no lo rompes. **Casi vencido, los ocho pedestales te disparan uno por uno y al final los ocho a la vez**; quien aguanta lo encuentra vacío |

**Sus golpes revientan con los mismos dibujos de la reliquia que sueltan**: los del Faraón, en calaveras encendidas y manos de momia; los del Fénix, en fuego, y en fuego azul cuando se enfurece; los del Autómata, en rayos y metal al rojo; los del Guardián, en cubos de piedra con sus signos. El Leviatán, el Dragón y el dios tienen los suyos.

El escenario reacciona: cuando el jefe baja de media vida, sus luces y sellos cambian de color y brillan más. En la fortaleza la lava quema (se puede cruzar de un salto los tramos cortos). Si un jefe embiste contra una pared, se estrella y queda aturdido un momento. Al entrar a su escenario la cámara se aleja sola para que el jefe quepa entero: 22 studs, y hasta 30 con los más altos, el Leviatán y el Dragón (después la puedes mover como quieras). Cuando un enemigo grande se pone entre la cámara y tu personaje, se vuelve casi transparente para que no te tape. A cada jefe le da siempre una luz de frente, del lado de tu cámara, para que no se pierda entre los muros de su propia sala.

La vida y el daño de cada jefe son para quien va solo; por cada persona extra que esté peleando dentro tiene 80% más de vida, y así dura parecido (quien sólo mira no cuenta). Sólo reciben daño de quien está dentro de su arena; si se queda vacía más de 4 segundos empiezan a recuperarse (5% de su vida por segundo).

### Cada uno más difícil que el anterior

No basta con que pegue más: el jugador también crece. Por eso `pruebas/escalera.luau` pone a un robot del nivel recomendado de cada jefe a pelear completo y mide cuántas barras de vida le quita y cuánto tarda en caer. Como en una sola pelea la suerte pesa mucho, `herramientas/simulador/medir_jefes.py` corre muchas de cada uno y se queja si alguno no es por lo menos 10% más difícil que el anterior. La prueba también revisa que ningún golpe quite más de media vida; si dos golpes de un jefe caen casi al mismo tiempo, sólo cuenta el más fuerte.

| Jefe | Nivel recomendado | Vida | Daño | Quita al robot | Dura |
|---|---|---|---|---|---|
| Guardián de Piedra | 5 | 1,700 | 18 | 4.1 barras | 56 s |
| Alba, la Espada Viviente | 8 | 2,500 | 21 | 4.7 barras | 64 s |
| Faraón Maldito | 12 | 3,400 | 26 | 5.3 barras | 74 s |
| Autómata en Ruinas | 16 | 5,500 | 36 | 6.2 barras | 77 s |
| Señor de la Guerra | 20 | 7,200 | 43 | 9.5 barras | 97 s |
| Fénix de Ceniza | 25 | 9,700 | 57 | 11.1 barras | 116 s |
| Leviatán del Abismo | 30 | 15,000 | 80 | 12.8 barras | 144 s |
| Dragón de Jade | 36 | 25,000 | 100 | 15.7 barras | 139 s |
| El Dios Olvidado | 45 | 35,000 | 115 | 17.7 barras | 164 s |

(Promedio de 8 peleas con cada uno. El robot casi no esquiva y golpea sin parar: una persona recibe menos y tarda más.)

**Cada quien a su ritmo.** Cada jefe tiene su propio reloj (`Tacticas.ahora`): si corre a ×1.2, todo lo suyo va 20% más rápido (lo que avisa, el golpe, el cuerpo que se mueve y su sonido). `Config.Jefe.Ritmo` dice a cuánto corre tranquilo y a cuánto enojado, y la ficha de cada uno puede traer el suyo (`jefe.ritmo`): el Guardián va despacio, porque es el primero; el Señor de la Guerra, el Dragón y el Dios, más aprisa que los demás. Entre un ataque y otro descansan poco (`Config.Jefe.Descanso`), enojados menos, y **con menos de un cuarto de su vida ya casi no paran**.

**Lejos no es un lugar seguro.** A quien lleva un rato peleando a más de 20 studs de un jefe se le marca el piso donde está parado (o adonde va corriendo) y ahí le revienta algo de ese jefe: hay que moverse o acercarse. Cada cuánto y qué tan fuerte está en su ficha (`jefe.acosa`). Con la guardia abierta te deja en paz: ese rato es tu premio. Al Señor de la Guerra, además, el látigo, la cruz y las grietas se le estiran hasta donde estés. El Leviatán, el Dragón y el Dios ya traían lo suyo (géiseres, faroles y flechas de luz). Tampoco hay esquinas donde no te alcancen: `pruebas/rincones.luau` para a alguien en cada pedazo de las nueve arenas y revisa que a todos les llegue algo.

**Cada jefe mide tu nivel.** A quien llega con más nivel del que pide, el jefe le aguanta más y le pega más fuerte, como si él también hubiera subido; siempre menos que esa persona, para que subir de nivel siempre convenga (`Config.crece`). Al Guardián, que es de nivel 5:

| Llegas en nivel | Te aguanta | Te pega |
|---|---|---|
| 5 | ×1.0 | ×1.0 |
| 10 | ×1.3 | ×1.2 |
| 15 | ×1.6 | ×1.5 |
| 20 | ×1.9 | ×1.7 |
| 25 | ×2.2 | ×2.0 |
| 30 | ×2.6 | ×2.3 |
| 35 | ×3.0 | ×2.6 |
| 40 | ×3.5 | ×2.9 |
| 50 | ×4.6 | ×3.7 |

Se mide persona por persona: tu nivel no se lo pone más difícil a quien pelea a tu lado. La barra de vida del jefe enseña la que tiene contra ti, al cerrarse la puerta te avisa que «siente tu nivel», y su página en el menú → Jefes dice cuántas veces más. Paga de más lo mismo que aguanta de más (`Config.Jefe.PremioCrece`). Y si a **todos** los que están adentro les sobra nivel, los jefes que iban más tranquilos también se apuran y descansan menos (`Config.Jefe.Apura`); con uno solo de su nivel pelean a su paso de siempre, para que nadie pague por el nivel de sus amigos. Todo esto lo cuida `pruebas/medida.luau`.

**Que no sea un muro.** `escalera` compara a los jefes entre sí, pero no dice si una persona les gana. Eso lo mide `pruebas/persona.luau` con otro robot, que pelea como la gente en un celular: da vueltas alrededor del jefe, falla golpes, tarda en reaccionar, se quita de una parte de lo que ve venir y tiene una sola vida por intento. Se le dice qué tan bueno es (`ritmo`, `falla`, `esquiva`, `alerta`), de dónde pelea (`estilo=lejos|cerca|mixto`), cuántas pociones lleva y qué trae. El más hábil está ajustado a las peleas del registro de una persona que juega bien: con lo que ella traía, tarda más o menos lo mismo que ella con cada jefe. Con el nivel que piden y **sin una sola poción**:

| Jefe | El hábil, de lejos | Uno bueno, de lejos y de cerca |
|---|---|---|
| Guardián de Piedra | 4 de 4 | 7 de 8 |
| Alba, la Espada Viviente | 4 de 4 | 5 de 8 |
| Faraón Maldito | 2 de 4 | 5 de 8 |
| Autómata en Ruinas | 1 de 4 | 3 de 8 (24%) |
| Señor de la Guerra | 3 de 4 | 8 de 8 |
| Fénix de Ceniza | 3 de 4 | 1 de 8 (36%) |
| Leviatán del Abismo | 0 de 4 (62%) | 0 de 8 (55%) |
| Dragón de Jade | 0 de 4 (57%) | 0 de 8 (59%) |
| El Dios Olvidado | 0 de 4 (48%) | 0 de 8 (67%) |

(Peleas ganadas; entre paréntesis, cuánta vida le quedaba al jefe cuando casi siempre pierde.)

Las pociones son la salida para quien se atora: cada una devuelve 40% de la vida y caben veinte. Sirve para probar otra vida u otro daño antes de cambiarlos (`--dato cambia=JefeAlba:2500:21`) o cualquier número de `Config` (`--dato config=Jefe.Ritmo.Calma:1.2`).

**Con amigos.** Cada persona más que pelea le da al jefe 80% de vida extra si tiene el nivel que pide; a quien le falta nivel le suma en proporción (alguien de nivel 5 contra el de 25, sólo 16%), para que venir a ayudar nunca estorbe. Con `--dato gente=2` van dos (uno con su poder y otro con su arma; `nuevos=5` le pone ese nivel al amigo) y el que cae regresa a los 35 segundos; se pierde sólo si no queda nadie adentro.

### Lo que sueltan

Siempre dan monedas y esencias. Lo demás es suerte, cada cosa con su propio sorteo, y nunca sueltan todo: como mucho dos premios de los primeros cuatro (se quedan los más valiosos).

| Premio | Probabilidad con suerte normal |
|---|---|
| Su runa | De 4% a 20% según el jefe; sube cada vez que no sale |
| Su poder | 10%, y sube 5% cada vez que no sale |
| Pieza de su equipo | 30% (si te falta alguna) |
| Reliquia normal | 35% si no salió su poder |
| Objeto para la barra | 40%; seguro si no salió nada más |

**Si lo vencen entre varios, cada quien tiene su propio sorteo y recibe cosas distintas.** Entre más daño hiciste, más suerte: el mejor de la ronda tiene el doble (también para que lo que salga sea de rareza más alta) y se lleva una esencia extra; quien hizo su parte justa queda en ×1 y quien hizo poco en ×0.75, nunca en cero. Quien le lleva más de 15 niveles al jefe no pasa de ×1: así los de nivel alto no les ganan los premios a los que van empezando. El menú → Jefes enseña tus porcentajes de verdad.

### Runas de jefe

Cada jefe tiene la suya y sólo él la suelta. Puesta, mejora a tu personaje; si te vuelve a salir, sube de nivel (de I a V). Se llevan hasta tres a la vez: el primer lugar está abierto desde el inicio, el segundo se abre en nivel 15 y el tercero en nivel 30. Se ponen en el menú → Héroe. En la zona roja, lo de pelea cuenta la mitad.

| Jefe | Runa | Cae | Qué da (nivel I → V) |
|---|---|---|---|
| Guardián de Piedra | 🪨 Runa de Roca | 20% | +10% → 20% de vida |
| Alba, la Espada Viviente | 🗡️ Runa del Filo | 18% | +9% → 17% de daño con armas |
| Faraón Maldito | 🪲 Runa del Escarabajo | 15% | +25% → 65% de monedas y +4% → 12% de suerte |
| Autómata en Ruinas | ⚙️ Runa del Engranaje | 12% | +25% → 49% de energía y +5% → 9% de vida |
| Señor de la Guerra | ⚔️ Runa de Guerra | 10% | +10% → 18% de daño |
| Fénix de Ceniza | 🔥 Runa de Ceniza | 8% | 35% → 55% de revivir donde caíste (no contra jugadores; cada 5 minutos) y +8% → 16% de vida |
| Leviatán del Abismo | 🌊 Runa del Abismo | 6% | recibes 10% → 18% menos daño y +10% → 20% de vida |
| Dragón de Jade | 🐲 Runa del Dragón | 5% | +16% → 28% de daño con poderes y +8% → 16% con armas |
| El Dios Olvidado | 🌞 Runa Divina | 4% | +12% → 24% de daño, +12% → 24% de vida y +10% → 22% de suerte |

El **equipo** se ve puesto en tu personaje: cascos y coronas (+15 vida), hombreras y collares (+10 energía) y capas (+0.8 velocidad). Son 27 piezas y las de un mismo lugar dan lo mismo: se elige por gusto. Le quedan a cualquier personaje: cada pieza se mide con la cabeza, los hombros y la espalda de quien se la pone, y quien usa el cuerpo viejo de Roblox (R6) entra con uno moderno. `pruebas/tallas.luau` lo revisa en 12 cuerpos medidos en Roblox, desde los muy delgados hasta los de disfraz.

### Mascotas

La cría de cada jefe. La primera vez que vences a uno, su cría brota de sus restos (cuando él ya terminó de derrumbarse, bajo una columna de luz y a un lado de ti, para que la veas) y se va contigo: siempre, sin sorteos (cuentan los que ya habías vencido antes de que hubiera mascotas). Llevas una a la vez; se escoge en el menú → MASCOTAS, donde también se puede guardar. No se compran ni se venden.

| Jefe | Su cría | Te mejora (nivel 1 → 5) | Cómo pega |
|---|---|---|---|
| Guardián de Piedra | Guardiancito | +4% → 8% de vida | le cae encima |
| Alba, la Espada Viviente | Albita | +3% → 7% de daño con armas | vuela de punta |
| Faraón Maldito | Faraoncito | +10% → 30% de monedas | lanza un hechizo |
| Autómata en Ruinas | Tuerca | +8% → 24% de energía | se avienta de cabeza |
| Señor de la Guerra | Guerrerito | +3% → 7% de daño | se avienta de cabeza |
| Fénix de Ceniza | Polluelo de Ceniza | te curas 20% → 60% más rápido | sopla fuego |
| Leviatán del Abismo | Leviatancito | recibes 3% → 7% menos daño | sopla agua |
| Dragón de Jade | Dragoncito de Jade | +5% → 11% de daño con poderes | sopla su aliento violeta |
| El Dios Olvidado | Diosecito Olvidado | +3% → 5% de daño y de vida, +5% → 9% de suerte | lanza un hechizo |

- **Crece** con las victorias sobre su jefe: 1, 3, 6, 10 y 15 para los niveles 1 a 5. Mide hasta un tercio más, mejora más y pega más fuerte y más seguido. Su nivel no se guarda: sale de cuántas veces lo has vencido.
- **Pelea contigo**: le pega al enemigo al que tú le estás pegando (deja de hacerlo si pasas 4 segundos sin tocarlo o te alejas más de 46 studs). Lo que le quita a un jefe cuenta como tuyo para el premio, pero no les da experiencia a tus reliquias. Ayuda, no pelea por ti: de cada 100 de daño a un jefe, ella pone de 5 a 11 en su nivel 1 y de 7 a 17 en el 5 (lo más, si peleas de cerca).
- **En la zona roja** no ataca a nadie, lo que te mejora vale la mitad y no se puede cambiar a media pelea.
- **A tu lado**: va a tu izquierda (si ahí hay un muro se pasa al otro lado, y en un pasillo, a tu espalda), le da la vuelta a tu personaje en vez de atravesarlo, sube los escalones de un brinco y, cuando te paras, voltea hacia ti, se entretiene y al rato se duerme. No choca con nada ni tapa la cámara.
- De los demás se dibujan las más cercanas: 7, 4 o 2, según lo rápido que vaya el aparato.

Los números están en `shared/Mascotas.luau`; quién la lleva y cuándo pega, en `server/Mascotas.luau`; cómo se mueve, en `client/Mascotas.luau` y `client/Crias.luau`; las nueve se esculpen en `modelos/cria_*.py`. Lo cuida `pruebas/mascotas.luau`.

## PvP

- Ninguna reliquia le gana a todas: `Config.PvP.Parejo` corrige un poco lo que pega cada una entre jugadores (contra enemigos y jefes no cuenta). Son dos números por reliquia, hasta Legendario y en su forma final, porque los dones y el Rework II no le ayudan igual a todas; en medio cambia poco a poco (`Config.parejo`). Salen de cientos de duelos entre robots (`medir_duelos.py`): cada una gana de 40 a 60 de cada 100, tanto a nivel 30 como con todo al máximo.
- Sólo en la zona roja y con el daño a la mitad para que las peleas duren. Cruzar la línea en plena pelea no salva: te siguen pegando hasta que llegas al refugio o pasan 10 segundos sin golpes.
- Quien pierde deja 15% de sus monedas (máximo 500); nunca reliquias. Vencer varias veces a la misma persona no da premio, y desconectarse en plena pelea cuenta como perder.
- Quien hizo el juego y está **probando con todo al máximo** puede pelear, pero esa pelea no mueve monedas, experiencia ni victorias de nadie: a los dos les sale «pelea de prueba».
- **Quien recibe también ve la pelea**: cada pantalla acomoda los ataques de los demás a su manera. El sello del piso, las grietas y lo que revienta salen donde de verdad pegan; el jefe o el arma gigante del ataque más fuerte (y el del remate) sale detrás de quien ataca, de frente a ti, nunca encima de tu cámara (`Vfx.foro`). A quien ataca le pasa igual: con el rival pegado, su gigante se hace para atrás y cabe en la pantalla; si huye y le pega a alguien que quedó a espaldas de su cámara, le sale enfrente; contra un jefe, que lo taparía, sale a su lado (el fénix y el halcón se quedan detrás, más grandes, con las alas abiertas a los dos lados; el Carcelero le avienta la celda), y los remates le caen en el costado (`pruebas/victima.luau`, partes `pegado` y `jefe`). Lo que revienta sobre tu cuerpo ocupa cuando mucho media pantalla, y un rival que te queda pegado a la cámara, o entre ella y tú, se ve transparente. Si otro jugador te pega desde fuera de tu vista, una **flecha roja** dice por un momento de dónde vino. Lo prueba `pruebas/victima.luau`.
- **Con muchos peleando**, lo que hacen los demás cambia el mundo, no tu pantalla. El blanco y negro y el destello de un ataque ajeno sólo te llegan si te da, más suaves y menos seguidos; la noche, si es a tu lado; y la cámara casi no tiembla con golpes ajenos. Los dibujos, los gigantes y los sonidos que caben a la vez se reparten por lo que te importa (`Dibujo.cuanto`): primero tu ataque, luego lo que te cae y lo de jefes y enemigos, y al final lo que se hacen otros entre ellos. El gigante de una pelea ajena que te queda cerca se vuelve medio transparente, y sus números de daño salen chicos y pálidos. Prueba: `pruebas/multitud.luau`.
- **Placas**: sobre cada jugador se lee su nivel y su nombre y, si está herido, cuánta vida le queda (`src/client/Rivales.luau`, prueba `pruebas/rivales.luau`). En la zona roja, una flechita verde dice que lo que traes en la mano le gana a lo suyo, y una roja, que pierde; quien te lleva tres niveles o más sale en anaranjado, y cinco o más en rojo. Un muro la tapa: nadie delata a quien se esconde.
- Los de tu fiesta no te pueden hacer daño, ni tú a ellos (ver «La fiesta»). Quien trae nivel prestado sólo pelea con quien se lo prestó o con otro igual.
- **Muertes**: cada arma o poder derrota de una forma distinta (congelado y roto, estatua que se desmorona, ceniza, tragado por la sombra…).
- **Sonido de victoria**: 16 a elegir en el menú → Ajustes (el engrane), cada uno con su dibujo, que salta con confeti sobre quien cayó y sale en el aviso. Para agregar otro basta una línea en `Config.Memes` con el número del sonido y su icono (`Meme<Nombre>` en `modelos/iconos.py`). Usa sólo sonidos con permiso (los de la tienda de creadores de Roblox); un audio famoso sin licencia puede hacer que Roblox lo borre.

## Guardado

- Se guarda solo cada minuto y medio, al salir y cuando el servidor se apaga. Si Roblox no recibió la última, se repite cada medio minuto; y con dos fallidas seguidas se le dice a esa persona que no se salga todavía, y luego que ya quedó.
- Lo último, al salir, se insiste casi tres minutos aunque los datos de Roblox estén fallando (si el servidor se está apagando, los 28 segundos que Roblox deja), y al terminar queda libre para el siguiente servidor. Si mientras tanto otro servidor ya abrió esa partida, lo viejo no se escribe encima.
- La partida de cada persona la abre un servidor a la vez. **Si Roblox no la entrega** (a ratos contesta «demasiadas peticiones» aunque haya una sola persona) o la tiene otro servidor, se insiste 75 segundos: la portada no se abre a un mundo sin personaje, dice qué se está esperando y cuenta los segundos (atributo `Abriendo` del jugador, de `Jugadores.luau` a `Portada.client.luau`). Sólo después el juego le pide volver en unos minutos, en vez de dejarla jugar en blanco y perder lo que haga. En el registro del servidor queda cuánto tardó.
- **Actualizar con gente adentro**: los servidores que se quedaron en la versión anterior avisan arriba en la pantalla cuánto falta (al publicar, al minuto y a los 15 segundos), guardan a todos y Roblox los lleva juntos a uno nuevo. Mientras eso pasa, un servidor viejo no abre una partida que ya guardó uno nuevo, porque la recortaría: le pide a esa persona volver a entrar (`src/server/Actualiza.luau`, `Datos.luau`; lo prueban `pruebas/actualiza.luau` y `pruebas/datos.luau`).
- El número de versión sale en Menú → Ajustes: pídeselo a quien te reporte un error.
- **Avisar de una falla** (Menú → Ajustes, mientras dure la beta): con un toque queda anotado en el registro de Roblox qué estaba pasando en ese aparato —dónde estaba, qué traía, quién andaba cerca, lo último que pasó, memoria y cuadros por segundo—, sin el nombre de nadie. `nube.py partidas` lo enseña primero. Lo junta `Reporte.contexto`, en `src/client/Cliente.client.luau`.

## Lo que se vende con Robux

Nada de esto hace falta para avanzar ni da ventaja sobre otra persona. Está en el menú → Tienda, y la lista completa, con sus textos y precios, en `src/shared/Ventas.luau`:

| Qué | Precio | Cómo funciona |
|---|---|---|
| **Monedas**: 1,500, 5,000 o 12,000 | 49, 149 y 299 Robux | Para la forja, el altar y los objetos. Se cuentan aparte de las ganadas jugando: se gastan primero, no pagan cofres al azar y no se pierden en la zona roja. No compran el camino de nadie: las mejoras piden además nivel de la reliquia (sólo usándola) y esencias (sólo de jefes) |
| **Equipo de un jefe**: 27 piezas | 39 (Guardián, Alba, Faraón), 59 (Autómata, Guerra, Fénix) y 79 (Leviatán, Dragón, Dios) | Sólo de los jefes que ya venciste y sólo lo que te falte. Son las mismas piezas que él suelta, y todas las de un mismo lugar dan lo mismo |
| **Reiniciar atributos** | 75 Robux, o 100 monedas por cada nivel que tengas (nivel 10: 1,000; nivel 50: 5,000) | Te devuelve todos tus puntos para repartirlos otra vez. De las dos formas da lo mismo. Si pagas con Robux y ya saliste del refugio, o estás peleando, no se hace en ese momento: te espera en la Tienda hasta que lo uses |
| **Exclusivos**: Katana del Dragón, Reliquia del Cosmos y Serpiente Emplumada | 299 Robux los dos primeros y 399 la Serpiente (los precios los puso el dueño) | Te los pruebas en tu propio personaje antes de comprarlos. Son pases: se pagan una vez y son para siempre. Van en la categoría de tu mejor arma (o poder) ganada jugando, empiezan en nivel 1 y piden los mismos niveles que las demás. Contra enemigos y jefes pegan 15% más que el promedio; en la zona roja, igual que las demás: ahí nadie gana por haber pagado |

**Nunca se vende**: cofres, runas, esencias, niveles, armas escondidas ni las armas y poderes de los jefes. Los cofres al azar sólo se pagan con monedas ganadas jugando: así nada que salga al azar cuesta Robux.

**Darlo de alta en Roblox.** `python3 herramientas/tienda.py crear roblox/cazadores-de-reliquias` crea lo que falte, con los dibujos de `imagenes/ventas/`, y después `nube.py publicar` le pone sus números al juego. Se puede repetir: nunca crea dos veces lo mismo. Mientras algo no tenga número, en el juego publicado dice «Próximamente» y en Studio se prueba gratis.

**Cambiar un precio** no necesita publicar: [create.roblox.com](https://create.roblox.com/dashboard/creations) → el juego → **Monetización / Monetization** → **Productos / Developer Products** o **Pases / Passes**. El juego enseña siempre el que diga Roblox. Lo que saques de la venta dice «No disponible». El precio según el país (más barato donde el dinero rinde menos, nunca más caro) se activa en **Monetización → Managed Pricing**, cosa por cosa; `tienda.py ver` dice cuáles lo tienen, y el juego le enseña a cada quien el suyo. Con eso activado Roblox también puede probar otros precios por su cuenta, pero sólo en juegos que venden muchísimo.

**Cobrar y entregar** (`src/server/Compras.luau`, prueba `pruebas/robux.luau`): Roblox le pasa un recibo al servidor; se entrega, se guarda la partida con el número del recibo y sólo entonces se le contesta que sí. Si algo falla en medio (se cae el servidor, no se puede guardar, la persona se sale), el recibo sigue abierto y se entrega la próxima vez, sin dar ni cobrar dos veces. Si alguien paga una pieza que consiguió mientras tanto, recibe monedas por lo que gastó. Los pases no traen recibo: se le pregunta a Roblox si son de esa persona, y si no contesta se sigue preguntando (`src/server/Pases.luau`, prueba `pruebas/pases.luau`). Quien compra uno con nivel prestado lo recibe ahí mismo, y otra vez al volver a su partida; quien lo compró en la página del juego estando dentro lo recibe al tocar el botón de comprar, sin salir.

**Ojo**: las compras cobran Robux de verdad también en la beta. En Studio se simulan.

## Publicarlo

**La página.** Su nombre, descripción, icono (512 × 512) y portadas (1920 × 1080) están en `pagina.json` y en la carpeta `imagenes/`. Se ponen de una vez con `python3 herramientas/pagina.py cambiar roblox/cazadores-de-reliquias`, o a mano en [create.roblox.com](https://create.roblox.com/dashboard/creations) → el juego → **Configuraciones / Configurations** → **Lugares / Places** → el lugar de la estrella. Las imágenes están tomadas con el simulador, que imita la luz de Roblox (`pruebas/vistas/portada.luau`): cuando quieras puedes cambiarlas por capturas de verdad.

**Quién entra.** Recién publicado sólo lo ves tú. Se abre por pasos:

1. **Beta cerrada, con amistades.** En Studio, con el juego abierto: **Archivo → Invitar probadores / File → Invite early testers**. Hasta 10 personas de edad parecida, gratis; si no has comprobado tu edad, Roblox te la pide ahí mismo.
2. **Beta abierta.** Otra vez en Studio: **Archivo → Publicar / File → Publish**, **Continuar**, y contesta la pregunta sobre contenido restringido (este juego no tiene: ni sangre realista, ni alcohol, ni apuestas con dinero, ni romance). Quién entra también se cambia en create.roblox.com → el juego → **Publish settings → Manage Audience**.
3. Antes de abrirla, el tamaño del servidor: en la página del lugar → **Acceso / Access** → **Maximum Visitor Count**. Recomendado: 12 a 16 personas (hay nueve jefes y una zona roja para todos).

Lo que cuesta y lo que no, según las reglas de Roblox de diciembre de 2026:

| Quién puede jugar | Qué pide Roblox |
|---|---|
| Personas de 16 años o más, y tus «trusted friends» | **Gratis.** Cuenta con al menos 2 días y comprobar tu edad |
| Todas las edades | Además: verificar la cuenta, verificación en dos pasos, pasar una evaluación (100 partidas de jugadores frecuentes de 16 o más en 60 días), el cuestionario completo de contenido **y** una cuota de 1,000 Robux por juego —la devuelven si mantiene 25 jugadores frecuentes por 60 días— o 2 meses de Roblox Plus/Premium |

Hacer, probar y publicar el juego no necesita ningún pago; esa cuota sólo es para llegar a menores de 16.

**El cuestionario completo.** Para la beta abierta basta la primera pregunta (contenido restringido: **No**). El resto sólo hace falta para llegar a menores de 16: create.roblox.com → el juego → **Publish settings → Content ratings → Get a rating**. Lo contesta la persona dueña de la cuenta; esto es lo que hay en el juego:

| Pregunta | Respuesta | Por qué |
|---|---|---|
| ¿Qué tipo de app es? | Juego | |
| Violencia | Sí. Contra personajes humanos y contra monstruos; mundo de fantasía; estilo animado; reacción no realista; directa (con golpes); «seguido y de lejos» y «a veces y de cerca» | Hay pelea entre jugadores y bandidos con forma de persona, además de momias, golems y dragones. Quien cae se deshace en cubos. Lo de lejos y de cerca es lo que Roblox pide contestar con su cámara normal |
| Sangre, heridas, mutilación | No | |
| Miedo | Elementos que asustan: sí, seguido. Elementos de horror: no | Momias, esqueletos y espectros de fantasía y música de tensión; sin sustos de golpe ni cuerpos lastimados |
| Romance, desnudos, citas | No | |
| Apuestas | No | Los cofres al azar no son apuestas y sólo se pagan con monedas ganadas jugando |
| Groserías | No | |
| Alcohol, tabaco, drogas | No | Las pociones de vida y energía no cuentan (lo dice la guía de Roblox) |
| Humor de baño | No | Los sonidos de victoria son bocinas, animales y risas |
| Compras digitales | Sí, con Robux. ¿Al azar o que mejoren la suerte? No. ¿Premios en dinero real o NFT? No | Ver «Lo que se vende con Robux» |
| ¿La gente se comunica? ¿Se puede bloquear, reportar? ¿Hay moderación? | Sí a las cuatro | Es el chat de Roblox, con sus herramientas |
| ¿Sólo con amistades invitadas? | No, mientras no se activen los servidores privados | |
| Ubicación real, símbolos de odio, terrorismo, delitos reales | No | |
| Preguntas de Roblox: lugar para convivir, dibujo libre, tema polémico, contenido de otros juegos, inteligencia artificial, compartir fotos o videos, contenido que carga sin fin | No a todas | |

Si una actualización cambia alguna respuesta (por ejemplo, vender algo que dé suerte), hay que volver a contestarlo.

## Archivos

| Archivo | Qué hace |
|---|---|
| `src/shared/Config.luau` | Todos los números: vida, enemigos, niveles, zonas, misiones, precios |
| `src/shared/Botin.luau` | Rarezas y porcentajes (los mismos que ve el jugador) |
| `src/shared/Runas.luau` | Las runas de jefe: qué dan y qué tan difícil es que caigan |
| `src/shared/Mascotas.luau`, `src/server/Mascotas.luau` | Las crías de los jefes: qué mejora cada una, cuándo crece y cuánto pega; quién la lleva y a quién le pega |
| `src/client/Mascotas.luau`, `Crias.luau`, `Menu/Mascotas.luau` | Cómo te siguen, se entretienen y atacan; cómo mueve el cuerpo cada una; su álbum en el menú |
| `src/shared/Sitios.luau` | Los lugares a los que se puede ir: jefes, campamentos, altar, forja y coliseo. Los leen el mapa del menú y «Guíame» |
| `src/shared/Rumbo.luau` | Qué te conviene hacer con tu nivel: el texto de la misión y a dónde va la flecha dorada |
| `src/shared/Trabajos.luau` | Los encargos del viejo cazador: cuáles tres te tocan, cuánto piden y cuánto pagan |
| `src/shared/Firme.luau` | Lo que se repite sin parar pasa por aquí: si algo falla con un jugador, un enemigo o un efecto, se anota en la consola (`[Firme]`) y todo lo demás sigue |
| `src/shared/Habilidades.luau` | Los 56 ataques y las debilidades |
| `src/shared/Canciones.luau`, `Partituras.luau` | Las canciones: con cuál suplirlas si no cargan, y en qué segundo da la vuelta cada una y a dónde salta con la furia |
| `src/shared/Imagenes.luau` | Sabe si están puestas las imágenes (cielos, fuego, humo, estampas) y con qué número |
| `src/shared/Iconos.luau` | Los 190 iconos de pixel art de la pantalla y en qué casilla de la lámina está cada uno (si no han cargado, se ve el emoji) |
| `src/server/Mapa.luau`, `Obra.luau` | Construye el mundo; `Obra` son las herramientas (piedras, raíces, cascadas, fuego, humo…) |
| `src/server/EscenarioTemplo.luau`, `EscenarioTumba.luau`, `EscenarioGuerra.luau`, `EscenarioAlba.luau`, `EscenarioFundicion.luau`, `EscenarioNido.luau`, `EscenarioAbismo.luau`, `EscenarioCima.luau`, `EscenarioAtrio.luau`, `Lava.luau` | El escenario de cada jefe y la lava que quema |
| `src/server/Combate.luau`, `Enemigos.luau` | Daño, efectos, enemigos y jefes |
| `src/server/Tacticas.luau`, `src/server/Jefes/` | Cómo pelea cada jefe: qué ataques elige y cuándo pegan |
| `src/server/Cortinas.luau`, `src/client/Cortina.luau` | La cortina de aura: cuándo se cierra y a quién deja pasar; cómo se ve |
| `src/server/Plantillas.luau`, `src/server/Fichas/` | Trae los cuerpos de pixel art de Roblox y sus medidas |
| `src/server/Jugadores.luau`, `Mochila.luau`, `Datos.luau` | Partida de cada jugador, barra y guardado |
| `src/server/Actualiza.luau` | Avisa cuánto falta para que el servidor se reinicie porque salió una versión nueva, y dice cuál es ésta |
| `src/shared/Aldea.luau`, `Afueras.luau` | El plano del refugio y de lo que lo rodea, y dónde están sus vecinos, animales, muñecos, huertas y estelas |
| `src/shared/Relieve.luau`, `RelieveDatos.luau`, `RojaDatos.luau`, `NieveDatos.luau` | Qué tan alto está el piso en cada punto y qué tiene encima; el terreno de la selva, el de la zona roja y el del valle nevado |
| `src/server/EscenarioSelva.luau`, `EscenarioRoja.luau`, `EscenarioNieve.luau`, `ChoquesGigantes.luau`, `ChoquesNieve.luau`, `Terreno.luau`, `Campamentos.luau` | Lo que choca en la selva, en la zona roja y en el valle nevado: piso, puentes, troncos, fortines, las armas gigantes (sus bloques salen de medir la pieza esculpida) y el rincón de cada campamento |
| `src/client/Selva.luau`, `Roja.luau`, `Valle.luau`, `Terreno.luau`, `Mosaicos.luau` | Lo que ahí sólo se ve: orillas, plantas, el agua y la lava que se mueve, el coloso que respira |
| `src/client/Empuje.luau` | Lo que mueve a tu personaje de golpe (embestidas, esquivas, empujones): mide el camino, lo lleva por ahí sin chocar y lo suelta donde cabe |
| `src/client/Despeje.luau` | Lo que se hace casi transparente cuando te tapa (en todo el mapa), y qué bloques delgados no detienen a la cámara; las columnas gruesas sí la detienen y se aclaran si las tiene pegadas. En las salas de los jefes la dejan pasar todas: lo suelto está en `SUELTOS` (y no se dibuja si la cámara se le metió adentro) y los muros en `MUROS` (una pieza nueva de una sala se apunta ahí; un bloque sin vestir, con `Obra.muro`). Lo prueba `pruebas/despeje.luau` |
| `src/client/Gasto.luau` | Cuánto tiempo se lleva cada programa que trabaja en todos los cuadros; el testigo lo apunta cuando el aparato va lento |
| `src/server/EscenarioRefugio.luau`, `Practica.luau` | Las casas, el mercado, las estelas y todo lo que choca en el refugio; los muñecos del patio y su cuenta |
| `src/server/Misiones.luau`, `Llegadas.luau` | Hablar con el viejo cazador, tomar y dejar encargos y cobrarlos; el aviso de quien llega invitado |
| `src/client/Vecinos.luau`, `Charlas.luau` | Los vecinos: sus oficios, cuándo voltean a verte y qué te dicen |
| `src/client/Dialogo.luau`, `Cazador.luau`, `Leccion.luau`, `Relatos.luau` | El cuadro grande donde te hablan; cuándo habla el viejo cazador; la lección de la forja; y todo lo que dicen |
| `src/client/Senal.luau` | El dedo que señala dónde tocar en las misiones que enseñan (la barra, el menú, la forja) |
| `src/client/Invita.luau` | «Invitar amigos» |
| `src/server/Fiesta.luau`, `src/client/Fiesta.luau`, `Menu/Amigos.luau` | La fiesta: quién va con quién y sus invitaciones; la vida de los compañeros y la tarjeta en pantalla; la hoja AMIGOS del mapa |
| `src/shared/Novedades.luau`, `src/client/Novedades.luau` | Lo nuevo de cada actualización y la nota que lo enseña una vez |
| `src/client/Vecindario.luau`, `Practicas.luau` | El piso, el pasto, los animales y lo sembrado; cómo se mecen los muñecos y qué enseña su tablero |
| `src/server/Refugio.luau`, `Cofres.luau`, `Escondidas.luau`, `Viajes.luau` | Forja, altar, tienda, cofres, armas escondidas y viajes a los lugares lejanos |
| `src/shared/Ventas.luau`, `src/server/Compras.luau`, `src/server/Pases.luau` | Lo que se vende con Robux, sus recibos y los exclusivos |
| `src/server/Pruebas.luau` | Lo que hace la pestaña Pruebas (sólo para quien hizo el juego), su partida con todo al máximo y el nivel prestado |
| `src/client/Animaciones.luau`, `Fluidez.luau` | Las poses de pelea y lo que las hace fluidas: resortes por articulación, inclinarse al correr, piernas hacia donde caminas, rodillas que amortiguan. También el gesto con el que cada reliquia remata en el Rework II |
| `src/client/Modelos.luau`, `Visuales.luau` | Armas y cuerpos |
| `src/client/Titere.luau`, `Actores.luau`, `Biblioteca.luau` | Cómo se mueven los enemigos chicos: capturas de movimiento libres (CC0, de Quaternius) y sus coreografías |
| `src/client/Fieras.luau`, `Huesos.luau` | Los que andan en cuatro patas: reposo, trote, galope, sus tres mordidas, el aullido y la embestida, escritos a mano; `Huesos` dobla una pata para que llegue a donde pisa |
| `src/client/Marioneta.luau`, `src/client/Jefes/` | Cómo se mueven los jefes de pixel art |
| `src/client/Estola.luau`, `Sierpe.luau` | La Serpiente Emplumada: la que vive en los hombros y la que crece para atacar |
| `src/client/Poderes/`, `Ataques.luau` | Cómo se ve cada ataque: un archivo por arma o poder, y quién los llama |
| `src/client/Vfx.luau` | Caja de herramientas de los efectos: formas esculpidas que brotan, vuelan y se rompen, estampas de pie o tendidas, cintas de luz, sellos, partículas |
| `src/client/Espiritu.luau` | Los jefes y las armas gigantes que salen con el ataque 4: usan los modelos y movimientos de los jefes de verdad. Al terminar, los jefes se deshacen en pedazos de luz y las armas se rompen en cubos. Máximo tres a la vez en tu pantalla; si su modelo no ha llegado, el ataque se dibuja con estampas |
| `src/client/Estampas.luau` | Lo que comparten las estampas de una familia: golpe, brote, tajo, aura, huella, sello, onda y su figura. Las pinta `modelos/estampas.py` |
| `src/client/Pixel.luau`, `Mar.luau`, `Jade.luau`, `Divino.luau` | Efectos de los jefes: ondas, columnas de luz, rayos y trozos que se rompen; `Mar` es el agua del Leviatán: olas, chorros, géiseres y el remolino; `Jade`, el fuego, los cristales y los espíritus del Dragón; `Divino`, la luz y la sombra del Dios |
| `src/client/Dibujo.luau`, `Cine.luau`, `Escenas.luau`, `Efectos.luau` | Lo básico de dibujo y sonido, cámara, luz de cada lugar, escenas y muertes |
| `src/client/Musica.luau` | Toca las canciones: las mezcla al cambiar de lugar y salta a la parte furiosa sin que se note el corte |
| `src/client/Paisaje.luau` | Viste el mapa con los modelos de pixel art y pone lo que flota en el aire |
| `src/client/Encargos.luau` | La fila de lo que hay que bajar: primero lo de pelear, luego los sonidos, la música y lo que está lejos. No empieza hasta que se abre la portada, para no estorbarle al mundo |
| `src/client/Letra.luau` | El tamaño de las letras. En los ajustes de Roblox cada quien las puede agrandar, y se le suman a todo texto quepa o no: aquí la letra de pixeles se queda como es y las frases crecen hasta donde quepan |
| `src/client/Pieles.luau` | Si la textura de un modelo no llega en 5 segundos, le pone mientras tanto su imagen suelta (`Piel<Tipo>`, agrandada para que no salga borrosa). Roblox tarda horas en preparar cada textura la primera vez que un tipo de aparato la dibuja, así que quien hizo el juego asoma al entrar, enterrada, una pieza de cada modelo que no ha visto. Nunca se piden con `PreloadAsync`: no sabe de paquetes y los da por perdidos |
| `src/client/Lugares.luau` | El escenario cambia cuando el jefe se enfurece |
| `src/client/Rastro.luau` | «Guíame»: busca el camino y pinta las flechas de luz del piso |
| `src/client/Sellos.luau` | La Puerta de los Ocho Sellos y sus estelas: enciende las de cada jefe que has vencido y rueda la piedra (cada quien ve la suya) |
| `src/primero/Portada.client.luau`, `Boceto.luau`, `src/client/Carga.luau` | La pantalla de carga: `Portada` llega antes que todo lo demás y no depende de nada (ahí está la placa «BETA» del título: se quita cuando deje de serlo); `Boceto` es la escena en cuadros grandes que se ve mientras baja el dibujo (la escribe `modelos/boceto.py`); `Carga` cuenta lo que ya llegó, apura el decorado mientras nadie lo ve y tiene lista la pantalla de juego detrás |
| `src/client/Interfaz.luau`, `Piezas.luau` | Pantalla de juego: qué se enseña y dónde; `Piezas` tiene los recuadros, barras, medallones y letras de pixel art con que se arma |
| `src/client/Rivales.luau` | La placa sobre los demás jugadores: nivel, nombre, vida y la flechita de quién le gana a quién |
| `src/client/Idioma.luau`, `Ingles.luau`, `Portugues.luau`, `src/primero/Lengua.luau` | El juego en español, inglés o portugués: quién lo ve en cuál, cómo se traduce un texto al pintarlo y todas las parejas |
| `src/client/Marcador.luau` | El nivel y las victorias en la lista de jugadores de Roblox |
| `src/client/Letreros.luau` | Los letreros de «usar» del mapa: dedo, tecla o botón del mando, y cuánto falta al mantenerlo apretado. Los pone el servidor con `Viajes.letrero`, con el icono que les toca |
| `src/client/Menu/` | El menú: `init` (marco, pestañas, abrir y cerrar), `Kit` (piezas de pixel art), `Vista3D`, `Datos`, `Premio` (el cofre comprado que se abre) y un archivo por pestaña |
| `src/client/Cliente.client.luau` | Controles y apuntado |
| `video/` | Los programas que arman videos para redes con escenas del juego ([cómo se usa](video/LEEME.md)) |
| `modelos/` | El taller: los programas que esculpen y pintan jefes, enemigos, armas, ruinas, cielos, texturas e iconos, y los que componen la música ([cómo se usa](modelos/LEEME.md)) |

## Pruebas sin Studio

```
python roblox/cazadores-de-reliquias/modelos/todo.py                                    # arma los modelos y las imágenes
herramientas/revisar.sh roblox/cazadores-de-reliquias                                  # sintaxis, tipos y textos sin traducir
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias                # lógica con robots
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias --diferido     # igual, con las señales diferidas
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias --vista        # imágenes aproximadas
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias peso peso_jefes balance   # qué tan pesado y qué tan fuerte es cada ataque
python3 herramientas/simulador/medir_jefes.py roblox/cazadores-de-reliquias            # qué tan difícil es cada jefe
python3 herramientas/simulador/medir_destellos.py roblox/cazadores-de-reliquias        # filma una pelea con cada jefe y cuenta los destellos por segundo
python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias           # torneo: si alguna arma o poder le gana a todos
python3 herramientas/simulador/medir_duelos.py roblox/cazadores-de-reliquias 2 nivel=50 categoria=7 nivel2=10 categoria2=2 reliquia2=10 rework2=0   # un nuevo contra un veterano
python3 herramientas/permisos.py                                                       # baja de Roblox la lista de lo que un juego no puede cambiar; el simulador se niega igual
python3 herramientas/construir_lugar.py roblox/cazadores-de-reliquias                  # genera el .rbxlx
```

Y en Roblox de verdad, con la llave guardada en el entorno de Claude (la primera vez añade `--lugar <número del enlace>`):

```bash
python3 herramientas/nube.py publicar roblox/cazadores-de-reliquias   # la guarda sin publicar, la prueba en un servidor real y sólo si pasa la publica; los servidores viejos avisan y se reinician 5 minutos después
python3 herramientas/nube.py regresar roblox/cazadores-de-reliquias   # vuelve a publicar la versión que estaba antes de la última. Lo que alguien haya ganado y ésa no conozca se aparta en su partida (`ajenas`, en Datos) y le vuelve con la siguiente
python3 herramientas/pagina.py ver|cambiar roblox/cazadores-de-reliquias   # nombre, descripción, icono y portadas (pagina.json)
python3 herramientas/tienda.py ver|crear roblox/cazadores-de-reliquias     # lo que se vende con Robux (src/shared/Ventas.luau)
python3 herramientas/nube.py partidas roblox/cazadores-de-reliquias   # errores, cuadros por segundo y memoria de cada partida
python3 herramientas/modelos.py roblox/cazadores-de-reliquias .herramientas/mallas [Tipo …]    # sube modelos propios (.glb) con su imagen agrandada y escribe sus medidas
python3 herramientas/texturas.py roblox/cazadores-de-reliquias .herramientas/baldosas [Slate …]  # sube las texturas del mapa
python3 herramientas/hornear.py roblox/cazadores-de-reliquias        # SIEMPRE después de subir modelos: sin esto, en los celulares salen lisos
python3 herramientas/imagenes.py roblox/cazadores-de-reliquias .herramientas/imagenes [Llama …]  # sube cielos y partículas
python3 herramientas/canciones.py roblox/cazadores-de-reliquias .herramientas/musica/sal [Refugio …]  # sube la música y apunta sus tiempos
```

Con Roblox Studio abierto en una computadora y su servidor MCP prendido (Asistente → … → Gestionar servidores MCP), `herramientas/studio.py` lo maneja desde esa misma computadora: abrir el juego, jugarlo, leer la consola y tomar fotos (`python studio.py lista` enseña todo lo que puede hacer).

`pruebas/nube/` comprueba ahí que el servidor arranca sin un solo error ni aviso, que el mapa se construye completo, que la luz es la pensada, que llegan todos los cuerpos, cofres y texturas de pixel art, que la música propia carga, que la pantalla de carga va adentro con sus dibujos, que todo lo que se vende con Robux existe en Roblox, que desde el refugio se llega caminando a cada lugar del mapa, que cuerpos de verdad pueden embestir por las ruinas sin tropezarse, y que en el valle nevado se camina hasta cada campamento y cada cofre, sin poder salirse por los riscos ni quedar atrapado. (En la nube no se pueden cargar los programas del juego: donde una prueba dice `--[[incluye src/…]]`, `nube.py` copia ahí ese programa.)

### A prueba de trampas y de fallas

- **Trampas**: el servidor no le cree nada al aparato de nadie. Revisa cada petición (que sea lo que dice ser, que no traiga números imposibles, que esté en el lugar correcto, que alcance el dinero y que no venga antes de tiempo). Quien ponga su cuerpo en una posición imposible, para que nadie le pegue, cae y reaparece en el refugio. Lo prueba `pruebas/trampas.luau`: miles de peticiones mal hechas, compras desde lejos y ráfagas de ataques.
- **Pegar sin estar ahí**: un golpe sólo cuenta si llevas medio segundo cerca de donde pegas; aparecer junto a alguien, golpear y regresar no sirve. Tampoco se cobra el premio de un jefe sin pelear de verdad, ni dos veces a la misma víctima. Lo prueba `pruebas/huecos.luau`, junto con las campanas del Dragón y los dedos y el gatillo que se estorbaban.
- **Puntería**: a quien corre derecho a 30 studs le atinan la flecha, la brasa y la piedra; a quien esquiva, no. Lo grande que vuela (bola de fuego, media luna, orbe, dragón) revienta si pasa junto a alguien, no sólo si le da con el centro. Lo prueba `pruebas/punteria.luau`.
- **Conexión lenta**: cada quien ve los golpes un instante tarde, y lo que hace llega otro instante tarde al servidor. Por eso a cada jugador se le revisa cuando ya llegó lo que hizo al verlo: si en tu pantalla ya te habías salido del círculo, te salvaste, sea de un jefe o de un enemigo chico. Lo prueban `pruebas/guardian.luau` y `pruebas/chicos.luau`. Con `--dato ping=0.15` cualquier prueba corre como por internet: los mensajes tardan y cada pantalla ve a los demás donde estaban hace un momento.
- **Internet lento**: `M.internet` hace que en el simulador cada dibujo, textura, pieza y sonido tarde lo que se le diga, y las fotos enseñan sólo lo que ya bajó. Así se repite lo que se ve al entrar por primera vez en un aparato. Lo prueba `pruebas/carga.luau`.
- **Letras agrandadas**: con `--dato letra=4` cualquier prueba o foto corre como en el aparato de quien agrandó las letras en Roblox. `pruebas/menu.luau` revisa, en seis tamaños de pantalla y tres de letra, que ningún texto salga cortado.
- **Compras**: nada se cobra dos veces por un toque de más, ni se cobra por algo que no cambia nada. Lo prueba `pruebas/compras.luau`.
- **Fallas**: si algo se descompone con un jugador, un enemigo, un proyectil o un efecto, los demás siguen como si nada (`src/shared/Firme.luau`). Lo prueba `pruebas/firme.luau`, que los rompe a propósito.
- **Pantallas atoradas**: `pruebas/mono.luau` es un robot que hace lo que sea: toca botones al azar, golpea, viaja, cae, compra, gira el aparato, se sale y vuelve a entrar, solo o con otros. A cada rato se calma y se revisa que siga viendo la pantalla, que la cámara haya regresado, que pueda caminar y golpear. Con `--dato semilla=7 --dato minutos=20 --dato gente=3` corre otra partida distinta y más larga.
- **Horas prendido**: `pruebas/aguante.luau` repite lo mismo muchas veces, con gente que entra y sale, y cuenta lo que queda vivo: un servidor viejo no debe juntar basura.

El simulador es una imitación: no sustituye probar en Studio y en un celular (aspecto real, sonido, sensación, red, guardado real, compras con Robux y rendimiento).

Música: propia, tocada con FluidSynth y los sonidos de FluidR3 GM (los dos con licencia MIT). Sonidos, y las canciones que suplen a una que no haya cargado: subidos por las cuentas oficiales de Roblox, APM Music y Pro Sound Effects, gratuitos dentro de Roblox.
