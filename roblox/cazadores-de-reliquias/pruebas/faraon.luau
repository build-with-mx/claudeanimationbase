-- El Faraón Maldito contra dos robots de nivel 13, y contra uno solo. Golpe por golpe, en faraon_golpes.
M.ponerModelos({ JefeFaraon = piezasDe("JefeFaraon") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local equipo = { M.entrar("Robo1"), M.entrar("Robo2") }
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do
	local p = preparar(j, 13, if i == 1 then { "Espada|3", "Runas|3" } else { "Lanza|3", "Rayo|3" }, 17, 1).partida
	p.mision = mision("faraon")
	for _, antes in { "JefePiedra", "JefeAlba" } do p.vencidos[antes] = 1 end -- si no, regresaría a la misión de quien le falta
end
local cayo, segundos, muertes = peleaDeJefe("JefeFaraon", equipo, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
local esencias, da = 0, M.modulo("ReplicatedStorage/Compartido/Config").Enemigos.JefeFaraon.jefe.esencias
for _, j in equipo do
	local e = J.estado(j)
	esencias += e.partida.esencias
	local propio = e.partida.reliquias.Maldicion ~= nil
	revisar("Premio para " .. j.Name, e.partida.mision > mision("faraon") and (e.partida.esencias == da or e.partida.esencias == da + 1) and (propio or e.partida.intentos.JefeFaraon == 1), `poder del jefe: {propio}`)
end
revisar("El mejor de la ronda recibe una esencia más", esencias == 2 * da + 1, esencias)
M.avanzar(11)
revisar("Su cuerpo se vuelve arena y no deja nada tirado", cuerpoDe(equipo[1], "JefeFaraon") == nil)
M.salir(equipo[2])
teletransportar(equipo[1], 0, 20)
robots[equipo[1]].destino = nil
M.avanzar(185)
cayo, segundos, muertes = peleaDeJefe("JefeFaraon", { equipo[1] }, 420)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
local tropiezos = {}
for _, a in M.avisos do if string.find(a, "[jefe]", 1, true) then table.insert(tropiezos, a) end end
revisar("Ninguna pantalla tropezó con su guion en las dos peleas", #tropiezos == 0, tropiezos[1])
fin()
