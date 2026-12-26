-- Cada modelo trae su paquete de textura ya preparado (herramientas/hornear.py). Sin él se ven bien en Studio, pero en los celulares
-- salen lisos, sin su pixel art, con el aviso «PBR textures may not be visible in game». Los materiales del mapa no llevan: su imagen
-- suelta se ve bien, y un paquete equivocado la tapa (así salió un piso de cuadros rosas y verdes).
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
	if preparada(v) then
		materiales += 1
	end
end
local vistos = {}
for tipo, paquete in ReplicatedStorage:WaitForChild("Texturas"):GetAttributes() do
	assert(not vistos[paquete], `{tipo} y {vistos[paquete]} traen la misma textura: es la de relleno de Roblox`)
	vistos[paquete] = tipo
end
local cuerpos, imagenes = ReplicatedStorage:WaitForChild("Cuerpos"), ReplicatedStorage:WaitForChild("Imagenes")
for _, m in cuerpos:GetChildren() do
	local piel = m:FindFirstChildWhichIsA("SurfaceAppearance", true)
	if piel then
		modelos += 1
		if not preparada(piel) then
			table.insert(faltan, m.Name)
		end
		assert(piel:HasTag("Piel_" .. m.Name), `{m.Name}: su textura no dice de quién es (así la vuelve a pedir el celular si falla)`)
		assert(imagenes:GetAttribute("Piel" .. m.Name), `{m.Name}: falta su imagen suelta, la que se ve mientras llega el paquete`)
	end
	for _, p in m:GetDescendants() do -- las piezas del tamaño de media zona (el río) no se simplifican de lejos; eso sólo se puede dejar puesto al prepararlas
		if p:IsA("MeshPart") and math.max(p.Size.X, p.Size.Z) > 150 then
			assert(p.RenderFidelity == Enum.RenderFidelity.Precise, `{m.Name}.{p.Name}: de lejos se va a deformar (hornear.py)`)
		end
	end
end
assert(#faltan == 0, "sin textura preparada: " .. table.concat(faltan, ", "))
return `{modelos} modelos con su textura preparada; Roblox preparó por su cuenta {materiales} materiales`
