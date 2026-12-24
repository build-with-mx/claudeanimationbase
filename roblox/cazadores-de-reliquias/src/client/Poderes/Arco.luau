--!strict
-- Arco de Ra: flechas de sol con fuego turquesa, el halcón de oro que abre camino y el ojo que se abre en el cielo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local SOL, TURQUESA, HONDO, BLANCO = Color3.fromRGB(255, 190, 60), Color3.fromRGB(64, 226, 224), Color3.fromRGB(18, 110, 150), Color3.new(1, 1, 1)
local TARDE = Color3.fromRGB(214, 176, 128)
local chispas, rachas = Vfx.chispas, Vfx.rachas

local Arco = {}
Arco.usa = { kits = { "PoderLuz", "PoderAlas" }, dibujos = { "FxPluma", "FxLlamarada" } }

local function plumas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number)
	Vfx.motas("FxPluma", Vfx.hacia(p, dir), { n = n, color = SOL, color2 = Color3.fromRGB(255, 232, 170), tam = { 2.5, 2.5, 1.6 }, vida = { 0.7, 1.5 }, vel = { fuerza * 0.35, fuerza }, abre = abre, freno = 3, cae = 6, giro = { 0, 360 }, gira = { -140, 140 }, brillo = 1.8, suma = 0.45, alfa = { 0, 0, 0.2, 1 } })
end
-- Llama turquesa que se queda donde pegó una flecha.
local function llama(p: Vector3, k: number)
	Vfx.motas("FxLlamarada", CFrame.new(p + ARRIBA * 2.2 * k), { n = 1, color = HONDO, color2 = TURQUESA, tam = { 4 * k, 6 * k, 5 * k }, vida = { 0.55, 0.8 }, brillo = 2.6, suma = 0.75 })
	Vfx.motas("FxBrillo", CFrame.new(p), { n = 4, color = TURQUESA, area = V(2 * k, 0.5, 2 * k), tam = { 0.9, 0.6, 0 }, vida = { 0.4, 0.9 }, vel = { 5, 16 }, abre = 24, cae = -6, freno = 1, brillo = 3 })
end
local function boca(d: Vfx.Datos, lejos: number): Vector3
	return Vfx.centroDe(d) + d.dir * lejos + ARRIBA * 0.7
end

Arco.ataques = {
	-- Flecha de luz: el arco se enciende y truena al soltarla
	function(d: Vfx.Datos)
		Vfx.junta(boca(d, 3), 5, 4, if d.combo % 2 == 0 then TURQUESA else d.color, 0.11)
		task.wait(0.15)
		local p = boca(d, 3.4)
		local lado = Vfx.otroLado(d)
		-- la cuerda al soltarse: una media luna de luz de pie, con la forma del arco
		Vfx.tajo(Vfx.mirando(d, 90) * CFrame.new(0, 0, 3.4) * A(0, 0, 0.35 * lado), 8.6, -64, 64, 2.6 + d.rework * 0.4, d.color, d.color2, 0.26, { entra = 0.05, barre = 0, crece = 1.2, grueso = 0.9 })
		Vfx.aro(p, d.dir, 3.8 + d.rework * 0.4, d.color, 0.26, 2.6)
		Vfx.aro(p + d.dir * 5, d.dir, 2.4, d.color2, 0.34, 2.6)
		Vfx.estrella(p, 8 + d.rework, d.color, 0.2)
		Vfx.raya("FxCintaFilo", p, p + d.dir * 22, 2.6, d.color2, 0.26, { entra = 0.06, brillo = 2.6, w0 = 0.4 })
		rachas(p, d.dir, 4, 7, 60, 14, d.color)
		chispas(p, d.dir, 4, 44, 30, d.color, d.color2)
		sonido("soplo", d.pos, 1.8, 0.7)
		sonido("filo", d.pos, 1.8, 0.4)
	end,
	-- Flecha perforante: tres aros se alinean, la cuerda se tensa y sale un rayo que atraviesa todo
	function(d: Vfx.Datos)
		local mira = CFrame.lookAt(d.pos, d.pos + d.dir)
		Vfx.piso("FxSelloArco", d.pos, 6, 3.4, 0.6, d.color2, { entra = 0.24, gira = -2, brillo = 2 })
		for i = 1, 3 do
			task.delay((i - 1) * 0.06, function()
				local p = boca(d, 2 + i * 3.4)
				Vfx.lamina("FxAro", CFrame.lookAt(p, p + d.dir) * A(math.pi / 2, 0, 0), 5.4 - i * 0.6, 2.3 + i * 0.5, 0.5, if i == 2 then d.color2 else d.color, { entra = 0.18, brillo = 3, alfa = { 0.6, 0, 0, 1 } })
			end)
		end
		Vfx.junta(boca(d, 2.5), 9, 9, d.color2, 0.28)
		Vfx.halo(boca(d, 2.5), 7, d.color, 0.32, 1.6)
		sonido("succion", d.pos, 1.7, 0.7)
		task.wait(0.29)
		local de = boca(d, 3)
		local fin = de + d.dir * (d.alcance - 3)
		local r = d.radio
		Vfx.raya("FxCintaEnergia", de, fin, r * 3, d.color2, 0.36, { entra = 0.07, queda = 0.05, veces = 4, corre = 6, brillo = 2, w0 = 0.5, suma = 0.85 })
		Vfx.raya("FxCintaFilo", de, fin, r * 1.7, d.color, 0.42, { entra = 0.06, brillo = 3, w0 = 0.4 })
		Vfx.raya("FxCintaFilo", de, fin, r * 0.7, BLANCO, 0.46, { entra = 0.05, brillo = 4, w0 = 0.5 })
		Vfx.mueve("Taladro", 0.26, function(f)
			return CFrame.lookAt(de, fin) * CFrame.new(0, 0, -f * (d.alcance - 12)) * A(0, 0, f * 12), V(0.8, 0.8, 1.5) * (1 + d.rework * 0.12) * math.min(1, f * 8, (1 - f) * 5)
		end, { color = d.color2 })
		Vfx.lanza("FlechaRa", CFrame.lookAt(de, fin), CFrame.lookAt(fin - d.dir * 4, fin + d.dir), 1.9 + d.rework * 0.2, 0.16, { color = d.color, velo = SOL, claro = 0.4, estilo = Enum.EasingStyle.Linear, queda = 0.1 })
		for i = 1, 6 do -- los aros que va dejando al romper el aire
			task.delay(i * 0.022, function()
				local p = de + d.dir * d.alcance * i / 6.8
				Vfx.aro(p, d.dir, 2 + (i % 3) * 0.9 + d.rework * 0.4, if i % 2 == 0 then d.color else d.color2, 0.42, 2.4)
				chispas(p, d.dir, 3, 60, 26, d.color, d.color2)
				Vfx.piso("FxGrietas", p, 1.5, 3.6, 0.7, d.color2, { entra = 0.06, brillo = 2.4, alfa = { 0, 0.2, 0.6, 1 }, giro = i })
			end)
		end
		if d.rework > 0 then -- despierta: dos flechas turquesa que la escoltan enroscadas
			for _, k in { -1, 1 } do
				local puntos = {}
				for i = 0, 10 do
					local a = i / 10 * math.pi * 3
					puntos[i + 1] = de + d.dir * (d.alcance - 4) * i / 10 + (mira.RightVector * math.cos(a) + ARRIBA * math.sin(a)) * k * (1.4 + d.rework * 0.7)
				end
				Vfx.cinta("FxCintaEnergia", puntos, 1.8, d.color2, 0.4, { entra = 0.1, veces = 4, corre = 4, brillo = 2.6 })
			end
		end
		Vfx.fogonazo(de, 9, d.color, 0.28)
		task.delay(0.08, function()
			Vfx.fogonazo(fin, 13 + d.rework * 2, d.color2, 0.34)
			Vfx.motas("FxRayos", CFrame.new(fin), { n = 1, color = d.color, tam = { 9, 20 }, vida = { 0.3 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
			sonido("explosion", fin, 1.6, 0.5)
		end)
		sonido("propulsor", d.pos, 1.6, 0.6)
		sonido("filo", d.pos, 0.8)
		sacudir(0.4, d.pos)
	end,
	-- Vuelo del halcón: un halcón de oro se lo lleva en las garras y sigue de largo hacia el cielo
	function(d: Vfx.Datos)
		local fin = d.pos + d.dir * d.largo
		local pie = Vfx.suelo(d.pos)
		Vfx.piso("FxAro", pie, 1, 9, 0.4, d.color, { brillo = 2.2 })
		Vfx.piso("FxViento", pie, 3, 11, 0.4, d.color2, { gira = 6, brillo = 1.8 })
		Vfx.polvo(pie, 7, 4)
		plumas(d.pos + ARRIBA * 2, ARRIBA, 8, 26, 90)
		sonido("chillido", d.pos, 1.7, 0.6)
		sonido("soplo", d.pos, 1.1)
		local k = 0.62 + d.rework * 0.07
		Vfx.ave("Halcon", 0.95, 2.6, function(f)
			local s = f * 0.95
			local va = math.min(1, s / 0.24)
			local lejos = math.max(0, s - 0.24)
			local p = d.pos + d.dir * (d.largo * va + lejos * 46) + ARRIBA * (3.6 + math.sin(va * math.pi) * 3.4 + lejos ^ 1.5 * 46)
			local sube = math.clamp(lejos * 2.2, 0, 0.9)
			return CFrame.lookAt(p, p + d.dir + ARRIBA * sube), k * math.min(1, f * 9, (1 - f) * 4)
		end, { color = TURQUESA })
		local arco = {}
		for i = 0, 8 do
			arco[i + 1] = d.pos + d.dir * (d.largo * i / 8) + ARRIBA * (1 + math.sin(i / 8 * math.pi) * 4)
		end
		local lado = d.dir:Cross(ARRIBA)
		Vfx.cinta("FxCintaViento", arco, 8, d.color, 0.45, { entra = 0.2, veces = 2, corre = -2, brillo = 1.8 })
		for _, m in { -1, 1 } do -- la estela de la punta de cada ala
			local puntos = {}
			for i, p in arco do
				puntos[i] = p + lado * m * (4.6 + math.sin(i / 9 * math.pi) * 3) + ARRIBA * 2.4
			end
			Vfx.cinta("FxCintaFilo", puntos, 1.9, d.color2, 0.5, { entra = 0.2, brillo = 2.8 })
		end
		task.wait(0.22)
		for i = 1, 8 do -- el aletazo que aparta a todos
			local fuera = A(0, i / 8 * math.pi * 2, 0).LookVector
			rachas(fin + fuera * 3, fuera, 1, 7, 40, 10, d.color)
			plumas(fin + fuera * 3 + ARRIBA, fuera + ARRIBA * 0.5, 2, 36, 30)
		end
		Vfx.fogonazo(fin + ARRIBA, 11 + d.rework * 1.5, d.color, 0.3)
		Vfx.piso("FxAro", fin, 2, d.radio * 1.8, 0.42, d.color, { brillo = 2.4 })
		Vfx.piso("FxOndas", fin, 2, d.radio * 1.6, 0.6, d.color2, { brillo = 1.8, alto = 0.56 })
		Vfx.crater(fin, d.radio * 0.6, d.color2, Vfx.TIERRA, 0.7)
		if d.rework > 0 then
			for i = 1, 4 + d.rework do
				llama(Vfx.suelo(fin) + A(0, i / (4 + d.rework) * math.pi * 2, 0).LookVector * d.radio * 0.85, 0.9)
			end
		end
		sonido("viento", fin, 1.4, 0.9)
		sonido("golpazo", fin, 1.4, 0.7)
		sacudir(0.4, fin)
	end,
	-- Lluvia de Ra: se abre el ojo del sol en el cielo y dispara; la última flecha es del tamaño de un árbol
	function(d: Vfx.Datos)
		local r, s = d.radio, Vfx.suelo(d.punto)
		local cielo = s + ARRIBA * 23 + d.dir * 5
		local mira = (d.dir * -0.75 - ARRIBA).Unit -- el ojo se asoma hacia quien lo llama
		Cine.oscurecer(s, TARDE, 2.4)
		sonido("ascenso", s, 1.1)
		Vfx.piso("FxSelloArco", s, r * 0.3, r, 2.2, d.color2, { entra = 0.45, gira = -0.6, brillo = 2.2, alfa = { 0, 0.05, 0.1, 1 } })
		Vfx.piso("FxAro", s, r * 1.6, r, 0.7, d.color, { entra = 0.4, brillo = 2, alto = 0.56, alfa = { 0.7, 0.1, 0.2, 1 } })
		Vfx.mueve("SolAlba", 2.2, function(f) -- el ojo
			local crece = math.min(1, f * 5, (1 - f) * 6)
			return Vfx.hacia(cielo, mira) * A(0, f * 3, 0), r / 14.5 * crece
		end, { color = d.color })
		Vfx.lamina("FxSelloArco", Vfx.hacia(cielo + mira, mira), 2, r * 0.72, 2.2, d.color2, { entra = 0.45, gira = 0.8, brillo = 3, alfa = { 0, 0, 0.1, 1 } })
		Vfx.halo(cielo, r * 1.7, d.color, 1.4, 1.3)
		Vfx.alumbra(s + ARRIBA * 14, 58, d.color, 5, 2.2)
		task.wait(0.48)
		for tanda = 1, 6 do
			local ultima = tanda == 6
			for i = 1, if ultima then 1 else 3 + math.min(1, d.rework) do
				local a = tanda * 1.9 + i / 3 * math.pi * 2
				local p = if ultima then s else s + V(math.cos(a), 0, math.sin(a)) * r * azar:NextNumber(0.25, 0.88)
				local k = if ultima then 5.2 + d.rework * 0.4 else azar:NextNumber(2, 2.6)
				local de = cielo:Lerp(p + ARRIBA * 26, 0.5)
				local fin = p + ARRIBA * 3.2 * k * 0.5
				task.delay(if ultima then 0 else i * 0.025, function()
					Vfx.raya("FxCintaEnergia", de, p, k * 1.5, d.color2, 0.32, { entra = 0.11, veces = 2, corre = 3, brillo = 2.2, w0 = 0.15 })
					Vfx.raya("FxCintaFilo", de, p, k * 0.7, d.color, 0.36, { entra = 0.11, brillo = 3, w0 = 0.15 })
					Vfx.lanza("FlechaRa", CFrame.lookAt(de, p), CFrame.lookAt(fin, p - ARRIBA), k, 0.12, {
						color = d.color, velo = SOL, claro = 0.6, estilo = Enum.EasingStyle.Linear, queda = 0.35,
						alLlegar = function()
							if not ultima then
								Vfx.piso("FxAro", p, 1.5, 7, 0.32, d.color2, { brillo = 2.4 })
								Vfx.estrella(p + ARRIBA * 1.5, 7, d.color, 0.2)
								llama(p, 1.05)
								chispas(p + ARRIBA, ARRIBA, 4, 44, 60, d.color, d.color2)
								return
							end
							Vfx.pilar(s, 4 + d.rework * 0.5, 40, d.color, d.color2, 0.45)
							Vfx.fogonazo(s + ARRIBA * 4, 17, d.color, 0.38)
							Vfx.crater(s, r * 0.55, d.color2, Vfx.TIERRA, 0.9)
							Vfx.piso("FxAro", s, 3, r * 1.35, 0.5, d.color, { brillo = 2.5 })
							Vfx.piso("FxOndas", s, 3, r * 1.2, 0.8, d.color2, { brillo = 1.8, alto = 0.58 })
							for m = 1, 6 do
								llama(s + A(0, m / 6 * math.pi * 2, 0).LookVector * r * 0.6, 1.7)
							end
							chispas(s + ARRIBA, ARRIBA, 18, 86, 66, d.color, d.color2)
							sonido("golpazo", s, 0.85, 1.2)
							sonido("explosion", s, 1.2, 0.8)
							sacudir(0.8, s)
						end,
					})
				end)
			end
			sonido("filo", s, 1.1 + tanda * 0.08, 0.7)
			sacudir(0.18, s)
			task.wait(0.22)
		end
	end,
}

-- Golpe de cerca del halcón y cierre: el cuarto disparo sale por un sello de Ra
function Arco.cierre(d: Vfx.Datos)
	local p = boca(d, 4)
	Vfx.lamina("FxSelloArco", CFrame.lookAt(p, p + d.dir) * A(math.pi / 2, 0, 0), 1.5, 6 + d.rework, 0.6, d.color2, { entra = 0.12, gira = 3, brillo = 2.8, alfa = { 0, 0, 0.1, 1 } })
	Vfx.fogonazo(p, 11 + d.rework, d.color, 0.3)
	for i = 1, 3 do
		Vfx.aro(p + d.dir * i * 4, d.dir, 5.5 - i, if i % 2 == 0 then d.color else d.color2, 0.3 + i * 0.05, 2.6)
	end
	plumas(p, d.dir + ARRIBA * 0.4, 10, 40, 50)
	rachas(p, d.dir, 5, 8, 66, 14, d.color)
	chispas(p, d.dir, 10, 80, 36, d.color, d.color2)
	sonido("propulsor", p, 1.9, 0.5)
	sonido("golpazo", p, 1.5, 0.6)
	sacudir(0.3, p)
end

function Arco.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.72 + tam * 0.09 + rework * 0.08
	local flecha, punta = Vfx.cuerpo("FlechaRa", c1, nil, SOL), Vfx.cuerpo("PuntaLanza", c2, nil, c1)
	Vfx.cola(p, "FxCintaEnergia", 2 + tam * 0.35, c1, c2, 0.26)
	Vfx.prende(p, CFrame.new(), "FxBrillo", { cada = 26, color = c2, color2 = c1, tam = { 1.3, 0.7, 0 }, vida = { 0.25, 0.5 }, vel = { 1, 6 }, abre = 180, brillo = 3 })
	if rework > 0 then
		Vfx.prende(p, CFrame.new(), "FxLlamarada", { cada = 14, color = HONDO, color2 = TURQUESA, tam = { 2.6, 3.4, 2.4 }, vida = { 0.3, 0.45 }, vel = { 0, 2 }, abre = 180, brillo = 2.2, suma = 0.8, giro = { 0, 360 } })
	end
	return {
		mueve = function(cf: CFrame, giro: number)
			Vfx.colocar(flecha, cf * A(0, 0, giro * 0.5), Vector3.one * k)
			Vfx.colocar(punta, cf * CFrame.new(0, 0, -1.6 * k) * A(0, 0, -giro * 0.5), V(0.42, 0.42, 0.5) * k * 1.2)
		end,
		acaba = function()
			Vfx.quita(flecha)
			Vfx.quita(punta)
		end,
	}
end

function Arco.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	local s = Vfx.suelo(pos)
	Vfx.fogonazo(pos, if grande then 14 else 6.5 + radio, c1, 0.28)
	Vfx.motas("FxRayos", CFrame.new(pos), { n = 1, color = c2, tam = { 4 + radio, 9 + radio * 1.4 }, vida = { 0.24 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
	chispas(pos, ARRIBA, 6, 44, 100, c1, c2)
	if pos.Y - s.Y < 7 then
		Vfx.piso("FxAro", s, 1, 5 + radio, 0.32, c2, { brillo = 2 })
		llama(s, 0.8)
	end
	sonido("chasquido", pos, 1.7, 0.5)
	sonido("filo", pos, 1.4, 0.4)
end

-- Remate: el halcón cae en picada desde el sol y se vuelve una columna de fuego turquesa
function Arco.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local cielo = s + ARRIBA * 46 - dir * 20
	Vfx.piso("FxSelloArco", s, 2, 13, 1.8, c2, { entra = 0.2, gira = -1, brillo = 2.2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.mueve("SolAlba", 1.5, function(f)
		return CFrame.new(cielo) * A(0.42, f * 3, 0), 0.9 * math.min(1, f * 6, (1 - f) * 5)
	end, { color = c1 })
	Vfx.halo(cielo, 24, c1, 0.9, 1.4)
	sonido("chillido", s, 1.4, 1)
	Vfx.ave("Halcon", 0.42, 1, function(f)
		local g = f * f
		local q = cielo:Lerp(s + ARRIBA * 3, g)
		return CFrame.lookAt(q, s), 1.15 * math.min(1, f * 8)
	end, { color = c2 })
	task.delay(0.1, function()
		Vfx.raya("FxCintaEnergia", cielo, s, 9, c1, 0.4, { entra = 0.32, veces = 2, corre = 3, brillo = 2.2, w0 = 0.1 })
	end)
	task.wait(0.42)
	Vfx.pilar(s, 4, 70, c1, c2, 0.6)
	Vfx.fogonazo(s + ARRIBA * 4, 18, c1, 0.42)
	Vfx.crater(s, 8.5, c2, Vfx.TIERRA, 0.9)
	Vfx.piso("FxAro", s, 3, 20, 0.55, c1, { brillo = 2.5 })
	Vfx.piso("FxOndas", s, 3, 18, 0.8, c2, { brillo = 1.8, alto = 0.58 })
	for i = 1, 7 do
		llama(s + A(0, i / 7 * math.pi * 2, 0).LookVector * 6.5, 2)
	end
	Vfx.espiral("FxCintaEnergia", s, 7, 3, 26, 1.4, 3, 2.6, c2, c1, 0.5, { entra = 0.2, brillo = 2.4 })
	plumas(s + ARRIBA * 4, ARRIBA, 22, 52, 90)
	chispas(s + ARRIBA, ARRIBA, 20, 92, 70, c1, c2)
	sonido("golpazo", s, 0.75, 1.3)
	sonido("explosion", s, 1, 1)
	sacudir(0.85, s)
end

return Arco
