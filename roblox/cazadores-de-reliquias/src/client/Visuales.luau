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

type Hueso = { p: BasePart, base: CFrame, grupo: string }
type Cuerpo = {
	raiz: BasePart, tipo: string, modelo: Model, huesos: { Hueso }, cf: CFrame, paso: number,
	barra: Frame?, gesto: string, gestoInicio: number, gestoDur: number, escala: number, destello: number,
}
local cuerpos: { [Instance]: Cuerpo } = {}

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

-- Golem de piedra. Medidas para uno de 7 studs; `s` lo agranda. El frente es -Z.
local function golem(m: Model, s: number, piedra: Color3, brillo: Color3, corona: boolean): { Hueso }
	local h: { Hueso } = {}
	local function pon(grupo: string, forma: Enum.PartType, x: number, y: number, z: number, ax: number, ay: number, az: number, neon: boolean?, giro: CFrame?)
		local p = parte(m, forma, Vector3.new(ax, ay, az) * s, if neon then brillo else piedra, if neon then NEON else PIEDRA)
		table.insert(h, { p = p, base = CFrame.new(Vector3.new(x, y, z) * s) * (giro or CFrame.new()), grupo = grupo })
	end
	local B, O = Enum.PartType.Block, Enum.PartType.Ball
	pon("torso", B, 0, 1.1, 0, 3.6, 2.6, 2.1)
	pon("torso", B, 0, -0.5, 0, 2.4, 1.1, 1.6)
	pon("torso", O, 0, 1.2, -0.75, 1.3, 1.3, 1.3, true) -- núcleo
	pon("torso", B, 0.9, 1.7, -1.08, 0.16, 1.1, 0.1, true, CFrame.Angles(0, 0, 0.6))
	pon("torso", B, -0.9, 0.7, -1.08, 0.16, 1.1, 0.1, true, CFrame.Angles(0, 0, 0.5))
	pon("torso", B, 1.9, 2.4, 0, 1.6, 1.1, 1.8, false, CFrame.Angles(0, 0, -0.25))
	pon("torso", B, -1.9, 2.4, 0, 1.6, 1.1, 1.8, false, CFrame.Angles(0, 0, 0.25))
	pon("cabeza", B, 0, 3.1, -0.2, 1.5, 1.3, 1.4)
	pon("cabeza", B, 0, 3.55, -0.5, 1.7, 0.4, 1)
	pon("cabeza", B, 0.35, 3.15, -0.92, 0.35, 0.22, 0.1, true)
	pon("cabeza", B, -0.35, 3.15, -0.92, 0.35, 0.22, 0.1, true)
	for _, lado in { -1, 1 } do
		local brazo = if lado == 1 then "brazoD" else "brazoI"
		local pierna = if lado == 1 then "piernaD" else "piernaI"
		pon(brazo, B, lado * 2.4, 1.2, 0, 0.9, 1.7, 0.95)
		pon(brazo, B, lado * 2.5, -0.6, -0.1, 1.25, 1.9, 1.3)
		pon(brazo, B, lado * 2.5, -0.55, -0.78, 0.9, 0.2, 0.1, true)
		pon(pierna, B, lado * 0.85, -1.9, 0, 1.15, 1.8, 1.2)
		pon(pierna, B, lado * 0.85, -3, -0.2, 1.4, 0.9, 1.8)
	end
	if corona then
		for i = -2, 2 do -- corona de picos y sol negro a la espalda
			pon("cabeza", B, i * 0.36, 4.1 - math.abs(i) * 0.12, -0.2, 0.2, 0.9, 0.2, true, CFrame.Angles(0, 0, -i * 0.18))
		end
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			pon("sol", B, math.cos(a) * 2.6, 2.2 + math.sin(a) * 2.6, 1.6, 1.25, 0.2, 0.2, true, CFrame.Angles(0, 0, a + math.pi / 2))
			pon("sol", B, math.cos(a) * 3.2, 2.2 + math.sin(a) * 3.2, 1.6, 0.8, 0.16, 0.16, true, CFrame.Angles(0, 0, a))
		end
	end
	return h
end

local function espiritu(m: Model): { Hueso }
	local h: { Hueso } = {}
	local claro, brillo = Color3.fromRGB(190, 225, 240), Color3.fromRGB(120, 220, 255)
	local function pon(grupo: string, forma: Enum.PartType, pos: Vector3, tam: Vector3, color: Color3, material: Enum.Material, transp: number)
		local p = parte(m, forma, tam, color, material)
		p.Transparency = transp
		table.insert(h, { p = p, base = CFrame.new(pos), grupo = grupo })
	end
	pon("cabeza", Enum.PartType.Ball, Vector3.new(0, 1.7, 0), Vector3.one * 2.3, claro, Enum.Material.SmoothPlastic, 0.1)
	pon("cabeza", Enum.PartType.Ball, Vector3.new(0.5, 1.8, -0.95), Vector3.one * 0.5, brillo, NEON, 0)
	pon("cabeza", Enum.PartType.Ball, Vector3.new(-0.5, 1.8, -0.95), Vector3.one * 0.5, brillo, NEON, 0)
	for i = 0, 4 do -- manto que se afina hacia abajo
		pon("manto" .. i, Enum.PartType.Ball, Vector3.new(0, 0.3 - i * 0.75, i * 0.18), Vector3.one * (2.7 - i * 0.42), claro, Enum.Material.SmoothPlastic, 0.25 + i * 0.13)
	end
	pon("brazoD", Enum.PartType.Ball, Vector3.new(1.9, 0.3, -0.6), Vector3.one * 0.9, brillo, NEON, 0.2)
	pon("brazoI", Enum.PartType.Ball, Vector3.new(-1.9, 0.3, -0.6), Vector3.one * 0.9, brillo, NEON, 0.2)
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
	local escala = 1
	if tipo == "Coloso" then
		escala = 3
		huesos = golem(m, escala, Color3.fromRGB(78, 68, 96), Color3.fromRGB(170, 80, 255), true)
	elseif tipo == "Guardian" then
		huesos = golem(m, escala, Color3.fromRGB(150, 140, 118), Color3.fromRGB(255, 225, 90), false)
	else
		huesos = espiritu(m)
	end
	m.Parent = workspace:FindFirstChild("Efectos") or workspace
	local c: Cuerpo = {
		raiz = raiz, tipo = tipo, modelo = m, huesos = huesos, cf = raiz.CFrame, paso = 0, gesto = "", gestoInicio = 0,
		gestoDur = 1, escala = escala, destello = 0,
		barra = if tipo == "Coloso" then nil else barraVida(raiz, info.nombre, info.altura / 2 + 1.5),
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

function Visuales.poseEnemigo(c: Cuerpo, ahora: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local meta = c.raiz.CFrame
	local antes = c.cf.Position
	c.cf = c.cf:Lerp(meta, 1 - math.exp(-12 * dt))
	local velocidad = Vector3.new(c.cf.Position.X - antes.X, 0, c.cf.Position.Z - antes.Z).Magnitude / math.max(dt, 0.001)
	local s = c.escala
	c.paso += velocidad * dt * (0.55 / s)
	local balanceo = math.sin(c.paso) * math.clamp(velocidad / 8, 0, 1)
	local g = (ahora - c.gestoInicio) / c.gestoDur -- 0..1 mientras prepara; después, el golpe
	local activo = g >= 0 and g < 1.6
	local carga = if activo then math.clamp(g, 0, 1) else 0
	local suelta = if activo and g > 1 then 1 - (g - 1) / 0.6 else 0
	local respira = math.sin(ahora * 1.8) * 0.04

	local brazos, torsoX, alza = 0, 0, 0
	local abre = 0
	if c.gesto == "golpe" and activo then
		brazos = if g < 1 then 170 * carga else 40 * suelta
		torsoX = if g < 1 then 14 * carga else -32 * suelta
	elseif c.gesto == "carga" and activo then
		torsoX, brazos = -28 * math.max(carga, suelta), -50 * carga
	elseif c.gesto == "orbes" and activo then
		abre = if g < 1 then 80 * carga else 80 * suelta
		brazos = 25 * carga
	elseif c.gesto == "eclipse" and activo then
		brazos, abre = 165 * carga, 30 * carga
		alza = carga * 1.2 * s
	end

	local base = c.cf * CFrame.new(0, alza, 0)
	local flota = c.tipo == "Espiritu"
	if flota then
		base *= CFrame.new(0, math.sin(ahora * 2.3) * 0.5 + 0.4, 0)
	else
		base *= CFrame.new(0, math.abs(balanceo) * 0.18 * s, 0) * CFrame.Angles(0, 0, balanceo * 0.05)
	end
	local tronco = base * CFrame.Angles(math.rad(torsoX), 0, 0)
	for _, h in c.huesos do
		local cf: CFrame
		if flota then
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
		elseif h.grupo == "piernaD" or h.grupo == "piernaI" then
			local lado = if h.grupo == "piernaD" then 1 else -1
			cf = base * girar(Vector3.new(lado * 0.85, -1, 0) * s, CFrame.Angles(balanceo * lado * 0.6, 0, 0)) * h.base
		elseif h.grupo == "brazoD" or h.grupo == "brazoI" then
			local lado = if h.grupo == "brazoD" then 1 else -1
			local x = math.rad(brazos) - balanceo * lado * 0.5 * (1 - carga)
			cf = tronco * girar(Vector3.new(lado * 2.3, 2, 0) * s, CFrame.Angles(x, 0, lado * math.rad(6 + abre))) * h.base
		elseif h.grupo == "sol" then
			cf = tronco * girar(Vector3.new(0, 2.2, 1.6) * s, CFrame.Angles(0, 0, ahora * (0.4 + carga * 3))) * h.base
		else
			cf = tronco * CFrame.new(0, respira * s, 0) * h.base
		end
		table.insert(partes, h.p)
		table.insert(cfs, cf)
	end
end

-- ===== Armas y poderes en la mano =====
local enMano: { [Model]: { modelo: Model, firma: string } } = {}

local function armar(personaje: Model, mano: BasePart, familia: string, rareza: number): Model
	local f = Habilidades.Familias[familia]
	local r = Botin.Rarezas[rareza]
	local m = Instance.new("Model")
	m.Name = "EnMano"
	local metal, brillo = Color3.fromRGB(205, 212, 225), if rareza >= 2 then r.color else f.color2
	local function pon(tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material, forma: Enum.PartType?): Part
		local p = parte(m, forma or Enum.PartType.Block, tam, color, material)
		p.Anchored = false
		p.Massless = true
		p.CFrame = mano.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = mano, p, cf
		w.Parent = p
		return p
	end
	-- la hoja sale hacia -Z: al levantar el brazo al frente apunta al cielo
	local agarre = CFrame.new(0, -0.15, 0)
	local punta: Part
	if familia == "Espada" then
		pon(Vector3.new(0.3, 0.3, 1.3), agarre, Color3.fromRGB(70, 48, 38), Enum.Material.Leather)
		pon(Vector3.new(0.4, 1.7, 0.35), agarre * CFrame.new(0, 0, -0.8), Color3.fromRGB(215, 175, 80), Enum.Material.Metal)
		pon(Vector3.new(0.16, 0.75, 4.2), agarre * CFrame.new(0, 0, -3), metal, Enum.Material.Metal)
		pon(Vector3.new(0.2, 0.2, 3.9), agarre * CFrame.new(0, 0, -3), brillo, NEON)
		punta = pon(Vector3.new(0.14, 0.52, 0.52), agarre * CFrame.new(0, 0, -5.1) * CFrame.Angles(math.rad(45), 0, 0), metal, Enum.Material.Metal)
	elseif familia == "Lanza" then
		pon(Vector3.new(0.3, 0.3, 8), agarre * CFrame.new(0, 0, -0.8), Color3.fromRGB(95, 66, 44), Enum.Material.Wood)
		pon(Vector3.new(0.5, 0.9, 0.5), agarre * CFrame.new(0, 0, -4.7), Color3.fromRGB(215, 175, 80), Enum.Material.Metal)
		pon(Vector3.new(0.18, 0.95, 1.8), agarre * CFrame.new(0, 0, -5.7), metal, Enum.Material.Metal)
		pon(Vector3.new(0.22, 0.25, 1.9), agarre * CFrame.new(0, 0, -5.7), brillo, NEON)
		punta = pon(Vector3.new(0.16, 0.67, 0.67), agarre * CFrame.new(0, 0, -6.6) * CFrame.Angles(math.rad(45), 0, 0), metal, Enum.Material.Metal)
	elseif familia == "Martillo" then
		pon(Vector3.new(0.4, 0.4, 5), agarre * CFrame.new(0, 0, -1.6), Color3.fromRGB(80, 58, 44), Enum.Material.Wood)
		punta = pon(Vector3.new(1.7, 3.4, 1.9), agarre * CFrame.new(0, 0, -4.4), Color3.fromRGB(135, 125, 110), PIEDRA)
		pon(Vector3.new(1.9, 0.3, 2.05), agarre * CFrame.new(0, 1, -4.4), brillo, NEON)
		pon(Vector3.new(1.9, 0.3, 2.05), agarre * CFrame.new(0, -1, -4.4), brillo, NEON)
	else -- poder: orbe que flota sobre la mano
		local orbe = CFrame.new(0, -1.3, 0)
		punta = pon(Vector3.one * 1.1, orbe, f.color, NEON, Enum.PartType.Ball)
		pon(Vector3.one * 1.6, orbe, f.color2, Enum.Material.ForceField, Enum.PartType.Ball)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(f.color2, f.color)
		e.LightEmission = 0.8
		e.Size = NumberSequence.new(0.7, 0)
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 18
		e.Parent = punta
	end
	if rareza >= 4 then -- de legendario para arriba, aura del color de la rareza
		local e = Instance.new("ParticleEmitter")
		e.Texture = if rareza == 8 then "rbxasset://textures/particles/fire_main.dds" else "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(r.color)
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.5 + rareza * 0.09, 0)
		e.Lifetime = NumberRange.new(0.4, 0.9)
		e.Speed = NumberRange.new(0.5, 2)
		e.Rate = 4 + rareza * 3
		e.Parent = punta
		local l = Instance.new("PointLight")
		l.Color = r.color
		l.Range = 6 + rareza
		l.Brightness = 1.5
		l.Parent = punta
	end
	m.Parent = personaje
	return m
end

local function revisarMano(j: Player)
	local personaje = j.Character
	local mano = personaje and (personaje:FindFirstChild("RightHand") or personaje:FindFirstChild("Right Arm"))
	if not personaje or not mano or not mano:IsA("BasePart") then
		return
	end
	local clave = j:GetAttribute(if j:GetAttribute("Modo") == "poder" then "Poder" else "Arma")
	local firma = if type(clave) == "string" then clave else ""
	local viejo = enMano[personaje]
	if viejo and viejo.firma == firma and viejo.modelo.Parent == personaje then
		return
	end
	if viejo then
		viejo.modelo:Destroy()
		enMano[personaje] = nil
	end
	local familia, rareza = Botin.leer(firma)
	if familia and Habilidades.Familias[familia] then
		enMano[personaje] = { modelo = armar(personaje, mano, familia, rareza), firma = firma }
	end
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
