-- Lo que lanzas va adonde tu rival VA a estar, no a donde estaba: quien corre derecho recibe el tiro; quien esquiva, no.
M.iniciar(FUENTES)
M.avanzar(1)
local Config, C = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ServerScriptService/Juego/Combate")
local J, Remotos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Remotos")
for _, x in Config.Enemigos do x.alerta = 0 end -- que nadie más se meta
local a, b = M.entrar("Ana"), M.entrar("Beto")
robot(a)
local corredor = robot(b)
M.avanzar(3)
local ea = preparar(a, 30, { "Arco|4", "Fuego|4", "Runas|4", "Hielo|4" }, 50, 0)
local eb = preparar(b, 30, { "Espada|4" }, 50, 0)
eb.entidad.quitarVida = function() end -- que aguante todo
local tiro, toco = nil, 0
local ejecutar, golpear = C.ejecutar, C.golpear
C.ejecutar = function(ent, f, i, r, fuerza, dir, p, ...)
	if ent == ea.entidad then tiro = { f = f, i = i, dir = dir, p = p } end
	return ejecutar(ent, f, i, r, fuerza, dir, p, ...)
end
C.golpear = function(ent, aQuien, base, golpe)
	local quito = golpear(ent, aQuien, base, golpe)
	if ent == ea.entidad and aQuien == eb.entidad and quito > 0 then toco += 1 end
	return quito
end
local function adelanta(n) -- en el servidor y en la pantalla de Ana
	Config.Golpe.Adelanta = n
	M.lanzarEn(a, function() M.modulo("ReplicatedStorage/Compartido/Config").Golpe.Adelanta = n end)
end
local function elige(familia) -- la trae en la mano
	local poder = M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[familia].tipo == "poder"
	M.lanzarEn("servidor", function()
		if poder then ponerPoder(a, familia) else ea.partida.arma = familia J.publicar(ea) end
	end)
	M.avanzar(0.3)
	atacar(a, 1, if poder then "poder" else "arma")
	M.avanzar(0.6)
end
-- Beto corre de lado a `lejos` studs y Ana le tira cuando lleva `cuando` segundos corriendo. Devuelve si le dio y qué tanto se adelantó.
local function tirar(familia, i, lejos, cuando, luego)
	corredor.destino = nil
	teletransportar(a, 0, 300)
	teletransportar(b, -24, 300 - lejos)
	M.avanzar(1.2)
	table.clear(ea.recargas)
	table.clear(eb.recargas)
	M.lanzarEn("servidor", function() Remotos.NoSalio:FireClient(a, familia .. i) end) -- también en su pantalla está listo
	ea.energia, eb.energia = 1000, 1000
	local ent = eb.entidad
	ent.invulnerable, ent.sinControl, ent.aturdido, ent.lento, ent.arde = 0, 0, 0, 0, 0
	if cuando > 0 then corredor.destino, corredor.cerca = v3(40, 0, 300 - lejos), 1 end
	M.avanzar(cuando)
	mirar(a, raiz(b).Position)
	tiro, toco = nil, 0
	local antes = raiz(b).Position
	M.pulsar(a, if i == 1 then "Basico" else "Ataque" .. i)
	if luego then luego() end
	M.avanzar(1.5)
	if not tiro then return false, 0 end
	-- a dónde cae si es en un punto; si sale volando, por dónde pasa a la distancia a la que iba Beto
	local por = if plano(tiro.p - raiz(a).Position).Magnitude > 1 then tiro.p.X else raiz(a).Position.X + tiro.dir.X / math.abs(tiro.dir.Z) * lejos
	return toco > 0, por - antes.X
end
local function cuantos(familia, i, lejos)
	local dio, suma = 0, 0
	for _, cuando in { 0.6, 0.8, 1 } do
		local si, adelanto = tirar(familia, i, lejos, cuando)
		dio += if si then 1 else 0
		suma += adelanto / 3
	end
	return dio, suma
end

-- (los dos últimos son tan anchos que ya le daban)
for n, x in { { "Arco", 1, 34, "la flecha" }, { "Arco", 2, 34, "la flecha perforante" }, { "Fuego", 1, 32, "la brasa" }, { "Fuego", 4, 32, "el meteoro" }, { "Runas", 1, 30, "la piedra" }, { "Runas", 2, 30, "el sello" }, { "Hielo", 2, 28, "la fila de picos" } } do
	local familia, i, lejos, que = table.unpack(x)
	elige(familia)
	adelanta(1)
	local dio, adelanto = cuantos(familia, i, lejos)
	revisar(`{familia}: {que} le da a quien corre de lado a {lejos} studs`, dio == 3 and adelanto > 0.5, string.format("%d de 3, %.1f studs adelante", dio, adelanto))
	if n <= 5 then
		adelanta(0)
		local antes = cuantos(familia, i, lejos)
		revisar("  (apuntando a donde está, no le daba)", antes == 0, `{antes} de 3`)
		adelanta(1)
	end
end

elige("Arco")
local dio, adelanto = tirar("Arco", 1, 34, 0)
revisar("A quien está quieto se le apunta derecho", dio and math.abs(adelanto) < 0.1, string.format("%.2f studs", adelanto))
-- Un tramposo manda un instante una posición imposible: a quien le tira, poco después, no se le echa a perder el tiro.
local tarda, bien = M.avanzar, 0
for _, luego in { 0.12, 0.22, 0.32, 0.42 } do
	M.avanzar = function(seg)
		if seg ~= 0 then return tarda(seg) end -- `tirar` espera 0 justo antes de disparar
		local aqui = raiz(b).d.p.CFrame
		raiz(b).d.p.CFrame = M.CFrame.new(0 / 0, 0 / 0, 0 / 0)
		tarda(0.12)
		raiz(b).d.p.CFrame = aqui
		tarda(luego)
	end
	dio, adelanto = tirar("Arco", 1, 34, 0)
	M.avanzar = tarda
	if tiro and dio and math.abs(adelanto) < 0.1 then bien += 1 end
end
revisar("Una posición imposible no echa a perder el tiro", bien == 4, `{bien} de 4`)
local esquivo = 0
for _, cuando in { 0.6, 0.8, 1 } do
	local si = tirar("Arco", 1, 34, cuando, function()
		M.avanzar(0.06)
		corredor.destino = nil
		hum(b).MoveDirection = v3(-1, 0, 0) -- se regresa
		M.pulsar(b, "Esquivar")
	end)
	esquivo += if si then 0 else 1
end
revisar("Quien esquiva a tiempo se salva", esquivo == 3, `{esquivo} de 3`)
local _, cerca = tirar("Arco", 1, 34, 0.8)
M.ping = 0.2
local _, conRetraso = tirar("Arco", 1, 34, 0.8)
M.ping = 0
revisar("Con mala conexión se adelanta más", conRetraso - cerca > 2 and conRetraso - cerca < 7, string.format("%.1f → %.1f", cerca, conRetraso))

-- Lo grande no tiene que darle con el mero centro: una bola de fuego que pasa a 4 studs revienta. Una flecha a esa distancia, no.
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local function pasa(familia, i, aUnLado)
	corredor.destino = nil
	teletransportar(a, 0, 300) teletransportar(b, aUnLado, 270)
	M.avanzar(1.2)
	eb.entidad.invulnerable, toco = 0, 0
	M.lanzarEn("servidor", function() C.ejecutar(ea.entidad, familia, i, 4, 1, v3(0, 0, -1), v3(0, 0, 240), 0) end)
	M.avanzar(1.3)
	return toco > 0
end
revisar("La bola de fuego revienta si pasa a 4 studs de alguien, y a 8 sigue de largo", pasa("Fuego", 2, 4) and not pasa("Fuego", 2, 8), `la roza a {Hab.roza(Hab.Familias.Fuego.habilidades[2])}`)
revisar("El orbe también", pasa("Sombra", 2, 5) and not pasa("Sombra", 2, 9), `lo roza a {Hab.roza(Hab.Familias.Sombra.habilidades[2])}`)
revisar("Una flecha tiene que darle de verdad", pasa("Arco", 1, 1) and not pasa("Arco", 1, 5.5))

-- De cerca, el poder pega con su arma: ese golpe va derecho a donde está.
elige("Fuego")
tirar("Fuego", 1, 7, 1.15)
revisar("De cerca no se adelanta", tiro ~= nil and toco > 0, tiro and string.format("dirección (%.2f, %.2f)", tiro.dir.X, tiro.dir.Z))
fin()
