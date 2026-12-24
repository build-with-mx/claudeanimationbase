-- El Señor de la Guerra: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (JefeGuerra.glb y .json, los hace el taller). QUE: cuáles tiras; vacío = todas.
local QUE = {}
M.ponerModelos({ JefeGuerra = piezasDe("JefeGuerra") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeGuerra
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
local VELOCIDAD = Config.Enemigos.JefeGuerra.velocidad
Config.Enemigos.JefeGuerra.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeGuerra" then m = x end end
local C = v3(306, 0, -260)
local function sitio(x, z) teletransportar(j, C.X + x, C.Z + z) mirar(j, C + v3(0, 8, 0)) end
m.listo = 1e9
sitio(6, 30)
M.avanzar(3.5)
local function servidor(f)
	M.lanzarEn("servidor", f)
end
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos. `donde`: dónde se para el jugador.
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	m.pos, m.mira = v3(C.X, m.pos.Y, C.Z), v3(0, 0, 1)
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
	local d = donde or { 6, 30 }
	sitio(d[1], d[2])
	M.avanzar(1.6)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	local a, b = cam and cam[1] or v3(18, 11, 27), cam and cam[2] or v3(0, 8, 0)
	for i = 1, cuantas do
		local centro = if cam and cam[4] then v3(m.pos.X, 0, m.pos.Z) else C -- la cámara lo sigue
		local de, a2 = centro + a, centro + b
		M.foto({ nombre = `{nombre}-{string.format("%02d", i)}`, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam and cam[3] or 58, lejos = 420, fijo = "guerra" })
		M.avanzar(cada)
	end
	M.avanzar(1.5)
end
-- Por su cuenta no ataca (su plan queda en blanco): cada tira le lanza el ataque que quiere ver.
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
local function ataque(lista, i, furia)
	return function()
		servidor(function()
			local p = J.posicion(j)
			suyos[lista][i](m, p, M.tiempo(), furia or false)
		end)
	end
end
local LADO, ARRIBA, LEJOS = { v3(30, 8, 3), v3(0, 7.5, 1), 50, true }, { v3(4, 62, 30), v3(0, 0, 8), 62 }, { v3(44, 22, 52), v3(0, 6, 12), 62 }
local OTRO = { v3(-18, 10, 26), v3(0, 7, 2), 58 }
tira("quieto", 8, 0.4, 0)
tira("quietolado", 4, 0.8, 0, nil, LADO)
tira("alerta", 12, 0.14, 0.05, function() servidor(function() Plan.alerta(m, M.tiempo()) end) end)
tira("anda", 16, 0.1, 1.2, function() Config.Enemigos.JefeGuerra.velocidad = VELOCIDAD m.pos = v3(C.X, m.pos.Y, C.Z - 30) end, LADO, { 0, 40 })
Config.Enemigos.JefeGuerra.velocidad = 0
tira("tajo", 20, 0.1, 0.05, ataque("calma", 1))
tira("tajofino", 12, 0.05, 0.6, ataque("calma", 1))
tira("tajoarriba", 12, 0.1, 0.4, ataque("calma", 1), ARRIBA)
-- si te quedas cerca, del tajo pasa al pisotón sin descansar
tira("combo", 24, 0.1, 0.5, ataque("calma", 1), OTRO, { 4, 12 })
tira("pisoton", 16, 0.11, 0.05, ataque("furia", 4), OTRO, { 4, 16 })
tira("pisotonlejos", 8, 0.11, 0.5, ataque("furia", 4), LEJOS, { 4, 16 })
tira("juicio", 28, 0.14, 0.05, ataque("calma", 3), { v3(20, 12, 30), v3(-2, 7, 5), 62 })
tira("juiciofino", 12, 0.05, 0.95, ataque("calma", 3), { v3(20, 12, 30), v3(-2, 7, 5), 62 })
tira("juiciolejos", 8, 0.2, 1.1, ataque("calma", 3), LEJOS)
tira("ariete", 20, 0.12, 0.05, ataque("calma", 2), { v3(50, 14, 23), v3(0, 6, 23), 60 }, { 0, 44 })
tira("arietecerca", 10, 0.1, 0.05, ataque("calma", 2), nil, { 0, 44 })
tira("choque", 28, 0.16, 0.5, function()
	servidor(function() suyos.calma[3](m, J.posicion(j), M.tiempo(), false) end)
	M.avanzar(3.9)
	servidor(function() m.ocupado = 0 suyos.calma[2](m, J.posicion(j), M.tiempo(), false) end)
end, { v3(30, 12, 34), v3(-2, 7, 10), 60 }, { -5, 44 })
tira("fase", 28, 0.13, 0.05, function() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end, { v3(28, 13, 38), v3(0, 10, 0), 60 })
if m.fase == 1 then servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) end) M.avanzar(2) end
tira("quieto2", 8, 0.4, 0)
tira("anda2", 16, 0.1, 1.2, function() Config.Enemigos.JefeGuerra.velocidad = VELOCIDAD m.pos = v3(C.X, m.pos.Y, C.Z - 30) end, LADO, { 0, 40 })
Config.Enemigos.JefeGuerra.velocidad = 0
tira("tajo2", 28, 0.1, 0.05, ataque("furia", 1, true), LEJOS)
tira("reves", 16, 0.07, 0.75, ataque("furia", 1, true))
tira("circulo", 28, 0.12, 0.05, ataque("furia", 4, true), { v3(30, 40, 50), v3(0, 2, 6), 66 }, { 4, 10 })
tira("circulofino", 12, 0.05, 1.05, ataque("furia", 4, true), { v3(30, 40, 50), v3(0, 2, 6), 66 }, { 4, 10 })
tira("circulocerca", 16, 0.12, 0.3, ataque("furia", 4, true), nil, { 4, 10 })
tira("tijera", 20, 0.1, 0.05, ataque("furia", 2, true), { v3(50, 26, 60), v3(0, 6, 24), 62 }, { 0, 34 })
tira("juicio2", 28, 0.15, 0.05, ataque("furia", 3, true), LEJOS)
tira("muerte", 32, 0.17, 0.1, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, { v3(26, 13, 36), v3(0, 7, -1), 60 })
fin()
