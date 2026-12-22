--!strict
-- Cazadores de Reliquias: arranque del servidor.
local Mapa = require(script.Mapa)
local Combate = require(script.Combate)
local Jugadores = require(script.Jugadores)
local Enemigos = require(script.Enemigos)
local Cofres = require(script.Cofres)

local mapa = Mapa.construir()
Combate.iniciar(mapa.carpeta)
Cofres.iniciar(mapa)
Enemigos.iniciar(mapa)
Jugadores.iniciar()
print("[Reliquias] Mundo listo")
