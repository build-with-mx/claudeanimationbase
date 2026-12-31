--!strict
-- Los enemigos chicos (en campamentos) y los jefes: aquí piensan; cómo ataca cada jefe está en Jefes. El servidor sólo mueve una pieza invisible por enemigo;
-- cada cliente dibuja y anima el cuerpo (menos red y movimiento más suave).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)
local Cortinas = require(script.Parent.Cortinas)
local Jugadores = require(script.Parent.Jugadores)
local Mapa = require(script.Parent.Mapa)
local Tacticas = require(script.Parent.Tacticas)
local Jefes = require(script.Parent.Jefes)

type Enemigo = Tacticas.Enemigo
local plano, valido, buscar, andar = Tacticas.plano, Tacticas.valido, Tacticas.buscar, Tacticas.andar
local anunciar, golpeAvisado, orbe = Tacticas.anunciar, Tacticas.golpeAvisado, Tacticas.orbe

local Enemigos = {}
local lista: { Enemigo } = {}
local azar = Random.new()
local VUELO, ALTURA_VUELO = 0.7, 9 -- lo que tarda en caer y hasta dónde sube un enemigo que levantan
local A_LA_VEZ = 2 -- de un campamento entero, cuántos te pueden atacar en el mismo instante: los demás te rodean y esperan
local TANDA = 1.6 -- segundos que dura ese instante: el hueco para pegarles entre un golpe y otro
local AIRE = 1.2 -- cuánto espacio se dejan entre ellos, contra lo que miden
local SUBE = 18 -- studs por segundo que sube o baja al pisar una loma: un escalón de 2, en un décimo de segundo
local TREPADO = 6.5 -- a quien está parado más arriba que esto ya no lo alcanzan con las manos…
local TECHO = 14.5 -- …y un jefe, con nada
local NOTA = 1.25 -- desde cuánto más le aguanta a alguien por su nivel se lo dice al entrar
local carpeta = Instance.new("Folder")
carpeta.Name = "Enemigos"
carpeta.Parent = workspace

local crear: (string, Vector3) -> Enemigo
local jefesPorVolver: { [string]: { casa: Vector3 } } = {} -- jefe vencido -> dónde vuelve a aparecer

function Enemigos.lista(): { Enemigo }
	return lista
end

-- Lo que se lleva cada quien que peleó: monedas y experiencia (para él y para las reliquias que usó).
local function pagar(m: Enemigo, j: Player, usos: { [string]: number })
	local e = Jugadores.estado(j)
	local nivel = if e and Config.Jefe.PremioCrece then e.partida.nivel else 1
	local exp = math.floor(m.info.exp * Config.crece(m.tipo, nivel, "exp") + 0.5)
	Jugadores.ganarMonedas(j, m.info.monedas * Config.crece(m.tipo, nivel, "monedas"))
	Jugadores.darExp(j, exp)
	Jugadores.expVictoria(j, exp * Config.Reliquia.ExpPorVictoria, usos)
end

type Peleador = { jugador: Player, usos: { [string]: number }, dano: number, sobrado: boolean }

-- Un jefe reparte entre quienes le quitaron lo mínimo. Cada quien sortea lo suyo, y entre varios pesa el daño que hizo:
-- el que más (sin ir sobrado de nivel) es el mejor de la ronda.
local function repartir(m: Enemigo, nivelJefe: number)
	local peleadores: { Peleador } = {}
	local total = 0
	for j, usos in m.entidad.usos do
		local dano = 0
		for _, vida in usos do
			dano += vida
		end
		local e = Jugadores.estado(j)
		if not j.Parent or not e then
			continue
		elseif dano >= m.vidaMax * Config.Jefe.DanoMinimoParaPremio then
			local sobrado = e.partida.nivel > nivelJefe + Config.Jefe.NivelDeMas
			table.insert(peleadores, { jugador = j, usos = usos, dano = dano, sobrado = sobrado })
			total += dano
		else -- que sepa por qué no le tocó nada
			Jugadores.aviso(j, `Sin premio esta vez · Hay que quitarle al jefe al menos {Config.Jefe.DanoMinimoParaPremio * 100}% de su vida`, "nivel")
		end
	end
	table.sort(peleadores, function(a: Peleador, b: Peleador)
		return a.dano > b.dano
	end)
	local mejor: Peleador? = nil
	if #peleadores > 1 then
		for i, x in peleadores do
			if not x.sobrado then
				mejor = x
				table.remove(peleadores, i)
				table.insert(peleadores, 1, x) -- en la lista de la ronda va primero
				break
			end
		end
	end
	for lugar, x in peleadores do
		local j = x.jugador
		local merito = Botin.merito(x.dano / total, #peleadores, x == mejor, x.sobrado)
		if #peleadores > 1 then -- antes de los premios: que salga primero
			Remotos.Ronda:FireClient(j, {
				lugar = lugar, de = #peleadores, parte = x.dano / total, suerte = Jugadores.suerte(j, merito),
				mejor = if mejor then mejor.jugador.DisplayName else "", sobrado = x.sobrado,
			})
		end
		pagar(m, j, x.usos)
		Jugadores.premioJefe(j, m.tipo, merito, x == mejor)
		Jugadores.hizo(j, "vence", m.tipo, x.usos)
	end
end

-- Lo que un jefe se lleva en su segunda fase (Obra.suya): deja de estorbar, y vuelve cuando la pelea vuelve a empezar.
local suyas: { [string]: { { p: BasePart, firme: boolean } } } = {}
local function acomodar(tipo: string, estan: boolean)
	for _, x in suyas[tipo] or {} do
		x.p.CanCollide, x.p.CanQuery = estan and x.firme, estan and x.firme
		for _, l in x.p:GetDescendants() do -- si tenía fuego, se apaga
			if l:IsA("Light") then
				l.Enabled = estan
			elseif l:IsA("ParticleEmitter") then
				l.Enabled = estan
			elseif l:IsA("Fire") then
				l.Enabled = estan
			end
		end
	end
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
	m.raiz:SetAttribute("Caida", if familia and familia == m.entidad.despierto then familia .. "+" else familia or "Espada") -- con "+", en el segundo color de la reliquia
	task.delay(0.5, m.raiz.Destroy, m.raiz) -- da tiempo a que todos vean cómo cayó
	local jefe = m.info.jefe
	if jefe then
		Cortinas.abrir(m.tipo)
		repartir(m, jefe.nivel)
	else
		for j, usos in m.entidad.usos do
			if j.Parent then
				pagar(m, j, usos)
				Jugadores.mision(j, "cazar")
				Jugadores.hizo(j, "vence", m.tipo, usos)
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
	local espera = { casa = m.casa }
	jefesPorVolver[m.tipo] = espera
	carpeta:SetAttribute("Vuelve_" .. m.tipo, workspace:GetServerTimeNow() + m.info.reaparece) -- para decirle a quien llegue cuánto falta
	task.delay(m.info.reaparece, function()
		if jefesPorVolver[m.tipo] == espera then -- si lo despertaron antes y volvió a caer, la que cuenta es la espera nueva
			Enemigos.despertar(m.tipo)
		end
	end)
end

-- Si ese jefe está vencido, vuelve ya.
function Enemigos.despertar(tipo: string)
	local espera = jefesPorVolver[tipo]
	if espera then
		jefesPorVolver[tipo] = nil
		crear(tipo, espera.casa)
	end
end
function Enemigos.revivir() -- todos (lo usa la pestaña de pruebas)
	for tipo in table.clone(jefesPorVolver) do
		Enemigos.despertar(tipo)
	end
end

function crear(tipo: string, casa: Vector3): Enemigo
	local info = Config.Enemigos[tipo]
	acomodar(tipo, true)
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
		nombre = tipo, jugador = nil, radio = info.radio, pesado = info.jefe ~= nil, jefe = if info.jefe then tipo else nil, arena = if info.jefe then info.jefe.zona else nil, cortina = if info.jefe then info.jefe.cortina else nil,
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
			m.ultima = familia or m.ultima -- si lo remata la mascota de alguien, cae como lo venían golpeando
			m.vida -= quitada
			m.raiz:SetAttribute("Vida", math.ceil(m.vida))
			if m.vida <= 0 then
				morir(m, m.ultima)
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
		tipo = tipo, info = info, raiz = raiz, entidad = entidad, casa = casa, pos = casa, mira = if info.jefe then info.jefe.mira else Vector3.new(0, 0, 1), -- un jefe espera viendo hacia su entrada
		vida = info.vida, vidaMax = info.vida, vivo = true, objetivo = nil, paseo = casa, ocupado = 0, listo = 0, ataca = 0, golpes = 0, persigue = 0, callado = 0,
		empuje = Vector3.zero, empujeHasta = 0, vuelo = -100, turno = 0, carga = nil, cargaHasta = 0, cargaTiempo = 1.1, cargaVel = 58, cargaAncho = 16, cargados = {}, vistos = {}, vacio = 0, recupera = false,
		fase = 1, pelea = 0, altos = {}, ritmo = 1, base = 0, desde = 0, sobra = 0, acoso = 0, huellas = {},
	} :: Enemigo
	raiz.CFrame = CFrame.lookAlong(casa + Vector3.new(0, info.altura / 2, 0), m.mira)
	raiz.Parent = carpeta
	if info.jefe then
		carpeta:SetAttribute("Vuelve_" .. tipo, nil)
	end
	table.insert(lista, m)
	return m
end

local function ataqueJefe(m: Enemigo, pos: Vector3, ahora: number)
	local plan = Jefes[m.tipo]
	local furia = m.fase == 2 or m.vida < m.vidaMax * 0.5
	local cambia = furia and m.fase == 1 and plan.cambio ~= nil
	local ritmo = (m.info.jefe and m.info.jefe.ritmo) or Config.Jefe.Ritmo
	local apura = Config.Jefe.Apura
	m.sobra = Tacticas.sobran(m)
	local suyo, vivo = if furia then ritmo.Furia else ritmo.Calma, if furia then apura.Furia else apura.Calma
	Tacticas.acelera(m, if cambia then 1 else suyo + math.max(0, vivo - suyo) * m.sobra) -- transformarse lo hace con calma
	if cambia and plan.cambio then
		m.fase, m.turno = 2, 0
		plan.cambio(m, ahora)
		acomodar(m.tipo, false)
	else
		local ataques = if furia then plan.furia else plan.calma
		m.turno = m.turno % #ataques + 1
		local llega = if furia then plan.acercarseFuria or plan.acercarse else plan.acercarse
		if m.turno == 1 and llega and plano(pos - m.pos).Magnitude > 30 then
			m.turno = llega
		end
		ataques[m.turno](m, pos, ahora, furia)
	end
	m.listo = m.ocupado + Tacticas.descanso(m, furia)
end

-- Cuánto lleva alguien parado a más de `alto` sobre el piso del enemigo. De un salto no cuenta, pero brincar allá arriba no borra la cuenta.
local function trepado(m: Enemigo, j: Player, pos: Vector3, alto: number, dt: number): number
	if Relieve.aplana(pos).Y - 3 <= Relieve.aplana(m.casa).Y + alto then -- en una loma no está trepado: hasta ahí sí llegan
		m.altos[j] = nil
	elseif workspace:Raycast(pos, Vector3.new(0, -4.5, 0), Combate.pisos) then
		m.altos[j] = (m.altos[j] or 0) + dt
	end
	return m.altos[j] or 0
end

local function vigilarArena(m: Enemigo, dt: number, ahora: number)
	local hay, suma, mayor = false, 0, 0
	local pide = if m.info.jefe then m.info.jefe.nivel else 1
	local dormia = next(m.vistos) == nil
	local cerro, estrena = Cortinas.vigilar(m, dt)
	if cerro then -- se acaba de cerrar su entrada: ahora sí empieza la pelea
		m.ocupado = math.max(m.ocupado, ahora + Config.Cortina.Alerta + 0.3)
		m.respiro = if estrena then Config.Cortina.Respiro else 0
		m.despierta = if dormia or m.despierta then ahora + Config.Cortina.Alerta else nil -- si el primero cayó antes de despertarlo, le toca al que sigue
	end
	local cerrada = Cortinas.cerrada(m.tipo)
	for _, j in Players:GetPlayers() do
		local pos = valido(m, j)
		if pos then
			if trepado(m, j, pos, TECHO, dt) > 0.8 then -- desde arriba no se vale: lo baja al centro de su arena
				m.altos[j] = 0
				local e, baja = Jugadores.estado(j), plano(m.casa - pos)
				if e and e.entidad.mover and baja.Magnitude > 1 then
					e.entidad.mover(baja.Unit * 60, 0.45)
					Jugadores.aviso(j, `{m.info.nombre} te baja de ahí: ¡pelea de frente!`, "mal", "trepado")
				end
			end
			hay = true
			local pelea = if m.entidad.usos[j] then Jugadores.estado(j) else nil
			if pelea then -- cuánto pesa cada quien que ya le pegó: 1 con el nivel que pide el jefe, y menos mientras más le falte
				local peso = math.min(1, pelea.partida.nivel / pide)
				suma += peso
				mayor = math.max(mayor, peso)
			end
			if cerrada and not m.vistos[j] then
				m.vistos[j] = true
				local jefe = m.info.jefe
				local e = Jugadores.estado(j)
				if jefe and e and e.partida.nivel < jefe.nivel then
					Jugadores.aviso(j, `{m.info.nombre} es muy fuerte: se recomienda nivel {jefe.nivel}`, "mal")
				elseif e and Config.crece(m.tipo, e.partida.nivel, "vida") >= NOTA then
					Jugadores.aviso(j, `{m.info.nombre} siente tu nivel: contra ti pelea más fuerte`, "mal")
				end
			end
		end
	end
	if m.despierta and ahora >= m.despierta and hay and cerrada then
		m.despierta = nil
		local alerta = Jefes[m.tipo].alerta
		if alerta then
			alerta(m, ahora)
		end
		m.raiz:SetAttribute("Despierto", true) -- quien llegue a media pelea ya no lo encuentra dormido
		m.ocupado += m.respiro or 0
		m.respiro = 0
	end
	-- Cada persona más que pelea (ya le pegó y sigue aquí) le da vida según su nivel: venir a ayudar nunca le estorba a quien ayudas.
	-- Si se va, la pierde. La fracción que le queda no cambia.
	if hay then
		local vidaMax = math.floor(m.info.vida * (1 + (suma - mayor) * Config.Jefe.VidaPorJugadorExtra) + 0.5)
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
	-- También si ya se curó solo: quien le pegó una vez y se fue no puede cobrar cuando otros lo venzan más tarde.
	if m.vacio > Config.Jefe.ReinicioSinJugadores and (m.vida < m.vidaMax or next(m.vistos) or next(m.entidad.usos)) then
		m.vistos, m.entidad.usos, m.turno, m.carga, m.ocupado, m.despierta = {}, {}, 0, nil, 0, nil
		m.fase = 1
		m.pelea += 1 -- lo que dejó a medias ya no pega
		Tacticas.acelera(m, 1)
		m.raiz:SetAttribute("Fase", 1)
		m.raiz:SetAttribute("Despierto", nil)
		acomodar(m.tipo, true)
		m.vidaMax = m.info.vida
		m.vida = m.vidaMax
		m.pos = m.casa
		m.raiz:SetAttribute("VidaMax", m.vidaMax)
		m.raiz:SetAttribute("Vida", m.vida)
		local vuelve = Jefes[m.tipo].vuelve
		if vuelve then
			vuelve(m)
		end
	end
end

-- ¿Le toca pegar? Nunca se te echa encima el campamento completo. El que manda (el que tiene trucos) va primero: los suyos le guardan lugar.
local function leToca(m: Enemigo, ahora: number): boolean
	local otros = 0
	for _, o in lista do
		if o ~= m and o.vivo and o.objetivo == m.objetivo and not o.info.jefe then
			local espera = o.info.trucos ~= nil and m.info.trucos == nil and ahora > o.listo and plano(o.pos - m.pos).Magnitude < 40
			if ahora < o.ataca or espera then
				otros += 1
			end
		end
	end
	return otros < A_LA_VEZ
end

-- Hacia dónde tirarle a quien está trepado: lo que vuela sigue el terreno, así que se apunta como si todo fuera parejo.
local function haciaArriba(m: Enemigo, pos: Vector3): Vector3
	return (Relieve.aplana(pos) - Relieve.aplana(m.pos) - Vector3.new(0, 3, 0)).Unit
end

-- De cerca. Los que muerden se avientan al final del aviso: mucho con el salto, poco con la dentellada y el zarpazo (sus tres maneras, por turnos).
local SALTOS, VUELA = { 1, 0.4, 0.4 }, 0.2
local function golpear(m: Enemigo, pos: Vector3, ahora: number)
	local info = m.info
	local tarda, ancho = info.tarda or 0.6, info.barrido or 6
	local cual: number? = nil
	local salta = 0
	if info.salta then
		local turno = (m.golpes - 1) % #SALTOS + 1
		cual = turno
		salta = math.clamp(plano(pos - m.pos).Magnitude - 4, 0, info.salta * SALTOS[turno])
	end
	anunciar(m, "golpe", tarda, { cual = cual })
	golpeAvisado(m, m.pos + m.mira * (salta + ancho - 1), ancho, tarda, info.dano, info.efecto)
	if salta > 0 then
		Tacticas.luego(m, tarda - VUELA, function()
			if os.clock() > m.entidad.aturdido then
				m.empuje, m.empujeHasta = m.mira * (salta / VUELA), os.clock() + VUELA
			end
		end)
	end
	m.ocupado, m.ataca = ahora + tarda + 0.35, ahora + TANDA
end

-- El aullido del Alfa: escarcha todo a su alrededor y le echa encima a los suyos. Mientras aúlla no se defiende.
local AULLA, ALREDEDOR, MANADA = 1, 13, 30
local function aullar(m: Enemigo, ahora: number)
	anunciar(m, "aullido", AULLA)
	golpeAvisado(m, m.pos, ALREDEDOR, AULLA, m.info.dano * 0.8, "lento", true)
	m.ocupado, m.ataca = ahora + AULLA + 0.8, ahora + TANDA
	for _, o in lista do
		if o ~= m and o.info.salta and not o.objetivo and plano(o.casa - m.casa).Magnitude < MANADA then
			o.objetivo = m.objetivo
		end
	end
end
-- Se avienta corriendo. No sólo cuando le toca: también si lleva un rato detrás de ti y no te dejas alcanzar.
local EMBISTE, SE_CANSA = { vel = 46, largo = 34, ancho = 9 }, 2
local function embestirte(m: Enemigo, pos: Vector3, ahora: number)
	Tacticas.embestir(m, pos, ahora, 0.9, EMBISTE)
	m.ataca, m.persigue = m.cargaHasta, 0
	m.listo = math.max(m.listo, m.ocupado)
end
-- «¡Te vi!»: el primero de la manada que te descubre se planta y gruñe; los demás ya vienen corriendo.
local TE_VE, CALLAN = 0.5, 12
local function grunir(m: Enemigo, pos: Vector3, ahora: number)
	m.persigue = 0
	if ahora < m.callado then
		return
	end
	for _, o in lista do
		if o.info.salta and plano(o.casa - m.casa).Magnitude < MANADA then
			o.callado = ahora + CALLAN
		end
	end
	m.mira = Tacticas.haciaJugador(m, pos)
	anunciar(m, "alerta", TE_VE)
	m.ocupado = ahora + TE_VE
end

local function atacarChico(m: Enemigo, pos: Vector3, ahora: number, arriba: boolean)
	local info = m.info
	m.golpes += 1
	m.listo = ahora + info.espera * azar:NextNumber(0.9, 1.25)
	local orbes = info.orbes
	if not orbes then
		local truco = if info.trucos then info.trucos[(m.golpes - 1) % #info.trucos + 1] else "golpe"
		if truco == "carga" then
			embestirte(m, pos, ahora)
		elseif truco == "aullido" then
			aullar(m, ahora)
		else
			golpear(m, pos, ahora)
		end
		return
	end
	if info.suelo and m.golpes % 2 == 0 and not arriba then
		anunciar(m, "suelo", 1)
		m.ocupado, m.ataca = ahora + 1.1, ahora + TANDA
		golpeAvisado(m, Vector3.new(pos.X, Relieve.piso(pos.X, pos.Z), pos.Z), 7, 1, info.dano, "quemar")
		return
	end
	anunciar(m, "orbes", 0.6)
	m.ocupado, m.ataca = ahora + 0.7, ahora + TANDA
	local dir = if arriba then haciaArriba(m, pos) else m.mira
	task.delay(0.6, function()
		if m.vivo and os.clock() > m.entidad.aturdido then
			for k = 1, orbes do
				orbe(m, CFrame.Angles(0, math.rad((k - (orbes + 1) / 2) * 15), 0):VectorToWorldSpace(dir), 45, info.dano, 60)
			end
		end
	end)
end

-- A quien se le trepa donde no llega, le avienta una piedra (o lo suyo).
local function apedrear(m: Enemigo, j: Player, ahora: number)
	m.golpes += 1
	m.listo = ahora + m.info.espera * azar:NextNumber(0.9, 1.25)
	m.ocupado, m.ataca = ahora + 0.9, ahora + 1
	anunciar(m, "golpe", 0.6, if m.info.salta then { cual = 2 } else nil)
	task.delay(0.6, function()
		local pos = Jugadores.posicion(j)
		if pos and m.vivo and os.clock() > m.entidad.aturdido then
			orbe(m, haciaArriba(m, pos), 62, m.info.dano * 0.8, 70, m.info.lanza or "PIEDRA")
		end
	end)
end

-- Que no se encimen unos con otros.
local function separar(m: Enemigo)
	for i, o in lista do
		if o ~= m and not o.info.jefe then
			local fuera, junto = plano(m.pos - o.pos), (m.info.radio + o.info.radio) * AIRE
			local d = fuera.Magnitude
			if d < junto then
				andar(m, if d > 0.05 then fuera.Unit else Vector3.new(math.cos(i), 0, math.sin(i)), (junto - d) * 0.3)
			end
		end
	end
end

-- Al perseguirte no hacen fila ni bola: cada uno busca su hueco a tu alrededor. Regresa hacia dónde ladearse (cero si ya cabe).
local function rodear(m: Enemigo, pos: Vector3): Vector3
	local mio, giro = plano(m.pos - pos), 0
	for _, o in lista do
		if o ~= m and o.vivo and o.objetivo == m.objetivo and not o.info.jefe and not o.info.orbes then
			local suyo = plano(o.pos - pos)
			local d = suyo.Magnitude
			if d < mio.Magnitude + 5 then
				local angulo = math.atan2(suyo.X * mio.Z - suyo.Z * mio.X, mio:Dot(suyo))
				if math.abs(angulo) < 0.001 then -- justo enfrente: uno para cada lado
					angulo = if m.casa.X + m.casa.Z < o.casa.X + o.casa.Z then 0.001 else -0.001
				end
				local hueco = math.min((m.info.radio + o.info.radio) * AIRE * 1.1 / math.max(d, 5), 1.5)
				if math.abs(angulo) < hueco then
					giro -= math.sign(angulo) * (1 - math.abs(angulo) / hueco)
				end
			end
		end
	end
	if math.abs(giro) < 0.08 or mio.Magnitude < 0.1 then
		return Vector3.zero
	end
	return Vector3.new(mio.Z, 0, -mio.X).Unit * math.clamp(giro * 1.6, -1, 1)
end

local function pensar(m: Enemigo, paso: number, hora: number)
	local jefe = m.info.jefe
	if jefe then
		vigilarArena(m, paso, Tacticas.ahora(m))
		Tacticas.acosa(m, paso)
	end
	if hora < m.empujeHasta then
		andar(m, if m.empuje.Magnitude > 0.1 then m.empuje.Unit else m.mira, m.empuje.Magnitude * paso)
	end
	if hora < m.entidad.aturdido then
		return
	end
	local ahora, dt = if jefe then Tacticas.ahora(m) else hora, paso * m.ritmo -- de aquí en adelante, en su reloj
	local rapidez = m.info.velocidad * (if hora < m.entidad.lento then 0.5 else 1) * (if jefe and m.fase == 2 then jefe.prisa or 1 else 1)

	-- embestida en curso
	local carga = m.carga
	if carga then
		if ahora > m.cargaHasta then
			m.carga = nil
		elseif ahora > m.cargaHasta - m.cargaTiempo then
			local antes = m.pos
			local nueva = m.pos + carga * m.cargaVel * dt
			if workspace:Raycast(m.pos + Vector3.new(0, 2.5, 0), carga * (m.cargaVel * dt + m.info.radio), Combate.rayos) then
				m.carga = nil -- se estrelló contra algo: queda atontado y es el momento de pegarle
				Combate.efecto("explosion", m.pos, { pos = m.pos + carga * m.info.radio + Vector3.new(0, 3, 0), familia = m.info.elemento, radio = 8, grande = false })
			elseif if jefe then Config.dentro(jefe.zona, nueva + carga * 8) else plano(nueva - m.casa).Magnitude < m.info.correa and not Config.dentro(Config.Pueblo, nueva) then
				m.pos = nueva
			end
			for _, b in Combate.enCirculo(m.entidad, antes + Vector3.new(0, 3, 0), m.cargaAncho / 2 + (if jefe then 1 else -1)) do -- la de un chico, sólo donde se ve su franja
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

	local antes = m.objetivo
	local quien, pos = buscar(m)
	if quien and pos and not antes and m.info.salta then
		grunir(m, pos, ahora)
	elseif quien and pos and not (jefe and not Cortinas.cerrada(m.tipo)) then -- un jefe no se mueve mientras su puerta siga abierta
		local hacia = plano(pos - m.pos)
		local d = hacia.Magnitude
		if d > 0.1 then
			m.mira = hacia.Unit
		end
		local arriba = not jefe and trepado(m, quien, pos, TREPADO, dt) > 0.9
		if jefe then
			if ahora > m.listo then
				ataqueJefe(m, pos, ahora)
			elseif d > (jefe.cerca or 12) then
				andar(m, m.mira, rapidez * dt)
			end
		elseif arriba and not m.info.orbes then
			if d < 45 and ahora > m.listo and leToca(m, ahora) then
				apedrear(m, quien, ahora)
			elseif d < 16 then -- se aparta para verlo bien
				andar(m, -m.mira, rapidez * dt)
			end
		elseif d < m.info.alcance and ahora > m.listo and leToca(m, ahora) then
			atacarChico(m, pos, ahora, arriba)
		elseif m.info.trucos and m.persigue > SE_CANSA and d < EMBISTE.largo - 4 and ahora > m.listo and leToca(m, ahora) then
			embestirte(m, pos, ahora)
		elseif m.info.orbes then -- guarda su distancia
			if d > m.info.alcance * 0.8 then
				andar(m, m.mira, rapidez * dt)
			elseif d < 16 then
				andar(m, -m.mira, rapidez * dt)
			end
		else
			local lado = rodear(m, pos)
			m.persigue = if d < m.info.alcance then 0 else m.persigue + dt
			if d > m.info.alcance * 0.7 then
				andar(m, (m.mira + lado).Unit, math.min(rapidez * dt, d))
			elseif lado.Magnitude > 0 then
				andar(m, lado.Unit, rapidez * 0.6 * lado.Magnitude * dt)
			end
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

-- Lo que hace uno en ese instante.
local function vivir(m: Enemigo, paso: number, ahora: number)
	pensar(m, paso, ahora)
	if not m.info.jefe then
		separar(m)
		local suelo = Relieve.piso(m.pos.X, m.pos.Z) -- sube y baja las lomas
		m.pos = Vector3.new(m.pos.X, m.pos.Y + math.clamp(suelo - m.pos.Y, -paso * SUBE, paso * SUBE), m.pos.Z)
	end
	local t = (ahora - m.vuelo) / VUELO
	local alto = if t < 1 then 4 * ALTURA_VUELO * t * (1 - t) else 0
	local centro = m.pos + Vector3.new(0, m.info.altura / 2 + alto, 0)
	local cf = CFrame.lookAt(centro, centro + m.mira)
	if m.raiz.CFrame ~= cf then
		m.raiz.CFrame = cf
	end
end

function Enemigos.iniciar(mapa: Mapa.Datos)
	for _, p in mapa.carpeta:GetChildren() do
		local de = p:GetAttribute("Suya")
		if p:IsA("BasePart") and type(de) == "string" then
			local lista = suyas[de] or {}
			table.insert(lista, { p = p, firme = p.CanCollide })
			suyas[de] = lista
		end
	end
	for _, punto in mapa.enemigos do
		local p = punto.pos
		crear(punto.tipo, if Config.Enemigos[punto.tipo].jefe then p else Vector3.new(p.X, Relieve.piso(p.X, p.Z), p.Z))
	end
	Players.PlayerRemoving:Connect(function(j: Player) -- de quien se va no se acuerda nadie
		for _, m in lista do
			m.altos[j], m.entidad.usos[j] = nil, nil
			if m.objetivo == j then
				m.objetivo = nil
			end
		end
	end)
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
				Firme.hacer(vivir, m, paso, ahora)
			end
		end
	end)
end

return Enemigos
