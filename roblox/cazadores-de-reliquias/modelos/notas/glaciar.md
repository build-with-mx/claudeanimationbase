# Glaciar — «El Valle del Coloso Dormido»

24 piezas, 33 mallas, 3,608 triángulos. Nombres, orígenes y medidas finales.
Se hace con `python glaciar.py` (6 s), `glaciar.py choques` y `fotos_glaciar.py coloso|llegada|lugares|hoja|cara|pieza X|fila A,B alto giro`.
Las fotos son de mi visor (el vidrio va mezclado al 45 % con PIL); nada se ha visto en Roblox.

## Coloso (todas las piezas comparten el origen de ColosoHielo; centro del gigante z = −16.5)
- Cuello: y = 42 (ColosoCabeza ocupa y 41.5–55.5; el cuello baja 0.5 dentro del torso). Bisagra sugerida (0, 42, −16.5).
- Hombros: tope del torso y = 44; brazos cuelgan de x = ±20, y = 41 (ocupan y 9–43, x 14–25.5).
- Cintura/cadera: el torso empieza en y = 17; ColosoPiernas va de y 1 a 21: su bloque de y 17–21 queda escondido dentro del torso para que al subir 0.6 no se abra hueco.
- BrazoD (+X, su derecha) lleva aro de hielo y eslabones rotos; BrazoI el tajo.
- Luces: ColosoCabeza_luz (ojos, #FFC860, 3.5 × 1.75 cada uno), ColosoTorso_luz (corazón, #E8A040, cuadro de 4 × 4 en un marco de piedra: el rombo, de lejos, se leía como una cruz).
- ColosoVidrio: z −28 a −25.5 (2.5 de grueso), contorno escalonado igual al del hueco (no es rectángulo); hoyo de aliento en y 42–43.5.

## Medidas reales y triángulos
Ver `sal/Glaciar_tmp/medidas.txt` (salida de revisar_g). Único aviso: CristalB mide 5.3 de fondo (se pidió 5).

## Flojo
- Escalera izquierda del témpano algo regular; poca nieve arriba.
- Cascada: la foto de lugares no enseña la boca del pasillo ni al Jugador dentro; el pasillo no se revisó por dentro.
- Cueva: todavía se ve "construida" (dintel recto); interior no fotografiado.
- Estatuas: figura en relieve pintado, se lee a media distancia, de cerca es plana.
- Riscos: unión entre vecinos sólo vista en la foto de llegada, de lejos.
- CHOQUES comprobados sólo por caja envolvente contra la ficha, no caminando.
