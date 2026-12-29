--!strict
-- Lo que se ve del campo de batalla de los gigantes (la zona roja): la orilla de cada escalón de ceniza, los senderos, lo que creció después,
-- el humo de las grietas y la lava que borbotea cerca de ti. Los bloques que chocan los levanta el servidor (EscenarioRoja); dónde va cada
-- cosa lo dice Compartido/Relieve. Lo usa Paisaje, igual que Selva.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Terreno = require(script.Parent:WaitForChild("Terreno"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Roja = {}
local V = Vector3.new
local TIERRA = Relieve.Roja
local BRASA, CALOR = Color3.fromRGB(255, 120, 34), Color3.fromRGB(255, 206, 96)
local carpeta: Instance = workspace

local ORILLAS: Terreno.Orillas = {
	tierra = { "CenizaA", "CenizaB", "CenizaC" }, tierraChica = "CenizaD", roca = { "PenaA", "PenaB" }, rocaChica = "PenaC",
	hondo = { "BrasaA", "BrasaB" }, hondoChica = "BrasaC", obra = "TUWY",
}
local SUELTAS: { [string]: boolean } = { MataCeniza = true, FlorBrasa = true, Huesitos = true, Estacas = true } -- las demás chocan: las pone el servidor

-- ===== Humo de las grietas =====
local function humear(cf: CFrame, talla: number)
	local p = Terreno.bloque("Part", "Humareda", V(2.4, 0.2, 2.4) * talla, cf * CFrame.new(0, 1.8 * talla, 0), BRASA, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	local ritmo = if UserInputService.TouchEnabled then 0.6 else 1
	local h = Instance.new("ParticleEmitter")
	Imagenes.poner(h, "Humo")
	h.Color = ColorSequence.new(Color3.fromRGB(255, 142, 92), Color3.fromRGB(96, 78, 108))
	h.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 5.5) })
	h.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 1) })
	h.Lifetime, h.Speed, h.Rate = NumberRange.new(2.6, 4), NumberRange.new(3, 5), 2.4 * ritmo
	h.Acceleration, h.SpreadAngle = V(0.8, 0.5, 0.3), Vector2.new(9, 9)
	h.LightInfluence = 0.8
	h.Parent = p
	local b = Instance.new("ParticleEmitter")
	Imagenes.poner(b, "Rombo")
	b.Color = ColorSequence.new(CALOR, BRASA)
	b.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0.1) })
	b.Lifetime, b.Speed, b.Rate = NumberRange.new(1, 2), NumberRange.new(4, 8), 2 * ritmo
	b.Acceleration, b.SpreadAngle = V(0.6, -1, 0.4), Vector2.new(24, 24)
	b.LightInfluence, b.LightEmission = 0, 1
	b.Parent = p
	p.Parent = carpeta
end

-- ===== La lava que tienes cerca ===== : borbotea, salpica y se oye.
local azar = Random.new()
local gotas: ParticleEmitter? = nil
local rumor: Sound? = nil
local vado: Terreno.Vado? = nil
local mirado, brinca = 0, 0
local LEJOS = 14 -- cuadros
-- La lava más cercana, de a cuadro. nil: no hay por aquí.
local function lavaCerca(x: number, z: number): Vector3?
	local lado = TIERRA.Lado
	local k0, i0 = (x - TIERRA.X0) // lado, (z - TIERRA.Z0) // lado
	local mejor = (LEJOS + 0.5) ^ 2
	local cual: Vector3? = nil
	for i = math.max(0, i0 - LEJOS), math.min(TIERRA.NZ - 1, i0 + LEJOS) do
		for k = math.max(0, k0 - LEJOS), math.min(TIERRA.NX - 1, k0 + LEJOS) do
			local d = (k - k0) ^ 2 + (i - i0) ^ 2
			if d < mejor and buffer.readi8(TIERRA.niveles, i * TIERRA.NX + k) < 0 then
				mejor, cual = d, V(TIERRA.X0 + (k + 0.5) * lado, Relieve.AGUA, TIERRA.Z0 + (i + 0.5) * lado)
			end
		end
	end
	return cual
end
local function empezar()
	local p = Terreno.bloque("Part", "Borboton", V(1.6, 0.2, 1.6), CFrame.new(0, -60, 0), BRASA, Enum.Material.SmoothPlastic)
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, "FxCuadritos")
	e.Enabled = false
	e.Color = ColorSequence.new(CALOR, BRASA)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.3) })
	e.Lifetime, e.Speed = NumberRange.new(0.5, 0.9), NumberRange.new(9, 16)
	e.Acceleration, e.SpreadAngle = V(0, -42, 0), Vector2.new(26, 26)
	e.LightInfluence, e.LightEmission = 0, 1
	e.Parent = p
	p.Parent = carpeta
	gotas = e
	local q = Terreno.bloque("Part", "Rumor", V(1, 1, 1), CFrame.new(0, -60, 0), BRASA, Enum.Material.SmoothPlastic)
	q.Transparency = 1
	local s = Instance.new("Sound")
	s.SoundId, s.Looped, s.Volume, s.PlaybackSpeed = Dibujo.ruido("lava"), true, 0.5, 0.6
	s.RollOffMinDistance, s.RollOffMaxDistance = 10, 60
	s.Parent = q
	q.Parent = carpeta
	rumor = s
end
local function cerca(r: BasePart?, dt: number)
	local e, s = gotas, rumor
	if not e or not s then
		return
	end
	local ahi = r ~= nil and Relieve.en(r.Position.X, r.Position.Z) == TIERRA
	brinca -= dt
	if ahi and r and brinca <= 0 then
		brinca = azar:NextNumber(0.35, 1.1)
		local x, z = r.Position.X + azar:NextNumber(-55, 55), r.Position.Z + azar:NextNumber(-55, 55)
		if Relieve.lava(x, z) then
			(e.Parent :: BasePart).CFrame = CFrame.new(x, Relieve.AGUA + 0.2, z)
			e:Emit(azar:NextInteger(4, 8))
		end
	end
	mirado += dt
	if mirado > 0.5 then
		mirado = 0
		local p = if ahi and r then lavaCerca(r.Position.X, r.Position.Z) else nil
		if p then
			(s.Parent :: BasePart).CFrame = CFrame.new(p)
		end
		if (p ~= nil) ~= s.Playing then
			s.Playing = p ~= nil
		end
	end
end

function Roja.vestir(kit: string, donde: Instance, poner: Terreno.Poner, luego: Terreno.Luego)
	if kit ~= "Roja" then
		return
	end
	carpeta = donde
	Terreno.orillas(TIERRA, ORILLAS, poner, luego)
	Terreno.senderos(TIERRA, "Laja", poner, luego)
	for _, m in TIERRA.Matas do
		if SUELTAS[m.que] then
			luego(function()
				poner(m.que, CFrame.new(m.x, Relieve.piso(m.x, m.z) + Terreno.PISO, m.z) * CFrame.Angles(0, math.rad(m.giro), 0), Vector3.one * m.talla, nil, nil, true)
			end, m.x, m.z)
		end
	end
	for _, m in TIERRA.Rocas do
		if m.que == "Fumarola" then
			luego(function()
				humear(CFrame.new(m.x, Relieve.piso(m.x, m.z) + Terreno.PISO, m.z), m.talla)
			end, m.x, m.z)
		end
	end
	luego(empezar, 0, TIERRA.Z0)
end
function Roja.iniciar()
	RunService.Heartbeat:Connect(Gasto.de("adornos", function(dt)
		local c = Players.LocalPlayer.Character
		local x = c and c:FindFirstChild("HumanoidRootPart")
		local r = if x and x:IsA("BasePart") and x.Position == x.Position then x else nil
		cerca(r, dt)
		local pisa = Terreno.hundido(r, Relieve.lava)
		local v = vado
		if pisa and not v then
			v = Terreno.vado(carpeta, "FxCuadritos", BRASA, 1, "lava")
			vado = v
		end
		if v then
			Terreno.pisar(v, pisa, r, 0.5, dt)
		end
	end))
end

return Roja
