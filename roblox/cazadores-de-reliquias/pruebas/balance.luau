-- PARTES: tipo=arma | tipo=poder
-- ¿Qué tan parejas son las armas y poderes? Daño en 20 s contra un rival quieto, con energía real y sin atributos.
-- Cada parte prueba un tipo: así tarda la mitad, y las dos se comparan con la misma medida (NORMAL).
local NORMAL = 375 -- lo que quita en 20 s una familia cualquiera
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
for _, x in Config.Enemigos do x.alerta = 0 end -- que nadie se meta en el duelo
table.clear(Config.PvP.Parejo) -- eso es sólo entre jugadores y sale de pelear en movimiento (`duelos`); aquí, lo que vale cada una contra todos
local familias = {}
for _, f in Hab.Orden do
	if not M.datos.tipo or Hab.Familias[f].tipo == M.datos.tipo then table.insert(familias, f) end
end
-- dos duelos a la vez en el coliseo, lejos uno del otro y de la lava (con tanta vida, tocarla les quitaría miles)
local parejas = {}
for i, lugar in { { -45, 300 }, { 45, 300 } } do
	local a, b = M.entrar(`Ana{i}`), M.entrar(`Beto{i}`)
	robot(a) robot(b)
	parejas[i] = { a = a, b = b, x = lugar[1], z = lugar[2] }
end
M.avanzar(4)
for _, d in parejas do d.ea, d.eb = J.estado(d.a), J.estado(d.b) end
local function acomoda(d) teletransportar(d.a, d.x, d.z) teletransportar(d.b, d.x, d.z - 7) end
local filas, suma, cuantas = {}, {}, {}
for n = 1, #familias, #parejas do
	for i, d in parejas do
		local f = familias[n + i - 1]
		d.f, d.tipo = f, f and Hab.Familias[f].tipo
		if f then
			darReliquia(d.a, f, 1)
			-- rival sin ventaja ni desventaja: el mismo tipo de arma o poder
			d.eb.partida.reliquias[f] = 1
			d.eb.partida.arma, d.eb.partida.poder = if d.tipo == "arma" then f else "Espada", if d.tipo == "poder" then f else ""
		end
		acomoda(d)
	end
	M.avanzar(26)
	for _, d in parejas do
		d.ea.energia, d.ea.entidad.invulnerable, d.eb.entidad.invulnerable = 100, 1e9, 0
		hum(d.b).MaxHealth = 1e6
		hum(d.b).Health = 5e5
		d.antes, d.total, d.combo, d.libre = hum(d.b).Health, 0, 0, 0
	end
	-- Toca en cada cuadro, como quien deja el dedo puesto. Tocando cada 0.1 s, según cómo cayera el reloj unas pegaban cada 0.5 s y otras cada 0.6.
	for paso = 1, 600 do
		for _, d in parejas do
			if not d.f then continue end
			if plano(raiz(d.a).Position - raiz(d.b).Position).Magnitude > 9 then acomoda(d) end
			mirar(d.a, raiz(d.b).Position)
			-- un ataque a la vez, como una persona: si embistiera al soltar un proyectil, éste saldría ya del otro lado del rival
			d.carga = d.ea.energia
			for i = 4, 1, -1 do
				if i == 1 or (paso >= d.libre and d.ea.energia > d.carga - 8) then atacar(d.a, i) end
			end
		end
		M.avanzar(1 / 30 - 1e-4)
		for _, d in parejas do
			if d.f and d.ea.energia < d.carga - 8 then d.libre = paso + 15 end -- gastó energía: soltó uno
			local v = hum(d.b).Health
			d.total += math.max(0, d.antes - v) -- golpe por golpe: con tanta vida, la que se cura sola taparía los golpes
			d.antes = v
			if paso == 150 then d.combo = d.total end
		end
	end
	for _, d in parejas do
		if d.f then
			suma[d.tipo] = (suma[d.tipo] or 0) + d.total
			cuantas[d.tipo] = (cuantas[d.tipo] or 0) + 1
			table.insert(filas, { d.f, d.tipo, d.combo, d.total })
		end
		d.eb.entidad.invulnerable = 1e9 -- los golpes que queden en el aire ya no cuentan
		hum(d.b).MaxHealth = 100
		hum(d.b).Health = 100
	end
end
local ganadas, cuantasGanadas = {}, {} -- el promedio de las que se ganan jugando: contra ése se comparan las de pago
for _, x in filas do
	if Hab.Familias[x[1]].origen ~= "pase" then
		ganadas[x[2]] = (ganadas[x[2]] or 0) + x[4]
		cuantasGanadas[x[2]] = (cuantasGanadas[x[2]] or 0) + 1
	end
end
for _, x in filas do
	local r, media = x[4] / NORMAL, x[4] / (ganadas[x[2]] / cuantasGanadas[x[2]]) -- contra una medida fija: la media baja o sube con cada una que se agrega
	local paga = Hab.Familias[x[1]].origen == "pase" -- entre jugadores (como aquí) no puede pegar más que lo de todos
	revisar(string.format("%-9s 5 s: %3d   20 s: %3d", x[1], x[3], x[4]), r > 0.86 and r < 1.14 and (not paga or media < 1.04), string.format("%.0f%% de lo normal, %.0f%% de la media de su tipo", r * 100, media * 100))
	if paga then
		local demas = (media * (Config.PegaMas[x[1]] or 1) - 1) * 100
		revisar(`…y contra enemigos y jefes, {Config.MasQueElPromedio}% más que el promedio, como dice la tienda`, math.abs(demas - Config.MasQueElPromedio) < 2, string.format("%.1f%%", demas))
	end
end
for tipo, total in suma do -- las armas y los poderes valen parecido: la media de cada tipo queda cerca de la misma medida
	local r = total / cuantas[tipo] / NORMAL
	revisar(`La media de cada {tipo} es la de siempre`, r > 0.93 and r < 1.07, string.format("%.2f", r))
end
fin()
