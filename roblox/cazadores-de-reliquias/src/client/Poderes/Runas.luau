--!strict
-- Runas: todo cuadrado. La piedra tallada que vuela entre marcos de luz, los monolitos que se encienden, el haz dorado,
-- los puños de piedra que caen y el coloso que revienta el piso con el núcleo encendido.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V = Vector3.new
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)

type Lado = { E: Estampas.Juego, haz: (de: Vector3, a: Vector3, t: number) -> () }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ORO, BRASA, CLARO = tono(rgb(226, 124, 22), rgb(20, 176, 164)), tono(rgb(204, 84, 16), rgb(12, 122, 126)), tono(rgb(255, 232, 132), rgb(176, 255, 238))
	local TIERRA = rgb(196, 170, 128)
	local TARDE = tono(rgb(255, 214, 140), rgb(188, 236, 226))
	local NOCHE = tono(rgb(168, 150, 216), rgb(206, 170, 150)) -- fría: la piedra dorada resalta
	local ROCAS = { "Roca1", "Roca2", "Roca3" }
	local BRILLO = 1.12

	local E = Estampas.de("Runas", { luz = ORO, vivo = CLARO, hondo = BRASA, sube = 3, brillo = BRILLO, revienta = "Guardian" }, otro, mezcla)

	-- Hacia la derecha de quien mira la pantalla.
	local function derecha(dir: Vector3): Vector3
		local cam = workspace.CurrentCamera
		return if cam then cam.CFrame.RightVector else V(-dir.Z, 0, dir.X)
	end
	-- Piedras sueltas que saltan y polvo.
	local function pedrada(s: Vector3, radio: number, n: number)
		Vfx.vuelan(ROCAS, Vfx.suelo(s) + ARRIBA, n, radio, 0.3 + radio * 0.05, 0.7, { tinte = TIERRA })
		Vfx.polvo(s, 3 + n // 2, radio * 0.6, TIERRA)
	end
	-- Marcos de luz que se abren y se achican: el destello chico de las runas.
	local function marcos(p: Vector3, n: number, tam: number, t: number)
		Vfx.motas(E.nombre("Estela"), CFrame.new(p), { n = n, color = BLANCO, tam = { tam * 0.5, tam, tam * 1.1 }, vida = { t * 0.7, t }, vel = { 0, 3 }, abre = 180, giro = { 0 }, alfa = { 0 }, brillo = BRILLO, suma = 0, z = 1 })
	end
	-- Monolitos que brotan en arco alrededor de `s`, de `a0` a `a1` (radianes), uno tras otro.
	local function monolitos(s: Vector3, radio: number, n: number, alto: number, t: number, a0: number, a1: number, cada: number, libre: boolean?)
		for i = 1, n do
			local a = a0 + (a1 - a0) * (if n > 1 then (i - 1) / (n - 1) else 0.5)
			local p = s + V(math.cos(a), 0, math.sin(a)) * radio
			if not (libre and Vfx.estorba(p)) then -- `libre`: ninguno entre la cámara y quien ataca
				task.delay((i - 1) * cada, E.toca(i).columna, p, alto * (if i % 2 == 0 then 1.15 else 0.9), t)
			end
		end
	end
	-- El haz dorado de `de` a `a`: revienta donde llega.
	local function haz(de: Vector3, a: Vector3, t: number)
		Vfx.haz(E.nombre("Haz"), de, a, t, { z = 2, ritmo = 0.75, brillo = BRILLO }, 0.125)
	end
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E, haz = haz }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- El puño del coloso cae de `desde` a `fin` con los nudillos por delante.
	local function puno(desde: Vector3, fin: Vector3, tam: number, t: number, alLlegar: () -> ())
		local baja = (fin - desde).Unit
		local aqui = desde
		Vfx.dibujo(E.nombre("Puno"), desde, tam, t + 0.14, { cae = baja, veces = 16, z = 1.5, brillo = BRILLO, crece = { 0.6, 1, 1, 1, 1, 1, 1, 0.9 }, sigue = function()
			return aqui - baja * tam * 0.4 -- los nudillos van en la punta del dibujo
		end })
		durante(t, function(f)
			aqui = desde:Lerp(fin, f * (0.4 + 0.6 * f))
		end)
		task.delay(t, alLlegar)
	end
	-- Lo que deja un puño contra el piso.
	local function impacto(s: Vector3, r: number, fuerza: number)
		s = Vfx.suelo(s)
		E.golpe(s + ARRIBA * r * 0.5, r * 2.3, 0.6, 1)
		E.onda(s, r * 1.4, 0.5)
		E.huella(s, r * 0.9, 1.8)
		pedrada(s, r * 0.8, math.floor(r * 0.5))
		E.brasas(s + ARRIBA, r, 8, 1, CLARO)
		sonido("rocas", s, 0.9, 1)
		sonido("golpazo", s, 0.8 + azar:NextNumber(0, 0.2), fuerza)
		sacudir(fuerza, s)
	end


	local Runas = { duerme = "JefePiedra" }
	Runas.usa = { kits = { "PoderColoso" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Haz", "Puno", "Coloso") }
	Runas.ataques = {
		-- Fragmento rúnico: un barrido de bloques, cada golpe del combo de otro lado, y de ahí sale girando la piedra tallada
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 6 + ARRIBA * 2.5
			E.gesto(d, 6.4, 0.34)
			marcos(p + d.dir * 3, 1 + d.rework, 4, 0.35)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 22, 30, 2.2, 0.45)
			Vfx.chispas(p, d.dir, 4 + d.rework * 2, 44, 30, d.color2, d.color)
			sonido("rocas", d.pos, 1.7, 0.5)
			sonido("magia", d.pos, 1.5, 0.3)
		end,
		-- Círculo rúnico: el sello se enciende, los monolitos brotan en rueda y del cielo baja el haz dorado que levanta todo
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			E.aura(d, 10, 0.5)
			E.sello(s, 2, r * 1.1, 1.8, 0.5)
			marcos(s + ARRIBA * 2, 4, r * 0.5, 0.45)
			sonido("magia", s, 0.9, 0.7)
			sonido("retumbo", s, 1.2, 0.6)
			task.wait(0.46)
			local n = 5 + math.min(1, d.rework)
			local giro = azar:NextNumber(0, 6)
			monolitos(s, r * 1.05, n, 15 + d.rework, 1.15, giro, giro + math.pi * 2 * (n - 1) / n, 0.012, true)
			E.muralla(s + d.dir * 4, d.dir, r * 2, 26 + d.rework * 2, 6, 1.1) -- al fondo: el círculo ocupa la pantalla, no sólo su columna
			E.golpe(s + d.dir * 8 + ARRIBA * 9, r * 2.6, 0.6, -3)
			local eje = if d.ajena then s else s + d.dir * 6 -- a espaldas de quien ataca: encima, medio segundo no se veía a sí mismo
			haz(eje + ARRIBA * (24 + d.rework * 2), eje + ARRIBA * 0.5, 0.75)
			E.onda(s, r * 1.3, 0.55)
			E.huella(s, r * 0.9, 2)
			pedrada(s, r * 0.9, 6)
			E.bocanadas(s + ARRIBA * 2, ARRIBA, 6, 40, 40, 3.2, 0.8) -- los bloques que salen para arriba
			E.brasas(s + ARRIBA * 2, r * 1.3, 14, 1.3, d.color2)
			Vfx.alumbra(s + ARRIBA * 8, 40, CLARO, 4, 0.6)
			sonido("golpazo", s, 0.9, 0.8)
			sonido("ascenso", s, 1.2, 0.6)
			sacudir(0.6, s)
			if d.rework >= 2 then -- el marco se abre otra vez
				task.wait(0.3)
				eco().E.onda(s, r * 1.5, 0.5)
				eco().E.golpe(s + ARRIBA * 5, r * 1.8, 0.7, 2)
			end
			task.wait(0.4)
			E.quedan(s, r * 0.8, 3 + d.rework, 1)
		end,
		-- Salto del coloso: cae como una roca y, delante de él, el puño de piedra aplasta y el piso revienta en bloques
		function(d: Vfx.Datos)
			local fin = Vfx.suelo(d.pos + d.dir * d.largo)
			local r = d.radio
			local lado = derecha(d.dir) * (if azar:NextNumber() < 0.5 then 1 else -1)
			E.onda(Vfx.suelo(d.pos), 7, 0.4)
			E.bocanadas(d.pos, ARRIBA, 3, 20, 70, 2.6, 0.5)
			sonido("soplo", d.pos, 0.9)
			local donde = Vfx.suelo(fin + d.dir * (r * 0.6 + 7))
			local k = 1 + d.rework * 0.08
			puno(donde + ARRIBA * 20 + lado * 13 + d.dir * 6, donde + ARRIBA * 0.5, 19 * k, 0.2, function() -- va bajando mientras salta: se ve venir
				impacto(donde, r * 0.95, 0.8)
				E.onda(fin, r * 1.25, 0.5)
				local a = math.atan2(d.dir.Z, d.dir.X)
				monolitos(fin, r * 1.5 + 4, 2 + d.rework, 14, 0.9, a - 1.25, a + 1.25, 0.04)
				E.muralla(donde + d.dir * 6, d.dir, r * 2.2, 22 + d.rework * 2, 5, 0.95) -- la roca levanta el piso detrás del puño
				E.golpe(donde + d.dir * 9 + ARRIBA * 7, r * 3, 0.55, -3)
				sonido("derrumbe", fin, 1.3, 0.6)
			end)
		end,
		-- Despertar del coloso: cae la noche y el Guardián de piedra sale del piso enfrente, de cara a quien lo llamó; alza los puños y da tres
		-- martillazos que sacuden todo alrededor. Con el Rework II sale agrietado y al rojo. (Si su cuerpo no ha llegado: el dibujo de antes.)
		function(d: Vfx.Datos)
			local r = d.radio
			local pie = Vfx.suelo(d.pos)
			local cada = 0.4
			local alto = 29 + d.rework -- con los puños en alto mide casi el doble: más grande se le cortaba la cara
			local foro = Vfx.foro(d, Vfx.suelo(pie + d.dir * 34), alto, { detras = 16, ancho = 13 }) -- sus puños alcanzan 18: caen enfrente de quien lo llamó, no encima
			local sitio, fondo = foro.pie, foro.dir
			alto *= foro.k
			local der = derecha(fondo)
			local sale = 0.28
			local coloso = Espiritu.llama("JefePiedra", {
				vale = d.vale, alto = alto, dura = 2.25, color = ORO, claro = if d.rework == 1 then eco().E.vivo else CLARO, fase = if d.rework >= 2 then 2 else 1, crece = sale,
				gestos = { { 0.02, "golpe", 0.38, { entre = cada } } },
				arde = function(t: number): number
					return if t < sale then 1 else 0.7 - (t - sale) / 0.25
				end,
				donde = function(t: number): CFrame -- brota del piso
					local f = math.min(1, t / sale)
					local p = sitio - ARRIBA * alto * 0.45 * (1 - f) ^ 2
					return CFrame.lookAt(p, p - fondo)
				end,
			})
			Cine.oscurecer(pie, if coloso then NOCHE else TARDE, 2.6, d.ajena)
			E.aura(d, 11, 0.5)
			E.sello(pie, 3, r * 0.95, 2.3, -0.5) -- del tamaño de lo que pega: quien lo ve sabe hasta dónde correr
			sonido("retumbo", pie, 0.7, 1.2)
			sonido("magia", pie, 0.7, 0.6)
			sacudir(0.3, pie)
			if coloso then
				local golpea = Vfx.suelo(sitio - fondo * 22 * foro.k) -- donde caen sus puños
				E.pasillo(pie + d.dir * 4, pie + d.dir * 34, 0.5, 11 + d.rework * 2, 2.2)
				pedrada(sitio, 9, 8)
				E.huella(sitio, 11, 2.6)
				sonido("derrumbe", sitio, 0.7, 1.2)
				sonido("leon", sitio, 0.6, 0.8)
				task.wait(cada - 0.02)
				for golpe = 1, 3 do
					local c = Vfx.suelo(Vfx.centroDe(d))
					local fuerte = golpe == 3
					impacto(golpea - der * 5, r * 0.24, 0.6 + golpe * 0.15)
					E.huella(golpea + der * 5, r * 0.22, 0.7)
					pedrada(golpea + der * 5, r * 0.2, 3)
					E.onda(c, r * (0.95 + golpe * 0.1), 0.55) -- hasta aquí empuja
					Vfx.piso("FxAro", c, 4, r * 1.05, 0.4, d.color, { brillo = 2, alto = 0.5 })
					local a = math.atan2(fondo.Z, fondo.X)
					if not fuerte then -- monolitos a los lados, cada vez más lejos
						for x = -1, 1, 2 do
							E.columna(golpea + der * x * (9 + golpe * 5) + fondo * (golpe * 3 - 2), 8 + golpe * 3 + d.rework, 1)
						end
						task.wait(cada)
					else -- el último revienta detrás de él y levanta la muralla
						Cine.fogonazo(NOCHE, 0.2, d, c)
						E.estalla(sitio + fondo * 9, r * 0.5, d.color, d.color2, 1.1)
						E.muralla(sitio, fondo, 20, 22, 5, 1.5)
						monolitos(c, r * 0.9, 2, 12 + d.rework, 0.95, a - 1.8, a - 1.1, 0.03)
						monolitos(c, r * 0.9, 2, 12 + d.rework, 0.95, a + 1.1, a + 1.8, 0.03)
						pedrada(golpea, r * 0.5, 10)
						Vfx.alumbra(golpea + ARRIBA * 8, 56, CLARO, 5, 1.2)
						sonido("explosion", c, 0.7, 1)
						sacudir(1.2, c)
					end
				end
				if d.rework >= 2 then -- el haz baja del cielo sobre la grieta
					task.wait(0.3)
					eco().haz(golpea + ARRIBA * 26, golpea + ARRIBA * 0.5, 0.7)
					eco().E.onda(Vfx.suelo(Vfx.centroDe(d)), r * 1.2, 0.55)
					sacudir(0.6, golpea)
				end
				task.wait(0.4)
				E.quedan(golpea, r * 0.4, 4, 1)
				return
			end
			local enfrente = Vfx.suelo(pie + d.dir * r * 0.5)
			local lugar, mide = Vfx.encuadra(enfrente + ARRIBA * 0.4, r * 1.5 * (1 + d.rework * 0.06), 3)
			mide *= 1.08
			Vfx.dibujo(E.nombre("Coloso"), lugar, mide, 1.95, { pie = true, z = 0, ritmo = 1, brillo = BRILLO })
			pedrada(enfrente, r * 0.5, 6)
			sonido("derrumbe", pie, 0.7, 1.2)
			for golpe = 1, 2 do
				local x = if golpe == 1 then -1 else 1
				task.delay(cada * golpe - 0.15, function()
					local c = Vfx.suelo(Vfx.centroDe(d))
					local s = c + der * x * r * 0.5 + d.dir * r * 0.55
					puno(s + ARRIBA * 17 + der * x * 7, s + ARRIBA * 0.5, 12 + d.rework, 0.15, function()
						impacto(s, r * 0.3, 0.7)
						E.onda(c, r * 1.1, 0.55) -- hasta aquí empuja
						E.columna(s + der * x * r * 0.25 + d.dir * 4, 11, 0.8)
						if d.rework > 0 then
							eco().E.columna(s + der * x * r * 0.3 - d.dir * 4, 9, 0.8)
						end
					end)
				end)
			end
			task.wait(cada * 3 - 0.06)
			local c = Vfx.suelo(Vfx.centroDe(d))
			local blanco = c + d.dir * r * 0.58
			haz(lugar + ARRIBA * mide * 0.3, blanco + ARRIBA * 0.5, 0.6)
			sonido("leon", lugar, 0.6, 0.8)
			task.wait(0.06)
			Cine.fogonazo(TARDE, 0.2, d, c)
			E.estalla(blanco, r * 0.42, d.color, d.color2, 1.1)
			E.onda(c, r * 1.15, 0.6)
			local a = math.atan2(d.dir.Z, d.dir.X)
			monolitos(c, r * 0.85, 4 + d.rework, 12, 0.95, a - 1.25, a + 1.25, 0.03) -- atrás y a los lados queda libre la vista
			pedrada(blanco, r * 0.6, 8)
			Vfx.alumbra(blanco + ARRIBA * 8, 56, CLARO, 5, 1.2)
			sonido("explosion", c, 0.7, 1)
			sacudir(1.1, c)
			if d.rework >= 2 then -- el haz baja otra vez, ahora del cielo
				task.wait(0.3)
				eco().haz(blanco + ARRIBA * 26, blanco + ARRIBA * 0.5, 0.7)
				eco().E.onda(c, r * 1.2, 0.55)
			end
			task.wait(0.5)
			E.quedan(blanco, r * 0.4, 4, 1)
		end,
	}

	-- Puñetazo de roca: el puño de piedra entra de gancho por fuera, con su barrido de bloques, y revienta enfrente; cada golpe, de otro lado
	function Runas.cerca(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		task.wait(0.06)
		local c = Vfx.centroDe(d)
		local costado = V(-d.dir.Z, 0, d.dir.X) * lado
		local r = d.alcance * 0.9
		local fin = c + d.dir * r + ARRIBA * 1.2
		E.tajo(d, lado, r, 12, 0.36)
		puno(c + d.dir * 3 + costado * 7.5 + ARRIBA * 2.5, fin, 9 + d.rework * 0.6, 0.12, function()
			E.golpe(fin + d.dir * 2 + ARRIBA, 10 + d.rework, 0.42, -1)
			if d.combo % 2 == 1 then
				E.bocanadas(fin, d.dir + ARRIBA * 0.4, 2 + math.min(d.rework, 1), 20, 40, 2.6, 0.5)
			end
			Vfx.chispas(fin, d.dir - costado * 0.5, 5 + d.rework * 2, 46, 32, d.color2, d.color)
		end)
		sonido("golpe", d.pos, 0.8 + azar:NextNumber(0, 0.15))
		sonido("rocas", d.pos, 1.5, 0.4)
	end

	-- Cuarto golpe seguido: de cerca, un puño enorme cae del cielo; de lejos, la piedra sale más grande (ver explosion)
	function Runas.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		if d.alcance > 30 then
			E.bocanadas(c + d.dir * 6 + ARRIBA * 3, d.dir, 4, 30, 50, 2.8, 0.6)
			return
		end
		local s = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.8, 12))
		local lado = derecha(d.dir)
		puno(s + ARRIBA * 17 + lado * 8, s + ARRIBA * 0.5, 13 + d.rework, 0.1, function()
			impacto(s, 6, 0.5)
			for i = -1, 1, 2 do
				E.columna(s + lado * i * 7 + d.dir * 2, 9.5 + d.rework, 0.75)
			end
		end)
	end

	-- La piedra tallada vuela dando tumbos entre dos marcos de luz; el dibujo la envuelve (y la suple si su pieza no ha llegado)
	function Runas.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3, combo: number?)
		local k = (0.62 + tam * 0.115 + rework * 0.07) * (if combo == 4 then 1.35 else 1)
		local g, lleva, suelta = Estampas.guia(p, combo or 1)
		E.sale(combo)
		local quita = E.vuela(g, 8.5 * k, 30 + tam * 2)
		local piedra = Vfx.cuerpo("PiedraRuna", c2)
		local talla = 5 * k / math.max(1, Vfx.mide("PiedraRuna").Magnitude)
		Vfx.cola(g, "FxCintaEnergia", 4 * k, c1, c2, 0.3)
		Vfx.prende(g, CFrame.new(), "FxCuadritos", { cada = 18 + rework * 8, color = BRASA, color2 = c2, tam = { 1.1, 0.8, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, cae = 14, brillo = 2.1, suma = 0.6 })
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				Vfx.llevar(piedra, lleva(aqui, avance) * CFrame.Angles(-giro * 1.6, giro * 0.5, 0), Vector3.one * talla)
			end,
			acaba = function()
				quita()
				suelta()
				Vfx.quita(piedra)
			end,
		}
	end

	function Runas.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 1.25, c1, c2)
			local giro = azar:NextNumber(0, 6)
			monolitos(s, radio * 0.85, 3, 11, 0.8, giro, giro + 4.2, 0.04)
			pedrada(s, radio, 6)
			sonido("rocas", pos, 0.9, 1)
			sonido("golpazo", pos, 0.9, 0.9)
			sacudir(0.6, pos)
			return
		end
		local k = E.fuerte()
		E.golpe(pos, (11.5 + radio) * k, 0.55, 1)
		E.bocanadas(pos, ARRIBA, 3, 24, 90, 2.4, 0.55)
		Vfx.chispas(pos, ARRIBA, 7, 54, 90, c2, c1)
		if pos.Y - s.Y < 7 then
			E.onda(s, 7 + radio, 0.42)
			E.huella(s, 3 + radio * 0.6, 1.1)
		end
		sonido("rocas", pos, 1.2, 0.8)
		sonido("golpe", pos, 0.8, 0.6)
	end

	-- Remate: los dos puños aplastan al vencido, uno tras otro, y el coloso asoma detrás a rematarlo con su haz
	function Runas.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		local der = derecha(dir)
		E.sello(s, 2, 14, 2.2, 0.6)
		sonido("retumbo", p, 0.8, 1.2)
		if ya then -- el Guardián acaba de salir en el ataque: sólo el golpe final
			task.wait(0.2)
			impacto(s, 6, 1)
			E.estalla(s, 9, c1, c2)
			local a = math.atan2(dir.Z, dir.X)
			monolitos(s, 11, 4, 12, 0.9, a - 1.8, a + 1.8, 0.04)
			pedrada(s, 10, 8)
			sonido("explosion", s, 0.8, 1)
			sonido("derrumbe", s, 1, 0.9)
			return
		end
		local lugar, mide = Vfx.encuadra(s + dir * 5 + ARRIBA * 0.4, 32, 3)
		mide *= 1.08
		Vfx.dibujo(E.nombre("Coloso"), lugar, mide, 1.9, { pie = true, z = 0, ritmo = 1, brillo = BRILLO })
		pedrada(s + dir * 5, 8, 6)
		task.wait(0.1)
		puno(s - der * 13 + ARRIBA * 17, s - der * 4.5 + ARRIBA * 0.5, 12, 0.14, function()
			impacto(s - der * 4.5, 5, 0.7)
		end)
		task.wait(0.3)
		puno(s + der * 13 + ARRIBA * 17, s + der * 4.5 + ARRIBA * 0.5, 12, 0.14, function()
			impacto(s + der * 4.5, 5, 0.8)
			sonido("derrumbe", s, 1, 0.9)
		end)
		task.wait(0.75)
		haz(lugar + ARRIBA * mide * 0.3, s + ARRIBA * 0.5, 0.6)
		task.wait(0.06)
		E.estalla(s, 9, c1, c2)
		local a = math.atan2(dir.Z, dir.X)
		monolitos(s, 11, 4, 12, 0.9, a - 1.8, a + 1.8, 0.04)
		pedrada(s, 10, 8)
		sonido("explosion", s, 0.8, 1)
		sonido("leon", s, 0.6, 0.8)
	end

	Runas.estampas = E
	return Runas
end
