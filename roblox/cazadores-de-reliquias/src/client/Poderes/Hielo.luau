--!strict
-- Hielo: cometas de cristal, olas que revientan el piso, la ventisca que acaba en flor y el ciervo de escarcha.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local HONDO, FRIO, NIEVE = tono(rgb(38, 104, 220), rgb(110, 40, 204)), tono(rgb(96, 196, 255), rgb(240, 120, 236)), tono(rgb(226, 248, 255), rgb(236, 250, 255))
	local NOCHE = tono(rgb(170, 132, 150), rgb(146, 178, 160)) -- rosa ceniza, cálida: contra una noche azul el hielo se pierde
	local AZUL = tono(rgb(40, 112, 255), rgb(156, 60, 240))
	local PEDAZOS = { "Pedazo", "PedazoB" }

	local E = Estampas.de("Hielo", { luz = AZUL, vivo = NIEVE, hondo = HONDO, sube = -4, brillo = 1 }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- La flor: tres coronas de cristal que se abren una tras otra, y su corazón.
	local function flor(s: Vector3, k: number, queda: number)
		local giro = azar:NextNumber(0, 6)
		for i, nombre in { "FlorFuera", "FlorMedio", "FlorDentro", "FlorCorazon" } do
			task.delay((i - 1) * 0.05, function()
				Vfx.brota(nombre, CFrame.new(s) * A(0, giro + i * 0.5, 0), k, { entra = 0.14, queda = queda - (i - 1) * 0.05, calor = 0.3, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS, desde = V(0.25, 0.1, 0.25) })
			end)
		end
	end
	-- Carámbano que cae en diagonal, se clava y revienta.
	local function cae(fin: Vector3, de: Vector3, k: number, color: Color3)
		Vfx.raya("FxCintaHielo", fin + de * 24, fin, 3.6 * k, color, 0.28, { entra = 0.1, veces = 1.5, brillo = 2.2 })
		local cf = CFrame.lookAt(fin, fin - de) * A(-math.pi / 2, 0, 0)
		Vfx.lanza("Carambano", cf + de * 26, cf + de * 7 * k, k, 0.12, {
			color = NIEVE, estilo = Enum.EasingStyle.Linear, queda = 0.1,
			alLlegar = function()
				E.columna(fin, azar:NextNumber(10, 13) * k, 0.8)
				E.bocanadas(fin + ARRIBA, ARRIBA, 2, 16, 70, 3, 0.7)
				sonido("chasquido", fin, 1.5, 0.45)
			end,
		})
	end


	local Hielo = { duerme = "JefeLeviatan" }
	Hielo.usa = { kits = { "Hielo" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Ventisca", "Ciervo") }
	table.insert(Hielo.usa.dibujos, "FxCintaHielo")
	Hielo.ataques = {
		-- Esquirla: el cristal cuaja en la mano y sale con un reventón chico
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 8, AZUL, 0.22, 1.3)
			Vfx.aro(p, d.dir, 2.8 + d.rework * 0.6, d.color, 0.24)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 24, 34, 2.3, 0.5)
			Vfx.chispas(p, d.dir, 5 + d.rework * 2, 46, 28, NIEVE, FRIO)
			sonido("chasquido", d.pos, 1.8, 0.6)
		end,
		-- Picos de hielo: una ola de cristales que corre por el piso, cada vez más alta
		function(d: Vfx.Datos)
			E.aura(d, 10, 0.42)
			E.sello(Vfx.suelo(d.pos), 1.5, 8.5, 1, 1)
			Vfx.junta(d.pos, 9, 8, FRIO, 0.2)
			sonido("succion", d.pos, 1.6, 0.5)
			task.wait(0.2)
			local s = Vfx.suelo(Vfx.centroDe(d))
			local lado = V(-d.dir.Z, 0, d.dir.X)
			E.golpe(s + d.dir * 4 + ARRIBA * 2.5, 10, 0.4)
			sonido("hielo", s, 1, 1.4)
			sacudir(0.45, s)
			local n, ancho = 6, d.radio / 5
			for i = 1, n do
				local f = i / n
				local zig = if i % 2 == 0 then 1 else -1 -- va y viene de lado a lado: así se ve entera desde atrás
				local p = Vfx.suelo(s + d.dir * d.alcance * (0.1 + 0.84 * f) + lado * zig * d.radio * (if i == n then 0 else 0.62))
				local alto = (10 + 16 * f) * (1 + d.rework * 0.08)
				E.toca(i).columna(p, alto, 0.95 + f * 0.2)
				if i % 2 == 0 then
					E.huella(s + d.dir * d.alcance * (0.02 + 0.84 * f), d.radio * 1.7, 2)
					E.bocanadas(p + ARRIBA * 2, ARRIBA + d.dir, 3, 24, 60, 3 + f * 2, 0.8)
					for _, k in { -1, 1 } do -- a los lados quedan racimos esculpidos
						Vfx.brota(if i > 3 then "RacimoB" else "RacimoC", CFrame.new(Vfx.suelo(s + d.dir * d.alcance * (0.84 * f) + lado * k * d.radio)) * A(0, azar:NextNumber(0, 6), 0), (0.9 + f * 0.4 + d.rework * 0.1) * ancho, { queda = 0.8, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS })
					end
				end
				if d.rework > 0 and i % 2 == 1 then -- despierta: la ola se ensancha
					eco().E.columna(p + lado * d.radio * 1.4, alto * 0.72, 0.9)
				end
				sonido("chasquido", p, 1.7 - i * 0.14, 0.5)
				task.wait(0.028)
			end
			local fin = Vfx.suelo(s + d.dir * d.alcance * 0.96)
			Vfx.halo(fin + ARRIBA * 8, 30, AZUL, 0.4, 1.3)
			E.onda(fin, 11 * ancho, 0.5)
			-- la ola remata: un carámbano enorme cae donde acaba y deja su racimo
			cae(fin, (ARRIBA - d.dir * 0.35).Unit, 1.7 + d.rework * 0.15, d.color)
			Vfx.brota("RacimoA", CFrame.new(fin) * A(0, azar:NextNumber(0, 6), 0), (1.3 + d.rework * 0.1) * ancho, { entra = 0.1, queda = 0.9, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS })
			E.muralla(fin, d.dir, 11, 21 + d.rework * 1.5, 5, 0.95, 0.16) -- y detrás se levanta un abanico de cristales
			E.golpe(fin + ARRIBA * 9, 22 + d.rework * 2, 0.75, 3)
			E.brasas(fin + ARRIBA * 4, 10, 12, 1.4)
			Vfx.vuelan(PEDAZOS, fin + ARRIBA * 2, 6, 13, 1.2, 1, { cae = 70 })
			sacudir(0.5, fin)
			if d.rework >= 2 then
				flor(fin, 0.5, 0.7)
			end
		end,
		-- Paso helado: patina dejando el piso congelado y una hilera de cristales, y revienta al llegar
		function(d: Vfx.Datos)
			local s, fin = Vfx.suelo(d.pos), d.pos + d.dir * d.largo
			local lado = V(-d.dir.Z, 0, d.dir.X)
			E.golpe(d.pos + ARRIBA, 11, 0.4)
			E.aura(d, 10, 0.55)
			sonido("soplo", d.pos, 1.1)
			sonido("hielo", d.pos, 1.5, 0.6)
			Vfx.raya("FxCintaHielo", d.pos, fin, 5, d.color, 0.45, { entra = 0.14, veces = 2, brillo = 1.8, w0 = 0.3 })
			local n = 4
			for i = 1, n do
				task.delay(i * 0.04, function()
					local p = Vfx.suelo(s + d.dir * (d.largo * (i - 0.4) / n))
					E.huella(p, 6.5, 2.2)
					E.bocanadas(p + ARRIBA, ARRIBA - d.dir * 0.4, 2, 14, 50, 3.2, 0.7)
					for _, k in { -1, 1 } do
						E.columna(p + lado * k * azar:NextNumber(4, 5.4), azar:NextNumber(5.5, 8) + d.rework, 1)
					end
				end)
			end
			task.wait(0.2)
			local q = Vfx.suelo(fin)
			E.golpe(q + ARRIBA * 4, 15 + d.rework * 2, 0.7)
			E.onda(q, d.radio * 1.5, 0.5)
			E.bocanadas(q + ARRIBA * 2, ARRIBA, 5, 26, 80, 4, 0.8)
			E.brasas(q + ARRIBA * 2, 9, 9, 1.2)
			local corona = 3 + math.min(1, d.rework)
			for i = 1, corona do -- donde se detiene
				local a = i / corona * math.pi * 2
				E.toca(i).columna(q + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.8, 9, 0.8)
			end
			sonido("chasquido", q, 1.1, 0.8)
			sacudir(0.35, q)
		end,
		-- Ventisca: el Leviatán rompe el piso helado, se arquea sobre el blanco y ruge la tormenta; con el último golpe muerde y se abre la flor
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local k = r / 18
			Cine.oscurecer(s, NOCHE, 3.2, d.ajena)
			E.aura(d, 11, 1)
			E.sello(s, 2, r * 1.05, 2.9, 2)
			E.camino(d.pos + d.dir * 3, s, 0.4, 6)
			E.pasillo(d.pos + d.dir * 2, s, 0.5, 11 * k, 2.6)
			Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.4, d.color, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } }) -- el frío se junta al centro
			sonido("viento", s, 0.9, 1.4)
			sonido("rugido", s, 0.7, 0.9)
			-- derecho y de frente, detrás del blanco: sale del piso con las aletas en abanico y con el último golpe se echa a morder
			local alto = (26 + d.rework) * k
			local sale, ultimo = 0.35, 0.4 + 5 * 0.4
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 6 * k), alto, { fondo = 14, ancho = 14 * k })
			local pie, fondo = foro.pie, foro.dir
			local lado = V(-fondo.Z, 0, fondo.X)
			alto *= foro.k
			local sierpe = Espiritu.llama("JefeLeviatan", {
				vale = d.vale, alto = alto, dura = ultimo + 0.9, color = AZUL, claro = if d.rework == 1 then eco().E.vivo else NIEVE, fase = if d.rework >= 2 then 2 else 1,
				gestos = { { 0, "alerta", sale }, { 1.15, "alerta", 0.3 }, { ultimo - 0.4, "mordida", 0.4 } },
				arde = function(t: number): number -- nunca del todo apagado: le queda el filo celeste
					return if t < sale then 0.85 else math.max(0.15, 1 - (t - sale) / 0.3)
				end,
				donde = function(t: number): CFrame
					local f = math.clamp(t / sale, 0, 1)
					return CFrame.lookAlong(pie - ARRIBA * alto * 0.8 * (1 - f) ^ 3, -fondo)
				end,
			})
			if sierpe then
				Vfx.alumbra(pie + ARRIBA * 14 - fondo * (10 + 6 * k), 46, NIEVE, 2, 3.2) -- de noche su cuerpo es oscuro: luz del lado de quien mira
			end
			task.wait(0.36)
			-- rompe el piso
			E.golpe(pie + ARRIBA * 6, r * 1.3 * foro.k, 0.5)
			E.huella(s, r * 0.95, 2.7)
			Vfx.vuelan(PEDAZOS, pie + ARRIBA * 2, 8, r * 1.1, 1.3 * k, 1, { cae = 70 })
			if not sierpe then
				Vfx.dibujo(E.nombre("Ventisca"), s, r * 2.15, 2.15, { pie = true, veces = 20, z = 2, crece = { 0.3, 0.92, 1, 1.02, 1.04, 1, 0.5 } })
			end
			E.muralla(pie - fondo * 6 * k, fondo, r * 1.9, 26 * k * foro.k, 6 + d.rework, 2.5)
			Vfx.motas("FxCopo", CFrame.new(s + ARRIBA * 20 + fondo * 6), { cada = 34 + d.rework * 8, dura = 2, color = FRIO, color2 = NIEVE, area = V(r * 2.6, 2, r * 2), tam = { 1.3, 1.2, 0.6 }, vida = { 0.8, 1.4 }, vel = { 0, 3 }, abre = 180, cae = 17, brillo = 2, giro = { 0, 360 }, gira = { -120, 120 } })
			Vfx.alumbra(s + ARRIBA * 13, 52, NIEVE, 5, 2.6)
			sonido("hielo", s, 0.9, 1.2)
			sacudir(0.9, s)
			for golpe = 1, 5 do
				E.onda(s, r * (0.8 + golpe * 0.08), 0.5)
				for i = 1, 2 + math.min(1, d.rework) do
					-- caen a los lados y al fondo: enfrente taparían a la sierpe
					local a = azar:NextNumber(-0.5, 3.64)
					local lejos = r * azar:NextNumber(0.55, 0.98)
					local de = (ARRIBA + lado * azar:NextNumber(-0.5, 0.5)).Unit
					task.delay(i * 0.1, cae, s + (lado * math.cos(a) + fondo * math.sin(a)) * lejos, de, azar:NextNumber(0.9, 1.2), d.color)
				end
				sonido("viento", s, 1 + golpe * 0.06, 0.6)
				Cine.oscurecer(s, NOCHE, 1.1, d.ajena) -- que no amanezca a media tormenta
				task.wait(0.4)
			end
			-- el último golpe: la mordida
			Cine.fogonazo(NOCHE, 0.2, d, s)
			E.estalla(if sierpe then pie + fondo * 14 * k else s, r * (if sierpe then 0.75 else 0.95), d.color, NIEVE, 1.15)
			flor(s, k * (if foro.ajeno and d.ajena then 0.42 else 0.9), 0.75) -- a quien la recibe lo encierra; más grande se tragaría su cámara
			for i = 1, 6 + d.rework do
				local a = i / (6 + d.rework) * math.pi * 2
				task.delay(i * 0.03, E.toca(i).columna, s + V(math.cos(a), 0, math.sin(a)) * r * 0.86, azar:NextNumber(12, 17) * k, 0.95)
			end
			sonido("hielo", s, 0.7, 1.8)
			sonido("rugido", s, 1, 1)
			sonido("choque", s, 1.4, 0.8)
			sacudir(1.2, s)
			if d.rework >= 2 then
				eco().E.onda(s, r * 1.8, 0.7)
				eco().E.golpe(pie + ARRIBA * 15 * k * foro.k + fondo * 3 * k, 26 * k * foro.k, 0.9, 6)
			end
		end,
	}

	-- Punzada helada: una lanza de cristal que se rompe en la punta
	function Hielo.cerca(d: Vfx.Datos)
		task.wait(0.08)
		local c = Vfx.centroDe(d)
		local fin = c + d.dir * d.alcance
		E.gesto(d)
		Vfx.raya("FxCintaHielo", c + d.dir, fin, 4.6, d.color, 0.26, { entra = 0.05, brillo = 2.2, w0 = 0.2 })
		Vfx.lanza("Daga", CFrame.lookAt(c + d.dir * 2, fin), CFrame.lookAt(fin - d.dir * 3, fin + d.dir), V(2, 2, 2.3) * (1 + d.rework * 0.12), 0.08, {
			color = NIEVE, velo = NIEVE, claro = 0.3, sentido = Enum.EasingDirection.Out,
			alLlegar = function()
				E.golpe(fin - d.dir, 14 + d.rework * 1.2, 0.5)
				if d.combo == 3 then -- el tercero clava y brota
					E.columna(Vfx.suelo(fin), 9 + d.rework, 0.6)
				end
				E.huella(Vfx.suelo(fin), 4, 1.1)
				Vfx.halo(fin, 12, AZUL, 0.26, 1.2)
				E.bocanadas(fin, d.dir, 2 + d.rework, 22, 50, 2.6, 0.5)
			end,
		})
		Vfx.aro(c + d.dir * d.alcance * 0.55, d.dir, 2.8 + d.rework * 0.5, d.color, 0.26)
		Vfx.chispas(c + d.dir * 4, d.dir, 6 + d.rework * 2, 60, 22, NIEVE, FRIO)
		sonido("filo", d.pos, 1.7, 0.7)
		sonido("chasquido", d.pos, 1.5, 0.7)
	end

	-- Cuarto golpe seguido: tres racimos gigantes revientan enfrente, uno tras otro
	function Hielo.cierre(d: Vfx.Datos)
		local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
		E.golpe(p + ARRIBA * 4.5, 18 + d.rework * 1.5, 0.7, 1)
		Vfx.brota("RacimoB", CFrame.new(p) * A(0, azar:NextNumber(0, 6), 0), 0.55 + d.rework * 0.06, { entra = 0.1, queda = 0.5, calor = 0, sale = "rompe", desde = V(0.5, 0.1, 0.5) })
		E.huella(p, 7, 1.7)
		E.onda(p, 13, 0.5)
		E.bocanadas(p + ARRIBA * 2, ARRIBA, 4, 26, 70, 3.6, 0.75)
		sonido("hielo", p, 1.3, 1)
		sacudir(0.4, p)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5.5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.85)
			task.wait(0.05)
		end
	end

	function Hielo.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 1.2, c1, NIEVE)
			E.quedan(s, radio, 4, 1.4)
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + azar:NextNumber(0, 1)
				E.toca(i).columna(s + V(math.cos(a), 0, math.sin(a)) * radio * 0.8, azar:NextNumber(9, 13), 0.85)
			end
			sonido("hielo", s, 0.8, 1.6)
			sonido("choque", s, 1.5, 0.7)
			sacudir(0.6, pos)
			return
		end
		local m = E.fuerte()
		Vfx.halo(pos, (11 + radio) * m, AZUL, 0.28, 1.3)
		E.golpe(pos, (19 + radio) * m, 0.5, 1)
		E.bocanadas(pos, ARRIBA, 3, 22, 90, 2.6, 0.6)
		Vfx.chispas(pos, ARRIBA, 7, 44, 90, NIEVE, c1)
		if pos.Y - s.Y < 7 then -- a los pies del golpeado brota un racimo
			E.columna(s, (5.5 + radio * 0.6) * m, 0.75)
			E.onda(s, (6 + radio) * m, 0.4)
			E.huella(s, (3 + radio * 0.6) * m, 1.1)
		end
		if m > 1 and pos.Y - s.Y < 7 then -- el cuarto deja su racimo esculpido
			Vfx.brota("RacimoA", CFrame.new(s) * A(0, azar:NextNumber(0, 6), 0), 0.42 + radio * 0.05, { entra = 0.08, queda = 0.5, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS })
		end
		sonido("chasquido", pos, 1.4, 0.7)
	end

	function Hielo.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, _c2: Color3, combo: number?)
		local k = 0.62 + tam * 0.115 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, combo or 1)
		E.sale(combo)
		local quita = E.vuela(g, 14.5 * k, 26 + tam * 2, true)
		local punta = Vfx.cuerpo("Carambano", NIEVE) -- el cristal de verdad va en la punta
		local chicas = {}
		for i = 1, rework do
			chicas[i] = Vfx.cuerpo("Daga", NIEVE)
		end
		Vfx.cola(g, "FxCintaHielo", 4.5 * k, c1, HONDO, 0.34)
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				local cf = lleva(aqui, avance)
				Vfx.llevar(punta, cf * A(-math.pi / 2, giro * 1.5, 0), V(0.75, 0.75, 0.75) * k)
				for i, x in chicas do
					local a = giro * 0.8 + i / #chicas * math.pi * 2
					Vfx.llevar(x, cf * CFrame.new(math.cos(a) * 3 * k, math.sin(a) * 3 * k, 1.6), V(0.6, 0.6, 0.6) * k)
				end
			end,
			acaba = function()
				quita()
				suelta()
				Vfx.quita(punta)
				for _, x in chicas do
					Vfx.quita(x)
				end
			end,
		}
	end

	-- Remate: del reventón sale el ciervo de escarcha, le crecen los cuernos, resopla y se hace pedazos
	function Hielo.remate(p: Vector3, c1: Color3, _: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		E.sello(s, 2, 14, 2.3, 1.2)
		E.estalla(s, 10, c1, NIEVE, 0.8)
		sonido("hielo", p, 0.8, 1.6)
		sonido("ascenso", p, 0.8, 0.6)
		task.wait(0.14)
		if ya then -- la sierpe acaba de salir: cierra la flor de cristal, sin otra bestia
			E.golpe(s + ARRIBA * 9, 26, 0.8, -3)
			flor(s, 0.62, 1.5)
		else
			E.figura("Ciervo", s, 27, 1.95, { z = 2, ritmo = 0.8 })
		end
		local lado = V(-dir.Z, 0, dir.X)
		for i, x in { -9, 9, -13, 13 } do -- cristales a los dos lados
			task.delay(i * 0.05, E.columna, s + lado * x + dir * (i // 3 * 3), 12 - i, 1.4)
		end
		task.wait(0.85)
		sonido("soplo", p, 0.7, 1)
		E.onda(s, 16, 0.6)
		task.wait(0.5)
		sonido("hielo", p, 1, 1.4)
		sacudir(0.5, s)
		E.brasas(s + ARRIBA * 9, 14, 18, 1.4)
	end

	Hielo.estampas = E
	return Hielo
end
