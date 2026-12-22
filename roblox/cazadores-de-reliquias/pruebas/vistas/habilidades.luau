-- Tres instantes de cada una de las 28 habilidades.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
M.grabando = true
local e = J.estado(j)
e.entidad.invulnerable = 1e9
M.workspace.CurrentCamera.ViewportSize = { X = 480, Y = 300 }
for _, f in Hab.Orden do
	local clave = f .. "|1"
	local tipo = Hab.Familias[f].tipo
	e.partida.objetos[clave] = true
	for i, h in Hab.Familias[f].habilidades do
		if tipo == "arma" then e.partida.arma = clave else e.partida.poder = clave end
		e.modo, e.energia = tipo, 200
		M.lanzarEn("servidor", function() J.darMonedas(j, 0) end)
		teletransportar(j, -24, 58)
		mirar(j, v3(20, 3, 58))
		M.avanzar(3)
		M.pulsar(j, if i == 1 then "Basico" else "Habilidad" .. i) -- como una persona
		local antes = 0
		local lejos = if h.forma == "area" or h.radio > 13 then 1.35 else 0.8
		for k, t in { 0.12, 0.35, (h.retraso or 0) + 0.45 + (if h.golpes then 0.5 else 0) } do
			M.avanzar(t - antes)
			antes = t
			local p = raiz(j).Position
			M.foto({ nombre = f .. i .. "-" .. k, cam = { -24 + 12 * lejos, 3 + 4 * lejos, 58 - 17 * lejos, -24 + 6 * lejos, 3.4, 58 } })
		end
		M.avanzar(2)
	end
end
fin()
