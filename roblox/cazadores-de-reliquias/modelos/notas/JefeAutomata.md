# JefeAutomata — El Autómata en Ruinas

Robot colosal de una civilización perdida: caldera barrigona de bronce con cardenillo, yugo y martillo de piedra tallada, cabeza de dintel con UN ojo ámbar, y el brazo izquierdo arrancado. Luz propia: ámbar `#FFB629` (núcleo `#FFE9A6`), cables celestes tenues `#7FE3FF`; en la fase 2 aparece el rojo `#FF3A1E`.

- Archivos: `automata.py` (modelo, corre sin argumentos), `fotos_automata.py` (`vistas | frente | fase2 | ataque | todo`; `hoja`, `hoja2` y `cara` son hojas de trabajo), `sal/JefeAutomata.glb/.json/_color.png`.
- Fotos: `sal/JefeAutomata_vistas.png`, `sal/JefeAutomata_frente.png`, `sal/JefeAutomata_fase2.png`, `sal/JefeAutomata_ataque.png`.
- Presupuesto: **74 mallas** (de 90), **42,140 triángulos** (de 55,000; la pieza mayor es `Torso` con 8,334), una textura de 1024×1024 usada al 72 %.
- Medidas (8 cubitos = 1 stud): techo de la cabeza 22.6 studs (23.3 con el nido), chimeneas 22.3, punta de la antena 24.6 (el encargo pedía 21: quedó más alto, ver «Lo que no quedó»); ancho en fase 1 de −13 a +16.3 studs. El frente mira a −Z.
- Fase 1 = todo menos lo que empieza con `Chatarra`, `Garra`, `Arco`, `OjoRojo`, `Sobrecarga`, `Llamarada` (llevan `fase=2` en el .json) y sin `Eslabon` (lleva `clonar=true`: el juego lo repite para la cadena). `PlacaSuelta` lleva `fase=1`: se cae al cambiar de fase.

## (a) Piezas

Articulación en studs. Giros en grados (x, y, z) como en la pose de las fotos.

| Pieza | Padre | Articulación | Qué es | Cómo se mueve |
|---|---|---|---|---|
| `Cadera` | — | 0, 6, 0 | Bloque de piedra con tapas de bronce y delantal con el símbolo ámbar | Raíz. Sube y baja ±0.15 al respirar |
| `PiernaD/I` | Cadera | ±4, 5.5, −0.25 | Columna de templo: fuste con estrías y capitel (la izquierda es espejo) | Paso: giro x ±10 |
| `PieD/I` | Pierna | ±4, 1.6, −0.25 | Basa de dos gradas con puntera de bronce | Se queda plano: giro x contrario al de la pierna |
| `EngraneCintura` | Cadera | 0, 7.25, 0 | Corona dentada de 13 studs acostada entre cadera y caldera | Gira en **Y**; es por donde tuerce el torso |
| `Torso` | Cadera | 0, 7.5, 0 | Caldera de anillos remachados, hogar de hierro, yugo de piedra roto por la izquierda, colector y rejilla ámbar en la espalda, placas arrancadas, musgo y lianas | Tuerce en y ±20, se inclina en x −10…+6 |
| `EngranePecho` | Torso | 0, 12, −8 | Aro dentado de latón alrededor de la boca del horno (la cerradura) | Gira en **Z**: 12°/s en reposo, rápido en fase 2 |
| `PuertaD/I` | Torso | ±2.6, 12, −8 | Media reja redonda de hierro (espejo) | Bisagra en y: cerradas 0; abiertas ∓118 |
| `Fogon` | Torso | 0, 12, −6.9 | El corazón: núcleo de luz ámbar con centro blanco | Late (escala 1→1.12, «lub‑dub» cada 1.6 s); en fase 2 sale 0.25 hacia el frente y crece a 1.3 |
| `PlacaSuelta` (fase 1) | Torso | 5, 12.5, −6.5 | Placa de la panza que cuelga chueca de un remache | Se mece en z ±4; se cae al cambio de fase |
| `EngraneEspalda` | Torso | −2.75, 11.5, 7.25 | Volante calado de 8 studs en la espalda | Gira en **Z** |
| `ChimeneaA/B/C` | Torso | (6 / 3.5 / 8.5), 15.75, 5.7 | Dos chimeneas de boca ancha y una rota y chueca | Tiemblan (giro ±2) al soltar vapor |
| `Cabeza` | Torso | 0, 17.5, −2.75 | Cráneo de bronce, visera oscura, ceja de piedra con clave de rombo ámbar, orejera derecha con luz, la izquierda rota, gorro, nido con gema celeste, lianas sobre el lado izquierdo | Gira en y ±25, cabecea en x ±8 |
| `Mandibula` | Cabeza | 0, 17.6, −3.25 | Quijada salida con dos colmillos de piedra que montan sobre el labio | Abre en x 0…**9** (más choca con el hogar) |
| `Ojo` | Cabeza | 0, 19.6, −6.5 | Carro de bronce + tubo de latón + lente cuadrado ámbar con pupila | **Se desliza** por la visera: pos x ±1.25; así mira y apunta |
| `OjoRojo` (fase 2) | Ojo | 0, 19.6, −8.4 | Lente rojo con centro blanco que tapa al ámbar | Aparece en la fase 2 |
| `AntenaD`, `AntenaI` | Cabeza | 4.25, 22.25, −3.75 / −4.5, 22.25, −2 | Antena doblada con bolita; la izquierda rota con un cable y chispa celeste | Vibran (giro ±6) con cada pisada |
| `BrazoD` | Torso | 8.5, 16.75, 0 | Hombro: tambor de bronce bajo un bloque de piedra con símbolo ámbar y esquineros; lianas | Hombro: x −20…+110 (adelante), z 0…+25 (afuera) |
| `EngraneHombroD` | BrazoD | 15.6, 16.75, 0 | Engrane calado de 6.5 studs por fuera del hombro | Gira en **X** |
| `AntebrazoD` | BrazoD | 11.75, 12, 0 | Codo de tambor y cilindro gordo con dos pistones chicos | Codo: x 0…+60 |
| `EngraneCodoD` | AntebrazoD | 14.6, 12, 0 | Engrane chico del codo | Gira en **X** |
| `PistonD` | AntebrazoD | 11.75, 7, 0 | Vástago de hierro | Sale: pos y 0…−3.2 |
| `PunoD` | PistonD | 11.75, 5.9, 0 | Martillo: cabeza de piedra entre dos caras de bronce con el símbolo grande | Sale disparado (se suelta del vástago y vuela) |
| `Eslabon` (clonar) | PistonD | 11.75, 7.5, 0 | Un eslabón de hierro oxidado | El juego lo repite cada 2.25 studs (escala 1.45, alternando 90°) entre el vástago y el puño |
| `MunonI` | Torso | −7.25, 16.75, 0 | Medio tambor roto, eje pelón, dos vigas, resorte con gancho, cables celestes, lianas | Hombro del brazo que falta: giro x ±15 (tic nervioso) |
| `EngraneMunon` | MunonI | −10, 16.75, 0 | Engrane que quedó en el eje | Gira en **X**, a tirones |
| `Arbol` | Torso | −6.6, 18.25, 0.6 | Arbolito con raíces sobre el yugo roto | Se mece (giro z ±3) |
| `Sobrecarga` (fase 2) | Torso | 0, 7.5, 0 | Costuras de la caldera al rojo (luz roja y ámbar pegada a la piel) | Aparece; parpadea |
| `LlamaradaHorno` (fase 2) | Torso | 0, 12, −8.6 | Lenguas de fuego que salen de la boca abierta | Escala en y 0.8↔1.2 |
| `LlamaradaChimeneas` (fase 2) | Torso | 5, 22, 5.75 | Lumbre en gradas sobre las dos chimeneas buenas | Escala en y 0.7↔1.3 |
| `ChatarraHombro` (fase 2) | MunonI | −12.25, 19.25, 0 | Hombrera: bloque de piedra con el símbolo encendido | Flota y cabecea sobre el hombro |
| `ChatarraBrazo` (fase 2) | MunonI | −13.5, 18.5, 0 | Tambor de columna ensartado en una viga, con placa y dado de latón | Hombro del brazo nuevo (libre) |
| `ChatarraEngrane` (fase 2) | ChatarraBrazo | −13.5, 12, 0 | Engrane del codo | Gira en **Z** |
| `ChatarraAntebrazo` (fase 2) | ChatarraBrazo | −13.5, 12, 0 | Tubo de caldera entre dos vigas, con un sillar que trae una luz | Codo |
| `GarraPalma` (fase 2) | ChatarraAntebrazo | −13.5, 5.5, 0 | Bloque de bronce con la **boca del cañón** (cuadro ámbar) hacia abajo | Muñeca |
| `GarraDedo1/2/3` (fase 2) | GarraPalma | radio 1.9 alrededor de la palma, y = 4.1 | Tres dedos de garra iguales (un solo lienzo girado 0/120/240) | Abren hacia afuera 0…35 (ver poses) |
| `ChatarraCubo1/2/3`, `ChatarraPlaca1/2` (fase 2) | brazo / antebrazo | — | Cubos de piedra y placas sueltas | Giran en órbita lenta; también sirven de escombro |
| `Arco1…6` (fase 2) | MunonI / brazo / antebrazo / palma | — | Rayos en zigzag de cubos de luz ámbar (dos lienzos repetidos) | Parpadean: mostrar 2–3 a la vez, cambiar cada 0.08 s |

Luces por pieza (no pasan de 2 colores): `Cabeza` ámbar + celeste, `Sobrecarga` rojo + ámbar, `Fogon`, `Ojo`, `GarraPalma` y las llamaradas ámbar + ámbar claro.

## (b) Poses de las fotos

Las hace `fotos_automata.py`; posiciones en studs, giros (x, y, z) en grados, orden YXZ.

- **`_vistas` y `_frente` (fase 1)** — `REPOSO`: `Ojo` pos (−0.5, 0, 0); `Mandibula` rot (4, 0, 0); `Cabeza` rot (0, 6, 0). Sin las piezas de fase 2. Vistas: giros 0, −35, 90 y 180, sin perspectiva. Frente: cámara (25, 9.5, −60) → mira (2.2, 11.6, 0), fov 27.
- **`_fase2`** — `fase2()`: `Torso` (−4, 0, 0); `PuertaD` (0, −118, 0), `PuertaI` (0, 118, 0); `Mandibula` (9, 0, 0); `Fogon` pos (0, 0, −0.25); `Cabeza` (−5, 8, 0); `Ojo` pos (−0.6, 0, 0); `BrazoD` (16, 0, 5); `AntebrazoD` (14, 0, 0); `ChatarraHombro` pos (−0.6, 0.8, −0.3) rot (0, 12, −8); `ChatarraBrazo` (22.8, −15.5, −77.9); `ChatarraAntebrazo` (39.6, 146.4, 89.8) (= brazo hacia (−0.85, −0.2, −0.3) y antebrazo hacia (−0.12, 0.95, −0.3): la garra en alto); `GarraDedo1` (26, 0, 0), `GarraDedo2` (−13, 0, −22.5), `GarraDedo3` (−13, 0, 22.5); engranes: `EngranePecho` z 15, `EngraneCintura` y 11, `EngraneEspalda` z 50, `EngraneHombroD` x 41, `EngraneMunon` x 66, `ChatarraEngrane` z 31; `ChatarraCubo1` (20, 40, 0), `ChatarraCubo3` (0, 30, 30), `ChatarraPlaca1` (0, 25, 0). Sin `Eslabon` ni `PlacaSuelta`. Cámara (−20, 8.5, −74) → (−3.3, 13.7, 0), fov 34. Las chispas sueltas son sólo de la foto.
- **`_ataque`** (puño de pistón, fase 2) — igual que la anterior salvo: `Torso` (−9, 16, 0); `Cabeza` (−8, −12, 0); `Ojo` pos (0.9, 0, 0); `BrazoD` (66, −6, 0); `AntebrazoD` (10, 0, 0); `PistonD` pos (0, −3.2, 0); `PunoD` oculto y dibujado aparte en (13.5, 4.5, −33) con rot (48, 8, 0); `PiernaD` (−6, 0, 0); `ChatarraBrazo` (−17.4, 6.5, −80.7); `ChatarraAntebrazo` (25.6, 29.5, −68.2); dedos abiertos 34; engranes 20° más adelante. Cadena: 6 `Eslabon` a escala 1.45 desde la punta del vástago (8.6, 9.9, −18) hasta el lomo del puño (13.2, 6.6, −30.5). Cámara (49, 8, −60) → (9.2, 8.6, −20), fov 40. Efectos de la foto: tres cuadros concéntricos + dos anillos grandes ámbar, columna de luz, chispas, cubos de escombro y vapor.

## (c) Coreografía

Tiempos en segundos. «Aviso» = lo que se pinta en el piso antes del golpe, siempre con cuadros y rectángulos ámbar.

**Reposo (ciclo de 2.4 s).** `Cadera` sube y baja ±0.15; `Torso` cabecea ±1.5°. `Fogon` late cada 1.6 s (dos pulsos pegados). `EngranePecho` 12°/s, `EngraneEspalda` 20°/s, `EngraneCintura` va y viene ±8° con el torso, `EngraneMunon` da tirones de 15° cada 1.2 s como si buscara el brazo. El `Ojo` se pasea despacio por la visera (±0.9 studs, 3 s) y se detiene 0.5 s en cada extremo. `Mandibula` castañea 0↔3°. Cada 4 s las chimeneas sueltan un cubo de vapor. La chispa celeste de `AntenaI` parpadea.

**Moverse.** 7 studs/s, una pisada cada 0.9 s: `Pierna` x ±10 con el `Pie` plano; el torso tuerce ±8° sobre el `EngraneCintura`; el martillo va arrastrando (deja chispas cuadradas y una raya en el piso). Cada pisada: sacudida de cámara chica y las antenas vibran. Gira lento (50°/s): rodearlo se premia.

**`alerta` (1.2 s).** El ojo se desliza de golpe hasta quedar frente al jugador y destella; la cabeza gira hacia él; la quijada cae 6° con un soplido de vapor; los engranes giran al triple 1 s; levanta el martillo 1.5 studs y lo deja caer (cuadro de polvo sin daño).

### Fase 1

1. **Puño de pistón** (su firma; alcance 40 studs).
   - Aviso 1.0 s: franja ámbar de 7 de ancho desde el jefe hasta el blanco y, al final, un cuadro de 14×14 que se llena de afuera hacia adentro. La franja deja de seguir al jugador a los 0.6 s. El jefe echa el brazo atrás (`BrazoD` x −20), los pistones chicos del antebrazo silban vapor.
   - Golpe 0.25 s: `BrazoD` x 66, el vástago sale 3.2 y el `PunoD` vuela con su cadena de `Eslabon`.
   - Efecto: tres cuadros concéntricos (4, 8.5 y 14 studs), columna de luz, chispas cuadradas y losas que saltan. Daño en el cuadro de 14×14.
   - Después: el puño queda clavado 1.6 s con la cadena tensa; el jefe resopla y **las rejas se abren** ese rato (ventana para pegarle al corazón). Luego recoge la cadena en 0.8 s: el puño vuelve arrastrando por la franja y empuja.
   - Se esquiva saliendo de la franja hacia un lado; quedarse cerca del jefe por su lado izquierdo (el del muñón) es lo más seguro.
2. **Engranes rodantes** (alcance 70).
   - Aviso 0.8 s: tres carriles ámbar de 3 de ancho en abanico (−25°, 0°, +25°) con flechitas cuadradas que avanzan.
   - Golpe: se arranca tres engranes (clones de `EngraneHombroD`) que ruedan de canto a 28 studs/s dejando chispas; rebotan una vez en la pared y se rompen contra las columnas.
   - Se esquiva parándose entre carriles o detrás de una columna.
3. **Vapor en abanico** (alcance 26, cono de 70° al frente).
   - Aviso 0.9 s: el abanico se dibuja con losetas cuadradas blancas que se encienden de adentro hacia afuera; la quijada cae a 9° y las chimeneas se apagan (toma aire).
   - Golpe 1.6 s: chorro de cubos blancos que crecen; daño por tic y empujón hacia atrás.
   - Se esquiva saliendo por un costado o pegándose a su espalda (ahí la rejilla ámbar queda a tiro).
4. **Rayo del ojo que barre** (alcance 45, arco de 100°).
   - Aviso 1.1 s: el ojo corre a un extremo de la visera y destella; en el piso, una línea ámbar delgada marca dónde empieza y cuadritos señalan hacia dónde va.
   - Golpe 1.4 s: el ojo recorre la visera de lado a lado y el rayo (2 de ancho, hecho de bloques) barre el piso dejando una estela de cuadros encendidos 0.5 s.
   - Se esquiva **saltándolo** (pega a 1 stud del piso) o corriendo más allá de donde termina.

### Cambio de fase (50 % de vida, 3.2 s, sin recibir daño)

0.0 se queda tieso y los engranes se frenan con un chirrido · 0.4 se cae la `PlacaSuelta` · 0.6 el `EngranePecho` da una vuelta completa (la cerradura) · 1.0 las rejas se abren de golpe, el `Fogon` crece y sale la `LlamaradaHorno` · 1.3 el ojo parpadea ámbar‑rojo y queda el `OjoRojo`; se encienden las costuras (`Sobrecarga`) de abajo hacia arriba · 1.5–2.7 la chatarra de los montones de la arena vuela al muñón y se arma, una pieza cada 0.2 s, cada una con un destello de `Arco`: hombrera, brazo, engrane, antebrazo, palma, tres dedos · 2.8 rugido: quijada a 9°, `LlamaradaChimeneas`, anillo cuadrado de vapor que empuja (radio 22, avisado desde 1.8 con un cuadro que crece). Desde aquí todos los engranes giran al triple.

### Fase 2 (además, el puño sale dos veces seguidas y los engranes son cinco)

5. **Imán de chatarra** (jala a todos en 60 studs).
   - Aviso 1.2 s: la garra sube y se abre; del piso salen cuadritos ámbar que caminan hacia el jefe y se pintan las rutas punteadas por donde vendrán los cubos.
   - Golpe 2.2 s: jalón constante hacia el jefe mientras `ChatarraCubo` y `ChatarraPlaca` vuelan desde las orillas a la garra (pegan a quien crucen). Al terminar, garrazo contra el piso: cuadro de 12×12 frente a él.
   - Se esquiva caminando hacia afuera, quitándose de las rutas o poniéndose detrás de una columna (corta el jalón).
6. **Descarga de la garra** (alcance 55).
   - Aviso 1.2 s: rectángulo de 6×55 que se llena desde la garra; los `Arco` se juntan en la boca del cañón.
   - Golpe 0.5 s: rayo ámbar de bloques por el rectángulo; deja cuatro cuadros electrizados de 8×8 durante 3 s.
   - Se esquiva saliendo del rectángulo y sin pisar los cuadros.

**Muerte (4 s).** Los rayos se apagan y el brazo de chatarra se desarma y cae pieza por pieza; las llamaradas se achican; los engranes se detienen uno por uno con un «clonc»; el ojo vuelve a ámbar, se desliza hasta el extremo de la visera y se apaga; el torso se vence hacia adelante (x −12), la cabeza cae (x −14), el martillo se suelta. El corazón late dos veces más y se apaga: es lo que suelta el botín. Sólo quedan encendidas la gema del nido y la chispa de la antena.

## (d) Arena

**La Fundición Hundida.** Sala redonda de unos 120 studs, de piedra gris y bronce verde, con el techo roto por donde entra luz y raíces. Seis columnas gruesas sirven de escondite contra los engranes y el imán, pero el puño las tumba. En las orillas hay montones de chatarra (cubos, placas, engranes) que en la fase 2 salen volando para armar el brazo: los montones desaparecen de verdad. En los muros, engranes gigantes quietos que empiezan a girar al cambiar de fase, y bajo rejillas del piso corre metal ámbar que da la luz de abajo.

## (e) Punto débil y qué lo hace distinto

- **Punto débil: el corazón del horno** (`Fogon`). En la fase 1 está tras las rejas: el cuerpo está blindado y el corazón sólo recibe daño completo cuando las rejas se abren (después del puño de pistón). En la fase 2 queda al descubierto todo el tiempo. Segundo punto: la rejilla ámbar de la espalda.
- **Distinto a los demás:** es asimétrico. Su lado izquierdo no tiene brazo, así que en la fase 1 es el flanco seguro; en la fase 2 ese mismo lado se vuelve el más peligroso (garra, imán y cañón). El ojo no gira: corre por un riel y con eso avisa a dónde apunta. No flota ni tiene manos sueltas: pesa, arrastra un martillo y deja su puño clavado.

## Notas técnicas

- El archivo venía con tres errores que impedían correrlo (índice fuera de rango en la placa arrancada, engrane de corona con recorte vacío, esquinero demasiado corto); están corregidos.
- Del taller, resuelto por fuera: `Lienzo.forma` truena con una máscara vacía (se revisa antes); `Lienzo.esquinero` truena con `largo` menor de 11.
- `ChatarraEngrane` y `EngraneCodoD` comparten lienzo, igual que `EngraneHombroD` y `EngraneMunon`; los tres dedos, los cubos, las placas y los rayos son lienzos repetidos con `en` y `giro` (no gastan textura).
- Para ocultar la luz del lente al morir, el juego apaga las mallas `Ojo_luz` y `Ojo_luz2`.

## Lo que no quedó como quería

- Mide más de lo pedido: 22.6 studs al techo de la cabeza (24.6 con la antena) en vez de 21. Si estorba, el juego puede escalarlo a 0.93.
- La pátina (cardenillo y óxido) sigue algo ruidosa en la caldera vista de lejos; de espaldas y de costado se lee peor que de frente.
- El brazo de chatarra se lee como brazo con garra de frente; de costado es un montón.
- La quijada sólo abre 9° antes de meterse en el hogar; la cabeza se encima un poco en el yugo.
- En la foto del ataque el jefe queda medio tapado por su propio brazo y la cadena se ve corta (6 eslabones); el vapor son cajas grises sencillas.
- Las animaciones no se probaron en movimiento, sólo en poses fijas.
