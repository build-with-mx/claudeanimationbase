-- Caras encimadas: dos piezas de distinto color con una cara en el mismo plano parpadean en Roblox al moverse.
-- Devuelve las parejas que se ven, de mayor a menor. `separacion`: lo que deben distar; `minima`: área que ya se nota.
local function encimadas(lista, separacion, minima)
	local caras, piezas = {}, {}
	local function dentro(p, margen) -- ¿ese punto está metido en alguna pieza sólida a la vista?
		for _, x in piezas do
			if (x.c - p).Magnitude < x.r then
				local q = x.p.CFrame:PointToObjectSpace(p)
				local s = x.p.Size
				local ok
				if x.f == "Block" then ok = math.abs(q.X) < s.X / 2 - margen and math.abs(q.Y) < s.Y / 2 - margen and math.abs(q.Z) < s.Z / 2 - margen
				elseif x.f == "Cylinder" then ok = math.abs(q.X) < s.X / 2 - margen and math.sqrt(q.Y * q.Y + q.Z * q.Z) < math.min(s.Y, s.Z) / 2 - margen
				elseif x.f == "Ball" then ok = q.Magnitude < math.min(s.X, s.Y, s.Z) / 2 - margen
				else ok = false end
				if ok then return true end
			end
		end
		return false
	end
	for _, p in lista do
		if p.Transparency < 0.95 then
			local f = p.Shape.Name
			table.insert(piezas, { p = p, f = f, c = p.CFrame.Position, r = p.Size.Magnitude / 2 })
			local cf, s = p.CFrame, p.Size
			local ejes = { { cf.RightVector, s.X, cf.UpVector, s.Y, cf.LookVector, s.Z }, { cf.UpVector, s.Y, cf.RightVector, s.X, cf.LookVector, s.Z }, { cf.LookVector, s.Z, cf.RightVector, s.X, cf.UpVector, s.Y } }
			for i, e in ejes do
				if f == "Block" or (f == "Cylinder" and i == 1) then
					for _, lado in { -1, 1 } do
						local n = e[1] * lado
						local c = cf.Position + n * (e[2] / 2)
						local pol = {}
						if f == "Block" then
							for _, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do table.insert(pol, c + e[3] * (q[1] * e[4] / 2) + e[5] * (q[2] * e[6] / 2)) end
						else
							for k = 0, 11 do local a = k / 12 * math.pi * 2 table.insert(pol, c + e[3] * (math.cos(a) * e[4] / 2) + e[5] * (math.sin(a) * e[4] / 2)) end
						end
						table.insert(caras, { p = p, n = n, d = n:Dot(c), pol = pol, c = c, r = math.sqrt(e[4] * e[4] + e[6] * e[6]) / 2 })
					end
				end
			end
		end
	end
	local grupos = {}
	local function clave(n, d) return string.format("%.1f,%.1f,%.1f|%d", n.X + 0, n.Y + 0, n.Z + 0, d) end
	for _, c in caras do
		local k = clave(c.n, math.floor(c.d * 2))
		grupos[k] = grupos[k] or {}
		table.insert(grupos[k], c)
	end
	local function recortar(a, b, n) -- polígono a dentro del convexo b
		local centro = v3()
		for _, q in b do centro += q end
		centro /= #b
		local sale = a
		for i = 1, #b do
			local p, q = b[i], b[i % #b + 1]
			local m = n:Cross(q - p)
			if m:Dot(centro - p) < 0 then m = m * -1 end
			local nuevo = {}
			for k = 1, #sale do
				local u, w = sale[k], sale[k % #sale + 1]
				local du, dw = m:Dot(u - p), m:Dot(w - p)
				if du >= 0 then table.insert(nuevo, u) end
				if (du >= 0) ~= (dw >= 0) then table.insert(nuevo, u + (w - u) * (du / (du - dw))) end
			end
			sale = nuevo
			if #sale < 3 then return nil end
		end
		return sale
	end
	local function area(pol, n)
		local s = v3()
		for i = 2, #pol - 1 do s += (pol[i] - pol[1]):Cross(pol[i + 1] - pol[1]) end
		return math.abs(s:Dot(n)) / 2
	end
	local visto, malas = {}, {}
	for _, c in caras do
		for paso = -1, 1 do
			for _, o in grupos[clave(c.n, math.floor(c.d * 2) + paso)] or {} do
				local porDebajo = c.n.Y < -0.9 and c.c.Y < 1.5 -- contra el suelo no lo ve nadie
				if o.p ~= c.p and not porDebajo and math.abs(o.d - c.d) < separacion and (o.c - c.c).Magnitude < o.r + c.r and c.n:Dot(o.n) > 0.9998 then
					local a, b = c.p, o.p
					local id = if tostring(a.d) < tostring(b.d) then tostring(a.d) .. tostring(b.d) else tostring(b.d) .. tostring(a.d)
					local dif = math.abs(a.Color.R - b.Color.R) + math.abs(a.Color.G - b.Color.G) + math.abs(a.Color.B - b.Color.B)
					if not visto[id] and (dif > 0.05 or a.Material ~= b.Material) then
						local z = recortar(c.pol, o.pol, c.n)
						local t = z and area(z, c.n) or 0
						if t > minima then
							local m = v3()
							for _, q in z do m += q end
							m /= #z
							local ve = not dentro(m + c.n * separacion * 1.5, 0)
							for _, q in z do ve = ve or not dentro(m:Lerp(q, 0.8) + c.n * separacion * 1.5, 0) end
							if ve then
								visto[id] = true
								table.insert(malas, { t = t, m = m, n = c.n, a = a, b = b, dd = math.abs(o.d - c.d) })
							end
						end
					end
				end
			end
		end
	end
	table.sort(malas, function(x, y) return x.t > y.t end)
	return malas
end

M.sinCuerpos = true -- aquí se miran los cuerpos de bloques: los de malla no se pueden juzgar por su caja
M.iniciar(FUENTES)
M.avanzar(1)
local function zona(p)
	for k, z in { Templo = { -80, 80, -640, -480 }, Tumba = { -386, -226, -340, -180 }, Guerra = { 226, 386, -340, -180 }, Roja = { -210, 210, 90, 510 }, Refugio = { -90, 90, -90, 90 } } do
		if p.X > z[1] - 12 and p.X < z[2] + 12 and p.Z > z[3] - 12 and p.Z < z[4] + 12 then return k end
	end
	return "Ruinas"
end
local function informe(titulo, lista, separacion, minima)
	local malas = encimadas(lista, separacion, minima)
	revisar(titulo, #malas == 0, if #malas > 0 then #malas else nil)
	for i, x in malas do
		local function medidas(p) return string.format("%s de %.2f×%.2f×%.2f", p.Name, p.Size.X, p.Size.Y, p.Size.Z) end
		if i <= 60 then print(string.format("      %s: %s / %s, área %.2f, separación %.3f, en (%.1f, %.1f, %.1f), cara (%.1f, %.1f, %.1f)", zona(x.m), medidas(x.a), medidas(x.b), x.t, x.dd, x.m.X, x.m.Y, x.m.Z, x.n.X, x.n.Y, x.n.Z)) end
	end
end
local function partesDe(m)
	for _, w in m:GetDescendants() do
		if w.ClassName == "Weld" and w.Part0 and w.Part1 then w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse() end
	end
	local t = {}
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(t, p) end end
	return t
end
local mundo = partesDe(M.workspace.Mapa)
for _, p in partesDe(M.workspace.Lomas) do table.insert(mundo, p) end -- con el terreno de la selva
informe("En el mundo ninguna pieza parpadea contra otra", mundo, 0.035, 0.25)

-- armas y poderes, con y sin despertar
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local donde
for _, x in j:GetDescendants() do if x.Name == "Modelos" and x:IsA("ModuleScript") then donde = x end end
local camino = donde.Name
do local x = donde.Parent while x and x ~= j do camino = x.Name .. "/" .. camino x = x.Parent end end
local Modelos = M.modulo("Players/Ana/" .. camino)
local Hab = M.modulo("ReplicatedStorage/Compartido/Habilidades")
for _, f in Hab.Orden do
	for despierta = 0, 2, 2 do
		local base = M.crear("Part")
		base.Size, base.CFrame, base.Transparency = v3(0.1, 0.1, 0.1), M.CFrame.new(0, 500, 0), 1
		base.Parent = M.workspace
		local m = Modelos.reliquia(base, M.CFrame.new(), f, 8, despierta)
		m.Parent = M.workspace
		informe(`{Hab.Familias[f].nombre}{if despierta > 0 then " despierta" else ""}`, partesDe(m), 0.004, 0.01)
		m:Destroy() base:Destroy()
	end
end

-- objetos de la barra y equipo de los jefes
local C = M.modulo("ReplicatedStorage/Compartido/Config")
local mano = j.Character:FindFirstChild("RightHand")
for id in C.Objetos do
	local m = Modelos.enMano(mano, id, 0)
	revisar(`{id} se ve en la mano`, m ~= nil)
	if m then m.Parent = M.workspace informe(`{id} no parpadea`, partesDe(m), 0.004, 0.01) m:Destroy() end
end
for _, jefe in C.OrdenJefes do
	for _, puesto in { "cabeza", "hombros", "espalda" } do
		local lista = {}
		for _, m in Modelos.equipo(j.Character, puesto, jefe).modelos do for _, p in partesDe(m) do table.insert(lista, p) end end
		informe(`{jefe}, {puesto}: su equipo no parpadea`, lista, 0.004, 0.01)
		for _, p in lista do p:Destroy() end
	end
end

-- cuerpos de los enemigos
M.modulo("ServerScriptService/Juego/Jugadores").estado(j).entidad.invulnerable = 1e9
for _, tipo in { "JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios", "Saqueador", "Centinela", "Espiritu", "Momia", "Chacal", "Esqueleto", "Brujo", "LoboCristal", "Escarchado", "Alfa" } do
	local r
	for _, x in M.workspace.Enemigos:GetChildren() do if x:GetAttribute("Tipo") == tipo then r = x end end
	teletransportar(j, r.Position.X, r.Position.Z + 14) M.avanzar(0.6)
	local m
	for _, x in M.workspace:GetDescendants() do if x.Name == "Cuerpo" .. tipo then m = x end end
	revisar(`{tipo} tiene cuerpo`, m ~= nil)
	if m then -- respira y su tela ondea: que dos piezas se crucen un instante es normal; que sigan juntas, no
		local veces, siguen = {}, {}
		for _ = 1, 8 do
			for _, x in encimadas(partesDe(m), 0.012, 0.05) do
				local k = string.format("%.2f×%.2f×%.2f / %.2f×%.2f×%.2f", x.a.Size.X, x.a.Size.Y, x.a.Size.Z, x.b.Size.X, x.b.Size.Y, x.b.Size.Z)
				veces[k] = (veces[k] or 0) + 1
				if veces[k] == 3 then table.insert(siguen, k) end
			end
			M.avanzar(0.37)
		end
		revisar(`{tipo}: su cuerpo no parpadea`, #siguen == 0, table.concat(siguen, ", "))
	end
end

-- cofres: cerrados, y abiertos con el tesoro adentro
for _, q in { { "elegido", "Elegido" }, { "comun1", "Común" }, { "raro1", "Raro" }, { "infernal2", "Infernal" } } do
	local c
	for _, x in M.workspace.Mapa:GetChildren() do if x:GetAttribute("CofreId") == q[1] then c = x end end
	local lejos = (c.CFrame * M.CFrame.new(0, 0, -18)).Position
	teletransportar(j, lejos.X, lejos.Z) M.avanzar(1)
	local function modelo()
		for _, x in M.workspace:GetDescendants() do
			if x.Name == "CofreDibujado" and (x:FindFirstChildWhichIsA("BasePart").Position - c.Position).Magnitude < 9 then return x end
		end
	end
	informe(`{q[2]}: cerrado no parpadea`, partesDe(modelo()), 0.01, 0.06)
	abrirCofre(j, q[1]) M.avanzar(0.45)
	informe(`{q[2]}: abierto no parpadea`, partesDe(modelo()), 0.01, 0.06)
end
fin()
