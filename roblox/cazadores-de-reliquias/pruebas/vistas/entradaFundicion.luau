-- El brazo caído y la jaula del elevador en las ruinas, de donde se baja con el Autómata: desde el camino, de cerca y por detrás.
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
teletransportar(j, 118, -78) mirar(j, v3(140, 0, -92)) M.avanzar(4)
M.foto({ nombre = "jugador", gui = j })
for nombre, c in {
	camino = { 40, 12, -108, 130, 6, -104 }, refugio = { 92, 12, -72, 132, 6, -102 }, cerca = { 118, 8, -88, 140, 6, -88 }, brazo = { 104, 7, -96, 122, 5, -114 }, atras = { 168, 14, -118, 130, 4, -98 }, alto = { 100, 60, -60, 130, 0, -102 },
} do
	M.foto({ nombre = nombre, de = j, cam = c, lejos = 420 })
end
fin()
