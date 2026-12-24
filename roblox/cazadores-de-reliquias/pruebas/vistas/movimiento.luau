-- Los movimientos de pelea: el remate de cada combo, esquivar hacia todos lados, los saltos en el aire, el paso veloz y la esquiva justa.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Hab, En = M.modulo("ReplicatedStorage/Compartido/Habilidades"), M.modulo("ServerScriptService/Juego/Enemigos")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 360, Y = 270 }
local e = J.estado(j)
e.entidad.invulnerable = 1e9
M.lanzarEn("servidor", function() e.partida.nivel = 20 J.publicar(e) end)
for _, x in En.lista() do x.info = table.clone(x.info) x.info.alerta, x.info.velocidad = 0, 0 end
local m, d
for _, x in En.lista() do
	for a = 0, 330, 30 do
		local w = v3(math.sin(math.rad(a)), 0, math.cos(math.rad(a)))
		local lado = v3(w.Z, 0, -w.X)
		local ojo = v3(x.pos.X, 5, x.pos.Z)
		if not m and not x.info.jefe and x.tipo ~= "Espiritu" and not pared(ojo, w, 40) and not pared(ojo + w * 4, lado, 22) and not pared(ojo + w * 20, lado, 26) then m, d = x, w end
	end
end
m.entidad.quitarVida = function() end
local lado = v3(d.Z, 0, -d.X)
local function ponte(dist) teletransportar(j, m.pos.X + d.X * dist, m.pos.Z + d.Z * dist) mirar(j, m.pos) end
-- de costado, a `lejos` del centro de la acción
local function foto(nombre, centro, lejos, alto)
	local c = centro + lado * lejos + d * lejos * 0.35 + v3(0, alto or lejos * 0.4, 0)
	M.foto({ nombre = nombre, de = j, cam = { c.X, c.Y, c.Z, centro.X, centro.Y, centro.Z } })
end

for _, f in { "Espada", "Lanza", "Martillo", "Guadana", "Dragon", "Fuego", "Rayo", "Runas" } do
	darReliquia(j, f, 3, 30, 0)
	M.grabando = false
	ponte(7)
	M.avanzar(2)
	M.grabando = true
	local h = Hab.Familias[f].habilidades[1]
	for i = 1, 4 do
		e.energia, e.recargas = 200, {}
		atacar(j, 1, Hab.Familias[f].tipo)
		if i == 4 then
			M.avanzar((h.retraso or 0.1) + 0.06)
			foto("a" .. f .. "-1", m.pos + d * 3 + v3(0, 3.5, 0), 13)
			M.avanzar(0.12)
			foto("a" .. f .. "-2", m.pos + d * 3 + v3(0, 3.5, 0), 13)
		else
			M.avanzar(h.espera + 0.04)
		end
	end
end

-- Esquivar: caminando, y con la mirada fija a cada lado y atrás.
darReliquia(j, "Espada", 3, 30, 0)
local UIS = M.servicios.UserInputService
local function esquiva(nombre, hacia, fija)
	ponte(18)
	if atr(j, "Fijo") ~= fija then M.pulsar(j, "Fijar") end
	M.avanzar(1.2)
	hum(j).MoveDirection = hacia
	M.pulsar(j, "Esquivar")
	M.avanzar(0.12)
	foto(nombre, raiz(j).Position, 11, 3)
end
esquiva("besquiva1", -d, false)
esquiva("besquiva2", lado, true)
esquiva("besquiva3", -lado, true)
esquiva("besquiva4", d, true)
if atr(j, "Fijo") then M.pulsar(j, "Fijar") end

-- Saltos en el aire
ponte(18)
M.avanzar(1.5)
e.energia = 100
saltar(j) M.avanzar(0.25)
saltar(j) M.avanzar(0.1) foto("csalto1", raiz(j).Position - v3(0, 3, 0), 15, 2) M.avanzar(0.15)
saltar(j) M.avanzar(0.1) foto("csalto2", raiz(j).Position - v3(0, 5, 0), 17, 2)
M.pulsar(j, "Esquivar") M.avanzar(0.1) foto("csalto3", raiz(j).Position - v3(0, 4, 0), 17, 2)
M.avanzar(2.5)

-- Paso veloz: antes, al salir y al llegar
ponte(34)
M.avanzar(1.2)
e.energia, e.ultima.PasoVeloz = 100, 0
UIS.PreferredInput = M.Enum.PreferredInput.Touch
M.avanzar(0.3)
M.pulsar(j, "PasoVeloz")
M.avanzar(0.1) foto("dpaso1", m.pos + d * 19 + v3(0, 3, 0), 26, 9)
M.avanzar(0.12) foto("dpaso2", m.pos + d * 19 + v3(0, 3, 0), 26, 9)
M.avanzar(0.2) foto("dpaso3", m.pos + d * 5 + v3(0, 3, 0), 13)

-- Esquiva justa: el golpe pasa en plena esquiva
ponte(8)
M.avanzar(1.5)
e.entidad.invulnerable, e.energia = 0, 100
M.pulsar(j, "Esquivar")
M.avanzar(0.08)
M.lanzarEn("servidor", function() C.golpear(m.entidad, e.entidad, 10, { rareza = 1, fuerza = 1, centro = m.pos }) end)
M.avanzar(0.07) foto("ejusta1", raiz(j).Position, 12, 3.5)
M.avanzar(0.15) foto("ejusta2", raiz(j).Position, 12, 3.5)
M.foto({ nombre = "ejusta3", gui = j })
fin()
