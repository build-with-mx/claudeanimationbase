--!strict
-- El Dios Olvidado: una estatua sentada que flota, con seis manos sueltas, tres caras y un disco a la espalda.
-- No tiene brazos ni piernas: todo lo dice con las manos, con la cara que da al frente y con lo que lleva alrededor. Por eso cada
-- mano va por su cuenta, con resorte y en el mundo (si él se desliza, las manos y el manto llegan un momento después), y el
-- guion sólo dice dónde quiere cada una. El cuerpo de mármol casi no se mueve: pesa, y cuando gira la cabeza para de golpe.
-- Dos reglas: la reliquia del jefe que recuerda sube a su mano alta y ahí se enciende (así se lee qué viene), y, ya con el
-- eclipse, la sombra de cada mano repite lo que hizo la mano un momento después, más abajo.
-- Las medidas van en studs como se esculpió (30 de alto), desde su centro en el piso; su frente es -Z y su derecha +X.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))
local Dibujo = require(Raiz:WaitForChild("Dibujo"))
local Cine = require(Raiz:WaitForChild("Cine"))
local Divino = require(Raiz:WaitForChild("Divino"))
local Formas = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Formas"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local V, C3 = Vector3.new, Color3.fromHex
local gira, tramo, claves, Curva, mezclar = Marioneta.gira, Marioneta.tramo, Marioneta.claves, Marioneta.Curva, Marioneta.mezclar
local resorte = Marioneta.resorte
local CERO, ARRIBA = Vector3.zero, V(0, 1, 0)
local rad, clamp, sin, cos, exp = math.rad, math.clamp, math.sin, math.cos, math.exp
local AZAR = Dibujo.azar
local QUIETO = CFrame.identity

local APAGADA, BLANCA, ROJA = C3("#2A2A33"), C3("#FFFFFF"), C3("#F0202E")
local MARMOL: Pixel.Colores = { C3("#F2E6D0"), C3("#CFC2AC"), C3("#9C9486"), C3("#6A655E") }
local LUZ, SOMBRA = "DIVINO", "ECLIPSE"
local ECO = 0.8 -- lo que tarda la sombra en repetir a su mano

-- dónde quedan algunas cosas en la escultura
local HOMBROS = V(0, 17, -1.5) -- desde aquí se abre y se cierra el abanico de manos
local PALMA = V(0, 2.1, -2.2) -- sobre la palma de la mano alta (dedos hacia -Z, palma hacia +Y): ahí lleva la reliquia
local ESTRELLA_FUERA = V(0, 3.6, -10) -- donde queda su estrella cuando se le sale del pecho
local BOCA = V(0, 18.6, -6)
local OJO_TRISTE_A, OJO_TRISTE_B = V(-6.2, 21.2, -3.2), V(-6.2, 21.2, 0.8)
local TELAS = { "Regazo", "MantoMedio", "MantoBajo" }
local TELA_SIGUE, TELA_HZ, TELA_PLIEGA, TELA_LADEA = { 0.8, 0.5, 0.22 }, { 2.6, 1.9, 1.4 }, { 0.45, 0.8, 1.1 }, { 0.3, 0.15, 0.05 }
local PELDANOS: { { n: string, va: Vector3, giro: Vector3, ritmo: number } } = {
	{ n = "Peldano1", va = V(1.7, 0.5, -0.4), giro = V(4, 20, -5), ritmo = 0.9 },
	{ n = "Peldano2", va = V(-2.1, 1.1, -1.1), giro = V(-6, -28, 7), ritmo = 1.3 },
	{ n = "Peldano3", va = V(0.9, 0.5, -2.3), giro = V(5, 42, 4), ritmo = 1.1 },
}
-- Las reliquias, en el orden en que dan la vuelta; con qué recuerdo sube cada una y de qué color truena.
local RELIQUIAS = {
	{ n = "Cubo", gesto = "bloques", tono = "TURQUESA" }, { n = "Mascara", gesto = "mirada", tono = "ARENA" }, { n = "Espada", gesto = "filo", tono = "ALBA" },
	{ n = "Engrane", gesto = "rueda", tono = "CELESTE" }, { n = "Pluma", gesto = "constelacion", tono = "LUMBRE" }, { n = "Jade", gesto = "semilla", tono = "JADE" },
}
local DE_GESTO: { [string]: number } = {}
for i, r in RELIQUIAS do
	DE_GESTO[r.gesto] = i
end

local function plano(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function unidad(v: Vector3, si: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else si
end
local function vibra(t: number, cuanto: number, apaga: number, ritmo: number): number
	return if t <= 0 then 0 else cuanto * exp(-t * apaga) * sin(t * ritmo)
end
local function pon(C: Canales, nombre: string, valor: any, w: number)
	C[nombre] = if w >= 1 then valor elseif w <= 0 then C[nombre] else mezclar(C[nombre], valor, w)
end
local function mas(C: Canales, nombre: string, valor: any)
	C[nombre] += valor
end
-- Una mano suelta y su sombra. `c`: su canal (dónde la quiere el guion, visto desde su centro); lo demás es dónde anda de verdad.
type Mano = {
	c: string, n: string, s: string, kh: string, kt: string, ks: string, kw: string, i: number, lado: number, fila: number,
	casa: Vector3, casaS: Vector3, inv: CFrame, rot: CFrame, en: CFrame, rotS: CFrame, enS: CFrame,
	hist: { CFrame }, cuando: { number }, va: number, -- lo que hizo hace un momento: de ahí copia su sombra
}
type Reliquia = { n: string, junta: string, brillo: string, tono: string, a0: number, casa: Vector3, en: CFrame, fija: CFrame?, talla: number, b: number }
type Luz = { p: BasePart, base: Color3, q: number }
type Vivo = { poner: (Vector3, Vector3, number) -> (), quitar: () -> (), tono: string, visto: number }
type Paso = { de: number, a: number, t0: number, dur: number }
type Saeta = { inicio: number, dur: number, dir: Vector3, sombra: boolean, mano: string, ya: boolean }
type Suyo = {
	raiz: Instance?, busca: number, k: number, pv: { [string]: Vector3 }, de: { [string]: { BasePart } }, claras: { [BasePart]: number }, ocultas: { [string]: boolean },
	luz: { [string]: Luz }, manos: { Mano }, mano: { [string]: Mano }, reliquias: { Reliquia }, reliquia: number,
	despierto: boolean, visto: number, vela: number, antes: Vector3, vel: Vector3, cuadro: number, dt: number,
	pasos: { [string]: Paso }, parpadea: number, parpado: number, gesto1: number, gestoT: number, yaw: number,
	angA: number, angL: number, nx: number, ny: number, orb: number, marco: CFrame?, noche: number,
	torso: CFrame, disco: Vector3, encoge: { [string]: number }, estrella: Vector3, cabeza: CFrame, relFija: CFrame?, relTalla: number,
	vivos: { [string]: Vivo }, latido: number, vigila: boolean, muriendo: boolean, cambiando: boolean, sinMascara: boolean,
	mascara: CFrame?, plantada: boolean, revisa: number, mira: number, saetas: { Saeta }, nace: number, estrellaBaja: number, lunaD: CFrame, lunaI: CFrame, hacia: Vector3,
}

local CLAVES = { "AD", "MD", "BD", "AI", "MI", "BI" }
local NOMBRES = { "AltaD", "MediaD", "BajaD", "AltaI", "MediaI", "BajaI" }
-- Cómo se esculpió cada mano (con su antebrazo: miden 10.8 y giran por la mitad): hacia dónde van los dedos y hacia dónde da la palma.
-- Son dos manos repetidas: la abierta (alta derecha, baja derecha, media izquierda) y la de dos dedos (las otras tres).
local DEDOS = { V(0.27, 0.92, -0.27), V(-0.41, -0.6, -0.69), V(0.25, -0.46, -0.85), V(-0.2, 0.96, -0.18), V(0.12, 0.54, -0.83), V(-0.26, -0.96, -0.13) }
local PALMAS = { V(-0.24, -0.21, -0.95), V(0.25, -0.8, 0.54), V(-0.04, 0.88, -0.48), V(0.22, -0.13, -0.97), V(0.12, -0.84, -0.53), V(0.35, 0.03, -0.94) }
local PUNTA = 5 -- de donde gira a la punta de los dedos

local function nuevo(j: Jefe): Suyo
	local k = j.k
	local pv: { [string]: Vector3 } = setmetatable({}, { __index = function() return CERO end }) :: any
	for n, p in j.pivotes do
		pv[n] = p / k
	end
	local manos: { Mano }, mano: { [string]: Mano } = {}, {}
	for i, c in CLAVES do
		local n = NOMBRES[i]
		local m: Mano = {
			c = c, n = "Mano" .. n, s = "Sombra" .. n, kh = "h" .. c, kt = "t" .. c, ks = "S" .. c, kw = "w" .. c, i = i, lado = if i <= 3 then 1 else -1, fila = (i - 1) % 3 + 1,
			casa = pv["Mano" .. n], casaS = pv["Sombra" .. n], inv = CFrame.lookAt(CERO, DEDOS[i], PALMAS[i]):Inverse(), rot = QUIETO, en = QUIETO, rotS = QUIETO, enS = QUIETO,
			hist = table.create(48, QUIETO), cuando = table.create(48, -100), va = 0,
		}
		manos[i], mano[c] = m, m
	end
	local reliquias: { Reliquia } = {}
	for i, r in RELIQUIAS do
		local p = pv["Reliquia" .. r.n]
		reliquias[i] = { n = r.n, junta = "Reliquia" .. r.n, brillo = "Brillo" .. r.n, tono = r.tono, a0 = math.atan2(p.X, -p.Z), casa = p, en = QUIETO, fija = nil, talla = 1, b = 0 }
	end
	local e: Suyo = {
		raiz = nil, busca = 0, k = k, pv = pv, de = {}, claras = {}, ocultas = {}, luz = {}, manos = manos, mano = mano, reliquias = reliquias, reliquia = 0,
		despierto = false, visto = -99, vela = 0, antes = CERO, vel = CERO, cuadro = 0, dt = 0.016,
		pasos = {}, parpadea = 5, parpado = -9, gesto1 = 3, gestoT = -9, yaw = 0,
		angA = 0, angL = 0, nx = 0, ny = 0, orb = 0, marco = nil, noche = 0,
		torso = QUIETO, disco = CERO, encoge = {}, estrella = CERO, cabeza = QUIETO, relFija = nil, relTalla = 1,
		vivos = {}, latido = 0, vigila = false, muriendo = false, cambiando = false, sinMascara = false,
		mascara = nil, plantada = false, revisa = 0, mira = 0, saetas = {}, nace = 1, estrellaBaja = 0, lunaD = QUIETO, lunaI = QUIETO, hacia = V(0, 3, -24),
	}
	for _, z in j.piezas do
		local lista = e.de[z.de] or {}
		e.de[z.de] = lista
		table.insert(lista, z.p)
		e.claras[z.p] = z.p.Transparency
		if z.p.Material == Enum.Material.Neon then
			e.luz[z.p.Name] = { p = z.p, base = z.p.Color, q = -1 }
		end
	end
	return e
end

-- ===== Luces y piezas =====
-- `b`: 0 apagada, 1 como es, más de 1 hacia el blanco. `rojo`: cuánto se tiñe (los puños de la palmada). Sólo se pinta si cambia.
local function pinta(e: Suyo, nombre: string, b: number, rojo: number?)
	local g = e.luz[nombre]
	if not g then
		return
	end
	local r = rojo or 0
	local q = math.floor(clamp(b, 0, 2) * 16 + 0.5) + math.floor(r * 6 + 0.5) * 100
	if g.q ~= q then
		g.q = q
		local base = g.base:Lerp(ROJA, r)
		g.p.Color = if b <= 1 then APAGADA:Lerp(base, math.max(b, 0)) else base:Lerp(BLANCA, math.min(b - 1, 1))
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
-- Un punto del mundo, visto desde su centro en el piso (en studs de la escultura).
local function aqui(j: Jefe, p: Vector3): Vector3
	local q: Vector3 = j.suelo:PointToObjectSpace(p) / j.k
	return q
end
local function S_local(j: Jefe, v: Vector3): Vector3
	local q: Vector3 = j.suelo:VectorToObjectSpace(v)
	return q
end
local function alMundo(j: Jefe, p: Vector3): Vector3
	return j.suelo * (p * j.k)
end

-- ===== Lo que tiene vivo ===== : luz que se junta, hilos, lágrimas. Se pide en cada cuadro; lo que un cuadro no se pide, se quita.
local function quitarVivo(e: Suyo)
	for _, x in e.vivos do
		x.quitar()
	end
	table.clear(e.vivos)
end
local function vivo(e: Suyo, clave: string, que: string, tono: string): Vivo
	local viejo = e.vivos[clave]
	if viejo and viejo.tono == tono then
		viejo.visto = e.cuadro
		return viejo
	end
	if viejo then
		viejo.quitar()
	end
	local x: Vivo
	if que == "hilo" then
		local h = Divino.hilo(tono)
		x = { poner = h.poner, quitar = h.quitar, tono = tono, visto = e.cuadro }
	else
		local c = if que == "llora" then Divino.llora(tono) else Divino.carga(tono)
		x = { poner = function(pos: Vector3, _: Vector3, f: number) c.poner(pos, f) end, quitar = c.quitar, tono = tono, visto = e.cuadro }
	end
	e.vivos[clave] = x
	return x
end
local function carga(e: Suyo, clave: string, tono: string, pos: Vector3, f: number)
	vivo(e, clave, "carga", tono).poner(pos, pos, f)
end
local function hilo(e: Suyo, clave: string, tono: string, de: Vector3, a: Vector3, f: number)
	vivo(e, clave, "hilo", tono).poner(de, a, f)
end
local function llora(e: Suyo, clave: string, tono: string, ojo: Vector3, f: number)
	vivo(e, clave, "llora", tono).poner(ojo, ojo, f)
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

-- Gira como la piedra: no sigue de corrido, da un paso, para en seco y espera.
local function piedra(e: Suyo, clave: string, quiere: number, umbral: number, tarda: number, t: number): number
	local x = e.pasos[clave]
	if not x then
		x = { de = quiere, a = quiere, t0 = -9, dur = tarda }
		e.pasos[clave] = x
	end
	if math.abs(quiere - x.a) > umbral and t - x.t0 > x.dur + 0.45 then
		x.de, x.a, x.t0, x.dur = x.a, quiere, t, tarda
	end
	local u = tramo(t, x.t0, x.t0 + x.dur)
	return x.de + (x.a - x.de) * u * u + vibra(t - x.t0 - x.dur, (x.a - x.de) * 0.05, 14, 40)
end

-- Cómo girar una mano para que sus dedos vayan hacia `dedos` y su palma dé hacia `palma` (visto desde su centro).
local function apunta(e: Suyo, c: string, dedos: Vector3, palma: Vector3): CFrame
	return CFrame.lookAt(CERO, dedos, palma) * e.mano[c].inv
end
local function puesta(e: Suyo, c: string, x: number, y: number, z: number, dedos: Vector3, palma: Vector3): CFrame
	return CFrame.new(x, y, z) * apunta(e, c, dedos, palma)
end

-- ===== Dormido ===== : la estatua antes de que entre nadie. Las manos juntas de dos en dos frente al pecho, sentado en el piso, las
-- reliquias en fila a sus pies. `wB`, `wM`, `wA`: cuánto de eso tiene cada par de manos (bajas, medias, altas).
local IZQ, DER, ABAJO, FRENTE = V(-1, 0, 0), V(1, 0, 0), V(0, -1, 0), V(0, 0, -1)
local function dormida(e: Suyo, c: string): CFrame
	if c == "AD" then -- palma con palma, frente al pecho
		return puesta(e, c, 1.5, 13.4, -7.2, V(-0.12, 1, 0), IZQ)
	elseif c == "AI" then
		return puesta(e, c, -1.5, 13.4, -7.2, V(0.12, 1, 0), DER)
	elseif c == "MD" then -- una sobre otra, sobre el vientre
		return puesta(e, c, 3.4, 8.9, -8.6, V(-1, 0.06, 0), ABAJO)
	elseif c == "MI" then
		return puesta(e, c, -3.4, 7.9, -8.8, V(1, 0.06, 0), ABAJO)
	elseif c == "BD" then -- en cuenco, sobre el regazo
		return puesta(e, c, 3.2, 4.4, -10.6, V(-1, 0, -0.1), ARRIBA)
	end
	return puesta(e, c, -3.2, 5.4, -10.4, V(1, 0, -0.1), ARRIBA)
end
local function dormido(j: Jefe, C: Canales, w: number, wB: number, wM: number, wA: number, wR: number)
	local e: Suyo = j.propio
	if w <= 0 and wB <= 0 and wM <= 0 and wA <= 0 and wR <= 0 then
		return
	end
	local t = j.reloj
	pon(C, "sube", -1.5, w)
	pon(C, "plie", 1, w)
	pon(C, "tx", -3, w)
	pon(C, "tz", 0, w)
	pon(C, "cx", -7, w)
	pon(C, "cy", 0, w)
	pon(C, "cz", 0, w)
	pon(C, "ojos", 0, w)
	pon(C, "pecho", 0.12, w)
	pon(C, "luzDisco", 0.15, w)
	pon(C, "anillo", 0, w)
	pon(C, "lunaV", 0, w)
	pon(C, "nucB", 0.25 + 0.2 * math.max(0, sin(t * 1.3)) ^ 6, w) -- apenas late
	pon(C, "nucGira", 0.08, w)
	pon(C, "desorden", 0, w)
	pon(C, "orbita", 0, wR)
	pon(C, "fila", 1, wR)
	for _, m in e.manos do
		local x = if m.fila == 1 then wA elseif m.fila == 2 then wM else wB
		pon(C, m.c, dormida(e, m.c), x)
		pon(C, m.kh, 3, x)
	end
end

-- ===== Lo de siempre ===== : llena todos los canales. Respira, mira a quien pelea, cada mano en lo suyo.
local function reposo(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	e.dt = dt
	e.cuadro += 1
	e.relFija, e.relTalla, e.mascara = nil, 1, nil
	for _, r in e.reliquias do
		r.fija, r.talla, r.b = nil, 1, 0
	end
	vigilar(j, e)
	if j.gesto then
		e.visto = j.reloj
	end
	-- sin que el servidor lo diga también cuenta como despierto mientras esté peleando (quien llega a media pelea, los bancos de prueba)
	e.despierto = dice(j, e, "Despierto") == true or j.reloj - e.visto < 20 or j.muerto
	e.vela = clamp(e.vela + (if e.despierto then dt / (if j.gesto then 0.3 else 0.9) else -dt / 1.8), 0, 1)
	local t, furia = j.reloj, j.fase == 2
	local S = j.suelo
	-- cuánto se desliza, visto desde él
	local paso = S.Position - e.antes
	e.antes = S.Position
	local vl = if paso.Magnitude > 30 * e.k then CERO else S:VectorToObjectSpace(paso) / (math.max(dt, 1e-3) * e.k)
	e.vel = e.vel:Lerp(vl, 1 - exp(-8 * dt))
	local anda = clamp(e.vel.Magnitude / 9, 0, 1.4)
	local ritmo = if furia then 1.35 else 1
	local resp = sin(t * 1.571 * ritmo)

	C.sube, C.tor, C.plie = 0.5 * resp, CERO, 0
	-- pesa: al deslizarse se inclina hacia donde va
	C.tx, C.ty, C.tz = 0.7 * resp + clamp(e.vel.Z * 0.6, -6, 6), 0, clamp(-e.vel.X * 0.6, -6, 6)

	-- mira a quien pelea: primero la mano que señala, luego la cabeza, a pasos de piedra
	local giro, baja, hacia = 0, -3, V(0, 3, -24)
	local vista = j.vista
	if vista then
		hacia = aqui(j, vista)
		local lejos = math.max(V(hacia.X, 0, hacia.Z).Magnitude, 6)
		giro = clamp(math.deg(math.atan2(-hacia.X, -hacia.Z)), -40, 40)
		baja = clamp(-math.deg(math.atan2(18, lejos)) * 0.45, -10, 6)
	end
	e.mira, e.hacia = giro, hacia
	C.cy, C.cx, C.cz, C.cara = piedra(e, "cy", giro, 7, 0.42, t), piedra(e, "cx", baja, 3, 0.5, t) + 0.5 * resp, 0, 0
	C.ojos, C.pecho, C.luzDisco, C.rojo = 1, 0.8 + 0.2 * resp, 0.9 + 0.1 * sin(t * 0.7), 0
	C.anillo, C.lunaV, C.lunaAbre, C.aro, C.vuelan = (if furia then -40 else 20), -8, (if furia then 1 else 0), 0, 0
	C.nuc, C.nucB, C.nucT, C.nucGira = 0, 0.85 + 0.3 * math.max(0, sin(t * 2.4 * ritmo)) ^ 4, 1, 1
	C.desorden = 1 - clamp(anda * 2.5, 0, 1)
	C.toma, C.relB, C.orbita, C.fila = 0, 0, 1, 0
	C.abanico, C.mascara, C.discoCae, C.lunaSuelta, C.lunaTalla = 1, 1, 0, 0, 1
	C.nace, C.tumbaD, C.tumbaI, C.relCae = 1, 0, 0, 0

	-- parpadea (los ojos de las palmas también)
	e.parpadea -= dt
	if e.parpadea <= 0 then
		e.parpadea, e.parpado = AZAR:NextNumber(8, 10), t
	end
	if t - e.parpado < 0.13 then
		C.ojos = 0
	end

	-- las manos: un abanico que respira en ola, y cada una con su manía
	local ab: number = j.canal.abanico or 1
	e.gesto1 -= dt
	if e.gesto1 <= 0 then
		e.gesto1, e.gestoT = AZAR:NextNumber(5, 8), t
	end
	local ademan = t - e.gestoT -- de vez en cuando la mano alta aprieta el aire, como probando
	for _, m in e.manos do
		local ola = sin((t - 0.35 * m.i) * 1.571 * ritmo)
		local p = HOMBROS + (m.casa - HOMBROS) * (ab * (1 + 0.03 * ola)) + V(0, 0.45 * ola, 0)
		local r = QUIETO
		local c = m.c
		if c == "AD" then -- la que aprieta la reliquia
			local a = if ademan < 1.2 then sin(ademan / 1.2 * math.pi) else 0
			r = gira(-14 * a + 2 * ola, 6 * sin(t * 0.5), -4 + 3 * ola)
			p += V(0, -0.6 * a, -0.8 * a)
		elseif c == "MD" then -- la que señala: sigue a quien pelea antes que la cabeza
			local d = unidad(hacia + V(0, 3, 0) - p, FRENTE)
			local va: Vector3 = resorte(j, "senala", V(clamp(d.X, -0.5, 0.8), clamp(d.Y, -0.6, 0.1), math.min(d.Z, -0.5)), 1.5, 0.7, dt)
			r = apunta(e, c, va.Unit, ABAJO)
		elseif c == "BD" then -- la que ofrece
			r = gira(4 * ola, 0, 5 * sin(t * 0.8))
			p += V(0, 0.35 * sin(t * 0.8), 0)
		elseif c == "AI" then -- la que bendice: lleva el compás
			local golpe = (t * ritmo) % 2
			local baja2 = if golpe < 0.5 then sin(golpe * 2 * math.pi) ^ 2 else 0
			r = gira(-9 * baja2, -6, 3 * ola)
			p += V(0, -0.5 * baja2, 0)
		elseif c == "MI" then -- la que agarra: le da vueltas a la muñeca
			r = gira(0, 6 * sin(t * 0.6), 12 * sin(t * 0.9))
		else -- la que dibuja en el piso
			p += V(1.1 * sin(t * 0.9), 0.3 * sin(t * 1.8), 1.3 * sin(t * 1.8))
			r = gira(8 * cos(t * 1.8), 0, -7 * cos(t * 0.9))
		end
		C[c], C[m.kh], C[m.kt] = CFrame.new(p) * r, 2.2, 1
		C[m.ks], C[m.kw] = CFrame.new(m.casaS), 0
	end

	local w = 1 - Curva.suave(e.vela)
	dormido(j, C, w, w, w, w, w)
end

-- ===== De canales a postura =====
local function armar(j: Jefe, C: Canales, dt: number)
	local e: Suyo = j.propio
	local k, pv, S, t = e.k, e.pv, j.suelo, j.reloj
	local furia = j.fase == 2
	local SR = S.Rotation
	e.noche = clamp(e.noche + (if furia then dt else -dt) / 1.2, 0, 1)

	-- las saetas van aparte de lo que esté haciendo: una mano libre señala, junta luz y dispara con retroceso
	for i = #e.saetas, 1, -1 do
		local x = e.saetas[i]
		local ts = t - x.inicio - x.dur
		if ts > 0.6 then
			table.remove(e.saetas, i)
			continue
		end
		local m = e.mano[x.mano]
		local dl: Vector3 = S:VectorToObjectSpace(x.dir)
		local w = Curva.suave(tramo(ts, -x.dur, -x.dur + 0.3)) * (1 - Curva.suave(tramo(ts, 0.25, 0.6)))
		local recula = if ts >= 0 then exp(-ts * 7) else -0.25 * tramo(ts, -0.25, 0) -- antes de soltar se adelanta un poco
		local p = V(dl.X * 9.5, if x.sombra then 3.4 else 6.6, dl.Z * 9.5) - dl * (3.2 * recula) + V(0, 0.9 * math.max(recula, 0), 0)
		local cf = CFrame.new(p) * apunta(e, x.mano, (dl + V(0, -0.06 + 0.3 * math.max(recula, 0), 0)).Unit, ABAJO)
		local tono = if x.sombra then SOMBRA else LUZ
		if x.sombra then
			local ya: number = C[m.kw]
			C[m.ks], C[m.kw] = (if ya > 0 then (C[m.ks] :: CFrame):Lerp(cf, w) else cf), math.max(ya, w)
		else
			C[m.c], C[m.kh] = (C[m.c] :: CFrame):Lerp(cf, w), 10
		end
		local punta = S * ((p + dl * PUNTA) * k)
		if ts < 0 then
			carga(e, "saeta" .. x.mano .. tono, tono, punta, tramo(ts, -x.dur, -0.05))
		elseif not x.ya then
			x.ya = true
			Divino.toque(punta, 0.45, tono)
		end
	end

	-- el cuerpo de mármol
	local sube: number, tor: Vector3 = C.sube, C.tor
	local oT = tor + V(0, sube, 0)
	local poseT = CFrame.new(oT * k) * gira(C.tx, C.ty, C.tz)
	j.pose.Torso = poseT
	local Tm = S * CFrame.new(pv.Torso * k) * poseT -- donde gira el torso, en el mundo
	e.torso = Tm
	local yaw: number = C.cy + 90 * C.cara
	j.pose.Cabeza = gira(C.cx, yaw, C.cz)
	e.cabeza = Tm * CFrame.new((pv.Cabeza - pv.Torso) * k) * j.pose.Cabeza
	if e.mascara then
		j.libre.Mascara = e.mascara
	end
	-- los aretes: péndulos que se quedan atrás cuando gira la cabeza o se desliza
	local vy = clamp((yaw - e.yaw) / math.max(dt, 1e-3), -400, 400)
	e.yaw = yaw
	local pz: number = resorte(j, "areteZ", clamp(vy * 0.07 - e.vel.X * 1.6, -32, 32), 1.25, 0.16, dt)
	local px: number = resorte(j, "areteX", clamp(-e.vel.Z * 1.6 - math.abs(vy) * 0.03, -28, 28), 1.1, 0.2, dt)
	j.pose.AreteD = gira(px, 0, pz + 5 * sin(t * 1.3))
	j.pose.AreteI = gira(px, 0, pz + 5 * sin(t * 1.3 + 1.2))

	-- el manto: tres pisos en acordeón; cada uno sigue al de arriba con retraso y rebota
	local plie: number = C.plie
	for i, n in TELAS do
		local f = TELA_SIGUE[i]
		local meta = S * ((pv[n] + V(tor.X * f, sube * f - plie * TELA_PLIEGA[i], tor.Z * f)) * k)
		local w: Vector3 = resorte(j, n, meta, TELA_HZ[i], 0.4, dt)
		local d = w - meta
		if d.Magnitude > 3.2 * k then -- no se despega del cuerpo
			w = meta + d.Unit * 3.2 * k
			Marioneta.fijar(j, n, w, CERO)
		end
		j.libre[n] = CFrame.new(w) * SR * gira(C.tx * TELA_LADEA[i], 0, C.tz * TELA_LADEA[i])
	end
	-- los peldaños: en fila mientras avanza; al parar se desacomodan y flotan
	local des: number = resorte(j, "desorden", C.desorden, 1.1, 0.5, dt)
	for _, x in PELDANOS do
		local a = t * x.ritmo
		j.pose[x.n] = CFrame.new((x.va * des + V(0, 0.22 * sin(a) * des, 0)) * k) * gira(x.giro.X * des + 3 * sin(a * 0.7) * des, x.giro.Y * des, x.giro.Z * des)
	end

	-- el disco va por su cuenta: llega un segundo después y gira solo
	local dMeta = Tm * ((pv.Disco - pv.Torso) * k) + V(0, 0.4 * sin((t - 1) * 1.571) * k, 0)
	local dw: Vector3 = resorte(j, "Disco", dMeta, 1.05, 0.55, dt)
	local dd = dw - dMeta
	if dd.Magnitude > 3 * k then
		dw = dMeta + dd.Unit * 3 * k
		Marioneta.fijar(j, "Disco", dw, CERO)
	end
	local cae: number = C.discoCae
	local disco = CFrame.new(dw + V(0, -2.2 * cae * k, 0)) * SR * gira(C.tx * 0.5 + 9 * cae, C.ty * 0.6, C.tz * 0.5 + 13 * cae)
	j.libre.Disco = disco
	e.disco = disco.Position
	e.angA = (e.angA + C.anillo * dt) % 360
	j.pose.AnilloMedio = gira(0, 0, e.angA)
	local abre: number = C.lunaAbre
	e.angL = (e.angL + C.lunaV * (1 - abre) * dt) % 360
	local junta = if e.angL > 180 then e.angL - 360 else e.angL
	local vaiven = 2 * sin(t * 1.1)
	for lado = -1, 1, 2 do
		local n = if lado > 0 then "LunaD" else "LunaI"
		local tumba: number = if lado > 0 then C.tumbaD else C.tumbaI
		local pose = CFrame.new(lado * ((4.75 + 0.6 * sin(t * 0.9)) * abre + 3 * tumba) * k, -2.5 * tumba * k, 0) * gira(0, 0, junta * (1 - abre) - lado * ((16 + vaiven) * abre + 34 * tumba))
		pinta(e, n .. "_luz", C.luzDisco + 1.2 * tumba)
		local suelta: number = C.lunaSuelta
		if suelta > 0 then -- anda fuera del disco: la rueda acostada, las medias lunas que cruzan la plaza
			local suya = disco * CFrame.new((pv[n] - pv.Disco) * k) * pose
			j.libre[n] = suya:Lerp(if lado > 0 then e.lunaD else e.lunaI, suelta)
			j.tallas[n] = 1 + (C.lunaTalla - 1) * suelta
		else
			j.pose[n] = pose
			j.tallas[n] = 1
		end
	end

	-- la estrella del pecho: adentro gira despacio; cuando se le sale, baja y tiembla
	local sale: number = C.nuc
	local adentro = Tm * ((pv.Nucleo - pv.Torso) * k)
	local afuera = S * ((ESTRELLA_FUERA + V(0.18 * sin(t * 31), 0.35 * sin(t * 2.2) + 0.15 * sin(t * 37), 0.18 * sin(t * 43)) * (1 - e.estrellaBaja) - V(0, 2.9 * e.estrellaBaja, 0)) * k)
	local pn = adentro:Lerp(afuera, sale) + V(0, 3 * sin(math.pi * clamp(sale, 0, 1)) * k, 0)
	local giraN: number = C.nucGira
	e.ny += 40 * giraN * dt
	e.nx += 25 * giraN * dt
	j.libre.Nucleo = CFrame.new(pn) * SR * gira(e.nx, e.ny, 0)
	j.tallas.Nucleo = C.nucT
	e.estrella = pn

	-- las manos: cada una llega a donde se le pide con su propio resorte, en el mundo
	local ojos: number, rojo: number = C.ojos, C.rojo
	for _, m in e.manos do
		local cf: CFrame = C[m.c]
		local hz: number = C[m.kh]
		local w: Vector3 = resorte(j, m.c, S * (cf.Position * k), hz, if hz > 5 then 0.85 else 0.5, dt)
		m.rot = m.rot:Lerp(cf.Rotation, 1 - exp(-hz * 4 * dt))
		m.en = CFrame.new(w) * SR * m.rot
		j.libre[m.n] = m.en
		j.tallas[m.n] = C[m.kt]
		pinta(e, m.n .. "_luz", ojos, if m.fila == 2 then rojo else 0)
		-- lo que hizo, para su sombra
		if t - m.cuando[m.va + 1] > 0.03 then
			m.va = (m.va + 1) % 48
			m.hist[m.va + 1], m.cuando[m.va + 1] = cf, t
		end
	end
	-- las sombras de las manos: lo mismo que su mano hace un momento, más abajo y más aplastado
	if furia or e.cambiando then
		for _, m in e.manos do
			local i = m.va
			for _ = 1, 47 do -- la muestra de hace `ECO` segundos
				if m.cuando[i + 1] <= t - ECO then
					break
				end
				i = (i - 1) % 48
			end
			local antes = m.hist[i + 1]
			local d = antes.Position - m.casa
			local eco = CFrame.new(m.casaS + V(d.X * 1.1, d.Y * 0.6, d.Z)) * antes.Rotation
			local w: number = C[m.kw]
			local cf: CFrame = if w > 0 then eco:Lerp(C[m.ks], w) else eco
			local pos: Vector3 = resorte(j, m.ks, S * (cf.Position * k), 5 + 4 * w, 0.8, dt)
			m.rotS = m.rotS:Lerp(cf.Rotation, 1 - exp(-24 * dt))
			m.enS = CFrame.new(pos) * SR * m.rotS
			j.libre[m.s] = m.enS
			j.tallas[m.s] = C.nace
		end
	end

	-- las reliquias: dan la vuelta a su alrededor; la del recuerdo sube a la mano alta
	local marco: CFrame = e.marco or SR
	e.marco = marco
	local n2 = Curva.suave(e.noche)
	e.orb = (e.orb + dt * C.orbita * (30 + 15 * n2)) % 360
	local radio, alto = 14.75 + 2.25 * n2, 3.75 + 8.25 * n2
	local fila: number, toma: number, brilla: number = C.fila, C.toma, C.relB
	local centro = CFrame.new(S.Position) * marco * gira(14 * n2, 0, 0)
	for i, r in e.reliquias do
		local a = r.a0 + rad(e.orb)
		local cf = centro * CFrame.new(V(sin(a) * radio, alto + 0.4 * sin(t * 1.3 + i), -cos(a) * radio) * k) * CFrame.Angles(0, r.a0 - a, 0)
		if fila > 0 then
			cf = cf:Lerp(S * CFrame.new(V((i - 3.5) * 4.4, 2.3, -15.5) * k), fila)
		end
		local b, talla = 0.55, 1
		if i == e.reliquia then
			if toma > 0 then
				local u = clamp(toma, 0, 1)
				local alta = e.manos[1]
				local m = CFrame.new((alta.en * alta.inv:Inverse()) * (PALMA * k)) * SR
				cf = cf:Lerp(m, u) + V(0, 4 * sin(math.pi * u) * k, 0)
			end
			local fija = e.relFija
			if fija then
				cf = fija
			end
			b, talla = 0.55 + 1.3 * brilla, e.relTalla * (1 + 0.25 * brilla)
		end
		local caen: number = C.relCae
		if caen > 0 then -- se le caen: al piso, de lado
			local u = clamp(caen * 1.3 - 0.05 * i, 0, 1)
			local piso = CFrame.new(cf.Position.X, S.Y + 1.3 * k, cf.Position.Z) * SR * gira(0, 40 * i, 84)
			cf = cf:Lerp(piso, Curva.cae(u))
			b = b * (1 - caen)
		end
		if r.fija then
			cf = r.fija
		end
		talla *= r.talla
		b += r.b
		if r.n == "Jade" then -- mientras su cristal está plantado, no anda en la vuelta
			if t > e.revisa then
				e.revisa = t + 0.25
				local hay = false
				local mapa = workspace:FindFirstChild("Mapa")
				for _, x in if mapa then mapa:GetChildren() else {} do
					if x:GetAttribute("Planta") == "CristalJadeDios" then
						hay = true
						break
					end
				end
				e.plantada = hay
			end
			ver(e, r.junta, not e.plantada)
			ver(e, r.brillo, not e.plantada)
		end
		r.en = cf
		j.libre[r.junta] = cf
		j.tallas[r.junta] = talla
		j.tallas[r.brillo] = talla * (1 + 0.6 * math.max(0, b - 0.55))
		pinta(e, r.brillo, b)
	end

	-- sus luces
	local pecho: number, luzD: number, nucB: number, cara: number = C.pecho, C.luzDisco, C.nucB, C.cara
	pinta(e, "Mascara_luz2", ojos)
	pinta(e, "Mascara_luz", ojos)
	pinta(e, "Cabeza_luz", 0.3 * ojos + 1.2 * math.max(0, cara)) -- la cara de ira
	pinta(e, "Cabeza_luz2", 0.3 * ojos + 1.2 * math.max(0, -cara)) -- la triste
	pinta(e, "Torso_luz", pecho)
	pinta(e, "MantoBajo_luz", pecho)
	pinta(e, "Disco_luz", luzD)
	pinta(e, "AnilloMedio_luz", luzD)
	pinta(e, "Nucleo_luz", nucB)
	pinta(e, "Nucleo_luz2", nucB)
	if furia or e.cambiando then
		pinta(e, "NocheCabeza_luz2", ojos * (1 + 0.15 * sin(t * 3))) -- la cara de luz
		pinta(e, "NocheCabeza_luz", pecho)
		pinta(e, "NocheTorso_luz", pecho)
		pinta(e, "NocheTorso_luz2", pecho)
	end

	for n, x in e.encoge do -- lo que ya se está deshaciendo
		j.tallas[n] = x
	end

	-- lo que nadie pidió en este cuadro se quita
	for clave, x in e.vivos do
		if x.visto ~= e.cuadro then
			x.quitar()
			e.vivos[clave] = nil
		end
	end
end

-- ===== Sus movimientos ===== (el segundo 0 es el golpe)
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
-- Una mano a un lugar (visto desde su centro), con qué prisa.
local function mano(C: Canales, e: Suyo, c: string, cf: CFrame, w: number, hz: number?)
	local m = e.mano[c]
	pon(C, c, cf, w)
	pon(C, m.kh, hz or 7, w)
end
local function sombra(C: Canales, e: Suyo, c: string, cf: CFrame, w: number)
	local m = e.mano[c]
	C[m.ks], C[m.kw] = cf, w
end
local function polvo(donde: Vector3, cuantos: number, fuerza: number)
	Pixel.cubos(donde, cuantos, MARMOL, fuerza, 0.7, 0.9, { material = Enum.Material.Marble })
end
local function tonoDe(j: Jefe): string
	return if j.fase == 2 then SOMBRA else LUZ
end

-- Despierta: se le prenden los ojos, las manos se sueltan par por par, de abajo hacia arriba, y abre el abanico.
acciones.alerta = {
	sigue = 0.9, entra = 0.05, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		e.vela = 1
		-- lo que le queda de dormido a cada cosa
		local cuerpo = 1 - Curva.suave(tramo(T, 0.35, 1.25))
		dormido(j, C, cuerpo, 1 - Curva.pasa(tramo(T, 0.3, 0.75)), 1 - Curva.pasa(tramo(T, 0.55, 1.0)), 1 - Curva.pasa(tramo(T, 0.8, 1.3)), 1 - Curva.suave(tramo(T, 0.6, 1.5)))
		-- primero los ojos: parpadean dos veces y se quedan
		C.ojos = claves(T, { { 0, 0 }, { 0.08, 1.6, "lineal" }, { 0.16, 0, "lineal" }, { 0.3, 0, "lineal" }, { 0.38, 1.8, "lineal" }, { 0.9, 1.2 }, { 1.6, 1 } })
		pon(C, "nucB", 1.9, tramo(T, 0.1, 0.3) * (1 - tramo(T, 1.6, 2.3)))
		pon(C, "nucGira", 4, 1 - tramo(T, 1.2, 2.4))
		-- se alza de más y se asienta
		mas(C, "sube", 1.4 * sin(math.pi * tramo(T, 0.7, 1.9)))
		mas(C, "cx", claves(T, { { 0.3, 0 }, { 1.0, 9, "suave" }, { 1.6, -5, "acelera" }, { 2.3, 0 } }))
		-- abre el abanico de golpe y canta
		C.abanico = 1 + 0.28 * tramo(T, 1.3, 1.6) * (1 - Curva.suave(tramo(t, 0.1, 0.8)))
		C.anillo = claves(T, { { 0, 0 }, { 0.5, 0 }, { 1.6, 90, "acelera" }, { 2.4, 20 } })
	end,
	marcas = {
		{ t = -1.52, haz = function(j: Jefe)
			local e: Suyo = j.propio
			Dibujo.sonido("hondo", e.cabeza.Position, 1.3, 0.5)
		end },
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local boca = alMundo(j, BOCA)
			Divino.voz(boca, j.suelo.LookVector, 26, tonoDe(j))
			Divino.toque(e.estrella, 0.7, tonoDe(j))
			Dibujo.sacudir(0.5, boca)
		end },
	},
}

-- La reliquia del jefe que recuerda deja su vuelta y sube a la mano alta, que la aprieta en alto: se enciende, se le escapa la luz entre
-- los dedos y truena en el golpe. Luego vuelve a su vuelta. `w`: cuánto de la mano es de esto (quien la use para pegar la mueve después).
local ALTO = V(9.5, 23.6, -5.5)
-- `calla`: desde cuándo ya no brilla ni truena (la máscara: ahí mismo crece la grande y le taparía la cara).
local function recuerda(j: Jefe, C: Canales, g: Gesto, t: number, w: number, suelta: number?, calla: number?)
	local e: Suyo = j.propio
	local i = DE_GESTO[g.nombre]
	local r = e.reliquias[i]
	e.reliquia = i
	local T = t + g.dur
	local llega = math.min(0.42, g.dur * 0.4)
	local fuera = Curva.suave(tramo(t, suelta or 0.15, (suelta or 0.15) + 0.5))
	local aprieta = tramo(T, llega, g.dur)
	C.toma = Curva.suave(tramo(T, 0, llega)) * (1 - fuera)
	C.relB = math.max(aprieta * aprieta, if t >= 0 then 1.4 * (1 - tramo(t, 0, 0.3)) else 0) * (1 - fuera)
	e.relTalla = 1 - 0.14 * aprieta * (0.6 + 0.4 * sin(T * 30)) + (if t >= 0 then 0.5 * (1 - tramo(t, 0, 0.25)) else 0)
	if w > 0 then
		local p = ALTO + V(0.12 * sin(T * 43) * aprieta, -0.9 * aprieta * aprieta, 0.12 * sin(T * 37) * aprieta)
		local cf = CFrame.new(p) * apunta(e, "AD", V(-0.2, 1, -0.3 - 0.5 * aprieta).Unit, V(0, 0.75 - 0.5 * aprieta, -1).Unit)
		mano(C, e, "AD", cf, w, 8)
		pon(C, "tAD", 1 - 0.07 * aprieta, w)
	end
	if T > llega * 0.7 and t < 0.12 and T < (calla or 99) then
		carga(e, "reliquia", r.tono, r.en.Position, aprieta)
	end
	if not calla and una(g, "trueno", t >= 0) then
		Divino.toque(r.en.Position, 0.8, r.tono)
		Dibujo.sonido("hondo", r.en.Position, 1.6, 0.6)
	end
end
-- El abanico amenaza: se abre durante el aviso y se encoge de golpe cuando pega.
local function amenaza(C: Canales, t: number, dur: number, cuanto: number)
	local T = t + dur
	C.abanico = 1 + cuanto * Curva.suave(tramo(T, 0.1, dur * 0.7)) * (1 - tramo(t, -0.05, 0)) - 0.16 * (if t >= 0 then 1 - Curva.suave(tramo(t, 0.05, 0.5)) else 0)
end

-- Los bloques del Guardián: aprieta el cubo en alto y lo estrella contra el piso. La mano sube, se queda un instante de más y cae de un golpe.
local MARCA = { V(-15, 19, -8), V(-9, 22.5, -9), V(-18, 14.5, -8), V(-11, 17, -9) }
local function estrella(e: Suyo, c: string, tau: number, bajo: boolean): (CFrame, number)
	local alto = if bajo then V(13, 13, -9) else ALTO + V(3, 3.6, 2)
	local piso = if bajo then V(12, 1.4, -15) else V(6.5, 2.2, -14.5)
	local u = Curva.cae(tramo(tau, -0.24, -0.03))
	local vuelve = Curva.suave(tramo(tau, 0.45, 0.9))
	local p = alto:Lerp(piso, u) + V(0, 0.5 * math.abs(vibra(tau, 1, 9, 26)), 0)
	local dedos = V(-0.2, 1 - 1.15 * u, -0.6 - 0.4 * u).Unit
	local palma = V(0, 0.4 - 1.4 * u, -1 + 0.8 * u).Unit
	return CFrame.new(p) * apunta(e, c, dedos, palma), tramo(tau, -0.75, -0.45) * (1 - vuelve)
end
acciones.bloques = {
	sigue = 1.7, entra = 0.15, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local eco: number? = g.d.eco
		local T = t + g.dur
		local vuelve = Curva.suave(tramo(t, 0.45, 0.9))
		recuerda(j, C, g, t, tramo(T, 0, 0.3) * (1 - tramo(t, -0.3, -0.2)), 0.3)
		local cf = estrella(e, "AD", t, false)
		mano(C, e, "AD", cf, tramo(t, -0.55, -0.35) * (1 - vuelve), 22)
		-- la otra mano marca en el aire dónde van, de a toques; al caer el cubo, todas empujan hacia abajo
		local cae = Curva.cae(tramo(t, -0.2, -0.02)) * (1 - vuelve)
		do
			local n = math.floor(math.max(0, T - 0.2) / 0.2)
			local toque = 1 - ((math.max(0, T - 0.2) / 0.2) % 1)
			local sitio = MARCA[n % #MARCA + 1] + V(0, 0, -2.5 * toque * toque)
			local marca = CFrame.new(sitio) * apunta(e, "MI", V(0, 1, -0.25).Unit, FRENTE)
			mano(C, e, "MI", marca, tramo(T, 0.1, 0.3) * (1 - tramo(t, -0.3, -0.2)), 16)
		end
		for _, c in { "MI", "BD", "BI", "MD" } do
			local m = e.mano[c]
			local abajo = CFrame.new(m.casa + V(m.lado * 2, -3.5 - 1.5 * m.fila, -4)) * apunta(e, c, V(0, 0.15, -1).Unit, ABAJO)
			mano(C, e, c, abajo, cae, 18)
		end
		if t > -0.2 and t < 0.3 then -- va con el cubo en la mano hasta el piso
			C.toma = 1
		end
		if eco then
			local cs, ws = estrella(e, "AD", t - eco, true)
			sombra(C, e, "AD", cs, ws)
			if una(g, "eco", t >= eco) then
				Divino.toque(alMundo(j, V(12, 0.6, -15)), 0.9, SOMBRA)
				Dibujo.sacudir(0.4, e.mano.AD.enS.Position)
			end
		end
		amenaza(C, t, g.dur, 0.18)
		-- mira lo que tiene en la mano y luego baja la cabeza con el golpe
		mas(C, "cx", claves(t, { { -g.dur, 0 }, { -0.5, 8 }, { -0.2, 9 }, { 0, -9, "cae" }, { 0.5, -6 }, { 1.0, 0 } }))
		mas(C, "cy", -10 * tramo(T, 0.1, 0.5) * (1 - tramo(t, -0.1, 0.3)))
		mas(C, "tx", claves(t, { { -g.dur, 0 }, { -0.25, 9 }, { -0.02, -12, "cae" }, { 0.5, -7 }, { 1.1, 0 } }))
		mas(C, "sube", claves(t, { { -g.dur, 0 }, { -0.25, 1.6 }, { -0.02, -1.6, "cae" }, { 0.4, -0.8 }, { 1.1, 0 } }))
		mas(C, "tz", claves(t, { { -g.dur, 0 }, { -0.25, -4 }, { -0.02, 2, "cae" }, { 0.6, 0 } }))
		pon(C, "ojos", 1.6, tramo(T, 0.2, 0.5) * (1 - tramo(t, 0.2, 0.7)))
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			local p = alMundo(j, V(6.5, 0, -14.5))
			local piso = V(p.X, j.suelo.Y, p.Z)
			Divino.toque(piso + V(0, 1, 0), 1, "TURQUESA")
			polvo(piso + V(0, 0.6, 0), 12, 26)
			Dibujo.sonido("aplauso", piso, 0.7, 1)
			Dibujo.sacudir(0.7, piso)
		end },
	},
}

-- La palmada del Señor de la Guerra: cara de ira, puños rojos. Las dos manos medias te siguen, una a cada lado; se fijan, se abren un poco y
-- aplastan. Ahí se quedan pegadas (se les puede pegar) y él forcejea para soltarlas. Enfurecido, las de sombra aplastan después, atravesadas.
local LADO_PALMA = 16
-- Dónde va una mano de la palmada, vista desde el punto: `u` de 1 (abierta) a 0 (junta), sobre el eje `eje`.
local function palma(j: Jefe, e: Suyo, c: string, punto: Vector3, eje: Vector3, lado: number, lejos: number, alto: number, plana: boolean): CFrame
	local aca = aqui(j, punto)
	local p = V(aca.X, alto, aca.Z) + eje * (lado * lejos)
	-- los dedos al frente (o hacia el punto, las de sombra) y la palma hacia la otra mano
	local dedos = if plana then eje:Cross(ARRIBA) * lado else FRENTE
	return CFrame.new(p) * apunta(e, c, dedos + V(0, 0.08, 0), -eje * lado + (if plana then V(0, -0.35, 0) else CERO))
end
acciones.palmada = {
	sigue = 3.1, entra = 0.18, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local sigue: number, pegadas: number, eco: number? = g.d.sigue or 0.95, g.d.pegadas or 2.6, g.d.eco
		local clava = g.dur - sigue
		local punto = g.punto or j.vista or alMundo(j, V(0, 0, -20))
		local suelta = Curva.suave(tramo(t, pegadas, pegadas + 0.45))
		-- la cara de ira: gira entera en 0.4 y para en seco
		local u = tramo(T, 0.05, 0.45)
		C.cara = u * u + vibra(T - 0.45, 0.06, 12, 38) - tramo(t, pegadas + 0.1, pegadas + 0.5) ^ 2
		C.cy = C.cy * (1 - u)
		C.rojo = tramo(T, 0.2, 0.7) * (1 - suelta)
		-- las manos: siguen al punto, se fijan, se abren y suben un instante de más, y caen de golpe
		local fija = tramo(T, sigue, sigue + 0.25)
		local lejos = LADO_PALMA + 3 * Curva.frena(fija)
		local alto = 4 + 1.6 * Curva.frena(fija)
		local cae = Curva.cae(tramo(t, -0.1, 0))
		lejos, alto = lejos + (2.4 - lejos) * cae, alto + (4 - alto) * cae
		local forcejea = if t > 0.25 and t < pegadas then 1 else 0
		local tiron = forcejea * math.max(0, sin((t - 0.25) * 5.2)) ^ 3
		local llega = Curva.suave(tramo(T, 0.1, 0.55)) * (1 - suelta)
		for lado = -1, 1, 2 do
			local c = if lado > 0 then "MD" else "MI"
			local cf = palma(j, e, c, punto, V(1, 0, 0), lado, lejos + 0.25 * tiron, alto + 0.5 * tiron + 0.3 * math.abs(vibra(t, 1, 10, 30)), false)
			mano(C, e, c, cf, llega, if t > -0.12 then 16 else 6)
			if T > 0.25 and t < 0 then
				carga(e, "puno" .. c, "SANGRE", e.mano[c].en.Position, 0.25 + 0.5 * tramo(T, 0.25, g.dur))
			end
		end
		if eco then -- las de sombra: a ras del piso y al través, donde estés ahora
			local otro = dice(j, e, "PuntoN")
			local ts = t - eco
			local ya = typeof(otro) == "Vector3" and ts > -clava - 0.05
			local ws = Curva.suave(tramo(T, 0.4, 0.9)) * (1 - Curva.suave(tramo(ts, 0.5, 0.95)))
			local caeS = Curva.cae(tramo(ts, -0.1, 0))
			local lejosS = 19 + (2.4 - 19) * caeS
			for lado = -1, 1, 2 do
				local c = if lado > 0 then "MD" else "MI"
				local cf = if ya then palma(j, e, c, otro :: Vector3, V(0, 0, 1), lado, lejosS, 1.7, true) else CFrame.new(lado * 20, 3, -4) * apunta(e, c, FRENTE, V(-lado, -0.4, 0))
				sombra(C, e, c, cf, ws)
			end
			if una(g, "eco", ya and ts >= 0) then
				local p = otro :: Vector3
				Divino.toque(p + V(0, 1, 0), 0.9, SOMBRA)
				Dibujo.sonido("aplauso", p, 0.6, 0.8)
				Dibujo.sacudir(0.5, p)
			end
		end
		-- el cuerpo: se echa atrás al abrir, se va con el golpe, y jala para soltarse
		mas(C, "tx", claves(t, { { -g.dur, 0 }, { -clava, 2 }, { -0.12, 7 }, { 0, -9, "cae" }, { 0.3, -6 } }) * (1 - suelta) + 5 * tiron)
		mas(C, "tor", V(0, 0, claves(t, { { -g.dur, 0 }, { -0.12, 1.2 }, { 0, -1.6, "cae" }, { 0.4, -1 } }) * (1 - suelta) + 1.5 * tiron))
		mas(C, "cz", 5 * tiron * sin(t * 31))
		mas(C, "cx", -6 * tramo(T, 0.3, 0.8) * (1 - suelta))
		C.abanico = 1 + 0.2 * tramo(T, 0.2, sigue) * (1 - tramo(t, -0.1, 0)) - 0.14 * (if t >= 0 then 1 - suelta else 0)
		pon(C, "ojos", 1.5, tramo(T, 0.2, 0.5) * (1 - suelta))
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local p = g.punto or alMundo(j, V(0, 0, -20))
			local centro = V(p.X, j.suelo.Y + 4 * j.k, p.Z)
			Divino.toque(centro, 1, "SANGRE")
			polvo(V(p.X, j.suelo.Y + 0.6, p.Z), 10, 22)
			Dibujo.sonido("aplauso", centro, 0.8, 1.2)
			Dibujo.sacudir(0.8, centro)
		end },
	},
}

-- Rendido (después de la rueda y del juicio): el disco echa humo y se le cae de lado, las manos caen al piso una tras otra, agacha la cabeza
-- y la estrella se le sale del pecho. En el segundo 0 se levanta.
local TIRADAS: { [string]: Vector3 } = { AD = V(15.5, 1.5, -3), MD = V(19.5, 1.5, 4.5), BD = V(10.5, 1.4, -8.5), AI = V(-15.5, 1.5, -3), MI = V(-19.5, 1.5, 4.5), BI = V(-10.5, 1.4, -8.5) }
local function tendido(j: Jefe, C: Canales, T: number, t: number, cansa: number)
	local e: Suyo = j.propio
	local alza = Curva.suave(tramo(t, -0.45, 0.1))
	local w = Curva.suave(tramo(T, 0, 0.5)) * (1 - alza)
	for _, m in e.manos do
		-- caen una por una: primero las bajas
		local cuando = 0.1 + 0.13 * (3 - m.fila) + (if m.lado < 0 then 0.07 else 0)
		local u = Curva.cae(tramo(T, cuando, cuando + 0.32))
		local sitio = TIRADAS[m.c]
		local p = m.casa:Lerp(sitio, u) + V(0, 0.9 * math.abs(vibra(T - cuando - 0.32, 1, 7, 17)), 0)
		local afuera = V(m.lado, 0, -0.35).Unit
		local cf = CFrame.new(p) * apunta(e, m.c, (V(0, 1, 0) * (1 - u) + afuera * u + V(0, 0.12, 0)).Unit, ARRIBA)
		mano(C, e, m.c, cf, tramo(T, cuando - 0.05, cuando + 0.1) * (1 - alza * tramo(t, -0.45 + 0.06 * m.i, -0.1 + 0.06 * m.i)), 9)
	end
	pon(C, "sube", -1.3 + 0.15 * sin(T * 2.1) * cansa, w)
	pon(C, "plie", 0.8, w)
	pon(C, "tx", -11 + 1.5 * sin(T * 2.1) * cansa, w)
	pon(C, "cx", -17 + 2 * sin(T * 2.1 - 0.6) * cansa, w)
	pon(C, "cy", 6 * sin(T * 0.7), w)
	pon(C, "cz", 7, w)
	pon(C, "ojos", 0.3 + 0.15 * sin(T * 9), w)
	pon(C, "pecho", 0.25, w)
	pon(C, "luzDisco", 0.12, w)
	pon(C, "anillo", 0, w)
	pon(C, "lunaV", 0, w)
	pon(C, "discoCae", 1, Curva.cae(tramo(T, 0.05, 0.5)) * (1 - alza))
	pon(C, "nuc", 1, Curva.suave(tramo(T, 0.15, 0.7)) * (1 - Curva.suave(tramo(t, -0.5, -0.05))))
	pon(C, "nucB", 1.5 + 0.4 * sin(T * 7), w)
	pon(C, "nucGira", 0.4, w)
	pon(C, "orbita", 0.25, w)
	pon(C, "desorden", 1.6, w)
end
acciones.rendido = {
	sigue = 0.7, entra = 0.12, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		tendido(j, C, T, t, 1)
		-- el disco echa humo mientras está caído
		if t < -0.3 and T - (g.d._humo or -1) > 0.3 then
			g.d._humo = T
			Pixel.polvo(e.disco + V(AZAR:NextNumber(-4, 4), 3, 0) * e.k, 2, 1.6, 5)
		end
		-- al levantarse se sacude
		mas(C, "cz", vibra(t, 6, 5, 22))
		mas(C, "sube", 0.8 * sin(math.pi * tramo(t, -0.2, 0.6)))
	end,
	marcas = {
		{ t = -2.6, haz = function(j: Jefe)
			local e: Suyo = j.propio
			Dibujo.sonido("hondo", e.cabeza.Position, 0.7, 0.6)
		end },
	},
}

-- La rueda del Autómata: el disco frena con tres golpes de engrane; el anillo de fuera se le acuesta alrededor del manto y gira justo con
-- los cinco rayos, y las seis manos lo empujan como remeros. Su costura (donde se juntan las medias lunas) señala el hueco donde cabes.
local REMOS = { 52, 92, 132 } -- a cuántos grados de su frente rema cada mano de un lado
acciones.rueda = {
	sigue = 9.2, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local d = g.d
		local dura: number, sentido: number, para: number? = d.dura or 5, d.sentido or 1, d.para
		local dir: Vector3 = if typeof(d.dir) == "Vector3" then unidad(plano(d.dir), -j.suelo.LookVector) else j.suelo.LookVector
		local regreso: Formas.Regreso? = if para then { en = para, para = 0.6, vel = -30 / 22, bajo = true } else nil
		local ang = Formas.aspa(0, sentido * 22, math.max(0, t), regreso)
		local vel = (Formas.aspa(0, sentido * 22, math.max(0, t) + 0.05, regreso) - ang) / 0.05 -- grados por segundo, ahora
		local vuelve = para ~= nil and t > para
		local fin = Curva.suave(tramo(t, dura - 0.25, dura + 0.2))
		recuerda(j, C, g, t, tramo(T, 0, 0.3) * (1 - tramo(t, 0.1, 0.4)), 0.15)
		-- el disco frena a golpes
		local golpe = math.max(vibra(T - 0.3, 1, 9, 30), vibra(T - 0.6, 1, 9, 30), vibra(T - 0.9, 1, 9, 30))
		C.anillo = claves(T, { { 0, 20 }, { 0.3, 20, "lineal" }, { 0.34, -30, "lineal" }, { 0.6, 8 }, { 0.64, -20, "lineal" }, { 0.9, 3 }, { 0.94, -8, "lineal" }, { 1.1, 0 } }) * (1 - fin)
		C.luzDisco = 0.5 + 1.2 * math.abs(golpe)
		mas(C, "tz", 2.5 * golpe)
		-- el anillo se acuesta a su alrededor
		local baja = Curva.pasa(tramo(T, 0.85, 1.35)) * (1 - fin)
		C.lunaAbre, C.lunaV = C.lunaAbre * (1 - tramo(T, 0.5, 0.9)), 0
		C.lunaSuelta, C.lunaTalla = baja, 1.5
		local va = CFrame.Angles(0, rad(ang), 0) * dir
		local c = j.suelo.Position + V(0, ((if vuelve then 1.7 else 3) + 0.25 * sin(t * 3)) * e.k, 0)
		local aro = CFrame.lookAt(c, c + va) * CFrame.Angles(-math.pi / 2, 0, 0)
		e.lunaD, e.lunaI = aro, aro
		-- las seis manos reman: empujan despacio hacia donde gira y regresan aprisa por arriba
		local rema = Curva.suave(tramo(T, 0.9, 1.4)) * (1 - fin)
		local hacia = if vel >= 0 then -1 else 1 -- girar a su izquierda es ir hacia menos grados, vistos desde su frente
		local prisa = clamp(math.abs(vel) / 22, 0, 1.4)
		for _, m in e.manos do
			local fase = (t * 0.9 * (0.4 + 0.6 * prisa) + m.i * 0.37) % 1
			local empuja = if fase < 0.68 then fase / 0.68 * 2 - 1 else 1 - (fase - 0.68) / 0.32 * 2
			local alza = if fase < 0.68 then 0 else sin((fase - 0.68) / 0.32 * math.pi)
			local a = rad(m.lado * (REMOS[m.fila] + hacia * m.lado * 13 * empuja))
			local p = V(sin(a) * 19, (if vuelve then 3.4 else 4.8) + 2.6 * alza, -cos(a) * 19)
			local tangente = V(cos(a), 0, sin(a)) * (hacia)
			local cf = CFrame.new(p) * apunta(e, m.c, (tangente + V(0, -0.45 + 0.5 * alza, 0)).Unit, (ABAJO - V(sin(a), 0, -cos(a)) * 0.5).Unit)
			mano(C, e, m.c, cf, if m.c == "AD" then rema * tramo(t, 0.1, 0.5) else rema, 6) -- la alta suelta primero el engrane
		end
		-- la cara de ira, y el cuerpo que se bambolea con cada remada
		local u = tramo(T, 0.15, 0.55)
		C.cara = (u * u + vibra(T - 0.55, 0.06, 12, 38)) * (1 - tramo(t, dura - 0.1, dura + 0.3) ^ 2)
		C.cy = C.cy * (1 - u)
		mas(C, "sube", (-0.8 + 0.3 * sin(t * 5.6)) * rema)
		mas(C, "tz", 2.2 * sin(t * 2.8) * rema)
		mas(C, "tx", -3 * rema)
		C.abanico = 1
		pon(C, "ojos", 1.5, rema)
		pon(C, "nucGira", 3 * prisa, rema)
		pon(C, "desorden", 0, rema)
		-- las tres veces que frena, y cuando se para para regresar
		for i = 1, 3 do
			if una(g, "freno" .. i, T >= 0.3 * i) then
				Divino.toque(e.disco, 0.35, "CELESTE")
				Dibujo.sonido("aplauso", e.disco, 1.5 - 0.15 * i, 0.5)
			end
		end
		if para and una(g, "para", t >= para) then
			Divino.toque(c, 0.8, SOMBRA)
			Dibujo.sacudir(0.4, c)
		end
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			Divino.voz(alMundo(j, BOCA), j.suelo.LookVector, 22, LUZ)
			Dibujo.sacudir(0.5, e.estrella)
		end },
	},
}

-- El filo de Alba: la mano alta levanta la espada y corta de arriba abajo; enseguida la media izquierda corta de lado, y, enfurecido, la
-- sombra remata en diagonal. Cada mano sube, se queda un instante de más y cae de un golpe.
local function tajo(e: Suyo, c: string, tau: number, de: Vector3, a: Vector3, dedos0: Vector3, dedos1: Vector3, palma0: Vector3): (CFrame, number)
	local u = Curva.cae(tramo(tau, -0.2, -0.03)) -- el resorte de la mano tarda: sale antes para llegar a tiempo
	local sube = Curva.frena(tramo(tau, -0.75, -0.4))
	local p = de:Lerp(a, u) + V(0, 2.2 * sin(math.pi * u), 0)
	local cf = CFrame.new(p) * apunta(e, c, dedos0:Lerp(dedos1, u).Unit, palma0)
	return cf, sube * (1 - Curva.suave(tramo(tau, 0.3, 0.7)))
end
acciones.filo = {
	sigue = 2.3, entra = 0.15, sale = 0.45,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local sigue: number, cortes: number = g.d.sigue or 0.75, g.d.cortes or 2
		recuerda(j, C, g, t, tramo(T, 0, 0.25) * (1 - tramo(T, 0.35, 0.5)), 0.25)
		-- de arriba abajo, con la espada en la mano
		local cf, w = tajo(e, "AD", t, V(13, 27, 0), V(6, 3, -16), V(0.25, 1, 0.5), V(0, -0.35, -1), IZQ)
		mano(C, e, "AD", cf, math.max(w, tramo(T, 0.35, 0.5) * (1 - tramo(t, 0.3, 0.7))), 24)
		if t < 0.25 then
			C.toma = math.max(C.toma, tramo(T, 0, 0.3))
		end
		-- de lado
		local cl, wl = tajo(e, "MI", t - sigue, V(-25, 12, -1), V(14, 6.5, -15), V(-0.6, 0.2, -1), V(1, 0, -0.6), ABAJO)
		mano(C, e, "MI", cl, wl, 24)
		if una(g, "lado", t >= sigue) then
			Divino.toque(alMundo(j, V(0, 6, -15)), 0.7, LUZ)
			Dibujo.sacudir(0.35, alMundo(j, V(0, 6, -15)))
		end
		if cortes >= 3 then -- y la sombra, en diagonal
			local cs, ws = tajo(e, "AD", t - 2 * sigue, V(19, 17, -3), V(-9, 1.8, -15), V(0.5, 1, 0), V(-1, -0.4, -0.6), V(-0.5, -0.5, -0.7).Unit)
			sombra(C, e, "AD", cs, ws)
			if una(g, "diagonal", t >= 2 * sigue) then
				Divino.toque(alMundo(j, V(0, 2, -15)), 0.7, SOMBRA)
				Dibujo.sacudir(0.35, alMundo(j, V(0, 2, -15)))
			end
		end
		amenaza(C, t, g.dur, 0.14)
		-- el cuerpo va con cada corte
		mas(C, "tx", claves(t, { { -g.dur, 0 }, { -0.22, 10 }, { -0.02, -13, "cae" }, { 0.35, -9 }, { sigue - 0.2, 0 }, { sigue + 0.5, 0 } }))
		mas(C, "sube", claves(t, { { -g.dur, 0 }, { -0.22, 1.4 }, { -0.02, -1.2, "cae" }, { 0.35, -0.8 }, { sigue - 0.2, 0 } }))
		mas(C, "ty", claves(t, { { -0.2, 0 }, { sigue - 0.2, 20 }, { sigue, -20, "cae" }, { sigue + 0.3, -14 }, { sigue + 0.8, 0 } }))
		mas(C, "tz", claves(t, { { -g.dur, 0 }, { -0.22, -5 }, { -0.02, 3, "cae" }, { 0.5, 0 } }))
		mas(C, "cx", claves(t, { { -g.dur, 0 }, { -0.25, 12 }, { 0, -10, "cae" }, { 0.5, 0 } }))
		pon(C, "ojos", 1.5, tramo(T, 0.2, 0.5) * (1 - tramo(t, sigue + 0.2, sigue + 0.7)))
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			local e: Suyo = j.propio
			local _: Suyo = e
			local p = alMundo(j, V(6, 3, -16)) -- donde acaba el tajo, no donde vaya la mano
			Divino.toque(p, 0.9, "ALBA")
			polvo(V(p.X, j.suelo.Y + 0.6, p.Z), 6, 18)
			Dibujo.sonido("aplauso", p, 1.2, 0.8)
			Dibujo.sacudir(0.5, p)
		end },
	},
}

-- La mirada del Faraón: lanza la máscara de oro al frente (allá crece y abre los ojos), y él se tapa los suyos con las dos manos altas
-- para no verla. Las otras cuatro señalan a quien pelea.
local SENALAN: { [string]: Vector3 } = { MD = V(15, 15, -6), MI = V(-15, 15, -6), BD = V(11.5, 8.5, -8), BI = V(-11.5, 8.5, -8) }
acciones.mirada = {
	sigue = 2.2, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local ve: number, otra: number? = g.d.ve or 0.45, g.d.otra
		local acaba = ve + (otra or 0) + 0.15
		local fin = Curva.suave(tramo(t, acaba, acaba + 0.45))
		recuerda(j, C, g, t, tramo(T, 0, 0.25) * (1 - tramo(T, 0.5, 0.75)), 9, 0.7)
		-- la lanza: sale de la mano y se pierde donde aparece la grande
		local vuela = tramo(T, 0.5, 0.85)
		if T < 0.5 then
			e.relTalla = 1
		elseif t < acaba then
			local alta = e.manos[1]
			local de = (alta.en * alta.inv:Inverse()) * (PALMA * e.k)
			local a = alMundo(j, V(0, 9, -13))
			e.relFija = CFrame.new(de:Lerp(a, vuela) + V(0, 5 * sin(math.pi * vuela) * e.k, 0)) * j.suelo.Rotation * gira(0, 0, 360 * vuela)
			e.relTalla = 1 - vuela * vuela
			C.toma, C.relB = 1, 1
		else -- vuelve a su vuelta, creciendo
			C.toma, C.relB = 0, 0
			e.relTalla = Curva.suave(tramo(t, acaba, acaba + 0.4))
		end
		-- se tapa los ojos
		local tapa = Curva.pasa(tramo(T, 0.7, 1.1)) * (1 - fin)
		local impulso = tramo(T, 0.4, 0.5) * (1 - tramo(T, 0.5, 0.75))
		mano(C, e, "AD", puesta(e, "AD", 6, 20, -12, V(0.2, 0.3, -1), ABAJO), impulso, 12)
		mano(C, e, "AD", puesta(e, "AD", 2.7, 19.4, -8.6, V(-0.12, 1, 0.1), V(0, 0, 1)), tapa, 9)
		mano(C, e, "AI", puesta(e, "AI", -2.7, 19.4, -8.6, V(0.12, 1, 0.1), V(0, 0, 1)), tapa, 9)
		-- las demás señalan
		local senala = Curva.suave(tramo(T, 0.6, 1.0)) * (1 - fin)
		for c, sitio in SENALAN do
			local d = unidad(e.hacia + V(0, 3, 0) - sitio, FRENTE)
			local empuja = 1.2 * math.max(0, sin(t * 9 + sitio.X)) * tramo(t, -0.3, 0) * (1 - tramo(t, ve, ve + 0.3))
			mano(C, e, c, CFrame.new(sitio + d * empuja) * apunta(e, c, d, ABAJO), senala, 7)
		end
		C.cy, C.cx = C.cy * (1 - tapa), C.cx * (1 - tapa) + 4 * tapa
		mas(C, "tx", 3 * tapa - 5 * impulso)
		pon(C, "ojos", 0, tapa)
		C.abanico = 1
		if una(g, "lanza", T >= 0.5) then
			Dibujo.sonido("hondo", e.cabeza.Position, 1.8, 0.5)
		end
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			Dibujo.sacudir(0.35, alMundo(j, V(0, 9, -13)))
		end },
	},
}

-- El llanto del Leviatán: da la cara triste, le corren las lágrimas, y con las manos bajas, palmas arriba, levanta el mar: una alzada por ola.
acciones.llanto = {
	sigue = 6.5, entra = 0.2, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local dura: number, olas: number = g.d.dura or 4.7, g.d.olas or 3
		local cada = (dura - g.dur) / math.max(olas - 1, 1)
		local acaba = (olas - 1) * cada + 0.9
		local fin = Curva.suave(tramo(t, acaba, acaba + 0.6))
		local w = Curva.suave(tramo(T, 0.1, 0.6)) * (1 - fin)
		-- la cara triste, a su izquierda: gira entera y para en seco
		local u = tramo(T, 0.05, 0.5)
		C.cara = -(u * u + vibra(T - 0.5, 0.06, 12, 38)) * (1 - tramo(t, acaba + 0.1, acaba + 0.55) ^ 2)
		C.cy = C.cy * (1 - u)
		if T > 0.45 and t < acaba then
			local f = 0.35 + 0.65 * tramo(T, 0.45, g.dur)
			for i, ojo in { OJO_TRISTE_A, OJO_TRISTE_B } do
				llora(e, "ojo" .. i, "MAREA", e.cabeza * ((ojo - e.pv.Cabeza) * e.k), f)
			end
		end
		-- cada ola: las manos bajas se hunden, se quedan un instante y alzan
		local alza, hunde = 0, 0
		for i = 0, olas - 1 do
			local ts = t - i * cada
			alza = math.max(alza, Curva.frena(tramo(ts, -0.12, 0.1)) * (1 - Curva.suave(tramo(ts, 0.5, 1.2))))
			hunde = math.max(hunde, Curva.suave(tramo(ts, -1.0, -0.45)) * (1 - tramo(ts, -0.12, 0)))
			if una(g, "ola" .. i, ts >= 0) then
				Divino.toque(alMundo(j, V(0, 3, -12)), 0.5, "MAREA")
				Dibujo.sacudir(0.3, alMundo(j, V(0, 3, -12)))
			end
		end
		for lado = -1, 1, 2 do
			local c = if lado > 0 then "BD" else "BI"
			local p = V(lado * (12 + 3 * alza), 5 - 3 * hunde + 9 * alza, -9 + 2 * hunde)
			mano(C, e, c, CFrame.new(p) * apunta(e, c, V(lado * 0.5, 0.15 + 0.5 * alza, -1).Unit, ARRIBA), w, 9)
			-- las medias acompañan, más arriba y después
			local cm = if lado > 0 then "MD" else "MI"
			local pm = V(lado * (17 + 2 * alza), 13 - 2 * hunde + 5 * alza, -4)
			mano(C, e, cm, CFrame.new(pm) * apunta(e, cm, V(lado * 0.6, 0.3 + 0.4 * alza, -0.7).Unit, ARRIBA), w, 5)
		end
		-- las altas se van a la cara, como quien se seca los ojos
		mano(C, e, "AI", puesta(e, "AI", -9.5, 21 + 0.4 * sin(t * 3), -5.5, V(0.35, 1, 0.1), V(1, 0, 0.3)), w, 5)
		mano(C, e, "AD", puesta(e, "AD", 8.5, 19 + 0.4 * sin(t * 3 + 1), -6.5, V(-0.3, 1, 0.1), V(-0.6, 0, 1)), w, 5)
		-- solloza
		local solloza = math.max(0, sin(T * 7.5)) ^ 3
		pon(C, "cx", -9 - 3 * solloza + 8 * alza, w)
		mas(C, "sube", (-0.7 * hunde + 1.1 * alza - 0.25 * solloza) * w)
		mas(C, "tx", (-5 * hunde + 5 * alza) * w)
		pon(C, "ojos", 0.5, w)
		pon(C, "pecho", 0.5 + 0.8 * alza, w)
		C.abanico = 1
	end,
}

-- Aturdido (lo cortan a media jugada): las caras le dan vueltas, las manos se le caen una por una y quedan colgando, el torso se ladea
-- y la estrella se le sale. En el segundo 0 se endereza.
acciones.aturdido = {
	sigue = 0.7, entra = 0.08, sale = 0.6,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local alza = Curva.suave(tramo(t, -0.5, 0.05))
		local w = Curva.frena(tramo(T, 0, 0.3)) * (1 - alza)
		-- la cabeza da dos vueltas y media y se va frenando: pasan las tres caras
		-- (nunca de espaldas: por detrás no tiene cara)
		local gira2 = 105 * sin(T * 7.5 * (1 - 0.45 * tramo(T, 0, g.dur))) * (1 - 0.5 * tramo(T, 0.5, g.dur - 0.6))
		C.cy = C.cy * (1 - w) + gira2 * w
		pon(C, "cx", -8 + 5 * sin(T * 3.1), w)
		pon(C, "cz", 9 * sin(T * 2.3), w)
		pon(C, "tz", 11 + 3 * sin(T * 1.7), w)
		pon(C, "tx", -5, w)
		pon(C, "sube", -0.9 + 0.3 * sin(T * 1.7), w)
		pon(C, "ojos", 0.5 + 0.5 * sin(T * 17), w)
		pon(C, "luzDisco", 0.3, w)
		pon(C, "anillo", 160 * (1 - tramo(T, 0, 1.6)), w)
		pon(C, "nuc", 1, Curva.suave(tramo(T, 0.1, 0.6)) * (1 - Curva.suave(tramo(t, -0.5, -0.05))))
		pon(C, "nucB", 1.5 + 0.4 * sin(T * 7), w)
		pon(C, "orbita", 2.6 * (1 - tramo(T, 0, 2)), w)
		for _, m in e.manos do
			local cuando = 0.05 + 0.16 * (m.i - 1)
			local u = Curva.cae(tramo(T, cuando, cuando + 0.35))
			local cuelga = V(m.casa.X * 1.08 + 1.2 * sin(T * 2.1 + m.i), 3.2 + 1.6 * m.fila, m.casa.Z - 2 + 1.2 * sin(T * 1.6 + m.i * 2))
			local p = m.casa:Lerp(cuelga, u)
			local dedos = (V(0.15 * m.lado + 0.2 * sin(T * 2.1 + m.i), -1, -0.2) * u + V(0, 1, 0) * (1 - u) + V(0, 0, -0.05)).Unit
			mano(C, e, m.c, CFrame.new(p) * apunta(e, m.c, dedos, V(-m.lado, 0, -0.3)), tramo(T, cuando - 0.04, cuando + 0.08) * (1 - alza * tramo(t, -0.5 + 0.05 * m.i, -0.15 + 0.05 * m.i)), 5)
		end
		mas(C, "cz", vibra(t, 6, 5, 22))
	end,
	marcas = {
		{ t = -3.15, haz = function(j: Jefe)
			local e: Suyo = j.propio
			Divino.toque(e.cabeza.Position + V(0, 4, 0), 0.6, tonoDe(j))
			Dibujo.sonido("alreves", e.cabeza.Position, 1, 0.8)
		end },
	},
}

-- ===== Enfurecido =====
-- Se transforma: se queda tieso, a la máscara le baja una grieta y se le cae (rebota y se rompe); la noche le sube piso por piso; el disco
-- se parte con un fogonazo y a cada mano le nace su sombra; al final alza las doce manos al sol y lo apaga.
local PISOS = { "MantoBajo", "MantoMedio", "Regazo", "Torso", "Cabeza" }
local NUEVAS = { "NocheMantoBajo", "NocheMantoMedio", "NocheRegazo", "NocheTorso", "NocheCabeza" }
acciones.fase = {
	sigue = 0.6, entra = 0.08, sale = 0.5, cambia = true,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local k = e.k
		local cae: number, parte: number, oscurece: number = g.d.cae or 0.8, g.d.parte or 2, g.d.oscurece or 3.2
		-- 1. tieso: nada se mueve; sólo tiembla un poco antes de que se le caiga la cara
		local tieso = 1 - tramo(T, cae, cae + 0.3)
		pon(C, "sube", 0, tieso)
		pon(C, "tx", 0, tieso)
		pon(C, "cy", 0, 1 - tramo(T, parte, parte + 0.5))
		pon(C, "cx", 0, tieso)
		pon(C, "anillo", 0, 1 - tramo(T, parte - 0.1, parte))
		pon(C, "lunaV", 0, 1)
		pon(C, "orbita", 0.1, 1 - tramo(T, parte, parte + 0.6))
		pon(C, "nucGira", 0.1, tieso)
		mas(C, "tz", 0.7 * sin(T * 47) * tramo(T, 0.25, cae) * tieso)
		for _, m in e.manos do
			mano(C, e, m.c, CFrame.new(m.casa), tieso, 6)
		end
		C.ojos = if T < cae then 1 + 0.8 * tramo(T, 0.2, cae) else 1.6
		-- la grieta: un hilo de luz que le baja por la máscara
		if T > 0.2 and T < cae + 0.05 and j.fase ~= 2 then
			local arriba = e.cabeza * ((V(0, 24.2, -6.3) - e.pv.Cabeza) * k)
			local abajo = e.cabeza * ((V(0.5, 24.2 - 7 * tramo(T, 0.2, cae), -6.3) - e.pv.Cabeza) * k)
			hilo(e, "grieta", LUZ, arriba, abajo, 0.4 + 0.6 * tramo(T, 0.2, cae))
		end
		-- 2. la máscara se le cae, rebota y se rompe
		if T >= cae and not e.sinMascara then
			local de = e.cabeza * CFrame.new((e.pv.Mascara - e.pv.Cabeza) * k)
			local s1 = T - cae
			local sueloY = j.suelo.Y + 1.2 * k
			local lejos, alto
			if s1 < 0.5 then -- cae
				lejos, alto = 6 * (s1 / 0.5), de.Position.Y + (sueloY - de.Position.Y) * (s1 / 0.5) ^ 2
			else -- un rebote
				local u = (s1 - 0.5) / 0.36
				lejos, alto = 6 + 3.5 * u, sueloY + 3.2 * 4 * u * (1 - u) * k
			end
			local cayendo = CFrame.new(de.Position.X, alto, de.Position.Z) * j.suelo.Rotation * CFrame.new(0, 0, -lejos * k) * gira(-200 * math.min(s1, 0.86), 0, 25 * s1)
			e.mascara = cayendo
			if una(g, "golpe", s1 >= 0.5) then
				local p = cayendo.Position
				polvo(p, 6, 14)
				Dibujo.sonido("aplauso", p, 1.4, 0.7)
			end
			if una(g, "rota", s1 >= 0.86) then
				local p = cayendo.Position
				e.sinMascara = true
				ver(e, "Mascara", false)
				polvo(p, 16, 24)
				Divino.toque(p, 0.8, LUZ)
				Dibujo.sacudir(0.4, p)
			end
		end
		-- 3. la noche le sube piso por piso
		if una(g, "noche", T >= cae + 0.1) and j.fase ~= 2 then
			e.cambiando = true
			local grupo = j.fases[2]
			if grupo then
				grupo.Parent = j.modelo
			end
			for _, n in NUEVAS do
				ver(e, n, false)
			end
			for _, m in e.manos do
				ver(e, m.s, false)
			end
		end
		if e.cambiando then
			local entre = (parte - cae - 0.3) / #PISOS
			for i, n in PISOS do
				if una(g, "piso" .. i, T >= cae + 0.2 + entre * i) then
					ver(e, n, false)
					ver(e, NUEVAS[i], true)
					local p = j.marcos[n]
					if p then
						Divino.toque(p * (e.pv[n] * k + V(0, 0, -6 * k)), 0.4, SOMBRA)
					end
					Dibujo.sonido("hondo", j.suelo.Position, 0.7 + 0.12 * i, 0.4)
				end
			end
		end
		mas(C, "sube", 0.35 * math.abs(vibra(T - cae - 0.2, 1, 1.2, 14)))
		-- 4. el disco se parte y a cada mano le nace su sombra
		local s2 = T - parte
		C.lunaAbre = if s2 < 0 then 0 else Curva.rebota(tramo(s2, 0, 0.7))
		C.luzDisco = if s2 < 0 then 0.6 + 1.2 * tramo(T, parte - 0.6, parte) else 2 - tramo(s2, 0, 0.5)
		pon(C, "anillo", -260, tramo(s2, 0, 0.1) * (1 - tramo(s2, 0.2, 1.2)))
		mas(C, "sube", 1.6 * sin(math.pi * tramo(s2, 0, 0.9)))
		mas(C, "tx", 7 * sin(math.pi * tramo(s2, 0, 0.7)))
		if una(g, "parte", s2 >= 0) then
			local p = e.disco
			Divino.toque(p, 1, LUZ)
			Divino.toque(p, 1, SOMBRA)
			Cine.impacto(p, Pixel.DIVINO[1])
			Dibujo.sacudir(0.9, p)
			Dibujo.sonido("aplauso", p, 0.5, 1.2)
			for _, m in e.manos do
				ver(e, m.s, true)
			end
		end
		C.nace = if s2 < 0 then 0.02 else 0.02 + 0.98 * Curva.pasa(tramo(s2, 0, 0.45))
		-- 5. alza las doce manos al sol y lo apaga
		local s3 = T - oscurece
		local alza = Curva.suave(tramo(s3, -0.75, -0.3)) * (1 - Curva.suave(tramo(s3, 0.35, 0.8)))
		local cierra = Curva.cae(tramo(s3, -0.1, 0.02)) * (1 - tramo(s3, 0.35, 0.8))
		for _, m in e.manos do
			local a = rad(m.lado * (18 + 24 * (m.fila - 1)))
			local p = V(sin(a) * 15, 16.5 + cos(a) * 10.5 - 4 * cierra, -3 - 1.5 * m.fila)
			local cf = CFrame.new(p) * apunta(e, m.c, V(sin(a) * 0.5, 1 - 0.7 * cierra, -0.2 - 0.8 * cierra).Unit, V(0, -cierra, -1))
			mano(C, e, m.c, cf, alza, 9)
			if s2 >= 0 then -- la sombra sale de su mano
				local nace = Curva.suave(tramo(s2, 0, 0.6))
				local ps = V(sin(a) * 20, 12 + cos(a) * 9 - 4 * cierra, 0)
				local reposa = CFrame.new(m.casa:Lerp(m.casaS, nace))
				sombra(C, e, m.c, reposa:Lerp(CFrame.new(ps) * apunta(e, m.c, V(sin(a) * 0.7, 1 - 0.7 * cierra, -0.8 * cierra).Unit, V(0, -cierra, -1)), alza), 1 - tramo(s3, 0.6, 1))
			end
		end
		mas(C, "cx", 14 * alza - 20 * cierra)
		mas(C, "tx", 4 * alza - 8 * cierra)
		if una(g, "apaga", s3 >= 0) then
			Divino.voz(alMundo(j, BOCA), j.suelo.LookVector, 30, SOMBRA)
			Cine.impacto(e.cabeza.Position, Pixel.ECLIPSE[2])
			Dibujo.sacudir(0.7, e.cabeza.Position)
		end
		-- ya es de noche: de aquí en adelante es el otro
		if una(g, "ya", s3 >= 0.45) then
			if j.fase ~= 2 then
				Marioneta.fase(j, 2)
			end
		end
	end,
}

-- El juicio: cara de ira, las medias lunas abiertas. La plaza revienta por mitades: las tres manos de luz de un lado caen juntas, luego
-- las tres de sombra del otro, y así dos veces; la media luna de ese lado se ladea y destella.
acciones.juicio = {
	sigue = 3.2, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local turnos: { number } = if type(g.d.turnos) == "table" then (g.d.turnos :: any) else { 1.6, 1.05, 0.95, 0.85 }
		local suyo = -(g.d.lado or 1) -- el lado de la luz, visto desde él (su izquierda es el +X del mundo cuando mira a la plaza)
		local u = tramo(T, 0.05, 0.45)
		C.cara = u * u + vibra(T - 0.45, 0.06, 12, 38)
		C.cy = C.cy * (1 - u)
		local w = Curva.suave(tramo(T, 0.2, 0.7))
		local cuando = -turnos[1]
		for i, aviso in turnos do
			local golpe = cuando + aviso -- cuándo revienta este turno
			local luz = i % 2 == 1
			local lado = if luz then suyo else -suyo
			local ts = t - golpe
			if ts > -aviso and ts <= (turnos[i + 2] and 0.5 or 0.9) then
				local sube = Curva.frena(tramo(ts, -aviso, -aviso + 0.4))
				local cae = Curva.cae(tramo(ts, -0.12, 0))
				local queda = 1 - Curva.suave(tramo(ts, 0.35, 0.8))
				for _, m in e.manos do
					if m.lado == lado then
						local arriba = V(lado * (11 + 4 * m.fila), 25 - 2.5 * m.fila, -5 - 2 * m.fila)
						local abajo = V(lado * (9 + 6 * m.fila), if luz then 3.4 else 1.8, -5 - 5 * m.fila)
						local cf = CFrame.new(arriba:Lerp(abajo, cae)) * apunta(e, m.c, V(lado * 0.3, 1 - cae, -0.3 - cae).Unit, V(0, 0.3 - 1.3 * cae, -1 + cae))
						if luz then
							mano(C, e, m.c, cf, sube * queda * w, 14)
						else
							sombra(C, e, m.c, cf, sube * queda)
						end
					end
				end
				local tumba = math.max(0, vibra(ts, 1.4, 3.5, 9)) + 0.3 * sube * (1 - cae)
				if lado > 0 then
					C.tumbaD = math.max(C.tumbaD, tumba)
				else
					C.tumbaI = math.max(C.tumbaI, tumba)
				end
				-- todo él condena ese lado: se alza apartándose y se deja caer hacia allá, con el manto detrás
				local pesa = cae * queda
				mas(C, "tz", -lado * (6 * sube * (1 - cae) - 15 * pesa))
				mas(C, "tor", V(lado * (4.5 * pesa - 2 * sube * (1 - cae)), 0, -1.5 * pesa))
				mas(C, "ty", -lado * 20 * (0.4 * sube * (1 - cae) + pesa))
				mas(C, "cy", -lado * 24 * math.max(sube * (1 - cae), pesa))
				mas(C, "tx", 4 * sube * (1 - cae) - 9 * pesa)
				mas(C, "sube", 1.2 * sube * (1 - cae) - 1.6 * pesa)
				if una(g, "revienta" .. i, ts >= 0) then
					local p = alMundo(j, V(lado * 15, 3, -10))
					Divino.toque(p, 1, if luz then LUZ else SOMBRA)
					Dibujo.sacudir(0.6, p)
					Dibujo.sonido("aplauso", p, if luz then 0.8 else 0.6, 1)
				end
			end
			cuando = golpe
		end
		C.lunaAbre = C.lunaAbre + 0.5 * w
		pon(C, "ojos", 1.6, w)
		pon(C, "sube", 1.2 + 0.3 * sin(T * 3), w)
		C.abanico = 1 + 0.12 * w
	end,
}

-- La constelación del Fénix: aprieta la pluma y, con la mano alta izquierda, dibuja en el aire el pájaro de siete puntas con un hilo de luz;
-- las estrellas caen mientras lo acaba y el trazo truena. Su sombra dibuja otro después.
local AVE = { V(-12, 20.5, -8), V(-7.5, 26.5, -9), V(-3, 22, -10), V(0, 19.5, -10.5), V(3, 22, -10), V(7.5, 26.5, -9), V(12, 20.5, -8) }
local function dibuja(e: Suyo, c: string, u: number, baja: number): (CFrame, Vector3, Vector3)
	local x = clamp(u, 0, 1) * (#AVE - 1)
	local i = math.min(math.floor(x), #AVE - 2)
	local de, a = AVE[i + 1], AVE[i + 2]
	local punta = de:Lerp(a, Curva.suave(x - i)) - V(0, baja, 0)
	local dedos = V(0.1, 0.5, -1).Unit
	return CFrame.new(punta - dedos * PUNTA) * apunta(e, c, dedos, ABAJO), de - V(0, baja, 0), punta
end
acciones.constelacion = {
	sigue = 3, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local traza: number, otra: number = g.d.traza or 0.9, g.d.otra or 1.7
		recuerda(j, C, g, t, tramo(T, 0, 0.25) * (1 - tramo(t, 0.2, 0.6)), 0.3)
		-- la de luz: dibuja del aviso a que cae la última estrella, y truena
		local u = tramo(t, -g.dur + 0.3, 0.56)
		local w = Curva.suave(tramo(T, 0.1, 0.35)) * (1 - Curva.suave(tramo(t, traza + 0.15, traza + 0.6)))
		local cf, de, punta = dibuja(e, "AI", u, 0)
		local chasquea = math.max(0, vibra(t - traza, 2.5, 6, 20))
		mano(C, e, "AI", cf * CFrame.new(0, chasquea, 0), w, 12)
		if T > 0.3 and t < traza then
			hilo(e, "ave", LUZ, alMundo(j, de), alMundo(j, punta), 0.4 + 0.6 * tramo(t, 0.5, traza))
			for n = 1, #AVE - 1 do -- lo ya dibujado se queda encendido en el aire hasta que truena
				if AVE[n + 1] ~= de and u * (#AVE - 1) >= n then
					hilo(e, "ave" .. n, LUZ, alMundo(j, AVE[n]), alMundo(j, AVE[n + 1]), 0.3 + 0.5 * tramo(t, 0.5, traza))
				end
			end
			carga(e, "pluma", LUZ, alMundo(j, punta), 0.15 + 0.3 * tramo(t, 0.5, traza))
		end
		if una(g, "truena", t >= traza) then
			Divino.toque(alMundo(j, punta), 0.9, "LUMBRE")
			Dibujo.sacudir(0.4, alMundo(j, punta))
		end
		-- la de sombra: lo mismo, más abajo, `otra` segundos después
		local ts = t - otra
		local us = tramo(ts, -g.dur + 0.3, 0.56)
		local ws = Curva.suave(tramo(ts, -g.dur + 0.1, -g.dur + 0.4)) * (1 - Curva.suave(tramo(ts, traza + 0.15, traza + 0.6)))
		local cs, des, puntas = dibuja(e, "AI", us, 9)
		sombra(C, e, "AI", cs * CFrame.new(-4, 0, 2), ws)
		if ts > -g.dur + 0.3 and ts < traza then
			hilo(e, "aveS", SOMBRA, alMundo(j, des + V(-4, 0, 2)), alMundo(j, puntas + V(-4, 0, 2)), 0.4 + 0.6 * tramo(ts, 0.5, traza))
			for n = 1, #AVE - 1 do
				if us * (#AVE - 1) >= n then
					hilo(e, "aveS" .. n, SOMBRA, alMundo(j, AVE[n] + V(-4, -9, 2)), alMundo(j, AVE[n + 1] + V(-4, -9, 2)), 0.3 + 0.5 * tramo(ts, 0.5, traza))
				end
			end
		end
		if una(g, "truenaS", ts >= traza) then
			Divino.toque(alMundo(j, puntas), 0.9, SOMBRA)
		end
		-- sigue con la cabeza lo que dibuja
		pon(C, "cx", 10, w)
		pon(C, "cy", 26 - 52 * u, w)
		mas(C, "ty", (12 - 24 * u) * w)
		mas(C, "tz", (5 - 10 * u) * w)
		mas(C, "tx", 6 * w - 9 * math.max(0, vibra(t - traza, 1, 5, 14)))
		mas(C, "sube", 1.2 * w - 1.5 * math.max(0, vibra(t - traza, 1, 5, 14)))
		amenaza(C, t, g.dur, 0.1)
	end,
}

-- La semilla del Dragón: aprieta el jade y lo avienta en arco; donde cae brota el cristal. Mientras el cristal siga plantado, el jade no
-- anda en su vuelta.
acciones.semilla = {
	sigue = 1.2, entra = 0.15, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local lugar: Vector3 = if typeof(g.d.lugar) == "Vector3" then g.d.lugar else alMundo(j, V(20, 0, -20))
		local alla = aqui(j, lugar)
		local dir = unidad(plano(alla), FRENTE)
		local suelta = g.dur * 0.5 -- cuándo se le va de la mano
		recuerda(j, C, g, t, tramo(T, 0, 0.25) * (1 - tramo(T, suelta - 0.2, suelta - 0.1)), 9)
		-- toma vuelo: el brazo se va atrás y afuera, el cuerpo se tuerce con él; luego avienta por encima y se va con el tiro
		local vuelo = Curva.suave(tramo(T, 0.1, suelta - 0.1))
		local lanza = Curva.cae(tramo(T, suelta - 0.1, suelta + 0.05))
		local sigueTiro = 1 - Curva.suave(tramo(t, 0.15, 0.6))
		local fin = V(0, 8, -5) + dir * 11
		local p = ALTO:Lerp(V(16, 22, 5), vuelo):Lerp(fin, lanza) + V(0, 5 * sin(math.pi * lanza), 0)
		local dedos = V(0.3, 1, 0.5):Lerp(dir + V(0, -0.45, 0), lanza).Unit
		mano(C, e, "AD", CFrame.new(p) * apunta(e, "AD", dedos, (dir + V(0, 0.6, 0)).Unit), tramo(T, 0.05, 0.2) * sigueTiro, 22)
		mas(C, "ty", (-22 * vuelo * (1 - lanza) + 16 * lanza) * sigueTiro)
		mas(C, "tx", (8 * vuelo * (1 - lanza) - 13 * lanza) * sigueTiro)
		mas(C, "sube", (1.2 * vuelo * (1 - lanza) - 1 * lanza) * sigueTiro)
		mas(C, "cx", (8 * vuelo * (1 - lanza) - 8 * lanza) * sigueTiro)
		if T >= suelta then
			local alta = e.manos[1]
			local de = (alta.en * alta.inv:Inverse()) * (PALMA * e.k)
			local sale: Vector3 = g.d._sale or de
			g.d._sale = sale
			local u = tramo(T, suelta, g.dur)
			if t < 0.05 then
				e.relFija = CFrame.new(sale:Lerp(lugar + V(0, 2 * e.k, 0), u) + V(0, 16 * sin(math.pi * u) * e.k, 0)) * j.suelo.Rotation * gira(540 * u, 0, 200 * u)
				C.toma, C.relB = 1, 1
			else -- ya brotó: se queda sin reliquia hasta que le arranquen el cristal
				e.relFija = CFrame.new(lugar)
				e.relTalla = 0.02
			end
		end
		-- la mano que dibuja en el piso señala dónde va a caer
		local senala = Curva.suave(tramo(T, 0.15, 0.45)) * (1 - Curva.suave(tramo(t, 0.1, 0.6)))
		local sitio = V(-13, 9, -4) + dir * 3
		mano(C, e, "BI", CFrame.new(sitio) * apunta(e, "BI", unidad(alla - sitio, FRENTE), ABAJO), senala, 7)
		pon(C, "cy", clamp(math.deg(math.atan2(-alla.X, -alla.Z)), -40, 40), senala)
		amenaza(C, t, g.dur, 0.12)
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe, g: Gesto)
			local lugar: Vector3 = if typeof(g.d.lugar) == "Vector3" then g.d.lugar else alMundo(j, V(20, 0, -20))
			Divino.toque(lugar + V(0, 2, 0), 0.9, "JADE")
			Dibujo.sacudir(0.4, lugar)
		end },
	},
}

-- Las medias lunas: se le desprenden del disco y dan vueltas como cuchillas sobre sus rayos, una de luz, alta y de canto, y otra de sombra,
-- acostada a ras del piso, al revés una de otra. Con las manos altas las va llevando.
acciones.lunas = {
	sigue = 6.2, entra = 0.2, sale = 0.5,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		local dura: number, sentido: number = g.d.dura or 5.4, g.d.sentido or 1
		local dir: Vector3 = if typeof(g.d.dir) == "Vector3" then unidad(plano(g.d.dir), j.suelo.LookVector) else j.suelo.LookVector
		local fin = Curva.suave(tramo(t, dura - 0.1, dura + 0.5))
		local seg = math.max(0, t)
		local aLuz, aSombra = -sentido * 80 + sentido * 33 * seg, sentido * 80 - sentido * 33 * seg
		local vaLuz, vaSombra = CFrame.Angles(0, rad(aLuz), 0) * dir, CFrame.Angles(0, rad(aSombra), 0) * dir
		local centro = j.suelo.Position
		local gira2 = T * 300
		local pl = centro + (vaLuz * 19 + V(0, 10, 0)) * e.k
		local ps = centro + (vaSombra * 19 + V(0, 1.7, 0)) * e.k
		e.lunaD = CFrame.lookAt(pl, pl + vaLuz:Cross(ARRIBA)) * CFrame.Angles(0, 0, rad(gira2))
		e.lunaI = CFrame.new(ps) * CFrame.Angles(-math.pi / 2, 0, rad(-gira2))
		C.lunaSuelta, C.lunaTalla, C.lunaV = Curva.pasa(tramo(T, 0.35, 1.2)) * (1 - fin), 1, 0
		C.luzDisco = 1.5
		-- las manos altas llevan cada una a la suya; las demás se recogen
		local w = Curva.suave(tramo(T, 0.3, 0.9)) * (1 - fin)
		for lado = -1, 1, 2 do
			local c = if lado > 0 then "AD" else "AI"
			local va = S_local(j, if lado > 0 then vaLuz else vaSombra)
			local p = V(va.X * 11, if lado > 0 then 23 else 15, va.Z * 11 - 1)
			mano(C, e, c, CFrame.new(p) * apunta(e, c, (va + V(0, if lado > 0 then 0.25 else -0.5, 0)).Unit, ABAJO), w, 5)
			if lado < 0 then
				sombra(C, e, "AI", CFrame.new(V(va.X * 14, 7, va.Z * 14)) * apunta(e, c, (va + V(0, -0.5, 0)).Unit, ABAJO), w)
			end
		end
		C.abanico = 1 - 0.12 * w
		pon(C, "cy", clamp(math.deg(math.atan2(-S_local(j, vaLuz).X, -S_local(j, vaLuz).Z)), -40, 40), w)
		mas(C, "tz", 3 * sin(t * 1.15) * w)
		pon(C, "ojos", 1.4, w)
		if una(g, "salen", T >= 0.35) then
			Divino.toque(e.disco, 0.7, LUZ)
			Dibujo.sonido("aplauso", e.disco, 0.9, 0.8)
		end
	end,
	marcas = {
		{ t = 0, haz = function(j: Jefe)
			Divino.voz(alMundo(j, BOCA), j.suelo.LookVector, 22, SOMBRA)
		end },
	},
}

-- ===== El último recuerdo =====
-- Las doce manos se cierran sobre la estrella y el disco se cierra detrás. Uno por uno le llegan al pecho los ocho recuerdos: las seis
-- reliquias, un puño de luz roja (la Guerra) y una lágrima (el Leviatán). Al final abre las doce manos y revienta.
local LLEGAN = { 1, 3, 2, 4, 0, 5, 0, 6 } -- qué reliquia llega con cada sello (Config.Sellos): 0 = la Guerra y el Leviatán, que no tienen
local TONOS = { "TURQUESA", "ALBA", "ARENA", "CELESTE", "SANGRE", "LUMBRE", "MAREA", "JADE" }
acciones.recuerdo = {
	sigue = 0.4, entra = 0.25, sale = 0.4,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local s = t + g.dur
		local junta: number, cada: number, todos: number = g.d.junta or 1.4, g.d.cada or 0.6, g.d.todos or (g.dur - 0.2)
		local abre = Curva.frena(tramo(s, todos - 0.05, todos + 0.12))
		local cierra = Curva.suave(tramo(s, 0.15, junta * 0.85)) * (1 - abre)
		local llenos = clamp((s - junta) / cada, 0, 8) -- cuántos recuerdos lleva
		local aprieta = 0.5 + 0.5 * tramo(s, todos - 1.6, todos - 0.1)
		-- el capullo: las de luz por dentro, las de sombra por fuera; tiembla cada vez más
		local estrella = V(0, 12.75, -5.2)
		-- cada recuerdo que llega le abre el capullo de un latido: se cuela la luz y vuelve a apretar
		local latido = 0
		for i = 1, 8 do
			local si = s - junta - (i - 1) * cada - cada * 0.9
			if si >= 0 and s < todos then
				latido = math.max(latido, exp(-si * 5))
			end
		end
		for _, m in e.manos do
			-- un botón de loto: las yemas se juntan arriba de la estrella y las manos bajan en abanico, palma contra ella
			local a = rad(m.lado * (20 + 36 * (m.fila - 1)) * (1 + 0.3 * latido - 0.1 * aprieta))
			local late = 0.35 * sin(s * (4 + llenos)) * (0.3 + 0.1 * llenos)
			local r = V(sin(a), cos(a), 0)
			local yemas = estrella + V(0, 5.2 + late + 1.5 * latido, -2.1 - 0.3 * m.fila - 0.8 * latido)
			local dedos = V(-sin(a), cos(a), 0.12)
			local cf = CFrame.new(yemas - dedos * PUNTA) * apunta(e, m.c, dedos, V(-m.lado * cos(a) * 0.4, -0.2, 1))
			local fuera = CFrame.new(HOMBROS + (m.casa - HOMBROS) * 1.45 + V(0, 2, -2)) * apunta(e, m.c, (r + V(0, 0.3, 0)).Unit, FRENTE)
			pon(C, m.c, cf, cierra)
			pon(C, m.c, fuera, abre * (1 - tramo(s, todos + 0.5, todos + 1.0)))
			C[m.kh] = if abre > 0 then 16 else 5
			-- las de sombra, otro abanico más abierto por detrás
			local b = rad(m.lado * (30 + 30 * (m.fila - 1)) * (1 + 0.4 * latido))
			local dedosS = V(-sin(b), cos(b), 0)
			local cs = CFrame.new(estrella + V(0, 9 + late + 2 * latido, -1) - dedosS * (PUNTA + 2)) * apunta(e, m.c, dedosS, V(0, -0.2, 1))
			sombra(C, e, m.c, cs:Lerp(CFrame.new(m.casaS + r * 5), abre), math.max(cierra, abre * (1 - tramo(s, todos + 0.5, todos + 1.0))))
		end
		-- el disco se cierra detrás y todo él se encoge sobre el pecho
		pon(C, "lunaAbre", 0, cierra)
		pon(C, "anillo", 20 + 60 * llenos, cierra)
		pon(C, "luzDisco", 0.5 + 0.22 * llenos, cierra)
		pon(C, "cy", 0, cierra)
		pon(C, "cx", -14 + 20 * abre, math.max(cierra, abre))
		pon(C, "tx", -6 + 10 * abre, math.max(cierra, abre))
		pon(C, "sube", -0.8 + 0.1 * llenos + 1.5 * abre, math.max(cierra, abre))
		pon(C, "ojos", 0.35 + 0.16 * llenos + 2 * abre, math.max(cierra, abre)) -- cada recuerdo lo enciende un poco más
		pon(C, "nucB", 0.8 + 0.15 * llenos + abre + latido, 1)
		mas(C, "ojos", 0.8 * latido)
		mas(C, "sube", 0.5 * latido)
		if s > junta * 0.6 and s < todos then -- la luz que guarda entre las manos: crece con cada recuerdo
			carga(e, "capullo", LUZ, alMundo(j, estrella + V(0, 5.2 + 1.5 * latido, -4.6)), clamp(0.04 + 0.05 * llenos + 0.2 * latido, 0, 0.7))
		end
		pon(C, "nucGira", 1 + llenos, 1)
		pon(C, "nucT", 1 + 0.06 * llenos + 0.5 * abre, 1)
		pon(C, "orbita", 1 + 0.5 * llenos, cierra)
		-- los ocho recuerdos, uno por uno
		local pecho = alMundo(j, estrella)
		for i = 1, 8 do
			local si = s - junta - (i - 1) * cada
			if si < 0 then
				break
			end
			local u = Curva.acelera(tramo(si, 0, cada * 0.9))
			local cual = LLEGAN[i]
			if cual > 0 then -- la reliquia deja su vuelta y se le mete entre las manos; ahí se queda hasta el final
				local r = e.reliquias[cual]
				if s < todos then
					local de: CFrame = g.d["_de" .. i] or r.en
					g.d["_de" .. i] = de
					r.fija = CFrame.new(de.Position:Lerp(pecho, u) + V(0, 5 * sin(math.pi * u) * e.k, 0)) * de.Rotation
					r.talla, r.b = 1 - 0.9 * u, 1.2 * (1 - u)
				else
					r.talla = Curva.suave(tramo(s, todos, todos + 0.4))
				end
			elseif i == 5 and si < cada then -- la Guerra: un puño de luz roja que se cierra
				C.rojo = sin(math.pi * tramo(si, 0, cada))
				carga(e, "guerra", "SANGRE", pecho + V(0, 0, -3 * e.k), sin(math.pi * tramo(si, 0, cada)))
			elseif i == 7 and si < cada then -- el Leviatán: una lágrima que le baja de la cara al pecho
				local ojo = e.cabeza * ((V(0, 21, -6.5) - e.pv.Cabeza) * e.k)
				llora(e, "lagrima", "MAREA", ojo:Lerp(pecho, u), 0.5)
			end
			if una(g, "llega" .. i, si >= cada * 0.9) then
				Divino.toque(pecho + V(0, 0, -3 * e.k), 0.4, TONOS[i])
				Dibujo.sonido("hondo", pecho, 0.8 + 0.12 * i, 0.5)
			end
			if si < cada * 1.6 then
				carga(e, "sello" .. i, TONOS[i], pecho + V(0, 0, -3 * e.k), 0.3 * (1 - tramo(si, cada, cada * 1.6)))
			end
		end
		if una(g, "todos", s >= todos) then
			Cine.impacto(pecho, Pixel.DIVINO[1])
			Divino.voz(alMundo(j, BOCA), j.suelo.LookVector, 34, tonoDe(j))
			Divino.toque(pecho, 1, LUZ)
			Divino.toque(pecho, 1, SOMBRA)
			Dibujo.sacudir(1, pecho)
			Dibujo.sonido("aplauso", pecho, 0.5, 1.3)
		end
	end,
}

-- Vacío (después del último recuerdo): se apaga, las reliquias se le caen, queda sentado en sus escalones con las manos tiradas y la estrella
-- afuera, latiendo despacio. En el segundo 0 se levanta.
acciones.vacio = {
	sigue = 0.8, entra = 0.25, sale = 0.7,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local T = t + g.dur
		local alza = Curva.suave(tramo(t, -0.6, 0.1))
		local w = Curva.suave(tramo(T, 0, 0.7)) * (1 - alza)
		tendido(j, C, T, t, 0.25)
		pon(C, "sube", -1.5, w)
		pon(C, "plie", 1, w)
		pon(C, "tx", -14, w)
		pon(C, "cx", -22, w)
		pon(C, "cz", -9, w)
		pon(C, "ojos", 0, w)
		pon(C, "pecho", 0.05, w)
		pon(C, "luzDisco", 0, w)
		pon(C, "desorden", 0, w)
		pon(C, "orbita", 0, w)
		pon(C, "relCae", 1, Curva.lineal(tramo(T, 0.2, 1.1)) * (1 - alza))
		pon(C, "nucB", 0.5 + 0.9 * math.max(0, sin(T * 1.9)) ^ 3, w) -- late despacio
		pon(C, "nucGira", 0.15, w)
		pon(C, "lunaAbre", 1.25, w)
	end,
}

-- ===== Su final ===== : sin estallar. Se apaga; las manos vuelven a juntarse como cuando dormía y se deshacen en luz, luego el disco, el manto
-- piso por piso, el pecho y la cara. Sólo queda la estrella: baja despacio hasta el piso y se apaga.
local SE_VAN: { { any } } = {
	{ 0.9, "ManoBajaD", "ManoBajaI", "SombraBajaD", "SombraBajaI" }, { 1.15, "ManoMediaD", "ManoMediaI", "SombraMediaD", "SombraMediaI" },
	{ 1.4, "ManoAltaD", "ManoAltaI", "SombraAltaD", "SombraAltaI" },
	{ 1.6, "ReliquiaCubo", "ReliquiaMascara", "ReliquiaEspada", "ReliquiaEngrane", "ReliquiaPluma", "ReliquiaJade", "BrilloCubo", "BrilloMascara", "BrilloEspada", "BrilloEngrane", "BrilloPluma", "BrilloJade" },
	{ 1.85, "LunaD", "LunaI", "AnilloMedio" }, { 2.05, "Disco", "Peldano1", "Peldano2", "Peldano3" },
	{ 2.3, "MantoBajo", "NocheMantoBajo" }, { 2.5, "MantoMedio", "NocheMantoMedio" }, { 2.7, "Regazo", "NocheRegazo" },
	{ 2.95, "Torso", "NocheTorso", "AreteD", "AreteI" }, { 3.3, "Cabeza", "NocheCabeza", "Mascara" },
}
local FIN = 4.5
acciones.muerte = {
	sigue = 3, entra = 0.25,
	poner = function(j: Jefe, C: Canales, t: number, _: number, g: Gesto)
		local e: Suyo = j.propio
		local T = t + g.dur
		e.muriendo = true
		local w = Curva.suave(tramo(T, 0, 0.8))
		-- se apaga y vuelve a ser la estatua
		dormido(j, C, w, w, w, w, w)
		pon(C, "cx", -16, w)
		pon(C, "cara", 0, 1)
		pon(C, "cy", 0, w)
		pon(C, "lunaAbre", 0, w)
		pon(C, "nace", 1, 1)
		for _, m in e.manos do
			C[m.kh] = 2.5
			sombra(C, e, m.c, dormida(e, m.c) * CFrame.new(0, 0, 1.5), w)
		end
		-- se deshace en luz, de las manos a la cara
		for i, x in SE_VAN do
			local cuando: number = x[1]
			local u = tramo(T, cuando, cuando + 0.4)
			if u > 0 then
				for n = 2, #x do
					e.encoge[x[n]] = math.max(0.02, 1 - u * u)
				end
			end
			if una(g, "va" .. i, T >= cuando + 0.3) then
				local p = j.marcos[x[2]]
				if p then
					local donde = p * (e.pv[x[2]] * e.k)
					Pixel.cubos(donde, 8, Pixel.tono(tonoDe(j)), 5, 0.5, 1.1, { sube = 9, cae = 0 } :: any)
				end
				for n = 2, #x do
					ver(e, x[n], false)
				end
			end
		end
		-- la estrella: sale del pecho antes de que se deshaga, se queda sola, baja y se apaga
		local sale = Curva.suave(tramo(T, 1.6, 2.6))
		-- baja despacio, late dos veces (cada latido más corto que el anterior) y se apaga
		local baja = Curva.suave(tramo(T, 2.9, 3.65))
		local function late(x: number): number
			return if x >= 0 then exp(-x * 6) else 0
		end
		local pulso = late(T - 3.72) + 0.8 * late(T - 4.03)
		local seVa = Curva.acelera(tramo(T, 4.22, 4.42))
		pon(C, "nuc", 1, sale)
		pon(C, "nucB", (0.55 + 0.25 * (1 - baja) + 1.4 * pulso) * (1 - seVa), 1)
		pon(C, "nucGira", 1 - 0.9 * tramo(T, 2.6, 3.7), 1)
		pon(C, "nucT", (1 + 0.25 * sale * (1 - baja) + 0.45 * pulso) * (1 - 0.97 * seVa), 1)
		e.estrellaBaja = baja
		for n, cuando in { 3.72, 4.03 } do
			if una(g, "late" .. n, T >= cuando) then
				Divino.toque(e.estrella, 0.3, LUZ)
				Dibujo.sonido("hondo", e.estrella, 1.1 - 0.15 * n, 0.7)
			end
		end
		if una(g, "apaga", T >= 4.3) then
			Pixel.cubos(e.estrella, 5, Pixel.DIVINO, 2, 0.35, 1.1, { sube = 7, cae = 0 } :: any)
			Dibujo.sonido("hondo", e.estrella, 1.5, 0.5)
		end
	end,
	marcas = {
		{ t = -2.65, haz = function(j: Jefe)
			local e: Suyo = j.propio
			Dibujo.sonido("hondo", e.cabeza.Position, 0.6, 1)
		end },
	},
}

-- ===== Fases y final =====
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
	table.clear(j.tallas)
	e.cambiando, e.sinMascara, e.mascara, e.estrellaBaja = false, false, nil, 0
	table.clear(e.encoge)
	if n == 1 then
		table.clear(e.saetas)
	end
	e.noche = if n == 2 then 1 else 0
	quitarVivo(e)
end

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

-- Las saetas no cortan lo que esté haciendo: las lleva `armar`, con la mano que tenga libre.
local OCUPAN: { [string]: boolean } = { palmada = true, rueda = true, llanto = true, mirada = true, juicio = true, recuerdo = true, rendido = true, aturdido = true, vacio = true, fase = true }
local aparte = {
	saeta = function(j: Jefe, dur: number, d: { [string]: any })
		local e: Suyo = j.propio
		local dir: Vector3 = if typeof(d.dir) == "Vector3" then unidad(plano(d.dir), j.suelo.LookVector) else j.suelo.LookVector
		local g = j.gesto
		local ocupada = g ~= nil and OCUPAN[g.nombre] == true
		local cual = if ocupada then "BI" else "MD"
		for _, x in e.saetas do -- dos seguidas: una con cada mano, si la otra está libre
			if x.mano == cual and x.sombra == (d.sombra == true) and not ocupada then
				cual = "BI"
			end
		end
		table.insert(e.saetas, { inicio = j.reloj, dur = dur, dir = dir, sombra = d.sombra == true, mano = cual, ya = false })
	end,
}
local Guion: Marioneta.Guion = { nuevo = nuevo, reposo = reposo, armar = armar, acciones = acciones, fase = fase, final = final, gira = 3.2, usa = Divino.usa, aparte = aparte, sinVelo = { recuerdo = true } }
return Guion
