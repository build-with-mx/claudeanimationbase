--!strict
-- Tu fiesta en la pantalla: debajo del menú, un renglón por compañero con su vida y lo que trae en la mano; y la tarjeta de quien te invita.
-- Quien decide es el servidor (server/Fiesta): aquí se pide y se enseña. De nadie se guarda su Player, sólo su número: así se puede ir.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Firme = require(Compartido:WaitForChild("Firme"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Sitios = require(Compartido:WaitForChild("Sitios"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Idioma = require(script.Parent:WaitForChild("Idioma"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Mano = require(script.Parent:WaitForChild("Mano"))
local Piezas = require(script.Parent:WaitForChild("Piezas"))

local yo = Players.LocalPlayer
local F = Config.Fiesta
local ALIADO = Piezas.ALIADO
local Fiesta = {}

-- ===== Lo que se pide =====
local meInvitan: { [number]: number } = {} -- quién -> hasta cuándo vale
local espero: { [number]: number } = {} -- a quién invité -> hasta cuándo contesta
function Fiesta.meInvita(id: number): boolean
	return os.clock() < (meInvitan[id] or 0)
end
function Fiesta.espera(id: number): boolean
	return os.clock() < (espero[id] or 0)
end
-- Quien te invitó y sigue esperando (el que lleva más tiempo), y cuántos segundos le quedan.
function Fiesta.invitacion(): (Player?, number)
	local quien: Player?, queda = nil, math.huge
	for id, hasta in meInvitan do
		local j = Players:GetPlayerByUserId(id)
		if j and hasta > os.clock() and hasta - os.clock() < queda then
			quien, queda = j, hasta - os.clock()
		end
	end
	return quien, queda
end
function Fiesta.invitar(id: number)
	Remotos.Fiesta:FireServer("invitar", id)
end
function Fiesta.contestar(id: number, si: boolean)
	meInvitan[id] = nil
	Remotos.Fiesta:FireServer(if si then "aceptar" else "no", id)
end
function Fiesta.salir()
	Remotos.Fiesta:FireServer("salir")
end
-- Cuántos van en la tuya, contándote (0: no traes).
function Fiesta.somos(): number
	local n = 0
	for _, j in Players:GetPlayers() do
		if Config.juntos(yo, j) then
			n += 1
		end
	end
	return n
end

-- ===== Tus amigos de Roblox que están en esta partida =====
local amigos: { [number]: boolean } = {}
local pregunta: { [number]: number } = {} -- cuándo se puede volver a preguntar por él, si Roblox no contestó
function Fiesta.amigo(id: number): boolean
	if amigos[id] == nil and os.clock() > (pregunta[id] or 0) then
		pregunta[id] = os.clock() + 30
		task.spawn(function()
			local bien, si = pcall(function()
				return yo:IsFriendsWithAsync(id)
			end)
			if bien then
				amigos[id] = si == true
			end
		end)
	end
	return amigos[id] == true
end
local function donde(j: Player): Vector3?
	local r = if j.Character then j.Character:FindFirstChild("HumanoidRootPart") else nil
	return if r and r:IsA("BasePart") then r.Position else nil
end
-- ¿El mapa enseña dónde anda y te lleva con él? A tus compañeros, siempre. A un amigo que no va contigo, menos en la zona roja (o si viene
-- saliendo de una pelea ahí): serviría para cazarlo.
function Fiesta.seVe(j: Player): boolean
	if Config.juntos(yo, j) then
		return true
	end
	local p = donde(j)
	return p ~= nil and Sitios.zonaDe(p) ~= Config.ZonaRoja and j:GetAttribute("Expuesto") ~= true and Fiesta.amigo(j.UserId)
end

-- ===== Tus compañeros, debajo del menú =====
type Fila = { marco: Frame, fondo: Frame, dibujo: GuiObject, nombre: TextLabel, barra: Piezas.Barra }
local filas: { Fila } = {}
local van, alto = 0, 0
local VERDE, AMBAR, ROJO = Color3.fromRGB(104, 214, 92), Piezas.ORO, Color3.fromRGB(226, 44, 60)
local function fila(i: number): Fila
	local f = filas[i]
	if not f then
		local m = Piezas.marco(Interfaz.compania, UDim2.new(), UDim2.new())
		m.Name = "Companero"
		local fondo = Piezas.marco(m, UDim2.new(), UDim2.new(), Piezas.FONDO, 0.42) -- para que el nombre se lea sobre cualquier cosa
		fondo.ZIndex = 0
		local nombre = Piezas.texto(m, "", UDim2.new(), UDim2.new(), true)
		nombre.TextColor3, nombre.Name = ALIADO, "Nombre"
		local barra = Piezas.barra(m, UDim2.new(), UDim2.new(), VERDE)
		barra.marco.Name = "Vida"
		f = { marco = m, fondo = fondo, dibujo = Piezas.dibujo(m, "Espada", "", UDim2.new(), UDim2.new()), nombre = nombre, barra = barra }
		filas[i] = f
		alto = 0
	end
	return f
end
local function medir()
	alto = Interfaz.renglon
	for i, f in filas do
		f.marco.Size, f.marco.Position = UDim2.fromOffset(alto * 6.4, alto - 3), UDim2.fromOffset(0, (i - 1) * alto)
		f.fondo.Size, f.fondo.Position = UDim2.fromOffset(alto * 4.8, alto - 3), UDim2.fromOffset(alto * 0.5, -1)
		f.dibujo.Size, f.dibujo.Position = UDim2.fromOffset(alto - 4, alto - 4), UDim2.fromOffset(-1, 0)
		f.nombre.Size, f.nombre.Position = UDim2.fromOffset(alto * 5.3, alto * 0.54), UDim2.fromOffset(alto + 2, -1)
		f.barra.marco.Size, f.barra.marco.Position = UDim2.fromOffset(alto * 4.2, math.max(9, alto * 0.34)), UDim2.fromOffset(alto + 2, alto * 0.54)
	end
end
local function mirar()
	local n = 0
	for _, j in Players:GetPlayers() do
		if j ~= yo and Config.juntos(yo, j) then
			n += 1
			local f = fila(n)
			local h = if j.Character then j.Character:FindFirstChildOfClass("Humanoid") else nil
			local parte = if h then math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1) else 0
			local _, familia = Mano.enUso(j)
			Piezas.cambiar(f.dibujo, familia or "Espada", "")
			f.nombre.Text = j.DisplayName -- su nombre, tal cual
			f.nombre.TextColor3 = if parte > 0 then ALIADO else Piezas.GRIS
			f.barra.pon(parte)
			f.barra.color(if parte > 0.5 then VERDE elseif parte > 0.25 then AMBAR else ROJO)
			f.marco.Visible = true
		end
	end
	for i = n + 1, #filas do
		filas[i].marco.Visible = false
	end
	if n ~= van then
		van = n
		Interfaz.acompanar(n)
	end
	if alto ~= Interfaz.renglon then
		medir()
	end
end

-- ===== La tarjeta de quien te invita =====
-- Sale arriba, debajo de los anuncios, donde no llega el pulgar con que caminas. Espera su turno si hay otra, y se quita sola.
type Tarjeta = { de: number, marco: Frame, con: Enum.PreferredInput, escala: number }
local tarjeta: Tarjeta? = nil
local vistas: { [number]: boolean } = {} -- de quién ya la viste (aquí o en el menú)
local teclas = Instance.new("InputContext")
teclas.Name, teclas.Priority, teclas.Enabled = "Invitacion", 1150, false
local function tecla(nombre: string, k: Enum.KeyCode, si: boolean)
	local a, b = Instance.new("InputAction"), Instance.new("InputBinding")
	a.Name, a.Type, b.KeyCode = nombre, Enum.InputActionType.Bool, k
	b.Parent, a.Parent = a, teclas
	a.Pressed:Connect(function()
		local t = tarjeta
		if t and Interfaz.gui.Enabled and not Interfaz.escribe() then
			Fiesta.contestar(t.de, si)
		end
	end)
end
tecla("Acepta", Enum.KeyCode.Y, true)
tecla("Rechaza", Enum.KeyCode.N, false)
teclas.Parent = script.Parent

local function hacerTarjeta(j: Player, queda: number): Tarjeta
	local tactil, mando = UserInputService.PreferredInput == Enum.PreferredInput.Touch, UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local s = Interfaz.escala.Scale
	local k = if tactil then (if Interfaz.esCelular() then 1 else 1.35) / s else math.max(1, 0.85 / s) -- con el dedo, botones del tamaño de un dedo; en la tableta, todo un poco más grande
	local x, y, w = Interfaz.bajoLosAvisos(350 * k)
	local m = Piezas.marco(Interfaz.lienzo, UDim2.fromOffset(w, 62 * k), UDim2.fromOffset(x, y))
	m.Name, m.AnchorPoint, m.ZIndex = "Invitacion", Vector2.new(0.5, 0), 9
	Piezas.panel(m, Piezas.FONDO, 0.08, ALIADO)
	Piezas.dibujo(m, "Amigos", "👥", UDim2.fromOffset(40 * k, 40 * k), UDim2.fromOffset(6 * k, 9 * k))
	local botones = if mando then 0 else 108 * k
	local tw = w - 52 * k - botones - 8 * k
	local quien = Piezas.texto(m, j.DisplayName, UDim2.fromOffset(tw, 21 * k), UDim2.fromOffset(52 * k, 7 * k), true)
	quien.Text, quien.TextColor3, quien.Name = j.DisplayName, ALIADO, "Quien"
	Piezas.texto(m, "te invita a su fiesta", UDim2.fromOffset(tw, 16 * k), UDim2.fromOffset(52 * k, 28 * k), true).Name = "Que"
	local nota = Piezas.texto(m, if mando then "Abre el menú para contestar" else "Entre ustedes no se hacen daño", UDim2.fromOffset(tw, 12 * k), UDim2.fromOffset(52 * k, 44 * k), true)
	nota.TextColor3 = Piezas.CLARO
	if not mando then
		for i, q in { { "Aceptar", true, "Y" }, { "Rechazar", false, "N" } } :: { { any } } do
			local b = Piezas.boton(m, UDim2.fromOffset(46 * k, 46 * k), UDim2.fromOffset(w - botones + (i - 1) * 54 * k - 2 * k, 7 * k))
			b.Name = q[1]
			Piezas.panel(b, Piezas.HUECO, 0, if q[2] then VERDE else ROJO)
			Piezas.signo(b, q[2], UDim2.fromScale(0.56, 0.56), UDim2.fromScale(0.22, 0.22))
			if not tactil then
				Piezas.arcade(b, q[3], 9, UDim2.fromOffset(16, 14), UDim2.new(1, -15, 1, -14))
			end
			b.Activated:Connect(function()
				Efectos.sonido("boton")
				Fiesta.contestar(j.UserId, q[2])
			end)
		end
	end
	local resta = Piezas.marco(m, UDim2.new(1, 0, 0, 3), UDim2.new(0, 0, 1, -3), ALIADO) -- lo que le queda
	TweenService:Create(resta, TweenInfo.new(queda, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
	if not GuiService.ReducedMotionEnabled then
		m.Position = UDim2.fromOffset(x, y - 16)
		TweenService:Create(m, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(x, y) }):Play()
	end
	return { de = j.UserId, marco = m, con = UserInputService.PreferredInput, escala = s }
end
-- Se venció. Si no la alcanzó a ver (le estaban hablando, o entraba un jefe), que por lo menos se entere.
local function vencida(id: number)
	local j = Players:GetPlayerByUserId(id)
	if j and not vistas[id] and not Config.juntos(yo, j) then
		Interfaz.avisar(`{j.DisplayName} te invitó a su fiesta · Ya se venció. Invita tú: Menú → Mapa → Amigos`, "nivel", "fiesta")
	end
	meInvitan[id], vistas[id] = nil, nil
end
local function mirarTarjeta()
	for id, hasta in table.clone(meInvitan) do
		if os.clock() > hasta then
			vencida(id)
		end
	end
	local j, queda = Fiesta.invitacion()
	local t = tarjeta
	local era = if t then t.de else 0
	if t and (not j or j.UserId ~= t.de or t.con ~= UserInputService.PreferredInput or t.escala ~= Interfaz.escala.Scale) then
		t.marco:Destroy()
		tarjeta, teclas.Enabled = nil, false
		t = nil
	end
	if j and not t and Interfaz.gui.Enabled then
		tarjeta, teclas.Enabled = hacerTarjeta(j, queda), true
		vistas[j.UserId] = true
		if era ~= j.UserId then -- (si sólo cambió de aparato, es la misma)
			Efectos.sonido("encanto")
		end
	elseif t then -- cambió lo que hay arriba (un anuncio, la barra del jefe): se acomoda
		local x, y = Interfaz.bajoLosAvisos(t.marco.Size.X.Offset)
		if math.abs(t.marco.Position.X.Offset - x) + math.abs(t.marco.Position.Y.Offset - y) > 20 then
			t.marco.Position = UDim2.fromOffset(x, y)
		end
	end
end

function Fiesta.iniciar()
	Remotos.Fiesta.OnClientEvent:Connect(function(que: string, id: number, dura: number?)
		if que == "invita" then
			meInvitan[id], vistas[id] = os.clock() + (dura or F.Invitacion), nil
			local j, enMenu = Players:GetPlayerByUserId(id), Interfaz.desvio
			if j and enMenu then -- con el menú abierto no se ve la tarjeta
				vistas[id] = enMenu(Idioma.di(`{j.DisplayName} te invita a su fiesta · Menú → Mapa → Amigos`), "bien")
			end
		elseif que == "quita" then
			local hasta = meInvitan[id]
			if hasta and hasta - os.clock() < 2 then -- el servidor la vio vencer primero
				vencida(id)
			else
				meInvitan[id], vistas[id] = nil, nil
			end
		elseif que == "espera" then
			espero[id] = os.clock() + (dura or F.Invitacion)
		elseif que == "contesto" then
			espero[id] = nil
		end
	end)
	Firme.cada(0.15, function()
		mirar()
		mirarTarjeta()
	end)
end

return Fiesta
