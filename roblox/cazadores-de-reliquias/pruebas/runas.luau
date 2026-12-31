-- Runas de jefe: los sorteos, la suerte por pelear bien, el reparto entre varios, lo que dan puestas, el remoto, el guardado y el menú.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local Runas = M.modulo("ReplicatedStorage/Compartido/Runas")
local Datos = M.modulo("ServerScriptService/Juego/Datos")

local function enServidor(f) M.lanzarEn("servidor", f) end
-- Cada persona que entra es un cliente completo y tarda: se reutilizan entre secciones.
local function meter(nombre, id)
	local j = M.entrar(nombre, id)
	robot(j)
	return j
end
local function cerca(a, b, margen) return math.abs(a - b) <= (margen or 1e-6) end
-- Todo lo que se llega a leer en la pantalla de cada quien (los anuncios salen uno por uno) hasta que `listo` diga, o `segundos`.
local function leer(quienes, segundos, listo)
	local vistos = {}
	for _, j in quienes do vistos[j] = {} end
	for _ = 1, segundos * 2 do
		M.avanzar(0.5)
		for _, j in quienes do
			for _, x in j.PlayerGui:GetDescendants() do
				if x.d.clase == "TextLabel" and x.Text ~= "" then vistos[j][x.Text] = true end
			end
		end
		if listo(vistos) then break end
	end
	return vistos
end
local function contiene(textos, parte)
	for t in textos do
		if string.find(t, parte, 1, true) then return true end
	end
	return false
end

-- ===== 1. Sorteos: el % que enseña el menú es el que de verdad sale =====
math.randomseed(20261223)
local N = 400000
local peor, donde, tope, vacios = 0, "", 0, 0
for _, q in {
	{ jefe = "JefePiedra", intentos = 0, faltas = 0, nivel = 0, falta = true },
	{ jefe = "JefeGuerra", intentos = 6, faltas = 8, nivel = 2, falta = true },
	{ jefe = "JefeFaraon", intentos = 1, faltas = 3, nivel = 5, falta = false },
} do
	for _, suerte in { 0.75, 1, 2 } do
		local t = Botin.tiradas(q.jefe, suerte, q.intentos, q.faltas, q.nivel, q.falta)
		local cuenta = { runa = 0, poder = 0, equipo = 0, reliquia = 0, objeto = 0 }
		for _ = 1, N do
			local premios = 0
			for que, si in Botin.repartir(t, math.random) do
				if si then
					cuenta[que] += 1
					if que ~= "objeto" then premios += 1 end
				end
			end
			tope = math.max(tope, premios)
			if premios == 0 and cuenta.objeto == 0 then vacios += 1 end
		end
		for que, p in Botin.reales(t) do
			local dif = math.abs(cuenta[que] / N * 100 - p)
			if dif > peor then peor, donde = dif, `{q.jefe} ×{suerte} {que}` end
		end
	end
end
revisar("Cada % que enseña el menú es el que de verdad sale (±0.3)", peor <= 0.3, string.format("el más alejado: %.3f (%s)", peor, donde))
revisar("Nunca salen más de 2 premios", tope == 2, tope)
for _ = 1, 100000 do
	local toca = Botin.repartir({ runa = 0, poder = 0, equipo = 0, reliquia = 0 }, math.random)
	if not toca.objeto then vacios += 1 end
end
revisar("Nunca con las manos vacías: sin premios, el objeto es seguro", vacios == 0, vacios)
local lleno = Botin.repartir({ runa = 100, poder = 100, equipo = 100, reliquia = 100 }, function() return 0.99 end)
revisar("Con todo ganado se quedan la runa y el poder, y no hay reliquia normal de más", lleno.runa and lleno.poder and not lleno.equipo and not lleno.reliquia)

local mal = 0
for tabla, base in Botin.Tablas do
	for i = 75, 300 do
		local suma = 0
		for _, p in Botin.conSuerte(tabla, i / 100) do
			suma += p
			if p < 0 then mal += 1 end
		end
		if not cerca(suma, 100) then mal += 1 end
	end
	for k, p in Botin.conSuerte(tabla, 1) do
		if p ~= base[k] then mal += 1 end
	end
end
revisar("La rareza con suerte siempre suma 100, sin negativos, y con suerte 1 es la tabla tal cual", mal == 0, mal)
local doble = Botin.conSuerte("JefeGuerra", 2)
revisar("Con suerte ×2 salen el doble de legendarias para arriba", cerca(doble[4], 64) and cerca(doble[8], 1) and doble[2] < 12)
local cuantas = table.create(#Botin.Rarezas, 0)
for _ = 1, N do cuantas[Botin.sortear("JefeGuerra", math.random(), 2)] += 1 end
local lejos = 0
for i, p in doble do lejos = math.max(lejos, math.abs(cuantas[i] / N * 100 - p)) end
revisar("La rareza se sortea con esos mismos números", lejos <= 0.3, string.format("%.3f", lejos))

revisar("Ni con suerte ×2 y muchos intentos algo pasa de 95%", Botin.tiradas("JefeGuerra", 2, 20, 0, 0, true).poder == 95, Botin.tiradas("JefeGuerra", 2, 20, 0, 0, true).poder)

-- ===== 2. La suerte por cómo peleaste =====
revisar("Solo ×1 y el mejor de la ronda ×2", Botin.merito(1, 1, false, false) == 1 and Botin.merito(0.5, 3, true, false) == 2)
local antes, crece = 0, true
for i = 0, 100 do
	local m = Botin.merito(i / 100, 4, false, false)
	crece = crece and m >= antes
	antes = m
end
revisar("Crece con el daño, del piso ×0.75 al techo ×1.25; la parte justa vale ×1", crece and Botin.merito(0, 4, false, false) == 0.75 and Botin.merito(1, 4, false, false) == 1.25 and cerca(Botin.merito(0.25, 4, false, false), 1))
revisar("Sobrado de nivel no pasa de ×1", Botin.merito(0.9, 3, true, true) == 1 and Botin.merito(0.9, 3, false, true) == 1 and Botin.merito(0.05, 3, false, true) < 1 and Botin.merito(1, 1, false, true) == 1)

-- ===== 3. Cuatro contra un jefe, cada uno con distinto daño =====
local ana, beto, cata, dani = meter("Ana"), meter("Beto"), meter("Cata"), meter("Dani")
M.avanzar(3)
local todos = { ana, beto, cata, dani }
local rondas, premios = {}, {}
for _, j in todos do
	premios[j] = {}
	M.lanzarEn(j, function()
		local Remotos = M.servicios.ReplicatedStorage.Remotos
		Remotos.Ronda.OnClientEvent:Connect(function(r) rondas[j] = r end)
		Remotos.Botin.OnClientEvent:Connect(function(clave) table.insert(premios[j], clave) end)
	end)
end
local function entidadDe(tipo)
	for x in Combate.entidades do
		if x.nombre == tipo then return x end
	end
	return nil
end
local function quitar(j, tipo, vida)
	local x = entidadDe(tipo)
	enServidor(function() x.quitarVida(vida, J.estado(j).entidad, "Lanza") end)
end
local function alaArena(quienes, tipo)
	local zona = Config.Enemigos[tipo].jefe.zona
	for _ = 1, 2 do
		for i, j in quienes do
			J.estado(j).entidad.invulnerable = 1e9
			teletransportar(j, (zona.x0 + zona.x1) / 2 + i * 6 - 15, (zona.z0 + zona.z1) / 2 + 25)
		end
		M.avanzar(0.8)
	end
end
local function objetos(j)
	local n = 0
	for _, x in J.estado(j).partida.consumibles do n += x end
	return n
end
-- Se apunta con qué mérito se sortea el premio de cada quien, para compararlo con el que se anuncia.
local sorteado = {}
local premioJefe = J.premioJefe
J.premioJefe = function(j, tipo, merito, ...)
	sorteado[j] = merito
	return premioJefe(j, tipo, merito, ...)
end
alaArena(todos, "JefePiedra")
for _, j in todos do quitar(j, "JefePiedra", 1) end
M.avanzar(1)
local vida = M.workspace.Enemigos.JefePiedra:GetAttribute("VidaMax")
local suma, mayor = 0, 0 -- cada quien cuenta según su nivel; el que más, es para quien están hechos los números del jefe
for _, j in todos do
	local peso = math.min(1, J.estado(j).partida.nivel / Config.Enemigos.JefePiedra.jefe.nivel)
	suma, mayor = suma + peso, math.max(mayor, peso)
end
local esperada = math.floor(Config.Enemigos.JefePiedra.vida * (1 + Config.Jefe.VidaPorJugadorExtra * (suma - mayor)) + 0.5)
revisar("Con cuatro peleando el jefe aguanta más", vida == esperada and vida > Config.Enemigos.JefePiedra.vida, `{vida}, y debían ser {esperada}`)
local monedasDani, objetosAntes = J.estado(dani).partida.monedas, {}
for _, j in todos do objetosAntes[j] = objetos(j) end
quitar(beto, "JefePiedra", math.floor(vida * 0.3))
quitar(cata, "JefePiedra", math.floor(vida * 0.15))
quitar(dani, "JefePiedra", math.floor(vida * 0.01))
quitar(ana, "JefePiedra", math.floor(vida * 0.5))
quitar(ana, "JefePiedra", 1e9)
local visto = leer({ ana, beto, cata }, 16, function(v)
	return contiene(v[ana], "del daño") and contiene(v[beto], "del daño") and contiene(v[cata], "del daño")
end)
visto[dani] = leer({ dani }, 2, function() return false end)[dani]
revisar("El jefe cayó sin errores", M.workspace.Enemigos:FindFirstChild("JefePiedra") == nil and #M.errores == 0)
local ra, rb, rc = rondas[ana], rondas[beto], rondas[cata]
revisar("El mejor es quien más daño hizo", ra and ra.lugar == 1 and ra.de == 3 and ra.suerte == 2 and ra.mejor == "Ana" and not ra.sobrado, ra and `{ra.lugar} de {ra.de}, ×{ra.suerte}`)
revisar("Los demás: su lugar y la suerte que les toca por su daño", rb and rc and rb.lugar == 2 and rc.lugar == 3 and rb.parte > rc.parte and cerca(rb.suerte, 0.75 + 0.25 * rb.parte * 3) and cerca(rc.suerte, 0.75 + 0.25 * rc.parte * 3) and cerca(ra.parte + rb.parte + rc.parte, 1), rb and rc and string.format("%.3f ×%.3f y %.3f ×%.3f", rb.parte, rb.suerte, rc.parte, rc.suerte))
revisar("El premio se sortea con la misma suerte que se anuncia", ra and rb and rc and sorteado[ana] == ra.suerte and sorteado[beto] == rb.suerte and sorteado[cata] == rc.suerte and sorteado[dani] == nil, `{sorteado[ana]}, {sorteado[beto]}, {sorteado[cata]}`)
revisar("Quien no llegó al mínimo no recibe nada", rondas[dani] == nil and #premios[dani] == 0 and J.estado(dani).partida.monedas == monedasDani and J.estado(dani).partida.vencidos.JefePiedra == nil and J.estado(dani).partida.esencias == 0 and objetos(dani) == objetosAntes[dani])
local cadaUno = true
for _, j in { ana, beto, cata } do
	local p = J.estado(j).partida
	cadaUno = cadaUno and p.vencidos.JefePiedra == 1 and (#premios[j] > 0 or objetos(j) > objetosAntes[j]) and p.monedas > 0
end
revisar("Cada quien recibe lo suyo", cadaUno, `{table.concat(premios[ana], " ")} / {table.concat(premios[beto], " ")} / {table.concat(premios[cata], " ")}`)
local ea, eb, ec = J.estado(ana).partida.esencias, J.estado(beto).partida.esencias, J.estado(cata).partida.esencias
revisar("El mejor recibe una esencia más", ea == 3 and eb == 2 and ec == 2, `{ea}, {eb}, {ec}`)
revisar("El anuncio del mejor", visto[ana]["🏆 ¡El mejor de la ronda!"] and contiene(visto[ana], "54% del daño · suerte ×2"))
revisar("El anuncio de los demás", visto[beto]["🎖️ 2.º de 3 en la ronda"] and contiene(visto[beto], "30% del daño · suerte ×0.98 · el mejor: Ana") and visto[cata]["🎖️ 3.º de 3 en la ronda"] and contiene(visto[cata], "15% del daño · suerte ×0.86 · el mejor: Ana"))
revisar("A quien no recibió nada no le sale anuncio", not contiene(visto[dani], "en la ronda"))

-- un veterano no les quita el premio a los nuevos
M.salir(cata) M.salir(dani)
J.estado(ana).partida.nivel = 40
table.clear(rondas)
alaArena({ ana, beto }, "JefeFaraon")
quitar(ana, "JefeFaraon", 1) quitar(beto, "JefeFaraon", 1)
M.avanzar(1)
quitar(beto, "JefeFaraon", math.floor(M.workspace.Enemigos.JefeFaraon:GetAttribute("VidaMax") * 0.2))
quitar(ana, "JefeFaraon", 1e9)
visto = leer({ ana, beto }, 16, function(v)
	return contiene(v[ana], "le sacas más de")
end)
ra, rb = rondas[ana], rondas[beto]
revisar("Con un sobrado, el mejor es quien más pegó de los demás", rb and rb.lugar == 1 and rb.suerte == 2 and rb.mejor == "Beto" and not rb.sobrado, rb and `{rb.lugar}, ×{rb.suerte}`)
revisar("El sobrado no pasa de ×1 y se le dice por qué", ra and ra.sobrado and ra.lugar == 2 and ra.suerte <= 1 and contiene(visto[ana], "le sacas más de 15 niveles: no sube"), ra and `×{ra.suerte}`)
revisar("…y sus premios se sortean así", ra and rb and sorteado[ana] == ra.suerte and sorteado[beto] == 2, `{sorteado[ana]}, {sorteado[beto]}`)
J.premioJefe = premioJefe

-- ===== 4. Lo que dan las runas puestas =====
local eva, fer = ana, beto -- siguen dentro: se les deja como recién llegados de nivel 30
local e, ef = J.estado(eva), J.estado(fer)
for _, x in { e, ef } do
	x.partida.nivel, x.partida.equipo, x.partida.puesto = 30, {}, { cabeza = "", hombros = "", espalda = "" }
	x.partida.runas, x.partida.ranuras, x.partida.mascota = {}, { "", "", "" }, "" -- sin mascota: ésa también suma (ver pruebas/mascotas)
	enServidor(function() J.cambiaronRunas(x) end)
end
teletransportar(fer, 0, 20)
local function poner(tiene, ...)
	local ranuras = { "", "", "" }
	for i, jefe in { ... } do ranuras[i] = jefe end
	e.partida.runas, e.partida.ranuras = tiene, ranuras
	enServidor(function() J.cambiaronRunas(e) end)
end
local function ir(j, x, z)
	teletransportar(j, x, z)
	M.avanzar(0.5)
end
local campo, roja = { 0, -100 }, { 0, 300 }
ir(eva, campo[1], campo[2])
poner({ JefePiedra = 5 }, "JefePiedra")
revisar("Vida: la Runa de Roca V da +20%", hum(eva).MaxHealth == 120 and atr(eva, "Ranura1") == "JefePiedra" and atr(eva, "Runa_JefePiedra") == 5, hum(eva).MaxHealth)
ir(eva, roja[1], roja[2])
revisar("…y en la zona roja, la mitad", e.enRoja and hum(eva).MaxHealth == 110, hum(eva).MaxHealth)
ir(eva, campo[1], campo[2])
poner({ JefePiedra = 5, JefeLeviatan = 5 }, "JefePiedra", "JefeLeviatan")
revisar("Dos runas suman", hum(eva).MaxHealth == 140, hum(eva).MaxHealth)
e.partida.nivel = 1
enServidor(function() J.cambiaronRunas(e) end)
revisar("Sólo cuentan las de lugares ya abiertos", hum(eva).MaxHealth == 120, hum(eva).MaxHealth)
e.partida.nivel = 30
poner({})
hum(eva).Health = hum(eva).MaxHealth * 0.5
poner({ JefePiedra = 5 }, "JefePiedra")
revisar("Cambiar de runa no cura: conservas la misma parte de tu vida", cerca(hum(eva).Health, 60), hum(eva).Health)

-- daño de arma y de poder
darReliquia(eva, "Espada", 1, 10)
darReliquia(eva, "Rayo", 1, 10)
ir(eva, campo[1], campo[2])
e.entidad.invulnerable = 1e9
local ultima = 0
local ejecutar = Combate.ejecutar
Combate.ejecutar = function(ent, f, i, r, fuerza, ...)
	if ent.jugador == eva then ultima = fuerza end
	return ejecutar(ent, f, i, r, fuerza, ...)
end
local function fuerzaDe(familia)
	ultima = 0
	e.energia, e.recargas, e.ultima = 200, {}, {}
	M.remoto(eva, "Usar", familia, 1, raiz(eva).Position + M.v3(0, 0, -5))
	M.avanzar(0.4)
	return ultima
end
local function fuerzas(tiene, ...)
	poner(tiene, ...)
	return fuerzaDe("Espada"), fuerzaDe("Rayo")
end
local arma0, poder0 = fuerzas({})
local function medir(nombre, arma, poder, tiene, ...)
	local a, p = fuerzas(tiene, ...)
	revisar(nombre, arma0 > 0 and poder0 > 0 and cerca(a / arma0, arma) and cerca(p / poder0, poder), string.format("arma ×%.3f, poder ×%.3f", a / arma0, p / poder0))
end
medir("Guerra V: +18% a todo el daño", 1.18, 1.18, { JefeGuerra = 5 }, "JefeGuerra")
medir("Filo V: +17% sólo con armas", 1.17, 1, { JefeAlba = 5 }, "JefeAlba")
medir("Dragón V: +28% con poderes y +16% con armas", 1.16, 1.28, { JefeDragon = 5 }, "JefeDragon")
medir("Se suman antes de multiplicar", 1.34, 1.46, { JefeDragon = 5, JefeGuerra = 5 }, "JefeDragon", "JefeGuerra")

-- energía
local function recupera(tiene, donde_, ...)
	poner(tiene, ...)
	ir(eva, donde_[1], donde_[2])
	e.energia = 0
	M.avanzar(3)
	return e.energia
end
local normal = recupera({}, campo)
local con = recupera({ JefeAutomata = 5 }, campo, "JefeAutomata")
local enRoja = recupera({ JefeAutomata = 5 }, roja, "JefeAutomata")
revisar("Engranaje V: recuperas 49% más energía, y la mitad en la zona roja", normal > 20 and cerca(con / normal, 1.49, 0.02) and cerca(enRoja / normal, 1.245, 0.02), string.format("%.1f → %.1f y %.1f", normal, con, enRoja))

-- defensa
local function golpe(a, b, base, fuerza)
	local d = 0
	local de = J.estado(b)
	hum(b).MaxHealth, hum(b).Health = 1e6, 1e6
	enServidor(function()
		de.entidad.invulnerable = 0
		d = Combate.golpear(if a then J.estado(a).entidad else nil, de.entidad, base, { rareza = 1, fuerza = fuerza or 1 })
	end)
	e.entidad.invulnerable, ef.entidad.invulnerable = 1e9, 1e9
	return d
end
local function recibe(tiene, donde_, amuleto, ...)
	poner(tiene, ...)
	ir(eva, donde_[1], donde_[2])
	e.entidad.escudo = if amuleto then M.tiempo() + 60 else 0
	local d = golpe(nil, eva, 10000)
	e.entidad.escudo = 0
	return d
end
local d1 = recibe({ JefeLeviatan = 5 }, campo, false, "JefeLeviatan")
local d2 = recibe({ JefeLeviatan = 5 }, roja, false, "JefeLeviatan")
local d3 = recibe({ JefeLeviatan = 5 }, campo, true, "JefeLeviatan")
local d4 = recibe({}, campo, true)
revisar("Abismo V: −18% de daño (la mitad en la zona roja) y con el amuleto, tope 40%", d1 == 8200 and d2 == 9100 and d3 == 6000 and d4 == 7000, `{d1}, {d2}, {d3}, {d4}`)

poner({ JefeLeviatan = 5 }, "JefeLeviatan")
ir(eva, campo[1], campo[2])
hum(eva).MaxHealth, hum(eva).Health = 1e6, 1e6
enServidor(function() e.entidad.invulnerable = 0 Combate.prender(e.entidad, 100, 1.5) end)
local quema = 0
for _ = 1, 30 do
	M.avanzar(0.1)
	if quema == 0 then quema = 1e6 - hum(eva).Health end
end
e.entidad.invulnerable = 1e9
revisar("La defensa también cuenta contra el fuego: de 100 por segundo llegan 82", quema == 82, quema)

-- entre jugadores, lo de la runa cuenta la mitad
ir(eva, roja[1], roja[2])
ir(fer, roja[1] + 5, roja[2])
poner({})
local sin = fuerzaDe("Espada")
poner({ JefeGuerra = 5 }, "JefeGuerra")
local conRuna = fuerzaDe("Espada")
local pvpSin, pvpCon = golpe(eva, fer, 100000, sin), golpe(eva, fer, 100000, conRuna)
local enteros = 100000 * Config.PvP.Dano
revisar("Entre jugadores el daño de la runa cuenta la mitad", cerca(conRuna / sin, 1.18) and cerca(pvpCon - pvpSin, enteros * (conRuna - sin) * 0.5, 2), `{pvpSin} → {pvpCon}`)
Combate.ejecutar = ejecutar

-- monedas
ir(fer, 0, 20)
ir(eva, campo[1], campo[2])
poner({ JefeFaraon = 5 }, "JefeFaraon")
local function ganadas(f)
	local m = e.partida.monedas
	f()
	M.avanzar(0.2)
	return e.partida.monedas - m
end
local enemigo = nil
for x in Combate.entidades do
	local suyo = Config.Enemigos[x.nombre] -- los muñecos del patio de práctica no están en la lista
	if suyo and x.posicion() and not suyo.jefe then enemigo = x break end
end
local porEnemigo = ganadas(function() enServidor(function() enemigo.quitarVida(1e9, e.entidad, "Espada") end) end)
revisar("Escarabajo V: +65% de monedas de los enemigos", porEnemigo == math.floor(Config.Enemigos[enemigo.nombre].monedas * 1.65 + 0.5), `{porEnemigo} por {Config.Enemigos[enemigo.nombre].monedas}`)
local vendido = 0 -- el cofre también puede dar algo repetido, que se vende solo (y ésas no suben)
M.lanzarEn(eva, function()
	M.servicios.ReplicatedStorage.Remotos.Botin.OnClientEvent:Connect(function(clave, repetida)
		local _, rareza = Botin.leer(clave)
		if repetida and rareza > 0 then vendido += Botin.Rarezas[rareza].venta end
	end)
end)
J.estado(eva).partida.secos = 100 -- que traiga reliquia: sin ella (o repetida) paga el doble
local porCofre = ganadas(function() abrirCofre(eva, "comun1") end) - vendido
revisar("…y de los cofres", porCofre == math.floor(Config.Cofres.Comun.monedas * (if vendido > 0 then 2 else 1) * 1.65 + 0.5), porCofre)
M.lanzarEn("servidor", function() J.darObjeto(eva, "Lanza", 1, "prueba") end)
local porVenta = ganadas(function() enServidor(function() J.darObjeto(eva, "Lanza", 1, "prueba") end) end)
revisar("…pero no de lo que vendes por repetido", porVenta == Botin.Rarezas[1].venta, porVenta)
revisar("Su suerte multiplica la del botín", cerca(J.suerte(eva), 1.12) and cerca(J.suerte(eva, 2), 2.24) and cerca(atr(eva, "SuerteRunas"), 0.12))

-- renacer
local function fulminar(a)
	local d = 0
	local ent = e.entidad
	ent.invulnerable = 0
	enServidor(function() d = Combate.golpear(if a then J.estado(a).entidad else nil, ent, 1e7, { rareza = 1, fuerza = 1 }) end)
	M.avanzar(0.1)
	return d
end
local function revivir()
	M.avanzar(Config.Jugador.Reaparece + 1.5)
	e.partida.nivel = 30
end
poner({ JefeFenix = 5 }, "JefeFenix")
ir(eva, campo[1], campo[2])
e.renace = 0
hum(eva).Health = hum(eva).MaxHealth
fulminar()
revisar("Ceniza V: en vez de caer, renaces con 55% de tu vida y un momento invulnerable", vivo(eva) and not e.muerto and cerca(hum(eva).Health / hum(eva).MaxHealth, 0.55, 0.001) and cerca(e.entidad.invulnerable - M.tiempo(), 2.4, 0.2) and cerca(e.renace - M.tiempo(), 300, 0.2), `{hum(eva).Health} de {hum(eva).MaxHealth}`)
local d = 0
enServidor(function() d = Combate.golpear(nil, e.entidad, 1e7, { rareza = 1, fuerza = 1 }) end)
revisar("…y mientras tanto no te pueden pegar", d == 0 and vivo(eva))
M.avanzar(3)
fulminar()
revisar("Antes de 5 minutos ya no te salva", not vivo(eva) and e.muerto)
revivir()
ir(eva, campo[1], campo[2])
e.renace = 0 -- pasaron los 5 minutos
enServidor(function() e.entidad.invulnerable = 0 Combate.prender(e.entidad, 1e7, 3) end)
M.avanzar(1.5)
revisar("También te salva del fuego", vivo(eva) and e.renace > M.tiempo() and cerca(hum(eva).Health / hum(eva).MaxHealth, 0.55, 0.1), `{hum(eva).Health}`)
M.avanzar(3)
e.renace = 0
ir(eva, roja[1], roja[2])
ir(fer, roja[1] + 5, roja[2])
fulminar(fer)
revisar("Contra otro jugador nunca", not vivo(eva) and e.renace == 0)
revivir()
ir(fer, 0, 20)
ir(eva, roja[1], roja[2])
e.renace = 0
fulminar()
revisar("Ni expuesto en la zona roja", not vivo(eva) and e.renace == 0)
revivir()

-- ===== 5. El remoto con basura =====
e.partida.nivel, e.partida.runas, e.partida.ranuras = 1, { JefePiedra = 1, JefeFaraon = 1 }, { "", "", "" }
local function manda(ranura, jefe)
	M.remoto(eva, "Runa", ranura, jefe)
	M.avanzar(0.3)
end
local function puestas() return table.concat(e.partida.ranuras, ",") end
for _, x in {
	{ 0 / 0, "JefePiedra" }, { math.huge, "JefePiedra" }, { -math.huge, "JefePiedra" }, { 0, "JefePiedra" }, { 4, "JefePiedra" }, { -1, "JefePiedra" },
	{ 1.5, "JefePiedra" }, { "1", "JefePiedra" }, { {}, "JefePiedra" }, { nil, "JefePiedra" }, { 1, {} }, { 1, 5 }, { 1, nil }, { 1, 0 / 0 },
	{ 1, "JefeDios" }, { 1, "Nada" }, { 2, "JefePiedra" }, { 3, "JefePiedra" },
} do
	manda(x[1], x[2])
end
revisar("La basura no pone nada (NaN, infinito, 0, 4, 1.5, texto, tabla, runa ajena, lugar cerrado)", puestas() == ",," and #M.errores == 0, puestas())
M.remoto(eva, "Runa", 1, "JefePiedra")
M.remoto(eva, "Runa", 1, "JefeFaraon")
M.avanzar(0.3)
revisar("Lo bueno sí entra, y dos seguidos sin respirar no", puestas() == "JefePiedra,,", puestas())
e.partida.nivel = 15
manda(2, "JefePiedra")
revisar("La misma runa no va en dos lugares: se muda", puestas() == ",JefePiedra,", puestas())
manda(1, "JefePiedra") manda(2, "JefeFaraon")
revisar("Al nivel 15 se abre el segundo", puestas() == "JefePiedra,JefeFaraon,", puestas())
manda(1, "JefeFaraon")
revisar("Con los dos ocupados cambian de lugar, en un solo pedido: ninguna se pierde", puestas() == "JefeFaraon,JefePiedra,", puestas())
manda(2, "JefeFaraon")
manda(1, "")
revisar("Con \"\" se quita", puestas() == ",JefeFaraon," and atr(eva, "Ranura1") == "" and atr(eva, "Ranura2") == "JefeFaraon", puestas())

ir(eva, roja[1], roja[2])
ir(fer, roja[1] + 5, roja[2])
local quejas = 0
M.lanzarEn(eva, function()
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t)
		if t == "No puedes cambiar de runa peleando con otro jugador" then quejas += 1 end
	end)
end)
golpe(eva, fer, 10)
manda(1, "JefePiedra")
manda(2, "")
revisar("Peleando con otro jugador no se cambia de runa", puestas() == ",JefeFaraon," and quejas == 2, `{puestas()} · {quejas}`)
M.avanzar(Config.PvP.EnCombate)
manda(1, "JefePiedra")
revisar("…y al acabar la pelea, sí", puestas() == "JefePiedra,JefeFaraon,", puestas())

-- ===== 6. De I a V, guardado y partidas viejas =====
local gus, g = fer, ef
ir(gus, 0, 20)
g.partida.nivel, g.partida.runas, g.partida.ranuras, g.partida.faltas = 1, {}, { "", "", "" }, {}
local oidos, tarjetas = {}, 0
M.lanzarEn(eva, function()
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t)
		if string.find(t, "consiguió", 1, true) then table.insert(oidos, t) end
	end)
end)
M.lanzarEn(gus, function()
	M.servicios.ReplicatedStorage.Remotos.Botin.OnClientEvent:Connect(function(clave)
		if string.find(clave, "^runa|") then tarjetas += 1 end
	end)
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t)
		if string.find(t, "consiguió", 1, true) then table.insert(oidos, "a sí mismo: " .. t) end
	end)
end)
local niveles = {}
for _ = 1, 6 do
	enServidor(function() J.darRuna(gus, "JefePiedra") end)
	table.insert(niveles, g.partida.runas.JefePiedra)
end
visto = leer({ gus }, 10, function(v)
	return v[gus]["🪨 Runa de Roca I"]
end)
revisar("Repetida sube un nivel, de I a V, y ahí se queda", table.concat(niveles) == "123455" and tarjetas == 5, table.concat(niveles))
revisar("Sale su tarjeta grande", visto[gus]["🪨 Runa de Roca I"] and contiene(visto[gus], "+10% de vida"))
revisar("A los demás se les avisa, y sólo la primera vez", #oidos == 1 and oidos[1] == "🪨 Beto consiguió la Runa de Roca", table.concat(oidos, " / "))
M.salir(eva)
revisar("En V ya no entra al sorteo", Botin.tiradas("JefePiedra", 2, 0, 50, 5, false).runa == 0)
enServidor(function() for _ = 1, 30 do J.premioJefe(gus, "JefePiedra") end end)
revisar("…ni sale del jefe", tarjetas == 5 and (g.partida.faltas.JefePiedra or 0) == 0)
g.partida.runas, g.partida.faltas = {}, {}
local victorias, faltas = 0, 0
while not g.partida.runas.JefePiedra and victorias < 40 do
	victorias += 1
	enServidor(function() J.premioJefe(gus, "JefePiedra") end)
	if not g.partida.runas.JefePiedra then faltas = g.partida.faltas.JefePiedra end
end
revisar("Cada vez que no sale sube la probabilidad, y al salir se reinicia", g.partida.runas.JefePiedra == 1 and faltas == victorias - 1 and g.partida.faltas.JefePiedra == 0 and victorias <= 20, `salió en la {victorias}.ª`)

g.partida.nivel, g.partida.equipo, g.partida.puesto = 30, {}, { cabeza = "", hombros = "", espalda = "" }
g.partida.runas, g.partida.ranuras, g.partida.faltas = { JefePiedra = 3, JefeGuerra = 2 }, { "JefeGuerra", "", "JefePiedra" }, { JefeFaraon = 4 }
local id = gus.UserId
M.salir(gus) M.avanzar(2)
gus = meter("Beto", id)
M.avanzar(3)
g = J.estado(gus)
revisar("Al volver están tus runas, sus lugares y tus victorias sin sacarla", g.partida.runas.JefePiedra == 3 and g.partida.runas.JefeGuerra == 2 and table.concat(g.partida.ranuras, ",") == "JefeGuerra,,JefePiedra" and g.partida.faltas.JefeFaraon == 4 and atr(gus, "FaltasJefeFaraon") == 4 and hum(gus).MaxHealth == 115, hum(gus).MaxHealth)
M.salir(gus)
M.almacen.Reliquias_v1.User_31 = { datos = { monedas = 50, nivel = 4 } }
local viejo = meter("Hugo", 31)
M.avanzar(3)
local v = J.estado(viejo).partida
revisar("Una partida vieja sin runas sigue sirviendo", vivo(viejo) and v.monedas == 50 and next(v.runas) == nil and table.concat(v.ranuras, ",") == ",," and atr(viejo, "Ranura3") == "")
local r = Datos.normalizar({ nivel = 1, runas = { JefePiedra = 99, Nada = 3, JefeFaraon = "x", JefeGuerra = 2 }, ranuras = { "Nada", "JefeGuerra", "JefeGuerra" }, faltas = { JefePiedra = -5, JefeFaraon = 1e9, JefeGuerra = 0 / 0 } })
revisar("La basura guardada se repara", r.runas.JefePiedra == 5 and r.runas.JefeGuerra == 2 and r.runas.JefeFaraon == nil and r.runas.Nada == nil and table.concat(r.ranuras, ",") == ",," and r.faltas.JefePiedra == 0 and r.faltas.JefeFaraon == 1000 and r.faltas.JefeGuerra == 0 and #M.errores == 0)

-- ===== 7. El menú =====
local function botonCon(j, ...)
	for _, x in j.PlayerGui:GetDescendants() do
		if x.d.clase == "TextButton" then
			local todos_ = true
			for _, t in { ... } do
				local esta = false
				for _, y in x:GetChildren() do
					esta = esta or (y.d.clase == "TextLabel" and string.find(y.Text, t, 1, true) ~= nil)
				end
				todos_ = todos_ and esta
			end
			if todos_ then return x end
		end
	end
	return nil
end
-- un texto y, en la misma caja (no hace falta que sea botón), otro
local function botonCon2(j, a, b)
	for _, x in j.PlayerGui.Menu:GetDescendants() do
		if x.d.clase == "TextLabel" and x.Text == a then
			for _, y in x.Parent:GetChildren() do
				if y ~= x and y.d.clase == "TextLabel" and y.Text == b then return true end
			end
		end
	end
	return false
end
local function apretar(j, ...)
	local b = botonCon(j, ...)
	if not b then
		revisar("Existe el botón " .. table.concat({ ... }, " + "), false)
		return
	end
	M.lanzarEn(j, function() b.Activated:Fire() end)
	M.avanzar(0.4)
end
local function hay(j, t)
	for _, x in j.PlayerGui:GetDescendants() do
		if x.d.clase == "TextLabel" and string.find(x.Text, t, 1, true) then return true end
	end
	return false
end
local hugo, h = viejo, J.estado(viejo)
h.partida.nivel, h.partida.runas, h.partida.faltas = 1, { JefePiedra = 1, JefeFaraon = 2 }, { JefePiedra = 2 }
enServidor(function() J.cambiaronRunas(h) end)
-- El menú nuevo: en Héroe están los 3 lugares (tocas uno y eliges su runa); en Jefes, la ficha de cada runa con sus %.
local function ir(...) for _, n in { ... } do if not M.tocarNombre(hugo, n) then revisar("Existe el botón " .. n, false) end M.avanzar(0.4) end end
M.pulsar(hugo, "Menu") M.avanzar(0.3) ir("Heroe")
local function abre(n) M.tocarNombre(hugo, "Casilla_runa" .. n) M.avanzar(0.4) return hay(hugo, "Se abre en nivel " .. Config.RanurasRuna[n]) end
revisar("Héroe: los 3 lugares, y los cerrados dicen a qué nivel se abren", hugo.PlayerGui.Menu:FindFirstChild("Casilla_runa1", true) and hay(hugo, "Nivel 15") and hay(hugo, "Nivel 30") and abre(2) and abre(3))
ir("Jefes", "Tarjeta_JefePiedra")
revisar("La ficha dice qué hace, qué hará y tu % de ahora", hay(hugo, "Ahora: +10% de vida") and hay(hugo, "Al subir a II: +12.5% de vida") and hay(hugo, "Cae 20% por victoria · si no sale, sube 4%") and botonCon2(hugo, "Runa de Roca I", "28%"))
ir("Tarjeta_JefeGuerra")
local conElla = hay(hugo, "Con ella: +10% de daño")
ir("Heroe", "Casilla_runa1")
revisar("La que no tienes dice quién la suelta", conElla and botonCon(hugo, "Runa de Guerra", "La suelta: " .. Config.Enemigos.JefeGuerra.nombre) ~= nil)
apretar(hugo, "Runa de Roca I", "+10% de vida")
revisar("Tocar la runa la pone en ese lugar", atr(hugo, "Ranura1") == "JefePiedra" and hum(hugo).MaxHealth == 110, atr(hugo, "Ranura1"))
apretar(hugo, "Runa de Roca I", "Puesta · toca para quitarla")
revisar("Tocarla otra vez la quita", atr(hugo, "Ranura1") == "" and hum(hugo).MaxHealth == 100)
apretar(hugo, "Runa de Roca I", "+10% de vida")
apretar(hugo, "Runa del Escarabajo II", "de monedas")
revisar("Sin lugar libre, sustituye a la que estaba", atr(hugo, "Ranura1") == "JefeFaraon" and atr(hugo, "Ranura2") == "", atr(hugo, "Ranura1"))
ir("Jefes", "Tarjeta_JefePiedra")
revisar("El % ya cuenta la suerte de tus runas", botonCon2(hugo, "Runa de Roca I", "29.7%"))
ir("Heroe", "Casilla_runa1")
apretar(hugo, "Runa del Escarabajo II", "Puesta · toca para quitarla")
revisar("Tocar la que está puesta la quita", atr(hugo, "Ranura1") == "")
h.partida.nivel = 30
enServidor(function() J.cambiaronRunas(h) end)
M.avanzar(0.4)
apretar(hugo, "Runa de Roca I", "+10% de vida")
ir("Volver", "Casilla_runa2")
apretar(hugo, "Runa del Escarabajo II", "de monedas")
revisar("Con más lugares, cada una en el suyo", atr(hugo, "Ranura1") == "JefePiedra" and atr(hugo, "Ranura2") == "JefeFaraon")
apretar(hugo, "Runa de Roca I", "En el lugar 1")
M.avanzar(0.6)
revisar("Una runa puesta en otro lugar cambia con la que estaba: ni se duplica ni se pierde", atr(hugo, "Ranura1") == "JefeFaraon" and atr(hugo, "Ranura2") == "JefePiedra", atr(hugo, "Ranura1") .. "/" .. atr(hugo, "Ranura2"))
apretar(hugo, "Runa del Escarabajo II", "En el lugar 1") M.avanzar(0.6)
ir("Volver", "Casilla_runa3")
apretar(hugo, "Runa de Guerra", "La suelta:")
revisar("La que no tienes no se puede poner", atr(hugo, "Ranura3") == "" and atr(hugo, "Ranura1") == "JefePiedra" and atr(hugo, "Ranura2") == "JefeFaraon", atr(hugo, "Ranura1") .. "/" .. atr(hugo, "Ranura2"))
ir("Jefes", "Tarjeta_JefePiedra")
local function pct(p) return string.format("%.3g%%", p) end
local reales = Botin.reales(Botin.tiradas("JefePiedra", 1.06, 0, 2, 1, true))
-- cada premio es una casilla: su dibujo, su nombre y su %
local function casilla(nombre, cuanto)
	for _, x in hugo.PlayerGui:GetDescendants() do
		if x.d.clase == "TextLabel" and x.Text == nombre then
			for _, y in x.Parent:GetChildren() do
				if y ~= x and y.d.clase == "TextLabel" and y.Text == cuanto then return true end
			end
		end
	end
	return false
end
local suPoder = M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[Config.Enemigos.JefePiedra.jefe.poder].nombre
local cajas = casilla("Runa de Roca I", pct(reales.runa)) and casilla(suPoder, pct(reales.poder)) and casilla("Una reliquia", pct(reales.reliquia)) and casilla("Una pieza de equipo", pct(reales.equipo)) and casilla("Un objeto", pct(reales.objeto))
ir("Ayuda")
revisar("Jefes: una ficha por jefe con los mismos números que sortean, ya con tu suerte", cajas and hay(hugo, "ya cuentan la suerte de tus runas (×1.06)"), `{pct(reales.runa)} {pct(reales.poder)} {pct(reales.reliquia)} {pct(reales.equipo)} {pct(reales.objeto)}`)
revisar("…y las reglas del grupo, el tope y el nivel de más", hay(hugo, "suerte ×2") and hay(hugo, "×0.75") and hay(hugo, "a lo más 2 por victoria") and hay(hugo, "más de 15 niveles"))
ir("CerrarAyuda")
h.partida.intentos.JefePiedra, h.partida.faltas.JefePiedra = 9, 8
enServidor(function() J.cambiaronRunas(h) end)
M.avanzar(0.4)
local pieza = pct(Botin.reales(Botin.tiradas("JefePiedra", 1.06, 9, 8, 1, true)).equipo)
revisar("Jefes: el % de la pieza es el de hoy (con tu suerte y el tope), no el fijo", pieza ~= pct(Config.ProbabilidadEquipo) and casilla("Una pieza de equipo", pieza) and not hay(hugo, `{Config.ProbabilidadEquipo}% por victoria`), pieza)
ir("Guia")
revisar("La Guía explica las runas y la pelea en grupo", hay(hugo, "Runas y jefes") and hay(hugo, "Cada jefe suelta su runa") and hay(hugo, "mejor de la ronda"))

-- ===== 8. De punta a punta: lo que entrega el servidor sale con tu suerte y con los % del menú =====
local darRuna, darObjeto, darEquipo, darConsumible, darEsencias, mision = J.darRuna, J.darObjeto, J.darEquipo, J.darConsumible, J.darEsencias, J.mision
local propio = Config.Enemigos.JefeGuerra.jefe.poder
local salio = {}
J.darRuna = function() salio.runa = true end
J.darObjeto = function(_, familia, rareza) salio[if familia == propio then "poder" else "reliquia"] = rareza end
J.darEquipo = function() salio.equipo = true end
J.darConsumible = function() salio.objeto = true end
J.darEsencias = function() end
J.mision = function() end
-- Cuántas desviaciones típicas se aleja un % visto en `n` casos del que se esperaba.
local function desvio(visto_, esperado, n)
	return math.abs(visto_ - esperado) / math.max(math.sqrt(esperado * (100 - esperado) / n), 1e-9)
end
local VECES = 6000
for _, c in { { merito = 0.75, intentos = 0, faltas = 0, nivel = 0 }, { merito = 2, intentos = 4, faltas = 5, nivel = 5 } } do
	local suerte = c.merito * (1 + Runas.valor("JefeFaraon", c.nivel, "suerte") / 100)
	local cuenta = { runa = 0, poder = 0, equipo = 0, reliquia = 0, objeto = 0 }
	local rarezas = { poder = table.create(#Botin.Rarezas, 0), reliquia = table.create(#Botin.Rarezas, 0) }
	enServidor(function()
		for _ = 1, VECES do
			local p = Datos.nueva()
			p.intentos.JefeGuerra, p.faltas.JefeGuerra = c.intentos, c.faltas
			if c.nivel > 0 then p.runas.JefeFaraon, p.ranuras[1] = c.nivel, "JefeFaraon" end
			h.partida = p
			table.clear(salio)
			J.premioJefe(hugo, "JefeGuerra", c.merito)
			for que, valor in salio do
				cuenta[que] += 1
				if rarezas[que] then rarezas[que][valor] += 1 end
			end
		end
	end)
	local peorPremio, peorRareza = 0, 0
	for que, p in Botin.reales(Botin.tiradas("JefeGuerra", suerte, c.intentos, c.faltas, 0, true)) do
		peorPremio = math.max(peorPremio, desvio(cuenta[que] / VECES * 100, p, VECES))
	end
	for _, que in { "poder", "reliquia" } do
		for i, p in Botin.conSuerte("JefeGuerra", suerte) do
			peorRareza = math.max(peorRareza, desvio(rarezas[que][i] / cuenta[que] * 100, p, cuenta[que]))
		end
	end
	revisar(`El jefe entrega cada premio con el % del menú (suerte ×{suerte})`, peorPremio < 4.5, string.format("%.1f desviaciones", peorPremio))
	revisar(`…y la rareza de su poder y de la reliquia sale con esa suerte (×{suerte})`, peorRareza < 4.5, string.format("%.1f desviaciones", peorRareza))
end
-- los cofres sortean la rareza con la suerte de tus runas
local sortear, usada = Botin.sortear, nil
Botin.sortear = function(tabla, a, suerte)
	usada = suerte
	return sortear(tabla, a, suerte)
end
enServidor(function() J.sortear(hugo, "Infernal", "prueba") end)
Botin.sortear = sortear
revisar("Los cofres sortean con la suerte de tus runas", cerca(usada or 0, 1.12), usada)
J.darRuna, J.darObjeto, J.darEquipo, J.darConsumible, J.darEsencias = darRuna, darObjeto, darEquipo, darConsumible, darEsencias

-- con los objetos al tope, el objeto seguro se paga en monedas
local repartir = Botin.repartir
Botin.repartir = function() return { objeto = true } end
h.partida = Datos.nueva()
for _, id in Config.OrdenObjetos do h.partida.consumibles[id] = Config.TopeObjetos end
local lleno_ = nil
M.lanzarEn(hugo, function()
	M.servicios.ReplicatedStorage.Remotos.Aviso.OnClientEvent:Connect(function(t)
		if string.find(t, "Ya no te caben objetos", 1, true) then lleno_ = t end
	end)
end)
local monedas = h.partida.monedas
enServidor(function() J.premioJefe(hugo, "JefeGuerra") end)
M.avanzar(0.3)
local paga = h.partida.monedas - monedas
local esPrecio = false
for _, id in Config.OrdenObjetos do esPrecio = esPrecio or paga == Config.Objetos[id].precio end
revisar("Con los objetos al tope no te quedas sin nada: su precio en monedas, y se avisa", esPrecio and lleno_ == `🎒 Ya no te caben objetos: +{paga} monedas` and atr(hugo, "Monedas") == h.partida.monedas, `{paga} · {lleno_}`)
Botin.repartir, J.mision = repartir, mision

revisar("Nadie vio un error", #M.errores == 0)
fin()
