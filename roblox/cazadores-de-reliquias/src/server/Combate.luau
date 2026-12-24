--!strict
-- Motor de combate. Jugadores, enemigos y jefes son "entidades" con las mismas reglas.
-- Todo el daño, los estados y los proyectiles se deciden aquí, en el servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))

type Habilidad = Habilidades.Habilidad

export type Entidad = {
	nombre: string,
	jugador: Player?,
	radio: number,
	posicion: () -> Vector3?, -- nil = no está o está muerta
	elemento: () -> string?, -- poder equipado
	arma: () -> string?,
	-- Resta vida y avisa a Combate.anotar. `familia`: cómo se ve el golpe (decide la muerte); `con`: la reliquia que lo dio, si es otra.
	quitarVida: (cantidad: number, atacante: Entidad?, familia: string?, con: string?) -> (),
	curar: (cantidad: number) -> (),
	mover: ((velocidad: Vector3, duracion: number) -> ())?,
	-- estados: os.clock() en que terminan
	lento: number,
	aturdido: number,
	sinControl: number, -- hasta cuándo es inmune a aturdimientos
	invulnerable: number,
	escudo: number, -- amuleto: menos daño
	arde: number,
	ardeDano: number,
	ardeDe: Entidad?,
	ardeCon: string?, -- reliquia que encendió el fuego
	usos: { [Player]: { [string]: number } }, -- vida que le ha quitado cada jugador con cada reliquia
	golpeado: number, -- último golpe recibido
	peleando: number, -- último golpe dado o recibido contra otro jugador
	pesado: boolean, -- los jefes no se aturden ni se empujan
	arena: Config.Zona?, -- los jefes sólo reciben daño de quien está dentro de su arena
	basicos: number, -- golpes básicos dados: con Rework II, cada cierto número sale un remate
	defensa: (() -> number)?, -- runas: parte del daño que no le llega
	abierto: number?, -- jefes: hasta cuándo se les pega más fuerte (se cansaron, se atoraron, se les abrió la armadura)
}

export type Golpe = {
	familia: string?,
	rareza: number,
	fuerza: number, -- multiplicador por atributos
	efecto: Habilidades.Efecto?,
	duracion: number?,
	roba: number?,
	direccion: Vector3?,
	centro: Vector3?,
	empuja: number?, -- con qué velocidad empuja o jala, si no es la de siempre (dura 0.2 s)
}

local Combate = {}
Combate.entidades = {} :: { [Entidad]: boolean }
-- La reliquia gana experiencia con el daño que hace (lo conecta Jugadores).
Combate.alDanar = nil :: ((j: Player, familia: string, vida: number) -> ())?

-- `a` le quita esa vida a `b` con una reliquia. Se llama justo antes de restarla: puede ser el golpe que lo vence.
function Combate.anotar(b: Entidad, a: Entidad?, con: string?, vida: number)
	local j = if a then a.jugador else nil
	if not j or not con then
		return
	end
	local suyos = b.usos[j] or {}
	suyos[con] = (suyos[con] or 0) + vida
	b.usos[j] = suyos
	if Combate.alDanar then
		Combate.alDanar(j, con, vida)
	end
end

local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
Combate.rayos = rayos

function Combate.nueva(datos: {
	nombre: string, jugador: Player?, radio: number, posicion: () -> Vector3?, elemento: () -> string?, arma: () -> string?,
	quitarVida: (number, Entidad?, string?, string?) -> (), curar: (number) -> (), mover: ((Vector3, number) -> ())?, pesado: boolean,
	arena: Config.Zona?, defensa: (() -> number)?,
}): Entidad
	local e: Entidad = {
		nombre = datos.nombre, jugador = datos.jugador, radio = datos.radio, posicion = datos.posicion,
		elemento = datos.elemento, arma = datos.arma, quitarVida = datos.quitarVida, curar = datos.curar,
		mover = datos.mover, pesado = datos.pesado, arena = datos.arena, defensa = datos.defensa, basicos = 0,
		lento = 0, aturdido = 0, sinControl = 0, invulnerable = 0, escudo = 0, arde = 0, ardeDano = 0, ardeDe = nil, ardeCon = nil,
		usos = {}, golpeado = -100, peleando = -100,
	}
	Combate.entidades[e] = true
	return e
end

function Combate.quitar(e: Entidad)
	Combate.entidades[e] = nil
end

-- Manda un efecto visual sólo a los jugadores que están cerca.
function Combate.efecto(tipo: string, cerca: Vector3, datos: any)
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") and (r.Position - cerca).Magnitude < 260 then
			Remotos.Efecto:FireClient(j, tipo, datos)
		end
	end
end

-- Nadie pega a los enemigos desde donde ellos no pueden responder: el refugio, o la puerta de la arena de un jefe.
local function desdeFuera(a: Entidad?, b: Entidad): boolean
	local pa = if a and a.jugador and not b.jugador then a.posicion() else nil
	return pa ~= nil and (Config.dentro(Config.Pueblo, pa) or (b.arena ~= nil and not Config.dentro(b.arena, pa)))
end
local avisados: { [Player]: number } = {}
local function explicar(a: Entidad?, b: Entidad)
	local j = if a then a.jugador else nil
	if j and b.posicion() and desdeFuera(a, b) and os.clock() > (avisados[j] or 0) then
		avisados[j] = os.clock() + 4
		Remotos.Aviso:FireClient(j, if b.arena then "Desde la puerta no le haces daño: entra a la arena" else "Desde el refugio no puedes atacar: sal a pelear", "mal")
	end
end

-- ¿Otros jugadores pueden pegarle ahí? En la zona roja, siempre. Cruzar la línea en plena pelea no salva: en la orilla sigue
-- expuesto hasta que llega al refugio o pasa un rato sin golpes.
function Combate.expuesto(e: Entidad, pos: Vector3): boolean
	return Config.dentro(Config.ZonaRoja, pos) or (os.clock() - e.peleando < Config.PvP.EnCombate and Config.dentro(Config.Orilla, pos))
end

function Combate.puedeDanar(a: Entidad?, b: Entidad): boolean
	if a == b then
		return false
	end
	local pb = b.posicion()
	if not pb or os.clock() < b.invulnerable then
		return false
	end
	if b.jugador and Config.dentro(Config.Pueblo, pb) then
		return false
	end
	if a and not a.jugador and not b.jugador then
		return false -- los enemigos no se pegan entre ellos
	end
	if desdeFuera(a, b) then
		return false
	end
	if a and a.jugador and b.jugador then
		local pa = a.posicion()
		return pa ~= nil and Combate.expuesto(a, pa) and Combate.expuesto(b, pb)
	end
	return true
end

local function aplicarEfecto(b: Entidad, pos: Vector3, golpe: Golpe, entreJugadores: boolean)
	local ahora = os.clock()
	local efecto = golpe.efecto
	local mover = b.mover
	local dur = golpe.duracion or 0
	if not efecto then
		return
	end
	if efecto == "lento" then
		b.lento = math.max(b.lento, ahora + dur * (if b.pesado then 0.4 else 1))
		return
	elseif b.pesado then
		return
	end
	if efecto == "congelar" or efecto == "aturdir" or efecto == "elevar" then
		if ahora < b.sinControl then
			return -- nadie puede dejarte aturdido sin parar
		end
		b.aturdido = math.max(b.aturdido, ahora + dur)
		b.sinControl = ahora + dur + (if entreJugadores then Config.PvP.InmunidadControl else 1)
		if efecto == "elevar" and mover then
			mover(Vector3.new(0, 45, 0), 0.25)
		end
		Combate.efecto("estado", pos, { pos = pos, efecto = efecto, dur = dur, quien = b.jugador and b.jugador.UserId, nombre = b.nombre })
	elseif (efecto == "empujar" or efecto == "atraer") and mover then
		local centro = golpe.centro
		local hacia = golpe.direccion or Vector3.zero
		if centro then
			local plano = Vector3.new(pos.X - centro.X, 0, pos.Z - centro.Z)
			if plano.Magnitude > 0.5 then
				hacia = plano.Unit
			end
		end
		local v = if efecto == "empujar" then hacia * (golpe.empuja or 55) + Vector3.new(0, 18, 0) else hacia * -(golpe.empuja or 50)
		mover(v, 0.2)
	end
end

local AMULETO = 0.3 -- lo que quita el amuleto (ver Config.Objetos.Amuleto)

-- Qué parte del daño le llega: sus runas (más el amuleto, si lo tiene puesto) quitan otra, con tope.
local function leLlega(b: Entidad, amuleto: number): number
	return 1 - math.min(amuleto + (if b.defensa then b.defensa() else 0), Config.TopeDefensa)
end

-- Un golpe directo. Devuelve el daño hecho (0 si no se pudo).
function Combate.golpear(a: Entidad?, b: Entidad, base: number, golpe: Golpe): number
	if not Combate.puedeDanar(a, b) then
		explicar(a, b)
		return 0
	end
	local pos = b.posicion()
	if not pos then
		return 0
	end
	local ahora = os.clock()
	local rareza = Botin.Rarezas[golpe.rareza] or Botin.Rarezas[1]
	local entreJugadores = a ~= nil and a.jugador ~= nil and b.jugador ~= nil
	local ventaja = 1
	local familia = golpe.familia
	if familia then
		local info = Habilidades.Familias[familia]
		ventaja = Habilidades.ventaja(familia, if info and info.tipo == "arma" then b.arma() else b.elemento())
	end
	local fuerza, multiplica = golpe.fuerza, rareza.dano
	if entreJugadores then
		fuerza = 1 + (fuerza - 1) * Config.PvP.PesoAtributos
		multiplica = 1 + (multiplica - 1) * Config.PvP.PesoRareza
	end
	local dano = base * multiplica * fuerza * ventaja * (if entreJugadores then Config.PvP.Dano else 1)
	dano *= leLlega(b, if ahora < b.escudo then AMULETO else 0)
	local abierto = ahora < (b.abierto or 0)
	dano *= if abierto then Config.Jefe.Abierto else 1
	dano = math.max(1, math.floor(dano + 0.5))

	b.golpeado = ahora
	if entreJugadores and a then
		if ahora - b.peleando > Config.PvP.EnCombate then
			b.usos = {} -- es otra pelea: lo de antes ya no cuenta
		end
		a.peleando, b.peleando = ahora, ahora
	end
	if rareza.quema > 0 or golpe.efecto == "quemar" then
		local porSegundo = if golpe.efecto == "quemar" then 4 + rareza.quema else rareza.quema
		b.arde = ahora + 3
		b.ardeDano = porSegundo * (if entreJugadores then Config.PvP.Dano else 1)
		b.ardeDe, b.ardeCon = a, familia
	end
	aplicarEfecto(b, pos, golpe, entreJugadores)
	local roba = rareza.robaVida + (golpe.roba or 0)
	if a and roba > 0 then
		a.curar(dano * roba)
	end
	Combate.efecto("dano", pos, {
		pos = pos + Vector3.new(0, b.radio + 2, 0), cantidad = dano, ventaja = ventaja,
		familia = familia, quien = b.jugador and b.jugador.UserId, abierto = abierto or nil,
	})
	b.quitarVida(dano, a, familia) -- al final: puede morir y desaparecer
	return dano
end

-- Le prende fuego a alguien sin que nadie lo ataque (la lava).
function Combate.prender(b: Entidad, porSegundo: number, dura: number)
	b.arde = math.max(b.arde, os.clock() + dura)
	b.ardeDano, b.ardeDe, b.ardeCon = porSegundo, nil, nil
end

-- Todas las entidades a las que `a` alcanza dentro de una forma.
local function enCirculo(a: Entidad?, centro: Vector3, radio: number): { Entidad }
	local lista = {}
	for b in Combate.entidades do
		local p = b.posicion()
		if p and b ~= a then
			local plano = Vector3.new(p.X - centro.X, 0, p.Z - centro.Z).Magnitude
			if plano <= radio + b.radio and math.abs(p.Y - centro.Y) < 14 + b.radio then
				table.insert(lista, b)
			end
		end
	end
	return lista
end
Combate.enCirculo = enCirculo

local function enLinea(a: Entidad?, desde: Vector3, dir: Vector3, largo: number, ancho: number): { Entidad }
	local lista = {}
	for b in Combate.entidades do
		local p = b.posicion()
		if p and b ~= a then
			local rel = p - desde
			local t = math.clamp(rel:Dot(dir), 0, largo)
			if (rel - dir * t).Magnitude <= ancho + b.radio then
				table.insert(lista, b)
			end
		end
	end
	return lista
end

Combate.enLinea = enLinea

local function enCono(a: Entidad, desde: Vector3, dir: Vector3, alcance: number): { Entidad }
	local lista = {}
	for _, b in enCirculo(a, desde, alcance) do
		local p = b.posicion()
		if p then
			local plano = Vector3.new(p.X - desde.X, 0, p.Z - desde.Z)
			if plano.Magnitude < 4 + b.radio or plano.Unit:Dot(dir) > 0.25 then
				table.insert(lista, b)
			end
		end
	end
	return lista
end

-- Hasta dónde se puede avanzar sin atravesar una pared.
function Combate.despejado(desde: Vector3, dir: Vector3, largo: number): number
	local choque = workspace:Raycast(desde, dir * largo, rayos)
	return if choque then math.max(0, (choque.Position - desde).Magnitude - 2) else largo
end

type Proyectil = {
	id: number, a: Entidad, pos: Vector3, dir: Vector3, velocidad: number, queda: number, radio: number,
	alChocar: (centro: Vector3) -> (),
}
local proyectiles: { Proyectil } = {}
local siguienteId = 0

-- `cubo`: si se ve como un cubo de piedra con luz (jefes de cuadritos), de qué color.
function Combate.proyectil(a: Entidad, pos: Vector3, dir: Vector3, velocidad: number, alcance: number, radio: number, color: string, tamano: number, alChocar: (Vector3) -> (), rework: number?, cubo: string?)
	siguienteId += 1
	table.insert(proyectiles, { id = siguienteId, a = a, pos = pos, dir = dir, velocidad = velocidad, queda = alcance, radio = radio, alChocar = alChocar })
	Combate.efecto("proyectil", pos, { id = siguienteId, pos = pos, dir = dir, velocidad = velocidad, alcance = alcance, familia = color, tamano = tamano, rework = rework, cubo = cubo })
end

-- ¿Hay a quien pegarle de cerca, sin una pared en medio? Entonces el golpe básico de un poder usa su arma; si no, lanza el poder.
local function alAlcance(a: Entidad, desde: Vector3, dir: Vector3, alcance: number): boolean
	for _, b in enCono(a, desde, dir, alcance) do
		local p = b.posicion()
		if p and Combate.puedeDanar(a, b) and not workspace:Raycast(desde, Vector3.new(p.X - desde.X, 0, p.Z - desde.Z), rayos) then
			return true
		end
	end
	return false
end

-- Ejecuta una habilidad ya validada (energía, recarga y arma las revisa Jugadores).
function Combate.ejecutar(a: Entidad, familia: string, indice: number, rareza: number, fuerza: number, direccion: Vector3, punto: Vector3, rework: number)
	local f = Habilidades.Familias[familia]
	local h: Habilidad = f.habilidades[indice]
	local origen = a.posicion()
	if not origen then
		return
	end
	local area = Config.areaRework(rework)
	-- Con prisa y con el retraso de la conexión, el servidor te ve un poco atrás: a los golpes de cerca se les perdona ese paso.
	local gracia = if indice == 1 and a.jugador then Config.Golpe.Gracia else 0
	local cerca = false
	if indice == 1 and f.cerca and alAlcance(a, origen, direccion, f.cerca.alcance * area + 1) then
		h, cerca = f.cerca, true
	end
	local retraso = h.retraso or 0
	local radio = h.radio * area
	local golpe: Golpe = {
		familia = familia, rareza = rareza, fuerza = fuerza, efecto = h.efecto, duracion = h.duracion, roba = h.roba, direccion = direccion,
	}
	local largo = h.alcance
	if h.forma == "embestida" then
		largo = Combate.despejado(origen, direccion, h.alcance)
	end
	Combate.efecto("habilidad", origen, {
		quien = a.jugador and a.jugador.UserId, familia = familia, indice = indice, rareza = rareza,
		pos = origen, dir = direccion, punto = punto, largo = largo, rework = rework, cerca = cerca,
	})

	local tocado: Entidad?, tocadoEn: Vector3? = nil, nil -- el primero que recibió el ataque: ahí cae el remate
	local function repartir(objetivos: { Entidad }, centro: Vector3?)
		golpe.centro = centro
		for _, b in objetivos do
			local donde = b.posicion()
			if Combate.golpear(a, b, h.dano, golpe) > 0 and not tocado then
				tocado, tocadoEn = b, donde
			end
		end
	end

	-- Rework II: el ataque termina con un remate propio de la reliquia. El básico lo suelta uno de cada tantos golpes.
	local conRemate, golpes = rework >= 2, h.golpes or 1
	if conRemate and indice == 1 then
		a.basicos += 1
		golpes = Config.Reliquia.BasicosPorRemate
		conRemate = a.basicos % golpes == 0
	end
	local function remate(centro: Vector3)
		if not conRemate then
			return
		end
		task.wait(0.35)
		Combate.efecto("remate", centro, { pos = centro, familia = familia, rareza = rareza, dir = direccion })
		task.wait(0.15)
		golpe.efecto, golpe.centro = nil, centro
		for _, b in enCirculo(a, centro, Config.Reliquia.RadioRemate) do
			Combate.golpear(a, b, h.dano * golpes * Config.Reliquia.Remate, golpe)
		end
	end

	task.spawn(function()
		if retraso > 0 then
			task.wait(retraso)
		end
		for i = 1, h.golpes or 1 do
			local aqui = a.posicion()
			if not aqui then
				return -- murió antes de terminar
			end
			if h.forma == "cono" then
				repartir(enCono(a, aqui, direccion, h.alcance * area + gracia), aqui)
			elseif h.forma == "circulo" then
				repartir(enCirculo(a, aqui, radio), aqui)
			elseif h.forma == "linea" then
				repartir(enLinea(a, aqui, direccion, h.alcance + gracia, radio), nil)
			elseif h.forma == "embestida" then
				local mover = a.mover
				if mover then
					mover(direccion * (largo / 0.25) + Vector3.new(0, if h.pose == "Salto" then 25 else 0, 0), 0.25)
				end
				a.invulnerable = math.max(a.invulnerable, os.clock() + 0.2)
				repartir(enLinea(a, origen, direccion, largo, radio), nil)
			elseif h.forma == "area" then
				repartir(enCirculo(a, punto, radio), punto)
			elseif h.forma == "proyectil" then
				local grande = h.radio > 4
				-- nace un poco adelante, pero nunca del otro lado de una pared
				Combate.proyectil(a, aqui + direccion * math.min(3, Combate.despejado(aqui, direccion, 5)), direccion, h.velocidad or 80, h.alcance, 2, familia, radio, function(centro)
					Combate.efecto("explosion", centro, { pos = centro, familia = familia, radio = radio, grande = grande, rework = rework })
					repartir(enCirculo(a, centro, radio), centro)
					remate(centro)
				end, rework)
			end
			if h.golpes and i < h.golpes then
				task.wait(h.intervalo or 0.3)
			end
		end
		local aqui = a.posicion()
		if aqui and h.forma ~= "proyectil" then
			local fin = if h.forma == "area" then punto
				elseif h.forma == "circulo" then aqui
				elseif tocado and tocadoEn then tocado.posicion() or tocadoEn
				elseif h.forma == "embestida" then origen + direccion * largo
				elseif h.forma == "linea" then aqui + direccion * h.alcance * 0.7
				else aqui + direccion * 7
			remate(fin)
		end
	end)
end

local function pasoProyectiles(dt: number)
	for i = #proyectiles, 1, -1 do
		local p = proyectiles[i]
		local avance = math.min(p.velocidad * dt, p.queda)
		local fin: Vector3? = nil
		local pared = workspace:Raycast(p.pos, p.dir * avance, rayos)
		if pared then
			avance = (pared.Position - p.pos).Magnitude
			fin = pared.Position
		end
		-- el primero que toque
		local mejor = math.huge
		for _, b in enLinea(p.a, p.pos, p.dir, avance, p.radio) do
			if Combate.puedeDanar(p.a, b) then
				local pb = b.posicion() :: Vector3
				local d = (pb - p.pos).Magnitude
				if d < mejor then
					mejor = d
					fin = p.pos + p.dir * math.clamp((pb - p.pos):Dot(p.dir), 0, avance)
				end
			else
				explicar(p.a, b)
			end
		end
		p.pos += p.dir * avance
		p.queda -= avance
		if not fin and p.queda <= 0.01 then
			fin = p.pos
		end
		if fin then
			table.remove(proyectiles, i)
			Combate.efecto("fin", fin, { id = p.id })
			task.spawn(p.alChocar, fin)
		end
	end
end

function Combate.iniciar(mapa: Folder)
	rayos.FilterDescendantsInstances = { mapa }
	Players.PlayerRemoving:Connect(function(j)
		avisados[j] = nil
	end)
	RunService.Heartbeat:Connect(pasoProyectiles)
	-- quemaduras: una vez por segundo
	task.spawn(function()
		while true do
			task.wait(1)
			local ahora = os.clock()
			for _, b in (function()
				local lista: { Entidad } = {}
				for e in Combate.entidades do
					table.insert(lista, e)
				end
				return lista
			end)() do
				local pos = b.posicion()
				if pos and ahora < b.arde and Combate.puedeDanar(b.ardeDe, b) then
					local dano = math.max(1, math.floor(b.ardeDano * leLlega(b, 0) + 0.5))
					b.golpeado = ahora
					Combate.efecto("dano", pos, { pos = pos + Vector3.new(0, b.radio + 2, 0), cantidad = dano, ventaja = 1, familia = "Fuego", quien = b.jugador and b.jugador.UserId })
					b.quitarVida(dano, b.ardeDe, "Fuego", b.ardeCon)
				end
			end
		end
	end)
end

return Combate
