--!strict
-- Alba, la Espada Viviente: flota de punta, con el ojo en la guarda y las espadas de los vencidos dando vueltas a su alrededor.
local Raiz = script.Parent.Parent
local Marioneta = require(Raiz:WaitForChild("Marioneta"))
local Pixel = require(Raiz:WaitForChild("Pixel"))

type Jefe = Marioneta.Jefe
type Canales = Marioneta.Canales
type Gesto = Marioneta.Gesto
local gira = Marioneta.gira

local function reposo(j: Jefe, C: Canales, _: number)
	C.alto = math.sin(j.reloj * 2) * 0.6
	C.parpado = 0
	C.baja = 0
end
local function armar(j: Jefe, C: Canales, _: number)
	j.pose.Espada = CFrame.new(0, C.alto - C.baja, 0) * gira(-math.min(j.velocidad, 14) * 0.8, 0, 0)
	for i = 1, 3 do
		j.pose["Parpado" .. i] = CFrame.new(0, -C.parpado * (3 - i + 1) * 0.75, 0)
	end
	j.pose.Rayos = gira(0, 0, j.reloj * 20)
	for i = 1, 6 do
		local a = math.rad(i * 60 + j.reloj * 25)
		j.libre["Vencida" .. i] = j.suelo * CFrame.new(math.sin(a) * 12 * j.k, 11.5 * j.k, math.cos(a) * 12 * j.k) * CFrame.Angles(0, a, 0)
	end
end
local acciones: { [string]: Marioneta.Accion } = {
	picada = { sigue = 1.6, poner = function(_: Jefe, C: Canales, t: number, f: number, _: Gesto)
		C.baja = if t < 0 then -14 * Marioneta.Curva.suave(math.min(1, f * 1.6)) else 3
	end },
	ola = { sigue = 0.6, poner = function(_: Jefe, C: Canales, t: number, _: number, _: Gesto)
		C.baja = if t < 0 then -2 else 1
	end },
	ojo = { sigue = 0.1, poner = function(_: Jefe, C: Canales, _: number, f: number, _: Gesto)
		C.parpado = math.clamp(f * 8, 0, 1)
	end },
	muerte = { sigue = 0, poner = function(_: Jefe, C: Canales, _: number, f: number, _: Gesto)
		C.baja, C.parpado = f * 3, f
	end },
}
local Guion: Marioneta.Guion = {
	nuevo = function()
		return {}
	end,
	reposo = reposo, armar = armar, acciones = acciones,
	fase = function() end,
	final = function(j)
		Pixel.trozos(Marioneta.sueltos(j, nil, 40), 2.4, nil, function()
			j.modelo:Destroy()
		end)
	end,
}
return Guion
