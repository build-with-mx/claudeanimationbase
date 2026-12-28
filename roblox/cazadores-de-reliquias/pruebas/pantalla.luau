-- La pantalla de juego en pixel art: letras, recuadros, avisos, barra del jefe, números de daño y nombres de los enemigos.
-- PARTES: parte=piezas | parte=aparatos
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

if M.datos.parte ~= "aparatos" then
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

if M.datos.parte ~= "piezas" then
	-- la barra del jefe va en medio: no toca la vida ni el menú, ni se sale, en ningún aparato
	for _, x in { { "celular", 896, 414, "Touch" }, { "celularmuesca", 896, 414, "Touch", true }, { "celularchico", 667, 375, "Touch" }, { "tablet", 1180, 820, "Touch" }, { "tabletcuadrada", 1024, 768, "Touch" },
		{ "PC", 1366, 768, "KeyboardAndMouse" }, { "PCchico", 1024, 600, "KeyboardAndMouse" }, { "monitor", 1920, 1080, "KeyboardAndMouse" }, { "consola", 1920, 1080, "Gamepad" } } do
		if x[5] then M.conMuesca() else M.muesca, M.deRoblox = 0, 0 end
		local k = entrar(x[1], x[2], x[3], x[4])
		M.lanzarEn(k, function() interfaz(k).jefe("JefeAlba", 27850, 29000) end) -- el nombre más largo
		local menu, texto, vida
		for _, q in M.foto({ gui = k, soloPantalla = true }) do
			if q.nombre == "Menu" and q.clase == "TextButton" then menu = q end
			if string.find(q.t or "", "27850", 1, true) then texto = q end
			if string.find(q.t or "", "^100 / 100") then vida = vida or q end
		end
		local s = k.PlayerGui.Reliquias:FindFirstChildWhichIsA("UIScale", true).Scale
		local izquierda = texto and texto.x - 60 * s -- donde empieza la cara del jefe
		local bien = texto and vida and izquierda > vida.x + 230 * s and texto.x + texto.w < x[2] - 30
		if bien and menu and texto.y < menu.y + menu.h and texto.y + texto.h > menu.y then bien = izquierda > menu.x + menu.w end
		revisar(`La barra del jefe tiene su lugar en {x[1]}`, bien == true, texto and `empieza en {math.floor(izquierda)}, el menú acaba en {menu and math.floor(menu.x + menu.w)}`)
		local letra
		for _, y in k.PlayerGui.Reliquias:GetDescendants() do if y.ClassName == "TextLabel" and string.find(y.Text, "27850", 1, true) then letra = y end end
		if letra.Font.Name ~= "Arcade" then revisar(`…y su nombre se lee en pixeles en {x[1]}`, false, letra.Font.Name) end
		M.salir(k)
	end
end
fin()
