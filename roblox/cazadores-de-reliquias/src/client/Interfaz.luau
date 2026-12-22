--!strict
-- Pantalla: vida, energía, habilidades, misión, jefe, inventario, atributos, probabilidades y tienda.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))

local yo = Players.LocalPlayer
local Interfaz = {}

local FUENTE = Enum.Font.FredokaOne
local BLANCO = Color3.new(1, 1, 1)
local FONDO = Color3.fromRGB(38, 31, 28)
local PANEL = Color3.fromRGB(58, 47, 40)
local ORO = Color3.fromRGB(240, 200, 100)
local GRIS = Color3.fromRGB(95, 88, 82)

local function num(nombre: string): number
	local v = yo:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end
local function txt(nombre: string): string
	local v = yo:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end
Interfaz.num, Interfaz.txt = num, txt

local function redondo(g: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = g
end
local function borde(g: GuiObject, color: Color3, grosor: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = grosor
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
	return s
end
local function marco(padre: Instance, tam: UDim2, pos: UDim2, color: Color3?, transp: number?): Frame
	local f = Instance.new("Frame")
	f.Size, f.Position = tam, pos
	f.BackgroundColor3 = color or FONDO
	f.BackgroundTransparency = if color then transp or 0 else 1
	f.BorderSizePixel = 0
	f.Parent = padre
	return f
end
local function texto(padre: Instance, t: string, tam: UDim2, pos: UDim2, izquierda: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size, l.Position = tam, pos
	l.Text = t
	l.Font = FUENTE
	l.TextScaled = true
	l.TextColor3 = BLANCO
	l.TextStrokeTransparency = 0.6
	if izquierda then
		l.TextXAlignment = Enum.TextXAlignment.Left
	end
	l.Parent = padre
	return l
end
local function boton(padre: Instance, t: string, tam: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size, b.Position = tam, pos
	b.BackgroundColor3 = color
	b.Text = t
	b.Font = FUENTE
	b.TextScaled = true
	b.TextColor3 = BLANCO
	b.TextStrokeTransparency = 0.5
	b.Parent = padre
	redondo(b, 12)
	return b
end
local function tope(g: GuiObject, tam: number)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = tam
	c.Parent = g
end
local function relleno(g: GuiObject, f: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(f, 0), UDim.new(f, 0)
	p.PaddingLeft, p.PaddingRight = UDim.new(f, 0), UDim.new(f, 0)
	p.Parent = g
end

local gui = Instance.new("ScreenGui")
gui.Name = "Reliquias"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.Parent = yo:WaitForChild("PlayerGui")
local escala = Instance.new("UIScale")
escala.Parent = gui
local function ajustar()
	local cam = workspace.CurrentCamera
	if cam then
		escala.Scale = math.clamp(math.min(cam.ViewportSize.X / 1100, cam.ViewportSize.Y / 640), 0.55, 1.3)
	end
end
ajustar()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
end

-- ===== Panel de estado =====
local estado = marco(gui, UDim2.fromOffset(270, 96), UDim2.fromOffset(12, 10))
local tituloNivel = texto(estado, "Nivel 1", UDim2.fromOffset(150, 24), UDim2.new(), true)
local monedas = texto(estado, "🪙 0", UDim2.fromOffset(115, 24), UDim2.fromOffset(155, 0), true)
monedas.TextColor3 = ORO
local function barra(y: number, alto: number, color: Color3): (Frame, TextLabel)
	local f = marco(estado, UDim2.new(1, 0, 0, alto), UDim2.fromOffset(0, y), FONDO, 0.15)
	redondo(f, 7)
	local r = marco(f, UDim2.fromScale(1, 1), UDim2.new(), color)
	redondo(r, 7)
	return r, texto(f, "", UDim2.new(1, -12, 1, -4), UDim2.fromOffset(6, 2), true)
end
local vida, vidaTxt = barra(28, 26, Color3.fromRGB(215, 60, 60))
local energia, energiaTxt = barra(58, 20, Color3.fromRGB(70, 150, 235))
local exp, expTxt = barra(82, 13, Color3.fromRGB(235, 180, 60))

-- ===== Misión, zona y avisos =====
local mision = marco(gui, UDim2.fromOffset(430, 38), UDim2.new(0.5, -215, 0, 10), FONDO, 0.25)
redondo(mision, 10)
local misionTxt = texto(mision, "", UDim2.new(1, -20, 1, -12), UDim2.fromOffset(10, 6))
local zona = texto(gui, "", UDim2.fromOffset(620, 44), UDim2.new(0.5, -310, 0, 92))
zona.TextTransparency = 1
zona.TextStrokeTransparency = 1
local avisos = marco(gui, UDim2.fromOffset(480, 160), UDim2.new(0.5, -240, 0, 142))
local lista = Instance.new("UIListLayout")
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Padding = UDim.new(0, 4)
lista.Parent = avisos

local COLORES: { [string]: Color3 } = { bien = Color3.fromRGB(65, 140, 80), mal = Color3.fromRGB(165, 55, 50), nivel = Color3.fromRGB(200, 145, 35) }
function Interfaz.avisar(t: string, tipo: string)
	local hijos = 0
	for _, h in avisos:GetChildren() do
		hijos += if h:IsA("TextLabel") then 1 else 0
		if h:IsA("TextLabel") and h.Text == t then
			return -- no repetir el mismo aviso
		end
	end
	if hijos >= 4 then
		return
	end
	local a = texto(avisos, t, UDim2.fromOffset(470, 32), UDim2.new())
	a.BackgroundColor3 = COLORES[tipo] or COLORES.bien
	a.BackgroundTransparency = 0.1
	redondo(a, 9)
	relleno(a, 0.12)
	task.delay(2.8, function()
		TweenService:Create(a, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.45)
		a:Destroy()
	end)
end

function Interfaz.zona(nombre: string, peligro: boolean)
	zona.Text = nombre
	zona.TextColor3 = if peligro then Color3.fromRGB(255, 80, 60) else ORO
	TweenService:Create(zona, TweenInfo.new(0.4), { TextTransparency = 0, TextStrokeTransparency = 0.3 }):Play()
	task.delay(2.6, function()
		if zona.Text == nombre then
			TweenService:Create(zona, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- ===== Jefe =====
local jefe = marco(gui, UDim2.fromOffset(480, 34), UDim2.new(0.5, -240, 0, 54), FONDO, 0.1)
redondo(jefe, 9)
borde(jefe, Color3.fromRGB(150, 70, 255), 2)
local jefeVida = marco(jefe, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(130, 50, 215))
redondo(jefeVida, 9)
local jefeTxt = texto(jefe, "", UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5))
jefe.Visible = false
function Interfaz.jefe(v: number?, max: number?)
	jefe.Visible = v ~= nil
	if v and max then
		jefeVida.Size = UDim2.fromScale(math.clamp(v / max, 0, 1), 1)
		jefeTxt.Text = `🌑 Coloso del Eclipse   {math.ceil(v)} / {math.ceil(max)}`
	end
end

-- ===== Habilidades (también son los botones táctiles) =====
type Ranura = { boton: TextButton, sombra: Frame, icono: TextLabel, tecla: TextLabel, tiempo: TextLabel }
local ranuras: { Ranura } = {}
local acciones = marco(gui, UDim2.fromScale(1, 1), UDim2.new())
local function ranura(tecla: string): Ranura
	local b = boton(acciones, "", UDim2.fromOffset(70, 70), UDim2.new(), PANEL)
	b.ClipsDescendants = true
	borde(b, ORO, 2)
	local icono = texto(b, "", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.12))
	local sombra = marco(b, UDim2.fromScale(1, 0), UDim2.new(), Color3.new(0, 0, 0), 0.4)
	local tiempo = texto(b, "", UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.25))
	local t = texto(b, tecla, UDim2.fromScale(0.46, 0.28), UDim2.fromScale(0.04, 0.7), true)
	return { boton = b, sombra = sombra, icono = icono, tecla = t, tiempo = tiempo }
end
for i, tecla in { "Clic", "Q", "E", "R" } do
	ranuras[i] = ranura(tecla)
end
local cambio = ranura("F")
local esquiva = ranura("Shift")
esquiva.icono.Text = "👟"
local botonMenu = boton(gui, "🎒 Menú", UDim2.fromOffset(120, 44), UDim2.new(1, -132, 0, 10), Color3.fromRGB(150, 100, 50))
relleno(botonMenu, 0.14)
local puntito = texto(botonMenu, "", UDim2.fromOffset(30, 30), UDim2.new(1, -14, 0, -14))
Interfaz.botones = { habilidades = { ranuras[1].boton, ranuras[2].boton, ranuras[3].boton, ranuras[4].boton }, cambiar = cambio.boton, esquivar = esquiva.boton, menu = botonMenu }

local function acomodar()
	local tactil = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local mando = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local function poner(r: Ranura, x: number, y: number, tam: number, tecla: string)
		r.boton.Size = UDim2.fromOffset(tam, tam)
		r.boton.Position = if tactil then UDim2.new(1, x, 1, y) else UDim2.new(0.5, x, 1, y)
		r.tecla.Text = if tactil then "" else tecla
		r.tecla.Visible = not tactil
	end
	if tactil then
		-- Rodea el botón de saltar de Roblox, que mide 70 px en celular y 120 px en tablet.
		local cam = workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(800, 400)
		local chico = math.min(vp.X, vp.Y) <= 500
		local saltoX, saltoY = (if chico then 95 else 170) / escala.Scale, (if chico then 90 else 140) / escala.Scale
		local x = -saltoX - 106
		poner(ranuras[1], x, -110, 96, "")
		poner(ranuras[2], x - 80, -80, 70, "")
		poner(ranuras[3], x - 62, -164, 70, "")
		poner(ranuras[4], x + 18, -194, 74, "")
		poner(esquiva, -saltoX / 2 - 40, -saltoY - 76, 66, "")
		poner(cambio, -saltoX / 2 - 40, -saltoY - 152, 66, "")
	else
		local t = if mando then { "R2", "L1", "R1", "L2", "Y", "B" } else { "Clic", "Q", "E", "R", "F", "Shift" }
		poner(ranuras[1], -243, -86, 74, t[1])
		poner(ranuras[2], -161, -86, 74, t[2])
		poner(ranuras[3], -79, -86, 74, t[3])
		poner(ranuras[4], 3, -86, 74, t[4])
		poner(cambio, 97, -80, 66, t[5])
		poner(esquiva, 171, -80, 66, t[6])
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(acomodar)
escala:GetPropertyChangedSignal("Scale"):Connect(acomodar)
acomodar()

local function equipada(): (string?, number)
	return Botin.leer(txt(if txt("Modo") == "poder" then "Poder" else "Arma"))
end
Interfaz.equipada = equipada

function Interfaz.refrescarRanuras(recargas: { [string]: { fin: number, total: number } })
	local familia = equipada()
	local f = if familia then Habilidades.Familias[familia] else nil
	local ahora, e = os.clock(), num("Energia")
	for i, r in ranuras do
		local h = if f then f.habilidades[i] else nil
		r.icono.Text = if h then h.icono else ""
		local rec = if familia then recargas[familia .. i] else nil
		local falta = if rec then rec.fin - ahora else 0
		r.sombra.Size = UDim2.fromScale(1, if rec and falta > 0 then math.clamp(falta / rec.total, 0, 1) else 0)
		r.tiempo.Text = if falta > 0.6 then tostring(math.ceil(falta)) else ""
		r.icono.TextTransparency = if h and e < h.energia then 0.6 else 0
		r.boton.BackgroundColor3 = if f then f.color2:Lerp(FONDO, 0.72) else PANEL
	end
	local otra = Botin.leer(txt(if txt("Modo") == "poder" then "Arma" else "Poder"))
	cambio.icono.Text = if otra then Habilidades.Familias[otra].icono else "🔒"
	local re = recargas.Esquivar
	local falta = if re then re.fin - ahora else 0
	esquiva.sombra.Size = UDim2.fromScale(1, if re and falta > 0 then math.clamp(falta / re.total, 0, 1) else 0)
end

-- ===== Botín conseguido =====
local tarjeta = marco(gui, UDim2.fromOffset(360, 132), UDim2.new(1, -372, 0, 66), FONDO, 0.05)
redondo(tarjeta, 16)
local tarjetaBorde = borde(tarjeta, BLANCO, 4)
local tIcono = texto(tarjeta, "", UDim2.fromOffset(90, 90), UDim2.fromOffset(14, 21))
local tNombre = texto(tarjeta, "", UDim2.fromOffset(236, 30), UDim2.fromOffset(112, 16), true)
local tRareza = texto(tarjeta, "", UDim2.fromOffset(236, 34), UDim2.fromOffset(112, 48), true)
local tExtra = texto(tarjeta, "", UDim2.fromOffset(236, 34), UDim2.fromOffset(112, 86), true)
tExtra.TextWrapped = true
tarjeta.Visible = false
local turnoBotin = 0
function Interfaz.botin(clave: string, repetida: boolean, origen: string)
	local familia, rareza = Botin.leer(clave)
	if not familia then
		return
	end
	local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
	turnoBotin += 1
	local turno = turnoBotin
	tIcono.Text = f.icono
	tNombre.Text = f.nombre
	tRareza.Text = r.icono .. " " .. r.nombre
	tRareza.TextColor3 = r.color
	tarjetaBorde.Color = r.color
	tExtra.Text = if repetida then `Repetida: +{r.venta} 🪙` elseif r.extra ~= "" then r.extra else `De: {origen}`
	tarjeta.Visible = true
	tarjeta.Size = UDim2.fromOffset(300, 100)
	TweenService:Create(tarjeta, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(360, 132) }):Play()
	Efectos.sonido(if rareza >= 4 then "victoria" else "recoger", nil, if rareza >= 4 then 0.8 else 1)
	if rareza >= 4 then
		Efectos.sacudir(0.4)
	end
	task.delay(3.5, function()
		if turno == turnoBotin then
			tarjeta.Visible = false
		end
	end)
end

-- ===== Menú =====
local menu = marco(gui, UDim2.fromOffset(720, 440), UDim2.new(0.5, -360, 0.5, -205), FONDO, 0.03)
redondo(menu, 18)
borde(menu, ORO, 3)
menu.Active = true
menu.Visible = false
local cerrar = boton(menu, "✖", UDim2.fromOffset(42, 42), UDim2.new(1, -52, 0, 10), Color3.fromRGB(165, 55, 50))
relleno(cerrar, 0.18)
local contenido = Instance.new("ScrollingFrame")
contenido.Size = UDim2.new(1, -28, 1, -76)
contenido.Position = UDim2.fromOffset(14, 64)
contenido.BackgroundTransparency = 1
contenido.BorderSizePixel = 0
contenido.ScrollBarThickness = 8
contenido.CanvasSize = UDim2.new()
contenido.Parent = menu
local inventario: { string } = {}
local pestana = "Reliquias"
local pintar: () -> ()

local function tarjetaObjeto(clave: string, i: number)
	local familia, rareza = Botin.leer(clave)
	if not familia then
		return
	end
	local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
	local puesta = txt("Arma") == clave or txt("Poder") == clave
	local b = boton(contenido, "", UDim2.fromOffset(158, 112), UDim2.fromOffset(((i - 1) % 4) * 168, 58 + math.floor((i - 1) / 4) * 122), if puesta then Color3.fromRGB(70, 95, 60) else PANEL)
	borde(b, r.color, if puesta then 4 else 2)
	texto(b, f.icono, UDim2.fromOffset(46, 46), UDim2.fromOffset(56, 6))
	texto(b, f.nombre, UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 54))
	local n = texto(b, r.icono .. " " .. r.nombre, UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 76))
	n.TextColor3 = r.color
	texto(b, if puesta then "✔ Equipada" else "", UDim2.new(1, -12, 0, 13), UDim2.fromOffset(6, 96))
	b.Activated:Connect(function()
		Efectos.sonido("boton")
		Remotos.Equipar:FireServer(clave)
	end)
end

local PINTORES: { [string]: () -> number } = {}
function PINTORES.Reliquias(): number
	local familia = equipada()
	local f = if familia then Habilidades.Familias[familia] else nil
	local detalle = ""
	if f then
		detalle = `{f.icono} {f.nombre}:  ▲ fuerte contra {f.fuerteContra}   ▼ débil contra {f.debilContra}`
	end
	texto(contenido, detalle, UDim2.fromOffset(660, 24), UDim2.fromOffset(4, 4), true)
	texto(contenido, "Toca una reliquia para equiparla. Llevas un arma y un poder a la vez.", UDim2.fromOffset(660, 18), UDim2.fromOffset(4, 32), true).TextColor3 = Color3.fromRGB(200, 190, 175)
	local orden = table.clone(inventario)
	table.sort(orden, function(a, b)
		local fa, ra = Botin.leer(a)
		local fb, rb = Botin.leer(b)
		if ra ~= rb then
			return ra > rb
		end
		return (fa or "") < (fb or "")
	end)
	for i, clave in orden do
		tarjetaObjeto(clave, i)
	end
	return 70 + math.ceil(#orden / 4) * 122
end
function PINTORES.Habilidades(): number
	local y = 0
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		local caja = marco(contenido, UDim2.fromOffset(672, 136), UDim2.fromOffset(0, y), PANEL)
		redondo(caja, 12)
		texto(caja, `{f.icono} {f.nombre}   ▲ {f.fuerteContra}   ▼ {f.debilContra}{if f.soloJefe then "   (sólo del Coloso)" else ""}`, UDim2.fromOffset(640, 24), UDim2.fromOffset(12, 6), true).TextColor3 = f.color
		for i, h in f.habilidades do
			local recarga = if i == 1 then "básico" else `{h.espera} s`
			texto(caja, `{h.icono} {h.nombre} ({recarga}): {h.texto}`, UDim2.fromOffset(640, 21), UDim2.fromOffset(16, 10 + i * 24), true)
		end
		y += 146
	end
	return y
end
function PINTORES.Atributos(): number
	texto(contenido, `Puntos para repartir: {num("Puntos")}`, UDim2.fromOffset(400, 32), UDim2.fromOffset(4, 2), true).TextColor3 = ORO
	for i, nombre in Config.Atributos do
		local info = Config.InfoAtributos[nombre]
		local f = marco(contenido, UDim2.fromOffset(672, 66), UDim2.fromOffset(0, 42 + (i - 1) * 74), PANEL)
		redondo(f, 12)
		texto(f, `{info.icono} {info.nombre}  {num("Atr" .. nombre)}/{Config.TopeAtributo}`, UDim2.fromOffset(400, 30), UDim2.fromOffset(14, 5), true)
		texto(f, info.texto, UDim2.fromOffset(440, 20), UDim2.fromOffset(16, 38), true).TextColor3 = Color3.fromRGB(205, 195, 180)
		local puede = num("Puntos") > 0 and num("Atr" .. nombre) < Config.TopeAtributo
		local b = boton(f, "+", UDim2.fromOffset(70, 50), UDim2.new(1, -82, 0, 8), if puede then Color3.fromRGB(65, 140, 80) else GRIS)
		b.Activated:Connect(function()
			Efectos.sonido("boton", nil, 1.2)
			Remotos.SubirAtributo:FireServer(nombre)
		end)
	end
	return 345
end
function PINTORES.Probabilidades(): number
	local columnas = { { "Comun", "Cofre común" }, { "Raro", "Cofre raro" }, { "Infernal", "Cofre infernal" }, { "Jefe", "Jefe" } }
	for c, col in columnas do
		local t = texto(contenido, col[2], UDim2.fromOffset(120, 24), UDim2.fromOffset(160 + (c - 1) * 128, 0))
		t.TextColor3 = ORO
		tope(t, 18)
	end
	for i, r in Botin.Rarezas do
		local f = marco(contenido, UDim2.fromOffset(672, 28), UDim2.fromOffset(0, 28 + (i - 1) * 32), PANEL)
		redondo(f, 7)
		texto(f, r.icono .. " " .. r.nombre, UDim2.fromOffset(145, 22), UDim2.fromOffset(8, 3), true).TextColor3 = r.color
		for c, col in columnas do
			local p = Botin.Tablas[col[1]][i]
			texto(f, if p > 0 then p .. "%" else "–", UDim2.fromOffset(120, 22), UDim2.fromOffset(160 + (c - 1) * 128, 3))
		end
	end
	local propia = math.min(100, Config.Jefe.ProbabilidadPropia + num("IntentosJefe") * Config.Jefe.SuertePorIntento)
	local t = texto(contenido, `🌑 Tu probabilidad de sacar el poder Eclipse del Coloso: {propia}%  (sube {Config.Jefe.SuertePorIntento}% cada vez que no sale)`, UDim2.fromOffset(664, 24), UDim2.fromOffset(4, 292), true)
	t.TextColor3 = Color3.fromRGB(190, 130, 255)
	texto(contenido, "Los cofres se ganan jugando. Ninguna reliquia se vende por Robux.", UDim2.fromOffset(664, 20), UDim2.fromOffset(4, 322), true)
	return 346
end
function PINTORES.Tienda(): number
	texto(contenido, `🪙 {num("Monedas")} monedas · sólo funciona dentro del refugio`, UDim2.fromOffset(600, 28), UDim2.fromOffset(4, 2), true).TextColor3 = ORO
	local cosas = {
		{ "CofreComun", "📦 Cofre común", "Una reliquia al azar (mira la pestaña Probabilidades)", Config.Tienda.CofreComun },
		{ "ReiniciarPuntos", "🔄 Reiniciar atributos", "Te devuelve todos los puntos para repartirlos otra vez", Config.Tienda.ReiniciarPuntos },
	} :: { { any } }
	for i, x in cosas do
		local f = marco(contenido, UDim2.fromOffset(672, 74), UDim2.fromOffset(0, 40 + (i - 1) * 84), PANEL)
		redondo(f, 12)
		texto(f, x[2], UDim2.fromOffset(440, 32), UDim2.fromOffset(14, 6), true)
		texto(f, x[3], UDim2.fromOffset(460, 20), UDim2.fromOffset(16, 44), true).TextColor3 = Color3.fromRGB(205, 195, 180)
		local b = boton(f, "🪙 " .. x[4], UDim2.fromOffset(130, 50), UDim2.new(1, -144, 0, 12), if num("Monedas") >= x[4] then Color3.fromRGB(65, 140, 80) else GRIS)
		relleno(b, 0.15)
		b.Activated:Connect(function()
			Efectos.sonido("boton")
			Remotos.Comprar:FireServer(x[1])
		end)
	end
	local m = boton(contenido, if Efectos.musicaActiva then "🎵 Música: sí" else "🔇 Música: no", UDim2.fromOffset(200, 46), UDim2.fromOffset(0, 216), Color3.fromRGB(90, 90, 140))
	relleno(m, 0.14)
	m.Activated:Connect(function()
		Efectos.alternarMusica()
		pintar()
	end)
	return 270
end

local pestanas: { [string]: TextButton } = {}
for i, p in { { "Reliquias", "🗡️ Reliquias" }, { "Habilidades", "📖 Habilidades" }, { "Atributos", "📈 Atributos" }, { "Probabilidades", "🎲 Botín" }, { "Tienda", "🛒 Tienda" } } do
	local b = boton(menu, p[2], UDim2.fromOffset(124, 40), UDim2.fromOffset(12 + (i - 1) * 130, 12), PANEL)
	relleno(b, 0.14)
	tope(b, 16)
	pestanas[p[1]] = b
	b.Activated:Connect(function()
		pestana = p[1]
		contenido.CanvasPosition = Vector2.zero
		Efectos.sonido("boton")
		pintar()
	end)
end

function pintar()
	if not menu.Visible then
		return
	end
	contenido:ClearAllChildren()
	for nombre, b in pestanas do
		b.BackgroundColor3 = if nombre == pestana then Color3.fromRGB(150, 100, 50) else PANEL
	end
	contenido.CanvasSize = UDim2.fromOffset(0, PINTORES[pestana]())
end

function Interfaz.abierto(): boolean
	return menu.Visible
end
function Interfaz.alternarMenu()
	menu.Visible = not menu.Visible
	if menu.Visible and num("Puntos") > 0 then
		pestana = "Atributos"
	end
	pintar()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if menu.Visible then cerrar else nil
	end
end
cerrar.Activated:Connect(function()
	menu.Visible = false
	GuiService.SelectedObject = nil
end)

function Interfaz.inventario(claves: { string })
	inventario = claves
	pintar()
end

-- ===== Flecha de misión =====
local flecha = Instance.new("BillboardGui")
flecha.Size = UDim2.fromOffset(70, 80)
flecha.StudsOffset = Vector3.new(0, 7, 0)
flecha.AlwaysOnTop = true
flecha.Enabled = false
flecha.Parent = gui
texto(flecha, "⬇️", UDim2.fromScale(1, 0.62), UDim2.new())
local flechaTxt = texto(flecha, "", UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.64))
function Interfaz.flecha(miPos: Vector3?)
	local nombre = txt("Objetivo")
	local mapa = workspace:FindFirstChild("Mapa")
	local o = if nombre ~= "" and mapa then mapa:FindFirstChild(nombre) else nil
	if o and o:IsA("BasePart") and miPos and (o.Position - miPos).Magnitude > 14 then
		flecha.Adornee = o
		flecha.Enabled = true
		flechaTxt.Text = math.floor((o.Position - miPos).Magnitude) .. " m"
	else
		flecha.Enabled = false
	end
end

-- ===== Refrescar =====
local function refrescar()
	tituloNivel.Text = "⭐ Nivel " .. num("Nivel")
	monedas.Text = "🪙 " .. num("Monedas")
	misionTxt.Text = "🎯 " .. txt("Mision")
	local sube = num("ExpSubir")
	exp.Size = UDim2.fromScale(if sube > 0 then math.clamp(num("Exp") / sube, 0, 1) else 1, 1)
	expTxt.Text = if sube > 0 then `{num("Exp")} / {sube}` else "Nivel máximo"
	puntito.Text = if num("Puntos") > 0 then "🔴" else ""
end
function Interfaz.vida(v: number, max: number)
	vida.Size = UDim2.fromScale(if max > 0 then math.clamp(v / max, 0, 1) else 0, 1)
	vidaTxt.Text = `❤️ {math.ceil(v)} / {math.ceil(max)}`
end
local pendiente = false
local MENU: { [string]: boolean } = { Arma = true, Poder = true, Modo = true, Puntos = true, Monedas = true }
yo.AttributeChanged:Connect(function(nombre)
	if nombre == "Energia" or nombre == "EnergiaMax" then
		local max = math.max(1, num("EnergiaMax"))
		energia.Size = UDim2.fromScale(math.clamp(num("Energia") / max, 0, 1), 1)
		energiaTxt.Text = `⚡ {num("Energia")} / {max}`
		return
	end
	refrescar()
	if MENU[nombre] and not pendiente then -- junta varios cambios en un solo repintado
		pendiente = true
		task.defer(function()
			pendiente = false
			pintar()
		end)
	end
end)
refrescar()

task.spawn(function() -- la barra de objetos de Roblox no se usa
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

return Interfaz
