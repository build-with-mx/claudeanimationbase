-- Imitación mínima de Roblox para ejecutar un juego completo (servidor y clientes) sin Studio.
-- NO es Roblox: no hay gráficos, sonido ni física real. Sirve para encontrar errores de lógica.
-- `FUENTES` (lo agrega simular.py) trae el árbol del proyecto con el código de cada script.
local M = {}
local relojReal = os.clock
local T = 0 -- tiempo simulado
M.errores = {}
M.avisos = {}
local porJugador = {} -- tablas del simulador con un renglón por jugador: se borra cuando se va
local function deCadaQuien() local t = {} table.insert(porJugador, t) return t end
local SALTO = "↑" -- cómo se dibuja aquí el botón de saltar, que es de Roblox y no del juego
M.SALTO = SALTO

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
	Lerp = function(a, b, t) return v3(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end,
	Min = function(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end,
	Max = function(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end,
}
local Vector3 = { new = v3, zero = v3(), one = v3(1, 1, 1), xAxis = v3(1, 0, 0), yAxis = v3(0, 1, 0), zAxis = v3(0, 0, 1) }
function Vector3.FromNormalId(cara)
	return ({ Right = v3(1, 0, 0), Left = v3(-1, 0, 0), Top = v3(0, 1, 0), Bottom = v3(0, -1, 0), Back = v3(0, 0, 1), Front = v3(0, 0, -1) })[cara.Name]
end

-- En estas cuentas se va la mitad del tiempo de una prueba: van desenrolladas, para no hacer un vector o un marco por cada paso intermedio.
local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x = x, y = y, z = z, a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, i = i }, CF)
end
CF.__type = "CFrame"
CF.__index = function(s, k)
	if k == "Position" then return v3(s.x, s.y, s.z)
	elseif k == "LookVector" then return v3(-s.c, -s.f, -s.i)
	elseif k == "X" then return s.x elseif k == "Y" then return s.y elseif k == "Z" then return s.z
	elseif k == "RightVector" or k == "XVector" then return v3(s.a, s.d, s.g)
	elseif k == "UpVector" or k == "YVector" then return v3(s.b, s.e, s.h)
	elseif k == "ZVector" then return v3(s.c, s.f, s.i)
	elseif k == "Rotation" then return cf(0, 0, 0, s.a, s.b, s.c, s.d, s.e, s.f, s.g, s.h, s.i) end
	local f = CF.m[k]
	if not f then error("CFrame no tiene " .. tostring(k), 2) end
	return f
end
CF.__mul = function(p, q)
	local a, b, c, d, e, f, g, h, i = p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i
	if getmetatable(q) == V3 then
		local x, y, z = q.X, q.Y, q.Z
		return v3(a * x + b * y + c * z + p.x, d * x + e * y + f * z + p.y, g * x + h * y + i * z + p.z)
	end
	local x, y, z = q.x, q.y, q.z
	local qa, qb, qc, qd, qe, qf, qg, qh, qi = q.a, q.b, q.c, q.d, q.e, q.f, q.g, q.h, q.i
	return cf(a * x + b * y + c * z + p.x, d * x + e * y + f * z + p.y, g * x + h * y + i * z + p.z,
		a * qa + b * qd + c * qg, a * qb + b * qe + c * qh, a * qc + b * qf + c * qi,
		d * qa + e * qd + f * qg, d * qb + e * qe + f * qh, d * qc + e * qf + f * qi,
		g * qa + h * qd + i * qg, g * qb + h * qe + i * qh, g * qc + h * qf + i * qi)
end
CF.__add = function(p, v) return cf(p.x + v.X, p.y + v.Y, p.z + v.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i) end
CF.__sub = function(p, v) return cf(p.x - v.X, p.y - v.Y, p.z - v.Z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i) end
CF.__eq = function(p, q)
	return p.x == q.x and p.y == q.y and p.z == q.z and p.a == q.a and p.b == q.b and p.c == q.c
		and p.d == q.d and p.e == q.e and p.f == q.f and p.g == q.g and p.h == q.h and p.i == q.i
end
-- Mezcla de giros por el camino corto (cuaterniones), como Roblox.
local function cuat(p)
	local t = p.a + p.e + p.i
	if t > 0 then
		local r = math.sqrt(t + 1) * 2
		return (p.h - p.f) / r, (p.c - p.g) / r, (p.d - p.b) / r, r / 4
	elseif p.a > p.e and p.a > p.i then
		local r = math.sqrt(math.max(1e-12, 1 + p.a - p.e - p.i)) * 2
		return r / 4, (p.b + p.d) / r, (p.c + p.g) / r, (p.h - p.f) / r
	elseif p.e > p.i then
		local r = math.sqrt(math.max(1e-12, 1 + p.e - p.a - p.i)) * 2
		return (p.b + p.d) / r, r / 4, (p.f + p.h) / r, (p.c - p.g) / r
	end
	local r = math.sqrt(math.max(1e-12, 1 + p.i - p.a - p.e)) * 2
	return (p.c + p.g) / r, (p.f + p.h) / r, r / 4, (p.d - p.b) / r
end
local function deCuat(x, y, z, p, q, r, w)
	return cf(x, y, z,
		1 - 2 * (q * q + r * r), 2 * (p * q - r * w), 2 * (p * r + q * w),
		2 * (p * q + r * w), 1 - 2 * (p * p + r * r), 2 * (q * r - p * w),
		2 * (p * r - q * w), 2 * (q * r + p * w), 1 - 2 * (p * p + q * q))
end
CF.m = {
	Lerp = function(p, q, t)
		if t == 0 then return p elseif t == 1 then return q end
		local x, y, z = p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t, p.z + (q.z - p.z) * t
		if p.a == q.a and p.b == q.b and p.c == q.c and p.d == q.d and p.e == q.e and p.f == q.f then
			return cf(x, y, z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i)
		end
		local ax, ay, az, aw = cuat(p)
		local bx, by, bz, bw = cuat(q)
		local d = ax * bx + ay * by + az * bz + aw * bw
		if d < 0 then bx, by, bz, bw, d = -bx, -by, -bz, -bw, -d end
		local u, v = 1 - t, t
		if d < 0.9995 then
			local o = math.acos(d)
			local so = math.sin(o)
			u, v = math.sin((1 - t) * o) / so, math.sin(t * o) / so
		end
		local cx, cy, cz, cw = ax * u + bx * v, ay * u + by * v, az * u + bz * v, aw * u + bw * v
		local n = math.sqrt(cx * cx + cy * cy + cz * cz + cw * cw)
		return deCuat(x, y, z, cx / n, cy / n, cz / n, cw / n)
	end,
	ToAxisAngle = function(p)
		local x, y, z, w = cuat(p)
		if w < 0 then x, y, z, w = -x, -y, -z, -w end
		local m = math.sqrt(x * x + y * y + z * z)
		if m < 1e-9 then return v3(1, 0, 0), 0 end
		return v3(x / m, y / m, z / m), 2 * math.atan2(m, w)
	end,
	ToOrientation = function(p) -- (x, y, z) de fromOrientation
		return math.asin(math.clamp(-p.f, -1, 1)), math.atan2(p.c, p.i), math.atan2(p.d, p.e)
	end,
	FuzzyEq = function(p, q, e)
		e = e or 1e-5
		return not (math.abs(p.x - q.x) > e or math.abs(p.y - q.y) > e or math.abs(p.z - q.z) > e
			or math.abs(p.a - q.a) > e or math.abs(p.b - q.b) > e or math.abs(p.c - q.c) > e or math.abs(p.d - q.d) > e or math.abs(p.e - q.e) > e
			or math.abs(p.f - q.f) > e or math.abs(p.g - q.g) > e or math.abs(p.h - q.h) > e or math.abs(p.i - q.i) > e)
	end,
	ToObjectSpace = function(p, q) return p:Inverse() * q end,
	ToWorldSpace = function(p, q) return p * q end,
	PointToWorldSpace = function(p, v) return p * v end,
	VectorToObjectSpace = function(p, v)
		local x, y, z = v.X, v.Y, v.Z
		return v3(p.a * x + p.d * y + p.g * z, p.b * x + p.e * y + p.h * z, p.c * x + p.f * y + p.i * z)
	end,
	VectorToWorldSpace = function(p, v)
		local x, y, z = v.X, v.Y, v.Z
		return v3(p.a * x + p.b * y + p.c * z, p.d * x + p.e * y + p.f * z, p.g * x + p.h * y + p.i * z)
	end,
	Inverse = function(p)
		local x, y, z, a, b, c, d, e, f, g, h, i = p.x, p.y, p.z, p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i
		return cf(-(a * x + d * y + g * z), -(b * x + e * y + h * z), -(c * x + f * y + i * z), a, d, g, b, e, h, c, f, i)
	end,
	PointToObjectSpace = function(p, v)
		local x, y, z, X, Y, Z = p.x, p.y, p.z, v.X, v.Y, v.Z
		local a, b, c, d, e, f, g, h, i = p.a, p.b, p.c, p.d, p.e, p.f, p.g, p.h, p.i
		return v3(a * X + d * Y + g * Z - (a * x + d * y + g * z), b * X + e * Y + h * Z - (b * x + e * y + h * z), c * X + f * Y + i * Z - (c * x + f * y + i * z))
	end,
}
local rotar = CF.m.VectorToWorldSpace
-- ¿Trae algo que no es un número, o un infinito? (Roblox no avisa: la pieza nada más desaparece.)
local function roto(p)
	local s = p.x + p.y + p.z + p.a + p.b + p.c + p.d + p.e + p.f + p.g + p.h + p.i
	return s - s ~= 0
end
local CFrame = {}
function CFrame.new(x, y, z, a, b, c, d, e, f, g, h, i)
	if x == nil then return cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if type(x) == "table" then x, y, z = x.X, x.Y, x.Z end
	if e then return cf(x, y, z, a, b, c, d, e, f, g, h, i) end
	if d then -- giro como cuaternión
		local n = math.sqrt(a * a + b * b + c * c + d * d)
		return deCuat(x, y, z, a / n, b / n, c / n, d / n)
	end
	return cf(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
function CFrame.Angles(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	local d, g = sx * sy, -(cx * sy)
	return cf(0, 0, 0, cy * cz, -(cy * sz), sy, d * cz + cx * sz, cx * cz - d * sz, -(sx * cy), g * cz + sx * sz, sx * cz - g * sz, cx * cy)
end
function CFrame.fromEulerAnglesYXZ(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	local b, h = sy * sx, cy * sx
	return cf(0, 0, 0, cy * cz + b * sz, b * cz - cy * sz, sy * cx, cx * sz, cx * cz, -sx, h * sz - sy * cz, sy * sz + h * cz, cy * cx)
end
CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ
function CFrame.fromAxisAngle(eje, ang)
	local u, m = eje.Unit, math.sin(ang / 2)
	return deCuat(0, 0, 0, u.X * m, u.Y * m, u.Z * m, math.cos(ang / 2))
end
function CFrame.lookAt(p, q, arriba)
	local bx, by, bz = p.X - q.X, p.Y - q.Y, p.Z - q.Z
	local m = math.sqrt(bx * bx + by * by + bz * bz)
	if m < 1e-9 then return CFrame.new(p) end
	bx, by, bz = bx / m, by / m, bz / m
	local ax, ay, az = 0, 1, 0
	if arriba then ax, ay, az = arriba.X, arriba.Y, arriba.Z end
	local rx, ry, rz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
	m = math.sqrt(rx * rx + ry * ry + rz * rz)
	if m < 1e-6 then rx, ry, rz = 1, 0, 0 else rx, ry, rz = rx / m, ry / m, rz / m end
	return cf(p.X, p.Y, p.Z, rx, by * rz - bz * ry, bx, ry, bz * rx - bx * rz, by, rz, bx * ry - by * rx, bz)
end
function CFrame.lookAlong(p, d, arriba) return CFrame.lookAt(p, p + d, arriba) end
CFrame.identity = CFrame.new()

local function simple(mt, nombre, campos, metodos)
	mt.__type = nombre
	mt.__eq = function(a, b) -- como en Roblox: dos colores iguales son iguales aunque se hayan hecho aparte
		for _, c in campos do if a[c] ~= b[c] then return false end end
		return true
	end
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
local function octeto(x) return math.clamp(math.round(x * 255), 0, 255) end
c3 = simple(C3, "Color3", { "R", "G", "B" }, {
	Lerp = function(a, b, t) return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end,
	ToHex = function(a) return string.format("%02x%02x%02x", octeto(a.R), octeto(a.G), octeto(a.B)) end,
	ToHSV = function(a)
		local alto, bajo = math.max(a.R, a.G, a.B), math.min(a.R, a.G, a.B)
		local d = alto - bajo
		if d < 1e-9 then return 0, 0, alto end
		local h = if alto == a.R then ((a.G - a.B) / d) % 6 elseif alto == a.G then (a.B - a.R) / d + 2 else (a.R - a.G) / d + 4
		return h / 6, d / alto, alto
	end,
})
local Color3 = { new = c3, fromRGB = function(r, g, b) return c3((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end, fromHex = function(t)
	local r, g, b = string.match(t, "^#?(%x%x)(%x%x)(%x%x)$")
	return c3(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
end, fromHSV = function(h, s, v)
	local function canal(n)
		local k = (n + h * 6) % 6
		return v - v * s * math.max(0, math.min(k, 4 - k, 1))
	end
	return c3(canal(5), canal(3), canal(1))
end }
local servicios -- se llena más abajo
local v2
v2 = simple(V2, "Vector2", { "X", "Y" }, { Lerp = function(a, b, t) return v2(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end })
do
	local de = V2.__index
	V2.__index = function(s, k) return if k == "Magnitude" then math.sqrt(s.X * s.X + s.Y * s.Y) else de(s, k) end
end
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
V2.__mul = function(a, b) return if type(b) == "number" then v2(a.X * b, a.Y * b) elseif type(a) == "number" then v2(a * b.X, a * b.Y) else v2(a.X * b.X, a.Y * b.Y) end
V2.__div = function(a, b) return if type(b) == "number" then v2(a.X / b, a.Y / b) else v2(a.X / b.X, a.Y / b.Y) end
local ud = simple(UD, "UDim", { "Scale", "Offset" })
local ud2 = simple(UD2, "UDim2", { "X", "Y" })
UD2.__add = function(a, b) return ud2(ud(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset), ud(a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)) end
UD2.__sub = function(a, b) return ud2(ud(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset), ud(a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset)) end
local UDim2 = {
	new = function(a, b, c, d) return ud2(ud(a, b), ud(c, d)) end,
	fromScale = function(x, y) return ud2(ud(x, 0), ud(y, 0)) end,
	fromOffset = function(x, y) return ud2(ud(0, x), ud(0, y)) end,
}
local function datos(nombre)
	local mt = { __type = nombre }
	return { new = function(...) return setmetatable({ ... }, mt) end }
end
local RangoMT = { __type = "NumberRange", __index = function(r, k)
	if k == "Min" then return rawget(r, 1) elseif k == "Max" then return rawget(r, 2) or rawget(r, 1) end
	return if type(k) == "number" then nil else error("NumberRange no tiene " .. tostring(k), 2)
end }
local NumberRange = { new = function(a, b) return setmetatable({ a, b }, RangoMT) end }
-- Valor de una secuencia (número o color) en f, de 0 a 1. Acepta (a), (a, b) y ({ puntos }).
local function enSecuencia(q, f)
	local a, b = q[1], q[2]
	if type(a) == "table" and getmetatable(a) == nil then
		for i = 2, #a do
			if f <= a[i][1] then
				local k = (f - a[i - 1][1]) / math.max(1e-6, a[i][1] - a[i - 1][1])
				local x, y = a[i - 1][2], a[i][2]
				return if type(x) == "number" then x + (y - x) * k else x:Lerp(y, k)
			end
		end
		return a[#a][2]
	end
	if b == nil then return a end
	return if type(a) == "number" then a + (b - a) * f else a:Lerp(b, f)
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
M.itemsDe = { DeveloperMemoryTag = { "Instances", "LuaHeap", "GraphicsMeshParts", "GraphicsTexture", "Sounds", "Gui" } }
local TURNOS = { First = 0, Input = 100, Camera = 200, Character = 300, Last = 2000 } -- los de RunService:BindToRenderStep
local Enum = setmetatable({}, { __index = function(_, tipo)
	enums[tipo] = enums[tipo] or setmetatable({}, { __index = function(t, k)
		if k == "GetEnumItems" then -- sólo de los que el juego recorre
			return function() local r = {} for _, n in (M.itemsDe[tipo] or {}) do table.insert(r, enums[tipo][n]) end return r end
		end
		local item = setmetatable({ Name = k, Value = if tipo == "RenderPriority" then TURNOS[k] else 200, EnumType = tipo }, { __type = "EnumItem", __tostring = function() return "Enum." .. tipo .. "." .. k end })
		rawset(t, k, item)
		return item
	end })
	return enums[tipo]
end })

local function tipoDe(x)
	local mt = type(x) == "table" and getmetatable(x)
	return if mt and mt.__type then mt.__type else type(x)
end
M.tipoDe = tipoDe

-- ===== Hilos: cada uno pertenece al servidor o a un cliente =====
-- Las pruebas corren como "prueba": actúan como el servidor, pero ven también lo que crea cada cliente.
local lado: any = "prueba"
local function deCliente() return type(lado) == "table" end
local ladoDe = setmetatable({}, { __mode = "k" })
local nacioDe = setmetatable({}, { __mode = "k" }) -- la función de un task.delay que todavía no empieza
local cola = {}
M.lado = function() return lado end

local function correr(co, ...)
	local antes = lado
	lado = ladoDe[co] or lado
	local ok, err = coroutine.resume(co, ...)
	lado = antes
	if not ok then
		local texto = tostring(err) .. "\n" .. debug.traceback(co)
		if #M.errores < 12 then
			table.insert(M.errores, texto)
			print(`ERROR DEL JUEGO a los {T} s: {string.gsub(texto, "\n", " « ")}`) -- simular.py lo enseña si la prueba se cae
		end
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
local PASO = 1 / 30
local pasoN = 0
-- A cuántos cuadros por segundo va el aparato (antes de que empiece nada): lo que sólo falla en uno lento, o en uno muy rápido, no se ve a 30.
function M.aCuantos(cuadros)
	assert(pasoN == 0 and cuadros > 0, "se escoge antes de empezar")
	PASO = 1 / cuadros
end
-- La cola está repartida por cuadros: cola[n] = lo que despierta en el cuadro n.
local function programar(cuando, co, ...)
	orden += 1
	local n = math.max(pasoN + 1, math.ceil(cuando / PASO - 1e-6))
	local q = cola[n]
	if not q then
		q = {}
		cola[n] = q
	end
	table.insert(q, { cuando = cuando, orden = orden, co = co, args = table.pack(...) })
end
-- Lo que Roblox deja para el final del momento actual: task.defer y, con `M.diferido`, también las señales.
M.diferido = false
local diferidos = {}
local function vaciarDiferidos()
	local vueltas = 0
	while #diferidos > 0 do
		vueltas += 1
		if vueltas > 80 then error("Las señales diferidas se llaman sin parar") end
		local ahora = diferidos
		diferidos = {}
		for _, x in ahora do
			if x.con == nil or x.con.Connected then lanzarEn(x.lado, x.f, table.unpack(x.args, 1, x.args.n)) end
		end
	end
end
local task = {}
function task.spawn(f, ...) return lanzarEn(lado, f, ...) end
function task.defer(f, ...) table.insert(diferidos, { lado = lado, f = f, args = table.pack(...) }) return nil end
function task.delay(s, f, ...)
	if type(f) ~= "function" then error("task.delay necesita una función") end
	local co = coroutine.create(f)
	ladoDe[co], nacioDe[co] = lado, f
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
function task.cancel(co)
	for _, q in cola do
		for i, c in q do if c.co == co then table.remove(q, i) return end end
	end
end
M.task = task
-- Quién está esperando su turno (task.wait y task.delay): { { de = lado, donde = "Archivo:renglón" } }. Para ver si algo se queda dando vueltas.
local AQUI = debug.info(1, "s")
function M.esperan()
	local r = {}
	for _, q in cola do
		for _, x in q do
			local donde = nil
			for nivel = 0, 6 do
				local de, renglon = debug.info(x.co, nivel, "sl")
				if de and renglon and renglon > 0 and de ~= AQUI then donde = `{de}:{renglon}` break end
			end
			if not donde and nacioDe[x.co] then
				local de, renglon = debug.info(nacioDe[x.co], "sl")
				donde = `{de}:{renglon}`
			end
			table.insert(r, { de = ladoDe[x.co], donde = donde or "?" })
		end
	end
	return r
end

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
local function avisar(con, ...)
	if M.diferido then
		table.insert(diferidos, { lado = con.lado, f = con.f, con = con, args = table.pack(...) })
	else
		lanzarEn(con.lado, con.f, ...)
	end
end
function Senal:Fire(...)
	if #self.c == 0 then return end
	for _, con in table.clone(self.c) do
		if con.Connected then avisar(con, ...) end
	end
end
-- Sólo para quien hizo el cambio (lo que un cliente cambia por su cuenta no lo ven los demás).
function Senal:FireAqui(...)
	if #self.c == 0 then return end
	for _, con in table.clone(self.c) do
		if con.Connected and (con.lado == lado or con.lado == "prueba") then avisar(con, ...) end
	end
end

-- Un celular con muesca (iPhone de 896 × 414): lo que se come la muesca a cada lado y hasta dónde llegan los botones de arriba de Roblox.
-- Cambiarlo antes de M.iniciar; sin muesca, una pantalla cualquiera.
M.muesca, M.deRoblox = 0, 164
function M.conMuesca() M.muesca, M.deRoblox = 48, 260 end
-- ===== Instancias =====
M.Content = { none = setmetatable({}, { __type = "Content" }), fromUri = function(u) return setmetatable({ Uri = u }, { __type = "Content" }) end }
local Inst = { __type = "Instance" }
local PADRES = {
	Texture = "Decal", Part = "BasePart", MeshPart = "BasePart", TrussPart = "BasePart", SpawnLocation = "BasePart", Terrain = "BasePart", PointLight = "Light", SpotLight = "Light", TextLabel = "GuiObject", ImageLabel = "GuiObject", TextButton = "GuiButton", Frame = "GuiObject", ScrollingFrame = "GuiObject", ViewportFrame = "GuiObject", ImageButton = "GuiButton", WorldModel = "Model",
	GuiButton = "GuiObject", ScreenGui = "LayerCollector", BillboardGui = "LayerCollector", SurfaceGui = "LayerCollector",
}
-- Los valores de abajo son los que trae cada objeto recién creado con Instance.new, no los que pone Studio al insertarlo.
-- Comparados con la lista medida de rbx-dom (rbx_dom_lua/src/database.json) y el «Full-API-Dump» oficial, versión 0.751.
local SENALES = {}
for _, s in { "ChildAdded", "DescendantAdded", "ChildRemoved", "AttributeChanged", "Died", "HealthChanged", "CharacterAdded", "CharacterRemoving", "PlayerAdded", "PlayerRemoving",
	"OnServerEvent", "OnClientEvent", "PromptGamePassPurchaseFinished", "Equipped", "Unequipped", "Pressed", "Released", "Activated", "Triggered", "Heartbeat", "PreSimulation", "PreRender", "Ended", "Completed", "Changed", "Touched",
	"Loaded", "ServerRestartScheduled", "Destroying", "InputBegan", "InputEnded", "InputChanged", "MouseEnter", "MouseLeave", "WindowFocusReleased", "WindowFocused", "MessageOut",
	"PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded", "TriggerEnded", "PromptTriggered", "PromptTriggerEnded" } do
	SENALES[s] = true
end
local NIL = {} -- propiedades que pueden valer nil sin que sea un error
for _, k in { "Parent", "Character", "PrimaryPart", "Adornee", "CurrentCamera", "SelectedObject", "LocalPlayer", "CameraSubject", "NextSelectionUp", "NextSelectionDown", "NextSelectionLeft", "NextSelectionRight" } do NIL[k] = true end
local BLANCO = c3(1, 1, 1)
local function sec(...) return setmetatable({ ... }, { __type = "Secuencia" }) end
local POR_CLASE = {
	PathfindingModifier = function(p) p.Label, p.PassThrough = "", false end,
	BasePart = function(p)
		p.CFrame, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.AssemblyLinearVelocity = CFrame.new(), v3(4, 1.2, 2), 0, false, true, true, v3()
		p.Shape, p.Color, p.Material = Enum.PartType.Block, c3(0.64, 0.64, 0.65), Enum.Material.Plastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
		p.LocalTransparencyModifier, p.CastShadow, p.CanTouch, p.Massless, p.CollisionGroup = 0, true, true, false, "Default"
	end,
	Humanoid = function(p)
		p.Health, p.MaxHealth, p.WalkSpeed, p.JumpHeight, p.AutoRotate, p.MoveDirection = 100, 100, 16, 7.2, true, v3()
		p.UseJumpPower, p.BreakJointsOnDeath, p.HipHeight, p.RigType, p.CameraOffset = true, true, 2, Enum.HumanoidRigType.R15, v3()
		p.Jump, p.Sit, p.FloorMaterial = false, false, Enum.Material.Plastic -- quien salta en una prueba lo mueve comun.luau
		p.DisplayDistanceType, p.HealthDisplayType = Enum.HumanoidDisplayDistanceType.Viewer, Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	end,
	GuiObject = function(p)
		p.Active, p.Selectable, p.ClipsDescendants, p.TextWrapped, p.TextSize, p.RichText, p.TextScaled = false, false, false, false, 14, false, false
		p.Visible, p.Size, p.Position, p.Text, p.BackgroundTransparency, p.TextTransparency, p.TextStrokeTransparency = true, UDim2.new(), UDim2.new(), "", 0, 0, 1
		p.LayoutOrder = 0
		p.Rotation, p.ZIndex, p.AnchorPoint, p.BackgroundColor3, p.TextColor3, p.CanvasPosition, p.AutoLocalize = 0, 1, v2(0, 0), c3(0.64, 0.64, 0.64), c3(0, 0, 0), v2(0, 0), true
	end,
	TextLabel = function(p) p.Text = "Label" end,
	ImageLabel = function(p)
		p.Image, p.ImageTransparency, p.ImageColor3, p.ResampleMode, p.ImageRectOffset, p.ImageRectSize = "", 0, Color3.new(1, 1, 1), Enum.ResamplerMode.Default, v2(0, 0), v2(0, 0)
		p.ScaleType, p.SliceScale, p.SliceCenter, p.TileSize = Enum.ScaleType.Stretch, 1, { Min = v2(0, 0), Max = v2(0, 0) }, UDim2.new(1, 0, 1, 0)
	end,
	-- Lo que dice la documentación: luz gris desde arriba a la izquierda, y sin cámara no se ve nada.
	ViewportFrame = function(p) p.ImageTransparency, p.ImageColor3, p.Ambient, p.LightColor, p.LightDirection = 0, Color3.new(1, 1, 1), c3(200 / 255, 200 / 255, 200 / 255), c3(140 / 255, 140 / 255, 140 / 255), v3(-1, -1, -1) end,
	TextButton = function(p) p.Text, p.Modal, p.Active, p.Selectable, p.AutoButtonColor = "Button", false, true, true, true end,
	ScrollingFrame = function(p) p.CanvasSize, p.ScrollBarThickness, p.ScrollingDirection, p.AbsoluteSize = UDim2.new(0, 0, 2, 0), 12, Enum.ScrollingDirection.XY, v2(0, 0) end,
	UIListLayout = function(p) p.SortOrder, p.FillDirection, p.HorizontalAlignment, p.Padding = Enum.SortOrder.Name, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Left, ud(0, 0) end,
	LayerCollector = function(p) p.Enabled, p.ZIndexBehavior, p.ResetOnSpawn, p.AutoLocalize = true, Enum.ZIndexBehavior.Global, true, true end,
	ScreenGui = function(p)
		local v = servicios.Workspace.d.p.CurrentCamera.d.p.ViewportSize
		p.DisplayOrder, p.ScreenInsets, p.AbsoluteSize, p.AbsolutePosition = 0, Enum.ScreenInsets.CoreUISafeInsets, v2(v.X - 2 * M.muesca, v.Y - 58), v2(M.muesca, 0)
	end,
	UIScale = function(p) p.Scale = 1 end,
	UIStroke = function(p) p.Color, p.Thickness, p.Transparency, p.Enabled, p.ApplyStrokeMode, p.LineJoinMode = c3(), 1, 0, true, Enum.ApplyStrokeMode.Contextual, Enum.LineJoinMode.Round end,
	UIGradient = function(p) p.Color, p.Transparency, p.Rotation, p.Enabled = sec(BLANCO), sec(0), 0, true end,
	Beam = function(p)
		p.CurveSize0, p.CurveSize1, p.Width0, p.Width1, p.Segments, p.LightEmission, p.LightInfluence, p.Brightness, p.ZOffset = 0, 0, 1, 1, 10, 0, 0, 1, 0
		p.Texture, p.TextureLength, p.TextureMode, p.TextureSpeed, p.FaceCamera = "", 1, Enum.TextureMode.Stretch, 1, false
		p.Color, p.Transparency, p.FaceCamera, p.Enabled = sec(BLANCO), sec(0.5), false, true
	end,
	Trail = function(p)
		p.Lifetime, p.Enabled, p.Color, p.Transparency, p.WidthScale, p.LightEmission, p.FaceCamera = 2, true, sec(BLANCO), sec(0.5), sec(1), 0, false
		p.Texture, p.TextureLength, p.TextureMode, p.Brightness, p.LightInfluence, p.MinLength, p.MaxLength = "", 1, Enum.TextureMode.Stretch, 1, 0, 0.1, 0
	end,
	GuiService = function(p) p.TouchControlsEnabled, p.MenuIsOpen, p.ReducedMotionEnabled = true, false, false end,
	Highlight = function(p) p.Enabled, p.FillColor, p.FillTransparency, p.OutlineColor, p.OutlineTransparency, p.DepthMode = true, c3(1, 0, 0), 0.5, BLANCO, 0, Enum.HighlightDepthMode.AlwaysOnTop end,
	ColorCorrectionEffect = function(p) p.Enabled, p.Brightness, p.Contrast, p.Saturation, p.TintColor = true, 0, 0, 0, BLANCO end,
	Weld = function(p) p.Enabled, p.C0, p.C1 = true, CFrame.new(), CFrame.new() end,
	Accessory = function(p) p.AccessoryType = Enum.AccessoryType.Hat end,
	Decal = function(p) p.Transparency, p.Color3, p.LocalTransparencyModifier = 0, BLANCO, 0 end,
	Texture = function(p) p.Texture, p.Face, p.StudsPerTileU, p.StudsPerTileV, p.OffsetStudsU, p.OffsetStudsV = "", Enum.NormalId.Front, 2, 2, 0, 0 end,
	Camera = function(p) p.CFrame, p.Focus, p.FieldOfView, p.CameraType = CFrame.new(0, 20, 60), CFrame.new(), 70, Enum.CameraType.Custom end,
	InputContext = function(p) p.Enabled, p.Priority, p.Sink = true, 1000, false end,
	AnimationConstraint = function(p) p.Transform, p.IsKinematic, p.Enabled = CFrame.new(), true, true end,
	ChatInputBarConfiguration = function(p) p.Enabled, p.IsFocused = true, false end,
	ChatWindowConfiguration = function(p) p.Enabled, p.VerticalAlignment, p.WidthScale, p.HeightScale = true, Enum.VerticalAlignment.Top, 1, 1 end,
	Animator = function(p) p.EvaluationThrottled = false end,
	Attachment = function(p) p.CFrame = CFrame.new() end,
	MeshPart = function(p) p.TextureID, p.MeshId, p.TextureContent, p.RenderFidelity = "", "", M.Content.none, M.Enum.RenderFidelity.Automatic end,
	SpecialMesh = function(p) p.Scale, p.Offset, p.TextureId, p.MeshId = v3(1, 1, 1), v3(), "", "" end,
	SurfaceAppearance = function(p) p.ResampleMode, p.Color, p.ColorMapContent = Enum.ResamplerMode.Default, BLANCO, M.Content.fromUri("rbxassetid://1") end,
	IntValue = function(p) p.Value = 0 end,
	Light = function(p) p.Enabled, p.Brightness, p.Range, p.Color = true, 1, 8, BLANCO end,
	ProximityPrompt = function(p)
		p.Enabled, p.HoldDuration, p.MaxActivationDistance, p.ActionText, p.ObjectText = true, 0, 10, "Interact", ""
		p.Style, p.KeyboardKeyCode, p.GamepadKeyCode, p.ClickablePrompt, p.RequiresLineOfSight = Enum.ProximityPromptStyle.Default, Enum.KeyCode.E, Enum.KeyCode.ButtonX, true, true
	end,
	SurfaceGui = function(p)
		p.Enabled, p.Brightness, p.LightInfluence, p.ClipsDescendants, p.CanvasSize = true, 1, 1, true, v2(800, 600)
		p.Face, p.SizingMode, p.PixelsPerStud, p.MaxDistance, p.AlwaysOnTop = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, 50, 1000, false
	end,
	BillboardGui = function(p) p.Enabled, p.StudsOffset, p.SizeOffset, p.Brightness, p.LightInfluence, p.ClipsDescendants, p.Active, p.AlwaysOnTop = true, v3(), v2(0, 0), 1, 1, true, false, false end,
	Sound = function(p) p.Volume, p.SoundId, p.PlaybackSpeed, p.TimePosition, p.Looped, p.PlaybackRegionsEnabled, p.Playing = 0.5, "", 1, 0, false, false, false end,
	ParticleEmitter = function(p)
		p.Enabled, p.Rate, p.Texture, p.Color, p.Size, p.Transparency, p.Acceleration = true, 20, "", sec(BLANCO), sec(1), sec(0), v3()
		p.Lifetime, p.Speed, p.LightEmission, p.LightInfluence, p.Drag, p.SpreadAngle, p.Rotation, p.RotSpeed = sec(5, 10), sec(5), 0, 1, 0, v2(0, 0), sec(0), sec(0)
		p.Brightness, p.ZOffset, p.Squash, p.TimeScale, p.LockedToPart, p.VelocityInheritance, p.WindAffectsDrag = 1, 0, sec(0), 1, false, 0, false
		p.Orientation, p.EmissionDirection = Enum.ParticleOrientation.FacingCamera, Enum.NormalId.Top
		p.Shape, p.ShapeStyle, p.ShapeInOut, p.ShapePartial = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.ParticleEmitterShapeInOut.Outward, 1
		p.FlipbookLayout, p.FlipbookMode, p.FlipbookFramerate, p.FlipbookStartRandom = Enum.ParticleFlipbookLayout.None, Enum.ParticleFlipbookMode.Loop, sec(1), false
	end,
	Sky = function(p)
		for _, x in { "SkyboxFt", "SkyboxBk", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SkyboxDn", "SunTextureId", "MoonTextureId" } do p[x] = "" end
		p.SkyboxOrientation, p.StarCount, p.CelestialBodiesShown, p.SunAngularSize, p.MoonAngularSize = v3(), 3000, true, 21, 11
	end,
	Player = function(p) p.DisplayName, p.LocaleId = "", "" end,
	Tool = function(p) p.RequiresHandle, p.CanBeDropped, p.ManualActivationOnly, p.Enabled, p.ToolTip, p.TextureId = true, true, false, true, "", "" end,
}
M.instancias = 0
M.trails, M.emisores = {}, {}
local letreros = {} -- todos los ProximityPrompt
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
	local cadena, c = {}, clase
	while c do
		table.insert(cadena, 1, c)
		c = PADRES[c]
	end
	for _, x in cadena do -- primero lo general y luego lo propio de cada clase
		if POR_CLASE[x] then POR_CLASE[x](d.p) end
	end
	M.instancias += 1
	d.casilla, d.nacio = M.instancias, T
	if deCliente() then d.lado = lado end -- lo que crea un cliente no lo ven los demás
	local x = setmetatable({ d = d }, Inst)
	if clase == "Trail" then table.insert(M.trails, x) end
	if clase == "ParticleEmitter" then table.insert(M.emisores, x) end
	if clase == "ProximityPrompt" then table.insert(letreros, x) end
	return x
end
-- Cuántos dibujos grandes (Vfx.dibujo y Vfx.tendida) tiene a la vista un jugador en este momento.
function M.dibujos(j)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				if g and g.Enabled then n += 1 end
			end
		end
	end
	return n
end
-- Qué pedazo de la ventana `vp` le toca a una pantalla según sus orillas: x, y (el 0 está bajo la barra de Roblox), ancho y alto.
function M.orillas(g, vp)
	local b = g.d.p.ScreenInsets
	if b == Enum.ScreenInsets.None then return 0, -58, vp.X, vp.Y end -- toda, también detrás de la muesca
	if b == Enum.ScreenInsets.DeviceSafeInsets then return M.muesca, -58, vp.X - 2 * M.muesca, vp.Y end
	if b == Enum.ScreenInsets.TopbarSafeInsets then return M.muesca + M.deRoblox, -58, vp.X - 2 * M.muesca - M.deRoblox, 58 end -- a la derecha de los botones de Roblox
	return M.muesca, 0, vp.X - 2 * M.muesca, vp.Y - 58
end
local oyenMarca = {} -- etiqueta → a quién avisar cuando algo con ella entra al juego (CollectionService)
local function visible(h)
	local d = h.d
	if lado == "prueba" then return true end
	return (d.lado == nil or d.lado == lado) and not (d.oculto and d.oculto[lado])
end
local function hijoLlamado(d, nombre)
	for _, h in d.hijos do if h.d.p.Name == nombre and visible(h) then return h end end
	return nil
end
-- Lo que mide un texto. Oswald: el ancho de cada letra en milésimas (Oswald 400, licencia OFL), con un em de 0.675 del TextSize. La de pixeles mide
-- siempre lo mismo. Comprobado contra la foto de una tableta de verdad (28-dic), que traía las letras agrandadas unos 4 puntos: M.letra.
M.letra = 0 -- lo que el jugador agranda las letras en los ajustes de Roblox: se le suma a todo lo que no sea TextScaled, hasta donde lo deje su tope
local OSWALD = {}
for ancho, letras in {
	[127] = "'", [176] = "·", [187] = ",", [188] = ".", [197] = ":", [208] = "!¡", [215] = ";", [224] = "í", [229] = " il", [230] = "j", [239] = "|",
	[248] = "IÍ", [260] = ")", [266] = "\"", [278] = "`", [287] = "f", [298] = "(", [300] = "{", [301] = "J", [303] = "-", [308] = "t", [310] = "]",
	[321] = "r}", [340] = "[", [344] = "_", [347] = "z", [369] = "/\\", [373] = "<>", [374] = "s", [378] = "1", [383] = "×", [385] = "v", [386] = "7",
	[389] = "x", [391] = "F", [392] = "y", [397] = "L", [398] = "*", [407] = "EÉÊ", [409] = "aáàâã", [411] = "cç", [413] = "T", [415] = "+=", [417] = "Z",
	[421] = "eéê", [425] = "oóôõ", [429] = "k", [439] = "nñ", [440] = "uúü", [441] = "g", [442] = "d", [443] = "^q", [445] = "h", [446] = "p", [447] = "b~",
	[453] = "°", [455] = "«", [473] = "S", [476] = "5", [477] = "3", [478] = "2", [480] = "P¿", [481] = "Y»", [482] = "X", [483] = "4?", [486] = "#",
	[491] = "$", [492] = "AÁÀÂÃ", [495] = "K", [499] = "8", [502] = "9", [503] = "6", [505] = "V", [515] = "CÇ", [517] = "0", [519] = "R", [524] = "B",
	[527] = "D", [528] = "NÑ", [535] = "G", [539] = "OÓÔÕ", [541] = "Q", [543] = "UÚÜ", [553] = "…", [559] = "–", [561] = "H", [588] = "w", [606] = "&",
	[660] = "M", [680] = "m", [729] = "W", [891] = "%", [904] = "@", [1030] = "—",
} do
	for _, c in utf8.codes(letras) do OSWALD[c] = ancho end
end
function M.ancho(t, letra, tam)
	if letra == Enum.Font.Arcade then return (utf8.len(t) or #t) * tam * 0.5714 end
	local n = 0
	for _, c in utf8.codes(t) do n += OSWALD[c] or 700 end
	return n / 1000 * 0.675 * tam
end
function M.tamano(l) -- el tamaño con que sale de verdad un texto
	local tam = math.min(l.TextSize, 100)
	if M.letra > 0 and not l.TextScaled then
		tam += M.letra
		local tope = l:FindFirstChildOfClass("UITextSizeConstraint")
		if tope then tam = math.min(tam, tope.MaxTextSize) end
	end
	return tam
end
local met = {}
local NADA = {} -- "atributo borrado" en lo que cambió un cliente
-- ===== La red =====
-- Con internet de verdad nadie ve lo mismo al mismo tiempo. Con `M.red = true`, todo mensaje tarda medio `M.ping` en llegar y los cuerpos se ven
-- donde estaban hace un rato: a una persona la mueve su propio aparato (el servidor la ve con medio ping de atraso; los demás, con uno entero y lo
-- que Roblox tarda en suavizarla) y a un enemigo lo mueve el servidor.
M.red, M.suaviza = false, 0.07
local rastros = {} -- [datos de la pieza] = { de = quién la mueve, lista = { { cuando, CFrame } } }
local function atraso(de)
	if lado == "prueba" or lado == de then return 0 end
	return if lado == "servidor" then M.ping / 2 elseif de == "servidor" then M.ping / 2 + M.suaviza else M.ping + M.suaviza
end
local function seVe(d) -- dónde ve esa pieza quien pregunta; nil = donde está
	local r = rastros[d]
	local cuando = if r then T - atraso(r.de) else T
	if cuando >= T then return nil end
	local l = r.lista
	for i = #l, 1, -1 do
		if l[i][1] <= cuando then
			local sigue = l[i + 1]
			return if sigue then l[i][2]:Lerp(sigue[2], (cuando - l[i][1]) / (sigue[1] - l[i][1])) else nil
		end
	end
	return if l[1] then l[1][2] else nil
end
local oyenNietos = false -- ¿alguien escucha DescendantAdded?
local function senalDe(d, k)
	if k == "DescendantAdded" then oyenNietos = true end
	d.sen[k] = d.sen[k] or senal()
	return d.sen[k]
end
local SEGUN = {} -- [propiedad] = function(objeto) → ¿contesta?, qué: las que dependen de quién pregunta (se llenan más abajo)
Inst.__index = function(self, k)
	local d = rawget(self, "d")
	if not d.loc and not M.red then -- lo de casi siempre: una propiedad que ningún cliente ha cambiado a solas (ningún método se llama igual que una)
		local v = d.p[k]
		if v ~= nil and not SEGUN[k] then return v end
	end
	if k == "Parent" then return d.padre end
	if k == "ClassName" then return d.clase end
	local segun = SEGUN[k]
	if segun then
		local si, v = segun(self)
		if si then return v end
	end
	local suyos = met[d.clase]
	local f = suyos and suyos[k]
	if f then return f end
	local loc = d.loc
	if loc then
		local suyo = loc[lado]
		if suyo then
			local v = suyo[k]
			if v ~= nil then return v end
		end
	end
	if M.red and rastros[d] and (k == "CFrame" or k == "Position") then
		local cf = seVe(d)
		if cf then return if k == "CFrame" then cf else cf.Position end
	end
	local v = d.p[k]
	if v ~= nil then return v end
	if k == "Position" and d.p.CFrame then return self.CFrame.Position end
	if k == "TouchEnabled" then return d.p.PreferredInput == Enum.PreferredInput.Touch end -- una prueba puede fijarlo aparte (celular con mando)
	if d.clase == "Attachment" and (k == "WorldPosition" or k == "WorldCFrame") then
		local w = if d.padre and d.padre.d.clase ~= "Terrain" then d.padre.CFrame * d.p.CFrame else d.p.CFrame
		return if k == "WorldCFrame" then w else w.Position
	end
	if k == "IsLoaded" and (d.clase == "ImageLabel" or d.clase == "ImageButton") then
		local va = M.llegaron[d.p.Image]
		return d.p.Image ~= "" and (va == "Success" or va == nil and not M.internet)
	end
	if k == "IsLoaded" and d.clase == "Sound" then return not M.internet or d.p.SoundId == "" or M.llegaron[d.p.SoundId] == "Success" end
	if k == "RequestQueueSize" and d.clase == "ContentProvider" then
		local n = 0
		for _, va in M.llegaron do n += if va == "Loading" then 1 else 0 end
		return n
	end
	if k == "PreferredTextSize" and d.clase == "GuiService" then return if M.letra > 0 then Enum.PreferredTextSize.Large else Enum.PreferredTextSize.Medium end
	if k == "TextBounds" and (d.clase == "TextLabel" or d.clase == "TextButton" or d.clase == "TextBox") then -- lo que mide lo escrito, a ojo
		local l = M.tamano(self)
		return v2(M.ancho(d.p.Text, d.p.Font, l), l)
	end
	if SENALES[k] then return senalDe(d, k) end
	f = met.Instance[k]
	if f then return f end
	if NIL[k] then return nil end
	if k == "Archivable" then return true end
	local h = hijoLlamado(d, k)
	if h then return h end
	error(`{d.clase} "{d.p.Name}" no tiene "{tostring(k)}" (en el simulador)`, 2)
end
local function ponerPadre(self, nuevo)
	local d = self.d
	if d.muerto and nuevo then error("La propiedad Parent está bloqueada: " .. d.p.Name) end
	local viejo = d.padre
	if viejo == nuevo then return end
	if deCliente() and d.lado == nil then error("Un cliente quiso mover algo del servidor: " .. d.p.Name, 3) end
	if viejo then
		local i = table.find(viejo.d.hijos, self)
		if i then table.remove(viejo.d.hijos, i) end
		d.padre = nil
		local x = viejo.d.sen.ChildRemoved
		if x then if d.lado then x:FireAqui(self) else x:Fire(self) end end
	end
	d.padre = nuevo
	if nuevo then
		table.insert(nuevo.d.hijos, self)
		local x = nuevo.d.sen.ChildAdded
		if x then if d.lado then x:FireAqui(self) else x:Fire(self) end end
		local arriba = if oyenNietos then nuevo else nil
		while arriba do
			local s = arriba.d.sen.DescendantAdded
			if s then
				local function avisa(y)
					if y.d.lado then s:FireAqui(y) else s:Fire(y) end
					for _, h in y.d.hijos do avisa(h) end
				end
				avisa(self)
			end
			arriba = arriba.d.padre
		end
		if M.internet then M.seDibuja(self) end
		if next(oyenMarca) and not viejo then
			local arriba = nuevo
			while arriba.d.padre do arriba = arriba.d.padre end
			if arriba == M.juego then
				local function baja(y)
					for marca in y.d.marcas or {} do
						local s = oyenMarca[marca]
						if s then if y.d.lado then s:FireAqui(y) else s:Fire(y) end end
					end
					for _, h in y.d.hijos do baja(h) end
				end
				baja(self)
			end
		end
	end
end
-- Con BreakJointsOnDeath = false, Roblox suelta las articulaciones de quien muere (cae como un trapo) hasta que alguien las devuelva.
local function trapo(c)
	for _, h in c.d.rig or {} do
		local q = h.junta.d
		q.p.IsKinematic, q.p.Enabled = false, false
		for _, mio in q.loc or {} do mio.IsKinematic, mio.Enabled = nil, nil end
	end
end
-- El cuerpo propio lo mueve su dueño y eso sí le llega a los demás.
local FISICA = { CFrame = true, Position = true, AssemblyLinearVelocity = true }
local NADA = {}
-- Lo que Roblox no deja cambiar desde el juego, sólo desde el archivo del lugar (herramientas/permisos.py). Cada clase, con lo que hereda.
local cerradas = setmetatable({}, { __index = function(t, clase)
	local suyas, c = {}, PERMISOS[clase]
	while c do
		for k, permiso in c[2] do suyas[k] = permiso end
		c = PERMISOS[c[1]]
	end
	t[clase] = suyas
	return suyas
end })
M.textos = nil -- si una prueba pone aquí una tabla, se anota todo texto que se pinte: [texto] = nombre del letrero
-- Lo mismo en lo que trae varios números juntos: un vector o un color. (Una fuerza sí puede ser infinita; un tamaño no.)
local function torcido(k, v)
	local de = getmetatable(v)
	if de == V3 then
		return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or k == "Size" and math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) == math.huge
	elseif de == V2 then
		return v.X ~= v.X or v.Y ~= v.Y
	elseif de == C3 then
		return v.R ~= v.R or v.G ~= v.G or v.B ~= v.B
	end
	return false
end
Inst.__newindex = function(self, k, v)
	local d = rawget(self, "d")
	if k == "Text" and M.textos and type(v) == "string" then M.textos[v] = d.p.Name end
	if k == "Parent" then return ponerPadre(self, v) end
	if k == "TextScaled" and v == true then self.TextWrapped = true end -- Roblox lo enciende solo
	if type(v) == "number" and v ~= v or type(v) == "table" and torcido(k, v) then error("NaN en " .. d.p.Name .. "." .. k, 2) end
	if cerradas[d.clase][k] then error(`The current thread cannot write '{k}' (lacking capability {cerradas[d.clase][k]})`, 2) end
	if k == "Position" and d.p.CFrame then
		k, v = "CFrame", self.CFrame.Rotation + v
	elseif k == "WorldCFrame" or k == "WorldPosition" then
		error("El simulador no cambia " .. k .. " de un ancla", 2)
	end
	if (k == "CFrame" or k == "Transform" or k == "C0" or k == "C1") and roto(v) then error("NaN en la posición o el giro de " .. d.p.Name .. "." .. k, 2) end
	if d.lado == nil and deCliente() and not (FISICA[k] and d.padre == lado.d.p.Character) then
		-- cambio que sólo ve este cliente
		d.loc = d.loc or {}
		local mio = d.loc[lado] or {}
		d.loc[lado] = mio
		if self[k] ~= v then
			mio[k] = v
			if d.propSen[k] then d.propSen[k]:FireAqui() end
		end
		return
	end
	if d.loc then -- lo que manda el servidor pisa lo que cada cliente hubiera cambiado
		for _, mio in d.loc do mio[k] = nil end
	end
	if k == "CFrame" and rastros[d] and lado == "servidor" and rastros[d].de ~= "servidor" then table.clear(rastros[d].lista) end -- lo llevó a otro lado
	if d.clase == "Humanoid" and k == "Health" then
		if d.p.Health <= 0 then return end
		v = math.clamp(v, 0, d.p.MaxHealth)
		if v == d.p.Health then return end
		d.p.Health = v
		senalDe(d, "HealthChanged"):Fire(v)
		if v <= 0 then
			senalDe(d, "Died"):Fire()
			if not d.p.BreakJointsOnDeath and d.padre then trapo(d.padre) end
		end
		return
	end
	if d.clase == "UserInputService" or d.p[k] ~= v then
		d.p[k] = v
		if k == "ScreenInsets" then
			local x, y, ancho, alto = M.orillas(self, servicios.Workspace.d.p.CurrentCamera.d.p.ViewportSize)
			d.p.AbsoluteSize, d.p.AbsolutePosition = v2(ancho, alto), v2(x, y)
		end
		if k == "ViewportSize" then -- el tamaño de la ventana es de todas las cámaras
			for _, j in M.jugadores() do
				local cam = j.d.camara
				if cam and cam ~= self and cam.d.propSen[k] then cam.d.propSen[k]:Fire() end
				for _, g in j.PlayerGui:GetChildren() do
					if g.d.clase == "ScreenGui" then
						local _, _, ancho, alto = M.orillas(g, v)
						g.d.p.AbsoluteSize = v2(ancho, alto)
						if g.d.propSen.AbsoluteSize then g.d.propSen.AbsoluteSize:Fire() end
					end
				end
			end
		end
		if d.propSen[k] then
			if d.lado then d.propSen[k]:FireAqui() else d.propSen[k]:Fire() end
		end
		if k == "Image" and M.internet then M.seDibuja(self) end
	end
end
Inst.__tostring = function(self) return self.d.p.Name end

servicios = {}
local I = {}
met.Instance = I
function I:IsA(c) return esA(self.d.clase, c) end
function I:GetChildren()
	if lado == "prueba" then return table.clone(self.d.hijos) end
	local r = {}
	for _, h in self.d.hijos do if visible(h) then table.insert(r, h) end end
	return r
end
function I:GetDescendants()
	local r = {}
	local function baja(x) for _, h in x.d.hijos do if visible(h) then table.insert(r, h) baja(h) end end end
	baja(self)
	return r
end
function I:FindFirstChild(n, rec)
	local h = hijoLlamado(self.d, n)
	if h or not rec then return h end
	for _, x in self:GetDescendants() do if x.d.p.Name == n then return x end end
	return nil
end
function I:FindFirstChildOfClass(c) for _, h in self.d.hijos do if h.d.clase == c and visible(h) then return h end end return nil end
function I:FindFirstChildWhichIsA(c, rec) for _, h in if rec then self:GetDescendants() else self.d.hijos do if esA(h.d.clase, c) and visible(h) then return h end end return nil end
function I:Clone()
	local pares = {}
	local function copiar(de)
		local x = crear(de.d.clase)
		pares[de] = x
		for k, v in de.d.p do x.d.p[k] = v end
		for k, v in de.d.loc and de.d.loc[lado] or {} do x.d.p[k] = v end -- lo que este cliente le cambió también es suyo
		for k, v in de.d.atr do x.d.atr[k] = v end
		x.d.marcas = de.d.marcas and table.clone(de.d.marcas)
		for _, h in de:GetChildren() do copiar(h).Parent = x end
		return x
	end
	local x = copiar(self)
	for _, copia in pares do -- como en Roblox: lo que apuntaba a una pieza copiada apunta a su copia
		for k, v in copia.d.p do
			if type(v) == "table" and getmetatable(v) == Inst and pares[v] then copia.d.p[k] = pares[v] end
		end
	end
	return x
end
function I:WaitForChild(n, limite)
	local desde = T
	while true do
		local h = hijoLlamado(self.d, n)
		if h then return h end
		if limite and T - desde > limite then return nil end
		if not limite and T - desde > 30 then error("WaitForChild infinito: " .. self.d.p.Name .. "." .. n) end
		task.wait(0.03)
	end
end
function I:AddTag(m)
	self.d.marcas = self.d.marcas or {}
	self.d.marcas[m] = true
	if self.d.clase == "SurfaceAppearance" and string.sub(m, 1, 5) == "Piel_" then self.d.p.DeQuien = string.sub(m, 6) end -- para saber qué paquete pide (ver «Internet lento»)
end
function I:HasTag(m) return self.d.marcas ~= nil and self.d.marcas[m] == true end
function I:RemoveTag(m) if self.d.marcas then self.d.marcas[m] = nil end end
function I:IsDescendantOf(o)
	local p = self.d.padre
	while p do if p == o then return true end p = p.d.padre end
	return false
end
function I:Destroy()
	if self.d.muerto then return end
	if self.d.lado == nil and deCliente() then -- sólo desaparece para ese cliente
		self.d.oculto = self.d.oculto or {}
		self.d.oculto[lado] = true
		return
	end
	local x = self.d.sen.Destroying
	if x then if self.d.lado then x:FireAqui() else x:Fire() end end
	self:ClearAllChildren()
	ponerPadre(self, nil)
	self.d.muerto = true
end
function I:ClearAllChildren() for _, h in table.clone(self.d.hijos) do h:Destroy() end end
function I:GetAttribute(k)
	local suyo = self.d.atrLoc and self.d.atrLoc[lado]
	if suyo and suyo[k] ~= nil then return if suyo[k] == NADA then nil else suyo[k] end
	return self.d.atr[k]
end
function I:GetAttributes()
	local todos = table.clone(self.d.atr)
	for k, v in self.d.atrLoc and self.d.atrLoc[lado] or {} do todos[k] = if v == NADA then nil else v end
	return todos
end
function I:SetAttribute(k, v)
	-- como en Roblox: nombres sin espacios ni símbolos, y nada de tablas ni instancias
	if type(k) ~= "string" or not string.match(k, "^[%w_]+$") or #k > 100 or string.sub(k, 1, 3) == "RBX" then error("Nombre de atributo no válido: " .. tostring(k), 2) end
	if type(v) == "function" or type(v) == "thread" or (type(v) == "table" and (getmetatable(v) == nil or getmetatable(v) == Inst)) then error("Un atributo no puede guardar eso: " .. k, 2) end
	if type(v) == "number" and v ~= v then error("NaN en el atributo " .. k, 2) end
	local d = self.d
	if d.lado == nil and deCliente() then
		if self:GetAttribute(k) == v then return end
		d.atrLoc = d.atrLoc or {}
		d.atrLoc[lado] = d.atrLoc[lado] or {}
		d.atrLoc[lado][k] = if v == nil then NADA else v
		if d.atrSen[k] then d.atrSen[k]:FireAqui() end
		if d.sen.AttributeChanged then d.sen.AttributeChanged:FireAqui(k) end
		return
	end
	if d.atr[k] == v then return end
	self.d.atr[k] = v
	if self.d.atrSen[k] then self.d.atrSen[k]:Fire() end
	if self.d.sen.AttributeChanged then self.d.sen.AttributeChanged:Fire(k) end
end
function M.oyentes(x) -- todas las conexiones vivas de una instancia
	local r = {}
	for _, de in { x.d.sen, x.d.propSen, x.d.atrSen } do
		for cual, s in de do for _, con in s.c do table.insert(r, { de = con.lado, f = con.f, cual = cual }) end end
	end
	return r
end
function I:GetAttributeChangedSignal(k) self.d.atrSen[k] = self.d.atrSen[k] or senal() return self.d.atrSen[k] end
function I:GetPropertyChangedSignal(k) self.d.propSen[k] = self.d.propSen[k] or senal() return self.d.propSen[k] end
-- Herramientas (Tool): equipar una guarda las demás en la mochila, como en Roblox.
met.PhysicsService = {
	RegisterCollisionGroup = function(_, n) M.grupos[n] = M.grupos[n] or {} end,
	IsCollisionGroupRegistered = function(_, n) return M.grupos[n] ~= nil end,
	CollisionGroupSetCollidable = function(_, a, b, si)
		assert(M.grupos[a] and M.grupos[b], "ese grupo de choque no existe")
		M.grupos[a][b], M.grupos[b][a] = si, si
	end,
	CollisionGroupsAreCollidable = function(_, a, b) return (M.grupos[a] or {})[b] ~= false end,
}
M.grupos = { Default = {} } -- grupos de choque: con quién no choca cada uno
met.Humanoid = {
	SetStateEnabled = function(h, estado, si) h.d.estados = h.d.estados or {} h.d.estados[estado.Name] = si end,
	GetStateEnabled = function(h, estado) return (h.d.estados or {})[estado.Name] ~= false end,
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
met.Model = {
	PivotTo = function(self, c)
		local r = self:FindFirstChild("HumanoidRootPart")
		if r then r.CFrame = c end
	end,
	GetPivot = function(self)
		local r = self:FindFirstChild("HumanoidRootPart")
		return if r then r.CFrame else CFrame.new()
	end,
	ScaleTo = function(self, f)
		local antes = self.d.escala or 1
		local k, centro = f / antes, self.d.p.WorldPivot or CFrame.new()
		self.d.escala = f
		for _, x in self:GetDescendants() do
			if x:IsA("BasePart") then
				local r = centro:ToObjectSpace(x.CFrame)
				x.Size, x.CFrame = x.Size * k, centro * (CFrame.new(r.Position * k) * r.Rotation)
			elseif x.d.clase == "SpecialMesh" then
				x.Scale *= k
				x.Offset *= k
			elseif x.d.clase == "Attachment" then
				x.CFrame = CFrame.new(x.CFrame.Position * k) * x.CFrame.Rotation
			end
		end
	end,
}
met.Beam = { SetTextureOffset = function(v, n) v.d.desfase = n or 0 end }
met.ParticleEmitter = { Emit = function(e, n)
	if M.grabando then M.nacer(e, n or 1) end
end, Clear = function(e) M.nacidas[e] = nil end }
M.sonidos, M.ultimosSonidos = 0, {}
met.Sound = { Play = function(s)
	if M.internet then M.bajar(s.SoundId) end
	M.sonidos += 1
	s.d.p.Playing = true
	table.insert(M.ultimosSonidos, { id = tonumber(string.match(s.SoundId, "%d+")), lado = lado, t = T, vol = s.Volume })
	if #M.ultimosSonidos > 400 then table.remove(M.ultimosSonidos, 1) end
end, Stop = function(s) s.d.p.Playing = false end }

-- ===== Remotos =====
-- Lo que viaja llega copiado: las tablas no se comparten, las funciones se pierden y un objeto que ya no está en el juego llega vacío.
local function viaja(x, camino)
	if type(x) == "function" then return nil end
	if type(x) ~= "table" then return x end
	if getmetatable(x) ~= nil then
		local d = rawget(x, "d") -- sólo los objetos del juego lo tienen
		return if type(d) == "table" and d.clase and not x:IsDescendantOf(M.juego) then nil else x
	end
	local r, n = {}, #x
	for i = 1, n do r[i] = viaja(x[i], camino) end
	for k, v in x do
		if type(k) == "number" and k >= 1 and k <= n then continue end
		assert(type(k) == "string" and n == 0, `Tabla que Roblox no manda completa en {camino}: índice {tostring(k)}`)
		r[k] = viaja(v, camino .. "." .. k)
	end
	return r
end
local function viajan(nombre, ...)
	local a = table.pack(...)
	for i = 1, a.n do a[i] = viaja(a[i], nombre) end
	return table.unpack(a, 1, a.n)
end
local function llegaTarde(f) -- medio ping después
	local co = coroutine.create(f)
	ladoDe[co] = "servidor"
	programar(T + M.ping / 2, co)
end
met.RemoteEvent = {
	FireServer = function(self, ...)
		assert(deCliente(), "FireServer desde el servidor")
		if M.red then
			local de, args = lado, table.pack(viajan(self.d.p.Name, ...))
			llegaTarde(function() if M.clientes[de] then senalDe(self.d, "OnServerEvent"):Fire(de, table.unpack(args, 1, args.n)) end end)
			return
		end
		senalDe(self.d, "OnServerEvent"):Fire(lado, viajan(self.d.p.Name, ...))
	end,
	FireClient = function(self, j, ...)
		assert(not deCliente(), "FireClient desde un cliente")
		if not M.clientes[j] then return end
		if M.red then
			local args = table.pack(viajan(self.d.p.Name, ...))
			llegaTarde(function() if M.clientes[j] then M.mandar(self, j, table.unpack(args, 1, args.n)) end end)
			return
		end
		M.mandar(self, j, viajan(self.d.p.Name, ...))
	end,
}
function M.mandar(self, j, ...)
	if self.d.p.Name == "Efecto" then
		table.insert(M.mandados, (...))
		table.insert(M.efectos, (...))
	end
	local s, hubo = senalDe(self.d, "OnClientEvent"), false
	for _, con in table.clone(s.c) do
		if con.lado == j then hubo = true avisar(con, ...) end
	end
	if not hubo then -- Roblox guarda los mensajes hasta que alguien los escucha
		local args = table.pack(...)
		table.insert(M.guardados, { evento = self, j = j, args = args, desde = T })
	end
end
M.guardados = {}
M.clientes = {}
M.nueva = function(clase) return crear(clase) end -- una instancia suelta, para probar el propio simulador
M.mandados = {} -- efectos mandados en el cuadro actual
M.efectos = {}
function M.mandadosHasta() -- los que se mandaron desde la última vez que se preguntó
	local r = M.efectos
	M.efectos = {}
	return r
end

-- ===== Servicios =====
local game = crear("DataModel", "game")
M.juego = game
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
camara.d.p.ViewportSize = v2(1280, 720)
workspace.d.p.CurrentCamera, workspace.d.p.Gravity = camara, 196.2
for _, s in { "ReplicatedStorage", "ServerScriptService", "ServerStorage", "InsertService", "StarterPlayer", "Lighting", "SoundService", "GuiService", "MaterialService", "ReplicatedFirst" } do servicio(s) end
-- Los materiales propios que pone nube.py al publicar: M.texturas = { Slate = true, … }
M.texturas = {}
met.MaterialService = { GetMaterialVariant = function(_, material, nombre) return if nombre == "Pixel" and M.texturas[material.Name] then {} else nil end }
met.DataModel = {
	GetService = function(_, n) return servicios[n] or error("Servicio sin imitar: " .. n) end,
	BindToClose = function(_, f) M.alCerrar = f end, -- (M.avisarReinicio: que se publicó otra versión y este servidor se va a reiniciar)
	IsLoaded = function() return not M.cargando end,
}
-- La portada (ReplicatedFirst) corre antes que lo demás. M.cargando = true: el juego todavía no termina de llegar; M.llego() avisa que ya.
function M.avisarReinicio(segundos, porque) senalDe(game.d, "ServerRestartScheduled"):Fire({ UnixTimestamp = math.floor(M.HORA0 + T + segundos) }, porque or Enum.CloseReason.DeveloperUpdate, {}) end
function M.llego() M.cargando = false senalDe(game.d, "Loaded"):Fire() end
M.sinRoblox = deCadaQuien() -- quién ya quitó la pantalla de carga de Roblox
met.ReplicatedFirst = { RemoveDefaultLoadingScreen = function() M.sinRoblox[lado] = T end }
game.d.p.JobId, game.d.p.PlaceVersion = "servidor-1", 100
-- De quién es el juego: en las pruebas nadie tiene ese número, salvo quien entre con M.entrar(nombre, M.DUENO).
M.DUENO = 777001
game.d.p.CreatorType, game.d.p.CreatorId = Enum.CreatorType.User, M.DUENO
M.game, M.workspace, M.Players = game, workspace, Players

servicio("RunService")
local pasosRender = {}
local porLado = {}
met.RunService = setmetatable({
	IsServer = function() return not deCliente() end,
	IsClient = deCliente,
	IsStudio = function() return M.studio == true end,
	BindToRenderStep = function(_, nombre, prioridad, f)
		table.insert(pasosRender, { nombre = nombre, prioridad = prioridad, f = f, lado = lado })
		table.sort(pasosRender, function(a, b) return a.prioridad < b.prioridad end)
	end,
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
		for i = #animando, 1, -1 do -- dos animaciones de la misma propiedad: la primera se cancela entera, como en Roblox
			local x = animando[i]
			if x.o == o and x.lado == lado then
				for k in x.meta do
					if meta[k] ~= nil then table.remove(animando, i) break end
				end
			end
		end
		table.insert(animando, { o = o, meta = meta, desde = desde, t0 = T + (info.espera or 0), dur = math.max(info.t, 1e-6), dir = info.dir, estilo = info.estilo, tw = tw, lado = lado })
	end
	function tw.Cancel() tw.vivo = false end
	return tw
end }
local function curva(estilo, f) -- la forma "Out" de cada estilo
	local n = if estilo then estilo.Name else "Quad"
	if n == "Linear" then return f
	elseif n == "Sine" then return math.sin(f * math.pi / 2)
	elseif n == "Cubic" then return 1 - (1 - f) ^ 3
	elseif n == "Quart" then return 1 - (1 - f) ^ 4
	elseif n == "Quint" then return 1 - (1 - f) ^ 5
	elseif n == "Exponential" then return if f >= 1 then 1 else 1 - 2 ^ (-10 * f)
	elseif n == "Circular" then return math.sqrt(1 - (f - 1) ^ 2)
	elseif n == "Back" then return 1 + 2.70158 * (f - 1) ^ 3 + 1.70158 * (f - 1) ^ 2
	elseif n == "Elastic" then return if f <= 0 then 0 elseif f >= 1 then 1 else 2 ^ (-10 * f) * math.sin((f * 10 - 0.75) * 2.0944) + 1
	elseif n == "Bounce" then return 1 - math.abs(math.cos(f * f * 7.85)) * (1 - f)
	end
	return 1 - (1 - f) * (1 - f)
end
local function pasoAnimaciones()
	for i = #animando, 1, -1 do
		local a = animando[i]
		local f = math.clamp((T - a.t0) / a.dur, 0, 1)
		if a.tw.vivo and not a.o.d.muerto then
			local g = if a.dir == Enum.EasingDirection.In then 1 - curva(a.estilo, 1 - f) elseif a.dir == Enum.EasingDirection.InOut then (if f < 0.5 then (1 - curva(a.estilo, 1 - f * 2)) / 2 else 0.5 + curva(a.estilo, f * 2 - 1) / 2) else curva(a.estilo, f)
			lado = a.lado
			for k, v in a.meta do a.o[k] = if f >= 1 then v else mezcla(a.desde[k], v, g) end
			lado = "prueba"
		else
			f = 1
		end
		if f >= 1 then table.remove(animando, i) a.tw.Completed:Fire() end
	end
end
servicio("HttpService")
met.HttpService = { GenerateGUID = function() return "guid" .. math.random(1e9) end, JSONDecode = function(_, s) -- sólo listas de nombre y número
	local r = {}
	for k, v in string.gmatch(s, '"([^"]+)"%s*:%s*([%d%.]+)') do r[k] = tonumber(v) end
	return r
end }
servicio("StarterGui")
M.coreGui = deCadaQuien() -- qué partes de la pantalla de Roblox tiene prendidas cada quien
met.StarterGui = { SetCoreGuiEnabled = function(_, que, si)
	M.coreGui[lado] = M.coreGui[lado] or {}
	M.coreGui[lado][que.Name] = si
end }
-- Lo que se vende con Robux, de mentira. Pases: M.pases[userId][idDelPase] = true; M.pasesCaidos = cuántas consultas fallan. M.compras = las
-- ventanas de compra que se abrieron. M.precios[id] = lo que cuesta algo (199 si no se dice; false = Roblox no contesta).
M.pases, M.pasesCaidos, M.compras, M.precios = {}, 0, {}, {}
servicio("MarketplaceService")
met.MarketplaceService = {
	UserOwnsGamePassAsync = function(_, quien, pase)
		task.wait(0.1)
		if M.pasesCaidos > 0 then M.pasesCaidos -= 1 error("Roblox no contestó (a propósito)") end
		return M.pases[quien] ~= nil and M.pases[quien][pase] == true
	end,
	PromptGamePassPurchase = function(_, j, pase) table.insert(M.compras, { j = j, pase = pase }) end,
	PromptProductPurchase = function(_, j, id)
		table.insert(M.compras, { j = j, producto = id })
		M.pasarRecibos(j) -- al abrirse la ventana, Roblox vuelve a pasar los recibos que quedaron sin cerrar
	end,
	GetProductInfoAsync = function(_, id, tipo)
		task.wait(0.1)
		assert(M.precios[id] ~= false, "HTTP 429 (a propósito)")
		return { Name = tipo.Name .. " " .. id, PriceInRobux = M.precios[id] or 199, IsForSale = true }
	end,
}
-- Recibos de lo que se compra varias veces. M.cobrar(j, id, robux) = el jugador aceptó la ventana: Roblox le cobra y le pasa el recibo al juego
-- (ProcessReceipt). Los que no se contestan con PurchaseGranted se quedan en M.recibos y vuelven a pasar con otra compra o al entrar otra vez.
-- M.sinRegistrar = a cuántas respuestas buenas no les hace caso (también pasa de verdad). M.dobles = true: cada recibo pasa dos veces a la vez.
-- Si el juego todavía no puso ProcessReceipt, Roblox da el recibo por entregado y ya no vuelve: queda en M.perdidos.
M.recibos, M.sinRegistrar, M.dobles, M.perdidos = {}, 0, false, {}
local folio = 0
function M.pasarRecibos(j)
	local f = rawget(servicios.MarketplaceService, "d").p.ProcessReceipt
	for _, r in table.clone(M.recibos) do
		if r.PlayerId == j.UserId and not f then
			table.insert(M.perdidos, table.remove(M.recibos, table.find(M.recibos, r)))
		elseif r.PlayerId == j.UserId then
			for _ = 1, if M.dobles then 2 else 1 do
				M.lanzarEn("servidor", function()
					if f(table.clone(r)).Name ~= "PurchaseGranted" then return end
					local i = table.find(M.recibos, r)
					if M.sinRegistrar > 0 then M.sinRegistrar -= 1 elseif i then table.remove(M.recibos, i) end
				end)
			end
		end
	end
end
function M.cobrar(j, id, robux)
	folio += 1
	local r = { PurchaseId = "recibo-" .. folio, PlayerId = j.UserId, ProductId = id, CurrencySpent = robux or M.precios[id] or 199, PlaceIdWherePurchased = 1 }
	table.insert(M.recibos, r)
	M.pasarRecibos(j)
	return r.PurchaseId
end
-- Los números que Roblox le dio a lo que se vende, como los pone herramientas/nube.py. Llamar antes de M.iniciar: M.ponerVentas({ Monedas1 = 501, … }).
function M.ponerVentas(ids)
	local numeros = {}
	for clave, id in ids do table.insert(numeros, `"{clave}":{id}`) end
	local nota = crear("StringValue", "Ventas")
	nota.Value = "{" .. table.concat(numeros, ",") .. "}"
	nota.Parent = servicios.ServerStorage
end
function M.terminarCompra(j, pase, comprado) -- lo que pasa cuando el jugador acepta o cierra la ventana de Roblox
	if comprado then
		M.pases[j.UserId] = M.pases[j.UserId] or {}
		M.pases[j.UserId][pase] = true
	end
	senalDe(servicios.MarketplaceService.d, "PromptGamePassPurchaseFinished"):Fire(j, pase, comprado)
end
met.GuiService = { GetGuiInset = function() return v2(0, 58) end }
-- Invitar amigos. M.invitan[userId] = true (puede), false (no puede) o "falla" (Roblox no contesta); M.invitan.todos = lo de los demás (sin
-- decir nada, no pueden). M.invitaciones =
-- las ventanas que se abrieron. M.llegadas[userId] = lo que Roblox dice de cómo llegó alguien (Player:GetJoinData).
M.invitan, M.invitaciones, M.llegadas = {}, {}, {}
servicio("SocialService")
met.SocialService = {
	CanSendGameInviteAsync = function(_, j)
		task.wait(0.2)
		local si = M.invitan[j.UserId]
		if si == nil then si = M.invitan.todos end
		assert(si ~= "falla", "HTTP 500 (a propósito)")
		return si == true
	end,
	PromptGameInvite = function(_, j, como)
		assert(j and j.ClassName == "Player" and (como == nil or como.ClassName == "ExperienceInviteOptions"), "PromptGameInvite: argumentos")
		table.insert(M.invitaciones, { j = j, dice = como and como.PromptMessage })
	end,
}
servicio("TextService")
met.TextService = { GetTextSize = function(_, t, tam, letra, caja) -- ya con lo que pidió el jugador
	assert(type(t) == "string" and type(tam) == "number", "Unable to cast value to Object")
	tam = math.min(tam, 100) + M.letra
	local mas, n, lleva = 0, 1, ""
	for palabra in string.gmatch(t, "%S+") do
		local junto = if lleva == "" then palabra else lleva .. " " .. palabra
		if lleva ~= "" and M.ancho(junto, letra, tam) > caja.X then
			n += 1
			junto = palabra
		end
		lleva = junto
		mas = math.max(mas, M.ancho(lleva, letra, tam))
	end
	return v2(math.ceil(mas), math.ceil(n * tam))
end }
servicio("UserInputService")
servicios.UserInputService.d.p.PreferredInput = Enum.PreferredInput.Touch
servicios.UserInputService.d.p.MouseBehavior, servicios.UserInputService.d.p.MouseIconEnabled = Enum.MouseBehavior.Default, true
met.UserInputService = {
	GetFocusedTextBox = function() return nil end,
	GetMouseLocation = function() return M.raton or v2(640, 360) end,
	IsMouseButtonPressed = function() return M.apretado == true end,
	GetImageForKeyCode = function(_, tecla) return "rbxasset://textures/ui/Controls/xbox" .. string.gsub(tecla.Name, "Button", "") .. ".png" end,
}
M.precargados = 0
servicio("ContentProvider")
M.llegaron = {} -- contenido → "Success", "Failure"…
local cambiaron = {}
-- Le llega (o le falla) un contenido a todos los aparatos.
function M.llega(id, estado)
	M.llegaron[id] = estado
	if cambiaron[id] then cambiaron[id]:Fire(Enum.AssetFetchStatus[estado]) end
end
M.pedidos = {} -- cuántas veces se pidió cada contenido suelto
M.pedidoComo = {} -- con qué se pidió por adelantado: "texto" (el puro número: Roblox sólo reconoce así las imágenes) o la clase del objeto
-- Internet lento: M.internet = { juntos = 8, tarda = function(id) return segundos end } (nil en `tarda`: no llega). Cada contenido baja una
-- vez, en el orden en que se pidió: por PreloadAsync o por dibujarse. Sin esto todo está ya en el aparato. M.cuando[id]: a qué hora llegó.
M.internet, M.cuando, M.pidieron = nil, {}, {}
local enCamino, bajandoYa = {}, 0
local CARAS_CIELO = { "SkyboxFt", "SkyboxBk", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SkyboxDn" }
local function atender()
	while M.internet and bajandoYa < M.internet.juntos and #enCamino > 0 do
		local id = table.remove(enCamino, 1)
		local tarda = M.internet.tarda(id)
		if tarda then
			bajandoYa += 1
			lanzarEn("servidor", function()
				task.wait(tarda)
				bajandoYa -= 1
				M.cuando[id] = T
				M.llega(id, "Success")
				atender()
			end)
		end
	end
end
local function bajar(id)
	if type(id) == "string" and id ~= "" and M.llegaron[id] == nil then
		M.pidieron[id] = T
		M.llega(id, "Loading")
		table.insert(enCamino, id)
		atender()
	end
end
-- Los contenidos que trae un objeto. `deTextura`: también el paquete de su SurfaceAppearance, que PreloadAsync no sabe pedir.
local function contenidos(x, deTextura)
	local d, r = x.d, {}
	local p = d.p
	if d.clase == "MeshPart" then
		r[1] = p.MeshId
	elseif d.clase == "SurfaceAppearance" then
		local lista = deTextura and p.DeQuien and servicios.ReplicatedStorage:FindFirstChild("Texturas")
		r[1] = lista and lista:GetAttribute(p.DeQuien) or nil
	elseif d.clase == "ImageLabel" or d.clase == "ImageButton" then
		r[1] = p.Image
	elseif d.clase == "Decal" or d.clase == "Texture" or d.clase == "Beam" or d.clase == "Trail" or d.clase == "ParticleEmitter" then
		r[1] = p.Texture
	elseif d.clase == "Sound" and not deTextura then
		r[1] = p.SoundId
	elseif d.clase == "Sky" then
		for _, c in CARAS_CIELO do table.insert(r, p[c]) end
	end
	return r
end
-- Algo quedó a la vista de un aparato: Roblox pide lo que le falte.
local function seDibuja(x)
	for _, id in contenidos(x, true) do bajar(id) end
	for _, h in x.d.hijos do seDibuja(h) end
end
M.seDibuja = function(x)
	local arriba = x
	while arriba.d.padre do
		arriba = arriba.d.padre
		if arriba.d.clase == "Workspace" or arriba.d.clase == "Lighting" or arriba.d.clase == "PlayerGui" then
			seDibuja(x)
			return
		end
	end
end
M.bajar = bajar
-- Cómo se ve una pieza: su color y si va lisa (nil: todavía no se ve). Con textura propia su color no se nota: sólo el baño de la textura. Con
-- internet lento, la forma que no ha bajado no se ve, y sin su textura la pieza se queda lisa, de su propio color.
local function falta(id) return M.internet ~= nil and type(id) == "string" and id ~= "" and M.llegaron[id] ~= "Success" end
M.falta = falta
function M.aspecto(x)
	local color = x.Color
	if x.d.clase ~= "MeshPart" then return color, false end
	if falta(x.d.p.MeshId) then return nil, false end
	if x.Material.Name == "Neon" then return color, false end
	local piel, espera = x:FindFirstChildOfClass("SurfaceAppearance"), x:FindFirstChild("PielEnEspera")
	if piel then
		local lista = servicios.ReplicatedStorage:FindFirstChild("Texturas")
		if falta(lista and piel.d.p.DeQuien and lista:GetAttribute(piel.d.p.DeQuien)) then return color, true end
		return piel.Color, false
	elseif espera then -- con su imagen suelta (client/Pieles)
		if falta(x.d.p.TextureContent.Uri) then return color, true end
		return BLANCO, false
	end
	return color, false
end
met.ContentProvider = {
	PreloadAsync = function(_, lista, cada)
		M.precargados += #lista
		for _, x in lista do
			if type(x) == "string" then M.pedidoComo[x] = "texto" elseif x.d.clase == "Sound" then M.pedidoComo[x.d.p.SoundId] = "Sound" end
		end
		if M.internet then
			local ids, vistos = {}, {}
			local function junta(id)
				if type(id) == "string" and id ~= "" and not vistos[id] then
					vistos[id] = true
					table.insert(ids, id)
					bajar(id)
				end
			end
			local function mira(x)
				for _, id in contenidos(x, false) do junta(id) end
				for _, h in x.d.hijos do mira(h) end
			end
			for _, x in lista do
				if type(x) == "string" then
					M.pedidos[x] = (M.pedidos[x] or 0) + 1
					junta(x)
				else
					mira(x)
				end
			end
			for _, id in ids do
				while M.llegaron[id] == "Loading" do task.wait(0.05) end
				if cada then cada(id, Enum.AssetFetchStatus[M.llegaron[id] or "Success"]) end
			end
			return
		end
		task.wait(0.5)
		for _, x in lista do
			if type(x) == "string" then
				M.pedidos[x] = (M.pedidos[x] or 0) + 1
				if M.alPedir then M.alPedir(x, M.pedidos[x]) end
			end
			if cada then
				local id = if type(x) == "string" then x elseif x:IsA("ImageLabel") then x.Image else ""
				cada(id, Enum.AssetFetchStatus[M.llegaron[id] or "Success"])
			end
		end
	end,
	GetAssetFetchStatus = function(_, id)
		return Enum.AssetFetchStatus[M.llegaron[id] or if not M.internet and string.sub(id, 1, 6) == "malla:" then "Success" else "None"]
	end,
	GetAssetFetchStatusChangedSignal = function(_, id)
		cambiaron[id] = cambiaron[id] or senal()
		return cambiaron[id]
	end,
}
servicio("CollectionService")
met.CollectionService = {
	AddTag = function(_, x, marca) x:AddTag(marca) end,
	RemoveTag = function(_, x, marca) x:RemoveTag(marca) end,
	GetTagged = function(_, marca)
		local r = {}
		for _, x in M.juego:GetDescendants() do if x:HasTag(marca) then table.insert(r, x) end end
		return r
	end,
	GetInstanceAddedSignal = function(_, marca)
		oyenMarca[marca] = oyenMarca[marca] or senal()
		return oyenMarca[marca]
	end,
}
do
	local cuentas = servicio("Stats")
	cuentas.MemoryTrackingEnabled = true
	for _, n in { "InstanceCount", "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "ShadowsTriangleCount", "UI2DDrawcallCount", "UI3DDrawcallCount", "RenderGPUFrameTime", "RenderCPUFrameTime", "FrameTime", "HeartbeatTime" } do
		cuentas.d.p[n] = 0
	end
end
met.Stats = { GetTotalMemoryUsageMb = function() return 900 end, GetMemoryUsageMbForTag = function(_, que) return 4 * #que.Name end }
servicio("LogService")
M.dicho = {} -- lo que ya salió en la consola antes de que alguien escuchara
met.LogService = { GetLogHistory = function() return table.clone(M.dicho) end }
-- Roblox escribe algo en la consola de un jugador.
function M.consola(j, texto)
	M.lanzarEn(j, function() servicios.LogService.MessageOut:FireAqui(texto, Enum.MessageType.MessageError) end)
end
crear("ChatWindowConfiguration").Parent = servicio("TextChatService")
crear("ChatInputBarConfiguration").Parent = servicios.TextChatService
met.Camera = { ViewportPointToRay = function(s, x, y)
	local vp, t = s.ViewportSize, math.tan(math.rad(s.FieldOfView) / 2)
	local d = rotar(s.CFrame, v3((x / vp.X * 2 - 1) * t * vp.X / vp.Y, (1 - y / vp.Y * 2) * t, -1))
	return { Origin = s.CFrame.Position, Direction = d.Unit }
end, ScreenPointToRay = function(s, x, y) return s:ViewportPointToRay(x, y + 58) end } -- cuenta desde abajo de la barra de Roblox
-- Así vienen de fábrica en un lugar que no lo escribe (valores medidos, Roblox 0.751).
Players.d.p.CharacterAutoLoads = true
servicios.TextChatService.d.p.ChatVersion = Enum.ChatVersion.LegacyChatService
servicios.Lighting.d.p.GlobalShadows, servicios.Lighting.d.p.LightingStyle, servicios.Lighting.d.p.PrioritizeLightingQuality = false, Enum.LightingStyle.Soft, false
servicios.StarterPlayer.d.p.CameraMinZoomDistance, servicios.StarterPlayer.d.p.CameraMaxZoomDistance, servicios.StarterPlayer.d.p.EnableMouseLockOption = 0.5, 400, true
met.Players = {
	GetPlayers = function(s) local r = {} for _, h in s.d.hijos do if h.d.clase == "Player" then table.insert(r, h) end end return r end,
	GetPlayerByUserId = function(s, id) for _, h in s.d.hijos do if h.d.p.UserId == id then return h end end return nil end,
	GetPlayerFromCharacter = function(s, c) for _, h in s.d.hijos do if c and h.d.p.Character == c then return h end end return nil end,
}

-- DataStore de mentira: guarda copias (como el de verdad) y puede fallar a propósito.
-- M.datosCaidos = t: todo falla hasta el segundo t (y M.tardaFalla = s: cada falla se hace esperar s segundos). M.tardaRespuesta = s: la siguiente llamada escribe a tiempo, pero contesta s segundos después.
M.almacen, M.userIds, M.fallosDatos, M.datosCaidos, M.tardaFalla, M.tardaRespuesta, M.escrituras = {}, {}, 0, 0, 0, 0, 0
local function copia(x, camino)
	local t = type(x)
	if t == "table" then
		assert(getmetatable(x) == nil, "No se puede guardar un objeto de Roblox en " .. camino)
		local r, n = {}, #x
		for k, v in x do
			-- se guarda como JSON: o lista sin huecos o diccionario con nombres
			assert(if n > 0 then type(k) == "number" and k <= n else type(k) == "string", `Tabla que Roblox no guarda bien: {camino}.{tostring(k)}`)
			r[k] = copia(v, camino .. "." .. tostring(k))
		end
		return r
	end
	assert(t ~= "function" and t ~= "thread" and not (t == "number" and (x ~= x or math.abs(x) == math.huge)), "Dato imposible de guardar en " .. camino)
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
		if M.tiempo() < M.datosCaidos then
			if M.tardaFalla > 0 then task.wait(M.tardaFalla) end
			error("DataStore caído (a propósito)")
		end
		local nuevo, ids = f(if t[clave] then copia(t[clave], clave) else nil)
		if nuevo == nil then return nil end
		M.escrituras += 1
		t[clave] = copia(nuevo, clave)
		M.userIds[clave] = ids
		if M.tardaRespuesta > 0 then
			local s = M.tardaRespuesta
			M.tardaRespuesta = 0
			task.wait(s)
		end
		return copia(nuevo, clave)
	end }
end }

-- ===== Espacio: rayos contra cajas y esferas =====
local rejillas = {}
local CELDA = 40
local function armarRejilla(raiz) -- una por cada carpeta que alguien pide revisar
	local rejilla = {}
	for _, p in raiz:GetDescendants() do
		if p:IsA("BasePart") and (p.d.p.CanQuery or p.d.p.Name == "Pared") then -- (la pared de una cortina se prende y se apaga)
			local c, s = p.d.p.CFrame, p.d.p.Size
			local info = { p = p, inv = c:Inverse(), cf = c, m = s / 2, cuna = p.d.clase == "WedgePart" or p.d.p.Shape == Enum.PartType.Wedge }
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
	return rejilla
end
function M.mapaCambio() rejillas = {} end -- llamar si una prueba pone o quita paredes a media partida
M.rayosLanzados = 0
-- Buscador de caminos: aquí va derecho y a ras del suelo. Una prueba puede cambiar M.ruta por la suya (nil: no hay por dónde).
M.caminosPedidos = 0
function M.ruta(a, b)
	local va = v3(b.X - a.X, 0, b.Z - a.Z)
	local n = math.max(1, math.ceil(va.Magnitude / 4))
	local t = {}
	for i = 0, n do
		local f = i / n
		t[i + 1] = v3(a.X + va.X * f, 0, a.Z + va.Z * f)
	end
	return t
end
servicio("PathfindingService")
servicio("PhysicsService")
servicio("LocalizationService")
met.PathfindingService = { CreatePath = function(_, como)
	local c, puntos = { Status = Enum.PathStatus.NoPath }, {}
	function c.ComputeAsync(_, a, b)
		task.wait(0.05)
		M.caminosPedidos += 1
		puntos = M.ruta(a, b, como) or {}
		c.Status = if #puntos > 0 then Enum.PathStatus.Success else Enum.PathStatus.NoPath
	end
	function c.GetWaypoints()
		local t = {}
		for i, p in puntos do t[i] = { Position = p, Action = Enum.PathWaypointAction.Walk, Label = "" } end
		return t
	end
	return c
end }
met.Workspace = {
	GetServerTimeNow = function() return M.HORA0 + T end,
	BulkMoveTo = function(_, ps, cs)
		for i, p in ps do
			if p.d.lado == nil and deCliente() then
				p.CFrame = cs[i]
			else
				if roto(cs[i]) then error("NaN en la posición o el giro de " .. p.d.p.Name, 2) end
				p.d.p.CFrame = cs[i]
			end
		end
	end,
	Raycast = function(_, o, d, params)
		M.rayosLanzados += 1
		local suyas = {}
		local raices = params.FilterDescendantsInstances
		if params.FilterType == Enum.RaycastFilterType.Exclude then -- todo menos eso: aquí, lo que no se mueve
			raices = {}
			for _, x in workspace.d.hijos do
				if (x.d.p.Name == "Mapa" or x.d.p.Name == "Lomas" or x.d.p.Name == "Practica" or x.d.p.Name == "Cortina") and visible(x) then table.insert(raices, x) end
			end
		end
		for i, raiz in raices do
			rejillas[raiz] = rejillas[raiz] or armarRejilla(raiz)
			suyas[i] = rejillas[raiz]
		end
		local mejor, quien, giro, cara = 1.0000001, nil, nil, nil
		local visto = {}
		local pasos = math.max(1, math.ceil(math.max(math.abs(d.X), math.abs(d.Z)) / (CELDA / 2)))
		for s = 0, pasos do
			local k = math.floor((o.X + d.X * s / pasos) / CELDA) * 10000 + math.floor((o.Z + d.Z * s / pasos) / CELDA)
			for _, rejilla in suyas do for _, info in rejilla[k] or {} do
				if not visto[info] and info.p.d.p.CanQuery and not (params.RespectCanCollide and not info.p.d.p.CanCollide) then
					visto[info] = true
					local lo, ld, mitad = info.inv * o, rotar(info.inv, d), info.m
					local t0, t1, por = -math.huge, math.huge, "Y"
					local a, b, m = lo.X, ld.X, mitad.X -- (los tres ejes, desenrollados: esto corre miles de veces por segundo simulado)
					if math.abs(b) < 1e-9 then
						if math.abs(a) > m then t0, t1 = 1, 0 end
					else
						local u, w = (-m - a) / b, (m - a) / b
						if u > w then u, w = w, u end
						if u > t0 then t0, por = u, "X" end
						t1 = math.min(t1, w)
					end
					a, b, m = lo.Y, ld.Y, mitad.Y
					if math.abs(b) < 1e-9 then
						if math.abs(a) > m then t0, t1 = 1, 0 end
					else
						local u, w = (-m - a) / b, (m - a) / b
						if u > w then u, w = w, u end
						if u > t0 then t0, por = u, "Y" end
						t1 = math.min(t1, w)
					end
					a, b, m = lo.Z, ld.Z, mitad.Z
					if math.abs(b) < 1e-9 then
						if math.abs(a) > m then t0, t1 = 1, 0 end
					else
						local u, w = (-m - a) / b, (m - a) / b
						if u > w then u, w = w, u end
						if u > t0 then t0, por = u, "Z" end
						t1 = math.min(t1, w)
					end
					if info.cuna then -- la rampa: baja por -Z y sube hasta +Z
						local a, b = lo.Y / info.m.Y - lo.Z / info.m.Z, ld.Y / info.m.Y - ld.Z / info.m.Z
						if math.abs(b) < 1e-9 then
							if a > 0 then t0, t1 = 1, 0 end
						elseif b < 0 then
							if -a / b > t0 then t0, por = -a / b, "R" end
						else
							t1 = math.min(t1, -a / b)
						end
					end
					if t0 <= t1 and t0 >= 0 and t0 < mejor then
						local s = if por == "R" or ld[por] <= 0 then 1 else -1
						mejor, quien, giro = t0, info.p, info.cf
						cara = if por == "R" then v3(0, 1 / info.m.Y, -1 / info.m.Z).Unit else v3(if por == "X" then s else 0, if por == "Y" then s else 0, if por == "Z" then s else 0)
					end
				end
			end end
		end
		return if quien then { Instance = quien, Position = o + d * mejor, Normal = rotar(giro, cara), Distance = d.Magnitude * mejor, Material = quien.Material } else nil
	end,
}

-- ===== Jugadores =====
-- Cuerpo R15 de bloques: articulación, pieza, de cuál cuelga, dónde se une en cada una y su tamaño.
local HUESOS = {
	{ "Root", "LowerTorso", "HumanoidRootPart", v3(0, -1, 0), v3(0, -0.2, 0), v3(2, 0.4, 1) },
	{ "Waist", "UpperTorso", "LowerTorso", v3(0, 0.2, 0), v3(0, -0.8, 0), v3(2, 1.6, 1) },
	{ "Neck", "Head", "UpperTorso", v3(0, 0.8, 0), v3(0, -0.6, 0), v3(1.2, 1.2, 1.2) },
}
for _, l in { { "Right", 1 }, { "Left", -1 } } do
	local n, x = l[1], l[2]
	for _, h in {
		{ n .. "Shoulder", n .. "UpperArm", "UpperTorso", v3(x, 0.563, 0), v3(-x * 0.5, 0.394, 0), v3(1, 1.169, 1) },
		{ n .. "Elbow", n .. "LowerArm", n .. "UpperArm", v3(0, -0.334, 0), v3(0, 0.259, 0), v3(1, 1.052, 1) },
		{ n .. "Wrist", n .. "Hand", n .. "LowerArm", v3(0, -0.501, 0), v3(0, 0.125, 0), v3(1, 0.3, 1) },
		{ n .. "Hip", n .. "UpperLeg", "LowerTorso", v3(x * 0.5, -0.2, 0), v3(0, 0.421, 0), v3(1, 1.217, 1) },
		{ n .. "Knee", n .. "LowerLeg", n .. "UpperLeg", v3(0, -0.401, 0), v3(0, 0.379, 0), v3(1, 1.193, 1) },
		{ n .. "Ankle", n .. "Foot", n .. "LowerLeg", v3(0, -0.547, 0), v3(0, 0.102, 0), v3(1, 0.3, 1) },
	} do table.insert(HUESOS, h) end
end
-- Otros cuerpos además del de bloques, medidos en Roblox: M.cuerpo[nombre] = uno de M.cuerpos (antes de que entre).
-- `de` / `aqui`: el punto donde se une, visto desde la pieza de la que cuelga y desde ella; `cuelga`: donde Roblox pone los accesorios.
M.cuerpo = {}
local CUERPOS = {
	clasico = { cadera = 2.19, raiz = v3(2, 2, 1),
		LowerTorso = { tam = v3(1.99, 0.4, 1), de = v3(0, -1, 0), aqui = v3(0, -0.2, 0) },
		UpperTorso = { tam = v3(1.94, 1.7, 1), de = v3(0, 0.2, 0), aqui = v3(0, -0.85, 0), cuelga = { NeckAttachment = v3(0, 0.85, 0), BodyBackAttachment = v3(0, -0.21, 0.5), RightCollarAttachment = v3(0.97, 0.85, 0), LeftCollarAttachment = v3(-0.97, 0.85, 0) } },
		Head = { tam = v3(1.16, 1.18, 1.16), de = v3(0, 0.85, 0), aqui = v3(0, -0.58, 0), cuelga = { HatAttachment = v3(0, 0.59, 0), FaceFrontAttachment = v3(0, 0, -0.58), FaceCenterAttachment = v3(0, -0.09, 0) } },
		RightUpperArm = { tam = v3(1, 1.24, 1), de = v3(0.97, 0.6, 0), aqui = v3(-0.5, 0.42, 0), cuelga = { RightShoulderAttachment = v3(0, 0.62, 0) } },
		RightLowerArm = { tam = v3(1, 1.12, 1), de = v3(0, -0.35, 0), aqui = v3(0, 0.28, 0) },
		RightHand = { tam = v3(0.98, 0.32, 1.03), de = v3(0, -0.53, 0), aqui = v3(0, 0.13, 0) },
		RightUpperLeg = { tam = v3(0.99, 1.36, 0.97), de = v3(0.5, -0.2, 0), aqui = v3(0, 0.47, 0) },
		RightLowerLeg = { tam = v3(0.99, 1.3, 0.97), de = v3(0, -0.45, 0), aqui = v3(0, 0.41, 0) },
		RightFoot = { tam = v3(1.01, 0.31, 1), de = v3(0, -0.6, 0), aqui = v3(0, 0.11, 0) },
		LeftUpperArm = { tam = v3(1, 1.24, 1), de = v3(-0.97, 0.6, 0), aqui = v3(0.5, 0.42, 0), cuelga = { LeftShoulderAttachment = v3(0, 0.62, 0) } },
		LeftLowerArm = { tam = v3(1, 1.12, 1), de = v3(0, -0.35, 0), aqui = v3(0, 0.28, 0) },
		LeftHand = { tam = v3(0.98, 0.32, 1.03), de = v3(0, -0.53, 0), aqui = v3(0, 0.13, 0) },
		LeftUpperLeg = { tam = v3(0.99, 1.36, 0.97), de = v3(-0.5, -0.2, 0), aqui = v3(0, 0.47, 0) },
		LeftLowerLeg = { tam = v3(0.99, 1.3, 0.97), de = v3(0, -0.45, 0), aqui = v3(0, 0.41, 0) },
		LeftFoot = { tam = v3(1.01, 0.31, 1), de = v3(0, -0.6, 0), aqui = v3(0, 0.11, 0) },
	},
	alto = { cadera = 3.10, raiz = v3(2, 2.1, 1),
		LowerTorso = { tam = v3(2.07, 0.55, 1.14), de = v3(0, -1.05, 0), aqui = v3(0, -0.28, 0) },
		UpperTorso = { tam = v3(2.07, 2.2, 1.14), de = v3(0, 0.28, 0), aqui = v3(0, -1.1, 0), cuelga = { NeckAttachment = v3(0, 1.1, 0), BodyBackAttachment = v3(0, -0.28, 0.57), RightCollarAttachment = v3(1.03, 1.1, 0), LeftCollarAttachment = v3(-1.03, 1.1, 0) } },
		Head = { tam = v3(1.13, 1.13, 1.13), de = v3(0, 1.1, 0), aqui = v3(0, -0.55, 0), cuelga = { HatAttachment = v3(0, 0.56, 0), FaceFrontAttachment = v3(0, 0, -0.56), FaceCenterAttachment = v3(0, -0.09, 0) } },
		RightUpperArm = { tam = v3(1.13, 1.65, 1.13), de = v3(1.03, 0.77, 0), aqui = v3(-0.56, 0.56, 0), cuelga = { RightShoulderAttachment = v3(0, 0.82, 0) } },
		RightLowerArm = { tam = v3(1.13, 1.48, 1.13), de = v3(0, -0.47, 0), aqui = v3(0, 0.36, 0) },
		RightHand = { tam = v3(1.07, 0.37, 1.23), de = v3(0, -0.71, 0), aqui = v3(0, 0.15, 0) },
		RightUpperLeg = { tam = v3(1.02, 1.92, 1.02), de = v3(0.52, -0.28, 0), aqui = v3(0, 0.67, 0) },
		RightLowerLeg = { tam = v3(1.02, 1.89, 1.02), de = v3(0, -0.63, 0), aqui = v3(0, 0.6, 0) },
		RightFoot = { tam = v3(1.08, 0.4, 1.13), de = v3(0, -0.86, 0), aqui = v3(0, 0.14, 0) },
		LeftUpperArm = { tam = v3(1.13, 1.65, 1.13), de = v3(-1.03, 0.77, 0), aqui = v3(0.56, 0.56, 0), cuelga = { LeftShoulderAttachment = v3(0, 0.82, 0) } },
		LeftLowerArm = { tam = v3(1.13, 1.48, 1.13), de = v3(0, -0.47, 0), aqui = v3(0, 0.36, 0) },
		LeftHand = { tam = v3(1.07, 0.37, 1.23), de = v3(0, -0.71, 0), aqui = v3(0, 0.15, 0) },
		LeftUpperLeg = { tam = v3(1.02, 1.92, 1.02), de = v3(-0.52, -0.28, 0), aqui = v3(0, 0.67, 0) },
		LeftLowerLeg = { tam = v3(1.02, 1.89, 1.02), de = v3(0, -0.63, 0), aqui = v3(0, 0.6, 0) },
		LeftFoot = { tam = v3(1.08, 0.4, 1.13), de = v3(0, -0.86, 0), aqui = v3(0, 0.14, 0) },
	},
	delgado = { cadera = 2.77, raiz = v3(1.4, 2.1, 0.85),
		LowerTorso = { tam = v3(1.38, 0.42, 0.86), de = v3(0, -1.05, 0), aqui = v3(0, -0.21, 0) },
		UpperTorso = { tam = v3(1.27, 2.02, 0.86), de = v3(0, 0.21, 0), aqui = v3(0, -1.01, 0), cuelga = { NeckAttachment = v3(0, 1.01, 0), BodyBackAttachment = v3(0, -0.25, 0.43), RightCollarAttachment = v3(0.63, 1.01, 0), LeftCollarAttachment = v3(-0.63, 1.01, 0) } },
		Head = { tam = v3(1.02, 1.08, 1.02), de = v3(0, 1.01, 0), aqui = v3(0, -0.52, 0), cuelga = { HatAttachment = v3(0, 0.54, 0), FaceFrontAttachment = v3(0, 0, -0.51), FaceCenterAttachment = v3(0, -0.08, 0) } },
		RightUpperArm = { tam = v3(0.7, 1.48, 0.85), de = v3(0.63, 0.71, 0), aqui = v3(-0.35, 0.5, 0), cuelga = { RightShoulderAttachment = v3(0, 0.74, 0) } },
		RightLowerArm = { tam = v3(0.7, 1.33, 0.85), de = v3(0, -0.42, 0), aqui = v3(0, 0.33, 0) },
		RightHand = { tam = v3(0.66, 0.37, 0.93), de = v3(0, -0.64, 0), aqui = v3(0, 0.15, 0) },
		RightUpperLeg = { tam = v3(0.68, 1.79, 0.77), de = v3(0.34, -0.21, 0), aqui = v3(0, 0.62, 0) },
		RightLowerLeg = { tam = v3(0.68, 1.63, 0.77), de = v3(0, -0.59, 0), aqui = v3(0, 0.52, 0) },
		RightFoot = { tam = v3(0.72, 0.36, 0.85), de = v3(0, -0.75, 0), aqui = v3(0, 0.12, 0) },
		LeftUpperArm = { tam = v3(0.7, 1.48, 0.85), de = v3(-0.63, 0.71, 0), aqui = v3(0.35, 0.5, 0), cuelga = { LeftShoulderAttachment = v3(0, 0.74, 0) } },
		LeftLowerArm = { tam = v3(0.7, 1.33, 0.85), de = v3(0, -0.42, 0), aqui = v3(0, 0.33, 0) },
		LeftHand = { tam = v3(0.66, 0.37, 0.93), de = v3(0, -0.64, 0), aqui = v3(0, 0.15, 0) },
		LeftUpperLeg = { tam = v3(0.68, 1.79, 0.77), de = v3(-0.34, -0.21, 0), aqui = v3(0, 0.62, 0) },
		LeftLowerLeg = { tam = v3(0.68, 1.63, 0.77), de = v3(0, -0.59, 0), aqui = v3(0, 0.52, 0) },
		LeftFoot = { tam = v3(0.72, 0.36, 0.85), de = v3(0, -0.75, 0), aqui = v3(0, 0.12, 0) },
	},
	encorvado = { cadera = 2.33, raiz = v3(1.4, 1.8, 0.85),
		LowerTorso = { tam = v3(0.76, 1.19, 0.94), de = v3(0, -0.79, 0), aqui = v3(0.01, -0.16, 0.01) },
		UpperTorso = { tam = v3(0.73, 1.98, 1.11), de = v3(0.01, 0.26, -0.02), aqui = v3(0, -0.72, 0.02), cuelga = { NeckAttachment = v3(-0.01, 0.76, -0.09), BodyBackAttachment = v3(-0.03, 0.3, 0.53), RightCollarAttachment = v3(0.26, 0.78, 0.12), LeftCollarAttachment = v3(-0.26, 0.77, 0.11) } },
		Head = { tam = v3(0.76, 0.94, 0.82), de = v3(0, 0.78, -0.03), aqui = v3(0, -0.11, 0.38), cuelga = { HatAttachment = v3(0, 0.43, -0.1), FaceFrontAttachment = v3(0, -0.24, -0.4), FaceCenterAttachment = v3(0, -0.21, -0.1) } },
		RightUpperArm = { tam = v3(0.48, 0.91, 0.56), de = v3(0.3, 0.52, 0.24), aqui = v3(-0.16, 0.26, -0.05), cuelga = { RightShoulderAttachment = v3(0.01, 0.26, -0.01) } },
		RightLowerArm = { tam = v3(0.24, 1, 0.29), de = v3(0.16, -0.42, 0.21), aqui = v3(-0.03, 0.46, 0.07) },
		RightHand = { tam = v3(0.23, 0.67, 0.38), de = v3(0.06, -0.34, -0.03), aqui = v3(0.06, 0.35, 0.1) },
		RightUpperLeg = { tam = v3(0.35, 1.33, 0.56), de = v3(0.24, -0.27, 0.05), aqui = v3(0.02, 0.16, -0.05) },
		RightLowerLeg = { tam = v3(0.2, 1.68, 0.34), de = v3(0.02, -0.72, -0.05), aqui = v3(0.01, 0.44, -0.05) },
		RightFoot = { tam = v3(0.3, 0.34, 0.77), de = v3(0, -0.7, 0.03), aqui = v3(-0.06, 0.13, 0.21) },
		LeftUpperArm = { tam = v3(0.48, 0.91, 0.56), de = v3(-0.3, 0.53, 0.24), aqui = v3(0.16, 0.27, -0.04), cuelga = { LeftShoulderAttachment = v3(-0.01, 0.27, -0.02) } },
		LeftLowerArm = { tam = v3(0.24, 1, 0.29), de = v3(-0.16, -0.43, 0.21), aqui = v3(0.03, 0.45, 0.07) },
		LeftHand = { tam = v3(0.23, 0.67, 0.38), de = v3(-0.06, -0.34, -0.03), aqui = v3(-0.07, 0.35, 0.1) },
		LeftUpperLeg = { tam = v3(0.34, 0.86, 0.44), de = v3(-0.22, -0.27, 0.06), aqui = v3(-0.01, 0.45, 0.01) },
		LeftLowerLeg = { tam = v3(0.2, 1.65, 0.36), de = v3(-0.02, -0.42, 0), aqui = v3(-0.01, 0.66, -0.06) },
		LeftFoot = { tam = v3(0.3, 0.34, 0.77), de = v3(0.01, -0.52, 0.03), aqui = v3(0.06, 0.12, 0.21) },
	},
}
local function variante(de, cambios) -- el mismo cuerpo con unas partes distintas
	local c = table.clone(CUERPOS[de])
	for n, x in cambios do c[n] = x end
	return c
end
local function cabeza(tam, cuello, sombrero, frente, medio)
	return { Head = { tam = tam, de = v3(0, 0.8, 0), aqui = cuello, cuelga = { HatAttachment = sombrero, FaceFrontAttachment = frente, FaceCenterAttachment = medio } } }
end
CUERPOS.concuello = variante("clasico", cabeza(v3(1.24, 1.65, 1.35), v3(0, -0.66, 0.12), v3(0, 0.75, -0.02), v3(0, -0.07, -0.65), v3(0, 0.06, 0.12)))
CUERPOS.cabezon = variante("clasico", cabeza(v3(1.82, 1.88, 1.82), v3(0, -0.84, 0.21), v3(0, 0.92, 0.05), v3(0, -0.12, -0.86), v3(0, 0.03, 0.02)))
CUERPOS.sincabeza = variante("clasico", cabeza(v3(1, 1, 1), v3(0, -0.5, 0), v3(0, 0.6, 0), v3(0, 0, -0.6), v3(0, 0, 0)))
CUERPOS.pez = variante("clasico", cabeza(v3(1.86, 3.48, 4.2), v3(0, -1.14, -0.76), v3(0, 0.73, -0.2), v3(0, 0.42, -1.93), v3(0, -0.44, -0.4)))
CUERPOS.tirano = variante("clasico", cabeza(v3(1.61, 2.38, 3.22), v3(0, -0.73, 0.55), v3(0, 1.16, -0.1), v3(0, 0.77, -1.35), v3(0, -0.73, 0.55)))
CUERPOS.llama = variante("clasico", cabeza(v3(2.34, 2.52, 1.5), v3(0, -0.44, 0.25), v3(0, 0.27, -0.05), v3(0, -0.67, -0.64), v3(0, -0.36, 0.16)))
local LISA = { HatAttachment = v3(0, 0.6, 0), FaceFrontAttachment = v3(0, 0, -0.6), FaceCenterAttachment = v3(0, -0.09, 0) }
CUERPOS.mago = variante("clasico", { -- el pecho trae una hombrera de más de un lado: su centro no es el del cuerpo
	LowerTorso = { tam = v3(2.17, 0.8, 1.55), de = v3(0, -1, 0), aqui = v3(0, -0.42, 0.13) },
	UpperTorso = { tam = v3(2.85, 2.51, 1.36), de = v3(0, -0.03, 0.13), aqui = v3(0.24, -1.37, 0.03), cuelga = { NeckAttachment = v3(0.24, 0.23, 0.03), BodyBackAttachment = v3(0.24, -0.77, 0.53), RightCollarAttachment = v3(1.24, 0.23, 0.03), LeftCollarAttachment = v3(-0.76, 0.23, 0.03) } },
	Head = { tam = v3(1.2, 1.2, 1.2), de = v3(0.24, 0.23, 0.03), aqui = v3(0, -0.59, 0), cuelga = LISA },
	RightUpperArm = { tam = v3(0.91, 1.34, 0.92), de = v3(1.24, 0, 0.03), aqui = v3(-0.36, 0.46, -0.01), cuelga = { RightShoulderAttachment = v3(0.14, 0.65, -0.01) } },
	RightLowerArm = { tam = v3(1.31, 0.94, 0.78), de = v3(0.14, -0.27, -0.01), aqui = v3(-0.25, 0.55, 0.01) },
	RightHand = { tam = v3(0.88, 1.1, 0.78), de = v3(-0.25, -0.21, 0.01), aqui = v3(0.04, 0.34, 0.09) },
	LeftUpperArm = { tam = v3(0.91, 1.34, 0.92), de = v3(-0.76, 0, 0.03), aqui = v3(0.36, 0.46, -0.01), cuelga = { LeftShoulderAttachment = v3(-0.14, 0.65, -0.01) } },
	LeftLowerArm = { tam = v3(1.31, 0.94, 0.78), de = v3(-0.14, -0.27, -0.01), aqui = v3(0.25, 0.55, 0.01) },
	LeftHand = { tam = v3(0.88, 1.1, 0.78), de = v3(0.25, -0.21, 0.01), aqui = v3(-0.04, 0.34, 0.09) },
})
CUERPOS.gigante = variante("clasico", {
	LowerTorso = { tam = v3(0.35, 0.53, 0.48), de = v3(0, -1, 0), aqui = v3(0, 0.25, -0.32) },
	UpperTorso = { tam = v3(2.6, 5.03, 2.41), de = v3(0, 0.65, -0.32), aqui = v3(0, -0.29, -0.18), cuelga = { NeckAttachment = v3(0, 1.31, -0.18), BodyBackAttachment = v3(0, 0.76, 0.44), RightCollarAttachment = v3(0.73, 1.68, -0.18), LeftCollarAttachment = v3(-0.73, 1.68, -0.18) } },
	Head = { tam = v3(1.2, 1.2, 1.2), de = v3(0, 1.31, -0.18), aqui = v3(0, -0.59, 0), cuelga = LISA },
	RightUpperArm = { tam = v3(1.23, 2.62, 1.26), de = v3(0.92, 1.07, -0.18), aqui = v3(-0.42, -0.37, -0.01), cuelga = { RightShoulderAttachment = v3(-0.4, -0.01, -0.01) } },
	RightLowerArm = { tam = v3(1.03, 0.97, 1.04), de = v3(0.16, -1.15, -0.01), aqui = v3(-0.1, 0.18, 0.02) },
	RightHand = { tam = v3(0.93, 1.51, 0.89), de = v3(-0.02, -0.37, -0.04), aqui = v3(0.06, 0.41, 0.02) },
	LeftUpperArm = { tam = v3(1.23, 2.62, 1.26), de = v3(-0.92, 1.07, -0.18), aqui = v3(0.42, -0.37, -0.01), cuelga = { LeftShoulderAttachment = v3(0.4, -0.01, -0.01) } },
	LeftLowerArm = { tam = v3(1.03, 0.97, 1.04), de = v3(-0.16, -1.15, -0.01), aqui = v3(0.1, 0.18, 0.02) },
	LeftHand = { tam = v3(0.93, 1.51, 0.89), de = v3(0.02, -0.37, -0.04), aqui = v3(-0.06, 0.41, 0.02) },
})
M.cuerpos = {}
for n in CUERPOS do table.insert(M.cuerpos, n) end
table.sort(M.cuerpos)
M.r6 = {} -- [nombre] = true: usa el cuerpo viejo de Roblox (sólo se imita su letrero)
local PIEL, PANTALON, ZAPATO = c3(0.93, 0.76, 0.6), c3(0.2, 0.22, 0.35), c3(0.14, 0.14, 0.18)
M.colorDe = {} -- color de camisa por nombre
M.piernas = {} -- largo de sus piernas por nombre (1 = normal)
local function vestir(c, nombre)
	local camisa = M.colorDe[nombre] or c3(0.25, 0.45, 0.75)
	local partes = { HumanoidRootPart = c:FindFirstChild("HumanoidRootPart") }
	local rig = {}
	local f = M.piernas[nombre] or 1
	local otro = CUERPOS[M.cuerpo[nombre]]
	if otro and partes.HumanoidRootPart then partes.HumanoidRootPart.Size = otro.raiz end
	for _, h in HUESOS do
		local p = crear("MeshPart", h[2])
		local n = h[2]
		local suya, cuelga = string.find(n, "Leg") or string.find(n, "Foot"), string.find(h[3], "Leg")
		p.Size = if suya then h[6] * v3(1, f, 1) else h[6]
		local suyo = otro and otro[n]
		if suyo then
			p.Size = suyo.tam
			local function punto(de, nombre, donde)
				local x = crear("Attachment", nombre)
				x.CFrame = CFrame.new(donde)
				x.Parent = de
			end
			for nombre, donde in suyo.cuelga or {} do punto(p, nombre, donde) end
			punto(p, h[1] .. "RigAttachment", suyo.aqui)
			punto(partes[h[3]], h[1] .. "RigAttachment", suyo.de)
		end
		p.Color = if n == "Head" or string.find(n, "Hand") or string.find(n, "LowerArm") then PIEL elseif string.find(n, "Foot") then ZAPATO elseif string.find(n, "Leg") or n == "LowerTorso" then PANTALON else camisa
		local a = crear("AnimationConstraint", h[1])
		a.Parent = p
		p.Parent = c
		partes[n] = p
		table.insert(rig, if suyo then { junta = a, pieza = p, de = partes[h[3]], c0 = CFrame.new(suyo.de), c1 = CFrame.new(-suyo.aqui) } else { junta = a, pieza = p, de = partes[h[3]], c0 = CFrame.new(if cuelga then h[4] * v3(1, f, 1) else h[4]), c1 = CFrame.new(if suya then h[5] * v3(1, -f, 1) else -h[5]) })
	end
	crear("Decal", "face").Parent = partes.Head
	local gorra = crear("Accessory", "Gorra") -- para comprobar que el casco la tapa
	local mango = crear("MeshPart", "Handle")
	mango.Size, mango.Color, mango.Parent = v3(1.3, 0.5, 1.3), c3(0.75, 0.2, 0.2), gorra
	local w = crear("Weld", "AccessoryWeld")
	w.Part0, w.Part1, w.C0 = partes.Head, mango, CFrame.new(0, 0.6, 0)
	w.Parent = mango
	gorra.Parent = c
	c.d.rig = rig
end
-- Cuerpos y modelos que el servidor le pide a Roblox. M.sinCuerpos = true: Roblox no contesta. M.modelos[id] = función que fabrica
-- lo que trae ese número (si no, un arma con su mango).
M.sinCuerpos, M.tardaCuerpos, M.modelos, M.cuerposPedidos = false, 0.1, {}, 0
met.Players.GetHumanoidDescriptionFromOutfitIdAsync = function(_, id)
	task.wait(M.tardaCuerpos)
	if M.sinCuerpos then error("Roblox no contestó (a propósito)") end
	local d = crear("HumanoidDescription")
	d.d.p.Name = "Traje" .. id
	return d
end
met.Players.CreateHumanoidModelFromDescriptionAsync = function(_, d)
	task.wait(M.tardaCuerpos)
	M.cuerposPedidos += 1
	local m = crear("Model", d.Name)
	local raiz = crear("Part", "HumanoidRootPart")
	raiz.Size, raiz.CFrame, raiz.Parent = v3(2, 2, 1), CFrame.new(0, 3, 0), m
	crear("Humanoid").Parent = m
	vestir(m, d.Name)
	for i, h in m.d.rig do
		h.pieza.CFrame = h.de.CFrame * h.c0 * h.c1
		h.pieza.TextureID = "rbxassetid://1"
		local punto = crear("Attachment", HUESOS[i][1] .. "RigAttachment")
		punto.CFrame = h.c1:Inverse()
		punto.Parent = h.pieza
	end
	m.d.rig = nil
	return m
end
-- M.tardaKit = { Puertas = 9 }: lo que tarda cada juego de piezas, para probar que da igual en qué orden lleguen (los demás, M.tardaCuerpos).
M.tardaKit, M.kitDe = {}, {}
met.InsertService = { LoadAsset = function(_, id)
	task.wait(M.tardaKit[M.kitDe[id]] or M.tardaCuerpos)
	if M.sinCuerpos then error("Roblox no contestó (a propósito)") end
	local m = crear("Model")
	if M.modelos[id] then
		M.modelos[id](m)
		return m
	end
	local t = crear("Tool", "Arma")
	t.Grip = CFrame.new(0, 0, -1.5)
	local h = crear("Part", "Handle")
	h.Size, h.Parent = v3(0.4, 1, 5), t
	crear("SpecialMesh").Parent = h
	t.Parent = m
	return m
end }
-- Modelos propios (los que sube herramientas/modelos.py). Antes de M.iniciar: M.ponerModelos({ Tipo = { "Pieza", … } }).
-- Si hay .herramientas/mallas/<Tipo>.json (M.mallas), salen con su tamaño y, en las vistas, con su forma.
M.mallas, M.ping = {}, 0 -- M.ping: segundos de ida y vuelta de la conexión de todos
function M.ponerModelos(tipos)
	local numeros, n = {}, 900000
	for tipo, nombres in tipos do
		n += 1
		table.insert(numeros, `"{tipo}":{n}`)
		local tam = M.mallas[tipo] or {}
		M.kitDe[n] = tipo
		M.modelos[n] = function(m)
			for _, pieza in nombres do
				local t = tam[pieza]
				local caja, p = crear("Model", pieza .. "_Node"), crear("MeshPart", pieza)
				p.Size = if t then v3(t[1], t[2], t[3]) else v3(2, 2, 2)
				p.d.p.MeshId = "malla:" .. tipo .. "/" .. pieza -- directo: un juego encendido no puede escribirla (ver permisos.luau)
				p.Material = Enum.Material.Plastic
				crear("SurfaceAppearance").Parent = p
				p.Parent = caja
				caja.Parent = m
			end
		end
	end
	local nota = crear("StringValue", "Modelos")
	nota.Value = "{" .. table.concat(numeros, ",") .. "}"
	nota.Parent = servicios.ServerStorage
end
-- Imágenes propias (las que sube herramientas/imagenes.py). Antes de M.iniciar: M.ponerImagenes({ "Llama", "CieloRuinas_Ft", … }).
M.imagenes = {}
function M.ponerImagenes(nombres)
	local numeros = {}
	for i, n in nombres do
		table.insert(numeros, `"{n}":{700000 + i}`)
		M.imagenes[`rbxassetid://{700000 + i}`] = n
	end
	local nota = crear("StringValue", "Imagenes")
	nota.Value = "{" .. table.concat(numeros, ",") .. "}"
	nota.Parent = servicios.ServerStorage
end
-- Como si nube.py hubiera anotado los paquetes de textura de estos modelos. Devuelve el de cada uno. Llamar antes de M.iniciar.
function M.ponerTexturas(nombres)
	local numeros, son = {}, {}
	for i, n in nombres do
		table.insert(numeros, `"{n}":{600000 + i}`)
		son[n] = `rbxassetid://{600000 + i}`
	end
	local nota = crear("StringValue", "Texturas")
	nota.Value = "{" .. table.concat(numeros, ",") .. "}"
	nota.Parent = servicios.ServerStorage
	return son
end
-- Como si ya estuvieran subidas estas canciones propias. Llamar antes de M.iniciar.
function M.ponerCanciones(nombres)
	local numeros = {}
	for i, n in nombres do table.insert(numeros, `"{n}":{800000 + i}`) end
	local nota = crear("StringValue", "Canciones")
	nota.Value = "{" .. table.concat(numeros, ",") .. "}"
	nota.Parent = servicios.ServerStorage
end
-- Coloca cada pieza del cuerpo según sus articulaciones, como las ve `quien`.
local function posar(c, quien)
	for _, h in c.d.rig or {} do
		local q = h.junta.d
		local mio = q.loc and q.loc[quien] or {}
		if (mio.IsKinematic or q.p.IsKinematic) and (mio.Enabled or q.p.Enabled) then
			h.pieza.d.p.CFrame = h.de.d.p.CFrame * h.c0 * (mio.Transform or q.p.Transform) * h.c1
		end
	end
end
-- El Animator de Roblox vuelve a poner la pose base en cada cuadro (caminar o quieto); si el personaje murió ya no lo hace.
local function poseBase(c)
	local h = c:FindFirstChildOfClass("Humanoid")
	if not h or h.d.p.Health <= 0 then return end
	local anda = h.d.p.MoveDirection.Magnitude > 0.1 and h.d.p.WalkSpeed > 0
	local f = math.sin(T * 11) * 0.75
	for _, x in c.d.rig do
		local n, d = x.junta.d.p.Name, x.junta.d
		d.p.Transform = if not anda then CFrame.identity
			elseif n == "RightHip" or n == "LeftShoulder" then CFrame.Angles(f, 0, 0)
			elseif n == "LeftHip" or n == "RightShoulder" then CFrame.Angles(-f, 0, 0)
			elseif n == "RightKnee" then CFrame.Angles(math.min(0, f) * 1.1 - 0.2, 0, 0)
			elseif n == "LeftKnee" then CFrame.Angles(math.min(0, -f) * 1.1 - 0.2, 0, 0)
			else CFrame.identity
		d.loc = nil
	end
end
M.fallosPersonaje = 0 -- cuántas veces falla crear un personaje
M.expulsados = {} -- [UserId] = mensaje que vio al salir
local function aparecer(j, r15)
	if M.fallosPersonaje > 0 then M.fallosPersonaje -= 1 error("Roblox no pudo crear el personaje (a propósito)") end
	local viejo = j.d.p.Character
	if viejo then viejo:Destroy() end
	task.wait(0.05)
	local c = crear("Model", j.d.p.Name)
	local raiz = crear("Part", "HumanoidRootPart")
	raiz.Size, raiz.Transparency, raiz.CFrame = v3(2, 2, 1), 1, CFrame.new(0, 3.5, 40)
	raiz.Parent = c
	vestir(c, j.d.p.Name)
	local h = crear("Humanoid")
	local otro = CUERPOS[M.cuerpo[j.d.p.Name]]
	h.HipHeight = if otro then otro.cadera else 2 * (M.piernas[j.d.p.Name] or 1)
	if M.r6[j.d.p.Name] and not r15 then h.RigType = Enum.HumanoidRigType.R6 end
	h.Parent = c
	crear("Animator").Parent = h
	local bolsa = j:FindFirstChildOfClass("Backpack") -- Roblox entrega una mochila nueva en cada aparición
	if bolsa then bolsa:Destroy() end
	crear("Backpack").Parent = j
	j.d.p.Character = c
	posar(c, j)
	senalDe(j.d, "CharacterAdded"):Fire(c) -- se avisa antes de meter el personaje al mundo
	c.Parent = workspace
end
M.amigos = {} -- quiénes son amigos en Roblox: M.amigos["71|72"] = true (el número menor primero)
met.Player = { IsFriendsWithAsync = function(j, id)
	task.wait(0.2)
	assert(not M.sinAmigos, "HTTP 503 (Service Unavailable)")
	local a, b = math.min(j.d.p.UserId, id), math.max(j.d.p.UserId, id)
	return M.amigos[`{a}|{b}`] == true
end, GetJoinData = function(j) return M.llegadas[j.UserId] or {} end, GetNetworkPing = function() return M.ping end, Kick = function(j, mensaje)
	M.expulsados[j.UserId] = mensaje
	task.delay(0.05, function() M.salir(j) end)
end, LoadCharacterAsync = function(j)
	aparecer(j, false)
end, LoadCharacterWithAvatarRulesAsync = function(j, reglas)
	assert(reglas.AvatarRules.AvatarBodyRules.AvatarType == Enum.GameAvatarType.R15, "sólo se imita el pedir R15")
	aparecer(j, true)
end }

-- Los ajustes de Roblox de cada quien (UserGameSettings).
local ajustes = deCadaQuien()
function M.ajustesDe(j)
	ajustes[j] = ajustes[j] or { RotationType = Enum.RotationType.MovementRelative }
	return ajustes[j]
end
local moduloDe = setmetatable({}, { __mode = "k" })
local cargados = deCadaQuien()
local function entorno(script)
	local env = {
		game = game, workspace = workspace, script = script, task = task, Enum = Enum, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Content = M.Content,
		Vector2 = { new = v2, zero = v2(0, 0) }, UDim = { new = ud }, UDim2 = UDim2, Random = { new = azarNuevo },
		Instance = { new = function(c) return crear(c) end },
		RaycastParams = { new = function() return {} end }, ColorSequenceKeypoint = datos("ColorSequenceKeypoint"),
		TweenInfo = { new = function(t, estilo, dir, _, _, espera) return { t = t or 1, estilo = estilo, dir = dir, espera = espera } end },
		Rect = { new = function(x0, y0, x1, y1) return { Min = v2(x0, y0), Max = v2(x1, y1) } end },
		Font = { new = function(familia, peso) return { Family = familia, Weight = peso } end, fromEnum = function(e) return { Family = e.Name } end },
		ColorSequence = datos("ColorSequence"), NumberSequence = datos("NumberSequence"), NumberSequenceKeypoint = datos("NumberSequenceKeypoint"), NumberRange = NumberRange,
		typeof = tipoDe, warn = function(...)
			local t = {}
			for _, x in { ... } do table.insert(t, tostring(x)) end
			local dicho = table.concat(t, " ")
			table.insert(M.avisos, dicho)
			-- lo que el juego aguantó sin detenerse sigue siendo una falla: aquí sí cuenta
			if string.sub(dicho, 1, 7) == "[Firme]" and #M.errores < 12 then table.insert(M.errores, dicho) end
		end, print = function() end,
		os = { clock = function() return T end, time = function() return math.floor(M.HORA0 + T) end, date = os.date },
		tostring = tostring, require = nil,
		UserSettings = function() return { GetService = function() return M.ajustesDe(lado) end } end,
	}
	env.require = function(m)
		local l = if deCliente() then lado else "servidor"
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
SEGUN.LocalPlayer = function(x) return x == Players, if deCliente() then lado else nil end
SEGUN.CurrentCamera = function(x) if x == workspace and deCliente() then return true, lado.d.camara end return false end
SEGUN.ViewportSize = function() return true, camara.d.p.ViewportSize end
-- Todas las piezas de un cuerpo van a la velocidad del cuerpo entero (en Roblox, la de su ensamble): preguntarle al torso es preguntarle a la raíz.
SEGUN.AssemblyLinearVelocity = function(x)
	local c = x.d.padre
	local raiz = if c and c.d.rig then hijoLlamado(c.d, "HumanoidRootPart") else nil
	if raiz and raiz ~= x then return true, raiz.AssemblyLinearVelocity end
	return false
end

local function poner(nodo, padre)
	local yaEsta = if padre == game then servicios[nodo.name] else nil
	local x = yaEsta or crear(nodo.className, nodo.name)
	if not yaEsta then x.Parent = padre end
	if nodo.fuente then moduloDe[x] = nodo.fuente end
	for k, v in nodo.props or {} do x.d.p[k] = if type(v) == "string" then Enum[k][v] else v end -- lo escrito en default.project.json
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
-- En qué idioma tiene cada quien su Roblox: M.idiomas[nombre] = "pt-br"; si no, el del dato `idioma` (`--dato idioma=en`); si no, español.
M.idiomas = {}
local DE_ALLA = { es = "es-mx", en = "en-us", pt = "pt-br" }
local function idiomaDe(nombre) return M.idiomas[nombre] or DE_ALLA[M.datos and M.datos.idioma or "es"] or M.datos.idioma end
M.fisica = {} -- funciones (dt) que mueven a los robots
function M.iniciar(fuentes)
	local ping = tonumber(M.datos and M.datos.ping) or 0
	if ping > 0 then M.red, M.ping = true, ping end
	local l = servicios.LocalizationService.d.p
	l.RobloxLocaleId, l.SystemLocaleId = idiomaDe(), idiomaDe()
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
function M.entrar(nombre, userId, sinPantalla)
	id += 1
	local j = crear("Player", nombre)
	j.d.p.UserId, j.d.p.DisplayName, j.d.p.LocaleId = userId or id, nombre, idiomaDe(nombre)
	M.clientes[j] = true
	crear("PlayerGui").Parent = j
	local ps = crear("Folder", "PlayerScripts")
	ps.Parent = j
	j.Parent = Players
	local function copiar(h, en) -- con lo que traiga adentro
		local x = crear(h.d.clase, h.d.p.Name)
		moduloDe[x] = moduloDe[h]
		x.Parent = en
		for _, hijo in h:GetChildren() do copiar(hijo, x) end
	end
	for _, h in servicios.StarterPlayer:FindFirstChild("StarterPlayerScripts"):GetChildren() do copiar(h, ps) end
	j.d.camara = crear("Camera")
	j.d.camara.d.p.CameraType = Enum.CameraType.Custom
	j.d.zoom = 13
	j.d.p.CameraMinZoomDistance, j.d.p.CameraMaxZoomDistance = servicios.StarterPlayer.CameraMinZoomDistance, servicios.StarterPlayer.CameraMaxZoomDistance
	j.d.camara.d.lado = j
	if not M.sinPortada and not sinPantalla then
		for _, x in servicios.ReplicatedFirst:GetChildren() do if x.d.clase == "LocalScript" then ejecutar(x, j) end end
	end
	lanzarEn("servidor", function() senalDe(Players.d, "PlayerAdded"):Fire(j) end)
	if not sinPantalla then -- para llenar un servidor sin que cada quien cueste lo que una pantalla entera
		for _, x in ps:GetChildren() do if x.d.clase == "LocalScript" then ejecutar(x, j) end end
	end
	M.pasarRecibos(j)
	return j
end
function M.salir(j)
	lanzarEn("servidor", function() senalDe(Players.d, "PlayerRemoving"):Fire(j) end)
	M.clientes[j] = nil
	local cuerpo = j.d.p.Character
	j.Parent = nil
	-- sus hilos y conexiones dejan de existir
	for _, q in cola do
		for i = #q, 1, -1 do if ladoDe[q[i].co] == j then table.remove(q, i) end end
	end
	for _, s in { "PreRender", "PreSimulation", "Heartbeat" } do
		local x = senalDe(servicios.RunService.d, s)
		for i = #x.c, 1, -1 do if x.c[i].lado == j then table.remove(x.c, i) end end
	end
	for i = #pasosRender, 1, -1 do if pasosRender[i].lado == j then table.remove(pasosRender, i) end end
	-- y su aparato se apaga: lo que él tenía dibujado, cambiado o escuchando no sigue en el mundo
	local function calla(s) for i = #s.c, 1, -1 do if s.c[i].lado == j then table.remove(s.c, i) end end end
	local function limpia(x)
		local d = x.d
		if d.loc then d.loc[j] = nil end
		for _, de in { d.sen, d.propSen, d.atrSen } do for _, s in de do calla(s) end end
		for i = #d.hijos, 1, -1 do
			local h = d.hijos[i]
			if h.d.lado == j then
				h.d.padre = nil
				table.remove(d.hijos, i)
			else
				limpia(h)
			end
		end
	end
	limpia(game)
	for _, s in servicios do if s.d.padre ~= game then limpia(s) end end
	if cuerpo then cuerpo:Destroy() end -- ya sin lo que su propia pantalla le había cambiado
	for _, s in oyenMarca do calla(s) end
	for i = #M.guardados, 1, -1 do if M.guardados[i].j == j then table.remove(M.guardados, i) end end
	for _, lista in { M.emisores, M.trails, letreros } do
		for i = #lista, 1, -1 do if lista[i].d.lado == j then table.remove(lista, i) end end
	end
	for _, s in cambiaron do calla(s) end
	for _, t in porJugador do t[j] = nil end
end
-- Oprime un control por su nombre (el botón de la pantalla o la tecla que tenga). false = estaba apagado.
function M.pulsar(j, nombre)
	for _, ctx in j.PlayerScripts:GetChildren() do
		if ctx.d.clase == "InputContext" then
			local a = ctx:FindFirstChild(nombre)
			if a then
				if not ctx.Enabled then return false end
				senalDe(a.d, "Pressed"):Fire()
				senalDe(a.d, "Released"):Fire()
				return true
			end
		end
	end
	error("No hay un control llamado " .. nombre)
end
-- Oprime una tecla de verdad: la reciben los controles por prioridad y uno con Sink se la queda.
-- UserInputService siempre se entera. El gatillo derecho no llega a las acciones: los controles de Roblox lo atan
-- (ContextActionService:BindActivate, para usar herramientas) y se lo tragan.
function M.tecla(j, tecla)
	local grupos, hechos = {}, {}
	local de = if string.find(tecla, "^Button") or string.find(tecla, "^DPad") then "Gamepad1" elseif string.find(tecla, "^Mouse") then "MouseButton1" else "Keyboard"
	local avisoDirecto = { KeyCode = Enum.KeyCode[tecla], UserInputType = Enum.UserInputType[de] }
	M.lanzarEn(j, function() servicios.UserInputService.InputBegan:FireAqui(avisoDirecto, false) end)
	task.delay(0.03, function() M.lanzarEn(j, function() servicios.UserInputService.InputEnded:FireAqui(avisoDirecto, false) end) end)
	if tecla == "ButtonR2" then return hechos end
	for _, ctx in j.PlayerScripts:GetChildren() do if ctx.d.clase == "InputContext" and ctx.Enabled then table.insert(grupos, ctx) end end
	table.sort(grupos, function(a, b) return a.Priority > b.Priority end)
	local tope = -math.huge
	for _, ctx in grupos do
		if ctx.Priority < tope then break end
		for _, a in ctx:GetChildren() do
			for _, b in a:GetChildren() do
				if b.d.clase == "InputBinding" and b.d.p.KeyCode and b.d.p.KeyCode.Name == tecla then
					table.insert(hechos, a.Name)
					if ctx.Sink then tope = ctx.Priority end
				end
			end
		end
	end
	for _, nombre in hechos do M.pulsar(j, nombre) end
	return hechos
end
-- Pone un dedo en la pantalla (píxeles de la ventana). Si cae sobre un botón que se ve o la barra de objetos, lo recibe ese botón y para el
-- juego cuenta como «procesado»; si no, es un toque al mundo. `mover` y `soltar` siguen al mismo dedo.
function M.dedo(j, x, y)
	local uis, boton, procesado = servicios.UserInputService, nil, false
	local d = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown, Position = v3(x, y - 58, 0) }
	M.lanzarEn(j, function()
		for _, g in j.PlayerGui:GetGuiObjectsAtPosition(x, y - 58) do
			local ve, q = g:IsA("GuiButton"), g
			while ve and q and q ~= j.PlayerGui do
				ve = not (q.d.p.Visible == false or (q.d.clase == "ScreenGui" and not q.Enabled))
				q = q.d.padre
			end
			if ve then boton = g break end
		end
	end)
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if (q.barra or q.t == SALTO) and x >= q.x and x <= q.x + q.w and y >= q.y and y <= q.y + q.h then procesado = true end
	end
	boton = boton or M.botonPegado(j, x, y)
	procesado = procesado or boton ~= nil
	M.lanzarEn(j, function()
		if boton then senalDe(boton.d, "InputBegan"):Fire(d) end
		uis.InputBegan:FireAqui(d, procesado)
	end)
	return {
		boton = boton,
		mover = function(px, py)
			d.Position, d.UserInputState = v3(px, py - 58, 0), Enum.UserInputState.Change
			M.lanzarEn(j, function() uis.InputChanged:FireAqui(d, procesado) end)
		end,
		soltar = function(sorbido) -- sorbido: la palanca de caminar se queda con el aviso si el dedo se movió
			d.UserInputState = Enum.UserInputState.End
			M.lanzarEn(j, function()
				if boton then senalDe(boton.d, "InputEnded"):Fire(d) senalDe(boton.d, "Activated"):Fire() end
				uis.InputEnded:FireAqui(d, procesado or sorbido == true)
			end)
		end,
	}
end
-- Lo que pone Roblox en celular y tablet: la palanca de caminar (el 40 % de la izquierda, en los dos tercios de abajo) y el botón de saltar.
function M.palanca(j)
	M.lanzarEn(j, function()
		local vp = camara.d.p.ViewportSize
		local g, m, b = crear("ScreenGui"), crear("Frame"), crear("Frame")
		g.Name, m.Name, b.Name = "TouchGui", "DynamicThumbstickFrame", "JumpButton"
		m.d.p.AbsolutePosition, m.d.p.AbsoluteSize = v2(0, (vp.Y - 58) / 3), v2(vp.X * 0.4, (vp.Y - 58) * 2 / 3)
		local chica = math.min(vp.X, vp.Y) <= 500
		local lado = if chica then 70 else 120
		b.d.p.AbsolutePosition, b.d.p.AbsoluteSize = v2(vp.X - M.muesca - (if chica then 95 else 170), vp.Y - 58 - (if chica then 90 else 210)), v2(lado, lado)
		m.Visible, b.Visible = false, false -- aquí no se dibujan
		m.Parent, b.Parent = g, g
		g.Parent = j.PlayerGui
	end)
end
-- ===== Letreros de «usar» (ProximityPrompt) =====
-- A cada quien le toca el más cercano de los encendidos a su alcance (uno por tecla) y se cumple al mantenerlo apretado lo que pide.
servicio("ProximityPromptService")
servicios.ProximityPromptService.d.p.Enabled = true
M.enfrente = deCadaQuien() -- jugador → el letrero que le toca
local apretado = deCadaQuien() -- jugador → { p, hasta, ya }
local DEL_SERVICIO = { Triggered = "PromptTriggered", TriggerEnded = "PromptTriggerEnded" }
local function decir(j, p, que, ...) -- lo oyen su aparato y, lo que cuenta, también el servidor
	for _, q in { { p, que }, { servicios.ProximityPromptService, DEL_SERVICIO[que] or que, p } } do
		local s = q[1].d.sen[q[2]]
		for _, con in s and table.clone(s.c) or {} do
			if con.Connected and (con.lado == j or (con.lado == "servidor" and DEL_SERVICIO[que])) then
				if q[3] then avisar(con, p, ...) else avisar(con, ...) end
			end
		end
	end
end
local function enSu(j, f)
	local antes = lado
	lado = j
	local r = f()
	lado = antes
	return r
end
local function pasoLetreros()
	for _, j in Players.d.hijos do
		local raiz = j.d.p.Character and hijoLlamado(j.d.p.Character.d, "HumanoidRootPart")
		local antes, mejor, cerca = M.enfrente[j], nil, math.huge
		enSu(j, function()
			if not raiz or not servicios.ProximityPromptService.Enabled then return end
			for _, p in letreros do
				local de = p.d.padre
				if de and de:IsA("BasePart") and p.Enabled then
					local d = (de.Position - raiz.Position).Magnitude
					if d <= p.MaxActivationDistance and d < cerca then mejor, cerca = p, d end
				end
			end
		end)
		local a = apretado[j]
		if mejor ~= antes then
			M.enfrente[j], apretado[j] = mejor, nil
			if antes then decir(j, antes, "PromptHidden") end
			if mejor then
				local con = servicios.UserInputService.d.p.PreferredInput
				decir(j, mejor, "PromptShown", if con == Enum.PreferredInput.Touch then Enum.ProximityPromptInputType.Touch elseif con == Enum.PreferredInput.Gamepad then Enum.ProximityPromptInputType.Gamepad else Enum.ProximityPromptInputType.Keyboard)
			end
		elseif a and not a.ya and T >= a.hasta then
			a.ya = true
			if a.p.HoldDuration > 0 then decir(j, a.p, "PromptButtonHoldEnded", j) end
			decir(j, a.p, "Triggered", j)
		end
	end
end
met.ProximityPrompt = {
	InputHoldBegin = function(p)
		local j = lado
		if M.enfrente[j] ~= p or apretado[j] then return end
		apretado[j] = { p = p, hasta = T + p.HoldDuration }
		if p.HoldDuration > 0 then decir(j, p, "PromptButtonHoldBegan", j) end
	end,
	InputHoldEnd = function(p)
		local j = lado
		local a = apretado[j]
		if not a or a.p ~= p then return end
		apretado[j] = nil
		if a.ya then decir(j, p, "TriggerEnded", j) elseif p.HoldDuration > 0 then decir(j, p, "PromptButtonHoldEnded", j) end
	end,
}
-- Mantiene apretada la tecla del letrero que tiene enfrente (T, o la cruceta hacia arriba). false = no tiene ninguno.
function M.usar(j, segundos)
	local p = M.enfrente[j]
	if not p then return false end
	lanzarEn(j, function() p:InputHoldBegin() end)
	M.avanzar(segundos or p.HoldDuration + 0.1)
	lanzarEn(j, function() p:InputHoldEnd() end)
	return true
end
-- Usa el letrero de tecla de una pieza, sin esperar. Devuelve false si está apagado o lejos.
function M.letrero(j, pieza)
	local c = j.d.p.Character
	local x = enSu(j, function()
		local p = pieza:FindFirstChildOfClass("ProximityPrompt")
		local si = p ~= nil and p.Enabled and servicios.ProximityPromptService.Enabled and c ~= nil and (c:GetPivot().Position - pieza.Position).Magnitude <= p.MaxActivationDistance + pieza.Size.Magnitude / 2
		return if si then p else nil
	end)
	if x then decir(j, x, "Triggered", j) end
	return x ~= nil
end
-- Toca un botón de la pantalla por su texto (sólo si se ve).
-- El botón que dice eso; si ninguno, el que lleve adentro un letrero con exactamente ese texto.
function M.tocar(j, texto)
	for vez = 1, 2 do
		for _, x in j.PlayerGui:GetDescendants() do
			local es = x.d.clase == "TextButton" and string.find(x.Text, texto, 1, true) ~= nil
			if vez == 2 and x.d.clase == "TextButton" then
				for _, h in x:GetDescendants() do es = es or (h.d.clase == "TextLabel" and h.Text == texto) end
			end
			if es then
				local ve, y = true, x
				while y and y ~= j do
					if y.d.p.Visible == false or (y.d.clase == "ScreenGui" and not y.Enabled) then ve = false end
					y = y.d.padre
				end
				if ve then
					for _, con in table.clone(senalDe(x.d, "Activated").c) do avisar(con) end
					return x
				end
			end
		end
	end
	return nil
end
-- Toca un botón por su nombre (los que sólo llevan un dibujo). `dentro`: buscarlo sólo ahí.
function M.tocarNombre(j, nombre, dentro)
	for _, x in (dentro or j.PlayerGui):GetDescendants() do
		if x.Name == nombre and x:IsA("GuiButton") then
			local ve, y = true, x
			while y and y ~= j do
				if y.d.p.Visible == false or (y.d.clase == "ScreenGui" and not y.Enabled) then ve = false end
				y = y.d.padre
			end
			if ve then
				for _, con in table.clone(senalDe(x.d, "Activated").c) do avisar(con) end
				return x
			end
		end
	end
	return nil
end
-- La barra de objetos de Roblox: tocar una casilla saca o guarda esa herramienta.
function M.barra(j)
	local lista = {}
	for _, x in { j.Character, j:FindFirstChildOfClass("Backpack") } do
		for _, t in x and x:GetChildren() or {} do if t.d.clase == "Tool" then table.insert(lista, t) end end
	end
	return lista
end
-- Las casillas como las reparte Roblox: una herramienta nueva toma la primera vacía y la conserva hasta que deja de existir.
function M.casillas(j)
	local c, hay, nuevas = j.d.casillas or {}, {}, {}
	j.d.casillas = c
	for _, t in M.barra(j) do hay[t] = true end
	for n, t in c do if hay[t] then hay[t] = nil else c[n] = nil end end
	for t in hay do table.insert(nuevas, t) end
	table.sort(nuevas, function(a, b) return a.d.casilla < b.d.casilla end)
	for _, t in nuevas do
		local n = 1
		while c[n] do n += 1 end
		c[n] = t
	end
	return c
end
-- `cual`: parte del nombre de la herramienta, o el número de la casilla que toca.
function M.tocarBarra(j, cual) -- por su lugar, por el nombre de su reliquia («Jungla») o por el que se lee en la barra («Selva»)
	local t = if type(cual) == "number" then M.casillas(j)[cual] else nil
	for _, x in if type(cual) == "string" then M.barra(j) else {} do t = t or if x:GetAttribute("Id") == cual or string.find(x.Name, cual, 1, true) then x else nil end
	if t then
		local h = j.Character:FindFirstChildOfClass("Humanoid")
		lanzarEn("servidor", function() if t.Parent == j.Character then h:UnequipTools() else h:EquipTool(t) end end)
	end
	return t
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
function M.jugadores() return servicios.Players.d.hijos end
M.camaraDe = deCadaQuien() -- [jugador] = función(raíz) → CFrame, para poner su cámara donde haga falta
-- Zoom de cada quien en j.d.zoom (13 = normal, 0.5 = primera persona, donde Roblox no le dibuja su propio cuerpo).
local function escondido(j, c, si)
	if j.d.escondido == (if si then c else nil) then return end
	j.d.escondido = if si then c else nil
	lanzarEn(j, function() for _, x in c:GetDescendants() do if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = if si then 1 else 0 end end end)
end
-- Como la de Roblox: si algo sólido y opaco queda entre la cabeza y la cámara, se acerca hasta librarlo (lo invisible no la detiene, y
-- cuenta lo que cada aparato le haya cambiado al mapa).
local function visto(j, d, k)
	local suyo = d.loc and d.loc[j]
	if suyo and suyo[k] ~= nil then return suyo[k] end
	return d.p[k]
end
local function librar(j, cabeza, pos)
	local mapa = hijoLlamado(workspace.d, "Mapa")
	if not mapa then return pos end
	local va, desde, habia = (pos - cabeza).Unit, cabeza, M.rayosLanzados
	for _ = 1, 24 do
		local h = met.Workspace.Raycast(nil, desde, pos - desde, { FilterDescendantsInstances = { mapa } })
		M.rayosLanzados = habia
		if not h then return pos end
		local x = h.Instance.d
		if 1 - (1 - visto(j, x, "Transparency")) * (1 - (visto(j, x, "LocalTransparencyModifier") or 0)) < 0.25 and visto(j, x, "CanCollide") then return h.Position - va * 0.5 end
		desde = h.Position + va * 0.05
	end
	return pos
end
local function camaras()
	for _, j in Players.d.hijos do
		local cam = j.d.camara
		local c = j.d.p.Character
		local raiz = c and hijoLlamado(c.d, "HumanoidRootPart")
		if not (cam and raiz) then continue end
		local suyo = j.d.loc and j.d.loc[j] or {} -- los límites que puso su propio aparato
		j.d.zoom = math.clamp(j.d.zoom, suyo.CameraMinZoomDistance or j.d.p.CameraMinZoomDistance, suyo.CameraMaxZoomDistance or j.d.p.CameraMaxZoomDistance)
		local sujeto = cam.d.p.CameraSubject
		local persona = sujeto == nil or sujeto.d.clase == "Humanoid"
		if not persona then escondido(j, c, false) end
		if cam.d.p.CameraType ~= Enum.CameraType.Scriptable then -- la cámara normal sigue al personaje
			local f = M.camaraDe[j]
			local r = raiz.d.p.CFrame
			local mira = r.Position + v3(0, 2, 0)
			if j.d.zoom < 1 then
				cam.d.p.CFrame, cam.d.p.Focus = CFrame.lookAt(mira, mira + r.LookVector), CFrame.new(mira + r.LookVector * 0.5)
			else
				cam.d.p.CFrame, cam.d.p.Focus = CFrame.lookAt(librar(j, mira, r.Position - r.LookVector * j.d.zoom + v3(0, 6, 0)), mira), CFrame.new(mira)
			end
			if f then cam.d.p.CFrame = f(r) end
			if persona then escondido(j, c, j.d.zoom < 1) end
		end
	end
end
M.rastros = {} -- por dónde pasó cada estela (Trail), sólo al grabar
M.nacidas = {} -- las partículas vivas de cada emisor
M.peorPaso = 0
function M.anotarRastros()
	local estan = {}
	local function anota(p, de)
		local r = rastros[p.d] or { de = de, lista = {} }
		table.insert(r.lista, { T, p.d.p.CFrame })
		while r.lista[2] and T - r.lista[2][1] > 0.6 do table.remove(r.lista, 1) end
		estan[p.d] = r
	end
	for _, j in Players.d.hijos do
		local p = j.d.p.Character and j.d.p.Character:FindFirstChild("HumanoidRootPart")
		if p then anota(p, j) end
	end
	local enemigos = workspace:FindFirstChild("Enemigos")
	for _, p in if enemigos then enemigos.d.hijos else {} do if p.d.p.CFrame then anota(p, "servidor") end end
	rastros = estan
end
function M.avanzar(segundos, hasta)
	local fin = T + segundos
	while T < fin do
		local real, habia = relojReal(), M.instancias
		pasoN += 1
		T = pasoN * PASO
		local listos = cola[pasoN] or {}
		cola[pasoN] = nil
		table.sort(listos, function(a, b) return if a.cuando == b.cuando then a.orden < b.orden else a.cuando < b.cuando end)
		for _, x in listos do if coroutine.status(x.co) == "suspended" then correr(x.co, table.unpack(x.args, 1, x.args.n)) end end
		vaciarDiferidos()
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
		for _, j in Players.d.hijos do
			M.casillas(j)
			if j.d.p.Character then poseBase(j.d.p.Character) end
		end
		local rs = servicios.RunService.d
		senalDe(rs, "PreSimulation"):Fire(PASO)
		vaciarDiferidos()
		for _, f in table.clone(M.fisica) do f(PASO) end
		if M.red then M.anotarRastros() end
		for _, j in Players.d.hijos do if j.d.p.Character then posar(j.d.p.Character, M.vista or j) end end
		senalDe(rs, "Heartbeat"):Fire(PASO)
		vaciarDiferidos()
		-- cada quien en su turno, como en Roblox: lo que pidió ir antes de la cámara, la cámara, y lo demás
		local suTurno, ya = Enum.RenderPriority.Camera.Value, false
		for _, x in table.clone(pasosRender) do
			if not ya and x.prioridad > suTurno then
				ya = true
				camaras()
			end
			lanzarEn(x.lado, x.f, PASO)
		end
		if not ya then camaras() end
		senalDe(rs, "PreRender"):Fire(PASO)
		vaciarDiferidos()
		pasoLetreros()
		if M.grabando then
			M.seguirEstelas()
			M.seguirParticulas(PASO)
		end
		local tardo = relojReal() - real
		if tardo > M.peorPaso then M.peorPaso, M.peorDonde = tardo, `a los {math.floor(T)} s, {M.instancias - habia} piezas nuevas, efectos: {table.concat(M.mandados, " ")}` end
		table.clear(M.mandados)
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
M.v3, M.v2, M.Vector3, M.CFrame, M.Color3, M.Enum, M.servicios, M.crear, M.pantallaDe = v3, v2, Vector3, CFrame, Color3, Enum, servicios, crear, nil

-- ===== Exportar lo que se vería (para vista.mjs) =====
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
local function rgba(c, a) return { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255), a } end
-- Dónde queda un objeto de pantalla dentro del rectángulo de su padre: x, y, ancho, alto y escala de lo que lleva dentro.
local function caja(g, px, py, pw, ph, esc)
	local propia = g:FindFirstChildOfClass("UIScale")
	local k = if propia then propia.Scale else 1
	local tam, pos, ap = g.Size, g.Position, g.AnchorPoint
	local ref = g.d.p.SizeConstraint
	local rw, rh = if ref == Enum.SizeConstraint.RelativeYY then ph else pw, if ref == Enum.SizeConstraint.RelativeXX then pw else ph
	local w, h = (tam.X.Scale * rw + tam.X.Offset * esc) * k, (tam.Y.Scale * rh + tam.Y.Offset * esc) * k
	local x, y = px + pos.X.Scale * pw + pos.X.Offset * esc - ap.X * w, py + pos.Y.Scale * ph + pos.Y.Offset * esc - ap.Y * h
	local d = g.d.padre
	local fila = d and d:FindFirstChildOfClass("UIListLayout")
	if fila then -- uno tras otro por LayoutOrder; los escondidos no ocupan lugar
		local acostada, todos, total, antes, n = fila.FillDirection == Enum.FillDirection.Horizontal, 0, 0, 0, 0
		for i, h2 in d:GetChildren() do
			if h2:IsA("GuiObject") and h2.Visible then
				local s = h2.Size
				local mide = if acostada then s.X.Scale * pw + s.X.Offset * esc else s.Y.Scale * ph + s.Y.Offset * esc
				total, todos = total + mide, todos + 1
				if h2 ~= g and (h2.LayoutOrder < g.LayoutOrder or (h2.LayoutOrder == g.LayoutOrder and i < table.find(d:GetChildren(), g))) then antes, n = antes + mide, n + 1 end
			end
		end
		local hueco = fila.Padding.Offset * esc
		local lado = fila.HorizontalAlignment.Name
		local ocupa = if acostada then total + (todos - 1) * hueco else w
		local x0 = if lado == "Right" then px + pw - ocupa elseif lado == "Center" then px + (pw - ocupa) / 2 else px
		x, y = x0 + (if acostada then antes + n * hueco else 0), py + (if acostada then 0 else antes + n * hueco)
	end
	return x, y, w, h, esc * k
end
-- Como en Roblox: devuelve también lo que está escondido o en una pantalla apagada.
met.PlayerGui = { GetGuiObjectsAtPosition = function(pg, mx, my)
	local r, vp = {}, camara.d.p.ViewportSize
	local function baja(g, px, py, pw, ph, esc)
		if g:IsA("GuiObject") then
			px, py, pw, ph, esc = caja(g, px, py, pw, ph, esc)
			if mx >= px and mx <= px + pw and my >= py and my <= py + ph then table.insert(r, 1, g) end
			if g.d.clase == "ScrollingFrame" then px, py = px - g.CanvasPosition.X, py - g.CanvasPosition.Y end
		end
		for _, h in g:GetChildren() do if h:IsA("GuiObject") then baja(h, px, py, pw, ph, esc) end end
	end
	for _, s in pg:GetChildren() do
		if s.d.clase == "ScreenGui" then
			local e = s:FindFirstChildOfClass("UIScale")
			local x, y, ancho, alto = M.orillas(s, vp)
			baja(s, x, y, ancho, alto, if e then e.Scale else 1)
		end
	end
	return r
end }
-- Convierte un objeto de pantalla (y lo que tiene dentro) en rectángulos con texto.
local function degradado(gr) -- { giro, { lugar, opacidad }, … }
	local q, r = gr.Transparency, { gr.Rotation }
	if type(q[1]) == "table" and getmetatable(q[1]) == nil then
		for _, k in q[1] do table.insert(r, { k[1], 1 - k[2] }) end
	else
		table.insert(r, { 0, 1 - enSecuencia(q, 0) })
		table.insert(r, { 1, 1 - enSecuencia(q, 1) })
	end
	return r
end
local function tenidas(gr) -- los colores de un UIGradient, para las letras: { giro, { lugar, r, g, b }, … }
	local r = { gr.Rotation }
	for i = 0, 6 do
		local c = enSecuencia(gr.Color, i / 6)
		table.insert(r, { i / 6, math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) })
	end
	return r
end
local function medir(g, px, py, pw, ph, esc, lista, clip)
	if g:IsA("GuiObject") then
		if g.Visible == false then return end
		local x, y, w, h
		x, y, w, h, esc = caja(g, px, py, pw, ph, esc)
		local borde = nil
		local cr, st = g:FindFirstChildOfClass("UICorner"), g:FindFirstChildOfClass("UIStroke")
		local trazo = false -- en un texto, UIStroke va alrededor de la letra
		if st and st.Transparency < 1 then
			if g.d.clase == "TextLabel" and st.ApplyStrokeMode ~= Enum.ApplyStrokeMode.Border then trazo = { rgba(st.Color, 1 - st.Transparency), st.Thickness } else borde = rgba(st.Color, st.Thickness * esc) end
		end
		local pad, tz, gr = g:FindFirstChildOfClass("UIPadding"), g:FindFirstChildOfClass("UITextSizeConstraint"), g:FindFirstChildOfClass("UIGradient")
		local fuera = clip and (x > clip[1] + clip[3] or x + w < clip[1] or y > clip[2] + clip[4] or y + h < clip[2])
		if not fuera and w > 0.4 and h > 0.4 then
			local fija = (g.d.clase == "TextLabel" or g.d.clase == "TextButton") and g.TextScaled == false
			local van = g.d.p.MaxVisibleGraphemes or -1 -- lo que lleva escrito
			local letra = g.d.p.FontFace and g.d.p.FontFace.Family or (g.d.p.Font and g.d.p.Font.Name) or ""
			table.insert(lista, { fija = fija, max = if fija then M.tamano(g) * esc elseif tz then tz.MaxTextSize * esc else 999, x = x, y = y, w = w, h = h, clase = g.d.clase, t = g.Text,
				letra = if string.find(letra, "Arcade") or string.find(letra, "PressStart") then "arcade" elseif string.find(letra, "Oswald") then "oswald" else false, envuelve = g.TextWrapped,
				der = g.d.p.TextXAlignment == Enum.TextXAlignment.Right, abajo = g.d.p.TextYAlignment == Enum.TextYAlignment.Bottom,
				bg = if g.BackgroundTransparency < 0.995 then rgba(g.BackgroundColor3, 1 - g.BackgroundTransparency) else false,
				tc = if g.Text ~= "" and van ~= 0 and g.TextTransparency < 0.995 then rgba(g.TextColor3, 1 - g.TextTransparency) else false,
				r = if cr then cr.CornerRadius.Offset * esc + cr.CornerRadius.Scale * math.min(w, h) else 0, b = borde or false, izq = g.d.p.TextXAlignment == Enum.TextXAlignment.Left, arriba = g.d.p.TextYAlignment == Enum.TextYAlignment.Top,
				p = if pad then pad.PaddingTop.Scale else 0, pl = if pad then pad.PaddingLeft.Scale else 0, nombre = g.Name, z = g.ZIndex, giro = g.Rotation, sombra = if g.TextStrokeTransparency < 0.98 then rgba(g.TextStrokeColor3, 1 - g.TextStrokeTransparency) else false, trazo = trazo,
				grad = if gr then degradado(gr) else false, tinta = if gr and g.d.clase == "TextLabel" then tenidas(gr) else false, clip = clip or false })
		end
		local lamina = g.d.clase == "ImageLabel" and M.imagenes[g.Image]
		if lamina then -- una casilla de una lámina propia
			if not fuera and not M.falta(g.Image) then
				local de, mide = g.ImageRectOffset, g.ImageRectSize
				local tinte, modo, sc = g.ImageColor3, g.ScaleType.Name, g.SliceCenter
				table.insert(lista, { x = x, y = y, w = w, h = h, clase = "ImageLabel", lamina = lamina, casilla = { de.X, de.Y, mide.X, mide.Y }, suave = g.ResampleMode ~= Enum.ResamplerMode.Pixelated,
					opaco = 1 - g.ImageTransparency, negro = g.ImageColor3.R < 0.1, luz = g.ImageColor3.R, nombre = g.Name, z = g.ZIndex, clip = clip or false,
					-- 9 partes: el corte va medido dentro de la casilla; mosaico: cuánto mide cada baldosa en la pantalla
					corte = if modo == "Slice" then { sc.Min.X, sc.Min.Y, sc.Max.X, sc.Max.Y, g.SliceScale * esc } else false,
					mosaico = if modo == "Tile" then { g.TileSize.X.Scale * w + g.TileSize.X.Offset * esc, g.TileSize.Y.Scale * h + g.TileSize.Y.Offset * esc } else false,
					tinte = if tinte.R < 0.995 or tinte.G < 0.995 or tinte.B < 0.995 then { math.floor(tinte.R * 255), math.floor(tinte.G * 255), math.floor(tinte.B * 255) } else false,
					estira = modo == "Stretch", llena = modo == "Crop", giro = g.Rotation, grad = if gr then degradado(gr) else false })
			end
		elseif not fuera and g.d.clase == "ImageLabel" and g.Image ~= "" then -- el dibujo de un botón del mando
			table.insert(lista, { x = x, y = y, w = w, h = h, clase = "ImageLabel", t = string.match(g.Image, "xbox(%w+)") or "?", max = h * 0.5, bg = { 245, 245, 245, 1 }, tc = { 20, 20, 20, 1 }, r = w / 2, b = false, izq = false, p = 0.1, nombre = g.Name, z = g.ZIndex })
		end
		if g.d.clase == "ViewportFrame" then -- una vista 3D: sus piezas, su cámara y su luz; lo demás que lleve dentro no es de pantalla
			local cam, piezas = g.d.p.CurrentCamera, {}
			if cam and not fuera then
				local todas = g:GetDescendants()
				for _, s in todas do
					if s.d.clase == "Weld" and s.d.p.Part0 and s.d.p.Part1 and s.Enabled then s.d.p.Part1.d.p.CFrame = s.Part0.CFrame * s.C0 * s.C1:Inverse() end
				end
				for _, s in todas do
					if s:IsA("BasePart") and s.Transparency < 0.99 then
						local molde = s:FindFirstChildOfClass("SpecialMesh")
						if not (molde and molde.Scale.Magnitude == 0) then
							local color, lisa = M.aspecto(s)
							local forma = if s.d.clase ~= "MeshPart" then s.Shape.Name elseif string.sub(s.d.p.MeshId or "", 1, 6) == "malla:" then s.d.p.MeshId else "Block"
							local cara = s:FindFirstChildOfClass("Decal")
							if color then table.insert(piezas, pieza(s.CFrame, s.Size, color, s.Material.Name, s.Transparency, forma, if lisa then "lisa" elseif cara and cara.Transparency < 0.5 then "cara" else "")) end
						end
					end
				end
				local c = cam.CFrame
				local mira, arr = c.Position + c.LookVector * 10, c.UpVector
				table.insert(lista, { x = x, y = y, w = w, h = h, clase = "ViewportFrame", visor = true, t = "", piezas = piezas, nombre = g.Name, z = g.ZIndex, clip = clip or false, opaco = 1 - g.ImageTransparency,
					cam = { c.Position.X, c.Position.Y, c.Position.Z, mira.X, mira.Y, mira.Z, arr.X, arr.Y, arr.Z, cam.FieldOfView },
					luz = { g.Ambient.R, g.Ambient.G, g.Ambient.B, g.LightColor.R, g.LightColor.G, g.LightColor.B, g.LightDirection.X, g.LightDirection.Y, g.LightDirection.Z } })
			end
			return
		end
		if g.d.clase == "ScrollingFrame" or g.d.p.ClipsDescendants then
			if clip then -- un recorte dentro de otro: lo que dejan ver los dos
				local x0, y0 = math.max(x, clip[1]), math.max(y, clip[2])
				local x1, y1 = math.min(x + w, clip[1] + clip[3]), math.min(y + h, clip[2] + clip[4])
				clip = { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
			else
				clip = { x, y, w, h }
			end
			if g.d.clase == "ScrollingFrame" then x, y = x - g.CanvasPosition.X, y - g.CanvasPosition.Y end
		end
		px, py, pw, ph = x, y, w, h
	end
	local hijos = {}
	for i, h in g:GetChildren() do
		if h:IsA("GuiObject") then table.insert(hijos, { h = h, z = h.ZIndex, i = i }) end
	end
	table.sort(hijos, function(a, b) return if a.z == b.z then a.i < b.i else a.z < b.z end)
	for _, h in hijos do medir(h.h, px, py, pw, ph, esc, lista, clip) end
end
-- Los carteles que van en PlayerGui pegados a algo del mundo (los letreros de «usar»): dónde caen en la ventana, con la cámara de ese jugador
-- o con otra. Se dibujan encima del mundo y debajo de las pantallas.
local function pegados(j, vista, campo)
	local r, vp, cam = {}, camara.d.p.ViewportSize, j.d.camara
	vista, campo = vista or cam.d.p.CFrame, campo or cam.d.p.FieldOfView
	for _, x in j.PlayerGui:GetDescendants() do
		local de = x.d.clase == "BillboardGui" and x.Enabled and x.d.p.Adornee
		if de then
			local l = vista:PointToObjectSpace(de.Position + (x.d.p.StudsOffsetWorldSpace or v3())) + x.StudsOffset
			if l.Z < -0.5 and -l.Z < (x.d.p.MaxDistance or 1e9) then
				local k = vp.Y / 2 / math.tan(math.rad(campo) / 2) / -l.Z
				local w, h = x.Size.X.Offset + x.Size.X.Scale * k, x.Size.Y.Offset + x.Size.Y.Scale * k
				table.insert(r, { g = x, x = vp.X / 2 + l.X * k + (x.SizeOffset.X - 0.5) * w, y = vp.Y / 2 - l.Y * k - (x.SizeOffset.Y + 0.5) * h, w = w, h = h })
			end
		end
	end
	return r
end
local function pantallaDe(j, vista, campo)
	local lista, vp = {}, camara.d.p.ViewportSize
	local vez = 0
	for _, q in pegados(j, vista, campo) do medir(q.g, q.x, q.y, q.w, q.h, 1, lista) end
	for _, q in lista do q.pegado = true end
	if servicios.UserInputService.d.p.PreferredInput == Enum.PreferredInput.Touch and servicios.GuiService.TouchControlsEnabled then
		local s = math.min(vp.X, vp.Y) <= 500
		local m = if s then 70 else 120
		table.insert(lista, { x = vp.X - M.muesca - (if s then 95 else 170), y = vp.Y - (if s then 90 else 210), w = m, h = m, t = SALTO, bg = { 230, 230, 230, 0.5 }, tc = { 0, 0, 0, 1 }, r = m / 2, b = false, izq = false, p = 0.15 })
	end
	local guis = {}
	for i, g in j.PlayerGui:GetChildren() do
		if g.d.clase == "ScreenGui" and g.Enabled then table.insert(guis, { g = g, o = g.DisplayOrder, i = i }) end
	end
	table.sort(guis, function(a, b) return if a.o == b.o then a.i < b.i else a.o < b.o end)
	for _, x in guis do
		local esc = x.g:FindFirstChildOfClass("UIScale")
		local suyos = {}
		local x0, y0, ancho, alto = M.orillas(x.g, vp)
		medir(x.g, x0, y0 + 58, ancho, alto, if esc then esc.Scale else 1, suyos)
		if x.g.ZIndexBehavior == Enum.ZIndexBehavior.Global then -- aquí un panel con ZIndex alto tapa a sus propios hijos
			for _, q in suyos do vez += 1 q.vez = vez end
			table.sort(suyos, function(a, b) return if a.z == b.z then a.vez < b.vez else a.z < b.z end)
		end
		table.move(suyos, 1, #suyos, #lista + 1, lista)
	end
	-- Lo de Roblox va siempre encima de lo nuestro. El chat y la lista miden más o menos esto (en celular empiezan cerrados).
	local ve = M.coreGui[j] or {}
	local function deRoblox(t, x, y, w, h)
		table.insert(lista, { x = x, y = y, w = w, h = h, t = t, max = 14, bg = { 25, 27, 29, 0.45 }, tc = { 255, 255, 255, 0.7 }, r = 8, b = false, izq = false, p = 0.4, roblox = true })
	end
	local celular = servicios.UserInputService.d.p.PreferredInput == Enum.PreferredInput.Touch and math.min(vp.X, vp.Y) <= 500
	local chat, caja = servicios.TextChatService:FindFirstChildOfClass("ChatWindowConfiguration"), servicios.TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	local viejo = servicios.TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService -- el chat viejo no hace caso de los ajustes
	if ve.Chat ~= false and not celular and (viejo or chat.Enabled or caja.Enabled) then
		local w, h = 475 * (if viejo then 1 else chat.WidthScale), 275 * (if viejo then 1 else chat.HeightScale) + 44
		local lugar = if viejo then "Top" else chat.VerticalAlignment.Name
		deRoblox("Chat de Roblox", 8, if lugar == "Bottom" then vp.Y - h - 8 elseif lugar == "Center" then vp.Y / 2 - h / 2 else 66, w, h)
	end
	if ve.PlayerList ~= false and not celular and j:FindFirstChild("leaderstats") then deRoblox("Lista de jugadores", vp.X - 324, 62, 320, 32 * 7) end
	if M.muesca > 0 then -- los botones de arriba de Roblox, medidos en la captura de un celular de verdad
		for _, q in { { 16, 44 }, { 68, 184 } } do
			table.insert(lista, { x = M.muesca + q[1], y = 12, w = q[2], h = 44, t = "", max = 14, bg = { 246, 246, 248, 1 }, tc = { 20, 20, 20, 1 }, r = 22, b = false, izq = false, p = 0.2, roblox = true })
		end
	end
	local todas, casillas = {}, if ve.Backpack == false then {} else M.casillas(j)
	for n = 1, if vp.X >= 1024 or not servicios.UserInputService.TouchEnabled then 10 else 3 do table.insert(todas, casillas[n]) end -- así de pocas enseña Roblox en una pantalla táctil angosta
	local n = #todas
	for i = 1, n do
		local t = todas[i]
		local mano, dibujo = t.Parent == j.Character, M.imagenes[t.TextureId]
		table.insert(lista, { x = vp.X / 2 - n * 65 / 2 + (i - 1) * 65, y = vp.Y - 65, w = 60, h = 60, t = if dibujo then "" else t.Name, max = 14, bg = { 31, 31, 31, 0.75 }, tc = { 255, 255, 255, 1 }, r = 6, b = if mano then { 255, 255, 255, 2 } else false, izq = false, p = 0.08, barra = true })
		if dibujo then
			table.insert(lista, { x = vp.X / 2 - n * 65 / 2 + (i - 1) * 65 + 6, y = vp.Y - 59, w = 48, h = 48, clase = "ImageLabel", lamina = dibujo, casilla = { 0, 0, 256, 256 }, suave = true, opaco = 1, negro = false, luz = 1, z = 1, clip = false })
		end
	end
	return lista
end
-- El botón de un letrero que queda en ese punto de la ventana (nil si ahí no hay).
function M.botonPegado(j, x, y)
	return enSu(j, function()
		local hay = nil
		local function baja(g, px, py, pw, ph, esc)
			if g:IsA("GuiObject") then
				if not g.Visible then return end
				px, py, pw, ph, esc = caja(g, px, py, pw, ph, esc)
				if g:IsA("GuiButton") and g.Active and x >= px and x <= px + pw and y >= py and y <= py + ph then hay = g end
			end
			for _, h in g:GetChildren() do if h:IsA("GuiObject") then baja(h, px, py, pw, ph, esc) end end
		end
		for _, q in pegados(j) do if q.g.Active then baja(q.g, q.x, q.y, q.w, q.h, 1) end end
		return hay
	end)
end
local function mundoDe(a) -- dónde está un ancla en el mundo
	local de = a.d.padre
	return if de and de.d.clase ~= "Terrain" and de:IsA("BasePart") then de.CFrame * a.d.p.CFrame else a.d.p.CFrame
end
function M.seguirEstelas()
	for i = #M.trails, 1, -1 do
		local x = M.trails[i]
		local q = x.d.p
		if x.d.muerto or not q.Attachment0 or q.Attachment0.d.muerto then
			table.remove(M.trails, i)
			M.rastros[x] = nil
		else
			local antes = lado
			lado = x.d.lado or "prueba"
			local r = M.rastros[x] or {}
			M.rastros[x] = r
			if q.Enabled == false then -- apagada no deja más rastro; al prenderla empieza uno nuevo
				r.corte = true
			else
				if r.corte then table.clear(r) end
				table.insert(r, { t = T, a = mundoDe(q.Attachment0).Position, b = mundoDe(q.Attachment1).Position })
			end
			while #r > 0 and T - r[1].t > q.Lifetime do table.remove(r, 1) end
			lado = antes
		end
	end
end
-- ===== Partículas: nacen, vuelan y envejecen como dice la documentación de Roblox (sólo al grabar o al tomar una foto) =====
local azP = azarNuevo(4321)
local CARA = { Top = v3(0, 1, 0), Bottom = v3(0, -1, 0), Front = v3(0, 0, -1), Back = v3(0, 0, 1), Right = v3(1, 0, 0), Left = v3(-1, 0, 0) }
local function entre(q) -- un número al azar de un NumberRange
	local a, b = q[1], q[2]
	return if b == nil or a == b then a else azP:NextNumber(math.min(a, b), math.max(a, b))
end
local function girarEje(v, eje, ang)
	local c, s = math.cos(ang), math.sin(ang)
	return v * c + eje:Cross(v) * s + eje * (eje:Dot(v) * (1 - c))
end
local function alAzar() -- hacia cualquier lado
	local u, w = azP:NextNumber(-1, 1), azP:NextNumber(0, 2 * math.pi)
	local r = math.sqrt(1 - u * u)
	return v3(r * math.cos(w), u, r * math.sin(w))
end
local function emiteDesde(e) -- marco y tamaño de lo que emite
	local de = e.d.padre
	if not de then return nil end
	if de.d.clase == "Attachment" then return mundoDe(de), v3() end
	return if de:IsA("BasePart") then de.d.p.CFrame else nil, if de:IsA("BasePart") then de.d.p.Size else nil
end
local HASTA = 700 -- partículas vivas por emisor, para no ahogar la computadora
function M.nacer(e, n, cuando, antes)
	local q = e.d.p
	local marco, tam = emiteDesde(e)
	if not marco then return end
	local vivas = M.nacidas[e] or {}
	M.nacidas[e] = vivas
	local cara = CARA[q.EmissionDirection.Name]
	local u = if math.abs(cara.X) > 0.5 then v3(0, 1, 0) else v3(1, 0, 0)
	local w = cara:Cross(u)
	local forma, orilla, parte = q.Shape.Name, q.ShapeStyle.Name == "Surface", q.ShapePartial
	for i = 1, math.min(n, HASTA - #vivas) do
		local p, dir = v3(), cara
		if tam.X > 0 then
			local az, ju, jw = azP:NextNumber(-0.5, 0.5), azP:NextNumber(-0.5, 0.5), azP:NextNumber(-0.5, 0.5)
			local alto = tam:Dot(cara) * az
			if forma == "Box" then
				if orilla then alto = math.abs(tam:Dot(cara)) / 2 end
				p = cara * alto + u * (tam:Dot(u) * ju) + w * (tam:Dot(w) * jw)
			elseif forma == "Sphere" then
				local d = alAzar()
				if parte < 1 then
					local a, g = azP:NextNumber(0, math.pi * math.max(parte, 0.001)), azP:NextNumber(0, 2 * math.pi)
					d = cara * math.cos(a) + (u * math.cos(g) + w * math.sin(g)) * math.sin(a)
				end
				local r = if orilla then 0.5 else 0.5 * azP:NextNumber(0, 1) ^ (1 / 3)
				p, dir = v3(d.X * tam.X, d.Y * tam.Y, d.Z * tam.Z) * r, d
			else
				local g = azP:NextNumber(0, 2 * math.pi)
				local d = u * math.cos(g) + w * math.sin(g)
				local r = 0.5 * math.sqrt(azP:NextNumber(if forma == "Disc" then parte * parte else 0, 1))
				if forma == "Cylinder" then
					if orilla then r = 0.5 * (1 + (parte - 1) * (az + 0.5)) end
					p, dir = cara * alto, if orilla then d else cara
				elseif orilla then
					r = 0.5
				end
				p += v3(d.X * tam.X, d.Y * tam.Y, d.Z * tam.Z) * r
			end
			if q.ShapeInOut.Name == "Inward" or (q.ShapeInOut.Name == "InAndOut" and azP:NextNumber(0, 1) < 0.5) then dir = -dir end
		end
		local s = q.SpreadAngle
		if s.X ~= 0 then dir = girarEje(dir, u, math.rad(azP:NextNumber(-s.X, s.X))) end
		if s.Y ~= 0 then dir = girarEje(dir, w, math.rad(azP:NextNumber(-s.Y, s.Y))) end
		local v = dir * entre(q.Speed)
		local f = if antes then azP:NextNumber(0, 1) else 1
		local desde = if antes then antes:Lerp(marco, f) else marco
		if not q.LockedToPart then p, v = desde * p, desde:VectorToWorldSpace(v) end
		table.insert(vivas, { t = cuando or T, vida = entre(q.Lifetime), p = p, v = v, r = entre(q.Rotation), rs = entre(q.RotSpeed), e = azP:NextNumber(-1, 1), c = azP:NextNumber(0, 1), fps = entre(q.FlipbookFramerate), pegada = q.LockedToPart })
	end
end
function M.seguirParticulas(dt)
	for i = #M.emisores, 1, -1 do
		local e = M.emisores[i]
		local q, vivas = e.d.p, M.nacidas[e]
		if e.d.muerto then
			table.remove(M.emisores, i)
			M.nacidas[e] = nil
			continue
		end
		if vivas then
			for k = #vivas, 1, -1 do
				if (T - vivas[k].t) * q.TimeScale >= vivas[k].vida then table.remove(vivas, k) end
			end
		end
		if q.Enabled and q.Rate > 0 and e.d.padre then
			local marco = emiteDesde(e)
			e.d.debe = (e.d.debe or 0) + q.Rate * q.TimeScale * dt
			local n = math.floor(e.d.debe)
			if n > 0 then
				e.d.debe -= n
				M.nacer(e, n, T, e.d.marco)
			end
			e.d.marco = marco
		else
			e.d.marco = nil
		end
	end
end
local function conSobre(q, f, az) -- valor de una secuencia con su «envelope»
	local v = enSecuencia(q, f)
	local a = q[1]
	if type(a) == "table" and getmetatable(a) == nil then
		for i = 2, #a do
			if f <= a[i][1] then
				local k = (f - a[i - 1][1]) / math.max(1e-6, a[i][1] - a[i - 1][1])
				local x, y = a[i - 1][3] or 0, a[i][3] or 0
				return v + (x + (y - x) * k) * az
			end
		end
	end
	return v
end
local REJILLA = { Grid2x2 = 2, Grid4x4 = 4, Grid8x8 = 8 }
-- Cómo se ven ahora las partículas de un emisor.
local function particulasDe(e, ojo, alcance)
	local q, velo = e.d.p, e.Transparency -- (qué tan transparente, en la pantalla de quien mira)
	local marco = emiteDesde(e)
	if not marco or (marco.Position - ojo).Magnitude > alcance then return nil end
	local vivas = M.nacidas[e]
	local suelto = q.Enabled and q.Rate > 0 and (not M.grabando or not vivas or (T - (e.d.vistoDesde or T)) < 0)
	if q.Enabled and q.Rate > 0 and not e.d.lleno then -- ya llevaba rato encendido antes de empezar a grabar: se llena de golpe
		e.d.lleno = M.grabando
		local vida, lleva = q.Lifetime[2] or q.Lifetime[1], T - (e.d.nacio or 0)
		if suelto or lleva > 0.2 then
			M.nacidas[e] = {}
			azP.s = (e.d.casilla or 1) * 7919 % 2147483000 + 1
			local rato = math.min(vida, lleva + 0.05)
			for _ = 1, math.min(80, math.ceil(q.Rate * rato)) do M.nacer(e, 1, T - azP:NextNumber(0, rato)) end
			vivas = M.nacidas[e]
		end
	end
	if not vivas or #vivas == 0 then return nil end
	local lista, k, a, n = {}, q.Drag * 0.6931472, q.Acceleration, REJILLA[q.FlipbookLayout.Name] or 1
	local modo, total = q.FlipbookMode.Name, n * n
	local lejos = (marco.Position - ojo).Magnitude > 90
	for i, b in vivas do
		local ed = (T - b.t) * q.TimeScale
		if ed < 0 or ed >= b.vida or (lejos and i % 3 ~= 0) then continue end
		local f, p, v = ed / b.vida, b.p, b.v
		if b.pegada then p, v = marco * p, marco:VectorToWorldSpace(v) end
		if math.abs(k) > 1e-4 then
			local w, lim = math.exp(-k * ed), a / k
			p, v = p + lim * ed + (v - lim) * ((1 - w) / k), lim + (v - lim) * w
		else
			p, v = p + v * ed + a * (ed * ed / 2), v + a * ed
		end
		local c, cuadro = enSecuencia(q.Color, f), 0
		if total > 1 then
			local paso = ed * b.fps + (if q.FlipbookStartRandom then b.c * total else 0)
			cuadro = if modo == "OneShot" then math.min(total - 1, math.floor(f * total)) elseif modo == "Random" then math.floor(b.c * 1000 + paso) * 7 % total else math.floor(paso) % total
		end
		local tr = math.clamp(conSobre(velo, f, b.e), 0, 1)
		if tr < 0.995 then
			table.insert(lista, { p.X, p.Y, p.Z, v.X, v.Y, v.Z, math.max(0, conSobre(q.Size, f, b.e)), conSobre(q.Squash, f, b.e), b.r + b.rs * ed, c.R, c.G, c.B, 1 - tr, cuadro })
		end
	end
	if #lista == 0 then return nil end
	return { dibujo = M.imagenes[q.Texture], cuadro = e:GetAttribute("Cuadro"), humo = string.find(q.Texture, "smoke") ~= nil, n = n, luz = q.LightEmission, brillo = q.Brightness, influye = q.LightInfluence, z = q.ZOffset, mira = q.Orientation.Name, l = lista }
end
-- Una tira de luz ya cortada en tramos: {x, y, z, ancho, r, g, b, a, u} y, si no mira a la cámara, hacia dónde va su ancho.
local function tiraDe(x, puntos, cara)
	return { dibujo = M.imagenes[x.Texture], luz = x.LightEmission, brillo = x.Brightness, z = x.d.p.ZOffset or 0, cara = cara, p = puntos }
end
-- Un cuadro tal como lo ve un jugador. Opciones: nombre, gui = jugador (con su pantalla) o de = jugador (sin pantalla),
-- cam = { x, y, z, miraX, miraY, miraZ } (si falta, la cámara del jugador), campo = ángulo de la cámara.
M.fijos = {}
function M.foto(opciones)
	opciones = opciones or {}
	local quien = opciones.gui or opciones.de or M.vista or met.Players.GetPlayers(Players)[1]
	local antes = lado
	lado = quien or "prueba"
	if opciones.soloPantalla then
		local lista = pantallaDe(quien)
		lado = antes
		return lista
	end
	local suya = if quien then quien.d.camara else camara
	local vp = camara.d.p.ViewportSize
	local vista = if opciones.cam then CFrame.lookAt(v3(opciones.cam[1], opciones.cam[2], opciones.cam[3]), v3(opciones.cam[4], opciones.cam[5], opciones.cam[6])) else suya.d.p.CFrame
	local campo = opciones.campo or (if opciones.cam then 70 else suya.d.p.FieldOfView)
	local ojo, frente = vista.Position, vista.LookVector
	local alcance = opciones.lejos or 260
	local todo = workspace:GetDescendants()
	for _, x in todo do
		if x.d.clase == "Weld" and x.d.p.Part0 and x.d.p.Part1 then x.d.p.Part1.d.p.CFrame = x.Part0.CFrame * x.C0 * x.C1:Inverse() end
	end
	local tinte = {}
	for _, x in todo do
		if x.d.clase == "Highlight" and x.Enabled then
			local de = x.Adornee or x.Parent
			local lista = if de then de:GetDescendants() else {}
			table.insert(lista, de)
			local o = x.OutlineColor
			for _, p in lista do
				if p:IsA("BasePart") then tinte[p] = { x.FillColor, 1 - x.FillTransparency, if x.OutlineTransparency < 0.9 then { o.R, o.G, o.B } else nil } end
			end
		end
	end
	local piezas, luces, vigas, nubes, carteles, tableros, azulejos = {}, {}, {}, {}, {}, {}, {}
	-- `fijo`: el mapa se exporta una sola vez con ese nombre y las demás fotos lo reusan (para sacar video)
	local fijas = if opciones.fijo then {} else nil
	local yaFijo = opciones.fijo and M.fijos[opciones.fijo]
	local porPixel = vp.Y / 2 / math.tan(math.rad(campo) / 2)
	for _, x in todo do
		local clase = x.d.clase
		if x:IsA("BasePart") and clase ~= "Terrain" and not (yaFijo and x:IsDescendantOf(workspace.Mapa)) then
			local c, tam = x.CFrame, x.Size
			local hacia = c.Position - ojo
			local radio = tam.Magnitude / 2
			local fuego = x:FindFirstChildOfClass("Fire") ~= nil
			for _, h in x:GetChildren() do fuego = fuego or (h.d.clase == "Attachment" and h:FindFirstChildOfClass("Fire") ~= nil) end
			local transparente = 1 - (1 - x.Transparency) * (1 - (x.LocalTransparencyModifier or 0))
			local molde = x:FindFirstChildOfClass("SpecialMesh")
			if molde and molde.Scale.Magnitude == 0 then transparente = 1 end -- así se esconden los bloques que ya tienen encima su pieza
			if hacia.Magnitude - radio < alcance and hacia:Dot(frente) > -radio and (transparente < 0.99 or fuego) then
				local extra = if fuego then "fuego" else ""
				local cara = x:FindFirstChildOfClass("Decal")
				if cara and cara.Transparency < 0.5 then extra = "cara" end
				local color, lisa = M.aspecto(x)
				local material, t = x.Material.Name, tinte[x]
				if lisa then extra = "lisa" end
				if color and t then
					color = color:Lerp(t[1], t[2])
					if t[2] > 0.7 then material = "Realce" end
					if t[3] then extra = t[3] end
				end
				local forma = if clase ~= "MeshPart" then x.Shape.Name elseif string.sub(x.d.p.MeshId or "", 1, 6) == "malla:" then x.d.p.MeshId else "Block"
				if color then
					local hecha = pieza(c, tam, color, material, transparente, forma, extra)
					if not x.CastShadow then table.insert(hecha, 1) end
					table.insert(if fijas and x:IsDescendantOf(workspace.Mapa) then fijas else piezas, hecha)
				end
			end
		elseif clase == "Texture" and x.Transparency < 0.99 and x.Parent and M.imagenes[x.Texture] and not M.falta(x.Texture) and (x.Face == Enum.NormalId.Top or x.Face == Enum.NormalId.Front) then -- un dibujo que se repite sobre una cara
			local p, arriba = x.Parent, x.Face == Enum.NormalId.Top
			local cf, tam = p.CFrame, p.Size
			local n, u = if arriba then cf.UpVector else cf.LookVector, if arriba then cf.LookVector else cf.UpVector
			local r, alto = cf.RightVector * (if arriba then 1 else -1), if arriba then tam.Z else tam.Y
			local c = cf.Position + n * ((if arriba then tam.Y else tam.Z) / 2 + 0.02)
			if (ojo - c):Dot(n) > 0 and (ojo - c).Magnitude - tam.Magnitude / 2 < alcance then
				local t = x.Color3
				table.insert(azulejos, { dibujo = M.imagenes[x.Texture], tam = { tam.X, alto }, mide = { x.StudsPerTileU, x.StudsPerTileV }, corre = { x.OffsetStudsU, x.OffsetStudsV }, c = { c.X, c.Y, c.Z },
					ejes = { { r.X, r.Y, r.Z }, { u.X, u.Y, u.Z }, { n.X, n.Y, n.Z } }, tinte = { t.R, t.G, t.B }, opaco = 1 - x.Transparency })
			end
		elseif x:IsA("Light") and x.Enabled then
			local de = x.Parent
			local p = if de.d.clase == "Attachment" then mundoDe(de).Position else de.Position
			local col = x.Color
			table.insert(luces, { p.X, p.Y, p.Z, col.R, col.G, col.B, x.Range, x.Brightness })
		elseif clase == "Beam" and x.Enabled and x.d.p.Attachment0 and x.d.p.Attachment1 and math.max(x.Width0, x.Width1) > 0.02 then
			local a, b = mundoDe(x.Attachment0), mundoDe(x.Attachment1)
			local p0, p3 = a.Position, b.Position
			if (p0 - ojo).Magnitude < alcance then
				local p1, p2 = p0 + a.RightVector * x.CurveSize0, p3 - b.RightVector * x.CurveSize1
				local n, puntos, largo = math.clamp(x.Segments, 1, 40), {}, (p1 - p0).Magnitude + (p2 - p1).Magnitude + (p3 - p2).Magnitude
				largo = (largo + (p3 - p0).Magnitude) / 2
				local veces = if x.TextureMode == Enum.TextureMode.Stretch then x.TextureLength else largo / math.max(0.01, x.TextureLength)
				local corre = x.TextureSpeed * (T - (x.d.nacio or 0))
				for i = 0, n do
					local f = i / n
					local g = 1 - f
					local p = p0 * (g * g * g) + p1 * (3 * g * g * f) + p2 * (3 * g * f * f) + p3 * (f * f * f)
					local c = enSecuencia(x.Color, f)
					local fila = { p.X, p.Y, p.Z, x.Width0 + (x.Width1 - x.Width0) * f, c.R, c.G, c.B, 1 - enSecuencia(x.Transparency, f), f * veces - corre + (x.d.desfase or 0) }
					if not x.FaceCamera then -- el ancho va a lo largo del eje secundario (arriba) de sus anclas
						local w = a.UpVector:Lerp(b.UpVector, f)
						table.insert(fila, w.X)
						table.insert(fila, w.Y)
						table.insert(fila, w.Z)
					end
					table.insert(puntos, fila)
				end
				table.insert(vigas, tiraDe(x, puntos, x.FaceCamera))
			end
		elseif clase == "Trail" and M.rastros[x] and #M.rastros[x] > 1 then
			local puntos, total = {}, #M.rastros[x]
			for i, r in ipairs(M.rastros[x]) do -- (también guarda su marca de corte)
				local f = math.clamp((T - r.t) / x.Lifetime, 0, 1)
				local c, k = enSecuencia(x.Color, f), enSecuencia(x.WidthScale, f)
				local medio, w = (r.a + r.b) / 2, r.a - r.b
				local fila = { medio.X, medio.Y, medio.Z, w.Magnitude * k, c.R, c.G, c.B, 1 - enSecuencia(x.Transparency, f), f * x.TextureLength }
				if not x.FaceCamera then
					local d = if w.Magnitude > 1e-6 then w / w.Magnitude else v3(0, 1, 0)
					table.insert(fila, d.X)
					table.insert(fila, d.Y)
					table.insert(fila, d.Z)
				end
				table.insert(puntos, fila)
			end
			table.insert(vigas, tiraDe(x, puntos, x.FaceCamera))
		elseif clase == "ParticleEmitter" and x.Parent then
			table.insert(nubes, particulasDe(x, ojo, alcance))
		elseif clase == "SurfaceGui" and x.Name == "Estampa" and x.Enabled and x.Parent then -- la misma, tendida en el piso (Vfx.tendida)
			local foto, p = x:FindFirstChildOfClass("ImageLabel"), x.Adornee
			local de, mide, c, cf = foto.ImageRectOffset, foto.ImageRectSize, foto.ImageColor3, p.CFrame
			local r, u = cf.RightVector, cf.LookVector
			if M.imagenes[foto.Image] and foto.ImageTransparency < 0.99 then
				table.insert(nubes, { dibujo = M.imagenes[foto.Image], casilla = { de.X, de.Y, mide.X, mide.Y }, ejes = { { r.X, r.Y, r.Z }, { u.X, u.Y, u.Z } }, n = 1, luz = 0, brillo = x.Brightness, influye = 0, z = 0, mira = "Tendida",
					l = { { cf.X, cf.Y + 0.03, cf.Z, 0, 0, 0, p.Size.X, 0, 0, c.R, c.G, c.B, 1 - foto.ImageTransparency, 0 } } })
			end
		elseif clase == "SurfaceGui" and x.Name ~= "Estampa" and x.Enabled and x.Parent and x.Parent.d.clase == "Part" and (x.Face == Enum.NormalId.Front or x.Face == Enum.NormalId.Back) and x.SizingMode == Enum.SurfaceGuiSizingMode.PixelsPerStud then -- lo escrito o pintado sobre una tabla
			local p, k = x.Parent, x.PixelsPerStud
			local cf, w, h, lado = p.CFrame, p.Size.X * k, p.Size.Y * k, if x.Face == Enum.NormalId.Front then 1 else -1
			local frente, derecha, lista = cf.LookVector * lado, cf.RightVector * -lado, {}
			local c = cf.Position + frente * (p.Size.Z / 2 + 0.01)
			if (ojo - c):Dot(frente) > 0 and (ojo - c).Magnitude < alcance then
				medir(x, 0, 0, w, h, 1, lista)
				table.insert(tableros, { w = w, h = h, tam = { p.Size.X, p.Size.Y }, c = { c.X, c.Y, c.Z }, ejes = { { derecha.X, derecha.Y, derecha.Z }, { cf.UpVector.X, cf.UpVector.Y, cf.UpVector.Z }, { frente.X, frente.Y, frente.Z } }, sola = x.LightInfluence < 0.5, brillo = x.Brightness, lista = lista })
			end
		elseif clase == "BillboardGui" and x.Name == "Estampa" and x.Enabled and x.Parent then -- un dibujo grande dentro del mundo (Vfx.dibujo)
			local foto = x:FindFirstChildOfClass("ImageLabel")
			local s, w, h = x.StudsOffset or v3(), x.Size.X.Scale, x.Size.Y.Scale
			local p = (x.d.p.Adornee or x.Parent).Position + vista.RightVector * s.X + vista.UpVector * (s.Y + x.SizeOffset.Y * h) - vista.LookVector * s.Z
			local de, mide, c = foto.ImageRectOffset, foto.ImageRectSize, foto.ImageColor3
			if M.imagenes[foto.Image] and foto.ImageTransparency < 0.99 then
				table.insert(nubes, { dibujo = M.imagenes[foto.Image], casilla = { de.X, de.Y, mide.X, mide.Y }, n = 1, luz = 0, brillo = x.Brightness, influye = 0, z = 0, mira = "FacingCamera",
					l = { { p.X, p.Y, p.Z, 0, 0, 0, w, 0, foto.Rotation or 0, c.R, c.G, c.B, 1 - foto.ImageTransparency, 0 } } })
			end
		elseif clase == "BillboardGui" and x.Enabled and x.Parent then
			local de = x.d.p.Adornee or x.Parent
			local p = if de.d.clase == "Attachment" then mundoDe(de).Position else de.Position
			local l = vista:PointToObjectSpace(p + (x.d.p.StudsOffsetWorldSpace or v3())) + (x.d.p.StudsOffset or v3())
			if l.Z < -0.5 and -l.Z < (x.d.p.MaxDistance or 1e9) then
				local k = porPixel / -l.Z
				local tam = x.Size
				local w, h = tam.X.Offset + tam.X.Scale * k, tam.Y.Offset + tam.Y.Scale * k
				local lista = {}
				medir(x, vp.X / 2 + l.X * k + (x.SizeOffset.X - 0.5) * w, vp.Y / 2 - l.Y * k - (x.SizeOffset.Y + 0.5) * h, w, h, 1, lista)
				table.insert(carteles, { z = l.Z, lista = lista })
			end
		end
	end
	local pantalla = {}
	table.sort(carteles, function(a, b) return a.z < b.z end)
	for _, c in carteles do for _, q in c.lista do table.insert(pantalla, q) end end
	if opciones.gui then for _, q in pantallaDe(quien, vista, campo) do table.insert(pantalla, q) end end
	local filtros = {}
	for _, x in servicios.Lighting:GetDescendants() do
		if x.d.clase == "ColorCorrectionEffect" and x.Enabled then
			local c = x.TintColor
			table.insert(filtros, { x.Brightness, x.Contrast, x.Saturation, c.R, c.G, c.B })
		end
	end
	local L = servicios.Lighting
	local luzMapa = { h = L.ClockTime, b = L.Brightness, s = L.GlobalShadows, a = { L.Ambient.R, L.Ambient.G, L.Ambient.B }, o = { L.OutdoorAmbient.R, L.OutdoorAmbient.G, L.OutdoorAmbient.B } }
	local aire = L:FindFirstChildOfClass("Atmosphere")
	if aire then
		local c, d = aire.Color, aire.Decay
		luzMapa.aire = { c = { c.R, c.G, c.B }, l = { d.R, d.G, d.B }, d = aire.Density, z = aire.Haze }
	end
	local s = L:FindFirstChildOfClass("Sky")
	if s and M.imagenes[s.SkyboxFt] and not M.falta(s.SkyboxFt) then
		local caras = {}
		for _, q in { "Ft", "Bk", "Lf", "Rt", "Up", "Dn" } do caras[q] = M.imagenes[s["Skybox" .. q]] end
		local noche = L.ClockTime < 6 or L.ClockTime > 18
		luzMapa.cielo = { caras = caras, giro = s.SkyboxOrientation.Y, astro = M.imagenes[if noche then s.MoonTextureId else s.SunTextureId], tam = if noche then s.MoonAngularSize else s.SunAngularSize }
	end
	if opciones.cuerpo then vigas, nubes = {}, {} end -- sin efectos, para ver la postura
	lado = antes
	local mira, up = ojo + frente * 14, vista.UpVector
	if fijas and not yaFijo then
		M.fijos[opciones.fijo] = true
		print("FOTO" .. json({ fijo = opciones.fijo, piezas = fijas }))
	end
	print("FOTO" .. json({ nombre = opciones.nombre or "x", usa = opciones.fijo, cam = { ojo.X, ojo.Y, ojo.Z, mira.X, mira.Y, mira.Z, up.X, up.Y, up.Z, campo }, piezas = piezas, luces = luces, vigas = vigas,
		nubes = nubes, tableros = tableros, azulejos = azulejos, gui = pantalla, filtros = filtros, luz = luzMapa, ancho = vp.X, alto = vp.Y, plano = opciones.plano }))
end
-- Hace clic (o toca) en un punto de la pantalla, contando desde la esquina de arriba.
local sobre = deCadaQuien() -- jugador → el botón de letrero que tiene debajo del ratón
function M.mueveRaton(j, x, y)
	M.raton = v2(x, y)
	local b, antes = M.botonPegado(j, x, y), sobre[j]
	if b ~= antes then
		sobre[j] = b
		M.lanzarEn(j, function()
			if antes and not antes.d.muerto then senalDe(antes.d, "MouseLeave"):Fire(x, y) end
			if b then senalDe(b.d, "MouseEnter"):Fire(x, y) end
		end)
	end
	return b
end
function M.clic(j, x, y)
	M.mueveRaton(j, x, y)
	M.apretado = true
	task.delay(0.05, function() M.apretado = false end) -- nadie suelta el botón en el mismo instante
	return M.tecla(j, "MouseLeftButton")
end
-- Botones que se tapan entre sí, con la barra de objetos, con el botón de saltar o que se salen, y cualquier cosa nuestra debajo
-- del chat o la lista de jugadores. Devuelve la lista y el botón de ataque más chico.
local function seTocan(a, b)
	if not (a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1) then return false end
	local function redondo(q) return q.w == q.h and (q.r or 0) >= q.w / 2 - 1 end
	if redondo(b) and not redondo(a) then a, b = b, a end
	if not redondo(a) then return true end
	local cx, cy, ra = a.x + a.w / 2, a.y + a.h / 2, a.w / 2
	if redondo(b) then return math.sqrt((cx - b.x - b.w / 2) ^ 2 + (cy - b.y - b.h / 2) ^ 2) < ra + b.w / 2 - 1 end
	return math.sqrt((cx - math.clamp(cx, b.x, b.x + b.w)) ^ 2 + (cy - math.clamp(cy, b.y, b.y + b.h)) ^ 2) < ra - 1
end
function M.medirPantalla(j)
	local vp = camara.d.p.ViewportSize
	local cosas, choca, chico = {}, {}, 1e9
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if q.pegado then continue end -- va con el mundo, debajo de los botones: donde se encimen, gana el botón
		if q.roblox then
			table.insert(cosas, q)
		elseif q.clase ~= "TextButton" and (q.bg or q.tc) and not q.barra and q.t ~= SALTO and q.w * q.h < vp.X * vp.Y / 3 then
			table.insert(cosas, { x = q.x, y = q.y, w = q.w, h = q.h, t = q.t, nombre = q.nombre, suelto = true })
		elseif q.barra or q.t == SALTO or q.clase == "TextButton" then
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
			if (a.suelto and not b.roblox) or (b.suelto and not a.roblox) then continue end -- un texto sobre su propio botón
			if seTocan(a, b) then
				table.insert(choca, `{if a.t == "" then "botón " .. tostring(a.nombre) else a.t} ({math.floor(a.x)},{math.floor(a.y)} {math.floor(a.w)}×{math.floor(a.h)}) con {if b.t == "" then "botón " .. tostring(b.nombre) else b.t} ({math.floor(b.x)},{math.floor(b.y)} {math.floor(b.w)}×{math.floor(b.h)})`)
			end
		end
	end
	return choca, chico
end
return M
