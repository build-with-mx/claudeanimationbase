--!strict
-- Espada: tajos de oro y brasa que parten el piso, la espada gigante que atraviesa y la luna que arranca piedras al volar.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local ORO, BLANCO = Color3.fromRGB(255, 186, 60), Color3.new(1, 1, 1)
local TIERRA = Vfx.TIERRA

local chispas, rachas, corte, polvo = Vfx.chispas, Vfx.rachas, Vfx.corte, Vfx.polvo

local Espada = {}
Espada.usa = {}
Espada.ataques = {
	-- Tajo: cada golpe seguido sale de otro lado
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		local ladeo = if d.combo == 3 then 14 elseif d.combo >= 4 then 58 else 40
		task.wait(0.06)
		local base = Vfx.alzado(d, ladeo * lado)
		Vfx.tajo(base, d.alcance * 0.92, -92 * lado, 96 * lado, 5, d.color, d.color2, 0.3, { entra = 0.08 })
		if d.rework > 0 then -- despierta: lo cruza un segundo corte
			task.delay(0.07, function()
				Vfx.tajo(Vfx.mirando(d, -40 * lado), d.alcance * 0.98, 76 * lado, -80 * lado, 2.6 + d.rework * 0.5, BLANCO, d.color2, 0.24, { entra = 0.08 })
			end)
		end
		local c = Vfx.centroDe(d)
		corte(c + d.dir * 6.5, d.alcance * 1.15, if d.combo == 3 then 45 elseif lado > 0 then 90 else 0, d.color, 0.24)
		local punta = base * (A(0, math.rad(50 * lado), 0) * V(0, 0, -d.alcance * 0.85))
		Vfx.estrella(punta, 3.6 + d.rework, d.color, 0.18)
		chispas(c + d.dir * 6, d.dir + base.RightVector * -lado * 0.7, 6 + d.rework * 2, 46, 28, d.color, d.color2)
		rachas(c + d.dir * 4, d.dir, 2, 5, 26, 24, d.color)
		sonido("tajo", d.pos, 1.05 + azar:NextNumber(0, 0.2))
		if d.combo % 2 == 0 then
			sonido("filo", d.pos, 1.6, 0.4)
		end
	end,
	-- Corte giratorio: dos aros de filo que barren todo alrededor
	function(d: Vfx.Datos)
		local r = d.radio
		Vfx.piso("FxSelloEspada", d.pos, 1.5, r * 0.75, 0.9, d.color, { entra = 0.22, gira = 1.6, brillo = 1.6 })
		if d.rework > 0 then -- despierta: giran con ella espadas gigantes de luz
			local espadas = {}
			for i = 1, 2 + d.rework do
				espadas[i] = Vfx.cuerpo("Espada", d.color, nil, ORO)
			end
			durante(0.5, function(f)
				local c = CFrame.new(Vfx.centroDe(d))
				local crece = math.min(1, f * 6, (1 - f) * 6) * r / 8
				for i, x in espadas do
					Vfx.colocar(x, c * A(0, f * 9.5 + i / #espadas * math.pi * 2, 0) * CFrame.new(0, -0.5, -2.4) * A(0, 0, math.pi / 2), Vector3.one * math.max(0.02, crece))
					if f >= 1 then
						Vfx.quita(x)
					end
				end
			end)
		end
		for i = 0, 1 do
			local c = Vfx.centroDe(d)
			local s = Vfx.suelo(c)
			local inicio = azar:NextNumber(0, 360)
			Vfx.tajo(Vfx.mirando(d, if i == 0 then 9 else -11), r * (0.88 + i * 0.1), inicio, inicio + 345, 4.4 + i, d.color, d.color2, 0.34, { entra = 0.16, barre = 0.8, crece = 1.12 })
			Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.36, d.color2, { brillo = 1.9 })
			Vfx.piso("FxOndas", s, r * 0.4, r * 1.2, 0.5, d.color, { brillo = 1.2, alto = 0.56 })
			for k = 1, 5 do
				local fuera = A(0, k / 5 * math.pi * 2 + i, 0).LookVector
				rachas(c + fuera * r * 0.55, fuera, 1, 7, 30, 10, d.color)
				chispas(c + fuera * r * 0.7, fuera + V(-fuera.Z, 0.2, fuera.X), 2 + d.rework, 52, 16, d.color, d.color2)
			end
			polvo(s, 8, r * 0.5)
			Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, s + ARRIBA * 0.5, 4, r, 0.4, 0.55, { tinte = TIERRA })
			sonido("filo", d.pos, 0.85 + i * 0.2)
			sonido("viento", d.pos, 1.7, 0.5)
			sacudir(0.25 + i * 0.15, s)
			task.wait(0.22)
		end
	end,
	-- Estocada veloz: una espada gigante de luz la envuelve; después, el camino se llena de cortes
	function(d: Vfx.Datos)
		local fin = d.pos + d.dir * d.largo
		Vfx.fogonazo(d.pos, 6, d.color2, 0.24)
		polvo(d.pos, 6, 4)
		Vfx.lanza("Espada", CFrame.lookAt(d.pos - d.dir * 4, fin) * A(0, 0, math.pi / 2), CFrame.lookAt(fin - d.dir * 4, fin + d.dir * 9) * A(0, 0, math.pi / 2), 2.3 + d.rework * 0.3, 0.2, {
			color = d.color, velo = ORO, claro = 0.4, estilo = Enum.EasingStyle.Linear, queda = 0.08,
		})
		Vfx.raya("FxCintaViento", d.pos - d.dir * 3, fin, 9, d.color, 0.42, { entra = 0.16, veces = 1.5, corre = -2.5, brillo = 1.8, w0 = 0.4 })
		Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 3, 5, d.color2, 0.4, { entra = 0.17, brillo = 2.2, w0 = 0.2 })
		Vfx.raya("FxCintaFilo", d.pos, fin + d.dir * 4, 2, BLANCO, 0.3, { entra = 0.17, brillo = 3, w0 = 0.2 })
		for i = 1, 4 do
			task.delay(i * 0.035, function()
				local p = d.pos + d.dir * (d.largo * i / 4.4)
				Vfx.aro(p, d.dir, 3 + i * 0.8, if i % 2 == 0 then d.color else d.color2, 0.32)
				rachas(p, d.dir, 1, 6, 20, 30, d.color)
			end)
		end
		sonido("soplo", d.pos, 1.3)
		sonido("filo", d.pos, 1.1)
		task.wait(0.2)
		local n = 5 + d.rework * 2
		for i = 1, n do -- cortes que revientan por el camino
			local p = d.pos + d.dir * (d.largo * (i - 0.3) / n) + V(azar:NextNumber(-1, 1), azar:NextNumber(-0.6, 1.4), azar:NextNumber(-1, 1)) * 1.2
			corte(p, d.radio * azar:NextNumber(1.7, 2.3), azar:NextNumber(0, 360), if i % 3 == 0 then BLANCO else d.color, 0.26)
			chispas(p, ARRIBA + d.dir * 0.4, 3, 34, 80, d.color, d.color2)
			if i % 2 == 0 then
				sonido("filo", p, 1.3 + i * 0.08, 0.5)
			end
			task.wait(0.022)
		end
		Vfx.fogonazo(fin, 10 + d.rework * 2, d.color, 0.32)
		Vfx.motas("FxRayos", CFrame.new(fin), { n = 1, color = d.color2, tam = { 8, 17 }, vida = { 0.24 }, giro = { 0, 360 }, brillo = 2.2, z = 1 })
		Vfx.piso("FxGrietas", fin, 2, 7, 1, d.color2, { entra = 0.1, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
		sonido("golpazo", fin, 1.3, 0.7)
		sacudir(0.35, fin)
	end,
	-- Luna cortante: junta luz en la hoja y suelta un corte enorme
	function(d: Vfx.Datos)
		Vfx.piso("FxSelloEspada", d.pos, 9, 4, 0.5, d.color, { entra = 0.24, gira = 2.4, brillo = 1.8, alfa = { 0.6, 0.1, 0.2, 1 } })
		for i = 1, 8 do -- luz que se junta
			local fuera = azar:NextUnitVector() * V(1, 0.6, 1)
			Vfx.raya("FxRaya", d.pos + fuera * 9, d.pos + fuera * 1.5 + ARRIBA * 2, 1.1, d.color, 0.1, { entra = 0.14 + i * 0.01, w0 = 0.2 })
		end
		Vfx.halo(d.pos + ARRIBA * 2, 9, d.color2, 0.28, 1.4)
		sonido("succion", d.pos, 1.6, 0.6)
		task.wait(0.2)
		local c = Vfx.centroDe(d)
		Vfx.tajo(Vfx.mirando(d, 66), 11.5, -100, 104, 6, d.color, d.color2, 0.34, { entra = 0.09, brillo = 1.2 })
		if d.rework > 0 then
			Vfx.tajo(Vfx.mirando(d, -52), 11, 100, -104, 4, BLANCO, d.color2, 0.3, { entra = 0.09 })
		end
		Vfx.fogonazo(c + d.dir * 6, 10 + d.rework * 2, d.color, 0.28)
		Vfx.crater(c + d.dir * 7, 3.6, d.color2, TIERRA, 0.8)
		chispas(c + d.dir * 6, d.dir, 14, 80, 36, d.color, d.color2)
		rachas(c + d.dir * 5, d.dir, 4, 8, 46, 34, d.color)
		sonido("filo", d.pos, 0.7, 1.4)
		sonido("golpazo", d.pos, 1.2, 0.8)
		sacudir(0.5, d.pos)
	end,
}

-- Cuarto golpe seguido: dos cortes enormes en cruz que parten el piso
function Espada.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	local r = math.clamp(d.alcance * 1.05, 10, 16)
	Vfx.tajo(Vfx.alzado(d, 52), r, -96, 96, 6, d.color, d.color2, 0.34, { entra = 0.08, brillo = 1.1, crece = 1.14 })
	Vfx.tajo(Vfx.alzado(d, -52), r * 0.97, 98, -98, 4.4, BLANCO, d.color, 0.3, { entra = 0.1, crece = 1.14 })
	local p = c + d.dir * r * 0.72
	corte(p, r * 1.5, 0, d.color, 0.28)
	corte(p, r * 1.5, 90, d.color2, 0.3)
	Vfx.estrella(p, r * 0.9, d.color, 0.24)
	Vfx.crater(p, 3.8, d.color2, TIERRA, 0.7)
	chispas(p, d.dir + ARRIBA * 0.3, 14, 70, 40, d.color, d.color2)
	rachas(p, d.dir, 3, 8, 40, 30, d.color)
	sonido("golpazo", p, 1.15, 0.9)
	sonido("filo", p, 0.75)
	sacudir(0.35, p)
end

function Espada.explosion(pos: Vector3, radio: number, _grande: boolean, c1: Color3, c2: Color3)
	corte(pos, radio * 3.2, 0, c1, 0.34)
	corte(pos, radio * 3.2, 90, c2, 0.36)
	Vfx.fogonazo(pos, radio * 1.6, c1, 0.34)
	Vfx.crater(pos, radio * 0.95, c2, TIERRA, 0.8)
	Vfx.piso("FxAro", pos, 2, radio * 1.4, 0.4, c1, { brillo = 2 })
	chispas(pos, ARRIBA, 16, 70, 80, c1, c2)
	rachas(pos, ARRIBA, 3, 8, 30, 90, c1)
	sonido("golpazo", pos, 1, 1)
	sonido("filo", pos, 0.8)
	sacudir(0.5, pos)
end

-- La luna: tres medias lunas de luz, una dentro de otra, que van raspando el piso
function Espada.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = tam / 6.6
	local lunas = { Vfx.cuerpo("Luna3", BLANCO), Vfx.cuerpo("Luna2", c1), Vfx.cuerpo("Luna2", c1), Vfx.cuerpo("Luna1", c2), Vfx.cuerpo("Luna1", c2) }
	local cruz = if rework > 0 then { Vfx.cuerpo("Luna2", c2), Vfx.cuerpo("Luna3", c1) } else {}
	Vfx.cola(p, "FxCintaFilo", 11 * k, c1, c2, 0.24, true)
	Vfx.cola(p, "FxCintaViento", 17 * k, c2, c2, 0.36, true)
	Vfx.prende(p, CFrame.new(0, 0, 1), "FxRaya", { cada = 40, color = c2, color2 = c1, tam = { 1.7, 1.2, 0 }, vida = { 0.2, 0.45 }, vel = { 6, 24 }, abre = 180, cae = 10, mira = Enum.ParticleOrientation.VelocityParallel, estira = { -0.8 }, brillo = 3, suma = 1 })
	local desde, lleva = 0, 0
	return {
		mueve = function(cf: CFrame, giro: number, avance: number)
			local late = 1 + math.sin(giro * 1.7) * 0.05
			for i, x in lunas do -- las de color se abren hacia atrás desde el filo, como una cuña
				local abre = (i // 2) * 0.17 * (if i % 2 == 0 then 1 else -1)
				Vfx.colocar(x, cf * A(0, 0, math.rad(38)) * CFrame.new(0, 0, -3.5 * k) * A(abre, 0, 0) * CFrame.new(0, 0, 10 * k), V(late, 1, 1) * k)
			end
			for i, x in cruz do
				Vfx.colocar(x, cf * A(0, 0, math.rad(-52)) * CFrame.new(0, i * 0.06, 8 * k), V(1, 1, late) * k * 0.92)
			end
			lleva += avance
			desde += avance
			if desde > 6.5 then -- va partiendo el piso y levantando piedras
				desde = 0
				local q = cf.Position + cf.RightVector * azar:NextNumber(-2.5, 2.5)
				if q.Y < 7 then
					Vfx.piso("FxGrietas", q, 1.5, 4.4, 0.8, c2, { entra = 0.08, brillo = 2.6, alfa = { 0, 0.2, 0.6, 1 }, giro = azar:NextNumber(0, 6) })
					Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, Vfx.suelo(q) + ARRIBA * 0.5, 2, 4.5, 0.42, 0.5, { tinte = TIERRA })
					polvo(q, 3, 2.5)
				end
			end
		end,
		acaba = function()
			for _, x in lunas do
				Vfx.quita(x)
			end
			for _, x in cruz do
				Vfx.quita(x)
			end
		end,
	}
end

-- Remate: caen cuatro espadas gigantes y al final la mayor, que parte el piso
function Espada.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloEspada", s, 3, 13, 1.7, c1, { entra = 0.2, gira = 0.8, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.estrella(s + ARRIBA * 3, 12, c1, 0.3)
	local a0 = math.atan2(dir.Z, dir.X) + math.pi / 4
	for i = 0, 3 do
		task.delay(0.06 + i * 0.05, function()
			local fuera = V(math.cos(a0 + i * math.pi / 2), 0, math.sin(a0 + i * math.pi / 2))
			Vfx.clava("Espada", s + fuera * 8, 1.5, fuera, { color = c1, velo = ORO, ladeo = 0.16, queda = 0.95 })
			Vfx.crater(s + fuera * 8, 3, c2, TIERRA, 0.8)
			sonido("filo", s, 1 + i * 0.1, 0.7)
		end)
	end
	task.delay(0.34, function()
		Vfx.clava("Espada", s, 3, dir, {
			color = c1, velo = ORO, queda = 0.75,
			alLlegar = function()
				Vfx.pilar(s, 3.4, 70, c1, c2, 0.5)
				Vfx.fogonazo(s + ARRIBA * 4, 16, c1, 0.4)
				Vfx.crater(s, 10, c2, TIERRA, 0.9)
				Vfx.piso("FxAro", s, 4, 19, 0.5, c1, { brillo = 2.2 })
				chispas(s + ARRIBA, ARRIBA, 20, 90, 70, c1, c2)
				polvo(s, 10, 8)
				sonido("golpazo", s, 0.7, 1.4)
				sonido("derrumbe", s, 1.2, 0.7)
				sacudir(0.9, s)
			end,
		})
	end)
	sonido("ascenso", p, 1.4, 0.5)
end

return Espada
