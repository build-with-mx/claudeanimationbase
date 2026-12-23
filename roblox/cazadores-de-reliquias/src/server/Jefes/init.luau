--!strict
-- Cómo pelea cada jefe: un archivo por jefe, con el mismo nombre que en Config.
local Tacticas = require(script.Parent.Tacticas)

local Jefes: { [string]: Tacticas.Plan } = {}
for _, m in script:GetChildren() do
	if m:IsA("ModuleScript") then
		Jefes[m.Name] = (require :: any)(m)
	end
end
return Jefes
