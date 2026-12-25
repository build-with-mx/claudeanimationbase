--!strict
-- Fuego: bolas con cola de llamas, flores de lumbre que revientan el piso, el anillo que se abre y el meteoro que cae del cielo rojo.
local Cliente = script.Parent.Parent
local Dibujo = require(Cliente:WaitForChild("Dibujo"))
local Vfx = require(Cliente:WaitForChild("Vfx"))
local Cine = require(Cliente:WaitForChild("Cine"))

local azar, sonido, sacudir, durante = Dibujo.azar, Dibujo.sonido, Dibujo.sacudir, Dibujo.durante
local V, A = Vector3.new, CFrame.Angles
local ARRIBA, BLANCO = Vector3.new(0, 1, 0), Color3.new(1, 1, 1)
local ROJO, CLARO = Color3.fromRGB(214, 44, 12), Color3.fromRGB(255, 246, 200)
local NARANJA = Color3.fromRGB(255, 120, 30)
local OCASO = Color3.fromRGB(255, 150, 110)
local PEDAZOS = { "MeteoroPedazo" }

-- Bocanadas de lumbre que salen, se hinchan y se vuelven humo.
local function bocanadas(pos: Vector3, dir: Vector3, n: number, fuerza: number, abre: number, tam: number, t: number)
	Vfx.motas("EstFuegoBocanada", Vfx.hacia(pos, dir), { n = n, color = BLANCO, tam = { tam * 0.75, tam, tam * 1.1 }, vida = { t * 0.65, t }, vel = { fuerza * 0.35, fuerza }, abre = abre, freno = 3.2, sube = 7, giro = { -30, 30 }, alfa = { 0 }, brillo = 1.35, suma = 0 })
end
-- Brasas que flotan hacia arriba.
local function brasas(pos: Vector3, radio: number, n: number, t: number, color: Color3)
	Vfx.motas("FxCuadritos", CFrame.new(pos), { n = n, color = ROJO, color2 = color, area = V(radio, 1, radio), tam = { 1, 0.8, 0 }, vida = { t * 0.5, t }, vel = { 4, 16 }, abre = 35, sube = 8, freno = 0.6, brillo = 2.1, suma = 0.6, giro = { 0, 90 }, gira = { -120, 120 } })
end
-- Columna de fuego que sale del piso.
local function columna(p: Vector3, alto: number, t: number)
	local s = Vfx.suelo(p)
	Vfx.halo(s + ARRIBA * alto * 0.4, alto * 1.1, NARANJA, t * 0.6, 1)
	Vfx.dibujo("EstFuegoBrota", s + ARRIBA * 0.4, alto, t, { pie = true, cabe = 0.6, espejo = azar:NextNumber() < 0.5 })
end
-- Llamitas que se quedan ardiendo un rato, regadas.
local function quedan(s: Vector3, radio: number, n: number, t: number)
	local a0 = azar:NextNumber(0, 6)
	for i = 1, n do
		local a, r = a0 + i / n * math.pi * 2, radio * azar:NextNumber(0.45, 0.95)
		task.delay(azar:NextNumber(0, 0.25), function()
			Vfx.dibujo("EstFuegoLlama", s + V(math.cos(a) * r, 0.4, math.sin(a) * r), azar:NextNumber(3.6, 6), t * azar:NextNumber(0.7, 1), { pie = true, crece = { 0.4, 1, 1, 0.9, 0.2 }, espejo = i % 2 == 0 })
		end)
	end
end
-- El piso quemado, con sus grietas al rojo que se van enfriando.
local function quema(s: Vector3, radio: number, t: number)
	Vfx.piso("EstFuegoHuella", s, radio * 0.5, radio, t, BLANCO, { entra = 0.12, brillo = 1.3, suma = 0, alfa = { 0, 0, 0, 0, 0.25, 1 }, giro = azar:NextNumber(0, 6), alto = 0.46 })
end
-- El reventón grande: resplandor, la explosión a todo color, la onda que corre por el piso y lo que deja quemado.
local function estalla(s: Vector3, radio: number, c1: Color3, c2: Color3, t: number?)
	local dura = t or 0.95
	local p = s + ARRIBA * radio * 0.68
	Vfx.halo(p, radio * 4.4, NARANJA, dura * 0.7, 1.5)
	Vfx.dibujo("EstFuegoEstalla", p, radio * 2.45, dura, { z = radio * 0.45, giro = azar:NextInteger(0, 3) * 90, espejo = azar:NextNumber() < 0.5 })
	quema(s, radio * 0.95, 2.6)
	Vfx.tendida("EstFuegoOnda", s, radio * 1.5, 0.6)
	Vfx.piso("FxAro", s, radio * 0.35, radio * 1.45, 0.42, c1, { brillo = 1.8, alto = 0.56 })
	bocanadas(p - ARRIBA * radio * 0.3, ARRIBA, 7, radio * 4.2, 82, radio * 0.62, 0.95)
	brasas(s + ARRIBA * 2, radio * 1.5, 18, 1.6, c2)
end

-- Las llamas envuelven a quien ataca mientras junta fuerza: van detrás, para que se vea el cuerpo.
local function envuelve(d: Vfx.Datos, tam: number, t: number)
	Vfx.dibujo("EstFuegoAura", d.pos, tam, t, { z = -1.2, crece = { 0.3, 1, 1.05, 1.05, 1.15 }, alfa = { 0.1, 0, 0, 0, 0.8 }, pie = true, sigue = function()
		return Vfx.centroDe(d) - ARRIBA * 3.2
	end })
end

local Fuego = {}
Fuego.usa = { kits = { "PoderFuego", "PoderAlas" }, dibujos = { "FxCintaLlama", "EstFuegoEstalla", "EstFuegoBrota", "EstFuegoAura", "EstFuegoLlama", "EstFuegoHuella", "EstFuegoBocanada", "EstFuegoEstela", "EstFuegoBola", "EstFuegoCometa", "EstFuegoOnda" } }
Fuego.ataques = {
	-- Brasa: la bola se enciende en la mano
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3
		Vfx.halo(p, 9, NARANJA, 0.24, 1.4)
		Vfx.dibujo("EstFuegoEstalla", p, 7 + d.rework, 0.34, { z = 0.5, giro = azar:NextInteger(0, 3) * 90 })
		bocanadas(p, d.dir, 3 + d.rework, 26, 34, 2.6, 0.5)
		local lado = Vfx.otroLado(d) -- un arco de lumbre de frente, cada vez de otro lado
		Vfx.tajo(Vfx.alzado(d, 50 * lado), 6.5 + d.rework * 0.5, -70 * lado, 74 * lado, 3.6, d.color2, ROJO, 0.24, { entra = 0.07, fondo = ROJO })
		Vfx.chispas(p, d.dir, 5 + d.rework * 2, 44, 30, d.color2, d.color)
		sonido("soplo", d.pos, 1.5, 0.6)
	end,
	-- Bola ígnea: las llamas envuelven a quien la lanza, se juntan en la mano y salen de un reventón
	function(d: Vfx.Datos)
		local p = d.pos + d.dir * 3 + ARRIBA * 0.5
		envuelve(d, 10, 0.75)
		Vfx.piso("FxSelloFuego", d.pos, 1, 6.5, 0.8, d.color, { entra = 0.18, gira = 1.2, brillo = 1.9 })
		Vfx.junta(p, 9, 8, d.color2, 0.2)
		Vfx.halo(p, 9, NARANJA, 0.24, 1.4)
		sonido("succion", d.pos, 1.5, 0.5)
		task.wait(0.2)
		p = Vfx.centroDe(d) + d.dir * 3.4 + ARRIBA * 0.5
		Vfx.dibujo("EstFuegoEstalla", p, 12 + d.rework * 1.5, 0.5, { z = 0.6 })
		Vfx.aro(p, d.dir, 5, d.color2, 0.32)
		Vfx.aro(p + d.dir * 3, d.dir, 3.4, d.color, 0.28)
		bocanadas(p, d.dir, 6, 34, 40, 4, 0.6)
		bocanadas(p - d.dir * 1.5, -d.dir + ARRIBA * 0.4, 3, 18, 40, 3.2, 0.6) -- el culatazo
		quema(Vfx.suelo(p), 5, 1.4)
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
		envuelve(d, 11, 0.9)
		Vfx.piso("FxSelloFuego", s, 1.5, r * 0.55, 0.9, d.color, { entra = 0.2, gira = 1.4, brillo = 1.8 })
		Vfx.piso("FxOndas", s, r * 0.7, r * 0.15, 0.22, d.color2, { brillo = 1.5, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
		sonido("succion", d.pos, 1.3, 0.5)
		task.wait(0.07)
		s = Vfx.suelo(Vfx.centroDe(d))
		local giro = azar:NextNumber(0, 6)
		local inicio = azar:NextNumber(0, 360)
		Vfx.tajo(CFrame.new(s + ARRIBA * 1.6), r * 0.93, inicio, inicio + 345, 6, d.color2, ROJO, 0.36, { entra = 0.14, barre = 0.8, crece = 1.07, fondo = ROJO })
		task.wait(0.09)
		Vfx.halo(s + ARRIBA * 3, r * 2.2, NARANJA, 0.4, 1.3)
		Vfx.tendida("EstFuegoOnda", s, r * 1.2, 0.6)
		Vfx.piso("FxAro", s, r * 0.3, r * 1.12, 0.4, d.color, { brillo = 1.8, alto = 0.56 })
		quema(s, r * 0.8, 2.2)
		quedan(s, r, 6, 1.7)
		brasas(s + ARRIBA, r * 1.6, 18, 1.5, d.color2)
		Vfx.chispas(s + ARRIBA, ARRIBA, 12, 70, 80, d.color2, d.color)
		sonido("explosion", s, 1.1, 1)
		sonido("rugido", s, 1.3, 0.7)
		sacudir(0.55, s)
		local n = 9 + d.rework
		for i = 1, n do -- la muralla: cada columna nace pegada a la anterior
			local a = giro + i / n * math.pi * 2
			columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.84, 13 + d.rework * 1.5 + (i % 2) * 3, 0.85)
			task.wait(0.016)
		end
		if d.rework >= 2 then -- segunda muralla, por dentro
			task.wait(0.2)
			Vfx.tajo(CFrame.new(s + ARRIBA * 1.2), r * 0.9, inicio + 180, inicio - 165, 4.5, CLARO, d.color, 0.32, { entra = 0.16, barre = 0.8, crece = 1.1, fondo = ROJO })
			Vfx.tendida("EstFuegoOnda", s, r * 1.1, 0.55)
			for i = 1, 6 do
				local a = giro - i / 6 * math.pi * 2
				columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.5, 17, 0.8)
				task.wait(0.03)
			end
			sonido("soplo", s, 0.9, 0.8)
		end
	end,
	-- Meteoro: el cielo enrojece, la roca cruza el cielo en diagonal con su cola de lumbre y revienta en un hongo de fuego
	function(d: Vfx.Datos)
		local s, r = Vfx.suelo(d.punto), d.radio
		local k = r / 16
		Cine.oscurecer(s, OCASO, 2.5)
		envuelve(d, 11, 1)
		Vfx.piso("FxSelloFuego", s, 2, r, 1.05, d.color, { entra = 0.3, gira = 1.6, brillo = 1.9, alfa = { 0, 0.1, 0.15, 0.25, 1 } })
		Vfx.piso("FxOndas", s, r * 1.1, r * 0.2, 0.9, d.color2, { brillo = 1.6, alto = 0.56, alfa = { 0.8, 0.3, 0.1, 0.6 } })
		sonido("rugido", s, 0.8, 0.9)
		sonido("ascenso", s, 0.7, 0.5)
		-- entra por un lado, a la vista de quien lo lanzó: de frente al cielo quedaría fuera de la pantalla
		local lado = V(-d.dir.Z, 0, d.dir.X) * (if azar:NextNumber() < 0.5 then 1 else -1)
		local cielo = s + ARRIBA * 27 + d.dir * 14 + lado * 42
		task.wait(0.2)
		Vfx.halo(cielo, 50, NARANJA, 0.5, 1.6)
		Vfx.dibujo("EstFuegoEstalla", cielo, 24, 0.6) -- rompe el cielo
		local cae, baja = 0.75, (s - cielo).Unit
		local estela = Vfx.motas("EstFuegoEstela", CFrame.new(cielo), { cada = 46, dura = cae, color = BLANCO, tam = { 9 * k, 10 * k, 7 * k }, vida = { 0.35, 0.6 }, vel = { 1, 8 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.35, suma = 0 })
		local humo = Vfx.motas("EstFuegoBocanada", CFrame.new(cielo), { cada = 22, dura = cae, color = BLANCO, tam = { 9 * k, 12 * k, 13 * k }, vida = { 0.8, 1.2 }, vel = { 1, 6 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.2, suma = 0, z = -4 })
		local aqui, tramo = cielo, 0
		Vfx.dibujo("EstFuegoCometa", cielo, 34 * k, cae, { cae = baja, veces = 22, z = 3, crece = { 0.55, 0.8, 1 }, sigue = function()
			return aqui - baja * 9 * k -- la roca va en la punta del dibujo
		end })
		durante(cae, function(f)
			aqui = cielo:Lerp(s + ARRIBA * 5 * k, f * (0.45 + 0.55 * f)) -- agarra vuelo
			estela.CFrame, humo.CFrame = CFrame.new(aqui - baja * 14 * k), CFrame.new(aqui - baja * 20 * k)
			if f * cae >= tramo and f < 1 then
				tramo += 0.07
				Vfx.halo(aqui, 30 * k, NARANJA, 0.2, 1.2)
			end
		end)
		for i = 1, d.rework * 2 do -- despierta: piedras encendidas caen antes
			local a = i / (d.rework * 2) * math.pi * 2 + 0.6
			local fin = s + V(math.cos(a), 0, math.sin(a)) * r * 0.8
			task.delay(0.12 + i * 0.09, function()
				Vfx.raya("FxCintaLlama", fin - baja * 30, fin, 5, d.color2, 0.3, { entra = 0.1, brillo = 2.2, w0 = 0.3, color2 = ROJO })
				Vfx.lanza("MeteoroPedazo", CFrame.new(fin - baja * 30), CFrame.new(fin + ARRIBA), 2.2, 0.11, {
					estilo = Enum.EasingStyle.Linear,
					alLlegar = function()
						Vfx.dibujo("EstFuegoEstalla", fin + ARRIBA * 4, 13, 0.6)
						Vfx.tendida("EstFuegoOnda", fin, 8, 0.45)
						sonido("choque", fin, 1.3, 0.5)
					end,
				})
			end)
		end
		task.wait(cae)
		-- el golpe
		Cine.fogonazo(OCASO, 0.22)
		estalla(s, r, d.color, d.color2, 1.25)
		Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 9, r * 1.4, 1.7 * k, 1, { cae = 70 })
		Vfx.alumbra(s + ARRIBA * 10, 60, CLARO, 5, 1.9)
		sonido("explosion", s, 0.7, 1.8)
		sonido("derrumbe", s, 1, 0.9)
		sacudir(1.3, s)
		quedan(s, r, 7, 2)
		local n, a0 = 6 + d.rework * 2, azar:NextNumber(0, 6)
		for i = 1, n do -- alrededor brotan columnas, una tras otra
			task.wait(0.045)
			local a = a0 + i / n * math.pi * 2
			columna(s + V(math.cos(a), 0, math.sin(a)) * r * 0.86, azar:NextNumber(15, 21) * k, 0.9)
		end
		sonido("rugido", s, 1.2, 0.8)
		if d.rework >= 2 then -- la onda de fuego se abre
			Vfx.tendida("EstFuegoOnda", s, r * 1.8, 0.7)
			Vfx.dibujo("EstFuegoEstalla", s + ARRIBA * 16 * k, 26 * k, 0.9, { z = 6 })
		end
		task.wait(0.6)
		brasas(s + ARRIBA * 3, r * 1.4, 14, 1.5, d.color2)
	end,
}

-- Corte de brasas: un tajo de llama ancha, cada golpe de otro lado, que revienta donde pega
function Fuego.cerca(d: Vfx.Datos)
	local lado = Vfx.otroLado(d)
	local ladeo = if d.combo == 3 then 12 else 38
	task.wait(0.06)
	local base = Vfx.alzado(d, ladeo * lado)
	local r = d.alcance * 0.9
	Vfx.tajo(base, r, -90 * lado, 94 * lado, 7, d.color2, d.color, 0.32, { entra = 0.08, fondo = ROJO })
	local c = Vfx.centroDe(d)
	local puntos: { Vector3 } = {}
	for i = 0, 6 do -- la llama corre por el filo
		puntos[i + 1] = base * (A(0, math.rad((-80 + i * 28) * lado), 0) * V(0, 0, -r * 1.02))
	end
	Vfx.cinta("FxCintaLlama", puntos, 5 + d.rework, d.color2, 0.34, { entra = 0.09, brillo = 2.2, color2 = ROJO, veces = 1.5 })
	for i = 1, 3 + math.min(d.rework, 1) do -- bocanadas que se quedan por donde pasó
		bocanadas(puntos[i * 2 - 1] or c, d.dir + ARRIBA * 0.5, 1, 9, 20, 3.4 + d.rework * 0.4, 0.55)
	end
	Vfx.dibujo("EstFuegoEstalla", c + d.dir * r * 0.85, 8.5 + d.rework, 0.42, { z = 0.8, giro = azar:NextInteger(0, 3) * 90 })
	Vfx.chispas(c + d.dir * 6, d.dir + base.RightVector * -lado * 0.7, 8 + d.rework * 2, 50, 30, d.color2, d.color)
	sonido("tajo", d.pos, 0.95 + azar:NextNumber(0, 0.15))
	sonido("soplo", d.pos, 1.6, 0.5)
end

-- Cuarto golpe seguido: tres columnas revientan enfrente, una tras otra
function Fuego.cierre(d: Vfx.Datos)
	local c, lado = Vfx.centroDe(d), V(-d.dir.Z, 0, d.dir.X)
	local p = Vfx.suelo(c + d.dir * math.min(d.alcance * 0.7, 12))
	Vfx.dibujo("EstFuegoEstalla", p + ARRIBA * 4.5, 15 + d.rework * 1.5, 0.7, { z = 1 })
	quema(p, 7, 1.6)
	Vfx.tendida("EstFuegoOnda", p, 13, 0.5)
	bocanadas(p + ARRIBA * 2, ARRIBA, 5, 28, 60, 4, 0.75)
	sonido("explosion", p, 1.4, 0.9)
	sacudir(0.4, p)
	for i = -1, 1 do
		columna(p + lado * i * 5.5 + d.dir * (3 - math.abs(i) * 2), (if i == 0 then 15 else 11) + d.rework * 1.5, 0.75)
		task.wait(0.05)
	end
end

function Fuego.explosion(pos: Vector3, radio: number, grande: boolean, c1: Color3, c2: Color3)
	if grande then
		local s = Vfx.suelo(pos)
		estalla(s, radio * 1.25, c1, c2)
		Vfx.vuelan(PEDAZOS, s + ARRIBA * 2, 5, radio * 1.3, 0.9, 0.7, { cae = 70 })
		quedan(s, radio, 4, 1.5)
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2 + azar:NextNumber(0, 1)
			columna(s + V(math.cos(a), 0, math.sin(a)) * radio * 0.8, azar:NextNumber(10, 14), 0.75)
		end
		sonido("explosion", pos, 1, 1.4)
		sacudir(0.7, pos)
		return
	end
	Vfx.halo(pos, 12 + radio, NARANJA, 0.3, 1.4)
	Vfx.dibujo("EstFuegoEstalla", pos, 9 + radio, 0.5, { z = 1, giro = azar:NextInteger(0, 3) * 90 })
	bocanadas(pos, ARRIBA, 4, 26, 90, 2.8, 0.6)
	Vfx.chispas(pos, ARRIBA, 10, 54, 90, c2, c1)
	if pos.Y - Vfx.suelo(pos).Y < 7 then
		Vfx.tendida("EstFuegoOnda", Vfx.suelo(pos), 7 + radio, 0.42)
		quema(Vfx.suelo(pos), 3 + radio * 0.6, 1.1)
	end
	sonido("explosion", pos, 1.7, 0.7)
end

function Fuego.proyectil(p: BasePart, tam: number, rework: number, c1: Color3, c2: Color3)
	local k = 0.62 + tam * 0.115 + rework * 0.07
	local mide = 7.5 * k
	local quita = Vfx.dibujo("EstFuegoBola", p.Position, mide, 6, { veces = 20, z = 0.8, cabe = 0.5, sigue = function()
		return p.Position
	end })
	local chicas = {}
	for i = 1, rework do
		chicas[i] = Vfx.cuerpo("MeteoroPedazo")
	end
	Vfx.cola(p, "FxCintaLlama", 4 * k, c2, ROJO, 0.3)
	-- la estela: copos de lumbre que se achican atrás de la bola
	Vfx.prende(p, CFrame.new(0, 0, 1.5 * k), "EstFuegoEstela", { cada = 34 + tam * 2, color = BLANCO, tam = { mide * 0.62, mide * 0.7, mide * 0.5 }, vida = { 0.2, 0.42 }, vel = { 0, 4 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.35, suma = 0, z = -1 })
	Vfx.prende(p, CFrame.new(), "FxCuadritos", { cada = 24, color = ROJO, color2 = c2, tam = { 1, 0.7, 0 }, vida = { 0.4, 0.8 }, vel = { 2, 9 }, abre = 180, sube = 6, brillo = 2.1, suma = 0.6 })
	return {
		mueve = function(cf: CFrame, giro: number)
			for i, x in chicas do
				local a = giro * 0.9 + i / #chicas * math.pi * 2
				Vfx.colocar(x, cf * CFrame.new(math.cos(a) * 3.4 * k, math.sin(a) * 3.4 * k, 1.5) * A(giro, giro * 0.7, 0), Vector3.one * 0.6 * k)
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

-- Remate: el ave de fuego nace del reventón y sube aleteando
function Fuego.remate(p: Vector3, c1: Color3, c2: Color3, dir: Vector3)
	local s = Vfx.suelo(p)
	Vfx.piso("FxSelloFuego", s, 2, 13, 1.6, c1, { entra = 0.2, gira = 1.2, brillo = 2, alfa = { 0, 0.1, 0.15, 1 } })
	estalla(s, 11, c1, c2)
	Vfx.espiral(s, 2, 6, 24, 3, 2.6, c2, ROJO, 0.5, { entra = 0.5 })
	sonido("rugido", p, 1.1, 1)
	sonido("chillido", p, 0.9, 0.8)
	task.wait(0.16)
	local lado = V(-dir.Z, 0, dir.X)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		task.delay(i * 0.04, columna, s + V(math.cos(a), 0, math.sin(a)) * 9, 16, 0.85)
	end
	local function camino(f: number): Vector3
		local a = f * 5.2
		return s + ARRIBA * (2 + 27 * f * (0.45 + 0.55 * f)) + (dir * math.sin(a) + lado * math.cos(a)) * (2 + 7 * math.sin(f * math.pi))
	end
	local rastro = Vfx.motas("EstFuegoBocanada", CFrame.new(s), { cada = 34, dura = 1.2, color = BLANCO, tam = { 5, 7, 6 }, vida = { 0.4, 0.7 }, vel = { 1, 5 }, abre = 180, giro = { 0, 360 }, alfa = { 0 }, brillo = 1.35, suma = 0 })
	Vfx.ave("Ave", 1.25, 5, function(f: number)
		local aqui, luego = camino(f), camino(f + 0.03)
		rastro.CFrame = CFrame.new(aqui - ARRIBA * 2)
		return CFrame.lookAt(aqui, luego), (0.3 + 0.75 * math.min(1, f * 3)) * math.min(1, (1 - f) * 7)
	end, {
		velo = c1, claro = 0.62,
		acaba = function()
			local alto = camino(1)
			Vfx.halo(alto, 40, NARANJA, 0.6, 1.5)
			Vfx.dibujo("EstFuegoEstalla", alto, 28, 0.9)
			Vfx.rayos(alto, 6, 20, c1, 0.3)
			brasas(alto, 14, 18, 1.5, c2)
			sonido("explosion", alto, 1.3, 0.8)
		end,
	})
	for i = 1, 4 do -- alas de calor que deja al subir
		task.delay(i * 0.24, function()
			local aqui = camino(i * 0.2)
			Vfx.aro(aqui, ARRIBA, 5 + i, c1, 0.4)
			brasas(aqui, 6, 5, 1, c2)
		end)
	end
end

return Fuego
