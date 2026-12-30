--!strict
-- Guardián de Piedra: un cubo de templo con piernas cortas y dos puños que flotan. Con menos de media vida pierde las
-- piernas, se abre en trozos alrededor de un ojo de oro y pelea flotando.
-- Las medidas están en studs como se esculpió (de pie mide 24.25): `k` las ajusta al tamaño del juego.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))
local Vfx = require(Raiz:WaitForChild("Vfx"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva
local NADA = CFrame.new()
local PI2 = math.pi * 2

-- las luces que cambian: los símbolos, el oro del ojo, la brasa de adentro y sus venas
local GLIFO, NUCLEO, BRASA, VENA = "#17F2D4", "#FFD34A", "#FF3A10", "#FFB02E"
local TURQUESA, CALIENTE, ORO, APAGADO = C3("#17F2D4"), C3("#FFE9A0"), C3("#FFD34A"), C3("#101820")
local FUEGO, VIVA, HONDA, CENIZA = C3("#E8400E"), C3("#FF7A1E"), C3("#6A1606"), C3("#1C1210")
local CENTRO = V(0, 16.5, 0) -- el corazón, donde gira el cubo
local ZANCADA = 6.4 -- lo que avanza con cada pie
local MEDIO_ALTO, MEDIO_FONDO = 7.75, 7 -- del cubo, para rodar
local QUEMA = 3.6 -- el rayo daña hasta aquí alrededor de su punto (igual que en el servidor)
local VUELTA = 15.95 -- studs por cada cuarto de vuelta: los 64 de la embestida son una vuelta completa
local LADOS = { { q = "D", s = 1 }, { q = "I", s = -1 } }

type Trozo = { n: string, dir: Vector3, lugar: Vector3, ritmo: number, fase: number, sale: Vector3? }
type Suyo = {
	trozos: { Trozo }, giroMano: { [string]: CFrame }, antesMano: { [string]: Vector3 }, pisadas: number, rueda: number, choque: number, parado: number,
	luz: PointLight?, brasas: ParticleEmitter?, motas: ParticleEmitter?, rayo: Pixel.Rayo?, aviso: ((Vector3?) -> ())?, quema: number,
}

local function nuevo(j: Jefe): Suyo
	local azar = Random.new(7)
	local trozos: { Trozo } = {}
	for _, x in j.juntas do
		local n = tonumber(string.match(x.nombre, "^Trozo(%d+)$"))
		if n and n ~= 5 then
			local lugar = x.pivote / j.k
			local d = (lugar - CENTRO) / 8
			-- en el estallido, los ocho de enfrente salen cada uno por su lado, como una rosa de los vientos (igual que en el servidor)
			local rumbo = math.round(math.atan2(d.X, d.Y) / (math.pi / 4)) * (math.pi / 4)
			table.insert(trozos, { n = x.nombre, dir = d, lugar = lugar, ritmo = azar:NextNumber(0.9, 1.7), fase = azar:NextNumber(0, PI2), sale = if n < 10 then V(math.sin(rumbo), 0, -math.cos(rumbo)) else nil })
		end
	end
	local ojo = j.modelo:FindFirstChild("Nucleo_luz2")
	local e: Suyo = {
		trozos = trozos, giroMano = { D = NADA, I = NADA }, antesMano = {}, pisadas = 0, rueda = 0, choque = -1, parado = 0, quema = 0,
		luz = nil, brasas = nil, motas = nil, rayo = nil, aviso = nil,
	}
	if ojo then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = C3("#FFC24A"), 28, 1.6
		l.Parent = ojo
		e.luz = l
	end
	local pecho = j.modelo:FindFirstChild("Trozo5")
	if pecho then
		e.motas = Pixel.emisor(pecho, { hoja = "chispa", colores = { C3("#7CFFEA"), C3("#17F2D4") }, tam = { 0.34, 0.2 }, vida = NumberRange.new(1.2, 2.2), vel = NumberRange.new(1, 3.4), cae = -1.6, ritmo = 7 })
		e.brasas = Pixel.emisor(pecho, { hoja = "chispa", colores = { C3("#FFF0B0"), C3("#FFB02E"), C3("#E04A12") }, tam = { 0.75, 0.5, 0.2 }, vida = NumberRange.new(0.7, 1.7), vel = NumberRange.new(3, 9), cae = -5, freno = 1, ritmo = 26 });
		(e.brasas :: ParticleEmitter).Enabled = false
	end
	return e
end

local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end
local function ojoDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Nucleo", V(0, 16.5, -6.6))
end
local function pie(j: Jefe, x: number, z: number): Vector3
	local p = j.suelo * (V(x, 0, z) * j.k)
	return V(p.X, 0.42, p.Z)
end

-- ===== Lo de siempre =====
local function pisa(f: number): Vector3 -- dónde va un pie según cuánto lleva del paso
	f %= 1
	if f < 0.5 then -- clavado en el piso: se queda atrás mientras el cuerpo avanza
		return V(0, 0, (f * 2 - 0.5) * ZANCADA)
	end
	local s = f * 2 - 1
	return V(0, math.sin(s * math.pi) * 2.5, (0.5 - Curva.suave(s)) * ZANCADA)
end

local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t = j.propio, j.reloj
	local dos = j.fase == 2
	local anda = math.clamp(j.velocidad / 8, 0, 1)
	local paso = j.andado / j.k / (ZANCADA * 2)
	local onda = math.sin(paso * PI2)

	-- a quién mira: el cubo voltea un poco y el ojo el resto
	local yaw, pitch = 0, 0
	local vista = j.vista
	if vista then
		local r = j.suelo:PointToObjectSpace(vista)
		if r.Z < 6 then
			yaw = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -34, 34)
			pitch = -math.clamp(math.deg(math.atan2(j.alto * 0.62 - r.Y, V(r.X, 0, r.Z).Magnitude)), 0, 30)
		end
	end
	local ve: Vector3 = Marioneta.resorte(j, "ve", V(yaw, pitch, 0), 1.3, 0.7, dt)

	C.corre = Vector3.zero
	C.pupila = V(math.clamp(-ve.X / 34, -1, 1) * 0.5, math.clamp((ve.Y + 9) / 16, -1, 1) * 0.42, 0)
	if (t * 0.23) % 1 > 0.965 then
		C.pupila += V(0, 0, 0.7) -- parpadea
	end
	C.firmeD, C.firmeI, C.recoge, C.vuela, C.brillo, C.apaga, C.tiembla, C.guarda = 0, 0, 0, 0, 0, 0, 0, 0
	C.cintoR, C.cintoY, C.cintoV = 12.5, 12, 1
	if dos then
		local b = t * 1.2
		C.sube = 2.4 + math.sin(b) * 0.75
		C.cuerpo = gira(ve.Y * 0.45 - anda * 10 + math.sin(b * 0.8) * 1.6, ve.X * 0.6 + math.sin(b * 0.47) * 3, math.sin(b * 0.9) * 2.4)
		C.abre, C.flojo = 1.05 + math.sin(b + 0.7) * 0.14, 1
		C.nucleo = 1.15 + math.sin(t * 2.6) * 0.12
		for _, x in LADOS do
			local fase = if x.s == 1 then 0 else 2.1
			C["mano" .. x.q] = CFrame.new(x.s * (17.2 + math.sin(b * 0.7 + fase) * 0.8), 15.5 + math.sin(b * 1.1 + fase) * 1.3, -4.5 + math.cos(b * 0.8 + fase) * 1.1) * gira(-14 + math.sin(b + fase) * 7, x.s * -16, x.s * (13 + math.sin(b * 0.9 + fase) * 5))
			C["dedos" .. x.q] = -0.55 + math.sin(b * 1.3 + fase) * 0.25
			C["pie" .. x.q] = Vector3.zero
		end
	else
		local respira = math.sin(t * 1.6)
		C.sube = respira * 0.2 * (1 - anda) + (math.abs(math.cos(paso * PI2)) - 0.62) * -1.1 * anda
		C.cuerpo = gira(ve.Y * 0.4 - 3.5 * anda + math.sin(t * 1.6 + 0.6) * 0.8, ve.X * 0.5 - onda * 5.5 * anda, onda * 5 * anda + math.sin(t * 0.8) * 0.6 * (1 - anda))
		C.abre, C.flojo = 0.05 + respira * 0.045, 0
		C.nucleo = 0
		for _, x in LADOS do
			local fase = if x.s == 1 then 0 else 1.7
			local braceo = onda * x.s * anda
			C["mano" .. x.q] = CFrame.new(x.s * (14.4 + math.sin(t * 0.9 + fase) * 0.35), 13.6 + math.sin(t * 1.35 + fase) * 0.65 + math.abs(braceo) * 1.2, -2.6 - braceo * 4.6 + math.cos(t * 0.8 + fase) * 0.4)
				* gira(6 + braceo * 22 + math.sin(t * 1.1 + fase) * 4, x.s * -7, x.s * (4 + math.sin(t * 0.9 + fase) * 3))
			C["dedos" .. x.q] = 0.1 + math.sin(t * 1.2 + fase) * 0.16 + anda * 0.35
			C["pie" .. x.q] = pisa(paso + (if x.s == 1 then 0 else 0.5)) * anda
		end
		-- cada pie que cae se siente
		local n = math.floor(paso * 2)
		if n ~= e.pisadas then
			e.pisadas = n
			if anda > 0.4 and not j.gesto then
				local p = pie(j, if n % 2 == 0 then 4 else -4, -ZANCADA / 2)
				Pixel.polvo(p, 5, 1.5, 10)
				Pixel.cubos(p, 3, Pixel.TEMPLO, 9, 0.5, 0.6, { material = Enum.Material.SmoothPlastic, radio = 2.5 })
				sonar("golpazo", p, 1.25, 0.28)
				Dibujo.sacudir(0.22, p)
			end
		end
	end
end

-- ===== De canales a postura =====
local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, s, t = j.propio, j.k, j.suelo, j.reloj
	local pose, libre = j.pose, j.libre
	local tira = Dibujo.azar:NextUnitVector() * C.tiembla
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", Vector3.zero, 3, 0.3, dt)
	local cuerpo = CFrame.new((C.corre + V(0, C.sube, 0) + tira * 0.35) * k) * C.cuerpo * CFrame.Angles(jalon.X + tira.Z * 0.02, 0, jalon.Z + tira.X * 0.02)
	pose.Corazon = cuerpo
	local corazon = s * CFrame.new(CENTRO * k) * cuerpo -- dónde queda su centro en el mundo

	for _, z in e.trozos do
		local a = t * z.ritmo + z.fase
		local d = z.dir
		local suelto = C.flojo
		local lugar = CFrame.new((d * C.abre + V(math.sin(a) * 0.16, math.sin(a * 1.3) * 0.28, math.cos(a * 0.9) * 0.14) * suelto + tira * C.abre * 0.3) * k)
			* gira((d.Y * 3 + math.sin(a * 0.8) * 2.2 * suelto) * C.abre, d.X * 2 * C.abre, (-d.X * 3 + math.sin(a) * 2 * suelto) * C.abre)
		local sale = z.sale
		if sale and C.vuela > 0 then
			local casa = corazon * CFrame.new((z.lugar - CENTRO) * k) * lugar
			local lejos = s * CFrame.new((sale * 38 + V(0, 3.4, 0)) * k) * CFrame.Angles(t * 9, t * 7 + z.fase, 0)
			libre[z.n] = casa:Lerp(lejos, C.vuela)
		else
			pose[z.n] = lugar
		end
	end
	pose.Trozo5 = CFrame.new(0, 0, -C.nucleo * k) * CFrame.Angles(0, 0, if j.fase == 2 then math.sin(t * 0.7) * 0.12 else 0)
	pose.Nucleo = CFrame.new(0, 0, -C.nucleo * k)
	pose.Pupila = CFrame.new(C.pupila * k)

	for _, x in LADOS do
		-- la mano flota: llega tarde y se pasa, salvo cuando pega
		local n = "mano" .. x.q
		local meta: CFrame, firme: number = C[n], C["firme" .. x.q]
		local mundo = s * CFrame.new(meta.Position * k) * meta.Rotation
		local p: Vector3 = Marioneta.resorte(j, n, mundo.Position, 2.4, 0.55, dt)
		local r = e.giroMano[x.q]:Lerp(mundo.Rotation, 1 - math.exp(-8 * dt))
		if firme > 0 then
			p = p:Lerp(mundo.Position, firme)
			r = r:Lerp(mundo.Rotation, firme)
			local antes = e.antesMano[x.q] or p
			Marioneta.fijar(j, n, p, if firme > 0.9 then (p - antes) / math.max(dt, 0.004) * 0.35 else j.resortes[n].v)
		end
		e.giroMano[x.q], e.antesMano[x.q] = r, p
		libre["Palma" .. x.q] = CFrame.new(p + tira * 0.3) * r
		local d: number = C["dedos" .. x.q]
		for i = 1, 3 do
			local suyo = d + math.sin(t * 1.4 + i * 0.8 + x.s) * 0.07
			local abre = math.max(0, -suyo)
			local cierra = math.max(0, suyo)
			pose["Dedo" .. i .. x.q] = gira(abre * 40 - cierra * 20, 0, (i - 2) * x.s * abre * 9)
			pose["Punta" .. i .. x.q] = gira(abre * 66 - cierra * 12, 0, 0)
		end
		pose["Pulgar" .. x.q] = gira(-10 * math.max(0, d), 0, x.s * (d * 14 - 4))
		for i = 1, 3 do -- piedritas que giran debajo de la palma
			local a = t * 1.5 * x.s + i * 2.1
			pose["Piedrita" .. x.q .. i] = CFrame.new(V(math.cos(a) * 0.9, math.sin(t * 2 + i * 2) * 0.35, math.sin(a) * 1.1) * k) * CFrame.Angles(a * 0.7, a, 0)
		end
		if j.fase == 1 then
			-- la pierna va de la cadera (en el cubo) al tobillo (en el piso), y la rodilla queda en medio
			local recoge: number = C.recoge
			local cadera = corazon * ((V(4 * x.s, 9, 0) - CENTRO) * k)
			local da: Vector3 = C["pie" .. x.q]
			local tobillo = s * ((V(4 * x.s, 4.5, 0) + da) * k)
			local planta = s.Rotation * gira(da.Y * 7, 0, 0)
			if recoge > 0 then
				tobillo = tobillo:Lerp(corazon * ((V(3.4 * x.s, 13.4, 0) - CENTRO) * k), recoge)
				cadera = cadera:Lerp(corazon * ((V(3.4 * x.s, 15, 0) - CENTRO) * k), recoge)
				planta = planta:Lerp(corazon.Rotation, recoge)
			end
			local junto = math.clamp(1 - (cadera - tobillo).Magnitude / (4.5 * k), 0, 1)
			local rodilla = cadera:Lerp(tobillo, 0.5) + s.LookVector * junto * 2 * k * (1 - recoge)
			local h = tobillo - rodilla
			local suya = s:VectorToObjectSpace(if h.Magnitude > 0.2 then h.Unit else V(0, -1, 0))
			libre["Pie" .. x.q] = CFrame.new(tobillo) * planta
			libre["Espinilla" .. x.q] = CFrame.new(rodilla) * (s.Rotation * CFrame.Angles(math.atan2(-suya.Z, -suya.Y), 0, math.atan2(suya.X, -suya.Y))):Lerp(corazon.Rotation, recoge)
			libre["Muslo" .. x.q] = CFrame.new(cadera) * s.Rotation:Lerp(corazon.Rotation, 0.5 + recoge * 0.5)
		end
	end
	if j.fase == 2 then
		for i, n in { "PuntaA", "PuntaB", "PuntaC", "PuntaD" } do -- la pirámide de abajo gira por pisos; al rodar se mete al cubo
			pose[n] = CFrame.new(0, (-0.22 * i * C.abre + math.sin(t * 1.6 + i) * 0.1 + C.guarda * (4 + i * 1.6)) * k, 0) * CFrame.Angles(0, t * (0.5 + i * 0.16) * (if i % 2 == 0 then -1 else 1) * (1 - C.guarda), 0)
		end
		for i = 1, 8 do -- cascajo que le da vueltas
			local a = t * 0.55 * C.cintoV + i * PI2 / 8
			libre["Escombro" .. i] = s * CFrame.new(V(C.corre.X, C.cintoY + C.sube + math.sin(t * 1.3 + i * 1.9) * 1.6, C.corre.Z) * k) * CFrame.Angles(0, a, 0)
				* CFrame.new(0, 0, -(C.cintoR + math.sin(t + i * 2.4) * 1.2) * k) * CFrame.Angles(t * 0.9 + i, t * 1.2, 0)
		end
	end

	-- luces
	local pulso = 0.5 + 0.5 * math.sin(t * (if j.fase == 2 then 5 else 2.2))
	Marioneta.luz(j, GLIFO, TURQUESA:Lerp(CALIENTE, math.clamp(C.brillo, 0, 1)):Lerp(APAGADO, C.apaga))
	Marioneta.luz(j, NUCLEO, ORO:Lerp(CALIENTE, pulso * 0.35 + C.brillo * 0.6):Lerp(APAGADO, C.apaga * 0.8))
	if j.fase == 2 then -- con los trozos lejos se ve toda la brasa: más honda, para que resalten las venas
		Marioneta.luz(j, BRASA, FUEGO:Lerp(VIVA, math.clamp(pulso * 0.3 + C.brillo * 0.5, 0, 1)):Lerp(HONDA, math.clamp(C.vuela, 0, 1) * 0.85 + C.apaga * 0.6))
	end
	local l = e.luz
	if l then
		l.Brightness = (1.2 + pulso * 0.5 + C.brillo * 3 + (if j.fase == 2 then 1 else 0)) * (1 - C.apaga)
	end
end

-- ===== Lo que hace =====
local function suma(a: CFrame, b: CFrame): CFrame -- gira encima de lo que ya hacía
	return a * b
end
local function manosJuntas(C: Canales, x: number, y: number, z: number, rx: number, ry: number, rz: number, dedos: number, firme: number)
	for _, l in LADOS do
		C["mano" .. l.q] = CFrame.new(l.s * x, y, z) * gira(rx, l.s * ry, l.s * rz)
		C["dedos" .. l.q], C["firme" .. l.q] = dedos, firme
	end
end
local function golpazo(j: Jefe, p: Vector3, tam: number, fuerza: number)
	Pixel.impacto(p, tam, Pixel.ORO)
	Pixel.polvo(p, 12, tam * 0.24, tam * 2.4)
	sonar("golpazo", p, 0.72, 1.3)
	sonar("rocas", p, 0.85, 1)
	sonar("explosion", p, 1.35, 0.5)
	Dibujo.sacudir(fuerza, p)
end

local acciones: { [string]: Marioneta.Accion } = {}

-- Ve a alguien: se yergue, choca los puños y ruge.
acciones.alerta = {
	sigue = 1, entra = 0.2, sale = 0.5,
	poner = function(_: Jefe, C: Canales, t: number, f: number)
		C.sube += claves(t, { { -0.6, 0 }, { -0.15, 1.3, "frena" }, { 0, -0.5, "acelera" }, { 0.22, 0.5, "frena" }, { 0.8, 0 } })
		C.cuerpo = suma(C.cuerpo, claves(t, { { -0.6, NADA }, { -0.15, gira(11, 0, 0), "frena" }, { 0, gira(-9, 0, 0), "acelera" }, { 0.7, gira(-7, 0, 0) }, { 1, NADA } }))
		C.brillo = claves(t, { { -0.6, 0 }, { 0, 1, "acelera" }, { 0.5, 0.6 }, { 1, 0 } })
		C.tiembla = claves(t, { { 0, 0 }, { 0.05, 0.9 }, { 0.75, 0 } })
		local x = claves(t, { { -0.6, 15 }, { -0.15, 18, "frena" }, { 0, 6.6, "acelera" }, { 0.12, 7.6, "frena" }, { 0.55, 7.2 }, { 1, 14 } })
		manosJuntas(C, x, 16.5, -11, -6, 8, if t < 0 then 40 * f else 78, 1, claves(t, { { -0.3, 0 }, { -0.1, 1 }, { 0.6, 1 }, { 0.95, 0 } }))
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			local p = j.suelo * (V(0, 13, -12) * j.k)
			Pixel.destello(p, 9, Pixel.ORO, 0.3)
			Pixel.cubos(p, 16, Pixel.ORO, 22, 0.6, 0.6)
			Pixel.cuadros(pie(j, 0, 0), 26, Pixel.TURQUESA, 0.7)
			sonar("golpazo", p, 1.1, 1)
			sonar("rugido", p, 0.55, 1.3)
			Dibujo.sacudir(0.8, p)
		end },
	},
}

-- Un puño sigue a alguien por el aire y se le viene encima. Dónde cae lo dice el servidor (g.punto).
acciones.puno = {
	sigue = 0.95, entra = 0.15, sale = 0.4, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, f: number, g: Gesto)
		local dur = g.dur
		local cual = g.d.mano
		for _, x in LADOS do
			if cual ~= "A" and cual ~= x.q then
				C["dedos" .. x.q] = math.max(C["dedos" .. x.q], 0.8 * f)
				continue
			end
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local a = if g.punto then j.suelo:PointToObjectSpace(g.punto) / j.k else V(x.s * 6, 0, -20)
			local va = claves(t, { { -dur, 0 }, { -dur + 0.42, 1, "suave" }, { 0.45, 1 }, { 0.95, 0 } })
			local y = claves(t, { { -dur, casa.Y }, { -dur + 0.42, 28, "frena" }, { -0.32, 31, "suave" }, { -0.24, 31.5 }, { 0, 7.3, "cae" }, { 0.07, 8.7, "frena" }, { 0.16, 7.3, "acelera" }, { 0.45, 7.3 }, { 0.95, casa.Y } })
			local lado = if cual == "A" then x.s * 4.6 else 0
			local tiembla = claves(t, { { -0.6, 0 }, { -0.3, 0.28 }, { -0.2, 0 } })
			C[n] = CFrame.new(casa.X + (a.X + lado - casa.X) * va + math.sin(j.reloj * 70) * tiembla, y, casa.Z + (a.Z + 1 - casa.Z) * va)
				* gira(claves(t, { { -dur, 6 }, { -0.25, 38, "frena" }, { 0, 0, "acelera" }, { 0.45, 0 }, { 0.95, 6 } }), claves(t, { { -dur, 0 }, { -0.3, x.s * -20 }, { 0, 0 } }), 0)
			C["dedos" .. x.q] = claves(t, { { -dur, 0 }, { -dur + 0.3, 1 }, { 0.5, 1 }, { 0.95, 0.1 } })
			C["firme" .. x.q] = claves(t, { { -0.42, 0 }, { -0.26, 1 }, { 0.42, 1 }, { 0.8, 0 } })
		end
		local s = if cual == "D" then 1 elseif cual == "I" then -1 else 0
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.26, 8, "frena" }, { 0, -13, "acelera" }, { 0.4, -9 }, { 0.95, 0 } }), s * claves(t, { { -dur, 0 }, { -0.26, -15, "frena" }, { 0.02, 15, "acelera" }, { 0.4, 11 }, { 0.95, 0 } }), s * claves(t, { { -dur, 0 }, { -0.26, 5 }, { 0, -6 }, { 0.95, 0 } })))
		C.sube += claves(t, { { -dur, 0 }, { -0.26, 0.9, "frena" }, { 0, -1.1, "acelera" }, { 0.14, 0.3, "frena" }, { 0.5, 0 } })
		C.brillo = math.max(C.brillo, claves(t, { { -dur, 0 }, { -0.1, 0.9 }, { 0.1, 0.9 }, { 0.6, 0 } }))
	end,
	marcas = {
		{ t = -0.24, haz = function(j: Jefe)
			sonar("soplo", ojoDe(j), 0.6, 1.2)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = g.punto or pie(j, 0, -20)
			golpazo(j, p, if g.d.mano == "A" then 13 else 10, 1)
		end },
	},
}

-- Los dos puños arriba y tres martillazos: cada uno suelta una onda que hay que saltar.
acciones.golpe = {
	sigue = 1.9, entra = 0.2, sale = 0.45,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur, entre = g.dur, g.d.entre or 0.6
		local y = { { -dur, 14 }, { -dur + 0.4, 27, "frena" }, { -0.3, 33.5, "suave" }, { -0.2, 34 }, { 0, 7.3, "cae" } } :: { { any } }
		local rx = { { -dur, 6 }, { -0.3, 46, "frena" }, { 0, 0, "acelera" } } :: { { any } }
		local incl = { { -dur, 0 }, { -0.3, 14, "frena" }, { -0.2, 15 }, { 0, -19, "acelera" } } :: { { any } }
		local sube = { { -dur, 0 }, { -0.3, 1.9, "frena" }, { -0.2, 2 }, { 0, -1.4, "acelera" }, { 0.14, 0.2, "frena" } } :: { { any } }
		for i = 1, 2 do -- los otros dos son más bajos y seguidos
			local d = i * entre
			for _, q in { { y, 18, 7.3 }, { rx, 26, 0 }, { incl, -4, -17 }, { sube, 0.9, -1 } } :: { { any } } do
				table.insert(q[1], { d - entre * 0.36, q[2], "frena" })
				table.insert(q[1], { d, q[3], "acelera" })
			end
		end
		local fin = entre * 2
		local z = claves(t, { { -dur, -3 }, { -0.3, -2 }, { -0.12, -9, "acelera" }, { 0, -15.5 }, { fin + 0.35, -15.5 }, { 1.9, -3 } })
		local x = claves(t, { { -dur, 14 }, { -0.3, 6.6 }, { 0, 5.2 }, { fin + 0.35, 5.2 }, { 1.9, 14.4 } })
		table.insert(y, { fin + 0.35, 7.3 })
		table.insert(y, { 1.9, 13.6 })
		manosJuntas(C, x, claves(t, y), z, claves(t, rx), 0, claves(t, { { -0.3, 10 }, { 0, 0 } }), claves(t, { { -dur, 0 }, { -dur + 0.3, 1 }, { fin + 0.4, 1 }, { 1.9, 0.1 } }), claves(t, { { -0.45, 0 }, { -0.3, 1 }, { fin + 0.3, 1 }, { 1.7, 0 } }))
		table.insert(incl, { 1.9, 0 })
		table.insert(sube, { 1.9, 0 })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, incl), 0, 0))
		C.sube += claves(t, sube)
		C.tiembla = claves(t, { { -0.55, 0 }, { -0.25, 0.8 }, { -0.15, 0 } })
		C.brillo = claves(t, { { -dur, 0 }, { -0.15, 1 }, { fin, 0.8 }, { fin + 0.5, 0 } })
	end,
	marcas = {
		{ t = -0.9, haz = function(j: Jefe)
			Pixel.juntar(function()
				return Marioneta.lugar(j, "PalmaD", V(14.2, 12, -1))
			end, 9, 14, Pixel.ORO, 0.5, 0.7)
			Pixel.juntar(function()
				return Marioneta.lugar(j, "PalmaI", V(-14.2, 12, -1))
			end, 9, 14, Pixel.ORO, 0.5, 0.7)
			sonar("ascenso", ojoDe(j), 0.8, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			golpazo(j, pie(j, 0, -15.5), 17, 1.4)
		end },
		{ t = 0.6, haz = function(j: Jefe)
			golpazo(j, pie(j, 0, -15.5), 11, 0.9)
		end },
		{ t = 1.2, haz = function(j: Jefe)
			golpazo(j, pie(j, 0, -15.5), 11, 0.9)
		end },
	},
}

-- Guarda las piernas, se agarra los costados y rueda como dado gigante.
acciones.carga = {
	sigue = 2.05, entra = 0.15, sale = 0.35,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		if t < 0 then
			e.rueda, e.choque, e.parado = 0, -1, 0
		elseif e.choque < 0 then
			e.rueda += j.velocidad * (j.reloj - (e.parado > 0 and e.parado or j.reloj)) / j.k
			e.parado = j.reloj
			if t > 1.12 or (t > 0.2 and j.velocidad < 14) then
				e.choque = t -- terminó o se estrelló
			end
		end
		local cierra = claves(t, { { -g.dur, 0 }, { -g.dur + 0.4, 1, "suave" } })
		local sale = if e.choque >= 0 then t - e.choque else -1
		local ang = e.rueda / VUELTA * 90
		if sale >= 0 then -- termina la vuelta en el aire y se para
			local meta = math.ceil((ang - 25) / 360) * 360
			ang += (meta - ang) * Curva.suave(tramo(sale, 0.05, 0.42))
		end
		local r = math.rad(ang)
		local alto = MEDIO_ALTO * math.abs(math.cos(r)) + MEDIO_FONDO * math.abs(math.sin(r))
		local agacha = claves(t, { { -g.dur, 0 }, { -g.dur + 0.34, 1, "suave" } })
		if sale >= 0 then
			agacha = claves(sale, { { 0.3, 1 }, { 0.62, 0, "suave" } })
			alto += claves(sale, { { 0, 0 }, { 0.24, 6, "frena" }, { 0.44, 0, "acelera" } })
			cierra = claves(sale, { { 0.25, 1 }, { 0.6, 0 } })
		end
		local mece = claves(t, { { -0.55, 0 }, { -0.2, 13, "frena" }, { 0, 0, "acelera" } })
		C.sube = C.sube * (1 - agacha) + (alto + 0.15 - CENTRO.Y + math.abs(math.sin(math.rad(mece))) * 5) * agacha
		C.cuerpo = (C.cuerpo :: CFrame):Lerp(NADA, agacha) * gira(mece - ang, 0, 0)
		C.recoge = claves(t, { { -g.dur + 0.1, 0 }, { -g.dur + 0.4, 1, "suave" } })
		if sale >= 0 then
			C.recoge = claves(sale, { { 0.3, 1 }, { 0.55, 0, "suave" } })
		end
		C.abre, C.flojo, C.nucleo, C.guarda = C.abre * (1 - cierra), C.flojo * (1 - cierra), C.nucleo * (1 - cierra), cierra
		C.tiembla = claves(t, { { -0.4, 0 }, { -0.1, 0.7 }, { 0, 0.1 } })
		C.brillo = if sale < 0 then claves(t, { { -g.dur, 0 }, { -0.1, 1 } }) else 1 - tramo(sale, 0, 0.5)
		-- los puños giran con él, pegados a los costados
		local cuerpo = CFrame.new(CENTRO + V(0, C.sube, 0)) * C.cuerpo
		for _, x in LADOS do
			local n = "mano" .. x.q
			C[n] = (C[n] :: CFrame):Lerp(cuerpo * CFrame.new(x.s * 14.6, 0, 0) * gira(0, 0, x.s * -90), cierra)
			C["dedos" .. x.q] = 0.2 * cierra
			C["firme" .. x.q] = if t > -g.dur + 0.3 then cierra else 0
		end
	end,
	marcas = {
		{ t = -0.5, haz = function(j: Jefe)
			Pixel.polvo(pie(j, 0, 0), 14, 2.6, 16)
			sonar("raspar", ojoDe(j), 0.7, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			sonar("retumbo", ojoDe(j), 1.3, 1.1)
			local vueltas = 0
			local e: Suyo = j.propio
			Pixel.animar(function() -- cada cara que cae retumba
				local n = math.floor(e.rueda / VUELTA)
				if n > vueltas then
					vueltas = n
					local p = pie(j, 0, -6)
					Pixel.cuadros(p, 17, Pixel.ORO, 0.35)
					Pixel.polvo(p, 9, 2.4, 20)
					Pixel.cubos(p, 10, Pixel.TEMPLO, 17, 0.8, 0.8, { material = Enum.Material.SmoothPlastic, radio = 7 })
					-- el surco: piso roto y chispas hacia atrás
					local atras = -j.suelo.LookVector
					Vfx.piso("FxGrietas", p, 3, 8.5, 1.8, FUEGO, { entra = 0.06, brillo = 2.2, alfa = { 0, 0, 0.4, 1 }, giro = n * 1.57 })
					Vfx.chispas(p + V(0, 1, 0), atras + V(0, 0.7, 0), 8, 40, 26, ORO, FUEGO)
					Vfx.rachas(p + V(0, 2, 0), atras + V(0, 0.4, 0), 3, 7, 40, 16, CALIENTE)
					Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, p + V(0, 1, 0), 3, 5, 0.5, 0.8, { hacia = atras * 0.8, tinte = Pixel.TEMPLO[2] })
					sonar("golpazo", p, 0.9, 0.9)
					Dibujo.sacudir(0.7, p)
				end
				return e.choque < 0 and j.gesto ~= nil and (j.gesto :: Gesto).nombre == "carga"
			end)
		end },
		{ t = 1.62, haz = function(j: Jefe)
			local p = pie(j, 0, 0)
			Pixel.polvo(p, 12, 2.2, 18)
			sonar("golpazo", p, 1, 0.8)
			Dibujo.sacudir(0.5, p)
		end },
	},
}

-- Los símbolos se encienden, abre los brazos y da un giro completo soltando runas.
acciones.orbes = {
	sigue = 0.95, entra = 0.2, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		C.sube += claves(t, { { -dur, 0 }, { -0.12, 2.2, "frena" }, { 0.25, 2.6 }, { 0.6, -0.4, "acelera" }, { 0.8, 0 } })
		local vuelta = claves(t, { { -dur, 0 }, { -0.12, -26, "frena" }, { 0.5, 360, "frena" } })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.12, 9 }, { 0.1, -4 }, { 0.6, 0 } }), vuelta, 0))
		C.abre += claves(t, { { -dur, 0 }, { -0.1, 0.12 }, { 0.05, 0.55, "frena" }, { 0.7, 0 } })
		C.recoge = if j.fase == 1 then claves(t, { { -0.12, 0 }, { 0.02, 0.25 }, { 0.5, 0.2 }, { 0.62, 0 } }) else 0
		C.brillo = claves(t, { { -dur, 0 }, { 0, 1, "acelera" }, { 0.3, 1 }, { 0.8, 0 } })
		local a = math.rad(vuelta)
		for _, x in LADOS do
			local r = claves(t, { { -dur, 14 }, { -0.12, 11, "frena" }, { 0.12, 21, "frena" }, { 0.55, 18 }, { 0.95, 14.4 } })
			C["mano" .. x.q] = CFrame.Angles(0, a, 0) * CFrame.new(x.s * r, claves(t, { { -dur, 13 }, { 0, 19, "suave" }, { 0.5, 17 }, { 0.95, 13.6 } }), -2) * gira(0, 0, x.s * claves(t, { { -dur, 0 }, { -0.1, 40 }, { 0.1, 82 }, { 0.6, 60 }, { 0.95, 4 } }))
			C["dedos" .. x.q] = claves(t, { { -dur, 0 }, { -0.15, 0.9 }, { 0, -1, "pasa" }, { 0.6, -0.8 }, { 0.95, 0 } })
			C["firme" .. x.q] = claves(t, { { -0.2, 0 }, { 0, 0.85 }, { 0.5, 0.85 }, { 0.8, 0 } })
		end
	end,
	marcas = {
		{ t = -0.75, haz = function(j: Jefe)
			Pixel.juntar(function()
				return ojoDe(j)
			end, 15, 26, Pixel.TURQUESA, 0.55, 0.7)
			sonar("magia", ojoDe(j), 0.7, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = ojoDe(j)
			Pixel.destello(p, 12, Pixel.TURQUESA, 0.3)
			Pixel.cuadros(pie(j, 0, 0), 24, Pixel.TURQUESA, 0.55)
			Pixel.cubos(p, 18, Pixel.TURQUESA, 26, 0.6, 0.55, { cae = 20 })
			sonar("choque", p, 0.7, 1.1)
			sonar("rocas", p, 1.15, 0.7)
			Dibujo.sacudir(0.5, p)
		end },
	},
}

-- El ojo se carga y suelta un rayo que persigue por el piso el punto que marca el servidor.
acciones.rayo = {
	sigue = 4, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, f: number, g: Gesto)
		local e: Suyo = j.propio
		local dura = g.d.dura or 2.4
		local a = if g.punto then j.suelo:PointToObjectSpace(g.punto) / j.k else V(0, 0, -30)
		local yaw = math.clamp(math.deg(math.atan2(-a.X, -a.Z)), -70, 70)
		local pitch = -math.deg(math.atan2(18.5, math.max(8, V(a.X, 0, a.Z).Magnitude)))
		local apunta = claves(t, { { -g.dur, 0 }, { -0.3, 0.9 }, { 0, 1 }, { dura, 1 }, { dura + 0.6, 0 } })
		local tiro = claves(t, { { -0.02, 0 }, { 0.06, 1, "frena" }, { dura, 0.75 }, { dura + 0.25, 0 } })
		C.cuerpo = (C.cuerpo :: CFrame):Lerp(gira(pitch * 0.8 + claves(t, { { -g.dur, 0 }, { -0.1, 9, "frena" }, { 0.05, 0, "acelera" } }), yaw, 0), apunta)
		C.corre = V(0, 0, claves(t, { { -g.dur, 0 }, { -0.1, 2.4, "frena" }, { 0.05, -1 }, { 0.25, 1.6, "frena" }, { dura, 1.2 }, { dura + 0.5, 0 } }))
		C.sube += claves(t, { { -g.dur, 0 }, { 0, 1.4 }, { dura, 1 }, { dura + 0.6, 0 } })
		C.abre += claves(t, { { -g.dur, 0 }, { -0.12, -0.75, "suave" }, { 0.04, 0.95, "frena" }, { dura, 0.6 }, { dura + 0.6, 0 } })
		C.nucleo += claves(t, { { -g.dur, 0 }, { -0.1, -0.5 }, { 0.05, 1.3, "frena" }, { dura, 1.1 }, { dura + 0.5, 0 } })
		C.pupila = Vector3.zero
		C.tiembla = f * f * 0.8 * (if t < 0 then 1 else 0) + tiro * 0.65
		C.brillo = claves(t, { { -g.dur, 0 }, { 0, 1, "acelera" }, { dura, 1 }, { dura + 0.5, 0 } })
		C.cintoV, C.cintoR = 1 + f * 4, 12.5 - f * 3 + tiro * 5
		manosJuntas(C, claves(t, { { -g.dur, 17 }, { -0.1, 11, "suave" }, { 0.08, 20, "frena" }, { dura, 18.5 }, { dura + 0.6, 17 } }), 17, claves(t, { { -g.dur, -4 }, { -0.1, -9 }, { 0.1, 1, "frena" }, { dura, 0 } }), 10, 20, 30, claves(t, { { -g.dur, 0 }, { -0.1, 0.4 }, { 0.05, -1, "pasa" } }), 0)
		-- el rayo sale del ojo y llega hasta donde pega
		local rayo = e.rayo
		local punto = g.punto
		if t < 0 and e.aviso and punto then
			e.aviso(punto)
		end
		if rayo and t > 0 and t < dura and punto then
			local de = ojoDe(j)
			local va = (punto + V(0, 0.6, 0)) - de
			rayo.poner(de, va.Unit, va.Magnitude)
			e.quema += 1
			if e.quema % 4 == 0 then
				Pixel.cubos(punto, 3, Pixel.ORO, 20, 0.7, 0.55)
			end
			if e.quema % 7 == 0 then -- deja el piso marcado
				Vfx.piso("FxGrietas", V(punto.X, 0.45, punto.Z), 1.6, QUEMA, 1.5, FUEGO, { entra = 0.06, brillo = 2.4, alfa = { 0, 0, 0.3, 1 }, giro = e.quema })
				Vfx.piso("FxAro", V(punto.X, 0.45, punto.Z), 1, QUEMA, 0.3, CALIENTE, { brillo = 1.6 })
				Dibujo.sacudir(0.35, punto)
			end
		elseif rayo and t >= dura then
			rayo.quitar()
			e.rayo = nil
		end
	end,
	marcas = {
		{ t = -1.05, haz = function(j: Jefe, g: Gesto) -- dónde va a nacer
			local e: Suyo = j.propio
			e.aviso = Pixel.aviso(g.punto or pie(j, 0, -20), QUEMA * 0.8, g.dur)
		end },
		{ t = -1, haz = function(j: Jefe)
			Pixel.juntar(function()
				return ojoDe(j)
			end, 17, 44, Pixel.ORO, 0.7, 1)
			sonar("ascenso", ojoDe(j), 0.7, 1.2)
			sonar("latido", ojoDe(j), 0.9, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local p = ojoDe(j)
			e.rayo = Pixel.rayo(1.6, 3.6, Pixel.ORO, QUEMA)
			Pixel.destello(p, 15, Pixel.ORO, 0.3)
			Cine.impacto(p, ORO)
			sonar("trueno", p, 0.8, 1)
			sonar("propulsor", p, 0.6, 1.3)
			Dibujo.sacudir(1.2, p)
		end },
	},
}

-- Levanta el cascajo al cielo; los cubos caen donde avisa el piso.
acciones.alzar = {
	sigue = 1.4, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		C.sube += claves(t, { { -dur, 0 }, { -0.35, 3.4, "suave" }, { -0.2, 3.6 }, { 0, -1, "acelera" }, { 0.2, 0.5, "frena" }, { 0.8, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.35, 16, "suave" }, { 0, -12, "acelera" }, { 0.5, -8 }, { 1.2, 0 } }), 0, 0))
		C.abre += claves(t, { { -dur, 0 }, { -0.3, 0.8 }, { 0, -0.2, "acelera" }, { 0.2, 0.3 }, { 0.8, 0 } }) * (if j.fase == 2 then 1 else 0.15)
		C.brillo = claves(t, { { -dur, 0 }, { -0.1, 1 }, { 0.6, 0 } })
		C.cintoY = claves(t, { { -dur, 12 }, { -0.3, 40, "acelera" }, { 0.4, 60 }, { 0.41, -6 }, { 1.4, 12, "frena" } })
		C.cintoV = 5
		manosJuntas(C, claves(t, { { -dur, 15 }, { -0.3, 17 }, { 0, 13, "acelera" }, { 1.4, 15 } }), claves(t, { { -dur, 10 }, { -0.3, 31, "suave" }, { -0.18, 32 }, { 0, 8, "acelera" }, { 0.5, 8.5 }, { 1.4, 14 } }), claves(t, { { -dur, -6 }, { 0, -9 }, { 1.4, -3 } }),
			claves(t, { { -dur, 60 }, { -0.2, 30 }, { 0, -10, "acelera" }, { 1.4, 4 } }), 0, claves(t, { { -dur, 20 }, { 0, 0 } }), claves(t, { { -dur, 0 }, { -dur + 0.3, -1 }, { -0.15, -1 }, { 0, 0.8 } }), claves(t, { { -0.3, 0.2 }, { -0.1, 1 }, { 0.5, 1 }, { 1, 0 } }))
	end,
	marcas = {
		{ t = -1.1, haz = function(j: Jefe)
			local p = pie(j, 0, 0)
			sonar("retumbo", p, 0.9, 1.2)
			for i = 1, 5 do -- el piso suelta piedras hacia arriba
				Dibujo.espera(i * 0.13, function()
					local a = i * 1.7
					Pixel.cubos(p + V(math.cos(a) * 15, 0.5, math.sin(a) * 15), 7, Pixel.TEMPLO, 26, 1, 0.9, { cae = 12, sube = 1.5, radio = 4, material = Enum.Material.SmoothPlastic })
					Dibujo.sacudir(0.3, p)
				end)
			end
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = pie(j, 0, -9)
			Pixel.cuadros(p, 24, Pixel.ORO, 0.5)
			sonar("golpazo", p, 0.8, 1.1)
			Dibujo.sacudir(0.9, p)
		end },
	},
}

-- Sus trozos salen disparados en ocho direcciones y regresan: el ojo queda solo y sin defensa.
acciones.estallido = {
	sigue = 2, entra = 0.2, sale = 0.5,
	poner = function(_: Jefe, C: Canales, t: number, f: number, g: Gesto)
		local dur, vuelve = g.dur, g.d.vuelve or 1.1
		C.abre += claves(t, { { -dur, 0 }, { -0.12, -1, "suave" }, { 0, 0.6, "acelera" }, { vuelve, 0.5 }, { vuelve + 0.3, 0 } })
		C.vuela = claves(t, { { -0.02, 0 }, { 0.26, 1, "frena" }, { vuelve - 0.35, 1.02 }, { vuelve, 0, "acelera" } })
		C.sube += claves(t, { { -dur, 0 }, { -0.12, -2.6, "suave" }, { 0.1, 1.6, "frena" }, { vuelve, 1 }, { vuelve + 0.12, -0.8 }, { vuelve + 0.6, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(0, claves(t, { { -dur, 0 }, { -0.1, -40, "suave" }, { 0.2, 45, "frena" }, { vuelve, 90 }, { vuelve + 0.3, 90 }, { 2, 0 } }) * 0.3, 0))
		C.nucleo += claves(t, { { -dur, 0 }, { 0, -0.6 }, { 0.2, 0.4 }, { vuelve, 0.3 }, { vuelve + 0.3, 0 } })
		C.tiembla = f * f * (if t < 0 then 1 else 0) * 0.9
		C.brillo = claves(t, { { -dur, 0 }, { 0, 1, "acelera" }, { vuelve, 0.6 }, { vuelve + 0.4, 0 } })
		C.cintoR, C.cintoV = claves(t, { { -dur, 12.5 }, { -0.1, 8 }, { 0.2, 24, "frena" }, { vuelve, 14 } }), 3
		manosJuntas(C, claves(t, { { -dur, 17 }, { -0.1, 9, "suave" }, { 0.1, 24, "frena" }, { vuelve, 20 }, { 2, 17 } }), 16, claves(t, { { -dur, -4 }, { -0.1, -9 }, { 0.1, 0 } }), 0, 0, claves(t, { { -dur, 10 }, { -0.1, 70 }, { 0.1, 30 } }), claves(t, { { -0.1, 1 }, { 0.05, -1 } }), 0)
	end,
	marcas = {
		{ t = -0.8, haz = function(j: Jefe)
			Pixel.juntar(function()
				return ojoDe(j)
			end, 14, 30, Pixel.NUCLEO, 0.7, 0.75)
			sonar("succion", ojoDe(j), 0.7, 1.2)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = ojoDe(j)
			Pixel.destello(p, 20, Pixel.ORO, 0.34)
			Pixel.cuadros(pie(j, 0, 0), 34, Pixel.NUCLEO, 0.6)
			Pixel.cubos(p, 26, Pixel.NUCLEO, 34, 0.9, 0.8)
			-- ocho franjas: cada pedazo arrastra su cinta de brasas y levanta losas donde llega
			local suelo = pie(j, 0, 0)
			for i = 0, 7 do
				local a = i * math.pi / 4
				local dir = j.suelo:VectorToWorldSpace(V(math.sin(a), 0, -math.cos(a)))
				Vfx.raya("FxCintaEnergia", p, suelo + dir * 40 + V(0, 3, 0), 5, FUEGO, 0.5, { entra = 0.24, veces = 3, corre = -4, brillo = 1.8, color2 = ORO, w0 = 0.4 })
				Vfx.piso("FxGrietas", suelo + dir * 22, 4, 20, 1.2, FUEGO, { entra = 0.2, brillo = 2, alfa = { 0, 0, 0.4, 1 }, giro = a }, dir)
				Dibujo.espera(0.22, function()
					local q = suelo + dir * 38
					Vfx.brota(if i % 2 == 0 then "OlaRoca2" else "OlaRoca3", CFrame.lookAt(q, q + dir), 0.6, { entra = 0.1, queda = 0.6, calor = 0.1, ardor = FUEGO, sale = "rompe", trozo = "FxRoca", tinte = Pixel.TEMPLO[2], desde = V(0.5, 0.05, 0.4) })
					Vfx.chispas(q + V(0, 1, 0), dir + V(0, 1, 0), 4, 30, 40, ORO, FUEGO)
				end)
			end
			sonar("explosion", p, 0.7, 1.3)
			sonar("rocas", p, 0.8, 1.2)
			Dibujo.sacudir(1.3, p)
		end },
		{ t = 0.75, haz = function(j: Jefe) -- al volver dejan rastro turquesa
			local p, suelo = ojoDe(j), pie(j, 0, 0)
			for i = 0, 7 do
				local a = i * math.pi / 4
				local dir = j.suelo:VectorToWorldSpace(V(math.sin(a), 0, -math.cos(a)))
				Vfx.raya("FxCintaEnergia", suelo + dir * 38 + V(0, 3, 0), p, 2.6, TURQUESA, 0.4, { entra = 0.32, veces = 3, corre = -5, brillo = 1.7, w1 = 0.4 })
			end
		end },
		{ t = 1.1, haz = function(j: Jefe)
			local p = ojoDe(j)
			Pixel.destello(p, 10, Pixel.TURQUESA, 0.25)
			Vfx.aro(p, j.suelo.LookVector, 7, TURQUESA, 0.3)
			Vfx.piso("FxAro", pie(j, 0, 0), 16, 4, 0.3, TURQUESA, { brillo = 1.6 })
			sonar("choque", p, 0.8, 1.2)
			Dibujo.sacudir(0.7, p)
		end },
	},
}

-- Lo que deja al reventar: rayos sólidos de luz por las grietas, corona de rachas y una flor de roca.
local function corona(p: Vector3, suelo: Vector3, k: number)
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.4
		local dir = V(math.cos(a), 0.25 + (i % 3) * 0.35, math.sin(a)).Unit
		Vfx.raya("FxCintaEnergia", p, p + dir * 30 * k, 3.4 * k, ORO, 0.5, { entra = 0.1, veces = 1.5, corre = -3, brillo = 2, color2 = FUEGO, w0 = 0.5 })
		Vfx.rachas(p + dir * 8, dir, 2, 10 * k, 60, 8, CALIENTE)
	end
	Vfx.brota("FlorRoca", CFrame.new(suelo), V(1.1 * k, 0.8 * k, 1.1 * k), { entra = 0.14, queda = 1.1 * k, calor = 0.1, ardor = FUEGO, sale = "rompe", trozo = "FxRoca", tinte = Pixel.TEMPLO[2], desde = V(0.3, 0.05, 0.3) })
	Vfx.piso("FxGrietas", suelo, 8, 30 * k, 2.4, FUEGO, { entra = 0.12, brillo = 2.2, alfa = { 0, 0, 0.3, 1 } })
	Vfx.piso("FxAro", suelo, 6, 34 * k, 0.5, TURQUESA, { brillo = 1.8 })
	Vfx.orbitas(suelo + V(0, 3, 0), 4, 18 * k, 16, 1, ORO, TURQUESA)
end

-- A media vida: cae de rodillas, se agrieta con fuego por dentro, revienta y se levanta flotando con el ojo abierto.
local PATAS = { "MusloD", "EspinillaD", "PieD", "MusloI", "EspinillaI", "PieI" }
acciones.fase = {
	sigue = 1.7, entra = 0.3, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		if t < 0 then
			C.sube = claves(t, { { -dur, 0 }, { -dur + 0.3, -3.4, "acelera" }, { -dur + 0.45, -3 }, { -0.5, -3.2 }, { -0.12, -3.9, "acelera" }, { 0, -2, "acelera" } })
			C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -dur + 0.3, -15, "acelera" }, { -0.6, -11 }, { 0, 6 } }), 0, claves(t, { { -dur, 0 }, { -dur + 0.35, 7 }, { -0.4, -4 }, { 0, 0 } })))
			C.abre = claves(t, { { -dur + 0.5, 0.05 }, { -0.12, 0.42 }, { 0, 0.2 } })
			C.tiembla = claves(t, { { -dur + 0.4, 0 }, { -0.1, 1.5, "acelera" } })
			C.apaga = claves(t, { { -dur, 0 }, { -dur + 0.3, 0.75 }, { -0.7, 0.6 }, { 0, 0 } }) * (0.7 + 0.3 * math.sin(j.reloj * 31))
			manosJuntas(C, 12.5, claves(t, { { -dur, 13 }, { -dur + 0.32, 7.3, "acelera" }, { 0, 7.3 } }), -9, -6, 10, 0, 0.2, tramo(t, -dur + 0.15, -dur + 0.3))
		else
			local alza = claves(t, { { 0, -2 }, { 0.42, 7, "frena" }, { 0.9, 5.4 }, { 1.7, 2.4 } })
			C.sube = alza + math.sin(j.reloj * 9) * 0.15
			C.cuerpo = gira(claves(t, { { 0, 6 }, { 0.3, 17, "frena" }, { 1, 9 }, { 1.7, 0 } }), claves(t, { { 0, 0 }, { 0.6, 360, "frena" } }), 0)
			C.abre = claves(t, { { 0, 0.2 }, { 0.16, 3, "frena" }, { 0.55, 1.5, "suave" }, { 1.1, 1.9 }, { 1.7, 1.05 } })
			C.nucleo = claves(t, { { 0, 0 }, { 0.3, 2.4, "frena" }, { 1.7, 1.15 } })
			C.tiembla = claves(t, { { 0.2, 0.2 }, { 0.6, 0.9 }, { 1.3, 0 } })
			C.brillo = claves(t, { { 0, 1 }, { 1, 0.9 }, { 1.7, 0 } })
			C.cintoR, C.cintoV = claves(t, { { 0, 6 }, { 0.35, 22, "frena" }, { 1.7, 12.5 } }), claves(t, { { 0, 6 }, { 1.7, 1 } })
			manosJuntas(C, claves(t, { { 0, 12.5 }, { 0.35, 23, "frena" }, { 1.1, 21 }, { 1.7, 17.2 } }), claves(t, { { 0, 7.3 }, { 0.4, 27, "frena" }, { 1.1, 25 }, { 1.7, 15.5 } }), claves(t, { { 0, -9 }, { 0.4, -2 } }), claves(t, { { 0, -6 }, { 0.4, 46, "frena" }, { 1.7, -14 } }), 0, claves(t, { { 0, 0 }, { 0.4, 34, "frena" }, { 1.7, 13 } }), claves(t, { { 0, 0.4 }, { 0.2, -1.1, "pasa" }, { 1.7, -0.55 } }), claves(t, { { 0, 1 }, { 0.3, 0.5 }, { 0.8, 0 } }))
		end
	end,
	marcas = {
		{ t = -1.4, haz = function(j: Jefe)
			for _, x in LADOS do
				golpazo(j, pie(j, x.s * 12.5, -9), 7, 0.5)
			end
			sonar("derrumbe", ojoDe(j), 1.2, 1)
		end },
		{ t = -0.9, haz = function(j: Jefe) -- luz que se escapa por las grietas
			sonar("ascenso", ojoDe(j), 0.6, 1.3)
			sonar("retumbo", ojoDe(j), 1, 1.2)
			for i = 1, 9 do
				Dibujo.espera(i * 0.085, function()
					local c = Marioneta.lugar(j, "Corazon", CENTRO)
					local d = Dibujo.azar:NextUnitVector()
					d = V(d.X, math.abs(d.Y) * 0.7 - 0.1, -math.abs(d.Z)).Unit
					Pixel.cubos(c + d * 8, 5, Pixel.NUCLEO, 24, 0.7, 0.6, { hacia = d, cae = 20 })
					local r = Pixel.rayo(0.35, 1.5, Pixel.NUCLEO)
					r.poner(c + d * 5, d, 15)
					Dibujo.espera(0.55 - i * 0.03, r.quitar)
					Dibujo.sacudir(0.2 + i * 0.06, c)
				end)
			end
		end },
		{ t = 0, haz = function(j: Jefe)
			local p, suelo = Marioneta.lugar(j, "Corazon", CENTRO), pie(j, 0, 0)
			Pixel.trozos(Marioneta.sueltos(j, PATAS, 26), 2.4, function(q, tam)
				Pixel.polvo(q, 4, tam * 0.7, 9)
			end)
			Marioneta.fase(j, 2)
			Cine.impacto(p, ORO)
			Pixel.destello(p, 34, Pixel.ORO, 0.4)
			Pixel.columna(suelo, 13, 90, Pixel.ORO, 0.9)
			Pixel.cuadros(suelo, 46, Pixel.ORO, 0.8)
			Pixel.losas(suelo, 24, 5.4, 5, Pixel.TEMPLO, Pixel.ORO[3])
			Pixel.cubos(p, 40, Pixel.NUCLEO, 42, 1.1, 1.1)
			Pixel.cubos(p, 26, Pixel.TEMPLO, 36, 1.7, 1.6, { material = Enum.Material.SmoothPlastic })
			corona(p, suelo, 1)
			sonar("explosion", p, 0.55, 1.6)
			sonar("derrumbe", p, 0.8, 1.3)
			sonar("rugido", p, 0.45, 1.6)
			Dibujo.sacudir(1.6, p)
		end },
		{ t = 0.7, haz = function(j: Jefe)
			local p = ojoDe(j)
			Pixel.destello(p, 16, Pixel.ORO, 0.4)
			sonar("latido", p, 0.7, 1.4)
		end },
	},
}

-- Su final: el corazón late cada vez más rápido, los trozos se sueltan, se junta todo y revienta.
local LATIDOS = { -2.3, -1.75, -1.3, -0.95, -0.68, -0.48, -0.33 }
acciones.muerte = {
	sigue = 1, entra = 0.25,
	poner = function(j: Jefe, C: Canales, t: number)
		local golpe = 0
		for _, l in LATIDOS do
			if t >= l then
				golpe = math.exp(-(t - l) * 9)
			end
		end
		local lleva = tramo(t, -2.6, -0.2)
		local chupa = tramo(t, -0.16, 0)
		C.abre = (0.5 + lleva * 1.5 + golpe * 0.7) * (1 - chupa * 1.25)
		C.flojo = 1 + lleva * 3
		C.nucleo = (1.2 + golpe * 0.8) * (1 - chupa)
		C.sube = (if j.fase == 2 then 2.4 else 0) + lleva * 3.4 - chupa * 5
		C.cuerpo = suma(C.cuerpo, gira(lleva * 16, math.sin(j.reloj * 2) * 8 * lleva, math.sin(j.reloj * 3.1) * 7 * lleva))
		C.tiembla = lleva * 1.5
		C.brillo = golpe
		C.apaga = (0.25 + 0.55 * lleva) * (1 - golpe)
		C.recoge = 0
		C.cintoR, C.cintoY, C.cintoV = 12.5 + lleva * 7 - chupa * 17, 12, 1 + lleva * 5
		manosJuntas(C, 17 + lleva * 6 - chupa * 15, 14 - lleva * 5 + chupa * 9, -3, 40 * lleva, 0, 30 + 50 * lleva, -1, 0)
	end,
	marcas = {
		{ t = -2.6, haz = function(j: Jefe)
			local p = ojoDe(j)
			Cine.oscurecer(p, C3("#FFC24A"), 2.7)
			sonar("rugido", p, 0.5, 1.5)
			sonar("retumbo", p, 0.9, 1.2)
			for i, l in LATIDOS do
				Dibujo.espera(2.6 + l, function()
					local c = Marioneta.lugar(j, "Corazon", CENTRO)
					sonar("latido", c, 0.7 + i * 0.07, 1.6)
					Pixel.cuadros(V(c.X, 0.42, c.Z), 14 + i * 3, Pixel.ORO, 0.4)
					Pixel.cubos(c, 8 + i, Pixel.NUCLEO, 18 + i * 2, 0.8, 0.8)
					Dibujo.sacudir(0.3 + i * 0.1, c)
					for _ = 1, 2 do
						local d = Dibujo.azar:NextUnitVector()
						d = V(d.X, math.abs(d.Y), d.Z)
						local r = Pixel.rayo(0.5, 2.4, Pixel.ORO)
						r.poner(c + d * 4, d, 26)
						Dibujo.espera(0.3, r.quitar)
					end
				end)
			end
		end },
	},
}

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	if e.brasas then
		e.brasas.Enabled = n == 2
	end
	if e.motas then
		e.motas.Enabled = n == 1
	end
end

local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	if e.rayo then
		e.rayo.quitar()
	end
	local c = Marioneta.lugar(j, "Corazon", CENTRO)
	local suelo = V(c.X, 0.42, c.Z)
	Marioneta.luz(j, GLIFO, APAGADO)
	Marioneta.luz(j, NUCLEO, APAGADO)
	local t = 0
	Pixel.animar(function(dt) -- la brasa se enfría en el piso hasta quedar en carbón
		t += dt
		local f = math.min(1, t / 2.4)
		Marioneta.luz(j, BRASA, VIVA:Lerp(HONDA, math.min(1, f * 1.5)):Lerp(CENIZA, math.max(0, f - 0.6) * 1.6))
		Marioneta.luz(j, VENA, CALIENTE:Lerp(FUEGO, f))
		if f >= 1 then
			for _, p in j.luces[BRASA] or {} do
				p.Material = Enum.Material.Basalt
			end
		end
		return f < 1
	end)
	Pixel.trozos(Marioneta.sueltos(j, nil, 44), 2.6, function(q, tam)
		Pixel.polvo(q, 4, tam * 0.7, 10)
		if tam > 2 then
			sonar("golpazo", q, 1.2, 0.3)
		end
	end, function()
		j.modelo:Destroy()
	end)
	Cine.impacto(c, ORO)
	Pixel.destello(c, 46, Pixel.ORO, 0.5)
	Pixel.columna(suelo, 17, 150, Pixel.ORO, 1.5)
	Pixel.cuadros(suelo, 60, Pixel.ORO, 1)
	Pixel.losas(suelo, 27, 5.4, 6, Pixel.TEMPLO, Pixel.ORO[3])
	Pixel.cubos(c, 54, Pixel.ORO, 48, 1.1, 1.5)
	Pixel.cubos(c, 30, Pixel.TURQUESA, 40, 0.8, 1.6)
	Pixel.onda(suelo, 4, 60, 60, Pixel.ORO)
	corona(c, suelo, 1.5)
	sonar("explosion", c, 0.5, 1.7)
	sonar("derrumbe", c, 0.7, 1.6)
	Dibujo.sacudir(1.6, c)
	Dibujo.espera(0.7, function()
		Dibujo.sonido("victoria", nil, 0.9)
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 5,
	estampas = { ORO = "Runas", TURQUESA = "Runas", NUCLEO = "Runas", PELIGRO = "Runas" },
	usa = { kits = { "PoderRoca" }, dibujos = { "FxRoca" } },
}
return Guion
