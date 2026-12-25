-- Cada modelo y cada material trae su paquete de textura ya preparado (herramientas/hornear.py). Sin él se ven bien en Studio,
-- pero en los celulares salen lisos, sin su pixel art, con el aviso «PBR textures may not be visible in game».
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SerializationService = game:GetService("SerializationService")

-- No se puede leer con un script, pero al guardarlo aparece: va en su propio pedazo del archivo.
local function preparada(x)
	local b = SerializationService:SerializeInstancesAsync({ x })
	local i = 32
	while i < buffer.len(b) do
		local c, u = buffer.readu32(b, i + 4), buffer.readu32(b, i + 8)
		local n = if c == 0 then u else c
		local pedazo = buffer.readstring(b, i + 16, n)
		if string.find(pedazo, "TexturePackContent", 1, true) then
			return string.find(pedazo, "assetid://", 1, true) ~= nil
		end
		i += 16 + n
	end
	return false
end

local faltan, modelos, materiales = {}, 0, 0
for _, v in MaterialService:GetChildren() do
	materiales += 1
	if not preparada(v) then
		table.insert(faltan, "material " .. v.BaseMaterial.Name)
	end
end
local cuerpos = ReplicatedStorage:WaitForChild("Cuerpos")
for _, m in cuerpos:GetChildren() do
	local piel = m:FindFirstChildWhichIsA("SurfaceAppearance", true)
	if piel then
		modelos += 1
		if not preparada(piel) then
			table.insert(faltan, m.Name)
		end
	end
end
assert(#faltan == 0, "sin textura preparada: " .. table.concat(faltan, ", "))
return `{modelos} modelos y {materiales} materiales con su textura preparada`
