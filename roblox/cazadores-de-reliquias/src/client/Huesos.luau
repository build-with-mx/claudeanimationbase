--!strict
-- Huesos: las cuentas que comparten quienes convierten posturas hechas a mano en giros de articulaciones (Actores, los de dos pies; Fieras, los de
-- cuatro patas). El frente es -Z y las medidas van desde el piso.
local Huesos = {}

local NADA = CFrame.identity
local function perp(v: Vector3): Vector3
	local c = v:Cross(Vector3.yAxis)
	if c.Magnitude < 0.1 then
		c = v:Cross(Vector3.xAxis)
	end
	return c.Unit
end
-- el giro más corto que lleva la dirección a hasta la b
local function deA(a: Vector3, b: Vector3): CFrame
	local u, v = a.Unit, b.Unit
	local c = u:Cross(v)
	local m = c.Magnitude
	if m > 1e-6 then
		return CFrame.fromAxisAngle(c / m, math.atan2(m, u:Dot(v)))
	elseif u:Dot(v) < 0 then
		return CFrame.fromAxisAngle(perp(u), math.pi)
	end
	return NADA
end
-- un marco con x en el primer eje y el segundo lo más cerca posible de y
local function marco(x: Vector3, y: Vector3): CFrame
	local a = x.Unit
	local b = y - a * y:Dot(a)
	b = if b.Magnitude > 1e-5 then b.Unit else perp(a)
	local c = a:Cross(b)
	return CFrame.new(0, 0, 0, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z)
end
local function grados(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- Dos huesos (brazo o pierna): giros del primero y del segundo para que la punta llegue a `d` (desde su origen), con el
-- codo o la rodilla hacia `polo`. `lado` +1 dobla como codo y -1 como rodilla.
local function dosHuesos(e: Vector3, w: Vector3, d: Vector3, polo: Vector3, lado: number): (CFrame, CFrame)
	local A = e.Y * w.Y + e.Z * w.Z
	local B = e.Z * w.Y - e.Y * w.Z
	local R = math.sqrt(A * A + B * B)
	local base = e:Dot(e) + w:Dot(w) + 2 * e.X * w.X
	local largo = math.clamp(d.Magnitude, math.sqrt(math.max(0, base - 2 * R)) + 0.02, math.sqrt(base + 2 * R) - 0.004)
	local ang = math.atan2(B, A) + lado * math.acos(math.clamp((largo * largo - base) / 2 / R, -1, 1))
	local segundo = CFrame.Angles(ang, 0, 0)
	local v = (e + segundo:VectorToWorldSpace(w)).Unit
	-- hacia dónde sale el codo se mide desde su bisagra (eje x): así doblar o estirar no retuerce el hueso de arriba
	local pv = v:Cross(Vector3.xAxis) * lado + Vector3.new(0, 0, 0.1 * lado)
	local u = d.Unit
	local p1 = polo - u * polo:Dot(u)
	return marco(u, p1) * marco(v, pv):Inverse(), segundo
end

-- Cómo se llega a una postura: s suave, a acelera (A, más), g frena (G, más); sin nada, parejo.
local function curva(e: string?, u: number): number
	if e == "a" then
		return u * u
	elseif e == "A" then
		return u * u * u
	elseif e == "g" then
		return 1 - (1 - u) * (1 - u)
	elseif e == "G" then
		return 1 - (1 - u) ^ 3
	elseif e == "s" then
		return u * u * (3 - 2 * u)
	end
	return u
end

Huesos.perp, Huesos.deA, Huesos.marco, Huesos.grados, Huesos.dosHuesos, Huesos.curva = perp, deA, marco, grados, dosHuesos, curva
return Huesos
