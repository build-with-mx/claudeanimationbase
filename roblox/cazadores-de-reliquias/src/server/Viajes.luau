--!strict
-- Viajes a los lugares que quedan lejísimos de todo: la torre de Alba (Escondidas) y la Fundición Hundida, adonde se baja en
-- elevador desde las ruinas.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

local Viajes = {}
Viajes.TARDA = 0.45 -- lo que tarda la pantalla en taparse

-- Una tecla sobre una pieza. En pantalla táctil es un botón, y también sirve con control.
function Viajes.letrero(donde: BasePart, accion: string, que: string, f: (j: Player) -> ())
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = accion
	prompt.ObjectText = que
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
	prompt.Parent = donde
	prompt.Triggered:Connect(f)
end

-- Lo lleva lejos en cuanto su pantalla se tapa. Mientras tanto, y al llegar, nada lo lastima.
function Viajes.llevar(e: Jugadores.Estado, a: CFrame, tarda: number)
	local j, ahora = e.jugador, os.clock()
	e.quieto = ahora + tarda
	e.entidad.invulnerable = math.max(e.entidad.invulnerable, ahora + tarda + 2)
	task.delay(tarda, function()
		if Jugadores.estado(j) == e and Jugadores.posicion(j) then
			Jugadores.llevar(e, a)
		end
	end)
end

-- Si de verdad está junto a esa puerta, aparece del otro lado. `por`: qué viaje es, para que su pantalla lo pinte.
function Viajes.cruzar(j: Player, puerta: BasePart, a: CFrame, por: string)
	local e, pos = Jugadores.activo(j), Jugadores.posicion(j)
	if e and pos and (pos - puerta.Position).Magnitude < Config.Jalar.Radio + 4 then
		Combate.efecto("viaje", pos, { quien = j.UserId, familia = por })
		Viajes.llevar(e, a, Viajes.TARDA)
	end
end

function Viajes.iniciar(mapa: Mapa.Datos)
	local f = mapa.fundicion
	local jefe = Config.Enemigos.JefeAutomata.jefe
	Viajes.letrero(f.bajada, "Bajar", `La Fundición Hundida (nivel {if jefe then jefe.nivel else 1})`, function(j)
		Viajes.cruzar(j, f.bajada, f.llegada, "Elevador")
	end)
	Viajes.letrero(f.salida, "Subir", "Las ruinas", function(j)
		Viajes.cruzar(j, f.salida, f.vuelta, "Elevador")
	end)
end

return Viajes
