# Cazador (el viejo cazador: el vecino que da las misiones)

`cazador.py` → `sal/Cazador.glb/.json/_color.png`. Sin argumentos exporta; `vistas` (4 lados), `fotos` (además el retrato), `oficio` (hoja con reposo, platicar, llamar, asentir), `fila` (junto a Herrera, Abuelo y Jugador), `lejos` (`sal/caz_lejos.png`: a 30 y 50 studs en tamaño de celular, color y silueta en negro, junto al Abuelo).

| Alto | Mallas | Triángulos | Textura | Luz |
|---|---|---|---|---|
| 6.3 studs a la coronilla (capucha 6.88, pomo de la espada 7.49) | 20 (15 del cuerpo + Espada + Capa + Capa2 + 2 `_luz`) | 3,006 | 256×256 (usada 53 %) | turquesa `#2BF0E0`: broche del gremio (pecho, a su izquierda) y núcleo del cubito del Guardián (cinturón) |

- **Color que manda:** jade / turquesa oscuro `#10585D` (capucha, esclavina, hombros, caídas del frente y capa), con orilla dorada. Debajo, túnica crema y cuero café.
- **Cabeza:** capucha ancha y abierta en arco (no marco cuadrado), filo dorado en relieve, piquito con borlita atrás; flequillo, cejas pobladas y barba de plata corta y cuadrada, partida en dos trencitas con anillo de oro; cicatriz rosada que cruza su ceja derecha; boca abierta que sonríe de lado. Los dos ojos se ven.
- **Espada** (pieza `Espada`, fija a `UpperTorso`, sin `cuelga`; gira en el centro de la guarda, `giro=(0,0,-35)`): 7.5 studs de largo, hoja ancha envuelta en tiras de tela (una se soltó y deja ver la hoja), guarda dorada en V dispareja (un brazo largo a 45° y un muñón), puño encintado y pomo con piedra jade. El puño asoma sobre su hombro derecho. No lleva luz.
- **Cuelga:** `Capa` (de `UpperTorso`, atrás; tope 22, dura 90) y `Capa2` (de `Capa`; tope 30, dura 70, orilla dorada mordida). Las dos con `atras=True`.
- **Trofeos** en el cinturón (parte de `LowerTorso`): a su derecha el cubito de piedra con núcleo turquesa (Guardián), al centro la pluma roja→amarilla (Fénix), a su izquierda la escama verde (Dragón).
- **Manos libres.** Retrato: `hombro=(-15,0,14) codo=(-35,0,0)` derecha; `hombro=(-55,0,-12) codo=(-55,0,0)` izquierda; cámara `(6.5, 5.0, -14)` (del lado de la espada).

## Lo flojo
- De frente la espada sólo enseña el puño, la guarda y un pedazo de vendas sobre el hombro; la hoja entera se ve de lado y por atrás. En la silueta a 50 studs el puño es una barrita diagonal: se nota, pero es delgada.
- La guarda en V con el puño en medio, vista de frente, parece una horquilla; no es cruz ni medialuna, pero tampoco se lee «espada» tan claro como por atrás.
- La pluma del Fénix, tan chica, parece una llamita; la escama parece una gema verde.
- La capa es tiesa a propósito (para no meterse en la espada): al agacharse en `llamar` se queda pegada a la espalda en vez de colgar.
- Al asentir, las trencitas de la barba se meten 1–2 cubitos en el pecho; al girar la cabeza la capucha roza la espada.
- 20 mallas: justo en el tope. Si hiciera falta bajar, `Capa2` puede unirse a `Capa`.
- Herramienta: `oficio.py`/`mueve.py` truenan hoy («attempt to index nil with 'Stats'») porque `herramientas/simulador/motor.luau` del repositorio ahora espera la tabla `PERMISOS` (la pone `simular.py`) y `mueve.py` no se la pasa. No toqué nada: `cazador.py` (`_motor()`) arma una copia temporal del motor con `permisos.luau` pegado y la borra al terminar. Los demás vecinos tendrán el mismo problema al correr `oficio.py`.
