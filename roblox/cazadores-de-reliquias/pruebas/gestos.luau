-- El gesto con el que el cuerpo remata en el Rework II: uno por reliquia, a tiempo con su figura gigante y sin quitarte el control.
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local c = j.d.p.Character
local PASO = 1 / 30
local function un() M.avanzar(PASO - 1e-4) end
local A
M.lanzarEn(j, function() A = M.modulo("Players/Ana/PlayerScripts/Animaciones") end)

-- Las articulaciones como las ve Ana, y dónde queda cada pieza vista desde el centro del cuerpo.
local function juntas()
	local t = {}
	for _, h in c.d.rig do
		local q = h.junta.d
		local mio = q.loc and q.loc[j] or {}
		t[q.p.Name] = mio.Transform or q.p.Transform
	end
	return t
end
local function piezas(t)
	local lugar = { HumanoidRootPart = M.CFrame.new() }
	for _, h in c.d.rig do
		lugar[h.pieza.d.p.Name] = lugar[h.de.d.p.Name] * h.c0 * t[h.junta.d.p.Name] * h.c1
	end
	return lugar
end
local function bajo(t)
	local p, y = piezas(t), math.huge
	for _, n in { "LeftFoot", "RightFoot", "LeftHand", "RightHand", "Head" } do y = math.min(y, p[n].y) end
	return y
end
local function grados(a, b)
	local _, ang = (a:Inverse() * b):ToAxisAngle()
	return math.deg(math.abs(ang))
end
local function lejos(a, b) -- qué tan distintas son dos posturas, de la cintura para arriba
	return grados(a.RightShoulder, b.RightShoulder) + grados(a.LeftShoulder, b.LeftShoulder) + grados(a.Waist, b.Waist)
end
local function ponte(x, z)
	r.destino = nil
	teletransportar(j, x, z)
	mirar(j, v3(x, 3, z - 50))
	M.avanzar(1.5)
end
local function remata(familia, ya)
	M.lanzarEn(j, function() A.remate(c, familia, ya) end)
end
local X, Z = 118, 110

-- ===== los dieciséis, parado =====
local PISO
local flojos, seguidos, hundidos, tirones, golpes = {}, {}, {}, {}, {}
for _, f in Hab.Orden do
	darReliquia(j, f, 3, 30, 2)
	ponte(X, Z)
	local quieto = juntas()
	PISO = PISO or bajo(quieto)
	remata(f, false)
	local antes, mayor, hunde, tiron = quieto, 0, 0, 0
	for k = 1, 60 do
		un()
		local t = juntas()
		if lejos(quieto, t) > mayor then mayor, golpes[f] = lejos(quieto, t), t end
		hunde = math.min(hunde, bajo(t) - PISO)
		for n, q in t do tiron = math.max(tiron, grados(antes[n], q)) end
		antes = t
	end
	if mayor < 120 then table.insert(flojos, `{f} {math.floor(mayor)}°`) end
	if lejos(quieto, antes) > 25 then table.insert(seguidos, `{f} {math.floor(lejos(quieto, antes))}°`) end
	if hunde < -0.45 then table.insert(hundidos, `{f} {math.floor(hunde * 100) / 100}`) end
	-- bajar un martillo de golpe son 93° de un cuadro a otro
	if tiron > 110 then table.insert(tirones, `{f} {math.floor(tiron)}°`) end
end
revisar("Cada reliquia remata con todo el cuerpo", #flojos == 0, table.concat(flojos, ", "))
revisar("…y luego vuelve a su guardia", #seguidos == 0, table.concat(seguidos, ", "))
revisar("…sin meterse al piso", #hundidos == 0, table.concat(hundidos, ", "))
revisar("…ni dar tirones", #tirones == 0, table.concat(tirones, ", "))
local iguales = {}
for i, a in Hab.Orden do
	for k = i + 1, #Hab.Orden do
		local d = lejos(golpes[a], golpes[Hab.Orden[k]])
		if d < 45 then table.insert(iguales, `{a}-{Hab.Orden[k]} {math.floor(d)}°`) end
	end
end
revisar("Los dieciséis gestos son distintos", #iguales == 0, table.concat(iguales, ", "))

-- ===== a tiempo: la espada de la mano baja cuando cae la gigante =====
darReliquia(j, "Espada", 3, 30, 2)
ponte(X, Z)
remata("Espada", false)
local alta, baja, yMax = nil, nil, -math.huge
for k = 1, 30 do
	un()
	local y = piezas(juntas()).RightHand.y
	if y > yMax then yMax, alta = y, k * PASO end
	if not baja and k * PASO > 0.3 and y < 0 then baja = k * PASO end
end
revisar("El brazo sube y cae junto con la espada gigante (0.49 s)", alta and alta > 0.2 and alta < 0.45 and baja and math.abs(baja - 0.49) < 0.1, `arriba a los {alta}, abajo a los {baja}`)

-- ===== corriendo: sólo de la cintura para arriba =====
local function rodilla(corre, sinRemate)
	ponte(X, Z)
	if corre then
		r.destino, r.cerca = v3(X, 3, Z - 70), 1
		M.avanzar(0.6)
	end
	local antes = juntas()
	if not sinRemate then remata("Martillo", false) end
	local pierna, brazo = 0, 0
	for _ = 1, 14 do
		un()
		local t = juntas()
		pierna, brazo = math.max(pierna, grados(antes.RightKnee, t.RightKnee)), math.max(brazo, grados(antes.RightShoulder, t.RightShoulder))
	end
	r.destino = nil
	return pierna, brazo
end
darReliquia(j, "Martillo", 3, 30, 2)
local parado = rodilla(false)
local p2, b2 = rodilla(true)
local p0 = rodilla(true, true) -- lo que dobla la rodilla sólo por correr: depende de en qué paso lo agarre
revisar("Parado dobla las rodillas; corriendo sigue corriendo y mueve los brazos", parado > 60 and p2 < math.max(40, p0 + 25) and b2 > 90, `rodilla {math.floor(parado)}° / {math.floor(p2)}° (corriendo sin remate {math.floor(p0)}°), brazo {math.floor(b2)}°`)

-- …y si empieza parado y a medio gesto echa a correr, las piernas se van con él: no resbala agachado
ponte(X, Z)
local dePie = juntas()
remata("Martillo", false)
M.avanzar(0.3)
local doblada = grados(dePie.RightKnee, juntas().RightKnee)
r.destino, r.cerca = v3(X, 3, Z - 70), 1
M.avanzar(0.3)
local suelta, hunde, sigue = 0, 0, 0
for _ = 1, 10 do
	un()
	local t = juntas()
	suelta, hunde, sigue = math.max(suelta, grados(dePie.RightKnee, t.RightKnee)), math.min(hunde, t.Root.y), math.max(sigue, grados(dePie.RightShoulder, t.RightShoulder))
end
r.destino = nil
revisar("Si a medio remate echa a correr, las piernas corren y los brazos terminan el golpe", doblada > 60 and suelta < 60 and hunde > -0.25 and sigue > 40, `rodilla {math.floor(doblada)}° y luego {math.floor(suelta)}°, cuerpo {math.floor(hunde * 100) / 100}, brazo {math.floor(sigue)}°`)

-- ===== manda lo que tú pediste =====
local function golpea(conRemate)
	ponte(X, Z)
	M.avanzar(2.5)
	e.energia, e.recargas = 200, {}
	atacar(j, 1, "arma")
	M.avanzar(0.1)
	if conRemate then remata("Espada", false) end
	local t = {}
	for k = 1, 10 do un() t[k] = juntas() end
	return t
end
darReliquia(j, "Espada", 3, 30, 0)
local solo, junto = golpea(false), golpea(true)
local cambia = 0
for k = 1, 10 do cambia = math.max(cambia, lejos(solo[k], junto[k])) end
revisar("Si ya empezaste otro golpe, el remate no te lo quita", cambia < 30, `{math.floor(cambia)}°`)

-- ===== de verdad: sale con el Rework II, y sólo con él =====
local vistos, original = {}, A.remate
A.remate = function(p, familia, ya)
	table.insert(vistos, `{familia}{if ya then " (ya)" else ""}`)
	return original(p, familia, ya)
end
local function fuerte(i) -- sin esperar a que se recargue, ni aquí ni en su aparato
	ponte(X, Z)
	e.energia, e.recargas = 200, {}
	M.lanzarEn("servidor", function() M.modulo("ReplicatedStorage/Compartido/Remotos").NoSalio:FireClient(j, "Martillo" .. i) end)
	M.avanzar(0.1)
	atacar(j, i, "arma")
end
for n = 0, 2 do
	darReliquia(j, "Martillo", 3, 50, n)
	local habia = #vistos
	fuerte(2)
	M.avanzar(1.2)
	revisar(if n < 2 then `Con {n} reworks no hay remate` else "Con el Rework II el cuerpo remata", (#vistos > habia) == (n == 2), table.concat(vistos, ", "))
end
fuerte(4)
M.avanzar(2)
revisar("…y en el más fuerte sabe que su figura ya salió", table.find(vistos, "Martillo (ya)") ~= nil, table.concat(vistos, ", "))
A.remate = original

-- ===== los caídos no rematan =====
ponte(X, Z)
M.lanzarEn(j, function() A.morir(c, "MuerteCorte") end)
M.avanzar(1.6)
local caido = juntas()
remata("Alba", false)
M.avanzar(0.5)
revisar("Quien cayó no remata", lejos(caido, juntas()) < 3)
fin()
