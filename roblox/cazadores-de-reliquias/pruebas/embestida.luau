-- PARTES: parte=camino | parte=juego
-- Una embestida va a 200 studs por segundo: si el cuerpo topa con un escalón o una columna, la física de Roblox lo saca volando. Aquí se
-- revisa el camino que mide el aparato antes de salir (la física de verdad la prueba pruebas/nube/embestidas.luau).
local parte = M.datos.parte or "camino"
if parte == "juego" then
	vestir("JefePiedra", "JefeFenix")
	M.ponerImagenes({ "FxCortina", "FxCortinaLengua", "FxCintaHaz", "FxCuadritos", "FxSombra", "FxHalo" })
end
M.iniciar(FUENTES)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Combate = M.modulo("ServerScriptService/Juego/Combate")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local a = M.entrar("Ana")
local RIGIDAS = { "Head", "UpperTorso", "LowerTorso" }
local function chocan(j) -- cuántas piezas de su cuerpo chocan ahora
	local n = 0
	for _, nombre in RIGIDAS do if j.d.p.Character:FindFirstChild(nombre).d.loc[j] == nil or j.d.p.Character:FindFirstChild(nombre).d.loc[j].CanCollide ~= false then n += 1 end end
	return n
end
local mapa = M.workspace.Mapa
local lomas = M.workspace.Lomas
local TODO = { FilterDescendantsInstances = { mapa, lomas, M.workspace.Practica }, RespectCanCollide = true }
local function rayo(de, va) return M.workspace:Raycast(de, va, TODO) end

if parte == "camino" then
	M.avanzar(3)
	J.estado(a).entidad.invulnerable = 1e9
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do m.listo = 1e9 end
	local Empuje = nil
	M.lanzarEn(a, function() Empuje = M.modulo("Players/Ana/PlayerScripts/Empuje") end)
	-- la física, exacta: se mueve justo lo que la fuerza le pide
	table.insert(M.fisica, function(dt)
		local r = raiz(a)
		local x = r and r:FindFirstChild("Impulso")
		if x then r.CFrame = r.CFrame + x.VectorVelocity * dt end
	end)
	local semilla = 7
	local function azar(de, hasta) semilla = (semilla * 171 + 11213) % 53125 return de + (hasta - de) * semilla / 53125 end
	local bajo, cruzo, corto, lento, dentro, hundido, veces, prendido = {}, {}, {}, {}, {}, {}, 0, 0
	local function prueba(donde, x, z)
		local suelo = rayo(v3(x, 34, z), v3(0, -60, 0))
		if not suelo or suelo.Normal.Y < 0.9 then return end
		local de = v3(x, suelo.Position.Y + 3, z)
		for g = 0, 7 do -- que quepa parado ahí
			local d = v3(math.cos(g * math.pi / 4), 0, math.sin(g * math.pi / 4))
			if rayo(de, d * 1.4) or rayo(de + v3(0, -0.8, 0), d * 1.4) then return end
		end
		if rayo(de, v3(0, 3, 0)) then return end
		M.lanzarEn("servidor", function() J.llevar(J.estado(a), M.CFrame.new(de.X, de.Y, de.Z)) end) -- (sin permiso lo regresaría)
		M.avanzar(0.05)
		local g = azar(0, math.pi * 2)
		local dir = v3(math.cos(g), 0, math.sin(g))
		local alcance = azar(20, 45)
		local largo = nil
		M.lanzarEn("servidor", function() largo = Combate.despejado(de, dir, alcance) end)
		M.lanzarEn(a, function() Empuje.da(a.d.p.Character, raiz(a), dir * (largo / 0.25), 0.25) end)
		veces += 1
		local cual = string.format("%s (%.0f, %.0f) hacia %.0f°, %.0f studs", donde, x, z, math.deg(g), largo)
		local antes, t0 = raiz(a).Position, M.tiempo()
		while raiz(a):FindFirstChild("Impulso") and M.tiempo() - t0 < 1 do
			M.avanzar(1 / 30)
			local aqui = raiz(a).Position
			local va = aqui - antes
			if va.Magnitude > 0.05 then
				if rayo(antes, va) and rayo(antes + v3(0, 1.4, 0), va + va.Unit * 0.5) then table.insert(cruzo, cual) end
				local piso = rayo(aqui + v3(0, 1.4, 0), v3(0, -30, 0))
				-- (las piernas miden 2 y no chocan)
				if piso and aqui.Y - piso.Position.Y < 1.9 then table.insert(bajo, string.format("%s: a %.1f del piso", cual, aqui.Y - piso.Position.Y)) end
			end
			antes = aqui
		end
		if M.tiempo() - t0 > 0.5 then table.insert(lento, cual) end
		if chocan(a) < 3 then prendido += 1 end
		local fin = raiz(a).Position
		if plano(fin - de).Magnitude < largo - 4.5 and largo > 6 then table.insert(corto, string.format("%s: sólo %.0f", cual, plano(fin - de).Magnitude)) end
		local piso = rayo(fin + v3(0, 1.4, 0), v3(0, -30, 0))
		if piso and fin.Y - piso.Position.Y < 2.8 then table.insert(hundido, string.format("%s: a %.1f", cual, fin.Y - piso.Position.Y)) end
		for k = 0, 3 do -- terminó cabiendo
			local d = v3(math.cos(k * math.pi / 2), 0, math.sin(k * math.pi / 2))
			if rayo(fin, d * 0.95) then table.insert(dentro, cual) break end
		end
	end
	for _ = 1, 150 do prueba("ruinas", azar(-185, 185), azar(-470, -90)) end
	for _ = 1, 110 do prueba("zona roja", azar(-185, 185), azar(150, 450)) end
	for _ = 1, 40 do prueba("refugio", azar(-88, 88), azar(-78, 78)) end
	for _, tipo in Config.OrdenJefes do
		local z = Config.Enemigos[tipo].jefe.zona
		for _ = 1, 16 do prueba(tipo, azar(z.x0 + 20, z.x1 - 20), azar(z.z0 + 20, z.z1 - 20)) end
	end
	local function dice(t) return `{#t} de {veces}: {table.concat(t, " · ", 1, math.min(4, #t))}` end
	revisar("(se probaron de sobra)", veces > 230, veces)
	revisar("Nunca atraviesa una pared", #cruzo == 0, dice(cruzo))
	revisar("Va por encima del suelo: ni se entierra ni topa con los escalones", #bajo <= veces * 0.02, dice(bajo))
	revisar("Termina con los pies en el piso, no adentro", #hundido == 0, dice(hundido))
	revisar("Termina donde cabe", #dentro <= veces * 0.01, dice(dentro))
	revisar("Llega casi hasta donde el servidor dice que se puede", #corto <= veces * 0.06, dice(corto))
	revisar("Dura lo que un parpadeo", #lento == 0, dice(lento))
	revisar("Al terminar su cuerpo vuelve a chocar con las cosas", prendido == 0, prendido)
	-- si a medio camino el juego lo lleva a otro lado, ahí se queda: nada lo regresa arrastrado
	for _, q in { { "de vuelta a donde salió", 0, 0 }, { "a un lado", 30, 0 }, { "atrás", 0, -25 }, { "más adelante", 0, 60 }, { "a otra arena", 1882, -1694 } } do
		local de, a_ = v3(118, 3 + tierra(118, 60), 60), v3(118 + q[2], 3 + tierra(118 + q[2], 60 + q[3]), 60 + q[3])
		M.lanzarEn("servidor", function() J.llevar(J.estado(a), M.CFrame.new(de.X, de.Y, de.Z)) end)
		M.avanzar(0.05)
		M.lanzarEn(a, function() Empuje.da(a.d.p.Character, raiz(a), v3(0, 0, 34 / 0.25), 0.25) end)
		M.avanzar(0.13)
		local iba = raiz(a).Position.Z - de.Z
		M.lanzarEn("servidor", function() J.llevar(J.estado(a), M.CFrame.new(a_.X, a_.Y, a_.Z)) end)
		M.avanzar(0.05)
		local sigue = raiz(a):FindFirstChild("Impulso") ~= nil
		M.avanzar(0.6)
		revisar("Si lo llevan " .. q[1] .. " a media embestida, ahí se queda", iba > 8 and iba < 30 and not sigue and plano(raiz(a).Position - a_).Magnitude < 1 and chocan(a) == 3, `iba en {iba}; quedó a {plano(raiz(a).Position - a_).Magnitude}`)
	end
	-- una posición imposible no traba nada
	raiz(a).d.p.CFrame = M.CFrame.new(0 / 0, 0 / 0, 0 / 0)
	M.lanzarEn(a, function() Empuje.da(a.d.p.Character, raiz(a), v3(120, 0, 0), 0.25) end)
	M.avanzar(0.5)
	revisar("Con una posición imposible no hace nada", raiz(a):FindFirstChild("Impulso") == nil)
	fin()
	return
end

-- ===== Jugando de verdad =====
robot(a)
local b = M.entrar("Beto") robot(b)
M.avanzar(4)
preparar(a, 50, { "Espada|4" }, 50, 0)
local grupo = true
for _, j in { a, b } do for _, x in j.d.p.Character:GetDescendants() do if x:IsA("BasePart") and x.d.lado == nil and x.CollisionGroup ~= "Jugadores" then grupo = false end end end
revisar("Entre jugadores no se choca", grupo and M.grupos.Jugadores ~= nil and M.grupos.Jugadores.Jugadores == false)
M.lanzarEn(a, function()
	revisar("Nada lo deja tirado dando vueltas", hum(a):GetStateEnabled(M.Enum.HumanoidStateType.FallingDown) == false and hum(a):GetStateEnabled(M.Enum.HumanoidStateType.Ragdoll) == false)
end)
-- la embestida de la espada, con otra persona en medio
teletransportar(a, 118, 60) teletransportar(b, 118, 74) M.avanzar(1.5)
mirar(a, raiz(b).Position)
local de = raiz(a).Position
atacar(a, 3)
M.avanzar(0.6, function() return raiz(a):FindFirstChild("Impulso") ~= nil end)
M.avanzar(0.08)
revisar("Mientras se lanza, su cuerpo no choca", raiz(a):FindFirstChild("Impulso") ~= nil and chocan(a) == 0, chocan(a))
M.avanzar(0.6)
local va = plano(raiz(a).Position - de).Magnitude
revisar("Pasa de largo a quien está en medio y llega a donde dice", va > 27 and va < 42 and raiz(a):FindFirstChild("Impulso") == nil and chocan(a) == 3, `{va} studs`)
-- pegar a media esquiva no la corta: el paso que da el golpe hacia el rival te regresaba a donde iba a caer el ataque
do
	local muneco, hacia = nil, nil
	for _, m in M.workspace.Practica:GetChildren() do
		if not muneco and m:IsA("BasePart") then
			for k = 0, 7 do -- que haya por dónde quitarse
				local d = v3(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
				local lejos = m.Position + d * 36
				if not hacia and Config.dentro(Config.Pueblo, lejos) and not rayo(m.Position + d * 3 + v3(0, 1, 0), d * 34) then muneco, hacia = m, d end
			end
		end
	end
	local golpes = contarUsos()
	local function seQuita(pega)
		local p = muneco.Position + hacia * (muneco.Size.X / 2 + 6)
		teletransportar(a, p.X, p.Z) M.avanzar(1.5)
		mirar(a, muneco.Position) M.avanzar(0.4)
		atacar(a, 1) M.avanzar(0.5) -- viene pegándole: ése es su blanco, aunque se dé la vuelta
		local sale = raiz(a).Position
		hum(a).MoveDirection = hacia
		M.pulsar(a, "Esquivar")
		M.avanzar(0.05)
		local antes = golpes(a)
		if pega then atacar(a, 1) end
		hum(a).MoveDirection = v3(0, 0, 0)
		M.avanzar(0.5)
		return (raiz(a).Position - sale):Dot(hacia), golpes(a) - antes
	end
	atacar(a, 1, "arma") -- que ya la traiga en la mano
	local sola = seQuita(false)
	local pegando, dio = seQuita(true)
	revisar("(a media esquiva sí salió el golpe)", dio == 1, dio)
	revisar("Pegar a media esquiva no te regresa hacia el rival", sola > 12 and pegando > sola * 0.85, `sin pegar te quitas {sola} studs; pegando, {pegando}`)
end
-- con la puerta de un jefe cerrada nadie se escapa embistiendo
preparar(a, 50, { "Espada|4" }, 50, 0)
local Cortinas = M.modulo("ServerScriptService/Juego/Cortinas")
for _, tipo in { "JefePiedra", "JefeFenix" } do
	local c = Config.Enemigos[tipo].jefe.cortina
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if m.tipo == tipo then m.entidad.invulnerable, m.listo = 1e9, 1e9 end end
	J.estado(a).entidad.invulnerable = 1e9
	local adentro = c.en + c.adentro * ((c.radio or 0) + 14)
	teletransportar(a, adentro.X, adentro.Z)
	M.avanzar(12, function() return Cortinas.cerrada(tipo) end)
	M.avanzar(6)
	local lejos = c.en + c.adentro * ((c.radio or 0) + 12)
	raiz(a).CFrame = M.CFrame.lookAt(v3(lejos.X, 3, lejos.Z), v3(c.en.X, 3, c.en.Z)) M.avanzar(0.3)
	mirar(a, v3(c.en.X, 3, c.en.Z))
	local Empuje, menos = nil, math.huge
	M.lanzarEn(a, function() Empuje = M.modulo("Players/Ana/PlayerScripts/Empuje") Empuje.da(a.d.p.Character, raiz(a), -c.adentro * 160, 0.25) end)
	for _ = 1, 15 do M.avanzar(1 / 30) menos = math.min(menos, Config.alInterior(c, raiz(a).Position)) end
	revisar(`{tipo}: la puerta cerrada sí lo detiene`, Cortinas.cerrada(tipo) and menos > 0, `llegó a {menos} de la puerta`)
	teletransportar(a, 0, 30) M.avanzar(25)
end
fin()
