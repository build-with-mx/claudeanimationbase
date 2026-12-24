# JefeAlba — Alba, la Espada Viviente

Espada legendaria que cobró vida; quien la venza se la queda. Flota con la punta hacia abajo. Fase 1: 25 studs de alto (200 cubitos) y 25 de ancho con las alas. Fase 2: 35 studs de alto (el yelmo queda arriba del pomo) y unos 34 de ancho con las alas de espadas.

Archivos: `alba.py` (modelo), `fotos_alba.py` (fotos), `sal/JefeAlba.glb`, `sal/JefeAlba.json`, `sal/JefeAlba_color.png`.
Peso: **20,466 triángulos, 71 mallas** (contando las `_luz`), textura 1024×512. La pieza más pesada es `Espada` (2,894 triángulos).

Materiales: marfil (hoja), oro (guarda, alas, pomo), cuero azul noche (puño, esmalte del canal, tela de la capa), roca gris, acero viejo + óxido (cadenas y espadas vencidas), acero espectral azul lila (armadura del caballero). Luces: rosa `#FF8FA3` (runas, iris, capa) y naranja claro `#FFC27A` (filos, espadas encendidas, orla de la capa). La pupila lleva un punto blanco.

## a) Piezas

Medidas en studs. «Fase 1» = se suelta al pasar a la fase 2. «Fase 2» = sólo aparece en la fase 2.

| Pieza | Padre | Articulación | Qué es | Cómo se mueve |
|---|---|---|---|---|
| `Espada` | — (raíz) | 0, 12.5, 0 | Hoja, guarda con el hueco del ojo, puño y pomo. Una pieza rígida. | Flota, se inclina, gira entera. Todo lo demás la sigue. |
| `Filo` | Espada | 0, 12.5, 0 | **Fase 2.** Línea de luz en los dos filos, lenguas de luz que suben y las grietas de la hoja encendidas. | No se mueve sola; se enciende (aparece de la punta hacia la guarda). |
| `Iris` | Espada | 0, 17.5, −1.44 | Disco rosa con centro naranja. | Se desliza ±0.45 en X y ±0.3 en Y para seguir al jugador. |
| `Pupila` | Iris | 0, 17.5, −1.56 | Pupila rasgada con brillo blanco. | ±0.2 extra sobre el iris; se estira (escala Y) al atacar. |
| `Parpado1`, `Parpado2`, `Parpado3` | Espada | 0, 19.25, ≈−1.8 | Tres láminas de oro en V. | Bajan una tras otra: cerrado = −2.25, −1.5 y −0.75 en Y. |
| `ParpadoBajo` | Espada | 0, 16, −1.81 | Lámina de abajo. | Sube +0.25 al cerrar. |
| `Rayos` | Espada | 0, 24.125, 0 | Rayos del sol del pomo. | Giran sobre Z (20°/s en reposo, rápido al atacar). |
| `AlaD`, `AlaI` | Espada | ±4.25, 18.75, 0 | Hombro de oro del ala. | Giran sobre Z: aleteo ±6°, hasta +24° levantadas. |
| `Pluma1…8` `D`/`I` | su Ala | en su raíz | Ocho plumas en abanico por lado. | Cada una ±3–8° sobre Z, con retraso de la 1 a la 8. |
| `Cadena1D → 2D → 3D` | AlaD (en cadena) | 4.5, 17.6 / 15.9 / 14.1, −0.1 | **Fase 1.** Cadena rota de 3 tramos, de acero oxidado. | Péndulo: cada tramo ±8–15° con retraso. Contragirar el primero cuando el ala aletea para que cuelgue derecha. |
| `Cadena1I → 2I` | AlaI | −4.5, 17.6 / 15.9, −0.1 | **Fase 1.** La otra cadena, más corta (2 tramos). | Igual. |
| `Roca` | Espada | 0, 3, 0 | **Fase 1.** Pedazo del pedestal clavado en la punta: losas rotas, greca muerta, grietas rosas, grillete con cadena. | Rígida. En el cambio de fase se desprende y cae. |
| `Vencida1…6` | — (sueltas) | en su guarda | Las seis espadas de los vencidos: 1 Mandoble, 2 Cimitarra, 3 Estoque, 4 Flamígera, 5 Hoz, 6 Rota (su punta flota aparte). Unos 11 studs cada una. | Las mueve el código: órbita, lluvia, alas. |
| `Brillo1…6` | su Vencida | igual | **Fase 2.** La hoja de cada espada vencida, encendida. | Sigue a su espada. |
| `Yelmo` | Espada | 0, 27, 0 | **Fase 2.** Yelmo alado: ojos rasgados de luz, ceja y cresta de oro, alitas. Hueco. | Mira al jugador (±25° en Y, ±15° en X), flota ±0.3 con retraso. |
| `HombreraD`, `HombreraI` | Espada | ±6.5, 25.75, 0 | **Fase 2.** Tres láminas con orilla de oro, aleta del cuello, medallón, púa. | Suben y bajan ±0.4 con retraso; giran ±14° en Z al golpear. |
| `GuanteD`, `GuanteI` | Espada | ±0.25, 21.1 / 22.6, 0 | **Fase 2.** Dos guanteletes cerrados sobre el puño, uno encima del otro. | Rígidos con la espada; ±5° en Z al apretar. |
| `Capa1 → Capa2 → Capa3` | Espada (en cadena) | 0, 25.5 / 18 / 10.5, 2.1 | **Fase 2.** Capa en cuadros de 1.25 studs: luz rosa y azul noche, orla naranja, rombo naranja en la espalda. Abajo se deshace en cuadros sueltos. | Cada tramo gira sobre X (0 a −35°) con retraso: ondea hacia atrás. |

Órbita en reposo (el archivo guarda un instante): radio 12 studs, guarda a 11–12 studs del piso, puntas abajo. Ángulos 30°, 298°, 135°, 200°, 85°, 222° (0° = al frente). En el juego conviene repartirlas parejo cada 60° y girar 25°/s.

## b) Poses de las fotos

Todas salen de `fotos_alba.py`. `pos` en studs, `rot` en grados (x, y, z).

- **`JefeAlba_vistas.png`** (fase 1, 4 lados sin perspectiva): `reposo()` = `Parpado1 pos [0, −0.75, 0]` (párpado a medias). Sin las piezas de fase 2. La luz gira con la cámara.
- **`JefeAlba_frente.png`** (1400×1300): la misma pose. Cámara `[-20, 8.5, -56]` mirando a `[0.4, 13.4, 0]`, fov 28.
- **`JefeAlba_fase2.png`**: `fase2()`:
  - `Roca` y `Cadena*` ocultas. `Parpado1 [0, 0.25, 0]`, `ParpadoBajo [0, −0.12, 0]` (ojo de par en par). `AlaD rot [0, 0, 8]`, `AlaI [0, 0, −8]`. `Rayos rot [0, 0, 22]`.
  - Alas de espadas: abanico con centro en (0, 23.25) studs, 2.9–3.4 studs detrás del eje. Guardas a 7.75, 8 y 7.5 studs del centro, a 40°, 62° y 84° de la vertical, puntas hacia afuera. Derecha: Vencida1, 5, 6. Izquierda: Vencida4, 2, 3.
  - En pose: `Vencida1 pos [−1.02, 16.94, 13.5] rot [−14, −14.4, 136.8]`; `Vencida5 [−4.94, 14.88, 3.88] / [−45.3, −24.1, 122.2]`; `Vencida6 [15.46, 12.78, −5.5] / [34.4, 6.9, 102.2]`; `Vencida4 [−0.86, 18.44, −8.12] / [−10.6, 10.7, −136]`; `Vencida2 [3.56, 16.13, 8.5] / [−41, 20.5, −119.7]`; `Vencida3 [−15.96, 12.16, −5.12] / [34.4, −6.9, −102.2]`.
  - Además: `Yelmo rot [4, −6, 0]`, `Capa2 rot [−5, 0, 0]`, `Capa3 rot [−7, 0, 0]`. Cámara `[-22, 12, -73]` → `[0, 17.8, 0]`, fov 28, fondo `#141722`.
- **`JefeAlba_ataque.png`** («Juicio del alba», fase 2):
  - `Espada pos [0, −3.3, 0] rot [−7, 0, 5]` (clavada 3.3 studs e inclinada). `AlaD rot [0, 0, 24]`, `AlaI [0, 0, −24]`. `Yelmo pos [0, 0.9, 0.3] rot [13, 0, −3]`. `HombreraD pos [0.5, 1.3, 0] rot [0, 0, 14]`, `HombreraI pos [−0.5, 1, 0] rot [0, 0, −12]`. `Capa1 rot [−30, 0, 0]`, `Capa2 [−24, 0, 4]`, `Capa3 [−20, 0, −5]`. `Rayos rot [0, 0, 45]`. `Pupila pos [0, −0.12, 0]`.
  - Clavadas (guarda a 6.4–7.1 studs del piso): Vencida1, 4 y 5. En el aire a 17, 21 y 13 studs: Vencida2, 3 y 6, cada una sobre su marca.
  - Cámara `[-25.5, 7, -74]` → `[0.5, 14.2, 0]`, fov 40, fondo `#07080C`.
- Ojo cerrado (probado en un acercamiento, no es foto de entrega): `Parpado1 [0, −2.25, 0]`, `Parpado2 [0, −1.5, 0]`, `Parpado3 [0, −0.75, 0]`, `ParpadoBajo [0, 0.25, 0]`. Queda una rendija rosa muy delgada abajo: es la señal de «no me pegues».

## c) Coreografía

Efectos siempre cuadrados y en rosa → naranja → blanco cálido. Nada redondo.

**Reposo** (ciclo de 3.2 s). Flota ±0.6 studs. Alas ±6°; las plumas la siguen con 0.05 s de retraso cada una. Rayos giran 20°/s. El iris sigue al jugador más cercano. Las seis espadas orbitan a 25°/s y suben y bajan ±0.5 a destiempo. Cadenas ±8°. Parpadea cada 4–6 s (0.12 s cerrar, 0.2 s abrir).

**El ojo se cierra** (lo que la hace distinta). Cada 9–11 s cierra el ojo 2.5 s: bajan las tres láminas con tres «clac» (0.1 s cada una) y las runas del canal se apagan. Con el ojo cerrado no recibe daño y **contraataca** si le pegan (ataque 4).

**Moverse**. Se inclina 12° hacia donde va y se desliza a 14 studs/s; las alas se echan atrás 15°, las cadenas y la capa se retrasan. Nunca toca el piso. Las espadas la siguen con 0.3 s de retraso.

**Alerta** (1.4 s). El ojo se abre de golpe (párpados a 0 en 0.1 s), la pupila se estrecha, las alas se abren +20°, los rayos dan media vuelta rápida, las seis espadas giran la punta hacia el jugador. Un cuadro de luz rosa de 20 studs se enciende en el piso bajo ella y se apaga.

### Fase 1

1. **Picada.** Sube 14 studs y se pone sobre el jugador (0.5 s).
   - Aviso 1.0 s: cuadro rosa de 12×12 studs en el piso con otro cuadro girado 45° dentro, que se cierra hacia el centro.
   - Golpe: cae en 0.18 s y se clava (la roca pega primero).
   - Efecto: columna de luz, 3 cuadros concéntricos que se abren hasta 18 studs, cubos de losa que saltan.
   - Alcance: daño fuerte dentro del cuadro; la onda (daño menor) llega a 18 studs.
   - Esquiva: salir del cuadro y saltar la onda. Se queda clavada 1.6 s con el ojo abierto: es el momento de pegarle.
2. **Trompo.** Se acuesta (hoja horizontal a 3 studs del piso) y gira 2.2 s avanzando a 22 studs/s hacia el jugador.
   - Aviso 0.9 s: se inclina despacio; en el piso, un marco cuadrado de 26 studs de lado y tres flechas cuadradas en su ruta.
   - Golpe: 3 vueltas por segundo; empuja.
   - Efecto: estela de cuadros naranjas en la punta, chispas donde la roca raspa el piso.
   - Alcance: 13 studs alrededor del eje.
   - Esquiva: correr de lado a su ruta o saltar la hoja cuando pasa. Al terminar se tambalea 1.2 s.
3. **Lluvia de espadas.** Las seis suben 30 studs y desaparecen en un cuadro de luz.
   - Aviso 1.1 s: seis cuadros rosas de 5.5 studs con un cuadro girado dentro; 3 bajo jugadores y 3 al azar cerca.
   - Golpe: caen una cada 0.15 s.
   - Efecto: raya de luz naranja vertical, cuadro que estalla (5 studs) y chispas cuadradas.
   - Alcance: 2.75 studs alrededor de cada marca.
   - Esquiva: salir de los cuadros. Se quedan clavadas 3 s (estorban y sirven de escudo contra la ola) y regresan a la órbita.
4. **Contragolpe** (sólo con el ojo cerrado, si la golpean).
   - Aviso 0.6 s: destello blanco en el ojo y marco cuadrado de 20 studs de lado en el piso.
   - Golpe: se abre el ojo y da un giro completo en 0.25 s.
   - Efecto: anillo cuadrado de luz rosa que sale a 10 studs.
   - Alcance: 10 studs.
   - Esquiva: no pegarle con el ojo cerrado; si ya pasó, salto hacia atrás.
5. **Ola de luz** (va como cuarto ataque normal; el contragolpe es castigo). Levanta la punta hacia atrás y da un tajo vertical.
   - Aviso 0.8 s: franja rosa de 6 studs de ancho y 60 de largo hacia el jugador; los cuadros se encienden de ella hacia afuera.
   - Golpe: muro de cuadros de luz de 8 studs de alto que viaja a 70 studs/s.
   - Efecto: losas que se levantan al pasar y caen.
   - Alcance: 60 studs en línea.
   - Esquiva: paso de lado, o esconderse tras una espada clavada.

### Cambio de fase (a media vida, 3.2 s, no recibe daño)

1. 0.0 s: tiembla; las grietas rosas de la roca se encienden; el ojo se cierra.
2. 0.6 s: sube 6 studs. `Roca` y `Cadena*` se sueltan, caen y se deshacen en cubos (2 s).
3. 1.0 s: `Filo` se enciende de la punta a la guarda; cambia la luz dominante de rosa a naranja.
4. 1.4 s: las seis espadas dejan la órbita, se encienden (`Brillo`) y se abren detrás, tres por lado.
5. 1.6–2.6 s: el caballero aparece pieza por pieza, cada una armada con cuadros de luz que se juntan: `GuanteD`, `GuanteI`, `HombreraD`, `HombreraI`, `Yelmo`; la capa se teje renglón por renglón de arriba hacia abajo.
6. 2.8 s: el ojo se abre de par en par, los ojos del yelmo se encienden, onda cuadrada que empuja 20 studs sin daño.

### Fase 2 (conserva Picada, Trompo y Ola; la Ola sale en abanico de tres)

6. **Juicio del alba** (la foto de ataque). El caballero la levanta con los dos guanteletes y sube 20 studs.
   - Aviso 1.3 s: cuadro de 16×16 studs bajo el jugador y seis marcas de 5.5 studs alrededor.
   - Golpe: la clava; las seis espadas caen en dos tandas de tres (0.4 s entre tandas).
   - Efecto: columna de luz, dos ondas cuadradas seguidas hasta 23 studs, grietas de luz en escalera por las juntas del piso en 8 direcciones (queman 2 s), cuadros de luz que suben, losas rotas.
   - Alcance: 8 studs de daño fuerte, ondas a 23, grietas a 16.
   - Esquiva: salir del cuadro, dos saltos para las ondas, no pisar las grietas ni las marcas. Queda clavada 2 s.
7. **Alas de espadas.** Las seis espadas, abiertas detrás, se disparan una por una como flechas.
   - Aviso 0.7 s por espada: línea rosa de 1.5 × 70 studs en el piso; la espada que va a salir parpadea en blanco.
   - Golpe: seis disparos en 1.8 s que barren en abanico de un lado al otro.
   - Efecto: raya de luz naranja, cuadros que saltan donde se clava.
   - Alcance: 70 studs en línea.
   - Esquiva: caminar de lado siempre al mismo rumbo, o pasar entre dos líneas. Mientras vuelven (2 s) no tiene alas: no puede contraatacar.

**Muerte** (4 s). El caballero se deshace en cuadros de arriba hacia abajo; el yelmo cae y rueda. Las seis espadas se apagan y caen clavadas en círculo. Los filos se apagan, las alas se pliegan, los tres párpados bajan despacio. Alba baja y se clava en el centro. Cuando el jugador se acerca, el párpado se abre un instante: lo acepta.

## d) Arena

«El Pedestal del Alba»: la cima de una torre rota al amanecer. Plataforma cuadrada de unos 120 studs de losas claras, con el hueco del pedestal al centro (de ahí salió la roca que trae clavada) y cuatro argollas con cadenas rotas en las esquinas. Alrededor, hincadas en el piso como en un cementerio, decenas de espadas oxidadas de quienes lo intentaron; algunas son columnas para cubrirse de la ola de luz. Sin techo: cielo rosa y naranja, sol bajo detrás de Alba para que su silueta se recorte, y niebla dorada al borde. En la fase 2 el sol termina de salir y las losas marcan los cuadros de la capa.

## e) Punto débil y qué la hace distinta

- **Punto débil: el ojo de la guarda**, y sólo cuando está abierto. Cerrado, devuelve el golpe. El jugador aprende a leer los párpados, no una barra.
- Momentos de castigo claros: cuando queda clavada (Picada, Juicio) y cuando las espadas no han vuelto.
- No es un cuerpo con manos: es un arma. Pelea con todo su cuerpo (cae, gira, corta) y con las seis espadas que la rodean.
- La fase 2 no la rompe: la completa. Aparece quien la empuña, hecho de armadura vacía, y las espadas vencidas pasan de trofeos a alas.
- Es el único jefe que es también la recompensa.

## Notas técnicas

- `fotos.vistas()` deja el contraluz fijo en el mundo y la vista de atrás salía quemada. No toqué `fotos.py`: `fotos_alba.py` trae su propia hoja (`mis_vistas`) con la luz girando con la cámara.
- Las espadas vencidas se dibujan en una rejilla 1.25 veces más gruesa que el cubito (los pixeles no son todos iguales). Con 1.0 se veían como palillos y con 1.5 tapaban a Alba.
- Las piezas de fase 2 llevan `fase=2` en el `.json`; `Roca` y `Cadena*`, `fase=1`. Las `Vencida*` llevan `espada="<nombre>"`.
- La formación de alas, la órbita y la lluvia son poses que pone el código; el modelo sólo guarda la órbita en reposo. `fotos_alba.lleva(k, lugar, giro)` calcula la pose de una espada vencida a partir de un lugar y un giro absolutos.
