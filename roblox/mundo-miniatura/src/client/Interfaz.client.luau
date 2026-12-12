--!strict
-- Pantalla del jugador y controles (PC, celular y control).
-- Controles con el Input Action System: cada acción tiene tecla, botón de control y botón táctil.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))

local jugador = Players.LocalPlayer
local FUENTE = Enum.Font.FredokaOne
local BLANCO = Color3.new(1, 1, 1)
local OSCURO = Color3.fromRGB(30, 26, 24)

local function numeroAtributo(nombre: string): number
	local v = jugador:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end

local function textoAtributo(nombre: string): string
	local v = jugador:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end

local function esquinas(g: GuiObject, radio: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radio)
	c.Parent = g
end

local function borde(g: GuiObject, grosor: number)
	local s = Instance.new("UIStroke")
	s.Thickness = grosor
	s.Color = OSCURO
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
end

local function etiqueta(padre: Instance, texto: string, tam: UDim2, pos: UDim2): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = tam
	t.Position = pos
	t.Text = texto
	t.Font = FUENTE
	t.TextScaled = true
	t.TextColor3 = BLANCO
	t.TextStrokeTransparency = 0.5
	t.Parent = padre
	return t
end

local function boton(padre: Instance, texto: string, tam: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = tam
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = texto
	b.Font = FUENTE
	b.TextScaled = true
	b.TextColor3 = BLANCO
	b.TextStrokeTransparency = 0.4
	b.AutoButtonColor = true
	b.Parent = padre
	esquinas(b, 14)
	borde(b, 3)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0.12, 0)
	p.PaddingBottom = UDim.new(0.12, 0)
	p.PaddingLeft = UDim.new(0.08, 0)
	p.PaddingRight = UDim.new(0.08, 0)
	p.Parent = b
	return b
end

-- Barra con texto encima. Devuelve la función que la actualiza.
local function barra(padre: Instance, pos: UDim2, color: Color3, icono: string): (number, number, string?) -> ()
	local fondo = Instance.new("Frame")
	fondo.Size = UDim2.new(1, 0, 0, 22)
	fondo.Position = pos
	fondo.BackgroundColor3 = OSCURO
	fondo.Parent = padre
	esquinas(fondo, 8)
	local relleno = Instance.new("Frame")
	relleno.Size = UDim2.fromScale(1, 1)
	relleno.BackgroundColor3 = color
	relleno.BorderSizePixel = 0
	relleno.Parent = fondo
	esquinas(relleno, 8)
	local texto = etiqueta(fondo, "", UDim2.new(1, -8, 1, -4), UDim2.fromOffset(6, 2))
	texto.TextXAlignment = Enum.TextXAlignment.Left
	return function(valor: number, maximo: number, extra: string?)
		local f = if maximo > 0 then math.clamp(valor / maximo, 0, 1) else 1
		relleno.Size = UDim2.fromScale(f, 1)
		texto.Text = icono .. " " .. (extra or (math.floor(valor) .. " / " .. math.floor(maximo)))
	end
end

-- ===================== Pantalla =====================
local gui = Instance.new("ScreenGui")
gui.Name = "MundoMiniatura"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.IgnoreGuiInset = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local escala = Instance.new("UIScale")
escala.Parent = gui
local function ajustarEscala()
	local camara = workspace.CurrentCamera
	if camara then
		local corto = math.min(camara.ViewportSize.X, camara.ViewportSize.Y)
		escala.Scale = math.clamp(corto / 720, 0.6, 1.25)
	end
end
ajustarEscala()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)
end

-- Panel de arriba a la izquierda: nivel, vida, energía, materiales
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(250, 150)
panel.Position = UDim2.fromOffset(12, 12)
panel.BackgroundTransparency = 1
panel.Parent = gui

local nivelTexto = etiqueta(panel, "Nivel 1", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 0))
nivelTexto.TextXAlignment = Enum.TextXAlignment.Left
local ponerExp = barra(panel, UDim2.fromOffset(0, 28), Color3.fromRGB(240, 190, 60), "⭐")
local ponerVida = barra(panel, UDim2.fromOffset(0, 54), Color3.fromRGB(220, 70, 70), "❤️")
local ponerEnergia = barra(panel, UDim2.fromOffset(0, 80), Color3.fromRGB(90, 190, 90), "🍞")

local fila = Instance.new("Frame")
fila.Size = UDim2.new(1, 0, 0, 34)
fila.Position = UDim2.fromOffset(0, 108)
fila.BackgroundTransparency = 1
fila.Parent = panel
local lista = Instance.new("UIListLayout")
lista.FillDirection = Enum.FillDirection.Horizontal
lista.Padding = UDim.new(0, 6)
lista.Parent = fila
local textosMaterial: { [string]: TextLabel } = {}
local cajasTrofeo: { [string]: Frame } = {} -- los trofeos sólo se ven cuando tienes alguno
for _, m in Config.Materiales do
	local caja = Instance.new("Frame")
	if m.trofeo then
		cajasTrofeo[m.id] = caja
		caja.Visible = false
	end
	caja.Size = UDim2.fromOffset(56, 34)
	caja.BackgroundColor3 = OSCURO
	caja.BackgroundTransparency = 0.25
	caja.Parent = fila
	esquinas(caja, 8)
	textosMaterial[m.id] = etiqueta(caja, m.icono .. "0", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3))
end

-- Encargo de Rita (debajo de los materiales)
local encargo = etiqueta(panel, "", UDim2.fromOffset(250, 24), UDim2.fromOffset(0, 148))
encargo.TextXAlignment = Enum.TextXAlignment.Left
encargo.BackgroundColor3 = OSCURO
encargo.BackgroundTransparency = 0.3
encargo.Visible = false
esquinas(encargo, 8)
local function actualizarEncargo()
	local texto = jugador:GetAttribute("Encargo")
	local listo = jugador:GetAttribute("EncargoListo") == true
	if type(texto) == "string" and texto ~= "" then
		encargo.Visible = true
		encargo.Text = if listo then " 🐸 ¡Listo! Vuelve con Rita" else " 🐸 " .. texto
		encargo.TextColor3 = if listo then Color3.fromRGB(255, 230, 90) else Color3.new(1, 1, 1)
	else
		encargo.Visible = false
	end
end
jugador:GetAttributeChangedSignal("Encargo"):Connect(actualizarEncargo)
jugador:GetAttributeChangedSignal("EncargoListo"):Connect(actualizarEncargo)
actualizarEncargo()

-- Misión (arriba al centro)
local mision = Instance.new("Frame")
mision.AnchorPoint = Vector2.new(0.5, 0)
mision.Size = UDim2.fromOffset(420, 46)
mision.Position = UDim2.new(0.5, 0, 0, 12)
mision.BackgroundColor3 = OSCURO
mision.BackgroundTransparency = 0.2
mision.Parent = gui
esquinas(mision, 12)
local misionTexto = etiqueta(mision, "", UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5))

-- Avisos (centro)
local avisos = Instance.new("Frame")
avisos.AnchorPoint = Vector2.new(0.5, 0)
avisos.Size = UDim2.fromOffset(460, 200)
avisos.Position = UDim2.new(0.5, 0, 0, 70)
avisos.BackgroundTransparency = 1
avisos.Parent = gui
local listaAvisos = Instance.new("UIListLayout")
listaAvisos.HorizontalAlignment = Enum.HorizontalAlignment.Center
listaAvisos.Padding = UDim.new(0, 4)
listaAvisos.Parent = avisos

local COLORES_AVISO: { [string]: Color3 } = {
	bien = Color3.fromRGB(70, 150, 80),
	mal = Color3.fromRGB(170, 60, 50),
	nivel = Color3.fromRGB(210, 150, 30),
}

local function avisar(texto: string, tipo: string)
	local a = etiqueta(avisos, texto, UDim2.fromOffset(440, 34), UDim2.new())
	a.BackgroundTransparency = 0.15
	a.BackgroundColor3 = COLORES_AVISO[tipo] or COLORES_AVISO.bien
	esquinas(a, 10)
	task.delay(2.6, function()
		local t = TweenService:Create(a, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1, TextStrokeTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		a:Destroy()
	end)
end

Remotos.Aviso.OnClientEvent:Connect(function(texto: unknown, tipo: unknown)
	if type(texto) == "string" then
		avisar(texto, if type(tipo) == "string" then tipo else "bien")
	end
end)

-- ===================== Menú de fabricar =====================
local menu = Instance.new("Frame")
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Size = UDim2.fromOffset(460, 340)
menu.Position = UDim2.fromScale(0.5, 0.52)
menu.BackgroundColor3 = Color3.fromRGB(60, 45, 35)
menu.Visible = false
menu.Parent = gui
esquinas(menu, 16)
borde(menu, 4)
etiqueta(menu, "🔨 Fabricar", UDim2.new(1, -80, 0, 40), UDim2.fromOffset(16, 8)).TextXAlignment = Enum.TextXAlignment.Left
local cerrar = boton(menu, "✖", UDim2.fromOffset(44, 44), UDim2.new(1, -54, 0, 8), Color3.fromRGB(170, 60, 50))

local recetasCaja = Instance.new("ScrollingFrame")
recetasCaja.Size = UDim2.new(1, -24, 1, -64)
recetasCaja.Position = UDim2.fromOffset(12, 56)
recetasCaja.BackgroundTransparency = 1
recetasCaja.ScrollBarThickness = 6
recetasCaja.AutomaticCanvasSize = Enum.AutomaticSize.Y
recetasCaja.CanvasSize = UDim2.new()
recetasCaja.Parent = menu
local listaRecetas = Instance.new("UIListLayout")
listaRecetas.Padding = UDim.new(0, 8)
listaRecetas.Parent = recetasCaja

local tieneObjeto: (string) -> boolean

type Fila = { receta: Config.Receta, costo: TextLabel, boton: TextButton }
local filas: { Fila } = {}

local ICONO_MATERIAL: { [string]: string } = {}
for _, m in Config.Materiales do
	ICONO_MATERIAL[m.id] = m.icono
end

for _, r in Config.Recetas do
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, 66)
	f.BackgroundColor3 = OSCURO
	f.BackgroundTransparency = 0.3
	f.Parent = recetasCaja
	esquinas(f, 10)
	local titulo = etiqueta(f, r.icono .. " " .. r.nombre, UDim2.new(1, -140, 0, 26), UDim2.fromOffset(10, 4))
	titulo.TextXAlignment = Enum.TextXAlignment.Left
	local costo = etiqueta(f, "", UDim2.new(1, -140, 0, 26), UDim2.fromOffset(10, 34))
	costo.TextXAlignment = Enum.TextXAlignment.Left
	local b = boton(f, "Fabricar", UDim2.fromOffset(118, 50), UDim2.new(1, -126, 0, 8), Color3.fromRGB(70, 150, 80))
	b.Activated:Connect(function()
		Remotos.Fabricar:FireServer(r.id)
	end)
	table.insert(filas, { receta = r, costo = costo, boton = b })
end

local function actualizarMenu()
	local nivel = numeroAtributo("Nivel")
	for _, f in filas do
		local r = f.receta
		local partes = {}
		local alcanza = true
		for material, n in r.costo do
			local tengo = numeroAtributo(material)
			if tengo < n then
				alcanza = false
			end
			table.insert(partes, (ICONO_MATERIAL[material] or material) .. tengo .. "/" .. n)
		end
		table.sort(partes)
		local yaLaTiene = (r.tipo == "arma" or r.tipo == "equipo") and tieneObjeto(r.id)
		if nivel < r.nivel then
			f.costo.Text = "🔒 Nivel " .. r.nivel .. " · " .. r.descripcion
			f.boton.Text = "🔒"
			f.boton.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
		elseif yaLaTiene then
			f.costo.Text = "✔ Ya la tienes"
			f.boton.Text = "✔"
			f.boton.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
		else
			f.costo.Text = table.concat(partes, "  ") .. " · " .. r.descripcion
			f.boton.Text = "Fabricar"
			f.boton.BackgroundColor3 = if alcanza then Color3.fromRGB(70, 150, 80) else Color3.fromRGB(120, 100, 80)
		end
	end
end

function tieneObjeto(id: string): boolean
	return table.find(string.split(textoAtributo("Objetos"), ","), id) ~= nil
end

local function abrirMenu(abrir: boolean)
	menu.Visible = abrir
	if abrir then
		actualizarMenu()
	end
end
cerrar.Activated:Connect(function()
	abrirMenu(false)
end)

-- Botón grande "🔨 Fabricar" (siempre visible, arriba a la derecha)
local botonFabricar = boton(gui, "🔨 Fabricar", UDim2.fromOffset(150, 56), UDim2.new(1, -162, 0, 70), Color3.fromRGB(200, 110, 40))

-- ===================== Botones táctiles =====================
local tactil = Instance.new("Frame")
tactil.Size = UDim2.fromOffset(240, 260)
tactil.AnchorPoint = Vector2.new(1, 1)
tactil.Position = UDim2.new(1, -16, 1, -130) -- encima del botón de salto de Roblox
tactil.BackgroundTransparency = 1
tactil.Parent = gui
local botonAtacar = boton(tactil, "⚔️", UDim2.fromOffset(110, 110), UDim2.new(1, -110, 1, -110), Color3.fromRGB(200, 70, 60))
local botonCorrer = boton(tactil, "🏃", UDim2.fromOffset(76, 76), UDim2.new(1, -200, 1, -86), Color3.fromRGB(70, 130, 200))
local botonBloquear = boton(tactil, "🛡️", UDim2.fromOffset(76, 76), UDim2.new(1, -200, 1, -172), Color3.fromRGB(120, 120, 140))
local botonEsquivar = boton(tactil, "🌀", UDim2.fromOffset(70, 70), UDim2.new(1, -104, 1, -186), Color3.fromRGB(120, 80, 170))
local botonNido = boton(tactil, "🪺", UDim2.fromOffset(56, 56), UDim2.new(1, -60, 1, -256), Color3.fromRGB(150, 120, 90))

local function mostrarTactil()
	tactil.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(mostrarTactil)
mostrarTactil()

-- ===================== Acciones (Input Action System) =====================
local contexto = Instance.new("InputContext")
contexto.Name = "Juego"
contexto.Priority = 1000

local function accion(nombre: string, enlaces: { { tecla: Enum.KeyCode?, ui: GuiButton? } }): InputAction
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	for i, enlace in enlaces do
		local b = Instance.new("InputBinding")
		b.Name = nombre .. i
		if enlace.tecla then
			b.KeyCode = enlace.tecla
		end
		if enlace.ui then
			b.UIButton = enlace.ui
		end
		b.Parent = a
	end
	a.Parent = contexto
	return a
end

local atacar = accion("Atacar", {
	{ tecla = Enum.KeyCode.MouseLeftButton },
	{ tecla = Enum.KeyCode.ButtonR2 },
	{ ui = botonAtacar },
})
local correr = accion("Correr", {
	{ tecla = Enum.KeyCode.LeftShift },
	{ tecla = Enum.KeyCode.ButtonL3 },
	{ ui = botonCorrer },
})
local mochila = accion("Fabricar", {
	{ tecla = Enum.KeyCode.I },
	{ tecla = Enum.KeyCode.ButtonY },
	{ ui = botonFabricar },
})
local bloquear = accion("Bloquear", {
	{ tecla = Enum.KeyCode.MouseRightButton },
	{ tecla = Enum.KeyCode.F },
	{ tecla = Enum.KeyCode.ButtonL2 },
	{ ui = botonBloquear },
})
local esquivar = accion("Esquivar", {
	{ tecla = Enum.KeyCode.Q },
	{ tecla = Enum.KeyCode.ButtonB },
	{ ui = botonEsquivar },
})
local nido = accion("Nido", {
	{ tecla = Enum.KeyCode.B },
	{ tecla = Enum.KeyCode.DPadUp },
	{ ui = botonNido },
})
contexto.Parent = jugador:WaitForChild("PlayerScripts")

local function escribiendo(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil
end

atacar.Pressed:Connect(function()
	if escribiendo() or menu.Visible then
		return
	end
	Remotos.Atacar:FireServer()
end)
correr.Pressed:Connect(function()
	if not escribiendo() then
		Remotos.Correr:FireServer(true)
	end
end)
correr.Released:Connect(function()
	Remotos.Correr:FireServer(false)
end)
mochila.Pressed:Connect(function()
	if not escribiendo() then
		abrirMenu(not menu.Visible)
	end
end)
-- Bloquear: mientras lo mantienes, caminas lento y paras el daño de frente
local escudoVisible: BillboardGui? = nil
local function ponerBloqueo(activo: boolean)
	Remotos.Bloquear:FireServer(activo)
	botonBloquear.BackgroundColor3 = if activo then Color3.fromRGB(200, 200, 230) else Color3.fromRGB(120, 120, 140)
	local viejo = escudoVisible
	if viejo then
		viejo:Destroy()
		escudoVisible = nil
	end
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if activo and raiz then
		local b = Instance.new("BillboardGui")
		b.Size = UDim2.fromOffset(40, 40)
		b.StudsOffset = Vector3.new(0, 3.5, 0)
		b.Adornee = raiz
		b.Parent = gui
		etiqueta(b, "🛡️", UDim2.fromScale(1, 1), UDim2.new())
		escudoVisible = b
	end
end
bloquear.Pressed:Connect(function()
	if not escribiendo() then
		ponerBloqueo(true)
	end
end)
bloquear.Released:Connect(function()
	ponerBloqueo(false)
end)

-- Esquivar: el personaje es del jugador, así que el rodar se hace aquí;
-- el servidor valida y da la invulnerabilidad breve.
local ultimaEsquiva = 0
esquivar.Pressed:Connect(function()
	if escribiendo() or menu.Visible then
		return
	end
	local personaje = jugador.Character
	local h = personaje and personaje:FindFirstChildOfClass("Humanoid")
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if not (h and raiz and raiz:IsA("BasePart")) or h.Health <= 0 then
		return
	end
	local ahora = os.clock()
	if ahora - ultimaEsquiva < Config.Defensa.EsquivarEspera or numeroAtributo("Energia") < Config.Defensa.EsquivarEnergia then
		return
	end
	ultimaEsquiva = ahora
	local dir = h.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = -raiz.CFrame.LookVector -- quieto: rueda hacia atrás
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	Remotos.Esquivar:FireServer()
	local ancla = Instance.new("Attachment")
	ancla.Parent = raiz
	local empuje = Instance.new("LinearVelocity")
	empuje.Attachment0 = ancla
	empuje.RelativeTo = Enum.ActuatorRelativeTo.World
	empuje.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	empuje.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	empuje.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	empuje.PlaneVelocity = Vector2.new(dir.X, dir.Z) * Config.Defensa.EsquivarVelocidad
	empuje.MaxForce = 1e6
	empuje.Parent = raiz
	botonEsquivar.BackgroundColor3 = Color3.fromRGB(70, 50, 100)
	task.delay(Config.Defensa.EsquivarDuracion, function()
		empuje:Destroy()
		ancla:Destroy()
	end)
	task.delay(Config.Defensa.EsquivarEspera, function()
		botonEsquivar.BackgroundColor3 = Color3.fromRGB(120, 80, 170)
	end)
end)

nido.Pressed:Connect(function()
	if not escribiendo() then
		Remotos.Fabricar:FireServer("Nido")
	end
end)

-- Ayuda de teclas en PC
local ayuda = etiqueta(
	gui,
	"Clic: atacar · Clic der./F: bloquear · Q: esquivar · Shift: correr · I: fabricar · B: nido · 1-4: objetos",
	UDim2.fromOffset(700, 22),
	UDim2.new(0.5, -350, 1, -30)
)
ayuda.TextTransparency = 0.2
local function mostrarAyuda()
	ayuda.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(mostrarAyuda)
mostrarAyuda()

-- ===================== Flecha de misión =====================
local flecha = Instance.new("BillboardGui")
flecha.Name = "FlechaMision"
flecha.Size = UDim2.fromOffset(60, 80)
flecha.StudsOffset = Vector3.new(0, 5, 0)
flecha.AlwaysOnTop = true
flecha.Enabled = false
flecha.Parent = gui
local flechaTexto = etiqueta(flecha, "⬇️", UDim2.fromScale(1, 0.7), UDim2.new())
local flechaDist = etiqueta(flecha, "", UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7))

local objetivoActual: Instance? = nil
local adorno: BasePart? = nil
local function buscarObjetivo()
	local nombre = textoAtributo("Objetivo")
	objetivoActual = if nombre ~= "" then workspace:FindFirstChild(nombre, true) else nil
	local o = objetivoActual
	local parte: BasePart? = nil
	if o and o:IsA("Model") then
		parte = o.PrimaryPart
	elseif o and o:IsA("BasePart") then
		parte = o
	end
	adorno = parte
	if parte then
		flecha.Adornee = parte
	end
	flecha.Enabled = parte ~= nil
end

-- ===================== Actualizar todo =====================
local pulso: Tween? = nil
local function actualizarMision()
	local texto = textoAtributo("MisionTexto")
	misionTexto.Text = if texto ~= "" then "🎯 " .. texto else ""
	mision.Visible = texto ~= ""
	-- el botón de fabricar late mientras la misión es fabricar la espada
	local p = pulso
	if p then
		p:Cancel()
		pulso = nil
		botonFabricar.Size = UDim2.fromOffset(150, 56)
	end
	local m = Config.Misiones[numeroAtributo("Mision")]
	if m and m.id == "espada" then
		local t = TweenService:Create(
			botonFabricar,
			TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Size = UDim2.fromOffset(170, 64) }
		)
		t:Play()
		pulso = t
	end
	buscarObjetivo()
end

local function actualizarNivel()
	nivelTexto.Text = "Nivel " .. numeroAtributo("Nivel")
	local falta = numeroAtributo("ExpParaSubir")
	if falta > 0 then
		ponerExp(numeroAtributo("ExpEnNivel"), falta, nil)
	else
		ponerExp(1, 1, "Nivel máximo de esta versión")
	end
end

local function actualizarMateriales()
	for id, t in textosMaterial do
		t.Text = (ICONO_MATERIAL[id] or "") .. numeroAtributo(id)
	end
	for id, caja in cajasTrofeo do
		caja.Visible = numeroAtributo(id) > 0
	end
	if menu.Visible then
		actualizarMenu()
	end
end

jugador.AttributeChanged:Connect(function(nombre)
	if nombre == "MisionTexto" or nombre == "Objetivo" or nombre == "Mision" then
		actualizarMision()
	elseif nombre == "Nivel" or nombre == "ExpEnNivel" or nombre == "ExpParaSubir" then
		actualizarNivel()
		if menu.Visible then
			actualizarMenu()
		end
	elseif nombre == "Energia" then
		ponerEnergia(numeroAtributo("Energia"), Config.Energia.Maxima, nil)
	else
		actualizarMateriales()
	end
end)
actualizarMision()
actualizarNivel()
actualizarMateriales()
ponerEnergia(numeroAtributo("Energia"), Config.Energia.Maxima, nil)

local function conectarPersonaje(personaje: Model)
	local h = personaje:WaitForChild("Humanoid") :: Humanoid
	local function vida()
		ponerVida(h.Health, h.MaxHealth, nil)
	end
	h.HealthChanged:Connect(vida)
	h:GetPropertyChangedSignal("MaxHealth"):Connect(vida)
	vida()
	personaje.ChildAdded:Connect(function()
		if menu.Visible then
			actualizarMenu()
		end
	end)
	task.delay(1, buscarObjetivo)
end
jugador.CharacterAdded:Connect(conectarPersonaje)
if jugador.Character then
	task.spawn(conectarPersonaje, jugador.Character)
end

-- El objetivo puede aparecer después (la hormiga del tutorial, la migaja): se busca seguido.
task.spawn(function()
	while true do
		task.wait(0.5)
		if textoAtributo("Objetivo") ~= "" and (not objetivoActual or not objetivoActual.Parent) then
			buscarObjetivo()
		end
		local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
		local a = adorno
		if raiz and raiz:IsA("BasePart") and a then
			local d = (a.Position - raiz.Position).Magnitude
			flechaDist.Text = math.floor(d) .. " m"
			flechaTexto.Visible = d > 6
		end
	end
end)

-- El clip del tutorial sólo brilla para quien aún no lo ha tomado.
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa")
	local clip = mapa:WaitForChild("ClipInicial") :: BasePart
	local function ver()
		local enTutorial = numeroAtributo("Mision") <= 1
		clip.LocalTransparencyModifier = if enTutorial then 0 else 1
		for _, d in clip:GetChildren() do
			if d:IsA("Sparkles") then
				d.Enabled = enTutorial
			elseif d:IsA("PointLight") then
				d.Enabled = enTutorial
			end
		end
	end
	jugador:GetAttributeChangedSignal("Mision"):Connect(ver)
	ver()
end)

-- ===================== Efectos =====================
-- Número de daño que sube y se desvanece
Remotos.Golpe.OnClientEvent:Connect(function(pos: unknown, texto: unknown)
	if typeof(pos) ~= "Vector3" or type(texto) ~= "string" then
		return
	end
	local ancla = Instance.new("Part")
	ancla.Anchored = true
	ancla.CanCollide = false
	ancla.CanQuery = false
	ancla.Transparency = 1
	ancla.Size = Vector3.one
	ancla.Position = pos
	ancla.Parent = workspace
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(120, 34)
	b.AlwaysOnTop = true
	b.Parent = ancla
	local t = etiqueta(b, texto, UDim2.fromScale(1, 1), UDim2.new())
	t.TextColor3 = Color3.fromRGB(255, 230, 120)
	TweenService:Create(b, TweenInfo.new(0.6), { StudsOffset = Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.65, function()
		ancla:Destroy()
	end)
end)

-- ===================== Jefe: barra de vida y polvo =====================
local barraJefe = Instance.new("Frame")
barraJefe.AnchorPoint = Vector2.new(0.5, 0)
barraJefe.Size = UDim2.fromOffset(420, 52)
barraJefe.Position = UDim2.new(0.5, 0, 0, 64)
barraJefe.BackgroundTransparency = 1
barraJefe.Visible = false
barraJefe.Parent = gui
local nombreJefe = etiqueta(barraJefe, "", UDim2.new(1, 0, 0, 22), UDim2.new())
local ponerVidaJefe = barra(barraJefe, UDim2.fromOffset(0, 26), Color3.fromRGB(200, 60, 160), "👑")

local polvo = Instance.new("Frame")
polvo.Size = UDim2.fromScale(1, 1)
polvo.BackgroundColor3 = Color3.fromRGB(165, 155, 145)
polvo.BackgroundTransparency = 0.15
polvo.Visible = false
polvo.ZIndex = 0
polvo.Parent = gui

-- aviso de telaraña: vas más lento un momento
local enredado = etiqueta(gui, "🕸️ ¡Enredado! Vas más lento", UDim2.fromOffset(320, 30), UDim2.new(0.5, -160, 1, -170))
enredado.TextColor3 = Color3.fromRGB(230, 230, 240)
enredado.Visible = false

-- cada momento: muestra la barra del jefe si peleas cerca (y baja los avisos) y el polvo si estás dentro
task.spawn(function()
	while true do
		task.wait(0.15)
		local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
		local pos = if raiz and raiz:IsA("BasePart") then raiz.Position else nil

		-- el jefe, subjefe o jefe errante peleando más cerca (publican Nombre, Vida y VidaMax)
		local enemigos = workspace:FindFirstChild("Enemigos")
		local mostrar = false
		if enemigos and pos then
			local mejor: Model? = nil
			local mejorDist = 220
			for _, m in enemigos:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("Peleando") == true and m.PrimaryPart then
					local d = (m.PrimaryPart.Position - pos).Magnitude
					if d < mejorDist then
						mejor, mejorDist = m, d
					end
				end
			end
			if mejor then
				local vida = mejor:GetAttribute("Vida")
				local maximo = mejor:GetAttribute("VidaMax")
				local nombre = mejor:GetAttribute("Nombre")
				if type(vida) == "number" and type(maximo) == "number" and maximo > 0 then
					mostrar = true
					ponerVidaJefe(vida, maximo, nil)
					nombreJefe.Text = if type(nombre) == "string" then nombre else ""
				end
			end
		end
		barraJefe.Visible = mostrar
		avisos.Position = UDim2.new(0.5, 0, 0, if mostrar then 122 else 70)

		local dentro = false
		local efectos = workspace:FindFirstChild("EfectosJefe")
		if efectos and pos then
			for _, nube in efectos:GetChildren() do
				if nube:IsA("BasePart") and (nube.Position - pos).Magnitude < nube.Size.X / 2 then
					dentro = true
					break
				end
			end
		end
		polvo.Visible = dentro
		local atascado = jugador:GetAttribute("Atascado") == true
		enredado.Visible = atascado or jugador:GetAttribute("Enredado") == true
		enredado.Text = if atascado then "🔩 ¡Atascado! Rueda 🌀 para soltarte" else "🕸️ ¡Enredado! Vas más lento"
	end
end)

-- Destello verde del rayo encogedor la primera vez (espera a que el servidor cargue la partida)
local espera = 0
while jugador:GetAttribute("Mision") == nil and espera < 15 do
	espera += task.wait(0.2)
end
if numeroAtributo("Mision") == 1 then
	local destello = Instance.new("Frame")
	destello.Size = UDim2.fromScale(1, 1)
	destello.BackgroundColor3 = Color3.fromRGB(140, 255, 160)
	destello.ZIndex = 10
	destello.Parent = gui
	local titulo = etiqueta(destello, "¡ZZZAP! … ¿Por qué todo es tan GRANDE?", UDim2.fromScale(0.8, 0.12), UDim2.fromScale(0.1, 0.44))
	titulo.TextColor3 = Color3.fromRGB(20, 60, 30)
	titulo.TextStrokeTransparency = 1
	titulo.ZIndex = 11
	task.wait(1.6)
	TweenService:Create(destello, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
	local t = TweenService:Create(titulo, TweenInfo.new(1.2), { TextTransparency = 1 })
	t:Play()
	t.Completed:Wait()
	destello:Destroy()
end

