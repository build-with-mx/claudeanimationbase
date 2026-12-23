--!strict
-- Cámara y pantalla de cine: golpes en blanco y negro, líneas de velocidad, zoom, tarjetas con nombre
-- y las tomas de la escena de sacar un arma escondida. Con «Destellos fuertes» apagado casi todo se suaviza.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local animar, azar, destellos = Dibujo.animar, Dibujo.azar, Dibujo.destellos
local BLANCO, NEGRO = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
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

-- «Cuadro de impacto»: dos cuadros en alto contraste cuando algo pega muy fuerte cerca. Nunca más de dos por segundo.
local ultimo = -1
function Cine.impacto(pos: Vector3, color: Color3)
	if not destellos() or lejos(pos) > 75 or os.clock() - ultimo < 0.5 then
		return
	end
	ultimo = os.clock()
	poner(golpe, 0.18, 1.3, -1, BLANCO)
	task.delay(0.05, function()
		poner(golpe, -0.12, 0.9, -1, color:Lerp(BLANCO, 0.35))
	end)
	task.delay(0.1, poner, golpe, 0, 0, 0, BLANCO, 0.16)
end

-- Luz, cielo y niebla del lugar donde estás. Los ataques grandes la oscurecen un momento y luego vuelve a ésta.
local function luzDe(c: Config.Clima): { [string]: any }
	return { ClockTime = c.hora, Brightness = c.brillo, Ambient = c.techado, OutdoorAmbient = c.afuera }
end
local normal = luzDe(Config.Climas.Ruinas)
local oscuro = false
function Cine.clima(c: Config.Clima, t: number)
	normal = luzDe(c)
	if not oscuro then
		animar(Lighting, t, normal)
	end
	local aire = Lighting:FindFirstChildOfClass("Atmosphere")
	if aire then
		animar(aire, t, { Color = c.aire, Decay = c.lejania, Density = c.densidad, Haze = c.bruma })
	end
	animar(tono, t, { TintColor = c.tinte })
end

-- Se hace de noche mientras dura un ataque grande: se apaga el sol, no las luces, así los rayos y el fuego resaltan.
local turnoAmbiente = 0
function Cine.oscurecer(pos: Vector3, color: Color3, dura: number)
	if lejos(pos) > 130 then
		return
	end
	oscuro = true
	turnoAmbiente += 1
	local turno = turnoAmbiente
	local sombra = color:Lerp(NEGRO, 0.5) -- oscuro, pero se sigue viendo a los rivales
	animar(Lighting, 0.25, { ClockTime = 23.9, Brightness = 0.8, Ambient = sombra, OutdoorAmbient = sombra })
	poner(ambiente, 0, 0.1, 0.12, color:Lerp(BLANCO, 0.6), 0.25)
	task.delay(dura, function()
		if turno == turnoAmbiente then
			oscuro = false
			animar(Lighting, 0.6, normal)
			poner(ambiente, 0, 0, 0, BLANCO, 0.5)
		end
	end)
end

local velo = Piezas.marco(gui, UDim2.fromScale(1, 1), UDim2.new(), BLANCO, 1)
velo.ZIndex = 9
-- Pantallazo de color que se apaga solo.
function Cine.fogonazo(color: Color3, t: number)
	velo.BackgroundColor3 = color
	velo.BackgroundTransparency = if destellos() then 0 else 0.65
	animar(velo, t, { BackgroundTransparency = 1 })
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
	if destellos() then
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
-- Sólo para quien ataca: la cámara se acerca mientras carga y se abre de golpe al soltar.
function Cine.cargar(propio: boolean, color: Color3, retraso: number, fuerte: boolean)
	if not propio then
		return
	end
	if retraso > 0.3 then
		zoomMeta = if fuerte then -9 else -4
	end
	task.delay(retraso, function()
		zoomMeta = 0
		zoom = if fuerte then 11 else 5
		if fuerte then
			Cine.lineas(color, 0.35)
		end
	end)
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
		rayos.FilterDescendantsInstances = { mapa }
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
function Cine.jalar(piedra: BasePart, agarre: Vector3)
	local frente, lado = -piedra.CFrame.LookVector, piedra.CFrame.RightVector
	formato(true)
	dirigir(function(t)
		if t < 1.3 then
			local k = suave(t / 1.3)
			return toma(agarre + frente * (12.5 - k * 3) + lado * (k * 2 - 3) - ARRIBA * (2.6 - k), agarre + ARRIBA * 0.6), 66
		end
		local avance = Piezas.num("Jalon")
		local s = t - 1.3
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
	formato(true)
	dirigir(function(t)
		if t < T.Espalda then -- de frente: la cámara sube desde el suelo siguiendo la hoja hasta la punta
			local k = suave(t / T.Espalda)
			return toma(pie + frente * (8.6 - k * 0.8) + lado * (1.8 - k * 2.6) + ARRIBA * (k * 7.2 - 1.2), pie + ARRIBA * (5 + k * 3.6)), 68 - k * 6
		elseif t < T.Rayo then -- por la espalda y desde abajo: la silueta con el arma en alto, mientras se junta la tormenta
			local k = suave((t - T.Espalda) / (T.Rayo - T.Espalda))
			return toma(pie - frente * (5.4 + k * 0.7) - lado * (3.4 - k * 2.4) + ARRIBA * (1.6 + k * 1.2), pie + ARRIBA * (6 + k * 0.6)), 90
		elseif t < T.Cerca then -- el rayo cae sobre la hoja
			local k = suave((t - T.Rayo) / (T.Cerca - T.Rayo))
			return toma(pie + frente * (12.5 - k * 2) + lado * (5 - k * 2) + ARRIBA * 0.4, pie + ARRIBA * (7.4 - k)), 82 - k * 12
		end
		local k = suave((t - T.Cerca) / (T.Fin - T.Cerca)) -- con el arma entera y acercándose a la cara; a la izquierda queda el nombre
		local a = math.rad(30 - 42 * k)
		local dir, lejos = frente * math.cos(a) + lado * math.sin(a), 11.5 - 4 * k
		return toma(pie + dir * lejos + ARRIBA * (3.2 + k * 0.4), cara + ARRIBA * (2.1 - 1.8 * k) + dir:Cross(ARRIBA) * lejos * 0.25), 54 - k * 2
	end)
	task.delay(T.Fin, function()
		Cine.soltar()
		alTerminar()
	end)
end

-- ===== Letreros =====
local function letrero(t: string, alto: number, x: number, y: number, ancho: number, izquierda: boolean?): TextLabel
	local l = Piezas.texto(gui, t, UDim2.fromScale(ancho, alto), UDim2.fromScale(x, y), izquierda)
	l.ZIndex = 8
	l.TextStrokeTransparency = 0.2
	l.TextTransparency = 1
	return l
end
local function quitar(g: GuiObject, t: number)
	if g:IsA("TextLabel") then
		animar(g, t, { TextTransparency = 1, TextStrokeTransparency = 1 })
	else
		animar(g, t, { BackgroundTransparency = 1 })
	end
	task.delay(t + 0.05, g.Destroy, g)
end

-- Tarjeta con el nombre del arma: entra desde la izquierda.
function Cine.tarjeta(arriba: string, nombre: string, abajo: string, color: Color3, dura: number)
	local cosas: { GuiObject } = {}
	for i, q in { { arriba, 0.042, 0.52, BLANCO }, { nombre, 0.125, 0.57, color }, { abajo, 0.055, 0.725, color:Lerp(BLANCO, 0.45) } } :: { { any } } do
		local l = letrero(q[1], q[2], -0.05, q[3], 0.5, true)
		l.TextColor3 = q[4]
		task.delay(i * 0.09, function()
			animar(l, 0.45, { Position = UDim2.fromScale(0.05, q[3]), TextTransparency = 0 }, Enum.EasingStyle.Quint)
		end)
		table.insert(cosas, l)
	end
	local raya = Piezas.marco(gui, UDim2.fromScale(0, 0.006), UDim2.fromScale(0.05, 0.708), color)
	raya.ZIndex = 8
	animar(raya, 0.6, { Size = UDim2.fromScale(0.42, 0.006) }, Enum.EasingStyle.Quint)
	table.insert(cosas, raya)
	task.delay(dura, function()
		for _, g in cosas do
			quitar(g, 0.4)
		end
	end)
end

-- Letrero que cae de golpe en el centro (venciste, te vencieron).
function Cine.grito(t: string, debajo: string, color: Color3, dura: number)
	local l = letrero(t, 0.2, 0.05, 0.2, 0.9)
	l.TextColor3 = color
	l.TextTransparency = 0
	l.Rotation = -4
	animar(l, 0.22, { Size = UDim2.fromScale(0.7, 0.115), Position = UDim2.fromScale(0.15, 0.24) }, Enum.EasingStyle.Back)
	local s = letrero(debajo, 0.045, 0.2, 0.365, 0.6)
	task.delay(0.2, function()
		animar(s, 0.25, { TextTransparency = 0 })
	end)
	task.delay(dura, function()
		quitar(l, 0.35)
		quitar(s, 0.35)
	end)
end

function Cine.victoria(nombre: string, meme: string, color: Color3)
	zoom = 9
	Cine.lineas(color, 0.6)
	Cine.grito("¡VENCISTE A " .. Piezas.mayusculas(nombre) .. "!", meme, color, 2.2)
end
-- Al morir, el mundo se queda sin color hasta que vuelves a aparecer.
function Cine.derrota(quien: string?)
	poner(luto, -0.05, 0.15, -0.85, Color3.fromRGB(225, 225, 240), 0.8)
	zoomMeta = -10
	Cine.grito(if quien then "TE VENCIÓ " .. Piezas.mayusculas(quien) else "CAÍSTE", "Vuelves al refugio en un momento…", Color3.fromRGB(255, 90, 80), 3)
end
function Cine.revivir()
	TweenService:Create(luto, TweenInfo.new(0.5), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = BLANCO }):Play()
	zoomMeta = 0
	Cine.soltar()
end

function Cine.iniciar()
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
		elseif zoom ~= 0 or zoomMeta ~= 0 then
			zoom += (zoomMeta - zoom) * (1 - math.exp(-9 * dt))
			if zoomMeta == 0 and math.abs(zoom) < 0.05 then
				zoom = 0
			end
			cam.FieldOfView = 70 + zoom
		end
	end)
end

return Cine
