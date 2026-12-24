--!strict
-- El guion de cada jefe grande: un archivo por jefe, con el mismo nombre que en Config. Se busca hasta que hace falta.
local Marioneta = require(script.Parent:WaitForChild("Marioneta"))

local Jefes = {}
local leidos: { [string]: Marioneta.Guion } = {}

function Jefes.de(tipo: string): Marioneta.Guion?
	local m = script:FindFirstChild(tipo)
	if not leidos[tipo] and m and m:IsA("ModuleScript") then
		local guion: Marioneta.Guion = (require :: any)(m)
		for _, accion in guion.acciones do -- las marcas se disparan en fila: que vayan por tiempo aunque se escriban en otro orden
			local marcas = accion.marcas
			if marcas then
				local lugar: { [any]: number } = {}
				for i, x in marcas do
					lugar[x] = i
				end
				table.sort(marcas, function(a: Marioneta.Marca, b: Marioneta.Marca): boolean
					return if a.t == b.t then lugar[a] < lugar[b] else a.t < b.t
				end)
			end
		end
		leidos[tipo] = guion
	end
	return leidos[tipo]
end

return Jefes
