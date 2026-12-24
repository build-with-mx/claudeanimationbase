--!strict
-- El escenario reacciona: cuando su jefe baja de media vida, las piezas marcadas (Obra.furia) cambian de color y brillan más.
-- Si el jefe cae o vuelve a empezar, el lugar se calma.
local TweenService = game:GetService("TweenService")

local Lugares = {}
local Imagenes = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Imagenes"))
type Cambio = { de: Instance, antes: { [string]: any }, furia: { [string]: any } }
local lugares: { [string]: { Cambio } } = {} -- se apunta una sola vez cómo es cada lugar en calma
local enojados: { [string]: boolean } = {}

local function apuntar(jefe: string, mapa: Instance): { Cambio }
	local lista: { Cambio } = {}
	for _, p in mapa:GetChildren() do
		local color = p:GetAttribute("Furia_" .. jefe)
		if p:IsA("BasePart") and typeof(color) == "Color3" then
			table.insert(lista, { de = p, antes = { Color = p.Color }, furia = { Color = color } })
			for _, x in p:GetDescendants() do -- el fuego cuelga de un Attachment
				if x:IsA("Light") then
					table.insert(lista, { de = x, antes = { Color = x.Color, Brightness = x.Brightness }, furia = { Color = color, Brightness = x.Brightness * 1.6 } })
				elseif x:IsA("ParticleEmitter") and x:GetAttribute("Tono") then
					table.insert(lista, { de = x, antes = { Tono = x:GetAttribute("Tono") }, furia = { Tono = color } })
				elseif x:IsA("ParticleEmitter") and x.LightEmission > 0.4 then -- brasas y chispas (el humo no cambia)
					table.insert(lista, { de = x, antes = { Color = x.Color }, furia = { Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.6), color) } })
				elseif x:IsA("Fire") then
					table.insert(lista, { de = x, antes = { Color = x.Color, SecondaryColor = x.SecondaryColor }, furia = { Color = color, SecondaryColor = color:Lerp(Color3.new(1, 1, 1), 0.35) } })
				end
			end
		end
	end
	return lista
end

function Lugares.furia(jefe: string, enojado: boolean)
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa or (enojados[jefe] or false) == enojado then
		return
	end
	enojados[jefe] = enojado
	local lista = lugares[jefe] or apuntar(jefe, mapa)
	lugares[jefe] = lista
	for _, x in lista do
		local meta = if enojado then x.furia else x.antes
		if x.de:IsA("ParticleEmitter") then -- las llamas cambian de golpe: su color no se puede animar
			if meta.Tono then
				Imagenes.tono(x.de, meta.Tono)
			else
				x.de.Color = meta.Color
			end
		else
			TweenService:Create(x.de, TweenInfo.new(1.2, Enum.EasingStyle.Sine), meta):Play()
		end
	end
end

return Lugares
