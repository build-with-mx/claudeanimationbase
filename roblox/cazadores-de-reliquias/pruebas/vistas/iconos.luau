-- Imágenes para la página del juego: los iconos de los dos pases (cuadrados; lo importante va en el centro
-- porque Roblox los recorta en círculo).
local Enum, CFrame, Color3 = M.Enum, M.CFrame, M.Color3
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 1024, Y = 1024 }
local donde
for _, x in j:GetDescendants() do if x.Name == "Modelos" and x:IsA("ModuleScript") then donde = "Players/Ana/" .. (if x.Parent.Name == "PlayerScripts" then "PlayerScripts/Modelos" else x.Parent.Parent.Name .. "/" .. x.Parent.Name .. "/Modelos") end end
local Modelos = M.modulo(donde)
local C = v3(0, 900, 0) -- lejos de todo
local BLOQUE, CIL, BOLA, NEON, LISO = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.Material.Neon, Enum.Material.SmoothPlastic
local NEGRO, BLANCO = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local azar = 7
local function suerte(a, b) -- siempre la misma imagen
	azar = (azar * 16807) % 2147483647
	return a + (b - a) * azar / 2147483647
end
local function icono(nombre, familia, fondo, brillo, aro, luz, fuerza, giro, lugar, lejos, chispas)
	local puestas = {}
	local function pon(forma, tam, cf, color, material, transp)
		local p = M.crear("Part")
		p.Shape, p.Anchored, p.CanCollide, p.CastShadow = forma, true, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = tam, cf, color, material, transp or 0
		p.Parent = M.workspace
		table.insert(puestas, p)
		return p
	end
	local function disco(z, radio, color, transp, material) return pon(CIL, v3(0.1, radio * 2, radio * 2), CFrame.new(C + v3(0, 0, z)) * CFrame.Angles(0, math.rad(90), 0), color, material or NEON, transp) end
	pon(BLOQUE, v3(80, 80, 1), CFrame.new(C + v3(0, 0, -16)), fondo, NEON)
	for i = 1, 14 do disco(-15 + i * 0.12, 13 - i * 0.8, brillo, 0.9) end -- resplandor
	-- anillo doble con marcas, como un sello antiguo
	for k = 0, 71 do
		local a = k / 72 * math.pi * 2
		local cf = CFrame.new(C + v3(math.sin(a) * 6.6, math.cos(a) * 6.6, -12)) * CFrame.Angles(0, 0, -a)
		pon(BLOQUE, v3(0.62, 0.22, 0.1), cf, aro, NEON)
		if k % 6 == 0 then pon(BLOQUE, v3(0.5, 0.5, 0.1), cf * CFrame.new(0, -0.75, 0) * CFrame.Angles(0, 0, math.rad(45)), aro, NEON) end
		if k % 2 == 0 then pon(BLOQUE, v3(1.1, 0.1, 0.1), cf * CFrame.new(0, -1.5, 0), aro, NEON, 0.35) end
	end
	for _ = 1, chispas do
		local a, d, t = suerte(0, math.pi * 2), suerte(3, 11), suerte(0.06, 0.26)
		pon(BLOQUE, v3(t, t, t), CFrame.new(C + v3(math.cos(a) * d, math.sin(a) * d, suerte(-11, -4))) * CFrame.Angles(0, 0, math.rad(45)), if suerte(0, 1) > 0.5 then BLANCO else aro, NEON, suerte(0, 0.5))
	end
	local base = pon(BLOQUE, v3(0.1, 0.1, 0.1), CFrame.new(C + lugar) * giro, fondo, LISO, 1)
	local m = Modelos.reliquia(base, CFrame.new(), familia, 8, 2)
	m.Parent = M.workspace
	for _, q in { { v3(-6, 7, 9), BLANCO, 3 }, { v3(7, -5, 8), luz, 2.6 }, { v3(0, 1, 10), BLANCO, 2 } } do
		local l = M.crear("PointLight")
		l.Color, l.Range, l.Brightness = q[2], 44, q[3] * fuerza
		l.Parent = pon(BLOQUE, v3(0.1, 0.1, 0.1), CFrame.new(C + q[1]), fondo, LISO, 1)
	end
	M.avanzar(1.2)
	M.foto({ nombre = nombre, de = j, cam = { C.X, C.Y, C.Z + lejos, C.X, C.Y, C.Z }, campo = 40 })
	m:Destroy()
	for _, p in puestas do p:Destroy() end
end
icono("dragon", "Dragon", Color3.fromRGB(34, 6, 18), Color3.fromRGB(150, 26, 52), Color3.fromRGB(255, 196, 92), Color3.fromRGB(120, 255, 220), 0.3, CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(54), 0, 0), v3(-1.75, -2.15, 0), 13, 46)
icono("cosmos", "Cosmos", Color3.fromRGB(10, 6, 30), Color3.fromRGB(92, 48, 200), Color3.fromRGB(172, 140, 255), Color3.fromRGB(120, 220, 255), 0.35, CFrame.new(), v3(0, 1.25, 0), 9, 90)
fin()
