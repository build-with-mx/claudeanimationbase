--!strict
-- Maldición: la llamarada verde que grita, el tornado de arena con escarabajos, las manos de momia, la máscara del faraón que juzga
-- y la calavera gigante que se ríe sobre el vencido.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)
local VERDE, HONDO, PALIDO = Color3.fromRGB(24, 150, 56), Color3.fromRGB(14, 78, 54), Color3.fromRGB(226, 255, 150)
local ARENA = Color3.fromRGB(228, 188, 104)
local NOCHE = Color3.fromRGB(196, 224, 150)
local BRILLO = 1

local E = Estampas.de("Maldicion", { luz = VERDE, vivo = PALIDO, hondo = HONDO, derecho = true, brillo = BRILLO })

-- Hacia la derecha de quien mira la pantalla: las figuras van de frente a la cámara.
local function derecha(dir: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.RightVector else V(-dir.Z, 0, dir.X)
end
-- Arena que se levanta del piso.
local function arena(p: Vector3, n: number, radio: number)
	Vfx.polvo(p, n, radio, ARENA)
end
-- Manos de momia que brotan en rueda, una tras otra.
local function manos(s: Vector3, radio: number, n: number, alto: number, t: number, giro: number, cada: number)
	for i = 1, n do
		local a = giro + i / n * math.pi * 2
		task.delay((i - 1) * cada, E.columna, s + V(math.cos(a), 0, math.sin(a)) * radio, alto * azar:NextNumber(0.85, 1.1), t)
	end
end
-- El tornado de arena, de pie en `s` (o donde diga `sigue`).
local function tornado(s: Vector3, alto: number, t: number, sigue: (() -> Vector3)?)
	Vfx.dibujo("EstMaldicionTornado", s + ARRIBA * 0.4, alto, t, { pie = true, veces = 16, cabe = 0.45, sigue = sigue, espejo = azar:NextNumber() < 0.5, brillo = BRILLO, crece = { 0.2, 0.85, 1, 1.04, 1, 1.04, 1, 1.04, 1, 0.9, 0.45 } })
end
-- La mirada: un haz de lumbre de `de` a `a` que revienta donde llega.
local function haz(de: Vector3, a: Vector3, t: number)
	local cam = workspace.CurrentCamera
	local v = a - de
	local largo = v.Magnitude
	if cam then -- lo que mide visto desde la cámara
		local w = cam.CFrame:VectorToObjectSpace(v)
		largo = math.max(6, math.sqrt(w.X * w.X + w.Y * w.Y))
	end
	Vfx.dibujo("EstMaldicionHaz", (de + a) / 2, largo * 1.1, t, { cae = v.Unit, z = 2, ritmo = 0.7, brillo = BRILLO })
end
-- La calavera gigante, riéndose.
local function calavera(p: Vector3, tam: number, t: number, z: number, sigue: (() -> Vector3)?)
	Vfx.dibujo("EstMaldicionCalavera", p, tam, t, { veces = 15, z = z, brillo = BRILLO, crece = { 0.25, 0.95, 1.04, 1, 1, 1, 0.95 }, sigue = sigue })
end

local Maldicion = {}
Maldicion.usa = { kits = { "PoderFaraon" }, dibujos = Estampas.dibujos("Maldicion", "Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Tornado", "Haz", "Mascara", "Calavera") }
Maldicion.ataques = {
	-- Calavera espectral: la lumbre grita en la mano y de ahí sale el cráneo
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 10 + ARRIBA * 2.5
		E.golpe(p, 4.5 + d.rework, 0.34, -1)
		E.bocanadas(p + d.dir * 1.5, d.dir, 3 + d.rework, 24, 34, 2.4, 0.5)
		Vfx.chispas(p, d.dir, 5 + d.rework * 2, 44, 30, d.color2, d.color)
		sonido("soplo", d.pos, 1.5, 0.6)
		sonido("huesos", d.pos, 1.5, 0.5)
	end,
	-- Plaga de arena: el sello se enciende, se levanta el tornado con sus escarabajos y en cada golpe una mano de momia sale a sujetar
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local golpes, cada = 5, 0.3
		local dura = cada * (golpes - 1) + 0.35
		E.aura(d, 10, 0.5)
		E.sello(s, 2, r, dura + 0.45, -2.4)
		arena(s, 6, r * 0.6)
		sonido("viento", s, 0.8, 1.2)
		sonido("magia", s, 0.8, 0.5)
		task.wait(0.22)
		local alto = 21 + d.rework * 1.5
		tornado(s, alto, dura + 0.1)
		local desde, n, fase = os.clock(), 2 + d.rework, azar:NextNumber(0, 6)
		for i = 1, n do -- remolinos chicos que le dan la vuelta
			tornado(s, alto * 0.46, dura, function()
				local a = fase + i / n * math.pi * 2 + (os.clock() - desde) * 2.6
				return s + V(math.cos(a), 0, math.sin(a)) * r * 0.78 + ARRIBA * 0.4
			end)
		end
		E.huella(s, r * 0.9, dura + 1)
		task.wait(0.08)
		local giro = azar:NextNumber(0, 6)
		for golpe = 1, golpes do
			E.onda(s, r * 1.15, 0.5)
			local a = giro + golpe * 2.4
			local fuera = V(math.cos(a), 0, math.sin(a))
			E.columna(s + fuera * r * 0.62, 11 + d.rework * 1.5, 0.8)
			if d.rework >= 2 then
				E.columna(s - fuera * r * 0.62, 11, 0.8)
			end
			E.bocanadas(s + fuera * r * 0.62 + ARRIBA * 2, ARRIBA, 2, 16, 60, 3, 0.6)
			arena(s, 3, r * 0.8)
			Vfx.chispas(s + ARRIBA * 3, ARRIBA, 4 + d.rework * 2, 50, 70, d.color2, d.color)
			sonido("raspar", s, 0.8 + golpe * 0.06, 0.5)
			sacudir(0.15, s)
			task.wait(cada)
		end
		E.bocanadas(s + ARRIBA * 4, ARRIBA, 6, 30, 80, 4.5, 0.8)
		E.brasas(s + ARRIBA * 2, r * 1.2, 12, 1.2, d.color2)
		arena(s, 6, r)
	end,
	-- Paso de la momia: pasa envuelta en lumbre, las manos brotan a los dos lados del camino y lo robado la cura
	function(d: Vfx.Datos)
		local s = Vfx.suelo(d.pos)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		E.aura(d, 10, 0.45)
		arena(d.pos, 5, 4)
		sonido("soplo", d.pos, 0.9)
		sonido("huesos", d.pos, 0.9, 0.7)
		local fin = Vfx.suelo(d.pos + d.dir * d.largo)
		for i = 1, 3 do -- el camino queda maldito
			task.delay(i * 0.05, function()
				local p = s + d.dir * (d.largo * (i - 0.5) / 3)
				E.huella(p, d.radio * 0.75, 1.3)
				E.bocanadas(p + ARRIBA * 2, ARRIBA, 2, 10, 50, 3, 0.5)
			end)
		end
		task.wait(0.2)
		local q = fin + d.dir * 5
		E.golpe(q + ARRIBA * 5, 14 + d.rework * 1.5, 0.6, -1)
		E.onda(fin, d.radio * 1.6, 0.5)
		E.huella(q, d.radio * 0.9, 1.6)
		local n = 3 + d.rework
		for i = 1, n do -- las manos salen en abanico por delante
			local a = (i - (n + 1) / 2) * (2.4 / n)
			task.delay(i * 0.04, E.columna, fin + (d.dir * math.cos(a) + lado * math.sin(a)) * (d.radio * 1.5 + 2), 9.5 + d.rework, 0.75)
		end
		Vfx.chispas(q + ARRIBA * 2, d.dir + ARRIBA, 8 + d.rework * 2, 50, 60, d.color2, d.color)
		arena(q, 5, d.radio * 0.7)
		sonido("golpazo", fin, 1.3, 0.7)
		sacudir(0.35, fin)
		task.wait(0.15)
		-- la cura: la lumbre vuelve a ella
		Vfx.junta(Vfx.centroDe(d), 9, 6, d.color, 0.3)
		E.brasas(Vfx.centroDe(d), 4, 7, 0.9, PALIDO)
	end,
	-- Juicio del faraón: se hace de noche, la máscara se levanta detrás, las manos sujetan, se le encienden los ojos y su mirada revienta el piso
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local golpe = 0.9
		Cine.oscurecer(s, NOCHE, 2.4)
		E.aura(d, 11, 0.6)
		E.sello(s, 2, r, 2.2, 1.4)
		arena(s, 6, r * 0.6)
		sonido("magia", s, 0.6, 0.8)
		sonido("retumbo", s, 0.8, 1)
		local atras, alto = Vfx.encuadra(s + d.dir * r * 0.55 + ARRIBA * 0.4, r * 2.1 * (1 + d.rework * 0.05))
		Vfx.dibujo("EstMaldicionMascara", atras, alto, 1.85, { pie = true, veces = 14, z = 0, brillo = BRILLO, crece = { 0.12, 0.7, 1, 1.03, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.96, 0.8 } })
		arena(atras, 8, alto * 0.4)
		task.wait(0.3)
		manos(s, r * 0.86, 4 + math.min(2, d.rework), 11, 1.15, azar:NextNumber(0, 6), 0.035)
		sonido("huesos", s, 0.7, 1)
		task.wait(0.3)
		local der = derecha(d.dir)
		local ojos = { atras + ARRIBA * alto * 0.63 - der * alto * 0.078, atras + ARRIBA * alto * 0.63 + der * alto * 0.078 }
		for _, o in ojos do -- se le prenden los ojos
			Vfx.estrella(o, alto * 0.3, PALIDO, 0.3)
		end
		sonido("ascenso", s, 1.5, 0.7)
		task.wait(golpe - 0.6 - 0.05)
		for i, o in ojos do
			haz(o, s + der * (i * 2 - 3) * r * 0.3 + ARRIBA * 0.5, 0.55)
		end
		task.wait(0.05)
		Cine.fogonazo(NOCHE, 0.2)
		E.estalla(s, r * 0.85, d.color, d.color2, 1.15)
		E.quedan(s, r * 0.9, 5, 1.6)
		Vfx.alumbra(s + ARRIBA * 8, 56, PALIDO, 5, 1.6)
		arena(s, 8, r * 0.8)
		for i = 1, 3 + d.rework do -- las manos atrapan lo que quedó dentro, sin tapar la cara
			local a = math.atan2(d.dir.Z, d.dir.X) + ((i - 1) / (2 + d.rework) * 2 - 1) * 1.7
			task.delay(i * 0.05, E.columna, s + V(math.cos(a), 0, math.sin(a)) * r * 0.8, 12.5, 0.95)
		end
		sonido("explosion", s, 0.8, 1)
		sonido("chillido", s, 0.7, 0.7)
		sacudir(1, s)
		if d.rework >= 2 then -- la calavera se asoma a reírse
			task.wait(0.3)
			E.figura("Calavera", s, 24, 1, { veces = 15, z = 3, crece = { 0.3, 1, 1.05, 1, 1, 1, 0.9 } })
			sonido("huesos", s, 0.6, 1)
		end
	end,
}

-- Tajo maldito: una media luna de lumbre verde que arrastra arena y revienta donde pega
function Maldicion.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	task.wait(0.06)
	local r, c = d.alcance * 0.9, Vfx.centroDe(d)
	E.tajo(d, lado, r, if d.combo == 3 then 4 else 16, 0.46)
	local costado = V(-d.dir.Z, 0, d.dir.X)
	task.wait(0.05)
	local p = c + d.dir * r * 0.95
	if d.combo % 2 == 0 then -- un golpe sí y otro no, la lumbre grita
		E.golpe(p, 7.5 + d.rework, 0.4, -0.5)
	else
		E.bocanadas(p, d.dir + ARRIBA * 0.5, 2 + math.min(d.rework, 1), 12, 40, 3 + d.rework * 0.4, 0.5)
	end
	Vfx.chispas(c + d.dir * 6, d.dir - costado * lado * 0.7, 6 + d.rework * 2, 50, 30, d.color2, d.color)
	sonido("tajo", d.pos, 0.95 + azar:NextNumber(0, 0.15))
	sonido("soplo", d.pos, 1.7, 0.4)
end

-- Cuarto golpe seguido: la calavera se asoma enfrente a morder, con una mano a cada lado (de lejos, sobre la mano)
function Maldicion.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	if d.alcance > 30 then
		local p = c + d.dir * 8 + ARRIBA * 4.5
		calavera(p, 11, 0.55, -1)
		E.bocanadas(p, d.dir, 4, 30, 50, 3.4, 0.6)
		return
	end
	local lado = V(-d.dir.Z, 0, d.dir.X)
	local s = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.75, 12))
	E.figura("Calavera", s, 15 + d.rework * 1.5, 0.75, { veces = 15, z = 0, crece = { 0.3, 1, 1.05, 1, 1, 0.9 } })
	E.onda(s, 13, 0.5)
	E.huella(s, 7, 1.6)
	E.bocanadas(s + ARRIBA * 2, ARRIBA, 4, 26, 70, 3.6, 0.7)
	for i = -1, 1, 2 do
		E.columna(s + lado * i * 7 + d.dir * 1.5, 9.5 + d.rework, 0.75)
	end
	sonido("golpazo", s, 1.1, 0.9)
	sonido("huesos", s, 0.8, 1)
	sacudir(0.4, s)
end

-- El cráneo vuela masticando, envuelto en lumbre verde
function Maldicion.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.62 + tam * 0.115 + rework * 0.07
	local quita = E.vuela(p, 5.6 * k, 34 + tam * 2)
	local bichos = {}
	for i = 1, rework * 2 do
		bichos[i] = Vfx.cuerpo("EscarabajoOro", c1)
	end
	Vfx.cola(p, "FxCintaLlama", 4 * k, c1, HONDO, 0.3)
	Vfx.prende(p, CFrame.new(), "FxCuadritos", { cada = 22, color = HONDO, color2 = c2, tam = { 1, 0.7, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, sube = 6, brillo = 2.1, suma = 0.6 })
	return {
		mueve = function(cf: CFrame, giro: number)
			for i, x in bichos do
				local a = giro * 0.8 + i / #bichos * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 3.6 * k, math.sin(a) * 3.6 * k, 1.4), Vector3.one * k * 0.8)
			end
		end,
		acaba = function()
			quita()
			for _, x in bichos do
				Vfx.quita(x)
			end
		end,
	}
end

function Maldicion.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	if grande then
		E.estalla(s, radio * 1.25, c1, c2)
		E.quedan(s, radio, 4, 1.5)
		manos(s, radio * 0.8, 3, 11, 0.8, azar:NextNumber(0, 6), 0.04)
		arena(s, 5, radio)
		sonido("explosion", pos, 1, 1.2)
		sonido("huesos", pos, 0.9, 1)
		sacudir(0.7, pos)
		return
	end
	E.golpe(pos, 9 + radio, 0.5, 1)
	E.bocanadas(pos, ARRIBA, 3, 24, 90, 2.8, 0.6)
	Vfx.chispas(pos, ARRIBA, 8, 54, 90, c2, c1)
	if pos.Y - s.Y < 7 then
		E.onda(s, 7 + radio, 0.42)
		E.huella(s, 3 + radio * 0.6, 1.1)
	end
	sonido("huesos", pos, 1.2, 0.8)
	sonido("soplo", pos, 1.3, 0.6)
end

-- Remate: la calavera gigante nace del reventón, se ríe sobre el vencido entre las manos que lo sujetan y revienta en almas
function Maldicion.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	E.sello(s, 2, 14, 2.1, 1.2)
	E.estalla(s, 11, c1, c2)
	sonido("retumbo", p, 0.8, 1.2)
	sonido("chillido", p, 0.8, 0.8)
	task.wait(0.16)
	local lado = derecha(dir)
	for i, x in { -1, 1, -1.6, 1.6 } do -- las manos sujetan a los lados: la cara queda libre
		task.delay(i * 0.05, E.columna, s + lado * x * 11 + dir * (if i > 2 then 9 else 2), 11, 1.25)
	end
	local atras, mide = Vfx.encuadra(s + dir * 3 + ARRIBA * 0.4, 32, 2)
	mide *= 1.15
	Vfx.dibujo("EstMaldicionCalavera", atras, mide, 1.5, { pie = true, veces = 15, z = 0, brillo = BRILLO, crece = { 0.2, 0.9, 1.04, 1, 1, 1, 1, 1, 1, 0.97 } })
	for i = 1, 4 do -- cada carcajada suelta lumbre
		task.delay(i * 0.3, function()
			E.brasas(atras + ARRIBA * mide * 0.4, 12, 6, 1.1, c2)
			sonido("huesos", atras, 0.7 + i * 0.08, 0.8)
		end)
	end
	task.wait(1.45)
	local alto = atras + ARRIBA * mide * 0.45
	E.golpe(alto, mide * 1.1, 0.95, 4)
	E.onda(s, 18, 0.6)
	Vfx.rayos(alto, 6, 20, c1, 0.3)
	E.brasas(alto, 14, 18, 1.5, c2)
	arena(s, 8, 10)
	sonido("explosion", alto, 1.2, 0.8)
end

return Maldicion
