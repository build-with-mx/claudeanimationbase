-- PARTES: parte=selva | parte=roja
-- Los dos terrenos con lomas (la selva y el campo de batalla de la zona roja): el piso está donde dicen los datos y nada importante quedó en
-- una orilla ni en lo hondo. En la selva, además, los golpes y los enemigos suben y bajan con el terreno; en los dos, lo que se ve (orillas,
-- pasto, río, lava, copas) está en su lugar.
local ROJA = M.datos.parte == "roja"
if not ROJA then M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.KeyboardAndMouse end -- en la computadora está todo a la vista; en el celular, lo que tienes cerca
vestir()
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local R = M.modulo("ReplicatedStorage/Compartido/Relieve")
local J, En = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Enemigos")
local Campamentos = M.modulo("ServerScriptService/Juego/Campamentos")
local mapa, lomas = M.workspace.Mapa, M.workspace.Lomas
local C = if ROJA then R.Roja else R.Selva
local X0, Z0, L, NX, NZ = C.X0, C.Z0, C.Lado, C.NX, C.NZ

-- ===== El piso =====
local deLomas = { FilterDescendantsInstances = { lomas } }
local malos, vistos = {}, 0
for i = 0, NZ - 1, 3 do
	for k = i % 3, NX - 1, 3 do
		local x, z = X0 + (k + 0.5) * L, Z0 + (i + 0.5) * L
		local h = M.workspace:Raycast(v3(x, 40, z), v3(0, -60, 0), deLomas)
		local toca = R.nivel(x, z) * 2
		vistos += 1
		-- el agua y la lava no chocan: el rayo las atraviesa y llega al fondo
		if not h or (math.abs(h.Position.Y - toca) > 0.12 and h.Instance.Name ~= "Agua" and h.Instance.Name ~= "Lava") then
			table.insert(malos, `({x}, {z}) {h and h.Position.Y} y no {toca}`)
		end
	end
end
revisar("El piso está a la altura que dicen los datos", #malos == 0 and vistos > NX * NZ / 10, `{vistos} cuadros; {#malos} mal: {table.concat(malos, "; ", 1, math.min(4, #malos))}`)
local altos, saltos = 0, 0
for i = 1, NZ do
	for k = 1, NX do
		local n = R.nivel(X0 + (k - 0.5) * L, Z0 + (i - 0.5) * L)
		altos = math.max(altos, n)
		for _, d in { { 1, 0 }, { 0, 1 } } do
			if k + d[1] <= NX and i + d[2] <= NZ and math.abs(R.nivel(X0 + (k - 0.5 + d[1]) * L, Z0 + (i - 0.5 + d[2]) * L) - n) > 2 then saltos += 1 end
		end
	end
end
revisar("Hay lomas, y ningún escalón es más alto que un salto", altos >= 4 and saltos == 0, `hasta {altos * 2} de alto; {saltos} de más`)

-- ¿Todo lo que hay a esa distancia está a la misma altura y seco?
local function parejo(x, z, radio)
	local n = R.nivel(x, z)
	if n < 0 then return false end
	for a = 0, 15 do
		for _, r in { radio, radio * 0.5 } do
			if R.nivel(x + math.cos(a * math.pi / 8) * r, z + math.sin(a * math.pi / 8) * r) ~= n then return false end
		end
	end
	return true
end
for _, c in Campamentos.Lista do
	if R.en(c.x, c.z) == C then revisar(`Campamento de {c.tipo} ({c.x}, {c.z}): piso parejo y seco`, parejo(c.x, c.z, 19)) end
end
local cojos = {}
for _, p in mapa:GetDescendants() do
	if p:IsA("BasePart") and p:GetAttribute("CofreId") and R.en(p.Position.X, p.Position.Z) == C and not parejo(p.Position.X, p.Position.Z, 4) then table.insert(cojos, p:GetAttribute("CofreId")) end
end
revisar("Ningún cofre quedó en lo hondo ni en una orilla", #cojos == 0, table.concat(cojos, " "))
local ahogados = {}
for _, m in En.lista() do
	local x, z = m.casa.X, m.casa.Z
	if not m.info.jefe and R.en(x, z) == C and (R.nivel(x, z) < 0 or math.abs(m.casa.Y - R.piso(x, z)) > 0.6) then table.insert(ahogados, `{m.tipo} ({math.floor(x)}, {math.floor(z)})`) end
end
revisar("Cada enemigo nace en su piso", #ahogados == 0, table.concat(ahogados, " "))
local torcidas = {}
for _, h in C.Huellas do
	local g = math.rad(h[3])
	local n = R.nivel(h[1], h[2])
	for s = -3, 3, 3 do
		if R.nivel(h[1] + math.cos(g) * s, h[2] - math.sin(g) * s) ~= n then table.insert(torcidas, `({h[1]}, {h[2]})`) break end
	end
end
revisar("Los senderos no cuelgan de una orilla", #torcidas <= 6, `{#torcidas} de {#C.Huellas}: {table.concat(torcidas, " ", 1, math.min(#torcidas, 8))}`)
local volando = {}
for _, lista in { C.Arboles, C.Rocas } do
	for _, a in lista do
		if not parejo(a.x, a.z, 1.4) then table.insert(volando, `{a.que} ({a.x}, {a.z})`) end
	end
end
revisar("Árboles y rocas, con el pie en la tierra", #volando == 0, `{#volando}: {table.concat(volando, " ", 1, math.min(#volando, 6))}`)
for _, p in C.Puentes do
	local todo = { FilterDescendantsInstances = { mapa, lomas } }
	local peor = 0
	local fin = if p.ancho < 6 then p.largo - 1 else p.largo + 5 -- la espada caída: sólo su hoja
	for s = -fin, fin, 3 do
		local x, z = p.x + p.sen * s, p.z + p.cos * s
		local h = M.workspace:Raycast(v3(x, 12, z), v3(0, -20, 0), todo)
		peor = math.max(peor, if h then math.abs(h.Position.Y - R.piso(x, z)) else 9)
	end
	revisar(`Puente ({p.x}, {p.z}): se camina a la altura de los datos`, peor < 0.35, string.format("hasta %.2f de diferencia", peor))
end

-- ===== El campo de batalla =====
if ROJA then
	local todo = { FilterDescendantsInstances = { mapa, lomas } }
	local function toca(x, z) -- la altura de lo primero que pisas ahí
		local h = M.workspace:Raycast(v3(x, 14, z), v3(0, -30, 0), todo)
		return if h then h.Position.Y else -99
	end
	for _, c in C.Costras do
		local y = toca(c.x, c.z)
		if math.abs(y) > 0.12 then revisar(`Costra ({c.x}, {c.z}): a ras de la orilla`, false, y) end
	end
	local j = M.entrar("Ana")
	local r = robot(j)
	M.avanzar(3)
	local e = J.estado(j)
	preparar(j, 40, { "Espada|3" }, 30, 0)
	for _, m in En.lista() do m.entidad.aturdido = 1e9 end -- que nadie más estorbe
	local function vida(x, z, y, t) -- qué parte de tu vida pierdes parado ahí
		e.entidad.invulnerable = 0
		teletransportar(j, x, z)
		raiz(j).CFrame = M.CFrame.new(x, y, z)
		hum(j).Health = hum(j).MaxHealth
		M.avanzar(t)
		local pierde = 1 - hum(j).Health / hum(j).MaxHealth
		e.entidad.invulnerable = 1e9
		teletransportar(j, 0, 0)
		M.avanzar(2) -- que se apague
		return pierde
	end
	-- un pedazo de lava sin costras, puentes ni nadie cerca
	local hondo
	for _, q in C.Cauce do
		local solo = R.lava(q[1], q[2]) and math.abs(q[1]) > 40
		for _, m in En.lista() do solo = solo and plano(m.pos - v3(q[1], 0, q[2])).Magnitude > 45 end
		for a = 0, 7 do solo = solo and R.lava(q[1] + math.cos(a * math.pi / 4) * 3, q[2] + math.sin(a * math.pi / 4) * 3) end
		if solo and not hondo then hondo = q end
	end
	revisar("Hay un tramo de lava sin nada encima", hondo ~= nil)
	local quema = vida(hondo[1], hondo[2], R.FONDO + 3, 3)
	revisar("La lava quema a quien la pisa: en tres segundos, de un décimo a un cuarto de su vida", quema > 0.1 and quema < 0.25, quema)
	local enSuelo = R.piso(0, 240)
	revisar("…y en tierra firme no", vida(0, 240, enSuelo + 3, 3) == 0, enSuelo)
	local peorPuente = 0
	for _, p in C.Puentes do peorPuente = math.max(peorPuente, vida(p.x, p.z, R.piso(p.x, p.z) + 3, 2)) end
	revisar("…ni sobre los puentes", peorPuente == 0, peorPuente)
	local peorCostra = 0
	for i = 1, 4 do peorCostra = math.max(peorCostra, vida(C.Costras[i].x, C.Costras[i].z, 3, 1.5)) end
	revisar("…ni en las costras que se brincan", peorCostra == 0, peorCostra)

	-- el trono se sube caminando
	teletransportar(j, 0, 428)
	r.destino = v3(0, 0, 451)
	M.avanzar(4)
	r.destino = nil
	revisar("Al trono se sube caminando", math.abs(raiz(j).Position.Y - 3 - 8) < 0.6, raiz(j).Position.Y - 3)
	-- los fortines: por la puerta se entra
	for _, lado in { -1, 1 } do
		teletransportar(j, lado * 176.5, 398)
		r.destino = v3(lado * 176.5, 0, 424)
		M.avanzar(4)
		r.destino = nil
		local p = raiz(j).Position
		revisar(`Al fortín {if lado < 0 then "rojo" else "azul"} se entra por su puerta`, p.Z > 418 and math.abs(p.Y - 3 - 4) < 0.6, `{p.X}, {p.Y - 3}, {p.Z}`)
	end
	-- el yelmo se cruza por dentro
	teletransportar(j, 106, 300)
	r.destino = v3(150, 0, 300)
	M.avanzar(4.5)
	r.destino = nil
	revisar("El yelmo del gigante se cruza por dentro", raiz(j).Position.X > 144, raiz(j).Position.X)

	-- lo que se ve
	teletransportar(j, 0, 250)
	M.avanzar(25)
	local cuenta, orillas = {}, 0
	local paisaje
	M.lanzarEn(j, function() paisaje = M.workspace:FindFirstChild("Paisaje") end)
	for _, p in paisaje:GetDescendants() do
		if p:IsA("BasePart") then
			cuenta[p.Name] = (cuenta[p.Name] or 0) + 1
			if string.find(p.Name, "^Ceniza%u$") or string.find(p.Name, "^Pena%u$") or string.find(p.Name, "^Brasa%u$") then orillas += 1 end
		end
	end
	revisar("Cada escalón de ceniza tiene su orilla", orillas > 330, orillas)
	local faltan = {}
	for _, que in { "PuertaRoja", "EspadaGigante", "LanzaGigante", "YelmoGigante", "EscudoGigante", "HachaGigante", "ManoGigante", "TronoGigante", "CaraVolcan", "PuenteNegro", "EspadaPuente", "FuerteTorre", "FuertePuerta", "FlechaA", "ArbolBrasa", "Fumarola", "MataCeniza" } do
		if not cuenta[que] then table.insert(faltan, que) end
	end
	revisar("Están todas las piezas de los gigantes", #faltan == 0, table.concat(faltan, " "))
	-- en el celular, lo chico sólo por donde andas
	local function chicas(x, z, radio) -- cuántas matas de pasto se ven cerca de ahí, y cuántas en total
		local ahi, todas, lejos = 0, 0, 0
		for _, p in paisaje:GetChildren() do
			if p:IsA("BasePart") and string.find(p.Name, "^Pasto") then
				todas += 1
				local d = plano(p.Position - v3(x, 0, z)).Magnitude
				if d < radio then ahi += 1 end
				lejos = math.max(lejos, d)
			end
		end
		return ahi, todas, lejos
	end
	teletransportar(j, 0, -250)
	M.avanzar(4)
	local ahi, todas, lejos = chicas(0, -250, 100)
	local function cuantas()
		local n = 0
		for _, p in paisaje:GetDescendants() do if p:IsA("BasePart") then n += 1 end end
		return n
	end
	local function sombras(x, z) -- árboles de cerca que hacen sombra y que no; y lo más lejano que todavía la hace (sin contar lo altísimo)
		local si, no, lejos = 0, 0, 0
		for _, p in paisaje:GetChildren() do
			if p:IsA("BasePart") then
				local d = plano(p.Position - v3(x, 0, z)).Magnitude
				if d < 100 and string.find(p.Name, "^Arbol%u$") then
					if p.CastShadow then si += 1 else no += 1 end
				end
				if p.CastShadow and p.Size.Y < 36 then lejos = math.max(lejos, d) end
			end
		end
		return si, no, lejos
	end
	local si, no, hasta = sombras(0, -250)
	local piezas = cuantas()
	revisar("En el celular hace sombra lo que tienes cerca y nada más", si > 8 and no == 0 and hasta < 255, `{si} árboles con y {no} sin; la más lejana a {hasta}`)
	revisar("En la selva ves el pasto que tienes cerca, y el de lejos se guarda", ahi > 120 and lejos < 280, `{ahi} cerca, {todas} en total, la más lejana a {lejos}`)
	revisar("Cabe en un celular (selva)", piezas < 5600, piezas)
	teletransportar(j, 0, 250)
	M.avanzar(4)
	local otra = chicas(0, -250, 100)
	piezas = cuantas()
	revisar("…y en la zona roja ya no cargas con él", otra == 0, otra)
	local quedan, _, llega = sombras(0, -250)
	revisar("…ni con las sombras de la selva", quedan == 0, quedan)
	_, _, llega = sombras(0, 250)
	revisar("…y ahí también hace sombra sólo lo de cerca", llega > 60 and llega < 255, llega)
	revisar("Cabe en un celular (zona roja)", piezas < 5600, piezas)
	teletransportar(j, 0, -250)
	M.avanzar(4)
	revisar("Al volver, ahí sigue", chicas(0, -250, 100) == ahi, ahi)
	local vuelven, faltanles = sombras(0, -250)
	revisar("…con sus sombras", vuelven == si and faltanles == 0, `{vuelven} de {si}`)
	teletransportar(j, 0, 250)
	M.avanzar(3)
	-- la lava: siempre un cuadro a la vez, y los cuatro se turnan
	local piso, salidos, juntos = lomas:FindFirstChild("Lava"), {}, 0
	for _ = 1, 40 do
		M.avanzar(1 / 30)
		local n = 0
		M.lanzarEn(j, function()
			for _, t in piso:GetChildren() do
				if t.ClassName == "Texture" and t.Transparency < 0.5 then n += 1 salidos[t.Name] = true end
			end
		end)
		if n ~= 1 then juntos += 1 end
	end
	local cuantos = 0
	for _ in salidos do cuantos += 1 end
	revisar("La lava se mueve: un cuadro a la vez, los cuatro por turno", juntos == 0 and cuantos == 4, `{cuantos} cuadros; {juntos} veces encimados o sin dibujo`)
	teletransportar(j, hondo[1] + 9, hondo[2])
	M.avanzar(1.5)
	local suena
	M.lanzarEn(j, function()
		local p = paisaje:FindFirstChild("Rumor")
		suena = p and p:FindFirstChildOfClass("Sound").Playing
	end)
	revisar("Cerca de la lava se oye cómo borbotea", suena == true, suena)
	teletransportar(j, 0, 0)
	M.avanzar(1.5)
	M.lanzarEn(j, function() suena = paisaje.Rumor:FindFirstChildOfClass("Sound").Playing end)
	revisar("…y en el refugio no", suena == false, suena)
	fin()
	return
end

-- ===== Golpes y enemigos =====
local deMapa = { FilterDescendantsInstances = { mapa } }
local j = M.entrar("Ana")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
preparar(j, 40, { "Martillo|3", "Fuego|3" }, 30, 0)
-- Un lugar seco donde en 8 studs se suben dos escalones, sin nada en medio. `mas`: que ocho studs después siga igual de alto.
local function cuesta(sube, mas)
	for i = 8, NZ - 9 do
		for k = 8, NX - 9 do
			local x, z = X0 + (k + 0.5) * L, Z0 + (i + 0.5) * L
			if math.abs(x) < 40 or math.abs(z + 260) < 30 then continue end
			for _, d in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } } do
				local x2, z2 = x + d[1] * 8, z + d[2] * 8
				local a, b = R.nivel(x, z), R.nivel(x2, z2)
				if a >= 0 and b >= 0 and b - a == sube and parejo(x, z, 1.5) and parejo(x2, z2, 1.5) and not M.workspace:Raycast(v3(x, math.max(a, b) * 2 + 3, z), v3(x2 - x, 0, z2 - z), deMapa)
					and not M.workspace:Raycast(v3(x, 60, z), v3(0, a * 2 - 59, 0), deMapa) and not M.workspace:Raycast(v3(x2, 60, z2), v3(0, b * 2 - 59, 0), deMapa) then
					local lejos = true
					for _, c in Campamentos.Lista do lejos = lejos and (v3(c.x, 0, c.z) - v3(x, 0, z)).Magnitude > 30 end
					if mas and not (parejo(x2 + d[1] * 8, z2 + d[2] * 8, 1.5) and R.nivel(x2 + d[1] * 8, z2 + d[2] * 8) == b) then lejos = false end
					if lejos then return v3(x, a * 2, z), v3(x2, b * 2, z2) end
				end
			end
		end
	end
	return nil, nil
end
local m = nil
for _, x in En.lista() do
	if x.tipo == "Saqueador" and not m then m = x elseif not x.info.jefe then x.entidad.aturdido = 1e9 end
end
local quitarVida = m.entidad.quitarVida
local golpes = 0
m.entidad.quitarVida = function(...) golpes += 1 return quitarVida(...) end
local function pon(p)
	M.lanzarEn("servidor", function()
		m.vida, m.vidaMax = 1e6, 1e6
		m.pos, m.casa, m.objetivo = v3(p.X, m.pos.Y - R.piso(m.pos.X, m.pos.Z) + p.Y, p.Z), p, nil
		m.raiz.CFrame = M.CFrame.new(m.pos)
		m.entidad.aturdido = 1e9
	end)
end
for _, caso in { { 2, "cuesta arriba" }, { -2, "cuesta abajo" } } do
	local yo, el = cuesta(caso[1])
	if not yo then
		revisar(`Hay dónde pelear {caso[2]}`, false)
		continue
	end
	for _, tipo in { "arma", "poder" } do
		teletransportar(j, yo.X, yo.Z)
		pon(el)
		mirar(j, v3(el.X, yo.Y + 3, el.Z))
		M.avanzar(1)
		golpes = 0
		for _ = 1, 4 do
			e.energia, e.recargas = 200, {}
			raiz(j).CFrame = M.CFrame.lookAt(v3(yo.X, yo.Y + 3, yo.Z), v3(el.X, yo.Y + 3, el.Z))
			atacar(j, 1, tipo)
			M.avanzar(0.9)
		end
		revisar(`{if tipo == "arma" then "El arma" else "El poder"} pega {caso[2]}`, golpes >= 2, `{golpes} golpes de 4, de ({yo.X}, {yo.Y}, {yo.Z}) a ({el.X}, {el.Y}, {el.Z})`)
	end
end
-- Lo bajito (una barricada, un cajón) no para los golpes: le pasan por encima. Una pared sí.
for _, caso in { { 3.4, "Una barricada no para" }, { 9, "Una pared sí para" } } do
	local alto, tapa = caso[1], nil
	M.lanzarEn("servidor", function()
		tapa = M.crear("Part")
		tapa.Name, tapa.Anchored, tapa.Size, tapa.CFrame = "Estorbo", true, v3(12, alto, 2), M.CFrame.new(0, alto / 2, -133)
		tapa.Parent = mapa
	end)
	M.mapaCambio()
	for _, lejos in if alto < 4 then { 14, 7 } else { 14 } do -- el poder que se lanza y el que pega de cerca (la explosión sí rodea una pared delgada)
		local yo, el = v3(0, 3, -133 + lejos / 2), v3(0, 0, -133 - lejos / 2)
		teletransportar(j, yo.X, yo.Z)
		pon(el)
		M.avanzar(1)
		golpes = 0
		for _ = 1, 4 do
			e.energia, e.recargas = 200, {}
			raiz(j).CFrame = M.CFrame.lookAt(yo, v3(el.X, 3, el.Z))
			atacar(j, 1, "poder")
			M.avanzar(0.9)
		end
		revisar(`{caso[2]} el poder, a {lejos}`, if alto < 4 then golpes >= 3 else golpes == 0, `{golpes} golpes de 4`)
	end
	M.lanzarEn("servidor", function() tapa:Destroy() end)
	M.mapaCambio()
end
-- Persigue loma arriba, con los pies en cada escalón.
do
	local abajo, orilla = cuesta(2, true)
	local arriba = orilla + plano(orilla - abajo)
	teletransportar(j, arriba.X, arriba.Z)
	pon(abajo)
	M.lanzarEn("servidor", function() m.entidad.aturdido = 0 end)
	local flota, racha, seguido = 0, 0, 0 -- a veces le toca un escalón doble (4 studs): se vale, si lo sube en un parpadeo
	for _ = 1, 60 do
		hum(j).Health = hum(j).MaxHealth
		M.avanzar(0.1)
		local falta = math.abs(m.pos.Y - R.piso(m.pos.X, m.pos.Z))
		flota = math.max(flota, falta)
		racha = if falta > 1 then racha + 1 else 0
		seguido = math.max(seguido, racha)
	end
	revisar("Un enemigo sube la loma para alcanzarte", plano(m.pos - raiz(j).Position).Magnitude < 11 and math.abs(m.pos.Y - arriba.Y) < 0.6 and flota < 4 and seguido <= 3, string.format("quedó a %.1f, en y %.1f (la loma, %.1f); en el camino flotó %.2f, por %.1f s", plano(m.pos - raiz(j).Position).Magnitude, m.pos.Y, arriba.Y, flota, seguido / 10))
	M.lanzarEn("servidor", function() m.entidad.aturdido = 1e9 end)
end

-- ===== Lo que se ve =====
M.avanzar(25)
local paisaje
M.lanzarEn(j, function() paisaje = M.workspace:FindFirstChild("Paisaje") end)
local Selva, Vfx, Paisaje
M.lanzarEn(j, function()
	Selva, Vfx, Paisaje = M.modulo("Players/Ana/PlayerScripts/Selva"), M.modulo("Players/Ana/PlayerScripts/Vfx"), M.modulo("Players/Ana/PlayerScripts/Paisaje")
end)
local pasto, malPuesto, flotando, taludes = 0, 0, 0, 0
for _, p in paisaje:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	if string.find(p.Name, "^Pasto") or string.find(p.Name, "^Flor%u") or p.Name == "Trebol" then
		local x, z = p.Position.X, p.Position.Z
		if R.en(x, z) == C then
			pasto += 1
			local bien, toca = false, false -- la mata mide algo: se perdona la que asoma medio stud a la orilla
			M.lanzarEn(j, function()
				for _, q in { { 0, 0 }, { 0.6, 0 }, { -0.6, 0 }, { 0, 0.6 }, { 0, -0.6 } } do
					bien = bien or Selva.pasto(x + q[1], z + q[2]) == true
					local alto = p.Position.Y - R.piso(x + q[1], z + q[2])
					toca = toca or (alto > -0.4 and alto < 2.6)
				end
			end)
			if not bien then malPuesto += 1 end
			if not toca then flotando += 1 end
		end
	elseif string.find(p.Name, "^Talud") then
		taludes += 1
	end
end
revisar("El pasto crece sólo en el pasto (ni en puentes, ni senderos, ni agua)", pasto > 700 and malPuesto == 0, `{pasto} matas, {malPuesto} donde no va`)
revisar("…y pegado a su suelo", flotando == 0, flotando)
revisar("Cada escalón tiene su orilla", taludes > 900, taludes)
local s1, s2, s3
M.lanzarEn(j, function() s1, s2, s3 = Vfx.suelo(v3(0, 9, 0)), Vfx.suelo(v3(0, 9, -300)), Vfx.suelo(v3(R.CASCADA.X - 6, 9, R.CASCADA.Z + 6)) end)
revisar("Las marcas de los golpes van a la altura del suelo", math.abs(s1.Y) < 0.1 and math.abs(s2.Y - 3.6) < 0.1 and math.abs(s3.Y - R.AGUA) < 0.1, `{s1.Y}, {s2.Y}, {s3.Y}`)

-- el río: siempre se ve uno de sus cuatro cuadros, y se turnan
local salidos, juntos = {}, 0
for _ = 1, 40 do
	M.avanzar(1 / 30)
	local n = 0
	for i = 1, 4 do
		for _, que in { "Rio" .. i } do
			local p = paisaje:FindFirstChild(que)
			if p and p.Transparency < 0.5 then n += 1 salidos[que] = true end
		end
	end
	if n ~= 1 then juntos += 1 end
end
local cuantos = 0
for _ in salidos do cuantos += 1 end
revisar("El río corre: un cuadro a la vez, los cuatro por turno", juntos == 0 and cuantos == 4, `{cuantos} cuadros; {juntos} veces encimados o sin agua`)
local rio = paisaje:FindFirstChild("Rio1")
revisar("…y su dibujo cae justo sobre el cauce", rio ~= nil and math.abs(rio.Position.X - R.RIO.x) < 0.6 and math.abs(rio.Position.Z - R.RIO.z) < 0.6, rio and `{rio.Position.X}, {rio.Position.Z} y el cauce {R.RIO.x}, {R.RIO.z}`)
local lisa = lomas:FindFirstChild("Agua")
local tapada
M.lanzarEn(j, function() tapada = lisa.Transparency end)
revisar("El agua de repuesto se esconde", tapada == 1, tapada)

-- caminar por el agua salpica y suena; en la orilla se acaba
local agua = C.Cauce[math.floor(#C.Cauce / 2)]
teletransportar(j, agua[1], agua[2])
M.avanzar(0.3)
revisar("Se camina por el fondo: el agua llega a las rodillas", R.agua(agua[1], agua[2]) and math.abs(raiz(j).Position.Y - 3 - R.FONDO) < 1.2, raiz(j).Position.Y)
local function vado()
	local p = paisaje:FindFirstChild("Vado")
	return p ~= nil and p:FindFirstChildOfClass("ParticleEmitter").Enabled, p ~= nil and p:FindFirstChildOfClass("Sound").Volume or 0
end
local sigue = C.Cauce[math.floor(#C.Cauce / 2) + 6]
r.destino = v3(sigue[1], 0, sigue[2])
M.avanzar(0.6)
local moja, suena = vado()
revisar("Al caminar en el río salpicas y se oye", moja and suena > 0.2, suena)
r.destino = nil
teletransportar(j, 0, -150)
r.destino = v3(0, 0, -120)
M.avanzar(1.5)
r.destino = nil
moja, suena = vado()
revisar("…y en tierra ya no", not moja and suena == 0, suena)

-- la copa que se atraviesa entre la cámara y tú se aclara, y luego vuelve
local arbol, copa = nil, nil
for _, a in C.Arboles do
	if a.que == "ArbolA" and not arbol then
		for _, p in paisaje:GetChildren() do
			if p.Name == "ArbolA" and plano(p.Position - v3(a.x, 0, a.z)).Magnitude < 3 then arbol, copa = a, p end
		end
	end
end
teletransportar(j, arbol.x + 5, arbol.z)
M.camaraDe[j] = function(c) -- justo del otro lado de la copa
	local yo = c.Position + v3(0, 1.5, 0)
	return M.CFrame.lookAt(copa.Position + (copa.Position - yo).Unit * 8, yo)
end
M.avanzar(1.5)
local velo
M.lanzarEn(j, function() velo = copa.LocalTransparencyModifier end)
revisar("Una copa que te tapa se vuelve transparente", velo > 0.6, velo)
M.camaraDe[j] = nil
teletransportar(j, 0, 30)
M.avanzar(2)
M.lanzarEn(j, function() velo = copa.LocalTransparencyModifier end)
revisar("…y al irte vuelve a verse", velo == 0, velo)

-- en un aparato lento se quita pasto, y nada más
local function cuenta()
	local p, a = 0, 0
	for _, x in paisaje:GetDescendants() do
		if x:IsA("BasePart") then
			if string.find(x.Name, "^Pasto") then p += 1 elseif string.find(x.Name, "^Arbol") then a += 1 end
		end
	end
	return p, a
end
for _ = 1, 30 do -- que acabe de vestirse
	local listo
	M.lanzarEn(j, function() listo = Paisaje.vestido() >= 1 end)
	if listo then break end
	M.avanzar(2)
end
local p0, a0 = cuenta()
M.lanzarEn(j, function() Paisaje.aligerar(1) end)
M.avanzar(10) -- de a poquito: en la computadora son miles
local p1, a1 = cuenta()
M.lanzarEn(j, function() Paisaje.aligerar(2) end)
M.avanzar(10) -- de a poquito: en la computadora son miles
local p2, a2 = cuenta()
local function menudas()
	local n = 0
	for _, x in paisaje:GetDescendants() do if x:IsA("BasePart") and x.CastShadow and x.Size.Magnitude < 16 then n += 1 end end
	return n
end
local antes = menudas()
if ROJA then -- irse y volver no se las devuelve
	teletransportar(j, 0, -250) M.avanzar(4)
	antes = math.max(antes, menudas())
	teletransportar(j, 0, 250) M.avanzar(4)
end
revisar("…y sin las sombras de lo chico", math.max(antes, menudas()) == 0, `{antes} {menudas()}`)
revisar("Un aparato lento se queda con menos pasto, pero con todos sus árboles", p1 < p0 * 0.62 and p1 > p0 * 0.38 and p2 == 0 and a1 == a0 and a2 == a0, `pasto {p0}, {p1}, {p2}; árboles {a0}, {a2}`)
fin()
