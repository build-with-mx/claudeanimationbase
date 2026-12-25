--!strict
-- La barra normal de Roblox: tus armas, el poder unido a ti y tus objetos son herramientas (Tool) que se equipan.
-- Aquí sólo se crean y se vigilan; qué hace cada una lo decide Jugadores.
-- Cada herramienta se reconoce por su atributo Id: la familia ("Espada", "Fuego") o el objeto ("PocionVida").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))

local Mochila = {}

Mochila.alEmpunar = nil :: ((j: Player, id: string?) -> ())?
Mochila.alActivar = nil :: ((j: Player, id: string) -> ())?

-- Si el jugador cambia el atributo en su aparato, aquí no llega. (Una tabla no sirve: Roblox suelta la referencia de lo que está en la mochila.)
local function idDe(t: Instance): string?
	local id = t:GetAttribute("Id")
	return if type(id) == "string" then id else nil
end

local function buscar(j: Player, id: string): Tool?
	for _, lugar in { j.Character :: Instance?, j:FindFirstChildOfClass("Backpack") :: Instance? } do
		if lugar then
			for _, t in lugar:GetChildren() do
				if t:IsA("Tool") and idDe(t) == id then
					return t
				end
			end
		end
	end
	return nil
end

-- `cantidad`: cuántos objetos quedan, o la rareza si es una reliquia.
local function rotular(t: Tool, id: string, cantidad: number, estrellas: number)
	local objeto = Config.Objetos[id]
	if objeto then
		t.Name = `{objeto.icono} {objeto.nombre} x{cantidad}`
		t.ToolTip = `{objeto.nombre} (llevas {cantidad}): {objeto.texto}`
		t.TextureId = Imagenes.de("Icono_" .. id) or "" -- con dibujo, la barra de Roblox ya no escribe el nombre
		return
	end
	local f, r = Habilidades.Familias[id], Botin.Rarezas[cantidad]
	if f and r then
		t.Name = `{f.icono} {f.corto} {r.icono}{string.rep("★", estrellas)}`
		t.ToolTip = `{f.nombre} · {r.nombre}`
		t.TextureId = Imagenes.de("Icono_" .. id) or ""
	end
end

-- Agrega la herramienta, cambia su letrero o la quita (cantidad 0).
function Mochila.poner(j: Player, id: string, cantidad: number, estrellas: number?)
	local t = buscar(j, id)
	if cantidad < 1 then
		if t then
			t:Destroy()
		end
		return
	end
	if t then
		rotular(t, id, cantidad, estrellas or 0)
		return
	end
	local bolsa = j:FindFirstChildOfClass("Backpack")
	if not bolsa then
		return -- está reapareciendo: se llena al aparecer
	end
	local nueva = Instance.new("Tool")
	nueva.RequiresHandle = false
	nueva.CanBeDropped = false
	nueva.ManualActivationOnly = Config.Objetos[id] == nil -- los golpes los manda el cliente (Remotos.Usar), no la herramienta
	rotular(nueva, id, cantidad, estrellas or 0)
	nueva:SetAttribute("Id", id)
	if Config.Objetos[id] then
		nueva.Activated:Connect(function()
			if Mochila.alActivar then
				Mochila.alActivar(j, id)
			end
		end)
	end
	nueva.Parent = bolsa
end

-- Al aparecer: arma y poder activos en las casillas 1 y 2, luego objetos y luego las demás armas (lo más raro primero).
-- Los poderes que no están unidos a ti no salen: se cambian en el altar.
function Mochila.llenar(j: Player, arma: string, poder: string, reliquias: { [string]: number }, consumibles: { [string]: number }, estrellas: (string) -> number)
	local function reliquia(familia: string)
		Mochila.poner(j, familia, reliquias[familia] or 0, estrellas(familia))
	end
	reliquia(arma)
	if poder ~= "" then
		reliquia(poder)
	end
	for _, id in Config.OrdenObjetos do
		Mochila.poner(j, id, consumibles[id] or 0)
	end
	local resto = {}
	for familia in reliquias do
		if familia ~= arma and Habilidades.Familias[familia].tipo == "arma" then
			table.insert(resto, familia)
		end
	end
	table.sort(resto, function(a, b)
		return if reliquias[a] == reliquias[b] then a < b else reliquias[a] > reliquias[b]
	end)
	for _, familia in resto do
		reliquia(familia)
	end
end

-- Lo que lleva en la mano en este instante.
function Mochila.enMano(j: Player): string?
	local t = if j.Character then j.Character:FindFirstChildOfClass("Tool") else nil
	return if t then idDe(t) else nil
end

function Mochila.empunar(j: Player, id: string)
	local t = buscar(j, id)
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if t and h and t.Parent ~= c then
		h:EquipTool(t)
	end
end

-- Guarda lo que lleve en la mano.
function Mochila.guardar(j: Player)
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then
		h:UnequipTools()
	end
end

function Mochila.vigilar(j: Player, personaje: Model)
	local pendiente = false
	local function revisar(hijo: Instance)
		if not hijo:IsA("Tool") or pendiente then
			return
		end
		pendiente = true
		task.defer(function() -- cambiar de herramienta quita una y pone otra: se mira una sola vez
			pendiente = false
			local t = personaje:FindFirstChildOfClass("Tool")
			if personaje.Parent and Mochila.alEmpunar then
				Mochila.alEmpunar(j, if t then idDe(t) else nil)
			end
		end)
	end
	personaje.ChildAdded:Connect(revisar)
	personaje.ChildRemoved:Connect(revisar)
end

return Mochila
