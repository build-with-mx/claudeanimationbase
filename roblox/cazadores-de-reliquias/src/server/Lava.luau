--!strict
-- La lava quema a quien la pisa: la de la fortaleza del Señor de la Guerra y la de la zona roja. En los puentes y en las costras firmes no
-- pasa nada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Combate = require(script.Parent.Combate)
local EscenarioGuerra = require(script.Parent.EscenarioGuerra)
local Jugadores = require(script.Parent.Jugadores)

local Lava = {}
local avisados: { [Player]: number } = {}

-- Si alguien en `p` tiene los pies en la lava: por dónde se salva y qué parte de su vida se lleva por segundo. De un salto se puede cruzar un
-- tramo corto sin quemarse.
local function salvate(p: Vector3): (string?, number)
	if Config.dentro(Config.Campo, p) then
		return if p.Y < Config.Lava.Altura and EscenarioGuerra.lava(p) then "Vuelve a la plataforma" else nil, 0
	end
	return if p.Y < Relieve.AGUA + Config.Lava.Hondo and Relieve.lava(p.X, p.Z) then "Cruza por los puentes o las costras" else nil, Config.Lava.Parte
end

local function quemar(j: Player)
	local e, p = Jugadores.estado(j), Jugadores.posicion(j)
	local por: string?, parte = nil, 0
	if e and p then
		por, parte = salvate(p)
	end
	if e and por then
		local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
		Combate.prender(e.entidad, math.max(Config.Lava.Dano, if h then h.MaxHealth * parte else 0), 1.2)
		if os.clock() > (avisados[j] or 0) then
			avisados[j] = os.clock() + 8
			Jugadores.aviso(j, `🔥 ¡La lava quema! {por}`, "mal")
		end
	end
end

function Lava.iniciar()
	Players.PlayerRemoving:Connect(function(j)
		avisados[j] = nil
	end)
	Firme.cada(0.4, function()
		for _, j in Players:GetPlayers() do
			Firme.hacer(quemar, j)
		end
	end)
end

return Lava
