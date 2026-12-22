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
local jefeBorde = borde(jefe, ORO, 2)
local jefeVida = marco(jefe, UDim2.fromScale(1, 1), UDim2.new(), ORO)
redondo(jefeVida, 9)
local jefeTxt = texto(jefe, "", UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5))
jefe.Visible = false
function Interfaz.jefe(tipo: string?, v: number, max: number)
	local info = if tipo then Config.Enemigos[tipo] else nil
	jefe.Visible = info ~= nil
	if info and info.jefe and info.elemento then
		local color = Habilidades.Familias[info.elemento].color
		jefeBorde.Color = color
		jefeVida.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35)
		jefeVida.Size = UDim2.fromScale(math.clamp(v / math.max(max, 1), 0, 1), 1)
		jefeTxt.Text = `{info.jefe.icono} {info.nombre}   {math.ceil(v)} / {math.ceil(max)}`
	end
end

-- ===== Ataques: una sección para el arma y otra para el poder (también son los botones táctiles) =====
type Ranura = { boton: TextButton, sombra: Frame, icono: TextLabel, tecla: TextLabel, tiempo: TextLabel, borde: UIStroke }
type Seccion = { marco: Frame, borde: UIStroke, titulo: TextLabel, ranuras: { Ranura } }
local acciones = marco(gui, UDim2.fromScale(1, 1), UDim2.new())
local function ranura(padre: Instance): Ranura
	local b = boton(padre, "", UDim2.fromOffset(64, 64), UDim2.new(), PANEL)
	b.ClipsDescendants = true
	local filo = borde(b, ORO, 2)
	local icono = texto(b, "", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.1))
	local sombra = marco(b, UDim2.fromScale(1, 0), UDim2.new(), Color3.new(0, 0, 0), 0.4)
	local tiempo = texto(b, "", UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.25))
	local t = texto(b, "", UDim2.fromScale(0.6, 0.3), UDim2.fromScale(0.05, 0.68), true)
	return { boton = b, sombra = sombra, icono = icono, tecla = t, tiempo = tiempo, borde = filo }
end
local ANCHO, ALTO = 4 * 68 + 12, 96
local function seccion(): Seccion
	local m = marco(acciones, UDim2.fromOffset(ANCHO, ALTO), UDim2.new(), FONDO, 0.35)
	redondo(m, 14)
	local filo = borde(m, GRIS, 2)
	local titulo = texto(m, "", UDim2.new(1, -20, 0, 19), UDim2.fromOffset(10, 4), true)
	local lista = {}
	for i = 1, 4 do
		local r = ranura(m)
		r.boton.Position = UDim2.fromOffset(8 + (i - 1) * 68, 26)
		lista[i] = r
	end
	return { marco = m, borde = filo, titulo = titulo, ranuras = lista }
end
local secciones: { [string]: Seccion } = { arma = seccion(), poder = seccion() }
local esquiva = ranura(acciones)
esquiva.icono.Text = "👟"
local botonMenu = boton(gui, "🎒 Menú", UDim2.fromOffset(120, 44), UDim2.new(1, -132, 0, 10), Color3.fromRGB(150, 100, 50))
relleno(botonMenu, 0.14)
local puntito = texto(botonMenu, "", UDim2.fromOffset(30, 30), UDim2.new(1, -14, 0, -14))
local function botonesDe(tipo: string): { GuiButton }
	local lista: { GuiButton } = {}
	for _, r in secciones[tipo].ranuras do
		table.insert(lista, r.boton)
	end
	return lista
end
Interfaz.botones = { arma = botonesDe("arma"), poder = botonesDe("poder"), esquivar = esquiva.boton :: GuiButton, menu = botonMenu :: GuiButton }

local TECLAS: { [string]: { [string]: { string } } } = {
	pc = { arma = { "Clic", "Q", "E", "R" }, poder = { "Z", "X", "C", "V" } },
	mando = { arma = { "R2", "X", "Y", "L2" }, poder = { "R2", "X", "Y", "L2" } },
}
local function aparato(): string
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then "tactil" elseif p == Enum.PreferredInput.Gamepad then "mando" else "pc"
end

-- Abajo al centro va la barra normal de Roblox: todo esto queda por encima y a la derecha.
local tamanos: { UIScale } = {}
for _, g in { secciones.arma.marco, secciones.poder.marco, esquiva.boton } :: { GuiObject } do
	g.AnchorPoint = Vector2.new(1, 1)
	local e = Instance.new("UIScale")
	e.Parent = g
	table.insert(tamanos, e)
end
local function acomodar()
	local modo = aparato()
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1100, 640)
	local libre = 78 -- alto de la barra de Roblox
	if modo == "tactil" then -- y del botón de saltar, que termina a 90 px en celular y a 140 px en tablet
		libre = if math.min(vp.X, vp.Y) <= 500 then 98 else 148
	end
	local f = if modo == "tactil" then 1.2 else 1
	for _, e in tamanos do
		e.Scale = f
	end
	local y = -libre / escala.Scale
	secciones.poder.marco.Position = UDim2.new(1, -12, 1, y)
	secciones.arma.marco.Position = UDim2.new(1, -12, 1, y - (ALTO + 8) * f)
	esquiva.boton.Position = UDim2.new(1, -22 - ANCHO * f, 1, y - 6)
	for tipo, s in secciones do
		for i, r in s.ranuras do
			local t = TECLAS[modo]
			r.tecla.Text = if t then t[tipo][i] else ""
		end
	end
	esquiva.tecla.Text = if modo == "pc" then "Shift" elseif modo == "mando" then "B" else ""
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(acomodar)
escala:GetPropertyChangedSignal("Scale"):Connect(acomodar)
acomodar()

local function equipada(tipo: string): (string?, number)
	return Botin.leer(txt(if tipo == "poder" then "Poder" else "Arma"))
end
Interfaz.equipada = equipada
-- Lo que se usa con el clic o el gatillo: lo que llevas en la mano.
function Interfaz.enMano(): string
	local modo = txt("Modo")
	return if modo == "poder" or modo == "objeto" then modo else "arma"
end
function Interfaz.rework(familia: string): number
	return num("Rework" .. familia)
end
local ESTRELLAS = { "★", "★★" }

function Interfaz.refrescarRanuras(recargas: { [string]: { fin: number, total: number } })
	local ahora, e = os.clock(), num("Energia")
	local mano = Interfaz.enMano()
	for tipo, s in secciones do
		local familia, rareza = equipada(tipo)
		local f = if familia then Habilidades.Familias[familia] else nil
		local activa = mano == tipo
		local nombre = if tipo == "arma" then "🗡️ ARMA" else "✨ PODER"
		if f and familia then
			s.titulo.Text = `{nombre} · {f.corto} {Botin.Rarezas[rareza].icono} {ESTRELLAS[Interfaz.rework(familia)] or ""}`
		else
			s.titulo.Text = nombre .. " · aún no tienes"
		end
		s.titulo.TextColor3 = if activa then ORO else Color3.fromRGB(200, 190, 175)
		s.borde.Color = if activa and f then f.color else GRIS
		s.borde.Thickness = if activa then 3 else 1
		for i, r in s.ranuras do
			local h = if f then f.habilidades[i] else nil
			r.icono.Text = if h then h.icono else "🔒"
			local rec = if familia then recargas[familia .. i] else nil
			local falta = if rec then rec.fin - ahora else 0
			r.sombra.Size = UDim2.fromScale(1, if rec and falta > 0 then math.clamp(falta / rec.total, 0, 1) else 0)
			r.tiempo.Text = if falta > 0.6 then tostring(math.ceil(falta)) else ""
			r.icono.TextTransparency = if h == nil or e < h.energia then 0.6 else 0
			r.boton.BackgroundColor3 = if f then f.color2:Lerp(FONDO, 0.66) else PANEL
			r.borde.Color = if f then f.color else GRIS
		end
	end
	local re = recargas.Esquivar
	local falta = if re then re.fin - ahora else 0
	esquiva.sombra.Size = UDim2.fromScale(1, if re and falta > 0 then math.clamp(falta / re.total, 0, 1) else 0)
end

-- ===== Botín conseguido =====
local tarjeta = marco(gui, UDim2.fromOffset(360, 132), UDim2.fromOffset(12, 120), FONDO, 0.05)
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
	local b = boton(contenido, "", UDim2.fromOffset(158, 112), UDim2.fromOffset(((i - 1) % 4) * 168, 68 + math.floor((i - 1) / 4) * 122), if puesta then Color3.fromRGB(70, 95, 60) else PANEL)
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

local CLARO = Color3.fromRGB(205, 195, 180)
local VERDE = Color3.fromRGB(65, 140, 80)
local PINTORES: { [string]: () -> number } = {}
function PINTORES.Reliquias(): number
	local function resumen(tipo: string, y: number)
		local familia = equipada(tipo)
		local f = if familia then Habilidades.Familias[familia] else nil
		if f then
			texto(contenido, `{f.icono} {f.nombre}:  ▲ fuerte contra {Habilidades.Familias[f.fuerteContra].corto}   ▼ débil contra {Habilidades.Familias[f.debilContra].corto}`, UDim2.fromOffset(660, 21), UDim2.fromOffset(4, y), true)
		end
	end
	resumen("arma", 0)
	resumen("poder", 22)
	texto(contenido, "Equípalas aquí o en la barra de abajo. Llevas un arma y un poder a la vez.", UDim2.fromOffset(660, 16), UDim2.fromOffset(4, 45), true).TextColor3 = CLARO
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
	return 80 + math.ceil(#orden / 4) * 122
end
function PINTORES.Habilidades(): number
	local y = 0
	for _, familia in Habilidades.Orden do
		local f = Habilidades.Familias[familia]
		local caja = marco(contenido, UDim2.fromOffset(672, 136), UDim2.fromOffset(0, y), PANEL)
		redondo(caja, 12)
		local dueno = ""
		for _, tipo in Config.OrdenJefes do
			local info = Config.Enemigos[tipo]
			if info.jefe and info.jefe.poder == familia then
				dueno = `   (sólo de: {info.nombre})`
			end
		end
		texto(caja, `{f.icono} {f.nombre}   ▲ {Habilidades.Familias[f.fuerteContra].corto}   ▼ {Habilidades.Familias[f.debilContra].corto}{dueno}`, UDim2.fromOffset(640, 24), UDim2.fromOffset(12, 6), true).TextColor3 = f.color
		for i, h in f.habilidades do
			local recarga = if i == 1 then "básico" else `{h.espera} s`
			texto(caja, `{h.icono} {h.nombre} ({recarga}): {h.texto}`, UDim2.fromOffset(640, 21), UDim2.fromOffset(16, 10 + i * 24), true)
		end
		y += 146
	end
	return y
end

-- Zona de mejoras: atributos con puntos de nivel; armas y poderes con monedas y esencias.
function PINTORES.Mejoras(): number
	texto(contenido, `⭐ Puntos: {num("Puntos")}`, UDim2.fromOffset(200, 26), UDim2.fromOffset(4, 0), true).TextColor3 = ORO
	texto(contenido, `🪙 {num("Monedas")}    💠 {num("Esencias")} esencias`, UDim2.fromOffset(300, 26), UDim2.fromOffset(370, 0), true).TextColor3 = ORO
	local y = 32
	for i, nombre in Config.Atributos do
		local info = Config.InfoAtributos[nombre]
		local x = ((i - 1) % 2) * 340
		local f = marco(contenido, UDim2.fromOffset(332, 56), UDim2.fromOffset(x, y + math.floor((i - 1) / 2) * 62), PANEL)
		redondo(f, 12)
		local valor = num("Atr" .. nombre)
		texto(f, `{info.icono} {info.nombre}  {valor}/{Config.TopeAtributo}`, UDim2.fromOffset(236, 26), UDim2.fromOffset(10, 4), true)
		texto(f, info.texto, UDim2.fromOffset(244, 17), UDim2.fromOffset(12, 33), true).TextColor3 = CLARO
		local puede = num("Puntos") > 0 and valor < Config.TopeAtributo
		local b = boton(f, "+", UDim2.fromOffset(56, 44), UDim2.new(1, -62, 0, 6), if puede then VERDE else GRIS)
		b.Activated:Connect(function()
			Efectos.sonido("boton", nil, 1.2)
			Remotos.SubirAtributo:FireServer(nombre)
		end)
	end
	y += math.ceil(#Config.Atributos / 2) * 62 + 6
	texto(contenido, "🔨 Mejora tus armas y poderes dentro del refugio. El Rework cambia sus animaciones y efectos.", UDim2.fromOffset(664, 19), UDim2.fromOffset(4, y), true).TextColor3 = CLARO
	y += 26
	local tengo: { [string]: boolean } = {}
	for _, clave in inventario do
		local familia = Botin.leer(clave)
		if familia then
			tengo[familia] = true
		end
	end
	for _, familia in Habilidades.Orden do
		if tengo[familia] then
			local f = Habilidades.Familias[familia]
			local nivel, rework = num("Mejora" .. familia), Interfaz.rework(familia)
			local caja = marco(contenido, UDim2.fromOffset(672, 74), UDim2.fromOffset(0, y), PANEL)
			redondo(caja, 12)
			borde(caja, f.color, 1 + rework)
			local dano = math.floor(Config.danoMejora(nivel, rework) * 100 + 0.5)
			texto(caja, `{f.icono} {f.nombre} {ESTRELLAS[rework] or ""}`, UDim2.fromOffset(330, 26), UDim2.fromOffset(12, 6), true).TextColor3 = f.color
			texto(caja, `Nivel {nivel}/{Config.Mejora.Tope}   +{dano}% de daño`, UDim2.fromOffset(300, 20), UDim2.fromOffset(14, 33), true)
			local sig = Config.Mejora.Rework[rework + 1]
			texto(caja, if sig then `{sig.nombre} (nivel {sig.nivel}): {sig.texto}` else "🌟 Reliquia despierta al máximo", UDim2.fromOffset(350, 15), UDim2.fromOffset(14, 55), true).TextColor3 = CLARO
			local tope = nivel >= Config.Mejora.Tope
			local precio = Config.precioMejora(nivel)
			local b = boton(caja, if tope then "Máximo" else `⬆️ 🪙 {precio}`, UDim2.fromOffset(122, 50), UDim2.new(1, -290, 0, 12), if not tope and num("Monedas") >= precio then VERDE else GRIS)
			relleno(b, 0.16)
			b.Activated:Connect(function()
				Efectos.sonido("choque", nil, 1.4)
				Remotos.Mejorar:FireServer(familia, "nivel")
			end)
			if sig then
				local puede = nivel >= sig.nivel and num("Monedas") >= sig.monedas and num("Esencias") >= sig.esencias
				local w = boton(caja, `🌟 {sig.nombre}  🪙 {sig.monedas}  💠 {sig.esencias}`, UDim2.fromOffset(150, 50), UDim2.new(1, -160, 0, 12), if puede then Color3.fromRGB(190, 130, 40) else GRIS)
				w.TextWrapped = true
				relleno(w, 0.08)
				w.Activated:Connect(function()
					Efectos.sonido("boton")
					Remotos.Mejorar:FireServer(familia, "rework")
				end)
			end
			y += 82
		end
	end
	return y
end
function PINTORES.Probabilidades(): number
	local columnas = {
		{ "Comun", "Cofre común" }, { "Raro", "Cofre raro" }, { "Infernal", "Cofre infernal" },
		{ "JefePiedra", "🗿 Guardián" }, { "JefeFaraon", "💀 Faraón" }, { "JefeGuerra", "🌑 Guerra" },
	}
	for c, col in columnas do
		local t = texto(contenido, col[2], UDim2.fromOffset(84, 24), UDim2.fromOffset(148 + (c - 1) * 87, 0))
		t.TextColor3 = ORO
		tope(t, 15)
	end
	for i, r in Botin.Rarezas do
		local f = marco(contenido, UDim2.fromOffset(672, 26), UDim2.fromOffset(0, 26 + (i - 1) * 29), PANEL)
		redondo(f, 7)
		texto(f, r.icono .. " " .. r.nombre, UDim2.fromOffset(135, 20), UDim2.fromOffset(8, 3), true).TextColor3 = r.color
		for c, col in columnas do
			local p = Botin.Tablas[col[1]][i]
			texto(f, if p > 0 then p .. "%" else "–", UDim2.fromOffset(84, 20), UDim2.fromOffset(148 + (c - 1) * 87, 3))
		end
	end
	local y = 264
	for _, tipo in Config.OrdenJefes do
		local info = Config.Enemigos[tipo]
		if info.jefe then
			local f = Habilidades.Familias[info.jefe.poder]
			local propia = math.min(100, Config.Jefe.ProbabilidadPropia + num("Intentos" .. tipo) * Config.Jefe.SuertePorIntento)
			texto(contenido, `{info.jefe.icono} {info.nombre}: {propia}% de soltar {f.nombre} · 💠 {info.jefe.esencias} esencias seguras`, UDim2.fromOffset(664, 21), UDim2.fromOffset(4, y), true).TextColor3 = f.color
			y += 24
		end
	end
	for _, t in {
		`Cada vez que un jefe no suelta su poder, tu probabilidad sube {Config.Jefe.SuertePorIntento}%.`,
		`Cofre raro: {Config.EsenciaCofre.Raro * 100}% de una esencia 💠. Cofre infernal: siempre una. Todos dan un objeto.`,
		`Los enemigos sueltan un objeto {Config.CaeObjeto * 100}% de las veces.`,
		"Los cofres se ganan jugando. Ninguna reliquia se vende por Robux.",
	} do
		texto(contenido, t, UDim2.fromOffset(664, 18), UDim2.fromOffset(4, y), true).TextColor3 = CLARO
		y += 21
	end
	return y + 4
end
function PINTORES.Tienda(): number
	texto(contenido, `🪙 {num("Monedas")} monedas · sólo funciona dentro del refugio`, UDim2.fromOffset(450, 26), UDim2.fromOffset(4, 2), true).TextColor3 = ORO
	local m = boton(contenido, if Efectos.musicaActiva then "🎵 Música: sí" else "🔇 Música: no", UDim2.fromOffset(170, 32), UDim2.fromOffset(500, 0), Color3.fromRGB(90, 90, 140))
	relleno(m, 0.14)
	m.Activated:Connect(function()
		Efectos.alternarMusica()
		pintar()
	end)
	local cosas: { { id: string, nombre: string, texto: string, precio: number } } = {}
	for _, id in Config.OrdenObjetos do
		local o = Config.Objetos[id]
		table.insert(cosas, { id = id, nombre = o.icono .. " " .. o.nombre, texto = o.texto, precio = o.precio })
	end
	table.insert(cosas, { id = "CofreComun", nombre = "📦 Cofre común", texto = "Una reliquia al azar (mira la pestaña Botín)", precio = Config.Tienda.CofreComun })
	table.insert(cosas, { id = "ReiniciarPuntos", nombre = "🔄 Reiniciar atributos", texto = "Te devuelve todos los puntos para repartirlos otra vez", precio = Config.Tienda.ReiniciarPuntos })
	for i, x in cosas do
		local f = marco(contenido, UDim2.fromOffset(672, 58), UDim2.fromOffset(0, 38 + (i - 1) * 65), PANEL)
		redondo(f, 12)
		texto(f, x.nombre, UDim2.fromOffset(440, 28), UDim2.fromOffset(14, 4), true)
		texto(f, x.texto, UDim2.fromOffset(480, 18), UDim2.fromOffset(16, 35), true).TextColor3 = CLARO
		local b = boton(f, "🪙 " .. x.precio, UDim2.fromOffset(120, 42), UDim2.new(1, -132, 0, 8), if num("Monedas") >= x.precio then VERDE else GRIS)
		relleno(b, 0.15)
		b.Activated:Connect(function()
			Efectos.sonido("boton")
			Remotos.Comprar:FireServer(x.id)
		end)
	end
	return 44 + #cosas * 65
end

local pestanas: { [string]: TextButton } = {}
for i, p in { { "Reliquias", "🗡️ Reliquias" }, { "Habilidades", "📖 Habilidades" }, { "Mejoras", "🔨 Mejoras" }, { "Probabilidades", "🎲 Botín" }, { "Tienda", "🛒 Tienda" } } do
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
		pestana = "Mejoras"
	end
	pintar()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if menu.Visible then cerrar else nil
	end
end
function Interfaz.abrirMejoras()
	pestana = "Mejoras"
	contenido.CanvasPosition = Vector2.zero
	if menu.Visible then
		pintar()
	else
		Interfaz.alternarMenu()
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
local MENU: { [string]: boolean } = { Arma = true, Poder = true, Puntos = true, Monedas = true, Esencias = true }
yo.AttributeChanged:Connect(function(nombre)
	if nombre == "Energia" or nombre == "EnergiaMax" then
		local max = math.max(1, num("EnergiaMax"))
		energia.Size = UDim2.fromScale(math.clamp(num("Energia") / max, 0, 1), 1)
		energiaTxt.Text = `⚡ {num("Energia")} / {max}`
		return
	end
	refrescar()
	if (MENU[nombre] or string.match(nombre, "^Atr") or string.match(nombre, "^Mejora") or string.match(nombre, "^Rework")) and not pendiente then -- junta varios cambios en un solo repintado
		pendiente = true
		task.defer(function()
			pendiente = false
			pintar()
		end)
	end
end)
refrescar()

task.spawn(function() -- la vida tiene su propia barra; la barra de objetos es la normal de Roblox
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

return Interfaz
