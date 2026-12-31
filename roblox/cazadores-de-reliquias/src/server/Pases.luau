--!strict
-- Exclusivos con Robux: pases de juego (se compran una vez y son para siempre).
-- La compra la cobra Roblox; aquí sólo se pregunta si el pase es del jugador antes de darle la reliquia.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Ventas = require(Compartido:WaitForChild("Ventas"))
local Datos = require(script.Parent.Datos)
local Jugadores = require(script.Parent.Jugadores)

local Pases = {}
local PACIENCIA = 3 -- veces sin respuesta antes de avisarle a quien acaba de pagar

local function entregar(j: Player, familia: string, suyo: boolean)
	local e = Jugadores.estado(j)
	if not e then
		return
	end
	local antes = e.partida.reliquias[familia] ~= nil
	e.pases[familia] = suyo
	if suyo and not antes then
		Jugadores.darObjeto(j, familia, 1, "Exclusivo")
	end
	Jugadores.ajustarPases(e)
	Jugadores.publicar(e)
	Jugadores.mandarInventario(e) -- si el pase ya no es suyo, que el menú tampoco lo enseñe
end

-- Pregunta a Roblox. Mientras no conteste se respeta lo que ya había en la partida guardada, y se sigue preguntando.
local function comprobar(j: Player, familia: string, compro: boolean?)
	local e = Jugadores.estado(j)
	if not e then
		return
	end
	if Datos.probando(e.partida) and not compro then -- quien hizo el juego prueba también los exclusivos (los que se haya dado)
		if e.partida.reliquias[familia] then
			entregar(j, familia, true)
		end
		return
	end
	local id = Ventas.id(Ventas.pase(familia))
	if id == 0 then
		if not RunService:IsStudio() then
			entregar(j, familia, false)
		end
		return
	end
	local esta = (e.preguntas[familia] or 0) + 1
	e.preguntas[familia] = esta
	local intento = 0
	while true do
		local ok, suyo = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(j.UserId, id)
		end)
		if Jugadores.estado(j) ~= e or e.preguntas[familia] ~= esta then -- se fue, o ya se preguntó de nuevo
			return
		elseif ok then
			if suyo or not Datos.probando(e.partida) then -- con nivel prestado, lo que compre le llega ahí mismo, y otra vez al volver a su partida
				entregar(j, familia, suyo == true)
			end
			return
		end
		intento += 1
		if compro and intento == PACIENCIA then
			Jugadores.aviso(j, `Roblox tarda en confirmar tu compra: {Habilidades.Familias[familia].nombre} te llega en cuanto conteste`, "bien")
		end
		task.wait(math.min(intento * 2, 30))
	end
end

local function comprar(j: Player, familia: unknown)
	local e = Jugadores.estado(j)
	if not e or type(familia) ~= "string" or not Config.Pases[familia] or not Jugadores.permitir(e, "ComprarPase", 1) then
		return
	end
	local id = Ventas.id(Ventas.pase(familia))
	if e.pases[familia] then
		Jugadores.aviso(j, `Ya tienes {Habilidades.Familias[familia].nombre}`, "bien")
	elseif id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(j, id)
	elseif RunService:IsStudio() then
		entregar(j, familia, true) -- mientras el pase no exista, en Studio se prueba gratis
	else
		Jugadores.aviso(j, "Próximamente", "mal")
	end
end

-- Se llama cuando la partida del jugador ya está cargada.
function Pases.revisar(j: Player)
	for _, familia in Config.OrdenPases do
		task.spawn(function()
			comprobar(j, familia)
		end)
	end
end

function Pases.iniciar()
	Jugadores.alCargar = Pases.revisar
	Remotos.ComprarPase.OnServerEvent:Connect(comprar)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(j, id, comprado)
		if j:IsDescendantOf(Players) then
			for _, familia in Config.OrdenPases do
				if Ventas.id(Ventas.pase(familia)) == id then
					-- No se confía en el aviso: se vuelve a preguntar. Aunque diga que no compró: si ya era suyo (lo compró en la página del
					-- juego estando dentro), Roblox cierra la ventana así.
					comprobar(j :: Player, familia, comprado)
				end
			end
		end
	end)
end

return Pases
