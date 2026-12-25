-- El barco encallado en la selva, de donde se va con el Leviatán: desde el camino, de frente, adentro y por detrás.
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
teletransportar(j, -118, -106) mirar(j, v3(-146, 0, -102)) M.avanzar(4)
M.foto({ nombre = "jugador", gui = j })
for nombre, c in {
	camino = { -30, 14, -128, -146, 8, -102 }, cerca = { -112, 9, -112, -146, 9, -102 }, lado = { -136, 13, -146, -146, 9, -102 }, atras = { -182, 18, -88, -146, 9, -102 }, alto = { -104, 50, -70, -146, 4, -102 }, dentro = { -128, 6, -105, -146, 6, -102 },
} do
	M.foto({ nombre = nombre, de = j, cam = c, lejos = 420 })
end
fin()
