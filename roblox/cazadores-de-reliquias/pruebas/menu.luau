-- El menú nuevo de punta a punta: cada pestaña y cada botón, con dedo, ratón y mando, en celular, tablet y PC.
-- PARTES: letra=0 | letra=4 | letra=9 | letra=0,idioma=en | letra=9,idioma=en | letra=0,idioma=pt | letra=9,idioma=pt
M.studio = true
M.ponerVentas({ Monedas1 = 501, Monedas2 = 502, Monedas3 = 503, Reinicio = 504, Equipo_hombros_JefePiedra = 601, Equipo_cabeza_JefeFaraon = 602, Pase_Dragon = 701, Pase_Cosmos = 702 })
M.precios = { [501] = 49, [502] = 149, [503] = false, [504] = 75, [601] = 39, [602] = 59, [701] = 299, [702] = 299 } -- por el 503 Roblox no contesta
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Botin = M.modulo("ReplicatedStorage/Compartido/Botin")
local Runas = M.modulo("ReplicatedStorage/Compartido/Runas")
local UIS, GS, RS, cam = M.servicios.UserInputService, M.servicios.GuiService, M.servicios.RunService, M.workspace.CurrentCamera
local function aparato(w, h, modo)
	UIS.PreferredInput = M.Enum.PreferredInput[modo]
	cam.ViewportSize = { X = w, Y = h }
	M.avanzar(0.5)
end
aparato(812, 375, "Touch")
M.invitan.todos = true
local j = M.entrar("Ana") robot(j) M.avanzar(3)
local e = J.estado(j)
local p = e.partida
e.entidad.invulnerable = 1e9
p.nivel, p.monedas, p.esencias, p.puntos = 16, 2640, 5, 4
p.vencidos = { JefePiedra = 4, JefeFaraon = 1 }
for f, r in { Lanza = 4, Espada = 5, Fuego = 3, Rayo = 6, Runas = 5 } do p.reliquias[f] = r end
p.experiencia.Espada, p.experiencia.Rayo, p.experiencia.Fuego = Config.expHasta(18) + 60, Config.expHasta(8) + 90, Config.expHasta(4)
p.reworks.Espada = { 1, 1, 0, 0 }
for f, r in p.reliquias do p.abiertos[f] = Config.ataquesAbiertos(r, (Config.nivelReliquia(p.experiencia[f] or 0))) end
p.arma, p.poder = "Espada", "Rayo"
p.equipo = { ["cabeza|JefePiedra"] = true, ["espalda|JefePiedra"] = true, ["espalda|JefeFaraon"] = true }
p.runas = { JefePiedra = 2, JefeFaraon = 1 }
M.lanzarEn("servidor", function()
	J.publicar(e)
	J.mandarInventario(e)
	J.cambiaronRunas(e)
	for _, f in { "Espada", "Rayo", "Lanza" } do J.rotular(e, f) end
	J.darConsumible(j, "PocionVida", 3)
	J.darConsumible(j, "PiedraRegreso", 1)
end)
teletransportar(j, 40, 0) M.avanzar(2) -- dentro del refugio
e.entidad.peleando = -1e9

local gui, hud, velo = j.PlayerGui.Menu, j.PlayerGui.Reliquias, j.PlayerGui.MenuVelo
local fallas = {}
local function boton(n) return gui:FindFirstChild(n, true) end
local function toca(...) -- toca esos botones, uno tras otro, por su nombre
	local ultimo
	for _, n in { ... } do
		ultimo = M.tocarNombre(j, n)
		if not ultimo then table.insert(fallas, n) end
		M.avanzar(0.4)
	end
	return ultimo
end
local function dice(t) -- ¿hay un letrero que lo diga?
	for _, x in gui:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, t, 1, true) then return x end
	end
	return nil
end
local function junto(a, b) -- dos letreros en la misma caja
	for _, x in gui:GetDescendants() do
		if x.ClassName == "TextLabel" and x.Text == a then
			for _, y in x.Parent:GetChildren() do if y ~= x and y.ClassName == "TextLabel" and y.Text == b then return true end end
		end
	end
	return false
end
local function cuenta(clase, nombre)
	local n = 0
	for _, x in gui:GetDescendants() do if x.ClassName == clase and (nombre == nil or string.find(x.Name, nombre, 1, true) == 1) then n += 1 end end
	return n
end
local function abierto() return gui.Enabled and gui:FindFirstChild("Raiz") ~= nil end
local function titulo() local r = gui:FindFirstChild("Raiz") local t = r and r:FindFirstChild("Titulo") local l = t and t:FindFirstChild("Letra") return t and t:GetAttribute("Texto") or (l and l.Text) end
local function conexiones() -- todo lo que sigue escuchando: teclas, dedos, cada cuadro y los datos del jugador
	local n = 0
	for _, s in { UIS.InputBegan, UIS.InputEnded, UIS.InputChanged, RS.Heartbeat, RS.PreRender, RS.PreSimulation, j.AttributeChanged } do n += #s.c end
	for _, ctx in j.PlayerScripts:GetChildren() do
		for _, a in ctx:GetChildren() do if a.ClassName == "InputAction" then n += #a.Pressed.c + #a.Released.c end end
	end
	return n
end
local function menu() M.pulsar(j, "Menu") M.avanzar(0.4) end
local function elegido() local x M.lanzarEn(j, function() x = GS.SelectedObject end) return x end
local function suyo(t) M.lanzarEn(j, function() t = M.modulo("Players/Ana/PlayerScripts/Idioma").di(t) end) return t end -- como lo lee Ana

-- ===== abrir y cerrar =====
local alEmpezar = conexiones()
revisar("Cerrado no existe: ni marco, ni vistas 3D", not gui.Enabled and gui:FindFirstChild("Raiz") == nil and not velo.Enabled and hud.Enabled)
M.pulsar(j, "Menu") M.avanzar(0.05)
revisar("Abre al instante, con las losas de piedra todavía corriéndose", abierto() and cuenta("Frame", "Puerta") == 2 and boton("Cerrar") ~= nil)
M.avanzar(0.25)
revisar("…y en un cuarto de segundo ya se quitaron", cuenta("Frame", "Puerta") == 0)
M.avanzar(0.3)
revisar("Abierto se oscurece el mundo y se esconden el HUD, la barra y el chat", velo.Enabled and not hud.Enabled and M.coreGui[j].Backpack == false and M.coreGui[j].PlayerList == false)
revisar("Con puntos por repartir abre en Héroe", titulo() == suyo("HÉROE"), titulo())
local cab = gui.Raiz.Cabecera
local function enCabecera(t) for _, x in cab:GetDescendants() do if x.ClassName == "TextLabel" and x.Text == t then return true end end return false end
revisar("La franja de arriba trae nivel, monedas y esencias", enCabecera("16") and enCabecera("2640") and enCabecera("5"))
M.lanzarEn("servidor", function() J.aviso(j, "💫 Aprendiste el paso veloz", "bien") J.aviso(j, "Te faltan monedas", "mal") end) M.avanzar(0.3)
local aviso = gui.Raiz:FindFirstChild("Aviso")
revisar("Un «no se puede» sale sobre el menú; los anuncios largos esperan", aviso ~= nil and dice(suyo("Te faltan monedas")) ~= nil)

-- ===== las pestañas =====
local nombres = { Misiones = "MISIONES", Heroe = "HÉROE", Reliquias = "RELIQUIAS", Mascotas = "MASCOTAS", Jefes = "JEFES", Mapa = "MAPA", Tienda = "TIENDA", Guia = "GUÍA", Ajustes = "AJUSTES", Pruebas = "PRUEBAS" }
local ORDEN = { "Misiones", "Heroe", "Reliquias", "Mascotas", "Jefes", "Mapa", "Tienda", "Guia", "Ajustes", "Pruebas" }
-- Lo que se abre dentro de cada pestaña al tocar: se mide todo.
local DENTRO = {
	Misiones = { {}, { "Seccion_encargos" }, { "Seccion_camino" } },
	Heroe = { {}, { "Casilla_arma" }, { "Casilla_poder" }, { "Casilla_cabeza" }, { "Casilla_runa1" }, { "Casilla_runa2" }, { "Casilla_obj_PocionVida" }, { "Casilla_obj_PiedraRegreso" }, { "Volver" } },
	Reliquias = { {}, { "Seccion_arma", "Tarjeta_Espada", "Ataque1" }, { "Ataque3" }, { "Volver", "Seccion_poder", "Tarjeta_Rayo" }, { "Seccion_arma", "Tarjeta_Martillo" }, { "Tarjeta_Espada", "Evolucion" }, { "Volver" } },
	Mascotas = { {}, { "Mascota_JefePiedra" }, { "Mascota_JefeFaraon" }, { "Mascota_JefeDios" }, { "Mascota_JefeFenix" } },
	Jefes = { {}, { "Tarjeta_JefeFaraon" }, { "Tarjeta_JefeLeviatan" }, { "Tarjeta_JefeDragon" }, { "Tarjeta_JefeDios" }, { "Tarjeta_Cofres" }, { "Tarjeta_JefePiedra" } },
	Mapa = { {}, { "Lugar_JefeFaraon" }, { "Lugar_JefeAlba" }, { "Despues" }, { "Lugar_Altar" }, { "Lugar_Saqueador1" }, { "Seccion_amigos" }, { "Seccion_secretos" }, { "Seccion_mundo" } },
	Tienda = { {}, { "Seccion_objetos", "Comprar_ReiniciarPuntos" }, { "Reinicio_volver" }, { "Seccion_monedas" }, { "Seccion_equipo" }, { "Jefe_JefeDios" }, { "Seccion_exclusivos" }, { "Exclusivo_Dragon" }, { "Exclusivo_Serpiente" }, { "Seccion_objetos" } },
}
local cortados = {}
local function medir(donde, minimo) -- nada se sale, nada mide menos que un dedo y ningún botón queda encima de otro
	local vp = cam.ViewportSize
	local mal, chico, botones = {}, 1e9, {}
	for _, q in M.foto({ gui = j, soloPantalla = true }) do
		if q.clase == "TextButton" and not q.roblox then
			if not q.clip then
				if q.x < -0.5 or q.y < -0.5 or q.x + q.w > vp.X + 0.5 or q.y + q.h > vp.Y + 0.5 then table.insert(mal, `{donde}: se sale {q.nombre}`) end
				if q.nombre ~= "Girar" then
					for _, o in botones do
						if q.x < o.x + o.w - 1 and o.x < q.x + q.w - 1 and q.y < o.y + o.h - 1 and o.y < q.y + q.h - 1 then table.insert(mal, `{donde}: {q.nombre} encima de {o.nombre}`) end
					end
					table.insert(botones, q)
				end
			end
			if math.min(q.w, q.h) < minimo then table.insert(mal, `{donde}: {q.nombre} mide {math.floor(q.w)}×{math.floor(q.h)}`) end
			chico = math.min(chico, q.w, q.h)
		end
		if q.clase == "TextLabel" and q.t ~= "" and not q.clip and (q.x + q.w < 0 or q.x > vp.X or q.y + q.h < 0 or q.y > vp.Y) then table.insert(mal, `{donde}: letrero fuera «{q.t}»`) end
		if q.clase == "TextLabel" and q.t ~= "" and not q.clip and not q.envuelve and q.y + q.h > vp.Y + 2 then table.insert(mal, `{donde}: se corta abajo «{q.t}»`) end
	end
	for _, l in gui:GetDescendants() do -- lo escrito cabe en su lugar (como el «+1.5% de daño con…» de la tableta, el 28 de diciembre)
		if l.ClassName == "TextLabel" and l.Font == M.Enum.Font.Oswald and not l.TextScaled and l.Text ~= "" then
			local tam = M.tamano(l) -- con lo que el jugador haya agrandado las letras
			local w, h, largo = l.Size.X.Offset, l.Size.Y.Offset, M.ancho(l.Text, l.Font, tam)
			if l.TextWrapped then
				local pide = M.servicios.TextService:GetTextSize(l.Text, tam - M.letra, l.Font, M.v2(w, 1e5)).Y
				if pide > h then cortados[l.Text] = `{donde}: «{l.Text}» pide {pide} de alto y tiene {math.floor(h)}` end
			elseif largo > w + 0.5 then
				cortados[l.Text] = `{donde}: «{l.Text}» mide {math.floor(largo)} de {math.floor(w)}`
			end
		elseif l.ClassName == "TextLabel" and l.Font == M.Enum.Font.Arcade and not l.TextScaled and l.Text ~= "" then -- las letras de un botón, adentro de él
			local b = l.Parent
			while b ~= gui and b.ClassName ~= "TextButton" do b = b.Parent end
			if b ~= gui and b.Size.X.Scale == 0 then
				local largo = M.ancho(l.Text, l.Font, M.tamano(l))
				if largo > b.Size.X.Offset - 2 then cortados[l.Text] = `{donde}: «{l.Text}» mide {math.floor(largo)} y su botón {math.floor(b.Size.X.Offset)}` end
			end
		end
	end
	return mal, chico
end
local function sinCortar(donde)
	local l = {}
	for _, x in cortados do table.insert(l, x) end
	table.sort(l)
	cortados = {}
	if M.datos.lista then for _, x in l do print("CORTADO", donde, x) end end
	revisar(`{donde}: ningún texto sale cortado`, #l == 0, `{#l}: {table.concat(l, "; ", 1, math.min(#l, 5))}`)
end
-- Con las letras agrandadas, ningún texto de tamaño fijo se queda sin su tope: ni en el menú, ni en la pantalla, ni en los letreros del mundo.
local function sueltos()
	local l = {}
	local function mirar(raiz)
		for _, x in raiz:GetDescendants() do
			if (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and not x.TextScaled and x.TextTransparency < 1 and x.Text ~= "" and (x.d.lado == j or raiz == j.PlayerGui) and not x:FindFirstChildOfClass("UITextSizeConstraint") then
				l[x.Text] = `{x.Name}: «{x.Text}»`
			end
		end
	end
	mirar(j.PlayerGui)
	mirar(M.workspace)
	local r = {}
	for _, x in l do table.insert(r, x) end
	return r
end
local function recorrer(minimo)
	local mal, chico, vistas, visitadas = {}, 1e9, 0, 0
	for _, t in ORDEN do
		if not M.tocarNombre(j, t) then table.insert(mal, "no hay pestaña " .. t) continue end
		M.avanzar(0.4)
		if titulo() == nombres[t] and gui.Raiz.Pagina:FindFirstChildWhichIsA("GuiObject") then visitadas += 1 else table.insert(mal, `{t} no abre ({titulo()})`) end
		for _, pasos in DENTRO[t] or { {} } do
			for _, n in pasos do
				if not M.tocarNombre(j, n) then table.insert(mal, `{t}: no hay {n}`) end
				M.avanzar(0.4)
			end
			local m, c = medir(t .. "/" .. table.concat(pasos, "+"), minimo)
			table.move(m, 1, #m, #mal + 1, mal)
			chico = math.min(chico, c)
			vistas = math.max(vistas, cuenta("ViewportFrame"))
		end
		-- la ayuda «?» de cada pestaña
		toca("Ayuda")
		local hoja = gui.Raiz:FindFirstChild("Ayuda")
		local lineas = 0
		if hoja then for _, x in hoja:GetDescendants() do if x.ClassName == "TextLabel" and #x.Text > 12 then lineas += 1 end end end
		if not hoja or lineas < 2 or not boton("CerrarAyuda") then table.insert(mal, t .. ": sin ayuda") end
		local m = medir(t .. "/ayuda", minimo)
		table.move(m, 1, #m, #mal + 1, mal)
		toca("CerrarAyuda")
		if gui.Raiz:FindFirstChild("Ayuda") then table.insert(mal, t .. ": la ayuda no cierra") end
	end
	return mal, chico, vistas, visitadas
end
local APARATOS = { { "Tablet", 1180, 820, "Touch", 44 }, { "PC", 1280, 720, "KeyboardAndMouse", 32 }, { "PC chico", 1024, 600, "KeyboardAndMouse", 32 }, { "Celular chico", 667, 375, "Touch", 44 }, { "Celular grande", 932, 430, "Touch", 44 } }
local function en(x) -- el menú completo en ese aparato
	aparato(x[2], x[3], x[4])
	fallas = {}
	menu()
	local mal, chico, _, visitadas = recorrer(x[5])
	revisar(`{x[1]}: todo abre, nada se sale ni se encima y los botones miden al menos {x[5]}`, abierto() and visitadas == #ORDEN and #mal == 0 and #fallas == 0, if #mal == 0 then `el más chico, {math.floor(chico)}; {table.concat(fallas, ", ")}` else table.concat(mal, "; ", 1, math.min(#mal, 6)))
	sinCortar(x[1])
	local entero = true
	for _, g in gui:GetDescendants() do -- los pixeles del arte, enteros: la escala va en pasos
		if g.ClassName == "ImageLabel" and g.ScaleType == M.Enum.ScaleType.Slice and (g.SliceScale * 2) % 1 ~= 0 then entero = false end
	end
	revisar(`{x[1]}: la escala del arte va en pasos (pixeles enteros)`, entero)
	menu()
end
if M.datos.idioma then -- en otro idioma sólo se mide que todo quepa: lo que sigue busca los letreros en español
	local suyos = ({ en = { "QUESTS", "SHOP", "HERO" }, pt = { "MISSÕES", "LOJA", "HERÓI" } })[M.datos.idioma]
	for k, n in nombres do nombres[k] = suyo(n) end
	revisar("El menú está en su idioma", nombres.Misiones == suyos[1] and nombres.Tienda == suyos[2] and titulo() == suyos[3], `{nombres.Misiones}, {nombres.Tienda}, {titulo()}`)
	menu()
	en({ "Celular", 812, 375, "Touch", 44 })
	for _, x in APARATOS do en(x) end
	fin()
	return
end
local mal, chico, vistas, visitadas = recorrer(44)
revisar("Celular: las 10 pestañas abren, con su nombre y su ayuda «?»", visitadas == 10 and #fallas == 0, `{visitadas} pestañas; {table.concat(fallas, ", ")}`)
revisar("Celular: nada se sale, nada se encima y ningún botón mide menos de 44 puntos", #mal == 0, if #mal == 0 then `el más chico, {math.floor(chico)}` else table.concat(mal, "; ", 1, math.min(#mal, 6)))
sinCortar("Celular")
if M.letra > 0 then
	local l = sueltos()
	revisar("Quien agrandó las letras en Roblox no deforma nada: todos los textos tienen su tope", #l == 0, `{#l}: {table.concat(l, "; ", 1, math.min(#l, 6))}`)
end
revisar("En el celular nunca hay más de una vista 3D a la vez", vistas == 1, vistas)
local sinTexto = {}
for _, g in gui:GetDescendants() do
	if (g.ClassName == "TextLabel" and g.Text == "Label") or (g.ClassName == "TextButton" and g.Text == "Button") then table.insert(sinTexto, g.Name) end
end
revisar("Ningún letrero se queda diciendo «Label» o «Button»", #sinTexto == 0, table.concat(sinTexto, ", "))
local redondos, suaves, sinPixel = cuenta("UICorner"), cuenta("UIGradient"), 0
for _, g in gui:GetDescendants() do
	if g.ClassName == "ImageLabel" and string.find(g.Image, "Ui", 1, true) and g.ResampleMode ~= M.Enum.ResamplerMode.Pixelated then sinPixel += 1 end
end
revisar("Pixel art de verdad: sin esquinas redondas, sin degradados y las piezas sin suavizar", redondos == 0 and suaves == 0 and sinPixel == 0, `{redondos} / {suaves} / {sinPixel}`)

-- ===== Héroe =====
fallas = {}
toca("Heroe")
local vista = boton("Vista")
local function copia() local n = 0 for _, x in vista:GetDescendants() do if x:IsA("BasePart") then n += 1 end end return n end
revisar("Héroe: tu personaje en 3D, copiado con lo que lleva", vista ~= nil and vista.ClassName == "ViewportFrame" and vista.CurrentCamera ~= nil and vista:FindFirstChildOfClass("WorldModel") ~= nil and copia() >= 6, vista and copia())
local scripts = 0
for _, x in vista:GetDescendants() do if x:IsA("LuaSourceContainer") or x:IsA("ParticleEmitter") or x:IsA("Sound") then scripts += 1 end end
revisar("…la copia no trae programas, sonidos ni chispas", scripts == 0, scripts)
local function mira() return vista.CurrentCamera.CFrame.LookVector end
local m0, quieto = mira(), 1
for _ = 1, 6 do M.avanzar(0.5) quieto = math.min(quieto, m0:Dot(mira())) end -- (en la punta del vaivén casi no se mueve)
revisar("Respira y se mece despacio (la cámara nunca está quieta)", quieto < 0.99999 and quieto > 0.9, quieto)
local centro
for _, q in M.foto({ gui = j, soloPantalla = true }) do if q.nombre == "Girar" then centro = q end end
m0 = mira()
local d = M.dedo(j, centro.x + centro.w / 2 - 60, centro.y + centro.h / 2)
for i = 1, 6 do d.mover(centro.x + centro.w / 2 - 60 + i * 20, centro.y + centro.h / 2) M.avanzar(0.05) end
d.soltar() M.avanzar(0.6)
revisar("Se gira con el dedo", d.boton ~= nil and d.boton.Name == "Girar" and m0:Dot(mira()) < 0.6, m0:Dot(mira()))
revisar("Casillas: arma, poder, 3 de equipo, 3 de runa y los 4 objetos", cuenta("TextButton", "Casilla_") == 12 and boton("Casilla_obj_Amuleto") and boton("Casilla_arma") and boton("Casilla_poder") and boton("Casilla_hombros") and boton("Casilla_runa3"), cuenta("TextButton", "Casilla_"))
revisar("Las runas cerradas dicen en qué nivel se abren", dice("Nivel 30") ~= nil and dice("Nivel 15") == nil)
-- la misión y los objetos: en la pantalla de juego van chicos, aquí se ven enteros
local mision = string.gsub(string.gsub(atr(j, "Mision"), "%[(%a+)%]", { poder = "(tócalo en la barra de abajo)", golpe = "toca la pantalla para golpear", menu = "(botón Menú)" }), "^[\128-\255%s]+", "")
local letrero = boton("Mision")
revisar("Héroe enseña la misión de ahora, entera y con el botón de tu aparato", #mision > 10 and letrero ~= nil and letrero.Text == mision and letrero.TextWrapped, mision)
local function lleva(id) local l = boton("Casilla_obj_" .. id):FindFirstChild("Letra") return l and l.Text end
revisar("…y cuántos llevas de cada objeto", lleva("PocionVida") == "3" and lleva("PiedraRegreso") == "1" and lleva("Amuleto") == "0")
toca("Casilla_obj_PocionVida")
revisar("Tocar un objeto dice qué hace y cuántos llevas", dice(Config.Objetos.PocionVida.nombre) and dice(Config.Objetos.PocionVida.texto) and dice("Llevas 3 de " .. Config.TopeObjetos))
hum(j).Health = hum(j).MaxHealth * 0.3
M.lanzarEn(j, function() dice("Usar ahora").Parent.Activated:Fire() end) M.avanzar(0.8)
revisar("…y «Usar ahora» lo gasta y hace su efecto", p.consumibles.PocionVida == 2 and hum(j).Health > hum(j).MaxHealth * 0.5 and dice("Llevas 2 de " .. Config.TopeObjetos) ~= nil and abierto(), `{p.consumibles.PocionVida} / {hum(j).Health}`)
hum(j).Health = hum(j).MaxHealth
toca("Casilla_obj_Amuleto")
revisar("El que no llevas dice de dónde sale y no hay nada que usar", dice("No llevas ninguno") ~= nil and dice("Usar ahora") == nil)
toca("Volver")
local at = Config.Atributos[1]
local antes = p.atributos[at]
revisar("Hay un «+» gordo por atributo", cuenta("TextButton", "Mas") - cuenta("TextButton", "Mascotas") == #Config.Atributos)
toca("Mas" .. at) M.avanzar(0.3)
revisar("El «+» sube el atributo y gasta un punto", p.atributos[at] == antes + 1 and p.puntos == 3 and boton("Mas" .. at) ~= nil, `{p.atributos[at]} / {p.puntos}`)
toca("Casilla_arma")
revisar("Tocar el arma abre tus armas", dice("Tu arma") ~= nil and dice("Lanza del Cazador") ~= nil and dice("Espada del Guardián") ~= nil and dice("Reliquia de Rayo") == nil)
local function opcion(texto) local l = dice(texto) return l and l.Parent end
M.lanzarEn(j, function() opcion("Lanza del Cazador").Activated:Fire() end) M.avanzar(1.2)
revisar("…y tocar otra la empuña", p.arma == "Lanza", p.arma)
revisar("…la vista 3D se vuelve a copiar, sin dejar la vieja", cuenta("ViewportFrame") == 1 and boton("Vista") ~= vista and vista.Parent == nil)
M.lanzarEn(j, function() opcion("Espada del Guardián").Activated:Fire() end) M.avanzar(1.2)
toca("Casilla_poder")
revisar("El poder dice que se cambia en el Altar", dice("Se cambia en el Altar") ~= nil and dice("Reliquia de Fuego") ~= nil)
toca("Casilla_cabeza")
local casco = Config.Equipo.JefePiedra.cabeza
revisar("Equipo: las piezas que tienes y, de las que no, quién las suelta", dice(casco) ~= nil and dice("La suelta: " .. Config.Enemigos.JefeGuerra.nombre) ~= nil)
M.lanzarEn(j, function() opcion(casco).Activated:Fire() end) M.avanzar(0.8)
local puesta = atr(j, "Puesto_cabeza")
M.lanzarEn(j, function() opcion(casco).Activated:Fire() end) M.avanzar(0.8)
revisar("…tocar una pieza se la pone y tocarla otra vez la quita", (puesta == "JefePiedra" and atr(j, "Puesto_cabeza") == "") or (puesta == "" and atr(j, "Puesto_cabeza") == "JefePiedra"), puesta .. " → " .. atr(j, "Puesto_cabeza"))
toca("Casilla_runa1")
M.lanzarEn(j, function() opcion(Runas.titulo("JefePiedra", 2)).Activated:Fire() end) M.avanzar(0.6)
revisar("Runas: tocar un lugar y luego la runa la pone ahí", atr(j, "Ranura1") == "JefePiedra" and dice("Puesta · toca para quitarla") ~= nil, atr(j, "Ranura1"))
toca("Casilla_runa3")
revisar("Un lugar cerrado no deja poner nada", dice("Se abre en nivel 30") ~= nil and cuenta("TextButton", "Opcion") == 0)
toca("Casilla_arma")
M.lanzarEn(j, function() opcion("Ver todas").Activated:Fire() end) M.avanzar(0.4)
revisar("«Ver todas» lleva a Reliquias", titulo() == "RELIQUIAS")

-- ===== Reliquias =====
local function pasos_() local n = 0 for _, x in gui:GetDescendants() do if string.find(x.Name, "^Paso%d$") then n += 1 end end return n end
local function solo(tipo) -- ¿salen todas las de ese tipo y ninguna del otro? (las exclusivas sin comprar, no)
	local n = 0
	for _, f in Hab.Orden do
		local fam = Hab.Familias[f]
		local toca_ = fam.tipo == tipo and fam.origen ~= "pase"
		if (boton("Tarjeta_" .. f) ~= nil) ~= toca_ then return false end
		n += if toca_ then 1 else 0
	end
	return n >= 7 and cuenta("TextButton", "Tarjeta_") == n
end
revisar("ARMAS: una tarjeta por arma y ningún poder (las que faltan, en silueta; la exclusiva sin comprar no sale)", solo("arma") and dice("EQUIPADA") ~= nil and dice("Llevas UN arma") ~= nil, cuenta("TextButton", "Tarjeta_"))
toca("Seccion_poder")
revisar("PODERES: una tarjeta por poder y ningún arma; se abre en el que llevas", solo("poder") and dice("Reliquia de Rayo") ~= nil and dice("UNIDO A TI") ~= nil and dice("Llevas UN poder") ~= nil, cuenta("TextButton", "Tarjeta_"))
toca("Seccion_poder")
revisar("Tocar la sección en la que ya estás no cambia nada", solo("poder"))
toca("Seccion_arma")
revisar("…y de regreso a las armas, en la que llevas", solo("arma") and dice("Espada del Guardián") ~= nil and dice("EQUIPADA") ~= nil)
toca("Tarjeta_Espada")
revisar("La ficha: nombre, categoría, nivel, lo que falta para el siguiente, sus 4 ataques y su gema", dice("Espada del Guardián") and dice(Botin.de("Espada", 5).nombre) and dice("Nv 18") and dice("para el nivel 19") and cuenta("TextButton", "Ataque") == 4 and boton("Evolucion") ~= nil)
revisar("Un arma se ve en 3D", cuenta("ViewportFrame") == 1)
revisar("UN solo botón principal", cuenta("TextButton", "Principal") == 1 and dice("EQUIPADA") ~= nil)
toca("Tarjeta_Lanza")
revisar("En otra arma, el botón dice Equipar", dice("EQUIPAR") ~= nil and dice("Lanza del Cazador") ~= nil)
toca("Principal") M.avanzar(0.8)
revisar("…y la equipa", p.arma == "Lanza" and dice("EQUIPADA") ~= nil, p.arma)
toca("Tarjeta_Espada", "Principal") M.avanzar(0.8)
toca("Seccion_poder", "Tarjeta_Rayo")
revisar("Un poder se ve con su dibujo (sin vista 3D) y dice que está unido a ti", cuenta("ViewportFrame") == 0 and dice("UNIDO A TI") ~= nil)
toca("Tarjeta_Fuego")
local monedas = p.monedas
revisar("Otro poder, lejos del altar: manda al altar", dice("VE AL ALTAR") ~= nil)
toca("Principal") M.avanzar(0.6)
revisar("…y apretar no cambia nada", p.poder == "Rayo" and p.monedas == monedas)
toca("Seccion_arma", "Tarjeta_Martillo")
revisar("La que no tienes: en silueta, dice de dónde sale y no hay nada que apretar", dice("NO LA TIENES") ~= nil and dice("Sale en cofres y jefes") ~= nil)
toca("Tarjeta_Espada", "Ataque2")
local hab = Hab.Familias.Espada.habilidades[2]
revisar("Tocar un ataque abre su hoja: antes » después de cada atributo", dice(hab.nombre) ~= nil and dice("Daño") ~= nil and dice("Recarga") ~= nil and dice("Energía") ~= nil and cuenta("ImageLabel", "Sigue") >= 3 and boton("Volver") ~= nil and dice("ESPADA") ~= nil and boton("Seccion_arma") == nil)
revisar("…y el botón principal pasa a ser HACER REWORK, con lo que cuesta o lo que falta", dice("HACER REWORK") ~= nil and (dice("Pide nivel") ~= nil or dice(tostring(Config.Reliquia.Rework[2].monedas)) ~= nil))
local pide = boton("Pide")
local marcas = 0
if pide then for _, x in pide:GetDescendants() do if x.ClassName == "ImageLabel" and (x.Name == "Palomita" or x.Name == "Tache") then marcas += 1 end end end
revisar("…y arriba, las tres cosas que pide, con palomita o tache", pide ~= nil and marcas == 3, marcas)
toca("Volver")
revisar("Volver regresa a las tarjetas", boton("Tarjeta_Espada") ~= nil and boton("Volver") == nil and boton("Seccion_poder") ~= nil)
toca("Evolucion")
revisar("La gema abre su camino: los 9 pasos, su don, su forma final y lo que falta", pasos_() == Botin.FINAL and dice("Su don: Maestría") ~= nil and dice("Filo del Primer Rey") ~= nil and dice("EVOLUCIONAR") ~= nil and dice("Pide nivel 29 de Espada") ~= nil, `{pasos_()} pasos; {dice("Su don: Maestría") ~= nil} {dice("Filo del Primer Rey") ~= nil} {dice("EVOLUCIONAR") ~= nil} {dice("Pide nivel 29 de Espada") ~= nil}`)
toca("Volver")

-- ===== Jefes =====
toca("Jefes")
revisar("Jefes: un retrato por jefe y la tarjeta de cofres", cuenta("TextButton", "Tarjeta_") == #Config.OrdenJefes + 1 and boton("Tarjeta_Cofres") ~= nil)
local sinNumeros = {}
local suerte = 1 + (atr(j, "SuerteRunas") or 0)
for _, tipo in Config.OrdenJefes do
	toca("Tarjeta_" .. tipo)
	local jefe = Config.Enemigos[tipo].jefe
	local falta = false
	for _, puesto in Config.Puestos do falta = falta or not p.equipo[puesto .. "|" .. tipo] end
	local reales = Botin.reales(Botin.tiradas(tipo, suerte, p.intentos[tipo] or 0, p.faltas[tipo] or 0, p.runas[tipo] or 0, falta, Config.Escondidas[jefe.poder] ~= nil and p.reliquias[jefe.poder] == nil))
	local pct = function(x) return string.format("%.3g%%", x) end
	local bien = dice(Config.Enemigos[tipo].nombre) and dice("Nivel " .. jefe.nivel) and junto("Una reliquia", pct(reales.reliquia)) and junto("Un objeto", pct(reales.objeto))
		and junto("Esencias seguras", tostring(jefe.esencias)) and dice(if (p.vencidos[tipo] or 0) > 0 then "Ya lo venciste" else "Aún no lo vences")
	if Runas.Todas[tipo] then bien = bien and dice(Runas.Todas[tipo].nombre) and dice("por victoria") end
	bien = bien and junto("Una pieza de equipo", if falta then pct(reales.equipo) else "YA")
	if not bien then table.insert(sinNumeros, tipo) end
end
revisar("Cada ficha: nivel, dónde está, su runa y los premios con su probabilidad de hoy a la vista", #sinNumeros == 0, table.concat(sinNumeros, ", "))
toca("Tarjeta_JefePiedra")
revisar("Tu runa sale con su nivel y lo que hará al subir", dice(Runas.titulo("JefePiedra", 2)) and dice("Ahora: ") and dice("Al subir a III: "))
revisar("…y su equipo, con lo que ya tienes", dice(Config.Equipo.JefePiedra.cabeza) and dice(Config.Equipo.JefePiedra.hombros) and cuenta("ImageLabel", "Palomita") >= 3)
toca("Tarjeta_Cofres")
local faltan = 0
for _, tabla in { "Comun", "Raro", "Infernal" } do
	for _, x in Botin.conSuerte(tabla, suerte) do
		if x > 0 and not dice(string.format("%.3g%%", x)) then faltan += 1 end
	end
end
revisar("Cofres: la categoría que sale en cada uno, con todos sus %", faltan == 0 and dice("Cofre común") and dice("Cofre raro") and dice("Cofre infernal"), faltan)

-- ===== Secretos ===== (la otra mitad del Mapa; el mapa tiene su propia prueba: sitios)
toca("Mapa", "Seccion_secretos")
local pistas, piden = 0, 0
for _, id in Config.OrdenEscondidas do
	toca("Secreto_" .. id)
	if dice(Config.Escondidas[id].pista) then pistas += 1 end
	for _, q in Config.Escondidas[id].requisitos do if dice(q.texto) then piden += 1 end end
end
revisar("Secretos: todas las armas escondidas con su pista y lo que piden", pistas == #Config.OrdenEscondidas and piden == 3 * pistas and dice("Arma escondida") ~= nil, `{pistas} pistas, {piden} requisitos`)

-- ===== Tienda =====
toca("Tienda")
local dicen = 0
for _, id in Config.OrdenObjetos do if dice(Config.Objetos[id].nombre) and dice(Config.Objetos[id].texto) then dicen += 1 end end
revisar("Tienda: cada objeto con lo que hace y su precio, el cofre y reiniciar atributos", cuenta("TextButton", "Comprar_") == #Config.OrdenObjetos + 2 and dicen == #Config.OrdenObjetos and dice(tostring(Config.Objetos.PocionVida.precio)) ~= nil and dice(tostring(Config.Tienda.CofreComun)) ~= nil)
monedas = p.monedas
local tenia = p.consumibles.PocionVida or 0
toca("Comprar_PocionVida") M.avanzar(1.2)
revisar("Comprar cobra y entrega", p.monedas == monedas - Config.Objetos.PocionVida.precio and (p.consumibles.PocionVida or 0) == tenia + 1, `{p.monedas} / {p.consumibles.PocionVida}`)
revisar("…y las monedas de arriba se ponen al día (contando)", enCabecera(tostring(p.monedas)), p.monedas)
p.monedas = 3
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(1.2)
tenia = p.consumibles.PocionVida or 0
toca("Comprar_PocionVida") M.avanzar(0.4)
revisar("Sin monedas no compra y el menú dice por qué", (p.consumibles.PocionVida or 0) == tenia and p.monedas == 3 and gui.Raiz:FindFirstChild("Aviso") ~= nil)
-- reiniciar atributos: primero abre su hoja
local function pon(nivel, monedas, vida) -- lo deja así
	p.nivel, p.exp, p.monedas, p.compradas = nivel, 0, monedas, 0
	for _, n in Config.Atributos do p.atributos[n] = 0 end
	p.atributos.Vida, p.puntos = vida, (nivel - 1) * Config.PuntosPorNivel - vida
	M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.4)
end
local nivelDe, mejoras = p.nivel, table.clone(p.atributos)
pon(20, 1900, 30)
revisar("Reiniciar dice lo que cuesta a tu nivel", dice("2000") ~= nil)
toca("Comprar_ReiniciarPuntos") M.avanzar(0.3)
revisar("Tocarlo no cobra: abre su hoja, con los puntos que te devuelve y las dos formas de pagarlo", p.monedas == 1900 and p.atributos.Vida == 30 and dice("+30") ~= nil and boton("Reinicio_monedas") ~= nil and boton("Reinicio_robux") ~= nil and dice("75 Robux") ~= nil)
revisar("…y si no te alcanza, cuánto te falta", dice("Te faltan 100 monedas") ~= nil)
toca("Reinicio_monedas") M.avanzar(0.4)
revisar("…sin cobrarte", p.monedas == 1900 and p.atributos.Vida == 30)
M.compras = {}
toca("Reinicio_robux") M.avanzar(0.3)
revisar("El de Robux abre la ventana de Roblox", #M.compras == 1 and M.compras[1].producto == 504)
M.terminarCompra(j, 504, false) M.avanzar(0.4)
toca("Reinicio_volver") M.avanzar(0.3)
revisar("Volver regresa a los objetos", boton("Comprar_PocionVida") ~= nil and boton("Reinicio_monedas") == nil)
pon(20, 2100, 30)
toca("Comprar_ReiniciarPuntos") M.avanzar(0.3)
toca("Reinicio_monedas") M.avanzar(0.6)
revisar("Con monedas suficientes te los devuelve y te lleva a repartirlos", p.monedas == 100 and p.atributos.Vida == 0 and p.puntos == 57 and titulo() == "HÉROE" and boton("MasVida") ~= nil, `{p.monedas} {p.puntos} {titulo()}`)
-- dejar el dedo en el + reparte uno tras otro
local mas
for _, q in M.foto({ gui = j, soloPantalla = true }) do if q.nombre == "MasPoder" then mas = q end end
local dedo = M.dedo(j, mas.x + mas.w / 2, mas.y + mas.h / 2)
M.avanzar(1.5)
dedo.soltar() M.avanzar(0.3)
local van = p.atributos.Poder
revisar("Dejar apretado el + sigue sumando", van >= 8, van)
M.avanzar(1)
revisar("…y al levantar el dedo se detiene", p.atributos.Poder == van, `{van} → {p.atributos.Poder}`)
toca("MasPoder") M.avanzar(1)
revisar("Un toque suma uno", p.atributos.Poder == van + 1, p.atributos.Poder - van)
pon(nivelDe, 2640, 0)
for n, v in mejoras do p.atributos[n] = v p.puntos -= v end
toca("Tienda")
M.lanzarEn("servidor", function() J.publicar(e) end) M.avanzar(0.3)
-- monedas con Robux
toca("Seccion_monedas") M.avanzar(0.3)
revisar("Monedas: los tres paquetes, con el precio que dice Roblox", cuenta("TextButton", "Comprar_Monedas") == 3 and dice("1,500") ~= nil and dice("5,000") ~= nil and dice("12,000") ~= nil and dice("49 Robux") ~= nil and dice("149 Robux") ~= nil)
revisar("…si Roblox no lo dice, se puede ver en su ventana", dice("Ver precio") ~= nil)
revisar("…y antes de comprar se lee para qué no sirven", dice("Los cofres al azar sólo se pagan con monedas ganadas jugando") ~= nil)
M.compras = {}
toca("Comprar_Monedas2")
revisar("Tocar un paquete abre la ventana de Roblox", #M.compras == 1 and M.compras[1].producto == 502)
M.cobrar(j, 502) M.avanzar(1.5)
revisar("Al pagar llegan, arriba se cuentan y dice cuántas son compradas", p.monedas == 7640 and enCabecera("7640") and dice("Te quedan 5,000 compradas") ~= nil, p.monedas)
-- el equipo de un jefe
local cuerpo = j.Character
local function puestos(m) local n = 0 for _, x in m:GetChildren() do if x.Name == "Equipo" then n += 1 end end return n end
local puestosAntes = puestos(cuerpo)
toca("Seccion_equipo", "Jefe_JefePiedra") M.avanzar(0.3)
local probador = gui:FindFirstChildWhichIsA("ViewportFrame", true)
local copia = probador and probador:FindFirstChildWhichIsA("Humanoid", true).Parent
revisar("Equipo: te ves con el conjunto entero puesto, sin nada en la mano", copia ~= nil and puestos(copia) == 4 and copia:FindFirstChild("EnMano") == nil, copia and puestos(copia))
revisar("…sin cambiar lo que traes puesto de verdad", puestos(cuerpo) == puestosAntes and p.puesto.cabeza == "")
revisar("De un jefe vencido se vende sólo lo que te falta", cuenta("TextButton", "Comprar_Equipo_") == 1 and boton("Comprar_Equipo_hombros_JefePiedra") and dice("39 Robux") ~= nil and dice("Ya es tuya") ~= nil)
M.compras = {}
toca("Comprar_Equipo_hombros_JefePiedra")
revisar("…abre la ventana de Roblox", #M.compras == 1 and M.compras[1].producto == 601)
M.cobrar(j, 601) M.avanzar(1)
revisar("…y al pagar ya es tuya, sin volver a armar tu copia", cuenta("TextButton", "Comprar_Equipo_") == 0 and p.equipo["hombros|JefePiedra"] == true and gui:FindFirstChildWhichIsA("ViewportFrame", true) == probador)
toca("Jefe_JefeDios")
revisar("El de un jefe sin vencer se ve, pero no se vende", cuenta("TextButton", "Comprar_Equipo_") == 0 and boton("VerJefe") and dice(Config.Equipo.JefeDios.cabeza) ~= nil)
toca("VerJefe")
revisar("…y su botón te lleva a la página de ese jefe", titulo() == "JEFES" and dice(Config.Enemigos.JefeDios.nombre) ~= nil)
-- exclusivos
toca("Tienda", "Seccion_exclusivos") M.avanzar(0.3)
local salen = 0
for _, familia in Config.OrdenPases do -- cada uno se toca en el álbum y sale con sus datos y su precio
	toca("Exclusivo_" .. familia) M.avanzar(0.3)
	if boton("Pase_" .. familia) and boton("Ver_" .. familia) and dice(Hab.Familias[familia].nombre) and dice(Hab.Familias[familia].presume) and gui:FindFirstChildWhichIsA("ViewportFrame", true) then salen += 1 end
end
revisar("Exclusivos: todos en el álbum, cada uno con sus datos y puesto en tu personaje", salen == #Config.OrdenPases, `{salen}`)
toca("Exclusivo_Cosmos") M.avanzar(0.3)
revisar("…con su precio y la leyenda honesta", dice("299 Robux") ~= nil and dice("Entre jugadores pegan igual que los demás") ~= nil and dice(`+{Config.MasQueElPromedio}% contra enemigos y jefes`) ~= nil and dice("EXCLUSIVOS") ~= nil)
M.compras = {}
toca("Pase_Cosmos")
revisar("…y su botón abre la ventana de Roblox", #M.compras == 1 and M.compras[1].pase == 702)
M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Menu").abrir("Tienda") end) M.avanzar(0.3)
revisar("El mercader abre siempre en los objetos", cuenta("TextButton", "Comprar_") == #Config.OrdenObjetos + 2)
M.lanzarEn(j, function() M.modulo("Players/Ana/PlayerScripts/Menu").abrir("Exclusivos") end) M.avanzar(0.3)
revisar("…y quien pide los exclusivos llega a ellos", boton("Exclusivo_Dragon") ~= nil and boton("Pase_Cosmos") ~= nil)
-- lejos del refugio
teletransportar(j, 0, -120) M.avanzar(1)
toca("Seccion_objetos")
revisar("Lejos del refugio lo dice antes de que toques", dice("dentro del refugio") ~= nil)
teletransportar(j, 40, 0) M.avanzar(1)
toca("Heroe", "Tienda", "Seccion_exclusivos", "Exclusivo_Dragon")
toca("Ver_Dragon")
revisar("Tocar un exclusivo enseña sus ataques en Reliquias, sin regalarlo", titulo() == "RELIQUIAS" and dice(Hab.Familias.Dragon.nombre) ~= nil and dice("NO LA TIENES") ~= nil and p.reliquias.Dragon == nil)

-- ===== Guía, Ajustes y Pruebas =====
toca("Guia")
local familias = 0
for _, f in Hab.Orden do if dice(Hab.Familias[f].nombre) then familias += 1 end end
local rarezas = 0
for _, r in Botin.Rarezas do if dice(r.nombre) then rarezas += 1 end end
revisar("Guía: cómo se pelea, la tabla de categorías y todo lo que existe", dice("Cómo se pelea") and dice("Runas y jefes") and rarezas == #Botin.Rarezas and familias == #Hab.Orden, `{rarezas} rarezas, {familias} familias`)
toca("Ajustes")
local musica = atr(j, "AjusteMusica")
toca("Ajuste_musica") M.avanzar(0.3)
local apagada = atr(j, "AjusteMusica")
toca("Ajuste_musica") M.avanzar(0.3)
revisar("Ajustes: los interruptores cambian y regresan", musica ~= apagada and atr(j, "AjusteMusica") == musica and boton("Ajuste_destellos") and boton("Ajuste_oirMemes"), `{musica} → {apagada}`)
toca("Meme_" .. Config.Memes[2].id) M.avanzar(0.3)
revisar("…y se elige el sonido de victoria", atr(j, "AjusteMeme") == Config.Memes[2].id and cuenta("TextButton", "Meme_") == #Config.Memes + 1, atr(j, "AjusteMeme"))
toca("AvisarFalla") M.avanzar(0.3)
revisar("Avisar de una falla pregunta qué pasó", cuenta("TextButton", "Falla_") == 7 and dice("¿Qué falló?") ~= nil and dice("Me atoré") ~= nil and not boton("AvisarFalla"), cuenta("TextButton", "Falla_"))
local avisosAntes = #M.avisos
toca("Falla_2") M.avanzar(0.3)
local anotado = table.concat(M.avisos, "\n", avisosAntes + 1)
local completo = true
for _, x in { "[Reporte 1] Se traba", "misión «", "trae Espada|", "en la mano ", "cerca: ", "acaba de pasar: ", "pantalla ", " MB, del mundo faltan" } do completo = completo and string.find(anotado, x, 1, true) ~= nil end
revisar("…y queda anotado qué estaba pasando, sin el nombre de nadie", completo and not string.find(anotado, "Ana", 1, true) and not string.find(anotado, "no se pudo", 1, true), anotado)
revisar("…se agradece y la página vuelve", gui.Raiz:FindFirstChild("Aviso") ~= nil and dice("Quedó anotado") ~= nil and boton("AvisarFalla"))
toca("AvisarFalla", "Falla_no") M.avanzar(0.3)
revisar("…y si se arrepiente, no anota nada", boton("AvisarFalla") and #M.avisos == avisosAntes + 6, #M.avisos - avisosAntes)
toca("Pruebas")
monedas = p.monedas
toca("+5000 monedas y +20 esencias") M.avanzar(0.4)
revisar("Pruebas (en Studio le sale a cualquiera): sus botones funcionan", p.monedas == monedas + 5000 and dice("1. ARMAS: toca una") ~= nil and dice("PODERES: toca uno") ~= nil, p.monedas)
revisar("Todos los botones del recorrido existían", #fallas == 0, table.concat(fallas, ", "))

-- ===== la forja y el altar abren su parte =====
menu()
revisar("El botón de menú lo cierra", not abierto() and hud.Enabled and not velo.Enabled)
local function pieza(nombre, letrero) for _, x in M.workspace.Mapa:GetChildren() do if x.Name == nombre and x:FindFirstChild(letrero) then return x end end end
local forja, altar = pieza("Forja", "Forjar"), pieza("AltarPoderes", "Vincular")
teletransportar(j, forja.Position.X, forja.Position.Z + 5) M.avanzar(0.6)
local si = M.letrero(j, forja) M.avanzar(0.5)
revisar("La forja abre Reliquias con tu arma", si and abierto() and titulo() == "RELIQUIAS" and dice("Espada del Guardián") ~= nil and dice("EQUIPADA") ~= nil, titulo())
toca("Cerrar")
revisar("La X cierra", not abierto())
teletransportar(j, altar.Position.X, altar.Position.Z + 5) M.avanzar(0.6)
si = M.letrero(j, altar) M.avanzar(0.5)
revisar("El altar abre Reliquias con tu poder", si and abierto() and titulo() == "RELIQUIAS" and dice("Reliquia de Rayo") ~= nil and dice("UNIDO A TI") ~= nil, titulo())
toca("Tarjeta_Fuego")
revisar("Junto al altar, otro poder se puede unir y dice lo que cuesta", dice("UNIR") ~= nil and dice(tostring(Config.Altar.Monedas)) ~= nil)
menu()

-- ===== mando =====
aparato(1920, 1080, "Gamepad")
M.tecla(j, "DPadDown") M.avanzar(0.5)
local primero = elegido()
revisar("Mando: al abrir hay algo elegido", abierto() and primero ~= nil and primero.Parent ~= nil and primero:IsA("GuiButton"), primero and primero.Name)
local t0 = titulo()
M.tecla(j, "ButtonR1") M.avanzar(0.4)
local t1, e1 = titulo(), elegido()
M.tecla(j, "ButtonL1") M.avanzar(0.4)
revisar("R1 y L1 cambian de pestaña, y la elegida sigue siendo un botón vivo", t1 ~= t0 and titulo() == t0 and e1 ~= nil and e1.Parent ~= nil and elegido() ~= nil and elegido().Parent ~= nil, `{t0} → {t1} → {titulo()}`)
local vueltas = {}
for _ = 1, #ORDEN do M.tecla(j, "ButtonR1") M.avanzar(0.3) vueltas[titulo()] = true end
local n = 0 for _ in vueltas do n += 1 end
revisar("Con R1 se llega a todas las pestañas", n == #ORDEN and titulo() == t0, n)
local sueltos = {}
for _, t in ORDEN do
	toca(t)
	for _, x in gui:GetDescendants() do
		if x:IsA("GuiButton") and x.Selectable and x.Activated and #x.Activated.c > 0 and x.SelectionImageObject == nil then table.insert(sueltos, t .. "." .. x.Name) end
	end
end
revisar("Todo botón que se puede elegir con la cruceta tiene su marco de «elegido»", #sueltos == 0, table.concat(sueltos, ", ", 1, math.min(#sueltos, 6)))
toca("Heroe")
vista = boton("Vista")
m0 = mira()
local palanca = { KeyCode = M.Enum.KeyCode.Thumbstick2, UserInputType = M.Enum.UserInputType.Gamepad1, Position = v3(1, 0, 0) }
M.lanzarEn(j, function() UIS.InputChanged:FireAqui(palanca, false) end) M.avanzar(0.7)
palanca.Position = v3(0, 0, 0)
M.lanzarEn(j, function() UIS.InputChanged:FireAqui(palanca, false) end) M.avanzar(0.3)
revisar("La palanca derecha gira al héroe", m0:Dot(mira()) < 0.6, m0:Dot(mira()))
toca("Ayuda")
M.tecla(j, "ButtonB") M.avanzar(0.3)
local soloAyuda = abierto() and gui.Raiz:FindFirstChild("Ayuda") == nil
M.tecla(j, "ButtonB") M.avanzar(0.3)
revisar("B cierra primero la ayuda y luego el menú", soloAyuda and not abierto() and elegido() == nil)

-- ===== tablet, PC y celular chico =====
for _, x in APARATOS do en(x) end
aparato(1280, 720, "KeyboardAndMouse")
M.tecla(j, "M") M.avanzar(0.4)
local conM = abierto()
M.tecla(j, "M") M.avanzar(0.4)
revisar("En PC, la tecla M abre y cierra", conM and not abierto())

-- ===== girar el aparato con el menú abierto =====
aparato(812, 375, "Touch")
menu()
toca("Jefes")
cam.ViewportSize = { X = 1180, Y = 820 } M.avanzar(0.6)
mal = medir("girado", 44)
revisar("Si cambia el tamaño de la pantalla, el menú se vuelve a armar en la misma pestaña", abierto() and titulo() == "JEFES" and #mal == 0, table.concat(mal, "; ", 1, math.min(#mal, 4)))
menu()
aparato(812, 375, "Touch")

-- ===== abrir y cerrar 30 veces =====
local copias, vivos = {}, {}
for i = 1, 30 do
	menu()
	toca(ORDEN[i % 5 + 1])
	if i % 4 == 0 then p.monedas += 1 M.lanzarEn("servidor", function() J.publicar(e) end) end
	if i % 3 == 0 then toca("Ayuda", "Cerrar") else menu() end -- con la ayuda abierta, la X cierra todo
	if abierto() or cuenta("ViewportFrame") > 0 or #gui:GetChildren() > 1 then table.insert(copias, i) end
	if (gui:GetAttribute("Vivos") or 0) ~= 0 or (gui:GetAttribute("Copias") or 0) ~= 0 then table.insert(vivos, i) end
end
M.avanzar(1)
revisar("Abrir y cerrar 30 veces no deja marcos ni copias 3D", #copias == 0 and #fallas == 0, table.concat(copias, ","))
revisar("…ni conexiones vivas (las que cuenta el menú y las que cuenta el motor)", #vivos == 0 and conexiones() == alEmpezar, `{alEmpezar} → {conexiones()}; {table.concat(vivos, ",")}`)
revisar("Cerrado, el HUD y la barra de objetos están de vuelta", hud.Enabled and not velo.Enabled and M.coreGui[j].Backpack ~= false)
fin()
