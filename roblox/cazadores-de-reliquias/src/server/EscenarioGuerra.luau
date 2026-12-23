--!strict
-- Escenario del Señor de la Guerra: una fortaleza en llamas rodeada de lava, bajo un eclipse.
local Obra = require(script.Parent.Obra)
local pieza = Obra.pieza

local Escenario = {}
local dentro = CFrame.new() -- pasa un punto del mundo a las medidas del escenario

-- `base` está en el centro, a ras del piso, y mira hacia el fondo (-Z). Se entra por +Z.
function Escenario.construir(base: CFrame)
	dentro = base:Inverse()
	pieza("Lava", Vector3.new(160, 4, 160), base * CFrame.new(0, -2, 0), Color3.fromRGB(255, 96, 24), Enum.Material.CrackedLava)
	for i = 0, 3 do
		pieza("Plataforma", Vector3.new(132, 0.3 + i * 0.01, 54.6), base * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, 0.12, 0), Color3.fromRGB(64, 52, 56), Enum.Material.Basalt)
	end
	pieza("Puente", Vector3.new(18, 0.3, 20), base * CFrame.new(0, 0.1, 72), Color3.fromRGB(90, 66, 48), Enum.Material.WoodPlanks)
	Obra.marca("EntradaCampo", base * CFrame.new(0, 1, 100))
end

-- ¿Este punto del mundo cae en la lava? (sin contar la altura)
function Escenario.lava(p: Vector3): boolean
	local q = dentro * p
	if math.abs(q.X) < 9 and q.Z > 0 then
		return false -- el puente
	end
	-- octágono de 66 del centro a cada lado
	return math.max(math.abs(q.X), math.abs(q.Z), (math.abs(q.X) + math.abs(q.Z)) * 0.7071) > 66
end

return Escenario
