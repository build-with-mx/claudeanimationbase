---
tipo: mecanica
idea_de: el usuario
estado: decidido
---
# Ranking de jugadores

Parte de [[Mundo Miniatura]]. Tablero gigante (hecho con una caja de cereal) en el [[Campamento]].

## Categorías
| Ranking | Qué mide |
|---|---|
| ⭐ Experiencia | nivel y experiencia total |
| 👹 Cazadores de jefes | jefes vencidos |
| ⏱️ Récords de velocidad | tiempo más rápido contra cada jefe (solo y en equipo) |
| ⚔️ Arena | rango en la [[Arena]] |

- Cada uno con versión **semanal** (se reinicia cada lunes) y **de siempre**. El semanal deja que jugadores nuevos lleguen arriba.

## Rangos de la Arena
🐜 Hormiga → 🪲 Escarabajo → 🦗 Grillo → 🦂 Escorpión → 🦗 Mantis → 👑 Rey de la Casa
Se sube ganando y se baja perdiendo.

## Premios
Top 10 semanal de cada categoría: apariencias (marco dorado, título, aureola de chispas). **Nunca fuerza.**

## Al programarlo
Rankings globales con `OrderedDataStore` (skill `roblox-data-stores`); los récords se validan en el servidor (nada de tiempos enviados por el cliente).
