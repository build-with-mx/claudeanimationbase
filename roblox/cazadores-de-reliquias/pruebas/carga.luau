-- La pantalla de carga: tapa todo mientras llega el mundo, nadie se queda atorado en ella y al irse queda el juego como siempre.
-- PARTES: parte=normal | parte=atorada | parte=letras | parte=medidas
local PARTE = M.datos.parte or "normal"
local function portada(j) return j.PlayerGui:FindFirstChild("Carga") end
local function abre(j) local g = portada(j) return g == nil or g:GetAttribute("Abre") == true end
local function deRoblox(j, que) return (M.coreGui[j] or {})[que] end
local function espera(j, tope) -- segundos hasta que se abre
	local desde = M.tiempo()
	while M.tiempo() - desde < tope do
		if abre(j) then return M.tiempo() - desde end
		M.avanzar(1 / 30)
	end
	return math.huge
end
local function ventana(w, h, entrada)
	M.workspace.CurrentCamera.ViewportSize = { X = w, Y = h }
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput[entrada]
	M.servicios.UserInputService.TouchEnabled = entrada == "Touch"
end
local function empezar()
	M.iniciar(FUENTES)
	M.avanzar(1)
end

if PARTE == "normal" then
	vestir()
	empezar()
	ventana(896, 414, "Touch")
	local chat = M.crear("ChatWindowConfiguration") chat.Enabled = true chat.Parent = M.servicios.TextChatService
	local caja = M.crear("ChatInputBarConfiguration") caja.Enabled = true caja.Parent = M.servicios.TextChatService
	M.cargando = true
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(0.2)
	local g = portada(j)
	revisar("La portada sale desde el primer momento y la de Roblox espera a que esté pintada", g ~= nil and M.sinRoblox[j] == nil)
	M.avanzar(0.6)
	revisar("Ya pintada, se quita la de Roblox", M.sinRoblox[j] ~= nil)
	local masAlta = true
	for _, x in j.PlayerGui:GetChildren() do if x ~= g and x:IsA("ScreenGui") and x.DisplayOrder >= g.DisplayOrder then masAlta = false end end
	revisar("Va encima de todo y lo tapa de orilla a orilla", masAlta and g.Todo.Size.X.Scale == 1 and g.Todo.Size.Y.Scale == 1 and g.ScreenInsets.Name == "None" and g.Todo.BackgroundTransparency == 0)
	revisar("Título, barra y consejo a la vista", g.Titulo.ClassName == "ImageLabel" and g.Barra.Visible and g.Estado.Text ~= "" and g.Consejo.Text ~= "", g.Estado.Text .. " / " .. g.Consejo.Text)
	M.avanzar(1)
	revisar("Mientras, no estorban ni la pantalla de juego ni la barra de Roblox", not j.PlayerGui.Reliquias.Enabled and deRoblox(j, "Backpack") == false and deRoblox(j, "PlayerList") == false)
	local usos = contarUsos()
	local antes = j.Character.HumanoidRootPart.Position
	for _, p in { { 640, 200 }, { 800, 330 }, { 450, 120 } } do
		local d = M.dedo(j, p[1], p[2])
		M.avanzar(0.1)
		d.soltar()
		M.avanzar(0.3)
	end
	for _, t in { "Q", "E", "R", "G", "MouseLeftButton" } do M.tecla(j, t) M.avanzar(0.3) end
	revisar("Tocar o apretar teclas mientras carga no pega ni mueve a nadie", usos(j) == 0 and (j.Character.HumanoidRootPart.Position - antes).Magnitude < 1, `{usos(j)} usos`)
	revisar("El menú tampoco se abre", (function() M.tecla(j, "M") M.avanzar(0.3) return not j.PlayerGui.Menu.Enabled end)())
	revisar("Sin haber llegado el juego no se abre", not abre(j))
	M.llego()
	local tardo = espera(j, 30)
	revisar("Con el mundo listo se abre sola, sin tocar nada", tardo < 6, `{string.format("%.1f", tardo)} s`)
	local sono = false
	for _, s in M.ultimosSonidos do if s.id == 9125876205 and s.lado == j then sono = true end end
	revisar("Suena la losa al abrirse", sono)
	M.avanzar(1.2)
	revisar("Se va del todo", portada(j) == nil)
	revisar("Vuelve la pantalla de juego con la barra, la lista y el chat", j.PlayerGui.Reliquias.Enabled and deRoblox(j, "Backpack") == true and deRoblox(j, "PlayerList") == true and chat.Enabled and caja.Enabled, `{j.PlayerGui.Reliquias.Enabled} {deRoblox(j, "Backpack")} {deRoblox(j, "PlayerList")} {chat.Enabled} {caja.Enabled}`)
	local J = M.modulo("ServerScriptService/Juego/Jugadores")
	J.estado(j).entidad.invulnerable = 1e9
	teletransportar(j, 0, -120)
	M.avanzar(1)
	local d = M.dedo(j, 640, 200)
	M.avanzar(0.1)
	d.soltar()
	M.avanzar(0.6)
	M.tecla(j, "G")
	M.avanzar(0.5)
	revisar("Y desde ahí tocar sí pega", usos(j) >= 1, `{usos(j)} usos`)
	J.estado(j).entidad.invulnerable = 0
	j.Character.Humanoid.Health = 0
	M.avanzar(12)
	revisar("Al revivir no vuelve a salir", portada(j) == nil and j.Character and j.Character.Humanoid.Health > 0)
	-- alguien que entra con el juego ya andando
	local b = M.entrar("Beto")
	robot(b)
	local suyo = espera(b, 30)
	M.avanzar(1.2)
	revisar("A quien entra después también se le abre, y a los demás no les sale", suyo < 8 and portada(b) == nil and portada(j) == nil, `{string.format("%.1f", suyo)} s`)
end

if PARTE == "atorada" then -- las piezas del mundo nunca terminan de llegar
	empezar()
	local cuerpos = M.servicios.ReplicatedStorage:FindFirstChild("Cuerpos") or M.crear("Folder")
	cuerpos.Name = "Cuerpos"
	for _, n in { "Riscos", "Ruinas", "Plantas", "Selva" } do
		local m = M.crear("Model")
		m.Name = n
		m:SetAttribute("Piezas", 9)
		m.Parent = cuerpos
	end
	cuerpos.Parent = M.servicios.ReplicatedStorage
	ventana(896, 414, "Touch")
	local a = M.entrar("Ana")
	robot(a)
	M.avanzar(3)
	local g = portada(a)
	M.dedo(a, 600, 200).soltar()
	M.avanzar(0.3)
	revisar("Los primeros segundos se espera", not abre(a) and g.Estado.Text ~= "Toca para entrar", g.Estado.Text)
	M.avanzar(3.5)
	revisar("Si algo se atora, avisa que ya se puede entrar", g.Estado.Text == "Toca para entrar", g.Estado.Text)
	M.dedo(a, 600, 200).soltar()
	M.avanzar(0.2)
	revisar("Un toque abre", abre(a))
	M.avanzar(1.2)
	revisar("Y el juego queda completo", portada(a) == nil and a.PlayerGui.Reliquias.Enabled and deRoblox(a, "Backpack") == true)
	ventana(1366, 768, "KeyboardAndMouse")
	local b = M.entrar("Beto")
	robot(b)
	M.avanzar(6.5)
	revisar("En computadora dice cómo", portada(b).Estado.Text == "Pulsa para entrar", portada(b).Estado.Text)
	M.tecla(b, "Space")
	M.avanzar(0.2)
	revisar("Cualquier tecla abre", abre(b))
	M.avanzar(1.2)
	local c = M.entrar("Caro")
	robot(c)
	local solo = espera(c, 40)
	M.avanzar(1.2)
	revisar("Quien no toca nada entra solo", solo > 15 and solo < 21 and portada(c) == nil and c.PlayerGui.Reliquias.Enabled, `{string.format("%.1f", solo)} s`)
	M.cargando = true
	local d = M.entrar("Dani")
	robot(d)
	M.avanzar(55)
	revisar("Si el juego nunca avisa que llegó, sigue la portada…", portada(d) ~= nil)
	M.avanzar(8)
	revisar("…pero al minuto se quita y queda el juego", portada(d) == nil and d.PlayerGui.Reliquias.Enabled and deRoblox(d, "Backpack") == true)
	M.cargando = false
end

if PARTE == "letras" then -- una copia del juego sin sus imágenes ni sus modelos
	empezar()
	ventana(896, 414, "Touch")
	local a = M.entrar("Ana")
	robot(a)
	M.avanzar(0.8)
	local t = portada(a).Titulo
	revisar("Sin imágenes el título va con letras", t.ClassName == "TextLabel" and string.find(t.Text, "RELIQUIAS") ~= nil)
	local solo = espera(a, 30)
	revisar("Lo que no va a llegar no se espera", solo < 5, `{string.format("%.1f", solo)} s`)
	M.avanzar(1.2)
	revisar("Y se abre igual", portada(a) == nil and a.PlayerGui.Reliquias.Enabled)
end

if PARTE == "medidas" then
	vestir()
	empezar()
	local Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
	local largos = {}
	for _, x in { { 896, 414, "Touch", true }, { 667, 375, "Touch" }, { 574, 300, "Touch" }, { 1024, 768, "Touch" }, { 1366, 768, "KeyboardAndMouse" }, { 1920, 1080, "KeyboardAndMouse" }, { 2560, 1080, "Gamepad" } } do
		local w, h = x[1], x[2]
		ventana(w, h, x[3])
		local j = M.entrar(`V{w}`)
		M.avanzar(0.9)
		local g = portada(j)
		local cajas, mal = {}, {}
		for _, n in { "Titulo", "Barra", "Estado", "Consejo" } do
			local q = g[n]
			local ancho, alto = q.Size.X.Offset, q.Size.Y.Offset
			cajas[n] = { x = q.Position.X.Offset - ancho * q.AnchorPoint.X, y = q.Position.Y.Offset - alto * q.AnchorPoint.Y, w = ancho, h = alto }
		end
		local letra = g.Consejo.TextSize
		local renglones = math.ceil(80 * letra * 0.37 / cajas.Consejo.w) -- el más largo tiene 78 letras
		cajas.Consejo.h = renglones * letra * 1.2
		if letra < 14 then table.insert(mal, `consejo de {letra}`) end
		local em = g.Estado.TextSize / 1.75
		cajas.Estado.w, cajas.Estado.h = 21 * em, em * 1.2 -- «Encendiendo antorchas»
		cajas.Estado.x, cajas.Estado.y = g.Estado.Position.X.Offset - cajas.Estado.w / 2, g.Estado.Position.Y.Offset - em * 0.6
		local orden = { "Titulo", "Barra", "Estado", "Consejo" }
		for i, n in orden do
			local c = cajas[n]
			if c.x < 0 or c.y < 0 or c.x + c.w > w or c.y + c.h > h then table.insert(mal, n .. " se sale") end
			local s = cajas[orden[i + 1]]
			if s and c.y + c.h > s.y + 1 then table.insert(mal, `{n} pisa {orden[i + 1]}`) end
		end
		-- la placa «BETA» va en el aire que trae abajo el dibujo del título (su último 12%), encima de la barra y con la palabra adentro
		local beta = g.Beta
		local bw, bh = beta.Size.X.Offset, beta.Size.Y.Offset
		local arriba, abajo = beta.Position.Y.Offset - bh / 2, beta.Position.Y.Offset + bh / 2
		local dice = beta:FindFirstChildWhichIsA("TextLabel", true)
		if not beta.Visible or not dice or dice.Text ~= "BETA" then table.insert(mal, "no dice BETA") end
		if arriba < cajas.Titulo.y + cajas.Titulo.h * 0.88 - 1 then table.insert(mal, "BETA pisa el título") end
		if abajo > cajas.Barra.y then table.insert(mal, "BETA pisa la barra") end
		if dice and (dice.TextSize * 0.5714 * 4 > bw - 8 or dice.TextSize * 0.62 > bh - 4 or dice.TextSize < 14) then table.insert(mal, `BETA de {dice.TextSize} en {bw}×{bh}`) end
		if cajas.Titulo.x + cajas.Titulo.w > w * 0.53 then table.insert(mal, "el título llega hasta el cazador") end
		revisar(`{w}×{h}: todo cabe en su columna sin pisarse`, #mal == 0, table.concat(mal, ", "))
	end
end
fin()
