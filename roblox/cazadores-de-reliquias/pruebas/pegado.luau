-- Nada que ande suelto por el mundo tapa la pantalla por quedar pegado a la cámara: un enemigo chico que se te mete por la espalda (vivo o
-- deshaciéndose), un cofre al que ya le diste la espalda o un vecino. Y en cuanto se separan de ella se ven enteros otra vez.
M.ponerModelos({ Cazador = piezasDe("Cazador") })
M.iniciar(FUENTES)
M.avanzar(1)
M.sinPortada = true
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Aldea = M.modulo("ReplicatedStorage/Compartido/Aldea")
local Enemigos = M.modulo("ServerScriptService/Juego/Enemigos")
M.workspace.CurrentCamera.ViewportSize = { X = 896, Y = 414 }
local j = M.entrar("Ana") robot(j)
M.avanzar(4, function() return J.estado(j) ~= nil end) M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
e.partida.mision = mision("fin")
M.lanzarEn("servidor", function() J.publicar(e) end)

-- Todo lo que dibuja el cliente en un modelo con ese nombre, el más cercano a `pos`
local function modelo(nombre, pos)
	local mejor, d = nil, 1e9
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, m in f:GetChildren() do
				if m.Name == nombre then
					local p = m:FindFirstChildWhichIsA("BasePart")
					local x = p and plano(p.Position - pos).Magnitude or 1e9
					if x < d then mejor, d = m, x end
				end
			end
		end
	end
	return mejor
end
-- Qué tan quitadas van sus piezas: la que menos y la que más
local function quitado(m)
	local menos, mas, n = 1, 0, 0
	M.lanzarEn(j, function()
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local v = p.LocalTransparencyModifier or 0
				menos, mas, n = math.min(menos, v), math.max(mas, v), n + 1
			end
		end
	end)
	return menos, mas, n
end
-- Qué parte de la pantalla llena la pieza que más llena, por lo que se ve de ella
local function llena(m)
	local mayor, cual = 0, ""
	M.lanzarEn(j, function()
		local cam = M.workspace.CurrentCamera
		local cf, t, asp = cam.CFrame, math.tan(math.rad(cam.FieldOfView) / 2), 896 / 414
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local s, x0, x1, y0, y1, delante = p.Size / 2, 1e9, -1e9, 1e9, -1e9, false
				for a = -1, 1, 2 do for b = -1, 1, 2 do for c = -1, 1, 2 do
					local l = cf:PointToObjectSpace((p.CFrame * M.CFrame.new(s.X * a, s.Y * b, s.Z * c)).Position)
					delante = delante or l.Z < 0
					local z = math.max(-l.Z, 0.4) * t
					x0, x1, y0, y1 = math.min(x0, l.X / z), math.max(x1, l.X / z), math.min(y0, l.Y / z), math.max(y1, l.Y / z)
				end end end
				local w, h = math.min(x1, asp) - math.max(x0, -asp), math.min(y1, 1) - math.max(y0, -1)
				if delante and w > 0 and h > 0 then
					local parte = w * h / (4 * asp) * (1 - p.Transparency) * (1 - (p.LocalTransparencyModifier or 0))
					if parte > mayor then mayor, cual = parte, p.Name end
				end
			end
		end
	end)
	return mayor, cual
end

-- ===== Un enemigo chico =====
local X, Z = 118, 110
for _, tipo in { "Saqueador", "Centinela" } do Config.Enemigos[tipo].velocidad, Config.Enemigos[tipo].alerta = 0, 0 end
local usado = {}
local function suelto(tipo)
	for _, m in Enemigos.lista() do if m.tipo == tipo and m.vivo and not usado[m] then usado[m] = true return m end end
end
local function pon(m, dx, dz)
	M.lanzarEn("servidor", function()
		local p = v3(X + dx, m.pos.Y, Z + dz)
		m.casa, m.pos, m.listo = p, p, 1e9
	end)
end
teletransportar(j, X, Z) mirar(j, v3(X + 20, 3, Z)) M.avanzar(1.5)
local function ojo()
	local p
	M.lanzarEn(j, function() p = M.workspace.CurrentCamera.CFrame.Position end)
	return p
end
for _, tipo in { "Saqueador", "Centinela" } do
	local m = suelto(tipo)
	pon(m, 9, 0) M.avanzar(1.2)
	local c = modelo("Cuerpo" .. tipo, m.pos)
	local menos, mas, n = quitado(c)
	revisar(`{tipo}: enfrente de ti se ve entero`, n > 5 and mas == 0, `{n} piezas, de {menos} a {mas}`)
	local o = ojo()
	pon(m, o.X - X, o.Z - Z) M.avanzar(0.7)
	menos, mas = quitado(c)
	revisar(`{tipo}: debajo de la cámara, casi no se ve`, menos >= 0.7, `de {menos} a {mas}`)
	pon(m, o.X - X + 5.5, o.Z - Z + 5.5) M.avanzar(0.7)
	local cuanto, cual = llena(c)
	revisar(`{tipo}: a un paso de ella no llena la pantalla`, cuanto < 0.12, string.format("%.0f %% (%s)", cuanto * 100, cual))
	pon(m, 9, 0) M.avanzar(0.8)
	menos, mas = quitado(c)
	revisar(`{tipo}: al volver enfrente se ve entero otra vez, con todo y arma`, mas == 0, `de {menos} a {mas}`)
	-- y al caer junto a la cámara, sus pedazos tampoco la tapan
	for _, familia in { "Fuego", "Hielo", "Espada" } do
		local otro = suelto("Saqueador") or suelto("Centinela")
		if not otro then break end
		pon(otro, o.X - X + 2, o.Z - Z + 1.5) M.avanzar(1)
		local suyo = modelo("Cuerpo" .. otro.tipo, otro.pos)
		M.lanzarEn("servidor", function() otro.entidad.invulnerable = 0 otro.entidad.quitarVida(1e7, e.entidad, familia) end)
		local peor, quien, cuando = 0, "", 0
		local t0 = M.tiempo()
		for _ = 1, 40 do
			M.avanzar(1 / 30 - 1e-4)
			if not suyo.Parent then break end
			local x, y = llena(suyo)
			if x > peor and M.tiempo() - t0 > 0.12 then peor, quien, cuando = x, y, M.tiempo() - t0 end
		end
		revisar(`{tipo} {familia}: al deshacerse junto a la cámara, sus pedazos no la tapan`, peor < 0.3, string.format("%.0f %% (%s, a los %.2f s)", peor * 100, quien, cuando))
	end
	pon(m, 300, 0)
end
for _, tipo in { "Saqueador", "Centinela" } do
	local m
	for _, x in Enemigos.lista() do if x.tipo == tipo and x.vivo and usado[x] then m = x end end
	if m then
		for _, zoom in { 5, 0.5 } do
			local antes = j.d.zoom
			j.d.zoom = zoom
			teletransportar(j, X, Z) mirar(j, v3(X + 20, 3, Z)) M.avanzar(0.6)
			pon(m, 5.5, 0) M.avanzar(1)
			local _, mas = quitado(modelo("Cuerpo" .. tipo, m.pos))
			revisar(`{tipo}: con la cámara a {zoom} studs de ti, el que te pega de frente se ve`, mas < 0.35, mas)
			j.d.zoom = antes
		end
		pon(m, 300, 0) M.avanzar(0.5)
	end
end

-- ===== Con un muro a la espalda, o en primera persona =====
-- La cámara está pegada a ti: lo que tienes enfrente le queda cerca, y ése sí se tiene que ver.
local function deCerca(que, centro, lejos, nombre)
	for _, zoom in { 5, 0.5 } do
		local antes = j.d.zoom
		j.d.zoom = zoom
		teletransportar(j, centro.X - lejos, centro.Z) mirar(j, v3(centro.X, 3, centro.Z)) M.avanzar(1.2)
		local c = modelo(nombre, centro)
		local _, mas = quitado(c)
		revisar(`{que}: con la cámara a {zoom} studs de ti, enfrente se ve entero`, mas == 0, mas)
		j.d.zoom = antes
	end
end

-- ===== Un cofre y un vecino =====
local function alEspaldas(nombre, centro, lejos)
	teletransportar(j, centro.X + 13, centro.Z) mirar(j, v3(centro.X + 40, 3, centro.Z)) M.avanzar(1.2)
	local c = modelo(nombre, centro)
	revisar(nombre .. ": está", c ~= nil)
	if not c then return end
	local menos = quitado(c)
	revisar(nombre .. ": al irte, con la cámara encima, se quita", menos > 0.6, menos)
	teletransportar(j, centro.X - lejos, centro.Z) mirar(j, v3(centro.X, 3, centro.Z)) M.avanzar(1.2)
	local _, mas, n = quitado(c)
	revisar(nombre .. ": visto de frente está entero", mas == 0 and n > 3, `{n} piezas, {mas}`)
	deCerca(nombre, centro, 6.5, nombre)
end
for _, c in M.workspace.Mapa:GetChildren() do
	if c:GetAttribute("CofreId") == "elegido" then alEspaldas("CofreDibujado", c.Position, 9) end
end
local el = Aldea.de("Cazador")
alEspaldas("Cazador", v3(el.x, 3, el.z), 14)
fin()
