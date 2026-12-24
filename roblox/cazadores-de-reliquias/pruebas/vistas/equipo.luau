-- Las nueve piezas de los jefes puestas, por delante y por detrás.
M.ponerModelos({ Armas = piezasDe("Armas"), Equipo = piezasDe("Equipo") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 420, Y = 420 }
teletransportar(j, 118, 70) mirar(j, v3(118, 3, 200))
for _, jefe in M.modulo("ReplicatedStorage/Compartido/Config").OrdenJefes do
	M.lanzarEn("servidor", function() for _ = 1, 60 do J.premioJefe(j, jefe) end end)
	M.avanzar(0.3)
	for _, puesto in { "cabeza", "hombros", "espalda" } do M.remoto(j, "Ponerse", puesto, jefe) M.avanzar(0.2) end
	M.avanzar(4)
	local p = raiz(j).Position
	M.foto({ nombre = jefe .. "-frente", de = j, cam = { p.X + 3, p.Y + 1.6, p.Z + 9, p.X, p.Y + 0.4, p.Z } })
	M.foto({ nombre = jefe .. "-lado", de = j, cam = { p.X + 9, p.Y + 1.6, p.Z - 2, p.X, p.Y + 0.4, p.Z } })
	M.foto({ nombre = jefe .. "-atras", de = j, cam = { p.X - 3, p.Y + 2.2, p.Z - 9, p.X, p.Y + 0.4, p.Z } })
	robots[j].destino = v3(118, 3, 400) M.avanzar(1.2) -- corriendo se mueve la capa
	p = raiz(j).Position
	M.foto({ nombre = jefe .. "-corre", de = j, cam = { p.X - 8, p.Y + 2.5, p.Z - 6, p.X, p.Y + 0.4, p.Z } })
	robots[j].destino = nil
	teletransportar(j, 118, 70) mirar(j, v3(118, 3, 200)) M.avanzar(1)
end
fin()
