-- El mundo quedó completo y con la luz pensada
local L = game:GetService("Lighting")
local piezas, sueltas = 0, 0
for _, d in workspace.Mapa:GetDescendants() do
	if d:IsA("BasePart") then
		piezas += 1
		if not d.Anchored then sueltas += 1 end
	end
end
assert(piezas > 2000, `el mapa sólo tiene {piezas} piezas`)
assert(sueltas == 0, `{sueltas} piezas del mapa se pueden caer`)
-- El agua y la lava que se mueven: cuatro dibujos que se turnan
local mosaicos = 0
for _, p in workspace:GetDescendants() do
	local cual = p:GetAttribute("Mosaico")
	if cual then
		mosaicos += 1
		for i = 1, 4 do
			assert(game:GetService("ReplicatedStorage").Imagenes:GetAttribute(cual .. i), `falta subir la imagen {cual}{i}`)
		end
	end
end
assert(mosaicos > 10, `sólo {mosaicos} piezas de agua o lava se mueven`)
-- El terreno de la selva y de la zona roja va aparte: lomas, río y tapetes de suelo
local tierra = 0
for _, d in workspace:WaitForChild("Lomas", 5):GetDescendants() do
	if d:IsA("BasePart") then
		tierra += 1
		assert(d.Anchored, `una pieza del terreno se puede caer: {d.Name}`)
	end
end
assert(tierra > 300, `el terreno de la selva sólo tiene {tierra} piezas`)
assert(L.LightingStyle == Enum.LightingStyle.Realistic, "la luz no quedó en Realistic")
assert(L.GlobalShadows, "no hay sombras")
assert(not L.PrioritizeLightingQuality, "la calidad de la luz le gana a los cuadros por segundo")
assert(not workspace.StreamingEnabled, "el mapa se carga por pedazos")
assert(not game:GetService("Players").CharacterAutoLoads, "Roblox aparece a la gente antes de tiempo")
for _, n in { "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios" } do
	assert(workspace.Enemigos:FindFirstChild(n), `falta {n}`)
end
return `{piezas} piezas y {tierra} de terreno, {math.round(workspace:GetRealPhysicsFPS())} cuadros por segundo`
