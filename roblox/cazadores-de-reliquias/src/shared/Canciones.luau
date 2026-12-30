--!strict
-- La música del juego. Las canciones propias se componen en modelos/musica y se suben con herramientas/canciones.py, que apunta sus tiempos en
-- Partituras; sus números llegan como atributos de ReplicatedStorage.Canciones. La que falte se cambia por su `respaldo`, de la biblioteca
-- que Roblox deja usar gratis (APM Music).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partituras = require(script.Parent.Partituras)

export type Cancion = {
	respaldo: number?,
	bucle: { number }?, -- después de la entrada, el pedazo que se repite (segundos)
	furia: { entra: number, bucle: { number } }?, -- a dónde salta cuando el jefe se transforma, y lo que se repite desde ahí
	dura: number?,
}
local Canciones = {}
Canciones.Todas = {
	Refugio = { respaldo = 1844106749 }, -- A Curious Adventure
	Ruinas = { respaldo = 1844106749 },
	Roja = { respaldo = 1837301451 }, -- Epic Battle Simulator
	Nieve = { respaldo = 1839021867 }, -- Frozen Lake
	JefePiedra = { respaldo = 1846862498 }, -- Jungle Fight
	JefeAlba = { respaldo = 1837301451 },
	JefeFaraon = { respaldo = 1836703883 }, -- Pharaohs Curse
	JefeAutomata = { respaldo = 1837779434 }, -- War Machine
	JefeGuerra = { respaldo = 1848089099 }, -- Siege And Conquest
	JefeFenix = { respaldo = 1838610029 }, -- Rise From The Ashes
	JefeLeviatan = { respaldo = 1843013836 }, -- Leviathan
	JefeDragon = { respaldo = 9047425720 }, -- The Invincible Castle
	JefeDios = { respaldo = 9043171221 }, -- Battle Divine
	Victoria = {}, -- tonadas cortas: al vencer a un jefe…
	Reliquia = {}, -- …al sacar algo muy raro
	Nivel = {},
	Caida = {},
	Cascada = {}, -- no es canción: el ruido del agua del acueducto, en su lugar (client/Selva)
} :: { [string]: Cancion }
for nombre, t in Partituras do
	local c: Cancion = Canciones.Todas[nombre] or {}
	c.dura, c.bucle, c.furia = t.dura, t.bucle, t.furia
	Canciones.Todas[nombre] = c
end

local nota: Instance? = nil
-- (servidor) Deja a la mano los números de las que ya se subieron.
function Canciones.anotar(ids: { [string]: unknown })
	local f = Instance.new("Folder")
	f.Name = "Canciones"
	for nombre, id in ids do
		if type(id) == "number" then
			f:SetAttribute(nombre, string.format("rbxassetid://%d", id))
		end
	end
	f.Parent = ReplicatedStorage
	nota = f
end
-- (cliente) Esta no se pudo oír: de aquí en adelante, su respaldo.
function Canciones.olvidar(nombre: string)
	if nota then
		nota:SetAttribute(nombre, nil)
	end
end
-- Dónde está una canción, y si es la propia (con sus vueltas) o el respaldo.
function Canciones.de(nombre: string): (string?, boolean)
	local f = nota or ReplicatedStorage:FindFirstChild("Canciones")
	nota = f
	local id = f and f:GetAttribute(nombre)
	if type(id) == "string" then
		return id, true
	end
	local c = Canciones.Todas[nombre]
	return if c and c.respaldo then `rbxassetid://{c.respaldo}` else nil, false
end

return Canciones
