# Mundo Miniatura (versión 0.1 · etapa 1)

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

## Qué hay en esta etapa
- La **Sala gigante** en versión gris: sofá con el campamento debajo, alfombra, mesa con un lápiz de rampa,
  estantería que se escala libro por libro (con la Lente brillando arriba), calcetín, maceta y cubo de juguete.
- **Inicio guiado** sin textos largos: destello del rayo → clip → fabricar espada → hormiga → migaja → salir del sofá.
- **Misiones** con flecha que señala a dónde ir.
- **Materiales** que se recogen solos: clips 📎, botones 🔘, pelusa ☁️ e hilo 🧵.
- **Fabricar** (I o 🔨): espada de clip, vendas de pelusa, martillo de botón (nivel 3) y nido de pelusa.
- **Hormigas obreras** que te persiguen (más lentas que tú) y sueltan migajas.
- **Energía**: baja al moverte; sin energía vas lento y no recuperas vida. Las migajas la suben.
- **Nido de pelusa** (B o 🪺): reapareces ahí y descansas. Máximo 3; al hacer otro desaparece el más viejo.
- **Niveles 1 a 5** (más vida por nivel). **Guardado automático** con candado de sesión.

## Controles
| Acción | PC | Celular | Control |
|---|---|---|---|
| Atacar / usar vendas | Clic izquierdo | ⚔️ | R2 |
| Correr | Shift (mantener) | 🏃 (mantener) | L3 |
| Fabricar | I | 🔨 | Y |
| Nido | B | 🪺 | Cruceta arriba |
| Cambiar objeto | 1 2 3 4 | barra de abajo | — |

## Archivos
- `src/shared/Config.luau` – todos los números (vida, daño, recetas, misiones…). Ajusta aquí la dificultad.
- `src/server/` – el servidor: `Mapa` (la Sala), `Jugadores` (nivel, energía, misiones), `Datos` (guardado),
  `Recoger`, `Enemigos`, `Acciones` (atacar y fabricar), `Escondites`, `Herramientas`.
- `src/client/Interfaz.client.luau` – pantalla y controles.
- `src/personaje/Health.server.luau` – apaga la curación automática de Roblox (aquí sólo curas con energía).

Para regenerar el `.rbxlx` tras cambiar código:
```
python3 herramientas/construir_lugar.py roblox/mundo-miniatura
herramientas/revisar.sh roblox/mundo-miniatura
```

## Próxima etapa
Ácaro saltarín, pececillo de plata, bloquear y esquivar, y el jefe **Rey Ácaro** que suelta la Lente.
