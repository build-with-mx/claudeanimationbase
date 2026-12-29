-- Al caer, el juego dice qué te faltó en esa pelea; y el botón de un ataque brinca cuando ya se puede usar otra vez.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
local function letrero(j, t) for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then return true end end return false end

-- ===== Cuál consejo toca =====
local salio, largos, dichos, turnos = {}, {}, {}, ""
M.lanzarEn(a, function()
	local C = M.modulo("Players/Ana/PlayerScripts/Consejero")
	local function con(cambios)
		local p = { nivel = 5, suyo = 5, jugador = false, dura = 40, fuertes = 10, esquivas = 10, bebidas = 1, abiertos = 2, pociones = 0, puntos = 0, alcanza = 0 }
		for k, v in cambios do p[k] = v or nil end
		local cual, dice = C.elige(p)
		if dice then table.insert(dichos, dice) if utf8.len(dice) > 74 then table.insert(largos, dice) end end
		return cual
	end
	table.insert(salio, con({}))
	table.insert(salio, con({ suyo = 8, jefe = "JefeAlba" }))
	table.insert(salio, con({ pociones = 3, bebidas = 0 }))
	table.insert(salio, con({ fuertes = 1 }))
	table.insert(salio, con({ esquivas = 0 }))
	table.insert(salio, con({ pierde = "Fuego", mejor = "Espada" }))
	table.insert(salio, con({ puntos = 4 }))
	table.insert(salio, con({ jugador = true, suyo = 17 }))
	table.insert(salio, con({ jugador = true, suyo = 9, esquivas = 0 })) -- cuatro niveles más no es para tanto
	table.insert(salio, con({ dura = 4, fuertes = 0, esquivas = 0, bebidas = 0, pociones = 2 })) -- cayó en segundos: no dio tiempo de nada
	table.insert(salio, con({ fuertes = 1, pociones = 1, bebidas = 0 }))
	table.insert(salio, con({ fuertes = 1, pociones = 1, bebidas = 0 })) -- otra vez igual: ahora le dice lo otro
	table.insert(salio, con({ fuertes = 0, abiertos = 0 })) -- todavía no abre ninguno
	table.insert(salio, con({ suyo = false })) -- no se sabe quién fue
	table.insert(salio, con({ bebidas = 0, jefe = "JefeAlba" })) -- sin pociones y sin monedas: no le dice que compre (le toca un truco del jefe)
	table.insert(salio, con({ bebidas = 0, alcanza = 20, jefe = "JefeAlba" }))
	table.insert(salio, con({ bebidas = 0, alcanza = 20 })) -- con un enemigo chico no hacen falta
	table.insert(salio, con({ suyo = 15 }))
	local de = Config.TrucosJefe.JefeGuerra -- con un jefe se turnan: lo que faltó, un truco suyo, lo que faltó, el otro truco
	local van = {}
	for _ = 1, 5 do
		local _, dice = C.elige({ nivel = 20, suyo = 20, jefe = "JefeGuerra", jugador = false, dura = 40, fuertes = 0, esquivas = 9, bebidas = 1, abiertos = 2, pociones = 0, puntos = 0, alcanza = 9 })
		table.insert(van, tostring(table.find(de, dice) or 0))
	end
	turnos = table.concat(van, ",")
end)
local bien = { "", "nivel", "pociones", "fuertes", "esquivas", "elemento", "puntos", "nivel", "esquivas", "", "pociones", "fuertes", "", "", "truco", "comprar", "", "nivel" }
revisar("Dice lo que más ayuda, sin repetirse", table.concat(salio, ",") == table.concat(bien, ","), table.concat(salio, ","))
revisar("Son renglones cortos", #dichos == 13 and #largos == 0, table.concat(largos, " / "))
revisar("Ante un jefe se turna lo que faltó con cómo se le gana", turnos == "1,0,2,0,1", turnos)
local cojos = {}
for _, x in Config.OrdenJefes do
	local t = Config.TrucosJefe[x]
	if not t or #t < 2 then table.insert(cojos, x) end
	for _, q in t or {} do if utf8.len(q) > 74 then table.insert(cojos, `{x} {utf8.len(q)}`) end end
end
revisar("Cada jefe tiene sus trucos, de un renglón", #cojos == 0, table.concat(cojos, ", "))
for _, x in dichos do print("      · " .. x) end

-- ===== De verdad: Ana, nivel 2, contra el Guardián =====
preparar(a, 2, { "Espada|1" }, 3, 0)
ea.partida.consumibles.PocionVida = 0
M.lanzarEn("servidor", function() J.publicar(ea) end)
abrirCortina("JefePiedra")
teletransportar(a, 0, -545) M.avanzar(6)
ea.entidad.invulnerable = 0
local jefe = M.modulo("ServerScriptService/Juego/Enemigos")
local guardian
for _, x in jefe.lista() do if x.tipo == "JefePiedra" then guardian = x end end
local function matar(quien, e) M.lanzarEn("servidor", function() Combate.golpear(quien, e.entidad, 9000, { familia = "Runas", rareza = 1, fuerza = 1 }) end) end
matar(guardian and guardian.entidad or guardian, ea) M.avanzar(0.6)
revisar("Cae ante un jefe de más nivel: se lo dice", not vivo(a) and letrero(a, "Caíste") and letrero(a, "Para vencer al Guardián de Piedra conviene ser nivel 5: vas en 2"))
M.avanzar(9)

-- Nivel 12, con pociones, pega puro golpe básico durante un buen rato
preparar(a, 12, { "Espada|3" }, 12, 0)
ea.partida.consumibles.PocionVida = 2
ea.partida.puntos = 0
M.lanzarEn("servidor", function() J.publicar(ea) end)
teletransportar(a, -60, -200) M.avanzar(3)
local function pelea(segundos, fuertes, bebe)
	local fin = M.tiempo() + segundos
	ea.entidad.invulnerable = 0
	while M.tiempo() < fin do
		M.lanzarEn("servidor", function() Combate.golpear(nil, ea.entidad, 1, { familia = "Runas", rareza = 1, fuerza = 1 }) ea.entidad.humanoide = ea.entidad.humanoide end)
		atacar(a, 1) M.avanzar(1)
		if fuertes then atacar(a, 2) M.avanzar(0.6) M.pulsar(a, "Esquivar") M.avanzar(0.6) end
		hum(a).Health = hum(a).MaxHealth
	end
	if bebe then M.remoto(a, "UsarObjeto", "PocionVida") M.avanzar(0.5) end
	matar(nil, ea) M.avanzar(0.6)
end
pelea(14)
revisar("Traía pociones y no las tomó: se lo recuerda", not vivo(a) and letrero(a, "Traías 2 pociones de vida"))
M.avanzar(9)

-- ===== A un pelo de ganarle a un jefe: «¡Casi!». Y en el registro queda cómo le fue con él =====
local function apuntado(t) for _, x in M.avisos do if string.find(x, t, 1, true) then return x end end return nil end
local function conElJefe() -- entra con el Guardián y le pega un par de veces
	abrirCortina("JefePiedra")
	teletransportar(a, 0, -545) M.avanzar(6)
	for _, x in jefe.lista() do if x.tipo == "JefePiedra" then guardian = x end end
	ea.entidad.invulnerable = 1e9
	for _ = 1, 3 do M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, guardian.entidad, 20, { familia = "Espada", rareza = 1, fuerza = 1 }) end) M.avanzar(1.5) end
end
conElJefe()
M.lanzarEn("servidor", function() guardian.vida = guardian.vidaMax * 0.118 guardian.raiz:SetAttribute("Vida", guardian.vida) end)
ea.entidad.invulnerable = 0
matar(guardian.entidad, ea) M.avanzar(0.6)
revisar("Si al jefe le quedaba poco, se lo dice", not vivo(a) and letrero(a, "¡Casi! Le quedaba 12 %"))
revisar("…y el registro guarda con cuánta vida lo dejó", apuntado("JefePiedra al 12%") ~= nil, apuntado("JefePiedra al "))
M.avanzar(9)
conElJefe()
M.lanzarEn("servidor", function() guardian.listo = 1e9 end)
M.avanzar(16) -- se queda un buen rato sin que nadie pegue, como el Leviatán cuando se sumerge: sigue siendo la misma pelea
M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, guardian.entidad, 1e6, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
M.avanzar(2)
revisar("Y al vencerlo, cuánto duró la pelea", apuntado("venció a JefePiedra (") ~= nil, apuntado("venció a"))
local duro = tonumber(string.match(apuntado("venció a JefePiedra (") or "", "%((%d+) s de pelea"))
revisar("…completa, aunque a la mitad nadie pegara en un buen rato", duro ~= nil and duro >= 18 and duro < 40, tostring(duro))
local con = apuntado("sin jefe; ") -- la pelea de las pociones: catorce golpes de espada, y uno con ella para empezar
revisar("…y con qué se peleó: cuántos golpes con el arma y cuántos con el poder", con ~= nil and tonumber(string.match(con, "(%d+) con Espada|3 y 0 con ")) == 14, con)
M.avanzar(4)

-- ===== El botón brinca cuando el ataque ya está listo =====
local boton
M.lanzarEn(a, function() boton = M.modulo("Players/Ana/PlayerScripts/Interfaz").botones.habilidades[1] end)
local function brinco(segundos) -- lo más grande que se vio, y cuándo
	local mayor, cuando, t = 0, 0, M.tiempo()
	while M.tiempo() < t + segundos do
		M.avanzar(1 / 30)
		local s = boton:FindFirstChildOfClass("UIScale").Scale
		if s > mayor + 0.001 then mayor, cuando = s, M.tiempo() - t end
	end
	return mayor, cuando
end
preparar(a, 30, { "Espada|3" }, 30, 0)
teletransportar(a, -60, -200) M.avanzar(3)
ea.entidad.energia = 1e6
local quieto = brinco(1)
atacar(a, 2)
local alApretar = brinco(1.5)
local mayor, cuando = brinco(14)
revisar("El botón brinca una vez cuando el ataque está listo", quieto <= 1.001 and alApretar <= 1.05 and mayor > 1.15, `quieto {quieto}, al usarlo {alApretar}, listo {mayor} a los {math.floor(cuando * 10) / 10} s`)

-- ===== La pista del ataque fuerte: sale cuando lo tienes listo y no lo usas, y se va cuando ya aprendiste =====
local function lee(k, t) for _, q in M.foto({ gui = k, soloPantalla = true }) do if string.find(q.t or "", t, 1, true) then return true end end return false end
local PISTA = "el botón que brilla: ataque fuerte"
local nuevo = M.entrar("Nora")
robot(nuevo)
M.palanca(nuevo)
M.avanzar(3)
local en = J.estado(nuevo)
preparar(nuevo, 6, { "Espada|1" }, 6, 0)
en.partida.consumibles.PocionVida = 0
M.lanzarEn("servidor", function() J.publicar(en) end)
local presa
for _, x in jefe.lista() do if x.tipo == "Centinela" and not presa then presa = x end end
local function junto() -- pegada a un enemigo que no se cansa ni se muere
	presa.entidad.quitarVida = function() end
	local p = presa.raiz.Position
	teletransportar(nuevo, p.X, p.Z + 6) mirar(nuevo, p) M.avanzar(0.3)
	en.entidad.invulnerable, en.entidad.energia = 1e9, 1e6
end
junto()
revisar("Primero se enseña a golpear", lee(nuevo, "Toca la pantalla para golpear") and not lee(nuevo, PISTA))
for _ = 1, 6 do junto() atacar(nuevo, 1) M.avanzar(0.7) end
junto() M.avanzar(0.3)
revisar("Con el ataque fuerte abierto y sin usar, la pista lo enseña", lee(nuevo, "Toca " .. PISTA))
atacar(nuevo, 2) M.avanzar(0.6)
revisar("Al usarlo se va", not lee(nuevo, PISTA))
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse
M.avanzar(12) junto() M.avanzar(0.3)
revisar("Si lo vuelve a olvidar, regresa; en PC dice la tecla", lee(nuevo, "Tecla Q: ataque fuerte"))
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
for _ = 1, 2 do junto() atacar(nuevo, 2) M.avanzar(12) end
junto() M.avanzar(0.3)
revisar("Después de tres veces ya no sale", not lee(nuevo, PISTA))
fin()
