--!strict
-- Motor de combate. Jugadores, enemigos y jefes son "entidades" con las mismas reglas.
-- Todo el daño, los estados y los proyectiles se deciden aquí, en el servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))

type Habilidad = Habilidades.Habilidad
type Brasa = { falta: number, hasta: number, con: string } -- lo que le falta quemar, hasta cuándo y con qué reliquia se la prendieron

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
	rueda: number, -- está esquivando: los enemigos no le dan…
	ruedaJ: number, -- …y otros jugadores tampoco, pero menos tiempo
	justa: number, -- hasta cuándo cuenta como esquiva justa
	escudo: number, -- amuleto: menos daño
	arde: number,
	ardeDano: number,
	ardeDe: Entidad?,
	ardeCon: string?, -- reliquia que encendió el fuego
	brasas: { [Entidad]: Brasa }, -- las del don Infernal, de cada quien que se las prendió
	vuelta: number, -- cambia cuando estrena otra partida: lo que empezó con la anterior ya no pega
	porCurar: number, porCurarDesde: number, -- lo que todavía le deja curarse el don Divino
	usos: { [Player]: { [string]: number } }, -- vida que le ha quitado cada jugador con cada reliquia
	golpeado: number, -- último golpe recibido
	despierto: string?, -- …y de qué reliquia, si ese ataque ya va en su segundo color: así cae también
	encima: number, encimaHasta: number, -- lo que ya le quitó un jefe en este mismo instante
	peleando: number, -- último golpe dado o recibido contra otro jugador
	pesado: boolean, -- los jefes no se aturden ni se empujan
	nivel: (() -> number)?, -- el de un jugador…
	jefe: string?, -- …y de qué jefe es esto (él, o algo suyo a lo que se le pega): cada quien pelea con él a su altura
	arena: Config.Zona?, cortina: Config.Cortina?, -- los jefes sólo reciben daño de quien está dentro de su arena, pasando la cortina
	defensa: (() -> number)?, -- runas: parte del daño que no le llega
	abierto: number?, -- jefes: hasta cuándo se les pega más fuerte (se cansaron, se atoraron, se les abrió la armadura)
	cerrado: number?, -- jefes: hasta cuándo no les entra nada (se cubren)…
	alCerrado: ((a: Entidad) -> ())?, -- …y qué hacen si alguien les pega así
	practica: boolean?, -- un muñeco del refugio: se le pega sin salir de ahí
	alTocar: ((a: Entidad) -> ())?, -- no es alguien a quien lastimar, sino una cosa que responde al golpe (una campana)
	cuerpo: { Vector3 }?, -- jefes muy largos: por dónde pasa su cuerpo, además de su posición (el cuello tendido hasta la cabeza)
	blanco: Entidad?, blancoDesde: number, -- a qué enemigo le pegó por última vez, y cuándo: contra ése va su mascota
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
	trae: Vector3?, -- lo engancha y lo trae hasta aquí
	frena: number?, -- segundos que deja más lento, además de su efecto (golpes seguidos)
	fuerte: boolean?, -- es el cuarto golpe seguido: se dibuja más grande
	rework: number?, -- el del ataque: de qué color revienta sobre quien lo recibe
	con: string?, -- con qué se dio, si no fue con una reliquia (la mascota)
}

local Combate = {}
Combate.entidades = {} :: { [Entidad]: boolean }
-- La reliquia gana experiencia con el daño que hace (lo conecta Jugadores).
Combate.alDanar = nil :: ((j: Player, familia: string, vida: number) -> ())?
-- Lo que quita tu mascota se anota aparte: cuenta como tuyo para el premio, pero ninguna reliquia aprende con eso.
Combate.MASCOTA = "Mascota"
-- Alguien se quitó justo antes de que le dieran (lo conecta Jugadores).
Combate.alEsquivar = nil :: ((j: Player, de: Entidad) -> ())?
-- ¿Van del mismo lado? Entonces no se hacen daño (lo conecta Fiesta).
Combate.juntos = nil :: ((a: Player, b: Player) -> boolean)?

-- `a` le quita esa vida a `b` con una reliquia. Se llama justo antes de restarla: puede ser el golpe que lo vence.
function Combate.anotar(b: Entidad, a: Entidad?, con: string?, vida: number)
	local j = if a then a.jugador else nil
	if not j or not con then
		return
	end
	local suyos = b.usos[j] or {}
	suyos[con] = (suyos[con] or 0) + vida
	b.usos[j] = suyos
	if Combate.alDanar and con ~= Combate.MASCOTA then
		Combate.alDanar(j, con, vida)
	end
end

-- Lo que cuenta como pared. Las lomas de la selva no: los golpes, los proyectiles y los enemigos las siguen (ver Relieve), y toda altura
-- se compara como si el terreno fuera parejo: así se alcanza lo mismo cuesta arriba que en lo plano.
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
Combate.rayos = rayos
-- Lo que se pisa: el mapa y además las lomas.
local pisos = RaycastParams.new()
pisos.FilterType = Enum.RaycastFilterType.Include
Combate.pisos = pisos
local aplana = Relieve.aplana

-- A cuánto está la primera pared yendo hacia `dir` pegado al terreno, y hacia dónde da su cara. nil: no hay ninguna.
-- `golpe`: es para un golpe, así que lo bajito no cuenta (ver Relieve.choque).
local TRAMO = 4
local function pared(desde: Vector3, dir: Vector3, largo: number, golpe: boolean?): (number?, Vector3?)
	local function busca(a: Vector3, b: Vector3): RaycastResult?
		return if golpe then Relieve.choque(a, b - a, rayos) else workspace:Raycast(a, b - a, rayos)
	end
	local de, antes, piso = desde, desde, Relieve.piso(desde.X, desde.Z)
	local alto = desde.Y - piso
	local n = math.ceil(largo / TRAMO)
	for i = 1, n do
		local s = math.min(largo, i * TRAMO)
		local x, z = desde.X + dir.X * s, desde.Z + dir.Z * s
		local suyo = Relieve.piso(x, z)
		local aqui = Vector3.new(x, alto + dir.Y * s + suyo, z)
		if suyo == piso and i < n then -- sigue parejo: con un solo rayo basta
			antes = aqui
			continue
		end
		local choque = if suyo ~= piso and antes ~= de then busca(de, antes) else nil
		if not choque then
			de = if suyo ~= piso then antes else de
			choque = busca(de, aqui)
		end
		if choque then
			local va, plano = choque.Position - desde, Vector3.new(dir.X, 0, dir.Z)
			local lejos = if plano.Magnitude > 0.05 then va:Dot(plano) / plano:Dot(plano) else va.Magnitude
			return math.clamp(lejos, 0, largo), choque.Normal
		end
		de, antes, piso = aqui, aqui, suyo
	end
	return nil, nil
end
Combate.pared = pared

function Combate.nueva(datos: {
	nombre: string, jugador: Player?, radio: number, posicion: () -> Vector3?, elemento: () -> string?, arma: () -> string?,
	quitarVida: (number, Entidad?, string?, string?) -> (), curar: (number) -> (), mover: ((Vector3, number) -> ())?, pesado: boolean,
	arena: Config.Zona?, cortina: Config.Cortina?, defensa: (() -> number)?, nivel: (() -> number)?, jefe: string?,
}): Entidad
	local e: Entidad = {
		nombre = datos.nombre, jugador = datos.jugador, radio = datos.radio, posicion = datos.posicion,
		elemento = datos.elemento, arma = datos.arma, quitarVida = datos.quitarVida, curar = datos.curar,
		mover = datos.mover, pesado = datos.pesado, arena = datos.arena, cortina = datos.cortina, defensa = datos.defensa, nivel = datos.nivel, jefe = datos.jefe,
		lento = 0, aturdido = 0, sinControl = 0, invulnerable = 0, rueda = 0, ruedaJ = 0, justa = 0, escudo = 0, arde = 0, ardeDano = 0, ardeDe = nil, ardeCon = nil,
		brasas = {}, porCurar = 0, porCurarDesde = -100, vuelta = 0,
		usos = {}, golpeado = -100, peleando = -100, encima = 0, encimaHasta = 0, blanco = nil, blancoDesde = -100,
	}
	Combate.entidades[e] = true
	return e
end

-- Dónde está, visto desde `cerca`: de un cuerpo largo cuenta su punto más próximo.
local function donde(b: Entidad, cerca: Vector3): Vector3?
	local mejor = b.posicion()
	local cuerpo = b.cuerpo
	if not mejor or not cuerpo then
		return mejor
	end
	local cuanto = (mejor - cerca).Magnitude
	for i = 2, #cuerpo do
		local a, va = cuerpo[i - 1], cuerpo[i] - cuerpo[i - 1]
		local p = a + va * math.clamp((cerca - a):Dot(va) / math.max(va:Dot(va), 0.01), 0, 1)
		if (p - cerca).Magnitude < cuanto then
			mejor, cuanto = p, (p - cerca).Magnitude
		end
	end
	return mejor
end

Combate.donde = donde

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
	if b.practica then
		return false
	end
	local pa = if a and a.jugador and not b.jugador then a.posicion() else nil
	return pa ~= nil and (Config.dentro(Config.Pueblo, pa) or (b.arena ~= nil and not Config.dentro(b.arena, pa))
		or (b.cortina ~= nil and Config.alInterior(b.cortina, pa) < 0))
end
local avisados: { [Player]: number } = {}
local function explicar(a: Entidad?, b: Entidad)
	local j = if a then a.jugador else nil
	if j and b.posicion() and desdeFuera(a, b) and os.clock() > (avisados[j] or 0) then
		avisados[j] = os.clock() + 4
		Remotos.Aviso:FireClient(j, if b.arena then "Desde la puerta no le haces daño: entra a la arena" else "Desde el refugio no puedes atacar: sal a pelear", "mal")
	elseif j and b.jugador and Config.desiguales(j, b.jugador) and os.clock() > (avisados[j] or 0) then
		avisados[j] = os.clock() + 6
		Remotos.Aviso:FireClient(j, if j:GetAttribute("Prestado") then "Con nivel prestado no peleas con quien no lo tiene" else `{b.jugador.DisplayName} trae nivel prestado: contra ti no pelea`, "mal")
	end
end

-- ¿Otros jugadores pueden pegarle ahí? En la zona roja, siempre. Cruzar la línea en plena pelea no salva: en la orilla sigue
-- expuesto hasta que llega al refugio o pasa un rato sin golpes.
function Combate.expuesto(e: Entidad, pos: Vector3): boolean
	return Config.dentro(Config.ZonaRoja, pos) or (os.clock() - e.peleando < Config.PvP.EnCombate and Config.dentro(Config.Orilla, pos))
end

-- ¿Está a medio esquivar y ese golpe no le da?
local function rodando(a: Entidad?, b: Entidad): boolean
	return os.clock() < (if a and a.jugador then b.ruedaJ else b.rueda)
end
-- ¿Las reglas dejan que `a` le pegue a `b`? (sin contar lo que `b` haga para protegerse)
local function seVale(a: Entidad?, b: Entidad): boolean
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
		if (Combate.juntos and Combate.juntos(a.jugador, b.jugador)) or Config.desiguales(a.jugador, b.jugador) then
			return false
		end
		local pa = a.posicion()
		return pa ~= nil and Combate.expuesto(a, pa) and Combate.expuesto(b, pb)
	end
	return true
end
function Combate.puedeDanar(a: Entidad?, b: Entidad): boolean
	return not rodando(a, b) and seVale(a, b)
end
-- Un golpe que no entró: si fue porque se quitó justo a tiempo, se le premia (una vez por esquiva).
local function fallo(a: Entidad?, b: Entidad)
	local j = b.jugador
	if a and j and os.clock() < b.justa and rodando(a, b) and seVale(a, b) then
		b.justa = 0
		if Combate.alEsquivar then
			Combate.alEsquivar(j, a)
		end
	end
	explicar(a, b)
end

local DEJA_CERCA = 6 -- a cuántos studs de ti queda quien traes con un gancho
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
		Combate.efecto("estado", pos, { pos = pos, efecto = efecto, dur = dur, familia = golpe.familia, rework = golpe.rework, quien = b.jugador and b.jugador.UserId, nombre = b.nombre })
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
		local trae = golpe.trae
		if trae then -- el gancho: hasta quien lo lanzó, sin pasarse
			local va = Vector3.new(trae.X - pos.X, 0, trae.Z - pos.Z)
			local falta = va.Magnitude - DEJA_CERCA
			if falta < 1 then
				return
			end
			v = va.Unit * (falta / 0.25)
		end
		mover(v, if trae then 0.25 else 0.2)
	end
end

local ENCIMADOS = 0.3 -- segundos
local AMULETO = 0.3 -- lo que quita el amuleto (ver Config.Objetos.Amuleto)

-- Qué parte del daño le llega: sus runas (más el amuleto, si lo tiene puesto) quitan otra, con tope.
local function leLlega(b: Entidad, amuleto: number): number
	return 1 - math.min(amuleto + (if b.defensa then b.defensa() else 0), Config.TopeDefensa)
end

-- A quien le lleva niveles, un jefe le pega más fuerte (`suben`) y le aguanta más: de lo que le pega, le quita menos (`leQuita`).
local function suben(a: Entidad?, b: Entidad): number
	return if a and a.jefe and b.nivel then Config.crece(a.jefe, b.nivel(), "dano") else 1
end
local function leQuita(a: Entidad?, b: Entidad, dano: number): number
	return if a and a.nivel and b.jefe then dano / Config.crece(b.jefe, a.nivel(), "vida") else dano
end

-- El don Infernal: una parte del golpe se queda ardiendo. Lo que ya ardía no se pierde: se suma y vuelve a empezar la cuenta.
local function dejarBrasas(a: Entidad, b: Entidad, cuanto: number, con: string)
	local x = b.brasas[a] or { falta = 0, hasta = 0, con = con }
	x.falta += cuanto
	x.hasta, x.con = os.clock() + Config.Reliquia.ArdeDon, con
	b.brasas[a] = x
end
-- El don Divino: te devuelve una parte de lo que pegas, pero cada segundo no más de lo que toca. Lo que no uses se junta (hasta 3 s): un
-- golpe grande de vez en cuando cura igual que muchos chicos.
local function bendecir(a: Entidad, dano: number, parte: number)
	local c = if a.jugador then a.jugador.Character else nil
	local h = if c then c:FindFirstChildOfClass("Humanoid") else nil
	if not h then
		return
	end
	local ahora, porSegundo = os.clock(), h.MaxHealth * Config.Reliquia.TopeCura * parte / Botin.Tipos[7].numeros.cura
	a.porCurar = math.min(porSegundo * 3, a.porCurar + (ahora - a.porCurarDesde) * porSegundo)
	a.porCurarDesde = ahora
	local cura = math.min(a.porCurar, dano * parte)
	a.porCurar -= cura
	a.curar(cura)
end

-- Un golpe directo. Devuelve el daño hecho (0 si no se pudo).
function Combate.golpear(a: Entidad?, b: Entidad, base: number, golpe: Golpe): number
	if not Combate.puedeDanar(a, b) then
		fallo(a, b)
		return 0
	end
	local desde = if b.cuerpo and a then a.posicion() else nil
	local pos = if desde then donde(b, desde) else b.posicion()
	if not pos then
		return 0
	end
	if b.alTocar then
		if a then
			b.alTocar(a)
		end
		return 0
	end
	local ahora = os.clock()
	if ahora < (b.cerrado or 0) then -- está cubierto: el golpe rebota
		Combate.efecto("rebote", pos, { pos = pos + Vector3.new(0, b.radio + 2, 0), quien = a and a.jugador and a.jugador.UserId })
		if a and b.alCerrado then
			b.alCerrado(a)
		end
		return 0
	end
	local entreJugadores = a ~= nil and a.jugador ~= nil and b.jugador ~= nil
	local ventaja, familia = 1, golpe.familia
	local info = if familia then Habilidades.Familias[familia] else nil
	local suya = if familia and info then Botin.de(familia, golpe.rareza) else nil
	local don = if suya then suya.don else nil
	if familia then
		ventaja = Habilidades.ventaja(familia, if info and info.tipo == "arma" then b.arma() else b.elemento())
	end
	local fuerza, multiplica, parejo = golpe.fuerza, if suya then suya.dano else 1, 1
	if familia and a and a.jugador then -- (un jefe también pega con «Dragon» o «Cosmos»: ése no)
		parejo = Config.PegaMas[familia] or 1
	end
	if entreJugadores then
		fuerza = 1 + (fuerza - 1) * Config.PvP.PesoAtributos
		multiplica = 1 + (multiplica - 1) * Config.PvP.PesoRareza
		ventaja = 1 + (ventaja - 1) * Config.PvP.PesoVentaja
		parejo = Config.PvP.Dano * (if familia then Config.parejo(familia, golpe.rareza) else 1)
	end
	local dano = base * multiplica * fuerza * ventaja * parejo
	dano *= leLlega(b, if ahora < b.escudo then AMULETO else 0)
	local abierto = ahora < (b.abierto or 0)
	dano *= if abierto then Config.Jefe.Abierto else 1
	dano *= if don and b.pesado then 1 + don.jefes else 1
	dano *= suben(a, b)
	dano = math.max(1, math.floor(dano + 0.5))
	if a and a.pesado and b.jugador then -- dos golpes de un jefe encimados cuentan como el más fuerte, no como la suma: un error se paga una vez
		local antes = if ahora < b.encimaHasta then b.encima else 0
		b.encima = math.max(antes, dano)
		if antes == 0 then
			b.encimaHasta = ahora + ENCIMADOS
		end
		dano -= antes
		if dano < 1 then
			return 0
		end
	end

	b.golpeado = ahora
	if a and a.jugador and not b.jugador and not golpe.con then
		a.blanco, a.blancoDesde = b, ahora
	end
	if entreJugadores and a then
		if ahora - b.peleando > Config.PvP.EnCombate then
			b.usos = {} -- es otra pelea: lo de antes ya no cuenta
		end
		a.peleando, b.peleando = ahora, ahora
	end
	if golpe.efecto == "quemar" then
		-- la de tus ataques crece con tu fuerza y dura lo que diga cada uno (y su rework); la de los enemigos, 3 segundos
		local mia = a ~= nil and a.jugador ~= nil
		b.arde = math.max(b.arde, ahora + (if mia and golpe.duracion then golpe.duracion else 3))
		b.ardeDano = 4 * (if mia then multiplica * fuerza else 1) * parejo
		b.ardeDe, b.ardeCon = a, familia
	end
	if a and don and familia and don.quema > 0 then
		dejarBrasas(a, b, dano * don.quema, familia)
	end
	aplicarEfecto(b, pos, golpe, entreJugadores)
	if golpe.frena and not b.pesado then
		b.lento = math.max(b.lento, ahora + golpe.frena)
	end
	if a and golpe.roba then
		a.curar(dano * golpe.roba)
	end
	if a and don and don.cura > 0 then
		bendecir(a, dano, don.cura)
	end
	Combate.efecto("dano", pos, {
		pos = pos + Vector3.new(0, b.radio + 2, 0), cantidad = dano, ventaja = ventaja,
		familia = familia, quien = b.jugador and b.jugador.UserId, abierto = abierto or nil, fuerte = golpe.fuerte, radio = b.radio,
		de = if a and a.jugador then a.jugador.UserId else nil, rework = golpe.rework, mascota = golpe.con == Combate.MASCOTA or nil,
	})
	if not golpe.con then -- lo que pega tu mascota no cambia cómo cae: cae como lo venías golpeando
		b.despierto = if (golpe.rework or 0) >= Habilidades.CAMBIA then familia else nil
	end
	b.quitarVida(leQuita(a, b, dano), a, familia, golpe.con) -- al final: puede morir y desaparecer
	return dano
end

-- Le prende fuego a alguien sin que nadie lo ataque (la lava).
function Combate.prender(b: Entidad, porSegundo: number, dura: number)
	b.arde = math.max(b.arde, os.clock() + dura)
	b.ardeDano, b.ardeDe, b.ardeCon = porSegundo, nil, nil
end

-- Todas las entidades a las que `a` alcanza dentro de una forma.
local function enCirculo(a: Entidad?, centro: Vector3, radio: number): { Entidad }
	local lista, alto = {}, aplana(centro).Y
	for b in Combate.entidades do
		local p = donde(b, centro)
		if p and b ~= a then
			local plano = Vector3.new(p.X - centro.X, 0, p.Z - centro.Z).Magnitude
			if plano <= radio + b.radio and math.abs(aplana(p).Y - alto) < 14 + b.radio then
				table.insert(lista, b)
			end
		end
	end
	return lista
end
Combate.enCirculo = enCirculo

local function enLinea(a: Entidad?, desde: Vector3, dir: Vector3, largo: number, ancho: number): { Entidad }
	local lista, base = {}, aplana(desde)
	for b in Combate.entidades do
		local p = donde(b, desde)
		if p and b ~= a then
			local rel = aplana(p) - base
			local t = math.clamp(rel:Dot(dir), 0, largo)
			for _ = 1, if b.cuerpo then 3 else 0 do -- entre dos tramos: del punto más cercano de uno al del otro, y otra vez
				rel = aplana(donde(b, desde + dir * t) or p) - base
				t = math.clamp(rel:Dot(dir), 0, largo)
			end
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
		local p = donde(b, desde)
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
	local lejos = pared(desde, dir, largo)
	return if lejos then math.max(0, lejos - 2) else largo
end

type Proyectil = {
	id: number, a: Entidad, pos: Vector3, dir: Vector3, velocidad: number, queda: number, radio: number,
	alChocar: (centro: Vector3) -> (), fin: Vector3?,
}
local proyectiles: { Proyectil } = {}
local siguienteId = 0

-- `cubo`: si se ve como un cubo de piedra con luz (jefes de cuadritos), de qué color.
function Combate.proyectil(a: Entidad, pos: Vector3, dir: Vector3, velocidad: number, alcance: number, radio: number, color: string, tamano: number, alChocar: (Vector3) -> (), rework: number?, cubo: string?, combo: number?)
	siguienteId += 1
	table.insert(proyectiles, { id = siguienteId, a = a, pos = pos, dir = dir, velocidad = velocidad, queda = alcance, radio = radio, alChocar = alChocar })
	Combate.efecto("proyectil", pos, { id = siguienteId, pos = pos, dir = dir, velocidad = velocidad, alcance = alcance, familia = color, tamano = tamano, rework = rework, cubo = cubo, combo = combo, enemigo = if a.jugador then nil else true })
end

-- ¿Hay a quien pegarle de cerca, sin una pared en medio? Entonces el golpe básico de un poder usa su arma; si no, lanza el poder.
local function alAlcance(a: Entidad, desde: Vector3, dir: Vector3, alcance: number): boolean
	for _, b in enCono(a, desde, dir, alcance) do
		local p = donde(b, desde)
		if p and Combate.puedeDanar(a, b) then
			local va = Vector3.new(p.X - desde.X, 0, p.Z - desde.Z)
			if va.Magnitude < 0.1 or not pared(desde, va.Unit, va.Magnitude, true) then
				return true
			end
		end
	end
	return false
end

-- Ejecuta una habilidad ya validada (energía, recarga y arma las revisa Jugadores).
-- `combo`: qué golpe seguido es (1 a 4), sólo para el básico.
function Combate.ejecutar(a: Entidad, familia: string, indice: number, rareza: number, fuerza: number, direccion: Vector3, punto: Vector3, rework: number, combo: number?)
	local f = Habilidades.Familias[familia]
	local h: Habilidad = Botin.con(familia, f.habilidades[indice], rareza, rework)
	local origen = a.posicion()
	if not origen then
		return
	end
	local C = Config.Combo
	local van = if indice == 1 then combo or 0 else 0
	local fuerte = van == C.Golpes
	local area = if fuerte then C.Area else 1
	-- Con prisa y con el retraso de la conexión, el servidor te ve un poco atrás: a los golpes de cerca se les perdona ese paso.
	local gracia = if indice == 1 and a.jugador then Config.Golpe.Gracia else 0
	local cerca = false
	if indice == 1 and f.cerca then
		local golpeDeCerca = Botin.con(familia, f.cerca, rareza, rework)
		if alAlcance(a, origen, direccion, golpeDeCerca.alcance * area + 1) then
			h, cerca = golpeDeCerca, true
		end
	end
	local retraso = h.retraso or 0
	local radio = h.radio * area
	local dano = h.dano * (if fuerte then C.Dano else 1)
	local golpe: Golpe = {
		familia = familia, rareza = rareza, fuerza = fuerza, efecto = h.efecto, duracion = h.duracion, roba = h.roba, direccion = direccion,
		rework = if rework > 0 then rework else nil,
	}
	if fuerte then
		golpe.fuerte = true
		if h.efecto ~= "empujar" then -- el que ya avienta en cada golpe, aquí avienta como siempre
			golpe.efecto, golpe.empuja = "empujar", C.Empuja
		end
	elseif van > 0 then
		golpe.frena = C.Frena
		golpe.efecto = if h.efecto == "empujar" then nil else h.efecto -- a media cadena no se avienta a nadie: se te iría
	end
	local largo = h.alcance
	if h.forma == "embestida" then
		largo = Combate.despejado(origen, direccion, h.alcance)
	end
	Combate.efecto("habilidad", origen, {
		quien = a.jugador and a.jugador.UserId, familia = familia, indice = indice, rareza = rareza,
		pos = origen, dir = direccion, punto = punto, largo = largo, rework = rework, cerca = cerca, combo = if van > 0 then van else nil,
	})

	local tocado: Entidad?, tocadoEn: Vector3? = nil, nil -- el primero que recibió el ataque: ahí cae el remate
	local function repartir(objetivos: { Entidad }, centro: Vector3?)
		golpe.centro = centro
		for _, b in objetivos do
			local ahi = donde(b, centro or origen)
			if Combate.golpear(a, b, dano, golpe) > 0 and not tocado then
				tocado, tocadoEn = b, ahi
			end
		end
	end

	-- Rework II: el ataque termina con un remate propio de la reliquia. El básico lo suelta con el cuarto golpe seguido.
	local conRemate, golpes = rework >= 2, h.golpes or 1
	if indice == 1 then
		conRemate, golpes = conRemate and fuerte, C.Golpes
	end
	local vuelta = a.vuelta
	local function remate(centro: Vector3, sobreMi: boolean?)
		if not conRemate then
			return
		end
		task.wait(0.35)
		if a.vuelta ~= vuelta then
			return
		end
		-- quien embiste ya pasó de largo y tiene al vencido a la espalda: ahí revienta, y su figura sale enfrente, donde la ve
		local yo = if h.forma == "embestida" then a.posicion() else nil
		local frente = if yo then Relieve.avanza(yo, direccion * math.min(9, Combate.despejado(yo, direccion, 9))) else nil
		Combate.efecto("remate", centro, { pos = centro, familia = familia, rareza = rareza, dir = direccion, sobre = sobreMi, cual = indice, frente = frente, quien = a.jugador and a.jugador.UserId })
		task.wait(0.15)
		if a.vuelta ~= vuelta then
			return
		end
		golpe.efecto, golpe.centro, golpe.fuerte = nil, centro, nil
		for _, b in enCirculo(a, centro, Config.Reliquia.RadioRemate) do
			Combate.golpear(a, b, h.dano * golpes * Config.Reliquia.Remate, golpe)
		end
	end

	-- Un aparato con trampas puede empezar el ataque escondido y poner su cuerpo junto a alguien justo cuando pega. Entre el principio y cada
	-- golpe nadie se mueve más que esto (corriendo, esquivando y con su paso veloz).
	local empezo = os.clock()
	local function sigueAhi(aqui: Vector3): boolean
		local va = aqui - (origen :: Vector3)
		return not a.jugador or (a.vuelta == vuelta and Vector3.new(va.X, 0, va.Z).Magnitude <= 50 + 60 * (os.clock() - empezo))
	end
	task.spawn(function()
		if retraso > 0 then
			task.wait(retraso)
		end
		for i = 1, h.golpes or 1 do
			local aqui = a.posicion()
			if not aqui or not sigueAhi(aqui) then
				return -- murió o se lo llevaron a otro lado antes de terminar
			end
			if h.forma == "cono" then
				repartir(enCono(a, aqui, direccion, h.alcance * area + gracia), aqui)
			elseif h.forma == "circulo" then
				repartir(enCirculo(a, aqui, radio), aqui)
			elseif h.forma == "linea" then
				golpe.trae = if h.trae then aqui else nil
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
				Combate.proyectil(a, Relieve.avanza(aqui, direccion * math.min(3, Combate.despejado(aqui, direccion, 5))), direccion, h.velocidad or 80, h.alcance, Habilidades.roza(h), familia, radio, function(centro)
					Combate.efecto("explosion", centro, { pos = centro, familia = familia, radio = radio, grande = grande, rework = rework })
					repartir(enCirculo(a, centro, radio), centro)
					remate(centro)
				end, rework, nil, combo)
			end
			if h.golpes and i < h.golpes then
				task.wait(h.intervalo or 0.3)
			end
		end
		local aqui = a.posicion()
		if aqui and sigueAhi(aqui) and h.forma ~= "proyectil" then
			local fin = if h.forma == "area" then punto
				elseif h.forma == "circulo" then aqui
				elseif tocado and tocadoEn then donde(tocado, tocadoEn) or tocadoEn
				elseif h.forma == "embestida" then Relieve.avanza(origen, direccion * largo)
				elseif h.forma == "linea" then Relieve.avanza(aqui, direccion * h.alcance * 0.7)
				else Relieve.avanza(aqui, direccion * 7)
			remate(fin, h.forma == "circulo")
		end
	end)
end

-- Lo que avanza uno en este cuadro. `p.fin`: dónde terminó.
local function volar(p: Proyectil, dt: number)
	local avance = math.min(p.velocidad * dt, p.queda)
	local fin: Vector3? = nil
	local choque = Relieve.choque(p.pos, Relieve.avanza(p.pos, p.dir * avance) - p.pos, rayos)
	if choque then
		avance = math.min(avance, (choque.Position - p.pos).Magnitude)
		fin = choque.Position
	end
	-- el primero que toque
	local mejor = math.huge
	for _, b in enLinea(p.a, p.pos, p.dir, avance, p.radio) do
		if Combate.puedeDanar(p.a, b) then
			local va = aplana(donde(b, p.pos) :: Vector3) - aplana(p.pos)
			local d = va.Magnitude
			if d < mejor then
				mejor = d
				fin = Relieve.avanza(p.pos, p.dir * math.clamp(va:Dot(p.dir), 0, avance))
			end
		else
			fallo(p.a, b)
		end
	end
	p.pos = Relieve.avanza(p.pos, p.dir * avance)
	p.queda -= avance
	p.fin = fin or (if p.queda <= 0.01 then p.pos else nil)
end
local function pasoProyectiles(dt: number)
	for i = #proyectiles, 1, -1 do
		local p = proyectiles[i]
		if not Firme.hacer(volar, p, dt) then
			p.fin = p.pos -- falló: ahí termina
		end
		local fin = p.fin
		if fin then
			table.remove(proyectiles, i)
			Combate.efecto("fin", fin, { id = p.id })
			task.spawn(p.alChocar, fin)
		end
	end
end

-- Estrena otra partida (nivel prestado, o probando): lo que hizo con la anterior ya no es suyo. Ni la vida que le quitó a alguien —el premio se
-- lo pagarían a la que trae ahora—, ni el fuego que dejó, ni lo que lanzó y todavía vuela, ni el ataque que iba a la mitad.
function Combate.olvidar(a: Entidad)
	a.vuelta += 1
	a.blanco = nil
	local j = a.jugador
	for b in Combate.entidades do
		if j then
			b.usos[j] = nil
		end
		b.brasas[a] = nil
		if b.ardeDe == a then
			b.arde, b.ardeDe = 0, nil
		end
	end
	for i = #proyectiles, 1, -1 do
		local p = proyectiles[i]
		if p.a == a then
			table.remove(proyectiles, i)
			Combate.efecto("fin", p.pos, { id = p.id })
		end
	end
end

-- Un segundo de fuego para `b`.
local function arder(b: Entidad)
	local ahora, pos = os.clock(), b.posicion()
	if not pos then
		table.clear(b.brasas)
		return
	end
	local function quemar(dano: number, de: Entidad?, con: string?)
		b.golpeado = ahora
		Combate.efecto("dano", pos, { pos = pos + Vector3.new(0, b.radio + 2, 0), cantidad = dano, ventaja = 1, familia = "Fuego", brasa = true, quien = b.jugador and b.jugador.UserId, de = de and de.jugador and de.jugador.UserId })
		b.quitarVida(leQuita(de, b, dano), de, "Fuego", con)
	end
	if ahora < (b.cerrado or 0) then
		return -- cubierto no le entra nada: las brasas esperan
	end
	if ahora < b.arde and Combate.puedeDanar(b.ardeDe, b) then
		quemar(math.max(1, math.floor(b.ardeDano * leLlega(b, 0) * suben(b.ardeDe, b) + 0.5)), b.ardeDe, b.ardeCon)
	end
	for de, x in table.clone(b.brasas) do
		-- lo que falta, repartido entre los segundos que quedan: al final siempre quemó lo que tenía que quemar
		local dano = math.floor(x.falta / math.max(1, math.ceil(x.hasta - ahora)) + 0.5)
		x.falta -= dano
		if ahora >= x.hasta or x.falta < 0.5 then
			b.brasas[de] = nil
		end
		if dano >= 1 and b.posicion() and Combate.puedeDanar(de, b) then
			quemar(dano, de, x.con)
		end
	end
end

function Combate.iniciar(mapa: Folder, lomas: Folder)
	rayos.FilterDescendantsInstances = { mapa }
	pisos.FilterDescendantsInstances = { mapa, lomas }
	Players.PlayerRemoving:Connect(function(j)
		avisados[j] = nil
	end)
	RunService.Heartbeat:Connect(pasoProyectiles)
	Firme.cada(1, function() -- quemaduras
		for b in table.clone(Combate.entidades) do -- copia: alguien puede morir y desaparecer a media vuelta
			Firme.hacer(arder, b)
		end
	end)
end

return Combate
