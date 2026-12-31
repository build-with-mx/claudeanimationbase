-- La postura del cuerpo en el momento del golpe, de cerca y sin efectos: combos de cada arma y sus otros ataques. (--dato cual=Dagas,Marea para ver sólo ésas)
M.iniciar(FUENTES)
M.avanzar(1)
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.workspace.CurrentCamera.ViewportSize = { X = 300, Y = 260 }
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local e = J.estado(j)
e.entidad.invulnerable = 1e9
for _, f in string.split(M.datos.cual or "Espada,Lanza,Martillo,Guadana,Arco,Fuego", ",") do
	darReliquia(j, f, 3, 30, 0)
	teletransportar(j, 118, 110)
	mirar(j, v3(180, 3, 110))
	M.avanzar(2)
	local fam = Hab.Familias[f]
	for _, i in { 1, 1, 1, 1, 2, 3, 4 } do
		e.energia, e.recargas = 200, {}
		if i > 1 then teletransportar(j, 118, 110) mirar(j, v3(180, 3, 110)) M.avanzar(1.6) end
		local h = fam.habilidades[i]
		atacar(j, i)
		M.avanzar(math.max(0.04, (h.retraso or 0.1) + 0.02))
		local p = raiz(j).Position
		M.foto({ nombre = f .. i, de = j, cuerpo = true, cam = { p.X + 3, p.Y + 2.5, p.Z + 10, p.X + 1, p.Y + 0.4, p.Z } })
		M.avanzar(math.max(0.3, h.espera * (if i == 1 then 1 else 0) + 0.05))
	end
end
fin()
