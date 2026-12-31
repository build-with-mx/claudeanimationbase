# Guía para esculpir las crías de los jefes (las mascotas)

Juego de Roblox «Cazadores de Reliquias» (ruinas antiguas, todo en PIXEL ART de cubitos). El dueño pidió: **«que cada jefe que derrotes pueda ser tu mascota y salga al lado de tu personaje en pequeño»**. Son nueve: la CRÍA de cada jefe. Caminan, vuelan o flotan junto al jugador, lo ayudan a pelear, brincan de gusto cuando gana y se duermen si se queda quieto. Tienen que dar ganas de ganárselas: **quien las vea debe decir «¡qué bonita!» y reconocer al jefe en un segundo.**

Lo que ya sabemos de su gusto: ama al jefe de cubos (el Guardián), la portada del Leviatán («está hermosa»: un solo personaje grande, un color que manda, nada amontonado) y el Dragón de Jade frente a la luna. Rechazó lo recargado, lo genérico y lo tieso. Dijo que **cuadrado no significa rígido**.

## Mira primero (con Read)
- `sal/_jefes9.jpg`: los nueve jefes juntos. Son los papás: tus crías llevan **sus mismos materiales, sus colores y sus dos o tres rasgos más famosos**.
- El retrato grande de cada uno de los tuyos: `sal/frente.png` (Guardián) y `sal/JefeAlba_frente.png`, `sal/JefeFaraon_frente.png`, `sal/JefeAutomata_frente.png`, `sal/JefeGuerra_frente.png`, `sal/JefeFenix_frente.png`, `sal/JefeLeviatan_frente.png`, `sal/JefeDragon_frente.png`, `sal/JefeDios_frente.png`. Sus materiales (tonos exactos) están al principio de `guardian.py`, `alba.py`, `faraon.py`, `automata.py`, `guerra.py`, `fenix.py`, `leviatan.py`, `dragon.py`, `dios.py`: cópialos de ahí.
- `cria.py` (la base, corta; léela completa), `cria_prueba.py` (cómo se usa: NO es el nivel de arte), `sal/CriaPiedra_mueve.jpg` (cómo se mueven ya) y `sal/crias_celular.jpg` (de qué tamaño se ven).
- `GUIA.md`, sólo la sección «El taller» (la API de `Lienzo`, `Material`, `Caras`, dibujos). `chico.py`, sólo la función `extra` (lo que cuelga o flota).

## Qué se busca
1. **Pocos cubitos, grandes y bien puestos.** Miden de 24 a 34 cubitos de alto. En el celular la cría mide unos 60 pixeles: cada cubito se ve de 2. La cara es un icono de 16×16: dibújala cuadrito por cuadrito. Un remache de un cubito casi no se ve; una franja de 2, sí. Nada de ruido (`ruido` ≤ .35) ni de detalle parejo por todos lados.
2. **Cabeza enorme** (de la mitad a dos tercios del alto), cuerpo chiquito, manitas y patitas gordas. Redondeada con `bisel` donde ayude: los cubos puros se ven duros y una cría es blandita.
3. **Ojos grandes, separados y bajos en la cara**: es lo que enamora. De 3×4 a 5×6 cubitos, con su brillo (un cubito casi blanco arriba) y su color encendido. Van aparte con `C.ojos` para que parpadee; en la cara, debajo, se pinta **el ojo cerrado** (un arquito o una raya oscura; `feliz` y `duerme` lo enseñan un buen rato, así que hazlo lindo). La cara tiene expresión: curiosa, terca, orgullosa, somnolienta… cada una la suya.
4. **Una silueta que no se confunda con ninguna otra** de las nueve, ni en negro ni a 30 pixeles: orejas, cresta, casco, tocado, alas, cola.
5. **Un color que manda + un acento + una luz.** Contraste fuerte entre la cara y lo que la rodea, y entre los brazos y el cuerpo.
6. **Algo que cuelga o flota** (1 o 2 piezas con `C.extra`): un brote en la cabeza, un listón, una llave que gira, dos piedritas dando vueltas. Se mueve solo y da muchísima vida.
7. Un detalle gracioso y tierno que el jefe no tiene (el casco le queda grande, le falta un diente, lleva un brote de flor…). Uno, no cinco.

## Las nueve (idea; mejórala si se te ocurre algo más lindo, sin perder al jefe)
**A pie** (`camina`: paso de pato y, con prisa, brinquitos)
- **CriaPiedra — «Guardiancito»** (jefe de cubos). Un solo cubo de piedra clara: cabeza y cuerpo son lo mismo (`C.cuerpo` solo, sin cabeza aparte, o una cabeza-cubo sobre un cuerpecito). El núcleo dorado del jefe es su **único ojo**, cuadrado y enorme, con centro claro; cerrado es una raya. Esquinas de oro, dos rombitos o espirales turquesa de mejillas, puñitos de piedra con su cuadrito turquesa, musgo que le cuelga como fleco y **un brote de dos hojas** en la coronilla que se mece. Terco y noble.
- **CriaAutomata — «Tuerca»** (robot en ruinas). Juguete de cuerda: cuerpo de barrilito de cobre con verdín, un engrane en el pecho, cabeza de caja con **un ojo grande de linterna amarilla** y otro chiquito apagado o tapado con una placa, antena con foquito que se bambolea, un puño grandote y una manita, y en la espalda **la llave de cuerda que gira** (`flota` con `eje` (0,0,1)). Torpe y servicial.
- **CriaGuerra — «Guerrerito»** (Señor de la Guerra). **El casco le queda enorme**: casi todo él es casco violeta oscuro con filo de oro y un penacho rojo que se mece, y en la rendija, dos ojos naranjas redondos. Debajo asoman unos pies con botas. Escudito rojo en la izquierda (con los galones del jefe) y espadita corta en la derecha. Bravucón. OJO: la nariguera con la ceja no debe leerse como una cruz.
- **CriaFenix — «Polluelo de Ceniza»** (Fénix). Un pollito redondo y esponjado, rojo vino abajo y naranja en las puntas, con pecho más claro, pico dorado grande (`C.quijada` para la parte de abajo: sopla fuego), tres plumas de copete encendidas, alitas cortas que aletean, colita de tres plumas con la punta ardiendo y patitas doradas. En el pecho, el rombo dorado del jefe. Glotón y cariñoso. Que sea un ave de fuego, no un pollo de granja.

**Por el aire**
- **CriaAlba — «Albita»** (espada viviente; `flota`, ataca de punta). Una espadita ancha y corta, como paleta, de hoja clara con su canal violeta. El arriaz es su carita: placa dorada con **un ojo rosa grande**, y a los lados **dos alitas de plumas doradas levantadas en V** que aletean. Pomo con el solecito. OJO: una espada parada parece cruz: por eso la hoja es ANCHA (de un tercio a la mitad del largo), las alas van hacia arriba en V y nunca rectas de lado. La hoja cuelga hacia abajo; el punto del cuerpo va a la altura del arriaz. Orgullosa y elegante.
- **CriaFaraon — «Faraoncito»** (Faraón Maldito; `flota`). Cabezota con el tocado de rayas doradas y azules (más ancho que el cuerpo), cara de oro con dos ojos verdes encendidos, barbita postiza a rayas y una cobrita al frente. Cuerpecito envuelto en vendas que se afila hacia abajo como fantasma, con la punta de la venda suelta colgando; dos manitas sueltas y en una, el cayado (gancho) a rayas. Mandón y chistoso.
- **CriaLeviatan — «Leviatancito»** (serpiente del abismo; `nada` en el aire). Cabezota azul marino con hocico corto y dos colmillitos de abajo, ojos celestes enormes a los lados pero vistos de frente, **orejas-aleta en abanico**, dos cuernitos de coral rojo, panza color hueso. Cuerpo que se afila hacia atrás en 3 o 4 tramos (`C.cola(1…4)`) con crestita y aleta de luna al final. Largo total de 40 a 52 cubitos, alto de 20 a 26. Travieso.
- **CriaDragon — «Dragoncito de Jade»** (Dragón de Jade; `vuela`). Cabezota verde jade con melena menta en picos, cuernitos hueso, ojos violeta enormes, bigotes dorados que cuelgan, panza lila, alitas violeta con huesos verdes y puntitas doradas (que aletean de verdad: cada ala de 12 a 16 cubitos), patitas que cuelgan (`C.pies`) y cola en 2 o 3 tramos con su penacho de cristal de jade. Es el favorito del dueño: el más hermoso de todos.
- **CriaDios — «Diosecito Olvidado»** (`flota`). Un ídolo de piedra gris en chiquito: cabezota con tocado de oro escalonado y su rombo, orejeras de oro, ojos celestes encendidos medio dormidos, túnica-pedestal de dos escalones por cuerpo, dos manitas de piedra **sueltas** a los lados con su rombo celeste en la palma y dos tablillas chiquitas que le dan vueltas (`C.extra(…, flota=…)`). Solemne y tierno. OJO: nada de aro ni rayos detrás de la cabeza (parecería santo) ni postura de figura religiosa real.

## Cómo se arma
`from cria import *` trae todo el taller. Lee la cabecera de `cria.py`. Lo importante:
- Medidas en cubitos, frente a **−Z**, +X a SU derecha, piso en y = 0. Las que caminan: suelas en y = 0 exacto. Las que flotan o vuelan se esculpen igual, con lo más bajo cerca de y = 0: el juego las levanta.
- Se esculpen en reposo: brazos colgando rectos y un poco abiertos, alas abiertas de lado (se cierran y se abren solas), cola hacia atrás.
- Las partes vecinas se enciman 1 o 2 cubitos para que no se abran huecos al girar (la cabeza gira ±42° y se ladea 22°; los brazos llegan arriba de la cabeza; las alas suben 60° y bajan 25°).
- **`C.ojos`**: placa de 1 cubito que sobresale 1 de la cara (mira `cria_prueba.py`). Al cerrarlos se mete 2.4 cubitos: detrás tiene que haber cabeza maciza y nada pintado que se le encime.
- Lo que brilla (`Material(luz="#…")`) va con derrame bajo (1) para no lavar la cara.

## Presupuesto (hasta 16 jugadores juntos en un celular)
Meta: **1,000 a 2,400 triángulos** (tope 3,000), **≤ 14 mallas** contando las `_luz` (tope 16), textura **128×128** si cabe (tope 256×256). Uno o dos colores de luz.

## Lo que nunca debe parecer
Ninguna cruz (ni en cascos, correas, espadas, remaches), ninguna estrella de seis puntas, ningún remolino de pocos brazos, ninguna runa con forma de flecha ni de línea con dos brazos arriba, ningún aro detrás de la cabeza, ninguna calavera humana realista. Los rombos y las espirales cuadradas sueltas están bien; dos en espejo, también. Todo se dibuja desde cero: nada copiado de otros juegos, series o películas (que el dragoncito no recuerde a uno famoso, ni el robot, ni el golem).

## Cómo trabajar
Ciclo por cría (mínimo cuatro vueltas):
1. Bloques grandes y colores. `python mueve_cria.py CriaX` → míralo con Read: silueta, huecos, brazos que atraviesan, si se ve viva.
2. `vistas("CriaX")` de `fotos.py` → los cuatro lados. **La espalda importa mucho**: es lo que más ve el jugador, porque la mascota camina con él dándole la espalda a la cámara.
3. `mueve_cria.py celular CriaX` → `sal/crias_celular.jpg`: junto a una persona, al tamaño real del celular. ¿Se sabe quién es?, ¿se ven los ojos cuando voltea?, ¿se confunde con el piso?
4. Corrige y repite. Sé tu crítico más duro: ponla al lado de su papá. ¿Es ella? ¿Es tierna o sólo es chiquita? ¿Se ve tan limpia y rica como el Guardián?
