--!strict
-- El menú: pantalla completa en pixel art. Siete pestañas grandes (Misiones, Héroe, Reliquias, Mascotas, Jefes, Mapa, Tienda) y tres chicas
-- (Guía, Ajustes y, sólo para quien hizo el juego, Pruebas). Cada pestaña vive en su módulo; las piezas, en Kit.
-- Mientras está abierto el mundo se oscurece y la pantalla de juego se esconde (los anuncios esperan). Todo lo que se crea al abrir
-- se destruye al cerrar: no quedan conexiones, animaciones ni copias en 3D.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Fiesta = require(script.Parent:WaitForChild("Fiesta"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Kit = require(script:WaitForChild("Kit"))
local Datos = require(script:WaitForChild("Datos"))
local Vista3D = require(script:WaitForChild("Vista3D"))
local Reliquias = require(script:WaitForChild("Reliquias"))
local Premio = require(script:WaitForChild("Premio"))
local num = Datos.num

local yo = Players.LocalPlayer
local Menu = {}

local PESTANAS: { [string]: Kit.Pestana } = {
	Misiones = require(script:WaitForChild("Misiones")), Heroe = require(script:WaitForChild("Heroe")), Reliquias = Reliquias, Jefes = require(script:WaitForChild("Jefes")),
	Mapa = require(script:WaitForChild("Mapa")), Tienda = require(script:WaitForChild("Tienda")), Mascotas = require(script:WaitForChild("Mascotas")),
	Guia = require(script:WaitForChild("Guia")), Ajustes = require(script:WaitForChild("Ajustes")), Pruebas = require(script:WaitForChild("Pruebas")),
}
-- cuál y su dibujo
local GRANDES = { { "Misiones", "Mision" }, { "Heroe", "Cabeza" }, { "Reliquias", "Fuerza" }, { "Mascotas", "Huella" }, { "Jefes", "JefePiedra" }, { "Mapa", "Secretos" }, { "Tienda", "Tienda" } }
local function chicas(): { { string } }
	local lista = { { "Guia", "Guia" }, { "Ajustes", "Ajustes" } }
	if yo:GetAttribute("Prueba") or yo:GetAttribute("Prestado") then -- el servidor se lo pone sólo a quien hizo el juego, y a quien él le prestó nivel
		table.insert(lista, { "Pruebas", "PocionEnergia" })
	end
	return lista
end
local TITULOS: { [string]: string } = { Misiones = "MISIONES", Heroe = "HÉROE", Reliquias = "RELIQUIAS", Mascotas = "MASCOTAS", Jefes = "JEFES", Mapa = "MAPA", Tienda = "TIENDA", Guia = "GUÍA", Ajustes = "AJUSTES", Pruebas = "PRUEBAS" }
local CON_PARTES = { "Misiones", "Reliquias", "Mapa", "Tienda" }
-- Los nombres de antes (los usan la forja, el altar y la tienda del refugio) y a dónde llevan hoy.
local ANTES: { [string]: string } = {
	Mejoras = "Reliquias", Poderes = "Reliquias", Equipo = "Heroe", Exclusivos = "Tienda", Secretos = "Mapa", Probabilidades = "Jefes", ["Botín"] = "Jefes", ["Guía"] = "Guia", ["Héroe"] = "Heroe",
}

local velo = Piezas.pantalla("MenuVelo", 4, Enum.ScreenInsets.None) -- lo que oscurece el mundo: hasta las orillas
velo.Enabled = false
local sombra = Kit.liso(velo, 0, 0, 0, 0, Color3.fromRGB(12, 9, 24), 0.22)
sombra.Size = UDim2.fromScale(1, 1)
local gui = Piezas.pantalla("Menu", 5, Enum.ScreenInsets.DeviceSafeInsets) -- sin meterse en la muesca del celular
gui.Enabled = false
local barra = Piezas.pantalla("MenuBarra", 0, Enum.ScreenInsets.TopbarSafeInsets) -- vacía: sólo mide el hueco libre de la barra de Roblox
-- Mientras el menú está abierto, en primera persona el ratón queda suelto. Apagado a mano al cerrar: escondido, Roblox a veces
-- lo sigue contando y la cámara deja de girar.
local suelta = Instance.new("TextButton")
suelta.Name = "SueltaRaton"
suelta.BackgroundTransparency, suelta.Text, suelta.Size = 1, "", UDim2.new()
suelta.Selectable = false
suelta.Parent = gui

local controles = Instance.new("InputContext")
controles.Name = "Menu"
controles.Priority = 1100
controles.Enabled = false
local function control(nombre: string, tecla: Enum.KeyCode): InputAction
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	local b = Instance.new("InputBinding")
	b.KeyCode = tecla
	b.Parent = a
	a.Parent = controles
	return a
end
local antesL1, despuesR1 = control("PestanaAntes", Enum.KeyCode.ButtonL1), control("PestanaDespues", Enum.KeyCode.ButtonR1)
controles.Parent = yo:WaitForChild("PlayerScripts")

local pestana = "Heroe"
local abierto = false
local sesion: Kit.Limpia? = nil -- lo que dura mientras está abierto
type Seccion = { marco: Frame, w: number, h: number, firma: () -> string, pintar: (Frame, Kit.Limpia, number, number) -> (), ultima: string, l: Kit.Limpia }
local pagina: { l: Kit.Limpia, marco: Frame, secciones: { Seccion } }? = nil
local raiz: Frame? = nil
local plano = { x = 0, y = 0, w = 812, h = 317, cx = 164, cy = 0, cw = 648, hueco = 0 } -- dónde va cada cosa, en puntos (lo calcula `medir`)
local botonDe: { [string]: TextButton } = {}
local alCambiar: { () -> () } = {} -- lo de la cabecera que se pone al día con cada atributo
local ayuda: Frame? = nil
local premio: { marco: Frame, l: Kit.Limpia, lo: Premio.Lo, sigue: () -> () }? = nil -- el cofre que se está abriendo
local porAbrir: { Premio.Lo } = {} -- y los que esperan
local previas: { [string]: number } = {} -- las reliquias que tenías antes del último cambio
local aviso: Frame? = nil
local numeroAviso = 0

-- ===== Medidas =====
-- La escala más grande con la que cabe todo. En el celular acostado la cabecera va en el hueco de la barra de Roblox, a la derecha
-- de sus botones; si no cabe ahí (pantallas grandes, con todo más grande), va debajo y el menú se centra.
local CABECERA, ANCHO_MIN, ALTO_MIN, ANCHO_MAX, ALTO_MAX = 56, 640, 300, 880, 392
local ASOMA = 10 -- lo que sube el título sobre su panel: si alcanza el alto, los botones de Roblox no se lo comen
local function medir()
	local v, origen = gui.AbsoluteSize, gui.AbsolutePosition
	local arriba = GuiService:GetGuiInset().Y -- alto de la barra de Roblox
	local hx, hw, hh = barra.AbsolutePosition.X - origen.X, barra.AbsoluteSize.X, barra.AbsoluteSize.Y
	local elegida, enBarra = 0.5, false
	for _, e in { 3, 2.5, 2, 1.5, 1, 0.75, 0.5 } do
		local cabe = CABECERA * e <= hh + 0.5 and hw / e >= 500
		local libre = (v.Y - arriba - (if cabe then 0 else CABECERA * e)) / e
		if v.X / e >= ANCHO_MIN and libre >= ALTO_MIN then
			elegida, enBarra = e, cabe
			break
		end
	end
	local e = elegida
	Kit.E = e
	if enBarra then
		local libre = (v.Y - arriba) / e
		local baja = math.floor(math.clamp(libre - 44 * #GRANDES, 0, ASOMA)) -- primero, que cada pestaña grande mida lo que un dedo
		plano.x, plano.y, plano.w, plano.h = 0, arriba / e + baja, v.X / e, libre - baja
		plano.cx, plano.cy, plano.cw, plano.hueco = hx / e, (arriba - CABECERA * e) / e, hw / e, baja
	else
		local w = math.min(v.X / e - 8, ANCHO_MAX)
		local h = math.min((v.Y - arriba) / e - CABECERA - 8, ALTO_MAX)
		plano.w, plano.h = w, h
		plano.x, plano.y = (v.X / e - w) / 2, arriba / e + ((v.Y - arriba) / e - CABECERA - h) / 2 + CABECERA
		plano.cx, plano.cy, plano.cw, plano.hueco = plano.x, plano.y - CABECERA, w, 0
	end
end

-- ===== Secciones de la pestaña abierta =====
local function botonesDe(f: Instance): { GuiObject }
	local lista: { GuiObject } = {}
	for _, d in f:GetDescendants() do
		if d:IsA("GuiButton") and d.Selectable then
			table.insert(lista, d)
		end
	end
	return lista
end
local function pintarSeccion(s: Seccion)
	-- Con mando, el botón elegido se borra al repintar: después se elige el que quede en su lugar.
	local elegido = GuiService.SelectedObject
	local sitio = if elegido and elegido:IsDescendantOf(s.marco) then table.find(botonesDe(s.marco), elegido) else nil
	s.l.tirar()
	s.marco:ClearAllChildren()
	s.l = Kit.limpia()
	s.ultima = s.firma()
	s.pintar(s.marco, s.l, s.w, s.h)
	if sitio then
		local nuevos = botonesDe(s.marco)
		GuiService.SelectedObject = nuevos[math.min(sitio, #nuevos)] or botonDe[pestana]
	end
end
local function refrescar()
	local p = pagina
	if not p then
		return
	end
	for _, s in p.secciones do
		if s.firma() ~= s.ultima then
			pintarSeccion(s)
		end
	end
end
-- Vuelve a revisar cuando cambia algo (varios cambios juntos = una sola revisión). Mientras hay un dedo o el ratón apretando se
-- espera: repintar borra el botón y ese toque se perdería.
local apretado = 0 -- desde cuándo (0 = nada)
local pendiente = false
local function pedirRefresco()
	if not abierto or pendiente then
		return
	end
	pendiente = true
	task.spawn(function()
		repeat
			task.wait()
		until apretado == 0 or os.clock() - apretado > 0.6
		pendiente = false
		if abierto then
			refrescar()
		end
	end)
end

-- Algo ocupa el lugar de la página (la ayuda, un cofre que se abre): mientras tanto ella y la placa de su título se esconden, así nada de
-- abajo se toca ni se elige con la cruceta.
local function apartar(si: boolean)
	local p = pagina
	if p then
		p.marco.Visible = not si
	end
	local placa = raiz and raiz:FindFirstChild("Titulo")
	if placa and placa:IsA("GuiObject") then
		placa.Visible = not si
	end
end
local function cerrarAyuda()
	if ayuda then
		ayuda:Destroy()
		ayuda = nil
		apartar(false)
	end
end
local function quitarPremio()
	local x = premio
	if x then
		premio = nil
		x.l.tirar()
		x.marco:Destroy()
		apartar(false)
	end
end
-- Se fue sin ver qué salió (cerró el menú o cambió de pestaña): sale la tarjeta de siempre, al cerrar el menú.
local function soltarPremios()
	local faltan = porAbrir
	porAbrir = {}
	if premio and not premio.lo.visto then
		table.insert(faltan, 1, premio.lo)
	end
	quitarPremio()
	for _, lo in faltan do
		Interfaz.botin(lo.clave, lo.repetida, "Cofre comprado")
		lo.alAbrir()
	end
end
local ir: (a: string, dato: any?) -> ()
local function abrirPagina(dato: any?)
	local r = raiz
	if not r then
		return
	end
	cerrarAyuda()
	soltarPremios()
	local vieja = pagina
	if vieja then
		vieja.l.tirar()
		vieja.marco:Destroy()
	end
	for nombre, b in botonDe do
		local cara = b:FindFirstChild("Cara")
		if cara and cara:IsA("ImageLabel") then
			local grande = b:GetAttribute("Grande") == true
			Kit.vestir(cara, if grande then (if nombre == pestana then "PestanaElegida" else "Pestana") elseif nombre == pestana then "BotonOro" else "BotonPiedra")
		end
		local dibujo = b:FindFirstChild("Dibujo")
		if dibujo and dibujo:IsA("ImageLabel") and b:GetAttribute("Grande") == true then
			dibujo.ImageTransparency = if nombre == pestana then 0 else 0.3
		end
	end
	local x0 = 66 -- después del riel de pestañas
	local w, h = plano.w - x0, plano.h
	local marco = Kit.caja(r, plano.x + x0, plano.y, w, h)
	marco.Name = "Pagina"
	local l = Kit.limpia()
	local secciones: { Seccion } = {}
	pagina = { l = l, marco = marco, secciones = secciones }
	l.al(function()
		for _, s in secciones do
			s.l.tirar()
		end
	end)
	local ctx: Kit.Ctx = {
		padre = marco, w = w, h = h, sube = math.min(12, plano.hueco + 2), l = l, dato = dato, ir = ir, cerrar = Menu.cerrar, refrescar = refrescar,
		seccion = function(x, y, sw, sh, firma, pintar)
			local f = Kit.caja(marco, x, y, sw, sh)
			local s: Seccion = { marco = f, w = sw, h = sh, firma = firma, pintar = pintar, ultima = "", l = Kit.limpia() }
			table.insert(secciones, s)
			pintarSeccion(s)
			return f
		end,
	}
	PESTANAS[pestana].pintar(ctx)
	if pestana ~= "Mapa" then -- musgo colgando de la orilla de piedra (el mapa es de papel)
		Kit.pieza(marco, "Musgo", w - 84, 3).ZIndex = 4
	end
	-- El nombre de la pestaña, en una placa montada sobre la orilla (las que tienen partes ponen ahí sus botones).
	local nombre = Idioma.di(TITULOS[pestana])
	local ancho = (utf8.len(nombre) or #nombre) * 16 + 26
	local placa = Kit.caja(r, plano.x + x0 + 12, plano.y - 12, ancho, 32)
	l.al(function()
		placa:Destroy()
	end)
	placa.Name = "Titulo"
	placa:SetAttribute("Texto", nombre) -- la letra va sin acento (la tilde se pinta aparte): aquí queda el nombre entero
	placa.ZIndex = 5
	if not table.find(CON_PARTES, pestana) then
		Kit.pieza(placa, "LosaLisa", 0, 0, ancho, 32)
		Kit.titulo(placa, nombre, 0, 10, ancho, Kit.ORO)
	end
end
function ir(a: string, dato: any?)
	local nueva = ANTES[a] or a
	if not PESTANAS[nueva] then
		return
	end
	pestana = nueva
	abrirPagina(dato)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = botonDe[pestana]
	end
end

-- La ayuda de la pestaña: lo que antes eran párrafos fijos ahora sale con el botón «?».
local function abrirAyuda()
	local r = raiz
	if ayuda or premio or not r then
		cerrarAyuda()
		return
	end
	local lineas = PESTANAS[pestana].ayuda()
	local w, h = plano.w - 66, plano.h
	local f = Kit.caja(r, plano.x + 66, plano.y, w, h)
	f.Name = "Ayuda"
	f.ZIndex = 30
	ayuda = f
	apartar(true)
	Kit.pieza(f, "Pergamino", 0, 0, w, h)
	local alto = 14
	for _, t in lineas do
		alto += Kit.renglones(t, w - 66, 18) * 20 + 7
	end
	local lista = Kit.lista(f, 26, 26, w - 44, h - 96, alto)
	local y = 0
	for _, t in lineas do
		local n = Kit.renglones(t, w - 66, 18)
		Kit.pieza(lista, "Glifo3", 0, y + 1, 18, 18, Kit.CAFE)
		Kit.texto(lista, t, 24, y, w - 66, n * 20, 18, Kit.CAFE, nil, true)
		y += n * 20 + 7
	end
	local b = Kit.boton(f, "Oro", (w - 180) / 2, h - 62, 180, 46, function()
		cerrarAyuda()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = botonDe[pestana]
		end
	end)
	b.Name = "CerrarAyuda"
	Kit.rotulo(b, "ENTENDIDO", Kit.TINTA)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = b
	end
end

-- El siguiente cofre comprado, en el lugar de la página.
local function abrirPremio()
	local r, lo = raiz, table.remove(porAbrir, 1)
	if not r or not lo then
		return
	end
	cerrarAyuda()
	quitarPremio()
	local w, h = plano.w - 66, plano.h
	local marco = Kit.caja(r, plano.x + 66, plano.y, w, h)
	marco.Name = "Premio"
	marco.ZIndex = 30
	local l = Kit.limpia()
	apartar(true)
	local sigue = Premio.pintar(l, marco, w, h, lo, function(familia)
		quitarPremio()
		ir("Reliquias", familia)
	end, function()
		quitarPremio()
		if porAbrir[1] then
			abrirPremio()
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			local otra = r:FindFirstChild("Comprar_CofreComun", true)
			GuiService.SelectedObject = if otra and otra:IsA("GuiObject") then otra else botonDe[pestana]
		end
	end)
	premio = { marco = marco, l = l, lo = lo, sigue = sigue }
end

-- Un aviso corto del servidor («Te faltan monedas», «Poder unido»): sale abajo, sobre el menú.
local COLOR_AVISO: { [string]: Color3 } = { bien = Kit.VERDE, mal = Kit.ROJO, nivel = Kit.ORO }
local function avisar(t: string, tipo: string): boolean
	local r = raiz
	if not abierto or not r then
		return false
	end
	if aviso then
		aviso:Destroy()
	end
	t = Idioma.di(Kit.sinEmoji(t))
	numeroAviso += 1
	local este = numeroAviso
	local w = math.min(plano.w - 100, 40 + (utf8.len(t) or #t) * 8.4)
	local f = Kit.caja(r, plano.x + 66 + (plano.w - 66 - w) / 2, plano.y + plano.h - 46, w, 38)
	f.Name = "Aviso"
	f.ZIndex = 40
	Kit.pieza(f, "LosaLisa", 0, 0, w, 38)
	Kit.liso(f, 6, 30, w - 12, 2, COLOR_AVISO[tipo] or Kit.VERDE)
	Kit.texto(f, t, 10, 8, w - 20, 20, 19, Kit.BLANCO, "centro")
	aviso = f
	Kit.cascada(f, 0)
	task.delay(if tipo == "mal" then 1.8 else 2.4, function()
		if numeroAviso == este and aviso == f then
			f:Destroy()
			aviso = nil
		end
	end)
	return true
end

-- ===== Armar la pantalla =====
local function armarCabecera(r: Frame, l: Kit.Limpia)
	local w = plano.cw
	local c = Kit.caja(r, plano.cx, plano.cy, w, CABECERA)
	c.Name = "Cabecera"
	Kit.pieza(c, "LosaLisa", 0, 0, w, CABECERA)
	-- A la derecha: cerrar (grande, al alcance del pulgar), la ayuda y las pestañas chicas.
	local x = w - 62
	local cerrar = Kit.boton(c, "Rojo", x, 4, 58, 50, Menu.cerrar)
	cerrar.Name = "Cerrar"
	Kit.pieza(cerrar, "Equis", 17, 9)
	x -= 50
	local duda = Kit.boton(c, "Piedra", x, 6, 46, 46, abrirAyuda)
	duda.Name = "Ayuda"
	Kit.pieza(duda, "Duda", 14, 9)
	local lista = chicas()
	for i = #lista, 1, -1 do
		local p = lista[i]
		x -= 50
		local b = Kit.boton(c, "Piedra", x, 6, 46, 46, function()
			ir(p[1])
		end)
		b.Name = p[1]
		Kit.icono(b, p[2], 7, 3, 32)
		botonDe[p[1]] = b
	end
	-- A la izquierda: nivel con su experiencia, monedas y esencias.
	local libre = x - 8
	local conBarra = libre >= 330
	local xi = 6
	Kit.icono(c, "Nivel", xi, 12, 32)
	local nivel = Kit.arcade(c, "", xi + 34, 20, 34, 16, Kit.ORO)
	xi += 72
	local poner: ((number) -> ())? = nil
	if conBarra then
		poner = Kit.barra(c, xi, 22, math.min(90, libre - 250), 12, Kit.ORO, 0)
		xi += math.min(90, libre - 250) + 8
	end
	Kit.icono(c, "Monedas", xi, 12, 32)
	local monedas = Kit.arcade(c, "", xi + 34, 20, 84, 16, Kit.ORO)
	local caben = math.max(3, (libre - xi - 34 - 8 - 34 - 3 * 16) // 16) -- dejando lugar para 3 cifras de esencias
	local contarMonedas = Kit.contador(l, monedas, num("Monedas"), caben)
	xi += 34 + math.max(3, #Kit.cifra(num("Monedas"), caben)) * 16 + 8
	Kit.icono(c, "Esencia", xi, 12, 32)
	local esencias = Kit.arcade(c, "", xi + 34, 20, 50, 16, Kit.MORADO)
	local contarEsencias = Kit.contador(l, esencias, num("Esencias"), 3)
	table.insert(alCambiar, function()
		nivel.Text = tostring(num("Nivel"))
		local sube = num("ExpSubir")
		if poner then
			poner(if sube > 0 then num("Exp") / sube else 1)
		end
		contarMonedas(num("Monedas"))
		contarEsencias(num("Esencias"))
	end)
end
local function armarRiel(r: Frame)
	local alto = math.min(72, math.floor(plano.h / #GRANDES))
	for i, p in GRANDES do
		local b = Kit.zona(r, plano.x, plano.y + (i - 1) * alto, 68, alto, function()
			ir(p[1])
		end)
		b.Name = p[1]
		b:SetAttribute("Grande", true)
		local cara = Kit.pieza(b, "Pestana", 0, 1, 68, alto - 2)
		cara.Name = "Cara"
		local lado = if alto >= 62 then 64 elseif alto >= 50 then 48 elseif alto >= 44 then 43 else 32
		local dibujo = Kit.icono(b, p[2], (66 - lado) / 2, (alto - lado) / 2, lado)
		dibujo.Name = "Dibujo"
		if lado ~= 64 and lado ~= 32 and dibujo:IsA("ImageLabel") and UserInputService.TouchEnabled then
			dibujo.ResampleMode = Enum.ResamplerMode.Pixelated -- en celular cada punto son varios pixeles: así también sale nítido
		end
		botonDe[p[1]] = b
		if p[1] == "Heroe" or p[1] == "Misiones" or p[1] == "Mapa" then -- hay puntos por repartir, un premio esperándote o una invitación
			local punto = Kit.pieza(b, "Punto", 48, 4)
			table.insert(alCambiar, function()
				punto.Visible = if p[1] == "Heroe" then num("Puntos") > 0 elseif p[1] == "Mapa" then Fiesta.invitacion() ~= nil else yo:GetAttribute("MisionLista") == true
			end)
		end
	end
end
-- Dos losas de piedra que se abren: tapan un instante y se van. No estorban el toque.
local function abrirPuertas(r: Frame)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local v = gui.AbsoluteSize
	local mitad, alto = v.X / Kit.E / 2, v.Y / Kit.E
	for lado = -1, 1, 2 do
		local hoja = Kit.caja(r, if lado < 0 then 0 else mitad, 0, mitad, alto)
		hoja.Name = "Puerta"
		hoja.ZIndex = 50
		Kit.mosaico(hoja, "UiPuerta", 0, 0, mitad, alto, 64, Color3.fromRGB(102, 106, 130))
		Kit.mosaico(hoja, "UiCanto", if lado < 0 then mitad - 20 else 0, 0, 20, alto, 64, Kit.ORO).TileSize = UDim2.fromOffset(Kit.px(20), Kit.px(64))
		local t = TweenService:Create(hoja, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = hoja.Position + UDim2.fromOffset(Kit.px(mitad * lado), 0) })
		t.Completed:Connect(function()
			hoja:Destroy()
		end)
		t:Play()
	end
end
local function armar(dato: any?)
	soltarPremios()
	local viejo = raiz
	if viejo then
		local p = pagina
		if p then
			p.l.tirar()
			pagina = nil
		end
		viejo:Destroy()
	end
	table.clear(botonDe)
	table.clear(alCambiar)
	ayuda, aviso = nil, nil
	medir()
	local r = Instance.new("Frame")
	r.Name = "Raiz"
	r.BackgroundTransparency = 1
	r.Size = UDim2.fromScale(1, 1)
	r.Parent = gui
	raiz = r
	local s = sesion
	if s then
		armarCabecera(r, s)
	end
	armarRiel(r)
	for _, f in alCambiar do
		f()
	end
	abrirPagina(dato)
end

-- ===== Abrir y cerrar =====
function Menu.abierto(): boolean
	return abierto
end
function Menu.viendo(): string -- en qué pestaña está
	return pestana
end
function Menu.cerrar()
	if not abierto then
		return
	end
	abierto = false
	soltarPremios()
	local p = pagina
	if p then
		p.l.tirar()
		pagina = nil
	end
	local s = sesion
	if s then
		s.tirar()
		sesion = nil
	end
	local r = raiz
	if r then
		r:Destroy()
		raiz = nil
	end
	table.clear(botonDe)
	table.clear(alCambiar)
	ayuda, aviso = nil, nil
	apretado = 0
	controles.Enabled = false
	gui.Enabled, velo.Enabled = false, false
	suelta.Modal = false
	Interfaz.desvio = nil
	Interfaz.ocultar("menu", false)
	Interfaz.despejar("menu", false)
	Interfaz.acciones.Visible = true
	GuiService.SelectedObject = nil
	gui:SetAttribute("Vivos", Kit.vivos())
	gui:SetAttribute("Copias", Vista3D.copias)
end
local function esToque(x: InputObject): boolean
	return x.UserInputType == Enum.UserInputType.MouseButton1 or x.UserInputType == Enum.UserInputType.Touch
end
local MIRA: { [string]: boolean } = { Arma = true, Poder = true, Puntos = true, Monedas = true, Compradas = true, Esencias = true, CambioPoder = true, Nivel = true, SuerteRunas = true, Secos = true, Diario = true, Exp = true, ExpSubir = true, Mision = true, Prueba = true, Encargo = true, MisionLista = true, MisionVa = true, Trabajo = true, TrabajoVa = true, Hechos = true, Mascota = true }
local INICIOS = { "Atr", "Rework", "Puesto_", "Pase", "Ajuste", "Vencido", "Inmortal", "Runa_", "Ranura", "Faltas", "Intentos", "Rel", "Abre", "Infernales", "Obj_" }
local function mostrar(dato: any?)
	if abierto then
		abrirPagina(dato)
		return
	end
	abierto = true
	local l = Kit.limpia()
	sesion = l
	gui.Enabled, velo.Enabled = true, true
	suelta.Modal = true
	controles.Enabled = true
	Interfaz.ocultar("menu", true)
	Interfaz.despejar("menu", true)
	Interfaz.acciones.Visible = false
	Interfaz.desvio = avisar
	armar(dato)
	local r = raiz
	if r then
		abrirPuertas(r)
	end
	l.con(yo.AttributeChanged:Connect(function(nombre)
		if nombre == "Prestado" then -- cambió de partida (se la prestaron, o ya regresó a la suya): nada de lo que se ve aquí sigue siendo cierto
			Menu.cerrar()
			return
		end
		local si = MIRA[nombre] or false
		for _, inicio in INICIOS do
			si = si or string.sub(nombre, 1, #inicio) == inicio
		end
		if si then
			for _, f in alCambiar do
				f()
			end
			pedirRefresco()
		end
	end))
	l.con(UserInputService.InputBegan:Connect(function(x)
		apretado = if esToque(x) then os.clock() else apretado
	end))
	l.con(UserInputService.InputEnded:Connect(function(x)
		apretado = if esToque(x) then 0 else apretado
	end))
	l.con(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- giraron el aparato o cambió la ventana
		if abierto then
			armar(nil)
		end
	end))
	local function vecina(paso: number)
		local orden: { string } = {}
		for _, lista in { GRANDES, chicas() } do
			for _, p in lista do
				table.insert(orden, p[1])
			end
		end
		local i = table.find(orden, pestana) or 1
		ir(orden[(i - 1 + paso) % #orden + 1])
	end
	l.con(antesL1.Pressed:Connect(function()
		vecina(-1)
	end))
	l.con(despuesR1.Pressed:Connect(function()
		vecina(1)
	end))
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = botonDe[pestana]
	end
end
-- Sin decir cuál: la última que viste; con puntos por repartir, el Héroe (ahí se reparten). `cual`: qué enseñar ahí (en el Mapa, un lugar).
function Menu.abrir(a: string?, cual: string?)
	Reliquias.olvidar()
	local dato: any? = nil
	if a then
		pestana = if PESTANAS[ANTES[a] or a] then ANTES[a] or a else pestana
		-- La forja abre tu arma con sus ataques; el altar, tus poderes; el botín de antes, los cofres.
		dato = if a == "Mejoras" then "arma" elseif a == "Poderes" then "poder" elseif a == "Probabilidades" or a == "Botín" then "Cofres" elseif a == "Exclusivos" then "Exclusivos" elseif a == "Tienda" then "objetos" elseif a == "Secretos" then "secretos" else nil
	elseif num("Puntos") > 0 then
		pestana = "Heroe"
	end
	mostrar(cual or dato)
end
-- Terminó la escena de la forja: si no te has ido, la ficha enseña cuánto subió el ataque.
function Menu.gano()
	local personaje = yo.Character
	if Reliquias.esperaForja() and not abierto and personaje and Config.dentro(Config.Pueblo, personaje:GetPivot().Position) then
		pestana = "Reliquias"
		mostrar(nil)
	end
end
function Menu.alternar()
	if abierto and ayuda then
		cerrarAyuda() -- con mando, B cierra primero la ayuda
	elseif abierto and premio then
		premio.sigue()
	elseif abierto then
		Menu.cerrar()
	else
		Menu.abrir()
	end
end
function Menu.inventario(nuevas: { [string]: number }, piezas: { string })
	previas = Datos.reliquias
	Datos.reliquias = nuevas
	table.clear(Datos.equipo)
	for _, id in piezas do
		Datos.equipo[id] = true
	end
	pedirRefresco()
end
Menu.revisar = pedirRefresco -- cambió algo que no es un atributo
Idioma.alCambiar(function() -- escogió otro idioma en Ajustes: todo se vuelve a escribir
	if abierto then
		armar(nil)
	end
end)
-- Lo que salió de un cofre comprado: si el menú está abierto, el cofre se abre aquí mismo (y dice que sí). `alAbrir`: cuando ya se ve.
function Menu.premio(clave: string, repetida: boolean, alAbrir: () -> ()): boolean
	local familia = Botin.leer(clave)
	if not abierto or not raiz or not familia then
		return false
	end
	table.insert(porAbrir, { clave = clave, repetida = repetida, antes = previas[familia], alAbrir = alAbrir, visto = false })
	if not premio then
		abrirPremio()
	end
	return true
end

return Menu
