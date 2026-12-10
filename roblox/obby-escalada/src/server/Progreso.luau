-- Progreso de cada jugador: etapa actual, victorias, tiempo de carrera,
-- checkpoints, reaparición y guardado en DataStore.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("ObbyCompartido"):WaitForChild("Config"))
local Mecanismos = require(script.Parent:WaitForChild("Mecanismos"))
local GeneradorMapa = require(script.Parent:WaitForChild("GeneradorMapa"))

local Progreso = {}

-- Lee un atributo numérico; si falta o no es número, usa `defecto`.
local function numero(valor: any, defecto: number): number
	return if type(valor) == "number" then valor else defecto
end

local almacen: DataStore? = nil
if Config.GuardarProgreso then
	local ok, resultado = pcall(function()
		return DataStoreService:GetDataStore(Config.NombreDataStore)
	end)
	if ok then
		almacen = resultado
	else
		warn("No se pudo abrir el DataStore (¿juego sin publicar o sin acceso a API?):", resultado)
	end
end

local function clave(jugador: Player): string
	return "jugador_" .. jugador.UserId
end

local function cargar(jugador: Player): { etapa: number, victorias: number }?
	if not almacen then
		return nil
	end
	local ok, datos = pcall(function()
		return almacen:GetAsync(clave(jugador))
	end)
	if ok and type(datos) == "table" then
		return datos
	end
	return nil
end

local function guardar(jugador: Player)
	local stats = jugador:FindFirstChild("leaderstats")
	if not almacen or not stats then
		return
	end
	local etapa = stats:FindFirstChild("Etapa") :: IntValue
	local victorias = stats:FindFirstChild("Victorias") :: IntValue
	local datos = { etapa = etapa.Value, victorias = victorias.Value }
	local ok, err = pcall(function()
		almacen:SetAsync(clave(jugador), datos)
	end)
	if not ok then
		warn("No se pudo guardar a", jugador.Name, err)
	end
end

local function empezarCarrera(jugador: Player)
	jugador:SetAttribute("Inicio", workspace:GetServerTimeNow())
	jugador:SetAttribute("Ganado", false)
	jugador:SetAttribute("TiempoFinal", nil)
end

function Progreso.iniciar(mapa: GeneradorMapa.Mapa)
	Players.RespawnTime = Config.TiempoReaparicion

	local eventos = Instance.new("Folder")
	eventos.Name = "ObbyEventos"
	local nuevaEtapa = Instance.new("RemoteEvent")
	nuevaEtapa.Name = "NuevaEtapa" -- servidor -> cliente: llegaste a un checkpoint nuevo
	nuevaEtapa.Parent = eventos
	local reiniciar = Instance.new("RemoteEvent")
	reiniciar.Name = "Reiniciar" -- cliente -> servidor: volver a empezar desde la etapa 1
	reiniciar.Parent = eventos
	eventos.Parent = ReplicatedStorage

	local function etapaDe(jugador: Player): IntValue?
		local stats = jugador:FindFirstChild("leaderstats")
		return stats and stats:FindFirstChild("Etapa") :: IntValue?
	end

	local function llevarAlCheckpoint(jugador: Player, personaje: Model)
		local raiz = personaje:WaitForChild("HumanoidRootPart", 10)
		local etapa = etapaDe(jugador)
		if not raiz or not etapa then
			return
		end
		task.wait() -- deja que Roblox termine de colocar al personaje
		local cp = mapa.checkpoints[etapa.Value] or mapa.checkpoints[1]
		personaje:PivotTo(cp.CFrame * CFrame.new(0, 4, 0))
	end

	local function alEntrar(jugador: Player)
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats" -- este nombre hace que salga en la tabla de jugadores
		local etapa = Instance.new("IntValue")
		etapa.Name = "Etapa"
		etapa.Value = 1
		etapa.Parent = stats
		local victorias = Instance.new("IntValue")
		victorias.Name = "Victorias"
		victorias.Parent = stats
		stats.Parent = jugador
		empezarCarrera(jugador)

		jugador.CharacterAdded:Connect(function(personaje)
			llevarAlCheckpoint(jugador, personaje)
		end)

		local datos = cargar(jugador)
		if datos and jugador.Parent then
			etapa.Value = math.clamp(tonumber(datos.etapa) or 1, 1, mapa.total)
			victorias.Value = tonumber(datos.victorias) or 0
		end
		-- Si el personaje apareció antes de que conectáramos CharacterAdded
		-- (o antes de cargar los datos), lo llevamos a su checkpoint ahora.
		if jugador.Character then
			llevarAlCheckpoint(jugador, jugador.Character)
		end
	end

	for numero, cp in mapa.checkpoints do
		cp.Touched:Connect(function(golpe)
			local personaje = Mecanismos.personajeDesdeParte(golpe)
			local jugador = personaje and Players:GetPlayerFromCharacter(personaje)
			local etapa = jugador and etapaDe(jugador)
			if etapa and numero > etapa.Value then
				etapa.Value = numero
				nuevaEtapa:FireClient(jugador, numero)
			end
		end)
	end

	mapa.meta.Touched:Connect(function(golpe)
		local personaje = Mecanismos.personajeDesdeParte(golpe)
		local jugador = personaje and Players:GetPlayerFromCharacter(personaje)
		local etapa = jugador and etapaDe(jugador)
		if not etapa or etapa.Value < mapa.total or jugador:GetAttribute("Ganado") then
			return
		end
		jugador:SetAttribute("Ganado", true)
		jugador:SetAttribute("TiempoFinal", workspace:GetServerTimeNow() - numero(jugador:GetAttribute("Inicio"), 0))
		local victorias = (jugador :: any).leaderstats.Victorias :: IntValue
		victorias.Value += 1
		local confeti = mapa.meta:FindFirstChildOfClass("ParticleEmitter")
		if confeti then
			confeti:Emit(120)
		end
		guardar(jugador)
	end)

	local ultimoReinicio: { [Player]: number } = {}
	reiniciar.OnServerEvent:Connect(function(jugador)
		local ahora = os.clock()
		if ahora - (ultimoReinicio[jugador] or 0) < 2 then
			return -- evita que alguien lo spamee
		end
		ultimoReinicio[jugador] = ahora
		local etapa = etapaDe(jugador)
		if etapa then
			etapa.Value = 1
			empezarCarrera(jugador)
			jugador:LoadCharacterAsync()
		end
	end)

	Players.PlayerAdded:Connect(alEntrar)
	for _, jugador in Players:GetPlayers() do
		task.spawn(alEntrar, jugador)
	end

	Players.PlayerRemoving:Connect(function(jugador)
		ultimoReinicio[jugador] = nil
		guardar(jugador)
	end)

	game:BindToClose(function()
		local pendientes = 0
		for _, jugador in Players:GetPlayers() do
			pendientes += 1
			task.spawn(function()
				guardar(jugador)
				pendientes -= 1
			end)
		end
		local limite = os.clock() + 20
		while pendientes > 0 and os.clock() < limite do
			task.wait(0.1)
		end
	end)
end

return Progreso
