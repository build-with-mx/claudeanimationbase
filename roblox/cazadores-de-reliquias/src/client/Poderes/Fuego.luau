--!strict
-- Fuego: bolas con cola de llamas, flores de lumbre que revientan el piso, el anillo que se abre y el meteoro que cae del cielo rojo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Espiritu = require(Cliente:WaitForChild("Espiritu"))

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
	local ROJO, CLARO = tono(rgb(214, 44, 12), rgb(24, 60, 220)), tono(rgb(255, 246, 200), rgb(222, 248, 255))
	local NARANJA = tono(rgb(255, 120, 30), rgb(36, 124, 255))
	local OCASO = tono(rgb(255, 150, 110), rgb(120, 166, 255))
	local NOCHE = tono(rgb(168, 150, 216), rgb(200, 160, 146)) -- morada: el fuego resalta más que contra un cielo rojo
	local PEDAZOS = { "MeteoroPedazo" }

	local E = Estampas.de("Fuego", { luz = NARANJA, vivo = tono(rgb(255, 210, 90), rgb(130, 230, 255)), hondo = ROJO }, otro, mezcla)
	-- Lo que se le suma despierta va en el otro color.
	if not mezcla then
		lados[otro] = { E = E }
	end
	local function eco(): Lado
		return lados[not otro]
	end

	local Fuego = { duerme = "JefeFenix" }
	Fuego.usa = { kits = { "PoderFuego" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Cometa", "Sello", "Huella", "Bocanada", "Estela", "Fenix") }
	Fuego.ataques = {
		-- Brasa: la bola se enciende en la mano
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.tajo(d, Vfx.otroLado(d), 6 + d.rework * 0.7, 15, 0.36)
			Vfx.halo(p, 9, NARANJA, 0.24, 1.4)
			E.bocanadas(p + d.dir * 2, d.dir, 3 + d.rework, 26, 34, 2.6, 0.5)
			Vfx.chispas(p, d.dir, 5 + d.rework * 2, 44, 30, d.color2, d.color)
			sonido("soplo", d.pos, 1.5, 0.6)
		end,
		-- Bola ígnea: las llamas envuelven a quien la lanza, se juntan en la mano y salen de un reventón
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3 + ARRIBA * 0.5
			E.aura(d, 10, 0.75)
			E.sello(Vfx.suelo(d.pos), 1.5, 8, 0.95, 1.2)
			Vfx.junta(p, 9, 8, d.color2, 0.2)
			Vfx.halo(p, 9, NARANJA, 0.24, 1.4)
			sonido("succion", d.pos, 1.5, 0.5)
			task.wait(0.2)
			p = Vfx.centroDe(d) + d.dir * 3.4 + ARRIBA * 0.5
			E.golpe(p, 12 + d.rework * 1.5, 0.5)
			Vfx.aro(p, d.dir, 5, d.color2, 0.32)
			Vfx.aro(p + d.dir * 3, d.dir, 3.4, d.color, 0.28)
			E.bocanadas(p, d.dir, 6, 34, 40, 4, 0.6)
			E.bocanadas(p - d.dir * 1.5, -d.dir + ARRIBA * 0.4, 3, 18, 40, 3.2, 0.6) -- el culatazo
			E.huella(Vfx.suelo(p), 5, 1.4)
			Vfx.chispas(p, d.dir, 12 + d.rework * 3, 64, 34, d.color2, d.color)
			Vfx.alumbra(p, 26, NARANJA, 4, 0.4)
			sonido("explosion", d.pos, 1.5, 0.7)
			sonido("rugido", d.pos, 1.6, 0.4)
			sacudir(0.3, d.pos)
		end,
		-- Anillo de llamas: una muralla de columnas brota en rueda alrededor y deja el piso ardiendo
		function(d: Vfx.Datos)
			local r = d.radio
			local s = Vfx.suelo(d.pos)
			E.aura(d, 11, 0.9)
			E.sello(s, 2, r * 0.62, 0.55, 0.9)
			Vfx.piso("FxOndas", s, r * 0.7, r * 0.15, 0.22, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
			sonido("succion", d.pos, 1.3, 0.5)
			task.wait(0.07)
			s = Vfx.suelo(Vfx.centroDe(d))
			local giro = azar:NextNumber(0, 6)
			task.wait(0.09)
			Vfx.halo(s + ARRIBA * 3, r * 2.2, NARANJA, 0.4, 1.3)
			E.onda(s, r * 1.2, 0.6)
			Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.4, d.color, { brillo = 1.8, alto = 0.56 })
			E.huella(s, r * 0.8, 2.2)
			E.quedan(s, r, if d.rework >= 2 then 2 else 5, 1.7)
			E.brasas(s + ARRIBA, r * 1.6, 18, 1.5, d.color2)
			Vfx.chispas(s + ARRIBA, ARRIBA, 12, 70, 80, d.color2, d.color)
			sonido("explosion", s, 1.1, 1)
			sonido("rugido", s, 1.3, 0.7)
			sacudir(0.55, s)
			local n = 9
			for i = 1, n do -- la muralla: cada columna nace pegada a la anterior
				local a = giro + i / n * math.pi * 2
				E.toca(i).columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.84, 13 + d.rework * 2 + (i % 2) * 3, 0.8)
				task.wait(0.016)
			end
			if d.rework >= 2 then -- segunda muralla, por dentro
				task.wait(0.32)
				eco().E.onda(s, r * 1.1, 0.55)
				for i = 1, 5 do
					local a = giro - i / 5 * math.pi * 2
					eco().E.columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.5, 19, 0.75)
					task.wait(0.03)
				end
				sonido("soplo", s, 0.9, 0.8)
			end
		end,
		-- Meteoro: cae la noche, el Fénix cruza el cielo en picada como una bola de fuego y revienta; del incendio renace con las alas abiertas
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local k = r / 16
			Cine.oscurecer(s, NOCHE, 3, d.ajena)
			E.aura(d, 11, 1)
			E.sello(s, 2, r, 1.15, 1.6)
			E.camino(d.pos + d.dir * 3, s, 0.85, 7)
			E.pasillo(d.pos + d.dir * 2, s, 0.8, 15 * k, 1.9)
			sonido("rugido", s, 0.8, 0.9)
			sonido("ascenso", s, 0.7, 0.5)
			-- entra por un lado, a la vista de quien lo lanzó: de frente al cielo quedaría fuera de la pantalla
			local alto = (31 + d.rework * 2) * k
			if Vfx.conJefe(s) then
				alto *= 1.25 -- renace detrás de él: que se le asomen la cabeza y las dos alas
			end
			local foro = Vfx.foro(d, Vfx.suelo(s - d.dir * 5 * k), alto, { fondo = 16, tras = -5 * k }) -- donde renace
			local fondo = foro.dir
			alto *= foro.k
			local lado = V(-fondo.Z, 0, fondo.X) * (if azar:NextNumber() < 0.5 then 1 else -1)
			local cielo = s + ARRIBA * 30 + fondo * 12 + lado * 40
			task.wait(0.2)
			Vfx.halo(cielo, 50, NARANJA, 0.5, 1.6)
			E.golpe(cielo, 24, 0.6) -- rompe el cielo
			sonido("chillido", cielo, 0.8, 0.9)
			local cae, baja = 0.75, (s - cielo).Unit
			local pecho = (-ARRIBA + baja * baja:Dot(ARRIBA)).Unit
			local function va(f: number): Vector3 -- agarra vuelo
				return cielo:Lerp(s + ARRIBA * 5 * k, f * (0.45 + 0.55 * f))
			end
			local ave = Espiritu.llama("JefeFenix", {
				vale = d.vale, alto = alto, dura = cae + 2, color = NARANJA, claro = if d.rework == 1 then eco().E.vivo else CLARO, fase = if d.rework >= 2 then 2 else 1,
				gestos = { { 0, "alerta", 0.3 }, { cae + 0.1, "vendaval", 0.6 } },
				arde = function(t: number): number -- cae hecho una brasa; ya de pie se le ven las plumas
					return if t < cae then 0.8 else 1 - (t - cae - 0.15) / 0.35
				end,
				donde = function(t: number): CFrame
					if t < cae then -- de cabeza
						return CFrame.lookAlong(va(t / cae) - baja * alto * 0.5, pecho, baja)
					end
					local f = math.clamp((t - cae - 0.05) / 0.4, 0, 1) -- de frente a quien lo llamó
					local pie = foro.pie + ARRIBA * (-alto + (alto + 2) * (1 - (1 - f) ^ 3))
					return CFrame.lookAt(pie, pie - fondo)
				end,
			})
			local estela = Vfx.motas(E.nombre("Estela"), CFrame.new(cielo), { cada = 46, dura = cae, color = BLANCO, tam = { 9 * k, 11 * k, 7 * k }, vida = { 0.35, 0.6 }, vel = { 1, 8 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.35, suma = 0 })
			local humo = Vfx.motas(E.nombre("Bocanada"), CFrame.new(cielo), { cada = 22, dura = cae, color = BLANCO, tam = { 9 * k, 12 * k, 13 * k }, vida = { 0.8, 1.2 }, vel = { 1, 6 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.2, suma = 0, z = -4 })
			local aqui, tramo = cielo, 0
			if not ave then
				Vfx.dibujo(E.nombre("Cometa"), cielo, 34 * k, cae, { cae = baja, veces = 22, z = 3, crece = { 0.55, 0.8, 1 }, sigue = function()
					return aqui - baja * 9 * k -- la roca va en la punta del dibujo
				end })
			end
			durante(cae, function(f)
				aqui = va(f)
				estela.CFrame, humo.CFrame = CFrame.new(aqui - baja * 16 * k), CFrame.new(aqui - baja * 24 * k)
				if f * cae >= tramo and f < 1 then
					tramo += 0.07
					Vfx.halo(aqui, 30 * k, NARANJA, 0.2, 1.2)
				end
			end)
			for i = 1, d.rework * 2 do -- despierta: piedras encendidas caen antes
				local a = i / (d.rework * 2) * math.pi * 2 + 0.6
				local fin = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r * 0.8)
				task.delay(0.12 + i * 0.09, function()
					Vfx.raya("FxCintaLlama", fin - baja * 30, fin, 5, eco().E.vivo, 0.3, { entra = 0.1, brillo = 2.2, w0 = 0.3, color2 = eco().E.luz })
					Vfx.lanza("MeteoroPedazo", CFrame.new(fin - baja * 30), CFrame.new(fin + ARRIBA), 2.2, 0.11, {
						estilo = Enum.EasingStyle.Linear,
						alLlegar = function()
							eco().E.golpe(fin + ARRIBA * 4, 13, 0.6)
							eco().E.onda(fin, 8, 0.45)
							sonido("choque", fin, 1.3, 0.5)
						end,
					})
				end)
			end
			task.wait(cae)
			-- el golpe: el reventón queda detrás del ave, y el incendio al fondo
			Cine.fogonazo(OCASO, 0.22, d, s)
			E.estalla(if foro.ajeno then s + fondo * 4 elseif ave then foro.pie + fondo * 14 * k else s, r, d.color, d.color2, 1.25)
			Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 9, r * 1.4, 1.7 * k, 1, { cae = 70 })
			Vfx.alumbra(s + ARRIBA * 10, 60, CLARO, 5, 1.9)
			sonido("explosion", s, 0.7, 1.8)
			sonido("derrumbe", s, 1, 0.9)
			sacudir(1.3, s)
			E.quedan(s, r, 5 - d.rework, 2.2) -- despierto trae más piedras: menos lumbre suelta y pesa lo mismo
			E.huella(s - d.dir * 4, r * 1.35, 3)
			E.muralla(foro.pie + fondo * 5 * k, fondo, r * 1.9, 30 * k * foro.k, 8, 1.8)
			Vfx.motas("FxCuadritos", CFrame.new(s + ARRIBA * 6 - d.dir * 12), { cada = 30, dura = 2, color = ROJO, color2 = d.color2, area = V(70, 16, 60), tam = { 0.5, 0.9, 0 }, vida = { 0.9, 1.8 }, vel = { 2, 9 }, abre = 60, sube = 6, brillo = 2.1, suma = 0.7 }) -- el aire se llena de brasas
			task.wait(0.62)
			-- abre las alas: la onda de fuego se abre
			sonido("chillido", s, 1, 1)
			sonido("rugido", s, 1.2, 0.8)
			E.onda(s, r * (1.5 + 0.2 * d.rework), 0.7)
			Vfx.halo(foro.pie + fondo * 5 * k + ARRIBA * 11 * k * foro.k, 46 * k * foro.k, NARANJA, 0.5, 1.2)
			Vfx.motas("FxPluma", CFrame.new(foro.pie + ARRIBA * 12 * k * foro.k + fondo), { n = 16 + d.rework * 4, color = NARANJA, color2 = d.color2, area = V(14, 8, 14) * k, tam = { 1.8, 2.8, 2.2 }, vida = { 1, 1.9 }, vel = { 6, 22 }, abre = 180, freno = 2.4, cae = 5, giro = { 0, 360 }, gira = { -160, 160 }, brillo = 1.9, suma = 0.5 })
			sacudir(0.6, s)
			E.brasas(s + ARRIBA * 3, r * 1.6, 22, 1.8, d.color2)
		end,
	}

	-- Corte de brasas: un tajo de llama ancha, cada golpe de otro lado, que revienta donde pega
	function Fuego.cerca(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		task.wait(0.05)
		local r, c = d.alcance * 0.9, Vfx.centroDe(d)
		E.tajo(d, lado, r, if d.combo == 3 then 4 else 16, 0.46)
		local costado = V(-d.dir.Z, 0, d.dir.X)
		for i = 1, 3 + math.min(d.rework, 1) do -- bocanadas que se quedan por donde pasó
			local a = (-1 + (i - 1) * 0.8) * lado
			E.bocanadas(c + (d.dir * math.cos(a) + costado * math.sin(a)) * r * 0.95, d.dir + ARRIBA * 0.5, 1, 9, 20, 3 + d.rework * 0.4, 0.5)
		end
		task.wait(0.05)
		E.golpe(c + d.dir * r * 0.95, 8 + d.rework, 0.42, -0.5)
		Vfx.halo(c + d.dir * r * 0.9, 14, NARANJA, 0.26, 1.2)
		Vfx.chispas(c + d.dir * 6, d.dir - costado * lado * 0.7, 8 + d.rework * 2, 50, 30, d.color2, d.color)
		sonido("tajo", d.pos, 0.95 + azar:NextNumber(0, 0.15))
		sonido("soplo", d.pos, 1.6, 0.5)
	end

	-- Cuarto golpe seguido: tres columnas revientan enfrente, una tras otra
	function Fuego.cierre(d: Vfx.Datos)
		local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
		E.golpe(p + ARRIBA * 4.5, 15 + d.rework * 1.5, 0.7, 1)
		E.huella(p, 7, 1.6)
		E.onda(p, 13, 0.5)
		E.bocanadas(p + ARRIBA * 2, ARRIBA, 5, 28, 60, 4, 0.75)
		sonido("explosion", p, 1.4, 0.9)
		sacudir(0.4, p)
		for i = -1, 1 do
			E.toca(i + 1).columna(p + lado * i * 5.5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.75)
			task.wait(0.05)
		end
	end

	function Fuego.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
		if grande then
			local s = Vfx.suelo(pos)
			E.estalla(s, radio * 1.25, c1, c2)
			Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 5, radio * 1.3, 0.9, 0.7, { cae = 70 })
			E.quedan(s, radio, 4, 1.5)
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2 + azar:NextNumber(0, 1)
				E.toca(i).columna(s + V(math.cos(a), 0, math.sin(a)) * radio * 0.8, azar:NextNumber(10, 14), 0.75)
			end
			sonido("explosion", pos, 1, 1.4)
			sacudir(0.7, pos)
			return
		end
		Vfx.halo(pos, 12 + radio, NARANJA, 0.3, 1.4)
		E.golpe(pos, 9 + radio, 0.5, 1)
		E.bocanadas(pos, ARRIBA, 4, 26, 90, 2.8, 0.6)
		Vfx.chispas(pos, ARRIBA, 10, 54, 90, c2, c1)
		if pos.Y - Vfx.suelo(pos).Y < 7 then
			E.onda(Vfx.suelo(pos), 7 + radio, 0.42)
			E.huella(Vfx.suelo(pos), 3 + radio * 0.6, 1.1)
		end
		sonido("explosion", pos, 1.7, 0.7)
	end

	function Fuego.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
		local k = 0.62 + tam * 0.115 + rework * 0.07
		local mide = 7.5 * k
		local quita = E.vuela(p, mide, 34 + tam * 2) -- deja copos de lumbre que se achican
		local chicas = {}
		for i = 1, rework do
			chicas[i] = Vfx.cuerpo("MeteoroPedazo")
		end
		Vfx.cola(p, "FxCintaLlama", 4 * k, c2, ROJO, 0.3)
		Vfx.prende(p, CFrame.new(), "FxCuadritos", { cada = 24, color = ROJO, color2 = c2, tam = { 1, 0.7, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, sube = 6, brillo = 2.1, suma = 0.6 })
		return {
			mueve = function(cf: CFrame, giro: number)
				for i, x in chicas do
					local a = giro * 0.9 + i / #chicas * math.pi * 2
					Vfx.llevar(x, cf * CFrame.new(math.cos(a) * 3.4 * k, math.sin(a) * 3.4 * k, 1.5) * A(giro, giro * 0.7, 0), Vector3.one * 0.6 * k)
				end
			end,
			acaba = function()
				quita()
				for _, x in chicas do
					Vfx.quita(x)
				end
			end,
		}
	end

	-- Remate: el fénix nace del reventón, sube aleteando entre las columnas y se deshace en lumbre
	function Fuego.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?)
		local s = Vfx.suelo(p)
		E.sello(s, 2, 14, 2.1, 1.2)
		E.estalla(s, 11, c1, c2)
		sonido("rugido", p, 1.1, 1)
		if ya then -- el Fénix acaba de salir: aquí sólo revienta el piso en una vuelta de columnas
			for i = 1, 7 do
				local a = i / 7 * math.pi * 2
				task.delay(i * 0.05, E.columna, s + V(math.cos(a), 0, math.sin(a)) * 12, 18, 0.9)
			end
			task.wait(0.4)
			E.golpe(s + ARRIBA * 10, 34, 0.8, -3)
			E.onda(s, 18, 0.6)
			E.brasas(s + ARRIBA * 4, 12, 20, 1.6, c2)
			sonido("explosion", p, 1.2, 0.9)
			return
		end
		sonido("chillido", p, 0.9, 0.8)
		task.wait(0.16)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			task.delay(i * 0.04, E.columna, s + V(math.cos(a), 0, math.sin(a)) * 9, 14, 0.85)
		end
		local desde = os.clock()
		local function camino(): Vector3 -- se aleja al subir: así no se sale de la pantalla
			local f = math.min(1, (os.clock() - desde) / 1.5)
			return s + ARRIBA * (7 + 5 * f) + dir * (3 + 13 * f * f)
		end
		Vfx.dibujo(E.nombre("Fenix"), camino(), 46, 1.5, { veces = 22, z = 9, brillo = 1.2, crece = { 0.25, 0.9, 1, 1, 1, 0.95 }, sigue = camino })
		for i = 1, 5 do -- cada aletazo suelta lumbre
			task.delay(i * 0.27, function()
				local aqui = camino()
				Vfx.halo(aqui - ARRIBA * 5, 22, NARANJA, 0.3, 0.7)
				E.brasas(aqui, 12, 5, 1.1, c2)
				sonido("soplo", aqui, 1 + i * 0.08, 0.6)
			end)
		end
		task.wait(1.48)
		local alto = camino()
		Vfx.halo(alto, 46, NARANJA, 0.6, 1.5)
		E.golpe(alto, 32, 0.95)
		Vfx.rayos(alto, 6, 20, c1, 0.3)
		E.brasas(alto, 14, 18, 1.5, c2)
		sonido("explosion", alto, 1.3, 0.8)
	end

	Fuego.estampas = E
	return Fuego
end
