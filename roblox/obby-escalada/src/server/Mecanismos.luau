-- Comportamientos activados por etiquetas (tags de CollectionService).
-- Funcionan con las partes que crea el generador y también con cualquier
-- parte que tú etiquetes a mano en Studio (pestaña "Tags" en Propiedades):
--
--   Mortal      mata al tocarla
--   Desaparece  se desvanece al pisarla y vuelve a los pocos segundos
--   Movil       plataforma con PrismaticConstraint que va y viene
--   Giratorio   barra con HingeConstraint (aquí solo se fija su dueño de red)
--
-- "Trampolin" se maneja en el cliente (scripts de StarterPlayerScripts).

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Mecanismos = {}

-- Lee un atributo numérico; si falta o no es número, usa `defecto`.
local function numero(valor: any, defecto: number): number
	return if type(valor) == "number" then valor else defecto
end

-- Si `parte` pertenece a un personaje vivo, devuelve su modelo y su Humanoid.
function Mecanismos.personajeDesdeParte(parte: BasePart): (Model?, Humanoid?)
	local modelo = parte:FindFirstAncestorOfClass("Model")
	if not modelo then
		return nil, nil
	end
	local humanoide = modelo:FindFirstChildOfClass("Humanoid")
	if not humanoide or humanoide.Health <= 0 then
		return nil, nil
	end
	return modelo, humanoide
end

local function alEtiquetar(tag: string, fn: (BasePart) -> ())
	local function intentar(inst: Instance)
		if inst:IsA("BasePart") then
			task.spawn(fn, inst)
		end
	end
	for _, inst in CollectionService:GetTagged(tag) do
		intentar(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(intentar)
end

-- El servidor controla la física de lo que se mueve: así nadie hace trampa
-- y todos los jugadores lo ven igual.
local function servidorEsDueno(parte: BasePart)
	pcall(function()
		parte:SetNetworkOwner(nil)
	end)
end

local function mortal(parte: BasePart)
	parte.Touched:Connect(function(golpe)
		local _, humanoide = Mecanismos.personajeDesdeParte(golpe)
		if humanoide then
			humanoide.Health = 0
		end
	end)
end

local function desaparece(parte: BasePart)
	local ocupada = false
	local transparenciaOriginal = parte.Transparency
	parte.Touched:Connect(function(golpe)
		if ocupada or not Mecanismos.personajeDesdeParte(golpe) then
			return
		end
		ocupada = true
		local fundido = TweenService:Create(parte, TweenInfo.new(0.6), { Transparency = 0.85 })
		fundido:Play()
		fundido.Completed:Wait()
		parte.CanCollide = false
		parte.Transparency = 1
		task.wait(numero(parte:GetAttribute("TiempoFuera"), 2.5))
		parte.CanCollide = true
		parte.Transparency = transparenciaOriginal
		ocupada = false
	end)
end

local function movil(parte: BasePart)
	local riel = parte:FindFirstChildWhichIsA("PrismaticConstraint")
	if not riel then
		warn("Movil sin PrismaticConstraint:", parte:GetFullName())
		return
	end
	servidorEsDueno(parte)
	local amplitud = numero(parte:GetAttribute("Amplitud"), 5)
	local periodo = numero(parte:GetAttribute("Periodo"), 3)
	-- Recorre la distancia en el 75% del periodo y espera el resto en la orilla.
	riel.Speed = (2 * amplitud) / (periodo * 0.75)
	local destino = -amplitud
	while parte.Parent do
		riel.TargetPosition = destino
		task.wait(periodo)
		destino = -destino
	end
end

function Mecanismos.iniciar()
	alEtiquetar("Mortal", mortal)
	alEtiquetar("Desaparece", desaparece)
	alEtiquetar("Movil", movil)
	alEtiquetar("Giratorio", servidorEsDueno)
end

return Mecanismos
