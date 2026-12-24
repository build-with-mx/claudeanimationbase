-- El Autómata en Ruinas: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (JefeAutomata.glb y .json, los hace el taller).
-- `--dato que=puno,vapor`: sólo esas tiras (sin él, todas). `--dato sala=1`: con su sala esculpida (tarda más).
local QUE = if M.datos.que then string.split(M.datos.que, ",") else {}
local SALA = M.datos.sala ~= nil
if SALA then vestir("JefeAutomata") else M.ponerModelos({ JefeAutomata = piezasDe("JefeAutomata") }) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeAutomata
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
local VELOCIDAD = Config.Enemigos.JefeAutomata.velocidad
Config.Enemigos.JefeAutomata.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeAutomata" then m = x end end
-- Él mira hacia -X (por ahí llega el jugador): aquí «frente» es hacia el elevador y «derecha», la suya.
local C = v3(2000, 0, -560)
local function L(frente, alto, derecha) return v3(-frente, alto, -derecha) end
local function sitio(frente, derecha) teletransportar(j, C.X - frente, C.Z - derecha) mirar(j, C + v3(0, 8, 0)) end
local function servidor(f) M.lanzarEn("servidor", f) end
m.listo = 1e9
servidor(function() m.vistos[j] = true end) -- sin su alerta: cada tira lanza lo suyo
sitio(30, 4)
M.avanzar(2)
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos. `donde`: dónde se para el jugador.
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	servidor(function()
		m.pos, m.mira = v3(C.X, m.pos.Y, C.Z), v3(-1, 0, 0)
		m.ocupado, m.listo = 0, 1e9
	end)
	local d = donde or { 30, 4 }
	sitio(d[1], d[2])
	M.avanzar(1.6)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	local a, b = cam and cam[1] or L(26, 12, 12), cam and cam[2] or L(0, 9, 0) -- por dentro del anillo de columnas
	for i = 1, cuantas do
		local centro = if cam and cam[4] then v3(m.pos.X, 0, m.pos.Z) else C -- la cámara lo sigue
		local de, a2 = centro + a, centro + b
		M.foto({ nombre = `{nombre}-{string.format("%02d", i)}`, de = j, cam = if cam and cam.suya then nil else { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, gui = if cam and cam.suya then j else nil, campo = cam and cam[3] or 62, lejos = 420, fijo = "automata" })
		M.avanzar(cada)
	end
	M.avanzar(1.2)
end
-- Por su cuenta no ataca (su plan queda en blanco): cada tira le lanza el ataque que quiere ver.
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
local function ataque(lista, i, furia, antes)
	return function()
		servidor(function()
			if antes then antes() end
			suyos[lista][i](m, J.posicion(j), M.tiempo(), furia or false)
		end)
	end
end
local LADO, ARRIBA, LEJOS = { L(4, 8, -29), L(4, 8, 0), 70, true }, { L(10, 40, 3), L(12, 0, 0), 80 }, { L(52, 24, 4), L(10, 5, 0), 55 }
local ATRAS, IZQ, SUYA = { L(-26, 13, -10), L(0, 9, 0), 62 }, { L(22, 12, -18), L(2, 9, 0), 62 }, { suya = true }
tira("dormido", 4, 0.5, 0)
tira("alerta", 16, 0.14, 0.05, function() servidor(function() Plan.alerta(m, M.tiempo()) end) end)
-- ya despierto, y con su primer rayo (el que estrena la pelea) gastado
if #QUE > 0 and not table.find(QUE, "alerta") then servidor(function() Plan.alerta(m, M.tiempo()) end) M.avanzar(3) end
servidor(function() m.ocupado = 0 suyos.calma[5](m, J.posicion(j), M.tiempo(), false) end)
M.avanzar(4.5)
tira("reposo", 8, 0.4, 0)
tira("reposolado", 4, 0.6, 0, nil, LADO)
tira("reposoatras", 4, 0.6, 0, nil, ATRAS)
tira("camina", 16, 0.11, 1.2, function() Config.Enemigos.JefeAutomata.velocidad = VELOCIDAD servidor(function() m.pos = v3(C.X + 30, m.pos.Y, C.Z) end) end, LADO, { 22, 0 })
Config.Enemigos.JefeAutomata.velocidad = 0
tira("caminafrente", 8, 0.16, 1.2, function() Config.Enemigos.JefeAutomata.velocidad = VELOCIDAD servidor(function() m.pos = v3(C.X + 30, m.pos.Y, C.Z) end) end, nil, { 22, 0 })
Config.Enemigos.JefeAutomata.velocidad = 0
tira("voltea", 12, 0.25, 0.3, function() sitio(-6, 28) end, { L(24, 20, 8), L(0, 8, 0), 62 }, { 30, 4 })
local PUNO = { L(27, 20, -10), L(8, 5, 2), 72 }
tira("puno", 24, 0.13, 0.05, ataque("calma", 1), PUNO)
tira("punofino", 12, 0.05, 0.9, ataque("calma", 1), PUNO)
tira("punovuelve", 12, 0.07, 2.5, ataque("calma", 1), PUNO)
tira("punolado", 16, 0.2, 0.3, ataque("calma", 1), { L(6, 13, -29), L(12, 6, 2), 78 })
tira("punoarriba", 8, 0.45, 0.3, ataque("calma", 1), ARRIBA)
tira("engranes", 20, 0.13, 0.05, ataque("calma", 2))
tira("engranesarriba", 8, 0.3, 0.3, ataque("calma", 2), ARRIBA)
tira("vapor", 20, 0.19, 0.05, ataque("calma", 3), nil, { 18, 3 })
tira("vaporfino", 8, 0.05, 0.8, ataque("calma", 3), nil, { 18, 3 })
tira("vaporarriba", 6, 0.4, 0.6, ataque("calma", 3), ARRIBA, { 18, 3 })
tira("ojo", 20, 0.15, 0.05, ataque("calma", 5))
tira("ojofino", 12, 0.05, 0.9, ataque("calma", 5))
tira("ojoarriba", 8, 0.3, 0.6, ataque("calma", 5), ARRIBA)
-- pegado a él por el lado del martillo: le toca el azote
local function harto(lista, i, furia)
	return function() M.avanzar(1.4) ataque(lista, i, furia)() end
end
tira("azote", 16, 0.1, 0.05, harto("calma", 1), { L(22, 12, 17), L(0, 8, 6), 62 }, { 3, 11 })
tira("azotearriba", 6, 0.25, 0.3, harto("calma", 1), ARRIBA, { 3, 11 })
tira("fase", 28, 0.13, 0.05, function() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end, IZQ)
tira("faselejos", 12, 0.28, 0.4, function() servidor(function() m.raiz:SetAttribute("Fase", 1) m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end, { L(54, 34, 3), L(0, 4, 0), 70 })
if m.fase == 1 then servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) end) M.avanzar(2) end
tira("reposo2", 8, 0.4, 0)
tira("reposo2izq", 4, 0.6, 0, nil, IZQ)
tira("camina2", 16, 0.1, 1.2, function() Config.Enemigos.JefeAutomata.velocidad = VELOCIDAD servidor(function() m.pos = v3(C.X + 30, m.pos.Y, C.Z) end) end, LADO, { 22, 0 })
Config.Enemigos.JefeAutomata.velocidad = 0
tira("puno2", 28, 0.18, 0.05, ataque("furia", 1, true), LEJOS)
tira("engranes2", 8, 0.3, 0.3, ataque("furia", 3, true), ARRIBA)
tira("iman", 28, 0.2, 0.05, ataque("furia", 2, true), IZQ)
tira("garrazo", 12, 0.05, 3.05, ataque("furia", 2, true), IZQ)
tira("imanarriba", 8, 0.5, 0.6, ataque("furia", 2, true), ARRIBA)
tira("descarga", 30, 0.13, 0.05, ataque("furia", 4, true), IZQ)
tira("descargafina", 8, 0.05, 1.1, ataque("furia", 4, true), IZQ)
tira("descargaarriba", 6, 0.4, 0.9, ataque("furia", 4, true), ARRIBA)
-- desde la cámara del jugador
tira("suyapuno", 12, 0.25, 0.3, ataque("furia", 1, true), SUYA, { 24, 0 })
tira("suyacerca", 8, 0.4, 0.2, ataque("furia", 2, true), SUYA, { 13, -3 })
tira("suyavapor", 8, 0.35, 0.5, ataque("furia", 5, true), SUYA, { 20, 2 })
tira("suyachorro", 12, 0.15, 0.7, ataque("furia", 3, true), SUYA, { 28, 7 }) -- la losa donde está parado revienta
tira("muerte", 32, 0.145, 0.1, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, nil)
fin()
