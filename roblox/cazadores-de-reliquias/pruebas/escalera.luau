-- La escalera de jefes: cada uno tiene que ser más difícil que el anterior. No basta con que pegue más: el jugador también
-- crece, así que se mide con un robot del nivel recomendado de cada jefe, con equipo típico de ese nivel y sin pociones.
-- Lo que cuenta es cuántas barras de vida le quita la pelea completa y cuánto tarda en caer: el promedio de varias peleas que
-- empiezan en distinto lugar, porque en una sola la suerte pesa mucho (del mismo jefe salen desde 5 hasta 9 barras). Aquí sólo
-- caben cuatro por jefe: el promedio todavía baila cerca de 10%, así que esto atrapa lo que esté muy fuera de su lugar. Que cada
-- uno sea por lo menos 10% más difícil que el anterior se comprueba con muchas más: `herramientas/simulador/medir_jefes.py`
-- corre esta misma prueba con `solo` y `veces`. Va por tramos que se encadenan, para que quepan en el tiempo del simulador.
-- PARTES: tramo=1-3 | tramo=3-5 | tramo=5-6 | tramo=6-7 | tramo=7-8 | tramo=8-99
-- MINUTOS: 9
M.iniciar(FUENTES)
M.ajustar()
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config, Runas = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Runas")
local SOLO, VECES = M.datos.solo, tonumber(M.datos.veces) or 4
local tramo = string.split(M.datos.tramo or `1-{#Config.OrdenJefes}`, "-")
local DE, A = tonumber(tramo[1]), tonumber(tramo[2])
for _, x in Config.Enemigos do if x.jefe then x.reaparece = 4 else x.alerta = 0 end end

-- en papel: todo sube y su runa es cada vez más difícil de sacar
local antes
for _, tipo in Config.OrdenJefes do
	local a = Config.Enemigos[tipo]
	if antes then
		local b = Config.Enemigos[antes]
		local malas = {}
		for que, sube in {
			nivel = a.jefe.nivel > b.jefe.nivel, vida = a.vida > b.vida, dano = a.dano > b.dano, ["pausa entre ataques"] = a.espera <= b.espera,
			exp = a.exp > b.exp, monedas = a.monedas > b.monedas, esencias = a.jefe.esencias > b.jefe.esencias,
			runa = Runas.Todas[tipo].caeBase < Runas.Todas[antes].caeBase,
		} do if not sube then table.insert(malas, que) end end
		revisar(`{a.nombre} va después de {b.nombre}: más nivel, vida, daño y premio`, #malas == 0, table.concat(malas, ", "))
	end
	antes = tipo
end

-- en la pelea
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local function rareza(n) return if n < 8 then 2 elseif n < 16 then 3 elseif n < 24 then 4 elseif n < 34 then 5 elseif n < 42 then 6 else 7 end
local previo
for cual, tipo in Config.OrdenJefes do
	if (SOLO and tipo ~= SOLO) or cual < DE or cual > A then continue end
	local info = Config.Enemigos[tipo]
	local n, z = tonumber(M.datos.nivel) or info.jefe.nivel, info.jefe.zona
	local e = J.estado(j)
	for k in e.partida.atributos do e.partida.atributos[k] = 0 end
	preparar(j, n, { "Martillo|" .. rareza(n), "Rayo|" .. rareza(n) }, math.min(50, n + 2), if n >= 24 then 2 elseif n >= 14 then 1 else 0)
	e.partida.consumibles.PocionVida = 0
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
	local barras, dura, mayor, cayo = 0, 0, 0, 0
	for vez = 1, VECES do
		while not jefe() or not vivo(j) do M.avanzar(1) end
		-- lo que soltó la pelea anterior no cuenta: un casco se pone solo, da vida y haría parecer más fácil al jefe que sigue
		table.clear(e.partida.equipo) table.clear(e.partida.runas)
		for _, puesto in Config.Puestos do e.partida.puesto[puesto] = "" end
		for i in e.partida.ranuras do e.partida.ranuras[i] = "" end
		M.lanzarEn("servidor", function() J.ajustarVida(e) J.publicar(e) end)
		local k = (vez - 1) % 4 + 1 -- cuatro lugares: más a la orilla puede tocarle detrás de una columna, y el robot no sabe rodear
		local sx, sz = cx + (k * 2 - 5) * 9, cz + 21 + k * 4
		teletransportar(j, sx, sz) M.avanzar(1.2 + vez * 0.23) teletransportar(j, sx, sz)
		local h = hum(j)
		local toda = h.MaxHealth
		h.Health = toda
		local turno, inicio, llevaba = 0, M.tiempo(), barras
		while jefe() and vivo(j) and M.tiempo() - inicio < 400 and #M.errores == 0 do
			local b = jefe()
			if not Config.dentro(z, raiz(j).Position) then teletransportar(j, cx, cz + 25) end
			local pos = raiz(j).Position
			local d = plano(b.Position - pos).Magnitude
			robots[j].destino, robots[j].cerca = b.Position, if turno % 60 < 30 then 26 else 12
			turno += 1
			if d < 34 then
				mirar(j, b.Position)
				local con = if d < 18 then "arma" else "poder"
				if turno % 2 == 1 then atacar(j, (turno % 6 + 3) / 2, con) end
				atacar(j, 1, con)
			end
			if turno % 13 == 0 then
				local lado = (b.Position - pos):Cross(v3(0, 1, 0)) -- justo debajo del jefe no hay hacia dónde
				h.MoveDirection = if lado.Magnitude > 0.1 then lado.Unit else v3(1, 0, 0)
				M.pulsar(j, "Esquivar")
			end
			M.avanzar(0.12)
			local falta = math.max(0, toda - h.Health) / toda
			barras += falta / VECES
			mayor = math.max(mayor, falta)
			if vivo(j) then h.Health = toda end -- sigue en pie: se cuenta lo que le quitó, no si cae
		end
		dura += (M.tiempo() - inicio) / VECES
		if SOLO then print(string.format("PELEA %s %.3f %.1f %.3f", tipo, (barras - llevaba) * VECES, M.tiempo() - inicio, mayor)) end
		if not jefe() then cayo += 1 end
	end
	revisar(`{info.nombre}: un robot de nivel {n} lo vence`, cayo == VECES and #M.errores == 0, string.format("%d s", dura))
	revisar(`{info.nombre}: nada quita más de media vida de un golpe`, mayor <= 0.5, string.format("%.0f%%", mayor * 100))
	if previo then
		revisar(`{info.nombre} no es más fácil que {previo.nombre}`, barras > previo.barras * 0.8 and dura > previo.dura * 0.9,
			string.format("quita %.1f barras de vida en %d s; el otro, %.1f en %d s", barras, dura, previo.barras, previo.dura))
	else
		print(string.format("   {%s: quita %.1f barras de vida en %d s}", info.nombre, barras, dura))
	end
	previo = { nombre = info.nombre, barras = barras, dura = dura }
end
fin()
