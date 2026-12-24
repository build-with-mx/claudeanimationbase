-- Las nueve formas de caer. (--dato cual=Espada,Hielo para ver sólo ésas)
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
M.workspace.CurrentCamera.ViewportSize = { X = 400, Y = 280 }
local ea, eb = J.estado(a), J.estado(b)
for _, f in string.split(M.datos.cual or "Espada,Martillo,Runas,Maldicion,Fuego,Hielo,Rayo,Sombra,Alba,Cosmos", ",") do
	M.grabando = false
	teletransportar(a, -60, 300) teletransportar(b, -48, 300)
	mirar(a, v3(0, 3, 300)) mirar(b, v3(-100, 3, 300))
	M.avanzar(2.3)
	M.grabando = true
	eb.entidad.invulnerable, ea.entidad.invulnerable = 0, 1e9
	M.lanzarEn("servidor", function() Combate.golpear(ea.entidad, eb.entidad, 9000, { familia = f, rareza = 1, fuerza = 1 }) end)
	local hecho = 0
	for _, t in { 0.15, 0.45, 0.8, 1.2, 1.5, 2, 2.6, 3.2 } do
		M.avanzar(t - hecho)
		hecho = t
		M.foto({ nombre = f .. t, de = a, cam = { -44, 5.5, 312, -47, 2.6, 300 } })
	end
	M.avanzar(5)
end
fin()
