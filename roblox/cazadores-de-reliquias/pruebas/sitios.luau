-- El mapa del mundo en el menú y «Guíame»: cada lugar en su sitio, su ficha, el rastro que te lleva y cuándo se apaga.
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Sitios = M.modulo("ReplicatedStorage/Compartido/Sitios")
local Relieve = M.modulo("ReplicatedStorage/Compartido/Relieve")
M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
M.workspace.CurrentCamera.ViewportSize = { X = 896, Y = 414 }
local j = M.entrar("Ana") robot(j) M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local gui, mapa = j.PlayerGui.Menu, M.workspace.Mapa
local Lamina, Rastro
M.lanzarEn(j, function()
	Lamina = M.modulo("Players/Ana/PlayerScripts/Menu/LaminaMapa")
	Rastro = M.modulo("Players/Ana/PlayerScripts/Rastro")
end)

-- ===== la lista de lugares =====
local repetidos, sinDibujo, sinPunto, vistos = {}, {}, {}, {}
local dibujados = {}
for _, s in Sitios.EnMapa do dibujados[s.id] = true end
for _, s in Sitios.Todos do
	if vistos[s.id] then table.insert(repetidos, s.id) end
	vistos[s.id] = true
	if (Lamina.Lugares[s.id] ~= nil) ~= (dibujados[s.id] == true) or not dibujados[Sitios.visible(s).id] then table.insert(sinDibujo, s.id) end -- los de un lugar apartado salen con la puerta de ese lugar
	if not s.secreto and not Sitios.donde(s) then table.insert(sinPunto, s.id) end
end
local faltan = {}
for _, tipo in Config.OrdenJefes do if not vistos[tipo] then table.insert(faltan, tipo) end end
revisar("Todos los jefes, los campamentos, el altar, la forja, el coliseo y el valle están en la lista, una vez cada uno", #faltan == 0 and #repetidos == 0 and #Sitios.Todos == #Config.OrdenJefes + #Config.Campamentos + 4, `{#Sitios.Todos} lugares; faltan {table.concat(faltan, ", ")}; repetidos {table.concat(repetidos, ", ")}`)
revisar("Cada uno tiene su dibujo en el mapa y un punto al que ir", #sinDibujo == 0 and #sinPunto == 0, table.concat(sinDibujo, ", ") .. " / " .. table.concat(sinPunto, ", "))
local lejos = {}
for _, s in Sitios.Todos do -- lo pintado queda donde está de verdad (los que quedan aparte van en su estampa, y ahí se mira su puerta)
	local p, q = Sitios.donde(s), Lamina.Lugares[s.id]
	local puerta = s.zona and Lamina.Puertas[s.zona.clima]
	if p and q and (puerta or s.clase ~= "jefe") then
		local x, y = 120 + p.X / 4, 180 + p.Z / 4
		local c = if puerta then { puerta[1], puerta[2] } elseif s.clase == "zona" then { q.centro[1], q.caja[4] } else q.centro -- (la grieta se dibuja de pie sobre su lugar)
		local d = ((x - c[1]) ^ 2 + (y - c[2]) ^ 2) ^ 0.5
		if d > 9 then table.insert(lejos, `{s.id} a {math.floor(d * 4)} studs`) end
	end
end
revisar("Lo pintado cae donde está de verdad", #lejos == 0, table.concat(lejos, ", "))
local encimadas = {}
for a, p in Lamina.Lugares do
	for b, q in Lamina.Lugares do
		if a < b and a ~= "JefeAlba" and b ~= "JefeAlba" and math.abs(p.placa[1] - q.placa[1]) < 11 and math.abs(p.placa[2] - q.placa[2]) < 11 then table.insert(encimadas, a .. "+" .. b) end
	end
end
revisar("Ninguna placa tapa a otra", #encimadas == 0, table.concat(encimadas, ", "))

-- ===== la página =====
local function boton(n) return gui:FindFirstChild(n, true) end
local function dice(t) for _, x in gui:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then return x end end return nil end
local function toca(n) local b = M.tocarNombre(j, n) M.avanzar(0.45) return b ~= nil end
local function abre() if not gui.Enabled then M.pulsar(j, "Menu") M.avanzar(0.5) end toca("Mapa") end
local function cierra() if gui.Enabled then M.pulsar(j, "Menu") M.avanzar(0.6) end end
local function nombre() local n = boton("Nombre") return n and n.Text end
teletransportar(j, 0, 40) M.avanzar(0.5)
abre()
local sinBoton = {}
for _, s in Sitios.EnMapa do if not boton("Lugar_" .. s.id) then table.insert(sinBoton, s.id) end end
revisar("Se puede tocar cada lugar", #sinBoton == 0, table.concat(sinBoton, ", "))
local E = boton("Marcas").Size.X.Offset / 480
local function yo() local i = boton("Yo") return (i.Position.X.Offset + i.Size.X.Offset / 2) / E, (i.Position.Y.Offset + i.Size.Y.Offset / 2) / E end
local mal = {}
for _, p in { { 0, 40, 0, -100 }, { -114, -160, 60, -160 }, { 150, 420, 150, 0 } } do
	teletransportar(j, p[1], p[2]) mirar(j, v3(p[3], 0, p[4])) M.avanzar(0.6)
	local x, y = yo()
	if math.abs(x - (240 + p[1] / 2)) > 4 or math.abs(y - (360 + p[2] / 2)) > 4 then table.insert(mal, `({p[1]}, {p[2]}) sale en {math.floor(x)}, {math.floor(y)}`) end
end
revisar("La flecha blanca sale donde estás", #mal == 0, table.concat(mal, "; "))
M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(2000, 4, -540)) end) M.avanzar(1)
do
	local x, y = yo()
	local c = Lamina.Lugares.JefeAutomata.caja
	revisar("Si estás en un lugar aparte, sales sobre su estampa", x > c[1] * 2 - 60 and x < c[3] * 2 + 60 and y > c[2] * 2 - 20 and y < c[4] * 2 + 40, `{math.floor(x)}, {math.floor(y)}`)
end
e.viajes += 1
M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(0, 4, 40)) end) M.avanzar(1)
local a, b = boton("MapaMundo"), boton("MapaMundoB")
local cuadros = {}
for _ = 1, 60 do
	M.avanzar(1 / 30)
	local arriba = if b.Visible then b else a -- la segunda hoja va encima de la primera
	if not a.Visible then cuadros.mal = true end
	cuadros[(if arriba == a then "a" else "b") .. arriba.ImageRectOffset.X] = true
end
local van = 0
for k in cuadros do van += 1 end
revisar("El mapa se mueve: cuatro cuadros, uno a la vez", van == 4 and not cuadros.mal, van)
revisar("Ya bajado, no dice que se está bajando", boton("Bajando") ~= nil and not boton("Bajando").Visible)

-- la ficha de cada uno
local sinFicha = {}
local empieza = nombre()
for i = 1, #Sitios.EnMapa do
	toca("Despues")
	local s
	for _, x in Sitios.Todos do if x.nombre == nombre() then s = x end end
	if not s and not dice("Lugar desconocido") then table.insert(sinFicha, `{i}: {nombre()}`) end
	if s and s.nivel > 0 and not (boton("NivelFicha") and boton("NivelFicha"):FindFirstChildWhichIsA("TextLabel").Text == tostring(s.nivel)) then table.insert(sinFicha, s.id .. " sin nivel") end
	if s and not boton("Guiame") then table.insert(sinFicha, s.id .. " sin guía") end
	if s and (s.clase == "jefe") ~= (boton("VerJefe") ~= nil) then table.insert(sinFicha, s.id .. ": «Ver jefe»") end
end
revisar("Con « y » se recorren todas las fichas y se da la vuelta", #sinFicha == 0 and nombre() == empieza, table.concat(sinFicha, "; "))
revisar("No enseña los cofres", dice("ofre") == nil)
toca("Lugar_JefeAlba")
revisar("El lugar de Alba sigue siendo un secreto: ni nombre, ni nivel, ni guía", dice("Lugar desconocido") and boton("Guiame") == nil and boton("NivelFicha") == nil and boton("Pregunta") ~= nil and dice("Alba") == nil)
toca("VerSecretos")
revisar("…y te manda a las pistas", dice("Pide:") ~= nil)
toca("Seccion_mundo")
e.partida.vencidos.JefeAlba = 1
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.6)
toca("Lugar_JefeAlba")
revisar("Cuando la vences, aparece", nombre() == Config.Enemigos.JefeAlba.nombre and boton("Guiame") ~= nil and boton("Pregunta") == nil)
toca("Lugar_JefeFaraon") toca("VerJefe")
revisar("«Ver jefe» abre su ficha en Jefes", boton("Tarjeta_JefeFaraon") ~= nil and dice(Config.Enemigos.JefeFaraon.nombre) ~= nil and gui.Raiz.Titulo:GetAttribute("Texto") == "JEFES")

-- cuál te propone
local function propone(nivel, vencidos)
	cierra()
	e.partida.nivel, e.partida.vencidos = nivel, vencidos
	M.lanzarEn("servidor", function() J.publicar(e) end)
	M.lanzarEn(j, function() Rastro.guiar(nil) end)
	M.avanzar(0.4)
	abre()
	return nombre()
end
-- (lo último que tocaste manda; al entrar por primera vez no hay nada elegido)
local otra = M.entrar("Beto") robot(otra) M.avanzar(3)
do
	local g = otra.PlayerGui.Menu
	J.estado(otra).partida.nivel = 13
	J.estado(otra).partida.vencidos = { JefePiedra = 2 }
	M.lanzarEn("servidor", function() J.publicar(J.estado(otra)) end) M.avanzar(0.5)
	M.pulsar(otra, "Menu") M.avanzar(0.5) M.tocarNombre(otra, "Mapa") M.avanzar(0.5)
	local n = g:FindFirstChild("Nombre", true)
	revisar("De entrada propone al siguiente jefe que te falta", n ~= nil and n.Text == Config.Enemigos.JefeFaraon.nombre, n and n.Text)
	M.pulsar(otra, "Menu") M.avanzar(0.4)
end
M.salir(otra) M.avanzar(0.5)

-- ===== «Guíame» =====
local efectos = M.workspace.Efectos
local function flechas() -- las que se ven, de cerca a lejos
	local t = {}
	for _, x in efectos:GetChildren() do
		if x.Name == "Rastro" and x.d.lado == j then
			local v = x:FindFirstChildWhichIsA("Beam")
			local alfa = v and v.Transparency[1]
			if type(alfa) == "number" and alfa < 0.95 then table.insert(t, x) end
		end
	end
	return t
end
local function hayRastro() for _, x in efectos:GetChildren() do if x.Name == "Rastro" and x.d.lado == j then return true end end return false end
local flecha = j.PlayerGui:FindFirstChild("Flecha", true)
local function guia(id) M.lanzarEn(j, function() Rastro.guiar(id) end) M.avanzar(1) end
local derecho = M.ruta
M.ruta = function(a, b, como) -- del refugio se sale por la puerta del norte, no a través de los puestos
	if not (math.abs(a.X) < 90 and a.Z > -80 and a.Z < 80 and b.Z < -90) then return derecho(a, b, como) end
	local r = derecho(a, v3(0, 0, -86), como)
	for i, p in derecho(v3(0, 0, -86), b, como) do if i > 1 then table.insert(r, p) end end
	return r
end
e.partida.nivel = 13
teletransportar(j, 0, 0) mirar(j, v3(0, 0, -100)) M.avanzar(0.5)
abre() toca("Lugar_Saqueador2")
M.tocarNombre(j, "Guiame") M.avanzar(1.2)
revisar("GUÍAME cierra el menú y enciende el rastro", not gui.Enabled and Rastro.a() == "Saqueador2" and #flechas() >= 7, `{#flechas()} flechas`)
revisar("…con la flecha de encima en turquesa y lo que falta", flecha.Enabled and flecha.Adornee ~= nil and flecha.Adornee.Name == "Estaca" and (flecha.Adornee.Position - Sitios.donde(Sitios.de("Saqueador2"))).Magnitude < 1)
revisar("…y una columna de luz en el lugar", efectos:FindFirstChild("ColumnaGuia") ~= nil)
local altas, tuertas = {}, {}
for _, f in flechas() do
	local p = f.CFrame.Position
	local piso = Relieve.tapa(p.X, p.Z)
	if math.abs(p.Y - piso) > 1.3 then table.insert(altas, `{math.floor(p.X)},{math.floor(p.Z)}: {math.floor((p.Y - piso) * 10) / 10}`) end
	local va = ((if p.Z > -84 then v3(0, 0, -86) else Sitios.donde(Sitios.de("Saqueador2"))) - p) * v3(1, 0, 1)
	if f.CFrame.LookVector:Dot(va.Unit) < 0.9 then table.insert(tuertas, "x") end
end
revisar("Las flechas van a ras del piso y apuntan hacia allá", #altas == 0 and #tuertas == 0, table.concat(altas, "; ") .. " " .. #tuertas)
local p0 = flechas()[3].CFrame.Position
M.avanzar(0.2)
revisar("…y corren hacia adelante", (flechas()[3].CFrame.Position - p0).Magnitude > 0.5)
-- caminando se van quedando atrás
local antes = (flechas()[1].CFrame.Position - raiz(j).Position).Magnitude
local r = robot(j)
r.destino = v3(0, 0, -60)
M.avanzar(3.5)
r.destino = nil
local d1 = (flechas()[1].CFrame.Position - raiz(j).Position).Magnitude
revisar("Al caminar, el rastro sigue naciendo junto a ti", d1 < 14 and antes < 14, `{math.floor(antes)} → {math.floor(d1)}`)
-- salirse del camino pide otro
local pedidos = M.caminosPedidos
teletransportar(j, -60, -90) M.avanzar(2.5)
revisar("Si te sales del camino, busca otro (y sólo uno)", M.caminosPedidos - pedidos == 1 and #flechas() >= 7, `{M.caminosPedidos - pedidos} pedidos`)
pedidos = M.caminosPedidos
M.avanzar(6)
revisar("Quieto en el camino no pide más", M.caminosPedidos == pedidos, M.caminosPedidos - pedidos)
-- en el mapa se ve el camino y el botón cambia
abre()
revisar("En el mapa sale el camino punteado y el botón dice DEJAR", #boton("Camino"):GetChildren() >= 10 and boton("Guiame") ~= nil and dice("DEJAR") ~= nil, #boton("Camino"):GetChildren())
revisar("Con el menú abierto el rastro no estorba", #flechas() == 0)
M.tocarNombre(j, "Guiame") M.avanzar(0.6)
revisar("DEJAR lo apaga", Rastro.a() == nil and not hayRastro() and #boton("Camino"):GetChildren() == 0 and efectos:FindFirstChild("ColumnaGuia") == nil)
cierra()
-- llegar
guia("Saqueador2")
M.ultimosSonidos = {}
teletransportar(j, 48, -130) M.avanzar(1)
revisar("Al llegar se apaga solo", Rastro.a() == nil and not hayRastro() and not (flecha.Enabled and flecha.Adornee and flecha.Adornee.Name == "Estaca"))
local avisos = {}
for _, x in j.PlayerGui.Reliquias:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "Llegaste", 1, true) then table.insert(avisos, x.Text) end end
revisar("…y lo dice", #avisos > 0, table.concat(avisos, " | "))
-- los que quedan aparte: hasta su puerta; y desde adentro, primero la salida
guia("JefeAutomata")
local meta = flecha.Adornee.Position
revisar("A la Fundición te lleva hasta su elevador", (meta - mapa.EntradaFundicion.Position).Magnitude < 1)
M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(-2000, 4, -1610)) end) M.avanzar(1.5)
revisar("Si estás en otro lugar aparte, primero te saca", Rastro.a() == "JefeAutomata" and flecha.Adornee.Name == "Estaca" and (flecha.Adornee.Position - mapa.SalidaAtrio.Position).Magnitude < 1, flecha.Adornee.Name)
e.viajes += 1
M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(0, 4, 40)) end) M.avanzar(1)
-- sin camino posible: derecho, sin insistir a cada rato
local ruta = M.ruta
M.ruta = function() return nil end
pedidos = M.caminosPedidos
guia("JefeGuerra") M.avanzar(3)
local hizo = M.caminosPedidos - pedidos
revisar("Si no encuentra por dónde, al menos apunta derecho y no insiste a cada rato", #flechas() >= 7 and hizo <= 8, `{#flechas()} flechas, {hizo} intentos`)
M.avanzar(10)
revisar("…ni aunque pase el tiempo", M.caminosPedidos - pedidos <= 8, M.caminosPedidos - pedidos)
M.ruta = ruta
-- peleando con un jefe no se ve
e.partida.nivel = 50
e.partida.vencidos = { JefePiedra = 1, JefeFaraon = 1 }
M.lanzarEn("servidor", function() J.publicar(e) end)
guia("JefeFaraon")
teletransportar(j, 0, -455) M.avanzar(1.6) -- (el camino nuevo se pide hasta un segundo después del anterior)
revisar("Lejos de una pelea sí se ve", #flechas() >= 7, #flechas())
abrirCortina("JefePiedra") M.avanzar(0.1)
teletransportar(j, 0, -548) M.avanzar(9)
revisar("Encerrado con un jefe, el rastro y su flecha se esconden", Rastro.a() == "JefeFaraon" and #flechas() == 0 and not flecha.Enabled, `{#flechas()} flechas`)
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
