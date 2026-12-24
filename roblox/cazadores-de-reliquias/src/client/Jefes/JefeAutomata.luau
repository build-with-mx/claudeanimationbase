--!strict
-- Autómata en Ruinas (provisional): camina, mira con su ojo de riel y levanta el martillo.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Paisaje = require(Raiz:WaitForChild("Paisaje"))
local Pixel = require(Raiz:WaitForChild("Pixel"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local gira = Marioneta.gira

local function reposo(j: Jefe, C: Canales, _: number)
	C.ojo = math.sin(j.reloj * 2) * 0.9
	C.brazo, C.inclina = 0, 0
	C.sube = math.sin(j.reloj * 2.6) * 0.15
end
local function armar(j: Jefe, C: Canales, _: number)
	j.pose.Cadera = CFrame.new(0, C.sube, 0)
	j.pose.Torso = gira(C.inclina, 0, 0)
	j.pose.Ojo = CFrame.new(C.ojo, 0, 0)
	j.pose.BrazoD = gira(C.brazo, 0, 0)
	j.pose.EngranePecho = gira(0, 0, j.reloj * 12)
	j.pose.EngraneEspalda = gira(0, 0, j.reloj * 20)
	j.pose.EngraneMunon = gira(math.floor(j.reloj / 1.2) * 15, 0, 0)
end
local acciones: { [string]: Marioneta.Accion } = {
	puno = { sigue = 1.6, poner = function(_: Jefe, C: Canales, t: number, f: number, _: Gesto)
		C.brazo = if t < 0 then -20 * f else 66
	end },
	vapor = { sigue = 1.2, poner = function(_: Jefe, C: Canales, t: number, f: number, _: Gesto)
		C.inclina = if t < 0 then 5 * f else -9
	end },
	fase = { sigue = 0.3, poner = function(_: Jefe, C: Canales, _: number, f: number, _: Gesto)
		C.inclina = -6 * f
	end },
	muerte = { sigue = 0, poner = function(_: Jefe, C: Canales, _: number, f: number, _: Gesto)
		C.inclina = -14 * f
	end },
}
local Guion: Marioneta.Guion = {
	nuevo = function()
		return {}
	end,
	reposo = reposo, armar = armar, acciones = acciones,
	fase = function(_, n)
		Paisaje.montones("JefeAutomata", n == 1)
	end,
	final = function(j)
		Pixel.trozos(Marioneta.sueltos(j, nil, 40), 2.4, nil, function()
			j.modelo:Destroy()
		end)
	end,
}
return Guion
