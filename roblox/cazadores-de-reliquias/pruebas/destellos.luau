-- Más de tres destellos en un segundo le pueden hacer daño a quien es sensible a la luz: los que cambian la pantalla entera (el cuadro de
-- tinta y el pantallazo) salen, entre los dos, cuando mucho una vez por segundo, y ninguno tapa la pelea. Y un dibujo o un resplandor que
-- queda pegado a la cámara, aunque su centro ande lejos, no la llena; ni el gigante de tu ataque más fuerte, si la cámara queda dentro de él.
vestir("JefePiedra")
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
teletransportar(j, 118, 110)
mirar(j, v3(118, 3, 60))
M.avanzar(2)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local Cine, Vfx, Imagenes
M.lanzarEn(j, function()
	Cine, Vfx = M.modulo("Players/Ana/PlayerScripts/Cine"), M.modulo("Players/Ana/PlayerScripts/Vfx")
	Imagenes = M.modulo("ReplicatedStorage/Compartido/Imagenes")
end)
local function suyo(x, k) -- como lo ve Ana
	local v
	M.lanzarEn(j, function() v = x[k] end)
	return v
end

-- ===== De toda la pantalla =====
local tinta, velo
for _, x in M.servicios.Lighting:GetChildren() do if x.Name == "Golpe" then tinta = x end end
for _, x in j.PlayerGui.Cine:GetChildren() do if x.ClassName == "Frame" and x.ZIndex == 9 then velo = x end end
revisar("Están el filtro y el velo", tinta ~= nil and velo ~= nil)
-- Pide los dos en cada cuadro durante `t` segundos: cuántos salieron en el peor segundo, y qué tanto llegó a tapar el velo.
local function pide(t, de)
	local salidas, antes, tapa, cuales = {}, { false, false }, 0, {}
	local hasta = M.tiempo() + t
	while M.tiempo() < hasta do
		local aqui = raiz(j).Position
		M.lanzarEn(j, function() -- un rato gana el que pide primero uno, y otro rato el otro
			if M.tiempo() % 4 < 2 then Cine.impacto(aqui, M.Color3.new(1, 0.5, 0.2), de) end
			Cine.fogonazo(M.Color3.new(1, 1, 1), 0.2, de, aqui)
			Cine.impacto(aqui, M.Color3.new(1, 0.5, 0.2), de)
		end)
		local v = 1 - suyo(velo, "BackgroundTransparency")
		tapa = math.max(tapa, v)
		local hay = { suyo(tinta, "Saturation") < -0.9, v > 0.02 }
		for i = 1, 2 do
			if hay[i] and not antes[i] then table.insert(salidas, M.tiempo()) cuales[i] = true end
			antes[i] = hay[i]
		end
		M.avanzar(1 / 30)
	end
	M.avanzar(2.5)
	local peor = 0
	for i, a in salidas do
		local n = 0
		for k = i, #salidas do n += if salidas[k] - a < 0.95 then 1 else 0 end
		peor = math.max(peor, n)
	end
	return peor, #salidas, tapa, cuales[1] and cuales[2]
end
local peor, cuantos, tapa, ambos = pide(8)
revisar("Aunque se pidan sin parar, sale uno por segundo entre los dos", ambos and peor == 1 and cuantos >= 6 and cuantos <= 9, `{peor} en el peor segundo, {cuantos} en 8 s`)
revisar("El velo siempre deja ver la pelea", tapa <= 0.5, string.format("tapa hasta %.2f", tapa))
peor, cuantos, tapa = pide(6, { ajena = true, radio = 30 })
revisar("Los de otro salen menos y casi no se notan", peor == 1 and cuantos >= 2 and cuantos <= 4 and tapa <= 0.2, string.format("%d en 6 s, tapa %.2f", cuantos, tapa))
j:SetAttribute("AjusteDestellos", false)
peor, cuantos, tapa = pide(4)
revisar("Con «Destellos fuertes» apagado no hay cuadro de tinta y el velo apenas se ve", tapa <= 0.21 and suyo(tinta, "Saturation") == 0, string.format("tapa %.2f", tapa))
j:SetAttribute("AjusteDestellos", true)
M.lanzarEn(j, function() Cine.corte(0.5) end)
revisar("Sólo el corte de una escena cubre todo", suyo(velo, "BackgroundTransparency") == 0)
M.avanzar(1.5)

-- ===== Pegado a la cámara =====
local azar = 7
local function al(a, b) azar = (azar * 171 + 11213) % 53125 return a + (b - a) * azar / 53125 end
local QUE = "EstChicosEstalla"
local ojo
M.lanzarEn(j, function() ojo = M.workspace.CurrentCamera.CFrame end)
revisar("El dibujo de prueba ya llegó", Imagenes.de(QUE) ~= nil)
local function prendidos() -- los letreros de Ana que se ven: { pieza, lo que mide }
	local t = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, p in f:GetChildren() do
				local g = p:FindFirstChild("Estampa")
				if g and g.ClassName == "BillboardGui" and g.Enabled then table.insert(t, { p, g.Size.X.Scale }) end
			end
		end
	end
	return t
end
local function hondo(p) return (p - ojo.Position):Dot(ojo.LookVector) end
local pasan, vistos, cual = 0, 0, ""
for _ = 1, 60 do
	-- a los lados, arriba y abajo de la cámara, casi en su mismo plano: es donde llenaba la pantalla
	local p = ojo.Position + ojo.RightVector * al(-16, 16) + ojo.UpVector * al(-16, 16) + ojo.LookVector * al(-3, 5)
	M.lanzarEn(j, function() Vfx.dibujo(QUE, p, 30, 0.12, { cabe = 1.6 }) end)
	M.avanzar(1 / 30)
	for _, x in prendidos() do
		vistos += 1
		local h = hondo(x[1].Position)
		if x[2] > math.max(0, h) * 1.6 + 0.05 then
			pasan += 1
			cual = string.format("mide %.1f a %.1f studs", x[2], h)
		end
	end
	M.avanzar(0.2)
end
revisar("Ningún dibujo pegado a la cámara la llena", vistos > 20 and pasan == 0, `{vistos} vistos, {pasan} de más {cual}`)
pasan, vistos, cual = 0, 0, ""
for _ = 1, 40 do
	local p = ojo.Position + ojo.RightVector * al(-12, 12) + ojo.UpVector * al(-12, 12) + ojo.LookVector * al(0.2, 5)
	M.lanzarEn(j, function() Vfx.halo(p, 20, M.Color3.new(1, 1, 1), 0.2) end)
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Motas" and f.d.lado == j then
			for _, q in f:GetChildren() do
				local x = q:FindFirstChildOfClass("ParticleEmitter")
				if x and M.imagenes[x.Texture] == "FxHalo" and (q.Position - p).Magnitude < 0.1 then
					vistos += 1
					local mide = 0
					for _, v in x.Size[1] do mide = math.max(mide, v[2]) end
					if mide > hondo(p) + 0.5 then
						pasan += 1
						cual = string.format("mide %.1f a %.1f studs", mide, hondo(p))
					end
				end
			end
		end
	end
	M.avanzar(0.5)
end
revisar("Ningún resplandor pegado a la cámara la llena", vistos > 20 and pasan == 0, `{vistos} vistos, {pasan} de más {cual}`)
-- y donde se pelea nada cambió: del tamaño que se pide, aunque el estallido se adelante hacia la cámara
for _, x in { { 25, 20, 1 }, { 30, 28, 10 } } do
	M.lanzarEn(j, function() Vfx.dibujo(QUE, ojo.Position + ojo.LookVector * x[1], x[2], 0.5, { z = x[3] }) end)
	M.avanzar(1 / 30)
	local sale = prendidos()[1]
	revisar(`A {x[1]} studs de la cámara sale completo`, sale ~= nil and sale[2] == x[2], sale and sale[2])
	M.avanzar(1)
end

-- ===== Dentro de tu gigante =====
darReliquia(j, "Runas", 6, 50, 2)
e.energia = 200
teletransportar(j, 118, 110)
mirar(j, v3(118, 3, 60))
M.avanzar(2.5)
local function gigante()
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do if m.Name == "Espiritu" then return m end end
		end
	end
	return nil
end
-- cuántas de sus piezas se ven, dónde queda su centro, y la más grande que se ve (contra lo que le falta para llegar a la cámara)
local function mira(m)
	local n, suma, peor = 0, v3(0, 0, 0), 0
	M.lanzarEn(j, function()
		local cam = M.workspace.CurrentCamera.CFrame
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and math.abs(p.Position.Y) < 1000 and p.LocalTransparencyModifier < 0.95 then
				n += 1
				suma += p.Position
				local l = cam:PointToObjectSpace(p.Position)
				local falta = -l.Z
				if falta > 0.5 and math.abs(l.X) < falta * 1.7 and math.abs(l.Y) < falta then -- a los lados no sale en la pantalla
					peor = math.max(peor, math.max(p.Size.X, p.Size.Y, p.Size.Z) / falta)
				end
			end
		end
	end)
	return n, if n > 0 then suma / n else nil, peor
end
atacar(j, 4, "poder")
M.avanzar(2, function() return gigante() ~= nil end)
local suyo = gigante()
M.avanzar(0.5)
local afuera, centro = mira(suyo)
revisar("Enfrente de ti tu gigante se ve", suyo ~= nil and afuera > 10, afuera)
M.camaraDe[j] = function() return M.CFrame.lookAt(centro + v3(0, 1, 6), centro + v3(0, 0, -40)) end
M.avanzar(0.4)
local adentro = mira(suyo)
revisar("Con la cámara dentro de él se quita", suyo.Parent ~= nil and adentro == 0, `{afuera} → {adentro}`)
-- y al deshacerse, sus pedazos pasan junto a la cámara: chicos
M.camaraDe[j] = function() return M.CFrame.lookAt(centro + v3(0, 0, 21), centro) end
local grande, pedazos = 0, 0
M.avanzar(6, function()
	if not suyo.Parent then return true end
	local lisos = 0
	for _, p in suyo:GetDescendants() do if p:IsA("MeshPart") and p.Material == M.Enum.Material.Neon and not string.find(p.Name, "_luz") then lisos += 1 end end
	if lisos > 5 then
		local n, _, peor = mira(suyo)
		pedazos, grande = math.max(pedazos, n), math.max(grande, peor)
	end
	return false
end)
revisar("Y sus pedazos, junto a la cámara, salen chicos", pedazos > 10 and grande < 0.75, string.format("%d pedazos, el mayor mide %.2f de lo que le falta", pedazos, grande))
M.camaraDe[j] = nil
fin()
