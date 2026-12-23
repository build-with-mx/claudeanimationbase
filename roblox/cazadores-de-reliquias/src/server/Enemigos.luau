--!strict
-- Los enemigos chicos (en campamentos) y los tres jefes. El servidor sólo mueve una pieza invisible por enemigo;
-- cada cliente dibuja y anima el cuerpo (menos red y movimiento más suave).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)

type Enemigo = {
	tipo: string, info: Config.InfoEnemigo, raiz: BasePart, entidad: Combate.Entidad,
	casa: Vector3, pos: Vector3, mira: Vector3, vida: number, vidaMax: number, vivo: boolean,
	objetivo: Player?, paseo: Vector3, ocupado: number, -- hasta cuándo está atacando
	ataca: number, golpes: number, -- hasta cuándo le toca su turno de pegar, y cuántos lleva
	listo: number, empuje: Vector3, empujeHasta: number, vuelo: number, -- vuelo: cuándo lo levantaron por los aires
	-- jefe
	turno: number, carga: Vector3?, cargaHasta: number, cargaTiempo: number, cargados: { [Combate.Entidad]: boolean }, vistos: { [Player]: boolean }, vacio: number, recupera: boolean,
}

local Enemigos = {}
local lista: { Enemigo } = {}
local azar = Random.new()
local VUELO, ALTURA_VUELO = 0.7, 9 -- lo que tarda en caer y hasta dónde sube un enemigo que levantan
local A_LA_VEZ = 2 -- de un campamento entero, cuántos te pueden atacar en el mismo instante: los demás te rodean y esperan
local carpeta = Instance.new("Folder")
carpeta.Name = "Enemigos"
carpeta.Parent = workspace

local crear: (string, Vector3) -> Enemigo
local jefesPorVolver: { [string]: Vector3 } = {} -- jefe vencido -> dónde vuelve a aparecer

function Enemigos.lista(): { Enemigo }
	return lista
end

local function plano(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- `familia`: lo que dio el último golpe; cada cliente dibuja una muerte distinta según eso.
local function morir(m: Enemigo, familia: string?)
	if not m.vivo then
		return
	end
	m.vivo = false
	Combate.quitar(m.entidad)
	local i = table.find(lista, m)
	if i then
		table.remove(lista, i)
	end
	m.raiz:SetAttribute("Caida", familia or "Espada")
	task.delay(0.5, m.raiz.Destroy, m.raiz) -- da tiempo a que todos vean cómo cayó
	local jefe = m.info.jefe ~= nil
	for j, usos in m.entidad.usos do
		local quitada = 0
		for _, vida in usos do
			quitada += vida
		end
		if j.Parent and (not jefe or quitada >= m.vidaMax * Config.Jefe.DanoMinimoParaPremio) then
			Jugadores.darMonedas(j, m.info.monedas)
			Jugadores.darExp(j, m.info.exp)
			Jugadores.expVictoria(j, m.info.exp * Config.Reliquia.ExpPorVictoria, usos)
			if jefe then
				Jugadores.premioJefe(j, m.tipo)
			else
				Jugadores.mision(j, "cazar")
				if azar:NextNumber() < Config.CaeObjeto then
					Jugadores.darConsumible(j, Config.OrdenObjetos[azar:NextInteger(1, #Config.OrdenObjetos)], 1)
				end
			end
		end
	end
	if not jefe then
		task.delay(m.info.reaparece, crear, m.tipo, m.casa)
		return
	end
	jefesPorVolver[m.tipo] = m.casa
	task.delay(m.info.reaparece, function()
		if jefesPorVolver[m.tipo] then
			jefesPorVolver[m.tipo] = nil
			crear(m.tipo, m.casa)
		end
	end)
end

-- Los jefes vencidos vuelven ya (lo usa la pestaña de pruebas).
function Enemigos.revivir()
	for tipo, casa in table.clone(jefesPorVolver) do
		jefesPorVolver[tipo] = nil
		crear(tipo, casa)
	end
end

function crear(tipo: string, casa: Vector3): Enemigo
	local info = Config.Enemigos[tipo]
	local raiz = Instance.new("Part")
	raiz.Name = tipo
	raiz.Size = Vector3.new(info.radio * 2, info.altura, info.radio * 2)
	raiz.Transparency = 1
	raiz.Anchored = true
	raiz.CanCollide = false
	raiz.CanTouch = false
	raiz.CanQuery = false
	raiz:SetAttribute("Tipo", tipo)
	raiz:SetAttribute("Piso", casa.Y)
	raiz:SetAttribute("Vida", info.vida)
	raiz:SetAttribute("VidaMax", info.vida)
	local m: Enemigo = nil :: any -- se llena abajo
	local entidad = Combate.nueva({
		nombre = tipo, jugador = nil, radio = info.radio, pesado = info.jefe ~= nil, arena = if info.jefe then info.jefe.zona else nil,
		posicion = function()
			return if m.vivo then m.pos + Vector3.new(0, 3, 0) else nil
		end,
		elemento = function()
			return info.elemento
		end,
		arma = function()
			return nil
		end,
		quitarVida = function(cantidad, atacante, familia, con)
			if not m.vivo then
				return
			end
			local quitada = math.min(cantidad, m.vida)
			if atacante and atacante.jugador and not m.objetivo then
				m.objetivo = atacante.jugador
			end
			Combate.anotar(m.entidad, atacante, con or familia, quitada)
			m.vida -= quitada
			m.raiz:SetAttribute("Vida", math.ceil(m.vida))
			if m.vida <= 0 then
				morir(m, familia)
			end
		end,
		curar = function() end,
		mover = function(velocidad, duracion)
			m.empuje = plano(velocidad)
			m.empujeHasta = os.clock() + duracion
			if velocidad.Y > 30 then
				m.vuelo = os.clock() -- el cuerpo sube y cae; abajo se le puede seguir pegando
			end
		end,
	})
	m = {
		tipo = tipo, info = info, raiz = raiz, entidad = entidad, casa = casa, pos = casa, mira = Vector3.new(0, 0, 1),
		vida = info.vida, vidaMax = info.vida, vivo = true, objetivo = nil, paseo = casa, ocupado = 0, listo = 0, ataca = 0, golpes = 0,
		empuje = Vector3.zero, empujeHasta = 0, vuelo = -100, turno = 0, carga = nil, cargaHasta = 0, cargaTiempo = 1.1, cargados = {}, vistos = {}, vacio = 0, recupera = false,
	} :: Enemigo
	raiz.CFrame = CFrame.new(casa + Vector3.new(0, info.altura / 2, 0))
	raiz.Parent = carpeta
	table.insert(lista, m)
	return m
end

-- ¿Este jugador puede ser perseguido? No dentro del refugio; los jefes, en toda su arena y nada más;
-- los demás hasta cierta distancia de su casa, y más lejos si ya les pegó (nadie los vence de lejos sin que respondan).
local function valido(m: Enemigo, j: Player): Vector3?
	local p = Jugadores.posicion(j)
	if not p or Config.dentro(Config.Pueblo, p) then
		return nil
	end
	local jefe = m.info.jefe
	if jefe then
		return if Config.dentro(jefe.zona, p) then p else nil
	end
	return if plano(p - m.casa).Magnitude < m.info.correa + (if m.entidad.usos[j] then 60 else 0) then p else nil
end

local function buscar(m: Enemigo): (Player?, Vector3?)
	local actual = m.objetivo
	if actual then
		local p = valido(m, actual)
		if p then
			return actual, p
		end
		m.objetivo = nil
	end
	local mejor, mejorPos, mejorDist = nil :: Player?, nil :: Vector3?, m.info.alerta
	for _, j in Players:GetPlayers() do
		local p = valido(m, j)
		if p and (p - m.pos).Magnitude < mejorDist then
			mejor, mejorPos, mejorDist = j, p, (p - m.pos).Magnitude
		end
	end
	m.objetivo = mejor
	return mejor, mejorPos
end

-- Avanza sin atravesar paredes: si choca, resbala a un lado.
local function andar(m: Enemigo, dir: Vector3, distancia: number): boolean
	local altura = Vector3.new(0, 2.5, 0)
	local jefe = m.info.jefe
	for _, giro in { 0, 45, -45, 90, -90 } do
		local d = CFrame.Angles(0, math.rad(giro), 0):VectorToWorldSpace(dir)
		local choque = workspace:Raycast(m.pos + altura, d * (distancia + m.info.radio), Combate.rayos)
		if not choque then
			local nueva = m.pos + d * distancia
			if not Config.dentro(Config.Pueblo, nueva) and (not jefe or Config.dentro(jefe.zona, nueva)) then
				m.pos = nueva
				return true
			end
		end
	end
	return false
end

local function anunciar(m: Enemigo, gesto: string, segundos: number)
	Combate.efecto("gesto", m.pos, { raiz = m.raiz, gesto = gesto, dur = segundos })
end

-- Marca un círculo en el suelo y golpea ahí después de `aviso` segundos.
local function golpeAvisado(m: Enemigo, centro: Vector3, radio: number, aviso: number, dano: number, efecto: any)
	Combate.efecto("aviso", centro, { pos = centro, radio = radio, dur = aviso })
	task.delay(aviso, function()
		if not m.vivo or os.clock() < m.entidad.aturdido then
			return
		end
		Combate.efecto("explosion", centro, { pos = centro, familia = m.info.elemento or "Martillo", radio = radio, grande = radio > 10 })
		for _, b in Combate.enCirculo(m.entidad, centro + Vector3.new(0, 3, 0), radio - 1) do
			Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = efecto, duracion = 0.8, centro = centro })
		end
	end)
end

local function orbe(m: Enemigo, dir: Vector3, velocidad: number, dano: number, alcance: number)
	Combate.proyectil(m.entidad, m.pos + Vector3.new(0, 3, 0) + dir * m.info.radio, dir, velocidad, alcance, 1.5, m.info.elemento or "Hielo", 3, function(centro)
		Combate.efecto("explosion", centro, { pos = centro, familia = m.info.elemento, radio = 4, grande = false })
		for _, b in Combate.enCirculo(m.entidad, centro, 3) do
			Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, centro = centro })
		end
	end)
end

-- Marca una franja en el suelo y golpea a todo lo que siga dentro.
local function lineaAvisada(m: Enemigo, dir: Vector3, largo: number, ancho: number, aviso: number, dano: number, efecto: any, duracion: number?)
	local desde = m.pos
	Combate.efecto("avisoLinea", desde, { pos = desde, dir = dir, largo = largo, ancho = ancho, dur = aviso })
	task.delay(aviso, function()
		if not m.vivo then
			return
		end
		Combate.efecto("grieta", desde, { pos = desde, dir = dir, largo = largo, ancho = ancho, familia = m.info.elemento })
		for _, b in Combate.enLinea(m.entidad, desde + Vector3.new(0, 3, 0), dir, largo, ancho / 2 - 1) do
			Combate.golpear(m.entidad, b, dano, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = efecto, duracion = duracion or 0.8, direccion = dir })
		end
	end)
end

local function anilloOrbes(m: Enemigo, cuantos: number, velocidad: number)
	local giro = azar:NextNumber() * math.pi
	for i = 1, cuantos do
		if not m.vivo then
			return
		end
		local a = giro + i / cuantos * math.pi * 2
		orbe(m, Vector3.new(math.cos(a), 0, math.sin(a)), velocidad, m.info.dano * 0.6, 75)
	end
end

local function haciaJugador(m: Enemigo, pos: Vector3): Vector3
	local d = plano(pos - m.pos)
	return if d.Magnitude > 0.1 then d.Unit else m.mira
end

local function embestir(m: Enemigo, pos: Vector3, ahora: number, descanso: number)
	anunciar(m, "carga", 0.9)
	local dir = haciaJugador(m, pos)
	m.carga, m.mira = dir, dir
	m.cargados = {}
	m.cargaHasta = ahora + 0.9 + m.cargaTiempo
	m.ocupado = m.cargaHasta + descanso -- queda cansado: momento de atacar
	Combate.efecto("avisoLinea", m.pos, { pos = m.pos, dir = dir, largo = 65, ancho = 16, dur = 0.9 })
end

-- Un círculo bajo cada jugador y otros al azar por la arena.
local function circulosBajoTodos(m: Enemigo, radio: number, aviso: number, efecto: any, extras: number)
	for _, j in Players:GetPlayers() do
		local p = valido(m, j)
		if p then
			golpeAvisado(m, Vector3.new(p.X, 0, p.Z), radio, aviso, m.info.dano * 1.2, efecto)
		end
	end
	for _ = 1, extras do
		local a, d = azar:NextNumber() * math.pi * 2, azar:NextNumber(10, 60)
		golpeAvisado(m, m.casa + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), radio, aviso, m.info.dano * 1.2, efecto)
	end
end

type Ataque = (m: Enemigo, pos: Vector3, ahora: number, furia: boolean) -> ()
-- Se usan en orden; el último de cada jefe sólo aparece con menos de media vida.
local ATAQUES: { [string]: { Ataque } } = {
	JefePiedra = {
		function(m, _, ahora) -- puñetazo al suelo
			anunciar(m, "golpe", 1)
			golpeAvisado(m, m.pos, 24, 1, m.info.dano, "empujar")
			m.ocupado = ahora + 1.4
		end,
		function(m, pos, ahora, furia) -- embestida: esquívala hacia un lado
			embestir(m, pos, ahora, if furia then 0.8 else 1.6)
		end,
		function(m, _, ahora, furia) -- anillo de runas: pasa por los huecos
			anunciar(m, "orbes", 0.8)
			m.ocupado = ahora + 1.4
			task.delay(0.8, anilloOrbes, m, if furia then 14 else 10, 32)
		end,
		function(m, _, ahora) -- los sellos del suelo despiertan
			anunciar(m, "alzar", 1.2)
			m.ocupado = ahora + 2
			circulosBajoTodos(m, 13, 1.2, "elevar", 4)
		end,
	},
	JefeFaraon = {
		function(m, pos, ahora, furia) -- abanico de calaveras
			anunciar(m, "orbes", 0.7)
			local rafagas = if furia then 3 else 2
			m.ocupado = ahora + 0.8 + rafagas * 0.5
			for r = 1, rafagas do
				task.delay(0.2 + r * 0.5, function()
					if not m.vivo then
						return
					end
					local _, p = buscar(m)
					local dir = haciaJugador(m, p or pos)
					for k = -2, 2 do
						orbe(m, CFrame.Angles(0, math.rad(k * 16 + (r % 2) * 8), 0):VectorToWorldSpace(dir), 40, m.info.dano * 0.6, 80)
					end
				end)
			end
		end,
		function(m, pos, ahora) -- vendas que atrapan en línea recta
			anunciar(m, "senalar", 0.8)
			m.ocupado = ahora + 1.3
			local dir = haciaJugador(m, pos)
			m.mira = dir
			for k = -1, 1 do
				lineaAvisada(m, CFrame.Angles(0, math.rad(k * 32), 0):VectorToWorldSpace(dir), 75, 9, 0.8, m.info.dano, "congelar", 1)
			end
		end,
		function(m, _, ahora, furia) -- la plaga te persigue: no dejes de moverte
			anunciar(m, "alzar", 0.8)
			local veces = if furia then 5 else 4
			m.ocupado = ahora + 1 + veces * 0.45
			for v = 1, veces do
				task.delay(v * 0.45, function()
					if m.vivo then
						circulosBajoTodos(m, 9, 0.75, "lento", 0)
					end
				end)
			end
		end,
		function(m, _, ahora) -- juicio: aparece en el centro y libera todas las almas
			anunciar(m, "alzar", 1.4)
			Combate.efecto("explosion", m.pos, { pos = m.pos + Vector3.new(0, 3, 0), familia = "Maldicion", radio = 12, grande = true })
			m.pos = m.casa
			m.ocupado = ahora + 3
			golpeAvisado(m, m.casa, 20, 1.4, m.info.dano * 1.3, "empujar")
			for v = 0, 2 do
				task.delay(1.5 + v * 0.5, anilloOrbes, m, 12, 30)
			end
		end,
	},
	JefeGuerra = {
		function(m, pos, ahora, furia) -- combo de espadazos avanzando
			local golpes = if furia then 4 else 3
			m.ocupado = ahora + golpes * 0.75 + 0.5
			for g = 1, golpes do
				task.delay((g - 1) * 0.75, function()
					if not m.vivo then
						return
					end
					local _, p = buscar(m)
					local dir = haciaJugador(m, p or pos)
					m.mira = dir
					andar(m, dir, 6)
					anunciar(m, if g % 2 == 1 then "tajo" else "tajoInverso", 0.6)
					golpeAvisado(m, m.pos + dir * 11, 14, 0.6, m.info.dano * 0.8, nil)
				end)
			end
		end,
		function(m, pos, ahora, furia) -- carga con la espada
			embestir(m, pos, ahora, if furia then 0.3 else 1.2)
		end,
		function(m, _, ahora, furia) -- clava la espada: grietas de fuego en todas direcciones
			anunciar(m, "clavar", 1.1)
			m.ocupado = ahora + 1.8
			local n = if furia then 8 else 6
			local giro = azar:NextNumber() * math.pi
			for i = 1, n do
				local a = giro + i / n * math.pi * 2
				lineaAvisada(m, Vector3.new(math.cos(a), 0, math.sin(a)), 72, 10, 1.1, m.info.dano, "empujar")
			end
		end,
		function(m, _, ahora) -- eclipse
			anunciar(m, "alzar", 1.3)
			m.ocupado = ahora + 2.8
			circulosBajoTodos(m, 13, 1.3, "aturdir", 6)
			task.delay(1.4, function()
				if m.vivo then
					circulosBajoTodos(m, 11, 0.9, nil, 5)
				end
			end)
		end,
	},
}

local function ataqueJefe(m: Enemigo, pos: Vector3, ahora: number)
	local ataques = ATAQUES[m.tipo]
	local furia = m.vida < m.vidaMax * 0.5
	local cuantos = if furia then #ataques else #ataques - 1
	m.turno = m.turno % cuantos + 1
	if m.turno == 1 and m.info.alcance < 30 and plano(pos - m.pos).Magnitude > 30 then
		m.turno = 2 -- está lejos: mejor embestir
	end
	ataques[m.turno](m, pos, ahora, furia)
	m.listo = m.ocupado + (if furia then 0.5 else 1.1)
end

local function vigilarArena(m: Enemigo, dt: number)
	local hay, peleadores = false, 0
	for _, j in Players:GetPlayers() do
		if valido(m, j) then
			hay = true
			peleadores += if m.entidad.usos[j] then 1 else 0
			if not m.vistos[j] then
				m.vistos[j] = true
				local jefe = m.info.jefe
				local e = Jugadores.estado(j)
				if jefe and e then
					Jugadores.aviso(j, `{jefe.icono} {m.info.nombre} despierta…`, "mal")
					if e.partida.nivel < jefe.nivel then
						Jugadores.aviso(j, `Es muy fuerte: se recomienda nivel {jefe.nivel}`, "mal")
					end
				end
			end
		end
	end
	-- Cada persona más que pelea (ya le pegó y sigue aquí) le da vida; si se va, la pierde. La fracción que le queda no cambia.
	if hay then
		local vidaMax = math.floor(m.info.vida * (1 + math.max(0, peleadores - 1) * Config.Jefe.VidaPorJugadorExtra) + 0.5)
		if vidaMax ~= m.vidaMax then
			m.vida *= vidaMax / m.vidaMax
			m.vidaMax = vidaMax
			m.raiz:SetAttribute("VidaMax", m.vidaMax)
			m.raiz:SetAttribute("Vida", math.ceil(m.vida))
		end
	end
	m.vacio = if hay then 0 else m.vacio + dt
	local recupera = m.vacio > Config.Jefe.EsperaCura and m.vida < m.vidaMax
	if recupera then
		m.vida = math.min(m.vidaMax, m.vida + m.vidaMax * Config.Jefe.CuraPorSegundo * dt)
		m.raiz:SetAttribute("Vida", math.ceil(m.vida))
		if not m.recupera then
			for j in m.entidad.usos do
				if j.Parent then
					Jugadores.aviso(j, `{m.info.nombre} recupera fuerzas: ¡vuelve a su arena!`, "mal")
				end
			end
		end
	end
	m.recupera = recupera
	if m.vacio > Config.Jefe.ReinicioSinJugadores and (m.vida < m.vidaMax or next(m.vistos)) then
		m.vistos, m.entidad.usos, m.turno = {}, {}, 0
		m.vidaMax = m.info.vida
		m.vida = m.vidaMax
		m.pos = m.casa
		m.raiz:SetAttribute("VidaMax", m.vidaMax)
		m.raiz:SetAttribute("Vida", m.vida)
	end
end

-- ¿Le toca pegar? Nunca se te echa encima el campamento completo.
local function leToca(m: Enemigo, ahora: number): boolean
	local otros = 0
	for _, o in lista do
		if o ~= m and o.objetivo == m.objetivo and ahora < o.ataca and not o.info.jefe then
			otros += 1
		end
	end
	return otros < A_LA_VEZ
end

local function atacarChico(m: Enemigo, pos: Vector3, ahora: number)
	local info = m.info
	m.golpes += 1
	m.listo = ahora + info.espera * azar:NextNumber(0.9, 1.25)
	local orbes = info.orbes
	if not orbes then -- de cerca
		local tarda, ancho = info.tarda or 0.6, info.barrido or 6
		anunciar(m, "golpe", tarda)
		golpeAvisado(m, m.pos + m.mira * (ancho - 1), ancho, tarda, info.dano, info.efecto)
		m.ocupado, m.ataca = ahora + tarda + 0.35, ahora + tarda + 0.5
		return
	end
	if info.suelo and m.golpes % 2 == 0 then
		anunciar(m, "suelo", 1)
		m.ocupado, m.ataca = ahora + 1.1, ahora + 1.1
		golpeAvisado(m, Vector3.new(pos.X, 0, pos.Z), 7, 1, info.dano, "quemar")
		return
	end
	anunciar(m, "orbes", 0.6)
	m.ocupado, m.ataca = ahora + 0.7, ahora + 1
	local dir = m.mira
	task.delay(0.6, function()
		if m.vivo and os.clock() > m.entidad.aturdido then
			for k = 1, orbes do
				orbe(m, CFrame.Angles(0, math.rad((k - (orbes + 1) / 2) * 15), 0):VectorToWorldSpace(dir), 45, info.dano, 60)
			end
		end
	end)
end

-- Que no se encimen unos con otros.
local function separar(m: Enemigo)
	for i, o in lista do
		if o ~= m and not o.info.jefe then
			local fuera, junto = plano(m.pos - o.pos), (m.info.radio + o.info.radio) * 0.85
			local d = fuera.Magnitude
			if d < junto then
				andar(m, if d > 0.05 then fuera.Unit else Vector3.new(math.cos(i), 0, math.sin(i)), (junto - d) * 0.3)
			end
		end
	end
end

local function pensar(m: Enemigo, dt: number, ahora: number)
	local jefe = m.info.jefe
	if jefe then
		vigilarArena(m, dt)
	end
	if ahora < m.empujeHasta then
		andar(m, if m.empuje.Magnitude > 0.1 then m.empuje.Unit else m.mira, m.empuje.Magnitude * dt)
	end
	if ahora < m.entidad.aturdido then
		return
	end
	local rapidez = m.info.velocidad * (if ahora < m.entidad.lento then 0.5 else 1)

	-- embestida del jefe en curso
	local carga = m.carga
	if carga and jefe then
		if ahora > m.cargaHasta then
			m.carga = nil
		elseif ahora > m.cargaHasta - m.cargaTiempo then
			local antes = m.pos
			local nueva = m.pos + carga * 58 * dt
			if workspace:Raycast(m.pos + Vector3.new(0, 2.5, 0), carga * (58 * dt + m.info.radio), Combate.rayos) then
				m.carga = nil -- se estrelló contra algo: queda atontado y es el momento de pegarle
				Combate.efecto("explosion", m.pos, { pos = m.pos + carga * m.info.radio + Vector3.new(0, 3, 0), familia = m.info.elemento, radio = 8, grande = false })
			elseif Config.dentro(jefe.zona, nueva + carga * 8) then
				m.pos = nueva
			end
			for _, b in Combate.enCirculo(m.entidad, antes + Vector3.new(0, 3, 0), 9) do
				if b.jugador and not m.cargados[b] then
					if Combate.golpear(m.entidad, b, m.info.dano * 1.3, { familia = m.info.elemento, rareza = 1, fuerza = 1, efecto = "empujar", centro = m.pos }) > 0 then
						m.cargados[b] = true
					end
				end
			end
		end
		return
	end
	if ahora < m.ocupado then
		return
	end

	local _, pos = buscar(m)
	if pos then
		local hacia = plano(pos - m.pos)
		local d = hacia.Magnitude
		if d > 0.1 then
			m.mira = hacia.Unit
		end
		if jefe then
			if ahora > m.listo then
				ataqueJefe(m, pos, ahora)
			elseif d > 12 then
				andar(m, m.mira, rapidez * dt)
			end
		elseif d < m.info.alcance and ahora > m.listo and leToca(m, ahora) then
			atacarChico(m, pos, ahora)
		elseif m.info.orbes then -- guarda su distancia
			if d > m.info.alcance * 0.8 then
				andar(m, m.mira, rapidez * dt)
			elseif d < 16 then
				andar(m, -m.mira, rapidez * dt)
			end
		elseif d > m.info.alcance * 0.7 then
			andar(m, m.mira, math.min(rapidez * dt, d))
		end
		return
	end

	-- sin objetivo: vuelve a casa curándose y pasea
	if m.vida < m.vidaMax and not jefe then
		m.vida = math.min(m.vidaMax, m.vida + m.vidaMax * 0.1 * dt)
		m.raiz:SetAttribute("Vida", math.ceil(m.vida))
		if m.vida >= m.vidaMax then
			m.entidad.usos = {}
		end
	end
	local hacia = plano(m.paseo - m.pos)
	if hacia.Magnitude < 2 or not andar(m, hacia.Unit, rapidez * 0.5 * dt) then
		if jefe then
			m.paseo = m.casa
		else
			local a, d = azar:NextNumber() * math.pi * 2, azar:NextNumber(0, 6) -- no se aleja de su campamento
			m.paseo = m.casa + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		end
		m.ocupado = ahora + azar:NextNumber(0.5, 2.5)
	else
		m.mira = hacia.Unit
	end
end

function Enemigos.iniciar(mapa: Mapa.Datos)
	for _, punto in mapa.enemigos do
		crear(punto.tipo, punto.pos)
	end
	local acumulado = 0
	RunService.Heartbeat:Connect(function(dt)
		acumulado += dt
		if acumulado < 0.05 then
			return -- 20 veces por segundo bastan; el cliente suaviza
		end
		local paso = math.min(acumulado, 0.2)
		acumulado = 0
		local ahora = os.clock()
		-- los enemigos sin nadie cerca no gastan nada
		local cerca = {}
		for _, j in Players:GetPlayers() do
			local p = Jugadores.posicion(j)
			if p then
				table.insert(cerca, p)
			end
		end
		for i = #lista, 1, -1 do
			local m = lista[i]
			local activo = m.info.jefe ~= nil
			for _, p in cerca do
				activo = activo or (p - m.pos).Magnitude < 170
			end
			if activo and m.vivo then
				pensar(m, paso, ahora)
				if not m.info.jefe then
					separar(m)
				end
				local t = (ahora - m.vuelo) / VUELO
				local alto = if t < 1 then 4 * ALTURA_VUELO * t * (1 - t) else 0
				local centro = m.pos + Vector3.new(0, m.info.altura / 2 + alto, 0)
				local cf = CFrame.lookAt(centro, centro + m.mira)
				if m.raiz.CFrame ~= cf then
					m.raiz.CFrame = cf
				end
			end
		end
	end)
end

return Enemigos
