--!strict
-- Cómo está hecho el cuerpo de cada enemigo: piezas, articulaciones y postura. Quien los mueve y los rompe es Visuales.
local Imagenes = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Imagenes"))

local Cuerpos = {}
local NEON, PIEDRA = Enum.Material.Neon, Enum.Material.Slate

-- `color`: el suyo, mientras parpadea en blanco. `fino`: un detalle que de lejos no se nota.
export type Hueso = { p: BasePart, base: CFrame, grupo: string, pivote: Vector3?, fase: number, color: Color3?, fino: boolean?, cruza: number?, luz: boolean? }
-- Articulaciones del lado derecho (el izquierdo es el espejo). `flota`: no tiene piernas ni camina.
export type Esqueleto = { hombro: Vector3, codo: Vector3, cadera: Vector3, rodilla: Vector3, mano: Vector3, flota: boolean? }
export type Pose = { [string]: number } -- grados: hD/hI hombros, cD/cI codos, zD/zI abrir brazos, tX/tY torso, m muñeca; alza en studs
type Pon = (grupo: string, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?) -> Part

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function parte(m: Instance, forma: Enum.PartType, tam: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape = forma
	p.Size = tam
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- Los cuerpos se diseñan con 7 de alto y se agrandan con `s`. El frente es -Z y el centro está a media altura.
local function taller(m: Model, s: number): ({ Hueso }, Pon, (Vector3, number, Pon) -> ())
	local h: { Hueso } = {}
	local function pon(grupo: string, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?): Part
		local p = parte(m, forma or Enum.PartType.Block, tam * s, color, material or PIEDRA)
		table.insert(h, { p = p, base = CFrame.new(pos * s) * (giro or CFrame.new()), grupo = grupo, fase = 0 })
		return p
	end
	-- lo que se cuelga después de `desde` se mece como tela alrededor de ese punto
	local function colgar(pivote: Vector3, fase: number, _: Pon)
		local ultimo = h[#h]
		ultimo.pivote, ultimo.fase = pivote * s, fase
	end
	return h, pon, colgar
end

local CIL, BOLA, CUNA = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge
local FRENTE = gira(0, 90, 0) -- un cilindro mirando al frente
local DIAMANTE = gira(0, 0, 45)
local TELA, PASTO = Enum.Material.Fabric, Enum.Material.Grass
local LISO, CUERO, MADERA = Enum.Material.SmoothPlastic, Enum.Material.Leather, Enum.Material.Wood
local METAL, OXIDO = LISO, LISO -- igual que en Modelos: las placas del mapa rayan de negro las piezas chicas

local function runa(pon: Pon, grupo: string, pos: Vector3, alto: number, color: Color3)
	pon(grupo, pos, V(0.08, alto, 0.08), color, NEON)
	pon(grupo, pos + V(0, alto * 0.22, 0), V(0.38, 0.08, 0.08), color, NEON, gira(0, 0, 40))
	pon(grupo, pos + V(0, alto * 0.02, 0), V(0.38, 0.08, 0.08), color, NEON, gira(0, 0, -40))
	pon(grupo, pos - V(0, alto * 0.25, 0), V(0.26, 0.26, 0.07), color, NEON, DIAMANTE)
end
-- Hoja que se curva hacia el frente: sale de `desde` hacia -Y; `ang` es su giro y `curva` lo que gira en cada tramo.
local function hojaCurva(pon: Pon, desde: Vector3, tramos: number, largo: number, ang: number, curva: number, tam: Vector3, color: Color3, material: Enum.Material)
	local p = desde
	for k = 1, tramos do
		local a = math.rad(ang)
		local dir = V(0, -math.cos(a), -math.sin(a))
		local afina = if k == tramos then 0.62 else 1
		pon("arma", p + dir * largo / 2, V(tam.X * (if k % 2 == 0 then 1 else 1.12), largo * 1.16, tam.Z * afina), color, material, CFrame.Angles(a, 0, 0))
		p += dir * largo
		ang += curva
	end
end

-- ===== Jefe 1: Guardián de Piedra (coloso con runas doradas y musgo) =====
local function guardianPiedra(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local roca, clara, negra, oro, musgo = rgb(60, 64, 76), rgb(82, 86, 98), rgb(36, 38, 48), rgb(255, 176, 60), rgb(74, 100, 44)
	-- torso ancho y cintura estrecha
	pon("torso", V(0, 1.5, 0), V(3.5, 1.9, 2), roca)
	pon("torso", V(0, 2.45, 0.07), V(2.9, 0.7, 1.9), clara)
	pon("torso", V(0, 0.2, 0), V(2.1, 1.1, 1.5), negra)
	pon("torso", V(0, -0.55, 0), V(2.5, 0.7, 1.7), roca)
	-- medallón del pecho con el cristal
	pon("torso", V(0, 1.5, -1), V(0.3, 2.3, 2.3), clara, PIEDRA, FRENTE, CIL)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		pon("torso", V(math.sin(a) * 1.08, 1.5 + math.cos(a) * 1.08, -1.12), V(0.46, 0.34, 0.3), if i % 2 == 0 then roca else clara, PIEDRA, CFrame.Angles(0, 0, -a))
	end
	pon("torso", V(0, 1.5, -1.12), V(0.24, 1.66, 1.66), oro, NEON, FRENTE, CIL)
	pon("torso", V(0, 1.5, -1.16), V(0.24, 1.5, 1.5), negra, PIEDRA, FRENTE, CIL)
	pon("torso", V(0, 1.66, -1.3), V(0.5, 0.5, 0.26), oro, NEON, DIAMANTE)
	pon("torso", V(0, 1.36, -1.32), V(0.5, 0.5, 0.26), rgb(255, 224, 150), NEON, DIAMANTE)
	pon("torso", V(0, 2.55, -1), V(0.12, 0.8, 0.12), oro, NEON)
	pon("torso", V(0, 0.15, -0.82), V(0.12, 1.2, 0.12), oro, NEON)
	for _, x in { { 1.35, 2.1, 35 }, { -1.35, 2.1, -35 }, { 1.4, 0.95, -40 }, { -1.4, 0.95, 40 } } do
		pon("torso", V(x[1], x[2], -1.02), V(0.07, 0.7, 0.07), oro, NEON, gira(0, 0, x[3]))
	end
	pon("torso", V(0, -0.6, -0.9), V(0.62, 0.62, 0.3), clara, PIEDRA, DIAMANTE)
	pon("torso", V(0, -0.6, -1.04), V(0.24, 0.24, 0.12), oro, NEON, DIAMANTE)
	pon("torso", V(0, -1.4, -0.75), V(0.75, 1.3, 0.35), negra)
	pon("torso", V(0, -2.05, -0.75), V(0.52, 0.52, 0.33), negra, PIEDRA, DIAMANTE)
	pon("torso", V(0, -1.5, -0.95), V(0.08, 1.2, 0.08), oro, NEON)
	-- cuello, cabeza y corona
	for _, lado in { -1, 1 } do
		pon("torso", V(lado * 0.85, 2.85, -0.45), V(0.4, 0.42, 1.5), clara, PIEDRA, gira(-12, lado * 28, 0))
		pon("torso", V(lado * 1.05, 2.85, 0.5), V(1, 0.3, 1), musgo, PASTO)
	end
	pon("cabeza", V(0, 3.2, -0.1), V(1.15, 1.2, 1.15), roca)
	pon("cabeza", V(0, 2.75, -0.62), V(0.7, 0.5, 0.35), negra)
	pon("cabeza", V(0, 3.95, -0.62), V(0.34, 1.6, 0.26), clara)
	pon("cabeza", V(0, 3.75, -0.78), V(0.1, 1.2, 0.08), oro, NEON)
	pon("cabeza", V(0, 4.05, -0.8), V(0.22, 0.22, 0.08), oro, NEON, DIAMANTE)
	for _, lado in { -1, 1 } do
		pon("cabeza", V(lado * 0.32, 3.2, -0.7), V(0.34, 0.15, 0.1), rgb(255, 210, 110), NEON, gira(0, 0, lado * 18))
		pon("cabeza", V(lado * 0.32, 3.42, -0.68), V(0.46, 0.2, 0.2), clara, PIEDRA, gira(0, 0, lado * 18))
		pon("cabeza", V(lado * 0.42, 3.95, -0.4), V(0.3, 0.95, 0.4), roca, PIEDRA, gira(0, 0, -lado * 5))
		pon("cabeza", V(lado * 0.6, 3.8, 0.15), V(0.3, 0.8, 0.45), clara, PIEDRA, gira(0, 0, -lado * 8))
		pon("cabeza", V(lado * 0.66, 3, -0.2), V(0.2, 1, 0.8), clara)
	end
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		-- hombreras con runa cuadrada y musgo
		pon("brazo" .. L, V(lado * 2.3, 2.25, 0), V(1.9, 1.5, 2.1), roca, PIEDRA, gira(0, 0, -lado * 12))
		pon("brazo" .. L, V(lado * 2.75, 1.7, 0), V(1.3, 1.1, 1.9), clara, PIEDRA, gira(0, 0, -lado * 24))
		pon("brazo" .. L, V(lado * 2.3, 3.03, 0), V(1.94, 0.3, 2.16), musgo, PASTO, gira(0, 0, -lado * 12))
		pon("brazo" .. L, V(lado * 3.02, 2.3, 0.2), V(0.3, 1.1, 1.5), musgo, PASTO, gira(0, 0, -lado * 20))
		pon("brazo" .. L, V(lado * 1.75, 2.35, -1.05), V(0.3, 0.7, 0.12), musgo, PASTO)
		pon("brazo" .. L, V(lado * 2.4, 2.2, -1.08), V(0.72, 0.72, 0.1), oro, NEON, DIAMANTE)
		pon("brazo" .. L, V(lado * 2.4, 2.2, -1.12), V(0.54, 0.54, 0.1), negra, PIEDRA, DIAMANTE)
		pon("brazo" .. L, V(lado * 2.4, 2.2, -1.16), V(0.26, 0.26, 0.1), oro, NEON, DIAMANTE)
		pon("brazo" .. L, V(lado * 2.45, 1, 0), V(1, 1.1, 1.05), negra)
		-- antebrazo enorme con runas y puño
		pon("antebrazo" .. L, V(lado * 2.6, -0.45, 0), V(1.65, 1.9, 1.65), roca)
		pon("antebrazo" .. L, V(lado * 2.6, 0.5, 0), V(1.75, 0.35, 1.75), musgo, PASTO)
		pon("antebrazo" .. L, V(lado * 2.6, -0.45, -0.82), V(0.75, 1.6, 0.16), clara)
		runa(pon, "antebrazo" .. L, V(lado * 2.6, -0.45, -0.92), 1.3, oro)
		pon("antebrazo" .. L, V(lado * 2.6, -1.35, 0), V(1.5, 0.3, 1.5), musgo, PASTO)
		pon("antebrazo" .. L, V(lado * 2.6, -1.8, -0.05), V(1.3, 0.8, 1.2), clara)
		for k = -1, 1 do
			pon("antebrazo" .. L, V(lado * 2.6 + k * 0.42, -2.1, -0.55), V(0.36, 0.62, 0.45), roca)
		end
		-- piernas de columna
		pon("pierna" .. L, V(lado * 1.05, -1.4, 0), V(1.35, 1.5, 1.4), roca)
		pon("pierna" .. L, V(lado * 1.05, -0.85, 0), V(1.45, 0.3, 1.5), musgo, PASTO)
		pon("pierna" .. L, V(lado * 1.05, -1.45, -0.7), V(0.62, 1.1, 0.14), clara)
		runa(pon, "pierna" .. L, V(lado * 1.05, -1.45, -0.79), 0.9, oro)
		pon("espinilla" .. L, V(lado * 1.15, -2.55, 0), V(1.55, 1.3, 1.55), roca)
		pon("espinilla" .. L, V(lado * 1.15, -2.02, -0.72), V(0.3, 0.8, 0.8), clara, PIEDRA, FRENTE, CIL)
		pon("espinilla" .. L, V(lado * 1.15, -2.02, -0.8), V(0.24, 0.34, 0.34), oro, NEON, FRENTE, CIL)
		runa(pon, "espinilla" .. L, V(lado * 1.15, -2.75, -0.82), 0.7, oro)
		pon("espinilla" .. L, V(lado * 1.15, -2.05, 0.1), V(1.6, 0.25, 1.4), musgo, PASTO)
		pon("espinilla" .. L, V(lado * 1.15, -3.2, -0.2), V(1.75, 0.5, 2), clara)
		for k = -1, 1 do
			pon("espinilla" .. L, V(lado * 1.15 + k * 0.55, -3.28, -1.2), V(0.46, 0.36, 0.5), roca)
		end
	end
	return h, { hombro = V(2.2, 2.2, 0), codo = V(2.5, 0.45, 0), cadera = V(1.05, -0.75, 0), rodilla = V(1.1, -2.05, 0), mano = V(2.6, -1.8, 0) }, { zD = 5, zI = 5, cD = 8, cI = 8 }
end

local function fuegoEn(p: BasePart, color: Color3, color2: Color3, tam: number, cuanto: number, que: string?)
	local e = Instance.new("ParticleEmitter")
	local propia = Imagenes.poner(e, que or "LlamaTinte")
	e.Color = ColorSequence.new(color2, color)
	e.LightEmission = 0.9
	e.Size = NumberSequence.new(tam, 0)
	e.Transparency = NumberSequence.new(0.25, 1)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(1, 4)
	e.Acceleration = Vector3.new(0, 8, 0)
	e.Rotation = if propia then NumberRange.new(0) else NumberRange.new(0, 360)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = cuanto
	e.Parent = p
end
local function luzEn(p: BasePart, color: Color3, rango: number, brillo: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = brillo
	l.Parent = p
end

-- ===== Jefe 2: Faraón Maldito (momia con corona, vendas y báculo de fuego verde) =====
local function faraon(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local hueso, venda, azul, oro, verde, negro = rgb(140, 122, 96), rgb(196, 178, 142), rgb(34, 42, 92), rgb(226, 172, 62), rgb(150, 255, 100), rgb(26, 22, 28)
	pon("torso", V(0, 1.65, 0), V(1.75, 1.3, 0.9), azul, TELA)
	pon("torso", V(0, 0.55, 0), V(1.15, 1.2, 0.72), hueso, TELA)
	for i = 0, 3 do
		pon("torso", V(0, 0.15 + i * 0.3, 0), V(1.26, 0.17, 0.82), venda, TELA, gira(0, 0, if i % 2 == 0 then 13 else -11))
	end
	pon("torso", V(0, 1.35, -0.03), V(1.8, 0.14, 0.95), venda, TELA, gira(0, 0, 24))
	-- collar ancho
	pon("torso", V(0, 2.24, 0), V(2.3, 0.22, 1.25), oro, METAL)
	pon("torso", V(0, 2.04, 0), V(2.1, 0.2, 1.2), azul, METAL)
	pon("torso", V(0, 1.86, 0), V(1.8, 0.18, 1.15), oro, METAL)
	pon("torso", V(0, 1.66, -0.02), V(1.3, 0.2, 1.05), azul, METAL)
	pon("torso", V(0, 1.6, -0.52), V(0.36, 0.36, 0.14), oro, METAL, DIAMANTE)
	pon("torso", V(0, 1.6, -0.58), V(0.22, 0.22, 0.14), verde, NEON, DIAMANTE)
	-- cinturón y falda de tiras
	pon("torso", V(0, -0.14, 0), V(1.4, 0.34, 0.95), oro, METAL)
	pon("torso", V(0, -0.14, -0.5), V(0.42, 0.42, 0.16), oro, METAL, DIAMANTE)
	pon("torso", V(0, -0.14, -0.57), V(0.25, 0.25, 0.14), verde, NEON, DIAMANTE)
	local cintura = V(0, -0.3, -0.45)
	for _, q in { { 0, 0.56, azul }, { -0.31, 0.07, oro }, { 0.31, 0.07, oro } } :: { { any } } do
		pon("tela", V(q[1], -1.45, -0.56), V(q[2], 2.3, if q[1] == 0 then 0.1 else 0.13), q[3], TELA)
		colgar(cintura, 0, pon)
	end
	pon("tela", V(0, -2.6, -0.56), V(0.45, 0.45, 0.11), oro, METAL, DIAMANTE)
	colgar(cintura, 0, pon)
	for i, x in { -0.75, -0.5, 0.5, 0.75 } do
		local largo = 1.5 + (i % 2) * 0.7
		pon("tela", V(x, -0.35 - largo / 2, -0.42), V(0.34, largo, 0.08), venda, TELA, gira(0, 0, x * 12))
		colgar(V(x, -0.3, -0.42), i, pon)
	end
	for i = -2, 2 do -- capa rota
		local largo = 4 - math.abs(i) * 0.45
		local z = 0.71 + (i % 2) * 0.06 -- por fuera del collar y una tira detrás de otra: así no parpadean al ondear
		pon("tela", V(i * 0.5, 2.1 - largo / 2, z), V(0.56, largo, 0.1), azul:Lerp(negro, math.abs(i) * 0.18), TELA, gira(0, 0, i * 4))
		colgar(V(i * 0.4, 2.1, z - 0.07), i * 0.8 + 2, pon)
	end
	-- calavera con nemes y corona
	pon("cabeza", V(0, 2.5, 0), V(0.42, 0.5, 0.42), hueso, TELA)
	pon("cabeza", V(0, 3, -0.05), V(0.82, 0.8, 0.85), hueso, LISO)
	pon("cabeza", V(0, 2.58, -0.18), V(0.54, 0.28, 0.6), hueso:Lerp(negro, 0.2), LISO)
	pon("cabeza", V(0, 2.72, -0.49), V(0.44, 0.09, 0.06), rgb(232, 220, 190), LISO)
	pon("cabeza", V(0, 2.92, -0.49), V(0.12, 0.17, 0.05), negro, LISO, DIAMANTE)
	pon("cabeza", V(0, 2.2, -0.42), V(0.16, 0.6, 0.16), oro, METAL)
	pon("cabeza", V(0, 3.38, 0.02), V(1, 0.3, 1.02), azul, TELA)
	pon("cabeza", V(0, 2.75, 0.55), V(0.95, 1.4, 0.2), azul, TELA)
	pon("cabeza", V(0, 3.55, 0), V(1.06, 0.2, 1.08), oro, METAL)
	pon("cabeza", V(0, 3.58, -0.56), V(0.2, 0.2, 0.1), verde, NEON, DIAMANTE)
	for i = -2, 2 do
		local alto = 1.25 - math.abs(i) * 0.24
		pon("cabeza", V(i * 0.23, 3.6 + alto / 2, -0.42 + math.abs(i) * 0.12), V(0.16, alto, 0.12), oro, METAL, gira(0, 0, -i * 9))
	end
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.2, 3.05, -0.47), V(0.24, 0.22, 0.05), negro, LISO)
		pon("cabeza", V(lado * 0.2, 3.05, -0.5), V(0.14, 0.14, 0.08), verde, NEON)
		pon("cabeza", V(lado * 0.62, 2.7, -0.12), V(0.3, 1.35, 0.6), azul, TELA, gira(0, 0, lado * 10))
		for k = 0, 4 do
			pon("cabeza", V(lado * (0.53 + k * 0.045), 3.2 - k * 0.27, -0.12), V(0.33, 0.08, 0.63), oro, METAL, gira(0, 0, lado * 10))
		end
		-- hombros, brazos delgados y brazaletes
		pon("brazo" .. L, V(lado * 1.2, 2.18, 0), V(0.85, 0.24, 1.05), oro, METAL, gira(0, 0, -lado * 20))
		pon("brazo" .. L, V(lado * 1.3, 2, 0), V(0.7, 0.22, 0.95), azul, METAL, gira(0, 0, -lado * 26))
		pon("brazo" .. L, V(lado * 1.68, 2.2, 0), V(0.42, 0.16, 0.3), oro, METAL, gira(0, 0, lado * 28))
		pon("brazo" .. L, V(lado * 1.2, 1.4, 0), V(0.38, 1.2, 0.4), hueso, TELA)
		pon("brazo" .. L, V(lado * 1.2, 1.55, 0), V(0.44, 0.16, 0.46), venda, TELA, gira(0, 0, 16))
		pon("brazo" .. L, V(lado * 1.2, 1.2, 0), V(0.44, 0.16, 0.46), venda, TELA, gira(0, 0, -16))
		pon("antebrazo" .. L, V(lado * 1.2, 0.3, 0), V(0.34, 1.1, 0.36), hueso, TELA)
		pon("antebrazo" .. L, V(lado * 1.2, 0.25, 0), V(0.48, 0.7, 0.5), oro, METAL)
		pon("antebrazo" .. L, V(lado * 1.2, 0.25, 0), V(0.5, 0.16, 0.52), azul, METAL)
		pon("antebrazo" .. L, V(lado * 1.2, -0.38, 0), V(0.36, 0.36, 0.22), hueso, LISO)
		for k = -1, 1 do
			pon("antebrazo" .. L, V(lado * 1.2 + k * 0.13, -0.72, -0.04), V(0.08, 0.42, 0.09), hueso, LISO, gira(10, 0, k * 8))
		end
		pon("tela", V(lado * 1.42, 1.1, 0.2), V(0.22, 1.7, 0.07), venda, TELA, gira(0, 0, lado * 14))
		colgar(V(lado * 1.3, 1.9, 0.2), lado + 4, pon)
		-- piernas vendadas
		pon("pierna" .. L, V(lado * 0.4, -1, 0), V(0.54, 1.35, 0.56), hueso, TELA)
		pon("pierna" .. L, V(lado * 0.4, -1.2, 0), V(0.6, 0.18, 0.62), venda, TELA, gira(0, 0, 14))
		pon("espinilla" .. L, V(lado * 0.4, -2.4, 0), V(0.44, 1.5, 0.46), venda, TELA)
		pon("espinilla" .. L, V(lado * 0.4, -1.75, -0.12), V(0.46, 0.46, 0.4), oro, METAL, DIAMANTE)
		pon("espinilla" .. L, V(lado * 0.4, -2.25, -0.16), V(0.5, 0.75, 0.28), oro, METAL)
		pon("espinilla" .. L, V(lado * 0.4, -3.3, -0.18), V(0.48, 0.3, 1), hueso, TELA)
	end
	-- báculo que flota a su izquierda
	local bx = -2.1
	pon("baston", V(bx, 0.2, 0), V(0.14, 5.4, 0.14), oro, METAL)
	for k = 0, 3 do
		pon("baston", V(bx, 2.1 - k * 1.2, 0), V(0.22, 0.26, 0.22), if k % 2 == 0 then azul else oro, METAL)
	end
	for i = 0, 9 do
		local a = math.rad(150 + i * 240 / 9)
		pon("baston", V(bx + math.sin(a) * 0.72, 3.55 + math.cos(a) * 0.72, 0), V(0.38, 0.17, 0.2), oro, METAL, CFrame.Angles(0, 0, -a))
	end
	for _, lado in { -1, 1 } do
		pon("baston", V(bx + lado * 0.8, 3.95, 0), V(0.14, 0.7, 0.12), oro, METAL, gira(0, 0, lado * 25))
		pon("baston", V(bx + lado * 0.45, 2.5, 0), V(0.12, 0.6, 0.12), oro, METAL, gira(0, 0, lado * 50))
	end
	pon("baston", V(bx, 4.7, 0), V(0.18, 1.1, 0.14), oro, METAL)
	pon("baston", V(bx, 4.45, 0), V(0.34, 0.34, 0.13), oro, METAL, DIAMANTE)
	pon("baston", V(bx, -2.7, 0), V(0.22, 0.22, 0.14), oro, METAL, DIAMANTE)
	local orbe = pon("baston", V(bx, 3.55, 0), V(0.72, 0.72, 0.72), verde, NEON, nil, BOLA)
	fuegoEn(orbe, verde, rgb(255, 230, 120), 1.1 * s, 22)
	luzEn(orbe, verde, 38, 3)
	return h, { hombro = V(1.1, 2, 0), codo = V(1.2, 0.85, 0), cadera = V(0.4, -0.35, 0), rodilla = V(0.4, -1.7, 0), mano = V(1.2, -0.4, 0) }, { hD = 28, cD = 62, zD = 14, hI = -4, cI = 14, zI = 16 }
end

-- ===== Jefe 3: Señor de la Guerra (armadura oxidada, cuernos y espada ardiente) =====
local function senorGuerra(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local bronce, borde, oscuro, morado, brasa, piel = rgb(98, 76, 50), rgb(150, 112, 62), rgb(32, 28, 34), rgb(52, 34, 100), rgb(255, 118, 36), rgb(44, 34, 54)
	pon("torso", V(0, 1.45, 0), V(2.3, 1.6, 1.4), bronce, OXIDO)
	pon("torso", V(0, 0.4, 0), V(1.75, 0.9, 1.15), oscuro, METAL)
	pon("torso", V(0, 1.6, -0.76), V(0.14, 1.3, 0.16), borde, METAL)
	for k = 0, 2 do
		pon("torso", V(0, 0.65 - k * 0.28, -0.04), V(1.8 - k * 0.08, 0.18, 1.24), bronce, OXIDO, gira(0, 0, 0))
	end
	-- cuello de piel
	pon("torso", V(0, 2.32, 0.05), V(2.2, 0.5, 1.55), piel, TELA)
	for i = -3, 3 do
		pon("torso", V(i * 0.33, 2.3, -0.72), V(0.3, 0.5, 0.2), piel, TELA, gira(14, 0, i * 9))
	end
	-- cinturón con emblema solar
	pon("torso", V(0, -0.15, 0), V(2, 0.36, 1.35), borde, METAL)
	pon("torso", V(0, -0.15, -0.72), V(0.16, 0.72, 0.72), borde, METAL, FRENTE, CIL)
	for k = 0, 3 do
		pon("torso", V(0, -0.15, -0.812), V(1.05, 0.12, 0.12), borde, METAL, gira(0, 0, k * 45)) -- la tela ondea por dentro: así no le toca ninguna cara
	end
	pon("torso", V(0, -0.15, -0.82), V(0.12, 0.34, 0.34), brasa, NEON, FRENTE, CIL)
	-- tela del frente y capa
	local cintura = V(0, -0.3, -0.7)
	pon("tela", V(0, -1.6, -0.76), V(0.95, 2.5, 0.1), morado, TELA)
	colgar(cintura, 0, pon)
	pon("tela", V(0, -2.85, -0.76), V(0.66, 0.66, 0.1), morado, TELA, DIAMANTE)
	colgar(cintura, 0, pon)
	for _, q in { { 0, -1.6, 0.08, 2.1, 0 }, { 0, -1.3, 0.52, 0.52, 45 }, { 0, -1.3, 0.7, 0.07, 0 } } do
		pon("tela", V(q[1], q[2], -0.82), V(q[3], q[4], 0.08), borde, METAL, gira(0, 0, q[5]))
		colgar(cintura, 0, pon)
	end
	pon("tela", V(0, -1.3, -0.84), V(0.38, 0.38, 0.08), morado, TELA, DIAMANTE)
	colgar(cintura, 0, pon)
	for i = -3, 3 do
		local largo = 4.9 - math.abs(i) * 0.35 - (i % 2) * 0.4
		local z = 0.88 + (i % 2) * 0.06 -- por fuera del cuello de piel y una tira detrás de otra: así no parpadean al ondear
		pon("tela", V(i * 0.48, 2.3 - largo / 2, z), V(0.54, largo, 0.1), morado:Lerp(oscuro, 0.25 + (i % 2) * 0.25), TELA, gira(0, 0, i * 4))
		colgar(V(i * 0.36, 2.3, z - 0.07), i * 0.7 + 1, pon)
	end
	-- yelmo con visor, corona y cuernos
	pon("cabeza", V(0, 3.02, 0), V(1.02, 1.1, 1.08), bronce, OXIDO)
	pon("cabeza", V(0, 3.12, -0.55), V(0.86, 0.24, 0.08), oscuro, METAL)
	pon("cabeza", V(0, 2.75, -0.57), V(0.13, 0.65, 0.08), oscuro, METAL)
	pon("cabeza", V(0, 3.5, -0.52), V(0.16, 0.7, 0.18), borde, METAL)
	pon("cabeza", V(0, 3.32, 0), V(1.1, 0.13, 1.14), borde, METAL)
	for i = -2, 2 do
		pon("cabeza", V(i * 0.22, 3.75 - math.abs(i) * 0.07, -0.34), V(0.13, 0.62 - math.abs(i) * 0.1, 0.14), borde, METAL, gira(0, 0, -i * 10))
	end
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.24, 3.13, -0.6), V(0.24, 0.09, 0.07), brasa, NEON, gira(0, 0, lado * 16))
		pon("cabeza", V(lado * 0.36, 2.72, -0.54), V(0.3, 0.6, 0.1), borde, METAL, gira(0, 0, -lado * 8))
		local px, py, ang = 0.5, 3.4, 78 -- cuerno: sale hacia afuera y se curva hacia arriba
		for k = 0, 6 do
			local largo, grosor = 0.42, 0.42 - k * 0.05
			local dx, dy = math.sin(math.rad(ang)), math.cos(math.rad(ang))
			px += dx * largo / 2
			py += dy * largo / 2
			pon("cabeza", V(lado * px, py, 0.02), V(grosor, largo * 1.25, grosor), rgb(74 - k * 4, 60 - k * 3, 48 - k * 2), PIEDRA, gira(0, 0, -lado * ang))
			px += dx * largo / 2
			py += dy * largo / 2
			ang -= 19
		end
		-- hombreras en capas con púas
		for k = 0, 2 do
			pon("brazo" .. L, V(lado * (1.6 + k * 0.28), 2.36 - k * 0.36, 0), V(1.35, 0.32, 1.6 - k * 0.1), bronce, OXIDO, gira(0, 0, -lado * (14 + k * 10)))
			pon("brazo" .. L, V(lado * (2.24 + k * 0.24), 2.18 - k * 0.42, 0), V(0.12, 0.4, 1.66 - k * 0.1), borde, METAL, gira(0, 0, -lado * (14 + k * 10)))
			pon("brazo" .. L, V(lado * (2.1 + k * 0.22), 2.72 - k * 0.3, 0.1), V(0.2, 0.75, 0.2), borde, METAL, gira(0, 0, -lado * (28 + k * 16)))
		end
		pon("brazo" .. L, V(lado * 1.45, 2.05, -0.86), V(0.2, 0.8, 0.8), borde, METAL, FRENTE, CIL)
		pon("brazo" .. L, V(lado * 1.45, 2.05, -0.94), V(0.16, 0.28, 0.28), brasa, NEON, FRENTE, CIL)
		pon("brazo" .. L, V(lado * 1.85, 1.2, 0), V(0.72, 1.1, 0.75), oscuro, METAL)
		pon("antebrazo" .. L, V(lado * 1.85, -0.05, 0), V(0.86, 1.15, 0.9), bronce, OXIDO)
		pon("antebrazo" .. L, V(lado * 1.85, 0.45, 0), V(0.98, 0.2, 1.02), borde, METAL)
		pon("antebrazo" .. L, V(lado * 1.85, -0.5, 0), V(0.96, 0.16, 1), borde, METAL)
		pon("antebrazo" .. L, V(lado * 2.3, 0.35, 0), V(0.18, 0.7, 0.2), borde, METAL, gira(0, 0, -lado * 26))
		pon("antebrazo" .. L, V(lado * 1.85, -0.9, 0), V(0.66, 0.56, 0.72), oscuro, METAL)
		-- faldones de placas, rodillas con púa y botas
		for k = 0, 3 do
			pon("pierna" .. L, V(lado * (0.92 + k * 0.05), -0.5 - k * 0.36, -0.05), V(0.95 - k * 0.04, 0.32, 1.3 - k * 0.04), if k % 2 == 0 then bronce else rgb(84, 64, 44), OXIDO, gira(0, 0, lado * 7))
			pon("pierna" .. L, V(lado * (0.92 + k * 0.05), -0.66 - k * 0.36, -0.07), V(0.98 - k * 0.04, 0.07, 1.33 - k * 0.04), borde, METAL, gira(0, 0, lado * 7))
		end
		pon("pierna" .. L, V(lado * 0.72, -1.5, 0), V(0.75, 1.2, 0.8), oscuro, METAL)
		pon("espinilla" .. L, V(lado * 0.75, -2.65, 0), V(0.86, 1.25, 0.9), bronce, OXIDO)
		pon("espinilla" .. L, V(lado * 0.75, -2.05, -0.36), V(0.62, 0.62, 0.42), borde, METAL, DIAMANTE)
		pon("espinilla" .. L, V(lado * 0.75, -1.65, -0.42), V(0.16, 0.65, 0.18), borde, METAL, gira(12, 0, 0))
		pon("espinilla" .. L, V(lado * 0.75, -2.7, -0.46), V(0.13, 1, 0.12), borde, METAL)
		pon("espinilla" .. L, V(lado * 0.75, -3.26, -0.22), V(0.92, 0.42, 1.5), bronce, OXIDO)
		pon("espinilla" .. L, V(lado * 0.75, -3.2, -0.95), V(0.5, 0.36, 0.3), borde, METAL)
	end
	-- espadón: la hoja sale hacia -Y desde la mano (origen del grupo)
	pon("arma", V(0, 0.15, 0), V(0.2, 1.6, 0.2), rgb(70, 48, 34), Enum.Material.Leather)
	pon("arma", V(0, 1.05, 0), V(0.4, 0.4, 0.3), borde, METAL, DIAMANTE)
	pon("arma", V(0, 1.4, 0), V(0.12, 0.5, 0.12), borde, METAL)
	pon("arma", V(0, -0.8, 0), V(2.3, 0.26, 0.34), borde, METAL)
	for k = 0, 3 do
		pon("arma", V(0, -0.8, 0), V(1.35, 0.13, 0.26), borde, METAL, gira(0, 0, 22 + k * 45))
	end
	pon("arma", V(0, -0.8, 0), V(0.4, 0.95, 0.95), bronce, METAL, FRENTE, CIL)
	local corazon = pon("arma", V(0, -0.8, 0), V(0.5, 0.42, 0.42), brasa, NEON, FRENTE, CIL)
	pon("arma", V(0, -2.9, 0), V(0.62, 3.6, 0.2), rgb(58, 46, 44), METAL)
	pon("arma", V(0, -2.7, 0), V(0.1, 3.4, 0.24), brasa, NEON)
	for _, lado in { -1, 1 } do
		pon("arma", V(lado * 0.38, -2.95, 0), V(0.17, 3.6, 0.17), brasa, NEON)
		pon("arma", V(lado * 0.52, -1.75, 0), V(0.42, 0.42, 0.16), borde, METAL, DIAMANTE)
	end
	pon("arma", V(0, -4.75, 0), V(0.62, 0.62, 0.18), brasa, NEON, DIAMANTE)
	local filo = pon("arma", V(0, -3.6, 0), V(0.9, 2.6, 0.3), brasa, NEON)
	filo.Transparency = 1
	fuegoEn(filo, brasa, rgb(255, 210, 110), 0.75 * s, 26)
	luzEn(corazon, brasa, 40, 3)
	return h, { hombro = V(1.6, 2, 0), codo = V(1.85, 0.6, 0), cadera = V(0.72, -0.6, 0), rodilla = V(0.75, -2, 0), mano = V(1.85, -0.9, 0) }, { hD = 38, cD = 88, m = -126, zD = 6, zI = 12, cI = 14 }
end

-- ===== Enemigos chicos: del tamaño de una persona. Cada uno se reconoce de lejos por su cabeza y por lo que lleva en la mano. =====
-- Saqueador de tumbas: turbante, embozo y sable curvo.
local function saqueador(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local piel, camisa, chaleco, faja, turbante, cuero, oro, acero = rgb(170, 116, 78), rgb(206, 190, 156), rgb(96, 58, 40), rgb(170, 42, 44), rgb(176, 52, 48), rgb(70, 46, 32), rgb(226, 172, 70), rgb(206, 212, 220)
	pon("torso", V(0, 1.45, 0), V(1.8, 1.5, 1), camisa, TELA)
	pon("torso", V(0, 0.4, 0), V(1.55, 0.8, 0.92), camisa, TELA)
	pon("torso", V(0, 1.9, -0.47), V(0.5, 0.6, 0.12), piel, LISO, DIAMANTE)
	pon("torso", V(0, -0.02, 0), V(1.72, 0.44, 1.08), faja, TELA)
	pon("torso", V(0, 1.2, -0.59), V(0.2, 2.3, 0.1), cuero, CUERO, gira(0, 0, 40)) -- bandolera
	pon("torso", V(0.05, 1.28, -0.63), V(0.36, 0.36, 0.12), oro, METAL)
	pon("tela", V(-0.52, -0.75, -0.56), V(0.36, 1.2, 0.08), faja, TELA)
	colgar(V(-0.52, -0.1, -0.54), 1, pon)
	-- turbante enrollado, embozo y ceño fruncido
	pon("cabeza", V(0, 2.95, 0), V(1.02, 1, 1), piel, LISO)
	pon("cabeza", V(0, 2.68, -0.06), V(1.12, 0.58, 1.06), turbante, TELA)
	pon("cabeza", V(0, 3.42, 0), V(1.3, 0.36, 1.28), turbante, TELA, gira(0, 0, 7))
	pon("cabeza", V(0, 3.66, 0.03), V(1.12, 0.34, 1.12), turbante:Lerp(cuero, 0.28), TELA, gira(0, 0, -8))
	pon("cabeza", V(0, 3.74, 0.05), V(0.82, 0.82, 0.82), turbante, TELA, nil, BOLA)
	pon("cabeza", V(0, 3.5, -0.68), V(0.34, 0.34, 0.12), oro, METAL, DIAMANTE)
	pon("cabeza", V(0, 3.5, -0.74), V(0.18, 0.18, 0.1), rgb(90, 230, 190), NEON, DIAMANTE)
	pon("tela", V(0.42, 2.3, 0.62), V(0.36, 1.5, 0.08), turbante, TELA, gira(0, 0, 6))
	colgar(V(0.4, 3.1, 0.56), 2, pon)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.24, 3.06, -0.5), V(0.26, 0.15, 0.06), rgb(250, 246, 236), LISO)
		pon("cabeza", V(lado * 0.19, 3.05, -0.53), V(0.12, 0.13, 0.05), rgb(24, 20, 22), LISO)
		pon("cabeza", V(lado * 0.24, 3.18, -0.52), V(0.36, 0.09, 0.08), rgb(38, 26, 22), LISO, gira(0, 0, lado * 20))
		pon("torso", V(lado * 0.62, 1.4, -0.04), V(0.62, 1.7, 1.12), chaleco, CUERO)
		pon("brazo" .. L, V(lado * 1.24, 1.55, 0), V(0.62, 1.1, 0.68), camisa, TELA)
		pon("antebrazo" .. L, V(lado * 1.24, 0.52, 0), V(0.46, 0.9, 0.5), piel, LISO)
		pon("antebrazo" .. L, V(lado * 1.24, 0.4, 0), V(0.56, 0.5, 0.6), cuero, CUERO)
		pon("antebrazo" .. L, V(lado * 1.24, -0.12, 0), V(0.44, 0.42, 0.48), piel, LISO)
		pon("pierna" .. L, V(lado * 0.44, -0.95, 0), V(0.84, 1.3, 0.92), cuero:Lerp(camisa, 0.35), TELA)
		pon("espinilla" .. L, V(lado * 0.44, -1.95, 0), V(0.72, 0.8, 0.8), cuero:Lerp(camisa, 0.35), TELA)
		pon("espinilla" .. L, V(lado * 0.44, -2.75, 0), V(0.62, 0.95, 0.7), cuero, CUERO)
		pon("espinilla" .. L, V(lado * 0.44, -3.3, -0.16), V(0.66, 0.4, 1.06), cuero, CUERO)
	end
	-- sable: la hoja sale hacia -Y desde la mano y se curva hacia el frente
	pon("arma", V(0, 0.02, 0), V(0.18, 0.62, 0.2), cuero, CUERO)
	pon("arma", V(0, 0.4, 0.02), V(0.3, 0.3, 0.3), oro, METAL, nil, BOLA)
	pon("arma", V(0, -0.34, 0), V(0.24, 0.14, 0.74), oro, METAL)
	hojaCurva(pon, V(0, -0.38, 0), 5, 0.52, 0, 11, V(0.09, 0, 0.34), acero, METAL)
	return h, { hombro = V(1.05, 1.95, 0), codo = V(1.24, 0.98, 0), cadera = V(0.44, -0.4, 0), rodilla = V(0.44, -1.6, 0), mano = V(1.24, -0.14, 0) }, { hD = 16, cD = 62, m = 34, zD = 20, hI = -8, cI = 24, zI = 10, tX = -5 }
end

-- Centinela de piedra: soldado tallado que despertó. Yelmo con cresta, escudo redondo y espada corta.
local function centinela(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local piedra, clara, negra, bronce, luz, musgo, cresta, cuero = rgb(136, 130, 120), rgb(172, 164, 150), rgb(72, 68, 70), rgb(178, 122, 58), rgb(255, 190, 80), rgb(88, 124, 56), rgb(164, 60, 44), rgb(92, 62, 44)
	pon("torso", V(0, 1.55, 0), V(2, 1.3, 1.16), piedra)
	pon("torso", V(0, 0.52, 0), V(1.5, 1, 0.96), negra)
	pon("torso", V(0, 0.62, -0.42), V(1.06, 0.66, 0.2), piedra)
	pon("torso", V(0, 1.32, -0.62), V(0.2, 0.8, 0.8), bronce, METAL, FRENTE, CIL)
	pon("torso", V(0, 1.32, -0.7), V(0.38, 0.38, 0.14), luz, NEON, DIAMANTE)
	pon("torso", V(0.74, 1.02, -0.58), V(0.08, 0.66, 0.08), luz, NEON, gira(0, 0, 30)) -- grieta encendida
	pon("torso", V(0, -0.1, 0), V(1.72, 0.34, 1.14), bronce, METAL)
	for i, x in { -0.62, -0.21, 0.21, 0.62 } do -- faldón de tiras
		pon("tela", V(x, -0.74, -0.52), V(0.38, 0.98, 0.12), if i % 2 == 0 then cuero else cuero:Lerp(negra, 0.4), CUERO)
		colgar(V(x, -0.24, -0.5), i * 0.6, pon)
	end
	pon("tela", V(0, -0.74, 0.52), V(1.5, 0.98, 0.12), cuero:Lerp(negra, 0.4), CUERO)
	colgar(V(0, -0.24, 0.5), 2, pon)
	-- yelmo: domo, visera en T con la mirada encendida y cresta
	pon("cabeza", V(0, 3.02, 0.02), V(1.4, 1.4, 1.4), bronce, METAL, nil, BOLA)
	pon("cabeza", V(0, 2.84, -0.36), V(0.78, 0.92, 0.56), rgb(26, 22, 26), LISO)
	pon("cabeza", V(0, 3.3, -0.5), V(1.06, 0.2, 0.42), bronce:Lerp(clara, 0.35), METAL)
	pon("cabeza", V(0, 2.98, -0.68), V(0.15, 0.6, 0.1), bronce:Lerp(clara, 0.35), METAL)
	pon("cabeza", V(0, 2.5, 0.36), V(1.08, 0.5, 0.6), bronce, METAL)
	for k = 0, 4 do
		local a = math.rad(-42 + k * 36)
		pon("cabeza", V(0, 3 + math.cos(a) * 0.9, 0.06 + math.sin(a) * 0.9), V(0.24, 0.62, 0.62), if k % 2 == 0 then cresta else cresta:Lerp(negra, 0.25), TELA, CFrame.Angles(a, 0, 0))
	end
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("torso", V(lado * 0.48, 1.78, -0.54), V(0.92, 0.66, 0.26), clara, PIEDRA, gira(-7, lado * 9, 0))
		pon("cabeza", V(lado * 0.4, 2.7, -0.56), V(0.3, 0.86, 0.34), bronce, METAL, gira(0, lado * 12, lado * 5))
		pon("cabeza", V(lado * 0.23, 3.04, -0.65), V(0.26, 0.12, 0.08), luz, NEON, gira(0, 0, lado * 14))
		pon("brazo" .. L, V(lado * 1.36, 2.1, 0), V(1, 0.4, 1.12), bronce, METAL, gira(0, 0, -lado * 18))
		pon("brazo" .. L, V(lado * 1.36, 1.42, 0), V(0.6, 1.1, 0.64), piedra)
		pon("antebrazo" .. L, V(lado * 1.4, 0.36, 0), V(0.62, 1.05, 0.66), clara)
		pon("antebrazo" .. L, V(lado * 1.4, 0.3, 0), V(0.72, 0.42, 0.76), bronce, METAL)
		pon("antebrazo" .. L, V(lado * 1.4, -0.32, 0), V(0.5, 0.42, 0.54), negra)
		pon("pierna" .. L, V(lado * 0.48, -1.1, 0), V(0.74, 1.2, 0.8), piedra)
		pon("espinilla" .. L, V(lado * 0.48, -1.82, -0.3), V(0.42, 0.42, 0.34), bronce, METAL, DIAMANTE)
		pon("espinilla" .. L, V(lado * 0.48, -2.4, 0), V(0.72, 1.3, 0.78), bronce, METAL)
		pon("espinilla" .. L, V(lado * 0.48, -3.26, -0.16), V(0.78, 0.46, 1.2), negra)
	end
	pon("brazoI", V(-1.36, 2.36, 0.12), V(0.84, 0.2, 0.8), musgo, PASTO, gira(0, 0, 18))
	-- escudo redondo, por fuera del antebrazo izquierdo
	local cara = CFrame.new(V(-1.62, 0.2, -0.56) * s) * gira(-34, 14, 0)
	local function enEscudo(pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?)
		pon("antebrazoI", V(0, 0, 0), tam, color, material, nil, forma)
		h[#h].base = cara * CFrame.new(pos * s) * (giro or CFrame.new())
	end
	enEscudo(V(0, 0, 0), V(0.22, 2.7, 2.7), bronce, METAL, FRENTE, CIL)
	enEscudo(V(0, 0, -0.05), V(0.24, 2.3, 2.3), negra, PIEDRA, FRENTE, CIL)
	for k = 0, 3 do
		enEscudo(V(0, 0, -0.13), V(0.2, 1.9, 0.14), if k == 0 or k == 2 then bronce else clara, METAL, gira(0, 0, k * 45))
	end
	enEscudo(V(0, 0, -0.12), V(0.3, 0.9, 0.9), bronce, METAL, FRENTE, CIL)
	enEscudo(V(0, 0, -0.24), V(0.4, 0.4, 0.14), luz, NEON, DIAMANTE)
	-- espada corta con el filo encendido
	pon("arma", V(0, 0.02, 0), V(0.2, 0.66, 0.2), cuero, CUERO)
	pon("arma", V(0, 0.42, 0), V(0.32, 0.32, 0.32), bronce, METAL, nil, BOLA)
	pon("arma", V(0, -0.38, 0), V(0.24, 0.18, 0.8), bronce, METAL)
	pon("arma", V(0, -1.4, 0), V(0.13, 1.9, 0.42), clara)
	pon("arma", V(0, -1.3, 0), V(0.18, 1.6, 0.1), luz, NEON)
	pon("arma", V(0, -2.34, 0), V(0.12, 0.3, 0.3), clara, PIEDRA, gira(45, 0, 0))
	return h, { hombro = V(1.2, 2, 0), codo = V(1.38, 0.88, 0), cadera = V(0.48, -0.5, 0), rodilla = V(0.48, -1.75, 0), mano = V(1.4, -0.34, 0) }, { hD = 16, cD = 62, m = 44, zD = 10, hI = 24, cI = 12, zI = 8, tX = -4 }
end

-- Momia guardiana: vendas, tocado de rayas, collar ancho y khopesh.
local function momia(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local venda, vieja, sombra, azul, oro, luz, lino = rgb(216, 198, 156), rgb(182, 160, 118), rgb(62, 48, 40), rgb(36, 62, 142), rgb(236, 180, 62), rgb(150, 255, 100), rgb(236, 226, 200)
	pon("torso", V(0, 1.45, 0), V(1.72, 1.35, 1), vieja, TELA)
	pon("torso", V(0, 0.42, 0), V(1.34, 0.9, 0.86), sombra, TELA)
	for i = 0, 3 do
		pon("torso", V(0, 0.2 + i * 0.4, 0), V(1.44 + i * 0.12, 0.25, 0.94 + i * 0.05), venda, TELA, gira(0, 0, if i % 2 == 0 then 9 else -8))
	end
	pon("torso", V(0, 2.16, 0), V(1.64, 0.2, 1.2), oro, METAL)
	pon("torso", V(0, 1.98, 0), V(1.92, 0.2, 1.3), azul, METAL)
	pon("torso", V(0, 1.8, 0), V(2.02, 0.18, 1.36), oro, METAL)
	pon("torso", V(0, 1.5, -0.62), V(0.4, 0.4, 0.14), oro, METAL, DIAMANTE)
	pon("torso", V(0, 1.5, -0.68), V(0.22, 0.22, 0.14), luz, NEON, DIAMANTE)
	pon("torso", V(0, -0.14, 0), V(1.52, 0.34, 1.06), oro, METAL)
	pon("tela", V(0, -1.05, -0.58), V(0.5, 1.7, 0.1), azul, TELA)
	colgar(V(0, -0.24, -0.54), 0, pon)
	pon("tela", V(0, -1.86, -0.62), V(0.56, 0.18, 0.12), oro, METAL)
	colgar(V(0, -0.24, -0.54), 0, pon)
	-- cara vendada, tocado y cobra
	pon("cabeza", V(0, 2.86, 0), V(1, 1.02, 0.98), venda, TELA)
	pon("cabeza", V(0, 2.92, -0.44), V(0.84, 0.26, 0.16), rgb(24, 20, 24), LISO)
	pon("cabeza", V(0, 2.62, -0.02), V(1.05, 0.2, 1.03), vieja, TELA, gira(0, 0, -7))
	pon("cabeza", V(0, 3.4, 0.05), V(1.24, 0.42, 1.24), azul, TELA)
	pon("cabeza", V(0, 3.24, -0.04), V(1.28, 0.16, 1.22), oro, METAL)
	pon("cabeza", V(0, 2.5, 0.56), V(1.1, 1.5, 0.22), azul, TELA)
	pon("cabeza", V(0, 3.52, -0.6), V(0.15, 0.5, 0.15), oro, METAL)
	pon("cabeza", V(0, 3.78, -0.66), V(0.24, 0.2, 0.24), oro, METAL)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.21, 2.92, -0.53), V(0.2, 0.14, 0.08), luz, NEON)
		pon("cabeza", V(lado * 0.64, 2.56, -0.06), V(0.3, 1.34, 0.62), azul, TELA, gira(0, 0, lado * 9))
		for k = 0, 2 do
			pon("cabeza", V(lado * (0.6 + k * 0.06), 2.92 - k * 0.38, -0.06), V(0.33, 0.13, 0.66), oro, METAL, gira(0, 0, lado * 9))
		end
		pon("torso", V(lado * 0.42, -0.72, 0), V(0.72, 0.95, 1.02), lino, TELA, gira(0, 0, lado * 5))
		pon("brazo" .. L, V(lado * 1.16, 1.5, 0), V(0.52, 1.15, 0.56), vieja, TELA)
		pon("brazo" .. L, V(lado * 1.16, 1.62, 0), V(0.62, 0.24, 0.66), oro, METAL)
		pon("antebrazo" .. L, V(lado * 1.18, 0.44, 0), V(0.5, 1, 0.54), venda, TELA)
		pon("antebrazo" .. L, V(lado * 1.18, 0.14, 0), V(0.6, 0.26, 0.64), azul, METAL)
		pon("antebrazo" .. L, V(lado * 1.18, -0.22, 0), V(0.42, 0.42, 0.46), vieja, TELA)
		pon("pierna" .. L, V(lado * 0.42, -1.2, 0), V(0.6, 1.1, 0.66), vieja, TELA)
		pon("espinilla" .. L, V(lado * 0.42, -2.35, 0), V(0.56, 1.3, 0.62), venda, TELA)
		pon("espinilla" .. L, V(lado * 0.42, -2.3, 0), V(0.62, 0.22, 0.68), vieja, TELA, gira(0, 0, 11))
		pon("espinilla" .. L, V(lado * 0.42, -3.24, -0.14), V(0.58, 0.52, 1.06), vieja, TELA)
	end
	for i, q in { { 1.36, 0.95, 1.5 }, { -1.36, 1.1, 1.7 }, { 0.5, 1.6, 2.2 } } do -- vendas sueltas
		pon("tela", V(q[1], q[2] - q[3] / 2, 0.42 + i * 0.05), V(0.2, q[3], 0.06), venda, TELA, gira(0, 0, q[1] * 8))
		colgar(V(q[1], q[2], 0.4), i * 1.4, pon)
	end
	pon("arma", V(0, 0, 0), V(0.18, 0.7, 0.2), azul, CUERO)
	pon("arma", V(0, 0.42, 0), V(0.3, 0.3, 0.3), oro, METAL, nil, BOLA)
	pon("arma", V(0, -0.78, 0), V(0.14, 0.95, 0.24), oro, METAL)
	pon("arma", V(0, -0.38, 0), V(0.28, 0.16, 0.36), azul, METAL)
	hojaCurva(pon, V(0, -1.2, 0), 5, 0.46, -34, 24, V(0.1, 0, 0.32), oro, METAL)
	return h, { hombro = V(1, 1.98, 0), codo = V(1.17, 0.95, 0), cadera = V(0.42, -0.4, 0), rodilla = V(0.42, -1.75, 0), mano = V(1.18, -0.24, 0) }, { hD = 22, cD = 52, m = 30, zD = 20, hI = 62, cI = 14, zI = 2, tX = -6 }
end

-- Sacerdote chacal: hocico y orejas largas, falda de lino y báculo con una esfera maldita.
local function chacal(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local negro, gris, verdeAzul, oro, lino, luz = rgb(38, 35, 48), rgb(66, 61, 82), rgb(26, 122, 130), rgb(236, 180, 62), rgb(238, 230, 206), rgb(150, 255, 100)
	pon("torso", V(0, 1.45, 0), V(1.6, 1.3, 0.88), negro, LISO)
	pon("torso", V(0, 0.42, 0), V(1.18, 0.9, 0.74), negro, LISO)
	pon("torso", V(0, 0.5, -0.32), V(0.74, 0.7, 0.16), gris, LISO)
	pon("torso", V(0, 2.14, 0), V(1.66, 0.2, 1.14), oro, METAL)
	pon("torso", V(0, 1.96, 0), V(1.86, 0.2, 1.22), verdeAzul, METAL)
	pon("torso", V(0, 1.78, 0), V(1.94, 0.18, 1.28), oro, METAL)
	pon("torso", V(0, -0.1, 0), V(1.42, 0.32, 0.98), oro, METAL)
	pon("tela", V(0, -1.1, -0.6), V(0.46, 1.9, 0.1), verdeAzul, TELA)
	colgar(V(0, -0.2, -0.54), 0, pon)
	pon("tela", V(0, -2, -0.64), V(0.34, 0.34, 0.12), oro, METAL, DIAMANTE)
	colgar(V(0, -0.2, -0.54), 0, pon)
	-- cabeza de chacal
	pon("cabeza", V(0, 2.86, 0.02), V(0.84, 0.84, 0.92), negro, LISO)
	pon("cabeza", V(0, 2.92, -0.86), V(0.4, 0.42, 1), negro, LISO, CFrame.identity, CUNA)
	pon("cabeza", V(0, 2.64, -0.72), V(0.44, 0.22, 0.98), negro, LISO)
	pon("cabeza", V(0, 2.52, -0.64), V(0.34, 0.12, 0.74), gris, LISO)
	pon("cabeza", V(0, 2.75, -1.24), V(0.24, 0.18, 0.14), rgb(16, 14, 20), LISO)
	pon("cabeza", V(0, 2.4, 0.57), V(0.94, 1.5, 0.2), verdeAzul, TELA)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("torso", V(lado * 0.38, 1.6, -0.4), V(0.7, 0.5, 0.16), gris, LISO, gira(-5, lado * 8, 0))
		pon("cabeza", V(lado * 0.28, 3.62, 0.1), V(0.28, 0.9, 0.3), negro, LISO, gira(0, 0, -lado * 7))
		pon("cabeza", V(lado * 0.36, 4.22, 0.1), V(0.28, 0.42, 0.3), negro, LISO, gira(0, lado * 90, 0) * gira(-lado * 7, 0, 0), CUNA)
		pon("cabeza", V(lado * 0.29, 3.66, -0.07), V(0.14, 0.8, 0.06), verdeAzul, LISO, gira(0, 0, -lado * 7))
		pon("cabeza", V(lado * 0.36, 2.98, -0.4), V(0.16, 0.13, 0.18), luz, NEON, gira(0, 0, lado * 16))
		pon("cabeza", V(lado * 0.43, 2.96, -0.12), V(0.05, 0.09, 0.62), oro, METAL)
		pon("cabeza", V(lado * 0.52, 2.44, 0.16), V(0.24, 1.3, 0.54), verdeAzul, TELA, gira(0, 0, lado * 8))
		for k = 0, 1 do
			pon("cabeza", V(lado * (0.49 + k * 0.07), 2.72 - k * 0.5, 0.16), V(0.35, 0.14, 0.62), oro, METAL, gira(0, 0, lado * 8))
		end
		pon("torso", V(lado * 0.4, -0.85, 0), V(0.68, 1.25, 0.94), lino, TELA, gira(0, 0, lado * 6))
		pon("brazo" .. L, V(lado * 1.06, 1.5, 0), V(0.42, 1.1, 0.46), negro, LISO)
		pon("brazo" .. L, V(lado * 1.06, 1.58, 0), V(0.52, 0.26, 0.56), oro, METAL)
		pon("antebrazo" .. L, V(lado * 1.08, 0.46, 0), V(0.4, 1, 0.44), negro, LISO)
		pon("antebrazo" .. L, V(lado * 1.08, 0.24, 0), V(0.5, 0.44, 0.54), oro, METAL)
		pon("antebrazo" .. L, V(lado * 1.08, -0.18, 0), V(0.36, 0.38, 0.4), negro, LISO)
		pon("pierna" .. L, V(lado * 0.38, -1.2, 0), V(0.52, 1.1, 0.58), negro, LISO)
		pon("espinilla" .. L, V(lado * 0.38, -2.35, 0), V(0.46, 1.35, 0.52), negro, LISO)
		pon("espinilla" .. L, V(lado * 0.38, -2.86, 0), V(0.56, 0.22, 0.62), oro, METAL)
		pon("espinilla" .. L, V(lado * 0.38, -3.3, -0.18), V(0.54, 0.4, 1.04), negro, LISO)
	end
	-- báculo: se sostiene derecho, con la esfera entre dos cuernos
	pon("arma", V(0, -0.35, 0), V(0.14, 5, 0.14), oro, METAL)
	pon("arma", V(0, 0.8, 0), V(0.22, 0.5, 0.22), verdeAzul, METAL)
	pon("arma", V(0, 2.05, 0), V(0.9, 0.14, 0.18), oro, METAL)
	for _, lado in { -1, 1 } do
		pon("arma", V(lado * 0.46, 2.4, 0), V(0.14, 0.7, 0.18), oro, METAL, gira(0, 0, -lado * 14))
	end
	local esfera = pon("arma", V(0, 2.5, 0), V(0.62, 0.62, 0.62), luz, NEON, nil, BOLA)
	fuegoEn(esfera, luz, rgb(255, 235, 140), 0.9 * s, 12)
	luzEn(esfera, luz, 14, 1.4)
	return h, { hombro = V(0.92, 1.95, 0), codo = V(1.07, 0.95, 0), cadera = V(0.38, -0.4, 0), rodilla = V(0.38, -1.75, 0), mano = V(1.08, -0.2, 0) }, { hD = 26, cD = 58, m = -84, zD = 10, hI = -4, cI = 30, zI = 12 }
end

-- Esqueleto de guerra: yelmo con cuernos, brasas en el pecho y hacha.
local function esqueleto(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local hueso, viejo, hierro, oxido, brasa, negro, tela, cuero = rgb(226, 214, 188), rgb(186, 170, 140), rgb(82, 79, 90), rgb(134, 88, 54), rgb(255, 112, 36), rgb(24, 20, 26), rgb(112, 30, 40), rgb(66, 44, 34)
	pon("torso", V(0, 0.95, 0.2), V(0.32, 2.5, 0.32), viejo, LISO)
	pon("torso", V(0, 1.5, -0.46), V(0.26, 1.05, 0.14), hueso, LISO)
	for k = 0, 2 do
		local y, w = 1.92 - k * 0.38, 0.8 - k * 0.07
		for _, lado in { -1, 1 } do
			pon("torso", V(lado * w, y, -0.02), V(0.17, 0.21, 0.92), hueso, LISO)
			pon("torso", V(lado * w * 0.55, y - 0.03, -0.44), V(w, 0.2, 0.15), hueso, LISO, gira(0, 0, lado * 9))
		end
	end
	local corazon = pon("torso", V(0, 1.4, -0.04), V(0.72, 0.72, 0.72), brasa, NEON, nil, BOLA)
	fuegoEn(corazon, brasa, rgb(255, 214, 120), 0.6 * s, 7)
	luzEn(corazon, brasa, 9, 0.8)
	pon("torso", V(0, 1.3, -0.56), V(0.24, 2.2, 0.08), cuero, CUERO, gira(0, 0, -42))
	pon("torso", V(0, -0.2, 0), V(1.16, 0.42, 0.78), viejo, LISO)
	pon("torso", V(0, 0.02, 0), V(1.3, 0.26, 0.9), oxido, OXIDO)
	pon("torso", V(0, 0.02, -0.46), V(0.42, 0.42, 0.12), hierro, METAL, DIAMANTE)
	for i, x in { -0.32, 0.02, 0.34 } do -- faldón rasgado
		local largo = if i == 2 then 1.7 else 1.25
		pon("tela", V(x, -0.1 - largo / 2, -0.46 - (i % 2) * 0.05), V(0.36, largo, 0.08), if i == 2 then tela else tela:Lerp(negro, 0.35), TELA, gira(0, 0, x * 8))
		colgar(V(x, -0.05, -0.44), i, pon)
	end
	pon("tela", V(0, 0.75, 0.52), V(1.3, 2.7, 0.1), tela:Lerp(negro, 0.35), TELA)
	colgar(V(0, 2, 0.46), 3, pon)
	-- calavera y yelmo
	pon("cabeza", V(0, 2.84, 0), V(0.94, 0.8, 0.96), hueso, LISO)
	pon("cabeza", V(0, 2.4, -0.12), V(0.66, 0.3, 0.66), viejo, LISO)
	pon("cabeza", V(0, 2.52, -0.48), V(0.5, 0.12, 0.08), negro, LISO)
	pon("cabeza", V(0, 2.68, -0.48), V(0.14, 0.14, 0.06), negro, LISO, DIAMANTE)
	pon("cabeza", V(0, 3.2, 0.04), V(1.18, 1.18, 1.18), hierro, METAL, nil, BOLA)
	pon("cabeza", V(0, 3.14, 0), V(1.22, 0.17, 1.22), oxido, OXIDO)
	pon("cabeza", V(0, 3, -0.6), V(0.14, 0.44, 0.1), oxido, OXIDO)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.24, 2.86, -0.47), V(0.29, 0.26, 0.08), negro, LISO)
		pon("cabeza", V(lado * 0.24, 2.86, -0.5), V(0.15, 0.13, 0.08), brasa, NEON)
		local px, py, ang = 0.52, 3.32, 82
		for k = 0, 3 do -- cuerno
			local largo, grosor = 0.36, 0.32 - k * 0.065
			local dx, dy = math.sin(math.rad(ang)), math.cos(math.rad(ang))
			pon("cabeza", V(lado * (px + dx * largo / 2), py + dy * largo / 2, 0), V(grosor, largo * 1.2, grosor), viejo:Lerp(negro, 0.1 + k * 0.08), LISO, gira(0, 0, -lado * ang))
			px += dx * largo
			py += dy * largo
			ang -= 27
		end
		pon("brazo" .. L, V(lado * 1.12, 1.45, 0), V(0.28, 1, 0.3), hueso, LISO)
		pon("antebrazo" .. L, V(lado * 1.14, 0.42, 0), V(0.26, 0.95, 0.28), hueso, LISO)
		pon("antebrazo" .. L, V(lado * 1.14, 0.3, 0), V(0.5, 0.56, 0.54), hierro, METAL)
		pon("antebrazo" .. L, V(lado * 1.14, -0.18, 0), V(0.36, 0.38, 0.4), viejo, LISO)
		pon("pierna" .. L, V(lado * 0.38, -0.95, 0), V(0.32, 1.15, 0.34), hueso, LISO)
		pon("espinilla" .. L, V(lado * 0.38, -1.62, -0.06), V(0.46, 0.4, 0.46), hierro, METAL)
		pon("espinilla" .. L, V(lado * 0.38, -2.35, 0), V(0.28, 1.2, 0.3), hueso, LISO)
		pon("espinilla" .. L, V(lado * 0.38, -2.5, -0.06), V(0.5, 0.8, 0.52), hierro, METAL)
		pon("espinilla" .. L, V(lado * 0.38, -3.24, -0.14), V(0.58, 0.52, 1.08), cuero, CUERO)
	end
	for k = 0, 1 do -- una sola hombrera, con púas
		pon("brazoD", V(1.14 + k * 0.2, 2.16 - k * 0.26, 0), V(1, 0.3, 1.14 - k * 0.12), if k == 0 then hierro else oxido, if k == 0 then METAL else OXIDO, gira(0, 0, -16 - k * 14))
		pon("brazoD", V(1 + k * 0.42, 2.48 - k * 0.14, 0), V(0.18, 0.5, 0.18), viejo, LISO, gira(0, 0, -14 - k * 26))
	end
	pon("brazoI", V(-1.08, 2.02, 0), V(0.58, 0.58, 0.58), hueso, LISO, nil, BOLA)
	-- hacha: el mango sale hacia -Y y la hoja mira al frente
	pon("arma", V(0, -0.7, 0), V(0.17, 3, 0.17), cuero, MADERA)
	pon("arma", V(0, 0.8, 0), V(0.28, 0.24, 0.28), oxido, OXIDO)
	pon("arma", V(0, -1.75, 0), V(0.3, 0.7, 0.42), hierro, METAL)
	pon("arma", V(0, -1.75, -0.44), V(0.2, 0.92, 0.5), hierro, METAL)
	pon("arma", V(0, -1.75, -0.82), V(0.15, 1.36, 0.34), hierro:Lerp(hueso, 0.25), METAL)
	pon("arma", V(0, -1.75, -1.02), V(0.1, 1.5, 0.12), brasa, NEON)
	pon("arma", V(0, -1.75, 0.42), V(0.16, 0.34, 0.5), oxido, OXIDO)
	pon("arma", V(0, -2.32, 0), V(0.14, 0.3, 0.3), hierro, METAL, gira(45, 0, 0))
	return h, { hombro = V(0.95, 1.95, 0), codo = V(1.13, 0.92, 0), cadera = V(0.38, -0.4, 0), rodilla = V(0.38, -1.6, 0), mano = V(1.14, -0.2, 0) }, { hD = 10, cD = 112, m = 74, zD = 20, hI = -6, cI = 34, zI = 14, tX = -8 }
end

-- Espectros: túnicas vacías que flotan. El errante lleva un farol; el brujo, cráneo de carnero y un brasero.
local function espectro(m: Model, s: number, brujo: boolean): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local tela, forro, filo, luz, claro, hueso, metal
	if brujo then
		tela, forro, filo, luz, claro, hueso, metal = rgb(92, 26, 34), rgb(30, 16, 22), rgb(214, 134, 56), rgb(255, 112, 36), rgb(255, 214, 120), rgb(224, 210, 184), rgb(78, 66, 66)
	else
		tela, forro, filo, luz, claro, hueso, metal = rgb(72, 78, 156), rgb(20, 20, 46), rgb(150, 170, 240), rgb(110, 196, 255), rgb(220, 242, 255), rgb(212, 218, 244), rgb(92, 84, 108)
	end
	pon("torso", V(0, 1.3, 0), V(1.2, 1.4, 0.82), tela, TELA)
	pon("torso", V(0, 0.4, 0.03), V(1, 0.8, 0.72), forro, TELA)
	pon("torso", V(0, 0.5, 0), V(1.12, 0.22, 0.86), filo, TELA)
	pon("torso", V(0, 1.62, -0.5), V(0.48, 0.48, 0.12), metal, METAL, DIAMANTE)
	pon("torso", V(0, 1.62, -0.56), V(0.28, 0.28, 0.12), luz, NEON, DIAMANTE)
	-- faldón: tiras en círculo que ondean y se deshacen en luz
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local largo = 2.5 + (i % 2) * 0.55
		local abre = CFrame.Angles(0, a, 0) * gira(-9, 0, 0)
		local centro = V(math.sin(a) * 0.62, 0.25 - largo / 2, math.cos(a) * 0.5)
		local pivote = V(math.sin(a) * 0.45, 0.35, math.cos(a) * 0.38)
		pon("tela", centro, V(0.62, largo, 0.1), tela:Lerp(forro, (i % 3) * 0.24), TELA, abre)
		colgar(pivote, i * 1.3, pon)
		pon("tela", centro + V(math.sin(a) * largo * 0.09, -largo / 2 - 0.12, math.cos(a) * largo * 0.09), V(0.5, 0.42, 0.08), luz, NEON, abre).Transparency = 0.45
		colgar(pivote, i * 1.3, pon)
	end
	-- capucha hundida y con la cara a oscuras
	pon("cabeza", V(0, 2.62, 0.12), V(1.42, 1.42, 1.42), tela, TELA, nil, BOLA)
	pon("cabeza", V(0, 3.22, 0.5), V(0.62, 0.8, 0.9), tela, TELA, gira(-50, 0, 0), CUNA)
	for i = 0, 6 do
		local a = math.rad(-126 + i * 42)
		pon("cabeza", V(math.sin(a) * 0.62, 2.6 + math.cos(a) * 0.68, -0.46), V(0.52, 0.2, 0.42), if i % 2 == 0 then tela:Lerp(filo, 0.16) else tela, TELA, CFrame.Angles(0, 0, -a))
	end
	if brujo then
		pon("cabeza", V(0, 2.66, -0.5), V(0.74, 0.72, 0.5), hueso, LISO)
		pon("cabeza", V(0, 2.3, -0.62), V(0.44, 0.4, 0.5), hueso:Lerp(forro, 0.12), LISO)
		pon("cabeza", V(0, 2.36, -0.88), V(0.18, 0.16, 0.06), forro, LISO, DIAMANTE)
	else
		pon("cabeza", V(0, 2.58, -0.2), V(1.12, 1.12, 1.12), rgb(10, 10, 26), LISO, nil, BOLA)
	end
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		if brujo then
			pon("cabeza", V(lado * 0.2, 2.68, -0.75), V(0.24, 0.2, 0.06), forro, LISO)
			pon("cabeza", V(lado * 0.2, 2.68, -0.78), V(0.13, 0.11, 0.06), luz, NEON)
			for k = 0, 4 do -- cuerno enroscado
				local a = math.rad(-20 + k * 62)
				local r, g = 0.46 - k * 0.03, 0.34 - k * 0.05
				pon("cabeza", V(lado * (0.8 + k * 0.05), 2.86 + math.cos(a) * r, 0.02 + math.sin(a) * r), V(g, g, 0.5), hueso:Lerp(forro, 0.2 + k * 0.05), LISO, CFrame.Angles(a, 0, 0))
			end
		else
			pon("cabeza", V(lado * 0.24, 2.64, -0.72), V(0.24, 0.12, 0.08), claro, NEON, gira(0, 0, lado * 18))
		end
		pon("torso", V(lado * 0.56, 1.84, 0), V(0.9, 0.5, 1.02), tela, TELA, gira(0, 0, -lado * 26))
		pon("tela", V(lado * 0.24, 0.3, -0.48), V(0.2, 2.3, 0.08), filo, TELA)
		colgar(V(lado * 0.24, 1.5, -0.46), lado, pon)
		pon("brazo" .. L, V(lado * 0.96, 1.4, 0), V(0.5, 1.05, 0.54), tela, TELA, gira(0, 0, lado * 6))
		pon("antebrazo" .. L, V(lado * 1.02, 0.5, 0), V(0.62, 0.92, 0.72), tela, TELA)
		pon("antebrazo" .. L, V(lado * 1.02, 0.06, 0), V(0.76, 0.16, 0.86), filo, TELA)
		pon("antebrazo" .. L, V(lado * 1.02, -0.02, 0), V(0.62, 0.06, 0.72), forro, TELA)
		pon("antebrazo" .. L, V(lado * 1.02, -0.18, 0), V(0.3, 0.34, 0.26), hueso, LISO)
		for k = -1, 1 do
			pon("antebrazo" .. L, V(lado * 1.02 + k * 0.11, -0.48, -0.03), V(0.07, 0.38, 0.08), hueso, LISO, gira(12, 0, k * 10))
		end
	end
	if brujo then
		pon("arma", V(0, -0.5, 0), V(0.16, 4.6, 0.16), rgb(66, 44, 36), MADERA)
		pon("arma", V(0, 1.86, 0), V(0.34, 0.86, 0.86), metal, METAL, gira(0, 0, 90), CIL)
		for k = 0, 3 do
			local a = k * math.pi / 2
			pon("arma", V(math.sin(a) * 0.42, 2.2, math.cos(a) * 0.42), V(0.12, 0.6, 0.12), filo, METAL, CFrame.Angles(0, a, 0) * gira(14, 0, 0))
		end
		local llama = pon("arma", V(0, 2.2, 0), V(0.62, 0.62, 0.62), luz, NEON, nil, BOLA)
		fuegoEn(llama, luz, claro, 1.2 * s, 20)
		luzEn(llama, luz, 16, 1.8)
	else
		pon("arma", V(0, -0.36, 0), V(0.07, 0.5, 0.07), metal, METAL)
		pon("arma", V(0, -0.64, 0), V(0.32, 0.14, 0.32), metal, METAL)
		pon("arma", V(0, -0.76, 0), V(0.62, 0.12, 0.62), metal, METAL)
		pon("arma", V(0, -1.5, 0), V(0.62, 0.14, 0.62), metal, METAL)
		for k = 0, 3 do
			pon("arma", V(if k % 2 == 0 then 0.25 else -0.25, -1.13, if k < 2 then 0.25 else -0.25), V(0.08, 0.66, 0.08), metal, METAL)
		end
		local llama = pon("arma", V(0, -1.12, 0), V(0.44, 0.44, 0.44), claro, NEON, nil, BOLA)
		fuegoEn(llama, luz, claro, 0.6 * s, 8)
		luzEn(llama, luz, 14, 1)
	end
	return h, { hombro = V(0.82, 1.85, 0), codo = V(1, 0.9, 0), cadera = V(0.4, -0.2, 0), rodilla = V(0.4, -1.6, 0), mano = V(1.02, -0.32, 0), flota = true }, { hD = 44, cD = 52, m = -96, zD = 6, hI = 18, cI = 40, zI = 10, tX = -4 }
end

-- Una espada enorme, de punta hacia abajo, con el ojo en la guarda. No tiene brazos ni piernas.
local function espadaViva(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local marfil, oro, noche, rosa, miel = rgb(238, 226, 206), rgb(228, 176, 66), rgb(38, 40, 84), rgb(255, 143, 163), rgb(255, 194, 122)
	pon("torso", V(0, -0.9, 0), V(0.86, 4.2, 0.24), marfil, METAL)
	pon("torso", V(0, -3.05, 0), V(0.6, 0.6, 0.22), marfil, METAL, DIAMANTE)
	pon("torso", V(0, -0.9, 0), V(0.16, 3.7, 0.3), rosa, NEON)
	for _, x in { -1, 1 } do
		pon("torso", V(x * 0.44, -0.9, 0), V(0.08, 4.1, 0.16), miel, NEON)
		for k = 0, 3 do -- alas de la guarda
			pon("torso", V(x * (1.05 + k * 0.42), 1.5 + k * 0.3, 0), V(0.9, 0.34, 0.3), oro, METAL, gira(0, 0, x * (18 + k * 12)))
		end
	end
	pon("torso", V(0, 1.4, 0), V(1.5, 1, 0.6), oro, METAL)
	pon("cabeza", V(0, 1.4, -0.3), V(0.9, 0.5, 0.1), noche, LISO)
	pon("cabeza", V(0, 1.4, -0.36), V(0.4, 0.42, 0.08), rosa, NEON)
	pon("cabeza", V(0, 1.4, -0.4), V(0.09, 0.36, 0.08), noche, LISO)
	pon("torso", V(0, 2.4, 0), V(0.34, 1.2, 0.34), noche, CUERO)
	pon("torso", V(0, 3.2, 0), V(0.62, 0.62, 0.3), oro, METAL, DIAMANTE)
	pon("torso", V(0, 3.2, -0.12), V(0.3, 0.3, 0.2), miel, NEON, DIAMANTE)
	return h, { hombro = V(0.8, 1.4, 0), codo = V(0.8, 0.6, 0), cadera = V(0.4, -0.5, 0), rodilla = V(0.4, -1.6, 0), mano = V(0.8, 0, 0), flota = true }, {}
end

-- ===== Autómata ===== : caldera con piernas de columna, un solo ojo y un solo brazo.
local function robot(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local cobre, laton, fierro, roca, ambar, claro, musgo = rgb(142, 78, 50), rgb(206, 156, 70), rgb(58, 58, 70), rgb(112, 114, 108), rgb(255, 182, 41), rgb(255, 233, 166), rgb(74, 100, 44)
	pon("torso", V(0, 0.5, 0), V(4.2, 3.4, 3.4), cobre, METAL)
	pon("torso", V(0, 0.5, 0), V(3.4, 3.6, 4), cobre, METAL)
	for _, y in { -0.8, 1.7 } do
		pon("torso", V(0, y, 0), V(4.4, 0.3, 3.6), laton, METAL)
	end
	pon("torso", V(0, -1.45, 0), V(3.9, 0.45, 3.4), laton, METAL)
	pon("torso", V(0.3, 2.3, 0), V(4.6, 0.7, 3), roca)
	pon("torso", V(0, 0.4, -1.95), V(0.3, 2.4, 2.4), laton, METAL, FRENTE, CIL)
	pon("torso", V(0, 0.4, -2.02), V(0.3, 1.8, 1.8), ambar, NEON, FRENTE, CIL)
	pon("torso", V(0, 0.4, -2.06), V(0.3, 0.8, 0.8), claro, NEON, FRENTE, CIL)
	for k = -1, 1 do
		pon("torso", V(k * 0.5, 0.4, -2.2), V(0.12, 1.9, 0.1), fierro, METAL)
	end
	for _, x in { 0.9, 2 } do
		pon("torso", V(x, 3.1, 1.5), V(0.7, 1.7, 0.7), cobre, METAL)
		pon("torso", V(x, 3.9, 1.5), V(0.9, 0.22, 0.9), laton, METAL)
	end
	pon("torso", V(-2, 2.7, 0.2), V(1.4, 0.3, 1.6), musgo, PASTO)
	pon("torso", V(-2.7, 1.9, 0), V(1, 1.1, 1.1), fierro, METAL)
	pon("cabeza", V(0, 3.1, -0.9), V(3, 1.6, 2.2), roca)
	pon("cabeza", V(0, 3.1, -2), V(2.8, 0.66, 0.2), fierro, METAL)
	pon("cabeza", V(-0.3, 3.1, -2.12), V(0.62, 0.62, 0.2), ambar, NEON)
	pon("cabeza", V(-0.3, 3.1, -2.18), V(0.3, 0.3, 0.2), claro, NEON)
	pon("cabeza", V(0, 2.5, -1.4), V(2.4, 0.5, 1.6), cobre, METAL)
	pon("brazoD", V(3.2, 1.9, 0), V(2, 1.8, 2.2), roca)
	pon("brazoD", V(3.3, 0.6, 0), V(1.2, 1.4, 1.3), cobre, METAL)
	pon("antebrazoD", V(3.3, -0.6, 0), V(1.6, 1.8, 1.8), cobre, METAL)
	pon("antebrazoD", V(3.3, -1.5, 0), V(0.8, 0.8, 0.8), fierro, METAL)
	pon("antebrazoD", V(3.3, -2.5, -0.1), V(2, 1.8, 2.6), roca)
	pon("antebrazoD", V(3.3, -2.5, -1.42), V(0.9, 0.9, 0.1), ambar, NEON)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("pierna" .. L, V(lado * 1.2, -2.1, 0), V(1.6, 1.4, 1.6), roca)
		pon("espinilla" .. L, V(lado * 1.2, -3.1, -0.15), V(2, 0.8, 2.3), roca)
	end
	return h, { hombro = V(2.6, 2.1, 0), codo = V(3.3, 0.3, 0), cadera = V(1.2, -1.5, 0), rodilla = V(1.2, -2.7, 0), mano = V(3.3, -2.5, 0) }, { zD = 4, cD = 6 }
end

-- ===== Fénix ===== : las alas son sus brazos.
local function ave(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local vino, carmesi, naranja, miel, oro, ceniza, blanco = rgb(92, 20, 30), rgb(168, 36, 34), rgb(238, 104, 34), rgb(255, 211, 74), rgb(206, 156, 70), rgb(84, 78, 88), rgb(255, 246, 210)
	pon("torso", V(0, -0.3, 0), V(1.9, 2.2, 1.7), carmesi, LISO)
	pon("torso", V(0, -0.1, 0), V(1.6, 2.4, 2), vino, LISO)
	pon("torso", V(0, 0.2, -1.02), V(0.72, 0.72, 0.2), miel, NEON, DIAMANTE)
	for _, x in { -1, 1 } do
		pon("torso", V(x * 0.62, 0.1, -0.98), V(0.5, 1, 0.24), ceniza)
	end
	for k = -2, 2 do -- la cola, en abanico
		local a = gira(-62, k * -20, 0)
		pon("torso", V(k * 0.5, -1.5, 1.6), V(0.46, 2.6, 0.16), vino, LISO, a)
		pon("torso", V(k * 0.95, -2.3, 3), V(0.6, 1.4, 0.16), naranja, LISO, a)
		pon("torso", V(k * 1.15, -2.6, 3.7), V(0.34, 0.34, 0.2), miel, NEON, a)
	end
	pon("cabeza", V(0, 1.24, -0.24), V(0.8, 1, 0.8), carmesi, LISO)
	pon("cabeza", V(0, 2, -0.5), V(1.1, 0.8, 1.2), oro, METAL)
	pon("cabeza", V(0, 1.85, -1.35), V(0.4, 0.4, 0.7), oro, METAL)
	pon("cabeza", V(0, 1.6, -1.5), V(0.26, 0.3, 0.3), oro, METAL)
	for _, x in { -1, 1 } do
		pon("cabeza", V(x * 0.52, 2, -0.8), V(0.14, 0.18, 0.4), blanco, NEON)
	end
	for k = -2, 2 do -- la cresta
		pon("cabeza", V(k * 0.24, 2.95 - math.abs(k) * 0.16, 0), V(0.22, 1.3 - math.abs(k) * 0.2, 0.2), if k % 2 == 0 then naranja else miel, LISO, gira(10, 0, k * -10))
	end
	for _, x in { -1, 1 } do
		local L = if x == 1 then "D" else "I"
		pon("brazo" .. L, V(x * 1.7, 0.8, 0.1), V(1.7, 0.6, 0.5), carmesi, LISO, gira(0, 0, x * 20))
		pon("brazo" .. L, V(x * 1.1, 0.7, 0.1), V(0.7, 0.8, 0.7), oro, METAL)
		pon("antebrazo" .. L, V(x * 3.3, 1.3, 0.1), V(1.9, 0.44, 0.4), carmesi, LISO, gira(0, 0, x * 10))
		for k = 0, 6 do -- plumas largas: oscuras de la raíz y encendidas de la punta
			local grupo = (if k < 3 then "brazo" else "antebrazo") .. L
			local px, giro = x * (1.3 + k * 0.48), gira(0, 0, x * (4 + k * 8))
			local largo = 1.5 + k * 0.16
			local cf = CFrame.new(px, 0.9 + k * 0.06, 0.13 + (k % 2) * 0.05) * giro -- una adelante y otra atrás: así no se enciman sus caras
			local a, b = (cf * CFrame.new(0, -largo * 0.4, 0)).Position, (cf * CFrame.new(0, -largo * 0.95, 0)).Position
			pon(grupo, a, V(0.44, largo * 0.8, 0.14), if k % 2 == 0 then vino else carmesi, LISO, giro)
			pon(grupo, b, V(0.36, largo * 0.4, 0.12), if k % 2 == 0 then naranja else miel, LISO, giro)
		end
		pon("pierna" .. L, V(x * 0.5, -1.7, 0.1), V(0.7, 0.9, 0.8), vino, LISO)
		pon("espinilla" .. L, V(x * 0.5, -2.6, 0), V(0.26, 1.2, 0.26), oro, METAL)
		pon("espinilla" .. L, V(x * 0.5, -3.35, -0.2), V(0.6, 0.24, 0.9), oro, METAL)
	end
	return h, { hombro = V(0.9, 0.7, 0), codo = V(2.4, 1.1, 0), cadera = V(0.5, -1.3, 0), rodilla = V(0.5, -2.1, 0), mano = V(4.2, 1.4, 0) }, { zD = 6, zI = 6 }
end

-- Una serpiente de mar que asoma del agua: el cuello, la cabeza con sus aletas y dos arcos del lomo.
local function serpiente(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local honda, escama, clara, panza, bronce, coral, vela, luz = rgb(16, 46, 62), rgb(28, 78, 98), rgb(44, 112, 130), rgb(184, 196, 170), rgb(150, 120, 64), rgb(196, 58, 52), rgb(40, 150, 150), rgb(43, 217, 255)
	for k = 0, 3 do -- el cuello, en S
		local z, y = ({ 0.4, -0.2, -0.3, 0 })[k + 1], -3.6 + k * 1.25
		pon("torso", V(0, y, z), V(1.7 - k * 0.12, 1.4, 1.7 - k * 0.12), if k % 2 == 0 then escama else honda, LISO)
		pon("torso", V(0, y, z - 0.86 + k * 0.06), V(1, 1.1, 0.2), panza)
		pon("torso", V(0, y + 0.1, z + 1), V(0.16, 1, 0.7), vela, LISO, gira(-16, 0, 0))
		for _, x in { -1, 1 } do
			pon("torso", V(x * (0.86 - k * 0.06), y, z), V(0.08, 0.2, 1), luz, NEON)
		end
	end
	pon("torso", V(0, 0.4, -0.05), V(1.9, 0.4, 1.9), bronce, METAL)
	pon("cabeza", V(0, 1.5, -0.6), V(2, 1.1, 2.6), escama, LISO)
	pon("cabeza", V(0, 2.1, -0.2), V(1.6, 0.4, 1.9), clara, LISO)
	pon("cabeza", V(0, 1.6, -2.1), V(1.3, 0.8, 0.9), bronce, METAL)
	pon("cabeza", V(0, 0.8, -1), V(1.6, 0.4, 2.2), honda, LISO)
	pon("cabeza", V(0, 1.05, -1.7), V(1.1, 0.16, 1.3), luz, NEON)
	for _, x in { -1, 1 } do
		local L = if x == 1 then "D" else "I"
		for k = 0, 2 do
			pon("cabeza", V(x * 1.02, 1.75 + (k % 2) * 0.24, -1.4 + k * 0.6), V(0.1, 0.18, 0.3), luz, NEON)
		end
		pon("cabeza", V(x * 0.7, 2.8, 0.3), V(0.3, 1.3, 0.3), coral, LISO, gira(24, 0, -x * 18))
		pon("brazo" .. L, V(x * 1.9, 1.9, 0.5), V(1.8, 1.6, 0.12), vela, LISO, gira(0, x * -24, x * 14)) -- las aletas de la cabeza
		pon("brazo" .. L, V(x * 1.9, 2.7, 0.5), V(1.9, 0.14, 0.22), panza, LISO, gira(0, x * -24, x * 14))
		local a = if x == 1 then 1 else 0.8
		for k = -1, 1 do -- los arcos del lomo
			pon("pierna" .. L, V(x * (3.6 + k * 0.9), -3.3 + (1 - math.abs(k)) * 0.9 * a, 1), V(1.2, 1.2, if k == 0 then 1.36 else 1.2) * a, if k == 0 then clara else escama, LISO, gira(0, 0, k * x * -40))
			pon("pierna" .. L, V(x * (3.6 + k * 0.9), -2.6 + (1 - math.abs(k)) * 0.9 * a, 1), V(0.5, 0.5, 0.14) * a, vela, LISO, gira(0, 0, 45))
		end
	end
	return h, { hombro = V(1, 1.7, 0.3), codo = V(2.4, 1.9, 0.5), cadera = V(3.6, -3.2, 1), rodilla = V(3.6, -3.8, 1), mano = V(3, 2, 0.5) }, {}
end

-- Un dragón de cuatro patas: lomo de tejas, cuello en S, alas de vigas y cola con maza.
local function reptil(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local jade, claro, oro, hueso, panza, tela, luz = rgb(34, 104, 78), rgb(92, 168, 130), rgb(206, 160, 70), rgb(226, 214, 184), rgb(170, 196, 164), rgb(96, 50, 110), rgb(196, 110, 255)
	pon("torso", V(0, -1.2, 0.9), V(2.2, 1.7, 3.2), jade, LISO)
	pon("torso", V(0, -1.6, 0.6), V(1.7, 1.3, 3.3), panza, LISO)
	for k = 0, 3 do -- tejas del lomo, con su remate de oro
		pon("torso", V(0, -0.24 + k * 0.02, -0.4 + k * 0.8), V(2.5 - k * 0.2, 0.26, 0.7), claro, LISO, gira(8, 0, 0))
		pon("torso", V(0, 0.1, -0.4 + k * 0.8), V(0.24, 0.5, 0.36), oro, METAL)
	end
	pon("torso", V(0, -0.9, -0.84), V(0.7, 0.7, 0.24), luz, NEON, DIAMANTE)
	for k = 0, 4 do -- la cola: serpentea y levanta la maza
		pon("torso", V(math.sin(k * 0.9) * -0.6, -1.4 + k * k * 0.07, 2.9 + k * 0.8), V(1.4 - k * 0.2, 1.2 - k * 0.16, 1), if k % 2 == 0 then jade else claro, LISO, gira(0, k * 12 - 24, 0))
	end
	pon("torso", V(0.3, 0.2, 6.8), V(1.1, 1.1, 1.1), luz, NEON, DIAMANTE)
	for k = 0, 2 do -- el cuello, en S
		pon("cabeza", V(0, -0.2 + k * 0.86, -1.1 - ({ 0, 0.3, 0.1 })[k + 1]), V(1.2 - k * 0.08, 1.05, 1.2 - k * 0.08), if k % 2 == 0 then jade else claro, LISO)
		pon("cabeza", V(0, -0.2 + k * 0.86, -1.74 - ({ 0, 0.3, 0.1 })[k + 1]), V(0.7, 0.8, 0.16), panza, LISO)
	end
	pon("cabeza", V(0, 2.5, -1.7), V(1.5, 1, 1.7), jade, LISO)
	pon("cabeza", V(0, 2.35, -2.9), V(1.1, 0.6, 1.1), claro, LISO)
	pon("cabeza", V(0, 1.86, -2.4), V(1, 0.3, 1.7), hueso, LISO)
	pon("cabeza", V(0, 2.98, -2), V(0.5, 0.2, 0.9), oro, METAL)
	for _, x in { -1, 1 } do
		local L = if x == 1 then "D" else "I"
		pon("cabeza", V(x * 0.7, 2.7, -2.3), V(0.16, 0.22, 0.4), luz, NEON)
		pon("cabeza", V(x * 0.55, 3.4, -1.2), V(0.24, 1.3, 0.24), hueso, LISO, gira(38, 0, -x * 14))
		pon("cabeza", V(x * 0.9, 2.1, -3.1), V(0.9, 0.1, 0.1), oro, METAL, gira(0, x * 26, x * 18))
		pon("brazo" .. L, V(x * 1.5, 0.9, 0.5), V(0.4, 3, 0.5), jade, LISO, gira(0, 0, -x * 26)) -- las vigas del ala y su estandarte
		pon("brazo" .. L, V(x * 2.7, 2.4, 0.6), V(2, 0.36, 0.42), jade, LISO, gira(0, 0, x * 22))
		pon("brazo" .. L, V(x * 2.8, 1.3, 0.62), V(1.7, 2, 0.1), tela, TELA, gira(0, 0, x * 10))
		pon("brazo" .. L, V(x * 2, 2.1, 0.6), V(0.5, 0.5, 0.6), oro, METAL)
		for i, z in { -0.7, 2 } do -- cuatro patas: las de adelante y las de atrás
			local g = if i == 1 then "pierna" else "espinilla"
			pon(g .. L, V(x * 1.3, -1.7, z), V(0.8, 1.5, 0.9), jade, LISO)
			pon(g .. L, V(x * 1.35, -2.8, z), V(0.62, 1.1, 0.62), claro, LISO)
			pon(g .. L, V(x * 1.35, -3.5, z - 0.2), V(0.9, 0.4, 1.2), oro, METAL)
		end
	end
	return h, { hombro = V(1, 0.2, 0.4), codo = V(2, 2.1, 0.6), cadera = V(1.3, -1.1, -0.7), rodilla = V(1.3, -1.1, 2), mano = V(3.4, 2, 0.6) }, {}
end

-- Un dios sentado en el aire: máscara de mármol, disco de sol a la espalda, manto en escalones y seis manos sueltas.
local function deidad(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local marmol, sombra, oro, noche, luz, ojo = rgb(214, 206, 190), rgb(168, 158, 142), rgb(214, 160, 62), rgb(38, 46, 78), rgb(255, 242, 184), rgb(127, 232, 255)
	for k = 0, 2 do -- el torso, una pirámide al revés; el manto, escalones que se abren
		pon("torso", V(0, 0.9 - k * 0.7, 0), V(2.6 - k * 0.5, 0.7, 1.5 - k * 0.2), if k % 2 == 0 then marmol else sombra, LISO)
		pon("torso", V(0, -1.5 - k * 0.8, 0.1), V(2.4 + k * 0.8, 0.72, 2.2 + k * 0.7), if k % 2 == 0 then marmol else sombra, LISO)
		pon("torso", V(0, -1.5 - k * 0.8, -1.02 - k * 0.35), V(0.9, 0.74, 0.12), oro, METAL)
	end
	pon("torso", V(0, 0.4, -0.76), V(1, 1, 0.16), noche, LISO)
	pon("torso", V(0, 0.4, -0.9), V(0.6, 0.6, 0.3), luz, NEON, DIAMANTE)
	pon("cabeza", V(0, 2.2, -0.2), V(1.7, 1.8, 1.5), marmol, LISO)
	pon("cabeza", V(0, 2.13, -1), V(1.5, 1.6, 0.16), sombra, LISO)
	pon("cabeza", V(0, 3.24, -0.2), V(1.9, 0.4, 1.7), oro, METAL)
	pon("cabeza", V(0, 3.6, -0.2), V(1.1, 0.4, 1), noche, LISO)
	pon("cabeza", V(0, 1.5, -1.1), V(0.6, 0.14, 0.08), oro, METAL)
	for k = 0, 3 do -- el disco: losas en rueda detrás de la cabeza
		pon("torso", V(0, 2.1, 0.9 + k * 0.02), V(4.6, 1.5, 0.2), if k % 2 == 0 then marmol else oro, LISO, gira(0, 0, k * 45))
	end
	pon("torso", V(0, 2.1, 1.02), V(2.6, 2.6, 0.24), noche, LISO, gira(0, 0, 45))
	for _, x in { -1, 1 } do
		local L = if x == 1 then "D" else "I"
		pon("cabeza", V(x * 0.36, 2.3, -1.1), V(0.42, 0.16, 0.08), ojo, NEON)
		for i, y in { 2.6, 0.9, -0.6 } do -- las manos: tres de cada lado
			local g = if i == 1 then "brazo" elseif i == 2 then "antebrazo" else "pierna"
			local cx = x * (3.3 + (i % 2) * -0.5)
			pon(g .. L, V(cx, y, -0.6), V(0.8, 0.9, 0.4), marmol, LISO)
			pon(g .. L, V(cx, y - 0.66, -0.6), V(0.7, 0.3, 0.5), oro, METAL)
			for k = -1, 1 do
				pon(g .. L, V(cx + k * 0.26, y + 0.66, -0.6), V(0.2, 0.6 - math.abs(k) * 0.12, 0.24), marmol, LISO)
			end
			pon(g .. L, V(cx, y, -0.84), V(0.34, 0.34, 0.08), ojo, NEON)
		end
	end
	return h, { hombro = V(3, 2.6, -0.6), codo = V(3.3, 0.9, -0.6), cadera = V(2.8, -0.6, -0.6), rodilla = V(2.8, -1.2, -0.6), mano = V(3.3, 0.9, -0.6) }, {}
end

-- Los lobos del valle, mientras llega su modelo. En cuatro patas: las de adelante son sus brazos.
local function lobo(m: Model, s: number, alfa: boolean): ({ Hueso }, Esqueleto, Pose)
	local h, pon, colgar = taller(m, s)
	local lomo, panza, negro, luz = if alfa then rgb(44, 48, 74) else rgb(92, 104, 138), if alfa then rgb(140, 150, 180) else rgb(170, 182, 210), rgb(30, 32, 48), if alfa then rgb(185, 140, 255) else rgb(87, 232, 216)
	pon("torso", V(0, 0.9, -1.2), V(2.3, 2.5, 2.8), lomo, TELA)
	pon("torso", V(0, 0.8, 1.6), V(1.9, 2.1, 3.2), lomo, TELA)
	pon("torso", V(0, 0, -0.72), V(1.7, 1.2, 2.7), panza, TELA)
	for i = 0, 2 do -- los cristales del lomo
		pon("torso", V((i - 1) * 0.3, 2.3 - i * 0.2, -1 + i * 1.2), V(0.6, 1.5 - i * 0.3, 0.6), luz, NEON, gira(-16, i * 30, (i - 1) * 14))
	end
	pon("tela", V(0, 0.6, 3.9), V(0.8, 0.8, 2.6), panza, TELA, gira(28, 0, 0))
	colgar(V(0, 1.2, 3), 1, pon)
	pon("cabeza", V(0, 2.4, -3.1), V(1.8, 1.7, 1.7), lomo, TELA)
	pon("cabeza", V(0, 2.1, -4.4), V(0.9, 0.9, 1.4), panza, TELA)
	pon("cabeza", V(0, 2.4, -5.1), V(0.5, 0.4, 0.3), negro, LISO)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.6, 3.5, -2.9), V(0.5, 0.9, 0.3), lomo, TELA)
		pon("cabeza", V(lado * 0.5, 2.6, -3.98), V(0.4, 0.24, 0.1), luz, NEON)
		pon("brazo" .. L, V(lado * 0.8, -0.9, -1.8), V(0.8, 1.9, 0.9), lomo, TELA)
		pon("antebrazo" .. L, V(lado * 0.8, -2.6, -1.8), V(0.6, 1.8, 0.7), panza, TELA)
		pon("pierna" .. L, V(lado * 0.8, -0.8, 2.4), V(0.9, 1.9, 1.3), lomo, TELA)
		pon("espinilla" .. L, V(lado * 0.8, -2.6, 2.6), V(0.6, 1.8, 0.7), panza, TELA)
	end
	return h, { hombro = V(0.8, 0, -1.8), codo = V(0.8, -1.7, -1.8), cadera = V(0.8, 0.1, 2.4), rodilla = V(0.8, -1.7, 2.5), mano = V(0.8, -3, -1.8) }, {}
end

-- Arma el cuerpo de un enemigo dentro de `m`. Devuelve sus piezas, sus articulaciones y cómo se para.
function Cuerpos.crear(tipo: string, m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	if tipo == "JefePiedra" then
		return guardianPiedra(m, s)
	elseif tipo == "JefeFaraon" then
		return faraon(m, s)
	elseif tipo == "JefeGuerra" then
		return senorGuerra(m, s)
	elseif tipo == "JefeAlba" then
		return espadaViva(m, s)
	elseif tipo == "JefeAutomata" then
		return robot(m, s)
	elseif tipo == "JefeFenix" then
		return ave(m, s)
	elseif tipo == "JefeLeviatan" then
		return serpiente(m, s)
	elseif tipo == "JefeDragon" then
		return reptil(m, s)
	elseif tipo == "JefeDios" then
		return deidad(m, s)
	elseif tipo == "Saqueador" then
		return saqueador(m, s)
	elseif tipo == "Momia" then
		return momia(m, s)
	elseif tipo == "Chacal" then
		return chacal(m, s)
	elseif tipo == "Esqueleto" then
		return esqueleto(m, s)
	elseif tipo == "Espiritu" or tipo == "Brujo" then
		return espectro(m, s, tipo == "Brujo")
	elseif tipo == "LoboCristal" or tipo == "Alfa" then
		return lobo(m, s, tipo == "Alfa")
	end
	return centinela(m, s)
end

return Cuerpos
