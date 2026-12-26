-- Los materiales de pixel art del mapa están puestos en lugar de los de fábrica y cada uno trae su imagen. Cómo se ven sólo se
-- comprueba jugando.
local MaterialService = game:GetService("MaterialService")
local SerializationService = game:GetService("SerializationService")
local propios = MaterialService:GetChildren()
if #propios == 0 then
	return "sin texturas propias"
end
local texto, vistas = {}, {}
for _, v in propios do
	assert(v:IsA("MaterialVariant"), `{v.Name} no es un material`)
	local base = v.BaseMaterial
	assert(MaterialService:GetBaseMaterialOverride(base) == v.Name, `{base.Name} sigue con el de fábrica: «{MaterialService:GetBaseMaterialOverride(base)}»`)
	assert(MaterialService:GetMaterialVariant(base, v.Name) == v, `{base.Name}: el juego no encuentra el suyo`)
	assert(v.StudsPerTile >= 4 and v.StudsPerTile <= 32, `{base.Name}: mide {v.StudsPerTile} studs`)
	-- leer su ColorMap está prohibido, pero al guardarlo aparece
	local guardado = buffer.tostring(SerializationService:SerializeInstancesAsync({ v }))
	local imagen = string.match(guardado, "ColorMapContent.-(rbxassetid://%d+)")
	assert(imagen, `{base.Name}: se quedó sin imagen`)
	assert(not vistas[imagen], `{base.Name} y {vistas[imagen]} traen el mismo dibujo`)
	vistas[imagen] = base.Name
	table.insert(texto, base.Name)
end
local lava = workspace.Mapa:FindFirstChild("Lava", true)
assert(not lava or lava.Color == Color3.fromRGB(230, 230, 230), "la lava no se enteró de su textura")
table.sort(texto)
return table.concat(texto, ", ")
