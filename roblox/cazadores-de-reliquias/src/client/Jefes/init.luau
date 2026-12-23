--!strict
-- El guion de cada jefe grande: un archivo por jefe, con el mismo nombre que en Config. Se busca hasta que hace falta.
local Marioneta = require(script.Parent:WaitForChild("Marioneta"))

local Jefes = {}
local leidos: { [string]: Marioneta.Guion } = {}

function Jefes.de(tipo: string): Marioneta.Guion?
	local m = script:FindFirstChild(tipo)
	if not leidos[tipo] and m and m:IsA("ModuleScript") then
		leidos[tipo] = (require :: any)(m)
	end
	return leidos[tipo]
end

return Jefes
