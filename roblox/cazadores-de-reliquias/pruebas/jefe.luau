-- El Guardián de Piedra contra robots de nivel 8 (con 3 ataques abiertos): premio, suerte acumulada y reinicio.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local VIDA, DE_DOS = Config.Enemigos.JefePiedra.vida, Config.Enemigos.JefePiedra.vida * (1 + Config.Jefe.VidaPorJugadorExtra) -- de uno solo y de dos
local equipo = {}
for i = 1, 2 do
	equipo[i] = M.entrar("Robo" .. i)
	robot(equipo[i])
end
M.avanzar(3)
for i, j in equipo do
	preparar(j, 8, if i == 1 then { "Martillo|2", "Rayo|2" } else { "Lanza|2", "Hielo|2" }, 9, 0).partida.mision = mision("jefe")
end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefePiedra") end
local uno = equipo[1]
teletransportar(uno, 0, -500) M.avanzar(1.5)
teletransportar(uno, 0, -500) M.avanzar(1)
revisar("Con un jugador tiene su vida normal", jefe():GetAttribute("VidaMax") == VIDA)
local function golpear(j, dano)
	local de = J.estado(j).entidad
	de.invulnerable = 0
	M.lanzarEn("servidor", function()
		for x in Combate.entidades do if x.nombre == "JefePiedra" then Combate.golpear(de, x, dano, { familia = "Lanza", rareza = 1, fuerza = 1 }) end end
	end)
end
teletransportar(equipo[2], 10, -500) M.avanzar(1.5) teletransportar(equipo[2], 10, -500) M.avanzar(1)
revisar("Quien sólo entra a mirar no lo hace más fuerte", jefe():GetAttribute("VidaMax") == VIDA, jefe():GetAttribute("VidaMax"))
golpear(uno, 5) golpear(equipo[2], VIDA / 2) M.avanzar(0.3)
local parte = jefe():GetAttribute("Vida") / jefe():GetAttribute("VidaMax")
revisar("Con dos peleando tiene más vida, y le queda la misma parte", DE_DOS > VIDA * 1.5 and jefe():GetAttribute("VidaMax") == DE_DOS and parte < 0.6 and parte > 0.4, `{jefe():GetAttribute("Vida")} de {jefe():GetAttribute("VidaMax")}`)
local suyo = J.estado(equipo[2]).partida
suyo.nivel = 1 M.avanzar(0.2)
local conNuevo = jefe():GetAttribute("VidaMax")
suyo.nivel = 8 M.avanzar(0.2)
revisar("Un amigo al que le falta nivel le suma mucho menos", conNuevo == math.floor(VIDA * (1 + Config.Jefe.VidaPorJugadorExtra / Config.Enemigos.JefePiedra.jefe.nivel) + 0.5) and jefe():GetAttribute("VidaMax") == DE_DOS, `{conNuevo} en vez de {DE_DOS}`)
teletransportar(equipo[2], 0, 20) M.avanzar(0.6)
local quedo = jefe():GetAttribute("Vida") / jefe():GetAttribute("VidaMax")
revisar("Si uno se va, pierde esa vida extra", jefe():GetAttribute("VidaMax") == VIDA and math.abs(quedo - parte) < 0.05, `{jefe():GetAttribute("Vida")} de {jefe():GetAttribute("VidaMax")}`)
teletransportar(equipo[2], 0, -470) M.avanzar(0.6)
local antes = jefe():GetAttribute("Vida")
golpear(equipo[2], 300) M.avanzar(0.3)
revisar("Desde la puerta no se le hace daño", jefe():GetAttribute("Vida") == antes, `{antes} → {jefe():GetAttribute("Vida")}`)
teletransportar(equipo[2], 10, -500) M.avanzar(0.5)
local cayo, segundos, muertes = peleaDeJefe("JefePiedra", equipo, 420)
revisar("El Guardián cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
M.avanzar(0.5)
local esencias = 0
for _, j in equipo do
	local e = J.estado(j)
	local propio = e.partida.reliquias.Runas ~= nil
	esencias += e.partida.esencias
	revisar("Premio para " .. j.Name, e.partida.mision > mision("jefe") and e.partida.monedas >= 200 and (e.partida.esencias == 2 or e.partida.esencias == 3) and e.partida.vencidos.JefePiedra == 1 and (propio or e.partida.intentos.JefePiedra == 1), `poder del jefe: {propio}, {e.partida.esencias} esencias`)
end
revisar("El mejor de la ronda recibe una esencia más", esencias == 5, esencias)
-- suerte acumulada
local e = J.estado(uno)
local peor = 0
for _ = 1, 300 do
	e.partida.intentos.JefePiedra = 0
	local n = 0
	repeat
		n += 1
		M.lanzarEn("servidor", function() J.premioJefe(uno, "JefePiedra") end)
	until e.partida.intentos.JefePiedra == 0 or n > 50
	peor = math.max(peor, n)
end
revisar("El poder del jefe siempre acaba saliendo", peor <= 19, `peor racha de 300: {peor} victorias`)
-- reaparece y se reinicia cuando nadie pelea
M.avanzar(125)
revisar("Reaparece", jefe() ~= nil)
teletransportar(uno, 0, -500) M.avanzar(3)
M.lanzarEn("servidor", function()
	for x in Combate.entidades do if x.nombre == "JefePiedra" then Combate.golpear(J.estado(uno).entidad, x, VIDA * 0.68, { rareza = 1, fuerza = 1 }) end end
end)
local herido = jefe():GetAttribute("Vida")
for _, j in equipo do
	robots[j].destino = nil -- que no regresen caminando
	teletransportar(j, 0, 20)
end
M.avanzar(3)
revisar("Salir un momento no lo cura", jefe():GetAttribute("Vida") == herido, `{herido} → {jefe():GetAttribute("Vida")}`)
M.avanzar(4)
local vuelto = jefe():GetAttribute("Vida")
revisar("Si nadie vuelve a su arena, se va recuperando", vuelto > herido + VIDA * 0.09 and vuelto < VIDA, `{herido} → {vuelto}`)
M.avanzar(23)
revisar("Si todos se van, vuelve a empezar con su vida normal", herido < DE_DOS and jefe():GetAttribute("Vida") == VIDA and jefe():GetAttribute("VidaMax") == VIDA, `{herido} → {jefe():GetAttribute("Vida")}`)
-- quien casi no le pegó no se lleva nada, y se entera de por qué
local dichos = { {}, {} }
for i, j in equipo do
	M.lanzarEn(j, function() M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t) table.insert(dichos[i], t) end) end)
	teletransportar(j, i * 8 - 12, -500)
end
M.avanzar(3)
for i, j in equipo do teletransportar(j, i * 8 - 12, -500) end
M.avanzar(0.3)
local tenia = e.partida.vencidos.JefePiedra
golpear(uno, 5) golpear(equipo[2], 1e6) M.avanzar(1)
local dice = { false, false }
for i, l in dichos do for _, t in l do dice[i] = dice[i] or string.find(t, "Sin premio esta vez", 1, true) ~= nil end end
revisar("A quien casi no le pegó se le dice por qué no le tocó premio", jefe() == nil and dice[1] and not dice[2] and e.partida.vencidos.JefePiedra == tenia, table.concat(dichos[1], " | "))
fin()
