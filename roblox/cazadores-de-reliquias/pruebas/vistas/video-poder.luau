-- MINUTOS: 9
-- Una toma de video: un ataque de una reliquia, visto desde atrás de quien lo lanza (ver video/LEEME.md).
-- datos: familia=Hielo · cual=4 · rework=0…2 · rareza=6 · lejos=26 (a cuánto está el enemigo) · lugar=118,110 · cielo=Cima (de noche se ve mejor)
--   ropa=JefeAlba · de=0 a=1.6 cps=30 · cámara: atras=13 arriba=5 lado=3 frente=20 mira=12 campo=78 acerca=0 (cuánto avanza por segundo)
local D = M.datos
local function num(k, x) return tonumber(D[k]) or x end
local familia = D.familia or "Hielo"
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios", "Momia")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
M.workspace.CurrentCamera.ViewportSize = { X = num("ancho", 540), Y = num("alto", 960) }
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.mision = mision("fin") -- (sin el rastro dorado en el piso)
darReliquia(j, familia, num("rareza", 6), 40, num("rework", 0))
M.disfraza(j, D.ropa or "JefeAlba")
-- a quién le pega: una momia que no se mueve
local lugar = string.split(D.lugar or "118,110", ",")
local X, Z, LEJOS = tonumber(lugar[1]), tonumber(lugar[2]), num("lejos", 26)
Config.Enemigos.Momia.velocidad, Config.Enemigos.Momia.alerta = 0, 0
local momia
for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
	if m.tipo == "Momia" then momia = m break end
end
M.lanzarEn("servidor", function()
	local p = v3(X + LEJOS, momia.pos.Y, Z)
	momia.casa, momia.pos, momia.vida, momia.vidaMax = p, p, 1e9, 1e9
end)
teletransportar(j, X, Z)
mirar(j, v3(X + LEJOS, 3, Z))
local alto = raiz(j).Position.Y
local function camara(t)
	return v3(X - num("atras", 13) + num("acerca", 0) * t, num("arriba", 5), Z + num("lado", 3)), v3(X + num("frente", 20), alto - 3 + num("mira", 12), Z), num("campo", 78)
end
local reloj = 0
M.camaraDe[j] = function()
	local o, q = camara(reloj)
	return M.CFrame.lookAt(o, q)
end
M.avanzar(1)
if D.cielo then
	M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Cine").clima(Config.Climas[D.cielo], 0) end)
end
M.avanzar(2.5)
M.grabando = true
M.avanzar(0.4)
e.energia, e.recargas = 200, {}
atacar(j, num("cual", 4), M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[familia].tipo)
local de = num("de", 0)
M.avanzar(de)
M.filma(j, de, num("a", 1.6), num("cps", 30), function(t)
	reloj = t
	return camara(t)
end)
fin()
