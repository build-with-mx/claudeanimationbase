--!strict
-- Cosmos: la estrella que vuela, los anillos de Saturno que se abren con su planeta, el salto de estrella fugaz y la galaxia que se
-- hunde en un agujero negro, lo jala todo y revienta en supernova.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V, A = Vector3.new, CFrame.Angles
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego, anillos: (s: Vector3, radio: number) -> (), flota: (cual: string, p: Vector3, tam: number, t: number, crece: { number }, z: number?) -> () -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local AZUL, CELESTE, VIOLETA, MAGENTA = tono(rgb(50, 100, 255), rgb(224, 40, 96)), tono(rgb(116, 228, 255), rgb(255, 214, 120)), tono(rgb(123, 77, 255), rgb(232, 44, 120)), tono(rgb(190, 56, 220), rgb(255, 110, 60))
	local CLARO = tono(rgb(190, 215, 255), rgb(255, 230, 196))
	local OCASO = tono(rgb(176, 136, 150), rgb(136, 150, 196)) -- rosa ceniza: contra una noche azul el cosmos se pierde

	local E = Estampas.de("Cosmos", { luz = AZUL, vivo = CELESTE, hondo = MAGENTA, sube = 6, brillo = 1 }, otro, mezcla)

	-- Un punto a esa distancia de `s`, girado `a` radianes desde `dir`.
	local function alrededor(s: Vector3, dir: Vector3, a: number, lejos: number): Vector3
		local lado = V(-dir.Z, 0, dir.X)
		return Vfx.suelo(s + (dir * math.cos(a) + lado * math.sin(a)) * lejos)
	end
	-- Corona de auroras alrededor de `s`: se levantan una tras otra.
	local function corona(s: Vector3, radio: number, n: number, alto: number, t: number, giro: number)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			E.toca(i).brote(s + V(math.cos(a), 0, math.sin(a)) * radio, alto + (i % 2) * alto * 0.25, t, 0.42)
			task.wait(0.016)
		end
	end
	-- Una de sus figuras flotando en `p` (su centro).
	local function flota(cual: string, p: Vector3, tam: number, t: number, crece: { number }, z: number?): () -> ()
		return Vfx.dibujo(E.nombre(cual), p, tam, t, { veces = 16, z = z or 0, crece = crece, brillo = 1 })
	end
	-- Estrellas que caen hacia `centro` desde alrededor.
	local function caen(centro: Vector3, radio: number, n: number, t: number)
		for i = 1, n do
			local a = azar:NextNumber(0, 6.28)
			local de = centro + V(math.cos(a) * radio, azar:NextNumber(-3, 4), math.sin(a) * radio)
			local desde = os.clock()
			Vfx.dibujo(E.nombre("Queda"), de, azar:NextNumber(4.5, 6.5), t, { cabe = 0.3, brillo = 1, crece = { 1, 0.9, 0.3 }, sigue = function()
				local f = math.min(1, (os.clock() - desde) / t)
				return de:Lerp(centro, f * f)
			end })
		end
	end
	-- Los anillos: tres aros que se abren uno dentro de otro.
	local function anillos(s: Vector3, radio: number)
		E.onda(s, radio, 0.6)
		for i = 1, 2 do
			task.delay(i * 0.07, function()
				Vfx.tendida(E.nombre("Onda"), s, radio * (1 - i * 0.25), 0.6 - i * 0.05, { brillo = 1, giro = i * 40, cede = true })
			end)
		end
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, anillos = anillos, flota = flota }
	end
	local function eco(): Lado
		return lados[not otro]
	end


	local Cosmos = {}
	Cosmos.usa = { kits = { "PoderCosmos" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Galaxia", "Agujero", "Planeta") }
	Cosmos.ataques = {
		-- Polvo estelar: un tajo de noche y la estrella sale de la mano
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 8, AZUL, 0.22, 1.2)
			E.bocanadas(p + d.dir * 2, d.dir, 3 + d.rework, 24, 34, 2.4, 0.5)
			Vfx.chispas(p, d.dir, 5 + d.rework * 2, 44, 30, CELESTE, d.color2)
			sonido("magia", d.pos, 1.5, 0.5)
			sonido("soplo", d.pos, 1.3, 0.4)
		end,
		-- Anillos de Saturno: el planeta sube enfrente, enorme, sus anillos se abren de golpe por el piso y las auroras le hacen calle a los lados
		-- (en medio lo esconderían, y junto a la cámara taparían todo)
		function(d: Vfx.Datos)
			local r = d.radio
			local s = Vfx.suelo(d.pos)
			E.aura(d, 10, 0.5)
			E.sello(s, 2, r * 0.6, 0.6, 1)
			Vfx.piso("FxOndas", s, r * 0.7, r * 0.15, 0.24, CELESTE, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
			sonido("succion", d.pos, 1.4, 0.5)
			task.wait(0.25)
			s = Vfx.suelo(Vfx.centroDe(d))
			anillos(s, r * 1.25)
			local tam = 29 + d.rework * 2
			local lejos, techo = Vfx.encuadra(Vfx.suelo(s + d.dir * (r * 0.75 + 7)), 40, 0)
			flota("Planeta", lejos + ARRIBA * math.max(tam * 0.24, techo - tam * 0.34), tam, 1.25, { 0.3, 1.1, 1, 1, 1, 1, 1, 0.95, 0.25 }, 3)
			local function auroras(cerca: number, alto: number, n: number, t: number)
				for i = 1, n do
					for lado = -1, 1, 2 do
						E.toca(if lado < 0 then i else i + 1).brote(alrededor(s, d.dir, lado * (0.62 + i * 0.36), cerca), alto * (1.12 - i * 0.1), t, 0.45)
					end
					task.wait(0.03)
				end
			end
			Vfx.halo(s + ARRIBA * 3, r * 2.2, AZUL, 0.4, 1.1)
			Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.4, d.color, { brillo = 1.8, alto = 0.56 })
			E.huella(s, r * 0.75, 2.2)
			for _, a in { 0.85, -0.85 } do
				E.golpe(alrededor(s, d.dir, a, r * 0.95) + ARRIBA * 5, 12 + d.rework, 0.6, -1)
			end
			E.quedan(s + d.dir * r * 0.4, r * 0.8, 3 - d.rework // 2, 1.5)
			E.brasas(s + ARRIBA, r * 1.5, 16, 1.4, d.color2)
			Vfx.chispas(s + ARRIBA, ARRIBA, 12, 70, 80, CELESTE, d.color2)
			sonido("explosion", s, 1.3, 0.9)
			sonido("magia", s, 0.9, 0.8)
			sacudir(0.5, s)
			auroras(r * 1.02, 18 + d.rework * 2, 3, 0.95)
			if d.rework >= 2 then -- los anillos se abren otra vez
				task.wait(0.3)
				eco().anillos(s, r * 1.15)
				auroras(r * 1.4, 24, 1, 0.8)
				sonido("magia", s, 1.2, 0.7)
			end
		end,
		-- Salto estelar: sale de un destello, cruza como estrella fugaz dejando luceros y llega en una supernova chica
		function(d: Vfx.Datos)
			local s, fin = Vfx.suelo(d.pos), Vfx.suelo(d.pos + d.dir * d.largo)
			local lado = V(-d.dir.Z, 0, d.dir.X)
			local r = d.radio
			E.golpe(d.pos - d.dir * 1.5, 10, 0.45, -1)
			E.huella(s, 4, 1.4)
			sonido("soplo", d.pos, 1.5)
			sonido("magia", d.pos, 1.6, 0.5)
			local alto = ARRIBA * 2.5
			Vfx.raya("FxCintaEnergia", s + alto - d.dir * 2, fin + alto, 7, AZUL, 0.5, { entra = 0.17, veces = 2, corre = -3, brillo = 2, w0 = 0.2, color2 = MAGENTA })
			Vfx.raya("FxCintaFilo", s + alto, fin + alto + d.dir * 3, 1.8, BLANCO, 0.34, { entra = 0.17, brillo = 3, w0 = 0.2 })
			local n = if d.rework == 1 then 5 else 4
			for i = 1, n do -- luceros que se quedan por donde pasó, a un lado y al otro
				task.delay(i * 0.16 / n, function()
					local p = Vfx.suelo(s + d.dir * (d.largo * (i - 0.4) / n) + lado * (if i % 2 == 0 then 1 else -1) * r * 0.7)
					Vfx.dibujo(E.nombre("Queda"), p + ARRIBA * azar:NextNumber(1, 3.5), 4 + d.rework * 0.5, 0.75, { cabe = 0.25, brillo = 1, crece = { 0.3, 1, 1, 0.9, 0.2 } })
				end)
			end
			-- la estrella fugaz de verdad cruza por delante, y donde llega se abre su anillo
			local cruza = CFrame.lookAt(s + alto, fin + alto)
			Vfx.lanza("EstrellaC", cruza, cruza + (fin - s), 2.6 + d.rework * 0.2, 0.2, { color = CELESTE, estilo = Enum.EasingStyle.Linear, queda = 0.25 })
			task.wait(0.2)
			Vfx.brota("AnilloSaturno", CFrame.new(fin + ARRIBA * 2.5) * A(0.25, azar:NextNumber(0, 6), 0), r / 11, { entra = 0.16, queda = 0.6, calor = 0, color = CELESTE, desde = V(0.15, 1, 0.15) })
			Vfx.brota("PlanetaB", CFrame.new(fin + ARRIBA * 2.5), 0.9 + d.rework * 0.1, { entra = 0.12, queda = 0.6, calor = 0, color = MAGENTA, desde = V(0.2, 0.2, 0.2) })
			E.huella(fin, r * 0.9, 2)
			anillos(fin, r * 1.4)
			Vfx.piso("FxAro", fin, 1.5, r * 1.3, 0.4, CELESTE, { brillo = 2, alto = 0.56 })
			E.golpe(fin + d.dir * r * 0.9 + ARRIBA * 4, 14 + d.rework * 1.5, 0.65)
			Vfx.halo(fin + ARRIBA * 3, r * 3, AZUL, 0.35, 1.1)
			for i = -1, 1 do
				E.toca(i + 1).columna(alrededor(fin, d.dir, i * 1.25, r * 0.85), (if i == 0 then 12 else 9) + d.rework * 1.5, 0.8)
			end
			if d.rework >= 2 then
				for _, k in { -1, 1 } do
					eco().E.golpe(alrededor(fin, d.dir, k * 2, r) + ARRIBA * 3, 9, 0.5, -1)
				end
			end
			E.quedan(fin, r, 2 - d.rework // 2, 1.2)
			E.brasas(fin + ARRIBA, r, 10, 1.2, d.color2)
			Vfx.chispas(fin + ARRIBA * 2, ARRIBA, 8, 50, 80, CELESTE, d.color2)
			sonido("explosion", fin, 1.5, 0.7)
			sonido("magia", fin, 1.1, 0.6)
			sacudir(0.35, fin)
		end,
		-- Agujero negro: el hoyo se abre sobre el blanco, enorme y de verdad; los planetas le dan vueltas cada vez más cerca
		-- hasta que se los traga, y al final revienta en supernova
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local golpes, cada = 5, 0.32
			local abre, gira = 0.75, golpes * cada + 0.1
			local hondo = Vfx.hay("AgujeroNegro") and Vfx.hay("PlanetaA")
			local foro = Vfx.foro(d, s, 26, { detras = 14, fondo = 14, ancho = 15 })
			local fondo = foro.dir
			local centro = foro.pie + ARRIBA * (if hondo then 11 else 7.5)
			Cine.oscurecer(s, if hondo then OCASO else CLARO, 3.1, d.ajena)
			E.aura(d, 10, 0.5)
			E.sello(s, 2, r, 2.2, 1.4)
			E.pasillo(d.pos + d.dir * 2, s, 0.6, 13, 2.6)
			Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.7, CELESTE, { brillo = 1.6, alto = 0.56, alfa = { 0.8, 0.3, 0.1, 0.6 } })
			flota("Galaxia", centro, r * 1.9, 0.8, { 0.15, 0.9, 1, 1, 0.85, 0.5, 0.12 })
			Vfx.halo(centro, r * 2, AZUL, 0.7, 0.9)
			sonido("succion", s, 0.7, 1)
			sonido("ascenso", s, 0.8, 0.5)
			if hondo then
				-- ladeado hacia quien lo abre: de canto sería una raya
				local total = abre + gira
				local k = (2.4 + d.rework * 0.12) * r / 17 * foro.k
				local plano = CFrame.lookAlong(centro, fondo) * A(math.rad(-34), 0, math.rad(8))
				Vfx.mueve("AgujeroNegro", total + 0.12, function(f: number)
					local t = f * (total + 0.12)
					local crece = if t < abre then 0.1 + 0.9 * (t / abre) ^ 2 elseif t > total then math.max(0.05, 1 - (t - total) / 0.12) else 1 + 0.04 * math.sin(t * 19)
					return plano * A(0, t * 2.6, 0), k * crece
				end, { color = VIOLETA })
				-- cada planeta cruza la pantalla en espiral hasta caer dentro
				local function orbita(nombre: string, sale: number, cae: number, lejos: number, fase: number, talla: number, anillo: boolean?)
					local function va(f: number): (CFrame, number)
						local g = f * f
						local a = fase + f * 5.2 + g * 4
						local radio = lejos * foro.k * (1 - g) + 2
						local p = plano * CFrame.new(math.cos(a) * radio, 0.6, math.sin(a) * radio)
						return CFrame.new(p.Position) * A(0.3, f * 6, 0.2), talla * math.min(1, f * 6) * (1 - g * g * 0.8)
					end
					task.delay(sale, function()
						Vfx.mueve(nombre, cae - sale, va, { color = if anillo then CELESTE else MAGENTA, acaba = function()
							E.golpe(centro, 12 + d.rework * 2, 0.35, 2)
							sonido("succion", centro, 1.3, 0.7)
						end })
						if anillo then
							Vfx.mueve("AnilloSaturno", cae - sale, function(f: number)
								local cf, mide = va(f)
								return cf * A(0.5, 0, 0), mide * 0.62
							end, { color = CLARO })
						end
					end)
				end
				orbita("PlanetaB", 0.15, abre + cada * 3, r * 1.9, 0.4, 2.3)
				orbita("PlanetaA", 0.3, total, r * 2.2, 3.4, 2.4, true)
				if d.rework >= 1 then
					orbita("PlanetaB", 0.5, abre + cada * 4, r * 2.1, 5.1, 1.7)
				end
				if d.rework >= 2 then -- despierto: se traga otro mundo con sus anillos
					orbita("PlanetaA", 0.7, abre + cada * 2, r * 1.7, 1.6, 1.8, true)
					orbita("PlanetaB", 0.9, total - 0.1, r * 2.3, 2.5, 1.9)
				end
			end
			task.wait(abre)
			-- se abre: lo que hay alrededor cae hacia dentro en cada golpe
			if not hondo then
				flota("Agujero", centro, r * 2.9, gira + 0.02, { 0.12, 1.06, 1, 1, 1, 1, 1, 1, 1, 1, 1.05, 0.15 }, 1)
			end
			sonido("latido", s, 0.6, 1.2)
			for i = 1, golpes do
				Vfx.piso("FxOndas", s, r * 1.15, r * 0.15, 0.3, if i % 2 == 0 then MAGENTA else CELESTE, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.2, 0.6 } })
				caen(centro, r * (if hondo then 1.6 else 1.1), 3 + math.min(d.rework, 1), 0.3)
				E.bocanadas(centro, ARRIBA, 2, 14, 180, 3, 0.4)
				E.toca(i).golpe(alrededor(s, d.dir, i * 2.4, r * 0.7) + ARRIBA * 3, 10 + d.rework, 0.4, 1)
				if hondo then
					Vfx.halo(centro, r * 2.4, if i % 2 == 0 then MAGENTA else AZUL, 0.3, 1)
				end
				sonido("succion", s, 0.9 + i * 0.08, 0.6)
				sacudir(0.2, s)
				task.wait(cada)
			end
			task.wait(0.1)
			-- la supernova
			Cine.fogonazo(CLARO, 0.2, d, s)
			E.estalla(s, r * 0.8, d.color, d.color2, 1.15)
			anillos(s, r * 1.5)
			Vfx.alumbra(s + ARRIBA * 10, 60, CLARO, 5, 1.2)
			sonido("explosion", s, 0.8, 1.7)
			sonido("magia", s, 0.7, 1)
			sacudir(1.2, s)
			E.quedan(s, r, 4, 1.5)
			if hondo then
				E.golpe(centro, r * 2.2, 0.6, 3)
				E.muralla(foro.pie, fondo, r * 1.8, 26 * foro.k, 4 + d.rework, 1.4)
				Vfx.vuelan({ "EstrellaC" }, centro, 6 + d.rework * 2, r * 1.6, 1.3, 0.9, { cae = 30 })
			end
			if d.rework >= 2 then -- de la supernova nace otra galaxia
				eco().flota("Galaxia", centro + ARRIBA * 2, r * 1.7, 1.1, { 0.1, 0.8, 1, 1, 1, 0.9, 0.3 }, 5)
			end
			corona(s, r * 0.84, 5 + d.rework, 14, 0.85, azar:NextNumber(0, 6))
		end,
	}

	-- Corte orbital: un tajo de noche estrellada, cada golpe de otro lado, con su destello donde pega
	function Cosmos.cerca(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		task.wait(0.05)
		local r, c = d.alcance * 0.9, Vfx.centroDe(d)
		E.tajo(d, lado, r, if d.combo == 3 then 80 else 16, 0.46)
		if d.combo == 4 then -- el cuarto, los dos lados
			E.tajo(d, -lado, r, 16, 0.46)
		end
		local costado = V(-d.dir.Z, 0, d.dir.X)
		task.wait(0.05)
		E.golpe(c + d.dir * r * 0.95, 12 + d.rework, 0.5, -0.5)
		E.huella(Vfx.suelo(c + d.dir * r * 0.95), 4, 1.1)
		E.bocanadas(c + (d.dir + costado * lado * 0.5) * r * 0.9, d.dir + ARRIBA * 0.5, 2 + math.min(d.rework, 1), 12, 30, 2.6, 0.5)
		Vfx.halo(c + d.dir * r * 0.9, 12, AZUL, 0.24, 1)
		Vfx.chispas(c + d.dir * 6, d.dir - costado * lado * 0.7, 6 + d.rework * 2, 46, 30, CELESTE, d.color2)
		sonido("tajo", d.pos, 1.1 + azar:NextNumber(0, 0.15))
		sonido("magia", d.pos, 1.7, 0.4)
	end

	-- Cuarto golpe seguido: una supernova chica enfrente, con sus anillos y tres auroras
	function Cosmos.cierre(d: Vfx.Datos)
		local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
		E.golpe(p + ARRIBA * 4.5, 15 + d.rework * 1.5, 0.7, 1)
		E.huella(p, 7, 1.6)
		anillos(p, 13)
		E.bocanadas(p + ARRIBA * 2, ARRIBA, 4, 26, 60, 3.6, 0.7)
		sonido("explosion", p, 1.5, 0.8)
		sacudir(0.4, p)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.75)
			task.wait(0.05)
		end
	end

	function Cosmos.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local m = E.fuerte()
		if grande or m > 1 then -- estrellas de verdad que saltan: en lo grande y en el cuarto golpe
			Vfx.vuelan({ "EstrellaC" }, pos, if grande then 6 else 4, 6 + radio, if grande then 0.9 else 0.8, 0.7, { color = c2, cae = 20 })
		end
		if grande then
			local s = Vfx.suelo(pos)
			E.estalla(s, radio * 1.25, c1, c2)
			E.quedan(s, radio, 4, 1.4)
			sonido("explosion", pos, 1.1, 1.3)
			sacudir(0.6, pos)
			corona(s, radio * 0.75, 4, 11, 0.8, azar:NextNumber(0, 6))
			return
		end
		Vfx.halo(pos, (12 + radio) * m, AZUL, 0.3, 1.2)
		E.golpe(pos, (19 + radio) * m, 0.5, 1)
		E.bocanadas(pos, ARRIBA, 3, 24, 90, 2.6, 0.55)
		Vfx.chispas(pos, ARRIBA, 8, 50, 90, CELESTE, c2)
		if pos.Y - Vfx.suelo(pos).Y < 7 then
			E.onda(Vfx.suelo(pos), (7 + radio) * m, 0.42)
			E.huella(Vfx.suelo(pos), (3 + radio * 0.6) * m, 1.1)
		end
		sonido("magia", pos, 1.5, 0.6)
		sonido("golpe", pos, 1.2, 0.5)
	end

	function Cosmos.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3, combo: number?)
		local k = 0.62 + tam * 0.135 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, combo or 1)
		E.sale(combo)
		local quita = E.vuela(g, 13.6 * k, 28 + tam * 2)
		Vfx.cola(g, "FxCintaEnergia", 4 * k, c1, VIOLETA, 0.32)
		if rework > 0 then
			Vfx.cola(g, "FxCintaEnergia", 6 * k, c2, VIOLETA, 0.22, true)
		end
		Vfx.prende(g, CFrame.new(), "FxCuadritos", { cada = 16 + rework * 8, color = MAGENTA, color2 = CELESTE, tam = { 0.9, 0.7, 0 }, vida = { 0.35, 0.7 }, vel = { 2, 8 }, abre = 180, sube = 4, brillo = 2.1, suma = 0.6 })
		local astro = Vfx.cuerpo("EstrellaC", c2) -- la estrella de verdad, girando
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				Vfx.llevar(astro, lleva(aqui, avance) * A(0, 0, giro * 1.6), Vector3.one * k * 2.2)
			end,
			acaba = function()
				quita()
				suelta()
				Vfx.quita(astro)
			end,
		}
	end

	-- Remate: un agujero negro se traga al vencido, revienta en supernova y de ella nace una galaxia
	function Cosmos.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		local centro = s + ARRIBA * 6.5
		E.sello(s, 2, 14, 2.3, 1.2)
		Vfx.piso("FxOndas", s, 15, 2, 0.5, CELESTE, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.2, 0.5 } })
		if not ya then -- si el hoyo acaba de salir, sólo el reventón
			flota("Agujero", centro, 28, 0.62, { 0.1, 1.05, 1, 1, 0.9, 0.12 }, -2)
		end
		caen(centro, 12, 5, 0.5)
		sonido("succion", p, 0.7, 1)
		task.wait(0.58)
		Vfx.halo(centro, 40, AZUL, 0.6, 1.2)
		E.golpe(centro, 24, 0.95, -3) -- por detrás del vencido: no tapa a quien remata
		E.huella(s, 9.5, 2.6)
		anillos(s, 16)
		E.bocanadas(centro, ARRIBA, 6, 40, 82, 5, 0.9)
		E.brasas(s + ARRIBA * 2, 14, 16, 1.5, c2)
		sonido("explosion", p, 0.8, 1.5)
		sonido("magia", p, 0.7, 1)
		sacudir(0.7, p)
		task.spawn(corona, s, 9.5, 4, 13, 0.85, azar:NextNumber(0, 6))
		task.wait(0.3)
		if ya then -- el hoyo acaba de salir: lo que queda girando es un planeta con su anillo, de bulto
			local alto = CFrame.new(centro + ARRIBA * 3 + dir * 6) * A(math.rad(-24), 0, math.rad(14))
			Vfx.brota("AnilloSaturno", alto, 1.5, { entra = 0.2, queda = 1.2, calor = 0, sale = "apaga", color = CELESTE })
			Vfx.brota("PlanetaA", alto, 1.9, { entra = 0.2, queda = 1.2, calor = 0, sale = "apaga" })
		end
		local desde = os.clock()
		Vfx.dibujo(E.nombre("Galaxia"), centro, if ya then 26 else 34, 1.5, { veces = 16, z = 0, brillo = 1, crece = { 0.1, 0.8, 1, 1, 1, 1, 0.95, 0.4 }, sigue = function()
			local f = math.min(1, (os.clock() - desde) / 1.5)
			return centro + ARRIBA * 3 * f + dir * (4 + 8 * f)
		end })
		E.quedan(s, 11, 3, 1.5)
		task.wait(1.4)
		E.brasas(centro + ARRIBA * 3 + dir * 12, 10, 16, 1.4, c2)
	end

	Cosmos.estampas = E
	return Cosmos
end
