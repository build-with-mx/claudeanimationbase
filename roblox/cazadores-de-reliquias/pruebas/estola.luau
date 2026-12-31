-- PARTES: cuadros=60 | cuadros=30 | cuadros=12
-- La Serpiente Emplumada que vive en los hombros: sale con su poder y se va con él, no se estira ni te cruza la cara, despierta cambia de color,
-- crece para pelear y regresa entera, y no deja nada tirado. Y la grande: su camino no hace nudos imposibles y se recoge completa.
M.ponerModelos({ PoderSerpiente = piezasDe("PoderSerpiente"), Armas6 = piezasDe("Armas6") })
do -- para ver a quién trae apuntado
	local f = fuente("StarterPlayer/StarterPlayerScripts/Estola")
	local n
	f.fuente, n = f.fuente:gsub("\nreturn Estola%s*$", "\n;(Estola :: any).vivas = vivas\nreturn Estola\n")
	assert(n == 1, "no se pudo abrir Estola")
end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
for _, x in Config.Enemigos do x.alerta = 0 end
local j = M.entrar("Ana")
robot(j)
M.avanzar(6)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.nivel = 45
local X, Z = 118, 110
teletransportar(j, X, Z)
mirar(j, v3(X + 60, 3, Z))
M.avanzar(2)
local CUADRO = 1 / (tonumber(M.datos.cuadros) or 30)
local TRAMO, CHICA = 3.25, 0.3

local Estola, Sierpe, Dibujo, Vfx
M.lanzarEn(j, function()
	local de = "Players/Ana/PlayerScripts/"
	Estola, Sierpe, Dibujo, Vfx = M.modulo(de .. "Estola"), M.modulo(de .. "Sierpe"), M.modulo(de .. "Dibujo"), M.modulo(de .. "Vfx")
end)
local function modelo(de) return (de or j).Character:FindFirstChild("Estola") end
local function viva(de) return Estola.vivas[(de or j).Character] end

revisar("Sin ese poder no trae nada en los hombros", modelo() == nil)
darReliquia(j, "Serpiente", 5, 45, 0)
M.avanzar(1.5)
local m = modelo()
revisar("Con la Serpiente Emplumada de poder, le vive en los hombros", m ~= nil and viva() ~= nil)
if not m then fin() return end
local function cuantas(empieza)
	local n = 0
	for _, p in modelo():GetChildren() do if string.find(p.Name, "^" .. empieza) then n += 1 end end
	return n
end
revisar("Con cabeza, quijada, cuatro tramos y cola", cuantas("SerpienteCabeza") >= 1 and cuantas("SerpienteMandibula") >= 1 and cuantas("SerpienteTramo") >= 4 and cuantas("SerpienteCola") >= 1,
	`{cuantas("SerpienteCabeza")}, {cuantas("SerpienteMandibula")}, {cuantas("SerpienteTramo")}, {cuantas("SerpienteCola")}`)

-- Cómo va: vista desde el torso. Lo más separado entre dos piezas seguidas, qué tan cerca del centro de la cara pasa su hocico y qué tan lejos llega.
local peor
local function limpia() peor = { junta = 0, cara = 9, lejos = 0, cuadros = 0, abre = 0, izq = 9 } end
local function mide()
	local v = viva()
	if not v or v.talla < 0.99 then return end
	peor.cuadros += 1
	local function centro(lista) return (lista[1].w.C0 * M.CFrame.new(-lista[1].base * v.talla)) end
	local antes = nil
	for _, t in v.tramos do
		local p = centro(t).Position
		if antes then peor.junta = math.max(peor.junta, math.abs((p - antes).Magnitude - TRAMO * v.k)) end
		antes = p
		peor.lejos = math.max(peor.lejos, p.Magnitude)
	end
	local cabeza = centro(v.cabeza)
	peor.lejos = math.max(peor.lejos, cabeza.Position.Magnitude, centro(v.cola).Position.Magnitude)
	local cara = v3(0, v.techo + 0.75, 0) -- el centro de la cabeza de quien la trae
	local hocico = (cabeza * M.CFrame.new(0, 0, -5.2 * v.k)).Position
	for i = 0, 4 do -- de la nuca a la punta del hocico
		local p = cabeza.Position:Lerp(hocico, i / 4)
		peor.cara = math.min(peor.cara, (p - cara).Magnitude)
	end
end
local function corre(seg, cada)
	for i = 1, math.ceil(seg / CUADRO) do
		if cada then cada(i * CUADRO) end
		M.avanzar(CUADRO - 1e-4)
		mide()
	end
end
local function cuenta()
	return `{peor.cuadros} cuadros: juntas a lo más {string.format("%.2f", peor.junta)} de más o de menos, a {string.format("%.2f", peor.cara)} del centro de la cara, lo más lejos {string.format("%.1f", peor.lejos)}`
end
local function bien() return peor.cuadros > 5 and peor.junta < 0.35 and peor.cara > 0.95 and peor.lejos < 3.4 end

limpia()
corre(5)
revisar("Parado: su cuerpo no se estira ni te cruza la cara", bien(), cuenta())
limpia()
robots[j].destino, robots[j].cerca = v3(X + 60, 3, Z), 1
corre(1.2)
robots[j].destino = v3(X - 20, 3, Z)
corre(1.2)
saltar(j)
corre(1)
robots[j].destino = nil
revisar("Corriendo, dando la vuelta y brincando, tampoco", bien(), cuenta())

-- un enemigo que le da vueltas: lo sigue con la vista, sin voltear a través de tu cabeza
local info = Config.Enemigos.Momia
info.velocidad = 0
local bicho
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == "Momia" then bicho = x break end end
limpia()
local ve = {}
corre(6, function(t)
	local a = t * 1.05
	local p = raiz(j).Position
	bicho.casa, bicho.pos, bicho.listo = v3(p.X + math.cos(a) * 11, bicho.pos.Y, p.Z + math.sin(a) * 11), v3(p.X + math.cos(a) * 11, bicho.pos.Y, p.Z + math.sin(a) * 11), 1e9
	table.insert(ve, viva().lado)
end)
local menor, mayor = 9, -9
for _, x in ve do menor, mayor = math.min(menor, x), math.max(mayor, x) end
revisar("Voltea a ver al enemigo que anda cerca", mayor - menor > 1.5, `de {string.format("%.2f", menor)} a {string.format("%.2f", mayor)}`)
revisar("Y al voltear tampoco te cruza la cara", bien(), cuenta())
limpia()
for _ = 1, 4 do
	M.lanzarEn(j, function() Estola.muerde(j.Character) end)
	corre(0.4)
end
revisar("Ni al morder", bien(), cuenta())
bicho.casa, bicho.pos = v3(X + 400, bicho.pos.Y, Z), v3(X + 400, bicho.pos.Y, Z)

-- crece para un ataque y regresa
local cabeza, k = nil, 0
M.lanzarEn(j, function() cabeza, k = Estola.cabeza(j.Character) end)
revisar("Dice dónde está su cabeza, para que de ahí salga la grande", cabeza ~= nil and (cabeza.Position - raiz(j).Position).Magnitude < 5 and math.abs(k - CHICA) < 0.15)
M.lanzarEn(j, function() Estola.sale(j.Character, 0.8) end)
corre(0.5)
local ven = 0
for _, p in modelo():GetChildren() do if p.Transparency < 0.9 then ven += 1 end end
revisar("Mientras pelea en grande, no se ve en los hombros", ven == 0, `{ven} piezas a la vista`)
corre(1.6)
ven = 0
for _, p in modelo():GetChildren() do if p.Transparency < 0.1 then ven += 1 end end
revisar("Y después regresa entera", ven >= 7 and viva().talla == 1, `{ven} piezas, talla {viva().talla}`)

-- con el arma en la mano sigue ahí; despierta es otra; con otro poder se va
M.tocarBarra(j, 1)
M.avanzar(0.6)
revisar("Con el arma en la mano también se queda", modelo() ~= nil)
darReliquia(j, "Serpiente", 5, 45, 2)
M.avanzar(1)
revisar("Despierta, es la guacamaya", modelo() ~= nil and cuantas("SerpienteTramoRojo") >= 4 and viva().roja, `{cuantas("SerpienteTramoRojo")}`)
darReliquia(j, "Fuego", 3, 45, 0)
M.avanzar(1)
revisar("Con otro poder se va", modelo() == nil and viva() == nil)

-- otra persona la trae: se le ve, y al irse no queda nada suyo
local b = M.entrar("Beto")
M.avanzar(7)
teletransportar(b, X + 8, Z)
M.avanzar(0.5)
darReliquia(b, "Serpiente", 5, 45, 0)
M.avanzar(1.5)
revisar("A los demás también se les ve", modelo(b) ~= nil and viva(b) ~= nil)
M.lanzarEn("servidor", function() J.estado(b).entidad.invulnerable = 0 J.estado(b).entidad.quitarVida(1e7, e.entidad, "Espada") end)
M.avanzar(0.8)
local suya = viva(b)
revisar("Si su dueño cae derrotado, ella se va", suya == nil or suya.talla == 0, suya and `talla {suya.talla}`)
M.avanzar(12, function() return vivo(b) and hum(b).Health > 0 and viva(b) ~= nil end)
teletransportar(b, X + 8, Z) -- se levanta en el refugio, y de tan lejos no se dibuja
M.avanzar(1.5)
revisar("Y vuelve cuando él se levanta", viva(b) ~= nil and viva(b).talla == 1)
M.salir(b)
M.avanzar(1.5)
local quedan = 0
for _ in Estola.vivas do quedan += 1 end
revisar("Quien se va no se queda apuntado", quedan == 0, `{quedan}`)

-- ===== la grande =====
local function lista(...)
	local c
	local nudos, lomo = ...
	M.lanzarEn(j, function() c = Sierpe.traza(nudos, lomo) end)
	return c
end
local function sano(c)
	for i = 2, #c.p do
		local d = (c.p[i] - c.p[i - 1]).Magnitude
		if not (d > 0.04 and d < 3) or math.abs(c.s[i] - c.s[i - 1] - d) > 1e-3 or math.abs(c.lomo[i].Magnitude - 1) > 1e-3
			or math.abs(c.lomo[i]:Dot((c.p[i] - c.p[i - 1]).Unit)) > 0.02 then return false, i end
	end
	return #c.p >= 2 and c.total > 0, #c.p
end
local p0 = v3(X, 3, Z)
local ok1, n1 = sano(lista({ p0, p0 + v3(10, 6, 0), p0 + v3(20, 2, 8), p0 + v3(12, 20, -6), p0 + v3(0, 1, 0) }, v3(0, 1, 0)))
revisar("Su camino pasa suave por donde se le pide, con el lomo siempre de lado", ok1, `{n1}`)
local ok2, n2 = sano(lista({ p0, p0, p0 + v3(0, 9, 0), p0 + v3(0, 9, 0), p0 + v3(0, 30, 0), p0 + v3(0, 1, 0) }, { v3(0, 1, 0), v3(0, 1, 0), v3(0, 1, 0), v3(0, 1, 0), v3(0, 1, 0), v3(0, 1, 0) }))
revisar("También con puntos repetidos y derecho para arriba", ok2, `{n2}`)
local malo = 0 / 0
local ok3 = sano(lista({ p0, v3(malo, malo, malo), p0 + v3(9, 0, 0) }, v3(0, 1, 0)))
local ok4 = sano(lista({ p0 }, nil))
revisar("Y con un punto imposible o uno solo, no truena", ok3 and ok4)
local c = lista({ p0, p0 + v3(10, 6, 0), p0 + v3(20, 2, 8), p0 + v3(30, 8, 0) }, v3(0, 1, 0))
local antes, dentro, afuera
M.lanzarEn(j, function()
	antes = #Dibujo.carpeta:GetChildren()
	local s = Sierpe.nueva({ tramos = 6 })
	for i = -5, 60 do s.poner(c, i * 1.5, 1.2, (i % 5) / 4, { nace = 8, delgada = 0.2, hunde = 5, ve = p0 + v3(0, 30, 0), cuanto = 0.5 }) end
	dentro = #Dibujo.carpeta:GetChildren()
	s.quitar()
	afuera = #Dibujo.carpeta:GetChildren()
end)
M.avanzar(0.2)
revisar("Crece con todas sus piezas y al terminar se recoge completa", dentro >= antes + 9 and afuera <= antes, `{antes} → {dentro} → {afuera}`)

-- sus ataques de verdad: dejan los hombros y la carpeta como estaban
darReliquia(j, "Serpiente", 5, 45, 2)
M.avanzar(1.5)
local function grandes()
	local n = 0
	for _, p in Dibujo.carpeta:GetDescendants() do if string.find(p.Name, "^Serpiente") then n += 1 end end
	return n
end
for i = 2, 4 do
	e.energia, e.recargas = 200, {}
	mirar(j, v3(X + 60, 3, Z))
	atacar(j, i, "poder")
	local mas = 0
	for _ = 1, math.ceil(1.1 / CUADRO) do
		M.avanzar(CUADRO - 1e-4)
		mas = math.max(mas, grandes())
	end
	M.avanzar(4)
	revisar(`Ataque {i}: crece, pelea y regresa a los hombros`, (mas >= 9 or not Vfx.hay("SerpienteTramo")) and grandes() == 0 and viva() ~= nil and viva().talla == 1, `{mas} piezas grandes; al final {grandes()}`)
	teletransportar(j, X, Z)
	M.avanzar(0.5)
end
fin()
