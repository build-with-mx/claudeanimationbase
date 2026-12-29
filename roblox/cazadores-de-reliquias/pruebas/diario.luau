-- El encargo del día: uno de los tres del viejo cazador, con orilla dorada, que además regala su cofre. Es el mismo para todos los de un nivel,
-- cambia a la medianoche del centro de México (también con el juego abierto) y no se cobra dos veces.
-- PARTES: parte=dias | parte=juego | parte=tamanos,letra=0 | parte=tamanos,letra=9 | parte=tamanos,letra=9,idioma=en | parte=tamanos,letra=9,idioma=pt
-- MINUTOS: 9
local PARTE = M.datos.parte
if M.datos.letra then M.letra = tonumber(M.datos.letra) end
M.ponerImagenes({ "Retratos", "RastroOro", "Iconos", "UiPiezas", "UiHud" })
local MEDIANOCHE = 20833 * 86400 + 6 * 3600 -- a las seis de la mañana de Londres empieza el día 20833
M.HORA0 = MEDIANOCHE + 3600
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Trabajos = M.modulo("ReplicatedStorage/Compartido/Trabajos")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local function servidor(f) M.lanzarEn("servidor", f) end
local function vencio(p) return function(t) return (p.vencidos[t] or 0) > 0 end end
local function vence(e, tipo) -- a uno de ésos, sin pelear
	for _, m in table.clone(Enemigos.lista()) do
		if m.tipo == tipo and m.vivo then
			servidor(function() m.entidad.invulnerable = 0 m.entidad.quitarVida(1e7, e.entidad, "Espada") end)
			M.avanzar(0.2)
			return true
		end
	end
	return false
end
local function listo(nombre, id, nivel) -- alguien que ya hace encargos
	local j = M.entrar(nombre, id) robot(j)
	M.avanzar(12, function() return J.estado(j) ~= nil end) M.avanzar(2)
	local e = J.estado(j)
	local p = e.partida
	if nivel then
		p.nivel, p.puntos, p.mision, p.avance, p.novedades = nivel, 0, mision("fin"), 0, 99
		for _, t in Config.OrdenJefes do p.vencidos[t] = if Config.Enemigos[t].jefe.nivel <= nivel then 1 else nil end
		servidor(function() J.publicar(e) end) M.avanzar(0.3)
	end
	return j, e, p
end

if PARTE == nil or PARTE == "dias" then
	revisar("El día cambia a las seis de la mañana de Londres: medianoche en el centro de México", Trabajos.dia(MEDIANOCHE - 1) == 20832 and Trabajos.dia(MEDIANOCHE) == 20833 and Trabajos.dia(MEDIANOCHE + 86399) == 20833)
	revisar("El que ya se cobró no se ofrece; el del día siguiente sí", Trabajos.deHoy(MEDIANOCHE, 20833) == nil and Trabajos.deHoy(MEDIANOCHE + 86400, 20833) == 20834 and Trabajos.deHoy(MEDIANOCHE, 0) == 20833)
	revisar("En un servidor con la hora atrasada no se repite el de ayer; una fecha imposible no lo quita para siempre",
		Trabajos.deHoy(MEDIANOCHE - 1, 20833) == nil and Trabajos.deHoy(MEDIANOCHE + 1, 20833) == nil and Trabajos.deHoy(MEDIANOCHE, 99999) == 20833)
	local sin = {}
	for nivel = 1, 50 do
		for dia = 20833, 20839 do
			for h = 0, 7 do
				for _, t in Trabajos.ofertas(nivel, h, function(jefe) return Config.Enemigos[jefe].jefe.nivel <= nivel end, if h % 2 == 0 then dia else nil, true) do
					if t.clase == "poder" then table.insert(sin, `{nivel}/{dia}/{h}: {t.id}`) end
				end
			end
		end
	end
	revisar("A quien todavía no tiene poder nunca se le pide usarlo", #sin == 0, table.concat(sin, ", ", 1, math.min(4, #sin)))
	local malas, clases, veces = {}, {}, 0
	for nivel = 5, 50 do
		local function ya(jefe) return Config.Enemigos[jefe].jefe.nivel <= nivel end
		for dia = 20833, 20839 do
			for h = 0, 11 do
				local t = Trabajos.ofertas(nivel, h, ya, dia)
				local uno = t[1]
				local otra = Trabajos.leer(uno.id)
				local normales = 0
				for i = 2, #t do
					if t[i].dia == nil then normales += 1 end
					if t[i].clase == uno.clase then table.insert(malas, `{nivel}/{dia}/{h}: dos de {uno.clase}`) end
				end
				if #t ~= 3 or normales ~= 2 or uno.dia ~= dia or uno.nombre ~= "Encargo del día" or not otra or otra.dia ~= dia or otra.meta ~= uno.meta or #uno.texto > 62 then table.insert(malas, `{nivel}/{dia}/{h}: {uno.id}`) end
				if h == 0 then
					clases[uno.clase] = true
					-- paga más que uno normal de su clase
					local normal = Trabajos.leer(`{uno.clase}|{uno.tipo}|{if uno.clase == "cofres" then 3 elseif uno.clase == "esquiva" then 4 elseif Config.Enemigos[uno.tipo].jefe then 1 else 8}`)
					if uno.exp < normal.exp then table.insert(malas, `{uno.id} paga {uno.exp} y uno normal {normal.exp}`) end
				end
				if t[1].id ~= Trabajos.ofertas(nivel, 0, ya, dia)[1].id then table.insert(malas, `{nivel}/{dia}: cambia con los que llevas`) end
				veces += 1
			end
		end
	end
	local n = 0
	for _ in clases do n += 1 end
	revisar("Los siete días de la semana son distintos, y siempre van con otros dos normales que no se le parecen", #malas == 0 and n == 7, `{veces} revisados, {n} clases; {table.concat(malas, ", ", 1, math.min(4, #malas))}`)
	revisar("Sin día (ya lo cobró) son los tres de siempre", #Trabajos.ofertas(10, 0, function() return true end) == 3 and Trabajos.ofertas(10, 0, function() return true end)[1].dia == nil)
	local raros = {}
	for _, id in { "caza|Momia|12|", "caza|Momia|12|2083", "caza|Momia|12|208333", "caza|Momia|99|20833", "jefes|Momia|2|20833", "caza|JefeDios|2|20833", "|20833", "caza|Momia|12|20833|20833" } do
		if Trabajos.leer(id) then table.insert(raros, id) end
	end
	revisar("Una clave mal escrita no es un encargo", #raros == 0, table.concat(raros, " "))
end

if PARTE == "juego" then
	local anunciado = {}
	local j, e, p = listo("Ana", 71, 10)
	local HOY = 20833
	revisar("Su pantalla sabe que hay encargo del día", atr(j, "Diario") == HOY, atr(j, "Diario"))
	local tuyo = Trabajos.ofertas(p.nivel, p.hechos, vencio(p), HOY)[1]
	revisar("El viernes toca cacería, de las grandes", tuyo.clase == "caza" and tuyo.meta == 12, tuyo.id)
	M.pulsar(j, "Menu") M.avanzar(0.5) M.tocarNombre(j, "Misiones") M.avanzar(0.3) M.tocarNombre(j, "Seccion_encargos") M.avanzar(0.6)
	local menu = j.PlayerGui.Menu
	local primera, segunda = menu:FindFirstChild("Oferta1", true), menu:FindFirstChild("Oferta2", true)
	revisar("Sale primero, con su cofre dibujado, y los otros no lo llevan", primera ~= nil and primera:FindFirstChild("Regalo", true) ~= nil and segunda ~= nil and segunda:FindFirstChild("Regalo", true) == nil)
	M.tocarNombre(j, "Tomar1") M.avanzar(0.5)
	revisar("TOMAR lo pone en marcha", p.trabajo == tuyo.id and p.trabajoVa == 0, p.trabajo)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	local sorteos, sortear = {}, J.sortear
	J.sortear = function(quien, tabla, origen, ...) table.insert(sorteos, `{quien.Name} {tabla}`) return sortear(quien, tabla, origen, ...) end
	local suma, dar = 0, J.darExp
	J.darExp = function(quien, n, ...) if quien == j then suma += n end return dar(quien, n, ...) end
	local function cumple() -- los que falten
		for _ = p.trabajoVa + 1, tuyo.meta do
			M.avanzar(60, function() for _, m in Enemigos.lista() do if m.tipo == tuyo.tipo and m.vivo then return true end end return false end)
			vence(e, tuyo.tipo)
		end
	end
	for _ = 1, 5 do
		M.avanzar(60, function() for _, m in Enemigos.lista() do if m.tipo == tuyo.tipo and m.vivo then return true end end return false end)
		vence(e, tuyo.tipo)
	end
	-- salir a la mitad
	M.salir(j) M.avanzar(3)
	j, e, p = listo("Ana", 71)
	revisar("Al salir y volver sigue a medias, con su cuenta", p.trabajo == tuyo.id and p.trabajoVa == 5 and atr(j, "Diario") == HOY, `{p.trabajo} {p.trabajoVa}`)
	table.clear(sorteos)
	local antes = p.monedas
	cumple()
	revisar("Al cumplirlo paga y regala el cofre, estés donde estés", p.trabajo == "" and p.hechos == 1 and #sorteos == 1 and sorteos[1] == "Ana Raro" and p.monedas - antes >= tuyo.monedas and suma >= tuyo.exp, `{table.concat(sorteos, ", ")}; +{p.monedas - antes}`)
	revisar("…y queda cobrado: hoy ya no hay otro", p.diario == HOY and atr(j, "Diario") == nil and Trabajos.ofertas(p.nivel, p.hechos, vencio(p), Trabajos.deHoy(M.HORA0 + M.tiempo(), p.diario))[1].dia == nil, `{p.diario} {atr(j, "Diario")}`)
	for i = 1, 3 do
		M.remoto(j, "Mision", "tomar", i) M.avanzar(0.4)
		local t = Trabajos.leer(p.trabajo)
		if not t or t.dia then table.insert(sorteos, "se ofreció otra vez") end
		M.remoto(j, "Mision", "dejar") M.avanzar(0.4)
	end
	M.salir(j) M.avanzar(3)
	j, e, p = listo("Ana", 71)
	M.remoto(j, "Mision", "tomar", 1) M.avanzar(0.4)
	local t = Trabajos.leer(p.trabajo)
	revisar("Ni pidiéndolo a mano ni saliendo y volviendo a entrar se repite", #sorteos == 1 and p.diario == HOY and t ~= nil and t.dia == nil, `{table.concat(sorteos, ", ")}; {p.trabajo}`)
	M.remoto(j, "Mision", "dejar") M.avanzar(0.4)
	-- llega la medianoche con el juego abierto
	M.HORA0 = MEDIANOCHE + 86400 - M.tiempo() - 3
	M.avanzar(2)
	local todavia = atr(j, "Diario")
	M.avanzar(9)
	revisar("A medianoche, sin salir del juego, hay otro", todavia == nil and atr(j, "Diario") == HOY + 1, `{todavia} → {atr(j, "Diario")}`)
	-- el sábado: dos jefes, los que sean
	local sabado = Trabajos.ofertas(p.nivel, p.hechos, vencio(p), HOY + 1)[1]
	M.remoto(j, "Mision", "tomar", 1) M.avanzar(0.4)
	revisar("El sábado pide dos jefes, los que quieras", p.trabajo == sabado.id and sabado.clase == "jefes" and sabado.meta == 2, p.trabajo)
	vence(e, "Saqueador")
	local chico = p.trabajoVa
	servidor(function() J.hizo(j, "vence", "JefePiedra", { Espada = 10 }) end) M.avanzar(0.3)
	local uno = p.trabajoVa
	-- pasa otra medianoche con el del sábado a medias
	M.HORA0 = MEDIANOCHE + 2 * 86400 - M.tiempo() + 60
	M.avanzar(6)
	servidor(function() J.hizo(j, "vence", "JefeAlba", { Espada = 10 }) end) M.avanzar(0.5)
	revisar("Los chicos no cuentan; un jefe y luego otro, sí", chico == 0 and uno == 1 and p.trabajo == "" and #sorteos == 2, `{chico} {uno}; {#sorteos}`)
	revisar("Si cumples el de ayer, el de hoy te sigue esperando", p.diario == HOY + 1 and atr(j, "Diario") == HOY + 2, `{p.diario} {atr(j, "Diario")}`)
	-- justo a medianoche: toca TOMAR en uno que ya cambió de lugar
	p.diario = HOY + 2
	servidor(function() J.publicar(e) end) M.avanzar(0.2)
	local vio = Trabajos.ofertas(p.nivel, p.hechos, vencio(p), nil, p.poder == "")
	M.HORA0 = MEDIANOCHE + 3 * 86400 - M.tiempo() + 1
	M.remoto(j, "Mision", "tomar", 2, vio[2].id) M.avanzar(0.4)
	local tomado = p.trabajo
	M.remoto(j, "Mision", "dejar") M.avanzar(0.4)
	M.remoto(j, "Mision", "tomar", 1, "caza|Saqueador|1") M.avanzar(0.4)
	revisar("Aunque justo cambie el día, se toma el que tocó y nunca uno que ya no está", (tomado == vio[2].id or tomado == "") and p.trabajo == "" and atr(j, "Diario") == HOY + 3, `{tomado} (tocó {vio[2].id}); {p.trabajo}; {atr(j, "Diario")}`)
	-- quien falta una semana no pierde nada
	M.HORA0 = MEDIANOCHE + 9 * 86400 - M.tiempo() + 60
	M.avanzar(6)
	revisar("Faltar una semana no quita nada: te espera el de hoy", atr(j, "Diario") == HOY + 9 and p.hechos == 2, `{atr(j, "Diario")} {p.hechos}`)
	-- el quinto encargo que además es el del día da los dos cofres
	p.hechos = Config.Encargos.Sellos - 1
	servidor(function() J.publicar(e) end) M.avanzar(0.2)
	M.remoto(j, "Mision", "tomar", 1) M.avanzar(0.4)
	local doble = Trabajos.leer(p.trabajo)
	table.clear(sorteos)
	local que = { cofres = "cofre", esquiva = "esquiva" }
	for _ = 1, doble.meta do servidor(function() J.hizo(j, que[doble.clase] or "vence", doble.tipo, { [if doble.clase == "poder" then "Fuego" else "Espada"] = 10 }) end) M.avanzar(0.1) end
	revisar("Si además es el quinto, son dos cofres", doble.dia ~= nil and p.trabajo == "" and #sorteos == 2, `{doble.id}: {#sorteos}`)
	-- alguien del mismo nivel tiene el mismo
	local b, _, pb = listo("Beto", 72, 10)
	revisar("A otro de su nivel le toca el mismo", Trabajos.ofertas(10, 0, vencio(pb), HOY + 9)[1].id == Trabajos.ofertas(10, 3, vencio(p), HOY + 9)[1].id and atr(b, "Diario") == HOY + 9)
	J.sortear, J.darExp = sortear, dar
	-- el que apenas empieza no lo ve hasta que haya encargos
	local c = M.entrar("Cora", 73) robot(c) M.avanzar(12, function() return J.estado(c) ~= nil end) M.avanzar(1)
	M.remoto(c, "Mision", "tomar", 1) M.avanzar(0.4)
	revisar("Antes de vencer al Guardián no se puede tomar", J.estado(c).partida.trabajo == "", J.estado(c).partida.trabajo)
	-- basura guardada
	M.almacen.Reliquias_v1.User_91 = { datos = { version = 8, nivel = 9, diario = "ayer", trabajo = "caza|Momia|12|20833", trabajoVa = 40, vencidos = { JefePiedra = 1 } } }
	M.almacen.Reliquias_v1.User_92 = { datos = { version = 8, nivel = 9, diario = -7, vencidos = { JefePiedra = 1 } } }
	local x, y = M.entrar("Dora", 91), M.entrar("Eva", 92) M.avanzar(4)
	local px, py = J.estado(x).partida, J.estado(y).partida
	revisar("Un día guardado con basura es como si no hubiera hecho ninguno", px.diario == 0 and py.diario == 0 and px.trabajo == "caza|Momia|12|20833" and px.trabajoVa == 11, `{px.diario} {py.diario} {px.trabajo} {px.trabajoVa}`)
end

if PARTE == "tamanos" then
	local j, e, p = listo("Ana", 71, 45)
	local gui, malas, vistos = j.PlayerGui, {}, 0
	for dia = 0, 6 do -- los siete, en la pantalla más chica y en la del celular del dueño
		p.diario, p.trabajo = 0, ""
		M.HORA0 = MEDIANOCHE + dia * 86400 - M.tiempo() + 60
		servidor(function() J.publicar(e) end) M.avanzar(0.3)
		for _, tam in { { 640, 360 }, { 896, 414 }, { 1180, 820 } } do
			M.workspace.CurrentCamera.ViewportSize = M.v2(tam[1], tam[2]) M.avanzar(0.4)
			if not gui.Menu.Enabled then M.pulsar(j, "Menu") M.avanzar(0.5) M.tocarNombre(j, "Misiones") M.avanzar(0.3) end
			M.tocarNombre(j, "Seccion_encargos") M.avanzar(0.5)
			local c = gui.Menu:FindFirstChild("Oferta1", true)
			vistos += if c then 1 else 0
			for _, l in if c then c:GetDescendants() else {} do
				if l.ClassName == "TextLabel" and l.Text ~= "" and l.Font == M.Enum.Font.Oswald and not l.TextScaled then
					local ancho, alto = l.Size.X.Offset, l.Size.Y.Offset
					local pide = if l.TextWrapped then M.servicios.TextService:GetTextSize(l.Text, M.tamano(l) - M.letra, l.Font, M.v2(ancho, 1e5)).Y else 0
					if pide > alto + 1 or (not l.TextWrapped and M.ancho(l.Text, l.Font, M.tamano(l)) > ancho + 1) then table.insert(malas, `{tam[1]} día {dia}: «{l.Text}»`) end
				end
			end
		end
	end
	revisar("Los siete se leen completos en pantalla chica, celular y tableta", vistos == 21 and #malas == 0, `{vistos} vistos; {table.concat(malas, " · ", 1, math.min(4, #malas))}`)
end
fin()
