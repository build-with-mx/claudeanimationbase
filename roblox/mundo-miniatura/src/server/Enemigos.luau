--!strict
-- Hormigas obreras. Se mueven desde el servidor (piezas ancladas), pegadas al suelo con un rayo.
-- Son más lentas que el jugador: siempre se puede huir. No entran al campamento.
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
	modelo: Model,
	raiz: BasePart,
	barra: Frame,
	casa: Vector3,
	pos: Vector3,
	mira: Vector3, -- dirección horizontal a la que mira
	vida: number,
	vidaMax: number,
	dano: number,
	objetivo: Player?,
	paseo: Vector3?,
	esperarHasta: number,
	ultimoGolpe: number,
	empuje: Vector3,
	atacantes: { [Player]: boolean },
	tutorialDe: Player?,
	vivo: boolean,
}

local carpeta = Instance.new("Folder")
carpeta.Name = "Enemigos"
carpeta.Parent = workspace

local lista: { Enemigo } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local CAFE = Color3.fromRGB(70, 40, 30)

local function bola(m: Model, nombre: string, d: number, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(d, d, d)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = m
	return p
end

local function modeloHormiga(nombre: string): (Model, BasePart, Frame)
	local m = Instance.new("Model")
	m.Name = nombre
	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Size = Vector3.new(3, 3, 8)
	raiz.Transparency = 1
	raiz.Anchored = true
	raiz.CanCollide = false
	raiz.CanQuery = false
	raiz.Parent = m
	m.PrimaryPart = raiz
	-- partes colocadas respecto a la raíz (el frente es -Z)
	local partes: { { p: Part, off: CFrame } } = {
		{ p = bola(m, "Abdomen", 4.2, CAFE), off = CFrame.new(0, 0.6, 2.4) },
		{ p = bola(m, "Torax", 2.6, CAFE), off = CFrame.new(0, 0.3, -0.3) },
		{ p = bola(m, "Cabeza", 2.8, CAFE), off = CFrame.new(0, 0.6, -2.6) },
	}
	for _, lado in { -1, 1 } do
		for i = -1, 1 do
			local pata = Instance.new("Part")
			pata.Name = "Pata"
			pata.Size = Vector3.new(3.2, 0.35, 0.35)
			pata.Anchored = true
			pata.CanCollide = false
			pata.CanQuery = false
			pata.Color = CAFE
			pata.Parent = m
			table.insert(partes, { p = pata, off = CFrame.new(lado * 1.8, -0.6, i * 0.9) * CFrame.Angles(0, 0, lado * math.rad(-25)) })
		end
		local ojo = bola(m, "Ojo", 0.6, Color3.new(1, 1, 1))
		table.insert(partes, { p = ojo, off = CFrame.new(lado * 0.9, 1.2, -3.6) })
	end
	for _, info in partes do
		info.p.CFrame = raiz.CFrame * info.off
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(60, 8)
	gui.StudsOffset = Vector3.new(0, 4, 0)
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
	return m, raiz, barra
end

local function crear(casa: Vector3, tutorialDe: Player?): Enemigo
	local nombre = if tutorialDe then "HormigaInicial_" .. tutorialDe.UserId else "Hormiga"
	local modelo, raiz, barra = modeloHormiga(nombre)
	local e: Enemigo = {
		modelo = modelo,
		raiz = raiz,
		barra = barra,
		casa = casa,
		pos = casa,
		mira = Vector3.new(0, 0, 1),
		vida = Config.Hormiga.Vida,
		vidaMax = Config.Hormiga.Vida,
		dano = if tutorialDe then 3 else Config.Hormiga.Dano,
		objetivo = tutorialDe,
		paseo = nil,
		esperarHasta = 0,
		ultimoGolpe = 0,
		empuje = Vector3.zero,
		atacantes = {},
		tutorialDe = tutorialDe,
		vivo = true,
	}
	modelo:PivotTo(CFrame.lookAt(casa + Vector3.new(0, 1.5, 0), casa + Vector3.new(0, 1.5, 1)))
	modelo.Parent = carpeta
	table.insert(lista, e)
	return e
end

local function sueloEn(x: number, yRef: number, z: number): number?
	local golpe = workspace:Raycast(Vector3.new(x, yRef + 6, z), Vector3.new(0, -30, 0), params)
	return if golpe then golpe.Position.Y else nil
end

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

local function morir(e: Enemigo)
	e.vivo = false
	local i = table.find(lista, e)
	if i then
		table.remove(lista, i)
	end
	local pos = e.pos
	e.modelo:Destroy()
	for j in e.atacantes do
		if j.Parent then
			Jugadores.darExp(j, Config.Exp.Hormiga)
		end
	end
	local duenio = e.tutorialDe
	if duenio then
		Recoger.soltarMigaja(pos, duenio, "MigajaInicial_" .. duenio.UserId)
		Jugadores.completarMision(duenio, "hormiga")
		return
	end
	if math.random() < Config.Hormiga.ProbMigaja then
		Recoger.soltarMigaja(pos, nil, nil)
	end
	local casa = e.casa
	task.delay(Config.Hormiga.Reaparece, function()
		crear(casa, nil)
	end)
end

-- Daño desde un jugador.
function Enemigos.danar(e: Enemigo, atacante: Player, dano: number, empuje: Vector3)
	if not e.vivo then
		return
	end
	e.vida -= dano
	e.atacantes[atacante] = true
	e.empuje = empuje
	e.objetivo = atacante
	e.barra.Size = UDim2.fromScale(math.max(e.vida, 0) / e.vidaMax, 1)
	Remotos.Golpe:FireAllClients(e.pos + Vector3.new(0, 2, 0), dano)
	-- destello blanco breve
	local luz = Instance.new("Highlight")
	luz.FillColor = Color3.new(1, 1, 1)
	luz.FillTransparency = 0.2
	luz.OutlineTransparency = 1
	luz.Parent = e.modelo
	task.delay(0.12, function()
		luz:Destroy()
	end)
	if e.vida <= 0 then
		morir(e)
	end
end

function Enemigos.vivos(): { Enemigo }
	return lista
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
	crear(casa, jugador)
end

local function actualizar(e: Enemigo, dt: number, ahora: number)
	local cfg = Config.Hormiga
	local tutorial = e.tutorialDe
	if tutorial and not tutorial.Parent then
		e.vivo = false -- su jugador se fue: desaparece sin premio
		local i = table.find(lista, e)
		if i then
			table.remove(lista, i)
		end
		e.modelo:Destroy()
		return
	end

	-- elegir objetivo
	local objetivo = e.objetivo
	local raizObj: BasePart? = nil
	if objetivo then
		local r = personajeVivo(objetivo)
		if not r or (not tutorial and ((r.Position - e.casa).Magnitude > cfg.RadioCorrea or Config.enZonaSegura(r.Position))) then
			e.objetivo = if tutorial then tutorial else nil
		else
			raizObj = r
		end
	end
	if not e.objetivo and not tutorial then
		local mejor, mejorDist = nil :: Player?, cfg.RadioAlerta
		for _, j in Players:GetPlayers() do
			local r = personajeVivo(j)
			if r and not Config.enZonaSegura(r.Position) then
				local d = (r.Position - e.pos).Magnitude
				if d < mejorDist then
					mejor, mejorDist = j, d
				end
			end
		end
		e.objetivo = mejor
		if mejor then
			raizObj = personajeVivo(mejor)
		end
	end

	-- a dónde ir
	local destino: Vector3? = nil
	if raizObj then
		local hacia = raizObj.Position
		destino = hacia
		local plano = Vector3.new(hacia.X - e.pos.X, 0, hacia.Z - e.pos.Z)
		if plano.Magnitude < 4.5 and math.abs(hacia.Y - e.pos.Y) < 6 then
			destino = nil -- ya está encima: morder
			if plano.Magnitude > 0.01 then
				e.mira = plano.Unit
			end
			if ahora - e.ultimoGolpe > cfg.EsperaGolpe then
				e.ultimoGolpe = ahora
				local _, h = personajeVivo(e.objetivo :: Player)
				if h then
					h:TakeDamage(e.dano)
				end
			end
		end
	elseif ahora > e.esperarHasta then
		local paseo = e.paseo
		if not paseo or (Vector3.new(paseo.X - e.pos.X, 0, paseo.Z - e.pos.Z)).Magnitude < 2 then
			local a = math.random() * math.pi * 2
			local d = math.random() * 30
			e.paseo = e.casa + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			e.esperarHasta = ahora + math.random() * 2
			return
		end
		destino = paseo
	end

	local mover = e.empuje * dt
	e.empuje *= math.max(0, 1 - 8 * dt)
	if destino then
		local plano = Vector3.new(destino.X - e.pos.X, 0, destino.Z - e.pos.Z)
		if plano.Magnitude > 0.1 then
			e.mira = plano.Unit
			mover += e.mira * math.min(cfg.Velocidad * dt, plano.Magnitude)
		end
	end
	local nueva = e.pos + Vector3.new(mover.X, 0, mover.Z)
	if not tutorial and Config.enZonaSegura(nueva) then
		nueva = e.pos -- no entra al campamento
		e.paseo = nil
	end
	local y = sueloEn(nueva.X, e.pos.Y, nueva.Z)
	if y and y - e.pos.Y < 3 then
		e.pos = Vector3.new(nueva.X, y, nueva.Z)
	elseif not y then
		e.pos = Vector3.new(e.pos.X, e.pos.Y - 30 * dt, e.pos.Z) -- cae
		if e.pos.Y < -50 then
			morir(e)
			return
		end
	end
	local centro = e.pos + Vector3.new(0, 1.5, 0)
	e.modelo:PivotTo(CFrame.lookAt(centro, centro + e.mira))
end

function Enemigos.iniciar(mapa: Mapa.Datos)
	params.FilterDescendantsInstances = { mapa.carpeta }
	for _, punto in mapa.hormigas do
		crear(punto, nil)
		crear(punto + Vector3.new(10, 0, 6), nil)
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
