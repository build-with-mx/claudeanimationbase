--!strict
-- Alba: tajos dobles que sueltan plumas, alas de luz en la espalda, el sol que sale del piso y el rayo del amanecer.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local ORO, CLARO, BLANCO = Color3.fromRGB(255, 178, 52), Color3.fromRGB(255, 240, 200), Color3.new(1, 1, 1)
local TARDE = Color3.fromRGB(226, 186, 140)
local chispas, rachas, corte = Vfx.chispas, Vfx.rachas, Vfx.corte
local ANCHO = 12.75 -- radio del sol esculpido a escala 1

local Alba = {}
Alba.usa = { kits = { "PoderLuz", "PoderAlas" }, dibujos = { "FxPluma" } }

-- Plumas de luz que salen volando y bajan flotando.
local function plumas(p: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number?)
	local k = tam or 2.3
	Vfx.motas("FxPluma", Vfx.hacia(p, dir), { n = n, color = ORO, color2 = CLARO, tam = { k, k, k * 0.6 }, vida = { 0.8, 1.7 }, vel = { fuerza * 0.35, fuerza }, abre = abre, freno = 3.2, cae = 5, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 1.9, suma = 0.55, alfa = { 0, 0, 0.2, 1 } })
end
-- Alas de luz en la espalda de quien ataca: se abren de golpe, baten y se deshacen en plumas.
local function alas(d: Vfx.Datos, k: number, t: number, color: Color3)
	local cuerpo = if d.quien then d.quien:FindFirstChild("HumanoidRootPart") else nil
	if not cuerpo or not cuerpo:IsA("BasePart") then
		return
	end
	local raiz: BasePart = cuerpo
	local der, izq = Vfx.cuerpo("AlaLuzD", color), Vfx.cuerpo("AlaLuzI", color)
	durante(t, function(f)
		if f >= 1 then
			Vfx.quita(der)
			Vfx.quita(izq)
			plumas(raiz.Position + ARRIBA * 3, ARRIBA, 6, 16, 180)
			return
		end
		local s = f * t
		local abre = 1 - (1 - math.min(1, s / 0.12)) ^ 3
		local crece = Vector3.one * k * math.max(0.02, abre * math.min(1, (1 - f) * 6))
		local a = math.rad(78 - 62 * abre + math.sin(s * 15) * 13)
		local base = raiz.CFrame * CFrame.new(0, -0.4, 0.8) * A(math.rad(14), 0, 0)
		Vfx.colocar(der, base * CFrame.new(0.5, 0, 0) * A(0, -a, math.rad(-10)), crece)
		Vfx.colocar(izq, base * CFrame.new(-0.5, 0, 0) * A(0, a, math.rad(10)), crece)
	end)
end
-- El sol esculpido: dos discos que giran al revés uno del otro. `donde(f)` dice su plano (Y = su eje).
local function sol(t: number, k: number, donde: (f: number) -> CFrame, color: Color3, tamano: (f: number) -> number)
	Vfx.mueve("SolAlba", t, function(f)
		return donde(f) * A(0, f * t * 2.4, 0), k * tamano(f)
	end, { color = color })
	Vfx.mueve("SolAlbaB", t, function(f)
		return donde(f) * CFrame.new(0, 0.5, 0) * A(0, -f * t * 4, 0), k * 1.05 * tamano(f)
	end, { color = CLARO })
end
-- Crece de golpe, se queda y se cierra.
local function late(entra: number, sale: number): (number) -> number
	return function(f: number): number
		if f < entra then
			return 1 - (1 - f / entra) ^ 3
		end
		return math.min(1, (1 - f) / sale)
	end
end

Alba.ataques = {
	-- Filo del alba: dos hojas de luz a la vez, una oro y una blanca, que dejan plumas
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		task.wait(0.05)
		local ladeo = if d.combo == 3 then 8 else 36
		local base = Vfx.alzado(d, ladeo * lado)
		Vfx.tajo(base, d.alcance * 0.95, -100 * lado, 102 * lado, 5, d.color, d.color2, 0.32, { entra = 0.08, brillo = 1.1 })
		local c = Vfx.centroDe(d)
		corte(c + d.dir * 6.5, d.alcance * 1.1, if d.combo == 3 then 45 elseif lado > 0 then 90 else 0, CLARO, 0.24)
		local punta = base * (A(0, math.rad(52 * lado), 0) * V(0, 0, -d.alcance * 0.86))
		Vfx.estrella(punta, 4.4 + d.rework, d.color, 0.2)
		plumas(c + d.dir * 5, d.dir + ARRIBA * 0.5 + base.RightVector * -lado * 0.6, 4 + d.rework * 2, 26, 46)
		chispas(c + d.dir * 6, d.dir + base.RightVector * -lado * 0.7, 5, 44, 26, d.color, d.color2)
		sonido("tajo", d.pos, 1.2 + azar:NextNumber(0, 0.15))
		sonido("angel", d.pos, 1.9 + d.combo * 0.12, 0.18)
		task.wait(0.05)
		Vfx.tajo(Vfx.alzado(d, (ladeo - 62) * lado), d.alcance * 0.86, 84 * lado, -78 * lado, 2.8 + d.rework * 0.6, BLANCO, d.color, 0.28, { entra = 0.07, crece = 1.14 })
	end,
	-- Paso de luz: se le abren alas, cruza de un vuelo y el camino se corta solo detrás
	function(d: Vfx.Datos)
		local fin = d.pos + d.dir * d.largo
		alas(d, 0.72 + d.rework * 0.09, 0.62, d.color)
		Vfx.fogonazo(d.pos, 6, d.color, 0.24)
		Vfx.piso("FxAro", d.pos, 1.5, 9, 0.36, d.color2, { brillo = 2 })
		Vfx.raya("FxCintaTajo", d.pos - d.dir * 2, fin, 9, d.color2, 0.42, { entra = 0.16, brillo = 1.8, w0 = 0.15 })
		Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 4, BLANCO, 0.36, { entra = 0.16, brillo = 3, w0 = 0.2 })
		sonido("soplo", d.pos, 1.5)
		sonido("angel", d.pos, 1.4, 0.35)
		for i = 1, 4 do
			task.delay(i * 0.035, function()
				local p = d.pos + d.dir * (d.largo * i / 4.4)
				Vfx.aro(p, d.dir, 2.6 + i * 0.7, if i % 2 == 0 then d.color else CLARO, 0.3, 2)
				plumas(p, ARRIBA - d.dir * 0.4, 5 + d.rework, 20, 80)
			end)
		end
		task.wait(0.2)
		local n = 4 + d.rework
		for i = 1, n do -- los cortes que se abren por donde pasó
			local p = d.pos + d.dir * (d.largo * (i - 0.35) / n)
			local giro = if i % 2 == 0 then 90 else 0
			corte(p + ARRIBA * 0.6, d.radio * 2.2, giro + azar:NextNumber(-16, 16), if i % 2 == 0 then CLARO else d.color, 0.3)
			chispas(p, ARRIBA, 3, 38, 70, d.color, d.color2)
			sonido("filo", p, 1.3 + i * 0.09, 0.5)
			task.wait(0.03)
		end
		Vfx.fogonazo(fin, 10 + d.rework * 2, d.color, 0.32)
		Vfx.motas("FxRayos", CFrame.new(fin), { n = 1, color = d.color, tam = { 9, 19 }, vida = { 0.28 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
		Vfx.piso("FxAro", fin, 2, d.radio * 1.8, 0.4, d.color, { brillo = 2.2 })
		plumas(fin + ARRIBA * 2, ARRIBA, 10 + d.rework * 3, 32, 90)
		sacudir(0.3, fin)
	end,
	-- Corona solar: el sol sale del piso, gira y sube con todos encima
	function(d: Vfx.Datos)
		local r = d.radio
		local s = Vfx.suelo(d.pos)
		local k = r / ANCHO
		Vfx.piso("FxSelloAlba", s, r * 0.2, r * 0.9, 1.1, d.color2, { entra = 0.25, gira = 1.2, brillo = 1.9 })
		Vfx.junta(d.pos + ARRIBA, r * 0.8, 8, d.color, 0.26)
		sonido("ascenso", d.pos, 1.3, 0.8)
		sol(1.2, k, function(f)
			local sube = math.clamp((f * 1.2 - 0.28) / 0.5, 0, 1)
			return CFrame.new(Vfx.suelo(Vfx.centroDe(d)) + ARRIBA * (0.7 + (1 - (1 - sube) ^ 2) * 5))
		end, d.color, function(f) -- se abre, truena y se va cerrando mientras sube
			local s0 = f * 1.2
			return (1 - (1 - math.min(1, s0 / 0.26)) ^ 3) * (1 - math.clamp((s0 - 0.34) / 0.86, 0, 1) ^ 1.4)
		end)
		task.wait(0.28)
		s = Vfx.suelo(Vfx.centroDe(d))
		local n = 6 + d.rework
		for i = 1, n do -- columnas de luz en la orilla
			local fuera = A(0, i / n * math.pi * 2, 0).LookVector
			local p = s + fuera * r * 0.8
			Vfx.raya("FxCintaEnergia", p, p + ARRIBA * (17 + i % 2 * 5), 3.6, if i % 2 == 0 then d.color else d.color2, 0.4, { entra = 0.1, veces = 1.5, corre = 2.6, brillo = 1.7, w0 = 1.3, suma = 0.85 })
			plumas(p + ARRIBA * 2, ARRIBA + fuera * 0.2, 2, 34, 24)
		end
		Vfx.fogonazo(s + ARRIBA * 2, 13, d.color, 0.34)
		Vfx.piso("FxAro", s, 3, r * 1.25, 0.45, d.color, { brillo = 2.4 })
		Vfx.piso("FxOndas", s, 3, r * 1.2, 0.7, d.color2, { brillo = 1.6, alto = 0.56 })
		Vfx.motas("FxRaya", CFrame.new(s), { n = 26, color = d.color, color2 = d.color2, area = V(r * 1.7, 0.5, r * 1.7), tam = { 2.6, 1.8, 0 }, vida = { 0.4, 0.9 }, vel = { 22, 46 }, abre = 4, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -1 }, brillo = 2.6, suma = 1 })
		if d.rework > 0 then -- despierta: sube con las alas abiertas
			alas(d, 0.6 + d.rework * 0.06, 0.6, d.color)
			Vfx.pilar(s, 2.6 + d.rework * 0.6, 46, d.color, d.color2, 0.4)
		end
		sonido("explosion", s, 1.4, 0.6)
		sonido("angel", s, 1, 0.7)
		sacudir(0.55, s)
	end,
	-- Juicio del amanecer: el sol sale detrás de quien ataca y suelta un rayo hasta el horizonte
	function(d: Vfx.Datos)
		local c0 = Vfx.centroDe(d)
		local mira = CFrame.lookAt(c0, c0 + d.dir)
		local r, largo = d.radio, d.alcance
		Cine.oscurecer(c0, TARDE, 1.9)
		if d.rework > 0 then -- despierta: dispara con las alas abiertas
			task.delay(0.6, alas, d, 0.62 + d.rework * 0.08, 1, d.color)
		end
		sol(1.75, 1, function(_f) -- el sol se abre enfrente: el rayo sale por su centro
			return mira * CFrame.new(0, 2.6, -9) * A(math.pi / 2, 0, 0)
		end, d.color, function(f)
			local s = f * 1.75
			local crece = 1 - (1 - math.min(1, s / 0.45)) ^ 3
			local truena = if s < 0.93 then 0 else 1 - (1 - math.min(1, (s - 0.93) / 0.12)) ^ 2
			return (0.4 * crece + 0.3 * truena + d.rework * 0.04) * math.min(1, (1 - f) * 6)
		end)
		Vfx.piso("FxSelloAlba", d.pos, 2, 9, 1.8, d.color2, { entra = 0.4, gira = 1.4, brillo = 2.2, alfa = { 0, 0.05, 0.1, 1 } })
		Vfx.alumbra(c0 + ARRIBA * 9, 60, d.color, 5, 1.8)
		sonido("ascenso", c0, 0.9)
		sonido("succion", c0, 0.9, 0.7)
		for i = 1, 3 do -- la luz se junta en la hoja
			task.delay(i * 0.2, function()
				local p = Vfx.centroDe(d) + d.dir * 4 + ARRIBA
				Vfx.junta(p, 13 - i, 7, if i % 2 == 0 then CLARO else d.color, 0.26)
				Vfx.aro(p, d.dir, 7 - i * 1.6, d.color, 0.28, 2)
			end)
		end
		task.wait(0.66)
		-- la raya fina que avisa por dónde va a pasar
		local boca = c0 + d.dir * 4 + ARRIBA * 0.6
		local fin = boca + d.dir * (largo - 4)
		Vfx.raya("FxCintaFilo", boca, fin, 1.6, CLARO, 0.2, { entra = 0.12, brillo = 3 })
		task.wait(0.27)
		Vfx.raya("FxCintaEnergia", boca, fin, r * 2.5, ORO, 0.34, { entra = 0.07, queda = 0.26, veces = 3, corre = 5, brillo = 1.6, suma = 0.75, w0 = 0.7 })
		Vfx.raya("FxCintaEnergia", boca, fin, r * 1.5, d.color, 0.3, { entra = 0.06, queda = 0.28, veces = 3, corre = 7, brillo = 2.4, w0 = 0.6 })
		Vfx.raya("FxCintaFilo", boca, fin, r * 0.8, BLANCO, 0.26, { entra = 0.05, queda = 0.3, brillo = 4, w0 = 0.7 })
		for i = 1, 3 do -- taladros de luz que recorren el rayo
			task.delay((i - 1) * 0.09, function()
				Vfx.mueve("Taladro", 0.32, function(f)
					return mira * CFrame.new(0, 0.6, -6 - f * (largo - 14)) * A(0, 0, f * 11 + i), V(1.5, 1.5, 1.8) * r / 8 * math.min(1, f * 6, (1 - f) * 5)
				end, { color = if i == 2 then CLARO else d.color })
			end)
		end
		for i = 1, 6 do -- aros que se abren y espadas de luz a los lados
			task.delay(i * 0.03, function()
				local p = boca + d.dir * (largo - 8) * i / 6.4
				Vfx.aro(p, d.dir, r * (0.8 + i * 0.06), if i % 2 == 0 then d.color else ORO, 0.5, 2.2)
				Vfx.piso("FxGrietas", p, 3, r * 0.9, 1.1, d.color2, { entra = 0.08, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = i })
				plumas(p, ARRIBA, 3, 30, 80, 2.8)
				chispas(p, d.dir + ARRIBA * 0.7, 4, 70, 50, d.color, d.color2)
				if i % 2 == 0 then
					for _, k in { -1, 1 } do
						local q = p + mira.RightVector * k * (r + 1.5)
						Vfx.clava("Alba", q, 0.95 + d.rework * 0.12, mira.RightVector * k, { color = d.color, velo = CLARO, claro = 0.55, ladeo = 0.2, queda = 0.45, alto = 20 })
					end
				end
			end)
		end
		Vfx.fogonazo(boca, 15, d.color, 0.4)
		sonido("explosion", c0, 1.1, 1)
		sonido("angel", c0, 0.8, 0.9)
		sonido("golpazo", c0, 0.9, 0.8)
		sacudir(0.9, c0)
		task.wait(0.1)
		Vfx.fogonazo(fin, 18, d.color2, 0.45)
		Vfx.motas("FxRayos", CFrame.new(fin), { n = 1, color = d.color, tam = { 16, 34 }, vida = { 0.4 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
		Vfx.pilar(fin, 3 + d.rework * 0.6, 50, d.color, d.color2, 0.4)
	end,
}

-- Cuarto golpe seguido: una cruz de luz con las alas abiertas
function Alba.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	alas(d, 0.62 + d.rework * 0.08, 0.55, d.color)
	Vfx.tajo(Vfx.mirando(d, 52), d.alcance * 1.1, -106, 106, 5.6, d.color, d.color2, 0.38, { entra = 0.07, brillo = 1.2 })
	Vfx.tajo(Vfx.mirando(d, -52), d.alcance * 1.1, 106, -106, 5.6, CLARO, d.color, 0.38, { entra = 0.07, brillo = 1.2 })
	local p = c + d.dir * d.alcance * 0.72
	corte(p, 19, 0, d.color, 0.34)
	corte(p, 19, 90, CLARO, 0.34)
	Vfx.fogonazo(p, 11 + d.rework * 1.5, d.color, 0.3)
	Vfx.lamina("FxSelloAlba", CFrame.lookAt(p, p + d.dir) * A(math.pi / 2, 0, 0), 2, 7.5 + d.rework, 0.5, d.color2, { entra = 0.12, gira = 2, brillo = 2.2 })
	Vfx.piso("FxAro", p, 2, 12, 0.4, d.color, { brillo = 2.2 })
	plumas(p, d.dir + ARRIBA, 14 + d.rework * 4, 40, 70)
	chispas(p, d.dir, 12, 76, 46, d.color, d.color2)
	rachas(c + d.dir * 6, d.dir, 3, 7, 50, 18, d.color)
	sonido("golpazo", p, 1.4, 0.7)
	sonido("angel", p, 1.5, 0.5)
	sacudir(0.35, p)
end

-- Remate: dos alas enormes se abren detrás del vencido, cae la Hoja del Alba y amanece
function Alba.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	local mira = CFrame.lookAt(s, s + dir)
	Vfx.piso("FxSelloAlba", s, 2, 13, 1.7, c2, { entra = 0.2, gira = 1.2, brillo = 2.2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.estrella(s + ARRIBA * 4, 13, c1, 0.3)
	for _, k in { -1, 1 } do -- las alas se abren y luego se cierran sobre él
		Vfx.mueve(if k > 0 then "AlaLuzD" else "AlaLuzI", 1.35, function(f)
			local abre = 1 - (1 - math.min(1, f * 4)) ^ 3
			local cierra = math.clamp((f - 0.62) / 0.3, 0, 1)
			local a = math.rad(80 - 66 * abre + 92 * cierra ^ 2)
			return mira * CFrame.new(k * 1.2, 1.5, -5) * A(0, k * a, 0), 1.5 * abre * math.min(1, (1 - f) * 7)
		end, { color = c1 })
	end
	task.wait(0.32)
	Vfx.clava("Alba", s, 2.5, dir, {
		color = c1, velo = CLARO, claro = 0.6, grueso = 1.25, queda = 0.7, alto = 36,
		alLlegar = function()
			Vfx.pilar(s, 4, 78, c1, c2, 0.6)
			Vfx.fogonazo(s + ARRIBA * 4, 18, c1, 0.42)
			Vfx.crater(s, 8, c2, Vfx.TIERRA, 0.9)
			Vfx.piso("FxAro", s, 3, 20, 0.55, c1, { brillo = 2.4 })
			sol(1, 0.95, function(f)
				return CFrame.new(s + ARRIBA * (0.8 + f * 5))
			end, c1, late(0.2, 0.25))
			plumas(s + ARRIBA * 5, ARRIBA, 26, 46, 90, 3)
			chispas(s + ARRIBA, ARRIBA, 18, 92, 66, c1, c2)
			sonido("golpazo", s, 0.8, 1.2)
			sonido("angel", s, 0.8, 1)
			sacudir(0.8, s)
		end,
	})
end

return Alba
