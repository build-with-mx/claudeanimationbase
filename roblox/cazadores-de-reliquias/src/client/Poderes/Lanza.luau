--!strict
-- Lanza: puntas de luz que perforan, la lanza gigante que barre todo alrededor y las que salen del piso o llueven del cielo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local ORO, VIOLETA, BLANCO = Color3.fromRGB(255, 196, 84), Color3.fromRGB(132, 84, 255), Color3.new(1, 1, 1)
local TARDE = Color3.fromRGB(176, 160, 240) -- a qué se tiñe el día en la Lluvia
local TIERRA = Vfx.TIERRA
local chispas, rachas, polvo = Vfx.chispas, Vfx.rachas, Vfx.polvo
local LARGO = 11.4 -- lo que mide la lanza a escala 1

local Lanza = {}
Lanza.usa = { kits = { "PoderLuz" } }

-- Una punta de luz sale disparada de `de` a `a` y revienta en una estrella.
local function punzada(de: Vector3, a: Vector3, k: number, c1: Color3, c2: Color3, t: number)
	local dir = (a - de).Unit
	local mira = CFrame.lookAt(de, a)
	local largo = (a - de).Magnitude
	local total = t + 0.13
	Vfx.mueve("PuntaLanza", total, function(f) -- sale, llega y se afila hasta desaparecer
		local va, queda = math.min(1, f * total / t), math.clamp((f * total - t) / 0.13, 0, 1)
		return mira * CFrame.new(0, 0, -(va * (largo - 3.4 * k)) - queda * 3), V(1 - queda, 1 - queda, 1 + queda * 0.5) * k * (0.35 + va * 0.65)
	end, { color = c1, velo = c1, claro = 0.6 })
	Vfx.raya("FxCintaFilo", de - dir * 2, a, 4.2 * k, c2, 0.34, { entra = t, w0 = 0.1, brillo = 2.4 })
	Vfx.raya("FxCintaFilo", de, a + dir * 1.5, 1.8 * k, BLANCO, 0.24, { entra = t, w0 = 0.1, brillo = 3 })
	task.delay(t, function()
		Vfx.estrella(a, 7.5 * k, c1, 0.22)
		chispas(a, dir, 6, 50, 36, c1, c2)
	end)
end
-- Aire que se enrosca alrededor de la punta: un taladro de luz que gira y se abre.
local function taladro(de: Vector3, dir: Vector3, largo: number, k: number, color: Color3, t: number)
	local mira = CFrame.lookAt(de, de + dir)
	Vfx.mueve("Taladro", t, function(f)
		local abre = 1 - (1 - f) ^ 3
		return mira * CFrame.new(0, 0, -largo * (0.3 + abre * 0.45)) * A(0, 0, f * 9), V(k * (0.6 + abre * 0.6), k * (0.6 + abre * 0.6), k * (1 - f * 0.55)) * math.min(1, (1 - f) * 3)
	end, { color = color })
end
-- Una lanza gigante que rompe el piso desde abajo, se queda clavada al cielo y se hunde.
local function asoma(p: Vector3, k: number, ladeo: Vector3, queda: number, c1: Color3, velo: Color3)
	local pie, alza = Vfx.suelo(p), (ARRIBA + ladeo).Unit
	local de, total = pie - alza * LARGO * k * 0.8, 0.12 + queda + 0.28
	Vfx.mueve("Lanza", total, function(f)
		local s = f * total
		local sube = if s < 0.12 then 1 - (1 - s / 0.12) ^ 3 elseif s > 0.12 + queda then 1 - ((s - 0.12 - queda) / 0.28) ^ 2 else 1
		return CFrame.lookAlong(de + alza * LARGO * k * 0.86 * sube, alza, V(ladeo.Z, 0.01, -ladeo.X + 0.01)), V(1.35, 1.35, 1) * k
	end, { color = c1, velo = velo, claro = 0.62 })
	Vfx.piso("FxGrietas", pie, 1.4 * k, 3.6 * k, queda + 0.3, c1, { entra = 0.08, brillo = 2.6, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.vuelan({ "Roca1", "Roca2", "Roca3" }, pie + ARRIBA * 0.5, 2, 3.4 * k, 0.3 * k, 0.55, { tinte = TIERRA })
	polvo(pie, 3, 1.6 * k)
end

Lanza.ataques = {
	-- Punzada: una punta de luz que perfora; el tercer golpe son dos
	function(d: Vfx.Datos)
		task.wait(0.05)
		local c = Vfx.centroDe(d) + ARRIBA * 0.4
		local lado = d.dir:Cross(ARRIBA)
		local veces = if d.combo == 3 then 2 else 1
		for i = 1, veces do
			local corre = if veces == 2 then i * 2 - 3 else Vfx.otroLado(d) * 0.6
			local de = c + lado * corre * 1.6 + ARRIBA * (0.6 + corre * 0.5)
			local a = c + d.dir * d.alcance + lado * corre * 0.5
			punzada(de, a, 1.15 + d.rework * 0.12, d.color, d.color2, 0.07)
			taladro(de, (a - de).Unit, d.alcance, 0.62 + d.rework * 0.08, if i == 1 then d.color2 else d.color, 0.26)
			Vfx.aro(de + d.dir * d.alcance * 0.2, d.dir, 4.2, d.color, 0.24, 2.6)
			Vfx.aro(de + d.dir * d.alcance * 0.75, d.dir, 5 + d.rework * 0.5, d.color2, 0.3, 2.6)
			rachas(de + d.dir * 3, d.dir, 3, 6, 44, 16, d.color)
			Vfx.corte(a - d.dir * 3, d.alcance * 0.8, 45 + corre * 45, d.color, 0.22)
			Vfx.corte(a - d.dir * 3, d.alcance * 0.5, 135 + corre * 45, d.color2, 0.26)
			sonido("filo", d.pos, 1.35 + i * 0.15 + azar:NextNumber(0, 0.15), 0.8)
			if i < veces then
				task.wait(0.07)
			end
		end
		for i = 1, d.rework do -- despierta: puntas violetas que la escoltan
			local corre = i * 2 - 3
			task.delay(0.05 + i * 0.03, punzada, c + lado * corre * 2.6, c + lado * corre * 1.2 + d.dir * d.alcance * 0.92, 0.6, VIOLETA, d.color, 0.07)
		end
		sonido("soplo", d.pos, 1.7, 0.5)
	end,
	-- Barrido: la lanza crece y da la vuelta entera arrastrando el viento
	function(d: Vfx.Datos)
		local r = d.radio
		Vfx.piso("FxSelloLanza", d.pos, 2, r * 0.62, 0.8, d.color2, { entra = 0.2, gira = 1.8, brillo = 1.8 })
		Vfx.junta(Vfx.centroDe(d) + ARRIBA, 7, 6, d.color, 0.14)
		sonido("soplo", d.pos, 1.1)
		task.wait(0.1)
		local n, inicio = 1 + d.rework, math.atan2(-d.dir.X, -d.dir.Z)
		local lanzas = {}
		for i = 1, n do
			lanzas[i] = Vfx.cuerpo("Lanza", d.color, nil, if i == 1 then ORO else VIOLETA, 0.6)
		end
		durante(0.44, function(f)
			local c = CFrame.new(Vfx.centroDe(d))
			local crece = math.min(1, f * 7, (1 - f) * 5)
			for i, x in lanzas do
				local k = r / LARGO * 0.98 * crece
				Vfx.colocar(x, c * A(0, inicio + math.rad(100) - f * 8.2 + (i - 1) / n * math.pi * 2, 0) * CFrame.new(0, 0.2, -LARGO * k * 0.18) * A(0, 0, math.pi / 2), Vector3.one * math.max(0.02, k))
				if f >= 1 then
					Vfx.quita(x)
				end
			end
		end)
		local c = Vfx.centroDe(d)
		local s = Vfx.suelo(c)
		Vfx.tajo(Vfx.mirando(d, 7), r * 0.98, 110, -250, 5, d.color, d.color2, 0.4, { entra = 0.24, barre = 0.7, crece = 1.12 })
		Vfx.tajo(Vfx.mirando(d, -6), r * 0.7, 60, -290, 3, VIOLETA, d.color2, 0.36, { entra = 0.22, barre = 0.7, crece = 1.3 })
		Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.4, d.color, { brillo = 2 })
		Vfx.piso("FxOndas", s, r * 0.35, r * 1.2, 0.6, d.color2, { brillo = 1.4, alto = 0.56 })
		for i = 1, 8 do -- medias lunas de viento que empujan hacia afuera
			local fuera = A(0, i / 8 * math.pi * 2, 0).LookVector
			task.delay(0.02 * i, function()
				Vfx.motas("FxViento", CFrame.new(c + fuera * r * 0.45), { n = 1, color = if i % 2 == 0 then d.color else d.color2, tam = { 4, 8, 9 }, vida = { 0.34 }, vel = { 0 }, brillo = 1.6, suma = 0.8, giro = { 0, 360 } })
				rachas(c + fuera * r * 0.4, fuera, 1, 7, 46, 8, d.color)
				chispas(c + fuera * r * 0.8, fuera, 2, 40, 24, d.color, d.color2)
			end)
		end
		polvo(s, 9, r * 0.6)
		sonido("viento", d.pos, 1.5, 0.9)
		sonido("filo", d.pos, 0.8)
		sacudir(0.35, s)
	end,
	-- Salto del cazador: vuela en arco y, donde pasa, el piso se llena de lanzas
	function(d: Vfx.Datos)
		local fin = d.pos + d.dir * d.largo
		local pie = Vfx.suelo(d.pos)
		Vfx.piso("FxAro", pie, 1, 8, 0.4, d.color, { brillo = 2.2 })
		Vfx.piso("FxGrietas", pie, 1.5, 5, 0.8, d.color, { entra = 0.08, brillo = 2.4, alfa = { 0, 0.2, 0.6, 1 } })
		Vfx.fogonazo(d.pos, 6, d.color2, 0.22)
		polvo(pie, 7, 4)
		sonido("soplo", d.pos, 1.2)
		sonido("viento", d.pos, 1.8, 0.6)
		local arco = {}
		for i = 0, 8 do
			arco[i + 1] = d.pos + d.dir * (d.largo * i / 8) + ARRIBA * math.sin(i / 8 * math.pi) * 5
		end
		Vfx.cinta("FxCintaViento", arco, 8, d.color2, 0.45, { entra = 0.2, veces = 2, corre = -2, brillo = 1.7 })
		Vfx.cinta("FxCintaFilo", arco, 3.4, d.color, 0.4, { entra = 0.2, brillo = 2.6 })
		local lado = d.dir:Cross(ARRIBA)
		local n = 3 + d.rework
		for i = 1, n do
			task.delay(0.07 + i / n * 0.15, function()
				local p = d.pos + d.dir * (d.largo * i / (n + 0.8)) + lado * (if i % 2 == 0 then 1 else -1) * d.radio * azar:NextNumber(0.85, 1.05) -- a los lados: por en medio pasa la cámara
				asoma(p, azar:NextNumber(1.15, 1.5), d.dir * 0.5 + lado * azar:NextNumber(-0.2, 0.2), 0.45, d.color2, VIOLETA)
			end)
		end
		task.wait(0.22)
		for i = 1, 5 do -- la corona donde cae
			local fuera = A(0, i / 5 * math.pi * 2 + 0.3, 0).LookVector
			asoma(fin + fuera * d.radio * 0.66, 1.45 + i % 2 * 0.4, fuera * 0.46, 0.6 + i * 0.03, d.color, ORO)
		end
		Vfx.crater(fin, d.radio * 0.85, d.color, TIERRA, 0.8)
		Vfx.pilar(fin, 2.4 + d.rework * 0.4, 40, d.color, d.color2, 0.36)
		taladro(Vfx.suelo(fin) - ARRIBA * 2, ARRIBA, 16, 1.5, d.color2, 0.5)
		Vfx.piso("FxAro", fin, 2, d.radio * 1.7, 0.42, d.color2, { brillo = 2.2 })
		Vfx.fogonazo(fin + ARRIBA * 2, 11, d.color, 0.3)
		chispas(fin, ARRIBA, 14, 74, 60, d.color, d.color2)
		sonido("golpazo", fin, 1.1)
		sonido("filo", fin, 0.7)
		sacudir(0.55, fin)
	end,
	-- Lluvia de lanzas: se abre un sello en el cielo y de ahí caen, cinco tandas; la última es enorme
	function(d: Vfx.Datos)
		local r, s = d.radio, Vfx.suelo(d.punto)
		local cielo = s + ARRIBA * 24 + d.dir * 4
		local mira = (d.dir * -0.6 - ARRIBA).Unit -- el sello se asoma hacia quien lo llama
		Cine.oscurecer(s, TARDE, 2.1)
		sonido("ascenso", s, 1.2)
		Vfx.piso("FxSelloLanza", s, r * 0.3, r, 1.9, d.color2, { entra = 0.4, gira = 0.7, brillo = 2, alfa = { 0, 0.05, 0.1, 1 } })
		Vfx.piso("FxAro", s, r * 0.8, r * 1.04, 1.8, d.color, { entra = 0.4, brillo = 1.8, alto = 0.56, alfa = { 0.1, 0.2, 0.4, 1 } })
		Vfx.lamina("FxSelloLanza", Vfx.hacia(cielo, mira), 2, r, 1.9, d.color, { entra = 0.4, gira = -1, brillo = 2.6, alfa = { 0, 0, 0.1, 1 } })
		Vfx.halo(cielo, r * 1.6, d.color2, 0.9, 1.4)
		Vfx.alumbra(s + ARRIBA * 13, 56, d.color, 4, 1.9)
		task.wait(0.38)
		for tanda = 1, 5 do
			local ultima = tanda == 5
			local n = if ultima then 0 else 2 + (if d.rework > 0 then 1 else 0)
			for i = 1, n do
				local a = tanda * 2.4 + i / n * math.pi * 2
				local fuera = V(math.cos(a), 0, math.sin(a))
				local p = s + fuera * r * azar:NextNumber(0.35, 0.86)
				task.delay(i * 0.02, function()
					Vfx.clava("Lanza", p, azar:NextNumber(1.6, 2.1), fuera, {
						color = d.color, velo = if (i + tanda) % 2 == 0 then ORO else VIOLETA, claro = 0.6, grueso = 1.5, hondo = 0.04, ladeo = 0.16, queda = (5 - tanda) * 0.25 + 0.5, alto = 28,
						alLlegar = function()
							Vfx.piso("FxAro", p, 1.5, 8, 0.34, d.color2, { brillo = 2.4 })
							Vfx.estrella(p + ARRIBA * 2, 8, d.color, 0.2)
							Vfx.piso("FxGrietas", p, 1.8, 5.5, 1, d.color, { entra = 0.06, brillo = 2.4, alfa = { 0, 0.1, 0.5, 1 }, giro = a })
							chispas(p + ARRIBA, ARRIBA, 5, 44, 60, d.color, d.color2)
							polvo(p, 2, 2)
						end,
					})
				end)
			end
			if ultima then
				Vfx.clava("Lanza", s, 3.7, d.dir, {
					color = d.color, velo = ORO, claro = 0.6, grueso = 1.6, hondo = 0.06, queda = 0.55, alto = 30,
					alLlegar = function()
						Vfx.pilar(s, 4.4 + d.rework * 0.5, 64, d.color, d.color2, 0.5)
						taladro(s - ARRIBA * 2, ARRIBA, 26, 2.6, d.color2, 0.7)
						Vfx.crater(s, r * 0.6, d.color, TIERRA, 0.9)
						Vfx.fogonazo(s + ARRIBA * 4, 16, d.color, 0.36)
						Vfx.piso("FxAro", s, 3, r * 1.3, 0.5, d.color, { brillo = 2.4 })
						Vfx.piso("FxOndas", s, 3, r * 1.2, 0.7, d.color2, { brillo = 1.6, alto = 0.58 })
						chispas(s + ARRIBA, ARRIBA, 18, 84, 66, d.color, d.color2)
						sonido("golpazo", s, 0.8, 1.2)
						sacudir(0.7, s)
					end,
				})
			else
				Vfx.piso("FxOndas", s, r * 0.5, r * 1.02, 0.4, d.color2, { brillo = 1.2, alto = 0.54 })
			end
			sonido("filo", s, 0.9 + tanda * 0.1, 0.9)
			sacudir(0.2, s)
			task.wait(0.25)
		end
	end,
}

-- Cuarto golpe seguido: tres puntas en abanico que rompen un anillo de luz
function Lanza.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d) + ARRIBA * 0.4
	local largo = math.max(d.alcance, 12) * 1.12
	local frente = CFrame.lookAt(c, c + d.dir)
	Vfx.lamina("FxSelloLanza", frente * CFrame.new(0, 0.4, -3.5) * A(math.pi / 2, 0, 0), 2, 6.6 + d.rework, 0.6, d.color2, { entra = 0.1, gira = 4, brillo = 2.8, alfa = { 0, 0, 0.1, 1 } })
	for i = -1, 1 do -- tres lanzas de luz salen por el sello
		local dir = A(0, math.rad(12 * i), 0) * d.dir
		local fin = c + dir * largo * (if i == 0 then 1.1 else 0.95)
		local color = if i == 0 then d.color else VIOLETA
		Vfx.lanza("Lanza", CFrame.lookAt(c + dir * 5, fin + dir * 9), CFrame.lookAt(fin - dir * 5, fin + dir * 9), V(1.4, 1.4, 1) * (if i == 0 then 1.25 else 0.9), 0.08, {
			color = color, velo = if i == 0 then ORO else VIOLETA, claro = 0.5, estilo = Enum.EasingStyle.Linear, queda = 0.16,
		})
		Vfx.raya("FxCintaFilo", c, fin + dir * 2, if i == 0 then 5 else 3.4, color, 0.34, { entra = 0.08, brillo = 2.6, w0 = 0.15 })
	end
	taladro(c, d.dir, largo, 1.05, d.color2, 0.34)
	Vfx.aro(c + d.dir * 4, d.dir, 4.6, d.color, 0.26, 2.4)
	Vfx.aro(c + d.dir * largo * 0.6, d.dir, 6.4, d.color2, 0.36, 2.4)
	local p = c + d.dir * largo
	Vfx.fogonazo(p, 9 + d.rework * 1.5, d.color, 0.26)
	Vfx.piso("FxGrietas", c + d.dir * largo * 0.55, 3, 8, 0.8, d.color, { entra = 0.08, brillo = 2.4, alfa = { 0, 0.1, 0.5, 1 } })
	chispas(p, d.dir, 12, 80, 34, d.color, d.color2)
	rachas(c + d.dir * 6, d.dir, 4, 8, 60, 14, d.color)
	sonido("golpazo", p, 1.4, 0.8)
	sonido("filo", p, 0.9)
	sacudir(0.35, p)
end

-- Remate: seis lanzas gigantes se cierran sobre el punto como una corona y sube una columna
function Lanza.remate(p: Vector3, c1: Color3, c2: Color3, _dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloLanza", s, 2, 12, 1.6, c2, { entra = 0.18, gira = -1, brillo = 2.2, alfa = { 0, 0.1, 0.15, 1 } })
	Vfx.estrella(s + ARRIBA * 3, 11, c1, 0.26)
	for i = 1, 6 do
		task.delay(0.05 + i * 0.035, function()
			local fuera = A(0, i / 6 * math.pi * 2, 0).LookVector
			local abajo = (-ARRIBA - fuera * 0.8).Unit
			local fin = s + ARRIBA * 1.2 + fuera * 1.5
			local de = fin - abajo * 34
			Vfx.raya("FxCintaFilo", de, fin, 5, if i % 2 == 0 then c1 else c2, 0.34, { entra = 0.12, brillo = 2.4, w0 = 0.1 })
			Vfx.lanza("Lanza", CFrame.lookAlong(de, abajo, fuera), CFrame.lookAlong(fin - abajo * LARGO * 1.5, abajo, fuera), 1.7, 0.12, {
				color = c1, velo = if i % 2 == 0 then ORO else VIOLETA, claro = 0.62, estilo = Enum.EasingStyle.Linear, queda = 0.75,
				alLlegar = function()
					chispas(fin, ARRIBA, 4, 50, 60, c1, c2)
					sonido("filo", s, 0.9 + i * 0.08, 0.7)
				end,
			})
		end)
	end
	task.wait(0.4)
	Vfx.pilar(s, 3.2, 74, c1, c2, 0.55)
	Vfx.fogonazo(s + ARRIBA * 4, 17, c1, 0.4)
	Vfx.crater(s, 8.5, c1, TIERRA, 0.8)
	Vfx.piso("FxAro", s, 3, 18, 0.5, c2, { brillo = 2.4 })
	chispas(s + ARRIBA, ARRIBA, 20, 92, 70, c1, c2)
	sonido("golpazo", s, 0.75, 1.3)
	sacudir(0.8, s)
end

return Lanza
