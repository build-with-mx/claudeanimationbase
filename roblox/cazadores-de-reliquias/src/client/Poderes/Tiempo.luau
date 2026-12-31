--!strict
-- Tiempo: no truena, para el mundo. La aguja que deja su pasado atrás, el reloj de arena que se voltea, el paso entre dos segundos y la
-- Tortuga del Tiempo, que detiene su reloj y deja caer las patas. En todo, algo se queda quieto en el aire un instante y luego cae de golpe.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local rad = math.rad

type Lado = { E: Estampas.Juego, luz: Color3 }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

local function suave(a: number, b: number, x: number): number
	local f = math.clamp((x - a) / (b - a), 0, 1)
	return f * f * (3 - 2 * f)
end

-- `otro`: con su segundo color, el del Rework II (sus estampas las pinta modelos/despierta.py). `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	local ARENA, CLARA = tono(rgb(255, 176, 140), rgb(122, 118, 255)), tono(rgb(255, 236, 214), rgb(214, 212, 255))
	local HORA, HONDO = tono(rgb(142, 138, 255), rgb(255, 226, 160)), tono(rgb(96, 50, 84), rgb(26, 24, 96))
	local BRONCE = tono(rgb(255, 196, 96), rgb(196, 204, 255))
	local TINTE = tono(rgb(255, 255, 255), rgb(190, 196, 255)) -- a medianoche el bronce se vuelve plata azul
	local VELO = tono(rgb(84, 78, 210), rgb(52, 64, 176)) -- el caparazón: azul noche, que no se lave
	local MADERA = tono(rgb(236, 128, 76), rgb(96, 104, 226))
	local TIBIA = tono(rgb(255, 206, 160), rgb(206, 212, 255))
	local NOCHE = tono(rgb(150, 140, 190), rgb(190, 170, 140))

	local E = Estampas.de("Tiempo", { luz = ARENA, vivo = CLARA, hondo = HONDO, sube = 3, brillo = 1, derecho = true }, otro, mezcla)
	local yo: Lado = { E = E, luz = HORA }
	if not mezcla then
		lados[otro] = yo
	end
	local function eco(): Lado
		return lados[not otro]
	end
	-- Lo esculpido, con un velo apenas: que se vea el bronce.
	local function pieza(nombre: string, claro: number?, velo: Color3?): { Vfx.Trozo }
		return Vfx.cuerpo(nombre, CLARA, TINTE, velo or BRONCE, claro or 0.86)
	end
	-- Una carátula de frente cuya aguja da su salto justo en `tic` (segundos desde ahora). Dura hasta deshacerse en arena.
	local function caratula(juego: Estampas.Juego, pos: Vector3, tam: number, tic: number, z: number?, cabe: number?)
		Vfx.dibujo(juego.nombre("Tic"), pos, tam, math.max(0.2, tic / 0.37), { z = z or 0.5, brillo = juego.brillo, cabe = cabe or 1 })
	end
	-- Arena que sube, se queda colgada y cae de golpe en `cae` (segundos desde ahora).
	local function colgada(juego: Estampas.Juego, pie: Vector3, alto: number, cae: number)
		Vfx.dibujo(juego.nombre("Brota"), pie + ARRIBA * 0.2, alto, math.max(0.3, cae / 0.72), { pie = true, brillo = juego.brillo, espejo = azar:NextNumber() < 0.5 })
	end
	-- Un engrane que sube girando a saltos, se traba, se queda colgado y en `cae` se desploma.
	local function engrane(pie: Vector3, alto: number, k: number, sube: number, cae: number, mira: Vector3)
		if not Vfx.hay("Engrane") then
			return
		end
		local total = cae + 0.16
		local giro = azar:NextNumber(0, 6)
		Vfx.mueve("Engrane", total, function(f)
			local s = f * total
			local arriba = alto * (1 - (1 - math.min(1, s / sube)) ^ 3)
			local baja = math.max(0, s - cae) / 0.16
			local paso = math.floor(math.min(s, sube + 0.12) * 9) / 9 * 5 -- a saltos, hasta que se traba
			-- de canto, con la cara hacia quien mira
			return CFrame.lookAlong(pie + ARRIBA * (0.4 + arriba * (1 - baja * baja)), mira) * A(rad(90), 0, 0) * A(0, giro + paso, 0), k * math.min(1, s * 8 + 0.1)
		end, { color = CLARA, tinte = TINTE, velo = BRONCE, claro = 0.86 })
	end
	-- Arena que revienta y cae.
	local function arena(p: Vector3, n: number, radio: number)
		Vfx.motas("FxCuadritos", CFrame.new(p), { n = n, color = ARENA, color2 = CLARA, area = V(radio * 0.5, 1, radio * 0.5), tam = { 0.9, 0.7, 0 }, vida = { 0.5, 1 }, vel = { radio * 0.5, radio * 1.6 }, abre = 180, sube = radio * 0.4, cae = 40, freno = 1.5, brillo = 1.5, suma = 0.3 })
	end

	-- La tortuga, pieza por pieza. `pata`: 0 = apoyadas, 115 = arriba; `larga` y `corta`: grados de cada manecilla (0 = las doce).
	type Tortuga = { poner: (cuerpo: CFrame, k: number, pata: number, larga: number, corta: number, cuello: number) -> (), quitar: () -> () }
	local function tortuga(): Tortuga
		local cuerpo, cabeza = pieza("TortugaCuerpo", 0.92, VELO), pieza("TortugaCabeza", 0.92, VELO)
		local patas = { pieza("TortugaPata", 0.92, VELO), pieza("TortugaPata", 0.92, VELO) }
		local larga, corta = pieza("ManecillaLarga", 0.78, ARENA), pieza("ManecillaCorta", 0.78, ARENA)
		local todas = { cuerpo, cabeza, patas[1], patas[2], larga, corta }
		return {
			poner = function(cf: CFrame, k: number, pata: number, gl: number, gc: number, cuello: number)
				local e = Vector3.one * k
				Vfx.colocar(cuerpo, cf, e)
				Vfx.colocar(cabeza, cf * CFrame.new(0, 1.25 * k, (-4.9 - cuello) * k), e * 1.35) -- la cara, grande y adelante: que se lea a la primera
				for i, x in patas do
					Vfx.colocar(x, cf * CFrame.new((if i == 1 then -5.5 else 5.5) * k, 1.5 * k, -2.5 * k) * A(rad(pata), 0, 0), e)
				end
				Vfx.colocar(larga, cf * CFrame.new(0, 6.5 * k, -4.75 * k) * A(0, 0, -rad(gl)), e)
				Vfx.colocar(corta, cf * CFrame.new(0, 6.5 * k, -5.01 * k) * A(0, 0, -rad(gc)), e)
			end,
			quitar = function()
				for _, x in todas do
					Vfx.quita(x)
				end
			end,
		}
	end
	-- El reloj de arena gigante que se voltea: `vueltas` medias vueltas, cada una en su momento (`cuando`), en 0.22 s.
	local function reloj(centro: Vector3, mira: Vector3, k: number, total: number, cuando: { number }, acaba: (() -> ())?)
		if not Vfx.hay("RelojArena") then
			return
		end
		Vfx.alumbra(centro - mira * k * 5, k * 12, TIBIA, 0.9, total)
		Vfx.mueve("RelojArena", total, function(f)
			local s = f * total
			local giro, late = 0, 0
			for _, c in cuando do
				giro += suave(c - 0.14, c + 0.08, s) * 180
				late += math.max(0, 1 - math.abs(s - c - 0.08) / 0.1) -- al acabar de voltearse, un rebote
			end
			local nace = math.min(1, s / 0.12, (total - s) / 0.15)
			-- gira de frente a quien ataca, como las manos de su postura
			return CFrame.lookAlong(centro + ARRIBA * (math.sin(s * 3) * 0.3 - late * 0.5), -mira) * A(0, 0, rad(giro)), k * math.max(0.05, nace) * (1 + late * 0.08)
		end, { color = ARENA, tinte = tono(rgb(255, 216, 190), TINTE), velo = MADERA, claro = 0.93, acaba = acaba }) -- teñido: que la madera no se lave con el sol
	end

	local Tiempo = {}
	Tiempo.usa = { kits = { "Armas4", "PoderTiempo" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Tic") }
	table.move({ "FxCuadritos" }, 1, 1, #Tiempo.usa.dibujos + 1, Tiempo.usa.dibujos)

	Tiempo.ataques = {
		-- Segundero: la suelta con un tic
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			E.gesto(d)
			Vfx.halo(p, 6, HORA, 0.2, 1)
			Vfx.aro(p, d.dir, 2.4 + d.rework * 0.6, d.color, 0.24)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 14, 30, 2, 0.6)
			sonido("chasquido", d.pos, 1.5, 0.6)
		end,
		-- Arenas lentas: un reloj de arena gigante flota enfrente y se voltea junto con las manos; en cada golpe la arena corre por el
		-- piso hasta el radio, y los granos y tres engranes se quedan colgados por todo el círculo hasta que, al final, caen de golpe
		function(d: Vfx.Datos)
			local s, r = Vfx.suelo(d.pos), d.radio
			local golpes = { 0.3, 0.7, 1.1 }
			local caen = 1.3
			E.sello(s, 2, r * 0.36, caen + 0.2, 0.6)
			local foro = Vfx.foro(d, Vfx.suelo(d.pos + d.dir * 15), 18, { ancho = 6 }) -- a quien se lo echan le quedaría encima: a él le sale detrás de quien ataca
			reloj(foro.pie + ARRIBA * 11.5 * foro.k, foro.dir, (1.35 + d.rework * 0.08) * foro.k, caen + 0.12, golpes)
			sonido("raspar", s, 1.1, 0.9)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local giro = azar:NextNumber(0, 6)
			local antes = 0
			for i, cuando in golpes do
				task.wait(cuando - 0.27 - antes)
				local juego = if i == 2 then E.toca(2) else E
				juego.onda(s, r, 0.27) -- llega al borde justo en el golpe
				task.wait(0.27)
				antes = cuando
				sonido("alreves", s, 1 + i * 0.12, 0.7)
				sonido("soplo", s, 0.7, 0.6)
				sacudir(0.25, s)
				-- lo que se queda colgado: más cada vez
				for j = 1, 4 do
					local a = giro + (i * 0.37 + j / 4) * math.pi * 2
					local donde = Vfx.suelo(s + V(math.cos(a), 0, math.sin(a)) * r * (0.5 + 0.14 * i + 0.06 * j))
					if ((donde - s):Dot(d.dir) > -r * 0.35 or j % 2 == 0) and not Vfx.estorba(donde) then -- pocas entre la cámara y quien ataca
						colgada(E.toca(i + j), donde, 8 + i * 1.5 + d.rework, caen - cuando)
					end
				end
				engrane(Vfx.suelo(s + d.dir * r * (0.35 + 0.15 * i) + costado * (i - 2) * r * 0.62), 5 + i * 1.6, 1.1 + d.rework * 0.1, 0.2, caen - cuando, -d.dir)
				if d.rework >= 2 then
					eco().E.anillo(s, r * (0.5 + i * 0.16), 0.5)
				end
			end
			task.wait(caen - antes)
			-- todo cae de golpe
			E.huella(s, r * 0.8, 1.6)
			E.anillo(s, r, 0.35)
			arena(s + ARRIBA, 14 + d.rework * 4, r * 0.8)
			sonido("losa", s, 1.1, 0.9)
			sacudir(0.5, s)
		end,
		-- Segundo robado: se mete entre dos segundos. En el carril quedan sus pasados, quietos, con una fila de carátulas y un hilo de luz;
		-- luego corren a alcanzarlo y, cuando se funden con él, todo hace «tic» y revienta en arena
		function(d: Vfx.Datos)
			local de = Vfx.suelo(d.pos)
			local fin = Vfx.suelo(d.pos + d.dir * d.largo)
			local corre, suelta, tic = 0.25, 0.45, 0.7 -- lo que dura la embestida, cuándo arrancan sus pasados y cuándo lo alcanzan
			local PASOS = { 0.6, 0.79, 0.98 }
			local costado = V(-d.dir.Z, 0, d.dir.X)
			sonido("alreves", de, 1.4, 0.7)
			E.onda(de, 7, 0.3)
			Vfx.raya("FxRaya", de + ARRIBA * 3, fin + ARRIBA * 3, 1.3, HORA, tic, { entra = corre, w0 = 1, brillo = 2.2 })
			for i, cuando in { 0.03, 0.09, 0.15, 0.21 } do
				Dibujo.espera(cuando, function()
					local nace = Vfx.centroDe(d)
					local lado = costado * (if i % 2 == 0 then 2.5 else -2.5)
					local dura = tic - cuando
					local color = if otro then ARENA else HORA -- siempre violeta: en color arena parecía piel
					-- quieto hasta que se suelta el segundo (el último, a un lado: atrás taparía a quien ataca); entonces corre, cada vez más
					-- rápido, por un lado de la cámara, y se funde con él
					Vfx.pasado(d.quien, if d.rework >= 2 and i == 2 then eco().luz else color, dura, function(f)
						local s = cuando + f * dura
						local e = math.clamp((s - suelta) / (tic - suelta), 0, 1)
						local va = (Vfx.centroDe(d) - nace) * e * e + lado * (if i == 4 then 1.6 * (1 - e) else math.sin(math.pi * e) ^ 0.7)
						return va, if e > 0 then 0.25 + 0.5 * math.max(0, e - 0.8) / 0.2 else 1 - 0.55 * math.min(1, f * dura / 0.05)
					end)
				end)
			end
			for i, f in PASOS do -- las carátulas, arriba del carril: se paran cuando pasa
				Dibujo.espera(f * corre, function()
					local juego = if d.rework >= 2 and i == 2 then eco().E else E.toca(i)
					caratula(juego, Vfx.suelo(de:Lerp(fin, f) + costado * (if i % 2 == 0 then 6.5 else -6.5)) + ARRIBA * 7.5, 6 + d.rework * 0.5, tic - f * corre, 0)
				end)
			end
			task.wait(suelta)
			sonido("resorte", de, 0.8, 1.2)
			task.wait(tic - suelta)
			-- tic: lo alcanzan y todo revienta a lo largo del carril
			local aqui = Vfx.centroDe(d)
			Vfx.halo(aqui, 9, CLARA, 0.2, 1.4)
			sonido("chasquido", fin, 0.8, 1.2)
			sonido("campana", fin, 1.3, 0.7)
			for i = 0, 3 do
				local p = Vfx.suelo(de:Lerp(fin, 0.1 + i * 0.25))
				E.toca(i).golpe(p + ARRIBA * 3.5, 11 + d.rework * 1.5, 0.5, 1)
				E.huella(p, d.radio * 0.8, 1.2)
				colgada(E.toca(i + 1), Vfx.suelo(p + costado * (if i % 2 == 0 then 4 else -4)), 7, 0.4)
				arena(p + ARRIBA * 3, 4, 5)
			end
			sacudir(0.5, fin)
		end,
		-- Hora detenida: se hace de noche, la tortuga sale de la arena detrás del blanco, se levanta mientras las manecillas de su caparazón
		-- corren cada vez más despacio, se paran en las doce, todo calla y deja caer las patas; el golpe se queda quieto y luego revienta
		function(d: Vfx.Datos)
			local blanco = Vfx.suelo(d.punto)
			local para, cae, revienta = 0.8, 0.95, 1.3
			Cine.oscurecer(blanco, NOCHE, 2.6, d.ajena)
			E.aura(d, 11, 0.8)
			E.sello(blanco, 2, d.radio, revienta + 0.1, 0.5)
			sonido("raspar", blanco, 0.9, 1.3)
			sonido("hondo", blanco, 1, 0.9)
			local foro = Vfx.foro(d, blanco, 44, { fondo = 14, ancho = 17, cima = 28 }) -- parada mide más de cuarenta, pero va medio hundida
			local centro = if foro.ajeno then foro.pie else blanco -- donde se ve el golpe
			local k = (2.7 + d.rework * 0.1) * foro.k
			local lado = V(-foro.dir.Z, 0, foro.dir.X)
			local pie = Vfx.suelo(foro.pie + foro.dir * k * 4.2)
			local base = CFrame.lookAlong(pie, -foro.dir) * A(0, rad(19), 0) -- de tres cuartos, con la cara hacia quien ataca
			local ALTO = 2.8 -- va medio hundida en su médano: que no se salga de la pantalla por arriba
			local hay = Vfx.hay("TortugaCuerpo") and Vfx.hay("TortugaPata")
			if hay then
				local x = tortuga()
				local total = revienta + 0.6
				Vfx.alumbra(pie - foro.dir * k * 10 + ARRIBA * k * 7, k * 20, TIBIA, 1.1, total)
				durante(total, function(f)
					if f >= 1 then
						x.quitar()
						return
					end
					local s = f * total
					local hunde = 1 - suave(revienta + 0.2, total, s)
					local sale = suave(0, 0.32, s) * hunde -- sale del médano y al final se hunde, achicándose
					local alza = suave(0.28, 0.62, s) * (1 - suave(cae - 0.07, cae, s)) -- se para sobre las de atrás… y se deja caer
					local corre = 1 - (1 - math.min(1, s / para)) ^ 2.6 -- las manecillas: locas y cada vez más despacio, hasta las doce
					local golpe = math.max(0, 1 - math.abs(s - cae - 0.03) / 0.07)
					local parpadea = math.max(0, 1 - math.abs(s - revienta - 0.12) / 0.1)
					local cf = base * CFrame.new(0, (ALTO * sale - 9 * (1 - sale) + alza * 0.5 - golpe * 0.5) * k, 0) * A(rad(-9 * alza), 0, 0) -- se inclina hacia quien mira: que el reloj se vea
					x.poner(cf, k * (0.25 + 0.75 * hunde), 30 + 85 * alza, 360 * 6 * corre, 360 * 2 * corre, 0.2 * alza - 0.5 * parpadea)
				end)
			else -- sin la escultura: su reloj, de frente y enorme
				caratula(E, pie + ARRIBA * 15, 26, para, 0, 1.2)
			end
			-- el médano del que sale
			for i = -2, 2 do
				colgada(E.toca(i), Vfx.suelo(pie + lado * i * k * 3.4 - foro.dir * (2 - math.abs(i)) * 2), (9 + (2 - math.abs(i)) * 3) * foro.k, cae)
			end
			task.wait(0.3)
			sonido("carillon", blanco, 1.2, 0.7)
			-- la arena y los engranes que se quedan colgados sobre el blanco mientras corre el reloj
			local giro = azar:NextNumber(0, 6)
			local LADOS = { [2] = -1.05, [4] = -0.6, [6] = 1.3 } -- los engranes, a los lados: que no le tapen la cara
			for i = 1, 6 do
				local a = giro + i / 6 * math.pi * 2
				local p = Vfx.suelo(centro + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.8 * foro.k)
				if not Vfx.estorba(p) then
					colgada(E.toca(i), p, (8 + i % 3 * 2 + d.rework) * foro.k, cae - 0.3)
				end
				if LADOS[i] then
					engrane(Vfx.suelo(centro + (lado * LADOS[i] * d.radio + foro.dir * 3) * foro.k), (9 + i) * foro.k, 1.3 * foro.k, 0.3, cae - 0.3, -foro.dir)
				end
			end
			if d.rework >= 2 then -- despierta: dos carátulas del otro color marcan el mismo segundo
				for i = -1, 1, 2 do
					caratula(eco().E, centro + lado * i * d.radio * 1.2 * foro.k + ARRIBA * 9, 11 * foro.k, para - 0.3, 0)
				end
			end
			task.wait(para - 0.3)
			sonido("chasquido", blanco, 0.7, 1.4) -- las doce: silencio
			task.wait(cae - para)
			-- caen las patas
			Cine.fogonazo(NOCHE, 0.14, d, blanco)
			E.onda(blanco, d.radio, 0.3)
			E.huella(blanco, d.radio * 0.9, 2)
			for i = 1, 8 do -- la ola de arena, hasta el radio: se levanta y se queda quieta hasta que todo revienta
				local a = giro + i / 8 * math.pi * 2
				local p = Vfx.suelo(centro + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.9 * foro.k)
				if not Vfx.estorba(p) then
					colgada(E.toca(i), p, 10 * foro.k, revienta - cae)
				end
			end
			sonido("campanada", blanco, 1, 1.3)
			sonido("golpazo", blanco, 0.75, 1.3)
			sacudir(1.1, blanco)
			task.wait(revienta - cae)
			-- todo quedó quieto… y revienta
			-- su propia carátula destella y de ella salen las doce agujas, como las horas; abajo, sobre el blanco, el reventón y la ola de arena
			local reloj = base * CFrame.new(0, (ALTO + 6.5) * k, -5.4 * k)
			local medio = centro + ARRIBA * 7 * foro.k
			Vfx.halo(reloj.Position, 16 * k, CLARA, 0.3, 1.6)
			Vfx.aro(reloj.Position, reloj.LookVector, 4.2 * k, CLARA, 0.4)
			if hay and Vfx.hay("AgujaTiempo") then
				local vuelo = 0.55
				for i = 1, 12 do
					local a = i / 12 * math.pi * 2
					local fuera = reloj.RightVector * math.sin(a) + reloj.UpVector * math.cos(a)
					Vfx.mueve("AgujaTiempo", vuelo, function(f)
						local lejos = (3.9 + 2.5 * f + 26 * f * f) * k
						return CFrame.lookAlong(reloj.Position + fuera * lejos, fuera, reloj.LookVector), (2.6 + d.rework * 0.2) * foro.k * math.min(1, f * 10 + 0.3, (1 - f) * 5)
					end, { color = CLARA, tinte = TINTE, velo = if i % 3 == 0 then HORA else ARENA, claro = 0.6 })
				end
			end
			Vfx.dibujo(E.nombre("Estalla"), medio, 23 * foro.k, 0.9, { z = 3, brillo = E.brillo })
			E.huella(blanco, d.radio * 0.95, 2.6)
			E.onda(blanco, d.radio * 1.5, 0.6)
			E.brasas(blanco + ARRIBA * 2, d.radio * 1.4, 16, 1.5, CLARA)
			for i = 1, 10 do -- la ola de arena que se va, hasta más allá del radio
				local a = giro + (i + 0.5) / 10 * math.pi * 2
				local p = Vfx.suelo(centro + V(math.cos(a), 0, math.sin(a)) * d.radio * 1.25 * foro.k)
				if not Vfx.estorba(p) then
					colgada(E.toca(i), p, 8 * foro.k, 0.3)
				end
			end
			if Vfx.hay("Engrane") then
				Vfx.vuelan({ "Engrane" }, medio, 5 + d.rework * 2, d.radio * 1.4, 1.2, 1.1, { color = CLARA, tinte = TINTE, cae = 40 })
			end
			arena(medio, 30, d.radio * 1.5)
			E.quedan(blanco, d.radio * 0.8, 4 + d.rework, 1.5)
			sonido("campana", blanco, 1.2, 1)
			sonido("hielo", blanco, 0.9, 1.1)
			sonido("explosion", blanco, 0.8, 1.2)
			sacudir(0.8, blanco)
			if d.rework >= 2 then
				eco().E.onda(blanco, d.radio * 1.8, 0.7)
			end
		end,
	}

	-- Corte de minutero: un pedazo de carátula que barre
	function Tiempo.cerca(d: Vfx.Datos)
		task.wait(0.06)
		local r, c = d.alcance * 0.95, Vfx.centroDe(d)
		E.tajo(d, Vfx.otroLado(d), r, if d.combo == 3 then 66 else 18, 0.42)
		local p = c + d.dir * r * 0.9
		E.golpe(p, 10 + d.rework * 1.2, 0.45, 0)
		arena(p, 3 + d.rework, 4)
		if d.combo == 3 then
			E.columna(Vfx.suelo(p), 8 + d.rework, 0.7)
		end
		E.huella(Vfx.suelo(p), 4, 1.1)
		sonido("tajo", c, 1.2, 0.8)
	end

	-- El cuarto golpe seguido: doce agujas se abren en abanico como las horas, se quedan quietas un instante y salen disparadas
	function Tiempo.cierre(d: Vfx.Datos)
		local p = Vfx.suelo(d.punto)
		local centro = p + ARRIBA * 6
		local lado = V(-d.dir.Z, 0, d.dir.X)
		local quieta, total = 0.3, 0.52
		E.onda(p, 11, 0.4)
		caratula(E, centro, 9, quieta, -0.5)
		if Vfx.hay("AgujaTiempo") then
			for i = 1, 12 do
				local a = i / 12 * math.pi * 2
				local fuera = lado * math.sin(a) + ARRIBA * math.cos(a)
				Vfx.mueve("AgujaTiempo", total, function(f)
					local s = f * total
					local lejos = 3.2 * (1 - (1 - math.min(1, s / 0.12)) ^ 3) + math.max(0, s - quieta) ^ 2 * 200
					return CFrame.lookAlong(centro + fuera * lejos, fuera, -d.dir), (1.5 + d.rework * 0.15) * math.min(1, s * 14 + 0.1)
				end, { color = CLARA, tinte = TINTE, velo = if i % 3 == 0 then HORA else BRONCE, claro = 0.7 })
			end
		end
		task.wait(quieta)
		E.golpe(centro, 17 + d.rework * 1.5, 0.6, 1)
		E.huella(p, 6, 1.5)
		arena(centro, 8 + d.rework * 2, 9)
		sonido("campana", p, 1.3, 0.9)
		sacudir(0.5, p)
	end

	function Tiempo.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
		local s = Vfx.suelo(pos)
		if grande then
			E.estalla(s, radio * 1.2, c1, CLARA)
			arena(s + ARRIBA * 2, 10, radio * 1.3)
			sonido("hielo", s, 0.8, 1.2)
			sacudir(0.5, pos)
			return
		end
		-- donde pega se abre una carátula chica, su aguja da un tic y revienta en arena
		local m = E.fuerte()
		caratula(E, pos, (7 + radio) * m, 0.14, 1)
		Vfx.halo(pos, (8 + radio) * m, HORA, 0.22, 1)
		sonido("chasquido", pos, 1.3, 0.8)
		Dibujo.espera(0.14, function()
			E.golpe(pos, (15 + radio) * m, 0.5, 1.4)
			E.bocanadas(pos, ARRIBA, 3, 12, 90, 2.2, 0.7)
			arena(pos, 3, 4 * m)
			if pos.Y - s.Y < 7 then
				E.onda(s, (6 + radio) * m, 0.4)
				E.huella(s, (3 + radio * 0.6) * m, 1.1)
			end
			if m > 1 then
				E.columna(s, 9 + radio * 0.6, 0.8)
			end
		end)
	end

	-- Lo que vuela: la aguja de punta, con dos copias suyas atrás, cada una más clara: su propio pasado. El segundo golpe son dos que se
	-- cruzan; el tercero, una grande con un engrane que le da vueltas
	function Tiempo.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, _c2: Color3, combo: number?)
		local golpe = combo or 1
		local k = 0.62 + tam * 0.115 + rework * 0.07
		local g, lleva, suelta = Estampas.guia(p, golpe)
		E.sale(combo)
		local quita = E.vuela(g, 10 * k, 20 + tam * 2, true)
		local gorda = if golpe == 3 then 1.5 else 1
		local agujas: { { Vfx.Trozo } } = {}
		local n = if golpe == 2 then 2 else 1
		for i = 1, n * 3 do -- cada aguja y sus dos pasados
			local pasado = (i - 1) % 3
			agujas[i] = Vfx.cuerpo("AgujaTiempo", CLARA, TINTE, if pasado == 0 then BRONCE else HORA, 0.75 - pasado * 0.22)
		end
		local rueda = if golpe == 3 and Vfx.hay("Engrane") then pieza("Engrane", 0.8) else nil
		Vfx.cola(g, "FxCintaViento", 2.6 * k, c1, HORA, 0.25)
		local camino: { CFrame } = {}
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				local cf = lleva(aqui, avance)
				table.insert(camino, 1, cf)
				camino[10] = nil
				for i, x in agujas do
					local cual, pasado = (i - 1) // 3, (i - 1) % 3
					local atras = camino[math.min(#camino, 1 + pasado * 3)] -- los pasados van donde ella estuvo hace un momento
					local cruza = if n > 1 then math.sin(giro * 5 + cual * math.pi) * 1.5 * k else 0
					Vfx.llevar(x, atras * CFrame.new(cruza, 0, -1.2 * k) * A(0, 0, rad(90)), Vector3.one * 2.9 * k * gorda * (1 - pasado * 0.14))
				end
				if rueda then
					Vfx.llevar(rueda, cf * CFrame.new(0, 0, 0.6 * k) * A(rad(90), 0, 0) * A(0, math.floor(giro * 5) / 5 * 2.4, 0), Vector3.one * 0.95 * k)
				end
			end,
			acaba = function()
				quita()
				suelta()
				for _, x in agujas do
					Vfx.quita(x)
				end
				if rueda then
					Vfx.quita(rueda)
				end
			end,
		}
	end

	-- Remate: un reloj de arena más grande que el vencido se voltea encima de él, la arena se lo traga y revienta
	function Tiempo.remate(p: Vector3, c1: Color3, _: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando = if ya then 0.4 else 0.6
		E.sello(s, 2, 12, 2, 0.5)
		sonido("raspar", p, 1.3, 0.7)
		if not ya then
			reloj(s + ARRIBA * 8.5, dir, 1.75, cuando + 0.22, { cuando - 0.08 })
			colgada(E, s, 13, cuando)
			for i = -1, 1, 2 do
				engrane(Vfx.suelo(s + V(-dir.Z, 0, dir.X) * i * 8), 7 + i, 1.2, 0.2, cuando, -dir)
			end
		end
		task.wait(cuando)
		sonido("campana", s, 1.1, 1)
		E.onda(s, 12, 0.35)
		task.wait(0.2)
		Cine.fogonazo(CLARA, 0.12, de, p)
		E.estalla(s, 11, c1, CLARA, 0.9)
		Vfx.dibujo(E.nombre("Estalla"), s + ARRIBA * 7, 26, 0.9, { z = 2, cabe = 1.2, brillo = E.brillo })
		arena(s + ARRIBA * 5, 22, 13)
		E.onda(s, 18, 0.6)
		E.quedan(s, 10, 4, 1.4)
		sonido("hielo", s, 0.9, 1.1)
		sonido("golpazo", s, 0.8, 1.2)
		sacudir(0.7, s)
	end

	Tiempo.estampas = E
	return Tiempo
end
