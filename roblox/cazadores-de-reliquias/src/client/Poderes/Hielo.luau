--!strict
-- Hielo: dagas de escarcha, olas de cristal que revientan el piso y la flor gigante de la Ventisca.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir
local V, A = Vector3.new, CFrame.Angles
local ARRIBA = Vector3.new(0, 1, 0)
local HONDO, FRIO, NIEVE = Color3.fromRGB(38, 104, 220), Color3.fromRGB(96, 196, 255), Color3.fromRGB(226, 248, 255)
local NOCHE = Color3.fromRGB(120, 160, 240)
local PEDAZOS = { "Pedazo", "PedazoB" }

-- Copos que salen volando.
local function copos(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number)
	Vfx.motas("FxCopo", Vfx.hacia(pos, dir), { n = n, color = FRIO, color2 = NIEVE, tam = { tam, tam * 0.7, 0 }, vida = { 0.4, 0.9 }, vel = { fuerza * 0.4, fuerza }, abre = abre, freno = 2, cae = 6, giro = { 0, 360 }, gira = { -160, 160 }, brillo = 2.2, suma = 0.9 })
end
local function vaho(pos: Vector3, radio: number, n: number, t: number)
	Vfx.vaho(pos, radio, n, t, HONDO, FRIO)
end
-- Un puñado de cristales que revienta el piso.
local function racimo(nombre: string, p: Vector3, giro: number, k: number, queda: number)
	Vfx.brota(nombre, CFrame.new(Vfx.suelo(p)) * A(0, giro, 0), k, { queda = queda, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS })
end
-- Carámbano que cae de la nube, se clava y deja cristales.
local function cae(fin: Vector3, alto: number, k: number, queda: number, color: Color3)
	local ladeo = A(azar:NextNumber(-0.16, 0.16), azar:NextNumber(0, 6), azar:NextNumber(-0.16, 0.16))
	local a = CFrame.new(fin) * ladeo * CFrame.new(0, 8.4 * k, 0)
	local de = CFrame.new(fin) * ladeo * CFrame.new(0, alto, 0)
	Vfx.raya("FxCintaHielo", de.Position, fin, 3.4 * k, color, 0.3, { entra = 0.1, veces = 1.5, brillo = 2.4 })
	Vfx.lanza("Carambano", de, a, k, 0.12, {
		color = NIEVE, estilo = Enum.EasingStyle.Linear, queda = 0.28,
		alLlegar = function()
			Vfx.piso("FxAro", fin, 1, 5.5 * k, 0.32, color, { brillo = 2 })
			Vfx.motas("FxEstallido", CFrame.new(fin + ARRIBA * 1.5), { n = 1, color = color, tam = { 5 * k, 9 * k }, vida = { 0.26 }, giro = { 0, 360 }, brillo = 2.6, z = 1 })
			racimo(if azar:NextNumber() < 0.5 then "RacimoB" else "RacimoC", fin, azar:NextNumber(0, 6), k * 0.85, queda)
			copos(fin + ARRIBA, ARRIBA, 4, 16, 60, 1)
			sonido("chasquido", fin, 1.6, 0.4)
		end,
	})
end
-- La flor: tres coronas de cristal que se abren una tras otra, y su corazón.
local function flor(s: Vector3, k: number, queda: number, corazon: boolean)
	local giro = azar:NextNumber(0, 6)
	local capas = { "FlorFuera", "FlorMedio", "FlorDentro", if corazon then "FlorCorazon" else nil }
	for i, nombre in capas do
		task.delay((i - 1) * 0.06, function()
			Vfx.brota(nombre, CFrame.new(s) * A(0, giro + i * 0.5, 0), k, { entra = 0.16, queda = queda - (i - 1) * 0.06, calor = 0.34, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS, desde = V(0.25, 0.1, 0.25) })
		end)
	end
end
-- Todo revienta: fogonazo, onda, grietas de luz, copos y vaho.
local function quiebre(s: Vector3, radio: number, color: Color3)
	local p = s + ARRIBA * radio * 0.25
	Vfx.fogonazo(p, radio * 1.1, color, 0.4)
	Vfx.motas("FxRayos", CFrame.new(p), { n = 1, color = color, tam = { radio * 0.8, radio * 2.4 }, vida = { 0.3 }, giro = { 0, 360 }, brillo = 2.4, z = 1 })
	Vfx.piso("FxAro", s, radio * 0.3, radio * 1.25, 0.5, color, { brillo = 2.2 })
	copos(p, ARRIBA, 18, radio * 2.4, 90, 1.5)
	vaho(p, radio * 0.6, 7, 1.3)
	sonido("hielo", s, 0.8, 1.6)
	sonido("choque", s, 1.5, 0.7)
end

local Hielo = {}
Hielo.usa = { kits = { "Hielo" }, dibujos = { "FxCopo", "FxCristal", "FxCintaHielo" } }
Hielo.ataques = {
	-- Esquirla: la daga se forma en la mano y sale con un destello
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 2.8
		Vfx.estrella(p, 6 + d.rework * 1.6, d.color, 0.2)
		Vfx.halo(p, 5.5, d.color, 0.2)
		Vfx.aro(p, d.dir, 2.6 + d.rework * 0.7, d.color, 0.24)
		copos(p, d.dir, 4 + d.rework * 2, 26, 34, 0.9)
		sonido("chasquido", d.pos, 1.8, 0.6)
	end,
	-- Picos de hielo: una ola de cristales cada vez más altos
	function(d: Vfx.Datos)
		Vfx.piso("FxSelloHielo", d.pos, 1, 6.5, 0.7, d.color, { entra = 0.2, gira = 0.9, brillo = 1.8 })
		copos(d.pos, ARRIBA, 6, 10, 80, 0.9)
		task.wait(0.2)
		local s = Vfx.suelo(Vfx.centroDe(d))
		local boca = s + d.dir * 3 + ARRIBA * 1.6
		Vfx.fogonazo(boca, 9, d.color)
		sonido("hielo", s, 1, 1.4)
		sacudir(0.45, s)
		local ancho = d.radio / 5
		for i, q in { { 0.17, 1 }, { 0.39, 1 }, { 0.63, 0.94 }, { 0.88, 0.8 } } do
			task.delay((i - 1) * 0.045, function()
				local p = s + d.dir * d.alcance * q[1]
				local alto = 1 + d.rework * 0.08
				Vfx.brota(`Ola{i}`, CFrame.lookAt(p, p + d.dir), V(ancho * q[2], alto, 1), { entra = 0.12, queda = 0.85 + i * 0.05, calor = 0.26, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS, desde = V(0.5, 0.05, 0.3) })
				Vfx.piso("FxGrietas", p, 2, 5 + i, 1.1, d.color, { entra = 0.12, brillo = 2.4, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
				Vfx.halo(p + ARRIBA * (2 + i), 9 + i * 2.5, d.color, 0.26, 1.2)
				copos(p + ARRIBA * (1 + i), d.dir + ARRIBA, 5, 26, 60, 1.1)
				vaho(p, 3.4 + i * 0.7, 3, 1)
				if d.rework > 0 then -- despierta: también brotan a los lados
					local lado = V(-d.dir.Z, 0, d.dir.X)
					for _, k in { -1, 1 } do
						racimo(if i > 2 then "RacimoB" else "RacimoC", p + lado * k * (d.radio * 0.8) - d.dir * 2.5, azar:NextNumber(0, 6), 0.8 + d.rework * 0.12, 0.8)
					end
				end
				if i > 1 then
					sonido("chasquido", p, 1.7 - i * 0.2, 0.5)
				end
			end)
		end
		if d.rework >= 2 then
			task.wait(0.24)
			flor(s + d.dir * d.alcance * 0.97, 0.5, 0.8, true)
		end
	end,
	-- Paso helado: patina dejando una pista de hielo y revienta al llegar
	function(d: Vfx.Datos)
		local s, fin = Vfx.suelo(d.pos), d.pos + d.dir * d.largo
		local lado = V(-d.dir.Z, 0, d.dir.X)
		Vfx.fogonazo(d.pos, 7, d.color, 0.28)
		sonido("soplo", d.pos, 1.1)
		sonido("hielo", d.pos, 1.5, 0.6)
		Vfx.raya("FxCintaHielo", d.pos, fin, 5, d.color, 0.5, { entra = 0.14, veces = 2, brillo = 2, w0 = 0.3 })
		Vfx.raya("FxCintaViento", d.pos, fin, 8, FRIO, 0.4, { entra = 0.12, veces = 2, corre = -3, brillo = 1.8 })
		local raiz = if d.quien then d.quien:FindFirstChild("HumanoidRootPart") else nil
		if raiz and raiz:IsA("BasePart") then
			Vfx.prende(raiz, CFrame.new(), "FxHumo", { cada = 46, dura = 0.3, color = HONDO, color2 = FRIO, tam = { 2.5, 4.5, 5 }, vida = { 0.35, 0.65 }, vel = { 1, 4 }, abre = 180, brillo = 1.4, suma = 0.6, alfa = { 0.1, 0.4, 1 }, giro = { 0, 360 } })
			Vfx.prende(raiz, CFrame.new(), "FxCopo", { cada = 26, dura = 0.3, color = FRIO, color2 = NIEVE, tam = { 1.1, 0.7, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, brillo = 2.2, cae = 8, giro = { 0, 360 }, gira = { -160, 160 } })
		end
		local n = 5
		for i = 1, n do
			task.delay(i * 0.03, function()
				local p = s + d.dir * (d.largo * (i - 0.4) / n)
				Vfx.brota("Losas", CFrame.new(p + ARRIBA * 0.06) * A(0, azar:NextNumber(0, 6), 0), V(0.36, 0.7, 0.36), { entra = 0.1, queda = 1.05, calor = 0.3, sale = "apaga" })
				Vfx.aro(p + ARRIBA * 3, d.dir, 3.4 + i * 0.35, d.color, 0.3, 1.6)
				for _, k in { -1, 1 } do
					racimo(if (i + k) % 3 == 0 then "RacimoB" else "RacimoC", p + lado * k * azar:NextNumber(3.6, 5), azar:NextNumber(0, 6), azar:NextNumber(0.7, 1) + d.rework * 0.1, 0.75)
				end
			end)
		end
		task.wait(0.2)
		local q = Vfx.suelo(fin)
		Vfx.fogonazo(q + ARRIBA * 3, 9, d.color)
		for i = 1, 5 do -- corona donde se detiene
			local a = i / 5 * math.pi * 2
			racimo("RacimoB", q + V(math.cos(a), 0, math.sin(a)) * d.radio * 0.72, a, 0.8, 0.6)
		end
		Vfx.piso("FxAro", q, 2, d.radio * 1.3, 0.4, d.color, { brillo = 2 })
		vaho(q + ARRIBA, 5, 5, 1)
		sacudir(0.3, q)
	end,
	-- Ventisca: se abre una flor de cristal bajo una nube que llueve carámbanos; con el último golpe todo se rompe
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 19
		Cine.oscurecer(s, NOCHE, 2.9)
		Vfx.piso("FxSelloHielo", s, 2, r, 2.7, d.color, { entra = 0.36, gira = 1.5, brillo = 1.7, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.25, 0.4, d.color, { brillo = 1.6, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } }) -- el frío se junta al centro
		sonido("viento", s, 0.9, 1.4)
		sonido("magia", s, 1.4, 0.5)
		local cielo = s + ARRIBA * 27
		Vfx.brota("Nube", CFrame.new(cielo), V(k * 1.5, 1.35, k * 1.5), { entra = 0.4, queda = 2.05, calor = 0.7, sale = "apaga", desde = V(0.1, 0.1, 0.1) })
		Vfx.motas("FxHumo", CFrame.new(cielo + ARRIBA * 1.5), { cada = 12, dura = 2.1, color = FRIO, color2 = NIEVE, area = V(r * 1.3, 2, r * 1.3), tam = { 8, 13, 15 }, vida = { 0.7, 1.1 }, vel = { 1, 4 }, abre = 90, brillo = 1.5, suma = 0.7, alfa = { 0.2, 0.3, 1 }, giro = { 0, 360 } })
		Vfx.motas("FxCopo", CFrame.new(cielo - ARRIBA * 3), { cada = 34, dura = 2.1, color = FRIO, color2 = NIEVE, area = V(r * 1.8, 2, r * 1.8), tam = { 1.3, 1.2, 0.6 }, vida = { 1, 1.7 }, vel = { 0, 3 }, abre = 180, cae = 17, brillo = 2, giro = { 0, 360 }, gira = { -120, 120 } })
		task.wait(0.36)
		Vfx.fogonazo(s + ARRIBA * 6, r * 1.1, d.color, 0.42)
		flor(s, k * 0.96, 1.92, true)
		Vfx.alumbra(s + ARRIBA * 13, 52, NIEVE, 5, 2.3)
		Vfx.crater(s, 6, d.color, Color3.fromRGB(170, 214, 240), 1.6)
		sonido("hielo", s, 0.75, 1.8)
		sacudir(0.8, s)
		for golpe = 1, 5 do
			Vfx.piso("FxOndas", s, r * 0.35, r * 1.12, 0.6, d.color, { brillo = 1.6, alto = 0.56, giro = golpe })
			if golpe % 2 == 1 then
				Vfx.orbitas(s + ARRIBA * 2, 2 + d.rework, r * 1.05, 15, 1, d.color, FRIO)
			end
			for i = 1, 3 do
				local a, lejos = azar:NextNumber(0, 6.28), r * azar:NextNumber(0.55, 1)
				task.delay(i * 0.09, cae, s + V(math.cos(a) * lejos, 0, math.sin(a) * lejos), 26, azar:NextNumber(0.75, 1.15), 0.45, d.color)
			end
			sonido("viento", s, 1 + golpe * 0.06, 0.6)
			task.wait(0.4)
		end
		quiebre(s, r, d.color)
		Vfx.pilar(s, r * 0.28, 60, d.color, FRIO, 0.35)
		Vfx.orbitas(s + ARRIBA * 3, 5, r * 1.3, 18, 0.9, d.color, FRIO)
		sacudir(1.1, s)
	end,
}

-- Punzada helada: una lanza de cristal que se rompe en la punta
function Hielo.cerca(d: Vfx.Datos)
	task.wait(0.08)
	local c = Vfx.centroDe(d)
	local fin = c + d.dir * d.alcance
	Vfx.raya("FxCintaHielo", c + d.dir, fin, 3.6, d.color, 0.24, { entra = 0.05, brillo = 2.6, w0 = 0.2 })
	Vfx.lanza("Daga", CFrame.lookAt(c + d.dir * 2, fin), CFrame.lookAt(fin - d.dir * 3, fin + d.dir), V(1, 1, 1.25) * (1 + d.rework * 0.12), 0.07, {
		color = NIEVE, velo = NIEVE, claro = 0.3, sentido = Enum.EasingDirection.Out,
		alLlegar = function()
			Vfx.fogonazo(fin - d.dir, 5.5 + d.rework, d.color, 0.24)
			Vfx.quiebra(CFrame.lookAt(fin - d.dir * 3, fin), V(2, 2, 6), "FxCristal", d.color, 9 + d.rework * 3)
			copos(fin, d.dir, 4, 22, 50, 0.9)
		end,
	})
	Vfx.aro(c + d.dir * d.alcance * 0.55, d.dir, 2.8 + d.rework * 0.5, d.color, 0.26)
	sonido("filo", d.pos, 1.7, 0.7)
	sonido("chasquido", d.pos, 1.5, 0.7)
end

-- Cuarto golpe seguido: una corona de cristales revienta delante
function Hielo.cierre(d: Vfx.Datos)
	local p = Vfx.suelo(Vfx.centroDe(d) + d.dir * math.min(d.alcance * 0.7, 12))
	Vfx.fogonazo(p + ARRIBA * 3, 9, d.color, 0.28)
	Vfx.piso("FxAro", p, 1, 9, 0.36, d.color, { brillo = 2.2 })
	Vfx.piso("FxGrietas", p, 2, 7.5, 1, d.color, { entra = 0.1, brillo = 2.4, alfa = { 0, 0.1, 0.5, 1 }, giro = azar:NextNumber(0, 6) })
	Vfx.brota("FlorDentro", CFrame.new(p) * A(0, azar:NextNumber(0, 6), 0), 0.5 + d.rework * 0.06, { entra = 0.1, queda = 0.5, color = NIEVE, brillo = FRIO, pedazos = PEDAZOS })
	local n = 4 + d.rework
	for i = 1, n do
		local a = i / n * math.pi * 2
		racimo(if i % 2 == 0 then "RacimoB" else "RacimoC", p + V(math.cos(a), 0, math.sin(a)) * 4.4, a, 0.95 + d.rework * 0.1, 0.5)
	end
	copos(p + ARRIBA * 2, ARRIBA, 9, 26, 70, 1.3)
	vaho(p + ARRIBA, 4, 3, 0.9)
	sonido("hielo", p, 1.3, 1)
	sacudir(0.35, p)
end

function Hielo.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3)
	if grande then
		quiebre(Vfx.suelo(pos), radio, c1)
		flor(Vfx.suelo(pos), radio / 22, 0.6, false)
		sacudir(0.5, pos)
		return
	end
	Vfx.fogonazo(pos, 6.5 + radio, c1, 0.28)
	Vfx.quiebra(CFrame.new(pos), V(3, 3, 3), "FxCristal", c1, 9)
	copos(pos, ARRIBA, 5, 20, 90, 1)
	if pos.Y - Vfx.suelo(pos).Y < 7 then -- a los pies del golpeado brota un racimo
		racimo("RacimoC", pos, azar:NextNumber(0, 6), 1.15, 0.45)
		Vfx.piso("FxAro", Vfx.suelo(pos), 1, 5 + radio, 0.34, c1, { brillo = 1.8 })
	end
	sonido("chasquido", pos, 1.4, 0.7)
end

function Hielo.proyectil(p: BasePart, tam: number, rework: number, c1: Color3)
	local k = V(1.15, 1.15, 1) * (0.72 + tam * 0.06 + rework * 0.08)
	local daga = Vfx.cuerpo("Daga", NIEVE)
	local chicas = {}
	for i = 1, rework * 2 do
		chicas[i] = Vfx.cuerpo("Daga", NIEVE)
	end
	Vfx.cola(p, "FxCintaHielo", 2.6 + tam * 0.3, c1, FRIO, 0.3)
	Vfx.prende(p, CFrame.new(), "FxCopo", { cada = 16, color = FRIO, color2 = NIEVE, tam = { 1, 0.6, 0 }, vida = { 0.3, 0.6 }, vel = { 1, 5 }, abre = 180, brillo = 2.2, giro = { 0, 360 }, gira = { -160, 160 } })
	Vfx.prende(p, CFrame.new(), "FxHumo", { cada = 18, color = HONDO, color2 = FRIO, tam = { 1.6, 2.8, 3 }, vida = { 0.25, 0.45 }, vel = { 0, 2 }, abre = 180, brillo = 1.3, suma = 0.6, alfa = { 0.2, 0.5, 1 }, giro = { 0, 360 } })
	return {
		mueve = function(cf: CFrame, giro: number)
			Vfx.colocar(daga, cf * A(0, 0, giro * 0.7), k)
			for i, x in chicas do
				local a = giro * 0.8 + i / #chicas * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 2.2, math.sin(a) * 2.2, 1.6), k * 0.55)
			end
		end,
		acaba = function()
			Vfx.quita(daga)
			for _, x in chicas do
				Vfx.quita(x)
			end
		end,
	}
end

-- Remate: la flor entera brota debajo del vencido y se hace pedazos
function Hielo.remate(p: Vector3, c1: Color3)
	local s = Vfx.suelo(p)
	Vfx.fogonazo(s + ARRIBA * 4, 17, c1, 0.4)
	Vfx.piso("FxSelloHielo", s, 2, 13, 1.2, c1, { entra = 0.2, gira = 1, brillo = 2 })
	flor(s, 0.62, 0.8, true)
	Vfx.orbitas(s + ARRIBA * 2, 4, 14, 14, 0.9, c1, FRIO)
	vaho(s + ARRIBA, 8, 6, 1.4)
	sonido("hielo", p, 0.8, 1.6)
	task.delay(1, quiebre, s, 11, c1)
end

return Hielo
