--!strict
-- Cazadores de Reliquias: arranque del servidor.
local Plantillas = require(script.Plantillas)
local Mapa = require(script.Mapa)
local Combate = require(script.Combate)
local Jugadores = require(script.Jugadores)
local Cortinas = require(script.Cortinas)
local Enemigos = require(script.Enemigos)
local Cofres = require(script.Cofres)
local Refugio = require(script.Refugio)
local Escondidas = require(script.Escondidas)
local Viajes = require(script.Viajes)
local Lava = require(script.Lava)
local Pases = require(script.Pases)
local Practica = require(script.Practica)
local Pruebas = require(script.Pruebas)
local Actualiza = require(script.Actualiza)

-- Esta versión no vende nada, pero alguien puede traer abierta la compra de una más nueva. Si nadie atiende sus recibos, Roblox los da por
-- entregados y se pierde lo que pagó: aquí se le contesta que todavía no, y se los pasa a la siguiente.
;(game:GetService("MarketplaceService") :: any).ProcessReceipt = function()
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

Plantillas.iniciar() -- los cuerpos llegan mientras se levanta el mundo
local mapa = Mapa.construir()
Combate.iniciar(mapa.carpeta, mapa.lomas)
Cofres.iniciar(mapa)
Cortinas.iniciar()
Enemigos.iniciar(mapa)
Refugio.iniciar(mapa)
Practica.iniciar()
Escondidas.iniciar(mapa)
Viajes.iniciar(mapa)
Lava.iniciar()
Pases.iniciar()
Pruebas.iniciar(mapa) -- sólo le sirven a quien hizo el juego
Jugadores.iniciar()
Actualiza.iniciar()
print("[Reliquias] Mundo listo")
