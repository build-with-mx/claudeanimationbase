-- MINUTOS: 4
-- Que nada te tape la pelea (client/Despeje): lo delgado y las hojas se aclaran cuando quedan en medio o pegados a la cámara, un poste a tu
-- espalda ya no te pega la cámara a la cabeza, y un muro sigue siendo un muro. Nada de eso cambia los choques.
vestir()
local fd = fuente("StarterPlayer/StarterPlayerScripts/Despeje") -- para ver desde aquí qué se aclara junto
fd.fuente = fd.fuente:gsub("local function apuntar%(x: Estorbo%)", "Despeje.lista = estorbos\n%0", 1)
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local R = M.modulo("ReplicatedStorage/Compartido/Relieve")
local En = M.modulo("ServerScriptService/Juego/Enemigos")
local mapa, lomas = M.workspace.Mapa, M.workspace.Lomas
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
preparar(j, 10, { "Espada|3", "Hielo|3" }, 10, 0)
local guardados = {} -- los enemigos, lejos: aquí sólo cuenta lo que tapa
M.lanzarEn("servidor", function()
	for _, m in En.lista() do
		m.entidad.aturdido = 1e9
		if not m.info.jefe then
			guardados[m] = true
			m.pos, m.casa = v3(-190, m.pos.Y - R.piso(m.pos.X, m.pos.Z), 440), v3(-190, 0, 440) -- donde nadie los dibuja: cincuenta juntos cuestan
			m.raiz.CFrame = M.CFrame.new(m.pos)
		end
	end
end)
teletransportar(j, 0, -120)
M.avanzar(12) -- que se vista todo
local Despeje
M.lanzarEn(j, function() Despeje = M.modulo("Players/Ana/PlayerScripts/Despeje") end)
local paisaje = nil
for _, f in M.workspace:GetChildren() do if f.Name == "Paisaje" and f.d.lado == j then paisaje = f end end
local function visto(f) local r M.lanzarEn(j, function() r = f() end) return r end
local function velo(p) return visto(function() return p.LocalTransparencyModifier end) end
local function camara() return visto(function() return M.workspace.CurrentCamera.CFrame.Position end) end
local todo = { FilterDescendantsInstances = { mapa, lomas } }

-- Todo lo que hay en esa línea, en orden.
local function enMedio(a, b)
	local lista, va = {}, (b - a).Unit
	for _ = 1, 8 do
		local h = M.workspace:Raycast(a, b - a, todo)
		if not h then break end
		if h.Instance.CanCollide then table.insert(lista, h.Instance) end
		a = h.Position + va * 0.05
		if (b - a):Dot(va) <= 0 then break end
	end
	return lista
end
local function libre(x, z, y) -- cabe alguien ahí, y a esa altura
	return R.piso(x, z) == y and not M.workspace:Raycast(v3(x, y + 25, z), v3(0, -24.5, 0), todo)
end
-- Dónde pararse, de espaldas a `p`, para que lo único que quede entre tú y tu cámara sea él (o algo de lo mismo).
local function deEspaldas(p, lejos)
	local x, z = p.Position.X, p.Position.Z
	local y = R.piso(x, z)
	for a = 0, 11 do
		local d = v3(math.cos(a * math.pi / 6), 0, math.sin(a * math.pi / 6))
		local yo = v3(x, y, z) + d * lejos
		if libre(yo.X, yo.Z, y) then
			local suelo = yo + v3(0, 3, 0)
			local hay = enMedio(suelo + v3(0, 2, 0), suelo - d * 13 + v3(0, 6, 0))
			local solo = #hay > 0
			for _, q in hay do solo = solo and q:GetAttribute("Cubre") == p:GetAttribute("Cubre") end
			if solo then return yo, d end
		end
	end
	return nil, nil
end
-- Qué tan transparente está lo que se ve en el lugar de ese bloque. `que`: cómo se llama su pieza (sin nombre: cualquiera que esté ahí mismo).
local function velos(que, p)
	local menos, mas, n = 1, 0, 0
	for _, x in paisaje:GetChildren() do
		if x:IsA("BasePart") and (x.Name == que or not que) and not string.find(x.Name, "^Pasto") and plano(x.Position - p.Position).Magnitude < (if que then 5 else 1.2) then
			local v = velo(x)
			menos, mas, n = math.min(menos, v), math.max(mas, v), n + 1
		end
	end
	return mas, menos, n
end
local function lider(p) -- de qué traje es ese bloque
	local g = p:GetAttribute("Cubre")
	for _, q in mapa:GetChildren() do if q:IsA("BasePart") and q:GetAttribute("Cubre") == g and q:GetAttribute("Traje") then return q:GetAttribute("Traje") end end
	return nil
end
local function parar(yo, mira)
	teletransportar(j, yo.X, yo.Z)
	raiz(j).CFrame = M.CFrame.lookAlong(raiz(j).Position, mira)
	M.avanzar(1.2)
end

-- ===== Un tronco, una columna, un poste y una lápida a tu espalda =====
for _, caso in { { "Tronco", "Arbol" }, { "Columna", "" }, { "Empalizada", "" }, { "Antorcha", "" } } do
	local yo, d, bloque, pieza
	for _, p in mapa:GetChildren() do
		if not yo and p:IsA("BasePart") and p.Name == caso[1] and math.abs(p.Position.X) < 200 and p.Position.Z < -90 and p.Position.Z > -470 then
			local que = lider(p)
			if que and string.find(que, "^" .. caso[2]) then
				yo, d = deEspaldas(p, 5)
				bloque, pieza = p, que
			end
		end
	end
	if not yo then revisar(`Hay dónde probar: {caso[1]}`, false) continue end
	parar(yo, d)
	if caso[1] == "Columna" then pieza = nil end -- se arma con varias
	local lejos = (camara() - raiz(j).Position).Magnitude
	revisar(`{caso[1]} a tu espalda: la cámara se queda en su lugar`, lejos > 12, string.format("a %.1f studs", lejos))
	local mas, _, n = velos(pieza, bloque)
	revisar("…y se aclara", n > 0 and mas > 0.6, `{mas}, {n} piezas`)
	revisar("…pero sigue chocando", bloque.CanCollide and visto(function() return bloque.CanCollide end) and bloque.Transparency == 0)
	parar(yo, -d)
	mas, _, n = velos(pieza, bloque)
	revisar("…y si lo tienes enfrente se ve completo", n > 0 and mas == 0, `{mas}, {n} piezas`)
end

-- ===== Un muro sí la acerca, y no se aclara =====
do
	local yo, d, bloque
	for _, p in mapa:GetChildren() do
		if not yo and p:IsA("BasePart") and p.CanCollide and p.Size.Y > 8 and lider(p) == "MuroA" then
			yo, d = deEspaldas(p, 6)
			bloque = p
		end
	end
	if yo then
		parar(yo, d)
		local lejos = (camara() - raiz(j).Position).Magnitude
		revisar("Un muro a tu espalda sí acerca la cámara", lejos < 9, string.format("a %.1f studs", lejos))
		local mas, _, n = velos("MuroA", bloque)
		revisar("…y no se vuelve transparente", n > 0 and mas == 0, `{mas}, {n} piezas`)
	else
		revisar("Hay dónde probar un muro", false)
	end
end

-- ===== Una planta entre la cámara y el enemigo al que le vas a pegar =====
do
	local planta, el, yo
	for _, m in R.Selva.Matas do
		if m.que == "HojaGigante" and not planta then
			local y = R.piso(m.x, m.z)
			for a = 0, 7 do
				local d = v3(math.cos(a * math.pi / 4), 0, math.sin(a * math.pi / 4))
				local uno, otro = v3(m.x, y, m.z) + d * 5, v3(m.x, y, m.z) - d * 4 + d:Cross(v3(0, 1, 0)) * 5
				if y >= 0 and libre(uno.X, uno.Z, y) and libre(otro.X, otro.Z, y) then planta, el, yo = m, uno, otro break end
			end
		end
	end
	local dibujo = nil
	for _, x in paisaje:GetChildren() do
		if x.Name == "HojaGigante" and plano(x.Position - v3(planta.x, 0, planta.z)).Magnitude < 2 then dibujo = x end
	end
	local m = nil
	for _, x in En.lista() do if x.tipo == "Saqueador" then m = m or x end end
	local antes = { m.pos, m.casa }
	local function pon(p)
		M.lanzarEn("servidor", function()
			m.pos, m.casa, m.objetivo = v3(p.X, m.pos.Y - R.piso(m.pos.X, m.pos.Z) + p.Y, p.Z), p, nil
			m.raiz.CFrame = M.CFrame.new(m.pos)
		end)
	end
	parar(yo, plano(el - yo).Unit)
	M.camaraDe[j] = function() -- del otro lado de la planta, mirando al enemigo
		local a = v3(el.X, el.Y + 3, el.Z)
		return M.CFrame.lookAt(a + (dibujo.Position - a).Unit * 12, a)
	end
	pon(el)
	M.avanzar(1.2)
	revisar("Una planta que te tapa al enemigo se aclara", dibujo ~= nil and velo(dibujo) > 0.6, dibujo and velo(dibujo))
	M.lanzarEn("servidor", function() m.pos, m.casa = antes[1], antes[2] m.raiz.CFrame = M.CFrame.new(m.pos) end)
	M.avanzar(3.5)
	revisar("…y si no hay enemigo, no hace falta", velo(dibujo) == 0, velo(dibujo))
	-- con ratón no hay flecha, pero también cuenta
	M.camaraDe[j] = nil
end

-- ===== Lo que la cámara tiene pegado, aunque no esté en medio =====
do
	local tronco, dibujo
	for _, p in mapa:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Tronco" and not tronco and lider(p) == "ArbolB" then tronco = p end
	end
	for _, x in paisaje:GetChildren() do if x.Name == "ArbolB" and plano(x.Position - tronco.Position).Magnitude < 4 then dibujo = x end end
	local t = tronco.Position
	local yo = v3(t.X + 14, R.piso(t.X + 14, t.Z + 4.5), t.Z + 4.5)
	teletransportar(j, yo.X, yo.Z)
	M.camaraDe[j] = function(c) return M.CFrame.lookAt(v3(t.X, R.piso(t.X, t.Z) + 7, t.Z + 4.5), v3(c.Position.X, R.piso(t.X, t.Z) + 7, t.Z + 4.5)) end
	M.avanzar(1.2)
	revisar("Un tronco a tres pasos de la cámara se aclara", velo(dibujo) > 0.6, velo(dibujo))
	M.camaraDe[j] = function(c) return M.CFrame.lookAt(v3(t.X, R.piso(t.X, t.Z) + 7, t.Z + 12), v3(c.Position.X, R.piso(t.X, t.Z) + 7, t.Z + 12)) end
	M.avanzar(1.2)
	revisar("…y a doce, no", velo(dibujo) == 0, velo(dibujo))
	M.camaraDe[j] = nil
end

-- ===== Un árbol cuenta dos veces: por su copa y por su tronco =====
do
	teletransportar(j, 0, 8)
	local arbol
	M.lanzarEn(j, function() -- uno de prueba, con su tamaño de verdad
		arbol = M.crear("Part")
		arbol.Anchored, arbol.CanCollide, arbol.Size, arbol.CFrame = true, false, v3(12, 27, 13), M.CFrame.new(0, 13.5, 16)
		arbol.Parent = paisaje
		local tronco = M.crear("Part")
		tronco.Anchored, tronco.Size, tronco.CFrame = true, v3(2.7, 20, 2.7), M.CFrame.new(0, 10, 16)
		local D = M.modulo("Players/Ana/PlayerScripts/Despeje")
		D.hojas("ArbolB", { arbol })
		revisar("La cámara pasa por alto su tronco", D.solido("ArbolB", { tronco }, { arbol })[tronco] == true)
	end)
	local function camaraEn(alto)
		M.camaraDe[j] = function() return M.CFrame.lookAt(v3(0, alto, 21), v3(0, alto - 2, 0)) end
		M.avanzar(1.2)
		return velo(arbol)
	end
	revisar("Con la cámara entre sus hojas se aclara", camaraEn(15) > 0.8, velo(arbol))
	local v = camaraEn(7)
	revisar("…y al bajar, cuando ya sólo estorba el tronco, sigue aclarado", v > 0.7 and v < 0.8, v)
	M.camaraDe[j] = function() return M.CFrame.lookAt(v3(-22, 8, 16), v3(-22, 6, 0)) end
	M.avanzar(1.2)
	revisar("…y al alejarse vuelve", velo(arbol) == 0, velo(arbol))
	M.camaraDe[j] = nil
	M.lanzarEn(j, function() arbol:Destroy() end)
end

-- ===== Una columna gruesa: detiene a la cámara, y sólo se aclara si la tiene pegada =====
do
	teletransportar(j, 0, 20)
	local dibujo
	M.lanzarEn(j, function()
		local D = M.modulo("Players/Ana/PlayerScripts/Despeje")
		local function par(que)
			local a, b = M.crear("Part"), M.crear("Part")
			for _, p in { a, b } do p.Anchored, p.Size, p.CFrame = true, v3(9, 30, 9), M.CFrame.new(40, 15, 20) end
			a.CanCollide = false
			a.Parent = paisaje
			return a, D.solido(que, { b }, { a })[b]
		end
		local pasa
		dibujo, pasa = par("Pilar")
		revisar("Una columna gruesa sí detiene a la cámara", pasa ~= true)
		local otro, suya = par("CasaB")
		revisar("…y una casa también", suya ~= true)
		otro.Name = "CasaDePrueba"
	end)
	local casa = nil
	for _, x in paisaje:GetChildren() do if x.Name == "CasaDePrueba" then casa = x end end
	local function camaraEn(x, z, mx, mz)
		M.camaraDe[j] = function() return M.CFrame.lookAt(v3(x, 8, z), v3(mx, 6, mz)) end
		M.avanzar(1.2)
		return velo(dibujo)
	end
	revisar("Pegada a la cámara, la columna se aclara", camaraEn(46, 20, 46, 0) > 0.6, velo(dibujo))
	revisar("…pero la casa no", velo(casa) == 0, velo(casa))
	teletransportar(j, 34, 20)
	revisar("…y a quince pasos se ve completa, aunque esté en medio", camaraEn(60, 20, 0, 20) == 0, velo(dibujo))
	-- con la cámara lejos de ti, como con los jefes, lo que le pasa a un lado se aclara desde antes
	teletransportar(j, 54.5, -2)
	revisar("Con la cámara alejada, lo que le queda a diez pasos también se aclara", camaraEn(54.5, 20, 54.5, 0) > 0.6, velo(dibujo))
	revisar("…pero la casa no, ni lo que le queda a catorce", velo(casa) == 0 and camaraEn(58.5, 20, 58.5, 0) == 0, `{velo(casa)} y {velo(dibujo)}`)
	M.camaraDe[j] = nil
	M.lanzarEn(j, function() dibujo:Destroy() casa:Destroy() end)
end

-- ===== En las salas de los jefes nada detiene a la cámara: lo suelto se aclara y el muro que le queda delante desaparece =====
do
	M.camaraDe[j] = nil
	M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
	local function busca(que, x0, x1, z0, z1, cual)
		local lista = {}
		for _, p in mapa:GetChildren() do
			local q = p:IsA("BasePart") and p.CanCollide and p.Size.Y > 8 and p.Position or nil
			if q and q.X > x0 and q.X < x1 and q.Z > z0 and q.Z < z1 and lider(p) == que then table.insert(lista, p) end
		end
		return lista[cual or 1]
	end
	local function piezasDe(que, p) -- lo que se ve en el lugar de ese bloque, con su nombre
		local l = {}
		for _, x in paisaje:GetDescendants() do
			if x:IsA("BasePart") and x.Name == que and plano(x.Position - p.Position).Magnitude < 9 then table.insert(l, x) end
		end
		return l
	end
	teletransportar(j, 1985, -560)
	M.avanzar(6)
	local col = busca("ColumnaF", 1930, 2070, -630, -490)
	if col then
		local d = plano(v3(2000, 0, -560) - col.Position).Unit
		parar(plano(col.Position) + d * 7, d)
		local lejos = (camara() - raiz(j).Position).Magnitude
		revisar("Con un jefe, una columna a tu espalda no acerca la cámara", lejos > 20, string.format("a %.1f studs", lejos))
		local suyas = piezasDe("ColumnaF", col)
		revisar("…y se aclara", #suyas > 0 and velo(suyas[1]) > 0.6, `{#suyas} piezas, {suyas[1] and velo(suyas[1])}`)
		revisar("…pero sigue chocando", col.CanCollide and col.Transparency == 0)
		if suyas[1] then
			local adentro = suyas[1].Position
			M.camaraDe[j] = function(r) return M.CFrame.lookAt(adentro, r.Position) end
			M.avanzar(1.2)
			revisar("Si la cámara se le mete adentro, ni se dibuja", velo(suyas[1]) == 1, velo(suyas[1]))
			M.camaraDe[j] = function(r) return M.CFrame.lookAt(adentro - d * 9 + v3(0, 3, 0), r.Position) end
			M.avanzar(1.2)
			revisar("…y desde atrás se ve apenas", velo(suyas[1]) > 0.6 and velo(suyas[1]) < 0.9, velo(suyas[1]))
			M.camaraDe[j] = nil
		end
	else
		revisar("Hay dónde probar una columna de la Fundición", false, tostring(col))
	end
	for _, caso in { { "ParedA", 1930, 2070, -630, -490, 1985, -560 }, { "CraterA", 1926, 2074, 486, 634, 2020, 560 }, { "MuroMarA", -2082, -1918, 478, 642, -2030, 560 } } do
		teletransportar(j, caso[6], caso[7])
		M.avanzar(6)
		local muro = busca(caso[1], caso[2], caso[3], caso[4], caso[5], 3)
		if not muro then revisar(`Hay dónde probar {caso[1]}`, false) continue end
		local suya
		for _, x in paisaje:GetDescendants() do
			if x:IsA("BasePart") and x.Name == caso[1] and (not suya or plano(x.Position - muro.Position).Magnitude < plano(suya.Position - muro.Position).Magnitude) then suya = x end
		end
		local adentro = plano(suya.CFrame.LookVector).Unit
		local p = plano(suya.Position) + adentro * 9
		parar(p, adentro)
		local lejos = (camara() - raiz(j).Position).Magnitude
		revisar(`{caso[1]} a tu espalda tampoco la acerca`, lejos > 20, string.format("a %.1f studs", lejos))
		revisar("…y deja de dibujarse", velo(suya) == 1, velo(suya))
		revisar("…pero sigue chocando", muro.CanCollide and muro.Transparency == 0)
		parar(p + adentro * 6, -adentro)
		revisar("…y al voltear, ahí está", velo(suya) == 0, velo(suya))
	end
	teletransportar(j, 0, -120)
	M.avanzar(2)
end

-- ===== Nada se aclara junto con algo que está lejos, y cada pieza tiene su propio nombre =====
do
	local peor, cual = 0, "nada"
	for _, x in Despeje.lista do
		local veces, base = {}, string.gsub(x.partes[1].Name, "_luz%d*$", "")
		for _, p in x.partes do veces[p.Name] = (veces[p.Name] or 0) + 1 end
		for _, p in if x.cajas then x.partes else {} do
			if veces[p.Name] == 1 and string.gsub(p.Name, "_luz%d*$", "") == base then continue end -- una sola pieza, por grande que sea
			local cerca = 1e9
			for _, c in x.cajas do
				local q = c.cf:PointToObjectSpace(p.Position)
				cerca = math.min(cerca, v3(math.max(0, math.abs(q.X) - c.medio.X), math.max(0, math.abs(q.Y) - c.medio.Y), math.max(0, math.abs(q.Z) - c.medio.Z)).Magnitude)
			end
			if cerca > peor then peor, cual = cerca, p.Name end
		end
	end
	revisar("Lo que se aclara junto está junto (un sarcófago no se lleva toda la pared)", #Despeje.lista > 500 and peor < 14, string.format("%d cosas; %s, a %.1f studs", #Despeje.lista, cual, peor))
	local dobles = visto(function() return M.modulo("Players/Ana/PlayerScripts/Paisaje").repetidas end)
	revisar("Ninguna pieza del mapa se llama igual que otra (saldrían encimadas)", #dobles == 0, table.concat(dobles, ", "))
end

-- ===== Un dibujo que arde entre tu cámara y tú no te esconde =====
do
	parar(v3(0, 0, 20), v3(0, 0, -1))
	local Vfx, estampa
	M.lanzarEn(j, function() Vfx = M.modulo("Players/Ana/PlayerScripts/Vfx") end)
	local ojo, yo = camara(), raiz(j).Position
	local function ponla(donde, op)
		M.lanzarEn(j, function() Vfx.dibujo("EstJadeVArde", donde, 9, 2, op) end)
		M.avanzar(0.6)
		local n, claro = 0, nil
		visto(function()
			for _, g in M.workspace.Motas:GetDescendants() do
				if g:IsA("BillboardGui") and g.Name == "Estampa" and g.Enabled and (g.Parent.Position - donde).Magnitude < 4 then
					n += 1
					claro = g:FindFirstChildOfClass("ImageLabel").ImageTransparency
				end
			end
		end)
		return n, claro
	end
	local medio = ojo + (yo - ojo) * 0.5
	local n, claro = ponla(medio, nil)
	revisar("Lo que arde entre tu cámara y tú se aclara", n > 0 and claro > 0.6, `{n}: {claro}`)
	M.avanzar(2)
	n, claro = ponla(yo + v3(0, 0, -9), nil)
	revisar("…enfrente de ti se ve completo", n > 0 and claro < 0.05, `{n}: {claro}`)
	M.avanzar(2)
	n, claro = ponla(medio + v3(9, 0, 0), nil)
	revisar("…y a un lado también", n > 0 and claro < 0.05, `{n}: {claro}`)
	M.avanzar(2)
	n, claro = ponla(yo + v3(0, 0, 1), nil)
	revisar("…y lo que te estalla encima también", n > 0 and claro < 0.05, `{n}: {claro}`)
end

-- ===== Un cristal gigante con la cámara adentro no tiñe la pantalla =====
do
	local cristal
	M.lanzarEn(j, function()
		local D = M.modulo("Players/Ana/PlayerScripts/Dibujo")
		cristal = D.parte(M.Enum.PartType.Block, v3(17, 20, 18), M.CFrame.new(camara()), M.Color3.new(1, 1, 1), M.Enum.Material.Neon, 0)
		cristal.Parent = D.carpeta
	end)
	M.avanzar(0.2)
	revisar("Lo que nace alrededor de la cámara no se dibuja", velo(cristal) == 1, velo(cristal))
	M.lanzarEn(j, function() cristal.CFrame = M.CFrame.new(camara() + v3(0, 0, 13)) end)
	M.avanzar(0.5)
	revisar("…y a cuatro pasos se ve a medias", velo(cristal) > 0.2 and velo(cristal) < 0.8, velo(cristal))
	M.lanzarEn(j, function() cristal:Destroy() end)
end

-- ===== Girar algo sobre sí mismo no lo hace más ancho =====
-- (así se quedaban sin aclarar uno de cada tres árboles grandes y el campanario de la selva)
do
	M.lanzarEn(j, function()
		local D = M.modulo("Players/Ana/PlayerScripts/Despeje")
		local function prueba(tamDibujo, tamPoste, giro)
			local cf = M.CFrame.new(40, 13.5, 20) * giro
			local dibujo, poste = M.crear("Part"), M.crear("Part")
			dibujo.Anchored, dibujo.CanCollide, dibujo.Size, dibujo.CFrame = true, false, tamDibujo, cf
			poste.Anchored, poste.Size, poste.CFrame = true, tamPoste, cf
			local pasa = D.solido("Prueba", { poste }, { dibujo })[poste] == true
			dibujo:Destroy()
			poste:Destroy()
			return pasa
		end
		local A = M.CFrame.Angles
		for _, g in { 0, 45, 110, 200 } do
			revisar(`Un árbol grande girado {g}° se aclara igual`, prueba(v3(23, 27, 24), v3(2.7, 20, 2.7), A(0, math.rad(g), 0)))
			revisar(`…y una columna de 7 de lado girada {g}°`, prueba(v3(7, 16, 7), v3(6.8, 16, 6.8), A(0, math.rad(g), 0)))
			revisar(`…y un muro de 20 girado {g}° sigue siendo un muro`, not prueba(v3(20, 12, 4), v3(20, 12, 4), A(0, math.rad(g), 0)))
		end
		revisar("Algo acostado cuenta por lo que ocupa, no por su alto", not prueba(v3(6, 20, 6), v3(6, 20, 6), A(math.rad(90), 0, 0)))
	end)
end

-- ===== Una llama pegada a la cámara no llena la pantalla =====
do
	local cerca, lejos, solo = nil, nil, 0 -- la antorcha del camino más cercana, y otra a la que nadie se arrima
	M.camaraDe[j] = nil
	for _, e in mapa:GetDescendants() do
		if e.ClassName == "ParticleEmitter" and e:HasTag("Llama") then
			solo += 1
			local p = e.Parent.WorldPosition
			if math.abs(p.X) < 14 and p.Z < -100 and p.Z > -400 then
				if not cerca then cerca = e elseif (p - cerca.Parent.WorldPosition).Magnitude > 60 then lejos = e end
			end
		end
	end
	revisar("Hay llamas en el camino", cerca ~= nil and lejos ~= nil and solo > 20, solo)
	local p = cerca.Parent.WorldPosition
	local function velada(e) return visto(function() return e.Transparency[1] end) end
	teletransportar(j, p.X, p.Z + 13) M.avanzar(1)
	local lado = cerca:GetAttribute("Lado")
	local function mide(parte) -- la cámara, a donde la llama ocupa esa parte del alto de la pantalla
		local d = lado / (parte * 2 * math.tan(math.rad(35)))
		M.camaraDe[j] = function() return M.CFrame.lookAt(p + v3(d, 0, 0.1), p) end
		M.avanzar(1.2)
		return velada(cerca), velada(lejos)
	end
	local a, b = mide(1)
	revisar("Con la cámara pegada, la llama casi no se ve; las demás siguen igual", a > 0.9 and b == 0, `{a} y {b}`)
	a = mide(0.62)
	revisar("…un poco más lejos se ve a medias", a > 0.3 and a < 0.7, a)
	a = mide(0.4)
	revisar("…y si no estorba, arde como siempre", a == 0, a)
	revisar("Sólo cambia en su pantalla", cerca.Transparency[1] == 0, cerca.Transparency[1])
	M.camaraDe[j] = nil
	M.avanzar(0.5)
end

-- ===== En el refugio y en la selva casi nada se aclara sin razón =====
for _, l in { { 0, 20, "la plaza" }, { 48, -146, "un campamento" }, { 0, 300, "el coliseo" } } do
	teletransportar(j, l[1], l[2])
	M.avanzar(1.5)
	local n = visto(function()
		local n = 0
		for _, x in paisaje:GetDescendants() do if x:IsA("BasePart") and x.LocalTransparencyModifier > 0 then n += 1 end end
		return n
	end)
	revisar(`Sin razón no se aclara nada ({l[3]})`, n <= 12, `{n} piezas`)
end
fin()
