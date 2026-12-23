--!nonstrict
-- Sólo para dibujar las opciones de mapa vistas desde arriba (no es parte del juego).
local Obra = require(script.Parent.Obra)
local pieza, adorno, cilindro, bola = Obra.pieza, Obra.adorno, Obra.cilindro, Obra.bola
local rgb, M = Color3.fromRGB, Enum.Material
local V, C = Vector3.new, CFrame.new
local azar = Random.new(11)
local Opcion = {}

local function tono(c, d) d = azar:NextNumber(-(d or 0.12), (d or 0.12) * 0.8) return if d < 0 then Obra.oscuro(c, -d) else Obra.claro(c, d) end
local function piso(x0, x1, z0, z1, color, material, y) return pieza("Suelo", V(x1 - x0, 4, z1 - z0), C((x0 + x1) / 2, (y or 0) - 2, (z0 + z1) / 2), color, material) end
local function mancha(x, z, d, color, y, material) return adorno(cilindro("Mancha", d, 0.3, C(x, (y or 0.1) - 0.15, z), color, material or M.Grass)) end
-- Acantilado de un punto a otro; `huecos` = { posición a lo largo, ancho } que se dejan libres.
local function risco(x0, z0, x1, z1, color, huecos, grueso)
	local a, b = V(x0, 0, z0), V(x1, 0, z1)
	local largo = (b - a).Magnitude
	local n = math.max(1, math.floor(largo / 38 + 0.5))
	for i = 1, n do
		local s = (i - 0.5) / n * largo
		local libre = true
		for _, h in huecos or {} do if math.abs(s - h[1]) < (h[2] + largo / n) / 2 - 2 then libre = false end end
		if libre then
			local p = a:Lerp(b, s / largo)
			local alto = azar:NextNumber(44, 72)
			pieza("Acantilado", V((grueso or 28) + azar:NextNumber(-3, 5), alto, largo / n + 5), CFrame.lookAt(p + V(0, alto / 2 - 2, 0), b + V(0, alto / 2 - 2, 0)), tono(color, 0.14), M.Rock)
		end
	end
end
local function camino(puntos, ancho, color, y)
	for i = 1, #puntos - 1 do
		local a, b = V(puntos[i][1], (y or 0.2) - 0.25, puntos[i][2]), V(puntos[i + 1][1], (y or 0.2) - 0.25, puntos[i + 1][2])
		pieza("Camino", V(ancho, 0.5, (b - a).Magnitude + ancho * 0.5), CFrame.lookAt(a:Lerp(b, 0.5), b), color, M.Cobblestone)
	end
end
-- Puerta entre dos secciones: dos torres con su luz y el piso del color de adonde llevas.
local function puerta(x, z, giro, color)
	local cf = C(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	for _, s in { -1, 1 } do
		pieza("Puerta", V(13, 34, 20), cf * C(s * 22, 17, 0), rgb(196, 186, 166), M.Limestone)
		pieza("Puerta", V(17, 5, 24), cf * C(s * 22, 36, 0), rgb(150, 140, 124), M.Slate)
		adorno(pieza("Foco", V(9, 9, 9), cf * C(s * 22, 43, 0) * CFrame.Angles(0, 0.78, 0), color, M.Neon))
	end
	adorno(pieza("Umbral", V(30, 0.4, 40), cf * C(0, 0.35, 0), color, M.Neon))
end
-- Piedra de viaje: un aro de luz en el suelo con un obelisco en medio.
local function viaje(x, z, color)
	Obra.aroSuelo(V(x, 0, z), 26, 3, 0.5, color, rgb(60, 58, 74), M.Slate)
	pieza("Viaje", V(6, 16, 6), C(x, 8, z) * CFrame.Angles(0, 0.78, 0), rgb(90, 90, 112), M.Slate)
	adorno(pieza("Viaje", V(5, 5, 5), C(x, 19, z) * CFrame.Angles(0, 0.78, 0), color, M.Neon))
end
-- Reparte `n` cosas en un rectángulo sin encimarlas ni taparles el paso a los caminos.
local ocupado = {}
local function libre(x, z, r)
	for _, o in ocupado do if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < (o[3] + r) ^ 2 then return false end end
	return true
end
local function aparta(x, z, r) table.insert(ocupado, { x, z, r }) end
local function apartaCamino(puntos, r)
	for i = 1, #puntos - 1 do
		local a, b = V(puntos[i][1], 0, puntos[i][2]), V(puntos[i + 1][1], 0, puntos[i + 1][2])
		for s = 0, (b - a).Magnitude, r do local p = a:Lerp(b, s / (b - a).Magnitude) aparta(p.X, p.Z, r) end
	end
end
local function reparte(n, x0, x1, z0, z1, r, f)
	local puestas = 0
	for _ = 1, n * 30 do
		if puestas >= n then break end
		local x, z = azar:NextNumber(x0 + r, x1 - r), azar:NextNumber(z0 + r, z1 - r)
		if libre(x, z, r) then aparta(x, z, r) puestas += 1 f(x, z, puestas) end
	end
end
-- ===== Cosas de cada lugar =====
local VERDE, VERDE2 = rgb(76, 120, 56), rgb(110, 158, 70)
local function arbol(x, z, k)
	k = (k or 1) * azar:NextNumber(0.85, 1.25)
	cilindro("Tronco", 3 * k, 16, C(x, 8, z), rgb(92, 70, 50), M.Wood)
	for i = 1, 4 do
		local d = azar:NextNumber(12, 18) * k
		adorno(bola("Copa", d, V(x + azar:NextNumber(-7, 7) * k, 17 + i * 1.6, z + azar:NextNumber(-7, 7) * k), tono(if i % 2 == 0 then VERDE2 else VERDE), M.Grass))
	end
end
local function palma(x, z)
	cilindro("Tronco", 2.4, 20, C(x, 10, z), rgb(132, 100, 66), M.Wood)
	for i = 0, 6 do adorno(pieza("Hoja", V(3.4, 0.6, 15), C(x, 20, z) * CFrame.Angles(0, i * 0.9, 0) * C(0, 0, -7.5) * CFrame.Angles(-0.25, 0, 0), tono(rgb(92, 156, 66)), M.Grass)) end
end
local function duna(x, z)
	local d, giro = azar:NextNumber(40, 66), azar:NextNumber(-0.3, 0.3)
	for i = 0, 1 do -- media luna: su cresta con sol y su lado en sombra
		local cf = C(x + i * 4, 0, z + i * 5) * CFrame.Angles(0, giro, 0)
		for k = -4, 4 do
			local a = k * 0.27
			local p = cf * C(math.sin(a) * d, 0, -math.cos(a) * d * 0.55 + d * 0.4) * CFrame.Angles(0, -a, 0)
			adorno(pieza("Duna", V(d * 0.3, 1.2 - i * 0.4, (9 - math.abs(k) * 1.9) * (1 - i * 0.2)), p, if i == 0 then rgb(198, 160, 98) else rgb(246, 220, 160), M.Sand))
		end
	end
end
local function obelisco(x, z)
	pieza("Base", V(9, 3, 9), C(x, 1.5, z), rgb(206, 170, 112), M.Sandstone)
	pieza("Obelisco", V(5.4, 28, 5.4), C(x, 16, z), rgb(224, 190, 130), M.Sandstone)
	adorno(pieza("Punta", V(5, 5, 5), C(x, 31, z) * CFrame.Angles(0, 0.78, 0), rgb(255, 200, 80), M.Neon))
end
local function piramide(x, z, k)
	for i = 0, 4 do pieza("Piramide", V(k - i * k * 0.19, k * 0.13, k - i * k * 0.19), C(x, k * 0.065 + i * k * 0.13, z), tono(rgb(228, 190, 126), 0.06), M.Sandstone) end
	adorno(pieza("Punta", V(k * 0.14, k * 0.12, k * 0.14), C(x, k * 0.7, z), rgb(255, 205, 90), M.Neon))
end
local function oasis(x, z)
	mancha(x, z, 62, rgb(136, 168, 82), 0.12)
	mancha(x, z, 46, rgb(56, 176, 196), 0.24, M.Glass)
	for i = 0, 5 do palma(x + math.cos(i * 1.05) * 27, z + math.sin(i * 1.05) * 27) end
end
local function roca(x, z, color, k)
	k = k or 1
	pieza("Roca", V(12, 11, 9) * k, C(x, 3 * k, z) * CFrame.Angles(0.3, azar:NextNumber(0, 6), 0.2), tono(color), M.Rock)
	pieza("Roca", V(7, 6, 7) * k, C(x + 8 * k, 1.6 * k, z + 4 * k) * CFrame.Angles(0.2, azar:NextNumber(0, 6), 0.4), tono(color), M.Rock)
end
local function lava(puntos, ancho)
	local lista = {}
	for _, p in puntos do table.insert(lista, V(p[1], 0, p[2])) end
	local c = Obra.curva(lista, 5)
	for i = 1, #c - 1 do
		local a, b = c[i], c[i + 1]
		adorno(pieza("Orilla", V(ancho + 7, 0.3, (b - a).Magnitude + 8), CFrame.lookAt(a:Lerp(b, 0.5) + V(0, 0.02 + i % 2 * 0.05, 0), b + V(0, 0.02 + i % 2 * 0.05, 0)), rgb(44, 32, 36), M.Basalt))
		adorno(pieza("Rio", V(ancho, 0.3, (b - a).Magnitude + 5), CFrame.lookAt(a:Lerp(b, 0.5) + V(0, 0.2 + i % 2 * 0.05, 0), b + V(0, 0.2 + i % 2 * 0.05, 0)), rgb(255, 110, 28), M.Neon))
		adorno(pieza("Rio", V(ancho * 0.4, 0.3, (b - a).Magnitude + 3), CFrame.lookAt(a:Lerp(b, 0.5) + V(0, 0.32 + i % 2 * 0.05, 0), b + V(0, 0.32 + i % 2 * 0.05, 0)), rgb(255, 196, 70), M.Neon))
	end
end
local function crater(x, z, d)
	cilindro("Crater", d, 9, C(x, 4.5, z), rgb(58, 46, 50), M.Basalt)
	cilindro("Crater", d * 0.78, 9, C(x, 7, z), rgb(76, 56, 56), M.Basalt)
	adorno(cilindro("Lava", d * 0.52, 0.6, C(x, 11.7, z), rgb(255, 120, 34), M.Neon))
	adorno(cilindro("Lava", d * 0.3, 0.6, C(x, 12, z), rgb(255, 208, 90), M.Neon))
end
local function arbolSeco(x, z)
	cilindro("Tronco", 2.6, 16, C(x, 8, z), rgb(38, 28, 30), M.Wood)
	for i = 0, 3 do Obra.barra("Rama", V(x, 12, z), V(x + math.cos(i * 1.57 + x) * 9, 19, z + math.sin(i * 1.57 + x) * 9), 1.4, rgb(38, 28, 30), M.Wood) end
end
local function isla(x, z, d, conPalma)
	mancha(x, z, d * 1.32, rgb(78, 184, 184), 0.12, M.Slate)
	cilindro("Isla", d, 3, C(x, 0.2, z), tono(rgb(214, 190, 134), 0.04), M.Sand)
	if d > 44 then mancha(x + 2, z - 1, d * 0.62, rgb(118, 176, 84), 1.9) end
	if conPalma then for i = 1, math.floor(d / 20) do palma(x + math.cos(i * 2.2) * d * 0.26, z + math.sin(i * 2.2) * d * 0.26) end end
end
local function coral(x, z)
	local c = ({ rgb(255, 112, 128), rgb(255, 158, 84), rgb(236, 120, 214) })[azar:NextInteger(1, 3)]
	for i = 0, 4 do Obra.barra("Coral", V(x, 0, z), V(x + math.cos(i * 1.26) * 8, 9, z + math.sin(i * 1.26) * 8), 3, tono(c, 0.08), M.SmoothPlastic) end
end
local function barco(x, z, giro)
	local cf = C(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0) * CFrame.Angles(0, 0, 0.16)
	pieza("Barco", V(18, 9, 46), cf * C(0, 3, 0), rgb(116, 78, 50), M.Wood)
	pieza("Barco", V(15, 0.6, 43), cf * C(0, 7.6, 0), rgb(168, 120, 76), M.WoodPlanks)
	Obra.cuna("Barco", V(18, 9, 14), cf * C(0, 3, -30), rgb(104, 70, 46), M.Wood)
	pieza("Barco", V(18, 8, 11), cf * C(0, 10, 18), rgb(128, 88, 56), M.Wood)
	Obra.barra("Mastil", (cf * C(0, 6, -4)).Position, (cf * C(0, 34, -4)).Position, 2, rgb(90, 62, 42), M.Wood)
	adorno(pieza("Vela", V(26, 1, 9), cf * C(0, 30, -4), rgb(238, 230, 212), M.Fabric))
end
local function ruina(x, z)
	local n = azar:NextInteger(1, 3)
	for i = 1, n do
		local a = i * 2.1
		pieza("Base", V(8, 2, 8), C(x + math.cos(a) * 9, 1, z + math.sin(a) * 9), tono(rgb(168, 158, 136)), M.Slate)
		cilindro("Columna", 5, 16, C(x + math.cos(a) * 9, 9, z + math.sin(a) * 9), tono(rgb(186, 176, 152)), M.Limestone)
	end
	if n > 1 then pieza("Muro", V(22, 9, 4), C(x, 4.5, z - 14) * CFrame.Angles(0, azar:NextNumber(-0.8, 0.8), 0), tono(rgb(150, 142, 122)), M.Cobblestone) end
end
local function cofre(x, z, color)
	pieza("Cofre", V(11, 7, 8), C(x, 3.5, z), color, M.Wood)
	adorno(pieza("Cofre", V(3, 7.6, 8.6), C(x, 3.6, z), rgb(255, 215, 90), M.Neon))
end

-- ===== Poner a los jefes =====
local REALES = { guardian = "EscenarioTemplo", faraon = "EscenarioTumba", guerra = "EscenarioGuerra" }
local COLOR = { gorgona = rgb(120, 220, 110), tiempo = rgb(70, 220, 210), fenix = rgb(70, 130, 255), leviatan = rgb(60, 200, 220), viento = rgb(190, 230, 255), cazador = rgb(255, 210, 90) }
local function jefe(clave, x, z, giro, mapa)
	local cf = C(x, 0, z) * CFrame.Angles(0, math.rad(giro), 0)
	aparta(x, z, 120)
	local f = Instance.new("Folder")
	f.Name = "Jefe_" .. clave
	f.Parent = mapa
	Obra.en(f)
	if REALES[clave] then
		require(script.Parent[REALES[clave]]).construir(cf)
	else
		local m = script.Parent:FindFirstChild("Idea_" .. clave)
		local ok = m ~= nil
		if m then require(m).construir(cf) else
			cilindro("Arena", 156, 2, cf * C(0, -0.8, 0), COLOR[clave], M.Slate)
			cilindro("Arena", 90, 2, cf * C(0, -0.6, 0), Obra.oscuro(COLOR[clave], 0.5), M.Slate)
		end
	end
	Obra.en(mapa)
	return f
end

function Opcion.armar(cual, geo, mundo)
	local mapa = mundo
	local escena = Instance.new("Folder")
	escena.Name = "Escena"
	escena.Parent = mundo
	Obra.en(escena)
	local fuera = {}
	local function zonaVieja(cx, cz, giro) -- lo que ocupaba un jefe que se cambia de lugar
		local b = C(cx, 0, cz) * CFrame.Angles(0, math.rad(giro), 0)
		for _, p in mapa:GetChildren() do
			if p:IsA("BasePart") and p.Size.Magnitude < 390 then
				local q = b:PointToObjectSpace(p.Position)
				if math.abs(q.X) < 135 and q.Z > -240 and q.Z < 122 and p.Name ~= "Suelo" and p.Name ~= "Camino" and not string.find(p.Name, "Cofre") then fuera[p] = true end
			end
		end
	end
	zonaVieja(-306, -260, 90)
	zonaVieja(306, -260, -90)
	if cual == "B" then zonaVieja(0, -560, 0) end
	for _, p in mapa:GetChildren() do
		if p:IsA("BasePart") then
			local q = p.Position
			if p.Name == "Limite" then fuera[p] = true end
			if p.Name == "Suelo" and p.Size.X < 60 and math.abs(q.X) > 200 then fuera[p] = true end
			if p.Name == "Suelo" and math.abs(q.X) > 220 then fuera[p] = true end
			if p.Name == "Acantilado" and (math.abs(q.X) > 205 or q.Z < -600) then fuera[p] = true end
			if p.Name == "Acantilado" and cual == "A" and q.Z < -600 then fuera[p] = nil end
			if q.X < -198 and q.Z < -100 and q.Z > -480 and p.Size.Magnitude < 200 and p.Name ~= "Suelo" then fuera[p] = true end
			if q.X > 198 and q.Z < -100 and q.Z > -480 and p.Size.Magnitude < 200 and p.Name ~= "Suelo" then fuera[p] = true end
			if cual == "B" and q.Z < -478 and p.Name ~= "Suelo" and p.Size.Magnitude < 390 then fuera[p] = true end
		end
	end
	for p in fuera do p:Destroy() end
	local TIERRA, ARENA, BASALTO = rgb(142, 138, 88), rgb(232, 200, 134), rgb(92, 74, 78)
	local PIEDRA, CAMINO = rgb(120, 112, 98), rgb(205, 182, 135)
	if cual == "A" then
		-- selva: lo que ya existe, con más árboles
		apartaCamino({ { 0, -80 }, { 0, -480 } }, 16) apartaCamino({ { -200, -260 }, { 200, -260 } }, 16)
		for _, m in { { -120, -160, 90 }, { 110, -190, 110 }, { -90, -380, 130 }, { 120, -400, 100 }, { 40, -320, 80 }, { -150, -300, 70 } } do mancha(m[1], m[2], m[3], tono(rgb(112, 146, 72), 0.08), 0.06 + azar:NextNumber(0, 0.03)) end
		reparte(26, -200, 200, -480, -100, 14, function(x, z) arbol(x, z) end)
		risco(-214, -480, -214, -100, rgb(92, 104, 82), { { 220, 60 } })
		risco(214, -480, 214, -100, rgb(92, 104, 82), { { 220, 40 } })
		-- refugio: sus dos puertas de los lados
		risco(-214, -100, -214, 470, PIEDRA, { { 130, 40 } })
		risco(214, -100, 214, 470, PIEDRA, { { 130, 40 } })
		camino({ { -200, 30 }, { -90, 30 } }, 18, CAMINO, 0.14) camino({ { 90, 30 }, { 200, 30 } }, 18, CAMINO, 0.14)
		-- desierto
		piso(-592, -218, -142, 292, ARENA, M.Sand, -0.02)
		apartaCamino({ { -215, 30 }, { -580, -35 } }, 22) apartaCamino({ { -215, 30 }, { -590, 190 } }, 22)
		camino({ { -226, 30 }, { -330, 30 }, { -580, -35 } }, 18, rgb(214, 178, 116), 0.2) camino({ { -330, 30 }, { -590, 190 } }, 18, rgb(214, 178, 116), 0.26)
		oasis(-330, 190) aparta(-330, 190, 46)
		piramide(-460, 210, 60) aparta(-460, 210, 46) piramide(-505, 245, 34) aparta(-505, 245, 26)
		piramide(-300, -70, 44) aparta(-300, -70, 34)
		reparte(6, -580, -230, -130, 280, 24, duna) reparte(7, -580, -230, -130, 280, 12, obelisco) reparte(9, -580, -230, -130, 280, 12, function(x, z) roca(x, z, rgb(206, 160, 104)) end) reparte(7, -580, -230, -130, 280, 12, palma)
		risco(-590, 288, -224, 288, rgb(190, 146, 92)) risco(-590, -138, -224, -138, rgb(190, 146, 92))
		risco(-590, -138, -590, 288, rgb(190, 146, 92), { { 103, 190 }, { 330, 190 } })
		-- volcán
		piso(218, 592, -142, 292, BASALTO, M.Basalt, -0.02)
		apartaCamino({ { 215, 30 }, { 580, -35 } }, 22) apartaCamino({ { 215, 30 }, { 590, 190 } }, 22)
		camino({ { 226, 30 }, { 330, 30 }, { 580, -35 } }, 18, rgb(150, 126, 118), 0.56) camino({ { 330, 30 }, { 590, 190 } }, 18, rgb(150, 126, 118), 0.62)
		lava({ { 250, 276 }, { 300, 210 }, { 380, 170 }, { 420, 110 }, { 520, 60 }, { 470, 10 }, { 400, -60 }, { 330, -120 } }, 13)
		crater(330, 130, 74) aparta(330, 130, 50) crater(500, 225, 60) aparta(500, 225, 40)
		reparte(16, 230, 580, -130, 280, 14, function(x, z) roca(x, z, rgb(70, 54, 58), 1.2) end) reparte(12, 230, 580, -130, 280, 11, arbolSeco)
		risco(224, 288, 590, 288, rgb(66, 50, 56)) risco(590, -138, 590, 288, rgb(66, 50, 56), { { 103, 190 }, { 330, 190 } })
		risco(224, -150, 590, -150, rgb(74, 66, 78), { { 181, 40 } }, 34)
		-- mar
		local agua = piso(218, 592, -572, -164, rgb(38, 158, 178), M.Glass, -0.3)
		agua.Transparency = 0
		apartaCamino({ { 215, -260 }, { 330, -330 }, { 405, -572 } }, 22) apartaCamino({ { 330, -330 }, { 608, -365 } }, 22)
		for _, i in { { 268, -262, 70 }, { 345, -335, 86 }, { 372, -440, 66 }, { 404, -530, 78 }, { 455, -350, 62 }, { 548, -362, 74 }, { 405, -205, 66 }, { 270, -470, 56 }, { 520, -500, 60 }, { 505, -225, 52 } } do isla(i[1], i[2], i[3], true) aparta(i[1], i[2], i[3] * 0.62) end
		camino({ { 215, -260 }, { 345, -335 }, { 372, -440 }, { 404, -540 } }, 13, rgb(170, 122, 78), 2.6) camino({ { 345, -335 }, { 455, -350 }, { 590, -365 } }, 13, rgb(170, 122, 78), 2.7) camino({ { 405, -160 }, { 405, -205 }, { 345, -335 } }, 13, rgb(170, 122, 78), 2.8)
		barco(300, -400, 34) aparta(300, -400, 30) barco(520, -440, -60) aparta(520, -440, 30)
		reparte(12, 230, 580, -560, -170, 11, coral) reparte(9, 230, 580, -560, -170, 14, ruina)
		risco(224, -568, 590, -568, rgb(120, 150, 150), { { 181, 190 } }) risco(590, -568, 590, -164, rgb(120, 150, 150), { { 203, 190 } }) risco(224, -568, 224, -490, rgb(120, 150, 150))
		puerta(-215, 30, 90, rgb(255, 190, 80)) puerta(215, 30, 90, rgb(255, 104, 50)) puerta(215, -260, 90, rgb(60, 220, 230)) puerta(405, -150, 0, rgb(255, 104, 50)) puerta(0, -92, 0, rgb(120, 220, 110)) puerta(0, 128, 0, rgb(255, 60, 60))
		viaje(-40, -130, rgb(120, 230, 255)) viaje(-262, 66, rgb(120, 230, 255)) viaje(262, 66, rgb(120, 230, 255)) viaje(262, -236, rgb(120, 230, 255)) viaje(38, 58, rgb(120, 230, 255))
	else
		-- una sola tierra abierta
		pieza("Suelo", V(840, 4, 960), C(0, -2.12, -330), TIERRA, M.Grass)
		for i, puntos in {
			{ { 0, -470 }, { 0, -800 } }, { { -90, 0 }, { -420, -60 } }, { { 90, 0 }, { 420, -60 } }, { { -190, -260 }, { -420, -300 } }, { { 190, -260 }, { 420, -300 } },
			{ { 0, -470 }, { 160, -540 }, { 420, -560 } }, { { 0, -610 }, { -170, -690 }, { -240, -800 } }, { { 0, -610 }, { 170, -690 }, { 240, -800 } },
		} do
			camino(puntos, 18, CAMINO, 0.2 + i * 0.05)
			apartaCamino(puntos, 18)
		end
		apartaCamino({ { 0, -80 }, { 0, -470 } }, 16) apartaCamino({ { -200, -260 }, { 200, -260 } }, 16)
		-- los temas se mezclan sin pared de por medio
		local capa = 0
		local function mezcla(x, z, d, c, m)
			for i = 0, 15 do
				local r = d * math.sqrt(azar:NextNumber()) * 0.62
				capa += 1
				local px, pz, pd, color = x + math.cos(i * 2.4) * r, z + math.sin(i * 2.4) * r, d * azar:NextNumber(0.3, 0.55), tono(c, 0.05)
				local libre = true -- sin tapar el piso de ningún jefe
				for _, q in geo.jefes do if math.sqrt((px - q[1]) ^ 2 + (pz - q[2]) ^ 2) < 80 + pd / 2 then libre = false end end
				if libre then mancha(px, pz, pd, color, 0.01 + capa * 0.0012, m) end
			end
		end
		mezcla(-330, -60, 210, ARENA, M.Sand) mezcla(-330, -300, 230, ARENA, M.Sand) mezcla(330, -60, 210, BASALTO, M.Basalt) mezcla(330, -300, 230, BASALTO, M.Basalt)
		mezcla(330, -580, 200, rgb(196, 214, 196), M.Grass) mezcla(240, -720, 190, rgb(58, 164, 176), M.SmoothPlastic) mezcla(-240, -700, 230, rgb(98, 140, 72), M.Grass) mezcla(0, -640, 220, rgb(98, 140, 72), M.Grass)
		reparte(34, -420, 420, -800, -90, 15, function(x, z) if z < -430 or math.abs(x) < 190 then arbol(x, z) end end)
		reparte(22, -420, 420, -800, -480, 15, ruina)
		reparte(6, -420, -220, -400, 60, 12, palma) reparte(6, -420, -220, -400, 60, 12, obelisco) reparte(8, 220, 420, -400, 60, 12, arbolSeco) reparte(9, 220, 420, -400, 60, 14, function(x, z) roca(x, z, rgb(70, 54, 58), 1.2) end)
		reparte(8, 150, 420, -790, -620, 11, coral)
		reparte(12, -420, 420, -800, -500, 10, function(x, z, i) cofre(x, z, if i % 4 == 0 then rgb(70, 140, 255) else rgb(150, 92, 50)) end)
		risco(-434, -806, -434, 150, PIEDRA, { { 746, 190 }, { 506, 190 } }) risco(434, -806, 434, 150, PIEDRA, { { 746, 190 }, { 506, 190 }, { 246, 190 } })
		risco(-434, -812, 434, -812, PIEDRA, { { 434, 180 }, { 194, 190 }, { 674, 190 } })
		risco(-434, 152, -206, 152, PIEDRA) risco(206, 152, 434, 152, PIEDRA) risco(-214, 152, -214, 470, PIEDRA) risco(214, 152, 214, 470, PIEDRA)
	end
	for k, q in geo.jefes do
		if cual == "B" or k ~= "guardian" then jefe(k, q[1], q[2], q[3], mundo) end -- en la A el templo se queda donde está
		Obra.en(escena)
	end
end
return Opcion
