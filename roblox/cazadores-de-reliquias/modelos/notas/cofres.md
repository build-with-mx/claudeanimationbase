# Cofres del tesoro en pixel art

Archivo: `cofres.py` (usa `Modelo` del taller, sin `chico.py`). `python cofres.py` genera los cuatro; `python cofres.py fotos` además `sal/cofres.png` (cerrados arriba, abiertos abajo) y `sal/cofres_vacios.png` (abiertos ya sin tesoro, y cerrados por detrás).
Caja de 48 × 32 cubitos, frente a −Z, todo apoyado en y = 0. Losa de ruina de 58 × 42 (y 0–3), caja y 3–23, tapa desde y 23.

| Tipo | Triángulos | Mallas | Textura | Luz | Mide (studs, con adornos) |
|---|---|---|---|---|---|
| `CofreComun` | 4,142 | 6 | 256×256 | #FFD34A | 7.3 × 6.1 × 5.4 |
| `CofreRaro` | 3,432 | 8 | 256×256 | #60C4FF | 8.0 × 6.6 × 5.6 |
| `CofreInfernal` | 3,636 | 7 | 256×256 | #FF581E | 8.9 × 6.8 × 5.4 |
| `CofreElegido` | 3,854 | 8 | 256×256 | #FFE282 | 9.5 × 7.4 × 5.3 |

## Piezas (iguales en los cuatro)
| Pieza | Padre | Articulación (cubitos) | Qué es |
|---|---|---|---|
| `Caja` | "" | (0, 0, 0) | losa de ruina + caja hueca con forro; lo que no se mueve (raíces, cristales de la esquina, dientes de abajo, alas) |
| `Tapa` | `Caja` | (0, 23, 16): bisagra arriba y atrás | tapa hueca con forro por dentro |
| `Tesoro` | `Caja` | (0, 6, 0) | montón de monedas con gemas, monedas sueltas, destellos y una reliquia |
| adorno | `Caja` | sobre el cofre | flota (`flota = {eje, gira rad/s, sube en studs, fase}`, igual que en los enemigos chicos) |

**Abrir:** en las fotos del taller la tapa se abre con `rot = [+105, 0, 0]` (ejes del taller: frente −Z). El .glb se guarda con los ejes volteados (−x, y, −z), y ahí es el giro de **−105°** que pide el juego. Abierta queda casi parada, echada 15° hacia atrás, y no toca la caja.

**Por la rendija sale luz:** la última hilera de la caja está metida un cubito y es de luz; cerrado se ve como una raya encendida entre tapa y caja, abierto es el borde brillante de la boca.

## Cada cofre
- **CofreComun** — tablones viejos, flejes, esquineros y cerradura de bronce con pátina; el ojo de la llave está encendido. Un fleje de la tapa está roto. Raíces que suben de la losa por dos esquinas y cruzan la tapa; musgo encima y escurriendo. Forro de terciopelo rojo con rombos; en el fondo vacío quedan dos monedas, un rubí y una telaraña. Tesoro: monedas de oro, gemas, perlas, una daga y un **ídolo de jade con tocado de oro**. Adorno `Luciernagas`: cinco puntos de luz que dan vueltas despacio.
- **CofreRaro** — madera azul noche con estrellas de luz, marco y filigrana de plata, cerradura de rombo con un cristal encendido, media luna en la tapa. Cristales celestes revientan la tapa por un lado y brotan de la losa en dos esquinas. Forro morado con una estrella de plata al fondo. Tesoro: monedas de plata, zafiros y amatistas, una diadema y un **orbe de cristal**. Adorno `Cristales`: tres esquirlas que giran arriba.
- **CofreInfernal** — hierro negro remachado; la tapa es una cara: ceño de hierro, dos ojos rasgados de lava, cuernos de hueso (el izquierdo roto), cresta de púas, y colmillos que muerden por delante de la caja contra los de abajo. Grietas de lava en el frente y en la losa; huesos tirados. Por dentro es carne y el fondo es un pozo de lava. Tesoro: oro viejo, rubíes, una daga negra y un **cráneo con cuernos y ojos de lava**. Adorno `Brasas`.
- **CofreElegido** — un templo chico: caja de mármol con vetas, zócalo, cornisa y columnas de oro, puerta con un sol de centro encendido; la tapa es un tejado a dos aguas con frontón, cumbrera y remates de oro. A los costados, alas de bloque (brazo de oro y cinco plumas de mármol). Forro azul con un sol de oro bordado al fondo. Tesoro: oro, perlas, un cetro y una **corona con alas**. Adorno `Sol`: un sol de oro con centro de luz que gira sobre el cofre.

## Colores de luz
Común #FFD34A · Raro #60C4FF · Infernal #FF581E · Elegido #FFE282. Un solo color por cofre.

## Lo que no quedó como quería
- El Elegido y el Infernal se salen de la losa de 60 × 44: las alas llegan a ±38 cubitos (9.5 studs de ancho) y los cuernos a ±36. Si estorban en el mapa hay que encogerlos.
- Las reliquias chicas se leen regular a distancia: el orbe del Raro parece un cubo azul y la corona del Elegido se pierde entre el oro. El ídolo de jade y el cráneo sí se distinguen.
- Con la tapa abierta, el adorno que flota (sol, cristales, brasas) queda delante del forro de la tapa; se ve bien, pero si el juego prefiere otra cosa puede esconderlo al abrir.
- Los dientes de arriba del Infernal van en la tapa: abierta, apuntan hacia atrás.
- La espalda de los cuatro es sencilla (tablones, placas, mármol con vetas): casi todo el detalle está al frente y arriba.
- El signo del giro (−105°) y que el juego lea `flota` en los cofres no lo pude probar aquí: sólo en el visor del taller.
- Error mío ya corregido: el montón de monedas salía con casillas desalineadas y gastaba 1,800 triángulos; ahora ronda 1,000. Las herramientas no fallaron.
