--!strict
-- La serpiente emplumada cuando crece. Va sobre un camino como un tren sobre su vía: su cuerpo pasa exactamente por donde pasó la cabeza.
-- Quien la usa (Poderes/Serpiente) traza el camino y dice, en cada cuadro, a cuántos studs de su inicio va la nuca.
local Vfx = require(script.Parent:WaitForChild("Vfx"))

local Sierpe = {}

local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BISAGRA = V(0, -0.375, -0.25) -- de la nuca a la quijada
local PASO = 0.8 -- cada cuántos studs se guarda un punto del camino
local GUARDADA = CFrame.new(0, -60, 0)
-- Sus medidas a tamaño 1: lo que avanza un tramo del cuerpo (mide más: se enciman un poco, que en las curvas no se le vea la unión), la cola
-- con su penacho, y de la nuca a la punta del hocico.
Sierpe.TRAMO, Sierpe.COLA, Sierpe.HOCICO = 2.7, 8.25, 5.5
local TRAMO, COLA, HOCICO = Sierpe.TRAMO, Sierpe.COLA, Sierpe.HOCICO

local function suave(f: number): number
	local x = math.clamp(f, 0, 1)
	return x * x * (3 - 2 * x)
end
local function sirve(p: Vector3): boolean -- (un tramposo en una posición imposible)
	return p.X == p.X and p.Y == p.Y and p.Z == p.Z and p.Magnitude < 1e5
end
-- El lomo, sin lo que tenga de hacia adelante.
local function derecho(lomo: Vector3, rumbo: Vector3): Vector3?
	local x = lomo - rumbo * lomo:Dot(rumbo)
	return if x.Magnitude > 0.05 then x.Unit else nil
end

-- ===== El camino =====
export type Camino = { p: { Vector3 }, lomo: { Vector3 }, s: { number }, total: number }

local function agrega(c: Camino, p: Vector3, lomo: Vector3?)
	local n = #c.p
	if not sirve(p) then
		return
	end
	if n == 0 then
		c.p[1], c.lomo[1], c.s[1] = p, lomo or ARRIBA, 0
		return
	end
	local va = p - c.p[n]
	local largo = va.Magnitude
	if largo < 0.05 then
		return
	end
	local rumbo = va / largo
	-- el lomo viaja con la curva sin torcerse; si la curva se voltea de golpe, queda hacia de donde venía
	local da = derecho(lomo or c.lomo[n], rumbo) or derecho(c.lomo[n], rumbo) or derecho(ARRIBA, rumbo) or derecho(V(0, 0, 1), rumbo) or ARRIBA
	if n == 1 then
		c.lomo[1] = da
	end
	c.p[n + 1], c.lomo[n + 1], c.s[n + 1] = p, da, c.s[n] + largo
	c.total = c.s[n + 1]
end

-- Una curva suave que pasa por esos puntos. `lomo`: hacia dónde da su lomo al salir (de ahí viaja con la curva), o uno por cada punto.
function Sierpe.traza(nudos: { Vector3 }, lomo: (Vector3 | { Vector3 })?): Camino
	local c: Camino = { p = {}, lomo = {}, s = {}, total = 0 }
	local n = #nudos
	local uno: Vector3?, varios: { Vector3 }? = nil, nil
	if typeof(lomo) == "Vector3" then
		uno = lomo
	elseif lomo then
		varios = lomo :: { Vector3 }
	end
	agrega(c, nudos[1], if varios then varios[1] else uno)
	for i = 1, n - 1 do
		local b, d = nudos[i], nudos[i + 1]
		local a = nudos[i - 1] or b * 2 - d
		local e = nudos[i + 2] or d * 2 - b
		-- Catmull-Rom con los tiempos según la distancia: no hace rizos entre dos puntos cercanos
		local t1 = math.max(0.1, math.sqrt((b - a).Magnitude))
		local t2 = t1 + math.max(0.1, math.sqrt((d - b).Magnitude))
		local t3 = t2 + math.max(0.1, math.sqrt((e - d).Magnitude))
		local pasos = math.clamp(math.ceil((d - b).Magnitude / PASO), 1, 120)
		for j = 1, pasos do
			local f = j / pasos
			local t = t1 + (t2 - t1) * f
			local a1, a2, a3 = a:Lerp(b, t / t1), b:Lerp(d, f), d:Lerp(e, (t - t2) / (t3 - t2))
			local b1, b2 = a1:Lerp(a2, t / t2), a2:Lerp(a3, (t - t1) / (t3 - t1))
			agrega(c, b1:Lerp(b2, f), if varios then varios[i]:Lerp(varios[i + 1], suave(f)) else nil)
		end
	end
	if #c.p < 2 then
		agrega(c, (c.p[1] or Vector3.zero) + ARRIBA)
	end
	if #c.p < 2 then -- (ni un punto servía)
		agrega(c, Vector3.zero)
		agrega(c, ARRIBA)
	end
	return c
end
-- Le agrega un punto al final, si ya va más adelante: para ir detrás de alguien.
function Sierpe.alarga(c: Camino, p: Vector3)
	local fin = c.p[#c.p]
	if (p - fin).Magnitude > 0.3 then
		agrega(c, p)
	end
end
-- El lugar a `s` studs de su inicio, hacia dónde va ahí y hacia dónde da el lomo. Antes y después del camino sigue derecho.
function Sierpe.en(c: Camino, s: number): (Vector3, Vector3, Vector3)
	local a, b = 1, #c.p
	while b - a > 1 do
		local m = (a + b) // 2
		if c.s[m] <= s then
			a = m
		else
			b = m
		end
	end
	local va, largo = c.p[b] - c.p[a], c.s[b] - c.s[a]
	local f = (s - c.s[a]) / largo
	return c.p[a] + va * f, va / largo, c.lomo[a]:Lerp(c.lomo[b], math.clamp(f, 0, 1))
end
-- A cuántos studs del inicio pasa más cerca de `p`.
function Sierpe.cerca(c: Camino, p: Vector3): number
	local cual, mejor = 0, math.huge
	for i, x in c.p do
		local d = (x - p).Magnitude
		if d < mejor then
			cual, mejor = c.s[i], d
		end
	end
	return cual
end

-- ===== La serpiente =====
export type Figura = {
	tramos: number, -- de cuántos tramos es su cuerpo
	roja: boolean?, -- la guacamaya, la del Rework II
	tinte: Color3?, velo: Color3?, claro: number?, -- como en Vfx.cuerpo (sin velo se ve tal como se esculpió)
}
export type Modo = {
	nace: number?, delgada: number?, -- los primeros `nace` studs del camino va engordando, desde esa parte de su grueso (0 a 1)
	hunde: number?, -- y en los últimos `hunde` studs adelgaza hasta desaparecer
	ve: Vector3?, cuanto: number?, -- la cabeza voltea a ver ese punto, tanto así (0 a 1)
}
export type Serpiente = {
	tramos: number,
	largo: (k: number) -> number, -- de la nuca a la punta de la cola
	poner: (c: Camino, s: number, k: number, abre: number, modo: Modo?) -> (),
	nuca: () -> (CFrame?, number), -- dónde va su cabeza y de qué tamaño (nil: no se ve)
	quitar: () -> (),
}
type Pieza = { t: { Vfx.Trozo }, fuera: boolean }
local NADA: Modo = {}

function Sierpe.nueva(op: Figura): Serpiente
	local a, o = if op.roja then "Roja" else "", if op.roja then "Rojo" else ""
	local function pieza(nombre: string): Pieza
		return { t = Vfx.cuerpo(nombre, nil, op.tinte, op.velo, op.claro or 0.94), fuera = false }
	end
	local cabeza, boca, cola = pieza("SerpienteCabeza" .. a), pieza("SerpienteMandibula" .. a), pieza("SerpienteCola" .. a)
	local tramos: { Pieza } = {}
	for i = 1, op.tramos do
		tramos[i] = pieza("SerpienteTramo" .. o)
	end
	local ultima: CFrame?, suK = nil, 0

	local function pon(x: Pieza, cf: CFrame, k: Vector3)
		if k.X < 0.02 then
			if not x.fuera then
				x.fuera = true
				Vfx.colocar(x.t, GUARDADA, Vector3.one * 0.05)
			end
			return
		end
		x.fuera = false
		Vfx.llevar(x.t, cf, k)
	end
	local function mira(p: Vector3, va: Vector3, rumbo: Vector3, lomo: Vector3): CFrame
		local hacia = if va.Magnitude > 0.05 then va.Unit else rumbo
		return CFrame.lookAlong(p, hacia, derecho(lomo, hacia) or derecho(ARRIBA, hacia) or V(0, 0, 1))
	end

	return {
		tramos = op.tramos,
		largo = function(k: number): number
			return (op.tramos * TRAMO + COLA) * k
		end,
		poner = function(c: Camino, s: number, k: number, abre: number, modo: Modo?)
			local m = modo or NADA
			local nace, delgada, hunde = m.nace or 0, m.delgada or 0, m.hunde or 0
			local function grueso(x: number): number
				if x < 0 or x > c.total then
					return 0
				end
				local f = if nace > 0 then delgada + (1 - delgada) * suave(x / nace) else 1
				return if hunde > 0 then f * suave((c.total - x) / hunde) else f
			end
			-- la cabeza ve hacia donde va a pasar su hocico
			local p, rumbo, lomo = Sierpe.en(c, s)
			local g = grueso(s) * k
			local va = Sierpe.en(c, s + HOCICO * math.max(g, 0.2)) - p
			local ve, cuanto = m.ve, m.cuanto or 0
			if ve and cuanto > 0 and va.Magnitude > 0.05 and (ve - p).Magnitude > 1 then
				va = va.Unit:Lerp((ve - p).Unit, cuanto)
			end
			local cf = mira(p, va, rumbo, lomo)
			local entera = Vector3.one * g
			pon(cabeza, cf * A(abre * 0.2, 0, 0), entera)
			pon(boca, cf * CFrame.new(BISAGRA * g) * A(-abre * 0.5, 0, 0), entera)
			ultima, suK = if g >= 0.02 then cf else nil, g
			-- el cuerpo, cada tramo entre dos puntos del camino; adelgaza sin acortarse, que no se separe
			local antes = p
			for i, t in tramos do
				local s2 = s - i * TRAMO * k
				local atras, r2, l2 = Sierpe.en(c, s2)
				local g2 = grueso(s2 + TRAMO * k / 2) * k
				local gorda = if i % 2 == 0 then 1.03 else 1 -- encimados y del mismo grueso, sus caras parpadearían
				pon(t, mira((antes + atras) / 2, antes - atras, r2, l2), V(g2 * gorda, g2 * gorda, k))
				antes = atras
			end
			local s3 = s - op.tramos * TRAMO * k
			local _, r3, l3 = Sierpe.en(c, s3)
			pon(cola, mira(antes, antes - Sierpe.en(c, s3 - COLA * k * 0.7), r3, l3), Vector3.one * grueso(s3) * k)
		end,
		nuca = function(): (CFrame?, number)
			return ultima, suK
		end,
		quitar = function()
			for _, x in tramos do
				Vfx.quita(x.t)
			end
			for _, x in { cabeza, boca, cola } do
				Vfx.quita(x.t)
			end
		end,
	}
end

return Sierpe
