--!strict
-- Cazadores de Reliquias: arranque del servidor.
local Plantillas = require(script.Plantillas)
local Mapa = require(script.Mapa)
local Combate = require(script.Combate)
local Jugadores = require(script.Jugadores)
local Enemigos = require(script.Enemigos)
local Cofres = require(script.Cofres)
local Refugio = require(script.Refugio)
local Escondidas = require(script.Escondidas)
local Viajes = require(script.Viajes)
local Lava = require(script.Lava)
local Pases = require(script.Pases)
local Pruebas = require(script.Pruebas)

Plantillas.iniciar() -- los cuerpos llegan mientras se levanta el mundo
local mapa = Mapa.construir()
Combate.iniciar(mapa.carpeta)
Cofres.iniciar(mapa)
Enemigos.iniciar(mapa)
Refugio.iniciar(mapa)
Escondidas.iniciar(mapa)
Viajes.iniciar(mapa)
Lava.iniciar()
Pases.iniciar()
Pruebas.iniciar(mapa) -- sólo hace algo dentro de Studio
Jugadores.iniciar()
print("[Reliquias] Mundo listo")
