-- Guardado: salir y volver, fallos, candado entre servidores y apagado.
-- PARTES: parte=vueltas | parte=misiones | parte=caidas | parte=lentas
-- MINUTOS: 9
local parte = M.datos.parte
M.iniciar(FUENTES)
M.avanzar(1)
local J, Datos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Datos")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")

if not parte or parte == "vueltas" then
	local a = M.entrar("Ana", 7)
	M.avanzar(3)
	local e = J.estado(a)
	M.lanzarEn("servidor", function() J.darExp(a, 500) J.darMonedas(a, 321) J.darObjeto(a, "Rayo", 5, "prueba") J.darConsumible(a, "Amuleto", 2) J.darEsencias(a, 3) end)
	e.partida.mision = mision("fin") -- que al volver no le paguen misiones que ya traía hechas
	e.partida.reworks.Rayo, e.partida.experiencia.Rayo = { 1, 1, 0, 0 }, Config.expHasta(12) + 3
	e.partida.abiertos.Rayo = 4 -- los abrió cuando era común; ahora es mítico y a nivel 12 sólo le tocarían 3
	e.partida.equipo["espalda|JefeGuerra"], e.partida.puesto.espalda = true, "JefeGuerra"
	e.partida.ajustes.meme, e.partida.ajustes.musica, e.partida.proximoCambio = "cabra", false, M.HORA0 + math.floor(M.tiempo()) + 400
	M.remoto(a, "SubirAtributo", "Vida") M.avanzar(0.2)
	local nivel, puntos = e.partida.nivel, e.partida.puntos
	revisar("Sube de nivel y da 3 puntos por nivel", nivel > 1 and puntos == (nivel - 1) * 3 - 1, `nivel {nivel}, {puntos} puntos`)
	revisar("Vida máxima sube con el atributo", hum(a).MaxHealth == 108)
	M.salir(a) M.avanzar(2)
	local reg = M.almacen.Reliquias_v1.User_7
	revisar("Se guardó y soltó el candado", reg and reg.datos.monedas == 321 and reg.candado == nil)
	revisar("El guardado lleva el ID del jugador (borrado de datos)", M.userIds.User_7 and M.userIds.User_7[1] == 7)
	a = M.entrar("Ana", 7) M.avanzar(3)
	e = J.estado(a)
	revisar("Al volver está todo", e.partida.monedas == 321 and e.partida.nivel == nivel and e.partida.puntos == puntos and e.partida.reliquias.Rayo == 5 and e.partida.poder == "Rayo")
	revisar("Se guardan objetos, esencias y reworks", e.partida.consumibles.Amuleto == 2 and e.partida.esencias == 3 and table.concat(e.partida.reworks.Rayo) == "1100" and atr(a, "ReworkRayo") == "1100")
	revisar("Lo que abriste antes de subir de rareza sigue abierto al volver", atr(a, "AbreRayo") == 4 and e.partida.abiertos.Rayo == 4)
	revisar("Se guardan nivel de reliquia, equipo de jefe, ajustes y espera del altar", atr(a, "RelRayo") == 12 and atr(a, "Puesto_espalda") == "JefeGuerra" and atr(a, "AjusteMeme") == "cabra" and atr(a, "AjusteMusica") == false and e.partida.proximoCambio > M.HORA0 + 300)
	local estrella = false
	for _, t in M.barra(a) do estrella = estrella or string.find(t.Name, "Rayo.*★") ~= nil end
	revisar("La barra vuelve con todo (y la estrella del rework)", #M.barra(a) == 3 and estrella, #M.barra(a))
	e.partida.monedas = 777
	M.fallosDatos = 2
	M.salir(a) M.avanzar(8)
	revisar("Reintenta si el guardado falla 2 veces", M.almacen.Reliquias_v1.User_7.datos.monedas == 777)
	-- salir justo mientras hay un guardado automático en marcha
	a = M.entrar("Ana", 7) M.avanzar(3)
	J.estado(a).partida.monedas = 888
	M.avanzar(120, function() return M.almacen.Reliquias_v1.User_7.datos.monedas == 888 end)
	revisar("Guardado automático", M.almacen.Reliquias_v1.User_7.datos.monedas == 888)
	M.lanzarEn("servidor", function() Datos.guardar(7, J.estado(a).partida, false) end)
	J.estado(a).partida.monedas = 999
	M.salir(a) M.avanzar(3)
	revisar("Salir durante un autoguardado no pierde nada ni deja candado", M.almacen.Reliquias_v1.User_7.datos.monedas == 999 and M.almacen.Reliquias_v1.User_7.candado == nil)
	-- salir y volver al instante, con el guardado todavía en la fila y fallando
	a = M.entrar("Ana", 7) M.avanzar(3)
	J.estado(a).partida.monedas = 1234
	M.fallosDatos = 1
	M.salir(a) M.avanzar(0.05)
	a = M.entrar("Ana", 7) M.avanzar(6)
	revisar("Salir y volver enseguida no recupera una partida vieja", J.estado(a) and J.estado(a).partida.monedas == 1234, J.estado(a) and J.estado(a).partida.monedas)
	M.salir(a) M.avanzar(3)
	-- la guardó una versión más nueva del juego y hubo que regresar a ésta: lo que no conoce se aparta, y la que sí lo conozca lo encuentra
	do
		local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
		local mucha = Config.expHasta(30)
		M.almacen.Reliquias_v1.User_9 = { datos = {
			version = 9, nivel = 20, mision = 5, novedades = 99, monedas = 10, arma = "Futura", poder = "", reliquias = { Espada = 3, Futura = 6 },
			experiencia = { Espada = 40, Futura = mucha }, abiertos = { Espada = 1, Futura = 3 }, reworks = { Espada = { 0, 0, 0, 0 }, Futura = { 2, 1, 0, 0 } }, finales = { PaseFuturo = true },
			vencidos = { JefePiedra = 2, JefeFuturo = 4 }, runas = { JefePiedra = 1, JefeFuturo = 2 }, faltas = { JefeFuturo = 3 }, equipo = { ["cabeza|JefePiedra"] = true, ["cabeza|JefeFuturo"] = true },
		} }
		local fallan = {}
		for vuelta = 1, 2 do
			local c = M.entrar("Caro", 9) M.avanzar(6)
			local p = J.estado(c) and J.estado(c).partida
			if not p or p.arma ~= "Espada" or p.reliquias.Futura or p.vencidos.JefeFuturo or p.runas.JefeFuturo or p.reliquias.Espada ~= 3 or p.vencidos.JefePiedra ~= 2 then table.insert(fallan, `vuelta {vuelta}`) end
			M.salir(c) M.avanzar(3)
		end
		revisar("Lo que esta versión no conoce no se usa", #fallan == 0, table.concat(fallan, ", "))
		local d = M.almacen.Reliquias_v1.User_9.datos
		local x = d.ajenas or {}
		revisar("…pero tampoco se pierde", x.reliquias and x.reliquias.Futura == 6 and x.experiencia.Futura == mucha and x.abiertos.Futura == 3 and table.concat(x.reworks.Futura) == "2100" and x.finales.PaseFuturo == true
			and x.vencidos.JefeFuturo == 4 and x.runas.JefeFuturo == 2 and x.faltas.JefeFuturo == 3 and x.equipo["cabeza|JefeFuturo"] == true and x.reliquias.Espada == nil and x.vencidos.JefePiedra == nil)
		Hab.Familias.Futura = table.clone(Hab.Familias.Martillo)
		table.insert(Hab.Orden, "Futura")
		local q = Datos.normalizar(d)
		revisar("…y la versión que sí lo conoce lo encuentra", q.reliquias.Futura == 6 and q.experiencia.Futura == mucha and q.abiertos.Futura >= 3 and table.concat(q.reworks.Futura) == "2100"
			and q.ajenas ~= nil and q.ajenas.reliquias == nil and q.ajenas.reworks == nil and q.ajenas.vencidos.JefeFuturo == 4, `{q.reliquias.Futura} / {q.experiencia.Futura} / {table.concat(q.reworks.Futura or {})}`)
		Hab.Familias.Futura = nil
		table.remove(Hab.Orden)
		local malos = 0
		for _, y in { "basura", 7, { reliquias = 5 }, { reliquias = { "a", "b" } }, { reliquias = { Futura = "x", Otra = 1 / 0, Mala = -3, Nula = 0 / 0, Cero = 0 }, reworks = { Futura = { "a" }, Otra = 4, Mala = {} } }, { reliquias = { [string.rep("a", 60)] = 3 } } } do
			local r = Datos.normalizar({ version = 9, nivel = 6, reliquias = { Espada = 2 }, ajenas = y })
			if r.reliquias.Espada ~= 2 or (r.ajenas and r.ajenas.reliquias) then malos += 1 end
		end
		revisar("Con basura en lo apartado abre igual", malos == 0, malos)
		revisar("A quien no trae nada raro no se le aparta nada", Datos.nueva().ajenas == nil and Datos.normalizar({ version = 9, nivel = 6, reliquias = { Espada = 2, Hielo = 3 }, vencidos = { JefePiedra = 1 } }).ajenas == nil)
	end
	-- otro servidor tiene la partida
	M.almacen.Reliquias_v1.User_8 = { datos = { monedas = 50, nivel = 4 }, candado = { servidor = "otro", hora = M.HORA0 + M.tiempo() } }
	local b = M.entrar("Beto", 8) M.avanzar(40)
	revisar("Partida abierta en otro servidor: la espera un rato, y su aparato sabe por qué", M.expulsados[8] == nil and b.Parent ~= nil and atr(b, "Abriendo") == "ocupada" and b.Character == nil, tostring(atr(b, "Abriendo")))
	M.avanzar(45)
	revisar("Partida abierta en otro servidor: no lo deja jugar en blanco, le pide volver en unos minutos", M.expulsados[8] ~= nil and string.find(M.expulsados[8], "minutos") ~= nil and b.Parent == nil and J.estado(b) == nil, M.expulsados[8])
	revisar("…y queda intacta", M.almacen.Reliquias_v1.User_8.datos.monedas == 50 and M.almacen.Reliquias_v1.User_8.candado.servidor == "otro")
	M.almacen.Reliquias_v1.User_8.candado.hora = M.HORA0 + M.tiempo() - 4 * 60 - 1
	M.expulsados[8] = nil
	b = M.entrar("Beto", 8) M.avanzar(5)
	revisar("Si aquel servidor se cayó, a los 4 minutos ya se puede abrir", vivo(b) and M.expulsados[8] == nil and J.estado(b).partida.monedas == 50 and atr(b, "Guardado") == true)
	M.salir(b) M.avanzar(3)
	-- lo guardó un servidor con una versión más nueva del juego: éste, que se quedó atrás, no lo abre ni lo recorta
	local mio = M.juego.PlaceVersion
	revisar("Cada partida dice qué versión del juego la guardó", M.almacen.Reliquias_v1.User_8.version == mio, M.almacen.Reliquias_v1.User_8.version)
	M.almacen.Reliquias_v1.User_18 = { datos = { monedas = 60, nivel = 9, algoNuevo = 3 }, version = mio + 1 }
	local v = M.entrar("Vera", 18) M.avanzar(5)
	local suyo = M.almacen.Reliquias_v1.User_18
	revisar("Un servidor que se quedó en la versión anterior no abre una partida de la nueva: le pide volver a entrar", M.expulsados[18] ~= nil and string.find(M.expulsados[18], "versión anterior") ~= nil and v.Parent == nil, M.expulsados[18])
	revisar("…y no le toca nada", suyo.datos.monedas == 60 and suyo.datos.algoNuevo == 3 and suyo.candado == nil and suyo.version == mio + 1)
	suyo.version = mio - 1
	M.expulsados[18] = nil
	v = M.entrar("Vera", 18) M.avanzar(5)
	revisar("Lo guardado con una versión anterior se abre como siempre", vivo(v) and J.estado(v).partida.monedas == 60 and M.expulsados[18] == nil)
	M.salir(v) M.avanzar(3)
	-- irse mientras la partida todavía se abre
	M.almacen.Reliquias_v1.User_20 = { datos = { monedas = 70 } }
	local g = M.entrar("Gil", 20) M.avanzar(0.05) M.salir(g) M.avanzar(4)
	local suya = M.almacen.Reliquias_v1.User_20
	revisar("Irse mientras carga no deja candado ni borra nada", suya.datos.monedas == 70 and suya.candado == nil)
	g = M.entrar("Gil", 20) M.avanzar(0.05) M.salir(g) M.avanzar(0.05) g = M.entrar("Gil", 20) M.avanzar(8)
	revisar("…y si vuelve enseguida, juega con su partida", vivo(g) and J.estado(g).partida.monedas == 70)
	J.estado(g).partida.monedas = 71
	M.salir(g) M.avanzar(3)
	suya = M.almacen.Reliquias_v1.User_20
	revisar("…que se sigue guardando", suya.datos.monedas == 71 and suya.candado == nil, suya.datos.monedas)
end

if not parte or parte == "misiones" then
	-- partidas de cuando había menos jefes: ninguno se queda atrás, y al vencerlo cada quien sigue donde iba
	local function idMision(j) return Config.Misiones[J.estado(j).partida.mision].id end
	local function vence(j, tipo, id) -- lo vence y va con el viejo cazador por su premio
		J.estado(j).partida.vencidos[tipo] = 1
		M.lanzarEn("servidor", function() J.mision(j, id) while J.cobrarMision(J.estado(j)) do end end) M.avanzar(0.3) -- de una sentada le paga todo lo que ya traía hecho
	end
	M.almacen.Reliquias_v1.User_31 = { datos = { version = 2, nivel = 20, mision = 11, vencidos = { JefePiedra = 1, JefeFaraon = 1 } } }
	M.almacen.Reliquias_v1.User_32 = { datos = { version = 3, nivel = 24, mision = 13, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeAutomata = 1, JefeGuerra = 1 } } }
	M.almacen.Reliquias_v1.User_33 = { datos = { version = 2, nivel = 40, mision = 13, reliquias = { Espada = 3, Arco = 5 }, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeGuerra = 1 } } }
	M.almacen.Reliquias_v1.User_34 = { datos = { version = 4, nivel = 29, mision = 14, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeAutomata = 1, JefeGuerra = 1, JefeFenix = 1 } } }
	M.almacen.Reliquias_v1.User_35 = { datos = { version = 5, nivel = 34, mision = 15, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeAutomata = 1, JefeGuerra = 1, JefeFenix = 1, JefeLeviatan = 1 } } }
	local h31, h32, h33 = M.entrar("Hugo", 31), M.entrar("Iris", 32), M.entrar("Juan", 33) M.avanzar(4)
	M.almacen.Reliquias_v1.User_36 = { datos = { version = 6, nivel = 40, mision = 16, vencidos = { JefePiedra = 1, JefeFaraon = 1, JefeAutomata = 1, JefeGuerra = 1, JefeFenix = 1, JefeLeviatan = 1, JefeDragon = 1 } } }
	local h34, h35, h36 = M.entrar("Kike", 34), M.entrar("Lola", 35), M.entrar("Memo", 36) M.avanzar(1)
	revisar("Quien iba por el Señor de la Guerra recibe antes la del jefe nuevo", idMision(h31) == "automata", idMision(h31))
	revisar("Quien iba por el arma escondida también", idMision(h32) == "fenix", idMision(h32))
	revisar("Quien ya había terminado recibe la del primer jefe nuevo", idMision(h33) == "automata", idMision(h33))
	vence(h31, "JefeAutomata", "automata")
	revisar("…y al vencerlo sigue donde iba", idMision(h31) == "guerra", idMision(h31))
	vence(h33, "JefeAutomata", "automata")
	revisar("…y al vencerlo pasa directo al siguiente que le falta", idMision(h33) == "fenix", idMision(h33))
	vence(h33, "JefeFenix", "fenix")
	revisar("…y otra vez con el que se agregó después", idMision(h33) == "leviatan", idMision(h33))
	vence(h33, "JefeLeviatan", "leviatan")
	revisar("…y otra", idMision(h33) == "dragon", idMision(h33))
	vence(h33, "JefeDragon", "dragon")
	revisar("…y el último de todos", idMision(h33) == "dios", idMision(h33))
	vence(h33, "JefeDios", "dios")
	revisar("Con todos vencidos se queda en la última", idMision(h33) == "fin", idMision(h33))
	-- y a quien ya iba por el arma escondida con seis jefes, le toca primero el séptimo
	revisar("Quien iba por el arma escondida cuando eran seis recibe la del séptimo", idMision(h34) == "leviatan", idMision(h34))
	revisar("…y cuando eran siete, la del octavo", idMision(h35) == "dragon", idMision(h35))
	revisar("…y cuando eran ocho, la del noveno", idMision(h36) == "dios", idMision(h36))
	for _, x in { h31, h32, h33, h34, h35, h36 } do M.salir(x) end
	M.avanzar(3)
end

if not parte or parte == "caidas" then
	-- La fila no respeta quién llegó primero: si la de salida se adelanta a una que esperaba, ésa ya no se escribe (volvería a poner el candado).
	local puestos, guardadas = 0, 0
	for k = 0, 8, 2 do
		local id = 100 + k
		local x = M.entrar("J" .. k, id) M.avanzar(4)
		local p = J.estado(x).partida
		M.fallosDatos = 1 -- la primera falla una vez y se queda con el turno mientras lo repite…
		M.lanzarEn("servidor", function() Datos.guardar(id, p, false) end) M.avanzar(0.1)
		M.lanzarEn("servidor", function() Datos.guardar(id, p, false) end) -- …otra la espera…
		M.avanzar(k / 60 + 0.02)
		p.monedas = 77
		M.salir(x) M.avanzar(6) -- …y se va
		puestos += if M.almacen.Reliquias_v1["User_" .. id].candado then 1 else 0
		guardadas += if M.almacen.Reliquias_v1["User_" .. id].datos.monedas == 77 then 1 else 0
	end
	revisar("Quien sale siempre deja su partida libre para el siguiente servidor", puestos == 0 and guardadas == 5, `{puestos} se quedaron con candado, {guardadas} de 5 guardadas`)
	-- lo último se intenta guardar durante casi un minuto, aunque los datos de Roblox tarden en regresar
	local g = M.entrar("Gabi", 120) M.avanzar(4)
	J.estado(g).partida.monedas = 55
	M.fallosDatos = 8
	M.salir(g) M.avanzar(50)
	revisar("Si los datos de Roblox fallan medio minuto justo al salir, no se pierde lo último", M.almacen.Reliquias_v1.User_120.datos.monedas == 55 and M.almacen.Reliquias_v1.User_120.candado == nil, M.almacen.Reliquias_v1.User_120.datos.monedas)
	M.fallosDatos = 0
	-- …y si mientras se insistía otro servidor la abrió, la jugó y la soltó, lo viejo ya no se escribe encima
	local n = M.entrar("Nora", 121) M.avanzar(4)
	revisar("Queda anotado quién abrió la partida por última vez", type(M.almacen.Reliquias_v1.User_121.ultimo) == "string")
	J.estado(n).partida.monedas = 10
	M.fallosDatos = 1000
	M.salir(n) M.avanzar(20)
	local suya2 = M.almacen.Reliquias_v1.User_121
	suya2.datos, suya2.candado, suya2.ultimo = { version = 7, monedas = 9000 }, nil, "otro"
	M.fallosDatos = 0
	M.avanzar(20)
	suya2 = M.almacen.Reliquias_v1.User_121
	revisar("Lo que otro servidor ya guardó no lo pisa un guardado viejo", suya2.datos.monedas == 9000 and suya2.candado == nil, suya2.datos.monedas)
	n = M.entrar("Nora", 121) M.avanzar(4)
	revisar("…y al volver abre lo más nuevo", J.estado(n) ~= nil and J.estado(n).partida.monedas == 9000)
	M.salir(n) M.avanzar(3)

	-- la carga de la primera entrada contesta tardísimo: cuando ya volvió, jugó y se fue
	M.almacen.Reliquias_v1.User_122 = { datos = { version = 7, monedas = 70 } }
	M.tardaRespuesta = 20
	local o = M.entrar("Olga", 122) M.avanzar(1) M.salir(o) M.avanzar(0.5)
	o = M.entrar("Olga", 122) M.avanzar(6)
	revisar("Si la primera carga se atora, la segunda entrada juega con su partida", J.estado(o) ~= nil and J.estado(o).partida.monedas == 70)
	J.estado(o).partida.monedas = 500
	M.salir(o) M.avanzar(20)
	local suya3 = M.almacen.Reliquias_v1.User_122
	revisar("…y lo que contesta tarde no la regresa a la partida vieja", suya3.datos.monedas == 500 and suya3.candado == nil, suya3.datos.monedas)

	-- Roblox contesta «demasiadas peticiones» un rato: se insiste, y entra en cuanto deja
	M.almacen.Reliquias_v1.User_130 = { datos = { version = 8, monedas = 640 } }
	M.datosCaidos = M.tiempo() + 50
	local q = M.entrar("Quique", 130) M.avanzar(0.5)
	revisar("Si Roblox no entrega la partida, su aparato lo sabe enseguida", atr(q, "Abriendo") == "roblox" and q.Character == nil, tostring(atr(q, "Abriendo")))
	M.avanzar(47)
	revisar("…y a los 47 segundos nadie lo ha sacado", M.expulsados[130] == nil and q.Parent ~= nil and J.estado(q) == nil)
	M.avanzar(6.5)
	revisar("…y a los 4 de que Roblox contesta ya está jugando con lo suyo", vivo(q) and J.estado(q).partida.monedas == 640 and atr(q, "Abriendo") == nil and atr(q, "Guardado") == true)
	-- salió con los datos caídos y volvió al mismo servidor: espera a que se guarde lo último
	J.estado(q).partida.monedas = 650
	M.datosCaidos = M.tiempo() + 30
	M.salir(q) M.avanzar(1)
	q = M.entrar("Quique", 130) M.avanzar(20)
	revisar("Quien sale y vuelve mientras no se puede guardar, espera a lo último que hizo", J.estado(q) == nil and atr(q, "Abriendo") == "roblox" and M.expulsados[130] == nil)
	M.avanzar(20)
	revisar("…y juega con ello", vivo(q) and J.estado(q).partida.monedas == 650, J.estado(q) and J.estado(q).partida.monedas)
	-- jugando, Roblox deja de recibir su partida
	local dijo = {}
	M.lanzarEn(q, function()
		M.juego:GetService("ReplicatedStorage").Remotos.Aviso.OnClientEvent:Connect(function(t) table.insert(dijo, t) end)
	end)
	local function oyo(que) for _, t in dijo do if string.find(t, que, 1, true) then return true end end return false end
	J.estado(q).partida.monedas = 660
	M.avanzar(91)
	revisar("Mientras se guarda bien no dice nada", not oyo("guarda") and M.almacen.Reliquias_v1.User_130.datos.monedas == 660, M.almacen.Reliquias_v1.User_130.datos.monedas)
	J.estado(q).partida.monedas = 670
	M.datosCaidos = M.tiempo() + 170
	M.avanzar(100)
	revisar("Con un guardado fallido todavía no lo asusta", not oyo("no te salgas"))
	M.avanzar(35)
	revisar("Con dos le pide que no se salga, una sola vez", oyo("no te salgas") and #dijo == 1, #dijo)
	M.avanzar(75)
	revisar("…y al medio minuto de que Roblox regresa ya quedó, y se lo dice", oyo("ya quedó guardada") and M.almacen.Reliquias_v1.User_130.datos.monedas == 670, M.almacen.Reliquias_v1.User_130.datos.monedas)
	-- el último guardado, con los datos caídos más de un minuto y el servidor todavía con gente
	local r = M.entrar("Rosa", 131) M.avanzar(4)
	J.estado(r).partida.monedas = 88
	M.datosCaidos = M.tiempo() + 100
	M.salir(r) M.avanzar(115)
	revisar("Si quedan otros jugando, lo último de quien se fue se guarda aunque Roblox tarde minuto y medio", M.almacen.Reliquias_v1.User_131.datos.monedas == 88 and M.almacen.Reliquias_v1.User_131.candado == nil, M.almacen.Reliquias_v1.User_131.datos.monedas)
	M.salir(q) M.avanzar(3)
	-- los datos de Roblox están caídos
	M.fallosDatos = 1000
	local f = M.entrar("Fede", 12) M.avanzar(70)
	revisar("Con los datos de Roblox caídos se espera más de un minuto…", M.expulsados[12] == nil and f.Parent ~= nil)
	M.avanzar(15)
	revisar("…y al final tampoco se juega en blanco: se le pide volver, y que su partida está a salvo", M.expulsados[12] ~= nil and f.Parent == nil and string.find(M.expulsados[12], "a salvo") ~= nil)
	M.fallosDatos = 0
	M.avanzar(3)
	-- otro servidor abrió la partida de alguien que sigue aquí: lo que haga ya no se guardaría nunca
	local t = M.entrar("Tere", 132) M.avanzar(4)
	dijo = {}
	M.lanzarEn(t, function()
		M.juego:GetService("ReplicatedStorage").Remotos.Aviso.OnClientEvent:Connect(function(x) table.insert(dijo, x) end)
	end)
	local suya4 = M.almacen.Reliquias_v1.User_132
	suya4.datos, suya4.ultimo, suya4.candado = { version = 8, monedas = 4000 }, "otro", { servidor = "otro", hora = M.HORA0 + M.tiempo() }
	M.avanzar(95)
	revisar("Si otro servidor abrió su partida, se le pide volver a entrar (y no se le culpa a Roblox)", M.expulsados[132] ~= nil and string.find(M.expulsados[132], "otro servidor") ~= nil and t.Parent == nil and not oyo("Roblox tarda"), M.expulsados[132])
	revisar("…sin tocar lo que hizo allá", M.almacen.Reliquias_v1.User_132.datos.monedas == 4000 and M.almacen.Reliquias_v1.User_132.candado.servidor == "otro")
	-- apagado con varios jugadores
	local c, d = M.entrar("Caro", 9), M.entrar("Dani", 10) M.avanzar(3)
	J.estado(c).partida.monedas, J.estado(d).partida.monedas = 11, 22
	M.datosCaidos = M.tiempo() + 24
	revisar("El servidor cierra bien", M.cerrar())
	revisar("Al apagarse guarda a todos, aunque los datos de Roblox tarden 24 s en regresar", M.almacen.Reliquias_v1.User_9.datos.monedas == 11 and M.almacen.Reliquias_v1.User_10.datos.monedas == 22 and M.almacen.Reliquias_v1.User_9.candado == nil)
end

if parte == "lentas" then -- Roblox no falla luego luego: cada respuesta se hace esperar
	-- sale y vuelve a este mismo servidor, y lo último que jugó no se ha podido guardar
	M.tardaFalla = 25
	local a = M.entrar("Ana", 7) M.avanzar(3)
	J.estado(a).partida.monedas = 999
	local otro = M.entrar("Otro", 6) M.avanzar(3) -- (queda gente: el servidor no se apaga)
	M.datosCaidos = M.tiempo() + 600
	local salio = M.tiempo()
	M.salir(a) M.avanzar(1)
	a = M.entrar("Ana", 7) M.avanzar(70)
	revisar("Mientras se guarda lo último que jugó, espera", M.expulsados[7] == nil and atr(a, "Abriendo") == "roblox" and a.Character == nil)
	M.avanzar(10)
	revisar("Si no se pudo guardar, no le dice que ya está a salvo", M.expulsados[7] ~= nil and string.find(M.expulsados[7], "seguimos intentando") ~= nil and string.find(M.expulsados[7], "a salvo") == nil, M.expulsados[7])
	M.expulsados[7] = nil
	-- lo último se insiste por tiempo, no por vueltas: con respuestas de 25 s no se queda media hora
	M.avanzar(240 - (M.tiempo() - salio))
	M.datosCaidos = 0
	a = M.entrar("Ana", 7) M.avanzar(6)
	revisar("A los cuatro minutos ya nadie la tiene tomada: vuelve y entra enseguida", vivo(a) and M.expulsados[7] == nil and atr(a, "Guardado") == true)
	M.salir(a) M.avanzar(3)
	-- entra y se sale en el primer segundo, y el servidor se apaga: no debe quedarse puesto su candado
	M.almacen.Reliquias_v1.User_141 = { datos = { version = 8, monedas = 300 } }
	M.tardaRespuesta = 6
	local z = M.entrar("Zoe", 141) M.avanzar(0.4)
	revisar("(el candado ya estaba puesto cuando se fue)", M.almacen.Reliquias_v1.User_141.candado ~= nil and J.estado(z) == nil)
	M.salir(z) M.salir(otro)
	revisar("El servidor cierra bien", M.cerrar())
	revisar("Quien entró y se salió enseguida no deja su partida tomada", M.almacen.Reliquias_v1.User_141.candado == nil and M.almacen.Reliquias_v1.User_141.datos.monedas == 300)
end
fin()
