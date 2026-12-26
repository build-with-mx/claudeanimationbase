-- La Puerta de los Ocho Sellos, al oeste del refugio: cerrada, con tres sellos encendidos, abriéndose y abierta.
vestir("JefeDios")
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 960, Y = 540 }
local p = J.estado(j).partida
p.nivel = 45
local puerta = M.workspace.Mapa.EntradaAtrio.CFrame
local function toma(nombre, desde, hacia) local a, b = puerta * desde, puerta * hacia M.foto({ nombre = nombre, de = j, cam = { a.X, a.Y, a.Z, b.X, b.Y, b.Z }, lejos = 420 }) end
local pie = puerta * v3(0, 0, -30)
teletransportar(j, pie.X, pie.Z) mirar(j, puerta.Position)
M.avanzar(3)
toma("lejos", v3(6, 9, -96), v3(0, 14, 0))
toma("cerrada", v3(0, 9, -44), v3(0, 14, 0))
local function sellos(n)
	for i, s in Config.Sellos do p.vencidos[s.jefe] = if i <= n then 1 else 0 end
	M.lanzarEn("servidor", function() J.publicar(J.estado(j)) end)
end
sellos(3) M.avanzar(1.5)
toma("tres", v3(0, 9, -44), v3(0, 14, 0))
M.foto({ nombre = "jugador", gui = j })
sellos(8) M.avanzar(1.2)
toma("rodando", v3(0, 9, -44), v3(4, 14, 0))
M.avanzar(3)
toma("abierta", v3(0, 9, -44), v3(4, 14, 0))
toma("abiertacerca", v3(-6, 8, -20), v3(0, 14, 2))
toma("lado", v3(-40, 14, -30), v3(4, 14, 0))
M.foto({ nombre = "jugadorabierta", gui = j })
fin()
