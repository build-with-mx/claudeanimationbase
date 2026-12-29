--!strict
-- El dedo que enseña dónde tocar la primera vez: sacar el poder, repartir un punto, evolucionar y hacer el primer rework. Va adentro del
-- botón que toca (así se mueve, se esconde y se borra con él), con un marco que late; al tocarlo se pasa al siguiente. Sólo sale en la misión
-- que lo enseña y cuando ya se puede hacer.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Rumbo = require(Compartido:WaitForChild("Rumbo"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Kit = require(script.Parent:WaitForChild("Menu"):WaitForChild("Kit"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Reliquias = require(script.Parent:WaitForChild("Menu"):WaitForChild("Reliquias"))
local txt, num = Interfaz.txt, Interfaz.num

local yo = Players.LocalPlayer
local Senal = {}
local TURQUESA = Color3.fromRGB(98, 232, 216)
local CASILLA, HUECO, ANGOSTA = 60, 5, 1024 -- la barra de Roblox: lo que mide cada casilla, lo que las separa y con cuánta pantalla enseña más de 3

-- El botón del menú que se llama así, si se ve.
local function boton(nombre: string): GuiObject?
	local menu = yo:WaitForChild("PlayerGui"):FindFirstChild("Menu")
	local b = if menu then menu:FindFirstChild(nombre, true) else nil
	return if b and b:IsA("GuiObject") then b else nil
end
-- ¿Ya abrió esa pestaña? Si no, su botón.
local function pestana(cual: string): GuiObject?
	return if Menu.viendo() == cual then nil else boton(cual)
end

-- El siguiente paso de lo que enseña cada misión.
local function repartir(): GuiObject?
	if num("Puntos") <= 0 then
		return nil
	elseif not Menu.abierto() then
		return Interfaz.botones.menu
	end
	return pestana("Heroe") or boton("Mas" .. Config.Atributos[1])
end
local function forjar(que: string): GuiObject?
	local c = yo.Character
	if not Menu.abierto() or not c or not Config.dentro(Config.Pueblo, c:GetPivot().Position) then
		return nil -- a la forja lleva la flecha
	end
	local f = Rumbo.forja(Interfaz.quien(), que)
	if not f or not f.listo then
		return nil
	end
	local otra = pestana("Reliquias")
	if otra then
		return otra
	end
	local familia, abierto = Reliquias.viendo()
	if familia ~= f.familia then
		return boton("Tarjeta_" .. f.familia) or (if abierto then boton("Volver") else nil) or boton("Seccion_" .. Habilidades.Familias[f.familia].tipo)
	end
	if que == "evolucionar" then
		return boton(if abierto == Reliquias.EVOLUCION then "Principal" else "Evolucion")
	end
	return boton(if abierto == nil then "Rework" elseif abierto == 1 then "Principal" else "Ataque1")
end

local puesta: { marco: Frame, en: GuiObject, orden: number, mano: GuiObject? }? = nil
local function quitar()
	local p = puesta
	if p then
		puesta = nil
		p.en.ZIndex = p.orden
		p.marco:Destroy()
	end
end
local function poner(b: GuiObject)
	local marco = Piezas.marco(b, UDim2.fromScale(1, 1), UDim2.new())
	marco.Name, marco.ZIndex = "Senal", 60
	local filo = Instance.new("ImageLabel")
	filo.Name, filo.BackgroundTransparency = "Late", 1
	filo.Position, filo.Size = UDim2.fromOffset(-4, -4), UDim2.new(1, 8, 1, 8)
	Kit.vestir(filo, "Eleccion")
	filo.ImageColor3 = TURQUESA
	filo.Parent = marco
	puesta = { marco = marco, en = b, orden = b.ZIndex, mano = Piezas.dedo(marco, UDim2.fromOffset(35, 45), UDim2.new(0.5, -13, 0.5, 0)) }
	b.ZIndex += 30 -- que lo de junto no le tape la mano
end

-- Tu poder está en la segunda casilla de la barra de Roblox: ahí no se puede dibujar, así que la mano la señala desde arriba.
local arriba = Piezas.pantalla("Senal", 7, Enum.ScreenInsets.None)
arriba.Enabled = false
local mano = Piezas.dedo(arriba, UDim2.fromOffset(42, 54), UDim2.new())
if mano then
	mano.Rotation = 180
end
local function enLaBarra(): boolean
	local que = txt("Encargo")
	if que ~= "cambiar" and que ~= "usar" or txt("Trabajo") ~= "" or txt("Modo") == "poder" or txt("Poder") == "" or not Interfaz.gui.Enabled or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		return false
	end
	local c = yo.Character
	return c ~= nil and (que == "cambiar" or Config.dentro(Config.Ruinas, c:GetPivot().Position))
end
local function acomodar(sube: number)
	local cam, cosas = workspace.CurrentCamera, 0
	for _, donde in { yo:FindFirstChildOfClass("Backpack"), yo.Character } :: { Instance } do
		for _, x in donde:GetChildren() do
			cosas += if x:IsA("Tool") then 1 else 0
		end
	end
	if cam and mano then
		local v = cam.ViewportSize
		local caben = math.clamp(cosas, 2, if UserInputService.TouchEnabled and v.X < ANGOSTA then 3 else 10)
		mano.Position = UDim2.fromOffset(v.X / 2 + (2 - (caben + 1) / 2) * (CASILLA + HUECO) - 26, v.Y - CASILLA - HUECO - 56 - sube)
	end
end

local function revisar()
	local que = txt("Encargo")
	local b: GuiObject? = nil
	if txt("Trabajo") == "" and yo:GetAttribute("MisionLista") ~= true then
		b = if que == "punto" then repartir() elseif que == "evolucionar" or que == "rework" then forjar(que) else nil
	end
	local p = puesta
	if p and (p.en ~= b or not p.marco:IsDescendantOf(yo)) then
		quitar()
		p = nil
	end
	if b and not p then
		poner(b)
	end
	arriba.Enabled = enLaBarra()
	Interfaz.senalan = arriba.Enabled and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
function Senal.iniciar()
	local toca = 0
	RunService.Heartbeat:Connect(function()
		local ahora = os.clock()
		if ahora > toca then
			toca = ahora + 0.15
			revisar()
		end
		local p, brinca = puesta, if GuiService.ReducedMotionEnabled then 0 else math.floor(math.abs(math.sin(ahora * 4.6)) * 3 + 0.5) * 3
		if p then
			if p.mano then
				p.mano.Position = UDim2.new(0.5, -13, 0.5, brinca)
			end
			local filo = p.marco:FindFirstChild("Late")
			if filo and filo:IsA("ImageLabel") then
				filo.ImageTransparency = brinca / 14
			end
		end
		if arriba.Enabled then
			acomodar(brinca)
		end
	end)
end

return Senal
