--!strict
-- Construye las ruinas con código: refugio, ruinas, templo del jefe y zona roja.
-- Norte (-Z): ruinas y templo. Sur (+Z): zona roja.
local Lighting = game:GetService("Lighting")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Config"))

export type Cofre = { id: string, tipo: string, parte: BasePart }
export type Datos = { carpeta: Folder, cofres: { Cofre }, enemigos: { { tipo: string, pos: Vector3 } } }

local Mapa = {}
local carpeta: Folder
local azar = Random.new(4207)

local PIEDRA = Color3.fromRGB(168, 158, 136)
local PIEDRA_OSCURA = Color3.fromRGB(120, 112, 98)
local ARENISCA = Color3.fromRGB(205, 182, 135)
local MUSGO = Color3.fromRGB(96, 128, 72)
local QUEMADA = Color3.fromRGB(82, 62, 60)

local function pieza(nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = carpeta
	return p
end

local function adorno(p: Part): Part
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function cilindro(nombre: string, diametro: number, alto: number, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = pieza(nombre, Vector3.new(alto, diametro, diametro), cf * CFrame.Angles(0, 0, math.rad(90)), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function luz(p: BasePart, color: Color3, rango: number, brillo: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = brillo
	l.Parent = p
end

local function columna(x: number, z: number, alto: number, color: Color3, entera: boolean)
	pieza("Base", Vector3.new(8, 2, 8), CFrame.new(x, 1, z), color, Enum.Material.Slate)
	cilindro("Columna", 5, alto, CFrame.new(x, 2 + alto / 2, z), color, Enum.Material.Limestone)
	if entera then
		pieza("Capitel", Vector3.new(8, 2, 8), CFrame.new(x, 3 + alto, z), color, Enum.Material.Slate)
	else
		-- trozo caído al lado
		local a = azar:NextNumber() * math.pi
		cilindro("Trozo", 5, 7, CFrame.new(x + 7, 2.4, z + 3) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(90), 0, 0), color, Enum.Material.Limestone)
	end
end

local function antorcha(x: number, z: number, color: Color3)
	cilindro("Antorcha", 1.6, 8, CFrame.new(x, 4, z), PIEDRA_OSCURA, Enum.Material.Slate)
	local llama = adorno(pieza("Llama", Vector3.new(2, 2, 2), CFrame.new(x, 9, z), color, Enum.Material.Neon))
	llama.Shape = Enum.PartType.Ball
	luz(llama, color, 28, 1.6)
	local fuego = Instance.new("Fire")
	fuego.Color = color
	fuego.SecondaryColor = color:Lerp(Color3.new(1, 1, 1), 0.4)
	fuego.Size = 5
	fuego.Heat = 8
	fuego.Parent = llama
end

local function arco(nombre: string, z: number, ancho: number, color: Color3)
	for _, lado in { -1, 1 } do
		pieza("Pilar", Vector3.new(9, 30, 9), CFrame.new(lado * (ancho / 2 + 4.5), 15, z), color, Enum.Material.Limestone)
	end
	pieza("Dintel", Vector3.new(ancho + 24, 6, 11), CFrame.new(0, 33, z), color, Enum.Material.Slate)
	local marca = adorno(pieza(nombre, Vector3.new(ancho, 1, 4), CFrame.new(0, 1, z), color, Enum.Material.Slate))
	marca.Transparency = 1
end

local function muro(x: number, z: number, largo: number, giro: number, color: Color3)
	-- muro roto: bloques de distinta altura
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	local n = math.floor(largo / 6)
	for i = 1, n do
		local alto = azar:NextNumber(5, 16)
		pieza("Muro", Vector3.new(6, alto, 4), base * CFrame.new((i - n / 2) * 6 - 3, alto / 2, 0), color, Enum.Material.Cobblestone)
	end
end

local function arbol(x: number, z: number, vivo: boolean)
	local alto = azar:NextNumber(14, 22)
	cilindro("Tronco", 3, alto, CFrame.new(x, alto / 2, z), Color3.fromRGB(92, 70, 50), Enum.Material.Wood)
	if vivo then
		for _ = 1, 3 do
			local d = azar:NextNumber(10, 15)
			local copa = adorno(pieza("Copa", Vector3.new(d, d, d), CFrame.new(x + azar:NextNumber(-4, 4), alto + azar:NextNumber(-1, 5), z + azar:NextNumber(-4, 4)), MUSGO, Enum.Material.Grass))
			copa.Shape = Enum.PartType.Ball
		end
	end
end

local cofres: { Cofre } = {}
local function cofre(id: string, tipo: string, x: number, z: number)
	local info = Config.Cofres[tipo]
	local parte = pieza(if tipo == "Elegido" then "CofreElegido" else "Cofre", Vector3.new(6, 3, 4), CFrame.new(x, 1.5, z), info.color, Enum.Material.Wood)
	parte:SetAttribute("CofreId", id)
	local tapa = adorno(pieza("Tapa", Vector3.new(6.2, 1.4, 4.2), CFrame.new(x, 3.7, z), info.color:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Wood))
	tapa.Parent = parte
	local cierre = adorno(pieza("Cierre", Vector3.new(1.2, 1.4, 0.4), CFrame.new(x, 2.8, z + 2.1), Color3.fromRGB(255, 215, 90), Enum.Material.Neon))
	cierre.Parent = parte
	luz(cierre, info.color, 14, 2)
	table.insert(cofres, { id = id, tipo = tipo, parte = parte } :: Cofre)
end

local function suelo(z: Config.Zona, color: Color3, material: Enum.Material, y: number)
	pieza("Suelo", Vector3.new(z.x1 - z.x0, 4, z.z1 - z.z0), CFrame.new((z.x0 + z.x1) / 2, y - 2, (z.z0 + z.z1) / 2), color, material)
end

local function luces()
	Lighting.ClockTime = 17.3
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(110, 95, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 120, 115)
	local aire = Instance.new("Atmosphere")
	aire.Density = 0.32
	aire.Color = Color3.fromRGB(235, 200, 160)
	aire.Decay = Color3.fromRGB(120, 80, 90)
	aire.Haze = 1.6
	aire.Parent = Lighting
	local brillo = Instance.new("BloomEffect")
	brillo.Intensity = 0.7
	brillo.Size = 20
	brillo.Threshold = 1.2
	brillo.Parent = Lighting
end

function Mapa.construir(): Datos
	local f = Instance.new("Folder")
	f.Name = "Mapa"
	f.Parent = workspace
	carpeta = f
	luces()

	-- Suelos. Todo está a la misma altura para que pelear sea limpio.
	pieza("Suelo", Vector3.new(440, 4, 1160), CFrame.new(0, -2.05, -90), Color3.fromRGB(142, 138, 88), Enum.Material.Grass)
	suelo(Config.Pueblo, ARENISCA, Enum.Material.Sandstone, 0)
	suelo(Config.Templo, Color3.fromRGB(74, 66, 88), Enum.Material.Slate, 0)
	suelo(Config.ZonaRoja, QUEMADA, Enum.Material.CrackedLava, 0)
	pieza("Camino", Vector3.new(18, 4, 400), CFrame.new(0, -1.95, -280), ARENISCA, Enum.Material.Cobblestone)
	pieza("Camino", Vector3.new(18, 4, 62), CFrame.new(0, -1.95, 110), ARENISCA, Enum.Material.Cobblestone)

	-- Acantilados que cierran el mundo
	for z = -660, 460, 40 do
		for _, lado in { -1, 1 } do
			local alto = azar:NextNumber(40, 75)
			pieza("Acantilado", Vector3.new(24, alto, 44), CFrame.new(lado * 214, alto / 2 - 2, z), PIEDRA_OSCURA, Enum.Material.Rock)
		end
	end
	for x = -200, 200, 40 do
		for _, z in { -676, 474 } do
			local alto = azar:NextNumber(45, 80)
			pieza("Acantilado", Vector3.new(44, alto, 24), CFrame.new(x, alto / 2 - 2, z), PIEDRA_OSCURA, Enum.Material.Rock)
		end
	end
	for _, m in {
		{ Vector3.new(4, 160, 1200), Vector3.new(203, 80, -90) }, { Vector3.new(4, 160, 1200), Vector3.new(-203, 80, -90) },
		{ Vector3.new(420, 160, 4), Vector3.new(0, 80, -663) }, { Vector3.new(420, 160, 4), Vector3.new(0, 80, 462) },
	} do
		local limite = pieza("Limite", m[1], CFrame.new(m[2]), PIEDRA, Enum.Material.SmoothPlastic)
		limite.Transparency = 1
	end

	-- ===== Refugio =====
	local aparicion = Instance.new("SpawnLocation")
	aparicion.Name = "Aparicion"
	aparicion.Anchored = true
	aparicion.Neutral = true
	aparicion.Duration = 0
	aparicion.Size = Vector3.new(14, 1, 14)
	aparicion.CFrame = CFrame.new(0, 0.2, 40) -- mira hacia -Z, donde está el primer cofre
	aparicion.Color = Color3.fromRGB(240, 210, 130)
	aparicion.Material = Enum.Material.Sandstone
	aparicion.Parent = carpeta
	cofre("elegido", "Elegido", 0, 5)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2 + 0.31
		columna(math.cos(a) * 70, math.sin(a) * 62, if i % 3 == 0 then 12 else 22, ARENISCA, i % 3 ~= 0)
	end
	for _, x in { -30, 30 } do
		for _, z in { -40, 40 } do
			antorcha(x, z, Color3.fromRGB(255, 170, 70))
		end
	end
	arco("EntradaRuinas", -82, 30, ARENISCA)
	arco("EntradaRoja", 82, 30, QUEMADA)
	-- estatua del primer cazador
	pieza("Pedestal", Vector3.new(12, 6, 12), CFrame.new(-45, 3, 0), PIEDRA, Enum.Material.Marble)
	pieza("Estatua", Vector3.new(5, 12, 4), CFrame.new(-45, 12, 0), PIEDRA, Enum.Material.Marble)
	pieza("Estatua", Vector3.new(3.4, 3.4, 3.4), CFrame.new(-45, 19.7, 0), PIEDRA, Enum.Material.Marble)
	pieza("Estatua", Vector3.new(1, 18, 2), CFrame.new(-40, 13, 0), Color3.fromRGB(255, 215, 90), Enum.Material.Neon)

	-- ===== Lo que no se debe tapar =====
	local comunes = { { -60, -130 }, { 85, -165 }, { -140, -205 }, { 130, -250 }, { -45, -275 }, { 60, -345 }, { -150, -360 }, { 150, -420 } }
	local raros = { { -170, -130 }, { 175, -330 }, { -100, -450 } }
	local enemigos: { { tipo: string, pos: Vector3 } } = {}
	for _, e in {
		{ "Guardian", -45, -155 }, { "Guardian", 50, -150 }, { "Guardian", 95, -200 }, { "Guardian", -110, -180 },
		{ "Espiritu", -30, -230 }, { "Espiritu", 120, -290 }, { "Guardian", 40, -270 }, { "Guardian", -90, -300 },
		{ "Espiritu", -140, -330 }, { "Guardian", 70, -380 }, { "Espiritu", 30, -420 }, { "Guardian", -60, -400 }, { "Espiritu", 165, -390 },
		{ "Espiritu", -80, 220 }, { "Guardian", 90, 240 }, { "Guardian", -110, 340 }, { "Espiritu", 110, 370 }, { "Espiritu", 0, 420 },
		{ "Coloso", 0, -570 },
	} :: { { any } } do
		table.insert(enemigos, { tipo = e[1], pos = Vector3.new(e[2], 0, e[3]) })
	end
	local libres: { Vector3 } = {}
	for _, grupo in { comunes, raros } do
		for _, c in grupo do
			table.insert(libres, Vector3.new(c[1], 0, c[2]))
		end
	end
	for _, e in enemigos do
		table.insert(libres, e.pos)
	end
	for i, c in comunes do
		cofre("comun" .. i, "Comun", c[1], c[2])
	end
	for i, c in raros do
		cofre("raro" .. i, "Raro", c[1], c[2])
	end

	-- ===== Ruinas y zona roja: piezas al azar (siempre iguales, semilla fija) =====
	local function sembrar(cuantos: number, z0: number, z1: number, color: Color3, vivo: boolean)
		local puestos, intentos = 0, 0
		while puestos < cuantos and intentos < 600 do
			intentos += 1
			local p = Vector3.new(azar:NextNumber(-185, 185), 0, azar:NextNumber(z0, z1))
			local libre = math.abs(p.X) > 22
			for _, q in libres do
				libre = libre and (q - p).Magnitude > 22
			end
			if libre then
				puestos += 1
				table.insert(libres, p)
				local tipo = azar:NextInteger(1, 5)
				if tipo <= 2 then
					columna(p.X, p.Z, azar:NextNumber(8, 24), color, azar:NextNumber() < 0.4)
				elseif tipo == 3 then
					muro(p.X, p.Z, azar:NextNumber(18, 32), azar:NextInteger(0, 3) * 45, color)
				elseif tipo == 4 then
					arbol(p.X, p.Z, vivo)
				else
					local d = azar:NextNumber(6, 11)
					pieza("Roca", Vector3.new(d, d * 0.8, d * 1.2), CFrame.new(p.X, d * 0.3, p.Z) * CFrame.Angles(azar:NextNumber(-0.3, 0.3), azar:NextNumber(0, 3), 0), PIEDRA_OSCURA, Enum.Material.Rock)
				end
			end
		end
	end
	sembrar(46, -470, -105, PIEDRA, true)
	for z = -120, -460, -68 do
		antorcha(-13, z, Color3.fromRGB(255, 170, 70))
		antorcha(13, z, Color3.fromRGB(255, 170, 70))
	end

	-- ===== Templo del Eclipse =====
	local morado = Color3.fromRGB(150, 70, 255)
	local oscuro = Color3.fromRGB(88, 78, 104)
	for _, lado in { -1, 1 } do
		pieza("MuroTemplo", Vector3.new(6, 26, 166), CFrame.new(lado * 83, 13, -560), oscuro, Enum.Material.Slate)
		pieza("MuroTemplo", Vector3.new(60, 26, 6), CFrame.new(lado * 50, 13, -477), oscuro, Enum.Material.Slate)
		for z = -500, -620, -40 do
			columna(lado * 73, z, 30, oscuro, true)
		end
		antorcha(lado * 24, -470, morado)
		antorcha(lado * 40, -632, morado)
	end
	pieza("MuroTemplo", Vector3.new(172, 26, 6), CFrame.new(0, 13, -643), oscuro, Enum.Material.Slate)
	for i = 0, 5 do -- pirámide al fondo, como telón
		pieza("Piramide", Vector3.new(120 - i * 18, 11, 14), CFrame.new(0, 26 + i * 11, -652), oscuro, Enum.Material.Slate)
	end
	local sol = adorno(cilindro("SolNegro", 34, 1.5, CFrame.new(0, 108, -648) * CFrame.Angles(math.rad(90), 0, 0), morado, Enum.Material.Neon))
	luz(sol, morado, 60, 3)
	local nucleo = adorno(cilindro("SolNegro", 29, 2, CFrame.new(0, 108, -647.5) * CFrame.Angles(math.rad(90), 0, 0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic))
	nucleo.CastShadow = false
	local marca = adorno(pieza("EntradaTemplo", Vector3.new(36, 1, 4), CFrame.new(0, 1, -470), oscuro, Enum.Material.Slate))
	marca.Transparency = 1
	local circulo = adorno(cilindro("Sello", 60, 0.2, CFrame.new(0, 0.1, -560), morado, Enum.Material.Neon))
	circulo.Transparency = 0.75

	-- ===== Zona roja =====
	local rojo = Color3.fromRGB(255, 50, 30)
	for _, c in { { "infernal1", "Infernal", 0, 300 }, { "infernal2", "Infernal", -165, 430 }, { "infernal3", "Infernal", 165, 430 }, { "raro4", "Raro", -160, 200 }, { "raro5", "Raro", 160, 200 } } :: { { any } } do
		cofre(c[1], c[2], c[3], c[4])
		table.insert(libres, Vector3.new(c[3], 0, c[4]))
	end
	local altar = adorno(cilindro("AltarInfernal", 50, 0.3, CFrame.new(0, 0.15, 300), rojo, Enum.Material.Neon))
	altar.Transparency = 0.6
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.39
		columna(math.cos(a) * 34, 300 + math.sin(a) * 34, if i % 2 == 0 then 20 else 9, QUEMADA, i % 2 == 0)
	end
	table.insert(libres, Vector3.new(0, 0, 300))
	sembrar(28, 175, 445, QUEMADA, false)
	for x = -190, 190, 20 do -- borde bien visible
		if math.abs(x) > 12 then
			local poste = pieza("BordeRojo", Vector3.new(2, 9, 2), CFrame.new(x, 4.5, 140), rojo, Enum.Material.Neon)
			poste.CanQuery = false
		end
	end
	local raya = adorno(pieza("BordeRojo", Vector3.new(400, 0.2, 2), CFrame.new(0, 0.1, 140), rojo, Enum.Material.Neon))
	raya.Transparency = 0.2
	antorcha(-20, 135, rojo)
	antorcha(20, 135, rojo)

	return { carpeta = f, cofres = cofres, enemigos = enemigos }
end

return Mapa
