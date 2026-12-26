-- Los letreros de «usar» (altar, forja, armas escondidas, puertas) pintados por el juego: salen al acercarse, hay que mantenerlos apretados
-- lo que piden, tocarlos no es un golpe y se quitan con el menú.
vestir("JefeAlba")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Iconos = M.modulo("ReplicatedStorage/Compartido/Iconos")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
cam.ViewportSize = { X = 896, Y = 414 }
UIS.PreferredInput = M.Enum.PreferredInput.Touch
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local usos = contarUsos()

local todos, malos = {}, {}
for _, x in M.workspace:GetDescendants() do
	if x.ClassName == "ProximityPrompt" then
		table.insert(todos, x)
		if x.Style.Name ~= "Custom" or not Iconos.lugar(x:GetAttribute("Icono") or "") then table.insert(malos, `{x.ActionText} ({x:GetAttribute("Icono")})`) end
	end
end
revisar("Todos los letreros los pinta el juego y cada uno trae un icono que existe", #todos >= 14 and #malos == 0, `{#todos} letreros; {table.concat(malos, ", ")}`)

local function busca(f) for _, x in M.workspace.Mapa:GetChildren() do if f(x) then return x end end return nil end
local function con(nombre) return busca(function(x) return x.Name == nombre and x:FindFirstChildOfClass("ProximityPrompt") ~= nil end) end
local function vistos(quien) -- los que se ven: { accion, cosa, cuadro del botón en la ventana }
	local r = {}
	for _, g in (quien or j).PlayerGui:GetDescendants() do
		if g.ClassName == "BillboardGui" and g.Name == "Letrero" then
			local t = {}
			for _, l in g:GetDescendants() do if l.ClassName == "TextLabel" and l.Text ~= "" then table.insert(t, l) end end
			table.insert(r, { g = g, textos = t })
		end
	end
	return r
end
local function dice(v, t) for _, l in v.textos do if l.Text == t then return l end end return nil end
local function junto(quien, p, lejos)
	local d = p.CFrame.LookVector * (lejos or 9)
	teletransportar(quien, p.Position.X + d.X, p.Position.Z + d.Z)
	mirar(quien, p.Position)
	M.avanzar(1)
end
-- dónde está en la ventana: el botón entero
local function boton(quien)
	local v = vistos(quien)[1]
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	if not v then return nil end
	for px = 0, cam.ViewportSize.X, 4 do
		for py = 0, cam.ViewportSize.Y, 4 do
			if M.botonPegado(quien, px, py) then x0, y0, x1, y1 = math.min(x0, px), math.min(y0, py), math.max(x1, px), math.max(y1, py) end
		end
	end
	return if x1 > x0 then { x = (x0 + x1) / 2, y = (y0 + y1) / 2, w = x1 - x0 + 4, h = y1 - y0 + 4 } else nil
end
local menu = j.PlayerGui.Menu

-- el altar, con el dedo
revisar("Lejos de todo no hay ningún letrero", #vistos() == 0)
local altar = con("AltarPoderes")
teletransportar(j, altar.Position.X + 9, altar.Position.Z) mirar(j, altar.Position) M.avanzar(1)
local v = vistos()
local l = v[1] and dice(v[1], "Elegir poder")
revisar("Junto al altar sale su letrero, con letra de pixeles", #v == 1 and l ~= nil and l.Font.Name == "Arcade" and dice(v[1], "Altar de poderes") ~= nil, `{#v} letreros`)
local q = boton(j)
revisar("Es de buen tamaño para el dedo y más chico que el de Roblox", q ~= nil and q.h >= 44 and q.h <= 72 and q.w <= 340, q and `{q.w}×{q.h}`)
local antes = usos(j)
local dedo = M.dedo(j, q.x, q.y)
M.avanzar(0.1) dedo.soltar() M.avanzar(0.4)
revisar("Tocarlo abre el menú y no cuenta como golpe", menu.Enabled and menu:FindFirstChild("Raiz") ~= nil and usos(j) == antes)
M.avanzar(0.3)
revisar("Con el menú abierto no hay letreros encima", #vistos() == 0)
M.pulsar(j, "Menu") M.avanzar(0.6)
revisar("Al cerrarlo vuelve a salir", #vistos() == 1 and not menu.Enabled)
teletransportar(j, 0, 60) M.avanzar(0.6)
revisar("Al alejarse se quita", #vistos() == 0)

-- el arma escondida sólo enseña su sombra
local piedra = busca(function(x) return x:GetAttribute("Escondida") == "Alba" end)
junto(j, piedra) M.avanzar(1)
local negro, suyo = false, Iconos.lugar("Alba")
for _, x in vistos()[1].g:GetDescendants() do if x.ClassName == "ImageLabel" and x.ImageColor3.R < 0.05 and x.ImageRectOffset.X == suyo.X and x.ImageRectOffset.Y == suyo.Y then negro = true end end
revisar("El de un arma escondida sólo enseña su silueta", dice(vistos()[1], "Sacar") ~= nil and negro)

-- una puerta: hay que mantenerlo apretado
local puerta = busca(function(x) local p = x:FindFirstChildOfClass("ProximityPrompt") return p ~= nil and p:GetAttribute("Icono") == "JefeAutomata" end)
local function lleno()
	local mejor = 0
	for _, x in vistos()[1].g:GetDescendants() do
		if x.ClassName == "Frame" and x.ZIndex == 0 and math.abs(x.BackgroundTransparency - 0.35) < 0.01 then mejor = math.max(mejor, x.Size.X.Scale) end
	end
	return mejor
end
teletransportar(j, puerta.Position.X, puerta.Position.Z + 8) mirar(j, puerta.Position) M.avanzar(1)
revisar("La puerta dice a dónde lleva y de qué nivel es", #vistos() == 1 and dice(vistos()[1], "Bajar") ~= nil and dice(vistos()[1], "La Fundición Hundida (nivel 16)") ~= nil)
q = boton(j)
local aqui = raiz(j).Position
dedo = M.dedo(j, q.x, q.y) M.avanzar(0.2)
local medio = lleno()
dedo.soltar() M.avanzar(1.5)
revisar("Un toque corto no cruza, y se ve cuánto falta", (raiz(j).Position - aqui).Magnitude < 5 and medio > 0.2 and medio < 0.9 and lleno() < 0.05, `llenó {math.floor(medio * 100)} %`)
dedo = M.dedo(j, q.x, q.y) M.avanzar(0.6) dedo.soltar() M.avanzar(1.5)
revisar("Mantenerlo apretado sí cruza", (raiz(j).Position - aqui).Magnitude > 300)
M.avanzar(2)

M.salir(j) M.avanzar(1)

-- en computadora: la tecla, y el clic sobre el letrero no es un espadazo
cam.ViewportSize = { X = 1366, Y = 768 }
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
local k = M.entrar("Beto")
robot(k)
M.avanzar(3)
local forja = con("Forja")
teletransportar(k, forja.Position.X, forja.Position.Z + 9) mirar(k, forja.Position) M.avanzar(1)
revisar("En computadora enseña su tecla", #vistos(k) == 1 and dice(vistos(k)[1], "T") ~= nil and dice(vistos(k)[1], "Mejorar") ~= nil)
q = boton(k)
antes = usos(k)
M.clic(k, q.x, q.y) M.avanzar(0.4)
revisar("El clic sobre el letrero no es un espadazo", usos(k) == antes)
M.clic(k, q.x, q.y + 200) M.avanzar(0.4)
revisar("…y fuera de él sí", usos(k) == antes + 1, `{usos(k) - antes} golpes`)
M.usar(k) M.avanzar(0.4)
revisar("Con la tecla también se abre", k.PlayerGui.Menu.Enabled)
M.pulsar(k, "Menu") M.avanzar(0.5)

-- con mando sale el botón que toca
UIS.PreferredInput = M.Enum.PreferredInput.Gamepad
teletransportar(k, 0, 60) M.avanzar(0.5)
teletransportar(k, forja.Position.X, forja.Position.Z + 9) M.avanzar(1)
local mando = false
for _, x in vistos(k)[1].g:GetDescendants() do if x.ClassName == "ImageLabel" and string.find(x.Image, "DPadUp") then mando = true end end
revisar("Con mando enseña la cruceta", mando and dice(vistos(k)[1], "T") == nil)
-- veinte idas y vueltas no dejan nada tirado
for _ = 1, 20 do
	teletransportar(k, 0, 60) M.avanzar(0.12)
	teletransportar(k, forja.Position.X, forja.Position.Z + 9) M.avanzar(0.12)
end
M.avanzar(0.5)
revisar("Ir y venir no deja letreros repetidos", #vistos(k) == 1, `{#vistos(k)}`)
fin()
