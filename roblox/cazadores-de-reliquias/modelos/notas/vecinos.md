# Vecinos del refugio (siete personas con el esqueleto de 15 partes)

Cada uno: `<nombre>.py` (sin argumentos exporta; `vistas` = hoja de 4 lados; `fotos` = además el retrato). Lo común está en `vecinos_base.py`
(pieles, cara, mano, cuerpo en blanco `puntos/cabeza/tronco/brazo/pierna`, fotos y `hoja_vecinos`). 8 cubitos = 1 stud, frente −Z, pie en y=0.

| Modelo | Alto (studs) | Mallas | Triángulos | Textura | Luz | Acento |
|---|---|---|---|---|---|---|
| Herrera | 6.1 | 19 | 3120 | 256×128 | turquesa `#2BF0E0` (broche), naranja `#FF7A1E` (cara del martillo al rojo) | naranja |
| Mercader | 5.6 | 19 | 2684 | 256×256 | turquesa (broche del sombrero), amarillo `#FFD35A` (farol) | azul rey |
| Guardiana | 5.5 | 19 | 3098 | 256×128 | turquesa (broche de la capa), violeta `#B46CFF` (gema del báculo y cristales) | violeta |
| Maestra | 5.9 | 17 | 2708 | 256×128 | turquesa (broche del peto) | bronce con verde |
| Cartografo | 6.2 | 17 | 2548 | 256×128 | turquesa (broche de la solapa) | crema con rojo |
| Hortelana | 5.6 | 17 | 2592 | 256×128 | turquesa (broche del tirante) | amarillo con verde |
| Abuelo | 5.4 | 17 | 2684 | 256×128 | turquesa (broche del poncho) | granate |
| Cazador | 6.3 | 20 | 3006 | 256×256 | turquesa (broche del gremio) | capa jade con orilla de oro, barba de plata (notas en `cazador.md`) |

El alto es a la coronilla; sombreros, chongo y borla se pasan hasta 1 stud.

## Mano / objeto y piezas que cuelgan o flotan
- **Herrera** (talar): martillo en la mano derecha, pieza `Arma` (cabeza hacia −Z, cara de abajo al rojo). Cuelga `Paliacate` (de Head, atrás).
- **Mercader** (platicar): manos libres y chicas. Cuelgan de UpperTorso `Sarten` (a su derecha) y `Farol` (a su izquierda, con luz). La mochila y los tapetes son parte del pecho.
- **Guardiana** (reposo / hechizoInicio): sin capucha (va caída como cuello ancho y bolsa en la espalda); pelo plateado partido en medio, diadema de oro con gema pintada, chongo con dos pasadores. El báculo es parte de `RightHand` (ya no hay `Arma`): vertical con el brazo colgando, por fuera del brazo (x 15–17 cubitos), punta a 1 cubito del piso y gema a y 48–53 (9 arriba de la coronilla), la gema es la `_luz` de esa mano. Cuelga `Trenza` (de Head, sobre su hombro izquierdo). Flota `Cristales` (de UpperTorso, giran en Y por arriba de la cabeza, y≈53–58, radio 15).
- **Maestra** (brazosCruzados): manos libres. La espada de madera va fija en la espalda (parte del pecho). Cuelga `Faja` (de LowerTorso, a su izquierda).
- **Cartografo** (platicar): el mapa abierto es parte de `LeftHand`; la derecha señala. Los tres tubos van fijos a la espalda. Cuelga `Bufanda` (de UpperTorso, atrás).
- **Hortelana** (regar): regadera en la derecha, `Arma` (pico hacia −Z). Las trenzas son parte de la cabeza. Nada cuelga ni flota.
- **Abuelo** (sentadoPlatica): la taza de chocolate es parte de `RightHand`. Cuelga `Barba` (de Head, al frente). El poncho llega sólo a la cintura para no atravesar las piernas al sentarse.

## Lo flojo
- Guardiana: en hechizoInicio la mano izquierda sube junto al cachete (no tapa ojos ni boca); la gema del báculo (y 48–53) queda casi a la altura de los cristales (y≥53) y de lado pueden rozarse a la vista; la cabeza sigue algo cuadrada.
- Hortelana: al regar, la roseta de la regadera pasa cerca de la barbilla vista de ¾; el ala del sombrero le da sombra a los ojos.
- Abuelo: en sentadoPlatica la mano de la taza sube frente a la barba y la taza casi no se ve; la cara es chica entre gorro, cejas y bigote.
- Mercader: mangas crema anchas, de lejos parecen cajas. Maestra: es la más sobria; se reconoce más por la hombrera con musgo que por la silueta.
- Herramientas: `fotos.vistas` lanza 4 procesos; `vecinos_base._fotos()` lo deja en uno sin tocar `fotos.py`.
