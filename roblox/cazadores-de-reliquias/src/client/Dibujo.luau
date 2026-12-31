--!strict
-- Caja de herramientas para dibujar: sonidos, piezas de luz, cintas curvas, estrellas, humo y temblor de cámara.
-- Aquí no hay reglas del juego: sólo formas que usan los demás módulos de efectos.
-- Sonidos: subidos por las cuentas oficiales de Roblox, APM y Pro Sound Effects, públicos para cualquier juego.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Firme = require(Compartido:WaitForChild("Firme"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Encargos = require(script.Parent:WaitForChild("Encargos"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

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
local BLOQUE, BOLA = Enum.PartType.Block, Enum.PartType.Ball
local HUMO, LLAMA, CHISPA = "Humo", "LlamaTinte", "Chispa"
local OSCURO = Color3.fromRGB(38, 30, 46)
Dibujo.HUMO, Dibujo.LLAMA, Dibujo.CHISPA, Dibujo.OSCURO = HUMO, LLAMA, CHISPA, OSCURO

-- «Destellos fuertes» apagado en Ajustes = sin luces rápidas ni pantallazos.
function Dibujo.destellos(): boolean
	return Players.LocalPlayer:GetAttribute("AjusteDestellos") ~= false
end
-- «Reducir movimiento» en los ajustes de Roblox: la cámara no tiembla ni se abre ni voltea sola, y en la pantalla nada se desliza.
function Dibujo.quieta(): boolean
	return GuiService.ReducedMotionEnabled
end

-- ===== Sonido =====
local SONIDOS: { [string]: { id: number, vol: number, dura: number?, lejos: boolean? } } = { -- `lejos`: es de un lugar apartado, no se baja hasta que alguien va para allá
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
	zambullida = { id = 9120585252, vol = 0.6, dura = 4 }, oleaje = { id = 9120611452, vol = 0.6, dura = 5 }, chorro = { id = 9120502958, vol = 0.55 },
	burbujas = { id = 9120311209, vol = 0.45, dura = 5 }, vortice = { id = 9120673937, vol = 0.55, dura = 6 }, ballena = { id = 9113906939, vol = 0.7, dura = 5 },
	salpica = { id = 9117823374, vol = 0.45 }, galope = { id = 9120314861, vol = 0.55, dura = 4 },
	campana = { id = 9113804175, vol = 0.7, dura = 9 }, gong = { id = 9125585534, vol = 0.6, dura = 7 }, aleteo = { id = 9113982479, vol = 0.6 },
	dragon = { id = 9114628620, vol = 0.8 }, vidrio = { id = 9114615010, vol = 0.45 },
	cielo = { id = 9114791478, vol = 0.6 }, aparicion = { id = 9114791705, vol = 0.6, dura = 7 }, campanada = { id = 9114352428, vol = 0.6, dura = 8 },
	losa = { id = 9125876205, vol = 0.6 }, losas = { id = 9125878424, vol = 0.6, dura = 6 }, carillon = { id = 9116395089, vol = 0.5 },
	encanto = { id = 9116394756, vol = 0.5 }, brillitos = { id = 9125635650, vol = 0.45, dura = 4 }, pedrusco = { id = 9118614718, vol = 0.6 },
	hondo = { id = 9119661511, vol = 0.7, dura = 5 }, aplauso = { id = 9120487488, vol = 0.7 }, alreves = { id = 9120704346, vol = 0.55 },
	-- la lava que borbotea y, en la selva, caminar en el río y cinco pájaros
	lava = { id = 9125337817, vol = 0.5 },
	vado = { id = 9120609820, vol = 0.4, dura = 5 },
	ave1 = { id = 9114892161, vol = 0.3, dura = 8 }, ave2 = { id = 9114892411, vol = 0.3, dura = 8 }, ave3 = { id = 9114892615, vol = 0.26, dura = 7 },
	ave4 = { id = 9117236763, vol = 0.24, dura = 4 }, ave5 = { id = 9113844972, vol = 0.24, dura = 3 },
	-- los lobos del valle nevado
	aullido = { id = 9120790529, vol = 0.6, dura = 5, lejos = true }, manada = { id = 9120052030, vol = 0.5, dura = 10, lejos = true }, grunido = { id = 9120790555, vol = 0.55, lejos = true },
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
-- Roblox baja cada sonido la primera vez que se usa, y entonces llega tarde. Se piden todos en cuanto ya bajó lo que se ve al entrar, y se
-- quedan guardados sin sonar: si nadie usa un sonido, Roblox lo olvida y la siguiente vez llegaría tarde otra vez.
local BASICOS = { "tajo", "golpe", "choque", "chasquido", "soplo", "filo", "muerte", "recoger", "boton" } -- con lo que empieza todo el mundo
local listos = Instance.new("Folder")
listos.Name = "SonidosListos"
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
function Dibujo.precargar(otros: { number })
	listos.Parent = SoundService
	local primero, pelea = {}, {}
	for nombre, info in SONIDOS do
		if not info.lejos then
			table.insert(if table.find(BASICOS, nombre) then primero else pelea, info.id)
		end
	end
	Encargos.pide(Encargos.PELEA, function()
		pedir(primero)
	end)
	for _, lista in { pelea, otros } do
		Encargos.pide(Encargos.SONIDOS, function()
			pedir(lista)
		end)
	end
end
-- Para uno que se queda sonando (lo cuida quien lo pide).
function Dibujo.ruido(nombre: string): string
	return "rbxassetid://" .. SONIDOS[nombre].id
end
-- Y los de lejos, cuando alguien va para allá.
local traidos = false
function Dibujo.traerLejanos()
	if traidos then
		return
	end
	traidos = true
	local lista = {}
	for _, info in SONIDOS do
		if info.lejos then
			table.insert(lista, info.id)
		end
	end
	Encargos.pide(Encargos.SONIDOS, function()
		pedir(lista)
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
-- Lo que tarda cada cuadro en este aparato, suavizado: 0.016 = va sobrado; 0.05 = va a tropezones. Un tirón suelto casi no cuenta.
local tarda = 1 / 60
RunService.PreRender:Connect(function(dt)
	local d = math.min(dt, 0.1)
	tarda += (d - tarda) * d * 0.8
end)
function Dibujo.tarda(): number
	return tarda
end
-- De `n` adornos, cuántos caben ahora mismo (al menos 1). En un aparato que se quedó atrás caben menos: todos con 29 cuadros por segundo o
-- más, la mitad con 20 y la tercera parte de 16 para abajo.
local function cupo(n: number): number
	gastar(0)
	return math.max(1, math.floor(n * math.clamp(1.3 - gasto / 420, 0.12, 1) * math.clamp((1 / tarda - 10) / 19, 0.35, 1) + 0.5))
end
Dibujo.cupo = cupo

-- ===== A qué ritmo =====
-- Un jefe enojado va más aprisa (Tacticas.ahora, en el servidor). Todo lo que su muñeco empieza a dibujar —piezas que crecen, cubos que vuelan, lo
-- que espera su turno— va al mismo paso: si no, la luz seguiría juntándose cuando el puño ya cayó.
local ritmo = 1
function Dibujo.suRitmo(): number
	return ritmo
end
-- Hace `f(...)` a ese ritmo y contesta lo que ella conteste. No puede esperar (task.wait) adentro: para eso está `espera`.
function Dibujo.aRitmo(r: number, f: any, ...: any): any
	local antes = ritmo
	ritmo = r
	local bien, x = pcall(f, ...)
	ritmo = antes
	if not bien then
		error(x, 0)
	end
	return x
end
-- task.delay, al ritmo de quien lo pide.
function Dibujo.espera(segundos: number, f: any, ...: any)
	if ritmo == 1 then
		task.delay(segundos, f, ...)
	else
		task.delay(segundos / ritmo, Dibujo.aRitmo, ritmo, f, ...)
	end
end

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
	TweenService:Create(p, TweenInfo.new(t / ritmo, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), meta):Play()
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
	Dibujo.espera(espera, desvanecer, p, t, meta)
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

-- Enciende una cinta o un emisor con dibujo. Los dibujos traen cuatro tonos ya pintados: con demasiado brillo, o sumando toda su luz a un
-- piso claro, los cuatro terminan en blanco y se pierden los cuadritos. `humo` = un resplandor sin tonos: ése sí se suma entero.
local TOPE, SUMA = 2.1, 0.72
local function encender(v: Beam | ParticleEmitter, brillo: number, suma: number, humo: boolean?)
	v.Brightness = math.min(brillo, if not Dibujo.destellos() then 1 elseif humo then 3 else TOPE)
	v.LightEmission = if humo then suma else suma * SUMA
end
Dibujo.encender = encender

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

-- ===== Formas que ya usan casi todos los ataques =====

-- Media luna de un tajo: cuerpo de color, filo blanco y un borde fino que se adelanta.
local function mediaLuna(base: CFrame, radio: number, desde: number, hasta: number, color: Color3, color2: Color3, grosor: number, t: number)
	arco(base, radio - grosor * 0.25, desde, hasta, grosor, color, color2, t)
	arco(base, radio, desde, hasta, grosor * 0.32, BLANCO, BLANCO:Lerp(color, 0.25), t * 1.15)
	arco(base, radio + grosor * 0.42, desde + (hasta - desde) * 0.12, hasta - (hasta - desde) * 0.06, grosor * 0.16, color2, color, t * 1.3)
end
Dibujo.mediaLuna = mediaLuna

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

-- Calavera hecha de piezas (para la Maldición). El frente es -Z.
export type Pieza = { p: BasePart, cf: CFrame }

-- ===== Movimientos cuadro a cuadro =====
-- Llama a f(avance de 0 a 1) en cada cuadro durante t segundos (lo que un Tween no puede: giros, enjambres…).
type Movimiento = { inicio: number, t: number, f: (number) -> (), ritmo: number }
local movimientos: { Movimiento } = {}
function Dibujo.durante(t: number, f: (number) -> ())
	table.insert(movimientos, { inicio = os.clock(), t = t / ritmo, f = f, ritmo = ritmo })
	f(0)
end
local function mover()
	local ahora = os.clock()
	for i = #movimientos, 1, -1 do
		local m = movimientos[i]
		local avance = math.min(1, (ahora - m.inicio) / m.t)
		ritmo = m.ritmo -- lo que ponga por el camino también es suyo
		local bien = Firme.hacer(m.f, avance)
		ritmo = 1
		if not bien or avance >= 1 then -- uno que falla se acaba: los demás siguen
			table.remove(movimientos, i)
		end
	end
end

-- ===== Temblor de cámara =====
local temblor = 0
function Dibujo.sacudir(fuerza: number, donde: Vector3?)
	if Dibujo.quieta() then
		return
	end
	local cam = workspace.CurrentCamera
	if donde and cam then
		fuerza *= math.clamp(1 - (cam.CFrame.Position - donde).Magnitude / 130, 0, 1)
	end
	temblor = math.min(1.6, math.max(temblor, fuerza))
end
-- El de un ataque de jugador: entero si es tuyo o te cae encima. Los de los demás apenas se sienten, y sólo de cerca: si no, al lado de
-- una pelea la cámara no dejaría de vibrar.
function Dibujo.sacudirGolpe(fuerza: number, donde: Vector3)
	local tu, cam = Dibujo.tuCuerpo(), workspace.CurrentCamera
	if Dibujo.cuanto(donde) == 2 or (tu and (tu - donde).Magnitude < 14) then
		Dibujo.sacudir(fuerza, donde)
	elseif cam then
		Dibujo.sacudir(fuerza * 0.4 * math.clamp(1 - (cam.CFrame.Position - donde).Magnitude / 70, 0, 1))
	end
end

-- ===== Que nada te tape la pantalla =====
-- Lo grande que estalla encima de tu cámara, o que se mete entre ella y tú, se vuelve casi transparente. Lo delgado no: los avisos
-- del piso son los que salvan.
local CERCA = 9
local turno = 0
local tuyo: Vector3? = nil
-- Dónde está tu cuerpo, si tu cámara lo ve desde fuera.
function Dibujo.tuCuerpo(): Vector3?
	return tuyo
end
-- ===== Qué te importa =====
-- Con muchos peleando no caben todos los dibujos ni todos los sonidos: primero lo tuyo; luego lo que te cae, los jefes y los enemigos; y al
-- final lo que se hacen otros jugadores entre ellos.
-- Por dónde pasa un ataque, cuánto se abre a los lados y al fondo, hasta cuándo dura y cómo se llaman sus dibujos («EstHielo»).
type Zona = { de: Vector3, va: Vector3, ancho: number, hasta: number, se: string, cae: boolean } -- cae: te da a ti
local mias: { Zona } = {}
local ajenas: { Zona } = {}
local ENCIMA = 12 -- studs de tu cuerpo
local function aparta(de: Vector3, va: Vector3, p: Vector3): number -- studs de `p` a la línea que sale de `de`
	local largo = va.Magnitude
	local f = if largo > 0.1 then math.clamp((p - de):Dot(va) / (largo * largo), 0, 1) else 0
	return (de + va * f - p).Magnitude
end
local function apunta(lista: { Zona }, de: Vector3, a: Vector3, dura: number, ancho: number, familia: string): Zona
	local ahora = os.clock()
	for i = #lista, 1, -1 do
		if ahora > lista[i].hasta then
			table.remove(lista, i)
		end
	end
	local z: Zona = { de = de, va = a - de, ancho = ancho, hasta = ahora + dura, se = "Est" .. familia, cae = false }
	table.insert(lista, z)
	return z
end
function Dibujo.mio(de: Vector3, a: Vector3, dura: number, ancho: number, familia: string)
	apunta(mias, de, a, dura, ancho, familia)
end
-- Un ataque de otro jugador. Pega de `desde` a `a`, hasta `radio` studs a los lados. Contesta si te cae.
function Dibujo.ajeno(de: Vector3, a: Vector3, dura: number, ancho: number, familia: string, desde: Vector3, radio: number): boolean
	local z = apunta(ajenas, de, a, dura, ancho, familia)
	z.cae = tuyo ~= nil and aparta(desde, a - desde, tuyo) < radio + 8
	return z.cae
end
-- Cuánto te importa lo que pasa en `p`: 2, es de tu ataque; 1, te cae a ti o no es de un jugador; 0, es de otros jugadores. `que`: el
-- nombre del dibujo, si es uno.
function Dibujo.cuanto(p: Vector3, que: string?): number
	local ahora = os.clock()
	local function suya(z: Zona): boolean
		return ahora <= z.hasta and (not que or string.sub(que, 1, #z.se) == z.se) and aparta(z.de, z.va, p) < z.ancho
	end
	for _, z in mias do
		if suya(z) then
			return 2
		end
	end
	local vale = 1
	if not tuyo or (tuyo - p).Magnitude > ENCIMA then
		for _, z in ajenas do
			if suya(z) then
				if z.cae then
					return 1
				end
				vale = 0
			end
		end
	end
	return vale
end
-- Los sonidos de los ataques de jugadores: los tuyos suenan siempre; de los demás, los que quepan, y más quedito entre más haya (con ocho
-- peleando eran doscientos a la vez y no se oía ni el golpe propio).
type Bolsa = { tope: number, llena: number, queda: number, cuando: number } -- cuántos juntos, y cuántos por segundo
local bolsas: { [number]: Bolsa } = { [0] = { tope = 8, llena = 14, queda = 8, cuando = 0 }, [1] = { tope = 14, llena = 28, queda = 14, cuando = 0 } }
local sonaron: { [string]: number } = {}
function Dibujo.sonidoGolpe(nombre: string, donde: Vector3?, tono: number?, volumen: number?)
	local b = if donde then bolsas[Dibujo.cuanto(donde)] else nil
	local fuerza = volumen or 1
	if b then
		local ahora = os.clock()
		b.queda = math.min(b.tope, b.queda + (ahora - b.cuando) * b.llena)
		b.cuando = ahora
		if b.queda < 1 or ahora - (sonaron[nombre] or 0) < 0.08 then
			return
		end
		fuerza *= 0.55 + 0.45 * b.queda / b.tope
		b.queda -= 1
		sonaron[nombre] = ahora
	end
	Dibujo.sonido(nombre, donde, tono, fuerza)
end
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
-- Los gigantes viven cada uno en su modelo: aquí se apuntan sus piezas, para que también se aclaren.
-- `velo` contesta qué tan transparente va entero, aunque no te tape.
type Gigante = { m: Instance, piezas: { BasePart }, velo: () -> number, dentro: number, resto: boolean? }
local gigantes: { Gigante } = {}
function Dibujo.gigante(m: Instance, piezas: { BasePart }, velo: () -> number): () -> number
	local g: Gigante = { m = m, piezas = piezas, velo = velo, dentro = 0 }
	table.insert(gigantes, g)
	return function()
		return g.dentro
	end
end
-- Un enemigo chico que se deshace: sus pedazos salen para todos lados, también hacia la cámara. Cada uno se aclara por su cuenta.
function Dibujo.restos(m: Instance, piezas: { BasePart })
	table.insert(gigantes, { m = m, piezas = piezas, velo = function() return 0 end, dentro = 0, resto = true })
end
-- `tu`: dónde estás, si se te ve desde fuera. `velo`: lo menos que se aclara. `suyo`: es de un gigante. Ésos son decenas de piezas encimadas
-- y, aun casi transparentes, entre todas tapan la pelea: junto a la cámara se quitan del todo. Contesta si está junto a ella.
local JUNTO, APARTE = 6, 15
local function aclara(p: BasePart, ojo: Vector3, tu: Vector3?, velo: number, suyo: boolean): boolean
	local m = p.Size / 2
	local delgado, largo = math.min(m.X, m.Y, m.Z), math.max(m.X, m.Y, m.Z)
	local claro = 0
	local junto = false
	if delgado > 0.25 and m.X + m.Y + m.Z - delgado - largo > 0.6 then
		local l = p.CFrame:PointToObjectSpace(ojo)
		local separa = math.max(math.abs(l.X) - m.X, math.abs(l.Y) - m.Y, math.abs(l.Z) - m.Z)
		claro = if separa < 0 then 1 else math.clamp(1 - separa / CERCA, 0, 1) * 0.92 -- con la cámara adentro, sus caras teñían toda la pantalla
		if suyo then
			claro = math.max(claro, math.clamp((APARTE - separa) / (APARTE - JUNTO), 0, 1))
			junto = separa < JUNTO + 3
		end
		local tope = if suyo then 0.92 else 0.75
		if tu and claro < tope and entre(l, p.CFrame:PointToObjectSpace(tu), m * 0.85) then
			claro = tope
		end
	end
	claro = math.max(claro, velo)
	local va = p.LocalTransparencyModifier
	if va ~= claro then -- lo que nace encima de ti, de golpe: a medias alcanzaría a cegarte
		p.LocalTransparencyModifier = if claro == 1 or math.abs(claro - va) < 0.06 or claro - va > 0.5 then claro else va + (claro - va) * 0.5
	end
	return junto
end

-- Los demás jugadores. Al embestirte, el rival acaba a tu espalda, junto a tu cámara: él o el arma que trae te taparían media pantalla.
-- Mientras esté ahí se le ve a través; nunca del todo, que se sepa que está.
local PEGADO, DE_PASO, VELO = 7, 2.6, 0.78
local velados: { [Model]: number } = {}
local function velar(c: Model, ojo: Vector3, tu: Vector3?, claro: number): number
	local r = c:FindFirstChild("HumanoidRootPart")
	if not r or not r:IsA("BasePart") then
		return 0
	end
	local meta, aqui = 0, r.Position
	if tu and aqui == aqui then -- (una posición imposible no es igual ni a sí misma)
		local cerca = Vector3.new(aqui.X, math.clamp(ojo.Y, aqui.Y - 3, aqui.Y + 2.5), aqui.Z) -- lo más cercano de su cuerpo a tu cámara
		meta = VELO * math.clamp((PEGADO + 2 - (cerca - ojo).Magnitude) / 2, 0, 1)
		local va = (tu - ojo) * Vector3.new(1, 0, 1)
		local largo = va.Magnitude
		local avance = (aqui - ojo):Dot(va) / math.max(1, largo)
		if avance > 0 and avance < largo - 1.5 and ((aqui - ojo) * Vector3.new(1, 0, 1) - va / math.max(1, largo) * avance).Magnitude < DE_PASO then
			meta = VELO -- en medio de los dos
		end
	end
	return if math.abs(meta - claro) < 0.04 then meta else claro + (meta - claro) * 0.4
end
local function losDemas(ojo: Vector3, tu: Vector3?)
	for _, j in Players:GetPlayers() do
		local c = j.Character
		if not c or j == Players.LocalPlayer then
			continue
		end
		local antes = velados[c] or 0
		local claro = velar(c, ojo, tu, antes)
		if claro == 0 and antes == 0 then
			continue
		end
		velados[c] = claro
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") or p:IsA("Decal") then
				p.LocalTransparencyModifier = claro
			end
		end
	end
	for c, claro in velados do
		if claro == 0 or not c.Parent then
			velados[c] = nil
		end
	end
end

-- Lo que anda por el mundo sin ser un efecto: enemigos chicos, vecinos, cofres. A un paso de la cámara, un solo pecho o una tapa llenan la
-- pantalla. Cuánto hay que quitarlo, de 0 a 1, según lo que le falte a la cámara para tocarlo: nada a más de `hasta` studs, todo a un paso.
-- `radio` y `medio`: lo que mide a los lados y la mitad de su alto.
local TOCA = 1.5
-- Con un muro a tu espalda la cámara se te pega a la nuca, y en primera persona está en tu cabeza: ahí lo que tienes enfrente (el cofre que
-- abres, el vecino que te habla, quien te pega) también le queda cerca, y ése sí lo quieres ver. La distancia se encoge con lo que se te acerque.
local atras = 13 -- a cuánto está la cámara de ti
function Dibujo.cerca(desde: number): number
	return math.clamp(atras * 0.7, 2, desde)
end
function Dibujo.pegado(ojo: Vector3, centro: Vector3, radio: number, medio: number, hasta: number): number
	local desde = Dibujo.cerca(hasta)
	local va = centro - ojo
	local lado = math.max(0, math.sqrt(va.X * va.X + va.Z * va.Z) - radio)
	local alto = math.max(0, math.abs(va.Y) - medio)
	return math.clamp((desde - math.sqrt(lado * lado + alto * alto)) / (desde - TOCA), 0, 1)
end
-- Lo va quitando hasta `meta`, desde lo quitado que iba (`va`), y contesta cómo quedó. Si se te metió de golpe, de una vez.
function Dibujo.quitar(partes: { BasePart }, va: number, meta: number, dt: number): number
	local queda = va + (meta - va) * (1 - math.exp(-14 * dt))
	if math.abs(meta - queda) < 0.03 or meta > 0.9 and meta - va > 0.5 then
		queda = meta
	end
	for _, p in partes do
		p.LocalTransparencyModifier = queda
	end
	return queda
end

local function despejar()
	turno = (turno + 1) % 3 -- veinte veces por segundo sobran
	local cam = workspace.CurrentCamera
	if turno ~= 0 or not cam then
		return
	end
	local ojo = cam.CFrame.Position
	if ojo ~= ojo then
		return -- con una posición imposible no hay nada que medir
	end
	local yo = Players.LocalPlayer and Players.LocalPlayer.Character
	local raiz = yo and yo:FindFirstChild("HumanoidRootPart")
	local lejos = if raiz and raiz:IsA("BasePart") then (raiz.Position - ojo).Magnitude else 13
	local tu = if raiz and raiz:IsA("BasePart") and lejos > 4 then raiz.Position else nil
	tuyo = tu
	atras = if lejos == lejos then lejos else 13
	for _, p in carpeta:GetChildren() do
		if p:IsA("BasePart") then
			aclara(p, ojo, tu, 0, false)
		end
	end
	for i = #gigantes, 1, -1 do
		local g = gigantes[i]
		if not g.m.Parent then
			table.remove(gigantes, i)
			continue
		elseif g.resto then
			for _, p in g.piezas do
				aclara(p, ojo, tu, 0, false)
			end
			continue
		end
		-- con muchas de sus piezas junto a la cámara, ella quedó dentro de él (corriste, y se quedó atrás): se quita entero
		local velo, juntas = math.max(g.velo(), g.dentro), 0
		for _, p in g.piezas do
			juntas += if aclara(p, ojo, tu, velo, true) then 1 else 0
		end
		g.dentro = math.clamp((juntas / math.max(1, #g.piezas) - 0.15) / 0.15, 0, 1)
	end
	losDemas(ojo, tu)
end

function Dibujo.iniciar()
	RunService.PreRender:Connect(Gasto.de("dibujos", mover))
	RunService.PreRender:Connect(Gasto.de("aclarar", despejar))
	-- después de la cámara de Roblox, para que el temblor no se pierda
	RunService:BindToRenderStep("Temblor", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local cam = workspace.CurrentCamera
		if temblor > 0.01 and cam and cam.CFrame.Position == cam.CFrame.Position then
			local x, y = azar:NextNumber(-1, 1) * temblor * 0.6, azar:NextNumber(-1, 1) * temblor * 0.6
			cam.CFrame *= CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(x * 1.2))
			temblor *= math.max(0, 1 - 7 * dt)
		end
	end)
end

return Dibujo
