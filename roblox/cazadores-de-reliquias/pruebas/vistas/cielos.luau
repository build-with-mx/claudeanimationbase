-- Cada lugar con su luz y su cielo pintado, desde atrás del jugador; y la torre de Alba, hacia la noche y hacia el sol.
vestir("JefeAlba", "JefePiedra", "JefeFaraon", "JefeGuerra", table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(12)
J.estado(j).entidad.invulnerable = 1e9
M.workspace.CurrentCamera.ViewportSize = { X = 1280, Y = 720 }
for x in M.modulo("ServerScriptService/Juego/Combate").entidades do x.aturdido = 1e9 end
local alba = BASES.JefeAlba
local function sitio(nombre, p, hacia, alto)
	teletransportar(j, p.X, p.Z) mirar(j, hacia) M.avanzar(3.5)
	local d = plano(p - hacia).Unit
	local ojo = p + d * 13 + d:Cross(v3(0, 1, 0)) * 3
	M.foto({ nombre = nombre, de = j, lejos = 460, cam = { ojo.X, 8, ojo.Z, hacia.X, alto, hacia.Z } })
end
sitio("refugio", v3(-3, 3, 36), v3(-14, 3, 0), 9)
sitio("ruinas", v3(4, 3, -150), v3(-60, 3, -260), 12)
sitio("templo", v3(0, 3, -520), v3(0, 3, -600), 16)
sitio("roja", v3(0, 3, 210), v3(0, 3, 300), 12)
sitio("tumba", v3(-262, 3, -260), v3(-330, 3, -260), 16)
sitio("guerra", v3(262, 3, -260), v3(330, 3, -260), 16)
sitio("alba", alba * v3(0, 3, -40), alba.Position, 12)
sitio("alba-sol", alba * v3(0, 3, 40), alba.Position, 14)
fin()
