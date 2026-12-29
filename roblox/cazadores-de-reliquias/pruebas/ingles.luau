-- El idioma de cada quien: español, inglés o portugués, el que tenga en su Roblox; los demás lo ven en inglés, todos en la misma partida. Se puede
-- cambiar en Ajustes, y queda guardado. Los nombres de las personas no se traducen. Que cada texto suelto del código tenga su pareja en los dos lo
-- revisa herramientas/textos.py; aquí, los que se arman jugando. (Con `--dato idioma=en` o `pt`, cualquier otra prueba dice qué salió sin traducir.)
-- PARTES: parte=quien | parte=cambia | parte=armados | parte=armados,otro=pt
M.ponerImagenes({ "Iconos", "UiPiezas", "UiHud", "Retratos" })
local PARTE = M.datos.parte or "quien"
local function textos(j, donde) -- lo que se ve ahora en una pantalla suya: { [texto] = true }
	local t = {}
	M.lanzarEn(j, function()
		local g = j.PlayerGui:FindFirstChild(donde)
		for _, x in if g then g:GetDescendants() else {} do
			if x.ClassName == "TextLabel" or x.ClassName == "TextButton" then t[x.Text] = true end
		end
	end)
	return t
end
local function dice(j, donde, t) -- ¿sale ese texto (o uno que lo trae)?
	for x in textos(j, donde) do if x == t or string.find(x, t, 1, true) then return true end end
	return false
end
local function lista(j, donde) local n = {} for x in textos(j, donde) do if string.find(x, "%a") then table.insert(n, x) end end table.sort(n) return table.concat(n, " | ") end
local function marcador(j, de) -- la lista de jugadores que ve j: la fila de `de`
	local t = {}
	M.lanzarEn(j, function()
		for _, x in de:GetChildren() do
			if x.Name == "leaderstats" and x.d.lado == j then for _, v in x:GetChildren() do t[v.Name] = v.Value end end
		end
	end)
	return t
end
local function globito(j, id) -- lo que dice la barra de Roblox al pasar el ratón por encima
	for _, donde in { j.Backpack, j.Character } do
		for _, x in donde:GetChildren() do
			if x.ClassName == "Tool" and x:GetAttribute("Id") == id then
				local t
				M.lanzarEn(j, function() t = x.ToolTip end)
				return t
			end
		end
	end
	return nil
end
local J
local function empezar()
	M.iniciar(FUENTES)
	M.avanzar(1)
	J = M.modulo("ServerScriptService/Juego/Jugadores")
end
local function entra(nombre, idioma, id)
	M.idiomas[nombre] = idioma
	local j = M.entrar(nombre, id)
	robot(j)
	return j
end

if PARTE == "quien" then
	empezar()
	local ana, bob, bia = entra("Ana", "es-mx", 21), entra("Bob", "en-us", 22), entra("Bia", "pt-br", 23)
	local fuego = entra("Fuego", "es-es", 24) -- se llama como un poder
	local remy = entra("Remy", "fr-fr", 25) -- uno que no tenemos
	M.avanzar(0.3)
	revisar("La portada ya sale en su idioma, antes de que llegue el juego", dice(ana, "Carga", "Buscando el camino") and dice(bob, "Carga", "Finding the way") and dice(bia, "Carga", "Procurando o caminho")
		and dice(remy, "Carga", "Finding the way"), lista(bia, "Carga"))
	M.avanzar(6)
	for _, j in { ana, bob, bia, fuego, remy } do J.estado(j).entidad.invulnerable = 1e9 end
	revisar("La misión: en español, inglés o portugués según cada quien, y en inglés a los demás", dice(ana, "Reliquias", "Habla con el viejo cazador")
		and dice(bob, "Reliquias", "Talk to the old hunter") and dice(bia, "Reliquias", "Fale com o velho caçador") and dice(remy, "Reliquias", "Talk to the old hunter"), lista(bia, "Reliquias"))
	revisar("El nivel también", dice(ana, "Reliquias", "Nivel 1") and dice(bob, "Reliquias", "Level 1") and dice(bia, "Reliquias", "Nível 1"))
	local C, L = M.modulo("ReplicatedStorage/Compartido/Config").Idiomas, nil
	M.lanzarEn(ana, function() L = M.modulo("ReplicatedFirst/Lengua").Hay end)
	local van = true
	for i in C do van = van and L[i] == true end
	for i in L do van = van and C[i] == true end
	revisar("El servidor acepta los mismos idiomas que la portada", van and C.pt == true)

	-- el traductor de Roblox
	local mal, vistos = {}, 0
	for _, x in { { ana, false }, { bob, false }, { bia, false }, { remy, true } } do
		for _, g in x[1].PlayerGui:GetChildren() do
			if g.ClassName == "ScreenGui" and g.d.lado == x[1] and g:FindFirstChildWhichIsA("TextLabel", true) then
				vistos += 1
				if g.AutoLocalize ~= x[2] then table.insert(mal, x[1].Name .. "." .. g.Name) end
			end
		end
	end
	revisar("El traductor de Roblox no toca lo nuestro en español, inglés ni portugués; a los demás los ayuda", #mal == 0 and vistos >= 12, `{vistos} pantallas; mal: {table.concat(mal, ", ")}`)

	-- un aviso del servidor, el mismo para todos
	M.avanzar(12)
	M.lanzarEn("servidor", function() for _, j in { ana, bob, bia, remy } do J.aviso(j, "⚔️ Venciste a Fuego · +120 monedas", "nivel", "victoria") end end)
	M.avanzar(0.5)
	revisar("Un aviso del servidor sale en el idioma de cada quien", dice(ana, "Reliquias", "Venciste a Fuego") and dice(ana, "Reliquias", "+120 monedas") and dice(bob, "Reliquias", "You defeated")
		and dice(bob, "Reliquias", "+120 coins") and dice(bia, "Reliquias", "Você venceu") and dice(bia, "Reliquias", "+120 moedas") and dice(remy, "Reliquias", "+120 coins"), lista(bia, "Reliquias"))
	revisar("…y el nombre de una persona no se traduce, aunque se llame como un poder", dice(bob, "Reliquias", "You defeated Fuego") and not dice(bob, "Reliquias", "Fire") and dice(bia, "Reliquias", "Você venceu Fuego"))

	-- la lista de jugadores
	M.lanzarEn("servidor", function() local e = J.estado(ana) e.partida.nivel, e.partida.victorias = 7, 3 J.publicar(e) end)
	M.avanzar(1)
	local a, b = marcador(ana, ana), marcador(bob, ana)
	revisar("La lista de jugadores: Nivel y Victorias, o Level y Wins, con los mismos números", a.Nivel == 7 and a.Victorias == 3 and b.Level == 7 and b.Wins == 3 and b.Nivel == nil)
	local c = marcador(bia, ana)
	revisar("…de todos los que están, y en portugués Nível y Vitórias", marcador(bob, fuego).Level == 1 and marcador(remy, bob).Level == 1 and marcador(fuego, bob).Nivel == 1 and c["Nível"] == 7 and c["Vitórias"] == 3)

	-- lo que dice la barra al pasar el ratón
	revisar("La barra de Roblox: la espada se llama Sword para él", string.find(globito(ana, "Espada") or "", "Espada del", 1, true) ~= nil and string.find(globito(bob, "Espada") or "", "Sword", 1, true) ~= nil
		and string.find(globito(bia, "Espada") or "", "Espada do", 1, true) ~= nil, `{globito(ana, "Espada")} / {globito(bob, "Espada")} / {globito(bia, "Espada")}`)
	M.lanzarEn("servidor", function() J.darConsumible(bob, "PocionVida", 2) end)
	M.avanzar(0.5)
	local uno = globito(bob, "PocionVida")
	M.lanzarEn("servidor", function() J.darConsumible(bob, "PocionVida", 1) end)
	M.avanzar(0.5)
	local dos = globito(bob, "PocionVida")
	revisar("…y si el servidor la vuelve a escribir, sigue en inglés", string.find(uno or "", "Health potion", 1, true) ~= nil and string.find(dos or "", "Health potion", 1, true) ~= nil and uno ~= dos, `{uno} → {dos}`)
elseif PARTE == "cambia" then
	empezar()
	local bob = entra("Bob", "en-us", 31)
	M.avanzar(5)
	J.estado(bob).entidad.invulnerable = 1e9
	M.pulsar(bob, "Menu") M.avanzar(0.5)
	M.tocarNombre(bob, "Ajustes") M.avanzar(0.5)
	revisar("Con su Roblox en inglés, el menú sale en inglés", dice(bob, "Menu", "SETTINGS") and dice(bob, "Menu", "Report a problem") and dice(bob, "Menu", "Español") and dice(bob, "Menu", "Português"), lista(bob, "Menu"))
	revisar("Mientras no escoja, no se guarda ninguno: manda su Roblox", J.estado(bob).partida.ajustes.idioma == "" and atr(bob, "AjusteIdioma") == "")
	M.tocarNombre(bob, "Idioma_es") M.avanzar(0.6)
	revisar("Toca «Español» y el menú abierto cambia en ese momento", dice(bob, "Menu", "AJUSTES") and dice(bob, "Menu", "Avisar de una falla") and not dice(bob, "Menu", "SETTINGS"), lista(bob, "Menu"))
	revisar("…y la pantalla de juego y la lista de jugadores también", dice(bob, "Reliquias", "Habla con el viejo cazador") and dice(bob, "Reliquias", "Nivel 1") and marcador(bob, bob).Nivel == 1 and marcador(bob, bob).Level == nil,
		lista(bob, "Reliquias"))
	revisar("…y la barra", string.find(globito(bob, "Espada") or "", "Espada", 1, true) ~= nil, globito(bob, "Espada"))
	revisar("Quedó en su partida", J.estado(bob).partida.ajustes.idioma == "es")
	for _, x in { "fr", "", "EN", 5, 0 / 0, true, {} } do M.remoto(bob, "Ajustar", "idioma", x) M.avanzar(0.2) end
	revisar("Un idioma inventado no cambia nada", J.estado(bob).partida.ajustes.idioma == "es" and atr(bob, "AjusteIdioma") == "es")
	M.tocarNombre(bob, "Cerrar") M.avanzar(0.3)
	M.salir(bob) M.avanzar(3)
	bob = entra("Bob", "en-us", 31)
	M.avanzar(6)
	J.estado(bob).entidad.invulnerable = 1e9
	revisar("Al volver sigue en español, aunque su Roblox esté en inglés", dice(bob, "Reliquias", "Habla con el viejo cazador"), lista(bob, "Reliquias"))
	M.pulsar(bob, "Menu") M.avanzar(0.5)
	M.tocarNombre(bob, "Ajustes") M.avanzar(0.5)
	M.tocarNombre(bob, "Idioma_pt") M.avanzar(0.6)
	revisar("De ahí al portugués, sin que se quede nada del otro", dice(bob, "Menu", "AJUSTES") and dice(bob, "Menu", "Relatar um problema") and dice(bob, "Reliquias", "Fale com o velho caçador") and marcador(bob, bob)["Nível"] == 1
		and not dice(bob, "Menu", "Avisar de una falla") and J.estado(bob).partida.ajustes.idioma == "pt", lista(bob, "Menu"))
	M.tocarNombre(bob, "Idioma_en") M.avanzar(0.6)
	revisar("Y de vuelta al inglés", dice(bob, "Menu", "SETTINGS") and dice(bob, "Reliquias", "Talk to the old hunter") and marcador(bob, bob).Level == 1, lista(bob, "Reliquias"))
	-- una partida de antes, o echada a perder
	M.almacen.Reliquias_v1 = M.almacen.Reliquias_v1 or {}
	local D = M.modulo("ServerScriptService/Juego/Datos")
	local function lee(x) return D.normalizar({ version = 7, ajustes = x }).ajustes.idioma end
	revisar("Una partida vieja o descompuesta no trae idioma: se usa el de su Roblox", lee(nil) == "" and lee({}) == "" and lee({ idioma = 3 }) == "" and lee({ idioma = "xx" }) == "" and lee({ idioma = "en" }) == "en" and lee({ idioma = "pt" }) == "pt")
else
	empezar()
	local OTRO = M.datos.otro or "en"
	local comoSeDice = if OTRO == "pt" then "portugués" else "inglés"
	local ana = entra("Ana", if OTRO == "pt" then "pt-br" else "en-us", 41)
	M.avanzar(3)
	local function de(n) return M.modulo("ReplicatedStorage/Compartido/" .. n) end
	local malos, cuantos, letreros = {}, 0, 0
	M.lanzarEn(ana, function()
		local function suyo(n) return M.modulo("Players/Ana/PlayerScripts/" .. n) end
		local Config, Habilidades, Botin, Runas, Trabajos, Rumbo = de("Config"), de("Habilidades"), de("Botin"), de("Runas"), de("Trabajos"), de("Rumbo")
		local Idioma, Interfaz, Relatos, Datos = suyo("Idioma"), suyo("Interfaz"), suyo("Relatos"), suyo("Menu/Datos")
		local hechos = {}
		local function ve(t)
			if type(t) ~= "string" or hechos[t] then return end
			hechos[t] = true
			cuantos += 1
			local bien, en = Idioma.completo(Interfaz.pista(t))
			if not bien then table.insert(malos, `{t}  =>  {en}`) end
		end
		for _, tipo in Config.OrdenJefes do
			ve(Config.alJefe(tipo)) ve(Config.elJefe(tipo))
			for n = 1, Runas.Maximo do ve(Runas.titulo(tipo, n)) ve(Runas.texto(tipo, n)) end
		end
		for familia, f in Habilidades.Familias do
			ve(Habilidades.tu(familia))
			for r = 1, f.tope or 4 do ve(Botin.titulo(familia, r)) ve(Botin.ventajas(familia, r)) ve(Botin.don(familia, r)) end
			ve(Botin.titulo(familia, Botin.FINAL)) ve(Botin.don(familia, Botin.FINAL))
			for i = 1, 4 do for rw = 1, 2 do ve(Habilidades.loNuevo(familia, i, rw)) end end
		end
		local ofertas = {}
		for nivel = 1, Config.NivelMaximo do
			for vez = 0, 7 do
				for _, t in Trabajos.ofertas(nivel, vez, function(jefe) return (Config.Enemigos[jefe].jefe.nivel or 99) <= nivel end) do
					ofertas[t.id] = t
					ve(t.nombre) ve(t.texto)
				end
			end
		end
		-- qué toca ahora, en cada misión, con mucho y con poco
		for _, m in Config.Misiones do
			ve(m.nombre) ve(m.texto) ve(m.texto .. " (1/3)")
			for _, t in Relatos.da(m.id) do ve(t) end
			ve(Relatos.paga(m.id))
			for _, nivel in { 1, 4, 9, 14, 21, 33, 46, 50 } do
				for _, tiene in { 0, 3, 40 } do
					for _, familia in { "Espada", "Arco", "Runas", "Fuego" } do
						for _, suNivel in { 1, 6, 30, 50 } do
							for _, id in { "", "caza|Momia|8", "poder|Chacal|8", "jefe|JefeFaraon|1" } do
								local yo = {
									mision = m.id, lista = false, trabajo = id, trabajoVa = 2, nivel = nivel, monedas = tiene * 100, esencias = tiene,
									trae = { { familia = familia, rareza = 2, nivel = suNivel } }, mejor = function() return suNivel end,
									vencio = function(jefe) return Config.Enemigos[jefe].jefe.nivel <= nivel end, vive = function() return true end,
								}
								ve(Rumbo.paso(yo).texto)
							end
						end
					end
				end
			end
		end
		for _, t in ofertas do ve(`Encargo: {string.lower(string.sub(t.texto, 1, 1))}{string.sub(t.texto, 2)} (2/{t.meta})`) end
		-- palabras sueltas: lo que dice cada letrero del mapa, lo que hace cada ataque y de dónde salió cada premio
		for _, x in M.workspace:GetDescendants() do
			if x.ClassName == "ProximityPrompt" then letreros += 1 ve(x.ActionText) ve(x.ObjectText) end
		end
		for familia in Habilidades.Familias do
			for i = 1, 4 do for rw = 0, 2 do for _, q in Datos.ataque(familia, i, rw) do ve(q.nombre) end end end
		end
		for _, t in { "Exclusivo", "Arma escondida", "Cofre comprado", "Cofre del cazador" } do ve(t) end
	end)
	table.sort(malos)
	revisar(`Todo lo que se arma jugando está completo en {comoSeDice}: misiones, encargos, runas, dones, formas finales, ataques y letreros`, #malos == 0 and cuantos > 400 and letreros >= 25, `{cuantos} textos, {letreros} letreros`)
	for i, x in malos do if i <= 60 then print(`  sin {comoSeDice}: {x}`) end end
	-- lo cortito: casi nada de lo que no trae dos letras juntas se traduce
	local cortos = {}
	M.lanzarEn(ana, function()
		local I = M.modulo("Players/Ana/PlayerScripts/Idioma")
		for _, x in { { "+9 c/u", if OTRO == "pt" then "+9 cada" else "+9 each" }, { "Espada y Lanza", if OTRO == "pt" then "Espada e Lança" else "Sword and Spear" }, { "0.3 s", "0.3 s" }, { "E", "E" }, { "III", "III" }, { "x3", "x3" } } do if I.di(x[1]) ~= x[2] then table.insert(cortos, `{x[1]} => {I.di(x[1])}`) end end
	end)
	revisar("Las abreviaturas también («c/u»), y las teclas y los números se quedan igual", #cortos == 0, table.concat(cortos, "; "))
end
fin()
