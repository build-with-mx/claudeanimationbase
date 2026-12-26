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
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Mano = require(script.Parent:WaitForChild("Mano"))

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
local tituloNivel = Piezas.renglon(estado, "Nivel", "⭐", "Nivel 1", UDim2.fromOffset(150, 24), UDim2.new())
local monedas = Piezas.renglon(estado, "Monedas", "🪙", "0", UDim2.fromOffset(115, 24), UDim2.fromOffset(155, 0))
monedas.TextColor3 = ORO
local function barra(y: number, alto: number, color: Color3, icono: string?, emoji: string?): (Frame, TextLabel)
	local f = marco(estado, UDim2.new(1, 0, 0, alto), UDim2.fromOffset(0, y), FONDO, 0.15)
	redondo(f, 7)
	local r = marco(f, UDim2.fromScale(1, 1), UDim2.new(), color)
	redondo(r, 7)
	if icono and emoji then
		Piezas.dibujo(f, icono, emoji, UDim2.fromOffset(alto + 4, alto + 4), UDim2.fromOffset(2, -2))
		return r, texto(f, "", UDim2.new(1, -alto - 18, 1, -4), UDim2.fromOffset(alto + 12, 2), true)
	end
	return r, texto(f, "", UDim2.new(1, -12, 1, -4), UDim2.fromOffset(6, 2), true)
end
local vida, vidaTxt = barra(28, 26, Color3.fromRGB(215, 60, 60), "Vida", "❤️")
local energia, energiaTxt = barra(58, 20, Color3.fromRGB(70, 150, 235), "Energia", "⚡")
local exp, expTxt = barra(82, 19, Color3.fromRGB(235, 180, 60))

-- ===== Misión y anuncios =====
-- Comparten UN solo lugar, dentro de la barra de arriba de Roblox si cabe, y los anuncios pasan de uno en uno: nada se atraviesa mientras peleas.
-- En celular y tablet la misión se lee unos segundos y se guarda en su pergamino (al tocarlo vuelve a salir). A quien apenas empieza no se le guarda.
local mision = boton(lienzo, "", UDim2.fromOffset(40, 40), UDim2.new(), FONDO)
mision.Name = "Mision"
mision.AutoButtonColor = false
mision.BackgroundTransparency = 0.4
mision.ClipsDescendants = true -- al guardarse, el texto se esconde detrás de la orilla
local misionDibujo = Piezas.dibujo(mision, "Mision", "🎯", UDim2.fromOffset(28, 28), UDim2.new())
local misionTxt = texto(mision, "", UDim2.new(), UDim2.new(), true)
local misionTope = Piezas.tope(misionTxt, 20)
local cartel = marco(lienzo, UDim2.fromOffset(430, 52), UDim2.new(0.5, 0, 0, 10), FONDO, 0.08)
cartel.ZIndex = 10 -- encima del menú, que va en 5
cartel.Visible = false
redondo(cartel, 10)
local cartelBorde = borde(cartel, ORO, 2.5)
local cartelTxt = texto(cartel, "", UDim2.new(1, -20, 1, -8), UDim2.fromOffset(10, 4))
local cartelTope = Piezas.tope(cartelTxt, 26)
local cartelSub = texto(cartel, "", UDim2.new(1, -20, 0.38, -2), UDim2.new(0, 10, 0.6, -2))
local cartelDibujo = Piezas.dibujo(cartel, "Nivel", "", UDim2.new(0, 44, 0.84, 0), UDim2.new(0, 8, 0.08, 0))
local tiraY, cartelX = 10, 0 -- dónde quedan los anuncios (ver `acomodar`)
local puesto = { x = 0, y = 10, alto = 40, letra = 20, tope = 440, medio = true, guarda = false } -- dónde queda la misión, en medidas del lienzo
local MISION_DURA, MISION_NOVATO = 7, 3 -- segundos a la vista; hasta qué nivel se queda siempre
local misionHasta, misionAbierta = 0, true
local function doblarMision(tarda: number)
	local largo = utf8.len(misionTxt.Text) or 0
	local texto1 = largo * puesto.letra * 0.47 -- lo que mide en un renglón
	local ancho = math.min(puesto.tope - puesto.alto - 12, if puesto.guarda and largo > 26 then texto1 * 0.6 else texto1) -- en celular, dos renglones cortos
	misionAbierta = not puesto.guarda or os.clock() < misionHasta or num("Nivel") < MISION_NOVATO
	local lado = puesto.alto * 0.72
	misionDibujo.Size, misionDibujo.Position = UDim2.fromOffset(lado, lado), UDim2.fromOffset((puesto.alto - lado) / 2, (puesto.alto - lado) / 2)
	misionTxt.Size, misionTxt.Position = UDim2.fromOffset(ancho, puesto.alto - 6), UDim2.fromOffset(puesto.alto, 3)
	misionTope.MaxTextSize = puesto.letra
	mision.AnchorPoint = Vector2.new(if puesto.medio then 0.5 else 0, 0)
	mision.Position = UDim2.fromOffset(puesto.x, puesto.y)
	local tam = UDim2.fromOffset(if misionAbierta then puesto.alto + ancho + 12 else puesto.alto, puesto.alto)
	if tarda > 0 then
		TweenService:Create(mision, TweenInfo.new(tarda, Enum.EasingStyle.Quint), { Size = tam }):Play()
	else
		mision.Size = tam
	end
end
local function verMision(t: number)
	misionHasta = os.clock() + t
	doblarMision(0.28)
	task.delay(t + 0.05, function()
		if misionAbierta and os.clock() >= misionHasta then
			doblarMision(0.35)
		end
	end)
end
mision.Activated:Connect(function()
	if puesto.guarda then
		verMision(if misionAbierta then 0 else MISION_DURA)
	end
end)

export type Anuncio = {
	titulo: string, sub: string?, color: Color3, dura: number,
	icono: string?, -- si no se dice, el del emoji con que empiece el título
	grupo: string?, -- uno nuevo del mismo grupo cambia al anterior en vez de formarse detrás
	urge: boolean?, -- pasa al frente de la fila
	fugaz: boolean?, -- un «no se puede»: el siguiente le quita el lugar
	caduca: number?, alSalir: (() -> ())?,
}
local COLORES: { [string]: Color3 } = { bien = Color3.fromRGB(110, 215, 130), mal = Color3.fromRGB(255, 95, 85), nivel = Color3.fromRGB(255, 205, 80) }
local fila: { Anuncio } = {}
local visto: Anuncio? = nil
local desde, dura, pasando = 0, 0, false
local function pintarAnuncio(a: Anuncio)
	local sub = a.sub or ""
	visto, desde, dura = a, os.clock(), a.dura
	local icono, titulo = a.icono, a.titulo
	local suyo, resto = Iconos.leer(titulo)
	if cartelDibujo:IsA("TextLabel") then
		icono = nil -- sin la lámina se queda el emoji del texto
	elseif suyo then
		icono, titulo = icono or suyo, resto
	end
	cartelDibujo.Visible = icono ~= nil
	if icono then
		Piezas.cambiar(cartelDibujo, icono, "")
	end
	local x = if icono then 58 else 10
	cartelTxt.Text, cartelSub.Text = titulo, sub
	cartelTxt.Position, cartelSub.Position = UDim2.fromOffset(x, 4), UDim2.new(0, x, 0.6, -2)
	cartelTxt.Size = if sub == "" then UDim2.new(1, -x - 10, 1, -8) else UDim2.new(1, -x - 10, 0.6, -5)
	cartelSub.Size = UDim2.new(1, -x - 10, 0.38, -2)
	cartelBorde.Color, cartelSub.TextColor3 = a.color, a.color:Lerp(BLANCO, 0.25)
	if a.alSalir then
		a.alSalir()
	end
end
-- Si hay más formados, cada uno se queda menos. Durante una escena esperan todos.
local function pasar()
	if pasando then
		return
	end
	pasando = true
	while #fila > 0 and gui.Enabled do
		local a = table.remove(fila, 1) :: Anuncio
		if os.clock() > (a.caduca or math.huge) then
			continue
		end
		pintarAnuncio(a)
		mision.Visible, cartel.Visible = false, true
		cartel.Position = UDim2.fromOffset(cartelX, tiraY - 16)
		TweenService:Create(cartel, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(cartelX, tiraY) }):Play()
		while gui.Enabled do
			local sigue = fila[1]
			if os.clock() - desde >= (if not sigue then dura elseif sigue.urge then math.min(dura, 0.9) else dura * 0.6) then
				break
			end
			task.wait(0.05)
		end
		local este = visto
		if not gui.Enabled and este and os.clock() - desde < 0.7 then
			table.insert(fila, 1, este) -- empezó una escena y no se alcanzó a leer
		end
		visto = nil
	end
	mision.Visible, cartel.Visible = true, false
	pasando = false
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	task.spawn(pasar)
end)
function Interfaz.anunciar(a: Anuncio)
	local ahora = visto
	if ahora and ((a.grupo and ahora.grupo == a.grupo) or (a.fugaz and ahora.fugaz)) then
		a.sub = a.sub or (if ahora.grupo == a.grupo then ahora.sub else nil)
		pintarAnuncio(a)
		return
	end
	for i, x in fila do
		if x.titulo == a.titulo or (a.grupo and x.grupo == a.grupo) then
			a.sub = a.sub or x.sub
			fila[i] = a
			return
		end
	end
	if #fila >= 8 then -- demasiadas cosas juntas: se va primero lo que menos importa
		for i, x in fila do
			if x.color == COLORES.bien then
				table.remove(fila, i)
				break
			end
		end
	end
	table.insert(fila, if a.urge then 1 else #fila + 1, a)
	task.spawn(pasar)
end
-- Un texto del servidor. Los «no se puede» pasan primero, duran poco y tarde ya no se entienden.
Interfaz.desvio = nil :: ((t: string, tipo: string) -> boolean)? -- con el menú abierto, él enseña los avisos cortos
function Interfaz.avisar(t: string, tipo: string, grupo: string?)
	local otro = Interfaz.desvio
	if otro and otro(t, tipo) then
		return
	end
	local mal = tipo == "mal"
	local largo = (utf8.len(t) or 0) > 46
	Interfaz.anunciar({
		titulo = t, color = COLORES[tipo] or COLORES.bien, dura = if mal then 1.6 elseif largo then 3 else 2.1,
		grupo = grupo, urge = mal, fugaz = mal, caduca = if mal then os.clock() + 2 else nil,
	})
end
-- Al entrar a un lugar: con la cara de su jefe, o el mapa si no hay peligro.
function Interfaz.zona(z: Config.Zona, peligro: boolean)
	local icono, titulo = if peligro then "Pelea" else "Secretos", z.nombre
	if Iconos.lamina() then
		titulo = string.match(titulo, "^%S+%s+(.+)$") or titulo -- sin su emoji
	end
	for _, tipo in Config.OrdenJefes do
		local j = Config.Enemigos[tipo].jefe
		if j and j.zona == z then
			icono = tipo
		end
	end
	Interfaz.anunciar({ titulo = titulo, icono = icono, color = if peligro then COLORES.mal else ORO, dura = 1.7, grupo = "zona", caduca = os.clock() + 5 })
end

-- Sin energía no hay letrero: parpadea su barra.
local energiaFondo = energia.Parent :: Frame
local energiaBorde = borde(energiaFondo, COLORES.mal, 4)
energiaBorde.Enabled = false
local apagado = 0
function Interfaz.sinEnergia()
	apagado = os.clock() + 0.6
	task.spawn(function()
		while os.clock() < apagado do
			energiaBorde.Enabled = not energiaBorde.Enabled
			task.wait(0.1)
		end
		energiaBorde.Enabled = false
	end)
end

-- ===== Jefe =====
local jefe = marco(lienzo, UDim2.fromOffset(480, 34), UDim2.new(0.5, 0, 0, 68), FONDO, 0.1)
redondo(jefe, 9)
local jefeBorde = borde(jefe, ORO, 2)
local jefeVida = marco(jefe, UDim2.fromScale(1, 1), UDim2.new(), ORO)
redondo(jefeVida, 9)
local jefeTxt = texto(jefe, "", UDim2.new(1, -96, 1, -10), UDim2.fromOffset(48, 5))
local jefeDibujo = Piezas.dibujo(jefe, "JefePiedra", "", UDim2.fromOffset(50, 50), UDim2.new(0, -6, 0.5, -25)) -- se sale un poco de la barra
jefe.Visible = false
-- `abierto`: tiene la guardia abierta; la barra lo dice y se pone dorada mientras dure. `cerrado`: se cubre y no le entra nada.
function Interfaz.jefe(tipo: string?, v: number, max: number, abierto: boolean?, cerrado: boolean?)
	local info = if tipo then Config.Enemigos[tipo] else nil
	jefe.Visible = info ~= nil
	if info and info.jefe and info.elemento then
		local color = Habilidades.Familias[info.elemento].color
		jefeBorde.Color = if cerrado then COLORES.mal elseif abierto then ORO else color
		jefeBorde.Thickness = if abierto or cerrado then 4 else 2
		jefeVida.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.35)
		jefeVida.Size = UDim2.fromScale(math.clamp(v / math.max(max, 1), 0, 1), 1)
		Piezas.cambiar(jefeDibujo, tipo :: string, info.jefe.icono)
		jefeTxt.Text = if cerrado then `{info.jefe.cubre or "Se cubre"}: ¡no le pegues!   {math.ceil(v)} / {math.ceil(max)}` elseif abierto then `¡Guardia abierta! Pégale ahora   {math.ceil(v)} / {math.ceil(max)}` else `{info.nombre}   {math.ceil(v)} / {math.ceil(max)}`
	end
end

-- ===== Habilidades =====
-- Un solo grupo de botones: el de lo que llevas en la mano, arma o poder. El golpe básico no tiene botón (tocar la pantalla, clic o R2).
-- En celular y tablet rodean el botón de saltar de Roblox; en PC y con mando van en fila, abajo a la derecha.
type Ranura = {
	boton: TextButton, sombra: Frame, telon: UIGradient, icono: GuiObject, tecla: TextLabel, mando: ImageLabel, tiempo: TextLabel,
	borde: UIStroke, esquinas: { UICorner }, pulso: UIScale, falta: number,
}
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
local function ranura(padre: Instance, nombre: string, emoji: string): Ranura
	local b = boton(padre, "", UDim2.fromOffset(64, 64), UDim2.new(), PANEL)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.AutoButtonColor = false -- al apretarlo late
	local filo = borde(b, ORO, 2)
	local icono = Piezas.dibujo(b, nombre, emoji, UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.08))
	local sombra = marco(b, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(0, 0, 0), 0.35)
	redondo(sombra, 12)
	sombra.Visible = false
	local telon = Instance.new("UIGradient") -- deja ver sólo la parte de arriba de la sombra, según lo que falte
	telon.Rotation = 90
	telon.Parent = sombra
	local tiempo = texto(b, "", UDim2.fromScale(0.8, 0.5), UDim2.fromScale(0.1, 0.25))
	local t = texto(b, "", UDim2.fromScale(0.72, 0.27), UDim2.fromScale(0.14, 0.7))
	local pulso = Instance.new("UIScale")
	pulso.Parent = b
	local esquinas: { UICorner } = {}
	for _, g in { b, sombra } :: { GuiObject } do
		local c = g:FindFirstChildOfClass("UICorner")
		if c then
			table.insert(esquinas, c)
		end
	end
	return {
		boton = b, sombra = sombra, telon = telon, icono = icono, tecla = t, mando = dibujoMando(b, 25, UDim2.new(0.5, -12, 1, -26)),
		tiempo = tiempo, borde = filo, esquinas = esquinas, pulso = pulso, falta = 0,
	}
end
-- Lo que falta para volver a usarlo, de 1 a 0: la sombra sube como un telón.
local function enfriar(r: Ranura, falta: number)
	local f = math.ceil(math.clamp(falta, 0, 1) * 60) / 60
	if f == r.falta then
		return
	end
	r.falta = f
	r.sombra.Visible = f > 0
	if f > 0 and f < 1 then
		r.telon.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(f, 0), NumberSequenceKeypoint.new(f + 0.005, 1), NumberSequenceKeypoint.new(1, 1),
		})
	else
		r.telon.Transparency = NumberSequence.new(0)
	end
end
local function latir(r: Ranura, desde: number, t: number, espera: number)
	r.pulso.Scale = desde
	TweenService:Create(r.pulso, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, espera), { Scale = 1 }):Play()
end
local habilidades: { Ranura } = {} -- los ataques 2, 3 y 4
for i = 1, 3 do
	habilidades[i] = ranura(acciones, "Candado", "🔒")
end
local esquiva = ranura(acciones, "Esquivar", "👟")
-- Paso veloz: sale al aprenderlo (Config.PasoVeloz.Nivel).
local veloz = ranura(acciones, "PasoVeloz", "💫")
veloz.boton.Visible = false
-- Fijar la mirada: tu personaje ve siempre hacia donde ve la cámara, aunque camines de lado.
local fija = ranura(acciones, "Fijar", "🎯")
-- La mira va en su propia pantalla, sin márgenes: el centro de lo que ve la cámara no es el centro de lo que deja libre Roblox.
local mira = marco(Piezas.pantalla("Mira", 1, Enum.ScreenInsets.None), UDim2.fromOffset(9, 9), UDim2.fromScale(0.5, 0.5), BLANCO, 0.15)
mira.AnchorPoint = Vector2.new(0.5, 0.5)
redondo(mira, 5)
borde(mira, FONDO, 1.5)
mira.Visible = false
local fijada = false
function Interfaz.fijado(si: boolean)
	fijada = si
	fija.boton.BackgroundColor3 = if si then ORO else PANEL
	fija.borde.Color = if si then BLANCO else GRIS
	fija.borde.Thickness = if si then 3.5 else 2
end
Interfaz.fijado(false)
-- Qué llevas y cuánto ha aprendido.
local placa = marco(acciones, UDim2.fromOffset(284, 36), UDim2.new(), FONDO, 0.2)
redondo(placa, 16)
local placaBorde = borde(placa, GRIS, 2)
local placaTxt = texto(placa, "", UDim2.new(1, -84, 0, 22), UDim2.fromOffset(42, 3))
local placaDibujo = Piezas.dibujo(placa, "Espada", "", UDim2.fromOffset(40, 40), UDim2.fromOffset(2, -3))
local placaGema = Piezas.dibujo(placa, "Comun", "", UDim2.fromOffset(28, 28), UDim2.new(1, -36, 0, 1))
local placaMas = texto(placaGema, "", UDim2.fromOffset(20, 14), UDim2.fromOffset(12, 15)) -- los pasos que lleva después de su tope
local placaNivel = Piezas.barra(placa, UDim2.new(1, -36, 0, 5), UDim2.fromOffset(18, 27), ORO, 0)
local placaEscala = Instance.new("UIScale")
placaEscala.Parent = placa

local botonMenu = boton(lienzo, "", UDim2.fromOffset(120, 44), UDim2.fromOffset(12, 120), Color3.fromRGB(150, 100, 50))
local menuDibujo = Piezas.dibujo(botonMenu, "Menu", "🎒", UDim2.fromScale(0.36, 0.9), UDim2.fromScale(0.03, 0.05))
local menuTxt = texto(botonMenu, "Menú", UDim2.fromScale(0.54, 0.7), UDim2.fromScale(0.41, 0.15))
local puntito = marco(botonMenu, UDim2.fromOffset(20, 20), UDim2.new(1, -11, 0, -9), Color3.fromRGB(235, 60, 60)) -- hay puntos por repartir
redondo(puntito, 10)
borde(puntito, BLANCO, 2)
local menuMando = dibujoMando(botonMenu, 34, UDim2.new(1, 6, 0.5, -17))
Interfaz.botones = {
	habilidades = { habilidades[1].boton, habilidades[2].boton, habilidades[3].boton } :: { GuiButton },
	esquivar = esquiva.boton :: GuiButton, fijar = fija.boton :: GuiButton, menu = botonMenu :: GuiButton, paso = veloz.boton :: GuiButton,
}
-- Late el botón que se usó: 2, 3 o 4 son los ataques; 0 es esquivar y -1 el paso veloz.
function Interfaz.apretar(i: number)
	latir(if i == 0 then esquiva elseif i == -1 then veloz else habilidades[i - 1], 0.8, 0.18, 0)
end

local TECLAS: { [string]: { string } } = { pc = { "Q", "E", "R" }, mando = { "X", "Y", "L2" }, tactil = { "", "", "" } }
local MANDO = { Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL2 }
-- Las misiones dicen [poder], [golpe] o [menu]: aquí se cambia por lo que toca en cada aparato.
local PISTAS: { [string]: { [string]: string } } = {
	pc = { poder = "(tecla 2 o F)", golpe = "haz clic para golpear", menu = "(tecla M)" },
	tactil = { poder = "(tócalo en la barra de abajo)", golpe = "toca la pantalla para golpear", menu = "(botón Menú)" },
	mando = { poder = "(L1/R1)", golpe = "aprieta R2 para golpear", menu = "(cruceta abajo)" },
}
local function aparato(): string
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then "tactil" elseif p == Enum.PreferredInput.Gamepad then "mando" else "pc"
end

-- Botones propios de los objetos. Con menos de 1024 px de ancho la barra de Roblox sólo enseña 3 casillas: en el celular, las pociones
-- quedarían guardadas en plena pelea. Para no estorbar van en un solo botón chico: al tocarlo salen, y se guardan solas. La de vida se
-- asoma cuando te queda poca.
local bolsa = ranura(acciones, "PocionVida", "🧪")
bolsa.boton.Name = "Bolsa"
bolsa.boton.BackgroundTransparency = 0.5
bolsa.borde.Color, bolsa.borde.Thickness = GRIS, 1.5
bolsa.icono.Size, bolsa.icono.Position = UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.14, 0.14)
local fichas: { [string]: Ranura } = {}
Interfaz.objetos = {} :: { [string]: TextButton }
for _, id in Config.OrdenObjetos do
	local r = ranura(acciones, id, Config.Objetos[id].icono)
	r.boton.Name = id
	r.boton.Visible = false
	r.borde.Color = Config.Objetos[id].color
	fichas[id], Interfaz.objetos[id] = r, r.boton
end
local BOLSA_DURA, POCA_VIDA = 4, 0.5
local usaBolsa, bolsaHasta = false, 0 -- ¿hace falta en esta pantalla?; hasta cuándo está abierta
local bolsaX, bolsaY, bolsaPaso = 0, 0, 0 -- dónde está, desde la esquina de abajo a la derecha, y de cuánto en cuánto van los objetos (píxeles)
local parteDeVida = 1
bolsa.boton.Activated:Connect(function()
	bolsaHasta = if os.clock() < bolsaHasta then 0 else os.clock() + BOLSA_DURA
end)
local objetoListo = 0 -- hasta cuándo hay que esperar para usar otro
function Interfaz.gastoObjeto()
	objetoListo = os.clock() + Config.EsperaObjeto
	bolsaHasta = math.min(bolsaHasta, os.clock() + 0.5)
end

-- ===== Lo que ya trae Roblox =====
-- La barra de objetos (abajo al centro), la lista de jugadores (arriba a la derecha) y el chat se dibujan SIEMPRE encima de lo nuestro.
-- Por eso todo lo nuestro va en los huecos: ataques abajo a la derecha; vida y menú arriba a la izquierda; misión y anuncios arriba en medio.
local function esCelular(): boolean
	local cam = workspace.CurrentCamera
	return aparato() == "tactil" and cam ~= nil and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) <= 500
end
local function acomodarChat(alto: number) -- alto: lo que queda libre abajo del menú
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
-- Esconde toda la pantalla de juego (barras, misión, botones) mientras haya algún motivo: una escena o el menú abierto.
-- Los anuncios esperan formados y pasan cuando vuelve.
local ocultos: { [string]: boolean } = {}
function Interfaz.ocultar(motivo: string, si: boolean)
	ocultos[motivo] = if si then true else nil
	gui.Enabled = next(ocultos) == nil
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
local centro = 480 -- ancho que queda libre en medio, arriba
-- La barra de arriba de Roblox está vacía en medio: esta pantalla (sin nada adentro) sólo sirve para medir ese hueco.
local hueco = Piezas.pantalla("HuecoDeArriba", 0, Enum.ScreenInsets.TopbarSafeInsets)
for _, g in { jefe, cartel } :: { GuiObject } do
	g.AnchorPoint = Vector2.new(0.5, 0)
end
local function pintarMando(i: ImageLabel, tecla: Enum.KeyCode): boolean -- ¿hay dibujo que enseñar?
	i.Image = if aparato() == "mando" then UserInputService:GetImageForKeyCode(tecla) else ""
	return i.Image ~= ""
end
-- El botón de saltar de Roblox: su centro (desde la esquina de abajo a la derecha de nuestra pantalla) y su tamaño, en píxeles.
local function saltar(): (number, number, number)
	local suyos = (yo:WaitForChild("PlayerGui") :: Instance):FindFirstChild("TouchGui")
	local b = if suyos then suyos:FindFirstChild("JumpButton", true) else nil
	if b and b:IsA("GuiObject") and b.AbsoluteSize.X >= 40 then
		local d = gui.AbsolutePosition + gui.AbsoluteSize - b.AbsolutePosition - b.AbsoluteSize / 2
		if d.X > 20 and d.Y > 20 and d.X < 320 and d.Y < 320 then
			return d.X, d.Y, b.AbsoluteSize.X
		end
	end
	if esCelular() then -- todavía no aparece: donde siempre lo pone
		return 60, 55, 70
	end
	return 110, 150, 120
end
local letras = { "", "", "" } -- la tecla de cada habilidad (vacío si hay dibujo del mando o es táctil)
local saltoX, saltoY, revisarSalto = 0, 0, 0
local function acomodar()
	local modo = aparato()
	local tactil, celular, s = modo == "tactil", esCelular(), escala.Scale
	-- La lista de jugadores ocupa unos 324 px (en celular no sale): lo de en medio se angosta para no quedar debajo.
	centro = if esCelular() then 480 else math.clamp((gui.AbsoluteSize.X - 668) / escala.Scale, 300, 480)
	-- La misión y los anuncios van dentro de la barra de arriba de Roblox, en lo que dejan libre sus botones; así no le quitan nada a la vista.
	-- Todo esto se piensa en píxeles y al final se pasa a medidas del lienzo.
	local p, t = hueco.AbsolutePosition - gui.AbsolutePosition, hueco.AbsoluteSize
	local ancho, grueso = if celular then 300 else math.min(centro, 420) * s, if celular then 42 elseif tactil then 46 else math.min(46 * s, 50)
	local desdeX, hastaX = p.X + 8, p.X + t.X - 8
	local cabeArriba = t.Y >= 36 and p.Y < -20 and hastaX - desdeX >= math.min(ancho, 240)
	if cabeArriba then
		ancho = math.min(ancho, hastaX - desdeX)
	end
	local renglon = p.Y + t.Y / 2 + (if t.Y >= 50 then 5 else 0) -- a la altura de los botones de Roblox
	local medio = if cabeArriba then math.clamp(gui.AbsoluteSize.X / 2, desdeX + ancho / 2, hastaX - ancho / 2) else gui.AbsoluteSize.X / 2
	tiraY = if cabeArriba then (renglon - grueso / 2) / s else 10
	cartelTope.MaxTextSize = (if celular then 16 else 19) / s
	cartel.Size = UDim2.fromOffset(ancho / s, grueso / s)
	cartelX = medio / s
	cartel.Position = UDim2.fromOffset(cartelX, tiraY)
	puesto.guarda = tactil
	puesto.alto = (if celular then 36 elseif tactil then 42 else math.min(36 * s, 44)) / s
	puesto.letra = (if celular then 14 elseif tactil then 16 else 15 * math.max(s, 1)) / s
	puesto.medio = not tactil
	puesto.tope = (if cabeArriba then hastaX - desdeX elseif tactil then 320 else centro * s) / s
	puesto.x = (if not tactil then medio elseif cabeArriba then desdeX else 12 * s) / s
	puesto.y = if cabeArriba then (renglon - puesto.alto * s / 2) / s elseif tactil then 196 else 10 -- sin lugar arriba: debajo del menú
	doblarMision(0)
	jefe.Size, jefe.Position = UDim2.fromOffset(centro, 34), UDim2.new(0.5, 0, 0, if cabeArriba then 8 else tiraY + grueso / s + 8)
	-- El menú va junto a la vida si cabe sin tapar la misión; si no, debajo. En tablet, abajo está el chat: va junto, pero sin letras.
	local cabe = gui.AbsoluteSize.X / escala.Scale >= 1270
	local corto = not cabe and modo == "tactil" and not esCelular()
	local alto = if corto then 48 elseif esCelular() then 66 else 44 -- en celular todo se achica: más grande, para el dedo
	menuTxt.Visible = not corto
	menuDibujo.Size = UDim2.fromScale(if corto then 0.9 else 0.36, 0.9)
	menuDibujo.Position = UDim2.fromScale(if corto then 0.05 else 0.03, 0.05)
	botonMenu.Size = UDim2.fromOffset(if corto then 48 elseif esCelular() then 150 else 120, alto)
	botonMenu.Position = if cabe or corto then UDim2.fromOffset(286, 9) else UDim2.fromOffset(12, 120)
	acomodarChat(gui.AbsoluteSize.Y - 190 * escala.Scale)

	-- Los botones se miden en píxeles de verdad: el dedo mide lo mismo en cualquier pantalla.
	local lado = if celular then 60 elseif tactil then 78 else 64 * s
	local todas = { esquiva, habilidades[1], habilidades[2], habilidades[3] }
	local arriba = 0 -- hasta dónde llegan
	local function poner(g: GuiObject, x: number, y: number) -- desde la esquina de abajo a la derecha
		g.Position = UDim2.new(1, -x / s, 1, -y / s)
	end
	for _, r in { esquiva, veloz, fija, habilidades[1], habilidades[2], habilidades[3] } do
		r.boton.Size = UDim2.fromOffset(lado / s, lado / s)
		for _, c in r.esquinas do
			c.CornerRadius = if tactil then UDim.new(0.5, 0) else UDim.new(0, 14)
		end
	end
	if tactil then -- en arco: el pulgar llega a todos sin mover la mano
		local x, y, salto = saltar()
		saltoX, saltoY = x, y
		local paso = math.rad(35.4)
		local radio = math.max(salto / 2 + 8 + lado / 2, (lado + 6) / (2 * math.sin(paso / 2)))
		for i, r in todas do
			local a = math.rad(172) + (i - 1) * paso
			poner(r.boton, x - math.cos(a) * radio, y - math.sin(a) * radio)
		end
		arriba = y + radio + lado / 2
	else
		for i, r in todas do
			poner(r.boton, 16 * s + lado / 2 + (4 - i) * (lado + 9 * s), 78 + lado / 2) -- 78: lo que mide la barra de Roblox
		end
		arriba = 78 + lado
	end
	placaEscala.Scale = if celular then 1.12 else 1
	if tactil then -- pegada a la barra de Roblox, que es donde se escoge
		placa.AnchorPoint, placa.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -72 / s)
	else
		placa.AnchorPoint = Vector2.new(1, 1)
		poner(placa, 16 * s, arriba + 11 * s)
	end
	local cam = workspace.CurrentCamera
	usaBolsa = UserInputService.TouchEnabled and cam ~= nil and cam.ViewportSize.X < 1024 -- la misma regla con la que Roblox deja su barra en 3 casillas

	-- Fijar la mirada se toca una vez y ya: va en la orilla, lejos del pulgar y de en medio de la pantalla.
	local chico = if celular then 44 elseif tactil then 54 else lado * 0.8
	fija.boton.Size = UDim2.fromOffset(chico / s, chico / s)
	if tactil then
		-- La bolsa va encima de los ataques, en la orilla, y la mirada más arriba.
		local libre = arriba + 10 + (if usaBolsa then chico + 8 else 0)
		bolsaX, bolsaY, bolsaPaso = 12 + chico / 2, arriba + 10 + chico / 2, chico + 8
		for _, r in fichas do
			r.boton.Size = UDim2.fromOffset((chico + 2) / s, (chico + 2) / s)
			for _, c in r.esquinas do
				c.CornerRadius = UDim.new(0.5, 0)
			end
		end
		bolsa.boton.Size = UDim2.fromOffset((chico - 4) / s, (chico - 4) / s)
		for _, c in bolsa.esquinas do
			c.CornerRadius = UDim.new(0.5, 0)
		end
		poner(bolsa.boton, bolsaX, bolsaY)
		local x, y = 12 + chico / 2, if celular then gui.AbsoluteSize.Y - 8 - chico / 2 else libre + chico / 2
		if y - chico / 2 < libre - 4 then -- en una pantalla muy bajita no cabe encima: junto a ella
			x += chico + 8
		end
		poner(fija.boton, x, y)
		-- El paso veloz, junto a la esquiva: el mismo pulgar llega a los dos.
		local sx, sy, salto = saltar()
		local radio = math.max(salto / 2 + 8 + lado / 2, (lado + 6) / (2 * math.sin(math.rad(17.7))))
		poner(veloz.boton, sx + radio + lado / 2 + 7 + chico / 2, sy - 6)
	else
		poner(fija.boton, 16 * s + lado * 0.4 + 4 * (lado + 9 * s), 78 + lado * 0.4)
		poner(veloz.boton, 16 * s + lado * 0.4 + 4 * (lado + 9 * s) + chico + 9 * s, 78 + lado * 0.4)
	end
	veloz.boton.Size = fija.boton.Size
	for i, r in habilidades do
		letras[i] = if pintarMando(r.mando, MANDO[i]) then "" else TECLAS[modo][i]
	end
	local dibujo = pintarMando(esquiva.mando, Enum.KeyCode.ButtonB)
	esquiva.tecla.Text = if modo == "pc" then "Shift/G" elseif modo == "mando" and not dibujo then "B" else ""
	dibujo = pintarMando(fija.mando, Enum.KeyCode.DPadRight)
	fija.tecla.Text = if modo == "pc" then "Ctrl" elseif modo == "mando" and not dibujo then "▶" else ""
	dibujo = pintarMando(veloz.mando, Enum.KeyCode.DPadLeft)
	veloz.tecla.Text = if modo == "pc" then "Z" elseif modo == "mando" and not dibujo then "◀" else ""
	pintarMando(menuMando, Enum.KeyCode.DPadDown)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(acomodar)
escala:GetPropertyChangedSignal("Scale"):Connect(acomodar)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
hueco:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
hueco:GetPropertyChangedSignal("AbsolutePosition"):Connect(acomodar)
acomodar()

local function equipada(tipo: string): (string?, number)
	return Botin.leer(txt(if tipo == "poder" then "Poder" else "Arma"))
end
Interfaz.equipada = equipada
-- "arma", "poder" u "objeto": lo que se usa al tocar la pantalla. Con las manos vacías, el arma: sale sola.
function Interfaz.enMano(): string
	local tipo = Mano.de(yo.Character)
	return if tipo == "" then "arma" else tipo
end
function Interfaz.rework(familia: string, i: number): number
	return Config.reworkDe(yo:GetAttribute("Rework" .. familia), i)
end

local cargada: string? = nil -- la reliquia que enseñan los botones
local aprendio, llevaba = 0, 0 -- cuándo ganó experiencia por última vez y cuánta tenía
function Interfaz.refrescarRanuras(recargas: { [string]: { fin: number, total: number } })
	local ahora, e = os.clock(), num("Energia")
	mira.Visible = fijada and acciones.Visible and gui.Enabled
	if ahora > revisarSalto and aparato() == "tactil" then -- el botón de saltar aparece después que lo nuestro, y se mueve al girar el aparato
		revisarSalto = ahora + 0.5
		local x, y = saltar()
		if x ~= saltoX or y ~= saltoY then
			acomodar()
		end
	end
	-- Los objetos salen de la bolsa hacia la izquierda, uno junto al otro.
	local abierta, llevas, van = usaBolsa and ahora < bolsaHasta, 0, 0
	local pocaVida = parteDeVida > 0 and parteDeVida < POCA_VIDA
	for _, id in Config.OrdenObjetos do
		local r, n = fichas[id], num("Obj_" .. id)
		llevas += n
		local urge = pocaVida and id == "PocionVida"
		local sale = usaBolsa and n > 0 and (abierta or urge)
		if sale then
			van += 1
			r.boton.Position = UDim2.new(1, -(bolsaX + van * bolsaPaso) / escala.Scale, 1, -bolsaY / escala.Scale)
			r.tecla.Text = "x" .. n
			r.borde.Color = if urge then BLANCO:Lerp(Config.Objetos[id].color, 0.5 + math.sin(ahora * 7) * 0.5) else Config.Objetos[id].color
			r.borde.Thickness = if urge then 3 else 2
			enfriar(r, (objetoListo - ahora) / Config.EsperaObjeto)
		end
		if sale ~= r.boton.Visible then
			r.boton.Visible = sale
			if sale then
				latir(r, 0.3, 0.2, 0)
			end
		end
	end
	bolsa.boton.Visible = usaBolsa and llevas > 0
	bolsa.borde.Color = if abierta then ORO else GRIS
	local function falta(clave: string): (number, number) -- segundos, y qué parte de la espera
		local rec = recargas[clave]
		local s = if rec then math.max(0, rec.fin - ahora) else 0
		return s, if rec and s > 0 then s / rec.total else 0
	end

	local tipo, familia, rareza = Mano.enUso(yo)
	local f = if familia then Habilidades.Familias[familia] else nil
	local objeto = Config.Objetos[txt("EnMano")] -- una poción en la mano: cuántas quedan (la barra de Roblox sólo enseña su dibujo)
	placa.Visible = (f ~= nil and rareza > 0) or objeto ~= nil
	placaGema.Visible, placaNivel.Visible = objeto == nil, objeto == nil
	if objeto then
		Piezas.cambiar(placaDibujo, txt("EnMano"), objeto.icono)
		placaTxt.Text = `{objeto.nombre}  x{num("Obj_" .. txt("EnMano"))}`
		placaBorde.Color = objeto.color
	end
	if familia ~= cargada then -- sacó otra cosa: se carga su juego de habilidades
		cargada = familia
		for i, r in habilidades do
			latir(r, 0.35, 0.24, (i - 1) * 0.045)
		end
		llevaba = if familia then num("RelExp" .. familia) else 0
	end
	if f and familia and rareza > 0 and not objeto then
		local nivel, lleva, pide = num("Rel" .. familia), num("RelExp" .. familia), num("RelPide" .. familia)
		local cambio = "" -- con qué se saca lo otro (en celular y tablet, tocando la barra)
		if aparato() ~= "tactil" and txt("Poder") ~= "" then
			cambio = `   {if aparato() == "mando" then "L1/R1" else "F"} ⇄ {if tipo == "poder" then "arma" else "poder"}`
		end
		Piezas.cambiar(placaDibujo, familia, f.icono)
		local suya = Botin.de(familia, rareza)
		Piezas.cambiar(placaGema, Iconos.rareza(suya.gema), suya.icono)
		placaMas.Text = if suya.final then "★" elseif suya.mas > 0 then `+{suya.mas}` else ""
		placaTxt.Text = `{f.corto}  Nv {nivel}{cambio}`
		placaNivel.Size = UDim2.fromScale(if pide > 0 then math.clamp(lleva / pide, 0, 1) else 1, 1)
		if llevaba ~= lleva then
			llevaba, aprendio = lleva, ahora -- acaba de aprender algo: la barrita brilla
		end
		placaNivel.BackgroundColor3 = BLANCO:Lerp(f.color, math.clamp((ahora - aprendio) / 0.8, 0, 1))
		placaBorde.Color = f.color
	end
	for i, r in habilidades do
		local k = i + 1
		local rework = if familia then Interfaz.rework(familia, k) else 0
		local h = if f and familia then Botin.con(familia, f.habilidades[k], rareza, rework) else nil
		local cerrada = familia == nil or k > num("Abre" .. familia)
		local s, parte = 0, 0
		if familia and not cerrada then
			s, parte = falta(familia .. k)
		end
		enfriar(r, parte)
		r.tiempo.Text = if s > 0.6 then tostring(math.ceil(s)) else ""
		if h and not cerrada then
			Piezas.cambiar(r.icono, `{familia}{k}`, h.icono)
		else
			Piezas.cambiar(r.icono, "Candado", "🔒")
		end
		Piezas.tenue(r.icono, if h == nil or cerrada or e < h.energia then 0.55 else 0)
		r.tecla.Text = if cerrada and f and rareza > 0 then `Nv {Config.nivelQuePide(rareza, k, 0)}` else letras[i]
		r.mando.Visible = not cerrada
		r.boton.BackgroundColor3 = if f and not cerrada then f.color2:Lerp(FONDO, 0.62) else PANEL
		r.boton.BackgroundTransparency = if cerrada then 0.35 else 0.1
		r.borde.Color = if cerrada or not f then GRIS elseif rework > 0 then BLANCO:Lerp(f.color, 0.35) else f.color
		r.borde.Thickness = 2 + rework * 1.5
	end
	local _, parte = falta("Esquivar")
	enfriar(esquiva, parte)
	Piezas.tenue(esquiva.icono, if e < Config.Esquivar.Costo then 0.55 else 0)
	local s, queda = falta("PasoVeloz")
	enfriar(veloz, queda)
	veloz.tiempo.Text = if s > 0.6 then tostring(math.ceil(s)) else ""
	Piezas.tenue(veloz.icono, if e < Config.PasoVeloz.Costo then 0.55 else 0)
	veloz.boton.Visible = num("Nivel") >= Config.PasoVeloz.Nivel
end
function Interfaz.comoSeCorre(): string
	local modo = aparato()
	return if modo == "tactil" then "Toca este botón: apareces hacia donde ves" elseif modo == "mando" then "Cruceta izquierda: apareces hacia donde ves" else "Tecla Z: apareces donde apuntas"
end

-- ===== A quién y cómo se golpea =====
local marca = Instance.new("BillboardGui")
marca.Name = "Marca"
marca.Size = UDim2.fromOffset(24, 18)
marca.AlwaysOnTop = true
marca.ResetOnSpawn = false
marca.Enabled = false
marca.Parent = gui.Parent
local marcaTxt = texto(marca, "▼", UDim2.fromScale(1, 1), UDim2.new())
marcaTxt.TextStrokeTransparency = 0
function Interfaz.marcar(rival: BasePart?, color: Color3?)
	marca.Enabled = gui.Enabled and rival ~= nil
	if rival then
		marca.Adornee = rival
		marca.StudsOffsetWorldSpace = Vector3.new(0, rival.Size.Y / 2 + 2.8, 0) -- encima de su nombre y su vida
		marcaTxt.TextColor3 = color or BLANCO
	end
end

-- El letrero sale con el primer enemigo cerca y se va cuando ya lo entendiste.
local pista = texto(lienzo, "", UDim2.fromOffset(330, 30), UDim2.fromScale(0.5, 0.66))
pista.AnchorPoint = Vector2.new(0.5, 0.5)
pista.BackgroundColor3, pista.BackgroundTransparency = FONDO, 0.45
pista.Visible = false
redondo(pista, 14)
relleno(pista, 0.12)
borde(pista, ORO, 1.5)
local pistaEscala = Instance.new("UIScale")
pistaEscala.Parent = pista
function Interfaz.pistaDeGolpe(cual: string?) -- "golpe" o "combo"
	pista.Visible = cual ~= nil
	if cual then
		local modo = aparato()
		pistaEscala.Scale = (if esCelular() then 1.1 else 1) * (1 + math.sin(os.clock() * 5) * 0.03) -- respira
		pista.Text = if cual == "combo" then "Pega 4 veces seguidas: el último remata"
			elseif modo == "tactil" then "Toca la pantalla para golpear"
			elseif modo == "mando" then "Aprieta R2 para golpear"
			else "Haz clic para golpear"
	end
end

-- ===== Botín conseguido =====
local function premio(dibujo: string, icono: string, nombre: string, sub: string, color: Color3, grande: boolean)
	Interfaz.anunciar({
		titulo = if Iconos.lamina() then nombre else icono .. " " .. nombre, icono = dibujo, sub = sub, color = color, dura = if grande then 3.2 else 2.4,
		alSalir = function()
			Efectos.sonido(if grande then "victoria" else "recoger", nil, if grande then 0.8 else 1)
		end,
	})
end
-- `clave`: una reliquia ("Fuego|3"), una pieza de equipo ("espalda|JefeGuerra") o una runa en su nivel ("runa|JefePiedra|2").
function Interfaz.botin(clave: string, repetida: boolean, origen: string)
	local deRuna, nivel = string.match(clave, "^runa|(%a+)|(%d)$")
	local familia, rareza = Botin.leer(clave)
	if deRuna and nivel and Runas.Todas[deRuna] then
		local runa, n = Runas.Todas[deRuna], tonumber(nivel) :: number
		premio(Iconos.runa(deRuna), runa.icono, Runas.titulo(deRuna, n), Runas.texto(deRuna, n), runa.color, true)
	elseif familia then
		if origen == "Arma escondida" then
			return -- la escena de sacarla ya la presenta
		end
		local f, r = Habilidades.Familias[familia], Botin.de(familia, rareza)
		local ventajas = Botin.ventajas(familia, rareza)
		local extra = if repetida then `repetida: +{r.venta} monedas` elseif ventajas ~= "" then ventajas else origen
		premio(familia, f.icono, f.nombre, `{r.nombre} · {extra}`, r.color, rareza >= 4 and not repetida)
	else
		local puesto, jefe = string.match(clave, "^(%a+)|(%a+)$")
		local info = if puesto then Config.InfoPuestos[puesto] else nil
		if not info or not puesto or not jefe then
			return
		end
		premio(Iconos.equipo(info.nombre, jefe), info.icono, Config.Equipo[jefe][puesto], `Equipo de {origen} · {info.texto}`, Color3.fromRGB(255, 170, 60), true)
	end
end

-- Cómo te fue contra un jefe entre varios: el mejor es quien más daño hizo (sin ir sobrado de nivel).
export type Ronda = { lugar: number, de: number, parte: number, suerte: number, mejor: string, sobrado: boolean }
function Interfaz.ronda(r: Ronda)
	local primero = r.lugar == 1 and r.mejor ~= ""
	local sub = `{math.floor(r.parte * 100 + 0.5)}% del daño · suerte ×{math.floor(r.suerte * 100 + 0.5) / 100}`
	if r.sobrado then
		sub ..= ` · le sacas más de {Config.Jefe.NivelDeMas} niveles: no sube`
	elseif not primero and r.mejor ~= "" then
		sub ..= ` · el mejor: {r.mejor}`
	end
	Interfaz.anunciar({
		titulo = if primero then "🏆 ¡El mejor de la ronda!" else `🎖️ {r.lugar}.º de {r.de} en la ronda`,
		sub = sub, color = if primero then ORO else Piezas.CLARO, dura = 3,
	})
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
local jalonBoton = boton(jalon, "¡TOCA RÁPIDO!", UDim2.fromOffset(280, 84), UDim2.fromOffset(20, 106), Color3.fromRGB(190, 110, 40))
relleno(jalonBoton, 0.2)
local soltarBoton = boton(jalon, "Soltar", UDim2.fromOffset(94, 60), UDim2.fromOffset(314, 118), GRIS)
relleno(soltarBoton, 0.22)
Interfaz.jalonBoton, Interfaz.soltarBoton = jalonBoton, soltarBoton
local jalonMando, soltarMando = dibujoMando(jalonBoton, 44, UDim2.new(0, -22, 0.5, -22)), dibujoMando(soltarBoton, 36, UDim2.new(1, -18, 0.5, -18))
function Interfaz.jalando(si: boolean)
	local modo = aparato()
	jalonBoton.Text = if modo == "pc" then "¡CLIC RÁPIDO!" elseif modo == "mando" then "¡RÁPIDO!" else "¡TOCA RÁPIDO!"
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
	texto(faltan, "El arma no se mueve", UDim2.new(1, -32, 0, 34), UDim2.fromOffset(16, 12)).TextColor3 = ORO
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
flecha.Name = "Flecha"
flecha.Size = UDim2.fromOffset(70, 80)
flecha.StudsOffset = Vector3.new(0, 7, 0)
flecha.AlwaysOnTop = true
flecha.ResetOnSpawn = false
flecha.Enabled = false
flecha.Parent = gui.Parent
texto(flecha, "▼", UDim2.fromScale(1, 0.62), UDim2.new()).TextColor3 = ORO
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
	tituloNivel.Text = "Nivel " .. num("Nivel")
	monedas.Text = tostring(num("Monedas"))
	local m = string.gsub(txt("Mision"), "%[(%a+)%]", PISTAS[aparato()])
	if m ~= misionTxt.Text then
		local otra = string.gsub(m, "%d+/%d+", "") ~= string.gsub(misionTxt.Text, "%d+/%d+", "") -- sólo avanzar en la misma no la vuelve a sacar
		misionTxt.Text = m
		if otra then
			verMision(MISION_DURA)
		else
			doblarMision(0)
		end
	end
	local sube = num("ExpSubir")
	exp.Size = UDim2.fromScale(if sube > 0 then math.clamp(num("Exp") / sube, 0, 1) else 1, 1)
	expTxt.Text = if sube > 0 then `{num("Exp")} / {sube}` else "Nivel máximo"
	puntito.Visible = num("Puntos") > 0
end
function Interfaz.vida(v: number, max: number)
	parteDeVida = if max > 0 then v / max else 1
	vida.Size = UDim2.fromScale(if max > 0 then math.clamp(v / max, 0, 1) else 0, 1)
	vidaTxt.Text = `{math.ceil(v)} / {math.ceil(max)}`
end
local function pintarEnergia()
	local max = num("EnergiaMax")
	if max > 0 then
		energia.Size = UDim2.fromScale(math.clamp(num("Energia") / max, 0, 1), 1)
		energiaTxt.Text = `{num("Energia")} / {max}`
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
