-- Enemigos y jefes: quietos y atacando.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 640, Y = 400 }
J.estado(j).entidad.invulnerable = 1e9
teletransportar(j, 0, -100) M.avanzar(2.5)
for _, tipo in { "Centinela", "Espiritu" } do
	local g = enemigoCerca(raiz(j).Position, function(x) return x.Name == tipo end)
	M.foto({ nombre = tipo, de = j, cam = { g.Position.X + 6, 6, g.Position.Z + 12, g.Position.X, 3.5, g.Position.Z } })
end
for _, tipo in Config.OrdenJefes do
	local z = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	M.grabando = false
	teletransportar(j, cx, cz + 34) M.avanzar(1.2)
	local g = M.workspace.Enemigos:FindFirstChild(tipo)
	mirar(j, g.Position)
	M.foto({ nombre = tipo .. "-frente", de = j, cam = { g.Position.X + 12, 9, g.Position.Z + 38, g.Position.X, 13, g.Position.Z } })
	M.foto({ nombre = tipo .. "-jugador", gui = j })
	M.grabando = true
	for i = 1, 8 do -- sus ataques, cada segundo y medio
		M.avanzar(1.5)
		g = M.workspace.Enemigos:FindFirstChild(tipo)
		mirar(j, g.Position)
		M.foto({ nombre = tipo .. "-ataque" .. i, de = j, cam = { g.Position.X + 26, 17, g.Position.Z + 44, g.Position.X, 9, g.Position.Z + 8 } })
	end
end
fin()
