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
local Datos = require(script.Parent.Datos)
local Jugadores = require(script.Parent.Jugadores)

local Pases = {}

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

-- Pregunta a Roblox. Si no contesta se respeta lo que ya había en la partida guardada.
local function comprobar(j: Player, familia: string)
	local e = Jugadores.estado(j)
	if e and Datos.probando(e.partida) then -- quien hizo el juego prueba también los exclusivos (los que se haya dado)
		if e.partida.reliquias[familia] then
			entregar(j, familia, true)
		end
		return
	end
	local id = Config.Pases[familia].id
	if id == 0 then
		if not RunService:IsStudio() then
			entregar(j, familia, false)
		end
		return
	end
	for intento = 1, 3 do
		local ok, suyo = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(j.UserId, id)
		end)
		if ok then
			entregar(j, familia, suyo == true)
			return
		end
		task.wait(intento * 2)
	end
end

local function comprar(j: Player, familia: unknown)
	local e = Jugadores.estado(j)
	if not e or type(familia) ~= "string" or not Config.Pases[familia] or not Jugadores.permitir(e, "ComprarPase", 1) then
		return
	end
	if e.pases[familia] then
		Jugadores.aviso(j, `Ya tienes {Habilidades.Familias[familia].nombre}`, "bien")
	elseif Config.Pases[familia].id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(j, Config.Pases[familia].id)
	elseif RunService:IsStudio() then
		entregar(j, familia, true) -- mientras el pase no exista, en Studio se prueba gratis
	else
		Jugadores.aviso(j, "Próximamente", "mal")
	end
end

-- Se llama cuando la partida del jugador ya está cargada.
function Pases.revisar(j: Player)
	for _, familia in Config.OrdenPases do
		task.spawn(comprobar, j, familia)
	end
end

function Pases.iniciar()
	Jugadores.alCargar = Pases.revisar
	Remotos.ComprarPase.OnServerEvent:Connect(comprar)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(j, id, comprado)
		if comprado and j:IsDescendantOf(Players) then
			for _, familia in Config.OrdenPases do
				if Config.Pases[familia].id == id then
					comprobar(j :: Player, familia) -- no se confía en el aviso: se vuelve a preguntar
				end
			end
		end
	end)
end

return Pases
