--!strict
-- Pantalla de juego: vida, energía, ataques, misión, avisos, jefe, premios y el «¡JALA!» de las armas escondidas.
-- El menú (reliquias, mejoras, altar, equipo…) está en Menu.luau.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))

local Piezas = require(script.Parent:WaitForChild("Piezas"))
local num, txt = Piezas.num, Piezas.txt
local redondo, borde, marco, texto, boton, relleno = Piezas.redondo, Piezas.borde, Piezas.marco, Piezas.texto, Piezas.boton, Piezas.relleno
local BLANCO, FONDO, PANEL, ORO, GRIS = Piezas.BLANCO, Piezas.FONDO, Piezas.PANEL, Piezas.ORO, Piezas.GRIS

local yo = Players.LocalPlayer
local Interfaz = {}
Interfaz.num, Interfaz.txt = num, txt

local gui = Piezas.pantalla("Reliquias", 1, Enum.ScreenInsets.CoreUISafeInsets)
Interfaz.gui = gui
-- El «¡JALA!» va en su propia pantalla: mientras jalas, todo lo demás se esconde.
local guiJalon = Piezas.pantalla("Jalon", 6, Enum.ScreenInsets.CoreUISafeInsets)
guiJalon.Enabled = false
-- Todo se mide como si la pantalla fuera de 1100 × 640 y se agranda o achica junto: un lienzo que siempre la cubre entera.
local function crearLienzo(padre: ScreenGui): (Frame, UIScale)
	local e = Instance.new("UIScale")
	local l = marco(padre, UDim2.fromScale(1, 1), UDim2.new())
	e.Parent = l
	return l, e
end
local lienzo, escala = crearLienzo(gui)
local lienzoJalon, escalaJalon = crearLienzo(guiJalon)
Interfaz.lienzo, Interfaz.escala = lienzo, escala
local function ajustar()
	local cam = workspace.CurrentCamera
	if cam then
		local s = math.clamp(math.min(cam.ViewportSize.X / 1100, cam.ViewportSize.Y / 640), 0.55, 1.3)
		lienzo.Size, lienzoJalon.Size = UDim2.fromScale(1 / s, 1 / s), UDim2.fromScale(1 / s, 1 / s)
		escala.Scale, escalaJalon.Scale = s, s
	end
end
ajustar()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
end

-- ===== Panel de estado =====
local estado = marco(lienzo, UDim2.fromOffset(270, 102), UDim2.fromOffset(12, 10))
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
local exp, expTxt = barra(82, 19, Color3.fromRGB(235, 180, 60))

-- ===== Misión, zona y avisos =====
local mision = marco(lienzo, UDim2.fromOffset(430, 52), UDim2.new(0.5, 0, 0, 10), FONDO, 0.25)
redondo(mision, 10)
local misionTxt = texto(mision, "", UDim2.new(1, -20, 1, -8), UDim2.fromOffset(10, 4)) -- caben dos renglones: en celular se tiene que leer
Piezas.tope(misionTxt, 26)
local zona = texto(lienzo, "", UDim2.fromOffset(480, 44), UDim2.new(0.5, 0, 0, 106))
zona.TextTransparency = 1
zona.TextStrokeTransparency = 1
local avisos = marco(lienzo, UDim2.fromOffset(480, 160), UDim2.new(0.5, 0, 0, 156))
avisos.ZIndex = 10 -- encima del menú, que va en 5
local lista = Instance.new("UIListLayout")
lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
lista.Padding = UDim.new(0, 4)
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Parent = avisos
local turno = 0

local COLORES: { [string]: Color3 } = { bien = Color3.fromRGB(65, 140, 80), mal = Color3.fromRGB(165, 55, 50), nivel = Color3.fromRGB(200, 145, 35) }
-- Se ven 4 a la vez. Los demás esperan su turno, y durante una escena esperan todos: ninguno se pierde.
-- Sólo los «no se puede» caducan: tarde ya no se entienden.
type Aviso = { texto: string, tipo: string, caduca: number }
local enEspera: { Aviso } = {}
local aLaVista: { [TextLabel]: string } = {}
local function sacarAvisos()
	while gui.Enabled and #enEspera > 0 do
		local cuantos = 0
		for _ in aLaVista do
			cuantos += 1
		end
		if cuantos >= 4 then
			return
		end
		local x = table.remove(enEspera, 1) :: Aviso
		if os.clock() > x.caduca then
			continue
		end
		local largo = (utf8.len(x.texto) or 0) > 46 -- en dos renglones, para no achicar la letra
		local a = texto(avisos, x.texto, UDim2.new(1, -10, 0, if largo then 50 else 32), UDim2.new())
		aLaVista[a] = x.texto
		turno += 1
		a.LayoutOrder = turno
		a.BackgroundColor3 = COLORES[x.tipo] or COLORES.bien
		a.BackgroundTransparency = 0.1
		redondo(a, 9)
		relleno(a, if largo then 0.07 else 0.12)
		task.delay(if largo then 3.6 else 2.8, function()
			TweenService:Create(a, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			aLaVista[a] = nil
			a:Destroy()
			sacarAvisos()
		end)
	end
end
gui:GetPropertyChangedSignal("Enabled"):Connect(sacarAvisos)
function Interfaz.avisar(t: string, tipo: string)
	for _, x in enEspera do
		if x.texto == t then
			return -- ya está en la fila
		end
	end
	if tipo == "mal" then -- un «no se puede» repetido no se amontona
		for _, visto in aLaVista do
			if visto == t then
				return
			end
		end
	end
	table.insert(enEspera, { texto = t, tipo = tipo, caduca = if tipo == "mal" then os.clock() + 2 else math.huge })
	sacarAvisos()
end

-- Mientras hay un letrero grande en la pantalla (venciste, te vencieron) los avisos salen debajo, para que no se encimen.
local bajadas = 0
function Interfaz.bajarAvisos(dura: number)
	bajadas += 1
	local esta = bajadas
	avisos.Position = UDim2.fromScale(0.5, 0.43)
	task.delay(dura, function()
		if bajadas == esta then
			avisos.Position = UDim2.new(0.5, 0, 0, 156)
		end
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
local jefe = marco(lienzo, UDim2.fromOffset(480, 34), UDim2.new(0.5, 0, 0, 68), FONDO, 0.1)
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
type Ranura = { boton: TextButton, sombra: Frame, icono: TextLabel, tecla: TextLabel, mando: ImageLabel, tiempo: TextLabel, borde: UIStroke }
type Seccion = { marco: Frame, borde: UIStroke, titulo: TextLabel, nivel: Frame, ranuras: { Ranura }, familia: string?, exp: number, gano: number }
local acciones = marco(lienzo, UDim2.fromScale(1, 1), UDim2.new())
Interfaz.acciones = acciones
-- El mando de PlayStation y el de Xbox no llaman igual a sus botones: Roblox da el dibujo del que esté conectado.
local function dibujoMando(padre: Instance, tam: number, pos: UDim2): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size, i.Position = UDim2.fromOffset(tam, tam), pos
	i.ScaleType = Enum.ScaleType.Fit
	i.Parent = padre
	return i
end
local function ranura(padre: Instance): Ranura
	local b = boton(padre, "", UDim2.fromOffset(64, 64), UDim2.new(), PANEL)
	b.ClipsDescendants = true
	local filo = borde(b, ORO, 2)
	local icono = texto(b, "", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.1))
	local sombra = marco(b, UDim2.fromScale(1, 0), UDim2.new(), Color3.new(0, 0, 0), 0.4)
	local tiempo = texto(b, "", UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.25))
	local t = texto(b, "", UDim2.fromScale(0.6, 0.3), UDim2.fromScale(0.05, 0.68), true)
	return { boton = b, sombra = sombra, icono = icono, tecla = t, mando = dibujoMando(b, 25, UDim2.new(0, 2, 1, -27)), tiempo = tiempo, borde = filo }
end
local ANCHO, ALTO = 4 * 68 + 12, 98
local function seccion(): Seccion
	local m = marco(acciones, UDim2.fromOffset(ANCHO, ALTO), UDim2.new(), FONDO, 0.35)
	redondo(m, 14)
	local filo = borde(m, GRIS, 2)
	local titulo = texto(m, "", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 3), true)
	local nivel = Piezas.barra(m, UDim2.new(1, -20, 0, 4), UDim2.fromOffset(10, 22), ORO, 0) -- experiencia de la reliquia
	local lista = {}
	for i = 1, 4 do
		local r = ranura(m)
		r.boton.Position = UDim2.fromOffset(8 + (i - 1) * 68, 28)
		lista[i] = r
	end
	return { marco = m, borde = filo, titulo = titulo, nivel = nivel, ranuras = lista, familia = nil, exp = 0, gano = 0 }
end
local secciones: { [string]: Seccion } = { arma = seccion(), poder = seccion() }
local esquiva = ranura(acciones)
esquiva.icono.Text = "👟"
local botonMenu = boton(lienzo, "🎒 Menú", UDim2.fromOffset(120, 44), UDim2.fromOffset(12, 120), Color3.fromRGB(150, 100, 50))
relleno(botonMenu, 0.14)
local puntito = texto(botonMenu, "", UDim2.fromOffset(30, 30), UDim2.new(1, -14, 0, -14))
local menuMando = dibujoMando(botonMenu, 34, UDim2.new(1, 6, 0.5, -17))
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
local MANDO = { Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL2 }
-- Las misiones dicen [poder] o [menu]: aquí se cambia por lo que toca en cada aparato.
local PISTAS: { [string]: { [string]: string } } = {
	pc = { poder = "(tecla Z)", menu = "(tecla M)" },
	tactil = { poder = "(toca su primer botón)", menu = "(botón 🎒)" },
	mando = { poder = "(sácalo con L1/R1 y aprieta R2)", menu = "(cruceta abajo)" },
}
local function aparato(): string
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then "tactil" elseif p == Enum.PreferredInput.Gamepad then "mando" else "pc"
end

local tarjeta = marco(lienzo, UDim2.fromOffset(360, 122), UDim2.fromOffset(12, 174), FONDO, 0.05) -- premio conseguido (más abajo se llena)
tarjeta.ZIndex = 10 -- encima del menú: ahí sale lo que da un cofre comprado

-- Botones propios de los objetos. Con menos de 1024 px de ancho la barra de Roblox sólo enseña 3 casillas:
-- en el celular, las pociones quedarían guardadas en plena pelea.
local objetos = marco(acciones, UDim2.fromOffset(#Config.OrdenObjetos * 68, 64), UDim2.new())
local filaObjetos = Instance.new("UIListLayout")
filaObjetos.FillDirection = Enum.FillDirection.Horizontal
filaObjetos.HorizontalAlignment = Enum.HorizontalAlignment.Right
filaObjetos.SortOrder = Enum.SortOrder.LayoutOrder
filaObjetos.Padding = UDim.new(0, 4)
filaObjetos.Parent = objetos
local fichas: { [string]: Ranura } = {}
Interfaz.objetos = {} :: { [string]: TextButton }
for i, id in Config.OrdenObjetos do
	local r = ranura(objetos)
	r.boton.LayoutOrder = i
	r.icono.Text = Config.Objetos[id].icono
	r.borde.Color = Config.Objetos[id].color
	fichas[id], Interfaz.objetos[id] = r, r.boton
end
local objetoListo = 0 -- hasta cuándo hay que esperar para usar otro
function Interfaz.gastoObjeto()
	objetoListo = os.clock() + Config.EsperaObjeto
end

-- ===== Lo que ya trae Roblox =====
-- La barra de objetos (abajo al centro), la lista de jugadores (arriba a la derecha) y el chat se dibujan SIEMPRE encima de lo nuestro.
-- Por eso todo lo nuestro va en los huecos: ataques abajo a la derecha; vida, menú y premios arriba a la izquierda.
local function esCelular(): boolean
	local cam = workspace.CurrentCamera
	return aparato() == "tactil" and cam ~= nil and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) <= 500
end
local function acomodarChat(alto: number) -- alto: lo que queda libre abajo de la tarjeta de premio
	local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if chat and not esCelular() then -- en celular el chat está cerrado hasta que lo tocan: se queda como viene
		local tablet = aparato() == "tactil" -- abajo taparía el control de caminar
		chat.VerticalAlignment = if tablet then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Bottom
		chat.WidthScale = 0.62
		chat.HeightScale = if tablet then 0.5 else math.clamp((alto - 60) / 275, 0.5, 0.8) -- mide 275 px, más la caja donde se escribe
	end
end
-- Con el menú abierto y en las escenas se esconden, para que no tapen botones.
local estorban: { [string]: boolean } = {}
local function prenderRoblox(): boolean
	local si = next(estorban) == nil
	GuiService.TouchControlsEnabled = si
	-- El chat se apaga con sus propios ajustes: apagarlo con SetCoreGuiEnabled a veces lo descompone al volver.
	local ventana, caja = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration"), TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	if ventana and caja and (si or not esCelular()) then
		ventana.Enabled, caja.Enabled = si, si
	end
	return (pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) -- la vida tiene su propia barra
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, si)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, si)
	end))
end
function Interfaz.despejar(motivo: string, si: boolean)
	estorban[motivo] = if si then true else nil
	prenderRoblox()
end
task.spawn(function() -- al entrar, Roblox puede tardar un momento en tenerlos listos
	for _ = 1, 20 do
		if prenderRoblox() then
			break
		end
		task.wait(0.5)
	end
end)
local tamanos: { UIScale } = {}
local centro = 480 -- ancho que queda libre en medio, arriba
for _, g in { mision, jefe, zona, avisos } :: { GuiObject } do
	g.AnchorPoint = Vector2.new(0.5, 0)
end
for _, g in { secciones.arma.marco, secciones.poder.marco, esquiva.boton, objetos } :: { GuiObject } do
	g.AnchorPoint = Vector2.new(1, 1)
	local e = Instance.new("UIScale")
	e.Parent = g
	table.insert(tamanos, e)
end
local function pintarMando(i: ImageLabel, tecla: Enum.KeyCode): boolean -- ¿hay dibujo que enseñar?
	i.Image = if aparato() == "mando" then UserInputService:GetImageForKeyCode(tecla) else ""
	return i.Image ~= ""
end
local function acomodar()
	local modo = aparato()
	local libre = 78 -- alto de la barra de Roblox
	if modo == "tactil" then -- y del botón de saltar, que empieza a 90 px del borde en celular y a 210 px en tablet
		libre = if esCelular() then 98 else 218
	end
	-- La lista de jugadores ocupa unos 324 px (en celular no sale): lo de en medio se angosta para no quedar debajo.
	centro = if esCelular() then 480 else math.clamp((gui.AbsoluteSize.X - 668) / escala.Scale, 300, 480)
	mision.Size = UDim2.fromOffset(math.min(centro, 420), 52)
	jefe.Size = UDim2.fromOffset(centro, 34)
	zona.Size = UDim2.fromOffset(centro, 44)
	avisos.Size = UDim2.fromOffset(centro, 160)
	-- El menú va junto a la vida si cabe sin tapar la misión; si no, debajo. En tablet, abajo está el chat: va junto, pero sin letras.
	local cabe = gui.AbsoluteSize.X / escala.Scale >= 1270
	local corto = not cabe and modo == "tactil" and not esCelular()
	local alto = if corto then 48 elseif esCelular() then 66 else 44 -- en celular todo se achica: más grande, para el dedo
	botonMenu.Text = if corto then "🎒" else "🎒 Menú"
	botonMenu.Size = UDim2.fromOffset(if corto then 48 elseif esCelular() then 150 else 120, alto)
	botonMenu.Position = if cabe or corto then UDim2.fromOffset(286, 9) else UDim2.fromOffset(12, 120)
	tarjeta.Position = UDim2.fromOffset(12, if cabe or corto then 120 else 130 + alto)
	acomodarChat(gui.AbsoluteSize.Y - 314 * escala.Scale)
	local f = if modo == "tactil" then 1.2 else 1
	for _, e in tamanos do
		e.Scale = f
	end
	local y = -libre / escala.Scale
	secciones.poder.marco.Position = UDim2.new(1, -12, 1, y)
	secciones.arma.marco.Position = UDim2.new(1, -12, 1, y - (ALTO + 8) * f)
	esquiva.boton.Position = UDim2.new(1, -22 - ANCHO * f, 1, y - 6)
	objetos.Position = UDim2.new(1, -12, 1, y - 2 * (ALTO + 8) * f)
	local cam = workspace.CurrentCamera
	objetos.Visible = UserInputService.TouchEnabled and cam ~= nil and cam.ViewportSize.X < 1024 -- la misma regla con la que Roblox deja su barra en 3 casillas
	for tipo, s in secciones do
		for i, r in s.ranuras do
			local t, dibujo = TECLAS[modo], pintarMando(r.mando, MANDO[i])
			r.tecla.Text = if t and not dibujo then t[tipo][i] else ""
		end
	end
	local dibujo = pintarMando(esquiva.mando, Enum.KeyCode.ButtonB)
	esquiva.tecla.Text = if modo == "pc" then "Shift/G" elseif modo == "mando" and not dibujo then "B" else ""
	pintarMando(menuMando, Enum.KeyCode.DPadDown)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(acomodar)
escala:GetPropertyChangedSignal("Scale"):Connect(acomodar)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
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
function Interfaz.rework(familia: string, i: number): number
	return Config.reworkDe(yo:GetAttribute("Rework" .. familia), i)
end

function Interfaz.refrescarRanuras(recargas: { [string]: { fin: number, total: number } })
	local ahora, e = os.clock(), num("Energia")
	local mano = Interfaz.enMano()
	local conMando = aparato() == "mando"
	for id, r in fichas do
		local n, falta = num("Obj_" .. id), objetoListo - ahora
		r.boton.Visible = n > 0
		r.tecla.Text = "x" .. n
		r.sombra.Size = UDim2.fromScale(1, math.clamp(falta / Config.EsperaObjeto, 0, 1))
	end
	for tipo, s in secciones do
		local familia, rareza = equipada(tipo)
		local f = if familia then Habilidades.Familias[familia] else nil
		local activa = mano == tipo
		local nombre = if tipo == "arma" then "🗡️ ARMA" else "✨ PODER"
		if f and familia then
			local nivel, lleva, pide = num("Rel" .. familia), num("RelExp" .. familia), num("RelPide" .. familia)
			s.titulo.Text = `{nombre} · {f.corto} {Botin.Rarezas[rareza].icono} · Nv {nivel}{if conMando and not activa then " · L1/R1" else ""}`
			s.nivel.Size = UDim2.fromScale(if pide > 0 then math.clamp(lleva / pide, 0, 1) else 1, 1)
			if s.familia == familia and s.exp ~= lleva then
				s.gano = ahora -- acaba de aprender algo: la barrita brilla
			end
			s.familia, s.exp = familia, lleva
			s.nivel.BackgroundColor3 = BLANCO:Lerp(f.color, math.clamp((ahora - s.gano) / 0.8, 0, 1))
		else
			s.nivel.Size = UDim2.fromScale(0, 1)
			s.titulo.Text = nombre .. " · aún no tienes"
		end
		s.titulo.TextColor3 = if activa then ORO else Color3.fromRGB(200, 190, 175)
		s.borde.Color = if activa and f then f.color else GRIS
		s.borde.Thickness = if activa then 3 else 1
		for i, r in s.ranuras do
			r.tecla.Visible = activa or not conMando -- con mando, los mismos botones sirven para lo que lleves en la mano
			r.mando.Visible = r.tecla.Visible
			local h = if f then f.habilidades[i] else nil
			local cerrada = familia ~= nil and i > num("Abre" .. familia)
			r.icono.Text = if h and not cerrada then h.icono else "🔒"
			local rec = if familia then recargas[familia .. i] else nil
			local falta = if rec then rec.fin - ahora else 0
			r.sombra.Size = UDim2.fromScale(1, if rec and falta > 0 then math.clamp(falta / rec.total, 0, 1) else 0)
			r.tiempo.Text = if cerrada then `Nv {Config.nivelQuePide(rareza, i, 0)}` elseif falta > 0.6 then tostring(math.ceil(falta)) else ""
			r.icono.TextTransparency = if h == nil or cerrada or e < h.energia then 0.6 else 0
			r.boton.BackgroundColor3 = if f and not cerrada then f.color2:Lerp(FONDO, 0.66) else PANEL
			local rework = if familia then Interfaz.rework(familia, i) else 0
			r.borde.Color = if cerrada or not f then GRIS elseif rework > 0 then BLANCO:Lerp(f.color, 0.35) else f.color
			r.borde.Thickness = 2 + rework * 1.5
		end
	end
	local re = recargas.Esquivar
	local falta = if re then re.fin - ahora else 0
	esquiva.sombra.Size = UDim2.fromScale(1, if re and falta > 0 then math.clamp(falta / re.total, 0, 1) else 0)
end

-- ===== Botín conseguido =====
redondo(tarjeta, 16)
local tarjetaBorde = borde(tarjeta, BLANCO, 4)
local tIcono = texto(tarjeta, "", UDim2.fromOffset(84, 84), UDim2.fromOffset(16, 19))
local tNombre = texto(tarjeta, "", UDim2.fromOffset(236, 29), UDim2.fromOffset(112, 9), true)
local tRareza = texto(tarjeta, "", UDim2.fromOffset(236, 30), UDim2.fromOffset(112, 38), true)
local tExtra = texto(tarjeta, "", UDim2.fromOffset(236, 42), UDim2.fromOffset(112, 71), true)
Piezas.tope(tExtra, 22)
tExtra.TextWrapped = true
tarjeta.Visible = false
type Premio = { icono: string, nombre: string, rareza: string, extra: string, color: Color3, grande: boolean }
local cola: { Premio } = {}
local mostrando = false
local function mostrarPremios()
	if mostrando then
		return
	end
	mostrando = true
	while #cola > 0 do
		local p = table.remove(cola, 1) :: Premio
		tIcono.Text, tNombre.Text, tRareza.Text, tExtra.Text = p.icono, p.nombre, p.rareza, p.extra
		tRareza.TextColor3, tarjetaBorde.Color = p.color, p.color
		tarjeta.Visible = true
		tarjeta.Size = UDim2.fromOffset(300, 88)
		TweenService:Create(tarjeta, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(360, 122) }):Play()
		Efectos.sonido(if p.grande then "victoria" else "recoger", nil, if p.grande then 0.8 else 1)
		if p.grande then
			Efectos.sacudir(0.4)
		end
		task.wait(if #cola > 0 then 2 else 3.5)
	end
	tarjeta.Visible = false
	mostrando = false
end
-- `clave`: una reliquia ("Fuego|3") o una pieza de equipo ("espalda|JefeGuerra").
function Interfaz.botin(clave: string, repetida: boolean, origen: string)
	local familia, rareza = Botin.leer(clave)
	if familia then
		if origen == "Arma escondida" then
			return -- la escena de sacarla ya la presenta
		end
		local f, r = Habilidades.Familias[familia], Botin.Rarezas[rareza]
		table.insert(cola, {
			icono = f.icono, nombre = f.nombre, rareza = r.icono .. " " .. r.nombre, color = r.color, grande = rareza >= 4,
			extra = if repetida then `Ya tenías una igual o mejor: +{r.venta} 🪙` elseif r.extra ~= "" then r.extra else `De: {origen}`,
		})
	else
		local puesto, jefe = string.match(clave, "^(%a+)|(%a+)$")
		local info = if puesto then Config.InfoPuestos[puesto] else nil
		if not info or not puesto or not jefe then
			return
		end
		table.insert(cola, {
			icono = info.icono, nombre = Config.Equipo[jefe][puesto], rareza = "Equipo de jefe", color = Color3.fromRGB(255, 170, 60), grande = true,
			extra = `De: {origen} · {info.texto}`,
		})
	end
	task.spawn(mostrarPremios)
end

-- ===== «¡JALA!»: sacar un arma escondida a toques =====
local jalon = marco(lienzoJalon, UDim2.fromOffset(420, 210), UDim2.new(0.5, -210, 1, -290))
local jalonTxt = texto(jalon, "¡JALA!", UDim2.fromOffset(420, 62), UDim2.new())
jalonTxt.TextColor3 = ORO
jalonTxt.TextStrokeTransparency = 0
local jalonFondo = marco(jalon, UDim2.fromOffset(420, 26), UDim2.fromOffset(0, 66), FONDO, 0.1)
redondo(jalonFondo, 13)
borde(jalonFondo, ORO, 2)
local jalonLleno = marco(jalonFondo, UDim2.fromScale(0, 1), UDim2.new(), ORO)
redondo(jalonLleno, 13)
local jalonBoton = boton(jalon, "✊ TOCA RÁPIDO", UDim2.fromOffset(280, 84), UDim2.fromOffset(20, 106), Color3.fromRGB(190, 110, 40))
relleno(jalonBoton, 0.2)
local soltarBoton = boton(jalon, "Soltar", UDim2.fromOffset(94, 60), UDim2.fromOffset(314, 118), GRIS)
relleno(soltarBoton, 0.22)
Interfaz.jalonBoton, Interfaz.soltarBoton = jalonBoton, soltarBoton
local jalonMando, soltarMando = dibujoMando(jalonBoton, 44, UDim2.new(0, -22, 0.5, -22)), dibujoMando(soltarBoton, 36, UDim2.new(1, -18, 0.5, -18))
function Interfaz.jalando(si: boolean)
	local modo = aparato()
	jalonBoton.Text = if modo == "pc" then "✊ CLIC RÁPIDO" elseif modo == "mando" then "✊ ¡RÁPIDO!" else "✊ TOCA RÁPIDO"
	pintarMando(jalonMando, Enum.KeyCode.ButtonX)
	pintarMando(soltarMando, Enum.KeyCode.ButtonB)
	guiJalon.Enabled = si
	jalonLleno.Size = UDim2.fromScale(0, 1)
end
function Interfaz.avanceJalon(f: number)
	jalonLleno.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1)
	jalonLleno.BackgroundColor3 = ORO:Lerp(BLANCO, math.clamp(f, 0, 1))
end
function Interfaz.golpeJalon()
	jalonTxt.Rotation = if jalonTxt.Rotation > 0 then -4 else 4
end

-- Lista de lo que pide un arma escondida, con lo que ya cumples.
local faltan = marco(lienzo, UDim2.fromOffset(440, 214), UDim2.new(0.5, 0, 0.5, -130), FONDO, 0.06)
faltan.AnchorPoint = Vector2.new(0.5, 0)
redondo(faltan, 16)
borde(faltan, Color3.fromRGB(170, 120, 255), 3)
faltan.Visible = false
local turnoFaltan = 0
function Interfaz.requisitos(id: string)
	turnoFaltan += 1
	local turno = turnoFaltan
	for _, h in faltan:GetChildren() do
		if h:IsA("TextLabel") then
			h:Destroy()
		end
	end
	texto(faltan, "🔒 El arma no se mueve", UDim2.new(1, -32, 0, 34), UDim2.fromOffset(16, 12)).TextColor3 = ORO
	texto(faltan, "Todavía no te considera digno. Te falta:", UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 50)).TextColor3 = Piezas.CLARO
	for i, r in Config.Escondidas[id].requisitos do
		local ya, tiene = Config.cumple(yo, r)
		texto(faltan, `{if ya then "✅" else "❌"} {r.texto}{if ya or r.valor == 1 then "" else ` ({tiene}/{r.valor})`}`, UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, 50 + i * 38), true)
	end
	faltan.Size = UDim2.fromOffset(math.min(centro, 440), 214)
	faltan.Position = UDim2.new(0.5, if aparato() == "tactil" then -94 else 0, 0.5, -130) -- en el celular, sin tapar los botones
	faltan.Visible = true
	Efectos.sonido("choque", nil, 0.6)
	task.delay(5, function()
		if turno == turnoFaltan then
			faltan.Visible = false
		end
	end)
end

-- ===== Flecha de misión =====
local flecha = Instance.new("BillboardGui")
flecha.Size = UDim2.fromOffset(70, 80)
flecha.StudsOffset = Vector3.new(0, 7, 0)
flecha.AlwaysOnTop = true
flecha.ResetOnSpawn = false
flecha.Enabled = false
flecha.Parent = gui.Parent
texto(flecha, "⬇️", UDim2.fromScale(1, 0.62), UDim2.new())
local flechaTxt = texto(flecha, "", UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.64))
function Interfaz.flecha(miPos: Vector3?)
	local nombre = txt("Objetivo")
	local mapa = workspace:FindFirstChild("Mapa")
	local o = if nombre ~= "" and mapa then mapa:FindFirstChild(nombre) else nil
	local zonaMeta = (Config.ZonaDeEntrada :: { [string]: Config.Zona? })[nombre]
	local llego = zonaMeta ~= nil and miPos ~= nil and Config.dentro(zonaMeta, miPos)
	if gui.Enabled and o and o:IsA("BasePart") and miPos and not llego and (o.Position - miPos).Magnitude > 14 then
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
	misionTxt.Text = "🎯 " .. string.gsub(txt("Mision"), "%[(%a+)%]", PISTAS[aparato()])
	local sube = num("ExpSubir")
	exp.Size = UDim2.fromScale(if sube > 0 then math.clamp(num("Exp") / sube, 0, 1) else 1, 1)
	expTxt.Text = if sube > 0 then `{num("Exp")} / {sube}` else "Nivel máximo"
	puntito.Text = if num("Puntos") > 0 then "🔴" else ""
end
function Interfaz.vida(v: number, max: number)
	vida.Size = UDim2.fromScale(if max > 0 then math.clamp(v / max, 0, 1) else 0, 1)
	vidaTxt.Text = `❤️ {math.ceil(v)} / {math.ceil(max)}`
end
local function pintarEnergia()
	local max = num("EnergiaMax")
	if max > 0 then
		energia.Size = UDim2.fromScale(math.clamp(num("Energia") / max, 0, 1), 1)
		energiaTxt.Text = `⚡ {num("Energia")} / {max}`
	end
end
yo.AttributeChanged:Connect(function(nombre)
	if nombre == "Energia" or nombre == "EnergiaMax" then
		pintarEnergia()
	elseif nombre == "Jalon" then
		Interfaz.avanceJalon(num("Jalon"))
	else
		refrescar()
	end
end)
refrescar()
pintarEnergia()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refrescar)

return Interfaz
