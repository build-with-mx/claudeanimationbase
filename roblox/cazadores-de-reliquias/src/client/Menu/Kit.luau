--!strict
-- Las piezas del menú: todo en pixel art, pintado en la lámina UiPiezas (modelos/interfaz.py) y armado aquí.
--
-- Medidas: todo se escribe en «puntos de diseño». Un cuadrito de arte mide 2 puntos, y la pantalla del celular acostado, 812 × 375.
-- El menú entero se multiplica por `Kit.E` (1, 1.5, 2, 2.5…): con esos pasos cada cuadrito ocupa siempre un número entero de
-- pixeles. Por eso aquí no hay UIScale: cada medida se multiplica y se redondea.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent.Parent:WaitForChild("Dibujo"))
local Idioma = require(script.Parent.Parent:WaitForChild("Idioma"))
local Letra = require(script.Parent.Parent:WaitForChild("Letra"))
local Lamina = require(script.Parent:WaitForChild("Lamina"))

local yo = Players.LocalPlayer
local Kit = {}
Kit.E = 1 -- cuántos pixeles mide un punto de diseño (lo pone el menú al abrirse y al cambiar la ventana)

-- Colores: los mismos tonos de los iconos.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Kit.BLANCO = Color3.new(1, 1, 1)
Kit.TINTA = rgb(29, 20, 38) -- el contorno de todo
Kit.FONDO = rgb(27, 22, 48)
Kit.HUECO = rgb(36, 29, 60)
Kit.PIEDRA = rgb(152, 156, 174)
Kit.CLARO = rgb(200, 204, 214)
Kit.TENUE = rgb(138, 140, 168)
Kit.ORO = rgb(248, 203, 74)
Kit.ORO_CLARO = rgb(255, 244, 176)
Kit.TURQUESA = rgb(98, 232, 216)
Kit.VERDE = rgb(134, 216, 78)
Kit.ROJO = rgb(240, 86, 74)
Kit.MORADO = rgb(190, 130, 255)
Kit.PAPEL = rgb(236, 216, 160)
Kit.CAFE = rgb(86, 58, 40) -- tinta sobre pergamino
Kit.APAGADO = rgb(96, 92, 124)

-- Si la lámina no llega, cada pieza deja un color liso parecido.
local RESPALDO: { [string]: Color3 } = {
	Losa = Kit.FONDO, LosaLisa = rgb(36, 31, 56), Hueco = Kit.HUECO, Tarjeta = rgb(42, 35, 70), Pergamino = Kit.PAPEL, Arco = rgb(23, 18, 44),
	BotonOro = rgb(217, 143, 39), BotonPiedra = rgb(102, 106, 130), BotonVerde = rgb(60, 156, 62), BotonRojo = rgb(194, 38, 58),
	BotonTurq = rgb(31, 176, 174), BotonApagado = rgb(58, 59, 80), Pestana = rgb(52, 48, 78), PestanaElegida = rgb(74, 72, 104), Barra = rgb(16, 12, 32),
	BarraLlena = Kit.BLANCO, Repisa = rgb(111, 70, 49),
}

local function px(n: number): number
	return math.floor(n * Kit.E + 0.5)
end
Kit.px = px
local function lugar(g: GuiObject, x: number, y: number, w: number, h: number)
	g.Position = UDim2.fromOffset(px(x), px(y))
	g.Size = UDim2.fromOffset(px(x + w) - px(x), px(y + h) - px(y)) -- así dos piezas pegadas no dejan una rendija al redondear
end
Kit.lugar = lugar

-- ===== Limpieza: todo lo que hay que apagar al cerrar =====
export type Limpia = {
	con: (RBXScriptConnection) -> (),
	cada: ((dt: number, ahora: number) -> ()) -> (),
	al: (() -> ()) -> (),
	tirar: () -> (),
}
local cuadros: { [any]: { (dt: number, ahora: number) -> () } } = {} -- por cada limpieza viva, lo que se mueve en cada cuadro
local latido: RBXScriptConnection? = nil
local vivos = 0 -- conexiones y animaciones sin apagar (lo miran las pruebas)
local function revisarLatido()
	if next(cuadros) == nil then
		if latido then
			latido:Disconnect()
			latido = nil
		end
	elseif not latido then
		latido = RunService.Heartbeat:Connect(function(dt)
			local ahora = os.clock()
			for _, lista in cuadros do
				for _, f in lista do
					f(dt, ahora)
				end
			end
		end)
	end
end
function Kit.limpia(): Limpia
	local conexiones: { RBXScriptConnection } = {}
	local finales: { () -> () } = {}
	local llave = {}
	local tirada = false
	local l = {} :: Limpia
	function l.con(c: RBXScriptConnection)
		if tirada then
			c:Disconnect()
			return
		end
		vivos += 1
		table.insert(conexiones, c)
	end
	function l.cada(f: (dt: number, ahora: number) -> ())
		if tirada then
			return
		end
		local lista = cuadros[llave]
		if not lista then
			lista = {}
			cuadros[llave] = lista
		end
		vivos += 1
		table.insert(lista, f)
		revisarLatido()
	end
	function l.al(f: () -> ())
		table.insert(finales, f)
	end
	function l.tirar()
		if tirada then
			return
		end
		tirada = true
		for _, c in conexiones do
			c:Disconnect()
		end
		vivos -= #conexiones + (if cuadros[llave] then #cuadros[llave] else 0)
		cuadros[llave] = nil
		table.clear(conexiones)
		revisarLatido()
		for _, f in finales do
			f()
		end
		table.clear(finales)
	end
	return l
end
function Kit.vivos(): number
	return vivos + (if latido then 1 else 0)
end

-- ===== Lo que recibe cada pestaña para pintarse =====
export type Ctx = {
	padre: Frame, -- dónde pinta
	w: number, h: number, -- lo que mide, en puntos de diseño
	sube: number, -- lo que puede asomarse un botón sobre la orilla de arriba sin encimarse a los de la cabecera
	l: Limpia, -- se tira al cambiar de pestaña o cerrar
	dato: any?, -- con qué la abrieron (por ejemplo, qué reliquia enseñar)
	ir: (pestana: string, dato: any?) -> (),
	cerrar: () -> (),
	refrescar: () -> (), -- algo cambió: que cada sección revise si le toca repintarse
	-- Un pedazo de la pestaña que se repinta solo cuando cambia su firma (un texto con todo lo que enseña).
	seccion: (x: number, y: number, w: number, h: number, firma: () -> string, pintar: (f: Frame, l: Limpia, w: number, h: number) -> ()) -> Frame,
}
export type Pestana = { ayuda: () -> { string }, pintar: (Ctx) -> () }

-- ===== Piezas =====
function Kit.caja(padre: Instance, x: number, y: number, w: number, h: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	lugar(f, x, y, w, h)
	f.Parent = padre
	return f
end
function Kit.liso(padre: Instance, x: number, y: number, w: number, h: number, color: Color3, transp: number?): Frame
	local f = Kit.caja(padre, x, y, w, h)
	f.BackgroundColor3, f.BackgroundTransparency = color, transp or 0
	return f
end

local function lamina(): string?
	return if Imagenes.tarda("UiPiezas") then nil else Imagenes.de("UiPiezas")
end
-- Le pone a una imagen la pieza `nombre` de la lámina. Las de 9 partes se estiran sólo de en medio.
local function vestir(i: ImageLabel, nombre: string)
	local q = Lamina[nombre]
	local hoja = lamina()
	if not q or not hoja then
		i.Image = ""
		i.BackgroundColor3 = RESPALDO[nombre] or Kit.HUECO
		i.BackgroundTransparency = if RESPALDO[nombre] then 0 else 1
		return
	end
	i.Image = hoja
	i.BackgroundTransparency = 1
	i.ImageRectOffset, i.ImageRectSize = Vector2.new(q.x, q.y), Vector2.new(q.w, q.h)
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	local c = q.corte
	if c then
		i.ScaleType = Enum.ScaleType.Slice
		i.SliceCenter = Rect.new(c[1], c[2], c[3], c[4])
		i.SliceScale = Kit.E -- la lámina va al doble: un pixel suyo es un punto de diseño
	else
		i.ScaleType = Enum.ScaleType.Stretch
	end
end
Kit.vestir = vestir
local SIGNOS: { [string]: string } = { Equis = "X", Tache = "X", Duda = "?", Mas = "+", Sigue = ">", Volver = "<" } -- sin lámina, su letra
-- Una pieza de la lámina. Sin ancho ni alto, a su tamaño natural.
function Kit.pieza(padre: Instance, nombre: string, x: number, y: number, w: number?, h: number?, tinte: Color3?): ImageLabel
	local q = Lamina[nombre]
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BorderSizePixel = 0
	i.BackgroundTransparency = 1
	lugar(i, x, y, w or (if q then q.w else 16), h or (if q then q.h else 16))
	vestir(i, nombre)
	if tinte then
		i.ImageColor3 = tinte
		if i.Image == "" then
			i.BackgroundColor3 = tinte
		end
	end
	if SIGNOS[nombre] and i.Image == "" then
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font, l.Text, l.TextColor3 = Enum.Font.Arcade, SIGNOS[nombre], tinte or Kit.BLANCO
		Letra.fija(l, px(28))
		l.Size, l.Position = UDim2.fromScale(1, 1), UDim2.fromOffset(0, -px(2))
		l.Parent = i
	end
	i.Parent = padre
	return i
end
-- Baldosas que se repiten (el muro del fondo, la puerta de piedra).
function Kit.mosaico(padre: Instance, nombre: string, x: number, y: number, w: number, h: number, lado: number, respaldo: Color3): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BorderSizePixel = 0
	lugar(i, x, y, w, h)
	local id = Imagenes.de(nombre)
	i.BackgroundColor3 = respaldo
	i.BackgroundTransparency = if id then 1 else 0
	i.Image = id or ""
	i.ScaleType = Enum.ScaleType.Tile
	i.TileSize = UDim2.fromOffset(px(lado), px(lado))
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	i.Parent = padre
	return i
end

-- Un icono de la lámina de iconos (32 cuadritos de lado: a 64 puntos va a tamaño de arte; a 32, a la mitad).
-- modo: "silueta" (no es tuyo: sólo su sombra) o "apagado" (se ve qué es, pero no lo tienes).
function Kit.icono(padre: Instance, nombre: string, x: number, y: number, lado: number, modo: string?): GuiObject
	local hoja = Iconos.lamina()
	local sitio = Iconos.lugar(nombre)
	if not hoja or not sitio then -- sin dibujos: su emoji
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Text = if modo == "silueta" then "❔" else Iconos.emoji(nombre) or ""
		l.TextScaled = true
		l.Font = Enum.Font.Oswald
		l.TextColor3 = Kit.BLANCO
		lugar(l, x, y, lado, lado)
		l.Parent = padre
		return l
	end
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BackgroundTransparency = 1
	lugar(i, x, y, lado, lado)
	i.Image = hoja
	i.ImageRectSize, i.ImageRectOffset = Iconos.Lado, sitio
	local veces = lado * Kit.E / 32
	i.ResampleMode = if veces % 1 == 0 then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
	if modo == "silueta" then
		i.ImageColor3, i.ImageTransparency = Color3.new(0, 0, 0), 0.45
	elseif modo == "apagado" then
		i.ImageColor3 = rgb(84, 80, 104)
	end
	i.Parent = padre
	return i
end
-- El dibujo animado de un ataque (EstFuegoEstalla…): revienta, se queda un poco en lo mejor, se va y vuelve a empezar. `tarda`: segundos
-- después que los demás. Si todavía no llega, nada.
function Kit.estampa(l: Limpia, padre: Instance, nombre: string, x: number, y: number, lado: number, tarda: number?): ImageLabel?
	local id, info = Imagenes.de(nombre), Imagenes.estampa(nombre)
	if not id or not info then
		return nil
	end
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BackgroundTransparency = 1
	lugar(i, x, y, lado, lado)
	i.Image, i.ImageRectSize = id, Vector2.new(info.lado, info.lado)
	i.ResampleMode = if lado * Kit.E >= info.lado / 2 then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
	local nace, antes = os.clock() + (tarda or 0), -1
	i.Visible = false
	l.cada(function()
		local t = (os.clock() - nace) % 1.9 / 1.3
		-- los cuadros del medio, los que mejor se ven, duran casi el triple
		local n = if os.clock() < nace or t >= 1 then 16 else math.floor(16 * math.clamp(t + 0.1 * (math.sin((t + 0.1) * 2 * math.pi) - 0.59), 0, 0.999))
		if n ~= antes then
			antes = n
			i.Visible = n < 16
			i.ImageRectOffset = Vector2.new(n % 4, n // 4 % 4) * info.lado
		end
	end)
	i.Parent = padre
	return i
end
function Kit.gema(padre: Instance, rareza: number, x: number, y: number, lado: number, modo: string?): GuiObject
	return Kit.icono(padre, Iconos.rareza(rareza), x, y, lado, modo)
end

-- La categoría de una reliquia: la gema y, pasado su tope, cuántos pasos lleva de más. En su forma final, con una estrella. En la esquina de
-- una carta (`esquina`) el número va bajo la punta de la gema, para no pisar el marco.
function Kit.categoria(padre: Instance, familia: string, paso: number, x: number, y: number, lado: number, modo: string?, esquina: boolean?): GuiObject
	local s = Botin.de(familia, paso)
	local g = Kit.gema(padre, s.gema, x, y, lado, modo)
	if s.final then
		Kit.pieza(padre, "Estrella", x + lado - 15, y + lado - 18, nil, nil, if modo then Kit.APAGADO else nil)
	elseif s.mas > 0 then
		Kit.texto(padre, `+{s.mas}`, x + lado - (if esquina then 27 else 21), y + lado - (if esquina then 4 else 16), 22, 18, 16, if modo then Kit.TENUE else Kit.BLANCO, if esquina then "centro" else "der")
	end
	return g
end

-- ===== Letra =====
-- Títulos y números: Press Start 2P, de 16 puntos por letra: así cada pixel suyo es un cuadrito de arte. Roblox le deja mucho aire (su
-- renglón mide 1.75 letras y la letra queda más abajo del centro): para que salga de 16 hay que pedirla de 28 y subirla 9.
local function alinear(l: TextLabel, donde: string?)
	l.TextXAlignment = if donde == "der" then Enum.TextXAlignment.Right elseif donde == "centro" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
end
-- `lado`: puntos por letra, si no son 16 (24 también sale nítida).
-- (Todo texto se escribe en español y aquí sale en el idioma de quien juega: quien mida su ancho, que mida `Idioma.di(t)`.)
function Kit.arcade(padre: Instance, t: string, x: number, y: number, w: number, h: number, color: Color3?, donde: string?, lado: number?): TextLabel
	local z = lado or 16
	t = Idioma.di(t)
	local function hacer(dy: number, c: Color3, nombre: string): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = nombre
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Arcade
		Letra.fija(l, px(z * 1.75))
		l.TextColor3 = c
		l.Text = t
		alinear(l, donde)
		lugar(l, x, y + dy + (h - z) / 2 - z * 9 / 16, w, z * 1.75)
		l.Parent = padre
		return l
	end
	local sombra = hacer(z / 8, Kit.TINTA, "Sombra")
	local l = hacer(0, color or Kit.BLANCO, "Letra")
	l:GetPropertyChangedSignal("Text"):Connect(function() -- la sombra dice lo mismo
		sombra.Text = l.Text
	end)
	return l
end
Kit.mayusculas = Idioma.mayusculas
-- Lo que ocupa un texto en la letra de pixeles: 16 por letra (las que llevan acento son dos bytes, pero una sola letra).
function Kit.largo(t: string): number
	return (utf8.len(t) or #t) * 16
end
-- Un rótulo en mayúsculas de la letra de píxeles, centrado en su caja. En esa letra las mayúsculas con acento salen
-- encogidas (parecen minúsculas): aquí la letra va sin acento y la tilde se pinta encima con unos cuadritos.
local LISAS = {
	["Á"] = "A", ["É"] = "E", ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U", ["À"] = "A", ["Â"] = "A", ["Ê"] = "E", ["Ô"] = "O", ["Ã"] = "A", ["Õ"] = "O",
}
-- cada cuadrito: a cuánto de la orilla de su letra, a cuánto por encima, y qué tan ancho
local AGUDA, GRAVE = { { 8, -5, 4 }, { 6, -3, 4 } }, { { 4, -5, 4 }, { 6, -3, 4 } }
local GORRO, ONDA = { { 6, -5, 4 }, { 4, -3, 2 }, { 10, -3, 2 } }, { { 4, -5, 4 }, { 12, -5, 2 }, { 2, -3, 2 }, { 8, -3, 4 } }
local TILDES: { [string]: { { number } } } = { ["À"] = GRAVE, ["Â"] = GORRO, ["Ê"] = GORRO, ["Ô"] = GORRO, ["Ã"] = ONDA, ["Õ"] = ONDA }
function Kit.titulo(padre: Instance, t: string, x: number, y: number, w: number, color: Color3?): TextLabel
	t = Idioma.ya(Kit.mayusculas(Idioma.di(t)))
	local n = utf8.len(t) or #t
	local x0, k = x + (w - n * 16) / 2, 0
	local suyo = color or Kit.BLANCO
	for _, c in utf8.codes(t) do
		local letra = utf8.char(c)
		if LISAS[letra] then
			for _, q in TILDES[letra] or AGUDA do
				if suyo ~= Kit.TINTA then -- en letra oscura la sombra lo pegaría a la letra
					Kit.liso(padre, x0 + k * 16 + q[1], y + q[2] + 2, q[3], 2, Kit.TINTA).ZIndex = 2
				end
				Kit.liso(padre, x0 + k * 16 + q[1], y + q[2], q[3], 2, suyo).ZIndex = 3
			end
		end
		k += 1
	end
	local l = Kit.arcade(padre, (string.gsub(t, "[\195][\128-\191]", LISAS)), x, y, w, 16, color, "centro")
	return l
end
-- Oswald es angosta y deja mucho aire arriba y abajo: se pide un poco más grande de lo que mide el renglón para que se lea en el celular.
function Kit.tam(tam: number): number
	return if tam < 20 then tam + 2 else tam + 1
end
-- Texto corrido: Oswald, angosta y clara. `tam` es el alto del renglón.
function Kit.texto(padre: Instance, t: string, x: number, y: number, w: number, h: number, tam: number?, color: Color3?, donde: string?, envuelve: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Oswald
	l.TextSize = px(Kit.tam(tam or 18))
	l.TextColor3 = color or Kit.CLARO
	l.Text = Idioma.di(t)
	l.TextWrapped = envuelve == true
	l.TextTruncate = if envuelve then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
	if envuelve then
		l.TextYAlignment = Enum.TextYAlignment.Top
	end
	alinear(l, donde)
	lugar(l, x, y, w, h)
	Letra.quepa(l, px(w), px(h))
	l.Parent = padre
	return l
end
-- Los nombres del juego y los avisos empiezan con un emoji («🗿 Templo hundido»): aquí van sin él, que el dibujo ya lo dice. Un «¡» se queda.
function Kit.sinEmoji(t: string): string
	local quito = 0
	repeat
		t, quito = string.gsub(t, "^%s*[\226-\244][\128-\191]+%s*", "")
	until quito == 0
	return t
end
-- Cuántos renglones ocupa un texto de Oswald en ese ancho (a ojo: una letra mide 0.3 del renglón).
function Kit.renglones(t: string, ancho: number, tam: number): number
	t = Idioma.di(t)
	local n, por = utf8.len(t) or #t, math.max(8, math.floor(ancho / (Kit.tam(tam) * 0.3)))
	return math.max(1, math.ceil(n / por))
end

-- ===== Botones =====
-- Marco de «elegido» para el mando.
local function eleccion(b: GuiObject)
	local s = Instance.new("ImageLabel")
	s.Name = "Elegido"
	s.BackgroundTransparency = 1
	s.Position, s.Size = UDim2.fromOffset(-px(4), -px(4)), UDim2.new(1, px(8), 1, px(8))
	vestir(s, "Eleccion")
	s.ImageColor3 = Kit.ORO
	if s.Image == "" then
		s.BackgroundTransparency = 0.6
		s.BackgroundColor3 = Kit.ORO
	end
	b.SelectionImageObject = s
end
local function sonar(tono: number?)
	Dibujo.sonido("boton", nil, tono)
end
-- Un botón sin dibujo propio: lo que lleve dentro es su cara. Suena y llama a `f`.
function Kit.zona(padre: Instance, x: number, y: number, w: number, h: number, f: (() -> ())?, tono: number?): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = ""
	lugar(b, x, y, w, h)
	eleccion(b)
	if f then
		b.Activated:Connect(function()
			sonar(tono)
			f()
		end)
	end
	b.Parent = padre
	return b
end
-- Un botón de piedra con canto: al apretarlo se hunde 2 cuadritos (cambia de dibujo y baja lo que lleva encima).
-- estilo: "Oro", "Piedra", "Verde", "Rojo", "Turq" o "Apagado".
function Kit.boton(padre: Instance, estilo: string, x: number, y: number, w: number, h: number, f: (() -> ())?, tono: number?): TextButton
	local b = Kit.zona(padre, x, y, w, h, f, tono)
	b.Name = "Boton" .. estilo
	local cara = Kit.pieza(b, "Boton" .. estilo, 0, 0, w, h)
	cara.Name = "Cara"
	cara.Size = UDim2.fromScale(1, 1)
	local hundido = false
	local function hundir(si: boolean)
		if si == hundido then
			return
		end
		hundido = si
		vestir(cara, if si then "Boton" .. estilo .. "Hundido" else "Boton" .. estilo)
		local d = if si then px(4) else -px(4)
		for _, hijo in b:GetChildren() do
			if hijo ~= cara and hijo:IsA("GuiObject") then
				hijo.Position += UDim2.fromOffset(0, d)
			end
		end
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			hundir(true)
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseMovement then
			hundir(false)
		end
	end)
	return b
end
-- La cara de un botón mide 6 puntos menos que él (el canto de abajo): lo que se le escribe va centrado ahí.
function Kit.rotulo(b: TextButton, t: string, color: Color3?): TextLabel
	local w, h = b.Size.X.Offset / Kit.E, b.Size.Y.Offset / Kit.E
	return Kit.arcade(b, t, 0, (h - 6) / 2 - 9, w, 16, color, "centro")
end
function Kit.rotuloChico(b: TextButton, t: string, tam: number?, color: Color3?): TextLabel
	local w, h = b.Size.X.Offset / Kit.E, b.Size.Y.Offset / Kit.E
	local z = tam or 18
	return Kit.texto(b, t, 4, (h - 6 - z) / 2, w - 8, z, z, color or Kit.BLANCO, "centro")
end
-- Lo que cuesta algo: la moneda (y la esencia) con su número, centrados en ese ancho.
function Kit.precio(padre: Instance, x: number, y: number, w: number, monedas: number, esencias: number?, color: Color3?)
	local cosas = { { "Monedas", tostring(monedas) } }
	if esencias and esencias > 0 then
		table.insert(cosas, { "Esencia", tostring(esencias) })
	end
	local total = (#cosas - 1) * 8
	for _, c in cosas do
		total += 26 + #c[2] * 16
	end
	local cx = x + (w - total) / 2
	for _, c in cosas do
		Kit.icono(padre, c[1], cx - 4, y - 8, 32)
		Kit.arcade(padre, c[2], cx + 26, y, #c[2] * 16, 16, color)
		cx += 34 + #c[2] * 16
	end
end

-- ===== Barras y números =====
-- Una barra de avance; devuelve cómo cambiarla (0 a 1).
function Kit.barra(padre: Instance, x: number, y: number, w: number, h: number, color: Color3, f: number): (number) -> ()
	Kit.pieza(padre, "Barra", x, y, w, h)
	local lleno = Kit.pieza(padre, "BarraLlena", x, y, w, h, color)
	local function poner(v: number)
		local ancho = math.clamp(v, 0, 1) * w
		lleno.Visible = ancho >= 3
		lleno.Size = UDim2.fromOffset(px(math.max(ancho, 8)), px(h))
	end
	poner(f)
	return poner
end
-- Un número que no pasa de tantas cifras: si no cabe, en miles o millones (50000 -> «50K»).
function Kit.cifra(n: number, cifras: number?): string
	local t = tostring(n)
	if not cifras or #t <= cifras then
		return t
	end
	return if n >= 1e6 then `{n // 1e6}M` else `{n // 1000}K`
end
-- Un número que cuenta hasta su valor en vez de saltar. Devuelve cómo ponerle otro.
function Kit.contador(l: Limpia, letrero: TextLabel, inicial: number, cifras: number?): (number) -> ()
	local va, meta = inicial, inicial
	letrero.Text = Kit.cifra(inicial, cifras)
	l.cada(function(dt)
		if va ~= meta then
			local paso = math.max(1, math.abs(meta - va) * dt * 9)
			va = if math.abs(meta - va) <= paso then meta elseif meta > va then va + paso else va - paso
			letrero.Text = Kit.cifra(math.floor(va + 0.5), cifras)
		end
	end)
	return function(n: number)
		meta = n
	end
end

-- ===== Tarjetas =====
export type Tarjeta = { boton: TextButton, velo: ImageLabel, filo: ImageLabel }
-- Una tarjeta con el marco del color de su categoría. Desde el paso 4 lleva esquinas; desde el 5, un brillo que la barre.
function Kit.tarjeta(l: Limpia, padre: Instance, x: number, y: number, w: number, h: number, color: Color3?, rareza: number, f: (() -> ())?): Tarjeta
	local b = Kit.zona(padre, x, y, w, h, f)
	b.Name = "Tarjeta"
	Kit.pieza(b, "Tarjeta", 0, 0, w, h)
	local c = color or Kit.APAGADO
	local velo = Kit.pieza(b, "TarjetaVelo", 0, 0, w, h, c)
	velo.Visible = color ~= nil
	if velo.Image == "" then
		velo.BackgroundTransparency = 1
	end
	local filo = Kit.pieza(b, "TarjetaFilo", 0, 0, w, h, c)
	if filo.Image == "" then
		filo.BackgroundTransparency = 1
	end
	if color and rareza >= 4 and lamina() then
		for _, e in { { 2, 2, 0 }, { w - 20, 2, 90 }, { w - 20, h - 20, 180 }, { 2, h - 20, 270 } } do
			Kit.pieza(b, "Esquina", e[1], e[2], nil, nil, color).Rotation = e[3]
		end
	end
	if color and rareza >= 5 and lamina() then
		local ventana = Kit.caja(b, 6, 6, w - 12, h - 12)
		ventana.ClipsDescendants = true
		local luz = Kit.pieza(ventana, "Destello", -60, 0, 48, h - 12)
		luz.ImageTransparency = 0.35
		luz.Name = "Brillo"
		luz.Visible = false
		local t0 = (x * 7 + y * 3) % 40 / 10 -- no todas a la vez
		l.cada(function(_, ahora) -- la cruza cada 4 segundos
			local f = ((ahora + t0) % 4) / 0.7
			luz.Visible = f < 1
			if f < 1 then
				luz.Position = UDim2.fromOffset(px(-50 + f * (w + 50)), 0)
			end
		end)
	end
	return { boton = b, velo = velo, filo = filo }
end
function Kit.colorDe(familia: string, paso: number?): Color3?
	return if paso then Botin.de(familia, paso).color else nil
end

-- ===== Listas que se deslizan =====
function Kit.lista(padre: Instance, x: number, y: number, w: number, h: number, alto: number): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = px(6)
	s.ScrollBarImageColor3 = Kit.ORO
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.fromOffset(0, px(alto))
	s.Selectable = false
	lugar(s, x, y, w, h)
	s.Parent = padre
	return s
end

-- ===== Movimiento =====
-- Entra subiendo un poco, cada una un instante después de la anterior. No estorba: se puede tocar desde el primer momento.
function Kit.cascada(g: GuiObject, i: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local meta = g.Position
	g.Position = meta + UDim2.fromOffset(0, px(10))
	task.delay(math.min(i, 14) * 0.018, function()
		if g.Parent then
			TweenService:Create(g, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = meta }):Play()
		end
	end)
end
-- Un destello blanco sobre algo que acaba de cambiar (equipar, subir, despertar).
function Kit.destello(g: GuiObject, color: Color3?)
	if yo:GetAttribute("AjusteDestellos") == false then
		return
	end
	local f = Instance.new("Frame")
	f.Name = "Destello"
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or Kit.BLANCO
	f.BackgroundTransparency = 0.25
	f.Size, f.ZIndex = UDim2.fromScale(1, 1), 20
	f.Parent = g
	local t = TweenService:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	t.Completed:Connect(function()
		f:Destroy()
	end)
	t:Play()
end
function Kit.sonido(nombre: string, tono: number?, volumen: number?)
	Dibujo.sonido(nombre, nil, tono, volumen)
end

-- Con mando: elige esto si no hay nada elegido (o si lo elegido ya no existe).
function Kit.elegir(g: GuiObject?)
	local s = GuiService.SelectedObject
	if g and (s == nil or not s:IsDescendantOf(game)) then
		GuiService.SelectedObject = g
	end
end

return Kit
