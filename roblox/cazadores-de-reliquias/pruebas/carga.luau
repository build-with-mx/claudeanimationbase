-- La pantalla de carga: tapa todo mientras llega el mundo, nadie se queda atorado en ella y al irse queda el juego como siempre.
-- PARTES: parte=normal | parte=abriendo | parte=atorada | parte=letras | parte=lenta | parte=eterna | parte=medidas y cuales=1-3 | parte=medidas y cuales=4-7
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
local function dice(titulo) -- lo que se lee en el título hecho de letras (va dos veces: la sombra y la letra)
	local r = {}
	for _, l in titulo:GetChildren() do if l.ClassName == "TextLabel" and r[#r] ~= l.Text then table.insert(r, l.Text) end end
	return table.concat(r, " ")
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
	revisar("La portada sale desde el primer momento, ya con su dibujo, y se quita la de Roblox", g ~= nil and M.sinRoblox[j] ~= nil and not g:FindFirstChild("Boceto") and g.Titulo.ClassName == "ImageLabel")
	M.avanzar(0.6)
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
	M.avanzar(9)
	local g = portada(a)
	M.dedo(a, 600, 200).soltar()
	M.avanzar(0.3)
	revisar("Los primeros segundos se espera, y dice por qué tarda y cuánto lleva", not abre(a) and string.find(g.Estado.Text, " %d+%%$") ~= nil and not g.Puerta.Visible and string.find(g.Consejo.Text, "La primera vez") ~= nil, `{g.Estado.Text} / {g.Consejo.Text}`)
	M.avanzar(4)
	revisar("Si algo se atora, avisa que ya se puede entrar", g.Estado.Text == "Toca para entrar", g.Estado.Text)
	local function boton(q, w, h) -- el botón de oro: a la vista, dentro de la ventana, con su letrero adentro y el consejo abajo
		local b, e, t = q.Puerta, q.Estado, q.Consejo
		local bw, bh, by = b.Size.X.Offset, b.Size.Y.Offset, b.Position.Y.Offset
		local letra = M.ancho(e.Text, e.Font, e.TextSize)
		return b.Visible and bw >= 120 and bh >= 28 and b.Position.X.Offset - bw / 2 >= 0 and letra <= bw - 8 and e.TextSize <= bh and math.abs(e.Position.Y.Offset - by) <= 3
			and t.Position.Y.Offset >= by + bh / 2 and t.Position.Y.Offset + t.TextSize * 2.4 <= h and by - bh / 2 >= q.Barra.Position.Y.Offset + q.Barra.Size.Y.Offset / 2, `{w}×{h}: botón {bw}×{bh} en {by}, letrero {math.floor(letra)}, consejo {t.Position.Y.Offset}`
	end
	revisar("Y se ve como un botón", boton(g, 896, 414))
	revisar("Que dice que lo demás llega jugando", string.find(g.Consejo.Text, "Ya puedes entrar", 1, true) ~= nil, g.Consejo.Text)
	local mal = {}
	for _, x in { { 568, 320 }, { 640, 320 }, { 667, 375 }, { 812, 375 }, { 1024, 768 }, { 1366, 1024 }, { 1920, 1080 } } do
		ventana(x[1], x[2], "Touch")
		M.avanzar(0.2)
		local bien, como = boton(g, x[1], x[2])
		if not bien then table.insert(mal, como) end
	end
	revisar("En cualquier pantalla", #mal == 0, table.concat(mal, " · "))
	ventana(896, 414, "Touch")
	M.avanzar(0.2)
	M.dedo(a, 600, 200).soltar()
	M.avanzar(0.2)
	revisar("Un toque abre", abre(a))
	M.avanzar(1.2)
	revisar("Y el juego queda completo", portada(a) == nil and a.PlayerGui.Reliquias.Enabled and deRoblox(a, "Backpack") == true)
	ventana(1366, 768, "KeyboardAndMouse")
	local b = M.entrar("Beto")
	robot(b)
	M.avanzar(13)
	revisar("En computadora dice cómo", portada(b).Estado.Text == "Pulsa para entrar", portada(b).Estado.Text)
	M.tecla(b, "Space")
	M.avanzar(0.2)
	revisar("Cualquier tecla abre", abre(b))
	M.avanzar(1.2)
	local c = M.entrar("Caro")
	robot(c)
	local solo = espera(c, 60)
	M.avanzar(1.2)
	revisar("Quien no toca nada entra solo", solo > 42 and solo < 48 and portada(c) == nil and c.PlayerGui.Reliquias.Enabled, `{string.format("%.1f", solo)} s`)
	M.cargando = true
	local d = M.entrar("Dani")
	robot(d)
	M.avanzar(85)
	revisar("Si el juego nunca avisa que llegó, sigue la portada…", portada(d) ~= nil)
	M.avanzar(8)
	revisar("…pero al minuto y medio se quita y queda el juego", portada(d) == nil and d.PlayerGui.Reliquias.Enabled and deRoblox(d, "Backpack") == true)
	M.cargando = false
end

if PARTE == "abriendo" then -- Roblox no entrega su partida: la portada espera, lo explica, y entra en cuanto se abre
	vestir()
	empezar()
	ventana(896, 414, "Touch")
	M.almacen.Reliquias_v1 = M.almacen.Reliquias_v1 or {}
	M.almacen.Reliquias_v1.User_61 = { datos = { version = 8, nivel = 6, monedas = 321, mision = 9, novedades = 99 } }
	M.datosCaidos = M.tiempo() + 58
	local entro = M.tiempo()
	local j = M.entrar("Ana", 61)
	robot(j)
	M.avanzar(2.5)
	local g = portada(j)
	revisar("Los primeros segundos no dice nada: casi siempre se abre luego luego", not string.find(g.Estado.Text, "Abriendo") and string.find(g.Estado.Text, "%%") ~= nil, g.Estado.Text)
	M.avanzar(4)
	revisar("Después explica qué se está esperando, con los segundos que van", string.find(g.Estado.Text, "^Abriendo tu partida %d+ s$") ~= nil and string.find(g.Consejo.Text, "Roblox tarda") ~= nil and string.find(g.Consejo.Text, "a salvo") ~= nil, g.Estado.Text .. " / " .. g.Consejo.Text)
	local texto, quieto = g.Estado.Text, true
	for _ = 1, 20 do M.avanzar(0.5) quieto = quieto and string.find(g.Consejo.Text, "Roblox tarda") ~= nil end
	revisar("La explicación no se cambia por un consejo, y los segundos avanzan", quieto and g.Estado.Text ~= texto, g.Estado.Text)
	M.tocar(j, 448, 300) M.avanzar(0.3)
	M.avanzar(33)
	revisar("A los 50 segundos no se ha abierto a un mundo vacío, ni tocando", not abre(j) and not g.Puerta.Visible and j.Character == nil and M.expulsados[61] == nil, string.format("%.0f s", M.tiempo() - entro))
	local tardo = espera(j, 30)
	revisar("En cuanto Roblox la entrega, entra con lo suyo", tardo < 16 and vivo(j) and atr(j, "Monedas") == 321, string.format("%.1f s después", tardo))
	M.avanzar(2)
	revisar("Y ya no queda portada", portada(j) == nil and j.PlayerGui.Reliquias.Enabled)
	-- lo mismo con el juego en los otros idiomas, y cuando la partida sigue abierta en otro servidor
	for idioma, dice in { ["en-us"] = { "Opening your save", "still open" }, ["pt-br"] = { "Abrindo seu progresso", "ainda está aberto" } } do
		local id = if idioma == "en-us" then 62 else 63
		M.almacen.Reliquias_v1["User_" .. id] = { datos = { version = 8, nivel = 3, mision = 5, novedades = 99 }, candado = { servidor = "otro", hora = M.HORA0 + M.tiempo() } }
		M.idiomas["J" .. id] = idioma
		local k = M.entrar("J" .. id, id)
		M.avanzar(7)
		local h = portada(k)
		revisar(`Quien juega en {idioma} lo lee en el suyo`, string.find(h.Estado.Text, dice[1], 1, true) == 1 and string.find(h.Consejo.Text, dice[2], 1, true) ~= nil, h.Estado.Text .. " / " .. h.Consejo.Text)
		M.almacen.Reliquias_v1["User_" .. id].candado = nil
		local t = espera(k, 20)
		revisar("…y entra en cuanto la sueltan", t < 12 and vivo(k), string.format("%.1f s", t))
		M.salir(k) M.avanzar(2)
	end
	-- Roblox ni falla ni contesta: la primera respuesta tarda más de un minuto
	M.tardaRespuesta = 62
	local lento = M.entrar("Lento", 64)
	robot(lento)
	M.avanzar(9)
	local h = portada(lento)
	revisar("Si Roblox ni siquiera contesta, también lo explica", string.find(h.Estado.Text, "^Abriendo tu partida %d+ s$") ~= nil and string.find(h.Consejo.Text, "Roblox tarda") ~= nil, h.Estado.Text)
	M.avanzar(46)
	revisar("…y tampoco se abre a un mundo vacío", portada(lento) ~= nil and not abre(lento) and lento.Character == nil)
	local t = espera(lento, 20)
	revisar("…hasta que tiene con quién entrar", t < 10 and vivo(lento), string.format("%.1f s", t))
end

if PARTE == "letras" then -- una copia del juego sin sus imágenes ni sus modelos
	empezar()
	ventana(896, 414, "Touch")
	local a = M.entrar("Ana")
	robot(a)
	M.avanzar(0.8)
	local g = portada(a)
	revisar("Sin imágenes el título va con letras, sobre el boceto", dice(g.Titulo) == "CAZADORES DE RELIQUIAS" and g:FindFirstChild("Boceto") ~= nil and #g.Boceto:GetChildren() == 16, dice(g.Titulo))
	local solo = espera(a, 30)
	revisar("Lo que no va a llegar no se espera", solo < 5, `{string.format("%.1f", solo)} s`)
	M.avanzar(1.2)
	revisar("Y se abre igual", portada(a) == nil and a.PlayerGui.Reliquias.Enabled)
end

-- La primera vez en un aparato, como la tableta del 28 de diciembre: cada dibujo tardaba más de veinte segundos en llegar y las texturas, minuto y
-- medio. Se veía una portada vacía y, al entrar, el menú en puras letras y el mundo gris.
if PARTE == "lenta" or PARTE == "eterna" then
	local lenta = PARTE == "lenta"
	local deQuien = vestirNuevo()
	M.ponerCanciones({ "Refugio" })
	empezar()
	M.internet = internet(deQuien, if lenta then { imagen = 25, paquete = 90, malla = 6, sonido = 20 } else { imagen = -1, paquete = -1, malla = 6, sonido = -1 })
	ventana(1180, 820, "Touch")
	local entro = M.tiempo()
	local a = M.entrar("Ana")
	robot(a)
	local function idDe(nombre) for id, n in M.imagenes do if n == nombre then return id end end return "" end
	local function musica() -- la bocina que está puesta
		for _, s in M.servicios.SoundService:GetChildren() do
			if (s.Name == "Musica" or s.Name == "Musica2") and s.d.lado == a and s.Volume > 0.05 then return s end
		end
		return nil
	end
	local Canciones = M.modulo("ReplicatedStorage/Compartido/Canciones")
	local propia, ajena = (Canciones.de("Refugio")), Canciones.Todas.Refugio.respaldo
	M.avanzar(0.6)
	local g = portada(a)
	revisar("Desde el primer momento hay algo que ver: el boceto y el título en letras", M.sinRoblox[a] ~= nil and g:FindFirstChild("Boceto") ~= nil and dice(g.Titulo) == "CAZADORES DE RELIQUIAS")
	local primeras = true
	for _, n in { "Portada", "PortadaTitulo", "UiHud", "UiPiezas", "Iconos" } do
		for id, cuando in M.pidieron do if cuando < (M.pidieron[idDe(n)] or 1e9) then primeras = false end end
	end
	revisar("Antes que nada se piden la portada y las láminas de los botones", primeras)
	-- nada del servidor se esconde antes de que haya bajado la pieza que lo cubre
	local adelantado = nil
	local function revisarHuecos()
		for _, p in M.workspace.Mapa:GetChildren() do
			local nada = p:FindFirstChildOfClass("SpecialMesh")
			if not adelantado and nada and nada.d.lado == a and nada.Scale.Magnitude == 0 and M.tiempo() - entro < 5.5 then adelantado = p.Name end
		end
	end
	local visto = {}
	while M.tiempo() - entro < 60 and not abre(a) do
		M.avanzar(0.5)
		if M.tiempo() - entro < 5.5 then revisarHuecos() end
		if not visto.dibujo and not g:FindFirstChild("Boceto") then visto.dibujo = M.tiempo() - entro end
		if not visto.titulo and g:FindFirstChild("Titulo") and g.Titulo.ClassName == "ImageLabel" then visto.titulo = M.tiempo() - entro end
		if not visto.toca and g:FindFirstChild("Estado") and g.Estado.Text == "Toca para entrar" then visto.toca = M.tiempo() - entro end
	end
	local abrio = M.tiempo() - entro
	revisar("Ningún bloque se esconde antes de que baje lo que lo cubre", adelantado == nil, tostring(adelantado))
	local lejos, cerca = 0, 0 -- cuándo se pidió lo de la otra punta del mapa
	for id, cuando in M.pidieron do
		if string.find(id, "malla:Fortaleza/") or string.find(id, "malla:Tumba/") then lejos = math.max(lejos, cuando - entro) end
		if string.find(id, "malla:Aldea/") then cerca = math.max(cerca, cuando - entro) end
	end
	revisar("Primero el refugio y después lo lejano", cerca < 3 and lejos > cerca + 5, string.format("la aldea a los %.1f s, lo último de la tumba y la fortaleza a los %.1f", cerca, lejos))
	if lenta then
		revisar("El dibujo de la portada toma su lugar en cuanto llega", (visto.dibujo or 99) < 27 and (visto.titulo or 99) < 26.5, `{visto.dibujo} y {visto.titulo} s`)
		revisar("No se abre a medias: espera a los botones y a lo que te rodea", abrio > 25 and abrio < 40, string.format("%.1f s", abrio))
	else
		revisar("Sin botones se deja entrar hasta los 30 segundos", (visto.toca or 0) > 29 and (visto.toca or 99) < 32, `{visto.toca} s`)
		revisar("Y si los dibujos no llegan nunca, se abre sola", abrio > 42 and abrio < 48, string.format("%.1f s", abrio))
	end
	M.avanzar(1.5)
	local faltan = {}
	local mientras = 0
	for _, i in a.PlayerGui:GetDescendants() do
		if i.Name == "Mientras" then mientras += 1 end
		if i.ClassName == "ImageLabel" and i:IsDescendantOf(a.PlayerGui.Reliquias) and i.Image ~= "" and not i.IsLoaded then faltan[M.imagenes[i.Image] or i.Image] = true end
	end
	local lista = {}
	for n in faltan do table.insert(lista, n) end
	if lenta then
		revisar("Ya adentro, a la pantalla no le falta ningún dibujo", #lista == 0 and mientras == 0, table.concat(lista, ", "))
		local lisas, de = {}, 0
		for _, f in M.workspace:GetChildren() do
			if f.Name == "Paisaje" and f.d.lado == a then
				for _, p in f:GetDescendants() do
					if p.ClassName == "MeshPart" and math.abs(p.Position.X) < 90 and math.abs(p.Position.Z) < 90 then
						local color, lisa = M.aspecto(p)
						de += 1
						if not color or lisa then lisas[p.Name] = true end
					end
				end
			end
		end
		local l = {}
		for n in lisas do table.insert(l, n) end
		revisar("Y el refugio se ve completo, con sus texturas", de > 100 and #l == 0, `{de} piezas; sin textura: {table.concat(l, ", ")}`)
		M.avanzar(25)
		revisar("La canción que viene en camino se espera: no se cambia por otra", musica() ~= nil and musica().SoundId == propia and musica().IsLoaded, if musica() then musica().SoundId else "silencio")
	else
		revisar("Los botones se ven aunque no hayan llegado sus dibujos", mientras >= 8, `{mientras}`)
		M.pulsar(a, "Menu")
		M.avanzar(0.6)
		local m = a.PlayerGui.Menu
		local cerrar, textos = m:FindFirstChild("Cerrar", true), 0
		for _, x in m:GetDescendants() do if x.ClassName == "ImageLabel" and x.Image ~= "" and not x.IsLoaded then textos += 1 end end
		revisar("El menú se dibuja con colores lisos y letras", cerrar ~= nil and cerrar:FindFirstChildWhichIsA("TextLabel", true) ~= nil and textos == 0, `{textos} dibujos que no han llegado`)
		M.pulsar(a, "Menu")
		M.avanzar(0.6)
		for _, n in { "UiHud", "UiPiezas", "Iconos" } do M.llega(idDe(n), "Success") end
		M.avanzar(1)
		mientras = 0
		for _, i in a.PlayerGui:GetDescendants() do if i.Name == "Mientras" then mientras += 1 end end
		revisar("Cuando llegan, cada botón toma su dibujo", mientras == 0, `{mientras}`)
		M.pulsar(a, "Menu")
		M.avanzar(0.6)
		cerrar = a.PlayerGui.Menu:FindFirstChild("Cerrar", true)
		revisar("Y el menú también", cerrar:FindFirstChild("Equis").Image == idDe("UiPiezas") and cerrar:FindFirstChildWhichIsA("TextLabel", true) == nil)
		M.pulsar(a, "Menu")
		M.avanzar(66 - (M.tiempo() - entro - abrio))
		revisar("Una canción que nunca llega se cambia al minuto por la de la biblioteca", musica() ~= nil and string.find(musica().SoundId, tostring(ajena), 1, true) ~= nil, if musica() then musica().SoundId else "silencio")
	end
end

if PARTE == "medidas" then
	vestir()
	empezar()
	local Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
	local desde, hasta = string.match(M.datos.cuales or "1-7", "(%d+)-(%d+)")
	for i, x in { { 896, 414, "Touch", true }, { 667, 375, "Touch" }, { 574, 300, "Touch" }, { 1024, 768, "Touch" }, { 1366, 768, "KeyboardAndMouse" }, { 1920, 1080, "KeyboardAndMouse" }, { 2560, 1080, "Gamepad" } } do
		if i < tonumber(desde) or i > tonumber(hasta) then continue end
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
