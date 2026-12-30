-- Desde el refugio se llega caminando a cada cofre, altar, arma escondida y enemigo (buscador de caminos de Roblox). En las arenas que
-- quedan lejísimos se empieza donde el viaje te deja. Y «Guíame» encuentra camino a cada lugar del mapa (con lo mismo que pide client/Rastro).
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
assert(cofres == 20, `sólo hay {cofres} cofres`)
for _, m in workspace.Enemigos:GetChildren() do -- hasta sus pies: hay jefes de casi cuarenta studs
	local cuerpo = m :: BasePart
	table.insert(metas, { nombre = m.Name, donde = cuerpo.Position - Vector3.new(0, cuerpo.Size.Y / 2 - 3, 0), alcance = 12 })
end
-- Los lugares del menú (shared/Sitios): estas pruebas no pueden cargar los programas del juego, así que se leen de su texto y del mapa.
local guias = 0
local function guia(nombre: string, donde: Vector3, alcance: number)
	guias += 1
	table.insert(metas, { nombre = `guía a {nombre}`, donde = donde, alcance = alcance, guia = true })
end
local texto = game.ReplicatedStorage.Compartido.Config.Source
local campos = string.match(texto, "Config%.Campamentos = (%b{})") or ""
for tipo, x, z in string.gmatch(campos, '{ tipo = "(%w+)", x = (%-?[%d%.]+), z = (%-?[%d%.]+)') do
	guia(tipo, Vector3.new(tonumber(x) :: number, 0, tonumber(z) :: number), 24)
end
for _, marca in { "EntradaTemplo", "EntradaTumba", "EntradaCampo", "EntradaFundicion", "EntradaNido", "EntradaAbismo", "EntradaCima", "EntradaAtrio", "EntradaNieve", "AltarPoderes", "Forja" } do
	guia(marca, (workspace.Mapa:FindFirstChild(marca) :: BasePart).Position, if string.find(marca, "^Entrada") then 14 else 10)
end
guia("Coliseo", Vector3.new(0, 0, 300), 56)
assert(guias == 33, `sólo leí {guias} lugares del menú`) -- 21 campamentos, 8 puertas de jefe, la del valle, altar, forja y coliseo
local llegadas = {}
for _, p in workspace.Mapa:GetDescendants() do
	local l = p:GetAttribute("Llegada")
	if l then table.insert(llegadas, { donde = l, metas = 0 }) end
end
for _, m in metas do
	m.desde = desde
	for _, l in llegadas do
		if (l.donde - m.donde).Magnitude < 300 then -- el valle mide 260 de largo; de una arena lejana a otra hay más de 500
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
			local camino = PathfindingService:CreatePath(if m.guia then { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false, Costs = { Rio = 6, Grass = 1.5 } }
				else { AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true })
			if pcall(function() camino:ComputeAsync(m.desde, m.donde + lado) end) and camino.Status == Enum.PathStatus.Success then
				local puntos = camino:GetWaypoints()
				local falta = puntos[#puntos].Position - m.donde
				llega = (if m.guia then falta * Vector3.new(1, 0, 1) else falta).Magnitude <= m.alcance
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
return `se llega caminando a los {#metas} lugares ({#llegadas} arenas lejanas, {guias} con «Guíame»)`
