-- Los cuerpos y cofres que el servidor le pide a Roblox llegaron completos y, los de pixel art, con sus cuadritos nítidos
local HttpService = game:GetService("HttpService")
local carpeta = game:GetService("ReplicatedStorage"):WaitForChild("Cuerpos", 10)
assert(carpeta, "no está la carpeta Cuerpos")
local esperados = { "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "LoboCristal", "Escarchado", "Alfa" }
local propios = {}
local nota = game:GetService("ServerStorage"):FindFirstChild("Modelos")
if nota then
	for tipo in HttpService:JSONDecode(nota.Value) do
		propios[tipo] = true
		table.insert(esperados, tipo)
	end
end
local hasta = os.clock() + 40 -- Roblox a veces tarda en contestar al encender
local texto = {}
for _, tipo in esperados do
	local m = carpeta:FindFirstChild(tipo)
	while not m and os.clock() < hasta do
		task.wait(0.5)
		m = carpeta:FindFirstChild(tipo)
	end
	assert(m, `no llegó {tipo}`)
	local piezas, nitidas, pieles = 0, 0, 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			piezas += 1
		elseif p:IsA("SurfaceAppearance") then
			pieles += 1
			nitidas += if p.ResampleMode == Enum.ResamplerMode.Pixelated then 1 else 0
		end
	end
	-- De los nuestros el servidor ya revisó pieza por pieza (si falta una, no lo entrega); uno prestado de Roblox con menos de 16 llegó a medias
	assert(piezas == m:GetAttribute("Piezas") and piezas >= (if propios[tipo] then 1 else 16), `{tipo}: {piezas} piezas de {m:GetAttribute("Piezas")}`)
	if propios[tipo] then
		assert(pieles > 0 and nitidas == pieles, `{tipo}: {nitidas} de {pieles} pieles nítidas`)
	end
	table.insert(texto, `{tipo} {piezas}`)
end
return table.concat(texto, ", ")
