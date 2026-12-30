-- Que en la arena de ningún jefe haya un rincón donde uno se quede parado, peleando de lejos, sin que le pase nada. Primero busca hasta
-- dónde se puede llegar a pie (una inundación en cuadros de 2 studs, desde el centro) y luego se para en lo más apartado y en los huecos:
-- ahí, sin moverse, algo le tiene que pegar, con el jefe tranquilo y enfurecido. Con --dato mapa=1 dibuja lo que se camina.
-- PARTES: jefe=JefePiedra | jefe=JefeAlba | jefe=JefeFaraon | jefe=JefeAutomata | jefe=JefeGuerra | jefe=JefeFenix | jefe=JefeLeviatan | jefe=JefeDragon | jefe=JefeDios
-- MINUTOS: 9
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local En = M.modulo("ServerScriptService/Juego/Enemigos")
local V = M.Vector3.new
for _, x in Config.Enemigos do if not x.jefe then x.alerta = 0 end end
local tipo = M.datos.jefe or "JefePiedra"
local info = Config.Enemigos[tipo]
local z = info.jefe.zona
local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2

-- ===== hasta dónde se camina =====
local PASO = 2
local solidos, pisos = {}, {}
for _, p in M.workspace.Mapa:GetDescendants() do
	local ok, choca = pcall(function() return p.CanCollide end)
	if ok and choca then
		local pos, t = p.Position, p.Size
		local r = math.max(t.X, t.Y, t.Z)
		if pos.X + r > z.x0 - 4 and pos.X - r < z.x1 + 4 and pos.Z + r > z.z0 - 4 and pos.Z - r < z.z1 + 4 then
			local arriba = pos.Y + math.abs(p.CFrame.RightVector.Y) * t.X / 2 + math.abs(p.CFrame.UpVector.Y) * t.Y / 2 + math.abs(p.CFrame.LookVector.Y) * t.Z / 2
			local abajo = 2 * pos.Y - arriba
			if arriba > 3 and abajo < 6 then table.insert(solidos, { p.CFrame, t }) end
			if arriba <= 3 and arriba > -3 then table.insert(pisos, { p.CFrame, t }) end
		end
	end
end
local function dentroDe(lista, x, y, zz, mas)
	for _, s in lista do
		local l = s[1]:PointToObjectSpace(V(x, y, zz))
		if math.abs(l.X) < s[2].X / 2 + mas and math.abs(l.Y) < s[2].Y / 2 + 1.2 and math.abs(l.Z) < s[2].Z / 2 + mas then return true end
	end
	return false
end
local function hayPiso(x, zz)
	for _, s in pisos do
		local l = s[1]:PointToObjectSpace(V(x, s[1].Position.Y, zz))
		if math.abs(l.X) < s[2].X / 2 and math.abs(l.Z) < s[2].Z / 2 then return true end
	end
	return false
end
local visto, cola = {}, {}
local function abre(a, b)
	local c = a .. "," .. b
	if visto[c] ~= nil then return end
	local x, zz = cx + a * PASO, cz + b * PASO
	-- (por fuera de la cortina no cuenta: ya cerrada, desde ahí no se le puede hacer nada)
	local pasa = Config.dentro(z, V(x, 3, zz)) and Config.alInterior(info.jefe.cortina, V(x, 3, zz)) > 1 and not dentroDe(solidos, x, 4.2, zz, 0.9) and hayPiso(x, zz)
	visto[c] = pasa
	if pasa then table.insert(cola, { a, b, x, zz }) end
end
for d = 0, 20, 4 do if #cola == 0 then abre(0, d) abre(d, 0) abre(-d, 0) abre(0, -d) end end
local k = 1
while cola[k] do
	local a = cola[k] k += 1
	abre(a[1] + 1, a[2]) abre(a[1] - 1, a[2]) abre(a[1], a[2] + 1) abre(a[1], a[2] - 1)
end
revisar("se puede caminar por la arena", #cola > 300, #cola .. " cuadros")
if M.datos.mapa then
	local A, B = math.ceil((z.x1 - z.x0) / 2 / PASO), math.ceil((z.z1 - z.z0) / 2 / PASO)
	for b = -B, B, 2 do
		local r = {}
		for a = -A, A do local s = visto[a .. "," .. b] r[#r + 1] = if s then "." elseif s == false then "#" else " " end
		print(table.concat(r))
	end
end
-- lo más apartado en ocho direcciones, y los huecos: donde casi todo alrededor está tapado
local casa = info.jefe.casa or V(cx, 0, cz)
local sitios = {}
for i = 0, 7 do
	local dir = V(math.cos(i * math.pi / 4), 0, math.sin(i * math.pi / 4))
	local mejor, cual = 0, nil
	for _, a in cola do
		local d = V(a[3] - casa.X, 0, a[4] - casa.Z)
		local v = d:Dot(dir)
		if v > mejor and v > d.Magnitude * 0.9 then mejor, cual = v, a end
	end
	if cual then table.insert(sitios, { cual[3], cual[4], string.format("lejos %d°", i * 45) }) end
end
local huecos = {}
for _, a in cola do
	local tapadas = 0
	for i = 0, 11 do
		local dx, dz = math.cos(i * math.pi / 6), math.sin(i * math.pi / 6)
		for r = 1, 5 do
			if not visto[math.round(a[1] + dx * r) .. "," .. math.round(a[2] + dz * r)] then tapadas += 1 break end
		end
	end
	if tapadas >= 9 then table.insert(huecos, { a[3], a[4], tapadas }) end
end
table.sort(huecos, function(a, b) return a[3] > b[3] end)
for _, h in huecos do
	local cerca = false
	for _, s in sitios do if (V(s[1], 0, s[2]) - V(h[1], 0, h[2])).Magnitude < 14 then cerca = true end end
	if not cerca and #sitios < (tonumber(M.datos.sitios) or 11) then table.insert(sitios, { h[1], h[2], "hueco" }) end
end

-- ===== parado ahí =====
local j = M.entrar("Ana", 71)
robot(j)
M.avanzar(3)
preparar(j, info.jefe.nivel, { "Espada|4", "Rayo|4" }, info.jefe.nivel, 0)
M.lanzarEn("servidor", function() En.despertar(tipo) end)
M.avanzar(1)
local e = J.estado(j)
local function jefe() for _, m in En.lista() do if m.tipo == tipo and m.vivo then return m end end end
local SEG = tonumber(M.datos.segundos) or 24
local peor = {}
for _, furia in { false, true } do
	teletransportar(j, cx, cz + 20) M.avanzar(6)
	local m = jefe()
	if not m then break end
	m.vidaMax = 1e9
	m.vida = if furia then 0.49e9 else 1e9
	M.avanzar(if furia then 9 else 3)
	for _, s in sitios do
		teletransportar(j, s[1], s[2])
		robots[j].destino = nil
		M.avanzar(1.5)
		local h = hum(j)
		if not h then M.avanzar(6) h = hum(j) end
		local toda, lleva, sin, masSin, golpes, movio = h.MaxHealth, 0, 0, 0, 0, 0
		h.Health = toda
		local t0 = M.tiempo()
		while M.tiempo() - t0 < SEG do
			M.avanzar(0.1)
			h = hum(j)
			if h and vivo(j) then
				local falta = (toda - h.Health) / toda
				if falta > 0.004 then lleva += falta golpes += 1 sin = 0 h.Health = toda else sin += 0.1 masSin = math.max(masSin, sin) end
				local p = raiz(j).Position
				if (V(p.X, 0, p.Z) - V(s[1], 0, s[2])).Magnitude > 3 then movio += 1 teletransportar(j, s[1], s[2]) end
			end
		end
		if M.datos.dime then print(string.format("SITIO %s %s %-11s (%.0f, %.0f) a %.0f de su casa: %.1f barras por minuto, %d golpes, hasta %.0f s sin nada%s", tipo, if furia then "furia " else "calma ", s[3], s[1], s[2],
			(V(s[1], 0, s[2]) - V(casa.X, 0, casa.Z)).Magnitude, lleva * 60 / SEG, golpes, masSin, if movio > 0 then ", lo empujaron " .. movio else "")) end
		if golpes == 0 then table.insert(peor, string.format("(%.0f, %.0f) %s", s[1], s[2], if furia then "enfurecido" else "tranquilo")) end
	end
end
revisar(`{info.nombre}: parado en un rincón no se está a salvo`, #sitios > 6 and #peor == 0, `{#sitios} lugares; sin que pasara nada: {table.concat(peor, " · ")}`)
fin()
