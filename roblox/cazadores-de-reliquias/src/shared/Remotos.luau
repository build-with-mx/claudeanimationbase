--!strict
-- Canales entre cliente y servidor. El cliente sólo manda intenciones; el servidor decide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local servidor = RunService:IsServer()

local carpeta: Instance
if servidor then
	carpeta = Instance.new("Folder")
	carpeta.Name = "Remotos"
	carpeta.Parent = ReplicatedStorage
else
	carpeta = ReplicatedStorage:WaitForChild("Remotos")
end

local function evento(nombre: string): RemoteEvent
	if servidor then
		local e = Instance.new("RemoteEvent")
		e.Name = nombre
		e.Parent = carpeta
		return e
	end
	return carpeta:WaitForChild(nombre) :: RemoteEvent
end

return {
	-- cliente -> servidor
	Usar = evento("Usar"), -- "arma" | "poder", número de ataque (1-4), punto al que apunta (Vector3)
	Esquivar = evento("Esquivar"),
	Cambiar = evento("Cambiar"), -- arma <-> poder
	Equipar = evento("Equipar"), -- clave de objeto
	Mejorar = evento("Mejorar"), -- familia, "nivel" | "rework"
	SubirAtributo = evento("SubirAtributo"), -- nombre
	Comprar = evento("Comprar"), -- "CofreComun" | "ReiniciarPuntos" | nombre de un objeto
	-- servidor -> cliente
	Aviso = evento("Aviso"), -- texto, tipo
	Efecto = evento("Efecto"), -- tipo, datos (para dibujar)
	Impulso = evento("Impulso"), -- velocidad, duración: mueve a tu propio personaje
	Inventario = evento("Inventario"), -- lista de claves
	Botin = evento("Botin"), -- clave, repetida, origen
}
