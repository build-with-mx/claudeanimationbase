-- El Señor de la Guerra contra dos robots de nivel 21, y contra uno solo. Con su modelo puesto: la pelea entera corre
-- con su cuerpo, sus picos y su escudo tirado en pantalla. (Golpe por golpe: guerra_golpes.)
M.ponerModelos({ JefeGuerra = piezasDe("JefeGuerra") })
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local equipo = { M.entrar("Robo1"), M.entrar("Robo2") }
for _, j in equipo do robot(j) end
M.avanzar(3)
for i, j in equipo do
	local p = preparar(j, 21, if i == 1 then { "Martillo|4", "Maldicion|4" } else { "Espada|4", "Rayo|4" }, 24, 1).partida
	p.mision = mision("guerra")
	for _, antes in { "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata" } do p.vencidos[antes] = 1 end -- si no, regresaría a la misión de quien le falta
end
-- lo que el servidor le anuncia a las pantallas durante la pelea, y si alguna vez abrió la guardia
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local gestos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, pos, d)
	if tipo == "gesto" and d and d.gesto then gestos[d.gesto] = (gestos[d.gesto] or 0) + 1 end
	return efecto(tipo, pos, d)
end
local function sueltos(nombre)
	local n = 0
	for _, x in M.workspace:GetDescendants() do
		if x.Name == nombre then n += 1 end
	end
	return n
end
local cayo, segundos, muertes = peleaDeJefe("JefeGuerra", equipo, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
revisar("En la pelea usó sus dos caras: tajo, juicio y ariete, y con el látigo la tijera", (gestos.tajo or 0) > 0 and (gestos.juicio or 0) > 0 and (gestos.ariete or 0) > 0 and (gestos.tijera or 0) > 0 and gestos.fase == 1, `tajo {gestos.tajo}, juicio {gestos.juicio}, ariete {gestos.ariete}, tijera {gestos.tijera}, se transformó {gestos.fase}`)
M.avanzar(0.5)
revisar("Mientras cae su cuerpo sigue en pantalla", cuerpoDe(equipo[1], "JefeGuerra") ~= nil)
M.avanzar(9)
revisar("…y después no queda nada suyo: ni cuerpo, ni picos, ni el escudo tirado", cuerpoDe(equipo[1], "JefeGuerra") == nil and sueltos("Pico") + sueltos("Escudo") + sueltos("FantasmaEspadaD") == 0, `{sueltos("Pico")} picos, {sueltos("Escudo")} escudos`)
local esencias, da = 0, M.modulo("ReplicatedStorage/Compartido/Config").Enemigos.JefeGuerra.jefe.esencias
for _, j in equipo do
	local e = J.estado(j)
	esencias += e.partida.esencias
	local propio = e.partida.reliquias.Sombra ~= nil
	revisar("Premio para " .. j.Name, e.partida.mision > mision("guerra") and (e.partida.esencias == da or e.partida.esencias == da + 1) and (propio or e.partida.intentos.JefeGuerra == 1), `poder del jefe: {propio}`)
end
revisar("El mejor de la ronda recibe una esencia más", esencias == 2 * da + 1, esencias)
M.salir(equipo[2])
teletransportar(equipo[1], 0, 20)
robots[equipo[1]].destino = nil
M.avanzar(185)
cayo, segundos, muertes = peleaDeJefe("JefeGuerra", { equipo[1] }, 420)
revisar("También se puede vencer solo", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
local quejas = 0
for _, a in M.avisos do
	if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end
end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
