--!strict
-- Maldición: la calavera en llamas verdes, la plaga de arena con sus escarabajos, las manos de momia y la máscara del faraón que juzga.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO = Color3.new(1, 1, 1)
local VERDE, HONDO, PALIDO = Color3.fromRGB(108, 255, 176), Color3.fromRGB(10, 70, 40), Color3.fromRGB(226, 255, 214)
local ARENA, LINO, ORO = Color3.fromRGB(226, 190, 120), Color3.fromRGB(240, 228, 196), Color3.fromRGB(255, 210, 90)
local NOCHE = Color3.fromRGB(196, 224, 150)

-- Llamas espectrales: lenguas verdes sobre humo hondo.
local function llamas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, color: Color3)
	Vfx.motas("FxLlamarada", Vfx.hacia(p, dir), { n = n, color = color, color2 = PALIDO, tam = { tam * 0.5, tam, tam * 0.8 }, vida = { 0.35, 0.65 }, vel = { fuerza * 0.4, fuerza }, abre = abre, freno = 2.4, sube = 8, alfa = { 0, 0.1, 1 }, giro = { -25, 25 }, brillo = 2.4, suma = 0.85 })
end
local function tufo(p: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(p, radio, n, t, HONDO, VERDE, 0.25, 1.1)
end
-- Una calavera de luz que aparece de cara a la cámara, crece y se deshace.
local function espectro(p: Vector3, tam: number, t: number, color: Color3)
	Vfx.motas("FxCalavera", CFrame.new(p), { n = 1, color = color, color2 = PALIDO, tam = { tam * 0.6, tam, tam * 1.15 }, vida = { t }, vel = { 2 }, alfa = { 0, 0, 0.2, 1 }, brillo = 2.6, suma = 0.9, z = 1.2 })
	Vfx.halo(p, tam * 1.5, color, t * 0.7, 1.2)
end
local function arena(p: Vector3, radio: number, n: number)
	Vfx.motas("FxArena", CFrame.new(p), { n = n, color = ARENA, area = V(radio, 0.5, radio), tam = { radio * 0.35, radio * 0.6, radio * 0.7 }, vida = { 0.4, 0.75 }, vel = { radio * 0.6, radio * 1.6 }, abre = 70, freno = 3, sube = 4, alfa = { 0.1, 0.3, 1 }, giro = { 0, 360 }, brillo = 1.2, suma = 0.2 })
end
-- Vendas que salen ondulando de un punto a otro.
local function venda(de: Vector3, a: Vector3, onda: number, ancho: number, t: number, entra: number, fase: number)
	local puntos = {}
	local lado = (a - de):Cross(ARRIBA)
	lado = if lado.Magnitude > 0.01 then lado.Unit else V(1, 0, 0)
	for i = 0, 6 do
		local f = i / 6
		puntos[i + 1] = de:Lerp(a, f) + (lado * math.sin(f * 7 + fase) + ARRIBA * math.cos(f * 5 + fase)) * onda * math.sin(f * math.pi)
	end
	Vfx.cinta("FxCintaViento", puntos, ancho, LINO, t, { entra = entra, brillo = 1.5, suma = 0.5, color2 = ARENA, queda = 0.1 })
end
-- Mano de momia que brota y se vuelve a hundir.
local function mano(p: Vector3, hacia: Vector3, k: number, queda: number)
	local s = Vfx.suelo(p)
	Vfx.brota("ManoMomia", CFrame.lookAt(s, s + hacia), k, { entra = 0.14, queda = queda, calor = 0.26, ardor = VERDE, sale = "hunde", desde = V(0.7, 0.05, 0.7) })
	arena(s + ARRIBA, 3 * k, 2)
end
-- El cráneo esculpido masticando: `cf` = dónde va, mirando a −Z.
local function calavera(t: number, k: number, veces: number, cf: (f: number) -> CFrame, talla: ((f: number) -> number)?)
	local function tam(f: number): number
		return k * (if talla then talla(f) else math.min(1, f * 8, (1 - f) * 6))
	end
	Vfx.mueve("Calaverita", t, function(f)
		return cf(f), tam(f)
	end, { color = VERDE })
	Vfx.mueve("CalaveritaQuijada", t, function(f)
		return cf(f) * A(-0.5 * math.abs(math.sin(f * veces * math.pi)), 0, 0), tam(f)
	end)
end

local Maldicion = {}
Maldicion.usa = { kits = { "PoderFaraon" }, dibujos = { "FxCalavera", "FxEscarabajo", "FxArena", "FxLlamarada", "FxCintaArena", "FxCintaSombra", "FxCintaLlama" } }
Maldicion.ataques = {
	-- Calavera espectral: un espectro se asoma sobre la mano y de sus llamas sale el cráneo
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3
		espectro(p + ARRIBA * 1.5, 6.5 + d.rework * 1.2, 0.34, d.color)
		Vfx.lamina("FxSelloMaldicion", Vfx.hacia(p, d.dir), 1.5, 6.5 + d.rework * 0.8, 0.4, d.color, { entra = 0.1, gira = 1.5, brillo = 2.2, alfa = { 0, 0, 0.3, 1 } })
		Vfx.aro(p, d.dir, 3 + d.rework * 0.7, d.color2, 0.26)
		llamas(p, d.dir, 4 + d.rework * 2, 20, 40, 2.6, d.color)
		Vfx.estrella(p, 5, PALIDO, 0.18)
		sonido("soplo", d.pos, 1.5, 0.6)
		sonido("huesos", d.pos, 1.5, 0.5)
	end,
	-- Plaga de arena: un tornado de tres capas con escarabajos de oro que lo recorren
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local dura = 0.3 + 4 * 0.3 + 0.25
		Vfx.piso("FxSelloMaldicion", s, 2, r, dura + 0.3, d.color, { entra = 0.28, gira = -3, brillo = 1.7, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		arena(s + ARRIBA, r * 0.6, 6)
		sonido("viento", s, 0.8, 1.2)
		sonido("magia", s, 0.8, 0.5)
		task.wait(0.22)
		local alto = 36
		Vfx.espiral("FxCintaArena", s + ARRIBA * 0.4, r * 0.3, r * 0.95, alto, 1.6, 3, 16, Color3.fromRGB(196, 140, 60), ORO, 0.35, { entra = 0.2, queda = dura - 0.5, brillo = 1.3, suma = 0.08, corre = -1.5 })
		Vfx.espiral("FxCintaSombra", s + ARRIBA * 0.4, r * 0.4, r * 1.05, alto * 0.9, 1.3, 2, 22, Color3.fromRGB(70, 46, 20), HONDO, 0.35, { entra = 0.2, queda = dura - 0.5, brillo = 1, suma = 0.05, corre = -1, z = -0.5 })
		Vfx.espiral("FxCintaArena", s + ARRIBA * 0.4, r * 0.2, r * 0.6, alto * 0.85, 2, 2, 11, ORO, ARENA, 0.35, { entra = 0.24, queda = dura - 0.55, brillo = 2.4, suma = 0.8, corre = -2.2 })
		Vfx.motas("FxHumo", CFrame.new(s + ARRIBA * 2), { cada = 12, dura = dura - 0.3, color = HONDO, color2 = Color3.fromRGB(70, 50, 24), area = V(r * 1.3, 1, r * 1.3), tam = { r * 0.4, r * 0.6, r * 0.7 }, vida = { 0.6, 0.9 }, vel = { 1, 5 }, abre = 60, brillo = 1, suma = 0.2, alfa = { 0.35, 0.5, 1 }, giro = { 0, 360 } })
		for i = 1, 4 do -- manos que salen alrededor
			local a = i / 4 * math.pi * 2 + 0.8
			local fuera = V(math.cos(a), 0, math.sin(a))
			task.delay(i * 0.06, mano, s + fuera * r * 0.85, -fuera, r / 13 * 0.6, dura - 0.5 - i * 0.05)
		end
		Vfx.motas("FxArena", CFrame.new(s + ARRIBA * 2), { cada = 22, dura = dura - 0.3, color = ARENA, area = V(r * 1.1, 1, r * 1.1), tam = { 6, 10, 11 }, vida = { 0.6, 1 }, vel = { 8, 16 }, abre = 20, alfa = { 0.15, 0.3, 1 }, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 1.2, suma = 0.2 })
		Vfx.motas("FxEscarabajo", CFrame.new(s + ARRIBA * 2), { cada = 12 + d.rework * 4, dura = dura - 0.3, color = d.color2, color2 = BLANCO, area = V(r * 1.2, 2, r * 1.2), tam = { 1.3, 1.8, 1.4 }, vida = { 0.7, 1.1 }, vel = { 9, 18 }, abre = 30, alfa = { 0, 0, 0.2, 1 }, giro = { -30, 30 }, brillo = 2.4, suma = 0.8 })
		local n = 4 + d.rework
		local bichos, fase = {}, azar:NextNumber(0, 6)
		for i = 1, n do
			bichos[i] = Vfx.cuerpo("EscarabajoOro", d.color)
		end
		durante(dura - 0.1, function(f)
			for i, x in bichos do
				if f >= 1 then
					Vfx.quita(x)
					continue
				end
				local sube = (f * 1.4 + i / n) % 1
				local a = fase + i * 2.4 + f * 12
				local radio = r * (0.55 + 0.6 * sube)
				local p = s + V(math.cos(a) * radio, 1.5 + sube * alto * 0.7, math.sin(a) * radio)
				Vfx.colocar(x, CFrame.lookAt(p, p + V(-math.sin(a), 0.3, math.cos(a))), Vector3.one * (1.7 + d.rework * 0.15) * math.min(1, sube * 6, (1 - sube) * 6, (1 - f) * 8))
			end
		end)
		task.wait(0.08)
		for golpe = 1, 5 do
			Vfx.piso("FxOndas", s, r * 0.3, r * 1.1, 0.5, if golpe % 2 == 0 then d.color else ARENA, { brillo = 1.4, alto = 0.56, giro = golpe })
			arena(s + ARRIBA, r * 0.8, 4)
			if golpe % 2 == 1 then
				llamas(s + ARRIBA * 2, ARRIBA, 4, 20, 50, 4, d.color)
			end
			sonido("raspar", s, 0.8 + golpe * 0.06, 0.5)
			task.wait(0.3)
		end
		Vfx.piso("FxAro", s, r * 0.4, r * 1.2, 0.45, ARENA, { brillo = 1.8 })
		arena(s + ARRIBA * 3, r, 8)
		tufo(s + ARRIBA * 3, r * 0.4, 4, 0.9)
	end,
	-- Paso de la momia: salen vendas hacia adelante, brotan manos por el camino y lo robado la cura
	function(d: Vfx.Datos)
		local s, fin = Vfx.suelo(d.pos), d.pos + d.dir * d.largo
		local lado = V(-d.dir.Z, 0, d.dir.X)
		Vfx.halo(d.pos + d.dir * 7, 7, d.color, 0.22, 1.1)
		arena(d.pos, 4, 5)
		sonido("soplo", d.pos, 0.9)
		sonido("huesos", d.pos, 0.9, 0.7)
		for i = 0, 2 do
			venda(d.pos + ARRIBA * (i - 1), fin + ARRIBA * (1 - i) + lado * (i - 1) * 2, 2.2, 2.6, 0.4, 0.17, i * 2.1)
		end
		Vfx.raya("FxCintaEnergia", d.pos, fin, 5, d.color, 0.4, { entra = 0.17, veces = 2, corre = -3, brillo = 1.8, w0 = 0.3, color2 = HONDO })
		local n = 4 + d.rework
		for i = 1, n do
			task.delay(0.02 + i / n * 0.14, function()
				local k = if i % 2 == 0 then 1 else -1
				local p = s + d.dir * (d.largo * (i - 0.5) / n) + lado * k * (d.radio * 0.62)
				mano(p, (d.dir * 0.5 - lado * k).Unit, 0.5 + d.rework * 0.05, 0.6 - i * 0.03)
				llamas(p + ARRIBA * 4, ARRIBA, 2, 10, 30, 2.4, d.color)
			end)
		end
		task.wait(0.2)
		local c = Vfx.centroDe(d)
		espectro(c + d.dir * 7 + ARRIBA * 3, d.radio, 0.4, d.color)
		Vfx.halo(c + d.dir * 7 + ARRIBA, 12 + d.rework * 2, d.color, 0.3, 1.2)
		Vfx.estrella(c + d.dir * 7 + ARRIBA, 7, PALIDO, 0.24)
		Vfx.piso("FxAro", c, 2, d.radio * 1.25, 0.4, d.color2, { brillo = 2 })
		llamas(c + d.dir * 6, ARRIBA, 6, 22, 70, 3.4, d.color)
		arena(c, d.radio * 0.7, 5)
		sonido("golpazo", c, 1.3, 0.7)
		sacudir(0.35, c)
		task.wait(0.15)
		-- la cura
		Vfx.junta(Vfx.centroDe(d), 9, 6, d.color, 0.3)
		Vfx.motas("FxBrillo", CFrame.new(Vfx.centroDe(d) - ARRIBA * 2), { n = 7, color = d.color, color2 = BLANCO, area = V(4, 1, 4), tam = { 0.6, 1.5, 0 }, vida = { 0.5, 0.9 }, vel = { 6, 12 }, abre = 10, brillo = 3, suma = 1 })
	end,
	-- Juicio del faraón: de noche emerge la máscara, las manos sujetan alrededor, se le encienden los ojos y dispara dos rayos al piso
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 15 * (1.55 + d.rework * 0.05)
		local golpe = 0.9
		Cine.oscurecer(s, NOCHE, 2.3)
		Vfx.piso("FxSelloMaldicion", s, 2, r, 2, d.color, { entra = 0.34, gira = 1.4, brillo = 1.8, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.5, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		sonido("magia", s, 0.6, 0.8)
		sonido("retumbo", s, 0.8, 1)
		local pie = s + d.dir * (r * 0.75 + 5 * k)
		local cara = CFrame.lookAt(pie, pie - d.dir) * A(-0.3, 0, 0)
		Vfx.brota("MascaraFaraon", cara, k, { entra = 0.45, queda = 1.3, calor = 0, sale = "hunde", desde = V(1, 0.03, 1) })
		Vfx.alumbra(pie - d.dir * 12 + ARRIBA * 14, 56, PALIDO, 5, 1.9)
		Vfx.motas("FxHalo", CFrame.new(pie + d.dir * 3 + ARRIBA * 11 * k), { n = 1, color = d.color, tam = { 12 * k, 30 * k, 27 * k }, vida = { 1.8 }, alfa = { 1, 0.75, 0.7, 0.75, 1 }, brillo = 0.8, suma = 1, z = -3 })
		Vfx.motas("FxArena", CFrame.new(pie + ARRIBA * 2), { cada = 12, dura = 0.6, color = ARENA, area = V(16 * k, 1, 7 * k), tam = { 4, 7, 8 }, vida = { 0.6, 1 }, vel = { 6, 14 }, abre = 30, alfa = { 0.3, 0.45, 1 }, giro = { 0, 360 }, brillo = 1.2, suma = 0.2 })
		task.wait(0.32)
		local n = 4 + math.min(2, d.rework)
		for i = 1, n do -- manos que sujetan alrededor
			local a = math.atan2(d.dir.Z, d.dir.X) + (i - (n + 1) / 2) * (4.4 / n) + math.pi
			local fuera = V(math.cos(a), 0, math.sin(a))
			task.delay(i * 0.03, mano, s + fuera * r * 0.86, -fuera, r / 15 * 0.8, 1.2 - i * 0.03)
		end
		sonido("huesos", s, 0.7, 1)
		task.wait(0.3)
		local ojos = { cara * V(2.3 * k, 11.3 * k, -5 * k), cara * V(-2.3 * k, 11.3 * k, -5 * k) }
		for _, o in ojos do -- se le prenden los ojos
			Vfx.estrella(o, 4 * k, PALIDO, 0.34)
			Vfx.halo(o, 3.4 * k, d.color, 0.9, 2.2)
		end
		Vfx.junta(cara * V(0, 11 * k, -6 * k), 10 * k, 5, d.color, 0.26)
		sonido("ascenso", s, 1.5, 0.7)
		task.wait(golpe - 0.62 - 0.05)
		local lado = V(-d.dir.Z, 0, d.dir.X)
		for i, o in ojos do
			local donde = s + lado * (if i == 1 then -1 else 1) * r * 0.22
			Vfx.raya("FxCintaEnergia", o, donde, 5.5 * k, d.color, 0.5, { entra = 0.05, veces = 2, corre = 3, brillo = 2.4, queda = 0.32, color2 = d.color2 })
			Vfx.raya("FxCintaEnergia", o, donde, 2 * k, BLANCO, 0.4, { entra = 0.05, veces = 1.5, corre = 4, brillo = 3, queda = 0.3 })
		end
		task.wait(0.05)
		local medio = s + ARRIBA * 3
		Vfx.fogonazo(medio, r * 0.6, d.color, 0.36)
		Vfx.rayos(medio, r * 0.4, r * 1.3, PALIDO, 0.3)
		espectro(s + ARRIBA * r * 0.5, r * 1.1, 0.7, d.color)
		Vfx.piso("FxGrietas", s, r * 0.4, r * 1.05, 1.5, d.color, { entra = 0.12, brillo = 2.8, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
		Vfx.piso("FxAro", s, r * 0.2, r * 1.15, 0.5, d.color2, { brillo = 2.2 })
		Vfx.crater(s, math.min(8, r * 0.5), d.color, ARENA, 1.1)
		llamas(s + ARRIBA * 2, ARRIBA, 10, 34, 60, 5, d.color)
		arena(s + ARRIBA, r * 0.8, 8)
		tufo(s + ARRIBA * 2, r * 0.45, 5, 1.2)
		-- las vendas malditas atrapan lo que quedó dentro
		Vfx.espiral("FxCintaViento", s + ARRIBA * 0.5, r * 0.75, r * 0.3, 9, 1.4, 3 + math.min(1, d.rework), 3, LINO, ARENA, 0.4, { entra = 0.25, queda = 0.5, brillo = 1.6, suma = 0.5 })
		if d.rework > 0 then
			Vfx.orbitas(s + ARRIBA * 2, 2 + d.rework * 2, r * 1.1, 15, 0.9, d.color, d.color2)
		end
		sonido("explosion", s, 0.8, 1)
		sonido("chillido", s, 0.7, 0.7)
		sacudir(1, s)
	end,
}

-- Tajo maldito: un corte de fuego verde con un espectro que muerde detrás
function Maldicion.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	local ladeo = if d.combo == 3 then 8 elseif d.combo >= 4 then 60 else 34
	task.wait(0.06)
	local base = Vfx.alzado(d, ladeo * lado)
	local r = d.alcance * 0.93
	Vfx.tajo(base, r, -96 * lado, 100 * lado, 6.5, PALIDO:Lerp(d.color, 0.4), d.color, 0.32, { entra = 0.08, fondo = HONDO, grueso = 0.8, brillo = 1.4 })
	Vfx.mueve("ManoMomia", 0.24, function(f) -- la garra que da el zarpazo
		local barre = 1 - (1 - math.min(1, f / 0.5)) ^ 2
		local c = Vfx.centroDe(d)
		return CFrame.lookAt(c, c + d.dir) * A(0, math.rad((-70 + 140 * barre) * lado), 0) * CFrame.new(0, 0.6, -2.2) * A(-math.pi / 2, 0, 0), (0.42 + d.rework * 0.04) * math.clamp((1 - f) / 0.3, 0.02, 1)
	end, { color = d.color, velo = d.color, claro = 0.62 })
	if d.rework > 0 then
		task.delay(0.07, function()
			Vfx.tajo(Vfx.mirando(d, -36 * lado), r, 80 * lado, -84 * lado, 2.6 + d.rework * 0.5, d.color2, d.color, 0.24, { entra = 0.08 })
		end)
	end
	local c = Vfx.centroDe(d)
	local p = c + d.dir * r * 0.62
	espectro(p + ARRIBA * 1.5, 5 + d.rework, 0.3, d.color)
	llamas(p, d.dir + base.RightVector * -lado * 0.6, 4 + d.rework * 2, 22, 40, 2.8, d.color)
	Vfx.chispas(p, d.dir + base.RightVector * -lado * 0.7, 5 + d.rework * 2, 44, 28, d.color2, d.color)
	sonido("tajo", d.pos, 0.95 + azar:NextNumber(0, 0.15))
	sonido("soplo", d.pos, 1.7, 0.4)
end

-- Cuarto golpe seguido: un cráneo enorme muerde lo que hay enfrente (de lejos, se asoma sobre la mano)
function Maldicion.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	if d.alcance > 30 then
		espectro(c + d.dir * 4 + ARRIBA * 3, 11, 0.45, d.color)
		llamas(c + d.dir * 4, d.dir, 8, 36, 50, 4, d.color)
		Vfx.aro(c + d.dir * 5, d.dir, 6, d.color2, 0.3)
		return
	end
	local r = math.clamp(d.alcance, 9, 15)
	local p = c + d.dir * r * 0.6 + ARRIBA * 1.5
	local k = r / 4.2
	calavera(0.4, k, 3, function(f)
		return CFrame.lookAt(p - d.dir * (1 - math.min(1, f * 4)) * 4, p - d.dir * 30)
	end)
	Vfx.fogonazo(p, r * 0.7, d.color, 0.3)
	Vfx.corte(p, r * 1.4, 0, PALIDO, 0.28)
	Vfx.corte(p, r * 1.4, 90, d.color, 0.3)
	llamas(p, ARRIBA, 9, 34, 80, 4.4, d.color)
	tufo(p, 4, 4, 0.8)
	Vfx.crater(Vfx.suelo(p), 3.6, d.color, ARENA, 0.7)
	sonido("golpazo", p, 1.1, 0.9)
	sonido("huesos", p, 0.8, 1)
	sacudir(0.4, p)
end

-- El cráneo vuela masticando, envuelto en llamas verdes
function Maldicion.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 1.7 + tam * 0.15 + rework * 0.12
	local craneo, quijada = Vfx.cuerpo("Calaverita", VERDE), Vfx.cuerpo("CalaveritaQuijada")
	local bichos = {}
	for i = 1, rework * 2 do
		bichos[i] = Vfx.cuerpo("EscarabajoOro", c1)
	end
	Vfx.cola(p, "FxCintaLlama", 4.6 * k, c1, HONDO, 0.4)
	Vfx.cola(p, "FxCintaArena", 3 * k, PALIDO, c2, 0.26, true)
	Vfx.prende(p, CFrame.new(0, 0.6, 0.8), "FxLlamarada", { cada = 20, color = c1, color2 = PALIDO, tam = { 2 * k, 3 * k, 2.2 * k }, vida = { 0.25, 0.45 }, vel = { 1, 5 }, abre = 180, alfa = { 0, 0.1, 1 }, giro = { -25, 25 }, brillo = 2.4, suma = 0.85 })
	Vfx.prende(p, CFrame.new(0, 0, 1.5), "FxHumo", { cada = 14, color = HONDO, color2 = c1, tam = { 2 * k, 3.4 * k, 4 * k }, vida = { 0.3, 0.55 }, vel = { 0, 2 }, abre = 180, brillo = 1.1, suma = 0.25, alfa = { 0.3, 0.5, 1 }, giro = { 0, 360 } })
	Vfx.prende(p, CFrame.new(), "FxHalo", { cada = 12, color = c1, tam = { 5 * k, 4 * k }, vida = { 0.12, 0.16 }, alfa = { 0.45, 1 }, brillo = 1.4, suma = 1, pega = true })
	return {
		mueve = function(cf: CFrame, giro: number)
			local mece = cf * A(math.sin(giro * 0.7) * 0.12, 0, math.sin(giro * 0.5) * 0.2)
			Vfx.colocar(craneo, mece, Vector3.one * k)
			Vfx.colocar(quijada, mece * A(-0.5 * math.abs(math.sin(giro * 0.9)), 0, 0), Vector3.one * k)
			for i, x in bichos do
				local a = giro * 0.8 + i / #bichos * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 2.4 * k, math.sin(a) * 2.4 * k, 1.4), Vector3.one * k * 0.5)
			end
		end,
		acaba = function()
			Vfx.quita(craneo)
			Vfx.quita(quijada)
			for _, x in bichos do
				Vfx.quita(x)
			end
		end,
	}
end

function Maldicion.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	Vfx.fogonazo(pos, 6 + radio, c1, 0.3)
	espectro(pos + ARRIBA * 2, 5 + radio * (if grande then 1 else 0.6), 0.45, c1)
	llamas(pos, ARRIBA, if grande then 10 else 5, 24, 80, 3 + radio * 0.2, c1)
	Vfx.quiebra(CFrame.new(pos), V(3, 3, 3), "FxBrillo", c2, 6)
	tufo(pos, 2 + radio * 0.3, 3, 0.8)
	if pos.Y - s.Y < 7 then
		Vfx.piso("FxAro", s, 1, 5 + radio, 0.34, c2, { brillo = 1.8 })
		arena(s + ARRIBA, 3 + radio * 0.3, 3)
		if grande then
			mano(s, V(1, 0, 0), radio / 12, 0.5)
		end
	end
	sonido("huesos", pos, 1.2, 0.8)
	sonido("soplo", pos, 1.3, 0.6)
	if grande then
		sacudir(0.5, pos)
	end
end

-- Remate: la máscara aparece en lo alto, mira hacia abajo y aplasta al vencido
function Maldicion.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local k = 1.05
	local giro = CFrame.lookAt(Vector3.zero, -dir)
	local cae, dura = 0.42, 1
	Vfx.piso("FxSelloMaldicion", s, 3, 13, 1.5, c1, { entra = 0.2, gira = 1, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.lamina("FxSelloMaldicion", Vfx.hacia(s + ARRIBA * 30, (dir * -0.6 - ARRIBA).Unit), 3, 12, 0.6, c2, { entra = 0.16, gira = -2, brillo = 2, alfa = { 0, 0.1, 0.3, 1 } })
	sonido("retumbo", p, 0.8, 1.2)
	local pego = false
	Vfx.mueve("MascaraFaraon", dura, function(f)
		local t = f * dura
		local mira = math.clamp(t / 0.26, 0, 1)
		local baja = math.clamp((t - 0.28) / (cae - 0.28), 0, 1) ^ 2
		local alto = 30 - (30 - 5.4 * k) * baja
		if not pego and t >= cae then
			pego = true
			task.spawn(function()
				Vfx.fogonazo(s + ARRIBA * 3, 16, c1, 0.42)
				Vfx.pilar(s, 3, 60, c1, c2, 0.5)
				Vfx.crater(s, 10, c1, ARENA, 1)
				Vfx.piso("FxAro", s, 4, 19, 0.5, c2, { brillo = 2.2 })
				Vfx.piso("FxGrietas", s, 5, 15, 1.4, c1, { entra = 0.1, brillo = 2.8, alfa = { 0, 0, 0.4, 1 } })
				espectro(s + ARRIBA * 9, 16, 0.7, c1)
				llamas(s + ARRIBA * 2, ARRIBA, 12, 40, 80, 5, c1)
				arena(s + ARRIBA, 10, 9)
				Vfx.orbitas(s + ARRIBA * 2, 4, 14, 14, 0.9, c1, c2)
				sonido("golpazo", s, 0.7, 1.4)
				sonido("derrumbe", s, 1.1, 0.8)
				sacudir(0.9, s)
			end)
		end
		local cf = CFrame.new(s + ARRIBA * alto) * giro * A(-math.rad(60) * mira, 0, 0) * CFrame.new(0, -9.5 * k, 0)
		return cf, k * math.min(1, t / 0.12) * math.clamp((dura - t) / 0.15, 0.02, 1)
	end, { color = c1 })
	task.wait(dura)
	tufo(s + ARRIBA * 3, 7, 6, 1)
	arena(s + ARRIBA * 2, 9, 6)
end

return Maldicion
