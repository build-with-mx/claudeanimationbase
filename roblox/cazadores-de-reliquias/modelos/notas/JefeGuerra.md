# JefeGuerra — El Señor de la Guerra

Titán caminante con armadura de obsidiana y hierro negro, filos de oro viejo y placas de laca rojo sangre. Yelmo cerrado con cuernos escalonados y cimera en abanico, hombreras de cabeza de león, pecho con un corazón de brasa tras una reja, faldón de placas, botas anchas y capa de cinco tiras rotas. En la derecha una espada más alta que él, mellada y con runas; en la izquierda un escudo de torre roto. Luz propia: brasa `#FF4A14` (clara `#FFB02E`); en la fase 2 se suma el morado espectral `#9A4DFF` (claro `#DDB8FF`).

- Archivos: `guerra.py` (modelo, corre sin argumentos, ~7 s), `fotos_guerra.py` (`vistas | frente | fase2 | ataque | fotos | todo`; `cerca` y `vistas2` son hojas de trabajo), `sal/JefeGuerra.glb/.json/_color.png`.
- Fotos: `sal/JefeGuerra_vistas.png`, `sal/JefeGuerra_frente.png`, `sal/JefeGuerra_fase2.png`, `sal/JefeGuerra_ataque.png` (más `sal/JefeGuerra_vistas2.png`: las cuatro vistas de la fase 2).
- Datos para quien anime: `sal/JefeGuerra_datos.json` (en studs, pose de reposo: `puno` = centro del puño derecho, `punta` = punta de la espada, `filo_eje` = hacia dónde apunta la hoja, `filo_plano` = normal de la cara plana, `filo_ancho`, `tramo` = 3.75 studs entre tramo y tramo, `asa` = agarre del escudo) y `sal/JefeGuerra_poses.json` (las poses de las fotos tal cual, ver (b)).
- Presupuesto: **84 mallas** (de 90, contando las `_luz`), **17,168 triángulos** (de 55,000; la pieza mayor es `Escudo` con 1,090), una textura de 1024×1024 usada al ~51 %. Como mucho 2 colores de luz por pieza.
- Medidas (8 cubitos = 1 stud): techo del yelmo **23.3 studs**; puntas de los cuernos **28.1** (el encargo pedía 23: los cuernos se pasan a propósito, ver «Lo que no quedó»); punta de la espada en reposo a 33.7; la hoja mide 22.6 studs del puño a la punta; escudo 9 × 15.5; ancho total de −16 a +19. El frente mira a −Z, +X es SU derecha.
- Fase 1 = todo menos lo que empieza con `Fantasma`, `Fuego`, `Brasa` (llevan `fase=2` en el .json) y sin `Pico` (lleva `efecto=true`: el juego lo clona para el ataque de los picos). `Escudo` lleva `fase=1`: lo suelta al cambiar de fase.

## (a) Piezas

Articulación en studs, en la pose de reposo. Giros en grados (x, y, z), orden de Roblox (YXZ), en el marco del padre, igual que las poses de las fotos. D = su derecha (+X), I = su izquierda.

| Pieza | Padre | Articulación | Qué es | Cómo se mueve |
|---|---|---|---|---|
| `Cadera` | — | 0, 12.9, 0 | Cinturón de obsidiana con hebilla de oro y brasa, braguero | Raíz. Sube y baja ±0.12 al respirar; baja 1.5 al arrodillarse |
| `Torso` | Cadera | 0, 13.75, 0.25 | Cintura de hierro con launas, coraza en V de cuatro escalones, joroba, gola y cuello de brasa. Detrás de las puertas hay una pared de brasa con costillas | Encorvado 11° de fábrica. Tuerce en y ±35 (es de donde salen los tajos), se inclina en x −12…+16 |
| `PetoD/I` | Torso | ±6, 16.3, −4.3 | Las dos puertas del pecho, con media reja de hierro cada una | Bisagra por fuera: cerradas 0; abiertas pos (±1.5, 0.3, −1.3) rot y ∓32. Se abren cuando queda **expuesto** y para siempre en la fase 2 (flotan ±0.2) |
| `Corazon` | Torso | 0, 16.3, −4.1 | El corazón: rombo de luz de brasa con centro claro | Late «lub‑dub» cada 1.4 s (escala 1→1.15); expuesto crece a 1.3 y sale 0.4 al frente |
| `Cabeza` | Torso | 0, 19.4, −2.1 | Cráneo de roca de brasa: cuencas y dientes encendidos. En fase 1 queda tapado por el yelmo | Gira en y ±30, cabecea en x −14…+10 |
| `YelmoD/I` | Cabeza | ±3.25, 21.6, −3.0 | Media máscara cada una: cúpula escalonada, careta con respiraderos, ceja de oro en V, cuerno de hierro en U con anillas de oro (el izquierdo está roto), media cimera roja | Cerradas 0. Fase 2: pos (±2.5, 1.0, 0.3) rot (0, ∓14, ∓9) y flotan ±0.25 a destiempo |
| `Mirada` | Cabeza | 0, 21.3, −6.0 | Las dos pupilas de brasa clara dentro de la rendija | Se desliza pos x ±0.4 para seguir al jugador; destella (escala 1.5) en cada aviso |
| `HombreraD/I` | Torso | ±9, 17.1, −0.7 | Cabeza de león de oro sobre bloque de obsidiana con cresta roja; ojos de brasa | Acompaña al brazo: rot z ∓6 al alzarlo. Fase 2: pos (±2.0, 0.7, 0.2) rot z ∓14, flotan |
| `BrazoD` → `AntebrazoD` → `ManoD` | Torso | 8, 18.4, −0.9 → 11.1, 14.8, −1.3 → 13.4, 11.5, −5.1 | Brazo largo de hierro con launas, guantelete con placa roja, puño cerrado de cuatro dedos con nudillos de oro | Hombro, codo y muñeca. Es el brazo que firma todos los ataques de espada |
| `Espada` | ManoD | 13.4, 11.4, −7.3 | Pomo, empuñadura de 5.5 studs, guarda de oro con gema de brasa y el primer tramo de hoja | Rígida en el puño. Para girar la hoja se gira `ManoD` |
| `Filo1…5` | cadena: Espada → Filo1 → … → Filo5 | uno cada 3.75 studs sobre la hoja | Los cinco tramos de la hoja (corte en diagonal), con mellas y una runa de luz por cara | Fase 1: quietos (hoja entera). Fase 2: cada uno se separa pos y +1.3…1.5 y gira en z hasta ±20: **así se curva el látigo** |
| `Fuego1…5` (fase 2) | Filo del mismo número | la del filo | El eslabón de fuego que une cada tramo con el anterior y lenguas por el filo | Sólo aparecer; parpadea (escala 0.9↔1.1 cada 0.15 s) |
| `BrazoI` → `AntebrazoI` → `ManoI` | Torso | −8, 18.4, −0.9 → −9.4, 14.1, −2.4 → −10.6, 10.8, −6.6 | El brazo del escudo | Hombro, codo y muñeca. En fase 2 queda libre: cuelga y se cierra en puño |
| `Escudo` (fase 1) | ManoI | −10.6, 8.5, −6.6 (el asa) | Escudo de torre de 9 × 15.5: campo rojo con tres cheurones de oro, marco remachado, umbo de rombo, esquina rota y grietas | Va con la mano. Al cambiar de fase se suelta, cae y se queda clavado en la arena |
| `MusloD/I` → `EspinillaD/I` → `PieD/I` | Cadera | ±3, 12, 0 → ±3.7, 6.5, 0 → ±3.7, 2.0, 0.4 | Pierna de hierro con quijote, greba con rodillera de oro y placa roja, bota ancha con puntera de oro | Paso: muslo x ±16, rodilla x 0…+18, pie x contrario para pisar plano |
| `FaldaF`, `FaldaD/I` | Cadera | 0, 13.1, −3.75 y ±3.75, 13.1, −3 | Estandarte rojo con cheurones al frente y dos escarcelas a los lados | Cuelgan de arriba: se mecen x ±8 al andar, se alzan x −25 en la carga |
| `Capa1…5` | Torso | (−4.5 … +4.5), 19.8, 4.4 | Cinco tiras de capa rota con puntas quemadas | Cuelgan de arriba: x ±4 en reposo, cada una 0.3 s después que la anterior; x −35 al cargar o girar |
| `BrasaTorso`, `BrasaAnteD/I`, `BrasaEspinillaD/I` (fase 2) | la pieza que cubren | la de su pieza | Grietas de brasa encendidas sobre la armadura | Sólo aparecer (de 0 a 1 de opacidad en 0.8 s) |
| `FantasmaBrazoD/I` → `FantasmaAnteD/I` → `FantasmaEspadaD/I` (fase 2) | Torso | ±5, 19.3, 4.0 → ±12.8, 22.7, 8.2 → ±13.7, 27.2, 0.5 | Dos brazos de luz morada que salen de la espalda, cada uno con una espada espectral de 18 studs de hoja. En reposo las espadas se cruzan sobre la cabeza | Hombro y codo libres. Son sólo luz: no chocan con nada |
| `Pico` (efecto) | — | 0, 0, 0 (su base) | Racimo de cinco picos escalonados de obsidiana con vetas de brasa, 5.9 × 10.3 × 5.9 | Se clona: sale del piso (pos y de −10 a 0 en 0.15 s), escala 0.45…0.9, se hunde al acabar |

## (b) Poses usadas en las fotos

- **`JefeGuerra_vistas.png`** (fase 1): la pose de reposo del archivo, sin giros. Cuatro vistas ortográficas a 0°, −35°, 90° y 180°, cámara 16° arriba. Sin `Fantasma*`, `Fuego*`, `Brasa*`, `Pico`.
- **`JefeGuerra_frente.png`** (1400×1300): pose de reposo. Cámara en (−23, 8.5, −74) mirando a (1.2, 16.9, 0), campo de visión 30°. Luz principal desde (−16, 26, −22); un foco de brasa `#FF7A2E` frente al pecho en (0, 15, −9).
- **`JefeGuerra_fase2.png`** (1400×1300): cámara en (−24, 11, −92) mirando a (7.0, 19.9, 0), 33°; fondo `#0B0D12`; contraluz morada, foco de brasa en (0, 15, −8) y foco morado en (0, 33, 4). Se ve todo menos `Pico`. Pose (studs y grados; lo que no aparece va en 0):

| Pieza | pos | rot |
|---|---|---|
| `Escudo` | oculta |  |
| `PetoD` | [1.5, 0.3, -1.3] | [0.0, -32.0, 0.0] |
| `YelmoD` | [2.5, 1.0, 0.3] | [0.0, -14.0, -9.0] |
| `HombreraD` | [2.0, 0.7, 0.2] | [0.0, 0.0, -14.0] |
| `PetoI` | [-1.5, 0.3, -1.3] | [0.0, 32.0, 0.0] |
| `YelmoI` | [-2.5, 1.0, 0.3] | [0.0, 14.0, 9.0] |
| `HombreraI` | [-2.0, 0.7, 0.2] | [0.0, 0.0, 14.0] |
| `BrazoI` | — | [-8.0, 0.0, -22.0] |
| `AntebrazoI` | — | [-52.0, 0.0, 0.0] |
| `Filo1` | [0.3, 1.5, -0.1] | [-0.0, -0.2, -4.0] |
| `Filo2` | [0.3, 1.5, -0.1] | [-0.1, -0.5, -11.0] |
| `Filo3` | [0.3, 1.5, -0.1] | [-0.2, -0.7, -14.0] |
| `Filo4` | [0.3, 1.5, -0.1] | [-0.2, -0.7, -16.0] |
| `Filo5` | [0.3, 1.5, -0.1] | [-0.2, -0.7, -16.0] |
| `Torso` | — | [2.0, -5.0, 0.0] |
| `Cabeza` | — | [-6.0, 10.0, 0.0] |
| `BrazoD` | — | [19.2, 7.0, 28.0] |
| `AntebrazoD` | — | [-18.1, 7.8, -0.6] |
| `ManoD` | — | [-6.1, -2.1, -30.5] |

- **`JefeGuerra_ataque.png`** (1500×1400, «Juicio de obsidiana», instante del golpe + 0.45 s): cámara en (−35, 27, −68) mirando a (4.0, 8.6, −12), 38°; fondo `#07080C` con niebla; piso de `fotos.piso(5)`. La punta entra al piso en (9, 0, −13.5), hundida 1.6 studs. Picos (clones de `Pico` con giro al azar y ±6° de ladeo): hacia el frente a 5.0, 10.4, 15.8 y 21.2 studs del punto de entrada con escala 0.46, 0.61, 0.76 y 0.91; a cada lado a 5.0, 10.4 y 15.8 con 0.46, 0.61 y 0.76. El cuadro siguiente de cada brazo (26.6 al frente, 21.2 a los lados) aún es **aviso**: marco y relleno tenue de 5.4 × 5.4. Jugador en (−4.5, 0, −25), en una diagonal segura. Pose del jefe:

| Pieza | pos | rot |
|---|---|---|
| `Torso` | — | [-9.0, -8.0, 0.0] |
| `Cabeza` | — | [-10.0, -10.0, 0.0] |
| `BrazoI` | — | [-16.0, 0.0, -8.0] |
| `BrazoD` | — | [76.6, 34.2, -28.4] |
| `AntebrazoD` | — | [39.7, -15.2, -16.3] |
| `ManoD` | — | [-29.2, -76.6, -47.7] |

Los giros de `BrazoD`, `AntebrazoD` y `ManoD` de estas dos fotos los buscó un programa a tientas (`empuna` en `fotos_guerra.py`: dado dónde va el puño y hacia dónde apunta la hoja, prueba giros hasta que cuadra); sirven tal cual, pero no son «bonitos» para interpolar: mejor animar pasando por la pose de reposo.

## (c) Coreografía

Velocidades en studs/s, tiempos en segundos. «Aviso» = lo que se dibuja en el piso antes del golpe, siempre con **cuadros** de 2 × 2 studs alineados a la rejilla del piso; marco en brasa clara `#FFB02E` que se va rellenando de brasa `#FF4A14` conforme se acaba el tiempo (lleno = golpe). Los avisos espectrales usan morado `#9A4DFF`.

**Reposo.** Respira cada 3.2 s: `Torso` rot x ±1.2, `Cadera` pos y ±0.12, hombreras z ∓1.5. El corazón late cada 1.4 s. `Mirada` sigue al jugador más cercano. Las tiras de capa se mecen a destiempo. La punta de la espada cabecea (`ManoD` z ±1.5). Cada 6–9 s golpea el piso con el canto del escudo (un anillo cuadrado de polvo de 4 studs, sin daño). En fase 2 las placas abiertas flotan ±0.25 cada 2.4 s, cada una con su desfase, y gotean cuadritos de brasa.

**Moverse.** Paso pesado: 9 studs/s (11 en fase 2), una pisada cada 0.75 s. Muslo x ±16, rodilla 0…+18, pie plano; `Torso` z ±2.5 y y ±4 hacia la pierna que avanza; escudo por delante. Cada pisada: sacudida corta de cámara y un marco cuadrado de polvo de 4 studs bajo la bota. Faldas x ±8, capa x −12. No corre: gira despacio (90°/s), así que rodearlo es posible.

**`alerta`** (1.6 s, sin daño). 0.0: `Cabeza` x −14, `Mirada` destella, el corazón sube de brillo. 0.5: clava el canto del escudo (anillo cuadrado de 8 studs, empuja 4 studs). 0.9–1.6: alza la espada y apunta al jugador (`BrazoD` adelante); las runas se encienden de la guarda a la punta, una cada 0.12 s.

### Fase 1 (de 100 % a 50 % de vida)

| # | Ataque | Aviso (cómo se dibuja) | Golpe | Efecto cuadrado | Alcance | Cómo se esquiva |
|---|---|---|---|---|---|---|
| 1 | **Tajo de media luna** | 0.9 s. Lleva la espada atrás a su derecha (`Torso` y +35). En el piso, un abanico de cuadros de 150° al frente, de 7 a 26 studs, que se rellena de su derecha a su izquierda (el sentido del tajo) | Barre de derecha a izquierda en 0.25 s (`Torso` y de +35 a −35). Recupera 0.8 s con la espada cruzada a su izquierda | Estela escalonada de cuadros de brasa siguiendo el arco; por donde pasó la punta quedan 0.4 s de cubitos chispeando; marco de luz en cada cuadro golpeado | Abanico de 7 a 26 studs. Pegado a sus botas (menos de 7) no pega | Salir por su **izquierda** (el tajo llega ahí al final), meterse pegado a él, o quedar detrás. Saltar no sirve: la hoja pasa a 3 studs del piso |
| 2 | **Pisotón de grietas** | 0.7 s. Alza la bota derecha (muslo x −40). Un marco cuadrado de 20 × 20 bajo él y **cinco líneas** de cuadros en abanico al frente (−60°, −30°, 0°, 30°, 60°), de 32 studs | Pisa. El marco pega al instante; las grietas revientan de dentro hacia fuera, 8 studs cada 0.1 s. Recupera 0.6 s | Anillo cuadrado que se abre de 4 a 20 studs; cada tramo de grieta se enciende en brasa y suelta cubos de escombro; sacudida de cámara | Cuadro de 10 studs a la redonda; grietas hasta 32 | Castiga al que se quedó pegado tras el tajo: salir del cuadro. Lejos, pararse **entre** dos grietas (a 14 studs ya hay 7 de hueco) |
| 3 | **Juicio de obsidiana** (el de la foto) | 1.2 s. Alza la espada con la punta hacia abajo. Desde el punto donde va a clavar (13 studs al frente y 9 a su derecha) se dibuja una **cruz** con sus ejes: cuadros de 5.4 studs, uno cada 0.1 s, cuatro al frente y tres a cada lado (y tres hacia atrás, entre sus piernas, si hay jugadores detrás) | Clava. Un `Pico` sale en cada cuadro, de dentro hacia fuera, uno cada 0.12 s y cada vez más grande. La espada queda **atorada 1.6 s** | Destello cuadrado y columna de brasa en la herida; grietas rectas al rojo por los brazos de la cruz; marco doble de brasa al pie de cada pico; chispas cuadradas hacia arriba | 27 studs al frente y 21 a los lados desde la herida (unos 40 desde el jefe). Los picos se quedan 6 s como estorbo | Pararse en las **diagonales** de la cruz. Mientras la espada está atorada, las puertas del pecho se abren: es la mejor ventana para pegarle |
| 4 | **Ariete del escudo** | 1.0 s. Planta el escudo al frente y se agacha tras él (`Torso` x +14). Un carril de 12 × 46 studs con **cheurones** de cuadros que avanzan por el carril (los mismos del escudo) | Carga 46 studs en 0.7 s. Al final remata con el canto del escudo: cuadro de 16 × 16. Recupera 1.0 s | El escudo destella; estela de marcos cuadrados de polvo; al rematar, anillo cuadrado y cubos | Carril de 12 de ancho por 46 de largo; empuja 14 studs | Salir del carril de lado. **Si en el carril hay un `Pico` o una estela de la arena, se estrella**: queda aturdido 2.5 s con el pecho abierto, y el pico se rompe |

Orden sugerido: 1 → 2 si el jugador sigue cerca, o 4 si está lejos; 3 cada tercer ataque. Entre ataques, 1.2 s de caminar hacia el jugador.

### Cambio de fase (al 50 %, 3.2 s, no recibe daño)

- 0.0–0.6: se dobla, hinca la rodilla izquierda (`Cadera` y −1.5, `Torso` x +16). Suelta el `Escudo`: cae y queda clavado de pie donde estaba (se vuelve una cobertura de la arena: tapa el látigo, no los tajos espectrales).
- 0.6–1.4: el corazón late tres veces rápido; las grietas `Brasa*` aparecen de los pies al pecho.
- 1.4: **estalla**: `PetoD/I`, `YelmoD/I` y `HombreraD/I` saltan a su postura abierta en 0.2 s (rebasan un 30 % y regresan) y se quedan flotando; se ve el cráneo de brasa. Anillo cuadrado de brasa que se abre a 30 studs y empuja 12 (sin daño).
- 1.4–2.2: la espada se enciende de la guarda a la punta: aparece `Fuego1…5` de uno en uno y cada `Filo` se separa 1.5 studs.
- 2.2–3.0: de la espalda crecen `FantasmaBrazo*` → `FantasmaAnte*` → `FantasmaEspada*` (escala de 0 a 1, 0.25 s cada tramo) y cruzan las espadas sobre la cabeza.
- 3.0–3.2: se pone de pie, chasquea el látigo. La luz de la arena pasa a brasa.

### Fase 2 (de 50 % a 0)

Conserva el tajo (ahora con el látigo: llega a 32 studs), el pisotón y el juicio (la cruz sale primero recta y, 0.8 s después, en equis). Ya no tiene ariete. Suma:

| # | Ataque | Aviso | Golpe | Efecto cuadrado | Alcance | Cómo se esquiva |
|---|---|---|---|---|---|---|
| 5 | **Látigo de brasa en círculo** | 1.1 s. Gira el torso atrás y suelta los tramos al piso. Se dibuja una **corona** de cuadros de 10 a 32 studs alrededor suyo que se rellena en el sentido del giro (contra el reloj visto desde arriba) | Da una vuelta completa en 0.6 s con el látigo estirado a ras del piso. 0.5 s después recoge el látigo en espiral: pega el disco de **0 a 14** studs (ese segundo aviso se dibuja durante la vuelta). Recupera 1.2 s con el látigo enredado | Estela de cuadros de fuego que se queda 1.5 s quemando en la corona; cada tramo deja cubitos; al recoger, espiral escalonada de marcos de brasa | Corona de 10 a 32; luego disco de 14 | Empezar **pegado a él** (dentro de 10) y salir en cuanto pasa el látigo, o quedarse fuera de 32. Saltar el látigo también vale (pasa a 1.5 studs del piso). El escudo caído y los picos lo cortan: detrás de ellos no pega |
| 6 | **Tijera espectral** | 0.9 s. Los dos brazos espectrales alzan las espadas. Sobre el jugador más lejano se dibuja una **equis** morada: dos carriles de 6 × 34 studs en diagonal | Los dos brazos caen a la vez: pega la equis. 0.5 s después, la **cruz** recta en el mismo centro (su aviso aparece al caer la equis). Recupera 0.7 s. El cuerpo puede seguir caminando mientras tanto | Muros bajos de cuadros de luz morada a lo largo de cada carril, que se apagan de centro a puntas; chispas cuadradas moradas | Centro hasta 45 studs del jefe; cada carril mide 34 | Pararse en las cuñas entre los carriles de la equis y, al caer, pasarse **a la marca de la equis** (la cruz cae en los huecos). El morado nunca se mezcla con la brasa: se leen por color |

Orden sugerido: 5 cuando hay alguien a menos de 14 studs; 6 mientras camina; cada cuarto ataque, juicio doble. Por debajo del 20 % de vida la tijera se encima con el tajo.

### Muerte (4.5 s)

- 0.0–0.8: el látigo se apaga: `Fuego5…1` desaparecen y cada `Filo` cae al piso, uno cada 0.15 s (cubitos al tocar).
- 0.8–1.6: los brazos espectrales se deshacen en cuadros morados que suben (escala a 0 del arma al hombro).
- 1.6–2.6: cae de rodillas (`Cadera` y −4, rodillas x +80); las placas flotantes caen y rebotan una vez.
- 2.6–3.6: el corazón parpadea tres veces, cada vez más débil, y se apaga; `Mirada`, cuencas y grietas `Brasa*` se apagan de arriba abajo; el cuerpo se oscurece a ceniza.
- 3.6–4.5: se va de frente (`Torso` x +70) y levanta un marco cuadrado de ceniza de 24 studs. Queda la empuñadura (`Espada`) clavada de pie: ahí sale el botín. Cuadritos de brasa suben 3 s más.

## (d) Su arena

**El Patio de las Mil Espadas.** Un cráter redondo de basalto negro de unos 120 studs, con piso de losas cuadradas grandes cuyas juntas son vetas de brasa que se encienden hacia el centro. En lugar de columnas, alrededor hay espadas gigantes clavadas y estandartes rotos de sus ejércitos vencidos; más allá, un foso de lava que cierra el paso. Dentro hay cuatro estelas de obsidiana a medio caer (a 30 studs del centro, en cruz) que sirven de cobertura y que el ariete puede romper. Cielo rojo con ceniza cayendo en cuadritos. Al cambiar de fase las vetas del piso se encienden completas, las espadas del borde arden como antorchas y el escudo caído queda como un mueble más del patio.

## (e) Punto débil y qué lo hace distinto

- **Punto débil: el corazón de brasa tras la reja.** Con la armadura cerrada sólo recibe el 30 % del daño. Recibe el doble cuando queda **expuesto**, y eso se ve en el modelo: las puertas `PetoD/I` se abren y el `Corazon` crece y se aclara. Queda expuesto (1) 1.6 s con la espada atorada tras el juicio, (2) 2.5 s si el ariete se estrella en un pico o una estela, (3) 1.2 s con el látigo enredado tras el círculo. En la fase 2 las puertas ya no cierran: recibe daño completo siempre, pero pega más y desde más lejos.
- **Qué lo hace distinto.** Es el único jefe con cuerpo de guerrero y con arma y escudo: la pelea es leer el arma y la geometría (abanico, carril, cruz, corona, equis), no esquivar proyectiles. Fabrica su propio terreno —los picos— y ese terreno se usa en su contra: hay que provocar el ariete hacia los picos. Y al cambiar de fase no «se enoja más»: cambia de arma (la espada rígida se vuelve látigo), pierde la defensa (suelta el escudo, que pasa a ser cobertura del jugador) y gana un segundo color de peligro (morado) que ataca por su cuenta mientras el cuerpo camina.

## Apaños del taller (no toqué `taller.py`)

- **Brillo blanco en las caras de arriba.** Botas, hombros y cúpula se quemaban a blanco: no era el color, era el reflejo rasante del entorno en materiales pulidos. Lo resolví en `guerra.py` con materiales gemelos «Mate» (metal 0, rugoso .92) que `matar_brillo` aplica a todo cubito con aire encima.
- **Esqueleto.** `Esqueleto` en `guerra.py` resuelve huesos con giro propio o absoluto y vuelca cada pieza ya girada al modelo; por eso las piezas tienen cajas giradas y la pose de reposo es «todo en 0».
- **Extras en el .json.** `fase` y `efecto` van como extras de `Modelo.pieza`; los datos de la espada y el escudo van aparte en `sal/JefeGuerra_datos.json`.
- **Fotos.** `hoja4` rinde las cuatro vistas con 2 procesos (la máquina es compartida); `mundo`/`donde` repiten las cuentas del visor para saber dónde cae un punto de una pieza posada; `latigo` curva los tramos; `empuna` busca los giros del brazo.

## Lo que no quedó

- **Altura.** El yelmo llega a 23.3 studs como se pidió, pero los cuernos suben a 28.1: se alargaron para que mandaran en la silueta. Si el juego necesita 23 exactos con cuernos, hay que escalar todo a 0.82.
- **Poco triángulo.** 17 mil de 55 mil. Es un jefe de bloques grandes; cabía más detalle fino (melena de los leones, eslabones, runas en la armadura) y no lo puse.
- **Los cuernos** se leen como losas apiladas en U más que como cuernos curvos, y de frente compiten con las crestas de las hombreras.
- **Las manos** son muy grandes y la muñeca derecha deja ver el corte entre antebrazo y puño en algunas poses.
- **El escudo tapa** el brazo y la pierna izquierdos en el retrato; la capa casi no se ve de frente.
- **La rendija** se lee como dos ojos bajo una ceja en V más que como una sola raja ardiente.
- **Fase 2.** El cráneo tiene cara de «enojado» algo caricaturesca; las medias máscaras y los medios abanicos amontonan la cabeza; los brazos espectrales son cajas de luz plana, sin sombreado, y sus espadas se ven delgadas de canto; los eslabones de fuego del látigo son planos.
- **Foto del ataque.** Los picos quedaron modestos junto al jefe (si se agrandan lo tapan); no dibujé el brazo trasero de la cruz; la espada entra al piso sin agujero.
- **Sin probar en Roblox.** Tiempos, distancias y daños son propuesta de diseño: no se ha jugado. Latidos, parpadeos y apagados se describen aquí, no están hechos.
