--!strict
-- Qué lleva cada quien en la mano. Se lee de la herramienta misma: cambia en el instante en que tocas la barra, sin esperar al servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Botin = require(Compartido:WaitForChild("Botin"))
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))

local yo = Players.LocalPlayer
local rarezas: { [string]: number } = {} -- las mías

local Mano = {}

function Mano.inventario(reliquias: { [string]: number })
	rarezas = reliquias
end

-- "arma" o "poder" y su familia, "objeto" y cuál, o "" si no lleva nada.
function Mano.de(personaje: Model?): (string, string)
	local t = if personaje then personaje:FindFirstChildOfClass("Tool") else nil
	local id = if t then t:GetAttribute("Id") else nil
	if type(id) == "string" then
		local f = Habilidades.Familias[id]
		if f then
			return f.tipo, id
		elseif Config.Objetos[id] then
			return "objeto", id
		end
	end
	return "", ""
end

-- La reliquia activa de un jugador, según el servidor: familia y rareza.
function Mano.activa(j: Player, tipo: string): (string?, number)
	local clave = j:GetAttribute(if tipo == "poder" then "Poder" else "Arma")
	return Botin.leer(if type(clave) == "string" then clave else "")
end

-- Con qué pelearía este jugador ahora mismo: tipo, familia y rareza (0 = aún no se sabe). Con las manos vacías (o un objeto) cuenta su
-- arma: al atacar sale sola.
function Mano.enUso(j: Player): (string, string?, number)
	local tipo, id = Mano.de(j.Character)
	if tipo ~= "arma" and tipo ~= "poder" then
		return "arma", Mano.activa(j, "arma")
	end
	local familia, rareza = Mano.activa(j, tipo)
	if familia ~= id then -- la acaba de sacar: el servidor todavía no lo anuncia
		rareza = if j == yo then rarezas[id] or 0 else 0
	end
	return tipo, id, rareza
end

return Mano
