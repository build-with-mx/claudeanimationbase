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
	-- familia de lo que lleva en la mano, número de ataque (1 = golpe básico), punto al que apunta (Vector3), qué golpe seguido cree que es
	Usar = evento("Usar"),
	Esquivar = evento("Esquivar"), -- con qué movimiento (hacia atrás, de lado, en el aire…): sólo para que lo vean los demás
	Saltar = evento("Saltar"), -- otro salto estando en el aire
	PasoVeloz = evento("PasoVeloz"), -- a dónde quiere aparecer (Vector3)
	Cambiar = evento("Cambiar"), -- arma <-> poder
	Equipar = evento("Equipar"), -- familia de un arma
	Casillas = evento("Casillas"), -- true = su pantalla sólo enseña 3 casillas de la barra de Roblox
	UsarObjeto = evento("UsarObjeto"), -- poción, amuleto… desde su propio botón (celular)
	Vincular = evento("Vincular"), -- familia de un poder (sólo en el altar)
	Mejorar = evento("Mejorar"), -- familia, 1-4: despierta (rework) ese ataque
	Evolucionar = evento("Evolucionar"), -- familia: la sube un paso en la forja
	SubirAtributo = evento("SubirAtributo"), -- nombre
	Comprar = evento("Comprar"), -- "CofreComun" | "ReiniciarPuntos" | nombre de un objeto
	ComprarPase = evento("ComprarPase"), -- familia exclusiva (con Robux, una vez)
	ComprarProducto = evento("ComprarProducto"), -- monedas o una pieza de jefe con Robux: su clave en Ventas
	Ponerse = evento("Ponerse"), -- puesto, jefe ("" = quitárselo)
	Ajustar = evento("Ajustar"), -- ajuste, valor
	Jalar = evento("Jalar"), -- true = un jalón, false = soltar el arma escondida
	Runa = evento("Runa"), -- lugar (1 a 3), jefe de la runa ("" = dejarlo vacío)
	Mascota = evento("Mascota"), -- de qué jefe es la que sale contigo ("" = que se guarde)
	Mision = evento("Mision"), -- "hablar" con el cazador (y cobrar) | "tomar", cuál de sus tres encargos y su clave | "dejar" el que llevas
	-- los dos sentidos, siempre con el UserId de quien sea. Del aparato: "invitar" | "aceptar" | "no", y "salir" solo. Del servidor: "invita" (te
	-- invitó) | "quita" (esa invitación ya no) | "espera" (le llegó la tuya) | "contesto" (ya no la tiene)
	Fiesta = evento("Fiesta"),
	Probar = evento("Probar"), -- ayudas para probar (acción, datos…). El servidor sólo le hace caso a quien hizo el juego: ver server/Pruebas
	-- servidor -> cliente
	Aviso = evento("Aviso"), -- texto, tipo, grupo
	Efecto = evento("Efecto"), -- tipo, datos (para dibujar)
	Impulso = evento("Impulso"), -- velocidad, duración: mueve a tu propio personaje
	NoSalio = evento("NoSalio"), -- lo que el servidor no aceptó ("Basico", "Fuego2", "PasoVeloz"): su botón no debe quedarse en recarga
	Inventario = evento("Inventario"), -- reliquias (familia -> en qué paso va) y equipo de jefes (lista)
	Botin = evento("Botin"), -- clave, repetida, origen
	Escondida = evento("Escondida"), -- "faltan" | "inicio" | "soltar", arma
	Ronda = evento("Ronda"), -- cómo te fue contra un jefe entre varios (ver Interfaz.ronda)
}
