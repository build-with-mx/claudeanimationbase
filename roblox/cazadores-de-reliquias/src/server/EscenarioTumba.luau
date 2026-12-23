--!strict
-- Escenario del Faraón Maldito: una gran sala funeraria cerrada, con pilares, oro y arena.
local Obra = require(script.Parent.Obra)
local pieza = Obra.pieza

local Escenario = {}

-- `base` está en el centro, a ras del piso, y mira hacia el fondo (-Z). Se entra por +Z.
-- Devuelve dónde va la piedra del Arco de Ra: un cuarto oculto detrás de una puerta pintada.
function Escenario.construir(base: CFrame): CFrame
	local arenisca = Color3.fromRGB(112, 88, 58)
	pieza("Suelo", Vector3.new(160, 4, 160), base * CFrame.new(0, -1.8, 0), Color3.fromRGB(92, 74, 52), Enum.Material.Sandstone)
	for _, lado in { -1, 1 } do
		pieza("Muro", Vector3.new(4, 38, 160), base * CFrame.new(lado * 60, 19, 0), arenisca, Enum.Material.Sandstone)
		pieza("Muro", Vector3.new(68, 38, 4), base * CFrame.new(lado * 46, 19, 80), arenisca, Enum.Material.Sandstone)
	end
	Obra.marca("EntradaTumba", base * CFrame.new(0, 1, 100))
	return base * CFrame.new(-72, 0, -66) * CFrame.Angles(0, 0, 0)
end

return Escenario
