--!strict
-- Los sellos del Dios Olvidado: el emblema de cada uno de los otros ocho jefes. En su puerta, al oeste del refugio, se enciende el del que
-- vayas venciendo (y el de su estela, en el camino que lleva ahí), y con los ocho el disco rueda a un lado. En su plaza, los mismos emblemas
-- están en ocho pedestales: se prende el del jefe cuyo ataque él está recordando (efecto «sello»). Cada pantalla ve los suyos; quién cruza lo
-- revisa el servidor (Viajes).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))

type Poner = (nombre: string, cf: CFrame, escala: Vector3, luz: Color3?, tinte: Color3?, sinSombra: boolean?) -> { BasePart }
type Sello = { emblema: { BasePart }, aro: Part, foco: PointLight, brillo: number, apagado: Color3, encendido: boolean? }

local Sellos = {}
Sellos.alEncender = nil :: ((jefe: string, cuantos: number) -> ())? -- acabas de ganarte uno
-- Cubitos y polvo los pone el arranque (Cliente): Pixel no se puede pedir desde aquí, porque él acaba pidiendo este archivo.
Sellos.alPrender = nil :: ((donde: Vector3, tono: string) -> ())? -- un pedestal se enciende
Sellos.alRodar = nil :: ((donde: Vector3) -> ())? -- el disco va rodando
local yo = Players.LocalPlayer
local V, UNO = Vector3.new, Vector3.one
local APAGADO, PRENDIDO = Color3.fromRGB(92, 96, 116), Color3.new(1, 1, 1)

-- Un emblema con su marco de luz. `sale`: qué tan al frente queda el marco, para que no se meta en la piedra. `apagado`: su color mientras no brilla.
local function nuevo(poner: Poner, cf: CFrame, i: number, sale: number, brillo: number, talla: number?, apagado: Color3?): Sello
	local d, k, tinte = Config.Sellos[i], talla or 1, apagado or APAGADO
	local emblema = poner("Emblema" .. string.sub(d.jefe, 5), cf, UNO * k, nil, tinte, true)
	local aro = Instance.new("Part")
	aro.Name = "AroSello"
	aro.Anchored, aro.CanCollide, aro.CanQuery, aro.CanTouch, aro.CastShadow = true, false, false, false, false
	aro.Material, aro.Color, aro.Transparency = Enum.Material.Neon, d.color, 1
	aro.Size = V(5 * k, 5 * k, 0.1)
	aro.CFrame = cf * CFrame.new(0, 0, -sale)
	local foco = Instance.new("PointLight")
	foco.Color, foco.Range, foco.Brightness = d.color, 14, 0
	foco.Parent = aro
	aro.Parent = if emblema[1] then emblema[1].Parent else workspace
	return { emblema = emblema, aro = aro, foco = foco, brillo = brillo, apagado = tinte, encendido = nil }
end
local function encender(s: Sello, si: boolean, t: number)
	if s.encendido == si then
		return
	end
	s.encendido = si
	for _, p in s.emblema do
		local piel = p:FindFirstChildWhichIsA("SurfaceAppearance")
		if piel then
			piel.Color = if si then PRENDIDO else s.apagado
		end
	end
	local claro, fuerza = if si then 0 else 1, if si then s.brillo else 0
	if t > 0 and s.aro:IsDescendantOf(workspace) then
		TweenService:Create(s.aro, TweenInfo.new(t, Enum.EasingStyle.Quad), { Transparency = claro }):Play()
		TweenService:Create(s.foco, TweenInfo.new(t, Enum.EasingStyle.Quad), { Brightness = fuerza }):Play()
	else
		s.aro.Transparency, s.foco.Brightness = claro, fuerza
	end
end
local function cerca(p: Vector3): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - p).Magnitude < 130
end

-- ===== Los pedestales =====
local pedestales: { [string]: { s: Sello, tono: string, hasta: number } } = {}
function Sellos.pedestal(poner: Poner, cf: CFrame, i: number)
	poner("Pedestal", cf, UNO)
	local s, d = nuevo(poner, cf * CFrame.new(0, 4.5, -2.75), i, 0.31, 1.6), Config.Sellos[i]
	encender(s, false, 0)
	pedestales[d.jefe] = { s = s, tono = d.tono, hasta = 0 }
end
-- Él está recordando a ese jefe: su emblema queda prendido `dura` segundos. `dura` 0: se apaga ya.
function Sellos.prender(jefe: string, dura: number)
	local p = pedestales[jefe]
	if not p then
		return
	end
	p.hasta = os.clock() + dura
	encender(p.s, dura > 0, if dura > 0 then 0.18 else 0.5)
	if dura > 0 then
		local donde, salta = p.s.aro.Position, Sellos.alPrender
		if salta and cerca(donde) then
			salta(donde, p.tono)
		end
		task.delay(dura, function()
			if os.clock() >= p.hasta - 0.02 then
				encender(p.s, false, 0.5)
			end
		end)
	end
end
function Sellos.apagar()
	for jefe in pedestales do
		Sellos.prender(jefe, 0)
	end
end

-- ===== Las estelas del camino a la puerta ===== : cada una con el emblema de su jefe tallado en la piedra, que se queda prendido cuando lo vences.
local TALLADO = Color3.fromRGB(158, 142, 116)
local ESTELA = CFrame.new(0.25, -0.25, 0) * CFrame.Angles(math.rad(3), 0, math.rad(-5)) * CFrame.new(0, 10, -0.72) -- la losa está ladeada; su marco, hundido
local estelas: { [number]: Sello } = {}
function Sellos.estela(poner: Poner, cf: CFrame, i: number)
	local s = nuevo(poner, cf * ESTELA, i, 0.24, 1.3, 0.78, TALLADO)
	encender(s, Config.sello(yo, Config.Sellos[i].jefe), 0)
	estelas[i] = s
end

-- ===== La puerta ===== : el disco rueda por su canal; todo lo que lleva encima gira con él.
local RUEDA, TARDA, RADIO = 20, 2.8, 14
type Puerta = { centro: CFrame, partes: { BasePart }, bases: { CFrame }, sellos: { Sello }, va: number, abierta: boolean?, cielo: Part? }
local puerta: Puerta? = nil

local function acomodar(p: Puerta)
	local d = p.va * RUEDA
	local cf = p.centro * CFrame.new(d, 0, 0) * CFrame.Angles(0, 0, -d / RADIO)
	for i, x in p.partes do
		x.CFrame = cf * p.bases[i]
	end
end
-- Lo que se ve por el hueco: el cielo de allá.
local function asomar(p: Puerta, si: boolean)
	local id = Imagenes.de("CieloAtrio_Ft")
	local c = p.cielo
	if si and not c and id then
		local n = Instance.new("Part")
		n.Name = "CieloDeLaPuerta"
		n.Anchored, n.CanCollide, n.CanQuery, n.CanTouch, n.CastShadow = true, false, false, false, false
		n.Material, n.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(150, 190, 226)
		n.Size = V(26, 26, 0.4)
		n.CFrame = p.centro * CFrame.new(0, 0.5, 3.5) -- dentro del grueso del muro: por fuera del hueco no se asoma
		for _, cara in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.LightInfluence, gui.Brightness = cara, 0, 1.15
			gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 10
			local dibujo = Instance.new("ImageLabel")
			dibujo.BackgroundTransparency, dibujo.Size, dibujo.Image = 1, UDim2.fromScale(1, 1), id
			dibujo.ResampleMode = Enum.ResamplerMode.Pixelated
			dibujo.Parent = gui
			gui.Parent = n
		end
		local luz = Instance.new("PointLight")
		luz.Color, luz.Range, luz.Brightness = Color3.fromRGB(255, 233, 180), 26, 1.2
		luz.Parent = n
		p.cielo, c = n, n
	end
	if c then
		c.Parent = if si then (if p.partes[1] then p.partes[1].Parent else workspace) else nil
	end
end
-- El bloque del servidor que hace de disco: sólo se quita en esta pantalla.
local function estorba(si: boolean)
	local mapa = workspace:FindFirstChild("Mapa")
	local bloque = mapa and mapa:FindFirstChild("DiscoSellos")
	if bloque and bloque:IsA("BasePart") then
		bloque.CanCollide, bloque.CanQuery = si, si
		if not puerta then -- sus piezas no han llegado: se ve el bloque
			bloque.Transparency = if si then 0 else 1
		end
	end
end

local cuantos: number? = nil
local antes: { [string]: number } = {}
local viaje = 0
local function revisar()
	local n = 0
	local suya = puerta
	for i, d in Config.Sellos do
		local suyo = Config.sello(yo, d.jefe)
		n += if suyo then 1 else 0
		if suya then
			encender(suya.sellos[i], suyo, if cuantos and cerca(suya.centro.Position) then 0.6 else 0)
		end
		if estelas[i] then
			encender(estelas[i], suyo, 0.6)
		end
	end
	for _, d in Config.Sellos do
		local vez = yo:GetAttribute("Vencido" .. d.jefe)
		if type(vez) == "number" then
			local avisa = Sellos.alEncender
			if avisa and antes[d.jefe] == 0 and vez > 0 then
				avisa(d.jefe, n)
			end
			antes[d.jefe] = vez
		end
	end
	cuantos = n
	local abre = n == #Config.Sellos
	estorba(not abre)
	local p = puerta
	if not p or p.abierta == abre then
		return
	end
	local primera = p.abierta == nil
	p.abierta = abre
	viaje += 1
	local este, de, a = viaje, p.va, if abre then 1 else 0
	if abre then
		asomar(p, true)
	end
	if primera or not cerca(p.centro.Position) then
		p.va = a
		acomodar(p)
		asomar(p, abre)
		return
	end
	local pie = p.centro.Position - V(0, RADIO - 0.5, 0)
	Dibujo.sonido("losas", pie, 1, 1)
	Dibujo.sacudir(0.5, pie)
	local t, polvo = 0, 0
	local cuadro: RBXScriptConnection
	cuadro = RunService.Heartbeat:Connect(function(dt)
		if este ~= viaje then
			cuadro:Disconnect()
			return
		end
		t = math.min(t + dt, TARDA)
		local f = t / TARDA
		p.va = de + (a - de) * f * f * (3 - 2 * f)
		acomodar(p)
		polvo += dt
		if polvo > 0.16 then
			polvo = 0
			local rueda = Sellos.alRodar
			if rueda then
				rueda(pie + p.centro.RightVector * p.va * RUEDA)
			end
		end
		if t >= TARDA then
			cuadro:Disconnect()
			asomar(p, abre)
			Dibujo.sonido("losa", pie, 0.8, 1)
			Dibujo.sacudir(0.8, pie)
		end
	end)
end
-- `cf`: el centro del disco cuando está cerrado.
function Sellos.puerta(poner: Poner, cf: CFrame)
	local partes = poner("DiscoSellos", cf, UNO)
	local sellos = {}
	for i = 1, #Config.Sellos do
		local a = math.rad((i - 1) * 45) -- desde arriba, hacia +X
		local r = if i % 2 == 0 then 6.75 * math.sqrt(2) else 9.5
		local s = nuevo(poner, cf * CFrame.new(math.sin(a) * r, math.cos(a) * r, -1), i, 0.56, 1.3)
		sellos[i] = s
		table.move(s.emblema, 1, #s.emblema, #partes + 1, partes)
		table.insert(partes, s.aro)
	end
	local bases = {}
	for i, x in partes do
		bases[i] = cf:ToObjectSpace(x.CFrame)
	end
	puerta = { centro = cf, partes = partes, bases = bases, sellos = sellos, va = 0, abierta = nil, cielo = nil }
	revisar()
end
-- ¿Ya puede cruzar? Sólo entonces vale la pena ir trayendo la plaza y su cielo (Paisaje).
function Sellos.abierta(): boolean
	return cuantos == #Config.Sellos
end

for _, d in Config.Sellos do
	yo:GetAttributeChangedSignal("Vencido" .. d.jefe):Connect(revisar)
end
yo:GetAttributeChangedSignal("Prueba"):Connect(revisar)
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa", 60)
	if mapa and mapa:WaitForChild("DiscoSellos", 60) then
		revisar()
	end
end)

return Sellos
