--!strict
-- Vistas en 3D dentro del menú: tu personaje con lo que lleva puesto, un arma sola, el cofre que se abre o una cría viva. Son copias dentro de
-- un ViewportFrame: se hacen al abrir y se destruyen al cerrar. Se mueven la cámara, la tapa del cofre y la cría.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Botin = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Botin"))
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Habilidades = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Habilidades"))
local Mascotas = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Mascotas"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Crias = require(script.Parent.Parent:WaitForChild("Crias"))
local Estola = require(script.Parent.Parent:WaitForChild("Estola"))
local Modelos = require(script.Parent.Parent:WaitForChild("Modelos"))
local Titere = require(script.Parent.Parent:WaitForChild("Titere"))

local yo = Players.LocalPlayer
local Vista3D = {}
Vista3D.copias = 0 -- cuántas vistas hay vivas (lo miran las pruebas)

export type Vista = { marco: ViewportFrame, girar: (grados: number) -> () }

-- Lo que no se dibuja en una vista (o no hace falta copiar).
local SOBRA = { "BaseScript", "Sound", "ParticleEmitter", "Light", "BillboardGui", "ForceField", "Trail", "Beam", "Highlight", "Fire", "Smoke", "Sparkles" }
local function limpiar(m: Instance)
	for _, x in m:GetDescendants() do
		local quitar = false
		for _, clase in SOBRA do
			quitar = quitar or x:IsA(clase)
		end
		if quitar then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored = true -- quieta, tal como estaba
		elseif x:IsA("Humanoid") then
			x.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
end

-- El marco, su mundo y una cámara que da vueltas alrededor de `centro` a esa distancia. El dedo, el ratón o la palanca derecha la giran.
-- `vuelta`: grados por segundo que gira sola; sin él, sólo se mece.
local function montar(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, modelo: Instance, centro: Vector3, lejos: number, alto: number, frente: number, vuelta: number?): Vista
	local v = Instance.new("ViewportFrame")
	v.Name = "Vista"
	v.BackgroundTransparency = 1
	v.Ambient = Color3.fromRGB(170, 170, 190)
	v.LightColor = Color3.fromRGB(255, 244, 220)
	v.LightDirection = Vector3.new(-0.6, -1, -0.8)
	Kit.lugar(v, x, y, w, h)
	local mundo = Instance.new("WorldModel")
	modelo.Parent = mundo
	mundo.Parent = v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = v
	v.CurrentCamera = cam
	v.Parent = padre
	Vista3D.copias += 1

	local giro, meta = 0, 0 -- lo que la giró el jugador (grados); se acerca suave
	local nace = os.clock()
	local function apuntar(ahora: number)
		local a = math.rad(frente + giro + (if vuelta then (ahora - nace) * vuelta else math.sin(ahora * 0.6) * 9)) -- se mece despacio
		local sube = math.sin(ahora * 1.7) * 0.035 -- y respira
		local ojo = centro + Vector3.new(math.sin(a) * lejos, alto + sube, math.cos(a) * lejos)
		cam.CFrame = CFrame.lookAt(ojo, centro + Vector3.new(0, sube, 0))
	end
	apuntar(os.clock())
	local palanca = 0
	l.cada(function(dt, ahora)
		meta += palanca * dt * 160
		giro += (meta - giro) * math.min(1, dt * 12)
		apuntar(ahora)
	end)
	-- Arrastrar con el dedo o el ratón.
	local toque: InputObject? = nil
	local desde = 0
	local zona = Kit.zona(padre, x, y, w, h)
	zona.Name = "Girar"
	zona.Selectable = false
	zona.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			toque, desde = i, i.Position.X
		end
	end)
	l.con(UserInputService.InputChanged:Connect(function(i)
		local t = toque
		if t and (i == t or (t.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
			meta -= (i.Position.X - desde) * 0.8
			desde = i.Position.X
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then
			palanca = if math.abs(i.Position.X) > 0.2 then -i.Position.X else 0
		end
	end))
	l.con(UserInputService.InputEnded:Connect(function(i)
		local t = toque
		if t and (i == t or i.UserInputType == t.UserInputType) then
			toque = nil
		end
	end))
	l.al(function()
		Vista3D.copias -= 1
		v:Destroy()
	end)
	return {
		marco = v,
		girar = function(grados: number)
			meta += grados
		end,
	}
end

-- Dónde poner la cámara para que quepa entero: el centro de la caja que lo envuelve y a qué distancia (campo de visión de 30°).
local function encuadre(piezas: { Instance }, w: number, h: number, holgura: number): (Vector3?, number)
	local desde, hasta = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, p in piezas do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local m = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local q = p.CFrame * Vector3.new(m.X * sx, m.Y * sy, m.Z * sz)
						for k, v in { q.X, q.Y, q.Z } do
							desde[k], hasta[k] = math.min(desde[k], v), math.max(hasta[k], v)
						end
					end
				end
			end
		end
	end
	if hasta[1] < desde[1] then
		return nil, 0
	end
	local centro = Vector3.new((desde[1] + hasta[1]) / 2, (desde[2] + hasta[2]) / 2, (desde[3] + hasta[3]) / 2)
	local medioAlto = (hasta[2] - desde[2]) / 2
	local medioAncho = math.max(hasta[1] - desde[1], hasta[3] - desde[3]) / 2
	local lejos = math.max(medioAlto, medioAncho * h / w) / math.tan(math.rad(15)) * holgura + medioAncho
	return centro, lejos
end

-- La altura de las suelas de sus pies (nil si no tiene).
local function suelas(c: Instance): number?
	local y: number? = nil
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") and (string.find(p.Name, "Foot") or string.find(p.Name, "Leg")) then
			local r, m = p.CFrame, p.Size / 2
			local abajo = p.Position.Y - math.abs(r.RightVector.Y) * m.X - math.abs(r.UpVector.Y) * m.Y - math.abs(r.LookVector.Y) * m.Z
			y = math.min(y or abajo, abajo)
		end
	end
	return y
end

-- Fuera del mundo las uniones no acomodan nada: cada parte va a su lugar a mano.
local function acomodar(m: Instance)
	for _, w in m:GetDescendants() do
		local a, b = if w:IsA("Weld") then w.Part0 else nil, if w:IsA("Weld") then w.Part1 else nil
		if w:IsA("Weld") and a and b then
			b.CFrame = a.CFrame * w.C0
		end
	end
end
-- Le pone en las manos a la copia de tu personaje una reliquia que quizá todavía no es tuya (y la serpiente, en los hombros).
local function lucir(copia: Model, familia: string)
	for _, x in copia:GetChildren() do
		if x.Name == "EnMano" or x.Name == "Estola" or x:IsA("Tool") then
			x:Destroy()
		end
	end
	local function de(r15: string, r6: string): BasePart?
		local p = copia:FindFirstChild(r15) or copia:FindFirstChild(r6)
		return if p and p:IsA("BasePart") then p else nil
	end
	local mano, torso = de("RightHand", "Right Arm"), de("UpperTorso", "Torso")
	if mano then
		local m = Modelos.enMano(mano, Botin.clave(familia, Habilidades.Familias[familia].tope), 0, de("LeftHand", "Left Arm"))
		if m then
			acomodar(m)
			m.Parent = copia
		end
	end
	if familia == "Serpiente" and torso then
		Estola.luce(copia, torso, false)
	end
end

-- Le pone a la copia de tu personaje el equipo completo de un jefe en lugar del suyo (y nada en la mano), para ver cómo le queda.
local function probar(copia: Model, jefe: string)
	for _, x in copia:GetChildren() do
		if x.Name == "Equipo" or x.Name == "EnMano" or x:IsA("Tool") then
			x:Destroy()
		end
	end
	for _, puesto in Config.Puestos do
		for _, x in copia:GetChildren() do
			local p = if x:IsA("Accessory") and table.find(Modelos.TAPA[puesto], x.AccessoryType) then x:FindFirstChild("Handle") else nil
			if p and p:IsA("BasePart") then
				p.Transparency = 1
			end
		end
		local suyo = Modelos.equipo(copia, puesto, jefe)
		for _, m in if suyo then suyo.modelos else {} do
			acomodar(m)
		end
	end
end

-- Tu personaje como está ahora mismo: con su arma en la mano y su equipo. Con `jefe`, probándose el de ese jefe; con `reliquia`, probándose ésa:
-- da vueltas para que se vea también por atrás. nil si todavía no hay personaje.
-- `pies`: a cuántos puntos de la orilla de abajo quedan sus suelas (ahí va el pedestal).
function Vista3D.heroe(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, pies: number, jefe: string?, reliquia: string?): Vista?
	local c = yo.Character
	local raiz = c and c:FindFirstChild("HumanoidRootPart")
	if not c or not raiz or not raiz:IsA("BasePart") then
		return nil
	end
	local antes = c.Archivable
	c.Archivable = true
	local copia = c:Clone()
	c.Archivable = antes
	if not copia then
		return nil
	end
	local prueba = jefe ~= nil or reliquia ~= nil
	if jefe then
		probar(copia, jefe)
	end
	if reliquia then
		lucir(copia, reliquia)
	end
	limpiar(copia)
	-- se mide el cuerpo con su equipo (lo que queda junto a su centro), sin lo que lleva en la mano
	local cuerpo: { Instance } = {}
	local function medir(x: Instance)
		for _, h in x:GetChildren() do
			if h.Name ~= "EnMano" and not h:IsA("Tool") then
				if h:IsA("BasePart") and (h.Position - raiz.Position).Magnitude < 4 then
					table.insert(cuerpo, h)
				end
				medir(h)
			end
		end
	end
	medir(copia)
	local centro, lejos = encuadre(cuerpo, w, h, if prueba then 1 else 1.15)
	if not centro then
		copia:Destroy()
		return nil
	end
	-- De frente: la cámara empieza delante de él, un poco de lado. Para probarse algo cuenta hacia dónde da su pecho: en guardia va de lado.
	local pecho = if prueba then copia:FindFirstChild("UpperTorso") or copia:FindFirstChild("Torso") else nil
	local mira = (if pecho and pecho:IsA("BasePart") then pecho else raiz).CFrame.LookVector
	local frente = math.deg(math.atan2(mira.X, mira.Z)) + (if prueba then 20 else 38) -- de tres cuartos
	-- lo que lleva en la mano también cabe a lo ancho, sin que por un arma enorme se vea chiquito: se mide cuánto se sale visto desde ahí
	local a = math.rad(frente)
	local lado = Vector3.new(math.cos(a), 0, -math.sin(a))
	local sale = 0
	for _, p in copia:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 and (p.Position - centro).Magnitude < 9 then
			local m = p.Size / 2
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local q = p.CFrame * Vector3.new(m.X * sx, 0, m.Z * sz)
					sale = math.max(sale, math.abs((q - centro):Dot(lado)))
				end
			end
		end
	end
	lejos = math.clamp(sale * 1.12 / (math.tan(math.rad(15)) * w / h), lejos, lejos * 1.3)
	-- parado en su pedestal, esté lejos o cerca la cámara
	local alto, suelo = 1.2, suelas(copia)
	if suelo then
		local baja, inclina = (1 - 2 * pies / h) * math.tan(math.rad(15)), math.atan2(alto, lejos)
		local k = baja * math.sqrt(lejos * lejos + alto * alto) / (math.cos(inclina) - baja * math.sin(inclina))
		centro = Vector3.new(centro.X, suelo + k, centro.Z)
	end
	return montar(l, padre, x, y, w, h, copia, centro, lejos, alto, frente, if prueba then 28 else nil)
end

-- Un arma (o lo que forma un poder) sola, flotando. nil si su modelo todavía no llega: quien llama enseña su icono. `inclina`: cuántos
-- grados se ladea.
function Vista3D.reliquia(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, familia: string, rareza: number, despierta: number, inclina: number?): Vista?
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored, base.Transparency = true, 1
	base.Size = Vector3.one * 0.2
	base.CFrame = CFrame.Angles(0, 0, math.rad(inclina or 20)) * CFrame.Angles(0, math.rad(90), 0) -- de perfil: el filo va a lo largo de Z
	local ok, m = pcall(Modelos.reliquia, base, CFrame.new(), familia, rareza, despierta, nil)
	if not ok or not m then
		base:Destroy()
		return nil
	end
	local caja = Instance.new("Model")
	base.Parent = caja
	m.Parent = caja
	limpiar(caja)
	local centro, lejos = encuadre(m:GetDescendants(), w, h, 0.95)
	if not centro then
		caja:Destroy()
		return nil
	end
	return montar(l, padre, x, y, w, h, caja, centro, lejos, lejos * 0.08, 180)
end

-- Un cofre visto de frente. Devuelve cómo acomodarlo en cada cuadro: cuánto tiembla (0 a 1) y cuánto va abierta su tapa (1 = toda).
-- La luz que se le escapa es de `color`. nil si su modelo todavía no llega completo.
function Vista3D.cofre(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, tipo: string, color: Color3): ((tiembla: number, abierta: number, ahora: number) -> ())?
	local carpeta = ReplicatedStorage:FindFirstChild("Cuerpos")
	local molde = if carpeta then carpeta:FindFirstChild("Cofre" .. tipo) else nil
	if not molde or molde:GetAttribute("Piezas") ~= #molde:GetChildren() then
		return nil
	end
	local m = Instance.new("Model")
	local piezas: { { p: BasePart, base: CFrame, tapa: boolean } } = {}
	local bisagra = Vector3.zero
	for _, original in molde:GetChildren() do
		local base, de = original:GetAttribute("Base"), original:GetAttribute("De")
		if original:IsA("BasePart") and typeof(base) == "CFrame" and de ~= "Luciernagas" then
			local p = original:Clone()
			p.Anchored = true
			if p.Material == Enum.Material.Neon then
				p.Color = color
			end
			p.Parent = m
			table.insert(piezas, { p = p, base = base, tapa = de == "Tapa" })
			local pivote = original:GetAttribute("Pivote")
			if de == "Tapa" and typeof(pivote) == "Vector3" then
				bisagra = pivote
			end
		end
	end
	montar(l, padre, x, y, w, h, m, Vector3.new(0, 2.8, 0.4), 16.4, 3.4, 180)
	return function(tiembla: number, abierta: number, ahora: number)
		local cf = CFrame.new(0, math.abs(math.sin(ahora * 31)) * 0.3 * tiembla, 0) * CFrame.Angles(0, 0, math.sin(ahora * 43) * 0.07 * tiembla)
		local gira = CFrame.new(bisagra) * CFrame.Angles(math.rad(106 * abierta), 0, 0) * CFrame.new(-bisagra)
		for _, x in piezas do
			x.p.CFrame = if x.tapa then cf * gira * x.base else cf * x.base
		end
	end
end

-- Una cría en su pedestal, viva: respira, mira alrededor y de vez en cuando enseña cómo pega. Mientras más nivel, más grande se ve. `pies`: a
-- cuántos puntos de la orilla de abajo pisa. Contesta con qué pedirle que festeje. nil si su cuerpo todavía no llega completo.
function Vista3D.cria(l: Kit.Limpia, padre: Instance, x: number, y: number, w: number, h: number, jefe: string, nivel: number, pies: number): ((que: string) -> ())?
	local ficha = Mascotas.Todas[jefe]
	local carpeta = ReplicatedStorage:FindFirstChild("Cuerpos")
	local molde = if carpeta then carpeta:FindFirstChild(ficha.modelo) else nil
	if not molde or not molde:IsA("Model") or molde:GetAttribute("Piezas") ~= #molde:GetChildren() then
		return nil
	end
	local papel = Crias.papel(ficha.modo, ficha.ataque)
	local m, t = Crias.armar(molde, ficha.alto, Mascotas.crece(nivel), papel.andar)
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	local function paso(dt: number)
		table.clear(partes)
		table.clear(cfs)
		Titere.paso(t, CFrame.new(0, ficha.sube * 0.6, 0), 0, dt, partes, cfs)
		for i, p in partes do
			p.CFrame = cfs[i]
		end
	end
	paso(1 / 60)
	-- la cámara se pone para que quepa la más grande que puede llegar a ser
	local falta = Mascotas.crece(Mascotas.Maximo) / Mascotas.crece(nivel)
	local ancho, alto = 0, 0
	for _, p in partes do
		local r = p.Size.Magnitude * 0.42
		ancho = math.max(ancho, math.abs(p.Position.X) + r, math.abs(p.Position.Z) + r)
		alto = math.max(alto, p.Position.Y + p.Size.Y / 2)
	end
	local mide = math.tan(math.rad(15))
	local lejos = math.max(alto * falta * 1.12 / (2 * mide * (1 - pies / h)), ancho * falta * 0.94 / (mide * w / h))
	local sube = lejos * 0.16
	local baja, inclina = (1 - 2 * pies / h) * mide, math.atan2(sube, lejos)
	local k = baja * math.sqrt(lejos * lejos + sube * sube) / (math.cos(inclina) - baja * math.sin(inclina))
	montar(l, padre, x, y, w, h, m, Vector3.new(0, k, 0), lejos, sube, 180 + 26)
	local sigue, turno = t.reloj + 2.5, 0
	l.cada(function(dt)
		if t.reloj > sigue and not t.accion then
			turno += 1
			sigue = t.reloj + 4.5
			Titere.hacer(t, if turno % 3 == 0 then papel.ataca else papel.curiosea[turno % #papel.curiosea + 1], nil, 0.15)
		end
		paso(dt)
	end)
	return function(que: string)
		sigue = t.reloj + 4
		Titere.hacer(t, if que == "feliz" then papel.feliz else papel.ataca, nil, 0.12)
	end
end

return Vista3D
