# Mundo Miniatura (versión 0.1 · etapa 2)

Te encogió el rayo de un inventor y ahora eres del tamaño de un clip. Sobrevive en la casa gigante,
fabrica armas con lo que encuentres y recupera las piezas del rayo.

El diseño completo está en `diseño/` (ábrelo como bóveda de Obsidian).

## Cómo probarlo
1. Abre `MundoMiniatura.rbxlx` en Roblox Studio.
2. Pulsa **Play** (F5). La Sala se construye sola al empezar.
3. Para probar en celular: pestaña **Test → Device** y elige un teléfono o tablet.
4. Para que se guarde la partida: publica el lugar y activa
   *Game Settings → Security → Enable Studio Access to API Services*. Sin eso se juega igual,
   pero avisa que esa vez no se guarda.

## Qué hay (etapas 1 y 2)
- La **Sala gigante** en versión gris: sofá con el campamento debajo, alfombra, mesa con un lápiz de rampa,
  estantería que se escala libro por libro (con la Lente brillando arriba), calcetín, maceta y cubo de juguete.
- **Inicio guiado** sin textos largos: destello del rayo → clip → fabricar espada → hormiga → migaja → salir del sofá.
- **Misiones** con flecha que señala a dónde ir.
- **Materiales** que se recogen solos: clips 📎, botones 🔘, pelusa ☁️ e hilo 🧵.
- **Fabricar** (I o 🔨): espada de clip, vendas de pelusa, escudo de botón (nivel 2), martillo de botón (nivel 3) y nido de pelusa.
- **Enemigos**:
  - 🐜 **Hormiga obrera**: lenta, muerde; siempre puedes huir.
  - 🕷️ **Ácaro saltarín**: se agacha (❗) y salta a donde estabas. Muévete o rueda, y pégale cuando aterriza.
  - 🐟 **Pececillo de plata**: te roba un material y huye. Corre (Shift / 🏃) y véncelo para recuperarlo.
- **Bloquear** (clic derecho / F / 🛡️): caminas lento y paras la mitad del daño de frente (casi todo con el escudo).
- **Esquivar** (Q / 🌀): ruedas y por un instante nada te daña. Gasta un poco de energía.
- **👑 Rey Ácaro** en su castillo de pelusa junto a la estantería:
  se hace bola (❗) y rueda (la bola no recibe daño), y si choca contra un muro queda 💫 mareado: ¡ahí se le pega!
  También levanta polvo que tapa la vista y llama ácaros. Con menos de media vida se enfurece.
  Tiene más vida si pelean más personas, y **todos los que ayudan reciben la Lente** 🔍 (pieza 1 de 8 del rayo).
- **Energía**: baja al moverte; sin energía vas lento y no recuperas vida. Las migajas la suben.
- **Nido de pelusa** (B o 🪺): reapareces ahí y descansas. Máximo 3; al hacer otro desaparece el más viejo.
- **Niveles 1 a 5** (más vida por nivel). **Guardado automático** con candado de sesión.

## Controles
| Acción | PC | Celular | Control |
|---|---|---|---|
| Atacar / usar vendas | Clic izquierdo | ⚔️ | R2 |
| Bloquear | Clic derecho o F (mantener) | 🛡️ (mantener) | L2 |
| Esquivar rodando | Q | 🌀 | B |
| Correr | Shift (mantener) | 🏃 (mantener) | L3 |
| Fabricar | I | 🔨 | Y |
| Nido | B | 🪺 | Cruceta arriba |
| Cambiar objeto | 1 2 3 4 | barra de abajo | — |

## Archivos
- `src/shared/Config.luau` – todos los números (vida, daño, recetas, misiones…). Ajusta aquí la dificultad.
- `src/server/` – el servidor: `Mapa` (la Sala), `Jugadores` (nivel, energía, misiones), `Datos` (guardado),
  `Recoger`, `Enemigos` (hormiga, ácaro, pececillo), `Jefe` (Rey Ácaro), `Acciones` (atacar y fabricar),
  `Escondites`, `Herramientas`.
- `src/client/Interfaz.client.luau` – pantalla y controles.
- `src/personaje/Health.server.luau` – apaga la curación automática de Roblox (aquí sólo curas con energía).

Para regenerar el `.rbxlx` tras cambiar código:
```
python3 herramientas/construir_lugar.py roblox/mundo-miniatura
herramientas/revisar.sh roblox/mundo-miniatura
```

## Pendiente
- Fijar mira (R) todavía no está: por ahora el golpe acierta a lo que tengas más o menos enfrente.
- Sonidos y animaciones propias (rodar, morder): hoy se usan las de Roblox y efectos de texto.
- Después de probar: hacer el inicio más rico (más secretos y enemigos en la Sala) y ajustar números.
