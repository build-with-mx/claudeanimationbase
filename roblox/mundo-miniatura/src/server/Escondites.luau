--!strict
-- Nidos de pelusa: escondites que cada jugador construye (máximo 3).
-- Aquí sólo se dibujan y se consultan; las posiciones viven en la partida guardada.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Config"))

local Escondites = {}

local carpeta = Instance.new("Folder")
carpeta.Name = "Escondites"
carpeta.Parent = workspace

local GRIS = Color3.fromRGB(190, 190, 200)

local function modelo(duenio: Player, pos: Vector3, indice: number): Model
	local m = Instance.new("Model")
	m.Name = "Nido_" .. duenio.UserId .. "_" .. indice
	local azar = Random.new(duenio.UserId + indice)
	-- anillo de bolas de pelusa alrededor de una base blanda
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(1, 16, 16)
	base.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	base.Color = Color3.fromRGB(215, 210, 200)
	base.Material = Enum.Material.Fabric
	base.Parent = m
	m.PrimaryPart = base
	for i = 0, 9 do
		if i ~= 0 then -- deja una entrada
			local a = i / 10 * math.pi * 2
			local r = azar:NextNumber(4, 5.5)
			local bola = Instance.new("Part")
			bola.Name = "Pelusa"
			bola.Anchored = true
			bola.Shape = Enum.PartType.Ball
			bola.Size = Vector3.new(r, r, r)
			bola.Position = pos + Vector3.new(math.cos(a) * 7, r / 2, math.sin(a) * 7)
			bola.Color = GRIS
			bola.Material = Enum.Material.Fabric
			bola.Parent = m
		end
	end
	local cartel = Instance.new("BillboardGui")
	cartel.Size = UDim2.fromOffset(160, 40)
	cartel.StudsOffset = Vector3.new(0, 7, 0)
	cartel.MaxDistance = 90
	cartel.Parent = base
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Text = "🪺 " .. duenio.DisplayName
	texto.TextScaled = true
	texto.Font = Enum.Font.FredokaOne
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.TextStrokeTransparency = 0.3
	texto.Parent = cartel
	m.Parent = carpeta
	return m
end

local modelos: { [Player]: { Model } } = {}

function Escondites.dibujar(duenio: Player, posiciones: { { number } })
	Escondites.borrar(duenio)
	local lista = {}
	for i, p in posiciones do
		table.insert(lista, modelo(duenio, Vector3.new(p[1], p[2], p[3]), i))
	end
	modelos[duenio] = lista
end

function Escondites.borrar(duenio: Player)
	local lista = modelos[duenio]
	if lista then
		for _, m in lista do
			m:Destroy()
		end
	end
	modelos[duenio] = nil
end

function Escondites.cerca(posiciones: { { number } }, pos: Vector3): boolean
	for _, p in posiciones do
		if (Vector3.new(p[1], p[2], p[3]) - pos).Magnitude <= Config.Escondites.RadioDescanso then
			return true
		end
	end
	return false
end

-- Busca suelo bajo el jugador. Devuelve la posición del nido o un motivo para no construir.
function Escondites.lugarValido(personaje: Model, mapa: Folder): (Vector3?, string?)
	local raiz = personaje:FindFirstChild("HumanoidRootPart")
	if not (raiz and raiz:IsA("BasePart")) then
		return nil, "No se puede construir ahora"
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { mapa }
	local golpe = workspace:Raycast(raiz.Position, Vector3.new(0, -12, 0), params)
	if not golpe or golpe.Normal.Y < 0.8 then
		return nil, "Necesitas suelo plano para el nido"
	end
	local c = Config.ZonaSegura.Centro
	local plano = Vector3.new(golpe.Position.X - c.X, 0, golpe.Position.Z - c.Z)
	if Config.enZonaSegura(golpe.Position) or plano.Magnitude < Config.Escondites.DistanciaMinimaCampamento then
		return nil, "El campamento ya es seguro: construye el nido afuera"
	end
	return golpe.Position, nil
end

return Escondites
