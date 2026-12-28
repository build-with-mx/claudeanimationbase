-- Los dos colores de cada reliquia: con el Rework I se le suma el segundo y con el II va entera en él. Que se note en los botones, en el menú y en lo
-- que hacen los demás, y que con internet lento salga el color de siempre en vez de un hueco. (Que cada uno de los 56 ataques cambie lo revisa `peso`.)
-- PARTES: parte=menu | parte=lento
local PARTE = M.datos.parte or "menu"
local deQuien = if PARTE == "lento" then vestirNuevo() else vestir()
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
local function deColores(n) return n and (string.match(n, "^Est%a+2%u%a+$") or string.match(n, "^Est%a+2%u%a+%d$")) ~= nil end
-- qué dibujos de una familia tiene `j` en pantalla: cuántos de siempre y cuántos del segundo color
local function enPantalla(j, familia, visto)
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				local l = g and g.Enabled and g:FindFirstChildOfClass("ImageLabel")
				local n = l and M.imagenes[l.Image]
				if n and string.find(n, "^Est" .. familia) then
					if deColores(n) then visto.dos += 1 else visto.uno += 1 end
				end
			end
		end
	end
end

if PARTE == "menu" then
	-- ===== cada dibujo de siempre tiene su gemelo, con la misma medida y los mismos cuadros =====
	local mal, n, nombres = {}, 0, {}
	for _, familia in Hab.Orden do
		local d = Hab.Familias[familia].despierta
		if nombres[d.nombre] or d.nombre == "" then table.insert(mal, familia .. ": nombre repetido") end
		nombres[d.nombre] = true
		for _, x in Imagenes.todas("Est" .. familia) do
			if not deColores(x) then
				local otra = string.gsub(x, "^Est" .. familia, "Est" .. familia .. "2")
				local a, b = Imagenes.estampa(x), Imagenes.estampa(otra)
				n += 1
				if not Imagenes.de(otra) then table.insert(mal, "falta " .. otra)
				elseif a and not (b and b.lado == a.lado) then table.insert(mal, otra .. " no mide igual") end
			end
		end
	end
	revisar("Cada dibujo de las 14 reliquias tiene su gemelo en el segundo color", #mal == 0 and n > 150, `{n} dibujos; {table.concat(mal, ", ")}`)
	-- los dos colores se distinguen
	local parecidos = {}
	for _, familia in Hab.Orden do
		local f = Hab.Familias[familia]
		local a, b = f.color, f.despierta.color
		local lejos = math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
		if lejos < 0.3 then table.insert(parecidos, `{familia} {math.floor(lejos * 100) / 100}`) end
	end
	revisar("El segundo color no se confunde con el primero", #parecidos == 0, table.concat(parecidos, ", "))

	-- ===== el botón y la hoja del menú =====
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
	M.workspace.CurrentCamera.ViewportSize = { X = 896, Y = 414 }
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	preparar(j, 40, { "Fuego|5" }, 40, 0)
	local e = J.estado(j)
	local fam = Hab.Familias.Fuego
	local function rework(...)
		e.partida.reworks.Fuego = { ... }
		M.lanzarEn("servidor", function() J.publicar(e) end)
		M.avanzar(0.3)
	end
	rework(0, 0, 1, 2)
	local traia = atr(j, "Modo")
	if traia ~= "poder" then M.tocarBarra(j, "Fuego") end
	M.avanzar(1.5)
	local function cerca(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.25 end
	local function dice(lista)
		local r = {}
		for _, c in lista do table.insert(r, `{math.floor(c.R * 255 + 0.5)},{math.floor(c.G * 255 + 0.5)},{math.floor(c.B * 255 + 0.5)}`) end
		return table.concat(r, " · ")
	end
	local tonos = {}
	M.lanzarEn(j, function()
		for i, boton in M.modulo("Players/Ana/PlayerScripts/Interfaz").botones.habilidades do
			for _, x in boton:GetDescendants() do
				if x.Name == "AroG" then tonos[i] = x.ImageColor3 end
			end
		end
	end)
	revisar("El aro del botón lleva el segundo color desde el Rework I", #tonos == 3 and cerca(tonos[1], fam.color) and cerca(tonos[2], fam.despierta.color) and cerca(tonos[3], fam.despierta.color), `{dice(tonos)}; traía «{traia}» y ahora «{atr(j, "Modo")}»`)
	M.pulsar(j, "Menu")
	M.avanzar(0.6)
	for _, x in { "Reliquias", "Seccion_poder", "Tarjeta_Fuego" } do M.tocarNombre(j, x) M.avanzar(0.6) end
	local menu = j.PlayerGui.Menu
	for i, tiene in { 0, 0, 1, 2 } do
		M.tocarNombre(j, "Ataque" .. i)
		M.avanzar(0.9)
		local bien, van3 = true, {}
		for k = 0, 2 do
			local p = menu:FindFirstChild("Paso" .. k, true)
			local hay, marco = {}, false
			for _, x in if p then p:GetChildren() else {} do
				if x.ClassName == "ImageLabel" then
					local que = M.imagenes[x.Image]
					if que and string.find(que, "Estalla") then table.insert(hay, if deColores(que) then "2" else "1") end
				end
				if x.Name == "TarjetaFilo" then marco = true end
			end
			table.sort(hay)
			local van = table.concat(hay)
			table.insert(van3, `{van}{if marco then "*" else ""}`)
			if van ~= (if k == 0 then "1" else "12") or marco ~= (k == tiene) then bien = false end
		end
		revisar(`La hoja del ataque {i} enseña los tres pasos y marca el que ya tienes ({tiene})`, bien, table.concat(van3, " "))
		M.tocarNombre(j, "Volver")
		M.avanzar(0.4)
	end
	M.pulsar(j, "Menu")
	M.avanzar(0.5)

	-- ===== los demás también lo ven =====
	local b = M.entrar("Beto")
	robot(b)
	M.avanzar(3)
	preparar(b, 40, { "Rayo|5" }, 40, 0)
	teletransportar(j, 118, 70) teletransportar(b, 128, 70)
	M.avanzar(2)
	for w = 0, 2 do
		J.estado(b).partida.reworks.Rayo = { w, w, w, w }
		M.lanzarEn("servidor", function() J.publicar(J.estado(b)) end)
		J.estado(b).energia, J.estado(b).recargas = 200, {}
		M.lanzarEn("servidor", function() M.modulo("ReplicatedStorage/Compartido/Remotos").NoSalio:FireClient(b, "Rayo2") end)
		M.avanzar(0.3)
		mirar(b, v3(170, 3, 70))
		atacar(b, 2, "poder")
		local visto = { uno = 0, dos = 0 }
		for _ = 1, 24 do M.avanzar(1 / 12) enPantalla(j, "Rayo", visto) end
		revisar(`El rayo de otro jugador con rework {w} lo ves con sus colores`, if w == 0 then visto.uno > 0 and visto.dos == 0 elseif w == 1 then visto.uno > 0 and visto.dos > 0 else visto.dos > visto.uno, `{visto.uno} de siempre, {visto.dos} del segundo`)
		M.avanzar(2)
	end

	-- ===== de quien anda lejos no se baja su segundo color: hasta que pelee por aquí =====
	local function tiene(quien, nombre)
		local r
		M.lanzarEn(quien, function() r = M.modulo("Players/" .. quien.Name .. "/PlayerScripts/Vfx").llego(nombre) end)
		return r
	end
	teletransportar(j, 118, 70) teletransportar(b, -150, -40)
	M.avanzar(1)
	darReliquia(b, "Hielo", 5, 40, 2)
	M.avanzar(3)
	local suyo, mio = tiene(b, "EstHielo2Estalla"), tiene(j, "EstHielo2Estalla")
	teletransportar(b, 128, 70)
	M.avanzar(2)
	J.estado(b).energia, J.estado(b).recargas = 200, {}
	mirar(b, v3(170, 3, 70))
	atacar(b, 2, "poder")
	M.avanzar(2)
	revisar("El segundo color de quien anda lejos no se baja hasta que pelea cerca", suyo and not mio and tiene(j, "EstHielo2Estalla"), `lo tiene quien lo usa: {suyo}; tú, de lejos: {mio}; ya cerca: {tiene(j, "EstHielo2Estalla")}`)

	-- ===== al evolucionar una que ya está despierta, la escena va en su segundo color =====
	teletransportar(b, -150, -40)
	e.entidad.invulnerable = 1e9
	for _, x in { { "Fuego", 4, 0, 3.4 }, { "Fuego", 4, 2, 3.4 }, { "Rayo", 8, 2, 5.5 } } do
		local familia, paso, w, dura = table.unpack(x)
		darReliquia(j, familia, paso, 50, w)
		e.partida.monedas, e.partida.esencias = 99999, 999
		teletransportar(j, 20, 0)
		M.avanzar(3)
		M.remoto(j, "Evolucionar", familia)
		local visto, final = { uno = 0, dos = 0 }, { uno = 0, dos = 0 }
		for k = 1, dura * 12 do M.avanzar(1 / 12) enPantalla(j, familia, if k > 26 and paso == 8 then final else visto) end
		revisar(`Evolucionar {familia} al paso {paso + 1} con rework {w}: la escena en su color`, e.partida.reliquias[familia] == paso + 1
			and (if w == 0 then visto.uno > 0 and visto.dos == 0 else visto.dos > 0 and visto.uno <= visto.dos * 0.2) and (paso ~= 8 or (final.dos > 0 and final.uno <= final.dos * 0.2)),
			`{visto.uno} de siempre, {visto.dos} del segundo; en su forma final {final.uno} y {final.dos}`)
		M.avanzar(3)
	end
else
	-- ===== internet lento: el segundo color tarda en bajar =====
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(3)
	M.internet = { juntos = 50, tarda = function(id) return if deColores(M.imagenes[id]) then 14 elseif deQuien[id] then 1 else 0.2 end }
	preparar(j, 40, { "Fuego|5" }, 40, 2)
	local e = J.estado(j)
	e.entidad.invulnerable = 1e9
	teletransportar(j, 118, 70)
	M.avanzar(2)
	local function lanza()
		e.energia, e.recargas = 200, {}
		M.lanzarEn("servidor", function() M.modulo("ReplicatedStorage/Compartido/Remotos").NoSalio:FireClient(j, "Fuego3") end)
		M.avanzar(0.2)
		mirar(j, v3(150, 3, 70))
		atacar(j, 3, "poder")
		local visto = { uno = 0, dos = 0 }
		for _ = 1, 18 do M.avanzar(1 / 12) enPantalla(j, "Fuego", visto) end
		return visto
	end
	local antes = lanza()
	revisar("Mientras no llega el segundo color, el ataque sale con el de siempre: nunca un hueco", antes.uno > 0 and antes.dos == 0, `{antes.uno} de siempre, {antes.dos} del segundo`)
	M.avanzar(22)
	local luego = lanza()
	revisar("Y en cuanto llega, sale en el suyo", luego.dos > luego.uno, `{luego.uno} de siempre, {luego.dos} del segundo`)
end
fin()
