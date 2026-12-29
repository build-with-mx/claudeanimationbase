--!nocheck
-- Las embestidas van a 200 studs por segundo, y la física de Roblox no perdona un tropiezo a esa rapidez: antes, una de cada seis en las ruinas
-- terminaba dando vueltas y alguna salía volando 30 studs. Aquí cuerpos de verdad embisten por el mapa con el módulo del juego.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
workspace:WaitForChild("Mapa", 30)
task.wait(3)
assert(PhysicsService:IsCollisionGroupRegistered("Jugadores") and not PhysicsService:CollisionGroupsAreCollidable("Jugadores", "Jugadores"), "entre jugadores se sigue chocando")

local function nuevoEmpuje() -- el módulo lleva la cuenta de un solo cuerpo (el tuyo): cada uno de éstos, el suyo
--[[incluye src/client/Empuje.luau]]
end

local cuerpos = Instance.new("Folder")
cuerpos.Name, cuerpos.Parent = "Cuerpos", workspace
local todo = RaycastParams.new()
todo.FilterType, todo.FilterDescendantsInstances, todo.RespectCanCollide = Enum.RaycastFilterType.Exclude, { cuerpos }, true
local function suelo(x, z, de)
	local c = workspace:Raycast(Vector3.new(x, de or 40, z), Vector3.new(0, -80, 0), todo)
	return c and c.Position.Y
end
local pared = RaycastParams.new()
pared.FilterType, pared.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Mapa }
local function despejado(de, dir, largo) -- hasta dónde deja el servidor (ver Combate.despejado)
	local c = workspace:Raycast(de, dir * largo, pared)
	if c and math.abs(c.Normal.Y) < 0.6 and not workspace:Raycast(de + Vector3.new(0, 1.4, 0), dir * (largo + 3), pared) then
		c = nil
	end
	return if c then math.max(0, c.Distance - 2) else largo
end
local function cuerpo(pos)
	local m = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	m.Parent = cuerpos
	m:PivotTo(CFrame.new(pos))
	local h = m:FindFirstChildOfClass("Humanoid")
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) -- como los deja el juego
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Jugadores"
		end
	end
	pcall(function()
		m.HumanoidRootPart:SetNetworkOwner(nil)
	end)
	return m
end

local mal, buenas, faltan, masAlto = {}, 0, 0, 0
local function embiste(nombre, x, z, dir, alcance, salto, rivalA)
	local y = suelo(x, z)
	if not y then
		return
	end
	local m = cuerpo(Vector3.new(x, y + 3.2, z))
	local r, Empuje, rival = m.HumanoidRootPart, nuevoEmpuje(), nil
	if rivalA then
		local p = Vector3.new(x, 0, z) + dir * rivalA
		rival = cuerpo(Vector3.new(p.X, (suelo(p.X, p.Z) or y) + 3.2, p.Z)).HumanoidRootPart
	end
	task.wait(1)
	local de = r.Position
	local largo = despejado(de, dir, alcance)
	local cima = y
	for s = 0, largo + 6, 1.5 do
		cima = math.max(cima, suelo(de.X + dir.X * s, de.Z + dir.Z * s, de.Y + 14) or y)
	end
	Empuje.da(m, r, dir * (largo / 0.25) + Vector3.new(0, if salto then 25 else 0, 0), 0.25)
	local desde, alto, gira, empujado = os.clock(), 0, 0, 0
	while os.clock() - desde < 1.7 do
		task.wait()
		alto = math.max(alto, r.Position.Y - 3 - cima)
		if os.clock() - desde > 0.35 then
			gira = math.max(gira, r.AssemblyAngularVelocity.Magnitude)
		end
		if rival then
			empujado = math.max(empujado, rival.AssemblyLinearVelocity.Magnitude)
		end
	end
	local dice = `{nombre} ({math.round(de.X)}, {math.round(de.Z)}) hacia {math.round(math.deg(math.atan2(dir.Z, dir.X)))}°, {math.round(largo)} studs`
	if alto > (if salto then 10 else 2.5) then
		table.insert(mal, `{dice}: subió {math.round(alto)}`)
	elseif gira > 6 then
		table.insert(mal, `{dice}: dio vueltas ({math.round(gira)})`)
	elseif empujado > 8 then
		table.insert(mal, `{dice}: aventó al otro ({math.round(empujado)})`)
	else
		buenas += 1
	end
	masAlto = math.max(masAlto, if salto then 0 else alto)
end
local function lanza(...)
	faltan += 1
	task.spawn(function(...)
		local bien, porque = pcall(embiste, ...)
		if not bien then
			table.insert(mal, tostring(porque))
		end
		faltan -= 1
	end, ...)
end
local azar = Random.new(5)
lanza("otro jugador", 100, 100, Vector3.zAxis, 45, false, 14)
lanza("muñeco del patio", 56.2, -34, -Vector3.zAxis, 45)
for vuelta = 1, 4 do
	for _ = 1, 8 do
		local a = azar:NextNumber(0, math.pi * 2)
		lanza("ruinas", azar:NextNumber(-170, 170), azar:NextNumber(-460, -95), Vector3.new(math.cos(a), 0, math.sin(a)), azar:NextInteger(34, 45), azar:NextInteger(1, 3) == 1)
	end
	while faltan > 0 do
		task.wait(0.1)
	end
	cuerpos:ClearAllChildren()
end
assert(#mal == 0, `{#mal} de {#mal + buenas}: {table.concat(mal, " · ", 1, math.min(4, #mal))}`)
assert(buenas >= 25, `sólo se pudieron probar {buenas}`)
return `{buenas} embestidas por el mapa: ninguna se tropezó; la que más se levantó, {math.round(masAlto * 10) / 10} studs`
