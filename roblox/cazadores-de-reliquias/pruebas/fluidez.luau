-- CUADROS: 30
-- El movimiento de los jugadores: sin tirones, con los golpes a tiempo y con los pies en el piso.
M.iniciar(FUENTES)
M.avanzar(1)
local J, Hab = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local j = M.entrar("Ana")
local r = robot(j)
M.avanzar(3)
local e = J.estado(j)
e.entidad.invulnerable = 1e9
local c = j.d.p.Character
local PASO = 1 / 30
local function un() M.avanzar(PASO - 1e-4) end

-- Las articulaciones como las ve Ana.
local function juntas()
	local t = {}
	for _, h in c.d.rig do
		local q = h.junta.d
		local mio = q.loc and q.loc[j] or {}
		t[q.p.Name] = mio.Transform or q.p.Transform
	end
	return t
end
-- Dónde queda cada pieza, vista desde el centro del cuerpo.
local function piezas(t)
	local lugar = { HumanoidRootPart = M.CFrame.new() }
	for _, h in c.d.rig do
		lugar[h.pieza.d.p.Name] = lugar[h.de.d.p.Name] * h.c0 * t[h.junta.d.p.Name] * h.c1
	end
	return lugar
end
local function pies(t)
	local p = piezas(t)
	return math.min(p.LeftFoot.y, p.RightFoot.y)
end
local function ponte(x, z)
	r.destino = nil
	teletransportar(j, x, z)
	mirar(j, v3(x, 3, z - 50))
	M.avanzar(1.2)
end
local LADO, FONDO = 118, 110
local PISO = pies(juntas())

-- ===== Golpes: con la cámara lejos se ve la pose tal cual; de cerca, con resortes. En el momento del daño deben coincidir =====
local function combo(f)
	local fam = Hab.Familias[f]
	local h = fam.habilidades[1]
	local manos, tiron, quien = {}, 0, ""
	local antes, giros = juntas(), {}
	for g = 1, 4 do
		e.energia, e.recargas = 200, {}
		atacar(j, 1, fam.tipo)
		local pega = math.floor(h.retraso / PASO + 0.5)
		for i = 1, math.ceil(h.espera / PASO) + (if g == 4 then 24 else 1) do
			un()
			local t = juntas()
			for n, q in t do
				local eje, ang = (antes[n]:Inverse() * q):ToAxisAngle()
				local w = eje * math.deg(ang)
				local d = (w - (giros[n] or v3())).Magnitude
				if d > tiron then tiron, quien = d, `{f}, golpe {g}, cuadro {i}, {n}` end
				giros[n] = w
			end
			antes = t
			if i >= pega and i <= pega + 1 then
				manos[g] = manos[g] or {}
				table.insert(manos[g], piezas(t).RightHand)
			end
		end
	end
	return manos, tiron, quien
end
local ojo = j.d.camara
local peorTiron, donde, peorMano, cual, suma, sumaPura = 0, "", 0, "", 0, 0
for _, f in { "Espada", "Lanza", "Martillo", "Arco", "Guadana", "Dragon", "Dagas", "Punos", "Tridente", "Cadenas", "Fuego", "Marea", "Jungla", "Tiempo", "Rayo", "Runas" } do
	darReliquia(j, f, 3, 30, 0)
	local pura, conResorte
	for vez = 1, 2 do
		ponte(LADO, FONDO)
		M.camaraDe[j] = if vez == 1 then function() return M.CFrame.new(LADO, 5, FONDO + 400) end else nil
		M.avanzar(1)
		local manos, tiron, quien = combo(f)
		if vez == 1 then
			pura, sumaPura = manos, sumaPura + tiron
		else
			conResorte, suma = manos, suma + tiron
			if tiron > peorTiron then peorTiron, donde = tiron, quien end
		end
	end
	for g = 1, 4 do
		-- la mano llega a donde pega en ese cuadro o en el que sigue
		local d = math.huge
		for _, m in conResorte[g] do d = math.min(d, (m.Position - pura[g][1].Position).Magnitude) end
		if d > peorMano then peorMano, cual = d, `{f}, golpe {g}` end
	end
end
M.camaraDe[j] = nil
revisar("Al golpear, la mano ya está donde pega el arma", peorMano < (if M.diferido then 1.8 else 1.1), `{math.floor(peorMano * 100) / 100} studs ({cual})`)
revisar("Los golpes van ligados, sin tirones", suma < sumaPura * 0.75 and peorTiron < 170, `{math.floor(sumaPura / 9)}° → {math.floor(suma / 9)}° de un cuadro a otro; el peor, {math.floor(peorTiron)}° ({donde})`)

-- ===== Andar =====
local function grado(t, junta) local x, y = t[junta]:ToOrientation() return math.deg(x), math.deg(y) end
darReliquia(j, "Espada", 3, 30, 0)
ponte(LADO, FONDO)
M.avanzar(3)
r.destino, r.cerca = v3(LADO, 3, FONDO - 70), 1
local arranca, corre = 0, 0
for i = 1, 6 do un() arranca = math.min(arranca, (grado(juntas(), "Root"))) end
M.avanzar(0.8)
corre = grado(juntas(), "Root")
r.destino = nil
local frena = 0
for i = 1, 8 do un() frena = math.max(frena, (grado(juntas(), "Root"))) end
revisar("Al arrancar se echa hacia adelante, corriendo un poco menos y al frenar hacia atrás", arranca < corre - 2 and corre < -2 and frena > 3, `{math.floor(arranca)}°, {math.floor(corre)}°, {math.floor(frena)}°`)
M.avanzar(1.5)
local quieto = juntas()
revisar("Parado queda derecho, sin inclinarse", math.abs((grado(quieto, "Root"))) < 0.5 and math.abs(quieto.Root.y) < 0.02 and math.abs(pies(quieto) - PISO) < 0.05)

-- De lado con la mirada fija: las piernas van hacia donde caminas y el pecho sigue viendo al frente.
ponte(LADO, FONDO)
ojo.CFrame = M.CFrame.lookAt(v3(LADO, 8, FONDO + 14), v3(LADO, 4, FONDO - 50))
M.pulsar(j, "Fijar")
M.avanzar(0.5)
r.destino = v3(LADO + 60, 3, FONDO)
M.avanzar(1)
local t = juntas()
local cadera = select(2, grado(t, "Root"))
local pecho = piezas(t).UpperTorso.LookVector
revisar("De lado, la cadera va hacia donde caminas y el pecho al frente", cadera < -40 and pecho.Z < -0.93, `cadera {math.floor(cadera)}°, pecho {pecho}`)
r.destino = v3(LADO, 3, FONDO + 60)
M.avanzar(1)
cadera = select(2, grado(juntas(), "Root"))
revisar("Hacia atrás no se tuerce", math.abs(cadera) < 25, `{math.floor(cadera)}°`)
M.pulsar(j, "Fijar")

-- Caer: las rodillas amortiguan y los pies no se hunden ni se despegan.
ponte(LADO, FONDO)
saltar(j)
local baja, hunde, despega = 0, 0, 0
local piso = raiz(j).Position.Y
for i = 1, 45 do
	un()
	if raiz(j).Position.Y < piso + 0.05 then
		local q = juntas()
		baja = math.min(baja, q.Root.y)
		hunde, despega = math.min(hunde, pies(q) - PISO), math.max(despega, pies(q) - PISO)
	end
end
revisar("Al caer dobla las rodillas", baja < -0.25 and baja > -0.95, `baja {math.floor(-baja * 100) / 100} studs`)
revisar("…con los pies en el piso", hunde > -0.12 and despega < 0.12, `{math.floor(hunde * 100) / 100} a {math.floor(despega * 100) / 100}`)
revisar("…y se vuelve a parar", math.abs(juntas().Root.y) < 0.03)

-- Después de pelear se queda en guardia un rato, y luego descansa.
e.energia, e.recargas = 200, {}
atacar(j, 1, "arma")
M.avanzar(1.6)
local guardia = grado(juntas(), "RightKnee")
M.avanzar(3.5)
revisar("Recién peleado se queda en guardia y luego descansa", guardia < -8 and math.abs((grado(juntas(), "RightKnee"))) < 1, `{math.floor(guardia)}°`)

-- Un dato imposible no descompone el cuerpo.
raiz(j).d.p.AssemblyLinearVelocity = v3(0 / 0, 0, 0) -- por dentro: lo manda su propio aparato, no un programa del juego
M.avanzar(0.2)
local sano = true
for _, q in juntas() do sano = sano and q.x == q.x and q.a == q.a end
revisar("Una velocidad imposible no lo descompone", sano)
fin()
