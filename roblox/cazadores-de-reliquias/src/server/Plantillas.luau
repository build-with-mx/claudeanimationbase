--!strict
-- Trae los cuerpos de los enemigos al encender el servidor: los modelos propios de pixel art y, si a un enemigo chico le falta
-- el suyo, un personaje de Roblox. Los deja en ReplicatedStorage.Cuerpos ya medidos y limpios (sin guiones ni articulaciones)
-- para que cada pantalla los copie y los mueva. También los juegos de piezas sueltas con que se viste el mundo (client/Paisaje).
-- Lo que no cargue se queda con sus bloques: el juego nunca se detiene por esto.
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Aldea = require(ReplicatedStorage.Compartido.Aldea)
local Config = require(ReplicatedStorage.Compartido.Config)
local Imagenes = require(ReplicatedStorage.Compartido.Imagenes)
local Mascotas = require(ReplicatedStorage.Compartido.Mascotas)
local Canciones = require(ReplicatedStorage.Compartido.Canciones)
local Ventas = require(ReplicatedStorage.Compartido.Ventas)
local Fichas = require(script.Parent.Fichas)

local Plantillas = {}

type Arma = { id: number, mano: string?, tam: number?, giro: CFrame? }
-- Personajes y armas publicados por Roblox para usarse en cualquier juego: sólo de repuesto.
local CHICOS: { [string]: { cuerpo: number, arma: Arma? } } = {
	Saqueador = { cuerpo = 131929399, arma = { id = 12187431, tam = 1.25 } },
	Centinela = { cuerpo = 132923251 },
	Espiritu = { cuerpo = 247408696, arma = { id = 2470915740, tam = 1.1 } },
	Momia = { cuerpo = 131929527 },
	Chacal = { cuerpo = 132923202, arma = { id = 1076467071, tam = 1.1 } },
	Esqueleto = { cuerpo = 404260649, arma = { id = 188644771, tam = 1.15 } },
	Brujo = { cuerpo = 131929454 },
}
-- Juegos de piezas sueltas y cuánto crecen respecto a como se esculpieron: los riscos se hacen chicos para no gastar triángulos,
-- las armas grandes para que tengan más detalle. Los últimos son las formas de los ataques (client/Vfx).
local JUEGOS: { [string]: number } = {
	Plantas = 1, Riscos = 3, Ruinas = 1, Campamento = 1, Selva = 1, Aldea = 1, Hitos = 2, Rio = 1, Roja = 1, Gigantes = 2, Tumba = 2, Fortaleza = 2, Templo = 2, Suelos = 2, Alborada = 2, Glaciar = 2, ManosColoso = 1, Gruta = 2, Nieve = 1, Fundicion = 1, Nido = 1, Abismo = 1, Cima = 1, Atrio = 1, Puertas = 1, Armas = 0.5, Armas2 = 0.5, Armas3 = 0.5, Armas4 = 0.5, Armas5 = 0.5, Armas6 = 0.5, Equipo = 0.5,
	Hielo = 1, Golpe = 1, Escombros = 1, PoderAlas = 1, PoderColoso = 1, PoderCosmos = 1, PoderDagas = 1, PoderPunos = 1, PoderJungla = 1, PoderCadenas = 1, PoderTiempo = 1, PoderTridente = 1, PoderDivino = 1, PoderDragon = 1, PoderFaraon = 1, PoderFenix = 1, PoderFuego = 1, PoderJade = 1, PoderLuz = 1, PoderMar = 1, PoderMarea = 1,
	PoderRayo = 1, PoderRoca = 1, PoderSegador = 1, PoderSerpiente = 1, PoderSombra = 1,
}
-- articulación, pieza que mueve, de qué cuelga y el punto donde gira
local R15 = {
	{ "Root", "LowerTorso", "" }, { "Waist", "UpperTorso", "LowerTorso" }, { "Neck", "Head", "UpperTorso" },
	{ "LeftShoulder", "LeftUpperArm", "UpperTorso" }, { "LeftElbow", "LeftLowerArm", "LeftUpperArm" }, { "LeftWrist", "LeftHand", "LeftLowerArm" },
	{ "RightShoulder", "RightUpperArm", "UpperTorso" }, { "RightElbow", "RightLowerArm", "RightUpperArm" }, { "RightWrist", "RightHand", "RightLowerArm" },
	{ "LeftHip", "LeftUpperLeg", "LowerTorso" }, { "LeftKnee", "LeftLowerLeg", "LeftUpperLeg" }, { "LeftAnkle", "LeftFoot", "LeftLowerLeg" },
	{ "RightHip", "RightUpperLeg", "LowerTorso" }, { "RightKnee", "RightLowerLeg", "RightUpperLeg" }, { "RightAnkle", "RightFoot", "RightLowerLeg" },
}

-- En los modelos propios cada articulación se llama como su pieza; las animaciones de persona usan los nombres de Roblox.
local ARTICULACION: { [string]: string } = {}
for _, j in R15 do
	ARTICULACION[j[2]] = j[1]
end

type Suelta = {
	p: BasePart, de: string, base: CFrame, junta: string?, padre: string?, pivote: Vector3?, fase: number?,
	cuelga: Fichas.Colgante?, flota: Fichas.Flotante?,
}

-- Hasta tres intentos: al encender, los servicios de Roblox a veces contestan tarde.
local function insistir<T>(que: string, f: () -> T): T?
	local ultimo: unknown
	for i = 1, 3 do
		local ok, r = pcall(f)
		if ok then
			return r
		end
		ultimo = r
		task.wait(i * 1.5)
	end
	print(`[cuerpos] {que}: {ultimo}`)
	return nil
end

-- Junta las piezas en un modelo quieto, con los pies en el piso, agrandado hasta `alto`.
local function armar(nombre: string, piezas: { Suelta }, mide: number, alto: number): Model
	local m = Instance.new("Model")
	m.Name = nombre
	for _, z in piezas do
		local p = z.p
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
		p.CFrame = z.base
		p.Parent = m
	end
	m:SetAttribute("Piezas", #piezas) -- para que cada pantalla sepa si ya le llegó completo
	m:SetAttribute("Mide", mide)
	m.WorldPivot = CFrame.new()
	local f = alto / mide
	m:ScaleTo(f)
	for _, z in piezas do
		local p = z.p
		p:SetAttribute("Base", p.CFrame)
		p:SetAttribute("De", z.de)
		if z.fase then
			p:SetAttribute("Fase", z.fase) -- sólo se ve en esa fase de la pelea
		end
		local pivote = z.pivote
		if z.junta and pivote then
			p:SetAttribute("Junta", z.junta)
			p:SetAttribute("Padre", z.padre or "")
			p:SetAttribute("Pivote", pivote * f)
			local cu, fl = z.cuelga, z.flota
			if cu then -- capas, vendas: lo lee Titere
				p:SetAttribute("Cuelga", cu.punta * f)
				p:SetAttribute("Blando", Vector3.new(cu.tope, cu.dura, if cu.atras then 1 else 0))
			elseif fl then -- piedras, brasas
				p:SetAttribute("Flota", fl.eje)
				p:SetAttribute("Vaiven", Vector3.new(fl.gira, fl.sube * f, fl.fase))
			end
		end
	end
	return m
end

local function limpiar(p: BasePart)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for _, x in p:GetDescendants() do
		if not (x:IsA("SpecialMesh") or x:IsA("SurfaceAppearance") or x:IsA("Decal")) then
			x:Destroy()
		end
	end
end

local function personaje(tipo: string, cuerpo: number, arma: Arma?, alto: number): Model?
	local m = insistir(tipo, function()
		local d = Players:GetHumanoidDescriptionFromOutfitIdAsync(cuerpo)
		return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15, Enum.AssetTypeVerification.Always)
	end)
	local raiz = m and m:FindFirstChild("HumanoidRootPart")
	if not m or not raiz or not raiz:IsA("BasePart") then
		return nil
	end
	-- medir en reposo, desde el piso
	local bases: { [string]: CFrame } = {}
	local piso, techo = math.huge, -math.huge
	for _, j in R15 do
		local p = m:FindFirstChild(j[2])
		if not p or not p:IsA("BasePart") then
			print(`[cuerpos] {tipo}: falta {j[2]}`)
			return nil
		end
		local r = raiz.CFrame:ToObjectSpace(p.CFrame)
		bases[j[2]] = r
		piso = math.min(piso, r.Y - p.Size.Y / 2)
		techo = math.max(techo, r.Y + p.Size.Y / 2)
	end
	local sube = CFrame.new(0, -piso, 0)
	local piezas: { Suelta } = {}
	local mano: CFrame? = nil
	for _, j in R15 do
		local p = m:FindFirstChild(j[2]) :: BasePart
		local base = sube * bases[j[2]]
		bases[j[2]] = base
		local punto = p:FindFirstChild(j[1] .. "RigAttachment")
		local pivote = if punto and punto:IsA("Attachment") then base * punto.CFrame.Position else base.Position + Vector3.new(0, p.Size.Y / 2, 0)
		if j[2] == "RightHand" then
			local agarre = p:FindFirstChild("RightGripAttachment")
			mano = base * (if agarre and agarre:IsA("Attachment") then agarre.CFrame else CFrame.Angles(math.rad(-90), 0, 0))
		end
		table.insert(piezas, { p = p, de = p.Name, base = base, junta = j[1], padre = j[3], pivote = pivote })
	end
	for _, a in m:GetChildren() do
		local h = a:IsA("Accessory") and a:FindFirstChild("Handle")
		local w = h and h:FindFirstChildWhichIsA("Weld")
		if h and h:IsA("BasePart") and w then
			local otro, suyo, delOtro = w.Part1, w.C0, w.C1
			if otro == h then
				otro, suyo, delOtro = w.Part0, w.C1, w.C0
			end
			local base = otro and bases[otro.Name]
			if otro and base then
				h.Name = "Adorno"
				table.insert(piezas, { p = h, de = otro.Name, base = base * delOtro * suyo:Inverse() })
			end
		end
	end
	if arma and mano then
		local agarre = mano :: CFrame
		local caja = insistir(`arma de {tipo}`, function()
			return InsertService:LoadAsset(arma.id)
		end)
		local tool = caja and caja:FindFirstChildWhichIsA("Tool", true)
		local h = tool and tool:FindFirstChild("Handle")
		if tool and h and h:IsA("BasePart") then
			local n = arma.tam or 1
			h.Name = "Arma"
			local malla = h:FindFirstChildWhichIsA("SpecialMesh")
			h.Size *= n
			if malla then
				malla.Scale *= n
				malla.Offset *= n
			end
			local g = tool.Grip:Inverse()
			table.insert(piezas, { p = h, de = "RightHand", base = agarre * (arma.giro or CFrame.new()) * CFrame.new(g.Position * n) * g.Rotation })
		end
	end
	for _, z in piezas do
		limpiar(z.p)
	end
	local listo = armar(tipo, piezas, techo - piso, alto)
	m:Destroy()
	return listo
end

-- `alto`: cuánto debe medir en el juego (sin él, se queda como se esculpió).
local function propio(tipo: string, id: number, alto: number?): Model?
	local ficha = Fichas[tipo]
	if not ficha then
		return nil
	end
	local caja = insistir(tipo, function()
		return InsertService:LoadAsset(id)
	end)
	if not caja then
		return nil
	end
	local mallas: { [string]: BasePart } = {}
	for _, p in caja:GetDescendants() do
		if p:IsA("BasePart") then
			mallas[p.Name] = p
		end
	end
	local piezas: { Suelta } = {}
	for _, z in ficha.piezas do
		local p = mallas[z.n]
		if not p then
			print(`[cuerpos] {tipo}: el modelo no trae {z.n}`)
			return nil -- incompleto se vería peor que el de bloques
		end
		if z.luz then
			for _, x in p:GetChildren() do
				x:Destroy()
			end
			p.Material, p.Color, p.CastShadow = Enum.Material.Neon, z.luz, false
		else
			p.Color = z.tono or p.Color -- así se ve mientras baja su textura
			local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
			if piel then
				piel.ResampleMode = Enum.ResamplerMode.Pixelated -- pixel art: cada cuadrito nítido, sin difuminar
				piel:AddTag("Piel_" .. tipo) -- así cada aparato encuentra las suyas si su textura no llega (client/Pieles)
			end
		end
		table.insert(piezas, {
			p = p, de = z.de, base = CFrame.new(z.centro), junta = if z.junta then ARTICULACION[z.junta] or z.junta else nil,
			padre = z.padre, pivote = z.pivote, fase = z.fase, cuelga = z.cuelga, flota = z.flota,
		})
	end
	return armar(tipo, piezas, ficha.alto, alto or ficha.alto)
end

-- Los números de modelos, imágenes y canciones se ponen al publicar (herramientas/nube.py): no están en el código.
local function numeros(nombre: string): { [string]: unknown }
	local nota = ServerStorage:FindFirstChild(nombre)
	local ok, leido = pcall(function()
		return HttpService:JSONDecode(if nota and nota:IsA("StringValue") and nota.Value ~= "" then nota.Value else "{}")
	end)
	return if ok and type(leido) == "table" then leido :: any else {}
end

function Plantillas.iniciar()
	Imagenes.anotar(numeros("Imagenes"))
	Canciones.anotar(numeros("Canciones"))
	Ventas.anotar(numeros("Ventas"))
	local texturas = Instance.new("Folder") -- las del mapa y los modelos: el testigo de cada aparato avisa si le llegaron
	texturas.Name = "Texturas"
	for material, id in numeros("Texturas") do
		if type(id) == "number" then
			texturas:SetAttribute(material, string.format("rbxassetid://%d", id))
		end
	end
	if next(texturas:GetAttributes()) then
		texturas.Parent = ReplicatedStorage
	end
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Cuerpos"
	carpeta.Parent = ReplicatedStorage
	local ids = numeros("Modelos")
	-- Llegó, o ya se sabe que no va a llegar: así ninguna pantalla se queda esperándolo (Paisaje.recibir).
	local function entregar(nombre: string, m: Model?)
		if m then
			m.Parent = carpeta
		else
			carpeta:SetAttribute("Sin_" .. nombre, true)
		end
	end
	-- `alto` nil = como se esculpió
	local function traer(nombre: string, alto: number?)
		local id = ids[nombre]
		if type(id) == "number" then
			task.spawn(function()
				entregar(nombre, propio(nombre, id, alto))
			end)
		else
			entregar(nombre, nil)
		end
	end
	for tipo, info in Config.Enemigos do
		local id, prestado = ids[tipo], CHICOS[tipo]
		if type(id) ~= "number" and not prestado then
			entregar(tipo, nil) -- sólo tiene cuerpo de bloques
			continue
		end
		task.spawn(function()
			local m = if type(id) == "number" then propio(tipo, id, info.altura) else nil
			if not m and prestado then
				m = personaje(tipo, prestado.cuerpo, prestado.arma, info.altura)
			end
			entregar(tipo, m)
		end)
	end
	for tipo in Config.Cofres do
		traer("Cofre" .. tipo)
	end
	for _, v in Aldea.Vecinos do
		traer(v.id)
	end
	for _, m in Mascotas.Todas do
		traer(m.modelo, m.alto)
	end
	for nombre, crece in JUEGOS do
		local ficha = Fichas[nombre]
		traer(nombre, if ficha then ficha.alto * crece else nil)
	end
end

return Plantillas
