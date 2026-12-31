--!strict
-- Cómo se mueven las crías de los jefes (tus mascotas). Son cuerpos de pocas piezas, cabezones y de patas cortas, con cuatro maneras de andar:
-- a pie, volando, nadando en el aire o flotando. Todo está hecho a mano: rebotan, se ladean, baten las alas y la cola las sigue.
-- Sus partes, con el nombre de su pieza: UpperTorso (el cuerpo), Head, RightUpperArm y LeftUpperArm (brazos de una pieza), RightFoot y LeftFoot,
-- AlaD y AlaI, Quijada, Cola1…Cola4 y Ojos (al meterse en la cara dejan ver el párpado, que está pintado debajo: así parpadea y duerme).
-- Cada quien trae las que quiera: lo que un cuerpo no tiene, no se mueve.
local Huesos = require(script.Parent:WaitForChild("Huesos"))
local Titere = require(script.Parent:WaitForChild("Titere"))
local grados = Huesos.grados

type Clip = Titere.Clip
type Num = { number }
type Giros = { [string]: CFrame }
export type Modo = "camina" | "vuela" | "nada" | "flota"
export type Papel = { andar: Titere.Andar, ataca: Clip, feliz: Clip, curiosea: { Clip }, duerme: Clip }
-- Una postura. Las distancias son para un cuerpo de 5 de alto; en grados, cabeceo + levanta el frente. -z es al frente.
type Pose = {
	t: number, e: string?, base: boolean?, -- cuándo, cómo se llega y si regresa a estar de pie. Lo que no se dice se queda como en la anterior
	c: Num?, -- cuerpo: {x, y, z, cabeceo, giro, ladeo}
	h: Num?, -- cabeza: {cabeceo, giro, ladeo}
	d: Num?, i: Num?, -- brazos: {al frente, abiertos, torcidos}
	D: Num?, I: Num?, -- pies: {alto, z, punta}
	a: Num?, -- alas: {arriba, atrás}
	q: Num?, -- {cuánto abre el hocico}
	k: Num?, -- cola: {levantada, hacia su derecha}, repartida en sus tramos
	o: Num?, -- {ojos cerrados: 0 o 1}
}

local Crias = {}
local TAU = math.pi * 2
local sen, cose = math.sin, math.cos

-- De los números de una postura a cómo gira cada articulación.
local function giros(p: { [string]: Num }): Giros
	local r: Giros = {}
	local c, h, k, a, q = p.c, p.h, p.k, p.a, p.q
	r.Waist = CFrame.new(c[1], c[2], c[3]) * grados(c[4], c[5], c[6])
	r.Neck = grados(h[1], h[2], h[3])
	r.RightShoulder = grados(p.d[1], p.d[3], p.d[2])
	r.LeftShoulder = grados(p.i[1], -p.i[3], -p.i[2])
	r.RightAnkle = CFrame.new(0, p.D[1], p.D[2]) * grados(p.D[3], 0, 0)
	r.LeftAnkle = CFrame.new(0, p.I[1], p.I[2]) * grados(p.I[3], 0, 0)
	r.AlaD = grados(0, -a[2], a[1])
	r.AlaI = grados(0, a[2], -a[1])
	r.Quijada = grados(-q[1], 0, 0)
	r.Ojos = CFrame.new(0, 0, 0.42 * p.o[1])
	for n = 1, 4 do
		r["Cola" .. n] = grados(-k[1] * (0.7 + 0.1 * n), k[2] * (0.7 + 0.1 * n), 0)
	end
	return r
end
local function deReposo(): { [string]: Num }
	return { c = { 0, 0, 0, 0, 0, 0 }, h = { 0, 0, 0 }, d = { 0, 6, 0 }, i = { 0, 6, 0 }, D = { 0, 0, 0 }, I = { 0, 0, 0 }, a = { 0, 0 }, q = { 0 }, k = { 0, 0 }, o = { 0 } }
end

-- Un movimiento que se repite: `f(p, u)` acomoda la postura en el momento u (de 0 a 1). Con `vel`, avanza con lo que camina.
local function bucle(largo: number, n: number, f: (p: { [string]: Num }, u: number) -> (), vel: number?, ola: ((r: Giros, u: number) -> ())?): Clip
	local cuadros: { Titere.Cuadro } = {}
	for j = 0, n do
		local p = deReposo()
		f(p, j / n)
		local r = giros(p)
		if ola then
			ola(r, j / n)
		end
		table.insert(cuadros, { t = j / n * largo, a = r })
	end
	return { largo = largo, bucle = true, vel = vel, cuadros = cuadros }
end
local function parpadea(p: { [string]: Num }, u: number, cuando: number, dura: number)
	p.o = { if math.abs(u - cuando) < dura then 1 else 0 }
end
-- Una acción de principio a fin, cuadro por cuadro. `golpe`: cuándo pega; hasta `carga` toma vuelo.
local function accion(largo: number, carga: number?, golpe: number?, claves: { Pose }): Clip
	local cuadros: { Titere.Cuadro } = {}
	local p = deReposo()
	for _, q in claves do
		if q.base then
			p = deReposo()
		end
		for campo in p do
			local v: Num? = (q :: any)[campo]
			if v then
				p[campo] = v
			end
		end
		table.insert(cuadros, { t = q.t, e = q.e, a = giros(p) })
	end
	return { largo = largo, bucle = false, carga = carga, golpe = golpe, cuadros = cuadros }
end

-- ===== A pie: pasitos de pato; con prisa, brincos con los dos pies =====
local function aPie(): Titere.Andar
	local quieto = bucle(3.2, 24, function(p, u)
		local s, r = sen(TAU * u), sen(2 * TAU * u)
		p.c = { 0.05 * s, 0.1 + 0.1 * r, 0, 1.5 * r, 4 * s, 1.6 * s }
		p.h = { 3 * sen(2 * TAU * u - 0.7), 5 * sen(TAU * u - 0.5), 4 * s }
		p.d, p.i = { 4 * r, 9 + 4 * r, 0 }, { -4 * r, 9 + 4 * r, 0 }
		p.a = { 6 + 6 * r, 4 }
		p.k = { 6 + 5 * r, 16 * sen(2 * TAU * u) }
		parpadea(p, u, 0.625, 0.03)
	end)
	local camina = bucle(0.5, 16, function(p, u)
		local s, k = sen(TAU * u), cose(TAU * u)
		local function pie(v: number): Num -- la mitad del tiempo empuja el piso hacia atrás; la otra, regresa por el aire
			local w = TAU * v
			local alza = math.max(0, -sen(w))
			return { 0.95 * alza, -0.9 * cose(w), -26 * alza * cose(w) }
		end
		p.D, p.I = pie(u), pie(u + 0.5)
		p.c = { -0.16 * s, 0.12 + 0.3 * math.abs(s), 0, -5, -7 * k, 8 * s }
		p.h = { 2 * cose(2 * TAU * u), 5 * k, -5 * s }
		p.d, p.i = { -36 * k, 16, 0 }, { 36 * k, 16, 0 }
		p.a = { 12 + 14 * cose(2 * TAU * u), 6 }
		p.k = { 10, 18 * k }
	end, 7.2)
	local corre = bucle(0.42, 16, function(p, u)
		local v = math.clamp((u - 0.14) / 0.72, 0, 1) -- 0.14 a 0.86: en el aire
		local vuelo = 4 * v * (1 - v)
		local hunde = if u < 0.14 then cose(u / 0.14 * math.pi / 2) elseif u > 0.86 then sen((u - 0.86) / 0.14 * math.pi / 2) else 0
		local sube = 1.7 * vuelo - 0.35 * hunde
		p.c = { 0, sube, 0, -9 + 13 * cose(TAU * (u - 0.2)), 0, 5 * sen(TAU * u) }
		p.h = { 6 - 9 * cose(TAU * (u - 0.32)), 0, -3 * sen(TAU * u) }
		local pie = { 1.55 * vuelo, 0.75 * sen(math.pi * v), -34 * sen(math.pi * v) }
		p.D, p.I = pie, { pie[1] * 0.92, pie[2] - 0.25 * vuelo, pie[3] }
		p.d = { -18 - 26 * cose(TAU * u), 34 + 26 * sen(TAU * (u - 0.1)), 0 }
		p.i = { -18 - 26 * cose(TAU * u), 34 + 26 * sen(TAU * (u - 0.1)), 0 }
		p.a = { 26 + 40 * sen(2 * TAU * u), 10 }
		p.k = { 16 - 22 * cose(TAU * (u - 0.25)), 0 }
	end, 26)
	return { quieto = quieto, camina = camina, corre = corre }
end

-- ===== Volando: cada aletazo lo sube un poco y se deja caer =====
local function porElAire(): Titere.Andar
	local function vuela(p: { [string]: Num }, w: number, abre: number)
		p.a = { 16 + abre * sen(w), 9 * cose(w) }
		p.d, p.i = { 28 + 6 * sen(w - 1), 12, 0 }, { 28 + 6 * sen(w - 1.4), 12, 0 }
		p.D, p.I = { 0, 0, -26 + 7 * sen(w - 1) }, { 0, 0, -20 + 7 * sen(w - 1.6) } -- las patitas cuelgan
	end
	local quieto = bucle(2, 40, function(p, u)
		local w = 5 * TAU * u
		vuela(p, w, 36)
		p.c = { 0.12 * sen(TAU * u), 0.3 * sen(TAU * u) - 0.24 * sen(w + 0.7), 0, 5 + 2 * sen(w), 4 * sen(TAU * u), 3 * sen(TAU * u + 1) }
		p.h = { 2 * sen(w - 0.6), 6 * sen(TAU * u - 0.4), 5 * sen(TAU * u) }
		p.k = { -14 + 6 * sen(w - 1.2), 15 * sen(TAU * u) }
		parpadea(p, u, 0.6, 0.04)
	end)
	local camina = bucle(0.4, 12, function(p, u)
		local w = TAU * u
		vuela(p, w, 46)
		p.c = { 0, -0.34 * sen(w + 0.7), 0, -15 + 3 * sen(w), 0, 0 }
		p.h = { 11 - 3 * sen(w), 0, 0 }
		p.D, p.I = { 0, 0, -48 + 6 * sen(w) }, { 0, 0, -42 + 6 * sen(w - 0.6) }
		p.k = { 4 + 8 * sen(w - 1.2), 0 }
	end, 30)
	return { quieto = quieto, camina = camina, corre = nil }
end

-- ===== Nadando: una ola que nace en la cabeza y se va por la cola =====
local function porElAgua(): Titere.Andar
	local function ola(fuerza: number, vueltas: number): (r: Giros, u: number) -> ()
		return function(r, u)
			for n = 1, 4 do
				r["Cola" .. n] = grados(5 * sen(vueltas * TAU * u - 0.8 * n - 1), fuerza * (0.75 + 0.2 * n) * sen(vueltas * TAU * u - 0.95 * n), 0)
			end
		end
	end
	local quieto = bucle(2.6, 26, function(p, u)
		local w = TAU * u
		p.c = { 0.15 * cose(w), 0.34 * sen(2 * w), 0, 4 * cose(2 * w), 9 * sen(w), 5 * sen(w - 0.6) }
		p.h = { 3 * sen(2 * w - 0.5), -7 * sen(w - 0.3), 4 * sen(w) }
		p.a = { 8 + 16 * sen(3 * w), 10 + 8 * cose(3 * w) }
		p.q = { 4 + 4 * sen(2 * w) }
		parpadea(p, u, 0.577, 0.03)
	end, nil, ola(17, 1))
	local camina = bucle(0.5, 14, function(p, u)
		local w = TAU * u
		p.c = { 0, 0.16 * sen(2 * w), 0, -5, 11 * sen(w), 8 * sen(w - 0.6) }
		p.h = { 4, -10 * sen(w - 0.2), -4 * sen(w) }
		p.a = { 6 + 12 * sen(2 * w), 36 }
		p.q = { 3 }
	end, 25, ola(23, 1))
	return { quieto = quieto, camina = camina, corre = nil }
end

-- ===== Flotando: no pesa; las manos van sueltas =====
local function sinPeso(): Titere.Andar
	local quieto = bucle(3.6, 24, function(p, u)
		local s, k = sen(TAU * u), cose(TAU * u)
		p.c = { 0.1 * k, 0.42 * s, 0, 2.5 * k, 6 * sen(TAU * u - 0.8), 3 * k }
		p.h = { 3 * sen(2 * TAU * u), 5 * sen(TAU * u - 1.4), 3 * s }
		p.d, p.i = { 6 * k, 8 + 7 * sen(TAU * u - 1), 6 * s }, { -6 * k, 8 + 7 * sen(TAU * u - 1.6), 6 * k }
		p.a = { 8 + 12 * sen(3 * TAU * u), 6 }
		p.k = { 6 * s, 8 * k }
		parpadea(p, u, 0.625, 0.03)
	end)
	local camina = bucle(0.9, 14, function(p, u)
		local w = TAU * u
		p.c = { 0.12 * sen(w), 0.24 * sen(2 * w), 0, -17 + 2 * sen(2 * w), 0, 4 * sen(w) }
		p.h = { 12, 0, -4 * sen(w) }
		p.d, p.i = { -28 + 5 * sen(2 * w), 14, 0 }, { -28 + 5 * sen(2 * w - 1), 14, 0 }
		p.a = { 6 + 18 * sen(3 * w), 22 }
		p.k = { 10, 6 * sen(w) }
	end, 24)
	return { quieto = quieto, camina = camina, corre = nil }
end

-- ===== Golpes. El cuerpo entero va y viene aparte (Mascotas): aquí sólo lo que hace con él =====
local ATAQUES: { [string]: () -> Clip } = {
	-- cabezazo: se encoge, se lanza con todo y rebota
	embiste = function()
		return accion(0.95, 0.3, 0.42, {
			{ t = 0 },
			{ t = 0.16, e = "s", c = { 0, -0.45, 0.35, 12, 0, 0 }, h = { 6, 0, 0 }, d = { -40, 20, 0 }, i = { -40, 20, 0 }, a = { 50, 30 }, k = { 20, 0 } },
			{ t = 0.3, e = "s", c = { 0, -0.6, 0.6, 16, 0, 0 }, h = { 10, 0, 0 }, d = { -62, 26, 0 }, i = { -62, 26, 0 }, a = { 64, 40 } },
			{ t = 0.42, e = "a", c = { 0, 0.55, -0.9, -30, 0, 0 }, h = { -6, 0, 0 }, d = { 118, 22, 0 }, i = { 118, 22, 0 }, D = { 0.5, 0.6, -40 }, I = { 0.3, 0.5, -34 }, a = { -20, 0 }, k = { -10, 0 } },
			{ t = 0.52, e = "g", c = { 0, 0.3, -0.5, -20, 0, 6 }, h = { 4, 0, 0 }, d = { 96, 30, 0 }, i = { 96, 30, 0 } },
			{ t = 0.68, e = "s", c = { 0, -0.3, 0.1, 5, 0, -4 }, h = { 0, 0, 0 }, d = { 10, 26, 0 }, i = { 10, 26, 0 }, D = { 0, 0, 0 }, I = { 0, 0, 0 }, a = { 20, 0 }, k = { 0, 0 } },
			{ t = 0.95, e = "s", base = true },
		})
	end,
	-- pisotón: brinca y cae con todo su peso
	pisa = function()
		return accion(1.05, 0.34, 0.48, {
			{ t = 0 },
			{ t = 0.12, e = "s", c = { 0, -0.5, 0, 4, 0, 0 }, d = { -20, 20, 0 }, i = { -20, 20, 0 } },
			{ t = 0.34, e = "g", c = { 0, 3.4, 0, 12, 0, 0 }, h = { 8, 0, 0 }, d = { 168, 16, 0 }, i = { 168, 16, 0 }, D = { 3.1, 0.3, -30 }, I = { 3.1, 0.3, -30 }, a = { 60, 0 } },
			{ t = 0.48, e = "a", c = { 0, -0.62, 0, -12, 0, 0 }, h = { -8, 0, 0 }, d = { 34, 12, 0 }, i = { 34, 12, 0 }, D = { 0, 0, 0 }, I = { 0, 0, 0 }, a = { -26, 0 } },
			{ t = 0.6, e = "g", c = { 0, -0.7, 0, -14, 0, 0 } },
			{ t = 0.74, e = "s", c = { 0, 0.25, 0, 3, 0, 0 }, h = { 3, 0, 0 }, d = { 8, 16, 0 }, i = { 8, 16, 0 }, a = { 10, 0 } },
			{ t = 1.05, e = "s", base = true },
		})
	end,
	-- estocada: la espada viva se acuesta, con la punta por delante, y pasa de largo
	estocada = function()
		return accion(0.95, 0.3, 0.42, {
			{ t = 0 },
			{ t = 0.16, e = "s", c = { 0, 0.5, 0.5, -24, 0, 0 }, a = { 40, 10 } },
			{ t = 0.3, e = "s", c = { 0, 0.9, 0.9, -34, 0, 0 }, a = { 62, 20 } },
			{ t = 0.42, e = "a", c = { 0, 1.2, -0.8, 82, 0, 0 }, a = { -10, 64 } },
			{ t = 0.54, e = "g", c = { 0, 1.2, -1.2, 88, 0, 0 } },
			{ t = 0.72, e = "s", c = { 0, 0.7, -0.2, 34, 0, 0 }, a = { 30, 20 } },
			{ t = 0.95, e = "s", base = true },
		})
	end,
	-- soplo: toma aire con el cuello atrás y lo suelta de golpe
	sopla = function()
		return accion(1.1, 0.34, 0.46, {
			{ t = 0 },
			{ t = 0.18, e = "s", c = { 0, 0.2, 0.5, 12, 0, 0 }, h = { 16, 0, 0 }, q = { 6 }, a = { 46, 14 }, d = { -20, 20, 0 }, i = { -20, 20, 0 }, k = { 14, 0 } },
			{ t = 0.34, e = "s", c = { 0, 0.3, 0.8, 17, 0, 0 }, h = { 24, 0, 0 }, q = { 12 }, a = { 62, 24 } },
			{ t = 0.46, e = "a", c = { 0, -0.1, -0.8, -12, 0, 0 }, h = { -8, 0, 0 }, q = { 46 }, a = { -26, 0 }, d = { 40, 30, 0 }, i = { 40, 30, 0 }, k = { -18, 0 } },
			{ t = 0.58, e = "s", c = { 0, 0, -0.7, -10, 0, 3 }, h = { -5, 4, 0 }, q = { 40 } },
			{ t = 0.72, e = "s", c = { 0, 0, -0.6, -9, 0, -3 }, h = { -6, -4, 0 }, q = { 42 } },
			{ t = 0.86, e = "s", c = { 0, 0, 0, 0, 0, 0 }, h = { 0, 0, 0 }, q = { 4 }, a = { 20, 0 }, d = { 6, 10, 0 }, i = { 6, 10, 0 }, k = { 0, 0 } },
			{ t = 1.1, e = "s", base = true },
		})
	end,
	-- hechizo: se eleva con las manos en alto y las baja señalando
	hechiza = function()
		return accion(1.1, 0.36, 0.48, {
			{ t = 0 },
			{ t = 0.2, e = "s", c = { 0, 0.7, 0.2, 8, 0, 0 }, h = { 12, 0, 0 }, d = { 110, 26, 0 }, i = { 110, 26, 0 }, a = { 50, 0 } },
			{ t = 0.36, e = "s", c = { 0, 1.1, 0.3, 11, 0, 0 }, h = { 16, 0, 0 }, d = { 166, 22, 0 }, i = { 166, 22, 0 }, a = { 66, 0 } },
			{ t = 0.48, e = "a", c = { 0, 0.1, -0.5, -13, 0, 0 }, h = { -7, 0, 0 }, d = { 72, 10, 0 }, i = { 72, 10, 0 }, q = { 26 }, a = { -20, 0 } },
			{ t = 0.62, e = "g", c = { 0, 0, -0.6, -15, 0, 0 }, d = { 62, 12, 0 }, i = { 62, 12, 0 } },
			{ t = 0.84, e = "s", c = { 0, 0.2, 0, 0, 0, 0 }, h = { 0, 0, 0 }, d = { 14, 14, 0 }, i = { 14, 14, 0 }, q = { 0 }, a = { 10, 0 } },
			{ t = 1.1, e = "s", base = true },
		})
	end,
}

-- ¡Ganamos!: un brinco con vuelta entera y los brazos arriba.
local function feliz(modo: Modo): Clip
	local alto = if modo == "camina" then 3 else 1.6
	local pie = if modo == "camina" then alto - 0.3 else 0
	return accion(1.2, nil, nil, {
		{ t = 0 },
		{ t = 0.14, e = "s", c = { 0, -0.55, 0, 6, 0, 0 }, h = { 8, 0, 0 }, d = { -20, 20, 0 }, i = { -20, 20, 0 }, a = { -20, 0 } },
		{ t = 0.27, e = "g", c = { 0, alto * 0.72, 0, 4, 100, 0 }, h = { 14, 0, 0 }, d = { 150, 26, 0 }, i = { 150, 26, 0 }, D = { pie * 0.7, 0, -20 }, I = { pie * 0.7, 0, -20 }, a = { 60, 0 }, q = { 30 }, k = { 24, 0 } },
		{ t = 0.38, c = { 0, alto, 0, 2, 200, 0 }, D = { pie, 0, -26 }, I = { pie, 0, -26 }, a = { 10, 0 }, o = { 1 } },
		{ t = 0.5, c = { 0, alto * 0.7, 0, 0, 300, 0 }, D = { pie * 0.7, 0, -14 }, I = { pie * 0.7, 0, -14 }, a = { 56, 0 } },
		{ t = 0.62, e = "a", c = { 0, -0.5, 0, -4, 360, 0 }, h = { 0, 0, 0 }, d = { 40, 40, 0 }, i = { 40, 40, 0 }, D = { 0, 0, 0 }, I = { 0, 0, 0 }, a = { 0, 0 }, k = { -6, 0 } },
		{ t = 0.78, e = "s", c = { 0, 0.3, 0, 3, 360, 5 }, h = { 6, 0, 8 }, d = { 60, 50, 0 }, i = { 20, 24, 0 }, a = { 30, 0 }, q = { 14 }, o = { 1 } },
		{ t = 0.94, e = "s", c = { 0, 0, 0, 2, 360, -5 }, h = { 6, 0, -8 }, d = { 20, 24, 0 }, i = { 60, 50, 0 }, a = { 0, 0 } },
		{ t = 1.2, e = "s", c = { 0, 0, 0, 0, 360, 0 }, h = { 0, 0, 0 }, d = { 0, 6, 0 }, i = { 0, 6, 0 }, q = { 0 }, k = { 0, 0 }, o = { 0 } },
	})
end
-- Cuando no pasa nada: mira para todos lados, se sacude o ladea la cabeza.
local function curiosea(): { Clip }
	return {
		accion(2.4, nil, nil, {
			{ t = 0 },
			{ t = 0.3, e = "s", c = { 0, 0, 0, 0, 14, 0 }, h = { 4, 38, 6 } },
			{ t = 0.95, e = "s", c = { 0, 0, 0, 0, 15, 0 }, h = { 6, 42, -8 } },
			{ t = 1.3, e = "s", c = { 0, 0, 0, 0, -14, 0 }, h = { 4, -38, -6 } },
			{ t = 1.95, e = "s", c = { 0, 0, 0, 0, -15, 0 }, h = { 6, -42, 8 } },
			{ t = 2.4, e = "s", base = true },
		}),
		accion(1.1, nil, nil, { -- se sacude como perro mojado
			{ t = 0 },
			{ t = 0.14, e = "s", c = { 0, -0.2, 0, -4, 10, 9 }, h = { -4, 14, 12 }, d = { 0, 24, 0 }, i = { 0, 24, 0 }, a = { 24, 0 }, k = { 6, 20 } },
			{ t = 0.26, e = "s", c = { 0, -0.2, 0, -4, -10, -9 }, h = { -4, -14, -12 }, a = { 4, 0 }, k = { 6, -20 } },
			{ t = 0.38, e = "s", c = { 0, -0.2, 0, -4, 10, 9 }, h = { -4, 14, 12 }, a = { 24, 0 }, k = { 6, 20 } },
			{ t = 0.5, e = "s", c = { 0, -0.15, 0, -3, -8, -7 }, h = { -3, -12, -10 }, a = { 4, 0 }, k = { 6, -20 } },
			{ t = 0.64, e = "s", c = { 0, 0, 0, 0, 5, 4 }, h = { 0, 6, 6 }, a = { 12, 0 }, k = { 4, 8 } },
			{ t = 1.1, e = "s", base = true },
		}),
		accion(1.9, nil, nil, { -- «¿eh?»
			{ t = 0 },
			{ t = 0.24, e = "g", c = { 0, 0, 0, 3, 0, 5 }, h = { 5, 0, 20 }, d = { 10, 10, 0 }, i = { 10, 10, 0 } },
			{ t = 0.9, e = "s", h = { 6, 0, 22 } },
			{ t = 1.14, e = "g", c = { 0, 0, 0, 3, 0, -5 }, h = { 5, 0, -20 } },
			{ t = 1.55, e = "s", h = { 6, 0, -22 } },
			{ t = 1.9, e = "s", base = true },
		}),
	}
end
-- Se duerme si llevas rato sin moverte: se sienta, agacha la cabeza y respira despacio.
local function duerme(modo: Modo): Clip
	local baja = if modo == "camina" then -0.75 else -0.5
	return bucle(3.4, 20, function(p, u)
		local r = sen(TAU * u)
		p.c = { 0, baja + 0.14 * r, 0, -7 + 2 * r, 0, 3 }
		p.h = { -17 + 4 * r, 0, 10 }
		p.d, p.i = { 14, 4, 0 }, { 14, 4, 0 }
		p.D, p.I = { 0, -0.5, 0 }, { 0, -0.5, 0 }
		p.a = { -14 + 3 * r, 26 }
		p.k = { -8, 40 }
		p.q = { 2 + 3 * math.max(0, r) }
		p.o = { 1 }
	end)
end

local MODOS: { [string]: () -> Titere.Andar } = { camina = aPie, vuela = porElAire, nada = porElAgua, flota = sinPeso }
local hechos: { [string]: Papel } = {}
-- Todo lo que sabe hacer una cría, según cómo anda y cómo pega (`embiste`, `pisa`, `estocada`, `sopla` o `hechiza`).
function Crias.papel(modo: Modo, ataque: string): Papel
	local clave = modo .. ataque
	local ya = hechos[clave]
	if ya then
		return ya
	end
	local p: Papel = { andar = MODOS[modo](), ataca = ATAQUES[ataque](), feliz = feliz(modo), curiosea = curiosea(), duerme = duerme(modo) }
	hechos[clave] = p
	return p
end

-- Un cuerpo listo para moverse, agrandado `crece` veces (crecen con su nivel).
function Crias.armar(kit: Model, alto: number, crece: number, andar: Titere.Andar): (Model, Titere.Titere, { BasePart })
	local m = kit:Clone()
	local juntas, piezas = Titere.leer(m)
	local partes: { BasePart } = {}
	for _, j in juntas do
		j.lugar = j.lugar.Rotation + j.lugar.Position * crece
		j.vuelta = j.vuelta.Rotation + j.vuelta.Position * crece
		if j.cuelga then
			j.cuelga.punta *= crece
		end
		if j.flota then
			j.flota.sube *= crece
		end
	end
	for _, z in piezas do
		z.p.Size *= crece
		z.base = z.base.Rotation + z.base.Position * crece
		local q = z.p.Size
		z.p.CastShadow = z.p.CastShadow and q.X * q.Y * q.Z > 1.6 -- la de lo chiquito no se nota y cuesta igual
		table.insert(partes, z.p)
	end
	return m, Titere.nuevo(juntas, piezas, alto * crece, andar), partes
end

return Crias
