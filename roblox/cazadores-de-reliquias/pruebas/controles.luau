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
local function pantalla() return M.foto({ gui = j, soloPantalla = true }) end
local function seVe(t) for _, q in pantalla() do if string.find(q.t, t, 1, true) then return q end end return nil end
local function menuAbierto() return seVe("📖 Guía") ~= nil end
local function pega(x, y)
	M.avanzar(0.8)
	local antes = usos(j)
	M.clic(j, x, y)
	M.avanzar(0.4)
	return usos(j) > antes
end

-- clic
revisar("Clic en cualquier parte de la pantalla ataca, aunque ahí haya botones escondidos", pega(640, 360) and pega(900, 300) and pega(150, 420) and pega(640, 560))
local b = seVe("🎒 Menú")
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
	cam.ViewportSize = { X = x[2], Y = x[3] }
	UIS.PreferredInput = M.Enum.PreferredInput[x[4]]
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
		if q.roblox or q.barra or q.t == "SALTAR" then table.insert(encima, q.t) end
		abierto = abierto or q.t == "📖 Guía"
	end
	if #encima > 0 or not abierto then revisar(`…nada de Roblox encima del menú en {x[1]}`, false, table.concat(encima, ", ")) end
	M.salir(k)
end
cam.ViewportSize = { X = 1280, Y = 720 }
UIS.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
M.avanzar(0.3)
M.pulsar(j, "Menu") M.avanzar(0.2)
revisar("Con el menú abierto se esconden la barra, la lista y el chat", M.coreGui[j].Backpack == false and M.coreGui[j].PlayerList == false and M.coreGui[j].Chat == false)
M.pulsar(j, "Menu") M.avanzar(0.2)
revisar("Al cerrar el menú vuelven la barra, la lista y los controles", M.coreGui[j].Backpack and M.coreGui[j].PlayerList and M.coreGui[j].Chat ~= false and M.coreGui[j].Health == false)
UIS.PreferredInput = M.Enum.PreferredInput.Touch M.avanzar(0.3)
revisar("En pantalla táctil el chat vuelve arriba (abajo está el control de caminar)", chatDe() == "Top")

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
M.tocar(j, "Mejoras") M.avanzar(0.3)
local mas = M.tocar(j, "+") -- sube el primer atributo
elegir(mas)
local fila = mas.Parent.Position.Y.Offset
M.avanzar(0.4)
local nuevo = elegido()
revisar("Después de subir un atributo sigue elegido el mismo botón", e.partida.puntos == 2 and nuevo ~= nil and nuevo ~= mas and nuevo.Parent ~= nil and nuevo.Text == "+" and nuevo.Parent.Position.Y.Offset == fila, nuevo and nuevo.Text)
local energia = e.energia
M.tecla(j, "ButtonB") M.avanzar(0.05)
revisar("B cierra el menú sin esquivar", not menuAbierto() and elegido() == nil and e.energia >= energia)
M.avanzar(0.5)
energia = e.energia
M.tecla(j, "ButtonB") M.avanzar(0.05)
revisar("Con el menú cerrado, B esquiva", e.energia < energia, `{energia} → {e.energia}`)
fin()
