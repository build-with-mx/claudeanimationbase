--!strict
-- Los cofres como los ve cada jugador. El servidor sólo pone una pieza invisible; aquí se arma el modelo, se abre su tapa, y se
-- queda abierto y vacío hasta que a ese jugador le toque otra vez. Si llegó el modelo de pixel art de ese cofre
-- (ReplicatedStorage.Cuerpos, lo trae Plantillas) se usa ése; si no, el de bloques que se arma aquí.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local Cofres = {}
local yo = Players.LocalPlayer
local LEJOS = { Comun = 150, Raro = 220, Infernal = 220, Elegido = 220 } :: { [string]: number } -- studs: más allá no se dibuja (los buenos tienen un rayo de luz que se ve de lejos)
local MEDIO = 75 -- más allá, sin remaches ni adornos chiquitos

local BLOQUE, BOLA, CIL, CUNA = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local NEON, METAL, LISO, TABLA = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.WoodPlanks
local ORO = Color3.fromRGB(255, 200, 70)
local NEGRO = Color3.new(0, 0, 0)
local FRENTE = CFrame.Angles(0, math.rad(90), 0) -- un cilindro mirando al frente

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Medidas compartidas: ancho, fondo y alto de la caja, y dónde está la bisagra. El frente es -Z y el piso está en Y = 0.
local ANCHO, FONDO, PISO, BORDE = 6, 4, 0.45, 2.95
local BISAGRA = V(0, BORDE, FONDO / 2)

type Pieza = { p: BasePart, base: CFrame }
type Flotante = { p: BasePart, base: CFrame, pivote: Vector3, eje: Vector3, gira: number, sube: number, fase: number }
type Cofre = {
	id: string, tipo: string, base: CFrame, modelo: Model, tapa: { Pieza }, bisagra: Vector3, -- lo que gira al abrirse
	tesoro: { BasePart }, luces: { BasePart }, finas: { BasePart }, -- se quitan cuando no hacen falta
	brillos: { { p: BasePart, color: Color3 } }, flotan: { Flotante }, -- sólo en los propios
	letra: TextLabel, reloj: GuiObject, calla: number, lleno: boolean, listo: boolean, simple: boolean, propio: boolean,
	partes: { BasePart }, velo: number, -- todas sus piezas, y qué tan quitado va porque la cámara lo tiene pegado
}
type Donde = "caja" | "fina" | "tapa" | "tesoro" | "luz"
type Pon = (donde: Donde, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?) -> Part
type Estilo = {
	madera: Color3, tabla: Enum.Material, metal: Color3, hierro: Enum.Material, chapa: Color3, brillo: Color3, peana: Color3,
	adornos: (Pon) -> (),
}

-- Cuernos, alas y cristales de cada rareza.
local ESTILOS: { [string]: Estilo } = {
	Comun = {
		madera = rgb(132, 78, 44), tabla = TABLA, metal = rgb(126, 98, 66), hierro = METAL, chapa = rgb(196, 150, 78), brillo = rgb(255, 206, 110), peana = rgb(120, 112, 98),
		adornos = function(pon)
			pon("caja", V(-2.9, 0.5, -2.3), V(1.5, 0.3, 0.9), rgb(86, 122, 54), Enum.Material.Grass, gira(0, 14, 0))
			pon("caja", V(2.7, 0.46, 2.2), V(1.8, 0.3, 1.1), rgb(86, 122, 54), Enum.Material.Grass, gira(0, -20, 0))
		end,
	},
	Raro = {
		madera = rgb(44, 70, 132), tabla = TABLA, metal = rgb(186, 198, 218), hierro = METAL, chapa = rgb(232, 238, 250), brillo = rgb(96, 196, 255), peana = rgb(96, 104, 128),
		adornos = function(pon)
			local luz = rgb(96, 196, 255)
			for _, k in { -1, 1 } do -- racimos de cristal
				for i, c in { { 3.55, -1.7, 2.3, 14 }, { 3.2, -2.5, 1.5, -20 }, { 3.75, -0.7, 1.7, 26 }, { 3.6, 1.6, 1.9, 18 } } do
					local cf = gira(if i == 2 then -18 else 6, i * 25, -k * c[4])
					pon("caja", V(k * c[1], PISO + c[3] / 2 - 0.2, c[2]), V(0.62, c[3], 0.62), if i % 2 == 0 then luz else luz:Lerp(Color3.new(1, 1, 1), 0.35), NEON, cf)
				end
				pon("tapa", V(k * 2.05, 4.28, -0.95), V(0.55, 0.55, 0.3), luz, NEON, gira(-38, 0, 45))
			end
			pon("tapa", V(0, 4.98, 0), V(0.9, 0.9, 0.9), luz, NEON, gira(45, 0, 35))
			pon("tapa", V(0, 4.72, 0), V(1.7, 0.26, 1.7), rgb(232, 238, 250), METAL)
		end,
	},
	Infernal = {
		madera = rgb(44, 34, 42), tabla = Enum.Material.Basalt, metal = rgb(118, 44, 40), hierro = Enum.Material.CorrodedMetal, chapa = rgb(222, 206, 176), brillo = rgb(255, 88, 30), peana = rgb(52, 42, 46),
		adornos = function(pon)
			local lava, hueso = rgb(255, 88, 30), rgb(222, 206, 176)
			for _, k in { -1, 1 } do
				local px, py, pz, ang = 2.5, 3.9, -1.3, 64
				for i = 0, 4 do -- cuernos
					local largo, grueso = 0.78, 0.78 - i * 0.145
					local dx, dy = math.sin(math.rad(ang)), math.cos(math.rad(ang))
					pon("tapa", V(k * (px + dx * largo / 2), py + dy * largo / 2, pz + i * 0.05), V(grueso, largo * (1.22 + i * 0.03), grueso), hueso:Lerp(NEGRO, 0.42 - i * 0.09), LISO, gira(-6, 0, -k * ang))
					px += dx * largo
					py += dy * largo
					ang -= 21
				end
				for i, z in { -2.05, 0, 2.05 } do -- púas en el marco
					pon("caja", V(k * 3.3, 1.7, z), V(0.36, 0.36, 1), hueso:Lerp(NEGRO, 0.25), LISO, gira(0, -k * 90, 0) * gira(0, 0, i * 20), CUNA)
				end
				pon("caja", V(k * 2.05, 1.2, -2.03), V(0.16, 1.5, 0.1), lava, NEON, gira(0, 0, k * 24)) -- grietas encendidas
				pon("caja", V(k * 2.2, 1.9, -2.03), V(0.14, 0.9, 0.1), lava, NEON, gira(0, 0, -k * 38))
				pon("tapa", V(k * 1.98, 3.7, -1.86), V(0.16, 1, 0.12), lava, NEON, gira(-20, 0, k * 30))
			end
			for i = -1, 1 do -- cresta de la tapa
				pon("tapa", V(i * 1.5, 5.02, 0.1), V(0.34, 0.9 - math.abs(i) * 0.2, 0.7), hueso:Lerp(NEGRO, 0.3), LISO, nil, CUNA)
			end
		end,
	},
	Elegido = {
		madera = rgb(240, 230, 208), tabla = Enum.Material.Marble, metal = rgb(242, 184, 70), hierro = METAL, chapa = rgb(255, 214, 110), brillo = rgb(255, 226, 130), peana = rgb(205, 182, 135),
		adornos = function(pon)
			local oro, blanco, azul = rgb(242, 184, 70), rgb(250, 244, 230), rgb(80, 190, 255)
			for _, k in { -1, 1 } do -- alas abiertas a los lados
				for i = 0, 4 do
					local ang = 74 - i * 17
					local largo = 3.5 - i * 0.42
					local dx, dy = math.sin(math.rad(ang)), math.cos(math.rad(ang))
					pon("caja", V(k * (3 + dx * largo / 2), 2 + i * 0.24 + dy * largo / 2, 0.5 + i * 0.13), V(0.72, largo, 0.16), if i % 2 == 0 then blanco else oro, if i % 2 == 0 then LISO else METAL, gira(0, 0, -k * ang))
				end
				pon("caja", V(k * 3.15, 2.1, 0.4), V(0.9, 0.9, 0.9), oro, METAL, nil, BOLA)
				pon("tapa", V(k * 2.05, 4.28, -0.95), V(0.55, 0.55, 0.3), azul, NEON, gira(-38, 0, 45))
			end
			for i = -4, 4 do -- sol que sale de la tapa
				local a = i / 12 * math.pi * 2
				local largo = if i % 2 == 0 then 1 else 0.6
				pon("tapa", V(math.sin(a) * (1 + largo / 2), 5.5 + math.cos(a) * (1 + largo / 2), 0.1), V(0.24, largo, 0.2), oro, METAL, CFrame.Angles(0, 0, -a))
			end
			pon("tapa", V(0, 5.5, 0.1), V(0.4, 2.1, 2.1), oro, METAL, FRENTE, CIL)
			pon("tapa", V(0, 5.5, 0.1), V(0.52, 1.5, 1.5), rgb(255, 238, 170), NEON, FRENTE, CIL)
		end,
	},
}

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

local function colocarTapa(c: Cofre, grados: number)
	local bisagra = c.base * CFrame.new(c.bisagra) * gira(grados, 0, 0) * CFrame.new(-c.bisagra)
	for _, x in c.tapa do
		x.p.CFrame = bisagra * x.base
	end
end
local function mostrar(c: Cofre, piezas: { BasePart }, si: boolean)
	for _, p in piezas do
		p.Parent = if si then c.modelo else nil
	end
end

local function todas(m: Model): { BasePart }
	local r: { BasePart } = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(r, p)
		end
	end
	return r
end

-- Lo que tienen todos: la luz que dice «está lleno» y su letrero. `alto`: hasta dónde llega el cofre.
local function vestir(m: Model, tipo: string, rendija: BasePart, peana: BasePart, alto: number, pon: Pon): (TextLabel, GuiObject)
	local e = ESTILOS[tipo]
	local l = Instance.new("PointLight")
	l.Color = e.brillo
	l.Range, l.Brightness = 16, 1.5
	l.Parent = rendija
	local chispas = Instance.new("ParticleEmitter")
	Imagenes.poner(chispas, Dibujo.CHISPA)
	chispas.Color = ColorSequence.new(e.brillo, Color3.new(1, 1, 1))
	chispas.LightEmission = 1
	chispas.LightInfluence = 0
	chispas.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 0) })
	chispas.Lifetime = NumberRange.new(0.9, 1.7)
	chispas.Speed = NumberRange.new(0.6, 1.8)
	chispas.SpreadAngle = Vector2.new(60, 60)
	chispas.Rate = if tipo == "Comun" then 4 else 9
	chispas.Parent = rendija
	if tipo ~= "Comun" then -- columna de luz: los buenos se ven de lejos
		for i = 1, 2 do
			local rayo = pon("luz", V(0, 9 + i, 0), V(18 + i * 2, 4.2 - i * 1.4, 4.2 - i * 1.4), e.brillo, NEON, gira(0, 0, 90), CIL)
			rayo.Transparency = 0.9
			rayo.CastShadow = false
		end
	end
	local letrero = Instance.new("BillboardGui")
	Idioma.propio(letrero)
	letrero.Size = UDim2.fromOffset(190, 24)
	letrero.StudsOffset = V(0, alto + 1.6, 0)
	letrero.MaxDistance = 44
	letrero.Adornee = peana
	letrero.Parent = m
	local letra = Piezas.arcade(letrero, Config.Cofres[tipo].nombre, 8, UDim2.fromScale(1, 1), UDim2.new()) -- un pixel de la letra = un punto de la pantalla
	letra.TextColor3 = e.brillo
	local reloj = Piezas.dibujo(letrero, "Espera", "⏳", UDim2.fromOffset(16, 16), UDim2.new(0.5, -38, 0.5, -8)) -- junto a lo que falta para que se llene
	reloj.Visible = false
	return letra, reloj
end

-- El modelo de pixel art de ese cofre, si ya llegó completo a esta pantalla.
local function modeloPropio(tipo: string): Model?
	local carpeta = ReplicatedStorage:FindFirstChild("Cuerpos")
	local m = if carpeta then carpeta:FindFirstChild("Cofre" .. tipo) else nil
	return if m and m:IsA("Model") and m:GetAttribute("Piezas") == #m:GetChildren() then m else nil
end

local function armarPropio(id: string, tipo: string, base: CFrame, plantilla: Model): Cofre
	local e = ESTILOS[tipo]
	local m = Instance.new("Model")
	m.Name = "CofreDibujado"
	local c: Cofre = {
		id = id, tipo = tipo, base = base, modelo = m, tapa = {}, bisagra = BISAGRA, tesoro = {}, luces = {}, finas = {}, brillos = {}, flotan = {},
		letra = nil :: any, reloj = nil :: any, calla = 0, lleno = true, listo = false, simple = false, propio = true, partes = {}, velo = 0,
	}
	local alto, peana = 0, nil :: BasePart?
	for _, original in plantilla:GetChildren() do
		local p = original:Clone()
		local cf = p:GetAttribute("Base")
		if not p:IsA("BasePart") or typeof(cf) ~= "CFrame" then
			continue
		end
		p.CFrame = base * cf
		p.Parent = m
		local de = p:GetAttribute("De")
		if de == "Tapa" then
			table.insert(c.tapa, { p = p, base = cf })
			local pivote = p:GetAttribute("Pivote")
			if typeof(pivote) == "Vector3" then
				c.bisagra = pivote
			end
		elseif de == "Tesoro" then
			table.insert(c.tesoro, p)
		elseif de == "Caja" then
			peana = if p.Name == "Caja" then p else peana
		else -- adornos sueltos: giran alrededor de su articulación, cada uno junto con su luz
			local dueno = plantilla:FindFirstChild(tostring(de)) or original
			local pivote, eje, vaiven = dueno:GetAttribute("Pivote"), dueno:GetAttribute("Flota"), dueno:GetAttribute("Vaiven")
			local v = if typeof(vaiven) == "Vector3" then vaiven else V(0.9, 0.16, 0)
			table.insert(c.flotan, {
				p = p, base = cf, pivote = if typeof(pivote) == "Vector3" then pivote else cf.Position,
				eje = if typeof(eje) == "Vector3" then eje.Unit else Vector3.yAxis, gira = v.X, sube = v.Y, fase = v.Z,
			})
		end
		if p.Material == NEON and de ~= "Tesoro" then
			table.insert(c.brillos, { p = p, color = p.Color })
		end
		alto = math.max(alto, cf.Y + p.Size.Y / 2)
	end
	local function pon(_: Donde, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?): Part
		local p = parte(m, forma or BLOQUE, tam, color, material or NEON)
		p.CFrame = base * CFrame.new(pos) * (giro or CFrame.identity)
		p.CastShadow = false
		table.insert(c.luces, p)
		return p
	end
	-- la luz del tesoro se escapa por la rendija de la tapa
	local rendija = pon("luz", V(0, c.bisagra.Y, 0), V(ANCHO - 0.7, 0.08, FONDO - 0.5), e.brillo)
	c.letra, c.reloj = vestir(m, tipo, rendija, peana or rendija, alto, pon)
	c.partes = todas(m)
	return c
end

-- Arma el modelo en `base` (el piso, mirando a -Z).
local function armar(id: string, tipo: string, base: CFrame): Cofre
	local plantilla = modeloPropio(tipo)
	if plantilla then
		return armarPropio(id, tipo, base, plantilla)
	end
	local e = ESTILOS[tipo]
	local m = Instance.new("Model")
	m.Name = "CofreDibujado"
	local tapa: { Pieza }, tesoro: { BasePart }, luces: { BasePart }, finas: { BasePart } = {}, {}, {}, {}
	local function pon(donde: Donde, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material?, giro: CFrame?, forma: Enum.PartType?): Part
		local p = parte(m, forma or BLOQUE, tam, color, material or e.hierro)
		local cf = CFrame.new(pos) * (giro or CFrame.identity)
		p.CFrame = base * cf
		p.CastShadow = donde ~= "luz" and donde ~= "fina" and tam.X * tam.Y * tam.Z > 0.8
		if donde == "tapa" then
			table.insert(tapa, { p = p, base = cf })
		elseif donde == "fina" then
			table.insert(finas, p)
		elseif donde == "tesoro" then
			table.insert(tesoro, p)
		elseif donde == "luz" then
			table.insert(luces, p)
		end
		return p
	end
	local clara, oscura = e.madera, e.madera:Lerp(NEGRO, 0.2)
	local W, D = ANCHO, FONDO

	-- peana y caja: tablones con el hueco adentro
	local peana = pon("caja", V(0, 0.18, 0), V(W + 1.6, 0.5, D + 1.6), e.peana, Enum.Material.Slate)
	for i = 0, 2 do
		local y = PISO + 0.42 + i * 0.8
		local tono = if i % 2 == 0 then clara else oscura
		pon("caja", V(0, y, -D / 2 + 0.22), V(W - 0.5, 0.78, 0.4 + (i % 2) * 0.05), tono, e.tabla)
		for _, k in { -1, 1 } do
			pon("caja", V(k * (W / 2 - 0.27), y, 0), V(0.4 + (i % 2) * 0.05, 0.78, D - 0.6), tono, e.tabla)
		end
	end
	pon("caja", V(0, PISO + 1.2, D / 2 - 0.22), V(W - 0.5, 2.4, 0.4), oscura, e.tabla)
	pon("caja", V(0, PISO + 0.35, 0), V(W - 0.8, 0.5, D - 0.8), e.madera:Lerp(NEGRO, 0.72), LISO)
	-- marco de metal que sobresale
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			pon("caja", V(x * (W / 2 - 0.12), PISO + 1.25, z * (D / 2 - 0.12)), V(0.66, 2.62, 0.66), e.metal)
			pon("caja", V(x * (W / 2 - 0.1), PISO + 0.16, z * (D / 2 - 0.1)), V(0.86, 0.5, 0.86), e.chapa)
		end
		pon("caja", V(x * 1.42, PISO + 1.22, -D / 2 + 0.12), V(0.58, 2.44, 0.5), e.metal)
		for i = 0, 1 do -- remaches
			pon("fina", V(x * 1.42, PISO + 0.75 + i * 1.1, -D / 2 - 0.12), V(0.3, 0.3, 0.3), e.chapa, nil, nil, BOLA)
			pon("fina", V(x * (W / 2 - 0.12), PISO + 0.95 + i * 1.05, -D / 2 - 0.2), V(0.32, 0.32, 0.32), e.chapa, nil, nil, BOLA)
		end
		pon("caja", V(x * (W / 2 - 0.04), BORDE - 0.2, 0), V(0.5, 0.38, D - 0.5), e.metal)
		pon("fina", V(x * (W / 2 + 0.18), PISO + 1.5, 0), V(0.22, 0.26, 1.5), e.chapa) -- asa
		pon("fina", V(x * (W / 2 + 0.1), PISO + 1.72, 0), V(0.34, 0.5, 0.3), e.metal)
	end
	pon("caja", V(0, BORDE - 0.2, -D / 2 + 0.1), V(W - 0.5, 0.38, 0.52), e.metal)
	pon("caja", V(0, PISO + 0.18, -D / 2 + 0.1), V(W - 0.5, 0.42, 0.52), e.metal)

	-- tapa curva: listones y cinchos de metal siguiendo el arco
	local TRAMOS, ALTO = 5, 1.5
	local function tramo(i: number, crece: number): (Vector3, CFrame, number)
		local function punto(k: number): Vector3
			local a = k / TRAMOS * math.pi
			return V(0, BORDE + 0.18 + math.sin(a) * (ALTO + crece), -math.cos(a) * (D / 2 - 0.12 + crece))
		end
		local a, b = punto(i - 1), punto(i)
		local d = b - a
		return (a + b) / 2, CFrame.Angles(-math.atan2(d.Y, d.Z), 0, 0), d.Magnitude
	end
	for i = 1, TRAMOS do
		local medio, giro, largo = tramo(i, -0.19)
		pon("tapa", medio, V(W - 0.55, 0.34, largo + 0.12), if i % 2 == 0 then oscura else clara, e.tabla, giro)
		medio, giro, largo = tramo(i, 0)
		for k = -1, 1, 2 do
			pon("tapa", medio + V(k * (W / 2 - 0.13), 0, 0), V(0.64, 0.5, largo + 0.2), e.metal, nil, giro)
			pon("tapa", medio + V(k * 1.42, 0, 0), V(0.56, 0.38, largo + 0.14), e.metal, nil, giro)
		end
	end
	for _, k in { -1, 1 } do -- costados de la tapa
		for i, s in { { 0.42, 3.5 }, { 0.92, 2.9 }, { 1.28, 1.8 } } do
			pon("tapa", V(k * (W / 2 - 0.32 - i * 0.015), BORDE + s[1], 0), V(0.3, 0.52, s[2]), oscura, e.tabla)
		end
		pon("tapa", V(k * (W / 2 - 0.08), BORDE + 0.2, 0), V(0.52, 0.36, D - 0.5), e.metal)
	end
	pon("tapa", V(0, BORDE + 0.2, -D / 2 + 0.09), V(W - 0.5, 0.36, 0.54), e.metal)

	-- cerradura: la chapa en la caja y el pasador en la tapa
	if tipo == "Infernal" then -- una calavera muerde el pasador
		pon("caja", V(0, 2.42, -D / 2 - 0.18), V(1.34, 1.34, 1.34), e.chapa, LISO, nil, BOLA)
		pon("caja", V(0, 1.72, -D / 2 - 0.36), V(0.86, 0.6, 0.66), e.chapa:Lerp(NEGRO, 0.12), LISO)
		for _, k in { -1, 1 } do
			pon("caja", V(k * 0.3, 2.48, -D / 2 - 0.72), V(0.36, 0.4, 0.2), rgb(26, 16, 18), LISO, gira(0, 0, k * 12))
			pon("luz", V(k * 0.3, 2.46, -D / 2 - 0.77), V(0.19, 0.2, 0.2), e.brillo, NEON)
			pon("fina", V(k * 0.17, 1.62, -D / 2 - 0.68), V(0.1, 0.36, 0.08), rgb(26, 16, 18), LISO)
		end
	else
		pon("caja", V(0, 2.13, -D / 2 - 0.1), V(1.5, 1.42, 0.5), e.chapa)
		pon("caja", V(0, 1.42, -D / 2 - 0.1), V(1.06, 1.06, 0.44), e.chapa, nil, gira(0, 0, 45))
		pon("caja", V(0, 2.3, -D / 2 - 0.3), V(0.24, 0.52, 0.52), rgb(28, 20, 20), LISO, FRENTE, CIL)
		pon("caja", V(0, 1.92, -D / 2 - 0.31), V(0.22, 0.56, 0.2), rgb(28, 20, 20), LISO)
	end
	pon("tapa", V(0, BORDE + 0.36, -D / 2 - 0.12), V(1, 0.8, 0.46), e.chapa)
	pon("tapa", V(0, BORDE + 0.44, -D / 2 - 0.36), V(0.34, 0.34, 0.2), e.brillo, NEON, gira(0, 0, 45))

	-- el tesoro: se ve al abrirse y desaparece cuando te lo llevas
	pon("tesoro", V(0, 1.75, 0.1), V(W - 0.95, 1.2, D - 0.95), ORO, METAL)
	for i = 0, 8 do
		local a = i * 2.4
		local r = 0.35 + i * 0.2
		pon("tesoro", V(math.cos(a) * r * 1.25, 2.4 + (i % 3) * 0.1, math.sin(a) * r * 0.72), V(0.2, 0.86, 0.86), if i % 2 == 0 then ORO else ORO:Lerp(rgb(255, 250, 220), 0.4), METAL, gira(i * 33, i * 50, 70 + i * 17), CIL)
	end
	pon("tesoro", V(-1.1, 2.62, -0.35), V(0.6, 0.6, 0.6), e.brillo, NEON, gira(45, 20, 35))
	pon("tesoro", V(1.2, 2.6, 0.3), V(0.5, 0.5, 0.5), rgb(255, 80, 110), NEON, gira(35, 45, 10))
	e.adornos(pon)

	-- está lleno: rendija encendida, luz y chispitas
	local rendija = pon("luz", V(0, BORDE - 0.01, -0.02), V(W - 0.62, 0.09, D - 0.3), e.brillo, NEON)
	local letra, reloj = vestir(m, tipo, rendija, peana, if tipo == "Elegido" then 6.4 else 4.8, pon)
	return {
		id = id, tipo = tipo, base = base, modelo = m, tapa = tapa, bisagra = BISAGRA, tesoro = tesoro, luces = luces, finas = finas,
		brillos = {}, flotan = {}, letra = letra, reloj = reloj, calla = 0, lleno = true, listo = false, simple = false, propio = false,
		partes = todas(m), velo = 0,
	}
end

local todos: { [string]: Cofre } = {}
local ABIERTO = 106

-- Vacío, sus símbolos se apagan.
local function encender(c: Cofre, si: boolean)
	for _, x in c.brillos do
		x.p.Material = if si then NEON else LISO
		x.p.Color = if si then x.color else x.color:Lerp(NEGRO, 0.6)
	end
end

-- Se abre de golpe, rebota un poco, y las monedas vuelan hacia ti.
local function abrir(c: Cofre)
	c.lleno = false
	c.calla = os.clock() + 2.6 -- primero lo que salió; luego, cuánto falta para que se llene
	encender(c, false)
	mostrar(c, c.luces, false)
	mostrar(c, c.tesoro, true)
	Dibujo.durante(0.55, function(f)
		local x = f - 1
		colocarTapa(c, ABIERTO * (1 + 2.4 * x ^ 3 + 1.4 * x ^ 2))
	end)
	local boca = (c.base * CFrame.new(0, 2.6, 0)).Position
	local cuantas = Dibujo.cupo(if c.tipo == "Comun" then 8 else 14)
	for i = 1, cuantas do
		local moneda = Dibujo.parte(CIL, V(0.16, 0.8, 0.8), CFrame.new(boca), if i % 4 == 0 then ESTILOS[c.tipo].brillo else ORO, if i % 4 == 0 then NEON else METAL)
		local sale = V(Dibujo.azar:NextNumber(-5, 5), Dibujo.azar:NextNumber(5, 9), Dibujo.azar:NextNumber(-5, 5))
		local gira0 = Dibujo.azar:NextNumber(4, 12)
		local dura = 0.75 + i * 0.025
		Dibujo.durante(dura, function(f)
			local yoRaiz = yo.Character and yo.Character:FindFirstChild("HumanoidRootPart")
			local meta = if yoRaiz and yoRaiz:IsA("BasePart") then yoRaiz.Position else boca
			local vuela = boca + sale * math.sin(math.min(1, f * 1.7) * math.pi / 2)
			moneda.CFrame = CFrame.new(vuela:Lerp(meta, math.clamp((f - 0.45) / 0.55, 0, 1) ^ 2)) * CFrame.Angles(f * gira0, f * gira0 * 1.3, 0)
			if f >= 1 then
				moneda:Destroy()
			end
		end)
	end
	task.delay(0.9, function()
		mostrar(c, c.tesoro, false)
	end)
end

local function cerrar(c: Cofre)
	c.lleno = true
	encender(c, true)
	mostrar(c, c.luces, true)
	Dibujo.durante(0.35, function(f)
		colocarTapa(c, ABIERTO * (1 - f * f))
	end)
	local p = (c.base * CFrame.new(0, 3, 0)).Position
	Vfx.estrella(p, 6, ESTILOS[c.tipo].brillo, 0.35)
end

-- Cuánto falta para que este cofre vuelva a tener algo para ti (0 = ya).
local function falta(c: Cofre): number
	local hora = yo:GetAttribute("Cofre_" .. c.id)
	if type(hora) ~= "number" then
		return 0
	end
	return if c.tipo == "Elegido" then math.huge else math.max(0, hora - workspace:GetServerTimeNow())
end

-- Se llama varias veces por segundo.
function Cofres.revisar()
	local cam, mapa = workspace.CurrentCamera, workspace:FindFirstChild("Mapa")
	if not cam or not mapa then
		return
	end
	local cuantos = mapa:GetAttribute("Cofres")
	local n = 0
	for _ in todos do
		n += 1
	end
	if type(cuantos) ~= "number" or n < cuantos then -- se arman una vez: el mapa no cambia
		for _, x in mapa:GetChildren() do
			local id, tipo = x:GetAttribute("CofreId"), x:GetAttribute("CofreTipo")
			if x:IsA("BasePart") and type(id) == "string" and type(tipo) == "string" and not todos[id] then
				todos[id] = armar(id, tipo, x.CFrame * CFrame.new(0, -x.Size.Y / 2, 0))
			end
		end
	end
	local ojo = cam.CFrame.Position
	for id, viejo in todos do -- el modelo de pixel art puede llegar después: se cambia por el de bloques
		if not viejo.propio and modeloPropio(viejo.tipo) then
			viejo.modelo:Destroy()
			todos[id] = armar(id, viejo.tipo, viejo.base)
		end
	end
	for _, c in todos do
		local resta = falta(c)
		local lleno = resta <= 0
		if not c.listo then -- la primera vez, sin animación
			c.listo = true
			c.lleno = lleno
			mostrar(c, c.luces, lleno)
			mostrar(c, c.tesoro, false)
			encender(c, lleno)
			colocarTapa(c, if lleno then 0 else ABIERTO)
		elseif lleno ~= c.lleno then
			if lleno then
				cerrar(c)
			else
				abrir(c)
			end
		end
		local lejos = (c.base.Position - ojo).Magnitude
		local cerca = lejos < LEJOS[c.tipo]
		if cerca ~= (c.modelo.Parent ~= nil) then
			c.modelo.Parent = if cerca then Dibujo.carpeta else nil
		end
		if cerca and (lejos > MEDIO) ~= c.simple then
			c.simple = lejos > MEDIO
			mostrar(c, c.finas, not c.simple)
		end
		if cerca then
			local info = Config.Cofres[c.tipo]
			c.letra.Text = if lleno then Idioma.di(info.nombre) elseif c.tipo == "Elegido" then "" else string.format("%d:%02d", resta // 60, resta % 60)
			c.letra.Visible = os.clock() >= c.calla
			c.reloj.Visible = not lleno and c.tipo ~= "Elegido" and c.letra.Visible
			c.letra.TextColor3 = if lleno then ESTILOS[c.tipo].brillo else Color3.fromRGB(200, 200, 214)
		end
	end
end

-- Los adornos sueltos giran despacio y suben y bajan, sólo cerca de ti. Y al darle la espalda a un cofre la cámara pasa por encima: mientras
-- lo tenga pegado, se quita.
local reloj = 0
local MEDIO_ANCHO, MEDIO_ALTO = 3.4, 2.6
RunService.Heartbeat:Connect(function(dt)
	reloj += dt
	local cam = workspace.CurrentCamera
	local ojo = if cam then cam.CFrame.Position else nil
	for _, c in todos do
		if c.modelo.Parent and ojo and ojo == ojo then -- (una posición imposible no es igual ni a sí misma)
			local meta = Dibujo.pegado(ojo, c.base.Position + V(0, MEDIO_ALTO, 0), MEDIO_ANCHO, MEDIO_ALTO, 9)
			if c.velo ~= meta then
				c.velo = Dibujo.quitar(c.partes, c.velo, meta, dt)
			end
		end
		if c.modelo.Parent and not c.simple then
			for _, x in c.flotan do
				local centro = CFrame.new(x.pivote + V(0, math.sin(reloj * 1.7 + x.fase) * x.sube, 0))
				x.p.CFrame = c.base * centro * CFrame.fromAxisAngle(x.eje, reloj * x.gira) * CFrame.new(-x.pivote) * x.base
			end
		end
	end
end)

return Cofres
