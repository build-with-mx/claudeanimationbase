--!strict
-- La nota de novedades: quien ya había jugado ve una sola vez qué cambió desde su última partida. Sale en el refugio, cuando ya se quitó la
-- portada y no hay nada más encima, y se cierra con un toque. Qué dice está en shared/Novedades; para volver a leerlo, menú → Guía.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Lista = require(Compartido:WaitForChild("Novedades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Dialogo = require(script.Parent:WaitForChild("Dialogo"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Kit = require(script.Parent:WaitForChild("Menu"):WaitForChild("Kit"))

local yo = Players.LocalPlayer
local Novedades = {}
local CABEN = 4 -- renglones en la nota: si le faltan más, los más nuevos
local ANCHO, CHICO = 600, 800 -- lo más ancho de la nota; en una pantalla muy chica se estira, y su letra crece para que se lea igual
local velo = Piezas.pantalla("NovedadesVelo", 2, Enum.ScreenInsets.None) -- lo que oscurece el mundo: hasta las orillas
local gui = Piezas.pantalla("Novedades", 3, Enum.ScreenInsets.CoreUISafeInsets)
velo.Enabled, gui.Enabled = false, false
local abierta, desde = false, 0
local LEE = 0.7 -- recién salida no se cierra: quien iba saltando o pegando la quitaría sin querer

local teclas = Instance.new("InputContext")
teclas.Name, teclas.Priority, teclas.Sink, teclas.Enabled = "Novedades", 1200, true, false
local enterado = Instance.new("InputAction")
enterado.Name, enterado.Type = "Enterado", Enum.InputActionType.Bool
for _, k in { Enum.KeyCode.Return, Enum.KeyCode.Space, Enum.KeyCode.E, Enum.KeyCode.ButtonB } do
	local b = Instance.new("InputBinding")
	b.KeyCode = k
	b.Parent = enterado
end
enterado.Parent = teclas
teclas.Parent = script.Parent

function Novedades.abierto(): boolean
	return abierta
end

local function porVer(): { Lista.Novedad }
	local visto, r = yo:GetAttribute("Novedades"), {} :: { Lista.Novedad }
	if type(visto) == "number" then
		for i = #Lista, visto + 1, -1 do
			for _, x in Lista[i] do
				if #r < CABEN then
					table.insert(r, x)
				end
			end
		end
	end
	return r
end

local function enterarse()
	if os.clock() - desde > LEE then
		Novedades.cerrar()
	end
end
-- Cuántos renglones ocupa, medido con las letras del tamaño en que las ve cada quien (en Roblox se pueden agrandar).
local function renglones(t: string, ancho: number, tam: number): number
	local mide = TextService:GetTextSize(Idioma.di(t), math.floor(Kit.px(Kit.tam(tam))), Enum.Font.Oswald, Vector2.new(1e5, 1e5)).X
	return math.max(1, math.ceil(mide * 1.04 / Kit.px(ancho)))
end
local function pintar(entra: boolean)
	velo:ClearAllChildren()
	gui:ClearAllChildren()
	if not abierta then
		return
	end
	local son, v = porVer(), gui.AbsoluteSize
	local tactil = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local w, h, boton, tam, aire = 0, 0, 46, 17, 11
	local altos: { number } = {}
	for _, e in { 3, 2.5, 2, 1.5, 1, 0.75, 0.5 } do -- la escala más grande en la que cabe
		Kit.E = e
		w, boton = math.min(v.X / e - 16, if e < 1 then CHICO else ANCHO), if tactil then math.max(46, 48 / e) else 46
		if e < 1 then
			tam, aire = 19, 6
		end
		h = 38 + boton + 16
		for i, x in son do
			altos[i] = tam + 5 + renglones(x.texto, w - 32 - 50, tam) * (tam + 1) + aire
			h += altos[i]
		end
		if v.X / e >= 700 and h + 26 <= v.Y / e then
			break
		end
	end
	local vw, vh = v.X / Kit.E, v.Y / Kit.E
	local fondo = Kit.zona(velo, 0, 0, 10, 10, nil) -- se come los toques: detrás de la nota no se pega ni se camina
	fondo.Name, fondo.Modal, fondo.Size, fondo.Selectable = "Velo", true, UDim2.fromScale(1, 1), false
	fondo.BackgroundColor3, fondo.BackgroundTransparency = Piezas.TINTA, 0.4
	local caja = Kit.caja(gui, (vw - w) / 2, math.max(16, (vh - h + 16) / 2), w, h)
	caja.Name = "Nota"
	Kit.pieza(caja, "Losa", 0, 0, w, h)
	local titulo = Idioma.di("Novedades")
	local placa = (utf8.len(titulo) or #titulo) * 16 + 64
	local t = Kit.caja(caja, (w - placa) / 2, -16, placa, 36)
	t.Name, t.ZIndex = "Titulo", 2
	Kit.pieza(t, "LosaLisa", 0, 0, placa, 36)
	Kit.icono(t, "Novedades", 8, 2, 32)
	Kit.titulo(t, titulo, 42, 11, placa - 56, Kit.ORO)
	local y = 32
	for i, x in son do
		local f = Kit.caja(caja, 16, y, w - 32, altos[i])
		f.Name = "Novedad"
		if i > 1 then
			Kit.liso(f, 6, -aire / 2 - 1, w - 32 - 12, 2, Kit.HUECO)
		end
		Kit.icono(f, x.icono, 6, (altos[i] - aire - 32) / 2, 32)
		Kit.texto(f, x.titulo, 50, 1, w - 32 - 50, tam + 4, tam + 2, Kit.ORO).Name = "Que"
		Kit.texto(f, x.texto, 50, tam + 5, w - 32 - 50, altos[i] - tam - 5 - aire, tam, Kit.CLARO, nil, true).Name = "Texto"
		if entra then
			Kit.cascada(f, i * 4)
		end
		y += altos[i]
	end
	local b = Kit.boton(caja, "Oro", (w - 200) / 2, h - boton - 12, 200, boton, enterarse)
	b.Name = "Enterado"
	Kit.rotulo(b, "ENTENDIDO", Kit.TINTA)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = b
	end
	if entra and not GuiService.ReducedMotionEnabled then
		local meta = caja.Position
		caja.Position = meta - UDim2.fromOffset(0, Kit.px(30))
		TweenService:Create(caja, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = meta }):Play()
	end
end

local function poner(si: boolean)
	abierta, desde = si, os.clock()
	velo.Enabled, gui.Enabled, teclas.Enabled = si, si, si
	Interfaz.ocultar("novedades", si)
	Interfaz.despejar("novedades", si)
	Interfaz.acciones.Visible = not si
	pintar(si)
end
function Novedades.cerrar()
	if abierta then
		GuiService.SelectedObject = nil
		poner(false)
		Remotos.Ajustar:FireServer("novedades", #Lista) -- queda anotado: no le vuelve a salir
	end
end
enterado.Pressed:Connect(function()
	if not Interfaz.escribe() then
		enterarse()
	end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- giraron el aparato o cambió la ventana
	if abierta then
		pintar(false)
	end
end)

local function calma(): boolean -- en el refugio, sin portada, sin menú y sin que nadie le hable
	local c = yo.Character
	local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	return h ~= nil and h.Health > 0 and r ~= nil and r:IsA("BasePart") and Config.dentro(Config.Pueblo, r.Position) and Interfaz.gui.Enabled
		and not (yo:WaitForChild("PlayerGui") :: Instance):FindFirstChild("Carga") and not Menu.abierto() and not Dialogo.abierto() and not Cine.dirigiendo()
end
function Novedades.iniciar()
	task.spawn(function()
		while type(yo:GetAttribute("Novedades")) ~= "number" do -- todavía no abre su partida
			task.wait(0.5)
		end
		if #porVer() == 0 then
			return
		end
		local seguidas = 0
		while seguidas < 3 do
			task.wait(0.4)
			seguidas = if calma() then seguidas + 1 else 0
		end
		poner(true)
		Kit.sonido("encanto", 1, 0.6)
	end)
end

return Novedades
