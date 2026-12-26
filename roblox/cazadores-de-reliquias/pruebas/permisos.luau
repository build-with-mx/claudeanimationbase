-- Hay propiedades que sólo se pueden dejar puestas en el archivo del lugar: si el juego intenta cambiarlas, Roblox detiene ese script. La
-- documentación no siempre lo dice, y así se quedó quieto el río en los celulares. El simulador se niega igual (herramientas/permisos.py).
local function deja(clase, que, valor)
	local p = M.nueva(clase)
	local bien, por = pcall(function() p[que] = valor end)
	return bien, tostring(por)
end
for _, x in {
	{ "MeshPart", "RenderFidelity" }, { "MeshPart", "CollisionFidelity" }, { "SurfaceAppearance", "ColorMapContent" }, { "MaterialVariant", "NormalMapContent" },
	{ "Texture", "NormalMapContent" }, { "Decal", "EmissiveMaskContent" }, { "Lighting", "LightingStyle" }, { "Workspace", "StreamingEnabled" },
} do
	local bien, por = deja(x[1], x[2], 1)
	revisar(`Se niega a cambiar {x[1]}.{x[2]}`, not bien and string.find(por, "lacking capability", 1, true) ~= nil, por)
end
for _, x in {
	{ "MeshPart", "TextureContent" }, { "Texture", "ColorMapContent" }, { "Texture", "ResampleMode" }, { "Texture", "Transparency" }, { "SurfaceAppearance", "Color" },
	{ "Decal", "UVOffset" }, { "Part", "Material" }, { "Lighting", "ClockTime" },
} do
	local bien, por = deja(x[1], x[2], 0.5)
	revisar(`Deja cambiar {x[1]}.{x[2]}`, bien, por)
end
fin()
