-- ¿Qué tan parejas son las armas y poderes? Daño en 20 s contra un rival quieto, con energía real y sin atributos.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
local filas, suma = {}, { arma = 0, poder = 0 }
for _, f in Hab.Orden do
	local clave = f .. "|1"
	local tipo = Hab.Familias[f].tipo
	ea.partida.objetos[clave] = true
	if tipo == "arma" then ea.partida.arma = clave else ea.partida.poder = clave end
	ea.modo = tipo
	-- rival sin ventaja ni desventaja: el mismo tipo de arma o poder
	eb.partida.arma, eb.partida.poder = if tipo == "arma" then clave else "Espada|1", if tipo == "poder" then clave else ""
	M.lanzarEn("servidor", function() J.darMonedas(a, 0) end)
	teletransportar(a, -40, 165) teletransportar(b, -40, 158)
	M.avanzar(26)
	ea.energia, ea.entidad.invulnerable, eb.entidad.invulnerable = 100, 1e9, 0
	local total, combo = 0, 0
	hum(b).MaxHealth = 1e6
	hum(b).Health = 5e5
	local base = hum(b).Health
	for paso = 1, 200 do
		if plano(raiz(a).Position - raiz(b).Position).Magnitude > 9 then teletransportar(a, -40, 165) teletransportar(b, -40, 158) end
		mirar(a, raiz(b).Position)
		for i = 4, 1, -1 do M.pulsar(a, (if tipo == "arma" then "Arma" else "Poder") .. i) end
		M.avanzar(0.1)
		hum(b).Health = math.min(hum(b).Health, base)
		if paso == 50 then combo = base - hum(b).Health end
	end
	total = base - hum(b).Health
	suma[tipo] += total
	table.insert(filas, { f, tipo, combo, total })
	eb.entidad.invulnerable = 1e9 -- los golpes que queden en el aire ya no cuentan
	hum(b).MaxHealth = 100
	hum(b).Health = 100
end
for _, x in filas do
	local media = suma[x[2]] / (if x[2] == "arma" then 3 else 6)
	local r = x[4] / media
	revisar(string.format("%-9s 5 s: %3d   20 s: %3d", x[1], x[3], x[4]), r > 0.75 and r < 1.3, string.format("%.0f%% de la media de su tipo", r * 100))
end
local ra = (suma.arma / 3) / (suma.poder / 6)
revisar("Armas y poderes valen parecido", ra > 0.75 and ra < 1.35, string.format("%.2f", ra))
fin()
