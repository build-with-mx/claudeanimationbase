--!strict
-- Escenas completas: cómo cae un jugador según lo que lo venció, la victoria con su meme,
-- unir un poder en el altar y sacar un arma escondida de la piedra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Poderes = require(script.Parent:WaitForChild("Poderes"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))

local azar, parte, animar, sonido, durante, sacudir = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.sonido, Dibujo.durante, Dibujo.sacudir
local NEON, PIEDRA, HIELO = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Ice
local BLOQUE, BOLA = Enum.PartType.Block, Enum.PartType.Ball
local BLANCO = Color3.new(1, 1, 1)
local ARRIBA = Vector3.new(0, 1, 0)
local V, A = Vector3.new, CFrame.Angles
local TIERRA, HUMO = Color3.fromRGB(120, 104, 88), Color3.fromRGB(62, 56, 58)
local ROCAS, HIELOS = { "Roca1", "Roca2", "Roca3" }, { "Pedazo", "PedazoB" }
local PLANO = Enum.ParticleOrientation.VelocityPerpendicular

-- Lo que usan las escenas de sacar un arma. Las caídas usan las piezas de la familia que venció, y ésas ya las pidió su reliquia.
local DE_SACAR: Vfx.Pedido = { kits = { "PoderRayo" }, dibujos = { "FxPetalo", "FxPluma", "FxRoca", "FxCintaRayo" } }

local Escenas = {}

-- ===== El cuerpo que cae =====
local function visibles(personaje: Model): { Instance }
	local lista: { Instance } = {}
	for _, d in personaje:GetDescendants() do
		if (d:IsA("BasePart") and d.Transparency < 1) or d:IsA("Decal") then
			table.insert(lista, d)
		end
	end
	return lista
end
-- Se deshace: las piezas del cuerpo se vuelven transparentes (t = 0: de golpe).
local function deshacer(personaje: Model, t: number)
	for _, p in visibles(personaje) do
		if t > 0 then
			animar(p, t, { Transparency = 1 })
		else
			(p :: any).Transparency = 1
		end
	end
	for _, d in personaje:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") then
			d.Enabled = false
		elseif d:IsA("Highlight") then -- el color que cubre el cuerpo no se borra solo
			animar(d, math.max(t, 0.05), { FillTransparency = 1 })
		end
	end
end
-- Pinta el cuerpo entero de un color (piedra, hielo, ceniza, luz).
local function silueta(personaje: Model, color: Color3, t: number, transp: number): Highlight
	local h = Instance.new("Highlight")
	h.Name = "Silueta"
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = color
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.Adornee = personaje
	h.Parent = personaje
	animar(h, t, { FillTransparency = transp })
	return h
end
-- El cuerpo cambia de material: así la luz le da como a una estatua. La silueta encima iguala la ropa y la piel.
local function estatua(personaje: Model, color: Color3, material: Enum.Material, t: number)
	for _, p in visibles(personaje) do
		if p:IsA("BasePart") then
			p.Material = material
			animar(p, t, { Color = color })
		end
	end
end
-- Motas sueltas que suben o se van con el viento al deshacerse el cuerpo.
local function suelta(que: string, p: Vector3, hacia: Vector3, n: number, color: Color3, color2: Color3, tam: number, fuerza: number, sube: number)
	Vfx.motas(que, Vfx.hacia(p, hacia), { n = n, color = color, color2 = color2, area = V(2.4, 4.4, 1.6), tam = { tam * 0.5, tam, 0 }, vida = { 0.7, 1.3 }, vel = { fuerza * 0.4, fuerza }, abre = 40, freno = 1.2, sube = sube, alfa = { 0, 0.1, 1 }, giro = { 0, 360 }, gira = { -200, 200 }, brillo = 2.4, suma = 0.9 })
end
local function humo(p: Vector3, n: number, tam: number, color: Color3, dir: Vector3?)
	Vfx.motas("FxHumo", Vfx.hacia(p, dir or ARRIBA), { n = n, color = color, area = V(2, 3, 2), tam = { tam * 0.6, tam, tam * 1.3 }, vida = { 0.8, 1.4 }, vel = { 2, 7 }, abre = 35, brillo = 1, suma = 0.15, alfa = { 0.35, 0.55, 1 }, giro = { 0, 360 } })
end
-- Rocas que se alzan detrás, flotan y caen a los `t` segundos.
local function flotan(pie: Vector3, atras: Vector3, n: number, radio: number, alto: number, t: number, tinte: Color3)
	for i = 1, n do
		local a = (i / n - 0.5) * 2.6
		local fuera = CFrame.lookAlong(Vector3.zero, atras) * A(0, a, 0)
		local p = pie + fuera.LookVector * radio * azar:NextNumber(0.5, 1)
		local h, k, giro = alto * azar:NextNumber(0.35, 1), azar:NextNumber(0.22, 0.55), azar:NextNumber(0, 6)
		Vfx.mueve(ROCAS[i % 3 + 1], t + 0.45, function(f)
			local s = f * (t + 0.45)
			local y = if s < t then h * (1 - (1 - math.min(1, s / 0.5)) ^ 3) + math.sin(s * 2 + giro) * 0.4 else math.max(0, h - (s - t) ^ 2 * 90)
			return CFrame.new(p + ARRIBA * y) * A(giro + s * 0.6, giro * 2, s * 0.4), k * math.clamp((t + 0.45 - s) * 8, 0.02, 1)
		end, { tinte = tinte })
	end
end

type Caida = { personaje: Model, centro: Vector3, pie: Vector3, base: CFrame, c1: Color3, c2: Color3, familia: string }
local MUERTES: { [string]: { pose: string, f: (Caida) -> () } } = {
	corte = { pose = "MuerteCorte", f = function(d)
		local frente = d.base.LookVector
		local lado = CFrame.lookAt(d.centro, d.centro + frente) * A(0, 0, math.rad(38))
		Vfx.tajo(lado, 6.5, -110, 110, 3.4, BLANCO, d.c1, 0.4, { entra = 0.08, grueso = 0.7, brillo = 1.4 })
		Vfx.corte(d.centro, 15, -38, BLANCO, 0.3)
		Vfx.corte(d.centro, 19, -38, d.c1, 0.4)
		Vfx.chispas(d.centro, lado.RightVector, 8, 40, 30, d.c2, d.c1)
		sonido("filo", d.centro, 0.8, 1.4)
		task.wait(0.75) -- rodillas al suelo
		Vfx.polvo(d.pie, 5, 3)
		sonido("golpe", d.centro, 0.6)
		task.wait(0.6)
		Vfx.polvo(d.pie + frente * 2, 8, 5)
		sonido("choque", d.centro, 0.6, 0.8)
		task.wait(0.7)
		for i = 0, 2 do -- se deshace en pétalos de luz
			suelta("FxPetalo", d.pie + frente * i * 1.6 + ARRIBA, ARRIBA, 6, d.c1, BLANCO, 1.3, 9, 6)
		end
		Vfx.halo(d.pie + frente * 1.6 + ARRIBA, 9, d.c1, 0.6)
		deshacer(d.personaje, 0.7)
	end },
	golpe = { pose = "MuerteAtras", f = function(d)
		local atras = -d.base.LookVector
		Vfx.estrella(d.centro, 9, BLANCO, 0.22)
		Vfx.motas("FxEstallido", CFrame.new(d.centro), { n = 1, color = d.c1, tam = { 5, 11 }, vida = { 0.26 }, giro = { 0, 360 }, brillo = 2.6, z = 1 })
		Vfx.aro(d.centro, atras, 5, d.c1, 0.3)
		Vfx.cinta("FxCintaViento", { d.centro, d.centro + atras * 5 + ARRIBA * 1.6, d.pie + atras * 9 }, 3, d.c1, 0.4, { entra = 0.3, brillo = 1.6, color2 = d.c2 })
		sonido("golpazo", d.centro, 1.1)
		task.wait(0.52)
		local cae = d.pie + atras * 9
		Vfx.crater(cae, 5, d.c1, TIERRA, 1.5)
		Vfx.piso("FxGrietas", cae, 2, 8, 1.6, d.c1, { entra = 0.1, brillo = 2.4, alfa = { 0, 0, 0.4, 1 }, giro = azar:NextNumber(0, 6) })
		Vfx.piso("FxAro", cae, 1, 8, 0.36, BLANCO, { brillo = 1.6 })
		Vfx.vuelan(ROCAS, cae + ARRIBA, 6, 5, 0.45, 1.2, { tinte = TIERRA })
		Vfx.polvo(cae, 10, 6, TIERRA)
		sacudir(0.4, cae)
		sonido("rocas", cae, 1.1)
		task.wait(1.4)
		suelta("FxBrillo", cae + ARRIBA, ARRIBA, 12, d.c1, BLANCO, 1.2, 9, 8)
		deshacer(d.personaje, 0.7)
	end },
	piedra = { pose = "MuertePiedra", f = function(d)
		local arena = d.familia == "Maldicion" or d.familia == "Tiempo"
		local color = if d.familia == "Tiempo" then d.c1:Lerp(BLANCO, 0.35) elseif arena then Color3.fromRGB(216, 184, 112) else Color3.fromRGB(118, 116, 122)
		silueta(d.personaje, color, 0.45, 0.42)
		estatua(d.personaje, color, if arena then Enum.Material.Sand else PIEDRA, 0.45)
		Vfx.piso("FxSello" .. d.familia, d.pie, 1.5, 6, 1.35, d.c1, { entra = 0.3, gira = 1.5, brillo = 1.8, alfa = { 0, 0.1, 0.2, 1 } })
		Vfx.espiral(d.pie, 3.4, 1.6, 6, 2, 1.6, if arena then color else d.c1, d.c2, 0.5, { entra = 0.45, suma = if arena then 0.4 else 0.9 })
		sonido(if arena then "raspar" else "rocas", d.centro, 0.9, 1.3)
		task.wait(0.95)
		for i = 1, 3 do -- se agrieta con luz
			local p = d.centro + V(azar:NextNumber(-1, 1), azar:NextNumber(-1.5, 1.8), 0)
			Vfx.corte(p, 5, azar:NextNumber(0, 180), d.c1, 0.2)
			Vfx.estrella(p, 2.4 + i * 0.6, BLANCO, 0.16)
			sonido("chasquido", d.centro, 0.8)
			task.wait(0.13)
		end
		deshacer(d.personaje, 0)
		if arena then -- se desmorona en arena que se lleva el viento
			local viento = d.base.RightVector
			Vfx.motas("FxArena", Vfx.hacia(d.centro, viento + ARRIBA * 0.3), { n = 12, color = color, area = V(2.4, 5, 1.6), tam = { 2, 4.4, 5.4 }, vida = { 0.7, 1.3 }, vel = { 4, 14 }, abre = 30, cae = 6, alfa = { 0.1, 0.3, 1 }, giro = { 0, 360 }, brillo = 1.2, suma = 0.15 })
			Vfx.cinta("FxCintaArena", { d.centro - viento * 2, d.centro + viento * 4 + ARRIBA * 2, d.centro + viento * 10 + ARRIBA * 1 }, 4.4, color, 0.7, { entra = 0.4, brillo = 1.4, suma = 0.4, color2 = d.c2 })
			Vfx.polvo(d.pie, 8, 4, color)
		else
			Vfx.vuelan(ROCAS, d.centro, 9, 2.4, 0.5, 1.6, { piso = d.pie.Y, tinte = color })
			Vfx.quiebra(CFrame.new(d.centro), V(3, 5, 2), "FxRoca", color, 10)
			Vfx.polvo(d.pie, 9, 5, color)
		end
		Vfx.estrella(d.centro, 8, d.c1, 0.2)
		sonido("derrumbe", d.centro, 1.3)
	end },
	ceniza = { pose = "MuerteFuego", f = function(d)
		local h = silueta(d.personaje, d.c1, 0.2, 0.15)
		Vfx.motas("FxLlamarada", CFrame.new(d.pie + ARRIBA), { cada = 16, dura = 1.2, color = d.c1, color2 = Color3.fromRGB(255, 240, 190), area = V(2.6, 1, 2), tam = { 2, 4.2, 2.6 }, vida = { 0.4, 0.75 }, vel = { 5, 12 }, abre = 14, sube = 10, alfa = { 0, 0.1, 1 }, giro = { -25, 25 }, brillo = 2.4, suma = 0.85 })
		Vfx.halo(d.centro, 11, d.c1, 0.5, 1.2)
		Vfx.alumbra(d.centro + ARRIBA * 3, 26, d.c1, 3, 1.2)
		Vfx.piso("FxAro", d.pie, 1, 7, 0.4, d.c2, { brillo = 1.8 })
		sonido("explosion", d.centro, 1.4, 0.8)
		task.wait(0.35)
		animar(h, 0.6, { FillColor = Color3.fromRGB(44, 38, 40), FillTransparency = 0.35 })
		estatua(d.personaje, Color3.fromRGB(52, 46, 48), PIEDRA, 0.6)
		task.wait(0.95)
		sonido("soplo", d.centro, 0.7, 1.2)
		local viento = (d.base.RightVector + ARRIBA * 0.45).Unit -- el viento se lleva la ceniza
		Vfx.motas("FxHumo", Vfx.hacia(d.centro, viento), { n = 12, color = HUMO, area = V(2.4, 5, 1.6), tam = { 1.6, 3.6, 4.6 }, vida = { 0.9, 1.5 }, vel = { 5, 13 }, abre = 22, brillo = 1, suma = 0.1, alfa = { 0.2, 0.45, 1 }, giro = { 0, 360 } })
		Vfx.motas("FxBrillo", Vfx.hacia(d.centro, viento), { n = 14, color = d.c1, color2 = BLANCO, area = V(2.4, 5, 1.6), tam = { 0.5, 0.9, 0 }, vida = { 0.9, 1.6 }, vel = { 6, 16 }, abre = 26, brillo = 3, suma = 1 })
		Vfx.cinta("FxCintaViento", { d.centro - viento * 3, d.centro + viento * 3 + ARRIBA, d.centro + viento * 11 + ARRIBA * 3 }, 3.4, HUMO, 0.8, { entra = 0.5, brillo = 1, suma = 0.2 })
		deshacer(d.personaje, 0.8)
	end },
	hielo = { pose = "MuerteHielo", f = function(d)
		local frio, nieve = Color3.fromRGB(150, 222, 255), Color3.fromRGB(235, 246, 255)
		silueta(d.personaje, frio, 0.18, 0.45)
		estatua(d.personaje, Color3.fromRGB(170, 228, 255), HIELO, 0.18)
		for i, nombre in { "RacimoA", "RacimoB", "RacimoC" } do -- los racimos lo encierran y truenan solos
			local a = i / 3 * math.pi * 2 + 0.6
			Vfx.brota(nombre, CFrame.new(d.pie + V(math.cos(a), 0, math.sin(a)) * 1.5) * A(0, a, 0), 0.8, { entra = 0.2, queda = 1.16, calor = 0.1, color = nieve, brillo = frio, pedazos = HIELOS, desde = V(0.3, 0.1, 0.3) })
		end
		Vfx.piso("FxAro", d.pie, 1, 7, 0.4, nieve, { brillo = 1.8 })
		Vfx.motas("FxCopo", CFrame.new(d.pie + ARRIBA), { n = 10, color = nieve, area = V(4, 1, 4), tam = { 0.6, 1.2, 0 }, vida = { 0.7, 1.2 }, vel = { 4, 12 }, abre = 40, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 2.2, suma = 1 })
		Vfx.vaho(d.pie + ARRIBA, 3, 4, 1.2, nieve, frio)
		sonido("hielo", d.centro, 1)
		task.wait(1.35)
		deshacer(d.personaje, 0)
		Vfx.vuelan(HIELOS, d.centro, 10, 2.4, 0.6, 1.4, { color = frio, piso = d.pie.Y })
		Vfx.estrella(d.centro, 10, BLANCO, 0.22)
		Vfx.motas("FxEstallido", CFrame.new(d.centro), { n = 1, color = d.c1, tam = { 6, 13 }, vida = { 0.28 }, giro = { 0, 360 }, brillo = 2.6, z = 1 })
		Vfx.piso("FxAro", d.pie, 2, 10, 0.4, d.c1, { brillo = 2 })
		Vfx.motas("FxCopo", CFrame.new(d.centro), { n = 12, color = nieve, tam = { 0.7, 1.4, 0 }, vida = { 0.6, 1.1 }, vel = { 10, 26 }, abre = 180, freno = 2, giro = { 0, 360 }, brillo = 2.4, suma = 1 })
		sonido("chasquido", d.centro, 0.7, 1.6)
		sonido("hielo", d.centro, 1.5)
	end },
	rayo = { pose = "MuerteRayo", f = function(d)
		local h = silueta(d.personaje, BLANCO, 0.03, 0.1)
		local giro = azar:NextNumber(0, 6)
		Vfx.mueve("RayoA", 0.34, function(f) -- el rayo que lo fulmina
			local ancho = 0.55 * math.clamp((1 - f) * 2.2, 0.04, 1)
			return CFrame.new(d.pie) * A(0, giro, 0), V(ancho, 2.1, ancho)
		end, { color = d.c1 })
		Vfx.raya("FxCintaRayo", d.pie + ARRIBA * 64, d.pie, 5, d.c1, 0.3, { entra = 0.04, veces = 2, brillo = 2.2 })
		Vfx.estrella(d.centro, 11, BLANCO, 0.2)
		Vfx.halo(d.centro, 12, d.c1, 0.4, 1.3)
		Vfx.alumbra(d.centro + ARRIBA * 4, 40, d.c1, 4, 0.5)
		Vfx.piso("FxGrietas", d.pie, 2, 8, 1.6, d.c1, { entra = 0.06, brillo = 2.6, alfa = { 0, 0, 0.4, 1 }, giro = giro })
		Vfx.piso("FxAro", d.pie, 1, 9, 0.34, BLANCO, { brillo = 1.8 })
		sonido("trueno", d.centro, 1.5, 0.8)
		sonido("zumbido", d.centro, 1, 1.5)
		Vfx.motas("FxArcos", CFrame.new(d.centro), { cada = 16, dura = 0.52, color = d.c1, color2 = BLANCO, area = V(2.4, 4.6, 1.6), tam = { 3, 4.4 }, vida = { 0.07, 0.13 }, giro = { 0, 360 }, brillo = 2.8, suma = 1, z = 0.6 })
		for i = 1, 8 do
			if Dibujo.destellos() then
				h.FillColor = if i % 2 == 0 then d.c1 else Color3.fromRGB(24, 20, 40)
			end
			task.wait(0.065)
		end
		animar(h, 0.5, { FillColor = Color3.fromRGB(40, 36, 44), FillTransparency = 0.35 })
		task.wait(0.35)
		Vfx.polvo(d.pie, 7, 4)
		sonido("choque", d.centro, 0.6, 0.7)
		for i = 1, 4 do -- humea
			humo(d.pie + ARRIBA, 3, 2.6, Color3.fromRGB(70, 66, 78))
			if i % 2 == 1 then
				Vfx.motas("FxArcos", CFrame.new(d.pie + ARRIBA), { n = 2, color = d.c1, area = V(3, 1, 3), tam = { 1.6, 2.6 }, vida = { 0.08, 0.14 }, giro = { 0, 360 }, brillo = 2.6, suma = 1 })
			end
			task.wait(0.25)
		end
		deshacer(d.personaje, 0.6)
	end },
	sombra = { pose = "MuerteSombra", f = function(d)
		local hondo, lila = Color3.fromRGB(30, 12, 48), Color3.fromRGB(170, 110, 255)
		Vfx.piso("FxSelloSombra", d.pie, 1, 6.5, 1.9, d.c1, { entra = 0.3, gira = -2.4, brillo = 1.7, alfa = { 0, 0.1, 0.15, 1 } })
		Vfx.motas("FxRemolino", Vfx.hacia(d.pie + ARRIBA * 0.3, ARRIBA), { n = 1, color = hondo, tam = { 3, 11, 11, 2 }, vida = { 1.9 }, vel = { 0.01 }, alfa = { 1, 0.1, 0.1, 0.1, 0.6 }, gira = { -260 }, mira = PLANO, brillo = 1, suma = 0.1 })
		silueta(d.personaje, Color3.fromRGB(26, 8, 44), 1.2, 0.1)
		sonido("succion", d.centro, 0.7, 1.4)
		sonido("latido", d.centro, 0.8, 1.3)
		for i = 0, 3 do -- tentáculos que lo jalan
			local a = i / 4 * math.pi * 2 + 0.7
			task.delay(i * 0.14, function()
				Vfx.brota(if i % 2 == 0 then "TentaculoA" else "TentaculoB", CFrame.new(d.pie + V(math.cos(a), 0, math.sin(a)) * 2.7) * A(0, -a + math.pi / 2, 0), 0.5, { entra = 0.2, queda = 1.5 - i * 0.14, calor = 0.1, ardor = d.c1, color = lila, sale = "hunde", desde = V(0.5, 0.04, 0.5) })
			end)
		end
		for i = 0, 5 do
			Vfx.espiral(d.pie + ARRIBA * 0.3, 5.5, 1.2, 0.6 + i * 0.5, 2, 2.2, hondo, d.c1, 0.3, { entra = 0.27, suma = 0.15 })
			humo(d.pie, 2, 3, hondo)
			task.wait(0.27)
		end
		deshacer(d.personaje, 0.1)
		task.wait(0.22)
		Vfx.piso("FxAro", d.pie, 1, 8, 0.4, d.c1, { brillo = 2 })
		Vfx.chispas(d.pie + ARRIBA, ARRIBA, 8, 30, 60, d.c2, d.c1)
		Vfx.estrella(d.pie + ARRIBA, 5, lila, 0.2)
	end },
	luz = { pose = "MuerteLuz", f = function(d)
		local claro = d.c1:Lerp(BLANCO, 0.3)
		silueta(d.personaje, claro, 0.7, 0.12)
		Vfx.pilar(d.pie, 1.6, 60, d.c1, d.c2, 1.6)
		Vfx.piso("FxAro", d.pie, 1, 7, 0.5, claro, { brillo = 1.8 })
		sonido("angel", d.centro, 1.1)
		local raiz = d.personaje:FindFirstChild("HumanoidRootPart")
		local der, izq = Vfx.cuerpo("AlaLuzD", d.c1), Vfx.cuerpo("AlaLuzI", d.c1)
		local total = 2.3
		durante(total, function(f) -- le salen alas y lo alzan
			if f >= 1 then
				Vfx.quita(der)
				Vfx.quita(izq)
				return
			end
			local s = f * total
			local abre = 1 - (1 - math.min(1, s / 0.3)) ^ 3
			local k = Vector3.one * 0.42 * math.max(0.02, abre * math.min(1, (1 - f) * 5))
			local a = math.rad(74 - 56 * abre + math.sin(s * 7) * 10)
			local base = (if raiz and raiz:IsA("BasePart") then raiz.CFrame else d.base) * CFrame.new(0, 0.2, 0.7) * A(math.rad(12), 0, 0)
			Vfx.colocar(der, base * CFrame.new(0.4, 0, 0) * A(0, -a, math.rad(-10)), k)
			Vfx.colocar(izq, base * CFrame.new(-0.4, 0, 0) * A(0, a, math.rad(10)), k)
		end)
		Vfx.motas("FxPluma", CFrame.new(d.centro + ARRIBA * 4), { cada = 6, dura = 1.5, color = BLANCO, color2 = d.c1, area = V(6, 3, 6), tam = { 0.9, 1.5, 1.2 }, vida = { 1, 1.6 }, vel = { 0.5, 2 }, abre = 180, cae = 4, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -90, 90 }, brillo = 2, suma = 0.8 })
		task.wait(1.32)
		deshacer(d.personaje, 1)
		Vfx.halo(d.centro + ARRIBA * 2, 12, claro, 0.9, 1.2)
		suelta("FxBrillo", d.centro, ARRIBA, 16, d.c1, BLANCO, 1.2, 12, 10)
		task.wait(0.7)
		Vfx.estrella(d.centro + ARRIBA * 4, 9, BLANCO, 0.3)
		suelta("FxPluma", d.centro + ARRIBA * 3, ARRIBA, 8, BLANCO, d.c1, 1.4, 8, 2)
	end },
	agua = { pose = "MuerteAgua", f = function(d)
		local espuma = d.c2:Lerp(BLANCO, 0.5)
		local raiz = d.personaje:FindFirstChild("HumanoidRootPart")
		local h = silueta(d.personaje, d.c1, 0.35, 0.6)
		-- un anillo de agua se cierra a sus pies y de ahí sale la burbuja que lo levanta
		Vfx.piso("FxOndas", d.pie, 8, 2, 0.35, d.c1, { brillo = 1.6, alfa = { 0.7, 0.1, 0.5 } })
		Vfx.motas("FxSalpica", CFrame.new(d.pie + ARRIBA), { n = 5, color = d.c1, color2 = espuma, area = V(4, 0.4, 4), tam = { 2, 4.6, 3.6 }, vida = { 0.3, 0.5 }, vel = { 3, 9 }, abre = 50, giro = { -20, 20 }, brillo = 1.5, suma = 0.35 })
		sonido("chorro", d.centro, 1.1)
		local total = 1.62
		local bola = Vfx.cuerpo("GotaMarA", espuma, nil, d.c1, 0.55)
		durante(total, function(f)
			if f >= 1 then
				Vfx.quita(bola)
				return
			end
			local s = f * total
			local donde = if raiz and raiz:IsA("BasePart") then raiz.Position else d.centro
			local sube = 5.4 * math.min(1, s / 1.3) ^ 0.8
			local k = 2.9 * math.min(1, s / 0.3) * (1 + math.sin(s * 9) * 0.04)
			Vfx.colocar(bola, CFrame.new(donde + ARRIBA * sube) * A(s * 0.5, s * 0.8, 0), V(k, k * (1.04 - math.sin(s * 9) * 0.04), k))
		end)
		Vfx.motas("Burbuja", CFrame.new(d.pie + ARRIBA), { cada = 16, dura = total - 0.2, color = espuma, color2 = d.c1, area = V(4.4, 1, 4.4), tam = { 0.4, 1, 0.7 }, vida = { 0.8, 1.4 }, vel = { 3, 7 }, abre = 16, sube = 5, brillo = 1.6, suma = 0.4 })
		Vfx.espiral(d.pie, 4, 2.4, 6, 2, 1.4, d.c1, d.c2, 0.9, { entra = 0.8, suma = 0.4 })
		sonido("burbujas", d.centro, 1)
		task.wait(total)
		-- truena y se hace agua
		local arriba = d.centro + ARRIBA * 5.4
		animar(h, 0.05, { FillTransparency = 1 })
		deshacer(d.personaje, 0)
		Vfx.vuelan({ "GotaMarB", "GotaMarC" }, arriba, 9, 6, 0.55, 1.2, { piso = d.pie.Y })
		Vfx.motas("FxSalpica", CFrame.new(arriba), { n = 6, color = d.c1, color2 = espuma, area = V(2, 2, 2), tam = { 3, 7, 6 }, vida = { 0.3, 0.5 }, vel = { 6, 16 }, abre = 180, giro = { 0, 360 }, brillo = 1.6, suma = 0.4 })
		Vfx.halo(arriba, 11, d.c1, 0.35, 1.1)
		sonido("salpica", arriba, 1.2)
		sonido("burbujas", arriba, 1.5, 0.8)
		task.wait(0.38) -- llueve lo que quedó
		Vfx.piso("FxOndas", d.pie, 2, 9, 0.8, espuma, { brillo = 1.6, alfa = { 0, 0.1, 0.5, 1 } })
		Vfx.motas("FxSalpica", CFrame.new(d.pie + ARRIBA * 0.6), { n = 5, color = d.c1, color2 = espuma, area = V(6, 0.3, 6), tam = { 1.6, 3.6, 2.8 }, vida = { 0.3, 0.5 }, vel = { 2, 6 }, abre = 40, giro = { -20, 20 }, brillo = 1.5, suma = 0.35 })
		sonido("salpica", d.pie, 0.8, 0.8)
	end },
	flores = { pose = "MuerteFlores", f = function(d)
		Vfx.pide({ kits = { "PoderJungla" }, dibujos = { "FxPetalo", "Hoja" } })
		local h = silueta(d.personaje, d.c1, 0.4, 0.6)
		local hoja = d.c1:Lerp(BLANCO, 0.35)
		-- tres raíces lo abrazan
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2 + 0.5
			Vfx.brota("RaizGarfio", CFrame.new(d.pie + V(math.cos(a), 0, math.sin(a)) * 3) * A(0, math.pi / 2 - a, 0), 0.7, { entra = 0.16, queda = 1.05, calor = 0, sale = "hunde", color = hoja, desde = V(0.5, 0.05, 0.5) })
		end
		Vfx.polvo(d.pie, 6, 4)
		sonido("rocas", d.pie, 1.5, 0.7)
		task.wait(0.2)
		-- cinco pétalos se cierran sobre él y se vuelven a abrir: ya no hay nadie
		local petalos = {}
		for i = 1, 5 do
			petalos[i] = Vfx.cuerpo("FlorPetalo", BLANCO, nil, d.c2, 0.7)
		end
		local total, cierra, abre = 1.55, 0.24, 0.95
		durante(total, function(f)
			local s = f * total
			local g = if s < cierra then 78 * (1 - (s / cierra) ^ 2) elseif s < abre then math.sin((s - cierra) * 16) * 2 else math.min(84, 84 * ((s - abre) / 0.16) ^ 0.5)
			local k = 0.92 * math.min(1, s / 0.12) * math.min(1, (1 - f) * 5)
			for i, x in petalos do
				if f >= 1 then
					Vfx.quita(x)
				else
					Vfx.colocar(x, CFrame.new(d.pie) * A(0, i / 5 * math.pi * 2, 0) * CFrame.new(0, 0, 1.6 * k) * A(math.rad(g), 0, 0), Vector3.one * math.max(0.02, k))
				end
			end
		end)
		sonido("soplo", d.centro, 0.9, 1)
		task.wait(0.95)
		animar(h, 0.05, { FillTransparency = 1 })
		deshacer(d.personaje, 0)
		Vfx.motas("FxPetalo", CFrame.new(d.centro), { n = 20, color = d.c2, color2 = BLANCO, area = V(2, 3, 2), tam = { 0.8, 1.4, 0.9 }, vida = { 1, 1.9 }, vel = { 8, 20 }, abre = 90, cae = 8, freno = 2.2, giro = { 0, 360 }, gira = { -160, 160 }, brillo = 1.7 })
		Vfx.motas("Hoja", CFrame.new(d.centro), { n = 8, color = d.c1, area = V(2, 3, 2), tam = { 0.8, 1.2, 0.8 }, vida = { 0.9, 1.6 }, vel = { 6, 16 }, abre = 90, cae = 12, freno = 2, giro = { 0, 360 }, gira = { -180, 180 }, brillo = 1.3 })
		Vfx.halo(d.centro, 11, d.c2, 0.4, 1.1)
		Vfx.piso("FxOndas", d.pie, 2, 10, 0.7, d.c1, { brillo = 1.6, alfa = { 0, 0.1, 0.5, 1 } })
		sonido("carillon", d.centro, 1.2, 1)
		sonido("soplo", d.centro, 1.4, 0.9)
	end },
	cosmos = { pose = "MuerteCosmos", f = function(d)
		local hoyo = d.centro + ARRIBA * 4.6
		local traga = 1.24
		Vfx.mueve("AgujeroNegro", traga + 0.16, function(f)
			local s = f * (traga + 0.16)
			local k = if s < traga then 0.06 + 0.42 * (s / traga) ^ 1.6 else 0.48 * math.max(0.03, 1 - (s - traga) / 0.16)
			return CFrame.new(hoyo) * A(0.25, -s * 4, 0.2), k
		end, { color = d.c2 })
		Vfx.motas("FxHalo", CFrame.new(hoyo), { n = 1, color = d.c1, tam = { 4, 13, 12 }, vida = { traga }, alfa = { 1, 0.5, 0.45, 1 }, brillo = 1.2, suma = 1, z = -2 })
		Vfx.motas("FxEstrellitas", CFrame.new(hoyo), { cada = 10, dura = traga - 0.2, color = d.c1, color2 = BLANCO, area = V(12, 9, 12), tam = { 1.6, 1, 0 }, vida = { 0.35, 0.5 }, vel = { 0 }, giro = { 0, 360 }, brillo = 2.6, suma = 1 })
		sonido("succion", d.centro, 0.6, 1.5)
		for i = 1, 4 do
			Vfx.junta(hoyo, 10 - i, 5, if i % 2 == 0 then d.c2 else d.c1, 0.3)
			Vfx.espiral(d.pie, 3.6, 0.6, 7.5, 2, 1.3, if i % 2 == 0 then d.c1 else d.c2, BLANCO, 0.26, { entra = 0.22 })
			task.wait(0.26)
		end
		task.wait(0.1)
		deshacer(d.personaje, 0)
		task.wait(0.16)
		Vfx.estrella(hoyo, 14, BLANCO, 0.34)
		Vfx.halo(hoyo, 15, d.c1, 0.5, 1.3)
		Vfx.aro(hoyo, d.base.LookVector, 7, d.c2, 0.4)
		Vfx.alumbra(hoyo, 40, d.c1, 4, 0.4)
		Vfx.motas("FxEstrellitas", CFrame.new(hoyo), { n = 14, color = d.c2, color2 = BLANCO, tam = { 1.4, 2, 0 }, vida = { 0.6, 1.1 }, vel = { 8, 22 }, abre = 180, freno = 2, giro = { 0, 360 }, brillo = 2.6, suma = 1 })
		sonido("golpazo", hoyo, 1.3)
	end },
}
local CUAL: { [string]: string } = {
	Espada = "corte", Dragon = "corte", Lanza = "golpe", Martillo = "golpe", Runas = "piedra", Maldicion = "piedra", Fuego = "ceniza",
	Hielo = "hielo", Rayo = "rayo", Sombra = "sombra", Guadana = "sombra", Alba = "luz", Arco = "luz", Cosmos = "cosmos", Dagas = "corte", Marea = "agua",
	Punos = "golpe", Jungla = "flores", Cadenas = "golpe", Tiempo = "piedra", Tridente = "agua", Serpiente = "flores",
}
-- Del color del golpe que lo venció: con `rework` de los que cambian de color, el segundo de esa reliquia.
function Escenas.caida(personaje: Model, familia: string?, pos: Vector3, rework: number?)
	local r = personaje:FindFirstChild("HumanoidRootPart")
	local con = if familia and Habilidades.Familias[familia] then familia else "Espada"
	local c1, c2 = Habilidades.colores(con, rework)
	local m = MUERTES[CUAL[con]]
	local base = if r and r:IsA("BasePart") then r.CFrame else CFrame.new(pos)
	local h = personaje:FindFirstChildOfClass("Humanoid")
	local alPiso = if h and r and r:IsA("BasePart") and h.RigType == Enum.HumanoidRigType.R15 then h.HipHeight + r.Size.Y / 2 else 3
	Animaciones.morir(personaje, m.pose)
	Poderes.preparar(con, rework)
	m.f({
		personaje = personaje, centro = base.Position, pie = base.Position - ARRIBA * (alPiso - 0.2), base = base, familia = con,
		c1 = c1, c2 = c2,
	})
end

-- Confeti y el icono del meme saltando donde cayó el rival.
function Escenas.victoria(pos: Vector3, icono: string)
	for i = 0, 5 do -- confeti de seis colores
		Vfx.motas("FxCuadritos", CFrame.new(pos + ARRIBA * 2), { n = 7, color = Color3.fromHSV(i / 6, 0.8, 1), tam = { 2.6, 2.6, 2 }, vida = { 1.2, 1.8 }, vel = { 14, 27 }, abre = 48, cae = 26, freno = 1.5, alfa = { 0, 0, 0.1, 1 }, brillo = 1.6 })
	end
	Vfx.piso("FxAro", pos, 1, 9, 0.4, Color3.fromRGB(255, 226, 120), { brillo = 1.8 })
	local eje = parte(BOLA, Vector3.one * 0.2, CFrame.new(pos + ARRIBA * 4.5), BLANCO, NEON, 1)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(0.5, 0.5)
	b.AlwaysOnTop = true
	b.Parent = eje
	local t = Piezas.dibujo(b, icono, Iconos.emoji(icono) or "", UDim2.fromScale(1, 1), UDim2.new())
	if t:IsA("ImageLabel") then
		t.ResampleMode = Enum.ResamplerMode.Pixelated -- de cerca, sus cuadritos
	end
	animar(b, 0.5, { Size = UDim2.fromScale(5, 5), StudsOffset = Vector3.new(0, 2.2, 0) }, Enum.EasingStyle.Elastic)
	for i = 1, 6 do
		task.delay(0.4 + i * 0.12, function()
			animar(t, 0.12, { Rotation = if i % 2 == 0 then 14 else -14 })
		end)
	end
	task.delay(1.7, function()
		animar(t, 0.4, if t:IsA("ImageLabel") then { ImageTransparency = 1 } else { TextTransparency = 1 } :: { [string]: any })
	end)
	Debris:AddItem(eje, 2.2)
end

-- ===== Altar: el poder se une a ti =====
-- Con la reliquia despierta (2 = casi todos sus ataques en Rework II), la ceremonia va en su segundo color.
function Escenas.vincular(personaje: Model?, familia: string, rareza: number, altar: Vector3, propio: boolean, despierta: number?)
	local f, r = Habilidades.Familias[familia], Botin.de(familia, rareza)
	local visto = if despierta == 2 then Habilidades.CAMBIA else 0
	local c1, suyo = Habilidades.colores(familia, visto)
	local c2 = if r.gema >= 5 then r.color else suyo
	local gema = altar + ARRIBA * 6
	local cuerpo = if personaje then personaje:FindFirstChild("HumanoidRootPart") else nil
	local function pecho(): Vector3
		return if cuerpo and cuerpo:IsA("BasePart") then cuerpo.Position + ARRIBA * 2 else gema
	end
	if personaje then
		Animaciones.tocar(personaje, "Ritual")
	end
	Cine.cargar(propio, c1, 1.25, true)
	Cine.oscurecer(gema, c1:Lerp(BLANCO, 0.45), 1.6, not propio)
	Vfx.pide({ dibujos = { "FxSello" .. familia } })
	Poderes.preparar(familia, visto)
	local poder = Poderes.de(familia, visto)
	local mota = "FxBrillo" -- el dibujo propio de la familia, si tiene
	for _, nombre in (if poder and poder.usa.dibujos then poder.usa.dibujos else {}) :: { string } do
		if string.sub(nombre, 1, 7) ~= "FxCinta" then
			mota = nombre
			break
		end
	end
	Vfx.piso("FxSello" .. familia, altar, 3, 11, 1.5, c1, { entra = 0.4, gira = 1.2, brillo = 1.9, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
	Vfx.piso("FxOndas", altar, 12, 3, 0.8, c2, { brillo = 1.4, alto = 0.56, alfa = { 0.7, 0.1, 0.5 } })
	sonido("ascenso", gema, 0.9)
	sonido("magia", gema, 0.8)
	for i = 1, 6 do -- los cristales alimentan la gema
		local a = i / 6 * math.pi * 2
		local q = altar + V(math.cos(a) * 8.4, 4.7, math.sin(a) * 8.4)
		task.delay(i * 0.09, function()
			Vfx.cinta("FxCintaEnergia", { q, (q + gema) / 2 + ARRIBA * 2.5, gema }, 1.5, c2, 0.7, { entra = 0.18, brillo = 2, corre = -3, color2 = c1 })
			Vfx.estrella(q, 2.6, BLANCO, 0.2)
			local esquirla = parte(BLOQUE, V(0.3, 0.9, 0.3), CFrame.new(q) * A(0.6, a, 0.4), c2, NEON) -- un pedacito de cristal viaja a la gema
			animar(esquirla, 0.7, { CFrame = CFrame.new(gema) * A(3, a + 4, 1), Size = V(0.1, 0.3, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(esquirla, 0.72)
		end)
	end
	local orbe = parte(BOLA, Vector3.one * 0.6, CFrame.new(gema), c1:Lerp(BLANCO, 0.5), NEON)
	animar(orbe, 0.8, { Size = Vector3.one * 2.2 }, Enum.EasingStyle.Back)
	Vfx.prende(orbe, CFrame.new(), "FxHalo", { cada = 14, dura = 1.2, color = c1, tam = { 7, 5 }, vida = { 0.12, 0.16 }, alfa = { 0.5, 1 }, brillo = 1.4, suma = 1, pega = true })
	Vfx.prende(orbe, CFrame.new(), mota, { cada = 14, dura = 1.2, color = c1, color2 = BLANCO, tam = { 1.2, 1.8, 0 }, vida = { 0.3, 0.55 }, vel = { 4, 10 }, abre = 180, giro = { 0, 360 }, brillo = 2.4, suma = 0.9 })
	Vfx.cola(orbe, "FxCintaEnergia", 2.6, c1, c2, 0.3)
	Vfx.espiral(altar + ARRIBA * 1.5, 7, 1, 4.5, 3, 1.4, c1, c2, 0.5, { entra = 0.8 })
	for i = 0, 2 do
		task.delay(i * 0.26, Vfx.junta, gema, 9, 6, if i % 2 == 0 then c1 else c2, 0.3)
	end
	task.wait(0.88)
	local desde = gema
	durante(0.26, function(g) -- del altar al pecho, en arco
		local fin = pecho()
		orbe.CFrame = CFrame.new(desde:Lerp(fin, g) + ARRIBA * math.sin(g * math.pi) * 3)
		orbe.Size = Vector3.one * (2.2 - g * 1.4)
	end)
	task.wait(0.27)
	orbe.Transparency = 1
	Debris:AddItem(orbe, 0.5)
	local p = pecho()
	local pie = Vfx.suelo(p)
	Vfx.estrella(p, 13, BLANCO, 0.3)
	Vfx.halo(p, 16, c1, 0.6, 1.3)
	Vfx.aro(p, (altar - p) * V(1, 0, 1) + V(0, 0, 0.01), 7, c2, 0.4)
	Vfx.pilar(pie, 1.6, 60, c1, c2, 0.8)
	Vfx.piso("FxOndas", pie, 2, 15, 0.6, c1, { brillo = 1.5, alto = 0.56 })
	Vfx.piso("FxSello" .. familia, pie, 2, 7, 1.2, c1, { entra = 0.14, gira = -2, brillo = 2, alfa = { 0, 0.1, 0.3, 1 } })
	Vfx.espiral(pie, 3.4, 4.4, 9, 2, 1.5, c1, c2, 0.5, { entra = 0.3 })
	Vfx.motas(mota, CFrame.new(p), { n = 14, color = c1, color2 = BLANCO, tam = { 1.2, 2, 0 }, vida = { 0.6, 1.1 }, vel = { 10, 24 }, abre = 180, freno = 2, giro = { 0, 360 }, brillo = 2.4, suma = 0.9 })
	Vfx.orbitas(pie + ARRIBA * 2, 3, 7, 9, 0.9, c1, c2)
	sonido("explosion", p, 1.2)
	sonido("golpazo", p, 1.2)
	sacudir(0.8, p)
	if propio then
		Cine.tarjeta("PODER UNIDO", f.corto, r.nombre, c1, 2.2, familia)
	end
end

-- ===== Arma escondida =====
-- Cada jalón saca chispas de la piedra.
function Escenas.toque(agarre: Vector3, color: Color3, avance: number)
	Vfx.pide(DE_SACAR) -- con el primer jalón: cuando por fin sale ya están
	local p = agarre - ARRIBA * 2.6
	Vfx.chispas(p, ARRIBA, 3 + math.floor(avance * 6), 16 + avance * 22, 55, color, BLANCO)
	Vfx.estrella(p, 2 + avance * 3, BLANCO, 0.14)
	Vfx.motas("FxRoca", CFrame.new(p), { n = 2 + math.floor(avance * 3), color = Color3.fromRGB(170, 160, 150), tam = { 0.5, 0.4, 0 }, vida = { 0.4, 0.7 }, vel = { 6, 14 }, abre = 60, cae = 40, giro = { 0, 360 }, gira = { -300, 300 }, brillo = 1.2, suma = 0 })
	if avance > 0.5 then
		Vfx.piso("FxGrietas", p, 1, 2 + avance * 3, 0.5, color, { entra = 0.06, brillo = 2.2, alfa = { 0, 0, 0.4, 1 }, giro = azar:NextNumber(0, 6) })
	end
	sonido(if azar:NextNumber() < 0.5 then "raspar" else "acero", agarre, 0.8 + avance * 0.8, 0.5)
	sacudir(0.12 + avance * 0.3)
end

-- La que está viva: se arranca sola, abre el ojo que trae en la guarda, te mira y se va por el techo roto. `hoja`: el arma, si la ves.
local ROSA, MIEL = Color3.fromRGB(255, 143, 163), Color3.fromRGB(255, 194, 122)
local OJO = { -- pieza, medidas, dónde respecto al centro del ojo (X a lo ancho, Y a lo alto, Z hacia quien mira) y color
	{ "blanco", Vector3.new(1.1, 0.62, 0.14), Vector3.new(0, 0, 0), Color3.fromRGB(58, 26, 46) },
	{ "iris", Vector3.new(0.5, 0.5, 0.16), Vector3.new(0, 0, 0.03), ROSA },
	{ "brasa", Vector3.new(0.26, 0.38, 0.16), Vector3.new(0, 0, 0.05), MIEL },
	{ "pupila", Vector3.new(0.1, 0.44, 0.16), Vector3.new(0, 0, 0.08), Color3.fromRGB(40, 8, 24) },
	{ "brillo", Vector3.new(0.09, 0.09, 0.16), Vector3.new(0.1, 0.13, 0.1), BLANCO },
} :: { { any } }
local PARPADO = Color3.fromRGB(255, 205, 96)
function Escenas.huye(personaje: Model?, familia: string, piedra: BasePart, hoja: BasePart?, dura: number, propio: boolean)
	local H, f = Cine.Huida, Habilidades.Familias[familia]
	local cima = piedra.Position + ARRIBA * piedra.Size.Y / 2
	local suelo = Vector3.new(piedra.Position.X, 0.6, piedra.Position.Z)
	local frente = -piedra.CFrame.LookVector
	-- se arranca: piedras, luz y quien jalaba sale para atrás
	Vfx.pilar(cima, 1.3, 40, ROSA, BLANCO, 0.6)
	Vfx.vuelan(ROCAS, cima, 9, 3, 0.5, 1.3, { tinte = piedra.Color })
	flotan(suelo, piedra.CFrame.LookVector, 8, 10, 9, H.Salta, piedra.Color)
	Vfx.piso("FxAro", suelo, 3, 20, 0.6, ROSA, { brillo = 1.8 })
	Vfx.piso("FxGrietas", suelo, 3, 10, H.Salta, ROSA, { entra = 0.1, brillo = 2.4, alfa = { 0, 0, 0.1, 1 } })
	Vfx.polvo(suelo, 10, 7, piedra.Color)
	Vfx.estrella(cima, 10, BLANCO, 0.24)
	sonido("derrumbe", cima, 1.2, 1.2)
	sonido("golpazo", cima, 1.1)
	sacudir(1, cima)
	if personaje then
		Animaciones.tocar(personaje, "EsquivarAtras")
	end
	if hoja then
		local desde = hoja.CFrame
		local ojos = {}
		for i, o in OJO do
			ojos[i] = parte(BLOQUE, o[2], desde, o[4], NEON, 1)
		end
		local parpados = { parte(BLOQUE, Vector3.new(1.36, 0.5, 0.3), desde, PARPADO, NEON, 1), parte(BLOQUE, Vector3.new(1.36, 0.5, 0.3), desde, PARPADO, NEON, 1) }
		local estira = parpados[1].Size
		durante(dura, function(k)
			local t = k * dura
			local sube = 1.9 * (1 - math.exp(-t * 3.2)) + math.sin(t * 2.6) * 0.12
			local s = math.max(0, t - H.Salta)
			local carga = math.clamp(s / 0.28, 0, 1)
			sube += -0.8 * math.sin(carga * math.pi / 2) + (if s > 0.28 then (s - 0.28) ^ 2 * 90 else 0) -- toma impulso y se va
			local tiembla = if t < 0.7 then 0.05 * (0.7 - t) else 0
			hoja.CFrame = CFrame.new(ARRIBA * sube + Vector3.new(azar:NextNumber(-tiembla, tiembla) * 6, 0, azar:NextNumber(-tiembla, tiembla) * 6)) * desde
			-- el ojo se abre, busca a los lados y se queda contigo
			local abre = math.clamp((t - H.Ojo) / 0.16, 0, 1)
			local mira = if t < H.Ojo + 0.75 then math.sin((t - H.Ojo) * 9) * 0.2 * abre else 0
			local centro = CFrame.lookAt(hoja.Position - ARRIBA * 1.12 + frente * 0.42, hoja.Position - ARRIBA * 1.12 + frente * 4) * CFrame.Angles(0, math.pi, 0)
			for i, o in OJO do
				ojos[i].Transparency = if t > H.Ojo - 0.05 then 0 else 1
				ojos[i].CFrame = centro * CFrame.new(o[3] + (if i > 1 then Vector3.new(mira, 0, 0) else Vector3.zero))
			end
			for i, p in parpados do
				local lado = if i == 1 then 1 else -1
				p.Transparency = if t > H.Ojo - 0.25 then 0 else 1
				p.Size = Vector3.new(estira.X, 0.36 - abre * 0.2, estira.Z)
				p.CFrame = centro * CFrame.new(0, lado * (0.17 + abre * 0.26), 0.08)
			end
			if k >= 1 then
				hoja:Destroy()
				for _, p in ojos do
					p:Destroy()
				end
				for _, p in parpados do
					p:Destroy()
				end
			end
		end)
	end
	task.wait(H.Ojo)
	-- abre el ojo
	local ojo = (if hoja then hoja.Position else cima + ARRIBA * 5) - ARRIBA * 1.1
	Vfx.alumbra(ojo - frente * 3, 20, ROSA, 3, 1.2) -- por detrás: que no tape el ojo
	Vfx.motas("FxHalo", CFrame.new(ojo - frente * 1.5), { n = 1, color = ROSA, tam = { 3, 9, 8 }, vida = { H.Salta - H.Ojo }, alfa = { 1, 0.5, 0.5, 1 }, brillo = 1.2, suma = 1, z = -2 })
	sonido("angel", ojo, 0.75, 1.1)
	sonido("zumbido", ojo, 0.6, 1)
	sacudir(0.4, ojo)
	if propio then
		Cine.tarjeta("¡La espada está viva!", f.corto, "Véncela y será tuya", ROSA, H.Salta - H.Ojo + 0.3)
	end
	for i = 1, 3 do
		Vfx.junta(ojo - frente * 0.8, 6, 5, if i % 2 == 0 then MIEL else ROSA, 0.4)
		task.wait((H.Salta - H.Ojo) / 3)
	end
	-- se va
	task.wait(0.28)
	Vfx.pilar(cima, 1.8, 90, MIEL, ROSA, 0.8)
	Vfx.piso("FxAro", cima, 2, 16, 0.5, MIEL, { brillo = 2 })
	Vfx.espiral(cima, 2, 5, 22, 3, 2, ROSA, BLANCO, 0.5, { entra = 0.3 })
	Vfx.rachas(cima + ARRIBA * 4, ARRIBA, 6, 8, 60, 14, MIEL)
	sonido("viento", cima, 1.5, 1.4)
	sonido("explosion", cima, 1.3, 0.8)
	sacudir(1.2, cima)
end

-- La escena de sacarla. Los tiempos son los de las cámaras (Cine.Tiempos).
local EN_ALTO: { [string]: number } = { Punos = 5 } -- a qué altura cae el rayo: en la punta de la hoja en alto, o donde chocan los puños
function Escenas.sacar(personaje: Model?, familia: string, rareza: number, piedra: BasePart, propio: boolean)
	local T = Cine.Tiempos
	local f, r = Habilidades.Familias[familia], Botin.de(familia, rareza)
	local c1, c2 = f.color, f.color2
	local cima = piedra.Position + ARRIBA * piedra.Size.Y / 2
	local suelo = Vector3.new(piedra.Position.X, 0.6, piedra.Position.Z)
	local punta = cima + ARRIBA * (EN_ALTO[familia] or 12.6)
	local inicio = os.clock()
	local function hasta(t: number)
		local falta = t - (os.clock() - inicio)
		if falta > 0 then
			task.wait(falta)
		end
	end
	if personaje then
		Animaciones.sacar(personaje, familia)
	end
	-- sale: pantallazo, piedras y una ola de luz
	Vfx.pide({ dibujos = { "FxSello" .. familia } })
	local atras = piedra.CFrame.LookVector
	Vfx.pilar(cima, 1.8, 60, c1, BLANCO, 0.9)
	Vfx.vuelan(ROCAS, cima, 10, 3, 0.55, 1.4, { tinte = piedra.Color })
	-- detrás de quien la saca (la primera toma es de frente) y caen antes de la toma por la espalda: así no tapan la cámara
	flotan(suelo, atras, 9, 12, 12, T.Espalda - 0.35, piedra.Color)
	Vfx.estrella(cima, 11, BLANCO, 0.26)
	Vfx.polvo(suelo, 12, 8, piedra.Color)
	Vfx.piso("FxSello" .. familia, suelo, 3, 15, T.Cerca, c1, { entra = 0.5, gira = 0.7, brillo = 1.7, alto = 0.5, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
	for i = 0, 2 do
		task.delay(i * 0.12, function()
			Vfx.piso("FxAro", suelo + ARRIBA * i, 3, 22 + i * 4, 0.7, if i % 2 == 0 then c1 else c2, { brillo = 1.8, alto = 0.3 + i })
		end)
	end
	sonido("derrumbe", cima, 1.1, 1.3)
	sonido("golpazo", cima, 1)
	sonido("angel", cima, 0.9, 1.1)
	sacudir(1.1, cima)
	for i = 1, 4 do
		Vfx.espiral(cima, 4.4, 2.4, 13, 2, 1.5, if i % 2 == 0 then c1 else c2, if i % 2 == 0 then c2 else c1, 0.4, { entra = 0.3 })
		task.wait(0.3)
	end
	-- el cielo se oscurece
	hasta(T.Espalda)
	Cine.oscurecer(cima, c1:Lerp(Color3.fromRGB(110, 110, 160), 0.7), T.Cerca - T.Espalda, not propio)
	sonido("viento", cima, 0.8, 1.4)
	sonido("retumbo", cima, 0.7)
	Vfx.alumbra(cima + ARRIBA * 9, 34, c1, 3, T.Rayo - T.Espalda + 0.3) -- la hoja alumbra a quien la sostiene
	Vfx.alumbra(cima + atras * 7 + ARRIBA * 4, 22, c1:Lerp(BLANCO, 0.5), 3, T.Rayo - T.Espalda + 0.3) -- y otra luz para su espalda, que es lo que se ve
	Vfx.lamina("FxSello" .. familia, Vfx.hacia(punta + ARRIBA * 30, (atras * 0.5 - ARRIBA).Unit), 4, 20, T.Rayo - T.Espalda + 0.5, c1, { entra = 0.6, gira = -1, brillo = 2, alfa = { 0, 0.1, 0.15, 0.2, 1 } })
	for i = 1, 6 do -- relámpagos que se van juntando arriba
		local a = azar:NextNumber(0, 6.28)
		Vfx.raya("FxCintaRayo", punta + V(math.cos(a) * 26, 42, math.sin(a) * 26), punta + V(math.cos(a) * 5, 27, math.sin(a) * 5), 4, c1, 0.2, { entra = 0.05, veces = 2, brillo = 2.2, color2 = c2 })
		Vfx.junta(punta, 14, 5, if i % 2 == 0 then c2 else c1, 0.3)
		Vfx.estrella(punta, 2 + i * 0.6, BLANCO, 0.2)
		task.wait(0.22)
	end
	-- cae el rayo
	hasta(T.Rayo)
	local giro = azar:NextNumber(0, 6)
	Vfx.mueve("RayoA", 0.7, function(g) -- el rayo esculpido cae en la punta
		local ancho = 1.1 * math.clamp((1 - g) * 1.8, 0.04, 1) * (if math.floor(g * 14) % 3 == 2 then 0.6 else 1)
		return CFrame.new(punta) * A(0, giro, 0), V(ancho, 2.6, ancho)
	end, { color = c1 })
	Vfx.raya("FxCintaRayo", punta + ARRIBA * 80, punta, 9, c1, 0.6, { entra = 0.04, veces = 3, brillo = 2.4, color2 = c2 })
	Cine.impacto(cima, c1, { ajena = not propio, radio = 14 })
	Vfx.pilar(cima, 2.6, 120, c1, c2, 1)
	Vfx.estrella(punta, 22, BLANCO, 0.4)
	Vfx.halo(punta, 26, c1, 0.9, 1.3)
	Vfx.aro(punta, atras, 9, c2, 0.5)
	Vfx.piso("FxGrietas", suelo, 5, 18, 3, c1, { entra = 0.1, brillo = 2.6, alfa = { 0, 0, 0.3, 1 }, giro = giro })
	Vfx.piso("FxOndas", suelo, 4, 26, 0.8, c1, { brillo = 1.5, alto = 0.56 })
	Vfx.piso("FxAro", suelo, 4, 28, 0.6, BLANCO, { brillo = 1.8 })
	Vfx.alumbra(punta, 60, c1, 4, 1.4)
	Vfx.orbitas(cima, 4, 9, 14, 1.2, c1, c2)
	sonido("trueno", cima, 1, 1.4)
	sonido("explosion", cima, 0.7, 1.3)
	sacudir(1.6, cima)
	-- la hoja se queda cargada: arcos y aros de colores
	local n = 0
	while os.clock() - inicio < T.Cerca - 0.1 do
		n += 1
		local a = azar:NextNumber(0, 6.28)
		local toca = suelo + V(math.cos(a) * 8, 0, math.sin(a) * 8)
		Vfx.raya("FxCintaRayo", punta - ARRIBA * azar:NextNumber(0, 5), toca, 1.6, if n % 3 == 0 then c2 else c1, 0.18, { entra = 0.04, veces = 2, brillo = 2.2 })
		if n % 3 == 0 then
			Vfx.piso("FxAro", cima, 2, 9, 0.5, if n % 2 == 0 then c1 else c2, { brillo = 1.8, alto = n % 9 })
			Vfx.chispas(toca, ARRIBA, 3, 20, 50, c1, BLANCO)
			sonido("zumbido", cima, 1.1, 0.7)
		end
		task.wait(0.11)
	end
	-- de cerca, con su nombre
	hasta(T.Cerca)
	if propio then
		Cine.fogonazo(c1, 0.35)
		Cine.tarjeta(if Config.Escondidas[familia].guarda then "LA VENCISTE: AHORA ES TUYA" else "ARMA ESCONDIDA", f.nombre, `{r.nombre} · {f.habilidades[4].nombre}`, if EN_ALTO[familia] then c2 else c1, T.Fin - T.Cerca - 0.6, familia)
		sonido("victoria", nil, 0.85)
	end
	local falta = T.Fin - 0.6 - (os.clock() - inicio)
	if falta > 0.2 then -- pétalos y chispas de luz cayendo
		local arriba = CFrame.new(cima + ARRIBA * 8)
		Vfx.motas(if familia == "Alba" or familia == "Arco" then "FxPluma" else "FxPetalo", arriba, { cada = 9, dura = falta, color = c1, color2 = BLANCO, area = V(11, 3, 11), tam = { 0.9, 1.3, 1 }, vida = { 1.2, 1.8 }, vel = { 0.5, 2 }, abre = 180, cae = 5, alfa = { 0, 0, 0.2, 1 }, giro = { 0, 360 }, gira = { -120, 120 }, brillo = 2, suma = 0.7 })
		Vfx.motas("FxBrillo", arriba, { cada = 8, dura = falta, color = c2, color2 = BLANCO, area = V(11, 5, 11), tam = { 0.4, 0.9, 0 }, vida = { 0.6, 1 }, vel = { 0.5, 2 }, abre = 180, cae = 3, brillo = 3, suma = 1 })
		Vfx.espiral(cima, 5, 3, 12, 2, 1.2, c1, c2, math.min(falta, 1.2), { entra = 0.5 })
		task.wait(falta)
	end
end

-- El dibujo y el nombre del sonido de victoria, para el letrero.
function Escenas.meme(id: unknown): (string, string)
	local m = Config.meme(id)
	if m then
		return Iconos.meme(m.id), m.nombre
	end
	return "Exclusivo", ""
end

return Escenas
