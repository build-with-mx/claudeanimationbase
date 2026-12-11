--!strict
-- Enemigos de la Sala. Se mueven desde el servidor (piezas ancladas), pegados al suelo con un rayo.
--   Hormiga obrera: lenta, muerde. Siempre puedes huir.
--   Ácaro saltarín: se agacha (❗) y salta hacia donde estabas. Esquiva y pégale al aterrizar.
--   Pececillo de plata: rápido; te roba un material y huye. Corre para alcanzarlo.
-- Ninguno entra al campamento. El jefe (Jefe.luau) usa esta misma base.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Jugadores = require(script.Parent.Jugadores)
local Recoger = require(script.Parent.Recoger)
local Mapa = require(script.Parent.Mapa)

local Enemigos = {}

export type Enemigo = {
	tipo: string,
	cfg: Config.InfoEnemigo,
	modelo: Model,
	raiz: BasePart,
	barra: Frame?,
	alto: number, -- altura del centro del modelo sobre el suelo
	casa: Vector3,
	pos: Vector3, -- punto del suelo bajo el enemigo
	mira: Vector3, -- dirección horizontal a la que mira
	vida: number,
	vidaMax: number,
	radio: number,
	objetivo: Player?,
	paseo: Vector3?,
	esperarHasta: number,
	ultimoGolpe: number,
	empuje: Vector3,
	atacantes: { [Player]: boolean },
	tutorialDe: Player?,
	vivo: boolean,
	reaparece: boolean,
	estado: string,
	estadoHasta: number,
	saltoDesde: Vector3,
	saltoHasta: Vector3,
	robado: string?,
	-- para el jefe y sus esbirros
	zona: ((Vector3) -> boolean)?, -- si existe, sólo persigue a jugadores dentro
	multiplicador: ((Enemigo) -> number)?, -- cuánto daño recibe (0 = rebota)
	actualizarPropio: ((Enemigo, number, number) -> ())?,
	alDanar: ((Enemigo, Player) -> ())?,
	alMorir: ((Enemigo) -> ())?,
}

local carpeta = Instance.new("Folder")
carpeta.Name = "Enemigos"
carpeta.Parent = workspace
Enemigos.carpeta = carpeta

local lista: { Enemigo } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

-- ===================== Modelos =====================
export type Pieza = { p: Part, off: CFrame }

local function pieza(m: Model, nombre: string, tamano: Vector3, color: Color3, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tamano
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	if forma then
		p.Shape = forma
	end
	p.Parent = m
	return p
end
Enemigos.pieza = pieza

-- Crea el modelo con una raíz invisible y coloca las piezas respecto a ella (el frente es -Z).
function Enemigos.armarModelo(nombre: string, tamanoRaiz: Vector3, piezas: (Model) -> { Pieza }): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = nombre
	local raiz = pieza(m, "Raiz", tamanoRaiz, Color3.new(), nil)
	raiz.Transparency = 1
	m.PrimaryPart = raiz
	for _, info in piezas(m) do
		info.p.CFrame = raiz.CFrame * info.off
	end
	return m, raiz
end

local function barraDeVida(raiz: BasePart, alto: number): Frame
	local gui = Instance.new("BillboardGui")
	gui.Name = "BarraVida"
	gui.Size = UDim2.fromOffset(60, 8)
	gui.StudsOffset = Vector3.new(0, alto, 0)
	gui.MaxDistance = 80
	gui.Parent = raiz
	local fondo = Instance.new("Frame")
	fondo.Size = UDim2.fromScale(1, 1)
	fondo.BackgroundColor3 = Color3.fromRGB(40, 20, 20)
	fondo.BorderSizePixel = 0
	fondo.Parent = gui
	local barra = Instance.new("Frame")
	barra.Size = UDim2.fromScale(1, 1)
	barra.BackgroundColor3 = Color3.fromRGB(230, 70, 60)
	barra.BorderSizePixel = 0
	barra.Parent = fondo
	return barra
end

local function patas(m: Model, color: Color3, n: number, largo: number, ancho: number): { Pieza }
	local salida: { Pieza } = {}
	for _, lado in { -1, 1 } do
		for i = 1, n do
			local z = (i - (n + 1) / 2) * 0.9
			local pata = pieza(m, "Pata", Vector3.new(largo, 0.3, 0.3), color, nil)
			table.insert(salida, { p = pata, off = CFrame.new(lado * ancho, -0.5, z) * CFrame.Angles(0, 0, lado * math.rad(-25)) })
		end
	end
	return salida
end

local function modeloHormiga(nombre: string): (Model, BasePart)
	local cafe = Color3.fromRGB(70, 40, 30)
	return Enemigos.armarModelo(nombre, Vector3.new(3, 3, 8), function(m)
		local piezas: { Pieza } = {
			{ p = pieza(m, "Abdomen", Vector3.new(4.2, 4.2, 4.2), cafe, Enum.PartType.Ball), off = CFrame.new(0, 0.6, 2.4) },
			{ p = pieza(m, "Torax", Vector3.new(2.6, 2.6, 2.6), cafe, Enum.PartType.Ball), off = CFrame.new(0, 0.3, -0.3) },
			{ p = pieza(m, "Cabeza", Vector3.new(2.8, 2.8, 2.8), cafe, Enum.PartType.Ball), off = CFrame.new(0, 0.6, -2.6) },
		}
		for _, lado in { -1, 1 } do
			table.insert(piezas, { p = pieza(m, "Ojo", Vector3.new(0.6, 0.6, 0.6), Color3.new(1, 1, 1), Enum.PartType.Ball), off = CFrame.new(lado * 0.9, 1.2, -3.6) })
		end
		for _, p in patas(m, cafe, 3, 3.2, 1.8) do
			table.insert(piezas, p)
		end
		return piezas
	end)
end

local function modeloAcaro(nombre: string): (Model, BasePart)
	local piel = Color3.fromRGB(225, 200, 160)
	return Enemigos.armarModelo(nombre, Vector3.new(3, 3, 3), function(m)
		local piezas: { Pieza } = {
			{ p = pieza(m, "Cuerpo", Vector3.new(3.4, 3.4, 3.4), piel, Enum.PartType.Ball), off = CFrame.new(0, 0.4, 0) },
			{ p = pieza(m, "Boca", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(150, 90, 70), Enum.PartType.Ball), off = CFrame.new(0, 0.2, -1.7) },
		}
		for _, lado in { -1, 1 } do
			table.insert(piezas, { p = pieza(m, "Ojo", Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(30, 20, 20), Enum.PartType.Ball), off = CFrame.new(lado * 0.6, 1.2, -1.4) })
		end
		for _, p in patas(m, piel, 4, 2.4, 1.4) do
			table.insert(piezas, p)
		end
		return piezas
	end)
end

local function modeloPececillo(nombre: string): (Model, BasePart)
	local plata = Color3.fromRGB(190, 200, 210)
	return Enemigos.armarModelo(nombre, Vector3.new(2.5, 1.5, 7), function(m)
		local piezas: { Pieza } = {
			{ p = pieza(m, "Cabeza", Vector3.new(2.2, 1.2, 2.2), plata, nil), off = CFrame.new(0, 0, -2.4) },
			{ p = pieza(m, "Cuerpo", Vector3.new(1.9, 1.0, 2.6), plata, nil), off = CFrame.new(0, 0, 0) },
			{ p = pieza(m, "Cola", Vector3.new(1.2, 0.8, 2.2), plata, nil), off = CFrame.new(0, 0, 2.3) },
		}
		for _, lado in { -1, 1 } do
			table.insert(piezas, { p = pieza(m, "Antena", Vector3.new(0.15, 0.15, 3), plata, nil), off = CFrame.new(lado * 0.6, 0.3, -4.5) * CFrame.Angles(0, lado * math.rad(20), 0) })
			table.insert(piezas, { p = pieza(m, "Cerda", Vector3.new(0.15, 0.15, 2.4), plata, nil), off = CFrame.new(lado * 0.4, 0, 4.4) * CFrame.Angles(0, lado * math.rad(-20), 0) })
		end
		for _, p in patas(m, plata, 3, 1.8, 1.0) do
			table.insert(piezas, p)
		end
		for _, info in piezas do
			info.p.Material = Enum.Material.Metal
		end
		return piezas
	end)
end

-- Cartel flotante sobre un enemigo ("❗" antes de atacar, "💫" mareado, icono de lo robado).
function Enemigos.cartel(e: Enemigo, texto: string?)
	local viejo = e.raiz:FindFirstChild("Cartel")
	if viejo then
		viejo:Destroy()
	end
	if not texto then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cartel"
	gui.Size = UDim2.fromOffset(70, 40)
	gui.StudsOffset = Vector3.new(0, e.alto + e.radio + 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Parent = e.raiz
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 230, 90)
	t.TextStrokeTransparency = 0.2
	t.Parent = gui
end

-- ===================== Base común =====================
function Enemigos.nuevo(tipo: string, cfg: Config.InfoEnemigo, modelo: Model, raiz: BasePart, alto: number, casa: Vector3): Enemigo
	local e: Enemigo = {
		tipo = tipo,
		cfg = cfg,
		modelo = modelo,
		raiz = raiz,
		barra = nil,
		alto = alto,
		casa = casa,
		pos = casa,
		mira = Vector3.new(0, 0, 1),
		vida = cfg.Vida,
		vidaMax = cfg.Vida,
		radio = cfg.Radio,
		objetivo = nil,
		paseo = nil,
		esperarHasta = 0,
		ultimoGolpe = 0,
		empuje = Vector3.zero,
		atacantes = {},
		tutorialDe = nil,
		vivo = true,
		reaparece = true,
		estado = "anda",
		estadoHasta = 0,
		saltoDesde = casa,
		saltoHasta = casa,
		robado = nil,
		zona = nil,
		multiplicador = nil,
		actualizarPropio = nil,
		alDanar = nil,
		alMorir = nil,
	}
	Enemigos.colocar(e, nil)
	modelo.Parent = carpeta
	table.insert(lista, e)
	return e
end

function Enemigos.colocar(e: Enemigo, extra: CFrame?)
	local centro = e.pos + Vector3.new(0, e.alto, 0)
	local cf = CFrame.lookAt(centro, centro + e.mira)
	e.modelo:PivotTo(if extra then cf * extra else cf)
end

export type Opciones = { tutorialDe: Player?, reaparece: boolean?, zona: ((Vector3) -> boolean)? }

function Enemigos.crear(tipo: string, casa: Vector3, opciones: Opciones?): Enemigo?
	local cfg = Config.Enemigos[tipo]
	if not cfg then
		return nil
	end
	local tutorialDe = if opciones then opciones.tutorialDe else nil
	local nombre = if tutorialDe then "HormigaInicial_" .. tutorialDe.UserId else tipo
	local modelo, raiz, alto
	if tipo == "Acaro" then
		modelo, raiz = modeloAcaro(nombre)
		alto = 1.8
	elseif tipo == "Pececillo" then
		modelo, raiz = modeloPececillo(nombre)
		alto = 1.1
	else
		modelo, raiz = modeloHormiga(nombre)
		alto = 1.5
	end
	local e = Enemigos.nuevo(tipo, cfg, modelo, raiz, alto, casa)
	e.barra = barraDeVida(raiz, alto + 2.5)
	if opciones then
		e.tutorialDe = tutorialDe
		e.objetivo = tutorialDe
		if opciones.reaparece == false then
			e.reaparece = false
		end
		e.zona = opciones.zona
	end
	return e
end

function Enemigos.vivos(): { Enemigo }
	return lista
end

local function sueloEn(x: number, yRef: number, z: number): number?
	local golpe = workspace:Raycast(Vector3.new(x, yRef + 6, z), Vector3.new(0, -30, 0), params)
	return if golpe then golpe.Position.Y else nil
end
Enemigos.sueloEn = sueloEn

local function personajeVivo(j: Player): (BasePart?, Humanoid?)
	local c = j.Character
	if not c then
		return nil, nil
	end
	local h = c:FindFirstChildOfClass("Humanoid")
	local r = c:FindFirstChild("HumanoidRootPart")
	if h and h.Health > 0 and r and r:IsA("BasePart") then
		return r, h
	end
	return nil, nil
end
Enemigos.personajeVivo = personajeVivo

local function quitar(e: Enemigo)
	e.vivo = false
	local i = table.find(lista, e)
	if i then
		table.remove(lista, i)
	end
	e.modelo:Destroy()
end
Enemigos.quitar = quitar

local function morir(e: Enemigo)
	quitar(e)
	local pos = e.pos
	local exp = (Config.Exp :: { [string]: number })[e.tipo] or 0
	for j in e.atacantes do
		if j.Parent then
			Jugadores.darExp(j, exp)
		end
	end
	local robado = e.robado
	if robado then
		Recoger.soltar(robado, pos + Vector3.new(2, 0, 0), nil, nil)
	end
	local cb = e.alMorir
	if cb then
		cb(e)
	end
	local duenio = e.tutorialDe
	if duenio then
		Recoger.soltarMigaja(pos, duenio, "MigajaInicial_" .. duenio.UserId)
		Jugadores.completarMision(duenio, "hormiga")
		return
	end
	if math.random() < e.cfg.ProbMigaja then
		Recoger.soltarMigaja(pos, nil, nil)
	end
	if e.reaparece then
		local tipo, casa = e.tipo, e.casa
		task.delay(e.cfg.Reaparece, function()
			Enemigos.crear(tipo, casa, nil)
		end)
	end
end

-- Daño desde un jugador.
function Enemigos.danar(e: Enemigo, atacante: Player, dano: number, empuje: Vector3)
	if not e.vivo then
		return
	end
	local mult = if e.multiplicador then e.multiplicador(e) else 1
	local final = math.floor(dano * mult + 0.5)
	Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, e.alto + 1, 0), if final <= 0 then "¡Rebota!" else tostring(final))
	if final <= 0 then
		return
	end
	e.vida -= final
	e.atacantes[atacante] = true
	if not e.actualizarPropio then
		e.empuje = empuje
		if not e.zona or e.zona(e.pos) then
			e.objetivo = atacante
		end
	end
	local barra = e.barra
	if barra then
		barra.Size = UDim2.fromScale(math.max(e.vida, 0) / e.vidaMax, 1)
	end
	-- destello blanco breve
	local luz = Instance.new("Highlight")
	luz.FillColor = Color3.new(1, 1, 1)
	luz.FillTransparency = 0.2
	luz.OutlineTransparency = 1
	luz.Parent = e.modelo
	task.delay(0.12, function()
		luz:Destroy()
	end)
	local cb = e.alDanar
	if cb then
		cb(e, atacante)
	end
	if e.vida <= 0 then
		morir(e)
	end
end

-- Hormiga personal del tutorial, sale de entre las pelusas cerca del jugador.
function Enemigos.hormigaTutorial(jugador: Player)
	local nombre = "HormigaInicial_" .. jugador.UserId
	for _, e in lista do
		if e.modelo.Name == nombre then
			return
		end
	end
	local r = personajeVivo(jugador)
	local base = if r then r.Position else Vector3.new(0, 0, -320)
	local casa = Vector3.new(math.clamp(base.X + 20, -120, 120), 0.3, math.clamp(base.Z + 25, -380, -262))
	local e = Enemigos.crear("Hormiga", casa, { tutorialDe = jugador, reaparece = false })
	if e then
		e.vida, e.vidaMax = 30, 30
	end
end

-- ===================== Comportamiento =====================
local function puedePerseguir(e: Enemigo, r: BasePart): boolean
	if Config.enZonaSegura(r.Position) then
		return false
	end
	local zona = e.zona
	if zona then
		return zona(r.Position)
	end
	return (r.Position - e.casa).Magnitude <= e.cfg.RadioCorrea
end

-- Revisa el objetivo actual y busca otro si hace falta. Devuelve su HumanoidRootPart.
local function elegirObjetivo(e: Enemigo, filtro: ((Player) -> boolean)?): BasePart?
	local tutorial = e.tutorialDe
	if tutorial then
		return (personajeVivo(tutorial))
	end
	local objetivo = e.objetivo
	if objetivo then
		local r = personajeVivo(objetivo)
		if r and puedePerseguir(e, r) then
			return r
		end
		e.objetivo = nil
	end
	local mejor, mejorRaiz, mejorDist = nil :: Player?, nil :: BasePart?, e.cfg.RadioAlerta
	for _, j in Players:GetPlayers() do
		local r = personajeVivo(j)
		if r and puedePerseguir(e, r) and (not filtro or filtro(j)) then
			local d = (r.Position - e.pos).Magnitude
			if d < mejorDist then
				mejor, mejorRaiz, mejorDist = j, r, d
			end
		end
	end
	e.objetivo = mejor
	return mejorRaiz
end

-- Paso hacia un destino, pegado al suelo y sin entrar al campamento.
function Enemigos.mover(e: Enemigo, destino: Vector3?, velocidad: number, dt: number)
	local mover = e.empuje * dt
	e.empuje *= math.max(0, 1 - 8 * dt)
	if destino then
		local plano = Vector3.new(destino.X - e.pos.X, 0, destino.Z - e.pos.Z)
		if plano.Magnitude > 0.1 then
			e.mira = plano.Unit
			mover += e.mira * math.min(velocidad * dt, plano.Magnitude)
		end
	end
	local nueva = e.pos + Vector3.new(mover.X, 0, mover.Z)
	if not e.tutorialDe and Config.enZonaSegura(nueva) then
		nueva = e.pos -- no entra al campamento
		e.paseo = nil
	end
	local y = sueloEn(nueva.X, e.pos.Y, nueva.Z)
	if y and y - e.pos.Y < 3 then
		e.pos = Vector3.new(nueva.X, y, nueva.Z)
	elseif not y then
		e.pos = Vector3.new(e.pos.X, e.pos.Y - 30 * dt, e.pos.Z) -- cae
		if e.pos.Y < -50 then
			quitar(e)
			return
		end
	end
	Enemigos.colocar(e, nil)
end

-- Pasear cerca de casa. Devuelve el destino o nil si está esperando.
local function pasear(e: Enemigo, ahora: number): Vector3?
	if ahora < e.esperarHasta then
		return nil
	end
	local paseo = e.paseo
	if not paseo or Vector3.new(paseo.X - e.pos.X, 0, paseo.Z - e.pos.Z).Magnitude < 2 then
		local a = math.random() * math.pi * 2
		local d = math.random() * 30
		e.paseo = e.casa + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		e.esperarHasta = ahora + math.random() * 2
		return nil
	end
	return paseo
end

local function distanciaPlana(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function hormiga(e: Enemigo, dt: number, ahora: number)
	local r = elegirObjetivo(e, nil)
	local destino: Vector3? = nil
	if r then
		destino = r.Position
		if distanciaPlana(r.Position, e.pos) < e.radio + 1.5 and math.abs(r.Position.Y - e.pos.Y) < 6 then
			destino = nil -- ya está encima: morder
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > 0.01 then
				e.mira = plano.Unit
			end
			local objetivo = e.objetivo
			if objetivo and ahora - e.ultimoGolpe > e.cfg.EsperaGolpe then
				e.ultimoGolpe = ahora
				Jugadores.danar(objetivo, if e.tutorialDe then 3 else e.cfg.Dano, e.pos)
			end
		end
	else
		destino = pasear(e, ahora)
	end
	Enemigos.mover(e, destino, e.cfg.Velocidad, dt)
end

local function acaro(e: Enemigo, dt: number, ahora: number)
	local cfg = Config.Acaro
	if e.estado == "agachado" then
		-- aviso: se aplasta un poco y mira al objetivo
		local r = if e.objetivo then personajeVivo(e.objetivo :: Player) else nil
		if r then
			local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			if plano.Magnitude > 0.1 then
				e.mira = plano.Unit
			end
		end
		Enemigos.colocar(e, CFrame.new(0, -0.6, 0))
		if ahora >= e.estadoHasta then
			-- salta hacia donde estaba el jugador en este instante (no lo sigue en el aire)
			local hasta = e.pos
			if r then
				local plano = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
				local largo = math.min(plano.Magnitude, cfg.DistanciaSalto)
				local punto = e.pos + (if plano.Magnitude > 0.1 then plano.Unit * largo else Vector3.zero)
				local y = sueloEn(punto.X, math.max(e.pos.Y, r.Position.Y - 3), punto.Z)
				hasta = Vector3.new(punto.X, y or e.pos.Y, punto.Z)
				if Config.enZonaSegura(hasta) then
					hasta = e.pos
				end
			end
			e.saltoDesde, e.saltoHasta = e.pos, hasta
			e.estado, e.estadoHasta = "salta", ahora + cfg.DuracionSalto
			Enemigos.cartel(e, nil)
		end
		return
	elseif e.estado == "salta" then
		local t = 1 - math.clamp((e.estadoHasta - ahora) / cfg.DuracionSalto, 0, 1)
		local base = e.saltoDesde:Lerp(e.saltoHasta, t)
		e.pos = base + Vector3.new(0, 4 * cfg.AlturaSalto * t * (1 - t), 0)
		Enemigos.colocar(e, nil)
		if t >= 1 then
			e.pos = e.saltoHasta
			e.estado, e.estadoHasta = "descansa", ahora + e.cfg.EsperaGolpe
			-- aterrizaje: daña a quien esté cerca
			for _, j in Players:GetPlayers() do
				local rj = personajeVivo(j)
				if rj and distanciaPlana(rj.Position, e.pos) < cfg.RadioImpacto and math.abs(rj.Position.Y - 3 - e.pos.Y) < 5 then
					Jugadores.danar(j, e.cfg.Dano, e.saltoDesde)
				end
			end
			Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 1, 0), "💥")
		end
		return
	elseif e.estado == "descansa" then
		Enemigos.colocar(e, nil)
		if ahora >= e.estadoHasta then
			e.estado = "anda"
		end
		return
	end

	local r = elegirObjetivo(e, nil)
	if r then
		local d = distanciaPlana(r.Position, e.pos)
		if d < cfg.DistanciaSalto then
			e.estado, e.estadoHasta = "agachado", ahora + cfg.Agacharse
			Enemigos.cartel(e, "❗")
			return
		end
		Enemigos.mover(e, r.Position, e.cfg.Velocidad, dt)
	else
		Enemigos.mover(e, pasear(e, ahora), e.cfg.Velocidad * 0.6, dt)
	end
end

local ICONOS: { [string]: string } = {}
for _, m in Config.Materiales do
	ICONOS[m.id] = m.icono
end

local function tieneMateriales(j: Player): boolean
	local est = Jugadores.estado(j)
	if not est then
		return false
	end
	for _, n in est.partida.materiales do
		if n > 0 then
			return true
		end
	end
	return false
end

local function pececillo(e: Enemigo, dt: number, ahora: number)
	if e.estado == "huye" then
		local victima = e.objetivo
		local r = if victima then personajeVivo(victima) else nil
		local lejos = e.pos + e.mira * 10
		if r then
			local plano = Vector3.new(e.pos.X - r.Position.X, 0, e.pos.Z - r.Position.Z)
			if plano.Magnitude > 0.1 then
				lejos = e.pos + plano.Unit * 10
			end
		end
		Enemigos.mover(e, lejos, Config.Pececillo.VelocidadHuida, dt)
		if ahora >= e.estadoHasta and e.vivo then
			-- se escapa con el material
			local robado = e.robado
			if victima and robado then
				Jugadores.aviso(victima, "🐟 El pececillo escapó con tu " .. (ICONOS[robado] or robado), "mal")
			end
			e.robado = nil
			quitar(e)
			local tipo, casa = e.tipo, e.casa
			task.delay(e.cfg.Reaparece, function()
				Enemigos.crear(tipo, casa, nil)
			end)
		end
		return
	end

	local r = elegirObjetivo(e, tieneMateriales)
	if r and ahora - e.ultimoGolpe > e.cfg.EsperaGolpe then
		if distanciaPlana(r.Position, e.pos) < e.radio + 1.5 then
			e.ultimoGolpe = ahora
			local victima = e.objetivo :: Player
			local robado = Jugadores.robar(victima)
			if robado then
				e.robado = robado
				e.estado, e.estadoHasta = "huye", ahora + Config.Pececillo.TiempoHuida
				Enemigos.cartel(e, ICONOS[robado] or "?")
				Jugadores.aviso(victima, "🐟 ¡Te robó " .. (ICONOS[robado] or robado) .. "! Corre (Shift / 🏃) y atrápalo", "mal")
			else
				-- bloqueado o sin nada que robar: rebota hacia atrás
				e.empuje = -e.mira * 30
			end
			return
		end
		Enemigos.mover(e, r.Position, e.cfg.Velocidad, dt)
	else
		Enemigos.mover(e, if r then nil else pasear(e, ahora), e.cfg.Velocidad * 0.5, dt)
	end
end

local function actualizar(e: Enemigo, dt: number, ahora: number)
	local tutorial = e.tutorialDe
	if tutorial and not tutorial.Parent then
		quitar(e) -- su jugador se fue: desaparece sin premio
		return
	end
	local propio = e.actualizarPropio
	if propio then
		propio(e, dt, ahora)
	elseif e.tipo == "Acaro" then
		acaro(e, dt, ahora)
	elseif e.tipo == "Pececillo" then
		pececillo(e, dt, ahora)
	else
		hormiga(e, dt, ahora)
	end
end

function Enemigos.iniciar(mapa: Mapa.Datos)
	params.FilterDescendantsInstances = { mapa.carpeta }
	for _, punto in mapa.enemigos do
		Enemigos.crear(punto.tipo, punto.posicion, nil)
	end
	RunService.Heartbeat:Connect(function(dt)
		local ahora = os.clock()
		for i = #lista, 1, -1 do
			local e = lista[i]
			if e and e.vivo then
				actualizar(e, dt, ahora)
			end
		end
	end)
end

return Enemigos
