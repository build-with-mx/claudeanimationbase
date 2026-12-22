--!strict
-- Guardianes, espíritus y el jefe. El servidor sólo mueve una pieza invisible por enemigo;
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
	listo: number, empuje: Vector3, empujeHasta: number, danos: { [Player]: number },
	-- jefe
	turno: number, carga: Vector3?, cargaHasta: number, cargados: { [Combate.Entidad]: boolean }, vistos: { [Player]: boolean }, vacio: number,
}

local Enemigos = {}
local lista: { Enemigo } = {}
local azar = Random.new()
local carpeta = Instance.new("Folder")
carpeta.Name = "Enemigos"
carpeta.Parent = workspace

local crear: (string, Vector3) -> Enemigo

function Enemigos.lista(): { Enemigo }
	return lista
end

local function plano(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function morir(m: Enemigo)
	if not m.vivo then
		return
	end
	m.vivo = false
	Combate.quitar(m.entidad)
	local i = table.find(lista, m)
	if i then
		table.remove(lista, i)
	end
	Combate.efecto("muerte", m.pos, { pos = m.pos, tipo = m.tipo })
	m.raiz:Destroy()
	local jefe = m.tipo == "Coloso"
	for j, dano in m.danos do
		if j.Parent and (not jefe or dano >= m.vidaMax * Config.Jefe.DanoMinimoParaPremio) then
			Jugadores.darMonedas(j, m.info.monedas)
			Jugadores.darExp(j, m.info.exp)
			if jefe then
				Jugadores.premioJefe(j)
			else
				Jugadores.mision(j, "cazar")
			end
		end
	end
	task.delay(m.info.reaparece, crear, m.tipo, m.casa)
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
	raiz:SetAttribute("Vida", info.vida)
	raiz:SetAttribute("VidaMax", info.vida)
	local m: Enemigo = nil :: any -- se llena abajo
	local entidad = Combate.nueva({
		nombre = tipo, jugador = nil, radio = info.radio, pesado = tipo == "Coloso",
		posicion = function()
			return if m.vivo then m.pos + Vector3.new(0, 3, 0) else nil
		end,
		elemento = function()
			return info.elemento
		end,
		arma = function()
			return nil
		end,
		quitarVida = function(cantidad, atacante)
			if not m.vivo then
				return
			end
			local j = if atacante then atacante.jugador else nil
			if j then
				m.danos[j] = (m.danos[j] or 0) + math.min(cantidad, m.vida)
				if not m.objetivo then
					m.objetivo = j
				end
			end
			m.vida -= cantidad
			m.raiz:SetAttribute("Vida", math.max(0, math.ceil(m.vida)))
			if m.vida <= 0 then
				morir(m)
			end
		end,
		curar = function() end,
		mover = function(velocidad, duracion)
			m.empuje = plano(velocidad)
			m.empujeHasta = os.clock() + duracion
		end,
	})
	m = {
		tipo = tipo, info = info, raiz = raiz, entidad = entidad, casa = casa, pos = casa, mira = Vector3.new(0, 0, 1),
		vida = info.vida, vidaMax = info.vida, vivo = true, objetivo = nil, paseo = casa, ocupado = 0, listo = 0,
		empuje = Vector3.zero, empujeHasta = 0, danos = {}, turno = 0, carga = nil, cargaHasta = 0, cargados = {}, vistos = {}, vacio = 0,
	} :: Enemigo
	raiz.CFrame = CFrame.new(casa + Vector3.new(0, info.altura / 2, 0))
	raiz.Parent = carpeta
	table.insert(lista, m)
	return m
end

-- ¿Este jugador puede ser perseguido? (no dentro del refugio; el jefe no sale del templo)
local function valido(m: Enemigo, j: Player): Vector3?
	local p = Jugadores.posicion(j)
	if not p or Config.dentro(Config.Pueblo, p) then
		return nil
	end
	if m.tipo == "Coloso" and not Config.dentro(Config.Templo, p) then
		return nil
	end
	return if plano(p - m.casa).Magnitude < m.info.correa then p else nil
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
	for _, giro in { 0, 45, -45, 90, -90 } do
		local d = CFrame.Angles(0, math.rad(giro), 0):VectorToWorldSpace(dir)
		local choque = workspace:Raycast(m.pos + altura, d * (distancia + m.info.radio), Combate.rayos)
		if not choque then
			local nueva = m.pos + d * distancia
			if not Config.dentro(Config.Pueblo, nueva) and (m.tipo ~= "Coloso" or Config.dentro(Config.Templo, nueva)) then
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

-- ===== Ataques del Coloso =====
local function ataqueJefe(m: Enemigo, pos: Vector3, ahora: number)
	m.turno += 1
	local furia = m.vida < m.vidaMax * 0.5
	local lejos = plano(pos - m.pos).Magnitude
	local cual = m.turno % (if furia then 4 else 3)
	if cual == 1 and lejos > 30 then
		cual = 2
	end
	if cual == 1 then -- puñetazo al suelo
		anunciar(m, "golpe", 1)
		golpeAvisado(m, m.pos, 24, 1, m.info.dano, "empujar")
		m.ocupado = ahora + 1.4
	elseif cual == 2 then -- embestida: esquívala hacia un lado
		anunciar(m, "carga", 0.9)
		local dir = plano(pos - m.pos)
		m.carga = if dir.Magnitude > 0.1 then dir.Unit else m.mira
		m.mira = m.carga :: Vector3
		m.cargados = {}
		m.cargaHasta = ahora + 0.9 + 1.1
		m.ocupado = m.cargaHasta + (if furia then 0.8 else 1.6) -- queda cansado: momento de atacar
		Combate.efecto("avisoLinea", m.pos, { pos = m.pos, dir = m.carga, largo = 65, ancho = 16, dur = 0.9 })
	elseif cual == 0 then -- anillo de orbes: pasa por los huecos
		anunciar(m, "orbes", 0.8)
		m.ocupado = ahora + 1.4
		task.delay(0.8, function()
			local n = if furia then 14 else 10
			local giro = azar:NextNumber() * math.pi
			for i = 1, n do
				if not m.vivo then
					return
				end
				local a = giro + i / n * math.pi * 2
				orbe(m, Vector3.new(math.cos(a), 0, math.sin(a)), 32, m.info.dano * 0.6, 75)
			end
		end)
	else -- eclipse (sólo con menos de media vida): zonas oscuras bajo cada jugador
		anunciar(m, "eclipse", 1.2)
		m.ocupado = ahora + 2
		for _, j in Players:GetPlayers() do
			local p = valido(m, j)
			if p then
				golpeAvisado(m, Vector3.new(p.X, 0, p.Z), 13, 1.2, m.info.dano * 1.2, "aturdir")
			end
		end
		for _ = 1, 4 do
			local a, d = azar:NextNumber() * math.pi * 2, azar:NextNumber(10, 60)
			golpeAvisado(m, m.casa + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), 13, 1.2, m.info.dano * 1.2, "aturdir")
		end
	end
	m.listo = m.ocupado + (if furia then 0.5 else 1.1)
end

local function vigilarTemplo(m: Enemigo, dt: number)
	local hay = false
	for _, j in Players:GetPlayers() do
		if valido(m, j) then
			hay = true
			if not m.vistos[j] then -- cada jugador extra le da más vida
				m.vistos[j] = true
				local cuantos = 0
				for _ in m.vistos do
					cuantos += 1
				end
				if cuantos > 1 then
					local extra = m.info.vida * Config.Jefe.VidaPorJugadorExtra
					local fraccion = m.vida / m.vidaMax
					m.vidaMax += extra
					m.vida = m.vidaMax * fraccion
					m.raiz:SetAttribute("VidaMax", m.vidaMax)
					m.raiz:SetAttribute("Vida", math.ceil(m.vida))
				end
				Jugadores.aviso(j, "🌑 El Coloso del Eclipse despierta…", "mal")
			end
		end
	end
	m.vacio = if hay then 0 else m.vacio + dt
	if m.vacio > Config.Jefe.ReinicioSinJugadores and (m.vida < m.vidaMax or next(m.vistos)) then
		m.vistos, m.danos, m.turno = {}, {}, 0
		m.vidaMax = m.info.vida
		m.vida = m.vidaMax
		m.pos = m.casa
		m.raiz:SetAttribute("VidaMax", m.vidaMax)
		m.raiz:SetAttribute("Vida", m.vida)
	end
end

local function pensar(m: Enemigo, dt: number, ahora: number)
	if m.tipo == "Coloso" then
		vigilarTemplo(m, dt)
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
	if carga then
		if ahora > m.cargaHasta then
			m.carga = nil
		elseif ahora > m.cargaHasta - 1.1 then
			local antes = m.pos
			local nueva = m.pos + carga * 58 * dt
			if Config.dentro(Config.Templo, nueva + carga * 8) then
				m.pos = nueva
			end
			for _, b in Combate.enCirculo(m.entidad, antes + Vector3.new(0, 3, 0), 9) do
				if b.jugador and not m.cargados[b] then
					if Combate.golpear(m.entidad, b, m.info.dano * 1.3, { familia = "Sombra", rareza = 1, fuerza = 1, efecto = "empujar", centro = m.pos }) > 0 then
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
		if m.tipo == "Coloso" then
			if ahora > m.listo then
				ataqueJefe(m, pos, ahora)
			elseif d > 12 then
				andar(m, m.mira, rapidez * dt)
			end
		elseif m.tipo == "Guardian" then
			if d < m.info.alcance and ahora > m.listo then
				anunciar(m, "golpe", 0.55)
				golpeAvisado(m, m.pos + m.mira * 5, 6.5, 0.55, m.info.dano, nil)
				m.ocupado = ahora + 0.9
				m.listo = ahora + m.info.espera
			elseif d > m.info.alcance * 0.7 then
				andar(m, m.mira, math.min(rapidez * dt, d))
			end
		else -- espíritu: guarda distancia y dispara
			if d < m.info.alcance and ahora > m.listo then
				anunciar(m, "orbes", 0.5)
				m.ocupado = ahora + 0.6
				m.listo = ahora + m.info.espera
				local dir = m.mira
				task.delay(0.5, function()
					if m.vivo and os.clock() > m.entidad.aturdido then
						orbe(m, dir, 45, m.info.dano, 60)
					end
				end)
			elseif d > m.info.alcance * 0.8 then
				andar(m, m.mira, rapidez * dt)
			elseif d < 16 then
				andar(m, -m.mira, rapidez * dt)
			end
		end
		return
	end

	-- sin objetivo: vuelve a casa curándose y pasea
	if m.vida < m.vidaMax and m.tipo ~= "Coloso" then
		m.vida = math.min(m.vidaMax, m.vida + m.vidaMax * 0.1 * dt)
		m.raiz:SetAttribute("Vida", math.ceil(m.vida))
		if m.vida >= m.vidaMax then
			m.danos = {}
		end
	end
	local hacia = plano(m.paseo - m.pos)
	if hacia.Magnitude < 2 or not andar(m, hacia.Unit, rapidez * 0.5 * dt) then
		if m.tipo == "Coloso" then
			m.paseo = m.casa
		else
			local a, d = azar:NextNumber() * math.pi * 2, azar:NextNumber(0, 18)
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
			local activo = m.tipo == "Coloso"
			for _, p in cerca do
				activo = activo or (p - m.pos).Magnitude < 170
			end
			if activo and m.vivo then
				pensar(m, paso, ahora)
				local centro = m.pos + Vector3.new(0, m.info.altura / 2, 0)
				local cf = CFrame.lookAt(centro, centro + m.mira)
				if m.raiz.CFrame ~= cf then
					m.raiz.CFrame = cf
				end
			end
		end
	end)
end

return Enemigos
