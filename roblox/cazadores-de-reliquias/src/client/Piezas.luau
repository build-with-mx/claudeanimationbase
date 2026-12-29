--!strict
-- Piezas de la pantalla de juego (recuadros, barras, medallones y letras), todas en pixel art. Las usan la interfaz y las escenas; el menú
-- tiene las suyas en Menu/Kit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Iconos = require(Compartido:WaitForChild("Iconos"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Lamina = require(script.Parent:WaitForChild("Menu"):WaitForChild("Lamina"))
local yo = Players.LocalPlayer
ReplicatedStorage:WaitForChild("Imagenes") -- el servidor las anota antes que nada, aunque no haya ninguna

local Piezas = {}
Piezas.BLANCO = Color3.new(1, 1, 1)
Piezas.TINTA = Color3.fromRGB(29, 20, 38) -- el contorno de todo
Piezas.FONDO = Color3.fromRGB(27, 22, 48)
Piezas.PANEL = Color3.fromRGB(74, 70, 104)
Piezas.HUECO = Color3.fromRGB(44, 36, 72)
Piezas.ORO = Color3.fromRGB(248, 203, 74)
Piezas.GRIS = Color3.fromRGB(138, 140, 168)
Piezas.CLARO = Color3.fromRGB(200, 204, 214)
Piezas.VERDE = Color3.fromRGB(60, 156, 62)
Piezas.ROJO = Color3.fromRGB(194, 38, 58)
Piezas.MADERA = Color3.fromRGB(132, 82, 46)
Piezas.GANA = Color3.fromRGB(120, 236, 96) -- las flechitas de quién le gana a quién: verde, bueno para ti; roja, malo
Piezas.PIERDE = Color3.fromRGB(255, 120, 96)
Piezas.ALIADO = Color3.fromRGB(112, 238, 222) -- los de tu fiesta
-- Un cuadrito mide P medidas del lienzo de la interfaz: en el celular, dos puntos de pantalla.
local P = 3
Piezas.P = P
local NEGRO = Color3.new(0, 0, 0)

-- Lo que el servidor publica del jugador (atributos).
function Piezas.num(nombre: string): number
	local v = yo:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end
function Piezas.txt(nombre: string): string
	local v = yo:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end

-- Una pantalla completa. El orden va escrito a propósito: las que se crean desde código no traen «Sibling», y sin él un panel tapa a sus propios botones.
function Piezas.pantalla(nombre: string, orden: number, bordes: Enum.ScreenInsets): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = nombre
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = bordes
	g.DisplayOrder = orden -- los botones táctiles de Roblox van en 0
	Idioma.propio(g)
	g.Parent = yo:WaitForChild("PlayerGui")
	return g
end
function Piezas.marco(padre: Instance, tam: UDim2, pos: UDim2, color: Color3?, transp: number?): Frame
	local f = Instance.new("Frame")
	f.Size, f.Position = tam, pos
	f.BackgroundColor3 = color or Piezas.FONDO
	f.BackgroundTransparency = if color then transp or 0 else 1
	f.BorderSizePixel = 0
	f.Parent = padre
	return f
end
-- De qué color sale el nivel de un rival: en rojo si todavía es mucho para ti. `mas`: cuántos niveles te lleva.
function Piezas.tonoDeNivel(mas: number): Color3
	return if mas >= 5 then Color3.fromRGB(255, 118, 102) elseif mas >= 3 then Color3.fromRGB(255, 190, 90) else Piezas.BLANCO
end
-- ===== Letras =====
-- Renglones y explicaciones: Oswald, la misma del menú. Crece hasta llenar su caja (`tope` la detiene). El texto se escribe en español y
-- sale en el idioma de quien juega.
function Piezas.texto(padre: Instance, t: string, tam: UDim2, pos: UDim2, izquierda: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size, l.Position = tam, pos
	Idioma.pon(l, t)
	l.Font = Enum.Font.Oswald
	l.TextScaled = true
	l.TextColor3 = Piezas.BLANCO
	l.TextStrokeColor3 = Piezas.TINTA
	l.TextStrokeTransparency = 0.35
	if izquierda then
		l.TextXAlignment = Enum.TextXAlignment.Left
	end
	l.Parent = padre
	return l
end
-- Nombres y números: letra de pixeles (Press Start 2P). `em` = lo que mide de ancho cada letra. Su renglón es de 1.75 letras y la letra
-- queda más abajo del centro: por eso se pide más grande y se sube. Con acento sólo van minúsculas: en mayúsculas las encoge.
function Piezas.arcade(padre: Instance, t: string, em: number, tam: UDim2, pos: UDim2, donde: string?): TextLabel
	local l = Piezas.texto(padre, t, tam, pos - UDim2.fromOffset(0, em * 0.11))
	l.Font = Enum.Font.Arcade
	l.TextScaled, l.TextWrapped = false, false
	Letra.fija(l, em * 1.75)
	l.TextStrokeTransparency = 0
	l.TextXAlignment = if donde == "izq" then Enum.TextXAlignment.Left elseif donde == "der" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	return l
end
-- Contorno grueso para la que va sin fondo (números de daño, cofres…): `g` = lo que mide, en píxeles.
function Piezas.contorno(l: TextLabel, g: number): UIStroke
	l.TextStrokeTransparency = 1
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.LineJoinMode = Piezas.TINTA, g, Enum.LineJoinMode.Miter
	s.Parent = l
	return s
end
-- La misma letra, tan grande como quepa en su caja.
function Piezas.arcadeQueQuepa(padre: Instance, t: string, em: number, tam: UDim2, pos: UDim2, izquierda: boolean?): TextLabel
	local l = Piezas.texto(padre, t, tam, pos, izquierda)
	l.Font = Enum.Font.Arcade
	l.TextStrokeTransparency = 0
	Piezas.tope(l, em * 1.75)
	return l
end
-- Un renglón que cambia de texto: letra de pixeles si cabe a lo ancho (en un tamaño que salga nítido) y, si es largo, la de leer.
-- Todo en medidas del lienzo; `s` = su escala; `em` = lo más que puede medir cada letra (0: siempre la de leer).
local NITIDAS = { 24, 16, 12, 32 / 3, 8 } -- puntos por letra con los que cada pixel suyo cae en pixeles enteros
function Piezas.renglon(l: TextLabel, t: string, tam: UDim2, pos: UDim2, ancho: number, em: number, s: number)
	local dice = Idioma.di(t)
	local cabe = math.min(em, ancho / math.max(utf8.len(dice) or #dice, 1))
	local pixeles = cabe * s >= 7.4
	if pixeles then
		for _, q in NITIDAS do
			if q <= cabe * s * 1.03 then -- un pelo más ancho no se nota: hay orilla de sobra
				cabe = q / s
				break
			end
		end
	end
	Idioma.pon(l, t)
	l.Size = tam
	l.Position = if pixeles then pos - UDim2.fromOffset(0, cabe * 0.11) else pos
	l.Font = if pixeles then Enum.Font.Arcade else Enum.Font.Oswald
	l.TextStrokeTransparency = if pixeles then 0 else 0.35
	l.TextScaled = not pixeles
	l.TextWrapped = not pixeles -- un pelo más ancha que su caja no se parte en dos
	if pixeles then
		Letra.fija(l, cabe * 1.75)
	else
		local suyo = l:FindFirstChild("Fija") -- el que le puso la de pixeles; si trae otro, es de quien lo hizo
		if suyo and suyo:IsA("UITextSizeConstraint") then
			suyo.MaxTextSize = 100
		end
	end
end
-- Un icono de pixel art (ver Compartido/Iconos); sin la lámina, su emoji. Se cambia con `cambiar` y se atenúa con `tenue`.
function Piezas.dibujo(padre: Instance, nombre: string, emoji: string, tam: UDim2, pos: UDim2): GuiObject
	local lamina = Iconos.lamina()
	if not lamina then
		return Piezas.texto(padre, emoji, tam, pos)
	end
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size, i.Position = tam, pos
	i.ScaleType = Enum.ScaleType.Fit
	i.Image = lamina
	i.ImageRectSize = Iconos.Lado
	i.ImageRectOffset = Iconos.lugar(nombre) or Vector2.zero
	i:SetAttribute("Emoji", emoji) -- ver `mientras`
	-- En celular cada punto son varios pixeles y se ve nítido; en un monitor saldrían unos cuadritos más anchos que otros.
	i.ResampleMode = if UserInputService.TouchEnabled then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
	i.Parent = padre
	return i
end
function Piezas.cambiar(d: GuiObject, nombre: string, emoji: string)
	if d:IsA("ImageLabel") then
		d.ImageRectOffset = Iconos.lugar(nombre) or Vector2.zero
		d:SetAttribute("Emoji", emoji)
	elseif d:IsA("TextLabel") then
		d.Text = emoji
	end
end
function Piezas.tenue(d: GuiObject, transparencia: number)
	if d:IsA("ImageLabel") then
		d.ImageTransparency = transparencia
	elseif d:IsA("TextLabel") then
		d.TextTransparency = transparencia
	end
end
-- Lo que todavía no es tuyo: sólo su sombra.
function Piezas.silueta(d: GuiObject)
	if d:IsA("ImageLabel") then
		d.ImageColor3, d.ImageTransparency = Color3.new(0, 0, 0), 0.3
	end
end
-- Apagado: se alcanza a ver qué es, pero no lo tienes.
function Piezas.apagado(d: GuiObject)
	if d:IsA("ImageLabel") then
		d.ImageColor3 = Color3.fromRGB(78, 74, 84)
	end
end
function Piezas.tope(g: GuiObject, tam: number): UITextSizeConstraint
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = tam
	c.Parent = g
	return c
end

-- ===== Recuadros =====
-- Cuatro tiras de cuadritos, una por orilla de `g`: `d` cuadritos adentro, dejando libres `esquina` cuadritos en cada punta. `mas`: lo que
-- siguen hacia adentro, debajo de lo que va encima.
function Piezas.orilla(g: GuiObject, d: number, esquina: number, c: Color3, transp: number, orden: number, mas: number?): { Frame }
	local a, b, fino, grueso = esquina * P, -esquina * P * 2, d * P, P + (mas or 0)
	local r = {
		Piezas.marco(g, UDim2.new(1, b, 0, grueso), UDim2.fromOffset(a, fino), c, transp),
		Piezas.marco(g, UDim2.new(1, b, 0, grueso), UDim2.new(0, a, 1, -fino - grueso), c, transp),
		Piezas.marco(g, UDim2.new(0, grueso, 1, b), UDim2.fromOffset(fino, a), c, transp),
		Piezas.marco(g, UDim2.new(0, grueso, 1, b), UDim2.new(1, -fino - grueso, 0, a), c, transp),
	}
	for _, f in r do
		f.ZIndex = orden
	end
	return r
end
export type Panel = { filo: (Color3) -> (), fondo: (Color3, number?) -> () }
-- Un recuadro con contorno de tinta, filo de color, luz arriba y sombra abajo. Está hecho de cuadros lisos, sin imagen: nunca falta y es
-- nítido a cualquier tamaño. Va detrás de todo lo que tenga `g`. Cada capa se mete una medida debajo de la siguiente: el lienzo se achica
-- en cada pantalla y, al redondear, dos cuadros pegados podrían dejar una rendija.
function Piezas.panel(g: GuiObject, fondo: Color3, transp: number, filo: Color3): Panel
	g.BackgroundTransparency = 1
	local dentro = Piezas.marco(g, UDim2.new(1, 2 - 4 * P, 1, 2 - 4 * P), UDim2.fromOffset(2 * P - 1, 2 * P - 1), fondo, transp)
	dentro.ZIndex = 0
	Piezas.orilla(g, 0, 2, Piezas.TINTA, 0, 0, 1)
	for i = 0, 3 do -- la esquina: un cuadrito mordido
		local x, y = i % 2, math.floor(i / 2)
		Piezas.marco(g, UDim2.fromOffset(P + 1, P + 1), UDim2.new(x, P - (3 * P + 1) * x, y, P - (3 * P + 1) * y), Piezas.TINTA).ZIndex = 0
	end
	local color = Piezas.orilla(g, 1, 2, filo, 0, 0)
	local luz = Piezas.marco(dentro, UDim2.new(1, 0, 0, P + 1), UDim2.new(), Piezas.BLANCO, 0.86)
	local sombra = Piezas.marco(dentro, UDim2.new(1, 0, 0, P + 1), UDim2.new(0, 0, 1, -P - 1), NEGRO, 0.68)
	luz.ZIndex, sombra.ZIndex = 0, 0
	return {
		filo = function(c: Color3)
			for i, f in color do
				f.BackgroundColor3 = if i % 2 == 1 then c else c:Lerp(NEGRO, 0.28) -- arriba y a la izquierda le da la luz
			end
		end,
		fondo = function(c: Color3, ve: number?)
			dentro.BackgroundColor3 = c
			dentro.BackgroundTransparency = ve or transp
		end,
	}
end
-- Un botón sin nada pintado: encima lleva un panel o un medallón.
function Piezas.boton(padre: Instance, tam: UDim2, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size, b.Position = tam, pos
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.Text = ""
	b.AutoButtonColor = false
	b.Parent = padre
	return b
end

-- ===== Barras =====
export type Barra = { marco: Frame, dentro: Frame, pon: (f: number) -> (), color: (Color3) -> () }
-- Barra de vida, energía…: lo que se pierde de golpe se queda un momento en claro y luego se va. `marcas`: rayitas que la parten en tantos.
function Piezas.barra(padre: Instance, tam: UDim2, pos: UDim2, color: Color3, marcas: number?): Barra
	local g = Piezas.marco(padre, tam, pos)
	local dentro = Piezas.marco(g, UDim2.new(1, 2 - 2 * P, 1, 2 - 2 * P), UDim2.fromOffset(P - 1, P - 1), Piezas.HUECO, 0.1)
	local rastro = Piezas.marco(dentro, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 236, 190))
	local lleno = Piezas.marco(dentro, UDim2.fromScale(1, 1), UDim2.new(), color)
	Piezas.marco(lleno, UDim2.new(1, 0, 0, P + 1), UDim2.new(), Piezas.BLANCO, 0.58)
	Piezas.marco(lleno, UDim2.new(1, 0, 0, P + 1), UDim2.new(0, 0, 1, -P - 1), NEGRO, 0.7)
	for i = 1, (marcas or 1) - 1 do
		Piezas.marco(dentro, UDim2.new(0, P / 2, 1, 0), UDim2.fromScale(i / (marcas or 1), 0), Piezas.TINTA, 0.62)
	end
	Piezas.orilla(g, 0, 1, Piezas.TINTA, 0, 1) -- al final: tapa la orilla de lo de adentro
	local lleva = 1
	return {
		marco = g, dentro = dentro,
		pon = function(f: number)
			f = math.clamp(f, 0, 1)
			lleno.Size = UDim2.fromScale(f, 1)
			lleno.Visible = f > 0
			if f < lleva - 0.004 then
				TweenService:Create(rastro, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.22), { Size = lleno.Size }):Play()
			elseif f > lleva then
				rastro.Size = lleno.Size
			end
			lleva = f
		end,
		color = function(c: Color3)
			lleno.BackgroundColor3 = c
		end,
	}
end

-- ===== Medallones: los botones redondos =====
-- Dónde está cada dibujo en la lámina UiHud (modelos/interfaz.py), de 4 en 4 casillas de 64 pixeles.
local HUD: { [string]: number } = { PlatoG = 0, AroG = 1, AroG1 = 2, AroG2 = 3, TelonG = 4, PlatoC = 5, AroC = 6, TelonC = 7, Flecha = 8, Dedo = 9 }
local function sitio(i: ImageLabel, nombre: string)
	local k = HUD[nombre] or 0
	i.ImageRectOffset = Vector2.new(k % 4 * 64, math.floor(k / 4) * 64)
end
local function delHud(padre: Instance, nombre: string): ImageLabel?
	local hoja = Imagenes.de("UiHud")
	if not hoja then
		return nil
	end
	local i = Instance.new("ImageLabel")
	i.Name = nombre
	i.BackgroundTransparency = 1
	i.AnchorPoint, i.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	i.Image = hoja
	i.ImageRectSize = Vector2.new(64, 64)
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	sitio(i, nombre)
	i.Parent = padre
	return i
end
-- Una flecha que apunta hacia abajo; sin la lámina, la de la letra.
function Piezas.flecha(padre: Instance, color: Color3): GuiObject
	local i = delHud(padre, "Flecha")
	if i then
		i.ImageRectOffset += Vector2.new(20, 20) -- sólo la flecha, sin el aire de su casilla
		i.ImageRectSize = Vector2.new(24, 24)
		i.Size = UDim2.fromScale(1, 1)
		i.SizeConstraint = Enum.SizeConstraint.RelativeXX
		i.ImageColor3 = color
		return i
	end
	local l = Piezas.texto(padre, "▼", UDim2.fromScale(1, 1), UDim2.new())
	l.TextColor3 = color
	return l
end
function Piezas.pintarFlecha(g: GuiObject, color: Color3)
	if g:IsA("ImageLabel") then
		g.ImageColor3 = color
	elseif g:IsA("TextLabel") then
		g.TextColor3 = color
	end
end
-- La mano que toca (nil sin la lámina). `tam`: lo que mide, sin el aire de su casilla.
function Piezas.dedo(padre: Instance, tam: UDim2, pos: UDim2): ImageLabel?
	local i = delHud(padre, "Dedo")
	if i then
		i.ImageRectOffset += Vector2.new(16, 14)
		i.ImageRectSize = Vector2.new(28, 36)
		i.AnchorPoint = Vector2.zero
		i.Size, i.Position = tam, pos
		i.ScaleType = Enum.ScaleType.Fit
	end
	return i
end
-- Palomita verde o tache rojo (son los del menú).
function Piezas.signo(padre: Instance, bien: boolean, tam: UDim2, pos: UDim2): GuiObject
	local hoja, q = Imagenes.de("UiPiezas"), if bien then Lamina.Palomita else Lamina.Tache
	if not hoja then
		return Piezas.texto(padre, if bien then "✅" else "❌", tam, pos)
	end
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size, i.Position = tam, pos
	i.ScaleType = Enum.ScaleType.Fit
	i.Image = hoja
	i.ImageRectOffset, i.ImageRectSize = Vector2.new(q.x, q.y), Vector2.new(q.w, q.h)
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	i.Parent = padre
	return i
end
-- ===== Si las láminas tardan =====
-- Con internet muy lento se entra antes de que bajen (ver client/Carga). Lo que ya estaba puesto se ayuda mientras con un círculo liso, su emoji
-- o una letra, y se los quita en cuanto llegan.
function Piezas.mientras()
	local puestos: { GuiObject } = {}
	for _, i in yo:WaitForChild("PlayerGui"):GetDescendants() do
		if not i:IsA("ImageLabel") then
			continue
		end
		local f: GuiObject? = nil
		if i.Image == Imagenes.de("UiHud") and Imagenes.tarda("UiHud") then
			if string.sub(i.Name, 1, 5) == "Plato" then
				local plato = Piezas.marco(i, UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.05, 0.05), i.ImageColor3, i.ImageTransparency)
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.5, 0)
				c.Parent = plato
				i:GetPropertyChangedSignal("ImageColor3"):Connect(function()
					plato.BackgroundColor3 = i.ImageColor3
				end)
				i:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
					plato.BackgroundTransparency = i.ImageTransparency
				end)
				f = plato
			elseif i.Name == "Flecha" then
				local l = Piezas.texto(i, "▼", UDim2.fromScale(1, 1), UDim2.new())
				l.TextColor3 = i.ImageColor3
				f = l
			end
		elseif i.Image == Imagenes.de("Iconos") and Imagenes.tarda("Iconos") then
			local emoji = i:GetAttribute("Emoji")
			if type(emoji) == "string" then
				local l = Piezas.texto(i, emoji, UDim2.fromScale(1, 1), UDim2.new())
				l.TextTransparency = i.ImageTransparency
				i:GetAttributeChangedSignal("Emoji"):Connect(function()
					l.Text = tostring(i:GetAttribute("Emoji"))
				end)
				f = l
			end
		end
		if f then
			f.Name = "Mientras"
			table.insert(puestos, f)
		end
	end
	task.spawn(function()
		while Imagenes.tarda("UiHud") or Imagenes.tarda("Iconos") do
			task.wait(0.3)
		end
		for _, f in puestos do
			f:Destroy()
		end
	end)
end

export type Medallon = {
	chico: () -> (), -- de 22 cuadritos de ancho, en vez de 30
	plato: (color: Color3, transp: number) -> (),
	aro: (color: Color3, clavos: number, transp: number?) -> (), -- clavos: un remache por cada rework
	telon: GuiObject, -- la sombra de lo que falta para volver a usarlo
}
-- Viste un botón de medallón: el plato va detrás de lo que tenga y el aro y la sombra, encima del icono (`icono` lo pone en su lugar).
function Piezas.medallon(b: GuiObject, icono: (padre: GuiObject) -> ()): Medallon
	local plato = delHud(b, "PlatoG")
	if not plato then -- todavía sin lámina: un círculo liso
		local function redondo(g: GuiObject)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = g
		end
		redondo(b)
		local filo = Instance.new("UIStroke")
		filo.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		filo.Parent = b
		icono(b)
		local telon = Piezas.marco(b, UDim2.fromScale(1, 1), UDim2.new(), NEGRO, 0.35)
		redondo(telon)
		return {
			chico = function() end, telon = telon,
			plato = function(c: Color3, transp: number)
				b.BackgroundColor3, b.BackgroundTransparency = c, transp
			end,
			aro = function(c: Color3, clavos: number, transp: number?)
				filo.Color, filo.Thickness, filo.Transparency = c, 2 + clavos * 1.5, transp or 0
			end,
		}
	end
	icono(b)
	local telon, aro = delHud(b, "TelonG") :: ImageLabel, delHud(b, "AroG") :: ImageLabel
	telon.ImageColor3, telon.ImageTransparency = NEGRO, 0.35
	local talla = "G"
	local function medir(n: number)
		for _, i in { plato, telon, aro } do
			i.Size = UDim2.fromScale(32 / n, 32 / n)
		end
	end
	medir(30)
	return {
		chico = function()
			talla = "C"
			medir(22)
			sitio(plato, "PlatoC")
			sitio(telon, "TelonC")
			sitio(aro, "AroC")
		end,
		plato = function(c: Color3, transp: number)
			plato.ImageColor3, plato.ImageTransparency = c, transp
		end,
		aro = function(c: Color3, clavos: number, transp: number?)
			aro.ImageColor3, aro.ImageTransparency = c, transp or 0
			sitio(aro, if talla == "C" or clavos == 0 then "Aro" .. talla else `AroG{math.min(clavos, 2)}`)
		end,
		telon = telon,
	}
end

return Piezas
