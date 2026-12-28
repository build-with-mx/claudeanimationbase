-- La pantalla de carga llegó al juego publicado: su programa, la escena que se ve mientras baja el dibujo y las cinco imágenes que se piden
-- antes que nada. Cómo se ve sólo se comprueba entrando.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local programa = ReplicatedFirst:FindFirstChild("Portada")
assert(programa and programa:IsA("LocalScript") and programa.Enabled, "falta el programa de la portada")
local boceto = ReplicatedFirst:FindFirstChild("Boceto")
assert(boceto and boceto:IsA("ModuleScript") and string.find(boceto.Source, "tiras", 1, true), "falta la escena que se ve sin internet")
local notas = ReplicatedFirst:WaitForChild("Imagenes", 10)
assert(notas, "nadie apuntó los dibujos de la portada")
for _, nombre in { "Portada", "PortadaTitulo", "UiHud", "UiPiezas", "Iconos" } do
	local id = notas:GetAttribute(nombre)
	assert(type(id) == "string" and string.match(id, "^rbxassetid://%d+$"), `{nombre}: no trae su dibujo`)
end
return "programa, boceto y 5 dibujos"
