--!strict
-- La placa de los demás jugadores: su nivel, su nombre y, si está herido, su vida, en la misma letra chica que los enemigos.
-- Donde se puede pelear, una flechita dice si lo que traes en la mano le gana a lo suyo (verde, hacia arriba) o pierde.
-- La de Roblox no dice el nivel ni es de pixel art: se apaga. Detrás de un muro no se ve (nadie delata a quien se esconde).
-- La de un compañero de tu fiesta es turquesa, trae siempre su vida y se ve de lejos y a través de los muros: para encontrarse.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local yo = Players.LocalPlayer
local LETRA = (if UserInputService.TouchEnabled then 13 else 15) + math.min(4, math.round(Letra.mas())) -- quien las agrandó en Roblox, también aquí
local LEJOS, LEJISIMOS = 90, 600 -- studs; el segundo, los de tu fiesta
local ROJO, VERDE = Color3.fromRGB(226, 44, 60), Color3.fromRGB(104, 214, 92)

type Placa = { cuerpo: Model, cartel: BillboardGui, letra: TextLabel, fondo: Frame, barra: Frame, lado: Frame, punta: GuiObject }
local placas: { [Player]: Placa } = {}

local Rivales = {}

local function hacer(cuerpo: Model, cabeza: BasePart, h: Humanoid): Placa
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local g = Instance.new("BillboardGui")
	Idioma.propio(g)
	g.Name = "PlacaDeJugador"
	g.Size = UDim2.fromOffset(170, LETRA + 9)
	g.StudsOffsetWorldSpace = Vector3.new(0, cabeza.Size.Y / 2 + 0.5, 0)
	g.StudsOffset = Vector3.new(0, 0, 1.5) -- un paso hacia ti: que no la tape su casco
	g.SizeOffset = Vector2.new(0, 0.5) -- su orilla de abajo queda sobre la cabeza, de cerca y de lejos
	g.MaxDistance = LEJOS
	g.LightInfluence = 0
	g.Adornee = cabeza
	local letra = Piezas.texto(g, "", UDim2.new(1, 0, 0, LETRA + 1), UDim2.new())
	letra.TextScaled = false
	Letra.fija(letra, LETRA)
	Piezas.contorno(letra, 1.5) -- en la zona roja, un nombre rojo sin orilla se pierde contra el cielo
	local fondo = Piezas.marco(g, UDim2.fromOffset(48, 5), UDim2.new(0.5, -24, 0, LETRA + 3), Piezas.HUECO)
	fondo.Visible = false
	local borde = Instance.new("UIStroke") -- un contorno de un cuadrito, sin redondear
	borde.Color, borde.Thickness, borde.LineJoinMode = Piezas.TINTA, 1.5, Enum.LineJoinMode.Miter
	borde.Parent = fondo
	local barra = Piezas.marco(fondo, UDim2.fromScale(1, 1), UDim2.new(), ROJO)
	Piezas.marco(barra, UDim2.new(1, 0, 0, 2), UDim2.new(), Color3.new(1, 1, 1), 0.6)
	local lado = Piezas.marco(g, UDim2.fromOffset(11, 11), UDim2.new(), Piezas.BLANCO, 1)
	lado.Visible = false
	local punta = Piezas.flecha(lado, Piezas.VERDE)
	g.Parent = cabeza
	return { cuerpo = cuerpo, cartel = g, letra = letra, fondo = fondo, barra = barra, lado = lado, punta = punta }
end

-- Más de 1: lo que traes en la mano le gana a lo suyo. Las armas miran su arma; los poderes, su poder (como en Combate.golpear).
local function ventaja(j: Player): number
	local modo = yo:GetAttribute("Modo")
	local mia = yo:GetAttribute(if modo == "poder" then "Poder" else "Arma")
	local suya = j:GetAttribute(if modo == "poder" then "Poder" else "Arma")
	if type(mia) ~= "string" or type(suya) ~= "string" then
		return 1
	end
	return Habilidades.ventaja(string.split(mia, "|")[1], string.split(suya, "|")[1])
end

local function mirar()
	for j, p in placas do
		if j.Parent == nil or j.Character ~= p.cuerpo then
			p.cartel:Destroy()
			placas[j] = nil
		end
	end
	local mio = yo:GetAttribute("Nivel")
	for _, j in Players:GetPlayers() do
		local cuerpo = if j ~= yo then j.Character else nil
		local h = if cuerpo then cuerpo:FindFirstChildOfClass("Humanoid") else nil
		local cabeza = if cuerpo then cuerpo:FindFirstChild("Head") else nil
		if cuerpo and h and cabeza and cabeza:IsA("BasePart") then
			local p = placas[j] or hacer(cuerpo, cabeza, h)
			placas[j] = p
			local nivel = j:GetAttribute("Nivel")
			local texto = if type(nivel) == "number" then `{Idioma.di("Nv")} {nivel} · {j.DisplayName}` else j.DisplayName -- su nombre, tal cual
			p.letra.Text = texto
			p.cartel.Enabled = h.Health > 0
			local aliado = Config.juntos(yo, j)
			p.cartel.AlwaysOnTop, p.cartel.MaxDistance = aliado, if aliado then LEJISIMOS else LEJOS
			-- sólo donde se puede pelear importa si es mucho para ti
			local pelea = j:GetAttribute("Expuesto") == true and yo:GetAttribute("Expuesto") == true and not Config.enPaz(yo, j)
			p.letra.TextColor3 = if aliado then Piezas.ALIADO elseif pelea and type(nivel) == "number" and type(mio) == "number" then Piezas.tonoDeNivel(nivel - mio) else Piezas.BLANCO
			local v = if pelea then ventaja(j) else 1
			p.lado.Visible = v ~= 1
			if v ~= 1 then
				local ancho = p.letra.TextBounds.X
				if ancho < 1 then -- todavía sin dibujarse
					ancho = (utf8.len(texto) or #texto) * LETRA * 0.25
				end
				p.lado.Position = UDim2.new(0.5, ancho / 2 + 5, 0, 2) -- pegada a su nombre
				p.punta.Rotation = if v > 1 then 180 else 0
				Piezas.pintarFlecha(p.punta, if v > 1 then Piezas.GANA else Piezas.PIERDE)
			end
			local parte = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
			p.fondo.Visible = parte > 0 and (aliado or parte < 0.995)
			p.barra.BackgroundColor3 = if aliado then VERDE else ROJO
			p.barra.Size = UDim2.fromScale(parte, 1)
		end
	end
end

function Rivales.iniciar()
	Firme.cada(0.15, mirar)
end

return Rivales
