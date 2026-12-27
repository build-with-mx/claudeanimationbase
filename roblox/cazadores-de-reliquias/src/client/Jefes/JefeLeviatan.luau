--!strict
-- El Leviatán del Abismo: una serpiente de mar tan grande que nunca se le ve entera. Asoma del piso inundado por nueve lugares: el
-- cuello con la cabeza, dos arcos del lomo, la cola y, enfurecido, cuatro tentáculos. Cada uno sale de su propio espejo de agua.
-- El cuello es una cadena: se le dice dónde va la boca y hacia dónde mira la cara, y los cinco anillos se acomodan solos sobre una
-- curva que sale del agua. Lo que sobra de cuello se queda bajo el piso, así que lo mismo flota en S que se tiende a morder. Encima
-- va la onda: cada anillo llega después que el anterior, se pasa y regresa. Los arcos ruedan como una rueda que pasa; nada lo
-- acompaña nadando: se hunde y sale en otro lado.
-- Las medidas están en studs como se esculpió (38.8 hasta la punta de las aletas): `k` las ajusta. Su frente es -Z y su raíz es el
-- pie del cuello.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Raiz = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Paisaje = require(Raiz:WaitForChild("Paisaje"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Vfx = require(Raiz:WaitForChild("Vfx"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))
local Mar = require(Raiz:WaitForChild("Mar"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva, mezclar = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva, Marioneta.mezclar
local NADA, CERO = CFrame.new(), Vector3.zero
local ARRIBA = V(0, 1, 0)
local rad, clamp = math.rad, math.clamp

-- sus luces: la del mar en todo el cuerpo, la clara de ojos y corazón, y la violeta de cuando se enfurece
local CLARA, VIOLETA = C3("#D6F8FF"), C3("#9A5CFF")
local APAGADA, BLANCA = C3("#0B2430"), C3("#FFFFFF")
local BRONCE: Pixel.Colores = { C3("#E0B66A"), C3("#B98A44"), C3("#8A6230"), C3("#5A3E20") }
local ESPUMA: Pixel.Colores = { C3("#FFFFFF"), C3("#DDF6FF"), C3("#A8E4F6"), C3("#6CBCD8") }

-- dónde quedan algunas cosas en la escultura
local BOCA = V(-0.8, 20.3, -11.5) -- entre los dientes: lo que cae sobre el punto que muerde
local CUELLO = { "Cuello1", "Cuello2", "Cuello3", "Cuello4", "Cuello5" }
local R_CUELLO = { "c1", "c2", "c3", "c4", "c5" } -- los resortes de cada anillo
local HZ_CUELLO = { 9, 5, 3.6, 3.8, 4.6 } -- qué tan pronto llega cada anillo: los de en medio son los que más tardan
local GRUESO = 4.4 -- del centro del cuello a la panza: más abajo se mete en el piso
local DOBLA = math.cos(rad(44)) -- lo más que se quiebra entre un anillo y el siguiente
local ESPINAS = {
	"EspinaCuello5", "EspinaCuello4", "EspinaCuello3", "EspinaCuello2", "EspinaCuello1", "EspinaArcoD1", "EspinaArcoD2", "EspinaArcoD3", "EspinaArcoD4",
	"EspinaArcoI3", "EspinaArcoI2", "EspinaArcoI1", "EspinaCola1", "EspinaCola2",
}
local HONDO_SALA = 38 -- hasta dónde, desde el centro de la sala, pueden asomar arcos y cola (las columnas están a 47)

local function plano(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function unidad(v: Vector3, si: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else si
end
local function derecha(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
-- `dir` girada sobre el piso: positivo hacia su derecha (igual que cuenta el servidor sus barridos).
local function girada(dir: Vector3, grados: number): Vector3
	return dir * math.cos(rad(grados)) + derecha(dir) * math.sin(rad(grados))
end
-- El giro sobre el piso que lleva la dirección `de` a la dirección `a`.
local function deA(de: Vector3, a: Vector3): CFrame
	return CFrame.lookAt(CERO, a) * CFrame.lookAt(CERO, de):Inverse()
end
local function vibra(t: number, cuanto: number, apaga: number, ritmo: number): number
	return if t <= 0 then 0 else cuanto * math.exp(-t * apaga) * math.sin(t * ritmo)
end
local function sonar(nombre: string, donde: Vector3, tono: number, vol: number)
	Dibujo.sonido(nombre, donde, tono, vol)
end

-- Una parte del cuerpo que asoma por su cuenta: dónde está, cuánto ha salido y de qué espejos de agua sale.
type Asomo = {
	raiz: string, radio: number, hondo: number, -- su raíz; qué tan ancha es; cuánto baja para no verse
	centro: Vector3, pies: { Vector3 }, -- en la escultura: el punto que va sobre su lugar, y por dónde corta el agua
	en: Vector3, rumbo: CFrame, u: number, espera: number, visto: boolean,
	casa: Vector3?, casaRumbo: CFrame, quieto: number, -- donde vive mientras nadie le pide otra cosa
	charcas: { Mar.Charca }, seco: number,
}
type Azote = { t0: number, aviso: number, desde: Vector3, dir: Vector3, largo: number, tendido: number, casa: Vector3, pego: boolean, solto: boolean }
type Tentaculo = { a: Asomo, piezas: { string }, curva: Vector3, eje: Vector3, ritmo: number, azote: Azote?, mira: Vector3 }
type Grupo = { partes: { BasePart }, base: Color3, q: number }
type Suyo = {
	raiz: Instance?, busca: number,
	de: { [string]: { BasePart } }, claras: { [BasePart]: number }, ocultas: { [string]: boolean },
	luz: { [string]: Grupo }, matiz: number, -- cuánto se le fue la luz al violeta (0 a 1)
	-- el cuello
	largos: { number }, reposo: { CFrame }, bocaRel: Vector3, total: number,
	p: { Vector3 }, dorsal: { Vector3 }, estira: number,
	camino: { Vector3 }?, -- por donde pasa el cuello cuando va como tren: del fondo, bajo su agua, a donde se clava
	-- lo de siempre
	despierto: boolean, mira: Vector3, parpadea: number, parpado: number, lado: number, sala: Vector3,
	clavado: Vector3?, soltado: number, hundido: boolean, sale: number,
	antesCabeza: CFrame?, velCabeza: Vector3, antesPie: Vector3?,
	-- lo que asoma aparte
	arcoD: Asomo, arcoI: Asomo, cola: Asomo, tent: { Tentaculo }, turno: number, rueda: number,
	suya: Mar.Charca?, suyaSeca: number, entrada: Mar.Charca?, brota: boolean, varado: boolean, -- cayó de su salto: hasta que se levante sólo se ve el cuello
	-- lo que tiene vivo en el agua: se quita siempre
	chorro: Mar.Chorro?, carga: Mar.Carga?, aleta: Mar.Aleta?, sombra: Mar.Sombra?, ojos: { BasePart },
	latido: number, vigila: boolean, muriendo: boolean, burbuja: number, estela: number,
	dt: number,
}

local function tonoDe(j: Jefe): string
	return if j.fase == 2 then "ABISMO" else "MAREA"
end
local function coloresDe(j: Jefe): Pixel.Colores
	return if j.fase == 2 then Pixel.ABISMO else Pixel.MAREA
end
local function piso(j: Jefe, p: Vector3): Vector3
	return V(p.X, j.suelo.Y, p.Z)
end

local function asomo(j: Jefe, raiz: string, radio: number, hondo: number, centro: Vector3, pies: { Vector3 }): Asomo
	return {
		raiz = raiz, radio = radio, hondo = hondo, centro = centro * j.k, pies = pies, en = CERO, rumbo = NADA, u = 0, espera = 0, visto = false,
		casa = nil, casaRumbo = NADA, quieto = 0, charcas = {}, seco = 0,
	}
end

local function nuevo(j: Jefe): Suyo
	local k, pv = j.k, j.pivotes
	local largos: { number }, reposo: { CFrame } = {}, {}
	local total = 0
	for i, nombre in CUELLO do
		local eje = (pv[CUELLO[i + 1] or "Craneo"] or CERO) - (pv[nombre] or CERO)
		largos[i] = math.max(eje.Magnitude, 0.1)
		total += largos[i]
		reposo[i] = CFrame.lookAt(CERO, unidad(eje, ARRIBA), V(0, 0, 1)):Inverse() -- al esculpirlo, el lomo quedó hacia atrás
	end
	local zona: any = Config.Enemigos.JefeLeviatan.jefe
	local z = if zona then zona.zona else nil
	local sala = if z then V((z.x0 + z.x1) / 2, 0, (z.z0 + z.z1) / 2) else CERO
	local e: Suyo = {
		raiz = nil, busca = 0, de = {}, claras = {}, ocultas = {}, luz = {}, matiz = 0,
		largos = largos, reposo = reposo, bocaRel = BOCA * k - (pv.Craneo or CERO), total = total,
		p = table.create(6, CERO), dorsal = table.create(5, V(0, 0, 1)), estira = 1, camino = nil,
		despierto = false, mira = CERO, parpadea = 3, parpado = -9, lado = 1, sala = sala,
		clavado = nil, soltado = -9, hundido = false, sale = -9, antesCabeza = nil, velCabeza = CERO, antesPie = nil,
		-- los arcos van de pie a pie: cada uno corta el agua en dos lugares
		arcoD = asomo(j, "ArcoD1", 5.5, 5, V(24.75, 0, 8), { V(-8.4, 0, -1.8), V(8.4, 0, 1.8) }),
		arcoI = asomo(j, "ArcoI1", 5.5, 4, V(-23, 0, -10.2), { V(-6.3, 0, 1.6), V(6.3, 0, -2.1) }),
		cola = asomo(j, "Cola1", 4, 21, V(-15, 0, 18.75), { CERO }),
		tent = {}, turno = 0, rueda = 0,
		suya = nil, suyaSeca = 0, entrada = nil, brota = false, varado = false,
		chorro = nil, carga = nil, aleta = nil, sombra = nil, ojos = {},
		latido = 0, vigila = false, muriendo = false, burbuja = 0, estela = 0, dt = 0.016,
	}
	for i = 1, 4 do
		local A, B, C = "Tentaculo" .. i .. "A", "Tentaculo" .. i .. "B", "Tentaculo" .. i .. "C"
		local base = (pv[A] or CERO) / k
		local curva = unidad(plano((pv[C] or CERO) - (pv[A] or CERO)), V(1, 0, 0)) -- hacia dónde se enrosca
		e.tent[i] = {
			a = asomo(j, A, 4, 20, V(base.X, 0, base.Z), { CERO }), piezas = { A, B, C }, curva = curva, eje = ARRIBA:Cross(curva), ritmo = 0.8 + i * 0.17,
			azote = nil, mira = curva,
		}
	end
	local nombres: { [BasePart]: string } = {}
	for _, z2 in j.piezas do
		local lista = e.de[z2.de] or {}
		e.de[z2.de] = lista
		table.insert(lista, z2.p)
		e.claras[z2.p] = z2.p.Transparency
		nombres[z2.p] = z2.p.Name
	end
	-- cada luz se lleva por su pieza: así la onda sube por el cuello y las espinas se prenden una por una
	for tono, lista in j.luces do
		for _, p in lista do
			local nombre = nombres[p] or p.Name
			local g = e.luz[nombre]
			if not g then
				g = { partes = {}, base = p.Color, q = -1 }
				e.luz[nombre] = g
			end
			table.insert(g.partes, p)
		end
		j.luces[tono] = {}
	end
	return e
end

-- ===== Luces y piezas =====
-- `b`: 0 apagada, 1 como es, más de 1 hacia el blanco.
local function pinta(e: Suyo, nombre: string, b: number)
	local g = e.luz[nombre]
	if not g then
		return
	end
	local q = math.floor(clamp(b, 0, 2) * 20 + 0.5) + math.floor(e.matiz * 8 + 0.5) * 100
	if g.q ~= q then
		g.q = q
		local base = if e.matiz > 0 and g.base.B > g.base.R * 2 then g.base:Lerp(VIOLETA, e.matiz * 0.55) else g.base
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
local function bocaDe(j: Jefe): Vector3
	return Marioneta.lugar(j, "Craneo", BOCA)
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
local function dicho(e: Suyo, nombre: string): Vector3?
	local r = e.raiz
	local p = if r and r.Parent then r:GetAttribute(nombre) else nil
	return if typeof(p) == "Vector3" then p else nil
end
local function pon(C: Canales, nombre: string, valor: any, w: number)
	C[nombre] = if w >= 1 then valor elseif w <= 0 then C[nombre] else mezclar(C[nombre], valor, w)
end

-- ===== Lo que tiene en el agua =====
local function quitarAgua(e: Suyo, todo: boolean)
	if e.chorro then
		e.chorro.quitar()
		e.chorro = nil
	end
	if e.carga then
		e.carga.quitar()
		e.carga = nil
	end
	if e.aleta then
		e.aleta.quitar()
		e.aleta = nil
	end
	if e.sombra then
		e.sombra.quitar()
		e.sombra = nil
	end
	if todo then
		local function seca(a: Asomo)
			for _, c in a.charcas do
				c.quitar()
			end
			table.clear(a.charcas)
		end
		seca(e.arcoD)
		seca(e.arcoI)
		seca(e.cola)
		for _, x in e.tent do
			seca(x.a)
		end
		if e.suya then
			e.suya.quitar()
			e.suya = nil
		end
		if e.entrada then
			e.entrada.quitar()
			e.entrada = nil
		end
		for _, p in e.ojos do
			p:Destroy()
		end
		table.clear(e.ojos)
	end
end
-- Si su cuerpo deja de dibujarse (se fue quien lo veía, o lo quitaron), nada suyo se queda en el piso.
local function vigilar(j: Jefe, e: Suyo)
	e.latido = os.clock()
	if e.vigila then
		return
	end
	e.vigila = true
	Pixel.animar(function()
		if os.clock() - e.latido > 0.6 or not j.modelo.Parent then
			e.vigila = false
			quitarAgua(e, true)
			return false
		end
		return true
	end)
end

-- ===== Lo que asoma aparte =====
-- Lleva una parte a donde se le pide. Si está en otro lado no nada hasta allá: se hunde y sale ahí. `pegado`: una vez afuera sigue
-- el lugar cuadro a cuadro (la cola que barre, la aleta que caza). Devuelve cuánto ha salido, de 0 a 1.
local function asomar(j: Jefe, e: Suyo, a: Asomo, dt: number, fuera: boolean, lugar: Vector3, rumbo: CFrame, pegado: boolean, prisa: number, seco: boolean?): number
	local lejos = plano(lugar - a.en).Magnitude
	if pegado and a.u > 0 and lejos < 7 then
		a.en, a.rumbo = lugar, rumbo
		lejos = 0
	end
	local tono = tonoDe(j)
	local arriba = fuera and (lejos < 1.5 or a.u <= 0)
	if arriba then
		if a.u <= 0 then
			a.espera -= dt
			if a.espera > 0 then
				return 0
			end
			a.en, a.rumbo = lugar, rumbo
		end
		local antes = a.u
		a.u = math.min(0.8, a.u + dt * prisa)
		if antes < 0.3 and a.u >= 0.3 then -- rompe el agua
			if a.visto or (j.gesto ~= nil and j.gesto.nombre == "alerta") then
				Mar.asoma(piso(j, a.en), a.radio, tono)
			end
			if a.visto then
				sonar("salpica", a.en, 0.8, 0.5)
			end
			a.visto = true
		end
	else
		if a.u >= 0.8 and e.despierto then
			Mar.asoma(piso(j, a.en), a.radio, tono)
		end
		local antes = a.u
		a.u = math.max(0, a.u - dt * prisa)
		if antes > 0 and a.u <= 0 then
			a.visto = a.visto and e.despierto -- al dormirse baja sin ruido, y así vuelve
			a.espera = if fuera then 0.25 / prisa else 0
		end
	end
	-- sus espejos de agua: se abren antes de que asome y se cierran cuando ya bajó
	local abre = clamp(a.u / 0.3, 0, 1)
	if seco and a.u >= 0.8 then -- ya afuera y quieto en su casa, entre los escombros: no necesita su espejo
		a.quieto += dt
		abre = if a.quieto > 0.6 then 0 else abre
	else
		a.quieto = 0
	end
	if abre > 0 then
		a.seco = 0
		for i, pie in a.pies do
			local c = a.charcas[i]
			if not c then
				c = Mar.charca(a.radio, tono)
				a.charcas[i] = c
			end
			c.poner(piso(j, a.en + a.rumbo * (pie * j.k)), abre)
		end
	elseif #a.charcas > 0 then
		a.seco += dt
		if a.seco > 0.4 then
			for _, c in a.charcas do
				c.quitar()
			end
			table.clear(a.charcas)
		end
	end
	return clamp((a.u - 0.3) / 0.5, 0, 1)
end
-- Dónde queda su raíz: sobre su lugar, hundida lo que le falte por salir, y con el giro `suyo` alrededor de su articulación.
local function plantar(j: Jefe, a: Asomo, sale: number, suyo: CFrame, baja: number?)
	local pv = j.pivotes[a.raiz] or CERO
	local hunde = (1 - sale) * a.hondo * j.k + (baja or 0)
	j.libre[a.raiz] = CFrame.new(piso(j, a.en)) * a.rumbo * CFrame.new(pv - a.centro - V(0, hunde, 0)) * suyo
end

-- ===== El cuello =====
-- El giro de la cabeza que mira hacia `cara`. Sin ladeo la coronilla queda arriba; si mira al piso, hacia donde va; al cielo, atrás.
local function giroCabeza(cara: Vector3, respaldo: Vector3, ladeo: number): CFrame
	local h = plano(cara)
	local w = clamp(h.Magnitude / 0.4, 0, 1)
	local hacia = unidad(h * w + respaldo * (1 - w), respaldo)
	local arriba = hacia:Cross(ARRIBA):Cross(cara)
	return CFrame.lookAt(CERO, cara, unidad(arriba, ARRIBA)) * CFrame.Angles(0, 0, rad(ladeo))
end
-- Dónde va la boca si la articulación de la cabeza está en `nuca` y la cara mira a `cara`.
local function bocaDesde(e: Suyo, nuca: Vector3, cara: Vector3, respaldo: Vector3): Vector3
	return nuca + giroCabeza(cara, respaldo, 0) * e.bocaRel
end
-- El punto de la línea quebrada `pts` que queda a `largo` de `desde`, buscando hacia atrás a partir del tramo `i` (el que termina en
-- pts[i]). Pasado el principio sigue derecho hacia abajo: es lo que queda de cuello bajo el agua.
local function atras(pts: { Vector3 }, i: number, desde: Vector3, largo: number): (Vector3, number)
	while i > 1 and (pts[i - 1] - desde).Magnitude < largo do
		i -= 1
	end
	if i <= 1 then
		local p0 = pts[1]
		local h = plano(desde - p0).Magnitude
		local baja = (p0.Y - desde.Y) + math.sqrt(math.max(0, largo * largo - h * h))
		return p0 - V(0, math.max(baja, 0), 0), 1
	end
	local a, d = pts[i] - desde, pts[i - 1] - pts[i]
	local A, B, C0 = d:Dot(d), 2 * a:Dot(d), a:Dot(a) - largo * largo
	local f = if A > 1e-6 then (-B + math.sqrt(math.max(0, B * B - 4 * A * C0))) / (2 * A) else 0
	return pts[i] + d * clamp(f, 0, 1), i
end
-- El punto y el rumbo de una línea quebrada a `s` studs de su principio.
local function enCamino(pts: { Vector3 }, s: number): (Vector3, Vector3, number)
	for i = 2, #pts do
		local d = pts[i] - pts[i - 1]
		local largo = d.Magnitude
		if s <= largo or i == #pts then
			return pts[i - 1] + d * (s / math.max(largo, 1e-3)), d.Unit, i
		end
		s -= largo
	end
	return pts[1], ARRIBA, 2
end
local CURVA = 14 -- en cuántos tramos se parte la curva del cuello
local curva: { Vector3 } = table.create(CURVA + 1, CERO)
local ideal: { Vector3 } = table.create(6, CERO)
-- De «la boca va aquí y la cara mira así» a la postura de los cinco anillos y la cabeza.
local function resolver(j: Jefe, e: Suyo, C: Canales, dt: number)
	local k, t = j.k, j.reloj
	local pie = j.suelo.Position
	local rumbo = unidad(plano(C.rumbo), j.suelo.LookVector)
	local der = rumbo:Cross(ARRIBA)
	local cara = unidad(C.cara, rumbo)
	local Rh = giroCabeza(cara, rumbo, C.ladeo)
	local punta: Vector3 = C.punta
	local H = punta - Rh * e.bocaRel
	local largos, L = e.largos, e.estira

	-- 1. por dónde iría el cuello si nada le pesara: una curva del agua a la cabeza
	local pts, n = curva, CURVA + 1
	local tren = e.camino
	local desde = n
	if tren and C.tren > 0.5 then
		pts = tren
		local _, _, i = enCamino(tren, C.trenS)
		n, desde = #tren, i
	else
		local P0 = pie + V(0, math.min(-5 * k, H.Y - pie.Y - 10 * k), 0)
		local a = clamp((H - P0).Magnitude * 0.42, 3 * k, 13 * k)
		local P1 = P0 + ARRIBA * a + rumbo * (C.pecho * k)
		local P2 = H - unidad(C.llega, ARRIBA) * a
		for i = 0, CURVA do
			local u = i / CURVA
			local v = 1 - u
			pts[i + 1] = P0 * (v * v * v) + P1 * (3 * v * v * u) + P2 * (3 * v * u * u) + H * (u * u * u)
		end
		-- si no alcanza, se estira un poco antes que enseñar dónde acaba
		local visto = 0
		for i = 2, n do
			if pts[i].Y > pie.Y - 1 then
				visto += (pts[i] - pts[i - 1]).Magnitude
			end
		end
		local quiere = clamp((visto + 5 * k) / e.total, 1, 1.3)
		e.estira += (quiere - e.estira) * (1 - math.exp(-8 * dt))
	end
	local q = ideal
	q[6] = H
	local cur, i = H, desde
	for a = 5, 1, -1 do
		cur, i = atras(pts, i, cur, largos[a] * L)
		q[a] = cur
	end

	-- 2. la onda que sube, y lo que jala cuando está atorado
	local onda: number, jala: number = C.onda, C.jala
	if onda ~= 0 or jala ~= 0 then
		for a = 2, 5 do
			local w = if a == 2 then 0.35 elseif a == 5 then 0.75 else 1
			local fase = t * C.ritmo - a * 0.95
			q[a] += der * (math.sin(fase) * onda * w * k) + rumbo * (math.cos(fase * 0.7) * onda * 0.4 * w * k)
			if a == 3 or a == 4 then
				q[a] += (ARRIBA * 1.6 - rumbo * 1.3) * (jala * k)
			end
		end
	end

	-- 3. cada anillo llega después: resortes. Y de la cabeza hacia abajo se vuelve a medir, sin quebrarse ni hundirse en el piso
	local p = e.p
	p[6] = H
	local antes: Vector3? = nil
	for a = 5, 1, -1 do
		local meta: Vector3 = if a == 1 then q[1] else Marioneta.resorte(j, R_CUELLO[a], q[a], HZ_CUELLO[a] * C.tenso, 0.5, dt)
		if plano(meta - pie).Magnitude > 7 * k and meta.Y < pie.Y + GRUESO * k then
			meta = V(meta.X, pie.Y + GRUESO * k, meta.Z)
		end
		local d = unidad(meta - p[a + 1], -ARRIBA)
		if antes and d:Dot(antes) < DOBLA then
			local fuera = d - antes * d:Dot(antes)
			d = if fuera.Magnitude > 1e-3 then antes * DOBLA + fuera.Unit * math.sqrt(1 - DOBLA * DOBLA) else antes
		end
		p[a] = p[a + 1] + d * (largos[a] * L)
		antes = d
	end

	-- 4. cada anillo, con el lomo hacia afuera de la curva
	local tuerce: number = C.tuerce
	for a = 1, 5 do
		local eje = (p[a + 1] - p[a]).Unit
		local lomo = der:Cross(eje)
		if lomo.Magnitude < 0.25 then
			lomo = e.dorsal[a]
		end
		lomo = lomo.Unit
		e.dorsal[a] = lomo
		local giro = CFrame.lookAt(CERO, eje, lomo)
		if tuerce ~= 0 then
			giro *= CFrame.Angles(0, 0, rad(tuerce * (a - 1) / 4))
		end
		j.libre[CUELLO[a]] = CFrame.new(p[a]) * giro * e.reposo[a]
		j.tallas[CUELLO[a]] = L
	end
	j.libre.Craneo = CFrame.new(H) * Rh
end

-- ===== Lo de siempre =====
-- Así se queda cuando nadie le pide nada: flota en S y te mira; clavado, jala y jadea; hundido, sólo su aleta; dormido, nada.
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo, t, k = j.propio, j.reloj, j.k
	e.dt = dt
	local dos = j.fase == 2
	local r = raizDe(j, e)
	local dice = r ~= nil and r:GetAttribute("Despierto") == true
	local cabeza = if j.muerto then nil else dicho(e, "Cabeza")
	-- despierto mientras el servidor lo diga; si no lo dice (nadie lo despertó), sólo mientras hace algo
	e.despierto = dice or j.gesto ~= nil or j.muerto or cabeza ~= nil or (r ~= nil and r:GetAttribute("Hundido") == true)
	if cabeza then
		e.clavado = cabeza
	elseif e.clavado and j.reloj - e.soltado > 3 then
		e.soltado = j.reloj
	end
	local nada = r ~= nil and not j.muerto and r:GetAttribute("Hundido") == true
	if e.hundido and not nada then
		e.sale = t
	end
	e.hundido = nada
	local duerme: number = clamp(Marioneta.resorte(j, "duerme", if e.despierto then 0 else 1, 1.4, 1, dt), 0, 1)
	local cw: number = Marioneta.resorte(j, "clav", if cabeza then 1 else 0, if cabeza then 4 else 1.25, if cabeza then 1 else 0.5, dt)
	local hw: number = clamp(Marioneta.resorte(j, "hund", if nada then 1 else 0, 2.2, 1, dt), 0, 1)

	local pie, frente = j.suelo.Position, j.suelo.LookVector
	local b = t * (if dos then 2.5 else 1.75)

	-- a quién mira: la cabeza llega primero; el cuello, después y menos
	local giro, baja = 0, -6
	local vista = j.vista
	if vista then
		local q = j.suelo:PointToObjectSpace(vista)
		giro = clamp(math.deg(math.atan2(q.X, -q.Z)), -55, 55)
		baja = -clamp(math.deg(math.atan2(16 * k - q.Y, math.max(V(q.X, 0, q.Z).Magnitude - 10 * k, 4))) * 0.2, 0, 10) -- poco: si se agacha más, sólo se le ve la frente
	end
	local ve: Vector3 = Marioneta.resorte(j, "ve", V(baja, giro, 0), if dos then 2.6 else 1.7, 0.62, dt)
	local tuerceCuello: number = Marioneta.resorte(j, "veCuello", giro * 0.45, 0.7, 0.8, dt)
	local rumbo = girada(frente, tuerceCuello)
	local der = derecha(rumbo)
	-- parpadea ladeando la cabeza
	if t > e.parpadea then
		e.parpadea, e.parpado, e.lado = t + Dibujo.azar:NextNumber(3.5, 6.5), t, -e.lado
	end
	local pp = t - e.parpado
	local ladea = if pp < 0.9 then math.sin(pp / 0.9 * math.pi) * 9 * e.lado else 0
	-- enfurecido da sacudidas
	local sacude = if dos then vibra(t % 2.3, 1, 7, 34) else 0

	-- agachado y echado hacia ti, como cobra: más alto, a quien pelea de cerca la cabeza se le sale de la pantalla
	local alto = (if dos then 15.2 else 16.2) + math.sin(b) * 0.7 + sacude * 0.5
	local atras0 = (if dos then -4.5 else -2.4) + math.sin(b * 0.5 + 1) * 0.9
	local nuca: Vector3 = pie + (rumbo * -atras0 + der * (math.sin(b * 0.62) * 1.3 + sacude * 1.4) + ARRIBA * alto) * k
	nuca = Marioneta.resorte(j, "nuca", nuca, 1.5, 0.62, dt)
	local mira = girada(frente, ve.Y)
	local cara = (mira * math.cos(rad(ve.X)) + ARRIBA * math.sin(rad(ve.X))).Unit
	C.rumbo, C.cara = rumbo, cara
	C.punta = bocaDesde(e, nuca, cara, rumbo)
	C.llega = ARRIBA - rumbo * (if dos then 0.5 else 0.12)
	C.pecho = (if dos then 9 else 6.5) + math.sin(b - 1) * 0.9
	C.ladeo = ladea + sacude * 5 + math.sin(b * 0.5) * 2
	C.onda, C.ritmo, C.jala, C.tenso, C.tuerce = if dos then 1.5 else 0.9, if dos then 3.2 else 1.75, 0, 1, sacude * 8
	C.tren, C.trenS = 0, 0
	C.tiembla = 0

	-- respira: la quijada, el corazón, las branquias; las aletas abanican
	local late = (t * (if dos then 1.8 else 0.9)) % 1
	C.late = if late < 0.12 then late / 0.12 elseif late < 0.45 then 1 - (late - 0.12) / 0.33 else 0
	C.flor = if dos then 1 else 0
	C.abre = if dos then 0.34 + 0.26 * math.sin(t * 2.3) + (if t % 3.1 < 0.14 then -0.5 else 0) else 0.1 + math.max(0, math.sin(b)) * 0.16
	C.aletaY = math.sin(t * 3.3) * (if dos then 13 else 9) + (if dos then 6 else 0)
	C.aletaZ = math.sin(t * 3.3 - 1) * 3 + (if dos then 6 else 0)
	C.ojos = if pp < 0.13 then 0.1 else 1
	C.luz = 0.88 + 0.12 * math.sin(b * 1.3)
	C.sube = 1 -- la luz que sube por el cuello
	C.nucleo = 1
	C.espinas = if dos then #ESPINAS else 0
	C.espinaTalla = 1 + (if dos then math.max(0, math.sin(t * 2.3)) * 0.06 else 0)
	C.charca = 1
	C.arcos, C.arcoRueda, C.prisa = 3, 0, 1
	C.colaModo, C.colaEn, C.colaDir, C.colaTiende, C.colaTalla, C.colaPega, C.colaLatigo = 0, pie, frente, 0, 1, 0, 0
	C.tentaculos = 4
	C.chorro, C.chorroA, C.carga, C.sombra, C.sombraEn, C.sombraClaro = 0, pie, 0, 0, pie, 1
	C.charcaEn = pie
	C.entrada, C.entradaEn = 0, pie

	-- clavado: la cabeza no sale; jala, no puede, jadea con el corazón a la vista
	local c = e.clavado
	if c and (cw > 0.002 or cw < -0.002) then
		local d = unidad(plano(c - pie), frente)
		local ciclo = (t % 1.15) / 0.55
		local tira = if ciclo < 1 then math.sin(ciclo * math.pi) ^ 2 else 0
		local jadea = math.sin(t * 9)
		local w = cw
		local a = rad(17 - tira * 6)
		pon(C, "punta", V(c.X, pie.Y + 1.6 * k, c.Z) - d * (tira * 0.5 * k), w)
		pon(C, "cara", d * math.cos(a) - ARRIBA * math.sin(a), w)
		pon(C, "rumbo", d, w)
		pon(C, "llega", d + ARRIBA * (0.1 + tira * 0.25), w)
		pon(C, "pecho", 2.5, w)
		local wc = clamp(w, 0, 1)
		pon(C, "ladeo", math.sin(t * 2.7) * 3 + tira * 7 * (if t % 2.3 < 1.15 then 1 else -1), wc)
		pon(C, "onda", 0.3 + tira * 0.5, wc)
		pon(C, "ritmo", 6, wc)
		pon(C, "jala", tira, wc)
		pon(C, "tenso", 1.6, wc)
		pon(C, "tuerce", tira * 10, wc)
		pon(C, "abre", 0.34 + 0.12 * jadea, wc)
		pon(C, "aletaY", -6 + tira * 16 + jadea * 2, wc)
		pon(C, "aletaZ", -24, wc)
		pon(C, "nucleo", 1.5 + 0.3 * jadea, wc)
		pon(C, "tiembla", tira * 0.35, wc)
		if e.varado and cabeza then
			C.arcos, C.colaModo = 0, -1
		end
	end
	if e.varado and not cabeza and j.gesto == nil then
		e.varado = false
	end
	-- bajo el piso: de él sólo se ve la aleta, que es su cola
	if hw > 0.002 or duerme > 0.002 then
		local w = math.max(hw, duerme)
		-- enroscado justo bajo el piso, no en el fondo: de ahí sale en un parpadeo
		pon(C, "punta", pie - ARRIBA * (14 * k), w)
		pon(C, "cara", (frente + ARRIBA * 0.15).Unit, w)
		pon(C, "rumbo", frente, w)
		pon(C, "llega", ARRIBA, w)
		pon(C, "pecho", 8, w)
		pon(C, "onda", 0, w)
		pon(C, "aletaY", -24, w)
		pon(C, "charca", 0, w)
		pon(C, "arcos", 0, w)
		pon(C, "tentaculos", 0, duerme)
		if duerme > 0.3 then
			C.prisa = 2.5
		end
		if hw > 0.5 then
			C.colaModo = 2
		elseif duerme > 0.5 then
			C.colaModo = -1
		end
		pon(C, "luz", 0.25, duerme)
		pon(C, "ojos", 1, duerme)
	end
end

-- ===== De canales a postura =====
-- Dónde querrían vivir los arcos y la cola: a los lados y detrás del cuello, dentro de la sala y lejos de quien juega.
local SITIOS = { V(21, 0, 10), V(-22, 0, 7), V(-3, 0, 22) }
local function mudar(j: Jefe, e: Suyo, a: Asomo, n: number, puede: boolean): boolean
	local quiere = j.suelo * (SITIOS[n] * j.k)
	local fuera = plano(quiere - e.sala)
	if e.sala ~= CERO and fuera.Magnitude > HONDO_SALA then
		quiere = e.sala + fuera.Unit * HONDO_SALA
	end
	local vista = j.vista
	if vista then
		local d = plano(quiere - vista)
		if d.Magnitude < 15 then
			quiere += unidad(d, j.suelo.RightVector) * (17 - d.Magnitude)
		end
	end
	local casa = a.casa
	local cerca = vista ~= nil and casa ~= nil and plano(casa - vista).Magnitude < 10
	if not casa or a.u <= 0 or (puede and (plano(casa - quiere).Magnitude > 15 or cerca)) then -- hundido se muda sin que se note
		a.casa = V(quiere.X, 0, quiere.Z)
		a.casaRumbo = j.suelo.Rotation
		return casa ~= nil and a.u > 0
	end
	return false
end
local A_CASA = { "Tentaculo1", "Tentaculo2", "Tentaculo3", "Tentaculo4" }
local T_LUZ: { { string } } = {}
for i = 1, 4 do
	T_LUZ[i] = { `Tentaculo{i}A_luz`, `Tentaculo{i}B_luz`, `Tentaculo{i}C_luz` }
end
local RUEDA_D, RUEDA_I = V(24.75, -3.82, 8), V(-23, -4.95, -10.5) -- el centro de la rueda de cada arco, bajo el piso
local EJE_D, EJE_I = V(0.207, 0, -0.978), V(-0.268, 0, -0.963) -- sobre qué ruedan
local COLA_CURVA = V(0.47, 0, -0.88) -- hacia dónde se tiende la cola
local COLA_EJE = ARRIBA:Cross(COLA_CURVA)
local function rodar(j: Jefe, raiz: string, centro: Vector3, eje: Vector3, grados: number): CFrame
	local d = (j.pivotes[raiz] or CERO) - centro * j.k
	return CFrame.new(-d) * CFrame.fromAxisAngle(eje, rad(grados)) * CFrame.new(d)
end

local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo, k, t = j.propio, j.k, j.reloj
	local pose = j.pose
	local dos = j.fase == 2
	local tono = tonoDe(j)
	local pie = j.suelo.Position
	vigilar(j, e)
	local golpe: Vector3 = Marioneta.resorte(j, "golpeado", CERO, 3, 0.3, dt)
	local tiembla: number = C.tiembla
	if tiembla > 0 then
		C.ladeo += Dibujo.azar:NextNumber(-1, 1) * tiembla * 5
		C.tuerce += Dibujo.azar:NextNumber(-1, 1) * tiembla * 10
	end
	C.ladeo += golpe.X * 9
	resolver(j, e, C, dt)

	-- qué tan rápido va la cabeza, vista desde ella: lo que cuelga se queda atrás
	local cabeza: CFrame = j.libre.Craneo or NADA
	local antes = e.antesCabeza or cabeza
	e.antesCabeza = cabeza
	local vel = cabeza:VectorToObjectSpace(cabeza.Position - antes.Position) / (math.max(dt, 0.004) * k)
	if vel.Magnitude > 90 then
		vel = vel.Unit * 90
	end
	local arrastre: Vector3 = Marioneta.resorte(j, "arrastre", vel, 2.4, 0.45, dt)

	-- la boca: de dos partes, o de cuatro como una flor
	local abre: number, flor: number = C.abre, clamp(C.flor, 0, 1)
	local casta = if tiembla > 0 then Dibujo.azar:NextNumber(-1, 1) * tiembla * 4 else 0
	local hx, hy = mezclar(7 * abre, 20 * abre, flor), 28 * abre * flor
	local qx, qy = mezclar(-26 * abre, -28 * abre, flor) + casta, 21 * abre * flor
	pose.HocicoD, pose.HocicoI = gira(hx, -hy, 0), gira(hx, hy, 0)
	pose.QuijadaD, pose.QuijadaI = gira(qx, -qy, 0), gira(qx, qy, 0)
	-- el corazón late
	local late: number = C.late
	pose.Nucleo = CFrame.new(0, 0, -0.25 * late * k)
	j.tallas.Nucleo = 1 + late * 0.3 + math.max(0, C.nucleo - 1) * 0.5
	-- las aletas llegan al final: se doblan contra el agua y regresan
	local ay: number, aletaZ: number = C.aletaY, C.aletaZ
	local cede = clamp(-arrastre.Z * 0.5, -22, 30) -- al ir de frente se pliegan
	for s = -1, 1, 2 do
		local q = if s > 0 then "AletaD" else "AletaI"
		local y: number = Marioneta.resorte(j, q, ay - cede + arrastre.X * s * 0.5, 3.2, 0.4, dt)
		pose[q] = gira(0, s * y, -s * (aletaZ + arrastre.Y * 0.25))
	end

	-- luces: la onda sube por el cuello; ojos, corazón y branquias
	local luz: number, sube: number = C.luz, C.sube
	for a = 1, 5 do
		local pulso = math.max(0, math.sin(t * 2.6 - a * 0.9)) ^ 3
		pinta(e, CUELLO[a] .. "_luz", luz * (0.75 + 0.5 * pulso * sube))
	end
	pinta(e, "Craneo_luz", luz * (0.8 + 0.35 * late))
	pinta(e, "Craneo_luz2", C.ojos)
	pinta(e, "Nucleo", C.nucleo + late * 0.3)
	pinta(e, "Nucleo_luz", C.nucleo * (0.7 + late * 0.5))
	pinta(e, "Furia", 0.8 + late * 0.4)
	pinta(e, "Furia_luz", C.ojos)
	pinta(e, "Mascara_luz", luz)
	pinta(e, "Peto_luz", luz * (0.8 + late * 0.3))
	pinta(e, "Silla_luz", luz)
	-- las espinas: de la cabeza a la cola, una por una
	local cuantas: number, crece: number = C.espinas, C.espinaTalla
	for i, nombre in ESPINAS do
		ver(e, nombre, dos and i <= cuantas)
		j.tallas[nombre] = crece * (if dos and cuantas - i < 1 then 1.25 - 0.25 * clamp(cuantas - i, 0, 1) else 1)
		pinta(e, nombre, 0.85 + 0.3 * math.max(0, math.sin(t * 3.1 - i * 0.5)) + (crece - 1) * 3)
	end

	-- su espejo de agua
	local charca: number = clamp(C.charca, 0, 1)
	if charca > 0.01 then
		e.suyaSeca = 0
		local suya = e.suya or Mar.charca(7.5 * k, tono)
		e.suya = suya
		suya.poner(C.charcaEn, charca)
	else
		local suya = e.suya
		e.suyaSeca += dt
		if suya and e.suyaSeca > 0.4 then
			suya.quitar()
			e.suya = nil
		end
	end
	if C.entrada > 0.01 then
		local entrada = e.entrada or Mar.charca(7.5 * k, tono)
		e.entrada = entrada
		entrada.poner(C.entradaEn, clamp(C.entrada, 0, 1))
	else
		local entrada = e.entrada
		if entrada then
			entrada.quitar()
			e.entrada = nil
		end
	end

	-- los arcos del lomo: ruedan al salir y al hundirse; afuera se mecen como una rueda que no acaba de pasar
	local salen: number, prisa: number = C.arcos, C.prisa
	local rueda: number = C.arcoRueda
	e.turno -= dt
	for n, a in { e.arcoD, e.arcoI } do
		local D = n == 1
		if rueda < 0.5 and mudar(j, e, a, n, e.turno <= 0 and a.u >= 0.8) then
			e.turno = 1.4 -- de uno en uno
		end
		local lugar, rumbo = a.casa or pie, a.casaRumbo
		if rueda > 0.5 then -- corren en círculo alrededor de la sala
			local ang = e.rueda + (if D then 0 else math.pi)
			local fueraDe = V(math.cos(ang), 0, math.sin(ang))
			lugar, rumbo = e.sala + fueraDe * (34 * k), deA(if D then V(0.978, 0, 0.207) else V(0.963, 0, -0.268), derecha(fueraDe))
		end
		local sale = asomar(j, e, a, dt, salen >= n - 0.5, lugar, rumbo :: CFrame, rueda > 0.5, prisa)
		local f = Curva.suave(sale)
		local mece = math.sin(t * 0.9 + n * 2) * 8 + (if rueda > 0.5 then math.sin(t * 7 + n) * 14 else 0)
		local gradosRueda = (1 - f) * (if D then 150 else -140) + mece * f
		local suyo = if D then rodar(j, "ArcoD1", RUEDA_D, EJE_D, gradosRueda) else rodar(j, "ArcoI1", RUEDA_I, EJE_I, gradosRueda)
		plantar(j, a, f, suyo, (0.5 - math.sin(t * 1.1 + n * 1.7) * 0.5) * k)
	end
	local mastil: number = Marioneta.resorte(j, "mastil", math.sin(t * 2.4) * 4 + (1 - Curva.suave(clamp((e.arcoI.u - 0.3) / 0.5, 0, 1))) * 30, 1.6, 0.35, dt)
	pose.Mastil = gira(0, 0, mastil)
	pose.Ancla = gira(0, 0, vibra(e.arcoD.u - 0.3, 5, 4, 30))

	-- la cola: en su lugar, tendida para barrer, o de aleta cuando él nada bajo el piso
	local modo = math.floor(C.colaModo + 0.5)
	local cola = e.cola
	local tiende: number, latigo: number = C.colaTiende, C.colaLatigo
	if modo == 1 then
		local hacia = unidad(plano(C.colaDir), j.suelo.LookVector)
		local sale = asomar(j, e, cola, dt, true, C.colaEn, deA(COLA_CURVA, hacia), C.colaPega > 0.5, 2.2)
		local f = Curva.frena(sale)
		plantar(j, cola, f, CFrame.fromAxisAngle(COLA_EJE, rad(tiende * 66)) * gira(0, 0, latigo * 0.3))
		pose.Cola2 = CFrame.fromAxisAngle(COLA_EJE, rad(tiende * 4)) * CFrame.Angles(0, rad(-latigo * 0.5), 0)
		pose.ColaAleta = CFrame.fromAxisAngle(COLA_EJE, rad(tiende * -20)) * CFrame.Angles(0, rad(-latigo * 0.5), 0)
	elseif modo == 2 then
		local va = j.suelo.LookVector
		local giro = deA(COLA_CURVA, -va)
		local sale = asomar(j, e, cola, dt, true, pie - giro * (V(3.2, 0, -0.85) * k), giro, true, 2) -- la aleta, no la raíz, es la que va sobre él
		local curva0: number = Marioneta.resorte(j, "aletaCurva", j.suelo.RightVector:Dot(e.velCabeza), 2, 0.6, dt)
		plantar(j, cola, Curva.frena(sale), gira(0, 0, clamp(curva0, -1, 1) * 24), 5.5 * k)
		pose.Cola2 = gira(0, 0, math.sin(t * 9) * 3)
		pose.ColaAleta = gira(math.sin(t * 7) * 3, 0, math.sin(t * 9 - 1) * 6)
	else
		if mudar(j, e, cola, 3, e.turno <= 0 and cola.u >= 0.8) then
			e.turno = 1.4
		end
		local sale = asomar(j, e, cola, dt, modo == 0 and salen >= 2.5, cola.casa or pie, cola.casaRumbo, false, prisa)
		plantar(j, cola, Curva.frena(sale), gira(math.sin(t * 1.1) * 7, 0, math.sin(t * 0.8 + 1) * 9))
		pose.Cola2 = gira(math.sin(t * 1.1 - 0.8) * 6, 0, math.sin(t * 0.8) * 10)
		pose.ColaAleta = gira(0, 0, math.sin(t * 0.8 - 0.9) * 12)
	end
	local tallaCola: number = C.colaTalla
	if tallaCola ~= 1 then -- al crecer, cada tramo empuja al que sigue
		local pv = j.pivotes
		pose.Cola2 = CFrame.new(((pv.Cola2 or CERO) - (pv.Cola1 or CERO)) * (tallaCola - 1)) * pose.Cola2
		pose.ColaAleta = CFrame.new(((pv.ColaAleta or CERO) - (pv.Cola2 or CERO)) * (tallaCola - 1)) * pose.ColaAleta
	end
	j.tallas.Cola1, j.tallas.Cola2, j.tallas.ColaAleta = tallaCola, tallaCola, tallaCola * (1 + vibra(cola.u - 0.3, 0.3, 5, 16))

	-- los tentáculos: cada uno vive donde rompió su columna; se mecen a su ritmo y voltean a quien se les acerca
	if dos then
		local cuantos: number = C.tentaculos
		local vista = j.vista
		for i, x in e.tent do
			local a, A, B, Cc = x.a, x.piezas[1], x.piezas[2], x.piezas[3]
			local casa = dicho(e, A_CASA[i])
			local azo = x.azote
			local lugar, hacia, apura = casa or a.en, x.mira, 1.3
			local gA, gB, gC, talla, tuerce = 0, 0, 0, 1, 0
			if azo then
				local az = azo
				local tau = t - az.t0 - az.aviso
				lugar, hacia, apura = az.desde, az.dir, 5
				local alza = claves(tau, { { -az.aviso + 0.3, 0 }, { -0.22, 1, "suave" } })
				local cae = claves(tau, { { -0.13, 0 }, { 0, 1, "cae" } })
				local queda = 1 - Curva.suave(tramo(tau, az.tendido, az.tendido + 0.5))
				local atras0 = alza * (1 - cae)
				gA = (-24 * atras0 + 79 * cae) * queda + vibra(tau, 4, 7, 26)
				gB = (-34 * atras0 - 21 * cae) * queda + vibra(tau, 9, 6, 31)
				gC = (-38 * atras0 - 44 * cae) * queda + vibra(tau - 0.03, 14, 6, 35)
				tuerce = atras0 * 40 * (if i % 2 == 0 then 1 else -1)
				talla = 1 + (az.largo / (23 * k) - 1) * cae * queda
				if tau >= 0 and not az.pego then
					az.pego = true
					local golpe0 = piso(j, az.desde)
					Mar.latigo(golpe0, az.dir, az.largo, tono)
					Dibujo.sacudir(0.5, golpe0 + az.dir * (az.largo * 0.6))
					sonar("salpica", golpe0 + az.dir * (az.largo * 0.5), 0.7, 0.9)
					sonar("choque", golpe0 + az.dir * (az.largo * 0.5), 0.6, 0.6)
				end
				if tau > az.tendido + 0.5 then
					x.azote = nil
				end
			else
				local mira = unidad(plano(e.sala - a.en), x.curva)
				if vista and plano(vista - a.en).Magnitude < 46 then
					mira = unidad(plano(vista - a.en), mira)
				end
				hacia = mira
				local r = t * x.ritmo
				gA = math.sin(r) * 6
				gB = math.sin(r * 1.3 - 1) * 12
				gC = math.sin(r * 1.7 - 2.2) * 14 + math.max(0, math.sin(r * 0.4)) * 10
				tuerce = math.sin(r * 0.6 + i) * 14
			end
			x.mira = unidad(x.mira:Lerp(hacia, 1 - math.exp(-(if azo then 14 else 2.2) * dt)), hacia)
			local sale = asomar(j, e, a, dt, casa ~= nil and cuantos >= i - 0.5, lugar, deA(x.curva, x.mira), true, apura, azo == nil)
			local f = Curva.pasa(sale)
			local eje = x.eje
			local pv = j.pivotes
			plantar(j, a, math.min(f, 1), CFrame.Angles(0, rad(tuerce), 0) * CFrame.fromAxisAngle(eje, rad(gA + (1 - sale) * 30)))
			pose[B] = CFrame.new(((pv[B] or CERO) - (pv[A] or CERO)) * (talla - 1)) * CFrame.fromAxisAngle(eje, rad(gB + (f - 1) * 60))
			pose[Cc] = CFrame.new(((pv[Cc] or CERO) - (pv[B] or CERO)) * (talla - 1)) * CFrame.fromAxisAngle(eje, rad(gC + (f - 1) * 90))
			j.tallas[A], j.tallas[B], j.tallas[Cc] = talla, talla, talla
			pinta(e, T_LUZ[i][1], 1 + (talla - 1) * 2)
			pinta(e, T_LUZ[i][2], 1 + (talla - 1) * 2)
			pinta(e, T_LUZ[i][3], 0.8 + 0.4 * math.max(0, math.sin(t * 3 + i)) + (talla - 1) * 3)
		end
	end

	-- lo que tiene en el agua mientras se lo pidan: el chorro, lo que junta en la boca, la sombra, la cuña de la aleta
	local boca: Vector3 = C.punta
	if C.chorro > 0.5 then
		local ch = e.chorro or Mar.chorro(tono)
		e.chorro = ch
		ch.poner(boca, C.chorroA)
	else
		local viejo = e.chorro
		if viejo then
			viejo.quitar()
			e.chorro = nil
		end
	end
	if C.carga > 0.01 then
		local ca = e.carga or Mar.carga(tono)
		e.carga = ca
		ca.poner(boca, clamp(C.carga, 0, 1))
	else
		local viejo = e.carga
		if viejo then
			viejo.quitar()
			e.carga = nil
		end
	end
	if C.sombra > 0.05 then
		local so = e.sombra or Mar.sombra(tono)
		e.sombra = so
		so.poner(C.sombraEn, C.sombra, clamp(C.sombraClaro, 0, 1))
	else
		local viejo = e.sombra
		if viejo then
			viejo.quitar()
			e.sombra = nil
		end
	end
	local va = plano(pie - (e.antesPie or pie)) / math.max(dt, 0.004)
	e.antesPie = pie
	e.velCabeza = e.velCabeza:Lerp(if va.Magnitude < 80 then va else CERO, 1 - math.exp(-6 * dt))
	if modo == 2 and not j.muerto then
		local al = e.aleta or Mar.aleta(tono)
		e.aleta = al
		al.poner(pie, j.suelo.LookVector, e.velCabeza.Magnitude)
	else
		local viejo = e.aleta
		if viejo then
			viejo.quitar()
			e.aleta = nil
		end
	end

	-- dormido: dos luces bajo el agua y burbujas
	local duerme = not e.despierto and not j.muerto
	if duerme then
		if #e.ojos == 0 then
			for i = 1, 2 do
				e.ojos[i] = Dibujo.parte(Enum.PartType.Block, V(2.4, 0.12, 1), CFrame.new(0, -60, 0), CLARA, Enum.Material.Neon, 0.2)
			end
		end
		local centro = j.suelo * CFrame.new(math.sin(t * 0.21) * 3, 0.22, math.cos(t * 0.17) * 2) * CFrame.Angles(0, math.sin(t * 0.13) * 0.5, 0)
		local abre0 = if t % 5.3 < 0.16 then 0.05 else 0.8 + 0.2 * math.sin(t * 1.3)
		for i, p in e.ojos do
			p.CFrame = centro * CFrame.new((i * 2 - 3) * 2.6, 0, -3) * CFrame.Angles(0, (i * 2 - 3) * -0.3, 0)
			p.Transparency = 1 - abre0 * 0.75
		end
		e.burbuja -= dt
		if e.burbuja <= 0 then
			e.burbuja = Dibujo.azar:NextNumber(0.7, 1.6)
			local p = centro.Position + V(Dibujo.azar:NextNumber(-7, 7), 0.4, Dibujo.azar:NextNumber(-7, 7))
			Pixel.cubos(p, 3, ESPUMA, 5, 0.5, 0.9, { abre = 0.2, cae = 0.15, sube = 6 })
		end
	elseif #e.ojos > 0 then
		for _, p in e.ojos do
			p:Destroy()
		end
		table.clear(e.ojos)
	end
end

-- ===== Lo que hace =====
local acciones: { [string]: Marioneta.Accion } = {}
local AZAR = Dibujo.azar
-- A dónde apunta un golpe: lo que dijo el servidor o, mientras llega, a quien tiene enfrente.
local function blanco(j: Jefe, g: Gesto, lejos: number): Vector3
	local p = g.punto or j.vista or (j.suelo.Position + j.suelo.LookVector * (lejos * j.k))
	return piso(j, p)
end
-- La nuca a `alto` del piso y `atras` del pie, en el rumbo `d`.
local function nucaEn(j: Jefe, d: Vector3, alto: number, atras0: number, lado: number?): Vector3
	return j.suelo.Position + (ARRIBA * alto - d * atras0 + derecha(d) * (lado or 0)) * j.k
end
-- Pone la cabeza: la nuca en `nuca`, la cara hacia `cara`. `w`: cuánto manda sobre lo que ya traía.
local function cabezaEn(j: Jefe, C: Canales, nuca: Vector3, cara: Vector3, d: Vector3, w: number)
	local e: Suyo = j.propio
	pon(C, "punta", bocaDesde(e, nuca, cara, d), w)
	pon(C, "cara", cara, w)
	pon(C, "rumbo", d, w)
end
local function ruge(j: Jefe, fuerza: number, tono: number, mudo: boolean?)
	local e: Suyo = j.propio
	local boca = bocaDe(j)
	local cara = j.marcos.Craneo.LookVector
	if not mudo then
		Mar.ruge(boca, cara, 9 * fuerza, tonoDe(j))
	end
	sonar("ballena", boca, tono, 1.3 * fuerza)
	sonar("rugido", boca, tono * 0.7, 0.8 * fuerza)
	Dibujo.sacudir(0.8 * fuerza, boca)
	Marioneta.empujar(j, "AletaD", 160 * fuerza)
	Marioneta.empujar(j, "AletaI", 160 * fuerza)
	e.estela = j.reloj
end
local function escurre(j: Jefe, nombres: { string }, segundos: number)
	local e: Suyo = j.propio
	for _, nombre in nombres do
		local lista = e.de[nombre]
		if lista and lista[1] then
			Mar.escurre(lista[1], segundos, tonoDe(j))
		end
	end
end

-- Alguien entra. El piso tiembla; sale un arco del lomo, otro, la cola… y de pronto revienta el cuello: sube chorreando hasta
-- arriba, baja despacio a mirarte, se le prenden los ojos, eriza las aletas y ruge.
acciones.alerta = {
	sigue = 1.1, entra = 0.05, sale = 0.7,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local k = j.k
		local T = t + g.dur
		local pie, frente = j.suelo.Position, j.suelo.LookVector
		local sale = T - (g.dur - 0.62) -- desde que revienta el cuello
		C.arcos = if T < 0.05 then 0 elseif T < 0.3 then 1 elseif T < 0.55 then 2 else 3
		C.prisa = 1.7
		C.charca = tramo(sale, -0.32, -0.02)
		C.colaModo = 0
		C.tentaculos = 0
		-- sube de golpe mirando al cielo, se pasa, y baja despacio a verte
		local alto = claves(sale, { { 0, -26 }, { 0.3, 31, "frena" }, { 0.5, 29.5 }, { 0.62, 25, "suave" }, { 0.95, 24.5 }, { 1.4, 22.5 } })
		local d = frente
		local mira = if j.vista then unidad(j.vista + V(0, 2, 0) - (pie + ARRIBA * (25 * k)), d) else (d - ARRIBA * 0.4).Unit
		local baja = claves(sale, { { 0.22, 0 }, { 0.6, 1, "suave" } })
		local toma = claves(t, { { -0.2, 0 }, { -0.06, 1 }, { 0, 0, "cae" } }) -- toma aire
		local grita = claves(t, { { -0.05, 0 }, { 0, 1, "cae" }, { 0.6, 1 }, { 0.95, 0 } })
		local cara = ((ARRIBA + d * 0.15):Lerp(mira, baja) + ARRIBA * (toma * 0.35 + grita * 0.22)).Unit
		local nuca = nucaEn(j, d, alto + toma * 1.5, 1.4 + toma * 2.5 - grita * 4.5)
		cabezaEn(j, C, nuca, cara, d, 1)
		C.llega = ARRIBA - d * (0.1 + grita * 0.35)
		C.pecho = claves(sale, { { 0, 0 }, { 0.5, 5 }, { 0.9, 7 } }) + grita * 3
		C.onda, C.ritmo = claves(sale, { { 0, 0 }, { 0.3, 2.2 }, { 0.9, 1 } }), 5
		C.tenso = 1.5
		C.abre = claves(sale, { { 0, 0.05 }, { 0.3, 0.3 }, { 0.6, 0.12 } }) + toma * 0.3 + grita * 1.1
		C.ladeo = baja * (1 - grita) * 7 + vibra(t, 3, 4, 40)
		C.tiembla = grita * 0.5 * (1 - tramo(t, 0.4, 0.9))
		C.aletaY = claves(sale, { { 0, -26 }, { 0.3, -30 }, { 0.5, -6, "pasa" }, { 0.56, -6 } }) + claves(t, { { -0.2, 0 }, { -0.06, 22, "pasa" }, { 0.8, 18 }, { 1.1, 0 } })
		C.aletaZ = claves(t, { { -0.2, 0 }, { -0.06, 9, "pasa" }, { 0.8, 8 }, { 1.1, 0 } })
		-- los ojos se le prenden a saltos
		local ojo = sale - 0.55
		C.ojos = if ojo < 0 then 0 else math.min(1, math.floor(ojo / 0.07) / 3 * 0.8 + 0.2) + grita * 0.6
		C.luz = claves(sale, { { -0.6, 0.25 }, { 0, 0.4 }, { 0.3, 1.2 }, { 0.6, 0.9 } }) + grita * 0.5
		C.nucleo = 1 + grita * 0.8
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local p = j.suelo.Position
			Dibujo.sacudir(0.35, p)
			sonar("retumbo", p, 0.7, 0.9)
			sonar("burbujas", p, 0.8, 0.9)
		end },
		{ t = -0.62, haz = function(j: Jefe)
			local p = j.suelo.Position
			Mar.revienta(p, 12, tonoDe(j))
			sonar("zambullida", p, 0.8, 1.3)
			sonar("oleaje", p, 1, 0.9)
			Dibujo.sacudir(0.9, p)
			escurre(j, { "Craneo", "Cuello5", "Cuello4", "Cuello3", "Cuello2" }, 2.2)
		end },
		{ t = -0.2, haz = function(j: Jefe)
			sonar("soplo", bocaDe(j), 0.5, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			ruge(j, 1.2, 0.85)
			Cine.impacto(bocaDe(j), coloresDe(j)[2])
		end },
		{ t = 0.25, haz = function(j: Jefe)
			ruge(j, 0.7, 0.8)
		end },
	},
}

-- ===== Mordida del abismo ===== : echa atrás la cabeza, abre la quijada y se queda fija un instante, temblando; cae como un martillo
-- justo donde se fijó su sombra. Si es la última, ahí se queda clavada.
acciones.mordida = {
	sigue = 0.55, entra = 0.16, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local pie = j.suelo.Position
		local punto = blanco(j, g, 26)
		local d = unidad(plano(punto - pie), j.suelo.LookVector)
		local dos = j.fase == 2
		local ultima = g.d.ultima ~= false
		local sube = claves(T, { { 0, 0 }, { g.dur - 0.32, 1, "suave" } })
		local cae = claves(t, { { -0.15, 0 }, { 0, 1, "cae" } })
		local vuelve = if ultima then 0 else Curva.suave(tramo(t, 0.14, 0.55))
		-- arriba y atrás, con el blanco a la vista
		local quieta = claves(t, { { -0.32, 0 }, { -0.15, 1 } })
		local arriba = nucaEn(j, d, 27.5 + quieta * 1.2, 5.5 + quieta * 1.5, if dos then math.sin(T * 9) * 1.6 * (1 - quieta) else 0)
		local caraArriba = unidad(punto + V(0, 3 * k, 0) - arriba, d)
		local puntaArriba = bocaDesde(e, arriba, caraArriba, d)
		-- abajo: la boca en el punto, la quijada en el piso
		local a = rad(17 + vibra(t, 9, 8, 24))
		local caraAbajo = d * math.cos(a) - ARRIBA * math.sin(a)
		local abajo = V(punto.X, pie.Y + 0.5 * k, punto.Z)
		local w = sube * (1 - vuelve)
		pon(C, "punta", puntaArriba:Lerp(abajo, cae), w)
		pon(C, "cara", caraArriba:Lerp(caraAbajo, cae).Unit, w)
		pon(C, "rumbo", d, w)
		pon(C, "llega", (ARRIBA - d * 0.3):Lerp(d + ARRIBA * 0.12, cae), w)
		pon(C, "pecho", mezclar(9.5, 2.5, cae), w)
		pon(C, "onda", 0.5 * (1 - cae), w)
		pon(C, "tenso", 1 + cae * 0.8, w)
		pon(C, "abre", if t < 0 then claves(T, { { 0.1, 0.15 }, { g.dur - 0.4, 1.15, "suave" } }) elseif ultima then claves(t, { { 0, 0 }, { 0.2, 0 }, { 0.5, 0.5 } }) else 0, w)
		pon(C, "ladeo", (1 - cae) * (if dos then math.sin(T * 13) * 7 else 4) + vibra(t, 6, 7, 30), w)
		pon(C, "tiembla", claves(t, { { -0.32, 0 }, { -0.27, 0.8 }, { -0.16, 0.8 }, { -0.14, 0 } }), w)
		pon(C, "tuerce", (1 - cae) * 12, w)
		pon(C, "aletaY", mezclar(20, -8, cae), w)
		pon(C, "aletaZ", mezclar(8, -24, cae), w)
		pon(C, "espinaTalla", 1 + 0.2 * quieta * (1 - cae), w)
		pon(C, "nucleo", 1 + quieta * 0.6, w)
		pon(C, "jala", vibra(t, 0.8, 6, 18), w)
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ballena", bocaDe(j), 1.25, 0.6)
		end },
		{ t = -0.3, haz = function(j: Jefe)
			sonar("chasquido", bocaDe(j), 0.6, 1)
		end },
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = blanco(j, g, 26)
			Mar.revienta(p, 8, tonoDe(j))
			Dibujo.sacudir(1, p)
			sonar("golpazo", p, 0.75, 1.2)
			sonar("zambullida", p, 1.15, 0.9)
			Cine.impacto(p, coloresDe(j)[2])
			escurre(j, { "Craneo" }, 1.2)
		end },
	},
}

-- ===== Coletazo ===== : la cola se hunde donde esté y sale junto al cuello, con la aleta abierta de golpe; se tiende y barre a ras
-- del piso. Enfurecido la regresa.
acciones.coletazo = {
	sigue = 2.3, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local k = j.k
		local T = t + g.dur
		local D = g.d
		local pie = j.suelo.Position
		local dir = unidad(plano(D.dir or j.suelo.LookVector), j.suelo.LookVector)
		local barre: number, regresa: number, veces: number, sentido: number, abre: number = D.barre or 0.5, D.regresa or 0.6, D.veces or 1, D.sentido or 1, D.abre or 150
		local otra = barre + regresa
		local fin = barre + (veces - 1) * otra
		local vuelta = veces >= 2 and t > barre + regresa * 0.3
		local yendo = if vuelta then -sentido else sentido
		local ang = if vuelta then -sentido * (clamp((t - otra) / barre, 0, 1) - 0.5) * abre else sentido * (clamp(t / barre, 0, 1) - 0.5) * abre
		local corre = if (t > 0 and t < barre) or (vuelta and t > otra and t < fin) then 1 else 0
		-- se tiende de golpe justo antes de barrer; entre una y otra se alza a medias
		local tiende = claves(t, { { -0.13, 0 }, { 0, 1, "cae" } })
		if veces >= 2 then
			tiende *= 1 - 0.4 * math.sin(tramo(t, barre + 0.02, otra - 0.02) * math.pi) ^ 2
		end
		tiende *= 1 - Curva.suave(tramo(t, fin + 0.08, fin + 0.45))
		C.colaModo, C.colaPega = 1, 1
		C.colaDir = girada(dir, ang)
		C.colaEn = pie + girada(dir, ang) * (10.5 * k)
		-- antes de caer: de pie, echada hacia atrás del golpe
		local carga = claves(T, { { 0.45, 0 }, { g.dur - 0.2, 1, "suave" } }) * (1 - tiende)
		C.colaTiende = tiende - carga * 0.24
		C.colaLatigo = -yendo * (carga * 46 + corre * 30) + vibra(t - fin, 30, 6, 20) * yendo
		C.colaTalla = 1.75
		if t > fin + 0.5 then
			C.colaModo = -1
		end
		-- él se aparta y la sigue con la cabeza
		local w = Curva.suave(tramo(T, 0, 0.35)) * (1 - Curva.suave(tramo(t, fin, fin + 0.5)))
		local lado = derecha(dir) * (ang / 75)
		local nuca = nucaEn(j, dir, 25.5 - tiende * 1.5, 4 + tiende * 2) - lado * (2.5 * k)
		cabezaEn(j, C, nuca, (dir * 0.75 + lado * 0.8 - ARRIBA * 0.6).Unit, dir, w)
		pon(C, "ladeo", ang / 75 * -12, w)
		pon(C, "abre", 0.3 + tiende * 0.3, w)
		pon(C, "aletaY", 14, w)
		pon(C, "tuerce", ang / 75 * 20, w)
		pon(C, "pecho", 3, w)
	end,
	marcas = {
		{ t = -0.52, haz = function(j: Jefe)
			local e: Suyo = j.propio
			sonar("soplo", e.cola.en, 0.7, 0.9)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local p = piso(j, e.cola.en)
			Mar.asoma(p, 6, tonoDe(j))
			sonar("oleaje", p, 1.3, 1.1)
			sonar("golpazo", p, 1, 0.8)
			Dibujo.sacudir(0.7, p)
		end },
	},
}

-- ===== Chorro a presión ===== : junta agua con la cabeza en alto, se le hincha el cuello; se planta, baja la cabeza y suelta el chorro,
-- que lo empuja hacia atrás. Enfurecido barre con él.
acciones.chorro = {
	sigue = 3.9, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local D = g.d
		local pie, frente = j.suelo.Position, j.suelo.LookVector
		local alcance: number, corre: number = D.alcance or 68, D.corre or 44
		local fijo = dicho(e, "ChorroD")
		local dir, largo = unidad(plano(blanco(j, g, 30) - pie), frente), alcance
		if fijo and fijo.Y == D.serie then
			dir, largo = unidad(plano(fijo), frente), plano(fijo).Magnitude
		end
		local cruza = alcance / corre
		local barre: number? = D.barre
		local fin = if barre then cruza + barre else (largo - 5) / corre + 0.25
		local llega = math.min(largo, 5 + corre * math.max(t, 0))
		local beta = 0
		if barre and t > cruza then
			local gira = dicho(e, "ChorroG")
			beta = (if gira and gira.Y == D.serie then gira.X else 0) * (D.grados or 62) * clamp((t - cruza) / barre, 0, 1)
			llega = alcance
		end
		local va = girada(dir, beta)
		local w = Curva.suave(tramo(T, 0, 0.3)) * (1 - Curva.suave(tramo(t, fin, fin + 0.45)))
		local sale = t >= 0 and t < fin
		local junta = claves(T, { { 0.1, 0 }, { g.dur - 0.3, 1, "suave" } })
		local suelta = claves(t, { { -0.12, 0 }, { 0, 1, "cae" } })
		local empuje = if sale then 1 + math.sin(t * 31) * 0.25 else 0
		local ras = if barre then Curva.suave(tramo(t, cruza - 0.5, cruza)) else 0 -- al barrer, pegado al piso: va por la misma raya
		local nuca = nucaEn(j, va, mezclar(27, 14 - ras * 6, suelta) + junta * (1 - suelta) * 1.5, mezclar(4.5, 2.5 + empuje * 1.2, suelta), math.sin(t * 23) * 0.5 * empuje)
		local hasta = pie + va * math.max(llega, 19 * k) + ARRIBA * k
		local cara = (va * 0.75 + ARRIBA * 0.66):Lerp(unidad(hasta - (nuca + va * (9 * k)), va), suelta).Unit
		cabezaEn(j, C, nuca, cara, va, w)
		pon(C, "llega", ARRIBA * (1 - suelta * 0.6) + va * (suelta * 0.8 - 0.25), w)
		pon(C, "pecho", mezclar(2, 8, suelta), w)
		pon(C, "onda", junta * (1 - suelta) * 1.6 + empuje * 0.8, w)
		pon(C, "ritmo", 9, w)
		pon(C, "tenso", 1.6, w)
		pon(C, "abre", if t < -0.3 then 0.3 * junta elseif t < -0.1 then 0.04 elseif sale then 0.95 else 0.2, w)
		pon(C, "ladeo", empuje * math.sin(t * 17) * 3, w)
		pon(C, "tiembla", claves(t, { { -0.35, 0 }, { -0.25, 0.7 }, { -0.1, 0.7 }, { -0.05, 0 } }) + (if sale then 0.22 else 0), w)
		pon(C, "aletaY", mezclar(junta * 24, -20, suelta), w)
		pon(C, "luz", 1 + junta * 0.6, w)
		pon(C, "nucleo", 1 + junta * 0.7, w)
		C.carga = if t < 0 then junta else 0
		C.chorro = if sale then 1 else 0
		C.chorroA = hasta
		if t >= 0 and not D.salio then
			D.salio = true
			local boca = bocaDe(j)
			sonar("chorro", boca, 1, 1.2)
			sonar("oleaje", boca, 1.4, 0.8)
			Dibujo.sacudir(0.6, boca)
			Marioneta.empujar(j, "AletaD", -200)
			Marioneta.empujar(j, "AletaI", -200)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("burbujas", bocaDe(j), 1.2, 1)
			sonar("soplo", bocaDe(j), 0.6, 0.8)
		end },
	},
}

-- ===== Marejada ===== : se alza y azota el mar con la cabeza: de ahí sale la pared. La segunda la levanta con la cola; la tercera,
-- enfurecido, de otro cabezazo hacia atrás.
acciones.marejada = {
	sigue = 3.7, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local D = g.d
		local pie = j.suelo.Position
		local dir = unidad(plano(D.dir or j.suelo.LookVector), j.suelo.LookVector)
		local n: number, entre: number = D.olas or 2, D.entre or 1.5
		local i = clamp(math.floor((t + entre * 0.5) / entre) + 1, 1, n)
		local u = t - (i - 1) * entre
		local fin = (n - 1) * entre + 0.45
		local w = Curva.suave(tramo(T, 0, 0.3)) * (1 - Curva.suave(tramo(t, fin, fin + 0.5)))
		local alza = if i == 1 then claves(T, { { 0, 0 }, { g.dur - 0.3, 1, "suave" } }) else Curva.suave(tramo(u, -entre * 0.5, -0.25))
		local cae = claves(u, { { -0.14, 0 }, { 0, 1, "cae" } }) * (1 - Curva.suave(tramo(u, 0.22, 0.6)))
		if i == 2 then -- con la cola, detrás de él
			C.colaModo, C.colaPega, C.colaTalla = 1, 0, 1.4
			C.colaEn, C.colaDir = pie + (derecha(dir) * 12 - dir * 3) * k, derecha(dir)
			C.colaTiende = cae - alza * (1 - cae) * 0.2
			C.colaLatigo = vibra(u, 20, 6, 22)
			local nuca = nucaEn(j, dir, 25 + alza * 2, 1 - cae * 3)
			cabezaEn(j, C, nuca, (dir * 0.9 - ARRIBA * 0.35 + derecha(dir) * math.sin(t * 5) * 0.2).Unit, dir, w)
			pon(C, "abre", 0.3 + cae * 0.6, w)
		else
			if t > 0.6 then
				C.colaModo = -1 -- se hunde para dar el suyo
			end
			local hacia = if i == 3 then -dir else dir
			local punto = pie + hacia * (17 * k)
			local arriba = nucaEn(j, hacia, 29, 4.5)
			local caraArriba = (hacia * 0.5 + ARRIBA * 0.85).Unit
			local a = rad(14)
			pon(C, "punta", bocaDesde(e, arriba, caraArriba, hacia):Lerp(V(punto.X, pie.Y + 0.6 * k, punto.Z), cae), w * math.max(alza, cae))
			pon(C, "cara", caraArriba:Lerp(hacia * math.cos(a) - ARRIBA * math.sin(a), cae).Unit, w * math.max(alza, cae))
			pon(C, "rumbo", hacia, w)
			pon(C, "llega", (ARRIBA - hacia * 0.3):Lerp(hacia + ARRIBA * 0.15, cae), w)
			pon(C, "pecho", mezclar(8, 2.5, cae), w)
			pon(C, "abre", alza * (1 - cae) * 0.9, w)
			pon(C, "tenso", 1.5, w)
		end
		pon(C, "aletaY", mezclar(22 * alza, -20, cae), w)
		pon(C, "luz", 1 + alza * 0.5, w)
		if u >= 0 and (D.dadas or 0) < i then
			D.dadas = i
			local p = if i == 2 then piso(j, e.cola.en) + derecha(dir) * (8 * k) else pie + (if i == 3 then -dir else dir) * (17 * k)
			Mar.revienta(p, if i == 2 then 6 else 9, tonoDe(j))
			sonar("oleaje", p, 0.8, 1.3)
			sonar("golpazo", p, 0.8, 1)
			Dibujo.sacudir(0.8, p)
			if i ~= 2 then
				escurre(j, { "Craneo" }, 1)
			end
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ballena", bocaDe(j), 0.9, 1)
		end },
	},
}

-- ===== Zambullida ===== : se alza, dobla el cuello en un arco y se clava de cabeza junto a sí mismo; el arco entero se va tras ella.
-- Por dónde pasa el cuello: sube de su agua, da la vuelta y baja. `baja`: cuánto se ha hundido el arco entero.
local ARCO = 14
local function arco(j: Jefe, e: Suyo, d: Vector3, ancho: number, alto: number, baja: number): { Vector3 }
	local k = j.k
	local pie = j.suelo.Position - ARRIBA * baja
	local pts = e.camino or {}
	e.camino = pts
	pts[1] = pie - ARRIBA * (45 * k)
	for i = 0, ARCO do
		local a = math.pi * i / ARCO
		pts[i + 2] = pie + d * ((1 - math.cos(a)) * ancho * k) + ARRIBA * (math.sin(a) * alto * k)
	end
	pts[ARCO + 3] = pie + d * (2 * ancho * k) - ARRIBA * (45 * k)
	for i = #pts, ARCO + 4, -1 do
		table.remove(pts, i)
	end
	return pts
end
local Z_ANCHO, Z_ALTO = 5.5, 19
acciones.zambullida = {
	sigue = 0.6, entra = 0.2, sale = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local pie, d = j.suelo.Position, j.suelo.LookVector
		local entra = pie + d * (2 * Z_ANCHO * k)
		C.arcos = if T < 0.15 then 3 elseif T < 0.3 then 1 else 0
		C.prisa = 2.4
		if T > 0.3 then
			C.colaModo = -1
		end
		C.entrada, C.entradaEn = tramo(T, 0.25, 0.55) * (1 - tramo(t, 0.5, 0.7)), entra
		C.tentaculos = 4
		-- primero se alza, mirando al cielo, con la boca abierta
		local alza = claves(T, { { 0, 0 }, { g.dur - 0.34, 1, "suave" } })
		local nuca = nucaEn(j, d, 22 + alza * 7.5, 3.5 * alza)
		local w = Curva.suave(tramo(T, 0, 0.3))
		cabezaEn(j, C, nuca, (d * 0.35 + ARRIBA).Unit, d, w)
		pon(C, "abre", alza * 0.8, w)
		pon(C, "aletaY", alza * 24, w)
		pon(C, "pecho", 4, w)
		if t < -0.3 then
			return
		end
		-- y se va por el arco: la cabeza adelante, el cuello detrás como un tren
		local medio = math.pi * math.sqrt((Z_ANCHO * Z_ANCHO + Z_ALTO * Z_ALTO) / 2) * k
		local u = if t < 0 then mezclar(0.47, 1, Curva.cae(tramo(t, -0.3, 0))) else 1 + t * 62 * k / medio
		local s = 45 * k + medio * u
		local base = s - e.total * e.estira - 45 * k -- por dónde va el principio del cuello: que no se asome
		local baja = if base < 0 then math.max(0, base + 2 * k) else math.sin(math.min(base / medio, 0.5) * math.pi) * Z_ALTO * k + 2 * k
		local pts = arco(j, e, d, Z_ANCHO, Z_ALTO, baja)
		local H, va = enCamino(pts, s)
		local mete = Curva.suave(tramo(t, -0.3, -0.18))
		pon(C, "cara", va, mete)
		pon(C, "punta", H + giroCabeza(va, d, 0) * e.bocaRel, mete)
		C.tren, C.trenS = if mete > 0.5 then 1 else 0, s
		C.onda, C.tenso = 0, 2.2
		C.abre = 0.8 * (1 - tramo(t, -0.2, -0.05))
		C.aletaY = -26
		C.charca = 1 - tramo(t, 0.45, 0.6)
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ballena", bocaDe(j), 1.1, 0.9)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = j.suelo.Position + j.suelo.LookVector * (2 * Z_ANCHO * j.k)
			Mar.revienta(p, 10, tonoDe(j))
			sonar("zambullida", p, 0.8, 1.4)
			sonar("oleaje", p, 1, 1)
			Dibujo.sacudir(0.9, p)
			Cine.impacto(p, coloresDe(j)[2])
		end },
	},
}

-- ===== El salto ===== : la aleta se hunde, su sombra crece bajo ti y sale de una mordida derecho hacia arriba; arriba se dobla, te
-- busca, y cae tendido.
acciones.salto = {
	sigue = 1.05, entra = 0.05, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local D = g.d
		local pie = j.suelo.Position
		local nace = tramo(T, D.sigue or 0.5, g.dur)
		if t < 0.12 then
			C.sombra, C.sombraClaro = 4 + 9 * nace, 1 - nace
			C.sombraEn = if g.punto and nace > 0 then piso(j, g.punto) else pie
		end
		if nace > 0 then
			C.colaModo = -1
		end
		if t < -0.07 then
			return
		end
		local cuando: number = D.cae or 0.9
		e.varado = true
		C.arcos = 0
		C.prisa = 2
		C.charca = 1
		local cae = dicho(e, "CaeEn") or (pie + j.suelo.LookVector * (21 * k))
		local d = unidad(plano(cae - pie), j.suelo.LookVector)
		local alto = claves(t, { { -0.07, -16 }, { 0.15, 30, "frena" }, { 0.45, 28, "suave" } })
		local busca = Curva.suave(tramo(t, 0.18, 0.55))
		local golpe = claves(t, { { cuando - 0.16, 0 }, { cuando, 1, "cae" } })
		local arriba = nucaEn(j, d, alto, busca * 5)
		local caraArriba = (ARRIBA + d * 0.12):Lerp(unidad(cae + V(0, 3 * k, 0) - arriba, d), busca).Unit
		local a = rad(17 + vibra(t - cuando, 9, 8, 24))
		C.punta = bocaDesde(e, arriba, caraArriba, d):Lerp(V(cae.X, pie.Y + 0.5 * k, cae.Z), golpe)
		C.cara = caraArriba:Lerp(d * math.cos(a) - ARRIBA * math.sin(a), golpe).Unit
		C.rumbo = d
		C.llega = (ARRIBA - d * (0.3 * busca)):Lerp(d + ARRIBA * 0.12, golpe)
		C.pecho = mezclar(busca * 9, 2.5, golpe)
		C.onda, C.ritmo, C.tenso = (1 - golpe) * busca * 0.8, 6, 2
		C.abre = claves(t, { { -0.07, 1.2 }, { 0.13, 1.2 }, { 0.2, 0 }, { 0.5, 0.15 }, { cuando - 0.18, 1.1 }, { cuando, 0.9 }, { cuando + 0.1, 0.3 } })
		C.ladeo = vibra(t - cuando, 6, 7, 30) + math.sin(t * 6) * 6 * busca * (1 - golpe)
		C.tuerce = (1 - busca) * 50 + busca * (1 - golpe) * 14
		C.tiembla = claves(t, { { cuando - 0.4, 0 }, { cuando - 0.32, 0.8 }, { cuando - 0.17, 0.8 }, { cuando - 0.15, 0 } })
		C.aletaY = if t < 0.2 then -28 else mezclar(22, -22, golpe)
		C.nucleo = 1.4
		C.luz = 1.4
		C.tentaculos = 4
		if t >= cuando and not D.cayo then
			D.cayo = true
			local p = piso(j, cae)
			Mar.revienta(p, 8, tonoDe(j))
			Dibujo.sacudir(1, p)
			sonar("golpazo", p, 0.7, 1.3)
			sonar("zambullida", p, 1.1, 0.9)
			Cine.impacto(p, coloresDe(j)[2])
		end
	end,
	marcas = {
		{ t = -0.6, haz = function(j: Jefe)
			sonar("burbujas", j.suelo.Position, 0.7, 1.1)
			sonar("latido", j.suelo.Position, 0.8, 1)
		end },
		{ t = 0, haz = function(j: Jefe)
			local p = j.suelo.Position
			Mar.revienta(p, 10, tonoDe(j))
			sonar("zambullida", p, 0.7, 1.4)
			sonar("rugido", p, 0.8, 0.9)
			Dibujo.sacudir(1.1, p)
			Cine.impacto(p, coloresDe(j)[2])
			escurre(j, { "Craneo", "Cuello5", "Cuello4", "Cuello3" }, 1.6)
		end },
	},
}

-- ===== Se enfurece ===== : se retuerce, el bronce le estorba y se lo arranca a sacudidas; la luz se le va al violeta de la cabeza a
-- la cola, le brotan las espinas una por una, la boca se le abre en cuatro, y de cada columna rota sale un tentáculo.
acciones.fase = {
	sigue = 1, entra = 0.2, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local D = g.d
		local rompe: number, brotan: number = D.rompe or 1.2, D.brotan or 2.7
		local d = j.suelo.LookVector
		if T >= rompe and not D.roto then
			D.roto = true
			if j.fase ~= 2 then
				e.brota = true
				Pixel.trozos(Marioneta.sueltos(j, { "Mascara", "Collar" }, 26), 2, function(q: Vector3, tam: number)
					Pixel.polvo(q, 2, tam * 0.4, 4, BRONCE)
					sonar("acero", q, AZAR:NextNumber(0.8, 1.2), 0.5)
				end)
				Marioneta.fase(j, 2)
				e.matiz = 0
			end
			local boca = bocaDe(j)
			Pixel.cubos(boca, 6, BRONCE, 26, 0.7, 1)
			sonar("cadenas", boca, 0.8, 1.2)
			sonar("choque", boca, 0.7, 1)
			Dibujo.sacudir(0.9, boca)
			Cine.impacto(boca, VIOLETA)
		end
		local ya = j.fase == 2
		if ya and T >= rompe then
			e.matiz = math.max(e.matiz, tramo(T, rompe, rompe + 1))
		end
		-- se retuerce cada vez más; al romper se queda tieso, arriba
		local duele = claves(T, { { 0, 0 }, { rompe - 0.1, 1 }, { rompe, 0, "cae" } })
		local tieso = claves(T, { { rompe - 0.05, 0 }, { rompe + 0.1, 1 }, { rompe + 0.9, 1 }, { rompe + 1.4, 0, "suave" } })
		local final = claves(t, { { -0.5, 0 }, { -0.12, 1, "suave" }, { 0, 0, "cae" } }) -- toma aire para el último
		local grita = claves(t, { { -0.04, 0 }, { 0, 1, "cae" }, { 0.5, 1 }, { 0.9, 0 } })
		local lado = math.sin(T * 9) * 6 * duele + math.sin(T * 3.1) * 2
		local alto = 22 - duele * 6 + math.sin(T * 13) * duele * 2 + tieso * 7.5 + final * 5 - grita * 5
		local nuca = nucaEn(j, d, alto, 1 + tieso * 2 + final * 4 - grita * 6, lado)
		local cara = (d * (1 - tieso * 0.7 - final * 0.5) + ARRIBA * (-0.5 * duele + tieso * 1.1 + final * 0.8 - grita * 0.25 - 0.2) + derecha(d) * (math.sin(T * 7) * 0.7 * duele)).Unit
		cabezaEn(j, C, nuca, cara, d, 1)
		C.llega = ARRIBA - d * (0.2 + grita * 0.4)
		C.pecho = 5 + grita * 5
		C.onda, C.ritmo, C.tenso = 1 + duele * 2.2, 3 + duele * 9, 1.6
		C.tuerce = math.sin(T * 11) * 45 * duele + tieso * 20
		C.ladeo = math.sin(T * 14) * 16 * duele
		C.tiembla = duele * 0.8 + tieso * 0.5 + grita * 0.5
		C.flor = if ya then Curva.rebota(tramo(T, rompe + 0.05, rompe + 0.5)) else 0
		C.abre = duele * 0.5 + tieso * 1.15 + grita * 1.2 + (if ya then 0.2 else 0) - final * 0.15
		C.aletaY = -14 * duele + tieso * 26 + grita * 24 + final * 10
		C.aletaZ = tieso * 9 + grita * 9
		C.luz = if ya then 1 + tieso * 0.8 + grita * 0.8 elseif (T * 11) % 1 < 0.5 * duele then 0.2 else 1
		C.ojos = 1 + tieso + grita
		C.nucleo = 1 + duele * 0.6 + tieso + grita
		C.espinas = if ya then clamp((T - rompe - 0.15) / 0.085, 0, #ESPINAS) else 0
		C.espinaTalla = 1 + grita * 0.3
		C.arcos = 3
		C.colaModo = 0
		-- los tentáculos: uno tras otro, cada uno rompe su columna
		local cuantos = clamp(math.floor((T - brotan) / 0.15) + 1, 0, 4)
		C.tentaculos = cuantos
		local salidos: number = D.salidos or 0
		if ya and cuantos > salidos then
			D.salidos = cuantos
			local montones = Paisaje.montones(j.tipo, true)
			for i = salidos + 1, cuantos do
				local casa = dicho(e, A_CASA[i])
				if casa then
					local p = piso(j, casa)
					for _, m in montones do
						if plano(m.cf.Position - p).Magnitude < 12 then
							for _, parte in m.partes do
								parte.Parent = nil
							end
						end
					end
					Mar.asoma(p, 7, "ABISMO") -- la columna ya revienta con el aviso del servidor
					sonar("derrumbe", p, 1, 1)
					sonar("zambullida", p, 0.9, 0.8)
					Dibujo.sacudir(0.6, p)
				end
			end
			if cuantos >= 4 then
				e.brota = false
				Paisaje.montones(j.tipo, false)
			end
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ballena", bocaDe(j), 0.6, 1.3)
			sonar("retumbo", j.suelo.Position, 0.8, 1)
		end },
		{ t = -0.4, haz = function(j: Jefe)
			sonar("soplo", bocaDe(j), 0.45, 1.1)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			if e.brota then -- no alcanzó a verlos salir: que no se queden las columnas
				e.brota = false
				Paisaje.montones(j.tipo, false)
			end
			ruge(j, 1.6, 0.6)
			Cine.impacto(bocaDe(j), VIOLETA)
		end },
	},
}

-- ===== Azote ===== (enfurecido): manda a los tentáculos. Baja la cabeza, sisea con la boca en cuatro y la pasa de un lado a otro
-- mientras caen, uno tras otro.
acciones.azote = {
	sigue = 3.6, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		local D = g.d
		local d = j.suelo.LookVector
		local otra: number = D.otra or 2.65
		local i = if t > otra - 1 then 2 else 1
		local u = t - (i - 1) * otra
		local fin = otra + 0.8
		local w = Curva.suave(tramo(T, 0, 0.3)) * (1 - Curva.suave(tramo(t, fin, fin + 0.5)))
		local manda = if i == 1 then claves(T, { { 0, 0 }, { g.dur - 0.25, 1, "suave" } }) else Curva.suave(tramo(u, -0.9, -0.3))
		manda *= 1 - Curva.suave(tramo(u, 0.75, 1.15))
		local pasa = (Curva.suave(tramo(u, -0.1, 0.7)) - 0.5) * (if i == 1 then 2 else -2) -- de un lado a otro mientras pegan
		local golpe = 0
		for n = 0, 3 do
			golpe += vibra(u - n * 0.22, 1, 9, 28)
		end
		local nuca = nucaEn(j, d, 22 - manda * 6 + golpe * 1.2, -2 - manda * 5, pasa * 6 * manda)
		cabezaEn(j, C, nuca, (d + derecha(d) * (pasa * 0.6) - ARRIBA * (0.25 + manda * 0.2)).Unit, d, w)
		pon(C, "pecho", 9 + manda * 3, w)
		pon(C, "abre", 0.3 + manda * 0.75, w)
		pon(C, "ladeo", pasa * -16 * manda, w)
		pon(C, "tuerce", pasa * 26 * manda, w)
		pon(C, "tiembla", manda * 0.35, w)
		pon(C, "aletaY", 8 + manda * 18, w)
		pon(C, "nucleo", 1 + manda * 0.8, w)
		pon(C, "luz", 1 + manda * 0.5 + math.max(0, golpe) * 0.5, w)
		if u >= -0.75 and (D.mandados or 0) < i then
			D.mandados = i
			sonar("soplo", bocaDe(j), 0.4, 1.1)
			sonar("ballena", bocaDe(j), 1.4, 0.7)
		end
	end,
}

-- ===== Rugido de espinas ===== (enfurecido): toma aire y ruge tres veces contra el piso, con la boca abierta en cuatro.
acciones.rugido = {
	sigue = 2.6, entra = 0.25, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		local D = g.d
		local d = j.suelo.LookVector
		local n: number, luego: number = D.veces or 3, D.luego or 0.85
		local i = clamp(math.floor((t + luego * 0.6) / luego) + 1, 1, n)
		local u = t - (i - 1) * luego
		local fin = (n - 1) * luego + 0.5
		local w = Curva.suave(tramo(T, 0, 0.3)) * (1 - Curva.suave(tramo(t, fin, fin + 0.5)))
		local toma = if i == 1 then claves(T, { { 0, 0 }, { g.dur - 0.2, 1, "suave" } }) else Curva.suave(tramo(u, -luego * 0.6, -0.14))
		local grita = claves(u, { { -0.1, 0 }, { 0, 1, "cae" }, { 0.2, 1 }, { 0.34, 0, "suave" } })
		toma *= 1 - grita
		local lado = (i - 2) * 0.55 -- uno a cada lado y el último al frente… de izquierda a derecha
		local hacia = (d + derecha(d) * lado).Unit
		local nuca = nucaEn(j, hacia, 21 + toma * 7.5 - grita * 9, toma * 5 - grita * 9)
		local cara = (hacia * (1 - toma * 0.6) + ARRIBA * (toma * 0.9 - grita * 0.75 - 0.1)).Unit
		cabezaEn(j, C, nuca, cara, hacia, w)
		pon(C, "llega", ARRIBA * (1 - grita * 0.5) + hacia * (grita * 0.7 - 0.2), w)
		pon(C, "pecho", 6 + grita * 5, w)
		pon(C, "onda", 1 + grita * 1.5, w)
		pon(C, "ritmo", 9, w)
		pon(C, "tenso", 1.7, w)
		pon(C, "abre", toma * 0.25 + grita * 1.25, w)
		pon(C, "tiembla", grita * 0.7, w)
		pon(C, "aletaY", toma * -18 + grita * 28, w)
		pon(C, "aletaZ", grita * 10, w)
		if t < fin then
			C.colaModo = -1 -- la cola abajo: lo que ruge es el piso entero
		end
		pon(C, "espinaTalla", 1 + grita * 0.35, w)
		pon(C, "luz", 1 + toma * 0.4 + grita, w)
		pon(C, "nucleo", 1 + toma * 0.6 + grita, w)
		if u >= 0 and (D.dados or 0) < i then
			D.dados = i
			ruge(j, 1.1, 0.7 + i * 0.07, i > 1) -- los anillos sólo en el primero: después ya truena el piso entero
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("soplo", bocaDe(j), 0.45, 1.1)
		end },
	},
}

-- ===== Remolino ===== (enfurecido): mete la cabeza al agua y la hace girar, cada vez más rápido, alrededor del sello; su lomo corre
-- en círculo por toda la sala. Al final se alza y se traga el fondo: ahí se queda clavado.
acciones.remolino = {
	sigue = 3.75, entra = 0.3, sale = 0.3,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local D = g.d
		local pie = j.suelo.Position
		local traga: number = D.traga or 3.4
		local c0: Vector3 = if typeof(D.centro) == "Vector3" then D.centro else e.sala
		local c = piso(j, c0)
		local d = unidad(plano(c - pie), j.suelo.LookVector)
		local vuelta = 2.4 * T + 0.55 * T * T -- cada vez más rápido
		e.rueda += e.dt * (0.5 + T * 0.45)
		C.arcoRueda = if t < traga - 0.3 then 1 else 0
		C.arcos = if t < traga - 0.3 then 3 else 0
		C.prisa = 2
		C.colaModo = -1
		local baja = Curva.suave(tramo(T, 0.15, g.dur))
		local alza = Curva.suave(tramo(t, traga - 0.75, traga - 0.3))
		local cae = claves(t, { { traga - 0.15, 0 }, { traga, 1, "cae" } })
		local radio = mezclar(9, 6, tramo(t, 0, traga)) * (1 - alza)
		local fuera = V(math.cos(vuelta), 0, math.sin(vuelta))
		local va = derecha(fuera)
		local gira = c + (fuera * radio + ARRIBA * mezclar(3.2, 13, alza)) * k
		local caraGira = (va * (1 - alza) + d * alza * 0.4 - ARRIBA * (0.55 + alza * 0.6)).Unit
		local a = rad(24)
		local abajo = V(c.X, pie.Y + 0.5 * k, c.Z)
		local w = baja
		pon(C, "punta", gira:Lerp(abajo, cae), w)
		pon(C, "cara", caraGira:Lerp(d * math.cos(a) - ARRIBA * math.sin(a), cae).Unit, w)
		pon(C, "rumbo", d, w)
		pon(C, "llega", (d + ARRIBA * (0.5 + alza * 0.5)):Lerp(d + ARRIBA * 0.12, cae), w)
		pon(C, "pecho", 3, w)
		pon(C, "onda", 0.6 * (1 - cae), w)
		pon(C, "ritmo", 7, w)
		pon(C, "tenso", 2, w)
		pon(C, "ladeo", (1 - alza) * 35 + vibra(t - traga, 7, 7, 30), w)
		pon(C, "abre", 0.75 + 0.2 * math.sin(T * 9) + alza * 0.4, w)
		pon(C, "aletaY", mezclar(-16, 26, alza) * (1 - cae) - 22 * cae, w)
		pon(C, "tiembla", alza * 0.6 * (1 - cae), w)
		pon(C, "luz", 1.3, w)
		pon(C, "nucleo", 1.5, w)
		if t >= traga and not D.trago then
			D.trago = true
			Mar.revienta(c, 14, "ABISMO")
			Dibujo.sacudir(1.3, c)
			sonar("golpazo", c, 0.6, 1.4)
			sonar("zambullida", c, 0.8, 1.2)
			Cine.impacto(c, VIOLETA)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			sonar("ballena", bocaDe(j), 0.7, 1.2)
			sonar("vortice", j.suelo.Position, 1, 1)
		end },
	},
}

-- ===== Su final ===== : el golpe lo echa atrás con un grito; se le apagan las luces a saltos, tentáculos, lomo y cola se hunden uno
-- por uno; se desploma de frente, da su último aliento y su propio peso lo arrastra, despacio, de vuelta al abismo.
local DERRUMBE, ARRASTRE, FIN = 2.2, 3.4, 5.1
acciones.muerte = {
	sigue = 20, entra = 0.12, sale = 0.1,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo, k = j.propio, j.k
		local T = t + g.dur
		local D = g.d
		e.muriendo = true
		local pie, d = j.suelo.Position, j.suelo.LookVector
		local grita = claves(T, { { 0, 0 }, { 0.12, 1, "frena" }, { 0.55, 1 }, { 0.9, 0, "suave" } })
		local mece = claves(T, { { 0.5, 0 }, { 0.9, 1 }, { DERRUMBE - 0.5, 1 }, { DERRUMBE - 0.25, 0 } })
		local cae = claves(T, { { DERRUMBE - 0.5, 0 }, { DERRUMBE, 1, "cae" } })
		local jala = Curva.suave(tramo(T, ARRASTRE, FIN - 0.5))
		local hunde = Curva.acelera(tramo(T, FIN - 0.75, FIN))
		local punto = pie + d * (mezclar(25, 6.5, jala) * k)
		local nuca = nucaEn(j, d, 24 + grita * 6 - mece * 4 + math.sin(T * 5) * mece * 1.5, 2 + grita * 4, math.sin(T * 3.4) * 7 * mece)
		local caraArriba = (d * (0.4 + mece * 0.5) + ARRIBA * (grita * 1.1 - mece * 0.45 + 0.1) + derecha(d) * (math.sin(T * 3.4 + 1) * 0.6 * mece)).Unit
		local a = rad(8 + hunde * 70)
		local abajo = V(punto.X, pie.Y + 0.6 * k - hunde * 27 * k, punto.Z)
		C.punta = bocaDesde(e, nuca, caraArriba, d):Lerp(abajo, cae)
		C.cara = caraArriba:Lerp(d * math.cos(a) - ARRIBA * math.sin(a), cae).Unit
		C.rumbo = d
		C.llega = (ARRIBA - d * 0.2):Lerp(d + ARRIBA * 0.1, cae)
		C.pecho = mezclar(5, 2, cae)
		C.onda, C.ritmo, C.tenso, C.jala = mece * 2 * (1 - cae), 5, 1.3, 0
		C.tuerce = math.sin(T * 6) * 30 * mece + cae * 25
		C.ladeo = math.sin(T * 8) * 12 * (grita + mece) + cae * 62 -- cae de lado
		C.tiembla = grita * 0.8
		C.abre = grita * 1.2 + mece * 0.4 + cae * (0.45 - 0.3 * tramo(T, 2.9, ARRASTRE))
		C.aletaY = grita * 26 - cae * 26
		C.aletaZ = 0
		-- se apaga a saltos
		local parpadeo = if T < DERRUMBE then (if (T * 9) % 1 < 0.35 + 0.3 * tramo(T, 0.4, DERRUMBE) then 0.25 else 1.1) else 0.3 * (1 - tramo(T, DERRUMBE, 3))
		C.luz = parpadeo
		C.sube = 0
		C.ojos = if T < DERRUMBE then parpadeo else 0.7 * (1 - tramo(T, 2.5, ARRASTRE))
		C.nucleo = if T < DERRUMBE then 1.5 else 1.2 * (1 - tramo(T, 2.6, ARRASTRE))
		local ultimo = (math.max(T - DERRUMBE, 0) ^ 0.7 * 1.1) % 1 -- el corazón, cada vez más lento
		C.late = if T > ARRASTRE then 0 elseif T > DERRUMBE then (if ultimo < 0.15 then 1 else 0) else C.late
		C.espinaTalla = 1 - 0.25 * cae
		C.tentaculos = 4 - math.floor(tramo(T, 0.5, 1.3) * 4 + 0.01)
		C.arcos = if T < 0.9 then 3 elseif T < 1.25 then 2 elseif T < 1.6 then 1 else 0
		C.arcoRueda = 0
		C.colaModo = if T < 1.25 then 0 else -1
		C.prisa = 0.8
		C.charca = 1 - tramo(T, FIN, FIN + 0.3)
		C.chorro, C.carga, C.sombra, C.tren = 0, 0, 0, 0
		if T >= DERRUMBE and not D.cayo then
			D.cayo = true
			local p = piso(j, punto)
			Mar.revienta(p, 9, tonoDe(j))
			Dibujo.sacudir(1.2, p)
			sonar("golpazo", p, 0.6, 1.4)
			sonar("zambullida", p, 0.9, 1)
		end
		if T >= ARRASTRE and not D.jalo then
			D.jalo = true
			sonar("burbujas", pie, 0.6, 1.2)
			sonar("retumbo", pie, 0.6, 0.8)
		end
		if T >= FIN - 0.3 and not D.hundio then
			D.hundio = true
			Mar.asoma(pie, 9, tonoDe(j))
			sonar("zambullida", pie, 0.6, 1.1)
		end
	end,
	marcas = {
		{ t = -9, haz = function(j: Jefe)
			local boca = bocaDe(j)
			Mar.ruge(boca, j.marcos.Craneo.LookVector, 8, tonoDe(j))
			sonar("ballena", boca, 0.55, 1.5)
			sonar("rugido", boca, 0.5, 1)
			Dibujo.sacudir(1, boca)
			Cine.impacto(boca, coloresDe(j)[1])
		end },
	},
}

-- ===== De una cara a otra, y su final =====
local function fase(j: Jefe, n: number)
	local e: Suyo = j.propio
	if e.muriendo then
		return
	end
	for p, clara in e.claras do
		p.Transparency = clara
	end
	table.clear(e.ocultas)
	table.clear(j.tallas)
	for _, g in e.luz do
		g.q = -1
	end
	quitarAgua(e, false)
	e.matiz = if n == 2 then 1 else 0
	e.camino = nil
	for _, x in e.tent do
		x.azote = nil
	end
	if n == 1 then -- vuelve a empezar: bajo el agua, y las columnas otra vez en pie
		local r = raizDe(j, e)
		e.despierto = r ~= nil and r:GetAttribute("Despierto") == true
		e.clavado = nil
		e.brota = false
		Paisaje.montones(j.tipo, true)
	elseif not e.brota then
		Paisaje.montones(j.tipo, false)
	end
end

-- Lo siguen moviendo aquí hasta que acaba de hundirse; luego no queda nada.
local function final(j: Jefe, _: string)
	local e: Suyo = j.propio
	local g = j.gesto
	local falta = if g and g.nombre == "muerte" then FIN + 0.35 - (j.reloj - g.inicio) else 0
	Pixel.animar(function(dt: number, partes: { BasePart }, cfs: { CFrame })
		falta -= dt
		if falta <= 0 or not j.modelo.Parent then
			quitarAgua(e, true)
			j.modelo:Destroy()
			return false
		end
		Marioneta.paso(j, j.centro, 0, dt, partes, cfs)
		return true
	end)
end

local usa: Vfx.Pedido = { kits = table.clone(Mar.usa.kits or {}), dibujos = table.clone(Mar.usa.dibujos or {}) }
local Guion: Marioneta.Guion = {
	nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 3.2, usa = usa,
	aparte = {
		tentaculo = function(j: Jefe, aviso: number, d: { [string]: any })
			local e: Suyo = j.propio
			local x = e.tent[d.i or 0]
			if x and typeof(d.desde) == "Vector3" and typeof(d.dir) == "Vector3" then
				x.azote = { t0 = j.reloj, aviso = aviso, desde = d.desde, dir = unidad(plano(d.dir), x.curva), largo = d.largo or 30, tendido = d.tendido or 1.1, casa = d.casa or d.desde, pego = false, solto = false }
			end
		end,
	},
}
return Guion
