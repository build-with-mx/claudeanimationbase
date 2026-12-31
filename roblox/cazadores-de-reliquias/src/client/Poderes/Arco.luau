--!strict
-- Arco de Ra: flechas de luz de oro con plumas turquesa, alas de halcón, el disco del sol que abre su ojo y el halcón de oro.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ORO, AMBAR, HONDO, BLANCO = tono(rgb(255, 212, 74), rgb(214, 226, 255)), tono(rgb(168, 92, 8), rgb(92, 92, 214)), tono(rgb(17, 132, 148), rgb(98, 40, 204)), Color3.new(1, 1, 1)
	local TARDE = tono(rgb(214, 150, 96), rgb(150, 140, 214))
	local NOCHE = tono(rgb(168, 150, 216), rgb(204, 170, 150)) -- morada: el oro del arco resalta más que contra la tarde
	local BRILLO = 1
	local E = Estampas.de("Arco", { luz = AMBAR, vivo = ORO, hondo = HONDO, sube = 4, brillo = BRILLO }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	local function derecha(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- Donde está el arco: un poco adelante de quien dispara.
	local function boca(d: Vfx.Datos, lejos: number): Vector3
		return Vfx.centroDe(d) + d.dir * lejos + ARRIBA * 0.7
	end
	local function plumas(p: Vector3, dir: Vector3, n: number, fuerza: number, tam: number)
		E.bocanadas(p, dir, n, fuerza, 50, tam, 0.7)
	end
	-- El aro de luz que deja la cuerda al soltarse, o por donde pasa una flecha.
	local function aro(p: Vector3, tam: number, t: number, cabe: number?)
		Vfx.dibujo(E.nombre("Aro"), p, tam, t, { z = 0.4, cabe = cabe or 0.4, brillo = BRILLO })
	end
	-- El arco de luz gigante, tendido delante de quien dispara: tensado, suelta a los 0.15 s, salta hacia arriba (así no tapa a quien le pega) y
	-- se deshoja. `abre`: en vez de saltar se abre hacia los lados y se apaga: la orilla de la pantalla nunca lo corta.
	local function arcoDeLuz(d: Vfx.Datos, ancho: number, abre: boolean?)
		local nace = os.clock()
		if abre then
			Vfx.dibujo(E.nombre("Luz"), d.pos, ancho, 0.62, {
				z = 0.3, cabe = 2.4, brillo = BRILLO, ritmo = 1, cae = -d.dir, crece = { 1, 1, 1, 1.12, 1.4, 1.65, 1.8 }, alfa = { 0, 0, 0, 0.25, 0.6, 0.85, 1 },
				sigue = function()
					return boca(d, 3.5) + ARRIBA * 2.2
				end,
			})
			return
		end
		Vfx.dibujo(E.nombre("Luz"), d.pos, ancho, 0.8, { z = 0.3, cabe = 1.5, brillo = BRILLO, ritmo = 1, cae = -d.dir, sigue = function()
			local f = math.clamp((os.clock() - nace - 0.16) / 0.14, 0, 1)
			return boca(d, 3.5) + ARRIBA * (2.2 + ancho * 0.34 * f * (2 - f))
		end })
	end
	-- Una flecha (o lo que diga `que`) que va de `de` a `a` en `t` segundos, con la punta por delante.
	local function vuela(que: string, de: Vector3, a: Vector3, tam: number, t: number, cabe: number?)
		local f = 0
		durante(t, function(x)
			f = x
		end)
		Vfx.dibujo(que, de, tam, t, { veces = 20, z = 0.8, cabe = cabe or 0.6, brillo = BRILLO, cae = (a - de).Unit, sigue = function()
			return de:Lerp(a, f)
		end })
	end


	local Arco = {}
	Arco.usa = { kits = { "PoderAlas", "PoderLuz" }, dibujos = E.dibujos("Flecha", "Halcon", "Taladro", "Aro", "Estalla", "Brota", "Aura", "Alas", "Queda", "Bocanada", "Estela", "Onda", "Sello", "Huella", "Ave", "Luz", "Cae", "Ojo") }
	table.insert(Arco.usa.dibujos, "FxCintaEnergia")
	table.insert(Arco.usa.dibujos, "FxCintaFilo")
	Arco.ataques = {
		-- Flecha de luz: en cada tiro aparece el arco de luz gigante, ya tensado, y suelta; el tercero son dos flechas y el cuarto un halcón
		function(d: Vfx.Datos)
			arcoDeLuz(d, if d.combo == 4 then 26 + d.rework else 19 + d.rework * 0.5)
			task.wait(0.14)
			Vfx.chispas(boca(d, 5), d.dir, 4, 44, 30, d.color2, d.color)
			if d.rework > 0 then -- despierta: al soltar, las puntas del arco sueltan plumas
				local lado = derecha(d.dir)
				plumas(boca(d, 5) + lado * 7, lado + ARRIBA, d.rework, 20, 2.6)
				plumas(boca(d, 5) - lado * 7, -lado + ARRIBA, d.rework, 20, 2.6)
			end
			sonido("soplo", d.pos, 1.8, 0.7)
			sonido("filo", d.pos, 1.8 + d.combo * 0.06, 0.4)
		end,
		-- Flecha perforante: se tensa, una raya avisa y pasa un taladro de luz que abre un túnel de aros hasta su blanco; ahí revienta el sol, y
		-- ella sigue de largo
		function(d: Vfx.Datos)
			local largo = if d.largo > 1 then d.largo else d.alcance
			local de, a = boca(d, 2.5), boca(d, 0) + d.dir * largo
			local toca = Vfx.primero(d, d.radio)
			local hasta = math.clamp(if toca then (toca - de):Dot(d.dir) else largo * 0.6, 9, math.max(9, largo - 2)) -- a qué distancia está el primero que atraviesa
			local blanco = de + d.dir * hasta
			E.aura(d, 8.5, 0.5)
			Vfx.raya("FxCintaFilo", de, a, 0.7, d.color2, 0.34, { entra = 0.2, brillo = 1.6, w0 = 0.6 })
			Vfx.junta(de, 7, 7, d.color, 0.26)
			sonido("succion", d.pos, 1.7, 0.7)
			task.wait(0.15)
			arcoDeLuz(d, 23 + d.rework, true) -- el arco grande se tensa y suelta justo cuando sale el taladro
			task.wait(0.15)
			local t = 0.3
			vuela(E.nombre("Taladro"), de + d.dir * 4 + ARRIBA, a, 27 + d.rework * 2, t, 0.95)
			-- el taladro de verdad va dentro de la luz, y al final queda clavada la flecha
			local va = CFrame.lookAt(de + d.dir * 4 + ARRIBA, a + ARRIBA)
			Vfx.lanza("Taladro", va, va + (a - de - d.dir * 4), 2 + d.rework * 0.15, t, { color = ORO, estilo = Enum.EasingStyle.Linear, queda = 0.05, alLlegar = function()
				local clava = CFrame.lookAt(a + ARRIBA * 5 - d.dir * 4, Vfx.suelo(a))
				Vfx.brota("FlechaRa", clava, 1.3, { entra = 0.05, queda = 0.7, color = ORO, desde = V(1, 1, 0.5) })
			end })
			Vfx.raya("FxCintaFilo", de, a, d.radio * 1.1, ORO, 0.34, { entra = 0.16, brillo = 2, w0 = 0.3 })
			Vfx.raya("FxCintaFilo", de, a, d.radio * 0.4, BLANCO, 0.26, { entra = 0.16, brillo = 2.6, w0 = 0.3 })
			sonido("propulsor", d.pos, 1.5, 0.8)
			sonido("filo", d.pos, 1.1, 0.9)
			sacudir(0.3, d.pos)
			local n = math.max(3, math.floor(largo / 11))
			local lado = derecha(d.dir)
			for i = 1, n do -- por donde pasa: plumas que saltan a los lados y la marca en el piso
				task.delay(t * i / n, function()
					local q = de + d.dir * (largo * i / n)
					local k = if i % 2 == 0 then 1 else -1
					plumas(q + lado * k * 2, lado * k + ARRIBA * 0.7, 1 + d.rework, 22, 2.8)
					if d.rework > 0 then
						plumas(q - lado * k * 2, -lado * k + ARRIBA * 0.7, 1, 22, 2.4)
					end
					E.huella(Vfx.suelo(q) + lado * k * 1.5, d.radio * 0.8, 1.2)
				end)
			end
			for i = 1, 3 do -- el túnel: aros cada vez más grandes hasta el blanco
				task.delay(t * hasta / largo * i / 3, aro, de + d.dir * hasta * i / 3 + ARRIBA, 8 + i * 4 + d.rework, 0.4 + i * 0.05, 0.8)
			end
			task.delay(t * hasta / largo, function() -- le da
				local s = Vfx.suelo(blanco)
				Vfx.halo(blanco + ARRIBA * 2, 26, AMBAR, 0.35, 1.3)
				E.golpe(blanco + ARRIBA * 3, 19 + d.rework * 1.5, 0.6, -2)
				E.onda(s, 11 + d.rework, 0.45)
				E.huella(s, 7 + d.rework * 0.5, 1.8)
				for i = -1, 1, 2 do
					E.brote(s + lado * i * 7 + d.dir * 2, 10 + d.rework, 0.9, 0.5)
					plumas(blanco + ARRIBA * 2, lado * i + ARRIBA, 2 + d.rework, 26, 3)
				end
				sonido("explosion", blanco, 1.5, 0.6)
				sacudir(0.35, blanco)
			end)
			task.delay(t, function()
				Vfx.chispas(a, d.dir, 10, 60, 50, d.color2, d.color)
				if d.rework > 1 then
					eco().E.golpe(a + ARRIBA * 2, 12, 0.5)
				end
			end)
		end,
		-- Vuelo del halcón: salta con alas de oro (quien vuela va en medio), suelta plumas y al caer levanta una ráfaga
		function(d: Vfx.Datos)
			if Vfx.hay("HalconCuerpo") and d.largo > 4 then -- su halcón, de verdad, vuela encima de quien salta
				-- por delante y tantito arriba (junto a la cámara la taparía), subiendo casi derecho: así se le ve el lomo con las alas abiertas
				local de, a = d.pos + d.dir * 15 + ARRIBA * 3, d.pos + d.dir * (d.largo + 17) + ARRIBA * 7
				Vfx.ave("Halcon", 0.62, 2, function(f: number)
					local aqui = de:Lerp(a, math.min(1, f * 1.6))
					local cam = workspace.CurrentCamera -- si la cámara le queda cerca (al saltar hacia ella), se achica: las alas no cruzan la pantalla
					local cerca = if cam then math.clamp(((cam.CFrame.Position - aqui).Magnitude - 8) / 14, 0.05, 1) else 1
					return CFrame.lookAt(aqui, aqui + d.dir + ARRIBA * (1.7 - f * 0.5)), (1.3 + d.rework * 0.08) * cerca * math.clamp((0.95 - f) * 6, 0.05, 1) * math.min(1, 0.3 + f * 5)
				end, { color = ORO })
			end
			local s, fin = Vfx.suelo(d.pos), Vfx.suelo(d.pos + d.dir * d.largo)
			local lado = derecha(d.dir)
			Vfx.polvo(d.pos, 6, 4)
			sonido("chillido", d.pos, 1.2, 0.7)
			sonido("soplo", d.pos, 1.1)
			Vfx.dibujo(E.nombre("Alas"), d.pos, 13 + d.rework, 0.36, { veces = 24, z = 0.6, cabe = 0.95, brillo = BRILLO, crece = { 0.4, 1, 1, 1, 1, 0.7 }, sigue = function()
				return Vfx.centroDe(d) + ARRIBA * 1.2
			end })
			for i = 1, 4 do -- plumas que va soltando, a los lados y por el piso
				task.delay(i * 0.04, function()
					local p = Vfx.suelo(s + d.dir * (d.largo * i / 5) + lado * (if i % 2 == 0 then 5 else -5))
					plumas(p + ARRIBA * 3, lado * (if i % 2 == 0 then 1 else -1) + ARRIBA, 1 + d.rework, 14, 2.6)
				end)
			end
			task.wait(0.2)
			-- la ráfaga al caer: revienta en plumas por delante, y las flechas de luz se levantan en abanico
			E.onda(fin, d.radio * 1.7, 0.5)
			E.huella(fin, d.radio * 0.9, 1.6)
			Vfx.halo(fin + d.dir * 9 + ARRIBA * 5, 26, AMBAR, 0.35, 1.2)
			E.golpe(fin + d.dir * 9 + ARRIBA * 6, 19 + d.rework * 1.5, 0.6, -1)
			E.muralla(fin + d.dir * 3, d.dir, d.radio * 1.5, 12 + d.rework * 1.5, 5, 0.85, 0.2)
			Vfx.chispas(fin + ARRIBA * 2, d.dir + ARRIBA, 8 + d.rework * 2, 60, 70, ORO, d.color2)
			Vfx.polvo(fin, 8, d.radio)
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				plumas(fin + ARRIBA * 1.5, V(math.cos(a), 0.5, math.sin(a)), 1, 26, 2.8)
			end
			if d.rework > 0 then -- despierta: flechas que se clavan alrededor
				for i = 0, 1 + d.rework * 2 do
					local a = i / (2 + d.rework * 2) * math.pi * 2 + 0.6
					eco().E.brote(fin + V(math.cos(a), 0, math.sin(a)) * (d.radio + 2), 7, 0.8, 0.5)
				end
			end
			sonido("golpazo", fin, 1.3, 0.7)
			sacudir(0.3, fin)
		end,
		-- Lluvia de Ra: se hace tarde y el Ojo de Ra se abre contra el cielo, encima de la zona; de su iris cae una flecha por golpe
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 10), 26, { detras = 14, fondo = 14, tras = 10 })
			local jefe = Vfx.conJefe(s) -- detrás de él, más grande y más arriba: que se le asomen la cabeza y las dos alas
			local fondo = foro.dir
			local lado = derecha(fondo)
			E.sello(s, r * 0.3, r * 0.85, 2.2, 1)
			sonido("ascenso", s, 1, 0.8)
			-- el Halcón gigante: detrás del blanco, de frente a quien ataca desde el primer instante; cada golpe es un aletazo
			local sale, final = 0.6 - 0.11, 0.6 - 0.11 + 5 * 0.22
			local gigante = Vfx.hay("HalconCuerpo") and Vfx.hay("HalconAlaD") and Vfx.hay("FlechaRa")
			local talla = (3.6 + d.rework * 0.2) * foro.k * (if jefe then 1.2 else 1) -- unos 46 studs de punta a punta
			local mano = foro.pie + ARRIBA * (if jefe then 22 else 13) * foro.k
			local parado = (-fondo * 0.8 - ARRIBA * 0.6).Unit -- se cierne de cara a quien mira, con el lomo y las alas a la vista
			local banda = if azar:NextNumber() < 0.5 then 1 else -1
			local function posa(p: Vector3): CFrame
				return CFrame.lookAlong(p, parado)
			end
			local function halcon(centro: Vector3, k: number, baja: boolean)
				-- sale del piso ya con las alas abiertas
				Vfx.ave("Halcon", sale, 1, function(f: number)
					return posa(centro - ARRIBA * 16 * (1 - f) ^ 3), k * (0.35 + 0.65 * f)
				end, { color = ORO, velo = ORO, claro = 0.45, acaba = function()
					-- seis aletazos, uno por golpe
					Vfx.ave("Halcon", final - sale + 0.12, 6, function(f: number)
						return posa(centro + ARRIBA * 1.2 * math.sin(f * 6 * math.pi * 2)), k
					end, { color = ORO, acaba = function()
						if not baja then
							Vfx.ave("Halcon", 0.5, 2, function(f: number)
								return posa(centro + ARRIBA * 30 * f * f), k * (1 - f * 0.6)
							end, { color = ORO, velo = ORO, claro = 0.5 })
							return
						end
						-- se deja caer sobre el blanco y sale junto a la cámara, por un lado; a quien lo recibe le pasa por encima de la cabeza
						local fuera = if foro.ajeno then s - fondo * 18 + ARRIBA * 36 else d.pos - fondo * 16 + lado * banda * 15 + ARRIBA * 14
						local bajo = s + ARRIBA * (if foro.ajeno then 18 else 4)
						local function camino(f: number): Vector3
							return if f < 0.3 then centro:Lerp(bajo, (f / 0.3) ^ 2) else bajo:Lerp(fuera, (f - 0.3) / 0.7)
						end
						Vfx.ave("Halcon", 0.85, 3, function(f: number)
							local aqui = camino(f)
							return CFrame.lookAt(aqui, camino(f + 0.04)), k * math.clamp((1 - f) * 5, 0.05, 1) * (1 - f * 0.4)
						end, { color = ORO })
					end })
				end })
			end
			Cine.oscurecer(s, if gigante then NOCHE else TARDE, 2.3, d.ajena)
			if gigante then
				E.pasillo(d.pos + d.dir * 2, s, 0.5, 11, 2)
				halcon(mano, talla, true)
				if d.rework >= 2 then -- despierto: otro más chico a cada lado
					for x = -1, 1, 2 do
						halcon(mano + lado * x * 34 * foro.k + fondo * 6 + ARRIBA * 2, talla * 0.45, false)
					end
				end
				Vfx.halo(mano, 40, ORO, sale, 1.2)
				sonido("chillido", s, 0.8, 1)
			end
			-- el ojo: ancho, pegado a la orilla de arriba de la pantalla
			local cam = workspace.CurrentCamera
			local lejos = if cam then (V(s.X, 0, s.Z) - V(cam.CFrame.X, 0, cam.CFrame.Z)).Magnitude else 30
			local tope = 8.5 + 0.27 * lejos
			local mide = math.clamp(tope / 0.55, 14, 38) + d.rework * 1.5
			local centro = s + ARRIBA * math.max(tope - mide * 0.28, mide * 0.32)
			local iris = centro - ARRIBA * mide * 0.03
			if gigante then
				iris = mano
			else
				Vfx.dibujo(E.nombre("Ojo"), centro, mide, 2.35, { z = -2, cabe = 2, brillo = BRILLO, ritmo = 1 })
			end
			Vfx.alumbra(iris, 60, ORO, 3, 2.2)
			task.wait(0.6 - 0.11)
			for i = 1, 6 do
				local ultimo = i == 6
				local k = if i % 2 == 0 then 1 else -1
				local donde = if ultimo then s else Vfx.suelo(s + lado * k * r * (0.3 + 0.12 * i) + d.dir * r * (0.5 - 0.22 * i))
				Vfx.haz(E.nombre("Cae"), iris, donde + ARRIBA, 0.56, { z = 1, ritmo = 1, brillo = BRILLO }, 0.16)
				if gigante then -- del ala que baja salen flechas de verdad y se clavan
					local ala = mano + lado * k * talla * 4.6 + ARRIBA * 2
					for n = 1, if ultimo then 3 else 2 + math.min(1, d.rework) do
						local fin = Vfx.suelo(donde + lado * (n - 2) * (if ultimo then 5 else 3.5) + d.dir * (n % 2) * 3)
						local cf = CFrame.lookAt(ala, fin)
						Vfx.lanza("FlechaRa", cf, cf + (fin - ala) - cf.LookVector * 4, 1.35 + (if ultimo then 0.25 else 0), 0.11, { color = ORO, estilo = Enum.EasingStyle.Linear, queda = 0.45 })
					end
					Vfx.halo(ala, 20, ORO, 0.18, 1.3)
					sonido("soplo", ala, 1.2, 0.5)
				end
				if ultimo or d.rework > 0 then -- la última, el triple de ancha; despierta, todas dobles
					local n = if ultimo then 1 else 0
					for j = -n, 1, 2 do
						local aparte = lado * (if ultimo then j * 2.6 else -k * r * 0.45)
						Vfx.haz((if ultimo then E else eco().E).nombre("Cae"), iris + (if ultimo then aparte else V(0, 0, 0)), donde + aparte + ARRIBA, 0.56, { z = 1, ritmo = 1, brillo = BRILLO }, 0.16)
					end
				end
				task.delay(0.11, function()
					E.huella(donde, if ultimo then r * 0.5 else r * 0.26, 1.4)
					if i % 2 == 1 or ultimo then
						E.onda(donde, if ultimo then r else r * 0.45, 0.42)
					end
					Vfx.chispas(donde + ARRIBA, ARRIBA, 5, 40, 60, d.color2, d.color)
					sonido("filo", donde, 1.5 + i * 0.05, 0.5)
					if ultimo and gigante then
						E.muralla(if foro.ajeno then foro.pie else s, fondo, r * 1.9, 22, 5 + d.rework, 1.3)
						sonido("chillido", s, 1, 1)
					end
					if ultimo then
						E.golpe(s + ARRIBA * 3, r * 0.9, 0.5)
						E.quedan(s, r * 0.7, 3 + d.rework * 2, 1.2)
						sonido("explosion", s, 1.3, 0.8)
						sacudir(0.5, s)
					else
						sacudir(0.16, donde)
					end
				end)
				task.wait(0.22)
			end
		end,
	}

	-- Cuarto tiro: el arco de luz sale más grande (lo pinta el tiro) y aquí se le abren dos alas a los lados; la flecha es un halcón
	function Arco.cierre(d: Vfx.Datos)
		local p = boca(d, 4)
		local lado = derecha(d.dir)
		Vfx.dibujo(E.nombre("Alas"), p + ARRIBA * 2.5, 24 + d.rework * 2, 0.4, { veces = 24, z = -0.6, cabe = 1.6, brillo = BRILLO, crece = { 0.5, 1, 1.05, 1.1 }, alfa = { 0, 0, 0, 0.6 } })
		plumas(p, lado + ARRIBA * 0.5, 2, 26, 2.8)
		plumas(p, -lado + ARRIBA * 0.5, 2, 26, 2.8)
		E.onda(Vfx.suelo(d.pos), 7, 0.4)
		sonido("chillido", d.pos, 1.4, 0.8)
		sacudir(0.3, d.pos)
	end

	-- La flecha se ve por detrás: nada atrás que la tape, sólo un hilo de luz
	function Arco.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3, combo: number)
		local k = (0.8 + tam * 0.08) * (1 + rework * 0.1) * 1.35
		E.sale(combo)
		-- la flecha sale por fuera (a un lado o por arriba, según el golpe) y se junta con su camino a los pocos pasos
		local fuera = if combo == 3 then V(0, 1, 0) elseif combo == 4 then V(0, 0, 0) elseif combo % 2 == 1 then V(1, 0.3, 0) else V(-1, 0.3, 0)
		local desvio, andado = V(0, 0, 0), 0
		local dir, lado = p.CFrame.LookVector, p.CFrame.RightVector
		local function una(que: string, mide: number, aparte: number): () -> ()
			return Vfx.dibujo(que, p.Position, mide, 6, { veces = 20, z = 1, cabe = 0.85, brillo = BRILLO, cae = dir, sigue = function()
				return p.Position + dir * mide * 0.4 + lado * aparte + ARRIBA * 1.6 + desvio -- adelantada: nace delante de quien dispara, no encima
			end })
		end
		local quitar: { () -> () } = {}
		if combo == 4 then
			table.insert(quitar, una(E.nombre("Halcon"), 21 * k, 0))
		elseif combo == 3 then
			table.insert(quitar, una(E.nombre("Flecha"), 12 * k, 2.4))
			table.insert(quitar, una(E.nombre("Flecha"), 12 * k, -2.4))
		else
			table.insert(quitar, una(E.nombre("Flecha"), 14 * k, 0))
		end
		Vfx.cola(p, "FxCintaEnergia", if combo == 4 then 2.4 * k else 1.1 * k, c1, c2, 0.2, true)
		local desde = 0
		return {
			mueve = function(cf: CFrame, _giro: number, avance: number)
				desde += avance
				andado += avance
				local f = andado / 5
				desvio = cf:VectorToWorldSpace(fuera) * 4.4 * f * math.exp(1 - f)
				if desde > (if rework > 0 or combo == 4 then 14 else 28) then -- destellos que deja a los lados
					desde = 0
					local q = cf.Position + cf.RightVector * (if azar:NextNumber() < 0.5 then 2.6 else -2.6)
					Vfx.dibujo(E.nombre("Estela"), q, 3.4 * k, 0.3, { z = 0, brillo = BRILLO })
				end
			end,
			acaba = function()
				for _, f in quitar do
					f()
				end
			end,
		}
	end

	function Arco.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local s = Vfx.suelo(pos)
		local m = if grande then 1 else E.fuerte()
		E.golpe(pos, if grande then 15 else (15 + radio) * m, 0.5)
		if m > 1 and pos.Y - s.Y < 7 then -- el cuarto deja la flecha clavada
			Vfx.brota("FlechaRa", CFrame.lookAt(pos + ARRIBA * 5, s), 1.1, { entra = 0.05, queda = 0.5, calor = 0, color = c2, desde = V(1, 1, 0.5) })
		end
		Vfx.chispas(pos, ARRIBA, 6, 44, 100, c2, c1)
		if grande then
			E.bocanadas(pos, ARRIBA, 4, 26, 180, 2.8, 0.7)
		end
		if pos.Y - s.Y < 7 then
			E.huella(s, if grande then 5 else (3 + radio * 0.6) * m, 1.3)
			if grande then
				E.onda(s, 9, 0.4)
			end
		end
		sonido("chasquido", pos, 1.7, 0.5)
		sonido("filo", pos, 1.4, 0.4)
	end

	-- Remate: el halcón de oro cae en picada y abre las alas sobre el vencido
	function Arco.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		local lado = derecha(dir)
		sonido("chillido", s, 0.9, 1)
		E.sello(s, 3, 7.5, 1.6, 1)
		local lugar, alto = s, 22
		if not ya then
			lugar, alto = E.figura("Ave", s, 26, 1.7, { z = 0, ritmo = 1, cubre = 0.72 })
		else -- el halcón acaba de pasar: cierra su lluvia de flechas, de bulto, clavadas en rueda
			local base = math.atan2(dir.Z, dir.X)
			for i = 1, 5 do
				local a = base + (i - 3) * 0.75
				local fuera = V(math.cos(a), 0, math.sin(a))
				task.delay(math.abs(i - 3) * 0.05, function()
					Vfx.clava("FlechaRa", Vfx.suelo(s + fuera * 9), 2.1, (fuera + dir * 0.4).Unit, { color = ORO, velo = ORO, claro = 0.6, grueso = 1.25, hondo = 0.15, ladeo = 0.3, queda = 0.9, alto = 40 })
				end)
			end
		end
		task.wait(0.27)
		-- abre las alas: el sol revienta detrás de él
		E.golpe(lugar + ARRIBA * alto * 0.55, alto * 0.9, 0.6, -3)
		E.onda(s, 13, 0.5)
		Vfx.alumbra(s + ARRIBA * 6, 50, c1, 4, 0.7)
		Vfx.chispas(s + ARRIBA * 3, ARRIBA, 14, 60, 80, c2, c1)
		for i = -1, 1, 2 do -- flechas clavadas a los lados, bajas y lejos
			E.brote(s + lado * 10 * i + dir * 2, 7, 0.9, 0.5)
			plumas(s + lado * 6 * i + ARRIBA * 2, lado * i + ARRIBA, 2, 22, 2.6)
		end
		sonido("explosion", s, 1.2, 0.9)
		sacudir(0.5, s)
	end

	Arco.estampas = E
	return Arco
end
