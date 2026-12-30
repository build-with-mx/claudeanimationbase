--!nocheck
-- El valle nevado con cuerpos de verdad: desde donde se llega se camina a cada campamento y a cada cofre (los escalones de nieve se suben sin
-- atorarse), los enemigos tienen los pies en el suelo y, por más que alguien brinque y embista contra los riscos, ni se sale ni se queda
-- atrapado.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local salida = workspace:WaitForChild("Mapa", 30):WaitForChild("SalidaNieve", 30)
assert(salida, "no se construyó el valle")
task.wait(3)

local function nuevoEmpuje() -- el módulo lleva la cuenta de un solo cuerpo: cada uno, el suyo
--[[incluye src/client/Empuje.luau]]
end

local llegada = salida:GetAttribute("Llegada")
local CX, CZ = llegada.X, llegada.Z - 98 -- el centro del valle (server/EscenarioNieve)
local LLANO = Vector3.new(1, 0, 1)
local cuerpos = Instance.new("Folder")
cuerpos.Name, cuerpos.Parent = "Cuerpos", workspace
local solido = RaycastParams.new()
solido.FilterType, solido.FilterDescendantsInstances, solido.RespectCanCollide = Enum.RaycastFilterType.Exclude, { cuerpos, workspace.Enemigos }, true
local function piso(x, z, de)
	return workspace:Raycast(Vector3.new(x, de or 100, z), Vector3.new(0, -160, 0), solido) -- por omisión, desde más arriba que el coloso
end
local function cuerpo(x, z)
	local s = piso(x, z)
	if not s then
		return nil
	end
	local m = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	m.Parent = cuerpos
	m:PivotTo(CFrame.new(s.Position + Vector3.new(0, 3.2, 0)))
	local h = m:FindFirstChildOfClass("Humanoid")
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) -- como los deja el juego
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	h.WalkSpeed, h.UseJumpPower, h.JumpHeight = 20, false, 9
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Jugadores"
		end
	end
	pcall(function()
		m.HumanoidRootPart:SetNetworkOwner(nil)
	end)
	return m, h, m.HumanoidRootPart
end
local function lejos(a, b)
	return ((a - b) * LLANO).Magnitude
end
local function ruta(de, a)
	local c = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false })
	return if pcall(function() c:ComputeAsync(de, a) end) and c.Status == Enum.PathStatus.Success then c:GetWaypoints() else nil
end

local mal, faltan, notas = {}, 0, {}
local function lanza(nombre, f, ...)
	faltan += 1
	task.spawn(function(...)
		local bien, porque = pcall(f, ...)
		if not bien then
			table.insert(mal, `{nombre}: {string.gsub(tostring(porque), "^.-:%d+: ", "")}`) -- sin el nombre del pedazo, que es larguísimo
		end
		faltan -= 1
	end, ...)
end

-- 1. Los enemigos, con los pies en el suelo
local metas, vistos, deAqui = {}, {}, 0
for _, e in workspace.Enemigos:GetChildren() do
	if math.abs(e.Position.X - CX) < 120 and math.abs(e.Position.Z - CZ) < 130 then
		deAqui += 1
		local s = piso(e.Position.X, e.Position.Z, e.Position.Y + 1)
		local pies = e.Position.Y - e.Size.Y / 2
		if not s or math.abs(s.Position.Y - pies) > 1.2 then
			table.insert(mal, `{e.Name} en {e.Position} tiene los pies en {math.round(pies * 10) / 10} y el suelo está en {s and math.round(s.Position.Y * 10) / 10}`)
		end
		local cual = `{e.Name} {math.round(e.Position.X / 60)},{math.round(e.Position.Z / 50)}`
		if not vistos[cual] then
			vistos[cual] = true
			table.insert(metas, { nombre = cual, donde = e.Position, alcance = 7 })
		end
	end
end
assert(deAqui == 18, `en el valle hay {deAqui} enemigos y no 18`)
-- 2. A pie hasta cada campamento y cada cofre
local cofres = 0
for _, p in workspace:GetDescendants() do
	if p:GetAttribute("CofreId") and math.abs(p.Position.X - CX) < 120 and math.abs(p.Position.Z - CZ) < 130 then
		cofres += 1
		table.insert(metas, { nombre = p:GetAttribute("CofreId"), donde = (p.CFrame * CFrame.new(0, 0, -4)).Position, alcance = 3 })
	end
end
assert(cofres == 3, `en el valle hay {cofres} cofres y no 3`)
local masLento, atorones = 0, 0
for i, m in metas do
	lanza(m.nombre, function()
		task.wait(i * 0.15)
		local _, h, r = cuerpo(llegada.X + (i % 5 - 2) * 3, llegada.Z)
		task.wait(1)
		local salio, suyos = os.clock(), 0
		while lejos(r.Position, m.donde) > m.alcance do
			assert(os.clock() - salio < 40, `no llegó: se quedó en {r.Position}, a {math.round(lejos(r.Position, m.donde))} studs`)
			local puntos = assert(ruta(r.Position, m.donde), `no hay camino desde {r.Position}`)
			for _, p in puntos do -- como con la palanca: siempre hacia el punto que sigue, y brincando sólo si algo estorba
				local t, debe = os.clock(), lejos(r.Position, p.Position) / h.WalkSpeed -- de un punto al otro puede haber treinta studs
				while lejos(r.Position, p.Position) > 1.8 and os.clock() - t < debe + 1 do
					h:Move(((p.Position - r.Position) * LLANO).Unit)
					if os.clock() - t > debe + 0.4 then
						h.Jump = true
					end
					task.wait()
				end
				if os.clock() - t >= debe + 1 then
					suyos += 1
					table.insert(notas, `se atoró un momento en ({math.round(r.Position.X)}, {math.round(r.Position.Z)}) rumbo a {m.nombre}`)
					break
				end
				if lejos(r.Position, m.donde) <= m.alcance then
					break
				end
			end
		end
		h:Move(Vector3.zero)
		local tardo = os.clock() - salio
		masLento, atorones = math.max(masLento, tardo), atorones + suyos
		assert(math.abs(r.Position.Y - m.donde.Y) < 9, `terminó en otro piso: {r.Position}`)
		assert(suyos <= 2, `se atoró {suyos} veces en el camino`)
		table.insert(notas, `{m.nombre} {math.round(tardo * 10) / 10}s`)
	end)
end
-- 3. Contra los riscos: brinca y embiste hacia afuera cuatro veces, y luego tiene que haber camino de regreso
local masAlto, probados = 0, 0
for vuelta = 0, 1 do
	for a = 0, 330, 30 do
		lanza(`orilla {a + vuelta * 15}°`, function()
			task.wait(vuelta * 9)
			local dir = Vector3.new(math.cos(math.rad(a + vuelta * 15)), 0, math.sin(math.rad(a + vuelta * 15)))
			local de
			for d = 116, 30, -3 do -- lo más lejos de ese lado adonde se llega caminando
				local s = piso(CX + dir.X * d, CZ + dir.Z * d)
				if s and s.Position.Y <= 14 and ruta(llegada, s.Position + Vector3.new(0, 1, 0)) then
					de = s.Position
					break
				end
			end
			assert(de, "no encontró dónde pararse")
			local m, h, r = cuerpo(de.X, de.Z)
			task.wait(0.8)
			local Empuje = nuevoEmpuje()
			for _ = 1, 4 do
				h.Jump = true
				h:Move(dir)
				task.wait(0.25)
				Empuje.da(m, r, dir * 170 + Vector3.new(0, 25, 0), 0.25)
				task.wait(1)
				masAlto = math.max(masAlto, r.Position.Y - 3)
			end
			h:Move(Vector3.zero)
			task.wait(1.2)
			local p = r.Position
			probados += 1
			assert(p.Y > -4 and math.abs(p.X - CX) < 106 and p.Z - CZ < 121 and p.Z - CZ > -116, `estaba en {de} y se salió: {p}`)
			assert(ruta(p, llegada), `estaba en {de} y quedó atrapado en {p}`)
		end)
	end
end
local inicio = os.clock()
while faltan > 0 and os.clock() - inicio < 70 do
	task.wait(0.2)
end
assert(faltan == 0, `{faltan} sin terminar`)
assert(#mal == 0, `{#mal} mal: {table.concat(mal, " · ", 1, math.min(6, #mal))}`)
table.sort(notas)
return `{deAqui} enemigos con los pies en el suelo; a pie a {#metas} lugares, el más lejano en {math.round(masLento)} s ({atorones} atorones); {probados} contra los riscos y ninguno se sale (lo más alto, {math.round(masAlto)} studs); {table.concat(notas, ", ")}`
