--!strict
-- Lo primero que se ve: la portada del juego mientras llega el mundo. Va en ReplicatedFirst, que Roblox manda antes que todo lo demás; por eso
-- no pide ningún otro módulo. Cuánto falta se lo dice el cliente (client/Carga) con el atributo «Carga» del jugador, de 0 a 1. Si algo se
-- atora, a los pocos segundos se puede tocar para entrar, y al final se abre sola: nadie se queda viendo la portada.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Segundos: lo menos que se ve; y, desde que ya llegó el juego, cuándo se puede tocar para entrar y cuándo se abre aunque falte algo.
local MINIMO, TOCAR, TOPE = 1.6, 5, 18
local NUNCA = 60 -- y pase lo que pase, a estos segundos de haberse puesto se quita
local TIRAS = 14 -- al abrirse se parte en tiras, como una reja: unas suben y otras bajan
local TINTA, NOCHE, HUECO = Color3.fromRGB(24, 14, 34), Color3.fromRGB(16, 16, 40), Color3.fromRGB(44, 36, 72)
local LUZ, ORO, COBRE = Color3.fromRGB(255, 244, 176), Color3.fromRGB(248, 203, 74), Color3.fromRGB(206, 122, 40)
local BLANCO, TURQUESA = Color3.new(1, 1, 1), Color3.fromRGB(98, 232, 216)
local PASOS: { { desde: number, dice: string } } = {
	{ desde = 0, dice = "Buscando el camino" },
	{ desde = 0.25, dice = "Levantando las ruinas" },
	{ desde = 0.6, dice = "Encendiendo antorchas" },
	{ desde = 0.9, dice = "Afilando tu espada" },
}
local CONSEJOS = {
	"Pega 4 veces seguidas: el último golpe es un remate.",
	"Esquiva justo antes de que te peguen y tu siguiente golpe será un remate.",
	"Las armas y los poderes suben de nivel usándolos.",
	"Si tu daño sale con una flecha verde, tu reliquia le gana a la suya.",
	"El poder se cambia en el altar del refugio; las mejoras se hacen en la forja.",
	"Quien más daño le hace a un jefe saca los mejores premios.",
	"Fija la mirada para moverte de lado sin perder de vista al enemigo.",
	"En la zona roja hay otros cazadores: ahí sí se pelea entre jugadores.",
	"Hay tres armas clavadas en las ruinas, esperando a alguien digno.",
	"Cada jefe guarda una runa que nadie más suelta.",
}

local yo = Players.LocalPlayer
local pantallas = yo:WaitForChild("PlayerGui")
local azar = Random.new()

local g = Instance.new("ScreenGui")
g.Name = "Carga"
g.IgnoreGuiInset = true
g.ScreenInsets = Enum.ScreenInsets.None
g.DisplayOrder = 1000
g.ResetOnSpawn = false
g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function marco(padre: Instance, color: Color3, z: number, transparencia: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.ZIndex = color, transparencia or 0, 0, z
	f.Parent = padre
	return f
end
local function letra(texto: string, fuente: Enum.Font, color: Color3, z: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font, l.Text, l.TextColor3, l.ZIndex = fuente, texto, color, z
	l.TextStrokeColor3, l.TextStrokeTransparency = TINTA, 0
	l.Parent = g
	return l
end
local function dibujo(padre: Instance, id: string, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.BorderSizePixel = 1, 0
	i.Image, i.ResampleMode, i.ZIndex = id, Enum.ResamplerMode.Pixelated, z
	i.Parent = padre
	return i
end

-- Un botón de lado a lado: lo que se toque aquí no llega al juego.
local todo = Instance.new("TextButton")
todo.Name = "Todo"
todo.AutoButtonColor, todo.BorderSizePixel, todo.Text = false, 0, ""
todo.BackgroundColor3, todo.Size = NOCHE, UDim2.fromScale(1, 1)
todo.Parent = g

-- Los números de sus dos imágenes los deja aquí el servidor (shared/Imagenes). Sin ellas, el título va con la letra de pixeles.
local nota = ReplicatedFirst:WaitForChild("Imagenes", 2)
local function imagen(nombre: string): string?
	local id = if nota then nota:GetAttribute(nombre) else nil
	return if type(id) == "string" then id else nil
end
local idFondo, idTitulo = imagen("Portada"), imagen("PortadaTitulo")
local fondo = dibujo(g, idFondo or "", 2)
fondo.Size, fondo.ScaleType = UDim2.fromScale(1, 1), Enum.ScaleType.Crop
local function enLetras(): GuiObject
	local l = letra("CAZADORES\nDE RELIQUIAS", Enum.Font.Arcade, ORO, 6)
	l.TextScaled = true
	return l
end
local titulo: GuiObject
if idTitulo then
	local i = dibujo(g, idTitulo, 6)
	i.ScaleType = Enum.ScaleType.Fit
	titulo = i
else
	titulo = enLetras()
end

-- «BETA», en una placa de jade bajo el título: la última palabra del nombre (cuando el juego deje de estarlo, se quita y ya)
local beta = marco(g, TINTA, 7)
beta.Name, beta.AnchorPoint = "Beta", Vector2.new(0.5, 0.5)
local jade = marco(beta, TURQUESA, 1)
local brillo, sombra = marco(jade, Color3.fromRGB(206, 255, 240), 2), marco(jade, Color3.fromRGB(24, 140, 134), 2)
local dice = letra("BETA", Enum.Font.Arcade, TINTA, 3)
dice.TextStrokeTransparency, dice.Size, dice.Parent = 1, UDim2.fromScale(1, 1), jade

-- la barra: contorno, filo de oro, hueco y lo que lleva
local barra = marco(g, TINTA, 6)
barra.Name = "Barra"
barra.AnchorPoint = Vector2.new(0.5, 0.5)
local filo, hueco = marco(barra, COBRE, 1), marco(barra, HUECO, 2)
local lleno = marco(hueco, ORO, 1)
local claro, bajo = marco(lleno, LUZ, 2), marco(lleno, COBRE, 2)
local estado = letra(PASOS[1].dice, Enum.Font.Arcade, BLANCO, 6)
local consejo = letra("", Enum.Font.Oswald, Color3.fromRGB(222, 218, 236), 6)
consejo.TextWrapped, consejo.TextYAlignment = true, Enum.TextYAlignment.Top
estado.Name, consejo.Name = "Estado", "Consejo"
estado.AnchorPoint, consejo.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0)

-- brasas de oro y turquesa que suben
type Brasa = { f: Frame, x: number, y: number, va: number, mece: number, fase: number }
local brasas: { Brasa } = {}
for i = 1, 18 do
	table.insert(brasas, {
		f = marco(g, if i % 3 == 0 then TURQUESA else ORO, 4), x = azar:NextNumber(), y = azar:NextNumber(),
		va = azar:NextNumber(0.05, 0.13), mece = azar:NextNumber(0.004, 0.014), fase = azar:NextNumber(0, 6),
	})
end

-- Todo a la medida de la ventana, en una columna a la izquierda: a la derecha están el cazador y el guardián.
local W, H, p, dentro = 0, 0, 3, 0 -- p: el lado de un cuadro del dibujo; dentro: lo que mide el hueco de la barra
local function acomodar()
	W, H = g.AbsoluteSize.X, g.AbsoluteSize.Y
	local s = math.clamp(math.min(W / 1100, H / 640), 0.5, 2)
	p = math.max(1, math.round(3 * s))
	local ancho = math.min(W * 0.46, H * 1.02)
	local cx, cy = W * 0.27, H * 0.36
	titulo.Name, titulo.AnchorPoint = "Titulo", Vector2.new(0.5, 0.5)
	titulo.Size, titulo.Position = UDim2.fromOffset(ancho, ancho * 0.43), UDim2.fromOffset(cx, cy)
	local em = math.max(8, 12 * s)
	local w, h = math.round(em * 7 / p) * p, math.round(em * 2.7 / p) * p
	beta.Size, beta.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(cx, cy + ancho * 0.215 - p) -- el dibujo del título trae aire abajo: ahí cabe
	jade.Size, jade.Position = UDim2.fromOffset(w - 2 * p, h - 2 * p), UDim2.fromOffset(p, p)
	brillo.Size = UDim2.new(1, 0, 0, p)
	sombra.Size, sombra.Position = UDim2.new(1, 0, 0, p), UDim2.new(0, 0, 1, -p)
	dice.TextSize = em * 2
	local bw, bh = math.round(ancho * 0.84 / p) * p, 8 * p
	local by = cy + ancho * 0.215 + 11 * p
	barra.Size, barra.Position = UDim2.fromOffset(bw, bh), UDim2.fromOffset(cx, by)
	filo.Size, filo.Position = UDim2.fromOffset(bw - 2 * p, bh - 2 * p), UDim2.fromOffset(p, p)
	dentro = bw - 4 * p
	hueco.Size, hueco.Position = UDim2.fromOffset(dentro, bh - 4 * p), UDim2.fromOffset(2 * p, 2 * p)
	claro.Size = UDim2.new(1, 0, 0, p)
	bajo.Size, bajo.Position = UDim2.new(1, 0, 0, p), UDim2.new(0, 0, 1, -p)
	estado.TextSize = em * 1.75
	estado.Size, estado.Position = UDim2.fromOffset(ancho * 1.1, em * 2), UDim2.fromOffset(cx, by + 11 * p)
	consejo.TextSize = math.max(15, 23 * s)
	consejo.Size, consejo.Position = UDim2.fromOffset(ancho * 0.92, consejo.TextSize * 3.6), UDim2.fromOffset(cx, by + 11 * p + em * 1.9)
end
g:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
g.Parent = pantallas
acomodar()

-- La barra, la lista de jugadores y el chat de Roblox se dibujan encima de todo. La pantalla de juego (client/Interfaz) los prende cuando toca.
local function prenderRoblox(si: boolean)
	for _, que in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, que, si)
	end
	if not UserInputService.TouchEnabled then -- en el celular está cerrado hasta que lo tocan
		local ventana, caja = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration"), TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if ventana and caja then
			ventana.Enabled, caja.Enabled = si, si
		end
	end
end
prenderRoblox(false)
task.delay(NUNCA, function()
	if g.Parent then
		g:Destroy()
	end
end)

-- La de Roblox se queda hasta que ya haya qué enseñar.
local pintada, sinTitulo = false, false
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ fondo, titulo } :: { any }, function(id: string, como: Enum.AssetFetchStatus)
			if id == idTitulo and como ~= Enum.AssetFetchStatus.Success then
				sinTitulo = true
			end
		end)
	end)
	pintada = true
end)
local entro = os.clock()
while not pintada and os.clock() - entro < 4 do
	task.wait()
end
if sinTitulo then
	titulo:Destroy()
	titulo = enLetras()
	acomodar()
end
ReplicatedFirst:RemoveDefaultLoadingScreen()

local desde = os.clock()
local llego: number? = nil -- cuándo terminó de llegar el juego
local avance: number, turno: number, sigue: number = 0, azar:NextInteger(1, #CONSEJOS), 0
local tocado = false
local function tocar()
	local t = llego
	if t and os.clock() - t > TOCAR then
		tocado = true
	end
end
todo.Activated:Connect(tocar)
local teclas = UserInputService.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Keyboard or i.UserInputType == Enum.UserInputType.Gamepad1 then
		tocar()
	end
end)

local function esperar()
	while true do
		local dt = RunService.PreRender:Wait()
		local ahora = os.clock()
		if not llego and game:IsLoaded() then
			llego = ahora
		end
		local suya = yo:GetAttribute("Carga")
		local meta = if type(suya) == "number" then 0.2 + 0.8 * suya else math.min(0.18, (ahora - desde) * 0.03)
		avance = math.max(avance, avance + (meta - avance) * (1 - math.exp(-dt * 5)))
		lleno.Size = UDim2.new(0, math.round(avance * dentro / p) * p, 1, 0)
		local dice = PASOS[1].dice
		for _, x in PASOS do
			if avance >= x.desde then
				dice = x.dice
			end
		end
		local desdeQue = llego
		local espero = if desdeQue then ahora - desdeQue else 0
		if espero > TOCAR and yo.Character then
			dice = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Toca para entrar" else "Pulsa para entrar"
			estado.TextTransparency = if ahora % 1 < 0.7 then 0 else 0.6
		end
		estado.Text = dice
		if ahora > sigue then
			sigue = ahora + 5
			turno = turno % #CONSEJOS + 1
			consejo.Text = CONSEJOS[turno]
		end
		for _, b in brasas do
			b.y -= b.va * dt
			if b.y < -0.03 then
				b.x, b.y = azar:NextNumber(), 1.03
			end
			local lado = p * (if b.va > 0.1 then 2 else 1)
			b.f.Size = UDim2.fromOffset(lado, lado)
			b.f.Position = UDim2.fromOffset(math.round((b.x + math.sin(ahora * 1.6 + b.fase) * b.mece) * W / p) * p, math.round(b.y * H / p) * p)
			b.f.BackgroundTransparency = math.clamp(0.15 + (0.45 - b.y) * 1.6, 0.15, 1)
		end
		if not g.Parent or (llego and ahora - desde > MINIMO and (tocado or avance > 0.985 or espero > TOPE)) then
			break
		end
	end
end

-- Se parte en tiras y se abre como una reja.
local function abrir()
	for i = 0, TIRAS - 1 do
		local x0, x1 = math.round(W * i / TIRAS), math.round(W * (i + 1) / TIRAS)
		local tira = marco(g, NOCHE, 2)
		tira.ClipsDescendants = true
		tira.Size, tira.Position = UDim2.fromOffset(x1 - x0, H), UDim2.fromOffset(x0, 0)
		local d = dibujo(tira, idFondo or "", 1)
		d.ScaleType = Enum.ScaleType.Crop
		d.Size, d.Position = UDim2.fromOffset(W, H), UDim2.fromOffset(-x0, 0)
		local lejos = math.abs(i + 0.5 - TIRAS / 2) / (TIRAS / 2)
		TweenService:Create(tira, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, lejos * 0.28), {
			Position = UDim2.fromOffset(x0, if i % 2 == 0 then -H - 4 else H + 4),
		}):Play()
	end
	fondo:Destroy()
	for _, x in { barra, estado, consejo, beta } :: { GuiObject } do
		x.Visible = false
	end
	for _, b in brasas do
		b.f:Destroy()
	end
	local mide, seVa = titulo.Size, TweenInfo.new(0.16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.26)
	TweenService:Create(titulo, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.fromOffset(mide.X.Offset * 0.3, mide.Y.Offset * 0.3) }):Play()
	if titulo:IsA("ImageLabel") then
		TweenService:Create(titulo, seVa, { ImageTransparency = 1 }):Play()
	elseif titulo:IsA("TextLabel") then
		TweenService:Create(titulo, seVa, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
	task.wait(0.85)
end

local bien, falla = pcall(esperar)
teclas:Disconnect()
todo.BackgroundTransparency, todo.Active, todo.Visible = 1, false, false
if yo:GetAttribute("Carga") == nil then -- el juego nunca avisó: que no se quede sin su barra
	prenderRoblox(true)
end
g:SetAttribute("Abre", true) -- client/Carga prende la pantalla de juego
if bien and g.Parent then
	bien, falla = pcall(abrir)
end
g:Destroy()
if not bien then
	warn("[Portada] " .. tostring(falla))
end
