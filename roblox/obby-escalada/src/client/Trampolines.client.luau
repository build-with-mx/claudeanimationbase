-- Trampolines: cualquier parte con la etiqueta "Trampolin" lanza al jugador
-- hacia arriba. Se hace en el cliente porque cada jugador controla la
-- física de su propio personaje. La fuerza se lee del atributo "Fuerza".

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local jugador = Players.LocalPlayer
local ultimoSalto = 0

-- Lee un atributo numérico; si falta o no es número, usa `defecto`.
local function numero(valor: any, defecto: number): number
	return if type(valor) == "number" then valor else defecto
end

local function configurar(pad: Instance)
	if not pad:IsA("BasePart") then
		return
	end
	pad.Touched:Connect(function(golpe)
		local personaje = jugador.Character
		if not personaje or not golpe:IsDescendantOf(personaje) then
			return
		end
		local raiz = personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoide = personaje:FindFirstChildOfClass("Humanoid")
		if not raiz or not humanoide or humanoide.Health <= 0 then
			return
		end
		if os.clock() - ultimoSalto < 0.4 then
			return
		end
		ultimoSalto = os.clock()
		local v = raiz.AssemblyLinearVelocity
		raiz.AssemblyLinearVelocity = Vector3.new(v.X, numero(pad:GetAttribute("Fuerza"), 80), v.Z)
	end)
end

for _, pad in CollectionService:GetTagged("Trampolin") do
	configurar(pad)
end
CollectionService:GetInstanceAddedSignal("Trampolin"):Connect(configurar)
