-- El Dragón de Jade: su patio sobre las nubes, el campanario por el que se llega y se regresa, los pilares que tira, los faroles que se
-- vuelven violetas y la pelea por turnos. Con su modelo puesto.
vestir("JefeDragon")
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local base, mapa, info = BASES.JefeDragon, M.workspace.Mapa, Config.Enemigos.JefeDragon
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 36, if i == 1 then { "Martillo|6", "Rayo|6" } else { "Lanza|6", "Fuego|6" }, 30, 1) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDragon") end
local function suyo()
	for _, x in Enemigos.lista() do if x.tipo == "JefeDragon" then return x end end
	return nil
end
local function quieto() suyo().entidad.aturdido = 1e9 end

-- ===== El patio =====
local filtro = { FilterDescendantsInstances = { mapa } }
local ESTORBAN = { Pilar = true, Marco = true, Campana = true, FarolPiedra = true, ArceRojo = true, ArceChico = true, LeonRoto = true, EstandarteJade = true, CajaOfrenda = true, Basamento = true, Columna = true, Barandal = true, Tejado = true, Copa = true } -- a propósito
local malos, alto, tapados = 0, 0, {}
for x = -77.7, 78, 5.3 do -- sin caer justo en las juntas de las losas
	for z = -73.7, 78, 5.3 do
		local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
		local que = t and t.Instance.Name
		if ESTORBAN[que] then
			if x * x + z * z < 42 * 42 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
			continue
		end
		if not t or t.Position.Y > 0.42 or t.Position.Y < -0.6 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
		if t then alto = math.max(alto, t.Position.Y) end
	end
end
revisar("El piso del patio está libre y parejo", malos == 0, `{table.concat(tapados, " ")} lo más alto {math.floor(alto * 100) / 100}`)
local huecos = {}
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 16, 25, 45, 60, 85 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 150, filtro) ~= nil end
	if not tapado then table.insert(huecos, tostring(g)) end
end
revisar("No hay por dónde caerse al vacío, ni por la escalera ni por la puerta de la luna", #huecos == 0, `direcciones abiertas: {table.concat(huecos, " ")}`)
revisar("El jefe cabe parado en el centro", M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro) == nil)
revisar("Espera viendo hacia quien llega", jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99)
local suyas, firmes, rotos, campanas = {}, 0, 0, {}
for _, p in mapa:GetChildren() do
	if Config.dentro(Config.Cima, p.Position) then
		if p.Name == "Pilar" and p.Size.X > 9 then
			if p:GetAttribute("Suya") == "JefeDragon" then table.insert(suyas, p) elseif p.Size.Y > 15 then firmes += 1 else rotos += 1 end
		elseif p:GetAttribute("Campana") == "JefeDragon" then
			table.insert(campanas, p)
		end
	end
end
revisar("Cuatro pilares para taparse, dos de ellos los tira él, y otros dos rotos", #suyas == 2 and firmes == 2 and rotos == 2, `{#suyas}, {firmes} y {rotos}`)
revisar("Y sus cuatro campanas, cada una donde se le puede pegar", #campanas == 4, #campanas)
local tapadas = 0
for _, c in campanas do
	local va = plano(base.Position - c.Position).Unit
	if M.workspace:Raycast(v3(c.Position.X, 3, c.Position.Z) + va * 16, -va * 12, filtro) then tapadas += 1 end
end
revisar("…sin nada enfrente", tapadas == 0, tapadas)

-- ===== El campanario =====
local arriba, abajo = mapa:FindFirstChild("CampanaDormida"), mapa:FindFirstChild("SalidaCima")
local function dentro(j) return Config.dentro(Config.Cima, raiz(j).Position) end
local function letra(j, p)
	local x
	M.lanzarEn(j, function() local q = p:FindFirstChildOfClass("ProximityPrompt") x = `{q.ActionText} · {q.ObjectText}` end)
	return x
end
quieto()
revisar("La campana dormida dice a dónde lleva y para qué nivel es", string.find(letra(ana, arriba), "nivel 36", 1, true) ~= nil, letra(ana, arriba))
local frente = mapa:FindFirstChild("EntradaCima").CFrame
local junto = frente * v3(0, 0, -15)
teletransportar(ana, junto.X, junto.Z) mirar(ana, frente.Position) M.avanzar(1.5)
revisar("Los escalones del campanario están libres", M.workspace:Raycast(frente * v3(0, 3.5, -26), frente:VectorToWorldSpace(v3(0, 0, 1)) * 18, filtro) == nil)
local antes = raiz(ana).Position
revisar("Junto al campanario se puede tocar", M.letrero(ana, arriba))
M.avanzar(0.9)
local cerca = plano(raiz(ana).Position - base * v3(0, 0, 66)).Magnitude
revisar("Aparece en el patio, viendo al Dragón", dentro(ana) and cerca < 5 and raiz(ana).CFrame.LookVector:Dot(plano(jefe().Position - raiz(ana).Position).Unit) > 0.95, `a {math.floor(cerca)} studs`)
revisar("Beto no se movió", not dentro(beto))
M.avanzar(4.5)
revisar("El vigilante de trampas no la regresa", dentro(ana) and hum(ana).WalkSpeed > 0)
revisar("La cortina ya se cerró detrás de ella", jefe():GetAttribute("Cortina") == true)
M.foto({ nombre = "llega", gui = ana })
teletransportar(ana, abajo.Position.X, abajo.Position.Z - 12) M.avanzar(1)
revisar("Mientras pelea no se puede regresar", not M.letrero(ana, abajo))
abrirCortina("JefeDragon")
revisar("Adentro dice por dónde se regresa", letra(ana, abajo) == "Bajar a la selva · Las ruinas" and M.letrero(ana, abajo), letra(ana, abajo))
M.avanzar(1.5)
revisar("Sale junto al campanario", not dentro(ana) and plano(raiz(ana).Position - antes).Magnitude < 24, `a {math.floor(plano(raiz(ana).Position - antes).Magnitude)} studs`)

-- ===== A media vida se le rompe la piel de estatua =====
for i, j in { ana, beto } do teletransportar(j, base.X + i * 8 - 12, base.Z + 34) end
M.avanzar(3)
local function luces(j) -- cuántas de sus piezas que brillan van de violeta
	local n, total = 0, 0
	for _, m in M.workspace:GetDescendants() do
		if m.d.lado == j and m:IsA("BasePart") and m:GetAttribute("Base") and m:GetAttribute("De") and m.Material == M.Enum.Material.Neon and (m.Position - jefe().Position).Magnitude < 60 then
			total += 1
			if m.Color.R > 0.4 and m.Color.B > 0.7 and m.Color.G < 0.6 then n += 1 end
		end
	end
	return n, total
end
local function sueltas(j) -- las piezas de su escenario, en su pantalla
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Paisaje" and f.d.lado == j then
			for _, p in f:GetDescendants() do if p:IsA("BasePart") and p.Position.X > 1800 and p.Position.Z < -1500 then table.insert(lista, p) end end
		end
	end
	return lista
end
local function estorban()
	local n = 0
	for _, p in suyas do if p.CanCollide and p.CanQuery then n += 1 end end
	return n
end
local uno, brillan = luces(ana)
local total = #sueltas(ana)
revisar("El patio está vestido", total > 150, `{total} piezas`)
revisar("En calma su luz es de jade", brillan > 0 and uno == 0, `{uno} violetas de {brillan}`)
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefeDragon" then x.quitarVida(info.vida * 0.55) end end end)
for _ = 1, 60 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 2 then break end end
M.avanzar(4)
quieto()
local dos = luces(ana)
revisar("A media vida se enfurece y se ilumina de violeta", jefe():GetAttribute("Fase") == 2 and dos > uno + 2, `fase {jefe():GetAttribute("Fase")}, {uno} → {dos} luces violetas`)
revisar("Tira los dos pilares del fondo", estorban() == 0 and #sueltas(ana) < total, `{total} piezas → {#sueltas(ana)}`)
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(Config.Jefe.ReinicioSinJugadores + 14)
teletransportar(ana, base.X, base.Z + 40) M.avanzar(4)
quieto()
revisar("Si todos se van la pelea vuelve a empezar y los pilares regresan", jefe():GetAttribute("Fase") == 1 and estorban() == 2 and #sueltas(ana) == total and luces(ana) == 0, `fase {jefe():GetAttribute("Fase")}, {estorban()} pilares, {#sueltas(ana)} de {total} piezas`)

-- ===== La pelea ===== : suelto, usa todos sus ataques por turnos sin salirse de su patio; enfurecido, también los nuevos
local gestos, efecto = {}, Combate.efecto
local faroles, conPremio, malditas = 0, 0, 0
Combate.efecto = function(tipo, cercaDe, d)
	if tipo == "cuadro" and d and d.cae then
		faroles += 1
		if (suyo().entidad.abierto or 0) > M.tiempo() + 1 then conPremio += 1 end
	end
	if tipo == "campana" and d and d.maldita then malditas += 1 end
	if tipo == "gesto" and d and d.gesto then gestos[d.gesto] = (gestos[d.gesto] or 0) + 1 end
	return efecto(tipo, cercaDe, d)
end
local function todos(lista)
	local faltan = {}
	for _, g in lista do if not gestos[g] then table.insert(faltan, g) end end
	return #faltan == 0, "falta " .. table.concat(faltan, ", ")
end
local function pelear(segundos) -- Ana se queda y aguanta; se anota lo más que él se aleja del centro
	local lejos = 0
	for _ = 1, segundos * 2 do
		J.estado(ana).entidad.invulnerable = 1e9
		hum(ana).Health = hum(ana).MaxHealth
		M.avanzar(0.5)
		if jefe() then lejos = math.max(lejos, plano(jefe().Position - base.Position).Magnitude) end
	end
	return lejos
end
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
local lejos = pelear(40)
local estan, cuales = todos({ "zarpazo", "cristales", "aliento", "coletazo", "salto" })
revisar("Suelto, usa todos sus ataques por turnos", estan, cuales)
revisar("Los faroles del cielo caen sobre la gente mientras pelea, y paran cuando está tirado", faroles >= 10 and faroles <= 22 and conPremio == 0, `{faroles} faroles, {conPremio} con él tirado`)
revisar("…sin salirse de su patio", lejos < 62, `hasta {math.floor(lejos)} studs del centro`)
revisar("…y sin los de enfurecido", not gestos.perla and not gestos.espiritu and not gestos.caida and not gestos.vendaval and malditas == 0)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.quitarVida(info.vida * 0.52) end)
for _ = 1, 40 do pelear(0.5) if jefe():GetAttribute("Fase") == 2 then break end end
revisar("En plena pelea también se enfurece", jefe():GetAttribute("Fase") == 2 and gestos.fase == 1, `fase {jefe():GetAttribute("Fase")}`)
gestos = {}
lejos = pelear(64)
estan, cuales = todos({ "zarpazo", "perla", "salto", "cristales", "aliento", "coletazo", "espiritu", "caida", "vendaval" })
revisar("Enfurecido usa los nueve", estan, cuales)
revisar("…sus campanas malditas doblan solas", malditas >= 4 and malditas <= 11, malditas)
revisar("…y tampoco se sale", lejos < 62, `hasta {math.floor(lejos)} studs del centro`)
revisar("Sigue vivo: no se muere solo", jefe() ~= nil and suyo().vida > 0)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.abierto = 0 suyo().entidad.quitarVida(1e7, J.estado(ana).entidad, "Martillo") end)
M.avanzar(2)
revisar("Al quitarle toda la vida cae de verdad", jefe() == nil)
M.avanzar(8)
local queda = 0
for _, p in M.workspace:GetDescendants() do
	if p.d.lado == ana and p:IsA("BasePart") and p:GetAttribute("Base") and p:GetAttribute("De") and p.Position.Y < 3000 and (p.Position - base.Position).Magnitude < 110 then queda += 1 end
end
revisar("Y de su cuerpo no queda nada en pantalla", queda == 0, `{queda} piezas`)
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
