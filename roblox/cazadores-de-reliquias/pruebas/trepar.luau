-- Hasta dónde se puede trepar en cada arena, con los saltos en el aire: nadie debe salirse por arriba de los muros, y a quien se
-- quede parado en un lugar alto, donde el jefe ya no le alcanza, el juego lo baja.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local CUERPO, CELDA = 5, 2
-- Hasta dónde se sube sin pisar nada: el salto del piso y los que se dan en el aire. Hacia los lados no se pone límite (esquivando
-- en el aire se llega muy lejos), así que esto encuentra de más, nunca de menos.
local SUBE = Config.Jugador.Salto + Config.SaltoAire.Veces * Config.SaltoAire.Altura

-- Para cada casilla de 2×2, los huecos donde cabe una persona de pie: del piso de cada uno al techo que le toque.
local ANCHO = 10000
local function huecos(base, mitadX, mitadZ)
	local nx, nz = math.floor(mitadX / CELDA), math.floor(mitadZ / CELDA)
	local tramos = {}
	local piezas = M.workspace.Mapa:GetDescendants()
	table.move(M.workspace.Lomas:GetDescendants(), 1, #M.workspace.Lomas:GetDescendants(), #piezas + 1, piezas) -- el terreno de la selva y de la zona roja
	for _, p in piezas do
		if p:IsA("BasePart") and p.CanCollide then
			local cf = base:ToObjectSpace(p.CFrame)
			local m = p.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local ax = math.abs(r.X) * m.X + math.abs(u.X) * m.Y + math.abs(l.X) * m.Z
			local az = math.abs(r.Z) * m.X + math.abs(u.Z) * m.Y + math.abs(l.Z) * m.Z
			for i = math.max(-nx, math.ceil((cf.X - ax) / CELDA)), math.min(nx, math.floor((cf.X + ax) / CELDA)) do
				for k = math.max(-nz, math.ceil((cf.Z - az) / CELDA)), math.min(nz, math.floor((cf.Z + az) / CELDA)) do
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
						local q = i * ANCHO + k
						tramos[q] = tramos[q] or {}
						table.insert(tramos[q], { t0, t1, p.Name })
					end
				end
			end
		end
	end
	local celdas = {}
	for q, lista in tramos do
		table.sort(lista, function(a, b) return a[1] < b[1] end)
		local suyos, piso, de = {}, nil, ""
		for _, t in lista do
			if piso and t[1] - piso >= CUERPO then table.insert(suyos, { lo = piso, hi = t[1], de = de }) end
			if not piso or t[2] > piso then piso, de = t[2], t[3] end
		end
		table.insert(suyos, { lo = piso, hi = 1e9, de = de })
		celdas[q] = suyos
	end
	return celdas, nx, nz
end

-- Todos los pisos a los que se llega caminando, saltando y esquivando en el aire desde un punto.
-- Cada hueco guarda hasta qué altura se puede estar en él sin volver a pisar (`tope`); si se le encuentra una mayor, se revisa otra vez.
local function alcanza(base, mitadX, mitadZ, desdeX, desdeZ)
	local celdas, nx, nz = huecos(base, mitadX, mitadZ)
	local cola, orden = {}, {}
	local function llega(i, k, g, tope)
		tope = math.max(tope, g.lo + SUBE)
		if not g.tope then
			g.i, g.k, g.h = i, k, g.lo
			table.insert(orden, g)
		end
		if not g.tope or tope > g.tope + 0.01 then
			g.tope = tope
			table.insert(cola, g)
		end
	end
	local i0, k0 = math.floor(desdeX / CELDA + 0.5), math.floor(desdeZ / CELDA + 0.5)
	for _, g in celdas[i0 * ANCHO + k0] or {} do if g.lo < 2 and g.lo > -3 then llega(i0, k0, g, 0) end end
	local va = 1
	while va <= #cola do
		local a = cola[va]
		va += 1
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local i, k = a.i + d[1], a.k + d[2]
			if math.abs(i) <= nx and math.abs(k) <= nz then
				for _, g in celdas[i * ANCHO + k] or {} do
					-- hace falta una altura común a los dos huecos y que alcance el impulso
					if math.max(a.lo, g.lo) <= math.min(math.min(a.hi, g.hi) - CUERPO, a.tope - 0.2) then llega(i, k, g, a.tope) end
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

-- Todo el mapa de una vez, saliendo del refugio.
local lista = alcanza(M.CFrame.new(0, 0, -100), 390, 570, 0, 140)
local fuera, masAlto = {}, 0
for _, x in lista do
	local px, pz = x.i * CELDA, x.k * CELDA - 100
	masAlto = math.max(masAlto, x.h)
	local dentro = if math.abs(px) < 204 then pz > -664 and pz < 463 else math.abs(px) < 390 and pz > -344 and pz < -176
	if not dentro then table.insert(fuera, x) end
end
revisar("Se puede recorrer todo el mapa", #lista > 125000, `{#lista} casillas, lo más alto a {math.floor(masAlto * 10) / 10}`)
revisar("Nadie se sale del mapa, ni con todos sus saltos", #fuera == 0, resumen(fuera))

-- Donde un jefe no alcanza a quien se trepó: lo baja.
local J, En = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Enemigos")
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
for _, m in En.lista() do if m.info.jefe then m.entidad.aturdido = 1e9 end end
for _, tipo in Config.OrdenJefes do M.modulo("ServerScriptService/Juego/Cortinas").conoce(j, tipo) end -- sin la escena de entrada
for _, tipo in Config.OrdenJefes do
	local zona = Config.Enemigos[tipo].jefe.zona
	local cx, cz = (zona.x0 + zona.x1) / 2, (zona.z0 + zona.z1) / 2
	local lugar, lejos = nil, 1e9
	for _, x in lista do
		local p = v3(x.i * CELDA, x.h, x.k * CELDA - 100)
		local d = plano(p - v3(cx, 0, cz)).Magnitude
		if x.h > 16 and d > 20 and d < lejos and Config.dentro(zona, p) then lugar, lejos = p, d end
	end
	if lugar then
		raiz(j).CFrame = M.CFrame.new(lugar + v3(0, 3, 0))
		e.ultimaPos = nil
		e.viajes += 1 -- como si lo llevara el juego: si no, la cortina del jefe anterior lo regresa
		M.avanzar(0.6)
		local antes = plano(raiz(j).Position - v3(cx, 0, cz)).Magnitude
		M.avanzar(1.2)
		local ahora = plano(raiz(j).Position - v3(cx, 0, cz)).Magnitude
		revisar(`{tipo}: a quien se queda en lo alto lo baja`, math.abs(antes - lejos) < 1 and ahora < antes - 8, string.format("a %.0f de alto; del centro, de %.0f a %.0f", lugar.Y, antes, ahora))
		raiz(j).CFrame = M.CFrame.new(cx, 3, cz + 40)
		e.ultimaPos = nil
		e.viajes += 1 -- como si lo llevara el juego: si no, la cortina del jefe anterior lo regresa
		antes = raiz(j).Position
		M.avanzar(2)
		revisar("…y a quien pelea en el piso no lo mueve", (raiz(j).Position - antes).Magnitude < 0.5)
	else
		print(`       {tipo}: en su arena no hay a dónde treparse`)
	end
end

-- Los enemigos chicos también alcanzan a quien se les trepa: los de cerca con piedras y los de lejos apuntando hacia arriba.
local altas = {}
for _, x in lista do if x.h > 15 and x.h < 40 then table.insert(altas, v3(x.i * CELDA, x.h + 3, x.k * CELDA - 100)) end end
local tiros, dolio, C = 0, 0, M.modulo("ServerScriptService/Juego/Combate")
local proyectil, golpear = C.proyectil, C.golpear
C.proyectil = function(...) tiros += 1 return proyectil(...) end
C.golpear = function(a, b, ...) local q = golpear(a, b, ...) if b == e.entidad and q > 0 then dolio += 1 end return q end
for _, caso in { { false, false }, { false, true }, { true, false } } do
	local deLejos, brincando = caso[1], caso[2]
	-- uno que tenga un lugar alto a la vista y cerca de su casa
	local m, repisa = nil, nil
	for _, x in En.lista() do
		if not x.info.jefe and (x.info.orbes ~= nil) == deLejos and x.vida > 0 and not repisa then
			for _, p in altas do
				local d = plano(p - x.casa).Magnitude
				if d > 14 and d < 32 and (p - x.casa).Magnitude < x.info.alerta - 1 and not M.workspace:Raycast(x.casa + v3(0, 3, 0), p - x.casa - v3(0, 3, 0), C.rayos) then m, repisa = x, p break end
			end
		end
	end
	if not repisa then
		print(`       {if deLejos then "Los de lejos" else "Los de cerca"}: ninguno tiene un muro cerca`)
		continue
	end
	raiz(j).CFrame = M.CFrame.new(repisa)
	e.ultimaPos, e.entidad.invulnerable = nil, 0
	e.viajes += 1
	tiros, dolio = 0, 0
	for i = 1, if brincando then 90 else 40 do -- brincando esquiva varias: hace falta mirar más rato
		hum(j).Health = hum(j).MaxHealth
		if brincando and i % 5 == 0 then saltar(j) end
		M.avanzar(0.25)
	end
	revisar(`Treparse a un muro no salva de los que pegan de {if deLejos then "lejos" else "cerca"}{if brincando then ", ni brincando allá arriba" else ""}`, tiros >= 3 and dolio >= 2, `{m.tipo}, parado a {math.floor(repisa.Y - 3)} de alto: {tiros} tiros, {dolio} le dieron`)
	e.entidad.invulnerable = 1e9
end
C.proyectil, C.golpear = proyectil, golpear
fin()
