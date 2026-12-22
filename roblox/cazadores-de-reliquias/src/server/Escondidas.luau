--!strict
-- Armas escondidas: cada una está clavada en una piedra en un lugar secreto. Si cumples lo que pide,
-- la sacas a jalones (tocar rápido). Cada jugador saca la suya: nadie te la puede quitar.
-- El servidor cuenta los jalones; la cámara y los efectos los hace cada cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)
local Mochila = require(script.Parent.Mochila)

type Intento = {
	id: string, piedra: BasePart, lleno: number, -- de 0 a 1
	inicio: number, cupo: number, visto: number, -- cupo: jalones que se aceptan ahora mismo
}

local Escondidas = {}
local intentos: { [Player]: Intento } = {}

local function soltar(j: Player, motivo: string?)
	if intentos[j] then
		intentos[j] = nil
		local e = Jugadores.estado(j)
		if e then
			e.quieto = 0
		end
		j:SetAttribute("Jalando", nil)
		j:SetAttribute("Jalon", nil)
		Remotos.Escondida:FireClient(j, "soltar")
		if motivo then
			Jugadores.aviso(j, motivo, "mal")
		end
	end
end

local function empezar(j: Player, id: string, piedra: BasePart)
	local e = Jugadores.activo(j)
	local pos = Jugadores.posicion(j)
	if not e or not pos or intentos[j] or (pos - piedra.Position).Magnitude > Config.Jalar.Radio then
		return
	end
	if e.partida.reliquias[id] then
		Jugadores.aviso(j, "Esta arma ya es tuya", "bien")
		return
	end
	for _, r in Config.Escondidas[id].requisitos do
		if not Config.cumple(j, r) then
			Remotos.Escondida:FireClient(j, "faltan", id)
			return
		end
	end
	local ahora = os.clock()
	intentos[j] = { id = id, piedra = piedra, lleno = 0, inicio = ahora, cupo = 2, visto = ahora }
	e.quieto = ahora + Config.Jalar.Limite + 1
	Mochila.guardar(j) -- manos libres
	j:SetAttribute("Jalando", id)
	j:SetAttribute("Jalon", 0)
	Remotos.Escondida:FireClient(j, "inicio", id)
end

local function lograr(j: Player, x: Intento)
	intentos[j] = nil
	j:SetAttribute("Jalando", nil)
	j:SetAttribute("Jalon", nil)
	local e = Jugadores.estado(j)
	if not e then
		return
	end
	local ahora = os.clock()
	e.quieto = ahora + Config.Jalar.Escena
	e.entidad.invulnerable = ahora + Config.Jalar.Escena + 1 -- nadie te ataca mientras ves la escena
	local info = Config.Escondidas[x.id]
	Combate.efecto("sacar", x.piedra.Position, { quien = j.UserId, familia = x.id, rareza = info.rareza, piedra = x.piedra })
	Jugadores.darObjeto(j, x.id, info.rareza, "Arma escondida")
	Mochila.empunar(j, x.id)
	Jugadores.mision(j, "secreta")
end

local function jalar(j: Player, fuerza: unknown)
	local x = intentos[j]
	if not x then
		return
	end
	if fuerza ~= true then
		soltar(j)
		return
	end
	local ahora = os.clock()
	x.cupo = math.min(2, x.cupo + (ahora - x.visto) * Config.Jalar.MaxPorSegundo)
	x.visto = ahora
	if x.cupo < 1 then
		return -- más rápido que un dedo: no cuenta
	end
	x.cupo -= 1
	x.lleno += 1 / Config.Jalar.Toques
	if x.lleno >= 1 then
		lograr(j, x)
	else
		j:SetAttribute("Jalon", math.floor(x.lleno * 100) / 100)
	end
end

function Escondidas.iniciar(mapa: Mapa.Datos)
	for id, piedra in mapa.escondidas do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Sacar"
		prompt.ObjectText = "¿Un arma olvidada?"
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.T
		prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
		prompt.Parent = piedra
		prompt.Triggered:Connect(function(j)
			empezar(j, id, piedra)
		end)
	end
	Remotos.Jalar.OnServerEvent:Connect(jalar)
	Players.PlayerRemoving:Connect(function(j)
		intentos[j] = nil
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(0.1)
			local ahora = os.clock()
			for j, x in table.clone(intentos) do
				local e, pos = Jugadores.estado(j), Jugadores.posicion(j)
				if not e or not pos then
					soltar(j)
				elseif e.entidad.golpeado > x.inicio then
					soltar(j, "¡Te golpearon! El arma volvió a hundirse")
				elseif (pos - x.piedra.Position).Magnitude > Config.Jalar.Radio + 4 or ahora - x.inicio > Config.Jalar.Limite then
					soltar(j, "El arma volvió a hundirse. Inténtalo otra vez")
				else
					x.lleno = math.max(0, x.lleno - Config.Jalar.Baja * dt)
					j:SetAttribute("Jalon", math.floor(x.lleno * 100) / 100)
				end
			end
		end
	end)
end

return Escondidas
