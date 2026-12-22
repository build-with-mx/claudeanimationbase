-- Un robot juega desde cero: primer cofre, misiones, enemigos, cofres y mejoras. Sólo usa los botones.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local j = M.entrar("Robo")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
local muertes, antesVivo = 0, true
local function mision() return Config.Misiones[e.partida.mision].id end
local function nivelDe(f) return atr(j, "Rel" .. f) end
local function ir(x, z, cerca, limite)
	r.destino, r.cerca = v3(x, 3, z), cerca or 4
	return M.avanzar(limite or 60, function() return vivo(j) and plano(raiz(j).Position - r.destino).Magnitude <= r.cerca + 1 end)
end
local turno = 0
local function pelear(filtro, segundos, hasta)
	local limite = M.tiempo() + segundos
	while M.tiempo() < limite and not hasta() and #M.errores == 0 do
		if vivo(j) then
			antesVivo = true
			local pos = raiz(j).Position
			local x, d = enemigoCerca(pos, filtro)
			local bajo = hum(j).Health < hum(j).MaxHealth * 0.35
			if x and not bajo then
				local ancho = Config.Enemigos[x.Name].radio
				local lejos = if atr(j, "Modo") == "poder" then 26 else 6 + ancho
				r.destino, r.cerca = x.Position, lejos
				if d < lejos + 4 then
					mirar(j, x.Position)
					turno += 1
					M.pulsar(j, if turno % 7 == 0 then "Arma2" elseif turno % 11 == 0 then "Arma4" elseif turno % 5 == 0 then "Arma3" elseif turno % 6 == 0 then "Poder2" elseif turno % 13 == 0 then "Poder3" else "Basico")
					if turno % 40 == 0 then M.pulsar(j, "Cambiar") end
				end
			else
				r.destino, r.cerca = v3(0, 3, -20), 3 -- a curarse
				M.avanzar(1.5)
			end
		elseif antesVivo then
			muertes += 1
			antesVivo = false
		end
		M.avanzar(0.12)
	end
	return hasta()
end

ir(0, 12, 3)
abrirCofre(j, "elegido") M.avanzar(0.5)
revisar("El primer cofre da un poder y avanza la misión", atr(j, "Poder") ~= "" and mision() == "cambiar", `{atr(j, "Poder")} a los {math.floor(M.tiempo())} s`)
abrirCofre(j, "elegido") M.avanzar(0.5)
revisar("El Cofre del Elegido regala 3 pociones", e.partida.consumibles.PocionVida == 3)
M.pulsar(j, "Poder1") M.avanzar(0.5)
revisar("Usa el poder con su propio botón", atr(j, "Modo") == "poder" and mision() == "cazar", `{atr(j, "Modo")} {mision()}`)
M.pulsar(j, "Cambiar") M.avanzar(0.4)
revisar("F vuelve al arma", atr(j, "Modo") == "arma")
ir(0, -95, 5)
local normal = function(x) return string.sub(x.Name, 1, 4) ~= "Jefe" and x.Position.Z < 0 end
revisar("Vence a 3 enemigos", pelear(normal, 240, function() return mision() ~= "cazar" end), `{math.floor(M.tiempo())} s, {muertes} muertes, nivel {e.partida.nivel}`)
revisar("Sube de nivel y puede repartir puntos", e.partida.puntos > 0, e.partida.puntos)
local function repartir()
	local i = 0
	while e.partida.puntos > 0 and i < 200 do
		i += 1
		M.remoto(j, "SubirAtributo", ({ "Vida", "Arma", "Poder", "Velocidad", "Energia" })[i % 5 + 1])
		M.avanzar(0.1)
	end
end
repartir()
revisar("Misión de atributos", mision() == "mejora", mision())
revisar("Ya puede pagar su primera mejora", e.partida.monedas >= Config.precioMejora(0), `{e.partida.monedas} monedas`)
teletransportar(j, 40, 0) M.avanzar(1)
M.remoto(j, "Mejorar", "Espada", 0) M.avanzar(0.3)
revisar("Mejora la espada en la forja", atr(j, "MejoraEspada") == 1 and mision() == "cofres", mision())
teletransportar(j, 0, -95) M.avanzar(0.5)
for _, c in { { "comun1", -60, -122 }, { "comun2", 85, -157 } } do
	local llego = ir(c[2], c[3], 5, 90)
	if not llego then teletransportar(j, c[2], c[3]) M.avanzar(2.5) end
	abrirCofre(j, c[1]) M.avanzar(0.5)
end
revisar("Abre 2 cofres; ya desbloqueó un ataque peleando", mision() == "jefe", `{mision()}, espada nivel {nivelDe("Espada")}`)
local antes = e.partida.monedas
abrirCofre(j, "comun2") M.avanzar(0.3)
revisar("El cofre no se abre dos veces seguidas", e.partida.monedas == antes)
pelear(normal, 1500, function() if e.partida.puntos > 0 then repartir() end return e.partida.nivel >= 7 end)
revisar("Llega a nivel 7", e.partida.nivel >= 7, `{math.floor(M.tiempo() / 60)} min, {muertes} muertes, {e.partida.monedas} monedas, espada nivel {nivelDe("Espada")}, poder nivel {nivelDe(e.partida.poder)}`)
fin()
