-- Construye todo el obby con código a partir de Config.Etapas.
-- El recorrido avanza hacia +X y va subiendo. Debajo hay un mar de lava.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("ObbyCompartido"):WaitForChild("Config"))

local Generador = {}

-- Paleta: cada etapa recibe un color del arcoíris.
local function colorEtapa(i: number): Color3
	return Color3.fromHSV(((i - 1) / #Config.Etapas) * 0.85, 0.55, 0.95)
end

local ROJO_MORTAL = Color3.fromRGB(255, 60, 40)

-- Crea una parte anclada. `etiquetas` son tags de CollectionService que
-- activan comportamientos (ver Mecanismos). Si `sinPadre` es true, no la
-- coloca en el mundo todavía (útil para montarle constraints antes).
local function crearParte(padre: Instance, props: { [string]: any }, etiquetas: { string }?, sinPadre: boolean?): BasePart
	local clase = props.ClassName or "Part"
	local p = Instance.new(clase) :: BasePart
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if props.Size then
		p.Size = props.Size
	end
	for k, v in props do
		if k ~= "ClassName" and k ~= "Size" then
			(p :: any)[k] = v
		end
	end
	if etiquetas then
		for _, tag in etiquetas do
			CollectionService:AddTag(p, tag)
		end
	end
	if not sinPadre then
		p.Parent = padre
	end
	return p
end

-- Plataforma rectangular cuya cara superior está a la altura `arriba`
-- y que va de x = `izq` a x = `der`.
local function plataforma(padre: Instance, izq: number, der: number, arriba: number, z: number, ancho: number, color: Color3, etiquetas: { string }?): BasePart
	return crearParte(padre, {
		Name = "Plataforma",
		Size = Vector3.new(der - izq, 1, ancho),
		CFrame = CFrame.new((izq + der) / 2, arriba - 0.5, z),
		Color = color,
	}, etiquetas)
end

-- Cada tramo recibe `p`: el borde derecho del suelo firme anterior
-- (a la altura de su cara superior) y devuelve el nuevo borde derecho.
type Ctx = { carpeta: Instance, color: Color3 }
local Tramos: { [string]: (t: any, p: Vector3, ctx: Ctx) -> Vector3 } = {}

function Tramos.Saltos(t, p, ctx)
	local x, y = p.X, p.Y
	for i = 1, t.cantidad do
		local izq = x + t.hueco
		local der = izq + t.tamano
		y += t.subida or 0
		local z = 0
		if t.zigzag then
			z = if i % 2 == 0 then 2.5 else -2.5
		end
		plataforma(ctx.carpeta, izq, der, y, z, t.ancho or t.tamano, ctx.color)
		x = der
	end
	return Vector3.new(x, y, 0)
end

function Tramos.Lava(t, p, ctx)
	plataforma(ctx.carpeta, p.X, p.X + t.largo, p.Y, 0, 6, ctx.color)
	for i = 1, t.franjas do
		local cx = p.X + t.largo * i / (t.franjas + 1)
		crearParte(ctx.carpeta, {
			Name = "FranjaLava",
			Size = Vector3.new(2.5, 1, 6.2),
			CFrame = CFrame.new(cx, p.Y + 0.5, 0),
			Color = ROJO_MORTAL,
			Material = Enum.Material.Neon,
		}, { "Mortal" })
	end
	return p + Vector3.new(t.largo, 0, 0)
end

function Tramos.Escalera(t, p, ctx)
	local altura = math.max(2, math.floor(t.altura / 2) * 2) -- múltiplo de 2
	crearParte(ctx.carpeta, {
		ClassName = "TrussPart",
		Name = "Escalera",
		Size = Vector3.new(2, altura, 2),
		CFrame = CFrame.new(p.X + 1, p.Y + altura / 2, 0),
		Color = Color3.fromRGB(90, 90, 100),
		Material = Enum.Material.Metal,
	})
	plataforma(ctx.carpeta, p.X + 2, p.X + 10, p.Y + altura, 0, 8, ctx.color)
	return Vector3.new(p.X + 10, p.Y + altura, 0)
end

function Tramos.Desaparece(t, p, ctx)
	local x = p.X
	local claro = ctx.color:Lerp(Color3.new(1, 1, 1), 0.5)
	for _ = 1, t.cantidad do
		local izq = x + t.hueco
		local der = izq + t.tamano
		local baldosa = plataforma(ctx.carpeta, izq, der, p.Y, 0, t.tamano, claro, { "Desaparece" })
		baldosa.Name = "Baldosa"
		baldosa.Material = Enum.Material.Glass
		baldosa.Transparency = 0.15
		x = der
	end
	return Vector3.new(x, p.Y, 0)
end

function Tramos.Movil(t, p, ctx)
	local x = p.X
	local TAM = 6
	for _ = 1, t.cantidad do
		local centro = Vector3.new(x + t.hueco / 2, p.Y - 0.5, 0)
		local amplitud = t.hueco / 2 - TAM / 2 - 0.5

		-- Ancla invisible en medio del hueco: la plataforma se desliza respecto a ella.
		local ancla = crearParte(ctx.carpeta, {
			Name = "AnclaMovil",
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(centro),
			Transparency = 1,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
		})
		local a0 = Instance.new("Attachment")
		a0.Parent = ancla

		-- La plataforma NO está anclada: la mueve la física, así arrastra al jugador.
		local movil = crearParte(ctx.carpeta, {
			Name = "PlataformaMovil",
			Size = Vector3.new(TAM, 1, TAM),
			CFrame = CFrame.new(centro),
			Color = ctx.color:Lerp(Color3.new(0, 0, 0), 0.25),
			Material = Enum.Material.DiamondPlate,
			Anchored = false,
		}, { "Movil" }, true)
		movil:SetAttribute("Amplitud", amplitud)
		movil:SetAttribute("Periodo", t.periodo)
		local a1 = Instance.new("Attachment")
		a1.Parent = movil

		local riel = Instance.new("PrismaticConstraint")
		riel.Attachment0 = a0
		riel.Attachment1 = a1
		riel.ActuatorType = Enum.ActuatorType.Servo
		riel.ServoMaxForce = math.huge
		riel.Speed = 8
		riel.LimitsEnabled = true
		riel.LowerLimit = -amplitud
		riel.UpperLimit = amplitud
		riel.Parent = movil
		movil.Parent = ctx.carpeta

		-- Repisa fija al otro lado del hueco.
		plataforma(ctx.carpeta, x + t.hueco, x + t.hueco + 6, p.Y, 0, 6, ctx.color)
		x += t.hueco + 6
	end
	return Vector3.new(x, p.Y, 0)
end

function Tramos.Giratorio(t, p, ctx)
	local SEPARACION = 17 -- cada barra barre un círculo de radio 7.5
	local largo = SEPARACION * t.barras + 1
	plataforma(ctx.carpeta, p.X, p.X + largo, p.Y, 0, 16, ctx.color)
	for i = 1, t.barras do
		local cx = p.X + SEPARACION * (i - 0.5) + 0.5
		local centro = CFrame.new(cx, p.Y + 1.5, 0)
		local eje = CFrame.Angles(0, 0, math.pi / 2) -- el eje X del attachment apunta hacia arriba

		local poste = crearParte(ctx.carpeta, {
			Name = "Poste",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 1.5, 1.5),
			CFrame = centro * eje,
			Color = Color3.fromRGB(60, 60, 70),
			Material = Enum.Material.Metal,
		})
		local a0 = Instance.new("Attachment")
		a0.Parent = poste -- el cilindro ya está girado: su eje X apunta arriba

		local barra = crearParte(ctx.carpeta, {
			Name = "BarraGiratoria",
			Size = Vector3.new(15, 1, 1),
			CFrame = centro,
			Color = ROJO_MORTAL,
			Material = Enum.Material.Neon,
			Anchored = false,
			CanCollide = false,
		}, { "Mortal", "Giratorio" }, true)
		local a1 = Instance.new("Attachment")
		a1.CFrame = eje
		a1.Parent = barra

		local motor = Instance.new("HingeConstraint")
		motor.Attachment0 = a0
		motor.Attachment1 = a1
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.AngularVelocity = t.velocidad * (if i % 2 == 0 then -1 else 1)
		motor.MotorMaxTorque = math.huge
		motor.MotorMaxAcceleration = math.huge
		motor.Parent = barra
		barra.Parent = ctx.carpeta
	end
	return p + Vector3.new(largo, 0, 0)
end

function Tramos.Trampolin(t, p, ctx)
	local x, y = p.X, p.Y
	for _ = 1, t.cantidad do
		local pad = plataforma(ctx.carpeta, x, x + 4, y, 0, 6, Color3.fromRGB(80, 255, 120), { "Trampolin" })
		pad.Name = "Trampolin"
		pad.Material = Enum.Material.Neon
		pad:SetAttribute("Fuerza", t.fuerza)
		y += t.subida
		plataforma(ctx.carpeta, x + 8, x + 18, y, 0, 8, ctx.color)
		x += 18
	end
	return Vector3.new(x, y, 0)
end

-- Checkpoint: cuadrado de 10x10 con su número pintado encima.
local function crearCheckpoint(padre: Instance, numero: number, izq: number, arriba: number, esMeta: boolean): BasePart
	local props = {
		Name = if esMeta then "Meta" else "Checkpoint" .. numero,
		Size = Vector3.new(10, 1, 10),
		CFrame = CFrame.new(izq + 5, arriba - 0.5, 0),
		Color = if esMeta then Color3.fromRGB(255, 205, 50) else Color3.fromRGB(245, 245, 245),
		Material = if esMeta then Enum.Material.Neon else Enum.Material.SmoothPlastic,
	}
	if numero == 1 then
		props.ClassName = "SpawnLocation"
	end
	local cp = crearParte(padre, props, { if esMeta then "Meta" else "Checkpoint" })
	cp:SetAttribute("Etapa", numero)
	if cp:IsA("SpawnLocation") then
		cp.Neutral = true
		cp.Duration = 0
		cp.AllowTeamChangeOnTouch = false
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = if esMeta then "META" else tostring(numero)
	texto.TextScaled = true
	texto.Font = Enum.Font.FredokaOne
	texto.TextColor3 = Color3.fromRGB(40, 40, 50)
	texto.Rotation = 90 -- legible mirando hacia +X
	texto.Parent = gui
	gui.Parent = cp

	if esMeta then
		local confeti = Instance.new("ParticleEmitter")
		confeti.Name = "Confeti"
		confeti.Enabled = false
		confeti.Rate = 0
		confeti.Lifetime = NumberRange.new(2, 3)
		confeti.Speed = NumberRange.new(25, 40)
		confeti.SpreadAngle = Vector2.new(35, 35)
		confeti.Acceleration = Vector3.new(0, -30, 0)
		confeti.Rotation = NumberRange.new(0, 360)
		confeti.RotSpeed = NumberRange.new(-200, 200)
		confeti.Size = NumberSequence.new(0.5)
		confeti.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 60)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 200, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 90, 255)),
		})
		confeti.Parent = cp
	end
	return cp
end

export type Mapa = { checkpoints: { BasePart }, meta: BasePart, total: number }

function Generador.construir(): Mapa
	local viejo = workspace:FindFirstChild("Obby")
	if viejo then
		viejo:Destroy()
	end
	local raiz = Instance.new("Folder")
	raiz.Name = "Obby"
	raiz.Parent = workspace

	local checkpoints = {}
	local y0 = Config.AlturaInicial
	checkpoints[1] = crearCheckpoint(raiz, 1, -5, y0, false)
	local p = Vector3.new(5, y0, 0)
	local meta: BasePart

	for i, etapa in Config.Etapas do
		local carpeta = Instance.new("Folder")
		carpeta.Name = string.format("Etapa%02d_%s", i, etapa.nombre)
		carpeta.Parent = raiz
		local ctx: Ctx = { carpeta = carpeta, color = colorEtapa(i) }

		for _, tramo in etapa.tramos do
			local construir = Tramos[tramo.tipo]
			if not construir then
				error(string.format("Etapa %d: tipo de tramo desconocido '%s'", i, tostring(tramo.tipo)))
			end
			p = construir(tramo, p, ctx)
		end

		local izq = p.X + Config.HuecoAntesDeCheckpoint
		local arriba = p.Y + 1
		local esMeta = i == #Config.Etapas
		local cp = crearCheckpoint(raiz, i + 1, izq, arriba, esMeta)
		if esMeta then
			meta = cp
		else
			checkpoints[i + 1] = cp
		end
		p = Vector3.new(izq + 10, arriba, 0)
	end

	-- Mar de lava bajo todo el recorrido (partido en trozos: una parte mide 2048 como máximo).
	local inicio, fin = -80, p.X + 80
	local nivelLava = y0 - 30
	local TROZO = 1024
	local x = inicio
	while x < fin do
		local largo = math.min(TROZO, fin - x)
		crearParte(raiz, {
			Name = "MarDeLava",
			Size = Vector3.new(largo, 2, 400),
			CFrame = CFrame.new(x + largo / 2, nivelLava, 0),
			Color = Color3.fromRGB(255, 90, 20),
			Material = Enum.Material.Neon,
		}, { "Mortal" })
		x += largo
	end

	return { checkpoints = checkpoints, meta = meta, total = #Config.Etapas }
end

return Generador
