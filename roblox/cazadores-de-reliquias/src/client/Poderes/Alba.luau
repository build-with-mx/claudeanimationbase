--!strict
-- Alba: tajos que son alas y sueltan plumas, el vuelo de luz que deja hojas aladas detrás, el sol que sale del piso, el rayo del
-- amanecer y, de remate, la Hoja del Alba que abre las alas con el sol a la espalda.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V = Vector3.new
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego, alas: (d: Vfx.Datos, tam: number, t: number) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local CLARO, ROSA, LUMBRE = tono(rgb(255, 240, 200), rgb(238, 246, 255)), tono(rgb(255, 130, 98), rgb(92, 156, 255)), tono(rgb(222, 92, 70), rgb(52, 104, 232))
	local TARDE = tono(rgb(240, 204, 190), rgb(196, 212, 240))
	local NOCHE = tono(rgb(168, 150, 216), rgb(206, 170, 150)) -- fría: su oro y su blanco resaltan

	local E = Estampas.de("Alba", { luz = LUMBRE, vivo = CLARO, hondo = ROSA, sube = -3, brillo = 1 }, otro, mezcla)

	-- El sol tallado. `alza`: qué tan arriba del piso queda su centro (0 = la mitad se esconde en el piso: apenas está saliendo).
	local function sol(donde: () -> Vector3, tam: number, t: number, z: number)
		Vfx.halo(donde(), tam * 1.3, LUMBRE, t * 0.7, 1.1)
		Vfx.dibujo(E.nombre("Sol"), donde(), tam, t, { z = z, cabe = 1.1, brillo = 1, ritmo = 0.9, sigue = donde })
	end
	-- Las alas en la espalda de quien ataca, de punta a punta más anchas que lo que envuelve a las otras armas.
	local function alas(d: Vfx.Datos, tam: number, t: number)
		Vfx.dibujo(E.nombre("Aura"), d.pos, tam, t, { z = -1.2, crece = { 0.3, 1, 1.05, 1.05, 1, 0.45 }, pie = true, brillo = 1, cabe = 1.34, sigue = function()
			return Vfx.centroDe(d) - ARRIBA * 3.2
		end })
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, alas = alas }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Plumas que salen y bajan flotando.
	local function plumas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number)
		E.bocanadas(p, dir, n, fuerza, abre, 3, 1.1)
	end

	local Alba = { duerme = "JefeAlba" }
	Alba.usa = { dibujos = E.dibujos("Estalla", "Brota", "Aura", "Tajo", "Onda", "Sello", "Huella", "Bocanada", "Sol", "Alada", "Haz", "Amanece") }
	Alba.ataques = {
		-- Filo del alba: un tajo que es un ala; al final de cada uno, un sol chiquito y plumas
		function(d: Vfx.Datos)
			local lado = Vfx.otroLado(d)
			local alto = d.combo == 3
			task.wait(0.05)
			local r, c = d.alcance * 0.88, Vfx.centroDe(d)
			E.tajo(d, lado, r, if alto then 62 else 14, 0.44)
			task.wait(0.05)
			local p = c + d.dir * r * 0.95
			E.golpe(p + ARRIBA * 0.6, 7.5 + d.rework * 1.2 + (if alto then 2 else 0), 0.38, -0.5)
			plumas(p, d.dir + ARRIBA * 0.6, 2 + d.rework, 24, 60)
			Vfx.chispas(p, d.dir + ARRIBA * 0.2, 4 + d.rework * 2, 44, 34, d.color, d.color2)
			sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.15))
			sonido("angel", d.pos, 1.9 + d.combo * 0.12, 0.18)
		end,
		-- Paso de luz: abre las alas, cruza volando y detrás brotan hojas aladas a un lado y al otro
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local costado = V(-d.dir.Z, 0, d.dir.X)
			alas(d, 22 + d.rework * 2, 0.75)
			E.golpe(d.pos - d.dir * 1.5, 10, 0.4, -2)
			E.onda(Vfx.suelo(d.pos), 9, 0.42)
			Vfx.raya("FxCintaTajo", d.pos - d.dir * 2, fin, 8, LUMBRE, 0.44, { entra = 0.16, brillo = 1.6, w0 = 0.15 })
			Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 3, BLANCO, 0.36, { entra = 0.16, brillo = 2.6, w0 = 0.2 })
			sonido("soplo", d.pos, 1.5)
			sonido("angel", d.pos, 1.4, 0.35)
			task.wait(0.19)
			local n = 4 + d.rework
			for i = 1, n do
				local s = Vfx.suelo(d.pos + d.dir * (d.largo * i / n) + costado * (if i % 2 == 0 then 1 else -1) * d.radio * 0.95)
				E.brote(s, 9 + i * 0.8 + d.rework, 0.8, 0.34)
				plumas(s + ARRIBA * 3, ARRIBA, 2, 20, 70)
				sonido("filo", s, 1.2 + i * 0.09, 0.5)
				task.wait(0.03)
			end
			local s = Vfx.suelo(fin)
			E.golpe(fin + d.dir * 4 + ARRIBA * 2, 17 + d.rework * 2, 0.7, -1)
			E.huella(s + d.dir * 2, d.radio * 1.2, 1.8)
			E.onda(s, d.radio * 1.8, 0.45)
			plumas(fin + d.dir * 3 + ARRIBA * 2, d.dir + ARRIBA, 5 + d.rework, 38, 80)
			Vfx.chispas(fin, ARRIBA, 8, 60, 70, d.color, d.color2)
			sonido("golpazo", fin, 1.4, 0.6)
			sacudir(0.35, fin)
		end,
		-- Corona solar: el sol sale del piso con quien ataca adentro y alrededor brota un cerco de hojas aladas
		function(d: Vfx.Datos)
			local r = d.radio
			local s = Vfx.suelo(d.pos)
			E.sello(s, r * 0.2, r * 0.82, 1.6, 1.2)
			Vfx.junta(d.pos + ARRIBA, r * 0.8, 8, d.color, 0.26)
			local t0 = os.clock()
			sol(function() -- va subiendo detrás de quien ataca
				local f = math.clamp((os.clock() - t0) / 0.9, 0, 1)
				return Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * (1 + 10 * f * (2 - f))
			end, r * 1.75 + d.rework * 2, 1.35, -5)
			sonido("ascenso", d.pos, 1.3, 0.8)
			task.wait(0.28)
			s = Vfx.suelo(Vfx.centroDe(d))
			Cine.fogonazo(CLARO, 0.1, d, s)
			E.onda(s, r * 1.3, 0.6)
			E.huella(s, r * 0.9, 2)
			local n = 6 + d.rework
			local giro = azar:NextNumber(0, 1)
			for i = 1, n do
				local a = giro + i / n * math.pi * 2
				local fuera = V(math.cos(a), 0, math.sin(a))
				task.delay(i * 0.012, E.toca(i).columna, s + fuera * r * 0.92, 11 + (i % 2) * 2 + d.rework, 0.9)
			end
			plumas(s + ARRIBA * 4, ARRIBA, 6 + d.rework, 42, 90)
			E.brasas(s + ARRIBA, r * 1.5, 14, 1.3, d.color)
			if d.rework > 0 then -- despierta: sube con las alas abiertas
				eco().alas(d, 23 + d.rework * 2, 0.95)
			end
			sonido("explosion", s, 1.4, 0.6)
			sonido("angel", s, 1, 0.7)
			sacudir(0.55, s)
		end,
		-- Juicio del amanecer: cae la noche, la Espada Viviente baja enfrente con el sol a la espalda, echa la punta atrás y da el tajo de
		-- arriba abajo; de donde pega sale el rayo que barre el piso hasta el horizonte. (Sin su cuerpo: el sol de antes dispara solo.)
		function(d: Vfx.Datos)
			local c0 = Vfx.centroDe(d)
			local costado = CFrame.lookAt(c0, c0 + d.dir).RightVector
			local r, largo = d.radio, d.alcance
			local s = Vfx.suelo(c0)
			local alto = 34 + d.rework * 1.5
			local lado = if azar:NextNumber() < 0.5 then 1 else -1
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 29), alto, { detras = 10, ancho = 9 }) -- sobre la línea, de frente a quien la llamó: una espada con alas, de pie
			local sitio, fondo = foro.pie, foro.dir
			alto *= foro.k
			local mira = (-fondo - V(-fondo.Z, 0, fondo.X) * lado * 0.17).Unit
			local baja = 0.35
			local viva = Espiritu.llama("JefeAlba", {
				vale = d.vale, alto = alto, dura = 2.4, color = LUMBRE, claro = if d.rework == 1 then eco().E.vivo else CLARO, fase = if d.rework >= 2 then 2 else 1, crece = 0.25,
				gestos = { { 0.1, "picada", 0.85, { clava = 1.1 } } }, -- sube, se queda un instante y cae de punta sobre la línea
				sin = { "Cadena", "Vencida", "Brillo", "Roca", "Yelmo", "Hombrera", "Guante", "Capa" },
				arde = function(t: number): number
					return if t < baja then 1 else 0.8 - (t - baja) / 0.25
				end,
				donde = function(t: number): CFrame
					-- su picada sube más de lo que cabe en la pantalla: mientras está arriba la bajo lo que le sobra, y cae completa
					local sobra = math.clamp((t - 0.2) / 0.4, 0, 1) * (1 - math.clamp((t - 0.82) / 0.13, 0, 1))
					local p = sitio + ARRIBA * (6 * (1 - math.min(1, t / baja)) ^ 2 - alto * 0.48 * sobra * sobra * (3 - 2 * sobra))
					return CFrame.lookAt(p, p + mira)
				end,
			})
			if viva then
				local pega = sitio -- donde se clava
				local detras = sitio + fondo * 9 + ARRIBA * alto * 0.62
				Cine.oscurecer(c0, NOCHE, 2.6, d.ajena)
				E.sello(s, 2, 10, 2, 1.4)
				sol(function()
					return detras
				end, alto * (1.5 + d.rework * 0.08), 2.2, -1)
				alas(d, 13, 0.55) -- chicas y un instante: no le tapan la vista de la Espada
				E.pasillo(s + d.dir * 6, s + d.dir * 30, 0.7, 8 + d.rework * 2, 1.7)
				Vfx.alumbra(detras, 60, d.color, 5, 1.8)
				sonido("ascenso", c0, 0.9)
				sonido("succion", c0, 0.9, 0.7)
				for i = 1, 3 do -- la luz se junta en su punta, allá arriba
					task.delay(0.2 + i * 0.18, Vfx.junta, sitio + ARRIBA * 3, 15 - i, 7, if i % 2 == 0 then CLARO else d.color, 0.26)
				end
				task.wait(0.62)
				Vfx.raya("FxCintaFilo", s + d.dir * 5 + ARRIBA, Vfx.suelo(s + d.dir * largo) + ARRIBA, 2.2, CLARO, 0.3, { entra = 0.14, brillo = 2.6 })
				task.wait(0.31)
				Cine.fogonazo(NOCHE, 0.12, d, Cine.masCerca(s, s + d.dir * largo))
				sonido("explosion", c0, 1.1, 1)
				sonido("angel", c0, 0.8, 0.9)
				sonido("filo", pega, 0.6, 1.4)
				sacudir(1, c0)
				E.onda(Vfx.suelo(pega), r * 1.6, 0.5)
				E.estalla(sitio + fondo * 9 + ARRIBA * 2, r * 1.7, d.color, d.color2, 1)
				plumas(sitio + fondo * 4 + ARRIBA * alto * 0.7, ARRIBA, 6, 34, 120)
				local nace = if foro.ajeno then Vfx.suelo(c0 + d.dir * 5) else pega + d.dir * 4 -- el rayo: de su punta, o de los pies de quien ataca si ella quedó atrás
				local n = 5
				for i = 1, n do -- el rayo corre toda la línea: de quien ataca al horizonte
					local p = Vfx.suelo(c0 + d.dir * (9 + (largo - 11) * ((i - 1) / (n - 1)) ^ 1.25))
					local k = if i % 2 == 0 then 1 else -1
					if i > 2 then -- de su punta hacia el horizonte: por delante de ella sólo corre la luz del piso
						Vfx.haz(E.nombre("Haz"), nace + ARRIBA * 1.5, p + ARRIBA * 1.5, if i == n then 0.85 else 0.36, { z = -1, ritmo = 0.75, brillo = 1 }, 0.16)
					end
					E.huella(p, r * 1.05, 1.9)
					if i > 2 then
						E.columna(p + costado * k * (r + 3), 12 + i * 0.8 + d.rework, 0.95)
					end
					Vfx.chispas(p, d.dir + ARRIBA * 0.7, 4, 70, 50, d.color, d.color2)
					task.wait(0.055)
				end
				if d.rework > 1 then -- Rework II: el sol de su espalda dispara también
					task.wait(0.2)
					Vfx.haz(eco().E.nombre("Haz"), detras, Vfx.suelo(pega) + (if foro.ajeno then d.dir * 30 else d.dir * 6) + ARRIBA * 1.5, 0.7, { z = -1, ritmo = 0.75, brillo = 1 }, 0.16)
					eco().E.golpe(pega + fondo * 9 + ARRIBA * 3, r * 2.1, 0.55, -1)
					sonido("explosion", pega, 1.3, 0.8)
					sacudir(0.6, pega)
				end
				sonido("golpazo", c0, 0.9, 0.8)
				return
			end
			local soles = { c0 + d.dir * 17 - costado * 13 + ARRIBA * 11 }
			if d.rework > 1 then -- Rework II: dos soles, dos rayos que se cruzan
				table.insert(soles, c0 + d.dir * 17 + costado * 13 + ARRIBA * 11)
			end
			Cine.oscurecer(c0, TARDE, 2.3, d.ajena)
			E.sello(s, 2, 10, 2, 1.4)
			for _, centro in soles do
				sol(function()
					return centro
				end, 23 + d.rework, 2.1, -1)
			end
			alas(d, 20 + d.rework * 2, 1.9) -- dispara con las alas abiertas
			Vfx.alumbra(soles[1], 60, d.color, 5, 1.8)
			sonido("ascenso", c0, 0.9)
			sonido("succion", c0, 0.9, 0.7)
			for i = 1, 3 do -- la luz se junta en el sol
				task.delay(i * 0.2, Vfx.junta, soles[(i - 1) % #soles + 1], 15 - i, 7, if i % 2 == 0 then CLARO else d.color, 0.26)
			end
			task.wait(0.62)
			-- la raya fina que avisa por dónde va a pasar
			Vfx.raya("FxCintaFilo", s + d.dir * 5 + ARRIBA, Vfx.suelo(s + d.dir * largo) + ARRIBA, 2.2, CLARO, 0.3, { entra = 0.14, brillo = 2.6 })
			task.wait(0.31)
			Cine.fogonazo(CLARO, 0.12, d, Cine.masCerca(s, s + d.dir * largo))
			sonido("explosion", c0, 1.1, 1)
			sonido("angel", c0, 0.8, 0.9)
			sacudir(0.9, c0)
			local n = 5
			for i = 1, n do -- el rayo barre de cerca a lejos; por donde pasa revientan soles y brotan hojas a un lado y al otro
				local p = Vfx.suelo(c0 + d.dir * (13 + (largo - 15) * ((i - 1) / (n - 1)) ^ 1.25))
				local k = if i % 2 == 0 then 1 else -1
				for _, centro in soles do
					Vfx.haz(E.nombre("Haz"), centro, p + ARRIBA * 1.5, if i == n then 0.85 else 0.36, { z = 1 + i * 0.2, ritmo = 0.75, brillo = 1 }, 0.16)
				end
				E.huella(p, r * 1.05, 1.9)
				E.columna(p + costado * k * (r + 3), 12 + i * 0.8 + d.rework, 0.95)
				if i <= 2 then
					E.golpe(p + ARRIBA * 3, r * 2.1, 0.55, -1)
					E.onda(p, r * 1.5, 0.45)
				end
				plumas(p + ARRIBA * 2, ARRIBA, 2, 30, 80)
				Vfx.chispas(p, d.dir + ARRIBA * 0.7, 4, 70, 50, d.color, d.color2)
				task.wait(0.055)
			end
			sonido("golpazo", c0, 0.9, 0.8)
			sacudir(0.5, c0)
		end,
	}

	-- Cuarto golpe seguido: baja el ala entera y del piso sale medio sol
	function Alba.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local r = math.clamp(d.alcance * 1.05, 10, 16)
		local costado = V(-d.dir.Z, 0, d.dir.X)
		local p = c + d.dir * r * 0.95
		local s = Vfx.suelo(p)
		alas(d, 20 + d.rework * 2, 0.6)
		E.tajo(d, 1, r * 0.9, 70, 0.46)
		Vfx.halo(s + ARRIBA * 3, r * 2.4, LUMBRE, 0.5, 1.2)
		Vfx.dibujo(E.nombre("Amanece"), Vfx.suelo(s + d.dir * 1.5), r * 2.5 + d.rework * 2, 0.95, { pie = true, z = 0.5, cabe = 1.35, brillo = 1 })
		E.huella(s, 7, 1.6)
		E.onda(s, 13, 0.45)
		if d.rework > 0 then -- despierta: brota una hoja alada a cada lado
			for i = -1, 1, 2 do
				eco().E.columna(s + costado * i * 8 + d.dir * 1.5, 10 + d.rework * 1.5, 0.85)
			end
		end
		plumas(p + ARRIBA * 2, d.dir + ARRIBA, 6 + d.rework, 40, 80)
		Vfx.chispas(p, d.dir + ARRIBA * 0.4, 10, 72, 46, d.color, d.color2)
		sonido("golpazo", p, 1.4, 0.7)
		sonido("angel", p, 1.5, 0.5)
		sacudir(0.38, p)
	end

	-- Remate: revienta un sol, cae la Hoja del Alba, abre las alas y amanece detrás de ella
	function Alba.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		E.sello(s, 3, 13, 2.4, 0.8)
		E.golpe(s + ARRIBA * 5, 17, 0.55, 1)
		Vfx.junta(s + ARRIBA * 5, 15, 8, c1, 0.3)
		sonido("ascenso", s, 1, 0.8)
		task.wait(0.28)
		local lugar, mide = s + dir, 38
		if not ya then -- si acaba de salir la de verdad, sólo el golpe
			lugar, mide = E.figura("Alada", s + dir, 38, 2.1, { z = 2.5, ritmo = 0.85, cubre = 0.57 })
		end
		task.wait(0.18)
		Cine.fogonazo(CLARO, 0.12, de, p)
		E.golpe(lugar + ARRIBA * mide * 0.26, mide * 1.05, 0.8, -4)
		E.onda(s, 20, 0.6)
		E.huella(s, 11, 2.2)
		Vfx.alumbra(s + ARRIBA * 8, 50, CLARO, 4, 1)
		E.brasas(s + ARRIBA * 2, 15, 14, 1.6, c2)
		Vfx.chispas(s + ARRIBA, ARRIBA, 16, 90, 66, c1, c2)
		sonido("golpazo", s, 0.8, 1.2)
		sonido("angel", s, 0.8, 1)
		sacudir(0.8, s)
		for i = 1, 3 do -- llueven plumas mientras las alas están abiertas
			task.wait(0.22)
			plumas(lugar + V(0, mide * 0.6, 0) - dir * 2, ARRIBA + V(azar:NextNumber(-1, 1), 0, azar:NextNumber(-1, 1)), 4, 26, 110)
		end
	end

	Alba.estampas = E
	return Alba
end
