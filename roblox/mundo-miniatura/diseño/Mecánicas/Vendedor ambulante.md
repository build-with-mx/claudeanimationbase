---
tipo: personaje
idea_de: el usuario
estado: propuesta
---
# Vendedor ambulante: el Caracol Mercader 🐌

Lleva su tienda sobre el caparazón y viaja lentamente de zona en zona por [[Mundo Miniatura]]. Nunca sabes dónde estará.

## Cómo aparece
- Cada ~15 minutos llega a una zona al azar. Aviso en pantalla: *"¡El Caracol Mercader llegó a la Cocina!"*
- Se queda ~5 minutos y se va arrastrándose. Hay que llegar a tiempo.
- Distinto de Don Grillo (ver [[Personajes]]): Don Grillo vende cosas seguras; el Caracol vende **sorpresas**.

## El índice de suerte
Cada objeto del Caracol muestra **antes de comprarlo**:
- Un índice rápido: 🍀 **70% bueno** · 💩 **30% malo**
- Botón **"Ver probabilidades"** con la lista completa de resultados y su porcentaje exacto (suman 100%).
- Su suerte cambia en cada visita: *"Hoy el Caracol está de buenas"* (más % bueno) o *"de malas"*.

### Ejemplo: Bolsa sorpresa del Caracol
| Resultado | Tipo | Probabilidad |
|-----------|:----:|-------------:|
| Basura graciosa (ver abajo) | 💩 | 30% |
| 5 materiales comunes de la zona | 🍀 | 35% |
| 1 material raro | 🍀 | 20% |
| Receta secreta | 🍀 | 10% |
| Apariencia exclusiva del Caracol | 🍀 | 5% |
| **Total** | | **100%** |

## Las cosas malas son graciosas, no crueles
- 🍝 **Espada de fideo**: hace 1 de daño y se dobla al golpear.
- 📦 **Pieza del rayo falsa**: de cartón, con una nota: *"¡Caíste!"*.
- 🫧 **Poción de hipo**: saltas sin querer durante 30 segundos.
- Toda la basura se le puede vender a Don Grillo por algo de dinero: nunca es pérdida total.

## Qué NUNCA vende
- Piezas del rayo ni armas de jefe: esas sólo salen de los jefes ([[Modo historia]]).
- Nada que dé ventaja grande en [[PvP]].

## Reglas de Roblox (importante al programarlo)
- Según la política oficial de Roblox ("Paid random items"), si se paga con **Robux o con una moneda que se pueda comprar con Robux**, es un *objeto aleatorio pagado*: hay que mostrar **todos los resultados con su % exacto** antes de comprar, y revisar `PolicyService:GetPolicyInfoForPlayerAsync().ArePaidRandomItemsRestricted` (en algunos países está prohibido).
- **Decisión recomendada:** el Caracol sólo acepta una moneda que **se gana jugando y nunca se vende por Robux**. Así es justo para todos y no hay restricciones por país. Las probabilidades se muestran igual (es el índice de suerte).
- Fuente: documentación oficial `production/monetization/paid-random-items.md` y skill `roblox-monetization`.

## Por decidir
- ¿Con qué moneda paga? (se decide en la economía del juego)
- ¿Qué más vende además de la bolsa sorpresa?
