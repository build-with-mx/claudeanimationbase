-- Los avisos y golpes de cuadritos que comparten los jefes, uno por uno, en tiras de fotos. QUE: cuáles; vacío = todos.
local QUE = {}
local nombres = {}
for n in M.mallas.JefePiedra or {} do table.insert(nombres, n) end
M.ponerModelos({ JefePiedra = nombres })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local T = M.modulo("ServerScriptService/Juego/Tacticas")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefePiedra.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefePiedra" then m = x end end
local C = v3(0, 0, -560)
m.listo = 1e9
teletransportar(j, C.X + 6, C.Z + 34)
M.avanzar(3.5)
local function tira(nombre, cuantas, cada, lanza)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	m.pos, m.mira, m.listo, m.ocupado = C, v3(0, 0, 1), 1e9, 0
	M.lanzarEn("servidor", lanza)
	for i = 1, cuantas do
		M.avanzar(cada)
		M.foto({ nombre = `{nombre}-{string.format("%02d", i)}`, de = j, cam = { C.X + 30, 34, C.Z + 58, C.X, 3, C.Z + 12 }, campo = 62, lejos = 420, fijo = "templo" })
	end
	M.avanzar(1.2)
end
local FRENTE = v3(0, 0, 1)
tira("abanico", 6, 0.2, function() T.zonaAvisada(m, { tipo = "abanico", pos = C, dir = FRENTE, r0 = 7, r1 = 28, angulo = 150 }, 0.95, 1) end)
tira("cruz", 6, 0.2, function() T.zonaAvisada(m, { tipo = "cruz", pos = C + v3(0, 0, 10), dir = v3(1, 0, 1), ancho = 6, frente = 30, lados = 30, atras = 30 }, 0.95, 1, nil, { tono = "ESPECTRO" }) end)
tira("corona", 6, 0.2, function() T.zonaAvisada(m, { tipo = "corona", pos = C, r0 = 12, r1 = 32 }, 0.95, 1) end)
tira("tablero", 6, 0.2, function() T.zonaAvisada(m, { tipo = "tablero", pos = C, medio = 32, casilla = 8, turno = 0 }, 0.95, 1, nil, { tono = "VENENO" }) end)
tira("charco", 6, 0.35, function() T.charco(m, { tipo = "carril", pos = C + v3(0, 0, 8), dir = v3(0.4, 0, 1), largo = 34, ancho = 9 }, 1.8, 1, "BRASA") end)
tira("muro", 6, 0.4, function() T.muro(m, { pos = C + v3(0, 0, -6), dir = FRENTE, ancho = 60, huecos = { { -22, -15 }, { 8, 15 } }, recorre = 40, vel = 22, alto = 11, aviso = 0.8, dano = 1, efecto = nil, tono = "ARENA" }) end)
tira("ola", 6, 0.4, function() T.muro(m, { pos = C + v3(0, 0, -6), dir = FRENTE, ancho = 60, huecos = {}, recorre = 40, vel = 22, alto = 4, aviso = 0.8, dano = 1, efecto = nil, tono = "HIELO" }) end)
tira("barrido", 6, 0.3, function() T.barrido(m, { pos = C, dir = FRENTE, angulo = 100, r0 = 12, r1 = 34, aviso = 0.7, dura = 1, sentido = 1, dano = 1, tono = "VENENO" }) end)
tira("abierto", 6, 0.3, function() T.abrir(m, 1.6) end)
fin()
