--!strict
-- Marioneta: mueve los cuerpos de los jefes grandes, hechos de muchas piezas. Cada jefe tiene su guion (carpeta Jefes), que
-- dice cómo respira, camina, pega, se transforma y cae; aquí está lo que todos comparten: armar el cuerpo, pasar de un
-- movimiento a otro sin brincos, resortes y curvas.
-- Un guion no mueve pieza por pieza: en cada cuadro llena unos pocos canales («qué tan alto», «dónde va la mano derecha»)
-- y luego los convierte en la postura. Así cualquier movimiento se mezcla con cualquier otro.
-- Las medidas van desde el piso, justo debajo del jefe, y su frente es -Z. Cuándo pega lo decide el servidor: en las
-- acciones el tiempo 0 es el golpe, lo de antes es negativo y se estira a lo que dure el aviso.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Marioneta = {}

export type Junta = { nombre: string, padre: string, pivote: Vector3, ida: CFrame, vuelta: CFrame }
export type Pieza = { p: BasePart, de: string, base: CFrame, tam: Vector3, talla: number }
export type Canales = { [string]: any }
type Resorte = { x: any, v: any }
export type Marca = { t: number, haz: (Jefe, Gesto) -> () }
export type Accion = {
	sigue: number, -- cuánto dura después del golpe
	entra: number?, sale: number?, -- en cuánto se mezcla con lo que estaba haciendo y con lo que sigue
	poner: (Jefe, Canales, number, number, Gesto) -> (), -- (jefe, canales, segundos desde el golpe, de 0 a 1 cuánto lleva del aviso, gesto)
	marcas: { Marca }?, -- lo que pasa en momentos exactos: sonidos, destellos, polvo
	-- Puede terminar su golpe mientras empieza otro igual (un puño baja y el otro ya va). Sólo mueve lo suyo y acaba en reposo.
	convive: boolean?,
	cambia: boolean?, -- ella misma enseña las piezas de la fase nueva, en su momento (la que se llama «fase» siempre)
}
-- `punto`: a dónde apunta, si el servidor lo dice (Tacticas.apuntar). Cada golpe tiene el suyo.
export type Gesto = { nombre: string, inicio: number, dur: number, d: { [string]: any }, accion: Accion, van: number, punto: Vector3? }
export type Guion = {
	nuevo: (Jefe) -> any, -- sus cosas propias
	reposo: (Jefe, Canales, number) -> (), -- llena todos los canales: quieto, caminando, mirando
	armar: (Jefe, Canales, number) -> (), -- de canales a `pose` y `libre`
	acciones: { [string]: Accion },
	fase: (Jefe, number) -> (), -- ya cambió de fase: qué piezas se ven
	final: (Jefe, string) -> (), -- se desarma; después de esto nadie más lo mueve
	gira: number?, -- qué tan rápido voltea (veces por segundo)
	empezada: ((Jefe) -> ())?, -- quien mira llegó con la pelea empezada: ya no está dormido (nadie va a ver cómo despierta)
	sinCuerpo: { [number]: boolean }?, -- fases en que su cuerpo no se ve, sólo las piezas de ésa (el huevo del Fénix)
	-- Movimientos de una sola parte del cuerpo (un tentáculo): (jefe, cuánto dura el aviso, lo demás que mandó el servidor). No
	-- interrumpen lo que hace el resto; el guion los lleva por su cuenta.
	aparte: { [string]: (Jefe, number, { [string]: any }) -> () }?,
	estampas: { [string]: string }?, -- con qué familia de dibujos grandes revienta cada color suyo (Pixel.viste)
	sinVelo: { [string]: boolean }?, -- acciones en las que, aunque esté cubierto, no se le pone el velo oscuro (hay algo que ver)
	usa: { kits: { string }?, dibujos: { string }? }?, -- formas y dibujos de sus efectos (además de los que comparten todos): se piden al acercarse
}
export type Jefe = {
	tipo: string, guion: Guion, modelo: Model, alto: number, k: number, -- k: cuánto se agrandó respecto a como se esculpió
	juntas: { Junta }, piezas: { Pieza }, fases: { [number]: Model }, luces: { [string]: { BasePart } }, tonos: { [string]: Color3 },
	reloj: number, andado: number, velocidad: number, suelo: CFrame, centro: CFrame, vista: Vector3?,
	pose: { [string]: CFrame }, libre: { [string]: CFrame }, marcos: { [string]: CFrame },
	-- Cuánto mide cada junta (con lo que lleva pegado) respecto a lo normal, alrededor de donde gira; no pasa a las que cuelgan
	-- de ella. `todo` encoge el cuerpo entero hacia `hacia`, un punto del mundo.
	tallas: { [string]: number }, todo: number, hacia: Vector3?, pivotes: { [string]: Vector3 },
	canal: Canales, desde: Canales, cambio: number, tarda: number,
	gesto: Gesto?, otros: { Gesto }, -- lo que hace, y lo que todavía no acaba de lo anterior
	fase: number, desdeFase: number, resortes: { [string]: Resorte }, propio: any, muerto: boolean,
	callado: boolean?, -- sólo se mueve: ni ruidos ni efectos de pelea (ver Espiritu)
	ritmo: number, -- qué tan aprisa va: lo dice cada gesto del servidor (ver Tacticas.ahora)
}

-- ===== Curvas ===== : de 0 a 1.
local Curva = {}
Marioneta.Curva = Curva
function Curva.lineal(x: number): number
	return x
end
function Curva.suave(x: number): number
	return x * x * (3 - 2 * x)
end
function Curva.frena(x: number): number
	return 1 - (1 - x) ^ 3
end
function Curva.acelera(x: number): number
	return x * x * x
end
function Curva.cae(x: number): number -- como algo muy pesado: tarda en soltarse y llega con todo
	return x ^ 5
end
function Curva.pasa(x: number): number -- se pasa un poco y regresa
	local y = x - 1
	return 1 + 2.7 * y * y * y + 1.7 * y * y
end
function Curva.rebota(x: number): number -- se pasa varias veces
	return if x <= 0 then 0 elseif x >= 1 then 1 else 2 ^ (-9 * x) * math.sin((x * 9 - 0.75) * 2.0944) + 1
end
function Curva.toma(x: number): number -- toma vuelo hacia atrás antes de arrancar
	return 2.7 * x * x * x - 1.7 * x * x
end
local CURVAS: { [string]: (number) -> number } = Curva :: any

local function tramo(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end
Marioneta.tramo = tramo
local function mezclar(a: any, b: any, f: number): any
	return if type(a) == "number" then a + (b - a) * f elseif type(a) == "boolean" then b else a:Lerp(b, f)
end
Marioneta.mezclar = mezclar
-- Valor en el tiempo `t` de una lista de claves { tiempo, valor, cómo llega a ella }. Sirve con números, puntos y posturas.
function Marioneta.claves(t: number, lista: { { any } }): any
	if t <= lista[1][1] then
		return lista[1][2]
	end
	for i = 2, #lista do
		local b = lista[i]
		if t < b[1] then
			local a = lista[i - 1]
			return mezclar(a[2], b[2], CURVAS[b[3] or "suave"]((t - a[1]) / (b[1] - a[1])))
		end
	end
	return lista[#lista][2]
end
-- Giro en grados.
function Marioneta.gira(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(x), math.rad(y), math.rad(z))
end

-- ===== Resortes ===== : exactos con cualquier tiempo entre cuadros (no explotan si el celular se traba).
-- `hz`: qué tan rápido responde; `freno`: 1 llega sin pasarse, 0.4 rebota.
local function resorte(r: Resorte, meta: any, hz: number, freno: number, dt: number): any
	local w = hz * 2 * math.pi
	local d, v = r.x - meta, r.v
	if freno < 1 then
		local e, wd = math.exp(-freno * w * dt), w * math.sqrt(1 - freno * freno)
		local s, c = math.sin(wd * dt), math.cos(wd * dt)
		local b = (v + d * (freno * w)) * (1 / wd)
		local x = (d * c + b * s) * e
		r.x, r.v = meta + x, (b * c - d * s) * (wd * e) - x * (freno * w)
	else
		local e, b = math.exp(-w * dt), v + d * w
		r.x, r.v = meta + (d + b * dt) * e, (v - b * (w * dt)) * e
	end
	return r.x
end
function Marioneta.resorte(j: Jefe, nombre: string, meta: any, hz: number, freno: number, dt: number): any
	local r = j.resortes[nombre]
	if not r then
		j.resortes[nombre] = { x = meta, v = meta * 0 }
		return meta
	end
	return resorte(r, meta, hz, freno, dt)
end
-- Lo deja justo ahí, sin inercia (o con la que se le diga).
function Marioneta.fijar(j: Jefe, nombre: string, valor: any, v: any?)
	j.resortes[nombre] = { x = valor, v = v or valor * 0 }
end
function Marioneta.empujar(j: Jefe, nombre: string, v: any)
	local r = j.resortes[nombre]
	if r then
		r.v += v
	end
end

-- ===== Armar =====
-- El cuerpo que trajo el servidor, si ya llegó completo.
function Marioneta.plantilla(tipo: string): Model?
	local carpeta = ReplicatedStorage:FindFirstChild("Cuerpos")
	local m = if carpeta then carpeta:FindFirstChild(tipo) else nil
	if not m or not m:IsA("Model") then
		return nil
	end
	local cuantas = 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			cuantas += 1
		end
	end
	return if cuantas == m:GetAttribute("Piezas") then m else nil
end

-- Lee el modelo que dejó listo el servidor (Plantillas). Con el atributo «Talla» sale más chico o más grande que en su pelea.
function Marioneta.nuevo(tipo: string, guion: Guion, m: Model, alto: number, medido: number): Jefe
	local sueltas: { Junta }, piezas: { Pieza } = {}, {}
	local luces: { [string]: { BasePart } }, tonos: { [string]: Color3 } = {}, {}
	local fases: { [number]: Model } = {}
	local dicha = m:GetAttribute("Talla")
	local talla = if type(dicha) == "number" then dicha else 1
	for _, p in m:GetDescendants() do
		local base = p:GetAttribute("Base")
		if not p:IsA("BasePart") or typeof(base) ~= "CFrame" then
			continue
		end
		local de, junta, padre, pivote, fase = p:GetAttribute("De"), p:GetAttribute("Junta"), p:GetAttribute("Padre"), p:GetAttribute("Pivote"), p:GetAttribute("Fase")
		if talla ~= 1 then
			base = base.Rotation + base.Position * talla
			pivote = if typeof(pivote) == "Vector3" then pivote * talla else nil
			p.Size *= talla
		end
		table.insert(piezas, { p = p, de = if type(de) == "string" then de else p.Name, base = base, tam = p.Size, talla = 1 })
		if type(junta) == "string" and typeof(pivote) == "Vector3" then
			local ida = CFrame.new(pivote)
			table.insert(sueltas, { nombre = junta, padre = if type(padre) == "string" then padre else "", pivote = pivote, ida = ida, vuelta = ida:Inverse() })
		end
		if p.Material == Enum.Material.Neon then
			local tono = "#" .. string.upper(p.Color:ToHex())
			luces[tono] = luces[tono] or {}
			table.insert(luces[tono], p)
			tonos[tono] = p.Color
		end
		if type(fase) ~= "number" and guion.sinCuerpo then
			fase = 0 -- el cuerpo también va en su grupo, para poder esconderlo
		end
		if type(fase) == "number" then
			local grupo = fases[fase]
			if not grupo then
				grupo = Instance.new("Model")
				grupo.Name = "Fase" .. fase
				fases[fase] = grupo
			end
			p.Parent = grupo
		end
	end
	-- cada quien después de aquello de lo que cuelga
	local orden: { Junta }, puestas: { [string]: boolean } = {}, { [""] = true }
	repeat
		local quedaban = #sueltas
		for i = #sueltas, 1, -1 do
			local x = sueltas[i]
			if puestas[x.padre] then
				puestas[x.nombre] = true
				table.insert(orden, x)
				table.remove(sueltas, i)
			end
		end
	until #sueltas == 0 or #sueltas == quedaban
	local j: Jefe = {
		tipo = tipo, guion = guion, modelo = m, alto = alto, k = alto / medido, juntas = orden, piezas = piezas, fases = fases, luces = luces, tonos = tonos,
		reloj = 0, andado = 0, velocidad = 0, suelo = CFrame.new(), centro = CFrame.new(), vista = nil, pose = {}, libre = {}, marcos = {},
		tallas = {}, todo = 1, hacia = nil, pivotes = {},
		canal = {}, desde = {}, cambio = -100, tarda = 0.1, gesto = nil, otros = {}, fase = 1, desdeFase = -100, resortes = {}, propio = nil, muerto = false, ritmo = 1,
	}
	for _, x in orden do
		j.pivotes[x.nombre] = x.pivote
	end
	j.propio = guion.nuevo(j)
	Marioneta.fase(j, 1)
	return j
end

-- Enseña sólo las piezas de su fase.
function Marioneta.fase(j: Jefe, n: number)
	j.fase, j.desdeFase = n, j.reloj
	if n == 1 then
		j.ritmo = 1
	end
	local sin = j.guion.sinCuerpo
	for i, grupo in j.fases do
		grupo.Parent = if i == n or i == 0 and not (sin and sin[n]) then j.modelo else nil
	end
	j.guion.fase(j, n)
end

-- Pinta todas las luces de un tono (el que traían de fábrica, «#17F2D4»). Sólo si cambia: cada pieza que cambia cuesta.
function Marioneta.luz(j: Jefe, tono: string, color: Color3)
	local lista, antes = j.luces[tono], j.tonos[tono]
	if lista and math.abs(color.R - antes.R) + math.abs(color.G - antes.G) + math.abs(color.B - antes.B) > 0.03 then
		j.tonos[tono] = color
		for _, p in lista do
			p.Color = color
		end
	end
end

local function cambiar(j: Jefe, tarda: number)
	j.desde = table.clone(j.canal)
	j.cambio, j.tarda = j.reloj, tarda
end
function Marioneta.gesto(j: Jefe, nombre: string, dur: number, d: { [string]: any }?)
	local suyo = if j.guion.aparte then j.guion.aparte[nombre] else nil
	if suyo then
		if not j.muerto then
			suyo(j, dur, d or {})
		end
		return
	end
	local accion = j.guion.acciones[nombre]
	if not accion or (j.muerto and nombre ~= "muerte") then
		return
	end
	cambiar(j, math.min(accion.entra or 0.18, dur * 0.6))
	local antes = j.gesto
	if not accion.convive then
		table.clear(j.otros)
	elseif antes and antes.accion.convive then
		table.insert(j.otros, antes)
	end
	j.gesto = { nombre = nombre, inicio = j.reloj, dur = dur, d = d or {}, accion = accion, van = 0, punto = nil }
end
-- Termina la acción en curso (se estrelló, lo interrumpieron).
function Marioneta.soltar(j: Jefe, tarda: number)
	cambiar(j, tarda)
	j.gesto = nil
	table.clear(j.otros)
end
-- Pone al día a dónde apunta cada golpe: `lee` contesta el punto que mandó el servidor para esa clave (o nada).
function Marioneta.apuntar(j: Jefe, lee: (string) -> Vector3?, dt: number)
	local function sigue(g: Gesto)
		local p = lee(g.d.mano or "")
		if p then
			local antes = g.punto
			g.punto = if antes then antes:Lerp(p, 1 - math.exp(-16 * dt)) else p
		end
	end
	if j.gesto then
		sigue(j.gesto)
	end
	for _, g in j.otros do
		sigue(g)
	end
end

-- Lo que un golpe hace en momentos exactos.
local function marcar(j: Jefe, g: Gesto)
	local marcas = g.accion.marcas
	if marcas and not j.callado then
		local t = j.reloj - g.inicio - g.dur
		while g.van < #marcas and t >= marcas[g.van + 1].t do
			g.van += 1
			marcas[g.van].haz(j, g)
		end
	end
end

-- Un cuadro. `centro`: el centro del cuerpo (lo que manda el servidor), mirando hacia donde mira.
function Marioneta.paso(j: Jefe, centro: CFrame, velocidad: number, real: number, partes: { BasePart }, cfs: { CFrame })
	local dt = real * j.ritmo
	j.reloj += dt
	j.centro = centro
	j.velocidad += (velocidad - j.velocidad) * (1 - math.exp(-9 * dt))
	j.andado += velocidad * real -- lo caminado es lo caminado: si no, resbalaría
	local mira = centro.LookVector
	local va = j.suelo.LookVector:Lerp(Vector3.new(mira.X, 0, mira.Z), 1 - math.exp(-(j.guion.gira or 6) * dt))
	local pos = centro.Position - Vector3.new(0, j.alto / 2, 0)
	j.suelo = CFrame.lookAt(pos, pos + (if va.Magnitude > 0.01 then va else mira))

	-- 1. los canales: lo de siempre, encima la acción, y mezclado con lo que venía haciendo
	local C: Canales = {}
	j.guion.reposo(j, C, dt)
	for i = #j.otros, 1, -1 do
		local o = j.otros[i]
		local t = j.reloj - o.inicio - o.dur
		if t > o.accion.sigue then
			table.remove(j.otros, i)
		end
	end
	for _, o in j.otros do -- del más viejo al más nuevo
		o.accion.poner(j, C, j.reloj - o.inicio - o.dur, math.clamp((j.reloj - o.inicio) / o.dur, 0, 1), o)
	end
	local g = j.gesto
	if g then
		local t = j.reloj - g.inicio - g.dur
		if t > g.accion.sigue then
			cambiar(j, g.accion.sale or 0.35)
			j.gesto = nil
		else
			g.accion.poner(j, C, t, math.clamp((j.reloj - g.inicio) / g.dur, 0, 1), g)
		end
	end
	local f = tramo(j.reloj, j.cambio, j.cambio + j.tarda)
	if f < 1 then
		f = Curva.suave(f)
		for nombre, valor in C do
			local antes = j.desde[nombre]
			if antes ~= nil then
				C[nombre] = mezclar(antes, valor, f)
			end
		end
	end
	j.canal = C

	-- 2. la postura y cada pieza en su lugar
	table.clear(j.pose)
	table.clear(j.libre)
	j.guion.armar(j, C, dt)
	local marcos = j.marcos
	for _, x in j.juntas do
		local libre = j.libre[x.nombre]
		if libre then
			marcos[x.nombre] = libre * x.vuelta
		else
			local padre = if x.padre == "" then j.suelo else marcos[x.padre]
			local pose = j.pose[x.nombre]
			marcos[x.nombre] = if pose then padre * x.ida * pose * x.vuelta else padre
		end
	end
	local todo, hacia = j.todo, j.hacia
	for _, z in j.piezas do
		if z.p.Parent then
			local marco = marcos[z.de] or j.suelo
			local cf, talla = marco * z.base, j.tallas[z.de] or 1
			if talla ~= 1 then
				cf = cf.Rotation + (marco * (j.pivotes[z.de] or Vector3.zero)):Lerp(cf.Position, talla)
			end
			if todo ~= 1 and hacia then
				cf = cf.Rotation + hacia:Lerp(cf.Position, todo)
				talla *= todo
			end
			if talla ~= z.talla then
				z.talla = talla
				z.p.Size = z.tam * math.max(talla, 0.02)
			end
			table.insert(partes, z.p)
			table.insert(cfs, cf)
		end
	end

	-- 3. lo que ocurre en momentos exactos (ya con el cuerpo en su lugar)
	for _, o in j.otros do
		marcar(j, o)
	end
	if j.gesto then
		marcar(j, j.gesto)
	end
end

-- Dónde está en el mundo un punto de una parte (el punto se da como en la escultura, con el jefe de pie).
function Marioneta.lugar(j: Jefe, junta: string, punto: Vector3): Vector3
	return (j.marcos[junta] or j.suelo) * (punto * j.k)
end

-- Suelta partes del cuerpo como trozos rígidos que salen volando desde el corazón (ver Pixel.trozos). Con una lista de
-- nombres suelta copias, porque el jefe puede volver a necesitar esas piezas; sin lista, se desarma todo lo que se ve.
function Marioneta.sueltos(j: Jefe, nombres: { string }?, fuerza: number): { { partes: { BasePart }, rel: { CFrame }, cf: CFrame, v: Vector3, w: Vector3, medio: number } }
	local azar = Random.new()
	local corazon = (j.suelo * CFrame.new(0, j.alto * 0.5, 0)).Position
	local por: { [string]: { BasePart } } = {}
	for _, z in j.piezas do
		if z.p.Parent and (not nombres or table.find(nombres, z.de)) then
			local lista = por[z.de] or {}
			por[z.de] = lista
			table.insert(lista, z.p)
		end
	end
	local trozos = {}
	for _, lista in por do
		local mayor = lista[1]
		for _, p in lista do
			if p.Size.Magnitude > mayor.Size.Magnitude then
				mayor = p
			end
		end
		local cf = mayor.CFrame
		local partes, rel = {}, {}
		for i, p in lista do
			rel[i] = cf:ToObjectSpace(p.CFrame)
			if nombres then
				local copia = p:Clone()
				copia.Parent = workspace:FindFirstChild("Efectos") or workspace
				partes[i] = copia
			else
				partes[i] = p
			end
		end
		local d = cf.Position - corazon
		d = if d.Magnitude > 0.5 then d.Unit else azar:NextUnitVector()
		table.insert(trozos, {
			partes = partes, rel = rel, cf = cf, v = (d + azar:NextUnitVector() * 0.35) * fuerza * azar:NextNumber(0.5, 1.1) + Vector3.new(0, fuerza * azar:NextNumber(0.25, 0.8), 0),
			w = azar:NextUnitVector() * azar:NextNumber(1.5, 6), medio = math.min(mayor.Size.X, mayor.Size.Y, mayor.Size.Z) * 0.5,
		})
	end
	return trozos
end

-- Su final: hace la acción «muerte» completa y se desarma. Desde aquí se mueve solo: el servidor ya lo quitó.
function Marioneta.morir(j: Jefe, familia: string, dura: number)
	j.ritmo = 1 -- cae con calma
	Marioneta.gesto(j, "muerte", dura, { familia = familia })
	j.muerto = true
	local quieto = j.centro
	local van = 0
	local con: RBXScriptConnection
	con = RunService.PreRender:Connect(function(dt)
		van += dt
		local partes: { BasePart }, cfs: { CFrame } = {}, {}
		if van < dura then
			Marioneta.paso(j, quieto, 0, dt, partes, cfs)
			workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		else
			con:Disconnect()
			j.guion.final(j, familia)
		end
	end)
end

return Marioneta
