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
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Rumbo = require(Compartido:WaitForChild("Rumbo"))
local Runas = require(Compartido:WaitForChild("Runas"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Mano = require(script.Parent:WaitForChild("Mano"))

local Piezas = require(script.Parent:WaitForChild("Piezas"))
local num, txt = Piezas.num, Piezas.txt
local marco, texto, arcade, boton = Piezas.marco, Piezas.texto, Piezas.arcade, Piezas.boton
local BLANCO, FONDO, PANEL, ORO, GRIS = Piezas.BLANCO, Piezas.FONDO, Piezas.PANEL, Piezas.ORO, Piezas.GRIS

local yo = Players.LocalPlayer
local LETRA = 12.4 -- la letra de pixeles: en el celular mide 8 puntos justos, uno por cada cuadrito suyo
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
Piezas.dibujo(estado, "Nivel", "⭐", UDim2.fromOffset(28, 28), UDim2.fromOffset(-1, -3))
local tituloNivel = arcade(estado, "Nivel 1", LETRA, UDim2.fromOffset(120, 24), UDim2.fromOffset(31, 0), "izq")
Piezas.dibujo(estado, "Monedas", "🪙", UDim2.fromOffset(28, 28), UDim2.fromOffset(152, -3))
local monedas = arcade(estado, "0", LETRA, UDim2.fromOffset(90, 24), UDim2.fromOffset(184, 0), "izq")
monedas.TextColor3 = ORO
local function medidor(y: number, alto: number, color: Color3, icono: string, emoji: string): (Piezas.Barra, TextLabel)
	local b = Piezas.barra(estado, UDim2.new(1, 0, 0, alto), UDim2.fromOffset(0, y), color)
	Piezas.dibujo(b.marco, icono, emoji, UDim2.fromOffset(alto + 7, alto + 7), UDim2.fromOffset(-2, -3))
	return b, arcade(b.marco, "", LETRA, UDim2.new(1, -alto - 14, 1, 0), UDim2.fromOffset(alto + 10, 0), "izq")
end
local vida, vidaTxt = medidor(27, 27, Color3.fromRGB(218, 40, 58), "Vida", "❤️")
local energia, energiaTxt = medidor(57, 24, Color3.fromRGB(38, 122, 232), "Energia", "⚡")
local exp = Piezas.barra(estado, UDim2.new(1, 0, 0, 12), UDim2.fromOffset(0, 84), Color3.fromRGB(240, 178, 48)) -- sin números: vienen en el menú

-- ===== Misión y anuncios =====
-- Comparten UN solo lugar, dentro de la barra de arriba de Roblox si cabe, y los anuncios pasan de uno en uno: nada se atraviesa mientras peleas.
-- En celular y tablet la misión se lee unos segundos y se guarda en su pergamino (al tocarlo vuelve a salir). A quien apenas empieza no se le guarda.
local mision = boton(lienzo, UDim2.fromOffset(40, 40), UDim2.new())
mision.Name = "Mision"
Piezas.panel(mision, FONDO, 0.3, Color3.fromRGB(102, 106, 130))
mision.ClipsDescendants = true -- al guardarse, el texto se esconde detrás de la orilla
local misionDibujo = Piezas.dibujo(mision, "Mision", "🎯", UDim2.fromOffset(28, 28), UDim2.new())
local misionTxt = texto(mision, "", UDim2.new(), UDim2.new(), true)
local misionTope = Piezas.tope(misionTxt, 20)
local cartel = marco(lienzo, UDim2.fromOffset(430, 52), UDim2.new(0.5, 0, 0, 10))
cartel.ZIndex = 10 -- encima del menú, que va en 5
cartel.Visible = false
local cartelPanel = Piezas.panel(cartel, FONDO, 0.08, ORO)
local cartelTxt = texto(cartel, "", UDim2.new(), UDim2.new())
local cartelTope = Piezas.tope(cartelTxt, 26)
local cartelLetra = 26 -- el renglón más alto que puede llevar, en medidas del lienzo
local cartelSub = texto(cartel, "", UDim2.new(1, -20, 0.38, -2), UDim2.new(0, 10, 0.6, -2))
local cartelDibujo = Piezas.dibujo(cartel, "Nivel", "", UDim2.new(0, 44, 0.84, 0), UDim2.new(0, 8, 0.08, 0))
local tira = { -- dónde quedan los anuncios y la barra del jefe (ver `acomodar`)
	x = 0, y = 10, conJefe = 10, cabeJefe = false, hayJefe = false, arriba = UDim2.new(), abajo = UDim2.new(),
}
local puesto = { x = 0, y = 10, alto = 40, letra = 20, tope = 440, medio = true, guarda = false } -- dónde queda la misión, en medidas del lienzo
local MISION_DURA, MISION_NOVATO = 7, 3 -- segundos a la vista; hasta qué nivel se queda siempre
local misionHasta, misionAbierta = 0, true
local function doblarMision(tarda: number)
	local dos = puesto.guarda and (utf8.len(misionTxt.Text) or 0) > 26 -- en celular, dos renglones cortos
	local ancho = math.min(puesto.tope - puesto.alto - 12, Letra.ancho(misionTxt, puesto.letra, dos) * 1.03 + 2)
	misionAbierta = not puesto.guarda or os.clock() < misionHasta or num("Nivel") < MISION_NOVATO
	local lado = puesto.alto * 0.72
	misionDibujo.Size, misionDibujo.Position = UDim2.fromOffset(lado, lado), UDim2.fromOffset((puesto.alto - lado) / 2, (puesto.alto - lado) / 2)
	misionTxt.Size, misionTxt.Position = UDim2.fromOffset(ancho, puesto.alto - 6), UDim2.fromOffset(puesto.alto, 3)
	misionTope.MaxTextSize = puesto.letra
	mision.AnchorPoint = Vector2.new(if puesto.medio then 0.5 else 0, 0)
	mision.Position = UDim2.fromOffset(puesto.x, puesto.y)
	local tam = UDim2.fromOffset(if misionAbierta then puesto.alto + ancho + 12 else puesto.alto, puesto.alto)
	if tarda > 0 and not GuiService.ReducedMotionEnabled then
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
Interfaz.alTocarMision = nil :: (() -> ())? -- abre la hoja de MISIONES
mision.Activated:Connect(function()
	local abre = Interfaz.alTocarMision
	if misionAbierta and abre then
		abre()
	elseif puesto.guarda then -- guardada: primero se asoma
		verMision(MISION_DURA)
	end
end)

-- Contra un jefe ese lugar es de su barra (más abajo le taparía la cara): la misión espera y los anuncios pasan justo debajo.
local function repartir(baja: number) -- baja: desde qué tan arriba entra el anuncio
	local suyo = tira.hayJefe and tira.cabeJefe
	local y = if suyo then tira.conJefe else tira.y
	mision.Visible = not cartel.Visible and not suyo
	cartel.Position = UDim2.fromOffset(tira.x, if GuiService.ReducedMotionEnabled then y else y - baja)
	TweenService:Create(cartel, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(tira.x, y) }):Play()
end

export type Anuncio = {
	titulo: string, sub: string?, color: Color3, dura: number,
	icono: string?, -- si no se dice, el del emoji con que empiece el título
	grupo: string?, -- uno nuevo del mismo grupo cambia al anterior en vez de formarse detrás
	urge: boolean?, -- pasa al frente de la fila
	fugaz: boolean?, -- un «no se puede»: el siguiente le quita el lugar
	claro: boolean?, -- lo de abajo es para leerse con calma: en blanco, no del color del aviso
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
	local x = if icono then 60 else 12
	cartelTope.MaxTextSize = cartelLetra
	local solo = sub == ""
	-- los títulos van en letra de pixeles; las frases, en la de leer
	local frase = (utf8.len(titulo) or 0) > 30
	Piezas.renglon(cartelTxt, titulo, UDim2.new(1, -x - 12, if solo then 0.72 else 0.46, 0), UDim2.new(0, x, if solo then 0.14 elseif frase then 0.08 else 0.1, 0),
		cartel.Size.X.Offset - x - 12, if frase then 0 else cartelLetra / 1.75, escala.Scale)
	cartelSub.Text, cartelSub.Size, cartelSub.Position = sub, UDim2.new(1, -x - 12, 0.42, 0), UDim2.new(0, x, 0.49, 0)
	cartelPanel.filo(a.color)
	cartelSub.TextColor3 = a.color:Lerp(BLANCO, if a.claro then 0.85 else 0.25)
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
		Firme.hacer(pintarAnuncio, a) -- si uno no se puede pintar, los que siguen sí
		cartel.Visible = true
		repartir(16)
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
	cartel.Visible = false
	repartir(0)
	pasando = false
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	task.spawn(pasar)
end)
-- Dos avisos de lo mismo se vuelven uno: si dicen cosas distintas («+120 monedas» y el sonido que le tocó), se leen las dos.
local function pelado(t: string): string -- sin su emoji
	local suyo, resto = Iconos.leer(t)
	return if suyo then resto else t
end
local function juntar(a: Anuncio, antes: Anuncio)
	if a.sub and antes.sub and a.sub ~= antes.sub and pelado(a.titulo) == pelado(antes.titulo) then
		a.sub, a.icono = `{a.sub} · {antes.sub}`, a.icono or antes.icono
	else
		a.sub = a.sub or antes.sub
	end
	a.claro = a.claro or antes.claro
	a.urge = a.urge or antes.urge -- lo urgente no pierde su lugar porque le llegue su «+60 monedas»
end
function Interfaz.anunciar(a: Anuncio)
	a.titulo, a.sub = Idioma.di(a.titulo), if a.sub then Idioma.di(a.sub) else nil
	local ahora = visto
	if ahora and ((a.grupo and ahora.grupo == a.grupo) or (a.fugaz and ahora.fugaz)) then
		if ahora.grupo == a.grupo then
			juntar(a, ahora)
		end
		pintarAnuncio(a)
		return
	end
	for i, x in fila do
		if x.titulo == a.titulo or (a.grupo and x.grupo == a.grupo) then
			juntar(a, x)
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
-- «¡Nivel 17! 7 puntos por repartir», «Venciste a Beto · +120 monedas», «Refugio (zona segura)»: lo primero es el título y lo demás va abajo.
-- (Llega ya en el idioma de quien juega: partido antes, los pedazos no se podrían traducir.)
local function partir(t: string): (string, string?)
	local parte: number, sigue: number = #t, #t
	for _, q in { { " · ", 0 }, { "! ", 1 }, { ": ", 0 }, { " (", 0 } } :: { { any } } do
		local a, b = string.find(t, q[1], 1, true)
		if a and b and a < parte then
			parte, sigue = a - 1 + q[2], b + 1
		end
	end
	if sigue >= #t then
		return t, nil
	end
	local detalle = string.gsub(string.sub(t, sigue), "^([^(]*)%)$", "%1") -- lo que iba entre paréntesis
	return Idioma.ya(string.sub(t, 1, parte)), Idioma.ya(string.upper(string.sub(detalle, 1, 1)) .. string.sub(detalle, 2))
end
-- Un texto del servidor. Los «no se puede» pasan primero, duran poco y tarde ya no se entienden.
Interfaz.desvio = nil :: ((t: string, tipo: string) -> boolean)? -- con el menú abierto, él enseña los avisos cortos
function Interfaz.avisar(t: string, tipo: string, grupo: string?)
	t = Idioma.di(t) -- entero, antes de partirlo
	local otro = Interfaz.desvio
	if otro and otro(t, tipo) then
		return
	end
	local mal = tipo == "mal"
	local largo = (utf8.len(t) or 0) > 46
	local titulo, sub = partir(t)
	Interfaz.anunciar({
		titulo = titulo, sub = sub, color = COLORES[tipo] or COLORES.bien, dura = if mal then 1.6 elseif largo then 3 else 2.1,
		grupo = grupo, urge = mal, fugaz = mal, caduca = if mal then os.clock() + 2 else nil,
	})
end
-- Al entrar a un lugar: con la cara de su jefe, o el mapa si no hay peligro. Lo de la zona roja no espera a nadie: es lo que hay que saber.
function Interfaz.zona(z: Config.Zona, peligro: boolean)
	local icono = if peligro then "Pelea" elseif z == Config.Pueblo then "Refugio" else "Secretos"
	local titulo, sub = partir(Idioma.di(z.nombre))
	if Iconos.lamina() then
		titulo = string.match(titulo, "^%S+%s+(.+)$") or titulo -- sin su emoji
	end
	for _, tipo in Config.OrdenJefes do
		local j = Config.Enemigos[tipo].jefe
		if j and j.zona == z then
			icono = tipo
		end
	end
	Interfaz.anunciar({
		titulo = titulo, sub = sub, icono = icono, color = if peligro then COLORES.mal else ORO, dura = if sub then 2.4 else 1.7,
		grupo = "zona", caduca = os.clock() + 5, urge = z == Config.ZonaRoja, claro = true,
	})
end

-- Sin energía no hay letrero: parpadea su barra.
local sinFuerza = marco(energia.marco, UDim2.fromScale(1, 1), UDim2.new(), COLORES.mal, 0.3)
sinFuerza.Visible = false
local apagado = 0
function Interfaz.sinEnergia()
	apagado = os.clock() + 0.6
	task.spawn(function()
		while os.clock() < apagado do
			sinFuerza.Visible = not sinFuerza.Visible
			task.wait(0.1)
		end
		sinFuerza.Visible = false
	end)
end

-- ===== Jefe =====
local jefeBarra = Piezas.barra(lienzo, UDim2.fromOffset(480, 33), UDim2.new(0.5, 0, 0, 68), ORO, 10)
local jefe = jefeBarra.marco
local jefeFilo = Piezas.orilla(jefe, -1, 0, ORO, 0, 1)
local jefeTxt = texto(jefe, "", UDim2.new(), UDim2.new())
local jefeDibujo = Piezas.dibujo(jefe, "JefePiedra", "", UDim2.fromOffset(54, 54), UDim2.new(0, -10, 0.5, -28)) -- se sale un poco de la barra
jefe.Visible = false
-- Cuántos segundos faltan para que regrese un jefe vencido. nil: está en su lugar.
function Interfaz.vuelve(tipo: string): number?
	local enemigos = workspace:FindFirstChild("Enemigos")
	local hora = if enemigos then enemigos:GetAttribute("Vuelve_" .. tipo) else nil
	local falta = if type(hora) == "number" then hora - workspace:GetServerTimeNow() else 0
	return if falta > 0 then falta else nil
end
function Interfaz.reloj(segundos: number): string
	local s = math.ceil(segundos)
	return string.format("%d:%02d", s // 60, s % 60)
end
-- `abierto`: tiene la guardia abierta; la barra lo dice y se pone dorada mientras dure. `cerrado`: se cubre y no le entra nada.
-- `vuelve`: está vencido y le faltan esos segundos; la barra se va llenando y no ocupa el lugar de la misión.
function Interfaz.jefe(tipo: string?, v: number, max: number, abierto: boolean?, cerrado: boolean?, vuelve: number?)
	local info = if tipo then Config.Enemigos[tipo] else nil
	local pelea = info ~= nil and not vuelve
	jefe.Visible = info ~= nil
	jefe.Position = if pelea then tira.arriba else tira.abajo
	if tira.hayJefe ~= pelea then
		tira.hayJefe = pelea
		repartir(0)
	end
	if info and vuelve then
		for _, f in jefeFilo do
			f.BackgroundColor3 = Piezas.GRIS
		end
		jefeBarra.color(Piezas.PANEL)
		jefeBarra.pon(1 - vuelve / info.reaparece)
		Piezas.cambiar(jefeDibujo, tipo :: string, "")
		Piezas.tenue(jefeDibujo, 0.45)
		Piezas.renglon(jefeTxt, `Vuelve en {Interfaz.reloj(vuelve)}`, UDim2.new(1, -62, 1, -10), UDim2.fromOffset(50, 5), jefe.Size.X.Offset - 62, 16 / escala.Scale, escala.Scale)
		return
	end
	Piezas.tenue(jefeDibujo, 0)
	if info and info.jefe then
		local color = Habilidades.colorDe(info) or ORO
		local filo = if cerrado then COLORES.mal elseif abierto then ORO else color
		for _, f in jefeFilo do
			f.BackgroundColor3 = filo
		end
		jefeBarra.color(if cerrado then Piezas.PANEL elseif abierto then Color3.fromRGB(226, 150, 30) else color:Lerp(Color3.new(0, 0, 0), 0.35))
		jefeBarra.pon(v / math.max(max, 1))
		Piezas.cambiar(jefeDibujo, tipo :: string, info.jefe.icono)
		Piezas.renglon(jefeTxt, if cerrado then info.jefe.cubre or "Se cubre: ¡no le pegues!" elseif abierto then "¡Guardia abierta! Pégale ahora" else `{info.nombre}  {math.ceil(v * Config.crece(tipo :: string, Interfaz.num("Nivel"), "vida"))}`, -- cuánto le falta lo dice la barra
			UDim2.new(1, -62, 1, -10), UDim2.fromOffset(50, 5), jefe.Size.X.Offset - 62, 16 / escala.Scale, escala.Scale)
	end
end

-- ===== Habilidades =====
-- Un solo grupo de botones: el de lo que llevas en la mano, arma o poder. El golpe básico no tiene botón (tocar la pantalla, clic o R2).
-- En celular y tablet rodean el botón de saltar de Roblox; en PC y con mando van en fila, abajo a la derecha.
type Ranura = {
	boton: TextButton, medalla: Piezas.Medallon, telon: UIGradient, icono: GuiObject, tecla: TextLabel, placa: Frame, mando: ImageLabel, tiempo: TextLabel,
	pulso: UIScale, falta: number,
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
	local b = boton(padre, UDim2.fromOffset(64, 64), UDim2.new())
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	local icono: GuiObject = b
	local medalla = Piezas.medallon(b, function(g: GuiObject)
		icono = Piezas.dibujo(g, nombre, emoji, UDim2.fromScale(0.76, 0.76), UDim2.fromScale(0.12, 0.12))
	end)
	medalla.plato(PANEL, 0.12)
	medalla.aro(ORO, 0)
	medalla.telon.Visible = false
	local telon = Instance.new("UIGradient") -- deja ver sólo la parte de arriba de la sombra, según lo que falte
	telon.Rotation = 90
	telon.Parent = medalla.telon
	local tiempo = arcade(b, "", LETRA * 1.75, UDim2.fromScale(1, 1), UDim2.new())
	local placa = marco(b, UDim2.fromOffset(24, 24), UDim2.new(0.5, 0, 1, -3)) -- la tecla, o el nivel que pide: una plaquita sobre el aro
	placa.AnchorPoint = Vector2.new(0.5, 0.5)
	placa.Visible = false
	Piezas.panel(placa, FONDO, 0, Color3.fromRGB(102, 106, 130))
	local t = arcade(b, "", LETRA * 0.84, UDim2.new(1, 80, 0, 24), UDim2.new(0, -40, 1, -15))
	local pulso = Instance.new("UIScale")
	pulso.Parent = b
	return {
		boton = b, medalla = medalla, telon = telon, icono = icono, tecla = t, placa = placa, mando = dibujoMando(b, 25, UDim2.new(0.5, -12, 1, -18)),
		tiempo = tiempo, pulso = pulso, falta = 0,
	}
end
local function rotular(r: Ranura, t: string)
	t = Idioma.di(t)
	if r.tecla.Text ~= t then
		r.tecla.Text = t
		r.placa.Visible = t ~= ""
		r.placa.Size = UDim2.fromOffset((utf8.len(t) or 0) * LETRA * 0.84 + 16, 24)
	end
end
-- Lo que falta para volver a usarlo, de 1 a 0: la sombra sube como un telón.
local function enfriar(r: Ranura, falta: number)
	local f = math.ceil(math.clamp(falta, 0, 1) * 60) / 60
	if f == r.falta then
		return
	end
	r.falta = f
	r.medalla.telon.Visible = f > 0
	if f > 0 and f < 1 then
		r.telon.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(f, 0), NumberSequenceKeypoint.new(f + 0.005, 1), NumberSequenceKeypoint.new(1, 1),
		})
	else
		r.telon.Transparency = NumberSequence.new(0)
	end
end
local function latir(r: Ranura, desde: number, t: number, espera: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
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
local mira = marco(Piezas.pantalla("Mira", 1, Enum.ScreenInsets.None), UDim2.fromOffset(10, 10), UDim2.fromScale(0.5, 0.5), Piezas.TINTA, 0.15)
mira.AnchorPoint = Vector2.new(0.5, 0.5)
marco(mira, UDim2.fromOffset(6, 6), UDim2.fromOffset(2, 2), BLANCO)
mira.Visible = false
veloz.medalla.chico()
fija.medalla.chico()
local fijada = false
function Interfaz.fijado(si: boolean)
	fijada = si
	fija.medalla.plato(if si then ORO else PANEL, 0.12)
	fija.medalla.aro(if si then BLANCO else GRIS, 0)
end
Interfaz.fijado(false)
-- Qué llevas y cuánto ha aprendido.
Interfaz.senalan = false -- la mano que enseña a sacar el poder (Senal) señala la barra desde donde va esta placa
local placa = marco(acciones, UDim2.fromOffset(284, 39), UDim2.new())
local placaPanel = Piezas.panel(placa, FONDO, 0.15, GRIS)
local placaTxt = arcade(placa, "", LETRA, UDim2.new(1, -84, 0, 22), UDim2.fromOffset(44, 6))
local placaCambio = texto(placa, "", UDim2.fromOffset(100, 22), UDim2.new(1, -140, 0, 6)) -- con qué tecla se saca lo otro
placaCambio.TextColor3 = Piezas.CLARO
local placaDibujo = Piezas.dibujo(placa, "Espada", "", UDim2.fromOffset(44, 44), UDim2.fromOffset(-1, -5))
local placaGema = Piezas.dibujo(placa, "Comun", "", UDim2.fromOffset(28, 28), UDim2.new(1, -38, 0, 4))
local placaMas = arcade(placaGema, "", LETRA * 0.7, UDim2.fromOffset(20, 12), UDim2.fromOffset(12, 18)) -- los pasos que lleva después de su tope
local placaFondo = marco(placa, UDim2.new(1, -92, 0, 6), UDim2.new(0, 46, 1, -12), Piezas.HUECO)
local placaNivel = marco(placaFondo, UDim2.fromScale(0, 1), UDim2.new(), ORO)
local placaEscala = Instance.new("UIScale")
placaEscala.Parent = placa

local botonMenu = boton(lienzo, UDim2.fromOffset(120, 44), UDim2.fromOffset(12, 120))
botonMenu.Name = "Menu"
Piezas.panel(botonMenu, Piezas.MADERA, 0, ORO)
local menuDibujo = Piezas.dibujo(botonMenu, "Menu", "🎒", UDim2.fromScale(0.36, 0.9), UDim2.fromScale(0.03, 0.05))
local menuTxt = Piezas.arcadeQueQuepa(botonMenu, "Menú", LETRA * 1.25, UDim2.fromScale(0.56, 0.7), UDim2.fromScale(0.39, 0.13))
local puntito = marco(botonMenu, UDim2.fromOffset(24, 24), UDim2.new(1, -14, 0, -10)) -- hay puntos por repartir
Piezas.panel(puntito, Piezas.ROJO, 0, BLANCO)
arcade(puntito, "!", LETRA, UDim2.fromScale(1, 1), UDim2.fromOffset(1, 0))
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
bolsa.medalla.chico()
bolsa.medalla.plato(PANEL, 0.45)
local fichas: { [string]: Ranura } = {}
Interfaz.objetos = {} :: { [string]: TextButton }
for _, id in Config.OrdenObjetos do
	local r = ranura(acciones, id, Config.Objetos[id].icono)
	r.boton.Name = id
	r.boton.Visible = false
	r.medalla.chico()
	r.medalla.aro(Config.Objetos[id].color, 0)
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
Interfaz.esCelular = esCelular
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
-- Debajo del menú van los de tu fiesta, un renglón por cabeza (los pinta client/Fiesta): aquí se les aparta el lugar.
local compania = marco(lienzo, UDim2.fromOffset(200, 100), UDim2.new())
compania.Name = "Compania"
local renglones = 0
local esquina = Vector2.new(282, 186) -- hasta dónde llega lo de arriba a la izquierda, en medidas del lienzo
local libreDe, libreA = 290, 700 -- lo que queda libre bajo los anuncios, de la vida a los botones de la derecha
Interfaz.compania, Interfaz.renglon = compania, 30 -- cuánto mide de alto cada renglón, en medidas del lienzo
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
-- ¿Un botón redondo de radio `r` toca lo que hay abajo en medio? La barra de Roblox con tres casillas (95 px a cada lado y 65 de alto) y,
-- encima, la placa de lo que llevas. Se mide desde la esquina de abajo a la derecha, en píxeles.
local PLACA_ABAJO = 72
local function estorba(x: number, y: number, r: number): boolean
	local medio, k = gui.AbsoluteSize.X / 2, escala.Scale * placaEscala.Scale
	for _, q in { { medio - 95, 0, 65 }, { medio - placa.Size.X.Offset / 2 * k, PLACA_ABAJO, PLACA_ABAJO + placa.Size.Y.Offset * k } } do
		local dx, dy = math.max(q[1] - x, 0), math.max(q[2] - y, y - q[3], 0)
		if dx * dx + dy * dy < (r + 1) ^ 2 then
			return true
		end
	end
	return false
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
	tira.x, tira.y = medio / s, if cabeArriba then (renglon - grueso / 2) / s else 10
	cartelLetra = (if celular then 18.7 elseif tactil then 21 else 28) / s
	cartel.Size = UDim2.fromOffset(ancho / s, grueso / s)
	puesto.guarda = tactil
	puesto.alto = (if celular then 36 elseif tactil then 42 else math.min(36 * s, 44)) / s
	puesto.letra = (if celular then 17 elseif tactil then 19 else 18 * math.max(s, 1)) / s
	puesto.medio = not tactil
	puesto.tope = (if cabeArriba then hastaX - desdeX elseif tactil then 320 else centro * s) / s
	puesto.x = (if not tactil then medio elseif cabeArriba then desdeX else 12 * s) / s
	puesto.y = if cabeArriba then (renglon - puesto.alto * s / 2) / s elseif tactil then 196 else 10 -- sin lugar arriba: debajo del menú
	doblarMision(0)
	-- El menú va junto a la vida si cabe sin tapar la misión; si no, debajo. En tablet, abajo está el chat: va junto, pero sin letras.
	local cabe = gui.AbsoluteSize.X / escala.Scale >= 1270
	local corto = not cabe and modo == "tactil" and not esCelular()
	-- La barra del jefe va hasta arriba, entre los botones de Roblox. Si ahí no cabe, abajo de los anuncios y sin tocar lo de la izquierda
	-- (la vida, y el menú si va junto). Su dibujo se sale 10 por un lado y mide 54 de alto.
	tira.cabeJefe = cabeArriba
	if cabeArriba then
		local largo, y = math.min((hastaX - desdeX) / s - 14, centro - 20), math.max(renglon, p.Y + 28 * s) / s
		local x = math.clamp(gui.AbsoluteSize.X / 2 / s + 6, desdeX / s + 12 + largo / 2, hastaX / s - largo / 2)
		jefe.Size = UDim2.fromOffset(largo, 33)
		tira.arriba, tira.abajo = UDim2.fromOffset(x, y - 16), UDim2.new(0.5, 6, 0, 10)
		tira.conJefe = math.max(10, y + 32)
	else
		local izquierda = if cabe then 286 + (if celular then 150 else 120) + 10 elseif corto then 286 + 48 + 10 else 282
		local largo = math.clamp(gui.AbsoluteSize.X / s - 2 * (izquierda + 24), 240, centro - 20)
		jefe.Size = UDim2.fromOffset(largo, 33)
		tira.arriba = UDim2.new(0.5, 6, 0, tira.y + grueso / s + 10)
		tira.abajo = tira.arriba
	end
	jefe.Position = if tira.hayJefe then tira.arriba else tira.abajo
	repartir(0)
	local alto = if corto then 48 elseif esCelular() then 66 else 44 -- en celular todo se achica: más grande, para el dedo
	menuTxt.Visible = not corto
	menuDibujo.Size = UDim2.fromScale(if corto then 0.9 else 0.36, 0.9)
	menuDibujo.Position = UDim2.fromScale(if corto then 0.05 else 0.03, 0.05)
	botonMenu.Size = UDim2.fromOffset(if corto then 48 elseif esCelular() then 150 else 120, alto)
	botonMenu.Position = if cabe or corto then UDim2.fromOffset(286, 9) else UDim2.fromOffset(12, 120)
	esquina = if cabe or corto then Vector2.new(286 + botonMenu.Size.X.Offset, 112) else Vector2.new(282, 120 + alto)
	local bajo = if cabe or corto then 120 else 120 + alto + 8
	if tactil and not cabeArriba then -- ahí ya está la misión
		bajo = puesto.y + puesto.alto + 8
	end
	Interfaz.renglon = (if celular then 27 elseif tactil then 42 else 30 * s) / s
	compania.Position = UDim2.fromOffset(12, bajo)
	acomodarChat(gui.AbsoluteSize.Y - math.max(190, if renglones > 0 then bajo + renglones * Interfaz.renglon + 6 else 0) * s)

	-- Los botones se miden en píxeles de verdad: el dedo mide lo mismo en cualquier pantalla.
	local lado = if celular then (if gui.AbsoluteSize.X < 600 then 52 else 60) elseif tactil then 78 else 64 * s
	local todas = { esquiva, habilidades[1], habilidades[2], habilidades[3] }
	local arriba = 0 -- hasta dónde llegan
	local function poner(g: GuiObject, x: number, y: number) -- desde la esquina de abajo a la derecha
		g.Position = UDim2.new(1, -x / s, 1, -y / s)
	end
	for _, r in { esquiva, veloz, fija, habilidades[1], habilidades[2], habilidades[3] } do
		r.boton.Size = UDim2.fromOffset(lado / s, lado / s)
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
	placa.Size = UDim2.fromOffset(if tactil then 284 else 390, 39)
	placaTxt.Size = UDim2.new(1, if tactil then -84 else -190, 0, 22)
	if tactil then -- pegada a la barra de Roblox, que es donde se escoge
		placa.AnchorPoint, placa.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -PLACA_ABAJO / s)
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
		end
		bolsa.boton.Size = UDim2.fromOffset((chico - 4) / s, (chico - 4) / s)
		poner(bolsa.boton, bolsaX, bolsaY)
		local x, y = 12 + chico / 2, if celular then gui.AbsoluteSize.Y - 8 - chico / 2 else libre + chico / 2
		if y - chico / 2 < libre - 4 then -- en una pantalla muy bajita no cabe encima: junto a ella
			x += chico + 8
		end
		poner(fija.boton, x, y)
		-- en la tableta, además, a la derecha está la lista de jugadores (en el celular no sale)
		libreDe, libreA = esquina.X + 8, (gui.AbsoluteSize.X - (if celular then x + chico / 2 + 8 else 332)) / s
		-- El paso veloz, junto a la esquiva: el mismo pulgar llega a los dos. En un celular angosto ahí ya está la barra de Roblox (que se
		-- queda con el toque) o la placa de lo que llevas: entonces va por fuera del arco, entre la esquiva y el primer ataque o más arriba.
		local sx, sy, salto = saltar()
		local medioPaso = math.rad(17.7)
		local radio = math.max(salto / 2 + 8 + lado / 2, (lado + 6) / (2 * math.sin(medioPaso)))
		local lejos = radio * math.cos(medioPaso) + math.sqrt(((lado + chico) / 2 + 5) ^ 2 - (radio * math.sin(medioPaso)) ^ 2)
		local vx, vy = sx + radio + lado / 2 + 7 + chico / 2, sy - 6
		for _, grados in { 189.7, 225.1 } do
			if not estorba(vx, vy, chico / 2) then
				break
			end
			vx, vy = sx - math.cos(math.rad(grados)) * lejos, sy - math.sin(math.rad(grados)) * lejos
		end
		poner(veloz.boton, vx, vy)
	else
		libreDe, libreA = math.max(esquina.X + 8, tira.x - centro / 2), tira.x + centro / 2
		poner(fija.boton, 16 * s + lado * 0.4 + 4 * (lado + 9 * s), 78 + lado * 0.4)
		poner(veloz.boton, 16 * s + lado * 0.4 + 4 * (lado + 9 * s) + chico + 9 * s, 78 + lado * 0.4)
	end
	veloz.boton.Size = fija.boton.Size
	for i, r in habilidades do
		letras[i] = if pintarMando(r.mando, MANDO[i]) then "" else TECLAS[modo][i]
	end
	local dibujo = pintarMando(esquiva.mando, Enum.KeyCode.ButtonB)
	rotular(esquiva, if modo == "pc" then "Shift" elseif modo == "mando" and not dibujo then "B" else "")
	dibujo = pintarMando(fija.mando, Enum.KeyCode.DPadRight)
	rotular(fija, if modo == "pc" then "Ctrl" elseif modo == "mando" and not dibujo then ">" else "")
	dibujo = pintarMando(veloz.mando, Enum.KeyCode.DPadLeft)
	rotular(veloz, if modo == "pc" then "Z" elseif modo == "mando" and not dibujo then "<" else "")
	pintarMando(menuMando, Enum.KeyCode.DPadDown)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(acomodar)
escala:GetPropertyChangedSignal("Scale"):Connect(acomodar)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
hueco:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
hueco:GetPropertyChangedSignal("AbsolutePosition"):Connect(acomodar)
acomodar()
function Interfaz.acompanar(cuantos: number) -- cuántos renglones de tu fiesta hay que enseñar
	renglones = cuantos
	acomodar()
end
-- Justo debajo de los anuncios y de la barra del jefe, en medidas del lienzo: ahí sale la tarjeta de quien te invita. Dice dónde va su centro, a
-- qué altura y cuánto puede medir de ancho sin tapar la vida ni los botones.
function Interfaz.bajoLosAvisos(quiere: number): (number, number, number)
	local suyo = tira.hayJefe and tira.cabeJefe
	local y = (if suyo then tira.conJefe else tira.y) + cartel.Size.Y.Offset + 8
	if tira.hayJefe and not suyo then
		y = math.max(y, tira.arriba.Y.Offset + 47)
	end
	local ancho = math.min(quiere, libreA - libreDe)
	return math.clamp(tira.x, libreDe + ancho / 2, libreA - ancho / 2), math.max(y, 8), ancho
end
-- Hasta dónde llega lo de arriba a la izquierda (tu vida y el botón del menú), en píxeles de la pantalla entera: lo que flota en el mundo se
-- recorre para no quedar debajo.
function Interfaz.esquina(): (number, number)
	local cam, s = workspace.CurrentCamera, escala.Scale
	local muesca = if cam then math.max(0, cam.ViewportSize.X - gui.AbsoluteSize.X) / 2 else 0
	return muesca + esquina.X * s, GuiService:GetGuiInset().Y + esquina.Y * s
end
-- ¿Está escribiendo en el chat? Entonces las teclas son letras.
function Interfaz.escribe(): boolean
	local chat = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") -- la caja del chat no sale en GetFocusedTextBox
	return UserInputService:GetFocusedTextBox() ~= nil or (chat ~= nil and chat.IsFocused)
end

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
local brilla: Ranura? = nil -- el botón que la pista está enseñando (ver Interfaz.pistaDeGolpe)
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
			rotular(r, "x" .. n)
			r.medalla.aro(if urge then BLANCO:Lerp(Config.Objetos[id].color, 0.5 + math.sin(ahora * 7) * 0.5) else Config.Objetos[id].color, 0)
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
	bolsa.medalla.aro(if abierta then ORO else GRIS, 0, 0.25)
	local function falta(clave: string): (number, number) -- segundos, y qué parte de la espera
		local rec = recargas[clave]
		local s = if rec then math.max(0, rec.fin - ahora) else 0
		return s, if rec and s > 0 then s / rec.total else 0
	end

	local tipo, familia, rareza = Mano.enUso(yo)
	local f = if familia then Habilidades.Familias[familia] else nil
	local objeto = Config.Objetos[txt("EnMano")] -- una poción en la mano: cuántas quedan (la barra de Roblox sólo enseña su dibujo)
	placa.Visible = ((f ~= nil and rareza > 0) or objeto ~= nil) and not Interfaz.senalan
	placaGema.Visible, placaFondo.Visible = objeto == nil, objeto == nil
	if objeto then
		Piezas.cambiar(placaDibujo, txt("EnMano"), objeto.icono)
		placaTxt.Text, placaCambio.Text = Idioma.di(`{objeto.nombre} x{num("Obj_" .. txt("EnMano"))}`), ""
		placaPanel.filo(objeto.color)
	end
	local misma = familia == cargada
	if not misma then -- sacó otra cosa: se carga su juego de habilidades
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
			cambio = `{if aparato() == "mando" then "L1/R1" else "F"}: {if tipo == "poder" then "arma" else "poder"}`
		end
		Piezas.cambiar(placaDibujo, familia, f.icono)
		local suya = Botin.de(familia, rareza)
		Piezas.cambiar(placaGema, Iconos.rareza(suya.gema), suya.icono)
		placaMas.Text = if suya.final then "★" elseif suya.mas > 0 then `+{suya.mas}` else ""
		placaTxt.Text, placaCambio.Text = Idioma.di(`{f.corto} Nv {nivel}`), Idioma.di(cambio)
		placaNivel.Size = UDim2.fromScale(if pide > 0 then math.clamp(lleva / pide, 0, 1) else 1, 1)
		if llevaba ~= lleva then
			llevaba, aprendio = lleva, ahora -- acaba de aprender algo: la barrita brilla
		end
		placaNivel.BackgroundColor3 = BLANCO:Lerp(f.color, math.clamp((ahora - aprendio) / 0.8, 0, 1))
		placaPanel.filo(f.color)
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
		local esperaba = r.falta > 0
		enfriar(r, parte)
		if misma and esperaba and r.falta == 0 and h and not cerrada and e >= h.energia then
			latir(r, 1.3, 0.34, 0) -- ya se puede usar otra vez: el botón brinca
		end
		r.tiempo.Text = if s > 0.6 then tostring(math.ceil(s)) else ""
		if h and not cerrada then
			Piezas.cambiar(r.icono, `{familia}{k}`, h.icono)
		else
			Piezas.cambiar(r.icono, "Candado", "🔒")
		end
		Piezas.tenue(r.icono, if h == nil or cerrada or e < h.energia then 0.55 else 0)
		rotular(r, if cerrada and f and rareza > 0 then `Nv {Config.nivelQuePide(rareza, k, 0)}` else letras[i])
		r.mando.Visible = not cerrada
		-- despierto se le nota en el botón: con el Rework I, el aro en su segundo color; con el II, el botón entero
		local c1, c2 = GRIS, GRIS
		if familia then
			c1, c2 = Habilidades.colores(familia, rework)
		end
		r.medalla.plato(if f and not cerrada then c2:Lerp(c1, 0.3):Lerp(FONDO, 0.45) else PANEL, if cerrada then 0.35 else 0.05)
		local luz = if r == brilla then 0.5 + 0.5 * math.sin(ahora * 7) else 0
		r.medalla.aro((if cerrada or not f then GRIS elseif rework > 0 then f.despierta.color else f.color):Lerp(BLANCO, luz), rework)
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
Idioma.propio(marca)
marca.Name = "Marca"
marca.Size = UDim2.fromOffset(26, 26)
marca.AlwaysOnTop = true
marca.ResetOnSpawn = false
marca.Enabled = false
marca.Parent = gui.Parent
local marcaFlecha = Piezas.flecha(marca, BLANCO)
function Interfaz.marcar(rival: BasePart?, color: Color3?)
	marca.Enabled = gui.Enabled and rival ~= nil
	if rival then
		marca.Adornee = rival
		-- encima de su nombre y su vida (la placa de otro jugador va pegada a su cabeza, y la flecha sobre la placa)
		local persona = rival.Name == "HumanoidRootPart"
		marca.StudsOffsetWorldSpace = Vector3.new(0, rival.Size.Y / 2 + (if persona then 2.2 else 2.8), 0)
		marca.SizeOffset = if persona then Vector2.new(0, 1.45) else Vector2.zero
		Piezas.pintarFlecha(marcaFlecha, color or BLANCO)
	end
end

-- Otro jugador te pegó desde fuera de tu pantalla: por un momento, una flecha roja hacia donde está. En cuanto lo ves, se quita.
local golpeDe = marco(lienzo, UDim2.fromOffset(64, 64), UDim2.fromScale(0.5, 0.5))
golpeDe.Name = "GolpeDe"
golpeDe.AnchorPoint = Vector2.new(0.5, 0.5)
golpeDe.Visible = false
golpeDe.ZIndex = 6 -- por encima de la placa y de los letreros
local punta = Piezas.flecha(golpeDe, Color3.fromRGB(255, 84, 72))
local DURA_FLECHA = 1.2
local agresor: Model? = nil
local agresorHasta = 0
function Interfaz.lePego(quien: Model)
	agresor, agresorHasta = quien, os.clock() + DURA_FLECHA
end
function Interfaz.deDonde() -- cada cuadro
	if os.clock() >= agresorHasta then
		agresor = nil -- ya pasó: que no se quede guardado el cuerpo de quien se fue
	end
	local r = if agresor then agresor:FindFirstChild("HumanoidRootPart") else nil
	local cam = workspace.CurrentCamera
	if not (r and r:IsA("BasePart") and cam) then
		golpeDe.Visible = false
		return
	end
	local p = cam.CFrame:PointToObjectSpace(r.Position)
	local alto = math.tan(math.rad(cam.FieldOfView / 2))
	local ancho = alto * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
	local loVes = p.Z < -1 and math.abs(p.X) < -p.Z * ancho and math.abs(p.Y) < -p.Z * alto
	if loVes or p ~= p then
		golpeDe.Visible = false
		return
	end
	local a = math.atan2(p.X, -p.Z) -- 0 = al frente; crece hacia la derecha
	-- alrededor de tu personaje (que se ve un poco abajo del centro), sin llegar a la barra
	golpeDe.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.17, 0.53 - math.cos(a) * 0.13)
	local lado = 64 + 40 * math.clamp((agresorHasta - os.clock() - DURA_FLECHA + 0.15) / 0.15, 0, 1) -- entra de golpe
	golpeDe.Size = UDim2.fromOffset(lado, lado)
	punta.Rotation = math.deg(a) + 180 -- el dibujo apunta hacia abajo
	golpeDe.Visible = true
end

-- El letrero sale con el primer enemigo cerca y se va cuando ya lo entendiste.
local pista = marco(lienzo, UDim2.fromOffset(330, 39), UDim2.fromScale(0.5, 0.65))
pista.AnchorPoint = Vector2.new(0.5, 0.5)
pista.Visible = false
Piezas.panel(pista, FONDO, 0.35, ORO)
local pistaTxt = texto(pista, "", UDim2.new(1, -24, 1, -10), UDim2.fromOffset(12, 5))
local pistaEscala = Instance.new("UIScale")
pistaEscala.Parent = pista
local mano: ImageLabel? = nil -- señala el botón del ataque fuerte que nunca se ha usado
function Interfaz.pistaDeGolpe(cual: string?) -- "golpe", "combo", o el ataque fuerte que falta aprender: "2", "3" o "4"
	pista.Visible = cual ~= nil
	local i = tonumber(cual)
	local r = if i then habilidades[i - 1] else nil
	brilla = r
	if mano then
		mano.Visible = r ~= nil and aparato() == "tactil"
	end
	if r and aparato() == "tactil" then
		local m = mano or Piezas.dedo(acciones, UDim2.new(), UDim2.new())
		if m then
			mano = m
			local lado = r.boton.Size.X.Offset
			m.ZIndex = 6
			m.Size = UDim2.fromOffset(lado * 0.7, lado * 0.9)
			m.Position = r.boton.Position + UDim2.fromOffset(-lado * 0.12, lado * (0.2 + 0.08 * math.sin(os.clock() * 7)))
		end
	end
	if cual then
		local modo = aparato()
		pistaEscala.Scale = (if esCelular() then 1.1 else 1) * (1 + math.sin(os.clock() * 5) * 0.03) -- respira
		pistaTxt.Text = Idioma.di(if cual == "combo" then "Pega 4 veces seguidas: el último remata"
			elseif i then (if modo == "pc" then `Tecla {TECLAS.pc[i - 1]}: ataque fuerte` else `{if modo == "mando" then "Aprieta" else "Toca"} el botón que brilla: ataque fuerte`)
			elseif modo == "tactil" then "Toca la pantalla para golpear"
			elseif modo == "mando" then "Aprieta R2 para golpear"
			else "Haz clic para golpear")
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
-- `clave`: una reliquia ("Fuego|3"), una pieza de equipo ("espalda|JefeGuerra"), una runa en su nivel ("runa|JefePiedra|2") o una mascota
-- ("mascota|JefePiedra|1").
function Interfaz.botin(clave: string, repetida: boolean, origen: string)
	local deRuna, nivel = string.match(clave, "^runa|(%a+)|(%d)$")
	local cria = string.match(clave, "^mascota|(%a+)|%d$")
	local familia, rareza = Botin.leer(clave)
	if deRuna and nivel and Runas.Todas[deRuna] then
		local runa, n = Runas.Todas[deRuna], tonumber(nivel) :: number
		premio(Iconos.runa(deRuna), runa.icono, Runas.titulo(deRuna, n), Runas.texto(deRuna, n), runa.color, true)
	elseif cria and Mascotas.Todas[cria] then
		local m = Mascotas.Todas[cria]
		premio(m.modelo, "🐾", m.nombre, `Tu mascota nueva · {Mascotas.texto(cria, 1)}`, m.color, true)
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
local jalonTxt = Piezas.arcadeQueQuepa(jalon, "¡JALA!", 44, UDim2.fromOffset(420, 62), UDim2.new())
jalonTxt.TextColor3 = ORO
local jalonBarra = Piezas.barra(jalon, UDim2.fromOffset(420, 27), UDim2.fromOffset(0, 66), ORO, 10)
local jalonBoton = boton(jalon, UDim2.fromOffset(280, 84), UDim2.fromOffset(20, 106))
Piezas.panel(jalonBoton, Color3.fromRGB(190, 110, 40), 0, ORO)
local jalonBotonTxt = Piezas.arcadeQueQuepa(jalonBoton, "", LETRA * 1.6, UDim2.new(1, -36, 1, -24), UDim2.fromOffset(18, 10))
local soltarBoton = boton(jalon, UDim2.fromOffset(94, 60), UDim2.fromOffset(314, 118))
Piezas.panel(soltarBoton, PANEL, 0, GRIS)
Piezas.arcadeQueQuepa(soltarBoton, "Soltar", LETRA, UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 7))
Interfaz.jalonBoton, Interfaz.soltarBoton = jalonBoton, soltarBoton
local jalonMando, soltarMando = dibujoMando(jalonBoton, 44, UDim2.new(0, -22, 0.5, -22)), dibujoMando(soltarBoton, 36, UDim2.new(1, -18, 0.5, -18))
function Interfaz.jalando(si: boolean)
	local modo = aparato()
	Idioma.pon(jalonBotonTxt, if modo == "pc" then "¡Clic rápido!" elseif modo == "mando" then "¡Rápido!" else "¡Toca rápido!")
	pintarMando(jalonMando, Enum.KeyCode.ButtonX)
	pintarMando(soltarMando, Enum.KeyCode.ButtonB)
	guiJalon.Enabled = si
	jalonBarra.pon(0)
end
function Interfaz.avanceJalon(f: number)
	jalonBarra.pon(f)
	jalonBarra.color(ORO:Lerp(BLANCO, math.clamp(f, 0, 1)))
end
function Interfaz.golpeJalon()
	jalonTxt.Rotation = if jalonTxt.Rotation > 0 then -4 else 4
end

-- Lista de lo que pide un arma escondida, con lo que ya cumples.
local faltan = marco(lienzo, UDim2.fromOffset(440, 214), UDim2.new(0.5, 0, 0.5, -130))
faltan.AnchorPoint = Vector2.new(0.5, 0)
Piezas.panel(faltan, FONDO, 0.06, Color3.fromRGB(170, 120, 255))
faltan.Visible = false
local turnoFaltan = 0
function Interfaz.requisitos(id: string)
	turnoFaltan += 1
	local turno = turnoFaltan
	for _, h in faltan:GetChildren() do
		if h.Name == "Renglon" then
			h:Destroy()
		end
	end
	local titulo = Piezas.arcadeQueQuepa(faltan, "El arma no se mueve", LETRA * 1.25, UDim2.new(1, -36, 0, 30), UDim2.fromOffset(18, 14))
	titulo.TextColor3 = ORO
	local porque = texto(faltan, "Todavía no te considera digno. Te falta:", UDim2.new(1, -36, 0, 26), UDim2.fromOffset(18, 46))
	porque.TextColor3 = Piezas.CLARO
	titulo.Name, porque.Name = "Renglon", "Renglon"
	for i, r in Config.Escondidas[id].requisitos do
		local ya, tiene = Config.cumple(yo, r)
		Piezas.signo(faltan, ya, UDim2.fromOffset(26, 26), UDim2.fromOffset(20, 49 + i * 38)).Name = "Renglon"
		texto(faltan, `{r.texto}{if ya or r.valor == 1 then "" else ` ({tiene}/{r.valor})`}`, UDim2.new(1, -76, 0, 30), UDim2.fromOffset(56, 47 + i * 38), true).Name = "Renglon"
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

-- ===== Lo que te conviene ===== La placa de misión y la flecha dorada dicen lo mismo (lo decide shared/Rumbo).
local miPunto: Vector3? = nil -- dónde estás: se entera cuatro veces por segundo, por la flecha
local function vencio(tipo: string): boolean
	return num("Vencido" .. tipo) > 0
end
local function vive(tipo: string): boolean
	local enemigos = workspace:FindFirstChild("Enemigos")
	local r = if enemigos then enemigos:FindFirstChild(tipo) else nil
	return r ~= nil and not r:GetAttribute("Caida")
end
local function mejorNivel(tipo: string): number
	local n = 0
	for _, familia in Habilidades.Orden do
		n = if Habilidades.Familias[familia].tipo == tipo then math.max(n, num("Rel" .. familia)) else n
	end
	return n
end
function Interfaz.quien(): Rumbo.Yo
	local trae = {}
	for _, tipo in { "arma", "poder" } do
		local familia, rareza = equipada(tipo)
		if familia then
			table.insert(trae, { familia = familia, rareza = rareza, nivel = num("Rel" .. familia) })
		end
	end
	return { mision = txt("Encargo"), lista = yo:GetAttribute("MisionLista") == true, trabajo = txt("Trabajo"), trabajoVa = num("TrabajoVa"), nivel = num("Nivel"), monedas = num("Monedas"), esencias = num("Esencias"), trae = trae, mejor = mejorNivel, vencio = vencio, vive = vive }
end
-- Cambia [poder], [golpe] y [menu] por la tecla o el botón de tu aparato.
function Interfaz.pista(t: string): string
	return (string.gsub(t, "%[(%a+)%]", PISTAS[aparato()]))
end
-- Lo que toca ahora (cobrar, tu encargo o la misión), dicho según tu nivel.
function Interfaz.encargo(): string
	return Interfaz.pista(Rumbo.paso(Interfaz.quien(), miPunto).texto or txt("Mision"))
end
-- El dibujo de lo que toca: el «!» del cazador, un premio que espera, un encargo o la misión de siempre.
local function dibujoDeMision(): string
	return if yo:GetAttribute("MisionLista") == true then "Cumplida" elseif txt("Trabajo") ~= "" then "Encargos" elseif txt("Encargo") == "hablar" then "Llamado" else "Mision"
end
local dibujada = "Mision"
local function ponerMision()
	local m, d = Idioma.di(Interfaz.encargo()), dibujoDeMision()
	if d ~= dibujada then
		dibujada = d
		Piezas.cambiar(misionDibujo, d, Iconos.emoji(d) or "🎯")
	end
	if m ~= misionTxt.Text then
		local otra = string.gsub(m, "%d+/%d+", "") ~= string.gsub(misionTxt.Text, "%d+/%d+", "") -- sólo avanzar en la misma no la vuelve a sacar
		misionTxt.Text = m
		if otra then
			verMision(MISION_DURA)
		else
			doblarMision(0)
		end
	end
end

-- ===== Flecha de misión ===== (o, si pediste que te guíen a un lugar, la suya: turquesa)
local flecha = Instance.new("BillboardGui")
Idioma.propio(flecha)
flecha.Name = "Flecha"
flecha.Size = UDim2.fromOffset(70, 80)
flecha.StudsOffset = Vector3.new(0, 7, 0)
flecha.AlwaysOnTop = true
flecha.ResetOnSpawn = false
flecha.Enabled = false
flecha.Parent = gui.Parent
local flechaDibujo = Piezas.flecha(marco(flecha, UDim2.fromOffset(46, 46), UDim2.new(0.5, -23, 0, 4)), ORO)
local GUIA = Color3.fromRGB(98, 232, 216)
local estaca = Instance.new("Part") -- dónde se clava la flecha cuando el lugar no tiene pieza propia
estaca.Name = "Estaca"
estaca.Anchored, estaca.CanCollide, estaca.CanQuery, estaca.CanTouch, estaca.Transparency, estaca.CastShadow = true, false, false, false, 1, false
estaca.Size = Vector3.one
local flechaTxt = arcade(flecha, "", 10, UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.64))
-- Dónde queda eso, a qué distancia ya llegaste, y si ya estás ahí.
local function destino(va: string, pos: Vector3): (Vector3?, number, boolean)
	local s, mapa = Sitios.de(va), workspace:FindFirstChild("Mapa")
	local zona: Config.Zona? = if s then s.zona else (Config.ZonaDeEntrada :: { [string]: Config.Zona? })[va]
	if zona and Config.dentro(zona, pos) then
		return nil, 0, true
	end
	local aparte = Sitios.aparte(pos)
	local sale = aparte ~= nil and not (s and s.dentro == aparte) -- de los que quedan aparte, primero hay que salir (si no es ahí mismo)
	local p = if mapa then mapa:FindFirstChild(if aparte and sale then "Salida" .. aparte.clima else va) else nil
	if p and p:IsA("BasePart") then
		return p.Position, 14, false
	elseif not s or sale then
		return nil, 14, false
	end
	return Sitios.donde(s, pos), if s.punto and (aparte or not s.dentro) then s.cerca else 14, false
end
-- A dónde lleva lo que toca ahora, desde qué tan cerca ya llegaste (nil: a ningún lado, o ya estás ahí) y qué lugar es.
function Interfaz.meta(miPos: Vector3): (Vector3?, number, string?)
	local va = Rumbo.paso(Interfaz.quien(), miPos).va
	if not va then
		return nil, 14, nil
	end
	local a, cerca = destino(va, miPos)
	return a, if va == "Cazador" then Sitios.Cazador.cerca else cerca, va
end
function Interfaz.flecha(miPos: Vector3?, guia: Vector3?)
	miPunto = miPos or miPunto
	ponerMision()
	if guia then
		local lejos = if miPos then (guia - miPos).Magnitude else 0
		estaca.Position = guia
		estaca.Parent = workspace
		flecha.Adornee = estaca
		flecha.Enabled = gui.Enabled and lejos > 14
		flechaTxt.Text = math.floor(lejos) .. " m"
		Piezas.pintarFlecha(flechaDibujo, GUIA)
		return
	end
	Piezas.pintarFlecha(flechaDibujo, ORO)
	local a: Vector3?, cerca = nil, 14
	if miPos then
		local va: string? = nil
		a, cerca, va = Interfaz.meta(miPos)
		cerca = if va == "Cazador" then 60 else cerca -- de cerca ya se ve lo que flota sobre él
		flecha.StudsOffset = Vector3.new(0, if va == "CofreElegido" then 12 else 7, 0) -- arriba del letrero del cofre
	end
	local lejos = if a and miPos then (a - miPos).Magnitude else 0
	flecha.Enabled = gui.Enabled and a ~= nil and lejos > cerca
	if a and flecha.Enabled then
		estaca.Position = a
		estaca.Parent = workspace
		flecha.Adornee = estaca
		flechaTxt.Text = math.floor(lejos) .. " m"
	else
		estaca.Parent = nil
	end
end

-- ===== Refrescar =====
local function refrescar()
	tituloNivel.Text = Idioma.di("Nivel " .. num("Nivel"))
	monedas.Text = tostring(num("Monedas"))
	ponerMision()
	local sube = num("ExpSubir")
	exp.pon(if sube > 0 then num("Exp") / sube else 1)
	puntito.Visible = num("Puntos") > 0
end
function Interfaz.vida(v: number, max: number)
	parteDeVida = if max > 0 then v / max else 1
	vida.pon(if max > 0 then v / max else 0)
	vidaTxt.Text = `{math.ceil(v)} / {math.ceil(max)}`
end
local function pintarEnergia()
	local max = num("EnergiaMax")
	if max > 0 then
		energia.pon(num("Energia") / max)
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
Idioma.alCambiar(function()
	acomodar()
	refrescar()
end)

return Interfaz
