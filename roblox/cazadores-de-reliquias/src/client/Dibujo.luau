--!strict
-- Caja de herramientas para dibujar: sonidos, piezas de luz, cintas curvas, estrellas, humo y temblor de cámara.
-- Aquí no hay reglas del juego: sólo formas que usan los demás módulos de efectos.
-- Sonidos: subidos por las cuentas oficiales de Roblox, APM y Pro Sound Effects, públicos para cualquier juego.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Imagenes = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Imagenes"))

local Dibujo = {}
local azar = Random.new()
Dibujo.azar = azar
local carpeta = Instance.new("Folder")
carpeta.Name = "Efectos"
carpeta.Parent = workspace
Dibujo.carpeta = carpeta

local BLANCO = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local LISA = Enum.SurfaceType.Smooth -- las piezas creadas desde código traen bolitas de bloque de juguete arriba
local ARRIBA = Vector3.new(0, 1, 0)
local BLOQUE, BOLA, CILINDRO = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local HUMO, LLAMA, CHISPA = "Humo", "LlamaTinte", "Chispa"
local OSCURO = Color3.fromRGB(38, 30, 46)
Dibujo.HUMO, Dibujo.LLAMA, Dibujo.CHISPA, Dibujo.OSCURO = HUMO, LLAMA, CHISPA, OSCURO

-- «Destellos fuertes» apagado en Ajustes = sin luces rápidas ni pantallazos.
function Dibujo.destellos(): boolean
	return Players.LocalPlayer:GetAttribute("AjusteDestellos") ~= false
end

-- ===== Sonido =====
local SONIDOS: { [string]: { id: number, vol: number, dura: number? } } = {
	tajo = { id = 12222216, vol = 0.5 }, golpe = { id = 12222046, vol = 0.5 }, muerte = { id = 12222152, vol = 0.6 },
	boton = { id = 12221967, vol = 0.5 }, victoria = { id = 12222253, vol = 0.7 }, chasquido = { id = 12222140, vol = 0.5 },
	choque = { id = 12221984, vol = 0.6 }, resorte = { id = 12222124, vol = 0.4 }, recoger = { id = 17208319162, vol = 0.6 },
	soplo = { id = 12222200, vol = 0.5 }, rugido = { id = 9120031442, vol = 0.8 }, explosion = { id = 3149249837, vol = 0.6 },
	-- Pro Sound Effects
	acero = { id = 9119742967, vol = 0.5 }, filo = { id = 9119749044, vol = 0.5 }, raspar = { id = 9113454019, vol = 0.35, dura = 5 },
	retumbo = { id = 9125404320, vol = 0.7, dura = 4 }, golpazo = { id = 9120113574, vol = 0.6, dura = 4 },
	hielo = { id = 9114858583, vol = 0.5, dura = 5 }, zumbido = { id = 9114277402, vol = 0.45 }, trueno = { id = 9119841686, vol = 0.7, dura = 11 },
	magia = { id = 9116409574, vol = 0.5, dura = 4 }, viento = { id = 9116432106, vol = 0.4, dura = 9 }, succion = { id = 9119377943, vol = 0.6 },
	rocas = { id = 9113216700, vol = 0.5, dura = 4 }, derrumbe = { id = 9114221327, vol = 0.5 }, propulsor = { id = 9120009360, vol = 0.5 },
	leon = { id = 9116302323, vol = 0.6 }, chillido = { id = 9125474229, vol = 0.45 }, ascenso = { id = 9117297453, vol = 0.45, dura = 4 },
	angel = { id = 9113122722, vol = 0.45, dura = 9 }, huesos = { id = 9113542363, vol = 0.5 }, cadenas = { id = 9113763590, vol = 0.5 },
	latido = { id = 9119882039, vol = 0.6 },
}
local function sonar(id: number, volumen: number, tono: number, dura: number, donde: Vector3?): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = volumen
	s.PlaybackSpeed = tono
	if donde then
		local a = Instance.new("Attachment")
		a.Position = donde
		a.Parent = workspace.Terrain
		s.RollOffMaxDistance = 170
		s.RollOffMinDistance = 14
		s.Parent = a
		task.delay(dura, a.Destroy, a)
	else
		s.Parent = SoundService
		task.delay(dura, s.Destroy, s) -- no con Debris: ése sólo cuida 1000 cosas y en un pleito grande borraría primero los sonidos
	end
	s:Play()
	return s
end
Dibujo.sonar = sonar
-- Roblox baja cada sonido la primera vez que se usa, y entonces llega tarde. Se piden todos al entrar, sin detener nada,
-- y se quedan guardados sin sonar: si nadie usa un sonido, Roblox lo olvida y la siguiente vez llegaría tarde otra vez.
function Dibujo.precargar(otros: { number })
	local listos = Instance.new("Folder")
	listos.Name = "SonidosListos"
	listos.Parent = SoundService
	local function pedir(ids: { number })
		local lista: { Instance } = {}
		for _, id in ids do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. id
			s.Parent = listos
			table.insert(lista, s)
		end
		pcall(function()
			ContentProvider:PreloadAsync(lista)
		end)
	end
	local pelea = {}
	for _, info in SONIDOS do
		table.insert(pelea, info.id)
	end
	task.spawn(function()
		pedir(pelea)
		pedir(otros)
	end)
end
function Dibujo.sonido(nombre: string, donde: Vector3?, tono: number?, volumen: number?)
	local info = SONIDOS[nombre]
	if info then
		local t = (tono or 1) * azar:NextNumber(0.94, 1.06)
		sonar(info.id, info.vol * (volumen or 1), t, (info.dura or 3) / math.min(t, 1) + 1, donde)
	end
end

-- ===== Cuánto detalle cabe =====
-- Cada pieza nueva cuesta. Si se piden demasiadas a la vez (un jefe que abre diez grietas), lo que sobra se dibuja
-- con menos adornos en vez de trabar el juego, sobre todo en un celular.
local DESCANSO = 1400 -- piezas por segundo que se perdonan
local gasto, gastoEn = 0, 0
local function gastar(n: number)
	local ahora = os.clock()
	gasto = math.max(0, gasto - (ahora - gastoEn) * DESCANSO) + n
	gastoEn = ahora
end
Dibujo.gastar = gastar
-- De `n` adornos, cuántos caben ahora mismo (al menos 1).
local function cupo(n: number): number
	gastar(0)
	return math.max(1, math.floor(n * math.clamp(1.3 - gasto / 420, 0.12, 1) + 0.5))
end
Dibujo.cupo = cupo

-- ===== Piezas básicas =====
local function parte(forma: Enum.PartType, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, transp: number?): Part
	gastar(1)
	local p = Instance.new("Part")
	p.Shape = forma
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = material or NEON
	p.Transparency = transp or 0
	p.TopSurface, p.BottomSurface = LISA, LISA
	p.Parent = carpeta
	return p
end
Dibujo.parte = parte

local function animar(p: Instance, t: number, meta: { [string]: any }, estilo: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(p, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), meta):Play()
end
Dibujo.animar = animar

local function desvanecer(p: BasePart, t: number, meta: { [string]: any }?)
	local m = meta or {}
	m.Transparency = 1
	animar(p, t, m)
	Debris:AddItem(p, t + 0.05)
end
Dibujo.desvanecer = desvanecer
-- Se queda `espera` segundos y luego se desvanece.
local function luego(espera: number, p: BasePart, t: number, meta: { [string]: any }?)
	task.delay(espera, function()
		desvanecer(p, t, meta)
	end)
end
Dibujo.luego = luego

-- `que`: HUMO, LLAMA o CHISPA. Las de pixel art van derechas y sin desvanecerse: se deshacen en su propio dibujo.
local function particulas(pos: Vector3, color: Color3, color2: Color3, cuantas: number, rapidez: number, tam: number, vida: number, que: string?, gravedad: number?)
	local p = parte(BOLA, Vector3.one, CFrame.new(pos), color, NEON, 1)
	local e = Instance.new("ParticleEmitter")
	local propia = Imagenes.poner(e, que or CHISPA)
	e.Color = ColorSequence.new(color2, color)
	if propia then
		local desde, hasta = 1.2, 0
		if que == HUMO then
			desde, hasta = 1.7, 2.6
		elseif que == LLAMA then
			desde, hasta = 2.2, 0.8
		end
		e.Size = NumberSequence.new(tam * desde, tam * hasta)
		e.LightEmission = if que == HUMO then 0 else 0.6
	else
		e.LightEmission = if que then 0.35 else 0.9
		e.Size = NumberSequence.new(tam, if que then tam * 2 else 0)
		e.Transparency = NumberSequence.new(0.1, 1)
		e.Rotation = NumberRange.new(0, 360)
	end
	e.Lifetime = NumberRange.new(vida * 0.6, vida)
	e.Speed = NumberRange.new(rapidez * 0.4, rapidez)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Acceleration = Vector3.new(0, -(gravedad or 0), 0)
	e.Enabled = false
	e.Parent = p
	-- Un emisor recién puesto en el mundo necesita un par de cuadros: si se le pide la ráfaga antes, a veces no sale nada.
	task.delay(0.05, e.Emit, e, cuantas)
	Debris:AddItem(p, vida + 0.3)
end
Dibujo.particulas = particulas

-- Deja ardiendo una pieza que se mueve o dura poco.
function Dibujo.fuego(p: Instance, color: Color3, color2: Color3, tamano: number)
	if not Imagenes.de(LLAMA) then
		local f = Instance.new("Fire")
		f.Size, f.Heat, f.Color, f.SecondaryColor = tamano, tamano * 2, color, color2
		f.Parent = p
		return
	end
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, LLAMA)
	e.Color = ColorSequence.new(color2, color)
	e.Size = NumberSequence.new(tamano * 1.2, tamano * 0.3)
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Speed = NumberRange.new(tamano * 0.5, tamano)
	e.SpreadAngle = Vector2.new(50, 50)
	e.Acceleration = Vector3.new(0, tamano * 2, 0)
	e.LightEmission = 0.6
	e.LightInfluence = 0
	e.Rate = 22
	e.Parent = p
end

-- Humo oscuro que no brilla (la ola negra del templo, la ceniza…).
function Dibujo.humareda(pos: Vector3, color: Color3, cuantas: number, rapidez: number, tam: number, vida: number, sube: number?)
	particulas(pos, color, color, cuantas, rapidez, tam, vida, HUMO, -(sube or 0))
end
-- Nubecitas de polvo en los pies.
function Dibujo.polvo(pos: Vector3, cuantas: number?)
	particulas(Vector3.new(pos.X, math.max(0.6, pos.Y - 2.6), pos.Z), Color3.fromRGB(150, 142, 132), Color3.fromRGB(196, 188, 176), cuantas or 6, 13, 1.7, 0.55, HUMO, -2)
end

local function destello(pos: Vector3, color: Color3, rango: number, t: number, fuerza: number?)
	local p = parte(BOLA, Vector3.one, CFrame.new(pos), color, NEON, 1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango
	l.Brightness = (if Dibujo.destellos() then 5 else 1.7) * (fuerza or 1)
	l.Parent = p
	animar(l, t, { Brightness = 0 })
	Debris:AddItem(p, t + 0.1)
end
Dibujo.destello = destello

-- ===== Cintas: líneas curvas de luz (Beam) =====
-- El eje X de cada ancla mira hacia donde avanza la cinta: así las curvas salen lisas con muy pocas piezas.
local function ancla(cf: CFrame, padre: Instance?): Attachment
	gastar(1)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = padre or workspace.Terrain
	return a
end
Dibujo.ancla = ancla
-- luz: 1 = se suma a lo de atrás (sobre la arena clara termina en blanco), 0 = color sólido (para cintas negras).
local function viga(a: Attachment, b: Attachment, curva0: number, curva1: number, ancho0: number, ancho1: number, c0: Color3, c1: Color3, luz: number?): Beam
	gastar(1)
	local v = Instance.new("Beam")
	v.Attachment0, v.Attachment1 = a, b
	v.CurveSize0, v.CurveSize1 = curva0, curva1
	v.Width0, v.Width1 = ancho0, ancho1
	v.Color = ColorSequence.new(c0, c1)
	v.Transparency = NumberSequence.new(0)
	v.FaceCamera = true
	v.LightEmission = luz or 0.55
	v.LightInfluence = 0
	v.Brightness = 1.6 - 0.6 * math.min(c0.R, c0.G, c0.B) -- los colores claros brillan menos: si no, terminan en blanco
	v.Segments = if curva0 == 0 and curva1 == 0 then 1 else 10
	v.Parent = a
	return v
end
Dibujo.viga = viga
-- Ancla en `p` con el eje X hacia `dir`.
local function hacia(p: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.pi / 2, 0)
end

-- Arco de luz que se adelgaza en las puntas. `base` es el centro; gira alrededor de su eje Y. Ángulos en grados.
local function arco(base: CFrame, radio: number, desde: number, hasta: number, grosor: number, c0: Color3, c1: Color3, t: number, luz: number?, entra: number?)
	local total = math.rad(hasta - desde)
	local n = math.max(2, math.ceil(math.abs(total) / math.rad(70)))
	local paso = total / n
	local mango = 4 / 3 * math.tan(math.abs(paso) / 4) * radio
	local media = if paso > 0 then math.pi else 0
	local anclas: { Attachment } = {}
	for i = 0, n do
		anclas[i + 1] = ancla(base * CFrame.Angles(0, math.rad(desde) + paso * i, 0) * CFrame.new(0, 0, -radio) * CFrame.Angles(0, media, 0))
		Debris:AddItem(anclas[i + 1], t + (entra or 0.07) + 0.1)
	end
	for i = 1, n do
		local f0, f1 = (i - 1) / n, i / n
		local w0, w1 = math.sin(f0 * math.pi) * grosor, math.sin(f1 * math.pi) * grosor
		task.delay(f0 * (entra or 0.07), function()
			local v = viga(anclas[i], anclas[i + 1], mango, mango, w0, w1, c0:Lerp(c1, f0), c0:Lerp(c1, f1), luz)
			animar(v, t, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
end
Dibujo.arco = arco

-- Aro completo que crece de r0 a r1 y se adelgaza. `base` es el centro: el aro queda en su plano XZ.
local function anillo(base: CFrame, r0: number, r1: number, ancho: number, color: Color3, t: number, luz: number?, padre: Instance?): { Beam }
	local k = 0.5523
	local anclas, vigas = {}, {}
	local function nodo(i: number, r: number): CFrame
		return base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -r) * CFrame.Angles(0, math.pi, 0)
	end
	for i = 0, 3 do
		anclas[i + 1] = ancla(nodo(i, r0), padre)
		animar(anclas[i + 1], t, { CFrame = nodo(i, r1) })
		Debris:AddItem(anclas[i + 1], t + 0.05)
	end
	for i = 1, 4 do
		local v = viga(anclas[i], anclas[i % 4 + 1], r0 * k, r0 * k, ancho, ancho, color, color, luz)
		animar(v, t, { CurveSize0 = r1 * k, CurveSize1 = r1 * k })
		animar(v, t, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		vigas[i] = v
	end
	return vigas
end
Dibujo.anillo = anillo

-- Cinta suave que pasa por varios puntos. perfil(f) = ancho (0 a 1) en cada parte del recorrido.
local function punta(f: number): number
	return math.sin(f * math.pi)
end
local function trazo(puntos: { Vector3 }, ancho: number, c0: Color3, c1: Color3, entra: number, t: number, luz: number?, perfil: ((number) -> number)?, padre: Instance?)
	local n = #puntos
	local ancho01 = perfil or punta
	local anclas: { Attachment }, mangos: { number } = {}, {}
	for i, p in puntos do
		local m = (puntos[math.min(n, i + 1)] - puntos[math.max(1, i - 1)]) / (if i == 1 or i == n then 1 else 2)
		if m.Magnitude < 0.01 then
			m = Vector3.new(0.01, 0, 0)
		end
		anclas[i], mangos[i] = ancla(hacia(p, m), padre), m.Magnitude / 3
		Debris:AddItem(anclas[i], entra + t + 0.1)
	end
	for i = 1, n - 1 do
		local f0, f1 = (i - 1) / (n - 1), i / (n - 1)
		task.delay(f0 * entra, function()
			local v = viga(anclas[i], anclas[i + 1], mangos[i], mangos[i + 1], ancho01(f0) * ancho, ancho01(f1) * ancho, c0:Lerp(c1, f0), c0:Lerp(c1, f1), luz)
			animar(v, t, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
end
Dibujo.trazo = trazo

-- Cintas que suben enroscándose alrededor de un punto.
function Dibujo.espiral(centro: Vector3, radio: number, alto: number, vueltas: number, ancho: number, c0: Color3, c1: Color3, entra: number, t: number, giro: number?, luz: number?)
	local n = math.max(4, math.ceil(vueltas * 6))
	local puntos = {}
	for i = 0, n do
		local f = i / n
		local a = (giro or 0) + f * vueltas * math.pi * 2
		local r = radio * (1 - f * 0.35)
		table.insert(puntos, centro + Vector3.new(math.cos(a) * r, alto * f, math.sin(a) * r))
	end
	trazo(puntos, ancho, c0, c1, entra, t, luz)
end

-- Estrella de luz de frente a la cámara: el «golpe» de los animes.
local function estrella(pos: Vector3, tam: number, color: Color3, t: number, puntas: number?, giro: number?)
	local cam = workspace.CurrentCamera
	local base = if cam and (cam.CFrame.Position - pos).Magnitude > 0.1 then CFrame.lookAt(pos, cam.CFrame.Position) else CFrame.new(pos)
	local n = puntas or 4
	local centro = ancla(CFrame.new(pos))
	Debris:AddItem(centro, t + 0.05)
	for i = 1, n do
		local dir = (base * CFrame.Angles(0, 0, math.rad(giro or 0) + (i - 1) / n * math.pi * 2)).UpVector
		local largo = tam * (if n > 4 and i % 2 == 0 then 0.55 else 1)
		local fin = ancla(CFrame.new(pos + dir * largo * 0.3))
		animar(fin, t, { Position = pos + dir * largo })
		local v = viga(centro, fin, 0, 0, math.min(tam * 0.17, 2.4), 0, BLANCO, color)
		animar(v, t, { Width0 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(fin, t + 0.05)
	end
end
Dibujo.estrella = estrella

-- ===== Formas que ya usan casi todos los ataques =====
local function onda(pos: Vector3, color: Color3, radio: number, t: number, transp: number?)
	local suelo = Vector3.new(pos.X, math.max(pos.Y - 2.6, 0.25), pos.Z)
	desvanecer(parte(CILINDRO, Vector3.new(0.3, 2, 2), CFrame.new(suelo) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, math.max(transp or 0.35, 0.55)), t, { Size = Vector3.new(0.1, radio * 2, radio * 2) })
	anillo(CFrame.new(suelo + ARRIBA * 0.4), 1.5, radio, math.max(1, radio * 0.11), color, t)
end
Dibujo.onda = onda

local function aro(pos: Vector3, color: Color3, radio: number, t: number, alto: number)
	anillo(CFrame.new(pos), 2, radio, alto + 0.6, color, t)
end
Dibujo.aro = aro

-- Media luna de un tajo: cuerpo de color, filo blanco y un borde fino que se adelanta.
local function mediaLuna(base: CFrame, radio: number, desde: number, hasta: number, color: Color3, color2: Color3, grosor: number, t: number)
	arco(base, radio - grosor * 0.25, desde, hasta, grosor, color, color2, t)
	arco(base, radio, desde, hasta, grosor * 0.32, BLANCO, BLANCO:Lerp(color, 0.25), t * 1.15)
	arco(base, radio + grosor * 0.42, desde + (hasta - desde) * 0.12, hasta - (hasta - desde) * 0.06, grosor * 0.16, color2, color, t * 1.3)
end
Dibujo.mediaLuna = mediaLuna

-- Relámpago: línea quebrada con núcleo blanco.
local function rayo(desde: Vector3, hasta: Vector3, color: Color3, grosor: number, t: number, tiembla: number?)
	local tramos = math.clamp(math.floor((hasta - desde).Magnitude / 5), 3, 12)
	local q = tiembla or 2.4
	local antes = ancla(CFrame.new(desde))
	Debris:AddItem(antes, t + 0.05)
	for i = 1, tramos do
		local sig = desde:Lerp(hasta, i / tramos)
		if i < tramos then
			sig += Vector3.new(azar:NextNumber(-q, q), azar:NextNumber(-q, q) * 0.4, azar:NextNumber(-q, q))
		end
		local a = ancla(CFrame.new(sig))
		Debris:AddItem(a, t + 0.05)
		local fuera = viga(antes, a, 0, 0, grosor * 3.2, grosor * 3.2, color, color)
		local dentro = viga(antes, a, 0, 0, grosor * 1.1, grosor * 1.1, BLANCO, BLANCO)
		animar(fuera, t, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		animar(dentro, t * 0.8, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		if i % 3 == 1 and i < tramos then -- ramita
			local fin = ancla(CFrame.new(sig + Vector3.new(azar:NextNumber(-5, 5), azar:NextNumber(-5, 1), azar:NextNumber(-5, 5)) * math.min(1, q / 2)))
			Debris:AddItem(fin, t + 0.05)
			animar(viga(a, fin, 0, 0, grosor * 1.4, 0, color, color), t * 0.7, { Width0 = 0 })
		end
		antes = a
	end
end
Dibujo.rayo = rayo

local function escombros(pos: Vector3, color: Color3, cuantos: number, radio: number)
	for _ = 1, cupo(cuantos) do
		local a = azar:NextNumber() * math.pi * 2
		local d = azar:NextNumber(radio * 0.4, radio)
		local s = azar:NextNumber(0.8, 2.4)
		local suelo = Vector3.new(pos.X, 0, pos.Z) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local giro = CFrame.Angles(azar:NextNumber(0, 3), azar:NextNumber(0, 3), azar:NextNumber(0, 3))
		local p = parte(BLOQUE, Vector3.new(s, s, s), CFrame.new(suelo - ARRIBA * s) * giro, color, Enum.Material.Slate)
		animar(p, 0.16, { CFrame = CFrame.new(suelo + ARRIBA * azar:NextNumber(0.4, 3)) * giro }, Enum.EasingStyle.Back)
		task.delay(0.75, function()
			animar(p, 0.4, { CFrame = CFrame.new(suelo - ARRIBA * 3) * giro })
			Debris:AddItem(p, 0.45)
		end)
	end
end
Dibujo.escombros = escombros

-- Piedras que se despegan del suelo, flotan un rato y caen. Con `lado` sólo salen hacia allá (para no tapar una cámara).
function Dibujo.rocasFlotan(pos: Vector3, color: Color3, cuantas: number, radio: number, alto: number, t: number, lado: Vector3?)
	for _ = 1, cupo(cuantas) do
		local a = if lado then math.atan2(lado.Z, lado.X) + azar:NextNumber(-1.8, 1.8) else azar:NextNumber() * math.pi * 2
		local d = azar:NextNumber(radio * 0.35, radio)
		local s = azar:NextNumber(0.6, 2)
		local suelo = Vector3.new(pos.X + math.cos(a) * d, 0, pos.Z + math.sin(a) * d)
		local p = parte(BLOQUE, Vector3.new(s, s * 1.3, s), CFrame.new(suelo), color, Enum.Material.Slate)
		animar(p, t, { CFrame = CFrame.new(suelo + ARRIBA * azar:NextNumber(alto * 0.4, alto)) * CFrame.Angles(azar:NextNumber(-2, 2), azar:NextNumber(-2, 2), 1) }, Enum.EasingStyle.Sine)
		luego(t, p, 0.35, { CFrame = CFrame.new(suelo - ARRIBA) })
	end
end

local function picos(desde: Vector3, dir: Vector3, largo: number, color: Color3, color2: Color3)
	local lado = Vector3.new(-dir.Z, 0, dir.X)
	for i = 1, 11 do
		task.delay(i * 0.022, function()
			local s = azar:NextNumber(5, 10)
			local base = Vector3.new(desde.X, 0, desde.Z) + dir * (largo * i / 11) + lado * azar:NextNumber(-3, 3)
			local giro = CFrame.Angles(azar:NextNumber(-0.35, 0.35), azar:NextNumber(0, 3), azar:NextNumber(-0.35, 0.35))
			local p = parte(BLOQUE, Vector3.new(1.8, s, 1.8), CFrame.new(base - ARRIBA * s) * giro, color:Lerp(color2, azar:NextNumber()), Enum.Material.Glass, 0.15)
			animar(p, 0.1, { CFrame = CFrame.new(base + ARRIBA * s * 0.35) * giro }, Enum.EasingStyle.Back)
			luego(0.9, p, 0.35)
		end)
	end
end
Dibujo.picos = picos

-- Algo que cae del cielo y revienta.
function Dibujo.caida(punto: Vector3, color: Color3, tam: number, t: number, forma: Enum.PartType, material: Enum.Material, conFuego: boolean)
	local p = parte(forma, Vector3.new(tam, tam, tam), CFrame.new(punto + Vector3.new(14, 70, 10)), color, material)
	if conFuego then
		Dibujo.fuego(p, Color3.fromRGB(236, 90, 30), Color3.fromRGB(255, 206, 90), tam * 1.6)
	end
	animar(p, t, { CFrame = CFrame.new(punto + ARRIBA * tam * 0.2) * CFrame.Angles(3, 2, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, t + 0.02)
end

-- Estela de una embestida: tres cintas que se cierran detrás del que avanza.
local function estela(desde: Vector3, dir: Vector3, largo: number, color: Color3, color2: Color3, ancho: number)
	local lado = Vector3.new(-dir.Z, 0, dir.X)
	local fin = desde + dir * largo
	local function cola(f: number): number
		return math.min(1, f * 1.4) * (1 - math.max(0, f - 0.85) / 0.15)
	end
	trazo({ desde, desde + dir * largo * 0.35, desde + dir * largo * 0.7, fin }, ancho, color, color2, 0.06, 0.32, nil, cola)
	trazo({ desde, desde + dir * largo * 0.5, fin }, ancho * 0.4, BLANCO, BLANCO, 0.06, 0.24, nil, cola)
	for _, k in { -1, 1 } do
		trazo({ desde + lado * k * 0.6, desde + dir * largo * 0.35 + lado * k * (ancho * 0.8 + 1) + ARRIBA * 0.8, desde + dir * largo * 0.7 + lado * k * (ancho * 0.5 + 0.6) - ARRIBA * 0.4, fin }, ancho * 0.3, color2, color, 0.08, 0.4)
	end
	for i = 1, 3 do
		particulas(desde + dir * (largo * i / 3), color, color2, 7, 10, 0.8, 0.5)
	end
	Dibujo.polvo(desde, 8)
end
Dibujo.estela = estela

-- Astillas de luz que salen disparadas desde un punto.
-- Las que vendrían contra la cámara salen al otro lado: de cerca taparían la pantalla entera.
local function astillas(pos: Vector3, color: Color3, color2: Color3, cuantas: number, radio: number, t: number, haciaArriba: boolean?)
	local cam = workspace.CurrentCamera
	local hacia = if cam then cam.CFrame.Position - pos else Vector3.zero
	local cerca = hacia.Magnitude > 0.1 and hacia.Magnitude < radio * 1.35 + 6
	for i = 1, cupo(cuantas) do
		local dir = azar:NextUnitVector()
		if cerca and dir:Dot(hacia.Unit) > 0.25 then
			dir -= hacia.Unit * (2 * dir:Dot(hacia.Unit))
		end
		if haciaArriba then
			dir = Vector3.new(dir.X, math.abs(dir.Y) + 0.25, dir.Z).Unit
		end
		local a, b = ancla(CFrame.new(pos + dir * radio * 0.1)), ancla(CFrame.new(pos + dir * radio * 0.45))
		animar(a, t, { Position = pos + dir * radio * azar:NextNumber(0.8, 1) })
		animar(b, t, { Position = pos + dir * radio * azar:NextNumber(1.05, 1.35) })
		local c = if i % 3 == 0 then color2 else color
		animar(viga(a, b, 0, 0, 0, math.clamp(radio * 0.07, 0.35, 1.1), c, BLANCO), t, { Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(a, t + 0.05)
		Debris:AddItem(b, t + 0.05)
	end
end
Dibujo.astillas = astillas

-- Líneas que se juntan en un punto mientras algo se carga.
function Dibujo.succion(pos: Vector3, radio: number, color: Color3, color2: Color3, cuantas: number, t: number)
	for i = 1, cuantas do
		task.delay(t * 0.75 * i / cuantas, function()
			local dir = azar:NextUnitVector()
			local a, b = ancla(CFrame.new(pos + dir * radio)), ancla(CFrame.new(pos + dir * radio * 0.72))
			animar(a, t * 0.3, { Position = pos + dir * 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			animar(b, t * 0.24, { Position = pos }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			viga(a, b, 0, 0, 0, math.clamp(radio * 0.045, 0.2, 0.7), color, if i % 3 == 0 then color2 else BLANCO)
			Debris:AddItem(a, t * 0.3)
			Debris:AddItem(b, t * 0.3)
		end)
	end
end

-- Chispa en X, como el choque de dos espadas.
function Dibujo.chispaX(pos: Vector3, color: Color3, tam: number)
	estrella(pos, tam * 1.5, color, 0.2, 4, 45 + azar:NextNumber(-14, 14))
	astillas(pos, color, BLANCO, 5, tam * 0.9, 0.25)
end

-- Grietas de luz en el suelo.
function Dibujo.grietas(pos: Vector3, radio: number, color: Color3, cuantas: number)
	cuantas = cupo(cuantas)
	for i = 1, cuantas do
		local ang = (i + azar:NextNumber(-0.3, 0.3)) / cuantas * math.pi * 2
		local puntos = { Vector3.new(pos.X, 0.7, pos.Z) }
		for k = 1, 3 do
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			puntos[k + 1] = puntos[k] + dir * (radio / 3 * azar:NextNumber(0.8, 1.15))
			ang += azar:NextNumber(-0.6, 0.6)
		end
		for k = 1, 3 do -- quebradas: tramos rectos
			local a, b = ancla(CFrame.new(puntos[k])), ancla(CFrame.new(puntos[k + 1]))
			local v = viga(a, b, 0, 0, 1.1 * (1.15 - k * 0.3), 1.1 * (0.85 - k * 0.28), color, color)
			task.delay(0.4, function()
				animar(v, 0.6, { Width0 = 0, Width1 = 0 })
			end)
			Debris:AddItem(a, 1.05)
			Debris:AddItem(b, 1.05)
		end
	end
end

-- Sello rúnico en el suelo: se abre como un abanico, gira y (si `haces`) lanza luces hacia arriba.
function Dibujo.sello(pos: Vector3, radio: number, color: Color3, color2: Color3, t: number, haces: boolean)
	local suelo = Vector3.new(pos.X, 0.75, pos.Z)
	local eje = parte(BLOQUE, Vector3.one, CFrame.new(suelo), color, NEON, 1)
	animar(eje, t + 0.3, { CFrame = CFrame.new(suelo) * CFrame.Angles(0, 1.8, 0) }, Enum.EasingStyle.Sine)
	Debris:AddItem(eje, t + 0.4)
	local vigas: { Beam } = {}
	local function circulo(r: number, ancho: number, c: Color3)
		local anclas = {}
		for i = 0, 3 do
			anclas[i + 1] = ancla(CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -r) * CFrame.Angles(0, math.pi, 0), eje)
		end
		for i = 1, 4 do
			local v = viga(anclas[i], anclas[i % 4 + 1], 0.5523 * r, 0.5523 * r, 0, 0, c, c)
			animar(v, 0.18, { Width0 = ancho, Width1 = ancho })
			table.insert(vigas, v)
		end
	end
	circulo(radio, 0.7, color)
	circulo(radio * 0.86, 0.25, color2)
	circulo(radio * 0.42, 0.45, color2)
	local n = 8 -- dos cuadrados cruzados entre los aros
	local puntas = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		puntas[i] = ancla(CFrame.new(math.cos(a) * radio * 0.86, 0, math.sin(a) * radio * 0.86), eje)
	end
	for i = 1, n do
		local v = viga(puntas[i], puntas[(i + 1) % n + 1], 0, 0, 0, 0, color, color)
		task.delay(i * 0.018, function()
			animar(v, 0.12, { Width0 = 0.4, Width1 = 0.4 })
		end)
		table.insert(vigas, v)
	end
	desvanecer(parte(CILINDRO, Vector3.new(0.1, 1, 1), CFrame.new(suelo - ARRIBA * 0.1) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, 0.8), t + 0.25, { Size = Vector3.new(0.1, radio * 2, radio * 2) })
	if haces then
		-- ninguno queda en la línea entre la cámara y el jugador: lo taparía
		local cam = workspace.CurrentCamera
		local mira = if cam then cam.CFrame.Position - suelo else ARRIBA
		local frente = math.atan2(mira.Z, mira.X)
		for _, grados in { 40, 75, 110, 145, -40, -75, -110, -145 } do
			local a, d = frente + math.rad(grados + azar:NextNumber(-6, 6)), radio * azar:NextNumber(0.6, 0.95)
			local base = suelo + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			local abajo, arriba = ancla(CFrame.new(base)), ancla(CFrame.new(base))
			animar(arriba, t * 0.6, { Position = base + ARRIBA * azar:NextNumber(8, 18) })
			table.insert(vigas, viga(abajo, arriba, 0, 0, 0.8, 0, color2, color2))
			Debris:AddItem(abajo, t + 0.4)
			Debris:AddItem(arriba, t + 0.4)
		end
	end
	task.delay(t, function()
		for _, v in vigas do
			animar(v, 0.3, { Width0 = 0, Width1 = 0 })
		end
	end)
end

-- Humo oscuro y piedras volando con luz por debajo.
function Dibujo.estallido(pos: Vector3, radio: number, color: Color3, color2: Color3)
	astillas(pos, color, color2, 10, radio * 1.3, 0.4, true)
	particulas(pos, OSCURO, OSCURO, 12, radio * 2, radio * 0.35, 1, HUMO, -6)
	particulas(pos, color, color2, 16, radio * 2.4, radio * 0.22, 0.6, LLAMA)
	for _ = 1, cupo(6) do
		local dir = azar:NextUnitVector()
		dir = Vector3.new(dir.X, math.abs(dir.Y) + 0.4, dir.Z).Unit
		local tam = azar:NextNumber(0.8, 1.9)
		local p = parte(BLOQUE, Vector3.new(tam, tam * 1.5, tam), CFrame.new(pos) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 0), OSCURO, Enum.Material.Slate)
		desvanecer(p, 0.7, { CFrame = CFrame.new(pos + dir * radio * azar:NextNumber(0.9, 1.4)) * CFrame.Angles(azar:NextNumber(0, 6), azar:NextNumber(0, 6), 2) })
	end
end

-- Columna de luz hasta el cielo con aros que suben.
function Dibujo.columna(pos: Vector3, radio: number, alto: number, color: Color3, color2: Color3, t: number)
	local pie = Vector3.new(pos.X, 0, pos.Z)
	local cf = CFrame.new(pie + ARRIBA * alto / 2) * CFrame.Angles(0, 0, math.rad(90))
	desvanecer(parte(CILINDRO, Vector3.new(alto, radio * 2, radio * 2), cf, color, NEON, 0.55), t, { Size = Vector3.new(alto, 0.4, 0.4) })
	desvanecer(parte(CILINDRO, Vector3.new(alto, radio, radio), cf, BLANCO, NEON, 0.15), t * 0.8, { Size = Vector3.new(alto, 0.2, 0.2) })
	for i = 1, 3 do
		task.delay(i * 0.07, function()
			anillo(CFrame.new(pie + ARRIBA * (i * alto * 0.13)), radio, radio * (2.6 + i * 0.6), 1.2, if i % 2 == 0 then color2 else color, t * 0.8)
		end)
	end
end

-- Cúpula de energía: cáscara de color, corazón blanco y corona de púas.
function Dibujo.cupula(pos: Vector3, radio: number, color: Color3, color2: Color3, t: number)
	desvanecer(parte(BOLA, Vector3.one * radio * 0.6, CFrame.new(pos), color, NEON, 0.45), t, { Size = Vector3.one * radio * 2.1 })
	desvanecer(parte(BOLA, Vector3.one * radio * 0.6, CFrame.new(pos), color2, Enum.Material.ForceField, 0), t * 1.1, { Size = Vector3.one * radio * 2.3 })
	desvanecer(parte(BOLA, Vector3.one * radio * 0.4, CFrame.new(pos), BLANCO, NEON, 0), t * 0.55, { Size = Vector3.one * radio * 1.3 })
	for i = 0, 11 do -- corona
		local a = i / 12 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0.55 + (i % 2) * 0.35, math.sin(a)).Unit
		local p, q = ancla(CFrame.new(pos + dir * radio * 0.5)), ancla(CFrame.new(pos + dir * radio * 0.8))
		animar(q, t * 0.5, { Position = pos + dir * radio * 1.7 })
		animar(viga(p, q, 0, 0, radio * 0.2, 0, color, color2), t, { Width0 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, t + 0.05)
		Debris:AddItem(q, t + 0.05)
	end
end

-- Calavera hecha de piezas (para la Maldición). El frente es -Z.
export type Pieza = { p: BasePart, cf: CFrame }
function Dibujo.piezasCalavera(tam: number, color: Color3): { Pieza }
	local claro = Color3.fromRGB(226, 226, 205)
	local lista: { Pieza } = {}
	local LISO = Enum.Material.SmoothPlastic
	local function agrega(forma: Enum.PartType, t: Vector3, cf: CFrame, c: Color3, material: Enum.Material)
		table.insert(lista, { p = parte(forma, t * tam, CFrame.new(), c, material), cf = CFrame.new(cf.Position * tam) * cf.Rotation })
	end
	agrega(BLOQUE, Vector3.new(0.6, 0.36, 0.6), CFrame.new(0, -0.5, -0.12), claro, LISO)
	for _, x in { -0.22, 0.22 } do
		agrega(BOLA, Vector3.one * 0.34, CFrame.new(x, 0.02, -0.38), Color3.fromRGB(18, 22, 14), LISO)
		agrega(BOLA, Vector3.one * 0.17, CFrame.new(x, 0.02, -0.52), color, NEON)
	end
	agrega(BLOQUE, Vector3.new(0.12, 0.16, 0.08), CFrame.new(0, -0.2, -0.48), Color3.fromRGB(18, 22, 14), LISO)
	return lista
end
-- Cabeza de dragón (para la katana): hocico, mandíbula, cuernos y ojos. El frente es -Z.
function Dibujo.piezasDragon(tam: number, color: Color3, color2: Color3): { Pieza }
	local lista: { Pieza } = {}
	local function agrega(forma: Enum.PartType, t: Vector3, cf: CFrame, c: Color3, material: Enum.Material?, transp: number?)
		table.insert(lista, { p = parte(forma, t * tam, CFrame.new(), c, material, transp), cf = CFrame.new(cf.Position * tam) * cf.Rotation })
	end
	local function g(x: number, y: number, z: number): CFrame
		return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
	end
	agrega(BLOQUE, Vector3.new(0.86, 0.6, 0.8), CFrame.new(0, 0.1, 0), color)
	agrega(BLOQUE, Vector3.new(0.6, 0.3, 0.95), CFrame.new(0, 0.1, -0.75) * g(-4, 0, 0), color)
	agrega(BLOQUE, Vector3.new(0.52, 0.18, 0.85), CFrame.new(0, -0.34, -0.6) * g(-24, 0, 0), color2)
	agrega(BLOQUE, Vector3.new(0.3, 0.16, 0.2), CFrame.new(0, 0.32, -1.1), color2)
	for _, x in { -1, 1 } do
		agrega(BOLA, Vector3.one * 0.2, CFrame.new(x * 0.34, 0.3, -0.36), BLANCO)
		agrega(BLOQUE, Vector3.new(0.13, 0.13, 0.9), CFrame.new(x * 0.34, 0.62, 0.5) * g(28, x * 14, 0), color2)
		agrega(BLOQUE, Vector3.new(0.1, 0.1, 0.5), CFrame.new(x * 0.56, 0.95, 0.7) * g(58, x * 30, 0), color2)
		agrega(BLOQUE, Vector3.new(0.08, 0.34, 0.1), CFrame.new(x * 0.2, -0.12, -1.05), BLANCO)
		agrega(BLOQUE, Vector3.new(0.07, 0.07, 1.3), CFrame.new(x * 0.6, 0, -0.5) * g(10, x * -38, 0), color2)
	end
	return lista
end
function Dibujo.colocar(piezas: { Pieza }, base: CFrame)
	for _, q in piezas do
		q.p.CFrame = base * q.cf
	end
end

-- ===== Movimientos cuadro a cuadro =====
-- Llama a f(avance de 0 a 1) en cada cuadro durante t segundos (lo que un Tween no puede: giros, enjambres…).
type Movimiento = { inicio: number, t: number, f: (number) -> () }
local movimientos: { Movimiento } = {}
function Dibujo.durante(t: number, f: (number) -> ())
	table.insert(movimientos, { inicio = os.clock(), t = t, f = f })
	f(0)
end
local function mover()
	local ahora = os.clock()
	for i = #movimientos, 1, -1 do
		local m = movimientos[i]
		local avance = math.min(1, (ahora - m.inicio) / m.t)
		m.f(avance)
		if avance >= 1 then
			table.remove(movimientos, i)
		end
	end
end

-- ===== Temblor de cámara =====
local temblor = 0
function Dibujo.sacudir(fuerza: number, donde: Vector3?)
	local cam = workspace.CurrentCamera
	if donde and cam then
		fuerza *= math.clamp(1 - (cam.CFrame.Position - donde).Magnitude / 130, 0, 1)
	end
	temblor = math.min(1.6, math.max(temblor, fuerza))
end

-- ===== Que nada te tape la pantalla =====
-- Lo grande que estalla encima de tu cámara, o que se mete entre ella y tú, se vuelve casi transparente. Lo delgado no: los avisos
-- del piso son los que salvan.
local CERCA = 9
local turno = 0
-- ¿La caja de `p` corta la línea de tu cámara a ti? Si estás adentro no cuenta: un cráter a tu alrededor no te tapa.
local function entre(a: Vector3, b: Vector3, m: Vector3): boolean
	if math.abs(b.X) < m.X and math.abs(b.Y) < m.Y and math.abs(b.Z) < m.Z then
		return false
	end
	local t0, t1 = 0, 1
	for _, e in { { a.X, b.X, m.X }, { a.Y, b.Y, m.Y }, { a.Z, b.Z, m.Z } } do
		local va = e[2] - e[1]
		if math.abs(va) < 1e-4 then
			if math.abs(e[1]) > e[3] then
				return false
			end
		else
			local u, v = (-e[3] - e[1]) / va, (e[3] - e[1]) / va
			t0 = math.max(t0, math.min(u, v))
			t1 = math.min(t1, math.max(u, v))
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end
local function despejar()
	turno = (turno + 1) % 3 -- veinte veces por segundo sobran
	local cam = workspace.CurrentCamera
	if turno ~= 0 or not cam then
		return
	end
	local ojo = cam.CFrame.Position
	local yo = Players.LocalPlayer and Players.LocalPlayer.Character
	local raiz = yo and yo:FindFirstChild("HumanoidRootPart")
	local tu = if raiz and raiz:IsA("BasePart") and (raiz.Position - ojo).Magnitude > 4 then raiz.Position else nil
	for _, p in carpeta:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		local m = p.Size / 2
		local delgado, largo = math.min(m.X, m.Y, m.Z), math.max(m.X, m.Y, m.Z)
		local claro = 0
		if delgado > 0.25 and m.X + m.Y + m.Z - delgado - largo > 0.6 then
			local l = p.CFrame:PointToObjectSpace(ojo)
			claro = math.clamp(1 - math.max(math.abs(l.X) - m.X, math.abs(l.Y) - m.Y, math.abs(l.Z) - m.Z) / CERCA, 0, 1) * 0.92
			if tu and claro < 0.75 and entre(l, p.CFrame:PointToObjectSpace(tu), m * 0.85) then
				claro = 0.75
			end
		end
		local va = p.LocalTransparencyModifier
		if va ~= claro then
			p.LocalTransparencyModifier = if math.abs(claro - va) < 0.06 then claro else va + (claro - va) * 0.5
		end
	end
end

function Dibujo.iniciar()
	RunService.PreRender:Connect(mover)
	RunService.PreRender:Connect(despejar)
	-- después de la cámara de Roblox, para que el temblor no se pierda
	RunService:BindToRenderStep("Temblor", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local cam = workspace.CurrentCamera
		if temblor > 0.01 and cam then
			local x, y = azar:NextNumber(-1, 1) * temblor * 0.6, azar:NextNumber(-1, 1) * temblor * 0.6
			cam.CFrame *= CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(x * 1.2))
			temblor *= math.max(0, 1 - 7 * dt)
		end
	end)
end

return Dibujo
