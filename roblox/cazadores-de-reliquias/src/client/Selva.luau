--!strict
-- Lo que se ve de la selva: la orilla de pasto de cada escalón, las plantas, los senderos, el río que corre, su cascada y los pájaros. Los
-- bloques que chocan los levanta el servidor (EscenarioSelva); dónde va cada cosa lo dice Compartido/Relieve. Lo usa Paisaje, que le presta
-- sus manos: `poner` una pieza y dejar algo para `luego`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Canciones = require(Compartido:WaitForChild("Canciones"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))

local Selva = {}
local V = Vector3.new
local UNO = Vector3.one
export type Poner = (nombre: string, cf: CFrame, escala: Vector3, luz: Color3?, tinte: Color3?, sinSombra: boolean?) -> { BasePart }
export type Luego = (() -> ()) -> ()

local LADO, SUBE = Relieve.Lado, Relieve.ESCALON
local X0, Z0 = Relieve.X0, Relieve.Z0
local NX, NZ = #Relieve.Filas[1], #Relieve.Filas
local PISO = -0.05 -- la cara de arriba del pasto parejo (ver EscenarioSelva)
local ESPUMA = Color3.fromRGB(214, 244, 236)
local carpeta: Instance = workspace

local function bloque(que: string, nombre: string, tam: Vector3, cf: CFrame, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new(que) :: BasePart
	p.Name = nombre
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Color, p.Material = color, material
	p.Size, p.CFrame = tam, cf
	return p
end

-- ===== Orillas =====
-- Cada escalón lleva al frente su talud: el pasto que se asoma, la tierra y las raíces; si son dos escalones juntos, roca. Los que quedan en
-- fila se juntan en tramos, para que las piezas embonen.
local RUMBOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function escalon(k: number, i: number): number
	return Relieve.nivel(X0 + (k + 0.5) * LADO, Z0 + (i + 0.5) * LADO)
end
type Tramo = { pie: CFrame, largo: number, sube: number, mas: number, menos: number, suerte: number, playa: boolean }
local function tramos(): { Tramo }
	local lista: { Tramo } = {}
	for d, r in RUMBOS do
		local dx, dz = r[1], r[2]
		local porX = dx ~= 0
		local mira = CFrame.lookAlong(Vector3.zero, V(dx, 0, dz))
		local derecha = mira.RightVector -- hacia dónde crece su X
		local haciaMas = if porX then derecha.Z > 0 else derecha.X > 0
		local lineas = if porX then NX else NZ
		local hasta = if porX then NZ else NX
		for linea = 0, lineas - 1 do
			local vecina = linea + dx + dz
			if vecina < 0 or vecina >= lineas then
				continue -- el borde de la selva da a los acantilados: nadie lo ve
			end
			local desde: number, de: number, a: number, playa = 0, 0, 0, false
			for p = 0, hasta do
				local alto: number, bajo: number, arena = 0, 0, false
				if p < hasta then
					local k = if porX then linea else p
					local i = if porX then p else linea
					alto = escalon(k, i)
					bajo = escalon(k + dx, i + dz)
					-- de arena, la tierra baja al agua en rampa
					arena = bajo < 0 and alto == 0 and Relieve.letra(X0 + (k + 0.5) * LADO, Z0 + (i + 0.5) * LADO) == "a"
				end
				if alto > bajo and de > a and alto == de and bajo == a and arena == playa then
					continue -- sigue el mismo tramo
				end
				if de > a then
					-- ¿la esquina sale o entra en cada punta? Sale si ahí se acaba lo alto: hay que alargarse para que no quede un hueco
					local function sale(q: number): number
						local falta = if de - a > 1 then 1.1 else 0.6
						return if escalon(if porX then linea else q, if porX then q else linea) < de then falta else 0
					end
					local fin, inicio = sale(p), sale(desde - 1)
					local medio = (desde + p) / 2 * LADO
					local borde = (linea + (if dx + dz > 0 then 1 else 0)) * LADO
					table.insert(lista, {
						pie = mira + V(X0 + (if porX then borde else medio), a * SUBE + PISO + d * 0.012, Z0 + (if porX then medio else borde)),
						largo = (p - desde) * LADO, sube = de - a, mas = if haciaMas then fin else inicio, menos = if haciaMas then inicio else fin,
						suerte = desde * 7 + linea * 13 + d, playa = playa,
					})
				end
				desde, playa = p, arena
				de = alto
				a = bajo
			end
		end
	end
	return lista
end
local TIERRA, ROCA = { "TaludA", "TaludB", "TaludC" }, { "TaludRocaA", "TaludRocaB" }
local ARENA = Color3.fromRGB(236, 208, 148)
local function orillas(poner: Poner, luego: Luego)
	for _, t in tramos() do
		luego(function()
			if t.playa then
				-- lo alto de la cuña mira a +Z, contra la tierra
				local w = t.largo + t.mas + t.menos
				bloque("WedgePart", "Playa", V(w, SUBE, 3), t.pie * CFrame.new((t.mas - t.menos) / 2, SUBE / 2, -1.5), ARENA, Enum.Material.Ground).Parent = carpeta
				return
			end
			local estira = (t.largo + t.mas + t.menos) / t.largo
			local roca = t.sube > 1
			local alto = if roca then t.sube / 2 else t.sube
			local x, n, queda = -t.largo / 2 - t.menos, t.suerte, t.largo
			while queda > 0.1 do
				local ancho = math.min(8, queda)
				local w = ancho * estira
				local cual = if ancho < 8 then (if roca then "TaludRocaC" else "TaludD") elseif roca then ROCA[n % 2 + 1] else TIERRA[n % 3 + 1]
				poner(cual, t.pie * CFrame.new(x + w / 2, 0, 0), V(estira, alto, 1), nil, nil, true)
				x, n, queda = x + w, n + 1, queda - ancho
			end
		end)
	end
end

-- ===== Plantas y senderos =====
local DE_PLANTAS: { [string]: boolean } = { MataA = true, MataB = true, Helecho = true } -- las demás vienen en el juego Selva
local pisados: { [number]: boolean } = {} -- por donde pasa un sendero no crece el pasto
for _, h in Relieve.Huellas do
	local g = math.rad(h[3])
	for s = -4, 4, 2 do
		local x, z = h[1] + math.cos(g) * s, h[2] - math.sin(g) * s
		pisados[((z - Z0) // 2) * 1000 + (x - X0) // 2] = true
	end
end
-- ¿Ahí crece pasto? nil: ahí no es la selva.
function Selva.pasto(x: number, z: number): boolean?
	local letra = Relieve.letra(x, z)
	if not letra then
		return nil
	end
	if Relieve.piso(x, z) ~= math.max(0, Relieve.nivel(x, z)) * SUBE then
		return false -- es un puente
	end
	return (letra == "f" or tonumber(letra) ~= nil) and not pisados[((z - Z0) // 2) * 1000 + (x - X0) // 2]
end
local function plantas(kit: string, poner: Poner, luego: Luego)
	for _, m in Relieve.Matas do
		if m.que == "TroncoCaido" or (DE_PLANTAS[m.que] or false) ~= (kit == "Plantas") then
			continue -- el tronco choca: lo pone el servidor
		end
		luego(function()
			local y = if m.que == "Nenufar" then Relieve.AGUA + 0.05 elseif m.que == "PiedraRio" then Relieve.AGUA - 0.9 else Relieve.piso(m.x, m.z) + PISO
			local alta = m.que == "Platanera" or m.que == "Bambu" -- sólo las altas hacen sombra
			Selva.copa(m.que, poner(m.que, CFrame.new(m.x, y, m.z) * CFrame.Angles(0, math.rad(m.giro), 0), UNO * m.talla, nil, nil, not alta))
		end)
	end
end
local function senderos(poner: Poner, luego: Luego)
	for _, h in Relieve.Huellas do
		luego(function()
			poner("Huella", CFrame.new(h[1], Relieve.piso(h[1], h[2]) - 0.1, h[2]) * CFrame.Angles(0, math.rad(h[3]), 0), UNO, nil, nil, true)
		end)
	end
end

-- ===== El río y su cascada =====
-- Están pintados enteros, cuadrito por cuadrito, en cuatro cuadros que se turnan (`modelos/rio.py`): así corre el agua en los juegos de
-- pixel art, y siempre hacia donde va el cauce.
type Corriente = { cuadros: { { BasePart } }, ritmo: number, reloj: number, va: number }
local corrientes: { Corriente } = {}
local function correr(poner: Poner, que: string, cf: CFrame, ritmo: number): boolean
	local cuadros = {}
	for i = 1, 4 do
		local puestas = poner(que .. i, cf, UNO, nil, nil, true)
		if #puestas == 0 then
			return false
		end
		for _, p in puestas do
			p.Transparency = if i == 1 then 0 else 1
			if p:IsA("MeshPart") then
				p.RenderFidelity = Enum.RenderFidelity.Precise -- mide como media selva: visto de lejos, Roblox lo simplificaría y el agua se saldría de su cauce
			end
		end
		cuadros[i] = puestas
	end
	table.insert(corrientes, { cuadros = cuadros, ritmo = ritmo, reloj = 0, va = 1 })
	return true
end
local function rio(poner: Poner)
	if correr(poner, "Rio", CFrame.new(Relieve.RIO.x, Relieve.AGUA + 0.04, Relieve.RIO.z), 0.2) then
		local lomas = workspace:FindFirstChild("Lomas")
		local lisa = lomas and lomas:FindFirstChild("Agua")
		if lisa and lisa:IsA("BasePart") then
			lisa.Transparency = 1 -- la de repuesto, sin dibujo
		end
	end
	local C = Relieve.CASCADA
	if not correr(poner, "Cascada", CFrame.new(C.X, Relieve.AGUA, C.Z), 0.1) then
		return
	end
	local largo = X0 + NX * LADO - C.X -- lo que mide el canal, hasta el acantilado
	local canal = bloque("Part", "Canal", V(largo, 0.4, 3.3), CFrame.new(C.X + largo / 2 + 1, C.Y + 0.6, C.Z), Color3.fromRGB(46, 150, 154), Enum.Material.SmoothPlastic)
	canal.Parent = carpeta
	local id, mia = Canciones.de("Cascada")
	if id and mia then
		local a = Instance.new("Attachment")
		a.Position = V(-largo / 2 - 3, 6 - C.Y, 0)
		a.Parent = canal
		local s = Instance.new("Sound")
		s.Name = "Cascada"
		s.SoundId, s.Looped, s.Volume = id, true, 0.32
		s.RollOffMinDistance, s.RollOffMaxDistance = 16, 130
		s.Parent = a
		s:Play()
	end
end
local function mover(dt: number)
	for _, c in corrientes do
		c.reloj += dt
		if c.reloj >= c.ritmo then
			c.reloj %= c.ritmo
			local sigue = c.va % 4 + 1
			for _, p in c.cuadros[sigue] do
				p.Transparency = 0
			end
			for _, p in c.cuadros[c.va] do
				p.Transparency = 1
			end
			c.va = sigue
		end
	end
end

-- Tus pasos en el agua: salpican y se oyen.
local vado: { p: BasePart, gotas: ParticleEmitter, s: Sound }? = nil
local function mojar(r: BasePart?, dt: number)
	local moja = false
	if r then
		local vel = r.AssemblyLinearVelocity
		moja = Relieve.agua(r.Position.X, r.Position.Z) and r.Position.Y < Relieve.AGUA + 3.6 and vel.X * vel.X + vel.Z * vel.Z > 9
	end
	local x = vado
	if moja and r then
		if not x then
			local p = bloque("Part", "Vado", V(1.6, 0.1, 1.6), CFrame.new(), ESPUMA, Enum.Material.SmoothPlastic)
			p.Transparency = 1
			local e = Instance.new("ParticleEmitter")
			Imagenes.poner(e, "FxSalpica")
			e.Color = ColorSequence.new(ESPUMA)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 3) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.3, 0.45), NumberRange.new(1, 3), 9
			e.SpreadAngle = Vector2.new(40, 40)
			e.LightInfluence, e.LightEmission = 0.7, 0.2
			e.Parent = p
			local s = Instance.new("Sound")
			s.SoundId, s.Looped, s.Volume = Dibujo.ruido("vado"), true, 0
			s.RollOffMaxDistance = 80
			s.Parent = p
			p.Parent = carpeta
			x = { p = p, gotas = e, s = s }
			vado = x
		end
		if x then
			x.p.CFrame = CFrame.new(r.Position.X, Relieve.AGUA + 0.3, r.Position.Z)
		end
	end
	if x then
		x.gotas.Enabled = moja
		local meta = if moja then 0.4 else 0
		if x.s.Volume ~= meta then
			x.s.Volume = if meta > x.s.Volume then math.min(meta, x.s.Volume + dt * 3) else math.max(meta, x.s.Volume - dt * 1.6)
		end
		if (x.s.Volume > 0) ~= x.s.Playing then
			x.s.Playing = x.s.Volume > 0
		end
	end
end

-- ===== Pájaros ===== : de rato en rato canta uno, en un árbol que tengas cerca.
local azar = Random.new()
local canta = 8
local function pajaros(r: BasePart?, dt: number)
	canta -= dt
	if canta > 0 then
		return
	end
	canta = azar:NextNumber(9, 24)
	if not r or not Relieve.letra(r.Position.X, r.Position.Z) then
		return
	end
	local a = Relieve.Arboles[azar:NextInteger(1, #Relieve.Arboles)]
	for _ = 1, 12 do
		local lejos = (V(a.x, r.Position.Y, a.z) - r.Position).Magnitude
		if lejos > 25 and lejos < 95 then
			Dibujo.sonido("ave" .. azar:NextInteger(1, 5), V(a.x, Relieve.piso(a.x, a.z) + 16, a.z), azar:NextNumber(0.92, 1.1))
			return
		end
		a = Relieve.Arboles[azar:NextInteger(1, #Relieve.Arboles)]
	end
end

-- ===== Copas que no estorban =====
-- Si las hojas quedan entre la cámara y tú, se vuelven casi transparentes hasta que dejan de taparte.
local FOLLAJE: { [string]: number } = { ArbolA = 0.42, ArbolB = 0.45, ArbolC = 0.35, Palmera = 0.6, Platanera = 0.3, Bambu = 0, MataB = 0 } -- desde qué parte de su alto
type Copa = { p: BasePart, centro: Vector3, radio: number, medio: number, velo: number }
local copas: { Copa } = {}
function Selva.copa(que: string, partes: { BasePart })
	local desde = FOLLAJE[que]
	for _, p in if desde then partes else {} do
		local alto = p.Size.Y
		table.insert(copas, { p = p, centro = p.Position + V(0, alto * (desde :: number) / 2, 0), radio = math.max(p.Size.X, p.Size.Z) / 2, medio = alto * (1 - (desde :: number)) / 2, velo = 0 })
	end
end
local mirado = 0
local function despejar(r: BasePart?, dt: number)
	mirado += dt
	if mirado < 0.08 then
		return
	end
	local paso = math.min(1, mirado * 7)
	mirado = 0
	local cam = workspace.CurrentCamera
	if not cam or not r then
		return
	end
	local ojo = cam.CFrame.Position
	local va = r.Position + V(0, 1.5, 0) - ojo
	local largo = math.max(0.01, va:Dot(va))
	for _, x in copas do
		local meta = 0
		local lejos = x.centro - ojo
		if math.abs(lejos.X) < x.radio + 26 and math.abs(lejos.Z) < x.radio + 26 then
			-- el punto de la línea cámara–tú que más se le acerca
			local p = ojo + va * math.clamp(lejos:Dot(va) / largo, 0, 1) - x.centro
			if math.abs(p.Y) < x.medio + 1.5 and p.X * p.X + p.Z * p.Z < (x.radio * 0.95) ^ 2 then
				meta = 0.82
			end
		end
		if x.velo ~= meta then
			x.velo = if math.abs(x.velo - meta) < 0.03 then meta else x.velo + (meta - x.velo) * paso
			x.p.LocalTransparencyModifier = x.velo
		end
	end
end

-- Pone lo que sale de ese juego de piezas. `donde`: la carpeta del paisaje.
function Selva.vestir(kit: string, donde: Instance, poner: Poner, luego: Luego)
	carpeta = donde
	if kit == "Rio" then
		luego(function()
			rio(poner)
		end)
	elseif kit == "Selva" then
		orillas(poner, luego)
		senderos(poner, luego)
		plantas(kit, poner, luego)
	elseif kit == "Plantas" then
		plantas(kit, poner, luego)
	end
end
function Selva.iniciar()
	RunService.Heartbeat:Connect(function(dt)
		local c = Players.LocalPlayer.Character
		local x = c and c:FindFirstChild("HumanoidRootPart")
		local r = if x and x:IsA("BasePart") and x.Position == x.Position then x else nil
		mover(dt)
		despejar(r, dt)
		mojar(r, dt)
		pajaros(r, dt)
	end)
end

return Selva
