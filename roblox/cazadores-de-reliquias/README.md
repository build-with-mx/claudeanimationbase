# Cazadores de Reliquias

Mundo abierto en ruinas antiguas para Roblox: supervivencia contra guardianes, un jefe y peleas entre jugadores (PvP) con armas y poderes.

## Cómo probarlo

1. Descarga `CazadoresDeReliquias.rbxlx` y ábrelo con Roblox Studio (doble clic).
2. Pulsa **Probar** (F5). El mapa, los enemigos y los menús se crean solos al empezar.
3. Para probar el PvP: pestaña *Prueba* → *Clientes y servidores* → 2 jugadores → *Iniciar*.
4. Para que guarde en Studio: publica el juego y activa *Configuración del juego → Seguridad → Permitir que Studio acceda a los servicios de API*. Studio usa una partida aparte de la del juego publicado.

## Controles

| Acción | PC | Celular | Mando |
|---|---|---|---|
| Golpe básico | Clic izquierdo | Botón grande | R2 |
| Habilidades 2, 3 y 4 | Q, E, R | Botones de alrededor | L1, R1, L2 |
| Cambiar arma ↔ poder | F | Botón de la reliquia | Y |
| Esquivar | Shift izquierdo | 👟 | B |
| Abrir cofre | T | Tocar el aviso | Cruceta arriba |
| Menú | M | 🎒 | Cruceta abajo |

En PC se apunta con el ratón; en celular y mando apunta solo al rival más cercano de enfrente.

## Qué tiene

- **Zonas**: refugio (seguro), ruinas (enemigos), templo (jefe) y zona roja (PvP).
- **3 armas y 4 poderes**, cada uno con 4 habilidades. Armas: espada > lanza > martillo > espada. Poderes: fuego > hielo > rayo > eclipse > fuego.
- **8 rarezas**: común, raro, épico, legendario, mítico, secreto, divino e infernal. Los porcentajes están en el menú, pestaña *Botín*, y son los mismos que usa el servidor.
- **Coloso del Eclipse**: suelta su propio poder; cada victoria sin él sube la probabilidad.
- **Niveles y atributos**: vida, arma, poder y energía.
- **PvP**: sólo en la zona roja. Quien pierde deja 15% de sus monedas, nunca reliquias. Desconectarse en plena pelea cuenta como perder.
- Nada se vende por Robux.

## Archivos

| Archivo | Qué hace |
|---|---|
| `src/shared/Config.luau` | Números del juego: vida, enemigos, cofres, zonas, misiones |
| `src/shared/Botin.luau` | Rarezas y porcentajes |
| `src/shared/Habilidades.luau` | Las 28 habilidades y las debilidades |
| `src/server/` | Combate, jugadores, enemigos, cofres, mapa y guardado |
| `src/client/Animaciones.luau` | Poses de combate |
| `src/client/Efectos.luau` | Efectos visuales, sonidos y música |
| `src/client/Visuales.luau` | Cuerpos de enemigos y armas en la mano |
| `src/client/Interfaz.luau` | Pantalla y menú |
| `src/client/Cliente.client.luau` | Controles y apuntado |

## Pruebas sin Studio

```
herramientas/revisar.sh roblox/cazadores-de-reliquias                                  # sintaxis y tipos
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias                # lógica con robots
python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias --vista        # imágenes aproximadas
python3 herramientas/construir_lugar.py roblox/cazadores-de-reliquias                  # genera el .rbxlx
```

El simulador es una imitación: no sustituye probar en Studio y en un celular (aspecto real, sonido, sensación, red y rendimiento).

Sonidos y música: subidos por las cuentas oficiales de Roblox y APM Music, gratuitos dentro de Roblox.
