--!strict
-- El escenario reacciona: cuando su jefe baja de media vida, las piezas marcadas (Obra.furia) cambian de color y brillan más.
-- Si el jefe cae o vuelve a empezar, el lugar se calma.
local TweenService = game:GetService("TweenService")

local Lugares = {}
type Original = { de: Instance, antes: { [string]: any }, furia: { [string]: any } }
local activas: { [string]: { Original } } = {}

local function pasar(de: Instance, a: { [string]: any })
	TweenService:Create(de, TweenInfo.new(1.2, Enum.EasingStyle.Sine), a):Play()
end

function Lugares.furia(jefe: string, enojado: boolean)
	local lista = activas[jefe]
	if (lista ~= nil) == enojado then
		return
	end
	if lista then
		activas[jefe] = nil
		for _, x in lista do
			pasar(x.de, x.antes)
		end
		return
	end
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then
		return
	end
	local nueva: { Original } = {}
	for _, p in mapa:GetChildren() do
		local color = p:GetAttribute("Furia_" .. jefe)
		if p:IsA("BasePart") and typeof(color) == "Color3" then
			table.insert(nueva, { de = p, antes = { Color = p.Color }, furia = { Color = color } })
			for _, x in p:GetChildren() do
				if x:IsA("Light") then
					table.insert(nueva, { de = x, antes = { Color = x.Color, Brightness = x.Brightness }, furia = { Color = color, Brightness = x.Brightness * 1.6 } })
				elseif x:IsA("Fire") then
					table.insert(nueva, { de = x, antes = { Color = x.Color, SecondaryColor = x.SecondaryColor }, furia = { Color = color, SecondaryColor = color:Lerp(Color3.new(1, 1, 1), 0.35) } })
				end
			end
		end
	end
	activas[jefe] = nueva
	for _, x in nueva do
		pasar(x.de, x.furia)
	end
end

return Lugares
