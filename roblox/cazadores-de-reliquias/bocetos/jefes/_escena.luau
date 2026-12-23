-- Boceto de un jefe nuevo (src/server/Idea.luau) lejos del mundo de siempre, con su propia luz.
M.iniciar(FUENTES)
M.avanzar(1)
local Obra = M.modulo("ServerScriptService/Juego/Obra")
local Idea = M.modulo("ServerScriptService/Juego/Idea")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
local L = M.game:GetService("Lighting")
local base = M.CFrame.new(0, 0, -3000)
local carpeta = M.crear("Folder")
carpeta.Name, carpeta.Parent = "Idea", M.workspace.Mapa
Obra.en(carpeta)
Idea.construir(base)
local piezas, luces, fuegos, nubes = 0, 0, 0, 0
for _, x in carpeta:GetDescendants() do
	if x:IsA("BasePart") then piezas += 1 elseif x:IsA("Light") then luces += 1 elseif x:IsA("Fire") then fuegos += 1 elseif x:IsA("ParticleEmitter") then nubes += 1 end
end
print(string.format("PIEZAS %d  luces %d  fuegos %d  emisores %d", piezas, luces, fuegos, nubes))
M.mapaCambio()
teletransportar(j, base.Position.X, base.Position.Z + (Idea.jugador or 40)) -- para comparar tamaños
mirar(j, base.Position)
M.avanzar(1.5)
local function luz()
	local c = Idea.luz
	L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient = c.hora, c.brillo, c.techado, c.afuera
	for _, x in L:GetDescendants() do
		if x:IsA("Atmosphere") then x.Color, x.Decay, x.Density, x.Haze = c.aire, c.lejania, c.densidad, c.bruma end
		if x:IsA("ColorCorrectionEffect") then x.Brightness, x.Contrast, x.Saturation, x.TintColor = 0, 0, 0, M.Color3.new(1, 1, 1) end
	end
	for _, x in L:GetChildren() do if x:IsA("ColorCorrectionEffect") then x.TintColor = c.tinte break end end
end
M.workspace.CurrentCamera.ViewportSize = { X = 1280, Y = 720 }
for _, t in Idea.fotos do -- { nombre, cámara, a dónde mira, campo }: medidas desde el centro del escenario
	local a, b = base * t[2], base * t[3]
	luz()
	M.foto({ nombre = t[1], de = j, campo = t[4] or 70, lejos = 700, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z } })
end
fin()
