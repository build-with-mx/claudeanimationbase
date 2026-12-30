-- El Valle del Coloso Dormido: se entra a pie por la grieta, el coloso te recibe una sola vez, respira, y sus lobos cazan como lobos.
-- PARTES: parte=llegada | parte=fieras | parte=embiste
local PARTE = M.datos.parte or "llegada"
if PARTE == "llegada" then
	M.ponerModelos({ Glaciar = piezasDe("Glaciar"), Nieve = piezasDe("Nieve"), Puertas = piezasDe("Puertas") })
else
	M.ponerModelos({ LoboCristal = piezasDe("LoboCristal"), Alfa = piezasDe("Alfa"), Escarchado = piezasDe("Escarchado") })
end
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
local mapa = M.workspace.Mapa
local function dentro(j) return raiz(j) ~= nil and Config.dentro(Config.Nieve, raiz(j).Position) end

if PARTE == "llegada" then
	M.servicios.UserInputService.PreferredInput = M.Enum.PreferredInput.Touch
	M.workspace.CurrentCamera.ViewportSize = { X = 896, Y = 414 }
	local j = M.entrar("Ana") robot(j) M.avanzar(4)
	local e = preparar(j, 30, { "Espada|4", "Hielo|4" }, 20, 1)
	e.partida.mision = mision("fin")
	M.lanzarEn("servidor", function() J.publicar(e) end)
	for _, x in Config.Enemigos do x.alerta = 0 end
	local function puerta(marca) -- la pieza del letrero más cercana a esa marca
		local mejor, d = nil, 16
		for _, x in mapa:GetDescendants() do
			if x.ClassName == "ProximityPrompt" and (x.Parent.Position - marca.Position).Magnitude < d then mejor, d = x.Parent, (x.Parent.Position - marca.Position).Magnitude end
		end
		return mejor
	end
	local listos = M.servicios.SoundService:FindFirstChild("SonidosListos")
	local function sabe(nombre) -- ¿ya está descargado ese sonido?
		local s
		M.lanzarEn(j, function() s = M.modulo("Players/Ana/PlayerScripts/Dibujo").ruido(nombre) end)
		for _, x in listos and listos:GetChildren() or {} do if s and x.SoundId == s then return true end end
		return false
	end
	revisar("Al entrar al juego no se bajan los sonidos del valle", not sabe("aullido") and not sabe("manada"))
	local entra, sale = mapa.EntradaNieve, mapa.SalidaNieve
	local gui = j.PlayerGui
	local function negras() -- las franjas de la cámara dirigida
		local d
		M.lanzarEn(j, function() d = M.modulo("Players/Ana/PlayerScripts/Cine").dirigiendo() end)
		return d
	end
	local function cruza(marca, espera) -- a pie frente a esa puerta, y tocarla
		local p = puerta(marca)
		local hacia = marca.CFrame.LookVector
		M.lanzarEn("servidor", function() J.llevar(e, M.CFrame.new(p.Position + hacia * 7 + v3(0, 1, 0))) end)
		M.avanzar(espera or 2)
		M.letrero(j, p)
	end
	cruza(entra, 8)
	M.avanzar(1)
	revisar("La Grieta Helada te lleva al valle", dentro(j), raiz(j) and tostring(raiz(j).Position))
	M.avanzar(0.6)
	revisar("La primera vez la cámara te presenta al coloso y la pantalla se limpia", negras() and not gui.Reliquias.Enabled)
	local titulo = false
	for _, x in gui.Cine:GetDescendants() do if x.ClassName == "TextLabel" and string.find(x.Text, "Coloso", 1, true) then titulo = true end end
	revisar("…con su letrero", titulo)
	local parado = raiz(j).Position
	M.avanzar(4.6)
	revisar("…y en menos de seis segundos te la devuelve", not negras() and gui.Reliquias.Enabled and (raiz(j).Position - parado).Magnitude < 3)
	M.avanzar(1)
	revisar("Ya adentro sí se bajan", sabe("aullido") and sabe("manada") and sabe("grunido"))

	-- el coloso: respira siempre y cada tanto mira
	local cabeza, ojos = nil, nil
	local lugares = {}
	for _, x in M.workspace:GetDescendants() do
		if x.d.lado == j and x.Name == "ColosoCabeza" then cabeza = x elseif x.d.lado == j and x.Name == "ColosoCabeza_luz" then ojos = x end
	end
	revisar("El coloso está al fondo, adentro del hielo", cabeza ~= nil and ojos ~= nil)
	if cabeza and ojos then
		local bajo, alto, abre, cierra = 1e9, -1e9, 0, 1e9
		local desde = M.tiempo()
		while M.tiempo() - desde < 15 do
			M.avanzar(0.1)
			bajo, alto = math.min(bajo, cabeza.Position.Y), math.max(alto, cabeza.Position.Y)
			local c = ojos.Color
			abre, cierra = math.max(abre, c.R), math.min(cierra, c.R)
		end
		revisar("Respira: la cabeza le sube y le baja, poquito", alto - bajo > 0.3 and alto - bajo < 1.5, string.format("%.2f studs", alto - bajo))
		revisar("Cada tanto abre los ojos y los vuelve a cerrar", abre > 0.95 and cierra < 0.75, string.format("de %.2f a %.2f", cierra, abre))
	end

	-- salir y volver a entrar: ya no te lo vuelve a presentar
	cruza(sale)
	M.avanzar(1.2)
	revisar("La salida te regresa frente a la grieta, en las ruinas", not dentro(j) and (raiz(j).Position - entra.Position).Magnitude < 30, raiz(j) and tostring(raiz(j).Position))
	cruza(entra, 3)
	M.avanzar(1.6)
	revisar("La segunda vez entras sin escena", dentro(j) and not negras() and gui.Reliquias.Enabled)

	-- con «Reducir movimiento», sólo el letrero de siempre
	local k = M.entrar("Beto") robot(k)
	k.d.zoom = 13
	M.avanzar(4)
	local g = M.servicios.GuiService
	g.d.p.ReducedMotionEnabled = true
	local ek = preparar(k, 30, { "Espada|4" }, 20, 1)
	ek.partida.mision = mision("fin")
	M.lanzarEn("servidor", function() J.publicar(ek) J.llevar(ek, M.CFrame.new(sale:GetAttribute("Llegada"))) end)
	M.avanzar(1.5)
	local d
	M.lanzarEn(k, function() d = M.modulo("Players/Beto/PlayerScripts/Cine").dirigiendo() end)
	revisar("Con «Reducir movimiento» no te mueve la cámara", dentro(k) and not d and k.PlayerGui.Reliquias.Enabled)
	g.d.p.ReducedMotionEnabled = false
else
	local j = M.entrar("Ana") robot(j) M.avanzar(4)
	local e = preparar(j, 40, { "Espada|5", "Hielo|5" }, 30, 1)
	e.partida.mision = mision("fin")
	M.lanzarEn("servidor", function() J.publicar(e) end)
	e.entidad.vidaMax, e.entidad.vida = 1e8, 1e8
	hum(j).MaxHealth, hum(j).Health = 1e8, 1e8
	local alfa, lobos = nil, {}
	for _, m in Enemigos.lista() do
		if m.tipo == "Alfa" then alfa = m end
	end
	for _, m in Enemigos.lista() do
		if m.tipo == "LoboCristal" and plano(m.casa - alfa.casa).Magnitude < 25 then table.insert(lobos, m) end
	end
	revisar("El alfa vive con tres lobos", #lobos == 3, #lobos)

	if PARTE == "embiste" then
		local T, C = M.modulo("ServerScriptService/Juego/Tacticas"), M.modulo("ServerScriptService/Juego/Combate")
		for _, m in lobos do m.info.dano = 0 m.listo = 1e9 end
		local gestos, efecto = {}, C.efecto
		C.efecto = function(tipo, pos, datos, ...)
			if tipo == "gesto" and datos.raiz == alfa.raiz then table.insert(gestos, datos.gesto) end
			return efecto(tipo, pos, datos, ...)
		end
		local casa = alfa.casa
		-- la franja roja dice la verdad: a un lado de ella no te pega, adentro sí. Primero, un tramo parejo y sin nada en medio (corre hacia −Z)
		local pista
		for z = 1690, 1610, -8 do
			for x = 1950, 2050, 8 do
				local libre = pista == nil
				for lado = -9, 9, 4.5 do
					for va = 0, 36, 4 do libre = libre and tierra(x + lado, z - va) == tierra(x, z) end
					libre = libre and not M.workspace:Raycast(v3(x + lado, tierra(x, z) + 2.5, z + 4), v3(0, 0, -46), C.rayos)
				end
				if libre then pista = v3(x, tierra(x, z), z) end
			end
		end
		local avanzo = 0
		local function aUnLado(cuanto)
			teletransportar(j, pista.X, pista.Z + 60)
			M.avanzar(1.5)
			alfa.casa, alfa.pos, alfa.mira = pista - v3(0, 0, 18), pista, v3(0, 0, -1)
			alfa.carga, alfa.ocupado, alfa.listo, alfa.objetivo = nil, 0, 1e9, nil
			local antes = hum(j).Health
			teletransportar(j, pista.X + cuanto, pista.Z - 18)
			M.lanzarEn("servidor", function() T.embestir(alfa, pista - v3(0, 0, 18), M.tiempo(), 0.9, { vel = 46, largo = 34, ancho = 9 }) end)
			M.avanzar(2)
			avanzo = plano(alfa.pos - pista).Magnitude
			return antes - hum(j).Health
		end
		local fuera, dentroDe = aUnLado(6), aUnLado(4)
		revisar("La embestida pega sólo donde se ve su franja", fuera <= 0 and dentroDe > 0 and avanzo > 25, `a 6 studs {math.floor(fuera)}, a 4 studs {math.floor(dentroDe)}; en {pista.X}, {pista.Z} corrió {math.floor(avanzo)}`)

		-- a quien le corre sin dejarse alcanzar también lo embiste, y no a cada rato
		teletransportar(j, 2000, 1700)
		M.avanzar(1)
		alfa.casa = casa
		alfa.pos, alfa.carga, alfa.ocupado, alfa.listo, alfa.golpes, alfa.objetivo = casa, nil, 0, 0, 0, nil
		table.clear(gestos)
		local desde, vuelta = M.tiempo(), 0
		teletransportar(j, alfa.casa.X, alfa.casa.Z + 24)
		while M.tiempo() - desde < 14 do
			vuelta += 0.03 -- le da la vuelta a su terraza, siempre a unos 22 studs
			local hacia = v3(math.sin(vuelta), 0, math.cos(vuelta))
			local en = alfa.pos + hacia * 22
			if plano(en - casa).Magnitude > 50 then en = casa + plano(en - casa).Unit * 50 end -- sin salirse de lo que da su correa
			teletransportar(j, en.X, en.Z)
			M.avanzar(0.1)
			if vivo(j) then hum(j).Health = 1e8 end
		end
		local veces = 0
		for _, g in gestos do if g == "carga" then veces += 1 end end
		revisar("Al que no se deja alcanzar lo embiste, con descansos", veces >= 2 and veces <= 5, table.concat(gestos, ", "))
		revisar("Sin errores", #M.errores == 0, M.errores[1])
		fin()
		return
	end

	-- nadie nace adentro de una piedra, y todos están de pie sobre la nieve
	local mal = {}
	local params = { FilterType = M.Enum.RaycastFilterType.Include, FilterDescendantsInstances = { mapa }, RespectCanCollide = true }
	for _, m in Enemigos.lista() do
		if Config.dentro(Config.Nieve, m.casa) then
			local p = m.casa
			if math.abs(p.Y - tierra(p.X, p.Z)) > 0.3 then table.insert(mal, `{m.tipo} a {math.floor((p.Y - tierra(p.X, p.Z)) * 10) / 10} del piso`) end
			for a = 0, 7 do
				local dir = v3(math.cos(a * math.pi / 4), 0, math.sin(a * math.pi / 4)) * (m.info.altura * 0.45)
				local h = M.workspace:Raycast(p + v3(0, 3, 0), dir, params)
				if h then table.insert(mal, `{m.tipo} pegado a {h.Instance.Name}`) break end
			end
		end
	end
	revisar("Nadie nace adentro de una piedra ni flotando", #mal == 0, table.concat(mal, ", "))

	-- la pelea con el alfa: golpe, golpe, embestida, golpe y aullido
	local C = M.modulo("ServerScriptService/Juego/Combate")
	local gestos, efecto, grunen, llega = {}, C.efecto, 0, M.tiempo()
	C.efecto = function(tipo, pos, datos, ...)
		if tipo == "gesto" and datos.gesto == "alerta" then
			if M.tiempo() - llega < 4 then grunen += 1 end
		elseif tipo == "gesto" and datos.raiz == alfa.raiz then
			table.insert(gestos, datos.gesto)
		end
		return efecto(tipo, pos, datos, ...)
	end
	for _, m in lobos do m.objetivo, m.listo = nil, 0 end
	teletransportar(j, alfa.casa.X, alfa.casa.Z + 20)
	mirar(j, alfa.pos)
	local lejos, corre, previa, hondo, sube = 0, 0, alfa.pos, 1e9, -1e9
	local cuerpo, cuando
	local mide, hundidas = 0, 0
	local lento = false
	local desde = M.tiempo()
	while M.tiempo() - desde < 40 and not table.find(gestos, "aullido") do
		M.avanzar(1 / 30)
		if vivo(j) then hum(j).Health = 1e8 end
		lejos = math.max(lejos, plano(alfa.pos - alfa.casa).Magnitude)
		corre = math.max(corre, plano(alfa.pos - previa).Magnitude)
		previa = alfa.pos
		cuerpo = cuerpo or cuerpoDe(j, "Alfa")
		if cuerpo and cuerpo:FindFirstChild("Quijada") then
			for _, n in { "LeftHand", "RightHand", "LeftFoot", "RightFoot" } do
				local p = cuerpo:FindFirstChild(n)
				local y = p.Position.Y - tierra(p.Position.X, p.Position.Z)
				-- en lo plano: junto a un escalón, la pata que cuelga por la orilla o la que pasa por encima no cuentan
				local parejo = math.abs(tierra(p.Position.X, p.Position.Z) - alfa.pos.Y) < 0.1
				if parejo then
					mide += 1
					if y < -0.15 then hundidas += 1 end
					if y < hondo then hondo, cuando = y, `{n}, {gestos[#gestos]}, {string.format("%.2f", M.tiempo() - desde)} s, él a {string.format("%.2f", cuerpo.LowerTorso.Position.Y - alfa.pos.Y)}` end
					sube = math.max(sube, y)
				end
			end
		end
	end
	revisar("El alfa alterna zarpazos, una embestida y su aullido", table.find(gestos, "carga") ~= nil and table.find(gestos, "aullido") ~= nil and table.find(gestos, "golpe") ~= nil, table.concat(gestos, ", "))
	revisar("Al verte gruñe uno solo; los demás ya vienen", grunen == 1, grunen)
	revisar("No se aleja más de lo que da su correa", lejos < Config.Enemigos.Alfa.correa + 3, math.floor(lejos))
	revisar("Al embestir corre, no se teletransporta", corre * 30 > 30 and corre < math.max(4, 92 / (tonumber(M.datos.cuadros) or 30)), string.format("%.1f studs por cuadro", corre))
	revisar("Con su modelo puesto", cuerpo ~= nil and cuerpo:FindFirstChild("Quijada") ~= nil)
	revisar("Las patas no se le hunden en la nieve (sólo un instante, al cambiar de paso)", hondo > -1.2 and hundidas <= math.max(3, mide * 0.004), string.format("de %.2f a %.2f, %d de %d (%s)", hondo, sube, hundidas, mide, tostring(cuando)))
	local cerca, frena = 1e9, 1e9
	for _ = 1, 24 do -- cae un segundo después de que empieza
		M.avanzar(0.1)
		if vivo(j) then hum(j).Health = 1e8 end
		cerca = math.min(cerca, plano(raiz(j).Position - alfa.pos).Magnitude)
		frena = math.min(frena, hum(j).WalkSpeed)
		lento = lento or hum(j).WalkSpeed < Config.Jugador.Velocidad * 0.95
	end
	local van = 0
	for _, m in lobos do if m.objetivo == j then van += 1 end end
	revisar("Su aullido le echa encima a la manada", van == 3, van)
	revisar("…y escarcha a quien tiene cerca", lento or cerca > 13, `{frena} de velocidad, a {math.floor(cerca)} studs`)
	C.efecto = efecto

	-- al huir, se cansan y regresan
	teletransportar(j, 2000, 1684) -- lejos de todos, pero no tanto que se queden dormidos
	M.avanzar(14)
	local fuera = {}
	for _, m in lobos do if plano(m.pos - m.casa).Magnitude > 8 then table.insert(fuera, math.floor(plano(m.pos - m.casa).Magnitude)) end end
	revisar("Si huyes, la manada se regresa a su lugar", #fuera == 0 and plano(alfa.pos - alfa.casa).Magnitude < 8, table.concat(fuera, ", "))
end
revisar("Sin errores", #M.errores == 0, M.errores[1])
fin()
