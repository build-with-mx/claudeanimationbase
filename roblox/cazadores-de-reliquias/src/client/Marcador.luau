--!strict
-- La lista de jugadores de Roblox: el nivel y las victorias de cada quien. Roblox pone ahí lo que haya en una carpeta «leaderstats», y con el nombre
-- que tenga cada cosa; por eso no la hace el servidor sino cada aparato, para que los títulos salgan en el idioma de quien mira.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Firme = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Firme"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))

local CARPETA = "leaderstats" -- así la busca Roblox
local COLUMNAS = { "Nivel", "Victorias" } -- los atributos que publica el servidor
local Marcador = {}

local function mirar()
	for _, j in Players:GetPlayers() do
		local suya = j:FindFirstChild(CARPETA)
		if not suya and j:GetAttribute(COLUMNAS[1]) ~= nil then -- ya cargó su partida
			local nueva = Instance.new("Folder")
			nueva.Name = CARPETA
			for _, que in COLUMNAS do
				local v = Instance.new("IntValue")
				v.Name = Idioma.di(que)
				v:SetAttribute("De", que)
				v.Parent = nueva
			end
			nueva.Parent = j
			suya = nueva
		end
		for _, v in if suya then suya:GetChildren() else {} do
			local cuanto = j:GetAttribute(tostring(v:GetAttribute("De")))
			if v:IsA("IntValue") and type(cuanto) == "number" and v.Value ~= cuanto then
				v.Value = cuanto
			end
		end
	end
end

function Marcador.iniciar()
	Idioma.alCambiar(function()
		for _, j in Players:GetPlayers() do
			local suya = j:FindFirstChild(CARPETA)
			if suya then
				suya:Destroy()
			end
		end
		mirar()
	end)
	Firme.cada(0.5, mirar)
end

return Marcador
