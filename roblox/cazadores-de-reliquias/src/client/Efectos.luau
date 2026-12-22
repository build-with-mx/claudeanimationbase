--!strict
-- Efectos visuales (VFX) y sonidos (SFX). Todo se dibuja en cada cliente; nada de esto decide daño.
-- Sonidos: subidos por las cuentas oficiales de Roblox y APM, públicos para cualquier juego.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Habilidades = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Habilidades"))
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Botin = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Botin"))

local Efectos = {}
local azar = Random.new()
local carpeta = Instance.new("Folder")
carpeta.Name = "Efectos"
carpeta.Parent = workspace

local BLANCO = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local ARRIBA = Vector3.new(0, 1, 0)

-- ===== Sonido =====
local SONIDOS: { [string]: { id: number, vol: number } } = {
	tajo = { id = 12222216, vol = 0.5 }, golpe = { id = 12222046, vol = 0.5 }, muerte = { id = 12222152, vol = 0.6 },
	boton = { id = 12221967, vol = 0.5 }, victoria = { id = 12222253, vol = 0.7 }, chasquido = { id = 12222140, vol = 0.5 },
	choque = { id = 12221984, vol = 0.6 }, resorte = { id = 12222124, vol = 0.4 }, recoger = { id = 17208319162, vol = 0.6 },
	soplo = { id = 12222200, vol = 0.5 }, rugido = { id = 9120031442, vol = 0.8 }, explosion = { id = 3149249837, vol = 0.6 },
}
function Efectos.sonido(nombre: string, donde: Vector3?, tono: number?, volumen: number?)
	local info = SONIDOS[nombre]
	if not info then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. info.id
	s.Volume = info.vol * (volumen or 1)
	s.PlaybackSpeed = (tono or 1) * azar:NextNumber(0.94, 1.06)
	if donde then
		local a = Instance.new("Attachment")
		a.WorldPosition = donde
		a.Parent = workspace.Terrain
		s.RollOffMaxDistance = 170
		s.RollOffMinDistance = 14
		s.Parent = a
		Debris:AddItem(a, 5)
	else
		s.Parent = SoundService
		Debris:AddItem(s, 5)
	end
	s:Play()
end

-- ===== Piezas básicas =====
local function parte(forma: Enum.PartType, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, transp: number?): Part
	local p = Instance.new("Part")
	p.Shape = forma
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = material or NEON
	p.Transparency = transp or 0
	p.Parent = carpeta
	return p
end
local BLOQUE, BOLA, CILINDRO = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local function animar(p: Instance, t: number, meta: { [string]: any }, estilo: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(p, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), meta):Play()
end
local function desvanecer(p: BasePart, t: number, meta: { [string]: any }?)
	local m = meta or {}
	m.Transparency = 1
	animar(p, t, m)
	Debris:AddItem(p, t + 0.05)
end

local function desvanecerLuego(p: BasePart, t: number)
	desvanecer(p, t)
end

local function particulas(pos: Vector3, color: Color3, color2: Color3, cuantas: number, rapidez: number, tam: number, vida: number, textura: string?, gravedad: number?)
	local p = parte(BOLA, Vector3.one, CFrame.new(pos), color, NEON, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = textura or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color2, color)
	e.LightEmission = if textura then 0.35 else 0.9
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tam), NumberSequenceKeypoint.new(1, if textura then tam * 2 else 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(vida * 0.6, vida)
	e.Speed = NumberRange.new(rapidez * 0.4, rapidez)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.Drag = 3
	e.Acceleration = Vector3.new(0, -(gravedad or 0), 0)
	e.Enabled = false
	e.Parent = p
	e:Emit(cuantas)
	Debris:AddItem(p, vida + 0.2)
end
Efectos.particulas = particulas
local HUMO = "rbxasset://textures/particles/smoke_main.dds"

local function destello(pos: Vector3, color: Color3, rango: number, t: number)
	local p = parte(BOLA, Vector3.one, CFrame.new(pos), color, NEON, 1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = 6
	l.Parent = p
	animar(l, t, { Brightness = 0 })
	Debris:AddItem(p, t + 0.1)
end

local function onda(pos: Vector3, color: Color3, radio: number, t: number, transp: number?)
	local cf = CFrame.new(pos.X, math.max(pos.Y - 2.6, 0.25), pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	local p = parte(CILINDRO, Vector3.new(0.3, 2, 2), cf, color, NEON, transp or 0.35)
	desvanecer(p, t, { Size = Vector3.new(0.1, radio * 2, radio * 2) })
end

-- Aro de verdad (hueco): segmentos que se alejan del centro.
local function aro(pos: Vector3, color: Color3, radio: number, t: number, alto: number)
	local n = 16
	for i = 1, n do
		local a = i / n * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = parte(BLOQUE, Vector3.new(1.2, alto, 0.6), CFrame.lookAt(pos + dir * 2, pos + dir * 3), color, NEON, 0.1)
		local fin = pos + dir * radio
		desvanecer(p, t, { CFrame = CFrame.lookAt(fin, fin + dir), Size = Vector3.new(radio * 0.42, alto * 0.3, 0.3) })
	end
end

-- Media luna de un tajo.
local function mediaLuna(base: CFrame, radio: number, desde: number, hasta: number, color: Color3, color2: Color3, grosor: number, t: number)
	local n = math.clamp(math.ceil(math.abs(hasta - desde) / 11), 11, 30) -- más tramos en los giros completos
	for i = 0, n - 1 do
		local f = i / (n - 1)
		local a = math.rad(desde + (hasta - desde) * f)
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radio)
		local ancho = math.sin(f * math.pi) * grosor + 0.15
		local p = parte(BLOQUE, Vector3.new(radio * math.rad(math.abs(hasta - desde)) / n * 1.25, 0.14, ancho), cf, color:Lerp(color2, f), NEON, 0.05)
		task.delay(f * 0.06, function()
			desvanecer(p, t, { Size = Vector3.new(p.Size.X, 0.02, ancho * 0.2), CFrame = cf * CFrame.new(0, 0, -1.6) })
		end)
	end
end

local function rayo(desde: Vector3, hasta: Vector3, color: Color3, grosor: number, t: number)
	local tramos = math.clamp(math.floor((hasta - desde).Magnitude / 5), 3, 12)
	local antes = desde
	for i = 1, tramos do
		local sig = desde:Lerp(hasta, i / tramos)
		if i < tramos then
			sig += Vector3.new(azar:NextNumber(-2.4, 2.4), azar:NextNumber(-1, 1), azar:NextNumber(-2.4, 2.4))
		end
		local largo = (sig - antes).Magnitude
		if largo > 0.05 then
			local cf = CFrame.lookAt(antes:Lerp(sig, 0.5), sig)
			desvanecer(parte(BLOQUE, Vector3.new(grosor, grosor, largo), cf, BLANCO), t * 0.7)
			desvanecer(parte(BLOQUE, Vector3.new(grosor * 2.4, grosor * 2.4, largo), cf, color, NEON, 0.55), t)
			if i % 3 == 1 then -- sellos dorados en los nudos de la cadena
				desvanecer(parte(BLOQUE, Vector3.one * grosor * 2.6, CFrame.new(antes) * CFrame.Angles(0.7, 0.6, 0.7), Color3.fromRGB(255, 214, 120), NEON, 0.05), t)
			end
		end
		antes = sig
	end
end

local function escombros(pos: Vector3, color: Color3, cuantos: number, radio: number)
	for _ = 1, cuantos do
		local a = azar:NextNumber() * math.pi * 2
		local d = azar:NextNumber(radio * 0.4, radio)
		local s = azar:NextNumber(0.8, 2.4)
		local suelo = Vector3.new(pos.X, 0, pos.Z) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local giro = CFrame.Angles(azar:NextNumber(0, 3), azar:NextNumber(0, 3), azar:NextNumber(0, 3))
		local p = parte(BLOQUE, Vector3.new(s, s, s), CFrame.new(suelo - ARRIBA * s) * giro, color, Enum.Material.Slate)
		animar(p, 0.16, { CFrame = CFrame.new(suelo + ARRIBA * azar:NextNumber(0.4, 3)) * giro }, Enum.EasingStyle.Back)
		task.delay(0.75, function()
			animar(p, 0.4, { CFrame = CFrame.new(suelo - ARRIBA * 3) * giro })
			Debris:AddItem(p, 0.45)
		end)
	end
end

local function picos(desde: Vector3, dir: Vector3, largo: number, color: Color3, color2: Color3)
	local lado = Vector3.new(-dir.Z, 0, dir.X)
	for i = 1, 11 do
		task.delay(i * 0.022, function()
			local s = azar:NextNumber(5, 10)
			local base = Vector3.new(desde.X, 0, desde.Z) + dir * (largo * i / 11) + lado * azar:NextNumber(-3, 3)
			local giro = CFrame.Angles(azar:NextNumber(-0.35, 0.35), azar:NextNumber(0, 3), azar:NextNumber(-0.35, 0.35))
			local p = parte(BLOQUE, Vector3.new(1.8, s, 1.8), CFrame.new(base - ARRIBA * s) * giro, color:Lerp(color2, azar:NextNumber()), Enum.Material.Glass, 0.15)
			animar(p, 0.1, { CFrame = CFrame.new(base + ARRIBA * s * 0.35) * giro }, Enum.EasingStyle.Back)
			task.delay(0.9, function()
				desvanecer(p, 0.35)
			end)
		end)
	end
end

-- Algo que cae del cielo y revienta.
local function caida(punto: Vector3, color: Color3, tam: number, t: number, forma: Enum.PartType, material: Enum.Material, conFuego: boolean)
	local p = parte(forma, Vector3.new(tam, tam, tam), CFrame.new(punto + Vector3.new(14, 70, 10)), color, material)
	if conFuego then
		local f = Instance.new("Fire")
		f.Size = tam * 1.6
		f.Heat = 20
		f.Parent = p
	end
	animar(p, t, { CFrame = CFrame.new(punto + ARRIBA * tam * 0.2) * CFrame.Angles(3, 2, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, t + 0.02)
end

local function estela(desde: Vector3, dir: Vector3, largo: number, color: Color3, color2: Color3, ancho: number)
	local cf = CFrame.lookAt(desde + dir * largo / 2, desde + dir * largo)
	desvanecer(parte(BLOQUE, Vector3.new(ancho, 0.3, largo), cf, color, NEON, 0.25), 0.35, { Size = Vector3.new(0.1, 0.1, largo) })
	desvanecer(parte(BLOQUE, Vector3.new(ancho * 0.3, ancho * 0.8, largo), cf, color2, NEON, 0.1), 0.25, { Size = Vector3.new(0.1, 0.1, largo) })
	for i = 1, 4 do
		particulas(desde + dir * (largo * i / 4), color, color2, 8, 10, 0.8, 0.5)
	end
end

local LLAMA = "rbxasset://textures/particles/fire_main.dds"
local OSCURO = Color3.fromRGB(38, 30, 46)

-- Astillas de luz que salen disparadas desde un punto.
local function astillas(pos: Vector3, color: Color3, color2: Color3, cuantas: number, radio: number, t: number, haciaArriba: boolean?)
	for i = 1, cuantas do
		local dir = azar:NextUnitVector()
		if haciaArriba then
			dir = Vector3.new(dir.X, math.abs(dir.Y) + 0.25, dir.Z).Unit
		end
		local largo = radio * azar:NextNumber(0.35, 0.8)
		local inicio, fin = pos + dir * largo * 0.4, pos + dir * radio * azar:NextNumber(0.8, 1.2)
		desvanecer(parte(BLOQUE, Vector3.new(0.4, 0.4, largo), CFrame.lookAt(inicio, inicio + dir), if i % 3 == 0 then color2 else color), t, { CFrame = CFrame.lookAt(fin, fin + dir), Size = Vector3.new(0.05, 0.05, largo * 0.6) })
	end
end

-- Chispa en X, como el choque de dos espadas.
local function chispaX(pos: Vector3, color: Color3, tam: number)
	local cam = workspace.CurrentCamera
	local base = if cam then CFrame.lookAt(pos, cam.CFrame.Position) else CFrame.new(pos)
	for _, giro in { 45, -45 } do
		local cf = base * CFrame.Angles(0, 0, math.rad(giro + azar:NextNumber(-12, 12)))
		desvanecer(parte(BLOQUE, Vector3.new(tam, 0.35, 0.2), cf, color), 0.2, { Size = Vector3.new(tam * 2.2, 0.04, 0.05) })
		desvanecer(parte(BLOQUE, Vector3.new(tam * 0.6, 0.22, 0.25), cf, BLANCO), 0.14, { Size = Vector3.new(tam * 1.3, 0.03, 0.05) })
	end
	astillas(pos, color, BLANCO, 7, tam * 0.9, 0.25)
end

-- Grietas de luz en el suelo.
local function grietas(pos: Vector3, radio: number, color: Color3, cuantas: number)
	for i = 1, cuantas do
		local ang = (i + azar:NextNumber(-0.3, 0.3)) / cuantas * math.pi * 2
		local desde = Vector3.new(pos.X, 0.7, pos.Z)
		for _ = 1, 3 do
			local largo = radio / 3 * azar:NextNumber(0.8, 1.15)
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local p = parte(BLOQUE, Vector3.new(0.7, 0.15, largo), CFrame.lookAt(desde + dir * largo / 2, desde + dir * largo), color, NEON, 0)
			task.delay(0.35, desvanecerLuego, p, 0.7)
			desde += dir * largo
			ang += azar:NextNumber(-0.6, 0.6)
		end
	end
end

-- Sello rúnico en el suelo: aros, rayos y un diamante que se eleva con haces de luz.
local function sello(pos: Vector3, radio: number, color: Color3, color2: Color3, t: number, haces: boolean)
	local suelo = Vector3.new(pos.X, 0.75, pos.Z)
	local plano = CFrame.new(suelo) * CFrame.Angles(0, 0, math.rad(90))
	local piezas: { BasePart } = {}
	for i, q in { 1, 0.66, 0.3 } do -- aros hechos de tramos
		local n = if i == 1 then 20 else 12
		for k = 1, n do
			local a = k / n * math.pi * 2
			local cf = CFrame.new(suelo) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radio * q)
			local p = parte(BLOQUE, Vector3.new(radio * q * 6.4 / n, 0.15, 0.45), cf, if i == 2 then color2 else color, NEON, 0.05)
			animar(p, t, { CFrame = CFrame.new(suelo) * CFrame.Angles(0, a + (if i == 2 then -1.6 else 1.2), 0) * CFrame.new(0, 0, -radio * q) }, Enum.EasingStyle.Linear)
			table.insert(piezas, p)
		end
	end
	for k = 0, 3 do
		local p = parte(BLOQUE, Vector3.new(0.35, 0.12, radio * 1.9), CFrame.new(suelo) * CFrame.Angles(0, k * math.pi / 4, 0), color, NEON, 0.35)
		table.insert(piezas, p)
	end
	local fondo = parte(CILINDRO, Vector3.new(0.1, radio * 2, radio * 2), plano - ARRIBA * 0.1, color, NEON, 0.85)
	table.insert(piezas, fondo)
	if haces then
		for k = 1, 10 do
			local a, d = k / 10 * math.pi * 2, radio * azar:NextNumber(0.4, 0.95)
			local base = suelo + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			local alto = azar:NextNumber(8, 18)
			local p = parte(BLOQUE, Vector3.new(0.3, 0.5, 0.3), CFrame.new(base), color2, NEON, 0.1)
			animar(p, t * 0.6, { Size = Vector3.new(0.3, alto, 0.3), CFrame = CFrame.new(base + ARRIBA * alto / 2) })
			table.insert(piezas, p)
		end
		for _, k in { 1, 0.6 } do
			local p = parte(BLOQUE, Vector3.one * 2.4 * k, CFrame.new(suelo + ARRIBA * 2) * CFrame.Angles(math.rad(45), 0, math.rad(45)), if k == 1 then color else BLANCO)
			animar(p, t, { CFrame = CFrame.new(suelo + ARRIBA * 9) * CFrame.Angles(math.rad(45), 3, math.rad(45)) })
			table.insert(piezas, p)
		end
	end
	task.delay(t, function()
		for _, p in piezas do
			desvanecer(p, 0.3)
		end
	end)
end

-- Humo oscuro y piedras volando con luz por debajo.
local function estallido(pos: Vector3, radio: number, color: Color3, color2: Color3)
	astillas(pos, color, color2, 14, radio * 1.3, 0.4, true)
	particulas(pos, OSCURO, OSCURO, 12, radio * 2, radio * 0.35, 1, HUMO, -6)
	particulas(pos, color, color2, 16, radio * 2.4, radio * 0.22, 0.6, LLAMA)
	for _ = 1, 8 do
		local dir = azar:NextUnitVector()
		dir = Vector3.new(dir.X, math.abs(dir.Y) + 0.4, dir.Z).Unit
		local tam = azar:NextNumber(0.8, 1.9)
		local p = parte(BLOQUE, Vector3.new(tam, tam * 1.5, tam), CFrame.new(pos) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 0), OSCURO, Enum.Material.Slate)
		desvanecer(p, 0.7, { CFrame = CFrame.new(pos + dir * radio * azar:NextNumber(0.9, 1.4)) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 2) })
	end
end

-- Calavera hecha de piezas (para la Maldición). El frente es -Z.
local function piezasCalavera(tam: number, color: Color3): { { p: BasePart, cf: CFrame } }
	local claro = Color3.fromRGB(226, 226, 205)
	local lista = {}
	local function agrega(forma: Enum.PartType, t: Vector3, cf: CFrame, c: Color3, material: Enum.Material)
		table.insert(lista, { p = parte(forma, t * tam, CFrame.new(), c, material), cf = CFrame.new(cf.Position * tam) * cf.Rotation })
	end
	local LISO = Enum.Material.SmoothPlastic
	agrega(BLOQUE, Vector3.new(0.6, 0.36, 0.6), CFrame.new(0, -0.5, -0.12), claro, LISO)
	for _, x in { -0.22, 0.22 } do
		agrega(BOLA, Vector3.one * 0.34, CFrame.new(x, 0.02, -0.38), Color3.fromRGB(18, 22, 14), LISO)
		agrega(BOLA, Vector3.one * 0.17, CFrame.new(x, 0.02, -0.52), color, NEON)
	end
	agrega(BLOQUE, Vector3.new(0.12, 0.16, 0.08), CFrame.new(0, -0.2, -0.48), Color3.fromRGB(18, 22, 14), LISO)
	return lista
end

function Efectos.aviso(pos: Vector3, radio: number, t: number, color: Color3?)
	local c = color or Color3.fromRGB(255, 50, 40)
	local cf = CFrame.new(pos.X, 0.3, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	local fondo = parte(CILINDRO, Vector3.new(0.15, radio * 2, radio * 2), cf, c, NEON, 0.75)
	local crece = parte(CILINDRO, Vector3.new(0.2, 1, 1), cf, c, NEON, 0.5)
	animar(crece, t, { Size = Vector3.new(0.2, radio * 2, radio * 2) }, Enum.EasingStyle.Linear)
	Debris:AddItem(fondo, t)
	Debris:AddItem(crece, t)
end

function Efectos.avisoLinea(pos: Vector3, dir: Vector3, largo: number, ancho: number, t: number)
	local suelo = Vector3.new(pos.X, 0.3, pos.Z)
	local cf = CFrame.lookAt(suelo + dir * largo / 2, suelo + dir * largo)
	local p = parte(BLOQUE, Vector3.new(ancho, 0.15, largo), cf, Color3.fromRGB(255, 50, 40), NEON, 0.8)
	animar(p, t, { Transparency = 0.45 })
	Debris:AddItem(p, t)
end

-- ===== Temblor de cámara =====
local temblor = 0
function Efectos.sacudir(fuerza: number, donde: Vector3?)
	local cam = workspace.CurrentCamera
	if donde and cam then
		fuerza *= math.clamp(1 - (cam.CFrame.Position - donde).Magnitude / 130, 0, 1)
	end
	temblor = math.min(1.6, math.max(temblor, fuerza))
end

-- ===== Explosión según el elemento =====
function Efectos.explosion(familia: string?, pos: Vector3, radio: number, grande: boolean)
	local f = if familia then Habilidades.Familias[familia] else nil
	local c1 = if f then f.color else BLANCO
	local c2 = if f then f.color2 else BLANCO
	destello(pos, c1, radio * 3 + 8, 0.35)
	particulas(pos, c1, c2, if grande then 45 else 14, radio * 4, if grande then 1.6 else 0.8, 0.7)
	if not grande then
		desvanecer(parte(BOLA, Vector3.one, CFrame.new(pos), c1, NEON, 0.2), 0.2, { Size = Vector3.one * radio * 1.2 })
		return
	end
	onda(pos, c1, radio * 1.15, 0.45)
	estallido(pos, radio, c1, c2)
	desvanecer(parte(BOLA, Vector3.one * 2, CFrame.new(pos), c2, NEON, 0.1), 0.3, { Size = Vector3.one * radio * 1.7 })
	desvanecer(parte(BOLA, Vector3.one * 2, CFrame.new(pos), c1, NEON, 0.5), 0.45, { Size = Vector3.one * radio * 2.1 })
	if familia == "Fuego" then
		particulas(pos, Color3.fromRGB(60, 50, 50), c1, 14, radio * 2, radio * 0.45, 1.1, HUMO, -8)
		Efectos.sonido("explosion", pos, 1.3)
	elseif familia == "Hielo" then
		picos(pos, Vector3.new(1, 0, 0), radio * 0.6, c1, c2)
		Efectos.sonido("chasquido", pos, 0.7)
	elseif familia == "Rayo" then
		for _ = 1, 4 do
			local a = azar:NextNumber() * math.pi * 2
			rayo(pos, pos + Vector3.new(math.cos(a) * radio, 1, math.sin(a) * radio), c1, 0.3, 0.3)
		end
		Efectos.sonido("choque", pos, 1.7)
	elseif familia == "Runas" then
		grietas(pos, radio, c1, 7)
		escombros(pos, Color3.fromRGB(70, 72, 84), 10, radio)
		Efectos.sonido("explosion", pos, 0.9)
	elseif familia == "Maldicion" then
		particulas(pos, c1, c2, 20, radio * 2, radio * 0.35, 0.9, LLAMA, -10)
		Efectos.sonido("rugido", pos, 1.8, 0.4)
	elseif familia == "Martillo" then
		grietas(pos, radio * 1.1, c1, 7)
		escombros(pos, Color3.fromRGB(80, 72, 70), 12, radio)
		Efectos.sonido("explosion", pos, 0.8)
	else
		Efectos.sonido("choque", pos, 0.6)
	end
	Efectos.sacudir(0.5, pos)
end

function Efectos.grieta(familia: string?, pos: Vector3, dir: Vector3, largo: number, ancho: number)
	local f = if familia then Habilidades.Familias[familia] else nil
	local c1 = if f then f.color else BLANCO
	local c2 = if f then f.color2 else BLANCO
	local suelo = Vector3.new(pos.X, 0.7, pos.Z)
	desvanecer(parte(BLOQUE, Vector3.new(ancho * 0.7, 0.3, largo), CFrame.lookAt(suelo + dir * largo / 2, suelo + dir * largo), c1, NEON, 0.1), 0.6, { Size = Vector3.new(0.3, 0.1, largo) })
	for i = 1, 5 do
		local p = suelo + dir * (largo * i / 5.5)
		if familia == "Maldicion" then -- vendas que salen del suelo
			local cf = CFrame.lookAt(p + ARRIBA * 4, p + ARRIBA * 4 + dir) * CFrame.Angles(0, 0, azar:NextNumber(-0.7, 0.7))
			desvanecer(parte(BLOQUE, Vector3.new(0.9, 9, 0.2), cf, Color3.fromRGB(206, 190, 150), Enum.Material.Fabric), 0.7, { Size = Vector3.new(0.5, 3, 0.2) })
		else
			estallido(p, ancho * 0.55, c1, c2)
		end
		particulas(p + ARRIBA, c1, c2, 7, 14, 2.2, 0.6, LLAMA)
	end
	Efectos.sonido("explosion", pos + dir * largo / 2, 1.2, 0.7)
	Efectos.sacudir(0.5, pos + dir * largo / 2)
end

-- ===== Un efecto propio para cada habilidad =====
type Datos = { pos: Vector3, dir: Vector3, punto: Vector3, largo: number, color: Color3, color2: Color3, radio: number, alcance: number, quien: Model? }

-- Repite mientras duran los golpes de la habilidad, siguiendo al personaje si hace falta.
local function centroDe(d: Datos): Vector3
	local q = d.quien
	local r = q and q:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r.Position else d.pos
end
local function mirando(d: Datos, inclinado: number): CFrame
	local c = centroDe(d)
	return CFrame.lookAt(c, c + d.dir) * CFrame.Angles(0, 0, math.rad(inclinado))
end

local lados: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local VFX: { [string]: { (Datos) -> () } } = {
	Espada = {
		function(d)
			local q = d.quien
			local lado = if q and lados[q] == 1 then -1 else 1
			if q then
				lados[q] = lado
			end
			task.wait(0.07)
			mediaLuna(mirando(d, 25 * lado), 7, -80 * lado, 80 * lado, d.color, d.color2, 2.8, 0.22)
			mediaLuna(mirando(d, 25 * lado), 8.6, -60 * lado, 70 * lado, d.color2, d.color2, 1, 0.3)
			particulas(centroDe(d) + d.dir * 6, d.color2, d.color, 7, 14, 0.9, 0.4, LLAMA)
			Efectos.sonido("tajo", d.pos, 1.15)
		end,
		function(d)
			for i = 0, 1 do
				mediaLuna(mirando(d, if i == 0 then 8 else -10), 11, 0, 340, d.color, d.color2, 3.4, 0.35)
				aro(centroDe(d), d.color2, 13, 0.35, 1)
				Efectos.sonido("tajo", d.pos, 0.85 + i * 0.2)
				task.wait(0.22)
			end
		end,
		function(d)
			estela(d.pos, d.dir, d.largo, d.color2, BLANCO, 3)
			Efectos.sonido("soplo", d.pos, 1.3)
			task.wait(0.14)
			for i = 1, 5 do -- cortes que aparecen por el camino
				local p = d.pos + d.dir * (d.largo * i / 6)
				mediaLuna(CFrame.lookAt(p, p + d.dir) * CFrame.Angles(0, 0, azar:NextNumber(-1.4, 1.4)), 5, -60, 60, BLANCO, d.color2, 1.2, 0.2)
			end
			Efectos.sonido("tajo", d.pos + d.dir * d.largo, 1.4)
		end,
		function(d)
			particulas(d.pos, d.color2, BLANCO, 25, 12, 1, 0.5)
			task.wait(0.22)
			mediaLuna(mirando(d, 70), 9, -90, 90, BLANCO, d.color2, 3, 0.3)
			Efectos.sonido("tajo", d.pos, 0.7, 1.4)
			Efectos.sacudir(0.3, d.pos)
		end,
	},
	Lanza = {
		function(d)
			task.wait(0.1)
			local c = centroDe(d)
			estela(c, d.dir, d.alcance, d.color, BLANCO, 1.1)
			for i = -1, 1, 2 do -- punta de flecha dorada y humo violeta, como en la referencia
				local fin = c + d.dir * d.alcance
				desvanecer(parte(BLOQUE, Vector3.new(0.4, 0.5, 4), CFrame.lookAt(fin, fin + d.dir) * CFrame.Angles(0, math.rad(i * 32), 0) * CFrame.new(0, 0, 2), d.color), 0.28)
			end
			particulas(c + d.dir * d.alcance * 0.4, d.color2, OSCURO, 6, 7, 2, 0.6, HUMO)
			Efectos.sonido("soplo", d.pos, 1.5)
		end,
		function(d)
			task.wait(0.1)
			mediaLuna(mirando(d, 0), 15, 0, 350, d.color, d.color2, 4, 0.4)
			onda(d.pos, d.color2, 18, 0.5, 0.5)
			particulas(d.pos, Color3.fromRGB(190, 175, 140), BLANCO, 16, 40, 3, 0.8, HUMO)
			Efectos.sonido("soplo", d.pos, 0.8, 1.4)
		end,
		function(d)
			Efectos.sonido("resorte", d.pos, 1.2)
			particulas(d.pos, d.color2, d.color, 20, 14, 1, 0.5)
			task.wait(0.27)
			local fin = d.pos + d.dir * d.largo
			for i = -1, 1 do
				desvanecer(parte(BLOQUE, Vector3.new(0.5, 26, 0.5), CFrame.new(fin + d.dir * i * 3 + ARRIBA * 11) * CFrame.Angles(0, 0, i * 0.2), d.color), 0.4)
			end
			onda(fin, d.color, 11, 0.4)
			escombros(fin, Color3.fromRGB(130, 115, 95), 8, 7)
			Efectos.sonido("choque", fin, 1)
			Efectos.sacudir(0.4, fin)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.5, d.color2)
			task.wait(0.3)
			for _ = 1, 26 do
				local a, r = azar:NextNumber() * math.pi * 2, math.sqrt(azar:NextNumber()) * d.radio
				local fin = Vector3.new(d.punto.X + math.cos(a) * r, 3, d.punto.Z + math.sin(a) * r)
				local cf = CFrame.lookAt(fin + Vector3.new(4, 46, 2), fin)
				local p = parte(BLOQUE, Vector3.new(0.5, 0.5, 9), cf, d.color)
				animar(p, 0.2, { CFrame = cf.Rotation + fin }, Enum.EasingStyle.Linear)
				task.delay(0.2, function()
					particulas(fin - ARRIBA * 2, d.color2, d.color, 4, 9, 0.7, 0.35)
					task.wait(0.25)
					desvanecer(p, 0.3)
				end)
				task.wait(0.05)
				if azar:NextNumber() < 0.3 then
					Efectos.sonido("chasquido", fin, 1.5, 0.6)
				end
			end
		end,
	},
	Martillo = {
		function(d)
			task.wait(0.22)
			local p = centroDe(d) + d.dir * 6
			onda(p, d.color, 8, 0.3)
			grietas(p, 8, d.color2, 5)
			astillas(p, d.color, d.color2, 8, 8, 0.35, true)
			escombros(p, Color3.fromRGB(84, 76, 72), 5, 5)
			Efectos.sonido("choque", p, 0.9)
			Efectos.sacudir(0.25, p)
		end,
		function(d)
			task.wait(0.33)
			local c = centroDe(d)
			for i = 1, 3 do -- la tierra se levanta en anillos
				onda(c, d.color2, 16 * i / 3, 0.35, 0.3)
				escombros(c, Color3.fromRGB(120, 104, 84), 9, 16 * i / 3)
				Efectos.sacudir(0.8, c)
				task.wait(0.07)
			end
			particulas(c, Color3.fromRGB(150, 130, 105), d.color, 24, 45, 4, 1, HUMO)
			Efectos.sonido("explosion", c, 0.7)
		end,
		function(d)
			task.wait(0.13)
			local c = centroDe(d) + d.dir * 6
			mediaLuna(mirando(d, 90), 9, -70, 100, d.color, d.color2, 3.5, 0.3)
			desvanecer(parte(CILINDRO, Vector3.new(4, 5, 5), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90)), d.color, NEON, 0.3), 0.4, { Size = Vector3.new(34, 1, 1), CFrame = CFrame.new(c + ARRIBA * 15) * CFrame.Angles(0, 0, math.rad(90)) })
			escombros(c, Color3.fromRGB(140, 122, 96), 6, 4)
			Efectos.sonido("choque", c, 1.2)
			Efectos.sacudir(0.35, c)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.9, d.color2)
			task.wait(0.4)
			-- puño de piedra: bloque grande con dedos
			local cf = CFrame.new(d.punto + ARRIBA * 75)
			local piezas = { { Vector3.new(13, 14, 13), Vector3.zero }, { Vector3.new(3, 7, 5), Vector3.new(-5, -7, 5) }, { Vector3.new(3, 7, 5), Vector3.new(-1.7, -7, 5) }, { Vector3.new(3, 7, 5), Vector3.new(1.7, -7, 5) }, { Vector3.new(3, 7, 5), Vector3.new(5, -7, 5) }, { Vector3.new(9, 40, 9), Vector3.new(0, 26, 0) } }
			local puno = {}
			for _, x in piezas do
				local p = parte(BLOQUE, x[1], cf * CFrame.new(x[2]), Color3.fromRGB(150, 130, 100), Enum.Material.Slate)
				animar(p, 0.5, { CFrame = CFrame.new(d.punto + ARRIBA * 9) * CFrame.new(x[2]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				table.insert(puno, p)
			end
			task.wait(0.5)
			Efectos.explosion("Martillo", d.punto + ARRIBA, d.radio, true)
			Efectos.sacudir(1.3, d.punto)
			task.wait(0.4)
			for _, p in puno do
				desvanecer(p, 0.5)
			end
		end,
	},
	Fuego = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 8, 8, 0.8, 0.3)
			Efectos.sonido("soplo", d.pos, 1.4, 0.7)
		end,
		function(d)
			for i = 1, 3 do
				particulas(centroDe(d) + d.dir * 2 + ARRIBA, d.color, d.color2, 9, 7, 1.3, 0.3)
				task.wait(0.06)
			end
			destello(d.pos, d.color, 24, 0.4)
			Efectos.sonido("explosion", d.pos, 1.8, 0.5)
		end,
		function(d)
			task.wait(0.2)
			local c = centroDe(d)
			for i = 1, 18 do
				local a = i / 18 * math.pi * 2
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = parte(BLOQUE, Vector3.new(3.4, 6, 1.4), CFrame.lookAt(c + dir * 3, c + dir * 4), d.color, NEON, 0.2)
				local f = Instance.new("Fire")
				f.Size = 7
				f.Heat = 12
				f.Parent = p
				local fin = c + dir * 17
				desvanecer(p, 0.6, { CFrame = CFrame.lookAt(fin, fin + dir), Size = Vector3.new(6, 9, 1) })
			end
			onda(c, d.color, 18, 0.6)
			destello(c, d.color, 50, 0.5)
			Efectos.sonido("explosion", c, 1.1)
			Efectos.sacudir(0.5, c)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.95, d.color)
			task.wait(0.3)
			caida(d.punto, Color3.fromRGB(90, 45, 30), 13, 0.64, BOLA, Enum.Material.CrackedLava, true)
			for i = 1, 5 do -- humo negro que deja al caer
				task.delay(i * 0.1, particulas, (d.punto + Vector3.new(14, 70, 10)):Lerp(d.punto, (i * 0.16) ^ 2), OSCURO, d.color, 6, 6, 5, 0.9, HUMO, 0)
			end
			Efectos.sonido("soplo", d.punto, 0.4, 1.6)
			task.wait(0.64)
			Efectos.explosion("Fuego", d.punto + ARRIBA, d.radio, true)
			escombros(d.punto, Color3.fromRGB(70, 45, 40), 14, d.radio * 0.7)
			Efectos.sacudir(1.5, d.punto)
			for _ = 1, 6 do -- brasas en el suelo
				local a, r = azar:NextNumber() * math.pi * 2, azar:NextNumber(2, d.radio)
				local p = parte(BOLA, Vector3.one, CFrame.new(d.punto.X + math.cos(a) * r, 0.4, d.punto.Z + math.sin(a) * r), d.color, NEON, 1)
				local f = Instance.new("Fire")
				f.Size = 5
				f.Parent = p
				Debris:AddItem(p, 2)
			end
		end,
	},
	Hielo = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 6, 6, 0.7, 0.35)
			Efectos.sonido("chasquido", d.pos, 1.8, 0.6)
		end,
		function(d)
			task.wait(0.22)
			local c = centroDe(d)
			picos(c, d.dir, d.alcance, d.color, d.color2)
			Efectos.sonido("chasquido", c, 0.6, 1.5)
			for i = 1, 4 do
				particulas(c + d.dir * (d.alcance * i / 4) - ARRIBA * 2, d.color2, BLANCO, 10, 12, 2.4, 0.9, HUMO)
			end
			Efectos.sacudir(0.35, c)
		end,
		function(d)
			local suelo = Vector3.new(d.pos.X, 0.2, d.pos.Z)
			local pista = parte(BLOQUE, Vector3.new(7, 0.3, d.largo), CFrame.lookAt(suelo + d.dir * d.largo / 2, suelo + d.dir * d.largo), d.color, Enum.Material.Ice, 0.2)
			task.delay(1.2, function()
				desvanecer(pista, 0.6)
			end)
			estela(d.pos, d.dir, d.largo, d.color, BLANCO, 2)
			Efectos.sonido("soplo", d.pos, 1.1)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.4, d.color)
			task.wait(0.35)
			local giro = 0
			for paso = 1, 24 do
				giro += 0.5
				for k = 0, 2 do -- tres brazos de viento helado que giran y suben
					local a = giro + k * 2.1
					local r = d.radio * (0.35 + 0.65 * (paso % 8) / 8)
					local p = d.punto + Vector3.new(math.cos(a) * r, 1 + (paso % 8) * 1.8, math.sin(a) * r)
					desvanecer(parte(BLOQUE, Vector3.new(1, 1, 5), CFrame.lookAt(p, d.punto + ARRIBA * p.Y) * CFrame.Angles(0, math.rad(90), 0), d.color:Lerp(BLANCO, azar:NextNumber()), Enum.Material.Ice, 0.15), 0.55)
				end
				if paso % 4 == 1 then
					particulas(d.punto + ARRIBA * 5, BLANCO, d.color, 14, d.radio * 2.2, 2.2, 0.8, HUMO)
					Efectos.sonido("soplo", d.punto, 0.7)
				end
				task.wait(0.095)
			end
		end,
	},
	Rayo = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 5, 14, 0.6, 0.2)
			Efectos.sonido("chasquido", d.pos, 2.2, 0.5)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.35, d.color)
			task.wait(0.35)
			for _ = 1, 2 do
				rayo(d.punto + Vector3.new(azar:NextNumber(-8, 8), 85, azar:NextNumber(-8, 8)), d.punto, d.color, 0.9, 0.4)
			end
			Efectos.explosion("Rayo", d.punto + ARRIBA, d.radio, true)
		end,
		function(d)
			local fin = d.pos + d.dir * d.largo
			rayo(d.pos, fin, d.color, 0.7, 0.4)
			rayo(d.pos + ARRIBA * 2, fin + ARRIBA * 2, d.color, 0.4, 0.3)
			destello(d.pos, d.color, 26, 0.3)
			destello(fin, d.color, 26, 0.4)
			particulas(fin, d.color, d.color2, 24, 22, 0.8, 0.4)
			Efectos.sonido("choque", d.pos, 2)
		end,
		function(d)
			onda(d.pos, d.color2, d.radio, 0.4, 0.6)
			task.wait(0.35)
			for _ = 1, 15 do
				local c = centroDe(d)
				local a, r = azar:NextNumber() * math.pi * 2, azar:NextNumber(4, d.radio)
				local p = Vector3.new(c.X + math.cos(a) * r, 0.5, c.Z + math.sin(a) * r)
				rayo(p + ARRIBA * 70, p, d.color, 0.6, 0.35)
				onda(p + ARRIBA * 2.6, d.color, 5, 0.3)
				destello(p + ARRIBA * 3, d.color, 25, 0.25)
				if azar:NextNumber() < 0.5 then
					Efectos.sonido("choque", p, azar:NextNumber(1.4, 1.9), 0.7)
				end
				Efectos.sacudir(0.3, p)
				task.wait(0.11)
			end
		end,
	},
	Runas = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 7, 9, 0.8, 0.3)
			Efectos.sonido("chasquido", d.pos, 0.8, 0.7)
		end,
		function(d)
			sello(d.punto, d.radio, d.color, d.color2, 0.6, true)
			Efectos.sonido("resorte", d.punto, 0.7)
			task.wait(0.5)
			destello(d.punto + ARRIBA * 4, d.color, 45, 0.4)
			desvanecer(parte(CILINDRO, Vector3.new(4, d.radio * 1.4, d.radio * 1.4), CFrame.new(d.punto + ARRIBA * 2) * CFrame.Angles(0, 0, math.rad(90)), d.color, NEON, 0.35), 0.5, { Size = Vector3.new(38, 1.5, 1.5), CFrame = CFrame.new(d.punto + ARRIBA * 19) * CFrame.Angles(0, 0, math.rad(90)) })
			astillas(d.punto, d.color, BLANCO, 14, d.radio * 1.3, 0.45, true)
			Efectos.sonido("explosion", d.punto, 1.5, 0.7)
			Efectos.sacudir(0.5, d.punto)
		end,
		function(d)
			particulas(d.pos, Color3.fromRGB(90, 92, 110), d.color, 12, 20, 2.4, 0.6, HUMO)
			Efectos.sonido("resorte", d.pos, 0.7)
			task.wait(0.27)
			local fin = d.pos + d.dir * d.largo
			onda(fin, d.color, d.radio * 1.5, 0.4)
			grietas(fin, d.radio * 1.5, d.color, 8)
			escombros(fin, Color3.fromRGB(66, 68, 80), 12, d.radio)
			astillas(fin, d.color, BLANCO, 10, d.radio * 1.4, 0.4, true)
			Efectos.sonido("explosion", fin, 0.8)
			Efectos.sacudir(0.9, fin)
		end,
		function(d)
			sello(d.pos, d.radio * 0.55, d.color, d.color2, 1.2, false)
			task.wait(0.38)
			for i = 1, 3 do -- tres oleadas de pilares de roca
				local c = centroDe(d)
				local radio = d.radio * i / 3
				local n = 5 + i * 3
				for k = 1, n do
					local a = k / n * math.pi * 2 + i
					local base = Vector3.new(c.X + math.cos(a) * radio * 0.9, 0, c.Z + math.sin(a) * radio * 0.9)
					local alto = azar:NextNumber(5, 9)
					local giro = CFrame.Angles(math.sin(a) * 0.25, a, -math.cos(a) * 0.25)
					local p = parte(BLOQUE, Vector3.new(2.6, alto, 2.2), CFrame.new(base - ARRIBA * alto) * giro, Color3.fromRGB(66, 68, 82), Enum.Material.Slate)
					local v = parte(BLOQUE, Vector3.new(2.7, alto * 0.7, 0.3), CFrame.new(base - ARRIBA * alto) * giro, d.color)
					for _, x in { p, v } do
						animar(x, 0.12, { CFrame = CFrame.new(base + ARRIBA * alto * 0.3) * giro }, Enum.EasingStyle.Back)
						task.delay(0.6, desvanecerLuego, x, 0.35)
					end
				end
				onda(c, d.color2, radio, 0.35, 0.3)
				grietas(c, radio, d.color, 6)
				Efectos.sonido("explosion", c, 0.7 + i * 0.12, 0.8)
				Efectos.sacudir(0.8, c)
				task.wait(0.4)
			end
		end,
	},
	Maldicion = {
		function(d)
			particulas(d.pos + d.dir * 2, d.color, d.color2, 8, 8, 1.1, 0.4, LLAMA)
			Efectos.sonido("soplo", d.pos, 0.8, 0.7)
		end,
		function(d)
			Efectos.aviso(d.punto, d.radio, 0.3, d.color2)
			task.wait(0.28)
			for paso = 1, 16 do -- remolino de arena con destellos verdes
				for k = 0, 3 do
					local a = paso * 0.6 + k * math.pi / 2
					local alto = (paso * 0.9 + k * 2) % 12
					local radio = d.radio * (0.3 + alto / 12 * 0.6)
					local p = d.punto + Vector3.new(math.cos(a) * radio, alto + 0.5, math.sin(a) * radio)
					desvanecer(parte(BLOQUE, Vector3.new(0.7, 0.8, 5), CFrame.lookAt(p, Vector3.new(d.punto.X, p.Y, d.punto.Z)) * CFrame.Angles(0, math.rad(90), 0.2), if k == 0 then d.color else Color3.fromRGB(214, 178, 110), if k == 0 then NEON else Enum.Material.Sand, 0.2), 0.45)
				end
				if paso % 4 == 1 then
					particulas(d.punto + ARRIBA * 4, Color3.fromRGB(206, 172, 108), d.color2, 14, d.radio * 2, 3.4, 0.8, HUMO)
					Efectos.sonido("soplo", d.punto, 0.6)
				end
				task.wait(0.095)
			end
		end,
		function(d)
			for i = 0, 5 do -- vendas y llamas verdes en el camino
				local p = d.pos + d.dir * (d.largo * i / 5)
				desvanecer(parte(BLOQUE, Vector3.new(0.7, 6, 0.2), CFrame.lookAt(p, p + d.dir) * CFrame.Angles(0, 0, azar:NextNumber(-1, 1)), Color3.fromRGB(206, 190, 150), Enum.Material.Fabric), 0.4 + i * 0.08)
				particulas(p, d.color, d.color2, 7, 7, 1.8, 0.6, LLAMA)
			end
			estela(d.pos, d.dir, d.largo, d.color, d.color2, 1.4)
			Efectos.sonido("soplo", d.pos, 0.6)
		end,
		function(d)
			sello(d.punto, d.radio, d.color2, d.color, 0.9, false)
			Efectos.sonido("rugido", d.punto, 1.3, 0.7)
			for i = 1, 14 do -- vendas que salen del suelo y se cierran sobre el centro
				local a = i / 14 * math.pi * 2
				local base = d.punto + Vector3.new(math.cos(a) * d.radio, 0, math.sin(a) * d.radio)
				local alto = d.punto + ARRIBA * 11
				local p = parte(BLOQUE, Vector3.new(1.1, 0.2, 1), CFrame.lookAt(base, alto), Color3.fromRGB(206, 190, 150), Enum.Material.Fabric)
				animar(p, 0.75, { Size = Vector3.new(1.1, 0.2, (alto - base).Magnitude), CFrame = CFrame.lookAt(base:Lerp(alto, 0.5), alto) })
				task.delay(0.95, desvanecerLuego, p, 0.35)
				task.wait(0.03)
			end
			task.wait(0.42)
			-- la calavera gigante
			local centro = d.punto + ARRIBA * 12
			local craneo = parte(BOLA, Vector3.one * 2, CFrame.new(centro), Color3.fromRGB(226, 226, 205), Enum.Material.SmoothPlastic, 0.1)
			desvanecer(craneo, 0.8, { Size = Vector3.one * 11 })
			local cam = workspace.CurrentCamera
			local mira = if cam then CFrame.lookAt(centro, Vector3.new(cam.CFrame.Position.X, centro.Y, cam.CFrame.Position.Z)) else CFrame.new(centro)
			for _, q in piezasCalavera(10, d.color) do
				q.p.CFrame = mira * q.cf
				desvanecer(q.p, 0.8)
			end
			Efectos.explosion("Maldicion", d.punto + ARRIBA, d.radio, true)
			Efectos.sacudir(1.2, d.punto)
		end,
	},
	Sombra = {
		function(d)
			task.wait(0.08)
			for i = -1, 1 do -- tres garras
				mediaLuna(mirando(d, 35) * CFrame.new(0, i * 1.7, 0), 9, 60, -60, d.color, d.color2, 1.1, 0.25)
			end
			Efectos.sonido("tajo", d.pos, 0.65)
		end,
		function(d)
			for _ = 1, 12 do
				local dir = azar:NextUnitVector()
				local c = centroDe(d) + d.dir * 3 + ARRIBA
				local p = parte(BOLA, Vector3.one * 0.8, CFrame.new(c + dir * 7), d.color, NEON, 0.1)
				animar(p, 0.18, { CFrame = CFrame.new(c), Size = Vector3.one * 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(p, 0.2)
			end
			Efectos.sonido("soplo", d.pos, 0.5)
		end,
		function(d)
			for i = 0, 5 do -- copias oscuras que quedan atrás
				local p = d.pos + d.dir * (d.largo * i / 5)
				desvanecer(parte(BLOQUE, Vector3.new(2, 5, 1.2), CFrame.lookAt(p, p + d.dir), d.color2, Enum.Material.ForceField, 0.1), 0.35 + i * 0.09)
				particulas(p, d.color2, d.color, 6, 6, 1.8, 0.7, HUMO)
			end
			Efectos.sonido("soplo", d.pos, 0.7)
		end,
		function(d)
			-- la luz se apaga en una esfera negra que luego revienta
			local c = centroDe(d) + ARRIBA * 9
			local negra = parte(BOLA, Vector3.one, CFrame.new(c), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
			local halo = parte(BOLA, Vector3.one, CFrame.new(c), d.color, NEON, 0.55)
			animar(negra, 0.75, { Size = Vector3.one * 11 }, Enum.EasingStyle.Back)
			animar(halo, 0.75, { Size = Vector3.one * 13 }, Enum.EasingStyle.Back)
			Efectos.aviso(d.pos, d.radio, 0.8, d.color)
			Efectos.sonido("rugido", d.pos, 1.5, 0.7)
			for _ = 1, 14 do
				local p = c + azar:NextUnitVector() * 22
				desvanecer(parte(BLOQUE, Vector3.new(0.35, 0.35, 6), CFrame.lookAt(p, c), d.color, NEON, 0.1), 0.3, { CFrame = CFrame.lookAt(c:Lerp(p, 0.2), c) })
				task.wait(0.05)
			end
			negra:Destroy()
			halo:Destroy()
			aro(c - ARRIBA * 8, d.color, d.radio * 1.1, 0.5, 5)
			Efectos.explosion("Sombra", c - ARRIBA * 6, d.radio, true)
			Efectos.sacudir(1.4, d.pos)
		end,
	},
}

-- ===== Reworks =====
-- Remate del Rework II: cada reliquia termina a su manera.
local REMATES: { [string]: (Vector3, Color3, Color3, Vector3) -> () } = {
	Espada = function(p, c1, c2, dir)
		for i, giro in { 50, -50 } do
			mediaLuna(CFrame.lookAt(p + ARRIBA * 2, p + ARRIBA * 2 + dir) * CFrame.Angles(0, 0, math.rad(giro)), 9, -85, 85, if i == 1 then c1 else BLANCO, c2, 3.4, 0.35)
		end
		chispaX(p + ARRIBA * 2, c2, 12)
		Efectos.sonido("tajo", p, 0.6, 1.5)
	end,
	Lanza = function(p, c1, c2)
		for i = 0, 7 do -- corona de lanzas que caen a la vez
			local a = i / 8 * math.pi * 2
			local fin = Vector3.new(p.X + math.cos(a) * 7, 3, p.Z + math.sin(a) * 7)
			local cf = CFrame.lookAt(fin + ARRIBA * 34, fin) + Vector3.new(0.01, 0, 0)
			local x = parte(BLOQUE, Vector3.new(0.6, 0.6, 11), cf, c1)
			animar(x, 0.14, { CFrame = cf.Rotation + fin }, Enum.EasingStyle.Linear)
			task.delay(0.35, desvanecerLuego, x, 0.35)
		end
		sello(p, 9, c1, c2, 0.4, false)
		Efectos.sonido("choque", p, 1.3)
	end,
	Martillo = function(p, c1, c2)
		grietas(p, 14, c2, 10)
		for i = 0, 6 do -- géiseres de lava
			local a = i / 7 * math.pi * 2
			local base = Vector3.new(p.X + math.cos(a) * 7, 0, p.Z + math.sin(a) * 7)
			desvanecer(parte(CILINDRO, Vector3.new(2, 3, 3), CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), if i % 2 == 0 then c1 else c2, NEON, 0.1), 0.55, { Size = Vector3.new(22, 0.6, 0.6), CFrame = CFrame.new(base + ARRIBA * 11) * CFrame.Angles(0, 0, math.rad(90)) })
		end
		Efectos.sonido("explosion", p, 0.6)
	end,
	Fuego = function(p, c1, c2)
		-- fénix: cuerpo y alas que suben
		local base = CFrame.new(p + ARRIBA * 3)
		for _, lado in { -1, 1 } do
			for k = 0, 5 do
				local cf = base * CFrame.new(lado * (1.5 + k * 1.5), math.sin(k * 0.6) * 3, 0) * CFrame.Angles(0, 0, lado * math.rad(28 - k * 6))
				desvanecer(parte(BLOQUE, Vector3.new(2, 4.6 - k * 0.5, 0.5), cf, if k % 2 == 0 then c1 else c2, NEON, 0.1), 0.75, { CFrame = cf + ARRIBA * 15, Size = Vector3.new(1, 1, 0.2) })
			end
		end
		desvanecer(parte(BLOQUE, Vector3.new(1.8, 7, 1.8), base, c2), 0.75, { CFrame = base + ARRIBA * 17 })
		particulas(p + ARRIBA * 2, c1, c2, 40, 30, 3, 0.9, LLAMA, -20)
		Efectos.sonido("explosion", p, 1.4)
	end,
	Hielo = function(p, c1, c2)
		for i = 0, 11 do -- flor de cristal
			local a = i / 12 * math.pi * 2
			local capa = i % 2
			local base = CFrame.new(p.X, 0, p.Z) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-28 - capa * 24), 0, 0)
			local x = parte(BLOQUE, Vector3.new(2.2, 0.5, 0.9), base, c1:Lerp(c2, capa), Enum.Material.Glass, 0.1)
			animar(x, 0.14, { Size = Vector3.new(2.2, 12 - capa * 3, 0.9), CFrame = base * CFrame.new(0, 6 - capa * 1.5, 0) }, Enum.EasingStyle.Back)
			task.delay(0.75, desvanecerLuego, x, 0.4)
		end
		particulas(p + ARRIBA * 2, c2, c1, 24, 26, 2.4, 0.9, HUMO)
		Efectos.sonido("chasquido", p, 0.5, 1.6)
	end,
	Rayo = function(p, c1, c2)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local q = p + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8)
			rayo(q + ARRIBA * 60, q, c1, 0.7, 0.4)
			rayo(q, p, c2, 0.4, 0.4)
		end
		destello(p + ARRIBA * 3, c1, 55, 0.35)
		Efectos.sonido("choque", p, 1.4, 1.4)
	end,
	Runas = function(p, c1, c2)
		sello(p, 11, c1, c2, 0.45, true)
		escombros(p, Color3.fromRGB(66, 68, 82), 10, 9)
		Efectos.sonido("explosion", p, 1)
	end,
	Maldicion = function(p, c1, c2)
		for i = 0, 5 do -- almas que salen en espiral
			local a = i / 6 * math.pi * 2
			local desde = CFrame.new(p + ARRIBA * 2) * CFrame.Angles(0, a, 0)
			for _, q in piezasCalavera(2.6, c1) do
				q.p.CFrame = desde * q.cf
				desvanecer(q.p, 0.8, { CFrame = desde * CFrame.new(0, 7, -10) * q.cf })
			end
			desvanecer(parte(BOLA, Vector3.one * 2.5, desde, Color3.fromRGB(226, 226, 205), Enum.Material.SmoothPlastic), 0.8, { CFrame = desde * CFrame.new(0, 7, -10) })
		end
		particulas(p + ARRIBA * 2, c1, c2, 30, 26, 2.6, 0.9, LLAMA)
		Efectos.sonido("rugido", p, 1.9, 0.5)
	end,
	Sombra = function(p, c1, c2)
		local centro = p + ARRIBA * 5
		desvanecer(parte(BOLA, Vector3.one * 13, CFrame.new(centro), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, 0.05), 0.5, { Size = Vector3.one })
		for i = 1, 16 do -- todo se curva hacia el agujero
			local dir = azar:NextUnitVector()
			local x = centro + dir * 14
			desvanecer(parte(BLOQUE, Vector3.new(0.4, 0.4, 6), CFrame.lookAt(x, centro), if i % 2 == 0 then c1 else c2), 0.4, { CFrame = CFrame.lookAt(centro + dir, centro) })
		end
		aro(p + ARRIBA, c1, 14, 0.5, 3)
		Efectos.sonido("soplo", p, 0.4, 1.6)
	end,
}

local function colores(familia: string, rareza: number): (Color3, Color3)
	local f = Habilidades.Familias[familia]
	-- las reliquias muy raras cambian el color del efecto
	return f.color, if rareza >= 5 then Botin.Rarezas[rareza].color else f.color2
end

function Efectos.remate(familia: string, rareza: number, pos: Vector3, dir: Vector3)
	local fn = REMATES[familia]
	if fn then
		local c1, c2 = colores(familia, rareza)
		local suelo = Vector3.new(pos.X, 0.6, pos.Z)
		destello(suelo + ARRIBA * 4, c1, 50, 0.4)
		astillas(suelo + ARRIBA * 2, c1, c2, 12, 13, 0.4, true)
		onda(suelo + ARRIBA * 2.6, c1, 12, 0.4, 0.3)
		fn(suelo, c1, c2, dir)
		Efectos.sacudir(0.8, pos)
	end
end

function Efectos.despertar(familia: string, pos: Vector3)
	local c1, c2 = colores(familia, 1)
	sello(pos, 12, c1, c2, 1.4, true)
	Efectos.sonido("victoria", pos, 0.8)
	task.wait(0.7)
	Efectos.remate(familia, 1, pos, Vector3.new(0, 0, -1))
	desvanecer(parte(CILINDRO, Vector3.new(90, 10, 10), CFrame.new(pos + ARRIBA * 42) * CFrame.Angles(0, 0, math.rad(90)), c1, NEON, 0.35), 1.1, { Size = Vector3.new(90, 0.5, 0.5) })
end

function Efectos.objeto(pos: Vector3, objeto: string, color: Color3)
	task.wait(0.3)
	particulas(pos, color, BLANCO, 24, 9, 1.1, 0.9, nil, -10)
	aro(pos - ARRIBA * 2, color, 6, 0.5, 0.5)
	if objeto == "Amuleto" then
		desvanecer(parte(BOLA, Vector3.one * 5, CFrame.new(pos), color, Enum.Material.ForceField, 0.1), 0.9, { Size = Vector3.one * 9 })
	elseif objeto == "PiedraRegreso" then
		sello(pos, 6, color, BLANCO, 2.5, true)
	end
	Efectos.sonido(if objeto == "Amuleto" then "resorte" else "recoger", pos, 0.9)
end

function Efectos.habilidad(familia: string, indice: number, rareza: number, pos: Vector3, dir: Vector3, punto: Vector3, largo: number, quien: Model?, rework: number)
	local f = Habilidades.Familias[familia]
	local fn = VFX[familia] and VFX[familia][indice]
	if not f or not fn then
		return
	end
	local h = f.habilidades[indice]
	local area = Config.areaMejora(rework)
	local color, color2 = colores(familia, rareza)
	if rareza >= 5 and indice > 1 then
		aro(pos - ARRIBA * 2, color2, 9, 0.45, 0.8)
	end
	if rework >= 1 then -- despierta: sello bajo los pies, brillo y más chispas
		if indice > 1 then
			sello(pos, 6 + rework * 2, color, color2, 0.45, rework >= 2)
			destello(pos, color, 34, 0.4)
			astillas(pos, color, color2, 6 + rework * 5, 9 + rework * 3, 0.4, true)
		else
			particulas(pos + dir * 3, color, color2, 5 + rework * 4, 16, 1.2, 0.35)
		end
	end
	task.spawn(fn, { pos = pos, dir = dir, punto = Vector3.new(punto.X, 0.5, punto.Z), largo = largo, color = color, color2 = color2, radio = h.radio * area, alcance = if h.forma == "cono" then h.alcance * area else h.alcance, quien = quien })
end
Efectos.VFX = VFX

-- ===== Proyectiles =====
type Vuelo = { cuerpo: BasePart, dir: Vector3, velocidad: number, queda: number, giro: number, gira: boolean, extras: { { p: BasePart, cf: CFrame } } }
local vuelos: { [number]: Vuelo } = {}

function Efectos.proyectil(id: number, familia: string, pos: Vector3, dir: Vector3, velocidad: number, alcance: number, tam: number, rework: number)
	local f = Habilidades.Familias[familia]
	local d = math.clamp(tam * 0.75, 1.6, 6)
	local espada = familia == "Espada"
	d *= 1 + rework * 0.15
	local color = if familia == "Sombra" then f.color2 elseif familia == "Maldicion" then Color3.fromRGB(226, 226, 205) elseif familia == "Runas" then Color3.fromRGB(70, 72, 86) else f.color
	local material = if familia == "Maldicion" then Enum.Material.SmoothPlastic elseif familia == "Runas" then Enum.Material.Slate else NEON
	local p = parte(if espada or familia == "Runas" then BLOQUE else BOLA, if espada then Vector3.new(13, 0.5, 2.4) else Vector3.one * d, CFrame.lookAt(pos, pos + dir), color, material)
	local extras: { { p: BasePart, cf: CFrame } } = {}
	if familia == "Maldicion" then
		extras = piezasCalavera(d, f.color)
	elseif familia == "Runas" then
		for _, t in { Vector3.new(1.06, 0.26, 1.06), Vector3.new(0.26, 1.06, 1.06), Vector3.new(1.06, 1.06, 0.26) } do
			table.insert(extras, { p = parte(BLOQUE, t * d, p.CFrame, f.color), cf = CFrame.new() })
		end
	elseif espada then -- luna: puntas curvadas hacia atrás
		for _, lado in { -1, 1 } do
			table.insert(extras, { p = parte(BLOQUE, Vector3.new(5, 0.4, 1.7), p.CFrame, f.color2), cf = CFrame.new(lado * 8, 0, 1.8) * CFrame.Angles(0, -lado * 0.75, 0) })
		end
	end
	if rework >= 1 then -- cristales que giran con el proyectil
		for i = 1, rework * 2 do
			local a = i / (rework * 2) * math.pi * 2
			table.insert(extras, { p = parte(BLOQUE, Vector3.one * 0.7, p.CFrame, f.color2), cf = CFrame.new(math.cos(a) * (d * 0.8 + 0.6), math.sin(a) * (d * 0.8 + 0.6), 0) })
		end
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local medio = if espada then Vector3.new(6, 0, 0) else Vector3.new(0, d / 2, 0)
	a0.Position, a1.Position = medio, -medio
	a0.Parent, a1.Parent = p, p
	local cola = Instance.new("Trail")
	cola.Attachment0, cola.Attachment1 = a0, a1
	cola.Color = ColorSequence.new(f.color, f.color2)
	cola.Transparency = NumberSequence.new(0.2, 1)
	cola.Lifetime = 0.25
	cola.LightEmission = 0.8
	cola.FaceCamera = not espada
	cola.Parent = p
	local l = Instance.new("PointLight")
	l.Color = f.color
	l.Range = 14 + tam
	l.Brightness = 3
	l.Parent = p
	if familia == "Fuego" or familia == "Maldicion" then
		local fuego = Instance.new("Fire")
		fuego.Size = d * 1.6
		fuego.Color = f.color
		fuego.SecondaryColor = f.color2
		fuego.Parent = p
	end
	vuelos[id] = { cuerpo = p, dir = dir, velocidad = velocidad, queda = alcance + 10, giro = 0, gira = not espada and familia ~= "Maldicion", extras = extras }
end

function Efectos.terminar(id: number)
	local v = vuelos[id]
	if v then
		vuelos[id] = nil
		v.cuerpo:Destroy()
		for _, q in v.extras do
			q.p:Destroy()
		end
	end
end

-- ===== Números de daño =====
function Efectos.dano(pos: Vector3, cantidad: number, ventaja: number, familia: string?, aMi: boolean)
	local ancla = parte(BOLA, Vector3.one, CFrame.new(pos + Vector3.new(azar:NextNumber(-1.5, 1.5), 0, azar:NextNumber(-1.5, 1.5))), BLANCO, NEON, 1)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(if ventaja > 1 then 110 else 80, if ventaja > 1 then 44 else 34)
	b.AlwaysOnTop = true
	b.Parent = ancla
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = tostring(math.floor(cantidad)) .. (if ventaja > 1 then " ▲" elseif ventaja < 1 then " ▼" else "")
	local f = if familia then Habilidades.Familias[familia] else nil
	t.TextColor3 = if aMi then Color3.fromRGB(255, 80, 70) elseif f then f.color:Lerp(BLANCO, 0.3) else BLANCO
	t.TextStrokeTransparency = 0.2
	t.Parent = b
	animar(b, 0.7, { StudsOffset = Vector3.new(0, 4, 0) })
	animar(t, 0.7, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Debris:AddItem(ancla, 0.75)
	if f and cantidad >= 5 then
		chispaX(pos - ARRIBA * 2, f.color, if ventaja > 1 then 5 else 3.4)
	end
end

function Efectos.estado(pos: Vector3, efecto: string, dur: number)
	if efecto == "congelar" then
		local p = parte(BLOQUE, Vector3.new(5, 7, 5), CFrame.new(pos), Color3.fromRGB(160, 230, 255), Enum.Material.Ice, 0.35)
		task.delay(dur, function()
			particulas(pos, Color3.fromRGB(200, 240, 255), BLANCO, 20, 18, 1, 0.5)
			Efectos.sonido("chasquido", pos, 1.1)
			p:Destroy()
		end)
	elseif efecto == "aturdir" then
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			local p = parte(BOLA, Vector3.one * 0.9, CFrame.new(pos + Vector3.new(math.cos(a) * 2.2, 4, math.sin(a) * 2.2)), Color3.fromRGB(255, 230, 90))
			Debris:AddItem(p, dur)
		end
	end
end

function Efectos.muerte(pos: Vector3, tipo: string)
	local info = Config.Enemigos[tipo]
	local jefe = info ~= nil and info.jefe ~= nil
	local f = Habilidades.Familias[if info and info.elemento then info.elemento else "Runas"]
	local color = f.color
	particulas(pos + ARRIBA * 4, color, BLANCO, if jefe then 120 else 25, if jefe then 60 else 20, if jefe then 3 else 1.2, 1)
	escombros(pos, Color3.fromRGB(74, 74, 84), if jefe then 26 else 8, if jefe then 18 else 5)
	Efectos.sonido(if jefe then "explosion" else "muerte", pos, if jefe then 0.5 else 0.9)
	if jefe then
		sello(pos, 24, color, f.color2, 1.2, true)
		for i = 1, 4 do
			aro(pos + ARRIBA * 2, color, 14 * i, 0.8, 4)
			astillas(pos + ARRIBA * 8, color, f.color2, 12, 26, 0.6)
			task.wait(0.15)
		end
		Efectos.sonido("victoria")
		Efectos.sacudir(1.6, pos)
	end
end

function Efectos.nivel(pos: Vector3)
	local oro = Color3.fromRGB(255, 215, 90)
	for i = 0, 2 do
		aro(pos + ARRIBA * (i * 2 - 2), oro, 8, 0.6, 0.6)
	end
	desvanecer(parte(CILINDRO, Vector3.new(50, 7, 7), CFrame.new(pos + ARRIBA * 22) * CFrame.Angles(0, 0, math.rad(90)), oro, NEON, 0.4), 0.9, { Size = Vector3.new(50, 0.5, 0.5) })
	particulas(pos, oro, BLANCO, 40, 20, 1.2, 1)
	Efectos.sonido("victoria", pos, 1.3, 0.7)
end

function Efectos.cofre(pos: Vector3, color: Color3)
	desvanecer(parte(CILINDRO, Vector3.new(30, 4, 4), CFrame.new(pos + ARRIBA * 14) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, 0.3), 1.2)
	particulas(pos + ARRIBA * 2, color, BLANCO, 45, 22, 1.2, 1.1, nil, 12)
	Efectos.sonido("recoger", pos, 0.8)
end

function Efectos.esquivar(pos: Vector3)
	particulas(pos - ARRIBA * 2, Color3.fromRGB(210, 200, 180), BLANCO, 8, 12, 1.6, 0.5, HUMO)
	Efectos.sonido("soplo", pos, 1.2, 0.6)
end

-- ===== Música =====
local musica = Instance.new("Sound")
musica.Name = "Musica"
musica.Looped = true
musica.Volume = 0
musica.Parent = SoundService
local PISTAS: { [string]: number } = { exploracion = 1844106749, batalla = 1837301451 }
local actual = ""
Efectos.musicaActiva = true
function Efectos.musica(nombre: string)
	if nombre == actual then
		return
	end
	actual = nombre
	animar(musica, 0.8, { Volume = 0 })
	task.delay(0.85, function()
		if actual == nombre then
			musica.SoundId = "rbxassetid://" .. PISTAS[nombre]
			musica:Play()
			animar(musica, 1.2, { Volume = if Efectos.musicaActiva then 0.22 else 0 })
		end
	end)
end
function Efectos.alternarMusica(): boolean
	Efectos.musicaActiva = not Efectos.musicaActiva
	animar(musica, 0.3, { Volume = if Efectos.musicaActiva then 0.22 else 0 })
	return Efectos.musicaActiva
end

function Efectos.iniciar()
	RunService.PreRender:Connect(function(dt)
		for id, v in vuelos do
			local avance = v.velocidad * dt
			v.queda -= avance
			v.giro += dt * 14
			local pos = v.cuerpo.Position + v.dir * avance
			v.cuerpo.CFrame = CFrame.lookAt(pos, pos + v.dir) * CFrame.Angles(0, 0, if v.gira then v.giro else 0)
			for _, q in v.extras do
				q.p.CFrame = v.cuerpo.CFrame * q.cf
			end
			if v.queda <= 0 then
				Efectos.terminar(id)
			end
		end
	end)
	-- después de la cámara de Roblox, para que el temblor no se pierda
	RunService:BindToRenderStep("Temblor", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		if temblor > 0.01 and cam then
			local x, y = azar:NextNumber(-1, 1) * temblor * 0.6, azar:NextNumber(-1, 1) * temblor * 0.6
			cam.CFrame *= CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(x * 1.2))
			temblor *= math.max(0, 1 - 7 * dt)
		end
	end)
end

return Efectos
