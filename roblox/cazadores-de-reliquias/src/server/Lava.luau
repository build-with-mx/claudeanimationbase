--!strict
-- La lava de la fortaleza del Señor de la Guerra quema a quien la pisa. En la plataforma y en los puentes no pasa nada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Combate = require(script.Parent.Combate)
local EscenarioGuerra = require(script.Parent.EscenarioGuerra)
local Jugadores = require(script.Parent.Jugadores)

local Lava = {}
local avisados: { [Player]: number } = {}

function Lava.iniciar()
	Players.PlayerRemoving:Connect(function(j)
		avisados[j] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, j in Players:GetPlayers() do
				local e, p = Jugadores.estado(j), Jugadores.posicion(j)
				-- de un salto se puede cruzar un tramo corto sin quemarse
				if e and p and p.Y < Config.Lava.Altura and Config.dentro(Config.Campo, p) and EscenarioGuerra.lava(p) then
					Combate.prender(e.entidad, Config.Lava.Dano, 1.2)
					if os.clock() > (avisados[j] or 0) then
						avisados[j] = os.clock() + 8
						Jugadores.aviso(j, "🔥 ¡La lava quema! Vuelve a la plataforma", "mal")
					end
				end
			end
		end
	end)
end

return Lava
