--!strict
-- Cuando sale una versión nueva, a nadie se le saca de golpe: los servidores que se quedaron en la anterior avisan cuánto falta y, a la hora,
-- Roblox los reinicia y lleva juntos a uno nuevo a todos los que estaban adentro. Su progreso se guarda al cerrar (Jugadores, BindToClose).
local Players = game:GetService("Players")
local Compartido = game:GetService("ReplicatedStorage"):WaitForChild("Compartido")
local Firme = require(Compartido:WaitForChild("Firme"))
local Jugadores = require(script.Parent.Jugadores)

local Actualiza = {}

local AVISOS = { 15, 60, 300 } -- cuántos segundos antes, además del primero
local cuando: number? = nil -- os.time() en que se reinicia
local que = ""
local dicho: { [number]: number } = {} -- jugador -> cuál fue el último que se le dio

local function falta(s: number): string
	if s > 90 then
		return `en {math.floor(s / 60 + 0.5)} minutos`
	end
	return if s > 45 then "en 1 minuto" else "en unos segundos"
end

local function avisar()
	if not cuando then
		return
	end
	local s = cuando - os.time()
	local toca = #AVISOS + 1
	for i, antes in AVISOS do
		if s <= antes then
			toca = i
			break
		end
	end
	for _, j in Players:GetPlayers() do
		if dicho[j.UserId] ~= toca and Jugadores.estado(j) then -- quien entra a medio aviso también se entera
			dicho[j.UserId] = toca
			Jugadores.aviso(j, `{que} {falta(s)}: tu progreso se guarda y regresas solo`, "bien", "actualiza")
		end
	end
end

function Actualiza.iniciar()
	-- Para saber qué versión vio quien reporta un error: sale en Ajustes. (Los aparatos no pueden leer PlaceVersion.)
	workspace:SetAttribute("Version", game.PlaceVersion)
	game.ServerRestartScheduled:Connect(function(hora: DateTime, porque: Enum.CloseReason)
		cuando = hora.UnixTimestamp
		que = if porque == Enum.CloseReason.DeveloperUpdate then "El juego se actualiza" else "Este servidor se reinicia"
		table.clear(dicho)
		Firme.hacer(avisar)
	end)
	Firme.cada(1, avisar)
end

return Actualiza
