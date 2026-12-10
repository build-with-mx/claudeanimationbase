# Obby Escalada — nuestro primer juego de Roblox

Una carrera de obstáculos (obby) de 10 etapas que sube hacia el cielo sobre un mar de lava.
**Todo el mapa se construye con código** (Luau), así que para cambiar el juego basta con editar números en `Config.luau`.

| # | Etapa | Qué tiene |
|---|-------|-----------|
| 1 | Calentamiento | saltos fáciles |
| 2 | Suelo de lava | pasarela con franjas mortales |
| 3 | A trepar | escalera de mano (truss) de 20 studs |
| 4 | Baldosas traicioneras | baldosas que desaparecen al pisarlas |
| 5 | Plataformas móviles | dos plataformas que van y vienen sobre la lava |
| 6 | El molino | barra mortal que gira |
| 7 | Vigas finas | vigas de 2 studs en zigzag |
| 8 | Trampolines | te lanzan 14 studs hacia arriba |
| 9 | Todo junto | móvil + lava + baldosas |
| 10 | La última prueba | dos barras giratorias y saltos que suben |

Además trae: checkpoints numerados, tabla de jugadores (Etapa y Victorias), cronómetro,
aviso de checkpoint, confeti y pantalla de victoria con botón "Jugar de nuevo",
y guardado del progreso en DataStore.

## Abrirlo en Roblox Studio (lo más fácil)

1. Instala [Roblox Studio](https://create.roblox.com/) en tu PC.
2. Descarga `ObbyEscalada.rbxlx` de esta carpeta.
3. Haz doble clic en él (o en Studio: **File → Open from File…**).
4. Pulsa **Play** (F5). Controles: **WASD** para moverte, **Espacio** para saltar, ratón para la cámara.

En la ventana **Output** debe salir `[Obby] Mapa listo: 10 etapas.`

## Jugar en celular o tablet

Roblox agrega solo los controles táctiles (joystick a la izquierda, botón de saltar a la derecha),
y la interfaz del juego se encoge sola para caber en pantallas pequeñas.

- **Probarlo como celular en Studio:** pestaña **Test → Device** (o el icono de celular arriba del visor)
  y elige un teléfono, por ejemplo iPhone o Galaxy. Luego pulsa Play.
- **Jugarlo en tu celular de verdad:** publícalo (ver abajo), revisa en **Game Settings → Basic Info →
  Playable Devices** que estén marcados *Phone* y *Tablet*, y ábrelo desde la app de Roblox en tu
  celular (aparece en **Creations** de tu perfil). Si el juego es privado, solo tú puedes entrar;
  para invitar amigos ponlo en **Public**.

## Cómo está organizado

```
src/
  shared/Config.luau            → ReplicatedStorage/ObbyCompartido/Config   (las etapas y ajustes)
  server/init.server.luau       → ServerScriptService/Obby                  (script principal)
  server/GeneradorMapa.luau     → construye las plataformas, checkpoints y la lava
  server/Mecanismos.luau        → lava mortal, baldosas, plataformas móviles…
  server/Progreso.luau          → etapas, checkpoints, victorias y guardado
  client/HUD.client.luau        → StarterPlayerScripts: interfaz del jugador
  client/Trampolines.client.luau → StarterPlayerScripts: el salto de los trampolines
```

## Hacer cambios

- **Etapas nuevas o más difíciles:** edita `Config.Etapas` en `src/shared/Config.luau`. Cada etapa es una
  lista de tramos (`Saltos`, `Lava`, `Escalera`, `Desaparece`, `Movil`, `Giratorio`, `Trampolin`);
  los parámetros de cada uno están explicados al inicio del archivo.
- **Obstáculos a mano:** en Studio, a cualquier parte que pongas le puedes añadir una etiqueta (Propiedades → Tags):
  `Mortal`, `Desaparece` o `Trampolin` (con el atributo numérico `Fuerza`), y funcionará igual que las del generador.
- **Volver a crear el `.rbxlx`** después de editar los archivos: `python3 construir_lugar.py`.
  Si editas directo en Studio, guarda desde Studio y listo (pero entonces los archivos de aquí quedan desactualizados).
- **Con Rojo** (opcional, para programar en VS Code y que se sincronice con Studio): `rojo serve` usando
  `default.project.json`, y conecta el plugin de Rojo en Studio.

## Publicarlo

1. En Studio: **File → Publish to Roblox**.
2. Para que se guarde el progreso: **Game Settings → Security → Enable Studio Access to API Services**.
   Sin esto el juego funciona igual, solo que no recuerda la etapa al salir.
