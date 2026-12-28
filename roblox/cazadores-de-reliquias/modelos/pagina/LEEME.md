# Dibujos de la página del juego

El icono (el cuadrito) y, cuando haga falta, portadas nuevas. Se toman los modelos del juego (`.herramientas/mallas/`), se acomodan con luz de verdad en Blender (`bpy`) a 256 × 256 y se terminan como pixel art: contorno oscuro, orillas con luz, fondo a cuadritos y resplandor.

- `base.py`: cargar un modelo y mover sus piezas, figuras de cubitos, cámara, luces y la foto con sus tomas (color, pieza, orilla, distancia y sólo lo que brilla).
- `heroe.py`, `espada.py`: el cazador de pelo claro y su espada de fuego, esculpidos en cubitos. `Heroe().pose(...)` lo acomoda.
- `escenas.py <cual> [lado] [muestras]`: arma y retrata. `dra` = Dragón de Jade y la luna (**el icono de hoy**), `dram` = igual con luz morada, `caz` = el cazador de cerca, `lev1`/`lev2` = el Leviatán, `levc` = el cazador frente al Leviatán.
- `pixel.py`, `compone.py <cual>`: fondo, contorno y resplandor. Deja `.herramientas/pagina/<cual>.png` (512 × 512).

```
python escenas.py dra 256 128 && python compone.py dra
```

Gustos ya conocidos de quien manda en el juego: un solo personaje grande, un color que mande y nada amontonado. Se revisa siempre en chiquito (56 puntos), como sale en el celular, y se enseña antes de subirlo con `herramientas/pagina.py cambiar <juego> icono`.
