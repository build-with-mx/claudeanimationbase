-- El Faraón Maldito contra dos robots de nivel 13, y contra uno solo.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local equipo = { M.entrar("Robo1"), M.entrar("Robo2") }
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do
	preparar(j, 13, if i == 1 then { "Espada|3", "Runas|3" } else { "Lanza|3", "Rayo|3" }, 5, 1).partida.mision = 8
end
local cayo, segundos, muertes = peleaDeJefe("JefeFaraon", equipo, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
for _, j in equipo do
	local e = J.estado(j)
	local propio = false
	for k in e.partida.objetos do propio = propio or string.find(k, "^Maldicion|") ~= nil end
	revisar("Premio para " .. j.Name, e.partida.mision == 9 and e.partida.esencias == 3 and (propio or e.partida.intentos.JefeFaraon == 1), `poder del jefe: {propio}`)
end
M.salir(equipo[2])
teletransportar(equipo[1], 0, 20)
robots[equipo[1]].destino = nil
M.avanzar(185)
cayo, segundos, muertes = peleaDeJefe("JefeFaraon", { equipo[1] }, 420)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
fin()
