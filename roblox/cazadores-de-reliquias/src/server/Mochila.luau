--!strict
-- La barra normal de Roblox: cada reliquia u objeto que consigues es una herramienta (Tool) que se puede equipar.
-- Aquí sólo se crean y se vigilan; qué hace cada una lo decide Jugadores.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))

local Mochila = {}
local idDe: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any -- la identidad vive en el servidor

Mochila.alEmpunar = nil :: ((j: Player, id: string?) -> ())?
Mochila.alActivar = nil :: ((j: Player, id: string) -> ())?

local function buscar(j: Player, id: string): Tool?
	for _, lugar in { j.Character :: Instance?, j:FindFirstChildOfClass("Backpack") :: Instance? } do
		if lugar then
			for _, t in lugar:GetChildren() do
				if t:IsA("Tool") and idDe[t] == id then
					return t
				end
			end
		end
	end
	return nil
end

local function rotular(t: Tool, id: string, cantidad: number, estrellas: number)
	local objeto = Config.Objetos[id]
	if objeto then
		t.Name = `{objeto.icono} {objeto.nombre} x{cantidad}`
		t.ToolTip = objeto.texto
		return
	end
	local familia, rareza = Botin.leer(id)
	if familia then
		local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
		t.Name = `{f.icono} {f.corto} {r.icono}{string.rep("★", estrellas)}`
		t.ToolTip = `{f.nombre} · {r.nombre}`
	end
end

-- Agrega la herramienta, cambia su cantidad o la quita si ya no quedan.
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
	nueva.ManualActivationOnly = Config.Objetos[id] == nil -- los ataques tienen sus propios botones
	rotular(nueva, id, cantidad, estrellas or 0)
	idDe[nueva] = id
	if Config.Objetos[id] then
		nueva.Activated:Connect(function()
			if Mochila.alActivar then
				Mochila.alActivar(j, id)
			end
		end)
	end
	nueva.Parent = bolsa
end

-- Al aparecer: arma y poder activos en las casillas 1 y 2, luego objetos y luego el resto (lo más raro primero).
function Mochila.llenar(j: Player, arma: string, poder: string, objetos: { [string]: boolean }, consumibles: { [string]: number }, reworks: { [string]: number })
	local function reliquia(clave: string)
		local familia = Botin.leer(clave)
		Mochila.poner(j, clave, 1, if familia then reworks[familia] else 0)
	end
	reliquia(arma)
	if poder ~= "" then
		reliquia(poder)
	end
	for _, id in Config.OrdenObjetos do
		Mochila.poner(j, id, consumibles[id] or 0)
	end
	local resto = {}
	for clave in objetos do
		if clave ~= arma and clave ~= poder then
			table.insert(resto, clave)
		end
	end
	table.sort(resto, function(a, b)
		local _, ra = Botin.leer(a)
		local _, rb = Botin.leer(b)
		return if ra == rb then a < b else ra > rb
	end)
	for _, clave in resto do
		reliquia(clave)
	end
end

function Mochila.empunar(j: Player, id: string)
	local t = buscar(j, id)
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if t and h and t.Parent ~= c then
		h:EquipTool(t)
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
				Mochila.alEmpunar(j, if t then idDe[t] else nil)
			end
		end)
	end
	personaje.ChildAdded:Connect(revisar)
	personaje.ChildRemoved:Connect(revisar)
end

return Mochila
