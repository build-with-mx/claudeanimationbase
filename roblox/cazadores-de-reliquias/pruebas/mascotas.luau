-- Las mascotas: cómo se ganan, crecen y se escogen; qué te mejoran; a quién le pegan (y a quién nunca), y cómo van a tu lado en la pantalla.
-- PARTES: parte=suya | parte=mejora | parte=pega | parte=mundo,cuadros=60 | parte=mundo,cuadros=12 | parte=nace | parte=nace,lejos=1 | parte=varios,cuadros=60 | parte=varios,cuadros=12
-- MINUTOS: 7
local PARTE = M.datos.parte or "suya"
local CRIAS = { "CriaPiedra", "CriaAlba", "CriaFaraon", "CriaAutomata", "CriaGuerra", "CriaFenix", "CriaLeviatan", "CriaDragon", "CriaDios" }
if PARTE == "mundo" or PARTE == "nace" or PARTE == "varios" then
	local kits = {}
	for _, t in CRIAS do kits[t] = piezasDe(t) end
	M.ponerModelos(kits)
end
M.iniciar(FUENTES)
M.avanzar(1)
local Config, Mascotas = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Mascotas")
local J, C, Datos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Datos")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local function servidor(f) M.lanzarEn("servidor", f) end
local function entra(nombre, id)
	local j = M.entrar(nombre, id)
	robot(j)
	M.avanzar(12, function() return J.estado(j) ~= nil end)
	M.avanzar(2)
	return j, J.estado(j)
end
local function lleva(j) return atr(j, "Mascota") end
local function trae(j, e, jefe, victorias) -- le da esa cría sin pelear
	servidor(function() e.partida.vencidos[jefe], e.partida.mascota = victorias, jefe J.cambiaronRunas(e) end)
	M.avanzar(0.2)
end
-- Todo lo que llega a leer en su pantalla durante `segundos`.
local function leer(j, segundos)
	local vistos = {}
	for _ = 1, segundos * 4 do
		M.avanzar(0.25)
		for _, x in j.PlayerGui:GetDescendants() do
			if x.d.clase == "TextLabel" and x.Text ~= "" then vistos[x.Text] = true end
		end
	end
	return function(parte)
		for t in vistos do if string.find(t, parte, 1, true) then return true end end
		return false
	end
end
-- El dibujo de la mascota de `quien`, en la pantalla de `j`.
local function dibujadas(j)
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do if string.find(m.Name, "^Cria") then table.insert(lista, m) end end
		end
	end
	return lista
end
local function donde(m) return m:FindFirstChild("UpperTorso").Position end

if PARTE == "suya" then
	-- ===== Ganarla =====
	local a, e = entra("Ana", 71)
	local p = e.partida
	p.mision, p.novedades = mision("fin"), 99
	revisar("Quien empieza no lleva mascota", lleva(a) == "" and p.mascota == "", lleva(a))
	local crece = {}
	for vez = 1, 16 do
		servidor(function() J.premioJefe(a, "JefePiedra") end)
		if vez == 1 then
			local dice = leer(a, 16) -- espera su turno: los anuncios salen de uno en uno
			revisar("Vencer a un jefe por primera vez te da su cría: sale su tarjeta y ya va contigo", lleva(a) == "JefePiedra|1" and dice("Guardiancito"), lleva(a))
		else M.avanzar(0.3) end
		local _, n = Mascotas.leer(lleva(a))
		if n ~= (crece[#crece] or {})[2] then table.insert(crece, { vez, n }) end
	end
	local t = {}
	for _, x in crece do table.insert(t, `{x[1]}:{x[2]}`) end
	revisar("Crece con 1, 3, 6, 10 y 15 victorias, y no pasa del nivel 5", table.concat(t, " ") == "1:1 3:2 6:3 10:4 15:5", table.concat(t, " "))
	servidor(function() J.premioJefe(a, "JefeAlba") end) M.avanzar(0.5)
	revisar("La de otro jefe sale a acompañarte cuando la ganas", lleva(a) == "JefeAlba|1", lleva(a))
	-- ===== Escogerla =====
	M.remoto(a, "Mascota", "JefePiedra") M.avanzar(0.5)
	revisar("Puedes regresar a la de antes, con el nivel que ya tenía", lleva(a) == "JefePiedra|5", lleva(a))
	M.remoto(a, "Mascota", "") M.avanzar(0.5)
	revisar("Puedes guardarla", lleva(a) == "" and p.mascota == "", lleva(a))
	servidor(function() J.premioJefe(a, "JefeFaraon") end) M.avanzar(0.5)
	revisar("Si escogiste no llevar ninguna, la nueva te espera guardada", lleva(a) == "" and p.vencidos.JefeFaraon == 1, lleva(a))
	M.remoto(a, "Mascota", "JefeFaraon") M.avanzar(0.5)
	revisar("…y la sacas cuando quieras", lleva(a) == "JefeFaraon|1", lleva(a))
	for _, x in { "JefeDios", "jefepiedra", "Vida", string.rep("a", 9000), 5, 0 / 0, 1 / 0, true, {}, { "JefePiedra" } } do M.remoto(a, "Mascota", x) M.avanzar(0.4) end
	M.remoto(a, "Mascota") M.avanzar(0.4)
	revisar("Pedir la de un jefe que no has vencido, o cualquier otra cosa, no hace nada", lleva(a) == "JefeFaraon|1", lleva(a))
	for i = 1, 200 do M.remoto(a, "Mascota", if i % 2 == 0 then "JefePiedra" else "JefeAlba") end
	M.avanzar(0.5)
	revisar("Pedirla doscientas veces de golpe sólo la cambia una", lleva(a) == "JefeAlba|1", lleva(a))
	e.entidad.peleando = M.tiempo()
	M.remoto(a, "Mascota", "JefePiedra")
	local dice = leer(a, 3)
	revisar("Peleando con otra persona no se cambia, y te lo dice", lleva(a) == "JefeAlba|1" and dice("No puedes cambiar de mascota"), lleva(a))
	-- ===== Se guarda =====
	local function carga(crudo) return Datos.normalizar(crudo).mascota end
	revisar("Una partida de antes de las mascotas sale con la del jefe más difícil que ya venció", carga({ version = 8, nivel = 21, vencidos = { JefePiedra = 4, JefeGuerra = 1, JefeAlba = 2 } }) == "JefeGuerra")
	revisar("Sin jefes vencidos, ninguna", carga({ version = 8, nivel = 3 }) == "" and carga({ version = 8, nivel = 3, mascota = "JefeDios" }) == "")
	revisar("La que guardaste sigue guardada; la que escogiste sigue contigo", carga({ version = 9, vencidos = { JefePiedra = 2, JefeAlba = 1 }, mascota = "" }) == "" and carga({ version = 9, vencidos = { JefePiedra = 2, JefeAlba = 1 }, mascota = "JefePiedra" }) == "JefePiedra")
	revisar("Un guardado roto no truena: sale la mejor que tenga", carga({ version = 9, vencidos = { JefePiedra = 2 }, mascota = 7 }) == "JefePiedra" and carga({ version = 9, vencidos = { JefePiedra = 2 }, mascota = {} }) == "JefePiedra" and carga({ version = 9, vencidos = { JefePiedra = 2 }, mascota = "JefeNada" }) == "JefePiedra")
	M.salir(a) M.avanzar(4)
	local b = entra("Ana", 71)
	revisar("Al volver a entrar sigue contigo la misma", lleva(b) == "JefeAlba|1", lleva(b))

elseif PARTE == "mejora" then
	-- ===== Qué mejora cada una: lo mismo que dice su letrero, ni más ni menos =====
	local a, e = entra("Ana", 71)
	local p = e.partida
	preparar(a, 40, { "Espada|4", "Fuego|4" }, 20, 0)
	p.mision, p.novedades = mision("fin"), 99
	p.runas, p.ranuras = {}, { "", "", "" }
	local function mide()
		J.cambiaronRunas(e)
		local x = {}
		x.vida = hum(a).MaxHealth
		e.modo = "arma" x.arma = J.porSegundo(e)
		e.modo = "poder" x.poder = J.porSegundo(e)
		e.modo = "arma"
		p.monedas = 0 J.ganarMonedas(a, 10000) x.monedas = p.monedas
		x.suerte = J.suerte(a)
		x.defensa = e.entidad.defensa()
		return x
	end
	local mal, vistas = {}, 0
	servidor(function()
		p.mascota = ""
		local sin = mide()
		for jefe, m in Mascotas.Todas do
			for _, victorias in { 1, 6, 15 } do
				p.vencidos[jefe], p.mascota = victorias, jefe
				local n = Mascotas.nivel(victorias)
				local con = mide()
				local function de(campo) local x = m.efectos[campo] return if x then (x.base + (n - 1) * x.paso) / 100 else 0 end
				local pide = {
					vida = math.floor(sin.vida * (1 + de("vida")) + 0.5), arma = sin.arma * (1 + de("arma") + de("fuerza")), poder = sin.poder * (1 + de("poder") + de("fuerza")),
					monedas = math.floor(10000 * (1 + de("monedas")) + 0.5), suerte = sin.suerte + de("suerte"), defensa = de("defensa"),
				}
				for campo, debe in pide do
					vistas += 1
					if math.abs(con[campo] - debe) > math.max(0.011 * math.abs(debe), 0.0001) then table.insert(mal, `{jefe} nivel {n}: {campo} {con[campo]} y no {debe}`) end
				end
			end
			p.vencidos[jefe] = nil
		end
		p.mascota = ""
		J.cambiaronRunas(e)
	end)
	M.avanzar(0.5)
	revisar(`Las nueve mejoran justo lo que dicen, en cada nivel ({vistas} cuentas)`, #mal == 0 and vistas == 9 * 3 * 6, table.concat(mal, "; ", 1, math.min(#mal, 4)))
	-- sanar y recuperar energía van por segundo: se miden dejando pasar el tiempo, fuera del refugio (que cura a su propio paso)
	teletransportar(a, 118, 110) M.avanzar(2)
	local function recupera(jefe, que)
		servidor(function() if jefe then p.vencidos[jefe] = 1 end p.mascota = jefe or "" J.cambiaronRunas(e) end)
		M.avanzar(0.5)
		if que == "cura" then
			hum(a).Health = hum(a).MaxHealth * 0.2
			e.entidad.golpeado = M.tiempo() - 100
			M.avanzar(2)
			return hum(a).Health / hum(a).MaxHealth - 0.2
		end
		e.energia = 0
		M.avanzar(2)
		return e.energia
	end
	local c0, c1, n0, n1 = recupera(nil, "cura"), recupera("JefeFenix", "cura"), recupera(nil, "energia"), recupera("JefeAutomata", "energia")
	revisar("El Polluelo te hace sanar 20 % más rápido", math.abs(c1 / c0 - 1.2) < 0.02, `{c0} → {c1}`)
	revisar("Tuerca te devuelve la energía 8 % más rápido", math.abs(n1 / n0 - 1.08) < 0.02, `{n0} → {n1}`)
	-- en la zona roja, la mitad
	servidor(function() p.vencidos.JefePiedra, p.mascota = 15, "JefePiedra" J.cambiaronRunas(e) end) M.avanzar(0.3)
	local entera = hum(a).MaxHealth
	servidor(function() p.mascota = "" J.cambiaronRunas(e) end) M.avanzar(0.3)
	local nada = hum(a).MaxHealth
	teletransportar(a, 24, 284) M.avanzar(2)
	local rojaNada = hum(a).MaxHealth
	servidor(function() e.entidad.peleando = -100 p.mascota = "JefePiedra" J.cambiaronRunas(e) end) M.avanzar(0.3)
	local roja = hum(a).MaxHealth
	revisar("En la zona roja su mejora vale la mitad", math.abs((roja / rojaNada - 1) / (entera / nada - 1) - 0.5) < 0.05, `afuera {nada} → {entera}, en la roja {rojaNada} → {roja}`)

elseif PARTE == "pega" then
	for _, x in Config.Enemigos do x.alerta = 0 end
	local a, e = entra("Ana", 71)
	local p = e.partida
	preparar(a, 20, { "Espada|4", "Fuego|4" }, 20, 0)
	p.mision, p.novedades = mision("fin"), 99
	p.puesto = {} p.runas, p.ranuras = {}, { "", "", "" }
	trae(a, e, "JefePiedra", 1)
	teletransportar(a, 118, 110) M.avanzar(2)
	-- un enemigo de práctica: quieto, inofensivo y casi eterno
	local m
	for _, y in Enemigos.lista() do if y.tipo == "Saqueador" and not m then m = y end end
	m.info.velocidad, m.info.dano, m.info.correa = 0, 0, 1e4
	local lejos = 12
	local function pon() m.pos = v3(118 + lejos, m.pos.Y, 110) m.casa, m.listo = m.pos, 1e9 end
	local function vive(vida) m.vida, m.vidaMax = vida, vida end
	vive(1e6)
	local saltos, golpes = {}, {}
	local efecto = C.efecto
	C.efecto = function(tipo, pos, d)
		if tipo == "mascota" then table.insert(saltos, { t = M.tiempo(), d = d }) elseif tipo == "dano" and d.mascota then table.insert(golpes, { t = M.tiempo(), d = d }) end
		return efecto(tipo, pos, d)
	end
	local function pasa(segundos, cada) -- deja pasar el tiempo; con `cada`, su dueña le pega cada tantos segundos
		local hasta, toca = M.tiempo() + segundos, 0
		while M.tiempo() < hasta do
			pon()
			if cada and M.tiempo() >= toca then
				toca = M.tiempo() + cada
				servidor(function() C.golpear(e.entidad, m.entidad, 5, { familia = "Espada", rareza = 4, fuerza = 1 }) end)
			end
			M.avanzar(0.05)
		end
	end
	local function limpio() table.clear(saltos) table.clear(golpes) end
	pasa(3)
	revisar("Si no le has pegado a nadie, tu mascota no pelea", #saltos == 0, #saltos)
	pasa(20, 0.5)
	local debe = J.porSegundo(e) * Mascotas.Pelea.Parte[1] * Mascotas.Pelea.Espera[1]
	revisar("Va contra quien golpeas: uno cada 3.6 segundos en el nivel 1", #saltos >= 5 and #saltos <= 6 and #golpes >= #saltos - 1, `{#saltos} saltos y {#golpes} golpes en 20 s`)
	revisar("Su golpe llega medio segundo después de lanzarse y quita lo que debe", golpes[1] ~= nil and math.abs(golpes[1].t - saltos[1].t - 0.5) < 0.12 and math.abs(golpes[1].d.cantidad - debe) <= 1.01, if golpes[1] then `{golpes[1].d.cantidad} de {debe}` else "nunca pegó")
	limpio()
	pasa(12)
	revisar("Cuando dejas de pelear, se calma", #saltos <= 2, #saltos)
	-- ===== Lo que quita no les enseña nada a tus reliquias, pero cuenta como tuyo =====
	limpio()
	pasa(0.1, 9)
	local antes = p.experiencia.Espada
	pasa(3.8)
	revisar("Lo que ella quita no les da experiencia a tus reliquias", #golpes >= 1 and p.experiencia.Espada == antes, `{antes} → {p.experiencia.Espada}, {#golpes} golpes`)
	revisar("…pero cuenta como tuyo", (m.entidad.usos[a] or {})[C.MASCOTA] ~= nil and m.entidad.usos[a][C.MASCOTA] > 0)
	-- ===== A quién no =====
	limpio()
	lejos = 58
	pasa(5, 0.5)
	revisar("A quien está demasiado lejos de ti, no", #saltos == 0, #saltos)
	lejos = 12
	pasa(0.3, 9)
	M.avanzar(4.2) limpio()
	m.entidad.cerrado = M.tiempo() + 6
	pasa(5, 0.5)
	revisar("A quien se cubre, no: te devolvería el golpe", #saltos == 0, #saltos)
	m.entidad.cerrado = 0
	M.remoto(a, "Mascota", "") M.avanzar(0.5) limpio()
	pasa(6, 0.5)
	revisar("Guardada no pelea", #saltos == 0, #saltos)
	M.remoto(a, "Mascota", "JefePiedra") M.avanzar(0.5)
	-- ===== En el aire: se muere él, te mueres tú, te vas =====
	local function lanza() -- hasta que se avienta
		M.avanzar(0.7) limpio() -- que acabe de llegar el golpe de antes
		local hasta = M.tiempo() + 6
		while #saltos == 0 and M.tiempo() < hasta do pasa(0.1, 9) end
		return #saltos == 1
	end
	local si = lanza()
	servidor(function() e.entidad.quitarVida(1e6, nil, "") end)
	M.avanzar(1.5)
	revisar("Si caes cuando ya iba, su golpe no llega", si and #golpes == 0, #golpes)
	M.avanzar(10, function() return vivo(a) end) M.avanzar(1)
	teletransportar(a, 118, 110) M.avanzar(2)
	-- el último golpe lo da ella: el premio es tuyo
	si = lanza()
	local exp, nivel = p.exp, p.nivel
	servidor(function() C.golpear(e.entidad, m.entidad, 5, { familia = "Fuego", rareza = 4, fuerza = 1, rework = 2 }) vive(3) end) -- lo último que le das: fuego, ya en su segundo color
	local raiz, caida = m.raiz, nil
	M.avanzar(1.5, function() caida = caida or raiz:GetAttribute("Caida") return caida ~= nil end)
	revisar("Si ella da el último golpe, el premio es tuyo", si and not m.vivo and (p.exp ~= exp or p.nivel ~= nivel), `{nivel}/{exp} → {p.nivel}/{p.exp}`)
	revisar("…y él cae como lo venías golpeando", caida == "Fuego+", caida)
	M.avanzar(1)
	-- ===== Nunca contra otra persona =====
	local b, eb = entra("Beto", 72)
	preparar(b, 20, { "Espada|4" }, 20, 0)
	teletransportar(a, 24, 280) teletransportar(b, 24, 288) M.avanzar(3)
	e.entidad.invulnerable, eb.entidad.invulnerable = 0, 0
	limpio()
	local vida = hum(b).Health
	for _ = 1, 24 do
		servidor(function() C.golpear(e.entidad, eb.entidad, 2, { familia = "Espada", rareza = 1, fuerza = 1 }) end)
		M.avanzar(0.25)
	end
	revisar("Nunca le pega a otra persona, ni en la zona roja", hum(b).Health < vida and #saltos == 0 and #golpes == 0, `{#saltos} saltos; a Beto le quedan {hum(b).Health} de {vida}`)
	-- se va a media embestida
	for _, y in Enemigos.lista() do if y.vivo and y.tipo == "Saqueador" then m = y break end end
	vive(1e6)
	teletransportar(a, 118, 110) M.avanzar(4)
	e.entidad.peleando = -100
	si = lanza()
	M.salir(a)
	M.avanzar(2)
	revisar("Si te vas cuando ya iba, no pasa nada", si and #golpes == 0 and #M.errores == 0, #golpes)

elseif PARTE == "mundo" then
	-- ===== A tu lado =====
	for _, x in Config.Enemigos do x.alerta = 0 end
	local Relieve = M.modulo("ReplicatedStorage/Compartido/Relieve")
	local a, e = entra("Ana", 71)
	preparar(a, 30, { "Espada|4" }, 20, 0)
	e.partida.mision, e.partida.novedades = mision("fin"), 99
	teletransportar(a, 118, 110) M.avanzar(3)
	revisar("Sin mascota no se dibuja ninguna", #dibujadas(a) == 0, #dibujadas(a))
	local function cerca() -- a cuánto está de su dueña (en el plano) y a qué altura de su piso van sus pies
		local m = dibujadas(a)[1]
		if not m then return 1e6, 1e6 end
		local q, r = donde(m), raiz(a).Position
		local abajo = 1e6
		for _, x in m:GetChildren() do if x.d.clase == "MeshPart" or x.d.clase == "Part" then abajo = math.min(abajo, x.Position.Y - x.Size.Y / 2) end end
		return plano(q - r).Magnitude, abajo - Relieve.tapa(q.X, q.Z)
	end
	local malas, chocan = {}, 0
	for _, jefe in Config.OrdenJefes do
		trae(a, e, jefe, 1)
		M.avanzar(1.2)
		local lista, d, alto = dibujadas(a), cerca()
		local m = Mascotas.Todas[jefe]
		if #lista ~= 1 or lista[1].Name ~= m.modelo or d > 6 or d < 2 or alto < -0.6 or alto > m.sube + 0.9 then table.insert(malas, `{jefe}: {#lista} dibujadas, a {math.floor(d * 10) / 10}, alto {math.floor(alto * 10) / 10}`) end
		for _, x in if lista[1] then lista[1]:GetDescendants() else {} do
			if (x.d.clase == "MeshPart" or x.d.clase == "Part") and (x.CanCollide or x.CanQuery or x.CanTouch or not x.Anchored) then chocan += 1 end
		end
	end
	revisar("Las nueve salen a tu lado, a ras de su piso y de una en una", #malas == 0, table.concat(malas, "; "))
	revisar("Ninguna de sus piezas choca con nada", chocan == 0, chocan)
	-- caminando y corriendo por la selva, con sus lomas
	trae(a, e, "JefePiedra", 1)
	teletransportar(a, 60, -140) M.avanzar(2)
	local peor, menor, hundida, vuela, medio, brinca, antes = 0, 1e9, 0, 0, 0, 0, nil
	robots[a].destino, robots[a].cerca = v3(60, 0, -240), 1
	for _ = 1, 100 do
		M.avanzar(0.05)
		local d, alto = cerca()
		peor, menor, hundida, vuela = math.max(peor, d), math.min(menor, d), math.min(hundida, alto), math.max(vuela, alto)
		medio += alto / 100
		local q = donde(dibujadas(a)[1])
		if antes then brinca = math.max(brinca, (q - antes).Magnitude) end
		antes = q
	end
	robots[a].destino = nil
	M.avanzar(1.5)
	local d = cerca()
	revisar("Te sigue de cerca mientras corres", peor < 9 and menor > 1.2, `de {math.floor(menor * 10) / 10} a {math.floor(peor * 10) / 10} studs`)
	revisar("…pisando el terreno: ni se hunde en los escalones ni flota (los sube de un brinco)", hundida > -1.2 and vuela < 4.5 and medio < 1, `de {math.floor(hundida * 10) / 10} a {math.floor(vuela * 10) / 10}, en promedio {math.floor(medio * 100) / 100}`)
	revisar("…sin dar brincos de un cuadro a otro", brinca < 4.5, brinca)
	revisar("…y al parar se queda junto a ti", d < 6 and d > 2, d)
	teletransportar(a, 118, 110) M.avanzar(0.6)
	d = cerca()
	revisar("Si te llevan lejos, aparece contigo", d < 6, d)
	-- crece
	local function mide() local m = dibujadas(a)[1] return m and m:FindFirstChild("UpperTorso").Size.Y or 0 end
	local chica = mide()
	trae(a, e, "JefePiedra", 15) M.avanzar(1)
	revisar("En el nivel 5 mide un tercio más", math.abs(mide() / chica - 4 / 3) < 0.02 and #dibujadas(a) == 1, `{chica} → {mide()}`)
	-- ===== Pega y regresa =====
	local m
	for _, y in Enemigos.lista() do if y.tipo == "Saqueador" and not m then m = y end end
	m.info.velocidad, m.info.dano, m.info.correa = 0, 0, 1e4
	local function pon() m.pos = v3(134, m.pos.Y, 110) m.casa, m.listo = m.pos, 1e9 end
	m.vida, m.vidaMax = 1e6, 1e6
	for _, x in { { "JefePiedra", true }, { "JefeFenix", false }, { "JefeDios", false }, { "JefeAlba", true } } do
		trae(a, e, x[1], 1)
		for _ = 1, 30 do pon() M.avanzar(0.05) end
		local salio
		local efecto = C.efecto
		C.efecto = function(tipo, pos, dd) if tipo == "mascota" and not salio then salio = M.tiempo() end return efecto(tipo, pos, dd) end
		servidor(function() C.golpear(e.entidad, m.entidad, 5, { familia = "Espada", rareza = 4, fuerza = 1 }) end)
		local hasta, junto = M.tiempo() + 5, 1e9
		while not salio and M.tiempo() < hasta do pon() M.avanzar(0.05) end
		C.efecto = efecto
		while salio and M.tiempo() < salio + 0.75 do
			pon() M.avanzar(1 / 60)
			junto = math.min(junto, plano(donde(dibujadas(a)[1]) - m.pos).Magnitude)
		end
		for _ = 1, 40 do pon() M.avanzar(0.05) end
		d = cerca()
		if x[2] then revisar(`{x[1]}: se avienta hasta su rival y regresa contigo`, salio ~= nil and junto < 6 and d < 6.5, `llegó a {math.floor(junto * 10) / 10} y luego quedó a {math.floor(d * 10) / 10} de ti`)
		else revisar(`{x[1]}: le pega de lejos, sin irse de tu lado`, salio ~= nil and junto > 8 and d < 6.5, `se quedó a {math.floor(junto * 10) / 10} de él y a {math.floor(d * 10) / 10} de ti`) end
	end
	-- ===== Se queda dormida, despierta, y se va contigo cuando caes =====
	m.pos = v3(400, m.pos.Y, 110) m.casa = m.pos
	M.avanzar(52)
	d = cerca()
	revisar("Un minuto parado: sigue ahí", #dibujadas(a) == 1 and d < 6, d)
	servidor(function() e.entidad.quitarVida(1e6, nil, "") end) M.avanzar(1)
	revisar("Cuando caes, se va", #dibujadas(a) == 0, #dibujadas(a))
	M.avanzar(12, function() return vivo(a) end) M.avanzar(1.5)
	revisar("…y cuando regresas, regresa", #dibujadas(a) == 1 and cerca() < 6, cerca())
	-- pegada a la cámara se borra: no te tapa
	teletransportar(a, 118, 110) M.avanzar(1)
	a.d.zoom = 0.5 M.avanzar(1.5)
	a.d.zoom = 13 M.avanzar(1.5)
	local velada = 0
	for _, x in dibujadas(a)[1]:GetDescendants() do if (x.d.clase == "MeshPart" or x.d.clase == "Part") and (x.d.p.LocalTransparencyModifier or 0) > 0.01 then velada += 1 end end
	revisar("Con la cámara en su lugar se ve entera", velada == 0, velada)
	M.remoto(a, "Mascota", "") M.avanzar(1)
	revisar("Al guardarla desaparece", #dibujadas(a) == 0, #dibujadas(a))

elseif PARTE == "nace" then
	-- ===== Sale de donde cayó su jefe y corre contigo =====
	local a, e = entra("Ana", 71)
	preparar(a, 12, { "Espada|4" }, 20, 0)
	e.partida.mision, e.partida.novedades = mision("fin"), 99
	e.entidad.invulnerable = 1e9
	local m
	for _, y in Enemigos.lista() do if y.tipo == "JefePiedra" then m = y end end
	local z = Config.Enemigos.JefePiedra.jefe.zona
	teletransportar(a, (z.x0 + z.x1) / 2 + 13, (z.z0 + z.z1) / 2 + 10) M.avanzar(4)
	local cayo = m.raiz.Position
	-- lo peor para verla: tú, justo entre tu cámara y él
	local hacia = plano(cayo - raiz(a).Position).Unit
	mirar(a, cayo)
	M.camaraDe[a] = function(r) return M.CFrame.lookAt(r.Position - hacia * 22 + v3(0, 8, 0), r.Position + v3(0, 2, 0)) end
	M.avanzar(0.5)
	servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, e.entidad, "Espada") end)
	local lejos = M.datos.lejos ~= nil -- te vas corriendo sin esperar
	local primera, luego
	local ini = M.tiempo()
	while M.tiempo() < ini + 14 do
		M.avanzar(0.1)
		if lejos and M.tiempo() > ini + 2 then
			lejos = false
			teletransportar(a, 118, 110)
		end
		local c = dibujadas(a)[1]
		if c then
			local p, r = donde(c), raiz(a).Position
			local suya = plano(p - r).Magnitude
			if not primera then
				local ojo = r - hacia * 22
				local va = plano(p - ojo)
				local tapa = v3(hacia.Z, 0, -hacia.X):Dot(va) * 22 / hacia:Dot(va) -- a cuánto de ti se ve, medido donde estás tú
				primera = { plano(p - cayo).Magnitude, suya, M.tiempo() - ini, math.abs(tapa) }
			end
			if suya < 6 and not luego then luego = M.tiempo() - ini end
		end
	end
	local dice = if primera then `a {math.floor(primera[1])} de él y a {math.floor(primera[2])} de ti, a los {string.format("%.1f", primera[3])} s` else "nunca salió"
	if M.datos.lejos then
		revisar("Si te fuiste antes de que brote, aparece a tu lado", primera ~= nil and primera[2] < 7 and primera[3] < 8, dice)
	else
		revisar("La cría sale de donde cayó su jefe, cuando él ya terminó de derrumbarse", primera ~= nil and primera[1] < 11 and primera[3] > 5 and primera[3] < 6.5, dice)
		revisar("…y tu cuerpo no la tapa", primera ~= nil and primera[4] > 3, primera and primera[4])
		revisar("…y corre hasta ti", luego ~= nil and luego < 10, luego)
	end
	-- la segunda vez ya no nace: crece a tu lado
	servidor(function() e.partida.vencidos.JefePiedra = 2 J.premioJefe(a, "JefePiedra") end) M.avanzar(1.5)
	local c = dibujadas(a)[1]
	revisar("Al crecer se queda junto a ti", lleva(a) == "JefePiedra|2" and c ~= nil and plano(donde(c) - raiz(a).Position).Magnitude < 7, lleva(a))

elseif PARTE == "varios" then
	-- ===== Mucha gente con mascota: se dibuja la tuya y las más cercanas =====
	M.sinPortada = true
	for _, x in Config.Enemigos do x.alerta = 0 end
	local a, e = entra("Ana", 71)
	e.partida.mision, e.partida.novedades = mision("fin"), 99
	trae(a, e, "JefePiedra", 1)
	teletransportar(a, 118, 110)
	-- los demás sólo están: sin pantalla propia, que es lo que tarda
	local otros = {}
	for i = 1, 10 do
		local j = M.entrar(`Otro{i}`, 200 + i, true)
		table.insert(otros, j)
	end
	M.avanzar(12, function() for _, j in otros do if not J.estado(j) or not raiz(j) then return false end end return true end)
	M.avanzar(1)
	for i, j in otros do
		trae(j, J.estado(j), Config.OrdenJefes[i % 9 + 1], i)
		servidor(function() J.llevar(J.estado(j), M.CFrame.new(118 + math.cos(i) * (6 + i * 3), 3, 110 + math.sin(i) * (6 + i * 3))) end)
	end
	M.avanzar(3)
	local n = #dibujadas(a)
	local cuadros = tonumber(M.datos.cuadros) or 30
	local otras = if cuadros >= 40 then 7 elseif cuadros >= 24 then 4 else 2 -- menos en un aparato que va lento
	revisar(`Con diez personas alrededor, a {cuadros} cuadros por segundo, se dibujan la tuya y las {otras} más cercanas`, n == 1 + otras, n)
	for _, j in otros do M.salir(j) end
	M.avanzar(2)
	revisar("Cuando se van, sus mascotas también", #dibujadas(a) == 1, #dibujadas(a))
end
fin()
