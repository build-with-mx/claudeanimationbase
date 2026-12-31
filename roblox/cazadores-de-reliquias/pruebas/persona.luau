-- ¿Le puede ganar una persona a un jefe con el nivel que pide? `escalera` compara a los jefes entre sí con un robot que no esquiva; éste pelea
-- como la gente: da vueltas, falla golpes, tarda en reaccionar, sólo se quita de una parte de lo que ve pintado y toma pociones cuando va mal.
-- Está ajustado a dos peleas reales que quedaron en el registro (una tableta contra el Guardián y un teléfono contra el Dios Olvidado).
-- Una vida por intento: al caer, la puerta se abre y el jefe se cura, como le pasa a quien juega solo. Con `gente=2|3` pelean juntos: el que cae
-- regresa a los `regresa` segundos (reaparece en el refugio y camina), y se pierde cuando no queda nadie adentro.
--   casos=JefePiedra-5+JefeAlba-8 (jefe y nivel)  estilo=lejos|cerca|mixto (con el poder, con el arma o la mitad y la mitad)  veces=4
--   gente=1  regresa=35  esquiva=.75  pociones=5  nuevos=5 (los amigos del primero son de ese nivel)
--   rareza=8 (la categoría de lo que trae)  alerta=.25 (lo que tarda en reaccionar)
--   dist=34 (a cuántos pasos da vueltas quien pelea de lejos)
--   ritmo=.75  falla=.2  por=1 (de dónde salió el daño)  maximo=1 (con todo al máximo)  cambia=JefePiedra:1700:18 (probar otra vida y daño)
-- PARTES: casos=JefePiedra-5 | casos=JefeFaraon-12,gente=2,veces=2
-- MINUTOS: 9
M.iniciar(FUENTES)
M.ajustar()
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
local hayLava = M.modulo("ServerScriptService/Juego/EscenarioGuerra").lava
local Habilidades, Runas = M.modulo("ReplicatedStorage/Compartido/Habilidades"), M.modulo("ReplicatedStorage/Compartido/Runas")
for _, x in Config.Enemigos do if x.jefe then x.reaparece = 4 else x.alerta = 0 end end
local RITMO, FALLA, ESQUIVA = tonumber(M.datos.ritmo) or 0.75, tonumber(M.datos.falla) or 0.2, tonumber(M.datos.esquiva) or 0.75
local RAREZA, ALERTA = tonumber(M.datos.rareza), tonumber(M.datos.alerta) or 0.25
local POCIONES, VECES, CADA = tonumber(M.datos.pociones) or 5, tonumber(M.datos.veces) or 2, tonumber(M.datos.fuertes) or 8
local GENTE, REGRESA, NUEVOS = tonumber(M.datos.gente) or 1, tonumber(M.datos.regresa) or 35, tonumber(M.datos.nuevos)
local LEJANIA = tonumber(M.datos.dist) or 34
local MASCOTA = M.datos.mascota and string.split(M.datos.mascota, ":") -- «JefePiedra:3»: la cría de ese jefe, con tantas victorias
local ESTILOS = if M.datos.estilo then { M.datos.estilo } elseif GENTE > 1 then { "mixto" } else { "lejos", "cerca" }
local s = (tonumber(M.datos.semilla) or 1) * 7919 % 53125
local function azar() s = (s * 171 + 11213) % 53125 return s / 53125 end
-- Dentro de la arena y fuera de la lava: ahí nadie se queda parado.
local function pisable(z, p) return Config.dentro(z, p) and not (z == Config.Campo and hayLava(v3(p.X, 0, p.Z))) end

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
		local r = d.ritmo or 1 -- los tiempos de un gesto vienen en el reloj del jefe
		if d.arco and d.r0 and d.dir then -- el ojo del Autómata: un rayo que barre
			nuevo("barrido", (d.dur + d.dura) / r + 0.2, { sale = t + d.dur / r, d = { pos = plano(d.raiz.Position), dir = d.dir, angulo = d.arco, r0 = d.r0, r1 = d.r1, dura = d.dura / r, sentido = d.sentido } })
		elseif d.gesto == "rayo" and d.dura then nuevo("persigue", (d.dur + d.dura) / r, { raiz = d.raiz })
		elseif d.gesto == "engranes" and d.carriles then -- los engranes tardan en llegar hasta donde estás
			for _, c in d.carriles do
				nuevo("rueda", d.dur / r + c[2] / (d.vel * r) + 0.2, { pos = plano(d.raiz.Position) + c[1] * d.sale, dir = c[1], largo = c[2], vel = d.vel * r, sale = t + d.dur / r })
			end
		elseif d.gesto == "rueda" and d.gira then -- los cuatro rayos del halo del Fénix: giran, se detienen y regresan. Se saltan
			nuevo("halo", (d.dur + d.gira) / r, { d = d, r = r, sale = t + d.dur / r, a0 = math.deg(math.atan2(d.dir.X, d.dir.Z)) })
		elseif d.gesto == "cerco" and d.cierra then -- el corral que se cierra: se salta
			nuevo("cerco", (d.dur + d.quieto + d.cierra) / r + 0.3, { pos = d.centro, medio = d.medio, vel = (d.medio - d.juntos) / d.cierra * r, sale = t + (d.dur + d.quieto) / r })
		end
	elseif tipo == "aviso" then nuevo("rojo", d.dur, { dentro = function(p) return plano(p - d.pos).Magnitude <= d.radio + 1.5 end })
	elseif tipo == "cuadro" then nuevo("rojo", d.dur, { bajo = d.bajo, dentro = function(p) return math.abs(p.X - d.pos.X) <= d.medio + 1 and math.abs(p.Z - d.pos.Z) <= d.medio + 1 end })
	elseif tipo == "avisoLinea" then nuevo("rojo", d.dur + 0.6, { sigue = 0.6, dentro = franja(plano(d.pos), d.dir, d.largo, d.ancho + 2) })
	elseif tipo == "zona" and gesto == "ojo" and d.forma.tipo ~= "cuadro" then -- ya se cuenta como barrido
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
	elseif tipo == "mirada" then for _, y in d.rostros do nuevo("mirada", y.aviso + d.ve, { pos = plano(y.pos), sale = t + y.aviso }) end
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
	if x.clase == "mirada" then -- mientras abre los ojos
		local f = x.sale - ahora
		return if f < 0.75 and f > -0.5 then math.max(f, 0.02) else nil
	elseif x.clase == "rueda" then
		local q = plano(p - x.pos)
		local a = q:Dot(x.dir)
		local f = x.sale + a / x.vel - ahora
		return if a > -3 and a < x.largo + 2 and (q - x.dir * a).Magnitude < 4 and f > -0.12 then f else nil
	elseif x.clase == "cerco" then
		local lejos = math.max(math.abs(p.X - x.pos.X), math.abs(p.Z - x.pos.Z))
		local f = x.sale + (x.medio - math.max(lejos, 3)) / x.vel - ahora
		return if lejos < x.medio + 1 and f > -0.1 then f else nil
	end
	local d = x.d
	if x.clase == "halo" then
		local q = plano(p - d.centro)
		local suyo, ida = math.deg(math.atan2(q.X, q.Z)) - x.a0, (d.gira - d.para) / 2
		local function del(s) -- a cuántos grados le queda el rayo más cercano
			return (suyo - d.grados * d.sentido * (if s < ida then s elseif s < ida + d.para then ida else 2 * ida + d.para - s) + 45) % 90 - 45
		end
		for k = 1, 7 do
			local s = (ahora + k * 0.05 - x.sale) * x.r
			local antes, luego = del(s - 0.05 * x.r), del(s)
			if q.Magnitude > 5 and s > 0 and s < d.gira and antes * luego <= 0 and math.abs(antes - luego) < 20 then return k * 0.05 end
		end
		return nil
	elseif x.clase == "onda" then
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
						for _, tr in b.tramos do if r >= tr[1] - 1 and r <= tr[2] + 1 then x.alto = if d.regreso and d.regreso.bajo and suyo > d.regreso.en then 4.9 else b.alto return dt end end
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

-- ===== Quién pelea =====
local por, todos = {}, {}
for i = 1, GENTE do
	local j = M.entrar(({ "Ana", "Beto", "Caro", "Dani" })[i])
	local p = { j = j, r = robot(j) }
	M.avanzar(3)
	p.e = J.estado(j)
	table.insert(todos, p)
	local quita = p.e.entidad.quitarVida
	p.e.entidad.quitarVida = function(n, de, familia, con)
		local aqui = raiz(j) and raiz(j).Position
		if n > 0 and n < 1e5 and aqui then
			local ahora, mejor, cual = M.tiempo(), 0.35, "sin aviso"
			for _, x in peligros do
				local f, sabe = falta(x, aqui, ahora), p.sabe and p.sabe[x]
				if f and x.clase == "rojo" and ahora > x.hasta - x.sigue - 0.15 then f = 0 end
				if f and math.abs(f) < mejor then mejor, cual = math.abs(f), x.clase .. (if not sabe then " (ni lo vio)" elseif not sabe.visto then " (no quiso)" else "") end
			end
			local que = gesto .. "/" .. cual
			por[que] = por[que] or { que, 0, 0 }
			por[que][2] += n por[que][3] += 1
		end
		return quita(n, de, familia, con)
	end
end

-- Un momento de uno de ellos: mira lo que viene, se quita o da vueltas, bebe o pega.
local function decide(p, b, tipo, z)
	local j, r, e, LEJOS = p.j, p.r, p.e, p.lejos
	local pos, ahora = raiz(j).Position, M.tiempo()
	-- lo que viene: se da cuenta de casi todo, pero sólo a veces reacciona bien
	local urge, urgeEn = nil, 1e9
	local va = if r.destino then plano(r.destino - pos) else v3()
	va = if va.Magnitude > 1 then va.Unit else v3()
	local lleva = plano(raiz(j).AssemblyLinearVelocity)
	for _, x in peligros do
		local f = falta(x, pos, ahora)
		if f and f > 0 and (x.clase == "onda" or x.clase == "barrido" or x.clase == "cerco") then -- si camina hacia ella, le llega antes
			local g = falta(x, pos + lleva * f, ahora)
			if g then f /= math.max(0.5, 2 - g / f) end
		end
		if not f and not p.sabe[x] and (x.clase == "rojo" or x.clase == "charco") then -- lo pintado justo adelante también se ve
			for _, k in { 5, 10, 15, 20 } do
				if falta(x, pos + va * k, ahora) then
					p.sabe[x] = { visto = azar() < ESQUIVA, reacciona = ahora + ALERTA * (1 + azar() * 0.8), otra = ahora + 0.7 }
					break
				end
			end
		end
		if f then
			local sabe = p.sabe[x]
			if not sabe or (x.clase == "charco" and ahora > sabe.otra) then
				sabe = {
					visto = azar() < (if x.clase == "charco" then 0.5 + ESQUIVA / 2 else ESQUIVA),
					-- lo que sale del golpe (la onda, el barrido) ya lo está esperando; lo demás lo tiene que ver
					reacciona = ahora + (if x.clase == "rojo" or x.clase == "charco" or x.clase == "tiro" or x.clase == "rueda" then ALERTA * (1 + azar() * 0.8) else azar() * 0.1),
					otra = ahora + 0.7,
				}
				p.sabe[x] = sabe
			end
			if sabe.visto and ahora >= sabe.reacciona and f < urgeEn then urge, urgeEn = x, f end
		end
	end
	local function corre(dir) -- la esquiva, hacia allá
		hum(j).MoveDirection = dir
		M.pulsar(j, "Esquivar")
		r.destino, r.cerca, p.sale, p.cansado = pos + dir * 17, 2, ahora + 0.45, ahora + 0.75
	end
	if urge and urge.clase == "mirada" then -- a la máscara se le da la espalda: se camina para otro lado
		local cara, mejor, puntos = plano(urge.pos - pos), nil, -1e9
		cara = if cara.Magnitude > 1 then cara.Unit else v3(1, 0, 0)
		for k = 0, 7 do
			local g = k * math.pi / 4
			local dir = v3(math.cos(g), 0, math.sin(g))
			local bien = if dir:Dot(cara) > 0.1 then -20 else 0
			for _, y in peligros do if y.clase ~= "mirada" and falta(y, pos + dir * 8, ahora) then bien -= 1 end end
			if not pisable(z, pos + dir * 10) then bien -= 5 end
			if bien > puntos then mejor, puntos = dir, bien end
		end
		r.destino, r.cerca, p.sale = pos + mejor * 10, 1, ahora + 0.2
	elseif urge then
		local x, puede = urge, ahora >= p.cansado -- la esquiva descansa; saltar y caminar, no
		if x.bajo or x.clase == "onda" or x.clase == "cerco" or x.clase == "barrido" or x.clase == "halo" or x.clase == "tiro" or (x.clase == "muro" and x.d.alto < 5) or (x.clase == "aspas" and (x.alto or 9) < 5) then
			local sabe, vy = p.sabe[x], raiz(j).AssemblyLinearVelocity.Y
			local alla = pos.Y + vy * urgeEn - 98 * urgeEn * urgeEn -- a qué altura irá cuando le llegue, si ya va en el aire (entonces, el segundo salto)
			local enAire = hum(j).FloorMaterial == M.Enum.Material.Air
			if urgeEn < 0.3 and ahora > (sabe.salto or -9) + 0.5 and (not enAire or (vy < 0 and alla < tierra(pos.X, pos.Z) + 6)) then
				sabe.salto = ahora
				saltar(j)
			end
		elseif x.clase == "muro" and #x.d.huecos > 0 then -- por el hueco más cercano
			local q = plano(pos - x.d.pos)
			local derecha, cerca = q.Z * x.d.dir.X - q.X * x.d.dir.Z, nil
			for _, h in x.d.huecos do
				local c = (h[1] + h[2]) / 2 - derecha
				if not cerca or math.abs(c) < math.abs(cerca) then cerca = c end
			end
			local lado = v3(-x.d.dir.Z, 0, x.d.dir.X) * math.sign(cerca)
			if math.abs(cerca) > 9 and puede then corre(lado) else r.destino, r.cerca, p.sale = pos + lado * math.abs(cerca), 1, ahora + 0.15 end
		elseif x.clase == "persigue" then -- para donde no está
			r.destino, r.cerca, p.sale = pos + plano(pos - x.raiz:GetAttribute("Punto")).Unit * 14, 1, ahora + 0.2
		elseif x.clase == "rueda" then -- un paso a un lado y ya pasó
			local lado = v3(-x.dir.Z, 0, x.dir.X)
			lado *= if plano(pos - x.pos):Dot(lado) >= 0 then 1 else -1
			if urgeEn < 1.2 then r.destino, r.cerca, p.sale = pos + lado * 6, 1, ahora + 0.2 end
		elseif x.clase == "rojo" or x.clase == "charco" then
			local mejor, puntos = nil, -1e9
			for k = 0, 7 do -- por donde quede fuera de lo pintado
				local g = k * math.pi / 4
				local dir = v3(math.cos(g), 0, math.sin(g))
				local q, bien = pos + dir * 15, 0
				for _, y in peligros do if falta(y, q, ahora) then bien -= 1 end end
				if not pisable(z, pos + dir * 20) then bien -= 5 end
				if bien > puntos then mejor, puntos = dir, bien end
			end
			-- sin esquiva lista se sale caminando, como cualquiera
			if puede then corre(mejor) else r.destino, r.cerca, p.sale = pos + mejor * 12, 1, ahora + 0.25 end
		elseif urgeEn < 0.2 and puede then
			corre(plano(pos - b.Position).Unit)
		end
	end
	if ahora >= p.sale then -- da vueltas alrededor del jefe: nadie pelea parado
		if ahora >= p.cambia then
			p.cambia, p.quieto = ahora + 0.6 + azar() * 0.9, azar() < 0.2
			if azar() < 0.25 then p.rumbo = -p.rumbo end
		end
		local de = plano(pos - b.Position)
		local R = if LEJOS then LEJANIA else Config.Enemigos[tipo].radio + 6
		for _, x in peligros do -- una rueda de rayos altos: se va con ella, a media distancia entre el rayo de adelante y el de atrás
			if x.clase == "aspas" and x.d.aspas[1].alto > 5 then
				local sabe = p.sabe[x]
				if not sabe then sabe = { visto = azar() < ESQUIVA, reacciona = ahora + ALERTA, otra = ahora + 0.7 } p.sabe[x] = sabe end
				local va, q = ahora - x.sale, plano(pos - x.d.pos)
				local bajos = x.d.regreso and x.d.regreso.bajo and va > x.d.regreso.en -- de regreso van a ras del piso: se saltan
				if sabe.visto and ahora >= sabe.reacciona and not bajos and q.Magnitude > 4 then
					local function donde(k, cuando)
						local a = T.girado(x.d.dir, Formas.aspa(k.a, k.vel, math.max(0, cuando), x.d.regreso))
						return math.atan2(a.Z, a.X)
					end
					local uno = x.d.aspas[1]
					local giro = (donde(uno, math.max(0, va) + 0.05) - donde(uno, math.max(0, va)) + math.pi) % (2 * math.pi) - math.pi
					local mio, adelante, atras = math.atan2(q.Z, q.X), 9, 9
					giro = if giro < 0 then -1 else 1
					for _, k in x.d.aspas do
						local d = (donde(k, va) - mio) * giro % (2 * math.pi)
						adelante, atras = math.min(adelante, d), math.min(atras, 2 * math.pi - d)
					end
					R = math.clamp(R, 20, 32)
					p.quieto = va > 0 and adelante < atras
					p.rumbo = if va <= 0 and adelante < atras then -giro else giro
				end
			end
		end
		local ang = math.atan2(de.Z, de.X) + p.rumbo * 0.5
		local meta = b.Position + v3(math.cos(ang) * R, 0, math.sin(ang) * R)
		if not pisable(z, meta) then
			if Config.dentro(z, meta) then -- la lava: da vueltas más cerca
				for menos = 0.9, 0.3, -0.1 do
					meta = b.Position + v3(math.cos(ang) * R * menos, 0, math.sin(ang) * R * menos)
					if pisable(z, meta) then break end
				end
			else p.rumbo = -p.rumbo end
		end
		local paso, espera = pos + plano(meta - pos).Unit * 5, p.quieto
		for _, x in peligros do -- no se mete caminando a lo que ya vio
			local sabe = p.sabe[x]
			if sabe and sabe.visto and ahora >= sabe.reacciona and (x.clase == "rojo" or x.clase == "charco") and falta(x, paso, ahora) and not falta(x, pos, ahora) then espera = true end
		end
		if espera then r.destino, r.cerca = pos, 1 else r.destino, r.cerca = meta, 2 end
	end
	if hum(j).Health < hum(j).MaxHealth * 0.4 and (e.partida.consumibles.PocionVida or 0) > 0 and ahora > p.bebe then
		p.bebe = ahora + 3
		M.tocarBarra(j, "Poción de vida") M.avanzar(0.07) M.usarHerramienta(j)
	elseif ahora < p.sale or (urge and urgeEn < 0.4) then -- quitándose, o con algo encima, no se pone a pegar
	elseif plano(b.Position - pos).Magnitude < (if LEJOS then math.max(60, LEJANIA + 6) else 32) and ahora >= p.pega then
		if not LEJOS then -- su arma lo jala hacia el jefe: no se lanza a lo que ya vio pintado
			local jala = pos + plano(b.Position - pos).Unit * 5
			for x, sabe in p.sabe do
				if sabe.visto and ahora >= sabe.reacciona and ahora < x.hasta and (x.clase == "rojo" or x.clase == "charco") and falta(x, jala, ahora) and not falta(x, pos, ahora) then return end
			end
		end
		p.pega, p.golpe = ahora + RITMO * (0.7 + azar() * 0.6), p.golpe + 1
		local hacia = b.Position - pos
		mirar(j, if azar() < FALLA then pos + v3(-hacia.Z, 0, hacia.X) else b.Position)
		atacar(j, if p.golpe % CADA == 2 then 2 elseif p.golpe % CADA == math.floor(CADA / 2) + 2 then 3 elseif p.golpe % (CADA * 3) == 4 then 4 else 1, if LEJOS then "poder" else "arma")
	end
end

-- Pelean `VECES` y contesta cuántas ganaron, cuánto le quedaba en promedio al jefe (0 a 1) y las listas para contarlo.
local function pelea(tipo, n, estilo)
	local z = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	local suyo = Config.Enemigos[tipo].elemento
	local function neutral(lista) -- ni ventaja ni desventaja: se mide la pelea, no el elemento
		for _, f in lista do if Habilidades.ventaja(f, suyo) == 1 and Habilidades.ventaja(suyo, f) == 1 then return f end end
		return lista[1]
	end
	local arma, poder = M.datos.arma or neutral({ "Espada", "Martillo", "Lanza" }), M.datos.poder or neutral({ "Fuego", "Rayo", "Hielo", "Cosmos" })
	for i, p in todos do
		p.lejos = if estilo == "mixto" then i % 2 == 1 else estilo ~= "cerca"
		p.maximo = M.datos.maximo ~= nil and (i == 1 or not NUEVOS)
		local k = if i > 1 and NUEVOS then NUEVOS else n
		-- lo que trae alguien de ese nivel: categoría, piezas de equipo y runas
		p.nivel, p.rareza = k, if k < 8 then 1 elseif k < 12 then 2 elseif k < 18 then 3 elseif k < 24 then 4 elseif k < 34 then 5 elseif k < 42 then 6 else 7
		p.rareza = RAREZA or p.rareza
		p.piezas = if k < 12 then 0 elseif k < 16 then 1 elseif k < 20 then 2 else 3
		p.runas = { if k >= 12 then "JefePiedra" else "", if k >= 20 then "JefeAutomata" else "", if k >= 30 then "JefeGuerra" else "" }
		local atributos = p.e.partida.atributos
		for x in atributos do atributos[x] = 0 end
		if p.maximo then
			preparar(p.j, 50, { arma .. "|9", poder .. "|9" }, 50, 2)
			for x in atributos do atributos[x] = Config.TopeAtributo end
			p.rareza, p.piezas, p.runas = 9, 3, { "JefeDios", "JefeDragon", "JefeLeviatan" }
		else
			preparar(p.j, k, { arma .. "|" .. p.rareza, poder .. "|" .. p.rareza }, math.min(50, k + 2), if k >= 24 then 2 elseif k >= 14 then 1 else 0)
		end
	end
	local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
	local function llega(p, i)
		teletransportar(p.j, cx + (i - (GENTE + 1) / 2) * 9, cz + 27)
		p.pega, p.golpe, p.bebe, p.cambia, p.rumbo, p.quieto = 0, 0, 0, 0, if azar() < 0.5 then 1 else -1, false
		p.sale, p.cansado, p.sabe, p.vuelve = 0, 0, {}, nil -- hasta cuándo va saliendo, y cuándo puede volver a esquivar
	end
	local gana, suma, quedo, duro, barras, caidas = 0, 0, {}, {}, {}, 0
	local hizo, cria = 0, 0 -- el daño de todos y lo que puso la mascota
	for vez = 1, VECES do
		local function listos() for _, p in todos do if not vivo(p.j) then return false end end return jefe() ~= nil end
		while not listos() do M.avanzar(1) end
		for _, p in todos do
			local partida = p.e.partida
			table.clear(partida.equipo) table.clear(partida.runas) -- lo que soltó la pelea anterior no cuenta
			for i, puesto in Config.Puestos do
				partida.puesto[puesto] = if i <= p.piezas then "JefePiedra" else ""
				if i <= p.piezas then partida.equipo[puesto .. "|JefePiedra"] = true end
			end
			for i, x in p.runas do
				partida.ranuras[i] = x
				if x ~= "" then partida.runas[x] = if p.maximo then Runas.Maximo else 1 end
			end
			if not p.maximo then partida.nivel, partida.exp = p.nivel, 0 end
			partida.consumibles.PocionVida = POCIONES
			partida.mascota = if MASCOTA then MASCOTA[1] else ""
			if MASCOTA then partida.vencidos[MASCOTA[1]] = tonumber(MASCOTA[2]) end
			M.lanzarEn("servidor", function() J.cambiaronRunas(p.e) J.ajustarVida(p.e) J.publicar(p.e) end)
		end
		for _, m in Enemigos.lista() do if m.tipo == tipo then m.vida = m.vidaMax end end
		for i, p in todos do llega(p, if GENTE == 1 then vez % 3 else i) end
		M.avanzar(1.6)
		for _, p in todos do hum(p.j).Health = hum(p.j).MaxHealth end
		table.clear(peligros)
		local ini, ultima, adentro = M.tiempo(), 1, GENTE
		local suyos
		local perdio, tenia, toda = 0, hum(todos[1].j).Health, hum(todos[1].j).MaxHealth -- la vida que le quitan al primero, en barras completas
		while jefe() and adentro > 0 and M.tiempo() - ini < 400 and #M.errores == 0 do
			local b, ahora = jefe(), M.tiempo()
			ultima = b:GetAttribute("Vida") / b:GetAttribute("VidaMax")
			for _, m in Enemigos.lista() do if m.tipo == tipo then suyos = m.entidad.usos[todos[1].j] or suyos end end
			for i = #peligros, 1, -1 do if peligros[i].hasta < ahora - 0.2 then table.remove(peligros, i) end end
			adentro = 0
			for i, p in todos do
				if not vivo(p.j) then
					if not p.vuelve then p.vuelve, caidas, p.r.destino = ahora + REGRESA, caidas + 1, nil end
				elseif p.vuelve and ahora < p.vuelve then -- viene de regreso
				elseif p.vuelve then llega(p, i) adentro += 1
				else
					adentro += 1
					if jefe() then decide(p, b, tipo, z) end
				end
			end
			M.avanzar(0.1)
			local tiene = if vivo(todos[1].j) then hum(todos[1].j).Health else 0
			perdio += math.max(0, tenia - tiene) / toda
			tenia = tiene
		end
		local queda = if jefe() then ultima else 0
		for con, x in suyos or {} do hizo, cria = hizo + x, cria + (if con == "Mascota" then x else 0) end
		gana += if queda == 0 then 1 else 0
		suma += queda
		table.insert(quedo, math.floor(queda * 100)) table.insert(duro, math.floor(M.tiempo() - ini)) table.insert(barras, string.format("%.1f", perdio))
		if jefe() then
			for _, p in todos do if vivo(p.j) then M.lanzarEn("servidor", function() p.e.entidad.quitarVida(1e6, nil, "") end) end end
		end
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
	local suya = todos[1].j
	print(string.format("   CASO %s nivel %d %s%s (vida %d, %d pociones, esquiva %.0f%%): gana %d de %d | al jefe le quedaba (%%): %s | segundos: %s | barras perdidas: %s%s", tipo, n,
		if estilo == "mixto" then `{GENTE} juntos{if NUEVOS then ` (los demás de nivel {NUEVOS})` else ""}, con {poder} y {arma} ` elseif estilo == "cerca" then "cerca con " .. arma else "lejos con " .. poder, todos[1].rareza,
		if hum(suya) then hum(suya).MaxHealth else 0, POCIONES, ESQUIVA * 100, gana, VECES, table.concat(quedo, " "), table.concat(duro, " "), table.concat(barras, " "), (if GENTE > 1 then ` | caídas: {caidas}` else "") .. (if MASCOTA then string.format(" | la mascota hizo el %.1f%% del daño", 100 * cria / math.max(1, hizo)) else "")))
	return gana, suma / VECES
end

for _, caso in string.split(M.datos.casos or "JefePiedra-5", "+") do
	local partes = string.split(caso, "-")
	local gana, queda = 0, 0
	for _, estilo in ESTILOS do
		local g, q = pelea(partes[1], tonumber(partes[2]), estilo)
		gana, queda = gana + g, queda + q / #ESTILOS
	end
	local info = Config.Enemigos[partes[1]]
	local primero = partes[1] == Config.OrdenJefes[1]
	if GENTE > 1 then
		revisar(`{GENTE} amigos de nivel {partes[2]} le ganan {Config.alJefe(partes[1])}`, gana >= 1, `gana {gana} de {VECES * #ESTILOS}; en promedio le quedaba {math.floor(queda * 100)} %`)
		continue
	end
	-- al primero le gana casi siempre; a los demás les hace daño de verdad aunque caiga (en un muro no pasa de 10 o 15%)
	revisar(if primero then "Una persona del nivel que pide le gana al primer jefe" else `{info.nombre} no es un muro para alguien de nivel {partes[2]}`,
		if primero then gana >= VECES * #ESTILOS / 2 and queda < 0.25 else queda < 0.85, `gana {gana} de {VECES * #ESTILOS}; en promedio le quedaba {math.floor(queda * 100)} %`)
end
fin()
