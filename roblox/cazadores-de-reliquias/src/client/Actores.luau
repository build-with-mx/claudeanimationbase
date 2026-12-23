--!strict
-- El reparto: con qué se mueve cada enemigo que tiene cuerpo nuevo. El servidor anuncia («golpe», «orbes»,
-- «alerta», «suelo») y en cuántos segundos cae; aquí se escoge con qué movimiento se ve.
-- Los movimientos están hechos a mano como POSES (cadera, pecho, cabeza, manos con la dirección del arma y pies) y
-- se convierten en giros de cada articulación al crear el primer cuerpo de cada tipo, con las medidas de ese cuerpo:
-- así las manos llegan donde se pide, el arma apunta a donde se quiere y los pies pisan sin patinar.
local Titere = require(script.Parent:WaitForChild("Titere"))

type Clip = Titere.Clip
-- `gestos`: varias maneras del mismo aviso, que se van turnando. `flota`: qué tan alto va del piso.
export type Papel = { andar: Titere.Andar, gestos: { [string]: { Clip } }, cae: Clip, aterriza: Clip, flota: number? }
export type Actor = {
	t: Titere.Titere, papel: Papel, turnos: { [string]: number }, cayendo: boolean, fase: number, reloj: number,
	pega: number, hasta: number, -- entre qué momentos el arma deja estela
}

local Actores = {}

-- ===================================================================================================== las poses
-- Medidas para una cadera a 2 studs del piso (cada cuerpo se ajusta solo): +x derecha, +y arriba, -z AL FRENTE.
type Num = { number }
export type Pose = {
	t: number?, e: string?, base: boolean?, -- cuándo, cómo se llega (s suave, a acelera, g frena, c continua) y si parte de la guardia
	c: Num?, -- cadera: {x, y, z, cabeceo, giro, ladeo} movida desde su reposo
	p: Num?, -- pecho: {cabeceo, giro, ladeo}. Cabeceo - = se dobla al frente; giro + = hacia su izquierda
	h: Num?, -- cabeza respecto al frente del cuerpo: {cabeceo, giro, ladeo}
	d: Num?, i: Num?, -- mano derecha / izquierda: {x, y, z, azimut, elevación, rodar}, en el marco del pecho
	dm: Num?, im: Num?, -- lo mismo, en el marco del cuerpo (para apuntar exacto al frente)
	a: number?, -- la mano izquierda agarra el arma a esta distancia de la derecha (- = hacia el pomo)
	cd: Num?, ci: Num?, -- hacia dónde salen los codos
	D: Num?, I: Num?, -- pies derecho / izquierdo: {x, z, giro, alto, punta}
	pd: Num?, pi: Num?, -- piernas colgando (los que flotan): {cadera x, y, z, rodilla, tobillo}
	o: number?, -- vuelta de todo el cuerpo (torbellinos)
}

local NADA = CFrame.identity
local CERO = Vector3.zero
local function perp(v: Vector3): Vector3
	local c = v:Cross(Vector3.yAxis)
	if c.Magnitude < 0.1 then
		c = v:Cross(Vector3.xAxis)
	end
	return c.Unit
end
-- el giro más corto que lleva la dirección a hasta la b
local function deA(a: Vector3, b: Vector3): CFrame
	local u, v = a.Unit, b.Unit
	local c = u:Cross(v)
	local m = c.Magnitude
	if m > 1e-6 then
		return CFrame.fromAxisAngle(c / m, math.atan2(m, u:Dot(v)))
	elseif u:Dot(v) < 0 then
		return CFrame.fromAxisAngle(perp(u), math.pi)
	end
	return NADA
end
-- un marco con x en el primer eje y el segundo lo más cerca posible de y
local function marco(x: Vector3, y: Vector3): CFrame
	local a = x.Unit
	local b = y - a * y:Dot(a)
	b = if b.Magnitude > 1e-5 then b.Unit else perp(a)
	local c = a:Cross(b)
	return CFrame.new(0, 0, 0, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z)
end
local function grados(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- orientación de una mano: azimut (0 al frente, 90 a su derecha), elevación y cuánto rueda la hoja (o la palma)
local function apunta(az: number, el: number, rodar: number): CFrame
	local a, e = math.rad(az), math.rad(el)
	local d = Vector3.new(math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e))
	local n = CFrame.fromAxisAngle(d, math.rad(rodar)) * Vector3.new(math.cos(a), 0, math.sin(a))
	return marco(d, n)
end

-- ---------- las medidas del cuerpo
type Arma = { eje: Vector3, plano: Vector3, agarre: Vector3 }
type Cuerpo = { piv: { [string]: Vector3 }, arma: Arma?, punta: number, talon: number, s: number }
local function medir(juntas: { Titere.Junta }, piezas: { Titere.Pieza }): Cuerpo?
	local piv: { [string]: Vector3 } = {}
	for _, j in juntas do
		piv[j.nombre] = j.lugar.Position
	end
	local cadera = piv.LeftHip
	if not (cadera and piv.RightWrist and piv.LeftWrist and piv.RightAnkle and piv.LeftAnkle and piv.Neck and piv.Root and piv.Waist) then
		return nil
	end
	local s = cadera.Y / 2
	for _, j in juntas do
		piv[j.nombre] = j.lugar.Position / s
	end
	local c: Cuerpo = { piv = piv, arma = nil, punta = -0.6, talon = 0.3, s = s }
	for _, z in piezas do
		if z.p.Name == "Arma" then
			-- el eje largo de la caja del arma es la hoja; el delgado, el plano de la hoja
			local tam = z.p.Size
			local lados = { tam.X, tam.Y, tam.Z }
			local ejes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
			local largo, delgado = 1, 1
			for i = 2, 3 do
				if lados[i] > lados[largo] then
					largo = i
				end
				if lados[i] < lados[delgado] then
					delgado = i
				end
			end
			local centro = z.base.Position / s
			local mano = piv.RightWrist + Vector3.new(0, -0.3, 0)
			local eje = z.base:VectorToWorldSpace(ejes[largo])
			if (centro - mano):Dot(eje) < 0 then
				eje = -eje
			end
			c.arma = { eje = eje, plano = z.base:VectorToWorldSpace(ejes[delgado]), agarre = centro + eje * (mano - centro):Dot(eje) }
		elseif z.p.Name == "RightFoot" then
			local centro, medio = z.base.Position / s, z.p.Size.Z / s / 2
			c.punta, c.talon = centro.Z - medio - piv.RightAnkle.Z, centro.Z + medio - piv.RightAnkle.Z
		end
	end
	return c
end

-- ---------- lo que pide una pose, ya en números que se pueden mezclar
-- mano: dirección y largo desde el hombro (marco del pecho), orientación, codo y agarre a dos manos
type Mano = { dir: Vector3, largo: number, r: CFrame, codo: Vector3, a: number, agarra: number }
type Pie = { p: Vector3, g: Vector3 } -- p = (x, alto, z); g = (giro, punta). Colgando: p = cadera, g = (rodilla, tobillo)
type Intento = { cp: Vector3, cr: Vector3, pr: Vector3, hr: Vector3, md: Mano, mi: Mano, pd: Pie, pi: Pie, sueltas: boolean, o: number }

local function trio(t: Num?, i: number, por: Vector3): Vector3
	if not t then
		return por
	end
	return Vector3.new(t[i] or por.X, t[i + 1] or por.Y, t[i + 2] or por.Z)
end
local function pechoDe(c: Cuerpo, cp: Vector3, cr: Vector3, pr: Vector3): (CFrame, CFrame)
	local raiz = CFrame.new(c.piv.Root) * CFrame.new(cp) * grados(cr.X, cr.Y, cr.Z) * CFrame.new(-c.piv.Root)
	return raiz, raiz * CFrame.new(c.piv.Waist) * grados(pr.X, pr.Y, pr.Z) * CFrame.new(-c.piv.Waist)
end
local function intento(c: Cuerpo, q: Pose): Intento
	local cp, cr = trio(q.c, 1, CERO), trio(q.c, 4, CERO)
	local pr, hr = trio(q.p, 1, CERO), trio(q.h, 1, CERO)
	local _, pecho = pechoDe(c, cp, cr, pr)
	local function mano(lado: number, propia: Num?, mundo: Num?, codo: Num?): Mano
		local hombro = c.piv[if lado > 0 then "RightShoulder" else "LeftShoulder"]
		local m = mundo or propia or { lado * 1.55, 1.75, -0.05, 0, -90, if lado > 0 then 180 else 0 }
		local p = Vector3.new(m[1], m[2], m[3])
		local r = apunta(m[4] or 0, m[5] or -90, m[6] or 0)
		if mundo then
			p = pecho:Inverse() * p
			r = pecho.Rotation:Inverse() * r
		end
		local d = p - hombro
		local polo = trio(codo, 1, Vector3.new(lado * 0.55, -0.5, 0.65))
		return { dir = d.Unit, largo = d.Magnitude, r = r, codo = polo.Unit, a = q.a or 0, agarra = if lado < 0 and q.a then 1 else 0 }
	end
	local function pie(lado: number, n: Num?, colgando: Num?): Pie
		if colgando then
			return { p = trio(colgando, 1, CERO), g = Vector3.new(colgando[4] or 0, colgando[5] or 0, 0) }
		end
		local m = n or {}
		return { p = Vector3.new(m[1] or lado * 0.52, m[4] or 0, m[2] or 0), g = Vector3.new(m[3] or 0, m[5] or 0, 0) }
	end
	return {
		cp = cp, cr = cr, pr = pr, hr = hr, md = mano(1, q.d, q.dm, q.cd), mi = mano(-1, q.i, q.im, q.ci),
		pd = pie(1, q.D, q.pd), pi = pie(-1, q.I, q.pi), sueltas = q.pd ~= nil, o = q.o or 0,
	}
end

local function entre(a: Intento, b: Intento, u: number): Intento
	local function mano(x: Mano, y: Mano): Mano
		return {
			dir = NADA:Lerp(deA(x.dir, y.dir), u) * x.dir, largo = x.largo + (y.largo - x.largo) * u, r = x.r:Lerp(y.r, u),
			codo = x.codo:Lerp(y.codo, u), a = x.a + (y.a - x.a) * u, agarra = x.agarra + (y.agarra - x.agarra) * u,
		}
	end
	local function pie(x: Pie, y: Pie): Pie
		return { p = x.p:Lerp(y.p, u), g = x.g:Lerp(y.g, u) }
	end
	return {
		cp = a.cp:Lerp(b.cp, u), cr = a.cr:Lerp(b.cr, u), pr = a.pr:Lerp(b.pr, u), hr = a.hr:Lerp(b.hr, u),
		md = mano(a.md, b.md), mi = mano(a.mi, b.mi), pd = pie(a.pd, b.pd), pi = pie(a.pi, b.pi),
		sueltas = a.sueltas, o = a.o + (b.o - a.o) * u,
	}
end

-- ---------- de la pose a los giros de cada articulación
-- Dos huesos (brazo o pierna): giros del primero y del segundo para que la punta llegue a `d` (desde su origen), con el
-- codo o la rodilla hacia `polo`. `lado` +1 dobla como codo y -1 como rodilla.
local function dosHuesos(e: Vector3, w: Vector3, d: Vector3, polo: Vector3, lado: number): (CFrame, CFrame)
	local A = e.Y * w.Y + e.Z * w.Z
	local B = e.Z * w.Y - e.Y * w.Z
	local R = math.sqrt(A * A + B * B)
	local base = e:Dot(e) + w:Dot(w) + 2 * e.X * w.X
	local largo = math.clamp(d.Magnitude, math.sqrt(math.max(0, base - 2 * R)) + 0.02, math.sqrt(base + 2 * R) - 0.004)
	local ang = math.atan2(B, A) + lado * math.acos(math.clamp((largo * largo - base) / 2 / R, -1, 1))
	local segundo = CFrame.Angles(ang, 0, 0)
	local v = (e + segundo:VectorToWorldSpace(w)).Unit
	local pv = e - v * e:Dot(v)
	if pv.Magnitude < 0.05 then
		pv = Vector3.new(0, 0, lado) - v * (v.Z * lado)
	end
	local u = d.Unit
	local p1 = polo - u * polo:Dot(u)
	return marco(u, p1) * marco(v, pv):Inverse(), segundo
end

local function resolver(c: Cuerpo, x: Intento): { [string]: CFrame }
	local piv = c.piv
	local raiz, pecho = pechoDe(c, x.cp, x.cr, x.pr)
	local vuelta = grados(0, x.o, 0)
	local a: { [string]: CFrame } = {}
	a.Root = CFrame.new(x.cp) * vuelta * grados(x.cr.X, x.cr.Y, x.cr.Z)
	a.Waist = grados(x.pr.X, x.pr.Y, x.pr.Z)
	-- la cabeza mira a donde se pide aunque el pecho gire (sin pasar de lo que aguanta un cuello)
	local quiere = CFrame.Angles(0, math.rad(x.hr.Y), 0) * CFrame.Angles(math.rad(x.hr.X), 0, math.rad(x.hr.Z))
	local cuello = (vuelta * pecho.Rotation):Inverse() * quiere
	local traza = cuello.RightVector.X + cuello.UpVector.Y - cuello.LookVector.Z
	local ang = math.deg(math.acos(math.clamp((traza - 1) / 2, -1, 1)))
	if ang > 68 then
		local k = 68 / ang * (if ang > 130 then math.clamp((180 - ang) / 50, 0, 1) else 1)
		cuello = NADA:Lerp(cuello, k)
	end
	a.Neck = cuello

	local arma = c.arma
	local objD = piv.RightShoulder + x.md.dir * x.md.largo
	local rD: CFrame
	local function brazo(nombre: string, objetivo: Vector3, r: CFrame, polo: Vector3, agarre: Vector3)
		local S, E, W = piv[`{nombre}Shoulder`], piv[`{nombre}Elbow`], piv[`{nombre}Wrist`]
		local muneca = objetivo - r:VectorToWorldSpace(agarre - W)
		local hombro, codo = dosHuesos(E - S, W - E, muneca - S, polo, 1)
		local q = (hombro * codo):Inverse() * r
		-- el giro de la mano sobre el antebrazo lo hace el antebrazo, como en una persona
		local antebrazo = W - E
		local torsion = q * deA(antebrazo, q:Inverse():VectorToWorldSpace(antebrazo))
		a[`{nombre}Shoulder`] = hombro
		a[`{nombre}Elbow`] = codo * torsion
		a[`{nombre}Wrist`] = torsion:Inverse() * q
	end
	local mano = Vector3.new(0, -0.3, 0)
	if arma then
		rD = x.md.r * marco(arma.eje, arma.plano):Inverse()
		brazo("Right", objD, rD, x.md.codo, arma.agarre)
	else
		rD = x.md.r * marco(-Vector3.yAxis, -Vector3.xAxis):Inverse()
		brazo("Right", objD, rD, x.md.codo, piv.RightWrist + mano)
	end
	local objI = piv.LeftShoulder + x.mi.dir * x.mi.largo
	local rI = x.mi.r * marco(-Vector3.yAxis, Vector3.xAxis):Inverse()
	local agarreI = piv.LeftWrist + mano
	if x.mi.agarra > 0 and arma then
		-- a dos manos: la izquierda va sobre el mismo mango que la derecha
		local gemela = Vector3.new(-arma.agarre.X, arma.agarre.Y, arma.agarre.Z)
		local enElMango = objD + rD:VectorToWorldSpace(arma.eje) * x.mi.a
		objI = objI:Lerp(enElMango, x.mi.agarra)
		rI = rI:Lerp(rD, x.mi.agarra)
		agarreI = agarreI:Lerp(gemela, x.mi.agarra)
	end
	brazo("Left", objI, rI, x.mi.codo, agarreI)

	local girada = raiz.Rotation
	local function pierna(nombre: string, lado: number, f: Pie)
		if x.sueltas then
			a[`{nombre}Hip`] = grados(f.p.X, f.p.Y, f.p.Z)
			a[`{nombre}Knee`] = grados(f.g.X, 0, 0)
			a[`{nombre}Ankle`] = grados(f.g.Y, 0, 0)
			return
		end
		local H, K, A = piv[`{nombre}Hip`], piv[`{nombre}Knee`], piv[`{nombre}Ankle`]
		local G = grados(0, f.g.X, 0)
		local F = G * grados(f.g.Y, 0, 0)
		local apoyo = if f.g.Y >= 0 then c.talon else c.punta -- al inclinar el pie gira sobre el talón o la punta
		local suela = f.p + G:VectorToWorldSpace(Vector3.new(0, 0, apoyo))
		local tobillo = suela + F:VectorToWorldSpace(Vector3.new(0, A.Y, -apoyo))
		local d = girada:VectorToObjectSpace(tobillo - raiz * H)
		local polo = girada:VectorToObjectSpace(G:VectorToWorldSpace(Vector3.new(lado * 0.14, 0, -1)))
		local hip, rodilla = dosHuesos(K - H, A - K, d, polo, -1)
		a[`{nombre}Hip`] = hip
		a[`{nombre}Knee`] = rodilla
		a[`{nombre}Ankle`] = (girada * hip * rodilla):Inverse() * F
	end
	pierna("Right", 1, x.pd)
	pierna("Left", -1, x.pi)
	return a
end

-- ---------- de poses a clips
local HZ = 30
local function compilar(c: Cuerpo, largo: number, bucle: boolean, muestra: (number) -> Intento, extra: { number }): Clip
	local n = math.max(1, math.ceil(largo * HZ - 0.001))
	local tiempos = table.clone(extra)
	for k = 0, n do
		table.insert(tiempos, largo * k / n)
	end
	table.sort(tiempos)
	local cuadros: { Titere.Cuadro } = {}
	local antes = -1
	for _, t in tiempos do
		if t - antes > 0.004 then
			table.insert(cuadros, { t = t, a = resolver(c, muestra(t)) })
			antes = t
		end
	end
	return { largo = largo, bucle = bucle, cuadros = cuadros }
end

local function unirPose(a: Pose, b: Pose): Pose
	local r: any = table.clone(a)
	for k, v in b :: any do
		r[k] = v
	end
	if b.d then
		r.dm = b.dm
	end
	if b.i or b.im then
		r.a = b.a
		if b.i then
			r.im = b.im
		end
	end
	return r
end

local function curva(e: string?, u: number): number
	if e == "a" then
		return u * u
	elseif e == "A" then
		return u * u * u
	elseif e == "g" then
		return 1 - (1 - u) * (1 - u)
	elseif e == "G" then
		return 1 - (1 - u) ^ 3
	elseif e == "s" then
		return u * u * (3 - 2 * u)
	end
	return u
end

-- Poses con su momento. En los que se repiten se cierra solo (la última vuelve a ser la primera).
local function deClaves(c: Cuerpo, guardia: Pose, claves: { Pose }, bucle: boolean, largo: number): (number) -> Intento
	local lista: { { t: number, e: string?, x: Intento } } = {}
	local previa = guardia
	for _, k in claves do
		local q = unirPose(if k.base then guardia else previa, k)
		previa = q
		table.insert(lista, { t = k.t or 0, e = k.e, x = intento(c, q) })
	end
	local n = #lista
	if bucle then
		table.insert(lista, { t = largo, e = lista[1].e, x = lista[1].x })
		n += 1
	end
	return function(t: number): Intento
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
		-- curva continua que pasa por las poses (Catmull-Rom hecha a base de mezclas)
		local t1, t2 = a.t, b.t
		local antes = if i > 1 then lista[i - 1] elseif bucle then lista[n - 1] else a
		local despues = if i + 2 <= n then lista[i + 2] elseif bucle then lista[2] else b
		local t0 = if i > 1 then antes.t elseif bucle then antes.t - largo else t1 - (t2 - t1)
		local t3 = if i + 2 <= n then despues.t elseif bucle then despues.t + largo else t2 + (t2 - t1)
		local function m(p: Intento, q: Intento, x0: number, x1: number): Intento
			return entre(p, q, (t - x0) / math.max(1e-4, x1 - x0))
		end
		local a1, a2, a3 = m(antes.x, a.x, t0, t1), m(a.x, b.x, t1, t2), m(b.x, despues.x, t2, t3)
		return m(m(a1, a2, t0, t2), m(a2, a3, t1, t3), t1, t2)
	end
end

-- Un movimiento de una vez. `carga`: cuando termina de tomar vuelo; `golpe`: cuando pega (ahí pega el servidor).
local function accion(c: Cuerpo, guardia: Pose, largo: number, carga: number?, golpe: number?, claves: { Pose }): Clip
	local extra: { number } = {}
	for _, k in claves do
		table.insert(extra, k.t or 0)
	end
	local x = compilar(c, largo, false, deClaves(c, guardia, claves, false, largo), extra)
	x.carga, x.golpe = carga, golpe
	return x
end
local function bucleDe(c: Cuerpo, guardia: Pose, largo: number, claves: { Pose }): Clip
	return compilar(c, largo, true, deClaves(c, guardia, claves, true, largo), {})
end

-- Caminar y correr: cada pie pisa donde toca y va hacia atrás justo a la velocidad del cuerpo (no patina).
type Marcha = {
	largo: number, vel: number, -- segundos por ciclo y medidas por segundo
	apoyo: number, ancho: number, alza: number, centro: number?, -- cuánto del ciclo pisa, separación, alto del paso, centro del paso
	talon: number?, puntilla: number?, afuera: number?,
	bote: number, agacha: number, lado: number?, -- rebote (+ caminar, - correr), agachado, vaivén
	inclina: number?, cadera: number?, contra: number?, cabeza: number?, -- cabeceo, giro de cadera, contragiro del pecho
	brazoD: number?, brazoI: number?, sube: number?, -- cuánto se mecen las manos
	cojo: { apoyo: number, alza: number, punta: number, giro: number }?, -- la pierna derecha arrastrada
}
local function marcha(c: Cuerpo, base: Pose, m: Marcha): Clip
	local TAU = math.pi * 2
	local function muestra(t: number): Intento
		local f = (t / m.largo) % 1
		local function pie(fase: number, lado: number): Num
			local apoyo, alzar, talon, puntilla, giro = m.apoyo, m.alza, m.talon or 14, m.puntilla or 28, -lado * (m.afuera or 4)
			local cojo = m.cojo
			if cojo and lado > 0 then
				apoyo, alzar, talon, puntilla, giro = cojo.apoyo, cojo.alza, 0, cojo.punta, cojo.giro
			end
			local viaje = m.vel * apoyo * m.largo -- lo que recorre mientras pisa
			local centro = m.centro or 0
			local p = (f + fase) % 1
			local z, alto, punta = 0, 0, 0
			if p < apoyo then
				local u = p / apoyo
				z = centro - viaje / 2 + viaje * u
				punta = talon * math.max(0, 1 - u / 0.22) - puntilla * math.max(0, (u - 0.68) / 0.32) ^ 1.5
			else
				local u = (p - apoyo) / (1 - apoyo)
				local atras, adelante = centro + viaje / 2, centro - viaje / 2
				local tang = m.vel * (1 - apoyo) * m.largo * 0.55
				local u2, u3 = u * u, u * u * u
				z = (2 * u3 - 3 * u2 + 1) * atras + (u3 - 2 * u2 + u) * tang + (-2 * u3 + 3 * u2) * adelante + (u3 - u2) * tang
				alto = alzar * math.sin(math.pi * u ^ 0.78)
				punta = -puntilla * math.max(0, 1 - u / 0.55) + talon * math.max(0, (u - 0.6) / 0.4)
			end
			return { lado * m.ancho, z, giro, alto, punta }
		end
		local q = table.clone(base)
		local cadera = m.cadera or 8
		local c0 = base.c or {}
		local medio = m.apoyo / 2
		q.c = {
			(c0[1] or 0) + (m.lado or 0) * math.cos(TAU * (f - medio)), (c0[2] or 0) + m.agacha + m.bote * math.cos(2 * TAU * (f - medio)),
			c0[3] or 0, (c0[4] or 0) + (m.inclina or 0), (c0[5] or 0) + cadera * math.cos(TAU * f), c0[6] or 0,
		}
		local p0 = base.p or {}
		q.p = { p0[1] or 0, (p0[2] or 0) - cadera * (m.contra or 1.5) * math.cos(TAU * f), p0[3] or 0 }
		local h0 = base.h or {}
		q.h = { (h0[1] or 0) + (m.cabeza or 0) * math.cos(2 * TAU * f), h0[2] or 0, h0[3] or 0 }
		local function mecer(n: Num?, lado: number, cuanto: number): Num?
			if not n then
				return nil
			end
			local k = math.cos(TAU * (f - 0.04)) * lado -- la derecha va al frente cuando pisa el pie izquierdo
			local sube = (m.sube or 0.25) * math.abs(cuanto) * math.max(0, -k)
			return { n[1], n[2] + sube + 0.03 * math.cos(2 * TAU * f), n[3] + cuanto * k, n[4], n[5] + cuanto * k * -12, n[6] }
		end
		q.d = mecer(base.d, 1, m.brazoD or 0)
		q.i = mecer(base.i, -1, m.brazoI or 0)
		q.D, q.I = pie(0, 1), pie(0.5, -1)
		return intento(c, q)
	end
	local x = compilar(c, m.largo, true, muestra, {})
	x.vel = m.vel
	return x
end

-- ===================================================================================================== el reparto
type Hacer = (Cuerpo) -> Papel
local PAPELES: { [string]: Hacer } = {}

-- ---------- SAQUEADOR: asaltante del desierto, rápido y mañoso. Agazapado, la cimitarra escondida atrás.
PAPELES.Saqueador = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.34, 0.05, -2, -22, 0 }, p = { -16, -8, 0 }, h = { -4, 0, 4 },
		d = { 1.85, 2.3, 0.25, 118, -10, 80 }, cd = { 0.9, -0.2, 0.4 },
		i = { -0.75, 2.75, -1.15, 8, 4, 70 }, ci = { -0.7, -0.6, 0.2 },
		D = { 0.72, 0.55, -38 }, I = { -0.58, -0.5, -4 },
	}
	local vel = 15 / c.s -- persiguiendo
	local quieto = bucleDe(c, G, 3.2, {
		{ t = 0, e = "c" },
		{ t = 0.8, e = "c", c = { 0.09, -0.4, 0.05, -2, -20, 0 }, p = { -18, -12, 2 }, h = { -6, 10, 4 }, d = { 1.9, 2.25, 0.3, 122, -12, 85 } },
		{ t = 1.6, e = "c", c = { 0.0, -0.3, 0.08, -2, -24, 0 }, p = { -14, -6, 0 }, h = { -2, -4, 2 }, i = { -0.8, 2.85, -1.2, 5, 12, 70 } },
		{ t = 2.4, e = "c", c = { -0.08, -0.37, 0.02, -2, -22, -2 }, p = { -17, -4, -2 }, h = { -4, -12, -2 }, d = { 1.85, 2.4, 0.2, 110, -2, 95 }, i = { -0.7, 2.7, -1.1, 10, 0, 70 } },
	})
	local camina = marcha(c, G, {
		largo = 0.54, vel = vel / 2, apoyo = 0.5, ancho = 0.5, alza = 0.34, bote = 0.05, agacha = 0.0, lado = 0.07,
		inclina = -6, cadera = 12, brazoD = 0.12, brazoI = 0.5, talon = 10, puntilla = 30,
	})
	local corre = marcha(c, unirPose(G, { c = { 0, -0.26, -0.1, -18, 0, 0 }, p = { -16, 0, 0 }, h = { -2, 0, 0 }, d = { 1.75, 2.6, 0.8, 162, 4, 100 }, i = { -1.25, 2.9, -0.55, 0, 15, 70 } }), {
		largo = 0.48, vel = vel, apoyo = 0.3, ancho = 0.34, alza = 0.95, bote = -0.11, agacha = 0, inclina = 0,
		cadera = 14, contra = 1.4, brazoD = 0.22, brazoI = 0.8, talon = 4, puntilla = 40, centro = 0.08,
	})

	-- tajo en diagonal desde el hombro derecho, con un paso largo
	local tajo = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.12, e = "s", c = { 0.05, -0.46, 0.08, -4, -26, 0 }, p = { -22, -18, 0 }, d = { 1.9, 2.5, 0.5, 130, -5, 80 } },
		{ t = 0.32, e = "s", c = { 0.12, -0.3, 0.2, 0, -34, 0 }, p = { 4, -44, 6 }, h = { -2, 0, 0 }, d = { 1.45, 4.3, 0.7, 165, 40, 40 }, cd = { 1, 0.1, 0.2 }, i = { -0.45, 3.2, -1.45, 8, 8, 80 }, I = { -0.58, -0.62, -4, 0.12 } },
		{ t = 0.44, e = "s", p = { 9, -54, 8 }, c = { 0.14, -0.34, 0.24, 0, -36, 0 }, d = { 1.5, 4.35, 0.85, 172, 28, 40 }, i = { -0.4, 3.25, -1.5, 5, 10, 80 }, I = { -0.58, -0.85, -4, 0.2 } },
		{ t = 0.5, e = "a", c = { 0, -0.4, -0.25, -4, -8, 0 }, p = { -10, -8, 0 }, dm = { 1.1, 3.6, -1.6, 20, 30, 80 }, I = { -0.6, -1.2, -4, 0.08 } },
		{ t = 0.55, c = { -0.08, -0.52, -0.6, -8, 16, 0 }, p = { -26, 28, -6 }, h = { -4, 0, 0 }, dm = { 0.35, 2.35, -2.0, -8, -10, 90 }, i = { -1.75, 2.6, -0.1, -80, -20, 90 }, I = { -0.6, -1.35, -4 } },
		{ t = 0.64, e = "g", c = { -0.14, -0.58, -0.68, -8, 28, 0 }, p = { -30, 48, -8 }, dm = { -0.8, 1.75, -1.35, -85, -28, 100 }, cd = { 0.6, -0.8, 0.2 } },
		{ t = 0.84, e = "s", p = { -26, 44, -6 }, c = { -0.12, -0.55, -0.66, -8, 26, 0 }, dm = { -0.9, 1.8, -1.25, -92, -26, 100 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- corte que sube: barre abajo desde su izquierda y remata en alto
	local sube = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.26, e = "s", c = { -0.12, -0.6, 0.1, -6, 18, 0 }, p = { -22, 40, 0 }, h = { -6, 0, 0 }, dm = { -0.55, 1.85, -0.55, -140, -8, 60 }, cd = { 0.3, -0.4, -1 }, i = { -1.8, 2.7, -0.4, -55, -5, 90 }, I = { -0.6, -0.55, 8 } },
		{ t = 0.44, e = "s", c = { -0.16, -0.66, 0.14, -6, 24, 0 }, p = { -24, 50, 2 }, dm = { -0.6, 1.8, -0.35, -158, -6, 60 } },
		{ t = 0.49, e = "a", c = { -0.05, -0.55, -0.2, -5, 8, 0 }, p = { -18, 20, 0 }, dm = { -0.45, 1.8, -1.7, -55, -14, 40 }, I = { -0.6, -0.95, -4, 0.14 } },
		{ t = 0.55, c = { 0.04, -0.4, -0.55, -4, -6, 0 }, p = { -10, -8, 0 }, dm = { 0.35, 2.75, -2.05, 4, 8, 50 }, cd = { 0.8, -0.6, 0 }, I = { -0.6, -1.25, -4 } },
		{ t = 0.66, e = "g", c = { 0.12, -0.2, -0.58, 0, -20, 0 }, p = { 4, -36, 0 }, dm = { 1.7, 4.4, -1.0, 62, 58, 40 }, cd = { 0.9, -0.1, 0.4 }, i = { -1.3, 2.4, -0.9, -20, -20, 90 } },
		{ t = 0.86, e = "s", p = { 5, -40, 0 }, dm = { 1.75, 4.45, -0.85, 75, 58, 40 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- torbellino: toma vuelo, da la vuelta completa con la hoja tendida y la hoja pasa por delante al pegar
	local torbellino = accion(c, G, 1.15, 0.36, 0.52, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0.08, -0.48, 0.05, -4, -38, 0 }, p = { -18, -26, 0 }, d = { 2.2, 2.75, 0.45, 112, 0, 90 }, cd = { 1, -0.6, 0 }, i = { 0.3, 2.9, -1.25, 75, 0, 70 }, ci = { -1, -0.4, -0.3 } },
		{ t = 0.36, e = "s", c = { 0.1, -0.52, 0.08, -4, -48, 0 }, p = { -20, -34, 0 }, d = { 2.2, 2.85, 0.6, 118, 2, 90 } },
		{ t = 0.44, e = "a", c = { 0, -0.3, -0.15, -4, -20, 0 }, p = { -10, -8, 0 }, d = { 2.9, 3.15, 0.0, 92, 0, 90 }, i = { -2.4, 3.1, -0.2, -85, 0, 90 }, ci = { -0.3, -1, 0.2 }, o = 105, D = { 0.72, 0.35, -20, 0.22 } },
		{ t = 0.52, c = { -0.05, -0.34, -0.35, -6, 0, 0 }, p = { -12, 6, 0 }, dm = { 1.0, 2.75, -2.1, 4, -2, 90 }, o = 0, D = { 0.72, 0.4, -20, 0.2 } },
		{ t = 0.52, o = 360 },
		{ t = 0.66, e = "g", o = 470, p = { -14, 18, 0 }, dm = { -1.4, 2.7, -1.2, -85, -5, 90 }, D = { 0.72, 0.5, -30 } },
		{ t = 0.82, e = "g", o = 702, c = { 0, -0.45, -0.25, -4, -10, 0 }, p = { -16, -4, 0 }, d = { 1.9, 2.5, 0.2, 110, -8, 80 }, i = { -0.8, 2.7, -1.15, 8, 4, 70 }, ci = { -0.7, -0.6, 0.2 } },
		{ t = 1.15, e = "s", base = true, o = 720 },
	})

	local alerta = accion(c, G, 0.75, 0.42, 0.5, {
		{ t = 0 },
		{ t = 0.1, e = "g", c = { 0, -0.12, 0.3, 4, -20, 0 }, p = { 10, -6, 0 }, h = { 8, 0, 0 }, d = { 2.0, 3.1, 0.1, 100, 30, 40 }, i = { -0.9, 3.6, -0.8, -10, 60, 0 }, D = { 0.72, 0.75, -38, 0.18 }, I = { -0.58, -0.25, -4, 0.1 } },
		{ t = 0.28, e = "g", c = { 0.05, -0.55, 0.15, -6, -24, 0 }, p = { -22, -14, 0 }, h = { -8, 0, 8 }, d = { 1.5, 4.55, -0.45, -25, 12, 20 }, cd = { 1, 0.3, 0.3 }, i = { -0.8, 2.3, -1.45, 0, 10, -90 }, D = { 0.8, 0.65, -40 }, I = { -0.62, -0.62, -2 } },
		{ t = 0.5, e = "s", h = { -6, 0, 10 }, c = { 0.05, -0.6, 0.15, -6, -24, 0 }, i = { -0.75, 2.4, -1.45, 0, 28, -90 } },
		{ t = 0.75, e = "s", base = true },
	})
	local cae = accion(c, G, 0.72, nil, nil, {
		{ t = 0 },
		{ t = 0.14, e = "g", c = { 0, 0.05, 0.1, 30, 0, 8 }, p = { 14, -10, 0 }, h = { -10, 0, 0 }, d = { 2.4, 4.2, 0.2, 90, 40, 0 }, i = { -2.3, 4.3, -0.2, -90, 40, 0 }, D = { 0.8, -0.6, -20, 0.55, -20 }, I = { -0.7, 0.2, 10, 0.25, -35 } },
		{ t = 0.4, e = "s", c = { 0, 0.0, 0, 16, 0, -6 }, p = { 4, 8, 0 }, d = { 2.7, 3.6, -0.2, 80, 20, 0 }, i = { -2.5, 3.5, -0.4, -80, 15, 0 }, D = { 0.72, -0.2, -20, 0.35, -15 }, I = { -0.6, -0.4, 5, 0.45, -10 } },
		{ t = 0.62, e = "s", c = { 0, -0.1, 0, -4, -10, 0 }, p = { -10, 0, 0 }, d = { 2.4, 2.9, 0.1, 100, 0, 30 }, i = { -1.8, 3.0, -0.8, -40, -10, 40 }, D = { 0.75, 0.45, -35, 0.08, -15 }, I = { -0.6, -0.45, 0, 0.05, 10 } },
		{ t = 0.72, e = "s" },
	})
	local aterriza = accion(c, G, 0.5, nil, 0.05, {
		{ t = 0, c = { 0, -0.35, 0, -6, -18, 0 }, p = { -14, 0, 0 }, d = { 2.3, 2.6, 0.1, 100, -5, 40 }, i = { -1.6, 2.7, -0.9, -30, -30, 40 }, D = { 0.75, 0.55, -38 }, I = { -0.6, -0.5, -4 } },
		{ t = 0.1, e = "g", c = { 0, -0.85, 0.05, -8, -22, 0 }, p = { -30, -8, 0 }, h = { -10, 0, 0 }, d = { 2.2, 2.2, 0.4, 115, -2, 70 }, i = { -0.7, 1.35, -1.35, 10, -60, 90 } },
		{ t = 0.5, e = "s", base = true },
	})

	return {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { tajo, sube, torbellino }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}
end

local hechos: { [string]: Papel } = {}

function Actores.nuevo(tipo: string, juntas: { Titere.Junta }, piezas: { Titere.Pieza }, alto: number, turno: number): Actor?
	local hacer = PAPELES[tipo]
	if not hacer then
		return nil
	end
	local papel = hechos[tipo]
	if not papel then
		local cuerpo = medir(juntas, piezas)
		if not cuerpo then
			return nil
		end
		papel = hacer(cuerpo)
		hechos[tipo] = papel
	end
	local t = Titere.nuevo(juntas, piezas, alto, papel.andar)
	t.reloj = turno * 0.73 -- que no respiren todos a la vez
	return { t = t, papel = papel, turnos = {}, cayendo = false, fase = turno * 1.7, reloj = 0, pega = 0, hasta = 0 }
end

-- El servidor avisó: `real` segundos después cae el golpe.
function Actores.gesto(a: Actor, gesto: string, real: number)
	local lista = a.papel.gestos[gesto]
	if not lista or a.cayendo then
		return
	end
	local i = a.turnos[gesto] or 0
	a.turnos[gesto] = i + 1
	local c = lista[i % #lista + 1]
	Titere.hacer(a.t, c, real, 0.14)
	local golpe = c.golpe
	if golpe and gesto ~= "alerta" and gesto ~= "suelo" then
		a.pega, a.hasta = a.reloj + real - math.min(golpe - (c.carga or golpe * 0.7), real * 0.45) - 0.03, a.reloj + real + 0.12
	end
end

-- `centro`: el del cuerpo (como lo lleva el servidor). `arriba`: cuánto está por encima de donde se para (lo mandaron a volar).
function Actores.paso(a: Actor, centro: CFrame, arriba: number, velocidad: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local t, papel = a.t, a.papel
	a.reloj += dt
	local suelo = centro * CFrame.new(0, -t.alto / 2, 0)
	if papel.flota then
		suelo *= CFrame.new(0, papel.flota + math.sin(a.reloj * 2 + a.fase) * 0.22, 0)
	end
	if arriba > 0.8 and not a.cayendo then
		a.cayendo = true
		Titere.hacer(t, papel.cae, nil, 0.06, 1, true)
	elseif a.cayendo and arriba < 0.3 then
		a.cayendo = false
		Titere.hacer(t, papel.aterriza, nil, 0.06)
	end
	Titere.paso(t, suelo, velocidad, dt, partes, cfs)
end

return Actores
