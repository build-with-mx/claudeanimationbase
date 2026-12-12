--!strict
-- Habilidades en la pantalla: menú para aprender y equipar (H, 🌟 o cruceta abajo) y los dos botones
-- de uso (Z y X en PC, R1 y L1 en control, botones grandes en celular).
-- El servidor decide si se puede; cuando dice que sí, aquí se hace el movimiento (impulso, saltos, planeo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Remotos = require(Compartido:WaitForChild("Remotos"))

local jugador = Players.LocalPlayer
local FUENTE = Enum.Font.FredokaOne
local BLANCO = Color3.new(1, 1, 1)
local OSCURO = Color3.fromRGB(30, 26, 24)
local GRIS = Color3.fromRGB(90, 90, 90)

local function texto(nombre: string): string
	local v = jugador:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end

local function numero(nombre: string): number
	local v = jugador:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end

local function aprendidas(): { string }
	local t = texto("Habilidades")
	return if t == "" then {} else string.split(t, ",")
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

local function etiqueta(padre: Instance, t: string, tam: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = tam
	l.Position = pos
	l.Text = t
	l.Font = FUENTE
	l.TextScaled = true
	l.TextColor3 = BLANCO
	l.TextStrokeTransparency = 0.5
	l.Parent = padre
	return l
end

local function boton(padre: Instance, t: string, tam: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = tam
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = t
	b.Font = FUENTE
	b.TextScaled = true
	b.TextColor3 = BLANCO
	b.TextStrokeTransparency = 0.4
	b.Parent = padre
	esquinas(b, 10)
	borde(b, 2)
	return b
end

-- ===================== Pantalla =====================
local gui = Instance.new("ScreenGui")
gui.Name = "Habilidades"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 2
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

-- Botón para abrir el menú (debajo de 🔨 Fabricar)
local botonMenu = boton(gui, "🌟 Habilidades", UDim2.fromOffset(150, 50), UDim2.new(1, -162, 0, 132), Color3.fromRGB(150, 90, 200))
local aviso = etiqueta(botonMenu, "", UDim2.fromOffset(26, 26), UDim2.new(1, -14, 0, -12))
aviso.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
aviso.BackgroundTransparency = 0
esquinas(aviso, 13)

-- Los dos botones de uso (abajo a la derecha, a la izquierda de los botones táctiles)
local barraUso = Instance.new("Frame")
barraUso.AnchorPoint = Vector2.new(1, 1)
barraUso.Size = UDim2.fromOffset(156, 76)
barraUso.Position = UDim2.new(1, -262, 1, -140)
barraUso.BackgroundTransparency = 1
barraUso.Parent = gui

type Casilla = { boton: TextButton, tecla: TextLabel, espera: TextLabel }
local casillas: { Casilla } = {}
for i = 1, 2 do
	local b = boton(barraUso, "", UDim2.fromOffset(72, 72), UDim2.fromOffset((i - 1) * 82, 2), Color3.fromRGB(110, 80, 160))
	local tecla = etiqueta(b, "", UDim2.fromOffset(26, 20), UDim2.fromOffset(2, 50))
	local espera = etiqueta(b, "", UDim2.fromScale(1, 1), UDim2.new())
	espera.BackgroundColor3 = OSCURO
	espera.BackgroundTransparency = 0.35
	espera.Visible = false
	esquinas(espera, 10)
	casillas[i] = { boton = b, tecla = tecla, espera = espera }
end

local function ponerTeclas()
	local tactil = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local mando = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	casillas[1].tecla.Text = if tactil then "" elseif mando then "R1" else "Z"
	casillas[2].tecla.Text = if tactil then "" elseif mando then "L1" else "X"
	botonMenu.Text = if tactil then "🌟 Habilidades" elseif mando then "🌟 Habilidades ⬇" else "🌟 Habilidades (H)"
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ponerTeclas)
ponerTeclas()

-- ===================== Menú =====================
local menu = Instance.new("Frame")
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Size = UDim2.fromOffset(600, 420)
menu.Position = UDim2.fromScale(0.5, 0.52)
menu.BackgroundColor3 = Color3.fromRGB(45, 35, 60)
menu.Visible = false
menu.Parent = gui
esquinas(menu, 16)
borde(menu, 4)
local titulo = etiqueta(menu, "🌟 Habilidades", UDim2.new(1, -330, 0, 40), UDim2.fromOffset(16, 8))
titulo.TextXAlignment = Enum.TextXAlignment.Left
local repartir = boton(menu, "♻️ Repartir otra vez", UDim2.fromOffset(200, 40), UDim2.new(1, -264, 0, 10), Color3.fromRGB(110, 100, 90))
local cerrar = boton(menu, "✖", UDim2.fromOffset(44, 44), UDim2.new(1, -54, 0, 8), Color3.fromRGB(170, 60, 50))
local ayuda = etiqueta(menu, "1 punto por cada nivel. Llevas 2 equipadas. Repartir otra vez: sólo en el campamento.", UDim2.new(1, -24, 0, 20), UDim2.new(0, 12, 1, -28))
ayuda.TextColor3 = Color3.fromRGB(210, 200, 230)

type Tarjeta = { h: Config.Habilidad, estado: TextLabel, accion: TextButton, a1: TextButton, a2: TextButton }
local tarjetas: { Tarjeta } = {}
for c, rama in Config.Ramas do
	local columna = Instance.new("Frame")
	columna.Size = UDim2.fromOffset(186, 330)
	columna.Position = UDim2.fromOffset(12 + (c - 1) * 194, 56)
	columna.BackgroundColor3 = rama.color
	columna.BackgroundTransparency = 0.55
	columna.Parent = menu
	esquinas(columna, 12)
	etiqueta(columna, rama.icono .. " " .. rama.nombre, UDim2.new(1, -10, 0, 28), UDim2.fromOffset(5, 4))
	local fila = 0
	for _, h in Config.Habilidades do
		if h.rama == rama.id then
			local t = Instance.new("Frame")
			t.Size = UDim2.new(1, -12, 0, 94)
			t.Position = UDim2.fromOffset(6, 36 + fila * 98)
			t.BackgroundColor3 = OSCURO
			t.BackgroundTransparency = 0.25
			t.Parent = columna
			esquinas(t, 10)
			local nombre = etiqueta(t, h.icono .. " " .. h.nombre, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 2))
			nombre.TextXAlignment = Enum.TextXAlignment.Left
			local estado = etiqueta(t, h.descripcion, UDim2.new(1, -8, 0, 36), UDim2.fromOffset(4, 24))
			estado.TextXAlignment = Enum.TextXAlignment.Left
			estado.TextWrapped = true
			estado.TextColor3 = Color3.fromRGB(225, 220, 235)
			local accion = boton(t, "Aprender", UDim2.new(1, -8, 0, 28), UDim2.fromOffset(4, 62), Color3.fromRGB(70, 150, 80))
			local a1 = boton(t, "→ 1", UDim2.new(0.5, -6, 0, 28), UDim2.fromOffset(4, 62), Color3.fromRGB(110, 80, 160))
			local a2 = boton(t, "→ 2", UDim2.new(0.5, -6, 0, 28), UDim2.new(0.5, 2, 0, 62), Color3.fromRGB(110, 80, 160))
			accion.Activated:Connect(function()
				Remotos.Aprender:FireServer(h.id)
			end)
			a1.Activated:Connect(function()
				Remotos.Equipar:FireServer(h.id, 1)
			end)
			a2.Activated:Connect(function()
				Remotos.Equipar:FireServer(h.id, 2)
			end)
			table.insert(tarjetas, { h = h, estado = estado, accion = accion, a1 = a1, a2 = a2 })
			fila += 1
		end
	end
end

local function actualizar()
	local mias = aprendidas()
	local nivel = numero("Nivel")
	local puntos = numero("PuntosHabilidad")
	local e1, e2 = texto("Equipada1"), texto("Equipada2")
	titulo.Text = "🌟 Habilidades · Puntos: " .. puntos
	aviso.Text = tostring(puntos)
	aviso.Visible = puntos > 0
	for _, t in tarjetas do
		local h = t.h
		local la = table.find(mias, h.id) ~= nil
		t.accion.Visible = not la
		t.a1.Visible = la
		t.a2.Visible = la
		if la then
			t.a1.Text = if e1 == h.id then "✔ 1" else "→ 1"
			t.a2.Text = if e2 == h.id then "✔ 2" else "→ 2"
			t.a1.BackgroundColor3 = if e1 == h.id then Color3.fromRGB(200, 160, 40) else Color3.fromRGB(110, 80, 160)
			t.a2.BackgroundColor3 = if e2 == h.id then Color3.fromRGB(200, 160, 40) else Color3.fromRGB(110, 80, 160)
		else
			local falta = h.requiere and not table.find(mias, h.requiere)
			if nivel < h.nivel then
				t.accion.Text = "🔒 Nivel " .. h.nivel
				t.accion.BackgroundColor3 = GRIS
			elseif falta then
				local previa = Config.habilidad(h.requiere or "")
				t.accion.Text = "🔒 Antes: " .. (if previa then previa.icono else "")
				t.accion.BackgroundColor3 = GRIS
			else
				t.accion.Text = "Aprender (1 ⭐)"
				t.accion.BackgroundColor3 = if puntos > 0 then Color3.fromRGB(70, 150, 80) else Color3.fromRGB(120, 100, 80)
			end
		end
	end
	-- botones de uso
	for i, cas in casillas do
		local id = if i == 1 then e1 else e2
		local h = Config.habilidad(id)
		cas.boton.Text = if h then h.icono else ""
		barraUso.Visible = e1 ~= "" or e2 ~= ""
		cas.boton.Visible = h ~= nil
	end
end
for _, nombre in { "Habilidades", "Equipada1", "Equipada2", "PuntosHabilidad", "Nivel" } do
	jugador:GetAttributeChangedSignal(nombre):Connect(actualizar)
end
actualizar()

local function abrir(si: boolean)
	menu.Visible = si
	if si then
		actualizar()
	end
end
cerrar.Activated:Connect(function()
	abrir(false)
end)
repartir.Activated:Connect(function()
	Remotos.Olvidar:FireServer()
end)

-- ===================== Usar =====================
local listaEn: { [string]: number } = {} -- id -> os.clock() en que vuelve a estar lista

local function partes(): (Humanoid?, BasePart?)
	local c = jugador.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and r:IsA("BasePart") and h.Health > 0 then
		return h, r
	end
	return nil, nil
end

local function pedir(casilla: number)
	if UserInputService:GetFocusedTextBox() or menu.Visible then
		return
	end
	local id = texto(if casilla == 1 then "Equipada1" else "Equipada2")
	if id == "" or os.clock() < (listaEn[id] or 0) then
		return
	end
	Remotos.Habilidad:FireServer(casilla)
end

-- El servidor aceptó: hacer el movimiento que toque.
Remotos.UsarHabilidad.OnClientEvent:Connect(function(id: unknown, espera: unknown)
	if type(id) ~= "string" or type(espera) ~= "number" then
		return
	end
	listaEn[id] = os.clock() + espera
	local hab = Config.habilidad(id)
	local h, r = partes()
	if not hab or not h or not r then
		return
	end
	if id == "Impulso" then
		local dir = h.MoveDirection
		if dir.Magnitude < 0.1 then
			dir = r.CFrame.LookVector
		end
		dir = Vector3.new(dir.X, 0, dir.Z).Unit
		local ancla = Instance.new("Attachment")
		ancla.Parent = r
		local empuje = Instance.new("LinearVelocity")
		empuje.Attachment0 = ancla
		empuje.RelativeTo = Enum.ActuatorRelativeTo.World
		empuje.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		empuje.PrimaryTangentAxis = Vector3.new(1, 0, 0)
		empuje.SecondaryTangentAxis = Vector3.new(0, 0, 1)
		empuje.PlaneVelocity = Vector2.new(dir.X, dir.Z) * (hab.fuerza or 85)
		empuje.MaxForce = 1e6
		empuje.Parent = r
		task.delay(hab.duracion or 0.35, function()
			empuje:Destroy()
			ancla:Destroy()
		end)
	elseif id == "Supersalto" or id == "Aplastar" then
		local subida = if id == "Supersalto" then (hab.fuerza or 95) else 45
		h:ChangeState(Enum.HumanoidStateType.Jumping)
		task.defer(function()
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, subida, v.Z)
		end)
	elseif id == "Planeo" then
		local fin = os.clock() + (hab.duracion or 6)
		local conexion: RBXScriptConnection
		conexion = RunService.Heartbeat:Connect(function()
			local _, r2 = partes()
			if not r2 or os.clock() > fin then
				conexion:Disconnect()
				return
			end
			local v = r2.AssemblyLinearVelocity
			if v.Y < -8 then
				r2.AssemblyLinearVelocity = Vector3.new(v.X, -8, v.Z)
			end
		end)
	end
end)

-- Cuenta atrás sobre los botones
task.spawn(function()
	while true do
		task.wait(0.1)
		for i, cas in casillas do
			local id = texto(if i == 1 then "Equipada1" else "Equipada2")
			local falta = (listaEn[id] or 0) - os.clock()
			cas.espera.Visible = falta > 0
			if falta > 0 then
				cas.espera.Text = tostring(math.ceil(falta))
			end
		end
	end
end)

-- ===================== Controles (Input Action System) =====================
local contexto = Instance.new("InputContext")
contexto.Name = "Habilidades"
contexto.Priority = 1000

local function accion(nombre: string, teclas: { Enum.KeyCode }, ui: GuiButton): InputAction
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	for i, k in teclas do
		local b = Instance.new("InputBinding")
		b.Name = nombre .. i
		b.KeyCode = k
		b.Parent = a
	end
	local b = Instance.new("InputBinding")
	b.Name = nombre .. "Boton"
	b.UIButton = ui
	b.Parent = a
	a.Parent = contexto
	return a
end

local usar1 = accion("Habilidad1", { Enum.KeyCode.Z, Enum.KeyCode.ButtonR1 }, casillas[1].boton)
local usar2 = accion("Habilidad2", { Enum.KeyCode.X, Enum.KeyCode.ButtonL1 }, casillas[2].boton)
local abrirMenu = accion("MenuHabilidades", { Enum.KeyCode.H, Enum.KeyCode.DPadDown }, botonMenu)
contexto.Parent = jugador:WaitForChild("PlayerScripts")

usar1.Pressed:Connect(function()
	pedir(1)
end)
usar2.Pressed:Connect(function()
	pedir(2)
end)
abrirMenu.Pressed:Connect(function()
	if not UserInputService:GetFocusedTextBox() then
		abrir(not menu.Visible)
	end
end)
