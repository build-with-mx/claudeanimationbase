--!strict
-- «Invitar amigos»: abre la ventana de Roblox, donde tú escoges a quién le llega el aviso para venir a jugar contigo. Roblox dice si esta
-- cuenta puede invitar (los controles de los papás pueden apagarlo): mientras no diga que sí, el botón no sale. No se regala nada por invitar.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local Idioma = require(script.Parent:WaitForChild("Idioma"))

local yo = Players.LocalPlayer
local Invita = {}
local puede = false
local hasta = 0 -- la ventana de Roblox tarda en salir: otro toque en ese rato no abre dos

function Invita.puede(): boolean
	return puede
end
function Invita.abrir()
	if not puede or os.clock() < hasta then
		return
	end
	hasta = os.clock() + 1.5
	local como = Instance.new("ExperienceInviteOptions")
	como.PromptMessage = Idioma.di("¡Trae a tus amigos a cazar jefes!")
	local bien, falla = pcall(function()
		SocialService:PromptGameInvite(yo, como)
	end)
	if not bien then
		warn(`[Invita] no se abrió la ventana: {falla}`)
	end
end
-- `alCambiar`: ya se supo que sí puede.
function Invita.iniciar(alCambiar: () -> ())
	task.spawn(function()
		for _, espera in { 6, 20, 60, 180 } do -- después de lo que urge al entrar; si Roblox no contesta, otra vez más tarde
			task.wait(espera)
			local bien, si = pcall(function()
				return SocialService:CanSendGameInviteAsync(yo)
			end)
			if bien then
				puede = si == true
				if puede then
					alCambiar()
				end
				return
			end
		end
	end)
end

return Invita
