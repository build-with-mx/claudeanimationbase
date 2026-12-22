--!strict
-- Cuerpos de los enemigos (animados en cada cliente) y armas/poderes en la mano de los jugadores.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))

local Visuales = {}
local NEON, PIEDRA = Enum.Material.Neon, Enum.Material.Slate

type Hueso = { p: BasePart, base: CFrame, grupo: string, pivote: Vector3?, fase: number }
-- Articulaciones del lado derecho (el izquierdo es el espejo).
type Esqueleto = { hombro: Vector3, codo: Vector3, cadera: Vector3, rodilla: Vector3, mano: Vector3 }
type Pose = { [string]: number } -- grados: hD/hI hombros, cD/cI codos, zD/zI abrir brazos, tX/tY torso, m muñeca; alza en studs
type Cuerpo = {
	raiz: BasePart, tipo: string, modelo: Model, huesos: { Hueso }, esqueleto: Esqueleto, quieto: Pose, cf: CFrame, paso: number,
	barra: Frame?, gesto: string, gestoInicio: number, gestoDur: number, escala: number, destello: number,
}
type Pon = (grupo: string, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?) -> Part
local cuerpos: { [Instance]: Cuerpo } = {}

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

local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
local FRENTE = gira(0, 90, 0) -- un cilindro mirando al frente
local DIAMANTE = gira(0, 0, 45)
local METAL, OXIDO, TELA, PASTO = Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.Fabric, Enum.Material.Grass

local function runa(pon: Pon, grupo: string, pos: Vector3, alto: number, color: Color3)
	pon(grupo, pos, V(0.08, alto, 0.08), color, NEON)
	pon(grupo, pos + V(0, alto * 0.22, 0), V(0.38, 0.08, 0.08), color, NEON, gira(0, 0, 40))
	pon(grupo, pos + V(0, alto * 0.02, 0), V(0.38, 0.08, 0.08), color, NEON, gira(0, 0, -40))
	pon(grupo, pos - V(0, alto * 0.25, 0), V(0.26, 0.26, 0.07), color, NEON, DIAMANTE)
end

-- ===== Centinela: golem pequeño de las ruinas =====
local function centinela(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local piedra, clara, brillo, musgo = rgb(112, 108, 104), rgb(136, 130, 122), rgb(255, 196, 80), rgb(80, 108, 52)
	pon("torso", V(0, 1.2, 0), V(3.4, 2.3, 2), piedra)
	pon("torso", V(0, -0.4, 0), V(2.2, 1.2, 1.5), piedra)
	pon("torso", V(0, 1.25, -1), V(0.3, 1.5, 1.5), clara, PIEDRA, FRENTE, CIL)
	pon("torso", V(0, 1.25, -1.18), V(0.66, 0.66, 0.2), brillo, NEON, DIAMANTE)
	pon("torso", V(0, 0.1, -0.8), V(0.1, 1.2, 0.1), brillo, NEON)
	pon("torso", V(0.6, 2.4, 0.1), V(1.8, 0.3, 1.9), musgo, PASTO, gira(0, 10, 4))
	pon("cabeza", V(0, 3, -0.2), V(1.4, 1.2, 1.3), piedra)
	pon("cabeza", V(0, 3.55, -0.3), V(1.6, 0.35, 1.2), clara)
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		pon("cabeza", V(lado * 0.33, 3.05, -0.88), V(0.34, 0.16, 0.1), brillo, NEON, gira(0, 0, lado * 14))
		pon("brazo" .. L, V(lado * 2.1, 2.3, 0), V(1.6, 1.1, 1.8), clara, PIEDRA, gira(0, 0, -lado * 14))
		pon("brazo" .. L, V(lado * 2.3, 1.3, 0), V(0.9, 1.4, 0.95), piedra)
		pon("antebrazo" .. L, V(lado * 2.4, -0.2, 0), V(1.25, 1.6, 1.3), piedra)
		pon("antebrazo" .. L, V(lado * 2.4, -0.1, -0.68), V(0.12, 1.1, 0.08), brillo, NEON)
		pon("antebrazo" .. L, V(lado * 2.4, -1.3, -0.1), V(1.1, 0.8, 1.1), clara)
		pon("pierna" .. L, V(lado * 0.85, -1.5, 0), V(1.1, 1.3, 1.2), piedra)
		pon("espinilla" .. L, V(lado * 0.85, -2.6, 0), V(1.25, 1.2, 1.3), clara)
		pon("espinilla" .. L, V(lado * 0.85, -3.2, -0.25), V(1.4, 0.5, 1.8), piedra)
	end
	return h, { hombro = V(2.1, 2.1, 0), codo = V(2.35, 0.6, 0), cadera = V(0.85, -0.9, 0), rodilla = V(0.85, -2, 0), mano = V(2.4, -1.4, 0) }, {}
end

-- ===== Jefe 1: Guardián de Piedra (coloso con runas doradas y musgo) =====
local function guardianPiedra(m: Model, s: number): ({ Hueso }, Esqueleto, Pose)
	local h, pon = taller(m, s)
	local roca, clara, negra, oro, musgo = rgb(60, 64, 76), rgb(82, 86, 98), rgb(36, 38, 48), rgb(255, 176, 60), rgb(74, 100, 44)
	-- torso ancho y cintura estrecha
	pon("torso", V(0, 1.5, 0), V(3.5, 1.9, 2), roca)
	pon("torso", V(0, 2.45, 0.1), V(2.9, 0.7, 1.9), clara)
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
	pon("torso", V(0, 1.36, -1.3), V(0.5, 0.5, 0.26), rgb(255, 224, 150), NEON, DIAMANTE)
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
		pon("brazo" .. L, V(lado * 2.3, 3.03, 0), V(1.9, 0.3, 2.1), musgo, PASTO, gira(0, 0, -lado * 12))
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

local function fuegoEn(p: BasePart, color: Color3, color2: Color3, tam: number, cuanto: number, textura: string?)
	local e = Instance.new("ParticleEmitter")
	e.Texture = textura or "rbxasset://textures/particles/fire_main.dds"
	e.Color = ColorSequence.new(color2, color)
	e.LightEmission = 0.9
	e.Size = NumberSequence.new(tam, 0)
	e.Transparency = NumberSequence.new(0.25, 1)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(1, 4)
	e.Acceleration = Vector3.new(0, 8, 0)
	e.Rotation = NumberRange.new(0, 360)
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
	local LISO = Enum.Material.SmoothPlastic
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
		pon("tela", V(q[1], -1.45, -0.56), V(q[2], 2.3, 0.1), q[3], TELA)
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
		pon("tela", V(i * 0.5, 2.1 - largo / 2, 0.62), V(0.56, largo, 0.1), azul:Lerp(negro, math.abs(i) * 0.18), TELA, gira(0, 0, i * 4))
		colgar(V(i * 0.4, 2.1, 0.55), i * 0.8 + 2, pon)
	end
	-- calavera con nemes y corona
	pon("cabeza", V(0, 2.5, 0), V(0.42, 0.5, 0.42), hueso, TELA)
	pon("cabeza", V(0, 3, -0.05), V(0.82, 0.8, 0.85), hueso, LISO)
	pon("cabeza", V(0, 2.58, -0.18), V(0.54, 0.28, 0.6), hueso:Lerp(negro, 0.2), LISO)
	pon("cabeza", V(0, 2.72, -0.49), V(0.44, 0.09, 0.06), rgb(232, 220, 190), LISO)
	pon("cabeza", V(0, 2.92, -0.49), V(0.12, 0.17, 0.05), negro, LISO, DIAMANTE)
	pon("cabeza", V(0, 2.2, -0.42), V(0.16, 0.6, 0.16), oro, METAL)
	pon("cabeza", V(0, 3.38, 0.02), V(1, 0.3, 1.02), azul, TELA)
	pon("cabeza", V(0, 2.75, 0.5), V(0.95, 1.4, 0.2), azul, TELA)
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
		pon("torso", V(0, -0.15, -0.74), V(1.05, 0.12, 0.1), borde, METAL, gira(0, 0, k * 45))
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
		pon("tela", V(i * 0.48, 2.3 - largo / 2, 0.82), V(0.54, largo, 0.1), morado:Lerp(oscuro, 0.25 + (i % 2) * 0.25), TELA, gira(0, 0, i * 4))
		colgar(V(i * 0.36, 2.3, 0.75), i * 0.7 + 1, pon)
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
		pon("espinilla" .. L, V(lado * 0.75, -3.2, -0.95), V(0.5, 0.3, 0.3), borde, METAL)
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

local function espiritu(m: Model): { Hueso }
	local h: { Hueso } = {}
	local claro, brillo = rgb(150, 150, 235), rgb(170, 190, 255)
	local function pon(grupo: string, forma: Enum.PartType, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material, transp: number): Part
		local p = parte(m, forma, tam, color, material)
		p.Transparency = transp
		table.insert(h, { p = p, base = CFrame.new(pos), grupo = grupo, fase = 0 })
		return p
	end
	-- calavera envuelta en llamas azules
	local craneo = pon("cabeza", BOLA, V(0, 1.7, 0), Vector3.one * 2.2, rgb(214, 216, 250), Enum.Material.SmoothPlastic, 0.05)
	pon("cabeza", Enum.PartType.Block, V(0, 0.75, -0.35), V(1.2, 0.7, 1.1), rgb(196, 198, 240), Enum.Material.SmoothPlastic, 0.05)
	for _, lado in { -1, 1 } do
		pon("cabeza", BOLA, V(lado * 0.48, 1.75, -0.78), Vector3.one * 0.72, rgb(22, 20, 50), Enum.Material.SmoothPlastic, 0)
		pon("cabeza", BOLA, V(lado * 0.48, 1.75, -1.06), Vector3.one * 0.3, brillo, NEON, 0)
		pon(if lado == 1 then "brazoD" else "brazoI", BOLA, V(lado * 1.9, 0.3, -0.6), Vector3.one * 0.9, brillo, NEON, 0.2)
	end
	pon("cabeza", Enum.PartType.Block, V(0, 1.25, -1), V(0.2, 0.3, 0.1), rgb(22, 20, 50), Enum.Material.SmoothPlastic, 0)
	for i = 0, 4 do -- manto que se afina hacia abajo
		pon("manto" .. i, BOLA, V(0, 0.3 - i * 0.75, 0.3 + i * 0.18), Vector3.one * (2.6 - i * 0.42), claro, Enum.Material.SmoothPlastic, 0.3 + i * 0.12)
	end
	fuegoEn(craneo, rgb(100, 100, 255), rgb(200, 205, 255), 2, 12)
	return h
end

local function barraVida(raiz: BasePart, nombre: string, alto: number): Frame
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(110, 30)
	b.StudsOffset = Vector3.new(0, alto, 0)
	b.MaxDistance = 75
	b.Adornee = raiz
	b.Parent = raiz
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.55)
	t.BackgroundTransparency = 1
	t.Text = nombre
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Parent = b
	local fondo = Instance.new("Frame")
	fondo.Position = UDim2.fromScale(0, 0.65)
	fondo.Size = UDim2.fromScale(1, 0.3)
	fondo.BackgroundColor3 = Color3.fromRGB(35, 20, 20)
	fondo.BorderSizePixel = 0
	fondo.Parent = b
	local barra = Instance.new("Frame")
	barra.Size = UDim2.fromScale(1, 1)
	barra.BackgroundColor3 = Color3.fromRGB(230, 70, 60)
	barra.BorderSizePixel = 0
	barra.Parent = fondo
	return barra
end

local function agregarEnemigo(raiz: Instance)
	if not raiz:IsA("BasePart") or cuerpos[raiz] then
		return
	end
	local tipo = raiz:GetAttribute("Tipo")
	if type(tipo) ~= "string" then
		return
	end
	local info = Config.Enemigos[tipo]
	local m = Instance.new("Model")
	m.Name = "Cuerpo" .. tipo
	local huesos: { Hueso }
	local escala = info.altura / 7
	local esqueleto: Esqueleto = { hombro = Vector3.zero, codo = Vector3.zero, cadera = Vector3.zero, rodilla = Vector3.zero, mano = Vector3.zero }
	local quieto: Pose = {}
	if tipo == "JefePiedra" then
		huesos, esqueleto, quieto = guardianPiedra(m, escala)
	elseif tipo == "JefeFaraon" then
		huesos, esqueleto, quieto = faraon(m, escala)
	elseif tipo == "JefeGuerra" then
		huesos, esqueleto, quieto = senorGuerra(m, escala)
	elseif tipo == "Centinela" then
		huesos, esqueleto, quieto = centinela(m, escala)
	else
		escala = 1
		huesos = espiritu(m)
	end
	m.Parent = workspace:FindFirstChild("Efectos") or workspace
	local c: Cuerpo = {
		raiz = raiz, tipo = tipo, modelo = m, huesos = huesos, esqueleto = esqueleto, quieto = quieto, cf = raiz.CFrame, paso = 0, gesto = "", gestoInicio = 0,
		gestoDur = 1, escala = escala, destello = 0,
		barra = if info.jefe then nil else barraVida(raiz, info.nombre, info.altura / 2 + 1.5),
	}
	cuerpos[raiz] = c
	local vida = info.vida
	raiz:GetAttributeChangedSignal("Vida"):Connect(function()
		local v, max = raiz:GetAttribute("Vida"), raiz:GetAttribute("VidaMax")
		if type(v) == "number" and type(max) == "number" then
			if v < vida then
				c.destello = os.clock() + 0.1
			end
			vida = v
			if c.barra then
				c.barra.Size = UDim2.fromScale(math.clamp(v / max, 0, 1), 1)
			end
		end
	end)
end

function Visuales.gesto(raiz: unknown, gesto: string, dur: number)
	local c = cuerpos[raiz :: any]
	if c then
		c.gesto, c.gestoInicio, c.gestoDur = gesto, os.clock(), dur
	end
end

-- Giro de un miembro alrededor de su articulación.
local function girar(pivote: Vector3, giro: CFrame): CFrame
	return CFrame.new(pivote) * giro * CFrame.new(-pivote)
end

-- Cada gesto tiene dos momentos: cómo prepara el golpe y cómo lo suelta (justo cuando el daño ocurre).
local GESTOS: { [string]: { Pose } } = {
	golpe = { { hD = 178, hI = 178, cD = 20, cI = 20, tX = 16 }, { hD = 42, hI = 42, tX = -36 } },
	carga = { { hD = -45, hI = -45, cD = 70, cI = 70, tX = -26 }, { hD = 70, hI = 70, cD = 60, cI = 60, tX = -34 } },
	orbes = { { hD = 45, hI = 45, cD = 95, cI = 95, tX = -14 }, { hD = 85, hI = 85, zD = 62, zI = 62, tX = 12 } },
	alzar = { { hD = 168, hI = 168, zD = 28, zI = 28, tX = 12, alza = 1.2 }, { hD = 55, hI = 55, zD = 20, zI = 20, tX = -28 } },
	senalar = { { hD = 60, cD = 110, tY = -30, hI = 20 }, { hD = 92, cD = 0, tY = 22, tX = -12, hI = -20, zI = 20 } },
	tajo = { { hD = 150, cD = 45, zD = 55, tY = -48, m = -50, hI = 30 }, { hD = 62, cD = 4, zD = -32, tY = 48, tX = -22, m = -22, hI = -25 } },
	tajoInverso = { { hD = 85, cD = 55, zD = -55, tY = 48, m = -40 }, { hD = 80, cD = 0, zD = 62, tY = -44, tX = -10, m = -10, hI = 40 } },
	clavar = { { hD = 172, hI = 168, cD = 25, cI = 25, zD = -8, zI = -8, tX = 18, m = -150, alza = 0.9 }, { hD = 62, hI = 62, cD = 18, cI = 18, zD = -12, zI = -12, tX = -30, m = -50 } },
}
local GUERRA: { [string]: { Pose } } = { -- con la espada en alto se ve mejor así
	alzar = { { hD = 176, cD = 4, m = 0, hI = 40, zI = 40, tX = 10, alza = 1 }, { hD = 60, cD = 10, m = -20, tX = -24 } },
	carga = { { hD = -40, cD = 20, m = 10, hI = 60, cI = 80, tX = -26 }, { hD = 100, cD = 4, m = -10, tX = -30, hI = -30 } },
}

function Visuales.poseEnemigo(c: Cuerpo, ahora: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local meta = c.raiz.CFrame
	local antes = c.cf.Position
	c.cf = c.cf:Lerp(meta, 1 - math.exp(-12 * dt))
	local velocidad = Vector3.new(c.cf.Position.X - antes.X, 0, c.cf.Position.Z - antes.Z).Magnitude / math.max(dt, 0.001)
	local s, e = c.escala, c.esqueleto
	c.paso += velocidad * dt * (0.55 / s)
	local balanceo = math.sin(c.paso) * math.clamp(velocidad / 8, 0, 1)
	local g = (ahora - c.gestoInicio) / c.gestoDur
	local activo = g >= 0 and g < 1.6 and c.gesto ~= ""
	local respira = math.sin(ahora * 1.8) * 0.04

	-- mezcla: quieto -> prepara -> suelta -> quieto
	local gesto = (if c.tipo == "JefeGuerra" then GUERRA[c.gesto] else nil) or GESTOS[c.gesto]
	local a: Pose, b: Pose = c.quieto, c.quieto
	local mezcla = 0
	if activo and gesto then
		if g < 0.82 then
			b = gesto[1]
			mezcla = 1 - (1 - g / 0.82) ^ 2
		elseif g < 1 then
			a = gesto[1]
			b = gesto[2]
			mezcla = ((g - 0.82) / 0.18) ^ 2
		else
			a = gesto[2]
			mezcla = math.clamp((g - 1.1) / 0.5, 0, 1)
		end
	end
	local function v(nombre: string): number
		local x, y = a[nombre] or 0, b[nombre] or 0
		return x + (y - x) * mezcla
	end
	local carga = if activo then math.clamp(g, 0, 1) else 0

	local base = c.cf * CFrame.new(0, v("alza") * s, 0)
	if c.tipo == "Espiritu" then
		base *= CFrame.new(0, math.sin(ahora * 2.3) * 0.5 + 0.4, 0)
		for _, h in c.huesos do
			local cf: CFrame
			local onda = string.match(h.grupo, "^manto(%d)")
			if onda then
				local n = tonumber(onda) or 0
				cf = base * CFrame.new(math.sin(ahora * 3 - n * 0.8) * 0.12 * n, 0, math.clamp(velocidad / 14, 0, 1) * n * 0.35) * h.base
			elseif h.grupo ~= "cabeza" then
				local lado = if h.grupo == "brazoD" then 1 else -1
				cf = base * CFrame.new(lado * -0.9 * carga, 1.2 * carga + math.sin(ahora * 3 + lado) * 0.2, -1.1 * carga) * h.base
			else
				cf = base * h.base
			end
			table.insert(partes, h.p)
			table.insert(cfs, cf)
		end
		return
	end

	base *= CFrame.new(0, math.abs(balanceo) * 0.18 * s, 0) * CFrame.Angles(0, 0, balanceo * 0.05)
	local tronco = base * girar(V(0, e.cadera.Y, 0) * s, gira(v("tX"), v("tY"), 0)) * CFrame.new(0, respira * s, 0)
	local juntas: { [string]: CFrame } = { torso = tronco, cabeza = tronco * gira(-v("tX") * 0.4, -v("tY") * 0.5, 0) }
	for _, lado in { -1, 1 } do
		local L = if lado == 1 then "D" else "I"
		local espejo = V(lado, 1, 1)
		local hombro = tronco * girar(e.hombro * espejo * s, gira(v("h" .. L), 0, lado * v("z" .. L)) * CFrame.Angles(-balanceo * lado * 0.45 * (1 - carga), 0, 0))
		juntas["brazo" .. L] = hombro
		juntas["antebrazo" .. L] = hombro * girar(e.codo * espejo * s, gira(v("c" .. L), 0, 0))
		local paso = balanceo * lado
		local cadera = base * girar(e.cadera * espejo * s, CFrame.Angles(paso * 0.6, 0, 0))
		juntas["pierna" .. L] = cadera
		juntas["espinilla" .. L] = cadera * girar(e.rodilla * espejo * s, CFrame.Angles(-math.max(0, -paso) * 0.7, 0, 0))
	end
	-- la espada va en la mano derecha; el báculo flota junto al faraón
	juntas.arma = juntas.antebrazoD * CFrame.new(e.mano * s) * gira(v("m"), 0, 0)
	juntas.baston = c.cf * CFrame.new(0, (math.sin(ahora * 1.5) * 0.15 + carga * 0.8 + 0.1) * s, -carga * 0.9 * s) * gira(carga * -14, 0, 8 - carga * 10)
	local viento = math.clamp(velocidad / 20, 0, 1)
	for _, h in c.huesos do
		local cf: CFrame
		local pivote = h.pivote
		if pivote then
			local onda = math.sin(ahora * 1.7 + h.fase) * 0.07 + 0.05
			local inclina = math.rad(v("tX"))
			local x = if pivote.Z > 0 then -onda - viento * 0.5 - math.max(0, inclina) else onda + viento * 0.12 + math.max(0, -inclina)
			cf = tronco * girar(pivote, CFrame.Angles(x, 0, math.sin(ahora * 1.3 + h.fase) * 0.04)) * h.base
		else
			cf = (juntas[h.grupo] or tronco) * h.base
		end
		table.insert(partes, h.p)
		table.insert(cfs, cf)
	end
end

-- ===== Armas y poderes en la mano =====
type EnMano = { modelo: Model, firma: string, satelites: { { w: Weld, radio: number, fase: number, centro: CFrame } } }
local enMano: { [Model]: EnMano } = {}

local function chispasEn(p: BasePart, color: Color3, color2: Color3, tam: number, cuanto: number, textura: string?)
	local e = Instance.new("ParticleEmitter")
	e.Texture = textura or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color2, color)
	e.LightEmission = 0.9
	e.Size = NumberSequence.new(tam, 0)
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(0.5, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = cuanto
	e.Parent = p
end

local function armar(personaje: Model, mano: BasePart, clave: string, rework: number): EnMano
	local m = Instance.new("Model")
	m.Name = "EnMano"
	local satelites = {}
	local function pon(tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material, forma: Enum.PartType?): (Part, Weld)
		local p = parte(m, forma or Enum.PartType.Block, tam, color, material)
		p.Anchored = false
		p.Massless = true
		p.CFrame = mano.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = mano, p, cf
		w.Parent = p
		return p, w
	end
	local listo: EnMano = { modelo = m, firma = "", satelites = satelites }
	local agarre = CFrame.new(0, -0.15, 0)

	local objeto = Config.Objetos[clave]
	if objeto then
		if string.sub(clave, 1, 6) == "Pocion" then
			pon(V(1.1, 1.1, 1.1), agarre * CFrame.new(0, 0, -0.7), objeto.color, Enum.Material.Glass, BOLA)
			pon(V(0.42, 0.42, 0.6), agarre * CFrame.new(0, 0, -1.4), rgb(210, 230, 235), Enum.Material.Glass)
			pon(V(0.34, 0.34, 0.3), agarre * CFrame.new(0, 0, -1.8), rgb(120, 82, 50), Enum.Material.Wood)
		else
			pon(V(1.1, 1.1, 0.3), agarre * CFrame.new(0, 0, -0.8) * DIAMANTE, rgb(90, 86, 84), PIEDRA)
			pon(V(0.6, 0.6, 0.42), agarre * CFrame.new(0, 0, -0.8) * DIAMANTE, objeto.color, NEON)
		end
		m.Parent = personaje
		return listo
	end

	local familia, rareza = Botin.leer(clave)
	local f = if familia then Habilidades.Familias[familia] else nil
	if not familia or not f then
		m.Parent = personaje
		return listo
	end
	local r = Botin.Rarezas[rareza]
	local acero, oro, cuero = rgb(74, 70, 78), rgb(206, 156, 70), rgb(70, 46, 34)
	local brillo = if rareza >= 2 then r.color else f.color2
	-- la hoja sale hacia -Z: al levantar el brazo al frente apunta al cielo
	local punta: Part
	if familia == "Espada" then
		pon(V(0.3, 0.3, 1.3), agarre, cuero, Enum.Material.Leather)
		pon(V(0.34, 0.42, 0.42), agarre * CFrame.new(0, 0, 0.75) * gira(45, 0, 0), oro, METAL)
		for _, x in { -45, 45, 90 } do -- guarda en forma de sol
			pon(V(0.24, if x == 90 then 1.9 else 1.15, 0.24), agarre * CFrame.new(0, 0, -0.8) * gira(if x == 90 then 0 else x, 0, 0), oro, METAL)
		end
		pon(V(0.42, 0.5, 0.5), agarre * CFrame.new(0, 0, -0.8) * gira(45, 0, 0), brillo, NEON)
		pon(V(0.16, 0.78, 4.2), agarre * CFrame.new(0, 0, -3.1), acero, METAL)
		pon(V(0.2, 0.18, 4), agarre * CFrame.new(0, 0, -3.1), brillo, NEON)
		pon(V(0.1, 0.94, 3.6), agarre * CFrame.new(0, 0, -3.2), f.color, NEON)
		punta = pon(V(0.14, 0.55, 0.55), agarre * CFrame.new(0, 0, -5.25) * gira(45, 0, 0), f.color, NEON)
		if rework >= 1 then -- púas y filo más largo
			for _, y in { -0.5, 0.5 } do
				pon(V(0.18, 0.5, 0.5), agarre * CFrame.new(0, y, -1.7) * gira(45, 0, 0), oro, METAL)
			end
			pon(V(0.12, 0.5, 1.2), agarre * CFrame.new(0, 0, -5.7), brillo, NEON)
		end
	elseif familia == "Lanza" then
		pon(V(0.28, 0.28, 8), agarre * CFrame.new(0, 0, -0.8), cuero, Enum.Material.Wood)
		for _, z in { 2.4, -1.4, -4.2 } do
			pon(V(0.4, 0.4, 0.3), agarre * CFrame.new(0, 0, z), oro, METAL)
		end
		pon(V(0.34, 0.6, 0.6), agarre * CFrame.new(0, 0, -4.8) * gira(45, 0, 0), brillo, NEON)
		for _, y in { -1, 1 } do -- alas de la punta
			pon(V(0.18, 0.3, 1.5), agarre * CFrame.new(0, y * 0.5, -5) * gira(y * 32, 0, 0), oro, METAL)
			if rework >= 1 then
				pon(V(0.18, 0.26, 1.3), agarre * CFrame.new(0, y * 0.62, -4.3) * gira(y * 42, 0, 0), brillo, NEON)
			end
		end
		pon(V(0.2, 0.7, 1.9), agarre * CFrame.new(0, 0, -5.9), oro, METAL)
		pon(V(0.24, 0.2, 2), agarre * CFrame.new(0, 0, -5.9), f.color, NEON)
		punta = pon(V(0.18, 0.5, 0.5), agarre * CFrame.new(0, 0, -6.9) * gira(45, 0, 0), f.color, NEON)
	elseif familia == "Martillo" then
		pon(V(0.4, 0.4, 5), agarre * CFrame.new(0, 0, -1.6), cuero, Enum.Material.Wood)
		pon(V(0.5, 0.5, 0.4), agarre * CFrame.new(0, 0, 0.9), oro, METAL)
		punta = pon(V(1.9, 3.4, 2), agarre * CFrame.new(0, 0, -4.4), rgb(72, 70, 76), PIEDRA)
		for _, y in { -1, 1 } do
			pon(V(2.1, 0.34, 2.2), agarre * CFrame.new(0, y * 1.55, -4.4), oro, METAL)
			pon(V(2.02, 0.16, 2.12), agarre * CFrame.new(0, y * 1.1, -4.4), brillo, NEON)
		end
		for _, x in { -1, 1 } do -- sol grabado a cada lado
			pon(V(0.16, 1, 1), agarre * CFrame.new(x * 0.98, 0, -4.4), f.color, NEON)
			pon(V(0.18, 1, 1), agarre * CFrame.new(x * 0.98, 0, -4.4) * gira(45, 0, 0), f.color2, NEON)
		end
		if rework >= 1 then
			for _, y in { -1, 1 } do
				pon(V(0.7, 0.9, 0.7), agarre * CFrame.new(0, y * 2.1, -4.4) * gira(0, 45, 0), brillo, NEON)
			end
		end
	else -- poder: su reliquia flota sobre la mano
		local orbe = CFrame.new(0, -1.4, 0)
		local tam = 1 + rework * 0.22
		if familia == "Runas" then
			punta = pon(V(1, 1, 1) * tam, orbe * gira(35, 45, 0), rgb(70, 72, 84), PIEDRA)
			pon(V(1.08, 0.3, 1.08) * tam, orbe * gira(35, 45, 0), f.color, NEON)
			pon(V(0.3, 1.08, 1.08) * tam, orbe * gira(35, 45, 0), f.color, NEON)
		elseif familia == "Maldicion" then
			punta = pon(V(1.1, 1.1, 1.1) * tam, orbe, rgb(214, 206, 170), Enum.Material.SmoothPlastic, BOLA)
			pon(V(0.62, 0.34, 0.5) * tam, orbe * CFrame.new(0, 0.52 * tam, -0.2), rgb(200, 190, 150), Enum.Material.SmoothPlastic)
			for _, x in { -0.24, 0.24 } do
				pon(V(0.36, 0.36, 0.36) * tam, orbe * CFrame.new(x * tam, -0.02, -0.4 * tam), rgb(20, 30, 16), Enum.Material.SmoothPlastic, BOLA)
				pon(V(0.18, 0.18, 0.18) * tam, orbe * CFrame.new(x * tam, -0.02, -0.52 * tam), f.color, NEON, BOLA)
			end
		else
			punta = pon(Vector3.one * 1.1 * tam, orbe, f.color, NEON, BOLA)
			pon(Vector3.one * 1.6 * tam, orbe, f.color2, Enum.Material.ForceField, BOLA)
		end
		local llama = familia == "Fuego" or familia == "Maldicion"
		chispasEn(punta, f.color, f.color2, if llama then 1.1 else 0.7, 16 + rework * 8, if llama then "rbxasset://textures/particles/fire_main.dds" else nil)
		for i = 1, rework * 3 do -- cada rework agrega cristales que giran alrededor
			local _, w = pon(V(0.24, 0.24, 0.24) * (1 + rework * 0.2), orbe, if i % 2 == 0 then f.color else brillo, NEON)
			table.insert(satelites, { w = w, radio = 1.25 + rework * 0.25, fase = i / (rework * 3) * math.pi * 2, centro = orbe })
		end
	end
	if rework >= 2 then -- despierta del todo: llamas del color de la reliquia
		chispasEn(punta, f.color, brillo, 1.5, 26, "rbxasset://textures/particles/fire_main.dds")
	end
	if rareza >= 4 then -- de legendario para arriba, aura del color de la rareza
		chispasEn(punta, r.color, r.color, 0.5 + rareza * 0.09, 4 + rareza * 3, if rareza == 8 then "rbxasset://textures/particles/fire_main.dds" else nil)
	end
	if rareza >= 4 or rework >= 1 then
		luzEn(punta, if rework >= 1 then f.color else r.color, 7 + rareza + rework * 4, 1.5 + rework * 0.5)
	end
	m.Parent = personaje
	return listo
end

-- Aura en los pies cuando la reliquia que llevas está en Rework II.
local function aura(personaje: Model, color: Color3?)
	local raiz = personaje:FindFirstChild("HumanoidRootPart")
	if not raiz then
		return
	end
	local vieja = raiz:FindFirstChild("AuraReliquia")
	if vieja then
		vieja:Destroy()
	end
	if color then
		local a = Instance.new("Attachment")
		a.Name = "AuraReliquia"
		a.Position = Vector3.new(0, -2.6, 0)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Size = NumberSequence.new(1.6, 0)
		e.Transparency = NumberSequence.new(0.5, 1)
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(35, 35)
		e.Rate = 16
		e.Parent = a
		a.Parent = raiz
	end
end

local function revisarMano(j: Player)
	local personaje = j.Character
	local mano = personaje and (personaje:FindFirstChild("RightHand") or personaje:FindFirstChild("Right Arm"))
	if not personaje or not mano or not mano:IsA("BasePart") then
		return
	end
	local modo = j:GetAttribute("Modo")
	local clave: any = nil
	if modo == "arma" then
		clave = j:GetAttribute("Arma")
	elseif modo == "poder" then
		clave = j:GetAttribute("Poder")
	elseif modo == "objeto" then
		clave = j:GetAttribute("EnMano")
	end
	local texto = if type(clave) == "string" then clave else ""
	local familia = Botin.leer(texto)
	local rw = if familia then j:GetAttribute("Rework" .. familia) else 0
	local rework = if type(rw) == "number" then rw else 0
	local firma = texto .. "/" .. rework
	local viejo = enMano[personaje]
	if viejo and viejo.firma == firma and viejo.modelo.Parent == personaje then
		return
	end
	if viejo then
		viejo.modelo:Destroy()
		enMano[personaje] = nil
	end
	if texto ~= "" then
		local nuevo = armar(personaje, mano, texto, rework)
		nuevo.firma = firma
		enMano[personaje] = nuevo
	end
	aura(personaje, if familia and rework >= 2 then Habilidades.Familias[familia].color else nil)
end

function Visuales.iniciar()
	local carpeta = workspace:WaitForChild("Enemigos")
	carpeta.ChildAdded:Connect(agregarEnemigo)
	for _, r in carpeta:GetChildren() do
		agregarEnemigo(r)
	end
	carpeta.ChildRemoved:Connect(function(r)
		local c = cuerpos[r]
		if c then
			cuerpos[r] = nil
			c.modelo:Destroy()
		end
	end)

	local blanco = Color3.new(1, 1, 1)
	local colores: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
	RunService.PreRender:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local ojo, ahora = cam.CFrame.Position, os.clock()
		local partes: { BasePart }, cfs: { CFrame } = {}, {}
		for _, c in cuerpos do
			local lejos = (c.raiz.Position - ojo).Magnitude
			if lejos < 320 then -- lo que casi no se ve no se anima
				Visuales.poseEnemigo(c, ahora, dt, partes, cfs)
			end
			if c.destello > 0 then
				local encendido = ahora < c.destello
				for _, h in c.huesos do
					if encendido and not colores[h.p] then
						colores[h.p] = h.p.Color
						h.p.Color = blanco
					elseif not encendido and colores[h.p] then
						h.p.Color = colores[h.p]
						colores[h.p] = nil
					end
				end
				if not encendido then
					c.destello = 0
				end
			end
		end
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		for _, x in enMano do -- cristales de los reworks girando
			for _, q in x.satelites do
				local ang = ahora * 2.4 + q.fase
				q.w.C0 = q.centro * CFrame.Angles(0.4, ang, 0) * CFrame.new(0, math.sin(ang * 1.7) * 0.25, -q.radio) * CFrame.Angles(ang, ang, 0)
			end
		end
	end)

	task.spawn(function()
		while true do
			for _, j in Players:GetPlayers() do
				revisarMano(j)
			end
			for personaje in enMano do
				if not personaje.Parent then
					enMano[personaje] = nil
				end
			end
			task.wait(0.2)
		end
	end)
end

return Visuales
