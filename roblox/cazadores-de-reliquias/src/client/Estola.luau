--!strict
-- La serpiente que traes viva en los hombros mientras la Serpiente Emplumada es tu poder. Respira, voltea a ver al enemigo más cercano (o a ti,
-- de vez en cuando), se menea al correr y abre la boca cuando pegas. Al crecer para un ataque (ver Poderes/Serpiente) se va de tus hombros y
-- regresa al terminar. Va pegada a la parte de arriba del torso, como las capas: se calcula la línea de su cuerpo y cada pieza se acomoda en ella.
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))

local Estola = {}

local V = Vector3.new
local CHICA = 0.3 -- de qué tamaño va en los hombros; la grande es la de los ataques
local TRAMO = 3.25 -- lo que mide un tramo de su cuerpo, en grande
local BISAGRA = V(0, -0.375, -0.25) -- de la nuca a la quijada, en grande
local HOCICO = V(0, -0.2, -5.2) -- por donde saca la lengua, en grande
local LEJOS, CERCA = 90, 45 -- más allá de esto de la cámara se queda como estaba; y pasando lo segundo se mueve uno de cada tres cuadros
local VE = 45 -- a qué distancia nota a un enemigo
-- Las juntas de su cuerpo en reposo, de la nuca a la cola, vistas desde el centro del torso de un avatar normal (2 × 1.6 × 1): del hombro
-- derecho cruza la espalda hasta la cadera izquierda. LOMO: hacia dónde da el lomo en la cabeza, en cada tramo y en la cola.
local JUNTAS = { V(1.35, 1.43, -0.4), V(1.03, 1.11, 0.46), V(0.45, 0.5, 0.95), V(-0.23, -0.19, 0.95), V(-0.93, -0.86, 1) }
local LOMO = { V(0.1, 0.99, 0.1), V(0.11, 0.91, 0.39), V(0.07, 0.59, 0.81), V(-0.07, 0.06, 1), V(0, 0, 1), V(0.24, 0.6, 0.76) }
local COLA = V(-0.66, -0.5, 0.56).Unit -- hacia dónde cuelga la cola
local ANCHA = V(-0.69, 0.72, 0) -- a lo ancho del cuerpo, en la espalda: por ahí serpentea
local IZQUIERDA, DERECHA = -0.32, 2.35 -- cuánto voltea a cada lado: a la izquierda está tu cara; por la derecha alcanza a verte
local AMBAR = Color3.fromRGB(232, 70, 84)

type Pedazo = { p: BasePart, w: Weld, base: Vector3, tam: Vector3 }
type Viva = {
	personaje: Model, torso: BasePart, modelo: Model, roja: boolean, capa: boolean,
	cabeza: { Pedazo }, boca: { Pedazo }, tramos: { { Pedazo } }, cola: { Pedazo }, lengua: Pedazo,
	k: number, juntas: { Vector3 }, techo: number, -- su tamaño, su cuerpo a la medida de quien la trae y a qué altura queda el cuello
	fase: number, vel: Vector3, lado: number, alza: number, -- hacia dónde ve: cuánto a la derecha y cuánto hacia arriba
	ve: Vector3?, piensa: number, busca: number, -- a dónde ve, y cuándo lo vuelve a pensar
	mordio: number, silba: number, -- cuándo dio su última mordida y cuándo saca la lengua
	fuera: number, talla: number, -- hasta cuándo anda crecida en un ataque; 0 = guardada, 1 = entera
	sola: boolean, -- quien la traía cayó: se va
	debe: number, turno: number, -- el tiempo que lleva sin moverse, y en cuál de los tres cuadros le toca
}
local vivas: { [Model]: Viva } = {}

local pedido = false
local esperan: { () -> () } = {}
-- Pide sus piezas, si no han llegado. `listo`: a quién avisarle cuando lleguen.
function Estola.pide(listo: (() -> ())?)
	if Modelos.hay("SerpienteTramo") then
		return
	end
	if listo then
		table.insert(esperan, listo)
	end
	if pedido then
		return
	end
	pedido = true
	task.spawn(function()
		local kit = Paisaje.recibir("PoderSerpiente")
		if kit then
			Modelos.alistar(kit)
		else
			pedido = false -- no llegó: a la próxima se vuelve a pedir
		end
		local quienes = esperan
		esperan = {}
		for _, f in if kit then quienes else {} do
			f()
		end
	end)
end

local function entre(x: number, a: number, b: number): number
	return math.clamp(if x == x then x else a, a, b)
end

-- Cada pieza nace guardada: aparece creciendo, ya en su lugar.
local function pedazos(m: Model, torso: BasePart, nombre: string, k: number, talla: number): { Pedazo }
	local _, partes = Modelos.pega(m, torso, CFrame.identity, nombre, k)
	local lista = {}
	for i, x in partes do
		lista[i] = { p = x.p, w = x.w, base = x.base.Position, tam = x.p.Size }
		x.p.Size *= math.max(talla, 0.02)
		x.p.Transparency = if talla < 0.03 then 1 else 0
	end
	return lista
end

-- Sus piezas a la medida de ese cuerpo, todavía sin ponérselas. `crecida`: con qué parte de su tamaño empieza.
local function arma(personaje: Model, torso: BasePart, roja: boolean, capa: boolean, crecida: number): Viva
	local o, a = if roja then "Rojo" else "", if roja then "Roja" else ""
	local talla = entre((torso.Size.X / 2 + torso.Size.Y / 1.6) / 2, 0.6, 1.8)
	local k = CHICA * talla
	local ancho, techo, espalda = torso.Size.X / 2, torso.Size.Y / 2, torso.Size.Z / 2
	local juntas = {}
	for i, p in JUNTAS do -- a la medida de su cuerpo: pegada al hombro, al cuello y a la espalda que tenga
		juntas[i] = V(p.X * ancho, techo - (0.8 - p.Y) * talla, if p.Z < 0 then p.Z * talla else math.min(1, p.Z / 0.5) * espalda + math.max(0, p.Z - 0.5) * talla)
	end
	local m = Instance.new("Model")
	m.Name = "Estola"
	local tramos = {}
	for i = 1, #JUNTAS - 1 do
		tramos[i] = pedazos(m, torso, "SerpienteTramo" .. o, k, crecida)
	end
	local cabeza, boca = pedazos(m, torso, "SerpienteCabeza" .. a, k, crecida), pedazos(m, torso, "SerpienteMandibula" .. a, k, crecida)
	local cola = pedazos(m, torso, "SerpienteCola" .. a, k, crecida)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = "Lengua", V(0.36, 0.14, 1.7) * k, AMBAR, Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Transparency = 1
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = torso, p
	w.Parent = p
	p.Parent = m
	local ahora = os.clock()
	return {
		personaje = personaje, torso = torso, modelo = m, roja = roja, capa = capa,
		cabeza = cabeza, boca = boca, tramos = tramos, cola = cola, lengua = { p = p, w = w, base = V(0, 0, -0.85) * k, tam = p.Size },
		k = k, juntas = juntas, techo = techo,
		fase = (#personaje.Name * 1.7) % 6.28, vel = Vector3.zero, lado = 0, alza = 0,
		ve = nil, piensa = ahora + 2, busca = 0, mordio = -9, silba = ahora + 3, fuera = 0, talla = crecida, sola = false,
		debe = 0, turno = #personaje.Name % 3,
	}
end
-- Quien la trae puesta. `roja`: ya despertó del todo (la guacamaya). `capa`: trae capa, y ella va por encima. Con `torso` = nil, se la quita.
function Estola.toma(personaje: Model, torso: BasePart?, roja: boolean, capa: boolean)
	local vieja = vivas[personaje]
	if torso and vieja and vieja.torso == torso and vieja.roja == roja and vieja.modelo.Parent == personaje then
		vieja.capa = capa
		return
	end
	if vieja then
		vivas[personaje] = nil
		vieja.modelo:Destroy()
	end
	if not torso then
		return
	end
	if not Modelos.hay("SerpienteTramo") then
		Estola.pide()
		return
	end
	local v = arma(personaje, torso, roja, capa, if vieja then vieja.talla else 0)
	v.fuera = if vieja then vieja.fuera else 0
	vivas[personaje] = v
	v.modelo.Parent = personaje
end

-- A quien se fue se le olvida; a quien cayó, lo deja.
function Estola.limpia()
	for personaje, v in vivas do
		if not personaje.Parent then
			vivas[personaje] = nil
		else
			local h = personaje:FindFirstChildOfClass("Humanoid")
			v.sola = h ~= nil and h.Health <= 0
		end
	end
end

-- Dónde está su cabeza y de qué tamaño: de ahí sale la grande. nil si no la trae puesta (o no ha llegado).
function Estola.cabeza(personaje: Model?): (CFrame?, number)
	local v = if personaje then vivas[personaje] else nil
	local x = if v then v.cabeza[1] else nil
	if not v or not x then
		return nil, CHICA
	end
	return v.torso.CFrame * x.w.C0 * CFrame.new(-x.base * v.talla), v.k
end
-- Crece y se va a pelear: se guarda durante `dura` segundos.
function Estola.sale(personaje: Model?, dura: number)
	local v = if personaje then vivas[personaje] else nil
	if v then
		v.fuera = math.max(v.fuera, os.clock() + dura)
	end
end
-- Una mordida al aire, junto con tu golpe.
function Estola.muerde(personaje: Model?)
	local v = if personaje then vivas[personaje] else nil
	if v then
		v.mordio = os.clock()
	end
end

-- Pone cada pieza en su lugar, viendo hacia `rumbo` y con el lomo hacia `lomo`.
local function mira(p: Vector3, rumbo: Vector3, lomo: Vector3): CFrame
	local lado = rumbo:Cross(lomo)
	if lado.Magnitude < 0.05 then
		lado = rumbo:Cross(V(0.31, 0.2, 0.93))
	end
	return CFrame.lookAlong(p, rumbo, lado:Cross(rumbo).Unit)
end
local function pon(lista: { Pedazo }, cf: CFrame, talla: number)
	for _, x in lista do
		x.w.C0 = cf * CFrame.new(x.base * talla)
	end
end
local function agranda(v: Viva, talla: number)
	local function una(lista: { Pedazo })
		for _, x in lista do
			x.p.Size = x.tam * math.max(talla, 0.02)
			x.p.Transparency = if talla < 0.03 then 1 else 0
		end
	end
	una(v.cabeza)
	una(v.boca)
	una(v.cola)
	for _, t in v.tramos do
		una(t)
	end
end

local function cercano(p: Vector3): Vector3?
	local carpeta = workspace:FindFirstChild("Enemigos")
	local quien, mejor: number = nil :: Vector3?, VE
	for _, r in if carpeta then carpeta:GetChildren() else {} do
		if r:IsA("BasePart") and r:GetAttribute("Caida") == nil then
			local d = (r.Position - p).Magnitude
			if d < mejor then
				quien, mejor = r.Position, d
			end
		end
	end
	return quien
end

local function mueve(v: Viva, dt: number, ahora: number, ojo: Vector3)
	local torso = v.torso
	-- guardada o entera: al volver, brinca un poquito más grande y se acomoda
	local meta = if ahora < v.fuera or v.sola then 0 else 1
	if v.talla ~= meta then
		local antes = v.talla
		v.talla = if meta == 0 then math.max(0, antes - dt * 11) else math.min(1, antes + dt * 3.4)
		agranda(v, if meta == 0 then v.talla else v.talla * (1 + math.sin(v.talla * math.pi) * 0.22))
		if meta == 1 and antes == 0 then
			local en = torso.CFrame * v.juntas[2]
			local c1, c2 = if v.roja then Color3.fromRGB(255, 96, 66) else Color3.fromRGB(46, 214, 220), if v.roja then Color3.fromRGB(255, 214, 74) else Color3.fromRGB(255, 122, 104)
			Vfx.chispas(en, Vector3.yAxis, 5, 12, 150, c1, c2)
		end
	end
	if v.talla <= 0 then
		return
	end
	-- cómo se mueve quien la trae, visto desde su cuerpo
	local vel = torso.CFrame:VectorToObjectSpace(torso.AssemblyLinearVelocity)
	vel = V(entre(vel.X, -60, 60), entre(vel.Y, -60, 60), entre(vel.Z, -60, 60))
	v.vel = v.vel:Lerp(vel, 1 - math.exp(-9 * dt))
	local prisa = math.min(1, V(v.vel.X, 0, v.vel.Z).Magnitude / 24)
	-- a dónde ve
	if ahora >= v.busca then
		v.busca = ahora + 0.4
		local quien = cercano(torso.Position)
		if quien then
			v.ve, v.piensa = quien, ahora + 1.5
		elseif ahora >= v.piensa then
			local cual = Dibujo.azar:NextNumber()
			v.piensa = ahora + 1.2 + Dibujo.azar:NextNumber() * 2.4
			v.ve = if cual < 0.24 and prisa < 0.3 then ojo else torso.CFrame:PointToWorldSpace(V(-6 + cual * 34, -4 + (cual * 97) % 11, -16))
		end
	end
	local lado, alza = 0.1, 0.05
	if v.ve then
		local a = torso.CFrame:PointToObjectSpace(v.ve) - v.juntas[1]
		local plano = math.sqrt(a.X * a.X + a.Z * a.Z)
		lado = math.atan2(a.X, -a.Z)
		lado = entre(if lado < -2.2 then DERECHA else lado, IZQUIERDA, DERECHA)
		alza = entre(math.atan2(a.Y, math.max(plano, 0.1)), -0.45, 0.6)
	end
	local sigue = 1 - math.exp(-6 * dt)
	v.lado += (lado - v.lado) * sigue
	v.alza += (alza - v.alza) * sigue
	-- la mordida: la cabeza se lanza con la boca abierta y regresa
	local m = (ahora - v.mordio) / 0.3
	local lanza = if m >= 0 and m < 1 then math.sin(math.min(1, m * 1.6) * math.pi) else 0
	lanza = math.max(0, lanza)
	local q, L = v.talla, v.k * TRAMO * v.talla
	-- el cuerpo: del hombro hacia la cola, cada junta a un tramo de la anterior
	local onda, amplia = ahora * (1.7 + prisa * 5.5) + v.fase, 0.035 + prisa * 0.075
	local js: { Vector3 } = table.clone(v.juntas)
	local respira = math.sin(ahora * 1.9 + v.fase) * 0.02
	js[2] = v.juntas[2] + V(0, respira, 0)
	for i = 3, #v.juntas do
		local s = (i - 2) / (#v.juntas - 2)
		local baja = math.max(0, v.techo - v.juntas[i].Y)
		local atras = baja * (if v.capa then 0.1 + prisa * 0.62 else prisa * 0.34) -- la capa se alza al correr, y ella va encima
		local busca = v.juntas[i] + ANCHA * math.sin(onda - i * 1.15) * amplia * (0.5 + s) * (v.k / CHICA)
			+ V(entre(-v.vel.X * 0.012, -0.35, 0.35) * s, entre(-v.vel.Y * 0.014, -0.4, 0.5) * s + respira, atras)
		local va = busca - js[i - 1]
		js[i] = js[i - 1] + (if va.Magnitude > 0.05 then va.Unit else COLA) * L
	end
	-- el cuello, que acompaña a la cabeza; y con un enemigo encima se yergue
	local reposo = (v.juntas[1] - v.juntas[2]).Unit
	local cuello = CFrame.Angles(0, -v.lado * 0.45, 0) * V(reposo.X, reposo.Y + v.alza * 0.3, reposo.Z)
	local ve = (CFrame.Angles(0, -v.lado + math.sin(ahora * 0.9 + v.fase) * 0.06, 0) * CFrame.Angles(v.alza + math.sin(ahora * 1.3 + v.fase) * 0.05, 0, 0)).LookVector
	js[2] += ve * lanza * 0.12 * (v.k / CHICA)
	js[1] = js[2] + cuello.Unit * L + ve * lanza * 0.24 * (v.k / CHICA)
	for i, t in v.tramos do
		pon(t, mira((js[i] + js[i + 1]) / 2, (js[i] - js[i + 1]).Unit, LOMO[i + 1]), q)
	end
	local fin = #js
	local menea = CFrame.Angles(math.sin(onda - 5.6) * (0.1 + prisa * 0.1), math.sin(onda - 4.9) * (0.16 + prisa * 0.2), 0)
	local cola = menea * V(COLA.X + entre(-v.vel.X * 0.012, -0.3, 0.3), COLA.Y * (1 - prisa * 0.6) + entre(-v.vel.Y * 0.012, -0.4, 0.5), COLA.Z + prisa * 0.9)
	pon(v.cola, mira(js[fin], -cola.Unit, LOMO[fin + 1]), q)
	local cf = mira(js[1], ve, LOMO[1])
	pon(v.cabeza, cf, q)
	-- la boca, y la lengua que se asoma de vez en cuando
	if ahora > v.silba + 0.5 then
		v.silba = ahora + 2.5 + Dibujo.azar:NextNumber() * 4
	end
	local s = (ahora - v.silba) / 0.5
	local silba = if s >= 0 and s < 1 and lanza == 0 then math.sin(s * math.pi) else 0
	local abre = 0.03 + 0.03 * math.sin(ahora * 1.9 + v.fase) + silba * 0.16 + lanza * 0.52
	pon(v.boca, cf * CFrame.new(BISAGRA * v.k * q) * CFrame.Angles(-abre, 0, 0), q)
	local lengua = v.lengua
	lengua.p.Transparency = if silba > 0.12 and q > 0.95 then 0 else 1
	if silba > 0.12 then
		lengua.w.C0 = cf * CFrame.new(HOCICO * v.k) * CFrame.Angles(math.sin(ahora * 40) * 0.22 - 0.12, 0, 0) * CFrame.new(lengua.base * silba)
	end
end

-- Puesta en la copia de un personaje (el menú): quieta y viendo al frente. false si sus piezas no han llegado: hay que pedirlas.
function Estola.luce(copia: Model, torso: BasePart, roja: boolean): boolean
	if not Modelos.hay("SerpienteTramo") then
		return false
	end
	local v = arma(copia, torso, roja, copia:FindFirstChild("Equipo") ~= nil, 1)
	v.busca, v.piensa, v.lado, v.alza = math.huge, math.huge, 0.25, 0.05
	mueve(v, 1 / 60, 0, torso.Position)
	local function pega(lista: { Pedazo }) -- fuera del mundo las uniones no acomodan nada: cada pieza va a su lugar a mano
		for _, x in lista do
			x.p.CFrame = torso.CFrame * x.w.C0
			x.w:Destroy()
		end
	end
	for _, lista in { v.cabeza, v.boca, v.cola } do
		pega(lista)
	end
	for _, t in v.tramos do
		pega(t)
	end
	v.lengua.p:Destroy()
	v.modelo.Parent = copia
	return true
end

local cuadro = 0
function Estola.paso(dt: number, ahora: number, ojo: Vector3)
	cuadro += 1
	for _, v in vivas do
		local lejos = (v.torso.Position - ojo).Magnitude
		if v.modelo.Parent and lejos < LEJOS then
			v.debe += dt
			if lejos < CERCA or (cuadro + v.turno) % 3 == 0 then
				mueve(v, math.min(v.debe, 0.25), ahora, ojo)
				v.debe = 0
			end
		end
	end
end

return Estola
