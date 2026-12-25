-- El Autómata en Ruinas: su sala, el elevador por el que se baja y se sube, la chatarra que se lleva a media vida, y lo que se mueve
-- y cambia de color. Con su modelo puesto.
vestir("JefeAutomata")
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, Combate, Enemigos = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate"), M.modulo("ServerScriptService/Juego/Enemigos")
local base, mapa, info = BASES.JefeAutomata, M.workspace.Mapa, Config.Enemigos.JefeAutomata
local ana, beto = M.entrar("Ana"), M.entrar("Beto")
for _, j in { ana, beto } do robot(j) end
M.avanzar(3)
for i, j in { ana, beto } do preparar(j, 17, if i == 1 then { "Martillo|4", "Rayo|4" } else { "Lanza|4", "Hielo|4" }, 18, 1) end
local function jefe() return M.workspace.Enemigos:FindFirstChild("JefeAutomata") end
local function suyo()
	for _, x in Enemigos.lista() do if x.tipo == "JefeAutomata" then return x end end
	return nil
end
local function quieto() suyo().entidad.aturdido = 1e9 end

-- ===== La sala =====
local filtro = { FilterDescendantsInstances = { mapa } }
local malos, alto, tapados = 0, 0, {}
for x = -52, 53, 5.3 do -- sin caer justo en las juntas de las losas
	for z = -52, 53, 5.3 do
		if x * x + z * z < 62 * 62 then
			local t = M.workspace:Raycast(base * v3(x, 30, z), v3(0, -40, 0), filtro)
			local que = t and t.Instance.Name
			if que == "Columna" or que == "Chatarra" or que == "MetalFundido" or que == "Plataforma" or que == "Poste" then continue end -- eso sí estorba, a propósito
			if not t or t.Position.Y > 0.42 or t.Position.Y < -0.3 then malos += 1 table.insert(tapados, `{que} ({math.round(x)},{math.round(z)})`) end
			if t then alto = math.max(alto, t.Position.Y) end
		end
	end
end
revisar("El piso de su sala está libre y parejo", malos == 0, `{table.concat(tapados, " ")} lo más alto {math.floor(alto * 100) / 100}`)
local huecos = 0
for g = 0, 355, 5 do
	local d, tapado = v3(math.sin(math.rad(g)), 0, math.cos(math.rad(g))), true
	for _, y in { 2, 9.5, 25, 45, 60, 85 } do tapado = tapado and M.workspace:Raycast(base * v3(0, y, 0), base:VectorToWorldSpace(d) * 128, filtro) ~= nil end
	if not tapado then huecos += 1 end
end
revisar("No hay por dónde salirse", huecos == 0, `{huecos} direcciones abiertas`)
revisar("El jefe cabe parado en el centro", M.workspace:Raycast(base * v3(0, 40, 0), v3(0, -36, 0), filtro) == nil)
revisar("Espera viendo hacia el elevador", jefe().CFrame.LookVector:Dot(info.jefe.mira) > 0.99)

-- ===== El elevador =====
local arriba, abajo = mapa:FindFirstChild("BajadaFundicion"), mapa:FindFirstChild("SalidaFundicion")
local function dentro(j) return Config.dentro(Config.Fundicion, raiz(j).Position) end
local function letra(j, p)
	local x
	M.lanzarEn(j, function() local q = p:FindFirstChildOfClass("ProximityPrompt") x = `{q.ActionText} · {q.ObjectText}` end)
	return x
end
quieto()
revisar("La jaula de las ruinas dice a dónde lleva", letra(ana, arriba) == "Bajar · La Fundición Hundida (nivel 16)", letra(ana, arriba))
teletransportar(ana, 100, -80) M.avanzar(1)
M.lanzarEn("servidor", function() arriba:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(ana) end) M.avanzar(1)
revisar("Desde lejos no se puede bajar, aunque el cliente lo pida", not dentro(ana))
teletransportar(ana, 142, -78) mirar(ana, v3(142, 0, -86)) M.avanzar(1.5)
local antes = raiz(ana).Position
revisar("Junto a la jaula sí", M.letrero(ana, arriba))
M.avanzar(0.3)
revisar("Mientras la pantalla se oscurece no se mueve", not dentro(ana) and hum(ana).WalkSpeed == 0, hum(ana).WalkSpeed)
M.avanzar(0.6)
local cerca = plano(raiz(ana).Position - base * v3(0, 0, 33)).Magnitude
revisar("Aparece abajo, junto al elevador, viendo al Autómata", dentro(ana) and cerca < 4 and raiz(ana).CFrame.LookVector:Dot(plano(jefe().Position - raiz(ana).Position).Unit) > 0.95, `a {math.floor(cerca)} studs`)
revisar("Al llegar nada lo lastima todavía", J.estado(ana).entidad.invulnerable > M.tiempo())
revisar("Beto no se movió", not dentro(beto))
M.avanzar(4.5)
revisar("El vigilante de trampas no lo regresa", dentro(ana) and hum(ana).WalkSpeed > 0)
revisar("La cortina ya se cerró detrás de ella", jefe():GetAttribute("Cortina") == true)
M.foto({ nombre = "llega", gui = ana })
local r = robots[ana]
r.destino, r.cerca = base * v3(0, 0, 14), 5
M.avanzar(4)
r.destino = nil
revisar("Camina hacia él", plano(raiz(ana).Position - base * v3(0, 0, 14)).Magnitude < 8, math.floor(plano(raiz(ana).Position - base.Position).Magnitude))
teletransportar(ana, abajo.Position.X + 5, abajo.Position.Z) M.avanzar(1)
revisar("Mientras pelea no se puede regresar", not M.letrero(ana, abajo))
abrirCortina("JefeAutomata")
revisar("Abajo dice por dónde se regresa", letra(ana, abajo) == "Subir · Las ruinas" and M.letrero(ana, abajo), letra(ana, abajo))
M.avanzar(1.5)
revisar("Sale junto a la jaula de las ruinas", not dentro(ana) and plano(raiz(ana).Position - antes).Magnitude < 24, `a {math.floor(plano(raiz(ana).Position - antes).Magnitude)} studs de donde bajó`)

-- ===== Lo que se mueve y cambia =====
for i, j in { ana, beto } do teletransportar(j, base.X - 30, base.Z + i * 8 - 12) end
M.avanzar(3)
local function piezasSueltas(j) -- las de su escenario, tal como están en su pantalla
	local lista = {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Paisaje" and f.d.lado == j then
			for _, p in f:GetDescendants() do if p:IsA("BasePart") and p.Position.X > 1800 then table.insert(lista, p) end end
		end
	end
	return lista
end
local function giran(j, s) -- cuántas piezas cambiaron de sitio y cuántos grados dio la que más giró
	local eran = {}
	for _, p in piezasSueltas(j) do eran[p] = p.CFrame end
	M.avanzar(s)
	local cuantas, mayor = 0, 0
	for p, cf in eran do
		local _, a = (cf:Inverse() * p.CFrame):ToAxisAngle()
		if a > 0.01 then cuantas += 1 mayor = math.max(mayor, math.deg(a)) end
	end
	return cuantas, mayor
end
local calma, gradosCalma = giran(ana, 1)
revisar("Los engranes de los muros dan vueltas", calma >= 12, `{calma} piezas, hasta {math.floor(gradosCalma)}° por segundo`)
local function colores(j)
	local n = 0
	for _, p in piezasSueltas(j) do if p.Material == M.Enum.Material.Neon and p.Color.R > 0.95 and p.Color.G < 0.45 then n += 1 end end
	return n
end
local chatarra = {}
for _, p in mapa:GetChildren() do if p:GetAttribute("Suya") == "JefeAutomata" then table.insert(chatarra, p) end end
local function estorba()
	local n = 0
	for _, p in chatarra do if p.CanCollide and p.CanQuery then n += 1 end end
	return n
end
local montones = #piezasSueltas(ana)
revisar("Hay chatarra en las orillas y estorba", #chatarra == 16 and estorba() == 16, `{estorba()} de {#chatarra}`)
local rojosAntes = colores(ana)
M.lanzarEn("servidor", function() suyo().entidad.aturdido = 0 end)
M.lanzarEn("servidor", function() for x in Combate.entidades do if x.nombre == "JefeAutomata" then x.quitarVida(info.vida * 0.55) end end end)
for _ = 1, 40 do M.avanzar(0.25) if jefe() and jefe():GetAttribute("Fase") == 2 then break end end
revisar("A media vida cambia de fase", jefe():GetAttribute("Fase") == 2)
M.avanzar(4.5)
quieto()
revisar("La chatarra ya no estorba: se la llevó", estorba() == 0 and #piezasSueltas(ana) < montones, `{montones} piezas → {#piezasSueltas(ana)}`)
local furia, gradosFuria = giran(ana, 0.5)
revisar("Con él enojado los engranes corren", furia >= calma and gradosFuria * 2 > gradosCalma * 2, `{math.floor(gradosCalma)}° → {math.floor(gradosFuria * 2)}° por segundo`)
revisar("Y lo que brilla se pone rojo", colores(ana) >= rojosAntes + 10, `{rojosAntes} → {colores(ana)}`)
for _, j in { ana, beto } do teletransportar(j, 0, 30) end
M.avanzar(Config.Jefe.ReinicioSinJugadores + 14)
teletransportar(ana, base.X - 40, base.Z) M.avanzar(3)
quieto()
revisar("Si todos se van la pelea vuelve a empezar: la chatarra regresa y la sala se calma", jefe():GetAttribute("Fase") == 1 and estorba() == 16 and #piezasSueltas(ana) == montones and colores(ana) == rojosAntes, `fase {jefe():GetAttribute("Fase")}, {estorba()} montones, {#piezasSueltas(ana)} de {montones} piezas, {colores(ana)} rojas`)

-- ===== La pelea entera =====: contra dos robots de nivel 17, con su modelo puesto (el guion corre de principio a fin).
for _, j in { ana, beto } do
	local p = J.estado(j).partida
	for _, antes in { "JefePiedra", "JefeAlba", "JefeFaraon" } do p.vencidos[antes] = 1 end -- si no, regresaría a la misión de quien le falta
	p.mision = mision("automata")
end
local gestos, efecto = {}, Combate.efecto
Combate.efecto = function(tipo, pos, d)
	if tipo == "gesto" and d and d.gesto then gestos[d.gesto] = (gestos[d.gesto] or 0) + 1 end
	return efecto(tipo, pos, d)
end
local abrio = 0
M.lanzarEn("servidor", function()
	local x = suyo()
	x.entidad.aturdido = 0
	x.raiz:GetAttributeChangedSignal("Abierto"):Connect(function() if x.raiz:GetAttribute("Abierto") then abrio += 1 end end)
end)
local cayo, segundos, muertes = peleaDeJefe("JefeAutomata", { ana, beto }, 420)
revisar("Cae ante 2 jugadores", cayo and #M.errores == 0, `{segundos} s de pelea, {muertes} muertes`)
revisar("En la pelea usó el puño, los engranes y el ojo, y se transformó una vez", (gestos.puno or 0) > 0 and (gestos.engranes or 0) > 0 and (gestos.ojo or 0) > 0 and gestos.fase == 1, `alerta {gestos.alerta}, puño {gestos.puno}, engranes {gestos.engranes}, ojo {gestos.ojo}, vapor {gestos.vapor}, azote {gestos.azote}, fase {gestos.fase}`)
revisar("Con la garra usó el imán o la descarga", (gestos.iman or 0) + (gestos.descarga or 0) > 0, `imán {gestos.iman}, descarga {gestos.descarga}, garrazo {gestos.garrazo}`)
revisar("Dejó la guardia abierta varias veces", abrio >= 2, abrio)
M.avanzar(0.5)
revisar("Mientras cae su cuerpo sigue en pantalla", cuerpoDe(ana, "JefeAutomata") ~= nil)
M.avanzar(9)
revisar("…y después no queda nada suyo", cuerpoDe(ana, "JefeAutomata") == nil)
for _, j in { ana, beto } do
	revisar("Premio para " .. j.Name, J.estado(j).partida.mision > mision("automata"))
end
local quejas = 0
for _, a in M.avisos do if string.find(tostring(a), "[jefe]", 1, true) then quejas += 1 end end
revisar("Su guion no dejó quejas en la consola", quejas == 0, quejas)
fin()
