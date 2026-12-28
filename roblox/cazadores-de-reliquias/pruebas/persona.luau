-- ¿Le puede ganar una persona a un jefe con el nivel que pide? `escalera` compara a los jefes entre sí con un robot que no esquiva; éste pelea
-- como la gente: da vueltas, falla golpes, tarda en reaccionar, sólo se quita de una parte de lo que ve pintado y toma pociones cuando va mal.
-- Está ajustado a dos peleas reales que quedaron en el registro (una tableta contra el Guardián y un teléfono contra el Dios Olvidado).
-- Una vida por intento: al caer, la puerta se abre y el jefe se cura, como le pasa a quien juega solo.
--   casos=JefePiedra-5+JefeAlba-8 (jefe y nivel)  estilo=lejos|cerca (con el poder o con el arma)  veces=4  esquiva=.75  pociones=5
--   ritmo=.75  falla=.2  por=1 (de dónde salió el daño)  maximo=1 (con todo al máximo)  cambia=JefePiedra:1700:18 (probar otra vida y daño)
-- MINUTOS: 9
M.iniciar(FUENTES)
local Config, Formas = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Formas")
for _, x in string.split(M.datos.cambia or "", "+") do
	local q = string.split(x, ":")
	if #q >= 3 then
		local info = Config.Enemigos[q[1]]
		info.vida, info.dano = tonumber(q[2]), tonumber(q[3])
	end
end
M.avanzar(1)
local J, C, T = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Tacticas")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local Habilidades, Runas = M.modulo("ReplicatedStorage/Compartido/Habilidades"), M.modulo("ReplicatedStorage/Compartido/Runas")
for _, x in Config.Enemigos do if x.jefe then x.reaparece = 4 else x.alerta = 0 end end
local RITMO, FALLA, ESQUIVA = tonumber(M.datos.ritmo) or 0.75, tonumber(M.datos.falla) or 0.2, tonumber(M.datos.esquiva) or 0.75
local POCIONES, VECES, CADA = tonumber(M.datos.pociones) or 5, tonumber(M.datos.veces) or 2, tonumber(M.datos.fuertes) or 8
local ESTILOS = if M.datos.estilo then { M.datos.estilo } else { "lejos", "cerca" }
local s = (tonumber(M.datos.semilla) or 1) * 7919 % 53125
local function azar() s = (s * 171 + 11213) % 53125 return s / 53125 end

-- ===== Lo que ve ===== : cada aviso del jefe, y cuánto le falta para pegar en un lugar
local peligros, gesto = {}, "?"
local function nuevo(clase, dura, x)
	x.sigue, x.clase, x.desde, x.hasta = x.sigue or 0, clase, M.tiempo(), M.tiempo() + dura
	table.insert(peligros, x)
end
local function franja(pos, dir, largo, ancho)
	return function(p)
		local v = plano(p - pos)
		local a = v:Dot(dir)
		return a > -4 and a < largo + 2 and (v - dir * a).Magnitude < ancho / 2 + 1.5
	end
end
local efecto = C.efecto
C.efecto = function(tipo, donde, d)
	local t = M.tiempo()
	if tipo == "gesto" then
		gesto = d.gesto
		if d.arco and d.r0 and d.dir then -- el ojo del Autómata: un rayo que barre
			nuevo("barrido", d.dur + d.dura + 0.2, { sale = t + d.dur, d = { pos = plano(d.raiz.Position), dir = d.dir, angulo = d.arco, r0 = d.r0, r1 = d.r1, dura = d.dura, sentido = d.sentido } })
		elseif d.gesto == "rayo" and d.dura then nuevo("persigue", d.dur + d.dura, { raiz = d.raiz }) end
	elseif tipo == "aviso" then nuevo("rojo", d.dur, { dentro = function(p) return plano(p - d.pos).Magnitude <= d.radio + 1.5 end })
	elseif tipo == "cuadro" then nuevo("rojo", d.dur, { bajo = d.bajo, dentro = function(p) return math.abs(p.X - d.pos.X) <= d.medio + 1 and math.abs(p.Z - d.pos.Z) <= d.medio + 1 end })
	elseif tipo == "avisoLinea" then nuevo("rojo", d.dur + 0.6, { sigue = 0.6, dentro = franja(plano(d.pos), d.dir, d.largo, d.ancho + 2) })
	elseif tipo == "zona" and gesto == "ojo" then -- ya se cuenta como barrido
	elseif tipo == "zona" then
		local sigue = if gesto == "trompo" then 1.6 elseif d.forma.tipo == "carril" then 0.7 else 0.1 -- lo que tarda en recorrerla
		nuevo("rojo", d.dur + sigue, { sigue = sigue, dentro = function(p) return Formas.dentro(d.forma, p) end })
	elseif tipo == "rayo" then nuevo("rojo", d.aviso, { bajo = d.bajo, dentro = franja(plano(d.pos), d.dir, d.largo, d.ancho) })
	elseif tipo == "cristales" then nuevo("rojo", d.aviso + d.largo / d.vel, { dentro = franja(plano(d.pos), d.dir, d.largo, 7) })
	elseif tipo == "charco" then nuevo("charco", d.dur, { dentro = function(p) return Formas.dentro(d.forma, p) end })
	elseif tipo == "onda" then nuevo("onda", (d.nace or 0) + (d.hasta - d.desde) / d.vel + 0.2, { d = d, sale = t + (d.nace or 0) })
	elseif tipo == "muro" then nuevo("muro", d.aviso + d.recorre / d.vel + 0.2, { d = d, sale = t + d.aviso })
	elseif tipo == "barrido" then nuevo("barrido", d.aviso + d.dura + 0.2, { d = d, sale = t + d.aviso })
	elseif tipo == "aspas" then nuevo("aspas", d.aviso + d.dura, { d = d, sale = t + d.aviso })
	elseif tipo == "proyectil" and d.enemigo then nuevo("tiro", d.alcance / d.velocidad, { d = d }) end
	return efecto(tipo, donde, d)
end
-- En cuántos segundos te pega ahí; nil: ahí no te da.
local function falta(x, p, ahora)
	if x.clase == "rojo" then return if x.dentro(p) then x.hasta - ahora else nil end
	if x.clase == "charco" then return if x.dentro(p) and ahora > x.desde then 0 else nil end
	if x.clase == "persigue" then
		local q = x.raiz:GetAttribute("Punto")
		return if q and ahora > x.desde + 0.8 and plano(q - p).Magnitude < 13 then plano(q - p).Magnitude / 22 else nil
	end
	local d = x.d
	if x.clase == "onda" then
		local lejos = math.max(math.abs(p.X - d.pos.X), math.abs(p.Z - d.pos.Z))
		local f = x.sale + (lejos - d.desde) / d.vel - ahora
		return if lejos > d.desde - 1 and lejos < d.hasta and f > -0.1 then f else nil
	elseif x.clase == "muro" then
		local q = plano(p - d.pos)
		local frente, derecha = q:Dot(d.dir), q.Z * d.dir.X - q.X * d.dir.Z
		if frente < -1 or frente > d.recorre or math.abs(derecha) > d.ancho / 2 then return nil end
		for _, h in d.huecos do if derecha > h[1] and derecha < h[2] then return nil end end
		local f = x.sale + frente / d.vel - ahora
		return if f > -0.1 then f else nil
	elseif x.clase == "barrido" then
		local q = plano(p - d.pos)
		if q.Magnitude < d.r0 or q.Magnitude > d.r1 then return nil end
		local en = (math.deg(math.atan2(q.Z * d.dir.X - q.X * d.dir.Z, q:Dot(d.dir))) * d.sentido + d.angulo / 2) / d.angulo
		local f = x.sale + en * d.dura - ahora
		return if en > -0.05 and en < 1.05 and f > -0.1 then f else nil
	elseif x.clase == "aspas" then
		local q = plano(p) - plano(d.pos)
		local r = q.Magnitude
		for _, dt in { 0.1, 0.2, 0.3 } do
			local suyo = ahora + dt - x.sale
			if suyo > 0 and suyo < d.dura then
				for _, b in d.aspas do
					local va = T.girado(d.dir, Formas.aspa(b.a, b.vel, suyo, d.regreso))
					if q:Dot(va) > 0 and math.abs(q:Dot(T.derecha(va))) < 3 then
						for _, tr in b.tramos do if r >= tr[1] - 1 and r <= tr[2] + 1 then x.alto = b.alto return dt end end
					end
				end
			end
		end
		return nil
	end
	local va = d.velocidad * (ahora - x.desde) -- un tiro
	local q = p - (d.pos + d.dir * va)
	local a = q:Dot(d.dir)
	return if a > 0 and plano(q - d.dir * a).Magnitude < 4.5 and a < d.alcance - va then a / d.velocidad else nil
end

local j = M.entrar("Ana")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
local por = {}
local quita = e.entidad.quitarVida
e.entidad.quitarVida = function(n, de, familia, con)
	local p = raiz(j) and raiz(j).Position
	if n > 0 and n < 1e5 and p then
		local ahora, mejor, cual = M.tiempo(), 0.35, "sin aviso"
		for _, x in peligros do
			local f = falta(x, p, ahora)
			if f and x.clase == "rojo" and ahora > x.hasta - x.sigue - 0.15 then f = 0 end
			if f and math.abs(f) < mejor then mejor, cual = math.abs(f), x.clase .. (if x.visto == false then " (no quiso)" elseif x.visto == nil then " (ni lo vio)" else "") end
		end
		local que = gesto .. "/" .. cual
		por[que] = por[que] or { que, 0, 0 }
		por[que][2] += n por[que][3] += 1
	end
	return quita(n, de, familia, con)
end

-- Pelea `VECES` y contesta cuántas ganó, cuánto le quedaba en promedio al jefe (0 a 1) y las listas para contarlo.
local function pelea(tipo, n, LEJOS)
	local z = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	local suyo = Config.Enemigos[tipo].elemento
	local function neutral(lista) -- ni ventaja ni desventaja: se mide la pelea, no el elemento
		for _, f in lista do if Habilidades.ventaja(f, suyo) == 1 and Habilidades.ventaja(suyo, f) == 1 then return f end end
		return lista[1]
	end
	local arma, poder = M.datos.arma or neutral({ "Espada", "Martillo", "Lanza" }), M.datos.poder or neutral({ "Fuego", "Rayo", "Hielo", "Cosmos" })
	-- lo que trae alguien de ese nivel: categoría, piezas de equipo y runas
	local rareza = if n < 8 then 1 elseif n < 12 then 2 elseif n < 18 then 3 elseif n < 24 then 4 elseif n < 34 then 5 elseif n < 42 then 6 else 7
	local piezas = if n < 12 then 0 elseif n < 16 then 1 elseif n < 20 then 2 else 3
	local runas = { if n >= 12 then "JefePiedra" else "", if n >= 20 then "JefeAutomata" else "", if n >= 30 then "JefeGuerra" else "" }
	for k in e.partida.atributos do e.partida.atributos[k] = 0 end
	if M.datos.maximo then
		preparar(j, 50, { arma .. "|9", poder .. "|9" }, 50, 2)
		for k in e.partida.atributos do e.partida.atributos[k] = Config.TopeAtributo end
		rareza, piezas, runas = 9, 3, { "JefeDios", "JefeDragon", "JefeLeviatan" }
	else
		preparar(j, n, { arma .. "|" .. rareza, poder .. "|" .. rareza }, math.min(50, n + 2), if n >= 24 then 2 elseif n >= 14 then 1 else 0)
	end
	local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
	local gana, suma, quedo, duro = 0, 0, {}, {}
	for vez = 1, VECES do
		while not jefe() or not vivo(j) do M.avanzar(1) end
		table.clear(e.partida.equipo) table.clear(e.partida.runas) -- lo que soltó la pelea anterior no cuenta
		for i, puesto in Config.Puestos do
			e.partida.puesto[puesto] = if i <= piezas then "JefePiedra" else ""
			if i <= piezas then e.partida.equipo[puesto .. "|JefePiedra"] = true end
		end
		for i, x in runas do
			e.partida.ranuras[i] = x
			if x ~= "" then e.partida.runas[x] = if M.datos.maximo then Runas.Maximo else 1 end
		end
		if not M.datos.maximo then e.partida.nivel, e.partida.exp = n, 0 end
		e.partida.consumibles.PocionVida = POCIONES
		M.lanzarEn("servidor", function() J.ajustarVida(e) J.publicar(e) end)
		for _, m in Enemigos.lista() do if m.tipo == tipo then m.vida = m.vidaMax end end
		teletransportar(j, cx + (vez % 3 - 1) * 9, cz + 27) M.avanzar(1.6)
		hum(j).Health = hum(j).MaxHealth
		table.clear(peligros)
		local ini, pega, golpe, bebe = M.tiempo(), 0, 0, 0
		local ultima, cambia, rumbo, quieto = 1, 0, if azar() < 0.5 then 1 else -1, false
		local sale, cansado = 0, 0 -- hasta cuándo va saliendo, y cuándo puede volver a esquivar
		while jefe() and vivo(j) and M.tiempo() - ini < 400 and #M.errores == 0 do
			local b = jefe()
			local pos, ahora = raiz(j).Position, M.tiempo()
			ultima = b:GetAttribute("Vida") / b:GetAttribute("VidaMax")
			for i = #peligros, 1, -1 do if peligros[i].hasta < ahora - 0.2 then table.remove(peligros, i) end end
			-- lo que viene: se da cuenta de casi todo, pero sólo a veces reacciona bien
			local urge, urgeEn = nil, 1e9
			for _, x in peligros do
				local f = falta(x, pos, ahora)
				if f then
					if x.visto == nil or (x.clase == "charco" and ahora > (x.otra or 0)) then
						x.visto = azar() < (if x.clase == "charco" then 0.5 + ESQUIVA / 2 else ESQUIVA)
						-- lo que sale del golpe (la onda, el barrido) ya lo está esperando; lo demás lo tiene que ver
						x.reacciona = ahora + (if x.clase == "rojo" or x.clase == "charco" or x.clase == "tiro" then 0.25 + azar() * 0.2 else azar() * 0.1)
						x.otra = ahora + 0.7
					end
					if x.visto and ahora >= x.reacciona and f < urgeEn then urge, urgeEn = x, f end
				end
			end
			local function corre(dir) -- la esquiva, hacia allá
				hum(j).MoveDirection = dir
				M.pulsar(j, "Esquivar")
				r.destino, r.cerca, sale, cansado = pos + dir * 17, 2, ahora + 0.45, ahora + 0.75
			end
			if urge then
				local x, puede = urge, ahora >= cansado -- la esquiva descansa; saltar y caminar, no
				if x.bajo or x.clase == "onda" or x.clase == "barrido" or x.clase == "tiro" or (x.clase == "muro" and x.d.alto < 5) or (x.clase == "aspas" and (x.alto or 9) < 5) then
					if urgeEn < 0.24 and not hum(j).Jump then saltar(j) end
				elseif x.clase == "muro" and #x.d.huecos > 0 then -- por el hueco más cercano
					local q = plano(pos - x.d.pos)
					local derecha, cerca = q.Z * x.d.dir.X - q.X * x.d.dir.Z, nil
					for _, h in x.d.huecos do
						local c = (h[1] + h[2]) / 2 - derecha
						if not cerca or math.abs(c) < math.abs(cerca) then cerca = c end
					end
					local lado = v3(-x.d.dir.Z, 0, x.d.dir.X) * math.sign(cerca)
					if math.abs(cerca) > 9 and puede then corre(lado) else r.destino, r.cerca, sale = pos + lado * math.abs(cerca), 1, ahora + 0.15 end
				elseif x.clase == "persigue" then -- para donde no está
					r.destino, r.cerca, sale = pos + plano(pos - x.raiz:GetAttribute("Punto")).Unit * 14, 1, ahora + 0.2
				elseif x.clase == "rojo" or x.clase == "charco" then
					local mejor, puntos = nil, -1e9
					for k = 0, 7 do -- por donde quede fuera de lo pintado
						local g = k * math.pi / 4
						local dir = v3(math.cos(g), 0, math.sin(g))
						local p, bien = pos + dir * 15, 0
						for _, y in peligros do if falta(y, p, ahora) then bien -= 1 end end
						if not Config.dentro(z, pos + dir * 20) then bien -= 5 end
						if bien > puntos then mejor, puntos = dir, bien end
					end
					if puede then corre(mejor) end
				elseif urgeEn < 0.2 and puede then
					corre(plano(pos - b.Position).Unit)
				end
			end
			if ahora >= sale then -- da vueltas alrededor del jefe: nadie pelea parado
				if ahora >= cambia then
					cambia, quieto = ahora + 0.6 + azar() * 0.9, azar() < 0.2
					if azar() < 0.25 then rumbo = -rumbo end
				end
				local de = plano(pos - b.Position)
				local ang, R = math.atan2(de.Z, de.X) + rumbo * 0.5, if LEJOS then 34 else Config.Enemigos[tipo].radio + 6
				local meta = b.Position + v3(math.cos(ang) * R, 0, math.sin(ang) * R)
				if not Config.dentro(z, meta) then rumbo = -rumbo end
				local paso, espera = pos + plano(meta - pos).Unit * 5, quieto
				for _, x in peligros do -- no se mete caminando a lo que ya vio
					if x.visto and (x.clase == "rojo" or x.clase == "charco") and falta(x, paso, ahora) and not falta(x, pos, ahora) then espera = true end
				end
				if espera then r.destino, r.cerca = pos, 1 else r.destino, r.cerca = meta, 2 end
			end
			if hum(j).Health < hum(j).MaxHealth * 0.4 and (e.partida.consumibles.PocionVida or 0) > 0 and ahora > bebe then
				bebe = ahora + 3
				M.tocarBarra(j, "Poción de vida") M.avanzar(0.07) M.usarHerramienta(j)
			elseif plano(b.Position - pos).Magnitude < (if LEJOS then 60 else 32) and ahora >= pega then
				pega, golpe = ahora + RITMO * (0.7 + azar() * 0.6), golpe + 1
				local hacia = b.Position - pos
				mirar(j, if azar() < FALLA then pos + v3(-hacia.Z, 0, hacia.X) else b.Position)
				atacar(j, if golpe % CADA == 2 then 2 elseif golpe % CADA == math.floor(CADA / 2) + 2 then 3 elseif golpe % (CADA * 3) == 4 then 4 else 1, if LEJOS then "poder" else "arma")
			end
			M.avanzar(0.1)
		end
		local queda = if jefe() then ultima else 0
		gana += if queda == 0 then 1 else 0
		suma += queda
		table.insert(quedo, math.floor(queda * 100)) table.insert(duro, math.floor(M.tiempo() - ini))
		if vivo(j) and jefe() then M.lanzarEn("servidor", function() e.entidad.quitarVida(1e6, nil, "") end) end
		M.avanzar(7)
	end
	local lista = {}
	for _, x in por do table.insert(lista, x) end
	table.sort(lista, function(a, b) return a[2] > b[2] end)
	if M.datos.por then
		for i, x in lista do lista[i] = if i <= 9 then string.format("%s %d (%d)", x[1], x[2], x[3]) else nil end
		print(`   DAÑO {tipo}: {table.concat(lista, " · ")}`)
	end
	table.clear(por)
	print(string.format("   CASO %s nivel %d %s%s (vida %d, %d pociones, esquiva %.0f%%): gana %d de %d | al jefe le quedaba (%%): %s | segundos: %s", tipo, n, if LEJOS then "lejos con " .. poder else "cerca con " .. arma, rareza,
		if hum(j) then hum(j).MaxHealth else 0, POCIONES, ESQUIVA * 100, gana, VECES, table.concat(quedo, " "), table.concat(duro, " ")))
	return gana, suma / VECES
end

for _, caso in string.split(M.datos.casos or "JefePiedra-5", "+") do
	local partes = string.split(caso, "-")
	local gana, queda = 0, 0
	for _, estilo in ESTILOS do
		local g, q = pelea(partes[1], tonumber(partes[2]), estilo ~= "cerca")
		gana, queda = gana + g, queda + q / #ESTILOS
	end
	local info = Config.Enemigos[partes[1]]
	local primero = partes[1] == Config.OrdenJefes[1]
	-- al primero le gana casi siempre; a los demás les hace daño de verdad aunque caiga (en un muro no pasa de 10 o 15%)
	revisar(if primero then "Una persona del nivel que pide le gana al primer jefe" else `{info.nombre} no es un muro para alguien de nivel {partes[2]}`,
		if primero then gana >= VECES * #ESTILOS / 2 and queda < 0.25 else queda < 0.85, `gana {gana} de {VECES * #ESTILOS}; en promedio le quedaba {math.floor(queda * 100)} %`)
end
fin()
