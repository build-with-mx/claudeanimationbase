-- Cuánto pesan los ataques de los jefes para un celular: piezas, cintas y partículas vivas a la vez sin contar su cuerpo ni su sala, y
-- que a los pocos segundos no quede nada.
--   simular.py … peso_jefes [--dato tipo=JefePiedra] [--dato parte=calma|furia] [--dato solo=furia4] [--dato lista=1 (enseña todos)]
-- PARTES: tipo=JefePiedra | tipo=JefeAlba | tipo=JefeFaraon | tipo=JefeAutomata | tipo=JefeGuerra | tipo=JefeFenix | tipo=JefeLeviatan y parte=calma | tipo=JefeLeviatan y parte=furia | tipo=JefeDragon y parte=calma | tipo=JefeDragon y parte=furia | tipo=JefeDios y parte=calma | tipo=JefeDios y parte=furia
local D = M.datos
local tipo = D.tipo or "JefePiedra"
-- cuánto más hay que esperar a que termine lo que de verdad sigue pasando: el Fénix renacido pasa dos veces y su reguero arde 7 s;
-- la última ola del Leviatán todavía va cruzando la sala, y su salpicadura al salir se apaga a los 8 s; los cristales del Dragón truenan a los 7 s y su perla caza 9; los bloques del
-- Dios se quedan 13 s y su cristal madura en 9
local TARDA = {
	JefeFenix = { furia2 = 5.5 }, JefeLeviatan = { calma4 = 2.5, calma6 = 3, furia6 = 4, furia8 = 1 },
	JefeDragon = { calma2 = 6, furia2 = 7, furia4 = 6 },
	JefeDios = { calma1 = 8, calma6 = 3, furia4 = 4, furia6 = 8, furia7 = 3.5, furia10 = 3 },
}
-- Lo que se permite de más: el vendaval del Dragón son cuatro filas de plumas con los huecos al azar, de 5 a 9 plumas cada una según dónde caigan
-- (el juego nunca enseña más de 54 dibujos a la vez: `ESTAMPAS`, en Vfx).
local DE_MAS = { JefeDragon = { ["furia 9"] = { d = 4 } } }
vestir(tipo)
M.iniciar(FUENTES)
M.avanzar(1)
local J = M.modulo("ServerScriptService/Juego/Jugadores")
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local Plan = M.modulo("ServerScriptService/Juego/Jefes")[tipo]
local j = M.entrar("Ana")
robot(j)
M.avanzar(3)
J.estado(j).entidad.invulnerable = 1e9
Config.Enemigos[tipo].velocidad = 0
local acosa = Config.Enemigos[tipo].jefe.acosa -- lo que le revienta a quien pelea de lejos se mide aparte
M.sinAcoso()
local base = BASES[tipo]
local m
for _, x in M.modulo("ServerScriptService/Juego/Enemigos").lista() do if x.tipo == tipo then m = x end end
local suyos = { calma = table.clone(Plan.calma), furia = table.clone(Plan.furia) }
for lista, ataques in suyos do
	for i in ataques do Plan[lista][i] = function(a, _, ahora) a.ocupado = ahora + 0.2 end end
end
local alerta = Plan.alerta
Plan.alerta = function() end
local function sitio()
	local p = base * v3(4, 0, tonumber(D.dist) or 27)
	teletransportar(j, p.X, p.Z)
	mirar(j, base * v3(0, 8, 0))
end
sitio()
M.avanzar(3)
M.grabando = true -- así las partículas de verdad nacen y mueren

local function cuenta()
	local piezas, cintas, motas, emisores, quienes = 0, 0, 0, 0, {}
	for _, f in M.workspace:GetChildren() do
		if f.Name == "Efectos" and f.d.lado == j then
			for _, x in f:GetDescendants() do
				if x:IsA("BasePart") then
					if x.Transparency < 0.98 and x.Position.Y < 3000 and x.Position.Y > -40 then piezas += 1 end
				elseif x.ClassName == "Beam" then
					if x.Enabled and math.max(x.Width0, x.Width1) > 0.03 then cintas += 1 end
				end
			end
		end
	end
	for _, x in M.workspace.Terrain:GetDescendants() do
		if x.ClassName == "Beam" and x.Enabled and math.max(x.Width0, x.Width1) > 0.03 then cintas += 1 end
	end
	for em, vivas in M.nacidas do
		if #vivas > 0 then
			local camino, de, ajeno = em.Name, em.Parent, false
			while de and de ~= M.workspace do -- lo que sueltan el paisaje, los cofres y las armas escondidas no cuenta
				ajeno = ajeno or de.Name == "Mapa" or de.Name == "Paisaje" or de.Name == "CofreDibujado" or (de.Name == "EnMano" and de.Parent.Name ~= "Ana")
				camino, de = `{de.Name}/{camino}`, de.Parent
			end
			if de and not ajeno then
				motas += #vivas
				emisores += 1
				table.insert(quienes, `{camino}={#vivas}`)
			end
		end
	end
	return { p = piezas, c = cintas, m = motas, e = emisores, d = M.dibujos(j) }, quienes
end
local calma = {}
local function enCalma(seg)
	M.avanzar(seg)
	calma = { p = 0, c = 0, m = 0, e = 0, d = 0 }
	for _ = 1, 12 do
		M.avanzar(0.12)
		local x, quienes = cuenta()
		for k, v in x do calma[k] = math.max(calma[k], v) end
		if D.lista and _ == 12 then print("en calma", x.m, table.concat(quienes, " ")) end
	end
end
local filas, quedan = {}, {}
local function saeta(sombra) -- al Dios siempre le vuela una cada 2.6 s, encima del ataque que sea
	local a = J.posicion(j)
	if not a then return end
	local dir = v3(a.X - m.pos.X, 0, a.Z - m.pos.Z).Unit
	M.lanzarEn("servidor", function()
		M.modulo("ServerScriptService/Juego/Combate").efecto("rayo", m.pos, { pos = v3(m.pos.X, 0, m.pos.Z) + dir * 6, dir = dir, largo = 52, ancho = 7, aviso = 0.9, tono = if sombra then "ECLIPSE" else "DIVINO", que = "saeta", bajo = sombra })
	end)
end
local function mide(nombre, dispara, dura)
	local alto = { p = 0, c = 0, m = 0, e = 0, d = 0 }
	M.lanzarEn("servidor", dispara)
	for k = 1, math.ceil(dura * 12) do
		M.avanzar(1 / 12)
		if tipo == "JefeDios" and (k == 12 or k == 43) then saeta(false) end
		if tipo == "JefeDios" and m.fase == 2 and (k == 19 or k == 50) then saeta(true) end
		local x = cuenta()
		for k, v in x do alto[k] = math.max(alto[k], v - calma[k]) end
	end
	alto.nombre = nombre
	table.insert(filas, alto)
end
local lejos
if acosa then
	enCalma(1)
	mide("de lejos", function()
		local e = J.estado(j).entidad
		Config.Enemigos[tipo].jefe.acosa = table.clone(acosa)
		Config.Enemigos[tipo].jefe.acosa.calma = acosa.calma or acosa.furia
		m.turno, m.acoso, m.huellas[e] = math.max(1, m.turno), 0, { p = J.posicion(j) * v3(1, 0, 1), va = v3(0, 0, 0), lejos = 99 }
	end, 2.6)
	M.sinAcoso()
	M.avanzar(3)
	lejos = filas[1]
	revisar(`{tipo}: lo que le revienta a quien pelea de lejos es ligero`, lejos.p >= 1 and lejos.p <= 60 and lejos.c <= 25 and lejos.m <= 110 and lejos.d <= 12, `{lejos.p} piezas, {lejos.c} cintas, {lejos.m} motas, {lejos.e} emisores, {lejos.d} dibujos`)
end
for _, lista in { "calma", "furia" } do
	if D.parte and D.parte ~= lista then continue end
	if lista == "furia" then
		if D.parte then enCalma(1) end
		mide("transformación", function()
			m.fase = 2
			Plan.cambio(m, M.tiempo())
			m.listo = 1e9
		end, if tipo == "JefeFenix" then 14 else 6) -- el Fénix pasa un rato siendo huevo antes de renacer
		enCalma(3)
	else
		enCalma(1)
	end
	for i, ataca in suyos[lista] do
		if D.solo and D.solo ~= `{lista}{i}` then continue end
		M.lanzarEn("servidor", function()
			local p = base * v3(0, 0, 0)
			m.pos, m.mira = v3(p.X, m.pos.Y, p.Z), base:VectorToWorldSpace(v3(0, 0, 1))
			m.ocupado, m.carga, m.listo = 0, nil, 1e9
		end)
		sitio()
		M.avanzar(0.6)
		mide(`{lista} {i}`, function()
			ataca(m, J.posicion(j), M.tiempo(), lista == "furia")
			m.listo = 1e9
		end, 5.5)
		M.avanzar(2.5 + ((TARDA[tipo] or {})[`{lista}{i}`] or 0))
		local q, quienes = cuenta()
		if D.lista then print(lista, i, "al final", q.m, table.concat(quienes, " ")) end
		if q.p > calma.p + 20 or q.c > calma.c + 2 or q.m > calma.m + 25 then
			table.insert(quedan, `{lista} {i} ({q.p - calma.p} piezas, {q.c - calma.c} cintas, {q.m - calma.m} motas)`)
		end
	end
end
if tipo == "JefeDios" and D.parte ~= "calma" and not D.solo then -- casi vencido: los ocho sellos, uno por uno y luego todos
	M.lanzarEn("servidor", function() m.ocupado, m.listo, m.vida = 0, 1e9, m.vidaMax * 0.1 alerta(m, M.tiempo()) end)
	mide("último recuerdo", function() end, 16)
end
if D.lista then
	for _, x in filas do revisar(string.format("%-16s %3d piezas %3d cintas %4d motas %2d emisores %2d dibujos", x.nombre, x.p, x.c, x.m, x.e, x.d), true) end
end
for _, x in { { "p", 300, "piezas" }, { "c", 110, "cintas" }, { "m", 420, "motas" }, { "e", 75, "emisores" }, { "d", 34, "dibujos" } } do
	table.sort(filas, function(a, b) return a[x[1]] > b[x[1]] end)
	local lista, bien = {}, true
	for _, f in filas do bien = bien and f[x[1]] <= x[2] + (((DE_MAS[tipo] or {})[f.nombre] or {})[x[1]] or 0) end
	for k = 1, math.min(3, #filas) do table.insert(lista, `{filas[k].nombre}: {filas[k][x[1]]}`) end
	revisar(`{tipo}: ningún ataque pasa de {x[2]} {x[3]} a la vez`, bien, table.concat(lista, " · "))
end
revisar(`{tipo}: pasados unos segundos no queda nada vivo`, #quedan == 0, table.concat(quedan, " · "))
fin()
