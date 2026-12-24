--!strict
-- Cosmos: estrellas que giran, el planeta con sus anillos, el salto de cometa y el agujero negro que se lo traga todo y estalla.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BLANCO, VIOLETA, HONDO = Color3.new(1, 1, 1), Color3.fromRGB(150, 110, 255), Color3.fromRGB(44, 30, 120)
local ROSA = Color3.fromRGB(255, 214, 244)
local NOCHE = Color3.fromRGB(150, 160, 255)
local CUERPOS = { "PlanetaA", "PlanetaB", "Roca1", "PlanetaB", "Roca2", "PlanetaA", "Roca3" }

-- Estrellitas que se riegan.
local function estrellitas(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, c1: Color3, c2: Color3)
	Vfx.motas("FxEstrellitas", Vfx.hacia(pos, dir), { n = n, color = c1, color2 = c2, tam = { tam, tam * 0.8, 0 }, vida = { 0.4, 0.9 }, vel = { fuerza * 0.3, fuerza }, abre = abre, freno = 2.4, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 2.6, suma = 1 })
end
-- Nube de color de fondo.
local function nebulosa(pos: Vector3, radio: number, n: number, t: number, c2: Color3)
	Vfx.vaho(pos, radio, n, t, HONDO, c2, 0.35, 1.2)
end
-- De cara a quien mira.
local function deFrente(p: Vector3): CFrame
	local cam = workspace.CurrentCamera
	return if cam then CFrame.lookAt(p, cam.CFrame.Position) else CFrame.new(p)
end
-- Una estrella esculpida que aparece girando, crece y se apaga.
local function astro(p: Vector3, k: number, t: number, color: Color3)
	local cf = deFrente(p)
	Vfx.mueve("EstrellaC", t, function(f)
		return cf * A(0, 0, f * 2.6), k * (1 - (1 - f) ^ 3) * math.min(1, (1 - f) * 2.5)
	end, { velo = color, claro = 0.6 })
end
-- Planetas y piedras que caen en espiral hacia un punto y se encogen al llegar.
local function tragados(centro: Vector3, radio: number, n: number, t: number, k: number)
	for i = 1, n do
		local cuerpo = Vfx.cuerpo(CUERPOS[(i - 1) % #CUERPOS + 1])
		local a0, vueltas, alto = i / n * math.pi * 2 + azar:NextNumber(0, 0.6), azar:NextNumber(1.1, 1.6), azar:NextNumber(-2, 5)
		local espera = (i - 1) / n * 0.5
		local tam, eje = k * azar:NextNumber(0.55, 1), azar:NextUnitVector()
		durante(t, function(f)
			if f >= 1 then
				Vfx.quita(cuerpo)
				return
			end
			local g = math.clamp((f - espera) / (1 - espera), 0, 1)
			local cae = g * g
			local a, r = a0 + cae * vueltas * math.pi * 2, radio * (1 - cae * 0.94)
			local p = centro + V(math.cos(a) * r, alto * (1 - cae), math.sin(a) * r)
			Vfx.colocar(cuerpo, CFrame.new(p) * CFrame.fromAxisAngle(eje, f * 9), Vector3.one * math.max(0.02, tam * math.min(1, g * 8, (1 - cae) * 2.4 + 0.1)))
		end)
	end
end
-- Brazos de luz que se enroscan hacia el centro.
local function brazos(centro: Vector3, radio: number, cuantos: number, ancho: number, c1: Color3, c2: Color3, t: number)
	local fase = azar:NextNumber(0, 6)
	for k = 1, cuantos do
		local puntos: { Vector3 } = {}
		for i = 0, 5 do
			local f = i / 5
			local a = fase + k / cuantos * math.pi * 2 + f * 3.6
			puntos[i + 1] = centro + V(math.cos(a), 0, math.sin(a)) * radio * (1 - f * 0.9)
		end
		Vfx.cinta("FxCintaEnergia", puntos, ancho, c1, t, { entra = t * 0.8, brillo = 2.4, color2 = c2, veces = 2, corre = 2 })
	end
end
-- La estrella que nace: destello blanco, estrella gigante, aros de colores y polvo de estrellas.
local function supernova(p: Vector3, r: number, c1: Color3, c2: Color3, bola: number?)
	local s = Vfx.suelo(p)
	Vfx.fogonazo(p, r * 0.9, c1, 0.4)
	Vfx.rayos(p, r * 0.4, r * 1.6, c1, 0.4)
	Vfx.mueve("PlanetaB", 0.62, function(f) -- la esfera blanca que crece y se consume
		return CFrame.new(p) * A(0, f * 3, 0), (bola or r / 5.2) * (1 - (1 - f) ^ 3) * math.min(1, (1 - f) * 3)
	end, { velo = BLANCO, claro = 0.12 })
	astro(p, r / 2.3, 0.8, c1)
	for i = 1, 5 do -- estrellas de cuatro puntas que se encienden alrededor
		local a = i * 1.26 + azar:NextNumber(0, 0.5)
		task.delay(0.08 + i * 0.07, Vfx.estrella, p + V(math.cos(a) * r * 0.7, azar:NextNumber(-0.2, 0.5) * r, math.sin(a) * r * 0.7), r * 0.45, if i % 2 == 0 then c2 else c1, 0.34, i * 20)
	end
	Vfx.motas("FxEstrellitas", CFrame.new(p), { n = 16, color = c2, color2 = c1, area = Vector3.one * r * 0.8, tam = { 0, 1.6, 1.4, 0 }, vida = { 1.1, 1.9 }, vel = { 1, 5 }, abre = 180, freno = 1, giro = { 0, 360 }, gira = { -60, 60 }, brillo = 2.6, suma = 1 })
	Vfx.vaho(p, r * 0.55, 5, 1.9, c2, c1, 0.6, 1.3)
	Vfx.piso("FxAro", s, r * 0.2, r * 1.25, 0.5, c1, { brillo = 2.4 })
	task.delay(0.09, function()
		Vfx.piso("FxAro", s, r * 0.2, r * 1.1, 0.5, c2, { brillo = 2.2 })
	end)
	Vfx.aro(p, (deFrente(p)).LookVector, r * 0.7, c2, 0.45)
	Vfx.piso("FxGalaxia", s, r * 0.3, r * 1.2, 1, VIOLETA, { entra = 0.3, gira = 2.4, brillo = 1.8, alto = 0.56 })
	estrellitas(p, ARRIBA, 20, r * 3, 180, 1.6, c1, BLANCO)
	Vfx.chispas(p, ARRIBA, 14, r * 4.5, 180, c2, c1)
	nebulosa(p, r * 0.6, 4, 1.6, VIOLETA)
	Vfx.orbitas(s + ARRIBA * 2, 4, r * 1.1, r * 0.8, 0.9, c1, c2)
	Vfx.alumbra(p + ARRIBA * 4, 56, c1, 5, 1.1)
end

local Cosmos = {}
Cosmos.usa = { kits = { "PoderCosmos" }, dibujos = { "FxGalaxia", "FxPlaneta", "FxEstrellitas" } }
Cosmos.ataques = {
	-- Polvo estelar: una estrella de cuatro puntas se enciende en la mano
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 2.8
		local lado = Vfx.otroLado(d)
		Vfx.estrella(p, 6.5 + d.rework * 1.5, d.color, 0.2, if lado > 0 then 0 else 45)
		Vfx.halo(p, 6, d.color2, 0.22)
		Vfx.corte(p + d.dir, 6.5 + d.rework, if lado > 0 then 25 else 115, d.color2, 0.18)
		Vfx.aro(p, d.dir, 2.5 + d.rework * 0.6, d.color, 0.24)
		Vfx.tajo(Vfx.alzado(d, 50 * lado), 6.5 + d.rework * 0.5, -66 * lado, 70 * lado, 2.8, d.color, d.color2, 0.22, { entra = 0.07 })
		estrellitas(p, d.dir, 4 + d.rework * 2, 22, 40, 1, d.color, d.color2)
		sonido("magia", d.pos, 1.7, 0.4)
		sonido("chasquido", d.pos, 2, 0.4)
	end,
	-- Anillos de Saturno: aparece el planeta sobre ti y sus anillos se abren inclinados hasta la orilla
	function(d: Vfx.Datos)
		local r = d.radio
		local s = Vfx.suelo(d.pos)
		Vfx.piso("FxSelloCosmos", s, 1.5, r * 0.5, 0.9, d.color, { entra = 0.2, gira = 1.4, brillo = 1.7 })
		Vfx.piso("FxGalaxia", s, r * 0.2, r, 1, VIOLETA, { entra = 0.25, gira = 2.6, brillo = 1.4, alto = 0.55, alfa = { 0.6, 0.5, 0.7, 1 } })
		local arriba = ARRIBA * 7.5
		Vfx.estrella(d.pos + arriba, 9, d.color, 0.2)
		sonido("magia", d.pos, 1.1, 0.6)
		local dura = 0.95
		Vfx.mueve("PlanetaA", dura, function(f)
			local crece = math.min(1, f * 7, (1 - f) * 7)
			return CFrame.new(Vfx.centroDe(d) + arriba) * A(0.3, f * 5, 0), (0.85 + d.rework * 0.1) * (1 - (1 - crece) ^ 2)
		end)
		Vfx.halo(d.pos + arriba, 15, d.color2, 0.9, 1.1)
		task.wait(0.08)
		local c = CFrame.new(Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * 2.2)
		local giro = azar:NextNumber(0, 6)
		-- cada anillo: ladeo, tamaño final, retraso y sentido
		local anillos = { { 0.14, 1, 0, 1 }, { -0.17, 0.93, 0.05, -1 } }
		if d.rework >= 2 then
			table.insert(anillos, { 0.3, 0.86, 0.1, 1 })
		end
		for _, x in anillos do
			task.delay(x[3], function()
				Vfx.mueve("AnilloSaturno", dura - 0.1 - x[3], function(f)
					local abre = 1 - (1 - math.min(1, f * 5.2)) ^ 3 -- llega a su tamaño justo en el golpe
					local k = r / 9 * x[2] * (0.12 + 0.88 * abre) * (1 + f * 0.06)
					local fino = if f > 0.75 then 1 - (f - 0.75) * 4 else 1
					return c * A(0, giro + f * 2.4 * x[4], 0) * A(x[1], 0, x[1] * 0.6), V(k, 1, k * math.max(0.02, fino))
				end)
			end)
		end
		task.wait(0.17)
		local p = c.Position
		Vfx.fogonazo(p + ARRIBA * 2, 9, d.color, 0.28)
		Vfx.piso("FxAro", s, r * 0.3, r * 1.1, 0.4, d.color, { brillo = 2.3 })
		task.delay(0.07, function()
			Vfx.piso("FxAro", s, r * 0.3, r, 0.4, d.color2, { brillo = 2.1 })
		end)
		Vfx.piso("FxOndas", s, r * 0.35, r * 1.1, 0.6, VIOLETA, { brillo = 1.6, alto = 0.56 })
		local inicio = azar:NextNumber(0, 360)
		Vfx.tajo(c * A(0.16, 0, 0.1), r * 0.95, inicio, inicio + 345, 4.4, d.color, d.color2, 0.34, { entra = 0.13, barre = 0.8, crece = 1.08 })
		for i = 1, 6 do
			local fuera = A(0, giro + i / 6 * math.pi * 2, 0).LookVector
			estrellitas(p + fuera * r * 0.6, fuera + ARRIBA * 0.3, 2, 30, 20, 1.3, d.color, d.color2)
		end
		for i = 1, d.rework do -- despierta: lunas que dan la vuelta por el anillo
			local a0 = giro + i * math.pi
			Vfx.mueve("PlanetaB", 0.7, function(f)
				local a = a0 + f * 5
				return c * CFrame.new(math.cos(a) * r * 0.8, 0.8, math.sin(a) * r * 0.8) * A(f * 4, f * 3, 0), 0.7 * math.min(1, f * 6, (1 - f) * 6)
			end)
		end
		Vfx.chispas(p, ARRIBA, 10, 60, 85, d.color2, d.color)
		sonido("filo", s, 1.4, 0.6)
		sonido("explosion", s, 1.5, 0.6)
		sacudir(0.4, s)
	end,
	-- Salto estelar: viajas como cometa, con la estrella por delante y la cola de colores
	function(d: Vfx.Datos)
		local alto = ARRIBA * 0.4
		local de, fin = d.pos + alto, d.pos + d.dir * d.largo + alto
		Vfx.fogonazo(d.pos, 7, d.color, 0.26)
		Vfx.aro(d.pos + d.dir * 2, d.dir, 4.6, d.color2, 0.32)
		estrellitas(d.pos, -d.dir + ARRIBA * 0.4, 6, 24, 50, 1.2, d.color, d.color2)
		sonido("soplo", d.pos, 1.3)
		sonido("ascenso", d.pos, 1.8, 0.4)
		local k = 1.5 + d.rework * 0.2
		local viaje = 0.2
		Vfx.mueve("EstrellaC", viaje + 0.06, function(f)
			local g = math.min(1, f * (viaje + 0.06) / viaje)
			return CFrame.lookAt(de:Lerp(fin, g) + d.dir * 3.5, fin + d.dir * 9) * A(0, 0, f * 9), k * math.min(1, f * 8, (1 - f) * 5)
		end, { velo = d.color, claro = 0.55 })
		Vfx.raya("FxCintaEnergia", de - d.dir * 2, fin, 8, d.color, 0.5, { entra = 0.17, veces = 2, corre = -3, brillo = 2.2, w0 = 0.2, color2 = d.color2 })
		Vfx.raya("FxCintaViento", de - d.dir * 3, fin, 11, d.color2, 0.42, { entra = 0.16, veces = 1.5, corre = -2.5, brillo = 1.7, w0 = 0.3, color2 = VIOLETA })
		Vfx.raya("FxCintaFilo", de, fin + d.dir * 3, 2, BLANCO, 0.34, { entra = 0.17, brillo = 3, w0 = 0.2 })
		local raiz = if d.quien then d.quien:FindFirstChild("HumanoidRootPart") else nil
		if raiz and raiz:IsA("BasePart") then
			Vfx.prende(raiz, CFrame.new(), "FxEstrellitas", { cada = 44, dura = 0.26, color = d.color, color2 = BLANCO, tam = { 1.3, 0.9, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, brillo = 2.6, suma = 1, giro = { 0, 360 }, gira = { -90, 90 } })
		end
		for i = 1, 4 do
			task.delay(i * 0.04, function()
				local p = d.pos + d.dir * (d.largo * i / 4.5)
				Vfx.aro(p, d.dir, 3 + i * 0.7, if i % 2 == 0 then d.color else d.color2, 0.34)
				if d.rework > 0 and i % 2 == 1 then -- despierta: deja estrellas por el camino
					astro(p + ARRIBA * 2, 1 + d.rework * 0.25, 0.4, d.color2)
				end
			end)
		end
		task.wait(viaje)
		local q = Vfx.suelo(fin)
		local r = d.radio
		Vfx.fogonazo(fin + ARRIBA * 2, 9 + d.rework * 1.5, d.color, 0.3)
		astro(fin + ARRIBA * 2.5, r / 2.2, 0.42, d.color)
		Vfx.piso("FxGalaxia", q, 1.5, r * 1.2, 0.8, VIOLETA, { entra = 0.2, gira = 2.2, brillo = 1.8, alto = 0.56 })
		Vfx.piso("FxAro", q, 1.5, r * 1.3, 0.4, d.color2, { brillo = 2.1 })
		estrellitas(fin + ARRIBA, ARRIBA, 9, 34, 90, 1.4, d.color, d.color2)
		nebulosa(fin + ARRIBA, 3.4, 3, 0.8, d.color2)
		sonido("golpazo", q, 1.3, 0.6)
		sonido("magia", q, 1.5, 0.5)
		sacudir(0.35, q)
	end,
	-- Agujero negro: noche de estrellas; crece, se traga planetas y luz con cada golpe y al final nace una estrella
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local centro = s + ARRIBA * (6.5 + r * 0.28)
		local dura = 0.75 + 5 * 0.32 -- hasta el último golpe
		Cine.oscurecer(s, NOCHE, dura + 0.9)
		Vfx.piso("FxSelloCosmos", s, 2, r, dura + 0.2, d.color, { entra = 0.36, gira = 2.2, brillo = 1.7, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxGalaxia", s, r * 0.3, r * 1.2, dura + 0.1, VIOLETA, { entra = 0.5, gira = -7, brillo = 2.2, alto = 0.56, alfa = { 0.4, 0.15, 0.15, 0.2, 1 } })
		Vfx.motas("FxEstrellitas", CFrame.new(s + ARRIBA * 24), { cada = 26, dura = dura, color = d.color, color2 = BLANCO, area = V(r * 3.4, 12, r * 3.4), tam = { 0, 1.5, 1.3, 0 }, vida = { 0.7, 1.3 }, vel = { 0, 1 }, abre = 180, brillo = 2.6, suma = 1, giro = { 0, 360 } })
		Vfx.motas("FxPlaneta", CFrame.new(s + ARRIBA * 30), { n = 2, color = d.color2, color2 = d.color, area = V(r * 2.6, 6, r * 2.6), tam = { 0, 5, 5, 0 }, vida = { dura }, gira = { -20, 20 }, brillo = 1.5, suma = 0.6 })
		sonido("succion", s, 0.5, 1.2)
		sonido("magia", s, 0.7, 0.6)
		Vfx.estrella(centro, 9, d.color, 0.24)
		Vfx.junta(centro, r * 0.9, 8, d.color2, 0.6)
		-- el agujero: crece despacio, se abre de golpe en el primer golpe y gira hasta el final
		local hoyo = Vfx.cuerpo("AgujeroNegro", ROSA)
		local k = r / 7.9
		durante(dura + 0.1, function(f)
			if f >= 1 then
				Vfx.quita(hoyo)
				return
			end
			local t = f * (dura + 0.1)
			local crece = if t < 0.62 then 0.34 * (t / 0.62) elseif t < 0.78 then 0.34 + 0.72 * (t - 0.62) / 0.16 elseif t < dura then 1.06 - 0.06 * math.min(1, (t - 0.78) * 5) else math.max(0.02, 1 - (t - dura) * 10)
			Vfx.colocar(hoyo, CFrame.new(centro) * A(0, -t * 3.4, 0), Vector3.one * math.max(0.02, k * crece))
		end)
		Vfx.alumbra(s + ARRIBA * 14, 56, NOCHE, 5, dura + 0.2)
		-- resplandor y espiral de luz detrás: sobre ellos se recorta lo negro
		Vfx.motas("FxHalo", CFrame.new(centro), { n = 1, color = VIOLETA, tam = { 6, r * 2.1, r * 2.2, r * 0.6 }, vida = { dura + 0.1 }, alfa = { 1, 0.2, 0.2, 0.7 }, brillo = 2.2, suma = 1, z = -3 })
		local disco = CFrame.new(centro - ARRIBA * 0.6) * A(0.28, 0, 0.24)
		Vfx.lamina("FxGalaxia", disco, r * 0.2, r * 1.5, dura + 0.1, d.color2, { entra = 0.75, gira = -11, brillo = 2.4, alfa = { 0.5, 0.1, 0.1, 0.15, 1 } })
		Vfx.lamina("FxGalaxia", disco * CFrame.new(0, 0.3, 0), r * 0.15, r * 0.85, dura + 0.1, BLANCO, { entra = 0.75, gira = -15, brillo = 3, alfa = { 0.5, 0.05, 0.05, 0.1, 1 } })
		task.delay(0.6, function() -- el arco de luz que rodea la esfera por arriba y por abajo, de cara a quien mira
			local frente = deFrente(centro) * A(math.pi / 2, 0, 0)
			Vfx.lamina("FxAro", frente, r * 0.1, r * 0.62, dura - 0.5, BLANCO, { entra = 0.16, gira = 2, brillo = 3, suma = 1, alfa = { 0, 0, 0, 0.1, 1 } })
			Vfx.lamina("FxAro", frente * CFrame.new(0, -0.4, 0), r * 0.1, r * 0.8, dura - 0.5, d.color2, { entra = 0.2, gira = -2, brillo = 2.2, alfa = { 0.1, 0.1, 0.1, 0.2, 1 } })
		end)
		task.wait(0.75)
		tragados(centro, r * 1.15, 6 + d.rework * 2, dura - 0.75 + 0.05, 1.3)
		for golpe = 1, 5 do
			Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.3, if golpe % 2 == 1 then d.color else d.color2, { brillo = 1.7, alto = 0.58, alfa = { 0.6, 0.1, 0.6 }, giro = golpe })
			Vfx.motas("FxRaya", CFrame.new(centro), { n = 9, color = d.color, color2 = BLANCO, area = V(r * 1.9, 5, r * 1.9), tam = { 0, 2, 1.4 }, vida = { 0.26, 0.3 }, vel = { 0 }, brillo = 2.8, suma = 1 })
			if golpe % 2 == 1 then
				brazos(centro, r * 0.95, 2, 2.6, d.color, d.color2, 0.3)
			end
			if golpe == 1 then
				Vfx.fogonazo(centro, r * 0.6, d.color2, 0.3)
				sacudir(0.5, s)
			end
			sonido("succion", s, 0.7 + golpe * 0.08, 0.6)
			sonido("latido", s, 0.8 + golpe * 0.1, 0.7)
			task.wait(0.32)
		end
		-- se cierra y estalla
		supernova(centro, r, d.color, d.color2)
		Vfx.pilar(s, r * 0.2, 60, d.color, d.color2, 0.4)
		if d.rework >= 2 then -- estrellas que salen disparadas
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + 0.8
				local fuera = V(math.cos(a), 0.25, math.sin(a))
				Vfx.lanza("EstrellaC", deFrente(centro), deFrente(centro + fuera * r * 1.2), 1.6, 0.3, { velo = d.color2, claro = 0.55, sentido = Enum.EasingDirection.Out })
			end
		end
		sonido("explosion", s, 0.8, 1.6)
		sonido("angel", s, 1.2, 0.6)
		sacudir(1.2, s)
	end,
}

-- Corte orbital: el disco gira enfrente y corta, cada golpe ladeado al otro lado
function Cosmos.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	local ladeo = if d.combo == 3 then 8 else 34
	task.wait(0.06)
	local base = Vfx.alzado(d, ladeo * lado)
	local r = d.alcance * 0.9
	Vfx.mueve("AnilloSaturno", 0.24, function(f)
		local k = r / 9 * 0.56 * math.min(1, f * 6, (1 - f) * 3.5)
		return Vfx.alzado(d, ladeo * lado) * CFrame.new(0, 0, -r * 0.5) * A(0, f * 9 * lado, 0), V(k, 1, k)
	end)
	Vfx.tajo(base, r, -88 * lado, 92 * lado, 4.6, d.color, d.color2, 0.28, { entra = 0.08 })
	local c = Vfx.centroDe(d)
	Vfx.corte(c + d.dir * 6.5, d.alcance * 1.1, if d.combo == 3 then 45 elseif lado > 0 then 90 else 0, d.color2, 0.2)
	estrellitas(c + d.dir * r * 0.6, d.dir + base.RightVector * -lado * 0.6, 4 + d.rework * 2, 30, 36, 1.1, d.color, d.color2)
	sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.15))
	sonido("filo", d.pos, 1.8, 0.4)
end

-- Cuarto golpe seguido: una estrella revienta enfrente
function Cosmos.cierre(d: Vfx.Datos)
	local p = Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.7, 12) + ARRIBA
	astro(p, 3 + d.rework * 0.4, 0.4, d.color)
	Vfx.fogonazo(p, 9, d.color, 0.28)
	Vfx.piso("FxAro", p, 1, 9, 0.36, d.color2, { brillo = 2.1 })
	Vfx.piso("FxGalaxia", p, 1, 7, 0.7, VIOLETA, { entra = 0.2, gira = 2, brillo = 1.8, alto = 0.56 })
	estrellitas(p, ARRIBA, 8, 30, 90, 1.3, d.color, d.color2)
	sonido("golpazo", p, 1.4, 0.7)
	sacudir(0.35, p)
end

function Cosmos.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	if grande then
		supernova(pos + ARRIBA * 2, radio, c1, c2)
		sonido("explosion", pos, 1.1, 1.2)
		sacudir(0.6, pos)
		return
	end
	Vfx.fogonazo(pos, 6 + radio, c1, 0.26)
	astro(pos, 1.5 + radio * 0.2, 0.34, c1)
	estrellitas(pos, ARRIBA, 7, 26, 180, 1.2, c1, c2)
	Vfx.aro(pos, deFrente(pos).LookVector, 3.4, c2, 0.3)
	if pos.Y - Vfx.suelo(pos).Y < 7 then
		Vfx.piso("FxAro", Vfx.suelo(pos), 1, 5 + radio, 0.32, c2, { brillo = 2 })
	end
	sonido("chasquido", pos, 1.8, 0.6)
	sonido("magia", pos, 1.9, 0.4)
end

function Cosmos.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.8 + tam * 0.1 + rework * 0.08
	local astroC = Vfx.cuerpo("EstrellaC", nil, nil, c1, 0.62)
	local lunas = {}
	for i = 1, rework do
		lunas[i] = Vfx.cuerpo("PlanetaB")
	end
	Vfx.cola(p, "FxCintaEnergia", 3 * k, c1, c2, 0.34)
	Vfx.cola(p, "FxCintaEnergia", 4.4 * k, c2, VIOLETA, 0.26, true)
	Vfx.prende(p, CFrame.new(), "FxHalo", { cada = 9, color = c1, tam = { 5.5 * k, 6.5 * k }, vida = { 0.22 }, alfa = { 0.6, 0.55, 1 }, brillo = 1.4, suma = 1, pega = true, z = -1.5 })
	Vfx.prende(p, CFrame.new(0, 0, 1), "FxEstrellitas", { cada = 22, color = c2, color2 = c1, tam = { 1.2, 0.8, 0 }, vida = { 0.35, 0.7 }, vel = { 1, 6 }, abre = 180, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 2.6, suma = 1 })
	return {
		mueve = function(cf: CFrame, giro: number)
			local late = 1 + math.sin(giro * 2) * 0.1
			Vfx.colocar(astroC, cf * A(0, 0, giro * 0.9), Vector3.one * k * late)
			for i, x in lunas do
				local a = giro * 0.8 + i / #lunas * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 2.8 * k, math.sin(a) * 2.8 * k, 0.8) * A(giro, giro * 0.6, 0), Vector3.one * 0.26 * k)
			end
		end,
		acaba = function()
			Vfx.quita(astroC)
			for _, x in lunas do
				Vfx.quita(x)
			end
		end,
	}
end

-- Remate: la galaxia del piso se cierra en un punto, se lleva lo que hay y estalla
function Cosmos.remate(p: Vector3, c1: Color3, c2: Color3)
	local s = Vfx.suelo(p)
	local centro = s + ARRIBA * 7
	Vfx.piso("FxGalaxia", s, 17, 1.5, 0.72, VIOLETA, { entra = 0.72, gira = -9, brillo = 2, alto = 0.56, alfa = { 0.3, 0.1, 0, 0.2 } })
	Vfx.piso("FxSelloCosmos", s, 13, 2, 0.7, c1, { entra = 0.7, gira = 3, brillo = 1.9, alfa = { 0.2, 0.1, 0.4 } })
	tragados(centro, 15, 5, 0.72, 0.6)
	brazos(centro, 15, 3, 2.8, c1, c2, 0.6)
	Vfx.junta(centro, 14, 8, c2, 0.66)
	sonido("succion", p, 0.7, 1)
	task.wait(0.66)
	Vfx.estrella(centro, 8, BLANCO, 0.12)
	task.wait(0.08)
	supernova(centro, 9, c1, c2, 1.2)
	Vfx.pilar(s, 3, 60, c1, c2, 0.45)
	sonido("explosion", p, 0.9, 1.4)
	sonido("angel", p, 1.3, 0.6)
end

return Cosmos
