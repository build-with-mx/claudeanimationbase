--!strict
-- Cofres personales: cada jugador tiene su propio tiempo de espera, nadie te roba el botín.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

local Cofres = {}
local azar = Random.new()

local function abrir(j: Player, cofre: Mapa.Cofre)
	local e = Jugadores.estado(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or (pos - cofre.parte.Position).Magnitude > 16 then
		return
	end
	local info = Config.Cofres[cofre.tipo]
	local p = e.partida
	local ahora = os.time()
	local listo = p.cofres[cofre.id] or 0
	if cofre.tipo == "Elegido" then
		if listo > 0 then
			Jugadores.aviso(j, "Ya recibiste tu primer poder", "mal")
			return
		end
		p.cofres[cofre.id] = 1
		j:SetAttribute("Cofre_" .. cofre.id, 1)
		local poderes = {} -- ninguno débil contra el primer jefe: sería empezar con desventaja
		for _, id in Habilidades.Orden do
			local f = Habilidades.Familias[id]
			if f.tipo == "poder" and not f.origen and f.debilContra ~= Config.Enemigos.JefePiedra.elemento then
				table.insert(poderes, id)
			end
		end
		Jugadores.darObjeto(j, poderes[azar:NextInteger(1, #poderes)], 1, info.nombre)
		Jugadores.darConsumible(j, "PocionVida", 3)
		Jugadores.mision(j, "cofre")
	else
		if ahora < listo then
			Jugadores.aviso(j, `Este cofre se vuelve a llenar en {math.ceil((listo - ahora) / 60)} min`, "mal")
			return
		end
		p.cofres[cofre.id] = ahora + info.espera
		j:SetAttribute("Cofre_" .. cofre.id, ahora + info.espera)
		Jugadores.darMonedas(j, info.monedas)
		Jugadores.sortear(j, cofre.tipo, info.nombre)
		Jugadores.darExp(j, info.exp)
		Jugadores.darConsumible(j, Config.OrdenObjetos[azar:NextInteger(1, #Config.OrdenObjetos)], if cofre.tipo == "Infernal" then 2 else 1)
		if cofre.tipo == "Infernal" then
			p.infernales += 1
			j:SetAttribute("Infernales", p.infernales)
		end
		if azar:NextNumber() < (Config.EsenciaCofre[cofre.tipo] or 0) then
			Jugadores.darEsencias(j, 1)
		end
		Jugadores.mision(j, "cofres")
	end
	Combate.efecto("cofre", cofre.parte.Position, { pos = cofre.parte.Position, tipo = cofre.tipo })
end

function Cofres.iniciar(mapa: Mapa.Datos)
	for _, cofre in mapa.cofres do
		local info = Config.Cofres[cofre.tipo]
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Abrir"
		prompt.ObjectText = info.nombre
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.T -- E ya es una habilidad
		prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
		prompt.Parent = cofre.parte
		prompt.Triggered:Connect(function(j)
			abrir(j, cofre)
		end)
	end
end

return Cofres
