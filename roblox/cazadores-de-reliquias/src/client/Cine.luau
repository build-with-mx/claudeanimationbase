--!strict
-- Cámara y pantalla de cine: golpes en blanco y negro, líneas de velocidad, zoom, tarjetas con nombre
-- y las tomas de la escena de sacar un arma escondida. Con «Destellos fuertes» apagado casi todo se suaviza.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Imagenes = require(ReplicatedStorage.Compartido.Imagenes)
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Encargos = require(script.Parent:WaitForChild("Encargos"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local animar, azar, destellos, quieta = Dibujo.animar, Dibujo.azar, Dibujo.destellos, Dibujo.quieta
local BLANCO, NEGRO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PENUMBRA = Color3.fromRGB(44, 44, 58)
local ARRIBA = Vector3.new(0, 1, 0)

local yo = Players.LocalPlayer
local Cine = {}

local gui = Piezas.pantalla("Cine", 5, Enum.ScreenInsets.None)

local function pantalla(): Vector2
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end
-- Qué tan lejos está algo de la cámara.
local function lejos(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else math.huge
end
-- Lo que hacen los demás cambia el mundo, no tu pantalla: el blanco y negro y el pantallazo de un ataque ajeno sólo te llegan si te da, más
-- suaves y muy de vez en cuando; su noche, si es aquí al lado. Con ocho peleando junto a ti, si no, no verías ni tu vida.
export type DeOtro = { ajena: boolean?, radio: number, vale: number? } -- radio: hasta dónde pega; vale: Dibujo.cuanto
local ORILLA, NOCHE_CAE = 5, 60 -- studs
local function deMi(pos: Vector3): number
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then (r.Position - pos).Magnitude else lejos(pos)
end
local function meDa(g: DeOtro, pos: Vector3): boolean
	return deMi(pos) <= g.radio + ORILLA
end
-- De un ataque que barre una línea, el punto que te pasa más cerca.
function Cine.masCerca(desde: Vector3, hasta: Vector3): Vector3
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local va = hasta - desde
	if not (r and r:IsA("BasePart")) or va.Magnitude < 0.1 then
		return desde
	end
	return desde + va * math.clamp((r.Position - desde):Dot(va) / va:Dot(va), 0, 1)
end

-- ===== Color de la pantalla =====
local function filtro(nombre: string): ColorCorrectionEffect
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = nombre
	c.Parent = Lighting
	return c
end
local golpe, ambiente, luto, tono = filtro("Golpe"), filtro("Ambiente"), filtro("Luto"), filtro("Clima")
local function poner(c: ColorCorrectionEffect, brillo: number, contraste: number, saturacion: number, tinte: Color3, t: number?)
	if t then
		animar(c, t, { Brightness = brillo, Contrast = contraste, Saturation = saturacion, TintColor = tinte })
	else
		c.Brightness, c.Contrast, c.Saturation, c.TintColor = brillo, contraste, saturacion, tinte
	end
end

-- El cuadro de impacto y el pantallazo cambian de golpe la pantalla entera, y los ataques ya traen sus propias luces. Más de tres destellos
-- en un segundo le pueden hacer daño a quien es sensible a la luz: entre los dos sale, cuando mucho, uno por segundo.
local CALMA = 1
local ultimoGolpe = -10
local function puede(espera: number): boolean
	if os.clock() - ultimoGolpe < espera then
		return false
	end
	ultimoGolpe = os.clock()
	return true
end
-- «Cuadro de impacto»: un instante a pura tinta (sin colores y con mucho contraste) cuando algo pega muy fuerte cerca. Con estos números la
-- escena conserva su luz: impresiona sin ser un destello. El de otro (`de`), sólo si te da y cada dos segundos.
function Cine.impacto(pos: Vector3, color: Color3, de: DeOtro?)
	local ajena = de ~= nil and de.ajena
	if not destellos() or lejos(pos) > 75 or (de and ajena and not meDa(de, pos)) or not puede(if ajena then 2 else CALMA) then
		return
	end
	poner(golpe, -0.12, 0.7, -1, color:Lerp(BLANCO, 0.8))
	task.delay(0.1, poner, golpe, 0, 0, 0, BLANCO, 0.16)
end

-- Luz, cielo y niebla del lugar donde estás. Los ataques grandes la oscurecen un momento y luego vuelve a ésta.
local function luzDe(c: Config.Clima): { [string]: any }
	return { ClockTime = c.hora, Brightness = c.brillo, Ambient = c.techado, OutdoorAmbient = c.afuera }
end
local function aireDe(c: Config.Clima): { [string]: any }
	return { Color = c.aire, Decay = c.lejania, Density = c.densidad, Haze = c.bruma }
end
local normal, normalAire = luzDe(Config.Climas.Ruinas), aireDe(Config.Climas.Ruinas)
local oscuro = false

-- Cielos pintados. Cada uno se arma una vez; el que toca se cuelga de Lighting.
local cielos: { [string]: Sky } = {}
local puesto: Sky? = nil
local function cieloDe(c: Config.Clima): Sky?
	local function cara(cual: string): string?
		return Imagenes.de(`Cielo{c.cielo}_{cual}`)
	end
	local clave = `{c.cielo} {c.giro}`
	local ft, bk, lf, rt, up, dn = cara("Ft"), cara("Bk"), cara("Lf"), cara("Rt"), cara("Up"), cara("Dn")
	if cielos[clave] or not (ft and bk and lf and rt and up and dn) then
		return cielos[clave]
	end
	local s = Instance.new("Sky")
	s.Name = "Cielo" .. c.cielo
	s.SkyboxFt, s.SkyboxBk, s.SkyboxLf, s.SkyboxRt, s.SkyboxUp, s.SkyboxDn = ft, bk, lf, rt, up, dn
	s.SkyboxOrientation = c.giro
	s.StarCount = 0 -- ya van pintadas
	local astro = c.astro and Imagenes.de(c.astro)
	s.CelestialBodiesShown = astro ~= nil
	if astro then
		s.SunTextureId, s.MoonTextureId = astro, astro
		s.SunAngularSize, s.MoonAngularSize = c.tamAstro or 16, c.tamAstro or 16
	end
	cielos[clave] = s
	return s
end
-- Va bajando el cielo de un clima, para que no salga en negro al llegar.
local traidos: { [Sky]: boolean } = {}
local function bajar(s: Sky)
	pcall(function()
		ContentProvider:PreloadAsync({ s })
	end)
	traidos[s] = true
end
local encargados: { [string]: boolean } = {}
function Cine.traer(clima: string)
	local s = not encargados[clima] and cieloDe(Config.Climas[clima])
	if s and not traidos[s] then
		encargados[clima] = true
		bajar(s)
	end
end
-- Los del mapa se piden al último, de uno en uno. Los de lugares apartados, hasta que te acercas a su entrada (Paisaje); en las pantallas táctiles,
-- que son las que tienen poca memoria, también los de las zonas del mapa: cada cielo son seis dibujos grandes.
local function traerLosDelMapa()
	local aparte = {}
	for _, z in Config.Aparte do
		aparte[z.clima] = true
		aparte[Config.Climas[z.clima].furia or ""] = true
	end
	for nombre in Config.Climas do
		if not aparte[nombre] and (nombre == Config.Pueblo.clima or not UserInputService.TouchEnabled) then
			Encargos.pide(Encargos.LEJOS, function()
				Cine.traer(nombre)
			end)
		end
	end
end
local function colgar(s: Sky)
	for _, x in Lighting:GetChildren() do
		if x:IsA("Sky") and x ~= s then
			x.Parent = nil
		end
	end
	s.Parent = Lighting
end

function Cine.clima(c: Config.Clima, t: number)
	local s, antes = cieloDe(c), puesto
	local cambia = s ~= nil and s ~= antes
	puesto = s or antes
	local espera = s ~= nil and cambia and antes ~= nil and not traidos[s] -- todavía no baja: sigue el de antes, que es mejor que uno negro
	if s and t == 0 and not espera then
		colgar(s)
	end
	normal, normalAire = luzDe(c), aireDe(c)
	if not oscuro then
		animar(Lighting, t, normal)
		local aire = Lighting:FindFirstChildOfClass("Atmosphere")
		if aire then
			animar(aire, t, normalAire)
		end
	end
	local function parpadear() -- el cielo cambia detrás de un parpadeo oscuro
		animar(tono, 0.25, { TintColor = PENUMBRA })
		task.delay(0.25, function()
			if s and puesto == s then
				colgar(s)
				animar(tono, math.max(t, 0.5), { TintColor = c.tinte })
			end
		end)
	end
	if s and cambia and t > 0 and traidos[s] then
		parpadear()
		return
	end
	animar(tono, t, { TintColor = c.tinte })
	if s and espera then
		task.spawn(function()
			bajar(s)
			if puesto == s then
				parpadear()
			end
		end)
	end
end

-- Se hace de noche mientras dura un ataque grande: se apaga el sol, no las luces, así los rayos y el fuego resaltan. La de un ataque de
-- otro no interrumpe la que ya hay ni llega dos veces seguidas: si no, amanecería y anochecería sin parar.
local turnoAmbiente, amanecio = 0, -10
function Cine.oscurecer(pos: Vector3, color: Color3, dura: number, ajena: boolean?)
	if ajena then
		if oscuro or os.clock() - amanecio < 4 or deMi(pos) > NOCHE_CAE then
			return
		end
	elseif lejos(pos) > 130 then
		return
	end
	oscuro = true
	turnoAmbiente += 1
	local turno = turnoAmbiente
	local sombra = color:Lerp(NEGRO, 0.28) -- oscuro, pero se sigue viendo a los rivales y los avisos
	animar(Lighting, 0.25, { ClockTime = 23.9, Brightness = 1.4, Ambient = sombra, OutdoorAmbient = sombra })
	poner(ambiente, 0, 0.1, 0.12, color:Lerp(BLANCO, 0.6), 0.25)
	local aire = Lighting:FindFirstChildOfClass("Atmosphere")
	if aire then -- lo lejano se pierde en la penumbra: el ataque se queda solo en escena
		animar(aire, 0.25, { Color = color:Lerp(NEGRO, 0.7), Decay = color:Lerp(NEGRO, 0.85), Density = math.max(normalAire.Density, 0.42), Haze = 3 })
	end
	task.delay(dura, function()
		if turno == turnoAmbiente then
			oscuro, amanecio = false, os.clock()
			animar(Lighting, 0.6, normal)
			poner(ambiente, 0, 0, 0, BLANCO, 0.5)
			if aire then
				animar(aire, 0.6, normalAire)
			end
		end
	end)
end

local velo = Piezas.marco(gui, UDim2.fromScale(1, 1), UDim2.new(), BLANCO, 1)
velo.ZIndex = 9
-- Pantallazo de color que se apaga solo; siempre deja ver la pelea. El de un ataque de otro (`de`, que cae en `donde`) apenas se nota.
local viajando = false
function Cine.fogonazo(color: Color3, t: number, de: DeOtro?, donde: Vector3?)
	local ajena = de ~= nil and de.ajena
	if viajando or (de and ajena and (not donde or not meDa(de, donde))) or not puede(if ajena then 1.5 else CALMA) then
		return
	end
	velo.BackgroundColor3 = color
	velo.BackgroundTransparency = 1 - (if destellos() then 0.45 else 0.2) * (if ajena then 0.4 else 1)
	animar(velo, t, { BackgroundTransparency = 1 })
end

-- El blanco que tapa un cambio de toma en una escena: ése sí cubre todo, una sola vez.
function Cine.corte(t: number)
	ultimoGolpe = os.clock()
	velo.BackgroundColor3, velo.BackgroundTransparency = BLANCO, if destellos() then 0 else 0.5
	animar(velo, t, { BackgroundTransparency = 1 })
end

-- Viaje a otro lugar: la pantalla se llena de color en `tarda` segundos y se aclara cuando ya estás del otro lado.
function Cine.viajar(color: Color3, tarda: number, alLlegar: (() -> ())?)
	local c = yo.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart")
	local desde = if raiz and raiz:IsA("BasePart") then raiz.Position else nil
	-- ¿sigue donde estaba?
	local function aqui(): boolean
		return desde ~= nil and raiz ~= nil and raiz:IsA("BasePart") and raiz.Parent ~= nil and (raiz.Position - desde).Magnitude < 300
	end
	viajando = true
	velo.BackgroundColor3, velo.BackgroundTransparency = color, 1
	animar(velo, tarda, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(tarda, function()
		local hasta = os.clock() + 2.5 -- con mala conexión tarda, pero nadie se queda a ciegas
		while os.clock() < hasta and aqui() do
			task.wait()
		end
		task.wait(0.3) -- lo que tarda en cambiar el cielo
		viajando = false
		if alLlegar then
			alLlegar()
		end
		animar(velo, 0.9, { BackgroundTransparency = 1 })
	end)
end
function Cine.viajando(): boolean
	return viajando
end

-- ===== Líneas de velocidad en los bordes =====
local lineas: { Frame } = {}
for i = 1, 26 do
	local f = Piezas.marco(gui, UDim2.new(), UDim2.new(), BLANCO)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new(0.15, 1) -- se afinan hacia el centro
	g.Parent = f
	lineas[i] = f
end
local lineasHasta, lineasCambio, lineasColor = 0, 0, BLANCO
function Cine.lineas(color: Color3, dura: number)
	if destellos() and not quieta() then
		lineasColor = color
		lineasHasta = math.max(lineasHasta, os.clock() + dura)
	end
end
local function moverLineas(ahora: number)
	local activas = ahora < lineasHasta
	if not activas then
		if lineas[1].Visible then
			for _, f in lineas do
				f.Visible = false
			end
		end
		return
	elseif ahora < lineasCambio then
		return
	end
	lineasCambio = ahora + 0.05
	local v = pantalla()
	for i, f in lineas do
		local a = (i + azar:NextNumber(-0.4, 0.4)) / #lineas * math.pi * 2
		local k = azar:NextNumber(0.86, 1.12)
		local dx, dy = math.cos(a) * v.X / 2 * k, math.sin(a) * v.Y / 2 * k
		f.Position = UDim2.fromOffset(v.X / 2 + dx, v.Y / 2 + dy)
		f.Size = UDim2.fromOffset(v.Y * azar:NextNumber(0.16, 0.36), azar:NextNumber(1.5, 6))
		f.Rotation = math.deg(math.atan2(-dy, -dx))
		f.BackgroundColor3 = if i % 3 == 0 then lineasColor else BLANCO
		f.Visible = true
	end
end

-- ===== Zoom =====
local zoom, zoomMeta = 0, 0
local ABIERTA = 13 -- grados de más mientras hay un gigante en pantalla (ver Cine.enfoca): si no, se le corta la cabeza
-- Sólo para quien ataca: la cámara se acerca mientras carga (menos en el más fuerte: ahí se abre) y al soltar da un tirón hacia atrás.
function Cine.cargar(propio: boolean, color: Color3, retraso: number, fuerte: boolean)
	if not propio or quieta() then
		return
	end
	if retraso > 0.3 and not fuerte then
		zoomMeta = -4
	end
	task.delay(retraso, function()
		zoomMeta = 0
		zoom = math.max(zoom, if fuerte then ABIERTA + 5 else 5)
		if fuerte then
			Cine.lineas(color, 0.35)
		end
	end)
end

-- Un tirón corto que se acomoda solo: positivo abre la vista (rapidez), negativo la acerca (un golpe que pesa).
function Cine.tiron(grados: number)
	if math.abs(grados) > math.abs(zoom) and not quieta() then
		zoom = grados
	end
end

-- ===== Mirada =====
-- En su ataque más fuerte, la cámara de quien ataca voltea un poco hacia donde cae y se abre, para que se vea entero, y luego regresa sola.
-- La cámara de Roblox lee cada cuadro hacia dónde estaba viendo: por eso el giro se quita antes de que ella se mueva y se vuelve a
-- poner después; si no, se iría sumando.
local miraA: Vector3?, miraHasta = nil, 0
local miraX, miraY = 0, 0
local derecha: CFrame? = nil
function Cine.enfoca(propio: boolean, punto: Vector3, dura: number)
	if propio and destellos() and not quieta() then
		miraA, miraHasta = punto, os.clock() + dura
	end
end
local function enderezar()
	local cam = workspace.CurrentCamera
	if derecha and cam and cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CFrame = derecha
	end
	derecha = nil
end
local function voltear(cam: Camera, dt: number)
	local x, y = 0, 0
	if miraA and os.clock() < miraHasta then
		local l = cam.CFrame:PointToObjectSpace(miraA)
		if l.Z < -4 then
			x = math.clamp(math.atan2(l.Y, -l.Z) * 0.8, -0.14, 0.27)
			y = math.clamp(math.atan2(-l.X, -l.Z) * 0.6, -0.2, 0.2)
		end
	else
		miraA = nil
	end
	local f = 1 - math.exp(-(if miraA then 7 else 4.5) * dt)
	miraX += (x - miraX) * f
	miraY += (y - miraY) * f
	if math.abs(miraX) + math.abs(miraY) < 0.002 then
		miraX, miraY = 0, 0
		return
	end
	derecha = cam.CFrame
	cam.CFrame *= CFrame.Angles(miraX, miraY, 0)
end

-- ===== Cámara dirigida =====
local director: ((number) -> (CFrame, number))? = nil
local directorDesde = 0
local function dirigir(f: (number) -> (CFrame, number))
	director, directorDesde = f, os.clock()
	-- Quien juega en primera persona no se dibuja a sí mismo. Si la cámara sigue a una pieza y no a la persona, Roblox lo vuelve a dibujar.
	local cam, c = workspace.CurrentCamera, yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if cam and r and r:IsA("BasePart") then
		cam.CameraSubject = r
	end
end
function Cine.dirigiendo(): boolean
	return director ~= nil
end

local barras: { Frame } = {}
for i = 0, 1 do
	local b = Piezas.marco(gui, UDim2.fromScale(1, 0), UDim2.fromScale(0, i), NEGRO)
	b.AnchorPoint = Vector2.new(0, i)
	b.ZIndex = 6
	barras[i + 1] = b
end
local function formato(si: boolean)
	for _, b in barras do
		animar(b, 0.4, { Size = UDim2.fromScale(1, if si then 0.1 else 0) })
	end
	-- el nombre y la vida de los enemigos no salen en la escena
	local enemigos = workspace:FindFirstChild("Enemigos")
	for _, x in (if enemigos then enemigos:GetDescendants() else {}) :: { Instance } do
		if x:IsA("BillboardGui") then
			x.Enabled = not si
		end
	end
end

function Cine.soltar()
	formato(false)
	if not director then
		return
	end
	director = nil
	local cam = workspace.CurrentCamera
	local c = yo.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		if h and h.Health > 0 then -- de un cuerpo caído la cámara seguiría la cabeza
			cam.CameraSubject = h
		end
	end
end

-- Las paredes no tapan la toma: si hay una en medio, la cámara se acerca.
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include
local function toma(desde: Vector3, mira: Vector3): CFrame
	local mapa = workspace:FindFirstChild("Mapa")
	if mapa then
		rayos.FilterDescendantsInstances = { mapa, workspace:FindFirstChild("Lomas") or mapa }
		local choque = workspace:Raycast(mira, desde - mira, rayos)
		if choque then
			desde = choque.Position + (mira - choque.Position).Unit * 0.8
		end
	end
	return CFrame.lookAt(desde, mira)
end
local function suave(f: number): number
	f = math.clamp(f, 0, 1)
	return f * f * (3 - 2 * f)
end

-- Mientras se jala: plano general y luego, muy de cerca, las manos en la empuñadura.
function Cine.jalar(piedra: BasePart, agarre: Vector3, ancha: boolean?)
	local frente, lado = -piedra.CFrame.LookVector, piedra.CFrame.RightVector
	local lejos = if piedra:GetAttribute("Respaldo") then 10.2 else 12.5 -- (la del Tridente: sin salirse de su cueva)
	formato(true)
	dirigir(function(t)
		if t < 1.3 then
			local k = suave(t / 1.3)
			return toma(agarre + frente * (lejos - k * (lejos - 9.5)) + lado * (k * 2 - 3) - ARRIBA * (2.6 - k), agarre + ARRIBA * 0.6), 66
		end
		local avance = Piezas.num("Jalon")
		local s = t - 1.3
		if ancha then -- no tapa la cara de quien la jala
			local medio = piedra.Position + ARRIBA * (piedra.Size.Y / 2 + 2.2)
			local desde = medio + frente * (8.4 - avance * 1.2) + lado * (3.4 + math.sin(s * 0.7) * 0.6) + ARRIBA * (avance * 0.3)
			return toma(desde, medio + ARRIBA * 0.8), 60 - avance * 10
		end
		local desde = agarre + frente * (4.6 - avance * 1.1) + lado * (2.4 + math.sin(s * 0.7) * 0.5) - ARRIBA * (1.9 - avance * 0.5)
		return toma(desde, agarre + ARRIBA * 0.35), 60 - avance * 12
	end)
end

-- Cuando por fin sale: cuatro tomas. El 3D (rayo, piedras, luz) lo dibuja Escenas con estos mismos tiempos.
Cine.Tiempos = { Espalda = 1.6, Rayo = 3.2, Cerca = 5, Fin = 8.6 }
local T = Cine.Tiempos
function Cine.sacar(piedra: BasePart, alTerminar: () -> ())
	local frente, lado = -piedra.CFrame.LookVector, piedra.CFrame.RightVector
	local pie = piedra.Position + ARRIBA * piedra.Size.Y / 2 -- donde pisa
	local cara = pie + ARRIBA * 4.7
	local cueva = piedra:GetAttribute("Respaldo") == true -- un cuarto chico, con algo alto a la espalda
	local sube, gira, hondo = if cueva then 5.2 else 7.2, if cueva then 20 else 30, if cueva then 0.8 else 1
	formato(true)
	dirigir(function(t)
		if t < T.Espalda then -- de frente: la cámara sube desde el suelo siguiendo la hoja hasta la punta
			local k = suave(t / T.Espalda)
			return toma(pie + frente * (8.6 - k * 0.8) + lado * (1.8 - k * 2.6) + ARRIBA * (k * sube - 1.2), pie + ARRIBA * (5 + k * 3.6)), 68 - k * 6
		elseif t < T.Rayo then -- por la espalda y desde abajo: la silueta con el arma en alto, mientras se junta la tormenta
			local k = suave((t - T.Espalda) / (T.Rayo - T.Espalda))
			if cueva then -- por encima del respaldo: la silueta contra la luz de la entrada
				return toma(pie - frente * (5.7 + k * 0.2) - lado * (2.8 - k * 1.8) + ARRIBA * (4.4 - k * 0.6), pie + ARRIBA * (8.6 + k * 0.6)), 90
			end
			return toma(pie - frente * (5.4 + k * 0.7) - lado * (3.4 - k * 2.4) + ARRIBA * (1.6 + k * 1.2), pie + ARRIBA * (6 + k * 0.6)), 90
		elseif t < T.Cerca then -- el rayo cae sobre la hoja
			local k = suave((t - T.Rayo) / (T.Cerca - T.Rayo))
			return toma(pie + frente * (12.5 - k * 2) * hondo + lado * (5 - k * 2) * hondo + ARRIBA * 0.4, pie + ARRIBA * (7.4 - k)), 82 - k * 12
		end
		local k = suave((t - T.Cerca) / (T.Fin - T.Cerca)) -- con el arma entera y acercándose a la cara; a la izquierda queda el nombre
		local a = math.rad(gira - (gira + 12) * k)
		local dir, lejos = frente * math.cos(a) + lado * math.sin(a), 11.5 - 4 * k
		return toma(pie + dir * lejos + ARRIBA * (3.2 + k * 0.4), cara + ARRIBA * (2.1 - 1.8 * k) + dir:Cross(ARRIBA) * lejos * 0.25), 54 - k * 2
	end)
	task.delay(T.Fin, function()
		Cine.soltar()
		alTerminar()
	end)
end

-- La que tiene guarda despierta: se arranca sola, abre el ojo, te mira y sale volando. `hoja`: el arma que mueve Escenas.
Cine.Huida = { Ojo = 1.15, Salta = 2.55 }
function Cine.huye(piedra: BasePart, hoja: BasePart, dura: number)
	local frente, lado = -piedra.CFrame.LookVector, piedra.CFrame.RightVector
	local pie = piedra.Position + ARRIBA * piedra.Size.Y / 2
	local H = Cine.Huida
	formato(true)
	dirigir(function(t)
		local mira = hoja.Position
		if t < H.Ojo then -- desde abajo, mientras sale
			local k = suave(t / H.Ojo)
			return toma(pie + frente * (8.4 - k * 1.2) + lado * (3 - k * 1.4) + ARRIBA * (0.5 + k), mira - ARRIBA * (1.6 - k)), 70 - k * 6
		elseif t < H.Salta then -- muy de cerca: el ojo
			local k = suave((t - H.Ojo) / (H.Salta - H.Ojo))
			return toma(mira - ARRIBA * 1.5 + frente * (4.6 - k * 1.5) + lado * (0.7 - k * 0.7), mira - ARRIBA * 1.1), 58 - k * 14
		end
		local k = suave((t - H.Salta) / (dura - H.Salta)) -- y se va por el techo roto
		return toma(pie + frente * (7.4 + k) + ARRIBA * 0.6, pie + ARRIBA * math.min(mira.Y - pie.Y, 5 + k * 22)), 84
	end)
end

-- Acabas de entrar con un jefe: la cortina se cierra a tu espalda y, de un corte, él despierta. Termina detrás de ti, viéndolo de frente.
Cine.Puerta = 1 -- lo que dura la primera toma
function Cine.entrada(c: Config.Cortina, jefe: BasePart, alTerminar: () -> ())
	local personaje = yo.Character
	local r = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if not (r and r:IsA("BasePart")) then
		return
	end
	local dura = Config.Cortina.Escena
	local puerta, lado = c.en + c.adentro * (c.radio or 0), c.adentro:Cross(ARRIBA)
	local lejos = math.clamp(c.alto * 0.95, 20, 32)
	local ultima = jefe.Position -- (por si desaparece a media escena)
	formato(true)
	dirigir(function(t)
		if t < Cine.Puerta then -- desde adentro y bajito
			local k = suave(t / Cine.Puerta)
			return toma(puerta + c.adentro * (lejos - k * 3) + lado * (6.5 - k * 2.5) + ARRIBA * (3.2 + k * 1.6), puerta + ARRIBA * c.alto * (0.3 + 0.1 * k)), 72 - k * 5
		end
		ultima = if jefe.Parent then jefe.Position else ultima
		local alto = jefe.Size.Y
		local hacia = (r.Position - ultima) * Vector3.new(1, 0, 1)
		hacia = if hacia.Magnitude > 1 then hacia.Unit else c.adentro
		local k = suave((t - Cine.Puerta) / (dura - Cine.Puerta))
		local el = toma(ultima + hacia * alto * (1.22 - 0.2 * k) + hacia:Cross(ARRIBA) * alto * (0.34 - 0.24 * k) - ARRIBA * alto * 0.32, ultima + ARRIBA * alto * 0.08)
		local v = suave((t - dura + 0.4) / 0.4)
		if v <= 0 then
			return el, 70 - k * 6
		end
		return el:Lerp(toma(r.Position + hacia * 12.5 + ARRIBA * 6, ultima), v), 64 + 6 * v
	end)
	task.delay(dura, function()
		Cine.soltar()
		alTerminar()
	end)
end

-- Llegas por primera vez a un lugar y al fondo hay algo enorme: la cámara empieza junto a su cara y se aleja hasta quedar detrás de ti.
-- Contesta si hubo escena (con «Reducir movimiento», no).
function Cine.llegada(cara: Vector3, alTerminar: () -> ()): boolean
	local personaje = yo.Character
	local r = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if quieta() or director or not (r and r:IsA("BasePart")) then
		return false
	end
	local cerca, vuelve = 1.8, 2.4
	formato(true)
	dirigir(function(t)
		local hacia = (r.Position - cara) * Vector3.new(1, 0, 1)
		hacia = if hacia.Magnitude > 1 then hacia.Unit else Vector3.zAxis
		local junto = cara + hacia * (27 + 5 * suave(t / cerca)) + hacia:Cross(ARRIBA) * 10 - ARRIBA * 8
		local k = suave((t - cerca) / vuelve)
		local donde = junto:Lerp(r.Position + hacia * 12.5 + ARRIBA * 6, k) + ARRIBA * math.sin(k * math.pi) * 14
		return CFrame.lookAt(donde, cara:Lerp(r.Position + ARRIBA * 2, suave(k * 2.2 - 1.2))), 60 + 10 * k
	end)
	task.delay(cerca + vuelve + 0.1, function()
		Cine.soltar()
		alTerminar()
	end)
	return true
end

-- ===== Letreros =====
local function letrero(t: string, alto: number, x: number, y: number, ancho: number, pixeles: boolean): TextLabel
	local l = Piezas.texto(gui, t, UDim2.fromScale(ancho, alto), UDim2.fromScale(x, y), true)
	l.ZIndex = 8
	l.TextStrokeTransparency, l.TextTransparency = 0, 1
	if pixeles then
		l.Font = Enum.Font.Arcade
		Piezas.contorno(l, math.max(1, alto * pantalla().Y * 0.05)).Transparency = 1
	end
	return l
end
local function quitar(g: GuiObject, t: number)
	if g:IsA("TextLabel") then
		animar(g, t, { TextTransparency = 1, TextStrokeTransparency = 1 })
		local orilla = g:FindFirstChildOfClass("UIStroke")
		if orilla then
			animar(orilla, t, { Transparency = 1 })
		end
	elseif g:IsA("ImageLabel") then
		animar(g, t, { ImageTransparency = 1 })
	else
		animar(g, t, { BackgroundTransparency = 1 })
	end
	task.delay(t + 0.05, g.Destroy, g)
end

-- Tarjeta con el nombre del arma: entra desde la izquierda.
function Cine.tarjeta(arriba: string, nombre: string, abajo: string, color: Color3, dura: number, dibujo: string?)
	local cosas: { GuiObject } = {}
	local x = 0.05
	if dibujo then -- cuadrado, a la izquierda de las letras: más arriba taparía el botón del menú
		local lado = 0.21
		local d = Piezas.dibujo(gui, dibujo, "", UDim2.fromScale(lado, lado), UDim2.fromScale(-0.2, 0.545))
		d.SizeConstraint, d.ZIndex = Enum.SizeConstraint.RelativeYY, 8
		animar(d, 0.45, { Position = UDim2.fromScale(x, 0.545) }, Enum.EasingStyle.Back)
		table.insert(cosas, d)
		local p = pantalla()
		x += lado * p.Y / math.max(p.X, 1) + 0.012
	end
	for i, q in { { arriba, 0.042, 0.52, BLANCO }, { nombre, 0.125, 0.57, color }, { abajo, 0.055, 0.725, color:Lerp(BLANCO, 0.45) } } :: { { any } } do
		local l = letrero(q[1], q[2], x - 0.1, q[3], 0.5, i < 3)
		l.TextColor3 = q[4]
		task.delay(i * 0.09, function()
			animar(l, 0.45, { Position = UDim2.fromScale(x, q[3]), TextTransparency = 0 }, Enum.EasingStyle.Quint)
			local orilla = l:FindFirstChildOfClass("UIStroke")
			if orilla then
				animar(orilla, 0.45, { Transparency = 0 }, Enum.EasingStyle.Quint)
			end
		end)
		table.insert(cosas, l)
	end
	local raya = Piezas.marco(gui, UDim2.fromScale(0, 0.006), UDim2.fromScale(x, 0.708), color)
	raya.ZIndex = 8
	animar(raya, 0.6, { Size = UDim2.fromScale(0.42, 0.006) }, Enum.EasingStyle.Quint)
	table.insert(cosas, raya)
	task.delay(dura, function()
		for _, g in cosas do
			quitar(g, 0.4)
		end
	end)
end

-- Al morir, el mundo se queda sin color hasta que vuelves a aparecer.
function Cine.derrota()
	poner(luto, -0.05, 0.15, -0.85, Color3.fromRGB(225, 225, 240), 0.8)
	zoomMeta = if quieta() then 0 else -10
end
function Cine.revivir()
	TweenService:Create(luto, TweenInfo.new(0.5), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = BLANCO }):Play()
	zoomMeta = 0
	Cine.soltar()
end

function Cine.iniciar()
	traerLosDelMapa()
	-- después de la cámara normal de Roblox y antes del temblor
	RunService:BindToRenderStep("Cine", Enum.RenderPriority.Camera.Value + 1, function(dt)
		moverLineas(os.clock())
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local f = director
		if f then
			local cf, campo = f(os.clock() - directorDesde)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = cf
			cam.Focus = cf * CFrame.new(0, 0, -10)
			cam.FieldOfView = campo
			local c = yo.Character -- por si la cámara de Roblox alcanzó a esconder el cuerpo en este cuadro
			for _, p in (if c then c:GetDescendants() else {}) :: { Instance } do
				if p:IsA("BasePart") or p:IsA("Decal") then
					p.LocalTransparencyModifier = 0
				end
			end
		elseif zoom ~= 0 or zoomMeta ~= 0 or miraA then
			local meta = if miraA and os.clock() < miraHasta then ABIERTA else zoomMeta
			zoom += (meta - zoom) * (1 - math.exp(-(if zoom > meta then 5 else 9) * dt)) -- se abre rápido y se cierra despacio
			if meta == 0 and math.abs(zoom) < 0.05 then
				zoom = 0
			end
			cam.FieldOfView = 70 + zoom
		end
		if not f then
			voltear(cam, dt)
		end
	end)
	RunService:BindToRenderStep("CineAntes", Enum.RenderPriority.Camera.Value - 1, enderezar)
end

return Cine
