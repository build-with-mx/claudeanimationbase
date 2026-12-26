--!strict
-- La textura de cada modelo esculpido viaja en un paquete, y a veces no llega a la primera (Roblox tarda horas en repartir los nuevos).
-- La pieza que se dibujó sin él se queda lisa aunque el paquete llegue después: así salieron un casco, una capa y los arbustos en una
-- partida real. Aquí, cuando uno falla, sus piezas usan mientras tanto su imagen suelta (un poco menos nítida), el paquete se vuelve
-- a pedir, y en cuanto llega se les pone la buena.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pieles = {}

local ESPERA = "PielEnEspera" -- la carpeta donde aguarda la textura buena de una pieza
local VUELTAS = 3 -- si aun habiendo llegado vuelve a fallar tantas veces, se queda con la suelta
type Modelo = { paquete: string, falta: boolean, vueltas: number, trabajando: boolean, pidiendo: boolean, oye: RBXScriptConnection? }
local modelos: { [string]: Modelo } = {}

local function soltar(piel: Instance)
	local p = piel.Parent
	if piel:IsA("SurfaceAppearance") and p and p:IsA("MeshPart") then
		local f = Instance.new("Folder")
		f.Name = ESPERA
		f.Parent = p
		p.TextureContent = piel.ColorMapContent
		piel.Parent = f
	end
end
local function regresar(piel: Instance)
	local f = piel.Parent
	local p = if f and f.Name == ESPERA then f.Parent else nil
	if f and p and p:IsA("MeshPart") then
		piel.Parent = p
		p.TextureContent = Content.none
		f:Destroy()
	end
end

-- Deja todas las piezas de ese modelo como tocan ahora, de a pocas por cuadro. Los moldes no se tocan: son del servidor.
local function acomodar(tipo: string, m: Modelo)
	if m.trabajando then
		return -- al terminar vuelve a mirar cómo tocan
	end
	m.trabajando = true
	task.spawn(function()
		local como: boolean
		repeat
			como = m.falta
			for i, x in CollectionService:GetTagged("Piel_" .. tipo) do
				if not x:IsDescendantOf(ReplicatedStorage) then
					(if como then soltar else regresar)(x)
				end
				if i % 60 == 0 then
					task.wait()
				end
			end
		until como == m.falta
		m.trabajando = false
	end)
end

local function llego(tipo: string, m: Modelo)
	if m.falta then
		m.falta = false
		acomodar(tipo, m)
	end
end
local function fallo(tipo: string, m: Modelo)
	if m.falta then
		return
	end
	m.falta = true
	m.vueltas += 1
	if not m.oye then -- las que se pongan mientras tanto
		m.oye = CollectionService:GetInstanceAddedSignal("Piel_" .. tipo):Connect(function(x)
			task.defer(function()
				(if m.falta then soltar else regresar)(x)
			end)
		end)
	end
	acomodar(tipo, m)
	if m.vueltas > VUELTAS or m.pidiendo then
		return
	end
	m.pidiendo = true
	task.spawn(function()
		local espera = 2
		while m.falta do
			task.wait(espera)
			espera = math.min(espera * 2, 60)
			pcall(function()
				ContentProvider:PreloadAsync({ m.paquete :: any })
			end)
			if ContentProvider:GetAssetFetchStatus(m.paquete) == Enum.AssetFetchStatus.Success then
				llego(tipo, m)
			end
		end
		m.pidiendo = false
	end)
end

-- El paquete de texturas de un modelo, para pedirlo antes de usarlo.
function Pieles.paquete(tipo: string): string?
	local m = modelos[tipo]
	return if m then m.paquete else nil
end
-- Los modelos cuyas piezas andan ahora con su imagen suelta.
function Pieles.sueltas(): { string }
	local r = {}
	for tipo, m in modelos do
		if m.falta then
			table.insert(r, tipo)
		end
	end
	table.sort(r)
	return r
end

-- Roblox prepara cada paquete para cada clase de aparato la primera vez que uno lo pide, y tarda horas: por eso el primero en ver algo
-- nuevo lo ve con su imagen suelta. Quien hizo el juego los pide todos al entrar, de uno en uno, y a los demás ya les tocan listos.
local function adelantar()
	task.wait(25)
	if not Players.LocalPlayer:GetAttribute("Prueba") then
		return
	end
	for _, m in modelos do
		if ContentProvider:GetAssetFetchStatus(m.paquete) == Enum.AssetFetchStatus.None then
			pcall(function()
				ContentProvider:PreloadAsync({ m.paquete :: any })
			end)
			task.wait(0.5)
		end
	end
end

-- `lista` = la carpeta donde el servidor anota los paquetes. Un modelo falla si su paquete no llega o si Roblox avisa que no pudo ponérselo.
function Pieles.iniciar(lista: Instance)
	for tipo, paquete in lista:GetAttributes() do
		if type(paquete) == "string" and not string.find(tipo, "^Material_") then
			local m: Modelo = { paquete = paquete, falta = false, vueltas = 0, trabajando = false, pidiendo = false, oye = nil }
			modelos[tipo] = m
			local function mirar(estado: Enum.AssetFetchStatus)
				if estado == Enum.AssetFetchStatus.Failure or estado == Enum.AssetFetchStatus.TimedOut then
					fallo(tipo, m)
				elseif estado == Enum.AssetFetchStatus.Success and m.vueltas <= VUELTAS then
					llego(tipo, m)
				end
			end
			ContentProvider:GetAssetFetchStatusChangedSignal(paquete):Connect(mirar)
			mirar(ContentProvider:GetAssetFetchStatus(paquete))
		end
	end
	task.spawn(adelantar)
	local cuerpos = ReplicatedStorage:WaitForChild("Cuerpos", 60)
	if not cuerpos then
		return
	end
	local moldes: Instance = cuerpos
	-- «Failed to load Workspace.Fulano.Equipo.CascoDragon.SurfaceAppearance. PBR textures may not be visible in game.»
	local function leer(aviso: string)
		local camino = string.match(aviso, "^Failed to load (.+)%.SurfaceAppearance%. PBR")
		if not camino then
			return
		end
		local suyo = string.match(camino, "Cuerpo(%w+)%.") -- los cuerpos dicen de quién son; lo demás se busca por el nombre de la pieza
		local pieza = string.match(camino, "([^%.]+)$") or ""
		for tipo, m in modelos do
			local molde = moldes:FindFirstChild(tipo)
			if tipo == suyo or (not (suyo and modelos[suyo]) and molde and molde:FindFirstChild(pieza, true)) then
				fallo(tipo, m)
			end
		end
	end
	LogService.MessageOut:Connect(leer)
	for _, x in LogService:GetLogHistory() do
		leer(x.message)
	end
end

return Pieles
