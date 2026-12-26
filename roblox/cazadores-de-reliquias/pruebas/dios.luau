-- El Dios Olvidado: su plaza sobre las nubes, la puerta que sólo se abre con los ocho sellos, los pedestales que avisan qué recuerda, el
-- eclipse a media pelea, los bloques que tapan y la pelea por turnos. Con su modelo puesto.
-- PARTES: parte=plaza | parte=pelea
local PARTE = M.datos.parte
vestir("JefeDios")
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local base, mapa, info = BASES.JefeDios, M.workspace.Mapa, Config.Enemigos.JefeDios
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 45, if i == 1 then { "Martillo|7", "Rayo|7" } else { "Lanza|7", "Fuego|7" }, 40, 2) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeDios") end
local function suyo()
	for _, x in Enemigos.lista() do if x.tipo == "JefeDios" then return x end end
	return nil
end
local function quieto() suyo().entidad.aturdido = 1e9 end

-- ===== La plaza =====
if PARTE ~= "pelea" then
local filtro = { FilterDescendantsInstances = { mapa } }
local ESTORBAN = { Columna = true, Pedestal = true, Torre = true, Barandal = true, Cara = true, Mano = true, BraseroCielo = true, Grada = true, Alfarda = true, Respaldo = true, Ala = true, Arco = true } -- a propósito
local malos, tapados = 0, {}
for x = -77, 77, 5.3 do -- sin caer justo en las juntas
	for z = -77, 77, 5.3 do
		local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
		local que = t and t.Instance.Name
		if ESTORBAN[que] then
			if x * x + z * z < 36 * 36 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
		elseif not t or math.abs(t.Position.Y) > 0.3 then
			malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`)
		end
	end
end
revisar("El piso de la plaza está libre y parejo", malos == 0, table.concat(tapados, " "))
local huecos = {}
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 16, 25, 45, 60, 85 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 150, filtro) ~= nil end
	if not tapado then table.insert(huecos, tostring(g)) end
end
revisar("No hay por dónde caerse al vacío, ni por la salida", #huecos == 0, `direcciones abiertas: {table.concat(huecos, " ")}`)
local casa = info.jefe.casa
revisar("El dios cabe donde espera y en el centro", M.workspace:Raycast(v3(casa.X, 40, casa.Z), v3(0, -36, 0), filtro) == nil and M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro) == nil)
revisar("Espera frente a su trono, viendo hacia quien llega", jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99 and plano(jefe().Position - casa).Magnitude < 1)
local sellos, tapadas = {}, 0
for _, p in mapa:GetChildren() do
	local cual = p:GetAttribute("Emblema")
	if cual then
		sellos[cual] = p
		local ojo = base * v3(0, 6.5, 0)
		local t = M.workspace:Raycast(ojo, (v3(p.Position.X, 6.5, p.Position.Z) - ojo) * 1.1, filtro)
		if not t or t.Instance ~= p then tapadas += 1 table.insert(tapados, `{cual}: {t and t.Instance.Name}`) end
	end
end
local van = 0
for _, s in Config.Sellos do if sellos[s.jefe] then van += 1 end end
revisar("Hay un pedestal por cada uno de los otros ocho jefes, y desde el centro se ven todos", van == 8 and #Config.Sellos == 8 and tapadas == 0, `{van} pedestales, tapados: {table.concat(tapados, " ")}`)

-- ===== La puerta de los ocho sellos =====
local arriba, abajo, disco = mapa:FindFirstChild("OchoSellos"), mapa:FindFirstChild("SalidaAtrio"), mapa:FindFirstChild("DiscoSellos")
local function dentro(j) return Config.dentro(Config.Atrio, raiz(j).Position) end
local function letra(j, p)
	local x
	M.lanzarEn(j, function() local q = p:FindFirstChildOfClass("ProximityPrompt") x = `{q.ActionText} · {q.ObjectText}` end)
	return x
end
local function choca(j) local x M.lanzarEn(j, function() x = disco.CanCollide end) return x end -- en su pantalla
quieto()
local frente = mapa:FindFirstChild("EntradaAtrio").CFrame
local function alaPuerta(j, l)
	local p = frente * v3(l, 0, -17)
	teletransportar(j, p.X, p.Z) mirar(j, frente.Position) M.avanzar(1.5)
end
revisar("Los escalones de la puerta están libres", M.workspace:Raycast(frente * v3(0, 3.5, -30), frente:VectorToWorldSpace(v3(0, 0, 1)) * 20, filtro) == nil)
for i, s in Config.Sellos do if i < 8 then J.estado(ana).partida.vencidos[s.jefe] = 1 end end
M.lanzarEn("servidor", function() J.publicar(J.estado(ana)) end)
alaPuerta(ana, -3) alaPuerta(beto, 3)
revisar("La puerta dice a dónde lleva y para qué nivel es", string.find(letra(ana, arriba), "nivel 45", 1, true) ~= nil, letra(ana, arriba))
revisar("Con siete sellos el disco sigue cerrado", choca(ana) == true and choca(beto) == true)
M.letrero(ana, arriba)
M.avanzar(1)
revisar("…y no te deja cruzar", not dentro(ana))
J.estado(ana).partida.vencidos.JefeDragon = 1
M.lanzarEn("servidor", function() J.publicar(J.estado(ana)) end)
M.avanzar(4)
revisar("Con los ocho el disco se quita, sólo en su pantalla", choca(ana) == false and choca(beto) == true, `Ana {choca(ana)}, Beto {choca(beto)}`)
local antes = raiz(ana).Position
revisar("Se puede cruzar", M.letrero(ana, arriba))
M.avanzar(0.9)
local cerca = plano(raiz(ana).Position - base * v3(0, 0, 61)).Magnitude
revisar("Aparece en la plaza, viendo al Dios", dentro(ana) and cerca < 5 and raiz(ana).CFrame.LookVector:Dot(plano(jefe().Position - raiz(ana).Position).Unit) > 0.95, `a {math.floor(cerca)} studs`)
M.letrero(beto, arriba)
M.avanzar(0.9)
revisar("Beto, sin sellos, se queda afuera", not dentro(beto))
M.avanzar(4.5)
revisar("El vigilante de trampas no la regresa", dentro(ana) and hum(ana).WalkSpeed > 0)
revisar("La cortina ya se cerró detrás de ella", jefe():GetAttribute("Cortina") == true)
M.foto({ nombre = "llega", gui = ana })
teletransportar(ana, abajo.Position.X, abajo.Position.Z - 12) M.avanzar(1)
revisar("Mientras pelea no se puede regresar", not M.letrero(ana, abajo))
abrirCortina("JefeDios")
revisar("Adentro dice por dónde se regresa", letra(ana, abajo) == "Volver · El refugio" and M.letrero(ana, abajo), letra(ana, abajo))
M.avanzar(1.5)
revisar("Sale junto a la puerta", not dentro(ana) and plano(raiz(ana).Position - antes).Magnitude < 24, `a {math.floor(plano(raiz(ana).Position - antes).Magnitude)} studs`)

-- ===== A media vida se le cae la máscara y llega el eclipse =====
for i, j in { ana, beto } do teletransportar(j, base.X + i * 8 - 12, base.Z + 34) end
M.avanzar(3)
local Lighting = M.servicios.Lighting
local function hora(j) local x M.lanzarEn(j, function() x = Lighting.ClockTime end) return x end
local function violetas() -- cuántos de los fuegos y luces de la plaza van de violeta en la pantalla de Ana
	local n, total = 0, 0
	M.lanzarEn(ana, function()
		for _, p in mapa:GetChildren() do
			if p:GetAttribute("Furia_JefeDios") then
				for _, l in p:GetDescendants() do
					if l:IsA("PointLight") then
						total += 1
						if l.Color.B > 0.9 and l.Color.G < 0.6 then n += 1 end
					end
				end
			end
		end
	end)
	return n, total
end
local uno, brillan = violetas()
revisar("En calma es de día y su luz es de oro", math.abs(hora(ana) - Config.Climas.Atrio.hora) < 0.1 and brillan > 8 and uno == 0, `hora {hora(ana)}, {uno} violetas de {brillan}`)
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefeDios" then x.quitarVida(info.vida * 0.55) end end end)
for _ = 1, 60 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 2 then break end end
M.avanzar(6)
quieto()
local dos = violetas()
revisar("A media vida llega el eclipse", jefe():GetAttribute("Fase") == 2 and jefe():GetAttribute("Noche") == true and math.abs(hora(ana) - Config.Climas.Eclipse.hora) < 0.1, `fase {jefe():GetAttribute("Fase")}, hora {hora(ana)}`)
revisar("…y los fuegos se vuelven violetas", dos == brillan, `{dos} de {brillan}`)
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(3)
revisar("Afuera sigue siendo de día", math.abs(hora(ana) - Config.Climas[Config.Pueblo.clima].hora) < 0.1, hora(ana))
M.avanzar(Config.Jefe.ReinicioSinJugadores + 14)
teletransportar(ana, base.X, base.Z + 40) M.avanzar(4)
quieto()
revisar("Si todos se van la pelea vuelve a empezar y regresa el sol", jefe():GetAttribute("Fase") == 1 and jefe():GetAttribute("Noche") ~= true and math.abs(hora(ana) - Config.Climas.Atrio.hora) < 0.1 and violetas() == 0, `fase {jefe():GetAttribute("Fase")}, hora {hora(ana)}`)

end
if PARTE == "plaza" then fin() return end
teletransportar(ana, base.X, base.Z + 40) M.avanzar(4)
local Lighting = M.servicios.Lighting
local function hora(j) local x M.lanzarEn(j, function() x = Lighting.ClockTime end) return x end

-- ===== La pelea ===== : suelto, usa todos sus ataques por turnos sin salirse de su plaza; enfurecido, también los nuevos
local gestos, efecto = {}, Combate.efecto
local prendidos, saetas, conPremio = {}, 0, 0
Combate.efecto = function(tipo, cercaDe, d)
	if tipo == "gesto" and d and d.gesto then
		gestos[d.gesto] = (gestos[d.gesto] or 0) + 1
		if d.gesto == "saeta" then
			saetas += 1
			if (suyo().entidad.abierto or 0) > M.tiempo() + 0.1 then conPremio += 1 end
		end
	end
	if tipo == "sello" and d and d.dura > 0 then prendidos[d.jefe] = true end
	return efecto(tipo, cercaDe, d)
end
local function todos(lista)
	local faltan = {}
	for _, g in lista do if not gestos[g] then table.insert(faltan, g) end end
	return #faltan == 0, "falta " .. table.concat(faltan, ", ")
end
local plantas = 0 -- los más bloques que hubo a la vez
local function pelear(segundos) -- Ana se queda y aguanta; se anota lo más que él se aleja del centro
	local lejos = 0
	for _ = 1, segundos * 2 do
		J.estado(ana).entidad.invulnerable = 1e9
		hum(ana).Health = hum(ana).MaxHealth
		M.avanzar(0.5)
		if jefe() then lejos = math.max(lejos, plano(jefe().Position - base.Position).Magnitude) end
		local n = 0
		for _, p in mapa:GetChildren() do if p:GetAttribute("Planta") then n += 1 end end
		plantas = math.max(plantas, n)
	end
	return lejos
end
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
local lejos = pelear(46)
local estan, cuales = todos({ "bloques", "rueda", "rendido", "filo", "palmada", "mirada", "llanto" })
revisar("Suelto, usa todos sus ataques por turnos", estan, cuales)
revisar("Las saetas salen entre ataque y ataque, y callan cuando está rendido", saetas >= 8 and saetas <= 20 and conPremio == 0, `{saetas} saetas, {conPremio} con él rendido`)
revisar("Deja bloques en la plaza, pocos", plantas >= 3 and plantas <= 12, plantas)
revisar("…sin salirse de su plaza", lejos < 58, `hasta {math.floor(lejos)} studs del centro`)
revisar("…y sin los de enfurecido", not gestos.juicio and not gestos.constelacion and not gestos.semilla and not gestos.lunas and not gestos.recuerdo)
local seis = {}
for _, q in { "JefePiedra", "JefeAutomata", "JefeAlba", "JefeGuerra", "JefeFaraon", "JefeLeviatan" } do if not prendidos[q] then table.insert(seis, q) end end
revisar("Cada recuerdo enciende su pedestal", #seis == 0, "falta " .. table.concat(seis, ", "))
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.quitarVida(info.vida * 0.52) end)
for _ = 1, 40 do pelear(0.5) if jefe():GetAttribute("Fase") == 2 then break end end
revisar("En plena pelea también se enfurece", jefe():GetAttribute("Fase") == 2 and gestos.fase == 1, `fase {jefe():GetAttribute("Fase")}`)
gestos, plantas = {}, 0
lejos = pelear(84)
estan, cuales = todos({ "juicio", "constelacion", "palmada", "semilla", "lunas", "bloques", "rueda", "filo", "mirada", "llanto" })
revisar("Enfurecido usa los diez", estan, cuales)
revisar("…y tampoco se sale", lejos < 58, `hasta {math.floor(lejos)} studs del centro`)
revisar("Sigue vivo: no se muere solo", jefe() ~= nil and suyo().vida > 0)

-- ===== El último recuerdo ===== : casi vencido se cubre, y los ocho pedestales disparan
M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.cerrado = 0 suyo().entidad.quitarVida(math.max(1, suyo().vida - info.vida * 0.1)) end)
gestos, prendidos = {}, {}
pelear(4)
revisar("Casi vencido junta los ocho recuerdos", gestos.recuerdo == 1, gestos.recuerdo)
revisar("…y mientras tanto está cubierto", jefe():GetAttribute("Cerrado") == true)
pelear(5)
local n = 0
for _ in prendidos do n += 1 end
revisar("Se encienden los ocho pedestales", n == 8, n)
pelear(1.5)
revisar("Al final queda vacío, con la guardia abierta", gestos.vacio == 1 and jefe():GetAttribute("Abierto") == true and jefe():GetAttribute("Cerrado") ~= true, `vacío {gestos.vacio}`)
pelear(24)
revisar("Y no lo repite", gestos.recuerdo == 1, gestos.recuerdo)

M.lanzarEn("servidor", function() suyo().entidad.invulnerable = 0 suyo().entidad.abierto = 0 suyo().entidad.quitarVida(1e7, J.estado(ana).entidad, "Martillo") end)
M.avanzar(2)
revisar("Al quitarle toda la vida cae de verdad", jefe() == nil)
M.avanzar(14)
local queda = 0
for _, p in M.workspace:GetDescendants() do
	if p.d.lado == ana and p:IsA("BasePart") and p:GetAttribute("Base") and p:GetAttribute("De") and p.Position.Y < 3000 and (p.Position - base.Position).Magnitude < 90 then queda += 1 end
end
local plantadas = 0
for _, p in mapa:GetChildren() do if p:GetAttribute("Planta") then plantadas += 1 end end
revisar("Y de su cuerpo y sus bloques no queda nada", queda == 0 and plantadas == 0, `{queda} piezas, {plantadas} bloques`)
revisar("Al caer regresa el sol", math.abs(hora(ana) - Config.Climas.Atrio.hora) < 0.1, hora(ana))
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
