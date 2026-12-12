--!strict
-- Mundo Miniatura (versión 0.1, etapa 5): arranque del servidor.
-- Construye la Sala, prepara los sistemas y conecta las misiones del inicio.
local Lighting = game:GetService("Lighting")

local Mapa = require(script.Mapa)
local Jugadores = require(script.Jugadores)
local Recoger = require(script.Recoger)
local Enemigos = require(script.Enemigos)
local Acciones = require(script.Acciones)
local Jefe = require(script.Jefe)
local Subjefes = require(script.Subjefes)
local Errantes = require(script.Errantes)
local Juguetes = require(script.Juguetes)
local Encargos = require(script.Encargos)
local Habilidades = require(script.Habilidades)

-- luz de tarde entrando a la sala
Lighting.ClockTime = 16.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(95, 85, 75)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 125)

local mapa = Mapa.construir()

-- Al empezar ciertas misiones aparece lo que necesitan.
Jugadores.alEmpezarMision = function(jugador: Player, id: string)
	if id == "hormiga" then
		local intentos = 0
		while not Jugadores.raiz(jugador) and intentos < 20 do
			intentos += 1
			task.wait(0.5)
		end
		task.wait(1.5) -- un respiro tras fabricar la espada
		if Jugadores.misionActual(jugador) == "hormiga" then
			Enemigos.hormigaTutorial(jugador)
		end
	elseif id == "migaja" then
		-- si volvió a entrar a mitad del tutorial, la migaja ya no existe: se le deja otra
		task.wait(1)
		local nombre = "MigajaInicial_" .. jugador.UserId
		if Jugadores.misionActual(jugador) == "migaja" and not workspace:FindFirstChild(nombre, true) then
			Recoger.soltarMigaja(Vector3.new(0, 0.3, -290), jugador, nombre)
		end
	end
end

Jugadores.iniciar(mapa)
Recoger.iniciar(mapa)
Enemigos.iniciar(mapa)
Acciones.iniciar(mapa)
Jefe.iniciar(mapa)
Subjefes.iniciar(mapa)
Errantes.iniciar(mapa)
Juguetes.iniciar(mapa)
Encargos.iniciar(mapa)
Habilidades.iniciar(mapa)
