--!strict
-- Construye el mundo con código. Norte (-Z): ruinas y templo del Guardián. Oeste (-X): tumba del Faraón.
-- Este (+X): campo del Señor de la Guerra. Sur (+Z): zona roja.
local Lighting = game:GetService("Lighting")
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))

export type Cofre = { id: string, tipo: string, parte: BasePart }
export type Datos = {
	carpeta: Folder, cofres: { Cofre }, enemigos: { { tipo: string, pos: Vector3 } },
	altar: Vector3, escondidas: { [string]: BasePart },
}

local Mapa = {}
local carpeta: Folder
local azar = Random.new(4207)

local PIEDRA = Color3.fromRGB(168, 158, 136)
local PIEDRA_OSCURA = Color3.fromRGB(120, 112, 98)
local ARENISCA = Color3.fromRGB(205, 182, 135)
local MUSGO = Color3.fromRGB(78, 108, 52)
local NOCHE = Color3.fromRGB(66, 72, 92) -- piedra azulada de las arenas
local ORO = Color3.fromRGB(255, 186, 70)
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

-- `base` mira hacia el lugar al que se entra.
local function arco(nombre: string, base: CFrame, ancho: number, color: Color3)
	for _, lado in { -1, 1 } do
		pieza("Pilar", Vector3.new(9, 30, 9), base * CFrame.new(lado * (ancho / 2 + 4.5), 15, 0), color, Enum.Material.Limestone)
	end
	pieza("Dintel", Vector3.new(ancho + 24, 6, 11), base * CFrame.new(0, 33, 0), color, Enum.Material.Slate)
	local marca = adorno(pieza(nombre, Vector3.new(ancho, 1, 4), base * CFrame.new(0, 1, 0), color, Enum.Material.Slate))
	marca.Transparency = 1
end

-- Tazón de piedra con fuego.
local function brasero(cf: CFrame, color: Color3)
	cilindro("Brasero", 3, 4, cf * CFrame.new(0, 2, 0), PIEDRA_OSCURA, Enum.Material.Slate)
	cilindro("Brasero", 6, 1.8, cf * CFrame.new(0, 4.8, 0), Color3.fromRGB(70, 56, 46), Enum.Material.Metal)
	local llama = adorno(cilindro("Llama", 4.6, 0.6, cf * CFrame.new(0, 5.7, 0), color, Enum.Material.Neon))
	luz(llama, color, 34, 1.8)
	local fuego = Instance.new("Fire")
	fuego.Color = color
	fuego.SecondaryColor = color:Lerp(Color3.new(1, 1, 1), 0.3)
	fuego.Size = 8
	fuego.Heat = 10
	fuego.Parent = llama
end

-- Aro de luz en el suelo: un disco dorado con otro de piedra encima. En las arenas todo queda por debajo de 0.35:
-- los avisos de los ataques se dibujan a 0.42 y el piso no los puede tapar.
local function aroSuelo(centro: Vector3, diametro: number, grosor: number, alto: number, brillo: Color3, piedra: Color3, material: Enum.Material)
	adorno(cilindro("Aro", diametro, 0.4, CFrame.new(centro + Vector3.new(0, alto - 0.2, 0)), brillo, Enum.Material.Neon))
	cilindro("Plataforma", diametro - grosor * 2, 0.4, CFrame.new(centro + Vector3.new(0, alto - 0.16, 0)), piedra, material)
end

local function estandarte(cf: CFrame, tela: Color3, dibujo: Color3)
	adorno(pieza("Tela", Vector3.new(6, 15, 0.4), cf, tela, Enum.Material.Fabric))
	adorno(pieza("Tela", Vector3.new(3, 3, 0.4), cf * CFrame.new(0, -7.6, 0) * CFrame.Angles(0, 0, math.rad(45)), tela, Enum.Material.Fabric))
	adorno(pieza("Emblema", Vector3.new(0.5, 11, 0.6), cf, dibujo, Enum.Material.Neon))
	for _, giro in { 0, 45 } do
		adorno(pieza("Emblema", Vector3.new(3, 3, 0.55), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(giro)), dibujo, Enum.Material.Neon))
		adorno(pieza("Tela", Vector3.new(2.4, 2.4, 0.65), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(giro)), tela, Enum.Material.Fabric))
	end
end

local function cadena(a: Vector3, b: Vector3, cuelga: number)
	local n = 9
	local antes = a
	for i = 1, n do
		local f = i / n
		local p = a:Lerp(b, f) - Vector3.new(0, math.sin(f * math.pi) * cuelga, 0)
		local largo = (p - antes).Magnitude
		adorno(pieza("Cadena", Vector3.new(if i % 2 == 0 then 1.8 else 0.7, if i % 2 == 0 then 0.7 else 1.8, largo * 1.05), CFrame.lookAt(antes:Lerp(p, 0.5), p), Color3.fromRGB(52, 48, 50), Enum.Material.CorrodedMetal))
		antes = p
	end
end

-- Emblema redondo con rayos (como el del altar de la referencia).
local function emblema(cf: CFrame, radio: number, color: Color3)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local giro = cf * CFrame.Angles(0, 0, a)
		adorno(pieza("Emblema", Vector3.new(radio * 0.41, 0.7, 0.7), giro * CFrame.new(0, radio, 0), color, Enum.Material.Neon))
		if i % 4 == 0 then
			adorno(pieza("Emblema", Vector3.new(0.7, radio * 2, 0.5), giro * CFrame.new(0, radio * 0.75, 0), color, Enum.Material.Neon))
		elseif i % 2 == 0 then
			adorno(pieza("Emblema", Vector3.new(0.5, radio * 0.5, 0.5), giro * CFrame.new(0, radio * 1.2, 0), color, Enum.Material.Neon))
		end
	end
	local centro = adorno(pieza("Emblema", Vector3.new(radio * 0.5, radio * 0.5, 0.9), cf * CFrame.Angles(0, 0, math.rad(45)), color, Enum.Material.Neon))
	luz(centro, color, 45, 2.5)
end

-- Estatua gigante encapuchada.
local function encapuchado(cf: CFrame, piedra: Color3, brillo: Color3)
	for i = 0, 4 do
		pieza("Estatua", Vector3.new(15 - i * 1.7, 8, 10 - i), cf * CFrame.new(0, 4 + i * 7.6, 0), piedra, Enum.Material.Slate)
	end
	for _, lado in { -1, 1 } do
		pieza("Estatua", Vector3.new(4, 16, 5), cf * CFrame.new(lado * 5.6, 27, -2.5) * CFrame.Angles(math.rad(35), 0, math.rad(-lado * 14)), piedra, Enum.Material.Slate)
		adorno(pieza("Ojo", Vector3.new(1, 0.45, 0.4), cf * CFrame.new(lado * 1.1, 42, -3.9), brillo, Enum.Material.Neon))
	end
	local capucha = pieza("Estatua", Vector3.new(8.4, 9, 8), cf * CFrame.new(0, 42, 0), piedra, Enum.Material.Slate)
	capucha.Shape = Enum.PartType.Ball
	adorno(pieza("Sombra", Vector3.new(4.4, 5, 1), cf * CFrame.new(0, 41.6, -3.4), Color3.fromRGB(12, 12, 18), Enum.Material.SmoothPlastic))
	adorno(pieza("Emblema", Vector3.new(2.4, 2.4, 0.5), cf * CFrame.new(0, 29, -5.4) * CFrame.Angles(0, 0, math.rad(45)), brillo, Enum.Material.Neon))
end

-- Estatua con cabeza de chacal para la tumba.
local function chacal(cf: CFrame, piedra: Color3, brillo: Color3)
	pieza("Pedestal", Vector3.new(14, 5, 14), cf * CFrame.new(0, 2.5, 0), piedra, Enum.Material.Sandstone)
	for _, lado in { -1, 1 } do
		pieza("Estatua", Vector3.new(3.6, 14, 5), cf * CFrame.new(lado * 2.3, 12, 0), piedra, Enum.Material.Slate)
		pieza("Estatua", Vector3.new(3, 15, 3.6), cf * CFrame.new(lado * 6.2, 25, -0.5), piedra, Enum.Material.Slate)
		pieza("Oreja", Vector3.new(1.3, 6.5, 1.6), cf * CFrame.new(lado * 1.9, 42.5, 1) * CFrame.Angles(0, 0, math.rad(-lado * 8)), piedra, Enum.Material.Slate)
		adorno(pieza("Ojo", Vector3.new(0.5, 0.7, 1.2), cf * CFrame.new(lado * 2.3, 38, -2.2), brillo, Enum.Material.Neon))
	end
	pieza("Estatua", Vector3.new(9.5, 14, 5.5), cf * CFrame.new(0, 26, 0), piedra, Enum.Material.Slate)
	adorno(pieza("Collar", Vector3.new(9.8, 2.4, 6), cf * CFrame.new(0, 32, 0), ORO, Enum.Material.Metal))
	pieza("Estatua", Vector3.new(4.6, 5.4, 5), cf * CFrame.new(0, 37, 0), piedra, Enum.Material.Slate)
	pieza("Hocico", Vector3.new(2.4, 2.2, 5), cf * CFrame.new(0, 36, -4.2), piedra, Enum.Material.Slate)
end

local function suelo(z: Config.Zona, color: Color3, material: Enum.Material, y: number)
	pieza("Suelo", Vector3.new(z.x1 - z.x0, 4, z.z1 - z.z0), CFrame.new((z.x0 + z.x1) / 2, y - 2, (z.z0 + z.z1) / 2), color, material)
end

type Estilo = { suelo: Color3, material: Enum.Material, piedra: Color3, brillo: Color3, fuego: Color3, tela: Color3 }
-- Arena redonda para un jefe. `base` está en el centro y mira hacia el altar (la entrada queda detrás).
local function arena(zona: Config.Zona, base: CFrame, e: Estilo)
	local centro = base.Position
	suelo(zona, Color3.fromRGB(24, 30, 52), Enum.Material.Glass, 0) -- agua oscura
	adorno(cilindro("Orilla", 146, 0.4, CFrame.new(centro + Vector3.new(0, -0.18, 0)), e.piedra:Lerp(Color3.new(0, 0, 0), 0.35), Enum.Material.Cobblestone))
	aroSuelo(centro, 136, 0.9, 0.05, e.brillo, e.suelo, e.material)
	aroSuelo(centro, 106, 0.6, 0.13, e.brillo, e.suelo, e.material)
	aroSuelo(centro, 58, 0.8, 0.21, e.brillo, e.suelo:Lerp(e.piedra, 0.5), e.material)
	aroSuelo(centro, 22, 0.6, 0.29, e.brillo, e.suelo, e.material)
	for i = 0, 7 do -- rayos dibujados entre los aros
		local giro = base * CFrame.Angles(0, i / 8 * math.pi * 2 + math.pi / 8, 0)
		adorno(pieza("Raya", Vector3.new(0.5, 0.2, 23), giro * CFrame.new(0, 0.12, -41), e.brillo, Enum.Material.Neon))
	end
	-- pilares rotos y fuego alrededor, dejando libre la entrada y el altar
	local tapas: { Vector3 } = {}
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2 + math.pi / 12
		local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
		if math.abs(dir.X) > 0.4 then
			local cf = base * CFrame.new(dir * 71)
			if i % 2 == 0 then
				local alto = if dir.Z < 0 then 34 else azar:NextNumber(16, 26)
				pieza("Pilar", Vector3.new(9, 3, 9), cf * CFrame.new(0, 1.5, 0), e.piedra, Enum.Material.Slate)
				pieza("Pilar", Vector3.new(6.5, alto, 6.5), cf * CFrame.new(0, alto / 2, 0), e.piedra, Enum.Material.Cobblestone)
				pieza("Pilar", Vector3.new(8.4, 2.6, 8.4), cf * CFrame.new(0, alto, 0) * CFrame.Angles(0, azar:NextNumber(0, 1), azar:NextNumber(-0.12, 0.12)), e.piedra, Enum.Material.Slate)
				table.insert(tapas, (cf * CFrame.new(0, alto - 1, 0)).Position)
				estandarte(CFrame.lookAt((cf * CFrame.new(-dir * 3.8 + Vector3.new(0, alto - 11, 0))).Position, Vector3.new(centro.X, alto - 11, centro.Z)), e.tela, e.brillo)
			else
				brasero(cf, e.fuego)
			end
		end
	end
	for i = 1, #tapas - 1 do
		if (tapas[i] - tapas[i + 1]).Magnitude < 90 then
			cadena(tapas[i], tapas[i + 1], 7)
		end
	end
	-- niebla baja sobre el agua
	local niebla = adorno(pieza("Niebla", Vector3.new(150, 1, 150), CFrame.new(centro + Vector3.new(0, 1, 0)), NOCHE, Enum.Material.SmoothPlastic))
	niebla.Transparency = 1
	local humo = Instance.new("ParticleEmitter")
	humo.Texture = "rbxasset://textures/particles/smoke_main.dds"
	humo.Color = ColorSequence.new(Color3.fromRGB(110, 125, 175))
	humo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.86), NumberSequenceKeypoint.new(1, 1) })
	humo.Size = NumberSequence.new(14, 22)
	humo.Lifetime = NumberRange.new(6, 9)
	humo.Speed = NumberRange.new(0.5, 2)
	humo.Rate = 9
	humo.Parent = niebla
end

-- Escalinata con el emblema encima, al fondo de una arena.
local function altar(base: CFrame, e: Estilo)
	for i = 0, 3 do
		pieza("Escalon", Vector3.new(34 - i * 3, 1.3 * (i + 1), 16 - i * 3), base * CFrame.new(0, 0.65 * (i + 1), -69 - i * 1.5), e.piedra, Enum.Material.Slate)
	end
	for _, lado in { -1, 1 } do
		brasero(base * CFrame.new(lado * 21, 0, -64), e.fuego)
	end
	emblema(base * CFrame.new(0, 13, -73), 5, e.brillo)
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

-- Un letrero de tecla sobre una pieza (la forja, el altar).
local function aviso(p: BasePart, nombre: string, accion: string, titulo: string)
	local x = Instance.new("ProximityPrompt")
	x.Name = nombre
	x.ActionText = accion
	x.ObjectText = titulo
	x.MaxActivationDistance = 14
	x.RequiresLineOfSight = false
	x.KeyboardKeyCode = Enum.KeyCode.T
	x.GamepadKeyCode = Enum.KeyCode.DPadUp
	x.Parent = p
end

-- ===== Lugares secretos =====
-- La piedra donde está clavada el arma. El arma la dibuja cada cliente (sólo si ese jugador aún no la tiene).
local escondidas: { [string]: BasePart } = {}
local function piedraSecreta(id: string, cf: CFrame, color: Color3, brillo: Color3)
	pieza("Peana", Vector3.new(11, 0.8, 11), cf * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, math.rad(45), 0), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Slate)
	pieza("Peana", Vector3.new(8.4, 0.8, 8.4), cf * CFrame.new(0, 1, 0), color, Enum.Material.Slate)
	local piedra = pieza("PiedraSecreta", Vector3.new(4.6, 2.6, 4.6), cf * CFrame.new(0, 2.6, 0), color, Enum.Material.Rock)
	piedra:SetAttribute("Escondida", id)
	luz(piedra, brillo, 18, 1.6)
	escondidas[id] = piedra
end

-- Cuarto con una sola entrada. `base` mira hacia adentro; la puerta queda detrás (+Z).
local function cuarto(base: CFrame, ancho: number, fondo: number, alto: number, color: Color3)
	local lado = (ancho - 8) / 2
	pieza("MuroSecreto", Vector3.new(ancho + 2, alto, 2), base * CFrame.new(0, alto / 2, -fondo / 2), color, Enum.Material.Cobblestone)
	for _, k in { -1, 1 } do
		pieza("MuroSecreto", Vector3.new(2, alto, fondo), base * CFrame.new(k * ancho / 2, alto / 2, 0), color, Enum.Material.Cobblestone)
		pieza("MuroSecreto", Vector3.new(lado, alto, 2), base * CFrame.new(k * (4 + lado / 2), alto / 2, fondo / 2), color, Enum.Material.Cobblestone)
	end
	pieza("MuroSecreto", Vector3.new(8, alto - 10, 2), base * CFrame.new(0, 5 + alto / 2, fondo / 2), color, Enum.Material.Cobblestone)
end

local function secretos()
	-- Hoja del Alba: al noroeste, pasando las ruinas. La hiedra de la puerta se atraviesa.
	local sol = Color3.fromRGB(255, 232, 170)
	local base = CFrame.new(-186, 0, -505) * CFrame.Angles(0, math.rad(90), 0)
	cuarto(base, 22, 24, 17, PIEDRA)
	for _, h in { { 0, 5, 9, 11 }, { -9, 8, 6, 13 }, { 8.6, 6, 7, 9 }, { 2, 14.5, 12, 5 } } do
		adorno(pieza("Hiedra", Vector3.new(h[3], h[4], 0.9), base * CFrame.new(h[1], h[2], 13.2), MUSGO, Enum.Material.Grass))
	end
	for _, k in { -1, 1 } do -- techo roto: por el hueco entra el sol
		pieza("TechoSecreto", Vector3.new(6, 1.6, 26), base * CFrame.new(k * 8.6, 17.6, 0) * CFrame.Angles(0, 0, math.rad(k * -5)), PIEDRA, Enum.Material.Slate)
		for i = 0, 3 do
			local flor = adorno(pieza("Flor", Vector3.new(1, 1, 1), base * CFrame.new(k * (5.4 + i % 2 * 2.4), 0.5, i * 5.2 - 8), Color3.fromRGB(255, 250, 235), Enum.Material.Neon))
			flor.Shape = Enum.PartType.Ball
			adorno(pieza("Tallo", Vector3.new(2.6, 0.5, 2.6), base * CFrame.new(k * (5.4 + i % 2 * 2.4), 0.2, i * 5.2 - 8), MUSGO, Enum.Material.Grass))
		end
	end
	piedraSecreta("Alba", base * CFrame.new(0, 0, -3), PIEDRA, sol)
	local rayo = adorno(cilindro("RayoDeSol", 8, 46, base * CFrame.new(0, 23, -3), sol, Enum.Material.Neon))
	rayo.Transparency = 0.86
	rayo.CastShadow = false

	-- Arco de Ra: en la tumba, detrás del obelisco de la esquina.
	base = CFrame.new(-374, 0, -190) * CFrame.Angles(0, math.rad(135), 0)
	piedraSecreta("Arco", base, Color3.fromRGB(112, 88, 58), ORO)
	pieza("MuroRoto", Vector3.new(9, 8, 2.4), base * CFrame.new(-5, 4, 12), Color3.fromRGB(112, 88, 58), Enum.Material.Sandstone)
	pieza("MuroRoto", Vector3.new(5, 4.6, 2.4), base * CFrame.new(2.4, 2.3, 12.6) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(112, 88, 58), Enum.Material.Sandstone)
	emblema(base * CFrame.new(0, 11, -7), 4.4, ORO)
	pieza("Obelisco", Vector3.new(3, 13, 3), base * CFrame.new(-7, 6.5, -5), Color3.fromRGB(112, 88, 58), Enum.Material.Sandstone)
	pieza("Obelisco", Vector3.new(3, 9, 3), base * CFrame.new(7, 4.5, -5), Color3.fromRGB(112, 88, 58), Enum.Material.Sandstone)

	-- Guadaña del Olvido: la cripta sin nombre, al oeste de la zona roja.
	local luna = Color3.fromRGB(190, 90, 255)
	local negra = Color3.fromRGB(46, 38, 54)
	base = CFrame.new(-187, 0, 300) * CFrame.Angles(0, math.rad(90), 0)
	cuarto(base, 22, 24, 15, negra)
	pieza("TechoSecreto", Vector3.new(26, 2, 28), base * CFrame.new(0, 16, 0), negra, Enum.Material.Slate)
	pieza("TechoSecreto", Vector3.new(14, 3, 30), base * CFrame.new(0, 18, 0), negra, Enum.Material.Slate)
	local disco = CFrame.new(0, 9.6, -10.6) * CFrame.Angles(math.rad(90), 0, 0)
	adorno(cilindro("LunaNegra", 8, 0.4, base * disco, luna, Enum.Material.Neon))
	adorno(cilindro("LunaNegra", 7, 0.6, base * disco * CFrame.new(0.5, 0.1, 0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic))
	piedraSecreta("Guadana", base * CFrame.new(0, 0, -3), negra, luna)
	local foco = adorno(pieza("Foco", Vector3.one, base * CFrame.new(1, 9, 4), luna, Enum.Material.SmoothPlastic))
	foco.Transparency = 1
	luz(foco, Color3.fromRGB(225, 185, 255), 24, 2.4) -- sin esto la hoja negra no se distingue
	for _, k in { -1, 1 } do
		pieza("Lapida", Vector3.new(3, 4.6, 1), base * CFrame.new(k * 8.6, 2.3, 17) * CFrame.Angles(math.rad(k * 6), 0, math.rad(k * 5)), PIEDRA_OSCURA, Enum.Material.Slate)
		local vela = adorno(cilindro("Vela", 0.7, 2, base * CFrame.new(k * 6.4, 1, 5), Color3.fromRGB(220, 210, 235), Enum.Material.SmoothPlastic))
		local llama = adorno(pieza("Llama", Vector3.new(0.5, 0.9, 0.5), vela.CFrame + Vector3.new(0, 1.4, 0), luna, Enum.Material.Neon))
		luz(llama, luna, 12, 1.4)
	end
end

-- Altar del refugio: aquí se elige qué poder vive en ti. Seis cristales, uno por poder.
local ALTAR = Vector3.new(-28, 0, 0)
local function altarPoderes()
	local magia = Color3.fromRGB(150, 110, 255)
	aroSuelo(ALTAR, 21, 0.6, 0.35, magia, PIEDRA_OSCURA, Enum.Material.Cobblestone)
	aroSuelo(ALTAR, 11, 0.5, 0.5, magia, PIEDRA_OSCURA, Enum.Material.Slate)
	local mesa = cilindro("AltarPoderes", 5, 3, CFrame.new(ALTAR + Vector3.new(0, 1.5, 0)), PIEDRA, Enum.Material.Marble)
	cilindro("AltarPoderes", 6.4, 0.7, CFrame.new(ALTAR + Vector3.new(0, 3.2, 0)), PIEDRA, Enum.Material.Marble)
	local gema = adorno(pieza("GemaAltar", Vector3.new(1.7, 1.7, 1.7), CFrame.new(ALTAR + Vector3.new(0, 6, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(35)), magia, Enum.Material.Neon))
	luz(gema, magia, 26, 2)
	aviso(mesa, "Vincular", "Elegir poder", "Altar de poderes")
	local i = 0
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		if f.tipo == "poder" and f.origen ~= "pase" then
			local a = i / 6 * math.pi * 2 + math.pi / 6
			i += 1
			local pos = ALTAR + Vector3.new(math.cos(a) * 8.4, 0, math.sin(a) * 8.4)
			pieza("Pilarcito", Vector3.new(1.8, 3.4, 1.8), CFrame.new(pos + Vector3.new(0, 1.7, 0)), PIEDRA_OSCURA, Enum.Material.Slate)
			adorno(pieza("CristalAltar", Vector3.new(0.9, 2.2, 0.9), CFrame.new(pos + Vector3.new(0, 4.7, 0)) * CFrame.Angles(0, a, math.rad(10)), f.color, Enum.Material.Neon))
		end
	end
end

local function luces() -- noche azul con fuego dorado, como en las referencias
	Lighting.ClockTime = 18.4
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(92, 94, 128)
	Lighting.OutdoorAmbient = Color3.fromRGB(112, 118, 158)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.6
	local aire = Instance.new("Atmosphere")
	aire.Density = 0.3
	aire.Color = Color3.fromRGB(110, 120, 175)
	aire.Decay = Color3.fromRGB(60, 45, 90)
	aire.Haze = 1.4
	aire.Parent = Lighting
	local brillo = Instance.new("BloomEffect")
	brillo.Intensity = 0.8
	brillo.Size = 22
	brillo.Threshold = 1.1
	brillo.Parent = Lighting
	local color = Instance.new("ColorCorrectionEffect")
	color.Contrast = 0.08
	color.Saturation = 0.12
	color.Parent = Lighting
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
	suelo(Config.ZonaRoja, QUEMADA, Enum.Material.CrackedLava, 0)
	pieza("Camino", Vector3.new(18, 4, 400), CFrame.new(0, -1.95, -280), ARENISCA, Enum.Material.Cobblestone)
	pieza("Camino", Vector3.new(18, 4, 62), CFrame.new(0, -1.95, 110), ARENISCA, Enum.Material.Cobblestone)
	for _, lado in { -1, 1 } do -- caminos a la tumba y al campo de batalla
		pieza("Camino", Vector3.new(226, 4, 18), CFrame.new(lado * 113, -1.97, -260), ARENISCA, Enum.Material.Cobblestone)
		pieza("Suelo", Vector3.new(34, 4, 60), CFrame.new(lado * 210, -2.02, -260), PIEDRA_OSCURA, Enum.Material.Slate)
	end

	-- Acantilados que cierran el mundo
	for z = -660, 460, 40 do
		for _, lado in { -1, 1 } do
			local alto = azar:NextNumber(40, 75)
			if z ~= -260 then -- por ahí se entra a la tumba y al campo
				pieza("Acantilado", Vector3.new(24, alto, 44), CFrame.new(lado * 214, alto / 2 - 2, z), PIEDRA_OSCURA, Enum.Material.Rock)
			end
		end
	end
	for x = -200, 200, 40 do
		for _, z in { -676, 474 } do
			local alto = azar:NextNumber(45, 80)
			pieza("Acantilado", Vector3.new(44, alto, 24), CFrame.new(x, alto / 2 - 2, z), PIEDRA_OSCURA, Enum.Material.Rock)
		end
	end
	for _, lado in { -1, 1 } do
		for i = 0, 4 do
			for _, z in { -354, -166 } do
				local alto = azar:NextNumber(45, 80)
				pieza("Acantilado", Vector3.new(44, alto, 24), CFrame.new(lado * (232 + i * 40), alto / 2 - 2, z), PIEDRA_OSCURA, Enum.Material.Rock)
			end
			local alto = azar:NextNumber(50, 85)
			pieza("Acantilado", Vector3.new(24, alto, 44), CFrame.new(lado * 399, alto / 2 - 2, -340 + i * 40), PIEDRA_OSCURA, Enum.Material.Rock)
		end
	end
	for _, m in {
		{ Vector3.new(4, 160, 392), Vector3.new(203, 80, -478) }, { Vector3.new(4, 160, 392), Vector3.new(-203, 80, -478) },
		{ Vector3.new(4, 160, 748), Vector3.new(203, 80, 136) }, { Vector3.new(4, 160, 748), Vector3.new(-203, 80, 136) },
		{ Vector3.new(190, 160, 4), Vector3.new(296, 80, -343) }, { Vector3.new(190, 160, 4), Vector3.new(-296, 80, -343) },
		{ Vector3.new(190, 160, 4), Vector3.new(296, 80, -177) }, { Vector3.new(190, 160, 4), Vector3.new(-296, 80, -177) },
		{ Vector3.new(4, 160, 170), Vector3.new(389, 80, -260) }, { Vector3.new(4, 160, 170), Vector3.new(-389, 80, -260) },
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
	aparicion.TopSurface = Enum.SurfaceType.Smooth
	aparicion.BottomSurface = Enum.SurfaceType.Smooth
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
	arco("EntradaRuinas", CFrame.new(0, 0, -82), 30, ARENISCA)
	arco("EntradaRoja", CFrame.new(0, 0, 82), 30, QUEMADA)
	arco("EntradaTumba", CFrame.new(-206, 0, -260) * CFrame.Angles(0, math.rad(90), 0), 22, ARENISCA)
	arco("EntradaCampo", CFrame.new(206, 0, -260) * CFrame.Angles(0, math.rad(-90), 0), 22, QUEMADA)
	-- zona de mejoras: la forja
	pieza("PisoForja", Vector3.new(26, 0.6, 26), CFrame.new(46, 0.1, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
	local yunque = pieza("Forja", Vector3.new(7, 2, 3.4), CFrame.new(46, 4.6, 0), Color3.fromRGB(62, 62, 72), Enum.Material.Metal)
	pieza("Yunque", Vector3.new(3, 3, 2.4), CFrame.new(46, 2.1, 0), Color3.fromRGB(50, 50, 58), Enum.Material.Metal)
	pieza("Yunque", Vector3.new(5, 0.8, 3.4), CFrame.new(46, 0.8, 0), Color3.fromRGB(50, 50, 58), Enum.Material.Metal)
	pieza("Horno", Vector3.new(9, 12, 10), CFrame.new(57, 6, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
	pieza("Horno", Vector3.new(5, 12, 5), CFrame.new(58, 18, 0), PIEDRA_OSCURA, Enum.Material.Cobblestone)
	local boca = adorno(pieza("Llama", Vector3.new(0.6, 5, 5), CFrame.new(52.4, 4, 0), Color3.fromRGB(255, 130, 40), Enum.Material.Neon))
	luz(boca, Color3.fromRGB(255, 140, 50), 34, 2.4)
	emblema(CFrame.new(51.8, 15.5, 0) * CFrame.Angles(0, math.rad(90), 0), 2.6, ORO)
	aviso(yunque, "Forjar", "Mejorar", "Zona de mejoras")
	altarPoderes()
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
		{ "Centinela", -45, -155 }, { "Centinela", 50, -150 }, { "Centinela", 95, -200 }, { "Centinela", -110, -180 },
		{ "Espiritu", -30, -230 }, { "Espiritu", 120, -290 }, { "Centinela", 40, -270 }, { "Centinela", -90, -300 },
		{ "Espiritu", -140, -330 }, { "Centinela", 70, -380 }, { "Espiritu", 30, -420 }, { "Centinela", -60, -400 }, { "Espiritu", 165, -390 },
		{ "Espiritu", -80, 220 }, { "Centinela", 90, 240 }, { "Centinela", -110, 340 }, { "Espiritu", 110, 370 }, { "Espiritu", 0, 420 },
		{ "JefePiedra", 0, -560 }, { "JefeFaraon", -306, -260 }, { "JefeGuerra", 306, -260 },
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
			local libre = math.abs(p.X) > 22 and math.abs(p.Z + 260) > 24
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

	-- ===== Templo del Guardián de Piedra =====
	local templo: Estilo = {
		suelo = Color3.fromRGB(58, 62, 82), material = Enum.Material.Cobblestone, piedra = NOCHE, brillo = ORO,
		fuego = Color3.fromRGB(255, 150, 50), tela = Color3.fromRGB(38, 48, 98),
	}
	local base = CFrame.new(0, 0, -560)
	arena(Config.Templo, base, templo)
	altar(base, templo)
	for _, lado in { -1, 1 } do
		pieza("MuroTemplo", Vector3.new(6, 26, 166), CFrame.new(lado * 83, 13, -560), NOCHE, Enum.Material.Cobblestone)
		pieza("MuroTemplo", Vector3.new(60, 26, 6), CFrame.new(lado * 50, 13, -477), NOCHE, Enum.Material.Cobblestone)
		brasero(CFrame.new(lado * 25, 0, -468), templo.fuego)
		encapuchado(CFrame.new(lado * 46, 0, -648) * CFrame.Angles(0, math.rad(180 + lado * 12), 0), NOCHE, ORO)
		pieza("Puerta", Vector3.new(9, 52, 10), CFrame.new(lado * 16, 26, -648), NOCHE, Enum.Material.Cobblestone)
		pieza("Puerta", Vector3.new(16, 6, 12), CFrame.new(lado * 8, 56, -648) * CFrame.Angles(0, 0, math.rad(-lado * 32)), NOCHE, Enum.Material.Slate)
		for _, q in { { 80, 30 }, { 60, 90 }, { 82, 130 } } do -- hiedra sobre los muros
			adorno(pieza("Hiedra", Vector3.new(7, 9, 26), CFrame.new(lado * 82.6, 23, -480 - q[2]), MUSGO, Enum.Material.Grass))
		end
	end
	pieza("MuroTemplo", Vector3.new(172, 26, 6), CFrame.new(0, 13, -657), NOCHE, Enum.Material.Cobblestone)
	local portal = adorno(pieza("Portal", Vector3.new(24, 50, 1), CFrame.new(0, 27, -650), Color3.fromRGB(110, 150, 235), Enum.Material.Neon))
	portal.Transparency = 0.55
	luz(portal, Color3.fromRGB(120, 160, 255), 60, 1.5)
	for i, x in { -72, 72 } do -- cascadas de luz a los lados
		local agua = adorno(pieza("Cascada", Vector3.new(8, 60, 1), CFrame.new(x, 30, -652 + i), Color3.fromRGB(130, 170, 240), Enum.Material.Glass))
		agua.Transparency = 0.35
	end
	local marca = adorno(pieza("EntradaTemplo", Vector3.new(36, 1, 4), CFrame.new(0, 1, -470), NOCHE, Enum.Material.Slate))
	marca.Transparency = 1

	-- ===== Tumba del Faraón Maldito =====
	local verde = Color3.fromRGB(140, 255, 100)
	local arenaOscura = Color3.fromRGB(112, 88, 58)
	local tumba: Estilo = {
		suelo = Color3.fromRGB(92, 74, 52), material = Enum.Material.Sandstone, piedra = arenaOscura, brillo = ORO,
		fuego = verde, tela = Color3.fromRGB(30, 36, 78),
	}
	base = CFrame.new(-306, 0, -260) * CFrame.Angles(0, math.rad(90), 0)
	arena(Config.Tumba, base, tumba)
	altar(base, tumba)
	for _, lado in { -1, 1 } do
		chacal(base * CFrame.new(lado * 36, 0, -70) * CFrame.Angles(0, math.rad(180 + lado * 25), 0), Color3.fromRGB(58, 50, 56), verde)
		for k = 0, 1 do -- obeliscos con jeroglíficos
			local o = base * CFrame.new(lado * 60, 0, 48 - k * 96)
			pieza("Obelisco", Vector3.new(7, 34, 7), o * CFrame.new(0, 17, 0), arenaOscura, Enum.Material.Sandstone)
			pieza("Obelisco", Vector3.new(4.4, 4.4, 4.4), o * CFrame.new(0, 35, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)), ORO, Enum.Material.Metal)
			for y = 1, 6 do
				adorno(pieza("Jeroglifico", Vector3.new(0.3, if y % 2 == 0 then 2.6 else 1.2, if y % 2 == 0 then 1 else 2.6), o * CFrame.new(-lado * 3.5, y * 4.6, 0), ORO, Enum.Material.Neon))
			end
		end
	end
	pieza("Sarcofago", Vector3.new(9, 22, 5), base * CFrame.new(0, 13, -77), Color3.fromRGB(205, 160, 70), Enum.Material.Metal)
	for i = 0, 4 do -- pirámide al fondo
		pieza("Piramide", Vector3.new(130 - i * 26, 16, 20), base * CFrame.new(0, 52 + i * 16, -100), arenaOscura, Enum.Material.Sandstone)
	end

	-- ===== Campo del Señor de la Guerra =====
	local brasa = Color3.fromRGB(255, 115, 35)
	local guerra: Estilo = {
		suelo = Color3.fromRGB(64, 52, 56), material = Enum.Material.Basalt, piedra = Color3.fromRGB(74, 64, 72), brillo = brasa,
		fuego = brasa, tela = Color3.fromRGB(48, 32, 88),
	}
	base = CFrame.new(306, 0, -260) * CFrame.Angles(0, math.rad(-90), 0)
	arena(Config.Campo, base, guerra)
	altar(base, guerra)
	for i = 0, 15 do -- espadas clavadas de guerreros vencidos
		local a = i / 16 * math.pi * 2 + 0.2
		if math.abs(math.sin(a)) > 0.3 then
			local cf = base * CFrame.new(math.sin(a) * (74 + (i % 3) * 3), 0, math.cos(a) * (72 + (i % 2) * 3)) * CFrame.Angles(azar:NextNumber(-0.35, 0.35), azar:NextNumber(0, 3), azar:NextNumber(-0.35, 0.35))
			adorno(pieza("EspadaRota", Vector3.new(1.3, 13, 0.4), cf * CFrame.new(0, 6, 0), Color3.fromRGB(96, 88, 86), Enum.Material.CorrodedMetal))
			adorno(pieza("EspadaRota", Vector3.new(4.6, 0.8, 0.9), cf * CFrame.new(0, 12.4, 0), Color3.fromRGB(120, 86, 48), Enum.Material.CorrodedMetal))
			adorno(pieza("EspadaRota", Vector3.new(0.7, 3.6, 0.7), cf * CFrame.new(0, 14.4, 0), Color3.fromRGB(60, 42, 36), Enum.Material.Leather))
		end
	end
	for i, t in { { -62, 60 }, { -38, 92 }, { -14, 70 }, { 12, 112 }, { 36, 80 }, { 60, 64 } } do -- castillo en ruinas
		pieza("Torre", Vector3.new(18, t[2], 16), base * CFrame.new(t[1], t[2] / 2, -104), Color3.fromRGB(50, 44, 58), Enum.Material.Cobblestone)
		pieza("Torre", Vector3.new(13, 13, 11), base * CFrame.new(t[1], t[2] + 2, -104) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(44, 38, 52), Enum.Material.Slate)
		if i % 2 == 0 then
			adorno(pieza("Ventana", Vector3.new(2.6, 6, 0.6), base * CFrame.new(t[1], t[2] * 0.75, -95.8), brasa, Enum.Material.Neon))
		end
	end
	-- el eclipse
	local cielo = base * CFrame.new(48, 142, -108) * CFrame.Angles(math.rad(90), 0, 0)
	local corona = adorno(cilindro("SolNegro", 58, 1, cielo, Color3.fromRGB(255, 135, 45), Enum.Material.Neon))
	luz(corona, brasa, 60, 3)
	local halo = adorno(cilindro("SolNegro", 70, 0.8, cielo * CFrame.new(0, -0.6, 0), brasa, Enum.Material.Neon))
	halo.Transparency = 0.75
	local nucleo = adorno(cilindro("SolNegro", 52, 1.6, cielo * CFrame.new(0, 0.6, 0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic))
	nucleo.CastShadow = false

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
	for _, p in { Vector3.new(0, 0, 300), Vector3.new(-187, 0, 300), Vector3.new(-168, 0, 300) } do
		table.insert(libres, p)
	end
	secretos()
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

	return { carpeta = f, cofres = cofres, enemigos = enemigos, altar = ALTAR, escondidas = escondidas }
end

return Mapa
