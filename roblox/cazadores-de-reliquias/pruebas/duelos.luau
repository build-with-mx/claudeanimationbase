-- Duelos en la zona roja: dos robots del mismo nivel, cada uno con UNA reliquia de la misma categoría, hasta que uno cae.
-- Aquí van unos cuantos, para comprobar que la pelea entre personas funciona de principio a fin. Quién le gana a quién se mide con
-- muchos más: `herramientas/simulador/medir_duelos.py` corre esta misma prueba con `parejas`, `veces`, `categoria` y `semilla`. Con `nivel2`,
-- `categoria2`, `rework2` y `reliquia2` el segundo es distinto del primero: así se mide qué puede hacer alguien nuevo contra un veterano.
-- Con `ping` (en segundos, ida y vuelta) pelean como por internet: cada uno ve al otro donde estaba hace un momento.
-- MINUTOS: 9
M.iniciar(FUENTES)
M.avanzar(1)
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Config, Hab, Botin = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades"), M.modulo("ReplicatedStorage/Compartido/Botin")
for _, x in Config.Enemigos do x.alerta = 0 end -- que nadie más se meta
local MIDE = M.datos.parejas ~= nil
local PAREJAS = string.split(M.datos.parejas or "Espada-Martillo+Hielo-Rayo+Arco-Fuego", "+")
local VECES, LIMITE = tonumber(M.datos.veces) or 2, 75
local function como(k, otro)
	return {
		nivel = tonumber(M.datos["nivel" .. k]) or otro.nivel, categoria = tonumber(M.datos["categoria" .. k]) or otro.categoria,
		rework = tonumber(M.datos["rework" .. k]) or otro.rework, reliquia = tonumber(M.datos["reliquia" .. k]) or otro.reliquia, -- el nivel de su reliquia
	}
end
local CENTRO, RUEDO = v3(0, 0, 300), 46

local s = (tonumber(M.datos.semilla) or 1) * 7919 % 53125
local function azar(de, a) -- siempre el mismo para la misma semilla
	s = (s * 171 + 11213) % 53125
	local n = s / 53125
	return if de then de + (a - de) * n else n
end

local function nuevo(nombre)
	local y = { j = M.entrar(nombre), golpes = {} }
	y.r = robot(y.j)
	return y
end
local a, b = nuevo("Ana"), nuevo("Beto")
a.es = como("", { nivel = 30, categoria = 4, rework = 1, reliquia = 50 })
b.es = como("2", a.es)
M.avanzar(3)
a.otro, b.otro = b, a
for _, y in { a, b } do
	y.e = preparar(y.j, y.es.nivel, {}, y.es.reliquia, 0)
	local ent = y.e.entidad
	ent.arma = function() return if Hab.Familias[y.familia].tipo == "arma" then y.familia else nil end -- lo que trae guardado no cuenta
	ent.elemento = function() return if Hab.Familias[y.familia].tipo == "poder" then y.familia else nil end
	local quita = ent.quitarVida
	ent.quitarVida = function(cuanto, ...) -- el que cae no muere: así el que sigue empieza luego luego
		if cuanto >= hum(y.j).Health then y.cayo = true else quita(cuanto, ...) end
	end
end
-- Al ver venir un ataque, a veces alcanza a esquivarlo.
local ejecutar = C.ejecutar
C.ejecutar = function(ent, familia, i, ...)
	for _, y in { a, b } do
		if y.e.entidad == ent then
			y.golpes[i] = (y.golpes[i] or 0) + 1
			if azar() < (if i > 1 then 0.5 else 0.07) then y.otro.esquiva = M.tiempo() + azar(0.2, 0.45) end
		end
	end
	return ejecutar(ent, familia, i, ...)
end
-- Cuántas veces usa cada ataque, cuántas le atina y cuánto quita. «1c» es el golpe de cerca de un poder; «r», los remates.
local cuenta = {} -- [familia][ataque] = { veces, atinó, quitó }
local function anota(familia, cual, k, n)
	cuenta[familia] = cuenta[familia] or {}
	local x = cuenta[familia][cual] or { 0, 0, 0 }
	cuenta[familia][cual] = x
	x[k] += n
end
local efecto, golpear = C.efecto, C.golpear
C.efecto = function(tipo, donde, datos)
	if tipo == "habilidad" and datos.quien then anota(datos.familia, if datos.cerca then "1c" else tostring(datos.indice), 1, 1) end
	return efecto(tipo, donde, datos)
end
local atino = {} -- [golpe] = ya se contó
C.golpear = function(ent, aQuien, base, golpe)
	local quito = golpear(ent, aQuien, base, golpe)
	for _, y in { a, b } do
		if quito > 0 and y.e and y.e.entidad == ent then
			local basico = golpe.fuerte or golpe.frena -- los golpes seguidos: el cuarto pega más
			local cual = (if basico then y.basicos else y.cuales)[string.format("%.3f", if golpe.fuerte then base / Config.Combo.Dano else base)] or "r"
			anota(y.familia, cual, 3, quito)
			if cual ~= "r" and not atino[golpe] then
				atino[golpe] = true
				anota(y.familia, cual, 2, 1)
			end
		end
	end
	return quito
end

local function trae(y, familia)
	y.familia = familia
	y.e.partida.reliquias[familia] = nil
	darReliquia(y.j, familia, y.es.categoria, y.es.reliquia, y.es.rework)
	y.abre = math.min(4, Config.ataquesAbiertos(y.es.categoria, y.es.reliquia))
	y.e.partida.abiertos[familia] = y.abre
	y.h, y.deLejos = {}, Hab.Familias[familia].tipo == "poder" or familia == "Arco"
	for i, h in Hab.Familias[familia].habilidades do y.h[i] = Botin.con(familia, h, y.es.categoria, y.es.rework) end
	y.cuales, y.basicos = {}, {} -- [lo que quita antes de todo] = qué ataque es
	for i = 4, 2, -1 do y.cuales[string.format("%.3f", y.h[i].dano)] = tostring(i) end
	local cerca = Hab.Familias[familia].cerca
	y.basicos[string.format("%.3f", y.h[1].dano)] = "1"
	if cerca then y.basicos[string.format("%.3f", Botin.con(familia, cerca, y.es.categoria, y.es.rework).dano)] = "1c" end
	atacar(y.j, 1, Hab.Familias[familia].tipo) -- la saca
end
local function lista(y, i, t)
	return i <= y.abre and t >= (y.e.recargas[if i == 1 then "Basico" else y.familia .. i] or 0) and y.e.energia >= y.h[i].energia
end
local function llega(y, i, d)
	local h = y.h[i]
	if i == 1 then return d < (if y.deLejos then 48 else h.alcance + 3) end
	if h.forma == "circulo" then return d < h.radio * 0.85 end
	if h.forma == "cono" then return d < h.alcance * 0.95 end
	if h.forma == "embestida" then return d < h.alcance + 3 end
	return d < math.min(h.alcance * 0.75, 46)
end
local function esquiva(y, hacia)
	hum(y.j).MoveDirection = if hacia.Magnitude > 0.1 then hacia.Unit else M.v3(1, 0, 0) -- encimados no hay hacia dónde
	M.pulsar(y.j, "Esquivar")
end
local function piensa(y, t)
	local pos, suyo = raiz(y.j).Position, raiz(y.otro.j).Position
	local hacia = plano(suyo - pos)
	local d = hacia.Magnitude
	local de = if d > 0.1 then hacia / d else v3(0, 0, 1)
	-- dónde quiere estar: rodeándolo a la distancia de su arma; con su ataque de alrededor listo, más cerca
	if t > y.voltea then y.lado, y.voltea = -y.lado, t + azar(0.8, 2.4) end
	local quiere = if y.deLejos then 24 else y.h[1].alcance * 0.7
	if y.deLejos then
		for i = 2, 4 do
			if y.h[i].forma == "circulo" and lista(y, i, t) and y.osado then quiere = y.h[i].radio * 0.6 end
		end
	end
	local meta = suyo - M.CFrame.Angles(0, math.rad(38 * y.lado), 0):VectorToWorldSpace(de) * quiere
	local fuera = plano(meta - CENTRO)
	if fuera.Magnitude > RUEDO then
		meta = CENTRO + fuera.Unit * RUEDO
		if t > y.orilla then y.lado, y.orilla = -y.lado, t + 1.5 end
	end
	y.r.destino, y.r.cerca = v3(meta.X, 0, meta.Z), 1.5
	if y.esquiva and t >= y.esquiva then
		y.esquiva = nil
		if y.e.energia >= Config.Esquivar.Costo then
			esquiva(y, de:Cross(v3(0, y.lado, 0)))
			return
		end
	end
	if t < y.calma then return end
	if not y.deLejos and d > 18 and t > y.brinca then -- a alcanzarlo
		y.brinca = t + azar(0.8, 1.8)
		mirar(y.j, suyo)
		if t > y.paso and y.e.energia > 20 then
			y.paso = t + Config.PasoVeloz.Espera + 0.3
			M.pulsar(y.j, "PasoVeloz")
			return
		elseif y.e.energia > 45 then
			esquiva(y, de)
			return
		end
	end
	for i = 4, 1, -1 do
		if lista(y, i, t) and llega(y, i, d) then
			mirar(y.j, suyo)
			M.pulsar(y.j, if i == 1 then "Basico" else "Ataque" .. i)
			y.calma = t + azar(0.08, 0.24)
			return
		end
	end
end
-- Un duelo. Devuelve quién ganó (1, 2 o 0 = se acabó el tiempo), cuánto duró y qué tanta vida le quedó al que ganó.
local function duelo(vez)
	local gira = azar(0, 2 * math.pi)
	for k, y in { a, b } do
		local x = CENTRO + v3(math.cos(gira), 0, math.sin(gira)) * (if k == 1 then 16 else -16)
		teletransportar(y.j, x.X, x.Z)
	end
	M.avanzar(1.3)
	local t = M.tiempo()
	for _, y in { a, b } do
		local ent = y.e.entidad
		hum(y.j).Health = hum(y.j).MaxHealth
		y.e.energia, y.cayo, y.esquiva = 1000, false, nil
		M.avanzar(0.06) -- la recarga la deja en su tope
		table.clear(y.e.recargas)
		ent.invulnerable, ent.arde, ent.lento, ent.sinControl = 0, 0, 0, 0
		y.lado, y.voltea, y.orilla, y.calma, y.brinca, y.paso, y.osado = if azar() < 0.5 then 1 else -1, t + azar(0.4, 2), 0, t + azar(0.1, 0.5), 0, t + azar(1, 4), true
	end
	t = M.tiempo()
	while M.tiempo() - t < LIMITE and not a.cayo and not b.cayo and #M.errores == 0 do
		local ahora = M.tiempo()
		for _, y in (if vez % 2 == 0 then { a, b } else { b, a }) do piensa(y, ahora) end
		M.avanzar(0.1)
	end
	local dura = M.tiempo() - t
	for _, y in { a, b } do y.r.destino = nil end
	if a.cayo == b.cayo then return 0, dura, 0 end
	local gano = if b.cayo then a else b
	return if b.cayo then 1 else 2, dura, hum(gano.j).Health / hum(gano.j).MaxHealth
end

-- Que no quede nada de la pelea anterior: con un golpe reciente, o todavía ardiendo, el juego no deja cambiar de arma.
local function separa()
	teletransportar(a.j, CENTRO.X + 34, CENTRO.Z)
	teletransportar(b.j, CENTRO.X - 34, CENTRO.Z)
	M.avanzar(3)
	for _, y in { a, b } do y.e.entidad.arde = 0 end
	M.avanzar(0.6)
end

for k, x in PAREJAS do
	local uno, dos = table.unpack(string.split(x, "-"))
	if k > 1 then separa() end
	trae(a, uno) trae(b, dos)
	M.avanzar(1)
	local terminaron, segundos = 0, 0
	for vez = 1, VECES do
		local quien, dura, queda = duelo(vez)
		if MIDE then print(string.format("DUELO %s %s %d %.1f %.2f", uno, dos, quien, dura, queda)) end
		terminaron += if quien > 0 then 1 else 0
		segundos += dura / VECES
	end
	if not MIDE then
		revisar(`{uno} contra {dos}: alguien gana, ni de un golpe ni en un siglo`, terminaron == VECES and segundos > 5, string.format("%.0f s", segundos))
	end
end
if MIDE then
	for familia, suyos in cuenta do
		for cual, x in suyos do print(string.format("ATAQUE %s %s %d %d %.0f", familia, cual, x[1], x[2], x[3])) end
	end
end
if not MIDE then
	for k, y in { a, b } do revisar(`(el robot {k} usa sus cuatro ataques)`, y.golpes[1] and y.golpes[2] and y.golpes[3] and y.golpes[4]) end
end
fin()
