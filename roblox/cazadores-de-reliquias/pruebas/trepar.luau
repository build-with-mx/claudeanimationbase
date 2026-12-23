-- Hasta dónde se puede trepar saltando en cada arena: nadie debe salirse por arriba de los muros ni encontrar un lugar alto
-- donde el jefe (o los demás cazadores, en el coliseo) ya no le alcance.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local G, SALTO, RAPIDEZ, CUERPO, CELDA = 196.2, Config.Jugador.Salto, 27, 5, 2
local V0 = math.sqrt(2 * G * SALTO)

-- Para cada casilla de 2×2, los tramos ocupados por piezas sólidas en su línea vertical.
local function columnas(base, mitad)
	local n = math.floor(mitad / CELDA)
	local tramos = {}
	for _, p in M.workspace.Mapa:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			local cf = base:ToObjectSpace(p.CFrame)
			local m = p.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local ax = math.abs(r.X) * m.X + math.abs(u.X) * m.Y + math.abs(l.X) * m.Z
			local az = math.abs(r.Z) * m.X + math.abs(u.Z) * m.Y + math.abs(l.Z) * m.Z
			for i = math.max(-n, math.ceil((cf.X - ax) / CELDA)), math.min(n, math.floor((cf.X + ax) / CELDA)) do
				for k = math.max(-n, math.ceil((cf.Z - az) / CELDA)), math.min(n, math.floor((cf.Z + az) / CELDA)) do
					local rel = v3(i * CELDA - cf.X, -cf.Y, k * CELDA - cf.Z)
					local t0, t1 = -200, 200
					for _, e in { { r, m.X }, { u, m.Y }, { l, m.Z } } do -- recorta la línea vertical contra cada par de caras
						local o, d = rel:Dot(e[1]), e[1].Y
						if math.abs(d) < 1e-6 then
							if math.abs(o) > e[2] then t0, t1 = 1, 0 end
						else
							local a, b = (-e[2] - o) / d, (e[2] - o) / d
							t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
						end
					end
					if t1 > t0 then
						local q = i * 1000 + k
						tramos[q] = tramos[q] or {}
						table.insert(tramos[q], { t0, t1, p.Name })
					end
				end
			end
		end
	end
	-- pisos: arriba de cada tramo, si cabe un cuerpo de pie
	local pisos = {}
	for q, lista in tramos do
		pisos[q] = {}
		for _, t in lista do
			local libre = true
			for _, o in lista do
				if o ~= t and o[2] > t[2] + 0.3 and o[1] < t[2] + CUERPO then libre = false end
			end
			if libre and t[2] > -3 then table.insert(pisos[q], { h = t[2], de = t[3] }) end
		end
	end
	local function hueco(i, k, y) -- ¿cabe un cuerpo con los pies a esa altura?
		for _, t in tramos[i * 1000 + k] or {} do
			if t[1] < y + CUERPO and t[2] > y + 0.35 then return false end
		end
		return true
	end
	return pisos, hueco, n
end

-- Todos los pisos a los que se llega caminando y saltando desde un punto, sin usar la entrada (`puerta`).
local function alcanza(base, mitad, desdeX, desdeZ, puerta)
	local pisos, hueco, n = columnas(base, mitad)
	local visto, cola, orden = {}, {}, {}
	local function apunta(i, k, p)
		if not visto[p] then
			visto[p] = true
			local x = { i = i, k = k, h = p.h, de = p.de }
			table.insert(cola, x)
			table.insert(orden, x)
		end
	end
	local i0, k0 = math.floor(desdeX / CELDA + 0.5), math.floor(desdeZ / CELDA + 0.5)
	for _, p in pisos[i0 * 1000 + k0] or {} do if p.h < 2 then apunta(i0, k0, p) end end
	local alcance = math.ceil(RAPIDEZ * 2 * V0 / G / CELDA)
	while #cola > 0 do
		local a = table.remove(cola)
		for di = -alcance, alcance do
			for dk = -alcance, alcance do
				local i, k = a.i + di, a.k + dk
				if math.abs(i) <= n and math.abs(k) <= n and (di ~= 0 or dk ~= 0) and not (puerta and math.abs(i * CELDA) < 20 and k * CELDA > 72) then
					local s = math.sqrt(di * di + dk * dk) * CELDA
					for _, p in pisos[i * 1000 + k] or {} do
						local sube = p.h - a.h
						if not visto[p] and sube < SALTO - 0.2 and sube > -80 then
							local t = (V0 + math.sqrt(math.max(0, V0 * V0 - 2 * G * sube))) / G -- cuánto dura el vuelo hasta esa altura
							if s <= RAPIDEZ * t + 1 then
								local pasa, partes = true, math.max(math.abs(di), math.abs(dk))
								for w = 1, partes do -- el camino por el aire está libre
									local f = w / partes
									local y = math.max(a.h + V0 * t * f - G * (t * f) ^ 2 / 2, if w == partes then p.h else -1e9)
									-- cerca y sin subir se camina: basta el espacio a la altura de los pies
									if sube < 2.1 and s < CELDA * 1.5 then y = math.max(a.h, p.h) end
									if not hueco(a.i + math.floor(di * f + 0.5), a.k + math.floor(dk * f + 0.5), y) then pasa = false break end
								end
								if pasa then apunta(i, k, p) end
							end
						end
					end
				end
			end
		end
	end
	return orden
end

local function resumen(lista)
	local grupos = {}
	for _, x in lista do
		local g = `{x.de} ({x.i * CELDA // 10 * 10}, {x.k * CELDA // 10 * 10})`
		grupos[g] = math.max(grupos[g] or -99, x.h)
	end
	local t = {}
	for g, h in grupos do table.insert(t, `{g} a {math.floor(h * 10) / 10}`) end
	table.sort(t)
	return if #t == 0 then "" else `{#t} lugares: ` .. table.concat(t, "; ", 1, math.min(#t, 14))
end

for _, tipo in Config.OrdenJefes do
	local lista = alcanza(BASES[tipo], 100, 0, 44, true)
	local arriba, fuera, masAlto = {}, {}, 0
	for _, x in lista do
		masAlto = math.max(masAlto, x.h)
		if x.h > 14 then table.insert(arriba, x) end
		if math.max(math.abs(x.i), math.abs(x.k)) * CELDA > 82 then table.insert(fuera, x) end
	end
	revisar(`{tipo}: se puede recorrer su arena`, #lista > 1500, `{#lista} casillas, lo más alto a {math.floor(masAlto * 10) / 10}`)
	revisar("…ningún lugar queda más alto que sus ataques", #arriba == 0, resumen(arriba))
	revisar("…y no se sale trepando los muros", #fuera == 0, resumen(fuera))
	local metidos = {}
	for _, lado in { -60, 60 } do -- desde las ruinas, a cada lado de la entrada
		for _, x in alcanza(BASES[tipo], 100, lado, 95, true) do
			if math.abs(x.i * CELDA) < 76 and x.k * CELDA < 70 then table.insert(metidos, x) end
		end
	end
	revisar("…ni se entra por otro lado que la puerta", #metidos == 0, resumen(metidos))
end
local lista = alcanza(M.CFrame.new(0, 0, 300), 100, 0, 44)
local arriba, masAlto = {}, 0
for _, x in lista do
	masAlto = math.max(masAlto, x.h)
	if x.h > 15 then table.insert(arriba, x) end
end
revisar("Coliseo: desde ningún lugar alto se ataca sin que te alcancen", #arriba == 0, `{#lista} casillas, lo más alto a {math.floor(masAlto * 10) / 10}. {resumen(arriba)}`)
fin()
