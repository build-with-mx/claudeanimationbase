# JefeFaraon — El Faraón Maldito

Máscara funeraria colosal de oro y lapislázuli que flota sobre un sarcófago roto de piedra negra, con el corazón maldito (verde venenoso) a la vista entre las costillas. No tiene piernas ni brazos: dos manos vendadas flotan a los lados con el cayado y el mayal. A media vida la máscara se parte en vertical y se abre como puerta: adentro hay un cráneo de piedra con fuego verde, la cobra de la frente se levanta y cuatro vasos canopos empiezan a girar a su alrededor.

- Archivos: `faraon.py` (modelo, sin argumentos), `fotos_faraon.py` (fotos), `sal/JefeFaraon.glb/.json/_color.png`.
- Medidas: 31.9 studs de ancho con las manos y los cetros, 23.1 de alto (la coronilla queda en 22.4; lo que pasa de 22 es la cresta de la cobra), 60 mallas (45 piezas + 15 de luz), 17,304 triángulos (la pieza más pesada es `Collar`, 3,472), una textura de 1024×1024 usada al 53 %.
- Colores: oro, lapislázuli, piedra negra (`basalto`/`hueso`) y venda; acentos de turquesa opaco, cornalina y arena. Luz propia: verde `#4DFF5A`; en la fase 2 se suma el lima `#B6FF3C` del fuego.
- `faraon.py` también hace `JefeFaraonLosaA/B/C`: losas de arenisca con arena, sólo para el piso de la foto de ataque (no son parte del jefe).

## (a) Piezas

Articulación en studs (X derecha del jefe, Y arriba, frente −Z). «fase 2» = sólo se ve en la segunda fase; «fase 1» = se cae al cambiar.

| Pieza | Padre | Articulación | Qué es | Cómo se mueve |
|---|---|---|---|---|
| `Pecho` | — | 0, 6, 0 | Sarcófago de piedra negra con postes de oro, boquete al frente, ojos que alumbran a los lados y escarabajo alado atrás. Raíz de todo el cuerpo. | Flota: sube y baja 0.6 studs; se ladea ±3° al moverse. |
| `Corazon` (+2 luces) | Pecho | 0, 5.9, −1 | Corazón verde con centro lima, costras y cincho de oro. **Punto débil.** | Late: se adelanta 0.3 studs y regresa (0.9 s); en la fase 2 queda 0.6 adelante. |
| `CostillaD/I` | Pecho | ±4.25, 5.75, −1.75 | Cuatro costillas de piedra por lado, con punta de oro. Reja del corazón. | Giran en Y como puertas: 0° cerradas, ∓55° abiertas. |
| `Punta` | Pecho | 0, 1.25, −0.4 | Los pies del sarcófago, desprendidos, con arena encima. | Flota a destiempo del pecho, gira lento en Y. |
| `Escombro1–4` | Pecho | cerca de la punta | Pedazos de sarcófago (un solo lienzo girado). | Giran sobre sí mismos y suben/bajan 0.4 studs cada uno a su ritmo. |
| `Venda1–4` | Pecho | ±5, 7.4, −4 y ±6, 7.4, ±0.5 | Cintas de venda que cuelgan del collar (un solo lienzo). | Péndulo en Z ±8° (las de los lados en X); se atrasan al moverse. |
| `Collar` | Pecho | 0, 9, 0.25 | Collar ancho de placas (oro, turquesa, cornalina, lapislázuli) con gotas. **Es el cuello: toda la cabeza cuelga de aquí.** | Gira la cabeza: Y ±35°, X −15° (mira abajo) a +8°, Z ±5°. |
| `Coleta` | Collar | 0, 13, 5.5 | Cola anillada del nemes, por detrás. | Péndulo en X ±10°. |
| `Barba` (fase 1) | Collar | 0, 11.75, −5 | Barba postiza trenzada bajo la barbilla. | Péndulo en X ±6°. Se cae y se rompe al cambiar de fase. |
| `MitadD/I` (I +1 luz) | Collar | 0, 15.5, 5.75 | Las dos mitades de la máscara y del nemes; la izquierda lleva la grieta que llora verde, la derecha el buitre. Bisagra en la nuca. | Fase 1: cerradas (tiemblan ±1° al recibir daño). Fase 2: Y ∓28° (D negativo, I positivo); en el rayo se abren a ∓30°. |
| `Esquirla` | MitadI | −8, 13, −1.75 | Punta del ala izquierda del nemes, desprendida. | Flota separada 0.5–1.5 studs, gira en Z ±14°. |
| `PupilaD/I` (pura luz) | MitadD/I | ±1.9, 16.6, −5.5 | Iris verde con pupila de serpiente. | Se deslizan ±0.15 studs dentro del ojo para seguir al jugador. |
| `CaidaD/I` | MitadD/I | ±5.5, 12.25, −4.75 | Caídas del nemes sobre el pecho. | Péndulo en X ±8°; se van con su mitad al abrir. |
| `Craneo` (+2 luces, fase 2) | Collar | 0, 14, 0.5 | Cráneo de piedra: cuencas huecas, ceño, nariz, dientes de oro y fuego en la boca. | Al abrirse la máscara avanza a (0, +0.5, −1.7) y baja la vista (X −5°). |
| `Mandibula` (fase 2) | Craneo | 0, 14.25, −1 | Quijada con dientes de oro. | X −16° en reposo de fase 2, −30° al disparar, castañea ±6°. |
| `LlamaD/I` (pura luz, fase 2) | Craneo | ±1.9, 16, −3.5 | Fuego de cada cuenca: arde adentro y una lengua sube por fuera. | Parpadea: escala en Y de 0.8 a 1.25 cada 0.15 s, se mece en Z ±8°. |
| `CobraA` | Craneo | −1, 19.4, −1 | Cuello de la cobra, sale del cráneo por la frente. | Fase 2: sube 0.3, avanza 0.5, X +14°. |
| `CobraB` | CobraA | −1, 18.75, −6.5 | Capucha abierta. | Fase 2: X +10°; se mece en Z ±10°. |
| `CobraCabeza` (+1 luz) | CobraB | −1, 22.1, −6.5 | Cabeza con ojos verdes y colmillos. | Fase 1 quieta (X −6° como mucho). Fase 2: X −28° (mira al jugador), Y ±30° para seguirlo; se lanza al morder. |
| `PalmaD/I` (+1 luz) | — (sueltas) | ±12, 6.25, 1 | Puño vendado: palma, muñeca, brazalete, ankh que alumbra y vendas sueltas. Raíz de cada mano. | Flotan libres; siguen al pecho con retraso (0.25 s). |
| `DedosD/I` | Palma | ±14.25, 6.25, −3 | Cuatro dedos con dedales y anillos de oro. | Y ∓20° para soltar el mango. |
| `PulgarD/I` | Palma | ±13.5, 8, −2.75 | Pulgar cruzado. | Z ±25° para abrir. |
| `Cayado` | PalmaD | 11.9, 6.25, −1.9 | Cayado de franjas (19 studs). | Va con la mano; se desliza en Y por el puño al lanzarlo. |
| `Mayal` | PalmaI | −11.9, 6.25, −1.9 | Mango y barra del mayal. | Va con la mano. |
| `Tira1–3` | Mayal | −13.5/−14.75/−16, 16, −1.9 | Tiras de cuentas del mayal (un solo lienzo). | Péndulo en Z y X hasta ±60° al azotar; en reposo ±6°. |
| `Canopo1–4` (+1 luz c/u, fase 2) | — (sueltos) | ±10.5, 6.25, ±10.5 | Vasos canopos de 8.5–9.3 studs: 1 cabeza humana, 2 babuino, 3 chacal, 4 halcón; signo verde al frente. | Órbita: `x = r·sin(a)`, `z = −r·cos(a)`, `a = 2π(t + k/4) + 45°`, `r` = 15–17.5; giran en Y para mirar hacia fuera; suben/bajan 0.9 studs. |

## (b) Poses de las fotos

Formato de `fotos.py`: `pos` en studs, `rot` en grados (X, Y, Z), todo relativo al reposo. Están en `fotos_faraon.py` (`reposo`, `vivo`, `fase2`, `foto2`, `ataque`).

- **`JefeFaraon_vistas.png`** — `reposo()` = `{}` (la postura del archivo), sin `Craneo`, `Mandibula`, `Llama*`, `Canopo*`. Giros 0°, 35°, 90°, 180°, cámara 16° arriba, resplandor 0.22.
- **`JefeFaraon_frente.png`** — `vivo()`: `Collar` rot (−4, −5, −2); `PalmaD` pos (0.6, 2.6, 1.5) rot (−8, 10, −8); `PalmaI` pos (−0.4, −1.2, 2) rot (4, −12, 8); `Tira1/2/3` rot Z 5/9/13; `PupilaD/I` pos (0.12, −0.06, 0); `Punta` pos (0.3, −0.2, 0) rot (0, 14, 5); `Escombro1` pos (0.4, 0.5, 0) rot (20, 30, 0); `Escombro3` pos (−0.5, 0.3, 0); `Esquirla` pos (−0.6, 0.5, 0) rot Z 8; `Venda1` rot Z 6; `Venda2` rot Z −5; `CobraCabeza` rot X −6. Cámara (−27, 3.5, −92) → (0, 11.1, 0), fov 19.5, 1400×1300.
- **`JefeFaraon_fase2.png`** — `fase2(t=0.055, radio=17.5)`: `MitadD` rot Y −28, `MitadI` rot Y +28; `Barba` oculta; `Craneo` pos (0, 0.5, −1.7) rot X −5; `Mandibula` rot X −16; `CobraA` pos (0, 0.3, −0.5) rot X 14; `CobraB` rot X 10; `CobraCabeza` rot X −28; `CostillaD` rot Y −55, `CostillaI` rot Y +55; `Corazon` pos (0, 0, −0.6); `Esquirla` pos (−1.5, 0.6, 0) rot Z 14; `Punta` pos (0, −0.4, 0) rot (0, 30, 6). Además `Collar` rot (−4, 3, 0); `PalmaD` pos (2, 7.5, 0) rot (−12, 0, −16); `PalmaI` pos (−2, 6.5, 0) rot (−12, 0, 16); vasos: `Canopo1` pos (5.33, −1.51, 3.05), `Canopo2` (−3.05, −2.09, 5.33), `Canopo3` (−5.33, −3.01, −3.05), `Canopo4` (3.05, −1.43, −5.33), los cuatro rot Y −19.8. Cámara (9, 5, −96) → (0, 11.2, 0), fov 24.5.
- **`JefeFaraon_ataque.png`** — jefe en (0, 3.5, 8). `fase2(abre=30, t=−0.01, quijada=30, radio=16.5)` con estos cambios: `Collar` rot (−13, 15, 0); `Mandibula` rot X −30; `PalmaD` pos (3, 5.5, −3) rot (−30, 10, −20); `PalmaI` pos (−8, 7.5, −1) rot (−22, −18, 26); vasos: `Canopo1` pos (0.41, 0.89, −1.88), `Canopo2` (1.88, −0.58, 0.41), `Canopo3` (−0.41, −0.27, 1.88), `Canopo4` (−1.88, 0.87, −0.41), rot Y 3.6. El rayo sale de la boca (punto (0, 12.3, −4.6) de `Craneo`, ya con la pose) y pega en (−9, 0.4, −27). Sellos que ya ardieron en (17, −20.5), (11.5, −25), (5, −27.8), (−2, −28.4); avisos en (−16, −24) y (−22, −19). Jugador en (11, 0, −41). Cámara (8, 9, −78) → (−4.5, 9.6, −6), fov 38, 1500×1400.

## (c) Coreografía

Flota siempre: el punto más bajo del modelo va 3–4 studs sobre el piso. Los avisos se dibujan en el piso con cuadros de luz (verde = maldición, lima = «aquí va a pasar», arena = empuje).

**Reposo (ciclo de 3.2 s).** `Pecho` sube y baja 0.6 studs. `Collar` cabecea X ±2° con medio ciclo de retraso. `Corazon` late cada 0.9 s (adelante 0.3 studs en 0.12 s, regresa en 0.3 s). Manos: suben y bajan 0.8 studs a contratiempo una de otra y giran Z ±4°. `Tira1–3`, `Venda1–4`, `CaidaD/I`, `Coleta`, `Barba`: péndulos de ±5–8° con periodos distintos (1.7–2.6 s). `Punta` y `Escombro1–4` giran lento (20–40°/s) y flotan a destiempo. `Esquirla` se aleja y regresa 0.5 studs. Las pupilas siguen al jugador más cercano. Cada 6–9 s parpadea: las pupilas se apagan 0.12 s.

**Moverse (9 studs/s; 12 en la fase 2).** `Pecho` se inclina 6° hacia donde va; `Collar` gira primero (0.2 s antes) hacia el destino; las manos lo siguen con 0.25 s de retraso y se quedan atrás 2 studs; vendas, caídas y tiras se van hacia atrás 15°; de la punta cae arena (cubitos de arena de 0.3 studs, 6 por segundo). No pisa: no hay golpes de paso, sólo un zumbido grave.

**`alerta` (0.8 s).** 0.0 s: las pupilas se encienden de golpe y saltan al jugador. 0.15 s: `Collar` baja X −10° y gira hacia él. 0.3 s: `PalmaD` sube 3 studs y baja de golpe (el cayado «pega» en el aire a 2 studs del piso). 0.45 s: bajo el jefe se abre un cuadro de arena de 6 → 22 studs que se desvanece. 0.8 s: vuelve a reposo.

### Ataques de la fase 1

1. **Gancho del pastor (cayado que jala).** Aviso 0.9 s: del jefe al jugador se dibuja en el piso un pasillo de 4 studs de ancho y hasta 32 de largo, hecho de cuadros lima que se encienden uno tras otro hacia el jefe (así se lee hacia dónde jala), y un cuadro grueso de 5×5 bajo el blanco. `PalmaD` sube 5 studs y echa el cayado atrás (X +35°). Golpe (0.25 s): la mano baja y se estira (X −60°), el gancho cae en el cuadro. Efecto: columna de cuadros lima donde cae y una fila de cubos de arena que corre por el pasillo hacia el jefe; todo jugador dentro del pasillo es arrastrado 18 studs hacia el jefe y recibe daño medio. Remate a los 0.5 s: `PalmaI` azota con el mayal un cuadro de 10×10 frente al pecho (las tres tiras giran hasta 60°; tres rayas cortas de chispas cuadradas). Alcance: 32 studs. Se esquiva saliendo del pasillo de lado; si te jaló, corre de lado antes del mayal.
2. **Plaga de escarabajos (lluvia de escarabajos cuadrados).** Aviso 1.1 s: en un radio de 40 studs aparecen 12 sombras cuadradas de 4×4 con el dibujo del escarabajo, acomodadas como tablero de ajedrez (una sí, una no) alrededor de los jugadores. El jefe levanta las dos manos (pos Y +5) y el escarabajo de su espalda y los ojos de sus costados alumbran más fuerte. Golpe: de arriba caen escarabajos de cubos (oro y lapislázuli, 1.5 studs) que revientan en cuadros de chispas doradas y un anillo cuadrado verde. A los 0.8 s cae la segunda ola en las casillas contrarias (su aviso aparece cuando cae la primera). Daño bajo por escarabajo, se acumula. Se esquiva parándose en una casilla sin sombra y cambiándose de casilla tras la primera ola.
3. **Muro de arena.** Aviso 1.2 s: una franja color arena de 60×5 studs cruza la arena con flechas cuadradas que marcan hacia dónde avanza; la franja tiene dos cortes de 7 studs (los huecos por donde se pasa). Las manos se juntan atrás (pos Z +4) y empujan al frente (pos Z −6, rot X −20°) en 0.3 s. Golpe: se levanta un muro de cubos de arena de 12 studs de alto que avanza 36 studs a 22 studs/s; arriba lleva una cresta de cubos claros. Al tocarlo: daño medio, empuje de 14 studs y 2 s de lentitud (arena en los pies). Se esquiva cruzando por un hueco (el aviso los enseña) o saliendo del ancho de la franja.
4. **Sellos del juicio (sellos que explotan).** Aviso 1.3 s: el jefe cruza el cayado y el mayal sobre el pecho (`PalmaD` pos X −7, `PalmaI` pos X +7, cruzados en Z ±35°); aparecen 5 sellos de 7×7 studs (cuadro, rombo y punto, como en la foto de ataque): uno bajo cada jugador (hasta 3) y el resto en cruz a 12 studs. Cada sello se va llenando de verde de la orilla al centro: el relleno es el reloj, y se encienden con 0.2 s de diferencia. Golpe: al llenarse estalla una columna de cuadros verdes de 14 studs con chispas lima, y queda un charco cuadrado que hace daño 3 s. Alcance: toda la arena. Se esquiva saliendo del cuadro antes de que se llene; el que más lleno va, estalla primero.

Después de cada ataque el jefe «respira» 3 s: las costillas se abren (ver punto débil).

### Cambio de fase (a 50 % de vida, 3.4 s, no recibe daño)

- 0.0 s: se congela; manos caen 2 studs; todas las luces parpadean.
- 0.3 s: una raya de luz verde sube por el centro de la máscara, de la barbilla a la coronilla (0.5 s), con chispas cuadradas.
- 0.8 s: `Barba` se suelta, cae y se rompe en cubos de oro y lapislázuli contra el piso.
- 1.1 s: `MitadD/I` se abren de golpe a ∓34° y rebotan a ∓28° (0.45 s). Onda: un anillo cuadrado verde de 8 → 44 studs en el piso que empuja 12 studs sin hacer daño. Del hueco salen cubos de polvo verde.
- 1.5 s: aparecen `Craneo` y `Mandibula`; el cráneo avanza a (0, 0.5, −1.7); `LlamaD/I` nacen de escala 0 a 1.3 y bajan a 1.
- 1.9 s: la cobra se levanta (`CobraA` X +14°, `CobraB` X +10°, `CobraCabeza` X −28°) y sisea (se mece Z ±12° dos veces).
- 2.2 s: `CostillaD/I` se abren a ∓55° y el corazón se adelanta 0.6 studs.
- 2.4 s: cuatro sellos se dibujan en el piso a 15 studs y de cada uno sube un vaso canopo (de −9 a su altura en 0.6 s); empiezan a girar (una vuelta cada 12 s).
- 3.0 s: la quijada se abre (X −30°) y ruge: destello lima; las manos suben a (±3.5, +5.5, −2) con los mangos inclinados 14° al frente. 3.4 s: vuelve a pelear.

### Ataques que se suman en la fase 2

5. **Juicio del cráneo (rayo; la foto de ataque).** Aviso 1.0 s: la quijada se abre a −30°, las llamas crecen al doble, `Collar` baja X −13° y gira hacia un extremo; en el piso se dibuja con cuadros lima el arco que va a barrer (90°, de 12 a 34 studs del jefe), con los sellos por donde pasará. Golpe (1.6 s): rayo verde de bloques, de 1.3 studs de ancho en la boca a 4.6 en el piso, que barre el arco girando `Collar` en Y de +45° a −45°. Efecto: donde pega, cuadros concéntricos verdes, columna de luz y chispas cuadradas; por donde pasó quedan sellos ardiendo 4 s (daño si se pisan). Alcance: 34 studs. Se esquiva corriendo contra el sentido del barrido para cruzar por detrás del rayo, saliendo más allá de 34 studs o **poniéndose detrás de un vaso canopo: los vasos tapan el rayo** y dejan una sombra segura (y el rayo daña al vaso).
6. **Cerco de los cuatro (vasos canopos).** Aviso 1.2 s: los vasos dejan de girar y bajan a las cuatro esquinas de un cuadro de 28 studs centrado en un jugador; en el piso aparece el signo de cada vaso (cuadro de 6×6) y las cuatro líneas del cerco en lima. Golpe: cada vaso cae (daño en 8×8 studs) y entre vasos vecinos se enciende un rayo verde a 1.5 studs de altura: un corral cuadrado. A los 0.8 s el corral se cierra hacia el centro en 2 s y luego se apaga. Efecto: rayos rectos de bloques, chispas en las esquinas, cubos de polvo donde caen los vasos. Se esquiva **saltando el rayo** cuando llega (está a la altura de la rodilla) o saliendo del cuadro antes de que se encienda. Mientras están en el piso (3.5 s) los vasos son fáciles de golpear.
7. **Mordida de la cobra** (de relleno, rápida). Aviso 0.6 s: un cuadro lima de 4×4 con dos colmillos bajo el jugador más cercano (hasta 16 studs); la cobra echa la cabeza atrás (`CobraB` X +25°). Golpe: `CobraA` avanza 3 studs y `CobraCabeza` baja a X −60° en 0.12 s; salpicadura de cuadros verdes y 3 s de veneno. Se esquiva dando un paso fuera del cuadro.

En la fase 2 siguen los cuatro ataques de la fase 1 (el Gancho ya no lleva remate de mayal: lo remata la Mordida).

### Muerte (3.6 s)

- 0.0 s: el corazón pasa de verde a blanco y se le abren grietas lima; todo se congela.
- 0.4 s: las manos sueltan cayado y mayal (`Dedos` Y ∓20°, `Pulgar` Z ±25°), que caen y rebotan; las manos caen detrás.
- 0.9 s: las llamas se apagan (escala a 0 en 0.3 s), la quijada cuelga (X −40°), la cobra se desploma hacia delante.
- 1.3 s: los vasos canopos caen y se rompen, uno cada 0.15 s (cubos de piedra clara y una bocanada de cuadros verdes).
- 1.8 s: `MitadD/I` se cierran de golpe (a 0°) una última vez; del golpe sale polvo de oro.
- 2.2–3.4 s: de abajo hacia arriba todo se vuelve arena: `Punta`, escombros, `Pecho`, `Collar` y por último la máscara se deshacen en cubos de arena que caen en cascada y forman un montón.
- 3.6 s: sobre el montón queda el corazón, ya apagado y de piedra, que es la reliquia que suelta.

## (d) Su arena

**La Cámara del Sarcófago.** Sala funeraria hundida de unos 90 studs por lado, de losas de arenisca con arena en las juntas (como `JefeFaraonLosaA/B/C`) y algunas con el escarabajo labrado. En las cuatro esquinas hay nichos altos donde duermen los vasos canopos hasta la fase 2. Al centro, la tapa del sarcófago original está partida en dos: son los únicos dos parapetos de la sala (tapan el Muro de arena y el rayo). Del techo, pintado de estrellas, caen hilos de arena por las grietas; en las orillas la arena se amontona y hace lento al que la pisa. Antorchas de fuego normal que se vuelven verdes cuando la máscara se abre. Sin vacío ni caídas: el peligro es quedarse sin espacio entre sellos, charcos y el corral.

## (e) Punto débil y qué lo hace distinto

- **Punto débil: el corazón.** El oro y la piedra reciben 35 % del daño; el corazón, 100 %. En la fase 1 las costillas lo tapan (hay que pegarle por los huecos, de frente) y se abren 3 s después de cada ataque: con la reja abierta recibe el doble. En la fase 2 la reja queda abierta, pero cada vaso canopo vivo le quita 20 % al daño que recibe el corazón: hay que romper vasos (vuelven a los 25 s) o aprovechar cuando caen en el Cerco. Si el rayo del cráneo le pega a un vaso, lo daña.
- **Distinto a los demás:** no es un cuerpo con brazos y piernas, sino un busto que flota y que se abre como puerta; su cara son tres caras (la máscara, y luego dos medias máscaras con un cráneo en medio). Es el único que jala al jugador, el único cuyos satélites sirven a la vez de escudo suyo y de parapeto del jugador, y el único con un ataque que se salta. No da puñetazos: sus manos sólo llevan los cetros.

## Notas del taller

- No se tocó `taller.py`. Por fuera, en `faraon.py`: la clase `Piel` (caras que siguen relieves hondos y graban luz sobre cualquier material, porque `grabar` sólo trabaja sobre piedra), `tambor` (losas de esquinas en escalera), `arenar` (arena posada en repisas) y `vena` (grieta de luz a ras de la piel).
- `vistas()` de `fotos.py` quemaba la foto con tanto oro junto (resplandor fijo en 0.4): `fotos_faraon.py` trae su propia `hoja()` igual pero con resplandor 0.22.
- El archivo que recibí tronaba al correr (el escarabajo de la espalda no cabía en su cara: `pegar` fuera de la hoja). Ya corre de principio a fin.
- Las luces van fijas en la malla: los ojos de la cobra y las pupilas alumbran también en la fase 1. Para «despertar» la cobra en el juego habría que apagar `CobraCabeza_luz` hasta el cambio de fase.
- Sólo se vio en el visor del taller; no se ha probado en Roblox Studio.
