--!strict
-- Armas y reliquias en la mano, objetos de la barra y el equipo que sueltan los jefes. Todo va pegado (Weld) a una parte del
-- cuerpo, y las armas van con la hoja hacia -Z. Se usan los modelos de pixel art (Cuerpos/Armas y Cuerpos/Equipo) en cuanto llegan
-- a esta pantalla; mientras, o si este lugar no los trae, se arman con bloques.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))

local Modelos = {}
local NEON, PIEDRA = Enum.Material.Neon, Enum.Material.Slate
local TELA, PASTO, CUERO, LISO = Enum.Material.Fabric, Enum.Material.Grass, Enum.Material.Leather, Enum.Material.SmoothPlastic
local METAL, OXIDO = LISO, LISO -- las placas de pixel art del mapa, en piezas tan chicas, se ven como rayas negras
local MADERA, VIDRIO, CAMPO = Enum.Material.Wood, Enum.Material.Glass, Enum.Material.ForceField
local BLOQUE, BOLA, CIL, CUNA = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local NEGRO, BLANCO = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local LISA = Enum.SurfaceType.Smooth
local LLAMA = Dibujo.LLAMA

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function P(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local function gira(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end
local rgb = Color3.fromRGB
local ROMBO, FILO = gira(0, 0, 45), gira(45) -- cuadrado de punta visto de frente / de lado
local DE_PIE = gira(0, 0, 90) -- cilindro vertical
local AL_FRENTE = gira(0, 90) -- cilindro que mira a -Z

type Pon = (tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, forma: Enum.PartType?) -> (Part, Weld)
-- Lo que se mueve solo alrededor de `centro`: un cristal que da vueltas o, con `base`, la gema del poder girando en su lugar.
export type Satelite = { w: Weld, radio: number, fase: number, centro: CFrame, base: CFrame? }

-- ===== Piezas de pixel art =====
type Parte = { p: BasePart, base: CFrame, luz: string? } -- luz: brilla del color de la "familia", de la "rareza" o el "suyo"; nil = lleva textura
local esculpidas: { [string]: { Parte } } = {}
local DE_FAMILIA, DE_RAREZA = Color3.fromHex("#30E0FF"), Color3.fromHex("#FFD040") -- así vienen pintadas las luces que cambian de color
Modelos.version = 0 -- sube cada que llega un juego de piezas: lo que ya estaba puesto se vuelve a armar

local function parecidos(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end
-- Guarda un juego de piezas que ya llegó completo.
function Modelos.alistar(kit: Model)
	for _, x in kit:GetChildren() do
		local de, base = x:GetAttribute("De"), x:GetAttribute("Base")
		if x:IsA("BasePart") and type(de) == "string" and typeof(base) == "CFrame" then
			local p = x:Clone()
			for atributo in p:GetAttributes() do
				p:SetAttribute(atributo, nil)
			end
			p.Anchored, p.CastShadow = false, false
			local lista: { Parte } = esculpidas[de] or {}
			local luz: string? = nil
			if p.Material == NEON then
				luz = if parecidos(p.Color, DE_FAMILIA) then "familia" elseif parecidos(p.Color, DE_RAREZA) then "rareza" else "suya"
			end
			table.insert(lista, { p = p, base = base, luz = luz })
			esculpidas[de] = lista
		end
	end
	Modelos.version += 1
end

export type Pegada = { p: BasePart, w: Weld, base: CFrame }
-- Pega a `base` la pieza `nombre` con su origen en `origen`, agrandada `k` veces (un número, o cuánto en cada lado). Devuelve la que
-- lleva la textura y todas sus partes (`base`: dónde va cada una respecto al origen). nil si esa pieza no ha llegado.
local function esculpida(m: Model, base: BasePart, origen: CFrame, nombre: string, veces: number | Vector3, familia: Color3?, rareza: Color3?): (BasePart?, { Pegada })
	local principal: BasePart?, partes = nil, {}
	local k = if type(veces) == "number" then Vector3.one * veces else veces
	for _, x in esculpidas[nombre] or {} :: { Parte } do
		local p = x.p:Clone()
		p.Size = x.p.Size * k
		p.Color = (if x.luz == "familia" then familia elseif x.luz == "rareza" then rareza else nil) or p.Color
		local lugar = CFrame.new(x.base.Position * k)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = base, p
		w.C0 = origen * lugar
		p.CFrame = base.CFrame * w.C0
		w.Parent = p
		p.Parent = m
		table.insert(partes, { p = p, w = w, base = lugar })
		principal = if x.luz == nil then p else principal
	end
	return principal, partes
end

-- Para lo que se arma en otro módulo (ver Estola): si ya llegó una pieza, y la misma función que la pega.
function Modelos.hay(nombre: string): boolean
	return esculpidas[nombre] ~= nil
end
Modelos.pega = esculpida

-- Mesa de trabajo: devuelve el modelo y la función que le pega piezas. `k` agranda todo. `en` = agregar a un modelo que ya existe.
local function taller(base: BasePart, nombre: string, origen: CFrame, k: number, en: Model?): (Model, Pon)
	local m = en or Instance.new("Model")
	m.Name = nombre
	return m, function(tam, cf, color, material, forma)
		local p = Instance.new("Part")
		p.Shape = forma or BLOQUE
		p.Size = tam * k
		p.Color = color
		p.Material = material or NEON
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Massless = true
		p.TopSurface, p.BottomSurface = LISA, LISA
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = base, p
		w.C0 = origen * CFrame.new(cf.Position * k) * cf.Rotation
		p.CFrame = base.CFrame * w.C0
		w.Parent = p
		p.Parent = m
		return p, w
	end
end

local function chispas(p: Instance, color: Color3, color2: Color3, tam: number, cuanto: number, que: string?)
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, que or Dibujo.CHISPA)
	e.Color = ColorSequence.new(color2, color)
	e.LightEmission = 0.9
	e.Size = NumberSequence.new(tam, 0)
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(0.5, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = cuanto
	e.Parent = p
end
-- Luz en la punta del arma: a media asta quedaba junto a la cara y la quemaba de blanco.
local function luzEnPunta(p: BasePart, color: Color3, rango: number, brillo: number)
	local a = Instance.new("Attachment")
	a.Position = V(0, 0, -p.Size.Z * 0.42)
	a.Parent = p
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = brillo
	l.Parent = a
end
-- Aro de luz que se queda pegado a una pieza (los anillos del Cosmos, la corona del Eclipse).
local function aroFijo(p: BasePart, giro: CFrame, radio: number, ancho: number, color: Color3)
	local anclas = {}
	for i = 0, 3 do
		anclas[i + 1] = Dibujo.ancla(giro * CFrame.Angles(0, i * math.pi / 2, 0) * P(0, 0, -radio) * CFrame.Angles(0, math.pi, 0), p)
	end
	for i = 1, 4 do
		Dibujo.viga(anclas[i], anclas[i % 4 + 1], radio * 0.5523, radio * 0.5523, ancho, ancho, color, color)
	end
end

-- ===== Armas ===== (color, color2, brillo de la rareza, qué tan despierta está). Devuelven la pieza que suelta chispas.
local acero, oro, cuero = rgb(74, 70, 78), rgb(206, 156, 70), rgb(70, 46, 34)
local ARMAS: { [string]: (Pon, Color3, Color3, Color3, number) -> Part } = {
	Espada = function(pon, c1, _, brillo, despierta)
		pon(V(0.3, 0.3, 1.3), P(0, 0, 0), cuero, CUERO)
		pon(V(0.34, 0.42, 0.42), P(0, 0, 0.75) * FILO, oro, METAL)
		for _, x in { -45, 45, 0 } do -- guarda en forma de sol
			pon(V(0.24, if x == 0 then 1.9 else 1.15, 0.24), P(0, 0, -0.8) * gira(x), oro, METAL)
		end
		pon(V(0.42, 0.5, 0.5), P(0, 0, -0.8) * FILO, brillo)
		pon(V(0.16, 0.78, 4.2), P(0, 0, -3.1), acero, METAL)
		pon(V(0.2, 0.18, 4), P(0, 0, -3.1), brillo)
		pon(V(0.1, 0.94, 3.6), P(0, 0, -3.2), c1)
		if despierta >= 1 then -- púas y filo más largo
			for _, y in { -0.5, 0.5 } do
				pon(V(0.18, 0.5, 0.5), P(0, y, -1.7) * FILO, oro, METAL)
			end
			pon(V(0.12, 0.5, 1.2), P(0, 0, -5.7), brillo)
		end
		return (pon(V(0.14, 0.55, 0.55), P(0, 0, -5.25) * FILO, c1))
	end,
	Lanza = function(pon, c1, _, brillo, despierta)
		pon(V(0.28, 0.28, 8), P(0, 0, -0.8), cuero, MADERA)
		for _, z in { 2.4, -1.4, -4.2 } do
			pon(V(0.4, 0.4, 0.3), P(0, 0, z), oro, METAL)
		end
		pon(V(0.34, 0.6, 0.6), P(0, 0, -4.8) * FILO, brillo)
		for _, y in { -1, 1 } do -- alas de la punta
			pon(V(0.18, 0.3, 1.5), P(0, y * 0.5, -5) * gira(y * 32), oro, METAL)
			if despierta >= 1 then
				pon(V(0.18, 0.26, 1.3), P(0, y * 0.62, -4.3) * gira(y * 42), brillo)
			end
		end
		pon(V(0.2, 0.7, 1.9), P(0, 0, -5.9), oro, METAL)
		pon(V(0.24, 0.2, 2), P(0, 0, -5.9), c1)
		return (pon(V(0.18, 0.5, 0.5), P(0, 0, -6.9) * FILO, c1))
	end,
	Martillo = function(pon, c1, c2, brillo, despierta)
		pon(V(0.4, 0.4, 5), P(0, 0, -1.6), cuero, MADERA)
		pon(V(0.5, 0.5, 0.4), P(0, 0, 0.9), oro, METAL)
		for _, y in { -1, 1 } do
			pon(V(2.1, 0.34, 2.2), P(0, y * 1.55, -4.4), oro, METAL)
			pon(V(2.02, 0.16, 2.12), P(0, y * 1.1, -4.4), brillo)
			if despierta >= 1 then
				pon(V(0.7, 0.9, 0.7), P(0, y * 2.1, -4.4) * gira(0, 45), brillo)
			end
		end
		for _, x in { -1, 1 } do -- sol grabado a cada lado
			pon(V(0.16, 1, 1), P(x * 0.98, 0, -4.4), c1)
			pon(V(0.18, 1, 1), P(x * 0.98, 0, -4.4) * FILO, c2)
		end
		return (pon(V(1.9, 3.4, 2), P(0, 0, -4.4), rgb(72, 70, 76), PIEDRA))
	end,
	-- Una de las dos: hoja curva y ancha que sale de un escarabajo de oro.
	Dagas = function(pon, c1, c2, brillo, despierta)
		pon(V(0.3, 0.34, 1.2), P(0, 0, 0.2), cuero, CUERO)
		pon(V(0.36, 0.46, 0.46), P(0, 0, 0.95) * FILO, oro, METAL)
		pon(V(0.46, 1.1, 0.7), P(0, 0, -0.7), oro, METAL) -- el escarabajo hace de guarda
		pon(V(0.52, 0.7, 0.5), P(0, 0, -0.75), c1)
		pon(V(0.56, 0.2, 0.52), P(0, 0, -0.75), brillo)
		for i, x in { { -1.4, 0.95, 0.02 }, { -2.05, 0.85, -0.05 }, { -2.65, 0.62, -0.18 } } do
			pon(V(0.16, x[2], 0.75), P(0, x[3], x[1]) * gira(-i * 5), acero, METAL)
			pon(V(0.12, x[2] * 0.3, 0.75), P(0, x[3] - x[2] * 0.4, x[1]) * gira(-i * 5), c1)
		end
		if despierta >= 1 then -- las alas se abren hacia la hoja
			for _, y in { -1, 1 } do
				pon(V(0.12, 0.42, 1.5), P(0, y * 0.72, -1.45) * gira(y * 26), if y < 0 then c1 else c2)
			end
		end
		return (pon(V(0.14, 0.4, 0.7), P(0, -0.3, -3.1) * gira(-18), c1))
	end,
	-- Uno de los dos: puño de granito azul con su corazón de ámbar en el dorso. Los nudillos van hacia -Z.
	Punos = function(pon, _, c2, brillo, despierta)
		local granito, claro, bronce = rgb(36, 54, 96), rgb(76, 114, 180), rgb(162, 116, 58)
		pon(V(2.2, 2, 1.7), P(0, 0, 0.1), granito, PIEDRA)
		for i = 0, 3 do -- los nudillos
			pon(V(0.52, 1.6, 0.8), P(-0.81 + i * 0.54, -0.12, -1), if i % 2 == 0 then claro else granito, PIEDRA)
		end
		pon(V(2.1, 0.18, 0.7), P(0, 0.76, -0.95), rgb(234, 246, 255)) -- escarcha
		pon(V(1.9, 1.7, 0.9), P(0, 0, 1.35), rgb(106, 74, 44), METAL)
		pon(V(2.06, 1.86, 0.24), P(0, 0, 1.62), bronce, METAL)
		if despierta >= 1 then -- cristales de ámbar en el dorso
			for _, x in { -0.62, 0.62 } do
				pon(V(0.34, 0.95, 0.34), P(x, 1.25, 0.2) * gira(-22, 0, -x * 34), c2)
			end
		end
		return (pon(V(0.8, 0.3, 0.8), P(0, 1.02, 0.1), brillo))
	end,
	-- Espada larga blanca: la guarda es un sol que amanece.
	Tridente = function(pon, c1, c2, brillo, despierta)
		local nacar, sombra = rgb(214, 228, 248), rgb(132, 150, 190)
		pon(V(0.3, 0.3, 6), P(0, 0, -0.2), sombra, METAL)
		for _, z in { -0.9, 0.9 } do -- la cinta junto a la mano
			pon(V(0.36, 0.36, 0.24), P(0, 0, z), c2)
		end
		pon(V(0.5, 0.52, 0.5), P(0, 0, 2.8) * FILO, nacar, METAL)
		pon(V(0.44, 1.3, 0.5), P(0, 0, -2.85), sombra, METAL) -- la concha, en dos escalones
		pon(V(0.52, 2.36, 0.62), P(0, 0, -3.4), nacar, METAL)
		pon(V(0.62, 0.44, 0.44), P(0, 0, -3.36) * FILO, brillo)
		for i = -1, 1 do -- las tres puntas, parejas
			local largo = if i == 0 then 1.7 else 1.4
			pon(V(0.24, 0.5, largo), P(0, i * 0.92, -3.7 - largo / 2), nacar, METAL)
			pon(V(0.3, 0.12, largo * 0.8), P(0, i * 0.92, -3.7 - largo / 2), c1)
		end
		if despierta >= 1 then -- el coral que le creció
			for _, y in { -1, 1 } do
				pon(V(0.36, 0.34, 1), P(0, y * 1.3, -3.5) * gira(y * -24), c1)
				pon(V(0.32, 0.3, 0.6), P(0, y * 0.78, -2.6) * gira(y * 40), c2)
			end
		end
		return (pon(V(0.2, 0.36, 0.36), P(0, 0, -5.4) * FILO, c1))
	end,
	Alba = function(pon, c1, c2, brillo, despierta)
		local dorado = rgb(236, 184, 82)
		pon(V(0.27, 0.34, 1.5), P(0, 0, 0.05), rgb(238, 230, 214), CUERO)
		for i = 0, 2 do
			pon(V(0.34, 0.38, 0.1), P(0, 0, -0.42 + i * 0.45), dorado, METAL)
		end
		pon(V(0.24, 0.66, 0.66), P(0, 0, 1), dorado, METAL, CIL)
		pon(V(0.28, 0.34, 0.34), P(0, 0, 1), brillo, NEON, CIL)
		pon(V(0.3, 1.2, 1.2), P(0, 0, -0.95), dorado, METAL, CIL)
		pon(V(0.34, 0.8, 0.8), P(0, 0, -0.95), c2, NEON, CIL)
		for i = -3, 3 do -- rayos
			if i ~= 0 then
				local largo = if i % 2 == 0 then 1.3 else 0.9
				pon(V(0.18, 0.2, largo), P(0, 0, -0.95) * gira(i * 28) * P(0, 0, -0.5 - largo / 2), dorado, METAL)
			end
		end
		if despierta >= 1 then -- alas de luz
			for _, y in { -1, 1 } do
				for k = 0, 2 do
					pon(V(0.12, 0.26, 1.7 - k * 0.35), P(0, y * (1.5 + k * 0.12), -0.9 + k * 0.42) * gira(y * (62 + k * 16)), if k == 0 then brillo else c1)
				end
			end
		end
		pon(V(0.16, 0.74, 5), P(0, 0, -3.95), rgb(248, 244, 234), METAL)
		pon(V(0.2, 0.17, 4.9), P(0, 0, -3.9), c2)
		pon(V(0.1, 0.9, 4.5), P(0, 0, -3.95), c1)
		return (pon(V(0.14, 0.54, 0.54), P(0, 0, -6.45) * FILO, c1))
	end,
	-- Arco: los brazos van hacia ±Z y la cuerda queda hacia +Y (hacia quien dispara).
	Arco = function(pon, c1, c2, brillo, despierta)
		local azul, dorado = rgb(30, 58, 104), rgb(232, 176, 62)
		pon(V(0.34, 0.42, 1.2), P(0, 0, 0), azul, CUERO)
		for _, lado in { -1, 1 } do
			local y, z = 0, 0.55
			for k, ang in { 10, 22, 36, 50, 30, -24 } do
				local a = math.rad(ang)
				local cf = P(0, y + math.sin(a) * 0.26, lado * (z + math.cos(a) * 0.26)) * gira(-lado * ang)
				pon(V(0.32 - k * 0.025, 0.5 - k * 0.05, 0.6), cf, if k % 2 == 0 then azul else dorado, METAL)
				if k == 2 or k == 4 then
					pon(V(0.34 - k * 0.025, 0.14, 0.4), cf, c2)
				end
				y += math.sin(a) * 0.52
				z += math.cos(a) * 0.52
			end
			pon(V(0.2, 0.3, 0.3), P(0, y, lado * z) * FILO, brillo)
			for k = 0, if despierta >= 1 then 2 else 1 do -- plumas de halcón
				pon(V(0.12 + k * 0.02, 0.26, 1.15 - k * 0.2), P(0, -0.38 - k * 0.1, lado * (0.95 + k * 0.34)) * gira(lado * (16 + k * 15)), if k == 2 then c1 else dorado, if k == 2 then NEON else METAL)
			end
			pon(V(0.05, 0.05, z + 0.05), P(0, 1.03, lado * z / 2), c2)
		end
		pon(V(0.24, 0.95, 0.95), P(0, -0.3, 0), dorado, METAL, CIL)
		return (pon(V(0.3, 0.44, 0.44), P(0, -0.32, 0) * FILO, c1))
	end,
	-- Guadaña: la hoja sale hacia -Y al final del asta y su punta regresa hacia la mano.
	Guadana = function(pon, c1, c2, brillo, despierta)
		local negro, hierro, hueso = rgb(30, 25, 38), rgb(52, 46, 62), rgb(208, 198, 182)
		pon(V(0.28, 0.28, 4.3), P(0, 0, 1.2), negro, MADERA)
		pon(V(0.26, 0.26, 3.7), P(0, 0.03, -2.6), negro, MADERA)
		for i, z in { 3.35, 0.95, -0.95, -3.3 } do
			pon(V(0.4, 0.4, 0.22), P(0, 0, z), if i % 2 == 0 then brillo else hueso, if i % 2 == 0 then NEON else METAL)
		end
		pon(V(0.24, 0.36, 0.36), P(0, 0, 3.55) * FILO, hueso, METAL)
		-- calavera donde nace la hoja
		local craneo = pon(V(0.86, 0.86, 0.86), P(0, 0.08, -4.35), hueso, LISO, BOLA)
		pon(V(0.46, 0.34, 0.5), P(0, -0.1, -4.75), hueso, LISO)
		for _, x in { -1, 1 } do
			pon(V(0.2, 0.2, 0.2), P(x * 0.32, 0.12, -4.62), c2, NEON, BOLA)
			pon(V(0.12, 0.12, 0.8), P(x * 0.34, 0.5, -4.2) * gira(40, x * 20), hierro, METAL)
		end
		local y, z, ang = -0.2, -4.35, -6
		for k = 0, 7 do
			local a = math.rad(ang)
			local ancho = 1 - k * 0.11
			local cf = P(0, y - math.cos(a) * 0.31, z + math.sin(a) * 0.31) * gira(-ang)
			pon(V(0.14, 0.74, ancho), cf, hierro, METAL)
			pon(V(0.08, 0.74, 0.16), cf * P(0, 0, ancho / 2), c1)
			if despierta >= 1 and k % 2 == 1 and k < 7 then -- dientes en el lomo
				pon(V(0.12, 0.34, 0.34), cf * P(0, 0, -ancho / 2) * FILO, brillo)
			end
			y -= math.cos(a) * 0.62
			z += math.sin(a) * 0.62
			ang += 11
		end
		pon(V(0.1, 0.3, 0.3), P(0, y, z) * FILO, c1)
		return craneo
	end,
	-- Katana con una cabeza de dragón que escupe la hoja.
	Dragon = function(pon, c1, c2, brillo, despierta)
		local noche, dorado, jade = rgb(18, 42, 52), rgb(224, 180, 86), rgb(30, 118, 112)
		pon(V(0.28, 0.36, 1.7), P(0, 0, 0.1), noche, CUERO)
		for i = 0, 3 do
			pon(V(0.31, 0.2, 0.2), P(0, 0, -0.5 + i * 0.4) * FILO, dorado, METAL)
		end
		pon(V(0.34, 0.42, 0.24), P(0, 0, 1.02), dorado, METAL)
		pon(V(0.07, 0.9, 0.07), P(0, -0.45, 1.2) * gira(-20), c1) -- borla
		pon(V(0.2, 0.3, 0.2), P(0, -0.95, 1.36) * gira(-20), brillo)
		pon(V(0.16, 1.05, 1.05), P(0, 0, -0.8) * AL_FRENTE, dorado, METAL, CIL)
		pon(V(0.18, 0.7, 0.7), P(0, 0, -0.82) * AL_FRENTE, jade, METAL, CIL)
		-- cabeza: mandíbulas abiertas, ojos, cuernos y bigotes
		pon(V(0.46, 0.34, 0.8), P(0, 0.32, -1.25) * gira(8), jade, METAL)
		pon(V(0.4, 0.2, 0.66), P(0, -0.34, -1.2) * gira(-10), jade, METAL)
		for _, x in { -1, 1 } do
			pon(V(0.12, 0.14, 0.18), P(x * 0.22, 0.42, -1.36), brillo)
			pon(V(0.1, 0.1, 0.75), P(x * 0.2, 0.62, -0.75) * gira(24, x * 12), dorado, METAL)
			pon(V(0.05, 0.05, 0.8), P(x * 0.34, 0.1, -1.4) * gira(-14, x * -34), c1)
		end
		local y, z, ang = 0, -1.35, 0
		local punta: Part? = nil
		for k = 0, 6 do
			local a = math.rad(ang)
			local cf = P(0, y + math.sin(a) * 0.42, z - math.cos(a) * 0.42) * gira(ang)
			pon(V(0.13, 0.46 - k * 0.022, 0.92), cf, rgb(208, 230, 232), METAL)
			punta = pon(V(0.09, 0.15, 0.94), cf * P(0, -0.27, 0), c1)
			if despierta >= 1 and k > 0 and k < 6 then -- escamas en el lomo
				pon(V(0.1, 0.26, 0.26), cf * P(0, 0.27, 0) * FILO, if k % 2 == 0 then brillo else c2)
			end
			y += math.sin(a) * 0.84
			z -= math.cos(a) * 0.84
			ang += 3.4
		end
		pon(V(0.11, 0.3, 0.3), P(0, y, z) * gira(ang + 45), c1)
		return punta :: Part
	end,
}

-- ===== Armas conjuradas ===== : la que cada poder forma en la mano derecha. Mismas reglas que las armas.
local CONJUROS: { [string]: (Pon, Color3, Color3, Color3, number) -> Part } = {
	-- Hoja que ondula como una llama, con guarda de cuernos de carbón.
	Fuego = function(pon, c1, c2, brillo, despierta)
		local carbon = rgb(40, 27, 27)
		pon(V(0.32, 0.34, 1.3), P(0, 0, 0), carbon, PIEDRA)
		pon(V(0.36, 0.44, 0.44), P(0, 0, 0.78) * FILO, c1)
		for _, y in { -1, 1 } do
			pon(V(0.3, 1.05, 0.34), P(0, y * 0.52, -0.82) * gira(y * 26), carbon, PIEDRA)
			pon(V(0.2, 0.62, 0.22), P(0, y * 1.08, -1.24) * gira(y * 58), c1)
			if despierta >= 1 then -- lenguas de fuego a los lados
				pon(V(0.12, 0.3, 1.5), P(0, y * 0.74, -2.5) * gira(y * 24), brillo)
			end
		end
		pon(V(0.42, 0.52, 0.52), P(0, 0, -0.82) * FILO, brillo)
		for k = 0, 5 do
			local lado = if k % 2 == 0 then 1 else -1
			local ancho = 1.02 - k * 0.11
			local cf = P(0, lado * 0.12, -1.55 - k * 0.74) * gira(lado * 13)
			pon(V(0.1, ancho, 0.9), cf, c1)
			pon(V(0.17, ancho * 0.44, 0.94), cf, c2)
		end
		return (pon(V(0.13, 0.42, 1.05), P(0, 0.08, -6.1) * gira(-8), c2))
	end,
	-- Lanza de cristal con la punta de un solo carámbano.
	Hielo = function(pon, c1, c2, brillo, despierta)
		pon(V(0.26, 0.26, 7), P(0, 0, -0.5), c1, VIDRIO)
		pon(V(0.12, 0.12, 6.9), P(0, 0, -0.5), c2)
		for i, z in { 2.9, 1.1, -1.2, -3.1 } do
			pon(V(0.44, 0.44, 0.44), P(0, 0, z) * gira(45, 0, 45), if i % 2 == 0 then brillo else c2, if i % 2 == 0 then NEON else VIDRIO)
		end
		for _, y in { -1, 1 } do -- esquirlas que abrazan la punta
			pon(V(0.2, 0.36, 1.9), P(0, y * 0.62, -4.5) * gira(y * 24), c2, VIDRIO)
			pon(V(0.14, 0.2, 1.3), P(0, y * 0.42, -3.7) * gira(y * 40), c1)
			if despierta >= 1 then
				pon(V(0.2, 0.3, 1.5), P(y * 0.5, 0, -4.2) * gira(0, -y * 34), brillo)
			end
		end
		pon(V(0.36, 0.92, 2.2), P(0, 0, -5.3), c1, VIDRIO)
		pon(V(0.4, 0.32, 2.4), P(0, 0, -5.46), c2)
		return (pon(V(0.24, 0.66, 0.66), P(0, 0, -6.6) * FILO, c1))
	end,
	-- Una hoja de plátano hecha espada, con una flor por guarda.
	Jungla = function(pon, c1, c2, brillo, despierta)
		local honda = c1:Lerp(NEGRO, 0.45)
		pon(V(0.32, 0.36, 1.5), P(0, 0, 0.15), rgb(104, 122, 60), MADERA)
		for i = 0, 4 do -- los pétalos
			pon(V(0.3, 0.62, 0.62), P(0, 0, -0.8) * gira(i * 72) * P(0, 0.44, 0), c2, LISO)
		end
		pon(V(0.46, 0.46, 0.46), P(0, 0, -0.8) * FILO, brillo)
		for i, x in { { -1.75, 1.05 }, { -2.7, 1.5 }, { -3.7, 1.45 }, { -4.65, 1.05 } } do
			pon(V(0.12 + i % 2 * 0.03, x[2], 1.06), P(0, 0, x[1]) * gira(i * 3 - 7), if i % 2 == 0 then honda else c1:Lerp(NEGRO, 0.2), PASTO)
		end
		pon(V(0.2, 0.14, 4.6), P(0, 0.05, -3.2), c1) -- el nervio
		if despierta >= 1 then -- florecitas en el lomo
			for i = 0, 2 do
				pon(V(0.34, 0.42, 0.42), P(0, 0.72 - i * 0.08, -2.2 - i * 1.1) * FILO, c2)
			end
		end
		return (pon(V(0.16, 0.5, 0.9), P(0, -0.06, -5.5) * gira(-8), c1))
	end,
	-- Hoja de agua que se levanta como una ola, con una concha por guarda.
	Marea = function(pon, c1, c2, brillo, despierta)
		local nacar, coral = rgb(238, 214, 220), rgb(236, 120, 128)
		pon(V(0.28, 0.3, 1.4), P(0, 0, 0.15), coral, PIEDRA)
		pon(V(0.4, 0.5, 0.5), P(0, 0, 0.95) * FILO, nacar, METAL)
		for i = -2, 2 do -- la concha
			pon(V(0.34 + i % 2 * 0.04, 0.34, 0.9), P(0, i * 0.3, -0.85) * gira(i * 16), if i % 2 == 0 then nacar else coral, METAL)
		end
		pon(V(0.4, 0.4, 0.4), P(0, 0, -0.7) * FILO, brillo)
		for i, x in { { -1.7, 1.15, 0 }, { -2.7, 1.2, 0.1 }, { -3.65, 1, 0.12 }, { -4.45, 0.7, -0.02 } } do
			pon(V(0.18 + i % 2 * 0.03, x[2], 1.1), P(0, x[3], x[1]) * gira(4 - i * 5), if i % 2 == 0 then c1:Lerp(NEGRO, 0.2) else c1)
			pon(V(0.26, 0.2, 1.1), P(0, x[3] - x[2] * 0.5, x[1]) * gira(4 - i * 5), c2) -- la espuma del filo
		end
		if despierta >= 1 then
			for _, y in { -1, 1 } do
				pon(V(0.2, 0.26, 1.3), P(0, y * 0.85, -1.3) * gira(y * 40), brillo)
			end
		end
		return (pon(V(0.16, 0.44, 0.8), P(0, -0.34, -5) * gira(-30), c2))
	end,
	-- La manecilla de un reloj enorme, hecha espada: dos guías, un rombo ancho y la punta de lanza.
	Tiempo = function(pon, c1, c2, brillo, despierta)
		local rosa, noche = rgb(206, 138, 118), rgb(52, 48, 112)
		pon(V(0.32, 0.36, 1.3), P(0, 0, 0.15), noche, CUERO)
		pon(V(0.4, 0.5, 0.5), P(0, 0, 0.95) * FILO, rgb(238, 226, 214), METAL)
		pon(V(0.42, 0.62, 0.62), P(0, 0, -0.75) * FILO, rosa, METAL)
		pon(V(0.46, 0.34, 0.34), P(0, 0, -0.75) * FILO, brillo)
		for _, y in { -0.26, 0.26 } do -- las guías que la abrazan
			pon(V(0.26, 0.18, 1.5), P(0, y, -1.75), rosa, METAL)
		end
		pon(V(0.14, 0.2, 4.4), P(0, 0, -3.3), c1)
		pon(V(0.24, 1.02, 1.02), P(0, 0, -3.9) * FILO, rosa, METAL)
		pon(V(0.2, 0.5, 1.3), P(0, 0, -4.7), rosa, METAL)
		if despierta >= 1 then -- la manecilla corta asoma por el lomo, con su hora
			pon(V(0.12, 0.24, 1.5), P(0, 0.62, -2.5) * gira(24), c2)
			pon(V(0.18, 0.4, 0.4), P(0, 0.98, -3.2) * FILO, brillo)
		end
		return (pon(V(0.18, 0.42, 0.42), P(0, 0, -5.4) * FILO, c1))
	end,
	-- Una pluma de quetzal hecha espada: el nervio de luz, barbas que se enciman y la punta coral; sale de la boca de una serpiente de oro.
	Serpiente = function(pon, c1, c2, brillo, despierta)
		local oro, selva = rgb(214, 160, 62), rgb(24, 128, 92)
		pon(V(0.32, 0.36, 1.3), P(0, 0, 0.15), rgb(14, 96, 104), CUERO)
		pon(V(0.4, 0.5, 0.5), P(0, 0, 0.95) * FILO, brillo)
		pon(V(0.5, 0.56, 0.8), P(0, 0.14, -0.85), oro, METAL)
		pon(V(0.44, 0.2, 0.7), P(0, -0.3, -0.95) * gira(14), oro, METAL)
		pon(V(0.54, 0.16, 0.18), P(0, 0.26, -0.9), rgb(255, 180, 60))
		for i, x in { { -1.75, 1 }, { -2.65, 1.36 }, { -3.55, 1.28 }, { -4.35, 0.9 } } do
			pon(V(0.12 + i % 2 * 0.03, x[2], 1.04), P(0, 0.04 * i, x[1]) * gira(i * 2 - 4), if i % 2 == 0 then selva else c1:Lerp(NEGRO, 0.18), PASTO)
		end
		pon(V(0.2, 0.14, 3.9), P(0, 0.1, -3), c1)
		if despierta >= 1 then -- tres plumitas echadas hacia atrás
			for i = -1, 1 do
				pon(V(0.16 + i * 0.03, 0.26, 1), P(0, 0.7, -0.5 + i * 0.3) * gira(-46 + i * 14), if i == 0 then c2 else brillo) -- (de distinto grueso: iguales parpadearían)
			end
		end
		return (pon(V(0.17, 0.52, 0.9), P(0, 0.26, -5.1) * gira(10), c2))
	end,
	-- Un relámpago tieso: zigzag hacia adelante y hacia atrás de la empuñadura.
	Rayo = function(pon, c1, c2, brillo, despierta)
		pon(V(0.32, 0.36, 1.2), P(0, 0, 0), rgb(48, 44, 82), METAL)
		for _, z in { -0.66, 0.66 } do
			pon(V(0.44, 0.52, 0.18), P(0, 0, z), c2, METAL)
		end
		for _, lado in { -1, 1 } do
			local y, z = 0, lado * 0.72
			for k = 1, if lado < 0 then 5 else 3 do
				local largo = if lado < 0 then 1.3 - k * 0.08 else 0.85
				local ang = if k == 1 then 14 elseif k % 2 == 0 then -30 else 30
				local a = math.rad(ang)
				local dy, dz = math.sin(a) * largo, lado * math.cos(a) * largo
				local cf = P(0, y + dy / 2, z + dz / 2) * gira(-lado * ang)
				local ancho = 0.52 - k * 0.06
				pon(V(0.18, ancho, largo + 0.16), cf, c1)
				pon(V(0.24, ancho * 0.42, largo + 0.14), cf, BLANCO)
				if k == 2 or (k == 4 and despierta >= 1) then -- ramita que se escapa
					pon(V(0.12, 0.16, 0.9), P(0, y + 0.4, z + lado * 0.3) * gira(-lado * 48), if despierta >= 1 then brillo else c2)
				end
				y += dy
				z += dz
			end
		end
		return (pon(V(0.16, 0.34, 1.3), P(0, 0.42, -6.5) * gira(-12), c2))
	end,
	-- Guantelete de roca: nudillos, vetas encendidas y una runa en el dorso.
	Runas = function(pon, c1, c2, brillo, despierta)
		local roca, clara = rgb(66, 68, 80), rgb(108, 110, 124)
		pon(V(1.75, 1.35, 1.9), P(0, -0.35, 0), roca, PIEDRA)
		pon(V(1.82, 0.16, 1.97), P(0, -0.55, 0), c1)
		for i = 0, 3 do
			pon(V(1.3, 0.55, 0.42), P(0.12, -1.15, -0.72 + i * 0.48), clara, PIEDRA)
		end
		pon(V(0.55, 1, 0.6), P(-0.72, -0.6, -0.78) * gira(0, 0, 14), clara, PIEDRA)
		pon(V(0.14, 0.86, 0.86), P(0.9, -0.2, 0) * FILO, c1)
		pon(V(0.2, 0.42, 0.42), P(0.9, -0.2, 0) * FILO, c2)
		pon(V(1.5, 1.35, 1.5), P(0, 1.05, 0), roca, PIEDRA) -- el antebrazo
		pon(V(1.6, 0.16, 1.6), P(0, 1.05, 0), c1)
		pon(V(1.8, 0.34, 1.8), P(0, 1.72, 0), clara, PIEDRA)
		if despierta >= 1 then -- picos de cristal en el codo y los nudillos
			for _, z in { -0.5, 0.5 } do
				pon(V(0.4, 1.3, 0.4), P(0.85, 1.7, z) * gira(-z * 30, 0, -34), brillo)
				pon(V(0.3, 0.6, 0.3), P(0.2, -1.55, z), brillo)
			end
		end
		return (pon(V(1.2, 0.2, 1.75), P(0.12, -0.92, 0), c2))
	end,
	-- Khopesh: la espada curva de los faraones, con el filo encendido.
	Maldicion = function(pon, c1, c2, brillo, despierta)
		local bronce, oscuro = rgb(186, 138, 62), rgb(36, 46, 34)
		pon(V(0.3, 0.36, 1.3), P(0, 0, 0.05), oscuro, CUERO)
		for i = 0, 2 do
			pon(V(0.35, 0.42, 0.12), P(0, 0, -0.42 + i * 0.44), bronce, METAL)
		end
		pon(V(0.4, 0.5, 0.36), P(0, 0, 0.86), bronce, METAL)
		pon(V(0.3, 0.3, 0.3), P(0, 0, 1.08), c1, NEON, BOLA)
		pon(V(0.34, 1.05, 0.26), P(0, 0, -0.74), bronce, METAL)
		pon(V(0.2, 0.36, 1.2), P(0, 0, -1.4), bronce, METAL)
		local y, z, ang = 0, -1.9, -46
		local punta: Part? = nil
		for k = 0, 6 do
			local a = math.rad(ang)
			local cf = P(0, y + math.sin(a) * 0.36, z - math.cos(a) * 0.36) * gira(ang)
			pon(V(0.17, 0.62 - math.abs(k - 3) * 0.05, 0.84), cf, bronce, METAL)
			punta = pon(V(0.1, 0.2, 0.86), cf * P(0, -0.34, 0), c1)
			if k == 3 then -- ojo del faraón
				pon(V(0.24, 0.26, 0.26), cf * FILO, brillo)
			elseif despierta >= 1 and k % 2 == 0 then
				pon(V(0.12, 0.3, 0.3), cf * P(0, 0.32, 0) * FILO, c2)
			end
			y += math.sin(a) * 0.72
			z -= math.cos(a) * 0.72
			ang += 17
		end
		pon(V(0.12, 0.42, 0.42), P(0, y, z) * gira(ang) * FILO, c1)
		return punta :: Part
	end,
	-- Tres garras negras con filo violeta que salen de un puño de sombra.
	Sombra = function(pon, c1, c2, brillo, despierta)
		local noche = rgb(13, 8, 20)
		pon(V(1.35, 1.2, 1.35), P(0, 0.05, 0), noche, LISO)
		pon(V(1.42, 0.16, 1.42), P(0, 0.42, 0), c1)
		pon(V(0.14, 0.62, 0.62), P(0.7, -0.05, 0) * FILO, if despierta >= 1 then brillo else c1)
		local punta: Part? = nil
		for i = -1, 1 do
			local largo = if i == 0 then 1.3 else 1.1
			local y, z, ang = 0.05, -0.5, 16
			for k = 0, 3 do
				local a = math.rad(ang)
				local cf = P(i * (0.42 + k * 0.058), y + math.sin(a) * largo / 2, z - math.cos(a) * largo / 2) * gira(ang)
				pon(V(0.2 - k * 0.03, 0.42 - k * 0.09, largo + 0.1), cf, noche, LISO)
				punta = pon(V(0.12 - k * 0.015, 0.15 - k * 0.015, largo + 0.12), cf * P(0, -0.24 + k * 0.045, 0), c1)
				y += math.sin(a) * largo
				z -= math.cos(a) * largo
				ang -= 17
			end
			if despierta >= 1 then -- espinas sobre los nudillos
				pon(V(0.16, 0.7, 0.24), P(i * 0.42, 0.85, -0.45) * gira(-24), c2)
			end
		end
		return punta :: Part
	end,
	-- Un aro de cuchillas con un planeta flotando en medio.
	Cosmos = function(pon, c1, c2, brillo, despierta)
		local noche, plata = rgb(24, 18, 52), rgb(186, 196, 230)
		local centro = P(0, 0, -1.95)
		local planeta = pon(V(1, 1, 1), centro, rgb(255, 214, 150), LISO, BOLA)
		pon(V(1.12, 1.12, 1.12), centro, c2, CAMPO, BOLA)
		aroFijo(planeta, gira(24, 0, 34), 0.86, 0.22, rgb(255, 230, 120))
		aroFijo(planeta, DE_PIE, 2.06, 0.5, c1)
		for i = 0, 7 do
			local cf = centro * gira(i * 45)
			pon(V(if i % 2 == 0 then 0.28 else 0.24, 1.32, 0.42), cf * P(0, 0, -1.6), if i % 2 == 0 then noche else plata, METAL)
			if i ~= 4 then -- la cuchilla que quedaría en la mano
				pon(V(0.12, 0.62, 0.62), cf * P(0, 0, -1.95) * FILO, if i % 2 == 0 then c1 elseif despierta >= 1 then brillo else c2)
			end
		end
		pon(V(0.36, 0.44, 1), P(0, 0, -0.15), noche, CUERO)
		return planeta
	end,
}

-- ===== Poderes ===== : su reliquia flota sobre la mano. `t` = tamaño.
local PODERES: { [string]: (Pon, Color3, Color3, number) -> Part } = {
	Hielo = function(pon, c1, c2, t)
		for i = 0, 5 do -- racimo de cristales
			local cf = gira(i * 57, i * 83, i * 31)
			pon(V(0.34, 1.5 - (i % 3) * 0.3, 0.34) * t, cf, if i % 2 == 0 then c1 else c2, if i % 2 == 0 then NEON else VIDRIO)
		end
		return (pon(V(0.7, 0.7, 0.7) * t, gira(45, 0, 35), c2, VIDRIO))
	end,
	Jungla = function(pon, c1, c2, t) -- una semilla partida de la que asoma una flor
		pon(V(1, 0.8, 1) * t, P(0, -0.24 * t, 0), rgb(116, 78, 46), MADERA, BOLA)
		pon(V(0.24, 0.6, 0.24) * t, P(0, 0.32 * t, 0), c1)
		pon(V(0.7, 0.16, 0.7) * t, P(0, 0.62 * t, 0), c2, LISO)
		return (pon(V(0.5, 0.3, 0.5) * t, P(0, 0.72 * t, 0) * gira(0, 45), c2))
	end,
	Marea = function(pon, c1, c2, t) -- un caracol de mar que gotea luz
		for i = 0, 3 do
			pon(V(0.95 - i * 0.2, 0.3, 0.95 - i * 0.2) * t, P(0.06 * i, 0.24 * i * t, 0.05 * i) * gira(0, i * 28), if i % 2 == 0 then rgb(244, 224, 226) else rgb(232, 150, 158), LISO)
		end
		pon(V(0.44, 0.3, 0.3) * t, P(0, 0, -0.5 * t), c2)
		return (pon(V(0.8, 0.5, 0.9) * t, P(0, -0.16 * t, -0.1), c1))
	end,
	Tiempo = function(pon, c1, c2, t) -- un reloj de arena
		for _, y in { -1, 1 } do
			pon(V(1.1, 0.2, 0.94) * t, P(0, y * 0.72 * t, 0), rgb(238, 226, 214), METAL)
			pon(V(0.72, 0.34, 0.7) * t, P(0, y * 0.45 * t, 0), if y < 0 then c1 else c2:Lerp(BLANCO, 0.5), if y < 0 then NEON else VIDRIO)
			pon(V(0.14, 1.3, 0.14) * t, P(y * 0.46 * t, 0, 0), rgb(52, 48, 112), METAL)
		end
		return (pon(V(0.3, 0.62, 0.3) * t, P(0, 0, 0), c1))
	end,
	Serpiente = function(pon, c1, c2, t) -- un huevo con su banda de oro y una crestita de plumas
		pon(V(0.94, 1.24, 0.94) * t, P(0, 0, 0), rgb(26, 150, 160), LISO, BOLA)
		pon(V(0.98, 0.24, 0.98) * t, P(0, -0.08 * t, 0), rgb(214, 160, 62), METAL, BOLA)
		for i = -1, 1 do
			pon(V(0.14, 0.44, 0.14) * t, P(i * 0.16 * t, 0.72 * t, 0) * gira(0, 0, -i * 24), if i == 0 then c1 else c2)
		end
		return (pon(V(0.5, 0.14, 0.2) * t, P(0, 0.22 * t, -0.42 * t), rgb(255, 190, 80)))
	end,
	Rayo = function(pon, c1, c2, t)
		local p = pon(V(0.8, 0.8, 0.8) * t, P(0, 0, 0), BLANCO, NEON, BOLA)
		pon(V(1.2, 1.2, 1.2) * t, P(0, 0, 0), c1, CAMPO, BOLA)
		aroFijo(p, gira(18, 0, 24), 0.95 * t, 0.16, c1)
		aroFijo(p, gira(-60, 0, 40), 1.1 * t, 0.12, c2)
		return p
	end,
	Runas = function(pon, c1, _, t)
		local cf = gira(35, 45)
		pon(V(1.08, 0.3, 1.08) * t, cf, c1)
		pon(V(0.3, 1.08, 1.08) * t, cf, c1)
		return (pon(V(1, 1, 1) * t, cf, rgb(70, 72, 84), PIEDRA))
	end,
	Maldicion = function(pon, c1, _, t)
		pon(V(0.62, 0.34, 0.5) * t, P(0, 0.52 * t, -0.2), rgb(200, 190, 150), LISO)
		for _, x in { -0.24, 0.24 } do
			pon(V(0.36, 0.36, 0.36) * t, P(x * t, -0.02, -0.4 * t), rgb(20, 30, 16), LISO, BOLA)
			pon(V(0.18, 0.18, 0.18) * t, P(x * t, -0.02, -0.52 * t), c1, NEON, BOLA)
		end
		return (pon(V(1.1, 1.1, 1.1) * t, P(0, 0, 0), rgb(214, 206, 170), LISO, BOLA))
	end,
	Sombra = function(pon, c1, _, t) -- un eclipse: disco negro con corona
		local p = pon(V(1, 1, 1) * t, P(0, 0, 0), rgb(10, 6, 16), LISO, BOLA)
		pon(V(1.3, 1.3, 1.3) * t, P(0, 0, 0), c1, CAMPO, BOLA)
		aroFijo(p, gira(80, 0, 10), 0.72 * t, 0.26, c1)
		aroFijo(p, gira(80, 0, 10), 0.62 * t, 0.1, BLANCO)
		return p
	end,
	Cosmos = function(pon, c1, c2, t) -- agujero negro con anillos de colores
		local p = pon(V(0.95, 0.95, 0.95) * t, P(0, 0, 0), NEGRO, LISO, BOLA)
		for i, color in { c1, c2, rgb(255, 230, 90) } do
			aroFijo(p, gira(20 + i * 6, 0, 18 - i * 5), (0.72 + i * 0.2) * t, 0.2, color)
		end
		return p
	end,
}
local function poderNormal(pon: Pon, c1: Color3, c2: Color3, t: number): Part
	pon(Vector3.one * 1.6 * t, P(0, 0, 0), c2, CAMPO, BOLA)
	return (pon(Vector3.one * 1.1 * t, P(0, 0, 0), c1, NEON, BOLA))
end

-- Lo que flota sobre la palma izquierda: la reliquia del poder. Devuelve los cristales que giran a su alrededor (con rework).
local PALMA = P(0, -0.55, -1.05)
local function orbe(m: Model, palma: BasePart, familia: string, brillo: Color3, despierta: number): { Satelite }
	local c1, c2 = Habilidades.colores(familia, despierta)
	local t = 0.68 + despierta * 0.14
	local _, pon = taller(palma, "EnMano", PALMA, 1, m)
	local satelites: { Satelite } = {}
	local gema, partes = esculpida(m, palma, PALMA, "Gema" .. familia, 0.84 + despierta * 0.12, c1, brillo)
	for _, x in partes do
		table.insert(satelites, { w = x.w, radio = 0, fase = 0, centro = PALMA, base = x.base })
	end
	local bola: BasePart = gema or (PODERES[familia] or poderNormal)(pon, c1, c2, t)
	local llama = familia == "Fuego" or familia == "Maldicion"
	chispas(bola, c1, c2, if llama then 0.8 else 0.5, 10 + despierta * 5, if llama then LLAMA else nil)
	for i = 1, despierta * 3 do
		local _, w = pon(V(0.2, 0.2, 0.2) * (1 + despierta * 0.2), P(0, 0, 0), if i % 2 == 0 then c1 else brillo)
		table.insert(satelites, { w = w, radio = 0.95 + despierta * 0.2, fase = i / (despierta * 3) * math.pi * 2, centro = PALMA })
	end
	return satelites
end

-- Lo que suelta una reliquia en su forma final, según su tipo: estrellas, piedra, agua de luz, plumas o fuego.
local AURAS: { [number]: string } = { [4] = "FxEstrellitas", [5] = "FxCuadritos", [6] = "FxSalpica", [7] = "FxPluma", [8] = LLAMA }

local AGARRE = P(0, -0.15, 0)
-- Las que van de a dos, una en cada mano: cada una girada sobre su propio eje, de plano a quien la trae y con los filos hacia adentro, como
-- las pinzas de un escarabajo; los puños se calzan a lo largo del brazo. Donde no hay otra mano (el menú, un cofre) van juntas en la misma
-- base. `izquierda`: la pieza de esa mano, si no es igual a la otra.
type Par = { mano: CFrame, otra: CFrame, cruza: CFrame, cruzaOtra: CFrame, izquierda: string? }
local PARES: { [string]: Par } = {
	Dagas = { mano = gira(0, 0, -90), otra = gira(0, 0, 90), cruza = P(0.3, -1.3, 1.1) * gira(34), cruzaOtra = P(-0.3, 1.3, 1.1) * gira(-34) * gira(0, 0, 180) },
	Punos = {
		mano = gira(-90), otra = gira(-90), izquierda = "PunosIzq",
		cruza = P(0, -1.3, 0.2) * gira(8) * gira(0, 0, -90), cruzaOtra = P(0, 1.3, -0.2) * gira(-8) * gira(0, 0, -90),
	},
}

-- Las Cadenas del Carcelero: del aro del mango salen los eslabones, uno parado y uno acostado, y al final el candado. Aquí quedan colgando
-- quietos, que es como salen en el menú y en un cofre; en la mano de alguien los mueve Cadena, pieza por pieza.
export type Sarta = { aro: CFrame, k: number, eslabones: { { Pegada } }, candado: { Pegada } }
Modelos.PASO_ESLABON = 0.56 -- cuánto avanza cada uno
local ARO = P(0, 0, -1.34) -- el centro del aro, visto desde la mano
local CUELGA = { 6, 30, 58, 82, 96, 98 } -- cuánto baja cada eslabón: el primero sale de frente
local function sarta(m: Model, base: BasePart, origen: CFrame, k: number, c1: Color3, c2: Color3, brillo: Color3, despierta: number): (BasePart, Sarta)
	local hierro, claro = rgb(58, 60, 78), rgb(150, 156, 182)
	local suyo = "" -- cuando despierta, toda la cadena se vuelve de oro macizo
	if despierta >= 1 then
		hierro, claro, suyo = rgb(214, 140, 34), rgb(255, 222, 128), "Oro"
	end
	local function pieza(nombre: string, lugar: CFrame, bloques: (Pon) -> Part): (BasePart, { Pegada })
		local p, partes = esculpida(m, base, lugar, nombre, k, c1, brillo)
		if p then
			return p, partes
		end
		local _, suelta = taller(base, "EnMano", lugar, k, m)
		return bloques(function(tam, cf, color, material, forma)
			local q, w = suelta(tam, cf, color, material, forma)
			table.insert(partes, { p = q, w = w, base = CFrame.new(cf.Position * k) * cf.Rotation })
			return q, w
		end), partes
	end
	pieza("CadenasMango" .. suyo, origen, function(pon)
		pon(V(0.34, 0.36, 1.6), P(0, 0, 0.05), cuero, CUERO)
		pon(V(0.44, 0.44, 0.26), P(0, 0, 0.94), oro, METAL)
		pon(V(0.24, 0.84, 0.18), P(0, 0, -0.98), claro, METAL)
		for _, y in { -0.31, 0.31 } do
			pon(V(0.2, 0.16, 0.7), P(0, y, -1.34), hierro, METAL)
		end
		return (pon(V(0.24, 0.84, 0.18), P(0, 0, -1.7), claro, METAL))
	end)
	local eslabones: { { Pegada } } = {}
	local punto = (origen * CFrame.new(ARO.Position * k)).Position
	for i, baja in CUELGA do
		local rumbo = origen.Rotation * gira(-baja)
		local largo = rumbo.LookVector * Modelos.PASO_ESLABON * k
		local _, partes = pieza("CadenasEslabon" .. suyo, (rumbo + punto + largo / 2) * (if i % 2 == 1 then gira(0, 0, 90) else CFrame.identity), function(pon)
			pon(V(0.5, 0.2, 0.18), P(0, 0, 0.3), hierro, METAL)
			for _, x in { -0.18, 0.18 } do
				pon(V(0.16, 0.18, 0.5), P(x, 0, 0), claro, METAL)
			end
			return (pon(V(0.48, 0.22, 0.18), P(0, 0, -0.3), hierro, METAL))
		end)
		eslabones[i] = partes
		punto += largo
	end
	local cuelga = origen.Rotation * gira(-90) + punto
	local cuerpo, candado = pieza("CadenasCandado" .. suyo, cuelga, function(pon)
		for _, x in { -0.4, 0.4 } do
			pon(V(0.2, 0.24, 0.7), P(x, 0, -0.28), claro, METAL)
		end
		pon(V(1, 0.26, 0.2), P(0, 0, 0.02), claro, METAL)
		pon(V(1.6, 0.5, 1.3), P(0, 0, -1.25), oro, METAL)
		pon(V(0.3, 0.72, 0.3), P(0, 0, -1.1), c1)
		pon(V(0.16, 0.7, 0.5), P(0, 0, -1.4), c1)
		return (pon(V(1.44, 0.64, 1.14), P(0, 0, -1.25), rgb(40, 40, 56), METAL))
	end)
	if despierta >= 1 then -- las cuatro puntas y la llave de luz que se le queda metida
		local _, suyas = pieza("CadenasDespierta", cuelga, function(pon)
			for i = -1.5, 1.5 do
				pon(V(0.2, 0.26, 0.34), P(i * 0.4, 0, -2.04), oro, METAL)
			end
			pon(V(0.46, 2.3, 0.2), P(0, 0, -1.06), brillo)
			return (pon(V(0.2, 2.5, 0.46), P(0, 0, -1.06), c2))
		end)
		table.move(suyas, 1, #suyas, #candado + 1, candado)
	end
	return cuerpo, { aro = origen * CFrame.new(ARO.Position * k), k = k, eslabones = eslabones, candado = candado }
end

-- Arma una reliquia pegada a `base` (la mano, o la piedra donde está clavada). Un poder forma su arma ahí y flota sobre `palma`; ahí mismo va
-- la segunda de las que son dos.
function Modelos.reliquia(base: BasePart, origen: CFrame, familia: string, rareza: number, despierta: number, palma: BasePart?): (Model, { Satelite }, Sarta?)
	local f = Habilidades.Familias[familia]
	local r = Botin.de(familia, rareza)
	local c1, c2 = Habilidades.colores(familia, despierta)
	local brillo = if rareza >= 2 then r.color else c2
	local m = taller(base, "EnMano", origen, 1)
	local crece = 1 + math.max(0, despierta - 1) * 0.08
	local cadena: Sarta? = nil
	local function una(de: BasePart, lugar: CFrame, pieza: string?): BasePart
		if familia == "Cadenas" then
			local candado, suya = sarta(m, de, lugar, crece, c1, c2, brillo, despierta)
			cadena = suya
			return candado
		end
		local hecha = esculpida(m, de, lugar, pieza or familia, crece, c1, brillo)
		if hecha and despierta >= 1 then -- alas, púas y runas que le salen al despertar
			esculpida(m, de, lugar, familia .. "Despierta", crece, c1, brillo)
		end
		if hecha then
			return hecha
		end
		local _, pon = taller(de, "EnMano", lugar, 1, m)
		return (ARMAS[familia] or CONJUROS[familia])(pon, c1, c2, brillo, despierta)
	end
	local par = PARES[familia]
	local punta = una(base, if par then origen * (if palma then par.mano else par.cruza) else origen)
	local otra = if not par then nil elseif palma then una(palma, AGARRE * par.otra, par.izquierda) else una(base, origen * par.cruzaOtra, par.izquierda)
	local satelites = if f.tipo == "poder" and palma then orbe(m, palma, familia, brillo, despierta) else {}
	if f.tipo == "poder" then -- es energía: siempre suelta algo
		local llama = familia == "Fuego" or familia == "Maldicion"
		chispas(punta, c1, c2, if llama then 0.9 else 0.45, if llama then 14 else 9, if llama then LLAMA else nil)
	end
	local puntas = { punta, otra :: BasePart } -- si son dos, lo que sueltan se reparte: no pesan más que una
	for _, p in puntas do
		if despierta >= 2 then -- despierta del todo: llamas del color de la reliquia
			chispas(p, c1, brillo, 1.5, 26 / #puntas, LLAMA)
		end
		if rareza >= 4 then -- desde Legendario, aura del color de su categoría: crece con cada paso
			chispas(p, r.color, r.color, 0.5 + rareza * 0.09, (4 + rareza * 3) / #puntas, if r.gema == 8 then LLAMA else nil)
		end
		if r.final then
			chispas(p, r.color, Color3.new(1, 1, 1), 1.1, 9 / #puntas, AURAS[f.tope])
		end
	end
	if rareza >= 4 or despierta >= 1 then
		luzEnPunta(punta, if despierta >= 1 then c1 else r.color, 9 + rareza + despierta * 4, 0.9 + despierta * 0.15)
	end
	return m, satelites, cadena
end

-- Agranda (o achica) un modelo soldado a su base hasta que su lado más largo mida `largo`. Devuelve su centro, visto desde ella: para que
-- gire sobre sí mismo.
function Modelos.ajustar(m: Model, largo: number): Vector3
	local desde, hasta = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, p in m:GetDescendants() do
		local w = if p:IsA("BasePart") then p:FindFirstChildOfClass("Weld") else nil
		if p:IsA("BasePart") and w and p.Transparency < 0.9 then
			local cf, medio = w.C0 * w.C1:Inverse(), p.Size / 2
			local x, y, z = cf.RightVector * medio.X, cf.UpVector * medio.Y, cf.LookVector * medio.Z
			for i, eje in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
				local va = cf.Position:Dot(eje)
				local lado = math.abs(x:Dot(eje)) + math.abs(y:Dot(eje)) + math.abs(z:Dot(eje))
				desde[i], hasta[i] = math.min(desde[i], va - lado), math.max(hasta[i], va + lado)
			end
		end
	end
	if hasta[1] <= desde[1] then
		return Vector3.zero
	end
	local k = largo / math.max(hasta[1] - desde[1], hasta[2] - desde[2], hasta[3] - desde[3])
	for _, p in m:GetDescendants() do
		local w = if p:IsA("BasePart") then p:FindFirstChildOfClass("Weld") else nil
		if p:IsA("BasePart") and w then
			p.Size *= k
			w.C0 = CFrame.new(w.C0.Position * k) * w.C0.Rotation
		end
	end
	return Vector3.new(desde[1] + hasta[1], desde[2] + hasta[2], desde[3] + hasta[3]) / 2 * k
end

-- Lo que se lleva en la mano derecha: "Espada|3" (reliquia) o "PocionVida" (objeto). `palma` = la izquierda, donde flota un poder o va la
-- segunda daga.
function Modelos.enMano(mano: BasePart, clave: string, despierta: number, palma: BasePart?): (Model?, { Satelite }, Sarta?)
	local objeto = Config.Objetos[clave]
	if objeto then
		local m, pon = taller(mano, "EnMano", AGARRE, 1)
		if esculpida(m, mano, AGARRE, clave, 1, objeto.color, objeto.color) then
			return m, {}, nil
		elseif string.sub(clave, 1, 6) == "Pocion" then
			pon(V(1.1, 1.1, 1.1), P(0, 0, -0.7), objeto.color, VIDRIO, BOLA)
			pon(V(0.42, 0.42, 0.6), P(0, 0, -1.4), rgb(210, 230, 235), VIDRIO)
			pon(V(0.34, 0.34, 0.3), P(0, 0, -1.8), rgb(120, 82, 50), MADERA)
		else
			pon(V(1.1, 1.1, 0.3), P(0, 0, -0.8) * ROMBO, rgb(90, 86, 84), PIEDRA)
			pon(V(0.6, 0.6, 0.42), P(0, 0, -0.8) * ROMBO, objeto.color)
		end
		return m, {}, nil
	end
	local familia, rareza = Botin.leer(clave)
	if familia and Habilidades.Familias[familia] then
		return Modelos.reliquia(mano, AGARRE, familia, rareza, despierta, palma)
	end
	return nil, {}, nil
end

-- Lo que lleva en la mano sale volando: se le quita de la mano y se devuelve una copia suelta, idéntica, para llevarla por el aire. `lleva` la
-- pone donde se le diga (su origen es el puño; pega hacia -Z). Al `acaba` vuelve a su mano; y si nadie lo llama, vuelve sola. A quien cayó
-- mientras volaba ya no le vuelve: su cuerpo se está deshaciendo.
export type Suelta = { lleva: (cf: CFrame, k: number?) -> (), acaba: () -> () }
function Modelos.suelta(personaje: Model?, dura: number): Suelta?
	local m = if personaje then personaje:FindFirstChild("EnMano") else nil
	if not personaje or not m then
		return nil
	end
	local h = personaje:FindFirstChildOfClass("Humanoid")
	local copias: { { p: BasePart, base: CFrame, tam: Vector3 } } = {}
	local suyas: { [BasePart]: number } = {}
	local prendidos: { any } = {} -- lo que suelta y lo que alumbra: también se va con ella
	for _, p in m:GetChildren() do
		local w = if p:IsA("BasePart") then p:FindFirstChildOfClass("Weld") else nil
		if p:IsA("BasePart") and w and p.Transparency < 1 then
			local q = p:Clone()
			local soldada = q:FindFirstChildOfClass("Weld")
			if soldada then
				soldada:Destroy()
			end
			q.Anchored, q.LocalTransparencyModifier = true, 0
			q.Parent = Dibujo.carpeta
			table.insert(copias, { p = q, base = AGARRE:Inverse() * w.C0 * w.C1:Inverse(), tam = p.Size })
			suyas[p] = p.Transparency
			p.Transparency = 1
			for _, x in p:GetDescendants() do
				if (x:IsA("ParticleEmitter") or x:IsA("Light")) and x.Enabled then
					x.Enabled = false
					table.insert(prendidos, x)
				end
			end
		end
	end
	local listo = false
	local function acaba()
		if listo then
			return
		end
		listo = true
		for _, x in copias do
			x.p:Destroy()
		end
		if h and h.Health <= 0 then
			return
		end
		for p, era in suyas do
			p.Transparency = era
		end
		for _, x in prendidos do
			x.Enabled = true
		end
	end
	task.delay(dura, acaba)
	return {
		lleva = function(cf: CFrame, k: number?)
			local kk = k or 1
			for _, x in copias do
				x.p.Size = x.tam * kk
				x.p.CFrame = cf * CFrame.new(x.base.Position * kk) * x.base.Rotation
			end
		end,
		acaba = acaba,
	}
end

-- ===== Equipo de jefes =====
-- Las capas son tiras de tela en cadena: cada fila gira un poco respecto a la de arriba.
export type Capa = { base: CFrame, alto: number, filas: { { { w: Weld, cf: CFrame } } } }
export type Puesto = { modelos: { Model }, capa: Capa? }

local roca, clara, negra, brasaOro, musgo = rgb(66, 70, 82), rgb(92, 96, 108), rgb(38, 40, 50), rgb(255, 180, 64), rgb(78, 106, 46)
local azul, dorado, verde, venda = rgb(36, 46, 104), rgb(228, 176, 66), rgb(150, 255, 100), rgb(200, 182, 146)
local marfil, noche, rosa, miel = rgb(238, 226, 206), rgb(38, 40, 84), rgb(255, 143, 163), rgb(255, 194, 122)
local bronce, filo, brasa, morado = rgb(104, 80, 54), rgb(166, 124, 68), rgb(255, 118, 36), rgb(48, 30, 92)
local cobre, laton, fierro, ambar = rgb(142, 78, 50), rgb(206, 156, 70), rgb(58, 58, 70), rgb(255, 182, 41)
local pluma, fuego, llama = rgb(150, 34, 34), rgb(255, 106, 20), rgb(255, 211, 74)
local jade, jadeClaro, laca = rgb(34, 104, 78), rgb(92, 168, 130), rgb(150, 54, 42)
local marmol, solar, cielo = rgb(222, 214, 198), rgb(255, 242, 184), rgb(127, 232, 255)
local marino, escama, coral, agua, espuma = rgb(18, 52, 70), rgb(34, 92, 112), rgb(196, 58, 52), rgb(43, 217, 255), rgb(214, 248, 255)

-- Frente = -Z. Medidas para una cabeza de 1.2 de alto.
local CASCOS: { [string]: (Pon) -> () } = {
	JefePiedra = function(pon)
		pon(V(1.5, 0.5, 1.5), P(0, 0.48, 0), roca, PIEDRA)
		pon(V(1.28, 0.36, 1.28), P(0, 0.86, 0.02), clara, PIEDRA)
		pon(V(1.58, 0.2, 1.58), P(0, 0.28, 0), negra, PIEDRA)
		pon(V(0.34, 1.15, 0.3), P(0, 0.92, -0.68) * gira(-6), clara, PIEDRA)
		pon(V(0.1, 0.9, 0.08), P(0, 0.92, -0.86) * gira(-6), brasaOro)
		pon(V(0.24, 0.24, 0.1), P(0, 1.2, -0.9) * ROMBO, brasaOro)
		pon(V(1.3, 0.95, 0.28), P(0, -0.08, 0.68), roca, PIEDRA)
		for _, x in { -1, 1 } do
			pon(V(0.26, 0.95, 0.85), P(x * 0.72, -0.08, 0.14), roca, PIEDRA)
			pon(V(0.07, 0.5, 0.08), P(x * 0.87, -0.02, 0.05), brasaOro)
			pon(V(0.22, 0.22, 0.08), P(x * 0.87, 0.3, 0.05) * gira(0, 90) * ROMBO, brasaOro)
			pon(V(0.3, 0.75, 0.42), P(x * 0.54, 1, -0.2) * gira(0, 0, -x * 14), roca, PIEDRA)
			pon(V(0.3, 0.55, 0.4), P(x * 0.56, 0.95, 0.4) * gira(0, 0, -x * 14), clara, PIEDRA)
			pon(V(0.5, 0.14, 0.8), P(x * 0.36, 1.08, 0.24) * gira(0, x * 12, x * 5), musgo, PASTO)
		end
	end,
	JefeFaraon = function(pon)
		pon(V(0.3, 1.46, 1.46), P(0, 0.42, 0) * DE_PIE, dorado, METAL, CIL)
		pon(V(0.34, 1.3, 1.3), P(0, 0.46, 0) * DE_PIE, azul, TELA, CIL)
		for i = -2, 2 do
			local alto = 1.2 - math.abs(i) * 0.22
			pon(V(0.2, alto, 0.12), P(i * 0.28, 0.5 + alto / 2, -0.62 + math.abs(i) * 0.1) * gira(0, 0, -i * 9), dorado, METAL)
			if i ~= 0 then
				pon(V(0.18, 0.55, 0.12), P(i * 0.28, 0.76, 0.62 - math.abs(i) * 0.1) * gira(0, 0, -i * 9), dorado, METAL)
			end
		end
		pon(V(0.34, 0.34, 0.14), P(0, 0.46, -0.76) * ROMBO, dorado, METAL)
		local gema = pon(V(0.22, 0.22, 0.16), P(0, 0.46, -0.8) * ROMBO, verde)
		chispas(gema, verde, dorado, 0.4, 5, LLAMA)
		pon(V(1.24, 1.1, 0.18), P(0, -0.2, 0.7), azul, TELA)
		for _, x in { -1, 1 } do -- nemes: tela azul con franjas doradas
			pon(V(0.24, 1.25, 0.66), P(x * 0.76, -0.36, 0.14) * gira(0, 0, x * 9), azul, TELA)
			for k = 0, 3 do
				pon(V(0.31, 0.09, 0.7), P(x * (0.71 + k * 0.05), 0.05 - k * 0.3, 0.14) * gira(0, 0, x * 9), dorado, METAL)
			end
		end
	end,
	JefeGuerra = function(pon)
		pon(V(1.44, 0.66, 1.48), P(0, 0.42, 0), bronce, OXIDO)
		pon(V(1.2, 0.34, 1.26), P(0, 0.84, 0), bronce, OXIDO)
		pon(V(1.52, 0.14, 1.56), P(0, 0.14, 0), filo, METAL)
		pon(V(0.16, 0.7, 0.12), P(0, -0.1, -0.76), filo, METAL)
		pon(V(0.2, 0.95, 0.3), P(0, 0.95, -0.6) * gira(-10), filo, METAL)
		pon(V(0.16, 0.5, 1.2), P(0, 1.12, 0.1), filo, METAL)
		pon(V(1.3, 0.85, 0.24), P(0, -0.12, 0.68), bronce, OXIDO)
		local gema = pon(V(0.3, 0.3, 0.12), P(0, 0.52, -0.8) * ROMBO, brasa)
		chispas(gema, brasa, dorado, 0.35, 5, LLAMA)
		for _, x in { -1, 1 } do
			pon(V(0.2, 0.95, 0.8), P(x * 0.7, -0.22, -0.26), bronce, OXIDO)
			pon(V(0.24, 0.12, 0.84), P(x * 0.7, -0.66, -0.26), filo, METAL)
			local px, py, ang = 0.68, 0.5, 80 -- cuerno: sale hacia afuera y se curva hacia arriba
			for k = 0, 6 do
				local dx, dy = math.sin(math.rad(ang)), math.cos(math.rad(ang))
				local grosor = 0.44 - k * 0.052
				pon(V(grosor, 0.5, grosor), P(x * (px + dx * 0.2), py + dy * 0.2, 0) * gira(0, 0, -x * ang), rgb(86 - k * 5, 70 - k * 4, 56 - k * 3), PIEDRA)
				px += dx * 0.4
				py += dy * 0.4
				ang -= 17
			end
			pon(V(0.14, 0.3, 0.14), P(x * px, py, 0) * gira(0, 0, -x * ang), brasa)
		end
	end,
}
CASCOS.JefeAlba = function(pon: Pon) -- yelmo alado, con la cara libre
	pon(V(1.42, 0.62, 1.46), P(0, 0.46, 0), marfil, METAL)
	pon(V(1.16, 0.3, 1.2), P(0, 0.86, 0.02), marfil, METAL)
	pon(V(1.5, 0.16, 1.54), P(0, 0.18, 0), dorado, METAL)
	pon(V(0.22, 0.5, 1.3), P(0, 1.06, 0.06), dorado, METAL)
	pon(V(1.26, 0.9, 0.24), P(0, -0.12, 0.66), marfil, METAL)
	local gema = pon(V(0.3, 0.3, 0.14), P(0, 0.46, -0.78) * ROMBO, rosa)
	chispas(gema, rosa, miel, 0.35, 5)
	for _, x in { -1, 1 } do
		pon(V(0.2, 0.8, 0.7), P(x * 0.7, -0.17, 0.1), marfil, METAL)
		for k = 0, 2 do -- alitas
			pon(V(0.12, 0.95 - k * 0.2, 0.3), P(x * (0.84 + k * 0.1), 0.72 - k * 0.16, 0.12 + k * 0.26) * gira(28, 0, -x * (10 + k * 10)), dorado, METAL)
		end
	end
end
CASCOS.JefeAutomata = function(pon: Pon) -- caldera con su visor y chimenea
	pon(V(1.44, 0.7, 1.5), P(0, 0.42, 0), cobre, METAL)
	pon(V(1.2, 0.3, 1.24), P(0, 0.88, 0), cobre, METAL)
	pon(V(1.52, 0.14, 1.58), P(0, 0.12, 0), laton, METAL)
	pon(V(1.2, 0.34, 0.12), P(0, 0.42, -0.76), fierro, METAL)
	pon(V(0.36, 0.36, 0.14), P(0.26, 0.42, -0.8), ambar)
	pon(V(0.42, 0.44, 0.42), P(-0.28, 1.16, 0.2), cobre, METAL)
	pon(V(0.54, 0.14, 0.54), P(-0.28, 1.4, 0.2), laton, METAL)
	pon(V(1.28, 0.9, 0.22), P(0, -0.12, 0.7), cobre, METAL)
	for _, x in { -1, 1 } do
		pon(V(0.2, 0.8, 0.7), P(x * 0.72, -0.1, 0.1), cobre, METAL)
		pon(V(0.16, 0.7, 0.7), P(x * 0.84, 0.3, 0.1), laton, METAL, CIL)
	end
end
CASCOS.JefeFenix = function(pon: Pon) -- diadema en terrazas, con aletas y cresta de plumas; la cara, libre
	pon(V(1.44, 0.4, 1.48), P(0, 0.5, 0), dorado, METAL)
	pon(V(1.1, 0.26, 1.16), P(0, 0.8, 0.04), dorado, METAL)
	pon(V(0.42, 0.62, 0.16), P(0, 0.42, -0.78), dorado, METAL)
	local gema = pon(V(0.28, 0.28, 0.14), P(0, 0.56, -0.86) * ROMBO, fuego)
	chispas(gema, fuego, llama, 0.35, 5, LLAMA)
	pon(V(1.26, 0.8, 0.22), P(0, -0.06, 0.68), pluma, TELA)
	for k = -1, 1 do -- la cresta
		local alto = 1.2 - math.abs(k) * 0.3
		local cf = P(k * 0.3, 0.9, 0.2) * gira(14, 0, -k * 14)
		pon(V(0.24, alto, 0.14), cf * P(0, alto / 2, 0), pluma, TELA)
		pon(V(0.2, alto * 0.4, 0.16), cf * P(0, alto, 0), if k == 0 then llama else fuego)
	end
	for _, x in { -1, 1 } do
		for k = 0, 2 do -- aletas hacia atrás
			pon(V(0.12, 0.26, 0.95 - k * 0.2), P(x * (0.8 + k * 0.04), 0.56 - k * 0.24, 0.34) * gira(24 - k * 8, x * 12, 0), if k == 1 then fuego else pluma, TELA)
		end
	end
end
CASCOS.JefeLeviatan = function(pon: Pon) -- yelmo de bronce con aletas de vela y cuernos de coral; la cara, libre
	pon(V(1.42, 0.62, 1.46), P(0, 0.52, 0.02), marino, METAL)
	pon(V(1.12, 0.3, 1.2), P(0, 0.92, 0.06), escama, METAL)
	pon(V(1.5, 0.2, 1.52), P(0, 0.3, 0), laton, METAL)
	pon(V(0.36, 0.7, 0.2), P(0, 0.5, -0.76), laton, METAL)
	local gema = pon(V(0.28, 0.28, 0.14), P(0, 0.62, -0.88) * ROMBO, agua)
	chispas(gema, agua, espuma, 0.3, 4, LLAMA)
	pon(V(1.26, 0.8, 0.22), P(0, -0.06, 0.68), marino, TELA)
	pon(V(0.12, 0.7, 1.3), P(0, 1.24, 0.24) * gira(-12, 0, 0), escama, TELA)
	for _, x in { -1, 1 } do
		pon(V(0.1, 0.9, 0.8), P(x * 0.84, 0.46, 0.3) * gira(20, x * 24, 0), escama, TELA)
		pon(V(0.12, 0.14, 0.95), P(x * 0.9, 0.9, 0.32) * gira(20, x * 24, 0), espuma, TELA)
		pon(V(0.2, 0.72, 0.2), P(x * 0.5, 1.2, 0.1) * gira(22, 0, -x * 26), coral)
	end
end
CASCOS.JefeDios = function(pon: Pon) -- un halo de losas de oro que flota tras la cabeza, y una diadema con la estrella
	pon(V(1.42, 0.26, 1.46), P(0, 0.42, 0.02), marmol, METAL)
	pon(V(1.5, 0.12, 1.52), P(0, 0.28, 0), dorado, METAL)
	local estrella = pon(V(0.34, 0.34, 0.16), P(0, 0.56, -0.82) * ROMBO, solar)
	chispas(estrella, solar, cielo, 0.3, 4, LLAMA)
	for k = 0, 6 do -- el halo: siete losas, no cierran el círculo
		local a = math.rad(k * 40 - 120)
		pon(V(0.5, 0.62, 0.14), P(math.sin(a) * 1.35, 0.7 + math.cos(a) * 1.35, 0.95) * CFrame.Angles(0, 0, -a), if k % 2 == 0 then dorado else marmol, METAL)
		pon(V(0.16, 0.2, 0.18), P(math.sin(a) * 1.35, 0.7 + math.cos(a) * 1.35, 0.95) * CFrame.Angles(0, 0, -a), solar)
	end
end
CASCOS.JefeDragon = function(pon: Pon) -- corona de jade y oro con cuernos hacia atrás y la perla en la frente
	pon(V(1.42, 0.6, 1.46), P(0, 0.52, 0.02), jade, METAL)
	pon(V(1.1, 0.3, 1.16), P(0, 0.92, 0.06), jadeClaro, METAL)
	pon(V(1.5, 0.2, 1.52), P(0, 0.3, 0), dorado, METAL)
	local perla = pon(V(0.34, 0.34, 0.2), P(0, 0.66, -0.84), rgb(216, 255, 240))
	chispas(perla, rgb(77, 255, 192), rgb(216, 255, 240), 0.3, 4, LLAMA)
	pon(V(0.9, 0.34, 0.14), P(0, 0.5, -0.78), dorado, METAL)
	pon(V(1.26, 0.8, 0.22), P(0, -0.06, 0.68), jade, TELA)
	for _, x in { -1, 1 } do
		pon(V(0.2, 0.2, 1.1), P(x * 0.5, 1.24, 0.5) * gira(28, x * -10, 0), dorado, METAL)
		pon(V(0.16, 0.5, 0.16), P(x * 0.56, 1.6, 0.62) * gira(20, 0, -x * 20), dorado, METAL)
		for k = 0, 1 do -- melena en picos
			pon(V(0.14, 0.3, 0.7), P(x * 0.8, 0.5 - k * 0.34, 0.5) * gira(16 - k * 14, x * 22, 0), jadeClaro, TELA)
		end
		pon(V(0.08, 0.6, 0.08), P(x * 0.66, 0.02, -0.72) * gira(0, 0, x * 12), dorado, METAL)
	end
end
-- Hombreras: una por brazo (x = lado). El origen es el centro del brazo, que mide 1.17 de alto.
local HOMBRERAS: { [string]: (Pon, number) -> () } = {
	JefePiedra = function(pon, x)
		pon(V(1.5, 0.9, 1.5), P(x * 0.2, 0.45, 0) * gira(0, 0, -x * 10), roca, PIEDRA)
		pon(V(1.2, 0.7, 1.32), P(x * 0.46, 0.05, 0) * gira(0, 0, -x * 22), clara, PIEDRA)
		pon(V(1.55, 0.18, 1.55), P(x * 0.12, 0.94, 0) * gira(0, 0, -x * 10), musgo, PASTO)
		pon(V(0.2, 0.55, 1.1), P(x * 0.98, 0.36, 0.1) * gira(0, 0, -x * 16), musgo, PASTO)
		for _, z in { -1, 1 } do
			pon(V(0.6, 0.6, 0.1), P(x * 0.26, 0.42, z * 0.76) * ROMBO, brasaOro)
			pon(V(0.44, 0.44, 0.1), P(x * 0.26, 0.42, z * 0.79) * ROMBO, negra, PIEDRA)
			pon(V(0.2, 0.2, 0.1), P(x * 0.26, 0.42, z * 0.82) * ROMBO, brasaOro)
		end
	end,
	JefeGuerra = function(pon, x)
		for k = 0, 2 do
			local cf = P(x * (0.1 + k * 0.2), 0.62 - k * 0.32, 0) * gira(0, 0, -x * (12 + k * 11))
			pon(V(1.25, 0.28, 1.5 - k * 0.1), cf, bronce, OXIDO)
			pon(V(0.12, 0.36, 1.54 - k * 0.1), cf * P(x * 0.6, -0.06, 0), filo, METAL)
			pon(V(0.2, 0.62 - k * 0.08, 0.2), cf * P(x * 0.24, 0.36, 0) * gira(0, 0, -x * 14), filo, METAL)
		end
		pon(V(0.14, 0.62, 0.62), P(x * 0.1, 0.5, -0.78) * AL_FRENTE, filo, METAL, CIL)
		pon(V(0.18, 0.28, 0.28), P(x * 0.1, 0.5, -0.82) * AL_FRENTE, brasa, NEON, CIL)
	end,
}
HOMBRERAS.JefeAlba = function(pon: Pon, x: number)
	for k = 0, 2 do
		local cf = P(x * (0.12 + k * 0.18), 0.64 - k * 0.3, 0) * gira(0, 0, -x * (10 + k * 12))
		pon(V(1.2, 0.26, 1.46 - k * 0.1), cf, marfil, METAL)
		pon(V(0.12, 0.32, 1.5 - k * 0.1), cf * P(x * 0.58, -0.04, 0), dorado, METAL)
	end
	pon(V(0.46, 0.46, 0.14), P(x * 0.16, 0.5, -0.76) * ROMBO, dorado, METAL)
	pon(V(0.26, 0.26, 0.14), P(x * 0.16, 0.5, -0.8) * ROMBO, rosa)
end
HOMBRERAS.JefeAutomata = function(pon: Pon, x: number)
	pon(V(1.5, 0.9, 1.5), P(x * 0.2, 0.42, 0), cobre, METAL)
	pon(V(1.56, 0.16, 1.56), P(x * 0.2, 0.86, 0), laton, METAL)
	pon(V(0.14, 0.9, 0.9), P(x * 1, 0.4, 0), laton, METAL, CIL)
	pon(V(0.18, 0.34, 0.34), P(x * 1.02, 0.4, 0), fierro, METAL)
	pon(V(0.7, 0.12, 0.08), P(x * 0.2, 0.62, -0.78), ambar)
end
HOMBRERAS.JefeFenix = function(pon: Pon, x: number)
	for k = 0, 2 do -- hileras de plumas que caen
		local cf = P(x * (0.1 + k * 0.16), 0.5 - k * 0.28, 0) * gira(0, 0, -x * (14 + k * 12))
		pon(V(1.2, 0.22, 1.42 - k * 0.08), cf, pluma, TELA)
		pon(V(0.3, 0.2, 1.46 - k * 0.08), cf * P(x * 0.52, -0.05, 0), if k == 2 then llama else rgb(238, 104, 34), TELA)
	end
	pon(V(1.1, 0.24, 1.5), P(x * 0.02, 0.76, 0) * gira(0, 0, -x * 8), dorado, METAL)
	pon(V(0.6, 0.12, 0.08), P(x * 0.1, 0.62, -0.78), fuego)
end
HOMBRERAS.JefeLeviatan = function(pon: Pon, x: number) -- una concha de placas con ramas de coral
	for k = 0, 2 do
		pon(V(1.3 - k * 0.1, 0.24, 1.5 - k * 0.08), P(x * (0.08 + k * 0.17), 0.62 - k * 0.27, 0) * gira(0, 0, -x * (10 + k * 13)), if k == 1 then escama else marino, METAL)
	end
	pon(V(1.1, 0.16, 1.56), P(x * 0.04, 0.8, 0) * gira(0, 0, -x * 8), laton, METAL)
	for k = -1, 1 do
		pon(V(0.18, 0.6 - math.abs(k) * 0.14, 0.18), P(x * 0.24, 1.06, k * 0.42) * gira(k * 18, 0, -x * 20), coral)
	end
	pon(V(0.6, 0.12, 0.08), P(x * 0.1, 0.6, -0.8), agua)
end
HOMBRERAS.JefeDios = function(pon: Pon, x: number) -- tres escalones de mármol y obsidiana con un sol
	for k = 0, 2 do
		pon(V(1.36 - k * 0.3, 0.26, 1.5 - k * 0.3), P(x * 0.12, 0.42 + k * 0.26, 0) * gira(0, 0, -x * 8), if k == 1 then noche else marmol, METAL)
		pon(V(1.46 - k * 0.3, 0.08, 1.6 - k * 0.3), P(x * 0.12, 0.54 + k * 0.26, 0) * gira(0, 0, -x * 8), dorado, METAL)
	end
	pon(V(0.34, 0.34, 0.12), P(x * 0.14, 0.62, -0.78) * ROMBO, solar)
	pon(V(0.1, 0.5, 0.5), P(x * 0.86, 0.36, 0) * gira(0, 0, -x * 8), cielo)
end
HOMBRERAS.JefeDragon = function(pon: Pon, x: number) -- tres hileras de escamas y una cabecita de león de oro
	for k = 0, 2 do
		pon(V(1.3 - k * 0.1, 0.24, 1.5 - k * 0.08), P(x * (0.08 + k * 0.17), 0.62 - k * 0.27, 0) * gira(0, 0, -x * (10 + k * 13)), if k == 1 then jadeClaro else jade, METAL)
	end
	pon(V(1.1, 0.16, 1.56), P(x * 0.04, 0.8, 0) * gira(0, 0, -x * 8), dorado, METAL)
	pon(V(0.56, 0.5, 0.56), P(x * 0.2, 1.06, 0) * gira(0, 0, -x * 8), dorado, METAL)
	pon(V(0.16, 0.7, 0.16), P(x * 0.84, -0.1, -0.5), laca, TELA)
	pon(V(0.6, 0.12, 0.08), P(x * 0.1, 0.6, -0.8), rgb(77, 255, 192))
end
-- El del faraón no son hombreras sino un collar ancho sobre el pecho (origen: torso de 2 x 1.6).
local function collar(pon: Pon)
	for i, q in { { 2.16, 0.76, dorado }, { 1.96, 0.56, azul }, { 1.66, 0.37, dorado }, { 1.26, 0.19, azul } } :: { { any } } do
		pon(V(q[1], 0.21, 1.3 - i * 0.03), P(0, q[2], 0), q[3], METAL)
	end
	pon(V(0.46, 0.46, 0.16), P(0, 0.12, -0.62) * ROMBO, dorado, METAL)
	pon(V(0.28, 0.28, 0.16), P(0, 0.12, -0.67) * ROMBO, verde)
	for _, x in { -1, 1 } do
		pon(V(0.95, 0.18, 1.24), P(x * 1.28, 0.84, 0) * gira(0, 0, -x * 14), dorado, METAL)
		pon(V(0.85, 0.16, 1.14), P(x * 1.4, 0.7, 0) * gira(0, 0, -x * 20), azul, METAL)
		pon(V(0.42, 0.13, 0.3), P(x * 1.86, 0.84, 0) * gira(0, 0, x * 30), dorado, METAL)
	end
end

-- Capa: `fila(pon, i, ancho, alto)` agrega los adornos de cada fila; el origen es el centro de esa fila.
local FILAS = 6
local CAPAS: { [string]: { tela: Color3, orilla: Color3, material: Enum.Material, fila: (Pon, number, number, number) -> () } } = {
	JefePiedra = {
		tela = rgb(58, 74, 48), orilla = rgb(44, 50, 40), material = TELA,
		fila = function(pon, i, ancho, alto)
			if i == 1 then
				pon(V(ancho + 0.5, 0.5, 0.42), P(0, alto * 0.36, 0), musgo, PASTO)
				pon(V(ancho, 0.3, 0.5), P(0, alto * 0.1, 0.02), rgb(96, 124, 58), PASTO)
			elseif i == 3 then -- la runa del guardián en la espalda
				pon(V(1.05, 1.05, 0.06), P(0, 0.1, 0.09) * ROMBO, brasaOro)
				pon(V(0.82, 0.82, 0.06), P(0, 0.1, 0.11) * ROMBO, rgb(48, 60, 40), TELA)
				pon(V(0.1, 0.8, 0.06), P(0, 0.1, 0.13), brasaOro)
				pon(V(0.32, 0.32, 0.06), P(0, 0.1, 0.14) * ROMBO, brasaOro)
			elseif i == FILAS then
				for k = -2, 2 do -- orilla deshilachada
					pon(V(0.42, 0.5 + (k % 2) * 0.3, 0.09), P(k * 0.5, -alto * 0.6, 0) * gira(0, 0, k * 5), if k % 2 == 0 then rgb(50, 64, 42) else musgo, TELA)
				end
			end
		end,
	},
	JefeFaraon = {
		tela = azul, orilla = dorado, material = TELA,
		fila = function(pon, i, ancho, alto)
			for _, x in { -1, 1 } do -- franjas doradas
				pon(V(0.12, alto * 1.12, 0.15), P(x * ancho * 0.22, 0, 0), dorado, METAL)
				if i > 2 then -- vendas que cuelgan a los lados
					pon(V(0.26, alto * 1.05, 0.07), P(x * (ancho * 0.5 + 0.02), 0, -0.05) * gira(0, 0, x * 7), venda, TELA)
				end
			end
			if i == 2 then
				pon(V(0.8, 0.8, 0.1), P(0, 0, 0.1) * ROMBO, dorado, METAL)
				pon(V(0.44, 0.44, 0.1), P(0, 0, 0.14) * ROMBO, verde)
				for _, x in { -1, 1 } do -- alas del escarabajo
					pon(V(0.75, 0.16, 0.08), P(x * 0.72, 0.14, 0.12) * gira(0, 0, x * 18), dorado, METAL)
					pon(V(0.6, 0.14, 0.08), P(x * 0.66, -0.1, 0.12) * gira(0, 0, x * 6), dorado, METAL)
				end
			elseif i == FILAS then
				pon(V(ancho * 1.02, 0.2, 0.12), P(0, -alto * 0.45, 0), dorado, METAL)
			end
		end,
	},
	JefeGuerra = {
		tela = rgb(34, 22, 60), orilla = filo, material = TELA,
		fila = function(pon, i, ancho, alto)
			if i == 1 then
				pon(V(ancho + 0.45, 0.45, 0.4), P(0, alto * 0.36, 0), rgb(44, 34, 54), TELA)
				for _, x in { -1, 1 } do
					pon(V(0.14, 0.36, 0.36), P(x * 0.8, alto * 0.36, 0.2) * AL_FRENTE, brasa, NEON, CIL)
				end
			elseif i == 3 then -- eclipse en la espalda
				pon(V(0.06, 1.35, 1.35), P(0, 0.2, 0.08) * AL_FRENTE, brasa, NEON, CIL)
				pon(V(0.08, 1.12, 1.12), P(0, 0.2, 0.1) * AL_FRENTE, rgb(12, 8, 18), LISO, CIL)
				for k = 0, 7 do
					local a = math.rad(k * 45)
					pon(V(0.1, 0.36, 0.05), P(math.sin(a) * 0.86, 0.2 + math.cos(a) * 0.86, 0.08) * CFrame.Angles(0, 0, -a), filo, METAL)
				end
			elseif i == FILAS then
				for k = -2, 2 do -- picos de fuego en la orilla
					local p = pon(V(0.09, 0.62, 0.5), P(k * 0.52, -alto * 0.72, 0) * gira(180, 90), if k % 2 == 0 then morado else rgb(34, 22, 60), TELA, CUNA)
					if k % 2 == 0 then
						chispas(p, brasa, dorado, 0.5, 3, LLAMA)
					end
				end
			end
		end,
	},
}

CAPAS.JefeAlba = {
	tela = noche, orilla = miel, material = TELA,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		if i == 1 then
			pon(V(ancho + 0.4, 0.34, 0.34), P(0, alto * 0.38, 0), dorado, METAL)
		elseif i == 3 then -- el sol cuadrado en la espalda
			pon(V(0.9, 0.9, 0.06), P(0, 0.1, 0.09) * ROMBO, miel)
			pon(V(0.6, 0.6, 0.06), P(0, 0.1, 0.11), rosa)
			pon(V(0.3, 0.3, 0.06), P(0, 0.1, 0.13) * ROMBO, marfil, METAL)
		elseif i >= 5 then -- abajo se deshace en cuadritos de luz
			for k = -2, 2 do
				pon(V(0.26, 0.26, 0.12), P(k * 0.44, -alto * (0.2 + (k % 2) * 0.3), 0.02), if k % 2 == 0 then rosa else miel)
			end
		end
	end,
}

CAPAS.JefeAutomata = { -- placas remachadas, una sobre otra
	tela = rgb(96, 58, 44), orilla = laton, material = METAL,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		pon(V(ancho * 0.96, 0.16, 0.24), P(0, alto * 0.42, 0.04), fierro, METAL)
		if i == 3 then -- el engrane en la espalda
			pon(V(1, 1, 0.08), P(0, 0.05, 0.1), laton, METAL)
			pon(V(1, 1, 0.08), P(0, 0.05, 0.11) * ROMBO, laton, METAL)
			pon(V(0.5, 0.5, 0.08), P(0, 0.05, 0.15), ambar)
		elseif i % 2 == 0 then
			pon(V(0.5, 0.12, 0.08), P(if i == 2 then 0.4 else -0.4, -0.05, 0.08), ambar)
		end
	end,
}

CAPAS.JefeFenix = { -- dos alas plegadas: cada hilera, más encendida
	tela = pluma, orilla = fuego, material = TELA,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		if i == 1 then
			pon(V(ancho + 0.3, 0.3, 0.32), P(0, alto * 0.38, 0), dorado, METAL)
			pon(V(0.34, 0.34, 0.12), P(0, alto * 0.38, 0.18) * ROMBO, llama)
			return
		end
		for k = -2, 2 do
			local c = if i == 2 then rgb(128, 26, 32) elseif i <= 4 then rgb(178, 44, 32) else rgb(238, 104, 34)
			pon(V(ancho * (0.2 + (i % 2) * 0.025), alto * 1.15, 0.09), P(k * ancho * 0.2, -alto * 0.12 - (k % 2) * 0.12, 0.05 + (k % 2) * 0.03) * gira(0, 0, k * 3), c, TELA)
			if i == 6 then
				pon(V(ancho * 0.13, alto * 0.4, 0.08), P(k * ancho * 0.2, -alto * 0.8 - (k % 2) * 0.12, 0.05) * gira(0, 0, k * 3), llama)
			end
		end
		if i == 3 then
			pon(V(0.7, 0.7, 0.08), P(0, 0, 0.13) * ROMBO, dorado, METAL)
			pon(V(0.38, 0.38, 0.08), P(0, 0, 0.17) * ROMBO, llama)
		end
	end,
}

CAPAS.JefeLeviatan = { -- una vela rasgada: cada hilera, más clara, con la orilla de espuma
	tela = marino, orilla = agua, material = TELA,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		if i == 1 then
			pon(V(ancho + 0.2, 0.26, 0.3), P(0, alto * 0.38, 0), laton, METAL)
			pon(V(0.34, 0.34, 0.12), P(0, alto * 0.38, 0.18) * ROMBO, agua)
			return
		end
		pon(V(ancho, alto * 1.06, 0.08), P(0, 0, 0.045), if i <= 3 then marino else escama, TELA)
		for k = -1, 1 do -- las varillas de hueso
			pon(V(0.1, alto * 1.08, 0.1), P(k * ancho * 0.36, 0, 0.09) * gira(0, 0, k * 3), rgb(198, 200, 180), TELA)
		end
		if i == 6 then
			for k = -2, 2 do
				pon(V(ancho * 0.17, alto * (0.34 + (k % 2) * 0.22), 0.08), P(k * ancho * 0.2, -alto * 0.62, 0.03), if k % 2 == 0 then espuma else agua)
			end
		end
	end,
}

CAPAS.JefeDios = { -- el firmamento: noche con estrellas y una franja de sol
	tela = noche, orilla = dorado, material = TELA,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		if i == 1 then
			pon(V(ancho + 0.2, 0.26, 0.3), P(0, alto * 0.38, 0), marmol, METAL)
			pon(V(0.4, 0.4, 0.12), P(0, alto * 0.38, 0.18) * ROMBO, solar)
			return
		end
		pon(V(ancho, alto * 1.06, 0.08), P(0, 0, 0.045), noche:Lerp(morado, (i - 2) / 4), TELA)
		pon(V(0.3, alto * 1.01, 0.1), P(0, 0, 0.07), dorado, TELA)
		for k = 1, 2 do -- las estrellas, salteadas
			local x = if (i + k) % 2 == 0 then 1 else -1
			pon(V(0.12, 0.12, 0.06), P(x * ancho * (0.16 + k * 0.12), alto * (k * 0.3 - 0.45), 0.1) * ROMBO, if k == 1 then solar else cielo)
		end
		if i == 6 then
			for k = -1, 1 do
				pon(V(ancho * 0.26, alto * 0.5, 0.08), P(k * ancho * 0.34, -alto * 0.7, 0.03), if k == 0 then dorado else morado, TELA)
			end
		end
	end,
}
CAPAS.JefeDragon = { -- el lomo del dragón hecho capa: escamas que se oscurecen, cresta de oro y dos puntas
	tela = jade, orilla = laca, material = TELA,
	fila = function(pon: Pon, i: number, ancho: number, alto: number)
		if i == 1 then
			pon(V(ancho + 0.2, 0.26, 0.3), P(0, alto * 0.38, 0), dorado, METAL)
			pon(V(0.4, 0.4, 0.12), P(0, alto * 0.38, 0.18) * ROMBO, rgb(216, 255, 240))
			return
		end
		pon(V(ancho, alto * 1.06, 0.08), P(0, 0, 0.045 + (i % 2) * 0.02), jadeClaro:Lerp(jade, math.min(1, (i - 2) / 3)), TELA)
		pon(V(0.18, alto * 0.7, 0.22), P(0, 0, 0.14), dorado, METAL)
		for _, x in { -1, 1 } do
			pon(V(0.12, alto * 1.08, 0.14), P(x * (ancho / 2 - 0.02), 0, 0.07 + (i % 2) * 0.02), laca, TELA)
			if i == 6 then
				pon(V(ancho * 0.3, alto * 0.7, 0.08), P(x * ancho * 0.3, -alto * 0.8, 0.03) * gira(0, 0, x * 8), jade, TELA)
				pon(V(0.16, 0.24, 0.1), P(x * ancho * 0.34, -alto * 1.2, 0.03), rgb(77, 255, 192))
			end
		end
	end,
}

local function miembro(personaje: Model, r15: string, r6: string): BasePart?
	local p = personaje:FindFirstChild(r15) or personaje:FindFirstChild(r6)
	return if p and p:IsA("BasePart") then p else nil
end

local ESCULPIDO: { [string]: string } = { JefePiedra = "Guardian", JefeFaraon = "Faraon", JefeGuerra = "Guerra", JefeAlba = "Alba", JefeAutomata = "Automata", JefeFenix = "Fenix", JefeLeviatan = "Leviatan", JefeDragon = "Dragon", JefeDios = "Dios" } -- cómo se llaman sus piezas
-- El equipo se esculpió para el cuerpo de bloques, y hay avatares delgados, altos o encorvados (la cabeza por delante del pecho y los
-- brazos pegados). A cada quien se le mide con los puntos donde Roblox cuelga los accesorios: ahí va la pieza, del tamaño de lo que cubre.
local UNO = Vector3.one
local function punto(p: BasePart, nombre: string): Vector3?
	local a = p:FindFirstChild(nombre)
	return if a and a:IsA("Attachment") then a.Position else nil
end
local function entre(n: number, menos: number, mas: number): number
	return math.max(menos, math.min(mas, n))
end
-- Cuánto estirar una pieza en cada lado sin que se deforme su dibujo: ninguno se aleja más de una cuarta parte de los otros.
local function talla(x: number, y: number, z: number): Vector3
	local parejo = (x * y * z) ^ (1 / 3)
	local function lado(n: number): number
		return entre(entre(n, parejo * 0.8, parejo * 1.25), 0.4, 1.8)
	end
	return V(lado(x), lado(y), lado(z))
end
local function parejo(k: Vector3): number
	return (k.X + k.Y + k.Z) / 3
end
type Cabeza = { tam: Vector3, centro: Vector3 }
local function medirCabeza(c: BasePart): Cabeza
	local t = c.Size
	if c:FindFirstChildWhichIsA("SpecialMesh") then -- la de R6: su bloque es más ancho que la cabeza que se ve
		t = UNO * 1.2 * t.Y
	end
	local coronilla, cara, medio = punto(c, "HatAttachment"), punto(c, "FaceFrontAttachment"), punto(c, "FaceCenterAttachment")
	if coronilla and (math.max(t.Y, t.Z) > t.X * 1.45 or t.Y / 2 - coronilla.Y > t.Y * 0.3) then
		-- cabezas de disfraz (un pez, un tiranosaurio, una llama): el casco va donde les quedaría un sombrero, casi del tamaño normal
		return { tam = UNO * entre(t.X, 1.2, 1.7), centro = coronilla + V(0, 0.1, 0) }
	end
	local centro = if coronilla then V(coronilla.X, coronilla.Y - t.Y / 2, coronilla.Z) else Vector3.zero
	if cara and medio then -- la caja de una cabeza encorvada trae el cuello, que se va para atrás: aquí cuenta sólo de la cara a la nuca
		local fondo = entre((medio.Z - cara.Z) * 2, t.X * 0.9, math.max(t.X * 0.9, t.Z))
		t = V(t.X, t.Y, fondo)
		centro = V(centro.X, centro.Y, cara.Z + fondo / 2)
	end
	return { tam = t, centro = centro }
end
-- A qué distancia del cuello queda, de lado, el medio de su brazo (con el brazo en reposo).
local function lejosDelPecho(torso: BasePart, brazo: BasePart, lado: number): number
	local nombre = if lado == 1 then "RightShoulderRigAttachment" else "LeftShoulderRigAttachment"
	local a, b, cuello = punto(torso, nombre), punto(brazo, nombre), punto(torso, "NeckAttachment")
	return if a and b then math.abs(a.X - b.X - (if cuello then cuello.X else 0)) else (torso.Size.X + brazo.Size.X) / 2
end
local function brazoDe(personaje: Model, lado: number): BasePart?
	return miembro(personaje, if lado == 1 then "RightUpperArm" else "LeftUpperArm", if lado == 1 then "Right Arm" else "Left Arm")
end

-- Del piso a su cuello, con el cuerpo derecho: se suman sus partes por los puntos donde se unen.
local function altoDelCuello(personaje: Model, torso: BasePart, cuello: Vector3): number
	local humano, cadera = personaje:FindFirstChildOfClass("Humanoid"), miembro(personaje, "LowerTorso", "LowerTorso")
	if not humano or not cadera then
		return 3 + cuello.Y -- R6: dos de piernas y dos de pecho
	end
	local abajo, arriba = punto(cadera, "RootRigAttachment"), punto(cadera, "WaistRigAttachment")
	local cintura = punto(torso, "WaistRigAttachment")
	return humano.HipHeight - (if abajo then abajo.Y else -cadera.Size.Y / 2) + (if arriba then arriba.Y else cadera.Size.Y / 2)
		- (if cintura then cintura.Y else -torso.Size.Y / 2) + cuello.Y
end

-- Cómo es su cuerpo, en un renglón. Si cambia (termina de cargar o se pone otro traje), hay que volver a medirle el equipo.
function Modelos.cuerpo(personaje: Model): string
	local s = ""
	for _, nombre in { "Head", "UpperTorso", "Torso", "RightUpperArm", "LeftUpperArm" } do
		local p = personaje:FindFirstChild(nombre)
		if p and p:IsA("BasePart") then
			local sombrero = punto(p, "HatAttachment")
			s ..= string.format("%.1f %.1f %.1f %.1f|", p.Size.X, p.Size.Y, p.Size.Z, if sombrero then sombrero.Y else 0)
		end
	end
	return s
end

-- Los accesorios del avatar que se esconden bajo cada pieza, para que no se encimen.
Modelos.TAPA = {
	cabeza = { Enum.AccessoryType.Hat, Enum.AccessoryType.Hair },
	hombros = { Enum.AccessoryType.Shoulder, Enum.AccessoryType.Neck },
	espalda = { Enum.AccessoryType.Back },
} :: { [string]: { Enum.AccessoryType } }

-- Pone una pieza de equipo en el personaje. nil si todavía no tiene cuerpo.
function Modelos.equipo(personaje: Model, puesto: string, jefe: string): Puesto?
	local torso = miembro(personaje, "UpperTorso", "Torso")
	local cabeza = miembro(personaje, "Head", "Head")
	if not torso or not cabeza or not CASCOS[jefe] then
		return nil
	end
	local listo: Puesto = { modelos = {}, capa = nil }
	local suyo = ESCULPIDO[jefe] or ""
	local frente = medirCabeza(cabeza)
	local derecho = brazoDe(personaje, 1)
	-- de la orilla de un hombro a la del otro
	local hombros = if derecho then 2 * lejosDelPecho(torso, derecho, 1) + derecho.Size.X else torso.Size.X * 2
	if puesto == "cabeza" then
		local k = talla(frente.tam.X / 1.2, frente.tam.Y / 1.2, frente.tam.Z / 1.2)
		local lugar = CFrame.new(frente.centro)
		local m, pon = taller(cabeza, "Equipo", lugar, parejo(k))
		if not esculpida(m, cabeza, lugar, "Casco" .. suyo, k) then
			CASCOS[jefe](pon)
		end
		table.insert(listo.modelos, m)
	elseif puesto == "hombros" then
		local fn = HOMBRERAS[jefe]
		if fn then
			for _, lado in { -1, 1 } do
				local brazo = brazoDe(personaje, lado)
				if brazo then
					local k = entre((brazo.Size.X + brazo.Size.Z) / 2, 0.45, 1.8)
					local arriba = punto(brazo, if lado == 1 then "RightShoulderAttachment" else "LeftShoulderAttachment") or V(0, brazo.Size.Y / 2, 0)
					-- si el brazo está tan pegado que la hombrera taparía la cara, se hace a un lado
					local afuera = math.max(0, frente.tam.X * 0.43 - (lejosDelPecho(torso, brazo, lado) + lado * arriba.X - 0.56 * k))
					local lugar = P(arriba.X + lado * afuera, arriba.Y - 0.58 * k, arriba.Z)
					local m, pon = taller(brazo, "Equipo", lugar, k)
					if not esculpida(m, brazo, if lado == 1 then lugar else lugar * gira(0, 180), "Hombrera" .. suyo, k) then
						fn(pon, lado)
					end
					table.insert(listo.modelos, m)
				end
			end
		else -- un collar: de hombro a hombro, con su orilla de arriba en el cuello
			local grueso = if derecho then (torso.Size.Z + derecho.Size.Z) / 2 else torso.Size.Z
			local ancho = hombros / 4
			local k = talla(ancho, (ancho + grueso) / 2, grueso)
			local cuello = punto(torso, "NeckAttachment") or V(0, torso.Size.Y / 2, 0)
			local a, b = punto(torso, "RightCollarAttachment"), punto(torso, "LeftCollarAttachment")
			local lugar = P(cuello.X, cuello.Y - 0.8 * k.Y, if a and b then (a.Z + b.Z) / 2 else 0)
			local m, pon = taller(torso, "Equipo", lugar, parejo(k))
			if not esculpida(m, torso, lugar, "Collar" .. suyo, k) then
				collar(pon)
			end
			table.insert(listo.modelos, m)
		end
	else
		local info = CAPAS[jefe]
		local alto = 0.72
		-- tan larga como para llegarle a los tobillos y tan ancha como el pecho (o casi como los hombros, si es muy delgado)
		local cuello = punto(torso, "NeckAttachment") or V(0, torso.Size.Y / 2, 0)
		local punta = alto * 1.08 -- lo que baja su última fila
		for _, x in esculpidas[`Capa{suyo}{FILAS}`] or {} :: { Parte } do
			punta = math.max(punta, x.p.Size.Y / 2 - x.base.Position.Y)
		end
		local largo = (altoDelCuello(personaje, torso, cuello) - 0.4) / (alto * (FILAS - 1) + punta)
		local k = entre(math.min(math.max(torso.Size.X / 2, math.min(hombros * 0.47, 0.7)), largo / 0.75), 0.6, 1.8)
		largo = entre(largo, k * 0.75, k * 1.2)
		local atras = punto(torso, "BodyBackAttachment")
		local capa: Capa = { base = P(cuello.X, math.min(cuello.Y, torso.Size.Y / 2) - 0.08, (if atras then atras.Z else torso.Size.Z / 2) + 0.1 * k), alto = alto * largo, filas = {} }
		local m, pegar = taller(torso, "Equipo", CFrame.new(), k)
		for i = 1, FILAS do
			local fila = {}
			local _, partes = esculpida(m, torso, CFrame.new(), `Capa{suyo}{i}`, V(k, largo, k))
			for _, x in partes do
				table.insert(fila, { w = x.w, cf = x.base })
			end
			if #partes > 0 then
				capa.filas[i] = fila
				continue
			end
			local function pon(tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, forma: Enum.PartType?): (Part, Weld)
				local dentro = P(0, -alto / 2, 0) * cf
				local p, w = pegar(tam, dentro, color, material, forma)
				table.insert(fila, { w = w, cf = CFrame.new(dentro.Position * k) * dentro.Rotation })
				return p, w
			end
			local ancho = 1.7 + i * 0.17
			pon(V(ancho, alto * 1.16, 0.1), P(0, 0, 0), info.tela:Lerp(NEGRO, (i - 1) * 0.045), info.material)
			for _, x in { -1, 1 } do
				pon(V(0.12, alto * 1.16, 0.14), P(x * ancho / 2, 0, 0), info.orilla, METAL)
			end
			info.fila(pon, i, ancho, alto)
			capa.filas[i] = fila
		end
		listo.capa = capa
		table.insert(listo.modelos, m)
		Modelos.mecer(capa, 0, 0)
	end
	for _, m in listo.modelos do
		m.Parent = personaje
	end
	return listo
end

-- Mueve la tela: `prisa` = qué tan rápido va el personaje (0 a 1).
function Modelos.mecer(capa: Capa, ahora: number, prisa: number)
	local cf = capa.base
	for i, fila in capa.filas do
		local onda = math.sin(ahora * (2.2 + prisa * 5) - i * 0.9)
		local atras = if i == 1 then 0.1 + prisa * 0.62 else -0.012 + prisa * 0.05 + onda * (0.025 + prisa * 0.07)
		cf *= CFrame.Angles(-atras, 0, math.sin(ahora * 1.3 - i * 0.5) * 0.012)
		for _, q in fila do
			q.w.C0 = cf * q.cf
		end
		cf *= CFrame.new(0, -capa.alto, 0)
	end
end

return Modelos
