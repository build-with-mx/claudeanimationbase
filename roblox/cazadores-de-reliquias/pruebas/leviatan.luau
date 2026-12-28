-- El Leviatán del Abismo: su templo hundido, el barco encallado por el que se llega y se regresa, las columnas que rompen sus tentáculos,
-- su agua que se vuelve violeta y la pelea por turnos. Con su modelo puesto.
vestir("JefeLeviatan")
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local base, mapa, info = BASES.JefeLeviatan, M.workspace.Mapa, Config.Enemigos.JefeLeviatan
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 30, if i == 1 then { "Martillo|6", "Rayo|6" } else { "Lanza|6", "Fuego|6" }, 26, 1) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeLeviatan") end
local function suyo()
	for _, x in Enemigos.lista() do if x.tipo == "JefeLeviatan" then return x end end
	return nil
end
local function quieto() suyo().entidad.aturdido = 1e9 end

-- ===== El templo =====
local filtro = { FilterDescendantsInstances = { mapa } }
local ESTORBAN = { Columna = true, AnclaMar = true, FarolMar = true, TesoroMar = true, CoralRojo = true, CoralAbanico = true, CostillasMar = true, Escombro = true, Casco = true, Bodega = true, Roca = true } -- a propósito
local malos, alto, tapados = 0, 0, {}
for x = -69.7, 71, 5.3 do -- sin caer justo en las juntas de las losas
	for z = -69.7, 71, 5.3 do
		if x * x + z * z < 72 * 72 then
			local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
			local que = t and t.Instance.Name
			if ESTORBAN[que] then
				if x * x + z * z < 52 * 52 and que ~= "Columna" and que ~= "TesoroMar" then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
				continue
			end
			if not t or t.Position.Y > 0.42 or t.Position.Y < -0.6 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
			if t then alto = math.max(alto, t.Position.Y) end
		end
	end
end
revisar("El piso de su templo está libre y parejo", malos == 0, `{table.concat(tapados, " ")} lo más alto {math.floor(alto * 100) / 100}`)
local huecos = 0
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 16, 25, 45, 60, 85 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 128, filtro) ~= nil end
	if not tapado then huecos += 1 end
end
revisar("No hay por dónde salirse, ni por los arcos que dan al mar", huecos == 0, `{huecos} direcciones abiertas`)
revisar("El jefe cabe parado en el centro", M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro) == nil)
revisar("Espera viendo hacia quien llega", jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99)
local suyas, firmes, rotas = {}, 0, 0
for _, p in mapa:GetChildren() do
	if p.Name == "Columna" and Config.dentro(Config.Abismo, p.Position) then
		if p:GetAttribute("Suya") == "JefeLeviatan" then table.insert(suyas, p) elseif p.Size.Y > 15 then firmes += 1 else rotas += 1 end
	end
end
revisar("Seis columnas para taparse, cuatro de ellas las rompe él, y otras cuatro rotas en la orilla", #suyas == 4 and firmes == 2 and rotas == 4, `{#suyas}, {firmes} y {rotas}`)

-- ===== El barco encallado =====
local arriba, abajo = mapa:FindFirstChild("BajadaAbismo"), mapa:FindFirstChild("SalidaAbismo")
local function dentro(j) return Config.dentro(Config.Abismo, raiz(j).Position) end
local function letra(j, p)
	local x
	M.lanzarEn(j, function() local q = p:FindFirstChildOfClass("ProximityPrompt") x = `{q.ActionText} · {q.ObjectText}` end)
	return x
end
quieto()
revisar("El barco dice a dónde lleva y para qué nivel es", string.find(letra(ana, arriba), "nivel 30", 1, true) ~= nil, letra(ana, arriba))
local frente = mapa:FindFirstChild("EntradaAbismo").CFrame
local junto = frente * v3(0, 0, -13.4)
teletransportar(ana, junto.X, junto.Z) mirar(ana, frente.Position) M.avanzar(1.5)
revisar("Se puede entrar a la bodega", M.workspace:Raycast(frente * v3(0, 3, -26), frente:VectorToWorldSpace(v3(0, 0, 1)) * 14, filtro) == nil)
local antes = raiz(ana).Position
revisar("Junto al agua de la bodega se puede bajar", M.letrero(ana, arriba))
M.avanzar(0.9)
local cerca = plano(raiz(ana).Position - base * v3(0, 0, 54)).Magnitude
revisar("Aparece en el templo, viendo al Leviatán", dentro(ana) and cerca < 4 and raiz(ana).CFrame.LookVector:Dot(plano(jefe().Position - raiz(ana).Position).Unit) > 0.95, `a {math.floor(cerca)} studs`)
revisar("Beto no se movió", not dentro(beto))
M.avanzar(4.5)
revisar("El vigilante de trampas no la regresa", dentro(ana) and hum(ana).WalkSpeed > 0)
revisar("La cortina ya se cerró detrás de ella", jefe():GetAttribute("Cortina") == true)
M.foto({ nombre = "llega", gui = ana })
teletransportar(ana, abajo.Position.X - 6, abajo.Position.Z) M.avanzar(1)
revisar("Mientras pelea no se puede regresar", not M.letrero(ana, abajo))
abrirCortina("JefeLeviatan")
revisar("Adentro dice por dónde se regresa", letra(ana, abajo) == "Salir a flote · Las ruinas" and M.letrero(ana, abajo), letra(ana, abajo))
M.avanzar(1.5)
revisar("Sale junto al barco", not dentro(ana) and plano(raiz(ana).Position - antes).Magnitude < 24, `a {math.floor(plano(raiz(ana).Position - antes).Magnitude)} studs`)

-- ===== A media vida salen sus tentáculos =====
for i, j in { ana, beto } do teletransportar(j, base.X + 34, base.Z + i * 8 - 12) end
M.avanzar(3)
local function cuerpo(j) -- lo que se ve de él en su pantalla: cuello y cabeza, tentáculos, y sus luces violetas
	local n, tentaculos, violetas, luces = 0, 0, 0, 0
	for _, m in M.workspace:GetDescendants() do
		if m.d.lado == j and m:IsA("BasePart") and m:GetAttribute("Base") and m:GetAttribute("De") and (m.Position - jefe().Position).Magnitude < 110 then
			local de = tostring(m:GetAttribute("De"))
			if string.find(de, "^Tentaculo") then tentaculos += 1 elseif string.find(de, "^Cuello") or string.find(de, "^Cabeza") then n += 1 end
			if m.Material == M.Enum.Material.Neon then
				luces += 1
				if m.Color.R > 0.4 and m.Color.B > 0.8 and m.Color.G < 0.75 then violetas += 1 end
			end
		end
	end
	return { cuerpo = n, tentaculos = tentaculos, luces = luces, violetas = violetas }
end
local function sueltas(j) -- las piezas de su escenario, en su pantalla
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Paisaje" and f.d.lado == j then
			for _, p in f:GetDescendants() do if p:IsA("BasePart") and p.Position.X < -1800 and p.Position.Z > 0 then table.insert(lista, p) end end
		end
	end
	return lista
end
local function aguaDe(j) -- el color de las olas del piso
	for _, p in sueltas(j) do
		local v = p.Name == "Olas" and p:FindFirstChildWhichIsA("Beam")
		if v then
			return v.Color[1]
		end
	end
	return nil
end
local function estorban()
	local n = 0
	for _, p in suyas do if p.CanCollide and p.CanQuery then n += 1 end end
	return n
end
local uno, total, color = cuerpo(ana), #sueltas(ana), aguaDe(ana)
revisar("En su primera fase no se le ven tentáculos", uno.cuerpo > 8 and uno.tentaculos == 0, `{uno.cuerpo} piezas de cuello y cabeza, {uno.tentaculos} de tentáculos`)
revisar("El templo está vestido y corre agua por el piso", total > 100 and color ~= nil and color.G > color.R, `{total} piezas`)
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefeLeviatan" then x.quitarVida(info.vida * 0.55) end end end)
for _ = 1, 60 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 2 then break end end
M.avanzar(4)
quieto()
local dos, luego = cuerpo(ana), aguaDe(ana)
revisar("A media vida salen sus cuatro tentáculos y se ilumina de violeta", jefe():GetAttribute("Fase") == 2 and dos.tentaculos >= 12 and dos.violetas > uno.violetas, `fase {jefe():GetAttribute("Fase")}, {dos.tentaculos} piezas de tentáculos, {uno.violetas} → {dos.violetas} de {dos.luces} luces violetas`)
revisar("Rompen cuatro columnas al salir", estorban() == 0 and #sueltas(ana) < total, `{total} piezas → {#sueltas(ana)}`)
revisar("Y el agua del templo también cambia", luego ~= nil and luego.R > color.R + 0.1, luego and `{math.floor(luego.R * 255)},{math.floor(luego.G * 255)},{math.floor(luego.B * 255)}`)
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(Config.Jefe.ReinicioSinJugadores + 14)
teletransportar(ana, base.X + 40, base.Z) M.avanzar(4)
quieto()
local fin2 = aguaDe(ana)
revisar("Si todos se van la pelea vuelve a empezar: las columnas regresan y el agua se calma", jefe():GetAttribute("Fase") == 1 and estorban() == 4 and #sueltas(ana) == total and fin2 ~= nil and math.abs(fin2.R - color.R) < 0.05, `fase {jefe():GetAttribute("Fase")}, {estorban()} columnas, {#sueltas(ana)} de {total} piezas`)

-- ===== La pelea ===== : suelto, usa todos sus ataques por turnos sin salirse del templo; enfurecido, también los nuevos
local gestos, efecto = {}, Combate.efecto
local geiseres, conPremio = 0, 0
Combate.efecto = function(tipo, cercaDe, d)
	if tipo == "cuadro" and d and d.brota then
		geiseres += 1
		if (suyo().entidad.abierto or 0) > M.tiempo() then conPremio += 1 end
	end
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
local lejos = pelear(38)
local estan, cuales = todos({ "mordida", "coletazo", "chorro", "marejada", "zambullida", "salto" })
revisar("Suelto, usa todos sus ataques por turnos", estan, cuales)
revisar("El templo hace agua: revientan géiseres bajo la gente mientras pelea, y paran mientras está tendido", geiseres >= 8 and geiseres <= 20 and conPremio == 0, `{geiseres} géiseres, {conPremio} con él tendido`)
revisar("…sin salirse de su templo", lejos < 72, `hasta {math.floor(lejos)} studs del centro`)
revisar("…y sin los de enfurecido", not gestos.azote and not gestos.rugido and not gestos.remolino)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.quitarVida(info.vida * 0.52) end)
for _ = 1, 40 do pelear(0.5) if jefe():GetAttribute("Fase") == 2 then break end end
revisar("En plena pelea también se enfurece", jefe():GetAttribute("Fase") == 2 and gestos.fase == 1, `fase {jefe():GetAttribute("Fase")}`)
gestos = {}
lejos = pelear(58)
estan, cuales = todos({ "mordida", "azote", "chorro", "rugido", "zambullida", "salto", "marejada", "coletazo", "remolino", "tentaculo" })
revisar("Enfurecido usa los nueve, y sus tentáculos pegan por su cuenta", estan, cuales)
revisar("…y tampoco se sale", lejos < 72, `hasta {math.floor(lejos)} studs del centro`)
revisar("Sigue vivo: no se muere solo", jefe() ~= nil and suyo().vida > 0)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.abierto = 0 suyo().entidad.quitarVida(1e7, J.estado(ana).entidad, "Martillo") end)
M.avanzar(2)
revisar("Al quitarle toda la vida cae de verdad", jefe() == nil)
M.avanzar(8)
local queda = 0
for _, p in M.workspace:GetDescendants() do
	if p.d.lado == ana and p:IsA("BasePart") and p:GetAttribute("Base") and p:GetAttribute("De") and (p.Position - base.Position).Magnitude < 110 then queda += 1 end
end
revisar("Y de su cuerpo no queda nada en pantalla", queda == 0, `{queda} piezas`)
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
