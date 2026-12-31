--!strict
-- Lo que se ve de la selva: la orilla de pasto de cada escalón, las plantas, los senderos, el río que corre, su cascada y los pájaros. Los
-- bloques que chocan los levanta el servidor (EscenarioSelva); dónde va cada cosa lo dice Compartido/Relieve. Lo usa Paisaje, que le presta
-- sus manos: `poner` una pieza y dejar algo para `luego`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Canciones = require(Compartido:WaitForChild("Canciones"))
local Despeje = require(script.Parent:WaitForChild("Despeje"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Terreno = require(script.Parent:WaitForChild("Terreno"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Selva = {}
local V = Vector3.new
local UNO = Vector3.one
export type Poner = Terreno.Poner
export type Luego = Terreno.Luego

local TIERRA = Relieve.Selva
local X0, Z0 = TIERRA.X0, TIERRA.Z0
local PISO = Terreno.PISO
local ESPUMA = Color3.fromRGB(214, 244, 236)
local carpeta: Instance = workspace

-- ===== Orillas ===== : el pasto que se asoma, la tierra y las raíces; si son dos escalones juntos, roca.
local ARENA = Color3.fromRGB(236, 208, 148)
local ORILLAS: Terreno.Orillas = {
	tierra = { "TaludA", "TaludB", "TaludC" }, tierraChica = "TaludD", roca = { "TaludRocaA", "TaludRocaB" }, rocaChica = "TaludRocaC", obra = "",
	playa = function(ancho, cf) -- lo alto de la cuña mira a +Z, contra la tierra
		Terreno.bloque("WedgePart", "Playa", V(ancho, Relieve.ESCALON, 3), cf * CFrame.new(0, Relieve.ESCALON / 2, -1.5), ARENA, Enum.Material.Ground).Parent = carpeta
	end,
}

-- ===== Plantas =====
local DE_PLANTAS: { [string]: boolean } = { MataA = true, MataB = true, Helecho = true } -- las demás vienen en el juego Selva
local pisados: { [number]: boolean } = {} -- por donde pasa un sendero no crece el pasto
for _, h in TIERRA.Huellas do
	local g = math.rad(h[3])
	for s = -4, 4, 2 do
		local x, z = h[1] + math.cos(g) * s, h[2] - math.sin(g) * s
		pisados[((z - Z0) // 2) * 1000 + (x - X0) // 2] = true
	end
end
-- ¿Ahí crece pasto? nil: ahí no hay terreno.
function Selva.pasto(x: number, z: number): boolean?
	local t = Relieve.en(x, z)
	if not t then
		return nil
	end
	if t ~= TIERRA or Relieve.piso(x, z) ~= math.max(0, Relieve.nivel(x, z)) * Relieve.ESCALON then
		return false -- es la zona roja, o un puente
	end
	local letra = Relieve.letra(x, z)
	return (letra == "f" or tonumber(letra) ~= nil) and not pisados[((z - Z0) // 2) * 1000 + (x - X0) // 2]
end
local function plantas(kit: string, poner: Poner, luego: Luego)
	for _, m in TIERRA.Matas do
		if m.que == "TroncoCaido" or (DE_PLANTAS[m.que] or false) ~= (kit == "Plantas") then
			continue -- el tronco choca: lo pone el servidor
		end
		luego(function()
			local y = if m.que == "Nenufar" then Relieve.AGUA + 0.05 elseif m.que == "PiedraRio" then Relieve.AGUA - 0.9 else Relieve.piso(m.x, m.z) + PISO
			local alta = m.que == "Platanera" or m.que == "Bambu" -- sólo las altas hacen sombra
			Despeje.hojas(m.que, poner(m.que, CFrame.new(m.x, y, m.z) * CFrame.Angles(0, math.rad(m.giro), 0), UNO * m.talla, nil, nil, not alta))
		end, m.x, m.z)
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
		end
		cuadros[i] = puestas
	end
	table.insert(corrientes, { cuadros = cuadros, ritmo = ritmo, reloj = 0, va = 1 })
	return true
end
-- El ruido del agua que cae.
local function ruido(padre: Instance, fuerza: number, cerca: number, lejos: number)
	local id, mia = Canciones.de("Cascada")
	if id and mia then
		local s = Instance.new("Sound")
		s.Name = "Cascada"
		s.SoundId, s.Looped, s.Volume = id, true, fuerza
		s.RollOffMinDistance, s.RollOffMaxDistance = cerca, lejos
		s.Parent = padre
		s:Play()
	end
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
	local largo = TIERRA.X1 - C.X -- lo que mide el canal, hasta el acantilado
	local canal = Terreno.bloque("Part", "Canal", V(largo, 0.4, 3.3), CFrame.new(C.X + largo / 2 + 1, C.Y + 0.6, C.Z), Color3.fromRGB(46, 150, 154), Enum.Material.SmoothPlastic)
	canal.Parent = carpeta
	local a = Instance.new("Attachment")
	a.Position = V(-largo / 2 - 3, 6 - C.Y, 0)
	a.Parent = canal
	ruido(a, 0.32, 16, 130)
	local mapa = workspace:FindFirstChild("Mapa")
	local gruta = mapa and mapa:FindFirstChild("CortinaGruta") -- la que esconde la cueva del barco: más chica, se oye al llegar a su laguna
	if gruta then
		ruido(gruta, 0.24, 9, 62)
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
local vado: Terreno.Vado? = nil
local function mojar(r: BasePart?, dt: number)
	local moja = Terreno.hundido(r, Relieve.agua)
	local x = vado
	if moja and not x then
		x = Terreno.vado(carpeta, "FxSalpica", ESPUMA, 0, "vado")
		vado = x
	end
	if x then
		Terreno.pisar(x, moja, r, 0.4, dt)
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
	if not r or Relieve.en(r.Position.X, r.Position.Z) ~= TIERRA then
		return
	end
	local a = TIERRA.Arboles[azar:NextInteger(1, #TIERRA.Arboles)]
	for _ = 1, 12 do
		local lejos = (V(a.x, r.Position.Y, a.z) - r.Position).Magnitude
		if lejos > 25 and lejos < 95 then
			Dibujo.sonido("ave" .. azar:NextInteger(1, 5), V(a.x, Relieve.piso(a.x, a.z) + 16, a.z), azar:NextNumber(0.92, 1.1))
			return
		end
		a = TIERRA.Arboles[azar:NextInteger(1, #TIERRA.Arboles)]
	end
end

-- Pone lo que sale de ese juego de piezas. `donde`: la carpeta del paisaje.
function Selva.vestir(kit: string, donde: Instance, poner: Poner, luego: Luego)
	carpeta = donde
	if kit == "Rio" then
		luego(function()
			rio(poner)
		end, Relieve.RIO.x, Relieve.RIO.z)
	elseif kit == "Selva" then
		Terreno.orillas(TIERRA, ORILLAS, poner, luego)
		Terreno.senderos(TIERRA, "Huella", poner, luego)
		plantas(kit, poner, luego)
	elseif kit == "Plantas" then
		plantas(kit, poner, luego)
	end
end
function Selva.iniciar()
	RunService.Heartbeat:Connect(Gasto.de("adornos", function(dt)
		local c = Players.LocalPlayer.Character
		local x = c and c:FindFirstChild("HumanoidRootPart")
		local r = if x and x:IsA("BasePart") and x.Position == x.Position then x else nil
		mover(dt)
		mojar(r, dt)
		pajaros(r, dt)
	end))
end

return Selva
