-- El Señor de la Guerra contra dos robots de nivel 21, y contra uno solo.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local equipo = { M.entrar("Robo1"), M.entrar("Robo2") }
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do
	preparar(j, 21, if i == 1 then { "Martillo|4", "Maldicion|4" } else { "Espada|4", "Rayo|4" }, 8, 1).partida.mision = 10
end
local cayo, segundos, muertes = peleaDeJefe("JefeGuerra", equipo, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
for _, j in equipo do
	local e = J.estado(j)
	local propio = false
	for k in e.partida.objetos do propio = propio or string.find(k, "^Sombra|") ~= nil end
	revisar("Premio para " .. j.Name, e.partida.mision == 11 and e.partida.esencias == 5 and (propio or e.partida.intentos.JefeGuerra == 1), `poder del jefe: {propio}`)
end
M.salir(equipo[2])
teletransportar(equipo[1], 0, 20)
robots[equipo[1]].destino = nil
M.avanzar(185)
cayo, segundos, muertes = peleaDeJefe("JefeGuerra", { equipo[1] }, 420)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
fin()
