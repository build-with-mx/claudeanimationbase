--!strict
-- Escenas completas: cómo cae un jugador según lo que lo venció, la victoria con su meme,
-- unir un poder en el altar y sacar un arma escondida de la piedra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))

local azar, parte, animar, desvanecer, sonido = Dibujo.azar, Dibujo.parte, Dibujo.animar, Dibujo.desvanecer, Dibujo.sonido
local NEON, LISO, PIEDRA, HIELO = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Slate, Enum.Material.Ice
local BLOQUE, BOLA, CILINDRO = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local BLANCO, NEGRO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local ARRIBA = Vector3.new(0, 1, 0)
local DE_PIE = CFrame.Angles(0, 0, math.rad(90))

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
-- Pedazos que saltan de donde estaba el cuerpo y caen al suelo.
local function pedazos(centro: Vector3, piso: number, cuantos: number, fuerza: number, color: Color3, color2: Color3, material: Enum.Material, t: number)
	local lista = {}
	for i = 1, cuantos do
		local tam = azar:NextNumber(0.45, 1.15)
		local desde = centro + Vector3.new(azar:NextNumber(-1.2, 1.2), azar:NextNumber(-2.4, 2.4), azar:NextNumber(-0.6, 0.6))
		local p = parte(BLOQUE, Vector3.new(tam, tam * azar:NextNumber(0.6, 1.4), tam), CFrame.new(desde), color:Lerp(color2, azar:NextNumber()), material)
		local dir = azar:NextUnitVector() * fuerza + ARRIBA * fuerza * 0.7
		lista[i] = { p = p, desde = desde, v = dir, giro = azar:NextUnitVector() * 9, suelo = piso + tam / 2 }
		Dibujo.luego(t - 0.35, p, 0.3)
	end
	Dibujo.durante(t, function(f)
		local s = f * t
		for _, q in lista do
			local pos = q.desde + q.v * s - ARRIBA * 32 * s * s
			local g = q.giro * math.min(s, 0.6)
			q.p.CFrame = CFrame.new(pos.X, math.max(q.suelo, pos.Y), pos.Z) * CFrame.Angles(g.X, g.Y, g.Z)
		end
	end)
end

type Caida = { personaje: Model, centro: Vector3, pie: Vector3, base: CFrame, c1: Color3, c2: Color3, familia: string }
local MUERTES: { [string]: { pose: string, f: (Caida) -> () } } = {
	corte = { pose = "MuerteCorte", f = function(d)
		local lado = CFrame.lookAt(d.centro, d.centro + d.base.LookVector) * CFrame.Angles(0, 0, math.rad(38))
		Dibujo.mediaLuna(lado, 5, -110, 110, d.c1, d.c2, 1.3, 0.4)
		local dir = lado.RightVector
		Dibujo.trazo({ d.centro - dir * 9, d.centro, d.centro + dir * 9 }, 0.7, BLANCO, d.c1, 0.05, 0.45)
		sonido("filo", d.centro, 0.8, 1.4)
		task.wait(0.75) -- rodillas al suelo
		Dibujo.polvo(d.centro, 6)
		sonido("golpe", d.centro, 0.6)
		task.wait(0.6)
		Dibujo.polvo(d.centro + d.base.LookVector * 2, 12)
		sonido("choque", d.centro, 0.6, 0.8)
		task.wait(0.7)
		for i = 0, 2 do
			Dibujo.particulas(d.pie + d.base.LookVector * i * 1.6 + ARRIBA, d.c1, BLANCO, 12, 7, 0.8, 1.1, nil, -9)
		end
		deshacer(d.personaje, 0.7)
	end },
	golpe = { pose = "MuerteAtras", f = function(d)
		local atras = -d.base.LookVector
		Dibujo.estrella(d.centro, 9, d.c1, 0.3, 8, 15)
		Dibujo.onda(d.centro, d.c1, 9, 0.4)
		Dibujo.trazo({ d.centro, d.centro + atras * 5 + ARRIBA * 1.6, d.pie + atras * 9 }, 2, d.c1, d.c2, 0.4, 0.4)
		sonido("golpazo", d.centro, 1.1)
		task.wait(0.52)
		local cae = d.pie + atras * 9
		Dibujo.grietas(cae, 7, d.c1, 7)
		Dibujo.escombros(cae, Color3.fromRGB(96, 90, 84), 6, 4)
		Dibujo.polvo(cae + ARRIBA * 3, 14)
		Dibujo.sacudir(0.4, cae)
		sonido("rocas", cae, 1.1)
		task.wait(1.4)
		Dibujo.particulas(cae + ARRIBA, d.c1, BLANCO, 22, 8, 0.9, 1, nil, -9)
		deshacer(d.personaje, 0.7)
	end },
	piedra = { pose = "MuertePiedra", f = function(d)
		local arena = d.familia == "Maldicion"
		local color = if arena then Color3.fromRGB(216, 184, 112) else Color3.fromRGB(118, 116, 122)
		silueta(d.personaje, color, 0.45, 0.42)
		estatua(d.personaje, color, if arena then Enum.Material.Sand else PIEDRA, 0.45)
		Dibujo.sello(d.pie, 5, d.c1, d.c2, 1, false)
		sonido(if arena then "raspar" else "rocas", d.centro, 0.9, 1.3)
		task.wait(0.95)
		for _ = 1, 3 do -- se agrieta con luz
			Dibujo.chispaX(d.centro + Vector3.new(azar:NextNumber(-1, 1), azar:NextNumber(-1.5, 1.8), 0), d.c1, 2)
			sonido("chasquido", d.centro, 0.8)
			task.wait(0.13)
		end
		deshacer(d.personaje, 0)
		pedazos(d.centro, d.pie.Y - 0.1, 18, if arena then 5 else 9, color, color:Lerp(NEGRO, 0.35), if arena then Enum.Material.Sand else PIEDRA, 1.7)
		Dibujo.particulas(d.centro, color, color, 20, 12, 2, 1, Dibujo.HUMO, 6)
		sonido("derrumbe", d.centro, 1.3)
	end },
	ceniza = { pose = "MuerteFuego", f = function(d)
		local h = silueta(d.personaje, d.c1, 0.2, 0.15)
		Dibujo.particulas(d.centro, d.c1, d.c2, 34, 12, 2.4, 0.9, Dibujo.LLAMA, -12)
		Dibujo.destello(d.centro, d.c1, 30, 0.8)
		sonido("explosion", d.centro, 1.4, 0.8)
		task.wait(0.35)
		animar(h, 0.6, { FillColor = Color3.fromRGB(44, 38, 40), FillTransparency = 0.35 })
		estatua(d.personaje, Color3.fromRGB(52, 46, 48), PIEDRA, 0.6)
		task.wait(0.95)
		sonido("soplo", d.centro, 0.7, 1.2)
		for i = 1, 14 do -- el viento se lleva la ceniza
			local tam = azar:NextNumber(0.2, 0.6)
			local desde = d.centro + Vector3.new(azar:NextNumber(-1.3, 1.3), azar:NextNumber(-2.4, 2), azar:NextNumber(-0.6, 0.6))
			local p = parte(BLOQUE, Vector3.one * tam, CFrame.new(desde), if i % 4 == 0 then d.c1 else Color3.fromRGB(58, 52, 54), if i % 4 == 0 then NEON else PIEDRA)
			desvanecer(p, azar:NextNumber(0.9, 1.6), { CFrame = CFrame.new(desde + Vector3.new(azar:NextNumber(5, 11), azar:NextNumber(3, 8), azar:NextNumber(-3, 3))) * CFrame.Angles(3, 2, 4) })
		end
		Dibujo.humareda(d.centro, Color3.fromRGB(62, 56, 58), 14, 7, 2, 1.5, 6)
		deshacer(d.personaje, 0.8)
	end },
	hielo = { pose = "MuerteHielo", f = function(d)
		silueta(d.personaje, Color3.fromRGB(150, 222, 255), 0.18, 0.45)
		estatua(d.personaje, Color3.fromRGB(170, 228, 255), HIELO, 0.18)
		local bloque = parte(BLOQUE, Vector3.new(3, 1, 2.4), d.base * CFrame.new(0, -2.4, 0), Color3.fromRGB(170, 232, 255), HIELO, 0.45)
		animar(bloque, 0.22, { Size = Vector3.new(5, 6.6, 3.8), CFrame = d.base * CFrame.new(0, 0.2, 0) }, Enum.EasingStyle.Back)
		Dibujo.particulas(d.pie, Color3.fromRGB(220, 242, 255), BLANCO, 16, 8, 2.4, 1.2, Dibujo.HUMO)
		sonido("hielo", d.centro, 1)
		task.wait(1.15)
		for i = 1, 4 do -- tiembla antes de romperse
			bloque.CFrame = d.base * CFrame.new(if i % 2 == 0 then 0.12 else -0.12, 0.2, 0)
			task.wait(0.05)
		end
		bloque:Destroy()
		deshacer(d.personaje, 0)
		pedazos(d.centro, d.pie.Y - 0.1, 20, 13, d.c1, BLANCO, HIELO, 1.5)
		Dibujo.astillas(d.centro, d.c1, BLANCO, 14, 9, 0.4)
		Dibujo.estrella(d.centro, 9, d.c1, 0.3, 8)
		sonido("chasquido", d.centro, 0.7, 1.6)
		sonido("hielo", d.centro, 1.5)
	end },
	rayo = { pose = "MuerteRayo", f = function(d)
		local h = silueta(d.personaje, BLANCO, 0.03, 0.1)
		Dibujo.rayo(d.pie + ARRIBA * 70, d.pie, d.c1, 0.9, 0.35)
		Dibujo.estrella(d.centro, 11, d.c1, 0.3, 8)
		Dibujo.destello(d.centro, d.c1, 45, 0.4)
		sonido("trueno", d.centro, 1.5, 0.8)
		sonido("zumbido", d.centro, 1, 1.5)
		for i = 1, 8 do
			if Dibujo.destellos() then
				h.FillColor = if i % 2 == 0 then d.c1 else Color3.fromRGB(24, 20, 40)
			end
			local a = azar:NextNumber(0, 6.28)
			local lejos = Vector3.new(math.cos(a) * 3, azar:NextNumber(-2.5, 2.5), math.sin(a) * 3)
			Dibujo.rayo(d.centro + lejos, d.centro - lejos * 0.7, d.c1, 0.16, 0.12, 0.9)
			task.wait(0.065)
		end
		animar(h, 0.5, { FillColor = Color3.fromRGB(40, 36, 44), FillTransparency = 0.35 })
		task.wait(0.35)
		Dibujo.polvo(d.centro, 10)
		sonido("choque", d.centro, 0.6, 0.7)
		for _ = 1, 4 do -- humea
			Dibujo.humareda(d.pie + ARRIBA, Color3.fromRGB(70, 66, 78), 3, 3, 1, 1.1, 7)
			task.wait(0.25)
		end
		deshacer(d.personaje, 0.6)
	end },
	sombra = { pose = "MuerteSombra", f = function(d)
		local disco = parte(CILINDRO, Vector3.new(0.12, 1, 1), CFrame.new(d.pie + ARRIBA * 0.1) * DE_PIE, NEGRO, LISO)
		animar(disco, 0.3, { Size = Vector3.new(0.12, 11, 11) }, Enum.EasingStyle.Back)
		silueta(d.personaje, Color3.fromRGB(26, 8, 44), 1.2, 0.1)
		sonido("succion", d.centro, 0.7, 1.4)
		sonido("latido", d.centro, 0.8, 1.3)
		for i = 0, 5 do -- brazos de sombra que lo jalan
			local a = i / 6 * math.pi * 2
			Dibujo.espiral(d.pie, 3.4, 6 + i % 3, 0.8, 1.1, NEGRO, Color3.fromRGB(60, 20, 90), 0.35, 1.1, a, 0)
			Dibujo.anillo(CFrame.new(d.pie + ARRIBA * 0.35), 6.4, 1, 0.5, if i % 2 == 0 then d.c1 else d.c2:Lerp(d.c1, 0.6), 0.7)
			Dibujo.humareda(d.pie, Color3.fromRGB(30, 14, 44), 3, 6, 1.6, 0.8, 4)
			task.wait(0.27)
		end
		deshacer(d.personaje, 0.1)
		animar(disco, 0.25, { Size = Vector3.new(0.12, 0.2, 0.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(disco, 0.3)
		task.wait(0.22)
		Dibujo.anillo(CFrame.new(d.pie + ARRIBA * 0.4), 0.5, 8, 1, d.c1, 0.4)
		Dibujo.astillas(d.pie, d.c1, d.c2, 10, 7, 0.4, true)
	end },
	luz = { pose = "MuerteLuz", f = function(d)
		silueta(d.personaje, d.c1:Lerp(BLANCO, 0.3), 0.7, 0.12)
		Dibujo.columna(d.pie, 2.6, 70, d.c1, d.c2, 1.8)
		sonido("angel", d.centro, 1.1)
		local cabeza = d.personaje:FindFirstChild("Head")
		local aureola = parte(BLOQUE, Vector3.one * 0.2, CFrame.new(d.centro + ARRIBA * 3.4), d.c1, NEON, 1)
		local anclas = {}
		for i = 0, 3 do
			anclas[i + 1] = Dibujo.ancla(CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -0.95) * CFrame.Angles(0, math.pi, 0), aureola)
		end
		for i = 1, 4 do
			Dibujo.viga(anclas[i], anclas[i % 4 + 1], 0.525, 0.525, 0.3, 0.3, d.c1, BLANCO)
		end
		Dibujo.durante(2.3, function()
			if cabeza and cabeza:IsA("BasePart") then
				aureola.CFrame = CFrame.new(cabeza.Position + ARRIBA * 1.25)
			end
		end)
		Debris:AddItem(aureola, 2.35)
		for _ = 1, 6 do
			local p0 = d.centro + Vector3.new(azar:NextNumber(-3, 3), azar:NextNumber(1, 5), azar:NextNumber(-3, 3))
			local pluma = parte(BLOQUE, Vector3.new(0.4, 0.06, 1.3), CFrame.new(p0) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 0), BLANCO, NEON, 0.1)
			desvanecer(pluma, 1.6, { CFrame = CFrame.new(p0 - ARRIBA * 3) * CFrame.Angles(2, 3, 1) })
			task.wait(0.22)
		end
		deshacer(d.personaje, 1)
		Dibujo.particulas(d.centro + ARRIBA * 5, d.c1, BLANCO, 30, 10, 1, 1.2, nil, -5)
	end },
	cosmos = { pose = "MuerteCosmos", f = function(d)
		local hoyo = d.centro + ARRIBA * 4.6
		local bola = parte(BOLA, Vector3.one * 0.5, CFrame.new(hoyo), NEGRO, LISO)
		animar(bola, 1.1, { Size = Vector3.one * 5.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		sonido("succion", d.centro, 0.6, 1.5)
		Dibujo.succion(hoyo, 13, d.c1, d.c2, 16, 1.1)
		for i, color in { d.c1, d.c2, Color3.fromRGB(255, 230, 90), BLANCO } do
			Dibujo.anillo(CFrame.new(hoyo) * CFrame.Angles(0.35 * i - 0.8, 0, 0.3), 8 - i, 3, 0.9, color, 0.7)
			task.wait(0.26)
		end
		task.wait(0.1)
		deshacer(d.personaje, 0)
		animar(bola, 0.16, { Size = Vector3.one * 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(bola, 0.18)
		task.wait(0.16)
		Dibujo.estrella(hoyo, 16, d.c1, 0.45, 8, 20)
		Dibujo.destello(hoyo, d.c1, 40, 0.4)
		Dibujo.particulas(hoyo, d.c2, d.c1, 30, 22, 1.1, 1)
		sonido("golpazo", hoyo, 1.3)
	end },
}
local CUAL: { [string]: string } = {
	Espada = "corte", Dragon = "corte", Lanza = "golpe", Martillo = "golpe", Runas = "piedra", Maldicion = "piedra", Fuego = "ceniza",
	Hielo = "hielo", Rayo = "rayo", Sombra = "sombra", Guadana = "sombra", Alba = "luz", Arco = "luz", Cosmos = "cosmos",
}
function Escenas.caida(personaje: Model, familia: string?, pos: Vector3)
	local r = personaje:FindFirstChild("HumanoidRootPart")
	local con = if familia and Habilidades.Familias[familia] then familia else "Espada"
	local f, m = Habilidades.Familias[con], MUERTES[CUAL[con]]
	local base = if r and r:IsA("BasePart") then r.CFrame else CFrame.new(pos)
	local h = personaje:FindFirstChildOfClass("Humanoid")
	local alPiso = if h and r and r:IsA("BasePart") and h.RigType == Enum.HumanoidRigType.R15 then h.HipHeight + r.Size.Y / 2 else 3
	Animaciones.morir(personaje, m.pose)
	m.f({
		personaje = personaje, centro = base.Position, pie = base.Position - ARRIBA * (alPiso - 0.2), base = base, familia = con,
		c1 = f.color, c2 = f.color2,
	})
end

-- Confeti y el icono del meme saltando donde cayó el rival.
function Escenas.victoria(pos: Vector3, icono: string)
	for _ = 1, 26 do
		local color = Color3.fromHSV(azar:NextNumber(), 0.8, 1)
		local dir = azar:NextUnitVector()
		local fin = pos + Vector3.new(dir.X * 9, azar:NextNumber(4, 11), dir.Z * 9)
		local p = parte(BLOQUE, Vector3.new(0.45, 0.08, 0.7), CFrame.new(pos), color, LISO)
		animar(p, 0.45, { CFrame = CFrame.new(fin) * CFrame.Angles(azar:NextNumber(0, 9), azar:NextNumber(0, 9), 0) })
		task.delay(0.45, desvanecer, p, 1.3, { CFrame = CFrame.new(fin - ARRIBA * 9) * CFrame.Angles(azar:NextNumber(0, 9), 8, 7) })
	end
	local eje = parte(BOLA, Vector3.one * 0.2, CFrame.new(pos + ARRIBA * 5.5), BLANCO, NEON, 1)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(0.5, 0.5)
	b.AlwaysOnTop = true
	b.Parent = eje
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = icono
	t.TextColor3 = BLANCO
	t.TextScaled = true
	t.Parent = b
	animar(b, 0.5, { Size = UDim2.fromScale(6, 6), StudsOffset = Vector3.new(0, 4, 0) }, Enum.EasingStyle.Elastic)
	for i = 1, 6 do
		task.delay(0.4 + i * 0.12, function()
			animar(t, 0.12, { Rotation = if i % 2 == 0 then 14 else -14 })
		end)
	end
	task.delay(1.7, function()
		animar(t, 0.4, { TextTransparency = 1 })
	end)
	Debris:AddItem(eje, 2.2)
end

-- ===== Altar: el poder se une a ti =====
function Escenas.vincular(personaje: Model?, familia: string, rareza: number, altar: Vector3, propio: boolean)
	local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
	local c1, c2 = f.color, if rareza >= 5 then r.color else f.color2
	local gema = altar + ARRIBA * 6
	local cuerpo = if personaje then personaje:FindFirstChild("HumanoidRootPart") else nil
	local function pecho(): Vector3
		return if cuerpo and cuerpo:IsA("BasePart") then cuerpo.Position + ARRIBA * 2 else gema
	end
	if personaje then
		Animaciones.tocar(personaje, "Ritual")
	end
	Cine.cargar(propio, c1, 1.25, true)
	Cine.oscurecer(gema, c1:Lerp(BLANCO, 0.45), 1.6)
	Dibujo.sello(altar, 10, c1, c2, 1.4, true)
	sonido("ascenso", gema, 0.9)
	sonido("magia", gema, 0.8)
	for i = 1, 6 do -- los cristales alimentan la gema
		local a = i / 6 * math.pi * 2
		local q = altar + Vector3.new(math.cos(a) * 8.4, 4.7, math.sin(a) * 8.4)
		task.delay(i * 0.09, function()
			Dibujo.trazo({ q, (q + gema) / 2 + ARRIBA * 2.5, gema }, 0.9, c2, c1, 0.18, 0.7)
		end)
	end
	local orbe = parte(BOLA, Vector3.one * 0.6, CFrame.new(gema), c1)
	animar(orbe, 0.8, { Size = Vector3.one * 3 }, Enum.EasingStyle.Back)
	Dibujo.succion(gema, 9, c1, c2, 12, 0.85)
	task.wait(0.88)
	local desde = gema
	Dibujo.durante(0.26, function(g) -- del altar al pecho, en arco
		local fin = pecho()
		orbe.CFrame = CFrame.new(desde:Lerp(fin, g) + ARRIBA * math.sin(g * math.pi) * 3)
		orbe.Size = Vector3.one * (3 - g * 2)
	end)
	Dibujo.trazo({ desde, desde:Lerp(pecho(), 0.5) + ARRIBA * 3.6, pecho() }, 2.2, c2, c1, 0.24, 0.35)
	task.wait(0.27)
	orbe:Destroy()
	local p = pecho()
	Dibujo.cupula(p, 5.5, c1, c2, 0.7)
	Dibujo.estrella(p, 15, c1, 0.5, 8, 22)
	Dibujo.columna(p, 2, 60, c1, c2, 0.9)
	Dibujo.onda(p, c1, 16, 0.6)
	Dibujo.astillas(p, c1, c2, 16, 13, 0.5, true)
	for i = 0, 1 do
		Dibujo.espiral(p - ARRIBA * 5, 3.6, 9, 1.4, 1.3, c1, c2, 0.3, 0.5, i * math.pi)
	end
	sonido("explosion", p, 1.2)
	sonido("golpazo", p, 1.2)
	Dibujo.sacudir(0.8, p)
	if propio then
		Cine.tarjeta("🔮 PODER UNIDO", Piezas.mayusculas(f.corto), r.icono .. " " .. r.nombre, c1, 2.2)
	end
end

-- ===== Arma escondida =====
-- Cada jalón saca chispas de la piedra.
function Escenas.toque(agarre: Vector3, color: Color3, avance: number)
	Dibujo.astillas(agarre - ARRIBA * 2.6, color, BLANCO, 3 + math.floor(avance * 5), 2.5 + avance * 3, 0.25, true)
	Dibujo.particulas(agarre - ARRIBA * 2.8, Color3.fromRGB(170, 160, 150), color, 4, 8, 0.6, 0.4, nil, 14)
	sonido(if azar:NextNumber() < 0.5 then "raspar" else "acero", agarre, 0.8 + avance * 0.8, 0.5)
	Dibujo.sacudir(0.12 + avance * 0.3)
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
	Dibujo.columna(cima, 1.6, 40, BLANCO, ROSA, 0.6)
	Dibujo.escombros(suelo, piedra.Color, 12, 7)
	Dibujo.rocasFlotan(suelo, piedra.Color, 12, 10, 9, H.Salta, piedra.CFrame.LookVector)
	Dibujo.anillo(CFrame.new(suelo + ARRIBA * 0.3), 3, 20, 2, ROSA, 0.7)
	Dibujo.grietas(suelo, 9, ROSA, 6)
	sonido("derrumbe", cima, 1.2, 1.2)
	sonido("golpazo", cima, 1.1)
	Dibujo.sacudir(1, cima)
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
		Dibujo.durante(dura, function(k)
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
	Dibujo.destello(ojo - frente * 3, ROSA, 20, 1.2) -- por detrás: que no tape el ojo
	sonido("angel", ojo, 0.75, 1.1)
	sonido("zumbido", ojo, 0.6, 1)
	Dibujo.sacudir(0.4, ojo)
	if propio then
		Cine.tarjeta("⚔️ LA ESPADA ESTÁ VIVA", Piezas.mayusculas(f.corto), "Véncela y será tuya", ROSA, H.Salta - H.Ojo + 0.3)
	end
	for i = 1, 3 do
		Dibujo.succion(ojo, 6, ROSA, MIEL, 5, 0.4)
		task.wait((H.Salta - H.Ojo) / 3)
	end
	-- se va
	task.wait(0.28)
	Dibujo.columna(cima, 2.4, 90, BLANCO, MIEL, 0.8)
	Dibujo.anillo(CFrame.new(cima + ARRIBA * 2), 2, 16, 1.8, MIEL, 0.5)
	sonido("viento", cima, 1.5, 1.4)
	sonido("explosion", cima, 1.3, 0.8)
	Dibujo.sacudir(1.2, cima)
end

-- La escena de sacarla. Los tiempos son los de las cámaras (Cine.Tiempos).
function Escenas.sacar(personaje: Model?, familia: string, rareza: number, piedra: BasePart, propio: boolean)
	local T = Cine.Tiempos
	local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
	local c1, c2 = f.color, f.color2
	local cima = piedra.Position + ARRIBA * piedra.Size.Y / 2
	local suelo = Vector3.new(piedra.Position.X, 0.6, piedra.Position.Z)
	local punta = cima + ARRIBA * 12.6 -- la hoja en alto
	local inicio = os.clock()
	local function hasta(t: number)
		local falta = t - (os.clock() - inicio)
		if falta > 0 then
			task.wait(falta)
		end
	end
	if personaje then
		Animaciones.tocar(personaje, "Sacar")
	end
	-- sale: pantallazo, piedras y una ola de luz
	Dibujo.columna(cima, 2.4, 60, BLANCO, c1, 0.9)
	Dibujo.escombros(suelo, piedra.Color, 14, 8)
	-- detrás de quien la saca (la primera toma es de frente) y caen antes de la toma por la espalda: así no tapan la cámara
	Dibujo.rocasFlotan(suelo, piedra.Color, 14, 12, 12, T.Espalda - 0.35, piedra.CFrame.LookVector)
	Dibujo.cupula(cima, 4, c1, c2, 0.6)
	for i = 0, 2 do
		task.delay(i * 0.12, function()
			Dibujo.anillo(CFrame.new(suelo + ARRIBA * (0.3 + i)), 3, 22 + i * 4, 2.2 - i * 0.5, if i % 2 == 0 then c1 else c2, 0.8)
		end)
	end
	sonido("derrumbe", cima, 1.1, 1.3)
	sonido("golpazo", cima, 1)
	sonido("angel", cima, 0.9, 1.1)
	Dibujo.sacudir(1.1, cima)
	for i = 1, 4 do
		Dibujo.espiral(cima, 4.4, 13, 1.5, 0.9, if i % 2 == 0 then c1 else c2, if i % 2 == 0 then c2 else c1, 0.5, 0.5, i * math.pi / 2)
		task.wait(0.3)
	end
	-- el cielo se oscurece
	hasta(T.Espalda)
	Cine.oscurecer(cima, c1:Lerp(Color3.fromRGB(110, 110, 160), 0.7), T.Cerca - T.Espalda)
	sonido("viento", cima, 0.8, 1.4)
	sonido("retumbo", cima, 0.7)
	Dibujo.destello(cima + ARRIBA * 9, c1, 34, T.Rayo - T.Espalda + 0.3) -- la hoja alumbra a quien la sostiene
	Dibujo.destello(cima + piedra.CFrame.LookVector * 7 + ARRIBA * 4, c1:Lerp(BLANCO, 0.5), 22, T.Rayo - T.Espalda + 0.3) -- y otra luz para su espalda, que es lo que se ve
	for _ = 1, 6 do -- relámpagos que se van juntando arriba
		local a = azar:NextNumber(0, 6.28)
		Dibujo.rayo(punta + Vector3.new(math.cos(a) * 26, 42, math.sin(a) * 26), punta + Vector3.new(math.cos(a) * 6, 26, math.sin(a) * 6), c1, 0.35, 0.2, 5)
		Dibujo.succion(punta, 14, c1, c2, 5, 0.3)
		task.wait(0.22)
	end
	-- cae el rayo
	hasta(T.Rayo)
	for i = 1, 3 do
		Dibujo.rayo(punta + Vector3.new(azar:NextNumber(-8, 8), 80, azar:NextNumber(-8, 8)), punta, if i == 2 then c2 else c1, 1.5 - i * 0.3, 0.7, 4)
	end
	Cine.impacto(cima, c1)
	Dibujo.columna(cima, 3.4, 120, c1, c2, 1)
	Dibujo.estrella(punta, 30, c1, 0.6, 8, 10)
	Dibujo.cupula(punta, 4, c1, c2, 0.7)
	Dibujo.grietas(suelo, 18, c1, 10)
	Dibujo.onda(suelo + ARRIBA * 2.6, c1, 26, 0.8)
	Dibujo.destello(punta, c1, 60, 1.4)
	sonido("trueno", cima, 1, 1.4)
	sonido("explosion", cima, 0.7, 1.3)
	Dibujo.sacudir(1.6, cima)
	-- la hoja se queda cargada: arcos y aros de colores
	local n = 0
	while os.clock() - inicio < T.Cerca - 0.1 do
		n += 1
		local a = azar:NextNumber(0, 6.28)
		Dibujo.rayo(punta - ARRIBA * azar:NextNumber(0, 5), suelo + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8), if n % 3 == 0 then c2 else c1, 0.2, 0.18, 2)
		if n % 3 == 0 then
			Dibujo.anillo(CFrame.new(cima + ARRIBA * (n % 9)), 2, 9, 1, if n % 2 == 0 then c1 else c2, 0.5)
			sonido("zumbido", cima, 1.1, 0.7)
		end
		task.wait(0.11)
	end
	-- de cerca, con su nombre
	hasta(T.Cerca)
	if propio then
		Cine.fogonazo(c1, 0.35)
		Cine.tarjeta(if Config.Escondidas[familia].guarda then "⚔️ LA VENCISTE: AHORA ES TUYA" else "🗝️ ARMA ESCONDIDA", Piezas.mayusculas(f.nombre), `{r.icono} {r.nombre} · {f.habilidades[4].nombre}`, c1, T.Fin - T.Cerca - 0.6)
		sonido("victoria", nil, 0.85)
	end
	while os.clock() - inicio < T.Fin - 0.6 do -- chispas y plumas de luz cayendo
		local p0 = cima + Vector3.new(azar:NextNumber(-5, 5), azar:NextNumber(5, 9), azar:NextNumber(-5, 5))
		desvanecer(parte(BLOQUE, Vector3.new(0.3, 0.05, 0.9), CFrame.new(p0) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 0), if azar:NextNumber() < 0.5 then c1 else c2, NEON, 0.1), 1.5, { CFrame = CFrame.new(p0 - ARRIBA * 5) * CFrame.Angles(2, 3, 1) })
		Dibujo.particulas(p0, c1, BLANCO, 3, 3, 0.4, 0.8)
		task.wait(0.14)
	end
end

-- Nombre del meme para el letrero de victoria.
function Escenas.meme(id: unknown): (string, string)
	local m = Config.meme(id)
	if m then
		return string.match(m.nombre, "^(%S+)") or "🏆", m.nombre
	end
	return "🏆", ""
end

return Escenas
