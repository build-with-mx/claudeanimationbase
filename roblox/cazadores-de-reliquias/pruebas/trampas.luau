-- Un tramposo puede mandarle al servidor lo que quiera: textos enormes, tablas, números imposibles, cosas de otra gente, mil veces seguidas…
-- Nada de eso debe romper el juego ni darle ventaja.
-- PARTES: parte=basura | parte=lejos | parte=rafagas | parte=cuerpo
-- MINUTOS: 4
local D = M.datos
local parte = D.parte or "basura"
M.iniciar(FUENTES)
M.avanzar(1)
local J, Combate = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Config, Hab = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local NAN, INF = 0 / 0, math.huge
local a, b = M.entrar("Ana"), M.entrar("Beto") -- Ana hace trampa; Beto juega limpio
robot(a) robot(b)
M.avanzar(6)
local ea, eb = J.estado(a), J.estado(b)

-- Todos los canales que el servidor escucha: si mañana hay otro, también entra.
local CANALES = {}
for _, x in M.servicios.ReplicatedStorage.Remotos:GetChildren() do
	for _, o in M.oyentes(x) do
		if o.cual == "OnServerEvent" then table.insert(CANALES, x.Name) end
	end
end
table.sort(CANALES)

-- Lo que alguien tiene, en un texto que se puede comparar.
local function cuenta(e)
	local partes = {}
	local function anota(k, v)
		if type(v) == "table" then
			local ks = {}
			for x in v do table.insert(ks, x) end
			table.sort(ks, function(p, q) return tostring(p) < tostring(q) end)
			for _, x in ks do anota(k .. "." .. tostring(x), v[x]) end
		else
			table.insert(partes, k .. "=" .. tostring(v))
		end
	end
	for _, k in { "nivel", "exp", "puntos", "atributos", "monedas", "reliquias", "finales", "poder", "proximoCambio", "consumibles", "experiencia", "abiertos", "reworks", "esencias",
		"equipo", "puesto", "runas", "ranuras", "cofres", "infernales", "victorias", "vencidos", "prueba" } do
		anota(k, e.partida[k])
	end
	return partes
end
local function distinto(antes, luego)
	local ya, r = {}, {}
	for _, x in antes do ya[x] = true end
	for _, x in luego do if not ya[x] then table.insert(r, x) end end
	return table.concat(r, " · ")
end
-- Lo que el servidor manda a dibujar debe traer puros números de verdad: con un NaN, los aparatos de los demás fallan.
local malos = {}
local efecto = Combate.efecto
local function sano(x, donde)
	if type(x) == "number" then
		if x ~= x or math.abs(x) == INF then malos[donde] = tostring(x) end
	elseif M.tipoDe(x) == "Vector3" then
		for _, c in { "X", "Y", "Z" } do sano(x[c], donde) end
		if string.sub(donde, -4) == ".dir" and math.abs(x.Magnitude - 1) > 0.01 then malos[donde] = `mide {x.Magnitude}` end
	elseif type(x) == "table" and getmetatable(x) == nil then
		for k, v in x do sano(v, donde .. "." .. tostring(k)) end
	end
end
Combate.efecto = function(tipo, cerca, datos)
	sano(cerca, tipo) sano(datos, tipo)
	return efecto(tipo, cerca, datos)
end
local function losMalos()
	local r = {}
	for k, v in malos do table.insert(r, `{k} {v}`) end
	return table.concat(r, " · ")
end

if parte == "basura" then
	-- con de todo: así cada petición llega lo más adentro posible
	preparar(a, 30, { "Espada|3", "Fuego|3", "Dragon|3" }, 30, 1)
	preparar(b, 20, { "Lanza|3" }, 20, 0)
	ea.partida.monedas, ea.partida.esencias = 50000, 500
	ea.partida.runas.JefePiedra = 1
	ea.partida.equipo["cabeza|JefePiedra"] = 1
	teletransportar(a, -170, 100) teletransportar(b, -160, 100)
	M.avanzar(2)
	revisar("Se prueban todos los canales", #CANALES >= 19, table.concat(CANALES, " "))
	local NADA = {}
	local RAROS = {
		NADA, true, false, 0, 1, 2, 3, 4, 5, -1, 1.5, 2 ^ 31, 1e308, -1e308, NAN, INF, -INF,
		"", "Espada", "Fuego", "Dragon", "Lanza", "__index", "Nivel", "Monedas", "Vida", "cabeza", "JefePiedra", "meme", "musica", "todo", "monedas", "nivel", "reliquia",
		string.rep("x", 200000), "Espada\0", "\255\254", "💥", {}, { 1, 2, 3 }, { a = 1 }, { { { {} } } },
		v3(0, 0, 0), v3(NAN, NAN, NAN), v3(INF, 0, 0), v3(1e200, 0, -1e200), v3(0, 1e30, 0), v3(-160, 3, 100), M.CFrame.new(), M.CFrame.new(NAN, 0, 0), M.Color3.new(1, 0, 0),
		b, raiz(b), M.workspace, M.workspace.Mapa, a,
	}
	local antesA, antesB = cuenta(ea), cuenta(eb)
	local semilla = 7
	local function azar(n) semilla = (semilla * 1103515245 + 12345) % 2147483648 return math.floor(semilla / 65536) % n + 1 end
	local van = 0
	-- Un ejemplo de cada petición como la manda el juego. Se le cambia un dato a la vez: así la basura llega hasta el fondo.
	local aqui = v3(-160, 3, 90)
	local BUENAS = {
		Mision = { "hablar" },
		Usar = { "Espada", 1, aqui, 1 }, Esquivar = { "Esquivar" }, Saltar = {}, PasoVeloz = { aqui }, Cambiar = {}, Equipar = { "Espada" }, Casillas = { true },
		UsarObjeto = { "PocionVida" }, Vincular = { "Fuego" }, Mejorar = { "Espada", 1 }, Evolucionar = { "Espada" }, SubirAtributo = { "Vida" }, Comprar = { "PocionVida" },
		ComprarPase = { "Dragon" }, ComprarProducto = { "Monedas1" }, Ponerse = { "cabeza", "JefePiedra" }, Ajustar = { "Musica", true }, Jalar = { true }, Runa = { 1, "JefePiedra" }, Mascota = { "JefePiedra" }, Probar = { "monedas", 5 },
		Fiesta = { "invitar", b.UserId },
	}
	local faltan = {}
	for _, canal in CANALES do if not BUENAS[canal] then table.insert(faltan, canal) end end
	revisar("Hay un ejemplo bueno de cada petición", #faltan == 0, table.concat(faltan, " "))
	local function manda(canal, ...)
		local args = table.pack(...)
		for i = 1, args.n do if args[i] == NADA then args[i] = nil end end
		M.remoto(a, canal, table.unpack(args, 1, args.n))
		van += 1
		if van % 40 == 0 then M.avanzar(0.05) end
	end
	for _, canal in CANALES do
		manda(canal)
		local buena = BUENAS[canal] or {}
		for i = 1, math.max(1, #buena) do
			for _, x in RAROS do
				local t = table.clone(buena)
				t[i] = x
				-- sin esperas ni cansancio: que nada la detenga antes de tiempo
				ea.energia = 100
				table.clear(ea.ultima) table.clear(ea.recargas)
				manda(canal, table.unpack(t, 1, math.max(1, #buena)))
				if canal == "Usar" or canal == "PasoVeloz" then M.avanzar(0.04) end
			end
		end
		for _ = 1, 160 do
			local t, n = {}, azar(5)
			for i = 1, n do t[i] = RAROS[azar(#RAROS)] end
			manda(canal, table.unpack(t, 1, n))
		end
		M.avanzar(0.3)
	end
	M.avanzar(3)
	revisar("Ninguna basura rompe nada en el servidor", #M.errores == 0, `{van} mensajes`)
	local cambioA, cambioB = distinto(antesA, cuenta(ea)), distinto(antesB, cuenta(eb))
	-- lo único que sí puede: ponerse lo suyo y mover sus ajustes
	cambioA = string.gsub(cambioA, "puesto%.cabeza=JefePiedra", "")
	cambioA = string.gsub(cambioA, "ranuras%.%d=JefePiedra", "")
	cambioA = string.gsub(cambioA, "[ ·]+", " ")
	revisar("Ni gana nada con ella", cambioA == "" or cambioA == " ", cambioA)
	revisar("Ni le quita nada a otro", cambioB == "" and vivo(b) and hum(b).Health >= hum(b).MaxHealth * 0.99, cambioB)
	revisar("A los demás no les llega ningún número imposible", next(malos) == nil, losMalos())
	local raro = {}
	for _, j in { a, b } do
		for k, v in j:GetAttributes() do
			if type(v) == "number" and (v ~= v or math.abs(v) == INF) then table.insert(raro, k) end
		end
	end
	revisar("Sus datos a la vista son números normales", #raro == 0, table.concat(raro, " "))
	local usos = contarUsos()
	M.avanzar(3)
	atacar(a, 1) M.avanzar(1) atacar(b, 1) M.avanzar(1)
	revisar("Y los dos siguen jugando", usos(a) > 0 and usos(b) > 0 and vivo(a) and vivo(b))
elseif parte == "lejos" then
	preparar(a, 40, { "Espada|3", "Fuego|3", "Hielo|3", "Rayo|3" }, 50, 0)
	local p = ea.partida
	p.monedas, p.esencias, p.proximoCambio = 1e6, 1000, 0
	local function pedir(que)
		local antes = cuenta(ea)
		for _, x in que do M.remoto(a, table.unpack(x)) M.avanzar(0.6) end
		return distinto(antes, cuenta(ea))
	end
	local COMPRAS = {
		{ "Comprar", "CofreComun" }, { "Comprar", "PocionVida" }, { "Comprar", "ReiniciarPuntos" }, { "Mejorar", "Espada", 1 }, { "Mejorar", "Espada", 2 }, { "Evolucionar", "Espada" },
		{ "Vincular", "Hielo" }, { "Vincular", "Rayo" },
	}
	teletransportar(a, -170, 100) M.avanzar(1)
	local salio = pedir(COMPRAS)
	revisar("Desde lejos no compra, no mejora y no cambia de poder", salio == "", salio)
	teletransportar(a, 0, 40) M.avanzar(1)
	p.monedas, p.esencias = 0, 0
	salio = pedir(COMPRAS)
	revisar("Sin monedas tampoco", salio == "", salio)
	-- muchas compras en el mismo instante: paga cada una y no se pasa del tope
	p.monedas = 1000
	local tenia = p.consumibles.PocionVida or 0
	for _ = 1, 300 do M.remoto(a, "Comprar", "PocionVida") end
	M.avanzar(1)
	local lleva = (p.consumibles.PocionVida or 0) - tenia
	revisar("Trescientas compras a la vez: sólo cuenta la primera", lleva == 1 and p.monedas == 1000 - Config.Objetos.PocionVida.precio, `{lleva} compradas, {p.monedas} monedas`)
	-- una poción para cien tragos
	M.lanzarEn("servidor", function() J.darConsumible(a, "PocionVida", 1 - p.consumibles.PocionVida) end)
	if p.consumibles.PocionVida ~= 1 then p.consumibles.PocionVida = 1 end
	teletransportar(a, -170, 100) M.avanzar(0.5)
	ea.entidad.golpeado = M.tiempo() + 60 -- que no se cure sola
	hum(a).Health = hum(a).MaxHealth * 0.1
	for _ = 1, 100 do M.remoto(a, "UsarObjeto", "PocionVida") end
	M.avanzar(1)
	local parteDeVida = hum(a).Health / hum(a).MaxHealth
	revisar("Una sola poción cura una sola vez", p.consumibles.PocionVida == 0 and parteDeVida < 0.55, `queda {p.consumibles.PocionVida}, vida {math.floor(parteDeVida * 100)} %`)
	-- puntos que no tiene, atributos que no existen, lugares de runa que no le tocan
	p.puntos = 0
	local antes = cuenta(ea)
	for _, x in { "Vida", "Arma", "Suerte", "nivel" } do M.remoto(a, "SubirAtributo", x) M.avanzar(0.1) end
	p.puntos, p.atributos.Vida = 5, Config.TopeAtributo
	M.remoto(a, "SubirAtributo", "Vida") M.avanzar(0.2)
	revisar("No sube atributos sin puntos ni pasa del tope", p.puntos == 5 and p.atributos.Vida == Config.TopeAtributo)
	p.puntos = 0
	for _, x in { { 1, "JefeDios" }, { 9, "JefePiedra" }, { 0, "JefePiedra" }, { 1.5, "JefePiedra" } } do M.remoto(a, "Runa", x[1], x[2]) M.avanzar(0.2) end
	M.remoto(a, "Ponerse", "cabeza", "JefeDios") M.remoto(a, "Ponerse", "zapatos", "") M.avanzar(0.2)
	local cambio = string.gsub(distinto(antes, cuenta(ea)), "atributos%.Vida=%d+", "")
	revisar("Ni se pone runas o equipo que no ganó", cambio == "", cambio)
	-- lo del dueño y lo que se paga
	antes = cuenta(ea)
	for _, x in { "todo", "nivel", "monedas", "objetos", "equipo", "reliquia", "runa", "cofres", "jefes", "volver", "cero" } do M.remoto(a, "Probar", x, 50, 50) M.avanzar(0.15) end
	for id in Config.Pases do M.remoto(a, "ComprarPase", id) M.avanzar(1.1) end
	for _, id in { "Monedas1", "Monedas3", "Equipo_cabeza_JefePiedra", "Equipo_espalda_JefeDios", "Pase_Dragon" } do M.remoto(a, "ComprarProducto", id) M.avanzar(1.1) end
	cambio = distinto(antes, cuenta(ea))
	revisar("Las ayudas del dueño y lo que se vende con Robux no son para cualquiera", cambio == "" and atr(a, "Prueba") ~= "todo", cambio)
	-- los letreros, apretados desde el otro lado del mapa
	local aqui = raiz(a).Position
	antes = cuenta(ea)
	local cuantos = 0
	for _, x in M.servicios.Workspace:GetDescendants() do
		if x.d.clase == "ProximityPrompt" and (x.Parent.Position - aqui).Magnitude > 60 then
			cuantos += 1
			M.lanzarEn("servidor", function() x.Triggered:Fire(a) end)
			M.avanzar(0.1)
		end
	end
	M.avanzar(3)
	for _ = 1, 30 do M.remoto(a, "Jalar", true) M.avanzar(0.05) end
	cambio = distinto(antes, cuenta(ea))
	revisar("Los letreros no obedecen desde lejos", cuantos >= 15 and cambio == "" and plano(raiz(a).Position - aqui).Magnitude < 5 and atr(a, "Jalando") == nil, `{cuantos} letreros; se movió {math.floor(plano(raiz(a).Position - aqui).Magnitude)}`)
elseif parte == "rafagas" then
	-- los mismos dos, con lo mismo: Beto aprieta sus botones y Ana manda sesenta mensajes por segundo
	for _, j in { a, b } do preparar(j, 30, { "Espada|3", "Fuego|3" }, 40, 0) end
	teletransportar(a, -170, 100) teletransportar(b, 170, 100)
	M.avanzar(3)
	-- Cuánto pega cada quien: el daño de sus ataques. (El último golpe de la cadena descansa más y pega más: por eso no basta con contarlos.)
	local pega = { [a] = 0, [b] = 0 }
	local ejecutar = Combate.ejecutar
	Combate.ejecutar = function(ent, familia, indice, rareza, fuerza, dir, punto, rework, combo)
		if pega[ent.jugador] then pega[ent.jugador] += Hab.Familias[familia].habilidades[indice].dano * (if combo == Config.Combo.Golpes then Config.Combo.Dano else 1) end
		return ejecutar(ent, familia, indice, rareza, fuerza, dir, punto, rework, combo)
	end
	atacar(b, 1, "arma") M.avanzar(1.5) -- que traiga la espada en la mano
	local function compara(nombre, limpio, tramposo, segundos, margen)
		for _, e in { ea, eb } do
			e.energia = 100 e.ultima = {} e.recargas = {}
		end
		pega[a], pega[b] = 0, 0
		local fin_ = M.tiempo() + segundos
		while M.tiempo() < fin_ do
			tramposo()
			limpio()
			M.avanzar(1 / 30)
		end
		revisar(nombre, pega[a] <= pega[b] * (margen or 1.12) + 10 and pega[b] > 0, `con trampas {math.floor(pega[a])} de daño, limpio {math.floor(pega[b])}`)
	end
	local cerca = v3(-170, 3, 80)
	compara("Golpear sesenta veces por segundo no pega más", function() M.pulsar(b, "Basico") end, function()
		for k = 1, 2 do M.remoto(a, "Usar", "Espada", 1, cerca, k) end
	end, 20)
	compara("Golpear con el arma y con el poder a la vez tampoco", function() M.pulsar(b, "Basico") end, function()
		M.remoto(a, "Usar", "Espada", 1, cerca) M.remoto(a, "Usar", "Fuego", 1, cerca)
	end, 20)
	-- Beto usa sus especiales y cambia de mano cada tanto, sin pensarlo mucho; Ana los manda todos en cada cuadro: nunca se le va un instante
	local turno = 0
	compara("Mandar los ocho ataques a la vez tampoco", function()
		turno += 1
		for i = 4, 1, -1 do atacar(b, i) end
		if turno % 40 == 0 then M.pulsar(b, "Cambiar") end
	end, function()
		for i = 4, 1, -1 do M.remoto(a, "Usar", "Espada", i, cerca) M.remoto(a, "Usar", "Fuego", i, cerca) end
	end, 24, 1.35)
	-- esquivar sin parar: ni con energía de sobra lo hace intocable
	local intocable, cuadros = 0, 0
	for _ = 1, 12 * 30 do
		ea.energia = 100
		M.remoto(a, "Esquivar", "Esquivar") M.remoto(a, "Saltar")
		M.avanzar(1 / 30)
		cuadros += 1
		if M.tiempo() < ea.entidad.ruedaJ then intocable += 1 end
	end
	revisar("Esquivar sin parar no lo hace intocable para otros jugadores", intocable / cuadros < 0.35 and intocable > 0, `{math.floor(intocable / cuadros * 100)} % del tiempo`)
	ea.energia = 100
	for _ = 1, 6 * 30 do M.remoto(a, "Esquivar", "Esquivar") M.avanzar(1 / 30) end
	revisar("Y le cuesta energía", ea.energia < 75, math.floor(ea.energia))
	-- el paso veloz, también a su tiempo y a su distancia
	local pasos, viajes = 0, ea.viajes
	for _ = 1, 20 * 10 do
		local antes = raiz(a).Position
		M.remoto(a, "PasoVeloz", antes + v3(500, 0, 0))
		ea.energia = 100
		M.avanzar(0.1)
		if ea.viajes > viajes then
			viajes = ea.viajes
			pasos += 1
			local salto = plano(raiz(a).Position - antes).Magnitude
			if salto > Config.PasoVeloz.Alcance + 6 then pasos += 100 end
		end
	end
	revisar("El paso veloz sale cuando toca y llega hasta donde llega", pasos >= 1 and pasos <= 20 / (Config.PasoVeloz.Espera - 0.1) + 1, pasos)
	revisar("Nada falló", #M.errores == 0 and next(malos) == nil, losMalos())
elseif parte == "cuerpo" then
	-- apunta a lugares fuera del mundo
	preparar(a, 30, { "Espada|3", "Fuego|3" }, 40, 0)
	teletransportar(a, -170, 100) M.avanzar(2)
	local usos = contarUsos()
	for _, p in { v3(1e200, 0, 0), v3(1e39, 3, -1e39), v3(9e4, 3, 9e4), v3(-170, -9e4, 100), v3(-170, 3, 100), v3(-170 + 1e-20, 3, 100) } do
		for i = 1, 4 do
			ea.energia = 100
			M.remoto(a, "Usar", "Espada", i, p) M.avanzar(0.4)
			M.remoto(a, "Usar", "Fuego", i, p) M.avanzar(0.4)
		end
		M.remoto(a, "PasoVeloz", p)
		table.clear(ea.ultima) table.clear(ea.recargas)
		M.avanzar(1.5)
	end
	revisar("Apuntar fuera del mundo no manda números imposibles a nadie", next(malos) == nil and usos(a) > 10, `{usos(a)} ataques {losMalos()}`)
	-- un cuerpo en ningún lado: no se queda de fantasma
	teletransportar(a, -170, 100) M.avanzar(2.5)
	local buena = raiz(a).CFrame
	raiz(a).d.p.CFrame = M.CFrame.new(NAN, NAN, NAN)
	M.avanzar(2)
	local aguanta = hum(a).Health > 0
	raiz(a).d.p.CFrame = buena
	M.avanzar(2)
	revisar("Un tropezón de dos segundos se perdona", aguanta and vivo(a))
	raiz(a).d.p.CFrame = M.CFrame.new(NAN, NAN, NAN)
	M.avanzar(6)
	local cayo = hum(a) == nil or hum(a).Health <= 0
	M.avanzar(8)
	local p = J.posicion(a)
	revisar("Quien se queda en ningún lado cae y reaparece en el refugio", (cayo or p ~= nil) and p ~= nil and Config.dentro(Config.Pueblo, p), p)
	raiz(a).d.p.CFrame = M.CFrame.new(1e30, 3, 0)
	M.avanzar(14)
	p = J.posicion(a)
	revisar("Lo mismo con una posición gigantesca", p ~= nil and math.abs(p.X) < 1000, p)
	-- y con eso no se sale de la pelea con un jefe
	local Cortinas = M.modulo("ServerScriptService/Juego/Cortinas")
	ea.entidad.invulnerable = 1e9
	teletransportar(a, 0, -600)
	M.avanzar(6)
	local preso = Cortinas.con(a)
	raiz(a).d.p.CFrame = M.CFrame.new(NAN, NAN, NAN)
	M.avanzar(1)
	raiz(a).d.p.CFrame = M.CFrame.new(0, 3, -440) -- afuera de la entrada
	M.avanzar(Config.Cortina.Fuga + 1.5)
	p = J.posicion(a)
	revisar("Ni se escapa de la cortina de un jefe", preso == "JefePiedra" and Cortinas.con(a) == "JefePiedra" and p ~= nil and p.Z < -480, `{preso} {p}`)
	revisar("Nada falló", #M.errores == 0, #M.errores)
end
fin()
