-- Los espíritus: el jefe o el arma gigante que sale con el ataque más fuerte. Que salgan, que no estorben (ni chocan, ni tapan el dedo o la
-- cámara), que nunca haya más de tres a la vez, que al terminar no quede nada, y que sin su cuerpo el ataque se vea de todos modos.
--   simular.py … espiritus [--dato familia=Hielo,Rayo]
-- PARTES: parte=solos | parte=armas | parte=juntos
local D = M.datos
local TOPE = 3
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon")
M.iniciar(FUENTES)
M.avanzar(1)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local J = M.modulo("ServerScriptService/Juego/Jugadores")
for _, x in M.modulo("ReplicatedStorage/Compartido/Config").Enemigos do x.alerta = 0 end -- que nadie se meta
local X, Z = 118, 70 -- un prado sin nadie cerca

-- Las familias que llaman a alguien con el ataque 4 (la Lanza clava sus gigantes con Vfx.clava: a su espíritu lo guarda para el remate)
local suyas = {}
for _, familia in Hab.Orden do
	local texto = fuente("StarterPlayer/StarterPlayerScripts/Poderes/" .. familia).fuente
	if familia ~= "Lanza" and texto:find("Espiritu%.[la]") and (not D.familia or table.find(string.split(D.familia, ","), familia)) then table.insert(suyas, familia) end
end
revisar("Hay reliquias con espíritu", #suyas > 0, table.concat(suyas, " "))

local function espiritus(j)
	local r = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do if m.Name == "Espiritu" then table.insert(r, m) end end
		end
	end
	return r
end
local function piezas(j)
	local n = 0
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetDescendants() do if x:IsA("BasePart") and x.Transparency < 0.98 and math.abs(x.Position.Y) < 3000 then n += 1 end end
		end
	end
	return n
end
local function listo(j, familia, rework, x, z)
	darReliquia(j, familia, 9, 50, rework)
	local e = J.estado(j)
	e.entidad.invulnerable, e.energia, e.recargas = 1e9, 200, {}
	teletransportar(j, x, z)
	mirar(j, v3(x + 34, 3, z))
end

if not D.parte or D.parte == "solos" then
	local ana, beto = M.entrar("Ana"), M.entrar("Beto")
	robot(ana) robot(beto)
	M.avanzar(4)
	local nada, estorban, quedan, sin = {}, {}, {}, {}
	for _, familia in suyas do
		for rework, j in { [0] = ana, [2] = beto } do -- dos personas: cada quien espera su propia recarga
			teletransportar(if j == ana then beto else ana, X - 400, Z + 400)
			listo(j, familia, rework, X, Z)
			M.avanzar(2.5)
			local antes, maximo = piezas(j), 0
			atacar(j, 4, Hab.Familias[familia].tipo)
			for _ = 1, 55 do
				M.avanzar(0.1)
				local hay = espiritus(j)
				maximo = math.max(maximo, #hay)
				for _, m in hay do
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") and (p.CanCollide or p.CanQuery or p.CanTouch or not p.Anchored) then estorban[familia] = p.Name end
					end
				end
			end
			if maximo == 0 then table.insert(nada, `{familia} {rework}`) end
			if #espiritus(j) > 0 or piezas(j) > antes + 1 then table.insert(quedan, `{familia} {rework}: {#espiritus(j)} espíritus, {piezas(j) - antes} piezas`) end
		end
	end
	revisar("Con el ataque más fuerte sale el jefe o el arma gigante", #nada == 0, table.concat(nada, " · "))
	local lista = {}
	for f, p in estorban do table.insert(lista, `{f}: {p}`) end
	revisar("No chocan ni tapan el dedo o la cámara", #lista == 0, table.concat(lista, " · "))
	revisar("A los pocos segundos no queda nada", #quedan == 0, table.concat(quedan, " · "))

	-- Todavía no llega su cuerpo: se dibuja de otro modo
	local j = ana
	teletransportar(beto, X - 400, Z + 400)
	M.lanzarEn(j, function()
		M.modulo("Players/Ana/PlayerScripts/Marioneta").plantilla = function() return nil end
		M.modulo("Players/Ana/PlayerScripts/Espiritu").arma = function() return false end
	end)
	for _, familia in suyas do
		listo(j, familia, 2, X, Z)
		M.avanzar(2.5)
		local maximo = 0
		atacar(j, 4, Hab.Familias[familia].tipo)
		for _ = 1, 30 do
			M.avanzar(0.1)
			maximo = math.max(maximo, M.dibujos(j))
		end
		if maximo < 4 or #espiritus(j) > 0 then table.insert(sin, `{familia}: {maximo}`) end
	end
	revisar("Sin su cuerpo el ataque se ve de todos modos", #sin == 0, table.concat(sin, " · "))
end

-- Un arma gigante es una sola pieza: hecha luz es una silueta lisa. Al terminar da un destello y se rompe en cubos a todo su largo.
if not D.parte or D.parte == "armas" then
	local j = M.entrar("Ana")
	robot(j)
	M.avanzar(4)
	local lisas, juntas, sinCubos = {}, 0, {}
	for _, familia in { "Martillo", "Espada", "Guadana" } do
		listo(j, familia, 2, X, Z)
		M.avanzar(2.5)
		atacar(j, 4, Hab.Familias[familia].tipo)
		local lisa, seguido, cubos, antes = 0, 0, 0, 0
		for _ = 1, 150 do
			M.avanzar(1 / 30)
			local hay, asi = espiritus(j), false
			for _, m in hay do
				for _, p in m:GetChildren() do
					if p:IsA("MeshPart") and not string.find(p.Name, "_luz") and p.Material.Name == "Neon" and p.Transparency < 1 then asi = true end
				end
			end
			seguido = if asi then seguido + 1 else 0
			lisa = math.max(lisa, seguido)
			if familia == "Martillo" and #hay > 1 then juntas += 1 end
			if #hay < antes then cubos = math.max(cubos, piezas(j)) end -- se acaba de romper uno: vuelan sus cubos
			antes = #hay
		end
		if lisa == 0 or lisa > 4 then table.insert(lisas, `{familia}: {lisa} cuadros`) end
		if cubos < 6 then table.insert(sinCubos, `{familia}: {cubos}`) end
	end
	revisar("Un arma gigante sólo da un destello antes de romperse", #lisas == 0, table.concat(lisas, " · "))
	revisar("…y se rompe en cubos", #sinCubos == 0, table.concat(sinCubos, " · "))
	revisar("El segundo martillo revienta al primero: no se quedan los dos clavados", juntas > 0 and juntas < 25, `{juntas} cuadros juntos`)
end

if not D.parte or D.parte == "juntos" then
	-- Cinco personas a la vez, dos veces seguidas: nunca más de tres enteros en la misma pantalla (si ya no cabe, el que menos importa se
	-- deshace y le deja su lugar al otro), y la segunda vez vuelven a salir
	local function enteros(j)
		local n = 0
		for _, m in espiritus(j) do if m:FindFirstChildOfClass("Highlight") then n += 1 end end
		return n
	end
	local gente = {}
	for i, n in { "Ana", "Beto", "Caro", "Dani", "Eva" } do
		gente[i] = M.entrar(n)
		robot(gente[i])
	end
	M.avanzar(4)
	for vuelta = 1, 2 do
		local maximo, usaron = 0, 0
		local function suya(i) return suyas[(i + vuelta - 2) % #suyas + 1] end -- la segunda vez, cada quien con otra
		for i, j in gente do listo(j, suya(i), 0, X - 10 + i * 4, Z - 30 + i * 10) end
		M.avanzar(3)
		for i, j in gente do atacar(j, 4, Hab.Familias[suya(i)].tipo) end
		for _ = 1, 60 do
			M.avanzar(0.1)
			maximo = math.max(maximo, enteros(gente[1]))
		end
		for _, j in gente do if next(J.estado(j).recargas) ~= nil then usaron += 1 end end
		revisar(`Vuelta {vuelta}: cinco a la vez, y en la pantalla de Ana salen entre 1 y {TOPE}`, usaron == 5 and maximo >= 1 and maximo <= TOPE, `{maximo} (atacaron {usaron})`)
		revisar(`Vuelta {vuelta}: se fueron todos`, #espiritus(gente[1]) == 0, #espiritus(gente[1]))
	end
	-- Un celular que va a tropezones: sale uno; si se arrastra, ninguno. Los ataques se dibujan de todos modos.
	for cuadros, tope in { [22] = 1, [12] = 0 } do
		M.lanzarEn(gente[1], function() M.modulo("Players/Ana/PlayerScripts/Dibujo").tarda = function() return 1 / cuadros end end)
		M.avanzar(20)
		local maximo, dibujos = 0, 0
		for i, j in gente do listo(j, suyas[(i + 2) % #suyas + 1], 0, X - 10 + i * 4, Z - 30 + i * 10) end
		M.avanzar(3)
		for i, j in gente do atacar(j, 4, Hab.Familias[suyas[(i + 2) % #suyas + 1]].tipo) end
		for _ = 1, 40 do
			M.avanzar(0.1)
			maximo, dibujos = math.max(maximo, enteros(gente[1])), math.max(dibujos, M.dibujos(gente[1]))
		end
		revisar(`A {cuadros} cuadros por segundo salen {tope}`, maximo == tope and dibujos > 5, `{maximo}, {dibujos} dibujos`)
	end
end
local quejas = {}
for _, a in M.avisos do if tostring(a):find("espiritu", 1, true) then table.insert(quejas, tostring(a)) end end
revisar("Nadie tropezó", #quejas == 0, table.concat(quejas, " | "))
revisar("Sin errores", #M.errores == 0, table.concat(M.errores, " | "))
fin()
