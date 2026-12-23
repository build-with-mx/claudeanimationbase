--!strict
-- Los materiales de pixel art del mapa (piedra, pasto, madera…). No están en el código: los pone herramientas/nube.py al publicar,
-- en lugar de los de fábrica. Si no están (por ejemplo al abrir el archivo en Studio), todo se ve con los de Roblox.
local MaterialService = game:GetService("MaterialService")

local Materiales = {}

-- La lava de pixel art trae sus colores ya puestos, así que la pieza va casi blanca. `antes`: su color con el material de fábrica.
function Materiales.lava(antes: Color3): Color3
	return if MaterialService:GetMaterialVariant(Enum.Material.CrackedLava, "Pixel") then Color3.fromRGB(230, 230, 230) else antes
end

return Materiales
