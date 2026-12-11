# Mundo Miniatura (versión 0.1 · etapa 5)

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

## Qué hay (etapas 1 a 5)
- La **Sala gigante** en versión gris: sofá con el campamento debajo, alfombra, mesa con un lápiz de rampa,
  estantería que se escala libro por libro (con la Lente brillando arriba), calcetín, maceta y cubo de juguete.
- **Inicio guiado** sin textos largos: destello del rayo → clip → fabricar espada → hormiga → migaja → salir del sofá.
- **Misiones** con flecha que señala a dónde ir.
- **Materiales** que se recogen solos: clips 📎, botones 🔘, pelusa ☁️ e hilo 🧵.
- **Fabricar** (I o 🔨): espada de clip, vendas de pelusa, escudo de botón (nivel 2), martillo de botón (nivel 3), nido de pelusa,
  **lanza de mandíbula** (nivel 4, necesita la 🦷 de la Capitana) y **ancas de saltamontes** (nivel 5, necesita la 🦵 del Saltamontes: saltas casi el doble),
  **botas de cuerda** (nivel 4, necesitan la 🔑 del General Cuerda: corres más rápido).
- **Enemigos**:
  - 🐜 **Hormiga obrera**: lenta, muerde; siempre puedes huir.
  - 🕷️ **Ácaro saltarín**: se agacha (❗) y salta a donde estabas. Muévete o rueda, y pégale cuando aterriza.
  - 🐟 **Pececillo de plata**: te roba un material y huye. Corre (Shift / 🏃) y véncelo para recuperarlo.
  - 🦟 **Pulga**: en grupos de 4, muy rápida y en zigzag; muere de un golpe pero muerde seguido.
  - 🕸️ **Araña de rincón**: se queda lejos y te escupe telaraña (❗). Si te da vas lento un rato. Muévete cuando apunta.
  - 🪲 **Escarabajo de alfombra**: coraza casi irrompible por delante. Embiste (❗) y luego descansa: pégale por detrás.
- **Bloquear** (clic derecho / F / 🛡️): caminas lento y paras la mitad del daño de frente (casi todo con el escudo).
- **Esquivar** (Q / 🌀): ruedas y por un instante nada te daña. Gasta un poco de energía.
- **👑 Rey Ácaro** en su castillo de pelusa junto a la estantería:
  se hace bola (❗) y rueda (la bola no recibe daño), y si choca contra un muro queda 💫 mareado: ¡ahí se le pega!
  También levanta polvo que tapa la vista y llama ácaros. Con menos de media vida se enfurece.
  Tiene más vida si pelean más personas, y **todos los que ayudan reciben la Lente** 🔍 (pieza 1 de 8 del rayo).
- **🐜 Subjefa: Capitana Hormiga** en el hormiguero junto a la maceta. Siempre con escolta de hormigas soldado.
  Muerde fuerte, embiste (❗) y queda 💫 aturdida al terminar (ahí recibe mucho más daño), escupe ácido que deja
  charcos y llama refuerzos. De pie tiene coraza (la mitad del daño). Si todos se alejan, se cura.
  Premio: 25 🔘 y la 🦷 Mandíbula. Reaparece a los 4 minutos.
- **🦗 Jefe que aparece con el tiempo: Saltamontes Tronador.** Avisa a todo el servidor 1 minuto antes y entra
  por la ventana (la primera vez a los 8 minutos; en Studio a los 90 segundos; luego cada 12 a 18 minutos).
  Su **sombra** marca dónde cae; al caer suelta una **onda por el suelo: ¡sáltala!** Chirría (❗🎵) en abanico
  delante de él (sal hacia un lado) y patea a quien se pone detrás. Tras 3 saltos se **cansa**: ahí es el momento.
  Con poca vida salta dos veces seguidas. Si en 6 minutos nadie lo vence, se va. Más vida si pelean más personas;
  todos los que ayudan reciben 60 🔘 y la 🦵 Pata de saltamontes.
- **🧸 Juguetes despertados** por las chispas del rayo:
  - **🪖 General Cuerda** (jefe juguete) en su cuartel junto al cubo de juguete. Por delante es de lata (casi no le
    haces daño); por la espalda, más. Marcha pisando, dispara corchos (❗) y barre con la bayoneta (❗🌀).
    Cada ataque le gasta cuerda: **sin cuerda se queda quieto 🔑 y recibe el doble.** Premio: 50 🔘 y la 🔑 Llave de cuerda.
  - **🚗 Carritos de cuerda** y **🌀 trompo** que rondan: no se pueden vencer. Si te pillan quedas **atascado**;
    **rueda (Q / 🌀) para soltarte.** El carrito avisa con ❗ antes de arrancar.
  - **🐸 Rita la ranita**, en el campamento: habla con ella (E / tocar) y te da 5 encargos seguidos
    (pulgas, pelusa, arañas, escarabajos y el General). El encargo que llevas se ve bajo tus materiales.
- **🌟 Habilidades** (H o 🌟): 1 punto por cada nivel subido, 3 por rama y en orden. Llevas 2 equipadas.
  - ⚔️ Guerrero: 🌪️ Giro de clip · 💥 Golpe aplastante · 🔥 Furia
  - 🧭 Explorador: 💨 Impulso · 🦘 Supersalto · 🍃 Planeo de pétalo
  - 🔧 Inventor (apoyo): 🩹 Botiquín (cura a los amigos) · 🔘 Cúpula de botón · 📯 Silbato (atrae a los bichos)
  - "Repartir otra vez" es gratis, pero sólo en el campamento.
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
| Hablar (Rita) | E | tocar el aviso | X |
| Habilidad 1 / 2 | Z / X | botones 🌟 de abajo | R1 / L1 |
| Menú de habilidades | H | 🌟 Habilidades | Cruceta abajo |

## Archivos
- `src/shared/Config.luau` – todos los números (vida, daño, recetas, misiones…). Ajusta aquí la dificultad.
- `src/server/` – el servidor: `Mapa` (la Sala), `Jugadores` (nivel, energía, misiones), `Datos` (guardado),
  `Recoger`, `Enemigos` (todos los bichos normales), `Jefe` (Rey Ácaro), `Subjefes` (Capitana Hormiga),
  `Errantes` (jefes que llegan con el tiempo), `Juguetes` (General Cuerda, carritos, trompo), `Encargos` (Rita), `Habilidades`, `Grandes` (lo común a jefes: premios, ondas, charcos), `Acciones` (atacar y fabricar),
  `Escondites`, `Herramientas`.
- `src/client/Interfaz.client.luau` – pantalla y controles; `Habilidades.client.luau` – menú y botones de habilidades.
- `src/personaje/Health.server.luau` – apaga la curación automática de Roblox (aquí sólo curas con energía).

Para regenerar el `.rbxlx` tras cambiar código:
```
python3 herramientas/construir_lugar.py roblox/mundo-miniatura
herramientas/revisar.sh roblox/mundo-miniatura
```

## Dificultad (simulada, sin bloquear ni rodar)
Un jugador solo con martillo tarda ~1,5 minutos en vencer a la Capitana o al General Cuerda y ~2 minutos al Saltamontes,
recibiendo varias veces su vida en daño: **solo es muy difícil; con 2 o 3 amigos y usando bloquear y rodar
es lo pensado.** Los números están en `Config.luau` (`Config.Capitana`, `Config.Saltamontes`, `Config.General`, `Config.Juguetes`, `Config.Encargos`).

Las otras 7 zonas ya tienen diseñados sus enemigos, subjefes, jefes errantes y juguetes en `diseño/` (Bestiario,
Subjefes, Jefes errantes, Juguetes); se programan cuando se construya cada zona.

## Pendiente
- Fijar mira (R) todavía no está: por ahora el golpe acierta a lo que tengas más o menos enfrente.
- Sonidos y animaciones propias (rodar, morder): hoy se usan las de Roblox y efectos de texto.
- Después de probar: hacer el inicio más rico (más secretos y enemigos en la Sala) y ajustar números.
