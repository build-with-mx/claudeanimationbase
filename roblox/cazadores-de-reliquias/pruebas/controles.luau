-- Controles y pantalla como en el Roblox de verdad: lo escondido no estorba al clic, el mando recorre el menú
-- y la barra, el chat y la lista de jugadores de Roblox (que van siempre encima) no tapan nada.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
cam.ViewportSize = { X = 1280, Y = 720 }
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local usos = contarUsos()
revisar("La vida y la energía traen sus números desde el principio", (function() local n = 0 for _, q in M.foto({ gui = j, soloPantalla = true }) do if string.find(q.t or "", "^%d+ / %d+$") then n += 1 end end return n == 2 end)())
local function pantalla() return M.foto({ gui = j, soloPantalla = true }) end
local function seVe(t) for _, q in pantalla() do if string.find(q.t, t, 1, true) then return q end end return nil end
local function menuAbierto() return j.PlayerGui.Menu.Enabled and j.PlayerGui.Menu:FindFirstChild("Raiz") ~= nil end
local function pega(x, y)
	M.avanzar(0.8)
	local antes = usos(j)
	M.clic(j, x, y)
	M.avanzar(0.4)
	return usos(j) > antes
end

-- clic
revisar("Clic en cualquier parte de la pantalla ataca, aunque ahí haya botones escondidos", pega(640, 360) and pega(900, 300) and pega(150, 420) and pega(640, 560))
local b = seVe("Menú")
revisar("Clic sobre un botón nuestro o la barra de objetos no ataca", b ~= nil and not pega(b.x + b.w / 2, b.y + b.h / 2) and not pega(640, 690))
M.pulsar(j, "Menu") M.avanzar(0.3)
revisar("Con el menú abierto el clic no ataca", menuAbierto() and not pega(640, 360))
M.pulsar(j, "Menu") M.avanzar(0.3)
revisar("Al cerrarlo vuelve a atacar", not menuAbierto() and pega(640, 360))

-- lo que Roblox pone encima
local chat = M.servicios.TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
local function chatDe() local v, a M.lanzarEn(j, function() v, a = chat.VerticalAlignment.Name, chat.WidthScale end) return v, a end
revisar("En computadora el chat va abajo, lejos de la vida", chatDe() == "Bottom")
for _, x in { { "PC", 1280, 720, "KeyboardAndMouse" }, { "laptop", 1366, 768, "KeyboardAndMouse" }, { "PC chico", 1024, 600, "KeyboardAndMouse" }, { "monitor grande", 2560, 1440, "KeyboardAndMouse" },
	{ "celular", 812, 375, "Touch" }, { "celular chico", 667, 375, "Touch" }, { "celular grande", 932, 430, "Touch" }, { "tablet", 1180, 820, "Touch" }, { "tablet cuadrada", 1024, 768, "Touch" }, { "consola", 1920, 1080, "Gamepad" } } do
	UIS.PreferredInput = M.Enum.PreferredInput[x[4]]
	cam.ViewportSize = { X = x[2], Y = x[3] }
	local k = M.entrar(x[1]) -- entra ya con ese aparato
	robot(k)
	M.avanzar(3)
	M.lanzarEn("servidor", function() -- todo lo que puede salir a la vez
		J.aviso(k, `Un aviso bastante largo para ver si cabe en {x[1]}`, "bien")
		J.darObjeto(k, "Lanza", 1, "prueba")
	end)
	M.avanzar(0.5)
	local choca, chico = M.medirPantalla(k)
	revisar("Pantalla en " .. x[1], #choca == 0, if #choca == 0 then `botones de {math.floor(chico)} px` else table.concat(choca, "; "))
	M.pulsar(k, "Menu") M.avanzar(0.4)
	local encima, abierto = {}, false
	for _, q in M.foto({ gui = k, soloPantalla = true }) do
		if q.roblox or q.barra or q.t == M.SALTO then table.insert(encima, q.t) end
		abierto = abierto or q.nombre == "Cabecera"
	end
	if #encima > 0 or not abierto then revisar(`…nada de Roblox encima del menú en {x[1]}`, false, table.concat(encima, ", ")) end
	M.salir(k)
end
cam.ViewportSize = { X = 1280, Y = 720 }
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
M.avanzar(0.3)
M.pulsar(j, "Menu") M.avanzar(0.2)
local caja = M.servicios.TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
local function chatPrendido() local a, b M.lanzarEn(j, function() a, b = chat.Enabled, caja.Enabled end) return a and b end
revisar("Con el menú abierto se esconden la barra, la lista y el chat", M.coreGui[j].Backpack == false and M.coreGui[j].PlayerList == false and not chatPrendido())
M.pulsar(j, "Menu") M.avanzar(0.2)
revisar("Al cerrar el menú vuelven la barra, la lista y los controles", M.coreGui[j].Backpack and M.coreGui[j].PlayerList and chatPrendido() and M.coreGui[j].Health == false)
UIS.PreferredInput = M.Enum.PreferredInput.Touch cam.ViewportSize = { X = 1180, Y = 820 } M.avanzar(0.3)
revisar("En tablet el chat no queda abajo: ahí está el control de caminar", chatDe() == "Center")
local mal = {}
for _, g in j.PlayerGui:GetChildren() do
	if g.ClassName == "ScreenGui" and g.ZIndexBehavior ~= M.Enum.ZIndexBehavior.Sibling then table.insert(mal, g.Name) end
end
revisar("Ningún panel tapa a sus propios botones (orden de dibujo)", #mal == 0, table.concat(mal, ", "))
local bolitas, sinTexto = {}, {}
for _, p in M.servicios.Workspace:GetDescendants() do
	if (p.ClassName == "Part" or p.ClassName == "SpawnLocation") and p.Transparency < 1 and p.TopSurface ~= M.Enum.SurfaceType.Smooth then
		bolitas[p.Name] = true
	end
end
for _, g in j.PlayerGui:GetDescendants() do
	if (g.ClassName == "TextLabel" and g.Text == "Label") or (g.ClassName == "TextButton" and g.Text == "Button") then sinTexto[g.Parent.Name .. "." .. g.Name] = true end
end
local function nombres(t) local r = {} for n in t do table.insert(r, n) end return table.concat(r, ", ") end
revisar("Ninguna pieza trae bolitas de bloque de juguete", next(bolitas) == nil, nombres(bolitas))
revisar("Ningún letrero se queda diciendo «Label» o «Button»", next(sinTexto) == nil, nombres(sinTexto))

-- mando
cam.ViewportSize = { X = 1920, Y = 1080 }
UIS.PreferredInput = M.Enum.PreferredInput.Gamepad
M.avanzar(0.4)
local GS = M.servicios.GuiService
local function elegido() local x M.lanzarEn(j, function() x = GS.SelectedObject end) return x end
local function elegir(q) M.lanzarEn(j, function() GS.SelectedObject = q end) end
M.tecla(j, "DPadDown") M.avanzar(0.3)
revisar("La cruceta abre el menú y elige una pestaña", menuAbierto() and elegido() ~= nil and elegido().Parent ~= nil)
M.tecla(j, "DPadDown") M.avanzar(0.2)
revisar("…y otra vez hacia abajo sólo lo recorre, no lo cierra", menuAbierto())
local van = usos(j)
for _, t in { "ButtonR2", "ButtonX", "ButtonY", "ButtonL2" } do M.tecla(j, t) M.avanzar(0.3) end
revisar("Con el menú abierto los gatillos no atacan", usos(j) == van)
e.partida.puntos = 3
M.lanzarEn("servidor", function() J.publicar(e) end)
M.tocarNombre(j, "Heroe") M.avanzar(0.3)
local mas = M.tocar(j, "+") -- sube el primer atributo
elegir(mas)
local fila = mas.Position.Y.Offset
M.avanzar(0.4)
local nuevo = elegido()
revisar("Después de subir un atributo sigue elegido el mismo botón", e.partida.puntos == 2 and nuevo ~= nil and nuevo ~= mas and nuevo.Parent ~= nil and nuevo.Text == "+" and nuevo.Position.Y.Offset == fila, nuevo and nuevo.Text)
local energia = e.energia
M.tecla(j, "ButtonB") M.avanzar(0.05)
revisar("B cierra el menú sin esquivar", not menuAbierto() and elegido() == nil and e.energia >= energia)
M.avanzar(0.5)
energia = e.energia
M.tecla(j, "ButtonB") M.avanzar(0.05)
revisar("Con el menú cerrado, B esquiva", e.energia < energia, `{energia} → {e.energia}`)
M.avanzar(1)
van = usos(j)
M.tecla(j, "ButtonR2") M.avanzar(0.3)
revisar("El gatillo derecho da el golpe básico", usos(j) == van + 1, usos(j) - van)

-- mantener el golpe y abrir el chat: el chat se traga el aviso de soltar la tecla
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
darReliquia(j, "Fuego", 1)
local z = j.PlayerScripts.Combate.Basico
M.lanzarEn(j, function() z.Pressed:Fire() end)
van = usos(j)
M.avanzar(2)
local seguidos = usos(j) - van
M.lanzarEn(j, function() caja.IsFocused = true end)
M.avanzar(0.3)
van = usos(j)
M.avanzar(3)
revisar("Mantener el clic repite el ataque, y al escribir en el chat se detiene", seguidos >= 2 and usos(j) == van, `{seguidos} seguidos, {usos(j) - van} escribiendo`)
M.lanzarEn(j, function() caja.IsFocused = false end)
M.avanzar(1)
revisar("…y no vuelve solo al cerrar el chat", usos(j) == van)
-- caminar con un pulgar y golpear con el otro
UIS.PreferredInput = M.Enum.PreferredInput.Touch
M.avanzar(0.3)
cam.ViewportSize = { X = 844, Y = 390 }
M.palanca(j)
M.avanzar(0.6)
local otro = M.dedo(j, 100, 330)
otro.mover(140, 300)
local dedo = M.dedo(j, 560, 150)
van = usos(j)
M.avanzar(2)
seguidos = usos(j) - van
otro.soltar(true) -- el otro pulgar suelta la palanca: sigue golpeando
van = usos(j)
M.avanzar(1.5)
local sigue = usos(j) - van
dedo.mover(400, 100) -- el dedo se resbala antes de levantarse
dedo.soltar(true)
M.avanzar(0.4)
van = usos(j)
M.avanzar(3)
revisar("En celular se camina con un dedo y se golpea con otro, y al levantarlo se detiene", seguidos >= 2 and sigue >= 1 and usos(j) == van, `{seguidos} caminando, {sigue} al soltar la palanca, {usos(j) - van} después`)
-- los botones de habilidad responden al bajar el dedo, una sola vez
e.energia, e.recargas = 200, {}
van = usos(j)
local bh = seVe(M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias.Fuego.habilidades[2].icono)
local hd = M.dedo(j, bh.x + bh.w / 2, bh.y + bh.h / 2)
M.avanzar(0.3)
local _, cual = usos(j)
hd.mover(bh.x - 200, bh.y)
hd.soltar()
M.avanzar(1)
revisar("El botón de una habilidad la lanza al tocarlo, sin golpe básico de más", cual == "Fuego2" and usos(j) == van + 1, `{cual}, {usos(j) - van} ataques`)
-- tocar la pantalla
local function toque(x, y, dura, mueve)
	M.avanzar(1)
	local antes = usos(j)
	local d = M.dedo(j, x, y)
	if mueve then M.avanzar(0.05) d.mover(x + mueve, y) end
	M.avanzar(dura)
	local durante = usos(j) - antes
	d.soltar(mueve ~= nil and x < 338)
	M.avanzar(0.9)
	return usos(j) - antes, durante
end
revisar("Un toque en cualquier parte de la pantalla da un golpe", toque(560, 150, 0.08) == 1 and toque(700, 120, 0.08) == 1)
revisar("…también en la zona de la palanca, si es un toque corto", toque(150, 300, 0.08) == 1)
local total, durante = toque(560, 150, 2)
revisar("Dejar el dedo quieto golpea sin parar hasta soltarlo", durante >= 3 and total == durante, `{durante} golpes`)
revisar("Girar la cámara o caminar no golpea", toque(560, 150, 0.5, 60) == 0 and toque(150, 300, 0.5, 40) == 0 and toque(150, 300, 1) == 0)
local bm = seVe("Menú")
revisar("Tocar un botón o la barra de objetos no golpea", toque(bm.x + 10, bm.y + 10, 0.08) == 0 and (function() M.pulsar(j, "Menu") return true end)() and toque(422, 380, 0.08) == 0)
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse

-- flecha de la misión
local function flecha() return j.PlayerGui.Flecha.Enabled end
for i, m in Config.Misiones do if m.id == "cazar" then e.partida.mision = i end end
M.lanzarEn("servidor", function() J.publicar(e) end)
teletransportar(j, 0, 0) M.avanzar(0.6)
local fuera = flecha()
teletransportar(j, 0, -150) M.avanzar(0.6)
local adentro = flecha()
teletransportar(j, -60, -160) M.avanzar(0.6)
revisar("La flecha te lleva a la entrada, de ahí a los saqueadores, y se apaga al llegar con ellos", fuera == true and adentro == true and flecha() == false, `{fuera} {adentro} {flecha()}`)

-- misión de repartir un punto cuando ya no quedan
for i, m in Config.Misiones do if m.id == "punto" then e.partida.mision = i - 1 e.partida.avance = 0 end end
e.partida.nivel, e.partida.puntos = 2, 0
M.lanzarEn("servidor", function() for _ = 1, 3 do J.mision(j, "cazar") end J.cobrarMision(e) end)
M.avanzar(0.3)
local va = Config.Misiones[e.partida.mision].id
revisar("Si ya repartiste tus puntos, esa misión se da por cumplida", va ~= "punto" and va ~= "cazar", va)
fin()
