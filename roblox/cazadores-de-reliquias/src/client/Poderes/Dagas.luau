--!strict
-- Dagas: lo más veloz del juego. Rayas finísimas que cruzan y se apagan, la rueda de filos, el vuelo con alas y la Reina, que se planta
-- detrás del blanco, manda a su enjambre y da el último corte de lado a lado.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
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
	local VIVO, HONDO = tono(rgb(46, 226, 205), rgb(168, 96, 255)), tono(rgb(6, 96, 116), rgb(66, 22, 150))
	local ORO, CLARO = tono(rgb(255, 206, 84), rgb(96, 255, 226)), tono(rgb(222, 255, 246), rgb(240, 230, 255))
	local NOCHE = tono(rgb(196, 160, 138), rgb(142, 172, 152)) -- la contraria a su color: así resalta

	local E = Estampas.de("Dagas", { luz = VIVO, vivo = ORO, hondo = HONDO, sube = 6, brillo = 1 }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- Un corte recto y delgado, de punta a punta: `giro` en grados. `x`: con qué juego se pinta; `cabe`: qué tanto de la pantalla puede cruzar.
	local function corte(p: Vector3, tam: number, giro: number, t: number, z: number, x: Estampas.Juego?, cabe: number?)
		local e = x or E
		Vfx.dibujo(e.nombre("Corte"), p, tam, t, { z = z, giro = giro, brillo = e.brillo, cabe = cabe or 0.7, ritmo = 0.8 })
	end
	-- El más largo: cruza la pantalla de lado a lado.
	local function filo(p: Vector3, tam: number, giro: number, t: number, z: number, x: Estampas.Juego?)
		local e = x or E
		Vfx.dibujo(e.nombre("Filo"), p, tam, t, { z = z, giro = giro, brillo = e.brillo, cabe = 2.6, ritmo = 0.8 })
	end
	-- Los dos cortes desiguales.
	local function cruz(p: Vector3, tam: number, t: number, z: number, x: Estampas.Juego?, espejo: boolean?)
		local e = x or E
		Vfx.halo(p, tam * 1.1, e.luz, t * 0.6, 1.1)
		Vfx.dibujo(e.nombre("Cruz"), p, tam, t, { z = z, espejo = if espejo == nil then azar:NextNumber() < 0.5 else espejo, brillo = e.brillo })
	end
	-- Escarabajos que salen volando desde `p` en todas direcciones y se pierden.
	local function sueltos(p: Vector3, n: number, lejos: number, t: number, k: number, color: Color3?)
		if not Vfx.hay("EscarabajoB") then
			E.quedan(Vfx.suelo(p), lejos * 0.5, math.min(n, 4), t + 0.5)
			return
		end
		local a0 = azar:NextNumber(0, 6)
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2
			local fuera = V(math.cos(a), azar:NextNumber(0.25, 0.7), math.sin(a)).Unit
			local fase = azar:NextNumber(0, 6)
			Vfx.mueve("EscarabajoB", t * azar:NextNumber(0.8, 1), function(f)
				local d = 1 - (1 - f) ^ 2
				local q = p + fuera * lejos * d + ARRIBA * math.sin(f * 7 + fase) * 0.8
				return CFrame.lookAlong(q, fuera) * A(0.35, 0, math.sin(f * 30 + fase) * 0.5), k * math.min(1, f * 8, (1 - f) * 5)
			end, { color = color or ORO })
		end
	end
	-- La Reina, de frente y tan grande como quepa: sube hecha de luz, abre las alas, se mece y se deshace a los `vive` segundos. `baja`: hacia
	-- dónde se lanza al final. Devuelve dónde le quedan las puntas de las alas (1 y -1) para que de ahí salgan sus cortes.
	local function reina(pie: Vector3, alto: number, vive: number, baja: Vector3?): (lado: number) -> Vector3
		local t = vive / 0.86
		Vfx.motas("FxHalo", CFrame.new(pie + ARRIBA * alto * 0.55), { n = 1, color = VIVO, tam = { alto, alto * 1.8, alto * 1.6 }, vida = { t * 0.7 }, alfa = { 0.35, 0.5, 1 }, brillo = 1, suma = 1, z = -4 })
		local cam = workspace.CurrentCamera
		local derecha = if cam then cam.CFrame.RightVector else V(1, 0, 0)
		local nace = os.clock()
		local function donde(): Vector3
			local va = os.clock() - nace
			local entra = math.clamp((va - 0.3) / 0.3, 0, 1) -- ya con las alas abiertas
			local cae = if baja then math.clamp((va - vive + 0.2) / 0.16, 0, 1) ^ 2 else 0
			return pie + (derecha * math.sin(va * 6.5) * alto * 0.045 + ARRIBA * (0.5 + 0.5 * math.sin(va * 9)) * alto * 0.05) * entra * (1 - cae) + (baja or Vector3.zero) * cae
		end
		Vfx.dibujo(E.nombre("Reina"), pie, alto, t, { pie = true, brillo = E.brillo, cabe = 0.8, sigue = donde })
		return function(lado: number): Vector3
			return donde() + ARRIBA * alto * 0.8 + derecha * lado * alto * 0.4
		end
	end

	local Dagas = {}
	Dagas.usa = { kits = { "Armas2", "PoderDagas" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Tajo", "Onda", "Queda", "Sello", "Huella", "Bocanada", "Corte", "Cruz", "Filo", "Reina") }
	Dagas.ataques = {
		-- Doble tajo: una raya de un lado, otra del otro, y la tercera las dos cruzadas
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			local r, c = d.alcance * 1.05, Vfx.centroDe(d)
			task.wait(0.05)
			local p = c + d.dir * r * 0.9 + ARRIBA * 0.5
			if d.combo == 3 then -- las dos a la vez: se cruzan delante
				E.tajo(d, 1, r * 0.7, 40, 0.28)
				E.tajo(d, -1, r * 0.7, 40, 0.28)
				cruz(p + ARRIBA * 0.6, r * 2 + d.rework, 0.36, 2.8, nil, false)
			else
				E.tajo(d, lado, r * 0.8, 22, 0.28)
				corte(p, r * 2 + d.rework, lado * 30, 0.27, 2.8)
				if d.rework > 0 then -- la segunda daga, un paso atrás y en el otro color
					Dibujo.espera(0.05, corte, p + ARRIBA * 1.3 - d.dir, r * 1.5, lado * 42, 0.24, 2.6, eco().E)
				end
			end
			Vfx.halo(p, 6, VIVO, 0.14, 0.8)
			Vfx.chispas(p, d.dir + ARRIBA * 0.2, 4 + d.rework * 2, 46, 34, d.color, d.color2)
			sonido("filo", d.pos, 1.45 + azar:NextNumber(0, 0.25), 0.8)
			if d.combo % 2 == 0 then
				sonido("tajo", d.pos, 1.5, 0.5)
			end
		end,
		-- Danza de filos: las hojas giran con el cuerpo y a cada vuelta se abre otra rueda de cortes, más grande
		function(d: Vfx.Datos)
			local r = d.radio
			local s0 = Vfx.suelo(d.pos)
			E.aura(d, 9, 0.5)
			E.sello(s0, 2, r * 0.75, 0.9, 3)
			E.huella(s0, r * 0.8, 1.5)
			if Vfx.hay("Dagas") then
				local hojas = {}
				for i = 1, 2 + math.min(2, d.rework) do
					hojas[i] = Vfx.cuerpo("Dagas", if i > 2 then eco().E.luz else VIVO)
				end
				durante(0.56, function(f)
					local c = CFrame.new(Vfx.centroDe(d))
					local k = math.max(0.02, math.min(1, f * 7, (1 - f) * 7)) * r / 5.2
					for i, x in hojas do
						Vfx.colocar(x, c * A(0, f * 12.6 + i / #hojas * math.pi * 2, 0) * CFrame.new(0, -0.3, -1.6) * A(0, 0, math.pi / 2), Vector3.one * k)
						if f >= 1 then
							Vfx.quita(x)
						end
					end
				end)
			end
			task.wait(0.07)
			local giro = azar:NextNumber(0, 6)
			for i = 1, 4 do
				local c = Vfx.centroDe(d)
				local s = Vfx.suelo(c)
				local x = E.toca(i)
				local abre = r * (0.55 + i * 0.11) -- cada rueda llega más lejos: la última, hasta donde pega
				x.onda(s, abre * 1.03, 0.38)
				if i % 2 == 1 then
					E.tajo(d, if i == 1 then 1 else -1, r * 0.5, 6 + i * 4, 0.32)
				end
				giro += 0.9
				for k = 1, 4 do -- la rueda de cortes, parados alrededor
					local a = giro + k / 4 * math.pi * 2
					local fuera = V(math.cos(a), 0, math.sin(a))
					corte(s + fuera * abre * 0.86 + ARRIBA * (1.5 + (k % 3) * 1.3), r * 0.62 + d.rework * 0.5, azar:NextNumber(-55, 55), 0.26, 0, x)
					Vfx.chispas(c + fuera * abre * 0.6, fuera + V(-fuera.Z, 0.2, fuera.X), 2, 50, 16, d.color, d.color2)
				end
				sonido("filo", d.pos, 1.1 + i * 0.14, 0.7)
				sacudir(0.14 + i * 0.05, s)
				task.wait(0.12)
			end
			local s = Vfx.suelo(Vfx.centroDe(d))
			sueltos(s + ARRIBA * 2, 5 + d.rework, r * 1.2, 0.6, 0.8)
			if d.rework >= 2 then
				eco().E.anillo(s, r * 1.05, 0.5)
				sueltos(s + ARRIBA * 3, 5, r * 1.3, 0.7, 0.8, eco().E.vivo)
			end
			sonido("viento", s, 1.8, 0.6)
		end,
		-- Vuelo del escarabajo: el caparazón se abre, le salen las alas, cruza dejando cortes a los dos lados y donde llega los cierra en dos tajos
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local doble = d.rework >= 2
			E.golpe(d.pos + ARRIBA, 8, 0.36, -1.5)
			E.onda(Vfx.suelo(d.pos), 8, 0.4)
			Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 4.5, VIVO, 0.42, { entra = 0.2, brillo = 1.8, w0 = 0.2 })
			for lado = -1, 1, 2 do -- las dos rayas largas de los lados: por ahí pasan las alas
				local x = if doble and lado > 0 then eco().E else E
				Vfx.raya("FxCintaFilo", d.pos + costado * lado * d.radio * 0.5 + ARRIBA * 0.6, fin + costado * lado * d.radio * 0.5 + ARRIBA * 0.6, 1.5, x.vivo, 0.5, { entra = 0.22, brillo = 2.2, w0 = 0.3 })
			end
			if Vfx.hay("ReinaAla") then
				local alas = { Vfx.cuerpo("ReinaAla", ORO), Vfx.cuerpo("ReinaAla", ORO), Vfx.cuerpo("ReinaVelo", VIVO), Vfx.cuerpo("ReinaVelo", VIVO) }
				durante(0.46, function(f)
					local cf = CFrame.lookAlong(Vfx.centroDe(d) + ARRIBA * 0.6 - d.dir * 0.6, d.dir)
					local k = Vector3.one * math.max(0.02, math.min(1, f * 9, (1 - f) * 7) * (1.25 + d.rework * 0.12))
					local bate = math.sin(f * 60) * 0.16
					local cierra = math.clamp((f - 0.6) / 0.25, 0, 1) -- al llegar las cierra de golpe
					for i, x in alas do
						local lado = if i % 2 == 1 then 1 else -1
						local alza = if i <= 2 then 0.5 - 1.3 * cierra else -0.06 + bate - 0.9 * cierra
						Vfx.colocar(x, cf * CFrame.new(0.5 * lado, 0, 0.7) * (if lado < 0 then A(0, math.pi, 0) else CFrame.identity) * A(0, 0, alza), k)
						if f >= 1 then
							Vfx.quita(x)
						end
					end
				end)
			else
				E.aura(d, 9, 0.45)
			end
			sonido("soplo", d.pos, 1.5)
			sonido("aleteo", d.pos, 1.6, 0.8)
			local n = 6 + d.rework * 2
			for i = 1, n do -- la estela: un corte a cada lado, que le va abriendo el paso
				local lado = if i % 2 == 0 then 1 else -1
				local va = d.pos + d.dir * (d.largo * (i + 0.6) / (n + 1))
				local p = va + costado * lado * azar:NextNumber(2.4, d.radio * 0.8) + ARRIBA * azar:NextNumber(0.2, 2.6)
				corte(p, d.radio * azar:NextNumber(1.5, 2), lado * azar:NextNumber(18, 62), 0.3, 0, E.toca(i))
				Vfx.chispas(p, ARRIBA + d.dir * 0.4, 3, 34, 80, d.color, d.color2)
				task.wait(0.17 / n)
			end
			task.wait(0.08)
			local p, s = fin + d.dir * 5 + ARRIBA * 1.8, Vfx.suelo(fin)
			cruz(p, 18 + d.rework * 1.5, 0.5, 0.5, nil, false)
			E.huella(s + d.dir * 3, d.radio * 1.1, 1.6)
			E.onda(s, d.radio * 1.7, 0.45)
			sueltos(p, 4 + d.rework, 11, 0.55, 0.75)
			if doble then
				Dibujo.espera(0.07, cruz, p + ARRIBA, 16, 0.45, 1, eco().E, true)
				eco().E.anillo(s, d.radio * 1.9, 0.5)
			end
			sonido("filo", fin, 0.95, 1.2)
			sonido("golpazo", fin, 1.5, 0.5)
			sacudir(0.4, fin)
		end,
		-- Mil escarabajos: la Reina se levanta detrás del blanco con las alas abiertas, cada golpe es un corte que baja de ellas mientras el
		-- enjambre cierra el cerco, y el último cruza la pantalla de lado a lado
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local ultimo = 0.55 + 6 * 0.13
			local doble = d.rework >= 2
			Cine.oscurecer(s, NOCHE, 2.2, d.ajena)
			E.aura(d, 10, 0.55)
			E.sello(s, 2, r * 1.1, 2, 2.4)
			E.huella(s, r * 0.9, 2.4)
			sonido("raspar", d.pos, 1.3, 0.8)
			sonido("aleteo", s, 1.3, 1)
			local alto = 34 + d.rework
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * (r * 0.25)), alto, { ancho = 11 })
			local punta = reina(foro.pie, alto * foro.k, ultimo + 0.04, -foro.dir * r * 0.5 - ARRIBA * 1.5)
			-- el enjambre da vueltas alrededor del blanco, cada vez más cerrado
			if Vfx.hay("EscarabajoB") then
				local n = 18 + d.rework * 3
				local total = ultimo + 0.5
				for i = 1, if doble then n * 2 else n do
					local a0, h, fase = i / n * math.pi * 2, azar:NextNumber(1.2, 9), azar:NextNumber(0, 6)
					local lejos, vuelta = if i > n then 1.35 else 1, if i > n then -6 else 7.5 -- los del segundo color, por fuera y al revés
					Vfx.mueve("EscarabajoB", total * azar:NextNumber(0.84, 0.98), function(f)
						local t = f * total
						local cerca = r * lejos * (1.15 - 0.55 * math.min(1, t / ultimo)) + math.sin(t * 9 + fase) * 1.6
						local a = a0 + t * vuelta
						local fuera = V(math.cos(a), 0, math.sin(a))
						local q = s + fuera * cerca + ARRIBA * (h * math.min(1, t / 0.3) + math.sin(t * 11 + fase) * 0.8)
						return CFrame.lookAlong(q, V(-fuera.Z, 0, fuera.X) * (if vuelta > 0 then 1 else -1)) * A(0.2, 0, -0.5 + math.sin(t * 40 + fase) * 0.25), azar:NextNumber(1.5, 2.2) * math.min(1, f * 10, (1 - f) * 6)
					end, { color = if i > n then eco().E.vivo else ORO })
				end
			else
				E.quedan(s, r, 6, ultimo + 0.4)
			end
			task.wait(0.55)
			for i = 1, 6 do -- sus cortes: bajan de la punta de un ala, luego de la otra
				local lado = if i % 2 == 0 then 1 else -1
				local x = E.toca(i)
				local a = azar:NextNumber(0, 6)
				local cae = s + V(math.cos(a), 0, math.sin(a)) * r * azar:NextNumber(0.1, 0.55)
				local p = cae + ARRIBA * azar:NextNumber(2.5, 5.5)
				Vfx.raya("FxCintaFilo", punta(lado), cae, 2.6, x.luz, 0.2, { entra = 0.05, brillo = 2.4, w0 = 0.15, color2 = x.vivo })
				corte(p, r * 1.9 + d.rework, -lado * azar:NextNumber(24, 66), 0.3, 2, x, 1)
				x.onda(s, r * (0.6 + i * 0.07), 0.38)
				x.brote(s + V(math.cos(a + 2.4), 0, math.sin(a + 2.4)) * r * 0.95, 9 + i, 0.7, 0.4) -- la arena se abre y salen más
				Vfx.chispas(p, ARRIBA, 4, 50, 80, d.color, d.color2)
				sonido("filo", p, 1.2 + azar:NextNumber(0, 0.5), 0.6)
				sacudir(0.2, s)
				task.wait(0.13)
			end
			-- el último: de lado a lado de la pantalla
			local medio = s + ARRIBA * 4.5
			Cine.fogonazo(NOCHE, 0.16, d, s)
			Vfx.raya("FxCintaFilo", punta(1), s, 4, VIVO, 0.3, { entra = 0.04, brillo = 2.6, w0 = 0.15, color2 = ORO })
			Vfx.raya("FxCintaFilo", punta(-1), s, 4, VIVO, 0.3, { entra = 0.04, brillo = 2.6, w0 = 0.15, color2 = ORO })
			filo(medio, 140, -7, 0.6, 3)
			cruz(medio + ARRIBA * 1.5, r * 2.5, 0.7, 2, nil, false)
			E.estalla(s, r * 0.8, d.color, d.color2, 0.9)
			E.muralla(s, d.dir, r * 1.05, 13 + d.rework * 2, 5, 0.9, 0.12)
			sueltos(s + ARRIBA * 4, 8, r * 1.7, 0.9, 1)
			sonido("golpazo", s, 1, 1.2)
			sonido("filo", s, 0.7, 1.3)
			sacudir(0.8, s)
			if doble then -- despierta, el otro color lo vuelve a cruzar al revés
				Dibujo.espera(0.08, filo, medio + ARRIBA * 2, 125, 17, 0.55, 4, eco().E)
				eco().E.onda(s, r * 1.7, 0.7)
				sueltos(s + ARRIBA * 5, 6, r * 2, 1, 1, eco().E.vivo)
			end
		end,
	}

	-- Cuarto golpe seguido: las dos dagas cruzan en grande, se abre la rueda de filos y salen escarabajos
	function Dagas.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local r = math.clamp(d.alcance * 1.1, 9, 15)
		local p, s = c + d.dir * r * 0.8, Vfx.suelo(c + d.dir * r * 0.5)
		cruz(p + ARRIBA, r * 1.9 + d.rework * 1.5, 0.55, 0.5)
		E.onda(s, r * 1.2, 0.4)
		E.huella(s, 5.5, 1.3)
		sueltos(p, 4 + d.rework, r, 0.5, 0.7)
		if d.rework > 0 then
			eco().E.anillo(s, r * 1.05, 0.5)
		end
		Vfx.chispas(p, d.dir + ARRIBA * 0.3, 8, 64, 50, d.color, d.color2)
		sonido("golpazo", p, 1.5, 0.6)
		sonido("filo", p, 1)
		sacudir(0.35, p)
	end

	-- Remate: la Reina se asoma y las dos tapas de su caparazón se cierran de golpe sobre el vencido; al abrirse sueltan la luz
	function Dagas.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.3 else 0.56
		E.sello(s, 3, 13, 2, 1.4)
		sonido("ascenso", p, 1.6, 0.5)
		if not ya then
			local lugar, mide = Vfx.encuadra(Vfx.suelo(s + dir * 9), 20)
			reina(lugar, mide, cuando + 0.1)
		end
		if Vfx.hay("ReinaAla") then
			local tapas = { Vfx.cuerpo("ReinaAla", ORO), Vfx.cuerpo("ReinaAla", ORO) }
			local k = 11.5 / math.max(1, Vfx.mide("ReinaAla").X)
			local total = cuando + 0.42
			local cf = CFrame.lookAlong(s + ARRIBA * 12, -dir)
			durante(total, function(f)
				local t = f * total
				if f >= 1 then
					Vfx.quita(tapas[1])
					Vfx.quita(tapas[2])
					return
				end
				local cierra = math.clamp((t - cuando + 0.11) / 0.1, 0, 1) ^ 2
				local suelta = math.clamp((t - cuando - 0.06) / 0.3, 0, 1)
				local kk = Vector3.one * k * math.max(0.02, math.min(1, f * 9, (1 - suelta) * 1.2))
				for i, lado in { 1, -1 } do
					local bisagra = cf * CFrame.new(lado * (2.6 + 9 * suelta), 6 * suelta, 0) * (if lado < 0 then A(0, math.pi, 0) else CFrame.identity)
					Vfx.colocar(tapas[i], bisagra * A(0, 0, math.rad(6 - 100 * cierra + 110 * suelta)), kk)
				end
			end)
		end
		task.wait(cuando)
		Cine.fogonazo(CLARO, 0.12, de, p)
		cruz(s + ARRIBA * 6, 28, 0.8, 3, nil, false)
		E.golpe(s + ARRIBA * 7, 22, 0.7, -2)
		E.onda(s, 18, 0.6)
		E.huella(s, 9.5, 2)
		sueltos(s + ARRIBA * 3, 9, 20, 1, 1)
		E.brasas(s + ARRIBA * 2, 13, 14, 1.4, c2)
		Vfx.chispas(s + ARRIBA * 3, ARRIBA, 12, 70, 80, c1, c2)
		Vfx.alumbra(s + ARRIBA * 8, 46, CLARO, 4, 0.8)
		sonido("golpazo", s, 0.9, 1.3)
		sonido("filo", s, 0.75, 1.2)
		sacudir(0.8, s)
	end

	Dagas.estampas = E
	return Dagas
end
