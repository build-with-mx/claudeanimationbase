-- Quien hizo el juego le presta nivel a alguien de su partida: sirve para jugar juntos, no cambia nada de lo suyo y no aplasta a nadie.
-- PARTES: parte=reglas | parte=pelea | parte=premio | parte=sale | parte=exclusivo | parte=hoja | parte=hoja,letra=9,idioma=en | parte=hoja,letra=9,idioma=pt
local parte = M.datos.parte or "reglas"
if M.datos.letra then M.letra = tonumber(M.datos.letra) end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local C = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
M.almacen.Reliquias_v1 = M.almacen.Reliquias_v1 or {}
local function guarda(id, datos) M.almacen.Reliquias_v1["User_" .. id] = { datos = datos, version = 85 } end
local function dueno(prueba)
	guarda(M.DUENO, { version = 8, nivel = 7, monedas = 50, mision = 10, prueba = prueba, novedades = 99, vencidos = { JefePiedra = 1 } })
	local j = M.entrar("Duena", M.DUENO) robot(j)
	return j
end
local SUYA = { version = 8, nivel = 3, exp = 40, monedas = 321, esencias = 2, mision = 9, avance = 0, victorias = 1, novedades = 99,
	atributos = { Vida = 3, Arma = 2 }, reliquias = { Espada = 2, Lanza = 1, Hielo = 1 }, arma = "Lanza", poder = "Hielo",
	experiencia = { Lanza = Config.expHasta(4) }, consumibles = { PocionVida = 2 }, cofres = { CofreElegido = M.HORA0 + 600 }, ajustes = { meme = "sorpresa", musica = false } }
local function entra(nombre, id, datos)
	if datos then guarda(id, datos) end
	local j = M.entrar(nombre, id) robot(j)
	return j
end
local function p(j) return J.estado(j).partida end
local dichos = {}
local function oye(j)
	dichos[j] = {}
	M.lanzarEn(j, function() M.modulo("ReplicatedStorage/Compartido/Remotos").Aviso.OnClientEvent:Connect(function(t) table.insert(dichos[j], t) end) end)
end
local function dijo(j, t) for _, x in dichos[j] do if string.find(x, t, 1, true) then return true end end return false end
local function callar() for _, t in dichos do table.clear(t) end end
local function texto(v) -- todo lo que hay en una tabla, siempre en el mismo orden
	if type(v) ~= "table" then return tostring(v) end
	local r = {}
	for k, x in v do -- lo que está en cero o vacío da igual que no esté
		local t = texto(x)
		if t ~= "0" and t ~= "" and t ~= "false" and t ~= "{}" then table.insert(r, `{k}={t}`) end
	end
	table.sort(r)
	return "{" .. table.concat(r, " ") .. "}"
end
local function presta(d, a, n) M.remoto(d, "Probar", "prestar", a.UserId, n) M.avanzar(1.2) end
local function vida(j) return hum(j).MaxHealth end

if parte == "reglas" then
	local d = dueno("no")
	local a, b = entra("Ana", 71, SUYA), entra("Beto", 72)
	M.avanzar(5)
	for _, j in { d, a, b } do oye(j) end
	local antes = texto(p(a))
	-- sólo quien hizo el juego
	M.remoto(b, "Probar", "prestar", a.UserId, 50) M.avanzar(1)
	M.remoto(b, "Probar", "prestar", b.UserId, 50) M.avanzar(1)
	revisar("Nadie más puede prestar nivel", p(a).nivel == 3 and atr(a, "Prestado") == nil and p(b).nivel == 1 and texto(p(a)) == antes)
	for _, x in { { 0 / 0, 25 }, { "71", 25 }, { a.UserId, 99 }, { a.UserId, 0 / 0 }, { a.UserId, "25" }, { 12345, 25 }, { M.DUENO, 25 }, {} } do
		M.remoto(d, "Probar", "prestar", x[1], x[2]) M.avanzar(0.15)
	end
	revisar("Un pedido sin sentido no hace nada", p(a).nivel == 3 and p(d).nivel == 7 and p(d).prueba == "no" and #M.errores == 0, M.errores[1])
	local poca = vida(a)
	presta(d, a, 25)
	local x = p(a)
	revisar("Le presta nivel 25: así lo ve y así lo ven", x.nivel == 25 and atr(a, "Nivel") == 25 and atr(a, "Prestado") == 25 and x.prueba == "prestado")
	local sumados = 0
	for _, n in Config.Atributos do sumados += x.atributos[n] end
	revisar("…con sus puntos ya repartidos", sumados == 72 and x.puntos == 0 and vida(a) > poca + 80, `{sumados} · vida {poca} → {vida(a)}`)
	revisar("…con su arma y su poder de siempre, ya crecidos", x.arma == "Lanza" and x.poder == "Hielo" and x.reliquias.Lanza == 5 and x.reliquias.Hielo == 5 and x.abiertos.Lanza == 4 and x.abiertos.Hielo == 4
		and table.concat(x.reworks.Lanza) == "1111" and x.reliquias.Espada == 2, `{x.reliquias.Lanza} {x.abiertos.Lanza} {table.concat(x.reworks.Lanza)}`)
	revisar("…con lo de los jefes de por ahí", x.puesto.cabeza == "JefeFenix" and x.puesto.espalda == "JefeFenix" and x.ranuras[1] == "JefeFenix" and x.ranuras[2] == "JefeGuerra" and x.ranuras[3] == ""
		and x.vencidos.JefeFenix == 1 and (x.vencidos.JefeLeviatan or 0) == 0 and x.equipo["cabeza|JefeLeviatan"] == nil, `{x.puesto.cabeza} {table.concat(x.ranuras, " ")}`)
	revisar("…y pociones", x.consumibles.PocionVida == 10 and x.consumibles.PocionEnergia == 10)
	revisar("Su misión es la que sigue a ese nivel, no la de aprender", Config.Misiones[x.mision].id == "leviatan", Config.Misiones[x.mision].id)
	revisar("A los dos se les dice qué pasó", dijo(a, "Duena te prestó nivel 25") and dijo(a, "regresas a tu partida, tal como estaba") and dijo(d, "Ana ya trae nivel 25"), table.concat(dichos[a], " | "))
	revisar("Quien prestó no cambia en nada", p(d).nivel == 7 and p(d).prueba == "no" and p(d).monedas == 50)
	revisar("Su partida de verdad espera aparte", texto(x.antes) == antes, `{antes} ≠ {texto(x.antes)}`)
	-- con nivel prestado no tiene las ayudas de quien hizo el juego
	for _, que in { "todo", "nivel", "monedas", "equipo", "cero", "volver", "inmortal", "ir" } do M.remoto(a, "Probar", que, "JefeDios") M.avanzar(0.15) end
	revisar("Con nivel prestado no puede usar las demás ayudas", p(a).nivel == 25 and p(a).monedas == 321 and atr(a, "Inmortal") == nil and Config.dentro(Config.Pueblo, raiz(a).Position))
	-- gana cosas, se lo cambian por el máximo, y todo se queda atrás
	M.lanzarEn("servidor", function() J.darMonedas(a, 500) J.darExp(a, 900) J.premioJefe(a, "JefePiedra") end) M.avanzar(1)
	callar()
	presta(d, a, 50)
	x = p(a)
	revisar("Se le puede cambiar por el máximo", x.nivel == 50 and atr(a, "Prestado") == 50 and x.reliquias.Lanza == Botin.FINAL and x.atributos.Vida == Config.TopeAtributo and (x.vencidos.JefeDios or 0) > 0 and texto(x.antes) == antes)
	revisar("…y puede cruzar la puerta del último jefe", Config.sello(a, "JefeDragon") and Config.sello(a, "JefeAlba"))
	-- lo que compre con Robux va a su partida de verdad
	local v = M.modulo("ReplicatedStorage/Compartido/Ventas")
	M.lanzarEn("servidor", function() M.servicios.ReplicatedStorage.Ventas:SetAttribute("Monedas1", 801) end)
	M.precios[801] = 49
	M.cobrar(a, 801) M.avanzar(2)
	revisar("Lo que compre con Robux es suyo: va a su partida de verdad", p(a).antes.monedas == 321 + v.Todas.Monedas1.monedas and p(a).antes.compradas == v.Todas.Monedas1.monedas, `{p(a).antes.monedas}`)
	antes = texto(p(a).antes)
	callar()
	M.remoto(a, "Probar", "devolver") M.avanzar(1.5)
	revisar("Lo devuelve cuando quiere y queda tal como estaba", texto(p(a)) == antes and p(a).antes == nil and atr(a, "Prestado") == nil and atr(a, "Nivel") == 3 and dijo(a, "De vuelta en tu partida"), texto(p(a)))
	revisar("…también su vida, su arma y sus cofres", vida(a) == poca and p(a).arma == "Lanza" and atr(a, "Cofre_CofreElegido") == M.HORA0 + 600 and vivo(a), `{poca} {vida(a)}`)
	M.remoto(a, "Probar", "devolver") M.avanzar(0.5)
	revisar("Pedirlo otra vez no hace nada", texto(p(a)) == antes and #M.errores == 0, M.errores[1])
	-- quitárselo
	presta(d, a, 10)
	revisar("Nivel 10 también", p(a).nivel == 10 and p(a).reliquias.Lanza == 3 and p(a).abiertos.Lanza == 4 and p(a).puesto.cabeza == "JefeAlba" and p(a).ranuras[1] == "JefeAlba" and p(a).puntos == 0)
	callar()
	M.remoto(d, "Probar", "quitar", a.UserId) M.avanzar(1.5)
	revisar("Quien prestó también lo puede quitar", texto(p(a)) == antes and dijo(d, "Ana regresó a su partida"))
	M.remoto(d, "Probar", "quitar", b.UserId) M.avanzar(0.5)
	revisar("Quitarle a quien no trae no hace nada", p(b).nivel == 1 and p(b).prueba == "")
	p(b).nivel = 12
	callar()
	presta(d, b, 10)
	revisar("A quien ya pasó ese nivel no se lo baja", p(b).nivel == 12 and atr(b, "Prestado") == nil and dijo(d, "Beto ya es nivel 12"), table.concat(dichos[d], " | "))
	-- la dueña, que además está probando con todo, también puede
	M.remoto(d, "Probar", "todo") M.avanzar(3)
	presta(d, b, 25)
	revisar("Mientras prueba con todo al máximo también presta", p(b).nivel == 25 and p(d).prueba == "todo" and p(d).nivel == 50)
elseif parte == "pelea" then
	for _, x in Config.Enemigos do x.alerta = 0 end -- los del campamento de al lado, que no se metan
	local d = dueno("todo")
	local a, b, c = entra("Ana", 71, SUYA), entra("Beto", 72), entra("Cata", 73)
	M.avanzar(6)
	for _, j in { a, b, c, d } do oye(j) end
	presta(d, a, 50)
	M.avanzar(5)
	for i, j in { a, b, c, d } do teletransportar(j, -40 + i * 6, 175) end
	M.avanzar(3)
	local function pega(x, y) -- ¿le bajó vida?
		local ex, ey = J.estado(x), J.estado(y)
		ey.entidad.invulnerable = 0
		hum(y).Health = hum(y).MaxHealth
		local v = hum(y).Health
		M.lanzarEn("servidor", function() C.golpear(ex.entidad, ey.entidad, 40, { familia = "Lanza", rareza = 1, fuerza = 1, rework = 0 }) end)
		M.avanzar(0.3)
		return hum(y).Health < v - 1
	end
	revisar("(dos normales sí se pegan ahí)", pega(b, c) and pega(c, b))
	callar()
	revisar("Con nivel prestado no le pega a quien no lo tiene", not pega(a, b) and not pega(a, c))
	revisar("…ni le pueden pegar", not pega(b, a) and not pega(c, a))
	M.avanzar(7)
	revisar("Con quien se lo prestó sí puede", pega(a, d) and pega(d, a))
	M.avanzar(Config.PvP.EnCombate) -- (en plena pelea no se presta: ver «premio»)
	presta(d, b, 25) M.avanzar(5)
	teletransportar(a, -34, 175) teletransportar(b, -28, 175) M.avanzar(3)
	revisar("Entre dos con nivel prestado también", pega(a, b) and pega(b, a))
	-- si lo vencen no pierde monedas de verdad ni cuenta como victoria
	local victorias, antes = p(d).victorias, texto(p(a).antes)
	M.lanzarEn("servidor", function() J.estado(a).entidad.invulnerable = 0 J.estado(a).entidad.quitarVida(1e6, J.estado(d).entidad, "Espada") end)
	M.avanzar(7)
	revisar("Caer con nivel prestado no le quita nada suyo", texto(p(a).antes) == antes and p(d).victorias == victorias and vivo(a))
	-- juntos contra un jefe
	local e = J.estado(b)
	revisar("(el prestado sigue ahí después de caer)", p(a).nivel == 50 and atr(a, "Prestado") == 50 and e.partida.nivel == 25)
elseif parte == "premio" then
	-- lo que hizo con nivel prestado no se cobra en su partida de verdad
	local C, Enemigos = M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
	for _, x in Config.Enemigos do x.alerta = 0 end
	local d = dueno("no")
	local a, b = entra("Ana", 71, SUYA), entra("Beto", 72, SUYA)
	oye(d)
	M.avanzar(5)
	local antes = texto(p(a))
	local function jefe(tipo) for _, m in Enemigos.lista() do if m.tipo == tipo then return m end end end
	local function quita(m, j, parte) M.lanzarEn("servidor", function() m.entidad.invulnerable = 0 m.entidad.quitarVida(m.vidaMax * parte, J.estado(j).entidad, "Espada") end) M.avanzar(0.3) end
	presta(d, a, 50) M.avanzar(2)
	local m = jefe("JefeDios")
	m.listo = 1e9
	teletransportar(a, m.pos.X - 24, m.pos.Z) teletransportar(b, m.pos.X + 24, m.pos.Z) M.avanzar(0.6)
	J.estado(a).entidad.invulnerable, J.estado(b).entidad.invulnerable = 1e9, 1e9
	quita(m, a, 0.9)
	revisar("(le pegó al jefe con nivel prestado)", m.entidad.usos[a] ~= nil)
	-- le deja fuego, algo volando y un ataque a la mitad, y regresa a lo suyo en ese instante
	m.entidad.arde, m.entidad.ardeDano, m.entidad.ardeDe, m.entidad.ardeCon = M.tiempo() + 6, 5, J.estado(a).entidad, "Fuego"
	m.entidad.brasas[J.estado(a).entidad] = { falta = 0, hasta = M.tiempo() + 8, con = "Fuego", dano = 5 }
	mirar(a, m.pos)
	M.lanzarEn("servidor", function()
		local e = J.estado(a)
		C.ejecutar(e.entidad, "Fuego", 4, 9, 3, (m.pos - e.entidad.posicion()).Unit, m.pos, 2, 1)
		C.ejecutar(e.entidad, "Fuego", 1, 9, 3, (m.pos - e.entidad.posicion()).Unit, m.pos, 2, 1)
	end)
	M.avanzar(0.2)
	M.remoto(a, "Probar", "devolver")
	M.avanzar(6)
	revisar("Al regresar a lo suyo, lo que le quitó al jefe ya no es suyo: ni con lo que venía volando", m.entidad.usos[a] == nil and p(a).nivel == 3, m.entidad.usos[a] and texto(m.entidad.usos[a]))
	quita(m, b, 1)
	M.avanzar(2)
	revisar("El jefe cae, y a él no le toca nada", not m.vivo and texto(p(a)) == antes, `{antes} ≠ {texto(p(a))}`)
	revisar("…a quien lo venció, sí", p(b).nivel > 3 and (p(b).vencidos.JefeDios or 0) == 1)
	-- lo mismo si se lo quita quien lo prestó
	presta(d, a, 50) M.avanzar(2)
	local g = jefe("JefePiedra")
	g.listo = 1e9
	teletransportar(a, g.pos.X - 20, g.pos.Z) teletransportar(b, g.pos.X + 20, g.pos.Z) M.avanzar(0.6)
	quita(g, a, 0.5)
	M.remoto(d, "Probar", "quitar", 71) M.avanzar(1.5)
	quita(g, b, 1) M.avanzar(2)
	revisar("Si se lo quitan a media pelea, igual", not g.vivo and texto(p(a)) == antes, `{antes} ≠ {texto(p(a))}`)
	-- caminó con lo prestado hasta un cofre infernal y ahí mismo regresa a lo suyo, justo cuando Roblox tarda en darle su personaje
	presta(d, a, 50) M.avanzar(2)
	abrirCofre(a, "infernal1") M.avanzar(0.6)
	revisar("(con lo prestado el cofre se abre)", (atr(a, "Cofre_infernal1") or 0) > 0)
	M.fallosPersonaje = 2
	M.remoto(a, "Probar", "devolver") M.avanzar(8)
	revisar("A la suya no le abre el cofre junto al que se quedó la prestada", texto(p(a)) == antes and vivo(a), `{antes} ≠ {texto(p(a))}`)
	-- jalando un arma escondida que sin lo prestado no podría sacar
	presta(d, a, 25) M.avanzar(2)
	local piedra = nil
	for _, x in M.workspace.Mapa:GetDescendants() do if x.GetAttribute and x:GetAttribute("Escondida") == "Guadana" then piedra = x end end
	M.lanzarEn("servidor", function() local e = J.estado(a) e.partida.infernales = 2 J.publicar(e) end)
	teletransportar(a, piedra.Position.X, piedra.Position.Z + 5) M.avanzar(1)
	M.letrero(a, piedra) M.avanzar(0.5)
	revisar("(empezó a jalarla)", atr(a, "Jalando") == "Guadana", atr(a, "Jalando"))
	for _ = 1, 40 do if (atr(a, "Jalon") or 0) < 0.93 and atr(a, "Jalando") then M.remoto(a, "Jalar", true) M.avanzar(0.1) end end
	M.fallosPersonaje = 2
	M.remoto(a, "Probar", "devolver")
	for _ = 1, 6 do M.remoto(a, "Jalar", true) M.avanzar(0.1) end
	M.avanzar(8)
	revisar("El arma escondida que jalaba con lo prestado no le queda", atr(a, "Jalando") == nil and p(a).reliquias.Guadana == nil and texto(p(a)) == antes, `{antes} ≠ {texto(p(a))}`)
	-- en plena pelea no se le presta: lo sacaría de ahí
	callar()
	J.estado(a).entidad.peleando = M.tiempo()
	presta(d, a, 25)
	revisar("A quien está peleando con otro no se lo presta: espera a que termine", p(a).nivel == 3 and dijo(d, "Ana está en plena pelea"), table.concat(dichos[d], " | "))
	M.avanzar(Config.PvP.EnCombate) presta(d, a, 25)
	revisar("…y luego sí", p(a).nivel == 25)
elseif parte == "sale" then
	local d = dueno("no")
	local a = entra("Ana", 71, SUYA)
	M.avanzar(5)
	local antes = texto(p(a))
	presta(d, a, 50)
	M.lanzarEn("servidor", function() J.darMonedas(a, 700) end) M.avanzar(1)
	M.salir(a) M.avanzar(3)
	local g = M.almacen.Reliquias_v1.User_71.datos
	revisar("Al salir se guarda la suya, nunca la prestada", g.prueba == "" and g.nivel == 3 and g.monedas == 321 and g.antes == nil, `{g.prueba} {g.nivel} {g.monedas}`)
	a = entra("Ana", 71) M.avanzar(4)
	revisar("Al volver a entrar ya es la suya, tal como estaba", texto(p(a)) == antes and atr(a, "Prestado") == nil and atr(a, "Nivel") == 3 and atr(a, "Prueba") == nil, texto(p(a)))
	M.salir(a) M.avanzar(3)
	g = M.almacen.Reliquias_v1.User_71.datos
	revisar("…y así se guarda", g.prueba == "" and g.nivel == 3 and g.antes == nil)
	-- se va quien prestó
	a = entra("Ana", 71) M.avanzar(4)
	oye(a)
	presta(d, a, 25)
	M.salir(d) M.avanzar(120)
	revisar("Si quien prestó se va, le dura un rato más", p(a).nivel == 25)
	M.avanzar(70)
	revisar("…y luego regresa a lo suyo", texto(p(a)) == antes and atr(a, "Prestado") == nil and dijo(a, "De vuelta en tu partida"))
	d = dueno("no") M.avanzar(5)
	presta(d, a, 25)
	M.salir(d) M.avanzar(100)
	d = dueno("no") M.avanzar(100)
	revisar("Si vuelve antes, no se lo quita", p(a).nivel == 25)
	-- todavía está entrando
	oye(d)
	M.tardaRespuesta = 4
	guarda(73, SUYA)
	local c = M.entrar("Cata", 73) M.avanzar(0.6)
	presta(d, c, 25)
	revisar("A quien todavía está entrando no se le puede", dijo(d, "Cata todavía está entrando"), table.concat(dichos[d], " | "))
	M.tardaRespuesta = 0
elseif parte == "exclusivo" then -- lo compra mientras trae nivel prestado
	M.lanzarEn("servidor", function() M.servicios.ReplicatedStorage.Ventas:SetAttribute("Pase_Dragon", 111) end)
	local d = dueno("no")
	local a = entra("Ana", 71, SUYA)
	M.avanzar(5)
	presta(d, a, 25)
	M.remoto(a, "ComprarPase", "Dragon") M.avanzar(0.3)
	revisar("Con nivel prestado también se abre la ventana de Roblox", #M.compras == 1 and M.compras[1].pase == 111)
	M.terminarCompra(a, 111, false) M.avanzar(0.5)
	revisar("Si se arrepiente no recibe nada", p(a).reliquias.Dragon == nil and atr(a, "PaseDragon") ~= true)
	M.avanzar(1) M.remoto(a, "ComprarPase", "Dragon") M.avanzar(0.3)
	M.terminarCompra(a, 111, true) M.avanzar(0.5)
	revisar("Al comprarlo le llega ahí mismo", p(a).prueba == "prestado" and p(a).reliquias.Dragon ~= nil and atr(a, "PaseDragon") == true)
	M.remoto(a, "Probar", "devolver") M.avanzar(1.5)
	revisar("…y también en su partida de verdad", p(a).prueba == "" and p(a).nivel == 3 and p(a).reliquias.Dragon ~= nil and atr(a, "PaseDragon") == true)
	M.salir(a) M.avanzar(3)
	local g = M.almacen.Reliquias_v1.User_71.datos
	revisar("…y así se guarda", g.nivel == 3 and (g.reliquias.Dragon or 0) > 0)
else
	local d = dueno("no")
	local a, b = entra("Ana", 71, SUYA), entra("Maximiliano_Valderra", 72)
	M.avanzar(5)
	local cam = M.workspace.CurrentCamera
	local function ve(j, nombre)
		for _, x in j.PlayerGui.Menu:GetDescendants() do
			if x.Name == nombre then
				local y = x
				while y ~= j.PlayerGui.Menu do if y.d.p.Visible == false then return nil end y = y.Parent end
				return x
			end
		end
		return nil
	end
	local function abre(j) if not j.PlayerGui.Menu.Enabled then M.pulsar(j, "Menu") M.avanzar(0.5) end M.tocarNombre(j, "Pruebas") M.avanzar(0.7) end
	local function cierra(j) if j.PlayerGui.Menu.Enabled then M.tocarNombre(j, "Cerrar") M.avanzar(0.5) end end
	local function mide(j, w, h, minimo, algunos) -- botones del tamaño de un dedo y lo escrito cabe
		cam.ViewportSize = { X = w, Y = h }
		M.avanzar(0.7)
		local mal = {}
		for _, q in M.foto({ gui = j, soloPantalla = true }) do
			for _, n in algunos do
				if q.nombre and string.find(q.nombre, n) and q.clase == "TextButton" and (q.w < minimo - 0.5 or q.h < minimo - 0.5 or q.x < 0 or q.x + q.w > w) then table.insert(mal, `{q.nombre} {math.floor(q.w)}×{math.floor(q.h)}`) end
			end
		end
		for _, l in j.PlayerGui.Menu:GetDescendants() do
			if l.ClassName == "TextLabel" and l.Font == M.Enum.Font.Oswald and not l.TextScaled and not l.TextWrapped and l.Text ~= "" and l.Name ~= "Nombre" and l.Size.X.Offset > 0 then
				local ancho = M.ancho(l.Text, l.Font, M.tamano(l))
				if ancho > l.Size.X.Offset * 1.02 + 1 then table.insert(mal, `«{l.Text}» {math.floor(ancho)} de {math.floor(l.Size.X.Offset)}`) end
			end
		end
		return mal
	end
	abre(d)
	revisar("En la hoja de quien hizo el juego están los demás, no él", ve(d, "Prestar_71_25") ~= nil and ve(d, "Prestar_72_50") ~= nil and ve(d, `Prestar_{M.DUENO}_25`) == nil)
	for _, x in { { "celular", 896, 414, 44 }, { "celular chico", 640, 320, 33 }, { "tablet", 1180, 820, 44 } } do
		local mal = mide(d, x[2], x[3], x[4], { "^Prestar_", "^Quitar_" })
		revisar(`La hoja cabe en {x[1]}`, #mal == 0, table.concat(mal, "; "))
	end
	cam.ViewportSize = { X = 896, Y = 414 } M.avanzar(0.7)
	revisar("A los demás no les sale esa hoja", (function() M.pulsar(a, "Menu") M.avanzar(0.6) local r = ve(a, "Pruebas") cierra(a) return r end)() == nil)
	M.tocarNombre(d, "Prestar_71_25") M.avanzar(1.5)
	revisar("Un toque y ya se lo prestó; la hoja sigue abierta", p(a).nivel == 25 and d.PlayerGui.Menu.Enabled and ve(d, "Prestar_71_25") ~= nil)
	M.avanzar(4)
	abre(a)
	revisar("A quien se lo prestaron le sale sólo cómo regresar", ve(a, "Devolver") ~= nil and ve(a, "Prestar_72_25") == nil and ve(a, "Otra vez todo al máximo") == nil and ve(a, "Dame TODO al máximo") == nil)
	for _, x in { { "celular", 896, 414, 44 }, { "celular chico", 640, 320, 36 }, { "tablet", 1180, 820, 44 } } do
		local mal = mide(a, x[2], x[3], x[4], { "^Devolver" })
		revisar(`…y cabe en {x[1]}`, #mal == 0, table.concat(mal, "; "))
	end
	M.tocarNombre(a, "Devolver") M.avanzar(1.5)
	revisar("Con su botón regresa", p(a).nivel == 3 and atr(a, "Prestado") == nil and not a.PlayerGui.Menu.Enabled)
	M.avanzar(3)
	M.pulsar(a, "Menu") M.avanzar(0.6)
	revisar("…y la hoja ya no está", ve(a, "Pruebas") == nil and a.PlayerGui.Menu.Enabled)
	cierra(a)
	abre(d)
	M.pulsar(b, "Menu") M.avanzar(0.6)
	M.tocarNombre(d, "Prestar_72_50") M.avanzar(1.5)
	revisar("Si tenía el menú abierto se le cierra: lo que veía ya no es suyo", p(b).nivel == 50 and not b.PlayerGui.Menu.Enabled and b.PlayerGui.Reliquias.Enabled)
	abre(b)
	revisar("(ve su hoja de nivel prestado)", ve(b, "Devolver") ~= nil)
	M.tocarNombre(d, "Quitar_72") M.avanzar(1.5)
	revisar("«Quitar» se lo quita, y no le deja una hoja vieja en la pantalla", p(b).nivel == 1 and atr(b, "Prestado") == nil and not b.PlayerGui.Menu.Enabled and b.PlayerGui.Reliquias.Enabled)
	M.salir(b) M.avanzar(1.2)
	revisar("Si alguien se va, su renglón también", ve(d, "Prestar_72_25") == nil and ve(d, "Prestar_71_25") ~= nil)
end
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
