--!strict
-- Escenario del Guardián de Piedra: un templo hundido en la selva, de noche.
local Obra = require(script.Parent.Obra)
local pieza = Obra.pieza

local Escenario = {}

-- `base` está en el centro, a ras del piso, y mira hacia el fondo (-Z). Se entra por +Z.
function Escenario.construir(base: CFrame)
	local noche = Color3.fromRGB(66, 72, 92)
	pieza("Suelo", Vector3.new(160, 4, 160), base * CFrame.new(0, -1.8, 0), Color3.fromRGB(58, 72, 60), Enum.Material.Cobblestone)
	for _, lado in { -1, 1 } do
		pieza("Muro", Vector3.new(6, 26, 166), base * CFrame.new(lado * 83, 13, 0), noche, Enum.Material.Cobblestone)
		pieza("Muro", Vector3.new(66, 26, 6), base * CFrame.new(lado * 53, 13, 83), noche, Enum.Material.Cobblestone)
	end
	pieza("Muro", Vector3.new(172, 26, 6), base * CFrame.new(0, 13, -83), noche, Enum.Material.Cobblestone)
	Obra.marca("EntradaTemplo", base * CFrame.new(0, 1, 90))
end

return Escenario
