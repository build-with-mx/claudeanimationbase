--!strict
-- Cuerpos de los enemigos (se animan y se rompen en cada cliente), lo que cada jugador lleva en la mano
-- o puesto, y las armas escondidas clavadas en su piedra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Mano = require(script.Parent:WaitForChild("Mano"))

local Visuales = {}
local NEON, PIEDRA = Enum.Material.Neon, Enum.Material.Slate

type Hueso = { p: BasePart, base: CFrame, grupo: string, pivote: Vector3?, fase: number, color: Color3? } -- color: el suyo, mientras parpadea en blanco
-- Articulaciones del lado derecho (el izquierdo es el espejo).
type Esqueleto = { hombro: Vector3, codo: Vector3, cadera: Vector3, rodilla: Vector3, mano: Vector3 }
type Pose = { [string]: number } -- grados: hD/hI hombros, cD/cI codos, zD/zI abrir brazos, tX/tY torso, m muñeca; alza en studs
type Cuerpo = {
	raiz: BasePart, tipo: string, modelo: Model, huesos: { Hueso }, esqueleto: Esqueleto, quieto: Pose, cf: CFrame, paso: number,
	barra: Frame?, gesto: string, gestoInicio: number, gestoDur: number, escala: number, destello: number,
	claro: number, -- 0 = sólido; se aclara cuando te tapa la vista
	pausa: number, -- hasta cuándo no vuelve a ponerse blanco por un golpe
	turno: number, atrasado: number, -- los que están lejos se mueven uno de cada 4 cuadros
}
type Pon = (grupo: string, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?) -> Part
local cuerpos: { [Instance]: Cuerpo } = {}
local armados = 0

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
		pon("antebrazo" .. L, V(lado * 2.4, -1.3, -0.14), V(1.1, 0.8, 1.1), clara)
		pon("pierna" .. L, V(lado * 0.85, -1.5, 0), V(1.1, 1.3, 1.2), piedra)
		pon("espinilla" .. L, V(lado * 0.85, -2.6, 0), V(1.25, 1.2, 1.3), clara)
		pon("espinilla" .. L, V(lado * 0.85, -3.2, -0.3), V(1.4, 0.5, 1.8), piedra)
	end
	return h, { hombro = V(2.1, 2.1, 0), codo = V(2.35, 0.6, 0), cadera = V(0.85, -0.9, 0), rodilla = V(0.85, -2, 0), mano = V(2.4, -1.4, 0) }, {}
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

local derrumbar: (Cuerpo, unknown) -> ()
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
	armados += 1
	local c: Cuerpo = {
		raiz = raiz, tipo = tipo, modelo = m, huesos = huesos, esqueleto = esqueleto, quieto = quieto, cf = raiz.CFrame, paso = 0, gesto = "", gestoInicio = 0,
		gestoDur = 1, escala = escala, destello = 0, claro = 0, pausa = 0, turno = armados, atrasado = 0,
		barra = if info.jefe then nil else barraVida(raiz, info.nombre, info.altura / 2 + 1.5),
	}
	-- Las piezas nacen en el centro del mundo (el refugio) y a lo que está lejos no se le mueve: se arma ya en su lugar.
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	Visuales.poseEnemigo(c, os.clock(), 0, partes, cfs)
	for i, p in partes do
		p.CFrame = cfs[i]
	end
	m.Parent = workspace:FindFirstChild("Efectos") or workspace
	cuerpos[raiz] = c
	local vida = info.vida
	raiz:GetAttributeChangedSignal("Vida"):Connect(function()
		local v, max = raiz:GetAttribute("Vida"), raiz:GetAttribute("VidaMax")
		if type(v) == "number" and type(max) == "number" then
			local ahora = os.clock()
			if v < vida and ahora > c.pausa and Dibujo.destellos() then -- entre varios, el jefe no se queda pintado de blanco
				c.destello, c.pausa = ahora + 0.1, ahora + 0.4
			end
			vida = v
			if c.barra then
				c.barra.Size = UDim2.fromScale(math.clamp(v / max, 0, 1), 1)
			end
		end
	end)
	raiz:GetAttributeChangedSignal("Caida"):Connect(function()
		derrumbar(c, raiz:GetAttribute("Caida"))
	end)
end

-- ===== Cómo se rompe un enemigo según lo que lo venció =====
-- Todos son de piedra, hueso o metal encantado: se desarman, no sangran.
type Trozo = { p: BasePart, cf: CFrame, v: Vector3, giro: Vector3, espera: number }
local azar = Dibujo.azar
local function mover(trozos: { Trozo }, f: (Trozo, number) -> CFrame, avance: number)
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for i, t in trozos do
		partes[i], cfs[i] = t.p, f(t, math.max(0, avance - t.espera))
	end
	workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
local function pintar(trozos: { Trozo }, color: Color3, cuanto: number, material: Enum.Material?)
	for _, t in trozos do
		t.p.Color = t.p.Color:Lerp(color, cuanto)
		if material then
			t.p.Material = material
		end
	end
end
-- Vuelan y caen al suelo.
local function balistica(gravedad: number): (Trozo, number) -> CFrame
	return function(t: Trozo, s: number): CFrame
		local pos = t.cf.Position + t.v * s - Vector3.new(0, gravedad * s * s / 2, 0)
		local suelo = math.min(t.p.Size.X, t.p.Size.Y, t.p.Size.Z) / 2
		local quieto = pos.Y < suelo
		if quieto then
			pos = Vector3.new(pos.X, suelo, pos.Z)
		end
		local g = t.giro * math.min(s, if quieto then math.sqrt(math.max(0, 2 * t.cf.Y / gravedad)) + 0.1 else s)
		return CFrame.new(pos) * CFrame.Angles(g.X, g.Y, g.Z) * t.cf.Rotation
	end
end

local ESTILO: { [string]: string } = {
	Espada = "corte", Dragon = "corte", Lanza = "golpe", Martillo = "golpe", Runas = "golpe", Fuego = "ceniza", Hielo = "hielo", Rayo = "rayo",
	Maldicion = "arena", Alba = "luz", Arco = "luz", Sombra = "vacio", Guadana = "vacio", Cosmos = "cosmos",
}
local function romper(c: Cuerpo, familia: string)
	local f = Habilidades.Familias[familia]
	local estilo = ESTILO[familia] or "golpe"
	local raiz, k = c.cf.Position, c.escala
	local centro = raiz
	local pie = Vector3.new(raiz.X, 0.3, raiz.Z)
	local jefe = c.barra == nil
	local trozos: { Trozo } = {}
	for i, h in c.huesos do
		local fuera = h.p.Position - centro
		local dir = if fuera.Magnitude > 0.1 then fuera.Unit else Vector3.new(0, 1, 0)
		trozos[i] = {
			p = h.p, cf = h.p.CFrame, espera = 0,
			v = (dir + azar:NextUnitVector() * 0.6) * azar:NextNumber(7, 15) * math.sqrt(k) + Vector3.new(0, azar:NextNumber(6, 14) * math.sqrt(k), 0),
			giro = azar:NextUnitVector() * azar:NextNumber(3, 9),
		}
		h.p.CastShadow = false
		for _, e in h.p:GetChildren() do -- que las llamas no se queden encendidas
			if e:IsA("ParticleEmitter") or e:IsA("Light") then
				e.Enabled = false
			end
		end
	end
	local dura = if jefe then 2.4 else 1.3
	local mueve = balistica(60)
	if estilo == "corte" then -- la mitad de arriba resbala por el corte
		local normal = Vector3.new(azar:NextNumber(-0.6, 0.6), 1, azar:NextNumber(-0.3, 0.3)).Unit
		local baja = Vector3.new(normal.X, 0, normal.Z)
		baja = if baja.Magnitude > 0.05 then (baja.Unit - normal * baja.Unit:Dot(normal)).Unit else Vector3.new(1, 0, 0)
		local lado = CFrame.lookAt(centro, centro + baja, normal)
		Dibujo.mediaLuna(lado, 5.5 * k, -100, 100, f.color, f.color2, 1.4 * k, 0.4)
		Dibujo.arco(lado, 5.5 * k, 80, 280, 0.8 * k, Color3.new(1, 1, 1), f.color, 0.45)
		Dibujo.sonido("filo", centro, 0.9, 1.2)
		mueve = function(t: Trozo, s: number): CFrame
			local arriba = (t.cf.Position - centro):Dot(normal) > 0
			if arriba then
				local d = 26 * k * s * s / (1 + s)
				return CFrame.new(baja * d + Vector3.new(0, -4 * k * s * s, 0)) * CFrame.new(centro) * CFrame.fromAxisAngle(baja:Cross(normal), -s * 0.7) * CFrame.new(-centro) * t.cf
			end
			return t.cf - Vector3.new(0, s * s * 0.8 * k, 0)
		end
	elseif estilo == "ceniza" then -- se quema de abajo hacia arriba y el viento se lo lleva
		pintar(trozos, Color3.fromRGB(34, 28, 28), 0.85, Enum.Material.Slate)
		Dibujo.particulas(centro, f.color, f.color2, 26, 12 * k, 2 * k, 0.9, Dibujo.LLAMA, -14)
		Dibujo.humareda(centro, Color3.fromRGB(48, 42, 42), 10, 9 * k, 2.4 * k, 1.3, 9)
		Dibujo.sonido("explosion", centro, 1.3, 0.7)
		for _, t in trozos do
			t.espera = math.clamp((t.cf.Y - pie.Y) / (7 * k), 0, 1) * dura * 0.4
		end
		mueve = function(t: Trozo, s: number): CFrame
			return CFrame.new(t.cf.Position + Vector3.new(s * 7 * k, s * 9 * k, math.sin(s * 5 + t.v.X) * k)) * CFrame.Angles(t.giro.X * s, t.giro.Y * s, 0) * t.cf.Rotation
		end
	elseif estilo == "hielo" then -- queda congelado un instante y se hace añicos
		pintar(trozos, Color3.fromRGB(170, 232, 255), 0.8, Enum.Material.Ice)
		Dibujo.sonido("hielo", centro, 1.1)
		Dibujo.picos(pie - Vector3.new(3 * k, 0, 0), Vector3.new(1, 0, 0), 6 * k, f.color, f.color2)
		for _, t in trozos do
			t.espera = 0.35
		end
		task.delay(0.35, function()
			Dibujo.astillas(centro, f.color, f.color2, 14, 9 * k, 0.4)
			Dibujo.particulas(centro, f.color2, f.color, 20, 16 * k, 1.2 * k, 0.6)
			Dibujo.sonido("chasquido", centro, 0.8, 1.6)
		end)
	elseif estilo == "rayo" then -- se sacude lleno de chispas y se desploma
		for i = 0, 4 do
			task.delay(i * 0.07, function()
				local a = azar:NextNumber(0, 6.28)
				local lejos = Vector3.new(math.cos(a), azar:NextNumber(-0.4, 0.8), math.sin(a)) * 5 * k
				Dibujo.rayo(centro + lejos, centro - lejos, f.color, 0.3 * k, 0.16, 1.2 * k)
			end)
		end
		Dibujo.sonido("zumbido", centro, 1, 1.4)
		for _, t in trozos do
			t.espera = 0.35 + azar:NextNumber(0, 0.12)
			t.v *= 0.35
		end
	elseif estilo == "arena" then -- se vuelve arena y se escurre
		pintar(trozos, Color3.fromRGB(214, 184, 118), 0.9, Enum.Material.Sand)
		Dibujo.particulas(centro, Color3.fromRGB(220, 196, 130), Color3.fromRGB(180, 150, 90), 34, 9 * k, 1.6 * k, 1.1, Dibujo.HUMO, 16)
		Dibujo.sonido("raspar", centro, 1.2, 1.6)
		for _, t in trozos do
			t.v *= 0.18
			t.espera = math.clamp(1 - (t.cf.Y - pie.Y) / (7 * k), 0, 1) * 0.35
		end
	elseif estilo == "luz" then -- se vuelve luz y asciende
		pintar(trozos, f.color, 0.85, NEON)
		Dibujo.columna(pie, 2.4 * k, 40, f.color, f.color2, 0.8)
		Dibujo.sonido("angel", centro, 1.3, 0.6)
		mueve = function(t: Trozo, s: number): CFrame
			return CFrame.new(t.cf.Position + Vector3.new(t.v.X * 0.12 * s, s * s * 13 * k + t.v.Y * 0.1 * s, t.v.Z * 0.12 * s)) * CFrame.Angles(0, t.giro.Y * s * 0.4, 0) * t.cf.Rotation
		end
	elseif estilo == "vacio" or estilo == "cosmos" then -- un hoyo se lo traga girando
		local hoyo = if estilo == "vacio" then pie else centro + Vector3.new(0, 1.5 * k, 0)
		local negro = Dibujo.parte(if estilo == "vacio" then CIL else BOLA, if estilo == "vacio" then Vector3.new(0.2, 1, 1) else Vector3.one, CFrame.new(hoyo) * gira(0, 0, 90), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
		Dibujo.animar(negro, 0.25, { Size = if estilo == "vacio" then Vector3.new(0.2, 9 * k, 9 * k) else Vector3.one * 3.4 * k }, Enum.EasingStyle.Back)
		Dibujo.luego(dura * 0.7, negro, 0.2, { Size = Vector3.one * 0.1 })
		for i = 0, 2 do
			Dibujo.anillo(CFrame.new(hoyo) * (if estilo == "vacio" then CFrame.new(0, 0.3 + i * 0.2, 0) else gira(20 * i - 20, 0, 24)), 6.5 * k, (1.5 + i) * k, 0.9 * k, if i == 1 then f.color2:Lerp(f.color, 0.5) else f.color, dura * 0.8)
		end
		Dibujo.sonido("succion", centro, 0.8, 1.3)
		for _, t in trozos do
			t.espera = azar:NextNumber(0, dura * 0.3)
		end
		mueve = function(t: Trozo, s: number): CFrame
			local g = math.clamp(s / (dura * 0.55), 0, 1)
			local d = (t.cf.Position - hoyo) * (1 - g * g)
			return CFrame.new(hoyo) * CFrame.Angles(0, g * g * 7, 0) * CFrame.new(d) * t.cf.Rotation
		end
		if estilo == "cosmos" then
			task.delay(dura * 0.8, Dibujo.estrella, hoyo, 9 * k, f.color, 0.35, 8, 20)
		end
	else
		Dibujo.sonido("rocas", centro, 1, 1.4)
		Dibujo.polvo(pie + Vector3.new(0, 2.6, 0), 14)
	end
	Dibujo.particulas(centro, f.color, f.color2, 14, 14 * k, 1.1 * k, 0.6)
	Dibujo.durante(dura, function(avance)
		mover(trozos, mueve, avance * dura)
	end)
	task.delay(dura * 0.55, function()
		for _, t in trozos do
			if t.p.Transparency < 1 then
				Dibujo.animar(t.p, dura * 0.43, { Transparency = 1, Size = if estilo == "corte" then t.p.Size else t.p.Size * 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	end)
	task.delay(dura + 0.1, c.modelo.Destroy, c.modelo)
end

-- Final de un jefe: la luz se le escapa por las grietas, tiembla y revienta.
local function finalDeJefe(c: Cuerpo, familia: string)
	local suyo = Habilidades.Familias[Config.Enemigos[c.tipo].elemento or "Runas"]
	local k, inicio = c.escala, c.cf
	local centro = inicio.Position
	local pie = Vector3.new(centro.X, 0.4, centro.Z)
	local bases = {}
	for i, h in c.huesos do
		bases[i] = inicio:ToObjectSpace(h.p.CFrame)
	end
	Dibujo.sonido("rugido", centro, 0.6, 1.4)
	Dibujo.sonido("retumbo", centro, 1)
	Cine.oscurecer(centro, suyo.color:Lerp(Color3.new(1, 1, 1), 0.45), 2.2)
	for i = 1, 9 do -- rayos de luz que salen del pecho
		task.delay(i * 0.12, function()
			local dir = azar:NextUnitVector()
			dir = Vector3.new(dir.X, math.abs(dir.Y) * 0.8 + 0.1, dir.Z).Unit
			local a, b = Dibujo.ancla(CFrame.new(centro)), Dibujo.ancla(CFrame.new(centro + dir * 4 * k))
			Dibujo.animar(b, 0.25, { Position = centro + dir * 13 * k })
			Dibujo.animar(Dibujo.viga(a, b, 0, 0, 0.6 * k, 2.6 * k, suyo.color, suyo.color2), 1.4 - i * 0.05, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(a, 1.5)
			Debris:AddItem(b, 1.5)
			Dibujo.chispaX(centro + azar:NextUnitVector() * 3 * k, suyo.color, 2 * k)
			Dibujo.sonido("chasquido", centro, 0.6 + i * 0.05, 1.2)
			Dibujo.sacudir(0.25 + i * 0.05, centro)
		end)
	end
	Dibujo.durante(1.25, function(f)
		local tiembla = f * 0.35 * k
		local base = inicio * CFrame.new(azar:NextNumber(-tiembla, tiembla), -f * f * 1.2 * k, azar:NextNumber(-tiembla, tiembla)) * CFrame.Angles(math.rad(-10 * f), 0, math.rad(azar:NextNumber(-1, 1)))
		local partes, cfs = {}, {}
		for i, h in c.huesos do
			partes[i], cfs[i] = h.p, base * bases[i]
		end
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	task.wait(1.3)
	Cine.impacto(centro, suyo.color)
	romper(c, familia)
	Dibujo.sello(pie, 9 * k, suyo.color, suyo.color2, 1.6, true)
	Dibujo.cupula(centro, 5 * k, suyo.color, suyo.color2, 0.8)
	Dibujo.columna(pie, 3 * k, 90, suyo.color, suyo.color2, 1.3)
	Dibujo.estallido(centro, 6 * k, suyo.color, suyo.color2)
	Dibujo.estrella(centro, 13 * k, suyo.color, 0.6, 8, 12)
	Dibujo.sonido("derrumbe", centro, 0.7, 1.6)
	Dibujo.sonido("explosion", centro, 0.6, 1.4)
	Dibujo.sacudir(1.5, centro)
	for i = 1, 4 do
		Dibujo.aro(pie + Vector3.new(0, 1, 0), if i % 2 == 0 then suyo.color2 else suyo.color, 7 * i * k, 0.8, 1.6)
		task.wait(0.14)
	end
	Dibujo.sonido("victoria", nil, 0.9)
end

function derrumbar(c: Cuerpo, familia: unknown)
	if cuerpos[c.raiz] ~= c then
		return
	end
	cuerpos[c.raiz] = nil
	for _, h in c.huesos do
		h.p.LocalTransparencyModifier = 0 -- su final se ve completo
	end
	local con = if type(familia) == "string" and Habilidades.Familias[familia] then familia else "Espada"
	if (c.raiz.Position - (workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude > 260 then
		c.modelo:Destroy() -- nadie lo ve
	elseif Config.Enemigos[c.tipo].jefe then
		task.spawn(finalDeJefe, c, con)
	else
		romper(c, con)
	end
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

-- ===== Lo que lleva cada jugador: en la mano y puesto =====
type EnMano = { modelo: Model?, firma: string, satelites: { Modelos.Satelite }, tool: Instance? }
type Vestido = { firma: string, puesto: Modelos.Puesto }
local enMano: { [Model]: EnMano } = {}
local vestidos: { [Model]: { [string]: Vestido } } = {}
local yo = Players.LocalPlayer

-- Aura en los pies cuando la reliquia que llevas está despierta del todo.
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
		e.Texture = Dibujo.LLAMA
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

-- El arma de un poder se forma en la mano: crece desde la empuñadura.
local function formar(modelo: Model, mano: BasePart, t: number)
	local piezas: { { p: BasePart, w: Weld, tam: Vector3, c0: CFrame } } = {}
	for _, p in modelo:GetChildren() do
		local w = p:FindFirstChildOfClass("Weld")
		if p:IsA("BasePart") and w and w.Part0 == mano then
			table.insert(piezas, { p = p, w = w, tam = p.Size, c0 = w.C0 })
		end
	end
	Dibujo.durante(t, function(f)
		local k = 0.04 + 0.96 * (1 - (1 - f) ^ 3)
		for _, x in piezas do
			x.p.Size = x.tam * k
			x.w.C0 = x.c0.Rotation + x.c0.Position * k
		end
	end)
end

local function parteDe(personaje: Model, nombre: string, viejo: string): BasePart?
	local p = personaje:FindFirstChild(nombre) or personaje:FindFirstChild(viejo)
	return if p and p:IsA("BasePart") then p else nil
end

local function revisarMano(j: Player, personaje: Model)
	local mano = parteDe(personaje, "RightHand", "Right Arm")
	if not mano then
		return
	end
	local tool = personaje:FindFirstChildOfClass("Tool")
	local tipo, id = Mano.de(personaje)
	local texto = ""
	if j:GetAttribute("Jalando") ~= nil then
		texto = "" -- las dos manos en el arma escondida
	elseif tipo == "objeto" then
		texto = id
	elseif tipo ~= "" then
		local _, familia, rareza = Mano.enUso(j)
		if not familia or rareza == 0 then
			return -- la acaba de sacar otro jugador: su rareza llega enseguida
		end
		texto = Botin.clave(familia, rareza)
	end
	local familia = Botin.leer(texto)
	local despierta = if familia then Config.despertar(j:GetAttribute("Rework" .. familia)) else 0
	local firma = texto .. "/" .. despierta
	local viejo = enMano[personaje]
	if viejo and viejo.firma == firma and (viejo.modelo == nil or viejo.modelo.Parent == personaje) then
		viejo.tool = tool
		return
	end
	if viejo and viejo.modelo then
		viejo.modelo:Destroy()
	end
	local modelo, satelites = Modelos.enMano(mano, texto, despierta, parteDe(personaje, "LeftHand", "Left Arm"))
	if modelo then
		modelo.Parent = personaje
	end
	enMano[personaje] = { modelo = modelo, firma = firma, satelites = satelites, tool = tool }
	local f = if familia then Habilidades.Familias[familia] else nil
	aura(personaje, if f and despierta >= 2 then f.color else nil)
	Animaciones.guardia(personaje, familia, f ~= nil and f.tipo == "poder")
	if f and viejo then -- sacarla: destello y sonido
		Dibujo.estrella(mano.Position, 2.6, f.color, 0.22, 4, 45)
		if f.tipo == "arma" then
			Dibujo.sonido("acero", mano.Position, 1.15, 0.7)
		else
			if modelo then
				formar(modelo, mano, 0.35)
			end
			Dibujo.particulas(mano.Position, f.color, f.color2, 16, 9, 0.8, 0.45)
			Dibujo.succion(mano.Position, 5, f.color, f.color2, 8, 0.25)
			Dibujo.sonido("magia", mano.Position, 1.6, 0.45)
		end
	end
end

-- El equipo tapa los accesorios del mismo lugar para que no se encimen; al quitarlo vuelven.
local TAPA: { [string]: { Enum.AccessoryType } } = {
	cabeza = { Enum.AccessoryType.Hat, Enum.AccessoryType.Hair },
	hombros = { Enum.AccessoryType.Shoulder, Enum.AccessoryType.Neck },
	espalda = { Enum.AccessoryType.Back },
}
local function tapar(personaje: Model, puesto: string, si: boolean)
	for _, a in personaje:GetChildren() do
		if a:IsA("Accessory") and table.find(TAPA[puesto], a.AccessoryType) then
			local p = a:FindFirstChild("Handle")
			if p and p:IsA("BasePart") then
				local antes = p:GetAttribute("AntesDelEquipo")
				if si and antes == nil then
					p:SetAttribute("AntesDelEquipo", p.Transparency)
					p.Transparency = 1
				elseif not si and type(antes) == "number" then
					p.Transparency = antes
					p:SetAttribute("AntesDelEquipo", nil)
				end
			end
		end
	end
end
local function revisarEquipo(j: Player, personaje: Model)
	local suyo = vestidos[personaje]
	if not suyo then
		suyo = {}
		vestidos[personaje] = suyo
	end
	for _, puesto in Config.Puestos do
		local jefe = j:GetAttribute("Puesto_" .. puesto)
		local firma = if type(jefe) == "string" then jefe else ""
		local viejo = suyo[puesto]
		if viejo and viejo.firma ~= firma then
			for _, m in viejo.puesto.modelos do
				m:Destroy()
			end
			suyo[puesto] = nil :: any
			viejo = nil :: any
			tapar(personaje, puesto, false)
		end
		if firma ~= "" then
			if not viejo then
				local nuevo = Modelos.equipo(personaje, puesto, firma)
				if nuevo then
					suyo[puesto] = { firma = firma, puesto = nuevo }
				end
			end
			tapar(personaje, puesto, true) -- los accesorios pueden cargar después
		end
	end
end

-- Mientras alguien jala un arma escondida, todos ven su esfuerzo.
local jalando: { [Model]: boolean } = {}
local function revisarJalon(j: Player, personaje: Model)
	local si = j:GetAttribute("Jalando") ~= nil
	if si and not jalando[personaje] then
		jalando[personaje] = true
		Animaciones.repetir(personaje, "Jalar")
	elseif not si and jalando[personaje] then
		jalando[personaje] = nil
		Animaciones.soltar(personaje)
	end
end

-- ===== Armas clavadas en su piedra ===== : cada quien ve sólo las que aún no saca.
type Clavada = { base: BasePart, modelo: Model, lugar: CFrame, colores: { [BasePart]: Color3 } }
local clavadas: { [string]: Clavada } = {}
local AGARRE = 3.15 -- altura de la empuñadura sobre la piedra
local mias: { [string]: number }? = nil -- reliquias que ya tengo (llega del servidor)
local piedras: { BasePart } = {} -- se buscan una vez: el mapa no cambia
function Visuales.inventario(reliquias: { [string]: number })
	mias = reliquias
end
local function revisarPiedras()
	local mapa = workspace:FindFirstChild("Mapa")
	local tengo = mias
	if not mapa or not tengo then
		return
	end
	if #piedras < #Config.OrdenEscondidas then
		table.clear(piedras)
		for _, x in mapa:GetChildren() do
			if x:IsA("BasePart") and x:GetAttribute("Escondida") then
				table.insert(piedras, x)
			end
		end
	end
	for _, piedra in piedras do
		local id = piedra:GetAttribute("Escondida")
		local info = if type(id) == "string" then Config.Escondidas[id] else nil
		if info and type(id) == "string" then
			local mia = tengo[id] ~= nil
			local c = clavadas[id]
			if mia and c then
				c.base:Destroy()
				c.modelo:Destroy()
				clavadas[id] = nil :: any
			elseif not mia and not c then
				local lugar = piedra.CFrame * CFrame.new(0, piedra.Size.Y / 2 + AGARRE, 0) * gira(0, 90, 0) * gira(-90, 0, 0)
				local base = Dibujo.parte(Enum.PartType.Block, Vector3.one * 0.2, lugar, Color3.new(1, 1, 1), NEON, 1)
				local m = Modelos.reliquia(base, CFrame.new(), id, info.rareza, 0)
				m.Parent = base
				local colores = {}
				for _, p in m:GetChildren() do
					if p:IsA("BasePart") then
						colores[p] = p.Color
					end
				end
				clavadas[id] = { base = base, modelo = m, lugar = lugar, colores = colores }
			end
			local prompt = piedra:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not mia and yo:GetAttribute("Jalando") == nil
			end
		end
	end
end
-- `f` de 0 a 1: el arma tiembla, sube un poco y se va poniendo blanca.
function Visuales.jalarPiedra(id: string, f: number)
	local c = clavadas[id]
	if c then
		local t = f * 0.09
		c.base.CFrame = CFrame.new(0, f * 0.7, 0) * c.lugar * CFrame.Angles(azar:NextNumber(-t, t), azar:NextNumber(-t, t), 0)
		for p, color in c.colores do
			p.Color = color:Lerp(Color3.new(1, 1, 1), f)
			if f > 0.55 then
				p.Material = NEON
			end
		end
	end
end
-- Dónde está la empuñadura (para la cámara y las chispas).
function Visuales.agarre(piedra: BasePart): Vector3
	return piedra.Position + Vector3.new(0, piedra.Size.Y / 2 + AGARRE, 0)
end
-- Se vuelve a armar en la siguiente revisión si todavía no es tuya.
function Visuales.quitarPiedra(id: string)
	local c = clavadas[id]
	if c then
		c.base:Destroy()
		c.modelo:Destroy()
		clavadas[id] = nil :: any
	end
end

-- Un jefe mide como cuatro personas y la cámara lo atraviesa. ¿Está entre tu cámara y tu personaje?
local function teTapa(c: Cuerpo, ojo: Vector3, tu: Vector3): boolean
	local info, centro = Config.Enemigos[c.tipo], c.cf.Position
	local hacia, rel = Vector3.new(tu.X - ojo.X, 0, tu.Z - ojo.Z), Vector3.new(centro.X - ojo.X, 0, centro.Z - ojo.Z)
	local largo = hacia.Magnitude
	if largo < 2 then
		return false -- primera persona
	end
	local avance = rel:Dot(hacia / largo)
	if avance > largo + info.radio * 0.4 then
		return false -- lo tienes enfrente, más allá de ti
	end
	local t = math.clamp(avance, 0, largo)
	local alto = ojo.Y + (tu.Y - ojo.Y) * t / largo
	return (rel - hacia / largo * t).Magnitude < info.radio and alto < centro.Y + info.altura / 2 + 1
end
local function aclarar(c: Cuerpo, si: boolean, dt: number)
	local meta = if si then 0.8 else 0
	if c.claro == meta then
		return
	end
	c.claro += (meta - c.claro) * (1 - math.exp(-14 * dt))
	if math.abs(meta - c.claro) < 0.02 then
		c.claro = meta
	end
	for _, h in c.huesos do
		h.p.LocalTransparencyModifier = c.claro
	end
end

function Visuales.iniciar()
	local carpeta = workspace:WaitForChild("Enemigos")
	carpeta.ChildAdded:Connect(agregarEnemigo)
	for _, r in carpeta:GetChildren() do
		agregarEnemigo(r)
	end
	carpeta.ChildRemoved:Connect(function(r) -- se fue sin caer (el jefe se retira)
		local c = cuerpos[r]
		if c then
			cuerpos[r] = nil
			c.modelo:Destroy()
		end
	end)

	local blanco = Color3.new(1, 1, 1)
	local cuadro = 0
	RunService.PreRender:Connect(function(dt)
		cuadro += 1
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local ojo, ahora = cam.CFrame.Position, os.clock()
		local miRaiz = yo.Character and yo.Character:FindFirstChild("HumanoidRootPart")
		local tu = if miRaiz and miRaiz:IsA("BasePart") then miRaiz.Position else nil
		local partes: { BasePart }, cfs: { CFrame } = {}, {}
		for _, c in cuerpos do
			local lejos = (c.raiz.Position - ojo).Magnitude
			c.atrasado += dt
			if lejos < 320 and (lejos < 150 or (cuadro + c.turno) % 4 == 0) then -- lo que casi no se ve no se anima
				Visuales.poseEnemigo(c, ahora, c.atrasado, partes, cfs)
				c.atrasado = 0
				aclarar(c, tu ~= nil and teTapa(c, ojo, tu), dt)
			end
			if c.destello > 0 then
				local encendido = ahora < c.destello
				for _, h in c.huesos do
					local suyo = h.color
					if encendido and not suyo then
						h.color = h.p.Color
						h.p.Color = blanco
					elseif not encendido and suyo then
						h.p.Color = suyo
						h.color = nil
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
		for _, j in Players:GetPlayers() do -- en cuanto alguien saca otra cosa de la barra, se ve
			local personaje = j.Character
			local x = if personaje then enMano[personaje] else nil
			if personaje and x and x.tool ~= personaje:FindFirstChildOfClass("Tool") then
				revisarMano(j, personaje)
			end
		end
		for _, x in enMano do -- cristales de los reworks girando
			for _, q in x.satelites do
				local ang = ahora * 2.4 + q.fase
				q.w.C0 = q.centro * CFrame.Angles(0.4, ang, 0) * CFrame.new(0, math.sin(ang * 1.7) * 0.25, -q.radio) * CFrame.Angles(ang, ang, 0)
			end
		end
		for personaje, suyo in vestidos do -- la tela de las capas
			local v = suyo.espalda
			local capa = v and v.puesto.capa
			local raiz = personaje:FindFirstChild("HumanoidRootPart")
			if capa and raiz and raiz:IsA("BasePart") and (raiz.Position - ojo).Magnitude < 120 then
				local vel = raiz.AssemblyLinearVelocity
				Modelos.mecer(capa, ahora, math.clamp(Vector3.new(vel.X, vel.Y * 0.4, vel.Z).Magnitude / 45, 0, 1))
			end
		end
	end)

	task.spawn(function()
		while true do
			for _, j in Players:GetPlayers() do
				local personaje = j.Character
				if personaje and personaje.Parent then
					revisarMano(j, personaje)
					revisarEquipo(j, personaje)
					revisarJalon(j, personaje)
				end
			end
			for _, tabla in { enMano, vestidos, jalando } :: { { [Model]: any } } do
				for personaje in tabla do
					if not personaje.Parent then
						tabla[personaje] = nil
					end
				end
			end
			revisarPiedras()
			task.wait(0.2)
		end
	end)
end

return Visuales
