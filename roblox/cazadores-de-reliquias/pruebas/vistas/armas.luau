-- Las 14 armas de pixel art en la mano: sin rework y despiertas del todo, y los objetos de la barra.
M.ponerModelos({ Armas = piezasDe("Armas"), Equipo = piezasDe("Equipo") })
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta, x.velocidad = 0, 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(6)
M.workspace.CurrentCamera.ViewportSize = { X = 460, Y = 340 }
J.estado(j).entidad.invulnerable = 1e9
local X, Z = 118, 70
for _, f in Hab.Orden do
	for _, w in { 0, 2 } do
		darReliquia(j, f, if w > 0 then 6 else 2, 45, w)
		teletransportar(j, X, Z)
		mirar(j, v3(X + 60, 3, Z))
		M.avanzar(1.6)
		M.foto({ nombre = f .. w, de = j, campo = 46, cam = { X + 6, 5.4, Z + 12, X + 2, 3, Z } })
	end
end
fin()
