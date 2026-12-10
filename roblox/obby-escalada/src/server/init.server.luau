-- Script principal del servidor (ServerScriptService > Obby).
-- Orden: primero los mecanismos (para que escuchen las etiquetas),
-- luego se construye el mapa y al final se maneja a los jugadores.

local Mecanismos = require(script:WaitForChild("Mecanismos"))
local GeneradorMapa = require(script:WaitForChild("GeneradorMapa"))
local Progreso = require(script:WaitForChild("Progreso"))

Mecanismos.iniciar()
local mapa = GeneradorMapa.construir()
Progreso.iniciar(mapa)

print(string.format("[Obby] Mapa listo: %d etapas.", mapa.total))
