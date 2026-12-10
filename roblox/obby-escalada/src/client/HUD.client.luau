-- Interfaz del jugador: etapa actual, cronómetro, aviso de checkpoint
-- y pantalla de victoria con botón para jugar de nuevo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("ObbyCompartido"):WaitForChild("Config"))
local eventos = ReplicatedStorage:WaitForChild("ObbyEventos")
local jugador = Players.LocalPlayer
local stats = jugador:WaitForChild("leaderstats")
local etapa = stats:WaitForChild("Etapa") :: IntValue
local victorias = stats:WaitForChild("Victorias") :: IntValue
local TOTAL = #Config.Etapas

local FUENTE = Enum.Font.FredokaOne

-- Lee un atributo numérico; si falta o no es número, usa `defecto`.
local function numero(valor: any, defecto: number): number
	return if type(valor) == "number" then valor else defecto
end

local function crear(clase: string, props: { [string]: any }, padre: Instance?): any
	local inst = Instance.new(clase)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = padre
	return inst
end

local function redondear(padre: Instance, radio: number)
	crear("UICorner", { CornerRadius = UDim.new(0, radio) }, padre)
end

local function formatoTiempo(segundos: number): string
	segundos = math.max(0, segundos)
	return string.format("%02d:%04.1f", segundos // 60, segundos % 60)
end

local gui = crear("ScreenGui", { Name = "ObbyHUD", ResetOnSpawn = false }, jugador:WaitForChild("PlayerGui"))

-- Escala automática: la interfaz está diseñada para una pantalla de ~1000x560;
-- en celulares y tablets se encoge para caber sin tapar el joystick ni el botón de saltar.
local escala = crear("UIScale", {}, gui)
local function ajustarEscala()
	local camara = workspace.CurrentCamera
	if not camara then
		return
	end
	local vista = camara.ViewportSize
	escala.Scale = math.clamp(math.min(vista.X / 1000, vista.Y / 560), 0.55, 1)
end
ajustarEscala()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(ajustarEscala)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)
end

-- Panel superior -------------------------------------------------------------
local panel = crear("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.fromOffset(340, 70),
	BackgroundColor3 = Color3.fromRGB(20, 22, 30),
	BackgroundTransparency = 0.3,
}, gui)
redondear(panel, 14)

local textoEtapa = crear("TextLabel", {
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1,
	Font = FUENTE,
	TextSize = 24,
	TextColor3 = Color3.new(1, 1, 1),
}, panel)

local textoTiempo = crear("TextLabel", {
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.Code,
	TextSize = 20,
	TextColor3 = Color3.fromRGB(255, 220, 90),
}, panel)

local function actualizarEtapa()
	local info = Config.Etapas[etapa.Value]
	local nombre = if info then info.nombre else ""
	textoEtapa.Text = string.format("Etapa %d/%d · %s", etapa.Value, TOTAL, nombre)
end
etapa.Changed:Connect(actualizarEtapa)
actualizarEtapa()

RunService.RenderStepped:Connect(function()
	local final = jugador:GetAttribute("TiempoFinal")
	if type(final) == "number" then
		textoTiempo.Text = "⏱ " .. formatoTiempo(final)
	else
		local inicio = numero(jugador:GetAttribute("Inicio"), workspace:GetServerTimeNow())
		textoTiempo.Text = "⏱ " .. formatoTiempo(workspace:GetServerTimeNow() - inicio)
	end
end)

-- Aviso al llegar a un checkpoint --------------------------------------------
local aviso = crear("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.3),
	Size = UDim2.fromOffset(600, 60),
	BackgroundTransparency = 1,
	Font = FUENTE,
	TextSize = 44,
	TextColor3 = Color3.fromRGB(120, 255, 160),
	TextStrokeTransparency = 0.4,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
}, gui)

local avisoTween: Tween? = nil
eventos:WaitForChild("NuevaEtapa").OnClientEvent:Connect(function(numero: number)
	local info = Config.Etapas[numero]
	aviso.Text = string.format("¡Checkpoint! Etapa %d: %s", numero, if info then info.nombre else "")
	aviso.TextTransparency = 0
	aviso.TextStrokeTransparency = 0.4
	aviso.Size = UDim2.fromOffset(700, 70)
	if avisoTween then
		avisoTween:Cancel()
	end
	local t = TweenService:Create(aviso, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Size = UDim2.fromOffset(600, 60),
	})
	avisoTween = t
	t:Play()
end)

-- Pantalla de victoria -------------------------------------------------------
local victoria = crear("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(380, 230),
	BackgroundColor3 = Color3.fromRGB(25, 25, 40),
	BackgroundTransparency = 0.1,
	Visible = false,
}, gui)
redondear(victoria, 18)
crear("UIStroke", { Color = Color3.fromRGB(255, 205, 50), Thickness = 3 }, victoria)

crear("TextLabel", {
	Position = UDim2.fromOffset(0, 18),
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundTransparency = 1,
	Font = FUENTE,
	TextSize = 38,
	TextColor3 = Color3.fromRGB(255, 205, 50),
	Text = "¡Llegaste a la cima!",
}, victoria)

local resultado = crear("TextLabel", {
	Position = UDim2.fromOffset(0, 72),
	Size = UDim2.new(1, 0, 0, 60),
	BackgroundTransparency = 1,
	Font = FUENTE,
	TextSize = 22,
	TextColor3 = Color3.new(1, 1, 1),
}, victoria)

local boton = crear("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 150),
	Size = UDim2.fromOffset(220, 52),
	BackgroundColor3 = Color3.fromRGB(80, 200, 120),
	Font = FUENTE,
	TextSize = 26,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "Jugar de nuevo",
}, victoria)
redondear(boton, 12)

local function actualizarVictoria()
	local gano = jugador:GetAttribute("Ganado") == true
	victoria.Visible = gano
	if gano then
		resultado.Text = string.format(
			"Tiempo: %s\nVictorias: %d",
			formatoTiempo(numero(jugador:GetAttribute("TiempoFinal"), 0)),
			victorias.Value
		)
	end
end
jugador:GetAttributeChangedSignal("Ganado"):Connect(actualizarVictoria)
victorias.Changed:Connect(actualizarVictoria)
actualizarVictoria()

boton.Activated:Connect(function()
	victoria.Visible = false
	eventos:WaitForChild("Reiniciar"):FireServer()
end)
