-- La barra normal de Roblox, los ataques de lo que llevas en la mano, los objetos y la zona de mejoras.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local Combate = M.modulo("ServerScriptService/Juego/Combate")
e.partida.experiencia.Espada, e.partida.experiencia.Lanza = Config.expHasta(15), Config.expHasta(15)
e.partida.abiertos.Espada, e.partida.abiertos.Lanza = 4, 4
M.lanzarEn("servidor", function() J.publicar(e) end)
local usos = contarUsos()
local function nombres() local l = {} for _, t in M.barra(j) do table.insert(l, t.Name) end return table.concat(l, " | ") end
local function enMano() local t = j.Character:FindFirstChildOfClass("Tool") return t and t.Name or "nada" end
revisar("Empieza con la espada en la mano y en la barra", string.find(enMano(), "Espada") ~= nil and #M.barra(j) == 1 and atr(j, "Modo") == "arma", nombres())
M.pulsar(j, "Cambiar") M.avanzar(0.3)
revisar("Sin poder, cambiar no hace nada", string.find(enMano(), "Espada") ~= nil and atr(j, "Modo") == "arma")

M.lanzarEn("servidor", function()
	J.darObjeto(j, "Fuego", 2, "p") J.darObjeto(j, "Lanza", 4, "p") J.darObjeto(j, "Maldicion", 6, "p")
	J.darConsumible(j, "PocionVida", 2) J.darConsumible(j, "Amuleto", 1) J.darConsumible(j, "PiedraRegreso", 2) J.darConsumible(j, "PocionEnergia", 1)
end)
M.avanzar(0.3)
revisar("Armas, objetos y el poder unido a ti entran a la barra", #M.barra(j) == 7 and not string.find(nombres(), "Maldición"), nombres())
M.tocarBarra(j, "Fuego") M.avanzar(0.3)
revisar("Equipar un poder desde la barra", atr(j, "Modo") == "poder" and atr(j, "Poder") == "Fuego|2" and string.find(enMano(), "Fuego") ~= nil)
revisar("Se ve en la mano", j.Character:FindFirstChild("EnMano") ~= nil)
M.pulsar(j, "Basico") M.avanzar(0.6)
local n, ultima = usos(j)
revisar("El clic usa el golpe básico de lo que llevas", n == 1 and ultima == "Fuego1", ultima)
-- un solo grupo de botones: el de lo que llevas en la mano
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local function botones() -- los tres dibujos que se ven
	local r = {}
	for _, b in j.PlayerGui.Reliquias:GetDescendants() do
		if b.ClassName == "TextLabel" and b.Parent.ClassName == "TextButton" and b.Text ~= "" then r[b.Text] = true end
	end
	return r
end
local function ensena(f)
	local b, si = botones(), true
	for i = 2, 4 do si = si and b[Hab.Familias[f].habilidades[i].icono] == true end
	return si
end
e.partida.experiencia.Fuego, e.partida.abiertos.Fuego = Config.expHasta(30), 4
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.2)
revisar("Con el poder en la mano, los tres botones son del poder", ensena("Fuego") and not ensena("Espada"))
atacar(j, 2) M.avanzar(0.5)
n, ultima = usos(j)
revisar("…y lanzan sus habilidades", ultima == "Fuego2" and atr(j, "Modo") == "poder", ultima)
M.pulsar(j, "Cambiar") M.avanzar(0.5)
revisar("F saca el arma y los mismos botones pasan a ser del arma", string.find(enMano(), "Espada") ~= nil and ensena("Espada") and not ensena("Fuego"), enMano())
atacar(j, 2) M.avanzar(0.5)
n, ultima = usos(j)
revisar("…y ahora lanzan las del arma", ultima == "Espada2" and atr(j, "Modo") == "arma", ultima)
-- tocas la barra y golpeas en el mismo instante, antes de que el servidor sepa que cambiaste
M.tocarBarra(j, "Fuego") atacar(j, 1) M.avanzar(0.4)
n, ultima = usos(j)
revisar("Cambiar y golpear al instante usa lo que acabas de sacar", ultima == "Fuego1", ultima)
e.partida.experiencia.Fuego, e.partida.abiertos.Fuego = 0, 1
M.tocarBarra(j, "Lanza") M.avanzar(0.3)
revisar("Cambiar de arma desde la barra", atr(j, "Arma") == "Lanza|4" and atr(j, "Modo") == "arma")
M.tocarBarra(j, "Lanza") M.avanzar(0.3)
revisar("Guardar lo que llevas deja las manos vacías", enMano() == "nada" and atr(j, "Modo") == "")
M.avanzar(0.5) M.pulsar(j, "Basico") M.avanzar(0.3)
n, ultima = usos(j)
revisar("Con las manos vacías el clic saca el arma", ultima == "Lanza1" and atr(j, "Modo") == "arma", ultima)

-- objetos
M.tocarBarra(j, "Poción de vida") M.avanzar(0.3)
revisar("Un objeto en la mano", atr(j, "Modo") == "objeto" and atr(j, "EnMano") == "PocionVida")
n = usos(j)
M.pulsar(j, "Basico") M.avanzar(0.3)
revisar("Con un objeto en la mano el clic no ataca", usos(j) == n)
M.usarHerramienta(j) M.avanzar(0.3)
revisar("Con la vida llena no se gasta la poción", e.partida.consumibles.PocionVida == 2)
teletransportar(j, 0, -100) M.avanzar(0.5)
hum(j).Health = 30 e.entidad.golpeado = M.tiempo() e.entidad.invulnerable = 1e9
M.usarHerramienta(j) M.avanzar(0.2)
revisar("La poción cura 40% y queda una", math.abs(hum(j).Health - 70) < 2 and e.partida.consumibles.PocionVida == 1 and string.find(enMano(), "x1") ~= nil, `{math.floor(hum(j).Health)} de vida, {enMano()}`)
hum(j).Health = 30
for _ = 1, 50 do M.usarHerramienta(j) end M.avanzar(0.2)
revisar("No se pueden beber dos seguidas", e.partida.consumibles.PocionVida == 1)
M.avanzar(6.5) hum(j).Health = 30 M.usarHerramienta(j) M.avanzar(0.3)
revisar("Al acabarse sale de la barra", e.partida.consumibles.PocionVida == 0 and not string.find(nombres(), "Poción de vida"), nombres())
M.avanzar(6.5) M.tocarBarra(j, "Amuleto") M.avanzar(0.2) M.usarHerramienta(j) M.avanzar(0.2)
revisar("El amuleto protege 10 segundos", e.entidad.escudo > M.tiempo() + 9 and e.partida.consumibles.Amuleto == 0)
M.avanzar(6.5) M.tocarBarra(j, "Piedra") M.avanzar(0.2) M.usarHerramienta(j) M.avanzar(1) e.entidad.golpeado = M.tiempo() M.avanzar(3)
revisar("La piedra falla si te golpean", raiz(j).Position.Z < -80 and e.partida.consumibles.PiedraRegreso == 2)
M.avanzar(6.5) M.usarHerramienta(j) M.avanzar(3.5)
revisar("La piedra te lleva al refugio", raiz(j).Position.Z > 0 and e.partida.consumibles.PiedraRegreso == 1)
M.avanzar(2.7) -- la espera cuenta desde que tocaste la piedra: es lo que dura la sombra de los botones
M.lanzarEn("servidor", function() J.darConsumible(j, "Amuleto", 1) end)
M.remoto(j, "UsarObjeto", "Amuleto") M.avanzar(0.2)
revisar("…y a los 6 segundos ya puedes usar otro objeto", e.partida.consumibles.Amuleto == 0)

-- morir y reaparecer: Roblox borra la barra, el juego la vuelve a llenar
M.remoto(j, "Equipar", "Fuego") M.avanzar(0.5)
hum(j).Health = 0 M.avanzar(7)
revisar("Al reaparecer la barra está completa y con el arma en la mano", vivo(j) and #M.barra(j) == 5 and atr(j, "Modo") == "arma" and string.find(enMano(), "Lanza") ~= nil, nombres())
local orden = {}
for _, t in j:FindFirstChildOfClass("Backpack"):GetChildren() do table.insert(orden, t.Name) end
revisar("El poder activo queda en la casilla 2", string.find(orden[1], "Fuego") ~= nil, table.concat(orden, " | "))

-- zona de mejoras: la forja despierta cada ataque por separado
e.partida.monedas, e.partida.esencias = 1e5, 20
e.partida.experiencia.Fuego = Config.expHasta(8)
teletransportar(j, 0, -100) M.avanzar(0.5)
M.remoto(j, "Mejorar", "Fuego", 1) M.avanzar(0.3)
revisar("Las mejoras sólo funcionan en el refugio", atr(j, "ReworkFuego") == "0000")
teletransportar(j, 40, 0) M.avanzar(0.5)
for _, x in { { "Sombra", 1 }, { "Hack", 1 }, { "Fuego", 0 }, { "Fuego", "todo" }, { 5, 0 }, { "Fuego", nil }, { nil, nil }, { {}, 1 }, { "Fuego", 0 / 0 }, { "Fuego", 5 }, { "Fuego", 1.5 }, { "Fuego", -1 }, { "Fuego", math.huge } } do M.remoto(j, "Mejorar", x[1], x[2]) M.avanzar(0.3) end
revisar("No mejora lo que no tiene ni datos falsos", e.partida.monedas == 1e5 and e.partida.esencias == 20 and atr(j, "ReworkFuego") == "0000", e.partida.monedas)
e.partida.experiencia.Fuego, e.partida.esencias = 0, 0

-- un rework por ataque: pide nivel de la reliquia, monedas y esencias
local function rework(i) M.remoto(j, "Mejorar", "Fuego", i) M.avanzar(0.4) return atr(j, "ReworkFuego") end
revisar("Un rework pide que la reliquia tenga nivel", rework(1) == "0000")
e.partida.experiencia.Fuego = Config.expHasta(8)
revisar("…y esencias de jefe", rework(1) == "0000")
e.partida.esencias = 20
local antes = e.partida.monedas
revisar("Rework I sólo del ataque que toca", rework(1) == "1000" and rework(2) == "1000" and e.partida.esencias == 19 and e.partida.monedas == antes - 250, atr(j, "ReworkFuego"))
revisar("La barra muestra la estrella", string.find(nombres(), "Fuego[^|]*★") ~= nil, nombres())
e.partida.experiencia.Fuego = Config.expHasta(19)
rework(2) rework(3)
revisar("Los 4 ataques con Rework I", rework(4) == "1111" and rework(1) == "1111")
e.partida.experiencia.Fuego = Config.expHasta(31)
rework(1) rework(2) rework(3)
revisar("Rework II en los 4 y no hay más", rework(4) == "2222" and rework(4) == "2222" and e.partida.esencias == 20 - 16, `quedan {e.partida.esencias} esencias`)
revisar("Dos estrellas", string.find(nombres(), "Fuego[^|]*★★") ~= nil)
M.lanzarEn("servidor", function() Combate.ejecutar(e.entidad, "Fuego", 4, 1, 1, v3(0, 0, -1), raiz(j).Position + v3(0, 0, -20), 2) end) M.avanzar(2)

-- velocidad
e.partida.puntos = 50
for _ = 1, 50 do M.remoto(j, "SubirAtributo", "Velocidad") M.avanzar(0.07) end
M.avanzar(0.3)
revisar("Velocidad al máximo: +30%", math.abs(hum(j).WalkSpeed - 26) < 0.01, hum(j).WalkSpeed)
teletransportar(j, -40, 165) M.avanzar(0.3)
revisar("En la zona roja cuenta la mitad", math.abs(hum(j).WalkSpeed - 23) < 0.01, hum(j).WalkSpeed)

-- tienda
teletransportar(j, 40, 0) M.avanzar(0.5)
e.partida.monedas, e.partida.consumibles.PocionVida = 1000, 19
M.remoto(j, "Comprar", "PocionVida") M.avanzar(0.6) M.remoto(j, "Comprar", "PocionVida") M.avanzar(0.6)
revisar("Compra pociones hasta el tope de 20", e.partida.consumibles.PocionVida == 20 and e.partida.monedas == 960, e.partida.monedas)

-- cambiar de reliquia en plena pelea con otro jugador
M.remoto(j, "Equipar", "Lanza") M.avanzar(0.5)
e.entidad.peleando = M.tiempo()
M.tocarBarra(j, "Espada") M.avanzar(0.5)
revisar("Peleando con otro jugador no se cambia de arma…", atr(j, "Arma") == "Lanza|4" and string.find(enMano(), "Lanza") ~= nil, enMano())
M.tocarBarra(j, "Fuego") M.avanzar(0.3)
revisar("…pero sí se alterna entre el arma y el poder equipados", atr(j, "Modo") == "poder")

-- la pantalla no tapa la barra de Roblox ni el botón de saltar
local UIS = M.servicios.UserInputService
local cam = M.workspace.CurrentCamera
for _, x in { { "PC", 1280, 720, "KeyboardAndMouse" }, { "PC chico", 1024, 600, "KeyboardAndMouse" }, { "celular", 812, 375, "Touch" }, { "celular chico", 667, 375, "Touch" }, { "tablet", 1180, 820, "Touch" }, { "consola", 1920, 1080, "Gamepad" } } do
	UIS.PreferredInput = M.Enum.PreferredInput[x[4]]
	cam.ViewportSize = { X = x[2], Y = x[3] }
	M.avanzar(0.4)
	local choca, boton = M.medirPantalla(j)
	revisar("Pantalla en " .. x[1], #choca == 0, if #choca == 0 then `botones de {math.floor(boton)} px` else table.concat(choca, "; "))
end
fin()
