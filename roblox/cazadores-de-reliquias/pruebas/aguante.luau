-- Un servidor prendido por horas: la misma tanda de cosas una y otra vez, con gente que entra y sale, y al final de cada vuelta se cuenta
-- lo que quedó vivo (piezas, conexiones, hilos). Lo que crece en todas las vueltas es basura que nadie recoge: con las horas traba el juego.
-- PARTES: parte=ataques | parte=gente | parte=jefes y cuales=1-3 | parte=jefes y cuales=4-6 | parte=jefes y cuales=7-9
-- MINUTOS: 9
local D = M.datos
local parte = D.parte or "gente"
local VUELTAS = tonumber(D.vueltas or "4")
vestir("JefePiedra", "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefeLeviatan", "JefeDragon", "JefeDios", table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local J, Combate = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local Config, Hab = M.modulo("ReplicatedStorage/Compartido/Config"), M.modulo("ReplicatedStorage/Compartido/Habilidades")
local ana = M.entrar("Ana") -- la que nunca se va
robot(ana)
M.avanzar(5)
local ea = J.estado(ana)

-- ===== Qué hay vivo =====
local function deQuien(l) return if l == nil or l == "servidor" then "servidor" elseif l == ana then "Ana" elseif l == "prueba" then "prueba" else nil end
local function censo()
	local r, total = {}, { piezas = 0, conexiones = 0, hilos = 0 }
	local function suma(que, quien, donde)
		local k = `{que} de {quien}: {donde}`
		r[k] = (r[k] or 0) + 1
		total[que] += 1
	end
	local function sinNumero(x) return (string.gsub(x.d.p.Name, "%d+", "#")) end
	local function ve(x, de)
		if x:IsA("BasePart") and x.CFrame.Position.Y > 3000 then return end -- los cubos y placas que se reutilizan esperan allá arriba
		if parte == "jefes" and x.d.p.Name == "Equipo" then return end -- va estrenando lo que sueltan los jefes
		local quien = deQuien(x.d.lado)
		if quien then
			-- lo que se guarda para volver a usarse (Motas) y lo que ella va juntando (armas y objetos) sí puede crecer
			if not string.find(de, "Workspace/Motas", 1, true) and x.d.clase ~= "Tool" then
				suma("piezas", quien, `{de} … {if x.d.padre then sinNumero(x.d.padre) else ""}/{x.d.clase} {sinNumero(x)}`)
			end
			for _, o in M.oyentes(x) do
				local suyo = deQuien(o.de)
				if suyo and suyo ~= "prueba" and x.d.clase ~= "Tool" then
					local f, l = debug.info(o.f, "sl")
					suma("conexiones", suyo, `{f}:{l} a {x.d.clase}.{o.cual}`)
				end
			end
		end
		for _, h in x.d.hijos do ve(h, if x == M.juego then h.d.p.Name elseif x.d.padre == M.juego then `{de}/{sinNumero(h)}` else de) end
	end
	ve(M.juego, "")
	for _, x in M.esperan() do
		local quien = deQuien(x.de)
		if quien and quien ~= "prueba" then suma("hilos", quien, x.donde) end
	end
	return r, total
end
-- Cuatro censos con un rato en medio, y lo menos que hubo de cada cosa: lo que justo está sonando o apagándose no es basura.
local function loQueQueda()
	local r, total = nil, nil
	for i = 1, 4 do
		if i > 1 then M.avanzar(4) end
		collectgarbage("collect")
		local c, t = censo()
		if r then
			for k, n in r do r[k] = if c[k] then math.min(n, c[k]) else nil end
			for k, n in total do total[k] = math.min(n, t[k]) end
		else
			r, total = c, t
		end
	end
	return r, total
end

-- ===== Las tandas =====
local function abreMenu(j, ...)
	M.pulsar(j, "Menu") M.avanzar(0.5)
	for _, n in { ... } do M.tocarNombre(j, n) M.avanzar(0.3) end
	M.pulsar(j, "Menu") M.avanzar(0.5)
end
local function matar(j, por) -- cae y vuelve a salir
	local e = J.estado(j)
	e.entidad.invulnerable = 0
	M.lanzarEn("servidor", function() Combate.golpear(por.entidad, e.entidad, 1e6, { familia = "Rayo", rareza = 1, fuerza = 1 }) end)
	M.avanzar(7)
end
-- Lo lleva a otro lado; si acaba de caer, espera a que vuelva a salir (y siempre tiene que volver).
local function llevar(j, x, z)
	if not M.avanzar(14, function() return vivo(j) end) then
		revisar(`{j.Name} vuelve a salir después de caer`, false, `muerto: {tostring(J.estado(j) and J.estado(j).muerto)}, cuerpo: {tostring(j.Character)}`)
		fin()
	end
	teletransportar(j, x, z)
end
local function enTodos(j, familias)
	for _, f in familias do
		darReliquia(j, f, 6, 40, 2)
		teletransportar(j, 110, -48)
		J.estado(j).entidad.peleando = -1e9
		M.avanzar(0.5)
		for i = 1, 4 do
			J.estado(j).entidad.energia = 1e3
			atacar(j, i, Hab.Familias[f].tipo)
			M.avanzar(2.4)
		end
	end
end
local visitas = 0
local idos = setmetatable({}, { __mode = "k" }) -- quien se fue: si algo del juego lo sigue guardando, aquí se queda
local cuerpos = setmetatable({}, { __mode = "k" }) -- y su cuerpo
local tandas = {}
function tandas.ataques()
	ea.entidad.invulnerable = 1e9
	enTodos(ana, Hab.Orden)
end
function tandas.gente()
	visitas += 1
	local v = M.entrar("Visita" .. visitas)
	robot(v)
	M.avanzar(4)
	preparar(v, 12, { "Espada|3", "Hielo|3" }, 12, 1)
	preparar(ana, 12, { "Lanza|3", "Fuego|3" }, 12, 1)
	abreMenu(ana, "Heroe", "Jefes", "Mapa", "Tienda", "Guia", "Ajustes")
	abreMenu(v, "Heroe", "Mapa")
	-- enemigos chicos
	for _, c in { { 82, 192 }, { -84, 192 }, { -116, 384 } } do
		llevar(ana, c[1], c[2]) llevar(v, c[1] + 6, c[2])
		for _ = 1, 12 do
			for _, j in { ana, v } do
				local x = if vivo(j) then enemigoCerca(raiz(j).Position) else nil
				if x then mirar(j, x.Position) robots[j].destino, robots[j].cerca = x.Position, 7 atacar(j, 1) end
			end
			M.avanzar(0.5)
		end
	end
	robots[ana].destino, robots[v].destino = nil, nil
	-- entre jugadores
	llevar(ana, -40, 165) llevar(v, -40, 158) M.avanzar(2.3)
	matar(v, ea)
	llevar(ana, -40, 165) llevar(v, -40, 158) M.avanzar(2.3)
	matar(ana, J.estado(v))
	-- una vuelta por el mapa y un cofre
	for _, p in { { 0, 20 }, { 0, -120 }, { 150, -200 }, { -150, -400 }, { 0, -500 }, { 110, -48 } } do llevar(ana, p[1], p[2]) M.avanzar(2) end
	abrirCofre(ana, "comun1") M.avanzar(3)
	-- arman su fiesta, dejan que el piso los junte, y uno se va del juego sin despedirse
	llevar(ana, -60, -30) llevar(v, 60, 40) M.avanzar(2.5)
	M.remoto(v, "Fiesta", "invitar", ana.UserId) M.avanzar(0.6)
	M.tocarNombre(ana, "Aceptar") M.avanzar(1)
	revisar(`(vuelta {visitas}: ya van juntos)`, atr(ana, "Fiesta") ~= nil and atr(ana, "Fiesta") == atr(v, "Fiesta"))
	for _, x in { "Mapa", "Seccion_amigos", `Guiame_{v.UserId}` } do
		if x == "Mapa" then M.pulsar(ana, "Menu") M.avanzar(0.5) end
		M.tocarNombre(ana, x) M.avanzar(0.8)
	end
	robots[v].destino, robots[v].cerca = v3(20, 3, 40), 3
	M.avanzar(3)
	cuerpos[v.Character] = v.Name
	M.salir(v)
	robots[v], idos[v] = nil, v.Name
end
local ORDEN = Config.OrdenJefes
function tandas.jefes()
	ea.entidad.invulnerable = 1e9
	local a, b = string.match(D.cuales or "1-3", "(%d)-(%d)")
	for n = tonumber(a), tonumber(b) do
		local tipo = ORDEN[n]
		local zona = Config.Enemigos[tipo].jefe.zona
		local function jefe() return M.workspace.Enemigos:FindFirstChild(tipo) end
		local cx, cz = (zona.x0 + zona.x1) / 2, (zona.z0 + zona.z1) / 2
		M.avanzar(200, jefe) -- vuelve a su lugar un rato después de caer
		teletransportar(ana, cx + 8, cz + 26) M.avanzar(1.5)
		ea.entidad.invulnerable = 1e9 -- viajar la cuida sólo un rato
		local function pega(parte)
			M.lanzarEn("servidor", function()
				for x in Combate.entidades do if x.nombre == tipo then Combate.golpear(ea.entidad, x, jefe():GetAttribute("VidaMax") * parte, { familia = "Lanza", rareza = 1, fuerza = 1 }) end end
			end)
		end
		local hasta = M.tiempo() + 60
		local antes = jefe():GetAttribute("Vida")
		pega(0.01)
		M.avanzar(14)
		while jefe() and jefe():GetAttribute("Vida") > jefe():GetAttribute("VidaMax") * 0.45 and M.tiempo() < hasta do pega(0.2) M.avanzar(1) end
		M.avanzar(18) -- su parte furiosa
		hasta = M.tiempo() + 60
		while jefe() and M.tiempo() < hasta do pega(0.3) M.avanzar(1) end
		if jefe() then revisar(`{tipo} cae`, false, `{antes} → {jefe():GetAttribute("Vida")}`) end
		M.avanzar(8)
		teletransportar(ana, 110, -48) M.avanzar(4)
	end
end

local cuentas, totales, real = {}, {}, os.clock()
for v = 1, VUELTAS do
	tandas[parte]()
	robots[ana].destino = nil
	teletransportar(ana, 0, 20)
	M.avanzar(if parte == "jefes" then 150 else 45) -- lo pasajero ya se fue, los enemigos ya volvieron
	cuentas[v], totales[v] = loQueQueda()
	if #M.errores > 0 then break end
	print(`vuelta {v}: {totales[v].piezas} piezas, {totales[v].conexiones} conexiones, {totales[v].hilos} hilos, {math.floor(gcinfo() / 1024)} MB ({math.floor(os.clock() - real)} s)`)
end
-- basura: lo que creció en cada una de las vueltas (la primera no cuenta: ahí se preparan cosas que luego se reutilizan)
local crece = {}
for k, n in cuentas[VUELTAS] or {} do
	local sube = true
	for v = 3, VUELTAS do if (cuentas[v][k] or 0) <= (cuentas[v - 1][k] or 0) then sube = false end end
	if sube then table.insert(crece, { k = k, n = n - (cuentas[2][k] or 0) }) end
end
table.sort(crece, function(a, b) return if a.n == b.n then a.k < b.k else a.n > b.n end)
for i, x in crece do if i <= 40 then print(`   crece: +{x.n} en {VUELTAS - 2} vueltas · {x.k}`) end end
local quedan = {}
table.clear(M.ultimosSonidos) -- el simulador apunta quién oyó cada sonido
collectgarbage("collect")
-- si alguien se quedó guardado, dice quién lo tiene
local function quienLoTiene(v)
	local t = {}
	local function mira(de, x)
		if x.usos[v] then table.insert(t, de .. ".usos") end
		if x.ardeDe and x.ardeDe.jugador == v then table.insert(t, de .. ".ardeDe") end
		for a in x.brasas do if a.jugador == v then table.insert(t, de .. ".brasas") end end
	end
	for _, m in M.modulo("ServerScriptService/Juego/Enemigos").lista() do
		if m.objetivo == v then table.insert(t, m.tipo .. ".objetivo") end
		if m.altos[v] ~= nil then table.insert(t, m.tipo .. ".altos") end
		if m.vistos[v] ~= nil then table.insert(t, m.tipo .. ".vistos") end
		for a in m.cargados do if a.jugador == v then table.insert(t, m.tipo .. ".cargados") end end
		mira(m.tipo, m.entidad)
	end
	for j, e in J.todos() do
		if e.agresor == v then table.insert(t, j.Name .. ".agresor") end
		mira(j.Name, e.entidad)
	end
	return if #t == 0 then "?" else table.concat(t, " ")
end
for v, n in idos do table.insert(quedan, `{n} (lo tiene: {quienLoTiene(v)})`) end
if parte == "gente" then
	revisar("Nadie se queda guardado después de irse", #quedan == 0, table.concat(quedan, ", "))
	local n = 0
	for _ in cuerpos do n += 1 end
	revisar("Ni sus cuerpos (el del último, a lo mucho)", n <= 1, n)
end
revisar(`Nada se acumula después de {VUELTAS} vueltas ({parte})`, #crece == 0 and #M.errores == 0, `{#crece} cosas crecen`)
fin()
