-- La pantalla de juego en pixel art: letras, recuadros, avisos, barra del jefe, números de daño y nombres de los enemigos.
-- PARTES: parte=piezas | parte=aparatos | parte=botones,cuales=1-7 | parte=botones,cuales=8-13
vestir("JefePiedra", table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local UIS, cam = M.servicios.UserInputService, M.workspace.CurrentCamera
local function entrar(nombre, w, h, entrada)
	cam.ViewportSize = { X = w, Y = h }
	UIS.PreferredInput = M.Enum.PreferredInput[entrada]
	local j = M.entrar(nombre)
	robot(j)
	M.avanzar(3)
	J.estado(j).entidad.invulnerable = 1e9
	return j
end
local function interfaz(j) return M.modulo(`Players/{j.Name}/PlayerScripts/Interfaz`) end

local parte = M.datos.parte
if parte == nil or parte == "piezas" then
	local j = entrar("Ana", 896, 414, "Touch")
	local gui = j.PlayerGui.Reliquias

	-- todo con las dos letras del juego y sin esquinas redondas ni filos lisos
	local letras, redondas = {}, {}
	for _, x in gui:GetDescendants() do
		if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and x.Text ~= "" and x.Font.Name ~= "Arcade" and x.Font.Name ~= "Oswald" then letras[x.Font.Name .. " " .. x.Text] = true end
		if x.ClassName == "UICorner" or (x.ClassName == "UIStroke" and x.LineJoinMode.Name ~= "Miter") then redondas[x.Parent.Name] = true end
	end
	local function nombres(t) local r = {} for n in t do table.insert(r, n) end return table.concat(r, ", ") end
	revisar("La pantalla sólo usa letra de pixeles y la de leer", next(letras) == nil, nombres(letras))
	revisar("Nada redondo ni liso: recuadros de cuadritos y medallones pintados", next(redondas) == nil, nombres(redondas))
	local medallones, sinPintar = 0, {}
	local botones
	M.lanzarEn(j, function() botones = interfaz(j).botones end)
	for _, r in { botones.habilidades[1], botones.habilidades[2], botones.habilidades[3], botones.esquivar } do
		medallones += 1
		for _, n in { "PlatoG", "AroG", "TelonG" } do
			local i = r:FindFirstChild(n)
			if not (i and string.find(i.Image, "%d")) then table.insert(sinPintar, r.Name .. "." .. n) end
		end
	end
	revisar("Cada botón de ataque lleva su medallón pintado", medallones >= 4 and #sinPintar == 0, `{medallones} botones; {table.concat(sinPintar, ", ")}`)

	-- la misión, en dos renglones parejos y sin que le sobre caja: así tapa lo menos posible
	local placa = gui:FindFirstChild("Mision", true)
	local letrero = placa:FindFirstChildOfClass("TextLabel")
	local disparejas, masAncha, dichas = {}, 0, {}
	local e = J.estado(j)
	local antes, nivel, vencidos, traia = e.partida.mision, e.partida.nivel, e.partida.vencidos, e.partida.monedas
	local Misiones = M.modulo("ReplicatedStorage/Compartido/Config").Misiones
	e.partida.vencidos, e.partida.monedas = {}, 180
	for n = 1, #Misiones * 2 do -- cada una dos veces: con poco nivel dice qué cazar para llegar, y con el que pide, la de siempre
		local i, alto = (n - 1) // 2 + 1, n % 2 == 0
		local m = Misiones[i]
		local jefe = nil
		for t, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do if x.jefe and x.jefe.mision == m.id then jefe = { t, x.jefe.nivel } end end
		e.partida.mision, e.partida.avance = i, 0
		e.partida.nivel = if jefe then (if alto then jefe[2] else jefe[2] - 1) else (if alto then 10 else 1)
		M.lanzarEn("servidor", function() J.publicar(e) end)
		M.avanzar(0.4)
		if alto and jefe then e.partida.vencidos[jefe[1]] = 1 end
		dichas[letrero.Text] = true
		local tam, ancho = letrero:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize, letrero.Size.X.Offset
		local renglones = { "" }
		for _, q in string.split(letrero.Text, " ") do
			local va = renglones[#renglones] .. (if renglones[#renglones] == "" then "" else " ") .. q
			if M.ancho(va, M.Enum.Font.Oswald, tam) <= ancho then renglones[#renglones] = va else table.insert(renglones, q) end
		end
		local menos, mas = math.huge, 0
		for _, q in renglones do menos, mas = math.min(menos, M.ancho(q, M.Enum.Font.Oswald, tam)), math.max(mas, M.ancho(q, M.Enum.Font.Oswald, tam)) end
		masAncha = math.max(masAncha, placa.Size.X.Offset)
		if #renglones > 2 or menos < mas * 0.5 or ancho > mas * 1.12 + 6 then table.insert(disparejas, `{m.id}: {table.concat(renglones, " / ")}`) end
	end
	local cuantas = 0
	for _ in dichas do cuantas += 1 end
	revisar("La misión queda en dos renglones parejos y su placa no es más grande de lo que hace falta", #disparejas == 0 and cuantas > #Misiones, `{cuantas} textos, la más ancha mide {math.round(masAncha)} de 1100; {table.concat(disparejas, "; ")}`)
	e.partida.mision, e.partida.nivel, e.partida.vencidos, e.partida.monedas = antes, nivel, vencidos, traia
	M.lanzarEn("servidor", function() J.publicar(e) end)

	-- avisos: lo primero es el título y el detalle va abajo; el título en pixeles y las frases en la de leer
	local function cartel(t, tipo, grupo)
		M.avanzar(4)
		M.lanzarEn(j, function() interfaz(j).avisar(t, tipo or "nivel", grupo) end)
		M.avanzar(0.3)
		local r = {}
		for _, x in gui:GetDescendants() do
			if x.ClassName == "TextLabel" and x.Parent.ZIndex == 10 and x.Parent.Visible and x.Text ~= "" then table.insert(r, x) end
		end
		return r[1] and r[1].Text, r[2] and r[2].Text, r[1] and r[1].Font.Name
	end
	local malos = {}
	for _, q in {
		{ "⭐ ¡Nivel 17! 7 puntos por repartir en el menú", "¡Nivel 17!", "7 puntos por repartir en el menú", "Arcade" },
		{ "⚔️ Venciste a Beto · +120 monedas", "Venciste a Beto", "+120 monedas", "Arcade" },
		{ "🔓 Fuego nivel 5: ¡nuevo ataque! Anillo de llamas", "Fuego nivel 5", "¡nuevo ataque! Anillo de llamas", "Arcade" },
		{ "💠 +2 esencias antiguas (sirven para los reworks)", "+2 esencias antiguas", "Sirven para los reworks", "Arcade" },
		{ "El altar descansa: podrás cambiar de poder en 3 min", "El altar descansa", "Podrás cambiar de poder en 3 min", "Arcade" },
		{ "Las mejoras se hacen en la forja del refugio", "Las mejoras se hacen en la forja del refugio", nil, "Oswald" },
	} do
		local t, s, f = cartel(q[1])
		if t ~= q[2] or s ~= q[3] or f ~= q[4] then table.insert(malos, `«{t}» / «{s}» en {f}`) end
	end
	revisar("Los avisos se parten en título y detalle, cada uno con su letra", #malos == 0, table.concat(malos, "; "))
	M.avanzar(4)
	M.lanzarEn(j, function()
		local I = interfaz(j)
		I.avisar("⚔️ Venciste a Beto · +120 monedas", "nivel", "victoria")
		I.anunciar({ titulo = "⚔️ Venciste a Beto", sub = "«¡Bruh!»", color = M.Color3.new(1, 1, 1), dura = 2, grupo = "victoria", urge = true })
	end)
	M.avanzar(0.3)
	local ambos = false
	for _, x in gui:GetDescendants() do if x.ClassName == "TextLabel" and x.Text == "«¡Bruh!» · +120 monedas" then ambos = true end end
	revisar("Dos avisos de lo mismo se leen juntos", ambos)

	-- números de daño: letra de pixeles con contorno, más grandes si pegan fuerte, y una flecha si tu elemento le gana al suyo
	local function numero(cantidad, ventaja, aMi)
		local antes = {}
		for _, x in M.workspace:GetDescendants() do if x.ClassName == "BillboardGui" then antes[x] = true end end
		M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Efectos").dano({ pos = raiz(j).Position + v3(0, 6, -8), cantidad = cantidad, ventaja = ventaja, familia = "Fuego" }, aMi == true) end)
		M.avanzar(0.12)
		for _, x in M.workspace:GetDescendants() do
			local l = x.ClassName == "BillboardGui" and not antes[x] and x:FindFirstChildOfClass("TextLabel")
			if l and l.Text == tostring(cantidad) then return x, l, x:FindFirstChildOfClass("Frame") end
		end
		return nil
	end
	local b, l, f = numero(12, 1)
	local b2, l2, f2 = numero(63, 1.3)
	local _, _, f3 = numero(9, 0.77)
	revisar("El daño sale en letra de pixeles, con contorno, y más grande si pega fuerte", b ~= nil and b2 ~= nil and l.Font.Name == "Arcade" and l:FindFirstChildOfClass("UIStroke") ~= nil and l2.TextSize > l.TextSize, b and b2 and `{l.TextSize} y {l2.TextSize}`)
	revisar("…con flecha hacia arriba si tu elemento le gana, hacia abajo si pierde y sin flecha si da igual", f == nil and f2 ~= nil and f2:GetChildren()[1].Rotation == 180 and f3 ~= nil and f3:GetChildren()[1].Rotation == 0)
	-- verde es siempre «te conviene» y roja «no te conviene», también cuando el golpe es para ti (igual que en las placas)
	local _, _, f4 = numero(17, 1.3, true)
	local _, _, f5 = numero(8, 0.77, true)
	local function verde(f) local i = f and f:GetChildren()[1] local c = i and (if i.ClassName == "ImageLabel" then i.ImageColor3 else i:GetChildren()[1].BackgroundColor3) return c and c.G > c.R end
	revisar("…verde si te conviene y roja si no, también en los golpes que recibes", verde(f2) == true and verde(f3) == false and verde(f4) == false and verde(f5) == true, `{verde(f2)} {verde(f3)} {verde(f4)} {verde(f5)}`)
	M.avanzar(1)
	revisar("Los números se van solos", not b:IsDescendantOf(M.workspace) and not b2:IsDescendantOf(M.workspace))

	-- los nombres de los enemigos, chicos (al usuario le estorbaban); a quien agrandó las letras en Roblox le crecen un poco, no de más
	teletransportar(j, 0, -100) M.avanzar(1.5)
	local g = enemigoCerca(raiz(j).Position)
	teletransportar(j, g.Position.X, g.Position.Z + 16) mirar(j, g.Position) M.avanzar(1)
	local letreros, grandes = 0, {}
	for _, x in M.workspace:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, "^Nv %d") and x.Parent.ClassName == "BillboardGui" then
			letreros += 1
			if M.tamano(x) > 13 + math.min(4, M.letra) or x.Font.Name ~= "Oswald" then table.insert(grandes, `{x.Text} {x.TextSize}`) end
		end
	end
	revisar("Los nombres de los enemigos siguen chicos", letreros > 0 and #grandes == 0, `{letreros} letreros; {table.concat(grandes, ", ")}`)
end

if parte == nil or parte == "botones" then
	-- los botones redondos no se enciman entre ellos, ni con la barra de Roblox (que se queda con el toque), ni con la placa, ni se salen
	local desde, hasta = string.match(M.datos.cuales or "1-99", "(%d+)-(%d+)")
	for i, x in { { 896, 414, true }, { 844, 390, true }, { 812, 375, true }, { 896, 414 }, { 800, 360 }, { 740, 360 }, { 720, 360 }, { 667, 375 }, { 640, 360 }, { 568, 320 }, { 960, 600 }, { 1024, 768 }, { 1180, 820 } } do
		if i < tonumber(desde) or i > tonumber(hasta) then continue end
		if x[3] then M.conMuesca() else M.muesca, M.deRoblox = 0, 0 end
		local k = entrar(`T{x[1]}x{x[2]}{if x[3] then "m" else ""}`, x[1], x[2], "Touch")
		preparar(k, 40, { "Espada|5", "Hielo|5" }, 30, 0)
		J.estado(k).partida.consumibles.PocionVida = 3
		M.lanzarEn("servidor", function() J.publicar(J.estado(k)) end)
		M.tocarBarra(k, "Espada") M.avanzar(1)
		local todos, mal, nombres, placa = {}, {}, {}, nil
		M.lanzarEn(k, function()
			local b = interfaz(k).botones
			for n, g in { ataque2 = b.habilidades[1], ataque3 = b.habilidades[2], ataque4 = b.habilidades[3], esquivar = b.esquivar, fijar = b.fijar, paso = b.paso } do
				g.Name = "Boton_" .. n -- para reconocerlos en lo dibujado
			end
		end)
		for _, q in M.foto({ gui = k, soloPantalla = true }) do
			local n = if q.nombre == "Bolsa" then "bolsa" else string.match(q.nombre or "", "^Boton_(%w+)")
			if n and not nombres[n] then
				nombres[n] = true
				table.insert(todos, { n = n, x = q.x + q.w / 2, y = q.y + q.h / 2, r = q.w / 2 })
			end
			if string.find(q.t or "", " Nv %d+$") then placa = q end
		end
		for n, p in todos do
			local dx, dy = math.max(p.x - (x[1] / 2 + 95), 0), math.max((x[2] - 65) - p.y, 0)
			if dx * dx + dy * dy < p.r * p.r then table.insert(mal, p.n .. " con la barra") end
			if placa then -- el letrero mide 200 de los 284 de la placa: le sobran 40 a la derecha
				dx, dy = math.max(p.x - (placa.x + placa.w * 1.2), 0), math.max(placa.y - p.y, p.y - placa.y - placa.h, 0)
				if dx * dx + dy * dy < p.r * p.r then table.insert(mal, p.n .. " con la placa") end
			end
			if p.x + p.r > x[1] or p.y + p.r > x[2] or p.y - p.r < 0 then table.insert(mal, p.n .. " se sale") end
			if p.r * 2 < 40 then table.insert(mal, `{p.n} mide {math.floor(p.r * 2)}`) end
			for m = n + 1, #todos do
				local q = todos[m]
				if (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 < (p.r + q.r - 0.5) ^ 2 then table.insert(mal, p.n .. " con " .. q.n) end
			end
		end
		revisar(`Los botones tienen su lugar en {x[1]}×{x[2]}{if x[3] then " con muesca" else ""}`, #todos == (if x[1] < 1024 then 7 else 6) and #mal == 0, `{#todos} botones; {placa and "con placa" or "sin placa"}; {table.concat(mal, ", ")}`)
		M.salir(k)
	end
end

if parte == nil or parte == "aparatos" then
	-- la barra del jefe va hasta arriba, en el hueco que dejan los botones de Roblox: más abajo le taparía la cara al jefe. La misión le deja
	-- el lugar y los anuncios pasan un momento debajo, sin tocarla a ella ni a la vida o el menú, en ningún aparato
	for _, x in { { "celular", 896, 414, "Touch" }, { "celularmuesca", 896, 414, "Touch", true }, { "celularchico", 667, 375, "Touch" }, { "tablet", 1180, 820, "Touch" }, { "tabletcuadrada", 1024, 768, "Touch" },
		{ "PC", 1366, 768, "KeyboardAndMouse" }, { "PCchico", 1024, 600, "KeyboardAndMouse" }, { "monitor", 1920, 1080, "KeyboardAndMouse" }, { "consola", 1920, 1080, "Gamepad" } } do
		if x[5] then M.conMuesca() else M.muesca, M.deRoblox = 0, 0 end
		local k = entrar(x[1], x[2], x[3], x[4])
		local s = k.PlayerGui.Reliquias:FindFirstChildWhichIsA("UIScale", true).Scale
		local function mira(conJefe, dicho)
			local r = {}
			M.lanzarEn(k, function() -- el juego la quita al siguiente momento, porque aquí no hay jefe
				interfaz(k).jefe(if conJefe then "JefeAlba" else nil, 27850, 29000) -- el nombre más largo
			end)
			for _, q in M.foto({ gui = k, soloPantalla = true }) do
				if q.nombre == "Menu" and q.clase == "TextButton" then r.menu = q
				elseif q.nombre == "Mision" and q.clase == "TextButton" then r.mision = q
				elseif string.find(q.t or "", "27850", 1, true) then r.jefe = { x = q.x - 60 * s, y = q.y + q.h / 2 - 27 * s, w = q.w + 66 * s, h = 54 * s } -- con su cara
				elseif string.find(q.t or "", "^100 / 100") then r.vida = r.vida or { x = q.x, y = q.y, w = 232 * s, h = q.h }
				elseif dicho and q.t == dicho then r.anuncio = { x = x[2] / 2 - 210 * s, y = q.y, w = 420 * s, h = q.h } end
			end
			return r
		end
		local function toca(a, b) return a and b and a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
		M.avanzar(4)
		local v = mira(true)
		local jefe = v.jefe
		revisar(`La barra del jefe va hasta arriba en {x[1]}`, jefe ~= nil and jefe.y >= 0 and jefe.y + 43 * s <= 60 and jefe.x >= M.muesca + M.deRoblox and jefe.x + jefe.w <= x[2] - M.muesca
			and not toca(jefe, v.vida) and not toca(jefe, v.menu) and v.mision == nil,
			jefe and `de {math.floor(jefe.x)} a {math.floor(jefe.x + jefe.w)} de {x[2]}, abajo {math.floor(jefe.y + jefe.h)}; misión {if v.mision then "encima" else "guardada"}`)
		M.lanzarEn(k, function() interfaz(k).avisar("Las mejoras se hacen en la forja", "nivel") end)
		M.avanzar(0.5)
		v = mira(true, "Las mejoras se hacen en la forja")
		revisar(`…y el anuncio pasa debajo sin tocar nada en {x[1]}`, v.anuncio ~= nil and v.jefe ~= nil and v.anuncio.y >= v.jefe.y + 43 * s and not toca(v.anuncio, v.vida) and not toca(v.anuncio, v.menu), v.anuncio and
			`anuncio desde {math.floor(v.anuncio.y)}, la barra acaba en {v.jefe and math.floor(v.jefe.y + 43 * s)}`)
		local letra
		for _, y in k.PlayerGui.Reliquias:GetDescendants() do if y.ClassName == "TextLabel" and string.find(y.Text, "27850", 1, true) then letra = y end end
		if letra.Font.Name ~= "Arcade" then revisar(`…y su nombre se lee en pixeles en {x[1]}`, false, letra.Font.Name) end
		M.avanzar(4)
		v = mira(false)
		if not v.mision or v.jefe then revisar(`…y al acabar regresa la misión en {x[1]}`, false) end
		M.salir(k)
	end
end
fin()
