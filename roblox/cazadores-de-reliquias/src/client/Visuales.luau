--!strict
-- Enemigos (se animan y se rompen en cada cliente), lo que cada jugador lleva en la mano o puesto, y las armas escondidas
-- clavadas en su piedra. El cuerpo de un enemigo es el modelo que trajo el servidor (Plantillas) movido por Actores
-- (o por Marioneta, los jefes que ya tienen su guion);
-- si no llegó, el de bloques que arma Cuerpos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Poderes = require(script.Parent:WaitForChild("Poderes"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Cadena = require(script.Parent:WaitForChild("Cadena"))
local Estola = require(script.Parent:WaitForChild("Estola"))
local Mano = require(script.Parent:WaitForChild("Mano"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Cuerpos = require(script.Parent:WaitForChild("Cuerpos"))
local Titere = require(script.Parent:WaitForChild("Titere"))
local Actores = require(script.Parent:WaitForChild("Actores"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Marioneta = require(script.Parent:WaitForChild("Marioneta"))
local Jefes = require(script.Parent:WaitForChild("Jefes"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Visuales = {}
local NEON, CIL, BOLA = Enum.Material.Neon, Enum.PartType.Cylinder, Enum.PartType.Ball
-- Enemigos chicos, en studs desde la cámara: más allá de LEJOS no se dibujan, y más allá de MEDIO pierden los detalles finos y se
-- mueven uno de cada 3 cuadros. Son decenas: así el celular sólo carga con los que tienes enfrente.
local LEJOS, MEDIO, JEFE_LEJOS = 150, 65, 260
local DESPERTAR = 3 -- segundos: lo que tarda un jefe en despertar, a la vista de quien ya está ahí
local BULTO = if UserInputService.TouchEnabled then 3.4 else 1.6 -- studs cúbicos: la sombra de una mano o de un adorno no se nota, y cuesta igual que la del pecho

type Hueso = Cuerpos.Hueso
type Esqueleto = Cuerpos.Esqueleto
type Pose = Cuerpos.Pose
type Cuerpo = {
	raiz: BasePart, tipo: string, modelo: Model, huesos: { Hueso }, esqueleto: Esqueleto, quieto: Pose, cf: CFrame, paso: number,
	barra: Frame?, gesto: string, gestoInicio: number, gestoDur: number, escala: number, destello: number,
	claro: number, -- 0 = sólido; se aclara cuando te tapa la vista
	mas: number, -- y qué tan clara va su pieza más aclarada
	pausa: number, -- hasta cuándo no vuelve a ponerse blanco por un golpe
	entero: number, -- y si es un jefe, hasta cuándo un golpe sólo le enciende la orilla
	turno: number, atrasado: number, -- los que están lejos se mueven uno de cada 4 cuadros
	oculto: boolean, -- tan lejos que ni se dibuja
	detalles: Model?, simple: boolean, -- las piezas finas, y si ahora están guardadas
	letra: TextLabel?, nombrado: boolean, -- su letrero, y si ahora dice el nombre completo
	actor: Actores.Actor?, estela: Trail?, brillo: Highlight?, -- sólo si tiene cuerpo nuevo: quien lo mueve, el rastro de su arma y el destello
	jefe: Marioneta.Jefe?, -- sólo los jefes con guion: se mueven y caen a su manera
	roto: boolean?, -- su guion falló: se queda con el cuerpo de bloques
	pidio: boolean?, -- ya se pidieron las formas y los dibujos de sus efectos
	abierto: { h: Highlight, chispa: number }?, -- el jefe tiene la guardia abierta: contorno dorado y cuadritos que suben
	velo: { h: Highlight, f: number }?, -- el jefe se cubre: queda a oscuras
	farol: { a: Attachment, l: PointLight }?, -- la luz que siempre le da de frente al jefe
	piso: number, medio: number, -- a qué altura está el suelo de su casa, y su centro sobre él
	apoyo: { number }?, -- el que anda en cuatro patas: a qué altura está el piso debajo de cada una
}
local yo = Players.LocalPlayer
local cuerpos: { [Instance]: Cuerpo } = {}
local armados = 0

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function gira(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local function efectos(): Instance
	return workspace:FindFirstChild("Efectos") or workspace
end

local function tonoDeNivel(t: TextLabel, info: Config.InfoEnemigo)
	local mio = yo:GetAttribute("Nivel")
	t.TextColor3 = Piezas.tonoDeNivel((info.nivel or 1) - (if type(mio) == "number" then mio else 1))
end
-- Letrero de un enemigo chico: nivel y nombre, en letra pequeña. La barra de vida sólo sale cuando ya está herido.
local LETRA = (if UserInputService.TouchEnabled then 13 else 15) + math.min(4, math.round(Letra.mas())) -- quien las agrandó en Roblox, también aquí
local NOMBRE_LEJOS = 42 -- studs desde ti: más allá, sin letrero
local function letrero(raiz: BasePart, info: Config.InfoEnemigo): (Frame, TextLabel)
	local b = Instance.new("BillboardGui")
	Idioma.propio(b)
	b.Size = UDim2.fromOffset(130, LETRA + 9)
	b.StudsOffset = Vector3.new(0, info.altura / 2 + 1, 0)
	b.MaxDistance = 75
	b.Adornee = raiz
	b.Parent = raiz
	local t = Piezas.texto(b, `Nv {info.nivel}`, UDim2.new(1, 0, 0, LETRA + 1), UDim2.new())
	t.Visible = false
	t.TextScaled = false
	Letra.fija(t, LETRA)
	tonoDeNivel(t, info)
	local fondo = Piezas.marco(b, UDim2.fromOffset(48, 5), UDim2.new(0.5, -24, 0, LETRA + 3), Piezas.HUECO)
	fondo.Visible = false
	local borde = Instance.new("UIStroke") -- un contorno de un cuadrito, sin redondear
	borde.Color, borde.Thickness, borde.LineJoinMode = Piezas.TINTA, 1.5, Enum.LineJoinMode.Miter
	borde.Parent = fondo
	local barra = Piezas.marco(fondo, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(226, 44, 60))
	Piezas.marco(barra, UDim2.new(1, 0, 0, 2), UDim2.new(), Color3.new(1, 1, 1), 0.6)
	return barra, t
end
-- Pocos letreros y sin encimarse: de cada tipo sólo el más cercano dice su nombre, los demás su nivel, y el que caería sobre otro no sale.
-- Con quien ya estás peleando va primero.
type Letrero = { c: Cuerpo, letra: TextLabel, d: number }
local function nombrar(desde: Vector3, cam: Camera)
	local lista: { Letrero } = {}
	for _, c in cuerpos do
		local letra = c.letra
		if letra then
			local d = (c.raiz.Position - desde).Magnitude
			if c.oculto or not (d < NOMBRE_LEJOS) then
				letra.Visible, c.nombrado = false, false
			else
				local herido = c.barra ~= nil and (c.barra.Parent :: Frame).Visible
				table.insert(lista, { c = c, letra = letra, d = d - (if c.nombrado then 4 else 0) - (if herido then 16 else 0) }) -- el 4: para que no brinque de uno a otro
			end
		end
	end
	table.sort(lista, function(a: Letrero, b: Letrero)
		return a.d < b.d
	end)
	local pantalla = cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2))
	local dicho: { [string]: boolean }, puestos: { { x: number, y: number, medio: number } } = {}, {}
	for _, q in lista do
		local c, info = q.c, Config.Enemigos[q.c.tipo]
		local p = cam.CFrame:PointToObjectSpace(c.raiz.Position + Vector3.new(0, info.altura / 2 + 1, 0))
		local entero = not dicho[c.tipo]
		local t = Idioma.di(if entero then `Nv {info.nivel} · {info.nombre}` else `Nv {info.nivel}`)
		local x, y, medio = p.X / -p.Z * pantalla, p.Y / -p.Z * pantalla, (utf8.len(t) or 0) * LETRA * 0.16 + 4
		local cabe = p.Z < -1
		for _, o in puestos do
			if math.abs(o.x - x) < o.medio + medio and math.abs(o.y - y) < LETRA + 4 then
				cabe = false
				break
			end
		end
		q.letra.Visible, c.nombrado = cabe, cabe and entero
		if cabe then
			dicho[c.tipo] = true
			table.insert(puestos, { x = x, y = y, medio = medio })
			q.letra.Text = t
		end
	end
end

-- El rastro que deja su arma al golpear: de la empuñadura a la punta.
local function rastro(arma: BasePart, mano: Vector3, color: Color3): Trail
	local tam, base = arma.Size, arma:GetAttribute("Base") :: CFrame
	local eje = if tam.X > tam.Y and tam.X > tam.Z then Vector3.xAxis elseif tam.Y > tam.Z then Vector3.yAxis else Vector3.zAxis
	local medio = eje * tam:Dot(eje) / 2
	if (base * medio - mano).Magnitude < (base * -medio - mano).Magnitude then
		medio = -medio
	end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = medio * 0.15, medio
	a.Parent, b.Parent = arma, arma
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.Enabled = false
	t.Lifetime = 0.16
	t.MinLength = 0.05
	t.LightEmission = 0.9
	t.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	t.Transparency = NumberSequence.new(0.25, 1)
	t.WidthScale = NumberSequence.new(1, 0.35)
	t.Parent = arma
	return t
end
-- Si el guion de un jefe tropieza, ese jefe sigue con su cuerpo de bloques: por uno no se cae toda la pantalla.
local function fallo(c: Cuerpo, por: unknown)
	c.roto = true
	warn(`[jefe] {c.tipo}: {por}`)
end
-- Le pone cuerpo a un enemigo: el modelo que trajo el servidor o, mientras no llegue, el de bloques.
local function armar(c: Cuerpo)
	local info = Config.Enemigos[c.tipo]
	local plantilla = Marioneta.plantilla(c.tipo)
	local guion = if plantilla then Jefes.de(c.tipo) else nil
	local mide = if plantilla then plantilla:GetAttribute("Mide") else nil
	if plantilla and info.jefe then
		if guion and type(mide) == "number" and not c.roto then
			local m = plantilla:Clone()
			local bien, j = pcall(Marioneta.nuevo, c.tipo, guion, m, info.altura, mide)
			if bien then
				c.modelo, c.jefe, c.huesos, c.detalles = m, j, {}, nil
				for i, z in j.piezas do
					c.huesos[i] = { p = z.p, base = z.base, grupo = z.de, fase = 0, luz = string.find(z.p.Name, "_luz", 1, true) ~= nil }
				end
				local fase = c.raiz:GetAttribute("Fase")
				if type(fase) == "number" and fase > 1 then -- llegó con la pelea empezada
					Marioneta.fase(j, fase)
				end
				if guion.empezada and c.raiz:GetAttribute("Despierto") then
					guion.empezada(j)
				end
			else
				m:Destroy()
				fallo(c, j)
			end
		end
	elseif plantilla and Actores.preparado(c.tipo) then
		local m = plantilla:Clone()
		local juntas, piezas = Titere.leer(m)
		local actor = Actores.nuevo(c.tipo, juntas, piezas, info.altura, c.turno)
		if actor then
			c.modelo, c.actor, c.huesos, c.detalles = m, actor, {}, nil
			for i, z in piezas do
				c.huesos[i] = { p = z.p, base = z.base, grupo = z.de, fase = 0 }
				local q = z.p.Size
				z.p.CastShadow = z.p.CastShadow and (q.X * q.Y * q.Z > BULTO or string.find(z.p.Name, "Leg") ~= nil)
			end
			local arma = m:FindFirstChild("Arma")
			local mano = m:FindFirstChild("RightHand")
			local pivote = if mano then mano:GetAttribute("Pivote") else nil
			if arma and arma:IsA("BasePart") and typeof(pivote) == "Vector3" then
				c.estela = rastro(arma, pivote, Habilidades.Familias[info.elemento or "Espada"].color)
			end
		else
			m:Destroy()
		end
	end
	if not c.actor and not c.jefe then
		local m = Instance.new("Model")
		c.modelo = m
		c.huesos, c.esqueleto, c.quieto = Cuerpos.crear(c.tipo, m, c.escala)
		if not info.jefe then
			local detalles = Instance.new("Model")
			detalles.Name = "Detalles"
			for _, h in c.huesos do
				local t = h.p.Size / c.escala
				if h.grupo ~= "arma" and t.X + t.Y + t.Z - math.max(t.X, t.Y, t.Z) < 0.72 then -- delgada por sus otros dos lados
					h.fino = true
					h.p.Parent = detalles
				end
			end
			detalles.Parent = m
			c.detalles = detalles
		end
	end
	c.modelo.Name = "Cuerpo" .. c.tipo
	-- Las piezas nacen en el centro del mundo (el refugio) y a lo que está lejos no se le mueve: se arma ya en su lugar.
	c.simple = false
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	Visuales.poseEnemigo(c, os.clock(), 0, partes, cfs)
	for i, p in partes do
		p.CFrame = cfs[i]
	end
	c.modelo.Parent = if c.oculto then nil else efectos()
end
-- Llegó un modelo del servidor: se lo ponen los que ya andaban con cuerpo de bloques.
local function estrenar(m: Instance)
	for _ = 1, 40 do
		if Marioneta.plantilla(m.Name) then
			break
		end
		task.wait(0.25) -- sus piezas pueden llegar después que él
	end
	local info, plantilla = Config.Enemigos[m.Name], Marioneta.plantilla(m.Name)
	if not info or not plantilla then
		return -- un cofre, o no llegó completo
	end
	if not info.jefe then
		local juntas, piezas = Titere.leer(plantilla)
		Actores.calentar(m.Name, juntas, piezas, info.nivel or 1) -- primero los de los campamentos más cercanos
	end
	local esperan: { Cuerpo } = {}
	for _, c in cuerpos do
		if c.tipo == m.Name and not c.actor and not c.jefe then
			table.insert(esperan, c)
		end
	end
	local desde = os.clock()
	for _, c in esperan do
		if os.clock() - desde > 0.004 then -- son muchas piezas: unos cuantos por cuadro
			task.wait()
			desde = os.clock()
		end
		if cuerpos[c.raiz] == c and not c.actor and not c.jefe then
			local viejo = c.modelo
			armar(c)
			viejo:Destroy()
		end
	end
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
	armados += 1
	local barra: Frame?, letra: TextLabel? = nil, nil
	if not info.jefe then
		barra, letra = letrero(raiz, info)
	end
	local suelo = raiz:GetAttribute("Piso")
	local c: Cuerpo = {
		raiz = raiz, tipo = tipo, modelo = Instance.new("Model"), huesos = {}, esqueleto = {} :: any, quieto = {}, cf = raiz.CFrame, paso = 0, gesto = "", gestoInicio = 0,
		gestoDur = 1, escala = info.altura / 7, destello = 0, claro = 0, mas = 0, pausa = 0, entero = 0, turno = armados, atrasado = 0, oculto = false, detalles = nil, simple = false,
		barra = barra, letra = letra, nombrado = false, actor = nil, estela = nil, brillo = nil, jefe = nil,
		piso = if type(suelo) == "number" then suelo else 0, medio = info.altura / 2, apoyo = nil,
	}
	armar(c)
	cuerpos[raiz] = c
	local vida = info.vida
	raiz:GetAttributeChangedSignal("Vida"):Connect(function()
		local v, max = raiz:GetAttribute("Vida"), raiz:GetAttribute("VidaMax")
		if type(v) == "number" and type(max) == "number" then
			local ahora = os.clock()
			if v < vida and ahora > c.pausa then -- entre varios, el jefe no se queda pintado de blanco
				c.pausa = ahora + (if c.actor or c.jefe then 0.2 else 0.4)
				if Dibujo.destellos() then
					c.destello = ahora + 0.1
				end
				local actor, jefe = c.actor, c.jefe
				local mio = yo.Character and yo.Character:FindFirstChild("HumanoidRootPart")
				if (actor or jefe) and mio and mio:IsA("BasePart") then -- se dobla con el golpe
					local fuera = Vector3.new(c.cf.X - mio.Position.X, 0, c.cf.Z - mio.Position.Z)
					if fuera.Magnitude > 0.1 and actor then
						Titere.sacudir(actor.t, fuera.Unit, if info.jefe then 1.5 else 5)
					elseif fuera.Magnitude > 0.1 and jefe then
						local d = jefe.suelo:VectorToObjectSpace(fuera.Unit)
						Marioneta.empujar(jefe, "golpeado", Vector3.new(d.Z, 0, -d.X) * 0.9)
					end
				end
			end
			vida = v
			if c.barra then
				c.barra.Size = UDim2.fromScale(math.clamp(v / max, 0, 1), 1)
				local fondo = c.barra.Parent
				if fondo and fondo:IsA("Frame") then
					fondo.Visible = v < max
				end
			end
		end
	end)
	raiz:GetAttributeChangedSignal("Caida"):Connect(function()
		derrumbar(c, raiz:GetAttribute("Caida"))
	end)
	raiz:GetAttributeChangedSignal("Fase"):Connect(function()
		local j, fase = c.jefe, raiz:GetAttribute("Fase")
		-- quien vio la transformación ya la tiene: aquí sólo se pone al día el que estaba lejos, o cuando el jefe vuelve a empezar
		local g = if j then j.gesto else nil
		if j and type(fase) == "number" and fase ~= j.fase and not (fase > 1 and g and (g.nombre == "fase" or g.accion.cambia)) then
			Marioneta.soltar(j, 0.4)
			Marioneta.fase(j, fase)
		end
	end)
	-- Cada quien lo ve despertar con su primer gesto. A quien andaba lejos no le llega: se le avisa después, para que no lo encuentre dormido.
	raiz:GetAttributeChangedSignal("Despierto"):Connect(function()
		local despierto = raiz:GetAttribute("Despierto") == true
		task.delay(if despierto then DESPERTAR else 0, function()
			local j = c.jefe
			local empezada = if j then j.guion.empezada else nil
			if not j or not empezada or cuerpos[raiz] ~= c or (raiz:GetAttribute("Despierto") == true) ~= despierto then
				return
			end
			if despierto then
				empezada(j)
			elseif raiz:GetAttribute("Fase") == 1 then -- se quedó solo: vuelve a dormirse
				Marioneta.soltar(j, 0.4)
				Marioneta.fase(j, 1)
			end
		end)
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
		-- lo que lleva dibujo encima no se puede teñir: se le quita
		local piel = t.p:FindFirstChildWhichIsA("SurfaceAppearance")
		local malla = t.p:FindFirstChildWhichIsA("SpecialMesh")
		if piel then
			piel:Destroy()
		end
		if malla then
			malla.TextureId = ""
		end
		if t.p:IsA("MeshPart") then
			t.p.TextureID = ""
		end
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
		local piso = Relieve.tapa(pos.X, pos.Z)
		local suelo = piso + math.min(t.p.Size.X, t.p.Size.Y, t.p.Size.Z) / 2
		local quieto = pos.Y < suelo
		if quieto then
			pos = Vector3.new(pos.X, suelo, pos.Z)
		end
		local g = t.giro * math.min(s, if quieto then math.sqrt(math.max(0, 2 * (t.cf.Y - piso) / gravedad)) + 0.1 else s)
		return CFrame.new(pos) * CFrame.Angles(g.X, g.Y, g.Z) * t.cf.Rotation
	end
end

local ESTILO: { [string]: string } = {
	Espada = "corte", Dragon = "corte", Lanza = "golpe", Martillo = "golpe", Runas = "golpe", Fuego = "ceniza", Hielo = "hielo", Rayo = "rayo",
	Maldicion = "arena", Alba = "luz", Arco = "luz", Sombra = "vacio", Guadana = "vacio", Cosmos = "cosmos", Dagas = "corte", Marea = "agua", Punos = "golpe", Jungla = "flores", Cadenas = "golpe", Tiempo = "arena", Tridente = "agua", Serpiente = "flores",
}
local function romper(c: Cuerpo, familia: string, rework: number)
	local c1, c2 = Habilidades.colores(familia, rework)
	local f = { color = c1, color2 = c2 }
	local estilo = ESTILO[familia] or "golpe"
	local raiz, k = c.cf.Position, c.escala
	local centro = raiz
	local pie = Vector3.new(raiz.X, Relieve.tapa(raiz.X, raiz.Z) + 0.3, raiz.Z)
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
			if e:IsA("ParticleEmitter") or e:IsA("Light") or e:IsA("Trail") then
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
		Vfx.tajo(lado, 5.5 * k, -100, 100, 1.6 * k, f.color, f.color2, 0.4)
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
		Vfx.motas("FxLlamarada", CFrame.new(centro), { n = 9, color = f.color, color2 = f.color2, area = Vector3.new(3, 5, 3) * k, tam = { 2 * k, 3.4 * k, 2.6 * k }, vida = { 0.45, 0.9 }, vel = { 2 * k, 8 * k }, abre = 40, sube = 10, giro = { -25, 25 }, brillo = 2.2, suma = 0.7 })
		Vfx.vaho(centro + Vector3.new(0, 2 * k, 0), 4.5 * k, 5, 1.3, Color3.fromRGB(48, 42, 42), Color3.fromRGB(90, 70, 60), 0.1, 1)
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
		for i = 1, 4 do
			local a = i / 4 * math.pi * 2
			Vfx.brota("RacimoC", CFrame.new(pie + Vector3.new(math.cos(a), 0, math.sin(a)) * 2.2 * k) * CFrame.Angles(0, a, 0), k, { queda = 0.22, color = f.color2, brillo = f.color })
		end
		for _, t in trozos do
			t.espera = 0.35
		end
		task.delay(0.35, function()
			Vfx.quiebra(CFrame.new(centro), Vector3.new(4, 7, 4) * k, "FxCristal", f.color, 18)
			Vfx.fogonazo(centro, 7 * k, f.color, 0.3)
			Dibujo.sonido("chasquido", centro, 0.8, 1.6)
		end)
	elseif estilo == "rayo" then -- se sacude lleno de chispas y se desploma
		for i = 0, 4 do
			task.delay(i * 0.07, function()
				local a = azar:NextNumber(0, 6.28)
				local lejos = Vector3.new(math.cos(a), azar:NextNumber(-0.4, 0.8), math.sin(a)) * 5 * k
				Vfx.cinta("FxCintaRayo", { centro + lejos, centro + azar:NextUnitVector() * 1.4 * k, centro - lejos }, 1.8 * k, f.color, 0.16, { entra = 0.04, brillo = 2.6 })
			end)
		end
		Dibujo.sonido("zumbido", centro, 1, 1.4)
		for _, t in trozos do
			t.espera = 0.35 + azar:NextNumber(0, 0.12)
			t.v *= 0.35
		end
	elseif estilo == "arena" then -- se vuelve arena y se escurre
		pintar(trozos, if familia == "Tiempo" then f.color:Lerp(Color3.new(1, 1, 1), 0.3) else Color3.fromRGB(214, 184, 118), 0.9, Enum.Material.Sand)
		Vfx.motas("Humo", CFrame.new(centro), { n = 12, color = Color3.fromRGB(180, 150, 90), color2 = Color3.fromRGB(220, 196, 130), area = Vector3.new(4, 6, 4) * k, tam = { 1.6 * k, 2.6 * k, 3 * k }, vida = { 0.6, 1.1 }, vel = { 1, 5 * k }, abre = 180, cae = 16, freno = 2, brillo = 1, suma = 0, alfa = { 0.35, 0.55, 1 }, giro = { 0, 360 } })
		Dibujo.sonido("raspar", centro, 1.2, 1.6)
		for _, t in trozos do
			t.v *= 0.18
			t.espera = math.clamp(1 - (t.cf.Y - pie.Y) / (7 * k), 0, 1) * 0.35
		end
	elseif estilo == "agua" then -- se vuelve agua y se derrama
		pintar(trozos, f.color, 0.85, Enum.Material.Glass)
		Vfx.motas("Burbuja", CFrame.new(centro), { n = 10, color = f.color2, color2 = Color3.new(1, 1, 1), area = Vector3.new(4, 6, 4) * k, tam = { 0.5 * k, 1.2 * k, 0.8 * k }, vida = { 0.5, 1.1 }, vel = { 1, 5 * k }, abre = 180, sube = 7, brillo = 1.4, suma = 0.3 })
		Dibujo.sonido("chorro", centro, 1.2, 0.9)
		task.delay(0.34, function()
			Vfx.motas("FxSalpica", CFrame.new(pie + Vector3.new(0, 1.2 * k, 0)), { n = 5, color = f.color, color2 = f.color2, area = Vector3.new(4, 0.4, 4) * k, tam = { 2 * k, 5 * k, 4 * k }, vida = { 0.3, 0.55 }, vel = { 2, 8 * k }, abre = 60, giro = { -20, 20 }, brillo = 1.5, suma = 0.35 })
			Vfx.piso("FxOndas", pie, 2 * k, 8 * k, 0.9, f.color2, { brillo = 1.6, alfa = { 0, 0.1, 0.5, 1 } })
			Dibujo.sonido("salpica", pie, 1, 1.1)
		end)
		for _, t in trozos do
			t.v = Vector3.new(t.v.X * 0.35, t.v.Y * 0.1, t.v.Z * 0.35)
			t.espera = math.clamp(1 - (t.cf.Y - pie.Y) / (7 * k), 0, 1) * 0.12
		end
	elseif estilo == "flores" then -- se cubre de hojas y se deshace en pétalos
		pintar(trozos, f.color:Lerp(Color3.new(0, 0, 0), 0.35), 0.85, Enum.Material.Grass)
		Vfx.motas("Hoja", CFrame.new(centro), { n = 8, color = f.color, area = Vector3.new(4, 6, 4) * k, tam = { 0.8 * k, 1.2 * k, 0.9 * k }, vida = { 0.8, 1.4 }, vel = { 4, 11 * k }, abre = 180, cae = 14, freno = 2, giro = { 0, 360 }, gira = { -180, 180 }, brillo = 1.3 })
		Vfx.motas("FxPetalo", CFrame.new(centro), { n = 14, color = f.color2, color2 = Color3.new(1, 1, 1), area = Vector3.new(4, 6, 4) * k, tam = { 0.7 * k, 1.2 * k, 0.8 * k }, vida = { 0.9, 1.6 }, vel = { 5, 13 * k }, abre = 180, cae = 9, freno = 2, giro = { 0, 360 }, gira = { -160, 160 }, brillo = 1.6 })
		Dibujo.sonido("soplo", centro, 1.2, 0.9)
		Dibujo.sonido("carillon", centro, 1.3, 0.5)
		for _, t in trozos do
			t.v = Vector3.new(t.v.X * 0.4, t.v.Y * 0.3, t.v.Z * 0.4)
			t.espera = math.clamp((t.cf.Y - pie.Y) / (7 * k), 0, 1) * 0.2
		end
	elseif estilo == "luz" then -- se vuelve luz y asciende
		pintar(trozos, f.color, 0.85, NEON)
		Vfx.pilar(pie, 2.4 * k, 40, f.color, f.color2, 0.8)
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
			Vfx.lamina(if estilo == "vacio" then "FxOndas" else "FxGalaxia", CFrame.new(hoyo) * (if estilo == "vacio" then CFrame.new(0, 0.3 + i * 0.2, 0) else gira(20 * i - 20, 0, 24)), 6.5 * k, (1.5 + i) * k, dura * 0.8, if i == 1 then f.color2:Lerp(f.color, 0.5) else f.color, { gira = 5 - i * 3, brillo = 1.9 })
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
			task.delay(dura * 0.8, Vfx.estrella, hoyo, 9 * k, f.color, 0.35, 20)
		end
	else
		Dibujo.sonido("rocas", centro, 1, 1.4)
		Vfx.polvo(pie, 6, 4 * k)
	end
	Vfx.chispas(centro, Vector3.yAxis, 8, 26 * math.sqrt(k), 180, f.color2, f.color)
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
local function finalDeJefe(c: Cuerpo, familia: string, rework: number)
	local info = Config.Enemigos[c.tipo]
	local elemento = info.elemento or "Runas"
	local suyo = { color = Habilidades.colorDe(info) or Habilidades.Familias.Runas.color, color2 = Habilidades.Familias[elemento].color2 }
	Vfx.pide({ dibujos = { "FxSello" .. elemento } })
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
			Vfx.corte(centro + azar:NextUnitVector() * 3 * k, 4 * k, azar:NextNumber(0, 180), suyo.color, 0.16)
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
	romper(c, familia, rework)
	Vfx.piso("FxSello" .. elemento, pie, 2 * k, 9 * k, 1.6, suyo.color, { entra = 0.3, gira = 2, brillo = 1.8 })
	Vfx.halo(centro, 12 * k, suyo.color, 0.8, 1.3)
	Vfx.aro(centro, Vector3.yAxis, 5 * k, suyo.color2, 0.6)
	Vfx.pilar(pie, 3 * k, 90, suyo.color, suyo.color2, 1.3)
	Dibujo.estallido(centro, 6 * k, suyo.color, suyo.color2)
	Vfx.estrella(centro, 13 * k, suyo.color, 0.6, 12)
	Dibujo.sonido("derrumbe", centro, 0.7, 1.6)
	Dibujo.sonido("explosion", centro, 0.6, 1.4)
	Dibujo.sacudir(1.5, centro)
	for i = 1, 4 do
		Vfx.piso("FxAro", pie, 2 * k, 7 * i * k, 0.8, if i % 2 == 0 then suyo.color2 else suyo.color, { brillo = 1.8 })
		task.wait(0.14)
	end
	Dibujo.sonido("victoria", nil, 0.9)
end

-- `como`: la familia del golpe que lo venció, con "+" si iba en su segundo color.
function derrumbar(c: Cuerpo, como: unknown)
	if cuerpos[c.raiz] ~= c then
		return
	end
	cuerpos[c.raiz] = nil
	if c.brillo then
		c.brillo:Destroy()
		c.brillo = nil
	end
	if c.simple and c.detalles then
		c.simple = false
		c.detalles.Parent = c.modelo
		local partes: { BasePart }, cfs: { CFrame } = {}, {}
		Visuales.poseEnemigo(c, os.clock(), 0, partes, cfs)
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local piezas: { BasePart } = {}
	for i, h in c.huesos do
		piezas[i] = h.p
		if c.jefe or Config.Enemigos[c.tipo].jefe then
			h.p.LocalTransparencyModifier = 0 -- su final se ve completo
		end
	end
	local familia, mas = string.match(if type(como) == "string" then como else "", "^(%a+)(%+?)$")
	local con = if familia and Habilidades.Familias[familia] then familia else "Espada"
	local rework = if mas == "+" then Habilidades.CAMBIA else 0
	local jefe = c.jefe
	if c.oculto or (c.raiz.Position - (workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude > 260 then
		c.modelo:Destroy() -- nadie lo ve
	elseif jefe then
		Marioneta.morir(jefe, con, 2.7)
	elseif Config.Enemigos[c.tipo].jefe then
		task.spawn(finalDeJefe, c, con, rework)
	else
		Dibujo.restos(c.modelo, piezas)
		romper(c, con, rework)
	end
end

-- `d`: lo demás que mandó el servidor sobre ese movimiento. Devuelve si el cuerpo pone sus propios sonidos y efectos.
function Visuales.gesto(raiz: unknown, gesto: string, dur: number, d: { [string]: any }): boolean
	local c = cuerpos[raiz :: any]
	if not c then
		return false
	end
	local ritmo = d.ritmo or 1 -- los tiempos de un jefe vienen en su reloj
	c.gesto, c.gestoInicio, c.gestoDur = gesto, os.clock(), dur / ritmo
	if c.actor then
		Actores.gesto(c.actor, gesto, dur, d.cual)
	elseif c.jefe then
		c.jefe.ritmo = ritmo
		Dibujo.aRitmo(ritmo, Marioneta.gesto, c.jefe, gesto, dur, d)
	end
	return c.jefe ~= nil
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
-- Los que pelean a su manera. El filo apunta hacia abajo con hD + cD + m = 0, al frente con 90 y hacia arriba con 180;
-- un báculo, al revés: derecho con 0 y con la punta hacia el frente en -50.
local LANZA_ORBE: { Pose } = { { hD = 128, cD = 26, m = -124, zD = 14, tX = 10, tY = -16, hI = 30, cI = 60 }, { hD = 84, cD = 4, m = -142, tX = -16, tY = 20, hI = 78, cI = 8, zI = 24 } }
local BACULO: { [string]: { Pose } } = { orbes = LANZA_ORBE, suelo = LANZA_ORBE }
local PROPIOS: { [string]: { [string]: { Pose } } } = {
	JefeGuerra = { -- con la espada en alto se ve mejor así
		alzar = { { hD = 176, cD = 4, m = 0, hI = 40, zI = 40, tX = 10, alza = 1 }, { hD = 60, cD = 10, m = -20, tX = -24 } },
		carga = { { hD = -40, cD = 20, m = 10, hI = 60, cI = 80, tX = -26 }, { hD = 100, cD = 4, m = -10, tX = -30, hI = -30 } },
	},
	Saqueador = { golpe = { { hD = 146, cD = 50, m = 18, zD = 34, tY = -42, tX = 6, hI = 42, cI = 40 }, { hD = 66, cD = 6, m = 6, zD = -30, tY = 46, tX = -20, hI = -34, cI = 30 } } },
	Centinela = { golpe = { { hD = -34, cD = 104, m = 20, zD = 12, tY = -40, hI = 62, cI = 34 }, { hD = 90, cD = 2, m = -2, tY = 36, tX = -18, hI = 6, cI = 50 } } },
	Momia = { golpe = { { hD = 164, cD = 42, m = 12, zD = 10, tX = 14, hI = 84, cI = 8 }, { hD = 58, cD = 8, m = 8, tX = -32, tY = 18, hI = 30, cI = 20 } } },
	Esqueleto = { golpe = { { hD = 168, cD = 54, m = 10, zD = -8, hI = 150, cI = 62, zI = -24, tX = 20 }, { hD = 64, cD = 6, m = 4, zD = -14, hI = 58, cI = 12, zI = -28, tX = -38 } } },
	Espiritu = { orbes = { { hD = 124, cD = 18, m = -142, zD = 12, tX = 10, hI = 34, cI = 74 }, { hD = 80, cD = 4, m = -84, tX = -14, hI = 88, cI = 2, zI = 10 } } },
	Chacal = BACULO, Brujo = BACULO,
}

-- Una fiera se para como una mesa. `lejos`: qué tan adelante del centro tiene cada pata (las de atrás, negativo); `pisos`: a qué altura está el
-- suelo debajo de cada una. De cada par, una de adelante y una de atrás, manda el que la deja más alta a la mitad: así ninguna se hunde.
-- Regresa cuánto se inclina (hacia arriba, positivo) y a qué altura queda su centro.
local function mesa(lejos: { number }, pisos: { number }, minimo: number): (number, number)
	local cuesta, alta = 0, -math.huge
	for i = 1, 2 do
		for k = 3, 4 do
			local f, a = math.max(minimo, lejos[i]), math.max(minimo, -lejos[k])
			local medio = (pisos[i] * a + pisos[k] * f) / (f + a)
			if medio > alta then
				cuesta, alta = math.clamp(math.atan2(pisos[i] - pisos[k], f + a), -0.5, 0.5), medio
			end
		end
	end
	for i, x in lejos do
		alta = math.max(alta, pisos[i] - x * math.tan(cuesta))
	end
	return cuesta, alta
end
function Visuales.poseEnemigo(c: Cuerpo, ahora: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local meta = c.raiz.CFrame
	local antes = c.cf.Position
	c.cf = c.cf:Lerp(meta, 1 - math.exp(-12 * dt))
	local velocidad = Vector3.new(c.cf.Position.X - antes.X, 0, c.cf.Position.Z - antes.Z).Magnitude / math.max(dt, 0.001)
	local actor, jefe = c.actor, c.jefe
	if jefe then
		Marioneta.apuntar(jefe, function(clave) -- el servidor lo manda a saltos y ahí se suaviza
			local p = c.raiz:GetAttribute("Punto" .. clave)
			return if typeof(p) == "Vector3" then p else nil
		end, dt)
		local van = #partes
		local bien, por = pcall(Dibujo.aRitmo, jefe.ritmo, Marioneta.paso, jefe, c.cf, velocidad, dt, partes, cfs)
		if not bien then
			for i = #partes, van + 1, -1 do
				partes[i], cfs[i] = nil, nil
			end
			fallo(c, por)
			local viejo = c.modelo
			c.jefe = nil
			armar(c)
			viejo:Destroy()
		end
		return
	end
	if actor then
		local loma = Relieve.letra(c.cf.X, c.cf.Z) ~= nil -- en la selva el piso cambia: bajar un escalón no es ir volando
		local arriba = c.cf.Y - c.medio - (if loma then Relieve.piso(c.cf.X, c.cf.Z) else c.piso)
		local info, donde = Config.Enemigos[c.tipo], c.cf
		local patas = if info.salta and loma then Titere.patas(actor.t) else nil
		if patas then -- en cuatro patas: cada una en su escalón
			local base, mira, lado = c.cf.Y - c.medio, c.cf.LookVector, c.cf.RightVector
			local va, lejos = c.apoyo or { base, base, base, base }, { 0, 0, 0, 0 }
			c.apoyo = va
			for i, p in patas do
				local d = p - antes
				lejos[i] = d:Dot(mira)
				local en = c.cf.Position + mira * lejos[i] + lado * d:Dot(lado)
				local falta = (if arriba >= 2.4 then base else Relieve.piso(en.X, en.Z)) - va[i]
				va[i] += falta * (1 - math.exp((if falta > 0 then -30 else -12) * dt)) -- sube luego luego y baja con calma
			end
			local cuesta, alta = mesa(lejos, va, info.altura * 0.16)
			donde *= CFrame.new(0, alta - base - c.medio, 0) * CFrame.Angles(cuesta, 0, 0) * CFrame.new(0, c.medio, 0)
		end
		Actores.paso(actor, donde, if loma and arriba < 2.4 then 0 else math.max(0, arriba), velocidad, dt, partes, cfs)
		local estela = c.estela
		if estela then
			local corta = actor.reloj > actor.pega and actor.reloj < actor.hasta
			if corta ~= estela.Enabled then
				estela.Enabled = corta
			end
		end
		return
	end
	local s, e = c.escala, c.esqueleto
	c.paso += velocidad * dt * (0.55 / s)
	local balanceo = math.sin(c.paso) * math.clamp(velocidad / 8, 0, 1)
	local g = (ahora - c.gestoInicio) / c.gestoDur
	local activo = g >= 0 and g < 1.6 and c.gesto ~= ""
	local respira = math.sin(ahora * 1.8) * 0.04

	-- mezcla: quieto -> prepara -> suelta -> quieto
	local propios = PROPIOS[c.tipo]
	local gesto = (if propios then propios[c.gesto] else nil) or GESTOS[c.gesto]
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
	if e.flota then -- sin piernas: sube y baja, y se inclina al avanzar
		balanceo = 0
		base *= CFrame.new(0, (math.sin(ahora * 2.1 + c.turno) * 0.26 + 0.34) * s, 0) * CFrame.Angles(-math.clamp(velocidad / 14, 0, 1) * 0.22, 0, 0)
	else
		base *= CFrame.new(0, math.abs(balanceo) * 0.18 * s, 0) * CFrame.Angles(0, 0, balanceo * 0.05)
	end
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
		if c.simple and h.fino then
			continue
		end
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
type EnMano = { modelo: Model?, firma: string, version: number, satelites: { Modelos.Satelite }, tool: Instance?, id: string }
type Vestido = { firma: string, version: number, cuerpo: string, puesto: Modelos.Puesto }
local enMano: { [Model]: EnMano } = {}
local vestidos: { [Model]: { [string]: Vestido } } = {}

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
		Imagenes.poner(e, Dibujo.LLAMA)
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
	if viejo and viejo.firma == firma and viejo.version == Modelos.version and (viejo.modelo == nil or viejo.modelo.Parent == personaje) then
		viejo.tool, viejo.id = tool, id
		return
	end
	if viejo and viejo.modelo then
		viejo.modelo:Destroy()
	end
	local modelo, satelites, sarta = Modelos.enMano(mano, texto, despierta, parteDe(personaje, "LeftHand", "Left Arm"))
	if modelo then
		modelo.Parent = personaje
	end
	Cadena.toma(personaje, mano, sarta)
	enMano[personaje] = { modelo = modelo, firma = firma, version = Modelos.version, satelites = satelites, tool = tool, id = id }
	if viejo and viejo.firma == firma then
		return -- es la misma: sólo le llegó su modelo
	end
	local f = if familia then Habilidades.Familias[familia] else nil
	if familia then
		-- los dibujos de su segundo color, sólo si anda cerca; si no, cuando ataque por aquí (ver Ataques): así un servidor lleno no pesa más
		local cerca = j == yo or (mano.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < JEFE_LEJOS
		Poderes.preparar(familia, if cerca then despierta else 0)
	end
	local c1, c2 = Color3.new(1, 1, 1), Color3.new(1, 1, 1)
	if familia then
		c1, c2 = Habilidades.colores(familia, despierta)
	end
	aura(personaje, if f and despierta >= 2 then c1 else nil)
	Animaciones.guardia(personaje, familia, f ~= nil and f.tipo == "poder")
	if f and viejo then -- sacarla: destello y sonido
		Vfx.estrella(mano.Position, 2.6, c1, 0.22, 45)
		if f.tipo == "arma" then
			Dibujo.sonido("acero", mano.Position, 1.15, 0.7)
		else
			if modelo then
				formar(modelo, mano, 0.35)
			end
			Vfx.chispas(mano.Position, Vector3.yAxis, 6, 16, 180, c2, c1)
			Vfx.junta(mano.Position, 5, 6, c1, 0.25)
			Dibujo.sonido("magia", mano.Position, 1.6, 0.45)
		end
	end
end

-- El equipo tapa los accesorios del mismo lugar para que no se encimen; al quitarlo vuelven.
local function tapar(personaje: Model, puesto: string, si: boolean)
	for _, a in personaje:GetChildren() do
		if a:IsA("Accessory") and table.find(Modelos.TAPA[puesto], a.AccessoryType) then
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
	local cuerpo = Modelos.cuerpo(personaje)
	for _, puesto in Config.Puestos do
		local jefe = j:GetAttribute("Puesto_" .. puesto)
		local firma = if type(jefe) == "string" then jefe else ""
		local viejo = suyo[puesto]
		if viejo and (viejo.firma ~= firma or viejo.version ~= Modelos.version or viejo.cuerpo ~= cuerpo) then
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
					suyo[puesto] = { firma = firma, version = Modelos.version, cuerpo = cuerpo, puesto = nuevo }
				end
			end
			tapar(personaje, puesto, true) -- los accesorios pueden cargar después
		end
	end
end

-- La serpiente viva en los hombros de quien la tiene por poder, traiga lo que traiga en la mano.
local function revisarEstola(j: Player, personaje: Model)
	local poder = Botin.leer(tostring(j:GetAttribute("Poder")))
	local torso = if poder == "Serpiente" then parteDe(personaje, "UpperTorso", "Torso") else nil
	local capa = j:GetAttribute("Puesto_espalda")
	Estola.toma(personaje, torso, Config.despertar(j:GetAttribute("ReworkSerpiente")) >= 2, type(capa) == "string" and capa ~= "")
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
type Clavada = { base: BasePart, modelo: Model, version: number, lugar: CFrame, colores: { [BasePart]: Color3 } }
local clavadas: { [string]: Clavada } = {}
local AGARRE = 3.15 -- altura de la empuñadura sobre la piedra
local HUNDE: { [string]: number } = { Punos = 1.85, Tridente = -1.3 } -- las que no tienen hoja que clavar van más abajo; el tridente, más arriba: que se le vean las puntas
local ENCIENDE: { [string]: Color3 } = { Punos = Color3.fromRGB(255, 200, 104) } -- de qué color se encienden al jalarlas: una hoja delgada, de blanco; algo tan ancho, así, taparía todo
local function altura(id: unknown): number
	return AGARRE - (if type(id) == "string" then HUNDE[id] or 0 else 0)
end
local mias: { [string]: number }? = nil -- reliquias que ya tengo (llega del servidor)
local piedras: { BasePart } = {} -- se buscan una vez: el mapa no cambia
function Visuales.inventario(reliquias: { [string]: number })
	mias = reliquias
end
local function clavar(id: string, piedra: BasePart, rareza: number): Clavada
	local lugar = piedra.CFrame * CFrame.new(0, piedra.Size.Y / 2 + altura(id), 0) * gira(0, 90, 0) * gira(-90, 0, 0)
	local base = Dibujo.parte(Enum.PartType.Block, Vector3.one * 0.2, lugar, Color3.new(1, 1, 1), NEON, 1)
	local m = Modelos.reliquia(base, CFrame.new(), id, rareza, 0)
	m.Parent = base
	local colores = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			colores[p] = p.Color
		end
	end
	return { base = base, modelo = m, version = Modelos.version, lugar = lugar, colores = colores }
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
			local ida = info.guarda ~= nil and (mia or yo:GetAttribute("Despierta" .. id) == true) -- despertó y se fue a su guarida
			local c = clavadas[id]
			if c and (mia or ida or (c.version ~= Modelos.version and yo:GetAttribute("Jalando") == nil)) then
				c.base:Destroy()
				c.modelo:Destroy()
				clavadas[id] = nil :: any
				c = nil :: any
			end
			if not mia and not ida and not c then
				clavadas[id] = clavar(id, piedra, info.rareza)
			end
			local prompt = piedra:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = (ida or not mia) and yo:GetAttribute("Jalando") == nil
				prompt.ActionText = if not ida then "Sacar" elseif mia then "Retarla otra vez" else "Ir tras ella"
				prompt.ObjectText = if ida and info.guarda then Config.Enemigos[info.guarda].nombre else "¿Un arma olvidada?"
				prompt:SetAttribute("Icono", if ida and info.guarda then info.guarda else id)
				prompt:SetAttribute("Sombra", not ida)
			end
		end
	end
end
-- ¿Es de las anchas? La cámara la mira desde más lejos.
function Visuales.ancha(piedra: BasePart): boolean
	local id = piedra:GetAttribute("Escondida")
	return type(id) == "string" and HUNDE[id] ~= nil
end
-- `f` de 0 a 1: el arma tiembla, sube un poco y se va encendiendo.
function Visuales.jalarPiedra(id: string, f: number)
	local c = clavadas[id]
	if c then
		local t, claro = f * 0.09, ENCIENDE[id] or Color3.new(1, 1, 1)
		c.base.CFrame = CFrame.new(0, f * 0.7, 0) * c.lugar * CFrame.Angles(azar:NextNumber(-t, t), azar:NextNumber(-t, t), 0)
		for p, color in c.colores do
			p.Color = color:Lerp(claro, f)
			if f > (if ENCIENDE[id] then 0.8 else 0.55) then
				p.Material = NEON
				local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
				if piel then
					piel:Destroy() -- con su textura puesta no se pondría blanca
				end
			end
		end
	end
end
-- Dónde está la empuñadura (para la cámara y las chispas).
function Visuales.agarre(piedra: BasePart): Vector3
	return piedra.Position + Vector3.new(0, piedra.Size.Y / 2 + math.min(AGARRE, altura(piedra:GetAttribute("Escondida"))), 0) -- la que sobresale más se agarra a la misma altura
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
-- La despega de su piedra, otra vez con sus colores, para que la mueva una escena. Quien la pide la destruye.
function Visuales.soltarPiedra(id: string, piedra: BasePart): BasePart
	Visuales.quitarPiedra(id)
	return clavar(id, piedra, Config.Escondidas[id].rareza).base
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
-- Y aunque él no te tape, una pieza suya sí puede: la que pasa pegada a la cámara (una espada o un puño que vuela) se quita entera, y la
-- que se te pone enfrente (su escudo, una pata) se aclara. De un jefe medio transparente tampoco se dibujan sus luces: son la tercera parte de
-- sus piezas, y encimadas unas con otras ensuciaban la pantalla y le pesaban al celular.
local PEGADA = 10
local MIEMBRO = Vector3.one * 0.4
-- Un enemigo chico te rodea y se te mete por la espalda, junto a la cámara: ahí su pecho solo llenaba la pantalla. Se quita entero mientras
-- esté pegado a ella; y su arma, por su cuenta, que le alcanza la cámara desde más lejos.
local CHICO, ARMA, FILO = 14, 2, 4 -- desde dónde se le mira, de qué medio largo ya es su arma y a cuánto de su filo se empieza a quitar
local function cruza(l: Vector3, va: Vector3, m: Vector3): boolean -- todo visto desde la pieza: el ojo, lo que falta hasta ti y su medio tamaño
	local a, b = (-m - l) / va, (m - l) / va
	local entra = math.max(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
	return entra < 0.97 and entra <= math.min(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) and entra > 0
end
local function aclarar(c: Cuerpo, si: boolean, dt: number, ojo: Vector3, toca: boolean, tu: Vector3?)
	local meta = if si then 0.8 else 0
	local junto = false
	if c.jefe then
		if c.claro == meta and not toca then
			return
		end
	else
		local info, centro = Config.Enemigos[c.tipo], c.cf.Position
		junto = (centro - ojo).Magnitude < CHICO
		if junto then
			meta = math.max(meta, Dibujo.pegado(ojo, centro, info.radio * 0.8, info.altura / 2, 7))
		end
		if c.claro == meta and c.mas == meta and not (toca and junto) then
			return
		end
	end
	local va0 = c.claro
	c.claro += (meta - c.claro) * (1 - math.exp(-14 * dt))
	if math.abs(meta - c.claro) < 0.02 or meta > 0.9 and meta - va0 > 0.5 then
		c.claro = meta
	end
	local mas = c.claro
	local va = if tu and (tu - ojo).Magnitude > 2 then tu + Vector3.new(0.01, 1, 0.01) - ojo else nil
	local pegada = Dibujo.cerca(PEGADA) -- (con la cámara junto a tu cabeza, menos: lo que tienes enfrente se tiene que ver)
	for _, h in c.huesos do
		local p, claro = h.p, c.claro
		if c.jefe then
			local m, l = p.Size / 2, p.CFrame:PointToObjectSpace(ojo)
			local separa = math.max(math.abs(l.X) - m.X, math.abs(l.Y) - m.Y, math.abs(l.Z) - m.Z)
			claro = math.max(claro, math.clamp((pegada - separa) / (pegada * 0.6), 0, 1))
			local era = h.cruza or 0
			local f = if va and claro < 0.8 and cruza(l, p.CFrame:VectorToObjectSpace(va), m + MIEMBRO) then 0.8 else 0
			f = if math.abs(f - era) < 0.05 then f else era + (f - era) * 0.45 -- (se mira uno de cada tres cuadros)
			h.cruza = f
			claro = if h.luz and c.claro > 0.4 then 1 else math.max(claro, f)
		elseif junto then
			local m = p.Size / 2
			if math.max(m.X, m.Y, m.Z) > ARMA then
				local l = p.CFrame:PointToObjectSpace(ojo)
				local separa = math.max(math.abs(l.X) - m.X, math.abs(l.Y) - m.Y, math.abs(l.Z) - m.Z)
				local filo = Dibujo.cerca(FILO)
				claro = math.max(claro, math.clamp((filo - separa) / (filo - 1), 0, 1))
			end
		end
		mas = math.max(mas, claro)
		if p.LocalTransparencyModifier ~= claro then
			p.LocalTransparencyModifier = claro
		end
	end
	c.mas = mas
end
-- Lo que lo pinta de un color (el blanco de un golpe, lo oscuro de cuando se cubre, el dorado) Roblox lo dibuja entero aunque él esté casi
-- transparente: con el jefe entre la cámara y tú, cada golpe tuyo llenaba la pantalla de blanco. Cuánto de ese color queda, de 0 a 1.
local function lleno(c: Cuerpo): number
	return math.clamp(1 - c.mas * 3, 0, 1)
end

-- Cuando se cubre y no le entra nada (Alba con el ojo cerrado) se queda a oscuras: se nota de lejos que no hay que pegarle.
local SOMBRA, ACERO = Color3.fromRGB(26, 18, 44), Color3.fromRGB(150, 160, 205)
local function velo(c: Cuerpo, dt: number)
	local si = c.jefe ~= nil and c.raiz:GetAttribute("Cerrado") == true
	if si and c.jefe then -- su guion puede pedir que en cierta acción no se le tape
		local sin, g = c.jefe.guion.sinVelo, c.jefe.gesto
		si = not (sin and g and sin[g.nombre])
	end
	local v = c.velo
	if si and not v then
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor = SOMBRA, ACERO
		h.FillTransparency, h.OutlineTransparency = 1, 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = c.modelo
		v = { h = h, f = 0 }
		c.velo = v
	end
	if v then
		v.f = math.clamp(v.f + (if si then dt / 0.25 else -dt / 0.12), 0, 1)
		local f = math.floor(v.f * 4 + 0.5) / 4 -- a saltos, como todo lo de cuadritos
		v.h.FillTransparency, v.h.OutlineTransparency = 1 - f * 0.6 * lleno(c), 1 - f * 0.9
		v.h.Enabled = c.brillo == nil
		if v.f <= 0 and not si then
			v.h:Destroy()
			c.velo = nil
		end
	end
end

-- Un jefe llena media pantalla: si cada golpe lo pintara de blanco sería un parpadeo, y más de tres por segundo le hacen daño a quien es
-- sensible a la luz. Se pinta cada `CADA_BLANCO` segundos; los golpes de en medio sólo le encienden la orilla.
local CADA_BLANCO = 0.6

-- Con la guardia abierta (se cansó, se atoró…) le late un contorno dorado: es el momento de pegarle. Late la orilla; el cuerpo, no.
local DORADO = Color3.fromRGB(255, 214, 74)
local function guardia(c: Cuerpo, ahora: number, dt: number)
	local si = c.jefe ~= nil and c.raiz:GetAttribute("Abierto") == true
	local a = c.abierto
	if si and not a then
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor = DORADO, DORADO
		h.FillTransparency, h.OutlineTransparency = 0.85, 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = c.modelo
		c.abierto = { h = h, chispa = 0 }
	elseif a and not si then
		a.h:Destroy()
		c.abierto = nil
	elseif a then
		local paso = math.floor(ahora * 6) % 3 -- a saltos, como todo lo de cuadritos
		a.h.FillTransparency, a.h.OutlineTransparency = 1 - 0.2 * lleno(c), paso * 0.3
		a.h.Enabled = c.brillo == nil -- el blanco del golpe manda
		a.chispa += dt
		if a.chispa > 0.09 then
			a.chispa = 0
			local info = Config.Enemigos[c.tipo]
			local lado = azar:NextNumber(0, math.pi * 2)
			local p = c.cf.Position + V(math.cos(lado) * info.radio, azar:NextNumber(-0.4, 0.3) * info.altura, math.sin(lado) * info.radio)
			Pixel.cubos(p, 1, Pixel.ORO, 5, 0.7, 0.8, { cae = -12, sube = 1.5 })
		end
	end
end

-- A cada jefe le da de frente una luz suya, siempre entre él y tu cámara: en varias salas tiene los mismos tonos que los muros y se
-- perdía en ellos. Alcanza para él y no para lo que tiene detrás. Cubierto casi no se le prende.
local FRENTE, CALIDA = 11, Color3.fromRGB(255, 236, 212)
local function alumbrar(c: Cuerpo, ojo: Vector3)
	local info = Config.Enemigos[c.tipo]
	local f = c.farol
	if not f then
		local a, l = Instance.new("Attachment"), Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = CALIDA, math.min(info.altura + 10, 48), 0, false
		l.Parent = a
		a.Parent = c.raiz
		f = { a = a, l = l }
		c.farol = f
	end
	if f then
		local va = V(ojo.X - c.cf.X, 0, ojo.Z - c.cf.Z)
		local p = c.cf.Position + (if va.Magnitude > 1 then va.Unit else Vector3.zAxis) * (info.radio + FRENTE) + V(0, info.altura * 0.12, 0)
		local suyo = c.raiz.CFrame:PointToObjectSpace(p)
		if (suyo - f.a.Position).Magnitude > 1.5 then -- moverla cuesta: sólo cuando se nota
			f.a.Position = suyo
		end
		local cuanto = if c.raiz:GetAttribute("Cerrado") == true then 0.3 else 2
		if f.l.Brightness ~= cuanto then
			f.l.Brightness = cuanto
		end
	end
end

-- Lo que cada quien lleva puesto. Hay cuerpos muy raros: a quien falle tres veces seguidas se le deja como está, y los demás se visten igual.
local tropiezos: { [Model]: number } = {}
local function vestir(j: Player, personaje: Model)
	local van = tropiezos[personaje] or 0
	if van >= 3 then
		return
	end
	local bien = true
	for _, f in { revisarMano, revisarEquipo, revisarEstola, revisarJalon } do
		bien = Firme.hacer(f, j, personaje) and bien
	end
	if not bien then
		tropiezos[personaje] = van + 1
	elseif van > 0 then
		tropiezos[personaje] = nil
	end
end

function Visuales.iniciar()
	local carpeta = workspace:WaitForChild("Enemigos")
	carpeta.ChildAdded:Connect(agregarEnemigo)
	for _, r in carpeta:GetChildren() do
		agregarEnemigo(r)
	end
	yo:GetAttributeChangedSignal("Nivel"):Connect(function()
		for _, c in cuerpos do
			if c.letra then
				tonoDeNivel(c.letra, Config.Enemigos[c.tipo])
			end
		end
	end)
	carpeta.ChildRemoved:Connect(function(r) -- se fue sin caer (el jefe se retira)
		local c = cuerpos[r]
		if c then
			cuerpos[r] = nil
			c.modelo:Destroy()
		end
	end)

	for _, nombre in { "Armas", "Armas2", "Armas3", "Armas4", "Armas5", "Armas6", "Equipo" } do
		task.spawn(function()
			local kit = Paisaje.recibir(nombre)
			if kit then
				Modelos.alistar(kit)
			end
		end)
	end
	task.spawn(function()
		local traidos = ReplicatedStorage:WaitForChild("Cuerpos")
		traidos.ChildAdded:Connect(estrenar)
		for _, m in traidos:GetChildren() do
			task.spawn(estrenar, m)
		end
	end)

	local blanco = Color3.new(1, 1, 1)
	local cuadro = 0
	local estampas: { [string]: string }? = nil -- los dibujos del jefe que esté cerca
	local function dibujar(c: Cuerpo, dt: number, ahora: number, ojo: Vector3, tu: Vector3?, partes: { BasePart }, cfs: { CFrame })
		local lejos = (c.raiz.Position - ojo).Magnitude
		if lejos ~= lejos then
			return -- cámara en una posición imposible
		end
		c.atrasado += dt
		if (lejos > (if c.barra then LEJOS else JEFE_LEJOS) + (if c.oculto then 0 else 15)) ~= c.oculto then
			c.oculto = not c.oculto
			c.modelo.Parent = if c.oculto then nil else efectos()
		end
		if c.oculto then
			return
		end
		if c.barra and (lejos > MEDIO + (if c.simple then 0 else 8)) ~= c.simple then
			c.simple = not c.simple
			if c.detalles then
				c.detalles.Parent = if c.simple then nil else c.modelo
			end
		end
		if c.actor then
			c.actor.t.mira = if tu and lejos < 60 then tu else nil -- voltea a verte
			if not c.pidio and tu and lejos < 130 then -- el dibujo de su golpe, listo antes de que pegue
				c.pidio = true
				Vfx.pide({ dibujos = { "EstChicos" .. (Config.Enemigos[c.tipo].golpe or "Estalla") } })
			end
		elseif c.jefe then
			c.jefe.vista = if tu and lejos < 130 then tu else nil
			estampas = if c.jefe.vista then c.jefe.guion.estampas else estampas
			if not c.pidio and tu then -- alguien se acerca: que sus efectos estén listos para cuando empiece la pelea
				c.pidio = true
				Vfx.pide(Pixel.usa)
				Vfx.pide(c.jefe.guion.usa or {})
				Pixel.pideEstampas(c.jefe.guion.estampas)
			end
		end
		if (cuadro + c.turno) % (if c.simple then 3 elseif lejos > 150 then 4 else 1) == 0 then -- lo que casi no se ve se mueve a saltos
			Visuales.poseEnemigo(c, ahora, c.atrasado, partes, cfs)
			c.atrasado = 0
			aclarar(c, tu ~= nil and teTapa(c, ojo, tu), dt, ojo, cuadro % 3 == 0, tu)
		end
		if c.jefe then
			guardia(c, ahora, dt)
			velo(c, dt)
			alumbrar(c, ojo)
		end
		if c.destello > 0 then
			local encendido = ahora < c.destello
			if c.actor or c.jefe then -- lleva dibujo encima: el blanco va por fuera, con borde negro
				if encendido and not c.brillo then
					local b = Instance.new("Highlight")
					local queda = lleno(c)
					if c.jefe then
						if ahora < c.entero then
							queda = 0
						else
							queda *= 0.7
							c.entero = ahora + CADA_BLANCO
						end
					end
					b.FillColor, b.OutlineColor = blanco, if queda < 0.35 then blanco else Color3.new(0, 0, 0)
					b.FillTransparency = 1 - 0.9 * queda
					b.DepthMode = Enum.HighlightDepthMode.Occluded
					b.Parent = c.modelo
					c.brillo = b
				elseif not encendido and c.brillo then
					c.brillo:Destroy()
					c.brillo = nil
				end
			end
			for _, h in if c.actor or c.jefe then {} else c.huesos do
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
	local function paso(dt: number)
		cuadro += 1
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local ojo, ahora = cam.CFrame.Position, os.clock()
		local miRaiz = yo.Character and yo.Character:FindFirstChild("HumanoidRootPart")
		local tu = if miRaiz and miRaiz:IsA("BasePart") and miRaiz.Position.X == miRaiz.Position.X then miRaiz.Position else nil -- (NaN: no estás en ningún lado)
		local partes: { BasePart }, cfs: { CFrame } = {}, {}
		if cuadro % 15 == 0 then
			nombrar(tu or ojo, cam)
		end
		estampas = nil
		for _, c in cuerpos do
			local n, desde = #partes, os.clock()
			if not Firme.hacer(dibujar, c, dt, ahora, ojo, tu, partes, cfs) then -- uno que falla no congela a los demás
				Firme.recortar(n, partes, cfs)
			end
			if c.jefe then
				Gasto.anota("(jefe)", desde)
			end
		end
		Pixel.viste(estampas)
		if #partes > 0 then
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		for _, j in Players:GetPlayers() do -- en cuanto alguien saca otra cosa de la barra, se ve
			local personaje = j.Character
			local x = if personaje then enMano[personaje] else nil
			if personaje and x then
				local tool = personaje:FindFirstChildOfClass("Tool")
				if x.tool ~= tool or (tool and x.id ~= tool:GetAttribute("Id")) then -- la misma casilla puede pasar a ser otra arma
					vestir(j, personaje)
				end
			end
		end
		for _, x in enMano do -- cristales de los reworks girando
			for _, q in x.satelites do
				local ang = ahora * 2.4 + q.fase
				if q.base then
					q.w.C0 = q.centro * CFrame.new(0, math.sin(ang) * 0.09, 0) * CFrame.Angles(0, ang * 0.5, 0) * q.base
					continue
				end
				q.w.C0 = q.centro * CFrame.Angles(0.4, ang, 0) * CFrame.new(0, math.sin(ang * 1.7) * 0.25, -q.radio) * CFrame.Angles(ang, ang, 0)
			end
		end
		Cadena.paso(dt, ahora, ojo)
		Estola.paso(dt, ahora, ojo)
		for personaje, suyo in vestidos do -- la tela de las capas
			local v = suyo.espalda
			local capa = v and v.puesto.capa
			local raiz = personaje:FindFirstChild("HumanoidRootPart")
			if capa and raiz and raiz:IsA("BasePart") and (raiz.Position - ojo).Magnitude < 120 then
				local vel = raiz.AssemblyLinearVelocity
				Modelos.mecer(capa, ahora, math.clamp(Vector3.new(vel.X, vel.Y * 0.4, vel.Z).Magnitude / 45, 0, 1))
			end
		end
	end
	RunService.PreRender:Connect(Gasto.de("figuras", paso)) -- (el jefe va adentro de esta cuenta)

	Firme.cada(0.2, function()
		for _, j in Players:GetPlayers() do
			local personaje = j.Character
			if personaje and personaje.Parent then
				vestir(j, personaje)
			end
		end
		for _, tabla in { enMano, vestidos, jalando, tropiezos } :: { { [Model]: any } } do
			for personaje in tabla do
				if not personaje.Parent then
					tabla[personaje] = nil
				end
			end
		end
		Cadena.limpia()
		Estola.limpia()
		revisarPiedras()
	end)
end

return Visuales
