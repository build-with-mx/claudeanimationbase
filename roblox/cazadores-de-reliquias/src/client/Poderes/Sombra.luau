--!strict
-- Sombra: el orbe negro de aro violeta, el vacío que se traga la luz y revienta en espinas de obsidiana, el paso por la propia sombra
-- y el eclipse: sale el sol negro, abre el ojo y el piso se llena de espinas.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, espinas: (p: Vector3, alto: number, t: number) -> (), corona: (s: Vector3, radio: number, n: number, alto: number, t: number, giro: number) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local LILA, VIOLETA, HONDO = tono(rgb(215, 156, 255), rgb(255, 226, 140)), tono(rgb(163, 75, 255), rgb(255, 140, 34)), tono(rgb(62, 11, 152), rgb(150, 46, 8))
	local PENUMBRA = tono(rgb(190, 150, 255), rgb(255, 196, 120))
	local OCRE = tono(rgb(206, 176, 136), rgb(158, 156, 206)) -- la noche del eclipse grande: contra una morada la sombra se pierde

	local E = Estampas.de("Sombra", { luz = VIOLETA, vivo = LILA, hondo = HONDO, sube = 5 }, otro, mezcla)

	-- Un punto a esa distancia de `s`, girado `a` radianes desde `dir`.
	local function alrededor(s: Vector3, dir: Vector3, a: number, lejos: number): Vector3
		local lado = V(-dir.Z, 0, dir.X)
		return Vfx.suelo(s + (dir * math.cos(a) + lado * math.sin(a)) * lejos)
	end
	-- Tentáculo esculpido que sale del piso y se hunde.
	local function tentaculo(p: Vector3, giro: number, k: number, queda: number, color: Color3, alto: boolean?)
		Vfx.brota(if alto then "TentaculoB" else "TentaculoA", CFrame.new(Vfx.suelo(p)) * A(0, giro, 0), k, { entra = 0.15, queda = queda, calor = 0.3, ardor = color, color = LILA, sale = "hunde", desde = V(0.5, 0.04, 0.5) })
	end
	-- Espinas chicas por donde pasa quien corre: la cámara va detrás, así que nunca crecen frente a ella.
	local function espinas(p: Vector3, alto: number, t: number)
		Vfx.dibujo(E.nombre("Brota"), Vfx.suelo(p) + ARRIBA * 0.4, alto, t, { pie = true, cabe = 0.28, espejo = azar:NextNumber() < 0.5 })
	end
	-- Corona de espinas alrededor de `s`: brotan una tras otra.
	local function corona(s: Vector3, radio: number, n: number, alto: number, t: number, giro: number)
		for i = 1, n do
			local a = giro + i / n * math.pi * 2
			E.toca(i).columna(s + V(math.cos(a), 0, math.sin(a)) * radio, alto + (i % 2) * alto * 0.25, t)
			task.wait(0.015)
		end
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, espinas = espinas, corona = corona }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- El sol negro: sube desde el piso, y al golpe abre el ojo. Devuelve dónde quedó.
	local function eclipse(pie: Vector3, alto: number, tam: number, sube: number, mira: number): Vector3
		local desde = os.clock()
		local function cielo(): Vector3
			local f = math.min(1, (os.clock() - desde) / sube)
			return pie + ARRIBA * alto * (-0.45 + 1.45 * (1 - (1 - f) ^ 2.4))
		end
		Vfx.halo(pie + ARRIBA * alto, tam * 1.3, VIOLETA, sube, 0.9)
		local quita = Vfx.dibujo(E.nombre("Sol"), cielo(), tam, sube + 0.1, { veces = 16, z = 0, crece = { 0.35, 0.85, 1, 1 }, sigue = cielo })
		task.wait(sube)
		quita()
		local fin = pie + ARRIBA * alto
		Vfx.dibujo(E.nombre("Ojo"), fin, tam, mira, { ritmo = 1, z = 0 })
		Vfx.halo(fin, tam * 1.5, LILA, 0.3, 1.4)
		return fin
	end


	local Sombra = { duerme = "JefeGuerra" }
	Sombra.usa = { kits = { "PoderSombra" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Sol", "Ojo", "Manos") }
	table.insert(Sombra.usa.dibujos :: { string }, "FxCintaSombra")
	Sombra.ataques = {
		-- Esfera umbría: un zarpazo corto y el orbe sale de la mano
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 8, VIOLETA, 0.22, 1.2)
			E.bocanadas(p + d.dir * 2, d.dir, 3 + d.rework, 24, 34, 2.4, 0.5)
			Vfx.chispas(p, d.dir, 5 + d.rework * 2, 44, 30, LILA, d.color2)
			sonido("soplo", d.pos, 0.8, 0.5)
			sonido("magia", d.pos, 0.7, 0.3)
		end,
		-- Orbe del vacío: las llamas negras lo envuelven, la luz se le junta en la mano y el orbe sale de un reventón de espinas
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3 + ARRIBA * 0.5
			E.aura(d, 10, 0.75)
			E.sello(Vfx.suelo(d.pos), 1.5, 8, 0.95, -1.2)
			Vfx.junta(p, 9, 8, LILA, 0.2)
			Vfx.halo(p, 9, VIOLETA, 0.24, 1.3)
			sonido("succion", d.pos, 1, 0.6)
			task.wait(0.2)
			p = Vfx.centroDe(d) + d.dir * 3.4 + ARRIBA * 0.5
			E.golpe(p, 14 + d.rework * 1.5, 0.55)
			-- al soltarlo, del piso brota la flor de sombra a sus pies
			Vfx.brota("FlorSombraB", CFrame.new(Vfx.suelo(d.pos)) * A(0, azar:NextNumber(0, 6), 0), 0.55 + d.rework * 0.06, { entra = 0.1, queda = 0.5, calor = 0, sale = "hunde", color = d.color })
			Vfx.aro(p, d.dir, 5, LILA, 0.32)
			Vfx.aro(p + d.dir * 3, d.dir, 3.4, d.color, 0.28)
			E.bocanadas(p, d.dir, 5, 32, 40, 3.8, 0.6)
			E.bocanadas(p - d.dir * 1.5, -d.dir + ARRIBA * 0.4, 3, 18, 40, 3, 0.6)
			E.huella(Vfx.suelo(p), 5, 1.4)
			Vfx.chispas(p, d.dir, 10 + d.rework * 3, 60, 34, LILA, d.color2)
			Vfx.alumbra(p, 24, VIOLETA, 3.5, 0.4)
			sonido("soplo", d.pos, 0.6, 0.9)
			sonido("latido", d.pos, 0.8, 0.8)
			sacudir(0.28, d.pos)
		end,
		-- Paso sombrío: se hunde en su sombra, el charco corre por el piso entre espinas y sale del otro lado
		function(d: Vfx.Datos)
			local s, fin = Vfx.suelo(d.pos), Vfx.suelo(d.pos + d.dir * d.largo)
			local lado = V(-d.dir.Z, 0, d.dir.X)
			local r = d.radio
			-- la salida
			E.golpe(d.pos - d.dir * 1.5, 10, 0.5, -1)
			E.huella(s, 4.5, 1.5)
			E.bocanadas(d.pos, -d.dir + ARRIBA * 0.5, 4, 20, 50, 3, 0.6)
			Vfx.piso("FxAro", s, 5, 1, 0.3, d.color, { brillo = 2, alfa = { 0.5, 0, 0.6 }, alto = 0.56 })
			sonido("soplo", d.pos, 0.7)
			sonido("succion", d.pos, 1.3, 0.5)
			-- la sombra corre por el piso y araña a los lados
			local bajo = ARRIBA * 0.7
			Vfx.raya("FxCintaSombra", s + bajo, fin + bajo, r * 1.3, d.color, 0.5, { entra = 0.16, veces = 2, corre = -2.5, brillo = 1.6, suma = 0.3, w0 = 0.4, color2 = HONDO })
			local n = 4 + math.min(1, d.rework)
			for i = 1, n do
				task.delay(i * 0.16 / n, function()
					local p = Vfx.suelo(s + d.dir * (d.largo * (i - 0.3) / n))
					local k = if i % 2 == 0 then 1 else -1
					E.huella(p, r * 0.62, 1.3)
					espinas(p + lado * k * r * 0.95, 6 + d.rework + (i % 2) * 1.5, 0.5)
					if d.rework > 0 then
						eco().espinas(p - lado * k * r * 1.05, 5 + d.rework, 0.45)
					end
				end)
			end
			task.wait(0.2)
			-- la llegada
			E.huella(fin, r * 0.95, 2)
			E.onda(fin, r * 1.4, 0.55)
			Vfx.piso("FxAro", fin, 1.5, r * 1.3, 0.4, LILA, { brillo = 2, alto = 0.56 })
			E.golpe(fin + d.dir * r * 0.9 + ARRIBA * 4, 13 + d.rework * 1.5, 0.6)
			Vfx.halo(fin + ARRIBA * 3, r * 3, VIOLETA, 0.35, 1.2)
			for i = -1, 1 do
				E.toca(i + 1).columna(alrededor(fin, d.dir, i * 1.25, r * 0.8), (if i == 0 then 13 else 10) + d.rework * 1.5, 0.8)
			end
			if d.rework >= 2 then
				for _, k in { -1, 1 } do
					tentaculo(alrededor(fin, d.dir, k * 2.3, r * 0.9), azar:NextNumber(0, 6), 0.6, 0.6, d.color, true)
				end
			end
			E.quedan(fin, r, if d.rework >= 2 then 2 else 3, 1.3)
			E.brasas(fin + ARRIBA, r, 10, 1.2, d.color2)
			Vfx.chispas(fin + ARRIBA * 2, ARRIBA, 8, 50, 80, LILA, d.color2)
			sonido("golpazo", fin, 0.9, 0.7)
			sonido("magia", fin, 0.6, 0.5)
			sacudir(0.35, fin)
		end,
		-- Eclipse: se apaga el día, el sol negro sale enfrente, abre el ojo y todo el círculo revienta en espinas
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.pos), d.radio
			Cine.oscurecer(s, OCRE, 2.6, d.ajena)
			E.aura(d, 11, 0.9)
			E.sello(s, 2, r * 0.95, 2.3, -1.6)
			Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.78, LILA, { brillo = 1.5, alto = 0.56, alfa = { 0.8, 0.3, 0.1, 0.6 } })
			sonido("succion", s, 0.6, 1)
			sonido("latido", s, 0.7, 1)
			-- el Señor de la Guerra se planta enfrente, bajo el sol negro, y barre el círculo con el mandoble
			local alto = 29 + d.rework * 1.5
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * 22), alto, { ancho = 11 })
			local planta, fondo = foro.pie, foro.dir
			alto *= foro.k
			local pie = if foro.ajeno then planta else Vfx.suelo(s + d.dir * r * 0.82)
			Vfx.junta(pie + ARRIBA * 8, r * 0.9, 8, LILA, 0.7)
			Vfx.alumbra(s + ARRIBA * 12, 56, PENUMBRA, 4, 2.3)
			local llega = 0.35
			E.pasillo(d.pos + d.dir * 3, s + d.dir * 19, 0.4, 13, 2)
			local guerra = Espiritu.llama("JefeGuerra", {
				vale = d.vale, alto = alto, dura = 2.3, color = HONDO, claro = if d.rework == 1 then eco().E.vivo else VIOLETA, fase = if d.rework >= 2 then 2 else 1,
				gestos = { { 0, "alerta", llega }, { 0.35, "circulo", 0.45 }, { 1.25, "pisoton", 0.4 } },
				arde = function(t: number): number
					return if t < llega then 0.85 else math.max(0.12, 1 - (t - llega) / 0.3)
				end,
				donde = function(t: number): CFrame
					local f = math.clamp(t / llega, 0, 1)
					return CFrame.lookAlong(planta - ARRIBA * alto * 0.7 * (1 - f) ^ 3, -fondo)
				end,
			})
			local cielo = if guerra then eclipse(planta + fondo * 10, 25 * foro.k, r * 1.9 * foro.k, 0.8, 1.75) else eclipse(pie, 8.5, r * 1.3, 0.8, 1.75)
			-- el golpe
			s = Vfx.suelo(Vfx.centroDe(d))
			local giro = azar:NextNumber(0, 6)
			E.huella(s, r * 0.9, 2.6)
			E.onda(s, r * 1.2, 0.6)
			Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.42, LILA, { brillo = 1.9, alto = 0.56 })
			Vfx.halo(s + ARRIBA * 3, r * 2.2, VIOLETA, 0.4, 1.2)
			for _, a in { 0.7, -0.7, 2, -2 } do -- revienta a los lados, nunca entre la cámara y quien lo lanza
				E.golpe(alrededor(s, d.dir, a, r * 0.55) + ARRIBA * 4, 11 + d.rework, 0.6, -1)
			end
			for i = 1, 3 + d.rework do
				local a = giro + i / (3 + d.rework) * math.pi * 2
				task.delay(i * 0.03, tentaculo, s + V(math.cos(a), 0, math.sin(a)) * r * 0.62, a, 0.72, 0.9, d.color, i % 2 == 0)
			end
			E.brasas(s + ARRIBA, r * 1.5, 18, 1.5, d.color2)
			Vfx.chispas(s + ARRIBA, ARRIBA, 12, 70, 80, LILA, d.color2)
			sonido("explosion", s, 0.6, 1.5)
			sonido("golpazo", s, 0.7, 0.9)
			sacudir(1.1, s)
			corona(s, r * 0.86, 9, 12 + d.rework * 1.5, 0.85, giro)
			if guerra then
				Cine.fogonazo(OCRE, 0.2, d, s)
				E.muralla(planta, fondo, r * 1.2, 26 * foro.k, 4 + d.rework, 1.3)
			end
			E.quedan(s, r, if d.rework > 0 then 3 else 5, 1.7) -- despierto trae más espinas: menos lumbre suelta y pesa lo mismo
			if d.rework >= 2 then -- segunda corona por dentro, y las manos bajo el sol
				task.wait(0.3)
				eco().E.onda(s, r * 1.1, 0.55)
				if not guerra then
					Vfx.dibujo(eco().E.nombre("Manos"), Vfx.suelo(pie) + ARRIBA * 0.4, r * 1.1, 1.3, { pie = true, z = -2 })
				end
				eco().corona(s, r * 0.5, 5, 15, 0.75, -giro)
				sonido("golpazo", s, 0.9, 0.7)
			end
			task.wait(0.85)
			E.brasas(cielo, 8, 12, 1.2, d.color2)
		end,
	}

	-- Garra umbría: el zarpazo negro barre de un lado, luego del otro, y revienta donde pega
	function Sombra.cerca(d: Vfx.Datos)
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
		E.bocanadas(c + (d.dir + costado * lado * 0.5) * r * 0.9, d.dir + ARRIBA * 0.5, 2 + math.min(d.rework, 1), 12, 30, 2.8, 0.5)
		Vfx.halo(c + d.dir * r * 0.9, 12, VIOLETA, 0.24, 1)
		Vfx.chispas(c + d.dir * 6, d.dir - costado * lado * 0.7, 6 + d.rework * 2, 46, 30, LILA, d.color2)
		sonido("tajo", d.pos, 0.8 + azar:NextNumber(0, 0.12))
		sonido("raspar", d.pos, 1.3, 0.4)
	end

	-- Cuarto golpe seguido: un manojo de espinas revienta el piso enfrente
	function Sombra.cierre(d: Vfx.Datos)
		local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
		E.golpe(p + ARRIBA * 4.5, 14 + d.rework * 1.5, 0.7, 1)
		E.huella(p, 7, 1.6)
		E.onda(p, 13, 0.5)
		E.bocanadas(p + ARRIBA * 2, ARRIBA, 4, 26, 60, 3.6, 0.7)
		sonido("golpazo", p, 1, 0.8)
		sacudir(0.4, p)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 16 else 11) + d.rework * 1.5, 0.75)
			task.wait(0.05)
		end
	end

	function Sombra.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		do -- lo esculpido que deja el golpe: una flor de sombra, o un tentáculo si fue chico
			local piso = Vfx.suelo(pos)
			if grande then
				Vfx.brota("FlorSombraA", CFrame.new(piso) * A(0, azar:NextNumber(0, 6), 0), radio / 11, { entra = 0.12, queda = 0.8, calor = 0, sale = "hunde", color = c1 })
			elseif E.fuerte() > 1 and pos.Y - piso.Y < 7 then
				Vfx.brota(if azar:NextNumber() < 0.5 then "TentaculoA" else "TentaculoB", CFrame.new(piso) * A(0, azar:NextNumber(0, 6), 0), 0.45 + radio * 0.05, { entra = 0.1, queda = 0.5, calor = 0, sale = "hunde", color = c1 })
			end
		end
		if grande then -- el vacío jala hacia dentro y revienta en una flor de espinas
			local s = Vfx.suelo(pos)
			Vfx.piso("FxOndas", s, radio * 1.4, radio * 0.2, 0.3, LILA, { brillo = 1.7, alto = 0.56, alfa = { 0.6, 0, 0.5 } })
			Vfx.junta(s + ARRIBA * 3, radio * 1.3, 8, LILA, 0.22)
			E.estalla(s, radio * 1.25, c1, c2)
			E.quedan(s, radio, 3, 1.4)
			sonido("succion", pos, 0.8, 0.9)
			sonido("explosion", pos, 0.7, 1.2)
			sacudir(0.6, pos)
			corona(s, radio * 0.7, 5, 11, 0.8, azar:NextNumber(0, 6))
			return
		end
		local m = E.fuerte()
		Vfx.halo(pos, (12 + radio) * m, VIOLETA, 0.3, 1.2)
		E.golpe(pos, (19 + radio) * m, 0.5, 1)
		E.bocanadas(pos, ARRIBA, 3, 24, 90, 2.6, 0.55)
		Vfx.chispas(pos, ARRIBA, 8, 50, 90, LILA, c2)
		if pos.Y - Vfx.suelo(pos).Y < 7 then
			E.onda(Vfx.suelo(pos), (7 + radio) * m, 0.42)
			E.huella(Vfx.suelo(pos), (3 + radio * 0.6) * m, 1.1)
		end
		sonido("soplo", pos, 0.7, 0.6)
		sonido("golpe", pos, 0.8, 0.5)
	end

	function Sombra.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3, combo: number?)
		local k = 0.62 + tam * 0.135 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, combo or 1)
		E.sale(combo)
		local quita = E.vuela(g, 14.5 * k, 28 + tam * 2)
		Vfx.cola(g, "FxCintaSombra", 5 * k, c1, HONDO, 0.34, false, 0.3)
		if rework > 0 then
			Vfx.cola(g, "FxCintaSombra", 7 * k, LILA, c1, 0.2, true)
		end
		Vfx.prende(g, CFrame.new(), "FxCuadritos", { cada = 16 + rework * 8, color = HONDO, color2 = LILA, tam = { 0.9, 0.7, 0 }, vida = { 0.35, 0.7 }, vel = { 2, 8 }, abre = 180, sube = 4, brillo = 2.1, suma = 0.6 })
		local orbe = Vfx.cuerpo("OrbeNegro", c1) -- el orbe de verdad va dentro de la llama negra
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				Vfx.llevar(orbe, lleva(aqui, avance) * A(giro * 0.7, giro, 0), Vector3.one * k * 1.45)
			end,
			acaba = function()
				quita()
				suelta()
				Vfx.quita(orbe)
			end,
		}
	end

	-- Remate: dos manos de sombra salen del piso, se cierran sobre el vencido, y encima se abre el ojo
	function Sombra.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		E.sello(s, 2, 14, 2.3, -1.2)
		E.onda(s, 15, 0.5)
		E.bocanadas(s + ARRIBA * 2, ARRIBA, 5, 24, 80, 3.6, 0.8)
		sonido("succion", p, 0.7, 1)
		sonido("raspar", p, 0.7, 0.7)
		if not ya then
			Vfx.dibujo(E.nombre("Manos"), s + ARRIBA * 0.4, 40, 1.5, { pie = true, z = 2, ritmo = 1 })
		end
		task.wait(0.72) -- se cierran
		Vfx.halo(s + ARRIBA * 6, 40, VIOLETA, 0.6, 1.3)
		E.golpe(s + ARRIBA * 7, 22, 0.9, -3) -- por detrás del vencido: no tapa a quien remata
		E.huella(s, 9.5, 2.6)
		E.onda(s, 15, 0.6)
		E.bocanadas(s + ARRIBA * 4, ARRIBA, 6, 40, 82, 5, 0.9)
		E.brasas(s + ARRIBA * 2, 14, 16, 1.5, c2)
		sonido("golpazo", p, 0.8, 0.9)
		sonido("explosion", p, 0.6, 1.4)
		sacudir(0.7, p)
		task.spawn(corona, s, 9.5, 6, 13, 0.85, azar:NextNumber(0, 6))
		task.wait(0.2)
		if ya then -- el sol negro y su dueño acaban de salir: cierra la flor de espinas, de bulto
			Vfx.brota("FlorSombraA", CFrame.new(s) * A(0, azar:NextNumber(0, 6), 0), 1.05, { entra = 0.15, queda = 1.1, calor = 0, sale = "hunde", color = c1 })
			E.quedan(s, 11, 5, 1.6)
			return
		end
		local cielo = eclipse(s + dir * 9, 9.5, 30, 0.3, 1.5)
		E.quedan(s, 11, 5, 1.6)
		task.wait(1.3)
		E.brasas(cielo, 9, 16, 1.4, c2)
		E.golpe(cielo, 20, 0.7)
	end

	Sombra.estampas = E
	return Sombra
end
