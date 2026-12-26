-- La pantalla de carga llegó al juego publicado: su programa y los dos dibujos que usa. Cómo se ve sólo se comprueba entrando.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local programa = ReplicatedFirst:FindFirstChild("Portada")
assert(programa and programa:IsA("LocalScript") and programa.Enabled, "falta el programa de la portada")
local notas = ReplicatedFirst:WaitForChild("Imagenes", 10)
assert(notas, "nadie apuntó los dibujos de la portada")
for _, nombre in { "Portada", "PortadaTitulo" } do
	local id = notas:GetAttribute(nombre)
	assert(type(id) == "string" and string.match(id, "^rbxassetid://%d+$"), `{nombre}: no trae su dibujo`)
end
return "programa y 2 dibujos"
