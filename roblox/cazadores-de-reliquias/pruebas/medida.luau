-- Los jefes miden a cada quien: a quien llega con más nivel le aguantan más, le pegan más fuerte y le pagan más, sin que a su amigo de menos nivel le
-- cambie nada. Cada jefe tiene su propio ritmo: enojado todo lo suyo va más aprisa, y acorralado casi no descansa. Y a quien pelea de lejos
-- también le llega lo suyo.
M.iniciar(FUENTES)
M.avanzar(1)
local Config = M.modulo("ReplicatedStorage/Compartido/Config")
local J, C = M.modulo("ServerScriptService/Juego/Jugadores"), M.modulo("ServerScriptService/Juego/Combate")
local T, Enemigos = M.modulo("ServerScriptService/Juego/Tacticas"), M.modulo("ServerScriptService/Juego/Enemigos")
local function cerca(a, b, cuanto) return math.abs(a - b) <= (cuanto or 1e-6) end

-- ===== La cuenta =====
local bien, mal = true, ""
for _, jefe in Config.OrdenJefes do
	local suyo = Config.Enemigos[jefe].jefe.nivel
	for _, campo in { "vida", "dano", "exp", "monedas" } do
		local antes = 1
		for n = 1, Config.NivelMaximo or 50 do
			local x = Config.crece(jefe, n, campo)
			if x ~= x or x < antes - 1e-9 or (n <= suyo and x ~= 1) or (n > suyo + 4 and jefe ~= "JefeDios" and x <= 1) then bien, mal = false, `{jefe} {campo} a nivel {n}: {x}` end
			antes = x
		end
	end
end
revisar("Con su nivel o menos, un jefe es el de siempre; por arriba sube parejo, sin brincos para atrás", bien, mal)
bien, mal = true, ""
for i, jefe in Config.OrdenJefes do -- que por más que suba nunca pase a ser más duro que el jefe de ese nivel: ser más fuerte siempre conviene
	for k = i + 1, #Config.OrdenJefes do
		local otro = Config.OrdenJefes[k]
		local n = Config.Enemigos[otro].jefe.nivel
		for _, campo in { "vida", "dano" } do
			local suyo = Config.Enemigos[jefe][campo] * Config.crece(jefe, n, campo)
			if suyo >= Config.Enemigos[otro][campo] then bien, mal = false, `{jefe} contra alguien de {n}: {campo} {suyo}` end
		end
	end
end
revisar("…y nunca alcanza al jefe que de verdad es de ese nivel", bien, mal)

-- ===== En la pelea =====
local a, b = M.entrar("Alto"), M.entrar("Bajo")
robot(a) robot(b)
M.avanzar(3)
local ea, eb = preparar(a, 35, { "Espada|5", "Fuego|5" }, 20, 0), preparar(b, 5, { "Espada|1", "Fuego|1" }, 5, 0)
ea.partida.mision, eb.partida.mision = mision("fin"), mision("fin")
ea.partida.vencidos.JefePiedra, eb.partida.vencidos.JefePiedra = 1, 1
local TIPO = "JefePiedra"
local info = Config.Enemigos[TIPO]
local dichos = {}
local aviso = J.aviso
J.aviso = function(j, t, ...) table.insert(dichos, j.Name .. ": " .. t) return aviso(j, t, ...) end
local function suyo(que) for _, m in Enemigos.lista() do if m.tipo == (que or TIPO) then return m end end end
local cx, cz = suyo().casa.X, suyo().casa.Z
teletransportar(a, cx - 6, cz + 30) teletransportar(b, cx + 6, cz + 30)
M.avanzar(3)
local m = suyo()
m.listo = 1e9
local function dijo(j, que) for _, t in dichos do if string.find(t, j .. ": ", 1, true) == 1 and string.find(t, que, 1, true) then return true end end return false end
revisar("Al cerrarse la puerta le avisa sólo a quien le lleva nivel", dijo("Alto", "siente tu nivel") and not dijo("Bajo", "siente tu nivel"), table.concat(dichos, " / "))
local function pega(e, dano) -- lo que él le quita a esa persona
	local antes, quita = 0, e.entidad.quitarVida
	e.entidad.quitarVida = function(n) antes = n end
	e.entidad.invulnerable, e.entidad.encimaHasta = 0, 0
	M.lanzarEn("servidor", function() C.golpear(m.entidad, e.entidad, dano, { rareza = 1, fuerza = 1 }) end)
	e.entidad.quitarVida = quita
	return antes
end
local alAlto, alBajo = pega(ea, 100), pega(eb, 100)
revisar("El mismo golpe le duele más a quien le lleva nivel", cerca(alBajo, 100, 1) and cerca(alAlto, 100 * Config.crece(TIPO, 35, "dano"), 1.5), `{alAlto} y {alBajo}`)
local function lePega(e, dano) -- lo que esa persona le quita a él
	m.entidad.invulnerable, m.entidad.abierto = 0, 0
	local antes = m.vida
	M.lanzarEn("servidor", function() C.golpear(e.entidad, m.entidad, dano, { rareza = 1, fuerza = 1 }) end)
	return antes - m.vida
end
local juntos = T.sobran(m)
teletransportar(b, 118, 110) M.avanzar(0.3)
local solo = T.sobran(m)
m.sobra = solo
local apurado, normal = T.descanso(m, false), Config.Jefe.Descanso.Calma
m.sobra = 0
revisar("Si a todos los de adentro les sobra nivel se apura; con uno de su nivel va a su paso", juntos == 0 and cerca(solo, 1, 1e-6) and apurado <= normal + 1e-6 and T.descanso(m, false) > normal, `{juntos} y {solo}; descansa {apurado}`)
m.turno, m.listo, m.ocupado = 0, 0, 0
local vuelta = M.tiempo()
while m.ritmo == 1 and M.tiempo() - vuelta < 6 do M.avanzar(0.1) end
m.listo = 1e9
revisar("…y así pelea", cerca(m.ritmo, math.max(Config.Enemigos[TIPO].jefe.ritmo.Calma, Config.Jefe.Apura.Calma), 1e-6) and m.ritmo > Config.Enemigos[TIPO].jefe.ritmo.Calma, m.ritmo)
M.avanzar(4)
teletransportar(b, cx + 6, cz + 30) M.avanzar(1)
hum(b).Health = hum(b).MaxHealth
m.vida = m.vidaMax
local delAlto, delBajo = lePega(ea, 100), lePega(eb, 100)
revisar("…y a ese le aguanta más", cerca(delBajo, 100, 1) and cerca(delAlto, 100 / Config.crece(TIPO, 35, "vida"), 1.5), `{delAlto} y {delBajo}`)
local antesA, antesB = ea.partida.monedas, eb.partida.monedas
M.lanzarEn("servidor", function()
	m.entidad.invulnerable = 0
	m.vida = 200
	C.golpear(eb.entidad, m.entidad, 120, { familia = "Espada", rareza = 1, fuerza = 1 })
	C.golpear(ea.entidad, m.entidad, 1e5, { familia = "Espada", rareza = 1, fuerza = 1 })
end)
M.avanzar(1)
local ganaA, ganaB = ea.partida.monedas - antesA, eb.partida.monedas - antesB
local paga = if Config.Jefe.PremioCrece then Config.crece(TIPO, 35, "monedas") else 1
revisar("Al vencerlo le paga más a quien peleó contra más", ganaA >= math.floor(info.monedas * paga) and ganaB >= info.monedas and ganaB < info.monedas * 1.5, `{ganaA} y {ganaB}; {info.monedas} ×{string.format("%.2f", paga)}`)

-- ===== Su reloj =====
local TIPO2 = "JefeAlba"
m = suyo(TIPO2)
local vio = {}
local efecto = C.efecto
C.efecto = function(tipo, pos, d) table.insert(vio, { tipo = tipo, d = d, t = M.tiempo() }) return efecto(tipo, pos, d) end
local h0 = T.ahora(m)
M.lanzarEn("servidor", function() T.acelera(m, 1.5) end)
revisar("Al cambiar de ritmo su hora no brinca", cerca(T.ahora(m), h0, 1e-6))
local t0 = M.tiempo()
M.avanzar(2)
revisar("…y de ahí corre a ese paso", cerca((T.ahora(m) - h0) / (M.tiempo() - t0), 1.5, 0.01), (T.ahora(m) - h0) / (M.tiempo() - t0))
local llego
M.lanzarEn("servidor", function()
	T.luego(m, 0.9, function() llego = M.tiempo() end)
	T.efecto(m, "cuadro", m.pos, { pos = m.pos, medio = 3, dur = 0.9 })
end)
local empieza = M.tiempo()
M.avanzar(1.2)
revisar("Lo que avisa y lo que pega se acortan igual", llego ~= nil and cerca(llego - empieza, 0.6, 0.05) and cerca(vio[#vio].d.dur, 0.6, 1e-6), `{llego and llego - empieza}`)
M.lanzarEn("servidor", function() T.acelera(m, 1) end)
bien, mal = true, ""
local antes = { Calma = 0, Furia = 0 }
for _, jefe in Config.OrdenJefes do
	local r = Config.Enemigos[jefe].jefe.ritmo or Config.Jefe.Ritmo
	if r.Furia < r.Calma or r.Calma < antes.Calma - 0.101 or r.Furia < antes.Furia - 0.101 or r.Furia > 1.31 then bien, mal = false, `{jefe}: {r.Calma} y {r.Furia}` end
	antes = r
end
revisar("Ningún jefe va mucho más despacio que el anterior, y todos se apuran cuando se enojan", bien, mal)
local vida, toda = m.vida, m.vidaMax
m.vida = toda
local calma, furia = T.descanso(m, false), T.descanso(m, true)
m.vida = toda * 0.2
local acorralado = T.descanso(m, true)
m.vida = vida
revisar("Enojado descansa menos, y acorralado todavía menos", calma > furia and furia > acorralado, `{calma}, {furia} y {acorralado}`)
bien, mal = true, ""
for _, jefe in Config.OrdenJefes do
	local x = Config.Enemigos[jefe].jefe.descanso or Config.Jefe.Descanso
	if not (x.Calma > x.Furia and x.Furia > x.Final and x.Calma <= 1.1 and x.Furia <= 0.5) then bien, mal = false, `{jefe}: {x.Calma}, {x.Furia} y {x.Final}` end
end
revisar("…y así todos: ninguno para más que antes", bien, mal)

-- ===== A quien pelea de lejos =====
-- Con cada uno: quieto lejos, corriendo lejos, pegado a él, con la guardia abierta y según su fase.
local function prueba(tipo)
	local jefe = Config.Enemigos[tipo].jefe
	m = suyo(tipo)
	info = Config.Enemigos[tipo]
	info.velocidad = 0
	local z, R = jefe.zona, info.radio + Config.Jefe.Lejos
	local cx, cz = (z.x0 + z.x1) / 2, (z.z0 + z.z1) / 2
	ea.entidad.invulnerable = 1e9
	local function pon(d) teletransportar(a, cx + d, cz) end
	pon(R + 6)
	M.avanzar(2)
	abrirCortina(tipo)
	local function sujeta() m.pos, m.mira, m.listo, m.ocupado, m.turno, m.carga = v3(cx, m.casa.Y, cz), v3(1, 0, 0), 1e9, 0, 1, nil end
	local function mira(seg, cada) -- cuántas marcas le caen en ese rato, y qué tan lejos de él (o de donde va a estar)
		table.clear(vio)
		local n, peor = 0, 0
		local fin = M.tiempo() + seg
		while M.tiempo() < fin do
			sujeta()
			if cada then cada() end
			M.avanzar(0.1)
		end
		for _, x in vio do
			local p = if x.tipo == "cuadro" then x.d.pos elseif x.tipo == "zona" then x.d.forma.pos else nil
			if p and plano(p - v3(cx, 0, cz)).Magnitude < 90 then -- los enemigos chicos de otros lados también marcan el piso
				n += 1
				peor = math.max(peor, plano(p - raiz(a).Position).Magnitude)
			end
		end
		return n, peor
	end
	m.raiz:SetAttribute("Despierto", true)
	return jefe.acosa, mira, pon, R, cx, cz
end
for _, tipo in { "JefeAlba", "JefeFaraon", "JefeAutomata", "JefeGuerra", "JefeFenix", "JefePiedra" } do
	while not suyo(tipo) do M.avanzar(5) end
	local como, mira, pon, R, cx, cz = prueba(tipo)
	m.fase = 1
	local n, lejos = mira(9)
	if como.calma then
		revisar(`{tipo}: a quien está quieto lejos le revienta algo bajo los pies`, n >= 1 and n <= math.ceil(9 * 1.3 / como.calma) and lejos <= 3, `{n} en 9 s, a {lejos}`)
	else
		revisar(`{tipo}: tranquilo no molesta a quien está lejos`, n == 0, n)
	end
	pon(R - 8)
	M.avanzar(3) -- lo que llevaba contado se le olvida al acercarse
	n = mira(6)
	revisar(`{tipo}: a quien pelea cerca no`, n == 0, n)
	pon(R + 6)
	m.entidad.abierto = M.tiempo() + 8
	n = mira(7)
	revisar(`{tipo}: con la guardia abierta te deja pegarle`, n == 0, n)
	m.entidad.abierto = 0
	if como.furia then
		m.fase = 2
		local de = M.tiempo()
		n = mira(9)
		revisar(`{tipo}: enojado insiste más`, n >= 1 and (not como.calma or como.furia < como.calma), `{n} en 9 s`)
	end
	m.fase = 1
	teletransportar(a, 118, 90)
	M.avanzar(1)
end
-- corriendo: le cae adelante, donde va a estar cuando reviente
local como, mira, pon, R, cx, cz = prueba("JefeAlba")
m.fase = 1
pon(6) -- se le olvida lo que llevaba contado
mira(4)
teletransportar(a, cx + R + 4, cz - 50)
robots[a].destino, robots[a].cerca = v3(cx + R + 4, 0, cz + 66), 1
local yo, cuando, donde = nil, nil, nil
table.clear(vio)
local fin_ = M.tiempo() + 6
while M.tiempo() < fin_ and not cuando do
	m.pos, m.listo, m.ocupado, m.turno = v3(cx, m.casa.Y, cz), 1e9, 0, 1
	M.avanzar(0.05)
	for _, x in vio do
		if x.tipo == "zona" and plano(x.d.forma.pos - v3(cx, 0, cz)).Magnitude < 90 then cuando, donde, yo = M.tiempo() + x.d.dur, x.d.forma.pos, raiz(a).Position end
	end
end
if cuando then M.avanzar(cuando - M.tiempo()) end
revisar("A quien corre le cae adelante: justo donde va a estar", cuando ~= nil and plano(donde - yo).Magnitude > 8 and plano(donde - raiz(a).Position).Magnitude < 5, if cuando then `a {plano(donde - yo).Magnitude} de donde estaba, a {plano(donde - raiz(a).Position).Magnitude} de donde llegó` else "no le cayó")
fin()
