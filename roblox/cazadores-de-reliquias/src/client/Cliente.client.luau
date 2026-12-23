--!strict
-- Arranque del cliente: controles (PC, celular y mando), apuntado y conexión con efectos, escenas y pantalla.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Botin = require(Compartido:WaitForChild("Botin"))
local Habilidades = require(Compartido:WaitForChild("Habilidades"))
local Remotos = require(Compartido:WaitForChild("Remotos"))
local Efectos = require(script.Parent:WaitForChild("Efectos"))
local Animaciones = require(script.Parent:WaitForChild("Animaciones"))
local Visuales = require(script.Parent:WaitForChild("Visuales"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Menu = require(script.Parent:WaitForChild("Menu"))
local Cine = require(script.Parent:WaitForChild("Cine"))
local Escenas = require(script.Parent:WaitForChild("Escenas"))

local yo = Players.LocalPlayer
local recargas: { [string]: { fin: number, total: number } } = {}
local ritmo = 0 -- hasta cuándo no se puede usar otra habilidad
local girarHasta = 0
local mirar = Vector3.new(0, 0, -1)

local function miCuerpo(): (Model?, BasePart?, Humanoid?)
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if c and r and r:IsA("BasePart") and h and h.Health > 0 then
		return c, r, h
	end
	return nil, nil, nil
end

-- ===== Mover el propio personaje (esquivas, embestidas y empujones) =====
local function impulso(velocidad: Vector3, duracion: number)
	local _, r = miCuerpo()
	if not r then
		return
	end
	local a = r:FindFirstChild("ImpulsoAnclaje")
	if not (a and a:IsA("Attachment")) then
		local nuevo = Instance.new("Attachment")
		nuevo.Name = "ImpulsoAnclaje"
		nuevo.Parent = r
		a = nuevo
	end
	local viejo = r:FindFirstChild("Impulso")
	if viejo then
		viejo:Destroy()
	end
	local v = Instance.new("LinearVelocity")
	v.Name = "Impulso"
	v.Attachment0 = a :: Attachment
	v.RelativeTo = Enum.ActuatorRelativeTo.World
	v.MaxForce = 1e6
	v.VectorVelocity = velocidad
	v.Parent = r
	task.delay(duracion, function()
		if v.Parent then
			v:Destroy()
			r.AssemblyLinearVelocity = Vector3.new(velocidad.X * 0.12, math.min(r.AssemblyLinearVelocity.Y, 20), velocidad.Z * 0.12)
		end
	end)
end

-- ===== Apuntar =====
local rayos = RaycastParams.new()
rayos.FilterType = Enum.RaycastFilterType.Include

-- El rival más conveniente enfrente: cerca y hacia donde miro.
local function rivalCercano(pos: Vector3, frente: Vector3, alcance: number): Vector3?
	local mejor, puntos = nil :: Vector3?, math.huge
	local function probar(p: Vector3)
		local hacia = Vector3.new(p.X - pos.X, 0, p.Z - pos.Z)
		local d = hacia.Magnitude
		if d > 0.1 and d < alcance then
			local alineado = hacia.Unit:Dot(frente)
			if alineado > 0.2 or d < 10 then
				local nota = d * (1.6 - alineado)
				if nota < puntos then
					mejor, puntos = p, nota
				end
			end
		end
	end
	local enemigos = workspace:FindFirstChild("Enemigos")
	if enemigos then
		for _, e in enemigos:GetChildren() do
			if e:IsA("BasePart") and e:GetAttribute("Caida") == nil then
				probar(e.Position)
			end
		end
	end
	if Config.dentro(Config.ZonaRoja, pos) then
		for _, j in Players:GetPlayers() do
			local c = j.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if j ~= yo and r and r:IsA("BasePart") and h and h.Health > 0 and Config.dentro(Config.ZonaRoja, r.Position) then
				probar(r.Position)
			end
		end
	end
	return mejor
end

local function apuntar(r: BasePart, alcance: number): Vector3
	local cam = workspace.CurrentCamera
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and cam then
		local m = UserInputService:GetMouseLocation()
		local rayo = cam:ViewportPointToRay(m.X, m.Y)
		local mapa = workspace:FindFirstChild("Mapa")
		if mapa then
			rayos.FilterDescendantsInstances = { mapa }
			local choque = workspace:Raycast(rayo.Origin, rayo.Direction * 500, rayos)
			if choque then
				return choque.Position
			end
		end
		return r.Position + rayo.Direction * 60
	end
	-- celular y mando: mira automática suave
	local frente = r.CFrame.LookVector
	return rivalCercano(r.Position, frente, math.max(alcance, 16) + 6) or r.Position + frente * math.max(alcance * 0.7, 10)
end

-- ===== Usar habilidades =====
local function usar(tipo: string, i: number)
	local c, r = miCuerpo()
	local familia, rareza = Interfaz.equipada(tipo)
	if not familia and tipo == "poder" then
		Interfaz.avisar("Aún no tienes poderes: abre cofres o vence jefes", "mal")
	end
	if not c or not r or not familia or yo:GetAttribute("Jalando") ~= nil or Cine.dirigiendo() then
		return
	end
	local h = Habilidades.Familias[familia].habilidades[i]
	local ahora = os.clock()
	local rec = recargas[familia .. i]
	if ahora < ritmo or (rec and ahora < rec.fin) then
		return
	end
	if i > Interfaz.num("Abre" .. familia) then
		Interfaz.avisar(`🔒 {h.nombre} se desbloquea con {Habilidades.Familias[familia].corto} en nivel {Config.nivelQuePide(rareza, i, 0)}`, "mal")
		return
	end
	if Interfaz.num("Energia") < h.energia then
		Interfaz.avisar("⚡ Sin energía", "mal")
		recargas[familia .. i] = { fin = ahora + 0.4, total = 0.4 }
		return
	end
	local punto = apuntar(r, h.alcance)
	local espera = h.espera * Botin.Rarezas[rareza].espera
	recargas[familia .. i] = { fin = ahora + espera, total = espera }
	ritmo = ahora + 0.28
	local hacia = Vector3.new(punto.X - r.Position.X, 0, punto.Z - r.Position.Z)
	if hacia.Magnitude > 0.1 then
		mirar = hacia.Unit
		girarHasta = ahora + 0.3
	end
	Animaciones.tocar(c, h.pose, Interfaz.rework(familia, i) > 0, h.retraso) -- la animación propia empieza ya, sin esperar al servidor
	Remotos.Usar:FireServer(tipo, i, punto)
end

local function esquivar()
	local c, r, h = miCuerpo()
	local rec = recargas.Esquivar
	if not c or not r or not h or h.WalkSpeed < 1 or Cine.dirigiendo() or (rec and os.clock() < rec.fin) then
		return
	end
	if Interfaz.num("Energia") < Config.Esquivar.Costo then
		Interfaz.avisar("⚡ Sin energía", "mal")
		return
	end
	recargas.Esquivar = { fin = os.clock() + Config.Esquivar.Espera, total = Config.Esquivar.Espera }
	local dir = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection.Unit else r.CFrame.LookVector
	mirar, girarHasta = Vector3.new(dir.X, 0, dir.Z).Unit, os.clock() + 0.25
	impulso(mirar * Config.Esquivar.Velocidad, Config.Esquivar.Duracion)
	Animaciones.tocar(c, "Esquivar")
	Remotos.Esquivar:FireServer()
end

-- ===== Controles =====
local contexto = Instance.new("InputContext")
contexto.Name = "Combate"
contexto.Priority = 1000
local function accion(nombre: string, teclas: { Enum.KeyCode }, ui: GuiButton?): InputAction
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	for _, t in teclas do
		local b = Instance.new("InputBinding")
		b.KeyCode = t
		b.Parent = a
	end
	if ui then
		local b = Instance.new("InputBinding")
		b.UIButton = ui
		b.Parent = a
	end
	a.Parent = contexto
	return a
end

local function escribiendo(): boolean
	local chat = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") -- la caja del chat no sale en GetFocusedTextBox
	return UserInputService:GetFocusedTextBox() ~= nil or (chat ~= nil and chat.IsFocused)
end
-- GetGuiObjectsAtPosition devuelve también lo que está dentro de algo escondido o apagado.
local function seVe(g: GuiObject): boolean
	local x: Instance? = g
	while x do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		elseif x:IsA("LayerCollector") then
			return x.Enabled
		end
		x = x.Parent
	end
	return false
end
-- Un clic sobre un botón de la pantalla no debe contar como espadazo.
local function sobreBoton(): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return false
	end
	local raton = UserInputService:GetMouseLocation()
	local cam = workspace.CurrentCamera
	if cam and raton.Y > cam.ViewportSize.Y - 72 and math.abs(raton.X - cam.ViewportSize.X / 2) < 330 then
		return true -- está sobre la barra de objetos de Roblox
	end
	local m = raton - GuiService:GetGuiInset()
	for _, g in (yo:WaitForChild("PlayerGui") :: PlayerGui):GetGuiObjectsAtPosition(m.X, m.Y) do
		if g:IsA("GuiButton") and seVe(g) then
			return true
		end
	end
	return false
end

local B = Interfaz.botones
local BOTONES: { [string]: { GuiButton } } = { arma = B.arma, poder = B.poder }
local K = Enum.KeyCode
-- El clic (o R2, más abajo) usa el golpe básico de lo que llevas en la mano; cada ataque tiene además su propia tecla y botón.
local basico = accion("Basico", { K.MouseLeftButton })
local ataques: { { tipo: string, i: number, a: InputAction } } = {}
for tipo, teclas in { arma = { false, K.Q, K.E, K.R }, poder = { K.Z, K.X, K.C, K.V } } :: { [string]: { any } } do
	for i = 1, 4 do
		local nombre = (if tipo == "arma" then "Arma" else "Poder") .. i
		table.insert(ataques, { tipo = tipo, i = i, a = accion(nombre, if teclas[i] then { teclas[i] } else {}, BOTONES[tipo][i]) })
	end
end
local mando = { accion("Mando2", { K.ButtonX }), accion("Mando3", { K.ButtonY }), accion("Mando4", { K.ButtonL2 }) }
local cambio = accion("Cambiar", { K.F })
local esquiva = accion("Esquivar", { K.LeftShift }, B.esquivar)
local menu = accion("Menu", { K.M }, B.menu)
-- Con mando y el menú abierto, la cruceta lo recorre y B lo cierra.
local mandoB, mandoMenu = accion("MandoB", { K.ButtonB }), accion("MandoMenu", { K.DPadDown })
contexto.Parent = yo:WaitForChild("PlayerScripts")

local atacando: string? = nil -- "arma" o "poder" mientras se mantiene el golpe básico
local function golpear()
	local mano = Interfaz.enMano()
	if mano == "objeto" then
		return -- con un objeto en la mano, el clic lo usa (lo hace la barra de Roblox)
	end
	if escribiendo() or Menu.abierto() or (sobreBoton() and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
		return
	end
	atacando = mano
	usar(mano, 1)
end
local function dejarDeGolpear()
	atacando = nil
end
basico.Pressed:Connect(golpear)
basico.Released:Connect(dejarDeGolpear)
UserInputService.WindowFocusReleased:Connect(dejarDeGolpear) -- si cambias de ventana sin soltar el botón
for _, q in ataques do
	q.a.Pressed:Connect(function()
		if not escribiendo() and not Menu.abierto() then
			if q.i == 1 then
				atacando = q.tipo
			end
			usar(q.tipo, q.i)
		end
	end)
	if q.i == 1 then
		q.a.Released:Connect(dejarDeGolpear)
	end
end
for i, a in mando do
	a.Pressed:Connect(function()
		if not Menu.abierto() then
			usar(if Interfaz.enMano() == "poder" then "poder" else "arma", i + 1)
		end
	end)
end
cambio.Pressed:Connect(function()
	if not escribiendo() then
		Efectos.sonido("chasquido", nil, 1.3)
		Remotos.Cambiar:FireServer()
	end
end)
esquiva.Pressed:Connect(function()
	if not escribiendo() then
		esquivar()
	end
end)
local function alternarMenu()
	if not escribiendo() and not Cine.dirigiendo() then
		Efectos.sonido("boton")
		Menu.alternar()
	end
end
menu.Pressed:Connect(alternarMenu)
mandoMenu.Pressed:Connect(function()
	if not Menu.abierto() then
		alternarMenu()
	end
end)
mandoB.Pressed:Connect(function()
	if Menu.abierto() then
		alternarMenu()
	else
		esquivar()
	end
end)

-- ===== Sacar un arma escondida =====
-- Mientras jalas, el clic, la barra espaciadora, el gatillo o el botón grande cuentan como jalón.
local jalar = Instance.new("InputContext")
jalar.Name = "Jalar"
jalar.Priority = 2000
jalar.Sink = true -- que esas teclas no salten ni ataquen
jalar.Enabled = false
local function teclaDeJalon(nombre: string, teclas: { Enum.KeyCode }, ui: GuiButton): InputAction
	local a = accion(nombre, teclas, ui)
	a.Parent = jalar
	return a
end
local jalon = teclaDeJalon("Jalon", { K.MouseLeftButton, K.Space, K.ButtonX }, Interfaz.jalonBoton)
local rendirse = teclaDeJalon("Soltar", { K.Q, K.ButtonB }, Interfaz.soltarBoton)
jalar.Parent = yo:WaitForChild("PlayerScripts")

local tirando: { id: string, piedra: BasePart, agarre: Vector3, color: Color3 }? = nil
local function terminarJalon()
	tirando = nil
	jalar.Enabled = false
	Interfaz.jalando(false)
end
-- En las escenas estorba todo: nuestra pantalla, la de Roblox y los botones de moverse.
local function pantallaLimpia(si: boolean)
	Interfaz.gui.Enabled = not si
	Interfaz.despejar("escena", si)
end
local function empezarJalon(id: string)
	local mapa = workspace:FindFirstChild("Mapa")
	local c, r, h = miCuerpo()
	local piedra: BasePart? = nil
	for _, p in (if mapa then mapa:GetChildren() else {}) :: { Instance } do
		if p:GetAttribute("Escondida") == id and p:IsA("BasePart") then
			piedra = p
		end
	end
	if not piedra or not c or not r or not h then
		Remotos.Jalar:FireServer(false)
		return
	end
	Menu.cerrar()
	local agarre = Visuales.agarre(piedra)
	-- de pie sobre la piedra, detrás del arma y mirando hacia la entrada
	local alto = if h.RigType == Enum.HumanoidRigType.R6 then 3 else h.HipHeight + r.Size.Y / 2
	local pies = piedra.CFrame * CFrame.new(0, piedra.Size.Y / 2, -1.65)
	c:PivotTo(CFrame.lookAt(pies.Position + Vector3.new(0, alto + 0.1, 0), pies.Position + Vector3.new(0, alto + 0.1, 0) - piedra.CFrame.LookVector))
	r.AssemblyLinearVelocity = Vector3.zero
	tirando = { id = id, piedra = piedra, agarre = agarre, color = Habilidades.Familias[id].color }
	atacando = nil
	jalar.Enabled = true
	pantallaLimpia(true)
	Interfaz.acciones.Visible = false
	Interfaz.jalando(true)
	Animaciones.repetir(c, "Jalar")
	Cine.jalar(piedra, agarre)
	Efectos.sonido("retumbo", agarre, 1.2, 0.7)
end
local function darJalon()
	local t = tirando
	if t then
		Remotos.Jalar:FireServer(true)
		Interfaz.golpeJalon()
		Escenas.toque(t.agarre, t.color, Interfaz.num("Jalon"))
	end
end
jalon.Pressed:Connect(darJalon)
-- El gatillo derecho no llega a las acciones: los controles de Roblox se lo quedan para activar herramientas. Se escucha directo.
UserInputService.InputBegan:Connect(function(x)
	if x.KeyCode == K.ButtonR2 then
		if tirando then
			darJalon()
		else
			golpear()
		end
	end
end)
UserInputService.InputEnded:Connect(function(x)
	if x.KeyCode == K.ButtonR2 then
		dejarDeGolpear()
	end
end)
rendirse.Pressed:Connect(function()
	if tirando then
		Remotos.Jalar:FireServer(false)
	end
end)
yo:GetAttributeChangedSignal("Jalon"):Connect(function()
	local t = tirando
	if t then
		Visuales.jalarPiedra(t.id, Interfaz.num("Jalon"))
	end
end)
Remotos.Escondida.OnClientEvent:Connect(function(que: string, id: any)
	if que == "faltan" then
		Interfaz.requisitos(id)
	elseif que == "inicio" then
		empezarJalon(id)
	elseif que == "soltar" then
		local t = tirando
		terminarJalon()
		Cine.soltar()
		pantallaLimpia(false)
		Interfaz.acciones.Visible = true
		if t then
			Visuales.quitarPiedra(t.id) -- vuelve a su lugar en la siguiente revisión
			Efectos.sonido("choque", t.agarre, 0.6)
		end
	end
end)

-- ===== Lo que manda el servidor =====
local function personajeDe(id: unknown): Model?
	local j = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
	return if j then j.Character else nil
end
local vencidoPor: string? = nil -- quién me venció (llega justo después de caer)

local RECIBIR: { [string]: (any) -> () } = {
	habilidad = function(d)
		local quien = personajeDe(d.quien)
		local h = Habilidades.Familias[d.familia].habilidades[d.indice]
		if quien and quien ~= yo.Character then
			Animaciones.tocar(quien, h.pose, d.rework > 0, h.retraso)
		end
		Efectos.habilidad(d.familia, d.indice, d.rareza, d.pos, d.dir, d.punto, d.largo, quien, d.rework, d.quien == yo.UserId)
	end,
	proyectil = function(d)
		Efectos.proyectil(d.id, d.familia, d.pos, d.dir, d.velocidad, d.alcance, d.tamano, d.rework or 0)
	end,
	fin = function(d)
		Efectos.terminar(d.id)
	end,
	explosion = function(d)
		Efectos.explosion(d.familia, d.pos, d.radio, d.grande)
	end,
	dano = function(d)
		local aMi = d.quien == yo.UserId
		Efectos.dano(d.pos, d.cantidad, d.ventaja, d.familia, aMi)
		Efectos.sonido("golpe", d.pos, if aMi then 0.8 else 1.1)
		local herido = personajeDe(d.quien)
		if herido then
			Animaciones.tocar(herido, "Herido")
		end
		if aMi then
			Efectos.sacudir(0.35)
		end
	end,
	grieta = function(d)
		Efectos.grieta(d.familia, d.pos, d.dir, d.largo, d.ancho)
	end,
	remate = function(d)
		Efectos.remate(d.familia, d.rareza, d.pos, d.dir)
	end,
	despertar = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.tocar(quien, "Alzar", true)
		end
		Efectos.despertar(d.familia, d.pos)
	end,
	objeto = function(d)
		local quien = personajeDe(d.quien)
		if quien then
			Animaciones.tocar(quien, "Beber")
		end
		Efectos.objeto(d.pos, d.objeto, Config.Objetos[d.objeto].color)
	end,
	estado = function(d)
		Efectos.estado(d.pos, d.efecto, d.dur)
	end,
	esquivar = function(d)
		local quien = personajeDe(d.quien)
		if quien and quien ~= yo.Character then
			Animaciones.tocar(quien, "Esquivar")
		end
		Efectos.esquivar(d.pos)
	end,
	aviso = function(d)
		Efectos.aviso(d.pos, d.radio, d.dur)
	end,
	avisoLinea = function(d)
		Efectos.avisoLinea(d.pos, d.dir, d.largo, d.ancho, d.dur)
	end,
	gesto = function(d)
		Visuales.gesto(d.raiz, d.gesto, d.dur)
		if d.gesto == "carga" or d.gesto == "alzar" then
			Efectos.sonido("rugido", (d.raiz and d.raiz.Position) or nil, 0.9)
		end
	end,
	reliquia = function(d)
		Efectos.reliquia(d.familia, d.pos, d.nuevo)
	end,
	vincular = function(d)
		Escenas.vincular(personajeDe(d.quien), d.familia, d.rareza, d.pos, d.quien == yo.UserId)
	end,
	sacar = function(d)
		local propio = d.quien == yo.UserId
		if propio then
			terminarJalon()
			Visuales.quitarPiedra(d.familia)
			pantallaLimpia(true)
			Cine.fogonazo(Color3.new(1, 1, 1), 0.55)
			if d.piedra then
				Cine.sacar(d.piedra, function()
					pantallaLimpia(false)
					Interfaz.acciones.Visible = true
				end)
			else
				Cine.soltar()
				pantallaLimpia(false)
				Interfaz.acciones.Visible = true
			end
		end
		if d.piedra then
			Escenas.sacar(personajeDe(d.quien), d.familia, d.rareza, d.piedra, propio)
		end
	end,
	caida = function(d)
		local quien = personajeDe(d.quien)
		if d.quien == yo.UserId then
			vencidoPor = nil
			task.delay(0.12, function() -- si fue otro jugador, su nombre llega enseguida
				Cine.derrota(vencidoPor)
			end)
		end
		if quien then
			Escenas.caida(quien, d.familia, d.pos)
		end
	end,
	victoria = function(d)
		local icono, meme = Escenas.meme(d.meme)
		if d.victima == yo.UserId then
			local j = Players:GetPlayerByUserId(d.quien)
			vencidoPor = if j then j.DisplayName else nil
		end
		Efectos.meme(d.meme, d.pos)
		Escenas.victoria(d.pos, icono)
		if d.quien == yo.UserId then
			local familia = Interfaz.equipada(if Interfaz.enMano() == "poder" then "poder" else "arma")
			Cine.victoria(d.nombre, meme, if familia then Habilidades.Familias[familia].color else Color3.fromRGB(255, 205, 80))
		end
	end,
	nivel = function(d)
		Efectos.nivel(d.pos)
	end,
	cofre = function(d)
		Efectos.cofre(d.pos, Config.Cofres[d.tipo].color)
	end,
}
Remotos.Efecto.OnClientEvent:Connect(function(tipo: string, d: any)
	local fn = RECIBIR[tipo]
	if fn then
		fn(d)
	end
end)
Remotos.Aviso.OnClientEvent:Connect(Interfaz.avisar)
Remotos.Inventario.OnClientEvent:Connect(function(reliquias: { [string]: number }, piezas: { string })
	Menu.inventario(reliquias, piezas)
	Visuales.inventario(reliquias)
end)
Remotos.Botin.OnClientEvent:Connect(Interfaz.botin)
Remotos.Impulso.OnClientEvent:Connect(impulso)

-- ===== Personaje =====
local function alAparecer(c: Model)
	local h = c:WaitForChild("Humanoid") :: Humanoid
	local function vida()
		Interfaz.vida(h.Health, h.MaxHealth)
	end
	h.HealthChanged:Connect(vida)
	h:GetPropertyChangedSignal("MaxHealth"):Connect(vida)
	vida()
	terminarJalon()
	Cine.revivir()
	pantallaLimpia(false)
	Interfaz.acciones.Visible = not Menu.abierto()
end
yo.CharacterAdded:Connect(alAparecer)
if yo.Character then
	task.spawn(alAparecer, yo.Character)
end

Efectos.iniciar()
Animaciones.iniciar()
Visuales.iniciar()
if Remotos.Probar then
	task.delay(5, Interfaz.avisar, "🧪 Estás en Studio: abre el menú → Pruebas para verlo todo rápido", "nivel")
end

RunService.PreRender:Connect(function()
	if atacando then
		if Menu.abierto() or escribiendo() then
			atacando = nil -- el chat se traga el aviso de que soltaste la tecla
		else
			usar(atacando, 1)
		end
	end
	Interfaz.refrescarRanuras(recargas)
	-- mirar hacia donde se ataca
	local _, r, h = miCuerpo()
	if r and h then
		local girando = os.clock() < girarHasta
		if h.AutoRotate == girando then
			h.AutoRotate = not girando
		end
		if girando then
			r.CFrame = CFrame.lookAt(r.Position, r.Position + mirar)
		end
	end
end)

-- Cofres: apaga el brillo mientras no se pueden abrir.
local function cofres()
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then
		return
	end
	local ahora = workspace:GetServerTimeNow()
	for _, c in mapa:GetChildren() do
		local id = c:GetAttribute("CofreId")
		if type(id) == "string" then
			local hora = yo:GetAttribute("Cofre_" .. id)
			local vacio = type(hora) == "number" and (id == "elegido" or hora > ahora)
			local cierre, prompt = c:FindFirstChild("Cierre"), c:FindFirstChildOfClass("ProximityPrompt")
			if cierre and cierre:IsA("BasePart") then
				cierre.Transparency = if vacio then 1 else 0
				local l = cierre:FindFirstChildOfClass("PointLight")
				if l then
					l.Enabled = not vacio
				end
			end
			if prompt then
				prompt.Enabled = not vacio
			end
		end
	end
end

-- La forja y el altar del refugio abren su parte del menú.
for lugar, q in { Forja = { "Forjar", "Mejoras" }, AltarPoderes = { "Vincular", "Poderes" } } :: { [string]: { string } } do
	task.spawn(function()
		local mapa = workspace:WaitForChild("Mapa")
		local p: Instance? = nil
		while not p do -- hay varias piezas con el mismo nombre: sólo una tiene el letrero
			for _, x in mapa:GetChildren() do
				if x.Name == lugar then
					p = p or x:FindFirstChild(q[1])
				end
			end
			if not p then
				task.wait(0.5)
			end
		end
		if p and p:IsA("ProximityPrompt") then
			p.Triggered:Connect(function()
				Efectos.sonido("boton")
				Menu.abrir(q[2])
			end)
		end
	end)
end

local zonaActual = ""
while true do
	local _, r = miCuerpo()
	local pos = if r then r.Position else nil
	Interfaz.flecha(pos)
	cofres()
	if pos then
		local nombre, batalla = "", false
		for _, z in { Config.Pueblo, Config.ZonaRoja, Config.Templo, Config.Tumba, Config.Campo, Config.Ruinas } do
			if Config.dentro(z, pos) then
				nombre, batalla = z.nombre, z ~= Config.Pueblo and z ~= Config.Ruinas
				break
			end
		end
		if nombre ~= "" and nombre ~= zonaActual then
			zonaActual = nombre
			Interfaz.zona(nombre, batalla)
			Efectos.musica(if batalla then "batalla" else "exploracion")
		end
		local jefe: Instance? = nil
		local enemigos = workspace:FindFirstChild("Enemigos")
		for _, tipo in Config.OrdenJefes do
			local info = Config.Enemigos[tipo].jefe
			if enemigos and info and Config.dentro(info.zona, pos) then
				jefe = enemigos:FindFirstChild(tipo)
			end
		end
		if jefe then
			Interfaz.jefe(jefe.Name, (jefe:GetAttribute("Vida") :: number?) or 0, (jefe:GetAttribute("VidaMax") :: number?) or 1)
		else
			Interfaz.jefe(nil, 0, 1)
		end
	end
	task.wait(0.25)
end
