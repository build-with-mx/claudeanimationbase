-- Desde el refugio se llega caminando a cada cofre, altar, arma escondida y enemigo (buscador de caminos de Roblox). En las arenas que
-- quedan lejísimos se empieza donde el viaje te deja.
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
for _, m in workspace.Enemigos:GetChildren() do -- hasta sus pies: hay jefes de casi cuarenta studs
	local cuerpo = m :: BasePart
	table.insert(metas, { nombre = m.Name, donde = cuerpo.Position - Vector3.new(0, cuerpo.Size.Y / 2 - 3, 0), alcance = 12 })
end
assert(#metas > 30, `sólo encontré {#metas} lugares`)
local llegadas = {}
for _, p in workspace.Mapa:GetDescendants() do
	local l = p:GetAttribute("Llegada")
	if l then table.insert(llegadas, { donde = l, metas = 0 }) end
end
for _, m in metas do
	m.desde = desde
	for _, l in llegadas do
		if (l.donde - m.donde).Magnitude < 150 then
			m.desde = l.donde
			l.metas += 1
		end
	end
end
assert(#llegadas > 0, "ninguna arena lejana dice dónde se llega")
for _, l in llegadas do
	assert(l.metas >= 2, `en la arena de {l.donde} sólo hay {l.metas} lugares: faltan su jefe o su salida`)
end
local LADOS = { Vector3.zero, Vector3.new(4, 0, 0), Vector3.new(-4, 0, 0), Vector3.new(0, 0, 4), Vector3.new(0, 0, -4), Vector3.new(6, 0, 6), Vector3.new(-6, 0, -6) }
local faltan, mal = #metas, {}
for _, m in metas do
	task.spawn(function()
		local llega = false
		for _, lado in LADOS do
			local camino = PathfindingService:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true })
			if pcall(function() camino:ComputeAsync(m.desde, m.donde + lado) end) and camino.Status == Enum.PathStatus.Success then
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
return `se llega caminando a los {#metas} lugares ({#llegadas} arena lejana)`
