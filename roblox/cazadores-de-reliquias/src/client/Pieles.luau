--!strict
-- La textura de cada modelo esculpido viaja en un paquete que Roblox prepara para cada clase de aparato la primera vez que uno la dibuja, y
-- tarda horas: quien estrena algo se queda sin ella, y la pieza que se dibujó sin él se queda lisa aunque el paquete llegue después (así
-- salieron un casco, una capa y los arbustos en una partida real). Aquí, cuando uno falla, sus piezas usan mientras tanto su imagen suelta,
-- y en cuanto llega se les pone la buena.
-- Ojo: un paquete NO se pide con PreloadAsync. Lo dice la documentación y se vio en una partida real: cada uno que se pidió así se dio por
-- perdido, aunque antes se viera bien. Sólo lo pide Roblox, al dibujar una pieza que lo lleve (por eso `asomar`).
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Imagenes = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Imagenes"))

local Pieles = {}

local ESPERA = "PielEnEspera" -- la carpeta donde aguarda la textura buena de una pieza
local VUELTAS = 3 -- si aun habiendo llegado vuelve a fallar tantas veces, se queda con la suelta
local REINTENTOS = { 3, 90, 300 } -- cuánto se espera para volver a asomar una que falló
type Modelo = { paquete: string, falta: boolean, vueltas: number, trabajando: boolean, insistiendo: boolean, oye: RBXScriptConnection? }
local modelos: { [string]: Modelo } = {}
local moldes: Instance? = nil

local function estado(m: Modelo): Enum.AssetFetchStatus
	return ContentProvider:GetAssetFetchStatus(m.paquete)
end

-- La imagen suelta no se puede dibujar sin suavizar, así que se usa una agrandada (`Piel<Tipo>`, la sube herramientas/modelos.py): con los
-- cuadritos más grandes que el difuminado, sigue viéndose como pixel art.
local function soltar(piel: Instance, tipo: string)
	local p = piel.Parent
	if piel:IsA("SurfaceAppearance") and p and p:IsA("MeshPart") then
		local f = Instance.new("Folder")
		f.Name = ESPERA
		f.Parent = p
		local nitida = Imagenes.de("Piel" .. tipo)
		p.TextureContent = if nitida then Content.fromUri(nitida) else piel.ColorMapContent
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
local function vestir(piel: Instance, tipo: string, falta: boolean)
	if falta then
		soltar(piel, tipo)
	else
		regresar(piel)
	end
end

-- Deja todas las piezas de ese modelo como tocan ahora, de a pocas por cuadro. Los moldes no se tocan: son del servidor.
local function acomodar(tipo: string, m: Modelo)
	if m.trabajando then
		return -- al terminar vuelve a mirar cómo tocan
	end
	m.trabajando = true
	task.spawn(function()
		local falta: boolean
		repeat
			falta = m.falta
			for i, x in CollectionService:GetTagged("Piel_" .. tipo) do
				if not x:IsDescendantOf(ReplicatedStorage) then
					vestir(x, tipo, falta)
				end
				if i % 60 == 0 then
					task.wait()
				end
			end
		until falta == m.falta
		m.trabajando = false
	end)
end

-- Dibuja un momento, enterrada bajo el refugio, una pieza de ese modelo con su textura buena, para que Roblox pida el paquete.
local function asomar(tipo: string)
	local molde = moldes and moldes:FindFirstChild(tipo)
	local piel = molde and molde:FindFirstChildWhichIsA("SurfaceAppearance", true)
	local p = piel and piel.Parent
	if not piel or not p or not p:IsA("MeshPart") then
		return
	end
	local muestra = p:Clone()
	muestra:ClearAllChildren()
	muestra.Name = "Muestra" .. tipo
	muestra.Size = Vector3.one
	muestra.CFrame = CFrame.new(0, -60, 0)
	muestra.Anchored = true
	muestra.CanCollide = false
	muestra.CanTouch = false
	muestra.CanQuery = false
	muestra.CastShadow = false
	muestra.Transparency = 0
	local suya = piel:Clone()
	suya:RemoveTag("Piel_" .. tipo) -- que nadie se la cambie por la suelta
	suya.Parent = muestra
	muestra.Parent = workspace
	task.wait(3)
	muestra:Destroy()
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
				vestir(x, tipo, m.falta)
			end)
		end)
	end
	acomodar(tipo, m)
	if m.vueltas > VUELTAS or m.insistiendo then
		return
	end
	m.insistiendo = true
	task.spawn(function()
		for _, espera in REINTENTOS do
			task.wait(espera)
			if m.falta and estado(m) ~= Enum.AssetFetchStatus.Success then
				asomar(tipo)
			end
			if m.falta and estado(m) == Enum.AssetFetchStatus.Success then
				llego(tipo, m)
			end
			if not m.falta then
				break
			end
		end
		m.insistiendo = false
	end)
end

-- De esos modelos, qué parte de los que ya se están dibujando tiene su textura (o ya se supo que hoy no llega).
function Pieles.vestidas(tipos: { string }): number
	local van, de = 0, 0
	for _, tipo in tipos do
		local m = modelos[tipo]
		local va = if m then estado(m) else Enum.AssetFetchStatus.None
		if va ~= Enum.AssetFetchStatus.None then
			de += 1
			if va ~= Enum.AssetFetchStatus.Loading then
				van += 1
			end
		end
	end
	return if de == 0 then 1 else van / de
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

-- Quien hizo el juego asoma de a poco todo lo que todavía no ha visto: así Roblox lo va preparando y a los demás ya les toca listo.
local function adelantar()
	task.wait(45)
	if not Players.LocalPlayer:GetAttribute("Prueba") then
		return
	end
	for tipo, m in modelos do
		if estado(m) == Enum.AssetFetchStatus.None then
			task.spawn(asomar, tipo)
			task.wait(2)
		end
	end
end

-- `lista` = la carpeta donde el servidor anota los paquetes. Un modelo falla si su paquete no llega o si Roblox avisa que no pudo ponérselo.
function Pieles.iniciar(lista: Instance)
	for tipo, paquete in lista:GetAttributes() do
		if type(paquete) == "string" and not string.find(tipo, "^Material_") then
			local m: Modelo = { paquete = paquete, falta = false, vueltas = 0, trabajando = false, insistiendo = false, oye = nil }
			modelos[tipo] = m
			local function mirar(va: Enum.AssetFetchStatus)
				if va == Enum.AssetFetchStatus.Failure or va == Enum.AssetFetchStatus.TimedOut then
					fallo(tipo, m)
				elseif va == Enum.AssetFetchStatus.Success and m.vueltas <= VUELTAS then
					llego(tipo, m)
				end
			end
			ContentProvider:GetAssetFetchStatusChangedSignal(paquete):Connect(mirar)
			mirar(estado(m))
		end
	end
	local cuerpos = ReplicatedStorage:WaitForChild("Cuerpos", 60)
	if not cuerpos then
		return
	end
	moldes = cuerpos
	task.spawn(adelantar)
	-- «Failed to load Workspace.Fulano.Equipo.CascoDragon.SurfaceAppearance. PBR textures may not be visible in game.»
	local function leer(aviso: string)
		local camino = string.match(aviso, "^Failed to load (.+)%.SurfaceAppearance%. PBR")
		if not camino then
			return
		end
		local suyo, pieza = "", ""
		for nombre in string.gmatch(camino, "[^%.]+") do -- los cuerpos dicen de quién son: «CuerpoMomia.Head», «Herrera.Head», «Equipo.CascoDragon»
			local tipo = string.match(nombre, "^Cuerpo(%w+)$") or nombre
			if modelos[tipo] then
				suyo = tipo
			end
			pieza = nombre
		end
		if suyo == "" then -- lo demás se busca por el nombre de la pieza, si nada más uno la tiene
			local cuantos = 0
			for tipo in modelos do
				local molde = cuerpos:FindFirstChild(tipo)
				if molde and molde:FindFirstChild(pieza, true) then
					cuantos += 1
					suyo = tipo
				end
			end
			if cuantos ~= 1 then
				return
			end
		end
		fallo(suyo, modelos[suyo])
	end
	LogService.MessageOut:Connect(leer)
	for _, x in LogService:GetLogHistory() do
		leer(x.message)
	end
end

return Pieles
