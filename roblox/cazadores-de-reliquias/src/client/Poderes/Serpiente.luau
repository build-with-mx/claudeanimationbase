--!strict
-- Serpiente Emplumada: viento con dientes. La que vive en los hombros de quien la trae (Estola) crece y pelea: muerde de lejos, lo lleva
-- parado en su cabeza, y en el último ataque lo sube al cielo y cae con la boca abierta. Su cuerpo va sobre un camino (Sierpe).
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))
local Estampas = require(Cliente:WaitForChild("Estampas"))
local Estola = require(Cliente:WaitForChild("Estola"))
local Sierpe = require(Cliente:WaitForChild("Sierpe"))

local sonido, sacudir, durante = Dibujo.sonidoGolpe, Dibujo.sacudirGolpe, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local TRAMO, COLA, HOCICO = Sierpe.TRAMO, Sierpe.COLA, Sierpe.HOCICO

type Lado = { E: Estampas.Juego, roja: boolean, pluma: Color3, coral: Color3, viento: Color3 }
local lados: { [boolean]: Lado } = {} -- [false] con los colores de siempre, [true] con los del Rework II

-- Un número que va pasando por esos nudos { momento, valor }, suave entre uno y otro.
local function pasa(t: number, nudos: { { number } }): number
	if t <= nudos[1][1] then
		return nudos[1][2]
	end
	for i = 2, #nudos do
		local a, b = nudos[i - 1], nudos[i]
		if t <= b[1] then
			local x = (t - a[1]) / math.max(0.001, b[1] - a[1])
			return a[2] + (b[2] - a[2]) * x * x * (3 - 2 * x)
		end
	end
	return nudos[#nudos][2]
end
local function parte(t: number, desde: number, hasta: number): number -- de 0 a 1 entre esos dos momentos
	return math.clamp((t - desde) / (hasta - desde), 0, 1)
end

-- `otro`: con su segundo color, el del Rework II. `mezcla`: los dos, el Rework I.
return function(otro: boolean, mezcla: boolean)
	local rgb = Color3.fromRGB
	local function tono(siempre: Color3, despierto: Color3): Color3
		return if otro then despierto else siempre
	end
	-- quetzal; despierta, guacamaya
	local PLUMA, CORAL = tono(rgb(46, 214, 220), rgb(255, 96, 66)), tono(rgb(255, 122, 104), rgb(255, 214, 74))
	local VIENTO = tono(rgb(255, 246, 224), rgb(255, 240, 206))
	local HONDO = tono(rgb(16, 70, 110), rgb(110, 20, 44))
	local NOCHE = tono(rgb(206, 160, 176), rgb(150, 170, 206)) -- la noche contraria: que ella resalte

	local E = Estampas.de("Serpiente", { luz = PLUMA, vivo = VIENTO, hondo = HONDO, sube = -5, brillo = 1 }, otro, mezcla)
	local yo: Lado = { E = E, roja = otro, pluma = PLUMA, coral = CORAL, viento = VIENTO }
	if not mezcla then
		lados[otro] = yo
	end
	local function eco(): Lado
		return lados[not otro] or yo
	end

	-- Ella, de cuántos tramos y de qué lado (nil: sus piezas no han llegado).
	local function grande(tramos: number, l: Lado?, claro: number?): Sierpe.Serpiente?
		if not Vfx.hay("SerpienteTramo") then
			return nil
		end
		local x = l or yo
		return Sierpe.nueva({ tramos = tramos, roja = x.roja, velo = if claro then x.pluma else x.viento, claro = claro or 0.95 })
	end
	-- De dónde sale: de la cabeza de la que trae en los hombros, o de encima de ese hombro.
	local function hombro(d: Vfx.Datos, lado: number): Vector3
		local cf = Estola.cabeza(d.quien)
		if cf and lado > 0 then
			return cf.Position
		end
		return Vfx.centroDe(d) + V(-d.dir.Z, 0, d.dir.X) * 1.4 * lado + ARRIBA * 2.2
	end
	-- Plumas sueltas que se quedan meciéndose.
	local function plumas(p: Vector3, radio: number, n: number, t: number)
		E.quedan(p, radio, n, t)
	end
	-- Una cinta de viento por esos puntos.
	local function viento(puntos: { Vector3 }, ancho: number, t: number, entra: number, l: Lado?)
		local x = l or yo
		Vfx.cinta("FxCintaViento", puntos, ancho, x.viento, t, { entra = entra, brillo = 2, color2 = x.pluma })
	end

	local Serpiente = {}
	Serpiente.usa = { kits = { "Armas6", "PoderSerpiente" }, dibujos = E.dibujos("Estalla", "Brota", "Aura", "Queda", "Tajo", "Onda", "Bola", "Sello", "Huella", "Bocanada", "Estela", "Colmillos", "Penacho") }

	Serpiente.ataques = {
		-- Pluma de viento: la suelta con un soplido y ella muerde al aire
		function(d: Vfx.Datos)
			local p = d.pos + d.dir * 3
			Estola.muerde(d.quien)
			E.gesto(d)
			Vfx.aro(p, d.dir, 2.4 + d.rework * 0.6, d.color, 0.24)
			E.bocanadas(p + d.dir, d.dir, 2 + d.rework, 14, 30, 2, 0.6)
			sonido("soplo", d.pos, 1.5, 0.6)
		end,
		-- Mordida relámpago: se le sale del hombro, se abre en arco por un lado y entra de perfil, que se le vea cerrar la boca; luego sigue de
		-- largo y se clava al final del carril. Con el Rework II son dos, una por cada lado
		function(d: Vfx.Datos)
			local PEGA, total = 0.3, 1
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local c = Vfx.centroDe(d)
			local L = d.largo
			local toca = Vfx.primero(d, d.radio)
			local D = if toca then math.clamp((toca - c):Dot(d.dir), 7, L) else L * 0.7 -- sin a quién morder, allá al fondo
			local jefe = toca ~= nil and Vfx.conJefe(toca) -- a ése, más grande y en el pecho
			local k = math.clamp(1.05 + D * 0.03, 1.25, 1.75) * (if jefe then 1.3 else 1) + d.rework * 0.05 -- más grande mientras más lejos muerde
			local afuera, arriba = math.clamp(D * 0.42 + 3.5, 6.5, 13) * (if jefe then 1.3 else 1), if jefe then 4.5 else 0
			Estola.sale(d.quien, total - 0.05)
			local function muerde(lado: number, l: Lado, tarda: number)
				local function en(adelante: number, aUnLado: number, sube: number): Vector3
					return Vfx.suelo(c + d.dir * adelante + costado * aUnLado * lado) + ARRIBA * sube
				end
				local sale = hombro(d, lado)
				local boca = en(D - math.min(3.4, (D - 5) * 0.45), 0, 3.2 + arriba) -- por delante de él: si no, el reventón le taparía la cara
				local nudos = {
					sale - d.dir * 1.4 - ARRIBA * 0.4, sale + d.dir * 2 + costado * lado * 1.8 + ARRIBA * 1.2,
					en(D * 0.38, afuera * 0.8, 5 + arriba * 0.4), en(D * 0.82, afuera, 6 + arriba), en(D + 2.4, afuera * 0.7, 5.4 + arriba), boca, -- el arco, y entra
					en(D + 1.5, -afuera * 0.75, 4), en(math.max(D + 7, (D + L) / 2), -afuera * 0.5, 3), en(math.max(L + 3, D + 15), 0, -4), en(math.max(L + 5, D + 17), 0, -18),
				}
				local camino = Sierpe.traza(nudos, ARRIBA)
				local muerdeEn = Sierpe.cerca(camino, boca) - HOCICO * k * 0.42
				local sierpe = grande(math.clamp(math.ceil(muerdeEn / (TRAMO * k)) + 1, 6, 12), l, 0.88)
				if sierpe then
					local fin = camino.total + sierpe.largo(k)
					local nace = math.max(9, muerdeEn * 0.8) -- delgada junto al hombro, gorda allá: que no se tape ella sola
					durante(total, function(f)
						if f >= 1 then
							sierpe.quitar()
							return
						end
						local t = f * total - tarda
						local s = if t < PEGA then muerdeEn * parte(t, 0.05, PEGA) ^ 1.5
							elseif t < 0.46 then muerdeEn + math.sin((t - PEGA) * 60) * 0.5 -- lo zarandea
							else muerdeEn + (fin - muerdeEn) * parte(t, 0.46, total - 0.06) ^ 1.2
						sierpe.poner(camino, s, k, pasa(t, { { 0.05, 0.1 }, { 0.16, 1 }, { PEGA - 0.04, 1 }, { PEGA, 0 }, { 0.46, 0 }, { 0.58, 0.5 }, { 0.8, 0.2 } }), { nace = nace, delgada = 0.26 })
					end)
				end
				viento({ sale, en(D * 0.4, afuera * 1.1, 4.6), en(D * 0.86, afuera * 1.25, 4.4), en(D + 3, afuera * 0.5, 3.4) }, 3, 0.4, 0.2, l)
			end
			muerde(1, yo, 0)
			if d.rework >= 2 then
				muerde(-1, eco(), 0.05)
			end
			-- el carril que pega: el viento que lo recorre
			viento({ c + d.dir * 3, Vfx.suelo(c + d.dir * L * 0.5) + ARRIBA * 1.6, Vfx.suelo(c + d.dir * L) + ARRIBA * 1.2 }, d.radio * 0.8, 0.4, 0.22)
			sonido("chillido", d.pos, 1.1, 0.7)
			sonido("aleteo", d.pos, 1.2, 0.7)
			local s = Vfx.suelo(c + d.dir * D) + ARRIBA * arriba
			task.wait(PEGA)
			E.golpe(s + ARRIBA * 2.6 + d.dir * 5, 11 + d.rework, 0.42, 0) -- detrás de su cabeza, que se le vea morder
			Vfx.fogonazo(s + ARRIBA * 3, 7, VIENTO, 0.1)
			E.bocanadas(s + ARRIBA * 3, ARRIBA, 4, 20, 120, 2.2, 0.5)
			E.onda(s, 6, 0.4)
			Vfx.chispas(s + ARRIBA * 3, d.dir, 5, 34, 80, CORAL, VIENTO)
			sonido("chasquido", s, 1, 1.2)
			sonido("choque", s, 1.2, 1.1)
			sonido("golpazo", s, 1.2, 0.8)
			sacudir(0.45, s)
			for i = 1, 3 do
				local q = Vfx.suelo(c + d.dir * (L * i / 3.2))
				plumas(q, 5, 2, 0.9)
				E.huella(q, 4, 1.2)
				task.wait(0.08)
			end
			task.wait(0.2)
			local fin = Vfx.suelo(c + d.dir * L)
			E.brote(fin, 9 + d.rework, 0.6, 0.4)
			sonido("derrumbe", fin, 1.4, 0.5)
		end,
		-- Montar el viento: lo lleva parado en su cabeza como quien corre una ola; al frenar lo avienta y ella sigue de largo
		function(d: Vfx.Datos)
			local costado = V(-d.dir.Z, 0, d.dir.X)
			local corre, total = 0.27, 0.95
			local k = 0.95 + d.rework * 0.03
			local s0 = Vfx.suelo(Vfx.centroDe(d))
			local sierpe = grande(5)
			Estola.sale(d.quien, total - 0.1)
			if sierpe then
				local atras = 2.4 * k -- la nuca va detrás de los pies: los trae en la frente
				local camino = Sierpe.traza({ s0 - d.dir * 11 - ARRIBA * 6, s0 - d.dir * 7 - ARRIBA * 1.4, s0 - d.dir * (atras + 0.8) + ARRIBA * 0.5, s0 - d.dir * atras + ARRIBA * 0.6 }, ARRIBA)
				local desde: number? = nil
				durante(total, function(f)
					local t = f * total
					if f >= 1 then
						sierpe.quitar()
						return
					end
					local s = camino.total
					if t < corre then
						local p = Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * 0.6 - d.dir * atras
						if (p - camino.p[#camino.p]):Dot(d.dir) > 0.3 then
							Sierpe.alarga(camino, p)
						end
						s = camino.total
					else
						if not desde then -- ya lo soltó: sigue sola, salta y se clava
							desde = camino.total
							local q = camino.p[#camino.p]
							for _, x in Sierpe.traza({ q, q + d.dir * 7 + ARRIBA * 3.4, q + d.dir * 14 + ARRIBA * 2.6, Vfx.suelo(q + d.dir * 20) - ARRIBA * 5, Vfx.suelo(q + d.dir * 23) - ARRIBA * 18 }).p do
								Sierpe.alarga(camino, x)
							end
						end
						local d0 = desde or 0
						s = d0 + (camino.total + sierpe.largo(k) - d0) * parte(t, corre, total - 0.05)
					end
					sierpe.poner(camino, s, k, pasa(t, { { 0, 0.2 }, { corre, 0.3 }, { corre + 0.12, 1 }, { corre + 0.18, 0 } }))
				end)
			end
			E.onda(s0, 8, 0.4)
			local fin = d.pos + d.dir * d.largo
			for lado = -1, 1, 2 do
				local a, b = Vfx.suelo(d.pos + costado * lado * 4) + ARRIBA * 1.4, Vfx.suelo(fin + costado * lado * 4) + ARRIBA * 1.4
				viento({ a, a:Lerp(b, 0.35) + costado * lado * 1.5 + ARRIBA * 1.4, a:Lerp(b, 0.7) - costado * lado * 0.6, b + ARRIBA * 1.2 }, 2.6, 0.45, corre)
			end
			sonido("viento", d.pos, 1.3, 1)
			sonido("aleteo", d.pos, 1, 0.8)
			for i = 1, 4 do
				local p = Vfx.suelo(d.pos + d.dir * (d.largo * (i - 0.4) / 4))
				E.huella(p, 4.5, 1.2)
				plumas(p, 5, 1, 0.8)
				task.wait(corre / 4)
			end
			task.wait(0.16)
			local q = Vfx.suelo(fin + d.dir * 14)
			E.golpe(q + ARRIBA * 3.5, 13 + d.rework * 1.5, 0.5, 0)
			E.onda(q, d.radio * 1.5, 0.5)
			plumas(q, 7, 3, 1)
			sonido("choque", q, 1.3, 0.9)
			sacudir(0.35, q)
		end,
		-- Vuelo de la serpiente: sale del sello con él montado, cruza por un lado, rodea por detrás del blanco y se levanta como cobra encima de él,
		-- con el penacho abierto; se echa tantito para atrás y cae. (Derecho para allá se taparía sola: su cuerpo se dibuja en S.)
		function(d: Vfx.Datos)
			local PEGA, total = 0.95, 1.75
			local s0, blanco = Vfx.suelo(d.pos), Vfx.suelo(d.punto)
			local dir = d.dir
			local dos = d.rework >= 2 -- una de cada color, una por cada lado
			Cine.oscurecer(blanco, NOCHE, 2.5, d.ajena)
			E.sello(s0 + dir * 1.5, 2, 9, 1.2, 2)
			Estola.sale(d.quien, total)
			local foro = Vfx.foro(d, blanco, 26, { detras = 18, fondo = 12, ancho = 15 })
			local pie, fondo, kk = foro.pie, foro.dir, foro.k
			local costado = V(-fondo.Z, 0, fondo.X)
			local k = (if dos then 2.8 else 3.3) * kk
			local G, GA = 1.2, 1.1 -- el camino crece con ella: a lo ancho más que a lo alto, que no se salga por arriba
			local cae = if foro.afuera then blanco:Lerp(pie, 0.45) else blanco -- contra un jefe se clava en su costado, por fuera
			local function vuelo(lado: number, l: Lado, tarda: number)
				local abre = if dos then 8 else 0 -- de dos en dos, cada cabeza por su lado
				local function cerca(adelante: number, sube: number): Vector3 -- desde quien ataca
					return s0 + dir * adelante + costado * (if dos then 2.4 * lado else 0) + ARRIBA * sube
				end
				local function alla(alFondo: number, afuera: number, sube: number): Vector3 -- desde el blanco
					return pie + (fondo * alFondo * G + costado * afuera * lado * G + ARRIBA * sube * GA) * kk
				end
				local nudos = {
					cerca(1.2, -10), cerca(0.8, -1.6), cerca(2, 2), cerca(7, 5.6), cerca(10.5, 6.6), -- 3, 4 y 5: por aquí lo lleva montado
					alla(-5, 14 + abre * 0.4, 7), alla(9, 19 + abre * 0.4, 7), alla(20, 10 - abre * 0.2, 9), alla(22, -5 + abre * 0.6, 15), -- rodea
					alla(14, -2 + abre, 24), alla(6, 1 + abre * 0.8, 17), -- se levanta y se asoma
					Vfx.suelo(cae) + ARRIBA * 0.6, cae - fondo * 1.5 - ARRIBA * 9, cae - fondo * 2.5 - ARRIBA * 28,
				}
				local lomos = { -dir, -dir, (ARRIBA - dir).Unit, ARRIBA, ARRIBA, ARRIBA, ARRIBA, ARRIBA, (ARRIBA + fondo * 0.6).Unit, ARRIBA, (ARRIBA - fondo * 0.5).Unit, -fondo, -fondo, -fondo }
				local camino = Sierpe.traza(nudos, lomos)
				local function por(i: number): number
					return Sierpe.cerca(camino, nudos[i])
				end
				local asoma, pega = por(10) + 2 * kk, por(12) - HOCICO * k * 0.85
				local tramos = math.clamp(math.floor((asoma - 12 - COLA * k) / (TRAMO * k)), 5, 12) -- que cuando él caiga, ya haya salido entera del sello
				local sierpe = grande(tramos, l, 0.84) -- con velo de su color: de noche es lo más brillante
				if not sierpe then
					return
				end
				local fin = camino.total + sierpe.largo(k)
				local sigue: Sierpe.Modo = { nace = 60, delgada = 0.45, ve = blanco - fondo * 16 + ARRIBA * 6, cuanto = 0 }
				durante(total, function(f)
					if f >= 1 then
						sierpe.quitar()
						return
					end
					local t = f * total - tarda
					local s = if t < 0.76
						then pasa(t, { { 0.06, 0 }, { 0.26, por(4) + 8 }, { 0.5, por(7) }, { 0.76, asoma } })
						elseif t < 0.85 then asoma - 3 * kk * parte(t, 0.76, 0.85)
						elseif t < PEGA then asoma - 3 * kk + (pega - asoma + 3 * kk) * parte(t, 0.85, PEGA) ^ 1.7
						else pega + (fin - pega) * parte(t, PEGA, total - 0.1)
					sigue.cuanto = 0.75 * parte(t, 0.6, 0.76) * (1 - parte(t, 0.87, 0.93))
					sierpe.poner(camino, s, k, pasa(t, { { 0.1, 0.3 }, { 0.3, 0 }, { 0.62, 0.1 }, { 0.76, 1 }, { PEGA - 0.02, 1 }, { PEGA + 0.02, 0.2 } }), sigue)
				end)
			end
			vuelo(1, yo, 0)
			if dos then
				vuelo(-1, eco(), 0)
			end
			Vfx.alumbra(pie + ARRIBA * 14 - fondo * 12, 60, VIENTO, 2.4, total)
			-- cuando se levanta: luz en la cara, el penacho pintado detrás como resplandor de plumas y viento que le da vueltas
			Dibujo.espera(0.66, function()
				local cara = pie + (fondo * 7 * G + ARRIBA * 19 * GA) * kk
				Vfx.alumbra(cara - fondo * 8 * kk, 46 * kk, VIENTO, 5, 0.34)
				Vfx.dibujo(E.nombre("Penacho"), Vfx.suelo(pie + fondo * 17 * G * kk) + ARRIBA * 9 * kk, 40 * kk, 0.5, { pie = true, brillo = E.brillo + 0.6 })
				if dos then
					Vfx.dibujo(eco().E.nombre("Penacho"), Vfx.suelo(pie + fondo * 19 * G * kk) + ARRIBA * 14 * kk, 46 * kk, 0.5, { pie = true, brillo = E.brillo + 0.4 })
				end
				for i = 0, 1 do
					Vfx.aro(pie + ARRIBA * (6 + 9 * i) * kk + fondo * 8 * kk, ARRIBA, (15 - 4 * i) * kk, VIENTO, 0.36, 2)
				end
				E.bocanadas(cara, -fondo + ARRIBA * 0.3, 5, 30, 90, 3 * kk, 0.6)
			end)
			sonido("retumbo", s0, 1.2, 0.9)
			task.wait(0.12)
			E.columna(s0 + dir * 1.5, 11, 0.6)
			sonido("aleteo", s0, 0.8, 1.2)
			sonido("viento", s0, 1, 1)
			task.wait(0.56)
			sonido("rugido", pie, 1.5, 1.2)
			task.wait(PEGA - 0.68)
			Cine.fogonazo(VIENTO, 0.14, d, blanco)
			E.estalla(blanco, d.radio, d.color, VIENTO, 1)
			E.onda(blanco, d.radio, 0.5)
			E.columna(blanco, 20, 0.8) -- el manojo de plumas que revienta donde se clavó
			for i = 0, 2 do
				local a = i * 2.1 + 0.6
				E.toca(i).brote(blanco + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.6, 11, 0.7, 0.5)
			end
			Vfx.chispas(blanco + ARRIBA * 2, ARRIBA, 8, 50, 80, CORAL, VIENTO)
			sonido("golpazo", blanco, 0.9, 1.5)
			sonido("choque", blanco, 0.9, 1.2)
			sacudir(1, blanco)
			if d.rework >= 2 then
				eco().E.onda(blanco, d.radio * 1.3, 0.7)
				eco().E.muralla(blanco, dir, d.radio * 0.9, 15, 5, 0.9, 0.12)
			end
			task.wait(0.3)
			plumas(blanco, d.radio * 0.85, 8, 1.4)
			E.huella(blanco, d.radio * 0.7, 2)
			sonido("brillitos", blanco, 1, 0.7)
		end,
	}

	-- Corte de pluma: la Pluma Real corta de cerca
	function Serpiente.cerca(d: Vfx.Datos)
		Estola.muerde(d.quien)
		task.wait(0.06)
		local r, c = d.alcance * 0.95, Vfx.centroDe(d)
		local lado = Vfx.otroLado(d)
		if d.combo ~= 4 then -- (en el cuarto muerde ella: le taparía la cara)
			Vfx.dibujo(E.nombre("Tajo"), c + d.dir * 4.4 + ARRIBA * 0.5, r * 1.25, 0.36, { espejo = lado < 0, brillo = E.brillo, giro = (if d.combo == 3 then 40 else 10) * lado }) -- enfrente: no le tapa el cuerpo
		end
		local p = c + d.dir * r * 0.9
		E.bocanadas(p, d.dir, 3, 16, 60, 1.8, 0.4)
		plumas(Vfx.suelo(p), 3, 1, 0.7)
		if d.combo == 3 then
			E.columna(Vfx.suelo(p), 8 + d.rework, 0.6)
		end
		E.huella(Vfx.suelo(p), 4, 1.1)
		sonido("tajo", c, 1.25, 0.8)
	end

	-- Cuarto golpe seguido: la de los hombros crece, se estira por un lado, muerde de perfil y se regresa
	function Serpiente.cierre(d: Vfx.Datos)
		local c, costado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
		local toca = Vfx.primero(d, 3)
		local lejos = if toca then math.clamp((toca - c):Dot(d.dir), 7, 14) else 10
		local k, total = 1.1 + d.rework * 0.05, 0.56
		local sale = hombro(d, 1)
		local function en(adelante: number, aUnLado: number, sube: number): Vector3
			return Vfx.suelo(c + d.dir * adelante + costado * aUnLado) + ARRIBA * sube
		end
		local p = en(lejos - 1.6, 0, 2.8)
		local sierpe = grande(6, nil, 0.88)
		if sierpe then
			Estola.sale(d.quien, total - 0.04)
			local camino = Sierpe.traza({
				sale - d.dir * 1.4 - ARRIBA * 0.6, sale + d.dir * 1.4 + costado * 1.8 + ARRIBA, en(lejos * 0.5, 6, 4.6), en(lejos + 0.6, 6.6, 4.6), p, en(lejos - 1, -7, 3),
			}, ARRIBA)
			local llega = Sierpe.cerca(camino, p) - HOCICO * k * 0.42
			durante(total, function(f)
				if f >= 1 then
					sierpe.quitar()
					return
				end
				local t = f * total
				local s = if t < 0.32 then llega * (1 - (1 - parte(t, 0, 0.09)) ^ 2) else llega * (1 - parte(t, 0.32, total - 0.04) ^ 1.5)
				sierpe.poner(camino, s, k, pasa(t, { { 0, 0.8 }, { 0.06, 1 }, { 0.1, 0 }, { 0.32, 0 }, { 0.44, 0.5 } }), { nace = math.max(6, llega * 0.8), delgada = 0.3 })
			end)
		end
		task.wait(0.09)
		E.golpe(p + d.dir * 4, 9 + d.rework, 0.4, 0)
		Vfx.fogonazo(p, 5, VIENTO, 0.1)
		E.bocanadas(p, ARRIBA, 4, 18, 120, 2, 0.5)
		E.onda(Vfx.suelo(p), 9, 0.4)
		plumas(Vfx.suelo(p), 5, 3, 0.9)
		Vfx.chispas(p, d.dir, 4, 30, 80, CORAL, VIENTO)
		sonido("chasquido", p, 1.1, 1)
		sonido("choque", p, 1.3, 1)
		sacudir(0.4, p)
	end

	function Serpiente.explosion(pos: Vector3, radio: number, grandota: boolean, c1: Color3)
		local s = Vfx.suelo(pos)
		if grandota then
			E.estalla(s, radio * 1.2, c1, VIENTO)
			plumas(s, radio, 4, 1)
			sacudir(0.5, pos)
			return
		end
		local m = E.fuerte()
		E.golpe(pos, (13 + radio) * m, 0.48, 1.2)
		E.bocanadas(pos, ARRIBA, 3, 14, 100, 2, 0.6)
		if pos.Y - s.Y < 7 then
			E.onda(s, (5 + radio) * m, 0.4)
			plumas(s, 3 + radio, 1, 0.8)
		end
		sonido("soplo", pos, 1.2, 0.8)
	end

	-- La pluma: va girando acostada, como búmeran, que así se ve grande desde atrás
	function Serpiente.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, _: Color3, combo: number?)
		local golpe = combo or 1
		local k = 0.7 + tam * 0.12 + rework * 0.05
		local g, lleva, suelta = Estampas.guia(p, golpe)
		E.sale(combo)
		local hojas: { { Vfx.Trozo } } = {}
		for i = 1, if golpe == 3 then 2 else 1 do
			hojas[i] = Vfx.cuerpo("PlumaGrande" .. (if otro then "Roja" else ""), nil, nil, VIENTO, 0.9)
		end
		Vfx.cola(g, "FxCintaViento", 2.4 * k, VIENTO, c1, 0.22)
		local lado = if golpe == 2 then -1 else 1
		return {
			mueve = function(aqui: CFrame, giro: number, avance: number)
				local cf = lleva(aqui, avance)
				for i, x in hojas do
					local cruza = if #hojas > 1 then math.sin(giro * 4 + i * math.pi) * 1.4 else 0
					Vfx.llevar(x, cf * CFrame.new(cruza, 0, 0) * A(math.rad(24), 0, 0) * A(0, giro * 9 * lado + i * math.pi / 2, 0), Vector3.one * 1.1 * k)
				end
			end,
			acaba = function()
				suelta()
				for _, x in hojas do
					Vfx.quita(x)
				end
			end,
		}
	end

	-- Remate: la columna emplumada. Sube enroscándose alrededor del vencido, se asoma por arriba de frente a quien mira y se clava por el
	-- centro de su propia espiral. Con el Rework II son dos, que se enroscan al revés una de la otra
	function Serpiente.remate(p: Vector3, _: Color3, c2: Color3, dir: Vector3, ya: boolean?, de: Cine.DeOtro?)
		local s = Vfx.suelo(p)
		local cuando, total = if ya then 0.4 else 0.5, 1.4
		local _, cabe = Vfx.encuadra(s, 26) -- cuánto cabe en pantalla desde aquí
		local sube = math.clamp(cabe - 8, 9, 17)
		local k, vueltas = 1.35 * math.clamp(sube / 15, 0.8, 1), if sube < 13 then 1.4 else 1.9
		local cam = workspace.CurrentCamera
		local ojo = if cam then cam.CFrame.Position else s - dir * 20 + ARRIBA * 10
		local fondo = (s - ojo) * V(1, 0, 1) -- hacia el fondo, visto desde la cámara: por allá termina de subir
		fondo = if fondo.Magnitude > 0.5 then fondo.Unit else dir
		local base = math.atan2(fondo.Z, fondo.X)
		E.sello(s, 3, 10, total, 1.5)
		local function enrosca(l: Lado, lado: number)
			local sierpe = grande(15, l, 0.86)
			if not sierpe then
				return
			end
			local radio = if lado < 0 then 8.2 else 6.4 -- la otra va por fuera: que no se atraviesen
			local nudos, lomos = {}, {}
			local n = 22
			for i = 0, n do
				local f = i / n
				local a = base + (if otro then 0.55 * lado else 0) + (f - 1) * vueltas * math.pi * 2 * lado
				local afuera = V(math.cos(a), 0, math.sin(a))
				nudos[i + 1] = s + afuera * radio * (1 - 0.3 * f) + ARRIBA * (-8 + (sube + 8) * f)
				lomos[i + 1] = (afuera + ARRIBA * 0.25).Unit
			end
			local costado = V(-fondo.Z, 0, fondo.X) * (if otro then 2.4 * lado else 0)
			for _, x in {
				{ s + fondo * 1.6 + costado + ARRIBA * (sube + 3), (ARRIBA + fondo * 0.4).Unit }, -- por arriba, viendo para acá
				{ s - fondo * 1.6 + costado * 0.7 + ARRIBA * (sube * 0.66), (ARRIBA - fondo).Unit },
				{ s + ARRIBA * 2, -fondo }, { s - ARRIBA * 10, -fondo }, { s - ARRIBA * 32, -fondo },
			} do
				table.insert(nudos, x[1])
				table.insert(lomos, x[2])
			end
			local camino = Sierpe.traza(nudos, lomos)
			local asoma, pega = Sierpe.cerca(camino, nudos[n + 1]) + 1.5 * k, Sierpe.cerca(camino, s + ARRIBA * 2) - HOCICO * k * 0.8
			local fin = camino.total + sierpe.largo(k)
			local sigue: Sierpe.Modo = { nace = 14, delgada = 0.4, ve = ojo, cuanto = 0 }
			durante(total, function(f)
				if f >= 1 then
					sierpe.quitar()
					return
				end
				local t = f * total
				local donde = if t < cuando - 0.1 then asoma * (1 - (1 - math.min(1, t / (cuando - 0.16))) ^ 1.7)
					elseif t < cuando then asoma + (pega - asoma) * parte(t, cuando - 0.1, cuando) ^ 1.7
					else pega + (fin - pega) * parte(t, cuando, total - 0.05)
				sigue.cuanto = 0.85 * parte(t, cuando - 0.24, cuando - 0.15) * (1 - parte(t, cuando - 0.09, cuando - 0.03))
				sierpe.poner(camino, donde, k, pasa(t, { { 0.1, 0.2 }, { cuando - 0.18, 0.75 }, { cuando - 0.02, 1 }, { cuando + 0.02, 0.2 } }), sigue)
			end)
		end
		enrosca(yo, 1)
		if otro then
			enrosca(eco(), -1)
		end
		Vfx.alumbra(s - fondo * 8 + ARRIBA * (sube + 2), 34, VIENTO, 2, cuando + 0.1)
		sonido("viento", s, 1.2, 1)
		sonido("aleteo", s, 0.9, 0.9)
		task.wait(cuando - 0.18)
		sonido("rugido", s, 1.6, 0.8)
		task.wait(0.18)
		Cine.fogonazo(VIENTO, 0.1, de, p)
		E.golpe(s + ARRIBA * 4, 14, 0.55, 0)
		E.columna(s, 12, 0.8)
		E.onda(s, 13, 0.5)
		E.huella(s, 9, 1.8)
		Vfx.chispas(s + ARRIBA * 4, ARRIBA, 8, 50, 90, CORAL, c2)
		sonido("choque", s, 0.9, 1.3)
		sonido("golpazo", s, 1, 1.1)
		sacudir(0.7, s)
		if otro then
			eco().E.onda(s, 17, 0.6)
		end
		task.wait(0.3)
		plumas(s, 9, 5, 1.2)
	end

	Serpiente.estampas = E
	return Serpiente
end
