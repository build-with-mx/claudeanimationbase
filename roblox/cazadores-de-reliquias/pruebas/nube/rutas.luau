-- Desde el refugio se llega caminando a cada cofre, altar, arma escondida y enemigo (buscador de caminos de Roblox)
local PathfindingService = game:GetService("PathfindingService")
local desde = (workspace:FindFirstChildWhichIsA("SpawnLocation", true) :: SpawnLocation).Position + Vector3.new(0, 3, 0)
local metas = {}
for _, p in workspace:GetDescendants() do
	if p:IsA("ProximityPrompt") then
		local a = p.Parent :: Instance
		local donde = if a:IsA("Attachment") then a.WorldPosition elseif a:IsA("BasePart") then a.Position else (a :: Model):GetPivot().Position
		table.insert(metas, { nombre = `{p.ObjectText} ({a.Name})`, donde = donde, alcance = p.MaxActivationDistance })
	end
end
local cofres = 0
for _, p in workspace:GetDescendants() do
	if p:GetAttribute("CofreId") then -- se abren con llegar al frente
		cofres += 1
		table.insert(metas, { nombre = `{p:GetAttribute("CofreId")}`, donde = ((p :: BasePart).CFrame * CFrame.new(0, 0, -4)).Position, alcance = 4.5 })
	end
end
assert(cofres == 17, `sólo hay {cofres} cofres`)
for _, m in workspace.Enemigos:GetChildren() do
	table.insert(metas, { nombre = m.Name, donde = (m :: Model):GetPivot().Position, alcance = 12 })
end
assert(#metas > 30, `sólo encontré {#metas} lugares`)
local LADOS = { Vector3.zero, Vector3.new(4, 0, 0), Vector3.new(-4, 0, 0), Vector3.new(0, 0, 4), Vector3.new(0, 0, -4), Vector3.new(6, 0, 6), Vector3.new(-6, 0, -6) }
local faltan, mal = #metas, {}
for _, m in metas do
	task.spawn(function()
		local llega = false
		for _, lado in LADOS do
			local camino = PathfindingService:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true })
			if pcall(function() camino:ComputeAsync(desde, m.donde + lado) end) and camino.Status == Enum.PathStatus.Success then
				local puntos = camino:GetWaypoints()
				llega = (puntos[#puntos].Position - m.donde).Magnitude <= m.alcance
				if llega then break end
			end
		end
		if not llega then table.insert(mal, `{m.nombre} en {m.donde}`) end
		faltan -= 1
	end)
end
local inicio = os.clock()
while faltan > 0 and os.clock() - inicio < 60 do task.wait(0.2) end
assert(faltan == 0, `{faltan} caminos sin calcular`)
assert(#mal == 0, "no se llega caminando a: " .. table.concat(mal, "; "))
return `se llega caminando a los {#metas} lugares`
