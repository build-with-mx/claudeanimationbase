--!strict
-- Alba, la Espada Viviente: una espada enorme que flota de punta, con un ojo en la guarda, dos alas de oro y las seis espadas de
-- quienes no pudieron con ella dando vueltas a su alrededor. No tiene manos: todo lo hace con el cuerpo entero (cae, gira, corta)
-- y con esas seis espadas. Con el ojo cerrado se apaga, pliega las alas y las espadas la encierran: así no se le pega.
-- A media vida suelta la roca y las cadenas, se enciende, y aparece quien la empuña: un caballero de armadura vacía. Las espadas
-- vencidas dejan de ser trofeos y se vuelven sus alas.
-- Las medidas están en studs como se esculpió (mide 26.3 con la roca): `k` las ajusta al tamaño del juego.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Raiz = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva
local NADA = CFrame.new()
local ARRIBA, ABAJO = V(0, 1, 0), V(0, -1, 0)
local rad = math.rad

-- sus luces: las runas, el iris y la capa (rosa); el pomo, los filos y las espadas encendidas (naranja)
local ROSA, NARANJA = "#FF8FA3", "#FFC27A"
local C_ROSA, C_NARANJA, C_CLARO, C_BLANCO = C3("#FF8FA3"), C3("#FFC27A"), C3("#FFF6E2"), C3("#FFFFFF")
local C_DORMIDA, C_FRIA = C3("#33222E"), C3("#4A3426") -- apagadas: casi negras, para que se note de lejos
local ALBA = Pixel.ALBA
local LOSA = { C3("#EEDCC4"), C3("#E4D0BA"), C3("#D6BEAA"), C3("#BAA49C") } -- el piso de su torre
local ROCA = { C3("#A8A2A0"), C3("#8A8486"), C3("#6C666C"), C3("#4C4650") }
local LISO = Enum.Material.SmoothPlastic
local PISO = 0.42
local EJE = V(0, 12.5, 0) -- donde gira la espada entera
local OJO, PUNTA = V(0, 17.5, -1.9), V(0, 0.9, 0)
local FLOTA = { 2.3, 2.7 } -- a qué altura flota en cada fase
local LADOS = { { q = "D", s = 1 }, { q = "I", s = -1 } }

-- Las seis espadas de los vencidos. Al esculpirlas quedaron cada una con la cara girada y un poco ladeada: `DERECHA` lo deshace.
local DERECHA: { CFrame } = {}
for i, cara in { -20, 45, -35, 15, -50, 35 } do
	DERECHA[i] = CFrame.fromEulerAnglesYXZ(0, rad(cara), rad(({ 5, -6, 4, -5, 6, -4 })[i])):Inverse()
end
local HOJA = 8 -- de la guarda a la punta
local CLAVADA = 6.7 -- a qué altura queda la guarda de una espada hincada en el piso
-- De alas (fase 2): a qué lado, a cuántos grados de la vertical y a qué distancia del centro del abanico.
local ABANICO: { { s: number, a: number, d: number } } = {
	{ s = 1, a = 40, d = 7.75 }, { s = -1, a = 62, d = 8 }, { s = -1, a = 84, d = 7.5 }, { s = -1, a = 40, d = 7.75 }, { s = 1, a = 62, d = 8 }, { s = 1, a = 84, d = 7.5 },
}
local BARRIDO = { 3, 2, 4, 1, 5, 6 } -- de la punta de un ala a la punta de la otra
local CABALLERO = { "GuanteD", "GuanteI", "HombreraD", "HombreraI", "Yelmo", "Capa1", "Capa2", "Capa3" }
local ATADURAS = { "Roca", "Cadena1D", "Cadena2D", "Cadena3D", "Cadena1I", "Cadena2I" }

type Tarea = (number) -> CFrame? -- dónde va una espada vencida mientras hace algo por su cuenta; nil = ya acabó
type Suyo = {
	raiz: Instance?, busca: number, -- la pieza del servidor: ahí dice si tiene el ojo cerrado o la guardia abierta
	despierta: boolean, dormia: boolean,
	de: { [string]: { BasePart } }, claras: { [BasePart]: number }, brillos: { { BasePart } }, blanco: { number }, pintado: { number }, grietas: { BasePart },
	orbita: number, rayos: number, tCerr: number, parpadea: number, parpado: number, antes: Vector3?,
	plumas: { [string]: { number } }, rot: { CFrame }, donde: { CFrame }, tarea: { [number]: Tarea }, llega: { [string]: number },
	chispa: number, polvo: number, paro: boolean, cuerpo: CFrame,
	eje: CFrame, -- (trompo) su centro ya girado, visto desde donde está parada: de ahí cuelga la estela
}

local function nuevo(j: Jefe): Suyo
	local e: Suyo = {
		raiz = nil, busca = 0, despierta = false, dormia = false, de = {}, claras = {}, brillos = {}, blanco = {}, pintado = {}, grietas = {},
		orbita = 0, rayos = 0, tCerr = 0, parpadea = 3, parpado = -9, antes = nil,
		plumas = { D = table.create(8, 0), I = table.create(8, 0) }, rot = table.create(6, NADA), donde = table.create(6, NADA), tarea = {}, llega = {},
		chispa = 0, polvo = 0, paro = false, cuerpo = NADA, eje = NADA,
	}
	for _, z in j.piezas do
		local lista = e.de[z.de] or {}
		e.de[z.de] = lista
		table.insert(lista, z.p)
		e.claras[z.p] = z.p.Transparency
	end
	-- las hojas encendidas de las seis y las grietas de la roca se pintan aparte de las demás luces
	for i = 1, 6 do
		e.brillos[i], e.blanco[i], e.pintado[i] = {}, 0, -1
	end
	for tono, lista in j.luces do
		for n = #lista, 1, -1 do
			local p = lista[n]
			local i = tonumber(string.match(p.Name, "^Brillo(%d)"))
			if i and e.brillos[i] then
				table.insert(e.brillos[i], p)
				table.remove(lista, n)
			elseif p.Name == "Roca_luz" then
				table.insert(e.grietas, p)
				table.remove(lista, n)
			end
		end
		j.luces[tono] = lista
	end
	return e
end

local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end
local function ver(e: Suyo, junta: string, si: boolean)
	for _, p in e.de[junta] or {} do
		p.Transparency = if si then e.claras[p] or 0 else 1
	end
end
local function ojoDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Espada", OJO)
end
local function puntaDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Espada", PUNTA)
end
local function pie(j: Jefe, x: number, z: number): Vector3
	local p = j.suelo * (V(x, 0, z) * j.k)
	return V(p.X, j.suelo.Y + PISO, p.Z)
end
local function enPiso(j: Jefe, p: Vector3): Vector3
	return V(p.X, j.suelo.Y + PISO, p.Z)
end
-- Una espada vencida con la guarda en `p` y la punta hacia `d`; `cara`: hacia dónde da su cara plana.
local GIRO_PUNTA = CFrame.Angles(rad(90), 0, 0)
local function espada(p: Vector3, d: Vector3, cara: Vector3): CFrame
	if math.abs(d:Dot(cara)) > 0.97 then
		cara = if math.abs(d.Y) > 0.9 then V(0, 0, -1) else ARRIBA
	end
	return CFrame.lookAlong(p, d, cara) * GIRO_PUNTA
end
-- Algo clavado que se queda vibrando: `t` segundos después del golpe.
local function vibra(t: number, cuanto: number, apaga: number, ritmo: number): number
	return if t <= 0 then 0 else cuanto * math.exp(-t * apaga) * math.sin(t * ritmo)
end
-- Lo que dice el servidor: ¿ojo cerrado?, ¿guardia abierta?
local function estadoDe(j: Jefe, e: Suyo): (boolean, boolean)
	local g = j.gesto
	if g and typeof(g.d.raiz) == "Instance" then
		e.raiz = g.d.raiz
	end
	local r = e.raiz
	if (not r or not r.Parent) and j.reloj > e.busca then -- llegó con la pelea empezada
		e.busca = j.reloj + 0.5
		local todos = workspace:FindFirstChild("Enemigos")
		r = if todos then todos:FindFirstChild(j.tipo) else nil
		e.raiz = r
	end
	if not r or j.muerto then
		return false, false
	end
	return r:GetAttribute("Cerrado") == true, r:GetAttribute("Abierto") == true
end
-- El centro de su torre (donde está el pedestal), visto desde donde está parada.
local function casa(j: Jefe): Vector3
	local info = Config.Enemigos[j.tipo]
	local z = if info and info.jefe then info.jefe.zona else nil
	return if z then V((z.x0 + z.x1) / 2, j.suelo.Y, (z.z0 + z.z1) / 2) else j.suelo.Position
end

-- ===== Lo de siempre ===== : flota, deriva, te sigue con el iris, parpadea. Todo a destiempo.
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t = j.propio, j.reloj
	local dos = j.fase == 2
	if j.gesto and not e.despierta then
		e.despierta, e.dormia = true, j.gesto.nombre == "alerta"
	end
	local cerrado, abierto = estadoDe(j, e)
	e.tCerr = if cerrado then e.tCerr + dt else 0
	local cerr: number = math.clamp(Marioneta.resorte(j, "cerr", if cerrado then 1 else 0, 2.2, 0.9, dt), 0, 1)
	local v: number = math.clamp(Marioneta.resorte(j, "vencida", if abierto then 1 else 0, 1.8, 0.8, dt), 0, 1.1) -- clavada y sin defensa
	local duerme = if e.despierta then 0 else 1

	-- hacia dónde se mueve, visto desde ella: se inclina hacia allá y todo lo que cuelga se queda atrás
	local ahora = j.centro.Position
	local antes = e.antes or ahora
	e.antes = ahora
	local vel = j.suelo:VectorToObjectSpace(V(ahora.X - antes.X, 0, ahora.Z - antes.Z)) / (math.max(dt, 0.004) * j.k)
	if vel.Magnitude > 50 then
		vel = vel.Unit * 50
	end
	local va: Vector3 = Marioneta.resorte(j, "va", vel, 1.5, 0.6, dt)
	local anda = math.clamp(va.Magnitude / 12, 0, 1)
	C.va = va

	-- a quién mira: el iris primero, y el cuerpo un poco
	local yaw, pitch = 0, 0
	local vista = j.vista
	if vista then
		local r = j.suelo:PointToObjectSpace(vista)
		if r.Z < 4 then
			yaw = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -40, 40)
			pitch = -math.clamp(math.deg(math.atan2(OJO.Y * j.k + 2 - r.Y, V(r.X, 0, r.Z).Magnitude)), -10, 40)
		end
	end
	local ve: Vector3 = Marioneta.resorte(j, "ve", V(yaw, pitch, 0), 2.2, 0.7, dt)
	local mareo = V(math.cos(t * 7), math.sin(t * 7), 0) * 0.28 * v
	C.iris = V(math.clamp(-ve.X / 30, -1, 1) * 0.45 + math.sin(t * 0.9) * 0.03, math.clamp(ve.Y / 28, -1, 1) * 0.3, 0) * (1 - v) + mareo
	C.ve = ve

	-- los párpados: el de arriba a medias; un parpadeo cada tanto; y las tres láminas, una tras otra, cuando el servidor dice «cerrado»
	if t > e.parpadea then
		e.parpadea, e.parpado = t + Dibujo.azar:NextNumber(4, 6), t
	end
	local pb = t - e.parpado
	local guino = if pb < 0.12 then pb / 0.12 elseif pb < 0.32 then 1 - (pb - 0.12) / 0.2 else 0
	local medio = ((if dos then 0.14 else 0.3) + duerme * 0.5) * (1 - v) - 0.11 * v
	C.lam1 = math.max(medio + guino * (1 - medio), Curva.cae(tramo(e.tCerr, 0, 0.1)))
	C.lam2 = math.max(guino, duerme * 0.45, Curva.cae(tramo(e.tCerr, 0.1, 0.2)))
	C.lam3 = math.max(guino, Curva.cae(tramo(e.tCerr, 0.2, 0.3)))

	-- el cuerpo: sube y baja, deriva en ocho y se inclina hacia donde va
	local b = t * (if dos then 1.45 else 1.1)
	local quieta = 1 - anda
	local flota = FLOTA[if dos then 2 else 1] + math.sin(b) * 0.6 + math.sin(b * 2.3 + 1) * 0.1 - cerr * 0.9 - duerme * 1.1
	C.pos = V(math.sin(b * 0.5) * 0.6 * quieta, flota, math.cos(b * 0.37) * 0.45 * quieta)
	C.giro = gira(
		math.clamp(va.Z * 0.86, -16, 16) + math.sin(b * 0.8) * 1.4 + ve.Y * 0.1,
		ve.X * 0.35 + math.sin(b * 0.43) * (if dos then 5 else 3.5),
		math.clamp(-va.X * 0.86, -16, 16) + math.sin(b * 0.9 + 1) * 1.6
	)
	C.spin, C.acuesta, C.tiembla = 0, 0, v * 0.1

	-- alas: aletean despacio; al avanzar se echan atrás; cerrada o vencida, se pliegan
	local jadea = v * math.sin(t * 5.2) * 6
	local alza = (if dos then 9 else 2) + math.sin(b * 1.25) * 6 - cerr * 48 - v * 34 - duerme * 30 - anda * 5 + jadea
	C.alaD, C.alaI = alza + math.sin(b * 0.7) * 1.5, alza - math.sin(b * 0.7) * 1.5
	C.atras = anda * 15 + cerr * 8
	C.rayosV = (if dos then 1.7 else 1) * (1 - cerr * 0.9) * (1 - duerme * 0.7)
	C.brillo, C.grieta = 0, 0
	C.apaga = math.max(cerr, duerme * 0.5, v * (if math.sin(t * 23) > 0.2 then 0.45 else 0.15))

	-- las seis: en rueda sobre las cabezas (fase 1) o de alas a su espalda (fase 2)
	C.orbR = 13.5 + math.sin(b * 0.6) * 0.5 - cerr * 4.3
	C.orbY = 19 - cerr * 1.5 - v * 4.5
	C.orbV = 1 + cerr * 4.5 - v * 0.75
	C.orbTilt = 8 - cerr * 26 -- grados que abren la punta hacia afuera (negativo: hacia ella)
	C.apunta = 0
	C.forma = if dos then 1 else 0
	C.abanico = 1 + math.sin(b * 1.25 - 0.7) * 0.07
	C.caida = cerr * 62 + v * 70 + anda * 10

	-- el caballero
	C.yelmo = gira(ve.Y * 0.45 + math.sin(b * 0.9) * 1.5 - cerr * 18 - v * 22, ve.X * 0.5, math.sin(b * 0.6) * 1.5)
	C.yelmoY = math.sin(b + 0.9) * 0.3 - v * 0.5 - cerr * 0.4
	C.hombros = -v * 0.8 - cerr * 0.5
	C.hombroZ = -v * 8 - cerr * 6
	C.aprieta = 0
	C.capa = -6 - math.clamp(-va.Z, 0, 14) * 1.9 + math.sin(b * 1.3) * 3 + cerr * 4
end

-- Dónde espera cada una de las seis antes de que alguien llegue: hincada en el piso, alrededor de ella.
local function hincada(j: Jefe, e: Suyo, i: number): CFrame
	local a = e.orbita + (i - 1) * math.pi / 3
	local ladea = CFrame.Angles(rad(math.sin(i * 2.3) * 9), i * 1.9, rad(math.cos(i * 1.7) * 9))
	return CFrame.new(j.suelo.Position + V(math.sin(a), 0, -math.cos(a)) * (12 * j.k) + V(0, CLAVADA * j.k, 0)) * ladea
end

-- ===== De canales a postura =====
local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, s, t = j.propio, j.k, j.suelo, j.reloj
	local pose, libre = j.pose, j.libre
	local dos = j.fase == 2
	local tira = Dibujo.azar:NextUnitVector() * C.tiembla
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", Vector3.zero, 3, 0.3, dt)
	local va: Vector3 = C.va
	local giro = CFrame.Angles(0, rad(C.spin), 0) * C.giro * CFrame.Angles(rad(90 * C.acuesta) + jalon.X + tira.Z * 0.02, 0, jalon.Z + tira.X * 0.02)
	local cuerpo = CFrame.new((C.pos + tira * 0.3) * k) * giro
	pose.Espada = cuerpo
	local mundo = s * CFrame.new(EJE * k) * cuerpo -- la espada entera en el mundo, por su eje
	e.cuerpo = mundo

	-- el ojo
	local iris: Vector3 = C.iris
	pose.Iris = CFrame.new(iris * k)
	pose.Pupila = CFrame.new(iris * 0.45 * k)
	local l1: number = Marioneta.resorte(j, "lam1", C.lam1, 9, 0.5, dt) -- llegan con un «clac»: se pasan y regresan
	local l2: number = Marioneta.resorte(j, "lam2", C.lam2, 9, 0.5, dt)
	local l3: number = Marioneta.resorte(j, "lam3", C.lam3, 9, 0.5, dt)
	pose.Parpado1 = CFrame.new(0, -2.25 * math.min(l1, 1.04) * k, 0)
	pose.Parpado2 = CFrame.new(0, -1.5 * math.clamp(l2, 0, 1.04) * k, 0)
	pose.Parpado3 = CFrame.new(0, -0.75 * math.clamp(l3, 0, 1.04) * k, 0)
	pose.ParpadoBajo = CFrame.new(0, (math.clamp(l1, 0, 1) * 0.37 - 0.12) * k, 0)
	e.rayos += dt * rad(20) * C.rayosV
	pose.Rayos = CFrame.Angles(0, 0, e.rayos)

	-- alas y plumas: el hombro manda, cada pluma llega un poco después que la anterior
	local cuelga = (s.Rotation * giro):Inverse() * s.Rotation -- para lo que debe colgar derecho aunque ella se incline
	for _, x in LADOS do
		local w: number = Marioneta.resorte(j, "ala" .. x.q, C["ala" .. x.q], 3.2, 0.5, dt)
		local ala = gira(0, -x.s * C.atras, x.s * w)
		pose["Ala" .. x.q] = ala
		local lista = e.plumas[x.q]
		local previa = w
		for i = 1, 8 do
			lista[i] += (previa - lista[i]) * (1 - math.exp(-(27 - i * 2) * dt))
			previa = lista[i]
			pose["Pluma" .. i .. x.q] = gira(0, 0, x.s * ((lista[i] - w) * 0.6 + math.sin(t * 1.4 - i * 0.45 + x.s) * (1 + i * 0.3)))
		end
		if not dos then -- las cadenas rotas: péndulos que arrastra al moverse
			local meta = V(va.Z * 0.9 + math.deg(jalon.X) * 2, 0, -va.X * 0.9 + math.deg(jalon.Z) * 2 + math.sin(t * 0.8 + x.s) * 2)
			local c1: Vector3 = Marioneta.resorte(j, "c1" .. x.q, meta, 1.1, 0.2, dt)
			local c2: Vector3 = Marioneta.resorte(j, "c2" .. x.q, c1 * 1.25, 1.45, 0.24, dt)
			pose["Cadena1" .. x.q] = ala.Rotation:Inverse() * cuelga * gira(c1.X, 0, c1.Z)
			pose["Cadena2" .. x.q] = gira(c2.X - c1.X, 0, c2.Z - c1.Z)
			if x.q == "D" then
				local c3: Vector3 = Marioneta.resorte(j, "c3D", c2 * 1.2, 1.8, 0.28, dt)
				pose.Cadena3D = gira(c3.X - c2.X, 0, c3.Z - c2.Z)
			end
		end
	end

	-- el caballero: yelmo, hombreras, guanteletes y capa. Cada pieza recién llegada entra desde afuera y se asienta.
	if dos then
		local function entra(n: string, hacia: Vector3): CFrame
			local desde = e.llega[n]
			local f = if desde then 1 - Curva.pasa(tramo(t - desde, 0, 0.2)) else 0
			return CFrame.new(hacia * (f * 3.4 * k))
		end
		pose.Yelmo = entra("Yelmo", ARRIBA) * CFrame.new(0, C.yelmoY * k, 0) * C.yelmo
		for _, x in LADOS do
			local hy: number = Marioneta.resorte(j, "hom" .. x.q, C.hombros + math.sin(t * 1.5 + x.s * 0.8) * 0.35, 2.3, 0.4, dt)
			pose["Hombrera" .. x.q] = entra("Hombrera" .. x.q, V(x.s, 0.4, 0)) * CFrame.new(0, hy * k, 0) * gira(0, 0, x.s * C.hombroZ)
			pose["Guante" .. x.q] = entra("Guante" .. x.q, V(x.s, 0, -0.5)) * gira(0, 0, x.s * C.aprieta * -5)
		end
		local c1: number = math.min(3, Marioneta.resorte(j, "capa1", C.capa, 1.1, 0.4, dt))
		local c2: number = math.min(3, Marioneta.resorte(j, "capa2", c1 * 1.5, 1.5, 0.4, dt))
		local c3: number = math.min(3, Marioneta.resorte(j, "capa3", c2 * 1.25, 1.9, 0.45, dt))
		local ondea: number = Marioneta.resorte(j, "capaZ", -va.X * 0.7 + math.sin(t * 1.1) * 2, 1.2, 0.35, dt)
		pose.Capa1 = entra("Capa1", V(0, 0, 1)) * gira(c1, 0, ondea * 0.4)
		pose.Capa2 = entra("Capa2", V(0, 0, 1)) * gira(c2 - c1, 0, ondea * 0.4)
		pose.Capa3 = entra("Capa3", V(0, 0, 1)) * gira(c3 - c2, 0, ondea * 0.5)
	end

	-- las seis espadas de los vencidos
	if e.despierta then
		e.orbita += dt * rad(25) * C.orbV
	end
	local centro = s.Position
	local frente = mundo.Rotation * V(0, 0, -1)
	for i = 1, 6 do
		local n = "v" .. i
		local tarea = e.tarea[i]
		local cf: CFrame? = nil
		if tarea then
			cf = tarea(t)
			if not cf then
				e.tarea[i] = nil
			end
		end
		local a = e.orbita + (i - 1) * math.pi / 3
		local fuera = V(math.sin(a), 0, -math.cos(a))
		if cf then
			Marioneta.fijar(j, n, cf.Position, (cf.Position - e.donde[i].Position) / math.max(dt, 0.004) * 0.3)
			e.rot[i] = cf.Rotation
		elseif not e.despierta then -- hincadas alrededor, como en un cementerio, hasta que alguien llega
			cf = hincada(j, e, i)
			Marioneta.fijar(j, n, cf.Position)
			e.rot[i] = cf.Rotation
		else
			local forma: number = C.forma
			local meta: CFrame
			if forma < 1 then
				local p = centro + fuera * (C.orbR * k) + V(0, (C.orbY + math.sin(t * 1.3 + i * 1.9) * 0.5) * k, 0)
				local d = (ABAJO + fuera * math.tan(rad(C.orbTilt))).Unit
				if C.apunta > 0 and j.vista then
					d = d:Lerp(((j.vista :: Vector3) - p).Unit, C.apunta).Unit
				end
				meta = espada(p, d, V(-fuera.Z, 0, fuera.X) * (if i % 2 == 0 then 1 else -1))
			end
			if forma > 0 then
				local q = ABANICO[i]
				local ang = rad(q.a * C.abanico + C.caida + math.sin(t * 1.6 - q.a * 0.03) * 3)
				local lado = V(q.s * math.sin(ang), math.cos(ang), 0)
				local p = mundo * ((V(0, 23.25, 3.1) + lado * q.d - EJE) * k)
				local ala = espada(p, mundo.Rotation * lado, frente)
				meta = if forma < 1 then (meta :: CFrame):Lerp(ala, forma) else ala
			end
			local p: Vector3 = Marioneta.resorte(j, n, meta.Position, if forma > 0.5 then 2.6 else 1.5, if forma > 0.5 then 0.6 else 0.72, dt)
			e.rot[i] = e.rot[i]:Lerp(meta.Rotation, 1 - math.exp(-9 * dt))
			cf = CFrame.new(p) * e.rot[i]
		end
		local donde = cf :: CFrame
		e.donde[i] = donde
		libre["Vencida" .. i] = donde * DERECHA[i]
		-- su hoja encendida: naranja, o en blanco cuando va a salir disparada
		local tinte = math.floor(e.blanco[i] * 4 + 0.5) / 4 + C.apaga * 10
		if dos and tinte ~= e.pintado[i] then
			e.pintado[i] = tinte
			local color = C_NARANJA:Lerp(C_BLANCO, math.clamp(e.blanco[i], 0, 1)):Lerp(C_FRIA, math.clamp(C.apaga, 0, 1))
			for _, p in e.brillos[i] do
				p.Color = color
			end
		end
	end

	-- luces: laten despacio; cerrada, se apagan todas
	local pulso = 0.5 + 0.5 * math.sin(t * (if dos then 3.4 else 1.9))
	local apaga: number = math.clamp(C.apaga, 0, 1)
	local viva = if dos then C_ROSA:Lerp(C_NARANJA, 0.4) else C_ROSA
	Marioneta.luz(j, ROSA, viva:Lerp(C_CLARO, math.clamp(pulso * 0.22 + C.brillo * 0.75, 0, 1)):Lerp(C_DORMIDA, apaga))
	Marioneta.luz(j, NARANJA, C_NARANJA:Lerp(C_CLARO, math.clamp(pulso * 0.15 + C.brillo * 0.8, 0, 1)):Lerp(C_FRIA, apaga * 0.9))
	if not dos and #e.grietas > 0 then
		local g: number = math.clamp(C.grieta, 0, 1)
		local color = C_ROSA:Lerp(C_CLARO, g):Lerp(C_DORMIDA, apaga * (1 - g))
		local antes = e.grietas[1].Color
		if math.abs(antes.R - color.R) + math.abs(antes.G - color.G) + math.abs(antes.B - color.B) > 0.03 then
			for _, p in e.grietas do
				p.Color = color
			end
		end
	end
end

-- ===== Lo que hacen las seis espadas por su cuenta =====
-- Sube, desaparece arriba, cae de punta en `punto` cuando han pasado `cae` segundos, se queda clavada `queda` y regresa.
-- Lo suyo: oro sobre coral y magenta (en la torre clara la luz sola se lava), plumas y soles.
local Vfx = require(Raiz:WaitForChild("Vfx"))
local SOL, CORAL, MAGENTA = ALBA[2], ALBA[3], ALBA[4]
local function plumas(p: Vector3, n: number, fuerza: number)
	Vfx.motas("FxPluma", CFrame.new(p), { n = n, color = C_CLARO, color2 = SOL, tam = { 1, 1.7, 1.3 }, vida = { 0.8, 1.4 }, vel = { fuerza * 0.4, fuerza }, abre = 70, cae = 6, freno = 2, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1.6, suma = 0.5 })
end
-- Un sol: sombra morada que lo recorta, disco hondo, rayos y un corazón claro chico.
local MORADO, ATARDECER = C3("#4A1F6E"), C3("#D9A6F0")
local function sol(p: Vector3, tam: number, dura: number)
	Vfx.motas("FxHalo", CFrame.new(p), { n = 1, color = MORADO, tam = { tam * 0.8, tam * 1.7, tam * 1.5 }, vida = { dura }, alfa = { 0.25, 0.3, 0.5, 1 }, brillo = 1, suma = 0, z = -3 })
	Vfx.motas("FxHalo", CFrame.new(p), { n = 1, color = MAGENTA, tam = { tam * 0.6, tam * 1.4, tam * 1.2 }, vida = { dura }, alfa = { 0.1, 0.3, 0.4, 1 }, brillo = 1, suma = 0.2, z = -2 })
	Vfx.motas("FxRayos", CFrame.new(p), { n = 1, color = CORAL, color2 = SOL, tam = { tam * 0.5, tam * 1.3, tam * 1.5 }, vida = { dura }, alfa = { 0.1, 0, 0.3, 1 }, giro = { 0, 360 }, gira = { 30 }, brillo = 1.4, suma = 0.4, z = -1 })
	Vfx.motas("FxHalo", CFrame.new(p), { n = 1, color = SOL, color2 = C_CLARO, tam = { tam * 0.2, tam * 0.4, tam * 0.3 }, vida = { dura * 0.7 }, alfa = { 0, 0.1, 1 }, brillo = 1.6, suma = 0.5 })
end
-- Mancha morada en el piso: debajo de la luz, para que se recorte a pleno día.
local function sombra(p: Vector3, radio: number, dura: number)
	Vfx.piso("FxHalo", p, radio * 0.8, radio, dura, MORADO, { brillo = 1, suma = 0, alfa = { 0.3, 0.35, 0.6, 1 }, alto = 0.46 })
end
-- Qué tan cerca de la cámara pasa un trazo.
local function cercaDeCamara(a: Vector3, b: Vector3): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 99
	end
	local c, ab = cam.CFrame.Position, b - a
	local f = math.clamp((c - a):Dot(ab) / math.max(0.01, ab:Dot(ab)), 0, 1)
	return (a + ab * f - c).Magnitude
end
-- Sus alas de aurora: se despliegan con rebote detrás de los hombros, dan un coletazo cuando `patada` lo pide,
-- y al final se cierran y se deshacen en plumas y brillos.
local function abrirAlas(j: Jefe, total: number, escala: number, sigue: (() -> boolean)?, patada: ((s: number) -> number)?)
	local vivo = true
	local corta: number? = nil
	for n, nombre in { "AlaAuroraD", "AlaAuroraI" } do
		local lado = if n == 1 then 1 else -1
		local ultimo = j.suelo
		Vfx.mueve(nombre, total, function(f: number)
			local s = f * total
			if vivo and (j.muerto and sigue == nil or (sigue ~= nil and not sigue())) then
				vivo = false
				corta = s
			end
			local resta = if corta then math.max(0, 0.3 - (s - corta)) / 0.3 * 0.4 else total - s
			local abre = math.min(1, s / 0.45)
			local rebote = 1 - (1 - abre) ^ 3 + math.sin(abre * math.pi) * 0.16 -- se pasa un poco y regresa
			local cierra = 1 - math.clamp(resta / 0.4, 0, 1)
			local a = 78 * (1 - rebote) + 70 * cierra * cierra - (if patada then patada(s) else 0) + math.sin(s * 2.6) * 2.5
			local k = j.k * escala * math.max(0.03, math.min(1, abre * 1.6) * (1 - cierra) ^ 0.6)
			ultimo = j.suelo * CFrame.new(lado * 2.2 * j.k, 19 * j.k, 2.6 * j.k) * CFrame.Angles(0, -lado * math.rad(a), math.rad(-4 * lado))
			return ultimo, k
		end, { acaba = function()
			if j.modelo.Parent then
				local c = (ultimo * CFrame.new(lado * 7 * escala * j.k, 9 * escala * j.k, 0)).Position
				Vfx.motas("FxPluma", CFrame.new(c), { n = 7, color = SOL, color2 = MAGENTA, area = V(8, 12, 3) * escala, tam = { 1.3, 2, 1.5 }, vida = { 0.9, 1.5 }, vel = { 3, 12 }, abre = 180, cae = 5, freno = 2, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1.4, suma = 0.4 })
				Vfx.motas("FxBrillo", CFrame.new(c), { n = 8, color = SOL, color2 = CORAL, area = V(8, 12, 3) * escala, tam = { 0.5, 1.1, 0 }, vida = { 0.5, 1 }, vel = { 2, 9 }, abre = 180, brillo = 2, suma = 0.5 })
			end
		end })
	end
end

local function lloverEspada(j: Jefe, e: Suyo, i: number, punto: Vector3, cae: number, queda: number)
	local r0, de = j.reloj, e.donde[i]
	local azar = Dibujo.azar
	local ladea = CFrame.Angles(rad(azar:NextNumber(-8, 8)), azar:NextNumber(0, 6.28), rad(azar:NextNumber(-8, 8)))
	local clavada = V(punto.X, j.suelo.Y + CLAVADA * j.k, punto.Z)
	local aviso = false
	e.tarea[i] = function(ahora: number): CFrame?
		local s = ahora - r0
		if s < 0.4 then -- toma vuelo y se va al cielo
			local f = s / 0.4
			return CFrame.new(de.Position + V(0, Curva.toma(f) * 52, 0)) * de.Rotation:Lerp(NADA, f) * CFrame.Angles(0, f * 7, 0)
		elseif s < cae - 0.2 then
			if not aviso then
				aviso = true
				Pixel.destello(de.Position + V(0, 30, 0), 4.5, ALBA, 0.22)
			end
			return CFrame.new(clavada + V(0, 120, 0)) * ladea
		elseif s < cae then
			return CFrame.new(clavada + V(0, 64 * (1 - Curva.cae((s - cae + 0.2) / 0.2)), 0)) * ladea
		elseif s < cae + queda then
			local q = s - cae
			return CFrame.new(clavada - V(0, 0.5 * math.exp(-q * 16), 0)) * ladea * CFrame.Angles(vibra(q, 0.15, 5, 36), 0, vibra(q, 0.11, 5, 31))
		elseif s < cae + queda + 0.32 then -- dos tirones y sale
			local q = (s - cae - queda) / 0.32
			return CFrame.new(clavada + V(0, Curva.toma(q) * 8, 0)) * ladea * CFrame.Angles(math.sin(q * 30) * 0.05 * (1 - q), 0, 0)
		end
		return nil
	end
end
local function alCaerEspada(j: Jefe, punto: Vector3, n: number)
	local p = enPiso(j, punto)
	Pixel.columna(p, 1.5, 34, ALBA, 0.3)
	Pixel.cuadros(p, 6, ALBA, 0.4)
	Pixel.cubos(p + V(0, 0.6, 0), 5, ALBA, 15, 0.55, 0.5)
	Pixel.cubos(p + V(0, 0.6, 0), 3, LOSA, 12, 0.7, 0.7, { material = LISO })
	Vfx.raya("FxCintaEnergia", p + ARRIBA * 40, p, 3, CORAL, 0.3, { entra = 0.04, veces = 2, corre = 4, brillo = 1.4, suma = 0.4, color2 = MAGENTA })
	sombra(p, 4.2, 0.9)
	Vfx.piso("FxSelloAlba", p, 1, 3.6, 0.8, MAGENTA, { entra = 0.08, gira = 2, brillo = 1.5, suma = 0.35, alfa = { 0, 0, 0.3, 1 } })
	Vfx.piso("FxGrietas", p, 1, 4, 1.2, CORAL, { entra = 0.06, brillo = 1.5, suma = 0.3, alfa = { 0, 0, 0.4, 1 }, giro = n })
	plumas(p + ARRIBA * 3, 3, 12)
	sonar("acero", p, 1.15 + n * 0.05, 0.7)
	sonar("golpazo", p, 1.5, 0.35)
	Dibujo.sacudir(0.3, p)
end
-- Hasta dónde llega una raya que sale de `desde` sin salirse de la torre.
local function hastaLaOrilla(j: Jefe, desde: Vector3, dir: Vector3, largo: number): number
	local info = Config.Enemigos[j.tipo]
	local z = if info and info.jefe then info.jefe.zona else nil
	while z and largo > 8 do
		local p = desde + dir * largo
		if p.X > z.x0 + 5 and p.X < z.x1 - 5 and p.Z > z.z0 + 5 and p.Z < z.z1 - 5 then
			break
		end
		largo -= 3
	end
	return largo
end
-- Deja el ala, se pone al frente parpadeando en blanco, sale como flecha hacia `dir` y se clava al final de su raya.
local VUELO = 0.16
local function dispararEspada(j: Jefe, e: Suyo, i: number, dir: Vector3, largo: number, SALE: number, vuelve: number)
	local r0, de = j.reloj, e.donde[i]
	local k = j.k
	local base = j.suelo.Position
	local lado = V(-dir.Z, 0, dir.X)
	local carga = base + dir * 6 + V(0, 11 * k, 0) + lado * ((i % 2) * 2 - 1) * 1.5
	local punta = (dir - V(0, 0.22, 0)).Unit
	local lista = espada(carga, punta, ARRIBA)
	local corre = hastaLaOrilla(j, base, dir, largo + 6)
	local entra = (dir * 0.7 - V(0, 0.72, 0)).Unit
	local fin = espada(base + dir * corre + V(0, 0.4, 0) - entra * ((HOJA - 1.4) * k), entra, ARRIBA)
	local paso = 0
	e.tarea[i] = function(ahora: number): CFrame?
		local s = ahora - r0
		if s < SALE then
			e.blanco[i] = if s > 0.2 and math.floor(s * 13) % 2 == 0 then 1 else 0.25
			local f = Curva.suave(tramo(s, 0, SALE * 0.6))
			return de:Lerp(lista, f) * CFrame.new(0, Curva.suave(tramo(s, SALE * 0.64, SALE)) * 1.8 * k, 0) -- toma vuelo hacia atrás
		elseif s < SALE + VUELO then
			if paso < 1 then
				paso = 1
				e.blanco[i] = 1
				local hasta = carga + dir * (corre - 6)
				local roza = cercaDeCamara(carga, hasta) < 18 -- si pasa junto a la cámara, delgada y sin sumar: no ciega
				local r = if roza then Pixel.rayo(0.12, 0.35, { CORAL, CORAL, MAGENTA, MAGENTA }) else Pixel.rayo(0.4, 1.5, ALBA)
				r.poner(carga, dir, corre - 6)
				Dibujo.espera(0.16, r.quitar)
				Vfx.raya("FxCintaEnergia", carga, hasta, if roza then 1 else 2.6, CORAL, 0.34, { entra = VUELO, veces = 2, corre = -4, brillo = if roza then 1 else 1.4, suma = if roza then 0 else 0.4, color2 = MAGENTA, w0 = 0.3 })
				if not roza then
					Vfx.aro(carga + dir * 2, dir, 3.4, CORAL, 0.26)
				end
				sonar("filo", carga, 1.3 + i * 0.04, 0.9)
				sonar("soplo", carga, 1.5, 0.6)
			end
			return lista:Lerp(fin, (s - SALE) / VUELO)
		elseif s < vuelve then
			local q = s - SALE - VUELO
			if paso < 2 then
				paso = 2
				e.blanco[i] = 0
				local p = enPiso(j, base + dir * corre)
				Pixel.cuadros(p, 5, ALBA, 0.35)
				Pixel.cubos(p + V(0, 0.6, 0), 5, ALBA, 14, 0.5, 0.5, { hacia = (dir + ARRIBA).Unit })
				plumas(p + ARRIBA * 2, 3, 10)
				Vfx.estrella(p + ARRIBA * 2, 4, C_CLARO, 0.16)
				sonar("acero", p, 1.4, 0.5)
			end
			return fin * CFrame.Angles(vibra(q, 0.16, 5, 38), 0, 0)
		end
		return nil
	end
end

-- ===== Lo que hace =====
local function suma(a: CFrame, b: CFrame): CFrame
	return a * b
end
local acciones: { [string]: Marioneta.Accion } = {}

-- Alguien entra: las seis espadas se desentierran a su alrededor, le apuntan, y el ojo se abre de golpe.
acciones.alerta = {
	sigue = 0.6, entra = 0.12, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		C.tiembla = claves(t, { { -dur, 0 }, { -dur + 0.3, 0.45 }, { -0.5, 0.25 }, { -0.14, 0 }, { 0, 0 }, { 0.04, 0.9 }, { 0.5, 0 } })
		C.pos += V(0, claves(t, { { -dur, -1.1 }, { -0.5, -0.8 }, { -0.14, -2.1, "suave" }, { 0, -2.2 }, { 0.12, 2, "frena" }, { 0.6, 0, "suave" } }), 0)
		C.lam1 = if t < 0 then 0.8 + math.sin(j.reloj * 43) * 0.04 * tramo(t, -dur, -0.5) else claves(t, { { 0, 0.8 }, { 0.04, -0.11 }, { 0.45, -0.11 }, { 0.6, 0.3 } })
		C.lam2 = if t < 0 then 0.45 else 0
		C.lam3 = 0
		C.apaga = claves(t, { { -dur, 0.5 }, { -0.14, 0.4 }, { 0, 0.4 }, { 0.04, 0 } })
		C.brillo = claves(t, { { -0.02, 0 }, { 0.04, 1 }, { 0.6, 0 } })
		local alas = claves(t, { { -dur, -30 }, { -0.5, -30 }, { -0.14, -42, "suave" }, { 0, -43 }, { 0.1, 24, "frena" }, { 0.6, 0, "suave" } })
		C.alaD += alas
		C.alaI += alas
		C.rayosV = claves(t, { { -0.02, 0.2 }, { 0.03, 30 }, { 0.42, 1 } }) -- media vuelta de golpe
		C.iris = (C.iris :: Vector3) * tramo(t, 0, 0.3)
		C.orbV = tramo(t, 0, 0.5)
		C.apunta = claves(t, { { -0.7, 0 }, { -0.35, 1, "suave" }, { 0.08, 1 }, { 0.55, 0, "suave" } })
		C.orbTilt = 8 * tramo(t, 0.1, 0.6)
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			sonar("retumbo", pie(j, 0, 0), 1.2, 0.8)
			if not e.dormia then
				return
			end
			e.dormia = false
			local r0, dur, k = j.reloj, g.dur, j.k
			for i = 1, 6 do
				local de = hincada(j, e, i)
				local sale = 0.3 + (i - 1) * 0.085
				local salio = false
				e.tarea[i] = function(ahora: number): CFrame?
					local s = ahora - r0
					local a = e.orbita + (i - 1) * math.pi / 3
					local fuera = V(math.sin(a), 0, -math.cos(a))
					local alto = j.suelo.Position + fuera * (12.6 * k) + V(0, 16.5 * k, 0)
					if s < sale then -- forcejea en el piso
						return de * CFrame.Angles(math.sin(s * 46 + i) * 0.05 * s / sale, 0, math.cos(s * 39 + i) * 0.05 * s / sale)
					elseif s < dur + 0.04 + i * 0.03 then
						if not salio then
							salio = true
							local p = enPiso(j, de.Position)
							Pixel.cubos(p, 4, LOSA, 13, 0.6, 0.7, { material = LISO })
							Pixel.polvo(p, 4, 1.2, 8)
							sonar("rocas", p, 1.5 + i * 0.06, 0.4)
							sonar("acero", p, 0.9 + i * 0.07, 0.45)
						end
						local f = Curva.frena(tramo(s, sale, sale + 0.34))
						local d = ABAJO
						if j.vista then -- gira la punta hacia quien llegó
							d = d:Lerp(((j.vista :: Vector3) - alto).Unit, Curva.suave(tramo(s, sale + 0.3, sale + 0.58))).Unit
						end
						local apunta = espada(de.Position:Lerp(alto, f), d, V(-fuera.Z, 0, fuera.X))
						return CFrame.new(apunta.Position) * de.Rotation:Lerp(apunta.Rotation, tramo(s, sale, sale + 0.2)) * CFrame.Angles(0, (1 - f) * 5, 0)
					end
					return nil
				end
			end
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = ojoDe(j)
			Pixel.destello(p, 9, ALBA, 0.3)
			Pixel.cuadros(pie(j, 0, 0), 20, ALBA, 0.7)
			Pixel.cubos(p, 10, ALBA, 20, 0.5, 0.6)
			sonar("angel", p, 1.2, 0.9)
			sonar("filo", p, 0.8, 1.1)
			sonar("chasquido", p, 0.7, 1)
			Dibujo.sacudir(0.7, p)
		end },
	},
}

-- Cierra el ojo: tres láminas, tres «clac», y con cada una se apaga un poco más. Lo demás (alas plegadas, espadas que la encierran)
-- lo pone el reposo mientras el servidor diga que sigue cerrado.
acciones.ojo = {
	sigue = 2.6, entra = 0.08, sale = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local tiene = if t < (g.d.dura or 2.5) - 0.05 then 1 else 0
		C.lam1 = math.max(C.lam1, Curva.cae(tramo(t, -0.3, -0.2)) * tiene)
		C.lam2 = math.max(C.lam2, Curva.cae(tramo(t, -0.2, -0.1)) * tiene)
		C.lam3 = math.max(C.lam3, Curva.cae(tramo(t, -0.1, 0)) * tiene)
		C.apaga = math.max(C.apaga, claves(t, { { -0.3, 0 }, { -0.21, 0 }, { -0.2, 0.35 }, { -0.11, 0.35 }, { -0.1, 0.7 }, { -0.01, 0.7 }, { 0, 1 } }) * tiene)
		local clac = 0
		for i = 0, 2 do -- con cada lámina cabecea
			local s = t + 0.2 - i * 0.1
			if s >= 0 then
				clac += math.exp(-s * 16)
			end
		end
		C.pos += V(0, -clac * 0.4, 0)
		C.giro = suma(C.giro, gira(-clac * 3, 0, 0))
		C.iris = (C.iris :: Vector3) * tramo(t, 0, -0.3)
	end,
	marcas = {
		{ t = -0.2, haz = function(j: Jefe)
			sonar("chasquido", ojoDe(j), 0.85, 1.2)
		end },
		{ t = -0.1, haz = function(j: Jefe)
			sonar("chasquido", ojoDe(j), 0.72, 1.3)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = ojoDe(j)
			sonar("chasquido", p, 0.6, 1.5)
			sonar("acero", p, 0.6, 0.8)
			Pixel.cubos(p, 5, Pixel.ORO, 9, 0.35, 0.5)
			Vfx.aro(p, j.suelo.LookVector, 4.5, MAGENTA, 0.4, 1.2) -- el aro que devuelve el golpe
			Vfx.piso("FxAro", pie(j, 0, 0), 9, 4, 0.5, CORAL, { brillo = 1.4, suma = 0.5 })
			Pixel.cuadros(pie(j, 0, 0), 15, Pixel.OBSIDIANA, 0.5)
		end },
	},
}

-- Le pegaron con el ojo cerrado: se enrosca, abre el ojo y da un giro completo con la hoja echada hacia afuera.
acciones.contragolpe = {
	sigue = 0.9, entra = 0.08, sale = 0.35,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local dur = g.dur
		local abre = t >= -0.05
		C.lam1 = if abre then claves(t, { { -0.05, 1 }, { 0, -0.11 }, { 0.6, -0.11 }, { 0.9, 0.3 } }) else 1
		C.lam2, C.lam3 = if abre then 0 else 1, if abre then 0 else 1
		C.apaga = claves(t, { { -dur, 1 }, { -0.2, 0.75 }, { -0.05, 0.3 }, { 0, 0 } })
		C.brillo = claves(t, { { -dur, 0 }, { -0.1, 0.4 }, { 0, 1 }, { 0.3, 1 }, { 0.8, 0 } })
		C.tiembla = claves(t, { { -dur, 0 }, { -0.32, 0.6 }, { -0.14, 0 } })
		local vuelta = claves(t, { { -dur, 0 }, { -0.18, -58, "frena" }, { -0.08, -62 }, { 0.17, 298, "suave" }, { 0.36, 374, "frena" }, { 0.7, 360, "suave" } })
		C.spin = if vuelta >= 360 then vuelta - 360 else vuelta
		C.giro = suma(C.giro, gira(claves(t, { { -dur, 0 }, { -0.18, 13, "frena" }, { -0.08, 15 }, { 0, -50, "acelera" }, { 0.18, -50 }, { 0.48, 9, "suave" }, { 0.9, 0 } }), 0, 0))
		C.pos = V(0, (C.pos :: Vector3).Y + claves(t, { { -dur, 0 }, { -0.18, 1.2, "frena" }, { 0, -2.6, "acelera" }, { 0.2, -2.6 }, { 0.5, 0.8 }, { 0.9, 0 } }), 0)
		local alas = claves(t, { { -dur, -48 }, { -0.1, -56 }, { 0.06, 34, "frena" }, { 0.3, 26 }, { 0.9, 0 } })
		C.alaD, C.alaI = alas, alas
		C.atras = claves(t, { { -0.05, 8 }, { 0.05, 28 }, { 0.3, 20 }, { 0.8, 0 } })
		C.orbR = claves(t, { { -dur, 9 }, { -0.1, 7.2, "suave" }, { 0.1, 19, "frena" }, { 0.9, 13.5 } })
		C.orbV = claves(t, { { -dur, 5 }, { -0.12, 0 }, { 0, 0 }, { 0.05, 16 }, { 0.6, 2 }, { 0.9, 1 } })
		C.orbTilt = claves(t, { { -dur, -18 }, { -0.05, -18 }, { 0.1, 40, "frena" }, { 0.9, 8 } })
		C.caida = claves(t, { { -dur, 62 }, { -0.05, 70 }, { 0.08, -16, "frena" }, { 0.9, 0 } })
		C.yelmo = gira(claves(t, { { -dur, -18 }, { -0.05, -24 }, { 0.05, 6 }, { 0.9, 0 } }), 0, 0)
		C.capa = claves(t, { { -dur, 0 }, { 0, -10 }, { 0.15, -52 }, { 0.9, -6 } })
		C.rayosV = 1 + 20 * tramo(t, -0.05, 0.05) * (1 - tramo(t, 0.3, 0.8))
		if t > -0.08 and t < 0.2 and j.reloj > e.chispa then -- la estela de la punta
			e.chispa = j.reloj + 0.025
			Pixel.cubos(puntaDe(j), 1, ALBA, 5, 0.9, 0.32, { cae = 8 })
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto)
			local p = ojoDe(j)
			Cine.oscurecer(p, ATARDECER, g.dur + 0.7)
			Pixel.destello(p, 8, { C_BLANCO, C_BLANCO, ALBA[1], ALBA[2] }, 0.34)
			Pixel.juntar(function()
				return ojoDe(j)
			end, 9, 10, ALBA, 0.4, 0.5)
			sonar("chillido", p, 1.3, 0.8)
			sonar("zumbido", p, 1.2, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p, suelo = ojoDe(j), pie(j, 0, 0)
			Pixel.cuadros(suelo, 21, ALBA, 0.45)
			Pixel.destello(p, 10, ALBA, 0.25)
			Pixel.cubos(suelo + V(0, 2, 0), 14, ALBA, 30, 0.6, 0.55, { radio = 6, sube = 0.5 })
			Vfx.tajo(CFrame.new(suelo + ARRIBA * 3) * j.suelo.Rotation, 10.5, -180, 180, 4, SOL, CORAL, 0.34, { entra = 0.1, grueso = 0.7, fondo = MAGENTA })
			sombra(suelo, 12, 0.6)
			Vfx.corte(p, 30, 45, MAGENTA, 0.34)
			Vfx.corte(p, 30, -45, MAGENTA, 0.34)
			Vfx.corte(p, 24, 45, SOL, 0.24)
			Vfx.corte(p, 24, -45, SOL, 0.24)
			plumas(p, 6, 22)
			sonar("tajo", p, 0.7, 1.4)
			sonar("filo", p, 1, 1.2)
			Dibujo.sacudir(0.9, p)
		end },
	},
}

-- Picada y Juicio: sube, se queda en cruz allá arriba, se congela un instante y cae de punta. Queda clavada, vibrando, sin defensa.
local function clavarse(j: Jefe, C: Canales, t: number, g: Gesto, sube: number, juicio: boolean)
	local dur, clava = g.dur, g.d.clava or 1.6
	local dos = j.fase == 2
	local alto0: number = (C.pos :: Vector3).Y
	local hondo = if dos then -3.3 else -0.9
	local arriba = alto0 + sube
	local y = claves(t, {
		{ -dur, alto0 }, { -dur + 0.13, alto0 - 1.5, "suave" }, { -dur + 0.56, arriba - 1, "frena" }, { -0.3, arriba, "suave" }, { -0.17, arriba + 0.3 },
		{ 0, hondo, "cae" }, { 0.06, hondo - 0.55, "frena" }, { 0.22, hondo, "suave" },
		{ clava - 0.5, hondo }, { clava - 0.38, hondo + 0.5, "frena" }, { clava - 0.2, hondo + 0.4 }, { clava - 0.08, hondo + 1.1, "frena" }, { clava, hondo + 1 },
		{ clava + 0.22, alto0 + 1.6, "frena" }, { clava + 0.5, alto0, "suave" },
	})
	local dentro = 1 - tramo(t, -dur, -dur + 0.3) + tramo(t, clava + 0.1, clava + 0.5) -- cuánto queda del vaivén de siempre
	C.pos = V((C.pos :: Vector3).X * dentro, y, (C.pos :: Vector3).Z * dentro)
	-- cae como taladro (la Picada); el Juicio baja derecho, empuñada
	local vuelta = if juicio then 0 else claves(t, { { -0.3, 0 }, { -0.17, -24, "suave" }, { 0, 360, "cae" } })
	C.spin = if vuelta >= 360 then 0 else vuelta
	local tirones = claves(t, { { clava - 0.5, 0 }, { clava - 0.38, 5 }, { clava - 0.25, -3.5 }, { clava - 0.08, 4 }, { clava + 0.1, 0 } })
	C.giro = (C.giro :: CFrame):Lerp(NADA, 1 - dentro) * gira(
		claves(t, { { -dur, 0 }, { -dur + 0.13, 9, "suave" }, { -dur + 0.5, -6 }, { -0.3, 0 }, { 0, if juicio then -7 else 0 }, { clava, if juicio then -7 else 0 }, { clava + 0.3, 0 } }) + math.deg(vibra(t, 0.09, 4.5, 34)) + tirones,
		0,
		math.deg(vibra(t, 0.07, 4, 29)) + (if juicio then 5 * tramo(t, -0.02, 0.02) * (1 - tramo(t, clava, clava + 0.3)) else 0)
	)
	local alas = claves(t, {
		{ -dur, 0 }, { -dur + 0.13, 24, "suave" }, { -dur + 0.34, -36, "acelera" }, { -dur + 0.62, 8 }, { -0.3, 27, "suave" }, { -0.17, 29 },
		{ 0, 64, "acelera" }, { 0.1, -34, "frena" }, { clava - 0.5, -26 }, { clava, -30 }, { clava + 0.2, 20, "frena" }, { clava + 0.5, 0 },
	})
	local resopla = if t > 0.3 and t < clava - 0.5 then math.sin(t * 5.4) * 6 else 0
	C.alaD, C.alaI = alas + resopla, alas + resopla
	C.atras = 0
	if t < 0 then -- arriba, con el ojo de par en par clavado en ti
		C.lam1, C.lam2, C.lam3 = -0.11 * tramo(t, -dur, -dur + 0.3), 0, 0
		C.iris = (C.iris :: Vector3):Lerp(V(0, -0.34, 0), tramo(t, -dur + 0.2, -dur + 0.6))
	end
	C.rayosV = claves(t, { { -dur, 1 }, { -0.3, 16 }, { 0, 22 }, { 0.05, 0.2 }, { clava, 0.3 }, { clava + 0.5, 1 } })
	C.brillo = claves(t, { { -dur, 0 }, { -0.25, 0.9 }, { 0.1, 1 }, { 0.5, 0 } })
	C.tiembla = claves(t, { { -0.32, 0 }, { -0.22, 0.5 }, { -0.17, 0 }, { 0, 0 }, { 0.02, 1.3 }, { 0.35, 0 } })
	-- las seis suben con ella en corona, con las puntas hacia abajo; al clavarse quedan colgando, sin dueña
	C.orbY = claves(t, { { -dur, 19 }, { -dur + 0.6, sube + 15, "frena" }, { -0.17, sube + 16 }, { 0.1, 15.5, "acelera" }, { clava, 14.5 }, { clava + 0.5, 19 } })
	C.orbR = claves(t, { { -dur, 13.5 }, { -0.3, 10 }, { 0.12, 16.5, "frena" }, { clava + 0.5, 13.5 } })
	C.orbV = claves(t, { { -dur, 1 }, { -0.3, 5 }, { 0, 7 }, { 0.2, 0.3 }, { clava, 0.3 }, { clava + 0.5, 1 } })
	C.orbTilt = claves(t, { { -dur, 8 }, { -0.3, -12 }, { 0.15, 14 }, { clava + 0.5, 8 } })
	C.abanico = claves(t, { { -dur, 1 }, { -0.3, 1.22, "suave" }, { 0, 0.7 }, { 0.12, 1 }, { clava + 0.5, 1 } })
	C.caida = claves(t, { { -dur, 0 }, { -0.17, -8 }, { 0, -34, "acelera" }, { 0.14, 78, "frena" }, { clava, 70 }, { clava + 0.5, 0 } })
	-- el caballero: la levanta con los dos guanteletes y se va de cara con el golpe
	C.yelmo = gira(claves(t, { { -dur, 0 }, { -dur + 0.5, 14, "frena" }, { -0.17, -12, "suave" }, { 0.06, -30, "acelera" }, { 0.5, -22 }, { clava, -20 }, { clava + 0.5, 0 } }), 0, vibra(t, 4, 3, 20))
	C.yelmoY = claves(t, { { -0.02, 0 }, { 0.07, -1.1 }, { 0.3, -0.5 }, { clava + 0.4, 0 } })
	C.hombros = claves(t, { { -dur, 0 }, { -dur + 0.5, 1.3, "frena" }, { -0.17, 1.4 }, { 0.05, -1.5, "acelera" }, { 0.4, -0.8 }, { clava, -0.8 }, { clava + 0.5, 0 } })
	C.hombroZ = claves(t, { { -dur, 0 }, { -dur + 0.5, 14, "frena" }, { -0.17, 14 }, { 0.05, -10 }, { clava, -8 }, { clava + 0.5, 0 } })
	C.aprieta = claves(t, { { -dur, 0 }, { -dur + 0.3, 1 }, { clava, 1 }, { clava + 0.5, 0 } })
	C.capa = claves(t, { { -dur, -6 }, { -dur + 0.4, 2 }, { -0.3, -26, "suave" }, { -0.17, -30 }, { 0, -128, "acelera" }, { 0.2, -30 }, { 0.6, 0 }, { clava, -2 }, { clava + 0.5, -6 } })
end
local function alClavarse(j: Jefe, tam: number, fuerza: number)
	local p = pie(j, 0, 0)
	Pixel.impacto(p, tam, ALBA, if j.fase == 1 then ROCA else LOSA)
	Vfx.raya("FxCintaEnergia", p + ARRIBA * 46, p + ARRIBA * 4, tam * 0.8, MAGENTA, 0.45, { entra = 0.03, veces = 2, corre = 5, brillo = 1.2, suma = 0.2, color2 = MORADO, w0 = 0.2 })
	Vfx.raya("FxCintaEnergia", p + ARRIBA * 46, p + ARRIBA * 4, tam * 0.45, SOL, 0.4, { entra = 0.03, veces = 2, corre = 6, brillo = 1.5, suma = 0.45, color2 = CORAL, w0 = 0.2 })
	sombra(p, tam * 1.15, 1.2)
	sol(p + ARRIBA * 3, tam * 1.6, 0.8)
	Vfx.rachas(p + ARRIBA * 2, ARRIBA, 8, tam * 0.8, 60, 80, MAGENTA)
	Vfx.piso("FxSelloAlba", p, 2, tam, 1.2, MAGENTA, { entra = 0.12, gira = 1.5, brillo = 1.5, suma = 0.35, alfa = { 0, 0, 0.2, 1 } })
	Vfx.piso("FxAro", p, 2, tam * 1.2, 0.45, CORAL, { brillo = 1.5, suma = 0.4 })
	Vfx.piso("FxGrietas", p, tam * 0.4, tam, 1.6, CORAL, { entra = 0.08, brillo = 1.5, suma = 0.3, alfa = { 0, 0, 0.4, 1 } })
	plumas(p + ARRIBA * 6, 8, 20)
	Cine.impacto(p, C_ROSA)
	sonar("golpazo", p, 0.7, 1.3)
	sonar("acero", p, 0.6, 1.2)
	sonar("rocas", p, 0.9, 1)
	Dibujo.sacudir(fuerza, p)
end
local function alSubir(j: Jefe)
	local p = pie(j, 0, 0)
	Pixel.polvo(p, 10, 2, 14)
	Pixel.cuadros(p, 12, ALBA, 0.4)
	Vfx.raya("FxCintaViento", p, p + ARRIBA * 26, 5, CORAL, 0.45, { entra = 0.25, veces = 2, corre = -4, brillo = 1.3, suma = 0.35, color2 = MAGENTA })
	plumas(p + ARRIBA * 4, 5, 12)
	sonar("soplo", p, 0.7, 1.2)
	sonar("ascenso", ojoDe(j), 1.1, 0.7)
end
local function alZafarse(j: Jefe)
	local p = pie(j, 0, 0)
	Pixel.polvo(p, 8, 1.8, 12)
	Pixel.cubos(p, 8, if j.fase == 1 then ROCA else LOSA, 16, 0.7, 0.8, { material = LISO, radio = 2 })
	sonar("raspar", p, 1.2, 0.9)
	sonar("rocas", p, 1.3, 0.5)
end
local function destelloEnLaPunta(j: Jefe)
	local p = puntaDe(j)
	Pixel.destello(p, 6, ALBA, 0.22)
	sonar("filo", p, 1.5, 1)
end
acciones.picada = {
	sigue = 2.1, entra = 0.12, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		clavarse(j, C, t, g, 14, false)
	end,
	marcas = {
		{ t = -9, haz = alSubir },
		{ t = -0.3, haz = function(j: Jefe)
			destelloEnLaPunta(j)
			Cine.oscurecer(puntaDe(j), ATARDECER, 0.9) -- atardece un instante: a pleno sol su luz se lava
		end },
		{ t = 0, haz = function(j: Jefe)
			alClavarse(j, 12, 1.2)
		end },
		{ t = 1.52, haz = alZafarse },
	},
}

-- Trompo: se acuesta con el ojo al cielo y gira sobre su eje mientras avanza; la roca raspa el piso. Sale mareada.
local VUELTAS = 760 -- grados por segundo
acciones.trompo = {
	sigue = 3.4, entra = 0.15, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local dur, dura = g.dur, g.d.dura or 2.2
		local fin = t - dura
		local echa = if g.d.otra then 1 else Curva.suave(tramo(t, -dur, -0.32))
		local acuesta = if fin < 0 then echa else 1 - Curva.suave(tramo(fin, 0.2, 0.8))
		local ang: number
		if t < 0 then
			ang = claves(t, { { -dur, 0 }, { -0.14, -70, "suave" }, { 0, -76 } }) -- toma vuelo al revés y se congela
			e.paro = false
		else
			local tt = math.min(t, dura)
			ang = -76 + VUELTAS * (tt - 0.22 * (1 - math.exp(-tt / 0.22)))
			if fin > 0 then -- se le acaba la cuerda: frena y termina de frente
				local s = math.min(fin, 0.7)
				local crudo = ang + VUELTAS * 0.35
				ang += VUELTAS * (s - s * s / 1.4) + (math.ceil(crudo / 360) * 360 - crudo) * Curva.suave(s / 0.7)
			end
		end
		C.spin = if fin >= 0.7 then 0 elseif ang < 0 then ang else ang % 360
		C.acuesta = acuesta
		local alto0: number = (C.pos :: Vector3).Y
		local base = if j.fase == 1 then 5.3 else 4.2 -- a qué altura gira: lo justo para que la roca roce el piso
		local tumbo = if fin > 0 then math.sin(fin * 8) * 15 * tramo(fin, 0.1, 0.4) * (1 - tramo(fin, 0.5, 1.2)) else 0
		C.pos = V(0, alto0 + (base - EJE.Y - alto0) * acuesta + claves(t, { { -dur, 0 }, { -dur + 0.3, 1.2 }, { -0.14, 0 } }) + math.abs(tumbo) * 0.05, 0)
		C.giro = (C.giro :: CFrame):Lerp(NADA, acuesta) * gira(tumbo, 0, if fin > 0 then math.cos(fin * 8) * 15 * tramo(fin, 0.1, 0.4) * (1 - tramo(fin, 0.5, 1.2)) else 0)
		local girando = if t > 0 and fin < 0.3 then 1 else 0
		C.alaD = (C.alaD :: number) * (1 - acuesta) + 4 * acuesta + girando * 10
		C.alaI = (C.alaI :: number) * (1 - acuesta) + 4 * acuesta + girando * 10
		C.atras = (1 - girando) * 0 + girando * 14
		C.lam1 = math.min(C.lam1, 0.3 - 0.41 * acuesta)
		if fin > 0 and fin < 1.2 then -- mareada: el iris da vueltas
			C.iris = V(math.cos(fin * 11), math.sin(fin * 11), 0) * 0.3
		end
		C.brillo = math.max(C.brillo, 0.7 * girando)
		C.tiembla = claves(t, { { -0.4, 0 }, { -0.2, 0.5 }, { -0.14, 0 } })
		C.rayosV = 1 + girando * 8
		-- las seis bajan y se abren como una corona de cuchillas que gira con ella
		C.orbR = 13.5 + acuesta * 1.5
		C.orbY = 19 - acuesta * 5
		C.orbV = 1 + acuesta * 8
		C.orbTilt = 8 + acuesta * 50
		C.caida = (C.caida :: number) * (1 - acuesta) - 26 * acuesta
		C.capa = (C.capa :: number) * (1 - acuesta) - 14 * acuesta
		C.yelmo = (C.yelmo :: CFrame):Lerp(gira(-10, 0, 0), acuesta)
		e.eje = CFrame.new((EJE + (C.pos :: Vector3)) * j.k) * CFrame.Angles(0, rad(C.spin), 0)
		if t > 0 and fin < 0 and j.reloj > e.chispa then -- chispas donde raspa
			e.chispa = j.reloj + 0.06
			local p = enPiso(j, puntaDe(j))
			Pixel.cubos(p, 1, ALBA, 15, 0.55, 0.4, { cae = 50 })
			if math.floor(j.reloj * 5) % 2 == 0 then
				Pixel.cubos(p, 1, if j.fase == 1 then ROCA else LOSA, 12, 0.6, 0.6, { material = LISO })
			end
			if j.reloj > e.polvo then -- la polvareda que va dejando
				e.polvo = j.reloj + 0.16
				Pixel.polvo(p, 3, 2.1, 9)
			end
		elseif fin >= 0 and not e.paro then
			e.paro = true
			local p = pie(j, 0, 0)
			Pixel.polvo(p, 10, 2.2, 16)
			sonar("raspar", p, 0.8, 1.1)
			Dibujo.sacudir(0.4, p)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("raspar", pie(j, 0, 0), 0.6, 0.9)
			sonar("ascenso", ojoDe(j), 0.8, 0.6)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = pie(j, 0, 0)
			Pixel.polvo(p, 10, 2.4, 20)
			Pixel.cuadros(p, 26, ALBA, 0.4)
			sonar("propulsor", p, 1.1, 0.9)
			sonar("viento", p, 1.4, 1.1)
			sonar("filo", p, 0.7, 1)
			Dibujo.sacudir(0.6, p)
			local e: Suyo = j.propio
			local dura: number = g.d.dura or 1.5
			Pixel.estela(function(): CFrame?
				return if j.gesto == g and not j.muerto and j.reloj < g.inicio + g.dur + dura + 0.12 then j.suelo * e.eje else nil
			end, { 11.8 * j.k, 13.4 * j.k }, 125, ALBA)
			-- tornado pegado al piso que va con ella, y chispas en la orilla
			local tic, vuelta = 1, 0
			Pixel.animar(function(dt: number)
				if j.gesto ~= g or j.muerto or j.reloj > g.inicio + g.dur + dura then
					return false
				end
				tic += dt
				if tic >= 0.16 then
					tic = 0
					vuelta += 1
					local c = enPiso(j, (j.suelo * e.eje).Position)
					local r = 12.6 * j.k
					Vfx.piso("FxAro", c, r * 0.96, r, 0.34, MORADO, { brillo = 1, suma = 0, alfa = { 0.25, 0.3, 0.6, 1 }, alto = 0.46 })
					Vfx.espiral(c, r * 0.5, r, 4.5, 2, 2.4, if vuelta % 2 == 0 then CORAL else SOL, MAGENTA, 0.2, { entra = 0.14, suma = 0.4 })
					local a = vuelta * 2.4
					local q = c + V(math.cos(a), 0, math.sin(a)) * r
					Vfx.chispas(q + ARRIBA, V(-math.sin(a), 0.6, math.cos(a)), 4, 34, 24, SOL, CORAL)
					if vuelta % 3 == 0 then
						plumas(c + ARRIBA * 3, 2, 16)
					end
				end
				return true
			end)
		end },
	},
}

-- Lluvia de espadas: las manda al cielo y las hace caer una por una; con cada una da un aletazo, como quien dirige.
-- Dónde cae cada una lo va diciendo el servidor sobre la marcha (va siguiendo a la gente).
local function lugarDeLluvia(e: Suyo, i: number): Vector3?
	local r = e.raiz
	local p = if r and r.Parent then r:GetAttribute("PuntoL" .. i) else nil
	return if typeof(p) == "Vector3" then p else nil
end
acciones.lluvia = {
	sigue = 2.7, entra = 0.15, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local dur, entre = g.dur, g.d.entre or 0.4
		local fin = 5 * entre
		-- cada espada sale cuando el servidor dice dónde va, y al caer levanta el piso
		local puntos: { Vector3 }, cayo: { [number]: boolean } = g.d.puntos or {}, g.d.cayo or {}
		g.d.puntos, g.d.cayo = puntos, cayo
		for i = 1, 6 do
			local cae = (i - 1) * entre
			if not puntos[i] and t < cae - 0.3 then
				local p = lugarDeLluvia(e, i)
				if p and p.Y == g.d.serie then
					puntos[i] = V(p.X, 0, p.Z)
					lloverEspada(j, e, i, puntos[i], cae - t, (g.d.quedan or 3) - (i - 1) * 0.2)
				end
			elseif puntos[i] and not cayo[i] and t >= cae then
				cayo[i] = true
				alCaerEspada(j, puntos[i], i)
			end
		end
		C.pos += V(0, claves(t, { { -dur, 0 }, { -dur + 0.15, -0.9, "suave" }, { -dur + 0.5, 2.8, "frena" }, { fin, 2.3 }, { fin + 0.6, 0, "suave" } }), 0)
		local alza = claves(t, { { -dur, 0 }, { -dur + 0.15, -18, "suave" }, { -dur + 0.42, 32, "frena" }, { fin, 24 }, { fin + 0.6, 0, "suave" } })
		local aletazo = { 0, 0 }
		for i = 0, 5 do
			local s = t - i * entre
			if s > -0.07 then
				aletazo[i % 2 + 1] += -38 * math.exp(-math.max(s, 0) * 8) * tramo(s, -0.07, 0)
			end
		end
		C.alaD += alza + aletazo[1]
		C.alaI += alza + aletazo[2]
		C.giro = suma(C.giro, gira(claves(t, { { -dur, 0 }, { -dur + 0.42, 10, "frena" }, { 0, 6 }, { fin, -4 }, { fin + 0.6, 0 } }), 0, (aletazo[1] - aletazo[2]) * 0.14))
		C.rayosV = 1 + 13 * tramo(t, -dur, -dur + 0.5) * (1 - tramo(t, fin, fin + 0.5))
		C.brillo = claves(t, { { -dur, 0 }, { -dur + 0.45, 0.8 }, { fin, 0.5 }, { fin + 0.5, 0 } })
		C.lam1 = math.min(C.lam1, 0.3 - 0.41 * tramo(t, -dur, -dur + 0.4) * (1 - tramo(t, fin, fin + 0.6)))
		C.yelmo = suma(C.yelmo, gira(claves(t, { { -dur, 0 }, { -dur + 0.45, 20, "frena" }, { 0, 8 }, { fin, -10 }, { fin + 0.6, 0 } }), 0, 0))
		C.hombros = claves(t, { { -dur, 0 }, { -dur + 0.45, 1.1, "frena" }, { fin, 0.5 }, { fin + 0.6, 0 } })
		C.capa += claves(t, { { -dur, 0 }, { -dur + 0.45, -16, "frena" }, { fin + 0.6, 0 } })
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ascenso", ojoDe(j), 1.3, 0.9)
			sonar("acero", ojoDe(j), 1.2, 0.7)
		end },
	},
}

-- Ola de luz: echa la punta atrás y arriba, se congela, y da un tajo de arriba abajo. La franja de luz la manda el servidor.
acciones.ola = {
	sigue = 0.9, entra = 0.12, sale = 0.4,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local pos: Vector3 = C.pos
		local corte = claves(t, { { -dur, 0 }, { -dur + 0.12, 11, "suave" }, { -0.24, -112, "suave" }, { -0.12, -118 }, { 0, 38, "cae" }, { 0.07, 60, "frena" }, { 0.36, 44, "suave" }, { 0.9, 0, "suave" } })
		local y = claves(t, { { -dur, 0 }, { -0.24, 4.5, "suave" }, { -0.12, 4.8 }, { 0, -0.6, "cae" }, { 0.3, 0.5 }, { 0.9, 0 } })
		local z = claves(t, { { -dur, 0 }, { -0.24, 2.4, "suave" }, { -0.12, 2.6 }, { 0, -2.8, "cae" }, { 0.4, -1.5 }, { 0.9, 0 } })
		C.pos = V(pos.X * 0.3, pos.Y + y, pos.Z * 0.3 + z)
		C.giro = (C.giro :: CFrame):Lerp(NADA, 0.7) * gira(corte, 0, 0)
		local alas = claves(t, { { -dur, 0 }, { -0.24, 32, "suave" }, { -0.12, 34 }, { 0, -32, "cae" }, { 0.3, 12 }, { 0.9, 0 } })
		C.alaD += alas
		C.alaI += alas
		C.atras = claves(t, { { -dur, 0 }, { -0.24, 26, "suave" }, { 0, -8, "cae" }, { 0.9, 0 } })
		C.lam1 = math.min(C.lam1, 0.3 - 0.41 * tramo(t, -dur, -0.3) * (1 - tramo(t, 0.4, 0.9)))
		C.brillo = claves(t, { { -dur, 0 }, { -0.12, 1, "acelera" }, { 0.15, 1 }, { 0.7, 0 } })
		C.tiembla = claves(t, { { -0.4, 0 }, { -0.22, 0.5 }, { -0.12, 0 }, { 0, 0 }, { 0.02, 0.8 }, { 0.3, 0 } })
		C.rayosV = 1 + 14 * tramo(t, -dur, -0.12) * (1 - tramo(t, 0.1, 0.6))
		-- las seis se detienen y le apuntan a quien va la ola
		C.orbV = claves(t, { { -dur, 1 }, { -0.4, 0 }, { 0.2, 0 }, { 0.9, 1 } })
		C.apunta = claves(t, { { -dur, 0 }, { -0.35, 1, "suave" }, { 0.2, 1 }, { 0.7, 0, "suave" } })
		C.abanico = claves(t, { { -dur, 1 }, { -0.24, 1.25, "suave" }, { 0, 0.8, "cae" }, { 0.9, 1 } })
		C.caida = claves(t, { { -dur, 0 }, { -0.24, -22, "suave" }, { 0, 30, "cae" }, { 0.9, 0 } })
		C.yelmo = gira(claves(t, { { -dur, 0 }, { -0.24, 16, "suave" }, { 0.04, -24, "cae" }, { 0.9, 0 } }), 0, 0)
		C.hombros = claves(t, { { -dur, 0 }, { -0.24, 1.3, "suave" }, { 0.04, -0.9, "cae" }, { 0.9, 0 } })
		C.hombroZ = claves(t, { { -dur, 0 }, { -0.24, 12, "suave" }, { 0.04, -6, "cae" }, { 0.9, 0 } })
		C.aprieta = tramo(t, -dur, -0.3) * (1 - tramo(t, 0.5, 0.9))
		C.capa = claves(t, { { -dur, -6 }, { -0.24, 4 }, { 0.05, -46, "cae" }, { 0.9, -6 } })
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			Pixel.juntar(function()
				return puntaDe(j)
			end, 10, 14, ALBA, 0.5, 0.6)
			sonar("magia", ojoDe(j), 1.2, 0.9)
		end },
		{ t = -0.13, haz = destelloEnLaPunta },
		{ t = 0, haz = function(j: Jefe)
			local p = pie(j, 0, -6)
			Pixel.destello(p + V(0, 3, 0), 10, ALBA, 0.26)
			Pixel.cubos(p, 14, ALBA, 30, 0.7, 0.6, { hacia = (j.suelo.LookVector + V(0, 0.5, 0)).Unit, abre = 0.25 })
			Pixel.cubos(p, 6, LOSA, 18, 0.8, 0.8, { material = LISO })
			sonar("tajo", p, 0.6, 1.5)
			sonar("explosion", p, 1.5, 0.45)
			Dibujo.sacudir(0.8, p)
		end },
	},
}

-- Juicio del alba: el caballero la levanta con los dos guanteletes, las seis se van a su lugar alrededor, y la clava.
-- Dónde va a clavarse: lo dice el servidor en cuanto lo decide (antes de eso, nada).
local function lugarDeJuicio(j: Jefe, g: Gesto): Vector3?
	local e: Suyo = j.propio
	local lugar: Vector3? = g.d.lugar
	if not lugar then
		local r = e.raiz
		local p = if r and r.Parent then r:GetAttribute("PuntoJ") else nil
		if typeof(p) == "Vector3" then
			lugar = V(math.round(p.X / 2) * 2, 0, math.round(p.Z / 2) * 2)
			g.d.lugar = lugar
		end
	end
	return lugar
end
local function ruedaDeJuicio(j: Jefe, g: Gesto, i: number): Vector3?
	local lugar = lugarDeJuicio(j, g)
	if not lugar then
		return nil
	end
	local a = rad((i - 1) * 60 + 30)
	local p = lugar + V(math.sin(a), 0, math.cos(a)) * (g.d.rueda or 13)
	return V(math.floor(p.X / 2) * 2 + 1, 0, math.floor(p.Z / 2) * 2 + 1)
end
local function tandaDeJuicio(tanda: number): (Jefe, Gesto) -> ()
	return function(j: Jefe, g: Gesto)
		for i = 1, 6 do
			local p = if (i - 1) % 2 == tanda then ruedaDeJuicio(j, g, i) else nil
			if p then
				alCaerEspada(j, p, i)
			end
		end
	end
end
acciones.juicio = {
	sigue = 2.6, entra = 0.15, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		clavarse(j, C, t, g, 20, true)
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			alSubir(j)
			sonar("leon", ojoDe(j), 0.7, 0.8)
		end },
		{ t = -1.2, haz = function(j: Jefe, g: Gesto) -- en cuanto se sabe dónde va a caer, las seis se van a su lugar
			local e: Suyo = j.propio
			local intentos = 0
			local function mandar()
				if j.gesto ~= g or j.muerto then
					return
				end
				intentos += 1
				if not lugarDeJuicio(j, g) then
					if intentos < 10 then
						Dibujo.espera(0.05, mandar)
					end
					return
				end
				local falta = g.inicio + g.dur - j.reloj
				for i = 1, 6 do
					local p = ruedaDeJuicio(j, g, i)
					if p then
						local cae = falta + 0.15 + ((i - 1) % 2) * (g.d.tanda or 0.4)
						lloverEspada(j, e, i, p, cae, falta + (g.d.clava or 2) + 0.3 - cae)
					end
				end
			end
			mandar()
			Pixel.juntar(function()
				return puntaDe(j)
			end, 12, 18, ALBA, 0.55, 1)
			sonar("ascenso", ojoDe(j), 0.9, 1.1)
			-- atardece y sale un sol enorme detrás de donde va a caer, visto desde quien juega
			local donde = lugarDeJuicio(j, g) or pie(j, 0, 0)
			Cine.oscurecer(donde, ATARDECER, 2.5)
			local cam = workspace.CurrentCamera
			local mira = if cam then V(donde.X - cam.CFrame.Position.X, 0, donde.Z - cam.CFrame.Position.Z) else -j.suelo.LookVector
			local atras = if mira.Magnitude > 1 then mira.Unit else -j.suelo.LookVector
			local plano = CFrame.lookAlong(Vector3.zero, atras) * CFrame.Angles(math.pi / 2, 0, 0)
			local centro = V(donde.X, PISO + 24, donde.Z) + atras * 26
			for n, nombre in { "SolAlba", "SolAlbaB" } do
				Vfx.mueve(nombre, 2.2, function(f: number)
					local sale = 1 - (1 - math.min(1, f * 3.5)) ^ 3
					return CFrame.new(centro + atras * (n * 2) - ARRIBA * (1 - sale) * 14) * plano * CFrame.Angles(0, f * (if n == 1 then 1 else -1.6), 0), (if n == 1 then 1.5 else 2) * j.k * math.max(0.03, sale * math.clamp((1 - f) * 7, 0, 1))
				end, { color = if n == 1 then SOL else CORAL, velo = if n == 1 then SOL else CORAL, claro = 0.5 })
			end
			Vfx.motas("FxHalo", CFrame.new(centro + atras * 6), { n = 1, color = MAGENTA, tam = { 30, 70, 64 }, vida = { 2.2 }, alfa = { 1, 0.25, 0.35, 1 }, brillo = 1, suma = 0.2, z = -3 })
			Vfx.motas("FxRayos", CFrame.new(centro + atras * 5), { n = 1, color = SOL, color2 = CORAL, tam = { 14, 56, 60 }, vida = { 2.2 }, alfa = { 1, 0.35, 0.45, 1 }, gira = { 14 }, brillo = 1.3, suma = 0.5, z = -2 })
			Vfx.motas("FxHalo", CFrame.new(centro), { n = 1, color = C_CLARO, color2 = SOL, tam = { 6, 17, 20 }, vida = { 2.2 }, alfa = { 1, 0.15, 0.2, 1 }, brillo = 1.4, suma = 0.5 })
		end },
		{ t = -0.3, haz = destelloEnLaPunta },
		{ t = 0, haz = function(j: Jefe)
			alClavarse(j, 16, 1.6)
			local p = pie(j, 0, 0)
			Pixel.columna(p, 9, 70, ALBA, 0.7)
			Vfx.pilar(p, 4, 80, SOL, MAGENTA, 0.9)
			Vfx.piso("FxRayos", p, 8, 30, 0.9, SOL, { entra = 0.1, gira = 1, brillo = 1.6, suma = 0.4, alfa = { 0, 0, 0.3, 1 }, alto = 0.6 })
			Vfx.rachas(p + ARRIBA * 3, ARRIBA, 10, 14, 70, 85, CORAL)
			Vfx.motas("FxRayos", Vfx.hacia(p + ARRIBA * 30, ARRIBA), { n = 1, color = CORAL, color2 = SOL, tam = { 10, 40, 46 }, vida = { 0.9 }, vel = { 0.01 }, alfa = { 0.2, 0, 0.4, 1 }, gira = { 60 }, mira = Enum.ParticleOrientation.VelocityPerpendicular, brillo = 1.6, suma = 0.6 })
			Vfx.piso("FxOndas", p, 4, 34, 0.9, CORAL, { brillo = 1.5, suma = 0.4, alto = 0.5 })
			Vfx.piso("FxAro", p, 6, 38, 0.6, MAGENTA, { brillo = 1.5, suma = 0.3, alto = 0.55 })
			sonar("trueno", p, 0.9, 1)
		end },
		{ t = 0.15, haz = tandaDeJuicio(0) },
		{ t = 0.55, haz = tandaDeJuicio(1) },
		{ t = 1.92, haz = alZafarse },
	},
}

-- Alas de espadas: las seis dejan su espalda una por una y salen como flechas. Hacia dónde va cada una lo dice el servidor
-- sobre la marcha (va siguiendo a quien apunta).
acciones.alas = {
	sigue = 2.8, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local dur, entre = g.dur, g.d.entre or 0.3
		local salio: { [number]: Vector3 } = g.d.salio or {}
		g.d.salio = salio
		local r = e.raiz
		local va = 0 -- hacia dónde apunta el disparo de ahora, en grados
		for n = 1, 6 do
			local sale = (n - 1) * entre -- cuándo vuela
			if not salio[n] and t < sale - 0.2 and r and r.Parent then
				local p = r:GetAttribute("PuntoA" .. n)
				if typeof(p) == "Vector3" and p.Y == g.d.serie then
					local dir = V(p.X, 0, p.Z).Unit
					salio[n] = dir
					dispararEspada(j, e, BARRIDO[n], dir, g.d.largo or 64, sale - t, sale - t + (6 - n) * entre + 0.75)
				end
			end
			if salio[n] and t >= sale - dur then
				local rel = j.suelo:VectorToObjectSpace(salio[n])
				va = math.clamp(math.deg(math.atan2(-rel.X, -rel.Z)), -50, 50)
			end
		end
		local giro: number = Marioneta.resorte(j, "alasVa", va, 3, 0.8, 1 / 60)
		local coz, lado = 0, 0
		for n = 0, 5 do
			local s = t - n * entre
			if s >= 0 then
				local c = math.exp(-s * 11)
				coz += c
				lado += c * (if n % 2 == 0 then 1 else -1)
			end
		end
		local dentro = tramo(t, -dur, -dur + 0.35) * (1 - tramo(t, 5 * entre + 0.3, 5 * entre + 1))
		C.pos += V(0, 2.4 * dentro, coz * 0.9)
		C.giro = suma(C.giro, gira(coz * 5 + 4 * dentro, giro * 0.6 * dentro, lado * 3))
		C.alaD += 22 * dentro - coz * 16
		C.alaI += 22 * dentro - coz * 16
		C.brillo = math.max(coz, 0.4 * dentro)
		C.rayosV = 1 + 10 * dentro
		C.lam1 = math.min(C.lam1, 0.14 - 0.25 * dentro)
		C.yelmo = gira(-6 * dentro - coz * 6, giro * 0.4 * dentro, 0)
		C.hombros = 0.7 * dentro - coz * 0.6
		C.hombroZ = 8 * dentro + lado * 6
		C.capa = (C.capa :: number) - 14 * dentro - coz * 26
		C.abanico = 1 + 0.2 * dentro
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe, g: Gesto) -- atardece y abre las alas; cada espada que sale les da un coletazo
			local entre = g.d.entre or 0.3
			local total = g.dur + 5 * entre + 0.9
			Cine.oscurecer(ojoDe(j), ATARDECER, total)
			abrirAlas(j, total, 0.92, function()
				return j.gesto == g and not j.muerto
			end, function(s: number)
				local n = math.clamp(math.floor((s - g.dur) / entre), 0, 5)
				local q = s - g.dur - n * entre
				return if q >= 0 and q < 0.24 then math.sin(q / 0.24 * math.pi) * 16 else 0
			end)
			plumas(ojoDe(j), 6, 22)
		end },
	},
}

-- A media vida. Cierra el ojo y tiembla; la roca y las cadenas se sueltan; los filos se encienden; las seis se abren de alas;
-- el caballero llega pieza por pieza. Un instante de silencio, a oscuras… y abre el ojo.
local LLEGAN = { { "GuanteD", 1.6 }, { "GuanteI", 1.8 }, { "HombreraD", 2 }, { "HombreraI", 2.2 }, { "Yelmo", 2.4 }, { "Capa1", 2.45 }, { "Capa2", 2.52 }, { "Capa3", 2.59 } } :: { { any } }
local LUGAR: { [string]: Vector3 } = {
	GuanteD = V(1.3, 21.1, -0.3), GuanteI = V(-1.3, 22.6, -0.3), HombreraD = V(9, 26, 0), HombreraI = V(-9, 26, 0), Yelmo = V(0, 30.5, 0),
	Capa1 = V(0, 21.7, 2.2), Capa2 = V(0, 14.2, 2.2), Capa3 = V(0, 6.8, 2.2),
}
local function marcasDeFase(dur: number): { Marioneta.Marca }
	local lista: { Marioneta.Marca } = {
		{ t = -9, haz = function(j: Jefe)
			local p = ojoDe(j)
			sonar("retumbo", p, 0.7, 1.2)
			sonar("latido", p, 0.8, 1.2)
			for i = 0, 2 do
				Dibujo.espera(0.1 + i * 0.1, sonar, "chasquido", p, 0.85 - i * 0.12, 1.2)
			end
		end },
		{ t = 0.6 - dur, haz = function(j: Jefe) -- se sueltan la roca y las cadenas
			local e: Suyo = j.propio
			local p = pie(j, 0, 0)
			Pixel.trozos(Marioneta.sueltos(j, ATADURAS, 9), 1.6, function(q: Vector3, tam: number)
				Pixel.polvo(q, 4, tam * 0.6, 9)
				Pixel.cubos(q, 4, ROCA, 12, 0.8, 0.8, { material = LISO })
				sonar("rocas", q, 1.1, 0.5)
			end)
			for _, n in ATADURAS do
				ver(e, n, false)
			end
			Pixel.cubos(puntaDe(j) + V(0, 3, 0), 12, ALBA, 20, 0.6, 0.7)
			sonar("cadenas", p, 0.9, 1.2)
			sonar("derrumbe", p, 1.3, 0.9)
			Dibujo.sacudir(0.8, p)
		end },
		{ t = 1 - dur, haz = function(j: Jefe) -- los filos: de la punta a la guarda
			local e: Suyo = j.propio
			Marioneta.fase(j, 2)
			for _, n in CABALLERO do
				ver(e, n, false)
			end
			for i = 1, 6 do
				ver(e, "Brillo" .. i, false)
			end
			for n = 0, 4 do
				Dibujo.espera(n * 0.05, function()
					if not j.muerto then
						Pixel.destello(Marioneta.lugar(j, "Espada", V(0, 1.5 + n * 3.3, -1)), 4.5, ALBA, 0.2)
					end
				end)
			end
			Pixel.cubos(puntaDe(j), 10, ALBA, 16, 0.5, 0.7, { hacia = ARRIBA, abre = 0.2, cae = 10 })
			sonar("filo", puntaDe(j), 0.7, 1.3)
			sonar("magia", ojoDe(j), 0.9, 1)
		end },
	}
	for i = 1, 6 do -- las seis se encienden
		table.insert(lista, { t = 1.4 + (i - 1) * 0.07 - dur, haz = function(j: Jefe)
			local e: Suyo = j.propio
			ver(e, "Brillo" .. i, true)
			local p = e.donde[i] * V(0, -4 * j.k, 0)
			Pixel.destello(p, 4, ALBA, 0.2)
			sonar("acero", p, 1 + i * 0.08, 0.6)
		end })
	end
	for n, x in LLEGAN do -- el caballero, pieza por pieza: cuadros de luz que se juntan y la pieza que se asienta
		local nombre: string, cuando: number = x[1], x[2]
		local function lugar(j: Jefe): Vector3
			return Marioneta.lugar(j, "Espada", LUGAR[nombre])
		end
		if n <= 5 then
			table.insert(lista, { t = cuando - 0.24 - dur, haz = function(j: Jefe)
				Pixel.juntar(function()
					return lugar(j)
				end, 7, 9, ALBA, 0.55, 0.24)
			end })
		end
		table.insert(lista, { t = cuando - dur, haz = function(j: Jefe)
			local e: Suyo = j.propio
			ver(e, nombre, true)
			e.llega[nombre] = j.reloj
			local p = lugar(j)
			if n <= 5 then
				Pixel.destello(p, if nombre == "Yelmo" then 8 else 5, ALBA, 0.2)
				sonar("choque", p, 0.75 + n * 0.09, 0.9)
				sonar("acero", p, 0.6 + n * 0.08, 0.8)
				Dibujo.sacudir(0.25 + n * 0.06, p)
			else
				Pixel.cubos(p, 3, ALBA, 7, 0.6, 0.5, { cae = 12 })
			end
		end })
	end
	table.insert(lista, { t = -0.45, haz = function(j: Jefe) -- el silencio: todo a oscuras un instante
		Cine.oscurecer(ojoDe(j), ATARDECER, 2.4)
	end })
	table.insert(lista, { t = 0, haz = function(j: Jefe)
		local p, suelo = ojoDe(j), pie(j, 0, 0)
		Cine.impacto(p, C_NARANJA)
		Pixel.destello(p, 30, ALBA, 0.4)
		Pixel.columna(suelo, 11, 90, ALBA, 0.9)
		Pixel.cuadros(suelo, 44, ALBA, 0.8)
		Pixel.onda(suelo, 4, 22, 60, ALBA)
		Pixel.losas(suelo, 15, 5, 4, LOSA, ALBA[2])
		Pixel.cubos(p, 34, ALBA, 44, 0.9, 1.1)
		sol(p, 34, 0.9)
		abrirAlas(j, 1.7, 1.45) -- un instante, enormes
		Vfx.piso("FxSelloAlba", suelo, 4, 24, 1.6, MAGENTA, { entra = 0.2, gira = 1, brillo = 1.6, suma = 0.4, alfa = { 0, 0, 0.2, 1 } })
		Vfx.espiral(suelo, 8, 12, 30, 3, 2.6, SOL, MAGENTA, 0.6, { entra = 0.3, suma = 0.45 })
		Vfx.motas("FxPluma", CFrame.new(p), { n = 18, color = C_CLARO, color2 = SOL, area = V(10, 16, 10), tam = { 1.4, 2.2, 1.6 }, vida = { 1.2, 2 }, vel = { 10, 26 }, abre = 180, cae = 5, freno = 2, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1.6, suma = 0.5 })
		sonar("explosion", p, 0.6, 1.5)
		sonar("angel", p, 0.8, 1.4)
		sonar("leon", p, 0.6, 1.2)
		Dibujo.sacudir(1.5, p)
	end })
	table.sort(lista, function(a: Marioneta.Marca, b: Marioneta.Marca)
		return a.t < b.t
	end)
	return lista
end
local FASE = 2.8 -- lo mismo que en el servidor
acciones.fase = {
	sigue = 0.7, entra = 0.25, sale = 0.6,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		local alto0: number = (C.pos :: Vector3).Y
		C.pos = V(0, alto0 + claves(T, { { 0, 0 }, { 0.5, -1.2, "suave" }, { 0.6, -1.3 }, { 1.2, 6, "frena" }, { 2.6, 6.6 }, { 2.8, 6.2 }, { 2.9, 9, "frena" }, { 3.5, 0, "suave" } }), 0)
		C.tiembla = claves(T, { { 0, 0 }, { 0.55, 1.1, "acelera" }, { 0.64, 0.2 }, { 2.5, 0.3 }, { 2.6, 0 }, { 2.8, 0 }, { 2.84, 1.2 }, { 3.4, 0 } })
		if t < 0 then
			C.lam1, C.lam2, C.lam3 = Curva.cae(tramo(T, 0, 0.1)), Curva.cae(tramo(T, 0.1, 0.2)), Curva.cae(tramo(T, 0.2, 0.3))
		else
			C.lam1, C.lam2, C.lam3 = claves(t, { { 0, 1 }, { 0.04, -0.11 }, { 0.5, -0.11 }, { 0.7, 0.14 } }), 0, 0
		end
		C.apaga = claves(T, { { 0, 0 }, { 0.3, 0.85 }, { 0.98, 0.85 }, { 1.06, 0.25 }, { 2.56, 0.2 }, { 2.62, 1 }, { 2.8, 1 }, { 2.84, 0 } })
		C.brillo = claves(T, { { 1, 0 }, { 1.08, 1 }, { 1.5, 0.3 }, { 2.56, 0.4 }, { 2.62, 0 }, { 2.8, 0 }, { 2.84, 1 }, { 3.2, 0.6 }, { 3.5, 0 } })
		C.grieta = claves(T, { { 0, 0 }, { 0.55, 1, "acelera" } })
		local alas = claves(T, { { 0, 0 }, { 0.5, -40, "suave" }, { 0.6, -44 }, { 1.2, 12, "frena" }, { 2.6, 4 }, { 2.8, -10 }, { 2.87, 36, "frena" }, { 3.5, 9, "suave" } })
		C.alaD, C.alaI = alas, alas
		C.atras = 0
		local vuelta = claves(T, { { 1, 0 }, { 2.56, 360, "suave" } })
		C.spin = if vuelta >= 360 then 0 else vuelta
		C.giro = gira(claves(T, { { 0, 0 }, { 0.5, -8, "suave" }, { 1.2, 6, "frena" }, { 2.6, 0 }, { 2.8, -5 }, { 2.88, 11, "frena" }, { 3.5, 0, "suave" } }), 0, 0)
		C.iris = Vector3.zero
		C.rayosV = claves(T, { { 0, 1 }, { 0.5, 0.1 }, { 1, 0.1 }, { 2.5, 18 }, { 2.62, 0 }, { 2.8, 0 }, { 2.84, 28 }, { 3.5, 1.7 } })
		-- las seis: un remolino mientras sube, y luego se abren a su espalda
		C.forma = Curva.suave(tramo(T, 1.4, 2))
		C.orbR = claves(T, { { 0, 13.5 }, { 0.6, 10 }, { 1.4, 17, "frena" } })
		C.orbY = claves(T, { { 0, 19 }, { 0.6, 17 }, { 1.4, 26, "frena" } })
		C.orbV = claves(T, { { 0, 1 }, { 0.6, 2 }, { 1.3, 9 } })
		C.abanico = claves(T, { { 1.4, 0.4 }, { 2, 0.85, "frena" }, { 2.6, 0.8 }, { 2.8, 0.5 }, { 2.87, 1.3, "frena" }, { 3.5, 1, "suave" } })
		C.caida = claves(T, { { 1.4, 0 }, { 2.6, 0 }, { 2.8, 40 }, { 2.87, -14, "frena" }, { 3.5, 0, "suave" } })
		C.yelmo = gira(claves(T, { { 2.4, -24 }, { 2.8, -26 }, { 2.9, 10, "frena" }, { 3.5, 0, "suave" } }), 0, 0)
		C.yelmoY = 0
		C.hombros = claves(T, { { 2.8, -0.6 }, { 2.9, 1.2, "frena" }, { 3.5, 0 } })
		C.hombroZ = claves(T, { { 2.8, -6 }, { 2.9, 12, "frena" }, { 3.5, 0 } })
		C.aprieta = tramo(T, 1.6, 1.9)
		C.capa = claves(T, { { 2.4, 0 }, { 2.8, 2 }, { 2.9, -44, "frena" }, { 3.5, -6, "suave" } })
	end,
	marcas = marcasDeFase(FASE),
}

-- Su final. El caballero se deshace de arriba hacia abajo, las seis se apagan y caen clavadas en rueda, los filos se apagan,
-- las alas se pliegan, los párpados bajan despacio, y ella se va al centro de su torre. Lo demás (clavarse y encogerse) es `final`.
local SE_VA = { { "Yelmo", -2.4 }, { "HombreraD", -2.2 }, { "HombreraI", -2.05 }, { "Capa1", -1.9 }, { "GuanteI", -1.75 }, { "Capa2", -1.65 }, { "GuanteD", -1.5 }, { "Capa3", -1.4 }, { "Filo", -1.15 } } :: { { any } }
local RUEDA_FINAL = 11
local function marcasDeMuerte(): { Marioneta.Marca }
	local lista: { Marioneta.Marca } = {
		{ t = -9, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local p = ojoDe(j)
			table.clear(e.tarea)
			for i = 1, 6 do
				e.blanco[i] = 0
			end
			Pixel.destello(p, 16, ALBA, 0.35)
			sonar("chillido", p, 0.8, 1.1)
			sonar("cadenas", p, 0.7, 1)
			sonar("retumbo", p, 0.9, 1.1)
			Dibujo.sacudir(1, p)
			if j.fase == 1 then -- la venció antes de transformarse: lo que suelta es la roca
				Pixel.trozos(Marioneta.sueltos(j, ATADURAS, 9), 1.5, function(q: Vector3, tam: number)
					Pixel.polvo(q, 3, tam * 0.6, 8)
				end)
				for _, n in ATADURAS do
					ver(e, n, false)
				end
			end
			-- las seis caen clavadas alrededor del pedestal
			local centro, r0 = casa(j), j.reloj
			for i = 1, 6 do
				local de = e.donde[i]
				local a = rad(i * 60)
				local meta = CFrame.new(centro + V(math.sin(a), 0, math.cos(a)) * RUEDA_FINAL + V(0, CLAVADA * j.k, 0)) * CFrame.Angles(rad(math.sin(i * 2.3) * 8), i * 1.9, rad(math.cos(i * 1.7) * 8))
				local sale, cae = 0.55 + (i - 1) * 0.16, 0.55 + (i - 1) * 0.16 + 0.5
				local alto = de.Position:Lerp(meta.Position, 0.5) + V(0, 12, 0)
				e.tarea[i] = function(ahora: number): CFrame?
					local s = ahora - r0
					if s < sale then -- se le va la fuerza: cuelga y tiembla
						return de * CFrame.new(0, -1.5 * Curva.suave(s / sale), 0) * CFrame.Angles(math.sin(s * 31 + i) * 0.04, 0, 0)
					elseif s < cae then
						local f = (s - sale) / (cae - sale)
						local p = de.Position:Lerp(alto, Curva.frena(math.min(1, f * 2))):Lerp(meta.Position, Curva.cae(f))
						return CFrame.new(p) * de.Rotation:Lerp(meta.Rotation, Curva.suave(f))
					end
					local q = s - cae
					return meta * CFrame.new(0, -0.5 * math.exp(-q * 16), 0) * CFrame.Angles(vibra(q, 0.14, 5, 36), 0, vibra(q, 0.1, 5, 30))
				end
			end
		end },
	}
	for n, x in SE_VA do
		local nombre: string, cuando: number = x[1], x[2]
		table.insert(lista, { t = cuando, haz = function(j: Jefe)
			local e: Suyo = j.propio
			if j.fase ~= 2 then
				return
			end
			local lugar = if nombre == "Filo" then V(0, 8, 0) else LUGAR[nombre]
			local p = Marioneta.lugar(j, "Espada", lugar)
			ver(e, nombre, false)
			Pixel.cubos(p, if n <= 3 then 9 else 6, ALBA, 9, 0.8, 0.9, { cae = 22, sube = 0.5, radio = 2 })
			sonar("chasquido", p, 1.3 - n * 0.07, 0.7)
		end })
	end
	for i = 1, 6 do
		local cae = 0.55 + (i - 1) * 0.16 + 0.5 - 2.7
		table.insert(lista, { t = cae - 0.5, haz = function(j: Jefe)
			local e: Suyo = j.propio
			ver(e, "Brillo" .. i, false)
		end })
		table.insert(lista, { t = cae, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local p = enPiso(j, e.donde[i].Position)
			Pixel.cubos(p, 4, LOSA, 11, 0.6, 0.7, { material = LISO })
			Pixel.polvo(p, 3, 1.1, 7)
			sonar("acero", p, 0.8 + i * 0.05, 0.6)
			Dibujo.sacudir(0.25, p)
		end })
	end
	table.sort(lista, function(a: Marioneta.Marca, b: Marioneta.Marca)
		return a.t < b.t
	end)
	return lista
end
acciones.muerte = {
	sigue = 0, entra = 0.2,
	poner = function(j: Jefe, C: Canales, t: number)
		local lleva = tramo(t, -2.7, -0.1)
		-- se va flotando hasta quedar encima del pedestal, derecha
		local a = j.suelo:PointToObjectSpace(casa(j)) / j.k
		local viaje = Curva.suave(tramo(t, -2.4, -0.45))
		C.pos = V(a.X * viaje, FLOTA[2] + 1.5 + claves(t, { { -2.7, 0 }, { -2.55, -1.6, "frena" }, { -1.4, 2.5, "suave" }, { 0, 4, "suave" } }) + math.sin(j.reloj * 2) * 0.3 * (1 - lleva), a.Z * viaje)
		C.giro = gira(claves(t, { { -2.7, 0 }, { -2.55, 16, "frena" }, { -1.8, -5, "suave" }, { -0.3, 0, "suave" } }), 0, claves(t, { { -2.7, 0 }, { -2.5, -7, "frena" }, { -1.5, 5, "suave" }, { -0.3, 0, "suave" } }))
		C.spin, C.acuesta = 0, 0
		C.tiembla = claves(t, { { -2.7, 1.2 }, { -2.3, 0.2 }, { -0.4, 0 } })
		local alas = claves(t, { { -2.7, 0 }, { -2.55, 30, "frena" }, { -1.6, 4, "suave" }, { -0.3, -56, "suave" } })
		C.alaD, C.alaI = alas + math.sin(j.reloj * 3) * 2 * (1 - lleva), alas - math.sin(j.reloj * 3) * 2 * (1 - lleva)
		C.atras = 10 * lleva
		-- los párpados bajan despacio, uno por uno
		C.lam1 = claves(t, { { -2.7, -0.11 }, { -1.5, 0.1 }, { -0.95, 1, "suave" } })
		C.lam2 = claves(t, { { -1, 0 }, { -0.55, 1, "suave" } })
		C.lam3 = claves(t, { { -0.6, 0 }, { -0.15, 1, "suave" } })
		C.iris = (C.iris :: Vector3) * (1 - tramo(t, -2.4, -1.2)) + V(0, -0.2, 0) * tramo(t, -2, -1)
		C.apaga = claves(t, { { -2.7, 0 }, { -2.6, 0.5 }, { -2.5, 0 }, { -1.3, 0.3 }, { -0.15, 0.92 } }) + (if math.sin(j.reloj * 29) > 0.6 then 0.15 * (1 - lleva) else 0)
		C.brillo = claves(t, { { -2.7, 1 }, { -2.3, 0 } })
		C.rayosV = 1 - lleva
		C.abanico, C.caida, C.forma = 1, 0, if j.fase == 2 then 1 else 0
		C.yelmo = gira(claves(t, { { -2.7, 0 }, { -2.55, 20, "frena" }, { -2.4, -10 } }), 0, 0)
		C.hombros, C.hombroZ = -lleva, -8 * lleva
		C.capa = -6 + 6 * lleva
	end,
	marcas = marcasDeMuerte(),
}

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	for p, clara in e.claras do
		p.Transparency = clara
	end
	table.clear(e.tarea)
	table.clear(e.llega)
	for i = 1, 6 do
		e.blanco[i], e.pintado[i] = 0, -1
	end
	if n == 1 then -- vuelve a empezar: espera con las seis hincadas a su alrededor
		e.despierta, e.dormia = false, false
	end
end

-- Baja de punta al pedestal, se clava y, envuelta en cuadros de luz, se encoge a saltos hasta el tamaño de un arma de verdad.
-- Ahí se queda un momento: es donde empieza la escena en que quien la venció la saca.
local ARMA = 8.5 -- lo que mide al final
local BAJA, ENCOGE, QUEDA, SE_QUITA = 0.5, { 0.95, 1.07, 1.19, 1.31, 1.43, 1.55 }, 2.05, 2.25
local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	local k = j.k
	local centro = casa(j)
	-- atardece, las alas se apagan y se deshojan, y su luz se le escapa hacia arriba
	local ojo = ojoDe(j)
	Cine.oscurecer(ojo, ATARDECER, 3)
	abrirAlas(j, 1.5, 1.1, function()
		return j.modelo.Parent ~= nil
	end)
	sol(ojo, 22, 1.2)
	Vfx.motas("FxBrillo", CFrame.new(ojo), { cada = 14, dura = QUEDA, color = SOL, color2 = C_CLARO, area = V(5, 16 * k, 5), tam = { 0.6, 1.4, 0 }, vida = { 0.8, 1.4 }, vel = { 8, 20 }, abre = 6, brillo = 2.6, suma = 0.8 })
	Vfx.motas("FxPluma", CFrame.new(ojo), { cada = 5, dura = QUEDA, color = C_CLARO, color2 = CORAL, area = V(8, 14 * k, 8), tam = { 1.2, 1.8, 1.4 }, vida = { 1, 1.8 }, vel = { 2, 8 }, abre = 30, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 1.6, suma = 0.5 })
	for i = 0, 3 do
		Dibujo.espera(i * 0.4, function()
			local de = ojo + V(math.cos(i * 2.1) * 3, 0, math.sin(i * 2.1) * 3)
			Vfx.raya("FxCintaEnergia", de, de + ARRIBA * 60, 2.6, if i % 2 == 0 then SOL else CORAL, 0.5, { entra = 0.4, veces = 3, corre = -5, brillo = 1.6, suma = 0.6, color2 = MAGENTA, w0 = 0.3 })
		end)
	end
	local pedestal = centro + V(0, 1, 0)
	local punta = puntaDe(j)
	local eje = CFrame.new(punta) * (e.cuerpo.Rotation)
	local suyas: { { p: BasePart, rel: CFrame, tam: Vector3 } } = {}
	local seis: { { p: BasePart, cf: CFrame } } = {}
	for _, z in j.piezas do
		local p = z.p
		if p.Parent and p.Transparency < 1 then
			if string.match(z.de, "^Vencida") or string.match(z.de, "^Brillo") then
				table.insert(seis, { p = p, cf = p.CFrame })
			else
				table.insert(suyas, { p = p, rel = eje:ToObjectSpace(p.CFrame), tam = p.Size })
			end
		else
			p:Destroy()
		end
	end
	local chica = ARMA / (25 * k)
	local derecha = CFrame.new(pedestal) * j.suelo.Rotation
	local t, paso, clavo = 0, 0, false
	sonar("viento", punta, 1.3, 0.8)
	Pixel.animar(function(dt: number, partes: { BasePart }, cfs: { CFrame })
		t += dt
		if t >= SE_QUITA then
			local p = pedestal + V(0, ARMA * 0.5, 0)
			Pixel.destello(p, 7, ALBA, 0.3)
			Pixel.columna(enPiso(j, pedestal) + V(0, 0.6, 0), 3, 40, ALBA, 0.5)
			Pixel.cubos(p, 12, ALBA, 12, 0.5, 0.8, { cae = 16 })
			for _, x in seis do
				Pixel.cubos(x.cf.Position, 1, ROCA, 7, 0.7, 0.6, { material = LISO })
			end
			j.modelo:Destroy()
			return false
		end
		-- baja y se clava
		local f = Curva.cae(tramo(t, 0, BAJA))
		local hondo = 1.2 - 0.7 * tramo(t, ENCOGE[1], ENCOGE[#ENCOGE]) -- lo que queda metido en la piedra
		local lugar = eje:Lerp(derecha * CFrame.new(0, -hondo, 0), f) * CFrame.Angles(vibra(t - BAJA, 0.07, 5, 33), 0, vibra(t - BAJA, 0.05, 5, 27))
		if t >= BAJA and not clavo then
			clavo = true
			local p = enPiso(j, pedestal) + V(0, 0.6, 0)
			Pixel.cuadros(p, 16, ALBA, 0.6)
			Pixel.destello(pedestal + V(0, 1, 0), 8, ALBA, 0.25)
			Pixel.cubos(pedestal, 12, ROCA, 16, 0.7, 0.8, { material = LISO, radio = 2 })
			Pixel.polvo(p, 8, 1.6, 10)
			Pixel.juntar(function()
				return pedestal + V(0, 9, 0)
			end, 13, 26, ALBA, 0.6, 1.1)
			sonar("acero", pedestal, 0.55, 1.4)
			sonar("golpazo", pedestal, 0.9, 0.9)
			sonar("angel", pedestal, 1, 1.1)
			Dibujo.sacudir(0.8, pedestal)
		end
		-- se encoge a saltos, como todo lo de cuadritos
		local van = 0
		for _, cuando in ENCOGE do
			van += if t >= cuando then 1 else 0
		end
		local escala = chica ^ (van / #ENCOGE)
		if van ~= paso then
			paso = van
			for _, x in suyas do
				x.p.Size = x.tam * escala
			end
			local alto = pedestal + V(0, 25 * k * escala * 0.55, 0)
			Pixel.cuadros(enPiso(j, pedestal) + V(0, 0.6, 0), 6 + (#ENCOGE - van) * 2.4, ALBA, 0.3)
			Pixel.cubos(alto, 5, ALBA, 10, 0.6, 0.5, { cae = 10, radio = 4 * escala })
			sonar("magia", pedestal, 0.9 + van * 0.12, 0.6)
			if van == #ENCOGE then
				Pixel.destello(alto, 9, ALBA, 0.3)
				sonar("filo", pedestal, 1.6, 1)
			end
		end
		for _, x in suyas do
			table.insert(partes, x.p)
			table.insert(cfs, lugar * CFrame.new(x.rel.Position * escala) * x.rel.Rotation)
		end
		-- las seis se hunden al final
		local hunde = Curva.acelera(tramo(t, QUEDA - 0.4, SE_QUITA)) * 9
		if hunde > 0 then
			for _, x in seis do
				table.insert(partes, x.p)
				table.insert(cfs, x.cf - V(0, hunde, 0))
			end
		end
		return true
	end)
	Dibujo.espera(QUEDA, function()
		Dibujo.sonido("victoria", nil, 0.9)
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 4.5,
	empezada = function(j: Jefe)
		local e: Suyo = j.propio
		e.despierta = true
	end,
	estampas = { ALBA = "Alba", ORO = "Alba", PELIGRO = "Alba" },
	usa = { kits = { "PoderLuz", "Escombros" }, dibujos = { "FxPluma", "FxSelloAlba" } },
}
return Guion
