-- El campanario que se comió la selva, de donde se sube con el Dragón: desde el camino, de frente, adentro y por detrás.
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
teletransportar(j, -100, -340) mirar(j, v3(-126, 0, -350)) M.avanzar(4)
M.foto({ nombre = "jugador", gui = j })
for nombre, c in {
	camino = { -10, 14, -300, -126, 14, -350 }, cerca = { -94, 8, -338, -126, 12, -350 }, lado = { -118, 12, -308, -126, 12, -350 }, atras = { -164, 20, -372, -126, 12, -350 }, alto = { -90, 52, -310, -126, 10, -350 }, dentro = { -110, 6, -344, -126, 9, -350 },
} do
	M.foto({ nombre = nombre, de = j, cam = c, lejos = 420 })
end
fin()
