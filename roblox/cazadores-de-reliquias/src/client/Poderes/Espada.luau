--!strict
-- Espada: tajos limpios de oro y brasa que terminan en X, el giro que barre el piso y hace brotar hojas, la estocada que se vuelve luz y
-- después parte el aire de lado a lado, la luna que va rajando la tierra y la espada gigante que cae sobre el vencido.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ORO, BRASA, CLARO, LUMBRE = tono(rgb(255, 186, 60), rgb(92, 176, 255)), tono(rgb(228, 74, 24), rgb(28, 72, 224)), tono(rgb(255, 235, 164), rgb(210, 240, 255)), tono(rgb(214, 92, 16), rgb(30, 96, 230))
	local NOCHE = tono(rgb(168, 150, 216), rgb(204, 168, 146)) -- fría: el oro del tajo resalta
	local TIERRA = Vfx.TIERRA
	local ROCAS = { "Roca1", "Roca2", "Roca3" }

	local E = Estampas.de("Espada", { luz = LUMBRE, vivo = CLARO, hondo = BRASA, sube = -9, brillo = 1 }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	-- Un corte recto que se abre en dos: `giro` en grados.
	local function corte(p: Vector3, tam: number, giro: number, t: number, z: number)
		Vfx.dibujo(E.nombre("Corte"), p, tam, t, { z = z, giro = giro, brillo = 1, cabe = 0.6 })
	end
	-- Los dos cortes en X.
	local function cruz(p: Vector3, tam: number, t: number, z: number)
		Vfx.halo(p, tam * 1.15, LUMBRE, t * 0.6, 1.2)
		Vfx.dibujo(E.nombre("Cruz"), p, tam, t, { z = z, espejo = azar:NextNumber() < 0.5, brillo = 1 })
	end
	-- El piso cortado, suelto (sin pasar por `E.huella`, que va más grande).
	local function rajada(p: Vector3, r: number, t: number)
		Vfx.piso(E.nombre("Huella"), Vfx.suelo(p), r * 0.4, r, t, BLANCO, { entra = 0.07, brillo = 1, suma = 0, alfa = { 0, 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6), alto = 0.3, cede = true })
	end
	local function piedras(s: Vector3, n: number, radio: number)
		Vfx.vuelan(ROCAS, Vfx.suelo(s) + ARRIBA * 0.5, n, radio, 0.45, 0.6, { tinte = TIERRA })
		Vfx.polvo(s, n + 1, radio * 0.6)
	end

	local Espada = {}
	Espada.usa = { kits = { "Armas" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Corte", "Cruz", "Proa", "Gigante") }
	Espada.ataques = {
		-- Tajo: de un lado, del otro y de arriba abajo
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			local alto = d.combo == 3
			task.wait(0.05)
			local r, c = d.alcance * 0.92, Vfx.centroDe(d)
			E.tajo(d, lado, r, if alto then 62 else 16, 0.42)
			task.wait(0.05)
			local p = c + d.dir * r * 0.95
			corte(p, 8 + d.rework * 1.5 + (if alto then 3 else 0), if alto then 84 else lado * 32, 0.32, -0.5)
			if alto then
				rajada(p, 4 + d.rework * 0.6, 0.8)
			end
			Vfx.halo(p, 9, LUMBRE, 0.2, 0.9)
			Vfx.chispas(p, d.dir + ARRIBA * 0.2, 5 + d.rework * 2, 46, 34, d.color, d.color2)
			sonido("tajo", d.pos, 1.05 + azar:NextNumber(0, 0.2))
			if d.combo % 2 == 0 then
				sonido("filo", d.pos, 1.6, 0.4)
			end
		end,
		-- Corte giratorio: dos vueltas; en la primera barre el filo, en la segunda además brotan hojas alrededor
		function(d: Vfx.Datos)
			local r = d.radio
			E.aura(d, 10, 0.4)
			E.sello(Vfx.suelo(d.pos), 2, r * 0.66, 1, 1.6)
			if d.rework > 0 then -- despierta: giran con ella espadas gigantes de luz
				local espadas = {}
				for i = 1, 2 + d.rework do
					espadas[i] = Vfx.cuerpo("Espada", eco().E.vivo, nil, eco().E.luz)
				end
				durante(0.5, function(f)
					local c = CFrame.new(Vfx.centroDe(d))
					local crece = math.min(1, f * 6, (1 - f) * 6) * r / 8
					for i, x in espadas do
						Vfx.colocar(x, c * A(0, f * 9.5 + i / #espadas * math.pi * 2, 0) * CFrame.new(0, -0.5, -2.4) * A(0, 0, math.pi / 2), Vector3.one * math.max(0.02, crece))
						if f >= 1 then
							Vfx.quita(x)
						end
					end
				end)
			end
			task.wait(0.08)
			for i = 0, 1 do
				local c = Vfx.centroDe(d)
				local s = Vfx.suelo(c)
				local giro = azar:NextNumber(0, 6)
				E.tajo(d, if i == 0 then 1 else -1, r * (0.62 + i * 0.06), if i == 0 then 9 else 5, 0.44)
				E.onda(s, r * (1.15 + i * 0.1), 0.5)
				for k = 1, 5 do -- el filo va pegando todo alrededor
					local a = giro + k / 5 * math.pi * 2
					local fuera = V(math.cos(a), 0, math.sin(a))
					task.delay(k * 0.022, function()
						corte(s + fuera * r * 0.82 + ARRIBA * azar:NextNumber(1.6, 3.6), 7.5 + d.rework, azar:NextNumber(-60, 60), 0.32, 0)
					end)
					Vfx.chispas(c + fuera * r * 0.7, fuera + V(-fuera.Z, 0.2, fuera.X), 2 + d.rework, 52, 16, d.color, d.color2)
				end
				piedras(s, 4, r * 0.8)
				sonido("filo", d.pos, 0.85 + i * 0.2)
				sonido("viento", d.pos, 1.7, 0.5)
				sacudir(0.25 + i * 0.2, s)
				if i == 1 then
					E.huella(s, r * 0.85, 1.7)
					local n = 5 + d.rework
					for k = 1, n do
						local a = giro + k / n * math.pi * 2
						task.delay(k * 0.015, E.toca(k).columna, s + V(math.cos(a), 0, math.sin(a)) * r * 0.95, 9 + d.rework + (k % 2) * 2, 0.8)
					end
					sonido("golpazo", s, 1.4, 0.6)
				end
				task.wait(0.22)
			end
		end,
		-- Estocada veloz: se vuelve una corona de filo; los cortes llegan después y al final uno enorme parte el aire de lado a lado
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local costado = V(-d.dir.Z, 0, d.dir.X)
			E.golpe(d.pos - d.dir * 1.5, 9, 0.4, -1)
			E.onda(Vfx.suelo(d.pos), 8, 0.4)
			Vfx.polvo(d.pos, 6, 4)
			local quita = Vfx.dibujo(E.nombre("Proa"), d.pos, 16.5 + d.rework, 0.32, { veces = 24, z = 0.6, cabe = 0.95, brillo = 1, sigue = function()
				return Vfx.centroDe(d) + ARRIBA * 0.6
			end })
			Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 5, LUMBRE, 0.42, { entra = 0.17, brillo = 1.8, w0 = 0.2 })
			Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 4, 1.8, BLANCO, 0.3, { entra = 0.17, brillo = 2.6, w0 = 0.2 })
			sonido("soplo", d.pos, 1.3)
			sonido("filo", d.pos, 1.1)
			task.wait(0.19)
			local n = 5 + d.rework * 2
			for i = 1, n do -- cortes a un lado y al otro, por donde pasó
				local p = d.pos + d.dir * (d.largo * (i - 0.3) / n) + costado * (if i % 2 == 0 then 1 else -1) * azar:NextNumber(1.5, d.radio * 0.6) + ARRIBA * azar:NextNumber(-0.6, 2.4)
				Vfx.dibujo(E.nombre("Corte"), p, d.radio * azar:NextNumber(1.5, 2), 0.36, { giro = azar:NextNumber(-80, 80), brillo = 1, cabe = 0.42 })
				Vfx.chispas(p, ARRIBA + d.dir * 0.4, 3, 34, 80, d.color, d.color2)
				if i % 2 == 0 then
					sonido("filo", p, 1.3 + i * 0.08, 0.5)
				end
				task.wait(0.02)
			end
			quita()
			local s = Vfx.suelo(fin)
			local p = fin + d.dir * 7 + ARRIBA * 2.4
			Cine.fogonazo(CLARO, 0.1, d, s)
			Vfx.dibujo(E.nombre("Corte"), p, 46, 0.66, { giro = azar:NextNumber(-7, 7), brillo = 1, z = 0.4, cabe = 2.4 }) -- de orilla a orilla de la pantalla
			E.golpe(p, 13 + d.rework * 1.5, 0.55, -1)
			E.huella(s + d.dir * 3, d.radio * 1.2, 1.8)
			E.onda(s, d.radio * 1.8, 0.45)
			E.bocanadas(p, d.dir + ARRIBA * 0.4, 5 + d.rework, 40, 70, 3.4, 0.6)
			if d.rework > 0 then -- despierta: además brotan hojas donde termina
				for i = -1, 1, 2 do
					eco().E.columna(s + costado * i * d.radio * 1.2 + d.dir * 4, 9.5 + d.rework * 1.5, 0.8)
				end
			end
			piedras(fin + d.dir * 3, 5, 6)
			Vfx.chispas(p, costado, 6, 90, 14, d.color, d.color2)
			Vfx.chispas(p, -costado, 6, 90, 14, d.color, d.color2)
			sonido("golpazo", fin, 1.3, 0.7)
			sonido("filo", fin, 0.7)
			sacudir(0.45, fin)
		end,
		-- Luna cortante: cae la noche, una espada del tamaño de un templo da el tajo de lado a lado por encima de quien ataca, y de ese tajo
		-- sale volando la luna. Con el Rework II otra la cruza al revés.
		function(d: Vfx.Datos)
			local s = Vfx.suelo(d.pos)
			local lado = if azar:NextNumber() < 0.5 then 1 else -1
			local largo = 37 + d.rework * 2
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 13), largo * 1.1, { detras = 8 }) -- el plano que barre la hoja
			local fondo = foro.dir
			largo *= foro.k
			local costado = V(-fondo.Z, 0, fondo.X)
			Cine.oscurecer(s, NOCHE, 2, d.ajena)
			E.aura(d, 11, 0.45)
			E.sello(s, 10, 6, 0.9, 2.4)
			E.pasillo(d.pos + d.dir * 8, d.pos + d.dir * 44, 0.5, 9 + d.rework * 2, 1.6)
			for i = 1, 7 do -- luz que se junta
				local fuera = azar:NextUnitVector() * V(1, 0.6, 1)
				Vfx.raya("FxRaya", d.pos + fuera * 9, d.pos + fuera * 1.5 + ARRIBA * 2, 1.1, d.color, 0.1, { entra = 0.14 + i * 0.01, w0 = 0.2 })
			end
			sonido("succion", d.pos, 1.6, 0.6)
			-- El puño que la blande queda arriba y a un costado, un poco adelante; la hoja barre un plano de frente a la cámara.
			-- `a` en grados: 0 = punta al cielo, 90 = tendida hacia el otro lado, más = clavándose allá.
			local function blande(de: number, tarda: number, dura: number, lejos: number, suma: boolean?): boolean -- `tarda`: cuándo pasa por enfrente; `suma`: la del otro color
				local puno = foro.pie + fondo * lejos + costado * de * largo * 0.42 + ARRIBA * largo * 0.5
				local function puesta(a: number, sube: number?): CFrame
					local r, k = math.rad(a), sube or 0
					local va = ARRIBA * math.cos(r) - costado * de * math.sin(r)
					local filo = -ARRIBA * math.sin(r) - costado * de * math.cos(r) -- hacia donde corta
					return CFrame.lookAlong(puno + (ARRIBA * 26 + costado * de * 9) * k, va, -filo)
				end
				local carga = tarda * 0.5
				return Espiritu.arma("Espada", largo, d.rework > 0, {
					vale = d.vale, dura = dura, color = if suma then eco().E.luz else LUMBRE, claro = if suma or d.rework == 1 then eco().E.vivo else CLARO, crece = carga,
					arde = function(t: number): number
						return if t < tarda then 1 else math.max(0, 0.9 - (t - tarda) / 0.3)
					end,
					donde = function(t: number): CFrame
						if t < carga then -- se echa atrás
							return puesta(-18 - 26 * math.sin(t / carga * math.pi / 2))
						elseif t < tarda then -- el latigazo
							local f = (t - carga) / (tarda - carga)
							return puesta(-44 + 152 * f * f)
						end
						local f, k = math.min(1, (t - tarda) / 0.14), math.clamp((t - tarda - 0.12) / 0.22, 0, 1) -- se clava y…
						return puesta(108 + 22 * math.sin(f * math.pi / 2) - 62 * k * k, k * k) -- …se levanta: que se vea dónde pega la luna
					end,
				})
			end
			local si = blande(lado, 0.24, 0.62, 0)
			task.wait(0.19)
			local c = Vfx.centroDe(d)
			if si then -- el rastro del tajo, enorme, por encima
				corte(foro.pie + fondo + ARRIBA * (3 + largo * 0.34), largo * 1.25, lado * 28, 0.5, 2)
			else
				E.tajo(d, 1, 11.5, 58, 0.5)
				if d.rework > 0 then
					E.tajo(d, -1, 11, 52, 0.44)
				end
			end
			local p = c + d.dir * 9
			Cine.fogonazo(NOCHE, 0.12, d, s)
			Vfx.halo(p + ARRIBA * 1.5, 18, LUMBRE, 0.3, 1.1) -- sin estallido enfrente: lo que se tiene que ver es la luna
			E.huella(Vfx.suelo(p), 6.5, 1.5)
			E.onda(Vfx.suelo(c), 13, 0.45)
			E.bocanadas(p, d.dir, 4 + d.rework, 44, 34, 3.4, 0.6)
			for i = -1, 1, 2 do -- el aire se abre a los lados
				corte(p + costado * i * 6 + ARRIBA * 1.5, 11 + d.rework, i * 64, 0.42, 0)
			end
			piedras(p, 6, 6)
			Vfx.chispas(p, d.dir, 12, 80, 36, d.color, d.color2)
			sonido("filo", d.pos, 0.7, 1.4)
			sonido("golpazo", d.pos, 1.2, 0.8)
			sacudir(0.6, d.pos)
			-- donde se clava la punta
			local clava = Vfx.suelo(foro.pie - costado * lado * largo * 0.45)
			task.wait(0.12)
			if si then
				E.huella(clava, 7, 2)
				piedras(clava, 5, 5)
				E.columna(clava + fondo * 6, 12 + d.rework * 2, 1)
				sacudir(0.5, clava)
			end
			if d.rework > 1 and si and blande(-lado, 0.3, 0.85, 4, true) then -- la segunda, cruzada
				task.wait(0.3)
				local otra = Vfx.suelo(foro.pie + fondo * 4 + costado * lado * largo * 0.45)
				corte(foro.pie + fondo * 5 + ARRIBA * (3 + largo * 0.34), largo * 1.25, -lado * 28, 0.5, 2)
				E.huella(otra, 7, 2)
				piedras(otra, 5, 5)
				eco().E.columna(otra + fondo * 6, 14, 1)
				sonido("filo", otra, 0.6, 1.2)
				sonido("golpazo", otra, 1, 0.9)
				sacudir(0.6, otra)
			end
		end,
	}

	-- Cuarto golpe seguido: dos cortes enormes en X que parten el piso
	function Espada.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local r = math.clamp(d.alcance * 1.05, 10, 16)
		local costado = V(-d.dir.Z, 0, d.dir.X)
		local p = c + d.dir * r * 0.95
		local s = Vfx.suelo(p)
		cruz(p + ARRIBA * 1.4, r * 2 + d.rework * 2, 0.7, 0)
		E.huella(s, 6.5, 1.6)
		E.onda(s, 12, 0.42)
		E.bocanadas(p, d.dir + ARRIBA * 0.5, 4, 34, 60, 3.2, 0.6)
		if d.rework > 0 then -- despierta: brota una hoja a cada lado
			for i = -1, 1, 2 do
				eco().E.columna(s + costado * i * 7 + d.dir * 1.5, 9 + d.rework * 1.5, 0.8)
			end
		end
		piedras(p, 5, 6)
		Vfx.chispas(p, d.dir + ARRIBA * 0.3, 10, 70, 40, d.color, d.color2)
		sonido("golpazo", p, 1.15, 0.9)
		sonido("filo", p, 0.75)
		sacudir(0.4, p)
	end

	function Espada.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local s = Vfx.suelo(pos)
		cruz(pos + ARRIBA * radio * 0.4, radio * (if grande then 4 else 3.3), 0.8, 1)
		E.huella(s, radio * 1.1, 1.8)
		E.onda(s, radio * 1.9, 0.5)
		E.bocanadas(pos, ARRIBA, 5, 34, 80, 3.4, 0.7)
		E.brasas(s + ARRIBA, radio * 1.4, 10, 1.2, c2)
		piedras(pos, 4, radio)
		Vfx.chispas(pos, ARRIBA, 12, 70, 80, c1, c2)
		if grande then -- la luna abre la herida y ahí mismo cae la espada gigante, la que se acababa de levantar
			local cam = workspace.CurrentCamera
			local der = (if cam then cam.CFrame.RightVector else V(1, 0, 0)) * (if azar:NextNumber() < 0.5 then 1 else -1)
			task.wait(0.1)
			Vfx.clava("Espada", s, 5.4, (der - ARRIBA * 0.01).Unit, { grueso = 1.5, hondo = 0.1, ladeo = 0.3, queda = 0.75, alto = 64, color = LUMBRE, velo = ORO, claro = 0.72, alLlegar = function()
				E.golpe(s + ARRIBA * radio * 2, radio * 6, 0.85, -7)
				E.onda(s, radio * 2.6, 0.5)
				Vfx.alumbra(s + ARRIBA * 8, 44, CLARO, 4, 0.8)
				sonido("golpazo", s, 0.75, 1.2)
				sacudir(0.7, s)
			end })
			for i = -1, 1, 2 do
				E.columna(s + der * i * radio * 1.5, 10.5, 0.9)
			end
		end
		sonido("golpazo", pos, 1, 1)
		sonido("filo", pos, 0.8)
		sacudir(0.5, pos)
	end

	-- La luna: media luna de filo que va rajando el piso y levantando piedras
	function Espada.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
		local k = 0.9 + tam * 0.05 -- tam = 2 siempre
		-- sin copos por detrás: vista por la espalda, su propia cola la taparía
		local function vuela(mide: number, z: number, espejo: boolean): () -> ()
			return Vfx.dibujo((if espejo then eco().E else E).nombre("Bola"), p.Position, mide, 6, { veces = 20, z = z, cabe = 0.85, espejo = espejo, brillo = 1, sigue = function()
				return p.Position + ARRIBA * 2
			end })
		end
		local quita = vuela(22 * k, 1.5, false)
		local otra = if rework > 0 then vuela(20 * k, 1, true) else nil -- despierta: vuelan dos, cruzadas
		Vfx.cola(p, "FxCintaFilo", 9 * k, LUMBRE, BRASA, 0.24, true)
		Vfx.prende(p, CFrame.new(0, 0, 1), "FxCuadritos", { cada = 26, color = c1, color2 = c2, tam = { 1, 0.8, 0 }, vida = { 0.25, 0.5 }, vel = { 4, 16 }, abre = 180, cae = 20, brillo = 2.1, suma = 0.6 })
		local desde = 0
		return {
			mueve = function(cf: CFrame, _giro: number, avance: number)
				desde += avance
				if desde > 7 then
					desde = 0
					local q = cf.Position + cf.RightVector * azar:NextNumber(-2, 2)
					if q.Y - Vfx.suelo(q).Y < 7 then
						rajada(q, 4.6 * k, 1)
						Vfx.vuelan(ROCAS, Vfx.suelo(q) + ARRIBA * 0.5, 2, 4.5, 0.42, 0.5, { tinte = TIERRA })
					end
				end
			end,
			acaba = function()
				quita()
				if otra then
					otra()
				end
			end,
		}
	end

	-- Remate: el corte en X lo suspende, brotan hojas a los lados y del cielo cae la espada gigante
	function Espada.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cam = workspace.CurrentCamera
		local der = if cam then cam.CFrame.RightVector else V(-dir.Z, 0, dir.X)
		E.sello(s, 3, 13, 2.2, 0.8)
		cruz(s + ARRIBA * 5, 20, 0.6, 1)
		Vfx.chispas(s + ARRIBA * 4, ARRIBA, 10, 60, 80, c1, c2)
		sonido("filo", s, 0.9)
		sonido("ascenso", p, 1.4, 0.5)
		for i, x in { -1, 1, -1.6, 1.6 } do -- más chicas que la que viene, y a los lados: no la tapan
			task.delay(0.1 + i * 0.045, function()
				E.columna(s + der * x * 12 + dir * (if i > 2 then 5 else -1), if i > 2 then 8 else 10, 1.1)
				sonido("filo", s, 1 + i * 0.1, 0.6)
			end)
		end
		task.wait(0.32)
		local lugar, mide = Vfx.encuadra(s + dir, 33) -- que se vea hasta la empuñadura
		local cae = 0.17
		local filo = (der * 0.24 - ARRIBA).Unit
		-- la espada de verdad cae de punta y queda recostada; si no puede (o acaba de salir en la luna), su dibujo o sólo el golpe
		local si = not ya and Espiritu.arma("Espada", mide * 1.12, false, {
			vale = if de then de.vale else nil, dura = 1.7, color = LUMBRE, claro = ORO, grueso = 1.6,
			arde = function(t: number): number
				return if t < cae then 1 else math.max(0, 0.8 - (t - cae) / 0.3)
			end,
			donde = function(t: number): CFrame
				local f = math.min(1, t / cae)
				local rebota = if t > cae then 1.6 * math.sin(math.min(1, (t - cae) / 0.35) * math.pi) * (1 - math.min(1, (t - cae) / 0.35)) else 0
				return CFrame.lookAlong(lugar - filo * (mide * 0.8 + 60 * (1 - f * f) + rebota), filo, der) -- de plano a la cámara
			end,
		})
		if not si and not ya then
			lugar, mide = E.figura("Gigante", s + dir, 33, 1.9, { z = 2.5, ritmo = 0.85 })
		end
		task.wait(cae)
		Cine.fogonazo(CLARO, 0.12, de, p)
		E.golpe(lugar + ARRIBA * mide * 0.36, mide * 1.35, 0.8, -4)
		E.onda(s, 20, 0.6)
		E.huella(s, 10.5, 2.1)
		E.bocanadas(s + dir * 4 + ARRIBA * 2, ARRIBA, 6, 44, 80, 4, 0.8)
		E.brasas(s + ARRIBA * 2, 14, 14, 1.5, c2)
		piedras(s, 8, 9)
		Vfx.alumbra(s + ARRIBA * 8, 50, CLARO, 4, 0.9)
		sonido("golpazo", s, 0.7, 1.4)
		sonido("derrumbe", s, 1.2, 0.7)
		sacudir(0.9, s)
	end

	Espada.estampas = E
	return Espada
end
