--!strict
-- Lo primero que se ve: la portada del juego mientras llega el mundo. Va en ReplicatedFirst, que Roblox manda antes que todo lo demás; por eso
-- no pide ningún módulo de afuera. Cuánto falta se lo dice el cliente (client/Carga) con el atributo «Carga» del jugador, de 0 a 1.
-- La primera vez en un aparato hay que bajar todo: mientras llega su imagen, la portada es un boceto hecho de marcos (Boceto) con el título en
-- letras, y aquí mismo se piden, antes que nada, las láminas de los botones y del menú. Si algo se atora se puede tocar para entrar, y al
-- final se abre sola: nadie se queda viendo la portada. Los textos están en español, y Lengua los da en inglés a quien no lo habla.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Segundos. Lo menos que se ve; y desde que ya llegó el juego: cuándo se puede tocar para entrar (si ya están los botones, y si no), y cuándo se
-- abre aunque falte algo.
local MINIMO, TOCAR, TOCAR_SIN_BOTONES, TOPE = 1.6, 12, 30, 45
local NUNCA = 90 -- y pase lo que pase, a estos segundos de haberse puesto se quita
local LENTA = 7 -- a los tantos segundos se explica por qué tarda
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
local PRIMERA_VEZ = "La primera vez tarda más: están bajando los dibujos. Después entras en segundos."
local YA_PUEDES = "Ya puedes entrar: lo que falta llega mientras juegas."
-- Si el servidor no logra abrir su partida lo dice con el atributo «Abriendo» del jugador (server/Datos), y pasados unos segundos aquí se explica.
local ABRIENDO = "Abriendo tu partida"
local ESPERANDO: { [string]: string } = {
	roblox = "Roblox tarda en entregar tu partida. Está a salvo: no te salgas, seguimos intentando.",
	ocupada = "Tu partida sigue abierta en otro lado. En cuanto se cierre allá, entras aquí.",
}
local EXPLICA = 4
local CONSEJOS = {
	"Pega 4 veces seguidas: el último golpe es un remate.",
	"Esquiva justo antes de que te peguen y tu siguiente golpe será un remate.",
	"Las armas y los poderes suben de nivel usándolos.",
	"Si tu daño sale con una flecha verde, tu reliquia le gana a la suya.",
	"El poder se cambia en el altar del refugio; las mejoras se hacen en la forja.",
	"Quien más daño le hace a un jefe saca los mejores premios.",
	"Fija la mirada para moverte de lado sin perder de vista al enemigo.",
	"En la zona roja hay otros cazadores: ahí sí se pelea entre jugadores.",
	"Hay cinco armas clavadas en lugares escondidos, esperando a alguien digno.",
	"Cada jefe guarda una runa que nadie más suelta.",
	"A los jefes puedes ir con amigos: cada quien se lleva lo suyo.",
	"El juego está en beta: si algo falla, dilo en ese momento en menú → Ajustes.",
}

local yo = Players.LocalPlayer
local pantallas = yo:WaitForChild("PlayerGui")
local azar = Random.new()

-- (Si Lengua no llegara, la portada sale en español: no se queda esperándola.)
local lengua = script.Parent and script.Parent:WaitForChild("Lengua", 2)
local di = function(t: string): string
	return t
end

local g = Instance.new("ScreenGui")
g.Name = "Carga"
g.IgnoreGuiInset = true
g.ScreenInsets = Enum.ScreenInsets.None
g.DisplayOrder = 1000
g.ResetOnSpawn = false
g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if lengua then
	local Lengua = require(lengua) :: { portada: (string) -> string, propio: (GuiBase2d) -> () }
	di = Lengua.portada
	Lengua.propio(g)
end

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

-- ===== Imágenes =====
-- Sus números los deja aquí el servidor (shared/Imagenes). Las láminas de la pantalla de juego y del menú van chiquitas y detrás de todo: así
-- Roblox las baja junto con la portada y no las suelta. De cada una: si ya se ve («llego»), si no va a llegar («no») o si se está esperando («»).
type Imagen = { nombre: string, l: ImageLabel, va: string }
local nota = ReplicatedFirst:WaitForChild("Imagenes", 2)
local imagenes: { [string]: Imagen } = {}
local function pedir(nombre: string, z: number): ImageLabel?
	local id = if nota then nota:GetAttribute(nombre) else nil
	if type(id) ~= "string" then
		return nil
	end
	local l = dibujo(g, id, z)
	imagenes[nombre] = { nombre = nombre, l = l, va = "" }
	return l
end
local fondo, dorado = pedir("Portada", 3), pedir("PortadaTitulo", 7)
local idFondo = if fondo then fondo.Image else ""
if fondo then
	fondo.Size, fondo.ScaleType = UDim2.fromScale(1, 1), Enum.ScaleType.Crop
end
if dorado then
	dorado.ScaleType = Enum.ScaleType.Fit
end
local LAMINAS = { "UiHud", "UiPiezas", "Iconos" }
for i, nombre in LAMINAS do
	local l = pedir(nombre, 0)
	if l then
		l.Name = nombre
		l.Size, l.Position = UDim2.fromOffset(2, 2), UDim2.fromOffset(i * 3, 0)
	end
end
local pidio = os.clock()
local function resuelta(i: Imagen, va: string)
	if i.va == "" then
		i.va = va
		g:SetAttribute("Llego_" .. i.nombre, if va == "llego" then math.round((os.clock() - pidio) * 10) / 10 else -1) -- para el testigo de client/Carga
	end
end
local function mirarImagenes()
	for _, i in imagenes do
		if i.va == "" and i.l.IsLoaded then
			resuelta(i, "llego")
		end
	end
	local van, de = 0, 0
	for _, nombre in LAMINAS do
		local i = imagenes[nombre]
		if i then
			de += 1
			van += if i.va == "" then 0 else 1
		end
	end
	g:SetAttribute("Pantalla", if de == 0 then 1 else van / de)
end
local function esta(nombre: string): boolean
	local i = imagenes[nombre]
	return i ~= nil and i.va == "llego"
end
task.spawn(function() -- por si alguna no va a llegar nunca, que se sepa
	local lista: { Instance } = {}
	for _, i in imagenes do
		table.insert(lista, i.l)
	end
	pcall(function()
		ContentProvider:PreloadAsync(lista, function(id: string, como: Enum.AssetFetchStatus)
			for _, i in imagenes do
				if i.l.Image == id then
					resuelta(i, if como == Enum.AssetFetchStatus.Success then "llego" else "no")
				end
			end
		end)
	end)
end)

-- ===== El boceto ===== : la misma escena en cuadros grandes, sin una sola imagen.
local boceto: Frame? = nil
local rejas: { Frame } = {} -- sus tiras, que se abren como las de la imagen
local COLUMNAS, RENGLONES = 128, 72
local function bocetar()
	local modulo = script.Parent and script.Parent:WaitForChild("Boceto", 2)
	if not modulo or not modulo:IsA("ModuleScript") then
		return
	end
	local datos = require(modulo) :: { ancho: number, alto: number, tira: number, tonos: { string }, tiras: { string } }
	COLUMNAS, RENGLONES = datos.ancho, datos.alto
	local tonos = {}
	for i, t in datos.tonos do
		tonos[i] = Color3.fromHex(t)
	end
	local f = marco(g, NOCHE, 2, 1)
	f.Name = "Boceto"
	for i, t in datos.tiras do
		local function numero(k: number): number
			local n = string.byte(t, k)
			return n - (if n > 91 then 38 else 35)
		end
		local tira = marco(f, tonos[numero(1) + 1], 1)
		tira.Size, tira.Position = UDim2.fromScale(datos.tira / datos.ancho, 1), UDim2.fromScale((i - 1) * datos.tira / datos.ancho, 0)
		for k = 2, #t, 4 do
			local x, y, h = numero(k), numero(k + 1), numero(k + 2)
			local q = marco(tira, tonos[numero(k + 3) + 1], 1)
			q.Size = UDim2.fromScale(x % 9 / datos.tira, h / datos.alto)
			q.Position = UDim2.fromScale(x // 9 / datos.tira, y / datos.alto)
		end
		rejas[i] = tira
	end
	boceto = f
end

-- De ese tamaño y no crece, aunque el jugador agrande las letras en los ajustes de Roblox (ver client/Letra). `mas`: lo que sí puede crecer.
local function fija(l: TextLabel, tam: number, mas: number?)
	l.TextSize = tam
	local c = l:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	c.MaxTextSize = math.clamp(math.ceil(tam + (mas or 0)), 1, 100)
	c.Parent = l
end
-- ===== El título ===== : en letras hasta que llega el de verdad.
local letras = marco(g, TINTA, 6, 1)
local lupa = Instance.new("UIScale") -- Roblox no deja letras de más de 100: en una pantalla grande se agrandan con esto
lupa.Parent = letras
local renglones: { { l: TextLabel, y: number, tam: number, sombra: boolean } } = {}
for _, r in { { "CAZADORES", 0.2, 0.104 }, { "DE", 0.47, 0.06 }, { "RELIQUIAS", 0.73, 0.104 } } :: { { any } } do
	for _, sombra in { true, false } do
		local l = letra(r[1], Enum.Font.Arcade, if sombra then Color3.fromRGB(58, 22, 62) else BLANCO, if sombra then 1 else 2)
		if not sombra then
			local tinte = Instance.new("UIGradient")
			tinte.Rotation = 90
			tinte.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, LUZ), ColorSequenceKeypoint.new(0.45, ORO), ColorSequenceKeypoint.new(1, COBRE) })
			tinte.Parent = l
		end
		l.Parent = letras
		table.insert(renglones, { l = l, y = r[2], tam = r[3], sombra = sombra })
	end
end
local titulo: GuiObject = letras

-- «BETA», en una placa de jade bajo el título: la última palabra del nombre (cuando el juego deje de estarlo, se quita y ya)
local beta = marco(g, TINTA, 8)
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
local estado = letra(di(PASOS[1].dice), Enum.Font.Arcade, BLANCO, 6)
local consejo = letra("", Enum.Font.Oswald, Color3.fromRGB(222, 218, 236), 6)
consejo.TextWrapped, consejo.TextYAlignment = true, Enum.TextYAlignment.Top
estado.Name, consejo.Name = "Estado", "Consejo"
estado.AnchorPoint, consejo.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0)
-- Cuando ya se puede entrar aunque falte algo, el estado se vuelve un botón de oro. Sólo es el dibujo: vale tocar donde sea (`todo`).
local puerta = marco(g, TINTA, 5)
puerta.Name, puerta.AnchorPoint, puerta.Visible = "Puerta", Vector2.new(0.5, 0.5), false
local cara = marco(puerta, ORO, 1)
local arriba, abajo = marco(cara, LUZ, 2), marco(cara, COBRE, 2)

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
	letras.Name, titulo.Name = "Letras", "Titulo"
	for _, t in { letras, dorado } :: { GuiObject } do
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size, t.Position = UDim2.fromOffset(ancho, ancho * 0.43), UDim2.fromOffset(cx, cy)
	end
	local mayor = 100
	for _, r in renglones do
		mayor = math.max(mayor, ancho * r.tam * 1.75)
	end
	local veces = mayor / 100
	lupa.Scale = veces
	letras.Size = UDim2.fromOffset(ancho / veces, ancho * 0.43 / veces)
	for _, r in renglones do
		local em = ancho * r.tam / veces
		fija(r.l, math.round(em * 1.75))
		r.l.Size = UDim2.new(1, 0, 0, math.round(em))
		r.l.AnchorPoint = Vector2.new(0.5, 0.5)
		r.l.Position = UDim2.new(0.5, 0, r.y, if r.sombra then 2 * p / veces else 0)
	end
	local b = boceto
	if b then -- cuadros enteros, que tapen la ventana; lo que sobra se sale por las orillas
		local lado = math.ceil(math.max(W / COLUMNAS, H / RENGLONES))
		b.Size = UDim2.fromOffset(lado * COLUMNAS, lado * RENGLONES)
		b.Position = UDim2.fromOffset((W - lado * COLUMNAS) // 2, (H - lado * RENGLONES) // 2)
	end
	local em = math.max(8, 12 * s)
	local w, h = math.round(em * 7 / p) * p, math.round(em * 2.7 / p) * p
	beta.Size, beta.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(cx, cy + ancho * 0.215 - p) -- el dibujo del título trae aire abajo: ahí cabe
	jade.Size, jade.Position = UDim2.fromOffset(w - 2 * p, h - 2 * p), UDim2.fromOffset(p, p)
	brillo.Size = UDim2.new(1, 0, 0, p)
	sombra.Size, sombra.Position = UDim2.new(1, 0, 0, p), UDim2.new(0, 0, 1, -p)
	fija(dice, em * 2)
	local bw, bh = math.round(ancho * 0.84 / p) * p, 8 * p
	local by = cy + ancho * 0.215 + 11 * p
	barra.Size, barra.Position = UDim2.fromOffset(bw, bh), UDim2.fromOffset(cx, by)
	filo.Size, filo.Position = UDim2.fromOffset(bw - 2 * p, bh - 2 * p), UDim2.fromOffset(p, p)
	dentro = bw - 4 * p
	hueco.Size, hueco.Position = UDim2.fromOffset(dentro, bh - 4 * p), UDim2.fromOffset(2 * p, 2 * p)
	claro.Size = UDim2.new(1, 0, 0, p)
	bajo.Size, bajo.Position = UDim2.new(1, 0, 0, p), UDim2.new(0, 0, 1, -p)
	local ey, baja = by + 11 * p, em * 1.9 -- dónde va el estado, y cuánto más abajo el consejo
	if puerta.Visible then
		local grande = em * 1.5
		local largo, alto = math.round(((utf8.len(estado.Text) or 0) + 3) * grande / p) * p, math.round(grande * 3.4 / p) * p
		ey += alto // 2 - 3 * p
		baja = alto / 2 + 3 * p
		fija(estado, grande * 1.75)
		puerta.Size, puerta.Position = UDim2.fromOffset(largo, alto), UDim2.fromOffset(cx, ey)
		cara.Size, cara.Position = UDim2.fromOffset(largo - 2 * p, alto - 2 * p), UDim2.fromOffset(p, p)
		arriba.Size = UDim2.new(1, 0, 0, p)
		abajo.Size, abajo.Position = UDim2.new(1, 0, 0, 2 * p), UDim2.new(0, 0, 1, -2 * p)
		ey -= p // 2 -- la letra, centrada en la cara y no en el canto
	else
		fija(estado, em * 1.75)
	end
	estado.Size, estado.Position = UDim2.fromOffset(ancho * 1.1, em * 2), UDim2.fromOffset(cx, ey)
	fija(consejo, math.max(15, 23 * s), 3)
	consejo.Size, consejo.Position = UDim2.fromOffset(ancho * 0.92, consejo.TextSize * 3.6), UDim2.fromOffset(cx, ey + baja)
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
	for _ = 1, NUNCA do -- mientras se siga abriendo su partida no tiene personaje: atrás no hay nada que ver
		if not g.Parent or yo:GetAttribute("Abriendo") == nil then
			break
		end
		task.wait(1)
	end
	if g.Parent then
		g:Destroy()
	end
end)

-- El título de verdad y la imagen toman su lugar en cuanto llegan.
local function estrenar()
	mirarImagenes()
	if dorado and titulo == letras and esta("PortadaTitulo") then
		titulo = dorado
		letras:Destroy()
		table.clear(renglones)
		titulo.Name = "Titulo"
	end
	local b = boceto
	if b and fondo and esta("Portada") then
		boceto = nil
		table.clear(rejas)
		fondo.ImageTransparency = 1
		local va = TweenService:Create(fondo, TweenInfo.new(0.45), { ImageTransparency = 0 })
		va:Play()
		va.Completed:Connect(function()
			b:Destroy()
		end)
	end
end
-- La de Roblox se queda un instante, por si ya está todo guardado en el aparato; si no, el boceto.
while os.clock() - pidio < 0.35 and not (esta("Portada") and esta("PortadaTitulo")) do
	mirarImagenes()
	task.wait()
end
estrenar()
if not esta("Portada") then
	local bien, falla = pcall(bocetar)
	if not bien then
		warn("[Portada] boceto: " .. tostring(falla))
	end
	acomodar()
end
ReplicatedFirst:RemoveDefaultLoadingScreen()

local desde = os.clock()
local llego: number? = nil -- cuándo terminó de llegar el juego
local avance: number, turno: number, sigue: number = 0, azar:NextInteger(1, #CONSEJOS), 0
local tocado = false
local function sePuede(): boolean -- ¿ya se deja entrar a quien toque?
	local t = llego
	if not t or not yo.Character then
		return false
	end
	return os.clock() - t > (if g:GetAttribute("Pantalla") == 1 then TOCAR else TOCAR_SIN_BOTONES)
end
local function tocar()
	tocado = tocado or sePuede()
end
todo.Activated:Connect(tocar)
local teclas = UserInputService.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Keyboard or i.UserInputType == Enum.UserInputType.Gamepad1 then
		tocar()
	end
end)

local function esperar()
	local explico = false
	while true do
		local dt = RunService.PreRender:Wait()
		local ahora = os.clock()
		estrenar()
		if not llego and game:IsLoaded() then
			llego = ahora
		end
		local porque: any = yo:GetAttribute("Abriendo")
		if porque and llego then
			llego = ahora -- sin su partida no hay quien entre: la cuenta empieza cuando se abra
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
		if porque and ahora - desde > EXPLICA then
			estado.Text = `{di(ABRIENDO)} {math.floor(ahora - desde)} s` -- que se vea que sigue vivo
			explico, sigue = true, ahora + 3
			consejo.Text = di(ESPERANDO[porque] or ESPERANDO.roblox)
		elseif sePuede() then
			dice = di(if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Toca para entrar" else "Pulsa para entrar")
			if estado.Text ~= dice then
				estado.Text = dice
				if not puerta.Visible then
					g:SetAttribute("Toca", true) -- para el testigo de client/Carga
					puerta.Visible, estado.TextColor3, estado.TextStrokeTransparency = true, TINTA, 1
					explico, sigue = true, ahora + 12
					consejo.Text = di(YA_PUEDES)
				end
				acomodar()
			end
			cara.BackgroundColor3 = ORO:Lerp(LUZ, 0.35 + 0.35 * math.sin(ahora * 5))
		else
			estado.Text = `{di(dice)} {math.floor(avance * 100)}%` -- que se vea que avanza
		end
		if ahora > sigue or not explico and ahora - desde > LENTA then
			sigue = ahora + 5
			if ahora - desde > LENTA and not explico then
				explico, sigue = true, ahora + 9
				consejo.Text = di(PRIMERA_VEZ)
			else
				turno = turno % #CONSEJOS + 1
				consejo.Text = di(CONSEJOS[turno])
			end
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
		local t = llego
		if not g.Parent or (t and ahora - desde > MINIMO and (tocado or avance > 0.985 or ahora - t > TOPE)) then
			break
		end
	end
end

-- Se parte en tiras y se abre como una reja.
local function abrir()
	local n = if boceto then #rejas else TIRAS
	for i = 0, n - 1 do
		local tira: Frame
		local x, corre = 0, 0
		if boceto then
			tira = rejas[i + 1]
			x = tira.Position.X.Scale
		else
			local x0, x1 = math.round(W * i / n), math.round(W * (i + 1) / n)
			corre = x0
			tira = marco(g, NOCHE, 3)
			tira.ClipsDescendants = true
			tira.Size, tira.Position = UDim2.fromOffset(x1 - x0, H), UDim2.fromOffset(x0, 0)
			local d = dibujo(tira, idFondo, 1)
			d.ScaleType = Enum.ScaleType.Crop
			d.Size, d.Position = UDim2.fromOffset(W, H), UDim2.fromOffset(-x0, 0)
		end
		local lejos = math.abs(i + 0.5 - n / 2) / (n / 2)
		local sale = H * 1.5 + 4
		TweenService:Create(tira, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, lejos * 0.28), {
			Position = UDim2.new(x, corre, 0, if i % 2 == 0 then -sale else sale),
		}):Play()
	end
	if fondo then
		fondo:Destroy()
	end
	for _, x in { barra, estado, consejo, beta, puerta } :: { GuiObject } do
		x.Visible = false
	end
	for _, b in brasas do
		b.f:Destroy()
	end
	local mide, seVa = titulo.Size, TweenInfo.new(0.16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.26)
	if titulo:IsA("ImageLabel") then
		TweenService:Create(titulo, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.fromOffset(mide.X.Offset * 0.3, mide.Y.Offset * 0.3) }):Play()
		TweenService:Create(titulo, seVa, { ImageTransparency = 1 }):Play()
	else
		for _, r in renglones do
			TweenService:Create(r.l, seVa, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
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
