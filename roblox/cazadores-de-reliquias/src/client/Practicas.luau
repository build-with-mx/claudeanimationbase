--!strict
-- El patio de práctica en esta pantalla: los muñecos se mecen cuando les pegan y el tablero lleva tu cuenta (la hace server/Practica).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Terreno = require(script.Parent:WaitForChild("Terreno"))

local Practicas = {}
local V, UNO = Vector3.new, Vector3.one
-- Se mece como un resorte alrededor de su pie: `duro` lo endereza y `frena` lo calma.
type Mece = { partes: { BasePart }, bases: { CFrame }, pie: CFrame, centro: Vector3, duro: number, frena: number, a: Vector3, v: Vector3 }
local mecen: { Mece } = {}

local function lugar(x: number, z: number, giro: number): CFrame
	return CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
end
function Practicas.vestir(poner: Terreno.Poner, luego: Terreno.Luego, ocultar: (BasePart) -> ())
	for _, q in Aldea.Practica do
		luego(function()
			local cf = lugar(q.x, q.z, q.giro)
			local pie = if q.que == "Muneco" then cf * CFrame.new(0, 1.4, 0) else cf
			local partes: { BasePart }
			if q.que == "Muneco" then
				poner("MunecoPie", cf, UNO)
				partes = poner("MunecoCuerpo", pie, UNO)
			else
				partes = poner("Diana", cf, UNO)
			end
			local bases = {}
			for i, p in partes do
				bases[i] = pie:ToObjectSpace(p.CFrame)
			end
			table.insert(mecen, { partes = partes, bases = bases, pie = pie, centro = V(q.x, q.alto, q.z), duro = if q.que == "Muneco" then 70 else 170, frena = 4.2, a = Vector3.zero, v = Vector3.zero })
			local grupo = workspace:FindFirstChild("Practica")
			local b = grupo and grupo:FindFirstChild(q.id)
			if #partes > 0 and b and b:IsA("BasePart") then
				ocultar(b)
			end
		end, q.x, q.z)
	end
end

-- Alguien le pegó a algo ahí: si es un muñeco, se va hacia atrás y regresa. Contesta si lo era.
function Practicas.golpe(p: Vector3): boolean
	local era = false
	for _, m in mecen do
		local d = m.centro - p
		if d.X * d.X + d.Z * d.Z < 9 then
			era = true
			local c = Players.LocalPlayer.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local de = if r and r:IsA("BasePart") then m.centro - r.Position else V(0, 0, 1)
			local plano = V(de.X, 0, de.Z)
			local va = m.pie:VectorToObjectSpace(if plano.Magnitude > 0.1 then plano.Unit else V(0, 0, 1))
			local fuerza = if m.duro > 100 then 1.1 else 3.4
			m.v = (m.v + V(va.Z, Dibujo.azar:NextNumber(-0.5, 0.5), -va.X) * fuerza)
			if m.v.Magnitude > fuerza * 1.5 then -- con muchos golpes juntos no da la vuelta
				m.v = m.v.Unit * fuerza * 1.5
			end
		end
	end
	return era
end
local function mecer(dt: number)
	local paso = math.min(dt, 0.04)
	for _, m in mecen do
		if m.v.Magnitude + m.a.Magnitude * 8 > 0.02 then
			m.v += (m.a * -m.duro - m.v * m.frena) * paso
			m.a += m.v * paso
			local cf = m.pie * CFrame.Angles(m.a.X, m.a.Y, m.a.Z)
			for i, p in m.partes do
				p.CFrame = cf * m.bases[i]
			end
		end
	end
end

-- ===== El tablero =====
local ANCHO, ALTO = 370, 480 -- el pergamino, a 50 por stud
local grande: TextLabel?, unidad: TextLabel?, renglones = nil, nil, {} :: { TextLabel }
local mejor = 0
local function miles(n: number): string -- 12345 → 12,345
	local t = tostring(math.floor(n + 0.5))
	local r = string.gsub(string.reverse(t), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(r), "^,", ""))
end
local function numero(l: TextLabel, t: string, ancho: number, tope: number, y: number)
	local em = math.min(tope, ancho / math.max(1, #t))
	l.Text = t
	Letra.fija(l, em * 1.75)
	l.Position = UDim2.fromOffset(0, y - em * 0.11)
end
local function escribir(segundo: number, fuerte: number, total: number)
	local g, u = grande, unidad
	if not g or not u then
		return
	end
	mejor = math.max(mejor, segundo)
	numero(g, miles(segundo), ANCHO - 40, 57, 92)
	Idioma.pon(u, "de daño por segundo")
	for i, t in { `Golpe más fuerte: {miles(fuerte)}`, `En total: {miles(total)}`, `Tu mejor marca: {miles(mejor)}` } do
		Idioma.pon(renglones[i], t)
	end
end
local function tablero(donde: Instance)
	local t = Aldea.TableroPractica
	local p = Instance.new("Part")
	p.Name = "Cuenta"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size = 1, V(ANCHO / 50, ALTO / 50, 0.05)
	p.CFrame = lugar(t.x, t.z, t.giro) * CFrame.new(-0.06, 7.31, -0.42)
	local gui = Instance.new("SurfaceGui")
	Idioma.propio(gui)
	gui.Name = "Cuadro"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	gui.LightInfluence, gui.MaxDistance = 1, 120
	local function tinta(l: TextLabel, tam: number, parte: boolean?): TextLabel
		l.TextScaled, l.TextWrapped = false, parte == true
		Letra.fija(l, tam)
		l.TextColor3, l.TextStrokeTransparency = Piezas.TINTA, 1
		return l
	end
	local rotulo = tinta(Piezas.arcade(gui, "Tu fuerza", 35, UDim2.fromOffset(ANCHO, 56), UDim2.fromOffset(0, 16)), 61)
	rotulo.TextColor3 = Color3.fromRGB(150, 52, 40)
	Piezas.marco(gui, UDim2.fromOffset(ANCHO - 60, 6), UDim2.fromOffset(30, 82), Piezas.TINTA)
	local g = tinta(Piezas.arcade(gui, "", 64, UDim2.fromOffset(ANCHO, 140), UDim2.fromOffset(0, 92)), 100) -- 100 es lo más que deja Roblox
	g.Name = "Segundo"
	local u = tinta(Piezas.texto(gui, "Pégale a un muñeco y aquí sale cuánto daño haces", UDim2.fromOffset(ANCHO - 40, 110), UDim2.fromOffset(20, 206)), 54, true)
	u.Name = "Unidad"
	for i = 1, 3 do
		renglones[i] = tinta(Piezas.texto(gui, "", UDim2.fromOffset(ANCHO - 30, 50), UDim2.fromOffset(15, 322 + (i - 1) * 50)), 44)
	end
	grande, unidad = g, u
	gui.Parent = p
	p.Parent = donde
end
-- Lo que manda el servidor: daño por segundo, el golpe más fuerte y lo que llevas.
function Practicas.cuenta(d: { segundo: number, fuerte: number, total: number })
	escribir(d.segundo, d.fuerte, d.total)
end

function Practicas.iniciar(donde: Instance)
	tablero(donde)
	RunService.Heartbeat:Connect(mecer)
end

return Practicas
