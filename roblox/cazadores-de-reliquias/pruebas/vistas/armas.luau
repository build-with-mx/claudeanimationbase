-- Las armas de pixel art en la mano: sin rework y despiertas del todo. (--dato cual=Dagas,Marea para ver sólo ésas · lado=atras|frente · guardia=1: en guardia, recién pegado)
M.ponerModelos({ Armas = piezasDe("Armas"), Armas2 = piezasDe("Armas2"), Armas3 = piezasDe("Armas3"), Armas4 = piezasDe("Armas4"), Armas5 = piezasDe("Armas5"), Armas6 = piezasDe("Armas6"), Equipo = piezasDe("Equipo") })
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta, x.velocidad = 0, 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(6)
M.workspace.CurrentCamera.ViewportSize = { X = 460, Y = 340 }
J.estado(j).entidad.invulnerable = 1e9
local X, Z = 118, 110
local LADOS = { atras = { -9, 6.5, 2.5, 3, 3, 0 }, juego = { -13, 9.5, 1, 4, 3, 0 }, frente = { 9, 5, 3.5, 0, 3, 0 }, lado = { 6, 5.4, 12, 2, 3, 0 } }
local L = LADOS[M.datos.lado or "lado"]
for _, f in if M.datos.cual then string.split(M.datos.cual, ",") else Hab.Orden do
	for _, w in { 0, 2 } do
		darReliquia(j, f, if w > 0 then 5 else 2, 45, w)
		teletransportar(j, X, Z)
		mirar(j, v3(X + 60, 3, Z))
		M.avanzar(1.6)
		if M.datos.guardia then atacar(j, 1, Hab.Familias[f].tipo) M.avanzar(1.2) end -- después de pegar se queda un rato en guardia
		M.foto({ nombre = f .. w, de = j, cuerpo = true, campo = 46, cam = { X + L[1], L[2], Z + L[3], X + L[4], L[5], Z + L[6] } })
	end
end
fin()
