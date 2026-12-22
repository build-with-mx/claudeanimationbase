-- El Coloso contra robots de nivel 8: todos sus ataques, premio, suerte acumulada y reinicio.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local equipo = {}
for i = 1, 2 do
	local j = M.entrar("Robo" .. i)
	equipo[i] = j
	robot(j)
end
M.avanzar(3)
for i, j in equipo do
	local e = J.estado(j)
	e.partida.nivel, e.partida.puntos = 8, 21
	e.partida.mision = 6
	for k = 1, 21 do M.remoto(j, "SubirAtributo", ({ "Vida", "Arma", "Poder" })[k % 3 + 1]) M.avanzar(0.07) end
	M.lanzarEn("servidor", function() J.darObjeto(j, if i == 1 then "Martillo" else "Lanza", 2, "p") J.darObjeto(j, if i == 1 then "Rayo" else "Hielo", 2, "p") end)
end
local function jefe() return M.workspace.Enemigos:FindFirstChild("Coloso") end
local uno = equipo[1]
teletransportar(uno, 0, -500) M.avanzar(1.5)
teletransportar(uno, 0, -500) M.avanzar(1)
revisar("Con un jugador tiene su vida normal", jefe():GetAttribute("VidaMax") == 2200)
teletransportar(equipo[2], 10, -500) M.avanzar(1.5) teletransportar(equipo[2], 10, -500) M.avanzar(1)
revisar("Con dos jugadores tiene 60% más", jefe():GetAttribute("VidaMax") == 3520, jefe():GetAttribute("VidaMax"))
local muertes, turno, inicio, vivoAntes = 0, 0, M.tiempo(), {}
while jefe() and M.tiempo() - inicio < 420 and #M.errores == 0 do
	for i, j in equipo do
		local b = jefe()
		if b and vivo(j) then
			vivoAntes[j] = true
			local pos = raiz(j).Position
			if pos.Z > -478 then teletransportar(j, i * 12, -500) end -- vuelve rápido al templo
			local d = plano(b.Position - pos).Magnitude
			local lejos = if atr(j, "Modo") == "poder" then 30 else 13
			robots[j].destino, robots[j].cerca = b.Position, lejos
			turno += 1
			if d < lejos + 5 then
				mirar(j, b.Position)
				M.pulsar(j, ({ "Basico", "Habilidad2", "Basico", "Habilidad3", "Basico", "Habilidad4" })[turno % 6 + 1])
			end
			if turno % 70 == 0 then M.pulsar(j, "Cambiar") end
			if turno % 13 == 0 then
				hum(j).MoveDirection = (b.Position - pos):Cross(v3(0, 1, 0)).Unit
				M.pulsar(j, "Esquivar")
			end
		elseif vivoAntes[j] then
			vivoAntes[j] = false
			muertes += 1
		end
	end
	M.avanzar(0.12)
end
revisar("El Coloso cae ante 2 jugadores", jefe() == nil and #M.errores == 0, `{math.floor(M.tiempo() - inicio)} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
for i, j in equipo do
	local e = J.estado(j)
	local n = 0
	for _ in e.partida.objetos do n += 1 end
	local propio = false
	for k in e.partida.objetos do propio = propio or string.sub(k, 1, 6) == "Sombra" end
	revisar("Premio para " .. j.Name, e.partida.mision == 7 and e.partida.monedas >= 200 and (propio or e.partida.intentosJefe == 1), `{n} reliquias, poder del jefe: {propio}`)
end
-- suerte acumulada
local e = J.estado(uno)
local peor = 0
for _ = 1, 300 do
	e.partida.intentosJefe = 0
	local n = 0
	repeat
		n += 1
		local antes = e.partida.intentosJefe
		M.lanzarEn("servidor", function() J.premioJefe(uno) end)
	until e.partida.intentosJefe == 0 or n > 50
	peor = math.max(peor, n)
end
revisar("El poder del jefe siempre acaba saliendo", peor <= 19, `peor racha de 300: {peor} victorias`)
-- reaparece y se reinicia cuando nadie pelea
M.avanzar(125)
revisar("Reaparece", jefe() ~= nil)
teletransportar(uno, 0, -500) M.avanzar(3)
M.lanzarEn("servidor", function()
	for x in Combate.entidades do if x.nombre == "Coloso" then Combate.golpear(J.estado(uno).entidad, x, 300, { rareza = 1, fuerza = 1 }) end end
end)
local herido = jefe():GetAttribute("Vida")
for _, j in equipo do
	robots[j].destino = nil -- que no regresen caminando
	teletransportar(j, 0, 20)
end
M.avanzar(30)
revisar("Si todos se van, vuelve a empezar con su vida normal", herido == 3220 and jefe():GetAttribute("Vida") == 2200 and jefe():GetAttribute("VidaMax") == 2200, `{herido} → {jefe():GetAttribute("Vida")}`)
fin()
