--!strict
-- «Avisar de una falla» (menú → Ajustes), mientras el juego está en beta: quien ve algo mal lo dice con un toque y en el registro de Roblox
-- queda qué estaba pasando en su aparato (herramientas/nube.py partidas lo enseña primero). Lo que se anota lo junta Cliente; aquí sólo se
-- escribe. No lleva el nombre de nadie.
local Reporte = {}

Reporte.Que = { "Se ve mal", "Se traba", "No responde", "Me atoré", "Perdí algo", "Otra cosa" }
local ESPERA, TOPE = 4, 20 -- segundos entre uno y otro, y cuántos por partida

local ultimo, van = -ESPERA, 0

function Reporte.contexto(): { string } -- lo cambia Cliente por lo que de verdad pasa
	return {}
end
function Reporte.enviar(que: string): boolean
	if van >= TOPE or os.clock() - ultimo < ESPERA then
		return false
	end
	ultimo, van = os.clock(), van + 1
	warn(`[Reporte {van}] {que}`)
	local bien, falla = pcall(function()
		for _, x in Reporte.contexto() do
			warn(`[Reporte {van}] {x}`)
		end
	end)
	if not bien then
		warn(`[Reporte {van}] no se pudo anotar lo demás: {falla}`)
	end
	return true
end

return Reporte
