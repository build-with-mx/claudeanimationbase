# La música del juego

Todas las canciones son propias: están escritas nota por nota en estos programas y las toca una orquesta libre (FluidSynth con los sonidos
FluidR3 GM, los dos con licencia MIT). No se usa ninguna melodía de otro juego.

| Programa | Canciones |
|---|---|
| `temas_mundo.py` | Refugio (ocarina), Ruinas, Roja |
| `temas_zonas.py` | las de cada tierra nueva: Nieve (la canción de cuna del coloso) |
| `temas_jefes.py`, `temas_jefes2.py`, `temas_jefes3.py`, `temas_dios.py` | una por jefe: golpe de entrada, vuelta tranquila y parte furiosa |
| `tonadas.py` | Victoria, Reliquia, Nivel, Caida |
| `ambiente.py` | Cascada: el agua del acueducto, un ruido que da vueltas sin que se note la costura |

1. Hace falta `apt-get install fluidsynth fluid-soundfont-gm ffmpeg` y Python con `numpy` y `pillow`.
2. `python temas_mundo.py Refugio` compone una (cerca de un minuto); sin nombre, todas las de ese archivo. Quedan en `.herramientas/musica/sal`
   como `.ogg` y `.json` (el `.json` dice cuánto dura, qué pedazo se repite y a dónde salta cuando el jefe se enfurece).
3. `python revisa.py Refugio` mide volumen, picos y que la vuelta no se note; `python parecidos.py Refugio` avisa si se parece a una melodía famosa.
4. Desde la raíz: `python3 herramientas/canciones.py roblox/cazadores-de-reliquias .herramientas/musica/sal Refugio …` las sube y apunta sus
   tiempos en `src/shared/Partituras.luau`. En el juego las toca `src/client/Musica.luau`.
