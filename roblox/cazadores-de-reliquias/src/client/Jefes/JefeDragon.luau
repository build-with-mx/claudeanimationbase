--!strict
-- El Dragón de Jade: la estatua del templo que despertó. Un gato enorme con cuello y cola de serpiente: el peso va en la cadera y
-- los hombros, y lo demás llega después.
-- Casi nada se mueve aquí por giros sueltos. El guion dice dónde va el cuerpo (qué tan alto, cuánto se alza o se ladea), dónde va
-- la cabeza y hacia dónde mira, dónde va la maza de la cola y dónde pisa cada pata; de ahí salen las posturas:
--  · las patas son dos huesos que llegan a un punto del piso. Cada una se queda clavada en su lugar del mundo hasta que el cuerpo se
--    aleja; entonces se levanta y pisa adelante, en diagonal (mano izquierda con pata derecha);
--  · el cuello y la cola son cadenas que llegan a donde se les pide; su punta va con resorte, así que se pasan y regresan.
-- Las medidas van en studs como se esculpió (39.4 hasta los cuernos), desde el centro de su cuerpo en el piso; su frente es -Z y
-- su derecha +X.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Vfx = require(Raiz:WaitForChild("Vfx"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))
local Jade = require(Raiz:WaitForChild("Jade"))
local Paisaje = require(Raiz:WaitForChild("Paisaje"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva, mezclar = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva, Marioneta.mezclar
local CERO, ARRIBA, EQUIS = Vector3.zero, V(0, 1, 0), V(1, 0, 0)
local rad, clamp, sin = math.rad, math.clamp, math.sin
local AZAR = Dibujo.azar

-- su luz: de jade mientras es estatua; al romperse, la violeta con que se esculpió
local APAGADA, BLANCA = C3("#10302A"), C3("#FFFFFF")
local VERDE, VERDE_CLARA = C3("#3DF0B0"), C3("#D8FFF0")
local PIEDRA: Pixel.Colores = { C3("#7FD6B4"), C3("#3E9E80"), C3("#1F6E5A"), C3("#0F4A3C") }
local TELA: Pixel.Colores = { C3("#9A5CC8"), C3("#6A3A94"), C3("#44245F"), C3("#E8B84A") }

-- dónde quedan algunas cosas en la escultura
local BOCA = V(0, 22.9, -25.5) -- entre los colmillos
local NARIZ = V(0, 25.2, -27)
local MAZA = V(-1.2, 15.4, 29.4) -- el centro de la maza de la cola
local CAB = V(0, 27.6, -12.2) -- donde lleva la cabeza (su nuca) cuando nada más mira
local MAZA_QUIETA = V(-5, 12.5, 27)
local CUELLO = { "Cuello1", "Cuello2", "Cuello3", "Cuello4" }
local COLA = { "Cola1", "Cola2", "Cola3", "Cola4", "Cola5" }
local PRIMERA = { "PlacaPecho", "TejaHombros", "TejaLomo", "TejaCadera", "EstandarteD1", "EstandarteD2", "EstandarteD3", "EstandarteI1", "EstandarteI2", "EstandarteI3" }
local PANZA = 6.4 -- cuánto baja la cadera para quedar echado
local CIELO = 58 -- más arriba de esto ya no se le ve
local LEJOS = 900

local function plano(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function unidad(v: Vector3, si: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else si
end
local function vibra(t: number, cuanto: number, apaga: number, ritmo: number): number
	return if t <= 0 then 0 else cuanto * math.exp(-t * apaga) * sin(t * ritmo)
end
local function pon(C: Canales, nombre: string, valor: any, w: number)
	C[nombre] = if w >= 1 then valor elseif w <= 0 then C[nombre] else mezclar(C[nombre], valor, w)
end
local function mas(C: Canales, nombre: string, valor: any)
	C[nombre] += valor
end

-- Un hueso: va de su articulación a la siguiente. `inv` deshace cómo quedó al esculpirlo.
type Hueso = { n: string, inv: CFrame, largo: number }
-- Una pata: dos huesos y la garra, que siempre queda plana. `p` es donde pisa, en el mundo.
type Pata = {
	del: boolean, lado: number, a: Hueso, b: Hueso, garra: string, raiz: Vector3, alto: number, -- `raiz`: su hombro o su muslo, visto desde el pecho o la cadera
	casa: Vector3, p: Vector3, mira: Vector3, pisa: boolean, u: number, de: Vector3, tarda: number, antes: Vector3, vel: Vector3, quieta: number, sube: number,
	mano: Vector3, -- dónde quedó su muñeca en este cuadro
}
type Grupo = { partes: { BasePart }, clara: boolean, q: number, sitio: number, que: string } -- `sitio`: de 0, la cola, a 1, los ojos
type Suyo = {
	raiz: Instance?, busca: number, de: { [string]: { BasePart } }, claras: { [BasePart]: number }, ocultas: { [string]: boolean },
	luz: { [string]: Grupo }, matiz: number, brillos: { [string]: number },
	pv: { [string]: Vector3 }, patas: { Pata }, cuello: { Hueso }, cola: { Hueso }, largoCuello: number,
	pc: { Vector3 }, pk: { Vector3 }, -- los nudos del cuello y de la cola
	despierto: boolean, visto: number, antesGesto: Gesto?, mira: Vector3, parpadea: number, parpado: number, rasca: number, rascando: number,
	sacude: number, hunde: number, paso: number, tieso: boolean, enAire: boolean, plantado: boolean,
	cabezaEn: Vector3, bocaEn: Vector3, pechoEn: CFrame, caderaEn: CFrame, mazaEn: Vector3,
	-- lo que tiene vivo: se pide cada cuadro y, si un cuadro no se pide, se quita
	soplo: Jade.Soplo?, soploA: Vector3?, soploB: Vector3?, carga: Jade.Carga?, cargaEn: Vector3?, cargaF: number, sombra: Jade.Sombra?, aura: Jade.Carga?,
	-- la perla cuando anda suelta
	caza: boolean, perlaEn: Vector3?, perlaVa: number, perlaQuieta: number, perlaAntes: Vector3, rajada: number,
	cambiando: boolean, rotas: { [string]: boolean },
	latido: number, vigila: boolean, muriendo: boolean, dt: number, vela: number, vivo: number, pisaT: number, antesCab: Vector3,
}

local function tonoDe(j: Jefe): string
	return if j.fase == 2 then "DRAGON" else "JADE"
end
local function coloresDe(j: Jefe): Pixel.Colores
	return if j.fase == 2 then Pixel.DRAGON else Pixel.JADE
end

local function hueso(pv: { [string]: Vector3 }, n: string, hasta: Vector3): Hueso
	local eje = hasta - pv[n]
	local d = unidad(eje, ARRIBA)
	return { n = n, inv = CFrame.lookAt(CERO, d, EQUIS:Cross(d)):Inverse(), largo = math.max(eje.Magnitude, 0.1) }
end
-- Pone un hueso de `a` hacia `dir`; `der` es hacia donde queda su costado derecho.
local function tiende(j: Jefe, h: Hueso, a: Vector3, dir: Vector3, der: Vector3)
	local arriba = der:Cross(dir)
	j.libre[h.n] = CFrame.lookAt(a, a + dir, if arriba.Magnitude > 0.01 then arriba else ARRIBA) * h.inv
end

local function nuevo(j: Jefe): Suyo
	local k = j.k
	local pv: { [string]: Vector3 } = setmetatable({}, { __index = function() return CERO end }) :: any
	for n, p in j.pivotes do
		pv[n] = p
	end
	local cuello: { Hueso }, cola: { Hueso } = {}, {}
	local largo = 0
	for i, n in CUELLO do
		cuello[i] = hueso(pv, n, pv[CUELLO[i + 1] or "Cabeza"])
		largo += cuello[i].largo
	end
	for i, n in COLA do
		cola[i] = hueso(pv, n, if COLA[i + 1] then pv[COLA[i + 1]] else MAZA * k)
	end
	local patas: { Pata } = {}
	for i, x in { { "HombroI", "AntebrazoI", "GarraI", -1, true }, { "HombroD", "AntebrazoD", "GarraD", 1, true }, { "MusloI", "PiernaI", "PataI", -1, false }, { "MusloD", "PiernaD", "PataD", 1, false } } :: { { any } } do
		local del: boolean, lado: number = x[5], x[4]
		local casa = if del then V(lado * 7.5, 0, -6.4) * k else V(lado * 6.5, 0, 8.0) * k
		patas[i] = {
			del = del, lado = lado, a = hueso(pv, x[1], pv[x[2]]), b = hueso(pv, x[2], pv[x[3]]), garra = x[3], raiz = pv[x[1]] - (if del then pv.Pecho else pv.Cadera), alto = pv[x[3]].Y,
			casa = casa, p = CERO, mira = V(0, 0, -1), pisa = false, u = 0, de = CERO, tarda = 0.3, antes = CERO, vel = CERO, quieta = 0, sube = 0, mano = CERO,
		}
	end
	local e: Suyo = {
		raiz = nil, busca = 0, de = {}, claras = {}, ocultas = {}, luz = {}, matiz = 0, brillos = {},
		pv = pv, patas = patas, cuello = cuello, cola = cola, largoCuello = largo, pc = table.create(5, CERO), pk = table.create(6, CERO),
		despierto = false, visto = -99, antesGesto = nil, mira = CERO, parpadea = 4, parpado = -9, rasca = 6, rascando = -9,
		sacude = -9, hunde = 0, paso = 0, tieso = false, enAire = false, plantado = false,
		cabezaEn = CERO, bocaEn = CERO, pechoEn = CFrame.new(), caderaEn = CFrame.new(), mazaEn = CERO,
		soplo = nil, soploA = nil, soploB = nil, carga = nil, cargaEn = nil, cargaF = 0, sombra = nil, aura = nil,
		caza = false, perlaEn = nil, perlaVa = 0, perlaQuieta = 0, perlaAntes = CERO, rajada = -9,
		cambiando = false, rotas = {}, latido = 0, vigila = false, muriendo = false, dt = 0.016, vela = 0, vivo = 0, pisaT = -9, antesCab = CERO,
	}
	for _, z in j.piezas do
		local lista = e.de[z.de] or {}
		e.de[z.de] = lista
		table.insert(lista, z.p)
		e.claras[z.p] = z.p.Transparency
		if z.p.Material == Enum.Material.Neon then
			local g = e.luz[z.de]
			if not g then
				local n = z.de
				local tramoC = tonumber(string.match(n, "Cuello(%d)"))
				g = {
					partes = {}, clara = false, q = -1,
					sitio = if string.find(n, "Cola") then 0.05 elseif string.find(n, "Cadera") or string.find(n, "Muslo") then 0.25 elseif tramoC then 0.55 + 0.08 * tramoC elseif n == "Cabeza" or n == "Mandibula" or n == "GrietaCabeza" then 1 else 0.45,
					que = if n == "Cabeza" or n == "Mandibula" then "ojos" elseif tramoC and not string.find(n, "Grieta") then "garganta" elseif string.find(n, "Perla") then "perla" else "luz",
				}
				e.luz[z.de] = g
			end
			table.insert(g.partes, z.p)
			g.clara = g.clara or z.p.Color.G > 0.6
		end
	end
	return e
end

-- ===== Luces y piezas =====
-- `b`: 0 apagada, 1 como es, más de 1 hacia el blanco. Sólo se pinta cuando cambia: cada pieza que cambia cuesta.
local VIOLETA, VIOLETA_CLARA = C3("#B45CFF"), C3("#F0B8FF")
local function pinta(e: Suyo, nombre: string, b: number)
	local g = e.luz[nombre]
	if not g then
		return
	end
	local q = math.floor(clamp(b, 0, 2) * 16 + 0.5) + math.floor(e.matiz * 6 + 0.5) * 100
	if g.q ~= q then
		g.q = q
		local base = if g.clara then VERDE_CLARA:Lerp(VIOLETA_CLARA, e.matiz) else VERDE:Lerp(VIOLETA, e.matiz)
		local c = if b <= 1 then APAGADA:Lerp(base, math.max(b, 0)) else base:Lerp(BLANCA, math.min(b - 1, 1))
		for _, p in g.partes do
			p.Color = c
		end
	end
end
local function ver(e: Suyo, junta: string, si: boolean)
	if (e.ocultas[junta] == true) == not si then
		return
	end
	e.ocultas[junta] = not si
	for _, p in e.de[junta] or {} do
		p.Transparency = if si then e.claras[p] or 0 else 1
	end
end
-- Lo que dice el servidor de él.
local function raizDe(j: Jefe, e: Suyo): Instance?
	local r = e.raiz
	if (not r or not r.Parent) and j.reloj > e.busca then
		e.busca = j.reloj + 0.5
		local todos = workspace:FindFirstChild("Enemigos")
		r = if todos then todos:FindFirstChild(j.tipo) else nil
		e.raiz = r
	end
	return if r and r.Parent then r else nil
end
local function dice(j: Jefe, e: Suyo, nombre: string): any
	local r = raizDe(j, e)
	return if r then r:GetAttribute(nombre) else nil
end
local function cerca(p: Vector3, cuanto: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - p).Magnitude < cuanto
end

-- ===== Lo que tiene vivo =====
local function quitarVivo(e: Suyo)
	if e.soplo then
		e.soplo.quitar()
		e.soplo = nil
	end
	if e.carga then
		e.carga.quitar()
		e.carga = nil
	end
	if e.sombra then
		e.sombra.quitar()
		e.sombra = nil
	end
	if e.aura then
		e.aura.quitar()
		e.aura = nil
	end
end
-- Si su cuerpo deja de dibujarse (se fue quien lo veía, o lo quitaron), nada suyo se queda en el aire.
local function vigilar(j: Jefe, e: Suyo)
	e.latido = os.clock()
	if e.vigila then
		return
	end
	e.vigila = true
	Pixel.animar(function()
		if os.clock() - e.latido > 0.6 or not j.modelo.Parent then
			e.vigila = false
			quitarVivo(e)
			return false
		end
		return true
	end)
end

-- ===== Cadenas =====
-- Acomoda los nudos de en medio para que cada tramo mida lo suyo, sin mover las puntas (se parte de una curva ya parecida).
local function cadena(p: { Vector3 }, largos: { number }, n: number, estira: number, piso: number)
	local a, b = p[1], p[n]
	for _ = 1, 4 do
		for i = n - 1, 2, -1 do
			p[i] = p[i + 1] + unidad(p[i] - p[i + 1], ARRIBA) * (largos[i] * estira)
		end
		p[1] = a
		for i = 2, n - 1 do
			local q = p[i - 1] + unidad(p[i] - p[i - 1], ARRIBA) * (largos[i - 1] * estira)
			p[i] = if q.Y < piso then V(q.X, piso, q.Z) else q
		end
		p[n] = b
	end
end
local function curva(a: Vector3, ta: Vector3, b: Vector3, tb: Vector3, u: number): Vector3
	local u2, u3 = u * u, u * u * u
	return a * (2 * u3 - 3 * u2 + 1) + ta * (u3 - 2 * u2 + u) + b * (-2 * u3 + 3 * u2) + tb * (u3 - u2)
end
-- Dos huesos de `a` a `c`: contesta dónde queda el codo, que se dobla hacia `codo`, y a dónde alcanzó a llegar.
local function dosHuesos(a: Vector3, c: Vector3, l1: number, l2: number, codo: Vector3): (Vector3, Vector3)
	local va = c - a
	local d = clamp(va.Magnitude, math.abs(l1 - l2) + 0.3, l1 + l2 - 0.05)
	local dir = unidad(va, -ARRIBA)
	local x = (l1 * l1 + d * d - l2 * l2) / (2 * d)
	local h = math.sqrt(math.max(l1 * l1 - x * x, 0))
	local fuera = unidad(codo - dir * codo:Dot(dir), EQUIS)
	return a + dir * x + fuera * h, a + dir * d
end

-- Un resorte en el mundo: si lo que sigue brincó muy lejos (reapareció, bajó del cielo) empieza de nuevo ahí.
local function resorteV(j: Jefe, nombre: string, meta: Vector3, hz: number, freno: number, dt: number): Vector3
	local r = j.resortes[nombre]
	if r and (r.x - meta).Magnitude > 45 then
		Marioneta.fijar(j, nombre, meta)
		return meta
	end
	return Marioneta.resorte(j, nombre, meta, hz, freno, dt)
end
-- La nuca que deja la boca en `boca` (todo visto desde su centro) mirando con ese giro.
local function nucaDe(e: Suyo, boca: Vector3, x: number, y: number): Vector3
	return boca - gira(x, y, 0) * (BOCA - e.pv.Cabeza)
end

-- La estatua dormida del patio, echada y enroscada sobre su medallón. `w`: cuánto de ella.
local function estatua(j: Jefe, C: Canales, w: number)
	if w <= 0 then
		return
	end
	pon(C, "alto", -PANZA, w)
	pon(C, "cx", 0, w)
	pon(C, "cadZ", 0, w)
	pon(C, "pechoX", -5, w)
	pon(C, "pechoY", 14, w)
	pon(C, "cab", V(-10.5, 4.3, -11.5), w)
	pon(C, "cabX", 2, w)
	pon(C, "cabY", 76, w)
	pon(C, "cabZ", 0, w)
	pon(C, "boca", 0, w)
	pon(C, "maza", V(-15.5, 3.2, -1.5), w)
	pon(C, "colaOnda", 0, w)
	pon(C, "alaPliega", 1, w)
	pon(C, "alaSube", -4, w)
	pon(C, "alaDif", 0, w)
	pon(C, "echado", 1, w)
	pon(C, "ojos", 0, w)
	pon(C, "luz", 0.12 + 0.14 * sin(j.reloj * 1.9), w)
	pon(C, "garganta", 0, w)
	pon(C, "rasca", 0, w)
end

-- ===== Lo de siempre =====
-- Llena todos los canales: dormido es la estatua del patio; despierto respira, mira, cambia el peso y camina.
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	e.dt = dt
	vigilar(j, e)
	e.soploA, e.soploB, e.cargaEn = nil, nil, nil
	local g = j.gesto
	if g then
		e.visto = j.reloj
	end
	e.antesGesto = g
	-- sin que el servidor lo diga también cuenta como despierto mientras esté peleando (quien llega a media pelea, los bancos de prueba)
	e.despierto = dice(j, e, "Despierto") == true or j.reloj - e.visto < 20 or j.muerto
	e.vela = clamp(e.vela + (if e.despierto then dt / 0.9 else -dt / 1.6), 0, 1)
	local tieso: number = j.canal.tieso or 0
	e.vivo += dt * (1 - clamp(tieso, 0, 1))
	local t, furia = e.vivo, j.fase == 2
	local S = j.suelo
	local anda = clamp(j.velocidad / 10, 0, 1.3)
	local ritmo = if furia then 1.45 else 1
	local resp = sin(t * 1.745 * ritmo)
	local tarde = sin(t * 1.745 * ritmo - 0.9) -- el cuello respira medio segundo después que el pecho

	-- a quién mira: primero los ojos y la cabeza, luego el cuello, y al final el pecho
	local giro, baja = 0, -6
	local vista = j.vista
	if vista then
		local r = S:PointToObjectSpace(vista)
		local lejos = math.max(V(r.X, 0, r.Z + 8).Magnitude, 6)
		giro = clamp(math.deg(math.atan2(-r.X, -(r.Z + 8))), -80, 80)
		baja = clamp(-math.deg(math.atan2(22, lejos)) * 0.7, -34, 0)
	end
	local ojo: number = Marioneta.resorte(j, "ojo", giro, if furia then 2.6 else 1.7, 0.75, dt)
	local nuca: number = Marioneta.resorte(j, "nuca", giro, if furia then 1.3 else 0.8, 0.9, dt)
	local cae: number = Marioneta.resorte(j, "cae", baja, 1.4, 0.8, dt)

	C.alto, C.cx, C.cz = 0.25 * resp - 0.5 * anda - (if furia then 0.9 else 0), 0.55 * sin(t * 0.41), 0
	C.cadX, C.cadY, C.cadZ = 0, 0, 0.8 * sin(t * 0.41)
	C.pechoX, C.pechoY, C.pechoZ = 1.8 * resp - (if furia then 3 else 0), nuca * 0.16, 0
	-- la cabeza: atrás y arriba, para que el cuello haga su S; al caminar y enfurecido va más baja y adelantada, como gato que acecha
	local base = V(0, 14, -6)
	local cab = CAB + V(0, -1.3, 2.3) + V(0, 0.45 * tarde + 0.4 * sin(t * 0.83 + 1), 0.5 * sin(t * 0.57)) + V(0, -2 * anda, -1.6 * anda) + (if furia then V(0, -2.4, -0.8) else CERO)
	C.cab = base + gira(0, nuca * 0.5, 0) * (cab - base)
	C.cabX, C.cabY, C.cabZ = cae - 1.5 * tarde, ojo * 0.5 + nuca * 0.42, 5 * sin(t * 0.29) * sin(t * 0.67) - ojo * 0.08
	C.cabSigue, C.cabDuro, C.cuelloS = 1, 0, 1
	C.boca = 3 + 3 * math.max(0, -resp)
	-- la cola serpentea sola y hace el contrapeso de la cabeza
	C.maza = MAZA_QUIETA + V(4.5 * sin(t * 0.62 * ritmo) + nuca * 0.08, 1.6 * sin(t * 1.03 * ritmo + 0.6) + 1.2 * anda, -1.5 * anda)
	C.mazaSigue, C.mazaDuro, C.colaT, C.colaOnda, C.colaAlza = 1, 0, 1, 1 + anda, 0
	-- las alas: plegadas; con plumas de luz nunca se están quietas
	C.alaPliega = if furia then 0.72 + 0.06 * sin(t * 2.3) else 1
	C.alaSube, C.alaAbre, C.alaDif = (if furia then 4 * sin(t * 3.1) else 1.5 * sin(t * 1.25)), 0, (if furia then 3 * sin(t * 4.3) else 0)
	C.manoI, C.manoD, C.manoIW, C.manoDW, C.garraI, C.garraD = CERO, CERO, 0, 0, 0, 0
	C.aire, C.echado, C.tieso, C.tiembla, C.sombra, C.hondo, C.aro, C.perlaSale = 0, 0, 0, 0, 0, 0, 1, 1
	C.ojos, C.luz, C.garganta, C.seca, C.prende = 1, 1, 0.75 + 0.45 * math.max(0, -resp), 0, 2
	C.rasca = 0

	-- parpadea; rasca el piso con la mano; enfurecido le dan sacudidas de luz
	e.parpadea -= dt
	if e.parpadea <= 0 then
		e.parpadea, e.parpado = AZAR:NextNumber(3, 8), t
	end
	if t - e.parpado < 0.12 then
		C.ojos = 0
	end
	e.rasca -= dt
	if e.rasca <= 0 and anda < 0.1 then
		e.rasca, e.rascando = AZAR:NextNumber(7, 11) / ritmo, t
	end
	local r = t - e.rascando
	if r < 1.1 then
		C.rasca = math.max(0, sin(r * 11.4)) * (1 - tramo(r, 0.8, 1.1))
		mas(C, "cabX", -5 * sin(r * 2.85))
	end
	if furia then
		if t - e.sacude > 0 then
			e.sacude = t + AZAR:NextNumber(1.6, 3.4)
		end
		local s = e.sacude - t
		if s < 0.22 then -- el latigazo antes de la siguiente
			local w = sin(s * 60)
			mas(C, "cabZ", 7 * w)
			mas(C, "pechoZ", 1.5 * w)
			C.luz = 1.5
		end
	end

	-- dormido: la estatua echada sobre su medallón, enroscada, apagada; sólo le late una brasa en el pecho
	estatua(j, C, 1 - Curva.suave(e.vela))
	if dice(j, e, "Vuela") == true then -- anda en el cielo y aquí nadie lo vio subir
		C.alto, C.aire, C.sombra = CIELO + 12, 1, 0.5
	end
end

-- ===== De canales a postura =====
local PAREJA = { 4, 3, 2, 1 } -- la que va en diagonal con cada pata
local function pisada(j: Jefe, e: Suyo, donde: Vector3, fuerza: number)
	if j.reloj - e.pisaT > 0.1 and cerca(donde, 75) then
		e.pisaT = j.reloj
		Jade.pisa(donde, fuerza, tonoDe(j))
	end
end
-- Deja una pata pisando justo ahí (lo que cae de un zarpazo, o las cuatro al caer de un brinco).
local function plantar(j: Jefe, x: Pata, donde: Vector3)
	x.p, x.pisa, x.sube, x.quieta, x.mira = V(donde.X, j.suelo.Y, donde.Z), true, 0, 0, j.suelo.LookVector
end
local function ala(j: Jefe, n: string, s: number, sube: number, abre: number, p: number)
	j.pose["Ala" .. n .. "1"] = gira(0, s * (abre - 46 * p), s * (sube - 24 * p))
	j.pose["Ala" .. n .. "2"] = gira(0, s * (abre * 0.6 - 30 * p), s * (sube * 0.6 - 34 * p))
	j.pose["Ala" .. n .. "3"] = gira(0, s * (abre * 0.6 - 40 * p), s * (sube * 0.36 - 10 * p))
end

local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	local pv, t = e.pv, j.reloj
	local furia = j.fase == 2
	local oculto = C.alto >= CIELO
	local S = if oculto then j.suelo + V(0, LEJOS, 0) else j.suelo
	local giroS = S.Rotation
	local piso = S.Y
	local tiesa = C.tieso > 0.5
	local tiembla: number = C.tiembla
	local temblor = if tiembla > 0 then V(sin(t * 71), sin(t * 83 + 1), sin(t * 67 + 2)) * (0.12 * tiembla) else CERO

	-- 1. la cadera y el pecho. Cada pata en el aire le quita apoyo de ese lado: se ladea hacia ella
	local p1, p2, p3, p4 = e.patas[1], e.patas[2], e.patas[3], e.patas[4]
	local hunde: number = Marioneta.resorte(j, "hunde", 0, 2.1, 0.42, dt)
	local hondo: number = C.hondo
	local caderaEn = S * CFrame.new(pv.Cadera + V(C.cx, C.alto + hunde - hondo * 0.85, C.cz) + temblor) * gira(C.cadX, C.cadY, C.cadZ + 2.2 * (p3.sube - p4.sube))
	local pechoEn = caderaEn * CFrame.new(pv.Pecho - pv.Cadera) * gira(C.pechoX, C.pechoY, C.pechoZ + 2.6 * (p1.sube - p2.sube))
	j.libre.Cadera, j.libre.Pecho = caderaEn, pechoEn
	e.caderaEn, e.pechoEn = caderaEn, pechoEn

	-- 2. las patas: cada una clavada en su lugar hasta que el cuerpo se le va; entonces da el paso
	local aire: number, echado: number = C.aire, C.echado
	local mira = S.LookVector
	for i, x in e.patas do
		local casaL = x.casa + (if x.del then V(x.lado * 0.4, 0, -3.4) else V(x.lado * 2.2, 0, -3)) * echado
		local casa = S * casaL
		local salto = casa - x.antes
		if not e.plantado or salto.Magnitude > 14 then
			salto = CERO
			x.vel = CERO
			plantar(j, x, casa)
		end
		x.vel = x.vel:Lerp(salto / math.max(dt, 0.004), 1 - math.exp(-10 * dt))
		x.antes = casa
		local rap = plano(x.vel).Magnitude
		local suelta = aire > 0.5 or (x.del and (if x.lado < 0 then C.manoIW else C.manoDW) > 0.02)
		if aire > 0.5 then -- en el aire van con él, para caer cada una bajo su hombro
			plantar(j, x, casa)
		elseif suelta then
			x.pisa, x.sube = true, 0
		elseif x.pisa then
			x.quieta += dt
			local falta = plano(casa + x.vel * 0.08 - x.p).Magnitude
			local torcida = x.mira:Dot(mira) < 0.93 and x.quieta > 0.35
			local libres = true
			for k, otra in e.patas do
				if k ~= i and k ~= PAREJA[i] and not otra.pisa then
					libres = false
				end
			end
			if not tiesa and ((falta > (if rap > 1.5 then 2.2 else 1.25) or torcida) and libres or falta > 5.6) then
				x.pisa, x.u, x.de = false, 0, x.p
				x.tarda = if falta > 5.6 then 0.13 else clamp(0.38 - rap * 0.014, 0.17, 0.38) * (if furia then 0.8 else 1)
				local otra = e.patas[PAREJA[i]] -- su pareja sale con ella en cuanto puede
				otra.quieta = math.max(otra.quieta, 0.5)
			end
		else
			x.u += dt / x.tarda
			local adelanto = plano(x.vel) * (x.tarda * math.max(0, 1 - x.u) + math.min(0.2, 2.7 / math.max(rap, 1)))
			if adelanto.Magnitude > 3.8 then
				adelanto = adelanto.Unit * 3.8
			end
			local meta = casa + adelanto
			if x.u >= 1 then
				local largo = plano(meta - x.de).Magnitude
				plantar(j, x, meta)
				if largo > 1.6 and not oculto then
					Marioneta.empujar(j, "hunde", -1.6)
					pisada(j, e, x.p, 0.3)
				end
			else
				local f = Curva.suave(x.u)
				x.p = x.de:Lerp(V(meta.X, piso, meta.Z), f)
				x.sube = sin(x.u * math.pi)
				x.mira = unidad(plano(x.mira:Lerp(mira, f)), mira)
			end
		end
		-- los dos huesos
		local raiz = (if x.del then pechoEn else caderaEn) * x.raiz
		local paso = plano(x.p - x.de).Magnitude
		local meta = x.p + V(0, x.alto - hondo + x.sube * clamp(0.6 + paso * 0.45, 0.8, 2.6), 0)
		local garra = 26 * x.sube
		if x.del then
			local w: number = if x.lado < 0 then C.manoIW else C.manoDW
			if w > 0 then
				meta = meta:Lerp(S * (if x.lado < 0 then C.manoI else C.manoD), w)
			end
			garra += if x.lado < 0 then C.garraI else C.garraD
			if i == 1 and C.rasca > 0 then
				meta += V(0, 1.5 * C.rasca, 0) + mira * (1.2 * C.rasca)
				garra += 24 * C.rasca
			end
		end
		if aire > 0 then -- recogidas bajo el cuerpo
			local recogida = raiz + giroS * V(x.lado * 1.3, -(x.a.largo + x.b.largo) * 0.6, if x.del then -3.4 else 2.6)
			meta = meta:Lerp(recogida, aire)
			garra += 34 * aire
		end
		local codo = giroS * (if x.del then V(x.lado * 0.25, 0.2, 1) else V(x.lado * 0.3, 0.6, -1))
		local b, c = dosHuesos(raiz, meta, x.a.largo, x.b.largo, codo)
		local der = (if x.del then pechoEn else caderaEn).RightVector
		tiende(j, x.a, raiz, unidad(b - raiz, -ARRIBA), der)
		tiende(j, x.b, b, unidad(c - b, -ARRIBA), der)
		j.libre[x.garra] = CFrame.lookAt(c, c + x.mira) * gira(garra, 0, 0)
		x.mano = c
	end
	e.plantado = true

	-- 3. el cuello: una curva del pecho a la nuca. La nuca va con resorte: llega tarde, se pasa y regresa
	local pie = pechoEn * (pv.Cuello1 - pv.Pecho)
	local duro: number = C.cabDuro
	local sigue = (S:PointToObjectSpace(pie) - pv.Cuello1) * C.cabSigue
	local nuca = resorteV(j, "nucaEn", S * (C.cab + sigue), 2.6 + 9 * duro, 0.55 + 0.35 * duro, dt)
	local va = nuca - pie
	local tope = e.largoCuello - 0.25
	if va.Magnitude > tope then
		nuca = pie + va.Unit * tope
	end
	local cara: Vector3 = Marioneta.resorte(j, "cara", V(C.cabX, C.cabY, C.cabZ), 2.8 + 8 * duro, 0.5 + 0.4 * duro, dt)
	local giroCab = giroS * gira(cara.X, cara.Y, cara.Z)
	local pc = e.pc
	local sale, entra = pechoEn.Rotation * V(0, 0.5, -0.87), giroCab * V(0, 0.1, -0.99)
	local jala = e.largoCuello * (0.9 + 0.9 * C.cuelloS)
	pc[1], pc[5] = pie, nuca
	for i = 2, 4 do
		pc[i] = curva(pie, sale * jala, nuca, entra * jala, (i - 1) / 4)
	end
	local largosC = { e.cuello[1].largo, e.cuello[2].largo, e.cuello[3].largo, e.cuello[4].largo }
	cadena(pc, largosC, 5, 1, piso + 3)
	local derPecho, derCab = pechoEn.RightVector, giroCab.RightVector
	for i, h in e.cuello do
		tiende(j, h, pc[i], unidad(pc[i + 1] - pc[i], ARRIBA), derPecho:Lerp(derCab, (i - 0.5) / 4))
	end
	j.libre.Cabeza = CFrame.new(nuca) * giroCab
	e.cabezaEn, e.bocaEn = nuca, nuca + giroCab * (BOCA - pv.Cabeza)
	j.pose.Mandibula = gira(-C.boca, 0, 0)
	-- los bigotes flotan como en el agua y se quedan atrás cuando la cabeza se mueve
	local corre = (nuca - e.antesCab) / math.max(dt, 0.004)
	e.antesCab = nuca
	local arrastre: Vector3 = Marioneta.resorte(j, "bigotes", if corre.Magnitude < 200 then giroCab:Inverse() * corre else CERO, 1.5, 0.4, dt)
	local tv = e.vivo
	for _, n in { "D", "I" } do
		local s = if n == "D" then 1 else -1
		j.pose["Bigote" .. n .. "1"] = gira(0, clamp(s * arrastre.Z * -0.5 + 5 * sin(tv * 1.9 + s), -22, 22), s * (7 * sin(tv * 2.7 + s * 0.8) + clamp(-arrastre.Y * 0.9, -18, 18)))
		j.pose["Bigote" .. n .. "2"] = gira(9 * sin(tv * 2.7 - 1.4 + s) + clamp(arrastre.Y * 0.8, -16, 16), clamp(s * arrastre.X * 0.8, -16, 16) + 8 * sin(tv * 2.1 + s * 2), 0)
	end

	-- 4. la cola: otra curva, de la cadera a la maza; serpentea sola y se estira para azotar
	local raizCola = caderaEn * (pv.Cola1 - pv.Cadera)
	local mazaDura: number, estira: number = C.mazaDuro, C.colaT
	local sigueCola = (S:PointToObjectSpace(raizCola) - pv.Cola1) * C.mazaSigue
	local maza = resorteV(j, "mazaEn", S * (C.maza + sigueCola), 1.9 + 9 * mazaDura, 0.5 + 0.4 * mazaDura, dt)
	local largoCola = 0
	local largosK: { number } = {}
	for i, h in e.cola do
		largosK[i] = h.largo
		largoCola += h.largo * estira
	end
	local vaCola = maza - raizCola
	if vaCola.Magnitude > largoCola - 0.3 then
		maza = raizCola + vaCola.Unit * (largoCola - 0.3)
		vaCola = maza - raizCola
	end
	if maza.Y < piso + 2.6 then
		maza = V(maza.X, piso + 2.6, maza.Z)
	end
	local pk = e.pk
	local atras = caderaEn.Rotation * V(0, -0.25, 1)
	local llega = unidad(vaCola, atras) + V(0, 0.9 + C.colaAlza, 0)
	local derCola = caderaEn.RightVector
	pk[1], pk[6] = raizCola, maza
	for i = 2, 5 do
		local u = (i - 1) / 5
		pk[i] = curva(raizCola, atras * largoCola * 1.1, maza, llega * largoCola * 0.8, u) + derCola * (sin(tv * 2.1 - i * 1.1) * 1.3 * C.colaOnda * sin(u * math.pi))
	end
	cadena(pk, largosK, 6, estira, piso + 1.6)
	for i, h in e.cola do
		tiende(j, h, pk[i], unidad(pk[i + 1] - pk[i], ARRIBA), derCola)
		j.tallas[h.n] = estira
		if i <= 2 then
			j.tallas["GrietaCola" .. i] = estira
		end
	end
	e.mazaEn = maza

	-- 5. las alas
	ala(j, "D", 1, C.alaSube + C.alaDif, C.alaAbre, C.alaPliega)
	ala(j, "I", -1, C.alaSube - C.alaDif, C.alaAbre, C.alaPliega)

	-- 6. la perla: en su medallón; enfurecido flota frente al pecho; y cuando caza anda suelta donde diga el servidor
	local caza = dice(j, e, "Caza") == true and not e.muriendo
	local punto = dice(j, e, "PuntoP")
	if caza and typeof(punto) == "Vector3" then
		local quieta = (punto - e.perlaAntes).Magnitude < 0.02
		e.perlaQuieta = if quieta then e.perlaQuieta + dt else 0
		e.perlaAntes = punto
		e.perlaEn = V(punto.X, piso + 4.5, punto.Z)
	end
	e.perlaVa = clamp(e.perlaVa + (if caza and e.perlaEn then dt / 0.35 else -dt / 0.5), 0, 1)
	local flota = if furia then V(0, -1.2 + 0.5 * sin(tv * 1.7), -5.5) * C.perlaSale else CERO
	local enPecho = pechoEn * (pv.Perla - pv.Pecho + flota)
	local aro = 1
	if e.perlaVa > 0 and e.perlaEn then
		local fija = tramo(e.perlaQuieta, 0.12, 0.6) -- se paró: va a descargar
		local suelta = e.perlaEn + V(0, 0.6 * sin(t * 2.4) * (1 - fija), 0) + V(sin(t * 53), 0, sin(t * 47)) * (0.14 * fija)
		local en = enPecho:Lerp(suelta, Curva.suave(e.perlaVa)) + V(0, 5 * sin(e.perlaVa * math.pi), 0)
		j.libre.Perla = CFrame.new(en) * giroS
		aro = 1 - 0.28 * fija
		local aura: Jade.Carga = e.aura or Jade.perla(tonoDe(j))
		e.aura = aura
		aura.poner(en, fija)
	else
		j.libre.Perla = CFrame.new(enPecho) * pechoEn.Rotation
		if e.aura then
			e.aura.quitar()
			e.aura = nil
		end
	end
	if furia then
		j.pose.AroPerla = gira(0, 0, tv * 90)
		j.tallas.AroPerla = math.max(aro * C.aro, 0.02)
	end

	-- 7. sus luces
	local seca: number, prende: number = C.seca, C.prende
	local rajada = t - e.rajada < 5
	for n, g in e.luz do
		local b: number = if g.que == "ojos" then C.ojos elseif g.que == "garganta" then C.garganta else 1
		if g.que == "perla" then
			b = if rajada then 0.35 + 0.5 * math.max(0, sin(t * 31)) * math.max(0, sin(t * 7)) else 1 + 0.25 * math.max(0, sin(tv * 5.7))
		elseif n == "Pecho" then
			b = 0.85 + 0.25 * sin(tv * 5.7)
		end
		if string.find(n, "Grieta") or string.find(n, "AlaLuz") then
			b *= clamp((prende * 1.3 - math.abs(g.sitio - 0.45) * 2) / 0.25, 0, 1) * (0.9 + 0.2 * sin(tv * 9 + g.sitio * 20))
		end
		b *= C.luz * clamp((g.sitio + 0.25 - seca * 1.5) / 0.25, 0, 1)
		if n == "Pecho" and not e.despierto then
			b = math.max(b, C.luz * 2)
		end
		pinta(e, n, b)
	end

	-- 8. lo que tiene vivo este cuadro
	local a, b = e.soploA, e.soploB
	if a and b and not oculto then
		local soplo: Jade.Soplo = e.soplo or Jade.soplo(tonoDe(j))
		e.soplo = soplo
		soplo.poner(a, b)
	elseif e.soplo then
		e.soplo.quitar()
		e.soplo = nil
	end
	local cargaEn = e.cargaEn
	if cargaEn and not oculto then
		local carga: Jade.Carga = e.carga or Jade.carga(tonoDe(j))
		e.carga = carga
		carga.poner(cargaEn, e.cargaF)
	elseif e.carga then
		e.carga.quitar()
		e.carga = nil
	end
	local sombraW: number = C.sombra
	if sombraW > 0.02 then
		local sombra: Jade.Sombra = e.sombra or Jade.sombra()
		e.sombra = sombra
		local baja = clamp(1 - C.alto / CIELO, 0, 1)
		sombra.poner(j.suelo.Position, 5 + 7 * math.max(baja, sombraW), 1 - sombraW)
	elseif e.sombra then
		e.sombra.quitar()
		e.sombra = nil
	end
end

-- ===== Sus movimientos =====
local acciones: { [string]: Marioneta.Accion } = {}

-- Algo que pasa una sola vez en un movimiento, cuando le toca.
local function una(g: Gesto, clave: string, ya: boolean): boolean
	local k = "_" .. clave -- aparte de los datos que manda el servidor, que pueden llamarse igual
	if ya and not g.d[k] then
		g.d[k] = true
		return true
	end
	return false
end
-- Un punto del mundo, visto desde su centro en el piso.
local function aqui(j: Jefe, p: Vector3): Vector3
	local q: Vector3 = j.suelo:PointToObjectSpace(V(p.X, j.suelo.Y, p.Z))
	return q
end
-- Una mano fuera del piso. `x`: -1 la izquierda, 1 la derecha.
local function mano(C: Canales, x: number, donde: Vector3, w: number, garra: number)
	if x < 0 then
		C.manoI, C.manoIW, C.garraI = donde, w, garra * w
	else
		C.manoD, C.manoDW, C.garraD = donde, w, garra * w
	end
end
local function pataDe(e: Suyo, x: number): Pata
	return e.patas[if x < 0 then 1 else 2]
end
-- La cabeza: dónde va la nuca, cómo mira y cuánto abre la boca.
local function cabeza(C: Canales, nuca: Vector3, x: number, y: number, z: number, w: number)
	pon(C, "cab", nuca, w)
	pon(C, "cabX", x, w)
	pon(C, "cabY", y, w)
	pon(C, "cabZ", z, w)
end
local function alas(C: Canales, pliega: number, sube: number, abre: number, w: number)
	pon(C, "alaPliega", pliega, w)
	pon(C, "alaSube", sube, w)
	pon(C, "alaAbre", abre, w)
	pon(C, "alaDif", 0, w)
end
local function ruge(j: Jefe, radio: number)
	local e: Suyo = j.propio
	Jade.ruge(e.bocaEn, j.libre.Cabeza.LookVector, radio, tonoDe(j))
	Cine.impacto(e.bocaEn, coloresDe(j)[2])
end
local function polvo(_: Jefe, donde: Vector3, cuantos: number, fuerza: number)
	Pixel.cubos(donde, cuantos, PIEDRA, fuerza, 0.7, 0.9, { material = Enum.Material.Slate })
end
local function aletazo(j: Jefe, hacia: Vector3, fuerza: number)
	local e: Suyo = j.propio
	Jade.bate(e.pechoEn.Position + V(0, 6, 0), hacia, fuerza, tonoDe(j))
end
-- La cabeza tendida en el piso, al alcance de una espada: 25 studs por delante de su centro.
local function tendida(C: Canales, w: number, lado: number, jadeo: number)
	cabeza(C, V(lado * 1.5, 4.9 + 0.3 * jadeo, -20.6), -2, lado * 6, lado * 46, w)
	pon(C, "cabSigue", 0, w)
	pon(C, "cuelloS", 0.25, w)
	pon(C, "alto", -3.6 + 0.3 * jadeo, w)
	pon(C, "pechoX", -9 + 1.5 * jadeo, w)
	pon(C, "cz", -1.5, w)
end

-- Lo vieron: se le prenden los ojos, se sacude el polvo de siglos, se levanta pata por pata, estira el cuello al cielo y ruge.
acciones.alerta = {
	sigue = 1.1, entra = 0.05, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		e.vela = 1
		local echado = 1 - Curva.suave(tramo(T, 0.45, 1.05))
		estatua(j, C, echado)
		pon(C, "ojos", if T < 0.3 then (if sin(T * 70) > 0 then 1.6 else 0) else 1.3, tramo(T, 0.02, 0.06))
		pon(C, "luz", 1, tramo(T, 0.2, 0.9))
		pon(C, "garganta", 1, tramo(T, 0.3, 1))
		-- la cabeza despierta primero: se alza del piso y busca
		cabeza(C, V(-7, 9, -13), 6, 40, -8, Curva.suave(tramo(T, 0.08, 0.4)) * (1 - tramo(T, 0.5, 0.9)) * (if echado > 0 then 1 else 0))
		C.tiembla = math.max(tramo(T, 0.15, 0.3) * (1 - tramo(T, 0.5, 0.75)), tramo(t, -0.05, 0.02) * (1 - tramo(t, 0.5, 0.8))) * 1.2
		if una(g, "polvo1", T >= 0.2) or una(g, "polvo2", T >= 0.42) or una(g, "polvo3", T >= 0.7) then
			polvo(j, e.pechoEn.Position + V(0, 5, 0), 10, 0.5)
			polvo(j, e.caderaEn.Position + V(0, 5, 0), 8, 0.5)
			Dibujo.sonido("rocas", e.pechoEn.Position, 1.1, 0.5)
		end
		-- primero los hombros, luego la cadera
		mas(C, "cadX", 11 * sin(math.pi * tramo(T, 0.45, 1.15)))
		-- estira el cuello al cielo y abre las alas, despacio: pesan
		local alza = Curva.suave(tramo(T, 0.85, 1.45)) * (1 - tramo(t, -0.1, 0))
		cabeza(C, V(0, 32.5, -8.5), 42, 0, 0, alza)
		pon(C, "pechoX", 9, alza)
		pon(C, "boca", 6, alza)
		local abre = Curva.suave(tramo(T, 0.8, 1.55)) * (1 - Curva.suave(tramo(t, 0.55, 1.1)))
		alas(C, 0, 14 + 6 * vibra(t, 1, 5, 30), 10, abre)
		-- y ruge: la cabeza cae al frente con la boca abierta
		local r = Curva.cae(tramo(t, -0.1, 0)) * (1 - Curva.suave(tramo(t, 0.6, 1.05)))
		cabeza(C, V(0, 24.5 + vibra(t, 1.5, 6, 24), -17.5), -10, 0, 4 * sin(t * 41), r)
		pon(C, "boca", 22 + 3 * sin(t * 37), r)
		pon(C, "pechoX", -5, r)
		pon(C, "cz", -1.6, r)
		pon(C, "cabDuro", 0.7, r)
		pon(C, "maza", V(3, 21, 24), tramo(T, 0.9, 1.5) * (1 - tramo(t, 0.4, 1)))
		if una(g, "ruge", t >= 0) then
			ruge(j, 46)
			Marioneta.empujar(j, "hunde", -5)
		end
	end,
}

-- Zarpazos: una mano barre de afuera hacia dentro, la otra al revés con todo el cuerpo detrás, y remata alzado, con las dos.
acciones.zarpazo = {
	sigue = 2, entra = 0.14, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local lado: number = g.d.lado or 1
		local otra: number, remata: number = g.d.otra or 0.6, g.d.remata or 0.65
		local fin = otra + remata
		local x1 = -lado -- de qué lado queda la primera mano
		-- 1. la primera: sube por encima del hombro, se congela y barre
		local sube1 = Curva.suave(tramo(u, 0.12, 0.62))
		local pega1 = Curva.cae(tramo(t, -0.06, 0.07))
		local cae1 = tramo(t, 0.07, 0.2)
		local arriba1, afuera1, pisa1 = V(x1 * 12.5, 18, -5.5), V(x1 * 11, 7, -15.5), V(x1 * 2.6, 2, -12.5)
		local en1 = if pega1 < 0.5 then arriba1:Lerp(afuera1, pega1 * 2) else afuera1:Lerp(pisa1, pega1 * 2 - 1)
		if t < 0.2 then
			mano(C, x1, en1, sube1 * (1 - cae1), -38 * sube1 + 60 * pega1)
		end
		if una(g, "pisa1", t >= 0.08) then
			plantar(j, pataDe(e, x1), j.suelo * V(pisa1.X, 0, pisa1.Z))
			pisada(j, e, pataDe(e, x1).p, 0.4)
			Marioneta.empujar(j, "hunde", -3)
		end
		local w1 = sube1 * (1 - Curva.suave(tramo(t, 0.1, 0.4)))
		pon(C, "pechoY", x1 * -15 * (1 - 2.1 * pega1), w1)
		pon(C, "pechoZ", x1 * 7 * (1 - 1.8 * pega1), w1)
		pon(C, "cadX", 7 - 11 * pega1, w1)
		pon(C, "cadY", x1 * -5 * (1 - 2 * pega1), w1)
		cabeza(C, V(x1 * -3 + x1 * 6 * pega1, 28.5 - 5 * pega1, -9.5 - 5 * pega1), 4 - 14 * pega1, x1 * (-10 + 26 * pega1), x1 * 8, w1)
		pon(C, "boca", 6 + 12 * pega1, w1)
		pon(C, "maza", V(x1 * -9 + x1 * 16 * pega1, 17 - 6 * pega1, 25), w1)
		pon(C, "tiembla", 0.7, tramo(u, 0.72, 0.8) * (1 - tramo(t, -0.06, 0)))
		if una(g, "zarpa1", t >= 0) then
			Jade.zarpa(j.suelo.Position, CFrame.Angles(0, rad(lado * 35), 0) * j.suelo.LookVector, lado, 30, 110, tonoDe(j))
			Dibujo.sonido("filo", e.pechoEn.Position, 0.7, 0.8)
		end
		-- 2. la otra, con todo el cuerpo detrás
		local x2 = lado
		local sube2 = Curva.suave(tramo(t, 0.12, 0.44))
		local pega2 = Curva.cae(tramo(t, otra - 0.07, otra + 0.06))
		local cae2 = tramo(t, otra + 0.06, otra + 0.2)
		local arriba2, afuera2, pisa2 = V(x2 * 13, 19, -4.5), V(x2 * 11.5, 7, -16.5), V(x2 * 2.8, 2, -14)
		local en2 = if pega2 < 0.5 then arriba2:Lerp(afuera2, pega2 * 2) else afuera2:Lerp(pisa2, pega2 * 2 - 1)
		if t > 0.1 and t < otra + 0.2 then
			mano(C, x2, en2, sube2 * (1 - cae2), -38 * sube2 + 60 * pega2)
		end
		if una(g, "pisa2", t >= otra + 0.07) then
			plantar(j, pataDe(e, x2), j.suelo * V(pisa2.X, 0, pisa2.Z))
			pisada(j, e, pataDe(e, x2).p, 0.5)
			Marioneta.empujar(j, "hunde", -4)
		end
		local w2 = sube2 * (1 - Curva.suave(tramo(t, otra + 0.1, otra + 0.32)))
		pon(C, "pechoY", x2 * -19 * (1 - 2.2 * pega2), w2)
		pon(C, "pechoZ", x2 * 8 * (1 - 1.9 * pega2), w2)
		pon(C, "cadX", 8 - 15 * pega2, w2)
		pon(C, "cadY", x2 * -8 * (1 - 2.1 * pega2), w2)
		pon(C, "cz", 1.2 - 4.4 * pega2, w2)
		cabeza(C, V(x2 * -4 + x2 * 8 * pega2, 29 - 6.5 * pega2, -8.5 - 6.5 * pega2), 6 - 18 * pega2, x2 * (-12 + 30 * pega2), x2 * 10, w2)
		pon(C, "boca", 8 + 14 * pega2, w2)
		pon(C, "maza", V(x2 * -11 + x2 * 20 * pega2, 18 - 8 * pega2, 24), w2)
		pon(C, "tiembla", 0.8, tramo(t, otra - 0.2, otra - 0.12) * (1 - tramo(t, otra - 0.07, otra)))
		if una(g, "zarpa2", t >= otra) then
			Jade.zarpa(j.suelo.Position, CFrame.Angles(0, rad(-lado * 35), 0) * j.suelo.LookVector, -lado, 30, 110, tonoDe(j))
			Dibujo.sonido("filo", e.pechoEn.Position, 0.6, 0.9)
		end
		-- 3. …y TRES: se alza sobre las patas de atrás y cae con las dos manos
		local alza = Curva.pasa(tramo(t, otra + 0.14, fin - 0.2))
		local cae = Curva.cae(tramo(t, fin - 0.1, fin))
		local w3 = tramo(t, otra + 0.14, otra + 0.24) * (1 - Curva.suave(tramo(t, fin + 0.25, fin + 0.7)))
		if t > otra + 0.14 and t < fin + 0.12 then
			local sueltas = alza * (1 - tramo(t, fin, fin + 0.1))
			for _, x in { -1, 1 } do
				mano(C, x, V(x * 9.5, 24, -8):Lerp(V(x * 5, 2, -14), cae), sueltas, -30 + 55 * cae)
			end
		end
		pon(C, "cadX", 33 * alza * (1 - cae) - 7 * cae * (1 - tramo(t, fin + 0.05, fin + 0.5)), w3)
		pon(C, "alto", 1.5 * alza * (1 - cae) - 2.2 * cae * (1 - Curva.suave(tramo(t, fin + 0.05, fin + 0.6))), w3)
		pon(C, "pechoX", 6 * alza * (1 - cae) - 6 * cae, w3)
		pon(C, "cz", 1.5 * alza - 3.5 * cae, w3)
		cabeza(C, V(0, 34, -4):Lerp(V(0, 24, -11), cae), 14 - 40 * cae, 0, 0, w3) -- la cabeza queda arriba, mirando sus manos: abajo taparía a quien pelea
		pon(C, "cabSigue", 1 - cae, w3)
		pon(C, "boca", 12 + 14 * cae, w3)
		alas(C, 0.25, 16 - 22 * cae, 8, w3)
		pon(C, "maza", V(0, 9 + 14 * cae, 30), w3)
		pon(C, "tiembla", 1, tramo(t, fin - 0.24, fin - 0.16) * (1 - tramo(t, fin - 0.1, fin)))
		if una(g, "manos", t >= fin) then
			for _, x in { -1, 1 } do
				plantar(j, pataDe(e, x), j.suelo * V(x * 5, 0, -14))
			end
			local donde = j.suelo * V(0, 0, -14)
			Jade.pisa(donde, 0.7, tonoDe(j))
			Cine.impacto(donde, coloresDe(j)[2])
			Marioneta.empujar(j, "hunde", -7)
		end
	end,
}

-- Cristales: levanta una mano y pisa; levanta la otra y pisa. Con la cabeza baja, mirando por donde corren.
acciones.cristales = {
	sigue = 1.5, entra = 0.14, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local lado: number, otra: number = g.d.lado or 1, (g.d.otra or 0.75) + 0.1
		local w = tramo(u, 0, 0.3) * (1 - Curva.suave(tramo(t, otra + 0.2, otra + 0.6)))
		for i, x in { -lado, lado } do
			local t0, pega = if i == 1 then -g.dur else 0.12, if i == 1 then 0 else otra
			local sube = Curva.suave(tramo(t, t0 + 0.1, pega - 0.3))
			local cae = Curva.cae(tramo(t, pega - 0.09, pega))
			local casa = V(x * 7.8, 2, -8.5)
			if t > t0 and t < pega + 0.1 then
				mano(C, x, (casa + V(x * 1.5, 13 * sube, 2.5 * sube)):Lerp(casa, cae), sube * (1 - tramo(t, pega, pega + 0.1)), -34 * sube * (1 - cae))
			end
			local s = sube * (1 - cae)
			mas(C, "pechoZ", x * 7 * s - x * 3 * vibra(t - pega, 1, 7, 16))
			mas(C, "pechoY", x * -6 * s)
			mas(C, "alto", 1.2 * s - 2.4 * cae * (1 - Curva.suave(tramo(t, pega, pega + 0.5))))
			mas(C, "cadX", 4 * s - 6 * cae * (1 - Curva.suave(tramo(t, pega, pega + 0.4))))
			if una(g, "pisa" .. i, t >= pega) then
				local x0 = pataDe(e, x)
				plantar(j, x0, j.suelo * V(casa.X, 0, casa.Z))
				Jade.pisa(x0.p, 0.7, tonoDe(j))
				Marioneta.empujar(j, "hunde", -6)
			end
		end
		-- la cabeza se va hacia el lado contrario de la mano que alza, alta: que no le tape la vista a quien tiene enfrente
		local mira = lado * (Curva.suave(tramo(u, 0.1, 0.6)) - 2 * Curva.suave(tramo(t, 0.15, 0.4)))
		cabeza(C, V(5 * mira, 25 + vibra(t, 1.6, 6, 20) + vibra(t - otra, 1.6, 6, 20), -11), -27, 0, -7 * mira, w)
		pon(C, "boca", 9, w)
		pon(C, "maza", V(0, 20, 24), w)
		alas(C, 0.7, 8, 0, w)
	end,
}

-- Aliento: se llena el pecho con la cabeza atrás, clava las garras, y sopla con el cuello estirado y bajo, barriendo medio patio.
-- Al final se le cae la cabeza al piso, jadeando.
acciones.aliento = {
	sigue = 5.9, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local d = g.d
		local sentido: number, sopla: number, angulo: number, veces: number, regreso: number, jadea: number = d.sentido or 1, d.sopla or 1.5, d.angulo or 104, d.veces or 1, d.regreso or 0.6, d.jadea or 1.7
		local fin = sopla * veces + regreso * (veces - 1)
		-- 1. inhala
		local llena = Curva.suave(tramo(u, 0.05, 0.7)) * (1 - tramo(t, -0.16, -0.02))
		cabeza(C, V(0, 30, -6.5), 20, sentido * 14, 0, llena)
		pon(C, "pechoX", 8, llena)
		pon(C, "alto", 0.8, llena)
		pon(C, "boca", 3 + 9 * tramo(u, 0.6, 0.9), llena)
		pon(C, "cz", 1.5, llena)
		pon(C, "garganta", 1 + tramo(u, 0.1, 0.8), tramo(u, 0, 0.2) * (1 - tramo(t, fin, fin + 0.3)))
		alas(C, 0.45, 14, 4, Curva.suave(tramo(u, 0.1, 0.7)) * (1 - Curva.suave(tramo(t, fin, fin + 0.5))))
		pon(C, "garraI", -12, tramo(u, 0.2, 0.5) * (1 - tramo(t, fin, fin + 0.3)))
		pon(C, "garraD", -12, tramo(u, 0.3, 0.6) * (1 - tramo(t, fin, fin + 0.3)))
		if t < 0 then
			e.cargaEn, e.cargaF = if u < 0.55 then e.pc[2]:Lerp(e.pc[4], tramo(u, 0.2, 0.55)) else e.bocaEn, tramo(u, 0.05, 0.95)
		end
		-- 2. sopla: la boca baja y adelante; el giro es el mismo que cuenta el servidor
		local pasada = math.min(math.floor(math.max(t, 0) / (sopla + regreso)), veces - 1)
		local tp = t - pasada * (sopla + regreso)
		local va = if pasada % 2 == 0 then sentido else -sentido
		local a = va * angulo * (0.5 - clamp(tp / sopla, 0, 1))
		local baja = Curva.cae(tramo(t, -0.16, 0)) * (1 - Curva.suave(tramo(t, fin, fin + 0.25)))
		local giro = gira(0, a, 0)
		cabeza(C, nucaDe(e, giro * V(0, 6.5, -22.5), -17, a), -17, a, -a * 0.12, baja)
		pon(C, "cabSigue", 0, baja)
		pon(C, "cabDuro", 1, baja)
		pon(C, "cuelloS", 0.2, baja)
		pon(C, "pechoX", -8, baja)
		pon(C, "pechoY", a * 0.3, baja)
		pon(C, "cadY", a * 0.1, baja)
		pon(C, "alto", -2.2, baja)
		pon(C, "cz", -2, baja)
		pon(C, "maza", V(a * 0.22, 8, 30), baja)
		local sale = t >= 0 and tp >= 0 and tp <= sopla and t < fin
		pon(C, "boca", if sale then 26 + 2 * sin(t * 43) else 5, baja)
		pon(C, "tiembla", if sale then 0.5 else 0, baja)
		if sale then
			e.soploA, e.soploB = e.bocaEn, j.suelo * (giro * V(0, 0, -40))
			if una(g, "ruge" .. pasada, true) then
				Dibujo.sonido("dragon", e.bocaEn, 1.15, 0.8)
			end
		elseif t > 0 and t < fin then -- entre una pasada y otra vuelve a juntar fuego
			e.cargaEn, e.cargaF = e.bocaEn, tramo(tp, sopla, sopla + regreso)
		end
		-- 3. se le cae la cabeza: jadea con humo en la nariz
		local tj = t - fin
		local w = Curva.cae(tramo(tj, 0.02, 0.3)) * (1 - Curva.suave(tramo(tj, jadea - 0.05, jadea + 0.45)))
		local jadeo = sin(tj * 9)
		tendida(C, w, -va, jadeo)
		pon(C, "boca", 9 + 5 * jadeo, w)
		pon(C, "garganta", 0.5 + 0.4 * jadeo, w)
		alas(C, 0.85, -8, 0, w)
		pon(C, "maza", V(va * 6, 3.5, 27), w)
		pon(C, "colaOnda", 0.2, w)
		if una(g, "cae", tj >= 0.3) then
			polvo(j, e.cabezaEn - V(0, 3, 0), 8, 0.5)
			Dibujo.sacudir(0.4, e.cabezaEn)
		end
		if tj > 0.3 and tj < jadea and una(g, "humo" .. math.floor(tj / 0.35), true) then
			Pixel.cubos(j.libre.Cabeza * (NARIZ - e.pv.Cabeza), 3, Pixel.VAPOR, 0.35, 0.5, 0.7, { sube = 3 })
		end
	end,
}

-- Coletazo y mazazo: se enrosca, gira y la cola barre a ras del piso; luego la alza como alacrán, apunta y la clava. Clavada, jala
-- y no puede; al final la arranca de un tirón.
acciones.coletazo = {
	sigue = 6.1, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local d = g.d
		local lado: number, veces: number, barre: number, regresa: number = d.lado or 1, d.veces or 1, d.barre or 0.55, d.regresa or 0.65
		local sigue: number, cae: number, clavada: number = d.sigue or 0.55, d.cae or 0.6, d.clavada or 1.9
		local tB = barre + (veces - 1) * (regresa + barre) -- acabó de barrer
		local tC = tB + sigue + cae -- cae la maza
		local S = j.suelo
		-- 1. se enrosca: la cola se junta del lado contrario y la cadera toma vuelo
		local junta = Curva.suave(tramo(u, 0.05, 0.75))
		local w1 = junta * (1 - tramo(t, -0.03, 0.05))
		pon(C, "maza", V(-lado * 13.5, 4.5, 6), w1)
		pon(C, "colaOnda", 0, tramo(u, 0, 0.4) * (1 - tramo(t, tB, tB + 0.3)))
		pon(C, "cadY", -lado * 13, w1)
		pon(C, "pechoY", lado * 9, w1)
		pon(C, "alto", -2.2, w1)
		pon(C, "cadZ", -lado * 5, w1)
		cabeza(C, V(-lado * 5, 22, -12), -8, -lado * 38, 0, w1)
		pon(C, "tiembla", 0.7, tramo(u, 0.8, 0.88) * (1 - tramo(t, -0.04, 0)))
		-- 2. barre: la maza va por donde el servidor dice que pasa el golpe; él gira debajo
		if t >= 0 and t < tB + 0.02 then
			if not d.atras0 then
				d.atras0 = -S.LookVector
				Dibujo.sonido("viento", e.caderaEn.Position, 1.6, 0.8)
			end
			local n = math.min(math.floor(t / (barre + regresa)), veces - 1)
			local f = clamp((t - n * (barre + regresa)) / barre, 0, 1)
			local p = if n % 2 == 0 then f else 1 - f
			local dir = S:VectorToObjectSpace(CFrame.Angles(0, rad(lado * 220 * p), 0) * (d.atras0 :: Vector3))
			local largo = 16 + 25 * Curva.frena(tramo(t, 0, 0.14))
			C.maza = V(dir.X * largo, 2.7, dir.Z * largo)
			C.mazaSigue, C.mazaDuro, C.colaAlza = 0, 1, -0.9
			C.colaT = 1 + 0.72 * Curva.frena(tramo(t, 0, 0.14))
			local gira0 = sin(math.pi * f) * (if n % 2 == 0 then 1 else -1)
			C.cadZ, C.pechoZ = lado * 7 * gira0, lado * 4 * gira0
			C.alto -= 1.6
			C.cabX, C.boca = -6, 14
			alas(C, 0.6, 6, 0, 1)
		end
		-- 3. de espaldas: te mira por encima del hombro, alza la maza, te sigue con ella y se fija
		local punto = g.punto
		local pl = if punto then aqui(j, punto) else V(0, 0, 30)
		local hombro = if pl.X >= 0 then 1 else -1
		local w3 = Curva.suave(tramo(t, tB, tB + 0.3)) * (1 - tramo(t, tC - 0.1, tC - 0.02))
		local fija = tramo(t, tB + sigue, tB + sigue + 0.15)
		local sobre = V(clamp(pl.X, -18, 18) * 0.45, 0, math.max(pl.Z, 12) * 0.42)
		pon(C, "maza", V(sobre.X, 27 + 2.5 * fija + 0.8 * sin(t * 9), sobre.Z + 4), w3)
		pon(C, "colaAlza", 1.6, w3)
		pon(C, "colaT", 1.28, w3)
		pon(C, "mazaDuro", 0.4, w3)
		pon(C, "tiembla", 0.6, fija * tramo(t, tC - 0.3, tC - 0.2) * (1 - tramo(t, tC - 0.1, tC)))
		local wM = Curva.suave(tramo(t, tB - 0.1, tB + 0.35)) * (1 - Curva.suave(tramo(t, tC + clavada + 0.2, tC + clavada + 0.6)))
		cabeza(C, V(hombro * 8.5, 22.5, -5.5), -12, -hombro * 128, hombro * 10, wM)
		pon(C, "pechoY", -hombro * 14, wM)
		pon(C, "cuelloS", 0.5, wM)
		pon(C, "alto", -1.2, wM)
		alas(C, 1, -6, 0, wM)
		-- 4. la clava justo ahí; clavada, jala y no puede
		local tk = t - tC
		if t >= tC - 0.1 and tk < clavada + 0.25 then
			local golpe = Curva.cae(tramo(tk, -0.1, 0))
			local suelta = Curva.frena(tramo(tk, clavada, clavada + 0.22))
			local base = V(0, e.pv.Cola1.Y, e.pv.Cola1.Z)
			local lejos = (V(pl.X, 2.7, pl.Z) - base).Magnitude
			C.colaT = clamp((lejos + 1.5) / 22.6, 1, 1.9)
			C.maza = V(sobre.X, 29, sobre.Z + 4):Lerp(V(pl.X, 2.7, pl.Z), golpe):Lerp(V(pl.X * 0.6, 14, pl.Z * 0.7), suelta)
			C.mazaSigue, C.mazaDuro, C.colaAlza, C.colaOnda = 0, 1 - 0.6 * suelta, 0.2 + 1.2 * (1 - golpe), 0
			if tk > 0 and tk < clavada then
				local jala = math.max(0, sin(tk * 5.3)) ^ 2 * tramo(tk, 0.25, 0.5) -- cada tirón, más desesperado
				local harto = tramo(tk, clavada * 0.55, clavada)
				C.cz = -2.3 * jala
				C.cadX = -4 * jala
				C.alto -= 1.5 * jala
				C.cadZ = 3 * sin(tk * 5.3 * 2) * jala + 2.5 * harto * sin(tk * 23)
				C.boca = 6 + 12 * jala
				mas(C, "cabZ", 9 * harto * sin(tk * 21))
				C.tiembla = 0.5 * jala
			end
			mas(C, "cz", -4.2 * vibra(tk - clavada, 1, 5, 11))
		end
		if una(g, "clava", tk >= 0) and punto then
			Jade.maza(V(punto.X, S.Y, punto.Z), tonoDe(j))
			Cine.impacto(punto, coloresDe(j)[2])
			Marioneta.empujar(j, "hunde", -5)
		end
		if una(g, "arranca", tk >= clavada) and punto then
			polvo(j, V(punto.X, S.Y + 1, punto.Z), 12, 0.8)
			Dibujo.sonido("rocas", punto, 0.9, 0.7)
		end
	end,
}

-- Salto: se agazapa como gato, mide, brinca y cae con las cuatro patas. Se hunde sobre ellas y se recupera.
acciones.salto = {
	sigue = 0.75, entra = 0.16, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local brinca: number = g.d.brinca or 0.5
		local punto = g.punto
		local pl = if punto then aqui(j, punto) else V(0, 0, -20)
		local hacia = clamp(math.deg(math.atan2(-pl.X, -pl.Z)), -50, 50)
		local f = tramo(t, -brinca, 0)
		local agacha = Curva.suave(tramo(u, 0.04, 0.4)) * (1 - tramo(t, -brinca - 0.04, -brinca + 0.06))
		local menea = sin(t * 17) * tramo(u, 0.3, 0.5)
		pon(C, "alto", -3.4, agacha)
		pon(C, "cadX", -12, agacha) -- la cadera arriba y el pecho al piso
		pon(C, "cadZ", 3.5 * menea, agacha)
		pon(C, "cz", 2.4, agacha)
		pon(C, "pechoX", -6, agacha)
		cabeza(C, V(0, 9.5, -19), 6, hacia * 0.7, 0, agacha)
		pon(C, "boca", 5, agacha)
		pon(C, "maza", V(2.2 * menea, 22, 22), agacha)
		pon(C, "colaAlza", 1, agacha)
		alas(C, 1, -8, 0, agacha)
		pon(C, "tiembla", 0.6, tramo(t, -brinca - 0.2, -brinca - 0.12) * (1 - tramo(t, -brinca - 0.03, -brinca)))
		if una(g, "sale", t >= -brinca) then
			for _, x in e.patas do
				if not x.del then
					polvo(j, x.p, 5, 0.6)
				end
			end
			Dibujo.sonido("aleteo", e.pechoEn.Position, 0.7, 0.7)
		end
		-- en el aire: se estira al subir y recoge las patas; al bajar las saca
		if t > -brinca and t < 0.02 then
			C.alto = 14 * sin(math.pi * f) ^ 0.85
			C.aire = tramo(f, 0.02, 0.2) * (1 - Curva.acelera(tramo(f, 0.72, 0.99)))
			C.cadX = 20 - 34 * Curva.suave(f)
			C.pechoX = 6 - 10 * f
			cabeza(C, V(0, 25 - 6 * f, -16), -8 - 14 * f, hacia * 0.4, 0, 1)
			C.boca = 16
			C.maza = V(0, 14 + 10 * f, 30)
			alas(C, 0.55 - 0.3 * sin(math.pi * f), 16, 0, 1)
		end
		-- cae: el cuerpo se va hasta el piso y regresa
		local cae = (1 - Curva.suave(tramo(t, 0.02, 0.6)))
		if t >= 0 then
			mas(C, "alto", -4.6 * cae * Curva.frena(tramo(t, 0, 0.07)))
			mas(C, "cadX", -5 * cae)
			mas(C, "pechoX", -5 * cae)
			cabeza(C, V(0, 14, -19), -10, 0, 0, cae)
			pon(C, "maza", V(0, 6, 31), cae)
			alas(C, 0.5, 20 * cae, 6, cae)
		end
		if una(g, "cae", t >= 0) then
			local donde = if punto then V(punto.X, j.suelo.Y, punto.Z) else j.suelo.Position
			Jade.pisa(donde, 1, tonoDe(j))
			Cine.impacto(donde, coloresDe(j)[2])
			Marioneta.empujar(j, "hunde", -4)
		end
	end,
}

-- Te tiene encima: bate las alas contra el piso y brinca hacia atrás.
acciones.atras = {
	sigue = 0.75, entra = 0.12, sale = 0.35,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local brinca: number = g.d.brinca or 0.4
		local sube = Curva.suave(tramo(u, 0.05, 0.75))
		local bate = Curva.cae(tramo(t, -0.07, 0.05))
		local w = sube * (1 - Curva.suave(tramo(t, brinca, brinca + 0.3)))
		alas(C, 0, 34 - 52 * bate, -8 + 34 * bate, w)
		pon(C, "cadX", 9 * (1 - bate) + 10 * bate, w)
		pon(C, "alto", -1.6 * (1 - bate), w)
		cabeza(C, V(0, 24, -13), -18, 0, 0, w)
		pon(C, "boca", 12, w)
		local f = tramo(t, 0, brinca)
		if t > 0 and t < brinca + 0.02 then
			C.alto = 6.5 * sin(math.pi * f)
			C.aire = tramo(f, 0.03, 0.25) * (1 - Curva.acelera(tramo(f, 0.7, 0.99)))
			C.maza = V(0, 18, 26)
		end
		mas(C, "alto", -2.6 * vibra(t - brinca, 1, 6, 9))
		if una(g, "bate", t >= 0) then
			aletazo(j, (j.suelo.LookVector - V(0, 1.4, 0)).Unit, 1)
			polvo(j, j.suelo * V(0, 0.5, -9), 12, 0.9)
		end
		if una(g, "cae", t >= brinca) then
			pisada(j, e, j.suelo.Position, 0.5)
		end
	end,
}

-- Suelta la perla: se alza, el aro se cierra sobre ella y la avienta con el pecho. Lo demás lo hace ella sola (ver `armar`).
acciones.perla = {
	sigue = 0.45, entra = 0.15, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, u: number, _: Gesto)
		local alza = Curva.suave(tramo(u, 0.05, 0.5)) * (1 - tramo(t, -0.34, -0.26))
		local lanza = Curva.cae(tramo(t, -0.36, -0.28)) * (1 - Curva.suave(tramo(t, -0.1, 0.4)))
		pon(C, "cadX", 10, alza)
		pon(C, "pechoX", 7, alza)
		cabeza(C, V(0, 30, -8), -24, 0, 0, alza) -- la mira, bajo su barbilla
		pon(C, "aro", 0.72, tramo(u, 0.05, 0.4) * (1 - tramo(t, -0.3, -0.1)))
		alas(C, 0.3, 14, 6, math.max(alza, lanza))
		pon(C, "pechoX", -8, lanza)
		pon(C, "cz", -2.2, lanza)
		cabeza(C, V(0, 24, -17), 4, 0, 0, lanza)
		pon(C, "boca", 18, lanza)
		pon(C, "tiembla", 0.5, lanza)
	end,
}

-- El espíritu: se enrosca hacia atrás juntando luz y lanza la cabeza al frente con la boca abierta del todo. Y otra vez.
acciones.espiritu = {
	sigue = 1.7, entra = 0.16, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local e: Suyo = j.propio
		local otros: number = g.d.otros or 0.95
		for i, t0 in { 0, otros } do
			local desde = if i == 1 then -g.dur else 0.3
			local junta = Curva.suave(tramo(t, desde + 0.05, t0 - 0.22)) * (1 - tramo(t, t0 - 0.08, t0))
			local lanza = Curva.cae(tramo(t, t0 - 0.08, t0 + 0.02)) * (1 - Curva.suave(tramo(t, t0 + 0.22, t0 + (if i == 1 then 0.4 else 0.65))))
			local fuerza = if i == 1 then 1 else 1.25
			cabeza(C, V(0, 27.5, -3.5), -22, 0, 6 * sin(t * 13), junta)
			pon(C, "cuelloS", 1.6, junta)
			pon(C, "cz", 2.2, junta)
			pon(C, "cadX", 6, junta)
			pon(C, "boca", 4, junta)
			pon(C, "garganta", 1.8, junta)
			alas(C, 0.4, 10, -6, junta)
			pon(C, "tiembla", 0.7, tramo(t, t0 - 0.2, t0 - 0.12) * (1 - tramo(t, t0 - 0.08, t0)))
			cabeza(C, V(0, 23, -15), -9, 0, (if i == 2 then 14 * vibra(t - t0, 1, 7, 30) else 0), lanza) -- por encima de quien pelea: más abajo le atraviesa la cámara
			pon(C, "cuelloS", 0.4, lanza)
			pon(C, "cabDuro", 1, lanza)
			pon(C, "cz", -2.2 * fuerza, lanza)
			pon(C, "cadX", -6 * fuerza, lanza)
			pon(C, "alto", -1.8, lanza)
			pon(C, "boca", 32, lanza)
			pon(C, "maza", V(0, 20, 27), lanza)
			alas(C, 0.1, 22, 12, lanza)
			if t > desde and t < t0 then
				e.cargaEn, e.cargaF = e.bocaEn, tramo(t, desde, t0 - 0.05)
			end
			if una(g, "sale" .. i, t >= t0) then
				Dibujo.sonido("dragon", e.bocaEn, 1.3, 0.8)
				Marioneta.empujar(j, "hunde", -3)
			end
		end
	end,
}

-- Caída del cielo: tres aletazos, despega hasta perderse, su sombra te sigue, se fija, y cae a plomo. Queda hundido hasta las rodillas.
acciones.caida = {
	sigue = 6.1, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local d = g.d
		local tH: number = (d.sigue or 1.5) + (d.fija or 0.75)
		local hundido: number = d.hundido or 3
		local T = t + g.dur
		-- 1. tres aletazos: en cada uno el cuerpo se levanta un poco más
		if t < 0 then
			local cada = g.dur / 3
			local k = math.floor(T / cada)
			local f = (T - k * cada) / cada
			local baja = Curva.cae(tramo(f, 0.55, 0.85))
			local w = tramo(u, 0, 0.12)
			alas(C, 0, 36 * Curva.suave(tramo(f, 0, 0.5)) * (1 - baja) - 16 * baja * (1 - tramo(f, 0.85, 1)), 6 + 22 * baja, w)
			pon(C, "alto", -1.8 * (1 - baja) + (0.8 + 0.7 * k) * baja, w)
			pon(C, "cadX", 4 + 5 * k * baja, w)
			cabeza(C, V(0, 29, -10), 22, 0, 0, w)
			pon(C, "maza", V(0, 8 + 8 * baja, 30), w)
			if una(g, "bate" .. k, f >= 0.7) then
				aletazo(j, V(0, -1, 0), 0.6 + 0.2 * k)
				polvo(j, j.suelo * V(0, 0.5, 0), 8, 0.7 + 0.2 * k)
			end
		end
		-- 2. despega; arriba ya no se le ve: sólo su sombra, que crece cuando va a caer
		local cae = tramo(t, tH - 0.24, tH)
		if t >= 0 and t < tH then
			C.alto = if cae > 0 then (CIELO + 8) * (1 - cae) else (CIELO + 14) * Curva.acelera(tramo(t, 0, 0.5)) ^ 0.5
			C.aire = 1 - Curva.acelera(tramo(cae, 0.7, 1))
			C.cadX = if cae > 0 then -4 else 24
			local ala0 = sin(t * 21)
			alas(C, if cae > 0 then 1 else 0, if cae > 0 then -10 else 12 + 26 * ala0, 10, 1)
			cabeza(C, V(0, 27, -14), if cae > 0 then -30 else 20, 0, 0, 1)
			C.maza = V(0, if cae > 0 then 24 else 2, 28)
			C.sombra = tramo(t, 0.05, 0.35) * (0.7 + 0.3 * tramo(t, tH - (d.fija or 0.75), tH)) -- desde que se va se ve bien por dónde te sigue
			C.boca = 14
		end
		if una(g, "cae", t >= tH) then
			local donde = j.suelo.Position
			Jade.pisa(donde, 1, tonoDe(j))
			Cine.impacto(donde, coloresDe(j)[2])
			polvo(j, donde + V(0, 1, 0), 16, 1.2)
		end
		-- 3. hundido: las patas metidas hasta la rodilla; se retuerce queriendo salir, y sale de un jalón
		local th = t - tH
		if th >= 0 then
			local sale = Curva.pasa(tramo(th, hundido - 0.1, hundido + 0.45))
			local w = 1 - Curva.suave(tramo(th, hundido + 0.3, hundido + 0.8))
			local lucha = tramo(th, 0.5, 0.9) * (1 - sale)
			local jalon = sin(th * 4.2)
			pon(C, "hondo", 4.6 * (1 - sale) * Curva.frena(tramo(th, 0, 0.08)), 1)
			pon(C, "alto", -1.4 * (1 - tramo(th, 0.1, 0.7)) + 0.7 * math.abs(jalon) * lucha, w)
			pon(C, "cadZ", 6 * jalon * lucha, w)
			pon(C, "pechoZ", -5 * sin(th * 4.2 + 0.9) * lucha, w)
			pon(C, "cadX", 5 * math.max(0, sin(th * 2.1)) * lucha, w)
			pon(C, "pechoY", 6 * sin(th * 2.1) * lucha, w)
			cabeza(C, V(7 * sin(th * 2.1), 19 + 3 * jalon * lucha, -17), -14, 26 * sin(th * 2.1), 10 * jalon, w * (1 - sale))
			pon(C, "boca", 8 + 8 * math.max(0, jalon), w)
			alas(C, 0.55 + 0.2 * jalon * lucha, 4 + 10 * math.abs(jalon) * lucha, 0, w)
			pon(C, "maza", V(8 * sin(th * 4.2 + 2), 9 + 5 * math.abs(jalon), 26), w)
			pon(C, "tiembla", 0.4 * math.abs(jalon) * lucha, w)
			if una(g, "sale", th >= hundido) then
				polvo(j, j.suelo * V(0, 1, 0), 16, 1)
				Dibujo.sonido("rocas", j.suelo.Position, 0.8, 0.8)
			end
		end
	end,
}

-- Vendaval: se planta, abre las alas todo lo que dan y las bate al frente; cada aletazo lo echa hacia atrás.
acciones.vendaval = {
	sigue = 3.3, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, u: number, g: Gesto)
		local tandas: number, entre: number = g.d.tandas or 4, g.d.entre or 0.8
		local fin = (tandas - 1) * entre
		local w = Curva.suave(tramo(u, 0.05, 0.5)) * (1 - Curva.suave(tramo(t, fin + 0.3, fin + 0.8)))
		local k = clamp(math.floor((t + entre * 0.5) / entre), 0, tandas - 1) -- cuál aletazo
		local tk = t - k * entre
		local atras = if k == 0 then Curva.suave(tramo(u, 0.3, 0.85)) else Curva.suave(tramo(tk, -entre * 0.5, -0.16))
		local bate = Curva.cae(tramo(tk, -0.09, 0.03))
		local va = atras * (1 - bate)
		alas(C, 0, 22 + 12 * va - 26 * bate * (1 - tramo(tk, 0.1, 0.4)), -24 * va + 40 * bate * (1 - tramo(tk, 0.12, 0.4)), w)
		pon(C, "alto", -1.6 + 1.2 * va, w)
		pon(C, "cadX", 8 * va - 6 * bate * (1 - tramo(tk, 0.1, 0.4)), w)
		pon(C, "cz", -1.4 * va + 3.2 * bate * (1 - Curva.suave(tramo(tk, 0.05, 0.4))), w) -- el esfuerzo: se va hacia atrás
		pon(C, "pechoX", 6 * va - 8 * bate * (1 - tramo(tk, 0.1, 0.4)), w)
		cabeza(C, V(0, 25 - 7 * bate * (1 - tramo(tk, 0.1, 0.4)), -14), -6 - 12 * bate, 0, 0, w)
		pon(C, "boca", 6 + 14 * bate, w)
		pon(C, "maza", V(0, 5 + 14 * bate * (1 - tramo(tk, 0.1, 0.4)), 30), w)
		pon(C, "garraI", -12, w)
		pon(C, "garraD", -12, w)
		for i = 0, tandas - 1 do
			if una(g, "bate" .. i, t >= i * entre) then
				aletazo(j, j.suelo.LookVector, 1)
				Marioneta.empujar(j, "hunde", -2.5)
			end
		end
	end,
}

-- Sonó una campana: se encoge, sacude la cabeza, se tapa las orejas con las garras y acaba con la cabeza en el piso.
-- Aquí el aviso es lo que dura tirado: el tiempo 0 es cuando se levanta.
acciones.aturdido = {
	sigue = 0.7, entra = 0.12, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local encoge = Curva.frena(tramo(T, 0, 0.14)) * (1 - tramo(T, 0.75, 1.05))
		local sacude = sin(T * 26) * (1 - tramo(T, 0.5, 0.9))
		cabeza(C, V(0, 17, -12.5), -22, 24 * sacude, 16 * sin(T * 26 + 1), encoge)
		pon(C, "alto", -3.4, encoge)
		pon(C, "pechoX", -4, encoge)
		pon(C, "boca", 16, encoge)
		pon(C, "tiembla", 1, encoge)
		pon(C, "cuelloS", 1.5, encoge)
		-- las garras a las orejas
		local tapa = Curva.suave(tramo(T, 0.2, 0.5)) * (1 - Curva.suave(tramo(T, 1.05, 1.5)))
		if T < 1.5 then
			for _, x in { -1, 1 } do
				mano(C, x, V(x * 5.6, 16.5, -13.5), tapa, -50)
			end
		end
		if una(g, "manos", T >= 1.5) then
			for _, x in { -1, 1 } do
				plantar(j, pataDe(e, x), j.suelo * V(x * 8, 0, -10))
			end
		end
		-- y se va al piso, mareado
		local w = Curva.suave(tramo(T, 0.85, 1.25)) * (1 - Curva.suave(tramo(t, -0.25, 0.3)))
		tendida(C, w, 1, sin(T * 3.1))
		pon(C, "cabZ", 30 + 14 * sin(T * 2.3), w)
		pon(C, "cabY", 10 * sin(T * 1.7), w)
		pon(C, "boca", 7 + 3 * sin(T * 3.1), w)
		pon(C, "ojos", 0.35 + 0.3 * sin(T * 13), tramo(T, 0.3, 0.6) * (1 - tramo(t, -0.2, 0.1)))
		alas(C, 0.8, -12, 0, math.max(encoge, w))
		pon(C, "maza", V(7 * sin(T * 1.3), 3.2, 27), w)
		pon(C, "colaOnda", 0.3, w)
		-- se levanta sacudiéndose
		mas(C, "cabY", 18 * vibra(t + 0.1, 1, 4, 22))
		if una(g, "cae", T >= 1.2) then
			polvo(j, e.cabezaEn - V(0, 3, 0), 8, 0.5)
			Dibujo.sacudir(0.4, e.cabezaEn)
		end
	end,
}

-- Le rajaron la perla: se le va la luz de golpe, se le doblan las cuatro patas y se desploma de lado. Se levanta pesado.
acciones.desplome = {
	sigue = 0.9, entra = 0.1, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		if una(g, "raja", true) then
			e.rajada = j.reloj
			Pixel.destello(e.pechoEn.Position, 5, coloresDe(j), 0.3)
			Dibujo.sonido("vidrio", e.pechoEn.Position, 0.8, 1)
		end
		local cae = Curva.cae(tramo(T, 0.12, 0.6))
		local w = 1 - Curva.suave(tramo(t, -0.5, 0.6))
		local respira = sin(T * 2.4)
		pon(C, "luz", 0.12 + 0.5 * tramo(t, -0.6, 0.3), tramo(T, 0, 0.06) * (1 - tramo(t, 0, 0.6)))
		pon(C, "ojos", 0.1 + 0.9 * tramo(t, -0.3, 0.2), tramo(T, 0, 0.06) * (1 - tramo(t, 0, 0.5)))
		pon(C, "garganta", 0.15, tramo(T, 0, 0.06) * (1 - tramo(t, -0.2, 0.5)))
		pon(C, "tiembla", 0.8, tramo(T, 0, 0.1) * (1 - tramo(T, 0.3, 0.6)))
		-- primero se le doblan las de adelante, luego todo se va de lado
		pon(C, "alto", -PANZA * cae - 1.5 * tramo(T, 0, 0.2) + 0.2 * respira, w)
		pon(C, "cadX", -9 * sin(math.pi * tramo(T, 0.1, 0.65)), w)
		pon(C, "cadZ", 19 * Curva.cae(tramo(T, 0.3, 0.75)), w)
		pon(C, "pechoZ", 8 * cae, w)
		pon(C, "echado", cae, w)
		tendida(C, Curva.cae(tramo(T, 0.2, 0.72)) * w, -1, respira)
		pon(C, "alto", -PANZA * cae + 0.2 * respira, w)
		pon(C, "cabZ", -62, cae * w)
		pon(C, "boca", 10, cae * w)
		alas(C, 0.62, -22, -8, cae * w)
		pon(C, "alaDif", 14, cae * w)
		pon(C, "maza", V(9, 3, 26), cae * w)
		pon(C, "colaOnda", 0, cae * w)
		if una(g, "cae", T >= 0.62) then
			local donde = j.suelo.Position
			Jade.pisa(donde, 0.8, tonoDe(j))
			polvo(j, donde + V(0, 1, 0), 14, 0.9)
		end
		-- se levanta pesado: primero la cabeza
		mas(C, "cadX", 7 * sin(math.pi * tramo(t, -0.5, 0.5)))
	end,
}

-- Se le rompe la piel de estatua: se congela, las grietas se prenden desde el pecho, revientan el peto, las tejas y los estandartes,
-- brotan los cristales, nacen las plumas de luz, la perla sale a flotar, y ruge al cielo.
-- Al romperse sacude el patio: los dos pilares del fondo tiemblan cada vez más y se vienen abajo en bloques, donde avisó el servidor.
local SACUDE, PILARES = 0.9, 1.4 -- desde que empieza a transformarse (igual que en server/Jefes/JefeDragon)
local BLOQUES = { C3("#7A8A80"), C3("#66766C"), C3("#8C9C90") }
local function tirarPilares(j: Jefe, falta: number)
	type Suelta = { p: BasePart, de: CFrame, eje: CFrame }
	local lista: { Suelta } = {}
	local montones = Paisaje.montones(j.tipo, true)
	for _, m in montones do
		for _, p in m.partes do
			table.insert(lista, { p = p, de = p.CFrame, eje = CFrame.new(m.cf.Position) })
		end
		Dibujo.sonido("rocas", m.cf.Position, 0.7, 0.7)
	end
	local t = 0
	Pixel.animar(function(dt: number, partes: { BasePart }, cfs: { CFrame })
		t += dt
		if t < falta then
			local f = 3.2 * (t / falta) ^ 2
			local ladea = gira(f * sin(t * 47), 0, f * sin(t * 39 + 1))
			for _, x in lista do
				table.insert(partes, x.p)
				table.insert(cfs, x.eje * ladea * x.eje:Inverse() * x.de)
			end
			return true
		end
		for _, x in lista do
			x.p.CFrame = x.de -- si la pelea vuelve a empezar, regresan derechos
		end
		Paisaje.montones(j.tipo, false)
		for _, m in montones do
			local p = m.cf.Position
			local trozos: { Pixel.Trozo } = {}
			for i = 0, 7 do -- cuatro pisos, cada uno partido a la mitad
				local piso, lado = i // 2, if i % 2 == 0 then 1 else -1
				local cf = CFrame.new(p.X, 2.4 + piso * 4.8, p.Z) * CFrame.Angles(0, AZAR:NextNumber(-0.3, 0.3) + piso * 1.57, 0)
				local tam = V(4.5, 4.6, 9) * AZAR:NextNumber(0.72, 1)
				local parte = Dibujo.parte(Enum.PartType.Block, tam, cf * CFrame.new(lado * 2.4, 0, 0), BLOQUES[1 + i % 3], Enum.Material.Slate, 0)
				local hacia = cf.RightVector * lado
				table.insert(trozos, {
					partes = { parte }, rel = { CFrame.identity }, cf = parte.CFrame, medio = tam.Y / 2,
					v = hacia * AZAR:NextNumber(4, 9) + V(0, AZAR:NextNumber(0, 5) + piso * 2, 0), w = V(hacia.Z, 0, -hacia.X) * AZAR:NextNumber(0.6, 1.8),
				})
			end
			Pixel.trozos(trozos, 2.6, function(q: Vector3, tam: number)
				Pixel.polvo(q, 3, tam, 6, PIEDRA)
			end)
			Pixel.polvo(V(p.X, 6, p.Z), 10, 4, 12, PIEDRA)
			Dibujo.sonido("derrumbe", p, 0.8, 0.9)
		end
		return false
	end)
end
local BROTAN = { "CristalLomo", "CristalCadera" }
local PLUMAS = { "AlaLuzD3", "AlaLuzI3", "AlaLuzD2", "AlaLuzI2", "AlaLuzD1", "AlaLuzI1" }
acciones.fase = {
	sigue = 0.6, entra = 0.05, sale = 0.5, cambia = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local rompe: number, tRuge: number = g.d.rompe or 0.9, g.d.ruge or 2.8
		-- 1. estatua otra vez: todo se apaga
		pon(C, "tieso", 1, 1 - tramo(T, rompe - 0.05, rompe))
		pon(C, "luz", tramo(T, 0.2, 0.5), 1 - tramo(T, 0.5, 0.6))
		pon(C, "ojos", tramo(T, 0.2, 0.5), 1 - tramo(T, 0.5, 0.6))
		pon(C, "garganta", 0.2, 1 - tramo(T, rompe, rompe + 0.3))
		if una(g, "grietas", T >= 0.28) and j.fase ~= 2 then -- las grietas ya están ahí, oscuras, antes de prenderse
			e.cambiando = true
			local grupo = j.fases[2]
			if grupo then
				grupo.Parent = j.modelo
			end
			for _, n in BROTAN do
				j.tallas[n] = 0.02
			end
			for _, n in PLUMAS do
				j.tallas[n] = 0.02
			end
			j.tallas.AroPerla = 0.02
			Dibujo.sonido("hielo", e.pechoEn.Position, 0.7, 0.8)
		end
		pon(C, "prende", tramo(T, 0.3, rompe + 0.1) * 1.6, if T < rompe + 0.1 then 1 else 0)
		pon(C, "tiembla", tramo(T, 0.3, rompe) * 1.3, 1 - tramo(T, rompe, rompe + 0.1))
		pon(C, "aro", 0, 1 - tramo(T, 2.4, 2.55))
		pon(C, "perlaSale", Curva.pasa(tramo(T, 2.4, 2.9)), 1)
		-- 2. revienta
		if una(g, "rompe", T >= rompe) then
			Pixel.trozos(Marioneta.sueltos(j, PRIMERA, 26), 1.6, function(p: Vector3)
				Pixel.polvo(p, 4, 3, 0.6, PIEDRA)
			end)
			if j.fase ~= 2 then
				Marioneta.fase(j, 2)
			end
			e.cambiando = true
			Pixel.cubos(e.pechoEn.Position + V(0, 3, 0), 26, PIEDRA, 1.5, 0.9, 1.1, { material = Enum.Material.Slate })
			Pixel.cubos(e.pechoEn.Position + V(0, 6, 0), 14, TELA, 1.2, 0.7, 1, { sube = 5 })
			Cine.impacto(e.pechoEn.Position, Pixel.DRAGON[2])
			Dibujo.sonido("derrumbe", e.pechoEn.Position, 0.9, 1)
			Marioneta.empujar(j, "hunde", -6)
		end
		if una(g, "pilares", T >= SACUDE) then
			tirarPilares(j, math.max(PILARES - T, 0.05))
		end
		e.matiz = Curva.suave(tramo(T, rompe, rompe + 0.5))
		local w = tramo(T, rompe, rompe + 0.12) * (1 - Curva.suave(tramo(t, 0.1, 0.6)))
		-- se encorva con cada brote: le duele
		local brote = Curva.frena(tramo(T, 1.4, 1.5)) * (1 - Curva.suave(tramo(T, 1.6, 2.1)))
		pon(C, "alto", -1.5 - 2.5 * brote, w)
		pon(C, "cadX", -3 - 6 * brote, w)
		pon(C, "pechoX", -5 - 5 * brote, w)
		cabeza(C, V(0, 17, -17), -24, 12 * sin(T * 9), 8 * sin(T * 13), w * (1 - tramo(T, 2.45, tRuge - 0.05)))
		pon(C, "boca", 8, w)
		pon(C, "luz", 1.3 + 0.4 * sin(T * 23), w)
		-- 3. los cristales brotan; luego las plumas, de la punta hacia el hombro
		if e.cambiando and T >= rompe then
			for i, n in BROTAN do
				j.tallas[n] = math.max(0.02, claves(T, { { 1.4 + i * 0.08, 0 }, { 1.62 + i * 0.08, 1.15, "frena" }, { 1.78 + i * 0.08, 1 } }))
			end
			for i, n in PLUMAS do
				j.tallas[n] = math.max(0.02, Curva.frena(tramo(T, 1.8 + (i - 1) // 2 * 0.14, 2.15 + (i - 1) // 2 * 0.14)))
			end
			if una(g, "brota", T >= 1.42) then
				Pixel.cubos(e.pechoEn.Position + V(0, 8, 2), 18, Pixel.DRAGON, 1.4, 0.7, 0.9)
				Pixel.cubos(e.caderaEn.Position + V(0, 6, 2), 12, Pixel.DRAGON, 1.2, 0.7, 0.9)
				Dibujo.sonido("vidrio", e.pechoEn.Position, 0.7, 1)
				Marioneta.empujar(j, "hunde", -4)
			end
		end
		alas(C, 1 - Curva.suave(tramo(T, 1.7, 2.5)), 22 * Curva.suave(tramo(T, 1.7, 2.6)), 6, w)
		if una(g, "ojos", T >= 2.4) then
			Pixel.destello(e.cabezaEn, 4, Pixel.DRAGON, 0.3)
		end
		pon(C, "ojos", 2, tramo(T, 2.4, 2.45) * (1 - tramo(T, 2.7, 3.2)))
		-- 4. ruge al cielo
		local toma = Curva.suave(tramo(T, 2.45, tRuge - 0.12)) * (1 - tramo(T, tRuge - 0.1, tRuge))
		cabeza(C, V(0, 15, -15), -30, 0, 0, toma)
		local r = Curva.cae(tramo(T, tRuge - 0.1, tRuge)) * (1 - Curva.suave(tramo(t, -0.25, 0.4)))
		cabeza(C, V(0, 33 + vibra(T - tRuge, 1.2, 5, 24), -8), 44, 0, 5 * sin(T * 41), r)
		pon(C, "boca", 30 + 2 * sin(T * 37), r)
		pon(C, "cadX", 8, r)
		pon(C, "pechoX", 9, r)
		pon(C, "alto", 1, r)
		pon(C, "cabDuro", 0.6, r)
		alas(C, 0, 25 + 5 * sin(T * 30), 12, r)
		pon(C, "maza", V(0, 24, 22), r)
		pon(C, "tiembla", 1, r)
		if una(g, "ruge", T >= tRuge) then
			ruge(j, 28)
			Marioneta.empujar(j, "hunde", -5)
		end
		if t > 0.3 then
			e.cambiando = false
		end
	end,
}

-- Su final: la perla se raja y se apaga; las plumas se van; la luz se le escurre de la cola a los ojos; intenta un último paso y
-- vuelve a ser estatua… y se desmorona de atrás hacia delante.
local CAE: { { t: number, n: { string } } } = { -- qué se desmorona y cuándo
	{ t = 2.4, n = { "Cola5" } }, { t = 2.5, n = { "Cola4" } }, { t = 2.6, n = { "Cola3" } }, { t = 2.7, n = { "Cola2", "GrietaCola2" } }, { t = 2.8, n = { "Cola1", "GrietaCola1" } },
	{ t = 2.9, n = { "CristalCadera", "TejaCadera", "AlaD3", "AlaI3", "EstandarteD3", "EstandarteI3", "AlaLuzD3", "AlaLuzI3" } },
	{ t = 3.0, n = { "Cadera", "GrietaCadera", "MusloD", "MusloI", "GrietaMusloD", "GrietaMusloI", "PiernaD", "PiernaI", "PataD", "PataI" } },
	{ t = 3.12, n = { "AlaD2", "AlaI2", "EstandarteD2", "EstandarteI2", "AlaLuzD2", "AlaLuzI2", "CristalLomo", "TejaLomo" } },
	{ t = 3.25, n = { "AlaD1", "AlaI1", "EstandarteD1", "EstandarteI1", "AlaLuzD1", "AlaLuzI1", "TejaHombros" } },
	{ t = 3.4, n = { "Pecho", "GrietaPecho", "PlacaPecho", "HombroD", "HombroI", "GrietaHombroD", "GrietaHombroI", "AntebrazoD", "AntebrazoI", "GarraD", "GarraI", "AroPerla" } },
	{ t = 3.55, n = { "Cuello1", "GrietaCuello1" } }, { t = 3.65, n = { "Cuello2", "GrietaCuello2" } }, { t = 3.75, n = { "Cuello3", "GrietaCuello3" } }, { t = 3.85, n = { "Cuello4", "GrietaCuello4" } },
	{ t = 4.15, n = { "Cabeza", "GrietaCabeza", "Mandibula", "BigoteD1", "BigoteD2", "BigoteI1", "BigoteI2", "Perla" } },
}
local FIN = 4.3
acciones.muerte = {
	sigue = 20, entra = 0.1,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		e.muriendo = true
		if una(g, "raja", true) then
			e.rajada = j.reloj - 4.6
			Pixel.destello(e.pechoEn.Position, 6, { BLANCA, BLANCA, coloresDe(j)[1], coloresDe(j)[2] }, 0.35)
			Dibujo.sonido("vidrio", e.pechoEn.Position, 0.6, 1)
		end
		local paso = tramo(T, 1.9, 2.3)
		pon(C, "tieso", 1, if T < 1.9 or T > 2.3 then 1 else 0)
		pon(C, "aro", 1 - tramo(T, 0, 0.35), 1)
		C.alto, C.aire, C.hondo, C.sombra = math.min(C.alto, 0), 0, 0, 0
		-- las plumas se apagan una por una, desde la punta
		for i, n in PLUMAS do
			if j.fase == 2 then
				j.tallas[n] = math.max(0.02, 1 - tramo(T, 0.5 + (i - 1) // 2 * 0.2, 0.7 + (i - 1) // 2 * 0.2))
			end
		end
		alas(C, 0.35, -16 * tramo(T, 0.5, 1.4), 0, tramo(T, 0.3, 1.2))
		-- la luz se le escurre de la cola a los ojos
		pon(C, "seca", tramo(T, 1.1, 1.9), 1)
		pon(C, "ojos", 1 - tramo(T, 1.8, 1.95), 1)
		pon(C, "garganta", 1 - tramo(T, 1.5, 1.8), 1)
		pon(C, "boca", 4, 1)
		-- el último paso: la mano sube… y ahí se queda
		mano(C, -1, V(-7.6, 5.5 * paso, -8.5 - 4 * paso), Curva.suave(paso), -24)
		cabeza(C, V(0, 22 - 4 * paso, -15 - 3 * paso), -8, 0, 0, Curva.suave(tramo(T, 0.2, 2.3)))
		pon(C, "cz", -1.5 * paso, 1)
		pon(C, "maza", V(-3, 5, 28), Curva.suave(tramo(T, 0.8, 2)))
		pon(C, "colaOnda", 0, 1)
		-- se desmorona: la cabeza es lo último, y cae al piso antes de romperse
		pon(C, "alto", -5.5 * Curva.acelera(tramo(T, 2.9, 3.4)), 1)
		local cae = Curva.cae(tramo(T, 3.45, 3.95))
		cabeza(C, V(0, 5, -19), -4, 0, 24, cae)
		pon(C, "cabSigue", 0, cae)
		pon(C, "boca", 30, cae)
		for i, x in CAE do
			if una(g, "cae" .. i, T >= x.t) then
				local hay: { string } = {} -- sólo lo que trae puesto: las piezas de la otra fase siguen guardadas
				for _, n in x.n do
					local lista = e.de[n]
					local p: BasePart? = if lista then lista[1] else nil
					local padre: Instance? = if p then p.Parent else nil
					if padre and padre.Parent then
						table.insert(hay, n)
					end
				end
				local trozos = Marioneta.sueltos(j, hay, 5)
				local donde = if trozos[1] then trozos[1].cf.Position else j.suelo.Position
				for _, n in x.n do
					ver(e, n, false)
				end
				Pixel.trozos(trozos, 0.5)
				Pixel.cubos(donde, 6, PIEDRA, 0.7, 0.8, 0.8, { material = Enum.Material.Slate })
				if i % 3 == 1 then
					Dibujo.sonido("rocas", donde, 0.8 + 0.03 * i, 0.6)
				end
			end
		end
		if una(g, "golpe", T >= 3.95) then
			Pixel.polvo(e.cabezaEn - V(0, 3, 0), 8, 5, 1, PIEDRA)
			Dibujo.sacudir(0.5, e.cabezaEn)
		end
	end,
}

-- Ya cambió de fase (o vuelve a empezar, o alguien llegó a media pelea): todo como debe verse en ésa.
local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	if e.muriendo then
		return
	end
	for p, clara in e.claras do
		p.Transparency = clara
	end
	table.clear(e.ocultas)
	for _, g in e.luz do
		g.q = -1
	end
	local g = j.gesto
	if not (n == 2 and g and g.nombre == "fase") then -- en su transformación cada cosa aparece a su tiempo
		Paisaje.montones(j.tipo, n == 1)
		table.clear(j.tallas)
		e.cambiando = false
		e.matiz = if n == 2 then 1 else 0
	end
	quitarVivo(e)
	if n == 1 then
		e.rajada, e.perlaVa, e.perlaEn = -9, 0, nil
	end
end

-- Lo siguen moviendo aquí hasta que acaba de desmoronarse; luego no queda nada.
local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	local g = j.gesto
	local falta = if g and g.nombre == "muerte" then FIN - (j.reloj - g.inicio) else 0
	Pixel.animar(function(dt: number, partes: { BasePart }, cfs: { CFrame })
		falta -= dt
		if falta <= 0 or not j.modelo.Parent then
			quitarVivo(e)
			j.modelo:Destroy()
			return false
		end
		Marioneta.paso(j, j.centro, 0, dt, partes, cfs)
		return true
	end)
end

local usa: Vfx.Pedido = { kits = table.clone(Jade.usa.kits or {}), dibujos = table.clone(Jade.usa.dibujos or {}) }
local Guion: Marioneta.Guion = { nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 5, usa = usa }
return Guion
