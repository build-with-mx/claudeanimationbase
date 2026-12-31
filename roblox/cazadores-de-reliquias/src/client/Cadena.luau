--!strict
-- La cadena de las Cadenas del Carcelero. En la mano cuelga con su propio peso: se queda atrás al correr, arrastra el candado por el piso y da
-- el tirón de cada golpe. Un ataque la estira hasta donde llega (`Cadena.estira`), con más eslabones si hacen falta, y al terminar cae desde
-- donde iba. Los eslabones de la mano van pegados a ella; los de más, sueltos en el mundo.
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Modelos = require(script.Parent:WaitForChild("Modelos"))

local Cadena = {}

local PESO, AIRE, PISO = 150, 2.4, 9 -- con qué fuerza cae; cuánto la frenan el aire y el piso
local PASO, TOPE = 1 / 60, 5 -- se calcula de a pasos iguales: en un aparato lento, varios por cuadro (a lo más tantos)
local VUELTAS = 9 -- cuántas veces por paso se le devuelve su largo a cada eslabón
local BRINCO = 14 -- si la mano aparece así de lejos de un cuadro a otro, el juego te llevó a otro lado: la cadena se va contigo
local LEJOS = 100 -- más allá de esto de la cámara se queda como estaba
local CUERPO = 1.3 -- no se le mete en el cuerpo a quien la trae
local ALTO = 3 -- del centro del cuerpo al piso
local CANDADO = 1.25 -- de donde cuelga el candado a su centro, que es lo que pesa
local MUCHOS = 46 -- a lo más tantos eslabones al estirarla
local FUERA = CFrame.new(0, -90, 0)
local ARRIBA = Vector3.new(0, 1, 0)

type Forma = (f: number, aro: Vector3) -> { Vector3 }
type Estira = { inicio: number, dura: number, forma: Forma, k: number }
type Viva = {
	personaje: Model, mano: BasePart, sarta: Modelos.Sarta,
	puntos: { Vector3 }, antes: { Vector3 }, -- dónde está cada nudo y dónde estaba un paso antes: el primero es el aro; el último, el candado
	sobra: number, -- lo que falta por calcular
	estira: Estira?,
	talla: number, -- de qué tamaño andan sus piezas (al estirarla son más gordas: a dieciséis studs se tienen que ver)
	extra: { { p: BasePart, base: CFrame } }, puestos: number, -- los eslabones de más y cuántos se ven
}
local vivas: { [Model]: Viva } = {}

local function largoDe(v: Viva, i: number): number
	return if i > #v.sarta.eslabones then CANDADO * v.sarta.k else Modelos.PASO_ESLABON * v.sarta.k
end

local function guardar(v: Viva)
	local partes, cfs = {}, {}
	for i = 1, v.puestos do
		partes[i], cfs[i] = v.extra[i].p, FUERA
	end
	v.puestos = 0
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
local function soltar(v: Viva)
	for _, x in v.extra do
		x.p:Destroy()
	end
	table.clear(v.extra)
	v.puestos = 0
end

-- Quien saca las Cadenas. Con `sarta` = nil, las guardó.
function Cadena.toma(personaje: Model, mano: BasePart?, sarta: Modelos.Sarta?)
	local vieja = vivas[personaje]
	if vieja then
		soltar(vieja)
	end
	vivas[personaje] = nil
	if not mano or not sarta then
		return
	end
	local aro = mano.CFrame * sarta.aro
	local v: Viva = { personaje = personaje, mano = mano, sarta = sarta, puntos = { aro.Position }, antes = {}, sobra = 0, estira = nil, talla = 1, extra = {}, puestos = 0 }
	for i = 1, #sarta.eslabones + 1 do -- nace estirada hacia donde apunta el mango, y cae
		v.puntos[i + 1] = v.puntos[i] + (aro.LookVector - ARRIBA * 0.6 * i).Unit * largoDe(v, i)
	end
	v.antes = table.clone(v.puntos)
	vivas[personaje] = v
end

-- Los que ya se fueron.
function Cadena.limpia()
	for personaje, v in vivas do
		if not personaje.Parent or not v.mano.Parent then
			soltar(v)
			vivas[personaje] = nil
		end
	end
end

-- El centro del aro de su mango: de ahí sale la cadena. nil si no la trae en la mano.
function Cadena.aro(personaje: Model?): Vector3?
	local v = if personaje then vivas[personaje] else nil
	return if v then (v.mano.CFrame * v.sarta.aro).Position else nil
end

-- Durante `t` segundos la cadena pasa por donde diga `forma(f, aro)`: una lista de puntos, del aro a la punta del candado, para cada momento `f`
-- (de 0 a 1). `k`: qué tan gordos se ven sus eslabones mientras tanto. Una nueva reemplaza a la que esté en curso. Al terminar, cae desde donde
-- iba. false = no la trae en la mano (o no ha llegado): el ataque tendrá que pintar otra cosa.
function Cadena.estira(personaje: Model?, t: number, forma: Forma, k: number?): boolean
	local v = if personaje then vivas[personaje] else nil
	if not v then
		return false
	end
	v.estira = { inicio = os.clock(), dura = t, forma = forma, k = k or 1.4 }
	return true
end

-- Pone cada pieza en su lugar, viendo hacia `rumbo`. Devuelve hacia dónde quedó su lado de arriba, para que la que sigue no se tuerza.
local function mira(p: Vector3, rumbo: Vector3, arriba: Vector3): (CFrame, Vector3)
	local lado = rumbo:Cross(arriba)
	if lado.Magnitude < 0.08 then
		lado = rumbo:Cross(if math.abs(rumbo.Y) < 0.8 then ARRIBA else Vector3.xAxis)
	end
	local alto = lado:Cross(rumbo).Unit
	return CFrame.lookAlong(p, rumbo, alto), alto
end
local function pega(v: Viva, desde: CFrame, partes: { Modelos.Pegada }, cf: CFrame)
	local va = desde * cf
	for _, x in partes do
		x.w.C0 = va * x.base
	end
end
-- De qué tamaño son las piezas pegadas a la mano.
local function agranda(v: Viva, k: number)
	if math.abs(v.talla - k) < 0.001 then
		return
	end
	local veces = k / v.talla
	v.talla = k
	local function una(partes: { Modelos.Pegada })
		for _, x in partes do
			x.p.Size *= veces
			x.base = CFrame.new(x.base.Position * veces) * x.base.Rotation
		end
	end
	for _, partes in v.sarta.eslabones do
		una(partes)
	end
	una(v.sarta.candado)
end

local GIRO = CFrame.Angles(0, 0, math.pi / 2)
-- Acomoda eslabones y candado a lo largo de una línea quebrada. Lo que no cabe en los de la mano lo ponen los de más.
local function tiende(v: Viva, linea: { Vector3 }, k: number, arriba: Vector3)
	local suyos = v.sarta.eslabones
	local hasta = { 0 } -- cuánto va recorrido en cada punto
	for i = 2, #linea do
		hasta[i] = hasta[i - 1] + (linea[i] - linea[i - 1]).Magnitude
	end
	local total, tramo = hasta[#linea], 2
	local function en(s: number): (Vector3, Vector3)
		while tramo < #linea and hasta[tramo] < s do
			tramo += 1
		end
		local a, b = linea[tramo - 1], linea[tramo]
		local largo = hasta[tramo] - hasta[tramo - 1]
		local rumbo = if largo > 0.001 then (b - a) / largo else v.mano.CFrame.LookVector
		return a + rumbo * (s - hasta[tramo - 1]), rumbo
	end
	agranda(v, k)
	local grande = v.sarta.k * k
	local paso, cuerpo = Modelos.PASO_ESLABON * grande, 1.7 * grande -- lo que mide el candado
	local cadena = math.max(0, total - cuerpo)
	local n = math.clamp(math.floor(cadena / paso + 0.5), 1, MUCHOS)
	local desde = v.mano.CFrame:Inverse()
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for i = 1, math.max(n, #suyos) do
		local cf: CFrame
		if i <= n then
			local p, rumbo = en((i - 0.5) / n * cadena)
			cf, arriba = mira(p, rumbo, arriba)
			if i % 2 == 1 then
				cf *= GIRO
			end
		else -- le sobran: se amontonan en el último
			local p, rumbo = en(cadena)
			cf = mira(p, rumbo, arriba)
		end
		if i <= #suyos then
			pega(v, desde, suyos[i], cf)
		else
			local x = v.extra[i - #suyos]
			if not x then
				local molde = suyos[1][1]
				local p = molde.p:Clone()
				for _, h in p:GetChildren() do
					if h:IsA("Weld") then
						h:Destroy()
					end
				end
				p.Anchored = true
				p.Parent = Dibujo.carpeta
				x = { p = p, base = molde.base }
				v.extra[i - #suyos] = x
			end
			if x.p.Size ~= suyos[1][1].p.Size then
				x.p.Size, x.base = suyos[1][1].p.Size, suyos[1][1].base
			end
			table.insert(partes, x.p)
			table.insert(cfs, cf * x.base)
		end
	end
	local usados = #partes
	for i = usados + 1, v.puestos do
		table.insert(partes, v.extra[i].p)
		table.insert(cfs, FUERA)
	end
	v.puestos = usados
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local p, rumbo = en(cadena)
	pega(v, desde, v.sarta.candado, (mira(p, rumbo, arriba)))
	-- los nudos se van con ella: al soltarse, cae desde ahí
	tramo = 2
	local s = 0
	for i = 2, #v.puntos do
		s += largoDe(v, i - 1)
		v.antes[i] = v.puntos[i]
		v.puntos[i] = (en(math.min(s, total)))
	end
	v.puntos[1], v.antes[1] = linea[1], linea[1]
end

-- Un paso de su propio peso.
local function pesa(v: Viva, aro: Vector3, piso: number, eje: Vector3?)
	local p, a = v.puntos, v.antes
	p[1], a[1] = aro, aro
	local frena = 1 - AIRE * PASO
	for i = 2, #p do
		local va = p[i] - a[i]
		if va.Magnitude > 3 then
			va = va.Unit * 3
		end
		local roza = if p[i].Y <= piso + 0.06 then 1 - PISO * PASO else 1
		a[i] = p[i]
		p[i] += Vector3.new(va.X * frena * roza, va.Y * frena - PESO * PASO * PASO, va.Z * frena * roza)
	end
	for _ = 1, VUELTAS do
		for i = 2, #p do
			local d = p[i] - p[i - 1]
			local m, largo = d.Magnitude, largoDe(v, i - 1)
			local falta = if m > 0.001 then d * (1 - largo / m) else ARRIBA * largo
			-- el aro no cede, y el candado pesa como tres eslabones
			local cede = if i == 2 then 0 elseif i == #p then 0.75 else 0.5
			p[i - 1] += falta * cede
			p[i] -= falta * (1 - cede)
		end
		for i = 2, #p do
			local q = p[i]
			if eje then
				local fuera = Vector3.new(q.X - eje.X, 0, q.Z - eje.Z)
				if fuera.Magnitude < CUERPO and q.Y < eje.Y + 1.5 and fuera.Magnitude > 0.01 then
					local borde = fuera.Unit * CUERPO
					q = Vector3.new(eje.X + borde.X, q.Y, eje.Z + borde.Z)
				end
			end
			p[i] = if q.Y < piso then Vector3.new(q.X, piso, q.Z) else q
		end
	end
	for i = 2, #p do -- con un tirón fuerte las vueltas no alcanzan: del aro a la punta, nadie queda más lejos de lo que mide
		local d = p[i] - p[i - 1]
		local m, tope = d.Magnitude, largoDe(v, i - 1) * 1.04
		if m > tope then
			p[i] = p[i - 1] + d * (tope / m)
		end
	end
end

local function mueve(v: Viva, dt: number, ahora: number, ojo: Vector3)
	local aro = (v.mano.CFrame * v.sarta.aro).Position
	if aro.X ~= aro.X or (aro - ojo).Magnitude > LEJOS then
		if v.puestos > 0 then
			guardar(v)
		end
		return
	end
	local raiz = v.personaje:FindFirstChild("HumanoidRootPart")
	local cuerpo = if raiz and raiz:IsA("BasePart") then raiz else nil
	-- el candado enseña su cara a quien va detrás de su dueño, y si apunta al frente, hacia arriba
	local arriba = if cuerpo then (ARRIBA * 0.5 - cuerpo.CFrame.LookVector).Unit else ARRIBA
	local va = aro - v.puntos[1]
	if va.Magnitude > BRINCO then
		for i, p in v.puntos do
			v.puntos[i], v.antes[i] = p + va, p + va
		end
	end
	local e = v.estira
	if e then
		local f = (ahora - e.inicio) / e.dura
		if f < 1 then
			local linea = e.forma(f, aro)
			if #linea >= 2 then
				tiende(v, linea, e.k, arriba)
				return
			end
		end
		v.estira = nil
		guardar(v)
	end
	agranda(v, 1)
	v.sobra = math.min(v.sobra + dt, PASO * TOPE)
	local pasos, de = math.floor(v.sobra / PASO), v.puntos[1]
	v.sobra -= pasos * PASO
	-- en el aire puede colgar más abajo de los pies
	local piso = if cuerpo then cuerpo.Position.Y - ALTO + 0.2 - (if math.abs(cuerpo.AssemblyLinearVelocity.Y) > 6 then 4 else 0) else -math.huge
	for i = 1, pasos do
		pesa(v, de:Lerp(aro, i / pasos), piso, if cuerpo then cuerpo.Position else nil)
	end
	-- cada pieza a su lugar: entre dos nudos, uno parado y uno acostado
	local desde, corre = v.mano.CFrame:Inverse(), aro - v.puntos[1]
	for i = 1, #v.puntos - 1 do
		local a, b = v.puntos[i], v.puntos[i + 1]
		a += corre * math.max(0, 1 - (i - 1) / 2) -- lo que la mano avanzó desde el último paso
		b += corre * math.max(0, 1 - i / 2)
		local d = b - a
		local rumbo = if d.Magnitude > 0.001 then d.Unit else -ARRIBA
		local cf: CFrame
		if i <= #v.sarta.eslabones then
			cf, arriba = mira(a + d / 2, rumbo, arriba)
			pega(v, desde, v.sarta.eslabones[i], if i % 2 == 1 then cf * GIRO else cf)
		else
			cf = mira(a, rumbo, arriba)
			pega(v, desde, v.sarta.candado, cf)
		end
	end
end

function Cadena.paso(dt: number, ahora: number, ojo: Vector3)
	for _, v in vivas do
		mueve(v, dt, ahora, ojo)
	end
end

return Cadena
