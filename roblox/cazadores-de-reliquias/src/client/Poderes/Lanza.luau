--!strict
-- Lanza: una falange de luz. La estocada es una punta con dos alas que se abren hacia ti; del piso brotan lanzas con su banderín, en cerca y en
-- corona; del cielo caen en lluvia y, al final, la gigante.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe
local V = Vector3.new
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, alza: (p: Vector3, alto: number, t: number, centro: Vector3) -> (), cerca: (s: Vector3, radio: number, n: number, alto: number, t: number, cada: number) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ORO, VIOLETA, HONDO = rgb(255, 226, 160), tono(rgb(125, 90, 235), rgb(236, 56, 84)), tono(rgb(96, 56, 226), rgb(196, 24, 60))
	local REAL = rgb(255, 186, 52) -- la mayor de la Lluvia: oro encendido contra la noche violeta
	local TARDE = tono(rgb(196, 184, 240), rgb(176, 190, 232)) -- a qué se tiñe el día en la Lluvia

	local E = Estampas.de("Lanza", { luz = HONDO, vivo = ORO, hondo = VIOLETA, sube = 6, brillo = 1 }, otro, mezcla)

	local Lanza = {}
	Lanza.usa = { kits = { "Armas" }, dibujos = E.dibujos("Estalla", "Brota", "Tajo", "Punzada", "Alza", "Lluvia", "Aura", "Onda", "Sello", "Huella", "Bocanada", "Gigante") }

	local function alLado(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	-- Hacia dónde ve la cámara, a ras de piso, y su derecha.
	local function mirada(): (Vector3, Vector3)
		local cam = workspace.CurrentCamera
		local v = if cam then cam.CFrame.LookVector else V(0, 0, -1)
		local plano = V(v.X, 0, v.Z)
		local ve = if plano.Magnitude > 0.05 then plano.Unit else V(0, 0, -1)
		return ve, alLado(ve)
	end
	-- La estocada como la ve quien la da: queda dentro del hueco de las alas. `ladea` = grados que se recuesta.
	local function punzada(de: Vector3, dir: Vector3, lejos: number, tam: number, t: number, ladea: number)
		Vfx.dibujo(E.nombre("Punzada"), Vfx.suelo(de) + dir * lejos + ARRIBA * 0.8, tam, t, { pie = true, z = 0.5, giro = ladea, brillo = 1, ritmo = 0.8, espejo = ladea < 0, crece = { 0.8, 1, 1.03, 1.05 } })
	end
	-- Una lanza que brota del piso, recostada hacia afuera de `centro`.
	local function alza(p: Vector3, alto: number, t: number, centro: Vector3)
		local _, derecha = mirada()
		Vfx.dibujo(E.nombre("Alza"), Vfx.suelo(p) + ARRIBA * 0.2, alto, t, { pie = true, z = 0.4, brillo = 1, cabe = 0.6, espejo = (p - centro):Dot(derecha) < 0 })
	end
	-- La cerca: lanzas alrededor de `s`, del fondo hacia los lados; las que quedarían pegadas a la cámara no se ponen. `n`, impar.
	local function cerca(s: Vector3, radio: number, n: number, alto: number, t: number, cada: number)
		local ve, derecha = mirada()
		for i = 1, n do
			local k = math.floor(i / 2) * (if i % 2 == 0 then 1 else -1)
			local a = k / ((n - 1) / 2) * math.rad(104)
			local p = s + (ve * math.cos(a) + derecha * math.sin(a)) * radio
			local una = if mezcla and i % 2 == 0 then lados[true].alza else alza
			una(p, alto * azar:NextNumber(0.92, 1.06), t - (i - 1) * cada, s)
			if i % 2 == 1 then
				sonido("filo", p, 1.05 + i * 0.05, 0.45)
			end
			task.wait(cada)
		end
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, alza = alza, cerca = cerca }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Donde llega la punta: el destello y sus chispas.
	local function pica(p: Vector3, dir: Vector3, tam: number, c1: Color3, c2: Color3)
		E.golpe(p, tam, 0.42, 1)
		E.bocanadas(p, dir, 3, 22, 50, 2.2, 0.5)
		Vfx.chispas(p, dir, 7, 54, 36, c1, c2)
	end

	Lanza.ataques = {
		-- Punzada: una estocada, el barrido corto y «mil puntas»
		function(d: Vfx.Datos)
			local paso = (d.combo - 1) % 3 + 1
			task.wait(0.04)
			local c = Vfx.centroDe(d)
			local lado, mano = alLado(d.dir), Vfx.otroLado(d)
			local largo = d.alcance * (1 + d.rework * 0.05)
			local punta = c + d.dir * largo + ARRIBA
			if paso == 1 then
				punzada(c, d.dir, 5, 18 + d.rework, 0.44, mano * 6)
				task.delay(0.06, pica, punta, d.dir, 11 + d.rework, d.color, d.color2)
				sonido("filo", d.pos, 1.4 + azar:NextNumber(0, 0.15), 0.8)
			elseif paso == 2 then -- de lado a lado, con la punta
				E.tajo(d, mano, d.alcance * 0.5, 10, 0.36)
				task.wait(0.05)
				pica(c + d.dir * d.alcance * 0.6 + ARRIBA, d.dir, 8 + d.rework, d.color, d.color2)
				sonido("filo", d.pos, 1.2, 0.8)
			else -- mil puntas: a un lado, al otro, y la de en medio
				for i, k in { -1, 1, 0 } do
					local dir = (d.dir + lado * k * 0.42).Unit
					punzada(c + lado * k * 3.4, dir, if k == 0 then 5 else 6.5, (if k == 0 then 18 else 13) + d.rework, 0.4, k * 24)
					task.delay(0.06, pica, c + dir * largo + ARRIBA, dir, 6.5 + d.rework, d.color, d.color2)
					sonido("filo", d.pos, 1.2 + i * 0.12, 0.7)
					task.wait(0.06)
				end
			end
			for i = 1, d.rework do -- despierta: donde llega la punta brota una lanza por nivel
				local k = if i == 1 then mano else -mano
				task.delay(0.05 + i * 0.05, eco().alza, punta + lado * k * 4, 10 + d.rework, 0.85, punta)
			end
			sonido("soplo", d.pos, 1.7, 0.5)
		end,
		-- Barrido: la vuelta entera, y detrás del giro se levanta una cerca de lanzas
		function(d: Vfx.Datos)
			local r = d.radio
			E.aura(d, 9, 0.5)
			E.sello(Vfx.suelo(d.pos), 2, r * 0.6, 1.0, 1.8)
			Vfx.junta(Vfx.centroDe(d) + ARRIBA, 7, 6, d.color, 0.14)
			sonido("soplo", d.pos, 1.1)
			task.wait(0.1)
			local c = Vfx.centroDe(d)
			local s = Vfx.suelo(c)
			E.tajo(d, 1, r * 0.5, 6, 0.46)
			task.delay(0.07, function()
				E.tajo(d, -1, r * 0.44, -8, 0.42)
			end)
			E.onda(s, r * 1.08, 0.5)
			Vfx.halo(c, r * 2, HONDO, 0.3, 1.3)
			sonido("filo", d.pos, 0.8, 1.1)
			sacudir(0.4, s)
			E.brasas(c, r * 0.8, 10 + d.rework * 3, 1.1)
			cerca(s, r * 0.8, if d.rework > 0 then 9 else 7, 12.5 + d.rework * 0.8, 1.05, 0.03)
			if d.rework > 0 then
				task.wait(0.1)
				eco().E.onda(s, r * 1.2, 0.45)
			end
		end,
		-- Salto del cazador: brotan lanzas por donde pasa, y al caer se abre una corona entera
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local lado = alLado(d.dir)
			pica(d.pos + ARRIBA, ARRIBA, 9, d.color, d.color2)
			E.aura(d, 9, 0.5)
			sonido("soplo", d.pos, 1.25)
			sonido("filo", d.pos, 1.1, 0.6)
			local n = 4
			for i = 1, n do -- por donde pasa: a los lados, alternadas
				task.delay(0.04 + i / n * 0.15, function()
					local p = d.pos + d.dir * (d.largo * i / (n + 1))
					alza(p + lado * (if i % 2 == 0 then 1 else -1) * d.radio * azar:NextNumber(0.85, 1.05), azar:NextNumber(8, 9.5) + d.rework * 0.6, 0.72, p)
				end)
			end
			task.wait(0.2)
			local s = Vfx.suelo(fin)
			E.golpe(s + ARRIBA * 5, 17 + d.rework * 1.5, 0.6, -4)
			E.brote(s + d.dir * 4, 14 + d.rework, 1.1, 0.6)
			E.huella(s, d.radio * 1.3, 2.2)
			E.onda(s, d.radio * 1.7, 0.5)
			Vfx.halo(s + ARRIBA * 4, 26, HONDO, 0.4, 1.3)
			E.bocanadas(s + ARRIBA * 2, ARRIBA, 5, 30, 70, 2.6, 0.7)
			Vfx.chispas(s + ARRIBA, ARRIBA, 14, 74, 60, d.color, d.color2)
			sonido("golpazo", s, 1.1)
			sonido("filo", s, 0.7)
			sacudir(0.6, s)
			cerca(s, d.radio * 1.15, 7, 11 + d.rework * 0.6, 1.1, 0.025)
		end,
		-- Lluvia de lanzas: una lanza gigante por golpe. Las cuatro primeras, de luz violeta, caen alrededor del blanco, cada una de su lado, y se
		-- quedan clavadas como una corona; con el último golpe revientan y cae en medio la mayor, la despierta, de oro.
		function(d: Vfx.Datos)
			local r, s = d.radio, Vfx.suelo(d.punto)
			local foro = Vfx.foro(d, s, 40, { detras = 9 }) -- donde se clava la mayor
			local fondo = foro.dir
			local ancho = alLado(fondo)
			local primero, cada, cae = 0.5, 0.25, 0.13
			local ultimo = primero + cada * 4
			Cine.oscurecer(s, TARDE, 2.7, d.ajena)
			sonido("ascenso", s, 1.2)
			E.aura(d, 10, 0.6)
			E.sello(s, r * 0.3, r, 2.4, 0.7)
			Vfx.alumbra(s + ARRIBA * 13, 56, d.color, 4, 2.1)
			-- de cerca a lejos y alternando de lado: las de atrás no quedan tapadas por las de adelante
			local corona = { { -0.95, -0.25 }, { 0.95, -0.2 }, { -0.6, 0.5 }, { 0.6, 0.55 } }
			local clavadas: { Vector3 } = {}
			task.wait(primero - cae)
			for n = 1, 4 do
				local de = ancho * corona[n][1] * r + fondo * corona[n][2] * r
				local p, fuera = Vfx.suelo(s + de), de.Unit
				clavadas[n] = p
				local x = E.toca(n) -- con el Rework I, dos de cada color
				Vfx.clava("Lanza", p, 3 + d.rework * 0.12, fuera, {
					grueso = 2.2, hondo = 0.03, ladeo = 0.32, queda = ultimo - (primero + (n - 1) * cada) + 0.05, alto = 46,
					color = if x == E then d.color2 else x.hondo, velo = if x == E then HONDO else x.luz, claro = 0.45,
					alLlegar = function()
						x.golpe(p + ARRIBA * 6, 24 + d.rework * 2, 0.5, 3)
						Vfx.chispas(p + ARRIBA, ARRIBA, 8, 60, 60, d.color, d.color2)
						x.huella(p, r * 0.4, 1.6)
						x.onda(s, r * (0.6 + n * 0.1), 0.4)
						sonido("golpazo", p, 1.15 - n * 0.06, 0.7)
						sacudir(0.3 + n * 0.06, p)
					end,
				})
				sonido("filo", s, 0.9 + n * 0.1, 0.9)
				task.wait(cada)
			end
			-- la mayor, recostada hacia un lado: que se le vea la hoja y no sólo el asta
			Vfx.clava("Lanza", foro.pie, (4 + d.rework * 0.12) * foro.k, (ancho * 0.9 - fondo * 0.45).Unit, {
				grueso = 2.8, hondo = 0.03, ladeo = 0.22, queda = 1.1, alto = 64, color = d.color2, velo = REAL, claro = 0.6,
			})
			task.wait(cae)
			Cine.fogonazo(TARDE, 0.14, d, s)
			for n, p in clavadas do -- las cuatro revientan en luz
				Vfx.halo(p + ARRIBA * 8, 16, if n % 2 == 0 then d.color else ORO, 0.35, 1.3)
				Vfx.chispas(p + ARRIBA * 6, ARRIBA, 8, 70, 60, d.color, d.color2)
				E.brasas(p + ARRIBA * 4, 5, 5, 1.2)
			end
			E.estalla(if foro.ajeno then s + fondo * 4 else s + d.dir * 13 - ancho * 5 + ARRIBA * 3, r * 1.35, d.color, d.color2, 1.1) -- detrás de ella y del lado al que no se recuesta
			E.muralla(foro.pie + fondo * (if foro.ajeno then 5 else 14), fondo, r * 1.6, 22, 6 + d.rework, 1.5)
			E.huella(s, r, 2.6)
			E.onda(s, r * 1.5, 0.6)
			Vfx.piso("FxAro", s, 3, r * 1.4, 0.5, d.color, { brillo = 1.8, alto = 0.56 })
			sonido("golpazo", s, 0.8, 1.2)
			sonido("filo", s, 0.7, 1)
			sacudir(0.9, s)
			if d.rework >= 2 then -- Rework II: del piso brota la falange alrededor
				task.wait(0.2)
				eco().cerca(s, r * 0.9, 7, 12, 1.1, 0.025)
				eco().E.onda(s, r * 1.6, 0.5)
			end
		end,
	}

	-- Cuarto golpe seguido: la estocada grande, y donde llega se levanta la falange, más alta en medio que a los lados
	function Lanza.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local lado = alLado(d.dir)
		local s = Vfx.suelo(c + d.dir * math.max(d.alcance, 12))
		punzada(c, d.dir, 5, 17, 0.45, 0)
		sonido("soplo", d.pos, 1.3, 0.7)
		task.wait(0.1)
		E.golpe(s + ARRIBA * 6, 19 + d.rework * 1.5, 0.6, -4)
		E.brote(s, 15 + d.rework, 1.15, 0.6)
		E.onda(s, 13, 0.45)
		E.huella(s, 7.5, 1.8)
		Vfx.halo(s + ARRIBA * 4, 24, HONDO, 0.3, 1.3)
		E.bocanadas(s + ARRIBA, d.dir, 5, 30, 60, 2.6, 0.6)
		Vfx.chispas(s + ARRIBA, ARRIBA, 12, 80, 50, d.color, d.color2)
		sonido("golpazo", s, 1.4, 0.8)
		sonido("filo", s, 0.9)
		sacudir(0.45, s)
		for i = 1, 2 + math.min(d.rework, 1) do
			task.wait(0.045)
			for _, k in { -1, 1 } do
				alza(s + lado * k * (2.5 + i * 4.8) - d.dir * i * 1.2, 14 - i * 1.9, 1.05 - i * 0.05, s)
			end
		end
	end

	-- Remate: la cerca se cierra alrededor y, en medio, brota la gigante con la punta al cielo
	function Lanza.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		E.sello(s, 2, 12, 2, -1)
		sonido("ascenso", s, 1.1, 0.6)
		task.spawn(cerca, s, 10.5, 7, 12, 1.9, 0.03)
		task.wait(0.24)
		local dura = 1.6
		local lugar, mide = Vfx.encuadra(s, 32) -- que se le vea la punta
		if not ya then -- si la lluvia acaba de caer, sólo el golpe; si no, sale una lanza de verdad, gruesa
			local _, derecha = mirada()
			local va, brota = (ARRIBA - derecha * 0.2).Unit, 0.13 -- recostada hacia el lado contrario del arma de quien ataca: no se enciman
			local largo = mide / 0.62 -- lo demás queda bajo tierra
			local si = Espiritu.arma("Lanza", largo, false, {
				vale = if de then de.vale else nil, dura = dura, color = HONDO, claro = REAL, grueso = 2.7,
				arde = function(t: number): number
					return if t < brota then 1 else math.max(0, 0.8 - (t - brota) / 0.3)
				end,
				donde = function(t: number): CFrame
					local f = math.min(1, t / brota)
					local pasa = if t > brota then 1.8 * math.sin(math.min(1, (t - brota) / 0.3) * math.pi) else 0 -- se pasa tantito y regresa
					return CFrame.lookAlong(lugar - derecha * 1.5 + va * (mide - largo * 0.66 - (mide + 5) * (1 - f) + pasa), va, derecha) -- de plano a la cámara
				end,
			})
			if not si then
				lugar, mide = E.figura("Gigante", s, 32, dura, { z = 2 })
			end
		end
		task.wait(if ya then dura * 0.18 else 0.13)
		E.golpe(lugar + ARRIBA * mide * 0.2, mide * 0.85, 0.8, -3)
		E.huella(s, 11, 2.5)
		E.onda(s, 16, 0.6)
		Vfx.piso("FxAro", s, 3, 17, 0.5, c2, { brillo = 1.8, alto = 0.56 })
		Vfx.chispas(s + ARRIBA, ARRIBA, 18, 92, 70, c1, c2)
		E.brasas(s + ARRIBA * 3, 11, 16, 1.5)
		sonido("golpazo", s, 0.75, 1.3)
		sacudir(0.8, s)
		local ancho = alLado(dir)
		for _, x in { -15, 15 } do
			task.wait(0.05)
			E.brote(s + ancho * x, 12, 1.0, 0.3)
		end
	end

	Lanza.estampas = E
	return Lanza
end
