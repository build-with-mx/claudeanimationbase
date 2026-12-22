-- Imitación mínima de Roblox para ejecutar un juego completo (servidor y clientes) sin Studio.
-- NO es Roblox: no hay gráficos, sonido ni física real. Sirve para encontrar errores de lógica.
-- `FUENTES` (lo agrega simular.py) trae el árbol del proyecto con el código de cada script.
local M = {}
local relojReal = os.clock
local T = 0 -- tiempo simulado
M.errores = {}
M.avisos = {}

-- ===== Tipos =====
local V3, CF, C3, V2, UD, UD2 = {}, {}, {}, {}, {}, {}
local function v3(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
V3.__type = "Vector3"
V3.__index = function(a, k)
	if k == "Magnitude" then
		return math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
	elseif k == "Unit" then
		local m = math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
		return v3(a.X / m, a.Y / m, a.Z / m)
	end
	local f = V3.m[k]
	if not f then
		error("Vector3 no tiene " .. tostring(k), 2)
	end
	return f
end
V3.__newindex = function() error("Vector3 no se modifica") end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) return if type(b) == "number" then v3(a.X / b, a.Y / b, a.Z / b) else v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%.1f, %.1f, %.1f", a.X, a.Y, a.Z) end
V3.m = {
	Dot = function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end,
	Cross = function(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end,
	Lerp = function(a, b, t) return a + (b - a) * t end,
}
local Vector3 = { new = v3, zero = v3(), one = v3(1, 1, 1), xAxis = v3(1, 0, 0), yAxis = v3(0, 1, 0), zAxis = v3(0, 0, 1) }

local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x = x, y = y, z = z, a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, i = i }, CF)
end
CF.__type = "CFrame"
CF.__index = function(s, k)
	if k == "Position" then return v3(s.x, s.y, s.z)
	elseif k == "X" then return s.x elseif k == "Y" then return s.y elseif k == "Z" then return s.z
	elseif k == "LookVector" then return v3(-s.c, -s.f, -s.i)
	elseif k == "RightVector" then return v3(s.a, s.d, s.g)
	elseif k == "UpVector" then return v3(s.b, s.e, s.h)
	elseif k == "Rotation" then return cf(0, 0, 0, s.a, s.b, s.c, s.d, s.e, s.f, s.g, s.h, s.i) end
	local f = CF.m[k]
	if not f then error("CFrame no tiene " .. tostring(k), 2) end
	return f
end
local function rotar(s, v)
	return v3(s.a * v.X + s.b * v.Y + s.c * v.Z, s.d * v.X + s.e * v.Y + s.f * v.Z, s.g * v.X + s.h * v.Y + s.i * v.Z)
end
CF.__mul = function(p, q)
	if getmetatable(q) == V3 then
		local r = rotar(p, q)
		return v3(r.X + p.x, r.Y + p.y, r.Z + p.z)
	end
	local t = rotar(p, v3(q.x, q.y, q.z))
	return cf(t.X + p.x, t.Y + p.y, t.Z + p.z,
		p.a * q.a + p.b * q.d + p.c * q.g, p.a * q.b + p.b * q.e + p.c * q.h, p.a * q.c + p.b * q.f + p.c * q.i,
		p.d * q.a + p.e * q.d + p.f * q.g, p.d * q.b + p.e * q.e + p.f * q.h, p.d * q.c + p.e * q.f + p.f * q.i,
		p.g * q.a + p.h * q.d + p.i * q.g, p.g * q.b + p.h * q.e + p.i * q.h, p.g * q.c + p.h * q.f + p.i * q.i)
end
CF.__add = function(p, v) return cf(p.x + v.X, p.y + v.Y, p.z + v.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i) end
CF.__sub = function(p, v) return p + -v end
CF.__eq = function(p, q)
	for _, k in { "x", "y", "z", "a", "b", "c", "d", "e", "f", "g", "h", "i" } do
		if rawget(p, k) ~= rawget(q, k) then return false end
	end
	return true
end
local function normal(p) -- vuelve a dejar los ejes perpendiculares tras mezclar
	local r = v3(p.a, p.d, p.g).Unit
	local u = v3(p.b, p.e, p.h)
	u = (u - r * r:Dot(u)).Unit
	local b = r:Cross(u)
	return cf(p.x, p.y, p.z, r.X, u.X, b.X, r.Y, u.Y, b.Y, r.Z, u.Z, b.Z)
end
CF.m = {
	Lerp = function(p, q, t)
		local r = {}
		for _, k in { "x", "y", "z", "a", "b", "c", "d", "e", "f", "g", "h", "i" } do
			r[k] = rawget(p, k) + (rawget(q, k) - rawget(p, k)) * t
		end
		if math.abs(r.a) + math.abs(r.d) + math.abs(r.g) < 1e-6 or math.abs(r.b) + math.abs(r.e) + math.abs(r.h) < 1e-6 then return q end
		return normal(r)
	end,
	VectorToWorldSpace = function(p, v) return rotar(p, v) end,
	Inverse = function(p)
		local r = cf(0, 0, 0, p.a, p.d, p.g, p.b, p.e, p.h, p.c, p.f, p.i)
		local t = rotar(r, v3(p.x, p.y, p.z))
		return cf(-t.X, -t.Y, -t.Z, p.a, p.d, p.g, p.b, p.e, p.h, p.c, p.f, p.i)
	end,
	PointToObjectSpace = function(p, v) return p:Inverse() * v end,
}
local CFrame = {}
function CFrame.new(x, y, z)
	if x == nil then return cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if type(x) == "table" then x, y, z = x.X, x.Y, x.Z end
	return cf(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
function CFrame.Angles(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return cf(0, 0, 0, 1, 0, 0, 0, cx, -sx, 0, sx, cx) * cf(0, 0, 0, cy, 0, sy, 0, 1, 0, -sy, 0, cy) * cf(0, 0, 0, cz, -sz, 0, sz, cz, 0, 0, 0, 1)
end
function CFrame.lookAt(p, q)
	local d = q - p
	if d.Magnitude < 1e-9 then return CFrame.new(p) end
	local b = -d.Unit
	local r = v3(0, 1, 0):Cross(b)
	r = if r.Magnitude < 1e-6 then v3(1, 0, 0) else r.Unit
	local u = b:Cross(r)
	return cf(p.X, p.Y, p.Z, r.X, u.X, b.X, r.Y, u.Y, b.Y, r.Z, u.Z, b.Z)
end
CFrame.identity = CFrame.new()

local function simple(mt, nombre, campos, metodos)
	mt.__type = nombre
	mt.__index = function(_, k)
		local f = metodos and metodos[k]
		if f == nil then error(nombre .. " no tiene " .. tostring(k), 2) end
		return f
	end
	return function(...)
		local t, a = {}, { ... }
		for i, c in campos do t[c] = a[i] or 0 end
		return setmetatable(t, mt)
	end
end
local c3
c3 = simple(C3, "Color3", { "R", "G", "B" }, { Lerp = function(a, b, t) return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end })
local Color3 = { new = c3, fromRGB = function(r, g, b) return c3((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end }
local v2 = simple(V2, "Vector2", { "X", "Y" })
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
local ud = simple(UD, "UDim", { "Scale", "Offset" })
local ud2 = simple(UD2, "UDim2", { "X", "Y" })
local UDim2 = {
	new = function(a, b, c, d) return ud2(ud(a, b), ud(c, d)) end,
	fromScale = function(x, y) return ud2(ud(x, 0), ud(y, 0)) end,
	fromOffset = function(x, y) return ud2(ud(0, x), ud(0, y)) end,
}
local function datos(nombre)
	local mt = { __type = nombre }
	return { new = function(...) return setmetatable({ ... }, mt) end }
end
local RandomMT = { __type = "Random" }
RandomMT.__index = RandomMT
local function azarNuevo(semilla)
	return setmetatable({ s = (semilla or math.random(1, 2 ^ 30)) % 2147483647 + 1 }, RandomMT)
end
function RandomMT:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local f = self.s / 2147483647
	return if a then a + (b - a) * f else f
end
function RandomMT:NextInteger(a, b) return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1))) end
function RandomMT:NextUnitVector()
	local z, a = self:NextNumber(-1, 1), self:NextNumber(0, 2 * math.pi)
	local r = math.sqrt(1 - z * z)
	return v3(r * math.cos(a), r * math.sin(a), z)
end

local enums = {}
local Enum = setmetatable({}, { __index = function(_, tipo)
	enums[tipo] = enums[tipo] or setmetatable({}, { __index = function(t, k)
		local item = setmetatable({ Name = k, Value = 200, EnumType = tipo }, { __type = "EnumItem", __tostring = function() return "Enum." .. tipo .. "." .. k end })
		rawset(t, k, item)
		return item
	end })
	return enums[tipo]
end })

local function tipoDe(x)
	local mt = type(x) == "table" and getmetatable(x)
	return if mt and mt.__type then mt.__type else type(x)
end

-- ===== Hilos: cada uno pertenece al servidor o a un cliente =====
local lado: any = "servidor"
local ladoDe = setmetatable({}, { __mode = "k" })
local cola = {}
M.lado = function() return lado end

local function correr(co, ...)
	local antes = lado
	lado = ladoDe[co] or lado
	local ok, err = coroutine.resume(co, ...)
	lado = antes
	if not ok then
		local texto = tostring(err) .. "\n" .. debug.traceback(co)
		if #M.errores < 12 then table.insert(M.errores, texto) end
	end
end
local function lanzarEn(l, f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	ladoDe[co] = ladoDe[co] or l
	correr(co, ...)
	return co
end
M.lanzarEn = lanzarEn
local orden = 0
local function programar(cuando, co, ...)
	orden += 1
	table.insert(cola, { cuando = cuando, orden = orden, co = co, args = table.pack(...), desde = T })
end
local task = {}
function task.spawn(f, ...) return lanzarEn(lado, f, ...) end
function task.defer(f, ...) return task.delay(0, f, ...) end
function task.delay(s, f, ...)
	if type(f) ~= "function" then error("task.delay necesita una función") end
	local co = coroutine.create(f)
	ladoDe[co] = lado
	programar(T + (s or 0), co, ...)
	return co
end
function task.wait(s)
	local co = coroutine.running()
	ladoDe[co] = ladoDe[co] or lado
	local desde = T
	programar(T + math.max(s or 0, 1e-4), co)
	coroutine.yield()
	return T - desde
end
function task.cancel(co) for i, c in cola do if c.co == co then table.remove(cola, i) return end end end
M.task = task

-- ===== Señales =====
local Senal = { __type = "RBXScriptSignal" }
Senal.__index = Senal
local function senal() return setmetatable({ c = {} }, Senal) end
function Senal:Connect(f)
	local con = { f = f, lado = lado, Connected = true }
	function con.Disconnect(x)
		x.Connected = false
		local i = table.find(self.c, x)
		if i then table.remove(self.c, i) end
	end
	table.insert(self.c, con)
	return con
end
function Senal:Once(f)
	local con
	con = self:Connect(function(...) con:Disconnect() f(...) end)
	return con
end
function Senal:Wait()
	local co = coroutine.running()
	self:Once(function(...) correr(co, ...) end)
	return coroutine.yield()
end
function Senal:Fire(...)
	if #self.c == 0 then return end
	for _, con in table.clone(self.c) do
		if con.Connected then lanzarEn(con.lado, con.f, ...) end
	end
end

-- ===== Instancias =====
local Inst = { __type = "Instance" }
local PADRES = {
	Part = "BasePart", SpawnLocation = "BasePart", TextLabel = "GuiObject", TextButton = "GuiButton", Frame = "GuiObject", ScrollingFrame = "GuiObject",
	GuiButton = "GuiObject", ScreenGui = "LayerCollector", BillboardGui = "LayerCollector",
}
local SENALES = {}
for _, s in { "ChildAdded", "ChildRemoved", "AttributeChanged", "Died", "HealthChanged", "CharacterAdded", "CharacterRemoving", "PlayerAdded", "PlayerRemoving",
	"OnServerEvent", "OnClientEvent", "Pressed", "Released", "Activated", "Triggered", "Heartbeat", "PreSimulation", "PreRender", "Ended", "Completed", "Changed", "Touched" } do
	SENALES[s] = true
end
local NIL = {} -- propiedades que pueden valer nil sin que sea un error
for _, k in { "Parent", "Character", "PrimaryPart", "Adornee", "CurrentCamera", "SelectedObject", "LocalPlayer" } do NIL[k] = true end
local POR_CLASE = {
	BasePart = function(p)
		p.CFrame, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.AssemblyLinearVelocity = CFrame.new(), v3(4, 1, 2), 0, false, true, true, v3()
		p.Shape, p.Color, p.Material = Enum.PartType.Block, c3(0.6, 0.6, 0.6), Enum.Material.Plastic
	end,
	Humanoid = function(p) p.Health, p.MaxHealth, p.WalkSpeed, p.JumpHeight, p.AutoRotate, p.MoveDirection = 100, 100, 16, 7.2, true, v3() end,
	GuiObject = function(p) p.Visible, p.Size, p.Position, p.Text, p.BackgroundTransparency, p.TextTransparency, p.TextStrokeTransparency = true, UDim2.new(), UDim2.new(), "", 0, 0, 1 end,
	AnimationConstraint = function(p) p.Transform = CFrame.new() end,
	Animator = function(p) p.EvaluationThrottled = false end,
	Attachment = function(p) p.Position = v3() end,
	IntValue = function(p) p.Value = 0 end,
	PointLight = function(p) p.Enabled, p.Brightness = true, 1 end,
	ProximityPrompt = function(p) p.Enabled = true end,
	BillboardGui = function(p) p.Enabled, p.StudsOffset = true, v3() end,
	Sound = function(p) p.Volume = 0.5 end,
	ParticleEmitter = function(p) p.Enabled = true end,
	Player = function(p) p.DisplayName = "" end,
	Tool = function(p) p.RequiresHandle, p.CanBeDropped, p.ManualActivationOnly, p.Enabled, p.ToolTip = true, true, false, true, "" end,
}
M.instancias = 0
local crear
local function esA(clase, buscada)
	if buscada == "Instance" then return true end
	local c = clase
	while c do
		if c == buscada then return true end
		c = PADRES[c]
	end
	return false
end
function crear(clase, nombre)
	local d = { clase = clase, p = { Name = nombre or clase }, hijos = {}, sen = {}, atr = {}, atrSen = {}, propSen = {}, padre = nil }
	local c = clase
	while c do
		if POR_CLASE[c] then POR_CLASE[c](d.p) end
		c = PADRES[c]
	end
	M.instancias += 1
	d.casilla = M.instancias
	return setmetatable({ d = d }, Inst)
end
local function hijoLlamado(d, nombre)
	for _, h in d.hijos do if h.d.p.Name == nombre then return h end end
	return nil
end
local met = {}
local function senalDe(d, k)
	d.sen[k] = d.sen[k] or senal()
	return d.sen[k]
end
Inst.__index = function(self, k)
	local d = rawget(self, "d")
	if k == "Parent" then return d.padre end
	if k == "ClassName" then return d.clase end
	local f = met[d.clase] and met[d.clase][k]
	if f then return f end
	if d.p[k] ~= nil then return d.p[k] end
	if k == "Position" and d.p.CFrame then return d.p.CFrame.Position end
	if SENALES[k] then return senalDe(d, k) end
	f = met.Instance[k]
	if f then return f end
	if NIL[k] then return nil end
	local h = hijoLlamado(d, k)
	if h then return h end
	error(`{d.clase} "{d.p.Name}" no tiene "{tostring(k)}" (en el simulador)`, 2)
end
local function ponerPadre(self, nuevo)
	local d = self.d
	if d.muerto and nuevo then error("La propiedad Parent está bloqueada: " .. d.p.Name) end
	local viejo = d.padre
	if viejo == nuevo then return end
	if viejo then
		local i = table.find(viejo.d.hijos, self)
		if i then table.remove(viejo.d.hijos, i) end
		d.padre = nil
		if viejo.d.sen.ChildRemoved then viejo.d.sen.ChildRemoved:Fire(self) end
	end
	d.padre = nuevo
	if nuevo then
		table.insert(nuevo.d.hijos, self)
		if nuevo.d.sen.ChildAdded then nuevo.d.sen.ChildAdded:Fire(self) end
	end
end
Inst.__newindex = function(self, k, v)
	local d = rawget(self, "d")
	if k == "Parent" then return ponerPadre(self, v) end
	if type(v) == "number" and v ~= v then error("NaN en " .. d.p.Name .. "." .. k, 2) end
	if (k == "Position" or k == "WorldPosition") and d.p.CFrame then
		d.p.CFrame = d.p.CFrame.Rotation + v
		return
	end
	if d.clase == "Humanoid" and k == "Health" then
		if d.p.Health <= 0 then return end
		v = math.clamp(v, 0, d.p.MaxHealth)
		if v == d.p.Health then return end
		d.p.Health = v
		senalDe(d, "HealthChanged"):Fire(v)
		if v <= 0 then senalDe(d, "Died"):Fire() end
		return
	end
	if d.clase == "UserInputService" or d.p[k] ~= v then
		d.p[k] = v
		if d.propSen[k] then d.propSen[k]:Fire() end
	end
end
Inst.__tostring = function(self) return self.d.p.Name end

local servicios = {}
local I = {}
met.Instance = I
function I:IsA(c) return esA(self.d.clase, c) end
function I:GetChildren() return table.clone(self.d.hijos) end
function I:GetDescendants()
	local r = {}
	local function baja(x) for _, h in x.d.hijos do table.insert(r, h) baja(h) end end
	baja(self)
	return r
end
function I:FindFirstChild(n, rec)
	local h = hijoLlamado(self.d, n)
	if h or not rec then return h end
	for _, x in self:GetDescendants() do if x.d.p.Name == n then return x end end
	return nil
end
function I:FindFirstChildOfClass(c) for _, h in self.d.hijos do if h.d.clase == c then return h end end return nil end
function I:WaitForChild(n, limite)
	local desde = T
	while true do
		local h = hijoLlamado(self.d, n)
		if h then return h end
		if limite and T - desde > limite then return nil end
		if T - desde > 30 then error("WaitForChild infinito: " .. self.d.p.Name .. "." .. n) end
		task.wait(0.03)
	end
end
function I:IsDescendantOf(o)
	local p = self.d.padre
	while p do if p == o then return true end p = p.d.padre end
	return false
end
function I:Destroy()
	if self.d.muerto then return end
	self:ClearAllChildren()
	ponerPadre(self, nil)
	self.d.muerto = true
end
function I:ClearAllChildren() for _, h in table.clone(self.d.hijos) do h:Destroy() end end
function I:GetAttribute(k) return self.d.atr[k] end
function I:SetAttribute(k, v)
	if self.d.atr[k] == v then return end
	self.d.atr[k] = v
	if self.d.atrSen[k] then self.d.atrSen[k]:Fire() end
	if self.d.sen.AttributeChanged then self.d.sen.AttributeChanged:Fire(k) end
end
function I:GetAttributeChangedSignal(k) self.d.atrSen[k] = self.d.atrSen[k] or senal() return self.d.atrSen[k] end
function I:GetPropertyChangedSignal(k) self.d.propSen[k] = self.d.propSen[k] or senal() return self.d.propSen[k] end
-- Herramientas (Tool): equipar una guarda las demás en la mochila, como en Roblox.
met.Humanoid = {
	UnequipTools = function(h)
		local c = h.Parent
		local j = c and servicios.Players:FindFirstChild(c.Name)
		local bolsa = j and j:FindFirstChildOfClass("Backpack")
		for _, t in c and c:GetChildren() or {} do
			if t.d.clase == "Tool" and bolsa then t.Parent = bolsa end
		end
	end,
	EquipTool = function(h, t)
		if not h.Parent or not h.Parent:IsDescendantOf(servicios.Workspace) or h.Health <= 0 then return end
		if t.Parent == h.Parent then return end
		h:UnequipTools()
		t.Parent = h.Parent
	end,
}
met.Model = { PivotTo = function(self, c)
	local r = self:FindFirstChild("HumanoidRootPart")
	if r then r.CFrame = c end
end }
M.emisiones = {}
met.ParticleEmitter = { Emit = function(e, n)
	if M.grabando then
		local q, c = e.d.p, e.d.p.Color
		local p = e.Parent.Position
		local tam, col = q.Size[1], c[1]
		table.insert(M.emisiones, { t = T, p = { p.X, p.Y, p.Z }, n = n, v = q.Speed[2] or q.Speed[1], s = tam[1].fake or tam[1][2], c = { col.R, col.G, col.B }, c2 = if c[2] then { c[2].R, c[2].G, c[2].B } else nil,
			vida = q.Lifetime[2] or q.Lifetime[1], humo = string.find(q.Texture, "smoke") ~= nil, g = q.Acceleration.Y })
	end
end }
met.Sound = { Play = function() M.sonidos = (M.sonidos or 0) + 1 end, Stop = function() end }

-- ===== Remotos =====
met.RemoteEvent = {
	FireServer = function(self, ...)
		assert(lado ~= "servidor", "FireServer desde el servidor")
		senalDe(self.d, "OnServerEvent"):Fire(lado, ...)
	end,
	FireClient = function(self, j, ...)
		assert(lado == "servidor", "FireClient desde un cliente")
		if not M.clientes[j] then return end
		local s, hubo = senalDe(self.d, "OnClientEvent"), false
		for _, con in table.clone(s.c) do
			if con.lado == j then hubo = true lanzarEn(j, con.f, ...) end
		end
		if not hubo then -- Roblox guarda los mensajes hasta que alguien los escucha
			local args = table.pack(...)
			table.insert(M.guardados, { evento = self, j = j, args = args, desde = T })
		end
	end,
}
M.guardados = {}
M.clientes = {}

-- ===== Servicios =====
local game = crear("DataModel", "game")
local function servicio(nombre, clase)
	local s = crear(clase or nombre, nombre)
	s.Parent = game
	servicios[nombre] = s
	return s
end
local workspace = servicio("Workspace")
local Players = servicio("Players")
local terreno = crear("Terrain")
terreno.Parent = workspace
local camara = crear("Camera")
camara.d.p.CFrame, camara.d.p.ViewportSize = CFrame.new(0, 20, 60), v2(1280, 720)
workspace.d.p.CurrentCamera = camara
for _, s in { "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "Lighting", "SoundService", "GuiService" } do servicio(s) end
met.DataModel = {
	GetService = function(_, n) return servicios[n] or error("Servicio sin imitar: " .. n) end,
	BindToClose = function(_, f) M.alCerrar = f end,
}
game.d.p.JobId = "servidor-1"
M.game, M.workspace, M.Players = game, workspace, Players

servicio("RunService")
local pasosRender = {}
local porLado = {}
met.RunService = setmetatable({
	IsServer = function() return lado == "servidor" end,
	IsClient = function() return lado ~= "servidor" end,
	IsStudio = function() return M.studio == true end,
	BindToRenderStep = function(_, _, _, f) table.insert(pasosRender, { f = f, lado = lado }) end,
}, nil)
servicio("Debris")
met.Debris = { AddItem = function(_, x, t) task.delay(t or 10, function() x:Destroy() end) end }
servicio("TweenService")
local animando = {}
local function mezcla(a, b, t)
	if type(a) == "number" then return a + (b - a) * t end
	if getmetatable(a) == UD2 then
		return UDim2.new(mezcla(a.X.Scale, b.X.Scale, t), mezcla(a.X.Offset, b.X.Offset, t), mezcla(a.Y.Scale, b.Y.Scale, t), mezcla(a.Y.Offset, b.Y.Offset, t))
	end
	return a:Lerp(b, t)
end
met.TweenService = { Create = function(_, o, info, meta)
	local tw = { Completed = senal(), vivo = true }
	function tw.Play()
		local desde = {}
		for k in meta do desde[k] = o[k] end
		table.insert(animando, { o = o, meta = meta, desde = desde, t0 = T, dur = info.t, dir = info.dir, estilo = info.estilo, tw = tw })
	end
	function tw.Cancel() tw.vivo = false end
	return tw
end }
local function pasoAnimaciones()
	for i = #animando, 1, -1 do
		local a = animando[i]
		local f = math.clamp((T - a.t0) / a.dur, 0, 1)
		if a.tw.vivo and not a.o.d.muerto then
			local e = a.estilo
			local g = if e == Enum.EasingStyle.Linear then f elseif a.dir == Enum.EasingDirection.In then f * f else 1 - (1 - f) * (1 - f)
			for k, v in a.meta do a.o[k] = if f >= 1 then v else mezcla(a.desde[k], v, g) end
		else
			f = 1
		end
		if f >= 1 then table.remove(animando, i) a.tw.Completed:Fire() end
	end
end
servicio("HttpService")
met.HttpService = { GenerateGUID = function() return "guid" .. math.random(1e9) end }
servicio("StarterGui")
met.StarterGui = { SetCoreGuiEnabled = function() end }
met.GuiService = { GetGuiInset = function() return v2(0, 58) end }
servicio("UserInputService")
servicios.UserInputService.d.p.PreferredInput = Enum.PreferredInput.Touch
met.UserInputService = {
	GetFocusedTextBox = function() return nil end,
	GetMouseLocation = function() return M.raton or v2(640, 360) end,
	IsMouseButtonPressed = function() return false end,
}
met.PlayerGui = { GetGuiObjectsAtPosition = function() return {} end }
met.Camera = { ViewportPointToRay = function(s) return { Origin = s.CFrame.Position, Direction = s.CFrame.LookVector } end }
Players.d.p.CharacterAutoLoads = true
met.Players = {
	GetPlayers = function(s) local r = {} for _, h in s.d.hijos do if h.d.clase == "Player" then table.insert(r, h) end end return r end,
	GetPlayerByUserId = function(s, id) for _, h in s.d.hijos do if h.d.p.UserId == id then return h end end return nil end,
}

-- DataStore de mentira: guarda copias (como el de verdad) y puede fallar a propósito.
M.almacen, M.userIds, M.fallosDatos, M.escrituras = {}, {}, 0, 0
local function copia(x, camino)
	local t = type(x)
	if t == "table" then
		assert(getmetatable(x) == nil, "No se puede guardar un objeto de Roblox en " .. camino)
		local r = {}
		for k, v in x do r[k] = copia(v, camino .. "." .. tostring(k)) end
		return r
	end
	assert(t ~= "function" and t ~= "thread" and not (t == "number" and x ~= x), "Dato imposible de guardar en " .. camino)
	return x
end
M.copia = copia
servicio("DataStoreService")
met.DataStoreService = { GetDataStore = function(_, nombre)
	M.almacen[nombre] = M.almacen[nombre] or {}
	local t = M.almacen[nombre]
	return { UpdateAsync = function(_, clave, f)
		task.wait(0.15)
		if M.fallosDatos > 0 then M.fallosDatos -= 1 error("DataStore caído (a propósito)") end
		local nuevo, ids = f(if t[clave] then copia(t[clave], clave) else nil)
		if nuevo == nil then return nil end
		M.escrituras += 1
		t[clave] = copia(nuevo, clave)
		M.userIds[clave] = ids
		return copia(nuevo, clave)
	end }
end }

-- ===== Espacio: rayos contra cajas y esferas =====
local rejilla, contados
local CELDA = 40
local function armarRejilla(raices)
	rejilla = {}
	contados = 0
	for _, raiz in raices do
		for _, p in raiz:GetDescendants() do
			if p:IsA("BasePart") and p.d.p.CanQuery then
				local c, s = p.d.p.CFrame, p.d.p.Size
				local r = s.Magnitude / 2
				local info = { p = p, inv = c:Inverse(), cf = c, m = s / 2 }
				contados += 1
				-- límites reales de la caja girada, vista desde arriba
				local ex = math.abs(c.a) * s.X / 2 + math.abs(c.b) * s.Y / 2 + math.abs(c.c) * s.Z / 2
				local ez = math.abs(c.g) * s.X / 2 + math.abs(c.h) * s.Y / 2 + math.abs(c.i) * s.Z / 2
				for x = math.floor((c.x - ex) / CELDA), math.floor((c.x + ex) / CELDA) do
					for z = math.floor((c.z - ez) / CELDA), math.floor((c.z + ez) / CELDA) do
						local k = x * 10000 + z
						rejilla[k] = rejilla[k] or {}
						table.insert(rejilla[k], info)
					end
				end
			end
		end
	end
end
M.rayosLanzados = 0
met.Workspace = {
	GetServerTimeNow = function() return M.HORA0 + T end,
	BulkMoveTo = function(_, ps, cs) for i, p in ps do p.d.p.CFrame = cs[i] end end,
	Raycast = function(_, o, d, params)
		M.rayosLanzados += 1
		if not rejilla then armarRejilla(params.FilterDescendantsInstances) end
		local mejor, quien = 1.0000001, nil
		local visto = {}
		local pasos = math.max(1, math.ceil(math.max(math.abs(d.X), math.abs(d.Z)) / (CELDA / 2)))
		for s = 0, pasos do
			local k = math.floor((o.X + d.X * s / pasos) / CELDA) * 10000 + math.floor((o.Z + d.Z * s / pasos) / CELDA)
			for _, info in rejilla[k] or {} do
				if not visto[info] then
					visto[info] = true
					local lo, ld = info.inv * o, rotar(info.inv, d)
					local t0, t1 = -math.huge, math.huge
					for _, e in { "X", "Y", "Z" } do
						local a, b, m = lo[e], ld[e], info.m[e]
						if math.abs(b) < 1e-9 then
							if math.abs(a) > m then t0, t1 = 1, 0 end
						else
							local u, w = (-m - a) / b, (m - a) / b
							if u > w then u, w = w, u end
							t0, t1 = math.max(t0, u), math.min(t1, w)
						end
					end
					if t0 <= t1 and t0 >= 0 and t0 < mejor then mejor, quien = t0, info.p end
				end
			end
		end
		return if quien then { Instance = quien, Position = o + d * mejor, Normal = v3(0, 1, 0), Distance = d.Magnitude * mejor } else nil
	end,
}

-- ===== Jugadores =====
local JUNTAS = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "RightHip", "RightKnee", "LeftHip", "LeftKnee" }
met.Player = { LoadCharacterAsync = function(j)
	local viejo = j.d.p.Character
	if viejo then viejo:Destroy() end
	task.wait(0.05)
	local c = crear("Model", j.d.p.Name)
	local raiz = crear("Part", "HumanoidRootPart")
	raiz.CFrame = CFrame.new(0, 3.5, 40)
	raiz.Parent = c
	local mano = crear("Part", "RightHand")
	mano.Parent = c
	for _, n in JUNTAS do local a = crear("AnimationConstraint", n) a.Parent = mano end
	local h = crear("Humanoid")
	h.Parent = c
	crear("Animator").Parent = h
	local bolsa = j:FindFirstChildOfClass("Backpack") -- Roblox entrega una mochila nueva en cada aparición
	if bolsa then bolsa:Destroy() end
	crear("Backpack").Parent = j
	j.d.p.Character = c
	senalDe(j.d, "CharacterAdded"):Fire(c) -- se avisa antes de meter el personaje al mundo
	c.Parent = workspace
end }

local moduloDe = setmetatable({}, { __mode = "k" })
local cargados = {}
local function entorno(script)
	local env = {
		game = game, workspace = workspace, script = script, task = task, Enum = Enum, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3,
		Vector2 = { new = v2, zero = v2(0, 0) }, UDim = { new = ud }, UDim2 = UDim2, Random = { new = azarNuevo },
		Instance = { new = function(c) return crear(c) end },
		RaycastParams = { new = function() return {} end },
		TweenInfo = { new = function(t, estilo, dir) return { t = t or 1, estilo = estilo, dir = dir } end },
		ColorSequence = datos("ColorSequence"), NumberSequence = datos("NumberSequence"), NumberSequenceKeypoint = datos("NumberSequenceKeypoint"), NumberRange = datos("NumberRange"),
		typeof = tipoDe, warn = function(...)
			local t = {}
			for _, x in { ... } do table.insert(t, tostring(x)) end
			table.insert(M.avisos, table.concat(t, " "))
		end, print = function() end,
		os = { clock = function() return T end, time = function() return math.floor(M.HORA0 + T) end, date = os.date },
		tostring = tostring, require = nil,
	}
	env.require = function(m)
		local l = if lado == "servidor" then "servidor" else lado
		cargados[l] = cargados[l] or {}
		if cargados[l][m] == nil then
			local f, err = loadstring(moduloDe[m], "=" .. m.Name)
			if not f then error(err) end
			setfenv(f, entorno(m))
			cargados[l][m] = f()
		end
		return cargados[l][m]
	end
	return setmetatable(env, { __index = getfenv(0) })
end
-- Players.LocalPlayer y las señales de RunService dependen de quién pregunta
local indice = Inst.__index
Inst.__index = function(self, k)
	if self == Players and k == "LocalPlayer" then return if lado == "servidor" then nil else lado end
	return indice(self, k)
end

local function poner(nodo, padre)
	local yaEsta = if padre == game then servicios[nodo.name] else nil
	local x = yaEsta or crear(nodo.className, nodo.name)
	if not yaEsta then x.Parent = padre end
	if nodo.fuente then moduloDe[x] = nodo.fuente end
	for _, h in nodo.children or {} do poner(h, x) end
	return x
end
local function ejecutar(script, l)
	local f, err = loadstring(moduloDe[script], "=" .. script.Name)
	assert(f, err)
	setfenv(f, entorno(script))
	lanzarEn(l, f)
end

-- ===== Uso =====
M.HORA0 = 1.8e9
M.fisica = {} -- funciones (dt) que mueven a los robots
function M.iniciar(fuentes)
	for _, h in fuentes.children do poner(h, game) end
	for _, x in servicios.ServerScriptService:GetDescendants() do
		if x.d.clase == "Script" then ejecutar(x, "servidor") end
	end
end
function M.modulo(camino) -- carga un ModuleScript del servidor para las pruebas unitarias
	local x = game
	for _, n in string.split(camino, "/") do x = if x == game then servicios[n] else x:FindFirstChild(n) end
	return entorno(x).require(x)
end
local id = 1000
function M.entrar(nombre, userId)
	id += 1
	local j = crear("Player", nombre)
	j.d.p.UserId, j.d.p.DisplayName = userId or id, nombre
	M.clientes[j] = true
	crear("PlayerGui").Parent = j
	local ps = crear("Folder", "PlayerScripts")
	ps.Parent = j
	j.Parent = Players
	for _, h in servicios.StarterPlayer:FindFirstChild("StarterPlayerScripts"):GetChildren() do
		local x = crear(h.d.clase, h.d.p.Name)
		moduloDe[x] = moduloDe[h]
		x.Parent = ps
	end
	lanzarEn("servidor", function() senalDe(Players.d, "PlayerAdded"):Fire(j) end)
	for _, x in ps:GetChildren() do if x.d.clase == "LocalScript" then ejecutar(x, j) end end
	return j
end
function M.salir(j)
	lanzarEn("servidor", function() senalDe(Players.d, "PlayerRemoving"):Fire(j) end)
	M.clientes[j] = nil
	if j.d.p.Character then j.d.p.Character:Destroy() end
	j.Parent = nil
	-- sus hilos y conexiones dejan de existir
	for i = #cola, 1, -1 do if ladoDe[cola[i].co] == j then table.remove(cola, i) end end
	for _, s in { "PreRender", "PreSimulation", "Heartbeat" } do
		local x = senalDe(servicios.RunService.d, s)
		for i = #x.c, 1, -1 do if x.c[i].lado == j then table.remove(x.c, i) end end
	end
	for i = #pasosRender, 1, -1 do if pasosRender[i].lado == j then table.remove(pasosRender, i) end end
	for _, r in servicios.ReplicatedStorage:FindFirstChild("Remotos"):GetChildren() do
		local x = senalDe(r.d, "OnClientEvent")
		for i = #x.c, 1, -1 do if x.c[i].lado == j then table.remove(x.c, i) end end
	end
end
function M.pulsar(j, nombre)
	local a = j.PlayerScripts:FindFirstChild("Combate"):FindFirstChild(nombre)
	senalDe(a.d, "Pressed"):Fire()
	senalDe(a.d, "Released"):Fire()
end
-- La barra de objetos de Roblox: tocar una casilla saca o guarda esa herramienta.
function M.barra(j)
	local lista = {}
	for _, x in { j.Character, j:FindFirstChildOfClass("Backpack") } do
		for _, t in x and x:GetChildren() or {} do if t.d.clase == "Tool" then table.insert(lista, t) end end
	end
	return lista
end
function M.tocarBarra(j, texto)
	for _, t in M.barra(j) do
		if string.find(t.Name, texto, 1, true) then
			local h = j.Character:FindFirstChildOfClass("Humanoid")
			lanzarEn("servidor", function() if t.Parent == j.Character then h:UnequipTools() else h:EquipTool(t) end end)
			return t
		end
	end
	return nil
end
function M.usarHerramienta(j) -- clic o toque con una herramienta en la mano
	local t = j.Character:FindFirstChildOfClass("Tool")
	if t and not t.ManualActivationOnly then senalDe(t.d, "Activated"):Fire() end
	return t
end
function M.remoto(j, nombre, ...) -- como un tramposo: manda lo que quiera
	local args = table.pack(...)
	lanzarEn(j, function() servicios.ReplicatedStorage.Remotos:FindFirstChild(nombre):FireServer(table.unpack(args, 1, args.n)) end)
end
function M.tiempo() return T end
local PASO = 1 / 30
M.peorPaso = 0
function M.avanzar(segundos, hasta)
	local fin = T + segundos
	while T < fin do
		local real = relojReal()
		T += PASO
		local listos = {}
		for i = #cola, 1, -1 do
			if cola[i].cuando <= T then
				table.insert(listos, cola[i])
				cola[i] = cola[#cola]
				cola[#cola] = nil
			end
		end
		table.sort(listos, function(a, b) return if a.cuando == b.cuando then a.orden < b.orden else a.cuando < b.cuando end)
		for _, x in listos do if coroutine.status(x.co) == "suspended" then correr(x.co, table.unpack(x.args, 1, x.args.n)) end end
		for i = #M.guardados, 1, -1 do
			local g = M.guardados[i]
			for _, con in senalDe(g.evento.d, "OnClientEvent").c do
				if con.lado == g.j then
					table.remove(M.guardados, i)
					lanzarEn(g.j, con.f, table.unpack(g.args, 1, g.args.n))
					break
				end
			end
		end
		pasoAnimaciones()
		-- el Animator de Roblox vuelve a poner la pose base en cada cuadro
		for _, j in Players.d.hijos do
			local c = j.d.p.Character
			local mano = c and hijoLlamado(c.d, "RightHand")
			for _, a in if mano then mano.d.hijos else {} do
				if a.d.clase == "AnimationConstraint" then a.d.p.Transform = CFrame.identity end
			end
		end
		local rs = servicios.RunService.d
		senalDe(rs, "PreSimulation"):Fire(PASO)
		for _, f in table.clone(M.fisica) do f(PASO) end
		senalDe(rs, "Heartbeat"):Fire(PASO)
		senalDe(rs, "PreRender"):Fire(PASO)
		for _, x in pasosRender do lanzarEn(x.lado, x.f, PASO) end
		M.peorPaso = math.max(M.peorPaso, relojReal() - real)
		if #M.errores > 0 then return false end
		if hasta and hasta() then return true end
	end
	return hasta == nil
end
function M.cerrar()
	local listo = false
	lanzarEn("servidor", function() M.alCerrar() listo = true end)
	M.avanzar(30, function() return listo end)
	return listo
end
M.v3, M.CFrame, M.Enum, M.servicios, M.crear = v3, CFrame, Enum, servicios, crear

-- ===== Exportar lo que se vería (para vista.mjs) =====
-- Esqueleto R15 en bloques: articulación, pieza, padre, pivote, centro y tamaño (en reposo, respecto a la raíz).
local R15 = {
	{ "Root", "LowerTorso", nil, v3(0, -1, 0), v3(0, -0.8, 0), v3(2, 0.4, 1) },
	{ "Waist", "UpperTorso", "LowerTorso", v3(0, -0.6, 0), v3(0, 0.2, 0), v3(2, 1.6, 1) },
	{ "Neck", "Head", "UpperTorso", v3(0, 1, 0), v3(0, 1.6, 0), v3(1.2, 1.2, 1.2) },
}
for _, l in { { "Right", 1 }, { "Left", -1 } } do
	local n, x = l[1], l[2]
	for _, r in {
		{ n .. "Shoulder", n .. "UpperArm", "UpperTorso", v3(x, 0.8, 0), v3(x * 1.5, 0.4, 0), v3(1, 1.2, 1) },
		{ n .. "Elbow", n .. "LowerArm", n .. "UpperArm", v3(x * 1.5, -0.1, 0), v3(x * 1.5, -0.45, 0), v3(0.98, 1.05, 0.98) },
		{ n .. "Wrist", n .. "Hand", n .. "LowerArm", v3(x * 1.5, -0.95, 0), v3(x * 1.5, -1.05, 0), v3(1, 0.3, 1) },
		{ n .. "Hip", n .. "UpperLeg", "LowerTorso", v3(x * 0.5, -1, 0), v3(x * 0.5, -1.45, 0), v3(0.98, 1.2, 0.98) },
		{ n .. "Knee", n .. "LowerLeg", n .. "UpperLeg", v3(x * 0.5, -1.9, 0), v3(x * 0.5, -2.35, 0), v3(0.96, 1.1, 0.96) },
	} do table.insert(R15, r) end
end
local function redondea(x) return math.floor(x * 1000 + 0.5) / 1000 end
local function json(x)
	local t = type(x)
	if t == "table" then
		local r = {}
		if #x > 0 or next(x) == nil then
			for _, v in x do table.insert(r, json(v)) end
			return "[" .. table.concat(r, ",") .. "]"
		end
		for k, v in x do table.insert(r, '"' .. k .. '":' .. json(v)) end
		return "{" .. table.concat(r, ",") .. "}"
	elseif t == "string" then
		return '"' .. string.gsub(string.gsub(x, '[\\"]', "\\%0"), "\n", " ") .. '"'
	elseif t == "number" then
		return tostring(redondea(x))
	end
	return tostring(x)
end
M.json = json
local function pieza(cf0, tam, color, material, transp, forma, extra)
	local c = cf0
	return { c.x, c.y, c.z, c.a, c.b, c.c, c.d, c.e, c.f, c.g, c.h, c.i, tam.X, tam.Y, tam.Z, color.R, color.G, color.B, transp, forma, material, extra or "" }
end
local function medir(g, px, py, pw, ph, esc, lista, z)
	local q = g.d.p
	if g:IsA("GuiObject") then
		if q.Visible == false then return end
		local propia = g:FindFirstChildOfClass("UIScale")
		local k = if propia then propia.Scale else 1
		local w, h = (q.Size.X.Scale * pw + q.Size.X.Offset * esc) * k, (q.Size.Y.Scale * ph + q.Size.Y.Offset * esc) * k
		local x, y = px + q.Position.X.Scale * pw + q.Position.X.Offset * esc, py + q.Position.Y.Scale * ph + q.Position.Y.Offset * esc
		if q.AnchorPoint then x, y = x - q.AnchorPoint.X * w, y - q.AnchorPoint.Y * h end
		esc *= k
		local d = g.d.padre
		local lay = d and d:FindFirstChildOfClass("UIListLayout")
		if lay then
			local n = 0
			for _, h2 in d.d.hijos do if h2 == g then break end if h2:IsA("GuiObject") then n += 1 end end
			x, y = px + (pw - w) / 2, py + n * (h + 4 * esc)
		end
		local e, col, borde = nil, q.BackgroundColor3, nil
		local cr, st = g:FindFirstChildOfClass("UICorner"), g:FindFirstChildOfClass("UIStroke")
		if st then borde = { math.floor(st.Color.R * 255), math.floor(st.Color.G * 255), math.floor(st.Color.B * 255), st.Thickness * esc } end
		local pad, tz = g:FindFirstChildOfClass("UIPadding"), g:FindFirstChildOfClass("UITextSizeConstraint")
		table.insert(lista, { max = if tz then tz.MaxTextSize * esc else 999, x = x, y = y, w = w, h = h, clase = g.d.clase, t = q.Text, bg = if col and q.BackgroundTransparency < 1 then { math.floor(col.R * 255), math.floor(col.G * 255), math.floor(col.B * 255), 1 - q.BackgroundTransparency } else false,
			tc = if q.TextColor3 then { math.floor(q.TextColor3.R * 255), math.floor(q.TextColor3.G * 255), math.floor(q.TextColor3.B * 255), 1 - (q.TextTransparency or 0) } else false,
			r = if cr then cr.CornerRadius.Offset * esc else 0, b = borde or false, izq = q.TextXAlignment == Enum.TextXAlignment.Left, p = if pad then pad.PaddingTop.Scale else 0, nombre = q.Name })
		px, py, pw, ph = x, y, w, h
	end
	for _, h in g.d.hijos do
		if h:IsA("GuiObject") then medir(h, px, py, pw, ph, esc, lista) end
	end
end
function M.foto(opciones) -- un cuadro: piezas, partículas recientes y pantalla
	opciones = opciones or {}
	local piezas, luces, textos, tapados = {}, {}, {}, {}
	for _, j in Players.d.hijos do
		local c = j.d.p.Character
		local raiz, mano = c and hijoLlamado(c.d, "HumanoidRootPart"), c and hijoLlamado(c.d, "RightHand")
		if raiz and mano then
			local g = {}
			for _, r in R15 do
				local junta = hijoLlamado(mano.d, r[1])
				local t = junta.d.p.Transform
				g[r[2]] = (if r[3] then g[r[3]] else CFrame.identity) * CFrame.new(r[4]) * t * CFrame.new(-r[4])
				local mundo = raiz.CFrame * g[r[2]] * CFrame.new(r[5])
				local color = if r[2] == "Head" or string.find(r[2], "Hand") or string.find(r[2], "LowerArm") then c3(0.93, 0.76, 0.6) elseif string.find(r[2], "Leg") then c3(0.2, 0.22, 0.35) else M.colorDe and M.colorDe[j.d.p.Name] or c3(0.25, 0.45, 0.75)
				table.insert(piezas, pieza(mundo, r[6], color, "Plastic", 0, "Block", if r[2] == "Head" then "cara" else ""))
				if r[2] == "RightHand" then mano.d.p.CFrame = mundo end
			end
		end
		if c then for _, x in c.d.hijos do tapados[x] = true end end
	end
	for _, x in workspace:GetDescendants() do
		if x.d.clase == "Weld" and x.d.p.Part0 then x.d.p.Part1.d.p.CFrame = x.d.p.Part0.d.p.CFrame * x.d.p.C0 end
	end
	for _, x in workspace:GetDescendants() do
		local q = x.d.p
		if x:IsA("BasePart") and not tapados[x] then
			local extra = if x:FindFirstChildOfClass("Fire") then "fuego" else ""
			if q.Transparency < 0.99 or extra ~= "" then
				table.insert(piezas, pieza(q.CFrame, q.Size, q.Color, q.Material.Name, q.Transparency, q.Shape.Name, extra))
			end
			local l = x:FindFirstChildOfClass("PointLight")
			if l and l.Enabled ~= false then table.insert(luces, { q.CFrame.x, q.CFrame.y, q.CFrame.z, l.Color.R, l.Color.G, l.Color.B, l.Range, l.Brightness or 1 }) end
			local b = x:FindFirstChildOfClass("BillboardGui")
			local et = b and b:FindFirstChildOfClass("TextLabel")
			if et and (x.Position - camara.CFrame.Position).Magnitude < (b.d.p.MaxDistance or 1e9) then
				local s = b.d.p.StudsOffset or v3()
				table.insert(textos, { q.CFrame.x + s.X, q.CFrame.y + s.Y, q.CFrame.z + s.Z, et.Text, et.TextColor3.R, et.TextColor3.G, et.TextColor3.B, 1 - et.TextTransparency, b.Size.Y.Offset })
			end
		end
	end
	local em = {}
	for _, e in M.emisiones do
		if T - e.t < e.vida then
			local x = table.clone(e)
			x.edad = T - e.t
			x.t = nil
			table.insert(em, x)
		end
	end
	local pantalla = {}
	if opciones.gui then
		local vp = camara.d.p.ViewportSize
		local sg = opciones.gui.PlayerGui:FindFirstChildOfClass("ScreenGui")
		local arriba = 58 -- barra de Roblox
		if servicios.UserInputService.d.p.PreferredInput == Enum.PreferredInput.Touch then -- botón de saltar de Roblox
			local s = math.min(vp.X, vp.Y) <= 500
			local m = if s then 70 else 120
			table.insert(pantalla, { x = vp.X - (if s then 95 else 170), y = vp.Y - (if s then 90 else 140), w = m, h = m, t = "SALTAR", bg = { 230, 230, 230, 0.5 }, tc = { 0, 0, 0, 1 }, r = m / 2, b = false, izq = false, p = 0.15 })
		end
		medir(sg, 0, arriba, vp.X, vp.Y - arriba, sg:FindFirstChildOfClass("UIScale").Scale, pantalla)
		-- barra de objetos de Roblox (casillas de 60 px)
		local todas = {}
		for _, t in M.barra(opciones.gui) do table.insert(todas, t) end
		table.sort(todas, function(a, b) return (a.d.casilla or 0) < (b.d.casilla or 0) end)
		local n = math.min(#todas, if vp.X >= 1024 then 10 else 6)
		for i = 1, n do
			local t = todas[i]
			local mano = t.Parent == opciones.gui.Character
			table.insert(pantalla, { x = vp.X / 2 - n * 65 / 2 + (i - 1) * 65, y = vp.Y - 65, w = 60, h = 60, t = t.Name, max = 14, bg = { 31, 31, 31, 0.75 }, tc = { 255, 255, 255, 1 }, r = 6, b = if mano then { 255, 255, 255, 2 } else false, izq = false, p = 0.08, barra = true })
		end
	end
	if opciones.soloPantalla then return pantalla end
	local cam = opciones.cam or { 0, 20, 60, 0, 3, 0 }
	print("FOTO" .. json({ nombre = opciones.nombre or "x", cam = cam, piezas = piezas, luces = luces, textos = textos, emisiones = em, gui = pantalla, ancho = camara.d.p.ViewportSize.X, alto = camara.d.p.ViewportSize.Y }))
end
-- Botones que se tapan entre sí, con la barra de objetos, con el botón de saltar o que se salen. Devuelve la lista y el botón de ataque más chico.
function M.medirPantalla(j)
	local vp = camara.d.p.ViewportSize
	local cosas, choca, chico = {}, {}, 1e9
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if q.barra or q.t == "SALTAR" or q.clase == "TextButton" then
			table.insert(cosas, q)
			if q.clase == "TextButton" then
				if q.x < 0 or q.y < 0 or q.x + q.w > vp.X or q.y + q.h > vp.Y then table.insert(choca, `se sale: {q.t} {math.floor(q.x)},{math.floor(q.y)}`) end
				if q.w == q.h then chico = math.min(chico, q.w) end
			end
		end
	end
	for i, a in cosas do
		for k = i + 1, #cosas do
			local b = cosas[k]
			if a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 then
				table.insert(choca, `{if a.t == "" then "botón" else a.t} con {if b.t == "" then "botón" else b.t}`)
			end
		end
	end
	return choca, chico
end
return M
