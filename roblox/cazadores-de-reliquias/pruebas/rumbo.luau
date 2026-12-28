-- La misión y la flecha dorada te llevan a lo que sí puedes hacer con tu nivel: qué cazar y hasta cuándo, qué te falta para despertar un
-- ataque, y hasta que ya puedes, al jefe. El mapa del menú recomienda lo mismo.
vestir(table.unpack(CHICOS))
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Sitios = M.modulo("ReplicatedStorage/Compartido/Sitios")
local Rumbo = M.modulo("ReplicatedStorage/Compartido/Rumbo")
local Habilidades = M.modulo("ReplicatedStorage/Compartido/Habilidades")
local J = M.modulo("ServerScriptService/Juego/Jugadores")

-- ===== Las cuentas, sin pantalla: toda la partida, nivel por nivel =====
local function yo(d)
	return {
		mision = d.mision, nivel = d.nivel, monedas = d.monedas or 0, esencias = d.esencias or 0,
		trae = d.trae or { { familia = "Espada", rareza = 1, nivel = d.nivel }, { familia = "Fuego", rareza = 1, nivel = d.nivel } },
		mejor = function(tipo) return (d.mejor or {})[tipo] or d.nivel end,
		vencio = function(t) return (d.vencio or {})[t] == true end,
		vive = function(t) return (d.muertos or {})[t] ~= true end,
	}
end
local malos, roja, vistos, largo, cual = {}, {}, {}, 0, ""
local vencio, van = {}, 0
for _, m in Config.Misiones do
	for nivel = 1, 50 do
		local p = Rumbo.paso(yo({ mision = m.id, nivel = nivel, vencio = vencio }), nil)
		van += 1
		local jefe = nil
		for t, info in Config.Enemigos do if info.jefe and info.jefe.mision == m.id and m.id ~= "secreta" then jefe = info.jefe end end
		if jefe and nivel < jefe.nivel and (p.va == m.objetivo or not p.texto) then table.insert(malos, `{m.id} con nivel {nivel}`) end
		if jefe and nivel >= jefe.nivel and m.id ~= "dios" and (p.va ~= m.objetivo or p.texto) then table.insert(malos, `{m.id} ya con nivel {nivel}`) end
		local s = p.va and Sitios.de(p.va)
		if s then
			if s.roja then table.insert(roja, m.id) end
			if s.nivel > nivel then table.insert(malos, `{m.id} nivel {nivel} manda a {s.nombre} ({s.nivel})`) end
			if s.clase == "jefe" and s.nivel > nivel then table.insert(malos, `{m.id} nivel {nivel} manda con {s.id}`) end
		elseif p.va and p.va ~= m.objetivo and p.va ~= "EntradaRuinas" then
			table.insert(malos, `{m.id}: no existe {p.va}`)
		end
		if p.texto then
			vistos[string.gsub(p.texto, "%d+", "N")] = p.texto
			local n = utf8.len(p.texto)
			if n > largo then largo, cual = n, p.texto end
		end
	end
	for t, info in Config.Enemigos do if info.jefe and info.jefe.mision == m.id and m.id ~= "secreta" then vencio[t] = true end end
end
revisar("Nunca manda con un jefe que te queda grande, ni a un campamento de más nivel, ni a la zona roja", #malos == 0 and #roja == 0, `{van} casos; {table.concat(malos, "; ")} {table.concat(roja, " ")}`)
revisar("Todo cabe en la placa", largo <= 90, `{largo} letras: {cual}`)
if M.datos.lista then for _, t in vistos do print("  ", t) end end
local function dice(d, pos) local p = Rumbo.paso(yo(d), pos) return p.texto or "", p.va end
local t, va = dice({ mision = "faraon", nivel = 6, vencio = { JefePiedra = true } })
revisar("Con nivel 6, antes del Faraón: qué cazar, hasta qué nivel y cuánto llevas", t == "Caza espíritus hasta el nivel 12 para retar al Faraón Maldito (6/12)" and Sitios.de(va).tipo == "Espiritu", `{t} → {va}`)

local _, uno = dice({ mision = "faraon", nivel = 6 }, M.v3(-60, 0, -300))
local _, otro = dice({ mision = "faraon", nivel = 6 }, M.v3(60, 0, -420))
revisar("…en el campamento que te queda más cerca", uno ~= otro and Sitios.de(uno).tipo == "Espiritu" and Sitios.de(otro).tipo == "Espiritu", `{uno} y {otro}`)
t, va = dice({ mision = "faraon", nivel = 12, vencio = { JefePiedra = true } })
revisar("Ya con el nivel: la misión de siempre, y la flecha a su puerta", t == "" and va == "EntradaTumba", `{t} {va}`)
local antes = { JefePiedra = true, JefeFaraon = true, JefeAutomata = true, JefeGuerra = true }
t, va = dice({ mision = "fenix", nivel = 21, vencio = antes })
revisar("Cuando los campamentos te quedan chicos, a vencer otra vez a un jefe", t == "Vence otra vez al Señor de la Guerra: al nivel 25 sigue el Fénix de Ceniza (21/25)" and va == "JefeGuerra", `{t} → {va}`)
local _, sigue = dice({ mision = "fenix", nivel = 21, vencio = antes, muertos = { JefeGuerra = true } })
local _, nadie = dice({ mision = "fenix", nivel = 21, vencio = antes, muertos = { JefeGuerra = true, JefeAutomata = true, JefeFaraon = true } })
revisar("…el que esté en su arena; y si ninguno, al campamento más fuerte", sigue == "JefeAutomata" and nadie == "Brujo1", `{sigue}, {nadie}`)
local function reliquia(f, rareza, nivel) return { familia = f, rareza = rareza, nivel = nivel } end
local pide = Config.nivelQuePide(1, 1, 1)
local a, ha = dice({ mision = "rework", nivel = 6, trae = { reliquia("Espada", 1, 5), reliquia("Fuego", 1, 3) }, vencio = { JefePiedra = true } })
local b, hb = dice({ mision = "rework", nivel = 6, trae = { reliquia("Espada", 1, pide), reliquia("Fuego", 1, 3) }, vencio = { JefePiedra = true } })
local c, hc = dice({ mision = "rework", nivel = 6, trae = { reliquia("Espada", 1, pide) }, esencias = 1, monedas = 180, vencio = { JefePiedra = true } })
local d, hd = dice({ mision = "rework", nivel = 6, trae = { reliquia("Runas", 1, pide) }, esencias = 1, monedas = 250, vencio = { JefePiedra = true } })
revisar("Despertar un ataque: primero el nivel de tu reliquia…", a == `Usa tu Espada hasta su nivel {pide} y podrás despertar un ataque (5/{pide})` and ha == "Espiritu1", `{a} → {ha}`)
revisar("…luego la esencia, que la suelta un jefe…", b == "Consigue una esencia para despertar tu Espada: vence otra vez al Guardián de Piedra" and hb == "JefePiedra", `{b} → {hb}`)
revisar("…las monedas…", c == "Junta 250 monedas para despertar un ataque de tu Espada en la forja (180/250)" and hc == "Espiritu1", `{c} → {hc}`)
revisar("…y hasta entonces, la forja", d == "Despierta un ataque de tus Runas (Rework) en la forja del refugio" and hd == "Forja", `{d} → {hd}`)
t = dice({ mision = "ambos", nivel = 4, mejor = { arma = 3, poder = 2 } })
local solo = dice({ mision = "ambos", nivel = 4, mejor = { arma = 4, poder = 2 } })
revisar("Dice cuál de los dos te falta subir", t == "Sube tu arma (3/4) y tu poder (2/4) a nivel 4 usándolos: así abren ataques" and solo == "Sube tu poder a nivel 4 usándolo: así abre más ataques (2/4)", `{t} | {solo}`)
local todos = {}
for _, x in Config.OrdenJefes do todos[x] = x ~= "JefeAlba" and x ~= "JefeDios" end
t, va = dice({ mision = "dios", nivel = 46, vencio = todos })
todos.JefeAlba = true
local con, abre = dice({ mision = "dios", nivel = 46, vencio = todos })
revisar("Si a la puerta del Dios Olvidado le falta el sello de Alba, lo dice", string.find(t, "el de Alba", 1, true) ~= nil and va == nil and con == "" and abre == "EntradaAtrio", `{t} | {abre}`)
local raras = {}
for _, f in Habilidades.Orden do if not string.find(Habilidades.tu(f), "^tus? %u") then table.insert(raras, f) end end
revisar("Cada reliquia tiene cómo decirle «tuya»", #raras == 0 and Habilidades.tu("Dragon") == "tu Katana del Dragón", table.concat(raras, " "))

-- ===== En la pantalla =====
local j = M.entrar("Ana")
robot(j)
M.avanzar(4)
local e = J.estado(j)
local function pon(id, nivel, d)
	preparar(j, nivel, { "Espada|1", "Fuego|1" }, (d or {}).reliquia or nivel, 0)
	e.partida.mision, e.partida.avance = mision(id), 0
	for _, x in Config.OrdenJefes do e.partida.vencidos[x] = if (d or {})[x] then 1 else nil end
	e.partida.monedas, e.partida.esencias = (d or {}).monedas or 0, (d or {}).esencias or 0
	M.lanzarEn("servidor", function() J.publicar(e) end)
	M.avanzar(0.6)
end
local gui = j.PlayerGui.Reliquias
local function placa() return gui:FindFirstChild("Mision", true):FindFirstChildOfClass("TextLabel").Text end
local flecha = j.PlayerGui.Flecha
local function a_donde() return if flecha.Enabled and flecha.Adornee then flecha.Adornee.Position else nil end
local function junto(p, x, z) return p ~= nil and math.abs(p.X - x) < 1 and math.abs(p.Z - z) < 1 end
teletransportar(j, 0, 0) M.avanzar(0.6)
pon("faraon", 6, { JefePiedra = true })
local s = Sitios.de("Espiritu1").punto
local s2 = Sitios.de("Espiritu2").punto
local p = a_donde()
revisar("La placa y la flecha lo dicen en la pantalla de juego", placa() == "Caza espíritus hasta el nivel 12 para retar al Faraón Maldito (6/12)" and (junto(p, s.X, s.Z) or junto(p, s2.X, s2.Z)), `{placa()} → {p and math.floor(p.X)}, {p and math.floor(p.Z)}`)
teletransportar(j, s.X + 10, s.Z + 8, true) M.avanzar(0.6)
revisar("…y al llegar al campamento se quita la flecha", not flecha.Enabled)
pon("faraon", 12, { JefePiedra = true })
local tumba = M.workspace.Mapa.EntradaTumba.Position
revisar("Al llegar al nivel: el Faraón", placa() == "Nivel 12: derrota al Faraón Maldito en su tumba" and junto(a_donde(), tumba.X, tumba.Z), placa())
teletransportar(j, 0, 40) M.avanzar(0.4)
pon("cazar", 1)
local lejos = a_donde()
teletransportar(j, 0, -120, true) M.avanzar(0.6)
local adentro = a_donde()
local sa = Sitios.de("Saqueador1").punto
local sb = Sitios.de("Saqueador2").punto
revisar("La primera cacería: hasta la entrada de las ruinas y, ya ahí, hasta los saqueadores", junto(lejos, M.workspace.Mapa.EntradaRuinas.Position.X, M.workspace.Mapa.EntradaRuinas.Position.Z) and (junto(adentro, sa.X, sa.Z) or junto(adentro, sb.X, sb.Z)))
-- el menú dice lo mismo
pon("faraon", 6, { JefePiedra = true })
M.pulsar(j, "Menu") M.avanzar(0.6)
M.tocarNombre(j, "Heroe") M.avanzar(0.6)
local heroe = nil
for _, x in j.PlayerGui.Menu:GetDescendants() do if x.Name == "Mision" and x:IsA("TextLabel") then heroe = x.Text end end
M.tocarNombre(j, "Mapa") M.avanzar(0.8)
local nombre = false
for _, x in j.PlayerGui.Menu:GetDescendants() do if x:IsA("TextLabel") and x.Text == Sitios.de("Espiritu1").nombre then nombre = true end end
revisar("El menú y el mapa recomiendan lo mismo", heroe == placa() and nombre, `{heroe} {nombre}`)
fin()
