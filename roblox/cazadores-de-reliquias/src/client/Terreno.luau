--!strict
-- Lo que viste a los dos terrenos de Compartido/Relieve (la selva y la zona roja): la orilla de cada escalón, las plantas y las losas de
-- los senderos. Los bloques que chocan los levanta el servidor (server/Terreno); cada terreno dice aquí con qué piezas se viste (Selva y
-- Roja). Paisaje les presta sus manos: `poner` una pieza y dejar algo para `luego`.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))

local Terreno = {}
local V = Vector3.new
local UNO = Vector3.one
export type Poner = (nombre: string, cf: CFrame, escala: Vector3, luz: Color3?, tinte: Color3?, sinSombra: boolean?) -> { BasePart }
export type Luego = (f: () -> (), x: number, z: number) -> () -- `x`, `z`: en qué parte del mapa va

local SUBE = Relieve.ESCALON
Terreno.PISO = -0.05 -- la cara de arriba del piso parejo (ver server/Terreno)
local PISO = Terreno.PISO

function Terreno.bloque(que: string, nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new(que) :: BasePart
	p.Name = nombre
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Color, p.Material = color, material
	p.Size, p.CFrame = tam, cf
	return p
end

-- ===== Orillas =====
-- Cada escalón lleva al frente su talud. Los que quedan en fila se juntan en tramos, para que las piezas embonen.
export type Orillas = {
	tierra: { string }, tierraChica: string, -- de un escalón: las de 8 de ancho y la de 4
	roca: { string }, rocaChica: string, -- de dos o más
	hondo: { string }?, hondoChica: string?, -- de un escalón, pero que da a la lava
	obra: string, -- las letras que traen su propia orilla
	playa: ((ancho: number, cf: CFrame) -> ())?, -- donde la arena baja al agua en rampa. `cf`: al pie, a la mitad y de cara al agua
}
type Tramo = { pie: CFrame, largo: number, sube: number, mas: number, menos: number, suerte: number, playa: boolean, hondo: boolean }
local RUMBOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function tramos(t: Relieve.Terreno, obra: string): { Tramo }
	local LADO, NX, NZ = t.Lado, t.NX, t.NZ
	local function escalon(k: number, i: number): number
		return if k >= 0 and k < NX and i >= 0 and i < NZ then buffer.readi8(t.niveles, i * NX + k) else 0
	end
	local function letra(k: number, i: number): string
		return string.sub(t.Filas[i + 1], k + 1, k + 1)
	end
	local lista: { Tramo } = {}
	for d, r in RUMBOS do
		local dx, dz = r[1], r[2]
		local porX = dx ~= 0
		local mira = CFrame.lookAlong(Vector3.zero, V(dx, 0, dz))
		local derecha = mira.RightVector -- hacia dónde crece su X
		local haciaMas = if porX then derecha.Z > 0 else derecha.X > 0
		local lineas = if porX then NX else NZ
		local hasta = if porX then NZ else NX
		for linea = 0, lineas - 1 do
			local vecina = linea + dx + dz
			if vecina < 0 or vecina >= lineas then
				continue -- el borde del terreno da a los acantilados: nadie lo ve
			end
			local desde: number, de: number, a: number, playa = 0, 0, 0, false
			for p = 0, hasta do
				local alto: number, bajo: number, arena = 0, 0, false
				if p < hasta then
					local k = if porX then linea else p
					local i = if porX then p else linea
					alto = escalon(k, i)
					bajo = escalon(k + dx, i + dz)
					local suelo = letra(k, i)
					if string.find(obra, suelo, 1, true) then
						alto = bajo
					end
					arena = bajo < 0 and alto == 0 and suelo == "a"
				end
				if alto > bajo and de > a and alto == de and bajo == a and arena == playa then
					continue -- sigue el mismo tramo
				end
				if de > a then
					-- ¿la esquina sale o entra en cada punta? Sale si ahí se acaba lo alto: hay que alargarse para que no quede un hueco
					local function sale(q: number): number
						local falta = if de - a > 1 then 1.1 else 0.6
						return if escalon(if porX then linea else q, if porX then q else linea) < de then falta else 0
					end
					local fin, inicio = sale(p), sale(desde - 1)
					local medio = (desde + p) / 2 * LADO
					local borde = (linea + (if dx + dz > 0 then 1 else 0)) * LADO
					table.insert(lista, {
						pie = mira + V(t.X0 + (if porX then borde else medio), a * SUBE + PISO + d * 0.012, t.Z0 + (if porX then medio else borde)),
						largo = (p - desde) * LADO, sube = de - a, mas = if haciaMas then fin else inicio, menos = if haciaMas then inicio else fin,
						suerte = desde * 7 + linea * 13 + d, playa = playa, hondo = a < 0,
					})
				end
				desde, playa = p, arena
				de = alto
				a = bajo
			end
		end
	end
	return lista
end
function Terreno.orillas(t: Relieve.Terreno, con: Orillas, poner: Poner, luego: Luego)
	for _, x in tramos(t, con.obra) do
		luego(function()
			if x.playa and con.playa then
				con.playa(x.largo + x.mas + x.menos, x.pie * CFrame.new((x.mas - x.menos) / 2, 0, 0))
				return
			end
			local estira = (x.largo + x.mas + x.menos) / x.largo
			local roca = x.sube > 1
			local alto = if roca then x.sube / 2 else x.sube
			local grandes, chica = con.tierra, con.tierraChica
			if roca then
				grandes, chica = con.roca, con.rocaChica
			elseif x.hondo and con.hondo and con.hondoChica then
				grandes, chica = con.hondo, con.hondoChica
			end
			local va, n, queda = -x.largo / 2 - x.menos, x.suerte, x.largo
			while queda > 0.1 do
				local ancho = math.min(8, queda)
				local w = ancho * estira
				poner(if ancho < 8 then chica else grandes[n % #grandes + 1], x.pie * CFrame.new(va + w / 2, 0, 0), V(estira, alto, 1), nil, nil, true)
				va, n, queda = va + w, n + 1, queda - ancho
			end
		end, x.pie.X, x.pie.Z)
	end
end

-- Donde dos suelos parejos se tocan (la nieve y el hielo del lago), un fleco encima de la raya: recta se ve como papel recortado.
-- `letras`: los suelos a los que se les mete el fleco; `largas`: las piezas de 8; `corta`: la de 4.
function Terreno.flecos(t: Relieve.Terreno, letras: string, largas: { string }, corta: string, poner: Poner, luego: Luego)
	local LADO, NX, NZ = t.Lado, t.NX, t.NZ
	local function suelo(k: number, i: number): (boolean, number)
		return string.find(letras, string.sub(t.Filas[i + 1], k + 1, k + 1), 1, true) ~= nil, buffer.readi8(t.niveles, i * NX + k)
	end
	for _, porX in { true, false } do -- las rayas que van a lo largo de X y luego las de Z
		local hasta = if porX then NX else NZ
		for linea = 0, (if porX then NZ else NX) - 2 do
			local desde: number, lado: number, nivel: number = 0, 0, 0 -- lado: 1, el otro suelo queda antes de la raya; -1, después; 0, no hay raya
			for p = 0, hasta do
				local es: number, alto: number = 0, 0
				if p < hasta then
					local a, deA = suelo(if porX then p else linea, if porX then linea else p)
					local b, deB = suelo(if porX then p else linea + 1, if porX then linea + 1 else p)
					if a ~= b and deA == deB then
						es, alto = if a then 1 else -1, deA
					end
				end
				if es == lado and alto == nivel then
					continue
				end
				if lado ~= 0 then
					local va, giro = desde, (if lado > 0 then 0 else math.pi) + (if porX then 0 else math.pi / 2)
					local y = nivel * SUBE + PISO + (if porX then -0.02 else 0.02) -- las que se cruzan en una esquina no quedan a la misma altura
					while va < p do
						local cuantos = math.min(2, p - va)
						local medio, raya = (va + cuantos / 2) * LADO, (linea + 1) * LADO
						local x, z = t.X0 + (if porX then medio else raya), t.Z0 + (if porX then raya else medio)
						local que = if cuantos < 2 then corta else largas[(linea * 5 + va) % #largas + 1]
						luego(function()
							poner(que, CFrame.new(x, y, z) * CFrame.Angles(0, giro, 0), UNO, nil, nil, true)
						end, x, z)
						va += cuantos
					end
				end
				desde, lado, nivel = p, es, alto
			end
		end
	end
end

-- Las losas de los caminos. `que`: su pieza.
function Terreno.senderos(t: Relieve.Terreno, que: string, poner: Poner, luego: Luego)
	for _, h in t.Huellas do
		luego(function()
			poner(que, CFrame.new(h[1], Relieve.piso(h[1], h[2]) - 0.1, h[2]) * CFrame.Angles(0, math.rad(h[3]), 0), UNO, nil, nil, true)
		end, h[1], h[2])
	end
end

-- ===== Tus pasos en lo hondo ===== : agua que salpica o lava que chisporrotea, y su sonido.
export type Vado = { p: BasePart, gotas: ParticleEmitter, s: Sound }
function Terreno.vado(donde: Instance, dibujo: string, color: Color3, brilla: number, ruido: string): Vado
	local p = Terreno.bloque("Part", "Vado", V(1.6, 0.1, 1.6), CFrame.new(), color, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, dibujo)
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.3, 0.45), NumberRange.new(1, 3), 9
	e.SpreadAngle = Vector2.new(40, 40)
	e.LightInfluence, e.LightEmission = 0.7 * (1 - brilla), 0.2 + 0.8 * brilla
	e.Parent = p
	local s = Instance.new("Sound")
	s.SoundId, s.Looped, s.Volume = Dibujo.ruido(ruido), true, 0
	s.RollOffMaxDistance = 80
	s.Parent = p
	p.Parent = donde
	return { p = p, gotas = e, s = s }
end
-- `moja`: si ahora mismo vas caminando por ahí.
function Terreno.pisar(x: Vado, moja: boolean, r: BasePart?, volumen: number, dt: number)
	if moja and r then
		x.p.CFrame = CFrame.new(r.Position.X, Relieve.AGUA + 0.3, r.Position.Z)
	end
	x.gotas.Enabled = moja
	local meta = if moja then volumen else 0
	if x.s.Volume ~= meta then
		x.s.Volume = if meta > x.s.Volume then math.min(meta, x.s.Volume + dt * 3) else math.max(meta, x.s.Volume - dt * 1.6)
	end
	if (x.s.Volume > 0) ~= x.s.Playing then
		x.s.Playing = x.s.Volume > 0
	end
end
-- ¿Vas caminando metido en lo hondo?
function Terreno.hundido(r: BasePart?, en: (number, number) -> boolean): boolean
	if not r then
		return false
	end
	local vel = r.AssemblyLinearVelocity
	return en(r.Position.X, r.Position.Z) and r.Position.Y < Relieve.AGUA + 3.6 and vel.X * vel.X + vel.Z * vel.Z > 9
end

return Terreno
