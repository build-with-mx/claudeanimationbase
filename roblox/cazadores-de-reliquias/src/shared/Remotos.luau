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

-- Menú → Pruebas: sólo en Studio. En «Team Test» el servidor es uno normal y no lo crea: el cliente no se queda esperándolo.
local probar: RemoteEvent? = nil
if RunService:IsStudio() then
	probar = if servidor then evento("Probar") else carpeta:WaitForChild("Probar", 5) :: RemoteEvent?
end

return {
	-- cliente -> servidor
	-- familia de lo que lleva en la mano, número de ataque (1 = golpe básico), punto al que apunta (Vector3), qué golpe seguido cree que es
	Usar = evento("Usar"),
	Esquivar = evento("Esquivar"), -- con qué movimiento (hacia atrás, de lado, en el aire…): sólo para que lo vean los demás
	Saltar = evento("Saltar"), -- otro salto estando en el aire
	PasoVeloz = evento("PasoVeloz"), -- a dónde quiere aparecer (Vector3)
	Cambiar = evento("Cambiar"), -- arma <-> poder
	Equipar = evento("Equipar"), -- familia de un arma
	UsarObjeto = evento("UsarObjeto"), -- poción, amuleto… desde su propio botón (celular)
	Vincular = evento("Vincular"), -- familia de un poder (sólo en el altar)
	Mejorar = evento("Mejorar"), -- familia, 1-4: despierta (rework) ese ataque
	SubirAtributo = evento("SubirAtributo"), -- nombre
	Comprar = evento("Comprar"), -- "CofreComun" | "ReiniciarPuntos" | nombre de un objeto
	ComprarPase = evento("ComprarPase"), -- familia exclusiva
	Ponerse = evento("Ponerse"), -- puesto, jefe ("" = quitárselo)
	Ajustar = evento("Ajustar"), -- ajuste, valor
	Jalar = evento("Jalar"), -- true = un jalón, false = soltar el arma escondida
	Runa = evento("Runa"), -- lugar (1 a 3), jefe de la runa ("" = dejarlo vacío)
	Probar = probar,
	-- servidor -> cliente
	Aviso = evento("Aviso"), -- texto, tipo, grupo
	Efecto = evento("Efecto"), -- tipo, datos (para dibujar)
	Impulso = evento("Impulso"), -- velocidad, duración: mueve a tu propio personaje
	NoSalio = evento("NoSalio"), -- lo que el servidor no aceptó ("Fuego2", "PasoVeloz"): su botón no debe quedarse en recarga
	Inventario = evento("Inventario"), -- reliquias (familia -> rareza) y equipo de jefes (lista)
	Botin = evento("Botin"), -- clave, repetida, origen
	Escondida = evento("Escondida"), -- "faltan" | "inicio" | "soltar", arma
	Ronda = evento("Ronda"), -- cómo te fue contra un jefe entre varios (ver Interfaz.ronda)
}
