--!strict
-- Los letreros de «usar» (altar, forja, armas escondidas, puertas y campanas), en pixel art. Roblox decide a quién le toca cuál, cuánto hay
-- que mantenerlo apretado y cuándo se cumplió; aquí sólo se pinta. Se toca con el dedo o el ratón; en PC también sirve su tecla y con
-- mando la cruceta. El servidor les pone de qué son: atributo «Icono», y «Sombra» si sólo se debe ver su silueta.
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local Letreros = {}
local P, ORO = Piezas.P, Piezas.ORO
local AIRE = 12 -- lo que se puede tocar alrededor del recuadro
local pantalla = Piezas.pantalla("Letreros", 0, Enum.ScreenInsets.CoreUISafeInsets)
local vivos: { [ProximityPrompt]: () -> () } = {} -- los que están a la vista → cómo quitarlos
local sobre: GuiButton? = nil

-- ¿Está el ratón encima de uno? Ese clic no es un espadazo.
function Letreros.encima(): boolean
	return sobre ~= nil
end

local function crear(p: ProximityPrompt, donde: Instance, entrada: Enum.ProximityPromptInputType): () -> ()
	local s = Interfaz.escala.Scale
	local dedo = entrada == Enum.ProximityPromptInputType.Touch
	local alto = math.round((if dedo then 46 / s else 48) / P) * P -- con el dedo mide lo mismo en cualquier pantalla
	local letra, chica = if dedo then 32 / 3 / s else 12.4, if dedo then 14 / s else 17

	local g = Instance.new("BillboardGui")
	Idioma.propio(g)
	g.Name = "Letrero"
	g.Active, g.AlwaysOnTop, g.ClipsDescendants = true, true, false
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local lienzo = Piezas.marco(g, UDim2.new(), UDim2.fromScale(0.5, 0.5))
	lienzo.AnchorPoint = Vector2.new(0.5, 0.5)
	local escala = Instance.new("UIScale")
	escala.Parent = lienzo
	local b = Piezas.boton(lienzo, UDim2.new(1, 2 * AIRE, 1, 2 * AIRE), UDim2.fromOffset(-AIRE, -AIRE))
	b.Name = "Usar"
	local caja = Piezas.marco(lienzo, UDim2.fromScale(1, 1), UDim2.new())
	Piezas.panel(caja, Piezas.FONDO, 0.1, ORO).filo(ORO)
	local lleno = Piezas.marco(caja, UDim2.new(0, 0, 1, -4 * P), UDim2.fromOffset(2 * P, 2 * P), ORO, 0.35) -- lo que lleva apretado
	lleno.ZIndex = 0

	local lado = alto * 0.76
	local claro = Piezas.marco(caja, UDim2.fromOffset(lado, lado), UDim2.fromOffset((alto - lado) / 2 + 2, (alto - lado) / 2), Piezas.PANEL) -- para que se distinga una silueta
	local dibujo = Piezas.dibujo(caja, "Secretos", "✋", UDim2.fromOffset(lado, lado), UDim2.fromOffset((alto - lado) / 2 + 2, (alto - lado) / 2))
	local x = alto + 4 -- donde empiezan las letras
	local latido: Tween? = nil
	if dedo then
		local mano = Piezas.dedo(caja, UDim2.fromOffset(alto * 0.45, alto * 0.58), UDim2.fromOffset(alto * 0.8, alto * 0.6))
		if mano then
			x += alto * 0.24
			latido = TweenService:Create(mano, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true), { Position = mano.Position + UDim2.fromOffset(0, -P * 2) })
		end
	elseif entrada == Enum.ProximityPromptInputType.Gamepad then
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Size, i.Position = UDim2.fromOffset(32, 32), UDim2.new(0, x, 0.5, -16)
		i.ScaleType = Enum.ScaleType.Fit
		i.Image = UserInputService:GetImageForKeyCode(p.GamepadKeyCode)
		i.Parent = caja
		x += 38
	else -- la tecla
		local tecla = Piezas.marco(caja, UDim2.fromOffset(30, 30), UDim2.new(0, x, 0.5, -15))
		Piezas.panel(tecla, Piezas.CLARO, 0, Piezas.BLANCO).filo(Piezas.BLANCO)
		local t = Piezas.arcade(tecla, p.KeyboardKeyCode.Name, letra, UDim2.fromScale(1, 1), UDim2.fromOffset(1, 0))
		t.TextColor3, t.TextStrokeTransparency = Piezas.TINTA, 1
		x += 38
	end
	local accion = Piezas.arcade(caja, "", letra, UDim2.new(), UDim2.new(), "izq")
	local cosa = Piezas.texto(caja, "", UDim2.new(), UDim2.new(), true)
	cosa.TextColor3 = Piezas.CLARO
	Piezas.tope(cosa, chica)

	local ancho = 0
	local function pintar()
		local a, c = p.ActionText, p.ObjectText
		local icono, sombra, jefe = p:GetAttribute("Icono"), p:GetAttribute("Sombra") == true, p:GetAttribute("Jefe")
		local falta = if type(jefe) == "string" then Interfaz.vuelve(jefe) else nil
		if falta then -- venció hace poco: su sala está vacía
			c = `Vuelve en {Interfaz.reloj(falta)}`
		end
		a = Idioma.di(a)
		c = Idioma.di(c)
		accion.Text, cosa.Text = a, c
		Piezas.cambiar(dibujo, if type(icono) == "string" then icono else "Secretos", "✋")
		claro.Visible = sombra
		if dibujo:IsA("ImageLabel") then
			dibujo.ImageColor3, dibujo.ImageTransparency = if sombra then Color3.new(0, 0, 0) else Piezas.BLANCO, if sombra then 0.1 else 0
		end
		local mide = math.max((utf8.len(a) or 0) * letra, math.min((utf8.len(c) or 0) * chica * 0.37, 300)) + 4
		accion.Size = UDim2.fromOffset(mide, alto * 0.42)
		accion.Position = UDim2.fromOffset(x, alto * (if c == "" then 0.29 else 0.12) - letra * 0.11)
		cosa.Size, cosa.Position = UDim2.fromOffset(mide, alto * 0.38), UDim2.fromOffset(x, alto * 0.5)
		ancho = math.round((x + mide + 8) / P) * P
		lienzo.Size = UDim2.fromOffset(ancho, alto)
		g.Size = UDim2.fromOffset((ancho + 2 * AIRE) * s, (alto + 2 * AIRE) * s)
	end
	pintar()

	local conexiones: { RBXScriptConnection } = {
		p.Changed:Connect(pintar), p.AttributeChanged:Connect(pintar),
	}
	if p:GetAttribute("Jefe") then
		task.spawn(function() -- el reloj corre mientras se vea
			while task.wait(0.5) and conexiones[1].Connected do
				pintar()
			end
		end)
	end
	local va: Tween? = nil
	local function llenar(f: number, t: number)
		if va then
			va:Cancel()
		end
		local tw = TweenService:Create(lleno, TweenInfo.new(t, Enum.EasingStyle.Linear), { Size = UDim2.new(f, -4 * P * f, 1, -4 * P) })
		va = tw
		tw:Play()
	end
	table.insert(conexiones, p.PromptButtonHoldBegan:Connect(function()
		llenar(1, p.HoldDuration)
	end))
	table.insert(conexiones, p.PromptButtonHoldEnded:Connect(function()
		llenar(0, 0.12)
	end))
	table.insert(conexiones, p.Triggered:Connect(function() -- se cumplió: un brinco
		escala.Scale = s * 1.1
		TweenService:Create(escala, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = s }):Play()
	end))

	local apretado = false
	local function esMio(i: InputObject): boolean
		return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
	end
	b.InputBegan:Connect(function(i)
		if esMio(i) and i.UserInputState == Enum.UserInputState.Begin and not apretado then
			apretado = true
			p:InputHoldBegin()
		end
	end)
	local function soltar()
		if apretado then
			apretado = false
			p:InputHoldEnd()
		end
	end
	b.InputEnded:Connect(function(i)
		if esMio(i) then
			soltar()
		end
	end)
	b.MouseEnter:Connect(function()
		sobre = b
	end)
	b.MouseLeave:Connect(function()
		if sobre == b then
			sobre = nil
		end
	end)

	g.Adornee = donde
	g.Parent = pantalla
	if latido then
		latido:Play()
	end
	escala.Scale = s * 0.6
	TweenService:Create(escala, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = s }):Play()
	return function()
		for _, c in conexiones do
			c:Disconnect()
		end
		soltar() -- se quitó con el dedo todavía puesto
		if sobre == b then
			sobre = nil
		end
		b.Visible = false -- ya no se toca
		TweenService:Create(escala, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = s * 0.5 }):Play()
		task.delay(0.1, function()
			g:Destroy()
		end)
	end
end

ProximityPromptService.PromptShown:Connect(function(p, entrada)
	local antes, donde = vivos[p], p.Parent
	if p.Style ~= Enum.ProximityPromptStyle.Custom or not donde then
		return
	end
	if antes then
		antes()
	end
	vivos[p] = crear(p, donde, entrada)
end)
ProximityPromptService.PromptHidden:Connect(function(p)
	local quitar = vivos[p]
	if quitar then
		vivos[p] = nil
		quitar()
	end
end)
-- Con el menú abierto o en una escena no hay letreros: se esconden con el resto de la pantalla de juego.
local callados = 0 -- hasta cuándo
local function seguir()
	ProximityPromptService.Enabled = Interfaz.gui.Enabled and os.clock() >= callados
end
Interfaz.gui:GetPropertyChangedSignal("Enabled"):Connect(seguir)
seguir()
-- Por un rato, ninguno: en la forja, que se vea cómo despierta tu reliquia.
function Letreros.callar(segundos: number)
	callados = os.clock() + segundos
	seguir()
	task.delay(segundos + 0.05, seguir)
end

return Letreros
