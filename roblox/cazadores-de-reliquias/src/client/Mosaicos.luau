--!strict
-- Lava y agua quieta de pixel art: un mosaico pintado sobre una cara de la pieza, en cuatro cuadros que se turnan. El servidor marca las
-- piezas (Obra.mosaico). La lava (`modelos/lava.py`) es una pieza encendida —el calor— y encima un dibujo de costras que lo deja ver por sus
-- huecos; el agua (`modelos/agua.py`) tapa la pieza entera. Sin el dibujo se quedan lisas, de su color.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Imagenes = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Imagenes"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Mosaicos = {}
type Modo = { mide: number, cara: Enum.NormalId } -- `mide`: studs que ocupa el dibujo antes de repetirse
local MODOS: { [string]: Modo } = {
	Lava = { mide = 64, cara = Enum.NormalId.Top },
	LavaCae = { mide = 16, cara = Enum.NormalId.Front },
	Agua = { mide = 64, cara = Enum.NormalId.Top },
	AguaCae = { mide = 16, cara = Enum.NormalId.Front },
}
local RITMO = 0.2 -- segundos por cuadro
local cuadros: { { Texture } } = { {}, {}, {}, {} }
local va, reloj = 1, 0

local function pintar(p: Instance)
	local dibujo = tostring(p:GetAttribute("Mosaico"))
	local modo = MODOS[dibujo]
	if not modo or not p:IsA("BasePart") or p:FindFirstChildOfClass("Texture") then
		return
	end
	local puestos: { Texture } = {}
	local caras = { modo.cara }
	if p:GetAttribute("DosCaras") then -- se le ve también por detrás
		table.insert(caras, Enum.NormalId.Back)
	end
	for i = 1, 4 do
		local id = Imagenes.de(dibujo .. i)
		if not id then
			return
		end
		for _, cara in caras do
			local t = Instance.new("Texture")
			t.Name = "Cuadro" .. i
			t.Texture = id
			t.Face = cara
			t.StudsPerTileU, t.StudsPerTileV = modo.mide, modo.mide
			pcall(function() -- a veces Roblox cierra una propiedad sin decirlo en su documentación: si pasa, que se vea aunque sea sin tanto filo
				t.ResampleMode = Enum.ResamplerMode.Pixelated
			end)
			t.Transparency = if i == va then 0 else 1
			table.insert(puestos, t)
		end
	end
	for i, t in puestos do
		t.Parent = p
		table.insert(cuadros[(i - 1) // #caras + 1], t)
	end
	task.spawn(function() -- los cuatro de una vez: si no, la primera vuelta parpadea
		pcall(function()
			ContentProvider:PreloadAsync(puestos)
		end)
	end)
end

function Mosaicos.iniciar()
	CollectionService:GetInstanceAddedSignal("Mosaico"):Connect(pintar)
	for _, p in CollectionService:GetTagged("Mosaico") do
		pintar(p)
	end
	RunService.Heartbeat:Connect(Gasto.de("adornos", function(dt)
		reloj += dt
		if reloj < RITMO then
			return
		end
		reloj %= RITMO
		local sigue = va % 4 + 1
		for _, t in cuadros[sigue] do
			t.Transparency = 0
		end
		for _, t in cuadros[va] do
			t.Transparency = 1
		end
		va = sigue
	end))
end

return Mosaicos
