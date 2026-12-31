--!strict
-- Puños del Coloso: peso y golpe seco. Puños de granito que salen de los tuyos, nieve que salta, la avalancha que corre contigo y el
-- coloso, que se levanta detrás del blanco y deja caer los dos puños.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)

type Lado = { E: Estampas.Juego, piedra: Color3, luz: Color3, bano: Color3, claro: Color3 }
local VELO = 0.88 -- el velo de lo esculpido: apenas un baño de luz, que se le sigan viendo las juntas y la nieve
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- `otro`: con su segundo color, el del Rework II. `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local PIEDRA, HONDO = tono(rgb(128, 176, 255), rgb(255, 172, 52)), tono(rgb(36, 56, 122), rgb(106, 44, 12))
	local AMBAR, NIEVE = tono(rgb(255, 194, 74), rgb(150, 206, 255)), tono(rgb(236, 246, 255), rgb(255, 244, 214))
	local BANO = tono(rgb(255, 255, 255), rgb(255, 190, 120)) -- el baño de lo esculpido: despierta, el granito arde
	local NOCHE = tono(rgb(206, 168, 142), rgb(150, 168, 206)) -- la contraria a su color

	local E = Estampas.de("Punos", { luz = PIEDRA, vivo = NIEVE, hondo = HONDO, sube = -5, brillo = 1 }, otro, mezcla)
	if not mezcla then
		lados[otro] = { E = E, piedra = PIEDRA, luz = AMBAR, bano = BANO, claro = PIEDRA:Lerp(NIEVE, 0.45) }
	end
	local function eco(): Lado
		return lados[not otro]
	end
	local yo: Lado = { E = E, piedra = PIEDRA, luz = AMBAR, bano = BANO, claro = PIEDRA:Lerp(NIEVE, 0.45) }

	-- El choque: reventón de nieve y roca, aro de aire y chispa de ámbar.
	local function choque(p: Vector3, dir: Vector3, tam: number, d: Vfx.Datos, x: Lado?)
		local l = x or yo
		l.E.golpe(p, tam, 0.36, 0.5)
		Vfx.aro(p, dir, tam * 0.42, NIEVE, 0.22, 1.6)
		Vfx.chispas(p, -dir + ARRIBA * 0.4, 4, 40, 70, l.luz, d.color2)
	end
	-- Un puño de piedra que va de `de` a `a` en `t` segundos y se queda `queda` más. `k` = tamaño (1 = 4.5 studs). `baja`: grados que
	-- se empina para que por la espalda se le vean el dorso y los nudillos. `arriba`: hacia dónde da su dorso.
	local function puno(de: Vector3, a: Vector3, k: number, t: number, queda: number, x: Lado?, arriba: Vector3?, baja: number?)
		local l = x or yo
		local va = a - de
		if not Vfx.hay("PunoGigante") or va.Magnitude < 0.1 then
			Vfx.dibujo(l.E.nombre("Choque"), a, k * 9, t + queda + 0.2, { z = 1, brillo = l.E.brillo, cabe = 0.6 })
			return
		end
		local total = t + queda
		local mira = va.Unit
		local gira = A(math.rad(baja or 0), 0, 0)
		Vfx.mueve("PunoGigante", total, function(f)
			local va2 = math.min(1, f * total / t)
			local q = de + va * va2 ^ 1.6 -- acelera: llega de golpe
			local sale = math.clamp((1 - f) * total / math.max(0.03, queda * 0.6), 0, 1)
			return CFrame.lookAlong(q, mira, arriba or ARRIBA) * gira, k * math.max(0.05, math.min(0.45 + 0.55 * va2, sale))
		end, { color = l.luz, tinte = l.bano, velo = l.claro, claro = VELO })
		Vfx.alumbra(a - mira * k * 4 + ARRIBA * k * 2, k * 14, NIEVE, 2.2, total)
	end
	-- Nieve que salta.
	local function nieve(p: Vector3, dir: Vector3, n: number, fuerza: number, tam: number)
		E.bocanadas(p, dir, n, fuerza, 60, tam, 0.6)
	end

	-- El coloso: busto, dos brazos y dos manos, armados en sus bisagras.
	type Postura = { cintura: CFrame, k: number, brazo: number, mano: number, abre: number, junta: number, suelta: number? } -- abre: codos afuera; junta: puños adentro
	type Coloso = { poner: (p: Postura) -> (), punos: () -> Vector3, quitar: () -> () }
	local function coloso(l: Lado): Coloso
		local function pieza(nombre: string)
			return Vfx.cuerpo(nombre, l.luz, l.bano, l.claro, VELO)
		end
		local busto = pieza("ColosoBusto")
		local brazos = { pieza("ColosoBrazo"), pieza("ColosoBrazo") }
		local manos = { pieza("ColosoMano"), pieza("ColosoMano") }
		local medio = Vector3.zero
		return {
			poner = function(p: Postura)
				local k, kk = p.k, Vector3.one * math.max(0.01, p.k)
				local cae = p.suelta or 0 -- al desmoronarse los brazos se le caen
				Vfx.colocar(busto, p.cintura * A(cae * 0.25, 0, cae * 0.12), kk * (1 - 0.5 * cae))
				medio = Vector3.zero
				for i, lado in { 1, -1 } do
					local hombro = p.cintura * CFrame.new(7.5 * lado * k * (1 + 0.5 * cae), (6 - 14 * cae * cae) * k, 0) * A(math.rad(p.brazo), 0, math.rad(p.abre * lado) + cae * lado * 1.2)
					Vfx.colocar(brazos[i], hombro, kk * (1 - 0.4 * cae))
					local codo = hombro * CFrame.new(0, -5 * k, 0)
					local mano = CFrame.new(codo.Position) * p.cintura.Rotation * A(math.rad(p.mano), 0, math.rad(-p.junta * lado) * (1 - cae))
					Vfx.colocar(manos[i], mano, kk * (1 - 0.4 * cae))
					medio += (mano * CFrame.new(0, -5 * k, 0)).Position / 2
				end
			end,
			punos = function(): Vector3
				return medio
			end,
			quitar = function()
				for _, x in { busto, brazos[1], brazos[2], manos[1], manos[2] } do
					Vfx.quita(x)
				end
			end,
		}
	end
	local function mezclar(a: number, b: number, f: number): number
		return a + (b - a) * f
	end
	local function suave(f: number): number
		local x = math.clamp(f, 0, 1)
		return x * x * (3 - 2 * x)
	end

	local Punos = {}
	Punos.usa = { kits = { "Armas3", "PoderPunos" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Tajo", "Onda", "Queda", "Sello", "Huella", "Bocanada", "Estela", "Choque", "Ola") }
	Punos.ataques = {
		-- Uno, dos: derecha recta, gancho de izquierda, gancho hacia arriba; el cuarto, los dos juntos
		function(d: Vfx.Datos)
			local c, r = Vfx.centroDe(d), d.alcance
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local k = 0.7 + d.rework * 0.05
			task.wait(0.04)
			local p = c + d.dir * r * 0.85 + ARRIBA * 0.4
			if d.combo == 2 then -- gancho: entra de lado, en curva
				E.tajo(d, -1, r * 0.68, 12, 0.26)
				puno(c - costado * r * 0.6 + d.dir * r * 0.35, p, k, 0.07, 0.07, nil, nil, 20)
			elseif d.combo == 3 then -- hacia arriba: columna de piedra y nieve
				local pie = Vfx.suelo(c + d.dir * r * 0.95)
				puno(pie + ARRIBA * 0.5, pie + ARRIBA * 6.5, k * 1.15, 0.07, 0.09, nil, -d.dir)
				E.brote(pie, 11 + d.rework, 0.5, 0.42)
				p = pie + ARRIBA * 6
			elseif d.combo == 4 then -- los dos juntos
				puno(c + costado * 2.2 + d.dir * 3 + ARRIBA * 3, p + costado * 1.8 + d.dir * 2 - ARRIBA, k * 1.2, 0.07, 0.09, nil, nil, 30)
				puno(c - costado * 2.2 + d.dir * 3 + ARRIBA * 3, p - costado * 1.8 + d.dir * 2 - ARRIBA, k * 1.2, 0.07, 0.09, if d.rework > 0 then eco() else nil, nil, 30)
			else -- derecha recta
				puno(c + costado * 1.3 + d.dir * 2.5 + ARRIBA * 1.2, p + d.dir, k, 0.07, 0.09, nil, nil, 25)
			end
			task.wait(0.07)
			choque(p, d.dir, 7 + d.rework * 0.5, d)
			nieve(p, d.dir + ARRIBA * 0.5, 3, 18, 1.8)
			sonido("golpe", d.pos, 0.8 + azar:NextNumber(0, 0.12), 0.9)
			if d.combo == 3 then
				sonido("rocas", d.pos, 1.3, 0.6)
			end
			sacudir(0.1, p)
		end,
		-- Ráfaga de montaña: seis puños gigantes salen de atrás de tus hombros, uno de cada lado, y le caen al que tienes enfrente (o al frente, si
		-- no hay nadie); el último son los dos
		function(d: Vfx.Datos)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			E.aura(d, 9, 0.7)
			sonido("viento", d.pos, 0.8, 0.6)
			task.wait(0.04)
			for i = 1, 6 do
				local c = Vfx.centroDe(d)
				local grande = i == 6
				local k = (if grande then 1.75 else 1.1) + d.rework * 0.05
				local toca = Vfx.primero(d, d.radio)
				local lejos = if toca
					then math.clamp((toca - c):Dot(d.dir), 8, d.largo) * (if grande then 1 else 0.85 + 0.03 * i)
					else d.largo * (if grande then 0.9 else 0.4 + 0.09 * i)
				for lado = -1, 1, 2 do
					if grande or lado == (if i % 2 == 0 then -1 else 1) then
						local x = if mezcla and lado < 0 then eco() else yo
						local abre = if grande then 3.2 else d.radio * 0.3
						local de = c - d.dir * 1.5 + costado * lado * (if grande then 5 else 3.6) + ARRIBA * (if grande then 9 else 6.5)
						local a = Vfx.suelo(c + d.dir * lejos + costado * lado * abre) + ARRIBA * k * 2
						puno(de, a, k, 0.16, 0.09, x, nil, if grande then 50 else 42)
						nieve(de, ARRIBA - d.dir, 2, 12, 2)
						Dibujo.espera(0.16, function()
							choque(a + ARRIBA, d.dir, if grande then 14 else 9, d, x)
							nieve(a, ARRIBA + d.dir * 0.4, if grande then 4 else 2, 22, if grande then 3 else 2.2)
						end)
					end
				end
				local s = Vfx.suelo(c + d.dir * lejos)
				Dibujo.espera(0.16, function()
					sacudir(if grande then 0.5 else 0.16, s)
					sonido("golpe", s, if grande then 0.6 else 0.9 + i * 0.04, if grande then 1.2 else 0.7)
					if grande then
						E.onda(s, d.radio * 1.5, 0.5)
						E.huella(s, d.radio * 0.9, 1.6)
						if d.rework >= 2 then -- despierta: el piso contesta en el otro color
							eco().E.anillo(s, d.radio * 1.8, 0.5)
							eco().E.muralla(s, d.dir, d.radio, 9, 3, 0.7, 0.05)
						end
					end
				end)
				task.wait(0.1)
			end
		end,
		-- Avalancha: saltas y la nieve de la montaña corre contigo por los dos lados; al caer, cráter y picos en abanico
		function(d: Vfx.Datos)
			local fin = d.pos + d.dir * d.largo
			local costado = V(-d.dir.Z, 0, d.dir.X)
			nieve(d.pos, ARRIBA, 4, 16, 2.4)
			sonido("viento", d.pos, 0.7, 0.9)
			sonido("rocas", d.pos, 0.9, 0.7)
			-- los dos aludes: cuatro bancos de nieve por lado, encimados, los de atrás y afuera más altos; corren contigo y rompen donde caes
			local sale, corre = os.clock(), 0.25
			for i = 1, 4 do
				for lado = -1, 1, 2 do
					local atras = (4 - i) * 2.6 -- qué tanto viene detrás de la primera
					local fuera = d.radio * (0.95 + 0.36 * (4 - i)) -- encimadas: cada una tapa parte de la de atrás
					local de = d.pos + costado * lado * fuera - d.dir * (atras - 5)
					local function donde(): Vector3
						local f = math.clamp((os.clock() - sale) / corre, 0, 1)
						return Vfx.suelo(de + d.dir * d.largo * f)
					end
					local alto = 9 + (4 - i) * 1.1 + azar:NextNumber(-0.5, 0.5) + d.rework * 0.4
					Vfx.dibujo(E.toca(i).nombre("Ola"), donde(), alto, corre + 0.14, { pie = true, espejo = lado > 0, cabe = 0.6, brillo = E.brillo, sigue = donde })
				end
			end
			for i = 1, 5 do -- la nube de nieve que van dejando
				local va = d.pos + d.dir * d.largo * (i - 0.5) / 5
				for lado = -1, 1, 2 do
					E.bocanadas(Vfx.suelo(va + costado * lado * d.radio * 0.95) + ARRIBA * 3, ARRIBA + costado * lado * 0.5 - d.dir * 0.4, 4, 16, 50, 5, 0.75)
				end
				sacudir(0.1, va)
				task.wait(0.17 / 5)
			end
			task.wait(0.06)
			local s = Vfx.suelo(fin)
			Vfx.crater(s, d.radio * 0.9, AMBAR, HONDO, 0.9)
			E.golpe(s + d.dir * d.radio * 0.9 + ARRIBA * 5, d.radio * 1.5, 0.7, 0) -- por delante: no te tapa
			E.huella(s, d.radio * 0.8, 2.4)
			E.onda(s, d.radio * 1.4, 0.55)
			E.brasas(s + ARRIBA * 2, d.radio, 10, 1.3, d.color2)
			E.muralla(s, d.dir, d.radio * 1.25, 11 + d.rework * 1.5, 4, 0.8, 0.1)
			nieve(s + ARRIBA * 2, ARRIBA + d.dir, 8, 34, 3.4)
			if d.rework >= 2 then
				eco().E.anillo(s, d.radio * 1.9, 0.5)
				eco().E.muralla(s, -d.dir, d.radio * 1.1, 8, 2, 0.7, 0.1)
			end
			sonido("golpazo", fin, 0.8, 1.2)
			sonido("rocas", fin, 0.8, 1)
			sacudir(0.6, fin)
		end,
		-- Furia del gigante: el coloso se levanta detrás del blanco, sube los dos puños y los deja caer
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.punto), d.radio
			local PEGA = 0.9
			local k0 = 3.1 + math.min(2, d.rework) * 0.05
			Cine.oscurecer(s, NOCHE, 2.3, d.ajena)
			E.aura(d, 10, 0.8)
			E.sello(s, 3, r * 0.95, PEGA + 0.5, 1.2)
			sonido("raspar", s, 0.6, 1)
			sonido("rocas", s, 0.6, 1)
			-- donde se planta: sus puños caen justo en el blanco
			local ALCANCE = 8.2 -- studs por delante de su cintura donde pegan los puños, a tamaño 1
			local foro = Vfx.foro(d, Vfx.suelo(s + d.dir * ALCANCE * k0), 12 * k0, { detras = 16, ancho = 14, cima = 16 * k0 })
			local k = k0 * foro.k
			local pie, fondo = foro.pie, foro.dir
			local blanco = if foro.ajeno then Vfx.suelo(pie - fondo * ALCANCE * k) else s
			E.huella(pie, 7 * k, 2.2)
			E.muralla(pie, fondo, 9 * k, 5 * k, 4, 1.1, 0.2)
			nieve(pie + ARRIBA * 3, ARRIBA, 6, 30, 4)
			Dibujo.espera(0.21, function() -- quien ataca choca los puños
				local c = Vfx.centroDe(d) + d.dir * 1.4 + ARRIBA * 0.6
				Vfx.fogonazo(c, 5, AMBAR, 0.22)
				Vfx.chispas(c, ARRIBA, 6, 30, 80, AMBAR, d.color2)
				sonido("golpe", c, 1.3, 0.7)
			end)
			local total = PEGA + 0.95
			if Vfx.hay("ColosoBusto") then
				local suyo = coloso(yo)
				Vfx.alumbra(pie + ARRIBA * 9 * k - fondo * 9 * k, 26 * k, NIEVE, 5, total - 0.2) -- luz fría por delante: de noche se le ven las juntas
				Vfx.alumbra(pie + ARRIBA * 1.5 * k - fondo * 5 * k, 12 * k, AMBAR, 3, total - 0.2)
				durante(total, function(f)
					local t = f * total
					if f >= 1 then
						suyo.quitar()
						return
					end
					local sale = 1 - (1 - math.min(1, t / 0.34)) ^ 3
					local sube = suave((t - 0.2) / 0.5) -- los puños suben despacio…
					local une = suave((t - 0.36) / 0.14) -- …y se juntan en cuanto dejan el piso
					local cae = math.clamp((t - PEGA + 0.12) / 0.12, 0, 1) ^ 2.2 -- …y caen de golpe
					local queda = math.clamp((t - PEGA) / 0.25, 0, 1)
					local rompe = math.clamp((t - PEGA - 0.3) / 0.6, 0, 1)
					local respira = math.sin(t * 7) * 0.012 * (1 - cae)
					local echa = math.rad(mezclar(mezclar(4, -9, sube), 17, cae)) -- se echa atrás al subir y se viene encima al pegar
					local alto = (-11.5 * (1 - sale) + respira * 10 - 0.5 * queda * (1 - rompe) - 7 * rompe * rompe) * k
					local cintura = CFrame.lookAlong(pie + ARRIBA * alto + fondo * math.sin(t * 46) * 0.25 * queda * (1 - queda), -fondo) * A(-echa, 0, 0)
					suyo.poner({
						cintura = cintura, k = k * (1 + respira),
						brazo = mezclar(mezclar(22, 152, sube), 52, cae),
						mano = mezclar(mezclar(48, 176, sube), 84, cae),
						abre = mezclar(mezclar(4, -10, une), -15, cae),
						junta = mezclar(mezclar(0, 58, une), 50, cae),
						suelta = rompe,
					})
				end)
			else
				Vfx.dibujo(E.nombre("Choque"), blanco + ARRIBA * 9, 30, PEGA / 0.22, { z = -2, brillo = E.brillo })
			end
			task.wait(PEGA)
			-- el golpe
			Cine.fogonazo(NOCHE, 0.16, d, s)
			E.estalla(s, r * 0.85, d.color, d.color2, 1)
			E.huella(s, r, 2.8)
			Vfx.crater(s, r * 0.7, AMBAR, HONDO, 1.2)
			Vfx.piso("FxGrietas", s, r * 0.4, r, 1.3, AMBAR, { entra = 0.1, brillo = 2.8, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
			local costado = V(-fondo.Z, 0, fondo.X)
			for lado = -1, 1, 2 do -- el muro de nieve, hacia los lados
				for i = 1, 3 do
					local q = Vfx.suelo(s + costado * lado * r * (0.35 + 0.3 * i) + fondo * azar:NextNumber(-3, 3))
					Dibujo.espera(0.04 * i, function()
						E.toca(i).brote(q, (15 - 2.5 * i) * (1 + d.rework * 0.08), 0.8, 0.5)
						nieve(q + ARRIBA * 3, ARRIBA + costado * lado, 3, 36, 4)
					end)
				end
			end
			if foro.ajeno then -- se vio pegar junto a quien ataca: su reventón allá
				E.golpe(blanco + ARRIBA * 5, 20 * foro.k, 0.7, 1)
			end
			E.brasas(s + ARRIBA * 2, r, 16, 1.5, AMBAR)
			Vfx.alumbra(s + ARRIBA * 6, 44, AMBAR, 3.4, 0.7)
			sonido("golpazo", s, 0.7, 1.4)
			sonido("rocas", s, 0.7, 1.2)
			sacudir(1.1, s)
			if d.rework >= 2 then -- despierta: el piso contesta en el otro color
				task.wait(0.16)
				eco().E.onda(s, r * 1.7, 0.6)
				eco().E.muralla(s, d.dir, r * 0.95, 12, 5, 0.9, 0.1)
				sacudir(0.5, s)
			end
			task.wait(0.34)
			if Vfx.hay("ColosoBusto") then -- se desmorona
				local arriba = pie + ARRIBA * 7 * k
				E.golpe(arriba, 13 * k, 0.7, 1)
				nieve(arriba, ARRIBA, 8, 30, 4.5)
				Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, arriba, 10, 11 * k, 1.5, 0.9, { tinte = PIEDRA })
				sonido("rocas", pie, 0.75, 0.9)
			end
		end,
	}

	-- Cuarto golpe seguido: los dos puños juntos y el piso se parte
	function Punos.cierre(d: Vfx.Datos)
		local c = Vfx.centroDe(d)
		local r = math.clamp(d.alcance * 1.1, 9, 15)
		local p, s = c + d.dir * r * 0.8, Vfx.suelo(c + d.dir * r * 0.75)
		task.wait(0.07)
		E.onda(s, r * 1.1, 0.45)
		E.huella(s, 6.5, 1.6)
		for lado = -1, 1, 2 do
			local q = s + V(-d.dir.Z, 0, d.dir.X) * lado * r * 0.45 + d.dir * 2
			E.toca(if lado < 0 then 1 else 2).brote(q, 8 + d.rework, 0.6, 0.4)
		end
		Vfx.piso("FxGrietas", s, 2, r * 0.9, 0.9, AMBAR, { entra = 0.08, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = azar:NextNumber(0, 6) })
		if d.rework > 0 then
			eco().E.anillo(s, r * 1.2, 0.5)
		end
		nieve(p, ARRIBA + d.dir * 0.5, 6, 26, 2.8)
		sonido("golpazo", p, 1.1, 0.8)
		sonido("rocas", p, 1.1, 0.7)
		sacudir(0.4, p)
	end

	-- Remate: un puño gigante cae del cielo sobre el vencido y lo hunde; queda su huella con el corazón encendido
	function Punos.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.3 else 0.5
		E.sello(s, 3, 11, cuando + 1.2, 1)
		sonido("viento", p, 0.6, 0.8)
		Dibujo.espera(cuando - 0.2, puno, s + ARRIBA * 40 - dir * 4, s + ARRIBA * 4.4, 2, 0.2, 0.55, nil, -dir, -25)
		task.wait(cuando)
		Cine.fogonazo(NIEVE, 0.12, de, p)
		E.golpe(s + ARRIBA * 5, 22, 0.7, 2)
		E.onda(s, 17, 0.6)
		E.huella(s, 10, 2.4)
		E.muralla(s, dir, 11, 11, 5, 0.9, 0.1)
		Vfx.crater(s, 8, AMBAR, HONDO, 1)
		Vfx.piso("FxSelloPunos", s + ARRIBA * 0.9, 6, 11, 2, AMBAR, { entra = 0.1, brillo = 3, alfa = { 0, 0, 0, 0.3, 1 } }) -- el corazón, encendido en la huella
		E.brasas(s + ARRIBA * 2, 11, 12, 1.4, c2)
		nieve(s + ARRIBA * 2, ARRIBA, 8, 34, 3.6)
		Vfx.chispas(s + ARRIBA * 2, ARRIBA, 10, 60, 80, AMBAR, c2)
		Vfx.alumbra(s + ARRIBA * 7, 40, AMBAR, 3.6, 0.7)
		sonido("golpazo", s, 0.75, 1.4)
		sonido("rocas", s, 0.8, 1.1)
		sacudir(0.9, s)
		local _ = c1
	end

	Punos.estampas = E
	return Punos
end
