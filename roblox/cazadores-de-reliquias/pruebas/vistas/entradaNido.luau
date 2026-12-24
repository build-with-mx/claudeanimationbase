-- La Pluma Eterna en las ruinas, de donde se va con el Fénix: desde el camino, de cerca y por detrás.
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
teletransportar(j, 136, -302) mirar(j, v3(158, 0, -310)) M.avanzar(4)
M.foto({ nombre = "jugador", gui = j })
for nombre, c in {
	camino = { 30, 12, -270, 150, 10, -308 }, cerca = { 141, 7, -300, 158, 9, -310 }, lado = { 150, 9, -334, 158, 9, -310 }, atras = { 184, 13, -322, 158, 8, -310 }, alto = { 128, 52, -282, 158, 4, -310 }, dentro = { 148, 6, -306, 158, 14, -310 },
} do
	M.foto({ nombre = nombre, de = j, cam = c, lejos = 420 })
end
fin()
