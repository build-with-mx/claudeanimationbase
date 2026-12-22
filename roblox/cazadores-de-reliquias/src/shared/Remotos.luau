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
	Equipar = evento("Equipar"), -- familia de un arma
	Vincular = evento("Vincular"), -- familia de un poder (sólo en el altar)
	Mejorar = evento("Mejorar"), -- familia, 0 = subir con monedas | 1-4 = rework de ese ataque
	SubirAtributo = evento("SubirAtributo"), -- nombre
	Comprar = evento("Comprar"), -- "CofreComun" | "ReiniciarPuntos" | nombre de un objeto
	ComprarPase = evento("ComprarPase"), -- familia exclusiva
	Ponerse = evento("Ponerse"), -- puesto, jefe ("" = quitárselo)
	Ajustar = evento("Ajustar"), -- ajuste, valor
	Jalar = evento("Jalar"), -- true = un jalón, false = soltar el arma escondida
	Probar = if RunService:IsStudio() then evento("Probar") else nil, -- menú → Pruebas; en el juego publicado no existe
	-- servidor -> cliente
	Aviso = evento("Aviso"), -- texto, tipo
	Efecto = evento("Efecto"), -- tipo, datos (para dibujar)
	Impulso = evento("Impulso"), -- velocidad, duración: mueve a tu propio personaje
	Inventario = evento("Inventario"), -- reliquias (familia -> rareza) y equipo de jefes (lista)
	Botin = evento("Botin"), -- clave, repetida, origen
	Escondida = evento("Escondida"), -- "faltan" | "inicio" | "soltar", arma
}
