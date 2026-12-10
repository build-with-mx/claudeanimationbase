--!strict
-- Los canales entre cliente y servidor. El servidor los crea; el cliente los espera.
-- Todo lo que llega del cliente es sólo una *intención*: el servidor decide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local carpeta: Instance
if RunService:IsServer() then
	local f = Instance.new("Folder")
	f.Name = "Remotos"
	f.Parent = ReplicatedStorage
	carpeta = f
else
	carpeta = ReplicatedStorage:WaitForChild("Remotos")
end

local function evento(nombre: string): RemoteEvent
	if RunService:IsServer() then
		local e = Instance.new("RemoteEvent")
		e.Name = nombre
		e.Parent = carpeta
		return e
	end
	return carpeta:WaitForChild(nombre) :: RemoteEvent
end

return {
	Atacar = evento("Atacar"), -- cliente -> servidor: sin datos
	Correr = evento("Correr"), -- cliente -> servidor: boolean
	Fabricar = evento("Fabricar"), -- cliente -> servidor: id de receta (string)
	Aviso = evento("Aviso"), -- servidor -> cliente: texto, tipo ("bien" | "mal" | "nivel")
	Golpe = evento("Golpe"), -- servidor -> clientes: posición de un golpe (para efectos)
}
