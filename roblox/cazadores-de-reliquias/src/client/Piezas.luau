--!strict
-- Piezas de la pantalla (marcos, textos y botones) que comparten la interfaz, el menú y las escenas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Iconos = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Iconos"))
local yo = Players.LocalPlayer
ReplicatedStorage:WaitForChild("Imagenes") -- el servidor las anota antes que nada, aunque no haya ninguna

local Piezas = {}
Piezas.BLANCO = Color3.new(1, 1, 1)
Piezas.FONDO = Color3.fromRGB(38, 31, 28)
Piezas.PANEL = Color3.fromRGB(58, 47, 40)
Piezas.ORO = Color3.fromRGB(240, 200, 100)
Piezas.GRIS = Color3.fromRGB(95, 88, 82)
Piezas.CLARO = Color3.fromRGB(205, 195, 180)
Piezas.VERDE = Color3.fromRGB(65, 140, 80)
Piezas.ROJO = Color3.fromRGB(165, 55, 50)
local FUENTE = Enum.Font.FredokaOne

-- Lo que el servidor publica del jugador (atributos).
function Piezas.num(nombre: string): number
	local v = yo:GetAttribute(nombre)
	return if type(v) == "number" then v else 0
end
function Piezas.txt(nombre: string): string
	local v = yo:GetAttribute(nombre)
	return if type(v) == "string" then v else ""
end

-- string.upper no conoce la ñ ni los acentos.
local ALTAS = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }
function Piezas.mayusculas(t: string): string
	return (string.gsub(string.upper(t), "[\xC2-\xF4][\x80-\xBF]*", ALTAS))
end

-- Una pantalla completa. El orden va escrito a propósito: las que se crean desde código no traen «Sibling», y sin él un panel tapa a sus propios botones.
function Piezas.pantalla(nombre: string, orden: number, bordes: Enum.ScreenInsets): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = nombre
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = bordes
	g.DisplayOrder = orden -- los botones táctiles de Roblox van en 0
	g.Parent = yo:WaitForChild("PlayerGui")
	return g
end
function Piezas.redondo(g: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = g
end
function Piezas.borde(g: GuiObject, color: Color3, grosor: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = grosor
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
	return s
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
function Piezas.texto(padre: Instance, t: string, tam: UDim2, pos: UDim2, izquierda: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size, l.Position = tam, pos
	l.Text = t
	l.Font = FUENTE
	l.TextScaled = true
	l.TextColor3 = Piezas.BLANCO
	l.TextStrokeTransparency = 0.6
	if izquierda then
		l.TextXAlignment = Enum.TextXAlignment.Left
	end
	l.Parent = padre
	return l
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
	-- En celular cada punto son varios pixeles y se ve nítido; en un monitor saldrían unos cuadritos más anchos que otros.
	i.ResampleMode = if UserInputService.TouchEnabled then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
	i.Parent = padre
	return i
end
function Piezas.cambiar(d: GuiObject, nombre: string, emoji: string)
	if d:IsA("ImageLabel") then
		d.ImageRectOffset = Iconos.lugar(nombre) or Vector2.zero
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
-- Un texto con su icono delante, del alto del renglón.
function Piezas.renglon(padre: Instance, nombre: string, emoji: string, t: string, tam: UDim2, pos: UDim2): TextLabel
	local lado = tam.Y.Offset
	Piezas.dibujo(padre, nombre, emoji, UDim2.fromOffset(lado + 2, lado + 2), pos - UDim2.fromOffset(0, 1))
	return Piezas.texto(padre, t, tam - UDim2.fromOffset(lado + 7, 0), pos + UDim2.fromOffset(lado + 7, 0), true)
end
function Piezas.boton(padre: Instance, t: string, tam: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size, b.Position = tam, pos
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Text = t
	b.Font = FUENTE
	b.TextScaled = true
	b.TextColor3 = Piezas.BLANCO
	b.TextStrokeTransparency = 0.5
	b.Parent = padre
	Piezas.redondo(b, 12)
	return b
end
function Piezas.tope(g: GuiObject, tam: number): UITextSizeConstraint
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = tam
	c.Parent = g
	return c
end
function Piezas.relleno(g: GuiObject, f: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(f, 0), UDim.new(f, 0)
	p.PaddingLeft, p.PaddingRight = UDim.new(f * 0.35, 0), UDim.new(f * 0.35, 0) -- a los lados menos: así cabe letra más grande
	p.Parent = g
end
-- Barra de progreso: devuelve lo que se llena.
function Piezas.barra(padre: Instance, tam: UDim2, pos: UDim2, color: Color3, f: number): Frame
	local fondo = Piezas.marco(padre, tam, pos, Piezas.FONDO, 0.15)
	Piezas.redondo(fondo, 7)
	local r = Piezas.marco(fondo, UDim2.fromScale(math.clamp(f, 0, 1), 1), UDim2.new(), color)
	Piezas.redondo(r, 7)
	return r
end

return Piezas
