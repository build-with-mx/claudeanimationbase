--!strict
-- El reparto: con qué se mueve cada enemigo que tiene cuerpo nuevo. El servidor anuncia («golpe», «orbes»,
-- «alerta», «suelo») y en cuántos segundos cae; aquí se escoge con qué movimiento se ve.
-- Los movimientos están hechos a mano como POSES (cadera, pecho, cabeza, manos con la dirección del arma y pies) y
-- se convierten en giros de cada articulación al crear el primer cuerpo de cada tipo, con las medidas de ese cuerpo:
-- así las manos llegan donde se pide, el arma apunta a donde se quiere y los pies pisan sin patinar.
local Fieras = require(script.Parent:WaitForChild("Fieras"))
local Huesos = require(script.Parent:WaitForChild("Huesos"))
local Titere = require(script.Parent:WaitForChild("Titere"))

type Clip = Titere.Clip
export type Papel = Titere.Papel
export type Actor = {
	t: Titere.Titere, papel: Papel, turnos: { [string]: number }, cayendo: boolean, fase: number, reloj: number,
	pega: number, hasta: number, -- entre qué momentos el arma deja estela
	velocidad: number, -- la del último cuadro
	brazos: { [string]: CFrame }, -- cómo quedó cada articulación del brazo en el último cuadro
	frenados: { [string]: boolean }, -- las que todavía vienen alcanzando después de un salto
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
local perp, deA, marco, grados, dosHuesos, curva = Huesos.perp, Huesos.deA, Huesos.marco, Huesos.grados, Huesos.dosHuesos, Huesos.curva
-- orientación de una mano: azimut (0 al frente, 90 a su derecha), elevación y cuánto rueda la hoja (o la palma)
local function apunta(az: number, el: number, rodar: number): CFrame
	local a, e = math.rad(az), math.rad(el)
	local d = Vector3.new(math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e))
	local n = CFrame.fromAxisAngle(d, math.rad(rodar)) * Vector3.new(math.cos(a), 0, math.sin(a))
	return marco(d, n)
end

-- ---------- las medidas del cuerpo
type Arma = { eje: Vector3, plano: Vector3, agarre: Vector3 }
type Cuerpo = { piv: { [string]: Vector3 }, arma: Arma?, punta: number, talon: number, s: number, guardia: any }
local function medir(juntas: { Titere.Junta }, piezas: { Titere.Pieza }): Cuerpo?
	local piv: { [string]: Vector3 } = {}
	for _, j in juntas do
		piv[j.nombre] = j.lugar.Position
	end
	for _, nombre in { "Root", "Waist", "Neck", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist" } do
		if not piv[nombre] then
			return nil -- no es un cuerpo de persona completo
		end
	end
	local s = piv.LeftHip.Y / 2
	for _, j in juntas do
		piv[j.nombre] = j.lugar.Position / s
	end
	local c: Cuerpo = { piv = piv, arma = nil, punta = -0.6, talon = 0.3, s = s, guardia = nil }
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
			-- los cuerpos propios traen la articulación `Arma` en el punto del mango que queda dentro del puño
			c.arma = { eje = eje, plano = z.base:VectorToWorldSpace(ejes[delgado]), agarre = piv.Arma or (centro + eje * (mano - centro):Dot(eje)) }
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
-- Lo que se recuerda del cuadro anterior para que ningún hueso dé un salto: hacia dónde quedó cada codo, cuánto
-- torcía cada antebrazo y cómo rodeaba la mano izquierda el mango. `dt`: cuánto tiempo pasó (nil = primer cuadro).
-- `meta`: los codos de la guardia; `tira`: cuánto hay que volver a ellos (al final de cada movimiento)
-- `neutro`: la torsión en la guardia; `margen`: cuánto puede alejarse de ella el antebrazo ahora (el resto lo gira la
-- muñeca). Sin esto, al entrar a un movimiento la mezcla podía pasar de 180° y voltear la mano de un cuadro a otro.
type Memoria = {
	codo: { [string]: Vector3 }, torsion: { [string]: number }, mango: number?, dt: number?, meta: { [string]: Vector3 }?, tira: number,
	neutro: { [string]: number }?, desvio: { [string]: number }, margen: number,
}

local function envuelve(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- parte q (lo que falta para orientar la mano) en giro sobre el antebrazo `n` y doblez de la muñeca: (giro, doblez)
local function separa(q: CFrame, n: Vector3): (number, number)
	local doblado = q:VectorToObjectSpace(n)
	local torsion = q * deA(n, doblado)
	local p = perp(n)
	local t = torsion:VectorToWorldSpace(p)
	return math.atan2(n:Dot(p:Cross(t)), p:Dot(t)), math.acos(math.clamp(n:Dot(doblado), -1, 1))
end

local function plano(v: Vector3, u: Vector3): (Vector3, number)
	local t = v - u * v:Dot(u)
	local m = t.Magnitude
	return if m > 0.02 then t / m else perp(u), m
end

-- El codo puede girar alrededor de la línea hombro-muñeca. Se escoge el giro que deja la muñeca más natural, sin
-- alejarse de donde lo pide la pose ni moverse de golpe respecto al cuadro anterior.
-- Devuelve también hacia dónde quedó el codo, para el cuadro siguiente.
local function codoComodo(e: Vector3, w: Vector3, d: Vector3, polo: Vector3, r: CFrame, antes: Vector3?, dt: number?, meta: Vector3?, tira: number): (CFrame, CFrame, Vector3)
	local u = d.Unit
	local n = (w).Unit
	local pide, cuantoPide = plano(polo, u)
	local base, previo = pide, nil :: Vector3?
	local tope = 0.4
	if antes and dt then
		local t, m = plano(antes, u)
		if m > 0.1 then
			base, previo = t, t
			tope = math.max(0.12, 12 * dt)
		end
	end
	local vuelve: Vector3? = nil
	if meta and tira > 0 then
		local t, m = plano(meta, u)
		if m > 0.1 then
			vuelve = t
		end
	end
	local function probar(ang: number): (number, CFrame, CFrame, Vector3)
		local hacia = CFrame.fromAxisAngle(u, ang):VectorToWorldSpace(base)
		local hombro, codo = dosHuesos(e, w, d, hacia, 1)
		local torsion, doblez = separa((hombro * codo):Inverse() * r, n)
		local lejos = math.acos(math.clamp(hacia:Dot(pide), -1, 1))
		local costo = (doblez / 1.3) ^ 2 + (torsion / 1.7) ^ 2 + math.min(1, cuantoPide) * (lejos / 1.1) ^ 2
		if previo then
			costo += (ang / 0.4) ^ 2
		end
		if vuelve then
			costo += tira * (math.acos(math.clamp(hacia:Dot(vuelve), -1, 1)) / 0.5) ^ 2
		end
		return costo, hombro, codo, hacia
	end
	-- sin cuadro anterior se prueba toda la vuelta; con él, sólo lo que alcanza a moverse en este rato
	local pasos = if previo then 2 else 15
	local paso = if previo then tope / 2 else math.rad(12)
	local mejor, donde = math.huge, 0
	for k = -pasos, pasos do
		local costo = probar(k * paso)
		if costo < mejor then
			mejor, donde = costo, k * paso
		end
	end
	-- afinar entre los dos vecinos (parábola)
	local a, b = probar(donde - paso), probar(donde + paso)
	local curvatura = a - 2 * mejor + b
	if curvatura > 1e-6 then
		donde += math.clamp((a - b) / (2 * curvatura), -0.5, 0.5) * paso
	end
	if previo then
		donde = math.clamp(donde, -tope, tope)
	end
	local _, hombro, codo, hacia = probar(donde)
	return hombro, codo, hacia
end

local function resolver(c: Cuerpo, x: Intento, memoria: Memoria): { [string]: CFrame }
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
	local function brazo(nombre: string, objetivo: Vector3, r: CFrame, polo: Vector3, agarre: Vector3): Vector3
		local S, E, W = piv[`{nombre}Shoulder`], piv[`{nombre}Elbow`], piv[`{nombre}Wrist`]
		local muneca = objetivo - r:VectorToWorldSpace(agarre - W)
		local meta = memoria.meta
		local hombro, codo, hacia = codoComodo(E - S, W - E, muneca - S, polo, r, memoria.codo[nombre], memoria.dt, if meta then meta[nombre] else nil, memoria.tira)
		memoria.codo[nombre] = hacia
		-- el giro de la mano sobre el antebrazo lo hace el antebrazo, como en una persona; poco a poco, sin saltos
		local q = (hombro * codo):Inverse() * r
		local antebrazo = (W - E).Unit
		local giro, doblez = separa(q, antebrazo)
		local antes, dt = memoria.torsion[nombre], memoria.dt
		if antes and dt then
			local falta = envuelve(giro - antes) * math.clamp((math.pi - doblez) / 1.05, 0, 1) -- doblada del todo, no hay giro claro
			local tope = math.max(0.15, 24 * dt)
			giro = antes + math.clamp(falta, -tope, tope)
		end
		memoria.torsion[nombre] = giro
		local neutro = memoria.neutro
		if neutro then
			local previo = memoria.desvio[nombre]
			local desvio = if previo and antes then previo + (giro - antes) else envuelve(giro - neutro[nombre])
			memoria.desvio[nombre] = desvio
			giro = neutro[nombre] + math.clamp(desvio, -memoria.margen, memoria.margen)
		end
		local torsion = CFrame.fromAxisAngle(antebrazo, giro)
		a[`{nombre}Shoulder`] = hombro
		a[`{nombre}Elbow`] = codo * torsion
		a[`{nombre}Wrist`] = torsion:Inverse() * q
		-- dónde quedó de verdad el agarre (si no alcanzaba, el brazo se quedó estirado)
		return S + hombro:VectorToWorldSpace(E - S + codo:VectorToWorldSpace(W - E)) + r:VectorToWorldSpace(agarre - W)
	end

	-- La mano izquierda rodea el mango de la derecha: puede girar alrededor de él como le quede más cómodo.
	local function rodea(rD: CFrame, sobre: Arma, punto: Vector3, gemela: Vector3, polo: Vector3): CFrame
		local S, E, W = piv.LeftShoulder, piv.LeftElbow, piv.LeftWrist
		local mango = rD:VectorToWorldSpace(sobre.eje)
		local derecha = rD * deA(Vector3.new(-sobre.eje.X, sobre.eje.Y, sobre.eje.Z), sobre.eje)
		local antes, dt = memoria.mango, memoria.dt
		local hacia = memoria.codo.Left or polo
		local n = (W - E).Unit
		local function probar(giro: number): number
			local r = CFrame.fromAxisAngle(mango, giro) * derecha
			local d = punto - r:VectorToWorldSpace(gemela - W) - S
			local hombro, codo = dosHuesos(E - S, W - E, d, (plano(hacia, d.Unit)), 1)
			local torsion, doblez = separa((hombro * codo):Inverse() * r, n)
			local costo = (doblez / 1.3) ^ 2 + (torsion / 1.7) ^ 2
			if antes and dt then
				costo += (envuelve(giro - antes) / 0.6) ^ 2
			end
			return costo
		end
		local centro, pasos, paso = 0, 11, math.rad(30)
		local tope = 0
		if antes and dt then
			tope = math.max(0.15, 20 * dt)
			centro, pasos, paso = antes, 3, tope / 3
		end
		local mejor, donde = math.huge, centro
		for k = -pasos, pasos do
			local costo = probar(centro + k * paso)
			if costo < mejor then
				mejor, donde = costo, centro + k * paso
			end
		end
		memoria.mango = donde
		return CFrame.fromAxisAngle(mango, donde) * derecha
	end

	local mano = Vector3.new(0, -0.3, 0)
	if arma then
		rD = x.md.r * marco(arma.eje, arma.plano):Inverse()
		objD = brazo("Right", objD, rD, x.md.codo, arma.agarre)
	else
		rD = x.md.r * marco(-Vector3.yAxis, -Vector3.xAxis):Inverse()
		objD = brazo("Right", objD, rD, x.md.codo, piv.RightWrist + mano)
	end
	local objI = piv.LeftShoulder + x.mi.dir * x.mi.largo
	local rI = x.mi.r * marco(-Vector3.yAxis, Vector3.xAxis):Inverse()
	local agarreI = piv.LeftWrist + mano
	if x.mi.agarra > 0 and arma then
		-- a dos manos: la izquierda va sobre el mismo mango que la derecha
		local gemela = Vector3.new(-arma.agarre.X, arma.agarre.Y, arma.agarre.Z)
		local enElMango = objD + rD:VectorToWorldSpace(arma.eje) * x.mi.a
		local rMango = rodea(rD, arma, enElMango, gemela, x.mi.codo)
		objI = objI:Lerp(enElMango, x.mi.agarra)
		rI = rI:Lerp(rMango, x.mi.agarra)
		agarreI = agarreI:Lerp(gemela, x.mi.agarra)
	else
		memoria.mango = nil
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
-- Calcular los cuadros cuesta un poco: los va haciendo un ayudante (abajo), unos milisegundos por cuadro de pantalla,
-- para no dar tirones. Si un movimiento hace falta antes de que le toque, se calcula de una vez.
local porHacer: { [Clip]: () -> () } = {}
local cola: { Clip } = {}
local respira: (() -> ())? = nil -- sólo mientras trabaja el ayudante: lo deja descansar a la mitad de un cálculo
local function descanso()
	local r = respira
	if r then
		r()
	end
end
local function listo(clip: Clip): Clip
	local hacer = porHacer[clip]
	if hacer then
		hacer()
		porHacer[clip] = nil
	end
	return clip
end
-- `viene`: el movimiento del que sale (y lo que dura), para doblar los brazos igual que al final de ése
-- `libre`: el antebrazo sigue como venía, sin volver al giro de la guardia
type Viene = { muestra: (number) -> Intento, largo: number, libre: boolean? }
local muestras: { [Clip]: (number) -> Intento } = {} -- cómo se hizo cada clip, para poder salir desde él
local function compilar(c: Cuerpo, largo: number, bucle: boolean, muestra: (number) -> Intento, extra: { number }, viene: Viene?): Clip
	local clip: Clip = { largo = largo, bucle = bucle, cuadros = {} }
	muestras[clip] = muestra
	porHacer[clip] = function()
		-- los reposos largos se mueven despacio: con menos cuadros basta (y el cuerpo aparece antes)
		local n = math.max(1, math.ceil(largo * (if bucle and largo >= 2 then 12 else HZ) - 0.001))
		local tiempos = table.clone(extra)
		for k = 0, n do
			table.insert(tiempos, largo * k / n)
		end
		table.sort(tiempos)
		local cuadros: { any } = {} -- se entregan completos, al final: mientras tanto alguien más puede pedir este movimiento
		local memoria: Memoria = { codo = {}, torsion = {}, mango = nil, dt = nil, meta = nil, tira = 0, neutro = nil, desvio = {}, margen = 0 }
		local inicio = muestra(0)
		local guardia: Intento = c.guardia or inicio
		local codos: { [string]: Vector3 } = {}
		local neutro: { [string]: number }? = nil
		if c.guardia then
			local m: Memoria = { codo = {}, torsion = {}, mango = nil, dt = nil, meta = nil, tira = 0, neutro = nil, desvio = {}, margen = 0 }
			for _ = 1, 3 do
				resolver(c, guardia, m)
				m.dt = 2 / HZ
			end
			codos, neutro = m.codo, m.torsion
		end
		-- primero se acomodan los brazos: en la guardia (así todos los movimientos doblan los codos parecido) y
		-- de ahí a la postura inicial. Si sale de caminar o correr, se ensaya igual que se hizo ese clip.
		local como = if viene and not viene.libre then viene else nil
		if como then
			memoria.neutro, memoria.margen = neutro, math.rad(100)
		end
		local primero = if como then como.muestra(0) else inicio
		for k = 1, if viene and viene.libre then 2 else 8 do
			resolver(c, if k <= 2 then guardia else primero, memoria)
			memoria.dt = 2 / HZ
			descanso()
		end
		if viene then
			memoria.dt = 1 / HZ
			for k = 0, math.ceil(viene.largo * HZ) do
				resolver(c, viene.muestra(math.min(viene.largo, k / HZ)), memoria)
				descanso()
			end
		end
		-- los que terminan en la guardia tienen que acabar con los brazos doblados igual que en ella: si no, al
		-- volver al reposo el brazo daría la vuelta por dentro del cuerpo
		local regresa = false
		if not bucle and c.guardia then
			local fin = muestra(largo)
			regresa = (fin.md.dir - guardia.md.dir).Magnitude < 0.15 and (fin.mi.dir - guardia.mi.dir).Magnitude < 0.15
		end
		-- los que se repiten se ensayan antes una vez, a saltos (con eso basta para que empalmen)
		for vuelta = if bucle then 1 else 2, 2 do
			local antes = -1
			for i, t in tiempos do
				if t - antes > 0.004 and (vuelta == 2 or i % 3 == 1 or i == #tiempos) then
					memoria.dt = if antes < 0 then 1 / HZ else t - antes
					local falta = math.clamp((t / largo - 0.55) / 0.35, 0, 1)
					memoria.meta = if regresa and falta > 0 then codos else nil
					memoria.tira = 6 * falta * falta
					memoria.neutro = neutro
					memoria.margen = if viene and viene.libre then math.huge elseif bucle then math.rad(100) else math.rad(95 + 550 * math.max(0, t - 0.16))
					local a = resolver(c, muestra(t), memoria)
					if vuelta == 2 then
						table.insert(cuadros, { t = t, a = a })
					end
					antes = t
					descanso()
				end
			end
		end
		clip.cuadros = cuadros
	end
	table.insert(cola, clip)
	return clip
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

-- Con qué claves se hizo cada movimiento, para rehacerlo entrando desde otra postura.
type Receta = { guardia: Pose, largo: number, carga: number?, golpe: number?, claves: { Pose } }
local recetas: { [Clip]: Receta } = {}

-- Un movimiento de una vez. `carga`: cuando termina de tomar vuelo; `golpe`: cuando pega (ahí pega el servidor).
local function accion(c: Cuerpo, guardia: Pose, largo: number, carga: number?, golpe: number?, claves: { Pose }, viene: Viene?): Clip
	local extra: { number } = {}
	for _, k in claves do
		table.insert(extra, k.t or 0)
	end
	local x = compilar(c, largo, false, deClaves(c, guardia, claves, false, largo), extra, viene)
	x.carga, x.golpe = carga, golpe
	recetas[x] = { guardia = guardia, largo = largo, carga = carga, golpe = golpe, claves = claves }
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
	cojo: { apoyo: number, alza: number, punta: number, giro: number, lado: number? }?, -- una pierna arrastrada: la derecha o, con lado = -1, la izquierda
	extra: ((number, Pose) -> ())?, -- lo que las manos o la cabeza hagan de más en cada momento del ciclo
}
local function marcha(c: Cuerpo, base: Pose, m: Marcha): Clip
	local TAU = math.pi * 2
	local function muestra(t: number): Intento
		local f = (t / m.largo) % 1
		local function pie(fase: number, lado: number): Num
			local apoyo, alzar, talon, puntilla, giro = m.apoyo, m.alza, m.talon or 14, m.puntilla or 28, -lado * (m.afuera or 4)
			local cojo = m.cojo
			if cojo and lado == (cojo.lado or 1) then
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
		q.d, q.dm = mecer(base.d, 1, m.brazoD or 0), mecer(base.dm, 1, m.brazoD or 0)
		q.i, q.im = mecer(base.i, -1, m.brazoI or 0), mecer(base.im, -1, m.brazoI or 0)
		q.D, q.I = pie(0, 1), pie(0.5, -1)
		local extra = m.extra
		if extra then
			extra(f, q)
		end
		return intento(c, q)
	end
	local x = compilar(c, m.largo, true, muestra, {})
	x.vel = m.vel
	return x
end

-- ===================================================================================================== el reparto
-- El mismo movimiento arrancando desde la postura de caminar o de correr: la primera clave es esa postura y los
-- brazos se resuelven siguiendo desde el paso, así la mezcla de entrada es corta y ningún brazo da la vuelta.
local function entraDesde(c: Cuerpo, x: Clip, postura: Pose, andar: Clip): Clip
	local r = recetas[x]
	local claves = table.clone(r.claves)
	local primera = table.clone(postura)
	primera.t, primera.e = 0, nil
	claves[1] = primera
	claves[2] = unirPose(r.guardia, claves[2]) -- lo que no diga sigue siendo lo de la guardia
	return accion(c, r.guardia, r.largo, r.carga, r.golpe, claves, { muestra = muestras[andar], largo = andar.largo })
end

-- Los ataques se entran sobre todo a la carrera; el aviso de «¡te vi!», paseando.
local function conEntradas(c: Cuerpo, p: Papel, paseo: Pose, carrera: Pose): Papel
	local corre = p.andar.corre
	local alCorrer: { [Clip]: Clip }, alPasear: { [Clip]: Clip } = {}, {}
	for gesto, lista in p.gestos do
		for _, x in lista do
			if gesto == "alerta" then
				alPasear[x] = entraDesde(c, x, paseo, p.andar.camina)
			elseif corre then
				alCorrer[x] = entraDesde(c, x, carrera, corre)
			end
		end
	end
	p.desdeCorrer, p.desdeCaminar = alCorrer, alPasear
	return p
end

type Hacer = (Cuerpo) -> Papel
local PAPELES: { [string]: Hacer } = {}

-- Salir volando y caer de pie: los brazos se abren, las piernas patalean y al tocar el suelo se hunde y se recompone.
local function caidas(c: Cuerpo, G: Pose, armaAl: Num?, rodar: number?, regreso: Pose?): (Clip, Clip)
	local h = c.piv.RightShoulder
	local function mano(lado: number, fuera: number, sube: number, z: number, el: number): Num
		local az = lado * (if armaAl and lado > 0 then armaAl[1] else 80)
		return { lado * (h.X + fuera), h.Y + sube, z, az, if armaAl and lado > 0 then armaAl[2] else el, rodar or 0 }
	end
	local a = h.X / 1.01
	local caida: { Pose } = {
		{ t = 0 },
		{ t = 0.14, e = "g", c = { 0, 0.05, 0.1, 28, 0, 8 }, p = { 14, -10, 0 }, h = { -12, 0, 0 }, d = mano(1, 1.3, 0.35, 0.1, 40), i = mano(-1, 1.25, 0.5, -0.2, 50), D = { 0.8 * a, -0.6, -20, 0.55, -20 }, I = { -0.7 * a, 0.2, 10, 0.25, -35 } },
		{ t = 0.4, e = "s", c = { 0, 0, 0, 14, 0, -6 }, p = { 4, 8, 0 }, h = { -4, 8, 0 }, d = mano(1, 1.6, -0.2, -0.2, 20), i = mano(-1, 1.45, -0.3, -0.45, 10), D = { 0.72 * a, -0.2, -20, 0.35, -15 }, I = { -0.6 * a, -0.4, 5, 0.45, -10 } },
		{ t = 0.62, e = "s", c = { 0, -0.1, 0, -4, -10, 0 }, p = { -10, 0, 0 }, h = { -6, 0, 0 }, d = mano(1, 1.3, -0.9, 0, 0), i = mano(-1, 0.8, -0.8, -0.85, -20), D = { 0.75 * a, 0.45, -35, 0.08, -15 }, I = { -0.6 * a, -0.45, 0, 0.05, 10 } },
		{ t = 0.72, e = "s" },
	}
	local cae = accion(c, G, 0.72, nil, nil, caida)
	local claves: { Pose } = {
		{ t = 0, c = { 0, -0.35, 0, -6, -16, 0 }, p = { -14, 0, 0 }, d = mano(1, 1.25, -1.2, 0.1, -10), i = mano(-1, 0.6, -1.1, -0.9, -40), D = { 0.75 * a, 0.55, -38 }, I = { -0.6 * a, -0.5, -4 } },
		{ t = 0.1, e = "g", c = { 0, -0.85, 0.05, -8, -18, 0 }, p = { -30, -8, 0 }, h = { -12, 0, 0 }, d = mano(1, 1.15, -1.6, 0.4, -5), i = mano(-1, -0.2, -2.4, -1.35, -60) },
		{ t = 0.55, e = "s", base = true },
	}
	if regreso then -- por dónde vuelve el arma a la guardia sin atravesar nada
		table.insert(claves, 3, regreso)
	end
	local aterriza = accion(c, G, 0.55, nil, 0.05, claves, { muestra = deClaves(c, G, caida, false, 0.72), largo = 0.72, libre = true })
	return cae, aterriza
end

-- ---------- SAQUEADOR: asaltante del desierto, rápido y mañoso. Agazapado, la cimitarra escondida atrás.
PAPELES.Saqueador = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.34, 0.05, -2, -22, 0 }, p = { -16, -8, 0 }, h = { -4, 0, 4 },
		dm = { 1.9, 3.0, -0.5, 30, 60, 80 }, cd = { 0.9, -0.2, 0.4 },
		i = { -0.75, 2.75, -1.15, 8, 4, 70 }, ci = { -0.7, -0.6, 0.2 },
		D = { 0.72, 0.55, -38 }, I = { -0.58, -0.5, -4 },
	}
	c.guardia = intento(c, G)
	local vel = 15 / c.s -- persiguiendo
	local quieto = bucleDe(c, G, 3.2, {
		{ t = 0, e = "c" },
		{ t = 0.8, e = "c", c = { 0.09, -0.4, 0.05, -2, -20, 0 }, p = { -18, -12, 2 }, h = { -6, 10, 4 }, dm = { 1.95, 2.92, -0.42, 42, 54, 86 } },
		{ t = 1.6, e = "c", c = { 0.0, -0.3, 0.08, -2, -24, 0 }, p = { -14, -6, 0 }, h = { -2, -4, 2 }, i = { -0.8, 2.85, -1.2, 5, 12, 70 } },
		{ t = 2.4, e = "c", c = { -0.08, -0.37, 0.02, -2, -22, -2 }, p = { -17, -4, -2 }, h = { -4, -12, -2 }, dm = { 1.86, 3.1, -0.55, 20, 66, 74 }, i = { -0.7, 2.7, -1.1, 10, 0, 70 } },
	})
	local camina = marcha(c, G, {
		largo = 0.54, vel = vel / 2, apoyo = 0.5, ancho = 0.5, alza = 0.34, bote = 0.05, agacha = 0.0, lado = 0.07,
		inclina = -6, cadera = 12, brazoD = 0.12, brazoI = 0.5, talon = 10, puntilla = 30,
	})
	local carrera: Pose = unirPose(G, { c = { 0, -0.26, -0.1, -18, 0, 0 }, p = { -16, 0, 0 }, h = { -2, 0, 0 }, d = { 1.75, 2.6, 0.8, 162, 4, 100 }, i = { -1.25, 2.9, -0.55, 0, 15, 70 } })
	local corre = marcha(c, carrera, {
		largo = 0.48, vel = vel, apoyo = 0.3, ancho = 0.34, alza = 0.95, bote = -0.11, agacha = 0, inclina = 0,
		cadera = 14, contra = 1.4, brazoD = 0.22, brazoI = 0.8, talon = 4, puntilla = 40, centro = 0.08,
	})

	-- tajo en diagonal: la hoja arriba a la derecha, paso largo y barre hacia abajo a su izquierda
	local tajo = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0, dm = { 2.1, 2.9, 0.1, 100, 8, 75 } },
		{ t = 0.14, e = "s", c = { 0.05, -0.46, 0.1, -4, -24, 0 }, p = { -18, -22, 0 }, dm = { 2.3, 3.3, 0.45, 136, 22, 75 }, cd = { 1, -0.5, 0.5 } },
		{ t = 0.3, e = "s", c = { 0.12, -0.3, 0.2, 2, -28, 0 }, p = { 2, -36, 8 }, h = { -2, 0, 0 }, dm = { 1.8, 4.25, 0.3, 140, 60, 45 }, cd = { 1, -0.3, 0.2 }, i = { -0.45, 3.1, -1.5, 5, 6, 70 }, I = { -0.58, -0.62, -4, 0.12 } },
		{ t = 0.44, e = "s", c = { 0.14, -0.34, 0.24, 4, -30, 0 }, p = { 6, -44, 10 }, dm = { 1.75, 4.3, 0.55, 160, 40, 45 }, I = { -0.58, -0.85, -4, 0.2 } },
		{ t = 0.5, e = "a", c = { 0, -0.4, -0.25, -4, -8, 0 }, p = { -10, -8, 0 }, dm = { 1.3, 3.9, -1.3, 25, 50, 45 }, I = { -0.6, -1.2, -4, 0.08 } },
		{ t = 0.55, c = { -0.08, -0.52, -0.6, -8, 14, 0 }, p = { -24, 24, -6 }, h = { -4, 0, 0 }, dm = { 0.45, 2.45, -2.1, 0, -6, 45 }, i = { -1.75, 2.6, -0.1, -80, -20, 90 }, I = { -0.6, -1.35, -4 } },
		{ t = 0.63, e = "g", c = { -0.14, -0.6, -0.68, -8, 26, 0 }, p = { -30, 46, -8 }, dm = { -0.75, 1.95, -1.5, -75, -20, 45 }, cd = { 0.6, -0.8, 0.2 } },
		{ t = 0.84, e = "s", p = { -26, 42, -6 }, c = { -0.12, -0.56, -0.66, -8, 24, 0 }, dm = { -0.85, 2.0, -1.4, -85, -18, 45 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- corte que sube: la hoja escondida abajo a su izquierda y remata en alto a la derecha
	local sube = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.26, e = "s", c = { -0.12, -0.58, 0.1, -6, 18, 0 }, p = { -20, 40, 0 }, h = { -6, 0, 0 }, dm = { -0.6, 2.1, -0.75, -98, 2, 80 }, cd = { 0.3, -0.4, -1 }, i = { -1.8, 2.7, -0.4, -55, -5, 90 }, I = { -0.6, -0.55, 8 } },
		{ t = 0.44, e = "s", c = { -0.16, -0.64, 0.14, -6, 24, 0 }, p = { -22, 50, 2 }, dm = { -0.8, 2.05, -0.5, -108, 8, 80 } },
		{ t = 0.49, e = "a", c = { -0.05, -0.55, -0.2, -5, 8, 0 }, p = { -18, 20, 0 }, dm = { -0.45, 1.95, -1.75, -55, -10, 45 }, I = { -0.6, -0.95, -4, 0.14 } },
		{ t = 0.55, c = { 0.04, -0.4, -0.55, -4, -6, 0 }, p = { -10, -8, 0 }, dm = { 0.45, 2.75, -2.1, 0, 4, 45 }, cd = { 0.8, -0.6, 0 }, I = { -0.6, -1.25, -4 } },
		{ t = 0.66, e = "g", c = { 0.12, -0.2, -0.58, 0, -20, 0 }, p = { 4, -36, 0 }, dm = { 1.7, 4.4, -1.0, 65, 58, 45 }, cd = { 0.9, -0.1, 0.4 }, i = { -1.3, 2.4, -0.9, -20, -20, 90 } },
		{ t = 0.86, e = "s", p = { 5, -40, 0 }, dm = { 1.8, 4.45, -0.85, 80, 58, 45 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- torbellino: toma vuelo, da la vuelta completa con la hoja tendida y la hoja pasa por delante al pegar
	local torbellino = accion(c, G, 1.15, 0.36, 0.52, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0.08, -0.48, 0.05, -4, -30, 0 }, p = { -18, -26, 0 }, d = { 2.2, 2.75, 0.45, 112, 0, 90 }, cd = { 1, -0.6, 0 }, i = { 0.3, 2.9, -1.25, 75, 0, 70 }, ci = { -1, -0.4, -0.3 } },
		{ t = 0.36, e = "s", c = { 0.1, -0.52, 0.08, -4, -36, 0 }, p = { -20, -34, 0 }, d = { 2.2, 2.85, 0.6, 118, 2, 90 } },
		{ t = 0.44, e = "a", c = { 0, -0.3, -0.2, -5, -12, 0 }, p = { -12, -10, 0 }, d = { 2.9, 3.1, -0.2, 90, 0, 90 }, i = { -2.4, 3.1, -0.2, -85, 0, 90 }, ci = { -0.3, -1, 0.2 }, D = { 0.72, 0.4, -20, 0.2 } },
		{ t = 0.52, c = { -0.05, -0.36, -0.45, -8, 6, 0 }, p = { -14, 8, 0 }, dm = { 0.7, 2.75, -2.4, 2, -2, 90 }, D = { 0.72, 0.4, -20 }, I = { -0.55, -1.0, 8 } },
		-- el impulso lo hace girar entero
		{ t = 0.62, o = 150, c = { 0, -0.3, -0.35, -6, 12, 0 }, p = { -14, 16, 0 }, dm = { -1.4, 2.8, -1.2, -85, -4, 90 }, i = { -2.2, 3.0, 0.2, -110, 0, 90 }, I = { -0.55, -0.7, 8, 0.25 }, D = { 0.72, 0.4, -20, 0.1 } },
		{ t = 0.76, e = "g", o = 310, c = { 0, -0.45, -0.25, -4, -10, 0 }, p = { -16, -4, 0 }, d = { 1.9, 2.5, 0.2, 110, -8, 80 }, i = { -0.8, 2.7, -1.15, 8, 4, 70 }, ci = { -0.7, -0.6, 0.2 }, D = { 0.72, 0.45, -28 }, I = { -0.58, -0.45, 12 } },
		{ t = 0.9, e = "g", o = 360 },
		{ t = 1.15, e = "s", base = true, o = 360 },
	})

	-- ¡te vi!: un respingo, señala con la mano libre y alza la cimitarra detrás del hombro
	local alerta = accion(c, G, 0.75, 0.42, 0.5, {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, -0.1, 0.3, 6, -16, 0 }, p = { 10, -6, 0 }, h = { 8, 0, 0 }, dm = { 2.0, 3.1, -0.1, 80, 20, 45 }, i = { -0.9, 3.6, -0.8, -10, 60, 0 }, D = { 0.72, 0.75, -38, 0.18 }, I = { -0.58, -0.25, -4, 0.1 } },
		{ t = 0.28, e = "G", c = { 0.05, -0.56, 0.1, -6, -24, 0 }, p = { -22, -24, 0 }, h = { -6, 0, 8 }, dm = { 2.0, 3.95, 0.1, 118, 52, 45 }, cd = { 1, -0.4, 0.3 }, i = { -0.45, 3.25, -1.7, 4, 4, -90 }, D = { 0.8, 0.65, -40 }, I = { -0.62, -0.66, -2 } },
		{ t = 0.5, e = "s", h = { -6, 0, 12 }, dm = { 2.05, 4.05, 0.15, 122, 60, 45 }, i = { -0.45, 3.3, -1.75, 4, 8, -90 } },
		{ t = 0.75, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, { 100, 25 }, 90)

	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { tajo, sube, torbellino }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, G, carrera)
end

-- ---------- CENTINELA: guardián de piedra. Pesado y disciplinado, con el mandoble clavado delante.
PAPELES.Centinela = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.1, 0, -3, 0, 0 }, p = { -4, 0, 0 }, h = { -4, 0, 0 },
		dm = { 0.04, 3.52, -1.35, 0, -88, 90 }, a = -0.42, cd = { 1, -0.35, 0.2 }, ci = { -1, -0.35, 0.2 },
		D = { 0.76, 0.12, -16 }, I = { -0.76, -0.12, 16 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 4.4, {
		{ t = 0, e = "c" },
		-- respira hondo y carga el peso de un pie al otro, sin soltar el mandoble clavado
		{ t = 1.1, e = "c", c = { 0.13, -0.2, 0, -4, 3, 0 }, p = { -9, 4, -2 }, h = { 0, 26, 0 } },
		{ t = 2.2, e = "c", c = { 0, -0.05, 0, -2, 0, 0 }, p = { -1, 0, 0 }, h = { -6, 6, 0 } },
		{ t = 3.3, e = "c", c = { -0.13, -0.2, 0, -4, -3, 0 }, p = { -9, -4, 2 }, h = { 0, -26, 0 } },
	})
	local marcha1: Pose = unirPose(G, {
		c = { 0, -0.1, 0, -4, 0, 0 }, p = { -4, 0, 0 }, d = { 1.3, 3.05, -0.85, 176, 44, 90 }, cd = { 0.8, -0.8, 0.2 },
		i = { -1.7, 2.15, -0.15, 0, -90, 0 }, ci = { -0.6, -0.4, 0.7 },
	})
	local camina = marcha(c, marcha1, {
		largo = 0.64, vel = 12 / c.s / 2, apoyo = 0.55, ancho = 0.66, alza = 0.55, bote = 0.08, agacha = -0.08, lado = 0.1,
		inclina = -3, cadera = 6, contra = 1.2, brazoI = 0.45, brazoD = 0.04, talon = 16, puntilla = 18, afuera = 9,
	})
	local carga: Pose = unirPose(G, {
		c = { 0, -0.16, -0.12, -13, 0, 0 }, p = { -10, -6, 0 }, h = { 0, 0, 0 }, d = { 0.75, 3.1, -1.1, 143, 56, 90 }, a = -0.36,
		cd = { 1, -0.6, 0.2 }, ci = { -0.6, -0.9, 0 },
	})
	local corre = marcha(c, carga, {
		largo = 0.52, vel = 12 / c.s, apoyo = 0.36, ancho = 0.56, alza = 0.72, bote = -0.12, agacha = 0, lado = 0.06,
		cadera = 8, contra = 1.0, brazoD = 0.05, talon = 8, puntilla = 30, centro = 0.05, afuera = 8,
	})

	-- machaque: el mandoble por encima de la cabeza y abajo hasta el suelo
	local machaque = accion(c, G, 1.3, 0.44, 0.55, {
		{ t = 0, dm = { 0.1, 3.7, -1.55, 0, 16, 90 } },
		{ t = 0.18, e = "s", c = { 0, -0.14, 0.05, 0, 0, 0 }, p = { 4, 0, 0 }, dm = { 0.2, 3.95, -1.35, 0, 40, 90 }, D = { 0.76, 0.3, -16 }, I = { -0.72, -0.35, 14 } },
		{ t = 0.34, e = "s", c = { 0, 0, 0.2, 8, 0, 0 }, p = { 16, 0, 0 }, h = { 4, 0, 0 }, dm = { 0.25, 5.35, 0.4, 180, 80, 90 }, cd = { 1, 0, 0.1 }, ci = { -1, 0, 0.1 } },
		{ t = 0.44, e = "s", c = { 0, 0.02, 0.22, 9, 0, 0 }, p = { 19, 0, 0 }, dm = { 0.25, 5.35, 0.55, 180, 58, 90 } },
		{ t = 0.5, e = "a", c = { 0, -0.15, -0.1, -5, 0, 0 }, p = { -8, 0, 0 }, dm = { 0.12, 4.7, -1.25, 0, 64, 90 }, I = { -0.66, -0.8, 8, 0.2 } },
		{ t = 0.55, c = { 0, -0.55, -0.45, -12, 0, 0 }, p = { -34, 0, 0 }, h = { -2, 0, 0 }, dm = { 0.1, 2.45, -2.15, 0, -34, 90 }, cd = { 1, -0.5, 0 }, ci = { -1, -0.5, 0 }, I = { -0.66, -1.05, 8 }, D = { 0.76, 0.45, -20 } },
		{ t = 0.63, e = "g", c = { 0, -0.7, -0.5, -14, 0, 0 }, p = { -39, 0, 0 }, dm = { 0.1, 2.25, -2.1, 0, -37, 90 } },
		{ t = 0.9, e = "s", c = { 0, -0.58, -0.45, -12, 0, 0 }, p = { -33, 0, 0 }, dm = { 0.1, 2.4, -2.1, 0, -33, 90 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- barrido: recoge el mandoble a la derecha y siega de lado a lado
	local barrido = accion(c, G, 1.3, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.08, e = "s", dm = { 0.3, 3.3, -1.7, 20, -30, 90 } },
		{ t = 0.18, e = "s", c = { 0.05, -0.25, 0.05, -4, -16, 0 }, p = { -8, -20, 0 }, dm = { 0.75, 3.0, -1.3, 80, 4, 90 }, D = { 0.82, 0.45, -30 } },
		{ t = 0.34, e = "s", c = { 0.1, -0.35, 0.15, -4, -30, 0 }, p = { -8, -40, 0 }, h = { -4, 0, 0 }, dm = { 0.95, 2.95, -0.1, 135, 8, 90 }, cd = { 1, -0.5, 0.5 }, ci = { -0.2, -1, -0.4 } },
		{ t = 0.44, e = "s", c = { 0.12, -0.36, 0.18, -4, -34, 0 }, p = { -8, -46, 2 }, dm = { 0.95, 2.95, 0.05, 154, 6, 90 } },
		{ t = 0.5, e = "a", c = { 0, -0.4, -0.2, -6, -10, 0 }, p = { -12, -12, 0 }, dm = { 1.05, 2.85, -1.7, 70, -2, 90 }, I = { -0.66, -0.75, 8, 0.16 } },
		{ t = 0.55, c = { -0.06, -0.45, -0.45, -8, 10, 0 }, p = { -18, 16, -3 }, dm = { 0.25, 2.75, -2.15, -8, -4, 90 }, I = { -0.66, -0.95, 8 } },
		{ t = 0.66, e = "g", c = { -0.12, -0.45, -0.5, -8, 28, 0 }, p = { -16, 46, -4 }, dm = { -1.0, 2.85, -1.25, -100, 0, 90 } },
		{ t = 0.9, e = "s", p = { -14, 44, -4 }, dm = { -1.05, 2.9, -1.1, -112, 2, 90 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- alzada: el mandoble abajo a su izquierda y sube en diagonal con todo el cuerpo
	local alzada = accion(c, G, 1.3, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.1, e = "s", dm = { -0.15, 3.05, -1.75, -40, -35, 45 } },
		{ t = 0.2, e = "s", c = { -0.08, -0.35, 0.05, -4, 20, 0 }, p = { -12, 30, 0 }, dm = { -0.55, 2.75, -1.15, -88, -16, 45 }, D = { 0.76, 0.3, -16 }, I = { -0.76, -0.45, 14 } },
		{ t = 0.36, e = "s", c = { -0.14, -0.48, 0.1, -4, 34, 0 }, p = { -16, 44, 0 }, h = { -4, 0, 0 }, dm = { -0.72, 2.6, -0.8, -96, -12, 45 }, cd = { 0.3, -0.6, -1 }, ci = { -1, -0.4, 0 } },
		{ t = 0.44, e = "s", c = { -0.16, -0.5, 0.12, -4, 36, 0 }, p = { -18, 48, 0 }, dm = { -0.75, 2.6, -0.72, -102, -10, 45 } },
		{ t = 0.5, e = "a", c = { -0.04, -0.45, -0.2, -5, 8, 0 }, p = { -14, 14, 0 }, dm = { -0.35, 2.45, -1.75, -52, -16, 45 }, I = { -0.76, -0.9, 14, 0.12 } },
		{ t = 0.55, c = { 0.04, -0.32, -0.45, -6, -8, 0 }, p = { -10, -8, 0 }, h = { -2, 0, 0 }, dm = { 0.3, 2.95, -2.15, 0, 8, 45 }, cd = { 1, -0.5, 0.2 }, ci = { -0.6, -0.9, 0 }, I = { -0.76, -1.05, 14 } },
		{ t = 0.66, e = "g", c = { 0.12, -0.08, -0.55, 0, -22, 0 }, p = { 8, -34, 0 }, h = { 8, 0, 0 }, dm = { 1.1, 4.55, -1.05, 48, 60, 45 } },
		{ t = 0.92, e = "s", p = { 6, -36, 0 }, dm = { 1.15, 4.65, -0.85, 66, 64, 45 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- ¡alto!: levanta el mandoble en saludo y lo clava de un golpe
	local alerta = accion(c, G, 0.9, 0.38, 0.5, {
		{ t = 0 },
		{ t = 0.08, e = "s", dm = { 0.06, 3.65, -1.75, 0, -5, 90 } },
		{ t = 0.18, e = "s", c = { 0, 0, 0, 2, 0, 0 }, p = { 6, 0, 0 }, h = { 8, 0, 0 }, dm = { 0.08, 4.0, -1.45, 0, 86, 90 }, cd = { 1, -0.6, 0 }, ci = { -1, -0.6, 0 } },
		{ t = 0.38, e = "s", c = { 0, 0.02, 0, 3, 0, 0 }, p = { 8, 0, 0 }, dm = { 0.08, 4.4, -1.4, 0, 89, 90 }, D = { 0.8, 0.12, -18 } },
		{ t = 0.44, e = "a", dm = { 0.06, 4.0, -1.8, 0, 0, 90 } },
		{ t = 0.5, c = { 0, -0.34, 0, -6, 0, 0 }, p = { -12, 0, 0 }, h = { -6, 0, 0 }, dm = { 0.04, 3.4, -1.4, 0, -88, 90 } },
		{ t = 0.62, e = "g", c = { 0, -0.22, 0, -4, 0, 0 }, p = { -8, 0, 0 } },
		{ t = 0.9, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, { 95, 15 }, 90, { t = 0.38, e = "s", c = { 0, -0.18, 0, -3, 0, 0 }, p = { -4, 0, 0 }, h = { -4, 0, 0 }, dm = { 0.1, 4.1, -1.5, 0, -12, 90 }, a = -0.42 })
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { machaque, barrido, alzada }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, marcha1, carga)
end

-- ---------- ESPÍRITU: armadura encantada que flota. Las piernas cuelgan y la espada va sola, como a la deriva.
PAPELES.Espiritu = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, 0, 0, -4, 0, 0 }, p = { 4, -6, 0 }, h = { -6, 0, 9 },
		d = { 1.95, 2.45, -0.45, 32, -28, 0 }, cd = { 0.7, -0.4, 0.6 },
		i = { -1.9, 2.7, -0.4, -50, -30, 90 }, ci = { -0.7, -0.4, 0.6 },
		pd = { 10, 0, 4, -34, -32 }, pi = { -6, 0, -3, -12, -30 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 3.6, {
		{ t = 0, e = "c" },
		{ t = 0.9, e = "c", c = { 0.06, 0.03, 0, -3, 4, 2 }, p = { 7, -2, 0 }, h = { -2, 14, 14 }, d = { 2.05, 2.6, -0.45, 38, -22, 0 }, i = { -2.0, 2.9, -0.45, -55, -18, 90 }, pd = { 4, 0, 5, -24, -36 }, pi = { -12, 0, -3, -22, -26 } },
		{ t = 1.8, e = "c", c = { 0, -0.02, 0, -5, 0, 0 }, p = { 3, -8, 0 }, h = { -8, 0, -4 }, d = { 1.95, 2.4, -0.5, 30, -30, 0 }, i = { -1.85, 2.6, -0.4, -48, -34, 90 }, pd = { 12, 0, 3, -38, -30 }, pi = { -4, 0, -3, -10, -34 } },
		{ t = 2.7, e = "c", c = { -0.06, 0.02, 0, -3, -4, -2 }, p = { 6, -10, 0 }, h = { -4, -16, -10 }, d = { 1.85, 2.55, -0.35, 26, -24, 0 }, i = { -1.95, 2.8, -0.3, -58, -24, 90 }, pd = { 6, 0, 4, -28, -36 }, pi = { -10, 0, -4, -20, -28 } },
	})
	local avanza: Pose = unirPose(G, {
		c = { 0, 0, 0, -11, 0, 0 }, p = { -5, 0, 0 }, h = { 0, 0, 6 }, d = { 1.95, 2.55, 0.15, 142, -18, 0 },
		i = { -1.5, 2.9, -1.2, -6, -12, 90 }, pd = { -16, 0, 3, -22, -40 }, pi = { -28, 0, -3, -8, -36 },
	})
	local camina = bucleDe(c, avanza, 1.2, {
		{ t = 0, e = "c" },
		{ t = 0.3, e = "c", c = { 0.04, 0.07, 0, -12, 3, 2 }, d = { 2.0, 2.65, 0.1, 138, -14, 0 }, pd = { -10, 0, 3, -30, -40 }, pi = { -34, 0, -3, -6, -34 } },
		{ t = 0.6, e = "c", c = { 0, 0, 0, -10, 0, 0 }, i = { -1.55, 3.0, -1.25, -10, -6, 90 } },
		{ t = 0.9, e = "c", c = { -0.04, -0.06, 0, -12, -3, -2 }, d = { 1.9, 2.45, 0.2, 148, -22, 0 }, pd = { -24, 0, 3, -12, -40 }, pi = { -20, 0, -3, -18, -38 } },
	})
	camina.vel = 14 / c.s / 2
	local lanzado: Pose = unirPose(G, {
		c = { 0, -0.05, -0.1, -30, 0, 0 }, p = { -10, -8, 0 }, h = { 4, 0, 4 }, d = { 2.0, 2.75, 0.55, 168, -4, 0 }, cd = { 0.6, -0.2, 1 },
		i = { -1.2, 3.3, -1.65, -4, 4, 90 }, pd = { -36, 0, 4, -24, -45 }, pi = { -52, 0, -4, -14, -45 },
	})
	local corre = bucleDe(c, lanzado, 0.7, {
		{ t = 0, e = "c" },
		{ t = 0.175, e = "c", c = { 0.03, 0.04, -0.1, -32, 2, 3 }, d = { 2.05, 2.85, 0.6, 170, 2, 0 }, pd = { -30, 0, 4, -36, -45 }, pi = { -58, 0, -4, -8, -45 } },
		{ t = 0.35, e = "c", c = { 0, -0.05, -0.1, -29, 0, 0 } },
		{ t = 0.525, e = "c", c = { -0.03, -0.1, -0.1, -31, -2, -3 }, d = { 1.95, 2.65, 0.5, 164, -10, 0 }, pd = { -44, 0, 4, -14, -45 }, pi = { -46, 0, -4, -28, -45 } },
	})
	corre.vel = 14 / c.s

	-- creciente: la espada se va muy atrás y barre de lado a lado; ahí sale el orbe
	local creciente = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0.05, 0.16, 0.1, 0, -22, 0 }, p = { 4, -22, 0 }, dm = { 1.9, 3.3, -0.1, 95, 22, 60 }, i = { -0.9, 3.1, -1.5, 10, 0, 90 }, pd = { 22, 0, 4, -42, -30 } },
		{ t = 0.36, e = "s", c = { 0.08, 0.28, 0.15, 2, -32, 0 }, p = { 6, -32, 4 }, h = { -2, 0, 4 }, dm = { 1.8, 3.8, 0.45, 115, 40, 70 }, cd = { 1, -0.2, 0.3 }, pd = { 30, 0, 4, -54, -35 }, pi = { -8, 0, -3, -34, -35 } },
		{ t = 0.44, e = "s", p = { 7, -36, 5 }, dm = { 1.75, 3.85, 0.55, 122, 42, 70 } },
		{ t = 0.5, e = "a", c = { 0, 0, -0.35, -10, -10, 0 }, p = { -6, -8, 0 }, dm = { 1.55, 2.7, -1.45, 64, -4, 90 } },
		{ t = 0.55, c = { -0.05, -0.15, -0.6, -16, 16, 0 }, p = { -14, 24, -4 }, h = { -4, 0, 0 }, dm = { 0.35, 2.3, -2.15, -4, -12, 90 }, i = { -1.9, 2.9, 0.3, -100, -10, 90 }, pd = { -20, 0, 4, -30, -40 }, pi = { -36, 0, -3, -20, -40 } },
		{ t = 0.66, e = "g", c = { -0.1, -0.1, -0.65, -14, 34, 0 }, p = { -12, 52, -6 }, dm = { -1.15, 2.45, -1.35, -95, -8, 90 } },
		{ t = 0.86, e = "s", p = { -8, 44, -4 }, dm = { -1.2, 2.55, -1.1, -112, -4, 90 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- remolino: gira entero en el aire con la espada tendida
	local remolino = accion(c, G, 1.15, 0.36, 0.52, {
		{ t = 0 },
		-- toma vuelo dando una vuelta entera, con la espada tendida
		{ t = 0.12, e = "s", c = { 0, 0.12, 0, 0, -30, 0 }, p = { 0, -20, 0 }, d = { 2.2, 2.9, 0.45, 112, 0, 90 }, i = { 0.1, 3.0, -1.3, 80, 0, 90 }, pd = { 8, 0, 8, -50, -35 }, o = 30 },
		{ t = 0.24, c = { 0, 0.16, 0, -2, -26, 0 }, p = { -4, -16, 0 }, d = { 2.9, 2.9, 0, 92, -4, 90 }, i = { -2.5, 3.0, -0.2, -90, 0, 90 }, o = 210, pd = { 0, 0, 24, -30, -35 }, pi = { 0, 0, -24, -20, -35 } },
		{ t = 0.36, e = "g", c = { 0, 0.18, 0.05, 0, -46, 0 }, p = { 0, -34, 0 }, d = { 2.2, 3.0, 0.55, 120, 2, 90 }, cd = { 1, -0.6, 0 }, i = { -0.1, 3.0, -1.35, 70, 0, 90 }, pd = { 8, 0, 8, -50, -35 }, pi = { -4, 0, -4, -12, -30 }, o = 360 },
		{ t = 0.44, e = "a", c = { 0, 0.02, -0.2, -4, -20, 0 }, p = { -6, -8, 0 }, d = { 2.9, 2.9, -0.2, 90, -4, 90 }, i = { -2.3, 3.0, -0.2, -90, 0, 90 }, o = 360 },
		{ t = 0.52, c = { 0, -0.1, -0.5, -10, 6, 0 }, p = { -10, 8, 0 }, dm = { 0.6, 2.4, -2.4, 0, -6, 90 }, o = 360 },
		{ t = 0.68, e = "g", o = 360, c = { 0, -0.1, -0.45, -8, 24, 0 }, p = { -10, 24, 0 }, dm = { -1.4, 2.5, -1.2, -90, -8, 90 } },
		{ t = 0.88, e = "s", o = 360, c = { 0, 0, -0.15, -4, -6, 0 }, d = { 1.9, 2.6, -0.2, 60, -8, 20 }, cd = { 0.7, -0.4, 0.6 }, i = { -1.9, 2.7, -0.4, -50, -30, 90 }, pd = { 10, 0, 4, -34, -32 }, pi = { -6, 0, -3, -12, -30 } },
		{ t = 1.15, e = "s", base = true, o = 360 },
	})
	-- tajo que sube: de abajo atrás hasta lo alto, arqueando el cuerpo
	local alzada = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.2, 0.15, -12, -18, 0 }, p = { -14, -22, 0 }, dm = { 1.95, 2.35, 0.1, 92, -24, 0 }, i = { -0.7, 2.9, -1.6, 5, 10, 90 }, pd = { 30, 0, 4, -60, -30 }, pi = { 15, 0, -3, -45, -30 } },
		{ t = 0.36, e = "s", c = { 0, -0.3, 0.2, -16, -26, 0 }, p = { -18, -28, 0 }, h = { 0, 0, -6 }, dm = { 1.95, 2.4, 0.5, 112, -24, 0 } },
		{ t = 0.44, e = "s", c = { 0, -0.32, 0.22, -17, -28, 0 }, dm = { 1.95, 2.4, 0.56, 118, -24, 0 } },
		{ t = 0.5, e = "a", c = { 0, -0.15, -0.3, -12, -6, 0 }, p = { -12, -6, 0 }, dm = { 1.15, 2.0, -1.65, 22, -34, 0 } },
		{ t = 0.55, c = { 0, 0.05, -0.55, -6, 6, 0 }, p = { -4, 10, 0 }, dm = { 0.4, 2.6, -2.2, 0, 0, 0 }, i = { -1.9, 3.0, 0.2, -100, 10, 90 } },
		{ t = 0.66, e = "g", c = { 0, 0.28, -0.55, 6, 6, 0 }, p = { 12, 10, 0 }, h = { 10, 0, 0 }, dm = { 0.9, 4.7, -1.2, 40, 68, 0 }, pd = { -10, 0, 4, -20, -40 }, pi = { -26, 0, -3, -10, -40 } },
		{ t = 0.86, e = "s", dm = { 1.1, 4.8, -0.95, 62, 70, 0 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- aullido: se sacude, abre los brazos y echa la cabeza atrás
	local alerta = accion(c, G, 0.85, 0.38, 0.5, {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, 0.3, 0.25, 14, 0, 0 }, p = { 18, 0, 0 }, h = { 28, 0, 12 }, d = { 2.4, 3.6, -0.2, 60, 30, 0 }, i = { -2.4, 3.8, -0.2, -60, 30, 90 }, pd = { 26, 0, 8, -46, -40 }, pi = { 16, 0, -8, -30, -40 } },
		{ t = 0.3, e = "s", c = { 0, 0.4, 0.3, 17, 0, 3 }, p = { 20, 0, 0 }, h = { 32, 0, -12 }, d = { 2.6, 3.9, -0.1, 75, 40, 0 }, i = { -2.6, 4.1, -0.1, -75, 40, 90 } },
		{ t = 0.4, e = "s", c = { 0, 0.38, 0.3, 16, 0, -3 }, h = { 30, 0, 12 } },
		{ t = 0.5, e = "s", c = { 0, 0.4, 0.3, 17, 0, 2 }, h = { 30, 0, -8 } },
		{ t = 0.85, e = "s", base = true },
	})
	local caida: { Pose } = {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, 0.2, 0.1, 32, 0, 14 }, p = { 16, -10, 0 }, h = { -10, 0, 18 }, d = { 2.5, 4.3, 0.1, 90, 40, 0 }, i = { -2.4, 4.4, -0.2, -90, 40, 90 }, pd = { 42, 0, 10, -52, -30 }, pi = { 10, 0, -12, -20, -30 }, o = 40 },
		{ t = 0.44, e = "s", c = { 0, 0.2, 0, -8, 0, -10 }, d = { 2.7, 3.6, 0, 90, 0, 0 }, i = { -2.6, 3.6, -0.2, -90, 0, 90 }, pd = { -10, 0, 14, -30, -30 }, pi = { 30, 0, -10, -60, -30 }, o = 230 },
		{ t = 0.72, e = "s", c = { 0, 0, 0, -6, 0, 0 }, p = { 0, 0, 0 }, d = { 2.2, 2.7, -0.2, 60, -20, 0 }, i = { -2.0, 2.9, -0.4, -60, -20, 90 }, pd = { 14, 0, 5, -36, -34 }, pi = { -4, 0, -4, -16, -32 }, o = 360 },
	}
	local cae = accion(c, G, 0.72, nil, nil, caida)
	local aterriza = accion(c, G, 0.55, nil, 0.05, {
		{ t = 0, c = { 0, -0.4, 0, -12, 0, 0 }, p = { -18, 0, 0 }, d = { 2.2, 2.25, 0, 70, -26, 0 }, i = { -2.0, 2.4, -0.6, -60, -30, 90 }, pd = { 40, 0, 6, -70, -30 }, pi = { 20, 0, -6, -50, -30 } },
		{ t = 0.15, e = "s", c = { 0, -0.62, 0, -16, 0, 0 }, p = { -24, 0, 0 }, h = { -14, 0, 0 } },
		{ t = 0.55, e = "s", base = true },
	}, { muestra = deClaves(c, G, caida, false, 0.72), largo = 0.72, libre = true })
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { orbes = { creciente, remolino, alzada }, alerta = { alerta } },
		cae = cae, aterriza = aterriza, flota = 0.8,
	}, avanza, lanzado)
end

-- ---------- MOMIA: encorvada, arrastra la pierna y lleva las garras por delante. Al correr se descontrola.
PAPELES.Momia = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.24, 0.14, -4, 8, 4 }, p = { -28, -6, 5 }, h = { -4, -4, 20 },
		dm = { 1.4, 1.85, -1.15, 4, -62, 140 }, cd = { 0.8, -0.3, 0.6 },
		im = { -0.95, 2.55, -1.95, 6, -18, 90 }, ci = { -0.6, -0.8, 0.2 },
		D = { 0.62, 0.45, -24 }, I = { -0.6, -0.35, 8 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 3.4, {
		{ t = 0, e = "c" },
		{ t = 0.9, e = "c", c = { 0.1, -0.28, 0.14, -4, 10, 6 }, h = { -10, 6, 4 }, p = { -30, 0, 2 }, dm = { 1.45, 1.8, -1.05, 4, -68, 140 }, im = { -0.95, 2.45, -1.9, 10, -24, 80 } },
		{ t = 1.7, e = "c", c = { 0, -0.2, 0.12, -3, 4, 0 }, h = { 2, -10, -16 }, p = { -24, -10, -4 }, im = { -0.9, 2.75, -2.0, 0, -8, 100 } },
		{ t = 1.85, e = "s", h = { -12, 8, 28 }, p = { -30, -4, 8 }, im = { -0.9, 2.65, -2.05, 4, -30, 100 } },
		{ t = 2.6, e = "c", c = { -0.08, -0.26, 0.14, -4, 8, -2 }, h = { -6, -6, 14 }, p = { -30, -8, 2 }, dm = { 1.35, 1.9, -1.25, 6, -56, 140 } },
	})
	local camina = marcha(c, G, {
		largo = 0.62, vel = 13 / c.s / 2, apoyo = 0.54, ancho = 0.58, alza = 0.42, bote = 0.11, agacha = -0.02, lado = 0.15,
		cadera = 10, contra = 0.8, cabeza = 7, brazoD = 0.22, brazoI = 0.12, talon = 6, puntilla = 22,
		cojo = { apoyo = 0.36, alza = 0.02, punta = 42, giro = -26 },
	})
	local loca: Pose = unirPose(G, {
		c = { 0, -0.18, -0.2, -12, 0, 0 }, p = { -30, 0, 0 }, h = { 14, 0, 12 }, cd = { 1, -0.4, 0.3 }, ci = { -1, -0.4, 0.3 },
	})
	local corre = marcha(c, loca, {
		largo = 0.46, vel = 13 / c.s, apoyo = 0.32, ancho = 0.5, alza = 0.75, bote = -0.11, agacha = -0.06, lado = 0.12,
		cadera = 16, contra = 1.2, talon = 4, puntilla = 36, centro = 0.1,
		cojo = { apoyo = 0.27, alza = 0.34, punta = 34, giro = -22 },
		extra = function(f: number, q: Pose)
			local s, k = math.sin(f * math.pi * 2), math.cos(f * math.pi * 2)
			q.dm = { 1.3 + 0.2 * k, 3.1 + 0.85 * s, -2.55 - 0.3 * k, 8, 14 + 42 * s, 100 }
			q.im = { -1.3 + 0.2 * k, 3.1 - 0.85 * s, -2.55 + 0.3 * k, -8, 14 - 42 * s, 80 }
			q.h = { 12 + 8 * math.cos(f * math.pi * 4), 10 * s, 12 * k }
		end,
	})

	-- doble zarpazo desde arriba: se arquea aullando y se desploma con las dos garras
	local doble = accion(c, G, 1.3, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0, -0.1, 0.25, 8, 0, 0 }, p = { -4, 0, 0 }, h = { 6, 0, 0 }, dm = { 1.65, 4.2, -0.6, 20, 60, 90 }, im = { -1.55, 4.2, -0.7, -20, 60, 90 }, cd = { 1, -0.2, 0.2 }, ci = { -1, -0.2, 0.2 } },
		{ t = 0.36, e = "s", c = { 0, 0.02, 0.35, 14, 0, 0 }, p = { 18, 0, 0 }, h = { 26, 0, 8 }, dm = { 1.5, 5.2, 0.35, 165, 42, 90 }, im = { -1.4, 5.2, 0.25, -165, 42, 90 } },
		{ t = 0.44, e = "s", p = { 21, 0, 0 }, dm = { 1.5, 5.2, 0.5, 172, 22, 90 }, im = { -1.4, 5.2, 0.4, -172, 22, 90 } },
		{ t = 0.5, e = "a", c = { 0, -0.2, -0.2, -10, 0, 0 }, p = { -18, 0, 0 }, dm = { 1.1, 4.4, -1.9, 0, 30, 90 }, im = { -1.1, 4.4, -1.9, 0, 30, 90 }, I = { -0.6, -0.9, 8, 0.15 } },
		{ t = 0.55, c = { 0, -0.5, -0.55, -16, 0, 0 }, p = { -40, 0, 0 }, h = { -4, 0, 6 }, dm = { 0.75, 2.15, -2.5, -8, -42, 90 }, im = { -0.75, 2.15, -2.5, 8, -42, 90 }, I = { -0.6, -1.15, 8 } },
		{ t = 0.65, e = "g", c = { 0, -0.65, -0.6, -18, 0, 0 }, p = { -46, 0, 0 }, dm = { 0.7, 1.65, -2.3, -10, -60, 90 }, im = { -0.7, 1.65, -2.3, 10, -60, 90 } },
		{ t = 0.9, e = "s", p = { -42, 0, 6 }, h = { -4, 0, 20 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- manotazo de revés: todo el brazo seco, de lado a lado
	local manotazo = accion(c, G, 1.25, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0.05, -0.3, 0.1, -2, -14, 0 }, p = { -22, -24, 0 }, dm = { 2.45, 3.5, -0.3, 92, 25, 90 }, im = { -0.4, 2.7, -1.9, 25, -10, 90 }, cd = { 1, -0.2, 0.3 } },
		{ t = 0.38, e = "s", c = { 0.08, -0.34, 0.2, 0, -20, 0 }, p = { -10, -32, 8 }, h = { -4, 0, 10 }, dm = { 2.4, 4.25, 0.15, 100, 50, 90 }, D = { 0.7, 0.6, -34 } },
		{ t = 0.44, e = "s", p = { -8, -36, 8 }, dm = { 2.35, 4.3, 0.25, 108, 52, 90 } },
		{ t = 0.5, e = "a", c = { 0, -0.4, -0.2, -6, -6, 0 }, p = { -24, -8, 0 }, dm = { 2.0, 3.3, -1.9, 55, 5, 90 }, I = { -0.6, -0.85, 8, 0.14 } },
		{ t = 0.55, c = { -0.05, -0.45, -0.5, -10, 14, 0 }, p = { -30, 20, -4 }, dm = { 0.25, 2.85, -2.55, -12, -6, 90 }, im = { -1.8, 2.4, -0.2, -80, -40, 90 }, I = { -0.6, -1.15, 8 } },
		{ t = 0.66, e = "g", c = { -0.12, -0.45, -0.55, -10, 30, 0 }, p = { -28, 50, -8 }, dm = { -1.45, 2.55, -1.45, -105, -12, 90 } },
		{ t = 0.9, e = "s", p = { -28, 46, -6 }, dm = { -1.45, 2.5, -1.3, -115, -14, 90 } },
		{ t = 1.25, e = "s", base = true },
	})
	-- agarrón: se encoge y salta con los dos brazos a cerrarse
	local agarron = accion(c, G, 1.3, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.55, 0.35, 0, 0, 0 }, p = { -36, 0, 0 }, h = { 4, 0, 12 }, dm = { 1.7, 2.5, -0.3, 60, -10, 90 }, im = { -1.7, 2.5, -0.3, -60, -10, 90 }, cd = { 1, -0.3, 0.6 }, ci = { -1, -0.3, 0.6 } },
		{ t = 0.4, e = "s", c = { 0, -0.7, 0.45, 4, 0, 0 }, p = { -32, 0, 0 }, h = { 10, 0, -10 }, dm = { 2.15, 3.0, 0.1, 82, 10, 90 }, im = { -2.15, 3.0, 0.1, -82, 10, 90 } },
		{ t = 0.44, e = "s", c = { 0, -0.72, 0.47, 4, 0, 0 } },
		{ t = 0.55, c = { 0, -0.35, -0.95, -20, 0, 0 }, p = { -28, 0, 0 }, h = { 2, 0, 4 }, dm = { 0.75, 3.0, -2.75, -8, 4, 90 }, im = { -0.75, 3.0, -2.75, 8, 4, 90 }, D = { 0.7, 0.3, -24, 0, -40 }, I = { -0.6, -1.7, 6 } },
		{ t = 0.64, e = "g", c = { 0, -0.45, -1.05, -22, 0, 0 }, p = { -36, 0, 0 }, dm = { 0.3, 2.8, -2.55, -45, -10, 90 }, im = { -0.3, 2.8, -2.55, 45, -10, 90 } },
		{ t = 0.9, e = "s", c = { 0, -0.5, -1.0, -20, 0, 0 }, h = { -6, 0, 18 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- chillido: se estira de golpe, garras en alto y la cabeza atrás, temblando
	local alerta = accion(c, G, 0.85, 0.36, 0.48, {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, -0.05, 0.2, 14, 0, 0 }, p = { 14, 0, 0 }, h = { 42, 0, -12 }, dm = { 2.2, 4.35, -0.5, 50, 45, -90 }, im = { -2.2, 4.35, -0.5, -50, 45, -90 }, cd = { 1, -0.5, 0 }, ci = { -1, -0.5, 0 } },
		{ t = 0.24, e = "s", h = { 36, 14, 16 }, dm = { 2.3, 4.6, -0.3, 58, 55, -90 }, im = { -2.15, 4.15, -0.65, -48, 36, -90 } },
		{ t = 0.34, e = "s", h = { 40, -14, -16 }, dm = { 2.15, 4.2, -0.65, 48, 36, -90 }, im = { -2.3, 4.6, -0.3, -58, 55, -90 } },
		{ t = 0.48, e = "s", p = { 12, 0, 0 }, h = { 38, 10, 12 }, dm = { 2.3, 4.55, -0.35, 56, 52, -90 }, im = { -2.3, 4.55, -0.35, -56, 52, -90 } },
		{ t = 0.85, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, nil, 90)
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { doble, manotazo, agarron }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, G, loca)
end

-- ---------- CHACAL: sacerdote de Anubis. Erguido y solemne; hace ritual con el báculo.
PAPELES.Chacal = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.06, 0, 0, -8, 0 }, p = { 3, 4, 0 }, h = { 2, 8, 0 },
		d = { 1.85, 2.25, -0.75, 90, 79, 0 }, cd = { 0.6, -0.3, 0.8 },
		i = { -0.5, 2.95, -1.3, 36, 42, -90 }, ci = { -0.8, -0.8, 0.1 },
		D = { 0.52, 0.12, -12 }, I = { -0.5, -0.18, 8 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 4.0, {
		{ t = 0, e = "c" },
		{ t = 1.0, e = "c", c = { 0, -0.09, 0, 0, -8, 0 }, p = { 1, 8, 0 }, h = { -2, 18, 0 }, i = { -0.75, 3.25, -1.3, 14, 58, -90 } },
		{ t = 2.0, e = "c", c = { 0, -0.05, 0, 0, -8, 0 }, p = { 4, 2, 0 }, h = { 4, 0, 0 }, i = { -0.55, 3.45, -1.35, 34, 66, -90 } },
		{ t = 3.0, e = "c", c = { 0, -0.09, 0, 0, -8, 0 }, p = { 1, 2, 0 }, h = { 0, -12, 0 }, i = { -0.3, 3.15, -1.35, 58, 44, -90 } },
	})
	local camina = marcha(c, G, {
		largo = 0.56, vel = 14 / c.s / 2, apoyo = 0.55, ancho = 0.42, alza = 0.3, bote = 0.04, agacha = -0.12,
		cadera = 5, contra = 1.0, talon = 12, puntilla = 24, afuera = 6,
		extra = function(f: number, q: Pose)
			local k = math.cos(f * math.pi * 2)
			q.d = { 1.85, 2.25 + 0.2 * math.max(0, k), -0.78 - 0.42 * k, 90, 80 - 11 * k, 0 } -- el báculo marca el paso
		end,
	})
	local ligero: Pose = unirPose(G, {
		c = { 0, -0.2, -0.12, -14, 0, 0 }, p = { -10, 8, 0 }, h = { 2, 0, 0 }, d = { 0.6, 2.45, -0.95, -62, 40, 0 }, a = 0.75,
		cd = { 1, -0.7, 0.3 }, ci = { -0.6, -1, 0 },
	})
	local corre = marcha(c, ligero, {
		largo = 0.46, vel = 14 / c.s, apoyo = 0.3, ancho = 0.34, alza = 0.8, bote = -0.1, agacha = 0,
		cadera = 10, contra = 1.2, brazoD = 0.16, talon = 4, puntilla = 38, centro = 0.08,
	})

	-- cetro: lo alza con las dos manos y lo adelanta apuntando
	local cetro = accion(c, G, 1.25, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0, -0.1, 0.1, 4, -10, 0 }, p = { 10, -8, 0 }, dm = { 0.6, 4.1, -1.0, 0, 82, -90 }, a = -0.65, cd = { 1, -0.3, 0.2 }, ci = { -1, -0.5, 0.2 } },
		{ t = 0.36, e = "s", c = { 0, -0.05, 0.2, 8, -14, 0 }, p = { 18, -10, 0 }, h = { 14, 0, 0 }, dm = { 0.45, 4.8, -0.35, 180, 72, -90 } },
		{ t = 0.44, e = "s", dm = { 0.45, 4.85, -0.2, 180, 56, -90 } },
		{ t = 0.5, e = "a", c = { 0, -0.25, -0.2, -8, 0, 0 }, p = { -10, 4, 0 }, dm = { 0.4, 3.9, -1.5, 0, 50, -90 } },
		{ t = 0.55, c = { 0, -0.45, -0.45, -14, 8, 0 }, p = { -22, 8, 0 }, h = { -2, 0, 0 }, dm = { 0.3, 2.8, -1.9, 0, 2, -90 }, I = { -0.52, -1.0, 8 }, D = { 0.58, 0.45, -20 } },
		{ t = 0.64, e = "g", c = { 0, -0.48, -0.5, -15, 8, 0 }, dm = { 0.3, 2.75, -2.0, 0, -3, -90 } },
		{ t = 0.9, e = "s", dm = { 0.3, 2.8, -1.95, 0, -1, -90 } },
		{ t = 1.25, e = "s", base = true },
	})
	-- molinete: el báculo da vueltas delante y la mano libre lanza el abanico
	local molinete = accion(c, G, 1.3, 0.46, 0.57, {
		{ t = 0 },
		{ t = 0.08, e = "s", p = { 0, 8, 0 }, dm = { 1.2, 2.9, -1.45, 0, 90, -90 }, i = { -1.3, 2.5, -0.3, -30, -40, 90 } },
		{ t = 0.15, c = { 0, -0.12, 0.06, 0, 5, 0 }, p = { 0, 16, 0 }, dm = { 0.95, 3.1, -1.55, -90, 0, 180 } },
		{ t = 0.22, p = { 0, 22, 0 }, dm = { 0.95, 3.15, -1.6, 0, -90, 90 } },
		{ t = 0.29, c = { 0, -0.2, 0.15, 2, 14, 0 }, dm = { 0.95, 3.15, -1.55, 90, 0, 0 }, i = { -1.1, 2.8, 0.0, -10, 20, -90 } },
		{ t = 0.37, p = { 2, 30, 0 }, dm = { 1.0, 3.2, -1.45, 0, 90, -90 } },
		{ t = 0.46, e = "s", c = { 0, -0.25, 0.22, 4, 20, 0 }, p = { 4, 34, 0 }, h = { 4, 0, 0 }, dm = { 1.7, 3.2, -0.55, 100, 72, 0 }, i = { -1.25, 2.9, 0.05, 0, 40, -90 }, ci = { -0.8, -0.4, 0.6 } },
		{ t = 0.52, e = "a", p = { -6, 4, 0 }, im = { -0.8, 3.1, -2.2, 10, 75, 90 } },
		{ t = 0.57, c = { 0, -0.4, -0.45, -12, -14, 0 }, p = { -14, -28, 0 }, h = { -2, 0, 0 }, dm = { 1.8, 2.85, -0.35, 102, 62, 0 }, im = { -0.2, 3.0, -4.6, 4, 76, 90 }, I = { -0.52, -1.05, 8 }, D = { 0.6, 0.5, -28 } },
		{ t = 0.68, e = "g", c = { 0, -0.44, -0.5, -13, -18, 0 }, p = { -15, -34, 0 }, im = { -0.15, 3.1, -4.6, 0, 66, 90 } },
		{ t = 0.95, e = "s", im = { -0.2, 3.1, -4.4, 0, 70, 90 } },
		{ t = 1.3, e = "s", base = true },
	})
	-- golpe de báculo: lo levanta recto y lo estampa contra el suelo
	local estampa = accion(c, G, 1.25, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.02, 0.05, 2, 0, 0 }, p = { 8, 0, 0 }, h = { 12, 0, 0 }, dm = { 1.05, 4.2, -1.2, 0, 90, -90 }, a = -0.55, cd = { 1, -0.4, 0.2 }, ci = { -1, -0.6, 0.2 } },
		{ t = 0.36, e = "s", c = { 0, 0.02, 0.08, 4, 0, 0 }, p = { 14, 0, 0 }, h = { 18, 0, 0 }, dm = { 1.05, 4.7, -1.05, 0, 90, -90 }, D = { 0.62, 0.2, -16 }, I = { -0.6, -0.3, 14 } },
		{ t = 0.44, e = "s", dm = { 1.05, 4.8, -1.05, 0, 90, -90 } },
		{ t = 0.55, e = "a", c = { 0, -0.55, -0.15, -10, 0, 0 }, p = { -18, 0, 0 }, h = { -4, 0, 0 }, dm = { 1.0, 1.9, -1.55, 0, 89, -90 }, cd = { 1, 0, 0.3 }, ci = { -1, 0, 0.3 }, D = { 0.75, 0.3, -20 }, I = { -0.68, -0.5, 18 } },
		{ t = 0.63, e = "g", c = { 0, -0.66, -0.15, -12, 0, 0 }, dm = { 1.0, 1.83, -1.55, 0, 90, -90 } },
		{ t = 0.9, e = "s", c = { 0, -0.5, -0.1, -9, 0, 0 }, p = { -12, 0, 0 }, h = { 6, 0, 0 } },
		{ t = 1.25, e = "s", base = true },
	})
	-- aullido ritual con el báculo en alto
	local alerta = accion(c, G, 0.85, 0.4, 0.5, {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, 0, 0.2, 8, -6, 0 }, p = { 14, 0, 0 }, h = { 24, 0, 0 }, dm = { 1.45, 3.4, -0.7, 70, 75, 0 }, im = { -1.6, 3.0, -0.8, -50, 10, -90 }, cd = { 1, -0.3, 0.3 } },
		{ t = 0.4, e = "s", c = { 0, 0.02, 0.25, 10, -4, 0 }, p = { 18, 0, 0 }, h = { 38, 0, 5 }, dm = { 1.4, 4.45, -0.45, 80, 82, 0 }, im = { -2.0, 3.6, -0.45, -70, 30, -90 } },
		{ t = 0.5, e = "s", h = { 36, 0, -5 } },
		{ t = 0.85, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, { 90, 40 }, 0)
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { orbes = { cetro, molinete, estampa }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, G, ligero)
end

-- ---------- ESQUELETO: veterano de guerra. El hachón al hombro con desgana; cuando pega, pega con todo.
PAPELES.Esqueleto = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0.1, -0.12, 0, -2, -8, -3 }, p = { -6, 8, 4 }, h = { -4, 6, -9 },
		d = { 0.78, 2.6, -0.62, 172, 56, 90 }, cd = { 0.8, -0.8, 0.2 }, -- el filo de frente: se ve el hacha entera
		i = { -0.72, 2.45, -0.15, 90, -62, 0 }, ci = { -1, 0, 0.3 },
		D = { 0.55, 0.22, -30 }, I = { -0.52, -0.32, 12 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 3.8, {
		{ t = 0, e = "c" },
		-- ladea la calavera, resopla y sopesa el hacha
		{ t = 0.95, e = "c", c = { 0.22, -0.2, 0, -2, -12, -6 }, p = { -11, 14, 6 }, h = { 3, 22, -16 } },
		{ t = 1.9, e = "c", c = { 0.03, -0.06, 0, -2, -4, -1 }, p = { -1, 4, 1 }, h = { -12, -6, -2 }, d = { 0.82, 2.85, -0.62, 168, 64, 90 } },
		{ t = 2.85, e = "c", c = { 0.16, -0.18, 0, -2, -10, -4 }, p = { -10, 8, 6 }, h = { 2, -18, -14 }, d = { 0.76, 2.55, -0.63, 174, 53, 90 } },
	})
	local paseo: Pose = unirPose(G, { c = { 0, -0.12, 0, -4, 0, 0 }, p = { -6, 4, 0 }, h = { -4, 0, -5 }, i = { -0.85, 1.85, -0.15, 0, -85, 0 }, ci = { -0.5, -0.3, 1 } })
	local camina = marcha(c, paseo, {
		largo = 0.66, vel = 14 / c.s / 2, apoyo = 0.55, ancho = 0.56, alza = 0.42, bote = 0.07, agacha = -0.08, lado = 0.11,
		cadera = 10, contra = 1.6, cabeza = 3, brazoI = 0.45, brazoD = 0.04, talon = 14, puntilla = 26, afuera = 10,
	})
	local embiste: Pose = unirPose(G, {
		c = { 0, -0.28, -0.2, -20, 0, 0 }, p = { -18, -14, 0 }, h = { 4, 0, 0 }, d = { 0.62, 3.0, -0.85, 168, 34, 90 }, a = -0.42,
		cd = { 1, -0.6, 0.3 }, ci = { -0.7, -0.9, 0 },
	})
	local corre = marcha(c, embiste, {
		largo = 0.46, vel = 14 / c.s, apoyo = 0.32, ancho = 0.42, alza = 0.75, bote = -0.11, agacha = 0,
		cadera = 12, contra = 1.0, brazoD = 0.08, talon = 4, puntilla = 34, centro = 0.08,
	})

	-- ejecutor: hachazo de arriba abajo con las dos manos
	local ejecutor = accion(c, G, 1.45, 0.52, 0.66, {
		{ t = 0 },
		{ t = 0.16, e = "s", c = { 0, -0.2, 0.05, 0, 0, 0 }, p = { 2, 0, 0 }, dm = { 0.5, 3.6, -0.8, 178, 68, 45 }, a = -0.5, cd = { 1, -0.5, 0.3 }, ci = { -1, -0.5, 0.3 } },
		{ t = 0.4, e = "s", c = { 0, -0.05, 0.25, 10, 0, 0 }, p = { 18, 0, 0 }, h = { 6, 0, 0 }, dm = { 0.18, 4.75, 0.2, 180, 66, 55 }, D = { 0.62, 0.5, -30 }, I = { -0.52, -0.45, 10 } },
		{ t = 0.52, e = "s", c = { 0, -0.02, 0.3, 12, 0, 0 }, p = { 24, 0, 0 }, dm = { 0.18, 4.75, 0.4, 180, 45, 55 } },
		{ t = 0.6, e = "a", c = { 0, -0.3, -0.15, -8, 0, 0 }, p = { -10, 0, 0 }, dm = { 0.12, 4.3, -1.0, 0, 66, 0 } },
		{ t = 0.66, c = { 0, -0.6, -0.45, -16, 0, 0 }, p = { -36, 0, 0 }, h = { -4, 0, 0 }, dm = { 0.12, 2.15, -1.65, 0, -30, 0 }, I = { -0.55, -1.0, 8 }, D = { 0.62, 0.55, -30 } },
		{ t = 0.74, e = "g", c = { 0, -0.72, -0.5, -18, 0, 0 }, p = { -41, 0, 0 }, dm = { 0.12, 2.0, -1.6, 0, -34, 0 } },
		{ t = 1.02, e = "s", c = { 0, -0.62, -0.45, -16, 0, 0 }, p = { -34, 0, 0 } },
		{ t = 1.45, e = "s", base = true },
	})
	-- segador: el tajo horizontal, a la altura del pecho para que la calavera no quede tapada
	local segador = accion(c, G, 1.45, 0.52, 0.66, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0.05, -0.25, 0.05, -4, -20, 0 }, p = { -4, -24, 0 }, dm = { 1.1, 2.7, -0.75, 90, 12, 90 }, a = -0.4, cd = { 1, -0.4, 0.5 }, ci = { -0.4, -1, -0.3 } },
		{ t = 0.42, e = "s", c = { 0.1, -0.35, 0.15, -4, -36, 0 }, p = { -2, -46, 2 }, h = { -6, 0, 0 }, dm = { 1.15, 2.9, 0.15, 146, 14, 90 }, D = { 0.65, 0.55, -45 } },
		{ t = 0.52, e = "s", c = { 0.12, -0.45, 0.2, -3, -42, 0 }, p = { 2, -56, 4 }, h = { -10, 0, 0 }, dm = { 1.15, 2.95, 0.35, 164, 12, 90 } },
		{ t = 0.6, e = "a", c = { 0, -0.35, -0.15, -6, -10, 0 }, p = { -8, -10, 0 }, dm = { 0.95, 2.7, -1.35, 62, 2, 90 }, I = { -0.55, -0.8, 8, 0.14 } },
		{ t = 0.66, c = { -0.05, -0.45, -0.45, -10, 14, 0 }, p = { -14, 18, -3 }, dm = { 0.15, 2.5, -1.7, -8, -3, 90 }, I = { -0.55, -0.95, 8 } },
		{ t = 0.78, e = "g", c = { -0.12, -0.45, -0.5, -10, 32, 0 }, p = { -10, 50, -5 }, dm = { -0.95, 2.55, -1.05, -102, 0, 90 } },
		{ t = 1.02, e = "s", p = { -8, 46, -4 }, dm = { -0.95, 2.5, -0.9, -116, 0, 90 } },
		{ t = 1.45, e = "s", base = true },
	})
	-- molino: vuelta entera con el hacha tendida y remata subiendo
	local molino = accion(c, G, 1.4, 0.44, 0.64, {
		{ t = 0 },
		-- toma vuelo dando una vuelta entera con el hacha tendida
		{ t = 0.14, e = "s", c = { 0.05, -0.3, 0.05, -4, -30, 0 }, p = { -10, -22, 0 }, d = { 1.3, 2.6, 0.2, 110, -8, 90 }, i = { -0.2, 2.8, -0.9, 70, 0, 90 }, D = { 0.6, 0.4, -36 }, o = 30 },
		{ t = 0.29, c = { 0, -0.3, 0, -4, -24, 0 }, p = { -8, -16, 0 }, d = { 2.1, 2.9, 0, 92, -2, 90 }, i = { -1.8, 2.9, 0, -90, 0, 90 }, o = 210, D = { 0.55, 0.4, -20, 0.2 } },
		{ t = 0.44, e = "g", c = { 0.08, -0.55, 0.1, -6, -46, 0 }, p = { -18, -36, 0 }, d = { 1.5, 2.3, 0.35, 125, -28, 90 }, cd = { 1, -0.5, 0 }, i = { -0.2, 2.5, -1.0, 60, -10, 90 }, D = { 0.62, 0.45, -40 }, o = 360 },
		-- y remata subiendo
		{ t = 0.54, e = "a", c = { 0, -0.45, -0.15, -6, -18, 0 }, p = { -16, -10, 0 }, d = { 2.0, 2.4, -0.3, 92, -22, 90 }, o = 360 },
		{ t = 0.64, c = { 0, -0.35, -0.45, -8, 4, 0 }, p = { -12, 6, 0 }, dm = { 0.65, 2.65, -1.75, -2, 2, 90 }, D = { 0.62, 0.4, -24 }, I = { -0.55, -1.0, 8 }, o = 360 },
		{ t = 0.8, e = "g", o = 360, c = { 0, -0.15, -0.4, -2, 18, 0 }, p = { -2, 26, 0 }, h = { 6, 0, 0 }, dm = { -0.75, 3.9, -0.95, -80, 42, 90 } },
		{ t = 1.02, e = "s", o = 360, c = { 0, -0.3, -0.2, -4, -8, 0 }, p = { -6, 4, 0 }, d = { 1.2, 2.8, -0.6, 110, 20, 40 }, i = { -0.75, 2.4, -0.4, 60, -50, 0 }, cd = { 0.8, -0.8, 0.2 } },
		{ t = 1.4, e = "s", base = true, o = 360 },
	})
	-- rugido de guerra: alza el hacha y la estrella contra el suelo
	local alerta = accion(c, G, 0.95, 0.4, 0.5, {
		{ t = 0 },
		{ t = 0.16, e = "s", c = { 0, -0.05, 0.1, 6, 0, 0 }, p = { 12, 0, 0 }, h = { 14, 0, 0 }, dm = { 0.75, 4.4, -0.55, 176, 74, 90 }, i = { -1.6, 3.2, -0.5, -55, 10, -90 }, cd = { 1, -0.2, 0.2 } },
		{ t = 0.36, e = "s", c = { 0, -0.02, 0.15, 8, 0, 0 }, p = { 16, 0, 0 }, dm = { 0.75, 4.55, -0.3, 180, 80, 90 } },
		{ t = 0.5, e = "a", c = { 0, -0.45, -0.05, -10, -8, 0 }, p = { -22, -8, 0 }, h = { 16, 0, 0 }, dm = { 0.95, 2.05, -1.25, 24, -32, 90 }, i = { -1.7, 3.1, -0.5, -70, 20, -90 }, D = { 0.62, 0.4, -34 }, I = { -0.6, -0.55, 18 } },
		{ t = 0.62, e = "s", p = { -12, -8, 0 }, h = { 28, 0, 10 } },
		{ t = 0.72, e = "s", h = { 24, 0, -10 } },
		{ t = 0.95, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, { 95, 15 }, 0, { t = 0.36, e = "s", c = { 0.05, -0.2, 0, -2, -8, 0 }, p = { -4, 6, 0 }, d = { 1.5, 3.1, -0.5, 130, 68, 0 } })
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { ejecutor, segador, molino }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, paseo, embiste)
end

-- ---------- ESCARCHADO: un guardia que salió andando del hielo. Tieso y pesado: camina con el mazo a rastras y, cuando lo alza, se va con él.
PAPELES.Escarchado = function(c: Cuerpo): Papel
	local G: Pose = { -- el mazo recargado en la nieve, a su derecha, y las dos manos en el mango
		c = { -0.05, -0.16, 0.02, -4, 10, -2 }, p = { -10, -10, -3 }, h = { 2, 2, 5 },
		dm = { 0.95, 2.6, -0.85, 40, -24, 0 }, a = -0.55, cd = { 1, -0.3, 0.3 }, ci = { -0.8, -0.8, 0.1 },
		D = { 0.68, 0.3, -26 }, I = { -0.68, -0.34, 10 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 4.8, {
		{ t = 0, e = "c" },
		-- se le va congelando el cuerpo: se dobla, se le cae la cabeza… y se sacude para no volver a quedarse
		{ t = 1.5, e = "c", c = { -0.02, -0.26, 0, -5, 10, -3 }, p = { -18, -10, -5 }, h = { -10, 4, 9 }, dm = { 0.95, 2.45, -0.85, 40, -22, 0 } },
		{ t = 3.0, e = "c", c = { 0.02, -0.34, 0, -6, 9, -4 }, p = { -24, -8, -6 }, h = { -20, 2, 12 }, dm = { 0.95, 2.36, -0.85, 40, -21, 0 } },
		{ t = 3.5, e = "s", c = { -0.06, -0.08, 0.04, -1, 11, -1 }, p = { -2, -14, 0 }, h = { 12, -12, -6 }, dm = { 0.95, 2.75, -0.82, 40, -25, 0 } },
		{ t = 3.95, e = "s", p = { -5, -6, -2 }, h = { 8, 14, 5 } },
	})
	local paseo: Pose = unirPose(G, {
		c = { 0, -0.14, 0, -7, 0, 0 }, p = { -10, -10, 0 }, h = { 2, 8, 0 },
		d = { 1.3, 2.25, 0.3, 158, -37, 0 }, cd = { 0.8, -0.3, 0.8 }, i = { -1.05, 2.0, -0.35, 0, -70, 0 }, ci = { -0.8, -0.5, 0.6 },
	})
	local camina = marcha(c, paseo, {
		largo = 0.9, vel = 11 / c.s / 2, apoyo = 0.58, ancho = 0.62, alza = 0.34, bote = 0.08, agacha = -0.06, lado = 0.17,
		cadera = 8, contra = 1.2, cabeza = 3, brazoI = 0.4, brazoD = 0.03, talon = 12, puntilla = 22, afuera = 10,
		cojo = { lado = -1, apoyo = 0.5, alza = 0.12, punta = 14, giro = 18 }, -- la pierna que se le quedó en el hielo
	})
	local embiste: Pose = unirPose(G, {
		c = { 0, -0.26, -0.2, -18, 0, 0 }, p = { -16, -22, 0 }, h = { 8, 12, 0 },
		dm = { 1.2, 2.4, 0.05, 146, -24.5, 40 }, a = -0.5, cd = { 0.9, -0.4, 0.6 }, ci = { -0.7, -0.9, 0 },
	})
	local corre = marcha(c, embiste, {
		largo = 0.62, vel = 11 / c.s, apoyo = 0.4, ancho = 0.5, alza = 0.55, bote = -0.1, agacha = 0, lado = 0.08,
		cadera = 11, contra = 1.0, brazoD = 0.06, talon = 6, puntilla = 30, centro = 0.06,
	})

	-- mazazo: lo alza con todo el cuerpo, se le va hacia atrás y lo deja caer
	local mazazo = accion(c, G, 1.9, 0.7, 0.85, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.36, 0.08, -6, 8, 0 }, p = { -22, -8, 0 }, h = { 6, 0, 0 }, dm = { 0.9, 2.35, -0.85, 34, -21, 0 } },
		{ t = 0.5, e = "s", c = { 0, -0.1, 0.22, 8, -6, 0 }, p = { 16, -8, 0 }, h = { 6, 4, 0 }, dm = { 0.62, 4.5, -0.1, 170, 62, 0 }, cd = { 1, -0.4, 0.2 }, ci = { -1, -0.5, 0.2 }, D = { 0.7, 0.55, -30 } },
		{ t = 0.7, e = "s", c = { 0, 0.02, 0.32, 13, -6, 0 }, p = { 26, -8, 0 }, dm = { 0.6, 4.7, 0.25, 176, 40, 0 } },
		{ t = 0.78, e = "a", c = { 0, -0.25, -0.1, -6, 0, 0 }, p = { -8, 0, 0 }, dm = { 0.3, 4.4, -1.0, 4, 68, 0 }, I = { -0.68, -0.8, 8, 0.12 } },
		{ t = 0.85, c = { 0, -0.7, -0.5, -16, 0, 0 }, p = { -40, 0, 0 }, h = { 6, 0, 0 }, dm = { 0.12, 2.05, -1.55, 0, -19, 0 }, I = { -0.68, -1.05, 8 }, D = { 0.72, 0.6, -30 } },
		{ t = 0.95, e = "g", c = { 0, -0.82, -0.54, -18, 0, 0 }, p = { -46, 0, 0 }, dm = { 0.12, 1.9, -1.55, 0, -21, 0 } },
		{ t = 1.3, e = "s", c = { 0, -0.76, -0.5, -17, 0, 0 }, p = { -42, 0, 0 }, h = { 24, 0, 0 } },
		{ t = 1.9, e = "s", base = true },
	})
	-- barrida: de lado a lado, y el mazo se lo lleva de paso
	local barrida = accion(c, G, 1.85, 0.68, 0.85, {
		{ t = 0 },
		{ t = 0.24, e = "s", c = { 0.1, -0.3, 0.08, -4, -26, 0 }, p = { -6, -26, 0 }, dm = { 1.3, 2.5, -0.15, 112, -8, 90 }, cd = { 1, -0.4, 0.5 }, ci = { -0.4, -1, -0.3 } },
		{ t = 0.55, e = "s", c = { 0.16, -0.42, 0.2, -3, -42, 0 }, p = { 0, -50, 3 }, h = { -4, 22, 0 }, dm = { 1.2, 2.75, 0.35, 156, 6, 90 }, D = { 0.7, 0.6, -45 } },
		{ t = 0.68, e = "s", c = { 0.18, -0.46, 0.22, -3, -46, 0 }, p = { 2, -56, 4 }, dm = { 1.15, 2.8, 0.45, 168, 8, 90 } },
		{ t = 0.77, e = "a", c = { 0, -0.36, -0.12, -6, -10, 0 }, p = { -8, -10, 0 }, h = { -4, 6, 0 }, dm = { 1.05, 2.6, -1.25, 62, -4, 90 }, I = { -0.68, -0.8, 8, 0.12 } },
		{ t = 0.85, c = { -0.05, -0.46, -0.44, -10, 14, 0 }, p = { -14, 18, -3 }, dm = { 0.2, 2.4, -1.7, -4, -8, 90 }, I = { -0.68, -1.0, 8 } },
		{ t = 1.0, e = "g", c = { -0.14, -0.46, -0.48, -10, 34, 0 }, p = { -10, 54, -5 }, h = { -4, -12, 0 }, dm = { -1.0, 2.5, -1.05, -104, -2, 90 } },
		{ t = 1.28, e = "s", c = { -0.22, -0.52, -0.4, -8, 42, -4 }, p = { -16, 58, -8 }, h = { -8, -20, 0 }, dm = { -1.1, 2.35, -0.85, -122, -14, 90 } },
		{ t = 1.85, e = "s", base = true },
	})
	-- desde abajo: lo trae de atrás rozando la nieve y remata por encima del hombro
	local cucharon = accion(c, G, 1.8, 0.66, 0.85, {
		{ t = 0 },
		{ t = 0.25, e = "s", c = { 0.1, -0.35, 0.1, -6, -22, 0 }, p = { -16, -26, 0 }, h = { 2, 14, 0 }, dm = { 1.25, 2.3, 0.0, 132, -20, 30 }, cd = { 1, -0.3, 0.6 }, ci = { -0.5, -1, -0.2 } },
		{ t = 0.55, e = "s", c = { 0.16, -0.3, 0.25, 0, -36, 0 }, p = { -4, -46, 6 }, h = { 0, 24, 0 }, dm = { 1.25, 2.8, 0.45, 166, 4, 30 }, D = { 0.7, 0.62, -40 } },
		{ t = 0.66, e = "s", c = { 0.18, -0.32, 0.28, 0, -40, 0 }, p = { -2, -52, 7 }, dm = { 1.2, 2.95, 0.5, 172, 10, 30 } },
		{ t = 0.77, e = "a", c = { 0.02, -0.66, -0.1, -10, -8, 0 }, p = { -28, -12, 0 }, h = { 4, 6, 0 }, dm = { 1.0, 1.95, -1.0, 72, -17, 50 }, I = { -0.68, -0.85, 8, 0.08 } },
		{ t = 0.85, c = { -0.04, -0.5, -0.45, -10, 10, 0 }, p = { -20, 14, 0 }, dm = { 0.35, 2.15, -1.8, 4, -4, 50 }, I = { -0.68, -1.05, 8 } },
		{ t = 1.02, e = "g", c = { -0.08, -0.1, -0.36, 2, 28, 0 }, p = { 8, 40, -4 }, h = { 12, -10, 0 }, dm = { -0.75, 4.2, -0.9, -66, 56, 50 }, cd = { 0.6, -0.8, 0 } },
		{ t = 1.25, e = "s", c = { -0.1, -0.06, -0.3, 4, 32, 0 }, p = { 12, 44, -5 }, dm = { -0.8, 4.35, -0.7, -90, 62, 50 } },
		{ t = 1.8, e = "s", base = true },
	})
	-- ¡te vi!: levanta el mazo, lo deja caer en la nieve y ruge
	local alerta = accion(c, G, 1.0, 0.42, 0.5, {
		{ t = 0 },
		{ t = 0.22, e = "s", c = { 0, -0.04, 0.1, 5, 6, 0 }, p = { 10, -6, 0 }, h = { 10, 0, 0 }, dm = { 0.95, 3.3, -0.75, 38, -4, 0 } },
		{ t = 0.42, e = "s", c = { 0, 0, 0.12, 6, 6, 0 }, dm = { 0.95, 3.45, -0.72, 38, 2, 0 } },
		{ t = 0.5, e = "a", c = { 0, -0.42, -0.06, -8, 8, 0 }, p = { -24, -8, 0 }, h = { 14, 0, 0 }, dm = { 0.95, 2.3, -0.92, 40, -21, 0 } },
		{ t = 0.62, e = "s", c = { 0, -0.3, 0, -4, 8, 0 }, p = { -8, -10, 0 }, h = { 28, 0, 9 } },
		{ t = 0.76, e = "s", h = { 26, 0, -9 } },
		{ t = 1.0, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, { 80, -6 }, 0, { t = 0.36, e = "s", c = { 0, -0.3, 0, -3, 6, 0 }, p = { -10, -4, 0 }, d = { 1.4, 2.7, -0.6, 62, -14, 0 } })
	return conEntradas(c, {
		andar = { quieto = quieto, camina = camina, corre = corre },
		gestos = { golpe = { mazazo, barrida, cucharon }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, paseo, embiste)
end

-- ---------- BRUJO: encapuchado de las brasas. Agazapado y siniestro, con las garras siempre tejiendo algo.
PAPELES.Brujo = function(c: Cuerpo): Papel
	local G: Pose = {
		c = { 0, -0.2, 0.05, -4, -12, 0 }, p = { -22, -6, 0 }, h = { -8, 6, -8 },
		d = { 1.65, 2.3, -1.25, 14, 12, -60 }, cd = { 0.9, -0.6, 0.3 },
		i = { -1.35, 3.05, -1.1, -14, 46, 90 }, ci = { -0.9, -0.7, 0.2 },
		D = { 0.7, 0.36, -30 }, I = { -0.66, -0.3, 12 },
	}
	c.guardia = intento(c, G)
	local quieto = bucleDe(c, G, 3.2, {
		{ t = 0, e = "c" },
		{ t = 0.8, e = "c", c = { 0.1, -0.24, 0.05, -4, -10, 2 }, p = { -24, 0, 3 }, h = { -4, 16, 4 }, d = { 1.8, 2.7, -1.15, 24, 34, -40 }, i = { -1.2, 2.75, -1.3, -6, 22, 110 } },
		{ t = 1.6, e = "c", c = { 0, -0.18, 0.08, -4, -12, 0 }, p = { -18, -8, 0 }, h = { -12, 0, -10 }, d = { 1.5, 2.95, -1.35, 2, 48, -80 }, i = { -1.45, 2.6, -1.1, -24, 8, 70 } },
		{ t = 2.4, e = "c", c = { -0.1, -0.23, 0.02, -4, -14, -2 }, p = { -23, -12, -3 }, h = { -6, -18, -4 }, d = { 1.55, 2.4, -1.45, 6, 20, -60 }, i = { -1.5, 3.2, -0.95, -20, 62, 90 } },
	})
	local acecho = marcha(c, G, {
		largo = 0.66, vel = 14 / c.s / 2, apoyo = 0.52, ancho = 0.56, alza = 0.34, bote = 0.05, agacha = -0.04, lado = 0.09,
		cadera = 9, contra = 1.2, talon = 10, puntilla = 26, afuera = 9,
		extra = function(f: number, q: Pose)
			local s, k = math.sin(f * math.pi * 2), math.cos(f * math.pi * 2)
			q.d = { 1.65 + 0.15 * s, 2.45 + 0.35 * s, -1.25 - 0.2 * k, 14, 12 + 30 * s, -60 }
			q.i = { -1.4 + 0.15 * k, 2.9 - 0.35 * s, -1.15 + 0.2 * k, -14, 40 - 30 * s, 90 }
		end,
	})
	local sombra: Pose = unirPose(G, {
		c = { 0, -0.3, -0.24, -26, 0, 0 }, p = { -18, 0, 0 }, h = { 8, 0, 0 }, d = { 2.0, 2.55, 0.85, 148, -26, 90 }, cd = { 0.6, 0.4, 1 },
		i = { -2.0, 2.55, 0.85, -148, -26, 170 }, ci = { -0.6, 0.4, 1 },
	})
	local corre = marcha(c, sombra, {
		largo = 0.46, vel = 14 / c.s, apoyo = 0.3, ancho = 0.34, alza = 0.8, bote = -0.11, agacha = 0,
		cadera = 12, contra = 1.0, brazoD = 0.18, brazoI = 0.18, talon = 4, puntilla = 38, centro = 0.08,
	})

	-- las dos palmas: alza los brazos abiertos juntando la brasa y la arroja cerrando las palmas al frente
	local palmas = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.25, 0.15, 4, -8, 0 }, p = { 8, -8, 0 }, h = { 6, 0, 0 }, dm = { 2.7, 3.3, 0.1, 75, 8, -90 }, im = { -2.7, 3.3, 0.1, -75, 8, -90 }, cd = { 0.6, -1, 0.2 }, ci = { -0.6, -1, 0.2 } },
		{ t = 0.38, e = "s", c = { 0, -0.2, 0.25, 9, -10, 0 }, p = { 16, -10, 0 }, h = { -8, 0, 0 }, dm = { 2.35, 4.7, 0.15, 70, 55, -90 }, im = { -2.35, 4.7, 0.15, -70, 55, -90 }, D = { 0.78, 0.55, -45 }, I = { -0.66, -0.6, 0 } },
		{ t = 0.44, e = "s", p = { 19, -10, 0 }, dm = { 2.45, 4.75, 0.3, 80, 55, -90 }, im = { -2.45, 4.75, 0.3, -80, 55, -90 } },
		{ t = 0.55, e = "a", c = { 0, -0.45, -0.55, -12, 6, 0 }, p = { -20, 6, 0 }, h = { -4, 0, 0 }, dm = { 0.42, 3.05, -4.8, -4, 62, 90 }, im = { -0.42, 3.05, -4.8, 4, 62, 90 }, cd = { 1, -0.8, 0 }, ci = { -1, -0.8, 0 }, I = { -0.66, -1.2, 8 }, D = { 0.75, 0.55, -30, 0, -25 } },
		{ t = 0.63, e = "g", c = { 0, -0.5, -0.66, -14, 8, 0 }, p = { -22, 8, 0 }, dm = { 0.4, 3.1, -4.8, -4, 70, 90 }, im = { -0.4, 3.1, -4.8, 4, 70, 90 } },
		{ t = 0.88, e = "s", dm = { 0.45, 3.1, -4.5, -4, 72, 90 }, im = { -0.45, 3.1, -4.5, 4, 72, 90 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- lanzamiento: la brasa por encima del hombro, con todo el cuerpo
	local lanzamiento = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.18, e = "s", c = { 0.05, -0.3, 0.15, 0, -30, 0 }, p = { -4, -30, 0 }, dm = { 1.9, 3.6, 0.1, 110, 30, 0 }, im = { -0.6, 3.1, -1.9, 0, 10, 90 } },
		{ t = 0.36, e = "s", c = { 0.1, -0.25, 0.25, 4, -40, 0 }, p = { 10, -44, 6 }, h = { -4, 0, 0 }, dm = { 1.75, 4.7, 0.6, 150, 30, 0 }, cd = { 1, -0.3, 0.2 }, im = { -0.5, 3.25, -2.0, 0, 10, 90 }, I = { -0.66, -0.7, 0, 0.1 }, D = { 0.72, 0.5, -40 } },
		{ t = 0.44, e = "s", p = { 12, -48, 6 }, dm = { 1.7, 4.75, 0.72, 160, 24, 0 } },
		{ t = 0.5, e = "a", c = { 0, -0.35, -0.2, -6, -8, 0 }, p = { -12, -6, 0 }, dm = { 1.2, 4.5, -1.2, 0, 42, 90 }, I = { -0.66, -1.0, 8, 0.12 } },
		{ t = 0.55, c = { -0.05, -0.55, -0.6, -12, 16, 0 }, p = { -30, 22, -4 }, dm = { 0.7, 3.2, -4.8, -2, 0, 90 }, im = { -1.8, 2.7, 0.1, -90, -10, 90 }, I = { -0.66, -1.3, 8 } },
		{ t = 0.67, e = "g", c = { -0.1, -0.62, -0.65, -13, 24, 0 }, p = { -34, 42, -6 }, dm = { -0.55, 1.95, -1.8, -42, -50, 90 } },
		{ t = 0.88, e = "s", p = { -32, 40, -6 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- zarpas cruzadas: se encoge abrazando la brasa y la arroja abriéndose
	local zarpas = accion(c, G, 1.2, 0.44, 0.55, {
		{ t = 0 },
		{ t = 0.2, e = "s", c = { 0, -0.35, 0.1, -2, 0, 0 }, p = { -24, 0, 0 }, h = { -12, 0, 0 }, dm = { -0.45, 3.0, -1.65, -60, 30, 45 }, im = { 0.45, 3.2, -1.55, 60, 30, 135 }, cd = { 1, -0.5, -0.2 }, ci = { -1, -0.5, -0.2 } },
		{ t = 0.38, e = "s", c = { 0, -0.55, 0.22, 0, 0, 0 }, p = { -34, 0, 0 }, h = { -16, 0, 0 }, dm = { -0.55, 2.7, -1.4, -80, 42, 45 }, im = { 0.55, 2.9, -1.35, 80, 42, 135 }, D = { 0.8, 0.45, -35 }, I = { -0.75, -0.4, 20 } },
		{ t = 0.44, e = "s", p = { -36, 0, 0 } },
		{ t = 0.55, e = "a", c = { 0, -0.25, -0.35, -6, 0, 0 }, p = { -4, 0, 0 }, h = { 2, 0, 0 }, dm = { 0.85, 2.85, -2.35, 8, 8, -90 }, im = { -0.85, 2.85, -2.35, -8, 8, -90 }, cd = { 0.8, -1, 0 }, ci = { -0.8, -1, 0 }, I = { -0.66, -0.9, 10 } },
		{ t = 0.67, e = "g", c = { 0, -0.08, -0.4, -2, 0, 0 }, p = { 16, 0, 0 }, h = { 14, 0, 0 }, dm = { 2.35, 3.55, -0.9, 72, 22, -90 }, im = { -2.35, 3.55, -0.9, -72, 22, -90 } },
		{ t = 0.88, e = "s", dm = { 2.3, 3.6, -0.6, 85, 26, -90 }, im = { -2.3, 3.6, -0.6, -85, 26, -90 } },
		{ t = 1.2, e = "s", base = true },
	})
	-- suelo ardiendo: junta las brasas, alza los brazos temblando y estampa las manos en la tierra
	local suelo = accion(c, G, 1.75, 0.88, 1.0, {
		{ t = 0 },
		{ t = 0.22, e = "s", c = { 0, -0.5, 0.05, -4, 0, 0 }, p = { -30, 0, 0 }, h = { -12, 0, 0 }, dm = { 0.65, 2.0, -1.7, -20, -20, -90 }, im = { -0.65, 2.0, -1.7, 20, -20, -90 }, D = { 0.8, 0.3, -30 }, I = { -0.8, -0.35, 24 } },
		{ t = 0.5, e = "s", c = { 0, -0.1, 0.1, 2, 0, 0 }, p = { 4, 0, 0 }, h = { 8, 0, 0 }, dm = { 1.5, 3.9, -1.2, 20, 50, -90 }, im = { -1.5, 3.9, -1.2, -20, 50, -90 }, cd = { 1, -0.6, 0 }, ci = { -1, -0.6, 0 } },
		{ t = 0.68, e = "s", c = { 0, 0.05, 0.15, 8, 0, 0 }, p = { 18, 0, 0 }, h = { 24, 0, 0 }, dm = { 1.15, 5.15, -0.35, 10, 80, -90 }, im = { -1.15, 5.15, -0.35, -10, 80, -90 } },
		{ t = 0.73, e = "s", h = { 24, 10, 6 }, dm = { 1.3, 5.2, -0.3, 16, 78, -90 }, im = { -1.0, 5.05, -0.4, -6, 82, -90 } },
		{ t = 0.78, e = "s", h = { 24, -10, -6 }, dm = { 1.0, 5.05, -0.4, 6, 82, -90 }, im = { -1.3, 5.2, -0.3, -16, 78, -90 } },
		{ t = 0.83, e = "s", h = { 24, 8, 4 }, dm = { 1.3, 5.2, -0.3, 16, 78, -90 }, im = { -1.0, 5.05, -0.4, -6, 82, -90 } },
		{ t = 0.88, e = "s", c = { 0, 0.08, 0.18, 10, 0, 0 }, p = { 22, 0, 0 }, h = { 26, 0, 0 }, dm = { 1.05, 5.2, -0.2, 8, 84, -90 }, im = { -1.05, 5.2, -0.2, -8, 84, -90 } },
		{ t = 1.0, e = "A", c = { 0, -0.85, -0.4, -12, 0, 0 }, p = { -46, 0, 0 }, h = { 4, 0, 0 }, dm = { 1.35, 0.5, -3.1, 4, -60, 90 }, im = { -1.35, 0.5, -3.1, -4, -60, 90 }, cd = { 1, 0.3, 0 }, ci = { -1, 0.3, 0 }, D = { 0.95, 0.3, -38 }, I = { -0.9, -0.65, 28 } },
		{ t = 1.1, e = "g", c = { 0, -0.95, -0.42, -13, 0, 0 }, p = { -52, 0, 0 }, h = { 14, 0, 0 } },
		{ t = 1.36, e = "s", c = { 0, -0.88, -0.38, -12, 0, 0 }, p = { -47, 0, 0 }, h = { 18, 0, 0 } },
		{ t = 1.75, e = "s", base = true },
	})
	-- carcajada: abre los brazos, echa atrás la cabeza y se sacude
	local alerta = accion(c, G, 0.85, 0.36, 0.5, {
		{ t = 0 },
		{ t = 0.15, e = "s", c = { 0, -0.05, 0.2, 10, 0, 0 }, p = { 12, 0, 0 }, h = { 24, 0, -10 }, dm = { 2.3, 3.6, -0.5, 60, 30, -90 }, im = { -2.3, 3.8, -0.4, -60, 40, -90 }, cd = { 0.7, -1, 0 }, ci = { -0.7, -1, 0 } },
		{ t = 0.24, e = "s", p = { 3, 0, 0 }, h = { 16, 0, 9 } },
		{ t = 0.33, e = "s", p = { 15, 0, 0 }, h = { 28, 0, -9 } },
		{ t = 0.42, e = "s", p = { 5, 0, 0 }, h = { 18, 0, 7 } },
		{ t = 0.5, e = "s", p = { 14, 0, 0 }, h = { 28, 0, -5 } },
		{ t = 0.85, e = "s", base = true },
	})
	local cae, aterriza = caidas(c, G, nil, -90)
	return conEntradas(c, {
		andar = { quieto = quieto, camina = acecho, corre = corre },
		gestos = { orbes = { palmas, lanzamiento, zarpas }, suelo = { suelo }, alerta = { alerta } },
		cae = cae, aterriza = aterriza,
	}, G, sombra)
end

local hechos: { [string]: Papel } = {}
local paraFieras: Fieras.Taller = { -- sus movimientos los va haciendo el mismo ayudante
	encargar = function(clip: Clip, hacer: () -> ())
		porHacer[clip] = hacer
		table.insert(cola, clip)
	end,
	descanso = descanso,
}
local function preparar(tipo: string, juntas: { Titere.Junta }, piezas: { Titere.Pieza }): Papel?
	local nuevo: Papel
	if Fieras.sabe(tipo) then
		local cuerpo = Fieras.medir(juntas, piezas)
		if not cuerpo then
			return nil
		end
		nuevo = Fieras.papel(tipo, cuerpo, paraFieras)
	else
		local hacer, cuerpo = PAPELES[tipo], medir(juntas, piezas)
		if not hacer or not cuerpo then
			return nil
		end
		nuevo = hacer(cuerpo)
	end
	listo(nuevo.andar.quieto)
	listo(nuevo.andar.camina)
	local corre = nuevo.andar.corre
	if corre then
		listo(corre)
	end
	hechos[tipo] = nuevo
	return nuevo
end

-- ---------- el ayudante: hace los cálculos sin trabar la pantalla
local RATO = 0.004 -- segundos por cuadro
local encargos: { { turno: number, hacer: () -> () } } = {} -- los tipos que alguien está esperando van antes que los movimientos sueltos
local desde = 0
local function rato()
	if os.clock() - desde > RATO then
		respira = nil -- lo que corra mientras tanto no debe esperar a nadie
		task.wait()
		desde = os.clock()
		respira = rato
	end
end
task.spawn(function()
	while true do
		local cual = 1
		for i, x in encargos do
			if x.turno < encargos[cual].turno then
				cual = i
			end
		end
		local encargo = table.remove(encargos, cual)
		local clip = if encargo then nil else table.remove(cola)
		if encargo or clip then
			respira = rato
			local bien, por = pcall(function()
				rato()
				if encargo then
					encargo.hacer()
				elseif clip then
					listo(clip)
				end
			end)
			respira = nil
			if not bien then
				warn(`[reparto] {por}`)
			end
		else
			task.wait(0.1)
			desde = os.clock()
		end
	end
end)

-- Deja listo un tipo de enemigo antes de mostrarlo. Espera a que quede, sin trabar la pantalla. Primero los de menor `turno`.
function Actores.calentar(tipo: string, juntas: { Titere.Junta }, piezas: { Titere.Pieza }, turno: number)
	if hechos[tipo] or not (PAPELES[tipo] or Fieras.sabe(tipo)) then
		return
	end
	local acabo = false
	table.insert(encargos, { turno = turno, hacer = function()
		local bien, por = pcall(preparar, tipo, juntas, piezas)
		acabo = true
		if not bien then
			error(por, 0)
		end
	end })
	repeat
		task.wait()
	until acabo
end
function Actores.preparado(tipo: string): boolean
	return hechos[tipo] ~= nil
end

function Actores.nuevo(tipo: string, juntas: { Titere.Junta }, piezas: { Titere.Pieza }, alto: number, turno: number): Actor?
	local papel = hechos[tipo] or preparar(tipo, juntas, piezas)
	if not papel then
		return nil
	end
	local t = Titere.nuevo(juntas, piezas, alto, papel.andar)
	t.reloj = turno * 0.73 -- que no respiren todos a la vez
	t.fiera = papel.fiera == true
	return { t = t, papel = papel, turnos = {}, cayendo = false, fase = turno * 1.7, reloj = 0, pega = 0, hasta = 0, velocidad = 0, brazos = {}, frenados = {} }
end

-- Calcula de una vez lo que falte (para las pruebas; en el juego se hace solo, de a poco).
function Actores.prepararTodo()
	while #cola > 0 do
		listo(table.remove(cola) :: Clip)
	end
end

-- El servidor avisó: `real` segundos después cae el golpe. `cual`: de sus maneras de hacerlo, ésa; si no dice, se van turnando.
function Actores.gesto(a: Actor, gesto: string, real: number, cual: number?)
	local lista = a.papel.gestos[gesto]
	if not lista or a.cayendo then
		return
	end
	local i = if cual then cual - 1 else a.turnos[gesto] or 0
	a.turnos[gesto] = i + 1
	local x = lista[i % #lista + 1]
	-- si viene corriendo (o paseando) usa la versión que arranca desde esa postura
	local andar, s, otro = a.t.andar, a.t.escala, nil :: Clip?
	local vC, corre, v = (andar.camina.vel or 5) * s, andar.corre, a.velocidad
	if corre and v > (vC * 1.25 + (corre.vel or 12) * s * 0.85) / 2 then
		otro = if a.papel.desdeCorrer then (a.papel.desdeCorrer :: { [Clip]: Clip })[x] else nil
	end
	if not otro and v > vC * 0.3 then
		otro = if a.papel.desdeCaminar then (a.papel.desdeCaminar :: { [Clip]: Clip })[x] else nil
	end
	local c = listo(otro or x)
	Titere.hacer(a.t, c, real, 0.14)
	local golpe = c.golpe
	if golpe and (gesto == "golpe" or gesto == "orbes") then
		a.pega, a.hasta = a.reloj + real - math.min(golpe - (c.carga or golpe * 0.7), real * 0.45) - 0.03, a.reloj + real + 0.12
	end
end

-- Al pasar de quieto a andar o a correr, la mezcla de dos posturas casi opuestas puede voltear una mano en un solo
-- cuadro. Sin un gesto en marcha, si una parte del brazo pide girar (respecto al pecho) más rápido que TOPE, cosa a la
-- que ningún paso llega, se le alcanza a LENTO: el cambio se ve seguido y los pasos no se tocan. Las dos, por segundo.
local TOPE = math.rad(900)
local LENTO = math.rad(720)
local BRAZOS: { [string]: boolean } = {
	RightShoulder = true, RightElbow = true, RightWrist = true, LeftShoulder = true, LeftElbow = true, LeftWrist = true,
}

local function diferencia(a: CFrame, b: CFrame): number
	local traza = a.RightVector:Dot(b.RightVector) + a.UpVector:Dot(b.UpVector) + a.LookVector:Dot(b.LookVector)
	return math.acos(math.clamp((traza - 1) / 2, -1, 1))
end

-- `desde`: cuántos lugares tenía la lista antes de las piezas de este cuerpo
local function suavizar(a: Actor, dt: number, cfs: { CFrame }, desde: number)
	local t = a.t
	local marcos = t.marcos
	local nuevos: { [string]: CFrame } = {}
	for _, j in t.juntas do
		local padre, marco = marcos[j.padre], marcos[j.hijo]
		local movido = nuevos[j.padre]
		if BRAZOS[j.nombre] then
			local pecho = marcos.UpperTorso.Rotation
			local ahora, antes = pecho:ToObjectSpace(marco.Rotation), a.brazos[j.nombre]
			local frenado = false
			if antes and not t.accion then
				local g = diferencia(antes, ahora)
				if g > (if a.frenados[j.nombre] then LENTO else TOPE) * dt then
					ahora, frenado = antes:Lerp(ahora, LENTO * dt / g), true
				end
			end
			a.brazos[j.nombre], a.frenados[j.nombre] = ahora, frenado
			if frenado or movido then
				-- la articulación sigue donde la deja la parte de arriba; sólo cambia hacia dónde apunta esta
				local pivote = padre:PointToObjectSpace((marco * j.vuelta:Inverse()).Position)
				local nuevo = CFrame.new((movido or padre) * pivote) * pecho * ahora * j.vuelta
				nuevos[j.hijo] = nuevo
				-- un gesto que empiece ahora tiene que salir de lo que se está viendo
				local giro = (movido or padre).Rotation:ToObjectSpace(nuevo.Rotation)
				t.postura[j.nombre] = CFrame.new(t.postura[j.nombre].Position) * giro
			end
		elseif movido then
			nuevos[j.hijo] = movido * padre:ToObjectSpace(marco) -- lo que va prendido del brazo lo sigue
		end
	end
	for i, z in t.piezas do
		local marco = nuevos[z.de]
		if marco then
			cfs[desde + i] = marco * z.base
		end
	end
	for nombre, marco in nuevos do
		marcos[nombre] = marco
	end
end

-- `centro`: el del cuerpo (como lo lleva el servidor). `arriba`: cuánto está por encima de donde se para (lo mandaron a volar).
function Actores.paso(a: Actor, centro: CFrame, arriba: number, velocidad: number, dt: number, partes: { BasePart }, cfs: { CFrame })
	local t, papel = a.t, a.papel
	a.reloj += dt
	a.velocidad = velocidad
	local suelo = centro * CFrame.new(0, -t.alto / 2, 0)
	if papel.flota then
		suelo *= CFrame.new(0, papel.flota + math.sin(a.reloj * 2 + a.fase) * 0.22, 0)
	end
	if arriba > 0.8 and not a.cayendo then
		a.cayendo = true
		Titere.hacer(t, listo(papel.cae), nil, 0.06, 1, true)
	elseif a.cayendo and arriba < 0.3 then
		a.cayendo = false
		Titere.hacer(t, listo(papel.aterriza), nil, 0.06)
	end
	Titere.paso(t, suelo, velocidad, dt, partes, cfs)
	if not t.fiera then
		suavizar(a, math.min(dt, 0.1), cfs, #cfs - #t.piezas)
	end
end

return Actores
