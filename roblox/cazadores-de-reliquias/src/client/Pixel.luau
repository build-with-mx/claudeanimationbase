--!strict
-- Efectos de cuadritos para los jefes: ondas cuadradas que corren por el piso, cubos que saltan y rebotan, rayos de
-- bloques, losas que brincan y pedazos de cuerpo que caen. Todo con piezas de luz: las que más se repiten se reutilizan,
-- y un solo reloj las mueve a todas juntas. Aquí no hay reglas del juego.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local azar = Dibujo.azar

local Pixel = {}
local V, C = Vector3.new, Color3.fromHex
local NEON, LISO = Enum.Material.Neon, Enum.Material.SmoothPlastic
local BLOQUE = Enum.PartType.Block
local PISO = 0.42 -- por encima de los adornos del suelo; a esta altura van también los avisos

-- Del más claro al más oscuro.
export type Colores = { Color3 }
Pixel.ORO = { C("#FFEFA0"), C("#FFD24A"), C("#FFAE22"), C("#E8780E") } :: Colores
Pixel.BRASA = { C("#FFD36A"), C("#FF9A2E"), C("#FF5A1E"), C("#B8240C") } :: Colores
Pixel.TURQUESA = { C("#E6FFFA"), C("#7CFFEA"), C("#17F2D4"), C("#0A8F86") } :: Colores
Pixel.PIEDRA = { C("#D9B07A"), C("#B58A58"), C("#8E6A44"), C("#5E4630") } :: Colores

local TONOS: { [string]: Colores } = { ORO = Pixel.ORO, BRASA = Pixel.BRASA, TURQUESA = Pixel.TURQUESA, PIEDRA = Pixel.PIEDRA }
-- Los colores por su nombre, como los manda el servidor.
function Pixel.tono(nombre: unknown): Colores
	return TONOS[nombre :: any] or Pixel.ORO
end

-- ===== Un solo reloj =====
-- Cada efecto vivo es una función: recibe el tiempo y las dos listas donde apunta qué pieza va a dónde. Termina con false.
type Paso = (number, { BasePart }, { CFrame }) -> boolean
local vivos: { Paso } = {}
function Pixel.animar(paso: Paso)
	table.insert(vivos, paso)
end
local function latir(dt: number)
	if #vivos == 0 then
		return
	end
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for i = #vivos, 1, -1 do
		if not vivos[i](dt, partes, cfs) then
			vivos[i] = vivos[#vivos]
			vivos[#vivos] = nil
		end
	end
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
RunService.PreRender:Connect(latir)

-- ===== Cubos que se reutilizan =====
local LEJOS = CFrame.new(0, 4000, 0)
local libres: { Part } = {}
local fuera = 0
local TOPE = 170 -- cubos sueltos a la vez: más no se notan y un celular sí los siente
local function prestar(color: Color3, tam: Vector3, material: Enum.Material?, transp: number?): Part?
	if fuera >= TOPE then
		return nil
	end
	fuera += 1
	local p = table.remove(libres)
	if not p then
		return Dibujo.parte(BLOQUE, tam, LEJOS, color, material or NEON, transp or 0)
	end
	p.Size, p.Color, p.Material, p.Transparency = tam, color, material or NEON, transp or 0
	return p
end
local function devolver(p: Part, partes: { BasePart }, cfs: { CFrame })
	fuera -= 1
	table.insert(libres, p)
	table.insert(partes, p)
	table.insert(cfs, LEJOS)
end

type Cubo = { p: Part, pos: Vector3, v: Vector3, giro: Vector3, eje: Vector3, tam: number, nace: number, vida: number, cae: number, etapa: number }
-- Cubitos que salen volando, rebotan en el piso y se achican en tres saltos (como en los juegos de cuadritos).
-- `fuerza`: qué tan lejos y alto; `hacia`: si se da, salen hacia allá.
function Pixel.cubos(pos: Vector3, cuantos: number, colores: Colores, fuerza: number, tam: number, vida: number, opciones: { hacia: Vector3?, abre: number?, cae: number?, material: Enum.Material?, radio: number?, sube: number? }?)
	local o = opciones or {} :: any
	local lista: { Cubo } = {}
	for _ = 1, Dibujo.cupo(cuantos) do
		local t = tam * azar:NextNumber(0.55, 1.35)
		local p = prestar(colores[azar:NextInteger(1, #colores)], V(t, t, t), o.material)
		if not p then
			break
		end
		local a = azar:NextNumber(0, math.pi * 2)
		local lado = V(math.cos(a), 0, math.sin(a))
		local hacia: Vector3? = o.hacia
		local v = if hacia then hacia * fuerza * azar:NextNumber(0.5, 1.15) + azar:NextUnitVector() * fuerza * (o.abre or 0.3)
			else lado * fuerza * azar:NextNumber(0.35, 1) + V(0, fuerza * azar:NextNumber(0.5, 1.2) * (o.sube or 1), 0)
		table.insert(lista, {
			p = p, pos = pos + lado * (o.radio or 0) * azar:NextNumber(0.6, 1), v = v, giro = azar:NextUnitVector() * azar:NextNumber(0, 3), eje = azar:NextUnitVector() * azar:NextNumber(3, 11),
			tam = t, nace = 0, vida = vida * azar:NextNumber(0.65, 1.1), cae = o.cae or 70, etapa = 0,
		})
	end
	Pixel.animar(function(dt, partes, cfs)
		for i = #lista, 1, -1 do
			local c = lista[i]
			c.nace += dt
			local f = c.nace / c.vida
			if f >= 1 then
				devolver(c.p, partes, cfs)
				table.remove(lista, i)
				continue
			end
			c.v -= V(0, c.cae * dt, 0)
			c.pos += c.v * dt
			local suelo = c.tam / 2 + 0.1
			if c.pos.Y < suelo and c.v.Y < 0 then
				c.pos = V(c.pos.X, suelo, c.pos.Z)
				c.v = V(c.v.X * 0.55, -c.v.Y * 0.42, c.v.Z * 0.55)
				c.eje *= 0.5
			end
			c.giro += c.eje * dt
			local etapa = if f > 0.84 then 2 elseif f > 0.62 then 1 else 0
			if etapa ~= c.etapa then
				c.etapa = etapa
				c.p.Size = Vector3.one * c.tam * (1 - etapa * 0.34)
			end
			table.insert(partes, c.p)
			table.insert(cfs, CFrame.new(c.pos) * CFrame.Angles(c.giro.X, c.giro.Y, c.giro.Z))
		end
		return #lista > 0
	end)
end
-- Cubitos que se juntan en un punto (alguien está tomando fuerza).
function Pixel.juntar(donde: () -> Vector3, radio: number, cuantos: number, colores: Colores, tam: number, dura: number)
	local lista: { { p: Part, de: Vector3, espera: number, t: number, giro: number } } = {}
	for i = 1, Dibujo.cupo(cuantos) do
		local t = tam * azar:NextNumber(0.6, 1.3)
		local p = prestar(colores[azar:NextInteger(1, #colores)], V(t, t, t))
		if p then
			local d = azar:NextUnitVector()
			table.insert(lista, { p = p, de = V(d.X, math.abs(d.Y) * 0.9 - 0.15, d.Z) * radio * azar:NextNumber(0.7, 1.1), espera = i / cuantos * dura * 0.65, t = 0, giro = azar:NextNumber(0, 6) })
		end
	end
	Pixel.animar(function(dt, partes, cfs)
		local centro = donde()
		for i = #lista, 1, -1 do
			local c = lista[i]
			c.t += dt
			local f = (c.t - c.espera) / (dura * 0.35)
			if f >= 1 then
				devolver(c.p, partes, cfs)
				table.remove(lista, i)
			elseif f > 0 then
				table.insert(partes, c.p)
				table.insert(cfs, CFrame.new(centro + CFrame.Angles(0, f * 1.6, 0):VectorToWorldSpace(c.de) * (1 - f * f)) * CFrame.Angles(c.giro + f * 5, f * 7, 0))
			end
		end
		return #lista > 0
	end)
end

-- ===== Cuadros de luz en el piso =====
type Marco = { barras: { Part }, grueso: number, alto: number }
local function marco(color: Color3, grueso: number, alto: number, transp: number?): Marco
	local barras = {}
	for i = 1, 4 do
		barras[i] = Dibujo.parte(BLOQUE, V(grueso, alto, grueso), LEJOS, color, NEON, transp or 0)
	end
	return { barras = barras, grueso = grueso, alto = alto }
end
-- Acomoda un marco: `medio` es la mitad de su lado; `base`, su centro en el piso.
local function medir(m: Marco, base: CFrame, medio: number, partes: { BasePart }, cfs: { CFrame })
	local g, h = m.grueso, m.alto
	for i, b in m.barras do
		local s = if i % 2 == 0 then 1 else -1
		if i <= 2 then
			b.Size = V(medio * 2 + g, h, g)
			table.insert(cfs, base * CFrame.new(0, h / 2, s * medio))
		else
			b.Size = V(g, h, math.max(0.05, medio * 2 - g))
			table.insert(cfs, base * CFrame.new(s * medio, h / 2, 0))
		end
		table.insert(partes, b)
	end
end
local function opacar(m: Marco, transp: number)
	for _, b in m.barras do
		b.Transparency = transp
	end
end
local function tirar(m: Marco)
	for _, b in m.barras do
		b:Destroy()
	end
end

-- Onda cuadrada que corre por el piso: hay que saltarla. Crece igual que la cuenta del servidor (medio lado = desde + vel·t).
function Pixel.onda(centro: Vector3, desde: number, hasta: number, vel: number, colores: Colores, giro: number?)
	local base = CFrame.new(centro.X, PISO, centro.Z) * CFrame.Angles(0, giro or 0, 0)
	local lista = {
		{ m = marco(colores[3], 1, 1.5), atras = 0, tr = 0 }, { m = marco(colores[1], 0.35, 1.75), atras = 0.25, tr = 0 }, -- el frente, con su filo claro
		{ m = marco(colores[2], 0.75, 0.8), atras = 2.3, tr = 0 }, { m = marco(colores[3], 0.7, 0.45), atras = 4.8, tr = 0.15 }, { m = marco(colores[4], 0.6, 0.28), atras = 7.8, tr = 0.4 },
	}
	local t, salto, apaga = 0, 0, 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local r = math.min(desde + vel * t, hasta)
		if r >= hasta then
			apaga += dt / 0.22
			if apaga >= 1 then
				for _, x in lista do
					tirar(x.m)
				end
				return false
			end
		end
		for _, x in lista do
			local suyo = r - x.atras * (1 - apaga * 0.6)
			if suyo > 0.6 then
				medir(x.m, base, suyo, partes, cfs)
			end
			if apaga > 0 then
				opacar(x.m, x.tr + (1 - x.tr) * apaga)
			end
		end
		salto += dt
		if salto > 0.07 and apaga == 0 then -- levanta cubitos al pasar
			salto = 0
			for _ = 1, 2 do
				local s = azar:NextNumber(-r, r)
				local lado = if azar:NextInteger(0, 1) == 0 then V(s, 0, if azar:NextInteger(0, 1) == 0 then r else -r) else V(if azar:NextInteger(0, 1) == 0 then r else -r, 0, s)
				Pixel.cubos(base * lado, 1, colores, 13, 0.75, 0.5, { cae = 60 })
			end
		end
		return true
	end)
end

-- Cuadros que nacen uno tras otro alrededor de un golpe y se apagan (no hacen daño: son adorno).
function Pixel.cuadros(centro: Vector3, tam: number, colores: Colores, dura: number)
	local base = CFrame.new(centro.X, PISO + 0.03, centro.Z)
	for i, medio in { 0.24, 0.5, 0.8, 1.1 } do
		local m = marco(colores[math.min(i, #colores)], tam * 0.055, 0.16 + (4 - i) * 0.05, if i == 4 then 0.35 else 0)
		local t = -(i - 1) * 0.045
		Pixel.animar(function(dt, partes, cfs)
			t += dt
			if t < 0 then
				return true
			end
			local f = t / dura
			if f >= 1 then
				tirar(m)
				return false
			end
			local crece = 1 - (1 - math.min(1, f * 3.2)) ^ 3
			medir(m, base, tam * medio * (0.35 + 0.65 * crece), partes, cfs)
			if f > 0.45 then
				opacar(m, math.floor((f - 0.45) / 0.55 * 4) / 4) -- se apaga a escalones
			end
			return true
		end)
	end
	local placa = Dibujo.parte(BLOQUE, V(tam * 1.5, 0.06, tam * 1.5), base, colores[3], NEON, 0.55)
	Dibujo.desvanecer(placa, dura * 0.8)
end

-- Aviso cuadrado: aquí va a pegar. Se llena desde el centro y termina justo en el golpe.
local ROJO, CLARO = Color3.fromRGB(255, 50, 40), Color3.fromRGB(255, 150, 120)
function Pixel.aviso(centro: Vector3, medio: number, dura: number, giro: number?): (Vector3?) -> ()
	local base = CFrame.new(centro.X, PISO, centro.Z) * CFrame.Angles(0, giro or 0, 0)
	local fondo = Dibujo.parte(BLOQUE, V(medio * 2, 0.1, medio * 2), base, ROJO, NEON, 0.78)
	local crece = Dibujo.parte(BLOQUE, V(1, 0.14, 1), base, ROJO, NEON, 0.5)
	local esquinas: { Part } = {}
	for i = 1, 8 do -- ocho rayitas: cada esquina lleva dos
		esquinas[i] = Dibujo.parte(BLOQUE, if i % 2 == 0 then V(medio * 0.5, 0.3, 0.45) else V(0.45, 0.3, medio * 0.5), base, CLARO, NEON, 0)
	end
	local t, fin = 0, false
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if t >= dura or fin then
			fondo:Destroy()
			crece:Destroy()
			for _, e in esquinas do
				e:Destroy()
			end
			return false
		end
		local f = t / dura
		local lado = math.max(0.5, medio * 2 * f)
		crece.Size = V(lado, 0.14, lado)
		table.insert(partes, fondo)
		table.insert(cfs, base)
		table.insert(partes, crece)
		table.insert(cfs, base * CFrame.new(0, 0.03, 0))
		local borde = medio * (1 + 0.16 * (1 - f)) -- las esquinas se cierran sobre el lugar
		for i, e in esquinas do
			local s, z = if i <= 4 then 1 else -1, if (i - 1) % 4 < 2 then 1 else -1
			table.insert(partes, e)
			table.insert(cfs, base * (if i % 2 == 0 then CFrame.new(s * (borde - medio * 0.25), 0.06, z * borde) else CFrame.new(s * borde, 0.06, z * (borde - medio * 0.25))))
		end
		return true
	end)
	return function(otro: Vector3?) -- moverlo (sigue a alguien) o quitarlo
		if otro then
			base = CFrame.new(otro.X, PISO, otro.Z) * CFrame.Angles(0, giro or 0, 0)
		else
			fin = true
		end
	end
end

-- ===== Golpes =====
-- Destello de bloques cruzados que aparece de golpe y se encoge.
function Pixel.destello(pos: Vector3, tam: number, colores: Colores, dura: number)
	local barras = {}
	for i, d in { V(1, 0.12, 0.12), V(0.12, 1, 0.12), V(0.12, 0.12, 1), V(0.62, 0.62, 0.1), V(0.4, 0.4, 0.4) } do
		barras[i] = { p = Dibujo.parte(BLOQUE, d * tam, CFrame.new(pos), colores[if i <= 3 then 2 elseif i == 4 then 3 else 1], NEON, if i == 4 then 0.35 else 0), d = d, r = if i == 4 then CFrame.Angles(0, 0, math.rad(45)) else CFrame.new() }
	end
	local t, giro = 0, CFrame.Angles(azar:NextNumber(0, 1.5), azar:NextNumber(0, 1.5), 0)
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local f = t / dura
		if f >= 1 then
			for _, b in barras do
				b.p:Destroy()
			end
			return false
		end
		local k = if f < 0.25 then 0.5 + f * 2.4 else 1.1 * (1 - (f - 0.25) / 0.75) ^ 1.5
		for _, b in barras do
			b.p.Size = b.d * tam * math.max(0.04, k)
			table.insert(partes, b.p)
			table.insert(cfs, CFrame.new(pos) * giro * b.r)
		end
		return true
	end)
end

-- Columna de luz cuadrada: sube de golpe y se adelgaza.
function Pixel.columna(pos: Vector3, lado: number, alto: number, colores: Colores, dura: number)
	local capas = { { k = 0.34, c = colores[1], tr = 0 }, { k = 0.68, c = colores[2], tr = 0.45 }, { k = 1, c = colores[3], tr = 0.72 } }
	local partesSuyas = {}
	for i, x in capas do
		partesSuyas[i] = Dibujo.parte(BLOQUE, V(1, 1, 1), LEJOS, x.c, NEON, x.tr)
	end
	local t = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local f = t / dura
		if f >= 1 then
			for _, p in partesSuyas do
				p:Destroy()
			end
			return false
		end
		local h = alto * math.min(1, f * 6)
		local ancho = if f < 0.16 then f / 0.16 * 1.2 else 1.2 * (1 - (f - 0.16) / 0.84) ^ 1.4
		for i, p in partesSuyas do
			local w = math.max(0.05, lado * capas[i].k * ancho)
			p.Size = V(w, h, w)
			table.insert(partes, p)
			table.insert(cfs, CFrame.new(pos.X, pos.Y + h / 2, pos.Z))
		end
		return true
	end)
end

-- Las losas del piso brincan alrededor del golpe, de adentro hacia afuera, con luz por debajo.
function Pixel.losas(centro: Vector3, medio: number, paso: number, alto: number, colores: Colores, luz: Color3)
	local n = math.max(1, math.floor(medio / paso))
	if Dibujo.cupo(10) < 6 then
		n = math.min(n, 1)
	end
	type Losa = { p: Part, b: Part, pos: Vector3, espera: number, inclina: Vector3, sube: number }
	local lista: { Losa } = {}
	for i = -n, n do
		for j = -n, n do
			local d = math.max(math.abs(i), math.abs(j))
			if d == 0 or (d == n and azar:NextNumber() < 0.35) then
				continue
			end
			local lado = paso * azar:NextNumber(0.74, 0.92)
			local grueso = azar:NextNumber(0.7, 1.3)
			local p = Dibujo.parte(BLOQUE, V(lado, grueso, lado), LEJOS, colores[azar:NextInteger(1, #colores)], LISO)
			local b = Dibujo.parte(BLOQUE, V(lado * 0.82, 0.25, lado * 0.82), LEJOS, luz, NEON)
			table.insert(lista, {
				p = p, b = b, pos = V(centro.X + i * paso, 0, centro.Z + j * paso), espera = (d - 1) * 0.045, sube = alto * azar:NextNumber(0.7, 1.15) * (1 - (d - 1) / (n + 1) * 0.5),
				inclina = V(-j, 0, i) / d * math.rad(azar:NextNumber(8, 24)),
			})
		end
	end
	local t = 0
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local quedan = false
		for _, x in lista do
			local s = t - x.espera
			local y, k = -1.2, 0
			if s > 0 and s < 0.95 then
				quedan = true
				if s < 0.5 then -- brinca y cae
					local f = s / 0.5
					y = 4 * x.sube * f * (1 - f) + 0.15
					k = math.sin(f * math.pi)
				else -- se hunde
					y = 0.15 - (s - 0.5) / 0.45 * 1.3
					k = 0.12
				end
			elseif s <= 0 then
				quedan = true
			end
			local cf = CFrame.new(x.pos + V(0, y, 0)) * CFrame.Angles(x.inclina.X * k, 0, x.inclina.Z * k)
			table.insert(partes, x.p)
			table.insert(cfs, cf)
			table.insert(partes, x.b)
			table.insert(cfs, if s < 0.5 then cf * CFrame.new(0, -x.p.Size.Y / 2 - 0.12, 0) else CFrame.new(x.pos - V(0, 2, 0)))
		end
		if not quedan then
			for _, x in lista do
				x.p:Destroy()
				x.b:Destroy()
			end
		end
		return quedan
	end)
end

-- Puñetazo contra el piso: destello, columna, cuadros de luz, losas que brincan y cubos por todos lados.
function Pixel.impacto(pos: Vector3, tam: number, colores: Colores, piedra: Colores?)
	local pie = V(pos.X, PISO, pos.Z)
	Pixel.cuadros(pie, tam, colores, 0.5)
	Pixel.destello(pie + V(0, tam * 0.18, 0), tam * 0.95, colores, 0.26)
	Pixel.columna(pie, tam * 0.24, tam * 1.05, colores, 0.34)
	Pixel.losas(pie, tam * 0.75, tam * 0.24, tam * 0.2, piedra or Pixel.PIEDRA, colores[3])
	Pixel.cubos(pie + V(0, 0.8, 0), math.floor(tam * 1.3), colores, tam * 1.9, tam * 0.07, 0.75, { radio = tam * 0.2 })
	Pixel.cubos(pie + V(0, 0.8, 0), math.floor(tam * 0.7), piedra or Pixel.PIEDRA, tam * 1.6, tam * 0.11, 1.15, { radio = tam * 0.3, material = LISO })
	Dibujo.destello(pie + V(0, 3, 0), colores[2], tam * 3.2, 0.35)
end

-- Un bloque de templo que cae del cielo y llega justo cuando termina el aviso.
local CAIDA = 0.5
function Pixel.caer(pos: Vector3, medio: number, dura: number, tono: unknown)
	local colores = Pixel.tono(tono)
	task.delay(math.max(0, dura - CAIDA), function()
		local lado = medio * 1.15
		local bloque: { { p: Part, cf: CFrame } } = {
			{ p = Dibujo.parte(BLOQUE, V(lado, lado, lado), LEJOS, Pixel.PIEDRA[2], LISO), cf = CFrame.new() },
			{ p = Dibujo.parte(BLOQUE, V(lado * 0.62, lado * 0.5, lado * 0.6), LEJOS, Pixel.PIEDRA[3], LISO), cf = CFrame.new(lado * 0.42, lado * 0.34, lado * 0.3) },
			{ p = Dibujo.parte(BLOQUE, V(lado * 0.5, lado * 0.6, lado * 0.55), LEJOS, Pixel.PIEDRA[1], LISO), cf = CFrame.new(-lado * 0.45, -lado * 0.1, -lado * 0.34) },
			{ p = Dibujo.parte(BLOQUE, V(lado * 1.03, lado * 0.12, lado * 1.03), LEJOS, colores[3], NEON), cf = CFrame.new(0, -lado * 0.18, 0) },
			{ p = Dibujo.parte(BLOQUE, V(lado * 0.12, lado * 1.03, lado * 1.03), LEJOS, colores[2], NEON), cf = CFrame.new(lado * 0.2, 0, 0) },
		}
		local estela = Dibujo.parte(BLOQUE, V(1, 1, 1), LEJOS, colores[3], NEON, 0.72)
		local giro = V(azar:NextNumber(-2, 2), azar:NextNumber(-1, 1), azar:NextNumber(-2, 2))
		local t = 0
		Pixel.animar(function(dt, partes, cfs)
			t += dt
			local f = t / CAIDA
			if f >= 1 then
				for _, b in bloque do
					b.p:Destroy()
				end
				estela:Destroy()
				Pixel.impacto(pos, medio * 1.45, colores)
				Dibujo.sonido("golpazo", pos, 1.05, 0.9)
				Dibujo.sonido("rocas", pos, 1.1, 0.7)
				Dibujo.sacudir(0.55, pos)
				return false
			end
			local y = lado / 2 + 95 * (1 - f * f)
			local queda = 1 - f
			local cf = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(giro.X * queda, giro.Y * queda, giro.Z * queda)
			for _, b in bloque do
				table.insert(partes, b.p)
				table.insert(cfs, cf * b.cf)
			end
			local alto = math.min(38, 95 * f * f + 2)
			estela.Size = V(lado * 0.7, alto, lado * 0.7)
			table.insert(partes, estela)
			table.insert(cfs, CFrame.new(pos.X, y + lado / 2 + alto / 2, pos.Z))
			return true
		end)
	end)
end

-- ===== Cubos con símbolo que vuelan ===== : el servidor dice cuándo chocan; mientras, cada pantalla los mueve sola.
type Vuelo = { piezas: { { p: Part, cf: CFrame } }, pos: Vector3, dir: Vector3, vel: number, queda: number, giro: number, colores: Colores, suelta: number }
local vuelos: { [number]: Vuelo } = {}
function Pixel.proyectil(id: number, pos: Vector3, dir: Vector3, vel: number, alcance: number, tam: number, tono: unknown)
	local colores = Pixel.tono(tono)
	local c = { Dibujo.parte(BLOQUE, V(tam, tam, tam), CFrame.new(pos), Pixel.PIEDRA[3], LISO) }
	local piezas = { { p = c[1], cf = CFrame.new() } }
	for i, d in { V(1.14, 0.44, 0.44), V(0.44, 1.14, 0.44), V(0.44, 0.44, 1.14) } do -- un cuadro de luz en cada cara
		piezas[i + 1] = { p = Dibujo.parte(BLOQUE, d * tam, CFrame.new(pos), colores[if i == 1 then 2 else 3], NEON), cf = CFrame.new() }
	end
	local v: Vuelo = { piezas = piezas, pos = pos, dir = dir, vel = vel, queda = alcance + 10, giro = azar:NextNumber(0, 6), colores = colores, suelta = 0 }
	vuelos[id] = v
	Pixel.animar(function(dt, partes, cfs)
		if vuelos[id] ~= v or v.queda <= 0 then
			for _, z in piezas do
				z.p:Destroy()
			end
			vuelos[id] = nil
			return false
		end
		v.pos += v.dir * v.vel * dt
		v.queda -= v.vel * dt
		v.giro += dt * 7
		local cf = CFrame.new(v.pos + V(0, math.sin(v.giro * 0.9) * 0.3, 0)) * CFrame.Angles(v.giro, v.giro * 0.7, 0)
		for _, z in piezas do
			table.insert(partes, z.p)
			table.insert(cfs, cf * z.cf)
		end
		v.suelta += dt
		if v.suelta > 0.09 then
			v.suelta = 0
			Pixel.cubos(v.pos, 1, colores, 3, tam * 0.34, 0.45, { cae = 8 })
		end
		return true
	end)
end
-- Chocó: revienta en cubitos. Devuelve si era uno de estos.
function Pixel.terminar(id: number): boolean
	local v = vuelos[id]
	vuelos[id] = nil
	if v then
		Pixel.destello(v.pos, 5, v.colores, 0.2)
		Pixel.cubos(v.pos, 9, v.colores, 19, 0.6, 0.5)
	end
	return v ~= nil
end

-- ===== Rayo de bloques =====
export type Rayo = { poner: (Vector3, Vector3, number) -> (), quitar: () -> () }
-- Se le dice en cada cuadro de dónde sale, hacia dónde va y cuánto mide. Es más ancho mientras más lejos.
-- `quema`: si pega en el piso, hasta dónde quema alrededor; ahí giran dos cuadros de luz.
function Pixel.rayo(ancho0: number, ancho1: number, colores: Colores, quema: number?): Rayo
	local TRAMOS = if Dibujo.cupo(10) > 5 then 9 else 5
	local CAPAS = { { k = 1, c = colores[4], tr = 0.6 }, { k = 0.7, c = colores[3], tr = 0.3 }, { k = 0.38, c = colores[1], tr = 0 } }
	local tramos: { { p: Part, k: number, n: number } } = {}
	for n = 1, TRAMOS do
		for _, x in CAPAS do
			table.insert(tramos, { p = Dibujo.parte(BLOQUE, V(1, 1, 1), LEJOS, x.c, NEON, x.tr), k = x.k, n = n })
		end
	end
	local anillos: { Marco } = {}
	for i = 1, 3 do
		anillos[i] = marco(colores[2], 0.5, 0.5, 0.15)
	end
	local pisa: { Marco } = if quema then { marco(colores[2], 0.45, 0.5), marco(colores[4], 0.7, 0.3) } else {}
	local desde, dir, largo, t, crece, quita, hay = Vector3.zero, V(0, 0, -1), 0, 0, 0, 0, false
	local medido = -1
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		if quita > 0 then
			quita += dt / 0.2
			if quita >= 2 then
				for _, x in tramos do
					x.p:Destroy()
				end
				for _, lista in { anillos, pisa } do
					for _, a in lista do
						tirar(a)
					end
				end
				return false
			end
		end
		if not hay then
			return true
		end
		crece = math.min(1, crece + dt / 0.12)
		local fuerza = crece * (if quita > 0 then 2 - quita else 1)
		local mira = CFrame.lookAt(desde, desde + dir)
		local paso = largo / TRAMOS
		local cambia = math.abs(fuerza - medido) > 0.02 or fuerza < 1
		medido = fuerza
		for i, x in tramos do
			local f = (x.n - 0.5) / TRAMOS
			local tiembla = 1 + 0.07 * math.sin(t * 47 + x.n * 2.3 + i)
			if cambia or i % 3 == math.floor(t * 30) % 3 then -- el grosor vibra, pero no todas las piezas en el mismo cuadro
				local w = math.max(0.05, (ancho0 + (ancho1 - ancho0) * f) * x.k * fuerza * tiembla)
				x.p.Size = V(w, w, paso * 1.03)
			end
			table.insert(partes, x.p)
			table.insert(cfs, mira * CFrame.new(0, 0, -(x.n - 0.5) * paso) * CFrame.Angles(0, 0, if x.k == 1 then math.floor(t * 12 + x.n) * 0.4 else 0))
		end
		for i, a in anillos do -- cuadros que corren a lo largo
			local f = (t * 1.5 + i / 3) % 1
			medir(a, mira * CFrame.new(0, 0, -f * largo) * CFrame.Angles(math.rad(90), 0, 0), (ancho0 + (ancho1 - ancho0) * f) * 0.72 * math.max(0.05, fuerza), partes, cfs)
		end
		local fin = desde + dir * largo
		for i, a in pisa do -- la esquina de cada cuadro llega justo hasta donde quema
			local medio = (quema or 1) * 0.72 * (1 + 0.1 * math.sin(t * 19 + i * 2)) * math.max(0.05, fuerza)
			medir(a, CFrame.new(fin.X, PISO + 0.02 * i, fin.Z) * CFrame.Angles(0, t * (if i == 1 then 3.4 else -2.2), 0), medio, partes, cfs)
		end
		return true
	end)
	return {
		poner = function(a: Vector3, d: Vector3, l: number)
			desde, dir, largo, hay = a, d, l, true
		end,
		quitar = function()
			if quita == 0 then
				quita = 1
			end
		end,
	}
end

-- ===== Pedazos de cuerpo que caen =====
export type Trozo = { partes: { BasePart }, rel: { CFrame }, cf: CFrame, v: Vector3, w: Vector3, medio: number }
-- Cada trozo es rígido (varias piezas juntas). Rebotan, ruedan, se quedan quietos y se hunden al final.
function Pixel.trozos(lista: { Trozo }, vida: number, alCaer: ((Vector3, number) -> ())?, alFinal: (() -> ())?)
	local t = 0
	local rebotes: { [Trozo]: number } = {}
	Pixel.animar(function(dt, partes, cfs)
		t += dt
		local hunde = math.max(0, t - vida)
		for _, x in lista do
			x.v -= V(0, 95 * dt, 0)
			local pos = x.cf.Position + x.v * dt
			local ang = x.w.Magnitude
			local giro = if ang > 0.01 then CFrame.fromAxisAngle(x.w / ang, ang * dt) * x.cf.Rotation else x.cf.Rotation
			if pos.Y < x.medio and hunde == 0 then
				pos = V(pos.X, x.medio, pos.Z)
				if x.v.Y < -14 then
					local n = (rebotes[x] or 0) + 1
					rebotes[x] = n
					local avisa = if n <= 2 then alCaer else nil
					if avisa then
						avisa(V(pos.X, PISO, pos.Z), x.medio / n)
					end
					x.v = V(x.v.X * 0.6, -x.v.Y * 0.3, x.v.Z * 0.6)
					x.w *= 0.55
				else -- ya en el piso: se frena y se acuesta parejo
					x.v = V(x.v.X * math.exp(-5 * dt), 0, x.v.Z * math.exp(-5 * dt))
					x.w *= math.exp(-7 * dt)
				end
			elseif hunde > 0 then
				pos = x.cf.Position - V(0, hunde * 9 * dt * 4, 0)
			end
			x.cf = CFrame.new(pos) * giro
			for i, p in x.partes do
				table.insert(partes, p)
				table.insert(cfs, x.cf * x.rel[i])
			end
		end
		if hunde > 0.9 then
			for _, x in lista do
				for _, p in x.partes do
					p:Destroy()
				end
			end
			if alFinal then
				alFinal()
			end
			return false
		end
		return true
	end)
end

-- ===== Partículas con dibujo =====
-- Las hojas de cuadritos las sube herramientas/modelos.py; el servidor deja su número en la carpeta Cuerpos. Sin ellas se usan las de Roblox.
local function hoja(nombre: string): string?
	local carpeta = ReplicatedStorage:FindFirstChild("Cuerpos")
	local id = carpeta and carpeta:GetAttribute("Hoja_" .. nombre)
	return if type(id) == "number" then "rbxassetid://" .. id else nil
end
export type Receta = {
	hoja: string, colores: { Color3 }, tam: { number }, vida: NumberRange, vel: NumberRange, abre: number?, cae: number?, freno: number?, luz: number?,
	ritmo: number?, transp: { number }?, giro: boolean?,
}
local REPUESTO: { [string]: string } = { chispa = Dibujo.CHISPA, polvo = Dibujo.HUMO, llama = Dibujo.LLAMA }
local function secuencia(v: { number }): NumberSequence
	local puntos = {}
	for i, x in v do
		puntos[i] = NumberSequenceKeypoint.new((i - 1) / (#v - 1), x)
	end
	return NumberSequence.new(puntos)
end
function Pixel.emisor(padre: Instance, r: Receta): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local propia = hoja(r.hoja)
	e.Texture = propia or REPUESTO[r.hoja] or Dibujo.CHISPA
	if propia then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	local tonos = {}
	for i, c in r.colores do
		tonos[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #r.colores - 1), c)
	end
	e.Color = if #tonos > 1 then ColorSequence.new(tonos) else ColorSequence.new(r.colores[1])
	e.Size = if #r.tam > 1 then secuencia(r.tam) else NumberSequence.new(r.tam[1])
	e.Transparency = if r.transp then secuencia(r.transp) else NumberSequence.new(0)
	e.Lifetime, e.Speed = r.vida, r.vel
	e.SpreadAngle = Vector2.new(r.abre or 180, r.abre or 180)
	e.Acceleration = V(0, -(r.cae or 0), 0)
	e.Drag = r.freno or 0
	e.LightEmission = r.luz or 0.8
	e.LightInfluence = if (r.luz or 0.8) > 0.4 then 0 else 1
	e.Rate = r.ritmo or 0
	e.Enabled = r.ritmo ~= nil
	if r.giro then
		e.Rotation = NumberRange.new(0, 360)
	end
	e:SetAttribute("Cuadro", true)
	e.Parent = padre
	return e
end
-- Ráfaga suelta en un punto.
function Pixel.rafaga(pos: Vector3, cuantas: number, r: Receta)
	local a = Dibujo.ancla(CFrame.new(pos))
	local e = Pixel.emisor(a, r)
	task.delay(0.05, e.Emit, e, cuantas) -- un emisor recién puesto necesita un par de cuadros
	task.delay(r.vida.Max + 0.4, a.Destroy, a)
end
-- Nube de polvo cuadrado a ras de piso.
local POLVO = { C("#CDB48C"), C("#A98F68"), C("#8A7354") }
function Pixel.polvo(pos: Vector3, cuantas: number, tam: number, fuerza: number, color: { Color3 }?)
	Pixel.rafaga(V(pos.X, PISO + tam * 0.3, pos.Z), cuantas, { hoja = "polvo", colores = color or POLVO, tam = { tam * 0.6, tam * 1.3, tam * 1.6 }, vida = NumberRange.new(0.45, 0.95), vel = NumberRange.new(fuerza * 0.4, fuerza), abre = 80, freno = 4, cae = -3, luz = 0, transp = { 0.15, 0.4, 1 } })
end

return Pixel
