--!strict
-- Crea las herramientas (Tools) que el jugador lleva en la barra 1-4.
-- El ataque no usa Tool.Activated: lo manda la acción "Atacar" (clic / botón ⚔️) y el servidor decide.
local Herramientas = {}

local function pieza(nombre: string, tamano: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tamano
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.Massless = true
	return p
end

local function soldar(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

function Herramientas.crear(id: string): Tool?
	local tool = Instance.new("Tool")
	tool.Name = id
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("Receta", id)
	-- mango a lo largo de Z; la mano lo agarra cerca de un extremo (como la espada clásica)
	tool.Grip = CFrame.new(0, 0, -1.5, 0, 0, 1, 1, 0, 0, 0, 1, 0)

	if id == "Espada" then
		tool.ToolTip = "Espada de clip"
		local mango = pieza("Handle", Vector3.new(0.35, 0.6, 4.5), Color3.fromRGB(200, 210, 225), Enum.Material.Metal)
		mango.Parent = tool
	elseif id == "Martillo" then
		tool.ToolTip = "Martillo de botón"
		local mango = pieza("Handle", Vector3.new(0.5, 0.5, 4), Color3.fromRGB(200, 210, 225), Enum.Material.Metal)
		mango.Parent = tool
		local cabeza = pieza("Cabeza", Vector3.new(0.9, 2.6, 2.6), Color3.fromRGB(230, 90, 90), Enum.Material.SmoothPlastic)
		cabeza.Shape = Enum.PartType.Cylinder
		cabeza.CFrame = mango.CFrame * CFrame.new(0, 0, 1.8) * CFrame.Angles(0, math.rad(90), 0)
		cabeza.Parent = tool
		soldar(mango, cabeza)
	elseif id == "Vendas" then
		tool.ToolTip = "Vendas de pelusa (cura)"
		tool.Grip = CFrame.new()
		local mango = pieza("Handle", Vector3.new(1, 1, 1), Color3.fromRGB(240, 240, 245), Enum.Material.Fabric)
		mango.Parent = tool
	else
		tool:Destroy()
		return nil
	end
	return tool
end

return Herramientas
