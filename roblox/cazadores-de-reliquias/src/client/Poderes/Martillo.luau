--!strict
-- Martillo: el piso se rompe y arde por dentro; el último ataque es un martillo del tamaño de una casa.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local BRASA, LAVA, ORO, BLANCO = Color3.fromRGB(255, 96, 22), Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 186, 60), Color3.new(1, 1, 1)
local TARDE = Color3.fromRGB(236, 176, 140)
local TIERRA = Vfx.TIERRA
local ROCAS = { "Roca1", "Roca2", "Roca3" }
local chispas, rachas, polvo = Vfx.chispas, Vfx.rachas, Vfx.polvo

local Martillo = {}
Martillo.usa = { kits = { "PoderRoca" }, dibujos = { "FxRoca", "FxLlamarada" } }

-- Roca que revienta el piso, con las grietas encendidas.
local function sale(nombre: string, p: Vector3, giro: number, k: Vector3 | number, queda: number)
	Vfx.brota(nombre, CFrame.new(Vfx.suelo(p)) * A(0, giro, 0), k, { queda = queda, calor = 0.3, ardor = BRASA, color = LAVA, tinte = TIERRA, brillo = LAVA, trozo = "FxRoca", pedazos = ROCAS })
end
local function hacia(dir: Vector3): number -- cuánto girar algo que mira a -Z para que mire a `dir`
	return math.atan2(-dir.X, -dir.Z)
end
-- El piso cuarteado con lava que se va apagando.
local function rajado(p: Vector3, r: number, t: number)
	Vfx.piso("FxGrietas", p, r * 0.35, r, t, BRASA, { entra = 0.1, brillo = 3, alfa = { 0, 0, 0.35, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.piso("FxGrietas", p, r * 0.3, r * 0.72, t * 0.8, ORO, { entra = 0.1, brillo = 3, alfa = { 0, 0.1, 0.6, 1 }, giro = azar:NextNumber(0, 6), alto = 0.55 })
end
local function brasas(p: Vector3, n: number, radio: number, fuerza: number)
	Vfx.motas("FxBrillo", CFrame.new(p), { n = n, color = BRASA, color2 = ORO, area = V(radio, 0.5, radio), tam = { 0.9, 0.7, 0 }, vida = { 0.5, 1.3 }, vel = { fuerza * 0.4, fuerza }, abre = 26, freno = 1.4, cae = -5, brillo = 3 })
end

Martillo.ataques = {
	-- Mazazo: baja de arriba y raja el piso
	function(d: Vfx.Datos)
		local lado = Vfx.otroLado(d)
		task.wait(0.11)
		Vfx.tajo(Vfx.mirando(d, 52 * lado) * CFrame.new(0, 1.2, -1), d.alcance * 0.92, 124 * lado, -30 * lado, 6.4, d.color, d.color2, 0.34, { entra = 0.1, brillo = 1.2, crece = 1.04, grueso = 0.7 })
		task.wait(0.09)
		local c = Vfx.centroDe(d)
		local p = c + d.dir * d.alcance * 0.66
		local s = Vfx.suelo(p)
		Vfx.crater(p, 4.4 + d.rework * 0.5, d.color2, TIERRA, 0.7)
		rajado(p, 6.4 + d.rework, 0.9)
		Vfx.piso("FxAro", p, 1.4, d.alcance * 0.85, 0.34, d.color, { brillo = 2.4 })
		Vfx.fogonazo(p, 8.5 + d.rework, d.color2, 0.26)
		Vfx.corte(p + ARRIBA * 2, d.alcance * 1.1, 90 + 35 * lado, d.color, 0.22)
		sale(if lado > 0 then "OlaRoca1" else "OlaRoca2", p + d.dir * 2.4, hacia(d.dir) + lado * 0.3, 0.6 + d.rework * 0.08, 0.3)
		Vfx.vuelan(ROCAS, s + ARRIBA, 4 + d.rework, 5, 0.42, 0.6, { hacia = d.dir * 0.6, tinte = TIERRA })
		chispas(p, d.dir + ARRIBA * 0.8, 8, 54, 46, d.color, d.color2)
		polvo(s, 5, 3.6)
		if d.rework > 0 then -- despierta: lajas a los lados del golpe
			local ancho = d.dir:Cross(ARRIBA)
			for i = -1, 1, 2 do
				sale("OlaRoca1", p + ancho * i * 3.4 + d.dir, hacia(d.dir) - i * 0.4, 0.62 + d.rework * 0.14, 0.4)
			end
			brasas(s, 6 + d.rework * 3, 5, 18)
		end
		sonido("golpazo", p, 1.15 + azar:NextNumber(0, 0.15), 0.9)
		sonido("rocas", p, 1.3, 0.4)
		sacudir(0.3, p)
	end,
	-- Terremoto: el piso entero se levanta en corona y se queda ardiendo
	function(d: Vfx.Datos)
		local r = d.radio
		Vfx.piso("FxSelloMartillo", d.pos, 2, r * 0.6, 0.8, d.color, { entra = 0.24, gira = 0.9, brillo = 2 })
		Vfx.junta(d.pos + ARRIBA, 8, 7, d.color, 0.26)
		sonido("retumbo", d.pos, 1.2, 0.8)
		task.wait(0.31)
		local s = Vfx.suelo(Vfx.centroDe(d))
		sale("FlorRoca", s, azar:NextNumber(0, 6), V(r / 15.4, 0.42 + d.rework * 0.05, r / 15.4), 0.75)
		for i = 1, 6 do -- la primera ola, chica y adentro
			local fuera = A(0, i / 6 * math.pi * 2 + 0.4, 0).LookVector
			sale(if i % 2 == 0 then "OlaRoca1" else "OlaRoca2", s + fuera * r * 0.45, hacia(fuera), 0.5 + (i % 3) * 0.08, 0.35 + i * 0.03)
		end
		rajado(s, r * 1.05, 1.5)
		Vfx.piso("FxAro", s, 3, r * 1.25, 0.45, d.color, { brillo = 2.4 })
		task.delay(0.1, function()
			Vfx.piso("FxAro", s, 3, r * 1.1, 0.5, d.color2, { brillo = 2 })
		end)
		Vfx.piso("FxOndas", s, 3, r * 1.2, 0.8, d.color2, { brillo = 1.5, alto = 0.6 })
		Vfx.vuelan(ROCAS, s + ARRIBA, 10 + d.rework * 2, r * 0.7, 0.7, 0.9, { tinte = TIERRA })
		brasas(s, 16 + d.rework * 6, r * 1.2, 26)
		for i = 1, 8 do
			local fuera = A(0, i / 8 * math.pi * 2, 0).LookVector
			polvo(s + fuera * r * 0.8, 2, 3)
		end
		if d.rework > 0 then -- despierta: la lava sale por las orillas
			for i = 1, 3 + d.rework do
				task.delay(0.1 + i * 0.05, function()
					local p = s + A(0, i / (3 + d.rework) * math.pi * 2, 0).LookVector * r * 0.82
					Vfx.motas("FxLlamarada", CFrame.new(p + ARRIBA * 2.4), { n = 1, color = BRASA, color2 = ORO, tam = { 6, 8, 7 }, vida = { 0.6, 0.8 }, brillo = 2, suma = 0.6 })
				end)
			end
		end
		sonido("golpazo", s, 0.75, 1.3)
		sonido("derrumbe", s, 1.1, 0.9)
		sacudir(0.8, s)
	end,
	-- Golpe ascendente: el martillo sube y el piso le sigue
	function(d: Vfx.Datos)
		task.wait(0.08)
		local c = Vfx.centroDe(d)
		Vfx.tajo(Vfx.mirando(d, 82), d.alcance * 0.92, -46, 128, 6.4, d.color, d.color2, 0.36, { entra = 0.1, brillo = 1.15, crece = 1.08 })
		if d.rework > 0 then
			Vfx.tajo(Vfx.mirando(d, 98), d.alcance * 0.8, -40, 118, 3.4, BLANCO, d.color, 0.3, { entra = 0.12, crece = 1.2 })
		end
		task.wait(0.05)
		local p, giro = c + d.dir * d.alcance * 0.62, hacia(d.dir)
		sale("ColumnaRoca", p, giro + azar:NextNumber(-0.4, 0.4), V(1.15, 1.15 + d.rework * 0.12, 1.15), 0.55)
		local ancho = d.dir:Cross(ARRIBA)
		for i = -1, 1, 2 do
			task.delay(0.04, sale, "OlaRoca3", p + ancho * i * d.alcance * 0.4, giro - i * 1.2, 0.72 + d.rework * 0.08, 0.42)
		end
		local s = Vfx.suelo(p)
		Vfx.raya("FxCintaEnergia", s, s + ARRIBA * 24, 7, d.color2, 0.36, { entra = 0.1, veces = 1.4, corre = 3, brillo = 1.8, w0 = 1.2, suma = 0.8 })
		Vfx.raya("FxCintaEnergia", s, s + ARRIBA * 27, 3, ORO, 0.3, { entra = 0.09, corre = 3.6, brillo = 3 })
		Vfx.fogonazo(p + ARRIBA * 3, 11, d.color, 0.28)
		Vfx.piso("FxAro", s, 2, d.alcance, 0.36, d.color, { brillo = 2.2 })
		rajado(s, 8, 1)
		Vfx.vuelan(ROCAS, s + ARRIBA * 2, 9 + d.rework * 2, 7, 0.6, 1, { hacia = ARRIBA * 1.4, tinte = TIERRA })
		chispas(p, ARRIBA, 14, 88, 24, d.color, d.color2)
		rachas(p, ARRIBA, 4, 8, 60, 16, d.color)
		brasas(s, 10, 6, 34)
		sonido("golpazo", p, 1, 1)
		sonido("rocas", p, 1, 0.8)
		sacudir(0.5, p)
	end,
	-- Juicio del Titán: del cielo cae un martillo gigante
	function(d: Vfx.Datos)
		local r, s = d.radio, Vfx.suelo(d.punto)
		local cielo = s + ARRIBA * 46
		Cine.oscurecer(s, TARDE, 1.9)
		Vfx.piso("FxSelloMartillo", s, r * 0.4, r * 0.95, 1.2, d.color2, { entra = 0.4, gira = 0.6, brillo = 2.2, alfa = { 0.1, 0, 0.1, 1 } })
		Vfx.piso("FxAro", s, r * 1.7, r * 0.5, 0.35, d.color, { entra = 0.55, brillo = 2.2, alfa = { 0.7, 0.2, 0.1, 1 }, alto = 0.56 })
		Vfx.lamina("FxSelloMartillo", CFrame.new(cielo) * A(math.pi, 0, 0), 3, r * 1.1, 0.9, d.color, { entra = 0.4, gira = 1.4, brillo = 2.6 })
		Vfx.alumbra(s + ARRIBA * 14, 56, d.color, 5, 1.7)
		for i = 1, 5 do -- las piedras empiezan a flotar
			task.delay(0.1 + i * 0.1, function()
				Vfx.motas("FxRoca", CFrame.new(s), { n = 2, color = TIERRA, area = V(r * 1.4, 0.5, r * 1.4), tam = { 1.2, 1.4, 0 }, vida = { 0.5, 0.8 }, vel = { 5, 12 }, abre = 8, brillo = 1.4, suma = 0.2, gira = { -90, 90 } })
			end)
		end
		sonido("retumbo", s, 0.8)
		sonido("ascenso", s, 0.8, 0.7)
		task.wait(0.76)
		Vfx.clava("Martillo", s, 5.2 + d.rework * 0.35, d.dir, {
			color = LAVA, velo = LAVA, claro = 0.66, ladeo = 0.1, queda = 0.75, alto = 44,
			alLlegar = function()
				sale("FlorRoca", s, azar:NextNumber(0, 6), V(r / 15.2, 0.9 + d.rework * 0.1, r / 15.2), 0.95)
				Vfx.crater(s, r * 0.75, d.color2, TIERRA, 1.2)
				rajado(s, r * 1.25, 1.9)
				Vfx.fogonazo(s + ARRIBA * 5, 20, d.color, 0.4)
				Vfx.piso("FxAro", s, 4, r * 1.7, 0.55, d.color, { brillo = 2.6 })
				task.delay(0.09, function()
					Vfx.piso("FxAro", s, 4, r * 1.4, 0.6, d.color2, { brillo = 2 })
				end)
				Vfx.piso("FxOndas", s, 4, r * 1.5, 0.9, d.color2, { brillo = 1.7, alto = 0.6 })
				Vfx.vuelan(ROCAS, s + ARRIBA * 2, 12 + d.rework * 2, r * 0.9, 0.95, 1.1, { tinte = TIERRA })
				chispas(s + ARRIBA, ARRIBA, 22, 96, 66, d.color, d.color2)
				brasas(s, 22, r * 1.2, 34)
				polvo(s, 12, r * 0.7)
				for i = 1, 4 + d.rework * 2 do
					local p = s + A(0, i * 1.7, 0).LookVector * r * azar:NextNumber(0.4, 0.75)
					task.delay(0.08 + i * 0.05, function()
						Vfx.motas("FxLlamarada", CFrame.new(p + ARRIBA * 3), { n = 1, color = BRASA, color2 = ORO, tam = { 7, 10, 8 }, vida = { 0.6, 0.9 }, brillo = 2, suma = 0.6 })
					end)
				end
				sonido("golpazo", s, 0.6, 1.6)
				sonido("derrumbe", s, 0.8, 1.2)
				sonido("explosion", s, 0.8, 0.8)
				sacudir(1.1, s)
			end,
		})
	end,
}

-- Cuarto golpe seguido: la grieta corre hacia adelante levantando lajas cada vez más grandes
function Martillo.cierre(d: Vfx.Datos)
	local c = Vfx.centroDe(d)
	local giro = hacia(d.dir)
	local p = c + d.dir * d.alcance * 0.6
	Vfx.tajo(Vfx.mirando(d, 86), d.alcance * 0.95, 126, -40, 6.6, d.color, d.color2, 0.34, { entra = 0.07, brillo = 1.2 })
	Vfx.crater(p, 5.4, d.color2, TIERRA, 0.9)
	rajado(p, 9.5, 1.2)
	Vfx.fogonazo(p, 13 + d.rework * 1.5, d.color, 0.3)
	Vfx.piso("FxAro", p, 2, 14, 0.42, d.color, { brillo = 2.4 })
	Vfx.vuelan(ROCAS, p + ARRIBA, 8, 7, 0.6, 0.8, { hacia = d.dir, tinte = TIERRA })
	chispas(p, d.dir + ARRIBA, 16, 78, 50, d.color, d.color2)
	brasas(p, 12, 8, 30)
	polvo(p, 7, 6)
	sonido("golpazo", p, 0.85, 1.2)
	sonido("derrumbe", p, 1.3, 0.7)
	sacudir(0.6, p)
	for i, nombre in { "OlaRoca1", "OlaRoca2", "OlaRoca3" } do
		sale(nombre, c + d.dir * (d.alcance * 0.45 + i * 3.1), giro + azar:NextNumber(-0.15, 0.15), 0.62 + i * 0.05, 0.5 - i * 0.04)
		task.wait(0.05)
	end
end

-- Remate: tres martillazos del cielo en el mismo punto, el último el doble de grande
function Martillo.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloMartillo", s, 3, 13, 1.7, c1, { entra = 0.18, gira = 0.8, brillo = 2.2, alfa = { 0, 0.1, 0.15, 1 } })
	for i = 1, 3 do
		local ultimo = i == 3
		local k = if ultimo then 4.4 else 2.3
		local donde = if ultimo then s else s + dir:Cross(ARRIBA) * (i * 2 - 3) * 6
		task.delay((i - 1) * 0.16, function()
			Vfx.clava("Martillo", donde, k, dir, {
				color = LAVA, velo = ORO, claro = 0.72, ladeo = if ultimo then 0.08 else 0.2, queda = if ultimo then 0.6 else 0.45, alto = 36,
				alLlegar = function()
					Vfx.crater(donde, k * 2.1, c2, TIERRA, 0.9)
					rajado(donde, k * 2.9, 1.3)
					Vfx.fogonazo(donde + ARRIBA * 3, k * 4, c1, 0.34)
					Vfx.piso("FxAro", donde, 3, k * 4.4, 0.5, c1, { brillo = 2.4 })
					Vfx.vuelan(ROCAS, donde + ARRIBA, 3 + i * 2, 6, 0.6, 0.9, { tinte = TIERRA })
					chispas(donde + ARRIBA, ARRIBA, 6 * i, 84, 66, c1, c2)
					if ultimo then
						sale("FlorRoca", s, azar:NextNumber(0, 6), V(0.72, 0.7, 0.72), 0.7)
						Vfx.pilar(s, 3.2, 60, ORO, c2, 0.5)
						brasas(s, 20, 12, 40)
						sonido("derrumbe", s, 0.9, 1)
					end
					sonido("golpazo", s, 1.1 - i * 0.16, 0.8 + i * 0.2)
					sacudir(0.3 * i, s)
				end,
			})
		end)
	end
end

return Martillo
