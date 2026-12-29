--!strict
-- Quien llega por la invitación de alguien que está jugando aquí: se le avisa a los dos. Roblox dice quién invitó; puede tardar unos segundos.
local Players = game:GetService("Players")
local Jugadores = require(script.Parent.Jugadores)

local Llegadas = {}
local ESPERA = 10

-- Quién lo invitó: el número de su cuenta, o nil.
local function quienInvito(j: Player): number?
	local bien, datos = pcall(function()
		return j:GetJoinData()
	end)
	local id: unknown = if bien and type(datos) == "table" then (datos :: any).ReferredByPlayerId else nil
	return if type(id) == "number" and math.isfinite(id) and id > 0 and id ~= j.UserId then id else nil
end

local function recibir(j: Player)
	local id: number? = nil
	for _ = 1, ESPERA do
		id = quienInvito(j)
		if id or not j.Parent then
			break
		end
		task.wait(1)
	end
	while id and j.Parent and not Jugadores.estado(j) do -- que ya tenga su partida: antes no vería el aviso
		task.wait(0.5)
	end
	if not id or not j.Parent then
		return
	end
	local suyo = Players:GetPlayerByUserId(id)
	warn(`[Testigo] llegó por invitación; quien invitó {if suyo then "está" else "no está"} en esta partida`)
	if suyo and Jugadores.estado(suyo) then
		Jugadores.aviso(suyo, `👥 ¡Llegó {j.DisplayName}! · Aceptó tu invitación`, "bien")
		Jugadores.aviso(j, `👥 Te invitó {suyo.DisplayName} · Está jugando aquí contigo`, "bien")
	end
end

function Llegadas.iniciar()
	Players.PlayerAdded:Connect(recibir)
	for _, j in Players:GetPlayers() do
		task.spawn(recibir, j)
	end
end

return Llegadas
