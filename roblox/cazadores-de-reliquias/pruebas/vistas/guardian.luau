-- El Guardián de pixel art: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (JefePiedra.glb y .json, los hace el taller). QUE: cuáles tiras; vacío = todas.
local QUE = {}
local nombres = {}
for n in M.mallas.JefePiedra or {} do table.insert(nombres, n) end
M.ponerModelos({ JefePiedra = nombres })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefePiedra
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefePiedra.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefePiedra" then m = x end end
local C = v3(0, 0, -560)
local function sitio(x, z) teletransportar(j, C.X + x, C.Z + z) mirar(j, C + v3(0, 8, 0)) end
m.listo = 1e9
sitio(6, 34)
M.avanzar(3.5)
print("piezas del jefe", #nombres, "cuerpo", M.workspace.CurrentCamera ~= nil)
local function servidor(f)
	M.lanzarEn("servidor", f)
end
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos.
local function tira(nombre, cuantas, cada, desde, lanza, cam)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	m.pos, m.mira = C, v3(0, 0, 1)
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
	sitio(6, 34)
	M.avanzar(1.2)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	local a, b = cam and cam[1] or v3(30, 15, 40), cam and cam[2] or v3(0, 11, 4)
	for i = 1, cuantas do
		local de, a2 = C + a, C + b
		M.foto({ nombre = `{nombre}-{string.format("%02d", i)}`, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam and cam[3] or 58, lejos = 420, fijo = "templo" })
		M.avanzar(cada)
	end
	M.avanzar(1.5)
end
local function ataque(lista, i, furia)
	return function()
		servidor(function()
			local p = J.posicion(j)
			Plan[lista][i](m, p, M.tiempo(), furia or false)
			m.listo = 1e9
		end)
	end
end
tira("quieto", 8, 0.4, 0)
tira("alerta", 12, 0.13, 0.1, function() servidor(function() Plan.alerta(m, M.tiempo()) end) end)
tira("anda", 12, 0.1, 1, function() Config.Enemigos.JefePiedra.velocidad = 11 m.pos = C + v3(0, 0, -24) end)
Config.Enemigos.JefePiedra.velocidad = 0
tira("punos", 20, 0.12, 0.2, ataque("calma", 1), { v3(48, 20, 52), v3(0, 8, 14), 62 })
tira("rueda", 20, 0.14, 0.2, ataque("calma", 2), { v3(66, 24, 40), v3(4, 8, 33), 66 })
tira("runas", 12, 0.14, 0.2, ataque("calma", 3))
tira("martillo", 20, 0.14, 0.2, ataque("calma", 4))
tira("fase", 24, 0.15, 0.1, function() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end, { v3(34, 16, 46), v3(0, 14, 0), 62 })
if m.fase == 1 then servidor(function() m.fase = 2 m.raiz:SetAttribute("Fase", 2) end) M.avanzar(2) end
tira("quieto2", 8, 0.4, 0)
tira("punos2", 24, 0.14, 0.2, ataque("furia", 1, true), { v3(48, 20, 52), v3(0, 8, 14), 62 })
tira("rayo", 20, 0.2, 0.2, ataque("furia", 2, true), { v3(48, 20, 52), v3(0, 8, 14), 62 })
tira("lluvia", 20, 0.16, 0.2, ataque("furia", 3, true), { v3(40, 24, 52), v3(0, 10, 6), 66 })
tira("rueda2", 20, 0.14, 0.2, ataque("furia", 4, true), { v3(66, 24, 40), v3(4, 8, 33), 66 })
tira("estallido", 20, 0.13, 0.2, ataque("furia", 5, true), { v3(40, 34, 50), v3(0, 6, 4), 66 })
tira("muerte", 28, 0.18, 0.1, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, { v3(36, 18, 50), v3(0, 14, 0), 64 })
fin()
