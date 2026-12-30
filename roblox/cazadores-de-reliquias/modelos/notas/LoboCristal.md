# LoboCristal (lobo_cristal.py → `armar(False)`)

Lobo azul noche con vientre, cara, pechera y punta de la cola claros; cresta de 8 cristales turquesa en el lomo (el mayor en la cruz).
24 mallas · 3,642 triángulos · textura 256×128 · lo más alto (orejas y cristal mayor) 6.25 studs; la coronilla queda a 5.4.

- **Piezas**: las 20 de `fiera.py` + `Melena` (extra fija, hija de `UpperTorso`, sin `cuelga` ni `flota`): es la pechera y la orilla de atrás de la melena.
  Sale del mismo lienzo del cuello, pero se queda con el pecho para que al aullar (el cuello gira ~60°) no salga volando hacia adelante.
- **Luz** `#57E8D8` (una sola): `Head_luz` (ojos, doblan la esquina para verse de frente y de lado), `UpperTorso_luz` y `LowerTorso_luz` (corazón de los cristales).
- **Polvo al caer**: pelaje `#3A4465` con algo de `#98A6C6`; esquirlas de cristal `#35C4C4` y un destello `#CFF4FA`.
- Boca: paladar y encías `#1E0E26`, lengua `#8C466E`, 4 colmillos y muelas; los colmillos de arriba asoman con la boca cerrada.
- Los lienzos vecinos llevan `corre` (4–6 centésimas de cubito) para que no haya dos caras en el mismo plano: sin eso parpadeaban cuello/cabeza y pierna/pie.

Lo que no quedó como quería
- Mide 6.25 studs con orejas y cresta (se pidió 5.6); `exportar` no avisa porque está dentro de su tolerancia. Si estorba, bajar 1–2 cubitos orejas y cristal mayor.
- De puro perfil los cristales se ven delgados (4 cubitos el mayor); de tres cuartos sí hacen cresta. Más gruesos empezaban a parecer joroba.
- El pelaje del costado todavía tiene algo de «moteado»; los mechones en relieve (melena, codo, nalga, cola, panza) son los que dan la lectura, no la pintura.
- Calcetines claros: contra la nieve se pierden un poco las patas a 60 studs; el cuerpo oscuro y la cresta sí se leen (`sal/LoboCristal_lejos.png`).
