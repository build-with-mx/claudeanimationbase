--!strict
-- Lo que mueve a tu personaje de golpe: embestidas, esquivas y empujones. Una embestida va a 200 studs por segundo, y a esa rapidez la física
-- de Roblox convierte cualquier tropiezo (un escalón de la selva, una raíz, el hombro contra una columna) en salir volando dando vueltas.
-- Por eso el camino se mide antes de salir: hasta dónde hay paso, a qué altura va el suelo y si cabes donde terminas. Mientras dura, tu cuerpo
-- no choca con nada: va por ese camino, cuadro por cuadro. (Entre jugadores no se choca nunca: ver server/Jugadores.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Empuje = {}

local PASO = 2 -- cada cuántos studs se mide el suelo
local CABEZA = 1.4 -- lo que no llega aquí, contado desde el centro del cuerpo, se brinca. Lo mismo cuenta el servidor (Relieve.choque)
local ORILLA = 1.3 -- lo que ocupa el cuerpo a cada lado
local HONDO = 14 -- hasta dónde se busca el piso
local BARRANCO = 2.6 -- si el piso baja más que esto de un paso al otro, se sigue por el aire
local DEJA, SUBE = 0.12, 20 -- al terminar: qué parte de la rapidez te queda, y lo más que sigues subiendo
local AJENO = 4 -- si de un cuadro al otro apareces así de lejos de tu camino, es que el juego te llevó a otro lado: ahí se acaba
local ARRIBA = Vector3.yAxis

type Viaje = {
	raiz: BasePart, fuerza: LinearVelocity, chocan: { BasePart }, velocidad: Vector3, desde: number, dura: number,
	de: Vector3, rumbo: Vector3, largo: number, alturas: { number }, -- vacío: es puro brinco, sin camino
	va: number, luego: number, -- por dónde ibas, y hasta dónde tenías que llegar en este cuadro
}
local viaje: Viaje? = nil

local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Exclude
rayos.RespectCanCollide = true
local function choca(de: Vector3, trazo: Vector3): RaycastResult?
	return workspace:Raycast(de, trazo, rayos)
end

-- A qué altura va el centro del cuerpo en ese punto, si va a `sobre` del piso y venía a la altura `y`.
local function encima(x: number, y: number, z: number, sobre: number?): number
	local piso = if sobre then choca(Vector3.new(x, y + CABEZA, z), -ARRIBA * (HONDO + CABEZA)) else nil
	local alto = if piso and sobre then piso.Position.Y + sobre else y
	return if alto > y - BARRANCO then alto else y
end
-- Cuánto se puede avanzar hacia allá, y a qué altura va el centro del cuerpo cada PASO studs.
local function medir(de: Vector3, dir: Vector3, largo: number, sobre: number?): (number, { number })
	local alturas, y, va = { de.Y }, de.Y, 0
	while va < largo do
		local tramo = math.min(PASO, largo - va)
		local aqui = Vector3.new(de.X + dir.X * va, y, de.Z + dir.Z * va)
		local pared = choca(aqui, dir * (tramo + ORILLA))
		if pared and choca(aqui + ARRIBA * CABEZA, dir * (tramo + ORILLA + 1)) then
			return math.max(0, va + pared.Distance - ORILLA), alturas
		end
		va += tramo
		y = encima(de.X + dir.X * va, y, de.Z + dir.Z * va, sobre)
		table.insert(alturas, y)
	end
	return largo, alturas
end
local function altura(t: Viaje, va: number): number
	if va >= t.largo - 0.01 then
		return t.alturas[#t.alturas]
	end
	local i = math.clamp(math.floor(va / PASO) + 1, 1, #t.alturas)
	return math.max(t.alturas[i], t.alturas[math.min(i + 1, #t.alturas)]) -- sube antes de llegar al escalón y baja después de pasarlo
end

-- Corta lo que esté en curso. `frena`: porque ya llegó.
local function acabar(frena: boolean)
	local t = viaje
	if not t then
		return
	end
	viaje = nil
	t.fuerza:Destroy()
	for _, p in t.chocan do
		p.CanCollide = true
	end
	if frena and t.raiz.Parent then
		local v = t.velocidad
		t.raiz.AssemblyLinearVelocity = Vector3.new(v.X * DEJA, if #t.alturas > 0 then math.clamp(v.Y, 0, SUBE) else math.min(t.raiz.AssemblyLinearVelocity.Y, SUBE), v.Z * DEJA)
	end
end
function Empuje.corta()
	acabar(false)
end
function Empuje.empujando(): boolean
	return viaje ~= nil
end

-- Empuja a ese personaje (el de este aparato) con esa velocidad durante esos segundos.
function Empuje.da(c: Model, r: BasePart, velocidad: Vector3, dura: number)
	acabar(false)
	if r.Position ~= r.Position then
		return
	end
	local a = r:FindFirstChild("ImpulsoAnclaje")
	local ancla: Attachment
	if a and a:IsA("Attachment") then
		ancla = a
	else
		ancla = Instance.new("Attachment")
		ancla.Name = "ImpulsoAnclaje"
		ancla.Parent = r
	end
	local fuerza = Instance.new("LinearVelocity")
	fuerza.Name = "Impulso"
	fuerza.Attachment0 = ancla
	fuerza.RelativeTo = Enum.ActuatorRelativeTo.World
	fuerza.MaxForce = 1e6
	fuerza.VectorVelocity = velocidad
	fuerza.Parent = r
	local t: Viaje = { raiz = r, fuerza = fuerza, chocan = {}, velocidad = velocidad, desde = os.clock(), dura = dura, de = r.Position, rumbo = Vector3.zero, largo = 0, alturas = {}, va = 0, luego = 0 }
	local plano = Vector3.new(velocidad.X, 0, velocidad.Z)
	if plano.Magnitude > 1 then
		local fuera: { Instance } = { c }
		for _, j in Players:GetPlayers() do
			if j.Character then
				table.insert(fuera, j.Character)
			end
		end
		rayos.FilterDescendantsInstances = fuera
		local dir = plano.Unit
		local abajo = choca(t.de + ARRIBA * CABEZA, -ARRIBA * (HONDO + CABEZA))
		local sobre = if abajo then t.de.Y - abajo.Position.Y else nil -- a cuánto vas del piso: a medio brinco se conserva
		local largo, alturas = medir(t.de, dir, plano.Magnitude * dura, sobre)
		-- ¿Cabes ahí? Lo que quede pegado a un lado te hace al otro.
		local fin = Vector3.new(t.de.X + dir.X * largo, alturas[#alturas], t.de.Z + dir.Z * largo)
		local lado = dir:Cross(ARRIBA)
		for _, hacia in { lado, -lado, -dir, dir } do
			for _, alto in { 0, -0.8 } do
				local x = choca(fin + ARRIBA * alto, hacia * ORILLA)
				if x then
					fin -= hacia * (ORILLA - x.Distance)
				end
			end
		end
		table.insert(alturas, encima(fin.X, fin.Y, fin.Z, sobre)) -- el último pedazo también puede ir subiendo
		rayos.FilterDescendantsInstances = {} -- ya se midió: que no se quede guardado el cuerpo de quien se fue
		local va = Vector3.new(fin.X - t.de.X, 0, fin.Z - t.de.Z)
		t.largo, t.alturas = va.Magnitude, alturas
		t.rumbo = if va.Magnitude > 0.01 then va.Unit else dir
		for _, p in c:GetChildren() do
			if p:IsA("BasePart") and p.CanCollide then
				table.insert(t.chocan, p)
			end
		end
	end
	viaje = t
end

RunService.PreSimulation:Connect(function(dt: number)
	local t = viaje
	if not t then
		return
	end
	local r, lleva = t.raiz, os.clock() - t.desde
	if #t.alturas == 0 then
		if lleva >= t.dura then
			acabar(true)
		end
		return
	end
	local aqui = r.Position
	local avance = (aqui - t.de):Dot(t.rumbo)
	local va = math.clamp(avance, 0, t.largo)
	local fuera = aqui - t.de - t.rumbo * avance
	local movido = math.max(math.abs(fuera.X), math.abs(fuera.Z)) > AJENO or avance < t.va - AJENO or avance > t.luego + AJENO
	if not r.Parent or aqui ~= aqui or movido or t.largo - va < 0.05 or lleva > t.dura + 0.2 then
		acabar(true)
		return
	end
	for _, p in t.chocan do -- el Humanoid las vuelve a prender en cada paso
		p.CanCollide = false
	end
	local plano = Vector3.new(t.velocidad.X, 0, t.velocidad.Z).Magnitude
	local luego = math.min(t.largo, va + plano * dt)
	t.va, t.luego = va, luego
	local meta = t.de + t.rumbo * luego
	local alto = altura(t, luego) + t.velocidad.Y * math.min(lleva + dt, t.dura)
	t.fuerza.VectorVelocity = Vector3.new((meta.X - aqui.X) / dt, math.clamp((alto - aqui.Y) / dt, -90, 240), (meta.Z - aqui.Z) / dt)
end)

-- Que nada lo tumbe: por omisión un golpe fuerte de la física deja a tu personaje tirado dando vueltas.
local function cuida(c: Model)
	local h = c:WaitForChild("Humanoid", 20)
	if h and h:IsA("Humanoid") then
		h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
end
function Empuje.iniciar()
	local yo = Players.LocalPlayer
	yo.CharacterAdded:Connect(function(c: Model)
		acabar(false)
		cuida(c)
	end)
	if yo.Character then
		task.spawn(cuida, yo.Character)
	end
end

return Empuje
