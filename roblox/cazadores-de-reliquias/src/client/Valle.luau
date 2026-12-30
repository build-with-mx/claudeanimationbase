--!strict
-- Lo que se ve del valle nevado: la orilla de cada escalón, las pisadas de los senderos, las matas y, al fondo, el coloso que duerme de pie
-- adentro del hielo. Respira: su pecho sube y baja, la cabeza se le mece y, cada tanto, entreabre los ojos y el valle entero retumba. Los
-- bloques que chocan los levanta el servidor (EscenarioNieve); dónde va cada cosa lo dice Compartido/Relieve. Lo usa Paisaje.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Relieve = require(Compartido:WaitForChild("Relieve"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Terreno = require(script.Parent:WaitForChild("Terreno"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Valle = {}
local V = Vector3.new
local UNO = Vector3.one
local TIERRA = Relieve.Nieve

local ORILLAS: Terreno.Orillas = {
	tierra = { "OrillaNieveA", "OrillaNieveB", "OrillaNieveC" }, tierraChica = "OrillaNieveD", roca = { "PenaNieveA", "PenaNieveB" }, rocaChica = "PenaNieveC", obra = "",
}

-- Lo suelto: orillas, flecos, pisadas, matas y montones de nieve. `luego`: deja cada cosa para cuando haya tiempo.
function Valle.vestir(poner: Terreno.Poner, luego: (f: () -> ()) -> ())
	Dibujo.traerLejanos()
	local function va(f: () -> (), _x: number, _z: number)
		luego(f)
	end
	Terreno.orillas(TIERRA, ORILLAS, poner, va)
	Terreno.senderos(TIERRA, "HuellaNieve", poner, va)
	Terreno.flecos(TIERRA, "thg", { "FlecoNieveA", "FlecoNieveB" }, "FlecoNieveC", poner, va)
	for _, m in TIERRA.Matas do
		luego(function()
			poner(m.que, CFrame.new(m.x, Relieve.piso(m.x, m.z) + Terreno.PISO, m.z) * CFrame.Angles(0, math.rad(m.giro), 0), UNO * m.talla, nil, nil, true)
		end)
	end
end

-- ===== El coloso ===== : su bloque de hielo tiene un hueco, y él está adentro, detrás de una cara de hielo por la que se transparenta.
local VIDRIO = 0.8 -- qué tan transparente es esa cara
local APAGADO, DESPIERTO = Color3.fromRGB(176, 128, 78), Color3.fromRGB(255, 206, 104) -- sus ojos: dormido, dos rendijas
local CADA, MIRA = 13, 3.4 -- segundos entre una mirada y otra, y cuánto dura
local ALIENTO = 6.5 -- lo que tarda en respirar
type Miembro = { p: BasePart, base: CFrame, sube: number, atras: number, cabecea: number }
local miembros: { Miembro } = {}
local ojos: { BasePart }, pecho: { BasePart } = {}, {}
local lampara: PointLight? = nil
local aqui = CFrame.new()
local cuello = V(0, 42, -16.5) -- donde se le dobla la cabeza
function Valle.coloso(poner: Terreno.Poner, cf: CFrame)
	aqui = cf
	table.clear(miembros)
	table.clear(ojos)
	table.clear(pecho)
	poner("ColosoHielo", cf, UNO)
	poner("ColosoPiernas", cf, UNO, nil, nil, true)
	for _, d in { { "ColosoTorso", 0.6, 0.35, 0 }, { "ColosoBrazoD", 0.45, 0.2, 0 }, { "ColosoBrazoI", 0.45, 0.2, 0 }, { "ColosoCabeza", 0.6, 0.35, 2.4 } } :: { { any } } do
		for _, p in poner(d[1], cf, UNO, nil, nil, true) do
			table.insert(miembros, { p = p, base = cf:ToObjectSpace(p.CFrame), sube = d[2], atras = d[3], cabecea = d[4] })
			if p.Material == Enum.Material.Neon then
				table.insert(if d[1] == "ColosoCabeza" then ojos else pecho, p)
			end
		end
	end
	for _, p in poner("ColosoVidrio", cf, UNO, nil, nil, true) do
		p.Transparency = VIDRIO
	end
	-- De noche y detrás del hielo no se vería: una luz azul que le da de frente, y otra, tibia, que se prende cuando mira. Las dos desde
	-- afuera del bloque: pegadas a él harían una mancha blanca.
	local cerca = miembros[1]
	local function luz(donde: Vector3, color: Color3, rango: number, brillo: number): PointLight
		local p = Instance.new("Part")
		p.Name = "LuzDeHielo"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
		p.Size, p.CFrame = UNO, cf * CFrame.new(donde)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, rango, brillo
		l.Parent = p
		p.Parent = if cerca then cerca.p.Parent else nil
		return l
	end
	luz(V(0, 32, -46), Color3.fromRGB(130, 190, 255), 60, 1.2)
	lampara = luz(V(0, 50, -42), DESPIERTO, 44, 0)
	for _, p in ojos do
		p.Color = APAGADO
	end
end
local reloj, sono = 0, false
-- Alguien acaba de llegar: abre los ojos. Contesta dónde tiene la cara (nil: todavía no llegan sus piezas).
function Valle.saluda(): Vector3?
	if #miembros == 0 then
		return nil
	end
	reloj = math.ceil(reloj / CADA) * CADA
	return aqui * V(0, 48, -25)
end
-- Lo que se oye: rachas de viento y, allá lejos, la manada.
local viento, manada = 1, 7 -- en cuántos segundos vuelven a oírse
local function ambiente(dt: number)
	viento -= dt
	manada -= dt
	if viento <= 0 then
		viento = Dibujo.azar:NextNumber(9, 16)
		Dibujo.sonido("viento", nil, Dibujo.azar:NextNumber(0.55, 0.8), 0.5)
	end
	if manada <= 0 then
		manada = Dibujo.azar:NextNumber(50, 90)
		Dibujo.sonido("manada", nil, Dibujo.azar:NextNumber(0.85, 1), 0.3)
	end
end
local function respirar(dt: number)
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if #miembros == 0 or not r or not r:IsA("BasePart") or not ((r.Position - aqui.Position).Magnitude < 320) then
		return
	end
	ambiente(dt)
	reloj += dt
	local k = 0.5 - 0.5 * math.cos(reloj / ALIENTO * math.pi * 2) -- 0 sin aire, 1 lleno
	for _, m in miembros do
		local va = CFrame.new(0, m.sube * k, -m.atras * k)
		if m.cabecea > 0 then -- la cabeza cuelga un poco más cuando suelta el aire
			va *= CFrame.new(cuello) * CFrame.Angles(math.rad(-m.cabecea * (1 - k)), 0, 0) * CFrame.new(-cuello)
		end
		m.p.CFrame = aqui * va * m.base
	end
	local t = reloj % CADA -- la mirada: abre despacio, se queda y se vuelve a dormir
	local abre = if t < MIRA then math.clamp(math.min(t / 0.9, (MIRA - t) / 1.3), 0, 1) else 0
	for _, p in ojos do
		p.Color = APAGADO:Lerp(DESPIERTO, abre)
	end
	local l = lampara
	if l then
		l.Brightness = 2.2 * abre
	end
	for _, p in pecho do
		p.Transparency = 0.45 - 0.45 * k
	end
	if t < MIRA and not sono then
		sono = true
		Dibujo.sonido("hondo", aqui * V(0, 40, -20), 0.5, 1)
	elseif t >= MIRA then
		sono = false
	end
end

function Valle.iniciar()
	RunService.Heartbeat:Connect(Gasto.de("adornos", respirar))
end

return Valle
