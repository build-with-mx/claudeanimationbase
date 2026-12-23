--!strict
-- Trae los cuerpos de los enemigos al encender el servidor: personajes de Roblox para los chicos, modelos de Blender para
-- los jefes. Los deja en ReplicatedStorage.Cuerpos ya medidos y limpios (sin guiones ni articulaciones) para que cada
-- pantalla los copie y los mueva. Lo que no cargue se queda con su cuerpo de bloques: el juego nunca se detiene por esto.
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Compartido.Config)
local Fichas = require(script.Parent.Fichas)

local Plantillas = {}

type Arma = { id: number, mano: string?, tam: number?, giro: CFrame? }
-- Personajes y armas publicados por Roblox para usarse en cualquier juego.
local CHICOS: { [string]: { cuerpo: number, arma: Arma? } } = {
	Saqueador = { cuerpo = 131929399, arma = { id = 12187431, tam = 1.25 } },
	Centinela = { cuerpo = 132923251 },
	Espiritu = { cuerpo = 247408696, arma = { id = 2470915740, tam = 1.1 } },
	Momia = { cuerpo = 131929527 },
	Chacal = { cuerpo = 132923202, arma = { id = 1076467071, tam = 1.1 } },
	Esqueleto = { cuerpo = 404260649, arma = { id = 188644771, tam = 1.15 } },
	Brujo = { cuerpo = 131929454 },
}
-- articulación, pieza que mueve, de qué cuelga y el punto donde gira
local R15 = {
	{ "Root", "LowerTorso", "" }, { "Waist", "UpperTorso", "LowerTorso" }, { "Neck", "Head", "UpperTorso" },
	{ "LeftShoulder", "LeftUpperArm", "UpperTorso" }, { "LeftElbow", "LeftLowerArm", "LeftUpperArm" }, { "LeftWrist", "LeftHand", "LeftLowerArm" },
	{ "RightShoulder", "RightUpperArm", "UpperTorso" }, { "RightElbow", "RightLowerArm", "RightUpperArm" }, { "RightWrist", "RightHand", "RightLowerArm" },
	{ "LeftHip", "LeftUpperLeg", "LowerTorso" }, { "LeftKnee", "LeftLowerLeg", "LeftUpperLeg" }, { "LeftAnkle", "LeftFoot", "LeftLowerLeg" },
	{ "RightHip", "RightUpperLeg", "LowerTorso" }, { "RightKnee", "RightLowerLeg", "RightUpperLeg" }, { "RightAnkle", "RightFoot", "RightLowerLeg" },
}

type Suelta = { p: BasePart, de: string, base: CFrame, junta: string?, padre: string?, pivote: Vector3? }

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
	m.WorldPivot = CFrame.new()
	local f = alto / mide
	m:ScaleTo(f)
	for _, z in piezas do
		local p = z.p
		p:SetAttribute("Base", p.CFrame)
		p:SetAttribute("De", z.de)
		local pivote = z.pivote
		if z.junta and pivote then
			p:SetAttribute("Junta", z.junta)
			p:SetAttribute("Padre", z.padre or "")
			p:SetAttribute("Pivote", pivote * f)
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

local function deBlender(tipo: string, id: number, alto: number): Model?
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
			local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
			if piel then
				piel.ResampleMode = Enum.ResamplerMode.Pixelated -- pixel art: cada cuadrito nítido, sin difuminar
			end
		end
		table.insert(piezas, { p = p, de = z.de, base = CFrame.new(z.centro), junta = z.junta, padre = z.padre, pivote = z.pivote })
	end
	return armar(tipo, piezas, ficha.alto, alto)
end

function Plantillas.iniciar()
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Cuerpos"
	carpeta.Parent = ReplicatedStorage
	local function entregar(m: Model?)
		if m then
			m.Parent = carpeta
		end
	end
	for tipo, d in CHICOS do
		local info = Config.Enemigos[tipo]
		if info then
			task.spawn(function()
				entregar(personaje(tipo, d.cuerpo, d.arma, info.altura))
			end)
		end
	end
	-- los números de los modelos se ponen al publicar: no están en el código
	local nota = ServerStorage:FindFirstChild("Modelos")
	local ok, ids = pcall(function()
		return HttpService:JSONDecode(if nota and nota:IsA("StringValue") and nota.Value ~= "" then nota.Value else "{}")
	end)
	if ok and type(ids) == "table" then
		for tipo, id in ids :: { [string]: unknown } do
			local info = Config.Enemigos[tipo]
			if info and type(id) == "number" then
				task.spawn(function()
					entregar(deBlender(tipo, id, info.altura))
				end)
			end
		end
	end
end

return Plantillas
