--!strict
-- Las mascotas, del lado del servidor: cuál lleva cada quien y cuándo pega. Su cuerpo lo dibuja cada pantalla (client/Mascotas). Va contra el
-- enemigo al que le acabas de pegar, nunca contra otro jugador; lo que quita cuenta como tuyo, pero no les enseña nada a tus reliquias.
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Mascotas = require(Compartido:WaitForChild("Mascotas"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Combate = require(script.Parent.Combate)
local Jugadores = require(script.Parent.Jugadores)

local P = Mascotas.Pelea
local Suyas = {}

-- «Que me acompañe ésa», o ninguna.
local function elegir(j: Player, cual: unknown)
	local e = Jugadores.estado(j)
	if not e or type(cual) ~= "string" or not Jugadores.permitir(e, "Mascota", 0.3) then
		return
	end
	local p = e.partida
	if cual == p.mascota or (cual ~= "" and (not Mascotas.Todas[cual] or (p.vencidos[cual] or 0) < 1)) then
		return
	end
	if os.clock() - e.entidad.peleando < Config.PvP.EnCombate then -- como las armas y las runas
		Jugadores.aviso(j, "No puedes cambiar de mascota peleando con otro jugador", "mal")
		return
	end
	p.mascota = cual
	Jugadores.cambiaronRunas(e)
end

-- ¿Le puede pegar ahora? A un jefe que se cubre, no: le devolvería a su dueño un golpe que él no dio.
local function sirve(a: Combate.Entidad, b: Combate.Entidad): boolean
	return not b.jugador and not b.alTocar and os.clock() >= (b.cerrado or 0) and Combate.puedeDanar(a, b)
end
local function pelear(e: Jugadores.Estado)
	local a, ahora = e.entidad, os.clock()
	local b = a.blanco
	if not b then
		return
	elseif ahora - a.blancoDesde > P.Olvida or not Combate.entidades[b] then
		a.blanco = nil
		return
	end
	local p = e.partida
	local nivel = if Mascotas.Todas[p.mascota] then Mascotas.nivel(p.vencidos[p.mascota] or 0) else 0
	local pos = a.posicion()
	local suya = if pos then Combate.donde(b, pos) else nil
	if nivel < 1 or not pos or not suya or (suya - pos).Magnitude - b.radio > P.Alcance or not sirve(a, b) then
		return
	end
	if not Jugadores.permitir(e, "Zarpazo", P.Espera[nivel]) then
		return
	end
	local dano, vuelta = Jugadores.porSegundo(e) * P.Parte[nivel] * P.Espera[nivel], a.vuelta
	Combate.efecto("mascota", suya, { quien = e.jugador.UserId, pos = suya, radio = b.radio, tarda = P.Tarda })
	task.delay(P.Tarda, function()
		if a.vuelta == vuelta and a.posicion() and Combate.entidades[b] and sirve(a, b) then
			Combate.golpear(a, b, dano, { rareza = 1, fuerza = 1, con = Combate.MASCOTA })
		end
	end)
end

function Suyas.iniciar()
	Remotos.Mascota.OnServerEvent:Connect(elegir)
	Firme.cada(0.2, function()
		for _, e in Jugadores.todos() do
			Firme.hacer(pelear, e)
		end
	end)
end

return Suyas
