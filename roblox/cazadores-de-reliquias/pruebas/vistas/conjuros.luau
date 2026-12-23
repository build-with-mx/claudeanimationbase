-- Las armas que forma cada poder: en guardia (sin rework y despierto) y en el momento del golpe de cerca.
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta, x.velocidad = 0, 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 380, Y = 300 }
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "Centinela" then m = x break end end
local X, Z = 118, 70
for _, f in Hab.Orden do
	local fam = Hab.Familias[f]
	if fam.cerca then
		for _, w in { 0, 2 } do
			darReliquia(j, f, if w > 0 then 5 else 2, 45, w)
			m.pos, m.casa, m.vida, m.vidaMax = v3(X + 200, 0, Z), v3(X + 200, 0, Z), 1e6, 1e6
			m.raiz.CFrame = M.CFrame.new(X + 200, m.info.altura / 2, Z)
			teletransportar(j, X, Z)
			mirar(j, v3(X + 60, 3, Z))
			M.grabando = true
			M.avanzar(2)
			M.foto({ nombre = f .. w .. "a", de = j, campo = 42, cam = { X + 7, 5, Z + 9, X + 1.4, 2.6, Z } })
			if w == 0 then
				m.pos, m.casa = v3(X + 9, 0, Z), v3(X + 9, 0, Z)
				m.raiz.CFrame = M.CFrame.new(X + 9, m.info.altura / 2, Z)
				M.avanzar(0.3)
				e.energia, e.recargas = 200, {}
				mirar(j, v3(X + 60, 3, Z))
				atacar(j, 1)
				M.avanzar((fam.cerca.retraso or 0.1) + 0.05)
				M.foto({ nombre = f .. "b", de = j, cam = { X - 4, 6, Z + 11, X + 4, 3, Z } })
				M.avanzar(0.12)
				M.foto({ nombre = f .. "c", de = j, cam = { X - 4, 6, Z + 11, X + 4, 3, Z } })
			end
		end
	end
end
fin()
