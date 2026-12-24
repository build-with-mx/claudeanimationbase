-- El Faraón Maldito: cada movimiento en una tira de fotos, con sus avisos y sus golpes de verdad.
-- Necesita su modelo en .herramientas/mallas (JefeFaraon.glb y .json, los hace el taller). QUE: cuáles tiras; vacío = todas.
local QUE = {}
M.ponerModelos({ JefeFaraon = piezasDe("JefeFaraon") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes").JefeFaraon
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 520, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos.JefeFaraon.velocidad = 0
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "JefeFaraon" then m = x end end
local C = v3(-306, 0, -260)
-- el jugador se para hacia la entrada (+X): el jefe lo mira a él
local function sitio(x, z) teletransportar(j, C.X + x, C.Z + z) mirar(j, C + v3(0, 8, 0)) end
m.listo = 1e9
sitio(26, 4)
M.avanzar(3.5)
local function servidor(f)
	M.lanzarEn("servidor", f)
end
-- `desde`: segundos después de lanzarlo en que empieza; una foto cada `cada` segundos. La cámara se da respecto al centro.
local function tira(nombre, cuantas, cada, desde, lanza, cam, donde)
	if #QUE > 0 and not table.find(QUE, nombre) then return end
	m.pos, m.mira = v3(C.X, m.pos.Y, C.Z), v3(1, 0, 0)
	m.ocupado, m.carga, m.listo = 0, nil, 1e9
	if m.raiz:GetAttribute("Cobra") then m.raiz:SetAttribute("Cobra", 1e9) end -- la cobra espera a su tira
	sitio((donde or v3(26, 0, 4)).X, (donde or v3(26, 0, 4)).Z)
	M.avanzar(1.6)
	if lanza then lanza() end
	if desde > 0 then M.avanzar(desde) end
	local a, b = cam and cam[1] or v3(40, 15, 30), cam and cam[2] or v3(2, 11, 0)
	for i = 1, cuantas do
		local de, a2 = C + a, C + b
		M.foto({ nombre = `{nombre}-{string.format("%02d", i)}`, de = j, cam = { de.X, de.Y, de.Z, a2.X, a2.Y, a2.Z }, campo = cam and cam[3] or 58, lejos = 420, fijo = "tumba" })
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
local MEDIA = { v3(38, 15, 20), v3(8, 9, 0), 60 }
local CERCA, ALTA, LEJOS = { v3(30, 13, 22), v3(2, 12, 0), 56 }, { v3(36, 40, 27), v3(11, 0, 0), 64 }, { v3(40, 17, 27), v3(12, 6, -2), 64 }
tira("quieto", 8, 0.4, 0, nil, CERCA)
tira("alerta", 12, 0.12, 0.1, function() servidor(function() Plan.alerta(m, M.tiempo()) end) end, CERCA)
tira("anda", 12, 0.12, 0.3, function() Config.Enemigos.JefeFaraon.velocidad = 12 m.listo = 1e9 sitio(56, 4) end, LEJOS)
Config.Enemigos.JefeFaraon.velocidad = 0
tira("gancho", 24, 0.1, 0.25, ataque("calma", 1), LEJOS)
tira("gancho-golpe", 12, 0.05, 0.6, ataque("calma", 1), LEJOS)
tira("plaga", 20, 0.16, 0.3, ataque("calma", 2), MEDIA)
tira("muro", 16, 0.14, 0.3, ataque("calma", 3), LEJOS)
tira("abierto", 8, 0.3, 1.7, ataque("calma", 3), CERCA)
tira("sellos", 20, 0.16, 0.3, ataque("calma", 5), MEDIA)
tira("fase", 28, 0.13, 0.2, function() servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) end, CERCA)
if m.fase == 1 then servidor(function() m.fase = 2 Plan.cambio(m, M.tiempo()) m.listo = 1e9 end) M.avanzar(5) end
tira("quieto2", 8, 0.4, 0, nil, CERCA)
tira("mordida", 12, 0.07, 0.1, function() servidor(function() m.raiz:SetAttribute("Cobra", M.tiempo()) m.raiz:SetAttribute("CobraCerca", 0) end) end, CERCA)
tira("gancho2", 20, 0.12, 0.25, ataque("furia", 1, true), LEJOS)
tira("cerco", 28, 0.17, 0.3, ataque("furia", 3, true), { v3(46, 36, 30), v3(20, 0, 2), 64 })
tira("juicio", 24, 0.16, 0.5, ataque("furia", 6, true), ALTA)
tira("juicio-golpe", 12, 0.05, 1.45, ataque("furia", 6, true), ALTA)
tira("sellos2", 20, 0.2, 0.3, ataque("furia", 4, true), ALTA)
tira("muro2", 16, 0.18, 0.3, ataque("furia", 5, true), LEJOS)
tira("muerte", 30, 0.2, 0.1, function() servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e6, nil, "Espada") end) end, CERCA)
fin()
