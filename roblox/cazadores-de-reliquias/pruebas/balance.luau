-- ¿Qué tan parejas son las armas y poderes? Daño en 20 s contra un rival quieto, con energía real y sin atributos.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end -- que nadie se meta en el duelo
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a) robot(b)
M.avanzar(4)
local ea, eb = J.estado(a), J.estado(b)
local filas, suma = {}, { arma = 0, poder = 0 }
for _, f in Hab.Orden do
	local tipo = Hab.Familias[f].tipo
	darReliquia(a, f, 1)
	-- rival sin ventaja ni desventaja: el mismo tipo de arma o poder
	eb.partida.reliquias[f] = 1
	eb.partida.arma, eb.partida.poder = if tipo == "arma" then f else "Espada", if tipo == "poder" then f else ""
	teletransportar(a, -40, 165) teletransportar(b, -40, 158)
	M.avanzar(26)
	ea.energia, ea.entidad.invulnerable, eb.entidad.invulnerable = 100, 1e9, 0
	local total, combo = 0, 0
	hum(b).MaxHealth = 1e6
	hum(b).Health = 5e5
	local antes = hum(b).Health
	for paso = 1, 200 do
		if plano(raiz(a).Position - raiz(b).Position).Magnitude > 9 then teletransportar(a, -40, 165) teletransportar(b, -40, 158) end
		mirar(a, raiz(b).Position)
		for i = 4, 1, -1 do atacar(a, i) end
		M.avanzar(0.1)
		local v = hum(b).Health
		total += math.max(0, antes - v) -- golpe por golpe: con tanta vida, la que se cura sola taparía los golpes
		antes = v
		if paso == 50 then combo = total end
	end
	suma[tipo] += total
	table.insert(filas, { f, tipo, combo, total })
	eb.entidad.invulnerable = 1e9 -- los golpes que queden en el aire ya no cuentan
	hum(b).MaxHealth = 100
	hum(b).Health = 100
end
for _, x in filas do
	local media = suma[x[2]] / 7
	local r = x[4] / media
	local tope = if Hab.Familias[x[1]].origen == "pase" then 1.08 else 1.25 -- lo de pago no puede ser lo mejor (hay ±6% de suerte)
	revisar(string.format("%-9s 5 s: %3d   20 s: %3d", x[1], x[3], x[4]), r > 0.8 and r < tope, string.format("%.0f%% de la media de su tipo", r * 100))
end
local ra = suma.arma / suma.poder
revisar("Armas y poderes valen parecido", ra > 0.75 and ra < 1.35, string.format("%.2f", ra))
fin()
