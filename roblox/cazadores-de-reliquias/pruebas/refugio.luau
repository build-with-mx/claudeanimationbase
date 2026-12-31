-- El refugio con vida: los siete vecinos trabajan, te miran y te hablan cuando te acercas; sus letreros abren lo que prometen; y a los muñecos
-- del patio se les puede pegar con todo, llevan la cuenta en su tablero y no dan nada (ni experiencia, ni monedas, ni misiones). Afuera, los
-- caminos están libres y las ocho estelas se leen y se encienden con cada jefe que vences.
-- Sin parte, las tres.
-- PARTES: parte=vecinos | parte=patio | parte=afueras
local PARTE = M.datos.parte
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Aldea = M.modulo("ReplicatedStorage/Compartido/Aldea")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
UIS.PreferredInput = M.Enum.PreferredInput.Touch
UIS.TouchEnabled = true
cam.ViewportSize = { X = 896, Y = 414 }
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
local mapa, efectos = M.workspace.Mapa, M.workspace.Efectos
M.avanzar(20) -- que lleguen los cuerpos

local function cuerpo(id) return efectos:FindFirstChild(id) end
local function bloque(id) for _, x in mapa:GetChildren() do if x.Name == "Vecino" and x:GetAttribute("Vecino") == id then return x end end return nil end
local function globos()
	local r = {}
	for _, g in j.PlayerGui:GetDescendants() do
		if g.ClassName == "BillboardGui" and g.Name == "Globo" then
			local quien, dice
			for _, l in g:GetDescendants() do
				if l.Name == "Quien" then quien = l.Text elseif l.Name == "Dice" then dice = l end
			end
			table.insert(r, { g = g, quien = quien, dice = dice })
		end
	end
	return r
end
local function escondido(p) -- el bloque del servidor ya no se ve, pero sigue chocando
	local m = p:FindFirstChildOfClass("SpecialMesh")
	return p.CanCollide and m ~= nil and m.Scale.Magnitude < 0.01
end
-- un lugar libre a `lejos` studs de él, de los que miran hacia donde él mira
local function frente(v, lejos)
	local g = math.rad(v.giro)
	for _, d in { 0, 40, -40, 80, -80, 120, -120, 180 } do
		local a = g + math.rad(d)
		local x, z = v.x - math.sin(a) * lejos, v.z - math.cos(a) * lejos
		local libre = true
		for _, x2 in mapa:GetChildren() do
			if x2:IsA("BasePart") and x2.CanCollide and x2.Size.Y > 1.6 and x2.Position.Y < 9 then
				local o = x2.CFrame:PointToObjectSpace(v3(x, x2.Position.Y, z))
				libre = libre and (math.abs(o.X) > x2.Size.X / 2 + 1.4 or math.abs(o.Z) > x2.Size.Z / 2 + 1.4)
			end
		end
		if libre then return x, z end
	end
	return v.x - math.sin(g) * lejos, v.z - math.cos(g) * lejos
end
local function irCon(v, lejos)
	local x, z = frente(v, lejos)
	teletransportar(j, x, z)
	mirar(j, v3(v.x, 3, v.z))
end

if PARTE == nil or PARTE == "vecinos" then
	-- ===== Los vecinos =====
	teletransportar(j, 0, 30) M.avanzar(1)
	local faltan, tapados = {}, {}
	for _, v in Aldea.Vecinos do
		if not cuerpo(v.id) then table.insert(faltan, v.id) end
		if not escondido(bloque(v.id)) then table.insert(tapados, v.id) end
	end
	revisar("Los ocho vecinos tienen cuerpo y el bloque que cuida su lugar no se ve", #Aldea.Vecinos == 8 and #faltan == 0 and #tapados == 0, `sin cuerpo: {table.concat(faltan, " ")}; se ve: {table.concat(tapados, " ")}`)

	local mueve = {}
	for _, v in Aldea.Vecinos do mueve[v.id] = { cuerpo(v.id).Head.Position, cuerpo(v.id).RightHand.Position, 0 } end
	for _ = 1, 40 do
		M.avanzar(0.1)
		for id, q in mueve do
			local m = cuerpo(id)
			q[3] = math.max(q[3], (m.Head.Position - q[1]).Magnitude, (m.RightHand.Position - q[2]).Magnitude)
		end
	end
	local tiesos, lugar = {}, {}
	for _, v in Aldea.Vecinos do
		if mueve[v.id][3] < 0.06 then table.insert(tiesos, `{v.id} {math.floor(mueve[v.id][3] * 100) / 100}`) end
		local c = cuerpo(v.id).Head.Position
		if plano(c - v3(v.x, 0, v.z)).Magnitude > 2.2 or c.Y < v.alto * 0.55 or c.Y > v.alto + 1.5 then table.insert(lugar, `{v.id} ({math.floor(c.X)} {math.floor(c.Y * 10) / 10} {math.floor(c.Z)})`) end
	end
	revisar("Ninguno está tieso", #tiesos == 0, table.concat(tiesos, ", "))
	revisar("Cada quien está en su lugar, parado en el piso", #lugar == 0, table.concat(lugar, ", "))

	-- la herrera martilla: la cabeza del martillo baja al yunque y sube
	local martillo = cuerpo("Herrera").Arma_luz
	local bajo, alto, donde = 1e9, -1e9, nil
	for _ = 1, 300 do
		M.avanzar(0.0334)
		local p = martillo.Position
		if p.Y > alto then alto = p.Y end
		if p.Y < bajo and plano(p - v3(46, 0, 0)).Magnitude < 2 then bajo, donde = p.Y, p end
	end
	local yunque
	for _, x in mapa:GetChildren() do if x.Name == "Forja" and x:FindFirstChildOfClass("ProximityPrompt") then yunque = x end end
	local tapa = yunque.Position.Y + yunque.Size.Y / 2
	revisar("La herrera golpea justo encima de su yunque", donde ~= nil and math.abs(bajo - tapa) < 0.7 and alto - bajo > 3 and math.abs(donde.X - 46) < 1.8 and math.abs(donde.Z) < 1.2,
		donde and `cae en {math.floor(donde.X * 10) / 10}, {math.floor(bajo * 10) / 10}, {math.floor(donde.Z * 10) / 10}; el yunque llega a {math.floor(tapa * 10) / 10}`)

	-- te hablan (con el cazador ya platicado: si tiene algo pendiente contigo no suelta globo, abre su plática; ver misiones)
	local suya = M.modulo("ServerScriptService/Juego/Jugadores").estado(j)
	suya.partida.mision = mision("cazar")
	M.lanzarEn("servidor", function() M.modulo("ServerScriptService/Juego/Jugadores").publicar(suya) end) M.avanzar(28) -- ya te había llamado a gritos: que descanse
	revisar("De lejos nadie te habla", #globos() == 0)
	local callados, largos, cruzados, mal = {}, {}, 0, {}
	for _, v in Aldea.Vecinos do
		irCon(v, 7)
		local g
		for _ = 1, 30 do
			M.avanzar(0.1)
			local todos = globos()
			if #todos > 1 then cruzados += 1 end
			for _, x in todos do if x.quien == v.nombre then g = x end end
			if g then break end
		end
		if not g then
			table.insert(callados, v.id)
			continue
		end
		if (utf8.len(g.dice.Text) or 999) > 120 then table.insert(largos, v.id) end
		if string.find(g.dice.Text, "nil", 1, true) or string.find(g.dice.Text, "{", 1, true) then table.insert(mal, g.dice.Text) end
		M.avanzar(1.6)
		local c, r = cuerpo(v.id), raiz(j).Position
		local hacia = plano(r - c.Head.Position).Unit
		if c.Head.CFrame.LookVector:Dot(hacia) < 0.35 then table.insert(mal, `{v.id} no te mira ({math.floor(c.Head.CFrame.LookVector:Dot(hacia) * 100) / 100})`) end
	end
	revisar("Al acercarte, cada vecino te dice algo", #callados == 0, `callados: {table.concat(callados, " ")}`)
	revisar("…con frases cortas, bien escritas, y mirándote", #largos == 0 and #mal == 0, `{table.concat(largos, " ")} {table.concat(mal, " | ")}`)
	revisar("Nunca hablan dos al mismo tiempo", cruzados <= 7, cruzados) -- uno se despide mientras el otro empieza: un cuadro

	-- irse, y no volver a oír lo mismo
	local abuelo
	for _, v in Aldea.Vecinos do if v.id == "Abuelo" then abuelo = v end end
	irCon(abuelo, 7) M.avanzar(26) -- ya pasó su descanso
	teletransportar(j, 0, 0) M.avanzar(1.5)
	revisar("Si te vas, se calla", #globos() == 0, #globos())
	irCon(abuelo, 7) M.avanzar(0.2)
	local oidas, veces = {}, 0
	for _ = 1, 6 do
		M.letrero(j, bloque("Abuelo")) M.avanzar(0.5)
		local g = globos()[1]
		if g and g.quien == "El abuelo" then
			veces += 1
			oidas[g.dice.Text] = true
		end
	end
	local distintas = 0
	for _ in oidas do distintas += 1 end
	revisar("Con «Platicar» te cuenta cosas distintas cada vez", veces == 6 and distintas >= 5, `{veces} veces, {distintas} frases`)
	local g = globos()[1]
	M.avanzar(2.5)
	revisar("Las letras van saliendo hasta que está completa", g ~= nil and g.dice.MaxVisibleGraphemes >= (utf8.len(g.dice.Text) or 0), g and g.dice.MaxVisibleGraphemes)

	-- el menú tapa todo: nadie habla
	M.letrero(j, bloque("Abuelo")) M.avanzar(0.3)
	M.pulsar(j, "Menu") M.avanzar(0.6)
	revisar("Con el menú abierto no hay globos", #globos() == 0)
	M.pulsar(j, "Menu") M.avanzar(0.6)

	-- todas las frases, de quien acaba de llegar y de quien ya tiene mucho
	local function repasar(cuando)
		local cuantas, malas = 0, {}
		M.lanzarEn(j, function()
			local Charlas = M.modulo("Players/Ana/PlayerScripts/Charlas")
			for id, renglones in Charlas.Todas do
				local dice = 0
				for i, f in renglones do
					local t = f()
					if t ~= nil then
						dice += 1
						cuantas += 1
						if type(t) ~= "string" or (utf8.len(t) or 999) > 120 or string.find(t, "nil", 1, true) or string.find(t, "%d%.%d") then table.insert(malas, `{id} {i}: {t} ({utf8.len(t)})`) end
					end
				end
				if dice < 2 then table.insert(malas, `{id} sólo sabe {dice}`) end
			end
		end)
		M.avanzar(0.1)
		revisar(`Todo lo que dicen es corto y está completo ({cuando})`, cuantas > 20 and #malas == 0, `{cuantas} frases; {table.concat(malas, " | ")}`)
	end
	repasar("quien acaba de llegar")
	preparar(j, 30, { "Espada|5", "Fuego|4", "Alba|5" }, 20, 0)
	e.partida.puntos, e.partida.monedas, e.partida.esencias = 1, 9000, 40
	M.lanzarEn("servidor", function() J.publicar(e) J.mandarInventario(e) end) M.avanzar(1)
	repasar("quien ya tiene mucho")
	revisar("La herrera avisa de los puntos sin repartir y de los ataques listos", (function()
		local si = 0
		M.lanzarEn(j, function()
			local h = M.modulo("Players/Ana/PlayerScripts/Charlas").Todas.Herrera
			local a, b = h[1](), h[2]()
			if a and string.find(a, "1 punto sin") then si += 1 end
			if b and string.find(b, "rework") then si += 1 end
		end)
		M.avanzar(0.1)
		return si == 2
	end)())

	-- lo que abre cada letrero
	local function abre(nombre, pestana)
		local p
		for _, x in mapa:GetChildren() do if x.Name == nombre and x:FindFirstChildOfClass("ProximityPrompt") and (nombre ~= "Vecino" or x:GetAttribute("Vecino") == "Maestra") then p = x end end
		teletransportar(j, p.Position.X + p.CFrame.LookVector.X * 5, p.Position.Z + p.CFrame.LookVector.Z * 5) M.avanzar(0.5)
		local si = M.letrero(j, p) M.avanzar(0.6)
		local titulo = j.PlayerGui.Menu:FindFirstChild("Titulo", true)
		local dice = titulo and titulo:GetAttribute("Texto")
		local abierto = j.PlayerGui.Menu.Enabled
		M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Menu").cerrar() end) M.avanzar(0.6)
		return si and abierto and dice ~= nil and string.find(string.lower(dice), string.lower(pestana), 1, true) ~= nil, `{nombre}: {dice}`
	end
	for nombre, pestana in { Mostrador = "Tienda", TableroMapa = "Mapa", Vecino = "Gu", Forja = "Reliquias" } do
		local si, detalle = abre(nombre, pestana)
		revisar(`Su letrero abre su parte del menú ({nombre})`, si, detalle)
	end

	-- lejos no gastan nada
	teletransportar(j, 0, -330) M.avanzar(2)
	local quedan = 0
	for _, v in Aldea.Vecinos do if cuerpo(v.id) then quedan += 1 end end
	revisar("Lejos del refugio nadie se dibuja ni se mueve", quedan == 0, quedan)
	teletransportar(j, 0, 30) M.avanzar(1)
	quedan = 0
	for _, v in Aldea.Vecinos do if cuerpo(v.id) then quedan += 1 end end
	revisar("…y al volver ahí siguen", quedan == #Aldea.Vecinos, quedan)
end

if PARTE == nil or PARTE == "patio" then
	-- ===== El patio de práctica =====
	local patio = M.workspace.Practica
	revisar("Hay tres muñecos y dos dianas, aparte del mapa y de los enemigos", #patio:GetChildren() == 5 and #Aldea.Practica == 5 and mapa:FindFirstChild("Muneco1") == nil)
	local vistos, chocan = 0, 0
	for _, p in patio:GetChildren() do
		if escondido(p) then vistos += 1 end
		if p.CanCollide and p.Anchored then chocan += 1 end
	end
	revisar("Se ven los muñecos y no sus bloques; y no se atraviesan", vistos == 5 and chocan == 5, `{vistos} y {chocan}`)

	local function tablero()
		local r = {}
		for _, g in M.workspace:GetDescendants() do
			if g.ClassName == "SurfaceGui" and g.Name == "Cuadro" and g:FindFirstChild("Segundo") then
				for _, l in g:GetChildren() do if l.ClassName == "TextLabel" then table.insert(r, l.Text) end end
				return g.Segundo.Text, table.concat(r, " / ")
			end
		end
		return nil, ""
	end
	local m1 = patio.Muneco1
	e.partida.nivel, e.partida.puntos = 1, 0
	local otro = M.entrar("Beto")
	robot(otro)
	M.avanzar(3)
	teletransportar(otro, 0, 20)
	teletransportar(j, m1.Position.X, m1.Position.Z + 6) mirar(j, m1.Position) M.avanzar(1)
	local limpio = tablero()
	revisar("El tablero empieza en blanco", limpio == "", limpio)
	local exp0, monedas0, nivel0, mision0 = atr(j, "RelExpEspada"), atr(j, "Monedas"), atr(j, "Nivel"), atr(j, "Mision")
	M.mandadosHasta()
	for _ = 1, 6 do M.pulsar(j, "Basico") M.avanzar(0.7) end
	local danos, cuentas = 0, 0
	for _, x in M.mandadosHasta() do if x == "dano" then danos += 1 elseif x == "practica" then cuentas += 1 end end
	revisar("Desde el refugio sí se le pega a un muñeco", danos >= 5, danos)
	local segundo, todo = tablero()
	revisar("El tablero dice cuánto daño haces por segundo", cuentas >= 2 and tonumber((string.gsub(segundo or "", ",", ""))) ~= nil and tonumber((string.gsub(segundo, ",", ""))) > 0, todo)
	revisar("No da experiencia, monedas, nivel ni misiones", atr(j, "RelExpEspada") == exp0 and atr(j, "Monedas") == monedas0 and atr(j, "Nivel") == nivel0 and atr(j, "Mision") == mision0,
		`{exp0}→{atr(j, "RelExpEspada")} {monedas0}→{atr(j, "Monedas")} {mision0}→{atr(j, "Mision")}`)
	local suyo
	M.lanzarEn(otro, function() suyo = true end) M.avanzar(0.1)
	revisar("Sigue de pie, en su lugar", patio:FindFirstChild("Muneco1") ~= nil and (patio.Muneco1.Position - m1.Position).Magnitude < 0.01 and suyo)

	-- la cuenta: 6 golpes iguales, uno cada 0.7 s
	local Practica = M.modulo("ServerScriptService/Juego/Practica")
	revisar("Existe la práctica del servidor", Practica ~= nil)

	-- con todo: los cuatro ataques del arma y del poder, de cada familia que aturde, quema, empuja y cura
	local fallan = {}
	for _, f in { "Hielo", "Fuego", "Rayo", "Martillo", "Espada" } do
		darReliquia(j, f, if f == "Espada" then 8 else 6, 40, 3)
		if M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[f].tipo == "poder" then ponerPoder(j, f) end
		M.avanzar(5)
		for i = 1, 4 do
			teletransportar(j, m1.Position.X, m1.Position.Z + 7) mirar(j, m1.Position)
			e.recargas, e.energia = {}, 300
			M.mandadosHasta()
			atacar(j, i, M.modulo("ReplicatedStorage/Compartido/Habilidades").Familias[f].tipo)
			M.avanzar(2.4)
			local pega = 0
			for _, x in M.mandadosHasta() do if x == "dano" then pega += 1 end end
			if pega == 0 then table.insert(fallan, `{f} {i}`) end
		end
	end
	revisar("Todos los ataques les llegan", #fallan == 0, table.concat(fallan, ", "))
	local _, antes = tablero()
	M.avanzar(6)
	local _, quieto = tablero()
	revisar("La última cuenta se queda escrita", antes == quieto, `{antes} → {quieto}`)
	do -- la cuenta es de lo que pegas tú: el golpe de tu mascota se ve, pero no entra
		local C = M.modulo("ServerScriptService/Juego/Combate")
		local muneco
		for x in C.entidades do if x.practica and plano(x.posicion() - m1.Position).Magnitude < 1 then muneco = x end end
		M.mandadosHasta()
		M.lanzarEn("servidor", function() C.golpear(e.entidad, muneco, 50, { rareza = 1, fuerza = 1, con = C.MASCOTA }) end)
		M.avanzar(1)
		local pega, cuenta = 0, 0
		for _, x in M.mandadosHasta() do if x == "dano" then pega += 1 elseif x == "practica" then cuenta += 1 end end
		revisar("El golpe de tu mascota se ve, pero la cuenta es sólo tuya", pega >= 1 and cuenta == 0, `{pega} golpes y {cuenta} cuentas`)
	end
	darReliquia(j, "Espada", 1, 1, 0)
	M.avanzar(1)
	teletransportar(j, m1.Position.X, m1.Position.Z + 6) mirar(j, m1.Position) M.avanzar(0.3)
	M.pulsar(j, "Basico") M.avanzar(1.2)
	local _, nueva = tablero()
	local function total(t) return tonumber((string.gsub(string.match(t, "En total: ([%d,]+)") or "x", ",", ""))) or -1 end
	revisar("Después de descansar, la cuenta empieza de nuevo", total(nueva) > 0 and total(nueva) < total(quieto) / 5, `{quieto} → {nueva}`)

	-- fuera del refugio no te apuntan solos
	teletransportar(j, 60, -100) mirar(j, v3(55, 3, -58)) M.avanzar(0.5)
	M.mandadosHasta()
	M.pulsar(j, "Basico") M.avanzar(1)
	local lejos = 0
	for _, x in M.mandadosHasta() do if x == "practica" then lejos += 1 end end
	revisar("Desde la selva no cuentan", lejos == 0, lejos)
end

if PARTE == nil or PARTE == "afueras" then
	-- ===== Las afueras =====
	local Afueras = M.modulo("ReplicatedStorage/Compartido/Afueras")
	local Sitios = M.modulo("ReplicatedStorage/Compartido/Sitios")
	local plan = Afueras.Plano
	teletransportar(j, -100, 0) M.avanzar(1)
	-- los senderos: que nada los tape, y que salgan justo de donde terminan los de adentro
	local bultos = {}
	for _, x in mapa:GetChildren() do
		if x:IsA("BasePart") and x.CanCollide and x.Position.Y + x.Size.Y / 2 > 1.2 and x.Position.Y - x.Size.Y / 2 < 6 and x.Size.Magnitude < 90 then table.insert(bultos, x) end
	end
	local function tapado(x, z, aire)
		for _, b in bultos do
			if math.abs(b.Position.X - x) < 30 and math.abs(b.Position.Z - z) < 30 then
				local o = b.CFrame:PointToObjectSpace(v3(x, math.clamp(b.Position.Y, 1, 5), z))
				if math.abs(o.X) < b.Size.X / 2 + aire and math.abs(o.Y) < b.Size.Y / 2 and math.abs(o.Z) < b.Size.Z / 2 + aire then return b.Name end
			end
		end
		return nil
	end
	local malos, de, sueltos = {}, { t = 0, s = 0, q = 0, p = 0 }, 0
	for i, fila in plan.filas do
		for k = 1, #fila do
			local c, x, z = string.sub(fila, k, k), plan.x0 + (k - 0.5) * 4, plan.z0 + (i - 0.5) * 4
			if de[c] then de[c] += 1 end
			if c == "t" then
				local que = tapado(x, z, 0.2)
				if que then table.insert(malos, `{que} en {x}, {z}`) end
			end
			if c ~= " " and (Aldea.letra(x, z) ~= nil or math.abs(x) < 9 and z > 80) then sueltos += 1 end
		end
		if #fila ~= #plan.filas[1] then sueltos += 1000 end
	end
	revisar("Hay senderos, surcos y tierra quemada, sin encimarse con el refugio ni con la calzada", de.t > 150 and de.s > 150 and de.q > 150 and sueltos == 0, `t {de.t}, s {de.s}, q {de.q}, encimados {sueltos}`)
	revisar("Nada tapa los senderos", #malos <= 2, `{#malos}: {table.concat(malos, "; ")}`) -- un tronco en la orilla se rodea
	local cortos = {}
	for z = -78, 78, 4 do
		for _, lado in { -1, 1 } do
			if Aldea.letra(lado * 88, z) == "t" and Aldea.letra(lado * 92, z, plan) ~= "t" then table.insert(cortos, `{lado * 90}, {z}`) end
		end
	end
	revisar("Los senderos de adentro siguen afuera", #cortos == 0, table.concat(cortos, "; "))

	-- caminando: a la puerta de los sellos, al elevador por las huertas, a la troje y a la zona roja por el sur
	e.entidad.invulnerable = 1e9
	local r = robot(j)
	for nombre, ruta in {
		["a la puerta de los sellos"] = { { -86, 0 }, { -127, 0 } },
		["al elevador, desde el patio"] = { { 90, -34 }, { 100, -42 }, { 112, -66 }, { 126, -75 } },
		["a la troje"] = { { 96, -34 }, { 101, -20 }, { 101, 26 }, { 152, 28 }, { 160, 40 } },
		["del refugio a la zona roja"] = { { 0, 78 }, { 0, 150 } },
		["por el sur, a las estelas"] = { { -12, 104 }, { -58, 100 }, { -96, 78 }, { -93, 40 }, { -93, 14 } },
	} do
		teletransportar(j, ruta[1][1], ruta[1][2]) M.avanzar(0.3)
		local falta = 0
		for i = 2, #ruta do
			local a = v3(ruta[i][1], 0, ruta[i][2])
			r.destino, r.cerca = a, 3
			M.avanzar(plano(raiz(j).Position - a).Magnitude / 15 + 0.6)
			falta = math.max(falta, plano(raiz(j).Position - a).Magnitude)
		end
		r.destino = nil
		revisar(`Se llega caminando {nombre}`, falta < 5, math.floor(falta * 10) / 10)
	end

	-- las estelas
	local estelas, orden = {}, {}
	for _, x in mapa:GetChildren() do if x:GetAttribute("DeJefe") then estelas[x:GetAttribute("DeJefe")] = x end end
	for i, s in Config.Sellos do
		local x = estelas[s.jefe]
		local p = x and x:FindFirstChildOfClass("ProximityPrompt")
		if not p or not string.find(p.ObjectText, Config.Enemigos[s.jefe].nombre, 1, true) or not string.find(p.ObjectText, "Nivel " .. Config.Enemigos[s.jefe].jefe.nivel, 1, true)
			or plano(x.Position - v3(Afueras.Estelas[i][1], 0, Afueras.Estelas[i][2])).Magnitude > 0.1 then table.insert(orden, s.jefe) end
	end
	revisar("Hay una estela por cada jefe que cierra la puerta, con su nombre y su nivel", #orden == 0, table.concat(orden, " "))
	local function aro(jefe) -- el marco de luz de su estela
		local mejor, d = nil, 9
		for _, x in M.workspace:GetDescendants() do
			if x.Name == "AroSello" and (x.Position - estelas[jefe].Position).Magnitude < d then mejor, d = x, (x.Position - estelas[jefe].Position).Magnitude end
		end
		return mejor
	end
	local function prendidas()
		local t = {}
		for _, s in Config.Sellos do
			local a = aro(s.jefe)
			if a and a.Transparency < 0.05 then table.insert(t, s.jefe) end
		end
		return table.concat(t, " ")
	end
	local dentro = {}
	for _, s in Config.Sellos do
		local a, x = aro(s.jefe), estelas[s.jefe]
		local o = a and x.CFrame:PointToObjectSpace(a.Position)
		if not o or math.abs(o.X) > 1.6 or o.Z > -0.05 or o.Z < -1.2 or math.abs(a.Color.R - s.color.R) + math.abs(a.Color.G - s.color.G) + math.abs(a.Color.B - s.color.B) > 0.01 then table.insert(dentro, `{s.jefe} {o}`) end
	end
	revisar("Cada una lleva el emblema de su jefe en la cara de enfrente", #dentro == 0, table.concat(dentro, "; "))
	revisar("Sin vencer a nadie, todas están apagadas", prendidas() == "", prendidas())
	j:SetAttribute("VencidoJefeFaraon", 1) M.avanzar(1.2)
	revisar("Al vencer a un jefe se enciende la suya, y nada más ésa", prendidas() == "JefeFaraon", prendidas())

	-- leerlas
	local function letreros()
		local t = {}
		for _, g in j.PlayerGui:GetDescendants() do if g.ClassName == "BillboardGui" and g.Name == "Letrero" then table.insert(t, g) end end
		return t
	end
	teletransportar(j, -111, 0) M.avanzar(0.6)
	revisar("Por en medio del camino no sale ningún letrero", #letreros() == 0, #letreros())
	local function leer(jefe)
		local x = estelas[jefe]
		local p = x.CFrame * M.CFrame.new(0, 0, -6)
		teletransportar(j, p.X, p.Z) M.avanzar(0.6)
		local sale, sombra = #letreros(), nil
		M.lanzarEn(j, function() sombra = x:FindFirstChildOfClass("ProximityPrompt"):GetAttribute("Sombra") end) M.avanzar(0.05) -- lo pone su aparato
		local si = M.letrero(j, x) M.avanzar(0.6)
		local titulo, nombre = j.PlayerGui.Menu:FindFirstChild("Titulo", true), j.PlayerGui.Menu:FindFirstChild("Nombre", true)
		return { sale = sale, sombra = sombra, si = si, abierto = j.PlayerGui.Menu.Enabled, titulo = titulo and titulo:GetAttribute("Texto"), nombre = nombre and nombre.Text }
	end
	local function cerrar() M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Menu").cerrar() end) M.avanzar(0.6) end
	local fallan = {}
	for _, s in Config.Sellos do
		local q = leer(s.jefe)
		local sitio = Sitios.de(s.jefe)
		local espera = if sitio.secreto then "Lugar desconocido" else sitio.nombre
		if q.sale ~= 1 or not q.si or not q.abierto or string.lower(q.titulo or "") ~= "mapa" or q.nombre ~= espera or q.sombra ~= (s.jefe ~= "JefeFaraon") then
			table.insert(fallan, `{s.jefe}: {q.sale} {q.si} {q.titulo} «{q.nombre}» sombra {q.sombra}`)
		end
		cerrar()
	end
	revisar("Al leer cada una se abre el mapa en su jefe; en sombra si no lo has vencido", #fallan == 0, table.concat(fallan, "; "))
	leer("JefeLeviatan")
	M.tocarNombre(j, "Guiame") M.avanzar(0.6)
	local va
	M.lanzarEn(j, function() va = M.modulo("Players/Ana/PlayerScripts/Rastro").a() end) M.avanzar(0.1)
	revisar("…y de ahí «Guíame» te lleva con él", va == "JefeLeviatan" and not j.PlayerGui.Menu.Enabled, va)
	leer("JefeGuerra")
	local nombre = j.PlayerGui.Menu:FindFirstChild("Nombre", true)
	revisar("Aunque vayas siguiendo un rastro, la estela enseña a su jefe", nombre and nombre.Text == Sitios.de("JefeGuerra").nombre, nombre and nombre.Text)
	cerrar()

	-- lo sembrado y el pasto (en el celular, sólo se ve lo que tienes cerca)
	teletransportar(j, 128, 10)
	M.avanzar(3)
	local cuenta, fueraDeSurco = {}, 0
	for _, x in M.workspace.Paisaje:GetDescendants() do
		if x:IsA("BasePart") then
			for _, c in Afueras.Campos do
				if x.Position.X > c.x0 and x.Position.X < c.x1 and x.Position.Z > c.z0 and x.Position.Z < c.z1 and x.Name ~= "Tapete" then
					cuenta[c.que] = (cuenta[c.que] or 0) + 1
					local d = (x.Position.Z - c.z0 - c.surco / 2) % c.surco
					if math.min(d, c.surco - d) > 1.2 then fueraDeSurco += 1 end
				end
			end
		end
	end
	revisar("Los tres campos están sembrados, cada planta en su surco", (cuenta.FlorA or 0) > 30 and (cuenta.Junco or 0) > 30 and (cuenta.FlorB or 0) > 30 and fueraDeSurco <= 6, `FlorA {cuenta.FlorA}, Junco {cuenta.Junco}, FlorB {cuenta.FlorB}, fuera {fueraDeSurco}`)
end
fin()
