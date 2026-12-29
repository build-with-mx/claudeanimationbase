-- La nota de novedades: sólo a quien ya había jugado, una sola vez, y que se lea en cualquier pantalla.
-- PARTES: parte=una | parte=aparatos | parte=aparatos,letra=9,idioma=en | parte=aparatos,letra=9,idioma=pt
local parte = M.datos.parte or "una"
if M.datos.letra then M.letra = tonumber(M.datos.letra) end
local VIEJA = { datos = { version = 8, nivel = 6, mision = 9, monedas = 300, vencidos = { JefePiedra = 0 }, reliquias = { Espada = 2 } }, version = 85 }
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Lista = M.modulo("ReplicatedStorage/Compartido/Novedades")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local UIS = M.servicios.UserInputService

local function ve(j, nombre)
	for _, x in j.PlayerGui:GetDescendants() do
		if x.Name == nombre then
			local y, si = x, true
			while y and y ~= j.PlayerGui do
				if y.d.p.Visible == false or (y.ClassName == "ScreenGui" and not y.Enabled) then si = false break end
				y = y.Parent
			end
			if si then return x end
		end
	end
	return nil
end
local function entra(nombre, id)
	local j = M.entrar(nombre, id)
	robot(j)
	return j
end
local function guardado(id) return M.almacen.Reliquias_v1["User_" .. id].datos end

if parte == "una" then
	local nuevo = entra("Nuevo", 81)
	M.avanzar(8)
	revisar("A quien llega por primera vez no le sale: todo es nuevo para él", ve(nuevo, "Nota") == nil and atr(nuevo, "Novedades") == #Lista)
	M.salir(nuevo) M.avanzar(1)

	M.almacen.Reliquias_v1.User_82 = VIEJA
	local a = entra("Ana", 82)
	local cuando = nil
	for i = 1, 60 do
		M.avanzar(0.25)
		if ve(a, "Nota") then cuando = i break end
	end
	revisar("A quien ya había jugado le sale al entrar, ya sin la portada", cuando ~= nil and a.PlayerGui:FindFirstChild("Carga") == nil, cuando)
	local cuantas, primera, tandas = 0, nil, 0
	for _, x in ve(a, "Nota"):GetChildren() do
		if x.Name == "Novedad" then
			cuantas += 1
			if not primera or x.d.p.Position.Y.Offset < primera.d.p.Position.Y.Offset then primera = x end
		end
	end
	for _, x in Lista do tandas += #x end
	revisar("…con lo que no ha visto, cuatro renglones cuando mucho", cuantas == math.min(4, tandas), cuantas)
	local arriba = false
	if primera then for _, x in primera:GetDescendants() do if x:IsA("TextLabel") and x.Text == Lista[#Lista][1].titulo then arriba = true end end end
	revisar("…y hasta arriba, lo de la última actualización", arriba)
	revisar("…y mientras la lee se guarda la pantalla de juego", a.PlayerGui.Reliquias.Enabled == false)
	M.tecla(a, "Space") M.avanzar(0.1)
	revisar("Quien iba saltando no la cierra sin querer", ve(a, "Nota") ~= nil)
	M.tecla(a, "M") M.avanzar(0.6)
	revisar("Con la nota puesta, el menú no se abre encima", ve(a, "Nota") ~= nil and ve(a, "Cerrar") == nil)
	-- detrás de la nota no se pega
	local usos = contarUsos()
	M.pulsar(a, "Basico") M.avanzar(0.6)
	revisar("Leyéndola no se sale ningún golpe", usos(a) == 0, usos(a))
	-- escribiendo en el chat, el espacio es un espacio
	local caja = M.servicios.TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	M.lanzarEn(a, function() caja.IsFocused = true end)
	M.tecla(a, "Space") M.tecla(a, "E") M.avanzar(0.3)
	M.lanzarEn(a, function() caja.IsFocused = false end)
	revisar("Escribir en el chat no la cierra", ve(a, "Nota") ~= nil)
	M.tocarNombre(a, "Enterado") M.avanzar(0.6)
	revisar("Se cierra con un toque y todo regresa", ve(a, "Nota") == nil and a.PlayerGui.Reliquias.Enabled and atr(a, "Novedades") == #Lista)
	M.avanzar(6)
	revisar("…y no vuelve a salir", ve(a, "Nota") == nil)
	M.salir(a) M.avanzar(2)
	revisar("Queda guardado", guardado(82).novedades == #Lista and guardado(82).nivel == 6 and guardado(82).monedas >= 300)
	a = entra("Ana", 82)
	M.avanzar(9)
	revisar("La próxima vez ya no le sale", ve(a, "Nota") == nil and a.PlayerGui.Reliquias.Enabled)

	-- lo que mande un tramposo no rompe nada ni lo guarda
	for _, x in { 0 / 0, 1 / 0, -1, 1e9, 0.5, "1", true } do
		M.remoto(a, "Ajustar", "novedades", x) M.avanzar(0.12)
	end
	revisar("Un número inventado no se guarda", J.estado(a).partida.novedades == #Lista and #M.errores == 0, M.errores[1])
	M.salir(a) M.avanzar(1)

	-- si salió corriendo del refugio, espera a que regrese
	M.almacen.Reliquias_v1.User_83 = { datos = { version = 8, nivel = 6, mision = 9, novedades = 0 / 1 }, version = 85 }
	local b = M.entrar("Beto", 83) robot(b)
	M.avanzar(1.2)
	teletransportar(b, 0, -150) M.avanzar(6)
	local fuera = ve(b, "Nota") ~= nil
	teletransportar(b, -40, -30) M.avanzar(3)
	revisar("Fuera del refugio no interrumpe; sale al regresar", not fuera and ve(b, "Nota") ~= nil, tostring(fuera))
	M.tecla(b, "Return") M.avanzar(0.6)
	revisar("Con el teclado, Enter la cierra", ve(b, "Nota") == nil)
	-- con el mando
	M.salir(b) M.avanzar(1)
	UIS.PreferredInput = M.Enum.PreferredInput.Gamepad
	M.almacen.Reliquias_v1.User_84 = VIEJA
	local c = entra("Cata", 84)
	M.avanzar(9)
	local elegido
	M.lanzarEn(c, function() elegido = M.servicios.GuiService.SelectedObject end)
	revisar("Con el mando, el botón ya está elegido", ve(c, "Nota") ~= nil and elegido ~= nil and elegido.Name == "Enterado", elegido and elegido.Name)
	M.tecla(c, "ButtonB") M.avanzar(0.6)
	revisar("…y la B la cierra", ve(c, "Nota") == nil and c.PlayerGui.Reliquias.Enabled)
	UIS.PreferredInput = M.Enum.PreferredInput.Touch
	-- en la guía se puede volver a leer
	M.avanzar(0.5)
	M.pulsar(c, "Menu") M.avanzar(0.6) M.tocarNombre(c, "Guia") M.avanzar(0.8)
	local esta = 0
	for _, x in c.PlayerGui.Menu:GetDescendants() do
		if x.ClassName == "TextLabel" then for _, n in Lista[#Lista] do if x.Text == n.titulo then esta += 1 end end end
	end
	revisar("En la Guía se puede volver a leer", esta == #Lista[#Lista], esta)
	-- quien hizo el juego, probando con todo al máximo: al volver a su partida tampoco le sale otra vez
	M.salir(c) M.avanzar(1)
	M.almacen.Reliquias_v1["User_" .. M.DUENO] = { datos = { version = 8, nivel = 6, mision = 9, monedas = 300 }, version = 85 }
	local d = entra("Dueno", M.DUENO)
	M.avanzar(9)
	revisar("(a quien hizo el juego también le sale)", ve(d, "Enterado") ~= nil)
	M.tocarNombre(d, "Enterado") M.avanzar(0.5)
	M.remoto(d, "Probar", "volver") M.avanzar(6)
	revisar("Al volver a su partida normal ya no le sale", J.estado(d).partida.novedades == #Lista and J.estado(d).partida.nivel == 6 and ve(d, "Nota") == nil, J.estado(d).partida.novedades)
else
	M.almacen.Reliquias_v1.User_82 = VIEJA
	local a = entra("Ana", 82)
	M.avanzar(12, function() return ve(a, "Nota") ~= nil end)
	local cam = M.workspace.CurrentCamera
	local faltan = 0 -- no ha visto ninguna tanda: le tocan los renglones de todas, cuatro cuando mucho
	for _, tanda in Lista do faltan += #tanda end
	for _, x in { { "celular", 896, 414, "Touch" }, { "celular chico", 640, 320, "Touch" }, { "celular viejo", 568, 320, "Touch" }, { "tablet", 1180, 820, "Touch" }, { "tablet cuadrada", 1024, 768, "Touch" },
		{ "PC", 1366, 768, "KeyboardAndMouse" }, { "PC chico", 1024, 600, "KeyboardAndMouse" }, { "monitor", 1920, 1080, "KeyboardAndMouse" }, { "consola", 1920, 1080, "Gamepad" } } do
		UIS.PreferredInput = M.Enum.PreferredInput[x[4]]
		cam.ViewportSize = { X = x[2], Y = x[3] }
		M.avanzar(0.5)
		local mal, boton, nota, textos = {}, nil, nil, 0
		for _, q in M.foto({ gui = a, soloPantalla = true }) do
			if q.nombre == "Enterado" then boton = q elseif q.nombre == "Nota" then nota = q end
			if q.nombre == "Texto" or q.nombre == "Que" or q.nombre == "Enterado" then
				textos += 1
				if q.x < 0 or q.y < 0 or q.x + q.w > x[2] or q.y + q.h > x[3] then table.insert(mal, `{q.nombre} se sale`) end
			end
			if q.nombre == "Texto" and q.h / math.max(1, q.h) > 0 and q.w < 200 then table.insert(mal, "renglón muy angosto") end
		end
		if not boton then table.insert(mal, "no está el botón")
		elseif math.min(boton.w, boton.h) < (if x[4] == "Touch" then 44 else 30) then table.insert(mal, `el botón mide {math.floor(boton.w)}×{math.floor(boton.h)}`) end
		if textos ~= 1 + 2 * math.min(4, faltan) then table.insert(mal, textos .. " textos") end
		for _, l in a.PlayerGui.Novedades:GetDescendants() do
			if l.ClassName == "TextLabel" and l.Font == M.Enum.Font.Oswald then
				local tam, ancho = M.tamano(l), l.Size.X.Offset
				local caben = if l.TextWrapped then math.floor(l.Size.Y.Offset / (tam * 0.95) + 0.2) else 1
				local llena = M.ancho(l.Text, l.Font, tam) / ancho
				local van = if llena <= 1 then 1 else math.ceil(llena * 1.06) -- con varios renglones se pierde un poco en cada orilla
				if van > math.max(1, caben) then table.insert(mal, `«{string.sub(l.Text, 1, 30)}…» pide {van} renglones y caben {caben}`) end
				if tam < 12 then table.insert(mal, `«{string.sub(l.Text, 1, 30)}…» sale de {tam}`) end
			end
		end
		revisar(`La nota cabe y se lee en {x[1]}`, #mal == 0, table.concat(mal, "; "))
	end
	M.tocarNombre(a, "Enterado") M.avanzar(0.4)
	revisar("Y se cierra", ve(a, "Nota") == nil)
end
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
