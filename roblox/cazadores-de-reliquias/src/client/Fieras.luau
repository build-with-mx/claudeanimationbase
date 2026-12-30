--!strict
-- Las fieras: enemigos de cuatro patas. Como en Actores, cada movimiento está hecho a mano como POSTURAS (cadera, pecho, cuello, cabeza, cola y dónde
-- pisa cada pata) y se convierte en giros de cada articulación con las medidas de ese cuerpo: así ninguna pata patina ni se hunde.
-- Sus partes se llaman como las de una persona: los brazos son las patas de adelante (hombro, codo y muñeca) y las piernas, las de atrás (cadera,
-- rodilla y tobillo, que en un lobo es el corvejón). Además traen `Cuello` y, si quieren, `Quijada`, `Orejas`, `Cola` y `Cola2`.
local Huesos = require(script.Parent:WaitForChild("Huesos"))
local Titere = require(script.Parent:WaitForChild("Titere"))
local grados, dosHuesos, curva = Huesos.grados, Huesos.dosHuesos, Huesos.curva

type Clip = Titere.Clip
type Num = { number }
-- Medidas para una cadera a 2 studs del piso: +y arriba, -z AL FRENTE. Todo va movido desde como se esculpió, parado. En grados, cabeceo + levanta el
-- frente. En las patas +x es hacia afuera, y `punta` - es apoyarse en los dedos.
export type Pose = {
	t: number?, e: string?, base: boolean?, -- cuándo, cómo se llega (ver Huesos.curva; c = seguido) y si parte de la guardia
	c: Num?, -- cadera: {x, y, z, cabeceo, giro, ladeo}
	p: Num?, n: Num?, h: Num?, -- pecho, cuello y cabeza: {cabeceo, giro, ladeo}
	q: Num?, -- {cuánto abre el hocico, cuánto echa atrás las orejas}
	k: Num?, -- cola: {cabeceo, giro, cabeceo de la punta, giro de la punta}
	DD: Num?, DI: Num?, TD: Num?, TI: Num?, -- patas delanteras y traseras, derecha e izquierda: {x, z, alto, punta}
}
type Hueso = { raiz: Vector3, medio: Vector3, fin: Vector3, apoyo: Vector3 } -- dónde gira cada tramo de una pata y con qué punto pisa
export type Cuerpo = { s: number, raiz: Vector3, cintura: Vector3, patas: { [string]: Hueso }, sueltas: { [string]: boolean } }
-- Quien hace los cálculos de a poco, sin trabar la pantalla (Actores): se le deja un movimiento y cómo hacerlo; `descanso`, para llamarlo entre cuadros.
export type Taller = { encargar: (clip: Clip, hacer: () -> ()) -> (), descanso: () -> () }

local Fieras = {}

local CAMPOS = { -- lo que lleva una postura y cuántos números es
	{ que = "c", n = 6 }, { que = "p", n = 3 }, { que = "n", n = 3 }, { que = "h", n = 3 }, { que = "q", n = 2 }, { que = "k", n = 4 },
	{ que = "DD", n = 4 }, { que = "DI", n = 4 }, { que = "TD", n = 4 }, { que = "TI", n = 4 },
}
local EN: { [string]: number } = {} -- en qué lugar de la lista de números empieza cada cosa
local TOTAL = 0
for _, x in CAMPOS do
	EN[x.que] = TOTAL
	TOTAL += x.n
end
type Pata = { id: string, raiz: string, medio: string, fin: string, pie: string, delante: boolean, lado: number }
local PATAS: { Pata } = {
	{ id = "DD", raiz = "RightShoulder", medio = "RightElbow", fin = "RightWrist", pie = "RightHand", delante = true, lado = 1 },
	{ id = "DI", raiz = "LeftShoulder", medio = "LeftElbow", fin = "LeftWrist", pie = "LeftHand", delante = true, lado = -1 },
	{ id = "TD", raiz = "RightHip", medio = "RightKnee", fin = "RightAnkle", pie = "RightFoot", delante = false, lado = 1 },
	{ id = "TI", raiz = "LeftHip", medio = "LeftKnee", fin = "LeftAnkle", pie = "LeftFoot", delante = false, lado = -1 },
}

-- Nil si no es una fiera completa.
function Fieras.medir(juntas: { Titere.Junta }, piezas: { Titere.Pieza }): Cuerpo?
	local piv: { [string]: Vector3 }, pies: { [string]: number } = {}, {} -- dónde gira cada articulación y dónde quedan los dedos de cada pie
	for _, j in juntas do
		piv[j.nombre] = j.lugar.Position
	end
	for _, z in piezas do
		pies[z.p.Name] = z.base.Position.Z - z.p.Size.Z * 0.28
	end
	local raiz, cintura, cadera = piv.Root, piv.Waist, piv.LeftHip
	if not raiz or not cintura or not cadera or not piv.Cuello or not piv.Neck then
		return nil
	end
	local s = cadera.Y / 2
	local patas: { [string]: Hueso } = {}
	for _, x in PATAS do
		local a, b, c, dedos = piv[x.raiz], piv[x.medio], piv[x.fin], pies[x.pie]
		if not a or not b or not c or not dedos then
			return nil
		end
		patas[x.id] = { raiz = a / s, medio = b / s, fin = c / s, apoyo = Vector3.new(c.X, 0, dedos) / s }
	end
	local sueltas: { [string]: boolean } = {}
	for _, nombre in { "Quijada", "Orejas", "Cola", "Cola2" } do
		sueltas[nombre] = piv[nombre] ~= nil
	end
	return { s = s, raiz = raiz / s, cintura = cintura / s, patas = patas, sueltas = sueltas }
end

-- ===================================================================================================== de la postura a los giros
local function numeros(q: Pose): Num
	local r = table.create(TOTAL, 0)
	for _, x in CAMPOS do
		local v: Num? = (q :: any)[x.que]
		if v then
			local desde = EN[x.que]
			for i = 1, x.n do
				r[desde + i] = v[i] or 0
			end
		end
	end
	return r
end
local function entre(a: Num, b: Num, u: number): Num
	local r = table.create(TOTAL, 0)
	for i = 1, TOTAL do
		r[i] = a[i] + (b[i] - a[i]) * u
	end
	return r
end

local function resolver(c: Cuerpo, x: Num): { [string]: CFrame }
	local a: { [string]: CFrame } = {}
	local function giro(campo: string): CFrame
		local i = EN[campo]
		return grados(x[i + 1], x[i + 2], x[i + 3])
	end
	local mueve = CFrame.new(x[1], x[2], x[3]) * grados(x[4], x[5], x[6])
	a.Root = mueve
	a.Waist = giro("p")
	a.Cuello = giro("n")
	a.Neck = giro("h")
	local cadera = CFrame.new(c.raiz) * mueve * CFrame.new(-c.raiz)
	local pecho = cadera * CFrame.new(c.cintura) * a.Waist * CFrame.new(-c.cintura)
	local q, k = EN.q, EN.k
	if c.sueltas.Quijada then
		a.Quijada = grados(-x[q + 1], 0, 0)
	end
	if c.sueltas.Orejas then
		a.Orejas = grados(x[q + 2], 0, 0)
	end
	if c.sueltas.Cola then
		a.Cola = grados(-x[k + 1], x[k + 2], 0)
	end
	if c.sueltas.Cola2 then
		a.Cola2 = grados(-x[k + 3], x[k + 4], 0)
	end
	for _, z in PATAS do
		local h, i, lado, delante = c.patas[z.id], EN[z.id], z.lado, z.delante
		local padre = if delante then pecho else cadera
		local pisa = h.apoyo + Vector3.new(x[i + 1] * lado, x[i + 3], x[i + 2])
		local F = grados(x[i + 4], 0, 0)
		local d = padre.Rotation:VectorToObjectSpace(pisa + F * (h.fin - h.apoyo) - padre * h.raiz)
		local polo = Vector3.new(lado * 0.1, 0, if delante then 1 else -1)
		local uno, dos = dosHuesos(h.medio - h.raiz, h.fin - h.medio, d, polo, if delante then 1 else -1)
		a[z.raiz], a[z.medio] = uno, dos
		a[z.fin] = (padre.Rotation * uno * dos):Inverse() * F
	end
	return a
end

-- ===================================================================================================== de posturas a movimientos
local HZ = 30
local function compilar(c: Cuerpo, taller: Taller, largo: number, bucle: boolean, muestra: (number) -> Num, extra: { number }): Clip
	local clip: Clip = { largo = largo, bucle = bucle, cuadros = {} }
	taller.encargar(clip, function()
		local n = math.max(1, math.ceil(largo * (if bucle and largo >= 2 then 12 else HZ) - 0.001))
		local tiempos = table.clone(extra)
		for k = 0, n do
			table.insert(tiempos, largo * k / n)
		end
		table.sort(tiempos)
		local cuadros: { Titere.Cuadro } = {} -- se entregan completos, al final
		local antes = -1
		for _, t in tiempos do
			if t - antes > 0.004 then
				table.insert(cuadros, { t = t, a = resolver(c, muestra(t)) })
				antes = t
				taller.descanso()
			end
		end
		clip.cuadros = cuadros
	end)
	return clip
end

local function unirPose(a: Pose, b: Pose): Pose
	local r: any = table.clone(a)
	for k, v in b :: any do
		r[k] = v
	end
	return r
end

-- Posturas con su momento. Lo que una no dice se queda como en la anterior. En los que se repiten, la última vuelve a ser la primera.
type Clave = { t: number, e: string?, x: Num }
local function deClaves(guardia: Pose, claves: { Pose }, bucle: boolean, largo: number): (number) -> Num
	local lista: { Clave } = {}
	local previa = guardia
	for _, k in claves do
		local q = unirPose(if k.base then guardia else previa, k)
		previa = q
		table.insert(lista, { t = k.t or 0, e = k.e, x = numeros(q) })
	end
	if bucle then
		table.insert(lista, { t = largo, e = lista[1].e, x = lista[1].x })
	end
	local n = #lista
	return function(t: number): Num
		local i = 1
		while i < n - 1 and lista[i + 1].t <= t do
			i += 1
		end
		local a, b = lista[i], lista[math.min(i + 1, n)]
		if t >= b.t then
			return b.x
		end
		local u = math.clamp((t - a.t) / math.max(1e-4, b.t - a.t), 0, 1)
		if b.e ~= "c" then
			return entre(a.x, b.x, curva(b.e, u))
		end
		-- curva seguida que pasa por las posturas (Catmull-Rom)
		local t1, t2 = a.t, b.t
		local antes = if i > 1 then lista[i - 1] elseif bucle then lista[n - 1] else a
		local luego = if i + 2 <= n then lista[i + 2] elseif bucle then lista[2] else b
		local t0 = if i > 1 then antes.t elseif bucle then antes.t - largo else t1 - (t2 - t1)
		local t3 = if i + 2 <= n then luego.t elseif bucle then luego.t + largo else t2 + (t2 - t1)
		local function m(p: Num, q: Num, x0: number, x1: number): Num
			return entre(p, q, (t - x0) / math.max(1e-4, x1 - x0))
		end
		local a1, a2, a3 = m(antes.x, a.x, t0, t1), m(a.x, b.x, t1, t2), m(b.x, luego.x, t2, t3)
		return m(m(a1, a2, t0, t2), m(a2, a3, t1, t3), t1, t2)
	end
end

-- Los trotes y galopes: cada pata pisa donde le toca y va hacia atrás justo a la velocidad del cuerpo.
type Paso = { fase: number, apoyo: number, alza: number, centro: number, dobla: number, empuja: number } -- `dobla`: cuánto recoge el pie en el aire
type Marcha = { largo: number, vel: number, pasos: { [string]: Paso }, cuerpo: (f: number, x: Num) -> () }
local function marcha(c: Cuerpo, taller: Taller, base: Pose, m: Marcha): Clip
	local quieta = numeros(base)
	local function muestra(t: number): Num
		local f = (t / m.largo) % 1
		local x = table.clone(quieta)
		m.cuerpo(f, x)
		for pata, y in m.pasos do
			local i = EN[pata]
			local viaje = m.vel * y.apoyo * m.largo -- lo que recorre mientras pisa
			local p = (f - y.fase) % 1
			local z, alto, punta = 0, 0, 0
			if p < y.apoyo then
				local u = p / y.apoyo
				z = y.centro - viaje / 2 + viaje * u
				punta = -y.empuja * math.max(0, (u - 0.55) / 0.45) ^ 1.5
			else
				local u = (p - y.apoyo) / (1 - y.apoyo)
				local atras, adelante = y.centro + viaje / 2, y.centro - viaje / 2
				local tang = m.vel * (1 - y.apoyo) * m.largo * 0.5
				local u2, u3 = u * u, u * u * u
				z = (2 * u3 - 3 * u2 + 1) * atras + (u3 - 2 * u2 + u) * tang + (-2 * u3 + 3 * u2) * adelante + (u3 - u2) * tang
				alto = y.alza * math.sin(math.pi * u ^ 0.8)
				-- primero se recoge y al final estira los dedos para pisar
				punta = -y.empuja * math.max(0, 1 - u / 0.3) - y.dobla * math.sin(math.pi * math.min(1, u / 0.85))
			end
			x[i + 2] += z
			x[i + 3] += alto
			x[i + 4] += punta
		end
		return x
	end
	local clip = compilar(c, taller, m.largo, true, muestra, {})
	clip.vel = m.vel
	return clip
end

-- ===================================================================================================== el reparto
type Lobo = { vel: number, pesado: number } -- studs por segundo persiguiendo; 1 = lobo, más = más grande y más pausado
local LOBOS: { [string]: Lobo } = {
	LoboCristal = { vel = 19, pesado = 1 },
	Alfa = { vel = 17, pesado = 1.3 },
}
function Fieras.sabe(tipo: string): boolean
	return LOBOS[tipo] ~= nil
end

local TAU = math.pi * 2
local function onda(f: number, cuando: number): number -- 1 justo en `cuando`, -1 medio ciclo después
	return math.cos(TAU * (f - cuando))
end

-- El lobo acecha con la cabeza baja, trota al pasear y galopa al perseguir. Muerde con un salto, voltea la mordida o tira un zarpazo.
function Fieras.papel(tipo: string, c: Cuerpo, taller: Taller): Titere.Papel
	local como = LOBOS[tipo]
	local peso = como.pesado
	local G: Pose = {
		c = { 0, -0.12, 0, -1, 0, 0 }, p = { -3, 0, 0 }, n = { -16, 0, 0 }, h = { 13, 0, 0 }, q = { 5, 12 }, k = { 6, 0, 4, 0 },
	}
	local function accion(largo: number, carga: number?, golpe: number?, claves: { Pose }): Clip
		local extra: { number } = {}
		for _, k in claves do
			table.insert(extra, k.t or 0)
		end
		local x = compilar(c, taller, largo, false, deClaves(G, claves, false, largo), extra)
		x.carga, x.golpe = carga, golpe
		return x
	end

	local reposo = 4.4 * peso
	local quieto = compilar(c, taller, reposo, true, deClaves(G, {
		{ t = 0, e = "c" },
		-- respira, olfatea hacia un lado, para las orejas y vuelve a agacharse
		{ t = reposo * 0.17, e = "c", c = { 0.02, -0.17, 0, -1, 0, 1 }, p = { -4, 2, 0 }, n = { -20, 12, 0 }, h = { 16, 8, -4 }, q = { 7, 4 }, k = { 8, 10, 6, 14 } },
		{ t = reposo * 0.36, e = "c", c = { 0.05, -0.1, 0.02, 0, 0, 1 }, p = { -2, 4, 0 }, n = { -8, 20, 0 }, h = { 8, 14, 6 }, q = { 3, -6 }, k = { 4, -4, 2, -8 } },
		{ t = reposo * 0.56, e = "c", c = { 0, -0.17, 0.03, -1, 0, 0 }, p = { -4, 0, 0 }, n = { -24, 0, 0 }, h = { 18, 0, 0 }, q = { 8, 20 }, k = { 8, -12, 6, -14 } },
		{ t = reposo * 0.78, e = "c", c = { -0.05, -0.12, 0, 0, 0, -1 }, p = { -2, -4, 0 }, n = { -12, -18, 0 }, h = { 10, -12, -6 }, q = { 4, 0 }, k = { 5, 6, 3, 10 } },
	}, true, reposo), {})

	-- Trote: las patas en diagonal, de a dos. El cuerpo rebota dos veces por ciclo.
	local lenta = como.vel / 2 / c.s
	local trota: Pose = unirPose(G, { c = { 0, -0.04, 0, 0, 0, 0 }, p = { -1, 0, 0 }, n = { -10, 0, 0 }, h = { 9, 0, 0 }, q = { 8, 8 }, k = { 22, 0, 8, 0 } })
	local function diagonal(fase: number, delante: boolean): Paso
		return { fase = fase, apoyo = 0.46, alza = if delante then 0.36 else 0.3, centro = if delante then -0.04 else 0.02, dobla = if delante then 58 else 26, empuja = if delante then 22 else 30 }
	end
	local camina = marcha(c, taller, trota, {
		largo = 0.52 * peso ^ 0.5, vel = lenta,
		pasos = { TD = diagonal(0, false), DI = diagonal(0.02, true), TI = diagonal(0.5, false), DD = diagonal(0.52, true) },
		cuerpo = function(f: number, x: Num)
			local rebota = math.cos(2 * TAU * (f - 0.48))
			x[2] += 0.055 * rebota
			x[4] += 1.2 * math.cos(2 * TAU * (f - 0.6))
			x[5] += 3 * onda(f, 0.25)
			x[6] += 1.6 * onda(f, 0.7)
			x[EN.p + 2] -= 6 * onda(f, 0.25)
			x[EN.n + 1] += 3 * math.cos(2 * TAU * (f - 0.1))
			x[EN.h + 1] -= 2.5 * math.cos(2 * TAU * (f - 0.1))
			x[EN.k + 2] += 9 * onda(f, 0.4)
			x[EN.k + 4] += 12 * onda(f, 0.55)
		end,
	})

	-- Galope: caen las dos de atrás, el lomo se estira como resorte, caen las dos de adelante y se recoge en el aire.
	local rapida = como.vel / c.s
	local lanzado: Pose = unirPose(G, { c = { 0, -0.1, 0, 0, 0, 0 }, p = { 0, 0, 0 }, n = { -30, 0, 0 }, h = { 26, 0, 0 }, q = { 16, 52 }, k = { 44, 0, 10, 0 } })
	local function galopa(fase: number, delante: boolean): Paso
		return {
			fase = fase, apoyo = 0.27, alza = if delante then 0.62 else 0.55, centro = if delante then 0.06 else -0.1, dobla = if delante then 78 else 46, empuja = if delante then 30 else 44,
		}
	end
	local corre = marcha(c, taller, lanzado, {
		largo = 0.44 * peso ^ 0.5, vel = rapida,
		pasos = { TI = galopa(0, false), TD = galopa(0.09, false), DI = galopa(0.45, true), DD = galopa(0.57, true) },
		cuerpo = function(f: number, x: Num)
			local estira = onda(f, 0.42) -- 1 estirado, -1 recogido
			local cabecea = 8 * onda(f, 0.36)
			x[2] += 0.12 * onda(f, 0.93) + 0.04 * math.cos(2 * TAU * (f - 0.42))
			x[3] -= 0.1 * estira
			x[4] += cabecea - 9 * estira
			x[6] += 2 * onda(f, 0.3)
			x[EN.p + 1] += 17 * estira
			x[EN.n + 1] -= 0.75 * (cabecea + 8 * estira) - 5 * onda(f, 0.55)
			x[EN.h + 1] -= 0.2 * cabecea
			x[EN.q + 1] += 5 * onda(f, 0.4)
			x[EN.k + 1] += 14 * onda(f, 0.75)
			x[EN.k + 3] += 18 * onda(f, 0.95)
		end,
	})

	-- Mordida con salto: se encoge, salta con el hocico abierto y lo cierra justo al llegar; ya con la presa, sacude la cabeza.
	local salto = accion(1.2, 0.42, 0.54, {
		{ t = 0 },
		{ t = 0.16, e = "s", c = { 0, -0.42, 0.22, 3, 0, 0 }, p = { -10, 0, 0 }, n = { 4, 0, 0 }, h = { -4, 0, 0 }, q = { 14, 40 }, k = { 0, 0, -10, 0 } },
		{ t = 0.34, e = "s", c = { 0, -0.62, 0.36, 6, 0, 0 }, p = { -14, 0, 0 }, n = { 12, 0, 0 }, h = { -6, 0, 0 }, q = { 24, 58 }, k = { 14, 0, 0, 0 } },
		{ t = 0.42, e = "s", c = { 0, -0.66, 0.4, 7, 0, 0 }, q = { 30, 60 } },
		{
			t = 0.49, e = "a", c = { 0, 0.3, -0.5, 18, 0, 0 }, p = { 8, 0, 0 }, n = { -16, 0, 0 }, h = { 14, 0, 0 }, q = { 52, 62 }, k = { 34, 0, 20, 0 },
			DD = { 0.05, -0.85, 0.95, -50 }, DI = { 0.05, -0.7, 0.8, -46 }, TD = { 0, 0.42, 0.04, -48 }, TI = { 0, 0.3, 0.02, -44 },
		},
		{
			t = 0.54, c = { 0, 0.22, -1.05, 4, 0, 0 }, p = { -4, 0, 0 }, n = { -30, 0, 0 }, h = { 16, 0, 0 }, q = { 2, 62 }, k = { 40, 0, 16, 0 },
			DD = { 0.12, -1.45, 0.5, -20 }, DI = { 0.12, -1.3, 0.42, -18 }, TD = { 0, -0.1, 0.4, -60 }, TI = { 0, -0.25, 0.34, -56 },
		},
		{
			t = 0.63, e = "g", c = { 0, -0.34, -1.2, -8, 0, 0 }, p = { -8, 8, 0 }, n = { -26, 14, 0 }, h = { 14, 8, 24 }, q = { 0, 60 }, k = { 20, 0, 0, 0 },
			DD = { 0.16, -1.45, 0, 0 }, DI = { 0.16, -1.3, 0, 0 }, TD = { 0.05, -0.75, 0.06, -10 }, TI = { 0.05, -0.9, 0.02, -8 },
		},
		{ t = 0.72, e = "s", p = { -8, -10, 0 }, n = { -24, -18, 0 }, h = { 12, -10, -26 } },
		{ t = 0.8, e = "s", c = { 0, -0.24, -1.1, -4, 0, 0 }, p = { -5, 4, 0 }, n = { -18, 8, 0 }, h = { 10, 4, 12 }, q = { 10, 40 } },
		{
			t = 0.96, e = "s", c = { 0, 0.02, -0.55, 3, 0, 0 }, p = { -2, 0, 0 }, n = { -14, 0, 0 }, h = { 12, 0, 0 },
			DD = { 0, -0.6, 0.28, -24 }, DI = { 0, -0.55, 0.24, -20 }, TD = { 0, -0.35, 0.1, -10 }, TI = { 0, -0.4, 0.12, -10 },
		},
		{ t = 1.2, e = "s", base = true },
	})
	-- Dentellada de lado: retuerce el cuello hacia atrás y lo suelta como látigo.
	local dentellada = accion(1.05, 0.38, 0.5, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0.08, -0.26, 0.12, 0, -10, 0 }, p = { -6, -14, 0 }, n = { -4, -26, 0 }, h = { 4, -14, 14 }, q = { 18, 44 }, k = { 10, 20, 0, 20 }, DI = { 0.1, -0.3, 0.12, -20 } },
		{ t = 0.38, e = "s", c = { 0.12, -0.32, 0.2, 1, -14, 0 }, p = { -8, -20, 0 }, n = { 0, -36, 0 }, h = { 2, -20, 22 }, q = { 38, 60 }, DI = { 0.12, -0.55, 0, 0 } },
		{ t = 0.45, e = "a", c = { 0.04, -0.26, -0.3, 0, -2, 0 }, p = { -8, -4, 0 }, n = { -18, -8, 0 }, h = { 12, -4, 6 }, q = { 54, 60 }, DD = { 0, -0.4, 0.3, -30 } },
		{ t = 0.5, c = { -0.06, -0.3, -0.62, -4, 8, 0 }, p = { -10, 14, 0 }, n = { -26, 26, 0 }, h = { 12, 16, -18 }, q = { 0, 62 }, k = { 16, -26, 4, -24 }, DD = { 0.06, -0.8, 0, 0 } },
		{ t = 0.62, e = "g", c = { -0.1, -0.34, -0.68, -5, 12, 0 }, p = { -10, 20, 0 }, n = { -24, 38, 0 }, h = { 10, 20, -24 } },
		{ t = 0.76, e = "s", c = { -0.04, -0.24, -0.4, -2, 4, 0 }, p = { -6, 6, 0 }, n = { -18, 12, 0 }, h = { 12, 6, -6 }, q = { 8, 40 }, DI = { 0, -0.3, 0.16, -16 }, TD = { 0, -0.2, 0.1, -10 } },
		{ t = 0.88, e = "s", c = { 0, -0.16, -0.16, -1, 0, 0 }, p = { -4, 0, 0 }, n = { -16, 0, 0 }, h = { 13, 0, 0 }, DI = { 0, -0.1, 0, 0 }, DD = { 0, -0.35, 0.18, -16 }, TD = { 0, 0, 0, 0 } },
		{ t = 1.05, e = "s", base = true },
	})
	-- Zarpazo: se alza sobre las patas de atrás y baja la garra derecha cruzada.
	local zarpazo = accion(1.15, 0.4, 0.52, {
		{ t = 0 },
		{ t = 0.16, e = "s", c = { 0, -0.34, 0.16, 6, 0, 0 }, p = { -4, -6, 0 }, n = { -4, 6, 0 }, h = { 2, 0, 0 }, q = { 16, 44 }, k = { 0, 0, -8, 0 } },
		{
			t = 0.34, e = "s", c = { 0, -0.1, 0.1, 26, -8, 0 }, p = { 10, -10, 0 }, n = { -22, 10, 0 }, h = { -4, 6, 0 }, q = { 30, 58 }, k = { -6, 0, -14, 0 },
			DD = { 0.55, -0.75, 2.1, -70 }, DI = { 0.1, -0.35, 0.95, -60 }, TD = { 0.1, 0.1, 0, 0 }, TI = { 0.12, -0.15, 0, 0 },
		},
		{ t = 0.4, e = "s", c = { 0, -0.08, 0.12, 28, -10, 0 }, DD = { 0.62, -0.7, 2.2, -74 } },
		{
			t = 0.52, e = "a", c = { 0, -0.22, -0.4, 4, 8, 0 }, p = { -8, 10, 0 }, n = { -14, -8, 0 }, h = { 10, -6, 0 }, q = { 40, 60 }, k = { 26, 10, 10, 0 },
			DD = { -0.5, -1.65, 0.55, 10 }, DI = { 0.1, -0.55, 0.1, -10 },
		},
		{ t = 0.62, e = "g", c = { 0, -0.36, -0.5, -7, 14, 0 }, p = { -10, 16, 0 }, n = { -14, -12, 0 }, h = { 12, -8, 0 }, q = { 22, 56 }, DD = { -0.6, -1.0, 0, 0 }, DI = { 0.1, -0.5, 0, 0 }, TD = { 0.1, -0.3, 0.05, -14 } },
		{ t = 0.84, e = "s", c = { 0, -0.24, -0.28, -3, 4, 0 }, p = { -5, 4, 0 }, n = { -16, -2, 0 }, h = { 13, 0, 0 }, q = { 10, 30 }, DD = { -0.1, -0.5, 0.22, -20 }, TD = { 0.05, -0.2, 0, 0 } },
		{ t = 1.15, e = "s", base = true },
	})

	-- ¡Te vi!: gruñe agachado, enseñando los dientes, y ladra.
	local grune = accion(0.95, 0.34, 0.46, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.34, 0.14, 2, 0, 0 }, p = { -10, 0, 0 }, n = { -18, 0, 0 }, h = { 18, 0, 0 }, q = { 20, 60 }, k = { 24, 0, 10, 0 }, DD = { 0.12, -0.1, 0, 0 }, DI = { 0.12, -0.1, 0, 0 } },
		{ t = 0.34, e = "s", c = { 0, -0.4, 0.18, 3, 0, 0 }, n = { -14, 0, 0 }, h = { 14, 0, 0 }, q = { 14, 62 } },
		{ t = 0.46, e = "a", c = { 0, -0.2, -0.14, -2, 0, 0 }, p = { -4, 0, 0 }, n = { -12, 0, 0 }, h = { 18, 0, 0 }, q = { 46, 50 } },
		{ t = 0.54, e = "g", c = { 0, -0.3, 0, 0, 0, 0 }, q = { 12, 56 } },
		{ t = 0.62, e = "a", c = { 0, -0.2, -0.12, -2, 0, 0 }, n = { -10, 6, 0 }, h = { 18, 4, 6 }, q = { 42, 50 } },
		{ t = 0.95, e = "s", base = true },
	})
	-- El aullido: se planta, lleva el hocico al cielo y lo sostiene temblando. El del Alfa avisa de un golpe: cae a los 0.8 de este movimiento.
	local aullido = accion(1.7, 0.6, 0.8, {
		{ t = 0 },
		{ t = 0.22, e = "s", c = { 0, -0.3, 0.1, 0, 0, 0 }, p = { -10, 0, 0 }, n = { -34, 0, 0 }, h = { 8, 0, 0 }, q = { 4, 40 }, k = { -4, 0, -10, 0 } },
		{ t = 0.6, e = "s", c = { 0, -0.12, 0.16, 8, 0, 0 }, p = { 8, 0, 0 }, n = { 26, 0, 0 }, h = { 34, 0, 0 }, q = { 14, 62 }, k = { 2, 0, -4, 0 }, DD = { 0.08, -0.12, 0, 0 }, DI = { 0.08, -0.12, 0, 0 } },
		{ t = 0.8, e = "s", c = { 0, -0.06, 0.18, 10, 0, 0 }, p = { 10, 0, 0 }, n = { 32, 0, 0 }, h = { 40, 0, 0 }, q = { 34, 64 } },
		{ t = 0.92, e = "s", h = { 38, 0, 3 }, q = { 30, 64 } },
		{ t = 1.04, e = "s", h = { 41, 0, -3 }, q = { 35, 64 } },
		{ t = 1.16, e = "s", h = { 38, 0, 3 }, q = { 29, 64 } },
		{ t = 1.28, e = "s", h = { 40, 0, 0 }, q = { 24, 60 } },
		{ t = 1.7, e = "s", base = true },
	})
	-- Antes de embestir: agacha los hombros y escarba la nieve con la pata, dos veces. Lo demás es galopar.
	local escarba = accion(1.15, 0.8, 0.95, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0, -0.36, 0.2, 2, 0, 0 }, p = { -14, 0, 0 }, n = { -30, 0, 0 }, h = { 22, 0, 0 }, q = { 18, 60 }, k = { 30, 0, 14, 0 }, DD = { 0, -0.5, 0.35, -40 } },
		{ t = 0.32, e = "a", c = { 0, -0.42, 0.26, 2, 0, 0 }, DD = { 0, 0.35, 0, -20 } },
		{ t = 0.46, e = "s", DD = { 0, -0.5, 0.38, -40 } },
		{ t = 0.6, e = "a", c = { 0, -0.46, 0.32, 3, 0, 0 }, DD = { 0, 0.35, 0, -20 } },
		{ t = 0.8, e = "s", c = { 0, -0.56, 0.46, 5, 0, 0 }, p = { -16, 0, 0 }, n = { -26, 0, 0 }, h = { 20, 0, 0 }, q = { 30, 62 }, DD = { 0, 0.05, 0, 0 } },
		{ t = 0.95, e = "a", c = { 0, 0, -0.4, 8, 0, 0 }, p = { 4, 0, 0 }, n = { -32, 0, 0 }, h = { 26, 0, 0 }, DD = { 0, -0.8, 0.5, -40 }, DI = { 0, -0.6, 0.4, -36 }, TD = { 0, 0.4, 0, -40 }, TI = { 0, 0.3, 0, -36 } },
		{ t = 1.15, e = "s", base = true },
	})

	-- Por los aires patalea buscando el piso; al caer se hunde sobre las cuatro patas y se sacude.
	local volando: { Pose } = {
		{ t = 0 },
		{
			t = 0.14, e = "g", c = { 0, 0.1, 0, 20, 10, 16 }, p = { 14, -10, 0 }, n = { 10, 12, 0 }, h = { 10, 0, 10 }, q = { 34, 60 }, k = { 40, 20, 20, 10 },
			DD = { 0.3, -0.5, 0.45, -50 }, DI = { 0.25, 0.1, 0.35, -40 }, TD = { 0.2, 0.3, 0.2, -50 }, TI = { 0.2, 0, 0.35, -40 },
		},
		{
			t = 0.4, e = "s", c = { 0, 0, 0, 2, -6, -12 }, p = { -10, 6, 0 }, n = { -14, -10, 0 }, h = { 14, 0, -8 }, q = { 20, 60 }, k = { 20, -24, 10, -10 },
			DD = { 0.2, 0.2, 0.3, -40 }, DI = { 0.3, -0.5, 0.4, -50 }, TD = { 0.2, 0, 0.35, -40 }, TI = { 0.2, 0.35, 0.2, -50 },
		},
		{
			t = 0.64, e = "s", c = { 0, 0, 0, -6, 0, 0 }, p = { -4, 0, 0 }, n = { -20, 0, 0 }, h = { 20, 0, 0 }, k = { 34, 0, 10, 0 },
			DD = { 0.15, -0.25, 0.06, -10 }, DI = { 0.15, -0.2, 0.06, -10 }, TD = { 0.1, -0.1, 0.12, -20 }, TI = { 0.1, -0.05, 0.12, -20 },
		},
		{ t = 0.72, e = "s" },
	}
	local cae = accion(0.72, nil, nil, volando)
	local aterriza = accion(0.7, nil, 0.05, {
		unirPose(volando[4], { t = 0, c = { 0, -0.3, 0, -8, 0, 0 } }),
		{
			t = 0.1, e = "g", c = { 0, -0.78, 0, -6, 0, 0 }, p = { -8, 0, 0 }, n = { -34, 0, 0 }, h = { 22, 0, 0 }, q = { 8, 60 }, k = { 0, 0, -10, 0 },
			DD = { 0.3, -0.3, 0, 0 }, DI = { 0.3, -0.25, 0, 0 }, TD = { 0.24, -0.1, 0, 0 }, TI = { 0.24, -0.05, 0, 0 },
		},
		{ t = 0.3, e = "s", c = { 0, -0.36, 0, -2, 0, 5 }, p = { -5, 0, 6 }, n = { -18, 0, 0 }, h = { 14, 0, 22 }, q = { 10, 30 } },
		{ t = 0.4, e = "s", c = { 0, -0.28, 0, -2, 0, -5 }, p = { -4, 0, -6 }, h = { 14, 0, -22 } },
		{ t = 0.7, e = "s", base = true },
	})
	return {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { salto, dentellada, zarpazo }, alerta = { grune }, aullido = { aullido }, carga = { escarba } },
		cae = cae, aterriza = aterriza, fiera = true,
	}
end

return Fieras
