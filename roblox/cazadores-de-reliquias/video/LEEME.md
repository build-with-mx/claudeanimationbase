# Videos del juego para redes

Estos programas arman un video vertical (1080×1920, 30 cuadros por segundo, 17 o 18 segundos) con escenas del juego de verdad: el simulador corre
el código del juego, robots hacen la escena y cada cuadro se dibuja con nuestros modelos. La luz se ve un poco distinta a la de Roblox, así
que al publicarlo hay que decir que son escenas de prueba. No se usa nada prestado: la música es la nuestra y los truenos se hacen con números.

| Programa | Qué hace |
|---|---|
| `guion.py` | **Lo que se cambia para hacer otro video**: qué se filma, en qué orden, cuánto dura cada toma y qué dice en cada idioma |
| `guion_valle.py` | el guion del valle nevado: se escoge con `GUION=valle` antes de cada orden, y sus tomas quedan aparte |
| `guion_mascotas.py` | el de las mascotas (`GUION=mascotas`): el Dragón cae, su cría nace y se va contigo, y las otras ocho frente a sus jefes |
| `filma.py` | filma las tomas del guion con las vistas `pruebas/vistas/video-*.luau` |
| `calma.py` | quita el parpadeo y estira las tomas a lo que duran en el video (cámara lenta) |
| `arma.py` | junta las tomas con sus letreros, el logo y la música |
| `destellos.py` | cuenta los destellos por segundo: más de 3 le pueden hacer daño a una persona sensible a la luz |
| `musica.py`, `letras.py` | la mezcla de la canción y los letreros de pixeles; los usa `arma.py` |

Hacen falta Python con `numpy` y `pillow`, y `ffmpeg`. Desde la raíz del repositorio:

```
V=roblox/cazadores-de-reliquias/video
python3 $V/filma.py                                    # todas las tomas (como 12 minutos); con nombres, sólo ésas; cps=3 para una muestra
python3 $V/calma.py
python3 $V/arma.py video.mp4 es JefeDragon.wav         # es, en o pt; con «prueba» al final sale chico y rápido
python3 $V/destellos.py video.mp4                      # tiene que decir «Pasa»
```

`JefeDragon.wav` es la grabación de la canción del guion; la toca `modelos/musica` (ver su `LEEME.md`). Si el guion pide además una canción
tranquila para el principio (`CUNA`; en el del valle, `Nieve.wav`), su grabación va en la misma carpeta. Todo lo demás queda en
`.herramientas/video/`, fuera de git.

## Las seis vistas

- `video-jefe`: un jefe haciendo un ataque frente al cazador. `que=calma3`, `furia1`, `alerta`, `fase`, `muerte` o `quieto`.
- `video-poder`: un ataque de una reliquia, visto desde atrás de quien lo lanza. De noche (`cielo=Cima`) luce mucho más.
- `video-cofre`: el cazador llega a un cofre y sale su reliquia.
- `video-amigos`: varios cazadores contra un jefe, cada quien con su ataque y su momento.
- `video-mascota`: una cría nace donde cayó su jefe (`que=nace`), se presenta frente a él (`retrato`), corre contigo (`paseo`), pega (`pega`) o salen las nueve (`todas`).
- `video-valle`: el valle nevado. El coloso abre los ojos, los lobos se te vienen encima, el alfa aúlla, o la grieta de las ruinas.

La cámara se escribe como `cam=segundo:x,y,z>x,y,z:campo|…`: dónde está, a dónde mira y cuánto abarca, medido desde el jefe o el cofre
(en el valle, desde su centro).

## Lo que aprendimos

- Una sola cosa grande por toma, y que se entienda en medio segundo. El cazador a un lado: si queda en medio, tapa la cara del jefe.
- La primera imagen decide si la gente se queda: el jefe más impresionante, ya atacando, con una pregunta corta.
- El corte principal cae justo cuando entra la parte fuerte de la canción, y los demás van a su pulso.
- Una cámara que vuela rápido sobre franjas claras y oscuras (escalones con nieve) parpadea, y al quitarle el parpadeo sale borrosa: más lento.
- Un enemigo que corre derecho a la cámara vale más que verlo pelear de lado: se corta justo antes de que pase junto a ella.
- Las criaturas de colores resaltan mucho más sobre la nieve, con el glaciar atrás, que entre el pasto.
- Abajo del 73 % de la pantalla y en la orilla derecha van los botones de la aplicación: ahí no se pone nada que haya que leer.
- Antes de darlo por bueno hay que verlo cuadro por cuadro: un mástil inclinado o una espada frente a un sol pueden parecer otro símbolo.
