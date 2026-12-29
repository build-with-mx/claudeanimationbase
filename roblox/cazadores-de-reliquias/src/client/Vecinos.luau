--!strict
-- Los vecinos del refugio: ocho personas con su oficio. El servidor sólo pone dónde está parada cada una (una pieza que choca, con su letrero);
-- aquí se le pone cuerpo, trabaja, te sigue con la mirada y, si te quedas cerca, te dice algo (qué: Charlas). Habla una a la vez.
-- El viejo cazador y la Herrera, además, platican en el cuadro grande (Dialogo): eso lo llevan Cazador y Leccion.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Aldea = require(Compartido:WaitForChild("Aldea"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Imagenes = require(Compartido:WaitForChild("Imagenes"))
local Biblioteca = require(script.Parent:WaitForChild("Biblioteca"))
local Charlas = require(script.Parent:WaitForChild("Charlas"))
local Dibujo = require(script.Parent:WaitForChild("Dibujo"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Letra = require(script.Parent:WaitForChild("Letra"))
local Paisaje = require(script.Parent:WaitForChild("Paisaje"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))
local Titere = require(script.Parent:WaitForChild("Titere"))
local Gasto = require(script.Parent:WaitForChild("Gasto"))

local Vecinos = {}
local yo = Players.LocalPlayer
local azar = Random.new()
local V = Vector3.new
local LEJOS = 140 -- más allá no se dibujan
local ATIENDE, OYE, SUELTA = 16, 9.5, 15 -- desde dónde te mira, desde dónde te habla y a qué distancia se calla
local CALLA = 25 -- segundos que deja pasar antes de volver a hablarte por su cuenta

-- `quieto`: lo que hace siempre. `gesto`: lo que hace de vez en cuando, por `dura` segundos, dejando pasar `cada`. `sube`: a qué altura
-- quedan sus pies, si se para en algo. `ve`: desde qué tan lejos te sigue con la mirada, si no es lo normal.
type Oficio = { quieto: string, habla: string, gesto: string?, dura: number, cada: { number }, sube: number?, ve: number? }
local OFICIOS: { [string]: Oficio } = {
	Herrera = { quieto = "reposo", habla = "platicar", gesto = "martillar", dura = 5.7, cada = { 2.5, 4 }, sube = 1 },
	Mercader = { quieto = "reposo", habla = "platicar", gesto = "llamar", dura = 2.5, cada = { 7, 13 }, sube = 0.9 },
	Guardiana = { quieto = "reposo", habla = "platicar", gesto = "hechizoEspera", dura = 3, cada = { 9, 16 } },
	Maestra = { quieto = "brazosCruzados", habla = "platicar", gesto = "asentir", dura = 2.4, cada = { 6, 12 } },
	Cartografo = { quieto = "reposo", habla = "platicar", gesto = "platicar", dura = 2.9, cada = { 5, 10 } },
	Hortelana = { quieto = "regar", habla = "platicar", gesto = nil, dura = 0, cada = { 0, 0 } },
	Abuelo = { quieto = "calientito", habla = "sentadoPlatica", gesto = "sentadoPlatica", dura = 2.9, cada = { 10, 18 } },
	Cazador = { quieto = "reposo", habla = "platicar", gesto = "asentir", dura = 2.4, cada = { 8, 14 }, ve = 34 },
}
type Vecino = {
	id: string, nombre: string, suelo: CFrame, alto: number, oficio: Oficio, raiz: BasePart?, modelo: Model?, t: Titere.Titere?,
	debe: number, cambia: number, trabaja: boolean, golpes: number, calla: number, agua: ParticleEmitter?, arma: BasePart?,
	partes: { BasePart }, velo: number, -- sus piezas, y qué tan quitado va porque la cámara lo tiene pegado
}
local vecinos: { Vecino } = {}
-- Quien tiene más que decir que su globo. Devuelve true si se encargó. `solo`: habló por su cuenta, porque te paraste junto; si no, tocaste
-- su letrero.
Vecinos.alHablar = {} :: { [string]: (solo: boolean) -> boolean }
local ocupado: Vecino? = nil -- con quién platicas en el cuadro grande

local function clip(nombre: string): Biblioteca.Clip
	local c = Biblioteca.obtener(nombre)
	assert(c, nombre)
	return c
end
-- Martillar no viene en la biblioteca: es estar de pie, con el brazo, la cintura y la cabeza a mano. Empieza en el golpe: rebota, sube,
-- se queda un instante arriba y cae de golpe.
local function martillar(): Biblioteca.Clip
	local base, rad = clip("reposo"), math.rad
	local largo, cuadros = 0.95, {}
	for i = 0, 28 do
		local t = i / 28 * largo
		local alza = 1 - ((t - 0.77) / 0.18) ^ 2 -- 0: en el yunque; 1: arriba
		if t < 0.1 then
			alza = 0.13 * math.sin(t / 0.1 * math.pi / 2)
		elseif t < 0.62 then
			local f = (t - 0.1) / 0.52
			alza = 0.13 + 0.87 * f * f * (3 - 2 * f)
		elseif t < 0.77 then
			alza = 1
		end
		local a = table.clone(base.cuadros[1].a)
		a.Waist = CFrame.Angles(rad(-9 + 13 * alza), rad(12 - 26 * alza), 0)
		a.Neck = CFrame.Angles(rad(-16 + 8 * alza), rad(-8 + 20 * alza), 0)
		a.RightShoulder = CFrame.Angles(rad(50 + 32 * alza), 0, rad(-4 + 12 * alza))
		a.RightElbow = CFrame.Angles(rad(34 + 58 * alza), 0, 0)
		a.RightWrist = CFrame.Angles(rad(-74 + 62 * alza), 0, 0)
		a.LeftShoulder = CFrame.Angles(rad(38 - 8 * alza), 0, rad(8))
		a.LeftElbow = CFrame.Angles(rad(46), 0, 0)
		table.insert(cuadros, { t = t, a = a, e = base.cuadros[1].e })
	end
	return { largo = largo, bucle = true, golpe = 0, cuadros = cuadros }
end
-- Sentado junto a la lumbre: el de la biblioteca casi no se mueve. Aquí respira, se mece un poco y cabecea.
local function calientito(): Biblioteca.Clip
	local base, rad, tau = clip("sentado"), math.rad, math.pi * 2
	local largo, cuadros = 5, {}
	for i = 0, 40 do
		local f = i / 40
		local a: { [string]: CFrame } = {}
		for junta in base.cuadros[1].a do
			a[junta] = Titere.poner(base, f * base.largo, junta)
		end
		a.Waist = CFrame.Angles(rad(2.2 * math.sin(f * tau * 2)), rad(3 * math.sin(f * tau)), rad(1.5 * math.sin(f * tau))) * (a.Waist or CFrame.new())
		a.Neck = CFrame.Angles(rad(-5 + 5 * math.sin(f * tau * 2 - 0.8)), rad(-6 * math.sin(f * tau - 0.5)), 0) * (a.Neck or CFrame.new())
		table.insert(cuadros, { t = f * largo, a = a })
	end
	return { largo = largo, bucle = true, cuadros = cuadros }
end
local A_MANO: { [string]: () -> Biblioteca.Clip } = { martillar = martillar, calientito = calientito }
local hechos: { [string]: Biblioteca.Clip } = {}
local function movimiento(nombre: string): Biblioteca.Clip
	local c = hechos[nombre] or (if A_MANO[nombre] then A_MANO[nombre]() else clip(nombre))
	hechos[nombre] = c
	return c
end
local function miRaiz(): BasePart?
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- ===== El globo =====
type Globo = { letras: TextLabel, desde: number, cuantas: number, quitar: () -> (), acomodar: () -> () }
local pantalla: ScreenGui? = nil
local PAPEL = Color3.fromRGB(255, 244, 214)
local P = Piezas.P
-- Cuánto ocupa un texto partido en renglones de hasta `tope`: lo ancho y cuántos son.
local function medir(t: string, tam: number, tope: number): (number, number)
	local cada = tam * 0.37 -- lo que mide una letra, con algo de sobra
	local n, lleva, mas = 1, 0, 0
	for palabra in string.gmatch(t, "%S+") do
		local k = utf8.len(palabra) or #palabra
		if lleva > 0 and (lleva + 1 + k) * cada > tope then
			n += 1
			lleva = k
		else
			lleva += (if lleva > 0 then 1 else 0) + k
		end
		mas = math.max(mas, lleva)
	end
	return mas * cada, n
end
local function abrir(raiz: BasePart, arriba: number, nombre: string, t: string): Globo
	nombre = Idioma.di(nombre)
	t = Idioma.di(t)
	local s = Interfaz.escala.Scale
	local dedo = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local mas = math.min(4, Letra.mas()) -- quien agrandó las letras en Roblox también las quiere aquí
	local tam, chica = if dedo then (14 + mas) / s else 18 + mas, if dedo then 8 / s else 9 -- con el dedo mide lo mismo en cualquier pantalla
	local mide, n = medir(t, tam, if dedo then 236 / s else 310)
	local placa = (utf8.len(nombre) or 0) * chica + 5 * P
	local ancho = math.ceil(math.max(mide, placa + 4 * P) / P + 8) * P
	local alto = math.ceil((n * tam * 1.02 + chica) / P + 7) * P
	local arribaTag, cola = math.ceil(chica * 0.9 / P) * P, 3 * P

	local g = Instance.new("BillboardGui")
	g.Name = "Globo"
	Idioma.propio(g)
	g.AlwaysOnTop, g.ClipsDescendants, g.ResetOnSpawn = true, false, false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.MaxDistance = 40
	g.StudsOffsetWorldSpace = V(0, arriba, 0)
	g.SizeOffset = Vector2.new(0, 0.5)
	g.Size = UDim2.fromOffset(ancho * s, (alto + arribaTag + cola) * s)
	local lienzo = Piezas.marco(g, UDim2.fromOffset(ancho, alto + arribaTag + cola), UDim2.fromScale(0.5, 1))
	lienzo.AnchorPoint = Vector2.new(0.5, 1)
	local escala = Instance.new("UIScale")
	escala.Parent = lienzo
	local caja = Piezas.marco(lienzo, UDim2.fromOffset(ancho, alto), UDim2.fromOffset(0, arribaTag))
	Piezas.panel(caja, PAPEL, 0, Piezas.BLANCO).filo(Piezas.BLANCO)
	local colita = Piezas.marco(caja, UDim2.new(), UDim2.fromScale(0.5, 1)) -- señala a quien habla
	colita.ZIndex = 2
	for i = 0, 2 do
		local w = (7 - 2 * i) * P
		Piezas.marco(colita, UDim2.fromOffset(w, P + 1), UDim2.fromOffset(-w / 2, i * P - 1), Piezas.TINTA)
		Piezas.marco(colita, UDim2.fromOffset(w - 2 * P, P + 1), UDim2.fromOffset(P - w / 2, (i - 1) * P - 1), PAPEL).ZIndex = 2
	end
	local titulo = Piezas.marco(lienzo, UDim2.fromOffset(placa, chica + 4 * P), UDim2.fromOffset(3 * P, 0), Piezas.TINTA)
	titulo.ZIndex = 3
	local letrero = Piezas.arcade(titulo, nombre, chica, UDim2.fromScale(1, 1), UDim2.new())
	letrero.Name, letrero.TextColor3 = "Quien", Piezas.ORO
	local l = Piezas.texto(caja, t, UDim2.new(1, -6 * P, 1, -5 * P - chica * 0.6), UDim2.fromOffset(3 * P, 2 * P + chica * 0.6), true)
	l.Name = "Dice"
	l.ZIndex = 3
	l.TextScaled, l.TextWrapped = false, true
	Letra.fija(l, tam)
	l.TextColor3, l.TextStrokeTransparency = Piezas.TINTA, 1
	l.MaxVisibleGraphemes = 0
	local donde = pantalla or Piezas.pantalla("Vecinos", 0, Enum.ScreenInsets.CoreUISafeInsets)
	pantalla = donde
	g.Adornee = raiz
	g.Parent = donde
	escala.Scale = s * 0.6
	TweenService:Create(escala, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = s }):Play()
	-- Si queda debajo de tu vida o del botón del menú, se recorre a la derecha lo justo; la colita sigue señalando a quien habla.
	local corrido = 0
	local function acomodar()
		local cam = workspace.CurrentCamera
		local p = if cam then cam.CFrame:PointToObjectSpace(raiz.Position + V(0, arriba, 0)) else V()
		local corre = 0
		if cam and p.Z < -1 then
			local lejos = cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -p.Z
			local x, y = cam.ViewportSize.X / 2 + p.X * lejos, cam.ViewportSize.Y / 2 - p.Y * lejos
			local hastaX, hastaY = Interfaz.esquina()
			if y - (alto + arribaTag + cola) * s < hastaY then
				corre = math.clamp(hastaX + 8 - (x - ancho * s / 2), 0, (ancho / 2 - 7 * P) * s)
			end
		end
		if math.abs(corre - corrido) >= 0.5 then
			corrido = corre
			g.SizeOffset = Vector2.new(corre / (ancho * s), 0.5)
			colita.Position = UDim2.new(0.5, -corre / s, 1, 0)
		end
	end
	acomodar()
	return {
		acomodar = acomodar,
		letras = l, desde = os.clock(), cuantas = utf8.len(t) or #t,
		quitar = function()
			TweenService:Create(escala, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = s * 0.5 }):Play()
			task.delay(0.1, function()
				g:Destroy()
			end)
		end,
	}
end

-- ===== Hablar =====
local hablando: Vecino?, globo: Globo?, hasta = nil, nil, 0
local alcanza = SUELTA -- a qué distancia se calla el globo de ahora
local junto: Vecino?, cuanto = nil, 0 -- a quién tienes enfrente y desde hace cuánto
local function callar()
	local v = hablando
	if globo then
		globo.quitar()
		globo = nil
	end
	if v then
		local t = v.t
		if t then
			t.atiende = false
			Titere.soltar(t, 0.35)
			v.cambia = t.reloj + azar:NextNumber(1, 2)
		end
		v.calla = os.clock() + CALLA
		hablando = nil
	end
end
local function soltar(v: Vecino, que: string, gesto: string, lejos: number)
	local t, raiz = v.t, v.raiz
	if not raiz or not Interfaz.gui.Enabled then
		return
	end
	callar()
	hablando, alcanza = v, lejos
	v.trabaja = false
	if t then
		t.atiende = true
		Titere.hacer(t, movimiento(gesto), nil, 0.3)
	end
	local g = abrir(raiz, v.alto + 1.2 - raiz.Size.Y / 2, v.nombre, que)
	globo = g
	hasta = os.clock() + 2.6 + g.cuantas * 0.052
end
local function decir(v: Vecino, solo: boolean)
	if not v.raiz or not Interfaz.gui.Enabled then
		return
	end
	local suyo = Vecinos.alHablar[v.id]
	if suyo and suyo(solo) then
		v.calla = os.clock() + CALLA
		return
	end
	local que = Charlas.siguiente(v.id)
	if que then
		soltar(v, que, v.oficio.habla, SUELTA)
	end
end
local function de(id: string): Vecino?
	for _, v in vecinos do
		if v.id == id then
			return v
		end
	end
	return nil
end
-- El bloque donde está parado (nil: todavía no llega esa parte del mapa) y lo que mide de alto.
function Vecinos.donde(id: string): (BasePart?, number)
	local v = de(id)
	if v then
		return v.raiz, v.alto
	end
	return nil, 0
end
-- De quién es el globo que se ve ahora.
function Vecinos.quien(): string?
	return if hablando then hablando.id else nil
end
-- Te llama de lejos, haciendo señas.
function Vecinos.llamar(id: string, que: string)
	local v = de(id)
	if v and not hablando and not ocupado then
		soltar(v, que, "llamar", 60)
	end
end
-- Platica en el cuadro grande: te atiende y mueve las manos, sin globo. nil: ya terminó.
function Vecinos.platicar(id: string?)
	local antes = ocupado
	if antes then
		local t = antes.t
		if t then
			t.atiende = false
			Titere.soltar(t, 0.35)
			antes.cambia = t.reloj + azar:NextNumber(1, 2)
		end
		antes.calla = os.clock() + CALLA
	end
	local v = if id then de(id) else nil
	ocupado = v
	if v then
		callar()
		v.trabaja = false
		local t = v.t
		if t then
			t.atiende = true
			Titere.hacer(t, movimiento(v.oficio.habla), nil, 0.3)
		end
	end
end
local function atender(dt: number)
	local r, v = miRaiz(), hablando
	if v then
		local g = globo
		if g then
			g.letras.MaxVisibleGraphemes = math.floor((os.clock() - g.desde) * 48)
			g.acomodar()
		end
		if not Interfaz.gui.Enabled or os.clock() > hasta or not r or (r.Position - v.suelo.Position).Magnitude > alcanza then
			callar()
		end
		return
	end
	local cerca: Vecino? = nil
	if r and Interfaz.gui.Enabled then
		local tope = OYE
		for _, x in vecinos do
			local d = (r.Position - x.suelo.Position).Magnitude
			if d < tope and x.modelo then
				cerca, tope = x, d
			end
		end
	end
	cuanto = if cerca and cerca == junto then cuanto + dt else 0
	junto = cerca
	if cerca and cuanto > 0.45 and os.clock() > cerca.calla then
		decir(cerca, true)
	end
end

-- ===== Trabajar =====
local chispas: ParticleEmitter? = nil
local function martillazo(p: Vector3)
	local e = chispas
	if not e then
		local a = Instance.new("Attachment")
		a.Name = "Yunque"
		a.Parent = workspace.Terrain
		local n = Instance.new("ParticleEmitter")
		Imagenes.poner(n, "Chispa")
		n.Rate = 0
		n.Color = ColorSequence.new(Color3.fromRGB(255, 226, 130), Color3.fromRGB(255, 96, 24))
		n.LightEmission, n.LightInfluence, n.Brightness = 1, 0, 2
		n.Size = NumberSequence.new(0.34, 0)
		n.Lifetime, n.Speed = NumberRange.new(0.22, 0.5), NumberRange.new(7, 15)
		n.SpreadAngle = Vector2.new(65, 65)
		n.Acceleration = V(0, -46, 0)
		n.Parent = a
		chispas, e = n, n
	end
	local a = if e then e.Parent else nil
	if e and a and a:IsA("Attachment") then
		a.Position = p
		e:Emit(8)
	end
	Dibujo.sonido("acero", p, 1.55, 0.2)
end
local function trabajar(v: Vecino, t: Titere.Titere, d: number)
	local o = v.oficio
	local gesto = o.gesto
	if hablando == v or ocupado == v or not gesto then
		return
	end
	if v.trabaja and t.reloj > v.cambia then
		v.trabaja = false
		Titere.soltar(t, 0.35)
		v.cambia = t.reloj + azar:NextNumber(o.cada[1], o.cada[2])
	elseif not v.trabaja and t.reloj > v.cambia then
		v.trabaja, v.golpes = true, 0
		Titere.hacer(t, movimiento(gesto), nil, 0.35)
		v.cambia = t.reloj + o.dura
	end
	local c = t.accion
	if v.trabaja and v.id == "Herrera" and c and c.golpe then
		local van = math.floor((t.reloj - t.inicio - c.golpe) / c.largo) + 1
		if van > v.golpes then
			v.golpes = van
			if van > 1 and d < 60 then -- el primero apenas viene llegando
				martillazo(Titere.punto(t, "Arma", V(1.69, 0.9, -2.9)))
			end
		end
	end
end
-- El chorro de la regadera sólo cae cuando la inclina.
local function regar(v: Vecino)
	local e, a = v.agua, v.arma
	if e and a then
		e.Enabled = hablando ~= v and a.CFrame.LookVector.Y < -0.12
	end
end

local function vivir(v: Vecino, dt: number, cam: CFrame, r: BasePart?, partes: { BasePart }, cfs: { CFrame })
	local t, m = v.t, v.modelo
	if not t or not m then
		return
	end
	local hacia = v.suelo.Position - cam.Position
	local d = hacia.Magnitude
	local seVe = d < LEJOS
	if (m.Parent ~= nil) ~= seVe then
		m.Parent = if seVe then Dibujo.carpeta else nil
	end
	if not seVe then
		return
	end
	if (d < 18 or v.velo > 0) and d == d then
		local meta = Dibujo.pegado(cam.Position, v.suelo.Position + V(0, v.alto / 2, 0), 1.8, v.alto / 2, 8)
		if v.velo ~= meta then
			v.velo = Dibujo.quitar(v.partes, v.velo, meta, dt)
		end
	end
	v.debe += dt
	if v.debe < (if d > 14 and hacia:Dot(cam.LookVector) < 0 then 0.25 elseif d > 90 then 0.12 elseif d > 55 then 0.06 else 0) then
		return -- de lejos, o a tu espalda, se mueve menos veces
	end
	trabajar(v, t, d)
	t.mira = if r and (r.Position - v.suelo.Position).Magnitude < (v.oficio.ve or ATIENDE) then r.Position + V(0, 1.5, 0) else nil
	Titere.paso(t, v.suelo, 0, v.debe, partes, cfs)
	v.debe = 0
	regar(v)
end
local function mover(dt: number)
	local cam, r = workspace.CurrentCamera, miRaiz()
	if not cam then
		return
	end
	local partes: { BasePart }, cfs: { CFrame } = {}, {}
	for _, v in vecinos do
		local n = #partes
		if not Firme.hacer(vivir, v, dt, cam.CFrame, r, partes, cfs) then
			Firme.recortar(n, partes, cfs)
		end
	end
	if #partes > 0 then
		workspace:BulkMoveTo(partes, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	atender(dt)
end

-- ===== Llegar =====
-- Gotas en la punta de la regadera.
local function gotas(arma: BasePart): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Position = V(0, arma.Size.Y * 0.3, -arma.Size.Z / 2)
	a.Parent = arma
	local e = Instance.new("ParticleEmitter")
	Imagenes.poner(e, "Chispa")
	e.Color = ColorSequence.new(Color3.fromRGB(150, 226, 250), Color3.fromRGB(70, 160, 230))
	e.LightEmission, e.LightInfluence = 0.15, 0.6
	e.Size = NumberSequence.new(0.2)
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.35, 0.5), NumberRange.new(2, 4), 26
	e.SpreadAngle, e.EmissionDirection = Vector2.new(16, 16), Enum.NormalId.Front
	e.Acceleration = V(0, -26, 0)
	e.Enabled = false
	e.Parent = a
	return e
end
local function llegar(v: Vecino)
	local kit = Paisaje.recibir(v.id)
	if not kit then
		return -- se queda el bloque del servidor
	end
	Paisaje.aguarda(15) -- primero sus casas
	local m = kit:Clone()
	local juntas, piezas = Titere.leer(m)
	local t = Titere.nuevo(juntas, piezas, v.alto, { quieto = movimiento(v.oficio.quieto), camina = clip("caminar") })
	t.reloj = azar:NextNumber(0, 4) -- que no respiren al mismo tiempo
	for _, z in piezas do
		local q = z.p.Size
		z.p.CastShadow = z.p.CastShadow and q.X * q.Y * q.Z > 1.6 -- la de lo chiquito no se nota y cuesta igual
		table.insert(v.partes, z.p)
	end
	v.cambia = t.reloj + azar:NextNumber(0.5, 3)
	v.modelo, v.t = m, t
	local arma = m:FindFirstChild("Arma")
	if v.id == "Hortelana" and arma and arma:IsA("BasePart") then
		v.arma, v.agua = arma, gotas(arma)
	end
end
-- Su bloque: ahí va su letrero y ahí se señala su globo.
local function buscar(v: Vecino): BasePart
	local mapa = workspace:WaitForChild("Mapa")
	while true do
		for _, x in mapa:GetChildren() do
			if x.Name == "Vecino" and x:IsA("BasePart") and x:GetAttribute("Vecino") == v.id then
				return x
			end
		end
		task.wait(0.5)
	end
end

function Vecinos.iniciar()
	for _, q in Aldea.Vecinos do
		local o = OFICIOS[q.id]
		local v: Vecino = {
			id = q.id, nombre = q.nombre, alto = q.alto, oficio = o, suelo = CFrame.new(q.x, o.sube or 0, q.z) * CFrame.Angles(0, math.rad(q.giro), 0),
			raiz = nil, modelo = nil, t = nil, debe = 0, cambia = 0, trabaja = false, golpes = 0, calla = 0, agua = nil, arma = nil, partes = {}, velo = 0,
		}
		table.insert(vecinos, v)
		task.spawn(function()
			local p = buscar(v)
			v.raiz = p
			llegar(v)
			if v.modelo then
				Paisaje.ocultar(p)
			end
			local letrero = p:FindFirstChildOfClass("ProximityPrompt")
			if letrero then
				letrero.Triggered:Connect(function()
					decir(v, false)
				end)
			end
		end)
	end
	RunService.PreRender:Connect(Gasto.de("vecinos", mover))
end

return Vecinos
