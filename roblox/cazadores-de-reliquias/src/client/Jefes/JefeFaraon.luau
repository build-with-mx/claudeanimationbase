--!strict
-- Faraón Maldito: un busto de sarcófago que flota sobre la arena, con dos manos sueltas que cargan el cayado y el mayal.
-- Con menos de media vida la máscara se parte: adentro hay un cráneo con llamas en los ojos, la cobra despierta y cuatro
-- vasos canopos le dan vueltas. Nunca toca el piso: todo llega tarde, se pasa y regresa.
-- Las medidas están en studs como se esculpió (mide 22.4): `k` las ajusta al tamaño del juego.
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

local VERDE, LIMA = "#4DFF5A", "#B6FF3C" -- sus dos luces
local VIVO, CLARO, HONDO, APAGADO, BLANCO = C3("#4DFF5A"), C3("#E8FFC0"), C3("#1C7A2C"), C3("#0C1A10"), C3("#F4FFF0")
local PIEDRA = C3("#77726A")
local FLOTA = 3.4 -- a qué altura flota la punta de abajo
local PISO = 0.42
local BOCA, PECHO = V(0, 12.3, -4.6), V(0, 6.2, -1.5) -- de dónde sale el rayo y dónde late el corazón
local GANCHO = 13.6 -- del puño a la punta del cayado
local LADOS = { { q = "D", s = 1 }, { q = "I", s = -1 } }
local ESQUINAS = { V(1, 0, -1), V(1, 0, 1), V(-1, 0, 1), V(-1, 0, -1) } -- la de cada vaso, en el mismo orden que en el servidor

type Suyo = {
	raiz: Instance?, busca: number, -- la pieza del servidor: ahí dice si tiene la guardia abierta
	giroMano: { [string]: CFrame }, antesMano: { [string]: Vector3 }, punta: Vector3,
	corazon: { BasePart }, ojo: BasePart?, luz: PointLight?, arena: ParticleEmitter?, humo: ParticleEmitter?,
	paso: number, latido: number, cae: number,
	rayo: Pixel.Rayo?, rayoHasta: number, lazos: { Part }?, lazosHasta: number, grieta: Part?,
}

local function nuevo(j: Jefe): Suyo
	local e: Suyo = {
		raiz = nil, busca = 0, giroMano = { D = NADA, I = NADA }, antesMano = {}, punta = Vector3.zero, corazon = {}, ojo = nil, luz = nil, arena = nil, humo = nil,
		paso = -1, latido = 0, cae = 0, rayo = nil, rayoHasta = 0, lazos = nil, lazosHasta = 0, grieta = nil,
	}
	-- el corazón y el ojo de la cobra se pintan aparte de las demás luces
	for tono, lista in j.luces do
		for i = #lista, 1, -1 do
			local p = lista[i]
			if p.Name == "Corazon_luz" or p.Name == "Corazon_luz2" then
				table.insert(e.corazon, p)
				table.remove(lista, i)
			elseif p.Name == "CobraCabeza_luz" then
				e.ojo = p
				table.remove(lista, i)
			end
		end
		j.luces[tono] = lista
	end
	local centro = e.corazon[1]
	if centro then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = C3("#7CFF6A"), 24, 0
		l.Parent = centro
		e.luz = l
	end
	local punta = j.modelo:FindFirstChild("Punta", true)
	if punta then
		e.arena = Pixel.emisor(punta, { hoja = "polvo", colores = { C3("#F2D28C"), C3("#D9AE62") }, tam = { 0.5, 0.9, 0.3 }, vida = NumberRange.new(0.5, 1), vel = NumberRange.new(2, 5), cae = 26, abre = 24, ritmo = 9, luz = 0, transp = { 0.2, 0.5, 1 } })
	end
	return e
end

local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end
local function enPiso(p: Vector3): Vector3
	return V(p.X, PISO, p.Z)
end
local function boca(j: Jefe): Vector3
	return Marioneta.lugar(j, "Craneo", BOCA)
end
local function pecho(j: Jefe): Vector3
	return Marioneta.lugar(j, "Pecho", PECHO)
end
-- Hacia donde ataca de verdad (el cuerpo voltea con calma, el golpe no), visto desde su piso.
local function frente(j: Jefe): Vector3
	local m = j.centro.LookVector
	local d = j.suelo:VectorToObjectSpace(V(m.X, 0, m.Z))
	return if d.Magnitude > 0.01 then d.Unit else V(0, 0, -1)
end
local function aqui(j: Jefe, p: Vector3): Vector3 -- un punto del mundo, en sus medidas
	return j.suelo:PointToObjectSpace(p) / j.k
end
local function quitarRayo(e: Suyo)
	if e.rayo then
		e.rayo.quitar()
		e.rayo = nil
	end
end
local function quitarLazos(e: Suyo)
	if e.lazos then
		for _, p in e.lazos do
			p:Destroy()
		end
		e.lazos = nil
	end
end
local function limpiar(e: Suyo)
	quitarRayo(e)
	quitarLazos(e)
	if e.grieta then
		e.grieta:Destroy()
		e.grieta = nil
	end
end

-- ===== Lo de siempre =====
local function guardia(j: Jefe, e: Suyo): boolean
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
	return r ~= nil and not j.muerto and r:GetAttribute("Abierto") == true
end

local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t = j.propio, j.reloj
	local dos = j.fase == 2
	local anda = math.clamp(j.velocidad / 8, 0, 1)
	-- sin aire: se desploma sobre sus cetros, jadea y enseña el corazón
	local v: number = Marioneta.resorte(j, "vencido", if guardia(j, e) then 1 else 0, 1.5, 0.85, dt)
	v = math.clamp(v, 0, 1.1)

	-- a quién mira: la cabeza voltea primero y casi todo; el cuerpo la sigue de lejos
	local yaw, pitch = 0, 0
	local vista = j.vista
	if vista then
		local r = j.suelo:PointToObjectSpace(vista)
		if r.Z < 6 then
			yaw = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -42, 42)
			pitch = -math.clamp(math.deg(math.atan2(j.alto * 0.85 - r.Y, V(r.X, 0, r.Z).Magnitude)), 0, 30) * 0.45 -- baja la vista, no la cabeza entera
		end
	end
	local ve: Vector3 = Marioneta.resorte(j, "ve", V(yaw, pitch, 0), 1.5, 0.75, dt)

	local b = t * (if dos then 2.7 else 1.96) -- en furia respira más rápido
	local jadeo = math.sin(t * 7.5) * 0.28 * v
	C.sube = FLOTA + math.sin(b) * (if dos then 0.75 else 0.6) * (1 - v) - 2 * v + jadeo
	C.corre = V(math.sin(t * 0.37) * 0.9, 0, math.cos(t * 0.29) * 0.7) * (1 - v)
	local nervio = if dos then math.sin(t * 5.3) * math.max(0, math.sin(t * 0.9)) * 1.6 else 0
	C.cuerpo = gira(math.sin(b + 0.9) * 1.7 + ve.Y * 0.2 - anda * 9 - (if dos then 5 else 0) * (1 - v) + 7 * v + jadeo * 4, ve.X * 0.32 + math.sin(t * 0.5) * 3 + nervio, math.sin(t * 0.7) * 2.2 + 4 * v)
	C.cuello = gira(ve.Y * 0.75 + math.sin(b - 0.8) * 1.6 - 27 * v, ve.X * 0.6, -ve.X * 0.1 + math.sin(t * 0.6) * 1.6 + nervio * 1.5 + 7 * v)
	C.pupila = V(math.clamp(-ve.X / 42, -1, 1) * 0.28, math.clamp((ve.Y + 10) / 16, -1, 1) * 0.2, if (t * 0.21) % 1 > 0.96 then 0.35 else 0)
	C.abre = if dos then 28 + math.sin(t * 1.3) * 1.4 else 0
	C.sale = if dos then 1 else 0
	C.quijada = if dos then 5 + math.max(0, math.sin(t * 2.1)) * 6 + math.max(0, math.sin(t * 23)) * math.max(0, math.sin(t * 0.8) - 0.6) * 22 + 16 * v else 0
	C.llama = if dos then 1 - 0.45 * v else 0
	C.cobra = if dos then 1 - 0.7 * v else 0
	C.muerde, C.cobraY = 0, ve.X * 0.4
	C.costillas, C.late, C.blanco = v, v, 0
	C.brillo, C.apaga, C.tiembla, C.firmeD, C.firmeI, C.tiras = 0, 0, 0, 0, 0, 0
	C.dedosD, C.dedosI = 0, 0
	C.cetroD, C.cetroI = NADA, NADA
	C.escombro = 1
	C.orbita, C.vasoY, C.vasos = 16.2 + math.sin(t * 0.5) * 1.2, 5.6 + FLOTA, 0
	for _, x in LADOS do
		local f = if x.s == 1 then 0 else 1.9
		local n = "mano" .. x.q
		local y = 6.25 + FLOTA + math.sin(b - 1.1 - f * 0.4) * 0.85
		local quieta = if dos
			then CFrame.new(x.s * (14.6 + math.sin(t * 0.8 + f) * 0.7), y + 2.6, -2.4 + math.cos(t * 0.7 + f) * 0.8) * gira(-13 + math.sin(t * 1.1 + f) * 5 + anda * 12, 0, -x.s * (17 + math.sin(t * 0.9 + f) * 5))
			else CFrame.new(x.s * (12 + math.sin(t * 0.8 + f) * 0.45), y, 1 + math.cos(t * 0.7 + f) * 0.5 + anda * 2.6) * gira(math.sin(t * 0.9 + f) * 3 + anda * 13, 0, -x.s * (5 + math.sin(t * 0.8 + f) * 2.2))
		-- sin aire planta los cetros en la arena y se apoya en ellos
		C[n] = quieta:Lerp(CFrame.new(x.s * 13, 6, -1.5) * gira(-7, 0, -x.s * 9), math.min(1, v))
	end
	-- al avanzar se le cae la arena de la punta
	local arena = e.arena
	if arena then
		local ritmo = math.round(6 + anda * 30)
		if arena.Rate ~= ritmo then
			arena.Rate = ritmo
		end
	end
end

-- ===== De canales a postura =====
local function azarDe(n: number): number -- de -1 a 1, siempre el mismo para el mismo número
	return (math.sin(n * 12.9898) * 43758.5453) % 2 - 1
end

local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, s, t = j.propio, j.k, j.suelo, j.reloj
	local pose, libre = j.pose, j.libre
	local dos = j.fase == 2
	local tira = Dibujo.azar:NextUnitVector() * C.tiembla
	local jalon: Vector3 = Marioneta.resorte(j, "golpeado", Vector3.zero, 3, 0.3, dt)

	-- inercia: el cuerpo persigue su lugar. Lo que le falta por llegar lo ladea y deja atrás lo que cuelga.
	local sigue: Vector3 = Marioneta.resorte(j, "lugar", s.Position, 1.4, 0.7, dt)
	local falta = sigue - s.Position
	if falta.Magnitude > 14 then -- lo movieron de golpe
		Marioneta.fijar(j, "lugar", s.Position)
		falta = Vector3.zero
	elseif falta.Magnitude > 4.5 then
		falta = falta.Unit * 4.5
	end
	local fl = s:VectorToObjectSpace(falta)
	pose.Pecho = CFrame.new((C.corre + V(0, C.sube, 0) + tira * 0.3) * k + fl * 0.6) * C.cuerpo * gira(-fl.Z * 2, 0, fl.X * 2) * CFrame.Angles(jalon.X, 0, jalon.Z)
	pose.Collar = C.cuello * gira(fl.Z * 1.2, 0, -fl.X * 1.2) -- la cabeza se queda mirando mientras el cuerpo se va

	-- lo que cuelga: dos péndulos, uno flojo y otro más flojo
	local quiere = V(-fl.Z * 8, 0, fl.X * 8) + V(math.deg(jalon.X), 0, math.deg(jalon.Z)) * 1.5
	local cA: Vector3 = Marioneta.resorte(j, "cuelgaA", quiere, 1.2, 0.22, dt)
	local cB: Vector3 = Marioneta.resorte(j, "cuelgaB", quiere * 1.4, 0.8, 0.18, dt)
	for i = 1, 4 do
		pose["Venda" .. i] = gira(cA.X + math.sin(t * 1.7 + i * 1.3) * 3, 0, cA.Z + math.cos(t * 1.3 + i * 2) * 2.4)
	end
	pose.CaidaD = gira(cA.X * 0.7 + math.sin(t * 1.2) * 1.5 - C.abre * 0.1, 0, cA.Z * 0.7)
	pose.CaidaI = gira(cA.X * 0.7 + math.sin(t * 1.2 + 1) * 1.5 - C.abre * 0.1, 0, cA.Z * 0.7)
	pose.Coleta = gira(cB.X + math.sin(t * 1.1) * 2.5, 0, cB.Z)
	pose.Barba = gira(cB.X * 1.2 + math.sin(t * 1.5) * 2, 0, cB.Z * 1.2)
	-- los escombros de abajo flotan cada uno a su aire, y se rezagan más que el cuerpo
	local suelto = C.escombro
	pose.Punta = CFrame.new((V(math.sin(t * 0.9) * 0.14, math.sin(t * 1.3 + 2) * 0.3, 0) * suelto + fl * 0.14) * k) * gira(cB.X * 0.2, 0, cB.Z * 0.2)
	for i = 1, 4 do
		local a = t * (0.8 + i * 0.17) + i * 1.9
		pose["Escombro" .. i] = CFrame.new((V(math.sin(a) * 0.3, math.sin(a * 1.3) * 0.55, math.cos(a * 0.9) * 0.3) * suelto + fl * (0.2 + i * 0.09)) * k) * CFrame.Angles(a * 0.4, a * 0.6, 0)
	end
	pose.Esquirla = CFrame.new(V(math.sin(t * 0.8) * 0.15 - C.abre * 0.02, math.sin(t * 1.1 + 1) * 0.4, 0) * k) * gira(math.sin(t * 0.7) * 5, 0, math.sin(t * 0.9) * 6)

	-- la máscara, el cráneo y la cobra
	pose.MitadD, pose.MitadI = gira(0, -C.abre, 0), gira(0, C.abre, 0)
	pose.PupilaD = CFrame.new(C.pupila * k)
	pose.PupilaI = pose.PupilaD
	pose.Craneo = CFrame.new(0, 0, -C.sale * 1.4 * k)
	pose.Mandibula = gira(-C.quijada, 0, 0)
	local n = math.floor(t * 14)
	for _, x in LADOS do -- la llama brinca a saltos, como dibujada
		local a = n * 2 + x.s
		local alta: number = C.llama
		pose["Llama" .. x.q] = CFrame.new(V(azarDe(a) * 0.12, (alta - 1) * 1.1 + azarDe(a + 7) * 0.22 * alta, -(alta - 1) * 0.35) * k) * gira(azarDe(a + 3) * 7 * alta, 0, azarDe(a + 5) * 9 * alta)
	end
	local viva: number = math.max(0, C.cobra)
	local caida = math.max(0, -C.cobra)
	local atras, ataca = math.max(0, -C.muerde), math.max(0, C.muerde)
	local vaiven = math.sin(t * 1.7) * 7 * viva
	pose.CobraA = CFrame.new(0, 0, (atras * 1.6 - ataca * 4.5) * k) * gira(viva * 7 + atras * 30 - ataca * 40 - caida * 30, C.cobraY * viva + vaiven, 0)
	pose.CobraB = gira(-viva * 9 + atras * 32 - ataca * 58 - caida * 50 + math.sin(t * 2.3) * 4 * viva, vaiven * 0.6, math.sin(t * 1.3) * 5 * viva)
	pose.CobraCabeza = gira(viva * 5 - atras * 30 + ataca * 46 + caida * 20, -vaiven * 0.7, 0)

	-- el corazón: late siempre; con las costillas abiertas se asoma y late con todo
	local late: number = C.late
	local cada = if dos then 0.62 else 0.86
	local p = (t / cada) % 1
	local golpe = math.exp(-p * 9) + 0.6 * math.exp(-((p - 0.28) % 1) * 9)
	pose.CostillaD, pose.CostillaI = gira(0, -55 * C.costillas, 0), gira(0, 55 * C.costillas, 0)
	pose.Corazon = CFrame.new(0, 0, -(late * 2.5 + golpe * (0.12 + late * 0.6)) * k) * gira(0, golpe * late * 7, golpe * late * 4)
	local tono = math.clamp(0.16 + golpe * 0.3 + late * (0.35 + golpe * 0.4) + C.brillo * 0.4, 0, 1)
	local escalon = math.round(tono * 10) + math.round(C.blanco * 10) * 100
	if escalon ~= e.paso then
		e.paso = escalon
		local color = HONDO:Lerp(CLARO, tono):Lerp(BLANCO, C.blanco)
		for _, x in e.corazon do
			x.Color = color
		end
	end
	local l = e.luz
	if l then
		l.Brightness = late * (0.8 + golpe * 2.2) + C.brillo * 1.6
	end
	local van = math.floor(t / cada)
	if van ~= e.latido then
		e.latido = van
		if late > 0.6 and not j.muerto then
			local c = pecho(j)
			sonar("latido", c, 0.8, 0.9)
			Pixel.cubos(c, 4, Pixel.VENENO, 9, 0.45, 0.5, { hacia = s.LookVector, abre = 0.7, cae = 12 })
		end
	end

	-- las manos flotan: llegan tarde y se pasan, salvo cuando pegan
	for _, x in LADOS do
		local nombre = "mano" .. x.q
		local meta: CFrame, firme: number = C[nombre], C["firme" .. x.q]
		local mundo = s * CFrame.new(meta.Position * k) * meta.Rotation
		local donde: Vector3 = Marioneta.resorte(j, nombre, mundo.Position, 1.9, 0.6, dt)
		local r = e.giroMano[x.q]:Lerp(mundo.Rotation, 1 - math.exp(-7 * dt))
		if firme > 0 then
			donde = donde:Lerp(mundo.Position, firme)
			r = r:Lerp(mundo.Rotation, firme)
			local antes = e.antesMano[x.q] or donde
			Marioneta.fijar(j, nombre, donde, if firme > 0.9 then (donde - antes) / math.max(dt, 0.004) * 0.3 else j.resortes[nombre].v)
		end
		e.giroMano[x.q], e.antesMano[x.q] = r, donde
		libre["Palma" .. x.q] = CFrame.new(donde + tira * 0.3) * r
		local d: number = C["dedos" .. x.q]
		pose["Dedos" .. x.q] = gira(0, -x.s * (d * 48 + math.sin(t * 1.3 + x.s) * 2), 0)
		pose["Pulgar" .. x.q] = gira(0, 0, x.s * d * 30)
	end
	pose.Cayado, pose.Mayal = C.cetroD, C.cetroI
	-- las tiras del mayal cuelgan hacia el piso lo incline como lo incline, y se quedan atrás de por donde va la cabeza
	local mayal = j.marcos.Mayal
	if mayal then
		local cabeza = mayal * (V(-14.75, 16, -1.875) * k)
		local va = if e.punta.Magnitude > 0 then s:VectorToObjectSpace((cabeza - e.punta) / math.max(dt, 0.004)) else Vector3.zero
		e.punta = cabeza
		local azote: Vector3 = Marioneta.resorte(j, "tiras", V(math.clamp(va.Z * 1.5 + math.min(0, va.Y) * 1.3, -85, 85), 0, math.clamp(-va.X * 1.5, -70, 70)), 2.6, 0.3, dt)
		local derecho = mayal.Rotation:Inverse() * s.Rotation
		for i = 1, 3 do
			pose["Tira" .. i] = derecho * gira(azote.X * (0.75 + i * 0.13) + math.sin(t * 1.9 + i) * 3, 0, azote.Z * (0.8 + i * 0.1) + (i - 2) * (4 + C.tiras * 16))
		end
	end

	-- los vasos dan vueltas a su alrededor (uno cada doce segundos) y lo siguen con retraso
	if dos then
		local medio: Vector3 = Marioneta.resorte(j, "vasos", s.Position, 0.9, 0.8, dt)
		for i = 1, 4 do
			local a0 = math.pi / 4 + (i - 1) * math.pi / 2
			local a = a0 + t * PI2 / 12
			local casa = CFrame.new(medio + V(math.sin(a) * C.orbita, C.vasoY + math.sin(t * 1.4 + i * 1.7) * 0.9, -math.cos(a) * C.orbita) * k)
				* CFrame.Angles(0, a0 - a, 0) * gira(math.sin(t * 1.1 + i) * 5, 0, math.cos(t * 0.9 + i * 2) * 5)
			local otro: CFrame? = C["vaso" .. i]
			libre["Canopo" .. i] = if otro and C.vasos > 0 then casa:Lerp(otro, math.clamp(C.vasos, 0, 1)) else casa
		end
		local lazos = e.lazos
		if lazos then -- los rayos del cerco van de vaso a vaso, a la altura de la rodilla
			if t > e.lazosHasta then
				quitarLazos(e)
			else
				local grueso = 0.7 + math.abs(math.sin(t * 31)) * 0.3
				for i = 1, 4 do
					local a, z = enPiso(libre["Canopo" .. i].Position) + V(0, 1.5, 0), enPiso(libre["Canopo" .. (i % 4 + 1)].Position) + V(0, 1.5, 0)
					local largo = (z - a).Magnitude
					if largo > 0.2 then
						local cf = CFrame.lookAt((a + z) / 2, z)
						lazos[i].Size, lazos[i].CFrame = V(grueso * 0.5, grueso * 0.5, largo), cf
						lazos[i + 4].Size, lazos[i + 4].CFrame = V(grueso * 1.5, grueso * 1.5, largo), cf
					end
				end
			end
		end
	end
	if e.rayo and t > e.rayoHasta then
		quitarRayo(e)
	end

	local pulso = 0.5 + 0.5 * math.sin(t * 2.2)
	local f = math.clamp(pulso * 0.2 + C.brillo * 0.8, 0, 1)
	Marioneta.luz(j, VERDE, VIVO:Lerp(CLARO, f):Lerp(APAGADO, math.clamp(C.apaga, 0, 1)))
	Marioneta.luz(j, LIMA, C3(LIMA):Lerp(BLANCO, f):Lerp(APAGADO, math.clamp(C.apaga, 0, 1)))
end

-- ===== Lo que hace =====
local function suma(a: CFrame, b: CFrame): CFrame -- gira encima de lo que ya hacía
	return a * b
end
-- Gira el puño para que el cetro apunte hacia `d` (en su piso), acostado.
local function hacia(d: Vector3): CFrame
	return CFrame.lookAlong(Vector3.zero, d)
end
local ACOSTADO = gira(-90, 0, 0) * gira(0, 90, 0) -- el cayado hacia el frente con el gancho hacia abajo

-- Lo suyo: llamas verdes, calaveras de almas, arena y manos de momia.
local LLAMA, PALIDO, FONDO, ARENA, ORO = Pixel.VENENO[3], Pixel.VENENO[1], C3("#0A4628"), Pixel.ARENA[2], Pixel.ORO[2]
local ARRIBA = V(0, 1, 0)
-- el mismo veneno sin su blanco: para lo que le estalla encima a quien juega
local HONDA = { LLAMA, LLAMA, C3("#1FA83A"), FONDO }
local function llamas(p: Vector3, n: number, tam: number)
	Vfx.motas("FxLlamarada", CFrame.new(p), { n = n, color = LLAMA, color2 = C3("#1FA83A"), area = V(tam, 0.5, tam), tam = { tam * 0.5, tam, tam * 0.7 }, vida = { 0.35, 0.65 }, vel = { 5, 14 }, abre = 20, sube = 8, alfa = { 0.1, 0.2, 1 }, giro = { -25, 25 }, brillo = 1.4, suma = 0.4 })
end
local function almas(p: Vector3, n: number, tam: number, fuerza: number)
	Vfx.motas("FxCalavera", CFrame.new(p), { n = n, color = LLAMA, color2 = PALIDO, area = V(tam, 1, tam), tam = { tam * 0.5, tam, tam * 1.1 }, vida = { 0.5, 0.9 }, vel = { fuerza * 0.5, fuerza }, abre = 35, freno = 1.5, alfa = { 0, 0, 0.3, 1 }, giro = { -20, 20 }, brillo = 1.6, suma = 0.5 })
end
local function arenal(p: Vector3, n: number, radio: number)
	Vfx.motas("FxArena", CFrame.new(p), { n = n, color = ARENA, area = V(radio, 0.5, radio), tam = { radio * 0.4, radio * 0.7, radio * 0.8 }, vida = { 0.4, 0.8 }, vel = { radio * 0.6, radio * 1.6 }, abre = 70, freno = 3, sube = 4, alfa = { 0.15, 0.35, 1 }, giro = { 0, 360 }, brillo = 1.2, suma = 0.15 })
end
local function quemada(p: Vector3, radio: number, dura: number)
	Vfx.piso("FxGrietas", p, radio * 0.4, radio, dura, LLAMA, { entra = 0.1, brillo = 2.2, alfa = { 0, 0, 0.4, 1 }, giro = p.X + p.Z })
end

local acciones: { [string]: Marioneta.Accion } = {}

-- Ve a alguien: se alza con los cetros abiertos y los cruza de golpe sobre el pecho, como en su sarcófago.
acciones.alerta = {
	sigue = 1.1, entra = 0.2, sale = 0.5,
	poner = function(_: Jefe, C: Canales, t: number)
		C.sube += claves(t, { { -0.8, 0 }, { -0.2, 2.2, "frena" }, { 0, 0.4, "cae" }, { 0.2, 1, "frena" }, { 1.1, 0 } })
		C.cuerpo = suma(C.cuerpo, claves(t, { { -0.8, NADA }, { -0.2, gira(9, 0, 0), "frena" }, { 0, gira(-6, 0, 0), "cae" }, { 0.7, gira(-3, 0, 0) }, { 1.1, NADA } }))
		C.cuello = suma(C.cuello, claves(t, { { -0.8, NADA }, { -0.2, gira(-8, 0, 0), "frena" }, { 0, gira(12, 0, 0), "cae" }, { 0.7, gira(9, 0, 0) }, { 1.1, NADA } }))
		C.brillo = claves(t, { { -0.8, 0 }, { 0, 1, "acelera" }, { 0.5, 0.6 }, { 1.1, 0 } })
		C.tiembla = claves(t, { { 0, 0 }, { 0.04, 0.8 }, { 0.6, 0 } })
		local firme = claves(t, { { -0.3, 0 }, { -0.12, 1 }, { 0.5, 1 }, { 0.9, 0 } })
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local abierta = CFrame.new(x.s * 18, 19, 2) * gira(8, 0, -x.s * 34)
			local cruzada = CFrame.new(-x.s * 2.6, 12.6 + x.s * 0.6, -5.6 - x.s * 0.6) * gira(-8, 0, x.s * 36)
			C[n] = claves(t, { { -0.8, casa }, { -0.25, abierta, "frena" }, { -0.1, abierta }, { 0, cruzada, "cae" }, { 0.6, cruzada }, { 1.1, casa, "suave" } })
			C["firme" .. x.q] = firme
		end
	end,
	marcas = {
		{ t = -0.8, haz = function(j: Jefe)
			sonar("viento", pecho(j), 0.7, 0.9)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = pecho(j)
			Pixel.destello(p + j.suelo.LookVector * 5, 8, Pixel.VENENO, 0.3)
			Pixel.cubos(p + j.suelo.LookVector * 5, 14, Pixel.ORO, 20, 0.6, 0.6)
			Pixel.cuadros(enPiso(p), 26, Pixel.VENENO, 0.7)
			sonar("choque", p, 0.8, 1.1)
			sonar("rugido", p, 0.5, 1.2)
			Dibujo.sacudir(0.7, p)
		end },
	},
}

-- Gancho del pastor: toma vuelo sobre el hombro, lanza el cayado hasta el fondo del carril y lo recoge arrastrando.
-- Un segundo después (si `remata`) azota el mayal frente al pecho.
local MAYAL = 0.95 -- lo mismo que en el servidor
acciones.gancho = {
	sigue = MAYAL + 0.8, entra = 0.15, sale = 0.4, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local d = frente(j)
		local lado = V(-d.Z, 0, d.X)
		local giro = hacia(d)
		local lejos = (tonumber(g.d.lejos) or 26) / j.k
		local casa: CFrame = C.manoD
		local alza = CFrame.new(d * -3 + lado * 15.5 + V(0, 24, 0)) * giro * gira(52, 0, -16)
		local fondo = CFrame.new(d * (lejos - GANCHO) + V(0, 4.4, 0)) * giro * ACOSTADO
		local cerca = CFrame.new(d * 3.4 + lado * 1.5 + V(0, 4.8, 0)) * giro * ACOSTADO
		C.manoD = claves(t, { { -dur, casa }, { -0.3, alza, "frena" }, { -0.12, alza * CFrame.new(0, 0.6, 0.8) }, { 0, fondo, "cae" }, { 0.05, fondo }, { 0.27, cerca, "suave" }, { 0.5, cerca }, { 1.05, casa, "suave" } })
		C.firmeD = claves(t, { { -0.34, 0 }, { -0.2, 1 }, { 0.45, 1 }, { 0.9, 0 } })
		C.tiembla = math.max(C.tiembla, claves(t, { { -0.3, 0 }, { -0.2, 0.35 }, { -0.1, 0 } }))
		local remata = g.d.remata == true
		local gy = claves(t, { { -dur, 0 }, { -0.3, -24, "frena" }, { 0, 15, "acelera" }, { 0.27, -6, "suave" }, { MAYAL, if remata then 16 else 0 }, { MAYAL + 0.12, if remata then -12 else 0, "acelera" }, { MAYAL + 0.7, 0 } })
		local gx = claves(t, { { -dur, 0 }, { -0.3, 9, "frena" }, { 0, -15, "acelera" }, { 0.27, 9, "suave" }, { MAYAL - 0.12, if remata then 8 else 0 }, { MAYAL, if remata then -17 else 0, "cae" }, { MAYAL + 0.7, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(gx, gy, 0))
		C.sube += claves(t, { { -dur, 0 }, { -0.3, 0.9, "frena" }, { 0, -1.1, "acelera" }, { 0.3, 0.2 }, { MAYAL - 0.12, if remata then 1 else 0 }, { MAYAL, if remata then -1.3 else 0, "cae" }, { MAYAL + 0.7, 0 } })
		C.brillo = math.max(C.brillo, claves(t, { { -dur, 0 }, { -0.15, 0.8 }, { 0.3, 0.3 }, { 0.9, 0 } }))
		if remata then
			local suya: CFrame = C.manoI
			local arriba = CFrame.new(d * -5 - lado * 8 + V(0, 23, 0)) * giro * gira(38, 0, 14)
			local abajo = CFrame.new(d * 0.8 - lado * 0.5 + V(0, 4.9, 0)) * giro * gira(-97, 0, 0)
			C.manoI = claves(t, { { 0.05, suya }, { MAYAL - 0.3, arriba, "frena" }, { MAYAL - 0.11, arriba * CFrame.new(0, 0.5, 0.7) }, { MAYAL, abajo, "cae" }, { MAYAL + 0.16, abajo }, { MAYAL + 0.75, suya, "suave" } })
			C.firmeI = claves(t, { { 0.3, 0 }, { MAYAL - 0.3, 1 }, { MAYAL + 0.16, 1 }, { MAYAL + 0.5, 0 } })
			C.tiras = claves(t, { { MAYAL - 0.2, 0 }, { MAYAL, 1 }, { MAYAL + 0.4, 0 } })
		end
	end,
	marcas = {
		{ t = -0.3, haz = function(j: Jefe)
			sonar("soplo", pecho(j), 0.75, 1)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local m = j.centro.LookVector
			local d = V(m.X, 0, m.Z).Unit
			local lejos = tonumber(g.d.lejos) or 26
			local p = enPiso(j.centro.Position + d * lejos)
			Pixel.impacto(p, 7, Pixel.VENENO, Pixel.ARENISCA)
			Pixel.polvo(p, 8, 1.6, 12)
			local de = pecho(j)
			Vfx.cinta("FxCintaArena", { de, (de + p) / 2 + ARRIBA * 7, p + ARRIBA }, 4.5, ARENA, 0.45, { entra = 0.1, brillo = 1.4, suma = 0.3, color2 = ORO })
			llamas(p + ARRIBA, 5, 3)
			almas(p + ARRIBA * 3, 2, 3, 10)
			quemada(p, 6, 1)
			sonar("acero", p, 0.8, 1.1)
			sonar("golpazo", p, 1.1, 0.8)
			Dibujo.sacudir(0.6, p)
			for i = 1, 5 do -- lo recoge raspando el piso
				Dibujo.espera(0.05 + i * 0.04, function()
					local q = enPiso(j.centro.Position + d * (lejos - (lejos - 15) * i / 5))
					Pixel.cubos(q, 4, Pixel.ARENA, 14, 0.55, 0.5, { hacia = -d + V(0, 0.8, 0), abre = 0.5, material = Enum.Material.SmoothPlastic })
					Pixel.cubos(q, 2, Pixel.VENENO, 10, 0.4, 0.4)
				end)
			end
			sonar("raspar", p, 1.1, 0.9)
		end },
		{ t = MAYAL - 0.3, haz = function(j: Jefe, g: Gesto)
			if g.d.remata == true then
				sonar("cadenas", pecho(j), 1, 0.8)
			end
		end },
		{ t = MAYAL, haz = function(j: Jefe, g: Gesto)
			if g.d.remata == true then
				local m = j.centro.LookVector
				local p = enPiso(j.centro.Position + V(m.X, 0, m.Z).Unit * 10)
				Pixel.impacto(p, 10, Pixel.VENENO, Pixel.ARENISCA)
				Pixel.polvo(p, 10, 2, 16)
				llamas(p + ARRIBA, 8, 4.4)
				almas(p + ARRIBA * 3, 4, 3.6, 16)
				quemada(p, 9, 1.4)
				Vfx.piso("FxAro", p, 2, 10, 0.4, PALIDO, { brillo = 1.8 })
				arenal(p + ARRIBA, 5, 5)
				sonar("golpazo", p, 0.8, 1.2)
				sonar("cadenas", p, 0.8, 1)
				Dibujo.sacudir(0.9, p)
			end
		end },
	},
}

-- Plaga de escarabajos: cruza los cetros sobre la cabeza y los baja con cada oleada; caen bichos en las casillas que pegan.
local function casillas(d: { [string]: any }, turno: number, haz: (Vector3) -> ())
	local medio, lado = tonumber(d.medio) or 24, tonumber(d.casilla) or 8
	local n = math.floor(medio * 2 / lado)
	for _, c in if type(d.centros) == "table" then d.centros else {} do
		if typeof(c) == "Vector3" then
			for a = 0, n - 1 do
				for b = 0, n - 1 do
					if (a + b) % 2 == turno then -- la misma cuenta que Formas: `a` hacia el norte, `b` a la derecha
						haz(V(c.X - medio + (b + 0.5) * lado, PISO, c.Z + medio - (a + 0.5) * lado))
					end
				end
			end
		end
	end
end
acciones.plaga = {
	sigue = 3.5, entra = 0.25, sale = 0.5, convive = true,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local ola, olas = tonumber(g.d.ola) or 0.7, tonumber(g.d.olas) or 2
		local acaba = (olas - 1) * ola
		-- de 0 (abajo, recién pegó) a 1 (arriba, por pegar)
		local alto: number
		if t <= 0 then
			alto = claves(t, { { -dur, 0 }, { -0.4, 1, "frena" }, { -0.1, 1.06 }, { 0, 0, "cae" } })
		elseif t < acaba then
			local u = (t / ola) % 1
			alto = if u < 0.72 then Curva.frena(u / 0.72) * 0.8 else 0.8 * (1 - Curva.cae((u - 0.72) / 0.28))
		else
			alto = 0
		end
		local va = claves(t, { { -dur, 0 }, { -dur + 0.3, 1, "suave" }, { acaba + 0.15, 1 }, { acaba + 0.75, 0, "suave" } })
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local abajo = CFrame.new(x.s * 7.5, 14.5, -7.5) * gira(-58, 0, x.s * 16)
			local arriba = CFrame.new(x.s * 6.5, 25, -1.5) * gira(-8, 0, x.s * 30)
			C[n] = casa:Lerp(abajo:Lerp(arriba, alto), va)
			C["firme" .. x.q] = va * (if alto < 0.3 then 1 else 0.5)
		end
		C.sube += (alto * 1.6 - 0.5) * va
		C.cuerpo = suma(C.cuerpo, gira((alto * 16 - 10) * va, 0, 0))
		C.cuello = suma(C.cuello, gira((alto * 20 - 8) * va, 0, 0))
		C.brillo = math.max(C.brillo, (0.3 + alto * 0.5) * va)
		C.tiras = va
	end,
	marcas = {
		{ t = -1, haz = function(j: Jefe, g: Gesto)
			local p = pecho(j)
			sonar("zumbido", p, 1.3, 1)
			local d = g.d
			local ola, olas = tonumber(d.ola) or 0.7, tonumber(d.olas) or 2
			local medio = tonumber(d.medio) or 24
			local centros: any = d.centros
			local nido: unknown = if type(centros) == "table" then centros[1] else nil
			if typeof(nido) == "Vector3" then -- el enjambre da vueltas sobre el tablero mientras dura
				local c: Vector3 = nido
				local total = 1 + olas * ola
				for b = 1, 8 do -- marchan en fila por la orilla, pegados al piso
					Vfx.mueve("EscarabajoOro", total, function(f: number)
						local s = f * total
						local a = b * math.pi / 4 + s * 1.1
						local r = medio * 1.14 + math.sin(s * 3 + b * 2)
						local q = V(c.X + math.cos(a) * r, PISO + 1.5 + math.abs(math.sin(s * 11 + b)) * 0.5, c.Z + math.sin(a) * r)
						return CFrame.lookAt(q, q + V(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, 0, math.sin(s * 22 + b) * 0.12), 1.15 * math.clamp(math.min(f * 8, (1 - f) * 8), 0, 1)
					end, { color = ORO })
				end
				Vfx.motas("FxEscarabajo", CFrame.new(c + ARRIBA * 10), { cada = 12, dura = total - 0.3, color = ORO, color2 = PALIDO, area = V(medio * 1.6, 3, medio * 1.6), tam = { 1, 1.4, 1.1 }, vida = { 0.6, 1 }, vel = { 6, 14 }, abre = 180, alfa = { 0, 0, 0.2, 1 }, giro = { -30, 30 }, brillo = 1.7, suma = 0.6 })
			end
			for i = 0, olas - 1 do
				-- salen un poco antes para caer justo cuando pega su casilla
				Dibujo.espera(math.max(0, 1 + i * ola - 0.35), function()
					if j.muerto or not j.modelo.Parent then
						return
					end
					local van = 0
					casillas(d, i % 2, function(q: Vector3)
						van += 1
						if van <= 40 then
							Pixel.cubos(q + V(0, 15, 0), 1, Pixel.OBSIDIANA, 44, 1.1, 0.4, { hacia = V(0, -1, 0), abre = 0.05, cae = 30, material = Enum.Material.SmoothPlastic })
							Pixel.cubos(q + V(0, 16.5, 0), 2, HONDA, 44, 0.45, 0.4, { hacia = V(0, -1, 0), abre = 0.08, cae = 30 })
						end
					end)
					Dibujo.espera(0.33, function() -- las casillas revientan en verde
						local cuenta = 0
						casillas(d, i % 2, function(q: Vector3)
							cuenta += 1
							if cuenta <= 12 and cuenta % 2 == i % 2 then
								llamas(q + ARRIBA, 2, 3.4)
								if cuenta <= 8 then -- de la casilla brinca un escarabajo panza arriba
									local gira = cuenta * 1.7
									Vfx.mueve("EscarabajoOro", 0.6, function(f: number)
										return CFrame.new(q + ARRIBA * (0.5 + 9 * f * (1.25 - f))) * CFrame.Angles(f * 7, gira, f * 3), 1.1 * math.clamp(math.min(f * 7, (1 - f) * 4), 0, 1)
									end, { color = ORO })
								end
								Vfx.motas("FxEscarabajo", CFrame.new(q + ARRIBA), { n = 2, color = ORO, color2 = PALIDO, tam = { 1.2, 1.7, 0 }, vida = { 0.4, 0.7 }, vel = { 8, 18 }, abre = 60, giro = { 0, 360 }, brillo = 2.2, suma = 0.7 })
							end
						end)
					end)
					Dibujo.espera(0.3, function()
						sonar("chillido", p, 1.5, 0.5)
						sonar("golpe", p, 0.7, 0.8)
						Dibujo.sacudir(0.35, p)
					end)
				end)
			end
		end },
	},
}

-- Muro de arena: se agacha con los dos cetros acostados contra el piso y los levanta de un tirón; la arena sube con ellos.
acciones.muro = {
	sigue = 0.95, entra = 0.2, sale = 0.45, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local d = frente(j)
		local giro = hacia(d)
		local lado = V(-d.Z, 0, d.X)
		local firme = claves(t, { { -dur, 0 }, { -dur + 0.3, 1 }, { 0.5, 1 }, { 0.9, 0 } })
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local abajo = CFrame.new(d * 6.5 + lado * (x.s * 6.5) + V(0, 4.3, 0)) * giro * gira(0, 0, -x.s * 88)
			local arriba = CFrame.new(d * 4 + lado * (x.s * 9) + V(0, 23, 0)) * giro * gira(18, 0, -x.s * 70)
			C[n] = claves(t, { { -dur, casa }, { -0.45, abajo, "suave" }, { -0.12, abajo * CFrame.new(0, -0.4, 0) }, { 0.06, arriba, "pasa" }, { 0.45, arriba }, { 0.95, casa, "suave" } })
			C["firme" .. x.q] = firme
		end
		C.sube += claves(t, { { -dur, 0 }, { -0.45, -1.9, "suave" }, { -0.12, -2.1 }, { 0.06, 2, "pasa" }, { 0.45, 1.4 }, { 0.95, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.45, -17, "suave" }, { -0.12, -19 }, { 0.06, 12, "pasa" }, { 0.45, 8 }, { 0.95, 0 } }), 0, 0))
		C.cuello = suma(C.cuello, gira(claves(t, { { -dur, 0 }, { -0.45, -10, "suave" }, { -0.12, -6 }, { 0.1, 18, "frena" }, { 0.95, 0 } }), 0, 0))
		C.tiembla = math.max(C.tiembla, claves(t, { { -0.45, 0 }, { -0.15, 0.5 }, { 0, 0 } }))
		C.brillo = math.max(C.brillo, claves(t, { { -dur, 0 }, { -0.1, 0.8 }, { 0.4, 0.4 }, { 0.9, 0 } }))
	end,
	marcas = {
		{ t = -1.1, haz = function(j: Jefe)
			sonar("viento", pecho(j), 0.8, 1.1)
		end },
		{ t = -0.45, haz = function(j: Jefe)
			local p = enPiso(j.centro.Position + j.centro.LookVector * 7)
			Pixel.polvo(p, 8, 1.6, 9, Pixel.ARENA)
			sonar("raspar", p, 0.7, 0.8)
		end },
		{ t = 0, haz = function(j: Jefe)
			local m = j.centro.LookVector
			local d = V(m.X, 0, m.Z).Unit
			local p = enPiso(j.centro.Position + d * 8)
			local lado = V(-d.Z, 0, d.X)
			for i = -2, 2 do
				Pixel.cubos(p + lado * (i * 9), 5, Pixel.ARENA, 26, 0.8, 0.8, { material = Enum.Material.SmoothPlastic, sube = 1.6 })
			end
			Pixel.polvo(p, 12, 2.4, 20, Pixel.ARENA)
			sonar("derrumbe", p, 1.1, 1.1)
			sonar("viento", p, 1.2, 1.2)
			Dibujo.sacudir(0.8, p)
		end },
	},
}

-- Sellos del juicio: cruza los cetros sobre el pecho con la cabeza baja y los abre de golpe; los sellos truenan uno tras otro.
local function tronar(j: Jefe, g: Gesto)
	local puntos, esperas = g.d.puntos, g.d.esperas
	if type(puntos) ~= "table" or type(esperas) ~= "table" then
		return
	end
	for i, p in puntos do
		if typeof(p) == "Vector3" and i <= 12 then
			Dibujo.espera(tonumber(esperas[i]) or 0, function()
				if not j.modelo.Parent then
					return
				end
				local q = enPiso(p)
				Pixel.columna(q, 5, 22, Pixel.VENENO, 0.45)
				Pixel.cubos(q, 4, Pixel.VENENO, 22, 0.6, 0.6)
				Vfx.piso("FxSelloMaldicion", q, 1, 3.4, 0.9, LLAMA, { entra = 0.1, gira = 4, brillo = 1.2, alfa = { 0.1, 0, 0.3, 1 } })
				if i % 2 == 1 then
					almas(q + ARRIBA * 2, 1, 2.6, 18)
				end
				if i <= 4 then -- una mano de momia sale con la columna
					Vfx.brota("ManoMomia", CFrame.new(q) * CFrame.Angles(0, i * 1.9, 0), 0.34, { entra = 0.1, queda = 0.5, calor = 0.06, sale = "hunde", desde = V(0.6, 0.05, 0.6) })
				end
				if i <= 2 or i % 2 == 0 then
					sonar("explosion", q, 1.5, 0.6)
					Dibujo.sacudir(0.4, q)
				end
			end)
		end
	end
end
acciones.sellos = {
	sigue = 1.9, entra = 0.2, sale = 0.45, convive = true,
	poner = function(_: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local cruzada = CFrame.new(-x.s * 2.8, 13 + x.s * 0.6, -5.8 - x.s * 0.6) * gira(-10, 0, x.s * 38)
			local abierta = CFrame.new(x.s * 18.5, 15, -1) * gira(4, 0, -x.s * 64)
			C[n] = claves(t, { { -dur, casa }, { -0.6, cruzada, "suave" }, { -0.1, cruzada * CFrame.new(0, 0, 0.5) }, { 0, abierta, "cae" }, { 1.25, abierta * gira(0, 0, x.s * 6) }, { 1.9, casa, "suave" } })
			C["firme" .. x.q] = claves(t, { { -dur, 0 }, { -0.7, 1 }, { 0.5, 1 }, { 1, 0.3 }, { 1.9, 0 } })
		end
		C.sube += claves(t, { { -dur, 0 }, { -0.6, -0.9, "suave" }, { -0.1, -1.1 }, { 0, 1.5, "cae" }, { 1.25, 1 }, { 1.9, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.6, -5, "suave" }, { -0.1, -7 }, { 0, 10, "cae" }, { 1.25, 6 }, { 1.9, 0 } }), 0, 0))
		C.cuello = suma(C.cuello, gira(claves(t, { { -dur, 0 }, { -0.6, -12, "suave" }, { -0.1, -14 }, { 0, 14, "cae" }, { 1.25, 8 }, { 1.9, 0 } }), 0, 0))
		C.brillo = math.max(C.brillo, claves(t, { { -dur, 0 }, { -0.1, 1, "acelera" }, { 0.2, 1 }, { 1.4, 0.3 }, { 1.9, 0 } }))
		C.tiembla = math.max(C.tiembla, claves(t, { { -0.6, 0 }, { -0.12, 0.6 }, { 0, 0 } }))
		C.tiras = claves(t, { { -0.1, 0 }, { 0, 1 }, { 1.9, 0 } })
	end,
	marcas = {
		{ t = -1.2, haz = function(j: Jefe)
			sonar("magia", pecho(j), 0.7, 1.1)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = pecho(j)
			Pixel.destello(p + j.suelo.LookVector * 4, 7, Pixel.VENENO, 0.25)
			sonar("trueno", p, 1.2, 0.9)
			tronar(j, g)
		end },
	},
}
-- Las tandas que siguen: ya tiene los brazos abiertos; sólo se le enciende el pecho.
acciones.sello = {
	sigue = 1, entra = 0.1, sale = 0.3, convive = true,
	poner = function(_: Jefe, C: Canales, t: number)
		C.brillo = math.max(C.brillo, claves(t, { { -0.3, 0 }, { 0, 1, "acelera" }, { 0.5, 0 } }))
	end,
	marcas = {
		{ t = 0, haz = tronar },
	},
}

-- Juicio del cráneo: se aleja, abre más la máscara, toma aire con la quijada caída y barre el piso con el rayo de la boca.
local function barre(g: Gesto, t: number): Vector3 -- por dónde va el barrido: el punto más lejano que quema
	local d = g.d
	local giro = Pixel.anguloDe(d :: any, math.max(0, t))
	return (CFrame.lookAlong(d.pos, d.dir) * CFrame.Angles(0, -math.rad(giro), 0)) * V(0, 0, -(d.r1 - 1.5))
end
local function juzga(g: Gesto): boolean
	local d = g.d
	return typeof(d.pos) == "Vector3" and typeof(d.dir) == "Vector3" and type(d.angulo) == "number" and type(d.dura) == "number" and type(d.sentido) == "number" and type(d.r1) == "number"
end
acciones.juicio = {
	sigue = 2.1, entra = 0.25, sale = 0.5, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		if not juzga(g) then
			return
		end
		local e: Suyo = j.propio
		local dur, barrido = g.dur, g.d.dura :: number
		local fin = enPiso(barre(g, t))
		local r = aqui(j, fin)
		local yaw = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -75, 75)
		local va = claves(t, { { -dur + 0.5, 0 }, { -0.3, 1, "suave" }, { barrido, 1 }, { barrido + 0.5, 0, "suave" } })
		C.abre += claves(t, { { -dur + 0.6, 0 }, { -0.2, 8, "frena" }, { barrido, 6 }, { barrido + 0.4, 0 } })
		C.quijada = claves(t, { { -dur + 0.6, C.quijada }, { -0.25, 34, "frena" }, { -0.1, 36 }, { 0, 30 }, { barrido, 30 }, { barrido + 0.15, 40 }, { barrido + 0.5, 22 } })
		C.llama = claves(t, { { -dur + 0.6, 1 }, { -0.1, 2, "acelera" }, { barrido, 1.9 }, { barrido + 0.3, 0.4 } })
		-- toma aire echando la cabeza atrás y la clava hacia donde empieza el rayo
		local pitch = claves(t, { { -dur + 0.5, 0 }, { -0.25, 17, "frena" }, { -0.12, 19 }, { 0, -14, "cae" }, { barrido, -14 }, { barrido + 0.2, -30, "acelera" }, { barrido + 0.5, -24 } })
		C.cuello = gira(pitch, yaw * 0.7 * va, 0)
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur + 0.5, 0 }, { -0.25, 9, "frena" }, { 0, -6, "cae" }, { 0.12, 7, "frena" }, { barrido, 6 }, { barrido + 0.5, 0 } }), yaw * 0.3 * va, 0))
		C.sube += claves(t, { { -dur + 0.5, 0 }, { -0.25, 1.7, "frena" }, { 0, 0.5, "cae" }, { barrido, 0.8 }, { barrido + 0.5, 0 } })
		C.tiembla = math.max(C.tiembla, if t > 0 and t < barrido then 0.3 else claves(t, { { -0.5, 0 }, { -0.12, 0.5 }, { 0, 0 } }))
		C.brillo = math.max(C.brillo, claves(t, { { -dur + 0.5, 0 }, { -0.05, 1, "acelera" }, { barrido, 0.9 }, { barrido + 0.3, 0 } }))
		C.cobra *= 1 - 0.5 * va
		for _, x in LADOS do -- se afianza: las manos abiertas a los lados, los cetros hacia atrás
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			C[n] = casa:Lerp(CFrame.new(x.s * 17, 8.5, 3.5) * gira(34, 0, -x.s * 30), va)
		end
		if t >= 0 and t <= barrido then
			local rayo: Pixel.Rayo = e.rayo or Pixel.rayo(1.3, 4.6, Pixel.VENENO, 3)
			if not e.rayo then
				e.rayo = rayo
				Dibujo.espera(barrido + 0.6, function() -- por si lo quitan del mundo a media acción
					if e.rayo == rayo then
						quitarRayo(e)
					end
				end)
			end
			local de = boca(j)
			rayo.poner(de, (fin - de).Unit, (fin - de).Magnitude)
			e.rayoHasta = j.reloj + 0.2
		elseif t > barrido then
			quitarRayo(e)
		end
	end,
	marcas = {
		{ t = -1, haz = function(j: Jefe)
			Pixel.juntar(function()
				return boca(j)
			end, 10, 26, Pixel.VENENO, 0.5, 0.85)
			sonar("succion", boca(j), 0.8, 1.2)
			for i = 0, 2 do -- la boca traga almas
				Dibujo.espera(i * 0.28, function()
					if not j.muerto and j.modelo.Parent then
						Vfx.junta(boca(j), 8 * j.k + 3, 5, if i % 2 == 0 then LLAMA else PALIDO, 0.28)
						Vfx.motas("FxCalavera", CFrame.new(boca(j)), { n = 2, color = LLAMA, color2 = PALIDO, area = V(9, 6, 9), tam = { 2.6, 1.6, 0 }, vida = { 0.3, 0.4 }, vel = { 0 }, alfa = { 1, 0.2, 0 }, brillo = 2.4, suma = 0.9 })
					end
				end)
			end
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = boca(j)
			Pixel.destello(p, 12, Pixel.VENENO, 0.3)
			Vfx.aro(p, j.centro.LookVector, 5, LLAMA, 0.3)
			if juzga(g) then -- el piso queda ardiendo por donde pasa el rayo
				local barrido, pasa, tic, van = g.d.dura :: number, 0, 0, 0
				Pixel.animar(function(dt: number)
					pasa += dt
					tic += dt
					if pasa > barrido or j.muerto or not j.modelo.Parent or (pasa > 0.2 and not (j.propio :: Suyo).rayo) then
						return false
					end
					if tic >= 0.11 then
						tic = 0
						van += 1
						local q = enPiso(barre(g, pasa))
						llamas(q + ARRIBA, 2, 3.2)
						if van % 3 == 1 then
							quemada(q, 4, 1.8)
							almas(q + ARRIBA * 2, 1, 2.2, 8)
						end
					end
					return true
				end)
			end
			sonar("trueno", p, 0.7, 1.4)
			sonar("zumbido", p, 0.6, 1.2)
			Dibujo.sacudir(1, p)
		end },
		{ t = 1.6, haz = function(j: Jefe)
			local p = boca(j)
			Pixel.polvo(p, 8, 1.4, 6, { C3("#3C5A32"), C3("#20301C") })
			sonar("soplo", p, 0.6, 1)
		end },
	},
}

-- Cerco de los cuatro: los vasos dejan de darle vueltas, caen en las esquinas de un cuadro alrededor de alguien, se unen con
-- rayos y él los junta apretando los cetros. Al chocar quedan tirados: se quedó sin ellos.
local function esquina(j: Jefe, g: Gesto, i: number, medio: number, alto: number, giro: CFrame): CFrame
	local c: Vector3 = g.d.centro
	return CFrame.new(V(c.X, j.suelo.Y + (4.45 + alto) * j.k, c.Z) + ESQUINAS[i] * medio) * giro
end
acciones.cerco = {
	sigue = 4.6, entra = 0.25, sale = 0.5, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local d = g.d
		if typeof(d.centro) ~= "Vector3" then
			return
		end
		local dur = g.dur
		local medio, quieto, cierra, juntos = tonumber(d.medio) or 14, tonumber(d.quieto) or 0.8, tonumber(d.cierra) or 1.5, tonumber(d.juntos) or 3
		local choca = quieto + cierra
		local lado = if t < quieto then medio elseif t < choca then medio - (medio - juntos) * (t - quieto) / cierra else juntos + 2.4 * Curva.frena(tramo(t, choca, choca + 0.35))
		local alto = claves(t, { { -dur, 12 }, { -0.4, 15, "suave" }, { -0.12, 15.6 }, { 0, 0, "cae" }, { 0.07, 0.7, "frena" }, { 0.16, 0, "acelera" } })
		if t > choca then -- rebotan y quedan de lado
			alto = 2.2 * math.sin(tramo(t, choca, choca + 0.4) * math.pi) - 1.3 * tramo(t, choca, choca + 0.4)
		end
		local tumba = Curva.frena(tramo(t, choca, choca + 0.4)) * 78
		for i = 1, 4 do
			C["vaso" .. i] = esquina(j, g, i, lado, alto, CFrame.Angles(0, (i - 1) * math.pi / 2, 0) * gira(tumba + math.sin(j.reloj * 40 + i) * (if t < -0.1 and t > -0.45 then 3 else 0), 0, 0))
		end
		C.vasos = claves(t, { { -dur, 0 }, { -0.55, 1, "suave" }, { 3.95, 1 }, { 4.6, 0, "suave" } })
		-- levanta las manos abiertas, las baja con los vasos y va juntando los cetros mientras el cerco se cierra
		local aprieta = tramo(t, quieto, choca)
		local va = claves(t, { { -dur, 0 }, { -dur + 0.35, 1, "suave" }, { choca + 0.2, 1 }, { choca + 0.7, 0, "suave" } })
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local arriba = CFrame.new(x.s * 17, 21, 1) * gira(10, 0, -x.s * 38)
			local abajo = CFrame.new(x.s * 16, 10, -3) * gira(-20, 0, -x.s * 30)
			local junta = CFrame.new(x.s * 4.2, 13, -7.5) * gira(-24, 0, x.s * 30)
			local pone = if t < quieto then claves(t, { { -dur, arriba }, { -0.12, arriba * CFrame.new(0, 0.6, 0) }, { 0, abajo, "cae" } }) else abajo:Lerp(junta, Curva.acelera(aprieta))
			C[n] = casa:Lerp(pone, va)
			C["firme" .. x.q] = va * (if t > -0.15 then 1 else 0.4)
		end
		C.sube += claves(t, { { -dur, 0 }, { -0.15, 1.2, "frena" }, { 0, -0.9, "cae" }, { quieto, -0.4 }, { choca, -1.2 }, { choca + 0.6, 0 } })
		C.cuerpo = suma(C.cuerpo, gira(claves(t, { { -dur, 0 }, { -0.15, 8, "frena" }, { 0, -9, "cae" }, { quieto, -6 }, { choca, -15, "acelera" }, { choca + 0.6, 0 } }), 0, 0))
		C.tiembla = math.max(C.tiembla, if t > quieto and t < choca then 0.15 + aprieta * 0.5 else 0)
		C.brillo = math.max(C.brillo, claves(t, { { -dur, 0 }, { 0, 0.7 }, { choca, 1 }, { choca + 0.4, 0 } }))
	end,
	marcas = {
		{ t = -1.1, haz = function(j: Jefe)
			sonar("ascenso", pecho(j), 0.8, 1)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local c, medio = g.d.centro, tonumber(g.d.medio) or 14
			if typeof(c) ~= "Vector3" then
				return
			end
			for _, x in ESQUINAS do
				local p = enPiso(c + x * medio)
				Pixel.polvo(p, 6, 1.8, 12, Pixel.ARENA)
				Pixel.cubos(p, 5, Pixel.ARENA, 18, 0.6, 0.6, { material = Enum.Material.SmoothPlastic })
			end
			sonar("golpazo", enPiso(c), 0.9, 1.3)
			sonar("rocas", enPiso(c), 1, 0.9)
			Dibujo.sacudir(0.9, enPiso(c))
		end },
		{ t = 0.1, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			quitarLazos(e)
			if j.fase ~= 2 or j.muerto then
				return
			end
			local lazos: { Part } = {}
			for i = 1, 8 do
				lazos[i] = Dibujo.parte(Enum.PartType.Block, V(0.4, 0.4, 1), CFrame.new(0, 4000, 0), if i <= 4 then Pixel.VENENO[1] else Pixel.VENENO[3], Enum.Material.Neon, if i <= 4 then 0 else 0.6)
			end
			local dura = (tonumber(g.d.quieto) or 0.8) + (tonumber(g.d.cierra) or 1.5) - 0.1
			e.lazos = lazos
			e.lazosHasta = j.reloj + dura
			Dibujo.espera(dura + 0.4, function() -- por si lo quitan del mundo a media acción
				for _, p in lazos do
					p:Destroy()
				end
			end)
			sonar("zumbido", enPiso(g.d.centro), 1.1, 1.1)
			-- cadenas de almas entre los vasos, una cortina baja y el centro que hierve
			local c: Vector3 = g.d.centro
			local medio, quieto, cierra, juntos = tonumber(g.d.medio) or 14, tonumber(g.d.quieto) or 0.8, tonumber(g.d.cierra) or 1.5, tonumber(g.d.juntos) or 3
			local pasa, cuenta, tic = 0.1, 0, 0
			Vfx.motas("FxLlamarada", CFrame.new(enPiso(c) + ARRIBA), { cada = 9, dura = dura, color = LLAMA, color2 = PALIDO, area = V(juntos * 2, 0.5, juntos * 2), tam = { 2, 3.6, 2.4 }, vida = { 0.35, 0.6 }, vel = { 4, 10 }, abre = 20, sube = 8, alfa = { 0, 0.1, 1 }, giro = { -25, 25 }, brillo = 2, suma = 0.8 })
			Vfx.piso("FxSelloMaldicion", enPiso(c), 1, juntos * 1.6, dura, LLAMA, { entra = 0.3, gira = 3, brillo = 1.6, alfa = { 0, 0.2, 0.3, 0.3, 1 } })
			Pixel.animar(function(dt: number)
				pasa += dt
				tic += dt
				if e.lazos ~= lazos or j.muerto or not j.modelo.Parent or pasa > dura then
					return false
				end
				if tic < 0.13 then
					return true
				end
				tic = 0
				cuenta += 1
				local lado = if pasa < quieto then medio else medio - (medio - juntos) * math.min(1, (pasa - quieto) / cierra)
				for i = 1, 4 do
					local a, b = enPiso(c + ESQUINAS[i] * lado), enPiso(c + ESQUINAS[i % 4 + 1] * lado)
					Vfx.raya("FxCintaEnergia", a + ARRIBA * 4.6, b + ARRIBA * 4.6, 2.6, LLAMA, 0.17, { entra = 0.03, veces = 3, corre = 5, brillo = 1.9, color2 = FONDO })
					if cuenta % 2 == 0 then
						Vfx.raya("FxCintaSombra", a + ARRIBA * 1.6, b + ARRIBA * 1.6, 3.6, FONDO, 0.3, { entra = 0.03, veces = 2, corre = 2, brillo = 1, suma = 0.2, color2 = LLAMA })
					end
					if cuenta % 4 == i % 4 then
						almas((a + b) / 2 + ARRIBA * 4, 1, 2.4, 6)
					end
				end
				return true
			end)
		end },
		{ t = 0.8, haz = function(_: Jefe, g: Gesto)
			sonar("raspar", enPiso(g.d.centro), 0.6, 1.2)
		end },
		{ t = 2.3, haz = function(_: Jefe, g: Gesto)
			local c = g.d.centro
			if typeof(c) ~= "Vector3" then
				return
			end
			local p = enPiso(c) + V(0, 3, 0)
			Pixel.destello(p, 16, Pixel.VENENO, 0.35)
			Pixel.cubos(p, 22, Pixel.VENENO, 30, 0.7, 0.8)
			Vfx.motas("FxCalavera", CFrame.new(p + ARRIBA * 3), { n = 1, color = LLAMA, color2 = PALIDO, tam = { 7, 13, 15 }, vida = { 0.6 }, vel = { 3 }, alfa = { 0, 0, 0.2, 1 }, brillo = 2.6, suma = 0.9, z = 1 })
			llamas(enPiso(c) + ARRIBA, 10, 5)
			almas(p, 5, 3, 22)
			quemada(enPiso(c), 10, 1.6)
			Vfx.piso("FxAro", enPiso(c), 2, 14, 0.45, PALIDO, { brillo = 1.8 })
			Pixel.cuadros(enPiso(c), 22, Pixel.VENENO, 0.6)
			sonar("choque", p, 0.7, 1.4)
			sonar("explosion", p, 1.2, 0.9)
			Dibujo.sacudir(1, p)
		end },
	},
}

-- Mordida de la cobra: se echa atrás, se queda quieta un instante y tira el mordisco; el veneno cae donde apuntó.
acciones.mordida = {
	sigue = 0.45, entra = 0.1, sale = 0.3, convive = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local p = g.d.punto
		if typeof(p) == "Vector3" then
			local r = aqui(j, p)
			C.cobraY = math.clamp(math.deg(math.atan2(-r.X, -r.Z)), -70, 70) * claves(t, { { -g.dur, 0 }, { -0.3, 1, "suave" }, { 0.2, 1 }, { 0.45, 0 } })
		end
		C.muerde = claves(t, { { -g.dur, 0 }, { -0.2, -1, "frena" }, { -0.1, -1.08 }, { 0, 1, "cae" }, { 0.1, 0.9 }, { 0.45, 0, "suave" } })
		C.cobra = 1
	end,
	marcas = {
		{ t = -0.5, haz = function(j: Jefe)
			sonar("chillido", boca(j), 1.8, 0.45)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = g.d.punto
			if typeof(p) ~= "Vector3" or j.fase ~= 2 then
				return
			end
			local de, a = Marioneta.lugar(j, "CobraCabeza", V(-1, 22.4, -8.6)), enPiso(p)
			local largo = (a - de).Magnitude
			if largo > 1 then
				local cf = CFrame.lookAt((de + a) / 2, a)
				Dibujo.desvanecer(Dibujo.parte(Enum.PartType.Block, V(0.35, 0.35, largo), cf, Pixel.VENENO[1], Enum.Material.Neon, 0), 0.16, { Size = V(0.05, 0.05, largo) })
				Dibujo.desvanecer(Dibujo.parte(Enum.PartType.Block, V(0.9, 0.9, largo), cf, Pixel.VENENO[3], Enum.Material.Neon, 0.5), 0.2, { Size = V(0.1, 0.1, largo) })
			end
			Pixel.cubos(a, 8, Pixel.VENENO, 16, 0.5, 0.5)
			local q = a + ARRIBA * 2.5 -- dos colmillos
			Vfx.corte(q, 8, 76, PALIDO, 0.2)
			Vfx.corte(q, 8, 104, PALIDO, 0.2)
			Vfx.corte(q, 11, 90, LLAMA, 0.26)
			Vfx.estrella(q, 4, PALIDO, 0.16)
			llamas(a + ARRIBA, 3, 2.6)
			sonar("tajo", a, 1.4, 0.8)
		end },
	},
}

-- La máscara se parte. Antes, silencio: se queda quieto, se apaga a parpadeos y una grieta de luz le sube por la cara.
-- Luego las mitades se abren de golpe, la barba cae, el cráneo se asoma, se le encienden los ojos, la cobra despierta y los
-- vasos salen de la arena. Al final ruge.
acciones.fase = {
	sigue = 2.6, entra = 0.3, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local dur = g.dur
		local ruge = tonumber(g.d.ruge) or 1.9
		local quieto = claves(t, { { -dur, 0 }, { -dur + 0.3, 1, "suave" }, { 0, 1 }, { 0.3, 0 } })
		-- en el silencio deja de mecerse: sólo le tiembla la cabeza
		C.sube = C.sube + (FLOTA - 0.4 - C.sube) * quieto + claves(t, { { 0, 0 }, { 0.12, 1.6, "frena" }, { 0.8, 0.8 }, { ruge - 0.35, 2.4, "frena" }, { ruge, 0.6, "cae" }, { ruge + 0.6, 0 } })
		C.corre *= 1 - quieto
		C.cuerpo = C.cuerpo:Lerp(gira(-8, 0, 0), quieto) * gira(claves(t, { { 0, 0 }, { 0.1, 13, "frena" }, { 0.9, 6 }, { ruge - 0.35, 16, "frena" }, { ruge, -14, "cae" }, { ruge + 0.5, -10 }, { ruge + 0.7, 0 } }), 0, 0)
		C.cuello = C.cuello:Lerp(gira(-16, 0, 0), quieto) * gira(claves(t, { { 0, 0 }, { 0.1, 22, "frena" }, { 0.9, 4 }, { ruge - 0.35, 26, "frena" }, { ruge, -12, "cae" }, { ruge + 0.5, -8 }, { ruge + 0.7, 0 } }), 0, 0)
		C.tiembla = claves(t, { { -dur, 0 }, { -0.1, 0.55, "acelera" }, { 0, 1.4 }, { 0.35, 0 }, { ruge, 0 }, { ruge + 0.05, 1.2 }, { ruge + 0.6, 0 } })
		C.apaga = if t < 0 then (if math.sin(j.reloj * 31) > 0.2 - (t + dur) * 0.6 then 0.85 else 0.2) * quieto else 0
		C.brillo = claves(t, { { -0.05, 0 }, { 0, 1 }, { 0.6, 0.4 }, { ruge, 1, "acelera" }, { ruge + 0.6, 0 } })
		C.abre = claves(t, { { -0.02, 0 }, { 0.09, 36, "frena" }, { 0.3, 26, "suave" }, { 0.5, 28 }, { ruge - 0.3, 28 }, { ruge, 35, "cae" }, { ruge + 0.6, 28 } })
		C.sale = claves(t, { { 0.1, 0 }, { 0.55, 1, "pasa" } })
		C.quijada = claves(t, { { 0.4, 0 }, { 0.7, 10 }, { ruge - 0.3, 4 }, { ruge, 40, "cae" }, { ruge + 0.5, 36 }, { ruge + 0.7, 8 } })
		C.llama = claves(t, { { 0.35, 0 }, { 0.5, 1.9, "frena" }, { 0.8, 1 }, { ruge, 2, "acelera" }, { ruge + 0.6, 1 } })
		C.cobra = claves(t, { { 0.5, 0 }, { 1.1, 1, "pasa" } })
		C.costillas = claves(t, { { 0.2, 0 }, { 0.6, 1, "pasa" }, { ruge + 0.2, 1 }, { ruge + 0.6, 0 } })
		C.late = C.costillas
		C.orbita = claves(t, { { 0.4, 9 }, { 1.6, C.orbita, "frena" } })
		C.vasoY = claves(t, { { 0.4, -7 }, { 1.5, C.vasoY, "pasa" } })
		for _, x in LADOS do
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			local caida = CFrame.new(x.s * 11.5, 7.6, -1) * gira(-6, 0, x.s * 5)
			local abierta = CFrame.new(x.s * 20, 16, 3) * gira(14, 0, -x.s * 52)
			local grita = CFrame.new(x.s * 18, 11, -5) * gira(-34, 0, -x.s * 44)
			C[n] = claves(t, { { -dur, casa }, { -dur + 0.4, caida, "suave" }, { 0, caida }, { 0.12, abierta, "frena" }, { 0.9, casa, "suave" }, { ruge - 0.35, abierta, "suave" }, { ruge, grita, "cae" }, { ruge + 0.5, grita }, { ruge + 0.7, casa } })
			C["firme" .. x.q] = claves(t, { { ruge - 0.2, 0 }, { ruge - 0.05, 1 }, { ruge + 0.4, 1 }, { ruge + 0.7, 0 } })
		end
	end,
	marcas = {
		{ t = -1.15, haz = function(j: Jefe, g: Gesto)
			local e: Suyo = j.propio
			limpiar(e)
			local p = Marioneta.lugar(j, "Collar", V(0, 15, -7))
			Cine.oscurecer(p, C3("#4DFF5A"), g.dur + 0.3)
			sonar("latido", p, 0.6, 1.3)
			-- la grieta: una raya de luz que sube de la barbilla a la frente
			local raya = Dibujo.parte(Enum.PartType.Block, V(0.3, 0.2, 0.3), CFrame.new(0, 4000, 0), CLARO, Enum.Material.Neon, 0)
			e.grieta = raya
			local sube = 0
			Pixel.animar(function(dt: number)
				sube += dt
				if e.grieta ~= raya or not j.modelo.Parent then
					raya:Destroy()
					return false
				end
				local alto = math.min(1, sube / (g.dur - 0.15)) * 11.5 * j.k
				local collar = j.marcos.Collar or j.suelo
				raya.Size = V(0.32, math.max(0.2, alto), 0.4)
				raya.CFrame = collar * CFrame.new(V(0, 11.2, -7.9) * j.k + V(0, alto / 2, 0))
				return true
			end)
		end },
		{ t = -0.6, haz = function(j: Jefe)
			sonar("latido", pecho(j), 0.7, 1.5)
			sonar("rocas", pecho(j), 1.4, 0.5)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			limpiar(e)
			local cara = Marioneta.lugar(j, "Collar", V(0, 16, -7))
			Pixel.trozos(Marioneta.sueltos(j, { "Barba" }, 9), 1.8, function(q, tam)
				Pixel.polvo(q, 4, tam * 0.8, 8, Pixel.ARENA)
				Pixel.cubos(q, 5, Pixel.ORO, 12, 0.4, 0.5, { material = Enum.Material.SmoothPlastic })
				sonar("rocas", q, 1.5, 0.5)
			end)
			Marioneta.fase(j, 2)
			Cine.impacto(cara, VIVO)
			Pixel.destello(cara, 22, Pixel.VENENO, 0.35)
			Pixel.cubos(cara, 26, Pixel.ORO, 34, 0.8, 1.1, { material = Enum.Material.SmoothPlastic })
			local pie = enPiso(j.suelo.Position)
			Vfx.corte(cara, 30, 90, PALIDO, 0.3)
			Vfx.espiral(pie, 14 * j.k, 9 * j.k, 26 * j.k, 3, 7, C3("#C48C3C"), ORO, 0.5, { entra = 0.3, queda = 1.2, suma = 0.15 })
			Vfx.espiral(pie, 10 * j.k, 6 * j.k, 22 * j.k, 2, 3, LLAMA, FONDO, 0.5, { entra = 0.3, queda = 1 })
			arenal(pie + ARRIBA, 8, 9)
			almas(cara, 6, 3.4, 26)
			Pixel.cubos(cara, 16, Pixel.VENENO, 28, 0.6, 0.9)
			sonar("choque", cara, 0.6, 1.5)
			sonar("derrumbe", cara, 1.2, 1.1)
			sonar("huesos", cara, 0.8, 1.2)
			Dibujo.sacudir(1.3, cara)
		end },
		{ t = 0.4, haz = function(j: Jefe)
			local p = boca(j) + V(0, 3.5, 0) * j.k
			Pixel.cubos(p, 10, Pixel.VENENO, 14, 0.5, 0.6, { sube = 1.6 })
			sonar("magia", p, 1.3, 1)
			-- los vasos salen de la arena
			for i = 1, 4 do
				local a = math.pi / 4 + (i - 1) * math.pi / 2 + j.reloj * PI2 / 12
				local q = enPiso(j.suelo.Position + V(math.sin(a), 0, -math.cos(a)) * 10 * j.k)
				Pixel.polvo(q, 5, 1.6, 9, Pixel.ARENA)
				Pixel.cubos(q, 4, Pixel.ARENA, 16, 0.6, 0.7, { material = Enum.Material.SmoothPlastic })
			end
			sonar("rocas", enPiso(j.suelo.Position), 0.8, 0.9)
		end },
		{ t = 1.9, haz = function(j: Jefe)
			local p = boca(j)
			Pixel.destello(p, 18, Pixel.VENENO, 0.4)
			Pixel.cubos(p, 20, Pixel.VENENO, 36, 0.7, 0.9, { hacia = j.suelo.LookVector, abre = 0.6 })
			Vfx.aro(p, j.suelo.LookVector, 8, LLAMA, 0.4)
			Vfx.aro(p + j.suelo.LookVector * 3, j.suelo.LookVector, 12, PALIDO, 0.5)
			Vfx.motas("FxCalavera", Vfx.hacia(p, j.suelo.LookVector), { n = 6, color = LLAMA, color2 = PALIDO, tam = { 2, 3.4, 3.8 }, vida = { 0.5, 0.9 }, vel = { 18, 34 }, abre = 28, freno = 1.5, alfa = { 0, 0, 0.3, 1 }, brillo = 2.4, suma = 0.9 })
			Pixel.cuadros(enPiso(p), 40, Pixel.VENENO, 0.8)
			sonar("rugido", p, 0.42, 1.7)
			sonar("leon", p, 0.5, 1.1)
			sonar("trueno", p, 0.6, 1.2)
			Dibujo.sacudir(1.5, p)
		end },
	},
}

-- Su final: suelta los cetros, se le apagan los ojos, la quijada cuelga, la cobra se vence, los vasos revientan uno por uno
-- y el corazón late cada vez más lento y más blanco. Al último latido la máscara se cierra de golpe.
local ULTIMOS = { -2.3, -1.75, -1.1, -0.35 }
local function romper(j: Jefe, nombres: { string }, fuerza: number, vida: number)
	Pixel.trozos(Marioneta.sueltos(j, nombres, fuerza), vida, function(q, tam)
		Pixel.polvo(q, 3, tam * 0.8, 7, Pixel.ARENA)
	end)
	for _, z in j.piezas do
		if table.find(nombres, z.de) then
			z.p:Destroy()
		end
	end
end
acciones.muerte = {
	sigue = 1, entra = 0.25,
	poner = function(j: Jefe, C: Canales, t: number)
		local golpe = 0
		for _, l in ULTIMOS do
			if t >= l then
				golpe = math.exp(-(t - l) * 6)
			end
		end
		local lleva = tramo(t, -2.7, -0.3)
		local cierra = Curva.cae(tramo(t, -0.22, -0.06))
		C.sube = FLOTA + 1 - Curva.suave(lleva) * 3.2 + golpe * 0.5
		C.corre = Vector3.zero
		C.cuerpo = gira(claves(t, { { -2.7, 0 }, { -2.5, 16, "frena" }, { -1.8, 4, "suave" }, { -0.3, -12, "suave" }, { -0.06, -17, "acelera" } }), math.sin(j.reloj * 1.7) * 6 * lleva, math.sin(j.reloj * 2.3) * 4 * lleva + lleva * 6)
		C.cuello = gira(claves(t, { { -2.7, 0 }, { -2.5, 24, "frena" }, { -1.6, -6, "suave" }, { -0.3, -14, "suave" }, { -0.06, -20, "acelera" } }), math.sin(j.reloj * 1.3) * 9 * lleva, lleva * 7)
		C.abre = (if j.fase == 2 then 28 + lleva * 6 else lleva * 9) * (1 - cierra)
		C.sale = (if j.fase == 2 then 1 else 0) * (1 - cierra)
		C.quijada = (if j.fase == 2 then 12 + lleva * 30 else 0) * (1 - cierra)
		C.llama = math.max(0, 1 - tramo(t, -2.6, -1.3) * 1.2) * (if math.sin(j.reloj * 37) > 0 then 1 else 0.5)
		C.cobra = if j.fase == 2 then 1 - 2 * Curva.suave(tramo(t, -2.2, -1.2)) else 0
		C.costillas = Curva.pasa(tramo(t, -2.6, -2.2))
		C.late = C.costillas * (0.6 + golpe * 0.6)
		C.blanco = lleva
		C.brillo = golpe
		C.apaga = 0.2 + lleva * 0.75
		C.tiembla = golpe * 0.8 + lleva * 0.3
		C.escombro = 1 + lleva * 3
		C.dedosD, C.dedosI = tramo(t, -2.45, -2.2), tramo(t, -2.3, -2.05)
		C.orbita, C.vasoY = C.orbita + lleva * 3, C.vasoY - lleva * 4
		for _, x in LADOS do -- sin los cetros, las manos se vencen hasta el piso
			local n = "mano" .. x.q
			local casa: CFrame = C[n]
			C[n] = casa:Lerp(CFrame.new(x.s * 14, 3.2, -4) * gira(-70, x.s * 20, x.s * 30), Curva.suave(tramo(t, -2.3 - x.s * 0.1, -0.9)))
		end
	end,
	marcas = {
		{ t = -2.7, haz = function(j: Jefe)
			local e: Suyo = j.propio
			limpiar(e)
			local p = pecho(j)
			Cine.oscurecer(p, C3("#4DFF5A"), 2.8)
			sonar("rugido", p, 0.6, 1.4)
			sonar("huesos", p, 0.7, 1.1)
			if e.arena then
				e.arena.Rate = 40
			end
			for i, l in ULTIMOS do
				Dibujo.espera(2.7 + l, function()
					if not j.modelo.Parent then
						return
					end
					local c = pecho(j)
					sonar("latido", c, 0.85 - i * 0.09, 1.7)
					Pixel.cuadros(enPiso(c), 12 + i * 4, Pixel.VENENO, 0.5)
					Pixel.cubos(c, 6, { BLANCO, CLARO }, 12, 0.5, 0.7)
					Dibujo.sacudir(0.3 + i * 0.1, c)
				end)
			end
			if j.fase == 2 then -- los vasos se quiebran uno por uno
				for i = 1, 4 do
					Dibujo.espera(0.75 + i * 0.36, function()
						if not j.modelo.Parent then
							return
						end
						local q = (j.marcos["Canopo" .. i] or j.suelo) * (V(ESQUINAS[i].X * 10.5, 6, ESQUINAS[i].Z * 10.5) * j.k)
						Pixel.cubos(q, 12, Pixel.ARENA, 22, 0.8, 0.9, { material = Enum.Material.SmoothPlastic })
						Pixel.cubos(q, 6, Pixel.VENENO, 18, 0.5, 0.8)
						Pixel.polvo(q, 5, 1.6, 8, Pixel.ARENA)
						sonar("rocas", q, 1.3, 0.9)
						for _, z in j.piezas do
							if z.de == "Canopo" .. i then
								z.p:Destroy()
							end
						end
					end)
				end
			end
		end },
		{ t = -2.3, haz = function(j: Jefe)
			romper(j, { "Cayado" }, 5, 2)
			sonar("acero", pecho(j), 0.9, 0.9)
		end },
		{ t = -2.1, haz = function(j: Jefe)
			romper(j, { "Mayal", "Tira1", "Tira2", "Tira3" }, 5, 2)
			sonar("cadenas", pecho(j), 0.8, 0.9)
		end },
		{ t = -1.3, haz = function(j: Jefe)
			if j.fase == 2 then
				local p = boca(j) + V(0, 3.5, 0) * j.k
				Pixel.polvo(p, 6, 1.2, 5, { C3("#3C5A32"), C3("#20301C") })
				sonar("soplo", p, 0.5, 1)
				for _, z in j.piezas do
					if z.de == "LlamaD" or z.de == "LlamaI" then
						z.p:Destroy()
					end
				end
			end
		end },
		{ t = -0.08, haz = function(j: Jefe)
			local p = Marioneta.lugar(j, "Collar", V(0, 16, -7))
			Pixel.destello(p, 10, { BLANCO, CLARO, VIVO }, 0.25)
			Pixel.cubos(p, 12, Pixel.ORO, 20, 0.6, 0.8, { material = Enum.Material.SmoothPlastic })
			sonar("choque", p, 1.1, 1.4)
			Dibujo.sacudir(0.9, p)
		end },
	},
}

local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	local ojo = e.ojo
	if ojo then -- en la máscara la cobra es un adorno de oro; despierta con el cráneo
		ojo.Color = if n == 2 then C3(LIMA) else APAGADO
		ojo.Material = if n == 2 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

-- Se vuelve arena de abajo hacia arriba. Encima del montón queda el corazón, ya de piedra.
local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	limpiar(e)
	if e.arena then
		e.arena.Enabled = false
	end
	if e.luz then
		e.luz.Brightness = 0
	end
	local base = enPiso(j.suelo.Position)
	local corazon: { BasePart }, resto: { BasePart } = {}, {}
	for _, z in j.piezas do
		if z.p.Parent then
			table.insert(if z.de == "Corazon" then corazon else resto, z.p)
		end
	end
	table.sort(resto, function(a: BasePart, b: BasePart)
		return a.Position.Y < b.Position.Y
	end)
	local desde: { CFrame } = {}
	for i, p in corazon do
		p.Color, p.Material = PIEDRA, Enum.Material.Slate
		desde[i] = p.CFrame
	end
	local hasta = CFrame.new(base + V(0, 2.6, 0)) * CFrame.Angles(0.3, 0.6, 0.2)
	local LADOS_MONTON = { V(11, 1.1, 10), V(7.5, 1.3, 7), V(4.4, 1.2, 4.6) }
	local monton: { Part } = {}
	for i in LADOS_MONTON do
		monton[i] = Dibujo.parte(Enum.PartType.Block, V(0.5, 0.2, 0.5), CFrame.new(base), Pixel.ARENA[1 + i], Enum.Material.Sand, 0)
	end
	local DURA, QUEDA = 1.9, 2.4
	local t, van, suena = 0, 0, 0
	sonar("viento", base, 0.6, 1.4)
	sonar("derrumbe", base, 1.3, 0.8)
	-- el viento se lo lleva: velos de arena que salen de él y un remolino que se apaga
	local viento = j.suelo.RightVector
	Vfx.motas("FxArena", Vfx.hacia(base + ARRIBA * 9, viento + ARRIBA * 0.2), { cada = 12, dura = DURA, color = ARENA, area = V(9, 14, 9), tam = { 4, 8, 10 }, vida = { 0.8, 1.3 }, vel = { 8, 18 }, abre = 16, alfa = { 0.2, 0.4, 1 }, giro = { 0, 360 }, brillo = 1.2, suma = 0.12 })
	Vfx.espiral(base, 9, 3, 20, 2, 6, C3("#C48C3C"), ORO, 0.6, { entra = 0.5, queda = DURA - 1, suma = 0.15 })
	for i = 0, 2 do
		Dibujo.espera(0.3 + i * 0.5, function()
			local de = base + ARRIBA * (14 - i * 4)
			Vfx.cinta("FxCintaArena", { de, de + viento * 9 + ARRIBA * 2, de + viento * 22 + ARRIBA * 5 }, 6, ARENA, 0.8, { entra = 0.5, brillo = 1.3, suma = 0.2, color2 = ORO })
			almas(de, 1, 3, 8)
		end)
	end
	Pixel.animar(function(dt: number)
		t += dt
		local f = math.min(1, t / DURA)
		local quedan = math.floor(#resto * f)
		while van < quedan do
			van += 1
			local p = resto[van]
			if van % 2 == 0 then
				Pixel.cubos(p.Position, 2, Pixel.ARENA, 7, math.clamp(p.Size.Magnitude * 0.16, 0.5, 1.3), 0.8, { material = Enum.Material.Sand, cae = 60, sube = 0.3 })
			end
			p:Destroy()
		end
		suena += dt
		if suena > 0.3 and f < 1 then
			suena = 0
			Pixel.polvo(base, 4, 2.2, 9, Pixel.ARENA)
		end
		for i, m in monton do
			local lado = LADOS_MONTON[i]
			local alto = lado.Y * i * f
			m.Size = V(lado.X * (0.3 + 0.7 * f), math.max(0.2, alto), lado.Z * (0.3 + 0.7 * f))
			m.CFrame = CFrame.new(base.X + i * 0.5 - 1, PISO + alto / 2, base.Z + 0.4 * i - 0.8) * CFrame.Angles(0, i * 0.5, 0)
		end
		local cae = Curva.acelera(f)
		for i, p in corazon do
			p.CFrame = desde[i]:Lerp(hasta * desde[1]:ToObjectSpace(desde[i]), cae)
		end
		if t < DURA + QUEDA then
			return true
		end
		for _, m in monton do
			Dibujo.desvanecer(m, 0.8)
		end
		for _, p in corazon do
			Dibujo.animar(p, 0.8, { Transparency = 1 })
		end
		Dibujo.espera(0.9, function()
			j.modelo:Destroy()
		end)
		return false
	end)
	Dibujo.espera(DURA, function()
		Pixel.cuadros(base, 30, Pixel.ARENA, 0.9)
		sonar("golpe", base, 0.6, 1)
	end)
	Dibujo.espera(0.7, function()
		Dibujo.sonido("victoria", nil, 0.9)
	end)
end

local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 4,
	estampas = { VENENO = "Maldicion", ARENA = "Arco", ORO = "Arco", PELIGRO = "Maldicion" },
	usa = { kits = { "PoderFaraon", "PoderFenix" }, dibujos = { "FxCalavera", "FxEscarabajo", "FxArena", "FxLlamarada", "FxCintaArena", "FxCintaSombra", "FxSelloMaldicion" } },
}
return Guion
