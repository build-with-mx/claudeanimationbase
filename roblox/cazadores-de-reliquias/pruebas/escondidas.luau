-- Armas escondidas: requisitos, jalones, la escena completa y todas las formas de que salga mal. Alba, la que está viva, despierta
-- y se va en vez de entregarse (la pelea y cómo te acepta: alba).
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(3)
local ea, eb = J.estado(a), J.estado(b)
local piedras = {}
for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("Escondida") then piedras[x:GetAttribute("Escondida")] = x end end
revisar("Hay cinco armas escondidas en el mapa", piedras.Alba and piedras.Arco and piedras.Guadana and piedras.Punos and piedras.Tridente ~= nil)
for _, x in Config.Enemigos do x.alerta = 0 end -- aquí nadie estorba
local usos = contarUsos()
local function ira(j, id) local p = piedras[id].Position teletransportar(j, p.X, p.Z + 5) M.avanzar(0.6) end
local function cumplir(e, id)
	e.partida.nivel = 30
	e.partida.vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeGuerra = 1, JefeFenix = 1 }
	e.partida.infernales = 2
	e.partida.reliquias.Lanza = e.partida.reliquias.Lanza or 1
	e.partida.reliquias.Martillo = e.partida.reliquias.Martillo or 1
	e.partida.experiencia.Espada, e.partida.experiencia.Lanza, e.partida.experiencia.Martillo = Config.expHasta(9), Config.expHasta(9), Config.expHasta(12)
	M.lanzarEn("servidor", function() J.publicar(e) end)
	M.avanzar(0.1)
end
local function panel(j) for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "El arma no se mueve") then return x.Parent.Visible end end return false end
local function camara(j) return j.d.camara.CameraType.Name end
-- ¿ve esa arma clavada en su piedra?
local function clavada(j, id)
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetDescendants() do
				if x.Name == "EnMano" and (x.Parent.Position - piedras[id].Position).Magnitude < 14 then return true end
			end
		end
	end
	return false
end
local function botonesDeMover(j) local si M.lanzarEn(j, function() si = M.servicios.GuiService.TouchControlsEnabled end) return si end
local function jalando(j) return j.PlayerGui.Jalon.Enabled and not j.PlayerGui.Reliquias.Enabled and M.coreGui[j].Backpack == false and not botonesDeMover(j) end
local function limpia(j) return j.PlayerGui.Reliquias.Enabled and not j.PlayerGui.Jalon.Enabled and (M.coreGui[j] == nil or M.coreGui[j].Backpack ~= false) and botonesDeMover(j) and camara(j) == "Custom" end
local function jalones(j, cuantos, porSegundo)
	for _ = 1, cuantos do
		if atr(j, "Jalando") == nil then break end
		M.tecla(j, "Space")
		M.avanzar(1 / porSegundo)
	end
end

-- sin requisitos
ira(a, "Alba")
revisar("Sin cumplir: el letrero enseña lo que falta", M.letrero(a, piedras.Alba) and (function() M.avanzar(0.2) return panel(a) end)() and atr(a, "Jalando") == nil)
M.remoto(a, "Jalar", true) M.avanzar(0.2)
revisar("Jalar sin haber empezado no da nada", ea.partida.reliquias.Alba == nil)

-- rendirse
cumplir(ea, "Alba")
M.letrero(a, piedras.Alba) M.avanzar(0.5)
revisar("Con los requisitos empieza a jalar", atr(a, "Jalando") == "Alba" and camara(a) == "Scriptable" and a.Character:FindFirstChildOfClass("Tool") == nil)
local pies = raiz(a).Position
revisar("Mientras jalas solo se ve el ¡JALA!", jalando(a))
revisar("Se para sobre la piedra", math.abs(pies.X - piedras.Alba.Position.X) < 3 and math.abs(pies.Z - piedras.Alba.Position.Z) < 3 and hum(a).WalkSpeed == 0)
local van = usos(a)
local hechos = M.tecla(a, "MouseLeftButton")
M.avanzar(0.2)
revisar("El clic jala y no ataca", #hechos == 1 and hechos[1] == "Jalon" and usos(a) == van, table.concat(hechos, " "))
local avance = atr(a, "Jalon")
M.tecla(a, "ButtonR2") M.avanzar(0.2)
revisar("El gatillo derecho también jala, sin atacar", atr(a, "Jalon") > avance and usos(a) == van, `{avance} → {atr(a, "Jalon")}`)
hechos = M.tecla(a, "Q") M.avanzar(0.6)
revisar("Q suelta y todo vuelve a la normalidad", hechos[1] == "Soltar" and atr(a, "Jalando") == nil and limpia(a) and hum(a).WalkSpeed > 0, table.concat(hechos, " "))

-- demasiado rápido para un dedo
M.letrero(a, piedras.Alba) M.avanzar(0.5)
for _ = 1, 300 do M.remoto(a, "Jalar", true) end
for _, x in { "si", 1, 0 / 0, {}, nil } do M.remoto(a, "Jalar", x) end
M.avanzar(0.3)
revisar("300 jalones de golpe no la sacan", ea.partida.reliquias.Alba == nil)
M.avanzar(0.5)
-- no jalar: se acaba el tiempo
if atr(a, "Jalando") == nil then M.letrero(a, piedras.Alba) M.avanzar(0.5) end
M.avanzar(Config.Jalar.Limite + 1)
revisar("Si no jalas, se hunde sola a los 25 s", atr(a, "Jalando") == nil and limpia(a) and ea.partida.reliquias.Alba == nil)
-- un golpe la suelta
M.letrero(a, piedras.Alba) M.avanzar(0.6)
ea.entidad.golpeado = M.tiempo() M.avanzar(0.4)
revisar("Si te golpean, la sueltas", atr(a, "Jalando") == nil and limpia(a))
-- morir jalando
M.letrero(a, piedras.Alba) M.avanzar(0.6)
hum(a).Health = 0 M.avanzar(7)
revisar("Morir jalando no deja la pantalla trabada", vivo(a) and atr(a, "Jalando") == nil and limpia(a) and hum(a).WalkSpeed > 0)

-- dos personas a la vez, cada quien la suya
cumplir(eb, "Alba")
ira(a, "Alba") ira(b, "Alba")
M.letrero(a, piedras.Alba) M.letrero(b, piedras.Alba) M.avanzar(0.6)
revisar("Dos personas pueden jalar a la vez", atr(a, "Jalando") == "Alba" and atr(b, "Jalando") == "Alba")
jalones(a, 60, 8)
revisar("Tocando 8 veces por segundo sale… y está viva: no se entrega", ea.partida.reliquias.Alba == nil and atr(a, "Jalando") == nil and atr(a, "DespiertaAlba") == true)
M.avanzar(0.3)
revisar("Ves cómo despierta: cámara dirigida, pantalla limpia y nadie te lastima", camara(a) == "Scriptable" and a.PlayerGui.Reliquias.Enabled == false and M.coreGui[a].Backpack == false and ea.entidad.invulnerable > M.tiempo() + Config.Jalar.Huye and hum(a).WalkSpeed == 0)
van = usos(a)
for _, t in { "Q", "E", "MouseLeftButton", "Z", "LeftShift", "M", "F" } do M.tecla(a, t) M.avanzar(0.1) end
revisar("Los controles no estorban la escena", usos(a) == van and camara(a) == "Scriptable")
revisar("A Beto no le mueve la cámara de Ana: sigue en su jalón", atr(b, "Jalando") == "Alba" and jalando(b))
M.tecla(b, "ButtonB") M.avanzar(0.3)
revisar("Beto conserva la suya clavada", limpia(b) and eb.partida.reliquias.Alba == nil and clavada(b, "Alba") and atr(b, "DespiertaAlba") == nil)
M.avanzar(Config.Jalar.Huye)
revisar("Vas a dar a su torre, y todo vuelve: cámara, barra y movimiento", Config.dentro(Config.Pedestal, raiz(a).Position) and limpia(a) and hum(a).WalkSpeed > 0, tostring(raiz(a).Position))
local viva = M.workspace.Enemigos:FindFirstChild("JefeAlba")
revisar("Ahí te espera ella", viva ~= nil and plano(viva.Position - raiz(a).Position).Magnitude < 60)
M.avanzar(3)
revisar("Y el vigilante de trampas no te regresa", Config.dentro(Config.Pedestal, raiz(a).Position))
revisar("Tu piedra quedó vacía", not clavada(a, "Alba"))
-- la puerta de regreso, y volver por ella sin jalar otra vez
local salida = M.workspace.Mapa:FindFirstChild("SalidaAlba")
teletransportar(a, salida.Position.X - 6, salida.Position.Z) M.avanzar(0.6)
revisar("Mientras pelea contigo, la puerta está cerrada", not M.letrero(a, salida))
abrirCortina("JefeAlba")
revisar("Cuando se abre, te deja volver", M.letrero(a, salida))
M.avanzar(1.5)
revisar("Sales frente a su piedra, mirándola", plano(raiz(a).Position - piedras.Alba.Position).Magnitude < Config.Jalar.Radio and raiz(a).CFrame.LookVector:Dot(plano(piedras.Alba.Position - raiz(a).Position).Unit) > 0.9, plano(raiz(a).Position - piedras.Alba.Position).Magnitude)
M.avanzar(2)
local suya, letra = nil, nil
M.lanzarEn(a, function() suya = piedras.Alba:FindFirstChildOfClass("ProximityPrompt") letra = suya.ActionText end)
revisar("El letrero de la piedra vacía te ofrece ir tras ella", letra == "Ir tras ella", letra)
M.letrero(a, piedras.Alba) M.avanzar(1.5)
revisar("Vuelves a su torre sin jalar otra vez", atr(a, "Jalando") == nil and Config.dentro(Config.Pedestal, raiz(a).Position) and limpia(a))
-- alguien que no la ha despertado sigue teniendo que jalar, aunque a su lado haya quien ya la despertó
ea.entidad.invulnerable = math.huge -- Ana espera en la torre: que Alba no la mate mientras tanto
M.letrero(b, piedras.Alba) M.avanzar(0.6)
revisar("Beto todavía tiene que sacarla", atr(b, "Jalando") == "Alba" and not Config.dentro(Config.Pedestal, raiz(b).Position), `{atr(b, "Jalando")}`)
-- caer justo cuando despierta: revives en el refugio, no en su torre
jalones(b, 60, 8) M.avanzar(1)
eb.entidad.invulnerable = 0
hum(b).Health = 0 M.avanzar(9)
revisar("Si caes mientras despierta, revives en el refugio y sin la pantalla trabada", vivo(b) and Config.dentro(Config.Pueblo, raiz(b).Position) and limpia(b), tostring(raiz(b).Position))
teletransportar(a, 0, 30) M.avanzar(1)
ea.entidad.invulnerable = 0

-- la escena de sacarla, con una que no está viva
-- (el arco está dentro de la tumba: el Faraón duerme, y a Ana ya se lo presentaron)
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeFaraon" then x.entidad.aturdido = 1e9 end end
M.modulo("ServerScriptService/Juego/Cortinas").conoce(a, "JefeFaraon")
cumplir(ea, "Arco")
ira(a, "Arco") M.letrero(a, piedras.Arco) M.avanzar(0.6)
jalones(a, 60, 8)
revisar("Las demás sí se entregan", ea.partida.reliquias.Arco == Config.Escondidas.Arco.rareza and atr(a, "Jalando") == nil, `Arco {ea.partida.reliquias.Arco}`)
M.avanzar(0.3)
revisar("Empieza la escena: cámara dirigida y pantalla limpia", camara(a) == "Scriptable" and a.PlayerGui.Reliquias.Enabled == false and M.coreGui[a].Backpack == false)
revisar("Nadie te puede atacar durante la escena", ea.entidad.invulnerable > M.tiempo() + 9 and hum(a).WalkSpeed == 0)
local tomas, antes = 0, nil
for _ = 1, 160 do -- un corte es un salto de la cámara; moviéndose suave no pasa de medio paso en este tiempo
	M.avanzar(0.05)
	local c = a.d.camara.CFrame.Position
	if camara(a) == "Scriptable" and antes and (c - antes).Magnitude > 2 then tomas += 1 end
	antes = c
end
revisar("La escena sigue cambiando de toma (rayo y acercamiento)", tomas >= 2, tomas)
M.avanzar(1)
revisar("Al terminar vuelve todo: cámara, barra, movimiento y el arma en la mano", limpia(a) and hum(a).WalkSpeed > 0 and atr(a, "Arma") == `Arco|{Config.Escondidas.Arco.rareza}` and string.find((a.Character:FindFirstChildOfClass("Tool") or { Name = "" }).Name, "Arco") ~= nil)
M.letrero(a, piedras.Arco) M.avanzar(0.4)
revisar("No se saca dos veces", atr(a, "Jalando") == nil)
M.avanzar(4)

-- las otras
for _, id in { "Guadana", "Punos" } do
	ira(a, id) M.letrero(a, piedras[id]) M.avanzar(0.5)
	jalones(a, 60, 7)
	revisar(`También sale: {id}`, ea.partida.reliquias[id] == Config.Escondidas[id].rareza and atr(a, "Arma") == `{id}|{Config.Escondidas[id].rareza}`)
	M.avanzar(10)
	revisar("…y la pantalla vuelve", limpia(a))
end
-- salirse a media escena o a medio jalón
ira(b, "Arco") M.letrero(b, piedras.Arco) M.avanzar(0.6) M.salir(b) M.avanzar(2)
revisar("Salirse a medio jalón no rompe nada", #M.errores == 0)
M.avanzar(3)
revisar("No queda basura de las escenas", #dibujado(a) == 0, #dibujado(a))
fin()
