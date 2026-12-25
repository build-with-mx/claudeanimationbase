-- El Fénix de Ceniza: su cráter, la Pluma Eterna por la que se llega y se regresa, las columnas que tira al renacer, su fase de huevo
-- y el fuego que se vuelve azul. Con su modelo puesto.
vestir("JefeFenix")
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local base, mapa, info = BASES.JefeFenix, M.workspace.Mapa, Config.Enemigos.JefeFenix
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 25, if i == 1 then { "Martillo|5", "Rayo|5" } else { "Lanza|5", "Hielo|5" }, 22, 1) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeFenix") end
local function suyo()
	for _, x in Enemigos.lista() do if x.tipo == "JefeFenix" then return x end end
	return nil
end
local function quieto() suyo().entidad.aturdido = 1e9 end

-- ===== El cráter =====
local filtro = { FilterDescendantsInstances = { mapa } }
local ESTORBAN = { Columna = true, Nido = true, Huevo = true, Ceniza = true, HuevoFosil = true, PlumaPetrea = true, PlumaEterna = true, Anillo = true } -- a propósito
local malos, alto, tapados = 0, 0, {}
for x = -54.7, 57, 5.3 do -- sin caer justo en las juntas de las losas
	for z = -54.7, 57, 5.3 do
		if x * x + z * z < 66 * 66 then
			local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
			local que = t and t.Instance.Name
			if ESTORBAN[que] then
				if x * x + z * z < 48 * 48 and que ~= "Columna" then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
				continue
			end
			if not t or t.Position.Y > 0.42 or t.Position.Y < -0.3 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
			if t then alto = math.max(alto, t.Position.Y) end
		end
	end
end
revisar("El piso de su cráter está libre y parejo", malos == 0, `{table.concat(tapados, " ")} lo más alto {math.floor(alto * 100) / 100}`)
local huecos = 0
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 25, 45, 60, 85 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 128, filtro) ~= nil end
	if not tapado then huecos += 1 end
end
revisar("No hay por dónde salirse", huecos == 0, `{huecos} direcciones abiertas`)
revisar("El jefe cabe parado en el centro", M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro) == nil)
revisar("Espera viendo hacia quien llega", jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99)
local bajas, altas = {}, 0
for _, p in mapa:GetChildren() do
	if p.Name == "Columna" and Config.dentro(Config.Nido, p.Position) then
		if p:GetAttribute("Suya") == "JefeFenix" then table.insert(bajas, p) elseif p.Size.Y > 15 then altas += 1 end
	end
end
local pasa = true
for _, p in bajas do pasa = pasa and p.Position.Y + p.Size.Y / 2 <= 11 end
revisar("Seis columnas bajas para taparse (les pasa por encima) y ocho altas en la orilla", #bajas == 6 and altas == 8 and pasa, `{#bajas} y {altas}`)

-- ===== La Pluma Eterna =====
local arriba, abajo = mapa:FindFirstChild("SubidaNido"), mapa:FindFirstChild("SalidaNido")
local function dentro(j) return Config.dentro(Config.Nido, raiz(j).Position) end
local function letra(j, p)
	local x
	M.lanzarEn(j, function() local q = p:FindFirstChildOfClass("ProximityPrompt") x = `{q.ActionText} · {q.ObjectText}` end)
	return x
end
quieto()
revisar("La pluma dice a dónde lleva", letra(ana, arriba) == "Tocar · La Pluma Eterna (nivel 25)", letra(ana, arriba))
local frente = mapa:FindFirstChild("EntradaNido").CFrame
local junto = frente * v3(0, 0, -7)
teletransportar(ana, junto.X, junto.Z) mirar(ana, frente.Position) M.avanzar(1.5)
revisar("Se puede entrar al anillo hasta la pluma", M.workspace:Raycast(frente * v3(0, 3, -16), frente:VectorToWorldSpace(v3(0, 0, 1)) * 9, filtro) == nil)
local antes = raiz(ana).Position
revisar("Junto a ella se puede tocar", M.letrero(ana, arriba))
M.avanzar(0.9)
local cerca = plano(raiz(ana).Position - base * v3(0, 0, 47)).Magnitude
revisar("Aparece en el cráter, viendo al Fénix", dentro(ana) and cerca < 4 and raiz(ana).CFrame.LookVector:Dot(plano(jefe().Position - raiz(ana).Position).Unit) > 0.95, `a {math.floor(cerca)} studs`)
revisar("Beto no se movió", not dentro(beto))
M.avanzar(4.5)
revisar("El vigilante de trampas no la regresa", dentro(ana) and hum(ana).WalkSpeed > 0)
revisar("La cortina ya se cerró detrás de ella", jefe():GetAttribute("Cortina") == true)
M.foto({ nombre = "llega", gui = ana })
teletransportar(ana, abajo.Position.X - 6, abajo.Position.Z) M.avanzar(1)
revisar("Mientras pelea no se puede regresar", not M.letrero(ana, abajo))
abrirCortina("JefeFenix")
revisar("Adentro dice por dónde se regresa", letra(ana, abajo) == "Volver · Las ruinas" and M.letrero(ana, abajo), letra(ana, abajo))
M.avanzar(1.5)
revisar("Sale junto a la pluma de las ruinas", not dentro(ana) and plano(raiz(ana).Position - antes).Magnitude < 24, `a {math.floor(plano(raiz(ana).Position - antes).Magnitude)} studs`)

-- ===== Muere, se vuelve huevo y renace =====
for i, j in { ana, beto } do teletransportar(j, base.X + 34, base.Z + i * 8 - 12) end
M.avanzar(3)
local function cuerpo(j) -- lo que se ve de él en su pantalla: piezas del cuerpo, del huevo y cuántas de sus luces son azules
	local n, huevo, azules, luces = 0, 0, 0, 0
	for _, m in M.workspace:GetDescendants() do
		if m.d.lado == j and m:IsA("BasePart") and m:GetAttribute("Base") and (m.Position - jefe().Position).Magnitude < 60 then
			local de = tostring(m:GetAttribute("De"))
			if string.find(de, "^Huevo") then huevo += 1 elseif string.find(de, "^Torso") or string.find(de, "^Ala") or string.find(de, "^Cabeza") then n += 1 end
			if m.Material == M.Enum.Material.Neon and not string.find(de, "^Huevo") then
				luces += 1
				if m.Color.B > 0.9 then azules += 1 end
			end
		end
	end
	return { cuerpo = n, huevo = huevo, luces = luces, azules = azules }
end
local function sueltas(j) -- las piezas de su escenario, en su pantalla
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Paisaje" and f.d.lado == j then
			for _, p in f:GetDescendants() do if p:IsA("BasePart") and p.Position.X > 1800 and p.Position.Z > 0 then table.insert(lista, p) end end
		end
	end
	return lista
end
local function brillanAzul(j)
	local n = 0
	for _, p in sueltas(j) do if p.Material == M.Enum.Material.Neon and p.Color.B > 0.9 and p.Color.R < 0.95 then n += 1 end end
	return n
end
local function estorban()
	local n = 0
	for _, p in bajas do if p.CanCollide and p.CanQuery then n += 1 end end
	return n
end
local vivo1, total = cuerpo(ana), #sueltas(ana)
revisar("De pie se ve su cuerpo y ningún huevo", vivo1.cuerpo > 8 and vivo1.huevo == 0 and vivo1.azules <= 2, `{vivo1.cuerpo} piezas, {vivo1.huevo} de huevo, {vivo1.azules} luces azules`)
revisar("El cráter está vestido y arde en naranja", total > 100 and brillanAzul(ana) == 0, `{total} piezas`)
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefeFenix" then x.quitarVida(info.vida * 0.55) end end end)
for _ = 1, 60 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 3 then break end end
revisar("A media vida muere y queda el huevo", jefe():GetAttribute("Fase") == 3)
M.avanzar(1)
local huevo = cuerpo(ana)
revisar("Mientras es huevo su cuerpo no se ve", huevo.cuerpo == 0 and huevo.huevo > 2, `{huevo.cuerpo} piezas, {huevo.huevo} de huevo`)
for _ = 1, 60 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 2 then break end end
M.avanzar(3)
quieto()
local dos = cuerpo(ana)
revisar("Renace con fuego azul", jefe():GetAttribute("Fase") == 2 and dos.cuerpo > 8 and dos.huevo == 0 and dos.azules >= dos.luces - 3, `fase {jefe():GetAttribute("Fase")}, {dos.cuerpo} piezas, {dos.azules} de {dos.luces} luces azules`)
revisar("Las columnas de en medio se cayeron", estorban() == 0 and #sueltas(ana) < total, `{total} piezas → {#sueltas(ana)}`)
revisar("Y el fuego del cráter también es azul", brillanAzul(ana) >= 12, brillanAzul(ana))
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(Config.Jefe.ReinicioSinJugadores + 14)
teletransportar(ana, base.X + 40, base.Z) M.avanzar(3)
quieto()
revisar("Si todos se van la pelea vuelve a empezar: las columnas regresan y el cráter vuelve a arder naranja", jefe():GetAttribute("Fase") == 1 and estorban() == 6 and #sueltas(ana) == total and brillanAzul(ana) == 0, `fase {jefe():GetAttribute("Fase")}, {estorban()} columnas, {#sueltas(ana)} de {total} piezas, {brillanAzul(ana)} azules`)

-- ===== La pelea ===== : suelto, usa todos sus ataques por turnos sin salirse del cráter; renacido, también los nuevos
local gestos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, cerca, d)
	if tipo == "gesto" and d and d.gesto then gestos[d.gesto] = (gestos[d.gesto] or 0) + 1 end
	return efecto(tipo, cerca, d)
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
local lejos = pelear(24)
local estan, cuales = todos({ "abanico", "estela", "lluvia", "vendaval" })
revisar("Suelto, usa sus cuatro ataques por turnos", estan, cuales)
revisar("…sin salirse de su cráter", lejos < 64, `hasta {math.floor(lejos)} studs del centro`)
revisar("…y sin los del renacido", not gestos.columnas and not gestos.rueda)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.quitarVida(info.vida * 0.52) end)
for _ = 1, 80 do pelear(0.5) if jefe():GetAttribute("Fase") == 2 then break end end
revisar("En plena pelea también muere, se vuelve huevo y renace", jefe():GetAttribute("Fase") == 2 and gestos.fase == 1 and gestos.renace == 1 and (gestos.late or 0) >= 3, `fase {jefe():GetAttribute("Fase")}, {gestos.late or 0} latidos`)
gestos = {}
lejos = pelear(44)
estan, cuales = todos({ "abanico", "estela", "columnas", "lluvia", "vendaval", "rueda" })
revisar("Renacido usa los seis", estan, cuales)
revisar("…y tampoco se sale", lejos < 64, `hasta {math.floor(lejos)} studs del centro`)
revisar("Sigue vivo: no se muere solo", jefe() ~= nil and suyo().vida > 0)
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.abierto = 0 suyo().entidad.quitarVida(1e7, J.estado(ana).entidad, "Martillo") end)
M.avanzar(2)
revisar("Al quitarle toda la vida cae de verdad", jefe() == nil)
M.avanzar(8)
local queda = 0
for _, p in M.workspace:GetDescendants() do
	if p.d.lado == ana and p:IsA("BasePart") and p:GetAttribute("Base") and p:GetAttribute("De") and (p.Position - base.Position).Magnitude < 90 then queda += 1 end
end
revisar("Y de su cuerpo no queda nada en pantalla", queda == 0, `{queda} piezas`)
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
