-- El Señor de la Guerra contra dos robots de nivel 21, y contra uno solo.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local equipo = { M.entrar("Robo1"), M.entrar("Robo2") }
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do
	preparar(j, 21, if i == 1 then { "Martillo|4", "Maldicion|4" } else { "Espada|4", "Rayo|4" }, 24, 1).partida.mision = mision("guerra")
end
local cayo, segundos, muertes = peleaDeJefe("JefeGuerra", equipo, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
local esencias = 0
for _, j in equipo do
	local e = J.estado(j)
	esencias += e.partida.esencias
	local propio = e.partida.reliquias.Sombra ~= nil
	revisar("Premio para " .. j.Name, e.partida.mision > mision("guerra") and (e.partida.esencias == 5 or e.partida.esencias == 6) and (propio or e.partida.intentos.JefeGuerra == 1), `poder del jefe: {propio}`)
end
revisar("El mejor de la ronda recibe una esencia más", esencias == 11, esencias)
M.salir(equipo[2])
teletransportar(equipo[1], 0, 20)
robots[equipo[1]].destino = nil
M.avanzar(185)
cayo, segundos, muertes = peleaDeJefe("JefeGuerra", { equipo[1] }, 420)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
fin()
