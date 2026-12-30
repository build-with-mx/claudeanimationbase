--!strict
-- Autómata en Ruinas: una caldera con patas de columna que arrastra un martillo de pistón. Todo en él es máquina vieja: nada
-- arranca ni frena de golpe, los topes rebotan, el vapor escapa DESPUÉS del esfuerzo y los engranes aceleran antes de pegar.
-- Camina de verdad: cada pata se queda plantada donde cayó hasta que le toca dar el paso (también al voltear), y la cadera
-- sube y cae con ellas. Voltea despacio y con inercia; primero mira el ojo, luego la cabeza, luego el torso sobre su engrane.
-- A media vida la chatarra de la sala le arma el brazo que le falta, pieza por pieza.
-- Las medidas son las de la escultura (frente -Z, su derecha +X); `k` las ajusta al tamaño del juego.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Paisaje = require(Raiz:WaitForChild("Paisaje"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Vfx = require(Raiz:WaitForChild("Vfx"))
local Cine = require(Raiz:WaitForChild("Cine"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
type Marca = Marioneta.Marca
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva
local rad, deg, sin, cos = math.rad, math.deg, math.sin, math.cos
local NADA, CERO = CFrame.new(), Vector3.zero
local LEJOS = CFrame.new(0, -600, 0)
local AMBAR, CLARO = "#FFB629", "#FFE9A6"
local C_AMBAR, C_CLARO, C_APAGADO, C_BLANCO = C3(AMBAR), C3(CLARO), C3("#4A3312"), C3("#FFF8E0")
local VAHO, VAHO_GRIS = C3("#E9EEF0"), C3("#AEB6BA")
local CREMA, C_OSCURECE = C3("#F2E2C2"), C3("#FFD98A")
local POLVO = { C3("#8C8478"), C3("#5A544C") }
local C_CELESTE, C_ROJO, C_HONDO = C3("#9FE8FF"), C3("#FF5A1E"), C3("#8A2A10")
local ARRIBA = V(0, 1, 0)
local CHATARRAS = { "Chatarra1", "Chatarra2", "Chatarra3", "Chatarra4" }
local azar = Dibujo.azar

-- ===== El cuerpo, como se esculpió =====
local OJO, BOCA, HORNO = V(0, 19.6, -8.5), V(0, 17.2, -8.6), V(0, 12, -8.6)
local CHIMENEAS = { V(6, 22.2, 5.7), V(3.5, 21.4, 5.9), V(8.6, 18.4, 5.7) }
local VASTAGO, CABEZA_MARTILLO, LOMO = V(11.75, 6.6, 0), V(11.75, 1.3, -0.4), V(11.75, 5.9, 0)
local PALMA, HOMBRO_I = V(-13.5, 3.1, 0), V(-11, 16.75, 0)
local ABRE = 4 -- de en medio a cada pata
local ESLABONES, CADA_ESLABON = 18, 2.25
local GIRA, GIRA_FURIA = 90, 110 -- grados por segundo que voltea el torso (lo mismo que cuenta el servidor)
local PLANTA, PLANTA_FURIA, TUERCE = 45, 60, 80 -- las patas llegan después: a cuánto voltean, y cuánto se deja torcer la cintura
local ZANCADA, PASO, PASO_FURIA = 1.5, 0.44, 0.34 -- cuánto se deja atrás una pata antes de moverla, y cuánto tarda el paso
-- lo que llega volando a media vida, en orden, y cuándo (segundos antes del rugido)
local LLEGAN: { { any } } = {
	{ "ChatarraHombro", -1.5 }, { "ChatarraBrazo", -1.3 }, { "ChatarraEngrane", -1.15 }, { "ChatarraAntebrazo", -1 }, { "GarraPalma", -0.8 },
	{ "GarraDedo1", -0.66 }, { "GarraDedo2", -0.58 }, { "GarraDedo3", -0.5 }, { "ChatarraCubo1", -0.42 }, { "ChatarraPlaca1", -0.36 },
	{ "ChatarraCubo2", -0.3 }, { "ChatarraPlaca2", -0.24 }, { "ChatarraCubo3", -0.18 },
}
local VUELO = 0.42
local ESPERAN: { [string]: number } = { Arco3 = -1.3, Arco5 = -1.3, Arco6 = -1, Arco4 = -0.8, LlamaradaChimeneas = -0.05 }
local ARCOS = { "Arco1", "Arco2", "Arco3", "Arco4", "Arco5", "Arco6" }
local SE_CAEN = { "ChatarraCubo3", "ChatarraPlaca2", "ChatarraCubo2", "ChatarraPlaca1", "ChatarraCubo1", "GarraDedo3", "GarraDedo2", "GarraDedo1", "GarraPalma", "ChatarraAntebrazo", "ChatarraEngrane", "ChatarraBrazo", "ChatarraHombro" }

type Pie = { pie: string, pierna: string, s: number, pos: Vector3, yaw: number, de: Vector3, deYaw: number, t: number, alto: number, plantado: number }
type Vaho = { p: BasePart, pos: Vector3, v: Vector3, edad: number, vida: number, a: number, b: number, escalon: number, sube: number }
type Suyo = {
	piv: { [string]: Vector3 }, junta: { [string]: Marioneta.Junta },
	listo: boolean, despierto: boolean, yaw: number, wYaw: number, marco: CFrame, antes: Vector3, vel: Vector3,
	planta: number, plantado: CFrame, roce: number, -- hacia dónde miran las patas (el torso gira aparte), y cada cuánto rechina la cintura
	pies: { Pie }, hundido: number,
	giros: { [string]: number }, tiron: number, -- cuánto lleva girado cada engrane
	vahos: { Vaho }, sigVaho: number, humo: number, chispa: number, arco: number, arcoVe: { boolean },
	corazon: { { p: BasePart, c: Color3 } }, brilloCorazon: number, brilloLuz: number,
	ocultas: { [string]: boolean }, -- piezas que ya se le cayeron (o todavía no llegan)
	rayos: { Pixel.Rayo }, montones: { Vector3 }, mapa: RaycastParams?, salio: number, vuelan: { [string]: CFrame }?, anima: boolean,
	dt: number,
}

local function yawDe(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end
local function vuelta(a: number): number -- un ángulo entre -pi y pi
	return (a + math.pi) % (2 * math.pi) - math.pi
end
-- Giro que lleva la dirección `a` a la `b`.
local function deA(a: Vector3, b: Vector3): CFrame
	local eje = a:Cross(b)
	if eje.Magnitude < 1e-4 then
		return NADA
	end
	return CFrame.fromAxisAngle(eje.Unit, math.acos(math.clamp(a:Dot(b), -1, 1)))
end
-- Algo que apunta su «abajo» hacia `d` (el martillo), con su frente lo más cerca que se pueda de `frente`.
local function colgando(p: Vector3, d: Vector3, frente: Vector3): CFrame
	local arriba = -d.Unit
	local f = frente - arriba * frente:Dot(arriba)
	if f.Magnitude < 1e-3 then
		return CFrame.new(p) * deA(V(0, 1, 0), arriba)
	end
	return CFrame.lookAt(p, p + f, arriba)
end
local function sonar(nombre: string, donde: Vector3?, tono: number, volumen: number)
	Dibujo.sonido(nombre, donde, tono, volumen)
end
local function lugar(j: Jefe, junta: string, punto: Vector3): Vector3
	return Marioneta.lugar(j, junta, punto)
end
-- Un punto dado en su piso (derecha, alto, frente negativo), en el mundo.
local function enPiso(j: Jefe, x: number, y: number, z: number): Vector3
	local e: Suyo = j.propio
	return e.marco * V(x, y, z)
end
-- Doble latido: «lub-dub».
local function late(t: number): number
	local u = t % 1.6
	return math.max(math.exp(-u * 9), math.exp(-math.abs(u - 0.3) * 11) * 0.7)
end

-- ===== Vapor ===== : cubos claros que crecen a escalones y suben. Las piezas se hacen una vez y se reusan.
local function vaho(j: Jefe, pos: Vector3, v: Vector3, a: number, b: number, vida: number, sube: number?)
	local e: Suyo = j.propio
	e.sigVaho = e.sigVaho % #e.vahos + 1
	local x = e.vahos[e.sigVaho]
	x.pos, x.v, x.edad, x.vida, x.a, x.b, x.escalon, x.sube = pos, v, 0, vida, a, b, -1, sube or 5
end
local function resoplar(j: Jefe, cuantos: number, fuerza: number)
	for i = 1, cuantos do
		local c = CHIMENEAS[(i - 1) % 2 + 1]
		vaho(j, lugar(j, "Torso", c), V((i % 3 - 1) * 1.5, fuerza * (0.8 + (i % 4) * 0.12), 1.5), 1.2, 3.2, 1 + (i % 3) * 0.2)
	end
end
local function moverVahos(e: Suyo, dt: number, partes: { BasePart }, cfs: { CFrame })
	for _, x in e.vahos do
		if x.edad < x.vida then
			x.edad += dt
			local f = x.edad / x.vida
			if f >= 1 then
				table.insert(partes, x.p)
				table.insert(cfs, LEJOS)
				continue
			end
			x.v = x.v * math.exp(-2.4 * dt) + V(0, x.sube * dt, 0)
			x.pos += x.v * dt
			local escalon = math.floor(f * 4)
			if escalon ~= x.escalon then -- crece en cuatro saltos, como dibujado a cuadros
				x.escalon = escalon
				local lado = x.a + (x.b - x.a) * escalon / 3
				x.p.Size = V(lado, lado, lado)
				x.p.Transparency = 0.3 + 0.17 * escalon
				x.p.Color = VAHO:Lerp(VAHO_GRIS, escalon / 4)
			end
			table.insert(partes, x.p)
			table.insert(cfs, CFrame.new(x.pos))
		end
	end
end

-- ===== Nace =====
local function nuevo(j: Jefe): Suyo
	local piv: { [string]: Vector3 }, junta: { [string]: Marioneta.Junta } = {}, {}
	for _, x in j.juntas do
		piv[x.nombre], junta[x.nombre] = x.pivote, x
	end
	-- la cadena: el eslabón de muestra se repite; cada copia es una pieza más del cuerpo, suelta
	local moldes: { Marioneta.Pieza } = {}
	local corazon: { { p: BasePart, c: Color3 } } = {}
	for _, z in j.piezas do
		if z.de == "Eslabon" then
			table.insert(moldes, z)
		elseif z.de == "Fogon" then
			table.insert(corazon, { p = z.p, c = z.p.Color })
			-- el corazón late por su cuenta: no va con las demás luces
			for _, lista in j.luces do
				local i = table.find(lista, z.p)
				if i then
					table.remove(lista, i)
				end
			end
		end
	end
	local eje = piv.Eslabon or CERO
	for i = 1, ESLABONES do
		local nombre = "Eslabon" .. i
		for _, z in moldes do
			local c = z.p:Clone()
			c.Name = nombre
			c.Size = z.p.Size * 1.45
			c.Parent = j.modelo
			table.insert(j.piezas, { p = c, de = nombre, base = z.base, tam = c.Size, talla = 1 })
		end
		table.insert(j.juntas, { nombre = nombre, padre = "", pivote = eje, ida = CFrame.new(eje), vuelta = CFrame.new(-eje) })
	end
	local vahos: { Vaho } = {}
	for i = 1, 34 do
		local p = Instance.new("Part")
		p.Name = "Vaho"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size, p.CFrame = Enum.Material.SmoothPlastic, VAHO, V(1, 1, 1), LEJOS
		p.Parent = j.modelo
		vahos[i] = { p = p, pos = CERO, v = CERO, edad = 1, vida = 0, a = 1, b = 1, escalon = -1, sube = 5 }
	end
	local e: Suyo = {
		piv = piv, junta = junta, listo = false, despierto = false, yaw = 0, wYaw = 0, marco = NADA, antes = CERO, vel = CERO, planta = 0, plantado = NADA, roce = 0,
		pies = {
			{ pie = "PieD", pierna = "PiernaD", s = 1, pos = CERO, yaw = 0, de = CERO, deYaw = 0, t = -1, alto = 0, plantado = 0 },
			{ pie = "PieI", pierna = "PiernaI", s = -1, pos = CERO, yaw = 0, de = CERO, deYaw = 0, t = -1, alto = 0, plantado = 0 },
		},
		hundido = 0, giros = { pecho = 0, espalda = 0, hombro = 0, codo = 0, munon = 0, chatarra = 0 }, tiron = 0,
		vahos = vahos, sigVaho = 0, humo = 2, chispa = 0, arco = 0, arcoVe = {},
		corazon = corazon, brilloCorazon = -1, brilloLuz = -1, ocultas = {}, rayos = {}, montones = {}, mapa = nil, salio = 1, vuelan = nil, anima = false, dt = 0.016,
	}
	return e
end

-- ===== Lo de siempre =====
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	local t, furia = j.reloj, j.fase == 2
	e.dt = dt
	local aire = sin(t * (if furia then 3.6 else 2.6))
	if not e.despierto then
		-- apagado, vencido hacia adelante, hasta que alguien lo despierta
		C.sube, C.avanza, C.peso, C.cadX = -0.8, 0, 0, 0
		C.torX, C.torY, C.torZ, C.cabX, C.cabY = -17, 0, 3, -15, 8
		C.ojo, C.quijada, C.puertas, C.brillo, C.latido = -1, 5, 0, 0.12, 0
		C.brazo, C.codo, C.suelta, C.munon = V(4, 0, 3), 4, 0, -8
		C.motor, C.encendido, C.tiembla = 0, 0, 0
		C.garraB, C.garraA, C.dedos, C.arcos = V(4, 0, -6), V(8, 0, 0), 4, 0
		return
	end
	local andando = math.clamp(j.velocidad / 5, 0, 1)
	C.sube = aire * 0.16
	C.avanza, C.peso, C.cadX = -andando * 0.5, 0, 0
	-- mira: primero el ojo, luego la cabeza, y el torso hasta el final (cada uno con su propio retraso)
	local a = 0
	local vista = j.vista
	if vista then
		local d = e.marco:PointToObjectSpace(vista)
		if d.Magnitude > 3 then
			a = deg(math.atan2(d.X, -d.Z)) -- positivo: está a su derecha
		end
	end
	local pasea = sin(t * 0.7) * 0.5 + sin(t * 1.9) * 0.2
	local ojo: number = Marioneta.resorte(j, "ojo", math.clamp(a / 28, -1, 1) + pasea * (if vista then 0.25 else 1), 2.2, 0.55, dt)
	local cab: number = Marioneta.resorte(j, "cabeza", math.clamp(a * 0.55, -25, 25), 1.1, 0.7, dt)
	local tor: number = Marioneta.resorte(j, "torso", math.clamp(a * 0.3, -16, 16), 0.55, 0.8, dt)
	C.ojo, C.cabY, C.torY = ojo, -cab, -tor
	C.torX = (if furia then -6 else -2.5) + aire * 1.4 - andando * 3
	C.torZ = if furia then sin(t * 7.3) * 0.5 else 0
	C.cabX = -2 + sin(t * 1.3 + 1) * 1.5
	-- la quijada castañea a ratos
	C.quijada = 1.5 + (if (t % 4.6) < 0.7 and sin(t * 38) > 0 then 2.5 else 0) + (if furia then 3 else 0)
	C.puertas = if furia then 1 else 0
	C.brillo, C.latido = 1, 1
	-- el martillo cuelga y se arrastra: al andar se queda atrás
	C.brazo = V(-3 - andando * 13 + aire, 0, 3 + andando * 2)
	C.codo, C.suelta = 6 + andando * 6, 0
	-- el muñón da tirones, como buscando su brazo
	local tic = t % 1.2
	C.munon = if furia then 0 else 12 * math.exp(-tic * 5) * sin(tic * 22)
	C.motor, C.encendido, C.tiembla = (if furia then 3 else 1), 4, 0
	C.garraB = V(10 + aire * 3 - andando * 8, 0, -14 + sin(t * 1.7) * 2)
	C.garraA = V(24 + sin(t * 2.6 + 1) * 5, 0, 0)
	C.dedos, C.arcos = 14 + sin(t * 3.1) * 10, 0.5
end

-- ===== Patas =====
local function pisada(j: Jefe, p: Pie, fuerza: number)
	local e: Suyo = j.propio
	local donde = p.pos
	Dibujo.sacudir(0.12 + fuerza * 0.2, donde)
	Pixel.polvo(donde, 3 + math.floor(fuerza * 4), 2.4, 7 + fuerza * 6, POLVO)
	sonar("retumbo", donde, 0.75 + fuerza * 0.1, 0.25 + fuerza * 0.3)
	-- todo lo que cuelga lo siente: antenas, arbolito, placa, y la cadera se hunde
	Marioneta.empujar(j, "antenas", 60 + fuerza * 70)
	Marioneta.empujar(j, "arbol", (30 + fuerza * 30) * p.s)
	Marioneta.empujar(j, "hundir", -(1.6 + fuerza * 2.4))
	Marioneta.empujar(j, "cuelga", V(14 * fuerza, 0, 10 * p.s))
	e.humo = math.min(e.humo, 0.25)
end
local function patas(j: Jefe, dt: number, cadera: Vector3)
	local e: Suyo = j.propio
	local k, marco, yaw = j.k, e.plantado, e.planta
	local piso = marco.Position.Y
	local rapido = e.vel.Magnitude
	local dura = if j.fase == 2 then PASO_FURIA else PASO
	for i, p in e.pies do
		local otro = e.pies[3 - i]
		local casa = marco * V(p.s * ABRE * k, 0, -0.25 * k) + e.vel * 0.2
		casa = V(casa.X, piso, casa.Z)
		if p.t >= 0 then
			p.t += dt / dura
			local f = math.min(p.t, 1)
			local meta = casa + e.vel * (dura * (1 - f) + 0.16)
			p.pos = p.de:Lerp(meta, Curva.suave(f))
			p.yaw = p.deYaw + vuelta(yaw - p.deYaw) * Curva.suave(f)
			p.alto = sin(f * math.pi) ^ 0.8 * (0.9 + math.min((p.de - meta).Magnitude, 3) * 0.35) * k
			if p.t >= 1 then
				p.t, p.alto, p.plantado = -1, 0, j.reloj
				p.pos = V(p.pos.X, piso, p.pos.Z)
				pisada(j, p, math.clamp(rapido / 6 + 0.25, 0.25, 1))
			end
		else
			p.pos = V(p.pos.X, piso, p.pos.Z)
			local falta, torcido = (casa - p.pos).Magnitude, math.abs(vuelta(yaw - p.yaw))
			-- quieto se acomoda con pasos cortos; andando da la zancada completa
			local umbral = if rapido > 0.6 then ZANCADA * k else 0.7
			local otroFalta = (marco * V(otro.s * ABRE * k, 0, -0.25 * k) - otro.pos).Magnitude
			if otro.t < 0 and j.reloj - otro.plantado > 0.1 and (falta > umbral or torcido > rad(13)) and falta + torcido * 4 >= otroFalta + math.abs(vuelta(yaw - otro.yaw)) * 4 - 0.01 then
				p.t, p.de, p.deYaw = 0, p.pos, p.yaw
			elseif falta > 3.4 * k then -- lo aventaron o lo movieron de golpe: la pata se arrastra, no se despega
				p.pos = casa + (p.pos - casa).Unit * (3.4 * k)
			end
		end
	end
	-- la cadera baja lo que haga falta para que las dos patas (rígidas) alcancen su pie
	local largo = e.piv.PiernaD.Y - e.piv.PieD.Y
	local baja = 0
	for _, p in e.pies do
		local lado = marco * V(p.s * ABRE * k, 0, -0.25 * k) - marco.Position -- de dónde sale la pata
		local hueco = V(cadera.X + lado.X - p.pos.X, 0, cadera.Z + lado.Z - p.pos.Z).Magnitude
		baja = math.min(baja, math.sqrt(math.max(largo * largo - hueco * hueco, 1)) - largo + p.alto * 0.5)
	end
	e.hundido = baja
end

-- ===== De canales a postura =====
local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	local k, t, furia = j.k, j.reloj, j.fase == 2
	local pos = j.suelo.Position
	-- 1. hacia dónde mira el cuerpo: el torso gira sobre el engrane de la cintura, con inercia; las patas lo siguen despacio
	local quiere = yawDe(j.centro.LookVector)
	if not e.listo then
		e.listo, e.yaw, e.planta, e.antes = true, quiere, quiere, pos
		e.marco = CFrame.new(pos) * CFrame.Angles(0, quiere, 0)
		for _, p in e.pies do
			p.pos, p.yaw = e.marco * V(p.s * ABRE * k, 0, -0.25 * k), quiere
		end
	end
	local tope = rad(if furia then GIRA_FURIA else GIRA)
	local falta = vuelta(quiere - e.yaw)
	local wMeta = math.clamp(falta * 5, -tope, tope)
	e.wYaw += (wMeta - e.wYaw) * (1 - math.exp(-7 * dt))
	e.yaw += e.wYaw * dt
	e.marco = CFrame.new(pos) * CFrame.Angles(0, e.yaw, 0)
	local topeP = rad(if furia then PLANTA_FURIA else PLANTA) * dt
	e.planta += math.clamp(vuelta(e.yaw - e.planta) * (1 - math.exp(-6 * dt)), -topeP, topeP)
	e.planta = e.yaw - math.clamp(vuelta(e.yaw - e.planta), -rad(TUERCE), rad(TUERCE))
	e.plantado = CFrame.new(pos) * CFrame.Angles(0, e.planta, 0)
	local cintura = vuelta(e.yaw - e.planta)
	local v = (pos - e.antes) / math.max(dt, 0.001)
	e.antes = pos
	e.vel = e.vel:Lerp(if v.Magnitude < 60 then V(v.X, 0, v.Z) else CERO, 1 - math.exp(-8 * dt))

	-- 2. patas y cadera
	local corre = e.marco:VectorToWorldSpace(V(C.peso, 0, C.avanza))
	patas(j, dt, pos + corre)
	-- carga el peso en la pata que sigue en el piso
	local carga = 0
	for _, p in e.pies do
		if p.t >= 0 then
			carga -= p.s * sin(math.min(p.t, 1) * math.pi)
		end
	end
	local peso: number = Marioneta.resorte(j, "peso", carga * 0.8, 1.6, 0.8, dt)
	local hundir: number = Marioneta.resorte(j, "hundir", e.hundido, 2.4, 0.5, dt)
	local sube = math.min(C.sube + hundir, e.hundido + 0.25)
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", CERO, 2.4, 0.4, dt) * 40
	local pivC = e.piv.Cadera
	local empuja = e.plantado:VectorToObjectSpace(corre) -- la cadera se echa hacia donde mira el torso, no las patas
	local propia = CFrame.new(empuja.X + peso, sube, empuja.Z) * gira(C.cadX, 0, -peso * 1.6)
	j.pose.Cadera = CFrame.Angles(0, vuelta(e.planta - yawDe(j.suelo.LookVector)), 0) * propia
	local mundo = e.plantado * CFrame.new(pivC) * propia * CFrame.new(-pivC)
	-- el torso tuerce con los pasos sobre el engrane de la cintura
	local adelanto = (e.plantado:PointToObjectSpace(e.pies[1].pos).Z - e.plantado:PointToObjectSpace(e.pies[2].pos).Z) / k
	local tuerce: number = Marioneta.resorte(j, "tuerce", math.clamp(adelanto * 2.6, -9, 9), 1.8, 0.6, dt)
	for _, p in e.pies do
		local tobillo = p.pos + V(0, e.piv[p.pie].Y + p.alto, 0)
		local cadera = mundo * e.piv[p.pierna]
		j.pose[p.pierna] = deA(V(0, -1, 0), mundo:VectorToObjectSpace(tobillo - cadera).Unit)
		-- la punta cuelga al levantar y cae de plano
		local punta = if p.t >= 0 then sin(math.min(p.t, 1) * math.pi * 2) * 7 else 0
		j.libre[p.pie] = CFrame.new(tobillo) * CFrame.Angles(0, p.yaw, 0) * gira(punta, 0, 0)
	end

	-- 3. torso, cabeza y lo que cuelga
	local torY = C.torY + tuerce + deg(cintura)
	j.pose.Torso = gira(C.torX + jalon.X, torY, C.torZ + peso * 2.2 + jalon.Z)
	j.pose.Cabeza = gira(C.cabX - jalon.X * 0.6, C.cabY, 0)
	j.pose.Mandibula = gira(math.clamp(C.quijada, 0, 9), 0, 0)
	j.pose.Ojo = CFrame.new(math.clamp(C.ojo, -1, 1) * 1.25 * k, 0, 0)
	j.pose.PuertaD, j.pose.PuertaI = gira(0, -118 * C.puertas, 0), gira(0, 118 * C.puertas, 0)
	local antenas: number = Marioneta.resorte(j, "antenas", 0, 5.5, 0.12, dt)
	j.pose.AntenaD, j.pose.AntenaI = gira(antenas * 0.5, 0, antenas), gira(-antenas * 0.7, 0, -antenas * 1.2)
	j.pose.Arbol = gira(0, 0, Marioneta.resorte(j, "arbol", 0, 2.2, 0.18, dt) + sin(t * 1.4) * 1.5)
	local cuelga: Vector3 = Marioneta.resorte(j, "cuelga", V(C.torX * 0.5, 0, 0), 1.7, 0.2, dt)
	j.pose.PlacaSuelta = gira(cuelga.X, 0, cuelga.Z + sin(t * 2.1) * 2)
	local tiembla = C.tiembla
	for i, n in { "ChimeneaA", "ChimeneaB", "ChimeneaC" } do
		j.pose[n] = gira(sin(t * 47 + i * 2) * 2 * tiembla, 0, sin(t * 53 + i) * 2 * tiembla + (if i == 3 then antenas * 0.15 else 0))
	end

	-- al girar rápido la cintura rechina y suelta chispas
	e.roce -= dt
	if e.despierto and not j.muerto and math.abs(e.wYaw) > rad(48) and e.roce <= 0 then
		e.roce = 0.14
		local lado = if e.wYaw > 0 then -1 else 1
		local p = lugar(j, "Cadera", V(3.4 * lado, 7.4, -3.4))
		Pixel.cubos(p, 2, Pixel.ORO, 12, 0.35, 0.4, { hacia = e.marco:VectorToWorldSpace(V(lado, 0.5, -0.4)), abre = 0.5 })
		if math.random() < 0.35 then
			sonar("raspar", p, 0.55 + math.random() * 0.1, 0.35)
		end
	end

	-- 4. engranes: cada uno a su paso; el del muñón a tirones
	local g = e.giros
	local function motor(i: number): number
		return C.motor * math.clamp(C.encendido - (i - 1), 0, 1)
	end
	g.pecho += 12 * motor(1) * dt
	g.espalda += 20 * motor(2) * dt
	g.hombro += 30 * motor(3) * dt
	g.codo -= 45 * motor(3) * dt
	g.chatarra += 40 * motor(4) * dt
	if furia then
		g.munon += 55 * motor(4) * dt
	elseif motor(4) > 0.5 and t - e.tiron > 1.2 / C.motor then
		e.tiron = t
		Marioneta.fijar(j, "tiron", g.munon)
		g.munon += 15
	end
	local munon: number = if furia then g.munon else Marioneta.resorte(j, "tiron", g.munon, 4, 0.3, dt)
	j.pose.EngranePecho = gira(0, 0, g.pecho + (C.cerradura or 0))
	j.pose.EngraneEspalda = gira(0, 0, g.espalda)
	j.pose.EngraneCintura = gira(0, -torY * 2.5 + g.pecho * 0.3, 0)
	j.pose.EngraneHombroD, j.pose.EngraneCodoD = gira(g.hombro, 0, 0), gira(g.codo, 0, 0)
	j.pose.EngraneMunon = gira(munon, 0, 0)
	j.pose.MunonI = gira(C.munon, 0, 0)

	-- 5. el brazo del martillo. El vástago sale lo que haga falta para que la cabeza descanse en el piso
	local brazo: Vector3 = C.brazo
	j.pose.BrazoD = gira(brazo.X, brazo.Y, brazo.Z)
	j.pose.AntebrazoD = gira(C.codo, 0, 0)
	local sale = C.piston
	if sale == nil then
		local alto = lugar(j, "PunoD", CABEZA_MARTILLO).Y - pos.Y + e.salio * k
		sale = Marioneta.resorte(j, "piston", math.clamp((alto - 0.15) / k, 0, 3.2), 6, 0.7, dt)
	else
		Marioneta.fijar(j, "piston", sale)
	end
	e.salio = sale
	j.pose.PistonD = CFrame.new(0, -sale * k, 0)
	-- chispas del martillo arrastrado
	e.chispa -= dt
	if e.despierto and not j.gesto and e.vel.Magnitude > 2 and e.chispa <= 0 then
		e.chispa = 0.16
		local p = lugar(j, "PunoD", CABEZA_MARTILLO)
		Pixel.cubos(V(p.X, pos.Y + 0.3, p.Z), 2, Pixel.ORO, 9, 0.35, 0.45, { hacia = -e.vel.Unit + V(0, 0.7, 0), abre = 0.5 })
	end
	-- la cadena: del vástago al lomo del puño
	local suelto: CFrame? = C.puno
	local eslabones = 0
	if suelto then
		j.libre.PunoD = suelto
		local a, b = lugar(j, "PistonD", VASTAGO), suelto.Position
		local largo = (b - a).Magnitude
		eslabones = math.min(ESLABONES, math.floor(largo / (CADA_ESLABON * k)))
		local floja: number = C.floja or 0
		for i = 1, eslabones do
			local u = (i - 0.5) / eslabones
			local q = a:Lerp(b, u) - V(0, floja * 4 * u * (1 - u), 0)
			q = V(q.X, math.max(q.Y, pos.Y + 0.6), q.Z)
			local d = (b - a) - V(0, floja * 4 * (1 - 2 * u), 0)
			j.libre["Eslabon" .. i] = CFrame.lookAt(q, q + d) * CFrame.Angles(0, 0, (i % 2) * math.pi / 2)
		end
	end
	for i = eslabones + 1, ESLABONES do
		j.libre["Eslabon" .. i] = LEJOS
	end
	j.libre.Eslabon = LEJOS

	-- 6. el corazón late (y las luces con él)
	local pulso = late(t) * C.latido
	j.pose.Fogon = CFrame.new(0, 0, -(pulso * 0.3 + (if furia then 0.25 else 0) + (C.ruge or 0) * 0.5) * k)
	local brillo = math.floor((C.brillo * (0.7 + pulso * 0.3) + (C.ruge or 0) * 0.3) * 12 + 0.5) / 12
	if brillo ~= e.brilloCorazon then
		e.brilloCorazon = brillo
		for _, x in e.corazon do
			x.p.Color = if brillo <= 1 then C_APAGADO:Lerp(x.c, math.max(brillo, 0)) else x.c:Lerp(C_BLANCO, math.min(brillo - 1, 1))
		end
	end
	local luz = math.floor(math.clamp(C.brillo * (0.86 + pulso * 0.14), 0, 1) * 10 + 0.5) / 10
	if luz ~= e.brilloLuz then
		e.brilloLuz = luz
		Marioneta.luz(j, AMBAR, C_APAGADO:Lerp(C_AMBAR, luz))
		Marioneta.luz(j, CLARO, C_APAGADO:Lerp(C_CLARO, luz))
	end

	-- 7. el brazo de chatarra
	if furia then
		local gb: Vector3, ga: Vector3 = C.garraB, C.garraA
		j.pose.ChatarraBrazo = gira(gb.X, gb.Y, gb.Z)
		j.pose.ChatarraAntebrazo = gira(ga.X, ga.Y, ga.Z)
		j.pose.GarraPalma = gira(C.muneca or 0, 0, 0)
		j.pose.ChatarraHombro = CFrame.new(0, (0.3 + sin(t * 2.3) * 0.25) * k, 0) * gira(sin(t * 1.9) * 5, 0, -6)
		j.pose.ChatarraEngrane = gira(0, 0, g.chatarra)
		local dedos: number = C.dedos
		j.pose.GarraDedo1, j.pose.GarraDedo2, j.pose.GarraDedo3 = gira(dedos, 0, 0), gira(-dedos * 0.5, 0, -dedos * 0.87), gira(-dedos * 0.5, 0, dedos * 0.87)
		for i, n in { "ChatarraCubo1", "ChatarraCubo2", "ChatarraCubo3", "ChatarraPlaca1", "ChatarraPlaca2" } do
			j.pose[n] = CFrame.new(0, sin(t * 2 + i * 1.7) * 0.35 * k, 0) * gira(t * 20 + i * 50, t * (26 + i * 5), 0)
		end
		j.pose.LlamaradaHorno = CFrame.new(0, (sin(t * 11) * 0.2 + (C.ruge or 0) * 0.8) * k, 0)
		j.pose.LlamaradaChimeneas = CFrame.new(0, (sin(t * 9 + 1) * 0.3 - 0.5 + (C.ruge or 0) * 1.2) * k, 0)
		-- los rayos parpadean: dos o tres a la vez, y cambian cada 0.08 s
		e.arco -= dt
		if e.arco <= 0 then
			e.arco = 0.08
			for i in ARCOS do
				e.arcoVe[i] = math.random() < 0.42 * C.arcos
			end
		end
		for i, n in ARCOS do
			if not e.arcoVe[i] then
				j.libre[n] = LEJOS
			end
		end
		if C.sinOjoRojo then
			j.libre.OjoRojo = LEJOS
		end
	end
	for n in e.ocultas do
		j.libre[n] = LEJOS
	end
	-- lo que llega volando (cambio de fase): la acción dice dónde va cada pieza en este cuadro
	local vuelan = e.vuelan
	if vuelan then
		for n, cf in vuelan do
			j.libre[n] = cf
		end
		e.vuelan = nil
	end

	-- 8. vapor: resopla cada tanto, y más seguido enojado. Sus cubos se mueven con el reloj de los efectos mientras exista su cuerpo
	if not e.anima and j.modelo.Parent then
		e.anima = true
		Pixel.animar(function(dt2, partes, cfs)
			if not j.modelo.Parent then
				e.anima = false
				return false
			end
			moverVahos(e, dt2, partes, cfs)
			return true
		end)
	end
	if e.despierto then
		e.humo -= dt
		if e.humo <= 0 then
			e.humo = if furia then 1.3 else 3.6
			resoplar(j, 2, 5)
		end
	end
	-- un rayo que se quedó sin su gesto (lo interrumpieron) se apaga
	if #e.rayos > 0 and not (j.gesto and (j.gesto.nombre == "ojo" or j.gesto.nombre == "descarga")) then
		for _, r in e.rayos do
			r.quitar()
		end
		table.clear(e.rayos)
	end
end

-- ===== Acciones =====
local function despertar(j: Jefe)
	local e: Suyo = j.propio
	e.despierto = true
end
-- Hacia dónde queda un punto del mundo, en grados desde su frente (positivo: a su derecha), y a qué distancia.
local function rumboA(j: Jefe, p: Vector3): (number, number)
	local e: Suyo = j.propio
	local d = e.marco:PointToObjectSpace(p)
	return deg(math.atan2(d.X, -d.Z)), V(d.X, 0, d.Z).Magnitude
end
local function chispas(p: Vector3, cuantas: number, fuerza: number, hacia: Vector3?)
	Pixel.cubos(p, cuantas, Pixel.ORO, fuerza, 0.4, 0.5, { hacia = hacia, abre = 0.6 })
end
local function clonc(j: Jefe, junta: string, punto: Vector3, tono: number)
	local p = lugar(j, junta, punto)
	sonar("choque", p, tono, 0.5)
	chispas(p, 3, 8)
end
-- Arco eléctrico quebrado entre dos puntos.
local function arco(de: Vector3, a: Vector3, ancho: number, dura: number)
	local largo = (a - de).Magnitude
	local puntos = { de }
	for i = 1, 2 do
		table.insert(puntos, de:Lerp(a, i / 3) + azar:NextUnitVector() * largo * 0.17)
	end
	table.insert(puntos, a)
	Vfx.cinta("FxCintaRayo", puntos, ancho, C_CELESTE, dura, { entra = 0.04, brillo = 2.6 })
end
-- Arcos que brincan de un punto a lo que tenga cerca, con sus chispas.
local function chisporrotea(p: Vector3, radio: number, cuantos: number)
	for _ = 1, cuantos do
		local d = azar:NextUnitVector()
		arco(p, p + V(d.X, math.abs(d.Y) * 0.6 - 0.2, d.Z) * radio, radio * 0.3, 0.18)
	end
	Vfx.chispas(p, ARRIBA, 4, 26, 180, C_BLANCO, C_CELESTE)
end
-- Nube de vapor grande y translúcida.
local function nube(p: Vector3, cuantas: number, radio: number, vida: number)
	Vfx.motas("FxHumo", CFrame.new(p), { n = cuantas, color = CREMA, color2 = C_BLANCO, area = V(radio, 1, radio), tam = { 9, 13, 17 }, vida = { vida * 0.7, vida }, vel = { 2, 6 }, abre = 80, freno = 1, giro = { 0, 360 }, gira = { -40, 40 }, brillo = 1.1, suma = 0.18, alfa = { 0.4, 0.55, 1 } })
end
-- Chatarra esculpida que salta de un golpe.
local function chatarra(p: Vector3, cuantos: number, radio: number, tam: number)
	Vfx.vuelan(CHATARRAS, p + V(0, 0.6, 0), cuantos, radio, tam, 0.9)
end
-- Metal al rojo en el piso: una raya que llega en `llega` segundos y se enfría despacio.
local function alRojo(de: Vector3, a: Vector3, ancho: number, llega: number, dura: number)
	local veces = math.max(1, (a - de).Magnitude / 9)
	Vfx.raya("FxCintaLlama", de, a, ancho, C_ROJO, dura, { entra = llega, queda = dura * 0.3, veces = veces, brillo = 2.1, suma = 0.6, color2 = C_HONDO })
	Vfx.raya("FxCintaHaz", de, a, ancho * 0.22, C_AMBAR, dura * 0.3, { entra = llega, queda = 0.05, veces = veces, brillo = 2 })
end
-- Su marca: un engrane encendido en el piso bajo el golpe.
local function sello(p: Vector3, radio: number, dura: number)
	Vfx.piso("FxSelloEngrane", p, radio * 0.4, radio, dura, C_AMBAR, { entra = 0.1, gira = 1.2, brillo = 1.8, alfa = { 0, 0.1, 0.4, 1 } })
end
local function mapaDe(e: Suyo): RaycastParams
	local m = e.mapa
	if m then
		return m
	end
	local nuevoM = RaycastParams.new()
	nuevoM.FilterType = Enum.RaycastFilterType.Include
	nuevoM.FilterDescendantsInstances = { workspace:FindFirstChild("Mapa") :: Instance }
	e.mapa = nuevoM
	return nuevoM
end

local acciones: { [string]: Marioneta.Accion } = {}

-- Despierta: el corazón late una vez, dos; los engranes arrancan uno por uno; el ojo corre por su riel y se clava; se
-- endereza y azota el martillo.
acciones.alerta = {
	sigue = 0.9, entra = 0.05, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number)
		despertar(j)
		local e: Suyo = j.propio
		C.sube = claves(t, { { -1.7, -0.8 }, { -0.7, -0.9 }, { -0.25, 0.25, "pasa" }, { 0.02, -0.5, "cae" }, { 0.35, 0.1, "pasa" }, { 0.9, 0 } })
		C.torX = claves(t, { { -1.7, -17 }, { -0.75, -18.5 }, { -0.22, 5, "pasa" }, { -0.08, 6 }, { 0.04, -9, "cae" }, { 0.4, -1, "pasa" }, { 0.9, -2.5 } })
		C.torZ = claves(t, { { -1.7, 2 }, { -0.4, 0 } })
		C.cabX = claves(t, { { -1.7, -15 }, { -0.8, -12 }, { -0.4, 4, "pasa" }, { 0.05, -6, "cae" }, { 0.5, -2 } })
		C.cabY = claves(t, { { -1.7, 6 }, { -0.5, 0 } })
		-- los dos latidos prenden las luces a golpes
		local l1, l2 = math.exp(-math.max(t + 1.6, 0) * 5) * tramo(t, -1.62, -1.58), math.exp(-math.max(t + 1.2, 0) * 5) * tramo(t, -1.22, -1.18)
		C.brillo = math.clamp(0.12 + l1 * 0.7 + l2 * 0.9 + tramo(t, -1.0, -0.4) * 0.9, 0, 1)
		C.latido = tramo(t, -0.6, -0.2)
		C.encendido = claves(t, { { -1.05, 0 }, { -0.95, 1, "frena" }, { -0.83, 1 }, { -0.75, 2, "frena" }, { -0.63, 2 }, { -0.55, 3, "frena" }, { -0.43, 3 }, { -0.35, 4, "frena" } })
		C.motor = claves(t, { { -1.05, 3 }, { -0.1, 3.5 }, { 0.6, 1 } })
		-- el ojo corre de un extremo al otro y se clava en ti
		local a = if j.vista then rumboA(j, j.vista) else 0
		C.ojo = claves(t, { { -1.7, -1 }, { -1.05, -1 }, { -0.85, 1, "pasa" }, { -0.6, -0.8, "pasa" }, { -0.38, math.clamp(a / 28, -1, 1), "pasa" } })
		C.quijada = claves(t, { { -1.7, 5 }, { -0.7, 2 }, { -0.1, 1 }, { 0.05, 8, "frena" }, { 0.5, 2 } })
		-- levanta el martillo y lo deja caer
		C.brazo = claves(t, { { -1.7, V(4, 0, 3) }, { -0.75, V(-2, 0, 4) }, { -0.2, V(24, 0, 12), "pasa" }, { -0.06, V(26, 0, 13) }, { 0.03, V(10, 0, 5), "cae" }, { 0.9, V(-3, 0, 3) } })
		C.codo = claves(t, { { -0.75, 4 }, { -0.2, 26, "frena" }, { 0.03, 2, "cae" }, { 0.9, 6 } })
		C.piston = claves(t, { { -1.7, 1 }, { -0.75, 1 }, { -0.25, 0, "frena" }, { -0.06, 0 }, { 0.03, 2.6, "cae" }, { 0.25, 1.4, "pasa" }, { 0.9, 1 } })
		C.munon = claves(t, { { -0.7, -8 }, { -0.5, 14, "pasa" }, { 0.2, 0 } })
		C.tiembla = tramo(t, 0.05, 0.15) * (1 - tramo(t, 0.3, 0.9))
		e.humo = 1
	end,
	marcas = {
		{ t = -1.6, haz = function(j: Jefe) sonar("latido", lugar(j, "Torso", HORNO), 0.7, 0.9) end },
		{ t = -1.2, haz = function(j: Jefe) sonar("latido", lugar(j, "Torso", HORNO), 0.75, 1) end },
		{ t = -1.0, haz = function(j: Jefe) clonc(j, "Torso", V(3.5, 12, -8.5), 0.6) end },
		{ t = -0.8, haz = function(j: Jefe) clonc(j, "Torso", V(-2.75, 11.5, 7.5), 0.7) end },
		{ t = -0.6, haz = function(j: Jefe) clonc(j, "BrazoD", V(15.6, 16.75, 0), 0.8) end },
		{ t = -0.4, haz = function(j: Jefe)
			clonc(j, "MunonI", V(-10, 16.75, 0), 0.9)
			local p = lugar(j, "Ojo", OJO)
			Pixel.destello(p, 3, Pixel.ORO, 0.3)
			sonar("zumbido", p, 1.3, 0.6)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = lugar(j, "PunoD", CABEZA_MARTILLO)
			p = V(p.X, j.suelo.Position.Y, p.Z)
			Pixel.losas(p, 6, 2, 1.2, Pixel.CHATARRA, C_AMBAR)
			sello(p, 7, 1.3)
			Pixel.polvo(p, 12, 3.5, 16, POLVO)
			chispas(p + V(0, 0.5, 0), 8, 16)
			Dibujo.sacudir(0.8, p)
			sonar("golpazo", p, 0.7, 1)
		end },
		{ t = 0.12, haz = function(j: Jefe)
			resoplar(j, 6, 9)
			sonar("soplo", lugar(j, "Torso", CHIMENEAS[1]), 0.6, 0.7)
		end },
	},
}

-- Puño de pistón: brazo atrás (los pistones silban), apunta, y el puño sale con su cadena. Se queda clavado con las rejas
-- abiertas y jadeando; luego lo recoge arrastrando.
local SALIDA = 0.13
acciones.puno = {
	sigue = 3, entra = 0.22, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		local k = j.k
		local clavado: number, recoge: number = g.d.clavado or 1.6, g.d.recoge or 0.45
		local fin = clavado + recoge -- cuando el puño ya volvió a su vástago
		local blanco = g.punto or enPiso(j, 6, 0, -26)
		local a, lejos = rumboA(j, blanco)
		a = math.clamp(a, -55, 80)
		-- anticipación: la cadera se sienta, el torso tuerce hacia atrás por su derecha y el brazo se recoge; todo a destiempo
		local carga = Curva.suave(tramo(t, -g.dur, -g.dur * 0.45))
		local suelta = tramo(t, -0.07, 0.05)
		local vuelve = Curva.suave(tramo(t, clavado - 0.25, fin + 0.3))
		C.sube = claves(t, { { -g.dur, 0 }, { -g.dur * 0.5, -0.7 }, { -0.1, -0.85 }, { 0.04, -0.2, "cae" }, { 0.3, -0.9, "pasa" }, { clavado, -0.7 }, { fin + 0.4, 0 } })
		C.avanza = claves(t, { { -g.dur, 0 }, { -g.dur * 0.4, 1.1 }, { -0.1, 1.3 }, { 0.05, -1.6, "cae" }, { 0.35, -1.1, "pasa" }, { clavado, -1 }, { fin + 0.4, 0 } })
		C.torY = claves(t, { { -g.dur, C.torY }, { -g.dur * 0.35, -24 - a * 0.25 }, { -0.1, -27 - a * 0.25 }, { 0.05, 16 - a * 0.5, "cae" }, { 0.3, 9 - a * 0.5, "pasa" }, { clavado, 8 - a * 0.5 }, { fin + 0.4, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -g.dur * 0.4, 5 }, { -0.1, 7 }, { 0.05, -11, "cae" }, { 0.3, -7, "pasa" }, { clavado * 0.5, -9 }, { clavado, -8 }, { fin + 0.4, -2.5 } }) + sin(t * 5.5) * 1.2 * tramo(t, 0.3, 0.6) * (1 - vuelve)
		C.cabY, C.cabX = -a * 0.5, claves(t, { { -g.dur, -2 }, { -0.1, 3 }, { 0.06, -7, "cae" }, { fin, -2 } })
		C.ojo = math.clamp(a / 28, -1, 1)
		-- el brazo: hacia atrás y arriba, y luego apunta al blanco
		local atras, apunta = V(-34, -18, 16), V(74 - math.clamp(lejos, 12, 40) * 0.25, -a - C.torY, 6)
		C.brazo = if t < 0.05
			then claves(t, { { -g.dur, C.brazo }, { -g.dur * 0.3, atras }, { -0.09, atras + V(-5, 0, 2) }, { 0.05, apunta, "cae" } })
			else claves(t, { { 0.05, apunta }, { 0.22, apunta + V(-7, 0, 0), "pasa" }, { clavado, apunta + V(-5, 0, 0) }, { fin, apunta + V(-16, 0, 0), "frena" }, { fin + 0.45, V(-3, 0, 3) } })
		C.codo = claves(t, { { -g.dur, C.codo }, { -g.dur * 0.3, 58 }, { -0.09, 64 }, { 0.05, 4, "cae" }, { clavado, 8 }, { fin, 26, "frena" }, { fin + 0.45, 6 } })
		C.piston = claves(t, { { -g.dur, (j.propio :: Suyo).salio }, { -g.dur * 0.3, 0 }, { -0.07, 0 }, { 0.04, 3.2, "cae" }, { 0.2, 2.6, "pasa" }, { clavado, 2.8 }, { fin, 0.3, "frena" }, { fin + 0.1, 1.4, "pasa" }, { fin + 0.45, 1 } })
		C.munon = claves(t, { { -g.dur, 0 }, { -0.1, 14 }, { 0.05, -12, "cae" }, { 0.5, 0, "pasa" } })
		-- los engranes aceleran antes del golpe y se atoran con él
		C.motor = claves(t, { { -g.dur, C.motor }, { -0.1, 7, "acelera" }, { 0.06, 0 }, { clavado, 0.4 }, { fin, 5 }, { fin + 0.4, C.motor } })
		C.tiembla = math.max(carga * (1 - suelta) * 0.6, tramo(t, 0.1, 0.2) * (1 - tramo(t, 0.5, 1.2)))
		C.quijada = claves(t, { { -g.dur, 1.5 }, { -0.1, 0 }, { 0.06, 8, "frena" }, { clavado, 6 + sin(t * 5.5) * 2 }, { fin, 2 } })
		-- guardia abierta: las rejas del horno se abren mientras está clavado
		if g.d.ultimo then
			C.puertas = math.max(C.puertas, claves(t, { { 0.1, 0 }, { 0.3, 1, "rebota" }, { clavado - 0.1, 1 }, { clavado + 0.25, 0, "acelera" } }))
		end
		-- el puño suelto: sale en 0.13 s, se clava, y regresa arrastrando
		if t > -0.02 and t < fin then
			local piso = j.suelo.Position.Y
			local mano = lugar(j, "PistonD", LOMO)
			local plano = V(blanco.X - mano.X, 0, blanco.Z - mano.Z)
			local dir = if plano.Magnitude > 0.5 then plano.Unit else e.marco.LookVector
			local clavo = V(blanco.X, piso + 4.4 * k, blanco.Z) - dir * (2.6 * k)
			local cae = (dir - V(0, 1.15, 0)).Unit
			local f: number, floja: number
			if t < clavado then
				f = Curva.cae(tramo(t, -0.02, SALIDA) * 0.55 + 0.45) * 1.02 - 0.02
				f = math.clamp((f - 0.0) / 1.0, 0, 1)
				-- tensa al llegar; mientras está clavado vibra apenas
				floja = (1 - f) * 2 + (if t > SALIDA then math.exp(-(t - SALIDA) * 6) * sin(t * 40) * 0.5 + 0.35 else 0)
			else
				f = 1 - Curva.suave(tramo(t, clavado, fin))
				floja = 0.6 + (1 - f) * 1.5
			end
			local p = mano:Lerp(clavo, f)
			if t >= clavado then -- de regreso viene a rastras hasta que el vástago lo levanta
				p = V(p.X, math.max(mano.Y + (piso + 2.8 * k - mano.Y) * math.min(f * 4, 1), p.Y - 1.4 * k * math.min(f * 4, 1)), p.Z)
			end
			local hacia = (lugar(j, "PistonD", V(11.75, 1, 0)) - mano).Unit:Lerp(cae, math.clamp(f * 1.6, 0, 1))
			C.puno = colgando(p, hacia, dir + V(0, 0.01, 0))
			C.floja = floja
		end
	end,
	marcas = {
		{ t = -0.85, haz = function(j: Jefe)
			-- los pistones chicos del antebrazo silban
			local p = lugar(j, "AntebrazoD", V(11.75, 9.5, 2))
			for i = 1, 3 do
				vaho(j, p, V(i - 2, 2, 3), 0.7, 1.8, 0.6)
			end
			Vfx.vaho(p, 3 * j.k, 3, 0.8, VAHO_GRIS, VAHO, 0.3, 1.2)
			Vfx.rachas(p, ((j.propio :: Suyo).marco.LookVector * -1 + ARRIBA * 0.5).Unit, 4, 2.4, 30, 26, VAHO)
			sonar("soplo", p, 1.5, 0.6)
			sonar("resorte", p, 0.6, 0.5)
		end },
		{ t = -0.02, haz = function(j: Jefe)
			sonar("propulsor", lugar(j, "PistonD", VASTAGO), 0.8, 0.9)
			sonar("cadenas", lugar(j, "PistonD", VASTAGO), 0.9, 0.8)
		end },
		{ t = SALIDA, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local b = g.punto or enPiso(j, 6, 0, -26)
			local p = V(b.X, j.suelo.Position.Y, b.Z)
			Pixel.impacto(p, 14 * j.k, Pixel.ORO, Pixel.CHATARRA)
			sello(p, 10 * j.k, 1.6)
			chatarra(p, 5, 7 * j.k, 1 * j.k)
			Pixel.polvo(p, 10, 4, 20, POLVO)
			Dibujo.sacudir(1.5, p)
			sonar("golpazo", p, 0.6, 1)
			sonar("derrumbe", p, 1.1, 0.5)
			Marioneta.empujar(j, "antenas", 160)
			Marioneta.empujar(j, "arbol", 50)
			e.humo = 0.35 -- el vapor escapa después del esfuerzo
		end },
		{ t = 0.2, haz = function(j: Jefe, g: Gesto)
			-- atorado: rechina y echa chispas hasta que lo recoge
			local b = g.punto
			if not b then
				return
			end
			for i = 0, math.floor(((g.d.clavado or 1.6) - 0.35) / 0.3) do
				Dibujo.espera(i * 0.3, function()
					if j.gesto == g and j.modelo.Parent then
						local q = V(b.X, j.suelo.Position.Y + 1.2, b.Z) + azar:NextUnitVector() * 1.6 * j.k
						Vfx.chispas(q, ARRIBA, 5, 32, 70, C_CLARO, C_AMBAR)
						if i % 2 == 0 then
							Vfx.estrella(q, 2.6, C_CLARO, 0.12)
						end
					end
				end)
			end
		end },
		{ t = 0.4, haz = function(j: Jefe)
			resoplar(j, 6, 10)
			sonar("soplo", lugar(j, "Torso", CHIMENEAS[1]), 0.55, 0.8)
		end },
		{ t = 0.45, haz = function(j: Jefe, g: Gesto)
			if g.d.ultimo then
				local p = lugar(j, "Torso", HORNO)
				sonar("choque", p, 0.7, 0.7)
				Pixel.destello(p, 4, Pixel.BRASA, 0.3)
			end
		end },
	},
}
-- lo que pasa al recogerlo depende de cuánto estuvo clavado: va como marca movible
table.insert(acciones.puno.marcas :: { Marca }, { t = 0.46, haz = function(j: Jefe, g: Gesto)
	local clavado: number, recoge: number = g.d.clavado or 1.6, g.d.recoge or 0.45
	local b = g.punto
	Dibujo.espera(math.max(clavado - 0.46, 0), function()
		if j.gesto == g and b and j.modelo.Parent then
			sonar("cadenas", b, 1.1, 0.9)
			sonar("raspar", b, 0.8, 0.8)
			local mano = lugar(j, "PistonD", LOMO)
			for i = 1, 4 do
				local q = b:Lerp(V(mano.X, b.Y, mano.Z), i / 5)
				Dibujo.espera(recoge * i / 5, function()
					if j.gesto == g then
						chispas(q + V(0, 0.4, 0), 3, 9)
						Pixel.polvo(q, 2, 2.4, 6, POLVO)
					end
				end)
			end
			Dibujo.espera(recoge, function()
				if j.gesto == g then
					clonc(j, "PistonD", VASTAGO, 0.8)
					Marioneta.empujar(j, "antenas", 90)
					resoplar(j, 3, 6)
				end
			end)
		end
	end)
end })

-- Engranes rodantes: se echa atrás, los engranes brotan del piso girando cada vez más rápido, y con un pisotón salen
-- rodando de canto por sus carriles.
local BROTAN = 0.6
acciones.engranes = {
	sigue = 0.9, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		C.sube = claves(t, { { -g.dur, 0 }, { -0.2, 0.5, "suave" }, { -0.08, 0.6 }, { 0.04, -1.1, "cae" }, { 0.35, -0.2, "pasa" }, { 0.9, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.25, 9 }, { -0.08, 10 }, { 0.04, -13, "cae" }, { 0.35, -5, "pasa" }, { 0.9, -2.5 } })
		C.cadX = claves(t, { { -g.dur, 0 }, { -0.2, 3 }, { 0.04, -3, "cae" }, { 0.5, 0 } })
		C.cabX = claves(t, { { -g.dur, -2 }, { -0.2, 6 }, { 0.06, -8, "cae" }, { 0.6, -2 } })
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -0.3, V(-20, 0, 22) }, { -0.08, V(-24, 0, 26) }, { 0.04, V(30, 0, 4), "cae" }, { 0.3, V(18, 0, 5), "pasa" }, { 0.9, V(-3, 0, 3) } })
		C.codo = claves(t, { { -g.dur, C.codo }, { -0.3, 40 }, { 0.04, 8, "cae" }, { 0.9, 6 } })
		C.munon = claves(t, { { -g.dur, 0 }, { -0.3, -25 }, { 0.04, 30, "cae" }, { 0.5, 0, "pasa" } })
		C.garraB = claves(t, { { -g.dur, C.garraB }, { -0.3, V(-25, 0, -30) }, { 0.04, V(40, 0, -10), "cae" }, { 0.9, C.garraB } })
		C.motor = claves(t, { { -g.dur, C.motor }, { -0.05, 9, "acelera" }, { 0.5, C.motor } })
		C.quijada = claves(t, { { -g.dur, 1.5 }, { -0.1, 0 }, { 0.05, 7, "frena" }, { 0.7, 2 } })
		C.tiembla = tramo(t, 0.05, 0.15) * (1 - tramo(t, 0.4, 0.9))
	end,
	marcas = {
		{ t = -BROTAN, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local k = j.k
			local carriles: { { any } } = g.d.carriles or {}
			local vel: number, sale: number = g.d.vel or 28, g.d.sale or 8
			local moldes: { BasePart } = {}
			for _, z in j.piezas do
				if z.de == "EngraneHombroD" then
					table.insert(moldes, z.p)
				end
			end
			if #moldes == 0 then
				return
			end
			local radio = 3.1 * k
			local centro = V(j.centro.Position.X, j.suelo.Position.Y, j.centro.Position.Z)
			type Rueda = { p: { BasePart }, rel: { CFrame }, d: Vector3, largo: number, rota: boolean, rastro: number, chispa: BasePart }
			local ruedas: { Rueda } = {}
			for _, c in carriles do
				local r: Rueda = {
					p = {}, rel = {}, d = c[1], largo = c[2], rota = false, rastro = 0,
					chispa = Vfx.motas("FxRaya", LEJOS, { cada = 22, dura = BROTAN + c[2] / vel, color = C_ROJO, color2 = C_CLARO, tam = { 2.2, 1.5, 0 }, vida = { 0.2, 0.4 }, vel = { 18, 40 }, abre = 24, cae = 30, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -0.9 }, brillo = 2.8, suma = 1 }),
				}
				for i, m in moldes do
					local copia = m:Clone()
					copia.CFrame = LEJOS
					copia.Parent = j.modelo
					r.p[i], r.rel[i] = copia, moldes[1].CFrame:ToObjectSpace(m.CFrame)
				end
				table.insert(ruedas, r)
			end
			sonar("raspar", centro, 0.6, 0.8)
			Dibujo.espera(BROTAN, function() -- cada uno deja su corte al rojo en el piso
				if j.gesto == g and j.modelo.Parent then
					for _, r in ruedas do
						alRojo(centro + r.d * sale + V(0, 0.5, 0), centro + r.d * (sale + r.largo) + V(0, 0.5, 0), 2.2, r.largo / vel, 0.9)
					end
				end
			end)
			local t = -BROTAN
			Pixel.animar(function(dt, partes, cfs)
				t += dt
				local vivo = j.modelo.Parent ~= nil and not j.muerto and (t > 0 or (j.gesto ~= nil and j.gesto == g))
				local quedan = false
				for _, r in ruedas do
					if r.rota then
						continue
					end
					local va = math.max(t, 0) * vel
					local p = centro + r.d * (sale + va)
					if not vivo or va >= r.largo then
						r.rota = true
						Vfx.calla(r.chispa)
						if vivo then
							local q = p + V(0, radio, 0)
							chatarra(q, 3, 4, 0.8)
							Vfx.estrella(q, 6, C_CLARO, 0.16)
							Vfx.piso("FxSelloEngrane", p, 1.5, 4.5, 0.8, C_ROJO, { entra = 0.08, brillo = 2, alfa = { 0, 0.2, 1 } })
							Pixel.cubos(q, 7, Pixel.ORO, 22, 0.9, 0.7, { hacia = -r.d + V(0, 0.8, 0), abre = 0.9 })
							Pixel.destello(q, 3.5, Pixel.ORO, 0.2)
							sonar("choque", q, 0.8, 0.8)
							Dibujo.sacudir(0.3, q)
						end
						for _, x in r.p do
							x:Destroy()
						end
						continue
					end
					quedan = true
					-- brota del piso girando cada vez más rápido, y arranca
					local brota = Curva.pasa(tramo(t, -BROTAN, -0.15))
					local giro = if t < 0 then -((t + BROTAN) ^ 2) * 14 else -(BROTAN ^ 2) * 14 - va / radio
					local cf = CFrame.lookAt(p + V(0, radio * (2 * brota - 1), 0), p + V(0, radio * (2 * brota - 1), 0) + r.d) * CFrame.Angles(giro, 0, 0)
					for i, x in r.p do
						table.insert(partes, x)
						table.insert(cfs, cf * r.rel[i])
					end
					table.insert(partes, r.chispa)
					table.insert(cfs, Vfx.hacia(p + V(0, 0.5, 0), (-r.d + V(0, 0.7, 0)).Unit))
					r.rastro -= dt
					if r.rastro <= 0 then
						r.rastro = if t < 0 then 0.12 else 0.07
						Pixel.cubos(p + V(0, 0.3, 0), 1, Pixel.ORO, 10, 0.35, 0.4, { hacia = -r.d + V(0, 1, 0), abre = 0.5 })
					end
				end
				return quedan
			end)
			e.humo = 1.2
		end },
		{ t = 0.02, haz = function(j: Jefe)
			local p = enPiso(j, 0, 0, -5)
			Dibujo.sacudir(0.9, p)
			Pixel.polvo(p, 10, 3.5, 18, POLVO)
			sonar("golpazo", p, 0.8, 0.9)
			Marioneta.empujar(j, "antenas", 130)
		end },
		{ t = 0.3, haz = function(j: Jefe) resoplar(j, 5, 9) end },
	},
}

-- Vapor en abanico: toma aire (las chimeneas se apagan, la caldera se infla hacia atrás), y lo suelta por la boca barriendo
-- un poco de lado a lado. Termina jadeando, con la cabeza baja.
acciones.vapor = {
	sigue = 2.5, entra = 0.25, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		local sopla: number, jadea: number = g.d.sopla or 1.3, g.d.jadea or 1.2
		local soplando = tramo(t, 0, 0.1) * (1 - tramo(t, sopla - 0.1, sopla + 0.1))
		local cansado = tramo(t, sopla, sopla + 0.3) * (1 - tramo(t, sopla + jadea - 0.3, sopla + jadea + 0.2))
		C.sube = claves(t, { { -g.dur, 0 }, { -0.15, 0.7 }, { 0.08, -0.6, "cae" }, { sopla, -0.4 }, { sopla + 0.3, -0.9 }, { sopla + jadea, 0 } }) + cansado * sin(t * 6) * 0.2
		C.avanza = claves(t, { { -g.dur, 0 }, { -0.15, 1.2 }, { 0.08, -1.2, "cae" }, { sopla, -0.8 }, { sopla + jadea, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.3, 11 }, { -0.1, 12.5 }, { 0.08, -12, "cae" }, { 0.3, -9, "pasa" }, { sopla, -10 }, { sopla + 0.35, -15 }, { sopla + jadea, -2.5 } }) + cansado * sin(t * 6) * 1.6
		local ancho: number = g.d.angulo or 70
		C.torY = C.torY * (1 - soplando) + soplando * sin(t * 3.4) * ancho * 0.14
		C.cabX = claves(t, { { -g.dur, -2 }, { -0.15, 8 }, { 0.08, -5, "cae" }, { sopla, -4 }, { sopla + 0.35, -11 }, { sopla + jadea, -2 } })
		C.cabY = C.cabY * (1 - soplando) + soplando * sin(t * 3.4 + 0.5) * ancho * 0.13
		C.quijada = claves(t, { { -g.dur, 1.5 }, { -g.dur * 0.6, 9 }, { -0.12, 0, "acelera" }, { 0.06, 9, "frena" }, { sopla, 9 }, { sopla + jadea, 2 } }) - cansado * (sin(t * 6) + 1) * 2
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -0.15, V(-14, 0, 14) }, { 0.1, V(8, 0, 10), "cae" }, { sopla + jadea, V(-3, 0, 3) } })
		C.munon = claves(t, { { -g.dur, 0 }, { -0.15, -18 }, { 0.1, 10, "cae" }, { sopla + jadea, 0 } })
		C.garraB = claves(t, { { -g.dur, C.garraB }, { -0.15, V(-20, 0, -28) }, { 0.1, V(14, 0, -22), "cae" }, { sopla + jadea, C.garraB } })
		C.motor = claves(t, { { -g.dur, C.motor }, { -0.1, 0.2 }, { 0.1, 6 }, { sopla, 5 }, { sopla + 0.4, 0.5 }, { sopla + jadea, C.motor } })
		C.tiembla = soplando
		C.ruge = soplando * 0.5
		C.brillo = 1 - tramo(t, -g.dur, -0.3) * 0.3 + soplando * 0.3
		e.humo = 1.5 -- mientras toma aire las chimeneas no sueltan nada
		-- el chorro: cintas de viento por todo el abanico, nube grande, y calor en la boca
		if soplando > 0.5 and t >= (g.d.chorro or 0) then
			g.d.chorro = t + 0.15
			local n: number = (g.d.vez or 0) + 1
			g.d.vez = n
			local boca = lugar(j, "Cabeza", BOCA)
			local frente = (enPiso(j, 0, 3, -20) - boca).Unit
			for i = 1, 3 do
				local grados = (((n * 3 + i) * 37) % ancho) - ancho / 2
				local lejos = 19 + ((n + i) * 5) % 9
				local a = enPiso(j, sin(rad(grados)) * lejos, 1.6, -cos(rad(grados)) * lejos)
				Vfx.raya("FxCintaViento", boca, a, 7 + (i % 2) * 2, CREMA, 0.45, { w0 = 1.2, entra = 0.08, corre = 5, queda = 0.2, brillo = 1.3, suma = 0.45, color2 = C_BLANCO })
				if i == 1 then
					Vfx.motas("FxHumo", Vfx.hacia(boca, (a - boca).Unit), { n = 2, color = CREMA, color2 = C_BLANCO, tam = { 9, 15, 20 }, vida = { 0.6, 0.85 }, vel = { lejos * 1.3, lejos * 1.9 }, abre = 10, freno = 1, giro = { 0, 360 }, gira = { -40, 40 }, brillo = 1.1, suma = 0.2, alfa = { 0.35, 0.5, 1 } })
				end
			end
			Vfx.halo(boca + frente * 2, 5 + (n % 2) * 2, C_ROJO, 0.22, 1.6)
			Vfx.chispas(boca, frente, 3, 70, 24, C_CLARO, C_ROJO)
			if n % 2 == 1 then
				Vfx.aro(boca + frente * 4, frente, 5, C_AMBAR, 0.3, 1.5)
				local grados = ((n * 53) % ancho) - ancho / 2
				local lejos = 14 + (n * 7) % 11
				nube(enPiso(j, sin(rad(grados)) * lejos, 2.5, -cos(rad(grados)) * lejos), 2, 8, 0.9)
			end
		end
	end,
	marcas = {
		{ t = -0.95, haz = function(j: Jefe)
			local p = lugar(j, "Cabeza", BOCA)
			sonar("viento", p, 1.4, 0.7)
			Vfx.junta(p, 8, 8, VAHO, 0.9) -- toma aire
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = lugar(j, "Cabeza", BOCA)
			sonar("soplo", p, 0.5, 1)
			sonar("propulsor", p, 1.2, 0.6)
			Dibujo.sacudir(0.5, p)
			-- la boca se abre al rojo
			Vfx.estrella(p, 8, C_ROJO, 0.18)
			Vfx.halo(p, 9, C_AMBAR, 0.3, 1.8)
			g.d.chorro = 0
		end },
	},
}
table.insert(acciones.vapor.marcas :: { Marca }, { t = 0.05, haz = function(j: Jefe, g: Gesto)
	local sopla: number = g.d.sopla or 1.3
	Dibujo.espera(sopla, function()
		if j.gesto == g and j.modelo.Parent then
			resoplar(j, 4, 4)
			sonar("soplo", lugar(j, "Torso", CHIMENEAS[1]), 0.8, 0.5)
		end
	end)
end })

-- Rayo del ojo: el ojo corre a un extremo del riel, destella, y barre el piso de lado a lado. La cabeza lo acompaña tarde.
acciones.ojo = {
	sigue = 2.2, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		local dura: number, arco: number, sentido: number = g.d.dura or 1.4, g.d.arco or 100, g.d.sentido or 1
		local va = tramo(t, 0, dura)
		local grados = (va - 0.5) * arco * sentido -- hacia dónde va el rayo, desde su frente (positivo: derecha)
		C.ojo = claves(t, { { -g.dur, C.ojo }, { -g.dur * 0.55, -1.08 * sentido, "pasa" }, { 0, -1 * sentido } }) + va * 2 * sentido
		if t > dura then
			C.ojo = claves(t, { { dura, sentido }, { dura + 0.5, 0, "pasa" } })
		end
		local orilla, lleva = arco / 2 * sentido, Curva.suave(tramo(t, 0.05, dura))
		C.cabY = claves(t, { { -g.dur, C.cabY }, { -0.2, orilla * 0.56 }, { 0, orilla * 0.6 } }) * (1 - lleva) - orilla * 0.58 * lleva * (1 - tramo(t, dura, dura + 0.5))
		-- la cabeza gira sola sobre el cuello hasta donde está el blanco, aunque el cuerpo no haya acabado de voltear
		local blanco: Vector3? = g.d.dir
		if blanco then
			local fuera = math.clamp(math.deg(vuelta(yawDe(blanco) - e.yaw)), -125, 125)
			local pesa = Curva.suave(tramo(t, -g.dur, -g.dur * 0.35)) * (1 - Curva.suave(tramo(t, dura, dura + 0.5)))
			C.cabY += fuera * pesa
		end
		C.cabX = claves(t, { { -g.dur, -2 }, { -0.25, 5 }, { -0.05, 6 }, { 0.08, -9, "cae" }, { dura, -8 }, { dura + 0.5, -2 } })
		local tarde = Curva.suave(tramo(t, 0.15, dura + 0.1))
		C.torY = claves(t, { { -g.dur, C.torY }, { 0, orilla * 0.28 } }) * (1 - tarde) - orilla * 0.26 * tarde * (1 - tramo(t, dura + 0.1, dura + 0.7))
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.2, 4 }, { 0.1, -7, "cae" }, { dura, -6 }, { dura + 0.6, -2.5 } })
		C.sube = claves(t, { { -g.dur, 0 }, { -0.2, 0.3 }, { 0.1, -0.5, "cae" }, { dura, -0.4 }, { dura + 0.6, 0 } })
		C.quijada = claves(t, { { -g.dur, 1.5 }, { 0, 0 }, { 0.1, 5 }, { dura, 4 }, { dura + 0.4, 2 } })
		C.motor = claves(t, { { -g.dur, C.motor }, { 0, 6, "acelera" }, { dura, 4 }, { dura + 0.5, C.motor } })
		C.brillo = 1 + tramo(t, -0.4, 0) * 0.2
		C.brazo = claves(t, { { -g.dur, C.brazo }, { 0, V(-10, 0, 10) }, { dura, V(-8, 0, 8) }, { dura + 0.6, V(-3, 0, 3) } })
		-- el rayo: del ojo al piso, y una raya a ras de piso por donde quema; una columna lo corta
		if t >= 0 and t <= dura and #e.rayos == 2 then
			local centro = V(j.centro.Position.X, j.suelo.Position.Y, j.centro.Position.Z)
			local frente: Vector3 = g.d.dir or e.marco.LookVector
			local dir = CFrame.Angles(0, -rad(grados), 0):VectorToWorldSpace(V(frente.X, 0, frente.Z).Unit)
			local llega: number = g.d.r1 or 46
			local choque = workspace:Raycast(centro + V(0, 2.5, 0), dir * llega, mapaDe(e))
			if choque then
				llega = choque.Distance
			end
			local ojo = lugar(j, "Ojo", OJO)
			local fin = centro + dir * llega + V(0, 0.6, 0)
			e.rayos[1].poner(ojo, (fin - ojo).Unit, (fin - ojo).Magnitude)
			local r0: number = g.d.r0 or 7
			if llega > r0 + 1 then
				e.rayos[2].poner(centro + dir * r0 + V(0, 1.1, 0), dir, llega - r0)
				e.chispa -= e.dt
				if e.chispa <= -0.1 then -- por donde pasó el piso queda derretido un momento
					e.chispa = 0
					local de, a = centro + dir * r0 + V(0, 0.5, 0), centro + dir * llega + V(0, 0.5, 0)
					Vfx.raya("FxCintaLlama", de, a, 2.3, C_ROJO, 1.1, { entra = 0.02, queda = 0.2, veces = math.max(1, (llega - r0) / 9), brillo = 2, suma = 0.6, color2 = C_HONDO })
				end
			end
		end
	end,
	marcas = {
		{ t = -0.6, haz = function(j: Jefe)
			local p = lugar(j, "Ojo", OJO)
			sonar("zumbido", p, 0.8, 0.8)
			Pixel.juntar(function() return lugar(j, "Ojo", OJO) end, 5, 8, Pixel.BRASA, 0.5, 0.5)
		end },
		{ t = -0.12, haz = function(j: Jefe) Pixel.destello(lugar(j, "Ojo", OJO), 4, Pixel.BRASA, 0.25) end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			e.rayos = { Pixel.rayo(0.7, 1.4, Pixel.BRASA, 2.5), Pixel.rayo(1.6, 1.6, Pixel.BRASA) }
			sonar("trueno", lugar(j, "Ojo", OJO), 1.3, 0.8)
			sonar("zumbido", lugar(j, "Ojo", OJO), 0.5, 1)
			Dibujo.sacudir(0.4, lugar(j, "Ojo", OJO))
		end },
	},
}
table.insert(acciones.ojo.marcas :: { Marca }, { t = 0.01, haz = function(j: Jefe, g: Gesto)
	local e: Suyo = j.propio
	local misRayos = e.rayos
	Dibujo.espera((g.d.dura or 1.4) - 0.01, function()
		if e.rayos == misRayos then
			for _, r in misRayos do
				r.quitar()
			end
			e.rayos = {}
			if j.modelo.Parent then
				resoplar(j, 3, 6)
			end
		end
	end)
end })

-- Azote: a quien se le pega por su derecha. Alza el martillo de costado, hace una pausa, y lo deja caer barriendo.
acciones.azote = {
	sigue = 0.9, entra = 0.15, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		C.sube = claves(t, { { -g.dur, 0 }, { -0.2, 0.6 }, { -0.07, 0.7 }, { 0.04, -1.2, "cae" }, { 0.3, -0.5, "pasa" }, { 0.9, 0 } })
		C.peso = claves(t, { { -g.dur, 0 }, { -0.15, -0.9 }, { 0.04, 1.2, "cae" }, { 0.9, 0 } })
		C.torY = claves(t, { { -g.dur, C.torY }, { -0.2, 20 }, { -0.07, 23 }, { 0.04, -32, "cae" }, { 0.3, -24, "pasa" }, { 0.9, 0 } })
		C.torZ = claves(t, { { -g.dur, 0 }, { -0.15, -6 }, { 0.04, 9, "cae" }, { 0.35, 5, "pasa" }, { 0.9, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.15, 4 }, { 0.04, -8, "cae" }, { 0.9, -2.5 } })
		C.cabY = claves(t, { { -g.dur, C.cabY }, { -0.3, -25 }, { 0.5, -20 }, { 0.9, 0 } })
		C.ojo = claves(t, { { -g.dur, C.ojo }, { -0.45, 1, "pasa" }, { 0.6, 0.8 } })
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -0.25, V(40, 0, 78) }, { -0.07, V(46, 0, 86) }, { 0.04, V(22, -30, 22), "cae" }, { 0.3, V(18, -30, 26), "pasa" }, { 0.9, V(-3, 0, 3) } })
		C.codo = claves(t, { { -g.dur, C.codo }, { -0.25, 35 }, { 0.04, 6, "cae" }, { 0.9, 6 } })
		C.piston = claves(t, { { -g.dur, (j.propio :: Suyo).salio }, { -0.25, 0 }, { -0.03, 0 }, { 0.05, 3.2, "cae" }, { 0.35, 2.4, "pasa" }, { 0.9, 1 } })
		C.munon = claves(t, { { -g.dur, 0 }, { -0.2, 16 }, { 0.04, -20, "cae" }, { 0.6, 0, "pasa" } })
		C.motor = claves(t, { { -g.dur, C.motor }, { -0.05, 8, "acelera" }, { 0.1, 0.3 }, { 0.9, C.motor } })
		C.quijada = claves(t, { { -g.dur, 1.5 }, { -0.1, 0 }, { 0.05, 8 }, { 0.8, 2 } })
		C.tiembla = tramo(t, 0.05, 0.12) * (1 - tramo(t, 0.3, 0.8))
	end,
	marcas = {
		{ t = -0.7, haz = function(j: Jefe) sonar("resorte", lugar(j, "BrazoD", V(11.75, 14, 0)), 0.7, 0.8) end },
		{ t = 0.03, haz = function(j: Jefe)
			local q = lugar(j, "PunoD", CABEZA_MARTILLO)
			local p = V(q.X, j.suelo.Position.Y, q.Z)
			Pixel.impacto(p, 10, Pixel.ORO, Pixel.CHATARRA)
			sello(p, 7.5, 1.3)
			chatarra(p, 4, 6, 0.9)
			Pixel.polvo(p, 10, 3.5, 22, POLVO)
			Dibujo.sacudir(1.1, p)
			sonar("golpazo", p, 0.75, 1)
			Marioneta.empujar(j, "antenas", 150)
		end },
		{ t = 0.3, haz = function(j: Jefe) resoplar(j, 4, 8) end },
	},
}

-- El brazo de chatarra: giros que lo ponen en alto con la garra abierta, apuntando al frente, o clavado en el piso.
local G_ALTO_B, G_ALTO_A = V(158, 14, -24), V(26, 0, 0)

-- Imán: alza la garra abierta, y mientras jala le llega chatarra volando. El garrazo del final es otra acción.
acciones.iman = {
	sigue = 2.3, entra = 0.25, sale = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		local jala: number = g.d.jala or 2.2
		local jalando = tramo(t, 0, 0.15)
		C.sube = claves(t, { { -g.dur, 0 }, { -g.dur * 0.5, -0.7 }, { -0.1, 0.5, "pasa" }, { jala, 0.3 } }) + jalando * sin(t * 13) * 0.08
		C.avanza = claves(t, { { -g.dur, 0 }, { -0.1, 0.9 }, { jala, 1.2 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -g.dur * 0.5, -9 }, { -0.1, 8, "pasa" }, { jala, 10 } }) + jalando * sin(t * 17) * 0.7
		C.torY = claves(t, { { -g.dur, C.torY }, { -0.1, -16 } })
		C.torZ = claves(t, { { -g.dur, 0 }, { -0.1, 5 } }) + jalando * sin(t * 15) * 0.6
		C.cabX = claves(t, { { -g.dur, -2 }, { -0.1, 7 } })
		C.garraB = claves(t, { { -g.dur, C.garraB }, { -g.dur * 0.5, V(-30, 0, -34) }, { -0.12, G_ALTO_B + V(10, 0, 0), "pasa" }, { 0, G_ALTO_B } }) + V(sin(t * 19), 0, cos(t * 23)) * jalando * 1.5
		C.garraA = claves(t, { { -g.dur, C.garraA }, { -g.dur * 0.5, V(70, 0, 0) }, { -0.05, G_ALTO_A, "pasa" } })
		C.muneca = sin(t * 4) * 8 * jalando
		C.dedos = claves(t, { { -g.dur, 0 }, { -0.25, 4 }, { -0.05, 38, "rebota" } }) + jalando * sin(t * 21) * 3
		C.arcos = 0.6 + jalando * 1.6
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -0.1, V(-12, 0, 12) } })
		C.motor = claves(t, { { -g.dur, C.motor }, { 0, 8, "acelera" }, { jala, 9 } })
		C.quijada = claves(t, { { -g.dur, 1.5 }, { 0, 7 } }) + sin(t * 30) * jalando
		C.tiembla = jalando * 0.6
		C.ruge = jalando * 0.4
		-- la chatarra que le llega: cubos desde las orillas hacia la garra
		if t > 0 and t < jala - 0.1 then
			e.chispa -= e.dt
			if e.chispa <= -0.16 then
				e.chispa = 0
				local n = math.floor(t * 9)
				local a = rad((n * 97) % 360)
				local desde = j.suelo.Position + V(cos(a) * 50, 1.5, sin(a) * 50)
				local palma = lugar(j, "GarraPalma", PALMA)
				local giro = CFrame.Angles(n, n * 2, 0)
				Vfx.lanza(CHATARRAS[n % 4 + 1], CFrame.new(desde + V(0, 4, 0)) * giro, CFrame.new(palma) * giro * CFrame.Angles(3, 2, 1), 1.5 * j.k, 0.6, { estilo = Enum.EasingStyle.Quad, sentido = Enum.EasingDirection.In })
				arco(palma, palma + azar:NextUnitVector() * 10 * j.k, 2, 0.16)
				if n % 3 == 0 then -- el campo: aros que se cierran sobre la garra y en el piso
					local frente = (e.marco.LookVector + ARRIBA * 0.5).Unit
					Vfx.lamina("FxAro", CFrame.lookAt(palma, palma + frente) * CFrame.Angles(-math.pi / 2, 0, 0), 16, 3, 0.45, C_CELESTE, { brillo = 2.2 })
					Vfx.piso("FxAro", j.suelo.Position, 44, 9, 0.6, C_AMBAR, { brillo = 1.7, alfa = { 0.6, 0.3, 0.2 } })
					Vfx.piso("FxOndas", j.suelo.Position, 30, 7, 0.6, C_CELESTE, { brillo = 1.3, alfa = { 0.8, 0.5, 0.4 } })
				end
			end
		end
	end,
	marcas = {
		{ t = -1.1, haz = function(j: Jefe) sonar("resorte", lugar(j, "MunonI", HOMBRO_I), 0.6, 0.8) end },
		{ t = -0.05, haz = function(j: Jefe)
			local p = lugar(j, "GarraPalma", PALMA)
			Pixel.destello(p, 5, Pixel.ORO, 0.3)
			sonar("zumbido", p, 0.6, 1)
			sonar("magia", p, 0.7, 0.7)
			Pixel.juntar(function() return lugar(j, "GarraPalma", PALMA) end, 16, 14, Pixel.ORO, 0.7, 2)
		end },
	},
}

-- Garrazo: la garra en alto se cierra un instante y cae con todo el cuerpo. Se queda atorada en el piso: jala dos veces
-- para sacarla, jadea, y por fin la arranca.
acciones.garrazo = {
	sigue = 2.3, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local atorada: number = g.d.atorada or 1.8
		local jalon = math.max(math.exp(-math.abs(t - atorada * 0.45) * 9), math.exp(-math.abs(t - atorada * 0.78) * 9)) * tramo(t, 0.3, 0.4)
		C.sube = claves(t, { { -g.dur, C.sube }, { -0.25, 0.7 }, { -0.08, 0.8 }, { 0.04, -1.7, "cae" }, { 0.3, -1.3, "pasa" }, { atorada, -1.2 }, { atorada + 0.45, 0, "pasa" } }) + jalon * 0.4
		C.avanza = claves(t, { { -g.dur, C.avanza }, { -0.1, 1.3 }, { 0.04, -1.8, "cae" }, { atorada, -1.5 }, { atorada + 0.45, 0 } }) + jalon * 0.7
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.25, 10 }, { -0.08, 12 }, { 0.04, -25, "cae" }, { 0.3, -21, "pasa" }, { atorada, -20 }, { atorada + 0.45, -2.5, "pasa" } }) + jalon * 6
		C.torY = claves(t, { { -g.dur, C.torY }, { -0.1, 14 }, { 0.04, -34, "cae" }, { atorada, -30 }, { atorada + 0.45, 0 } })
		C.torZ = claves(t, { { -g.dur, C.torZ }, { 0.04, -6, "cae" }, { atorada, -5 }, { atorada + 0.45, 0 } })
		C.cabX = claves(t, { { -g.dur, C.cabX }, { -0.1, 8 }, { 0.06, -10, "cae" }, { atorada, -4 }, { atorada + 0.4, -2 } }) + jalon * 5
		C.cabY = claves(t, { { -g.dur, C.cabY }, { 0.04, 30 }, { atorada, 26 }, { atorada + 0.45, 0 } })
		C.ojo = claves(t, { { -g.dur, C.ojo }, { 0.05, -1 }, { atorada, -0.9 }, { atorada + 0.4, 0 } })
		C.garraB = claves(t, { { -g.dur, G_ALTO_B }, { -0.25, G_ALTO_B + V(16, 0, 0) }, { -0.07, G_ALTO_B + V(20, 0, 0) }, { 0.04, V(-2, 0, 20), "cae" }, { atorada, V(-4, 0, 20) }, { atorada + 0.4, V(40, 0, -10), "pasa" }, { atorada + 0.8, V(10, 0, -14) } })
			+ V(jalon * 5, 0, 0)
		C.garraA = claves(t, { { -g.dur, G_ALTO_A }, { -0.07, V(50, 0, 0) }, { 0.04, V(6, 0, 0), "cae" }, { atorada, V(8, 0, 0) }, { atorada + 0.8, V(24, 0, 0) } }) + V(jalon * 9, 0, 0)
		C.dedos = claves(t, { { -g.dur, 38 }, { -0.25, 38 }, { -0.07, 6, "acelera" }, { 0.04, 30, "cae" }, { atorada, 26 }, { atorada + 0.3, 8 } })
		C.muneca = claves(t, { { -g.dur, 0 }, { 0.04, -8 }, { atorada + 0.4, 0 } })
		C.arcos = claves(t, { { -g.dur, 2 }, { 0.05, 2.2 }, { 0.5, 0.15 }, { atorada, 0.15 }, { atorada + 0.4, 1 } })
		C.brazo = claves(t, { { -g.dur, V(-12, 0, 12) }, { 0.04, V(-26, 0, 16), "cae" }, { atorada, V(-18, 0, 12) }, { atorada + 0.6, V(-3, 0, 3) } })
		C.motor = claves(t, { { -g.dur, 9 }, { 0.05, 0 }, { atorada, 0.5 }, { atorada + 0.4, 5 } }) + jalon * 6
		C.quijada = claves(t, { { -g.dur, 7 }, { -0.05, 0 }, { 0.06, 9 }, { atorada, 6 }, { atorada + 0.5, 4 } })
		C.tiembla = tramo(t, 0.04, 0.1) * (1 - tramo(t, 0.3, 0.8)) + jalon * 0.6
	end,
	marcas = {
		{ t = 0.04, haz = function(j: Jefe)
			local q = lugar(j, "GarraPalma", PALMA)
			local p = V(q.X, j.suelo.Position.Y, q.Z)
			Pixel.impacto(p, 12, Pixel.ORO, Pixel.CHATARRA)
			sello(p, 8.5, 1.5)
			chatarra(p, 5, 7, 1)
			chisporrotea(q, 5, 3)
			Pixel.polvo(p, 12, 4, 22, POLVO)
			Dibujo.sacudir(1.4, p)
			sonar("golpazo", p, 0.65, 1)
			sonar("trueno", p, 1.2, 0.6)
			Marioneta.empujar(j, "antenas", 170)
		end },
		{ t = 0.4, haz = function(j: Jefe)
			resoplar(j, 6, 10)
			sonar("soplo", lugar(j, "Torso", CHIMENEAS[1]), 0.6, 0.8)
		end },
	},
}
for _, cuando in { 0.45, 0.78 } do -- los dos jalones para desatorarla
	table.insert(acciones.garrazo.marcas :: { Marca }, { t = 0.41 + cuando * 0.01, haz = function(j: Jefe, g: Gesto)
		Dibujo.espera((g.d.atorada or 1.8) * cuando - 0.42, function()
			if j.gesto == g and j.modelo.Parent then
				local q = lugar(j, "GarraPalma", PALMA)
				sonar("raspar", q, 0.7, 0.7)
				chispas(V(q.X, j.suelo.Position.Y + 0.5, q.Z), 5, 12)
				chisporrotea(q, 5, 3)
				Dibujo.sacudir(0.25, q)
			end
		end)
	end })
end

-- Descarga: apunta el cañón de la palma (el brazo tieso al frente, los dedos abiertos), se juntan los rayos, y dispara. El
-- culatazo le avienta el brazo hacia arriba.
acciones.descarga = {
	sigue = 0.9, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		C.sube = claves(t, { { -g.dur, 0 }, { -0.3, -0.6 }, { 0.05, -0.2, "cae" }, { 0.9, 0 } })
		C.avanza = claves(t, { { -g.dur, 0 }, { -0.3, -0.8 }, { 0.05, 1.4, "cae" }, { 0.4, 0.6, "pasa" }, { 0.9, 0 } })
		C.torY = claves(t, { { -g.dur, if g.d.otra then -22 else C.torY }, { -g.dur * 0.5, -30 }, { 0, -32 }, { 0.06, -22, "cae" }, { 0.9, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -0.3, -7 }, { 0.06, 8, "cae" }, { 0.4, 2, "pasa" }, { 0.9, -2.5 } })
		C.cabY = claves(t, { { -g.dur, C.cabY }, { -g.dur * 0.6, 28 }, { 0.5, 26 }, { 0.9, 0 } })
		C.ojo = claves(t, { { -g.dur, C.ojo }, { -g.dur * 0.7, -0.6, "pasa" }, { 0.5, -0.5 } })
		local otra = g.d.otra -- ya trae el brazo en alto: sólo se acomoda
		C.garraB = claves(t, { { -g.dur, if otra then V(98, 8, -4) else C.garraB }, { -g.dur * 0.75, if otra then V(94, 8, -10) else V(40, 0, -40) }, { -g.dur * 0.4, V(86, 8, -2), "pasa" }, { 0, V(84, 8, -2) }, { 0.07, V(118, 8, -6), "cae" }, { 0.4, V(96, 8, -4), "pasa" }, { 0.9, C.garraB } })
			+ V(sin(t * 31), 0, cos(t * 37)) * tramo(t, -0.6, -0.05) * (1 - tramo(t, -0.05, 0)) * 1.2
		C.garraA = claves(t, { { -g.dur, C.garraA }, { -g.dur * 0.4, V(4, 0, 0) }, { 0, V(2, 0, 0) }, { 0.07, V(20, 0, 0), "cae" }, { 0.9, C.garraA } })
		C.muneca = 0
		C.dedos = claves(t, { { -g.dur, C.dedos }, { -g.dur * 0.4, 20 }, { -0.1, 40 }, { 0.05, 46 }, { 0.5, 14 } })
		C.arcos = claves(t, { { -g.dur, 0.6 }, { -0.1, 2.4 }, { 0.1, 2.4 }, { 0.5, 0.2 }, { 0.9, 0.6 } })
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -0.3, V(-22, 0, 10) }, { 0.9, V(-3, 0, 3) } })
		C.motor = claves(t, { { -g.dur, C.motor }, { -0.03, 10, "acelera" }, { 0.1, 1 }, { 0.9, C.motor } })
		C.quijada = claves(t, { { -g.dur, 3 }, { -0.1, 0 }, { 0.06, 9 }, { 0.8, 4 } })
		C.ruge = tramo(t, -0.3, 0) * (1 - tramo(t, 0.1, 0.5))
		C.tiembla = tramo(t, -0.6, 0) * (1 - tramo(t, 0.2, 0.6)) * 0.7
		if t >= 0 and t < 0.32 and #e.rayos == 1 then
			local palma = lugar(j, "GarraPalma", PALMA)
			local dir: Vector3 = g.d.dir or e.marco.LookVector
			local desde: Vector3 = g.d.desde or j.suelo.Position
			local fin = V(desde.X, j.suelo.Position.Y + 2.5, desde.Z) + dir * (g.d.largo or 55)
			e.rayos[1].poner(palma, (fin - palma).Unit, (fin - palma).Magnitude)
		end
	end,
	marcas = {
		{ t = -0.8, haz = function(j: Jefe)
			sonar("zumbido", lugar(j, "GarraPalma", PALMA), 1, 0.9)
			Pixel.juntar(function() return lugar(j, "GarraPalma", PALMA) end, 7, 12, Pixel.ORO, 0.6, 0.75)
		end },
		{ t = -0.78, haz = function(j: Jefe, g: Gesto)
			for i = 0, 6 do -- carga: arcos entre los dedos, cada vez más largos
				Dibujo.espera(i * 0.11, function()
					if j.gesto == g and j.modelo.Parent then
						local p = lugar(j, "GarraPalma", PALMA)
						arco(p, p + azar:NextUnitVector() * (3 + i * 0.6) * j.k, 1.1, 0.12)
						arco(p, p + azar:NextUnitVector() * (3 + i * 0.6) * j.k, 0.9, 0.12)
					end
				end)
			end
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			local p = lugar(j, "GarraPalma", PALMA)
			e.rayos = { Pixel.rayo(3, 4.2, Pixel.ORO) }
			Pixel.destello(p, 7, Pixel.ORO, 0.3)
			sonar("trueno", p, 0.9, 1)
			Dibujo.sacudir(1.2, p)
			local dir: Vector3 = g.d.dir or e.marco.LookVector
			local desde: Vector3 = g.d.desde or j.suelo.Position
			local fin = V(desde.X, j.suelo.Position.Y + 2, desde.Z) + dir * (g.d.largo or 55)
			Pixel.cubos(fin, 10, Pixel.ORO, 24, 0.8, 0.7, { hacia = -dir + V(0, 0.6, 0), abre = 1 })
			-- el disparo: rayos celestes quebrados al salir, fogonazo en la boca del cañón y el piso quemado por donde pasó
			local largo = (fin - p).Magnitude
			for n = 1, 3 do -- rayos quebrados que acompañan el primer tramo del haz, lejos de quien juega
				local q = p + (fin - p).Unit * math.min(largo * 0.3, 14) + azar:NextUnitVector() * 3
				arco(p, q, 2.4 - n * 0.4, 0.2)
			end
			Vfx.estrella(p, 6, C_CELESTE, 0.12)
			Vfx.aro(p + dir * 2, dir, 3.4, C_CELESTE, 0.22, 1.2)
			local piso = V(desde.X, j.suelo.Position.Y + 0.5, desde.Z)
			alRojo(piso + dir * 8, piso + dir * (g.d.largo or 55), 3.2, 0.05, 1.4)
			chisporrotea(fin, 4, 3)
			chatarra(fin - V(0, 1.5, 0), 3, 4, 0.8)
			Marioneta.empujar(j, "antenas", 150)
			local mios = e.rayos
			Dibujo.espera(0.32, function()
				if e.rayos == mios then
					for _, r in mios do
						r.quitar()
					end
					e.rayos = {}
				end
			end)
		end },
		{ t = 0.35, haz = function(j: Jefe) resoplar(j, 5, 9) end },
	},
}

-- Cambio de fase: se frena todo con un chirrido; el engrane del pecho da una vuelta como cerradura; las rejas se abren de
-- golpe y el horno ruge; el ojo parpadea y queda rojo; la chatarra de los montones vuela al muñón y arma el brazo; ruge.
local function volando(j: Jefe, t: number): { [string]: CFrame }
	local e: Suyo = j.propio
	local vuelan: { [string]: CFrame } = {}
	for i, x in LLEGAN do
		local n: string, llega: number = x[1], x[2]
		local junta = e.junta[n]
		if t >= llega or not junta then
			continue
		elseif t < llega - VUELO then
			vuelan[n] = LEJOS
			continue
		end
		-- dónde va a quedar: colgando de su padre, que ya llegó
		local f = (t - (llega - VUELO)) / VUELO
		local meta = (j.marcos[junta.padre] or j.suelo) * junta.ida
		local desde = e.montones[(i - 1) % math.max(#e.montones, 1) + 1] or (j.suelo.Position + V(-40, 2, 0))
		local p = desde:Lerp(meta.Position, Curva.acelera(f) * 0.35 + f * 0.65) + V(0, sin(f * math.pi) * 15, 0)
		vuelan[n] = CFrame.new(p) * meta.Rotation * CFrame.Angles((1 - f) * (7 + i), (1 - f) * 5, 0)
	end
	-- los rayos y la lumbre esperan a la pieza de la que cuelgan
	for n, cuando in ESPERAN do
		if t < cuando then
			vuelan[n] = LEJOS
		end
	end
	return vuelan
end
local function llegada(i: number): Marca
	local n: string, cuando: number = LLEGAN[i][1], LLEGAN[i][2]
	return { t = cuando, haz = function(j: Jefe)
		local e: Suyo = j.propio
		local junta = e.junta[n]
		if not junta then
			return
		end
		local p = ((j.marcos[junta.padre] or j.suelo) * junta.ida).Position
		if i <= 8 then
			sonar("choque", p, 0.6 + i * 0.07, 0.8)
			Pixel.destello(p, 2.6, Pixel.ORO, 0.16)
			Dibujo.sacudir(0.25, p)
			-- la soldadura: un arco desde el hombro y chispas blancas
			arco(lugar(j, "MunonI", HOMBRO_I), p, 2.2, 0.2)
			Vfx.estrella(p, 6.5, C_CELESTE, 0.14)
			Vfx.chispas(p, ARRIBA, 5, 34, 180, C_BLANCO, C_CELESTE)
		end
		chispas(p, 3, 12)
		Marioneta.empujar(j, "golpeado", V(0, 0, 0.012))
		Marioneta.empujar(j, "antenas", 50)
	end }
end
acciones.fase = {
	sigue = 0.5, entra = 0.12, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		despertar(j)
		local e: Suyo = j.propio
		local tieso = tramo(t, -g.dur, -g.dur + 0.15)
		local rugido = tramo(t, -0.04, 0.06) * (1 - tramo(t, 0.25, 0.5))
		-- se frena y se va quedando quieto; con cada pieza que llega el cuerpo se ladea hacia el brazo nuevo
		local cargado = tramo(t, -1.5, -0.2)
		C.sube = claves(t, { { -g.dur, C.sube }, { -g.dur + 0.3, -0.5 }, { -1.6, -0.6 }, { -0.25, -1.0 }, { -0.08, -1.2 }, { 0.05, 0.7, "pasa" }, { 0.5, 0 } })
		C.torX = claves(t, { { -g.dur, C.torX }, { -g.dur + 0.3, -9 }, { -1.9, -10 }, { -1.7, 3, "pasa" }, { -0.3, -4 }, { -0.1, -12 }, { 0.06, 11, "pasa" }, { 0.5, -6 } })
		C.torZ = claves(t, { { -1.6, 0 }, { -0.3, 7 }, { 0.05, 0, "pasa" } })
		C.torY = C.torY * (1 - tieso) + cargado * 6 * (1 - tramo(t, -0.1, 0.1))
		C.cabX = claves(t, { { -g.dur, C.cabX }, { -g.dur + 0.3, -9 }, { -1.8, -8 }, { -1.5, 4, "pasa" }, { -0.1, -8 }, { 0.06, 12, "pasa" }, { 0.5, -2 } })
		C.cabY = claves(t, { { -g.dur, C.cabY }, { -1.7, 0 }, { -1.3, 24, "pasa" }, { -0.2, 20 }, { 0.05, 0 } })
		C.ojo = claves(t, { { -g.dur, C.ojo }, { -1.7, 0 }, { -1.3, -1, "pasa" }, { -0.2, -0.9 }, { 0, 0 } })
		C.cerradura = Curva.pasa(tramo(t, -2.2, -1.8)) * 360
		C.puertas = claves(t, { { -1.82, 0 }, { -1.68, 1, "rebota" } })
		C.motor = claves(t, { { -g.dur, C.motor }, { -g.dur + 0.35, 0, "frena" }, { -1.8, 0 }, { -1.5, 1.5 }, { 0, 6, "acelera" }, { 0.5, 3 } })
		C.latido = claves(t, { { -g.dur, 1 }, { -g.dur + 0.4, 0 }, { -1.8, 0 }, { -1.7, 1 } })
		C.brillo = claves(t, { { -g.dur, 1 }, { -g.dur + 0.4, 0.3 }, { -1.82, 0.25 }, { -1.7, 1.3, "frena" }, { 0, 1 } })
		C.ruge = claves(t, { { -1.8, 0 }, { -1.68, 1, "frena" }, { -1.2, 0.3 }, { -0.05, 0.2 }, { 0.05, 1 }, { 0.5, 0 } })
		-- el ojo parpadea entre ámbar y rojo antes de quedarse rojo
		C.sinOjoRojo = t < -1.5 or (t < -1.2 and sin(t * 45) > 0)
		C.quijada = claves(t, { { -g.dur, 0 }, { -0.1, 0 }, { 0.05, 9, "frena" }, { 0.5, 5 } })
		C.munon = claves(t, { { -1.6, 0 }, { -1.5, -22, "frena" }, { -0.3, -6 }, { 0, 0 } }) + sin(t * 28) * 4 * cargado * (1 - tramo(t, -0.3, 0))
		C.brazo = claves(t, { { -g.dur, C.brazo }, { -1.6, V(0, 0, 4) }, { -0.2, V(-14, 0, 14) }, { 0.05, V(24, 0, 24), "pasa" }, { 0.5, V(-3, 0, 3) } })
		C.garraB = claves(t, { { -1.3, V(6, 0, -70) }, { -0.3, V(14, 0, -50) }, { -0.08, V(-20, 0, -30) }, { 0.06, V(96, 0, -52), "pasa" }, { 0.5, V(60, 0, -30) } })
		C.garraA = claves(t, { { -1, V(4, 0, 0) }, { -0.1, V(50, 0, 0) }, { 0.06, V(64, 0, 0), "pasa" }, { 0.5, V(40, 0, 0) } })
		C.dedos = claves(t, { { -0.5, 0 }, { -0.1, 4 }, { 0.05, 40, "rebota" } })
		C.arcos = 0.8 + cargado * 1.4
		C.tiembla = tramo(t, -1.8, -1.7) * (1 - tramo(t, -1.6, -1.2)) + rugido
		local vuelan = if j.fase == 2 then volando(j, t) else {}
		if g.d.cayo then
			vuelan.PlacaSuelta = LEJOS
		end
		e.vuelan = vuelan
		e.humo = 1
	end,
	marcas = {
		{ t = -2.8, haz = function(j: Jefe)
			local p = lugar(j, "Torso", HORNO)
			sonar("raspar", p, 0.5, 1)
			sonar("acero", p, 0.5, 0.8)
			Dibujo.sacudir(0.4, p)
		end },
		{ t = -2.4, haz = function(j: Jefe, g: Gesto)
			-- se le cae la placa que colgaba
			g.d.cayo = true
			Pixel.trozos(Marioneta.sueltos(j, { "PlacaSuelta" }, 5), 2.2, function(q)
				Pixel.polvo(q, 2, 2, 6, POLVO)
				sonar("choque", q, 0.9, 0.5)
			end)
		end },
		{ t = -2.2, haz = function(j: Jefe) sonar("resorte", lugar(j, "Torso", HORNO), 0.5, 0.9) end },
		{ t = -1.8, haz = function(j: Jefe)
			local p = lugar(j, "Torso", HORNO)
			sonar("choque", p, 0.5, 1)
			sonar("rugido", p, 0.6, 0.8)
			Pixel.destello(p, 7, Pixel.BRASA, 0.35)
			Pixel.cubos(p, 10, Pixel.BRASA, 22, 0.7, 0.8, { hacia = lugar(j, "Torso", HORNO + V(0, 0, -4)) - p + V(0, 0.5, 0), abre = 0.9 })
			Dibujo.sacudir(0.9, p)
		end },
		{ t = -1.75, haz = function(j: Jefe)
			-- la chatarra de la sala se levanta: desde aquí ya trae sus piezas nuevas (escondidas hasta que llegan)
			local e: Suyo = j.propio
			if j.fase ~= 2 then
				Marioneta.fase(j, 2)
			end
			sonar("magia", j.suelo.Position, 0.6, 0.9)
			for _, p in e.montones do
				Pixel.polvo(p, 5, 4, 14, POLVO)
				Pixel.cubos(p + V(0, 2, 0), 3, Pixel.CHATARRA, 30, 1.3, 0.9, { hacia = (lugar(j, "MunonI", HOMBRO_I) - p).Unit + V(0, 0.7, 0), abre = 0.3, material = Enum.Material.Slate })
			end
			-- su engrane arde en el piso mientras se arma
			Vfx.piso("FxSelloEngrane", j.suelo.Position, 6, 17, 1.75, C_AMBAR, { entra = 0.5, gira = 2.6, brillo = 1.6, alfa = { 0.3, 0.2, 0.2, 0.3, 1 } })
		end },
		{ t = -1.5, haz = function(j: Jefe)
			Cine.oscurecer(lugar(j, "Torso", HORNO), C_OSCURECE, 2.2)
			Pixel.destello(lugar(j, "Ojo", OJO), 3, Pixel.PELIGRO, 0.3)
			sonar("zumbido", lugar(j, "Ojo", OJO), 0.5, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = lugar(j, "Cabeza", BOCA)
			local piso = j.suelo.Position
			sonar("rugido", p, 0.55, 1)
			sonar("trueno", p, 0.8, 0.7)
			Dibujo.sacudir(1.6, p)
			Pixel.onda(piso, 4, 22, 60, Pixel.ARENA)
			for i = 1, 16 do -- el anillo de vapor
				local a = i / 16 * math.pi * 2
				vaho(j, piso + V(cos(a) * 6, 2.5, sin(a) * 6), V(cos(a) * 46, 3, sin(a) * 46), 1.6, 4.6, 0.8, 3)
			end
			resoplar(j, 6, 14)
			-- encajó la última pieza: golpe de vapor a los lados, su engrane grande, rayos del brazo nuevo al piso y luz en el pecho
			local pecho, hombro = lugar(j, "Torso", HORNO), lugar(j, "MunonI", HOMBRO_I)
			Cine.impacto(pecho, C_CLARO)
			Vfx.piso("FxSelloEngrane", piso, 8, 20, 1.5, C_AMBAR, { entra = 0.2, gira = -3, brillo = 2.1, alfa = { 0, 0.1, 0.5, 1 } })
			Vfx.pilar(V(pecho.X, piso.Y, pecho.Z), 2.2, 60, C_AMBAR, C_CLARO, 0.7)
			Vfx.fogonazo(pecho, 9, C_AMBAR, 0.3)
			local lado = j.suelo.RightVector
			for _, c in CHIMENEAS do
				local q = lugar(j, "Torso", c)
				for _, sgn in { -1, 1 } do
					Vfx.raya("FxCintaViento", q, q + (lado * sgn + V(0, 0.25, 0)) * 26, 7, CREMA, 0.5, { w0 = 1.2, entra = 0.1, corre = 5, queda = 0.25, brillo = 1.3, suma = 0.45, color2 = C_BLANCO })
				end
			end
			nube(pecho + lado * 13 + V(0, 4, 0), 3, 6, 1.2)
			nube(pecho - lado * 13 + V(0, 4, 0), 3, 6, 1.2)
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				local cae = V(hombro.X + cos(a) * 13, piso.Y + 0.5, hombro.Z + sin(a) * 13)
				Dibujo.espera(i * 0.05, function()
					arco(hombro, cae, 3.6, 0.32)
					Vfx.chispas(cae, ARRIBA, 4, 30, 60, C_BLANCO, C_CELESTE)
				end)
			end
			Marioneta.empujar(j, "antenas", 200)
			Marioneta.empujar(j, "arbol", 80)
		end },
	},
}
for i in LLEGAN do
	table.insert(acciones.fase.marcas :: { Marca }, llegada(i))
end
table.sort(acciones.fase.marcas :: { Marca }, function(a: Marca, b: Marca)
	return a.t < b.t
end)

-- Muerte: los rayos se apagan, el brazo de chatarra se le cae pieza por pieza, los engranes se paran uno por uno, el ojo
-- vuelve a ámbar, te busca, se desliza hasta el extremo y se apaga; se vence, suelta el martillo, y el corazón late dos veces más.
local RESTO = 1.5 -- lo que sigue después de lo que le da Marioneta.morir
acciones.muerte = {
	sigue = RESTO + 0.3, entra = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur -- desde que empezó
		local fin = g.dur + RESTO
		C.arcos = 1 - tramo(T, 0, 0.3)
		C.encendido = claves(T, { { 0.8, 4 }, { 0.95, 3, "frena" }, { 1.25, 3 }, { 1.4, 2, "frena" }, { 1.7, 2 }, { 1.85, 1, "frena" }, { 2.15, 1 }, { 2.3, 0, "frena" } })
		C.motor = claves(T, { { 0, C.motor }, { 0.8, 1.2 }, { 2.3, 0.6 } })
		C.puertas = C.puertas * (1 - Curva.suave(tramo(T, 1.2, 2.2)))
		C.sinOjoRojo = T > 0.7
		-- el ojo te busca y luego se desliza solo hasta el extremo
		local a = if j.vista then rumboA(j, j.vista) else 0
		C.ojo = claves(T, { { 0, C.ojo }, { 0.7, C.ojo }, { 1.1, -0.4 * (if a > 0 then 1 else -1), "suave" }, { 1.9, math.clamp(a / 28, -1, 1), "pasa" }, { 2.5, math.clamp(a / 28, -1, 1) }, { 3.4, -1, "acelera" } })
		C.cabY = claves(T, { { 0, C.cabY }, { 1.9, math.clamp(-a * 0.5, -22, 22) }, { 2.6, math.clamp(-a * 0.5, -22, 22) }, { 3.5, 7 } })
		-- el cuerpo aguanta, tiembla, y se vence por partes: cadera, torso, cabeza, brazo
		local tiembla = tramo(T, 0.2, 0.8) * (1 - tramo(T, 2.4, 3)) * sin(T * 31)
		C.sube = claves(T, { { 0, C.sube }, { 0.5, -0.3 }, { 2.5, -0.5 }, { 3.0, -1.3, "cae" }, { 3.3, -1.0, "pasa" }, { fin, -1.1 } })
		C.torX = claves(T, { { 0, C.torX }, { 0.4, 5, "pasa" }, { 2.4, -3 }, { 2.6, -1 }, { 3.05, -15, "cae" }, { 3.4, -12, "pasa" }, { fin, -13 } }) + tiembla * 0.6
		C.torZ = claves(T, { { 0, 0 }, { 0.6, 4 }, { 2.4, 1 }, { 3.1, 3 } }) + tiembla * 0.4
		C.torY = C.torY * (1 - tramo(T, 0, 1))
		C.cabX = claves(T, { { 0, C.cabX }, { 0.4, 6, "pasa" }, { 2.6, -2 }, { 3.2, -16, "cae" }, { 3.55, -13, "pasa" }, { fin, -14 } })
		C.quijada = claves(T, { { 0, 6 }, { 2.4, 3 }, { 3.2, 9, "cae" } })
		C.brazo = claves(T, { { 0, C.brazo }, { 2.6, V(-4, 0, 4) }, { 3.2, V(8, 0, 6), "cae" }, { fin, V(6, 0, 5) } })
		C.codo = claves(T, { { 0, C.codo }, { 3.2, 2 } })
		C.munon = claves(T, { { 0, 0 }, { 0.3, 18 }, { 2.5, -10 } }) + tiembla * 3
		C.tiembla = tramo(T, 0.2, 0.6) * (1 - tramo(T, 1.5, 2.4)) * 0.5
		C.garraB = claves(T, { { 0, C.garraB }, { 0.35, V(50, 0, -40), "pasa" }, { 1.4, V(0, 0, -8) } })
		C.garraA = claves(T, { { 0, C.garraA }, { 0.35, V(60, 0, 0) }, { 1.4, V(6, 0, 0) } })
		C.dedos = claves(T, { { 0, C.dedos }, { 0.3, 40 }, { 1, 0 } })
		-- se apaga: primero las luces, al final dos latidos y ya
		local l1, l2 = math.exp(-math.max(T - 3.5, 0) * 6) * tramo(T, 3.48, 3.52), math.exp(-math.max(T - 3.95, 0) * 6) * tramo(T, 3.93, 3.97)
		C.latido = claves(T, { { 0, 1 }, { 2.6, 0.5 }, { 3.2, 0 } })
		C.brillo = math.max(claves(T, { { 0, 1 }, { 0.4, 1.2 }, { 2.4, 0.7 }, { 3.4, 0.06, "acelera" } }), l1 * 0.75, l2 * 0.5)
		if C.puno == nil and T > 3.05 then
			-- suelta el martillo: se queda recargado en el piso, ladeado
			local mano = lugar(j, "PistonD", LOMO)
			local f = Curva.cae(tramo(T, 3.05, 3.3))
			local piso = j.suelo.Position.Y
			C.puno = colgando(V(mano.X, mano.Y + (piso + 3.6 * j.k - mano.Y) * f, mano.Z) + e.marco:VectorToWorldSpace(V(0.8, 0, -1.2) * f), V(0.25 * f, -1, -0.5 * f), e.marco.LookVector)
			C.floja = 0.3
		end
		e.humo = if T < 2.4 then math.min(e.humo, 0.5) else 9
	end,
	marcas = {
		{ t = -2.69, haz = function(j: Jefe)
			local p = lugar(j, "Torso", HORNO)
			sonar("acero", p, 0.5, 1)
			sonar("trueno", p, 1.4, 0.5)
			Dibujo.sacudir(0.8, p)
		end },
	},
}
-- lo que se le cae y lo que se para: una cosa a la vez, cada una con su ruido
local function alMorir(cuando: number, haz: (Jefe, Gesto) -> ())
	table.insert(acciones.muerte.marcas :: { Marca }, { t = cuando - 2.7, haz = haz })
end
for i, n in SE_CAEN do
	alMorir(0.12 + i * 0.085, function(j: Jefe)
		local e: Suyo = j.propio
		if j.fase == 2 and not e.ocultas[n] then
			e.ocultas[n] = true
			Pixel.trozos(Marioneta.sueltos(j, { n }, 5), 3.6, function(q, tam)
				Pixel.polvo(q, 1, tam * 0.7, 5, POLVO)
				if i % 3 == 0 then
					sonar("choque", q, 0.7 + i * 0.03, 0.5)
				end
			end)
		end
	end)
end
for i, x in { { "Torso", V(3.5, 12, -8.5) }, { "Torso", V(-2.75, 11.5, 7.5) }, { "BrazoD", V(15.6, 16.75, 0) }, { "MunonI", V(-10, 16.75, 0) } } :: { { any } } do
	alMorir(2.3 - (i - 1) * 0.45, function(j: Jefe)
		clonc(j, x[1], x[2], 0.5 + i * 0.06)
		-- cada engrane que se para suelta su último vapor y un chispazo
		local p = lugar(j, x[1], x[2])
		nube(p, 2, 3, 1.3)
		chisporrotea(p, 9 * j.k, 3)
		Vfx.fogonazo(p, 9 * j.k, C_AMBAR, 0.3)
		Vfx.estrella(p, 9 * j.k, C_CLARO, 0.2)
		Vfx.chispas(p, ARRIBA, 8, 34, 120, C_CLARO, C_AMBAR)
		Marioneta.empujar(j, "antenas", 40)
	end)
end
-- Se sobrecarga: haces de luz por las juntas, rayos al piso y a las paredes, y su engrane girando cada vez más rápido.
table.insert(acciones.muerte.marcas :: { Marca }, { t = -2.45, haz = function(j: Jefe, g: Gesto)
	local piso = j.suelo.Position
	Cine.oscurecer(lugar(j, "Torso", HORNO), C_OSCURECE, 3)
	Vfx.piso("FxSelloEngrane", piso, 16, 16, 1.2, C_AMBAR, { entra = 0.3, gira = 1.5, brillo = 1.6, alfa = { 0.3, 0.2, 0.6 } })
	Dibujo.espera(1.1, function()
		if j.gesto == g and j.modelo.Parent then
			Vfx.piso("FxSelloEngrane", piso, 16, 17, 1.35, C_CLARO, { entra = 0.1, gira = 7, brillo = 2, alfa = { 0.6, 0.2, 0.1, 1 } })
		end
	end)
	local t, toca, n = 0, 0, 0
	Pixel.animar(function(dt)
		t += dt
		if t >= 2.4 or j.gesto ~= g or not j.modelo.Parent then
			return false
		end
		toca -= dt
		if toca <= 0 then
			toca = 0.19
			n += 1
			local pecho = lugar(j, "Torso", HORNO)
			local hacia = if j.vista then (V(j.vista.X, pecho.Y, j.vista.Z) - pecho).Unit else j.suelo.LookVector
			local giro = rad(((n * 67) % 150) - 75)
			local sale = (CFrame.Angles(0, giro, 0) * hacia + V(0, ((n * 29) % 17) / 12 + 0.15, 0)).Unit
			Vfx.raya("FxCintaHaz", pecho, pecho + sale * (17 + (n * 7) % 9), 2.2, C_AMBAR, 0.45, { entra = 0.08, queda = 0.3, corre = 3, brillo = 1.7, suma = 0.85, w0 = 0.4, color2 = C_CLARO })
			Vfx.chispas(pecho + sale * 4, sale, 4, 34, 30, C_CLARO, C_ROJO)
			Vfx.halo(pecho, 6 + (n % 3) * 2, C_CLARO, 0.16, 1.6)
			if n % 2 == 0 then
				local d = CFrame.Angles(0, giro * 2.3 + n, 0) * hacia
				local cae = if n % 4 == 0 then V(pecho.X, piso.Y + 0.5, pecho.Z) + d * 16 else pecho + d * 24 + V(0, 8, 0)
				arco(pecho, cae, 3, 0.26)
				Vfx.chispas(cae, ARRIBA, 3, 26, 80, C_BLANCO, C_CELESTE)
			end
		end
		return true
	end)
end })
-- Revienta: lo último que tenía dentro sale de golpe, y con ello sus engranes.
table.insert(acciones.muerte.marcas :: { Marca }, { t = -0.02, haz = function(j: Jefe)
	local pecho, piso = lugar(j, "Torso", HORNO), j.suelo.Position
	Cine.impacto(pecho, C_CLARO)
	Vfx.pilar(V(pecho.X, piso.Y, pecho.Z), 3, 64, C_AMBAR, C_CLARO, 0.7)
	Vfx.fogonazo(pecho, 12, C_AMBAR, 0.3)
	Pixel.onda(piso, 4, 26, 60, Pixel.ORO)
	Vfx.piso("FxSelloEngrane", piso, 6, 24, 0.9, C_CLARO, { entra = 0.15, gira = -4, brillo = 2, alfa = { 0, 0.3, 1 } })
	Vfx.vuelan({ "Chatarra1" }, pecho, 7, 6, 2.8, 1.6, { hacia = j.suelo.LookVector * 0.4 })
	chatarra(pecho, 8, 8, 1.2)
	chisporrotea(pecho, 12, 5)
	sonar("explosion", pecho, 0.7, 1.3)
	sonar("trueno", pecho, 0.9, 0.8)
	Dibujo.sacudir(1.5, pecho)
end })
table.sort(acciones.muerte.marcas :: { Marca }, function(a: Marca, b: Marca)
	return a.t < b.t
end)
table.insert(acciones.muerte.marcas :: { Marca }, { t = 0.34, haz = function(j: Jefe)
	-- se venció: el golpe del cuerpo y del martillo
	local p = lugar(j, "PunoD", CABEZA_MARTILLO)
	p = V(p.X, j.suelo.Position.Y, p.Z)
	Pixel.polvo(p, 14, 5.5, 20, POLVO)
	Vfx.vaho(V(p.X, j.suelo.Position.Y + 2, p.Z), 13, 5, 1.5, POLVO[1], POLVO[2], 0.05, 1)
	Dibujo.sacudir(0.9, p)
	sonar("golpazo", p, 0.6, 0.9)
	Marioneta.empujar(j, "antenas", 120)
	resoplar(j, 5, 3)
	chatarra(p, 6, 8, 1)
	sello(p, 8, 1.2)
	Vfx.vaho(lugar(j, "Torso", HORNO), 8 * j.k, 6, 1.8, VAHO, C_BLANCO, 0.4, 1.3)
	Vfx.chispas(lugar(j, "Torso", HORNO), ARRIBA, 10, 34, 100, C_CLARO, C_ROJO)
end })
table.insert(acciones.muerte.marcas :: { Marca }, { t = 0.8, haz = function(j: Jefe) sonar("latido", lugar(j, "Torso", HORNO), 0.6, 1) end })
table.insert(acciones.muerte.marcas :: { Marca }, { t = 1.25, haz = function(j: Jefe)
	sonar("latido", lugar(j, "Torso", HORNO), 0.5, 0.8)
	local ojo = lugar(j, "Ojo", OJO)
	Vfx.estrella(ojo, 3, C_AMBAR, 0.14)
	Vfx.chispas(ojo, ARRIBA, 3, 14, 120, C_CLARO, C_AMBAR)
end })

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	local montones = Paisaje.montones("JefeAutomata", n == 1)
	table.clear(e.montones)
	for _, m in montones do
		table.insert(e.montones, m.cf.Position)
	end
	table.clear(e.ocultas)
	if n == 1 then
		e.despierto = false -- la pelea vuelve a empezar: otra vez apagado
	end
end

local function final(j: Jefe, _: string)
	-- lo que falta de su escena, y luego queda hecho escombro
	local t = 0
	local c = j.centro
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t < RESTO and j.modelo.Parent then
			Marioneta.paso(j, c, 0, dt, partes, cfs)
			return true
		end
		if j.modelo.Parent then
			local p = j.suelo.Position
			Pixel.trozos(Marioneta.sueltos(j, nil, 5), 2.2, function(q, tam)
				Pixel.polvo(q, 2, tam * 0.6, 5, POLVO)
			end, function()
				j.modelo:Destroy()
			end)
			Pixel.polvo(p, 16, 4, 16, POLVO)
			chatarra(p + V(0, 5, 0), 8, 10, 1.3)
			Vfx.vaho(p + V(0, 6, 0), 9, 6, 1.8, VAHO_GRIS, VAHO, 0.25, 1.1)
			Vfx.piso("FxSelloEngrane", p, 14, 11, 2.4, C_APAGADO:Lerp(C_AMBAR, 0.5), { entra = 0.3, gira = 0.3, brillo = 1.3, alfa = { 0.2, 0.3, 1 } })
			sonar("derrumbe", p, 0.8, 1)
			Dibujo.espera(0.5, function()
				Dibujo.sonido("victoria", nil, 0.9)
			end)
		end
		return false
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 30, empezada = despertar,
	estampas = { ORO = "Rayo", BRASA = "Martillo", PELIGRO = "Martillo" },
	usa = { dibujos = { "FxSelloEngrane", "FxCintaRayo", "FxCintaLlama", "FxCintaHaz", "FxViento", "FxCuadritos" } },
}
return Guion
